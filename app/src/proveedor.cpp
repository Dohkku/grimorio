#include "proveedor.h"

#include "pixeles.h"

#include "modelo.h"
#include "original.h"

#include <QBuffer>
#include <QCoreApplication>
#include <QFile>
#include <QImage>
#include <QImageReader>
#include <QPainter>
#include <QPainterPath>
#include <QQuickImageResponse>
#include <QRunnable>
#include <QThreadPool>
#include <QtGlobal>

#include <atomic>

namespace {

/// Máscara de esquinas en nueve trozos: todo es del color de fondo salvo el
/// interior redondeado, que es transparente. Se superpone a cada celda con un
/// BorderImage, así que una sola textura redondea las esquinas de la malla
/// entera sin necesidad de shaders propios.
///
/// El Qt 6.4 de Ubuntu viene sin qsb ni QtShaderTools, así que un ShaderEffect
/// con una SDF no se puede compilar sin añadir otro paquete de desarrollo. Este
/// truco da el mismo resultado mientras el fondo sea plano, que es el caso.
QImage mascaraEsquinas(qreal radio, const QColor &fondo)
{
    const int r = qMax(1, qRound(radio));
    const int lado = r * 2 + 2;
    QImage img(lado, lado, QImage::Format_ARGB32_Premultiplied);
    img.fill(fondo);
    QPainter p(&img);
    p.setRenderHint(QPainter::Antialiasing, true);
    p.setCompositionMode(QPainter::CompositionMode_Source);
    QPainterPath camino;
    camino.addRoundedRect(QRectF(0, 0, lado, lado), r, r);
    p.fillPath(camino, Qt::transparent);
    return img;
}

/// Un cuadrado de ruido para poner encima de la luz de ambiente.
///
/// Los degradados oscuros y anchos se ven a escalones en una pantalla de ocho
/// bits por canal: entre un gris y el siguiente caben cuarenta píxeles. Un
/// grano finísimo encima los deshace, y de paso da esa textura de papel de
/// cristal esmerilado. Blanco y negro mezclados, con alfa, para que valga en
/// un tema oscuro y en uno claro; la opacidad la pone el tema (`grano`).
QImage cuadroDeGrano()
{
    constexpr int lado = 160;
    QImage img(lado, lado, QImage::Format_ARGB32_Premultiplied);
    quint32 semilla = 0x9e3779b9u;
    for (int y = 0; y < lado; ++y) {
        auto *fila = reinterpret_cast<QRgb *>(img.scanLine(y));
        for (int x = 0; x < lado; ++x) {
            // xorshift: siempre el mismo grano, sin depender de rand().
            semilla ^= semilla << 13;
            semilla ^= semilla >> 17;
            semilla ^= semilla << 5;
            const int a = int(semilla & 0xff);
            const int v = (semilla >> 8) & 1 ? 255 : 0;
            fila[x] = qPremultiply(qRgba(v, v, v, a));
        }
    }
    return img;
}

/// Una mancha de luz redonda de un color, para la luz de ambiente.
///
/// Pequeña a propósito: es un degradado sin detalle y se estira a lo que haga
/// falta sin que se note. Los pasos van hacia el **mismo color** sin alfa y no
/// hacia transparente a secas, que es negro sin alfa: en un tema claro el
/// borde de la mancha salía gris sucio.
QImage manchaDeLuz(const QColor &color)
{
    constexpr int lado = 256;
    QImage img(lado, lado, QImage::Format_ARGB32_Premultiplied);
    img.fill(Qt::transparent);
    QPainter p(&img);
    QRadialGradient g(QPointF(lado / 2.0, lado / 2.0), lado / 2.0);
    // Una caída parecida a la de una gaussiana, en vez de la recta de dos
    // paradas, que deja un cono con el borde marcado.
    static constexpr qreal pasos[][2] = { { 0.0, 1.0 }, { 0.2, 0.86 }, { 0.4, 0.58 },
                                          { 0.6, 0.3 }, { 0.8, 0.1 }, { 1.0, 0.0 } };
    for (const auto &[t, a] : pasos) {
        QColor c = color;
        c.setAlphaF(color.alphaF() * a);
        g.setColorAt(t, c);
    }
    p.fillRect(img.rect(), g);
    return img;
}

/// La sombra de algo redondeado que flota, en nueve trozos.
///
/// Sin `QtQuick.Effects` (el Qt 6.4 de Ubuntu no lo trae) no hay sombras de
/// verdad en la escena, así que se pinta una vez aquí: un rectángulo redondo
/// difuminado con tres pasadas de caja, que es casi una gaussiana. La deja
/// estirada un `BorderImage` del tamaño que haga falta, y una sola textura vale
/// para todos los paneles del mismo radio.
QImage sombraRedonda(qreal radio, qreal difuminado, const QColor &color)
{
    const int r = qMax(1, qRound(radio));
    const int d = qBound(1, qRound(difuminado), 64);
    const int lado = 2 * (r + 2 * d) + 2;
    QImage alfa(lado, lado, QImage::Format_Alpha8);
    alfa.fill(0);
    {
        QPainter p(&alfa);
        p.setRenderHint(QPainter::Antialiasing, true);
        QPainterPath camino;
        camino.addRoundedRect(QRectF(2 * d, 2 * d, lado - 4 * d, lado - 4 * d), r, r);
        p.fillPath(camino, Qt::black);
    }
    // Tres pasadas de caja en cada sentido.
    const int caja = qMax(1, d / 2);
    QVector<int> tmp(lado);
    for (int pasada = 0; pasada < 3; ++pasada) {
        for (int eje = 0; eje < 2; ++eje) {
            for (int i = 0; i < lado; ++i) {
                const auto at = [&](int j) -> uchar & {
                    return eje == 0 ? alfa.scanLine(i)[j] : alfa.scanLine(j)[i];
                };
                int suma = 0;
                for (int j = -caja; j <= caja; ++j) suma += at(qBound(0, j, lado - 1));
                for (int j = 0; j < lado; ++j) {
                    tmp[j] = suma / (2 * caja + 1);
                    suma += at(qMin(lado - 1, j + caja + 1)) - at(qMax(0, j - caja));
                }
                for (int j = 0; j < lado; ++j) at(j) = uchar(tmp[j]);
            }
        }
    }
    QImage img(lado, lado, QImage::Format_ARGB32_Premultiplied);
    for (int y = 0; y < lado; ++y) {
        const uchar *a = alfa.constScanLine(y);
        auto *fila = reinterpret_cast<QRgb *>(img.scanLine(y));
        for (int x = 0; x < lado; ++x)
            fila[x] = qPremultiply(qRgba(color.red(), color.green(), color.blue(),
                                         a[x] * color.alpha() / 255));
    }
    return img;
}

/// Decodifica ya al tamaño pedido, en vez de entera y encogida después.
///
/// `QImageReader::setScaledSize` llega hasta el decodificador de JPEG, que sabe
/// reconstruir la imagen a la mitad, a un cuarto o a un octavo directamente
/// desde los coeficientes, sin calcular los píxeles que luego tiraría. Antes se
/// decodificaba la miniatura entera de 320 px y se encogía con
/// `SmoothTransformation`: dos pasadas completas por cada celda pequeña.
///
/// Mismo contrato que tenía: se respeta el alto pedido y, si no hay, el ancho;
/// y solo se encoge, nunca se agranda.
/// Una baldosa de lo de detrás: "claro" u "oscuro", un tablero de cuadros de
/// `lado`; si no, el color `rrggbb`.
QImage baldosa(const QString &cual, int lado)
{
    const bool claro = cual == QLatin1String("claro");
    if (!claro && cual != QLatin1String("oscuro")) {
        const QColor liso(QLatin1Char('#') + cual);
        QImage img(8, 8, QImage::Format_RGB32);
        img.fill(liso.isValid() ? liso : QColor(Qt::black));
        return img;
    }
    lado = qBound(2, lado, 256);
    QImage img(lado * 2, lado * 2, QImage::Format_RGB32);
    img.fill(claro ? QColor(0xff, 0xff, 0xff) : QColor(0x1d, 0x1d, 0x20));
    QPainter p(&img);
    const QColor otro = claro ? QColor(0xcc, 0xcc, 0xcc) : QColor(0x3a, 0x3a, 0x40);
    p.fillRect(0, 0, lado, lado, otro);
    p.fillRect(lado, lado, lado, lado, otro);
    return img;
}

/// Una miniatura transparente, con lo elegido en los ajustes por detrás. Va ya
/// pintado y no debajo en la celda: así la galería no carga con otra pieza por
/// cada una de sus celdas, que casi nunca haría falta.
QImage conVacio(const QImage &img, const QString &modo)
{
    if (!img.hasAlphaChannel() || modo == QLatin1String("nada")) return img;
    const QImage mia = img.convertToFormat(QImage::Format_ARGB32);
    const Pixeles::Mirada m = Pixeles::mirar(mia);
    const QString cual = modo == QLatin1String("blanco") ? QStringLiteral("ffffff")
                         : modo == QLatin1String("negro") ? QStringLiteral("000000")
                         : modo == QLatin1String("contraste") ? m.contraste
                         : m.clara ? QStringLiteral("oscuro") : QStringLiteral("claro");
    QImage sale(mia.size(), QImage::Format_RGB32);
    QPainter p(&sale);
    p.fillRect(sale.rect(), QBrush(baldosa(cual, qMax(3, qRound(qMax(mia.width(), mia.height()) / 32.0)))));
    p.drawImage(0, 0, mia);
    return sale;
}

QImage leerAlTamano(QImageReader &lector, const QSize &pedido)
{
    const QSize entera = lector.size();
    if (entera.isValid() && !entera.isEmpty()) {
        QSize destino;
        if (pedido.height() > 0 && pedido.height() < entera.height())
            destino = QSize(qMax(1, qRound(qreal(entera.width()) * pedido.height() / entera.height())),
                            pedido.height());
        else if (pedido.width() > 0 && pedido.width() < entera.width())
            destino = QSize(pedido.width(),
                            qMax(1, qRound(qreal(entera.height()) * pedido.width() / entera.width())));
        if (destino.isValid())
            lector.setScaledSize(destino);
    }
    return lector.read();
}

class Respuesta : public QQuickImageResponse {
public:
    /// Qt lo llama cuando la celda que pidió la imagen ya no la quiere: se ha
    /// salido de pantalla con un desplazamiento rápido, o ha cambiado de
    /// elemento. Llega desde el hilo de carga de Qt, por eso es atómico.
    void cancel() override { m_cancelada.store(true, std::memory_order_relaxed); }
    bool cancelada() const { return m_cancelada.load(std::memory_order_relaxed); }

