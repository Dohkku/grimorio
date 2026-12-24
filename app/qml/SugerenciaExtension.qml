// «Esto, desde el navegador, es un clic»
//
// Sale la primera vez que alguien trae algo de la web a mano —pega o suelta
// una dirección, o una imagen copiada en el navegador— y la extensión no ha
// hablado nunca con Grimorio. Es el momento en que la extensión le ahorraría
// algo, y no al abrir el programa, cuando no viene a cuento.
//
// Una vez y nada más: «cómo instalarla» lleva a Ajustes → navegador, donde
// están los pasos, y «no, gracias» la apaga para siempre. Las dos cosas
// quedan apuntadas (`puerta.sugerenciaContestada`). Si se cierra Grimorio sin
// contestar, puede volver a salir otro día.
import QtQuick

Rectangle {
    id: raiz
    Cristal {
        anchors.fill: parent
        radio: parent.radius
        relleno: tema.panel
        marco: true
        altura: 1.4
        entrada: true
        desde: Item.Bottom
    }
    property bool abierta: false

    signal instrucciones()

    // Al cerrar se desvanece en vez de desaparecer de golpe. Cerrándose ya no
    // atiende a nada.
    visible: abierta || opacity > 0
    enabled: abierta
    opacity: abierta ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo; easing.type: Easing.OutQuad } }
    width: Math.min(420, parent ? parent.width * 0.4 : 420)
    height: contenido.height + tema.margen * 1.4
    radius: tema.radio
    // El relleno, el filo y la sombra los pone el cristal de dentro.
    color: "transparent"
    border.color: tema.borde
    border.width: 0

    function ofrecer() {
        if (puerta.sugerible) abierta = true
    }

    function contestar() {
        abierta = false
        puerta.sugerenciaContestada()
    }

    // Si la extensión saluda mientras está abierta, ya no hace falta.
    Connections {
        target: puerta
        function onExtensionCambio() { if (!puerta.sugerible) raiz.abierta = false }
    }

    // Se traga los clics: debajo está la malla.
    MouseArea { anchors.fill: parent }

    Column {
        id: contenido
        anchors.centerIn: parent
        width: parent.width - tema.margen * 1.4
        spacing: tema.hueco * 0.7

        Row {
            spacing: tema.hueco * 0.5
            Icono {
                anchors.verticalCenter: parent.verticalCenter
                nombre: "externo"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTr("Guarda desde el navegador con un clic")
                color: tema.texto
                font.pixelSize: tema.fuente
                font.weight: Font.DemiBold
            }
        }

        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: qsTr("Con la extensión de Grimorio no hace falta copiar direcciones: clic derecho en cualquier web → «Guardar en Grimorio», y en Instagram, TikTok, X, 4chan y Pinterest un botón encima de cada foto o vídeo que se lleva el original. Funciona en Brave, Chrome, Edge y Vivaldi.")
            color: tema.textoTenue
            font.pixelSize: tema.fuente * 0.9
        }

        Row {
            anchors.right: parent.right
            spacing: tema.hueco * 0.6
            Boton {
                texto: qsTr("no, gracias")
                onPulsado: raiz.contestar()
            }
            Boton {
                texto: qsTr("cómo instalarla")
                activo: true
                onPulsado: {
                    raiz.contestar()
                    raiz.instrucciones()
                }
            }
        }
    }
}
