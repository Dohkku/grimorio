// El aviso de que hay una versión nueva de Grimorio.
//
// Grimorio no se actualiza solo. Lo que hace es preguntar a la web, como mucho
// una vez al día, qué versión es la última:
//
//     https://grimorio.frederickandrade.com/version.json
//
// Si es más nueva que la que está corriendo, la barra de estado lo dice. No
// manda nada de quien pregunta: es un GET sin cookies a un archivo estático.
// La web lo dice en su página de privacidad, y se apaga en Ajustes.
//
// Actualizar es un botón: nada se baja ni se instala sin pulsarlo. Si el
// programa viene de un paquete publicado (GRIMORIO_PAQUETE) y el
// `version.json` trae el de este sistema, el botón lo baja, comprueba su
// SHA-256 contra el que dice la web y lo instala: en Windows lanza el
// instalador y se cierra; en Linux cambia los binarios de su carpeta y se
// vuelve a abrir. Si no se puede (un build de desarrollo, una carpeta que no
// es de quien lo usa), el botón abre la página de descargas como siempre.
//
// Por qué la web y no la API de GitHub: la web es nuestra. Si las descargas
// cambian de sitio, se cambia el enlace del archivo y los programas que ya
// están instalados siguen funcionando; GitHub además pone tope a las consultas
// sin cuenta.
//
// Lo último que se supo se guarda en los ajustes, así que el aviso sale al
// arrancar aunque ese día no se pregunte o no haya red.
//
// Y lo que trae cada versión: `NOVEDADES.md`, que va dentro del programa. La
// primera vez que se abre una versión después de actualizar, la ventana enseña
// los apartados de las versiones que todavía no se habían visto; quien lo
// instala por primera vez no ve nada, porque para él no hay «nuevo».
#pragma once
#include <functional>
#include <QDateTime>
#include <QObject>
#include <QSettings>
#include <QString>
#include <QStringList>
#include <QUrl>
#include <QVariantList>

class Ajustes;
class QNetworkAccessManager;

class Novedades : public QObject {
    Q_OBJECT
    /// La versión nueva que hay que avisar, o vacía si no hay que avisar de
    /// nada (no la hay, se ignoró o el aviso está apagado).
    Q_PROPERTY(QString nueva READ nueva NOTIFY cambio)
    /// Dónde se descarga.
    Q_PROPERTY(QUrl enlace READ enlace NOTIFY cambio)
    /// Una pregunta en marcha, para que el botón de Ajustes no se pulse dos
    /// veces seguidas.
    Q_PROPERTY(bool preguntando READ preguntando NOTIFY cambio)
    /// Cuándo se preguntó con éxito por última vez; inválida si nunca.
    Q_PROPERTY(QDateTime ultimaVez READ ultimaVez NOTIFY cambio)
    /// La que está corriendo.
    Q_PROPERTY(QString actual READ actual CONSTANT)
    /// Si el botón de actualizar baja e instala, o solo abre la web.
    Q_PROPERTY(bool instalable READ instalable NOTIFY cambio)
    /// En qué va la actualización: "" (nada), "bajando", "instalando".
    Q_PROPERTY(QString fase READ fase NOTIFY cambio)
    /// De 0 a 1 mientras se baja; negativo si no se sabe cuánto falta.
    Q_PROPERTY(qreal progreso READ progreso NOTIFY progresoCambio)
    /// Por qué falló el último intento de actualizar; vacío si no falló.
    Q_PROPERTY(QString error READ error NOTIFY cambio)
    /// Hay novedades de esta versión (o de otras desde la última vista) que
    /// todavía no se han enseñado.
    Q_PROPERTY(bool cambiosPendientes READ cambiosPendientes NOTIFY cambio)
    /// Si es la primera vez que se abre Grimorio en este ordenador (ni
    /// versiones vistas ni bibliotecas de antes): sale la visita guiada.
    Q_PROPERTY(bool primeraVez READ primeraVez NOTIFY cambio)

public:
    /// `activa` en falso para las pasadas automáticas (--bench, --captura,
    /// --guion…): una prueba no tiene que depender de la red ni enseñar un
    /// aviso que cambie lo que se mide o se captura.
    Novedades(Ajustes *ajustes, const QString &actual, bool activa, QObject *padre = nullptr);

