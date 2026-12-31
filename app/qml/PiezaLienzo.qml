// Un elemento puesto en un lienzo: su imagen con el giro que tenga, y lo que se
// le haya hecho en ese lienzo y solo en él (gris, espejo). La usan la mesa de
// Grimorio (VisorLienzo.qml) y la que flota (FlotanteLienzo.qml).
import QtQuick
import "vista.js" as Vista

Item {
    id: pieza
    /// Lo que se sabe del elemento, o undefined: `{id, nombre, giro, adulto,
    /// movil}`, con `movil` "video" o "gif" si se mueve.
    property var el: undefined
    /// La dirección de su imagen, o "".
    property url fuente: ""
    /// Su archivo, para lo que se mueve.
    property url original: ""
    /// Que un GIF no se mueva.
    property bool quieto: false
    property bool gris: false
    property bool espejo: false
    /// Se sabe ya qué hay: sin imagen, no es que esté por llegar.
    property bool sabido: true
    property real zoom: 1

    readonly property bool deLado: el !== undefined && el.giro % 180 !== 0
    readonly property bool tapada: el !== undefined && el.adulto && ajustes.modoSeguro
    readonly property bool esVideo: el !== undefined && el.movil === "video" && !tapada
    readonly property bool esGif: el !== undefined && el.movil === "gif" && !tapada
    /// Donde se mete el reproductor (VideosLienzo.qml).
    readonly property Item huecoVideo: hueco

    Item {
        id: vuelta
        anchors.fill: parent
        // El espejo va por fuera del giro: le da la vuelta a lo que se ve.
        transform: Scale { origin.x: pieza.width / 2; xScale: pieza.espejo !== (pieza.el !== undefined && Vista.enEspejo(pieza.el.giro)) ? -1 : 1 }

        Item {
            anchors.centerIn: parent
            width: pieza.deLado ? parent.height : parent.width
            height: pieza.deLado ? parent.width : parent.height
            rotation: pieza.el ? pieza.el.giro : 0

            Image {
                id: imagen
                anchors.fill: parent
                visible: !pieza.gris && !gif.item
                source: pieza.fuente
                asynchronous: true
                mipmap: true
                // Pequeña mientras se vea pequeña: con cien piezas a la
                // vista, cien previas enteras serían cientos de megas.
                sourceSize.width: pieza.tapada ? 6 : grande ? 0 : 400
                property bool grande: false
                readonly property bool pideGrande: pieza.width * pieza.zoom > 380
                onPideGrandeChanged: if (pideGrande) grande = true
                Component.onCompleted: if (pideGrande) grande = true
                fillMode: Image.Stretch
            }
            ShaderEffect {
                anchors.fill: parent
                visible: pieza.gris && imagen.status === Image.Ready && !gif.item
                property variant fuente: imagen
                fragmentShader: "qrc:/sombreadores/gris.frag.qsb"
            }
            // Un GIF, moviéndose. Solo si se ve algo de él: decodifica en el
            // hilo de la interfaz.
            Loader {
                id: gif
                anchors.fill: parent
                active: pieza.esGif && pieza.width * pieza.zoom > 40
                layer.enabled: pieza.gris && active
                layer.effect: ShaderEffect {
                    property variant fuente: source
                    property variant source
                    fragmentShader: "qrc:/sombreadores/gris.frag.qsb"
                }
                sourceComponent: AnimatedImage {
                    source: pieza.original
                    paused: pieza.quieto
                    fillMode: Image.Stretch
                    smooth: true
                }
            }
        }

        // El reproductor pone él su giro. En gris va por una capa, del tamaño
        // con el que se ve, que si no, al acercarse saldría borroso.
        Item {
            id: hueco
            anchors.fill: parent
            layer.enabled: pieza.gris && pieza.esVideo && children.length > 0
            layer.textureSize: Qt.size(Math.max(1, Math.min(2048, width * pieza.zoom)),
                                       Math.max(1, Math.min(2048, height * pieza.zoom)))
            layer.effect: ShaderEffect {
                property variant source
                property variant fuente: source
                fragmentShader: "qrc:/sombreadores/gris.frag.qsb"
            }
        }
    }
    // En la papelera o borrada: su hueco, que es donde volverá.
    Item {
        anchors.fill: parent
        visible: pieza.sabido && pieza.fuente.toString().length === 0
        Rectangle {
            width: pieza.width * pieza.zoom
            height: pieza.height * pieza.zoom
            scale: 1 / pieza.zoom
            transformOrigin: Item.TopLeft
            color: "transparent"
            border.color: tema.borde
            border.width: 1
        }
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.9
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: pieza.el ? pieza.el.nombre : qsTr("en la papelera")
            color: tema.textoTenue
            font.pixelSize: Math.max(1, pieza.width * 0.06)
        }
    }
}
