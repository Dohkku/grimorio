// La visita guiada: unos pocos pasos por la ventana, señalando cada parte.
//
// Sale sola la primera vez que se abre Grimorio en un ordenador (ver
// `Novedades::primeraVez`), y cuando se quiera desde Ajustes → general →
// «ver la visita guiada». Cada paso apaga la ventana menos la parte de la que
// habla, con un recuadro alrededor, y pone al lado una tarjeta corta. Nada se
// toca por debajo mientras dura: es para mirar, no para ir pulsando.
import QtQuick

Item {
    id: visita
    anchors.fill: parent
    // Al cerrar se desvanece en vez de desaparecer de golpe. Cerrándose ya no
    // atiende a nada.
    visible: abierta || opacity > 0
    enabled: abierta
    opacity: abierta ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo; easing.type: Easing.OutQuad } }
    z: 90

    property bool abierta: false
    property int paso: 0

    /// Los pasos: qué se señala (un Item o null para el centro), un título y
    /// el texto. La función que devuelve el objetivo se evalúa al mostrar el
    /// paso, para que valga aunque los paneles se hayan movido.
    property var pasos: []
    /// Lo que se señala en el paso actual, o null.
    property Item objetivo: null

    function abrir() {
        pasos = ventana.pasosTutorial()
        paso = 0
        abierta = true
        colocar()
    }
    function cerrar() {
        abierta = false
        ajustes.tutorialVisto = true
    }
    function ir(n) {
        if (n < 0) return
        if (n >= pasos.length) { cerrar(); return }
        paso = n
        colocar()
    }

    /// El recuadro del paso, en coordenadas de la visita. Si no hay objetivo
    /// (o no se ve), un hueco vacío en el centro y la tarjeta en medio.
    property rect hueco: Qt.rect(width / 2, height / 2, 0, 0)

    function colocar() {
        if (!abierta || pasos.length === 0) return
        const p = pasos[paso]
        objetivo = p.objetivo ? p.objetivo() : null
        if (objetivo && objetivo.visible && objetivo.width > 0) {
            const a = objetivo.mapToItem(visita, 0, 0)
            const m = tema.hueco * 0.6
            hueco = Qt.rect(Math.max(0, a.x - m), Math.max(0, a.y - m),
                            Math.min(width, objetivo.width + m * 2), Math.min(height, objetivo.height + m * 2))
        } else {
            objetivo = null
            hueco = Qt.rect(width / 2, height / 2, 0, 0)
        }
    }
    onWidthChanged: colocar()
    onHeightChanged: colocar()

    // Se come todo el ratón: debajo no se pulsa nada mientras dura.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        onWheel: function (w) { w.accepted = true }
    }

    // El velo, en cuatro trozos alrededor del hueco.
    readonly property color velo: tema.fondo
    readonly property real opacidadVelo: 0.82
    Rectangle { x: 0; y: 0; width: parent.width; height: visita.hueco.y; color: visita.velo; opacity: visita.opacidadVelo }
    Rectangle {
        x: 0; y: visita.hueco.y + visita.hueco.height
        width: parent.width; height: parent.height - y
        color: visita.velo; opacity: visita.opacidadVelo
    }
    Rectangle {
        x: 0; y: visita.hueco.y; width: visita.hueco.x; height: visita.hueco.height
        color: visita.velo; opacity: visita.opacidadVelo
    }
    Rectangle {
        x: visita.hueco.x + visita.hueco.width; y: visita.hueco.y
        width: parent.width - x; height: visita.hueco.height
        color: visita.velo; opacity: visita.opacidadVelo
    }

    // El recuadro, con un latido suave para que el ojo vaya ahí.
    Rectangle {
        id: recuadro
        visible: visita.objetivo !== null
        x: visita.hueco.x; y: visita.hueco.y
        width: visita.hueco.width; height: visita.hueco.height
        color: "transparent"
        radius: tema.radio
        border.color: tema.seleccion
        border.width: 2
        Behavior on x { NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }
        SequentialAnimation on opacity {
            running: visita.abierta && recuadro.visible
            loops: Animation.Infinite
            NumberAnimation { to: 0.45; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        }
    }

    // La tarjeta: al lado del hueco donde quepa, o en el centro.
    Rectangle {
        id: tarjeta
        Cristal {
            anchors.fill: parent
            radio: parent.radius
            relleno: tema.panel
            marco: true
            altura: 2
            entrada: true
            desde: Item.Center
        }
        width: Math.min(tema.fuente * 26, visita.width * 0.8)
        height: contenido.implicitHeight + tema.margen * 2
        radius: Math.max(tema.radio, tema.radioPanel)
        // El relleno, el filo y la sombra los pone el cristal de dentro.
        color: "transparent"
        border.color: tema.borde
        border.width: 0

        readonly property real sep: tema.hueco * 1.5
        readonly property var sitio: {
            const h = visita.hueco
            const w = width, alto = height
            const cabe = function (x, y) {
                return x >= tema.hueco && y >= tema.hueco
                    && x + w <= visita.width - tema.hueco && y + alto <= visita.height - tema.hueco
            }
            const centroY = Math.max(tema.hueco, Math.min(visita.height - alto - tema.hueco, h.y + h.height / 2 - alto / 2))
            const centroX = Math.max(tema.hueco, Math.min(visita.width - w - tema.hueco, h.x + h.width / 2 - w / 2))
            if (visita.objetivo === null)
                return { x: (visita.width - w) / 2, y: (visita.height - alto) / 2 }
            const opciones = [
                { x: h.x + h.width + sep, y: centroY },          // a la derecha
                { x: h.x - w - sep, y: centroY },                  // a la izquierda
                { x: centroX, y: h.y + h.height + sep },           // debajo
                { x: centroX, y: h.y - alto - sep }                // encima
            ]
            for (let i = 0; i < opciones.length; i++)
                if (cabe(opciones[i].x, opciones[i].y)) return opciones[i]
            // Un objetivo que ocupa casi todo (la galería): la tarjeta, dentro.
            return { x: h.x + h.width - w - tema.margen, y: h.y + h.height - alto - tema.margen }
        }
        x: sitio.x
        y: sitio.y
        Behavior on x { NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }

        Column {
            id: contenido
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: tema.margen }
            spacing: tema.hueco

            Text {
                width: parent.width
                text: visita.pasos.length > 0 ? visita.pasos[visita.paso].titulo : ""
                color: tema.texto
                font.pixelSize: tema.fuente * 1.25
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
            }
            Text {
                width: parent.width
                text: visita.pasos.length > 0 ? visita.pasos[visita.paso].texto : ""
                color: tema.textoTenue
                font.pixelSize: tema.fuente
                lineHeight: 1.15
                wrapMode: Text.WordWrap
                textFormat: Text.StyledText
            }

            Item {
                width: parent.width
                height: botones.height

                // Por dónde se va: un punto por paso.
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: tema.hueco * 0.5
                    Repeater {
                        model: visita.pasos.length
                        Rectangle {
                            required property int index
                            width: index === visita.paso ? tema.fuente * 1.1 : tema.fuente * 0.45
                            height: tema.fuente * 0.45
                            radius: height / 2
                            color: index === visita.paso ? tema.seleccion : tema.borde
                            Behavior on width { NumberAnimation { duration: 160 * tema.ritmo } }
                        }
                    }
                }

                Row {
                    id: botones
                    anchors.right: parent.right
                    spacing: tema.hueco * 0.6
                    Boton {
                        visible: visita.paso < visita.pasos.length - 1
                        discreto: true
                        texto: qsTr("saltar")
                        onPulsado: visita.cerrar()
                    }
                    Boton {
                        visible: visita.paso > 0
                        texto: qsTr("atrás")
                        onPulsado: visita.ir(visita.paso - 1)
                    }
                    Boton {
                        activo: true
                        texto: visita.paso < visita.pasos.length - 1 ? qsTr("siguiente") : qsTr("empezar")
                        onPulsado: visita.ir(visita.paso + 1)
                    }
                }
            }
        }
    }

    // Con el teclado también: flechas para ir y volver, Esc para salir.
    focus: abierta
    Keys.onPressed: function (e) {
        if (!abierta) return
        if (e.key === Qt.Key_Right || e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space)
            ir(paso + 1)
        else if (e.key === Qt.Key_Left) ir(paso - 1)
        else if (e.key === Qt.Key_Escape) cerrar()
        else return
        e.accepted = true
    }
    onAbiertaChanged: if (abierta) forceActiveFocus()
}
