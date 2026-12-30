// Un aro pequeño que gira: esto está en marcha.
import QtQuick

Item {
    id: rueda
    width: Math.round(tema.fuente * 0.8)
    height: width

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: Math.max(1.5, width * 0.16)
        border.color: tema.borde
    }
    Item {
        clip: true
        width: parent.width / 2
        height: parent.height / 2
        // Un cuarto del aro, del color de la selección, dando vueltas.
        Rectangle {
            width: rueda.width
            height: rueda.height
            radius: width / 2
            color: "transparent"
            border.width: Math.max(1.5, width * 0.16)
            border.color: tema.seleccion
        }
    }
    RotationAnimation on rotation {
        running: rueda.visible
        loops: Animation.Infinite
        from: 0
        to: 360
        duration: 900
    }
}
