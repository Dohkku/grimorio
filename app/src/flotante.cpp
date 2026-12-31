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
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <QHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMutex>
#include <QProcess>
#include <QProcessEnvironment>
#include <QQmlApplicationEngine>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQuickImageProvider>
#include <QQuickWindow>
#include <QTextStream>
#include <QTimer>

#include <memory>

namespace {

/// Las imágenes ya leídas, una por ventana. Cada una se pide una vez y se
/// suelta: la textura la guarda la escena.
class Leidas : public QQuickImageProvider {
public:
    Leidas() : QQuickImageProvider(QQuickImageProvider::Image) {}
    void poner(const QString &cual, const QImage &img)
    {
        QMutexLocker l(&m_llave);
        m_imgs.insert(cual, img);
    }
    QImage requestImage(const QString &cual, QSize *tam, const QSize &) override
    {
        QMutexLocker l(&m_llave);
        const QImage img = m_imgs.value(cual);
        if (tam) *tam = img.size();
        return img;
    }

private:
    QMutex m_llave;
    QHash<QString, QImage> m_imgs;
};

/// Más grande que esto no cabe en la textura de muchas tarjetas, y en una
/// ventana que flota no se nota.
constexpr int LADO_MAXIMO = 4096;

} // namespace

void Flotantes::abrir(const QVariantMap &dato) { abrirVarios({ dato }); }

void Flotantes::abrirVarios(const QVariantList &datos)
{
    QJsonArray lista;
    for (const QVariant &v : datos) {
        const QVariantMap dato = v.toMap();
        QJsonObject o = QJsonObject::fromVariantMap(dato);
        o.insert(QStringLiteral("url"), dato.value(QStringLiteral("url")).toUrl().toString(QUrl::FullyEncoded));
        lista << o;
    }
    if (lista.isEmpty()) return;
    lanzar({ { QStringLiteral("raiz"), m_raiz }, { QStringLiteral("datos"), lista } });
}

void Flotantes::abrirLienzo(const QString &id, const QString &nombre)
{
    lanzar({ { QStringLiteral("raiz"), m_raiz }, { QStringLiteral("lienzo"), id }, { QStringLiteral("nombre"), nombre } });
}

