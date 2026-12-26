#include "retoque.h"

#include "original.h"

#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLineF>
#include <QPainter>
#include <QPointer>
#include <QQuickWindow>
#include <QSGSimpleTextureNode>
#include <QSaveFile>
#include <QThreadPool>
#include <QUuid>
#include <QVector>
#include <cmath>

namespace {

/// El lado mayor de lo que se ve mientras se toca. Más no se distingue en el
/// visor y cada movimiento de un mando tiene que caber en un parpadeo.
constexpr int LADO_VISTA = 1400;
/// Hasta dónde se calcula el color del borde sin encoger.
constexpr int LADO_HALO = 1600;
constexpr int PASOS = 40;

QImage gris(const QImage &img) { return img.convertToFormat(QImage::Format_Grayscale8); }

/// El máximo (o el mínimo) en una ventana de ±radio, por filas y luego por
/// columnas: ensancha o encoge lo que se queda.
void estirar(QVector<uchar> &v, int an, int al, int radio, bool mas)
{
    if (radio < 1) return;
    const auto pasada = [&](int n, int cuantos, int salto, int entre) {
        QVector<int> cola(n);
        QVector<uchar> linea(n);
        for (int k = 0; k < cuantos; ++k) {
            uchar *p = v.data() + qsizetype(k) * entre;
            for (int i = 0; i < n; ++i) linea[i] = p[qsizetype(i) * salto];
            int ini = 0, fin = 0;
            for (int i = 0, j = 0; i < n; ++i) {
                for (; j < n && j <= i + radio; ++j) {
                    while (fin > ini && (mas ? linea[cola[fin - 1]] <= linea[j] : linea[cola[fin - 1]] >= linea[j])) --fin;
                    cola[fin++] = j;
                }
                while (cola[ini] < i - radio) ++ini;
                p[qsizetype(i) * salto] = linea[cola[ini]];
            }
        }
    };
    pasada(an, al, 1, an);
    pasada(al, an, an, 1);
}

/// La media en una ventana de ±radio, por filas y columnas.
void difuminar(QVector<float> &v, int an, int al, int radio)
{
    const auto pasada = [&](int n, int cuantos, int salto, int entre) {
        QVector<float> linea(n);
        for (int k = 0; k < cuantos; ++k) {
            float *p = v.data() + qsizetype(k) * entre;
            for (int i = 0; i < n; ++i) linea[i] = p[qsizetype(i) * salto];
            double suma = 0;
            for (int i = 0; i < qMin(n, radio); ++i) suma += linea[i];
            for (int i = 0; i < n; ++i) {
                if (i + radio < n) suma += linea[i + radio];
                if (i - radio - 1 >= 0) suma -= linea[i - radio - 1];
                p[qsizetype(i) * salto] = float(suma);
            }
        }
    };
    pasada(an, al, 1, an);
    pasada(al, an, an, 1);
}

} // namespace

Retoque::Retoque(QQuickItem *padre) : QQuickItem(padre)
{
    setFlag(ItemHasContents);
}

