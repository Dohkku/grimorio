// Lo que cada uno mueve para sí: anchos de panel, modo seguro, reproducción.
//
// Va aparte del tema a propósito. El tema es dato del proyecto —un JSON que se
// edita, se comparte y se recarga solo— y esto es lo contrario: preferencias de
// quien está delante, que tienen que seguir ahí mañana. Mezclarlos significaría
// que arrastrar un panel reescribe el archivo de estilo de otro.
//
// Los anchos valen cero mientras nadie los toque, y cero quiere decir «el que
// diga el tema». Así el tema sigue mandando por defecto y el ajuste solo pesa
// cuando alguien ha decidido algo.
#pragma once
#include <QObject>
#include <QSettings>
#include <QTimer>

class Ajustes : public QObject {
    Q_OBJECT
    Q_PROPERTY(qreal anchoLateral READ anchoLateral WRITE setAnchoLateral NOTIFY cambio)
    Q_PROPERTY(qreal anchoInspector READ anchoInspector WRITE setAnchoInspector NOTIFY cambio)
    /// Dejar el ratón encima de un vídeo en la malla lo pone en marcha.
    ///
    /// Solo el de debajo del ratón, nunca varios. Moverlos todos a la vez se
    /// probó y se quitó: cada uno es una tubería de decodificación entera, y
    /// cinco costaban 0,88 GB y un tercio de un núcleo contra los 0,19 GB del
    /// programa sin vídeo. Ver app/README.md.
    Q_PROPERTY(bool videoAlPasar READ videoAlPasar WRITE setVideoAlPasar NOTIFY cambio)
    /// Si ese vídeo de la galería suena. Callado de fábrica.
    Q_PROPERTY(bool sonidoAlPasar READ sonidoAlPasar WRITE setSonidoAlPasar NOTIFY cambio)
    /// Los atajos cambiados, como un JSON `{"buscar": "Ctrl+J"}`; vacío, los
    /// de fábrica. Qué hay y cómo se entiende, en `Atajos.qml`.
    Q_PROPERTY(QString atajos READ atajos WRITE setAtajos NOTIFY cambioAtajos)
    /// Si el vídeo del panel de detalle suena. Callado de fábrica: se pone en
    /// marcha solo al elegirlo, y un sonido que salta al pasar con las flechas
    /// por la galería sorprende. Se cambia con su botón o en ajustes.
    Q_PROPERTY(bool sonidoPanel READ sonidoPanel WRITE setSonidoPanel NOTIFY cambio)
    /// Si lo que se elige en el panel de detalle (vídeo o sonido) arranca
    /// solo. De fábrica sí; apagado, se queda quieto hasta darle a
    /// reproducir o a la barra espaciadora.
    Q_PROPERTY(bool arrancarPanel READ arrancarPanel WRITE setArrancarPanel NOTIFY cambio)
    /// Dónde está la barra del volumen, de 0 a 1, la misma en el panel y en el
    /// visor. Se guarda la posición de la barra; el reproductor la pasa a
    /// decibelios, porque el oído oye así.
    Q_PROPERTY(qreal volumen READ volumen WRITE setVolumen NOTIFY cambio)
    /// Con el modo seguro puesto, lo marcado como +18 sale difuminado.
    Q_PROPERTY(bool modoSeguro READ modoSeguro WRITE setModoSeguro NOTIFY cambio)
    /// El nombre de cada elemento debajo de su celda. Apagado de fábrica:
    /// la malla es de imágenes, y el nombre ya está en el panel.
    Q_PROPERTY(bool verNombres READ verNombres WRITE setVerNombres NOTIFY cambio)
    /// Cuánto aire hay entre las celdas de la galería: "normal" el del tema,
    /// "fina" una raya y "nada" pegadas, como un mosaico sin bordes, que es
    /// lo de fábrica desde la 0.1.31.
    Q_PROPERTY(QString separacion READ separacion WRITE setSeparacion NOTIFY cambio)
    /// Qué se ve por donde una imagen es transparente: "tablero", "blanco",
    /// "negro", "contraste" o "nada", el fondo del visor.
    Q_PROPERTY(QString vacio READ vacio WRITE setVacio NOTIFY cambio)
    /// El panel de detalle a la derecha, siempre puesto aunque no haya nada
    /// elegido: así la malla no cambia de ancho cada vez que se elige algo.
    Q_PROPERTY(bool verInspector READ verInspector WRITE setVerInspector NOTIFY cambio)
    /// La barra lateral de la izquierda. Se pliega arrastrando su borde hasta
    /// el filo de la ventana, con su botón o con Ctrl+B.
    Q_PROPERTY(bool verLateral READ verLateral WRITE setVerLateral NOTIFY cambio)
    /// Si ya se vio (o se saltó) la visita guiada de la primera vez.
    Q_PROPERTY(bool tutorialVisto READ tutorialVisto WRITE setTutorialVisto NOTIFY cambio)
    /// Si se explica qué pasa al mandar algo a la papelera. Sale hasta que se
    /// marca «no volver a mostrar».
    Q_PROPERTY(bool avisoPapelera READ avisoPapelera WRITE setAvisoPapelera NOTIFY cambio)
    /// Cuadrícula, justificado o lista (los números de `Disposicion::Modo`);
    /// -1 mientras nadie lo haya elegido.
    Q_PROPERTY(int vista READ vista WRITE setVista NOTIFY cambio)
    /// El tamaño de todo lo que no es imagen —letra, iconos, márgenes,
    /// paneles—, como un factor sobre lo que diga el tema. 1 es el tema tal
    /// cual. Las miniaturas no: esas ya tienen su tamaño con Ctrl+±.
    Q_PROPERTY(qreal escala READ escala WRITE setEscala NOTIFY cambio)
    /// Las recetas, como JSON (ver Recetas.qml).
    Q_PROPERTY(QString recetas READ recetas WRITE setRecetas NOTIFY cambio)
    /// Cuánto duran las animaciones, como un factor sobre lo suyo: 1 es lo
    /// normal, 0,5 la mitad y 0 sin animaciones.
    Q_PROPERTY(qreal ritmo READ ritmo WRITE setRitmo NOTIFY cambio)
    /// El tema de los que vienen dentro: "oscuro", "papel" o "cristal". En una
    /// instalación nueva lo elige `grafica.h` según el ordenador.
    Q_PROPERTY(QString tema READ tema WRITE setTema NOTIFY cambio)
    /// La luz de fondo de los temas que la tienen: una de las de
    /// `tema.ambientes`, o vacío para la que trae el tema.
    Q_PROPERTY(QString ambiente READ ambiente WRITE setAmbiente NOTIFY cambio)
    /// Si el cristal dobla y esmerila lo de detrás o se queda en paneles
    /// translúcidos, que no cuestan nada. La primera vez que se pone el tema se
    /// decide midiendo la tarjeta (`vidrioDecidido`); luego, quien lo usa.
    Q_PROPERTY(bool vidrio READ vidrio WRITE setVidrio NOTIFY cambio)
    /// Si ya se ofreció probar el tema cristal (SugerenciaCristal.qml).
    Q_PROPERTY(bool cristalOfrecido READ cristalOfrecido WRITE setCristalOfrecido NOTIFY cambio)
    /// Preguntar a la web, una vez al día, si hay una versión nueva. Ver
    /// `novedades.h`.
    Q_PROPERTY(bool buscarVersiones READ buscarVersiones WRITE setBuscarVersiones NOTIFY cambio)
    /// Qué hacer al tirar una principal que tiene versiones debajo: "sola"
    /// (su versión más pesada pasa a ser la principal), "todas" (la pila
    /// entera a la papelera) o vacío, que es preguntar cada vez. Se recuerda
    /// solo si quien contesta lo pide, y se vuelve a preguntar desde ajustes.
    Q_PROPERTY(QString borrarPila READ borrarPila WRITE setBorrarPila NOTIFY cambio)
    /// Cada cuánto se pegan el inicio y el fin con el imán del editor, en
    /// segundos: 0,5 deja los cortes en el segundo y el medio segundo.
    Q_PROPERTY(qreal pasoIman READ pasoIman WRITE setPasoIman NOTIFY cambio)
    /// El idioma de la interfaz: "es", "en" o vacío, que es el del sistema
    /// (español si el sistema está en español; si no, inglés). Se aplica al
    /// arrancar: ver `idiomaEfectivo` y `main.cpp`.
    Q_PROPERTY(QString idioma READ idioma WRITE setIdioma NOTIFY cambio)
    /// El que se está usando ahora, ya resuelto: "es" o "en".
    Q_PROPERTY(QString idiomaEnUso READ idiomaEnUso CONSTANT)

public:
    explicit Ajustes(QObject *padre = nullptr);
    ~Ajustes() override;

