// Buscar fuera de la biblioteca: museos, Wikimedia Commons, Poly Haven,
// Openverse y Freesound.
//
// Solo sale a la red cuando alguien pulsa buscar, y lo que manda son las
// palabras: ninguna imagen de la biblioteca viaja. Están las fuentes que dejan
// guardar lo que dan; Pinterest y Unsplash no, así que no se buscan desde aquí
// (Pinterest se abre en el navegador, y la extensión trae lo que se guarde).
//
// Lo que se elige entra como cualquier importación, con la página de la que
// sale como origen y el autor y la licencia en la nota: sin eso, dentro de un
// año nadie sabe si se puede usar.
#pragma once
#include <QHash>
#include <QObject>
#include <QSettings>
#include <QTemporaryDir>
#include <QVariantList>
#include <functional>

class Nucleo;
class QNetworkAccessManager;
class QNetworkRequest;

class Fuera : public QObject {
    Q_OBJECT
    /// `[{id, nombre, puesta, sonido, falta}]`; `falta` es lo que hay que hacer
    /// antes de poder usarla, o vacío.
    Q_PROPERTY(QVariantList fuentes READ fuentes NOTIFY cambio)
    Q_PROPERTY(int buscando READ buscando NOTIFY cambio)
    Q_PROPERTY(QString claveFreesound READ claveFreesound WRITE setClaveFreesound NOTIFY cambio)

public:
    Fuera(Nucleo *nucleo, bool conRed, QObject *padre = nullptr);

    QVariantList fuentes() const;
    int buscando() const { return m_pendientes; }
    QString claveFreesound() const;
    void setClaveFreesound(const QString &v);

    Q_INVOKABLE void ponerFuente(const QString &id, bool v);
    /// Los resultados llegan con `resultado` según contesta cada una. Una
    /// búsqueda nueva deja sin efecto la anterior.
    /// Con `sonidos`, solo en las que dan sonido.
    Q_INVOKABLE void buscar(const QString &texto, bool sonidos = false);
    Q_INVOKABLE void olvidar();
    /// Baja uno y lo importa; `traida` dice con qué id quedó. `pedido` es de
    /// quien llama, para saber cuál es cuál.
    Q_INVOKABLE void traer(const QVariantMap &r, const QString &carpeta, const QString &pedido);
    Q_INVOKABLE void enPinterest(const QString &texto);

signals:
    void cambio();
    /// `{fuente, titulo, autor, licencia, pagina, archivo, miniatura, proporcion, sonido}`.
    void resultado(const QVariantMap &r);
    void fallo(const QString &fuente, const QString &mensaje);
    void traida(const QString &pedido, const QString &id);
    void aviso(const QString &mensaje, bool error);

private:
    using Listo = std::function<void(const QByteArray &)>;
    QNetworkRequest pedido(const QUrl &url) const;
    void pedir(const QUrl &url, const QString &fuente, Listo listo);
    /// Baja la miniatura y entonces lo enseña.
    void proponer(QVariantMap r, const QUrl &miniatura);
    void bajar(const QUrl &url, const QVariantMap &r, const QString &carpeta, const QString &pedido);
    void acabada();

    void chicago(const QString &t);
    void cleveland(const QString &t);
    void met(const QString &t);
    void commons(const QString &t, bool otraVez = false);
    void polyhaven(const QString &t);
    void openverse(const QString &t);
    void freesound(const QString &t);

    Nucleo *m_nucleo;
    bool m_conRed;
    QNetworkAccessManager *m_red;
    QSettings m_disco;
    QTemporaryDir m_dir;
    /// Lo de una búsqueda vieja llega tarde: se compara el turno y se tira.
    int m_turno = 0;
    int m_pendientes = 0;
    int m_numero = 0;
    QHash<QString, QPair<QString, QString>> m_esperando; // etiqueta → (pedido, nota)
    QByteArray m_polyhaven;
};