QImage Retoque::componer(const QImage &foto, const QImage &mascara, const QImage &pintado, const Mandos &m, int suelo)
{
    if (foto.isNull() || mascara.isNull()) return {};
    QImage sale = foto.convertToFormat(QImage::Format_ARGB32);
    const int an = sale.width(), al = sale.height();
    const QImage mas = mascara.size() == sale.size() ? gris(mascara)
                                                     : gris(mascara.scaled(sale.size(), Qt::IgnoreAspectRatio, Qt::SmoothTransformation));
    QVector<uchar> v(qsizetype(an) * al);
    for (int y = 0; y < al; ++y) memcpy(v.data() + qsizetype(y) * an, mas.constScanLine(y), size_t(an));

    // El margen, en milésimas del lado mayor: lo mismo en pequeño y en grande.
    estirar(v, an, al, qRound(std::abs(m.margen) * 0.014 * qMax(an, al)), m.margen > 0);

    // Lo seguro (0 y 255) no se mueve: solo se decide sobre lo dudoso.
    uchar tabla[256];
    const double g = std::pow(2.0, -3.0 * m.cuanto);
    const double k = 1.0 / qMax(0.02, 1.0 - m.dureza);
    for (int i = 0; i < 256; ++i)
        tabla[i] = uchar(qRound(255 * qBound(0.0, (std::pow(i / 255.0, g) - 0.5) * k + 0.5, 1.0)));
    for (uchar &x : v) x = tabla[x];

    if (!pintado.isNull()) {
        const QImage p = pintado.size() == sale.size() ? pintado
                                                       : gris(pintado.scaled(sale.size(), Qt::IgnoreAspectRatio, Qt::SmoothTransformation));
        for (int y = 0; y < al; ++y) {
            const uchar *q = p.constScanLine(y);
            uchar *f = v.data() + qsizetype(y) * an;
            for (int x = 0; x < an; ++x) {
                if (q[x] > 128) f[x] = qMax<int>(f[x], qMin(255, (q[x] - 128) * 255 / 127));
                else if (q[x] < 128) f[x] = qMin<int>(f[x], q[x] * 255 / 128);
            }
        }
    }

    // El borde es mezcla de figura y fondo: se le pone el color que tiene la
    // figura justo al lado, que es el que tendría sin él.
    // Es una media de lo de alrededor, así que en una foto grande se calcula en
    // pequeño: a tamaño real eran cuatro planos de casi 200 MB con 48 MP.
    QVector<float> can[4];
    const int paso = qMax(1, (qMax(an, al) + LADO_HALO - 1) / LADO_HALO);
    const int pan = (an + paso - 1) / paso, pal = (al + paso - 1) / paso;
    if (m.halo > 0.001) {
        for (auto &c : can) c.resize(qsizetype(pan) * pal);
        for (int y = 0; y < al; ++y) {
            const QRgb *f = reinterpret_cast<const QRgb *>(sale.constScanLine(y));
            for (int x = 0; x < an; ++x) {
                if (v[qsizetype(y) * an + x] <= 245) continue;
                const qsizetype i = qsizetype(y / paso) * pan + x / paso;
                can[0][i] += qRed(f[x]);
                can[1][i] += qGreen(f[x]);
                can[2][i] += qBlue(f[x]);
                can[3][i] += 1.f;
            }
        }
        const int radio = qMax(2, qRound(0.012 * qMax(pan, pal)));
        for (auto &c : can) difuminar(c, pan, pal, radio);
    }
    // Entre los cuatro de alrededor: sin eso el color iría a cuadros.
    const auto lee = [&](const QVector<float> &c, int x, int y) {
        const float fx = qBound(0.f, (x + 0.5f) / paso - 0.5f, float(pan - 1)), fy = qBound(0.f, (y + 0.5f) / paso - 0.5f, float(pal - 1));
        const int x0 = int(fx), y0 = int(fy), x1 = qMin(x0 + 1, pan - 1), y1 = qMin(y0 + 1, pal - 1);
        const float tx = fx - x0, ty = fy - y0;
        const float *a = c.constData() + qsizetype(y0) * pan, *b = c.constData() + qsizetype(y1) * pan;
        return (a[x0] * (1 - tx) + a[x1] * tx) * (1 - ty) + (b[x0] * (1 - tx) + b[x1] * tx) * ty;
    };

    for (int y = 0; y < al; ++y) {
        QRgb *f = reinterpret_cast<QRgb *>(sale.scanLine(y));
        for (int x = 0; x < an; ++x) {
            const qsizetype i = qsizetype(y) * an + x;
            int r = qRed(f[x]), ve = qGreen(f[x]), a = qBlue(f[x]);
            if (m.halo > 0.001 && v[i] <= 245 && v[i] > 0) {
                const float t = float(m.halo), w = lee(can[3], x, y);
                if (w > 0.5f) {
                    r = qRound(r + (lee(can[0], x, y) / w - r) * t);
                    ve = qRound(ve + (lee(can[1], x, y) / w - ve) * t);
                    a = qRound(a + (lee(can[2], x, y) / w - a) * t);
                }
            }
            f[x] = qRgba(qBound(0, r, 255), qBound(0, ve, 255), qBound(0, a, 255), qMax<int>(v[i], suelo) * qAlpha(f[x]) / 255);
        }
    }
    return sale;
}

