// La raya que separa dos paneles y sirve para moverla.
//
// La zona sensible es más ancha que la raya: una línea de un píxel se puede
// dibujar, pero no se puede agarrar. Lo que se ve es fino; lo que se pilla,
// cómodo.
//
// Mientras se arrastra no se mueve nada: solo se dice cuánto va, y la ventana
// pinta un fantasma de dónde quedaría el borde. Al soltar se aplica de una vez.
// Antes el panel cambiaba de ancho en cada movimiento del ratón, y con él la
// galería entera se recolocaba decenas de veces por segundo: con vídeos o una
// carpeta grande, arrastrar el borde iba a saltos.
import QtQuick

Item {
    id: divisor

    /// Cuánto se lleva arrastrado desde que se apretó, en píxeles. El positivo
    /// va hacia la derecha siempre; quien lo use decide el signo que le
    /// conviene.
    signal moviendo(real total)
    /// Se soltó con ese recorrido.
    signal soltado(real total)
    /// Se canceló (otra ventana se llevó el ratón, por ejemplo).
    signal cancelado()
    /// Doble clic: volver a lo que diga el tema.
    signal restablecido()

    readonly property bool arrastrando: raton.pressed

    /// Con los paneles flotando (`tema.aire`), el divisor es el hueco entre
    /// los dos y no una raya: no se pinta nada hasta pasar por encima, y
    /// entonces sale un asa en el centro, como la de una pantalla partida.
    readonly property bool flotando: tema.aire > 0
    readonly property bool vivo: raton.containsMouse || raton.pressed

    width: flotando ? tema.aire : Math.max(1, Math.round(tema.hueco * 0.3))

    Rectangle {
        visible: !divisor.flotando
        anchors.fill: parent
        color: divisor.vivo ? tema.seleccion : tema.borde
        opacity: divisor.vivo ? 1 : 0.7
        Behavior on color { ColorAnimation { duration: 90 * tema.ritmo } }
    }

    Rectangle {
        visible: divisor.flotando
        anchors.centerIn: parent
        width: Math.max(3, Math.round(tema.aire * 0.45))
        height: divisor.vivo ? Math.round(tema.fuente * (raton.pressed ? 5 : 3.6)) : Math.round(tema.fuente * 2.2)
        radius: width / 2
        color: raton.pressed ? tema.seleccion : tema.texto
        // Arrastrando, quien va con el ratón es el borde del fantasma.
        opacity: raton.pressed ? (Math.abs(raton.total) > 2 ? 0 : 1) : divisor.vivo ? 0.55 : 0
        Behavior on height { NumberAnimation { duration: 220 * tema.ritmo; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
        Behavior on opacity { NumberAnimation { duration: 140 * tema.ritmo } }
        Behavior on color { ColorAnimation { duration: 120 * tema.ritmo } }
    }

    MouseArea {
        id: raton
        anchors.fill: parent
        // A cada lado, para que se pueda agarrar sin apuntar.
        anchors.leftMargin: -tema.hueco * 0.5
        anchors.rightMargin: -tema.hueco * 0.5
        hoverEnabled: true
        cursorShape: Qt.SplitHCursor
        preventStealing: true
        /// Dónde se apretó, en la escena: el divisor no se mueve durante el
        /// arrastre, pero contarlo en la escena no depende de eso.
        property real inicio: 0
        property real total: 0
        onPressed: function (e) {
            inicio = mapToItem(null, e.x, 0).x
            total = 0
        }
        onPositionChanged: function (e) {
            if (!pressed) return
            total = mapToItem(null, e.x, 0).x - inicio
            divisor.moviendo(total)
        }
        onReleased: divisor.soltado(total)
        onCanceled: divisor.cancelado()
        onDoubleClicked: divisor.restablecido()
    }
}
