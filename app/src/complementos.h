// Los complementos: lo que Grimorio sabe hacer además de lo suyo, cada cosa con
// su interruptor.
//
// Un complemento no toca la biblioteca por su cuenta. Escucha lo que pasa
// (`Nucleo::entraron`) o espera a que se le pida algo, y para cambiar cualquier
// cosa manda una orden por el mismo bus que la ventana: así todo lo que hace
// queda en el deshacer y ninguno tiene una puerta de atrás. Los que llevan un
// modelo dentro corren además en su propio proceso (ver recorte.h).
//
// El catálogo está en complementos.cpp. Añadir uno es una entrada allí, su
// dibujo en `app/complementos/` y engancharlo a lo que escuche.
#pragma once
#include <QObject>
#include <QSettings>
#include <QVariantList>
#include <QVariantMap>

class Ia;
class Nucleo;
class Parecidas;
class Recorte;

class Complementos : public QObject {
    Q_OBJECT
    /// Para los ajustes: `{id, nombre, frase, detalle, escena, puesto, falta,
    /// bajando, progreso, estado, ia}`. `falta` son los MB por bajar, o 0 si está
    /// listo; `estado`, lo que está haciendo ahora, si hay algo que decir.
    Q_PROPERTY(QVariantList lista READ lista NOTIFY cambio)
    /// `{id: bool}`. Encendido y con todo lo que necesita: es lo que mira la
    /// interfaz para ofrecerlo.
    Q_PROPERTY(QVariantMap activos READ activos NOTIFY cambio)

public:
    Complementos(Nucleo *nucleo, Recorte *recorte, Parecidas *parecidas, Ia *ia, QObject *padre = nullptr);

    QVariantList lista() const;
    QVariantMap activos() const;
    bool puesto(const QString &id) const;

    Q_INVOKABLE void encender(const QString &id, bool v);
    /// Baja lo que le falte y lo enciende.
    Q_INVOKABLE void instalar(const QString &id);

signals:
    void cambio();

private:
    Nucleo *m_nucleo;
    Recorte *m_recorte;
    Parecidas *m_parecidas;
    Ia *m_ia;
    QSettings m_disco;
};
