// Un elemento en su propia ventana, siempre encima de las demás: la referencia
// al lado de lo que se está dibujando, animando o modelando.
//
//   arrastrar         mover la ventana
//   bordes            cambiar el tamaño
//   rueda             agrandar o achicar
//   Ctrl+rueda        más o menos transparente
//   doble clic        volver al tamaño de entrada
//   Esc               cerrar
//   Mayús+Esc         cerrar todas las que se abrieron a la vez
//
// Y según lo que sea:
//
//   vídeo y sonido    Espacio para y sigue, M calla, , y . un fotograma,
//                     ← → cinco segundos, [ y ] más lento o más rápido
//   PDF               ← → o Mayús+rueda, pasar de página
//   3D                botón derecho gira, central mueve, Mayús+rueda acerca
//
// Corre en un proceso aparte (ver flotante.h), sin abrir la biblioteca: lleva
// lo mínimo y sigue ahí aunque Grimorio se cierre. `dato` es lo que se sabe
// del elemento; la imagen —el original, o su portada— la pone `image://flotante`.
import QtQuick
import "vista.js" as Vista
import Grimorio
import "textos.js" as Textos

Window {
    id: flotante
    visible: true
    color: tema.fondo
    title: dato.nombre
    flags: Qt.Window | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint

    readonly property int familia: dato.familia
    readonly property bool esVideo: familia === Textos.VIDEO
    readonly property bool esSonido: familia === Textos.AUDIO
    readonly property bool esPdf: familia === Textos.DOCUMENTO
    readonly property bool esModelo: familia === Textos.MODELO
    readonly property bool esLetra: familia === Textos.TIPOGRAFIA
    readonly property var rep: reproductor.status === Loader.Ready ? reproductor.item : null

    /// Lo que mide lo que se enseña; de ahí sale la forma de la ventana.
    readonly property real imagenAncho: esSonido ? 640 : esModelo ? 900 : esLetra ? 900 : dato.ancho
    readonly property real imagenAlto: esSonido ? 170 : esModelo ? 900 : esLetra ? 420 : dato.alto
    readonly property int giro: esSonido || esPdf || esModelo || esLetra ? 0 : dato.giro
    readonly property bool tumbada: giro % 180 !== 0
    /// Lo que se dice cuando no hay nada que enseñar, o todavía no.
    readonly property string mensaje: {
        if (rep && rep.preparando) return qsTr("preparando una copia que se pueda reproducir…")
        if (rep && rep.roto) return qsTr("no se pudo reproducir: %1").arg(rep.errorCopia || rep.textoError)
        if (esModelo && visor3d.error.length > 0) return visor3d.error
        if (esPdf && pdf.error.length > 0) return pdf.error
        if (!dato.hayImagen && !esVideo && !esSonido && !esPdf && !esModelo && !esLetra)
            return qsTr("no hay imagen que enseñar de «%1»").arg(dato.nombre)
        if (reproductor.status === Loader.Error) return qsTr("falta QtMultimedia para reproducir")
        return ""
    }
    readonly property real proporcion: {
        const w = imagenAncho, h = imagenAlto
        return tumbada ? h / w : w / h
    }
    /// El tamaño de entrada: un tercio largo de la pantalla, sin agrandar.
    readonly property real ladoEntrada: {
        const tope = Math.min(Screen.desktopAvailableWidth, Screen.desktopAvailableHeight) * 0.42
        return Math.max(160, Math.min(tope, Math.max(imagenAncho, imagenAlto) / Screen.devicePixelRatio))
    }
    minimumWidth: 80
    minimumHeight: 60

    /// Pone el lado mayor a `lado`, quieto lo que hay bajo (px, py) de 0 a 1.
    function ponerLado(lado, px, py) {
        const tope = Math.max(Screen.width, Screen.height)
        lado = Math.max(120, Math.min(tope, lado))
        const w = Math.round(proporcion >= 1 ? lado : lado * proporcion)
        const h = Math.round(proporcion >= 1 ? lado / proporcion : lado)
        const nx = Math.round(x + (width - w) * px), ny = Math.round(y + (height - h) * py)
        width = w
        height = h
        x = nx
        y = ny
    }
    /// Varias a la vez: cada una, en su casilla de una rejilla que llena la
    /// pantalla, para que no nazcan una encima de otra.
    function ponerEnRejilla() {
        const columnas = Math.ceil(Math.sqrt(dato.cuantas * Screen.width / Screen.height * 0.75))
        const filas = Math.ceil(dato.cuantas / columnas), aire = 12
        const w = Screen.desktopAvailableWidth / columnas, h = Screen.desktopAvailableHeight / filas
        ponerLado(Math.min(ladoEntrada, proporcion >= 1 ? Math.min(w - aire, (h - aire) * proporcion)
                                                       : Math.min(h - aire, (w - aire) / proporcion)), 0, 0)
        x = Screen.virtualX + Math.round(w * (dato.sitio % columnas) + (w - width) / 2)
        y = Screen.virtualY + Math.round(h * Math.floor(dato.sitio / columnas) + (h - height) / 2)
    }
    Component.onCompleted: {
        if (dato.cuantas > 1) { ponerEnRejilla(); return }
        ponerLado(ladoEntrada, 0, 0)
        x = Screen.virtualX + Math.round((Screen.width - width) / 2)
        y = Screen.virtualY + Math.round((Screen.height - height) / 2)
        requestActivate()
    }

    // ------------------------------------------------------- lo que se ve
    // La imagen o, de un vídeo, un PDF o un modelo, su portada mientras llega
    // lo de verdad.
    Image {
        id: quieta
        visible: !dato.animada && !flotante.esSonido && !flotante.esLetra
                 && !(flotante.esPdf && pdf.status === Image.Ready)
                 && !(flotante.esModelo && visor3d.triangulos > 0)
        anchors.centerIn: parent
        width: flotante.tumbada ? parent.height : parent.width
        height: flotante.tumbada ? parent.width : parent.height
        rotation: flotante.giro
        transform: Scale { origin.x: quieta.width / 2; xScale: Vista.escala(flotante.giro) }
        source: dato.hayImagen ? dato.imagen : ""
        fillMode: Image.PreserveAspectFit
        mipmap: true
        smooth: true
    }
    Loader {
        id: animada
        active: dato.animada
        anchors.centerIn: parent
        width: flotante.tumbada ? parent.height : parent.width
        height: flotante.tumbada ? parent.width : parent.height
        rotation: flotante.giro
        transform: Scale { origin.x: animada.width / 2; xScale: Vista.escala(flotante.giro) }
        sourceComponent: AnimatedImage {
            source: dato.url
            fillMode: Image.PreserveAspectFit
            paused: flotante.parado
            smooth: true
        }
    }

    /// Parado a mano. El reproductor, sin sus mandos, es el de la galería, que
    /// vuelve a ponerse en marcha solo: aquí manda esto.
    /// De varios sonidos, solo arranca el primero.
    property bool parado: esSonido && dato.sitio > 0
    property bool colocado: false
    function alternar() {
        parado = !parado
        if (rep && rep.enMarcha === parado) rep.alternar()
    }
    function paso(n) {
        if (!rep) return
        parado = true
        rep.paso(n)
    }
    Loader {
        id: reproductor
        active: flotante.esVideo || flotante.esSonido
        anchors.fill: parent
        source: "qrc:/qml/Reproductor.qml"
        onLoaded: {
            item.conMandos = false
            item.bucle = true
            item.silencio = !flotante.esSonido
            item.volumen = ajustes.volumen
            item.giro = flotante.giro
            item.soloSonido = flotante.esSonido
            item.idElemento = dato.id
            item.fuente = dato.url
        }
    }
    Connections {
        target: flotante.rep
        function onEnMarchaChanged() {
            if (flotante.parado && flotante.rep.enMarcha) flotante.rep.alternar()
        }
        // Empieza por donde se estaba viendo en Grimorio. Con el primer avance
        // y no en cuanto se puede saltar: un salto pedido antes de que haya
        // nada en marcha se pierde.
        function onPosicionChanged() {
            if (flotante.colocado || flotante.rep.posicion <= 0 || !flotante.rep.sePuedeSaltar) return
            flotante.colocado = true
            // En la vuelta siguiente: saltar cambia la posición que se está avisando.
            if (dato.desde > 0) Qt.callLater(flotante.rep.irA, dato.desde)
        }
    }

    Onda {
        id: onda
        visible: flotante.esSonido
        anchors.fill: parent
        anchors.bottomMargin: 8
        colorFondo: tema.fondo
        colorOnda: tema.seleccion
        colorMedio: tema.seleccion
        colorAlto: tema.texto
        property string clave: ""
        Component.onCompleted: if (flotante.esSonido) clave = derivados.pedir("onda", dato.id, dato.url)
    }
    Rectangle {
        visible: flotante.esSonido && flotante.rep !== null && flotante.rep.duracion > 0
        width: 2
        height: onda.height
        x: visible ? parent.width * flotante.rep.posicion / flotante.rep.duracion : 0
        color: tema.texto
    }
    Text {
        visible: flotante.esSonido
        x: 12
        y: 8
        width: parent.width - 60
        elide: Text.ElideRight
        text: dato.nombre
        color: tema.texto
        font.pixelSize: 13
    }

    Image {
        id: pdf
        visible: flotante.esPdf
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        mipmap: true
        // Al cambiar de página se ve la de antes hasta que llega la nueva.
        property var hojas: []
        property int pagina: 1
        property string error: ""
        property string claveHojas: ""
        property string clavePagina: ""
        readonly property int anchoPedido: Math.max(768, Math.ceil(width * Screen.devicePixelRatio / 512) * 512)
        function pedir() {
            if (flotante.esPdf && hojas.length > 0)
                clavePagina = derivados.pedir("pdf_pagina", dato.id, dato.url, { pagina: pagina, ancho: anchoPedido })
        }
        function pasar(d) {
            const n = Math.max(1, Math.min(hojas.length, pagina + d))
            if (n === pagina) return
            pagina = n
            pedir()
        }
        // Con calma: al agrandar con la rueda pasa por muchos tamaños.
        onAnchoPedidoChanged: calma.restart()
        Timer { id: calma; interval: 250; onTriggered: pdf.pedir() }
        Component.onCompleted: if (flotante.esPdf) claveHojas = derivados.pedir("pdf_medidas", dato.id, dato.url)
    }

    Visor3D {
        id: visor3d
        visible: flotante.esModelo
        anchors.fill: parent
        colorFondo: tema.fondo
        colorPieza: tema.pieza3d
        colorAlambre: tema.seleccion
        property string clave: ""
        property string error: ""
        Component.onCompleted: {
            if (!flotante.esModelo) return
            const o = ajustes.orientacion3d(dato.id)
            vueltasX = o % 4
            vueltasZ = Math.floor(o / 4) % 4
            clave = derivados.pedir("malla", dato.id, dato.url, { ext: dato.ext })
        }
    }

    Connections {
        target: derivados
        function onListo(clave, r) {
            if (clave === onda.clave) {
                if (r.ok) onda.archivo = r.ruta
            } else if (clave === pdf.claveHojas) {
                if (r.ok) { pdf.hojas = r.paginas; pdf.pedir() }
                else pdf.error = r.error
            } else if (clave === pdf.clavePagina) {
                if (r.ok) pdf.source = derivados.url(r.ruta)
                else pdf.error = r.error
            } else if (clave === visor3d.clave) {
                if (r.ok) visor3d.archivo = r.ruta
                else visor3d.error = r.error
            }
        }
    }

    // Una letra: cómo se llama, escrita con ella, y el abecedario.
    FontLoader { id: letra; source: flotante.esLetra ? dato.url : "" }
    Column {
        visible: flotante.esLetra
        anchors.centerIn: parent
        width: parent.width * 0.9
        spacing: parent.height * 0.03
        Text {
            width: parent.width
            text: letra.status === FontLoader.Ready ? letra.name : dato.nombre
            font.family: letra.name
            font.pixelSize: flotante.height * 0.22
            fontSizeMode: Text.HorizontalFit
            horizontalAlignment: Text.AlignHCenter
            color: tema.texto
        }
        Text {
            width: parent.width
            text: "ABCDEFGHIJKLMNÑOPQRSTUVWXYZ\nabcdefghijklmnñopqrstuvwxyz\n0123456789 áéíóú ¿? ¡! & @"
            font.family: letra.name
            font.pixelSize: flotante.height * 0.11
            fontSizeMode: Text.HorizontalFit
            horizontalAlignment: Text.AlignHCenter
            color: tema.texto
        }
    }

    Rectangle {
        visible: flotante.mensaje.length > 0
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 420)
        height: aviso.implicitHeight + 20
        radius: tema.radio
        color: tema.panel
        Text {
            id: aviso
            anchors.centerIn: parent
            width: parent.width - 20
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            text: flotante.mensaje
            color: tema.texto
            font.pixelSize: 13
        }
    }

    // ------------------------------------------------------------ el ratón
    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: flotante.esModelo ? Qt.LeftButton | Qt.RightButton | Qt.MiddleButton : Qt.LeftButton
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
            const b = bordes(mouseX, mouseY)
            if (b === (Qt.LeftEdge | Qt.TopEdge) || b === (Qt.RightEdge | Qt.BottomEdge)) return Qt.SizeFDiagCursor
            if (b === (Qt.RightEdge | Qt.TopEdge) || b === (Qt.LeftEdge | Qt.BottomEdge)) return Qt.SizeBDiagCursor
            if (b & (Qt.LeftEdge | Qt.RightEdge)) return Qt.SizeHorCursor
            if (b) return Qt.SizeVerCursor
            return Qt.SizeAllCursor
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
        // Mover empieza al arrastrar y no al pulsar: el sistema se queda con
        // el ratón, y el doble clic no llegaría nunca.
        onPositionChanged: function (m) {
            if (pressedButtons & (Qt.RightButton | Qt.MiddleButton)) {
                const dx = m.x - agarre.x, dy = m.y - agarre.y
                agarre = Qt.point(m.x, m.y)
                if (pressedButtons & Qt.RightButton) {
                    visor3d.giro += dx * 0.4
                    visor3d.inclinacion = Math.max(-90, Math.min(90, visor3d.inclinacion + dy * 0.4))
                } else {
                    const k = 2.3 / Math.max(1, Math.min(width, height)) / visor3d.acercar
                    visor3d.panX += dx * k
                    visor3d.panY -= dy * k
                }
                return
            }
            if (!pressed || agarrados || arrastrando) return
            if (Math.abs(m.x - agarre.x) + Math.abs(m.y - agarre.y) < 6) return
            arrastrando = true
            flotante.startSystemMove()
        }
        onDoubleClicked: function (m) {
            if (m.button === Qt.LeftButton) flotante.ponerLado(flotante.ladoEntrada, 0.5, 0.5)
        }
        onWheel: function (r) {
            // Con Mayús, algunos sistemas mandan la rueda por el otro eje.
            const paso = (r.angleDelta.y || r.angleDelta.x) / 120
            if (r.modifiers & Qt.ShiftModifier && flotante.esModelo) {
                visor3d.acercar = Math.max(0.2, Math.min(40, visor3d.acercar * Math.pow(1.15, paso)))
                return
            }
            if (r.modifiers & Qt.ShiftModifier && flotante.esPdf) {
                pdf.pasar(paso > 0 ? -1 : 1)
                return
            }
            if (r.modifiers & Qt.ControlModifier)
                flotante.opacity = Math.max(0.2, Math.min(1, flotante.opacity + paso * 0.1))
            else
                flotante.ponerLado(Math.max(flotante.width, flotante.height) * Math.pow(1.1, paso),
                                   r.x / width, r.y / height)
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
        Repeater {
            model: [45, -45]
            delegate: Rectangle {
                required property int modelData
                anchors.centerIn: parent
                width: 13
                height: 1.6
                rotation: modelData
                color: tema.texto
                antialiasing: true
            }
        }
        MouseArea {
            id: sobreCerrar
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: flotante.close()
        }
    }

    // Vídeo y sonido: por dónde va, y clic para ir a otro momento. Con el ratón
    // fuera no estorba.
    Item {
        id: barra
        visible: flotante.rep !== null && flotante.rep.duracion > 0
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 12 }
        height: 22
        opacity: raton.containsMouse || sobreBarra.containsMouse || sobreBoton.containsMouse || sobreSonido.containsMouse ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 * tema.ritmo } }
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: tema.fondo
            opacity: 0.75
        }
        Item {
            id: boton
            width: 26
            height: parent.height
            IconoReproducir { anchors.centerIn: parent; width: 13; height: 13; enMarcha: !flotante.parado; color: tema.texto }
            MouseArea {
                id: sobreBoton
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: flotante.alternar()
            }
        }
        Rectangle {
            id: via
            anchors { left: boton.right; right: sonido.left; verticalCenter: parent.verticalCenter }
            height: 3
            radius: 1.5
            color: tema.textoTenue
            Rectangle {
                width: barra.visible ? parent.width * Math.min(1, flotante.rep.posicion / flotante.rep.duracion) : 0
                height: parent.height
                radius: 1.5
                color: tema.seleccion
            }
        }
        MouseArea {
            id: sobreBarra
            anchors { left: via.left; right: via.right; top: parent.top; bottom: parent.bottom }
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            function ir(x) { flotante.rep.irA(Math.max(0, Math.min(1, x / width)) * flotante.rep.duracion) }
            onPressed: function (m) { ir(m.x) }
            onPositionChanged: function (m) { if (pressed) ir(m.x) }
        }
        Item {
            id: sonido
            anchors.right: parent.right
            width: 30
            height: parent.height
            IconoSonido {
                anchors.centerIn: parent
                width: 14
                height: 14
                silencio: flotante.rep !== null && flotante.rep.silencio
                volumen: flotante.rep ? flotante.rep.volumen : 1
                color: tema.texto
            }
            MouseArea {
                id: sobreSonido
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: flotante.callar()
            }
        }
    }
    function callar() { if (rep) rep.silencio = !rep.silencio }

    Shortcut { sequence: "Esc"; onActivated: flotante.close() }
    Shortcut { sequence: "Shift+Esc"; onActivated: Qt.quit() }
    Shortcut { sequence: "Space"; onActivated: flotante.alternar() }
    Shortcut { sequence: "M"; onActivated: flotante.callar() }
    Shortcut { sequence: ","; onActivated: flotante.paso(-1) }
    Shortcut { sequence: "."; onActivated: flotante.paso(1) }
    Shortcut { sequence: "["; onActivated: if (flotante.rep) flotante.rep.cambiarVelocidad(-1) }
    Shortcut { sequence: "]"; onActivated: if (flotante.rep) flotante.rep.cambiarVelocidad(1) }
    Shortcut { sequences: ["Left", "PgUp"]; onActivated: flotante.rep ? flotante.rep.saltar(-5) : pdf.pasar(-1) }
    Shortcut { sequences: ["Right", "PgDown"]; onActivated: flotante.rep ? flotante.rep.saltar(5) : pdf.pasar(1) }
}
