// Una receta ha pasado sola por lo que acaba de entrar: hay propuestas que
// mirar. Como las otras tarjetas de la esquina, si no se contesta no pasa nada.
import QtQuick

Item {
    id: raiz
    property var recetas: null
    readonly property bool abierta: recetas !== null && recetas.sola && !recetas.abierto && !recetas.trabajando && recetas.validas.length > 0
    visible: abierta
    width: Math.min(420, parent ? parent.width * 0.4 : 420)
    height: contenido.height + tema.margen * 1.4
    Cristal {
        anchors.fill: parent
        radio: tema.radio
        relleno: tema.panel
        marco: true
        altura: 1.4
        entrada: true
        desde: Item.Bottom
    }
    MouseArea { anchors.fill: parent }
    Column {
        id: contenido
        anchors.centerIn: parent
        width: parent.width - tema.margen * 1.4
        spacing: tema.hueco * 0.7
        Text {
            width: parent.width
            wrapMode: Text.Wrap
            text: !raiz.abierta ? "" : raiz.recetas.validas.length === 1
                  ? qsTr("«%1» tiene una propuesta para lo que acaba de entrar").arg(raiz.recetas.receta.nombre)
                  : qsTr("«%1» tiene %2 propuestas para lo que acaba de entrar").arg(raiz.recetas.receta.nombre).arg(raiz.recetas.validas.length)
            color: tema.texto
            font.pixelSize: tema.fuente
        }
        Row {
            anchors.right: parent.right
            spacing: tema.hueco * 0.6
            Boton { texto: qsTr("descartar"); onPulsado: raiz.recetas.limpiar() }
            Boton { texto: qsTr("revisar"); activo: true; onPulsado: raiz.recetas.abrir([]) }
        }
    }
}
