// Las huellas de «parecidas a esta»: bajar el modelo y pasar imágenes por él.
//
// Solo cuando se piden parecidas a algo, y unas cuantas: las que el núcleo cree
// más cercanas. Lo mirado se guarda, así que cada búsqueda sabe un poco más.
// Recorrer la biblioteca entera se pide aparte: en una grande son horas.
//
// Calcula `grim-recorte --huellas` en su proceso (ver huella.rs); guarda y
// compara el núcleo (huellas.rs). Aquí está el ir y venir: preguntar qué falta,
// darle las rutas de una en una y devolver lo que salga en tandas. Con el
// complemento apagado no hace nada; al apagarlo a medias, para donde esté.
//
// El modelo (DINOv2 pequeño, 88 MB, Apache-2.0) se baja una vez, preguntando,
// y se comprueba su huella SHA-256 antes de usarlo. Las imágenes no salen del
// ordenador.
#pragma once
#include <QCryptographicHash>
#include <QFile>
#include <QElapsedTimer>
#include <QObject>
#include <QQueue>
#include <QPair>
#include <QStringList>
#include <QVariantList>

class Nucleo;
class Recorte;
class QNetworkAccessManager;
class QNetworkReply;
class QProcess;

class Parecidas : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool hayModelo READ hayModelo NOTIFY cambio)
    /// Cuántas quedan por mirar en esta pasada, y cuántas eran.
    Q_PROPERTY(int faltan READ faltan NOTIFY cambio)
    Q_PROPERTY(int total READ total NOTIFY cambio)
    /// Cuántas de la biblioteca se han mirado alguna vez, y cuántas son.
    Q_PROPERTY(int miradas READ miradas NOTIFY cambio)
    Q_PROPERTY(int enTotal READ enTotal NOTIFY cambio)
    /// Se está recorriendo la biblioteca entera, porque alguien lo pidió.
    Q_PROPERTY(bool recorriendo READ recorriendo NOTIFY cambio)
    /// Lo que costaría lo que queda, en minutos; 0, menos de uno.
    Q_PROPERTY(int minutos READ minutos NOTIFY cambio)

public:
    Parecidas(Nucleo *nucleo, Recorte *recorte, bool conRed, QObject *padre = nullptr);
    ~Parecidas() override;

    bool hayPrograma() const;
    bool hayModelo() const;
    bool bajando() const { return m_bajada != nullptr; }
    qreal progreso() const { return m_progreso; }
    int megasModelo() const { return 88; }
    int faltan() const { return int(m_cola.size() + m_enCurso.size()); }
    int total() const { return m_total; }
    int miradas() const { return m_miradas; }
    int enTotal() const { return m_enTotal; }
    bool recorriendo() const { return m_recorrer; }
    int minutos() const { return int(qint64(m_enTotal - m_miradas) * m_msPorUna / 60000); }

    /// Mira las que más pueden parecerse a `ids`. Con `mas`, otras tantas.
    Q_INVOKABLE void buscar(const QStringList &ids, bool mas = false);
    /// La biblioteca entera, por detrás. Una búsqueda se cuela delante.
    Q_INVOKABLE void recorrer();
    Q_INVOKABLE void detener();
    /// Pone al día `miradas` y `enTotal` sin mirar nada.

    Q_INVOKABLE void contar();

    void encender(bool v);
    void bajarModelo();

signals:
    void cambio();
    void aviso(const QString &mensaje, bool error);
    /// Ha acabado una pasada: lo que se busque ahora ya cuenta con todo.
    void alDia();
    /// Hay huellas nuevas guardadas; aún quedan.
    void avance();

private:
    QString rutaModelo() const;
    void pedir();
    void preguntar(const QStringList &ids, int tope, bool paraMirar);
    void repartir(const QVariantList &faltan, int miradas, int total);
    void leer();
    void entregar();
    void parar();

    Nucleo *m_nucleo;
    Recorte *m_recorte; // el mismo programa hace los dos oficios
    bool m_conRed;
    bool m_encendida = false;
    QNetworkAccessManager *m_red = nullptr;
    QNetworkReply *m_bajada = nullptr;
    QFile m_parte;
    QCryptographicHash m_huella { QCryptographicHash::Sha256 };
    qreal m_progreso = 0;
    QProcess *m_proceso = nullptr;
    QQueue<QPair<QString, QString>> m_cola; // (id, previsualización)
    QQueue<QString> m_enCurso;
    QVariantList m_hechas;
    int m_total = 0;
    int m_miradas = 0;
    int m_enTotal = 0;
    int m_msPorUna = 60;
    QElapsedTimer m_reloj;
    QStringList m_base;      // de qué se buscan parecidas
    QString m_yaMirada;      // la última base a la que se le dio su ración
    bool m_recorrer = false;
    /// Cuántas iban miradas al pedir la tanda de antes. Si la siguiente no
    /// sube, lo que queda no se puede mirar, y seguir sería dar vueltas.
    int m_antes = -1;
    /// Preguntas al núcleo sin contestar, y si la última es para mirar. Solo
    /// vale la respuesta a la última: las de antes eran de otra búsqueda.
    int m_preguntas = 0;
    bool m_paraMirar = false;
};
