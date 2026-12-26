#include "pixeles.h"

#include "original.h"

#include <QPointer>
#include <QThreadPool>
#include <QtMath>
#include <cmath>

/// Una muestra de los píxeles basta: medio millón, como mucho.
Pixeles::Mirada Pixeles::mirar(const QImage &img)
{
    Pixeles::Mirada m;
    const int paso = qMax(1, int(std::sqrt(double(img.width()) * img.height() / 500000.0)));
    double n = 0, luz = 0, x = 0, y = 0;
    qint64 huecos = 0, vistos = 0;
    for (int j = 0; j < img.height(); j += paso) {
        const QRgb *fila = reinterpret_cast<const QRgb *>(img.constScanLine(j));
        for (int i = 0; i < img.width(); i += paso) {
            ++vistos;
            const int a = qAlpha(fila[i]);
            if (a < 250) ++huecos;
            if (a < 128) continue;
            const QColor c = QColor::fromRgb(fila[i]).toHsv();
            n += 1;
            luz += qGray(fila[i]);
            if (c.hsvHue() < 0) continue;
            const double peso = c.hsvSaturationF() * c.valueF();
            x += std::cos(c.hsvHue() * M_PI / 180) * peso;
            y += std::sin(c.hsvHue() * M_PI / 180) * peso;
        }
    }
    // Unos píxeles de borde suavizado no son un hueco.
    m.hueco = huecos * 500 > vistos;
    m.clara = n > 0 && luz / n > 128;
    // El tono de enfrente. Sin color propio, magenta: es el que menos sale.
    const int tono = n > 0 && std::hypot(x, y) / n > 0.03 ? (int(std::atan2(y, x) * 180 / M_PI) + 540) % 360 : 310;
    m.contraste = QColor::fromHsv(tono, 200, m.clara ? 120 : 235).name().mid(1);
    return m;
}

void Pixeles::cargar(const QUrl &url)
{
    if (url == m_fuente) return;
    m_fuente = url;
    m_imagen = QImage();
    m_mirada = {};
    const quint64 vuelta = ++m_vuelta;
    emit cambio();
    if (!url.isLocalFile()) return;

    QPointer<Pixeles> yo(this);
    const QString ruta = url.toLocalFile();
    QThreadPool::globalInstance()->start([yo, ruta, vuelta] {
        // Igual que la imagen del visor —la misma lectura—: si una foto viene
        // girada en su EXIF, las coordenadas tienen que ser las de lo que se ve.
        QImage img = leerOriginal(ruta);
        const bool alfa = img.hasAlphaChannel();
        if (!img.isNull()) img = img.convertToFormat(QImage::Format_ARGB32);
        const Mirada mirada = alfa ? mirar(img) : Mirada();
        QMetaObject::invokeMethod(
            yo.data(),
            [yo, img, mirada, vuelta] {
                if (!yo || vuelta != yo->m_vuelta) return;
                yo->m_imagen = img;
                yo->m_mirada = mirada;
                emit yo->cambio();
            },
            Qt::QueuedConnection);
    });
}

void Pixeles::soltar()
{
    ++m_vuelta;
    m_fuente = QUrl();
    m_imagen = QImage();
    m_mirada = {};
    emit cambio();
}

QString Pixeles::hex(int x, int y) const
{
    if (m_imagen.isNull() || x < 0 || y < 0 || x >= m_imagen.width() || y >= m_imagen.height())
        return {};
    const QColor c = QColor::fromRgba(m_imagen.pixel(x, y));
    QString s = c.name(QColor::HexRgb);
    // Como se escribe en la web y en los editores: el alfa al final, no al
    // principio como lo da Qt.
    if (c.alpha() < 255) s += QStringLiteral("%1").arg(c.alpha(), 2, 16, QLatin1Char('0'));
    return s;
}
