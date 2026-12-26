// El volumen: arrastrar, clic en un punto, o la rueda encima. Mueve la barra, y
// el reproductor la pasa a decibelios (`Reproductor.ganancia`): cada paso de
// rueda es el mismo salto de oído arriba que abajo.
import QtQuick

Item {
    id: volumen
    /// El reproductor (`Reproductor.qml`).
    property var rep: null
    readonly property bool hayRep: rep !== null && rep !== undefined
    readonly property real v: hayRep && !rep.silencio ? rep.volumen : 0
    readonly property real grosor: Math.max(3, Math.round(tema.fuente * 0.28))
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined

    function poner(v) {
        if (!hayRep) return
        rep.silencio = false
        rep.volumen = Math.max(0, Math.min(1, v))
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: volumen.grosor
        radius: height / 2
        color: tema.marcador
    }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width * volumen.v
        height: volumen.grosor
        radius: height / 2
        color: tema.textoTenue
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: function (e) { volumen.poner(e.x / volumen.width) }
        onPositionChanged: function (e) { if (pressed) volumen.poner(e.x / volumen.width) }
        onWheel: function (r) { if (volumen.hayRep) volumen.poner(volumen.rep.volumen + (r.angleDelta.y > 0 ? 0.05 : -0.05)) }
    }
}
