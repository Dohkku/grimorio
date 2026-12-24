// Las huellas de «parecidas a esta»: bajar el modelo y pasar la biblioteca por
// él, por detrás y sin prisa.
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
#include <QObject>
#include <QQueue>
#include <QPair>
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

    void encender(bool v);
    void bajarModelo();

signals:
    void cambio();
    void aviso(const QString &mensaje, bool error);
    /// Ha acabado una pasada: lo que se busque ahora ya cuenta con todo.
    void alDia();

private:
    QString rutaModelo() const;
    void mirar();
    void repartir(const QVariantList &faltan);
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
    bool m_otraVez = false;
};