    void terminar(const QImage &img)
    {
        m_img = img;
        emit finished();
    }
    void fallar(const QString &motivo)
    {
        m_error = motivo;
        emit finished();
    }
    QQuickTextureFactory *textureFactory() const override
    {
        return QQuickTextureFactory::textureFactoryForImage(m_img);
    }
    QString errorString() const override { return m_error; }

private:
    QImage m_img;
    QString m_error;
    std::atomic<bool> m_cancelada { false };
};

/// Si la respuesta ya no hace falta, la cierra sin trabajar y dice que sí.
///
/// Lo que Qt todavía no nos ha pedido ya lo descarta él solo. Esto cubre lo que
/// sí llegó a la cola del reparto: sin mirarlo, una celda que ya ha pasado de
/// largo se decodificaba igual y las que de verdad están en pantalla esperaban
/// detrás. Con miniaturas pequeñas y una máquina holgada casi nunca ocurre —en
/// el banco de cien mil salen de cero a una decena por pasada—; con
/// previsualizaciones u originales, que tardan, o con el procesador ocupado,
/// es donde ahorra. Se mira justo antes de decodificar, que es lo que cuesta.
/// Aun cancelada hay que emitir `finished`: es la señal con la que Qt suelta la
/// respuesta.
bool descartarSiCancelada(Proveedor *prov, Respuesta *resp)
{
    if (!resp->cancelada())
        return false;
    if (prov) prov->contarCancelada();
    QMetaObject::invokeMethod(
        resp, [r = resp] { r->fallar(QStringLiteral("cancelada")); }, Qt::QueuedConnection);
    return true;
}

} // namespace

