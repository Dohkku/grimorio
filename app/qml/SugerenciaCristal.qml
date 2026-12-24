// «Hay un tema nuevo: ¿lo pruebas?»
//
// Las instalaciones nuevas ya salen con el cristal si el ordenador puede con
// él (grafica.h). Esto es para el resto: quien ya usaba Grimorio, a quien no se
// le cambia el aspecto sin preguntar, y quien estrena un ordenador que no pasó
// la medida.
//
// Se prueba con un clic y la tarjeta se queda para volver atrás con otro. Sale
// una vez; después, el tema está en Ajustes.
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
    /// El tema que había antes de probarlo; vacío mientras no se prueba.
    property string antes: ""
    readonly property bool probando: antes.length > 0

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
        if (!ajustes.cristalOfrecido && ajustes.tema !== "cristal") abierta = true
    }

    // Elegir un tema en los ajustes con esto abierto ya es contestar.
    Connections {
        target: ajustes
        function onCambio() {
            if (raiz.abierta && !ajustes.cristalOfrecido && ajustes.tema === "cristal") {
                ajustes.cristalOfrecido = true
                raiz.abierta = false
            }
        }
    }

    // Se traga los clics: debajo está la malla.
    MouseArea { anchors.fill: parent }

    Column {
        id: contenido
        anchors.centerIn: parent
        width: parent.width - tema.margen * 1.4
        spacing: tema.hueco * 0.7

        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: raiz.probando ? qsTr("Así se ve el tema cristal") : qsTr("Prueba el tema cristal")
            color: tema.texto
            font.pixelSize: tema.fuente
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: raiz.probando
                  ? qsTr("Sus colores se eligen en Ajustes → general, y ahí puedes cambiar de tema cuando quieras.")
                  : qsTr("Paneles de vidrio que flotan sobre una luz de color. Si no te convence, vuelves al tuyo con un clic.")
            color: tema.textoTenue
            font.pixelSize: tema.fuente * 0.9
        }
        Row {
            anchors.right: parent.right
            spacing: tema.hueco * 0.6
            Boton {
                texto: raiz.probando ? qsTr("volver al de antes") : qsTr("no, gracias")
                onPulsado: {
                    ajustes.cristalOfrecido = true
                    if (raiz.probando) ajustes.tema = raiz.antes
                    raiz.abierta = false
                }
            }
            Boton {
                texto: raiz.probando ? qsTr("quedármelo") : qsTr("probarlo")
                activo: true
                onPulsado: {
                    if (raiz.probando) {
                        raiz.abierta = false
                        return
                    }
                    raiz.antes = ajustes.tema
                    ajustes.cristalOfrecido = true
                    ajustes.tema = "cristal"
                }
            }
        }
    }
}
