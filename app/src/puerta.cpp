#include "puerta.h"
#include "nucleo.h"
#include "traer.h"
#include "version.h"

#include <QCoreApplication>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QProcess>
#include <QRegularExpression>
#include <QTimer>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalServer>
#include <QLocalSocket>
#include <QUrl>
#include <QUuid>

#ifndef Q_OS_WIN
#include <unistd.h>
#endif

namespace {

/// Lo más que se espera de una petición. Una foto en base64 son unos pocos
/// megas; un vídeo largo no pasa por aquí, se baja por su dirección.
constexpr qint64 TOPE_BYTES = 96ll * 1024 * 1024;

/// Cuánto se espera a que acabe un «traer» antes de contestar que sigue en
/// camino. Por debajo de lo que espera `grim` (sesenta segundos).
constexpr int TOPE_ESPERA_MS = 50000;

QByteArray error(const QString &mensaje)
{
    return QJsonDocument(QJsonObject { { QStringLiteral("ok"), false },
                                       { QStringLiteral("error"), mensaje } })
        .toJson(QJsonDocument::Compact);
}

} // namespace

QString Puerta::nombre()
{
#ifdef Q_OS_WIN
    return QStringLiteral("grimorio-puerta-") + qEnvironmentVariable("USERNAME");
#else
    // En el directorio de ejecución del usuario: es suyo (0700) y se vacía al
    // cerrar la sesión. Sin él, en /tmp con el uid en el nombre.
    const QString runtime = qEnvironmentVariable("XDG_RUNTIME_DIR");
    if (!runtime.isEmpty()) return runtime + QStringLiteral("/grimorio.sock");
    return QDir::tempPath() + QStringLiteral("/grimorio-") + QString::number(getuid())
           + QStringLiteral(".sock");
#endif
}

Puerta::Puerta(Nucleo *nucleo, Traer *traer, const QString &version, bool escuchar,
               QObject *padre)
    : QObject(padre), m_nucleo(nucleo), m_traer(traer), m_version(version),
      m_servidor(new QLocalServer(this)), m_escucha(escuchar)
{
    m_vista = m_disco.value(QStringLiteral("navegador/vista")).toDateTime();
    m_versionExtension = m_disco.value(QStringLiteral("navegador/version")).toString();
    m_sugerida = m_disco.value(QStringLiteral("navegador/sugerida"), false).toBool();
    connect(m_nucleo, &Nucleo::importado, this, &Puerta::acabado);
    connect(m_nucleo, &Nucleo::terminado, this, &Puerta::terminado);
    connect(m_traer, &Traer::falloTraer, this, &Puerta::fallido);
    if (!escuchar) return;
    m_servidor->setSocketOptions(QLocalServer::UserAccessOption);
    connect(m_servidor, &QLocalServer::newConnection, this, [this] {
        while (QLocalSocket *s = m_servidor->nextPendingConnection()) atender(s);
    });
    if (!intentarAbrir()) {
        // Otra ventana la tiene. Si un día la suelta —se cierra—, esta la
        // hereda, y lo que llegue del navegador sigue teniendo dónde entrar.
        m_reintento = new QTimer(this);
        m_reintento->setInterval(5000);
        connect(m_reintento, &QTimer::timeout, this, [this] {
            if (intentarAbrir()) m_reintento->stop();
        });
        m_reintento->start();
    }
}

bool Puerta::intentarAbrir()
{
    // Antes de escuchar y no después: con permisos de usuario, Qt crea el
    // socket aparte y lo renombra encima de la ruta, así que `listen` no falla
    // aunque otra ventana esté escuchando ahí; se la quitaba sin decir nada y
    // la dejaba sorda. Si alguien contesta, la puerta es suya.
    QLocalSocket prueba;
    prueba.connectToServer(nombre());
    if (prueba.waitForConnected(300)) {
        prueba.disconnectFromServer();
        return false;
    }
    // Nadie contesta: no hay nada, o es el resto de una que se cerró a lo bruto.
    QLocalServer::removeServer(nombre());
    return m_servidor->listen(nombre());
}

