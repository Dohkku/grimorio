// Un mando que se arrastra, con su nombre y su valor. Doble clic lo devuelve a
// su sitio; la rueda lo mueve poco a poco.
import QtQuick

Item {
    id: mando
    property string titulo: ""
    property string pista: ""
    property real valor: 0
    property real desde: 0
    property real hasta: 1
    property real deFabrica: 0
    /// Va a moverse: antes de cada gesto, para quien quiera poder deshacerlo.
    signal agarrado()
    signal movido(real v)

    readonly property real f: tema.fuente
    readonly property real parte: (valor - desde) / (hasta - desde)
    readonly property real origen: (deFabrica - desde) / (hasta - desde)
    height: Math.round(f * 3)

    Text {
        id: rotulo
        text: mando.titulo
        color: tema.texto
        font.pixelSize: Math.round(mando.f * 0.92)
    }
    Text {
        anchors { right: parent.right; baseline: rotulo.baseline }
        text: Math.round(mando.valor * 100)
        color: tema.textoTenue
        font.pixelSize: Math.round(mando.f * 0.85)
    }
    Item {
        id: carril
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Math.round(mando.f * 1.5)
        readonly property real util: width - bola.width
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: Math.max(2, Math.round(mando.f * 0.2))
            radius: height / 2
            color: tema.textoTenue
            opacity: 0.4
        }
        // Desde su sitio de fábrica, que en los de dos lados es el centro.
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: bola.width / 2 + carril.util * Math.min(mando.parte, mando.origen)
            width: carril.util * Math.abs(mando.parte - mando.origen)
            height: Math.max(2, Math.round(mando.f * 0.2))
            color: tema.seleccion
        }
        Rectangle {
            id: bola
            anchors.verticalCenter: parent.verticalCenter
            x: carril.util * Math.max(0, Math.min(1, mando.parte))
            width: Math.round(mando.f * 0.95)
            height: width
            radius: width / 2
            color: tema.texto
            scale: raton.pressed ? 1.2 : raton.containsMouse ? 1.1 : 1
            Behavior on scale { NumberAnimation { duration: 90 * tema.ritmo } }
        }
        MouseArea {
            id: raton
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            function ir(x) {
                const t = Math.max(0, Math.min(1, (x - bola.width / 2) / carril.util))
                let v = mando.desde + t * (mando.hasta - mando.desde)
                // Cerca de su sitio, se queda en él.
                if (Math.abs(t - mando.origen) < 0.02) v = mando.deFabrica
                mando.movido(v)
            }
            onPressed: function (e) { mando.agarrado(); ir(e.x) }
            onPositionChanged: function (e) { if (pressed) ir(e.x) }
            onDoubleClicked: mando.movido(mando.deFabrica)
            onWheel: function (r) {
                mando.agarrado()
                const d = (mando.hasta - mando.desde) * 0.02 * (r.angleDelta.y > 0 ? 1 : -1)
                mando.movido(Math.max(mando.desde, Math.min(mando.hasta, mando.valor + d)))
            }
            onContainsMouseChanged: containsMouse && mando.pista.length > 0 ? ventana.pistas.mostrar(mando, mando.pista) : ventana.pistas.ocultar(mando)
            Component.onDestruction: ventana.pistas.ocultar(mando)
        }
    }
}
