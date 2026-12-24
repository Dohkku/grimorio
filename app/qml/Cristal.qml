// Una superficie de cristal: lo que hay debajo de un panel que flota.
//
// Cuatro capas, de abajo arriba: la sombra que lo despega de lo de detrás, el
// relleno con transparencia (`tema.vidrio`), un velo de luz que cae desde el
// filo de arriba y el filo mismo (`tema.brillo`). Con un tema sin cristal la
// sombra, el velo y el filo son transparentes y no se crean, y queda un
// rectángulo del color del panel, que es lo que había.
//
// No difumina lo de detrás de verdad: eso pide `QtQuick.Effects`, que el Qt 6.4
// de Ubuntu no trae. La luz de ambiente ya es borrosa, así que un relleno
// translúcido encima se lee igual que un vidrio esmerilado.
import QtQuick

Item {
    id: cristal
    property real radio: tema.radioPanel
    property color relleno: tema.vidrio
    /// Lo que flota más (un diálogo) pide más sombra que un panel.
    property real altura: 1
    /// Qué se pinta: "todo", "sombra" o "cuerpo". Varios paneles juntos se
    /// pintan en dos pasadas, primero las sombras y luego los cuerpos: si no,
    /// la sombra de uno cae encima del cristal del de al lado.
    property string parte: "todo"
    readonly property bool conCuerpo: parte !== "sombra"
    /// Con un tema sin cristal, una raya del color de borde alrededor: la que
    /// tenían las tarjetas y los menús antes de ponerles esto debajo.
    property bool marco: false
    /// Al aparecer, lo que lo contiene (el padre) llega un poco más pequeño y
    /// transparente y se asienta. Para diálogos y menús: sin esto saltaban a
    /// la pantalla de golpe.
    property bool entrada: false
    /// Desde dónde crece al entrar: el centro para un diálogo, arriba para un
    /// menú que cae de un botón.
    property int desde: Item.Center
    onVisibleChanged: if (visible && entrada && parent) llegada.restart()
    Component.onCompleted: if (visible && entrada && parent) llegada.restart()

    ParallelAnimation {
        id: llegada
        ScriptAction { script: cristal.parent.transformOrigin = cristal.desde }
        NumberAnimation {
            target: cristal.parent; property: "opacity"
            from: 0; to: 1; duration: 140 * tema.ritmo; easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: cristal.parent; property: "scale"
            from: cristal.desde === Item.Center ? 0.94 : 0.97; to: 1
            duration: 260 * tema.ritmo; easing.type: Easing.OutBack; easing.overshoot: 1.3
        }
    }
    readonly property bool conSombra: tema.sombra.a > 0
    readonly property bool conBrillo: tema.brillo.a > 0
    /// Lo que se ve a través con un tema líquido (`tema.liquido`). Por
    /// defecto, la ventana sin menús ni diálogos: lo que hay detrás de uno.
    /// Los paneles fijos miran solo a la escena, que no los contiene.
    property Item fuente: ventana.fondoCristal
    readonly property bool liquido: tema.liquido && fuente !== null && conCuerpo
    /// Cuánto esmerila el vidrio líquido, en px.
    property real escarcha: tema.fuente * (altura > 1.5 ? 1.6 : 0.9)
    /// El tinte del vidrio líquido, con su cantidad en el alfa.
    property color tinte: altura > 1.2 ? tema.vidrioDenso : tema.vidrio
    /// Para los vidrios que se mueven con una animación de su padre.
    property real desplazado: 0
    /// Una captura de `fuente` compartida con otros vidrios (ver Vidrio).
    property Item compartida: null


    BorderImage {
        id: sombra
        visible: cristal.conSombra && cristal.parte !== "cuerpo"
        readonly property int r: Math.max(1, Math.round(cristal.radio))
        readonly property int d: Math.round(tema.fuente * (0.9 + 0.7 * cristal.altura))
        readonly property int caida: Math.round(d * 0.45)
        anchors {
            fill: parent
            leftMargin: -2 * d
            rightMargin: -2 * d
            topMargin: -2 * d + caida
            bottomMargin: -2 * d - caida
        }
        source: visible ? "image://grim/sombra/" + r + "/" + d + "/" + tema.sombra.toString().substring(1) : ""
        // La imagen mide 2·(r + 2·d) + 2: deja dos píxeles de centro para estirar.
        border { left: r + 2 * d; right: r + 2 * d; top: r + 2 * d; bottom: r + 2 * d }
        smooth: true
    }

    Loader {
        anchors.fill: parent
        active: cristal.liquido
        sourceComponent: Vidrio {
            fuente: cristal.fuente
            radio: cristal.radio
            escarcha: cristal.escarcha
            tinte: cristal.tinte
            desplazado: cristal.desplazado
            compartida: cristal.compartida
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: cristal.conCuerpo && !cristal.liquido
        radius: cristal.radio
        color: cristal.relleno
    }

    // La luz que entra por arriba: más clara en el filo y nada a media altura.
    Loader {
        anchors.fill: parent
        active: cristal.conBrillo && cristal.conCuerpo && !cristal.liquido
        sourceComponent: Rectangle {
            radius: cristal.radio
            opacity: 0.35
            gradient: Gradient {
                GradientStop { position: 0; color: tema.brillo }
                GradientStop { position: Math.min(0.5, tema.fuente * 6 / Math.max(1, cristal.height)); color: "transparent" }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: cristal.radio
        color: "transparent"
        border.width: 1
        border.color: cristal.conBrillo ? tema.brillo : tema.borde
        visible: (cristal.conBrillo || cristal.marco) && cristal.conCuerpo && !cristal.liquido
    }
}