void Retoque::abrir(const QString &id, const QString &original, const QString &recorte, const QString &carpeta)
{
    m_id = id;
    m_original = original;
    m_carpeta = carpeta;
    m_foto = m_mascara = m_pintado = m_vista = m_tanteo = QImage();
    m_tanteoNuevo = true;
    m_pasos.clear();
    m_m = {};
    m_cambiado = m_guardando = false;
    const quint64 vuelta = ++m_vuelta;
    emit mandos();
    emit estado();

    QPointer<Retoque> yo(this);
    const QString base = this->base();
    QThreadPool::globalInstance()->start([yo, vuelta, original, recorte, base] {
        QImage foto = leerOriginal(original);
        if (qMax(foto.width(), foto.height()) > LADO_VISTA)
            foto = foto.scaled(LADO_VISTA, LADO_VISTA, Qt::KeepAspectRatio, Qt::SmoothTransformation);
        foto = foto.convertToFormat(QImage::Format_ARGB32);
        QImage mascara(base + QStringLiteral(".png")), pintado;
        Mandos m;
        if (mascara.isNull()) {
            mascara = leerOriginal(recorte).convertToFormat(QImage::Format_Alpha8);
            mascara.reinterpretAsFormat(QImage::Format_Grayscale8);
        } else {
            pintado = QImage(base + QStringLiteral("-pintado.png"));
            QFile f(base + QStringLiteral(".json"));
            if (f.open(QIODevice::ReadOnly)) {
                const QJsonObject o = QJsonDocument::fromJson(f.readAll()).object();
                m = { o[QStringLiteral("cuanto")].toDouble(), o[QStringLiteral("dureza")].toDouble(),
                      o[QStringLiteral("margen")].toDouble(), o[QStringLiteral("halo")].toDouble() };
            }
        }
        mascara = gris(mascara);
        if (pintado.size() != foto.size()) {
            pintado = QImage(foto.size(), QImage::Format_Grayscale8);
            pintado.fill(128);
        }
        pintado = gris(pintado);
        QMetaObject::invokeMethod(yo.data(), [yo, vuelta, foto, mascara, pintado, m] {
            if (!yo || vuelta != yo->m_vuelta) return;
            yo->m_foto = foto;
            yo->m_mascara = mascara;
            yo->m_pintado = pintado;
            yo->m_m = m;
            emit yo->mandos();
            emit yo->estado();
            yo->rehacer();
        }, Qt::QueuedConnection);
    });
}

void Retoque::poner(qreal &cual, qreal v)
{
    if (qFuzzyCompare(1 + cual, 1 + v)) return;
    cual = v;
    m_cambiado = true;
    emit mandos();
    emit estado();
    rehacer();
}

void Retoque::setFantasma(bool v)
{
    if (m_fantasma == v) return;
    m_fantasma = v;
    emit mandos();
    rehacer();
}

/// Compone en otro hilo. Si mientras tanto cambia algo, al acabar se repite
/// una vez con lo último: así un mando arrastrado no hace cola.
void Retoque::rehacer()
{
    if (m_foto.isNull()) return;
    if (m_calculando) {
        m_otraVez = true;
        return;
    }
    m_calculando = true;
    QPointer<Retoque> yo(this);
    QThreadPool::globalInstance()->start([yo, vuelta = m_vuelta, foto = m_foto, mascara = m_mascara, pintado = m_pintado, m = m_m, suelo = m_fantasma ? 70 : 0] {
        const QImage v = componer(foto, mascara, pintado, m, suelo).convertToFormat(QImage::Format_ARGB32_Premultiplied);
        QMetaObject::invokeMethod(yo.data(), [yo, vuelta, v] {
            if (!yo) return;
            yo->m_calculando = false;
            if (vuelta == yo->m_vuelta) {
                yo->m_vista = v;
                yo->m_nueva = true;
                yo->update();
            }
            if (std::exchange(yo->m_otraVez, false) || vuelta != yo->m_vuelta) yo->rehacer();
        }, Qt::QueuedConnection);
    });
}

