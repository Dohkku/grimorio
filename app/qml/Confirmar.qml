// La pregunta que hay que hacer antes de algo que no tiene vuelta.
//
// No es un diálogo del sistema: es una tarjeta en el centro de la ventana. Un
// diálogo aparte se puede quedar detrás, tarda en abrirse y en Wayland a veces
// aparece en otro sitio. Y el fondo se oscurece porque una pregunta que no se
// distingue del resto se contesta sin leerla.
import QtQuick

Item {
    id: raiz
    anchors.fill: parent
    // Al cerrar se desvanece en vez de desaparecer de golpe. Cerrándose ya no
    // atiende a nada.
    visible: abierto || opacity > 0
    enabled: abierto
    opacity: abierto ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo; easing.type: Easing.OutQuad } }

    property bool abierto: false
    property string titulo: ""
    property string detalle: ""
    property string confirmar: qsTr("sí")
    /// Una casilla opcional debajo del texto («no volver a mostrar»). Vacía,
    /// no sale. Quien pregunta lee `marcada` al recibir `aceptado`.
    property string casilla: ""
    property bool marcada: false
    signal aceptado()

    function preguntar(t, d, c, conCasilla) {
        titulo = t
        detalle = d
        confirmar = c
        casilla = conCasilla || ""
        marcada = false
        abierto = true
    }

    // Enter contesta que sí, como el botón resaltado.
    Shortcut {
        sequences: ["Return", "Enter"]
        enabled: raiz.abierto
        onActivated: {
            raiz.abierto = false
            raiz.aceptado()
        }
    }

    // Tapa lo de debajo, también para el ratón: mientras hay una pregunta en
    // pantalla no se puede seguir tocando lo de detrás.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: raiz.abierto = false
    }

    Rectangle {
        anchors.fill: parent
        color: tema.fondo
        opacity: 0.75
    }

    Rectangle {
        id: tarjetaCristal
        Cristal {
            anchors.fill: parent
            radio: parent.radius
            relleno: tema.panel
            marco: true
            altura: 2
            entrada: true
            desde: Item.Center
        }
        anchors.centerIn: parent
        width: Math.min(420, raiz.width * 0.8)
        height: contenido.height + tema.margen * 2
        radius: Math.max(tema.radio, tema.radioPanel)
        // El relleno, el filo y la sombra los pone el cristal de dentro.
        color: "transparent"
        border.color: tema.borde
        border.width: 0

        // Se traga los clics para que no lleguen a la capa de cerrar.
        MouseArea { anchors.fill: parent }

        Column {
            id: contenido
            anchors.centerIn: parent
            width: parent.width - tema.margen * 2
            spacing: tema.hueco

            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: raiz.titulo
                color: tema.texto
                font.pixelSize: tema.fuente * 1.1
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width
                wrapMode: Text.Wrap
                visible: raiz.detalle.length > 0
                text: raiz.detalle
                color: tema.textoTenue
                font.pixelSize: tema.fuente * 0.95
            }

            // La casilla: un cuadrado que se marca y su frase; pulsable entera.
            Item {
                visible: raiz.casilla.length > 0
                width: parent.width
                height: filaCasilla.height
                Row {
                    id: filaCasilla
                    spacing: tema.hueco * 0.6
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(tema.fuente * 1.1)
                        height: width
                        radius: Math.max(2, tema.radio * 0.4)
                        color: raiz.marcada ? tema.seleccion : "transparent"
                        border.color: raiz.marcada ? tema.seleccion : tema.textoTenue
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            visible: raiz.marcada
                            text: "✓"
                            color: tema.panel
                            font.pixelSize: tema.fuente * 0.85
                            font.weight: Font.Bold
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: raiz.casilla
                        color: tema.textoTenue
                        font.pixelSize: tema.fuente * 0.95
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: raiz.marcada = !raiz.marcada
                }
            }

            Row {
                anchors.right: parent.right
                spacing: tema.hueco * 0.6

                Boton {
                    texto: qsTr("cancelar")
                    onPulsado: raiz.abierto = false
                }
                Boton {
                    texto: raiz.confirmar
                    activo: true
                    onPulsado: {
                        raiz.abierto = false
                        raiz.aceptado()
                    }
                }
            }
        }
    }

    Keys.onEscapePressed: raiz.abierto = false
}