    QString nueva() const;
    QUrl enlace() const { return m_enlace; }
    bool preguntando() const { return m_preguntando; }
    QDateTime ultimaVez() const { return m_ultimaVez; }
    QString actual() const { return m_actual; }
    bool instalable() const;
    QString fase() const { return m_fase; }
    qreal progreso() const { return m_progreso; }
    QString error() const { return m_error; }
    bool cambiosPendientes() const;
    bool primeraVez() const { return m_primeraVez; }

    /// Decide qué novedades quedan por enseñar. `yaSeUsaba`: había ajustes de
    /// antes de este arranque, o sea que esto es una actualización y no la
    /// primera vez. `mostrar` en falso para las pasadas automáticas, que no
    /// tienen que sacar nada encima de lo que miden o capturan. No depende de
    /// la red: las novedades van dentro del programa.
    void prepararCambios(bool yaSeUsaba, bool mostrar);

    /// Con qué argumentos volver a abrirse después de actualizar (la
    /// biblioteca de ahora, el tema).
    void setRelanzar(const QStringList &args) { m_relanzar = args; }
    /// De qué archivo salen los cambios: `NOVEDADES.md` en español,
    /// `CHANGELOG.md` en inglés. Los dos tienen los mismos apartados.
    void setArchivoCambios(const QString &ruta) { m_archivoCambios = ruta; }

    /// Pregunta ya, haga lo que haga el reloj. El botón de Ajustes.
    Q_INVOKABLE void comprobar();
    /// No volver a avisar de esta versión. De la siguiente sí.
    Q_INVOKABLE void ignorar();
    /// Abre la página de descargas en el navegador.
    Q_INVOKABLE void abrir();
    /// El botón de actualizar: baja e instala si se puede; si no, abre la web.
    Q_INVOKABLE void actualizar();
    /// Los apartados de NOVEDADES.md que tocan: `{version, texto}`, de la más
    /// nueva a la más vieja. Con `todos`, todos hasta esta versión; si no,
    /// solo los que no se han visto.
    Q_INVOKABLE QVariantList cambios(bool todos) const;
    /// Ya se han enseñado los de esta versión.
    Q_INVOKABLE void cambiosVistos();

signals:
    void cambio();
    /// Para la barra de estado, solo cuando se pregunta a mano: la pregunta
    /// de cada día no tiene que contar nada si no hay nada nuevo.
    void aviso(const QString &mensaje, bool error);
    void progresoCambio();
    /// Se han puesto piezas que faltaban junto al programa (ver
    /// `completarSiHaceFalta`): quien las busca tiene que volver a mirar.
    void completado();

private:
    void alArrancar();
    void preguntar(bool aMano);
    /// Baja `m_paquete` a la caché, en `sub`, y comprueba su huella. Al acabar
    /// llama a `listo` con el archivo o a `mal` con lo que pasó.
    void bajar(const QString &sub, bool conProgreso, std::function<void(const QString &)> listo,
               std::function<void(const QString &)> mal);
    void bajado(const QString &archivo);
    void instalar(const QString &archivo);
    void fallo(const QString &mensaje);
    /// Si al programa le falta algo de lo que trae su paquete, lo pone. Ver
    /// paquete.h: es lo que deja completa una 0.1.5 actualizada a la 0.1.6.
    void completarSiHaceFalta();

    Ajustes *m_ajustes;
    QString m_actual;
    bool m_activa;
    QSettings m_disco;
    QNetworkAccessManager *m_red = nullptr;
    QString m_ultima;   // la última publicada que se conoce
    QString m_ignorada; // la que se pidió no avisar
    QUrl m_enlace;
    QDateTime m_ultimaVez;
    bool m_preguntando = false;
    bool m_buscaba = true; // el ajuste, para saber cuándo cambia
    QUrl m_paquete;        // el de este sistema para `m_ultima`, si lo hay
    QString m_huella;
    QString m_fase;
    qreal m_progreso = 0;
    QStringList m_relanzar;
    QString m_archivoCambios = QStringLiteral(":/NOVEDADES.md");
    QString m_error;
    QString m_vistos; // la última versión cuyas novedades se enseñaron
    bool m_primeraVez = false;
    bool m_mostrarCambios = false;
    bool m_completando = false;
};
