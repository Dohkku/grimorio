// Vidrio líquido de verdad: lo que hay detrás de este rectángulo, doblado en
// el canto, esmerilado en el centro, teñido y con un filo de luz. El cálculo
// está en `sombreadores/vidrio.frag`; aquí se captura lo de detrás y se le
// pasan las medidas.
//
// Lo de detrás es `fuente`, un elemento que **no** puede contener a este
// vidrio: se capturaría a sí mismo. Por eso la ventana separa la escena (la
// luz, el lienzo y la malla) de los paneles que flotan encima, y los menús y
// diálogos, que flotan sobre todo, miran a la ventana entera sin ellos.
//
// La forma admite una segunda caja fundida con la primera (`gota`, en px
// desde la esquina de este elemento): con eso se estira una pastilla de un
// sitio a otro como una gota de gel.
import QtQuick

Item {
    id: vidrio

    /// Lo que se ve a través.
    property Item fuente: null
    property real radio: tema.radioPanel
    /// Ancho del canto que dobla, en px.
    property real bisel: Math.min(Math.min(width, height) * 0.5, tema.fuente * 1.6)
    /// Cuánto dobla el canto, en px.
    property real refraccion: tema.fuente * 1.4
    /// Cuánto se separan los colores en el canto.
    property real dispersion: 0.12
    /// Desviación del esmerilado del centro, en px. 0, transparente del todo.
    property real escarcha: tema.fuente * 0.9
    property real saturacion: 1.5
    /// El tinte con su cantidad en el alfa: el color de vidrio del tema.
    property color tinte: tema.vidrio
    property real brillo: 0.55
    /// La caja: por defecto, el elemento entero.
    property rect caja: Qt.rect(0, 0, width, height)
    /// La gota fundida, en px desde la esquina; ancho 0, sin gota.
    property rect gota: Qt.rect(0, 0, 0, 0)
    property real radioGota: radio
    property real blanduraGota: tema.fuente * 1.2
    /// Un resplandor al apretar: dónde (px) y cuánto (0..1).
    property point puntoToque: Qt.point(0, 0)
    property real fuerzaToque: 0
    /// Lo de la gota, más claro que la caja (ver vidrio.frag).
    property real gotaClara: 0
    readonly property real margen: Math.ceil(refraccion + 2)
    /// Una captura compartida de `fuente` entera, si la hay. Varios vidrios
    /// sobre lo mismo (las dos barras, la gota de las vistas) leen así de una
    /// sola captura por fotograma en vez de volver a pintar la escena cada uno.
    property Item compartida: null
    /// Si `fuente` solo existe para verse a través de este vidrio. Con
    /// `visible: false` no vale: lo oculto no prepara sus trazos, y los iconos
    /// salían vacíos.
    property bool esconderFuente: false

    // Dónde cae este vidrio (con su margen) dentro de `fuente`, en px.
    // La posición de todos los antepasados, leída para que la zona se rehaga
    // cuando cualquiera se mueva: un menú o una pista se colocan moviendo su
    // caja, no el vidrio, y con solo el padre la captura se quedaba donde
    // estaba al crearse (se veía la luz de la esquina en vez de lo de detrás).
    readonly property real ancestros: {
        let s = 0
        for (let it = vidrio; it; it = it.parent) s += it.x + it.y + it.width * 1e-3 + it.scale
        return s
    }
    readonly property rect zona: {
        if (!vidrio.fuente) return Qt.rect(0, 0, 0, 0)
        void (vidrio.ancestros + vidrio.width + vidrio.height
              + vidrio.fuente.width + vidrio.fuente.height + vidrio.desplazado)
        const o = vidrio.mapToItem(vidrio.fuente, -vidrio.margen, -vidrio.margen)
        return Qt.rect(Math.round(o.x), Math.round(o.y),
                       Math.round(vidrio.width + vidrio.margen * 2),
                       Math.round(vidrio.height + vidrio.margen * 2))
    }

    // Lo de detrás, con el margen alrededor. La posición se rehace cuando el
    // vidrio o lo de detrás se mueven o cambian de tamaño.
    ShaderEffectSource {
        id: captura
        width: 0
        height: 0
        sourceItem: vidrio.compartida ? null : vidrio.fuente
        live: true
        recursive: false
        hideSource: vidrio.esconderFuente
        mipmap: true
        smooth: true
        sourceRect: vidrio.zona
    }
    /// Lo pone quien mueva el vidrio sin cambiar su x/y (una animación de
    /// un antepasado, por ejemplo) para que la captura lo siga.
    property real desplazado: 0

    ShaderEffect {
        anchors.fill: parent
        visible: vidrio.fuente !== null
        property variant fondo: vidrio.compartida ? vidrio.compartida : captura
        // Qué parte de la textura es la zona de este vidrio, de 0 a 1.
        // La compartida puede ser de un trozo de `fuente` (su sourceRect).
        readonly property rect deLaCompartida: vidrio.compartida
            && vidrio.compartida.sourceRect.width > 0
            ? vidrio.compartida.sourceRect
            : Qt.rect(0, 0, vidrio.fuente ? vidrio.fuente.width : 1, vidrio.fuente ? vidrio.fuente.height : 1)
        property vector4d trozo: vidrio.compartida
            ? Qt.vector4d((vidrio.zona.x - deLaCompartida.x) / deLaCompartida.width,
                          (vidrio.zona.y - deLaCompartida.y) / deLaCompartida.height,
                          vidrio.zona.width / deLaCompartida.width, vidrio.zona.height / deLaCompartida.height)
            : Qt.vector4d(0, 0, 1, 1)
        property size tam: Qt.size(vidrio.width, vidrio.height)
        property real margen: vidrio.margen
        property vector4d caja: Qt.vector4d(vidrio.caja.x + vidrio.caja.width / 2,
                                            vidrio.caja.y + vidrio.caja.height / 2,
                                            vidrio.caja.width / 2, vidrio.caja.height / 2)
        property real radio: vidrio.radio
        property vector4d gota: Qt.vector4d(vidrio.gota.x + vidrio.gota.width / 2,
                                            vidrio.gota.y + vidrio.gota.height / 2,
                                            vidrio.gota.width / 2, vidrio.gota.height / 2)
        property point gotaForma: Qt.point(vidrio.radioGota, vidrio.blanduraGota)
        property real bisel: vidrio.bisel
        property real refraccion: vidrio.refraccion
        property real dispersion: vidrio.dispersion
        property real escarcha: vidrio.escarcha
        property real saturacion: vidrio.saturacion
        property color tinte: vidrio.tinte
        property point luz: Qt.point(-0.35, -1)
        property real brillo: vidrio.brillo
        property real filo: Math.max(1.2, tema.fuente * 0.12)
        property vector3d toque: Qt.vector3d(vidrio.puntoToque.x, vidrio.puntoToque.y, vidrio.fuerzaToque)
        property real gotaClara: vidrio.gotaClara
        fragmentShader: "qrc:/sombreadores/vidrio.frag.qsb"
    }
}
