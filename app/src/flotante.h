// La ventana flotante: un elemento siempre encima de las demás ventanas.
//
// Es otro proceso de Grimorio (`grimorio --flotar DATOS`) y no una ventana
// más de este por Wayland: allí un programa no puede pedir quedarse encima, y
// GNOME no tiene forma de concedérselo. A las ventanas de X11 sí se lo permite,
// así que la flotante se lanza por XWayland, y eso se elige por proceso. En
// X11 y en Windows no hace falta y sale igual.
#pragma once
#include <QObject>
#include <QString>
#include <QStringList>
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

signals:
    void aviso(const QString &mensaje, bool error);

private:
    QString m_raiz;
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