void Flotantes::lanzar(const QJsonObject &o)
{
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

/// La carpeta de un elemento (`shard_dir` en grimorio-core).
static QString carpetaDe(const QString &raiz, const QString &id)
{
    return QDir(raiz).filePath(QStringLiteral("items/%1/%2/%3").arg(id.left(2), id.mid(2, 2), id));
}

static QJsonObject leerJson(const QString &ruta)
{
    QFile f(ruta);
    return f.open(QIODevice::ReadOnly) ? QJsonDocument::fromJson(f.readAll()).object() : QJsonObject();
}

MesaFlotante::MesaFlotante(const QString &raiz, const QString &id, QObject *padre)
    : QObject(padre), m_raiz(raiz), m_ruta(carpetaDe(raiz, id) + QStringLiteral("/original.lienzo"))
{
    // La carpeta y no el archivo: se guarda escribiendo otro y poniéndolo en su
    // sitio, y de un archivo cambiado así no se vuelve a saber.
    m_vigia.addPath(QFileInfo(m_ruta).path());
    m_calma.setSingleShot(true);
    m_calma.setInterval(60);
    connect(&m_vigia, &QFileSystemWatcher::directoryChanged, &m_calma, qOverload<>(&QTimer::start));
    connect(&m_calma, &QTimer::timeout, this, &MesaFlotante::leer);
    leer();
}

void MesaFlotante::leer()
{
    const QJsonObject doc = leerJson(m_ruta);
    // A medio guardar, o tirado: se queda lo último que se vio.
    if (!doc.contains(QStringLiteral("piezas"))) return;
    QVariantList l;
    const QJsonArray piezas = doc.value(QStringLiteral("piezas")).toArray();
    for (const QJsonValue &v : piezas) {
        QVariantMap p = v.toObject().toVariantMap();
        const QString id = p.value(QStringLiteral("id")).toString();
        if (!id.isEmpty()) {
            const QJsonObject it = leerJson(carpetaDe(m_raiz, id) + QStringLiteral("/item.json"));
            if (it.isEmpty() || it.value(QStringLiteral("trashed")).toBool()) continue;
            const int giro = it.value(QStringLiteral("rotation")).toInt();
            const double w = it.value(QStringLiteral("width")).toDouble(), h = it.value(QStringLiteral("height")).toDouble();
            // Como `proporcion` en lienzo.rs.
            double prop = w > 0 && h > 0 ? h / w : 0.75;
            if (w > 0 && h > 0 && giro % 180 == 90) prop = 1 / prop;
            const QString previa = QDir(m_raiz).filePath(QStringLiteral("thumbs/preview/%1/%2.jpg").arg(id.left(2), id));
            p[QStringLiteral("proporcion")] = prop;
            // Como `Item::vista` en el núcleo.
            p[QStringLiteral("giro")] = giro + (it.value(QStringLiteral("mirror")).toBool() ? 3600 : 0);
            // Y como `original_en`: si se dejó donde estaba, allí.
            const QString ext = it.value(QStringLiteral("ext")).toString(), clase = it.value(QStringLiteral("kind")).toString();
            const QJsonObject origen = it.value(QStringLiteral("origin")).toObject();
            const QString fuera = origen.value(QStringLiteral("mode")).toString() == QLatin1String("ref")
                                      ? origen.value(QStringLiteral("path")).toString() : QString();
            p[QStringLiteral("movil")] = clase == QLatin1String("video") ? clase
                                         : clase == QLatin1String("imagen") && ext == QLatin1String("gif") ? ext : QString();
            p[QStringLiteral("original")] = QUrl::fromLocalFile(
                fuera.isEmpty() ? carpetaDe(m_raiz, id) + QStringLiteral("/original.") + ext : fuera);
            p[QStringLiteral("adulto")] = it.value(QStringLiteral("adult")).toBool();
            p[QStringLiteral("nombre")] = it.value(QStringLiteral("name")).toString();
            p[QStringLiteral("previa")] = QFileInfo::exists(previa) ? QUrl::fromLocalFile(previa) : QUrl();
        }
        l << p;
    }
    if (l == m_piezas) return;
    m_piezas = l;
    emit cambio();
}

namespace {

/// Lee la imagen de uno y completa lo que se sabe de él.
QImage preparar(QVariantMap &dato, const QString &raiz)
{
    const QUrl url(dato.value(QStringLiteral("url")).toString());
    const QString ruta = url.toLocalFile();
    const int familia = dato.value(QStringLiteral("familia")).toInt();
    const bool esImagen = familia == GRIM_IMAGEN || familia == GRIM_RAW;
    // La imagen, o la portada de lo que no lo es. También la de un PSD o un
    // RAW cuyo original no hay quien lea (`preview_path` en grimorio-core).
    const QString id = dato.value(QStringLiteral("id")).toString();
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
    return img;
}

} // namespace

int correrFlotante(QGuiApplication &app)
{
    const QJsonObject o = QJsonDocument::fromJson(app.arguments().value(2).toUtf8()).object();
    const QString raiz = o.value(QStringLiteral("raiz")).toString();
    QVariantList datos;
    for (const QVariant &v : o.value(QStringLiteral("datos")).toArray().toVariantList())
        if (QUrl(v.toMap().value(QStringLiteral("url")).toString()).isLocalFile()) datos << v;
    const QString lienzo = o.value(QStringLiteral("lienzo")).toString();
    if (datos.isEmpty() && lienzo.isEmpty()) {
        QTextStream(stderr) << "error: --flotar lo usa Grimorio por dentro\n";
        return 2;
    }

    Ajustes ajustes;
    Tema tema;
    tema.setRitmo(ajustes.ritmo());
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
    auto *leidas = new Leidas;
    QQmlApplicationEngine motor;
    // Solo lo ata él cuando se usa `load`, y aquí las ventanas se crean a mano.
    QObject::connect(&motor, &QQmlEngine::quit, &app, &QCoreApplication::quit, Qt::QueuedConnection);
    motor.setUiLanguage(ajustes.idiomaEnUso());
    motor.addImageProvider(QStringLiteral("flotante"), leidas); // el motor lo adopta
    auto *ctx = motor.rootContext();
    ctx->setContextProperty(QStringLiteral("ajustes"), &ajustes);
    ctx->setContextProperty(QStringLiteral("tema"), &tema);
    ctx->setContextProperty(QStringLiteral("derivados"), &derivados);
    ctx->setContextProperty(QStringLiteral("fotogramas"), &fotogramas);
    ctx->setContextProperty(QStringLiteral("salidaSonido"), &salidaSonido);
    ctx->setContextProperty(QStringLiteral("ventana"),
                            QVariantMap { { QStringLiteral("pistas"), QVariant::fromValue(&sinPistas) } });
    // El reproductor mira aquí las marcas del elemento: sin biblioteca, ninguna.
    ctx->setContextProperty(QStringLiteral("nucleo"), QVariantMap { { QStringLiteral("ficha"), QVariantMap() } });
    ctx->setContextProperty(QStringLiteral("versionQt"), QString::fromLatin1(qVersion()));

    if (!lienzo.isEmpty()) {
        MesaFlotante mesa(raiz, lienzo);
        ctx->setContextProperty(QStringLiteral("mesa"), &mesa);
        ctx->setContextProperty(QStringLiteral("nombreLienzo"), o.value(QStringLiteral("nombre")).toString());
        QQmlComponent tablero(&motor, QUrl(QStringLiteral("qrc:/qml/FlotanteLienzo.qml")));
        const std::unique_ptr<QObject> w(tablero.create());
        if (!w) {
            QTextStream(stderr) << tablero.errorString();
            return 1;
        }
        return app.exec();
    }

    // Cada ventana con su `dato`, de una en una: leer diez fotos grandes de
    // seguido dejaría la pantalla vacía hasta la última.
    QQmlComponent pieza(&motor, QUrl(QStringLiteral("qrc:/qml/Flotante.qml")));
    int siguiente = 0, abiertas = 0;
    QTimer turno;
    turno.setInterval(0);
    QObject::connect(&turno, &QTimer::timeout, &app, [&] {
        QVariantMap dato = datos.at(siguiente).toMap();
        const QString cual = QString::number(siguiente);
        leidas->poner(cual, preparar(dato, raiz));
        dato[QStringLiteral("imagen")] = QStringLiteral("image://flotante/") + cual;
        dato[QStringLiteral("sitio")] = siguiente;
        dato[QStringLiteral("cuantas")] = datos.size();
        auto *suyo = new QQmlContext(&motor);
        suyo->setContextProperty(QStringLiteral("dato"), dato);
        if (auto *w = qobject_cast<QQuickWindow *>(pieza.create(suyo))) {
            ++abiertas;
            suyo->setParent(w);
            // Al cerrarla se suelta entera, con su vídeo y su imagen.
            QObject::connect(w, &QQuickWindow::visibleChanged, w, [w, leidas, cual](bool ve) {
                if (ve) return;
                leidas->poner(cual, {});
                w->deleteLater();
            });
        } else {
            QTextStream(stderr) << pieza.errorString();
            delete suyo;
        }
        if (++siguiente < datos.size()) return;
        turno.stop();
        if (abiertas == 0) app.exit(1);
    });
    turno.start();
    return app.exec();
}
