// La ventana flotante: un elemento siempre encima de las demás ventanas.
//
// Es otro proceso de Grimorio (`grimorio --flotar DATOS`) y no una ventana
// más de este por Wayland: allí un programa no puede pedir quedarse encima, y
// GNOME no tiene forma de concedérselo. A las ventanas de X11 sí se lo permite,
// así que la flotante se lanza por XWayland, y eso se elige por proceso. En
// X11 y en Windows no hace falta y sale igual.
#pragma once
#include <QFileSystemWatcher>
#include <QJsonObject>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>

class QGuiApplication;

class Flotantes : public QObject {
    Q_OBJECT
public:
    explicit Flotantes(const QString &raiz, QObject *padre = nullptr) : QObject(padre), m_raiz(raiz) {}

    /// Abre una por cada uno de `datos`, repartidas por la pantalla y todas en
    /// el mismo proceso: diez sueltos serían diez veces la memoria.
    Q_INVOKABLE void abrirVarios(const QVariantList &datos);
    /// Abre una flotante. `dato` lleva lo que se sabe del elemento: `id`, `url`,
    /// `nombre`, `ext`, `familia`, `giro`, `ancho`, `alto` y `desde`, el
    /// milisegundo por el que se iba viendo.
    Q_INVOKABLE void abrir(const QVariantMap &dato);

    /// Un lienzo entero, siempre encima. Lo lee del disco y sigue sus cambios:
    /// lo que se mueva en la mesa de Grimorio se mueve aquí.
    Q_INVOKABLE void abrirLienzo(const QString &id, const QString &nombre);

signals:
    void aviso(const QString &mensaje, bool error);

private:
    void lanzar(const QJsonObject &o);
    QString m_raiz;
};

/// Las piezas de un `.lienzo`, con lo que hace falta para pintarlas, sin abrir
/// la biblioteca: la tiene abierta Grimorio, y esto solo mira.
class MesaFlotante : public QObject {
    Q_OBJECT
    /// `[{id | texto, x, y, w, gris, espejo, previa, nombre, giro, adulto, proporcion}]`
    Q_PROPERTY(QVariantList piezas READ piezas NOTIFY cambio)
public:
    MesaFlotante(const QString &raiz, const QString &id, QObject *padre = nullptr);
    QVariantList piezas() const { return m_piezas; }

signals:
    void cambio();

private:
    void leer();
    QString m_raiz, m_ruta;
    QVariantList m_piezas;
    QFileSystemWatcher m_vigia;
    QTimer m_calma;
};

/// Las pistas de la ventana grande, donde no las hay: los mandos del
/// reproductor las avisan de que se van aunque aquí no se enseñen.
class SinPistas : public QObject {
    Q_OBJECT
public:
    using QObject::QObject;
    Q_INVOKABLE void mostrar(const QVariant &, const QVariant &, const QVariant & = {}) {}
    Q_INVOKABLE void ocultar(const QVariant &) {}
};

/// Si estos argumentos piden una flotante y no la aplicación.
bool esFlotante(const QStringList &argv);
/// La corre hasta que se cierra.
int correrFlotante(QGuiApplication &app);