/// Decodifica una miniatura de la malla desde el pack mapeado en memoria.
class TareaMalla : public QRunnable {
public:
    TareaMalla(Proveedor *prov, Respuesta *resp, const GrimVista *vista, int indice,
               const QSize &pedido, QString vacio)
        : m_prov(prov), m_resp(resp), m_vista(vista), m_indice(indice), m_pedido(pedido), m_vacio(std::move(vacio))
    {
        setAutoDelete(true);
    }

    ~TareaMalla() override
    {
        // La referencia a la vista se toma al encolar y se suelta aquí, pase lo
        // que pase: mientras esta tarea exista, los bytes del pack no se van.
        if (m_vista) grim_vista_soltar(m_vista);
    }

    void run() override
    {
        if (descartarSiCancelada(m_prov, m_resp))
            return;
        uint32_t len = 0;
        const uint8_t *bytes = grim_vista_thumb(m_vista, size_t(m_indice), &len);
        if (!bytes || len == 0) {
            m_prov->contarFallo();
            // Sin miniatura no es un error de verdad: la celda se queda con su
            // color dominante.
            QMetaObject::invokeMethod(
                m_resp, [r = m_resp] { r->fallar(QCoreApplication::translate("Proveedor", "sin miniatura")); },
                Qt::QueuedConnection);
            return;
        }
        // `fromRawData` evita copiar: los bytes viven en el pack mapeado y no se
        // mueven mientras esta tarea tenga tomada la vista.
        QByteArray crudo =
            QByteArray::fromRawData(reinterpret_cast<const char *>(bytes), int(len));
        QBuffer buf(&crudo);
        buf.open(QIODevice::ReadOnly);
        QImageReader lector(&buf, len > 3 && bytes[0] == 0x89 ? "PNG" : "JPEG");
        // El tamaño que pide QML se respeta, que es el contrato de un proveedor
        // de imágenes. Devolver siempre la miniatura entera funcionaba de vista
        // —Qt la encoge al pintar— pero deja sin efecto `sourceSize`, y de ahí
        // salía que pedir una imagen diminuta para difuminarla no difuminara
        // nada. Solo se encoge: agrandar aquí sería gastar memoria de textura
        // para no enseñar un píxel más.
        const QImage img = conVacio(leerAlTamano(lector, m_pedido), m_vacio);
        if (img.isNull()) {
            m_prov->contarFallo();
            QMetaObject::invokeMethod(
                m_resp, [r = m_resp] { r->fallar(QStringLiteral("JPEG ilegible")); },
                Qt::QueuedConnection);
            return;
        }
        m_prov->contarDecodificada();
        QMetaObject::invokeMethod(
            m_resp, [r = m_resp, img] { r->terminar(img); }, Qt::QueuedConnection);
    }

private:
    Proveedor *m_prov;
    Respuesta *m_resp;
    const GrimVista *m_vista;
    int m_indice;
    QSize m_pedido;
    QString m_vacio;
};