    qreal anchoLateral() const { return m_anchoLateral; }
    qreal anchoInspector() const { return m_anchoInspector; }
    bool videoAlPasar() const { return m_videoAlPasar; }
    bool sonidoAlPasar() const { return m_sonidoAlPasar; }
    QString atajos() const { return m_atajos; }
    bool sonidoPanel() const { return m_sonidoPanel; }
    bool arrancarPanel() const { return m_arrancarPanel; }
    qreal volumen() const { return m_volumen; }
    bool modoSeguro() const { return m_modoSeguro; }
    bool verNombres() const { return m_verNombres; }
    QString separacion() const { return m_separacion; }
    QString vacio() const { return m_vacio; }
    void setVacio(const QString &v);
    void setSeparacion(const QString &v);
    bool verInspector() const { return m_verInspector; }
    bool verLateral() const { return m_verLateral; }
    bool tutorialVisto() const { return m_tutorialVisto; }
    bool avisoPapelera() const { return m_avisoPapelera; }
    int vista() const { return m_vista; }
    qreal escala() const { return m_escala; }
    qreal ritmo() const { return m_ritmo; }
    QString tema() const { return m_tema; }
    QString ambiente() const { return m_ambiente; }
    bool vidrio() const { return m_vidrio; }
    bool vidrioDecidido() const;
    bool cristalOfrecido() const { return m_cristalOfrecido; }
    bool buscarVersiones() const { return m_buscarVersiones; }
    QString borrarPila() const { return m_borrarPila; }
    qreal pasoIman() const { return m_pasoIman; }
    QString idioma() const { return m_idioma; }
    QString idiomaEnUso() const { return m_idiomaEnUso; }
    /// "es" o "en" para un ajuste de `idioma`, mirando el sistema si va vacío.
    static QString idiomaEfectivo(const QString &elegido);

