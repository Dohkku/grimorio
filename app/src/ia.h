// El motor de IA: a quién se le enseñan las imágenes cuando se pide que las
// nombre, las etiquete o dé ideas.
//
// Hay dos y ninguno viene puesto. Con Ollama todo pasa en este ordenador. Con
// Claude, las imágenes que se elijan viajan a Anthropic con la clave de quien
// lo usa, que es quien lo paga; eso se dice donde se enciende. Sin motor, lo
// que lo necesita lo dice y ya está: el resto del programa no se entera.
//
// Aquí no se cambia nada de la biblioteca. Se pregunta, se comprueba que la
// respuesta tiene la forma pedida y se devuelve como propuesta; aplicarla es de
// quien la revisa.
#pragma once
#include <QJsonObject>
#include <QObject>
#include <QQueue>
#include <QSettings>
#include <QStringList>
#include <QVariantList>
#include <functional>

class QNetworkAccessManager;
class QNetworkReply;

class Ia : public QObject {
    Q_OBJECT
    /// "", "ollama" o "claude".
    Q_PROPERTY(QString motor READ motor WRITE setMotor NOTIFY cambio)
    /// El modelo del motor puesto.
    Q_PROPERTY(QString modelo READ modelo WRITE setModelo NOTIFY cambio)
    Q_PROPERTY(QString servidor READ servidor WRITE setServidor NOTIFY cambio)
    Q_PROPERTY(bool hayClave READ hayClave NOTIFY cambio)
    /// Los que hay en Ollama, tras `mirar`.
    Q_PROPERTY(QStringList modelos READ modelos NOTIFY cambio)
    /// Por qué no se puede usar ahora, o vacío.
    Q_PROPERTY(QString pega READ pega NOTIFY cambio)
    Q_PROPERTY(int pendientes READ pendientes NOTIFY cambio)

public:
    explicit Ia(bool conRed, QObject *padre = nullptr);

    QString motor() const { return m_motor; }
    void setMotor(const QString &v);
    QString modelo() const;
    void setModelo(const QString &v);
    QString servidor() const;
    void setServidor(const QString &v);
    bool hayClave() const;
    Q_INVOKABLE void ponerClave(const QString &v);
    QStringList modelos() const { return m_modelos; }
    QString pega() const;
    int pendientes() const { return int(m_cola.size()) + m_enMarcha; }

    /// Comprueba que el motor contesta. Acaba en `mirado`.
    Q_INVOKABLE void mirar();
    /// Propone datos para cada imagen, una respuesta por imagen. `pide` es lo
    /// que interesa: "nombre", "nota", "etiquetas", "carpeta".
    /// `carpetas`: `[{id, ruta}]`.
    Q_INVOKABLE void proponer(const QVariantList &elementos, const QStringList &pide, const QStringList &etiquetas,
                              const QVariantList &carpetas, const QString &extra);
    /// Tres direcciones visuales a partir de unas imágenes.
    Q_INVOKABLE void idear(const QStringList &previas);
    Q_INVOKABLE void cancelar();

signals:
    void cambio();
    void mirado(bool bien, const QString &mensaje);
    /// `{id, nombre?, nota?, etiquetas?, carpeta?}`; con `error` si falló.
    void propuesta(const QVariantMap &p);
    /// `[{titulo, porque, colores, busquedas, sonidos}]`; vacía si falló, con el motivo.
    void ideas(const QVariantList &lista, const QString &error);

private:
    using Listo = std::function<void(const QJsonObject &, const QString &error)>;
    struct Encargo {
        QStringList previas;
        QString texto;
        QJsonObject esquema;
        Listo listo;
    };
    void encargar(Encargo e);
    void siguiente();
    void mandar(const Encargo &e);
    QString error(QNetworkReply *r, const QByteArray &cuerpo) const;

    bool m_conRed;
    QNetworkAccessManager *m_red;
    QSettings m_disco;
    QString m_motor;
    QStringList m_modelos;
    QString m_caido;
    QQueue<Encargo> m_cola;
    int m_enMarcha = 0;
    int m_turno = 0;
};