bool Puerta::abierta() const
{
    return m_servidor->isListening();
}

QString Puerta::carpetaExtension() const
{
    // Junto al programa en los paquetes; en el código mientras se desarrolla.
    const QString junto = QCoreApplication::applicationDirPath() + QStringLiteral("/navegador");
    if (QFileInfo::exists(junto + QStringLiteral("/manifest.json"))) return junto;
#ifdef GRIMORIO_NAVEGADOR
    // Limpia: es la ruta que se enseña y se copia en Ajustes → navegador.
    return QDir::cleanPath(QStringLiteral(GRIMORIO_NAVEGADOR));
#else
    return junto;
#endif
}

QString Puerta::conectarNavegadores()
{
#ifdef Q_OS_WIN
    const QString nombre = QStringLiteral("grim.exe");
#else
    const QString nombre = QStringLiteral("grim");
#endif
    QString grim = QCoreApplication::applicationDirPath() + QLatin1Char('/') + nombre;
#ifdef GRIMORIO_CARGO_SALIDA
    if (!QFileInfo(grim).isExecutable())
        grim = QStringLiteral(GRIMORIO_CARGO_SALIDA) + QLatin1Char('/') + nombre;
#endif
    if (!QFileInfo(grim).isExecutable()) return tr("no encuentro grim junto al programa");
    QProcess p;
    p.start(grim, { QStringLiteral("navegador"), QStringLiteral("instalar") });
    if (!p.waitForFinished(10000)) return tr("grim no contestó");
    const QString dicho = QString::fromUtf8(p.readAllStandardOutput() + p.readAllStandardError())
                              .remove(QRegularExpression(QStringLiteral("\x1b\[[0-9;]*m")))
                              .trimmed();
    return dicho.isEmpty() ? tr("hecho") : dicho;
}

void Puerta::abrirCarpetaExtension()
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(carpetaExtension()));
}

QString Puerta::versionIncluida() const
{
    QFile f(carpetaExtension() + QStringLiteral("/manifest.json"));
    if (!f.open(QIODevice::ReadOnly)) return {};
    return QJsonDocument::fromJson(f.read(64 * 1024)).object().value(QStringLiteral("version")).toString();
}

bool Puerta::extensionVieja() const
{
    // Contra la que va junto al programa y no contra el número de Grimorio:
    // es la que se cargaría al recargar. Sin versión no se sabe y no se dice
    // nada: las de antes de la 0.1.23 no la mandan.
    if (m_versionExtension.isEmpty()) return false;
    const QString incluida = versionIncluida();
    return !incluida.isEmpty() && version::comparar(m_versionExtension, incluida) < 0;
}

bool Puerta::sugerible() const
{
    return m_escucha && !m_vista.isValid() && !m_sugerida;
}

void Puerta::sugerenciaContestada()
{
    if (m_sugerida) return;
    m_sugerida = true;
    m_disco.setValue(QStringLiteral("navegador/sugerida"), true);
    emit extensionCambio();
}

void Puerta::apuntarVisita(const QString &version)
{
    const QDateTime ahora = QDateTime::currentDateTime();
    const bool otraVersion = !version.isEmpty() && version != m_versionExtension;
    // Cada «traer» pasa por aquí: al disco solo de vez en cuando, o si
    // cambió algo que se enseña.
    const bool primera = !m_vista.isValid();
    if (!primera && !otraVersion && m_vista.secsTo(ahora) < 60) return;
    m_vista = ahora;
    if (otraVersion) m_versionExtension = version;
    m_disco.setValue(QStringLiteral("navegador/vista"), m_vista);
    m_disco.setValue(QStringLiteral("navegador/version"), m_versionExtension);
    emit extensionCambio();
}

void Puerta::atender(QLocalSocket *s)
{
    connect(s, &QLocalSocket::disconnected, s, &QObject::deleteLater);
    connect(s, &QLocalSocket::readyRead, this, [this, s] {
        if (s->bytesAvailable() > TOPE_BYTES) {
            s->write(error(tr("demasiado grande")) + '\n');
            s->disconnectFromServer();
            return;
        }
        if (!s->canReadLine()) return;
        const QByteArray respuesta = responder(s->readLine().trimmed(), s);
        if (!respuesta.isEmpty()) contestar(s, respuesta);
    });
}