QSGNode *Retoque::updatePaintNode(QSGNode *viejo, UpdatePaintNodeData *)
{
    auto *n = static_cast<QSGSimpleTextureNode *>(viejo);
    if (m_vista.isNull()) {
        delete n;
        return nullptr;
    }
    if (!n) {
        n = new QSGSimpleTextureNode;
        n->setOwnsTexture(true);
        m_nueva = m_tanteoNuevo = true;
    }
    if (std::exchange(m_nueva, false)) n->setTexture(window()->createTextureFromImage(m_vista, QQuickWindow::TextureHasAlphaChannel));
    n->setFiltering(QSGTexture::Linear);
    n->setRect(boundingRect());
    // Encima, hijo suyo, lo que cogería el pincel.
    if (std::exchange(m_tanteoNuevo, false)) {
        delete n->firstChild();
        if (!m_tanteo.isNull()) {
            auto *t = new QSGSimpleTextureNode;
            t->setOwnsTexture(true);
            t->setTexture(window()->createTextureFromImage(m_tanteo, QQuickWindow::TextureHasAlphaChannel));
            t->setFiltering(QSGTexture::Linear);
            n->appendChildNode(t);
        }
    }
    if (auto *t = static_cast<QSGSimpleTextureNode *>(n->firstChild())) {
        const qreal ex = width() / m_foto.width(), ey = height() / m_foto.height();
        t->setRect(QRectF(m_dondeTanteo.x() * ex, m_dondeTanteo.y() * ey, m_dondeTanteo.width() * ex, m_dondeTanteo.height() * ey));
    }
    return n;
}

void Retoque::trazo(qreal x0, qreal y0, qreal x1, qreal y1, qreal radio, bool dejar)
{
    if (m_pintado.isNull()) return;
    const int an = m_pintado.width(), al = m_pintado.height();
    QPainter p(&m_pintado);
    p.setRenderHint(QPainter::Antialiasing);
    const QColor c = dejar ? QColor(255, 255, 255) : QColor(0, 0, 0);
    p.setPen(QPen(c, qMax(1.0, 2 * radio * qMax(an, al)), Qt::SolidLine, Qt::RoundCap));
    const QPointF a(x0 * an, y0 * al), b(x1 * an, y1 * al);
    if (a == b) p.drawPoint(a);
    else p.drawLine(a, b);
    p.end();
    m_cambiado = true;
    emit estado();
    rehacer();
}

