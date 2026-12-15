// La puerta: por donde el navegador mete cosas en la biblioteca abierta.
//
// La extensión del navegador no habla con la aplicación directamente: el
// navegador lanza `grim` como «programa nativo» (native messaging), y `grim`
// llama aquí. Esto es un socket local —un archivo en `$XDG_RUNTIME_DIR`, que
// solo puede abrir el mismo usuario; una tubería con nombre en Windows—, no un
// puerto: un servidor en `localhost` lo puede llamar cualquier página web que
// se visite, y esto no.
//
// Una conexión, una petición: una línea de JSON y una de respuesta.
//
//   {"accion":"hola"}       → {"ok":true,"biblioteca":"…","version":"…"}
//   {"accion":"carpetas"}   → {"ok":true,"carpetas":[{"id","nombre","nivel"}]}
//   {"accion":"traer", "url" | "datos"+"tipo", "origen", "nombre", "carpeta"}
//                           → {"ok":true,"estado":"guardada"|"repetida","id","nombre"}
//                             o {"ok":false,"error":"…"}
//   {"accion":"mostrar","id"} → {"ok":true}: enseña ese elemento en la ventana
//   {"accion":"comando","biblioteca":"/ruta","comando":{"cmd":"etiquetar",…}}
//                           → {"ok":true,"id":"…"}: un cambio pedido por un
//                             asistente a través de `grim mcp`
//
// «traer» contesta cuando ha acabado de verdad —entró, ya estaba o falló—, no
// cuando empieza: así el navegador puede decir lo que pasó. Si tarda más de
// la cuenta, contesta que sigue en camino.
#pragma once
#include <QDateTime>
#include <QHash>
#include <QDir>
#include <QObject>
#include <QSettings>
#include <QPointer>
#include <QString>
#include <QVariantMap>

class Nucleo;
class Traer;
class QLocalServer;
class QLocalSocket;
class QTimer;

class Puerta : public QObject {
    Q_OBJECT
    /// Si está escuchando: lo que el navegador mande llega aquí.
    Q_PROPERTY(bool abierta READ abierta CONSTANT)
    /// La carpeta de la extensión, para cargarla en el navegador. Con las
    /// barras del sistema: es la que se enseña y se copia, y en Windows se
    /// pega en una ventana de elegir carpeta, que espera `C:\…`.
    Q_PROPERTY(QString carpetaExtension READ carpetaExtensionNativa CONSTANT)
    /// La última vez que la extensión habló con Grimorio; inválida si nunca.
    /// Es lo que dice si la extensión está puesta: no hay otra forma de
    /// saberlo desde aquí.
    Q_PROPERTY(QDateTime extensionVista READ extensionVista NOTIFY extensionCambio)
    /// La versión de la extensión que habló. Vacía si nunca habló o si es de
    /// antes de la 0.1.23, que no la decía.
    Q_PROPERTY(QString versionExtension READ versionExtension NOTIFY extensionCambio)
    /// La extensión habló, pero es más vieja que la que va con Grimorio: hay que recargarla
    /// en el navegador para que coja lo nuevo (va desempaquetada y el
    /// navegador no la relee solo).
    Q_PROPERTY(bool extensionVieja READ extensionVieja NOTIFY extensionCambio)
    /// Si tiene sentido sugerir la extensión: nunca habló, nadie dijo «no,
    /// gracias» y esta ventana escucha (las pasadas automáticas no sugieren).
    Q_PROPERTY(QString versionIncluida READ versionIncluida CONSTANT)
    Q_PROPERTY(bool sugerible READ sugerible NOTIFY extensionCambio)
public:
    /// Sin `escuchar` no abre el socket: las pasadas automáticas no pueden
    /// quedarse con lo que mande el navegador de quien usa el programa.
    Puerta(Nucleo *nucleo, Traer *traer, const QString &version, bool escuchar,
           QObject *padre = nullptr);

    QString carpetaExtension() const;
    QString carpetaExtensionNativa() const { return QDir::toNativeSeparators(carpetaExtension()); }
    /// Registra `grim` en los navegadores instalados (`grim navegador
    /// instalar`) y devuelve lo que dijo, para enseñarlo.
    Q_INVOKABLE QString conectarNavegadores();
    Q_INVOKABLE void abrirCarpetaExtension();
    /// La sugerencia de instalarla ya se contestó: no vuelve a salir.
    Q_INVOKABLE void sugerenciaContestada();

    QDateTime extensionVista() const { return m_vista; }
    QString versionExtension() const { return m_versionExtension; }
    bool extensionVieja() const;
    /// La versión de la extensión que va junto al programa.
    QString versionIncluida() const;
    bool sugerible() const;

signals:
    /// El navegador pide ver un elemento («ver en Grimorio»).
    void mostrar(const QString &id);
    void extensionCambio();

public:

    /// Dónde escucha. `grim` calcula lo mismo por su cuenta: ver
    /// `nativo::ruta_puerta` en crates/grimorio-cli.
    static QString nombre();

    /// Si consiguió abrirla. Con dos ventanas abiertas, la primera se la queda.
    bool abierta() const;

private:
    bool intentarAbrir();
    void atender(QLocalSocket *s);
    /// La respuesta, o vacía si se contestará más tarde (ver `pendientes`).
    QByteArray responder(const QByteArray &linea, QLocalSocket *s);
    void contestar(QLocalSocket *s, const QByteArray &respuesta);
    /// Lo que se trae esperando a que acabe, por su etiqueta.
    void acabado(const QVariantMap &resultado);
    void fallido(const QString &etiqueta, const QString &mensaje);
    void terminado(quint64 numero, bool bien, const QString &mensaje, const QString &id);
    /// Apunta que la extensión habló, con su versión si la dijo.
    void apuntarVisita(const QString &version);

    Nucleo *m_nucleo;
    Traer *m_traer;
    QString m_version;
    QLocalServer *m_servidor;
    QTimer *m_reintento = nullptr;
    QHash<QString, QPointer<QLocalSocket>> m_pendientes;
    /// Los cambios de un asistente en marcha, por el número de su comando.
    QHash<quint64, QPointer<QLocalSocket>> m_comandos;
    bool m_escucha;
    QSettings m_disco;
    QDateTime m_vista;
    QString m_versionExtension;
    bool m_sugerida = false;
};