/// Carga la previsualización de 1024 px desde disco, para el visor.
class TareaVisor : public QRunnable {
public:
    TareaVisor(Proveedor *prov, Respuesta *resp, QString ruta, const QSize &pedido)
        : m_prov(prov), m_resp(resp), m_ruta(std::move(ruta)), m_pedido(pedido)
    {
        setAutoDelete(true);
    }

    void run() override
    {
        if (descartarSiCancelada(m_prov, m_resp))
            return;
        // Desde el archivo y al tamaño pedido, si se pide alguno: el visor no
        // lo pide hoy, pero quien lo haga no paga una previa entera de 1024 px.
        QImageReader lector(m_ruta);
        // La de algo transparente es PNG aunque se llame .jpg.
        lector.setDecideFormatFromContent(true);
        const QImage img = leerAlTamano(lector, m_pedido);
        if (img.isNull()) {
            m_prov->contarFallo();
            QMetaObject::invokeMethod(
                m_resp,
                [r = m_resp, ruta = m_ruta] {
                    r->fallar(QCoreApplication::translate("Proveedor", "no pude leer %1").arg(ruta));
                },
                Qt::QueuedConnection);
            return;
        }
        m_prov->contarDecodificada();
        QMetaObject::invokeMethod(
            m_resp, [r = m_resp, img] { r->terminar(img); }, Qt::QueuedConnection);
    }

private:
    Proveedor *m_prov;
    Respuesta *m_resp;
    QString m_ruta;
    QSize m_pedido;
};

/// Carga el original entero, para acercarse en el visor hasta el píxel.
class TareaOriginal : public QRunnable {
public:
    TareaOriginal(Respuesta *resp, QString ruta) : m_resp(resp), m_ruta(std::move(ruta))
    {
        setAutoDelete(true);
    }

    void run() override
    {
        if (descartarSiCancelada(nullptr, m_resp))
            return;
        const QImage img = leerOriginal(m_ruta);
        if (img.isNull()) {
            QMetaObject::invokeMethod(
                m_resp,
                [r = m_resp, ruta = m_ruta] {
                    r->fallar(QCoreApplication::translate("Proveedor", "no pude abrir %1").arg(ruta));
                },
                Qt::QueuedConnection);
            return;
        }
        QMetaObject::invokeMethod(
            m_resp, [r = m_resp, img] { r->terminar(img); }, Qt::QueuedConnection);
    }

private:
    Respuesta *m_resp;
    QString m_ruta;
};

