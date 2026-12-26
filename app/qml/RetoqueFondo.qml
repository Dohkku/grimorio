// El recorte de un fondo mientras se retoca: lo pinta, y encima el pincel y el
// recuadro. Los mandos van aparte, en el visor; aquí está lo que toca la imagen.
import QtQuick
import Grimorio 1.0

Item {
    id: rf
    /// "mover", "dejar", "quitar" o "trozo".
    property string util: "mover"
    /// Del pincel, en partes del lado mayor de la imagen.
    property real radio: 0.03
    /// El pincel mira la foto y se para en los contornos. Con Alt, al revés de
    /// lo que esté puesto.
    property bool listo: true
    property real alcance: 0.35
    readonly property bool pintando: util === "dejar" || util === "quitar"
    readonly property bool conBordes: listo !== raton.alt
    property alias motor: motor
    readonly property real ladoMayor: Math.max(width, height)
    signal trozoPedido(string imagen)
    onUtilChanged: asomar.restart()
    onRadioChanged: asomar.restart()
    onAlcanceChanged: asomar.restart()
    onListoChanged: asomar.restart()

    Retoque {
        id: motor
        anchors.fill: parent
        fantasma: rf.util !== "mover"
        tinte: rf.util === "dejar" ? tema.seleccion : tema.texto
    }

    MouseArea {
        id: raton
        anchors.fill: parent
        enabled: rf.util !== "mover" && motor.listo && !motor.guardando
        hoverEnabled: true
        cursorShape: rf.util === "trozo" ? Qt.CrossCursor : Qt.BlankCursor
        property real x0: 0
        property real y0: 0
        property bool alt: false
        onContainsMouseChanged: if (!containsMouse) motor.tantear(0, 0, 0, 0)
        onPressed: function (e) {
            x0 = e.x
            y0 = e.y
            alt = (e.modifiers & Qt.AltModifier) !== 0
            if (rf.util === "trozo") return
            motor.apuntarPaso()
            pasar(e.x, e.y)
        }
        onPositionChanged: function (e) {
            alt = (e.modifiers & Qt.AltModifier) !== 0
            if (rf.pintando) asomar.restart()
            if (!pressed || rf.util === "trozo") return
            // Mirando la foto cada toque cuesta: solo cuando se ha avanzado.
            if (rf.conBordes && Math.hypot(e.x - x0, e.y - y0) < rf.radio * rf.ladoMayor * 0.3) return
            pasar(e.x, e.y)
            x0 = e.x
            y0 = e.y
        }
        function pasar(x, y) {
            if (rf.conBordes) motor.trazoListo(x0 / width, y0 / height, x / width, y / height, rf.radio, rf.alcance, rf.util === "dejar")
            else motor.trazo(x0 / width, y0 / height, x / width, y / height, rf.radio, rf.util === "dejar")
        }
        // Lo que cogería, a lo sumo una vez por fotograma.
        Timer {
            id: asomar
            interval: 15
            onTriggered: rf.pintando && rf.conBordes && raton.containsMouse && !raton.pressed
                         ? motor.tantear(raton.mouseX / raton.width, raton.mouseY / raton.height, rf.radio, rf.alcance) : motor.tantear(0, 0, 0, 0)
        }
        onReleased: function (e) {
            if (rf.util !== "trozo") return
            const t = motor.sacarTrozo(x0 / width, y0 / height, (e.x - x0) / width, (e.y - y0) / height)
            if (t.length > 0) rf.trozoPedido(t)
        }
    }

    Rectangle {
        visible: raton.containsMouse && rf.pintando
        width: rf.radio * 2 * rf.ladoMayor
        height: width
        radius: width / 2
        x: raton.mouseX - width / 2
        y: raton.mouseY - height / 2
        color: "transparent"
        opacity: rf.conBordes ? 0.45 : 1
        border.width: 2
        border.color: rf.util === "dejar" ? tema.seleccion : tema.texto
        // Un segundo borde: con uno, sobre su mismo color desaparece.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            radius: width / 2
            color: "transparent"
            border.width: 1
            border.color: tema.fondo
        }
    }
    Rectangle {
        visible: rf.util === "trozo" && raton.pressed
        x: Math.min(raton.x0, raton.mouseX)
        y: Math.min(raton.y0, raton.mouseY)
        width: Math.abs(raton.mouseX - raton.x0)
        height: Math.abs(raton.mouseY - raton.y0)
        color: "transparent"
        border.width: 2
        border.color: tema.seleccion
    }
}