void Puerta::contestar(QLocalSocket *s, const QByteArray &respuesta)
{
    if (!s || s->state() != QLocalSocket::ConnectedState) return;
    s->write(respuesta + '\n');
    s->flush();
    s->disconnectFromServer();
}

void Puerta::acabado(const QVariantMap &r)
{
    const QString etiqueta = r.value(QStringLiteral("etiqueta")).toString();
    const QPointer<QLocalSocket> s = m_pendientes.take(etiqueta);
    if (!s) return;
    const QVariantList nuevos = r.value(QStringLiteral("nuevos")).toList();
    const QVariantList repetidos = r.value(QStringLiteral("repetidos")).toList();
    const QVariantList fallos = r.value(QStringLiteral("fallos")).toList();
    QJsonObject o;
    if (!nuevos.isEmpty() || !repetidos.isEmpty()) {
        const QVariantMap e = (nuevos.isEmpty() ? repetidos : nuevos).first().toMap();
        o = { { QStringLiteral("ok"), true },
              { QStringLiteral("estado"), nuevos.isEmpty() ? QStringLiteral("repetida") : QStringLiteral("guardada") },
              { QStringLiteral("id"), e.value(QStringLiteral("id")).toString() },
              { QStringLiteral("nombre"), e.value(QStringLiteral("nombre")).toString() } };
    } else {
        o = { { QStringLiteral("ok"), false },
              { QStringLiteral("error"), fallos.isEmpty() ? tr("no entró nada")
                                                          : fallos.first().toString() } };
    }
    contestar(s, QJsonDocument(o).toJson(QJsonDocument::Compact));
}

void Puerta::fallido(const QString &etiqueta, const QString &mensaje)
{
    const QPointer<QLocalSocket> s = m_pendientes.take(etiqueta);
    if (s) contestar(s, error(mensaje));
}

void Puerta::terminado(quint64 numero, bool bien, const QString &mensaje, const QString &id)
{
    const QPointer<QLocalSocket> s = m_comandos.take(numero);
    if (!s) return;
    if (!bien) {
        contestar(s, error(mensaje));
        return;
    }
    contestar(s, QJsonDocument(QJsonObject { { QStringLiteral("ok"), true }, { QStringLiteral("id"), id } })
                     .toJson(QJsonDocument::Compact));
}