    void setAnchoLateral(qreal v);
    void setAnchoInspector(qreal v);
    void setVideoAlPasar(bool v);
    void setSonidoAlPasar(bool v);
    void setAtajos(const QString &v);
    void setSonidoPanel(bool v);
    void setArrancarPanel(bool v);
    void setVolumen(qreal v);
    void setModoSeguro(bool v);
    void setVerNombres(bool v);
    void setVerInspector(bool v);
    void setVerLateral(bool v);
    void setTutorialVisto(bool v);
    void setAvisoPapelera(bool v);
    void setVista(int v);
    void setEscala(qreal v);
    void setRitmo(qreal v);
    QString recetas() const { return m_recetas; }
    void setRecetas(const QString &v);
    void setTema(const QString &v);
    void setAmbiente(const QString &v);
    void setVidrio(bool v);
    void setCristalOfrecido(bool v);
    void setBuscarVersiones(bool v);
    void setBorrarPila(const QString &v);
    void setPasoIman(qreal v);
    void setIdioma(const QString &v);

    /// El nombre de una combinación de teclas, como la entiende un `Shortcut`
    /// («Ctrl+Shift+N»), o vacío si solo son modificadoras.
    Q_INVOKABLE QString nombreDeTecla(int tecla, int modificadores) const;

    /// Cómo se endereza un modelo 3D concreto: `vueltasX + 4 * vueltasZ`, 0
    /// si nunca se tocó. Es de quien lo mira, como el resto de esto: no cambia
    /// el archivo ni la biblioteca.
    Q_INVOKABLE int orientacion3d(const QString &id) const;
    Q_INVOKABLE void ponerOrientacion3d(const QString &id, int v);

signals:
    void cambio();
    /// Aparte de `cambio`: rehacer todos los atajos cada vez que se mueve el
    /// volumen no tiene sentido.
    void cambioAtajos();

private:
    void guardar(const char *clave, const QVariant &valor);

    QSettings m_disco;
    qreal m_anchoLateral = 0;
    qreal m_anchoInspector = 0;
    bool m_videoAlPasar = true;
    bool m_sonidoAlPasar = false;
    QString m_atajos;
    bool m_sonidoPanel = false;
    bool m_arrancarPanel = true;
    qreal m_volumen = 1;
    /// Arrastrando la barra llegan decenas de valores por segundo: al disco
    /// va solo el último, un rato después de soltar.
    QTimer m_guardarVolumen;
    bool m_modoSeguro = true;
    bool m_verNombres = false;
    QString m_separacion;
    QString m_vacio;
    bool m_verInspector = true;
    bool m_verLateral = true;
    bool m_tutorialVisto = false;
    bool m_avisoPapelera = true;
    int m_vista = -1;
    qreal m_escala = 1.0;
    qreal m_ritmo = 0.5;
    QString m_recetas;
    QString m_tema;
    QString m_ambiente;
    bool m_vidrio = true;
    bool m_cristalOfrecido = false;
    bool m_buscarVersiones = true;
    QString m_borrarPila;
    qreal m_pasoIman = 0.5;
    QString m_idioma;
    QString m_idiomaEnUso;
};