/// Un camino desde donde se pincha: cada paso cuesta según lo que cambie el
/// color, y lo que llega sin gastarse es de lo mismo. Lo que se tolera sale de
/// lo que hay debajo del pincel: en una tela estampada los saltos son normales;
/// en un cielo liso, uno pequeño ya es un contorno.
QImage Retoque::alcanzar(const QImage &foto, QPointF centro, qreal radio, qreal alcance, QRect *donde)
{
    if (foto.isNull() || radio < 1) return {};
    const qreal lejos = radio * (1 + 3 * alcance);
    const QRect sitio = QRectF(centro.x() - lejos, centro.y() - lejos, 2 * lejos, 2 * lejos).toAlignedRect() & foto.rect();
    if (sitio.width() < 3 || sitio.height() < 3) return {};
    // Con un pincel enorme se calcula en pequeño: tiene que seguir a la mano.
    const qreal esc = qMin<qreal>(1, 380.0 / qMax(sitio.width(), sitio.height()));
    QImage t = foto.copy(sitio);
    if (esc < 1) t = t.scaled(qMax(3, int(sitio.width() * esc)), qMax(3, int(sitio.height() * esc)), Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    t = t.convertToFormat(QImage::Format_RGB32);
    const int an = t.width(), al = t.height(), n = an * al;

    // El color, en raíz de luz y alisado un píxel: el grano no es un borde.
    QVector<float> c(n * 3);
    for (int y = 0; y < al; ++y)
        for (int x = 0; x < an; ++x) {
            float s[3] = {};
            int k = 0;
            for (int j = qMax(0, y - 1); j <= qMin(al - 1, y + 1); ++j) {
                const QRgb *f = reinterpret_cast<const QRgb *>(t.constScanLine(j));
                for (int i = qMax(0, x - 1); i <= qMin(an - 1, x + 1); ++i, ++k) {
                    s[0] += qRed(f[i]);
                    s[1] += qGreen(f[i]);
                    s[2] += qBlue(f[i]);
                }
            }
            for (int m = 0; m < 3; ++m) c[(y * an + x) * 3 + m] = std::sqrt(s[m] / k / 255.f);
        }
    const auto entre = [&](int a, const float *b) {
        const float *p = c.constData() + a * 3;
        return std::sqrt((p[0] - b[0]) * (p[0] - b[0]) + 1.5f * (p[1] - b[1]) * (p[1] - b[1]) + (p[2] - b[2]) * (p[2] - b[2]));
    };

    const QPointF o((centro.x() - sitio.x()) * esc, (centro.y() - sitio.y()) * esc);
    const double r = radio * esc, nucleo = qMax(1.2, r * 0.22), fin = lejos * esc;
    QVector<int> semillas;
    for (int y = qMax(0, int(o.y() - nucleo)); y <= qMin(al - 1, int(o.y() + nucleo) + 1); ++y)
        for (int x = qMax(0, int(o.x() - nucleo)); x <= qMin(an - 1, int(o.x() + nucleo) + 1); ++x)
            if (std::hypot(x - o.x(), y - o.y()) <= nucleo) semillas << y * an + x;
    if (semillas.isEmpty()) return {};
    float medio[3] = {};
    for (int s : std::as_const(semillas))
        for (int m = 0; m < 3; ++m) medio[m] += c[s * 3 + m] / semillas.size();
    float vario = 0, salto = 0;
    int saltos = 0;
    for (int s : std::as_const(semillas)) {
        vario += entre(s, medio) / semillas.size();
        if (s % an + 1 < an) {
            salto += entre(s, c.constData() + (s + 1) * 3);
            ++saltos;
        }
    }
    salto = saltos ? salto / saltos : 0;
    const float saltoLibre = 0.012f + 2.2f * salto, colorLibre = 0.06f + 2.0f * vario;

    // Dijkstra por cubos: el coste llega a 1 y ahí se acaba.
    constexpr int CUBOS = 256;
    QVector<float> d(n, 2.f);
    QVector<QVector<int>> cubos(CUBOS + 1);
    for (int s : std::as_const(semillas)) {
        d[s] = 0;
        cubos[0] << s;
    }
    const float andar = float(1.0 / qMax(1.0, fin - nucleo));
    static const int DX[8] = { 1, -1, 0, 0, 1, 1, -1, -1 }, DY[8] = { 0, 0, 1, -1, 1, -1, 1, -1 };
    for (int b = 0; b < CUBOS; ++b)
        for (qsizetype q = 0; q < cubos[b].size(); ++q) {
            const int p = cubos[b][q];
            if (int(d[p] * CUBOS) < b) continue;
            const int px = p % an, py = p / an;
            for (int k = 0; k < 8; ++k) {
                const int x = px + DX[k], y = py + DY[k];
                if (x < 0 || y < 0 || x >= an || y >= al) continue;
                const int v = y * an + x;
                const float largo = k < 4 ? 1.f : 1.4142f;
                const float corte = qMax(0.f, entre(v, c.constData() + p * 3) / largo - saltoLibre) * 9.f;
                const float ajeno = qMax(0.f, entre(v, medio) - colorLibre) * 1.1f;
                const float nuevo = d[p] + largo * (andar + ajeno) + corte * largo;
                if (nuevo >= 1 || nuevo >= d[v]) continue;
                d[v] = nuevo;
                cubos[qMax(b, int(nuevo * CUBOS))] << v;
            }
        }

    QImage m(an, al, QImage::Format_Grayscale8);
    for (int y = 0; y < al; ++y) {
        uchar *f = m.scanLine(y);
        for (int x = 0; x < an; ++x) {
            // Un poco de blando en el canto, y los agujeritos sueltos, tapados.
            float s = 0;
            int k = 0;
            for (int j = qMax(0, y - 1); j <= qMin(al - 1, y + 1); ++j)
                for (int i = qMax(0, x - 1); i <= qMin(an - 1, x + 1); ++i, ++k) s += qBound(0.f, (1 - d[j * an + i]) * 12, 1.f);
            f[x] = uchar(qRound(255 * qBound(0.f, s / k * 1.5f - 0.25f, 1.f)));
        }
    }
    if (donde) *donde = sitio;
    return m.size() == sitio.size() ? m : gris(m.scaled(sitio.size(), Qt::IgnoreAspectRatio, Qt::SmoothTransformation));
}

void Retoque::trazoListo(qreal x0, qreal y0, qreal x1, qreal y1, qreal radio, qreal alcance, bool dejar)
{
    if (m_pintado.isNull()) return;
    const int an = m_foto.width(), al = m_foto.height();
    const QPointF a(x0 * an, y0 * al), b(x1 * an, y1 * al);
    const qreal r = radio * qMax(an, al);
    // Sin huecos entre toque y toque, pero sin repetir lo que ya se cogió.
    const int pasos = qMax(1, int(std::ceil(QLineF(a, b).length() / qMax<qreal>(2, r * 0.45))));
    for (int k = a == b ? pasos : 1; k <= pasos; ++k) {
        QRect sitio;
        const QImage m = alcanzar(m_foto, a + (b - a) * k / pasos, r, alcance, &sitio);
        for (int y = 0; y < m.height(); ++y) {
            const uchar *q = m.constScanLine(y);
            uchar *f = m_pintado.scanLine(sitio.y() + y) + sitio.x();
            for (int x = 0; x < m.width(); ++x) {
                if (q[x] == 0) continue;
                // De donde estuviera hacia un lado, tanto como diga la máscara.
                f[x] = uchar(f[x] + ((dejar ? 255 : 0) - f[x]) * q[x] / 255);
            }
        }
    }
    m_cambiado = true;
    emit estado();
    rehacer();
}

void Retoque::tantear(qreal x, qreal y, qreal radio, qreal alcance)
{
    QRect sitio;
    const QImage m = radio > 0 && !m_foto.isNull()
                         ? alcanzar(m_foto, QPointF(x * m_foto.width(), y * m_foto.height()), radio * qMax(m_foto.width(), m_foto.height()), alcance, &sitio)
                         : QImage();
    if (m.isNull() && m_tanteo.isNull()) return;
    m_tanteo = QImage();
    if (!m.isNull()) {
        m_tanteo = QImage(m.size(), QImage::Format_ARGB32_Premultiplied);
        for (int j = 0; j < m.height(); ++j) {
            const uchar *q = m.constScanLine(j);
            QRgb *f = reinterpret_cast<QRgb *>(m_tanteo.scanLine(j));
            // El canto, más marcado que el relleno: es lo que hay que ver.
            for (int i = 0; i < m.width(); ++i) {
                const bool canto = q[i] > 100
                    && (i == 0 || j == 0 || i + 1 == m.width() || j + 1 == m.height() || q[i - 1] <= 100 || q[i + 1] <= 100
                        || m.constScanLine(j - 1)[i] <= 100 || m.constScanLine(j + 1)[i] <= 100);
                f[i] = qPremultiply(qRgba(m_tinte.red(), m_tinte.green(), m_tinte.blue(), canto ? 235 : q[i] * 90 / 255));
            }
        }
    }
    m_dondeTanteo = sitio;
    m_tanteoNuevo = true;
    update();
}

void Retoque::apuntarPaso()
{
    if (m_foto.isNull()) return;
    m_pasos.append({ m_mascara, m_pintado, m_m });
    if (m_pasos.size() > PASOS) m_pasos.removeFirst();
    emit estado();
}

void Retoque::deshacerPaso()
{
    if (m_pasos.isEmpty()) return;
    const Paso p = m_pasos.takeLast();
    m_mascara = p.mascara;
    m_pintado = p.pintado;
    m_m = p.m;
    emit mandos();
    emit estado();
    rehacer();
}

void Retoque::reiniciar()
{
    if (m_foto.isNull()) return;
    apuntarPaso();
    m_pintado.fill(128);
    m_m = {};
    m_cambiado = true;
    emit mandos();
    emit estado();
    rehacer();
}

QString Retoque::sacarTrozo(qreal x, qreal y, qreal ancho, qreal alto)
{
    const QRectF r = QRectF(x, y, ancho, alto).normalized() & QRectF(0, 0, 1, 1);
    if (m_foto.isNull() || r.width() < 0.02 || r.height() < 0.02) return {};
    // De la foto entera y no de la reducida: mirar de cerca es para esto.
    const QImage img = leerOriginal(m_original);
    const QRect px = QRectF(r.x() * img.width(), r.y() * img.height(), r.width() * img.width(), r.height() * img.height()).toAlignedRect() & img.rect();
    if (px.width() < 8 || px.height() < 8) return {};
    QDir().mkpath(m_carpeta);
    QImage t = img.copy(px);
    if (qMax(t.width(), t.height()) > 2048) t = t.scaled(2048, 2048, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    const QString ruta = base() + QStringLiteral("-trozo.png");
    if (!t.convertToFormat(QImage::Format_RGB32).save(ruta)) return {};
    m_trozo = r;
    return ruta;
}

void Retoque::ponerTrozo(const QString &ruta)
{
    const QImage t = gris(QImage(ruta));
    if (t.isNull() || m_mascara.isNull() || m_trozo.isEmpty()) return;
    apuntarPaso();
    // A la medida de la foto si la máscara era menor: lo nuevo trae detalle.
    if (m_mascara.width() < m_foto.width()) m_mascara = gris(m_mascara.scaled(m_foto.size(), Qt::IgnoreAspectRatio, Qt::SmoothTransformation));
    const int an = m_mascara.width(), al = m_mascara.height();
    const QRect d = QRectF(m_trozo.x() * an, m_trozo.y() * al, m_trozo.width() * an, m_trozo.height() * al).toAlignedRect() & m_mascara.rect();
    QPainter p(&m_mascara);
    p.setRenderHint(QPainter::SmoothPixmapTransform);
    p.drawImage(d, t);
    p.end();
    // Lo pintado ahí era sobre lo de antes.
    QPainter q(&m_pintado);
    q.fillRect(QRectF(m_trozo.x() * m_pintado.width(), m_trozo.y() * m_pintado.height(),
                      m_trozo.width() * m_pintado.width(), m_trozo.height() * m_pintado.height()), QColor(128, 128, 128));
    q.end();
    m_trozo = {};
    m_cambiado = true;
    emit estado();
    rehacer();
}

void Retoque::guardar(const QString &carpetaVersiones)
{
    if (m_foto.isNull() || m_guardando) return;
    m_guardando = true;
    emit estado();
    QDir().mkpath(carpetaVersiones);
    QDir().mkpath(m_carpeta);
    const QString ruta = carpetaVersiones + QLatin1Char('/') + QUuid::createUuid().toString(QUuid::WithoutBraces) + QStringLiteral(".png");
    QPointer<Retoque> yo(this);
    QThreadPool::globalInstance()->start([yo, ruta, original = m_original, mascara = m_mascara, pintado = m_pintado, m = m_m, base = base()] {
        const bool bien = componer(leerOriginal(original), mascara, pintado, m).save(ruta, "PNG");
        if (bien) {
            mascara.save(base + QStringLiteral(".png"));
            pintado.save(base + QStringLiteral("-pintado.png"));
            QSaveFile f(base + QStringLiteral(".json"));
            if (f.open(QIODevice::WriteOnly)) {
                f.write(QJsonDocument(QJsonObject { { QStringLiteral("cuanto"), m.cuanto }, { QStringLiteral("dureza"), m.dureza },
                                                    { QStringLiteral("margen"), m.margen }, { QStringLiteral("halo"), m.halo } }).toJson());
                f.commit();
            }
        }
        QMetaObject::invokeMethod(yo.data(), [yo, bien, ruta] {
            if (!yo) return;
            yo->m_guardando = false;
            emit yo->estado();
            emit yo->guardado(bien ? ruta : QString());
        }, Qt::QueuedConnection);
    });
}
