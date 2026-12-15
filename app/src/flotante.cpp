#include "flotante.h"

#include "ajustes.h"
#include "derivados.h"
#include "fotogramas.h"
#include "grimorio.h"
#include "onda.h"
#include "original.h"
#include "salida.h"
#include "tema.h"
#include "visor3d.h"

#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QProcessEnvironment>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickImageProvider>
#include <QQuickWindow>
#include <QTextStream>

namespace {

/// La única imagen, ya leída.
class Unica : public QQuickImageProvider {
public:
    explicit Unica(const QImage &img) : QQuickImageProvider(QQuickImageProvider::Image), m_img(img) {}
    QImage requestImage(const QString &, QSize *tam, const QSize &) override
    {
        if (tam) *tam = m_img.size();
        return m_img;
    }

private:
    QImage m_img;
};

/// Más grande que esto no cabe en la textura de muchas tarjetas, y en una
/// ventana que flota no se nota.
constexpr int LADO_MAXIMO = 4096;

} // namespace

void Flotantes::abrir(const QVariantMap &dato)
{
    QJsonObject o = QJsonObject::fromVariantMap(dato);
    o.insert(QStringLiteral("url"), dato.value(QStringLiteral("url")).toUrl().toString(QUrl::FullyEncoded));
    o.insert(QStringLiteral("raiz"), m_raiz);
    QProcess p;
    p.setProgram(QCoreApplication::applicationFilePath());
    p.setArguments({ QStringLiteral("--flotar"),
                     QString::fromUtf8(QJsonDocument(o).toJson(QJsonDocument::Compact)) });
    QProcessEnvironment e = QProcessEnvironment::systemEnvironment();
#ifdef Q_OS_LINUX
    if (QGuiApplication::platformName().startsWith(QLatin1String("wayland"))
        && !e.value(QStringLiteral("DISPLAY")).isEmpty())
        e.insert(QStringLiteral("QT_QPA_PLATFORM"), QStringLiteral("xcb"));
#endif
    p.setProcessEnvironment(e);
    if (!p.startDetached()) emit aviso(tr("no pude abrir la ventana flotante"), true);
}

bool esFlotante(const QStringList &argv)
{
    return argv.size() >= 2 && argv.at(1) == QLatin1String("--flotar");
}

int correrFlotante(QGuiApplication &app)
{
    QVariantMap dato = QJsonDocument::fromJson(app.arguments().value(2).toUtf8()).object().toVariantMap();
    const QUrl url(dato.value(QStringLiteral("url")).toString());
    const QString ruta = url.toLocalFile();
    if (ruta.isEmpty()) {
        QTextStream(stderr) << "error: --flotar lo usa Grimorio por dentro\n";
        return 2;
    }
    const int familia = dato.value(QStringLiteral("familia")).toInt();
    const bool esImagen = familia == GRIM_IMAGEN || familia == GRIM_RAW;
    // La imagen, o la portada de lo que no lo es. También la de un PSD o un
    // RAW cuyo original no hay quien lea (`preview_path` en grimorio-core).
    const QString id = dato.value(QStringLiteral("id")).toString();
    const QString raiz = dato.value(QStringLiteral("raiz")).toString();
    QImage img;
    bool animada = false;
    if (esImagen) {
        QImageReader lector(ruta);
        animada = lector.supportsAnimation() && lector.imageCount() != 1;
        img = leerOriginal(ruta);
    }
    if (img.isNull())
        img = leerOriginal(QDir(raiz).filePath(QStringLiteral("thumbs/preview/%1/%2.jpg").arg(id.left(2), id)));
    if (qMax(img.width(), img.height()) > LADO_MAXIMO)
        img = img.scaled(LADO_MAXIMO, LADO_MAXIMO, Qt::KeepAspectRatio, Qt::SmoothTransformation);

    dato[QStringLiteral("url")] = url;
    dato[QStringLiteral("animada")] = animada;
    dato[QStringLiteral("hayImagen")] = !img.isNull();
    // De una imagen, lo que mide de verdad. De lo demás lo dice la biblioteca,
    // y si no lo sabe, la portada.
    if (!img.isNull() && (esImagen || dato.value(QStringLiteral("ancho")).toInt() <= 0
                          || dato.value(QStringLiteral("alto")).toInt() <= 0)) {
        dato[QStringLiteral("ancho")] = img.width();
        dato[QStringLiteral("alto")] = img.height();
    }
    if (dato.value(QStringLiteral("ancho")).toInt() <= 0 || dato.value(QStringLiteral("alto")).toInt() <= 0) {
        dato[QStringLiteral("ancho")] = 1280;
        dato[QStringLiteral("alto")] = 720;
    }

    Ajustes ajustes;
    Tema tema;
    QString e;
    if (!tema.cargar(QStringLiteral(":/temas/%1.json").arg(ajustes.tema()), &e))
        tema.cargar(QStringLiteral(":/temas/oscuro.json"), &e);
    Derivados derivados(raiz);
    Fotogramas fotogramas;
    SalidaSonido salidaSonido;
    SinPistas sinPistas;

    // Como la ventana grande (main.cpp): el visor 3D pinta con OpenGL.
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    qmlRegisterType<Onda>("Grimorio", 1, 0, "Onda");
    qmlRegisterType<Visor3D>("Grimorio", 1, 0, "Visor3D");
    QQmlApplicationEngine motor;
    motor.setUiLanguage(ajustes.idiomaEnUso());
    motor.addImageProvider(QStringLiteral("flotante"), new Unica(img)); // el motor lo adopta
    auto *ctx = motor.rootContext();
    ctx->setContextProperty(QStringLiteral("dato"), dato);
    ctx->setContextProperty(QStringLiteral("ajustes"), &ajustes);
    ctx->setContextProperty(QStringLiteral("tema"), &tema);
    ctx->setContextProperty(QStringLiteral("derivados"), &derivados);
    ctx->setContextProperty(QStringLiteral("fotogramas"), &fotogramas);
    ctx->setContextProperty(QStringLiteral("salidaSonido"), &salidaSonido);
    ctx->setContextProperty(QStringLiteral("ventana"),
                            QVariantMap { { QStringLiteral("pistas"), QVariant::fromValue(&sinPistas) } });
    ctx->setContextProperty(QStringLiteral("versionQt"), QString::fromLatin1(qVersion()));
    motor.load(QUrl(QStringLiteral("qrc:/qml/Flotante.qml")));
    if (motor.rootObjects().isEmpty()) return 1;
    return app.exec();
}
