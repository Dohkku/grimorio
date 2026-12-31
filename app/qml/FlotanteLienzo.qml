// Un lienzo en su propia ventana, siempre encima de las demás: el tablero al
// lado de lo que se está dibujando o modelando. Solo se mira; se coloca en
// Grimorio, y lo que se mueva allí se mueve aquí.
//
//   arrastrar            mover la ventana; por los bordes, cambiar el tamaño
//   rueda                acercar y alejar donde está el ratón
//   botón derecho o el
//   de en medio          mover el tablero
//   doble clic           ver una de cerca; otra vez, volver a verlo todo
//   Ctrl+rueda           más o menos transparente
//   P                    parar los vídeos, o ponerlos en marcha
//   G · H · F            en gris · en espejo · ver todo
//   Esc                  cerrar
//
// Corre en un proceso aparte (ver flotante.h). `mesa` son las piezas.
import QtQuick

Window {
    id: flotante
    visible: true
    color: tema.base
    title: nombreLienzo
    flags: Qt.Window | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    minimumWidth: 120
    minimumHeight: 90

    property real zoom: 1
    property real mesaX: 0
    property real mesaY: 0
    property bool gris: false
    property bool espejo: false
    /// Se ve entero, y así sigue al cambiar la ventana de tamaño.
    property bool entero: true
    property int cerca: -1

    /// Lo que ocupan las piezas. Las notas miden lo que diga su letra, así que
    /// se pregunta a lo pintado.
    function caja() {
        let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity
        for (let i = 0; i < pintadas.count; i++) {
            const p = pintadas.itemAt(i)
            if (!p) continue
            x0 = Math.min(x0, p.x); y0 = Math.min(y0, p.y)
            x1 = Math.max(x1, p.x + p.width); y1 = Math.max(y1, p.y + p.height)
        }
        return x1 > x0 ? Qt.rect(x0, y0, x1 - x0, y1 - y0) : Qt.rect(0, 0, 400, 300)
    }
    function encuadrar(r, aire) {
        zoom = Math.max(0.02, Math.min(8, (width - aire * 2) / r.width, (height - aire * 2) / r.height))
        mesaX = width / 2 - (r.x + r.width / 2) * zoom
        mesaY = height / 2 - (r.y + r.height / 2) * zoom
    }
    function verTodo() {
        entero = true
        cerca = -1
        encuadrar(caja(), 6)
    }
    function acercar(factor, x, y) {
        const z = Math.max(0.02, Math.min(8, zoom * factor))
        mesaX = x - (x - mesaX) * z / zoom
        mesaY = y - (y - mesaY) * z / zoom
        zoom = z
        entero = false
        cerca = -1
    }
    /// En espejo, el ratón pisa el otro lado.
    function xDe(x) { return espejo ? width - x : x }
    onWidthChanged: if (entero) verTodo()
    onHeightChanged: if (entero) verTodo()

    Component.onCompleted: {
        const r = caja(), forma = Math.max(0.5, Math.min(2.4, r.width / r.height))
        const lado = Math.min(Screen.desktopAvailableWidth, Screen.desktopAvailableHeight) * 0.6
        width = Math.round(forma >= 1 ? lado : lado * forma)
        height = Math.round(forma >= 1 ? lado / forma : lado)
        x = Screen.virtualX + Math.round((Screen.width - width) / 2)
        y = Screen.virtualY + Math.round((Screen.height - height) / 2)
        verTodo()
        requestActivate()
    }
    // Lo que cambia en Grimorio llega con las piezas ya puestas.
    Connections {
        target: mesa
        function onCambio() {
            videos.repartir()
            if (flotante.entero) Qt.callLater(flotante.verTodo)
        }
    }
    onZoomChanged: videos.repartir()
    onMesaXChanged: videos.repartir()
    onMesaYChanged: videos.repartir()
    VideosLienzo {
        id: videos
        candidatas: function () {
            let v = []
            for (let i = 0; i < pintadas.count; i++) {
                const p = pintadas.itemAt(i)
                if (!p || !p.foto.esVideo) continue
                const x = flotante.mesaX + p.x * flotante.zoom, y = flotante.mesaY + p.y * flotante.zoom
                const w = p.width * flotante.zoom, h = p.height * flotante.zoom
                if (x < flotante.width && y < flotante.height && x + w > 0 && y + h > 0 && w > 30)
                    v.push({ pieza: p.foto, primero: flotante.cerca === i, lado: w * h })
            }
            return v
        }
    }

    Item {
        anchors.fill: parent
        transform: Scale { origin.x: flotante.width / 2; xScale: flotante.espejo ? -1 : 1 }
        Item {
            x: flotante.mesaX
            y: flotante.mesaY
            scale: flotante.zoom
            transformOrigin: Item.TopLeft
            Repeater {
                id: pintadas
                model: mesa.piezas
                delegate: Item {
                    id: pieza
                    required property var modelData
                    readonly property bool esNota: modelData.id === undefined
                    x: modelData.x
                    y: modelData.y
                    width: esNota ? letras.implicitWidth : modelData.w
                    height: esNota ? letras.implicitHeight : modelData.w * modelData.proporcion
                    readonly property Item foto: retrato
                    PiezaLienzo {
                        id: retrato
                        anchors.fill: parent
                        original: pieza.esNota ? "" : pieza.modelData.original
                        quieto: videos.parados
                        visible: !pieza.esNota
                        el: pieza.esNota ? undefined : pieza.modelData
                        fuente: pieza.esNota ? "" : pieza.modelData.previa
                        gris: pieza.modelData.gris === true || flotante.gris
                        espejo: pieza.modelData.espejo === true
                        zoom: flotante.zoom
                    }
                    Text {
                        id: letras
                        visible: pieza.esNota
                        text: pieza.modelData.texto || ""
                        textFormat: Text.PlainText
                        color: tema.texto
                        font.pixelSize: Math.max(1, Math.round(pieza.modelData.w))
                        font.weight: Font.DemiBold
                        // Las letras no se leen del revés.
                        transform: Scale { origin.x: letras.width / 2; xScale: flotante.espejo ? -1 : 1 }
                    }
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: pintadas.count === 0
        text: qsTr("este lienzo está vacío")
        color: tema.textoTenue
        font.pixelSize: tema.fuente
    }

    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        readonly property real borde: 10
        /// Los bordes de la ventana que pisa el ratón.
        function bordes(px, py) {
            let b = 0
            if (px < borde) b |= Qt.LeftEdge
            else if (px > width - borde) b |= Qt.RightEdge
            if (py < borde) b |= Qt.TopEdge
            else if (py > height - borde) b |= Qt.BottomEdge
            return b
        }
        cursorShape: {
            if (pressedButtons & (Qt.RightButton | Qt.MiddleButton)) return Qt.ClosedHandCursor
            const b = bordes(mouseX, mouseY)
            if (b === (Qt.LeftEdge | Qt.TopEdge) || b === (Qt.RightEdge | Qt.BottomEdge)) return Qt.SizeFDiagCursor
            if (b === (Qt.RightEdge | Qt.TopEdge) || b === (Qt.LeftEdge | Qt.BottomEdge)) return Qt.SizeBDiagCursor
            if (b & (Qt.LeftEdge | Qt.RightEdge)) return Qt.SizeHorCursor
            if (b) return Qt.SizeVerCursor
            return Qt.ArrowCursor
        }
        property point agarre
        property int agarrados: 0
        property bool arrastrando: false
        onPressed: function (m) {
            flotante.requestActivate()
            agarre = Qt.point(m.x, m.y)
            agarrados = m.button === Qt.LeftButton ? bordes(m.x, m.y) : 0
            arrastrando = false
            if (agarrados) flotante.startSystemResize(agarrados)
        }
        onPositionChanged: function (m) {
            if (pressedButtons & (Qt.RightButton | Qt.MiddleButton)) {
                flotante.mesaX += (m.x - agarre.x) * (flotante.espejo ? -1 : 1)
                flotante.mesaY += m.y - agarre.y
                agarre = Qt.point(m.x, m.y)
                flotante.entero = false
                return
            }
            // Mover empieza al arrastrar y no al pulsar: el sistema se queda
            // con el ratón, y el doble clic no llegaría nunca.
            if (!pressed || agarrados || arrastrando) return
            if (Math.abs(m.x - agarre.x) + Math.abs(m.y - agarre.y) < 6) return
            arrastrando = true
            flotante.startSystemMove()
        }
        onDoubleClicked: function (m) {
            if (m.button !== Qt.LeftButton) return
            const px = (flotante.xDe(m.x) - flotante.mesaX) / flotante.zoom, py = (m.y - flotante.mesaY) / flotante.zoom
            for (let i = pintadas.count - 1; i >= 0; i--) {
                const p = pintadas.itemAt(i)
                if (px < p.x || py < p.y || px > p.x + p.width || py > p.y + p.height) continue
                if (flotante.cerca === i) break
                flotante.encuadrar(Qt.rect(p.x, p.y, p.width, p.height), 6)
                flotante.entero = false
                flotante.cerca = i
                return
            }
            flotante.verTodo()
        }
        onWheel: function (r) {
            const paso = (r.angleDelta.y || r.angleDelta.x) / 120
            if (r.modifiers & Qt.ControlModifier)
                flotante.opacity = Math.max(0.2, Math.min(1, flotante.opacity + paso * 0.1))
            else flotante.acercar(Math.pow(1.18, paso), flotante.xDe(r.x), r.y)
        }
    }

    // Cerrar, a la vista solo con el ratón encima.
    Rectangle {
        anchors { top: parent.top; right: parent.right; margins: 12 }
        width: 26
        height: 26
        radius: 13
        color: tema.fondo
        opacity: sobreCerrar.containsMouse ? 1 : raton.containsMouse ? 0.75 : 0
        Behavior on opacity { NumberAnimation { duration: 120 * tema.ritmo } }
        Icono {
            anchors.centerIn: parent
            width: 16
            height: 16
            nombre: "cerrar"
        }
        MouseArea {
            id: sobreCerrar
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: flotante.close()
        }
    }

    Shortcut { sequence: "Esc"; onActivated: flotante.close() }
    Shortcut { sequence: "G"; onActivated: flotante.gris = !flotante.gris }
    Shortcut { sequence: "H"; onActivated: flotante.espejo = !flotante.espejo }
    Shortcut { sequence: "P"; onActivated: videos.parados = !videos.parados }
    Shortcut { sequence: "F"; onActivated: flotante.verTodo() }
}