Proveedor::Proveedor(Modelo *modelo) : m_modelo(modelo) { }

QString Proveedor::rutaPrevia(const GrimVista *v, int indice)
{
    if (!v) return {};
    // La ruta la da el núcleo. Reconstruirla aquí sería tener el reparto de
    // carpetas escrito en dos sitios, y un día dejarían de coincidir.
    uint8_t buf[4096];
    const uint32_t n = grim_vista_previa(v, size_t(indice), buf, sizeof(buf));
    if (n == 0) return {};
    return QString::fromUtf8(reinterpret_cast<const char *>(buf), int(n));
}

int Proveedor::indiceDe(const GrimVista *v, const QString &id)
{
    if (!v || id.isEmpty()) return -1;
    const QByteArray b = id.toUtf8();
    const size_t i = grim_vista_indice_de(v, reinterpret_cast<const uint8_t *>(b.constData()),
                                          uint32_t(b.size()));
    return i == SIZE_MAX ? -1 : int(i);
}

/// La URL lleva el **id del elemento**, no su posición en la malla.
///
/// Costó encontrarlo: el caché de imágenes de Qt tiene por clave la URL, así
/// que con la posición dentro, filtrar la biblioteca hacía que la celda 4 de la
/// vista nueva sirviera la miniatura de la celda 4 de la vista vieja. Se veía
/// como cajas con la foto de otro dentro, y solo al filtrar.
///
/// Con el id, además, el caché sobrevive a un cambio de filtro: volver a una
/// búsqueda anterior ya no vuelve a decodificar nada.
QQuickImageResponse *Proveedor::requestImageResponse(const QString &pedida, const QSize &pedido)
{
    auto *resp = new Respuesta;
    // Detrás de `?` va una cuenta, para que Qt no saque de su caché la cara
    // vieja de algo que ha cambiado, y qué se pinta detrás de lo transparente
    // (ver `cara` en Ventana).
    const QString vacio = pedida.section(QLatin1Char('?'), 1).section(QLatin1Char('-'), 1);
    const QString id = pedida.section(QLatin1Char('?'), 0, 0);

    if (id.startsWith(QLatin1String("esquinas/"))) {
        // Síncrona: son unas decenas de bytes compartidos por toda la malla, y
        // hacerla esperar en la cola provocaría un parpadeo de esquinas
        // cuadradas en el primer fotograma. `esquinas/<radio>/<fondo sin #>`.
        const QStringList partes = id.split(QLatin1Char('/'));
        const qreal radio = partes.value(1).toDouble();
        const QColor fondo(QLatin1Char('#') + partes.value(2));
        resp->terminar(mascaraEsquinas(radio, fondo.isValid() ? fondo : QColor(Qt::black)));
        return resp;
    }

    if (id.startsWith(QLatin1String("luz/"))) {
        const QColor color(QLatin1Char('#') + id.mid(4));
        resp->terminar(manchaDeLuz(color.isValid() ? color : QColor(Qt::transparent)));
        return resp;
    }
    if (id.startsWith(QLatin1String("vacio/"))) {
        // Lo que se ve por donde una imagen no tiene nada: `vacio/claro/<lado>`
        // y `vacio/oscuro/<lado>`, un tablero; o `vacio/<rrggbb>`, liso. Se
        // repite como baldosa, así que basta con la baldosa.
        const QStringList partes = id.split(QLatin1Char('/'));
        resp->terminar(baldosa(partes.value(1), partes.value(2).toInt()));
        return resp;
    }
    if (id == QLatin1String("grano")) {
        resp->terminar(cuadroDeGrano());
        return resp;
    }
    if (id.startsWith(QLatin1String("sombra/"))) {
        // `sombra/<radio>/<difuminado>/<argb sin #>`. Síncrona como las
        // esquinas: es pequeña y sin ella el panel sale un instante sin sombra.
        const QStringList partes = id.split(QLatin1Char('/'));
        const QColor color(QLatin1Char('#') + partes.value(3));
        resp->terminar(sombraRedonda(partes.value(1).toDouble(), partes.value(2).toDouble(),
                                     color.isValid() ? color : QColor(Qt::transparent)));
        return resp;
    }

    // Un archivo por su ruta, sin pasar por la vista: las versiones de una pila
    // no salen en la malla, así que la vista no las conoce y por id no se
    // encontraban —el visor se quedaba en negro al elegir una—. La ruta viene
    // en base64url (ver `Nucleo::imagenDeRuta`) para que ni un «#» ni un «%»
    // en el nombre la partan por el camino.
    if (id.startsWith(QLatin1String("archivo/"))) {
        const QString ruta = QString::fromUtf8(QByteArray::fromBase64(
            id.mid(8).toLatin1(),
            QByteArray::Base64UrlEncoding | QByteArray::OmitTrailingEquals));
        if (ruta.isEmpty() || !QFile::exists(ruta)) {
            resp->fallar(QCoreApplication::translate("Proveedor", "no existe: %1").arg(ruta));
            return resp;
        }
        QThreadPool::globalInstance()->start(new TareaOriginal(resp, ruta));
        return resp;
    }

    // Una sola vista para todo lo que viene: buscar la posición y decodificar.
    //
    // Antes se buscaba la posición en la vista que hubiera publicada y luego
    // se tomaba otra referencia para decodificar. Este método corre en el
    // hilo de carga de imágenes; si entre las dos cosas el hilo de la
    // interfaz cambiaba de vista —cambiar rápido de carpeta—, la posición de
    // la vieja se leía en la nueva y salía la miniatura de otro elemento. Y
    // como el caché de Qt la guarda con la URL del id pedido, se quedaba
    // pegada: test2 enseñaba la foto de un elemento de TEST.
    const GrimVista *mia = m_modelo->tomarVista();

    if (id.startsWith(QLatin1String("original/"))) {
        const int i = indiceDe(mia, id.mid(9));
        QString ruta;
        if (i >= 0) {
            uint8_t buf[4096];
            const uint32_t n = grim_vista_ruta(mia, size_t(i), buf, sizeof(buf));
            ruta = QString::fromUtf8(reinterpret_cast<const char *>(buf), int(n));
        }
        if (mia) grim_vista_soltar(mia);
        if (ruta.isEmpty()) {
            resp->fallar(QCoreApplication::translate("Proveedor", "no está en la vista: %1").arg(id));
            return resp;
        }
        QThreadPool::globalInstance()->start(new TareaOriginal(resp, ruta));
        return resp;
    }

    if (id.startsWith(QLatin1String("previa/"))) {
        const int i = indiceDe(mia, id.mid(7));
        const QString ruta = i >= 0 ? rutaPrevia(mia, i) : QString();
        if (ruta.isEmpty() || !QFile::exists(ruta)) {
            // Una biblioteca importada por una versión antigua puede no tener
            // previsualizaciones. El visor no se queda en blanco por eso: se
            // sirve la miniatura, que se ve peor pero se ve. El aviso sale una
            // sola vez, no una por imagen.
            if (!m_avisadoSinPrevias.loadRelaxed()) {
                m_avisadoSinPrevias.storeRelaxed(1);
                qWarning("esta biblioteca no tiene previsualizaciones de 1024 px; "
                         "el visor usará las miniaturas hasta que se regeneren");
            }
            if (i < 0) {
                if (mia) grim_vista_soltar(mia);
                resp->fallar(QCoreApplication::translate("Proveedor", "no está en la vista: %1").arg(id));
                return resp;
            }
            QThreadPool::globalInstance()->start(new TareaMalla(this, resp, mia, i, pedido, vacio));
            return resp;
        }
        if (mia) grim_vista_soltar(mia);
        QThreadPool::globalInstance()->start(new TareaVisor(this, resp, ruta, pedido));
        return resp;
    }

    const int indice = indiceDe(mia, id);
    if (indice < 0) {
        // No estar en la vista no se recuerda: Qt no guarda en caché un fallo,
        // así que cuando la celda vuelva a pedirlo con la vista buena, saldrá.
        if (mia) grim_vista_soltar(mia);
        resp->fallar(QCoreApplication::translate("Proveedor", "no está en la vista: %1").arg(id));
        return resp;
    }
    // La tarea se queda con la referencia y la suelta al terminar: mientras
    // decodifica, los bytes del pack de esa vista no se van.
    QThreadPool::globalInstance()->start(new TareaMalla(this, resp, mia, indice, pedido, vacio));
    return resp;
}
