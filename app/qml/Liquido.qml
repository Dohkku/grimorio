// El cuerpo de un menú: un líquido que sale de su botón, llena su sitio y se
// queda en una pieza con el botón. Al cerrar, el camino de vuelta. La forma y
// su movimiento, en `sombreadores/liquido.frag`.
//
// Se pone al lado del cuadro del menú, después de él y con su mismo padre. El
// cuadro lleva solo lo suyo (textos, filas): el fondo, el filo y la sombra los
// pone esto, que además lo pinta en su lugar. El ratón lo sigue atendiendo el
// cuadro, que no se mueve de donde está.
//
// Con `boton`, lo que dice el botón se vuelve a pintar encima del líquido: el
// de verdad queda debajo. Mientras dura, el botón tiene que quitarse su marco
// (`fundido`), o se vería el contorno de la pieza dentro de la otra.
import QtQuick

Item {
    id: liquido
    property Item cuadro: null
    property Item boton: null
    /// De 0, solo el botón, a 1, lleno. A velocidad constante: el líquido ya
    /// lleva dentro cómo se frena.
    property real avance: 0
    /// Lo que se pulsó, en coordenadas del padre. Sin botón, de ahí sale.
    property rect ancla: Qt.rect(0, 0, 1, 1)

    /// Solo se funden si el menú cuelga del botón. Sin sitio debajo, el menú
    /// sube y lo tapa: entonces sale de él y ya está.
    readonly property bool conPestana: boton !== null && cuadro !== null
                                       && cuadro.y >= ancla.y + ancla.height

    readonly property real orilla: Math.round(tema.fuente * 1.2)
    readonly property real izq: conPestana ? Math.min(cuadro.x, ancla.x) : cuadro ? cuadro.x : 0
    readonly property real der: cuadro ? Math.max(cuadro.x + cuadro.width, conPestana ? ancla.x + ancla.width : 0) : 0
    readonly property real alto: conPestana ? ancla.y : cuadro ? cuadro.y : 0
    x: Math.round(izq - orilla)
    y: Math.round(alto - orilla)
    width: Math.round(der + orilla) - x
    height: cuadro ? Math.round(cuadro.y + cuadro.height + orilla) - y : 0
    // También antes de salir: el cuadro se pinta a través de esto, y sin ello
    // asomaba suelto, sin nada detrás, mientras se montaba.
    visible: cuadro !== null

    Cristal {
        parte: "sombra"
        altura: 1.4
        radio: liquido.cuadro ? liquido.cuadro.radius : 0
        opacity: liquido.avance * liquido.avance * liquido.avance
        x: liquido.cuadro ? liquido.cuadro.x - liquido.x : 0
        y: liquido.cuadro ? liquido.cuadro.y - liquido.y : 0
        width: liquido.cuadro ? liquido.cuadro.width : 0
        height: liquido.cuadro ? liquido.cuadro.height : 0
    }

    // Lo de detrás, ya esmerilado y teñido, liso: la forma la pone el sombreador.
    Item {
        id: pano
        anchors.fill: parent
        Rectangle { anchors.fill: parent; color: tema.panel; visible: !tema.liquido }
        Loader {
            anchors.fill: parent
            active: tema.liquido
            sourceComponent: Vidrio {
                fuente: ventana.fondoCristal
                radio: 0
                refraccion: 0
                dispersion: 0
                brillo: 0
                tinte: tema.vidrioDenso
                escarcha: tema.fuente * 1.6
            }
        }
    }
    Item {
        id: carga
        anchors.fill: parent
        ShaderEffectSource {
            x: liquido.cuadro ? liquido.cuadro.x - liquido.x : 0
            y: liquido.cuadro ? liquido.cuadro.y - liquido.y : 0
            width: liquido.cuadro ? liquido.cuadro.width : 0
            height: liquido.cuadro ? liquido.cuadro.height : 0
            sourceItem: liquido.visible ? liquido.cuadro : null
            hideSource: true
        }
        ShaderEffectSource {
            visible: liquido.conPestana
            x: liquido.ancla.x - liquido.x
            y: liquido.ancla.y - liquido.y
            width: liquido.ancla.width
            height: liquido.ancla.height
            sourceItem: liquido.visible && liquido.conPestana ? liquido.boton : null
        }
    }
    ShaderEffectSource { id: capturaPano; width: 0; height: 0; sourceItem: pano; hideSource: true }
    ShaderEffectSource { id: capturaCarga; width: 0; height: 0; sourceItem: carga; hideSource: true }

    ShaderEffect {
        anchors.fill: parent
        property variant fondo: capturaPano
        property variant dentro: capturaCarga
        property real avance: liquido.avance
        property size tam: Qt.size(width, height)
        property rect panel: liquido.cuadro
            ? Qt.rect(liquido.cuadro.x - liquido.x, liquido.cuadro.y - liquido.y, liquido.cuadro.width, liquido.cuadro.height)
            : Qt.rect(0, 0, 0, 0)
        property rect pestana: liquido.conPestana
            ? Qt.rect(liquido.ancla.x - liquido.x, liquido.ancla.y - liquido.y, liquido.ancla.width, liquido.ancla.height)
            : Qt.rect(0, 0, 0, 0)
        property point radios: Qt.point(liquido.cuadro ? liquido.cuadro.radius : 0,
                                        Math.min(tema.radio, liquido.ancla.height / 2))
        // Dentro del panel siempre: con el menú apartado de lo que se pulsó
        // (pegado al borde de la ventana), entra por lo más cercano.
        property vector3d boca: {
            const cx = Math.max(panel.x, Math.min(panel.x + panel.width, liquido.ancla.x + liquido.ancla.width / 2 - liquido.x))
            const cy = Math.max(panel.y, Math.min(panel.y + panel.height, liquido.ancla.y + liquido.ancla.height / 2 - liquido.y))
            return Qt.vector3d(cx, cy, Math.max(tema.fuente * 0.3, Math.min(liquido.ancla.width / 2, panel.width / 2)))
        }
        property real fusion: tema.fuente * 1.3
        property real bisel: tema.fuente * 1.1
        property real refraccion: tema.liquido ? tema.fuente * 0.9 : 0
        property real filo: tema.liquido ? Math.max(1.2, tema.fuente * 0.12) : 1.5
        property real brillo: tema.liquido ? 0.55 : 0
        property color raya: tema.liquido ? "transparent" : tema.borde
        fragmentShader: "qrc:/sombreadores/liquido.frag.qsb"
    }
}