QByteArray Puerta::responder(const QByteArray &linea, QLocalSocket *s)
{
    QJsonParseError e;
    const QJsonObject p = QJsonDocument::fromJson(linea, &e).object();
    if (e.error != QJsonParseError::NoError) return error(tr("no es JSON: %1").arg(e.errorString()));
    const QString accion = p.value(QStringLiteral("accion")).toString();
    // Un cambio de un asistente (`grim mcp`). Solo los de esta lista: nada que
    // borre, tire o importe entra por aquí.
    if (accion == QLatin1String("comando")) {
        static const QStringList VALEN { QStringLiteral("etiquetar"), QStringLiteral("estrellas"),
                                         QStringLiteral("nota"), QStringLiteral("crear_carpeta"),
                                         QStringLiteral("carpetas_de_elementos") };
        const QJsonObject c = p.value(QStringLiteral("comando")).toObject();
        if (!VALEN.contains(c.value(QStringLiteral("cmd")).toString()))
            return error(tr("no sé hacer «%1»").arg(c.value(QStringLiteral("cmd")).toString()));
        // Con dos ventanas abiertas, la puerta es de una: puede no ser la de
        // la biblioteca que se quiere cambiar.
        if (QDir(p.value(QStringLiteral("biblioteca")).toString()).canonicalPath()
            != QDir(m_nucleo->raiz()).canonicalPath())
            return error(tr("esa biblioteca está en otra ventana de Grimorio; deja abierta solo esa"));
        const quint64 numero = m_nucleo->mandarDeFuera(c);
        if (numero == 0) return error(tr("no se entiende el cambio"));
        m_comandos.insert(numero, s);
        return {};
    }

    // Lo demás es de la extensión, a través de `grim`: si llega algo, está
    // puesta.
    apuntarVisita(p.value(QStringLiteral("extension")).toString());

    if (accion == QLatin1String("hola")) {
        return QJsonDocument(QJsonObject { { QStringLiteral("ok"), true },
                                           { QStringLiteral("biblioteca"), m_nucleo->nombre() },
                                           { QStringLiteral("version"), m_version } })
            .toJson(QJsonDocument::Compact);
    }

    if (accion == QLatin1String("carpetas")) {
        QJsonArray lista;
        for (const QVariant &v : m_nucleo->carpetas()) {
            const QVariantMap c = v.toMap();
            lista.append(QJsonObject { { QStringLiteral("id"), c.value(QStringLiteral("id")).toString() },
                                       { QStringLiteral("nombre"), c.value(QStringLiteral("nombre")).toString() },
                                       { QStringLiteral("nivel"), c.value(QStringLiteral("nivel")).toInt() } });
        }
        return QJsonDocument(QJsonObject { { QStringLiteral("ok"), true },
                                           { QStringLiteral("carpetas"), lista } })
            .toJson(QJsonDocument::Compact);
    }

    if (accion == QLatin1String("traer")) {
        const QString carpeta = p.value(QStringLiteral("carpeta")).toString();
        // Una carpeta que ya no existe —borrada desde que la extensión la
        // apuntó— no impide guardar: entra suelto, como al importar.
        bool existe = carpeta.isEmpty();
        for (const QVariant &v : m_nucleo->carpetas())
            if (v.toMap().value(QStringLiteral("id")).toString() == carpeta) existe = true;
        const QString destino = existe ? carpeta : QString();
        const QString origen = p.value(QStringLiteral("origen")).toString();
        const QString nombre = p.value(QStringLiteral("nombre")).toString();

        // Se contesta al acabar: lo dice `acabado` o `fallido` con esta
        // etiqueta. Si no acaba a tiempo —una descarga grande—, se contesta
        // que sigue en camino; entrará igual.
        const QString etiqueta = QUuid::createUuid().toString(QUuid::WithoutBraces);
        m_pendientes.insert(etiqueta, s);
        QTimer::singleShot(TOPE_ESPERA_MS, this, [this, etiqueta] {
            const QPointer<QLocalSocket> pendiente = m_pendientes.take(etiqueta);
            if (pendiente)
                contestar(pendiente, QJsonDocument(QJsonObject {
                    { QStringLiteral("ok"), true }, { QStringLiteral("estado"), QStringLiteral("en camino") } })
                    .toJson(QJsonDocument::Compact));
        });

        const QString datos = p.value(QStringLiteral("datos")).toString();
        if (!datos.isEmpty()) {
            const QByteArray bytes = QByteArray::fromBase64(datos.toLatin1());
            // Si no llega a importarse, lo cuenta `falloTraer` con la etiqueta.
            m_traer->guardarDatos(bytes, p.value(QStringLiteral("tipo")).toString(), nombre,
                                  destino, origen, etiqueta);
        } else {
            const QUrl url(p.value(QStringLiteral("url")).toString());
            if (!url.isValid() || url.scheme().isEmpty()) {
                m_pendientes.remove(etiqueta);
                return error(tr("falta la dirección"));
            }
            m_traer->traerDesde(url, origen, destino, etiqueta);
        }
        return {};
    }

    if (accion == QLatin1String("mostrar")) {
        const QString id = p.value(QStringLiteral("id")).toString();
        if (id.isEmpty()) return error(tr("falta el elemento"));
        emit mostrar(id);
        return QJsonDocument(QJsonObject { { QStringLiteral("ok"), true } })
            .toJson(QJsonDocument::Compact);
    }

    return error(tr("no sé hacer «%1»").arg(accion));
}
