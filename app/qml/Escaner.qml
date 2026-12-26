// Una imagen mientras el programa la mira (quitarle el fondo, buscar las que se
// le parecen): una línea de luz la recorre y enciende sus contornos.
//
// Se pone encima de la imagen, con su mismo sitio, y la pinta entera. Entra y
// se va fundiéndose. Con las animaciones quitadas la línea se queda quieta en
// medio: sigue diciendo que se está en ello.
import QtQuick

Item {
    id: escaner
    /// La `Image` que se mira.
    property Item fuente: null
    property bool enMarcha: false
    visible: fuerza > 0 && fuente !== null

    property real fuerza: enMarcha ? 1 : 0
    Behavior on fuerza { NumberAnimation { duration: 260 * tema.ritmo } }

    property real fase: 0.5
    property real sentido: 1
    SequentialAnimation {
        running: escaner.visible && tema.ritmo > 0
        loops: Animation.Infinite
        PropertyAction { target: escaner; property: "sentido"; value: 1 }
        NumberAnimation { target: escaner; property: "fase"; from: -0.06; to: 1.06; duration: 1500; easing.type: Easing.InOutSine }
        PropertyAction { target: escaner; property: "sentido"; value: -1 }
        NumberAnimation { target: escaner; property: "fase"; from: 1.06; to: -0.06; duration: 1500; easing.type: Easing.InOutSine }
    }

    ShaderEffect {
        anchors.fill: parent
        property var source: escaner.fuente
        property real fase: escaner.fase
        property real sentido: escaner.sentido
        property real fuerza: escaner.fuerza
        property color tinta: tema.seleccion
        property size tam: Qt.size(Math.max(1, width), Math.max(1, height))
        fragmentShader: "qrc:/sombreadores/escaner.frag.qsb"
    }
}
