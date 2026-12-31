// El panel de buscar: lo que hay en la biblioteca, lo que se parece a algo, lo
// que hay fuera y las ideas de la IA. Vale en la galería y encima de un lienzo.
//
// En un lienzo, lo que se encuentra se arrastra a la mesa o se pone con un
// clic. En la galería, el clic lleva a ello, o lo trae si es de fuera. Es el
// mismo panel en los dos sitios porque la pregunta es la misma; lo que cambia
// es qué se hace con la respuesta.
import QtQuick
import "vista.js" as Vista

Item {
    id: panel
    visible: abierto || opacity > 0
    enabled: abierto
    opacity: abierto ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo } }

    property bool abierto: false
    /// "biblioteca", "parecidas", "fuera" o "ideas".
    property string modo: "biblioteca"
    /// De qué se parte: elementos como los de `Nucleo::lienzo`.
    property var base: []
    /// El lienzo abierto, o null en la galería.
    property var lienzo: null
    readonly property bool enLienzo: lienzo !== null && lienzo.abierto

    property var hallados: []
    property var direcciones: []
    property string motivo: ""
    property bool esperando: false
    /// Lo que se está trayendo de fuera: qué hacer cuando llegue.
    property var encargos: ({})
    property int numero: 0
    /// Las que faltan por proponer en el lienzo, de una dirección.
    property int porProponer: 0
    /// Las palabras que se buscan solo entre sonidos: las que dio una idea.
    property string deSonido: ""
    readonly property bool faltaClave: fuera.fuentes.some(function (x) { return x.id === "freesound" && x.puesta && x.falta.length > 0 })

    readonly property real f: tema.fuente

    function abrir(que, elementos) {
        if (elementos !== undefined) base = elementos
        abierto = true
        if (modo === que) entrar()
        else modo = que
    }
    function cerrar() {
        abierto = false
        porProponer = 0
        fuera.olvidar()
        ventana.devolverTeclas()
    }
    onModoChanged: entrar()
    function entrar() {
        if (!abierto) return
        porProponer = 0
        fuera.olvidar()
        motivo = ""
        esperando = false
        if (modo !== "ideas") hallados = []
        lista.contentY = 0
        if (modo === "biblioteca") { nucleo.buscarPanel(campo.text); campo.forceActiveFocus() }
        else if (modo === "parecidas") buscarParecidas()
        else if (modo === "fuera") {
            if (campoFuera.text.length === 0) campoFuera.text = palabras()
            campoFuera.forceActiveFocus()
            if (campoFuera.text.length > 0) fuera.buscar(campoFuera.text, campoFuera.text === deSonido)
        } else pedirIdeas()
    }
    function buscarParecidas() {
        if (complementos.activos.parecidas !== true || base.length === 0) return
        // Lo que ya se sabe, en el acto; y a la vez se miran las más cercanas,
        // que van entrando según se comparan.
        const ids = base.map(function (e) { return e.id })
        esperando = true
        nucleo.parecidas(ids)
        parecidas.buscar(ids)
    }
    /// Se está mirando para esta búsqueda (o recorriendo la biblioteca).
    readonly property bool mirando: modo === "parecidas" && parecidas.faltan > 0
    /// Los que ya estaban puestos: los que llegan después entran con su gesto.
    property var puestos: ({})
    function repetirParecidas() {
        if (abierto && modo === "parecidas" && base.length > 0) nucleo.parecidas(base.map(function (e) { return e.id }))
    }
    function pedirIdeas() {
        if (complementos.activos.ideas === true && ia.pega.length > 0) ia.mirar()
        if (direcciones.length > 0 && direcciones.de === firma()) return
        direcciones = []
        const v = base.filter(function (e) { return e.previa.length > 0 }).map(function (e) { return e.previa })
        if (v.length === 0 || ia.pega.length > 0 || complementos.activos.ideas !== true) return
        esperando = true
        ia.idear(v)
    }
    function firma() { return base.map(function (e) { return e.id }).join() }

    /// Con qué palabras empezar a buscar fuera: las etiquetas de lo que se
    /// mira y, si no tiene, su nombre sin lo que suelen llevar los archivos.
    function palabras() {
        if (base.length === 0) return ""
        const x = nucleo.ficha
        if (x.id === base[0].id && x.etiquetas && x.etiquetas.length > 0) return x.etiquetas.slice(0, 2).join(" ")
        return base[0].nombre.replace(/[_\-.()\[\]]+/g, " ").replace(/\b(img|dsc|image|screenshot|captura|copia|copy|final)\b/gi, " ")
                             .replace(/\d{3,}/g, " ").replace(/\s+/g, " ").trim().slice(0, 40)
    }

    Connections {
        target: nucleo
        function onPanel(que, elementos) {
            if (!panel.abierto || que !== panel.modo) return
            panel.esperando = false
            if (que === "parecidas") {
                // Mientras se mira llega una lista cada poco. Si es la misma, o
                // hay alguien apuntando a una, no se le mueve de debajo.
                const firma = elementos.map(function (e) { return e.id }).join()
                if (firma === panel.hallados.map(function (e) { return e.id }).join()) return
                if (panel.mirando && sobreLista.hovered && panel.hallados.length > 0) return
                const p = {}
                panel.hallados.forEach(function (e) { p[e.id] = true })
                panel.puestos = p
            }
            panel.hallados = panel.enLienzo ? elementos.filter(function (e) { return !e.lienzo }) : elementos
        }
    }
    Connections {
        target: parecidas
        // Se abrió antes de acabar de mirar la biblioteca: ahora hay más.
        function onAlDia() { panel.repetirParecidas() }
        function onAvance() { panel.repetirParecidas() }
    }
    Connections {
        target: fuera
        function onResultado(r) {
            if (!panel.abierto) return
            if (panel.porProponer > 0) {
                if (r.sonido) return
                panel.porProponer -= 1
                panel.lienzo.proponer(r)
                if (panel.porProponer === 0) fuera.olvidar()
                return
            }
            if (panel.modo === "fuera") panel.hallados = panel.hallados.concat([r])
        }
        function onFallo(fuente, mensaje) { if (panel.modo === "fuera") panel.motivo = fuente + " " + mensaje }
        function onTraida(pedido, id) {
            const e = panel.encargos[pedido]
            if (e === undefined) return
            const c = Object.assign({}, panel.encargos)
            delete c[pedido]
            panel.encargos = c
            if (e.x !== undefined && panel.enLienzo) panel.lienzo.ponerEn(id, e.x, e.y, e.w)
            else estado.avisar(qsTr("guardada en tu biblioteca"))
        }
    }
    Connections {
        target: ia
        function onMirado(bien) { if (bien && panel.abierto && panel.modo === "ideas" && !panel.esperando) panel.pedirIdeas() }
        function onIdeas(l, error) {
            panel.esperando = false
            panel.motivo = error
            l.de = panel.firma()
            panel.direcciones = l
        }
    }

    /// Trae algo de fuera. Con sitio, acaba en el lienzo.
    function traerDeFuera(r, x, y, w) {
        numero += 1
        const c = Object.assign({}, encargos)
        c["p" + numero] = { x: x, y: y, w: w }
        encargos = c
        fuera.traer(r, enLienzo ? "" : ventana.carpetaActual, "p" + numero)
        estado.avisar(qsTr("trayendo «%1»…").arg(r.titulo))
    }
    function usar(d) {
        const deFuera = d.pagina !== undefined
        if (enLienzo) {
            const p = lienzo.huecoLibre(d.proporcion)
            soltar(d, p.x, p.y)
        } else if (deFuera) traerDeFuera(d)
        else ventana.mostrarElemento(d.id)
    }
    function soltar(d, x, y) {
        // Las teclas, a la mesa: lo siguiente suele ser moverla o Ctrl+Z.
        lienzo.forceActiveFocus()
        if (d.pagina !== undefined) {
            if (d.sonido) { traerDeFuera(d); return }
            traerDeFuera(d, x, y, 260)
        } else lienzo.ponerEn(d.id, x, y, 260)
    }
    function probar(direccion) {
        if (direccion.busquedas.length === 0) return
        const empezar = function () {
            panel.porProponer = 4
            fuera.buscar(direccion.busquedas[0])
        }
        if (enLienzo) empezar()
        else ventana.lienzoNuevo(base.map(function (e) { return e.id }), empezar)
    }

    // ------------------------------------------------------------ el marco
    Cristal {
        anchors.fill: parent
        radio: Math.max(tema.radio, tema.radioPanel)
        relleno: tema.panel
        marco: true
        altura: 1.6
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: function (r) { r.accepted = true } }

    Row {
        id: modos
        x: Math.round(panel.f * 1.1)
        y: Math.round(panel.f * 0.9)
        spacing: Math.round(panel.f * 0.2)
        Repeater {
            model: [{ m: "biblioteca", t: qsTr("biblioteca") }, { m: "parecidas", t: qsTr("parecidas") },
                    { m: "fuera", t: qsTr("fuera") }, { m: "ideas", t: qsTr("ideas") }]
            delegate: Item {
                id: pestana
                required property var modelData
                readonly property bool puesta: panel.modo === modelData.m
                visible: modelData.m !== "fuera" || complementos.activos.fuera === true
                width: rotulo.implicitWidth + Math.round(panel.f * 0.9)
                height: Math.round(panel.f * 2)
                Text {
                    id: rotulo
                    anchors.centerIn: parent
                    text: pestana.modelData.t
                    color: pestana.puesta ? tema.texto : sobre.containsMouse ? tema.texto : tema.textoTenue
                    font.pixelSize: panel.f
                    font.weight: pestana.puesta ? Font.DemiBold : Font.Normal
                }
                Rectangle {
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                    width: rotulo.width
                    height: 2
                    color: tema.seleccion
                    visible: pestana.puesta
                }
                MouseArea {
                    id: sobre
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.modo = pestana.modelData.m
                }
            }
        }
    }
    BotonIcono {
        anchors { right: parent.right; rightMargin: Math.round(panel.f * 0.6); verticalCenter: modos.verticalCenter }
        icono: "cerrar"
        onPulsado: panel.cerrar()
    }

    component Caja: Rectangle {
        property alias text: dentro.text
        property string pista: ""
        property alias campo: dentro
        signal intro()
        signal escrito()
        function forceActiveFocus() { dentro.forceActiveFocus() }
        height: Math.round(panel.f * 2.4)
        radius: tema.radio
        color: tema.fondo
        border.color: dentro.activeFocus ? tema.seleccion : tema.borde
        border.width: 1
        TextInput {
            id: dentro
            anchors.fill: parent
            anchors.leftMargin: Math.round(panel.f * 0.8)
            anchors.rightMargin: Math.round(panel.f * 0.8)
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: tema.texto
            selectionColor: tema.seleccion
            selectedTextColor: tema.fondo
            font.pixelSize: panel.f
            onAccepted: parent.intro()
            onTextEdited: parent.escrito()
            Keys.onEscapePressed: panel.cerrar()
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                elide: Text.ElideRight
                visible: dentro.text.length === 0
                text: dentro.parent.pista
                color: tema.textoTenue
                font.pixelSize: panel.f
            }
        }
    }

    Column {
        id: arriba
        anchors { left: parent.left; right: parent.right; top: modos.bottom }
        anchors.leftMargin: Math.round(panel.f * 1.4)
        anchors.rightMargin: Math.round(panel.f * 1.4)
        anchors.topMargin: Math.round(panel.f * 0.9)
        spacing: Math.round(panel.f * 0.8)

        Caja {
            id: campo
            visible: panel.modo === "biblioteca"
            width: parent.width
            pista: qsTr("nombre, #etiqueta, tipo:vídeo…")
            onEscrito: rebote.restart()
            onIntro: { rebote.stop(); nucleo.buscarPanel(text) }
            Timer { id: rebote; interval: 160; onTriggered: nucleo.buscarPanel(campo.text) }
        }
        Caja {
            id: campoFuera
            visible: panel.modo === "fuera"
            width: parent.width
            pista: qsTr("qué buscar; en inglés sale más")
            onIntro: { panel.hallados = []; panel.motivo = ""; fuera.buscar(text, text === panel.deSonido) }
        }
        Flow {
            visible: panel.modo === "fuera"
            width: parent.width
            spacing: Math.round(panel.f * 0.4)
            Repeater {
                model: fuera.fuentes
                delegate: Boton {
                    required property var modelData
                    centrado: false
                    altura: Math.round(panel.f * 1.9)
                    texto: modelData.nombre
                    activo: modelData.puesta
                    pista: modelData.falta
                    onPulsado: {
                        fuera.ponerFuente(modelData.id, !modelData.puesta)
                        if (campoFuera.text.length > 0) campoFuera.intro()
                    }
                }
            }
            Boton {
                centrado: false
                altura: Math.round(panel.f * 1.9)
                icono: "externo"
                texto: "Pinterest"
                pista: qsTr("se abre en el navegador; con la extensión, lo que guardes entra aquí")
                onPulsado: fuera.enPinterest(campoFuera.text)
            }
        }
        // Freesound pide una clave: se dice y se pone aquí mismo.
        Column {
            visible: panel.modo === "fuera" && panel.faltaClave
            width: parent.width
            spacing: Math.round(panel.f * 0.5)
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                textFormat: Text.StyledText
                text: qsTr("Freesound pide una clave tuya, gratuita y para uso no comercial. <a href=\"https://freesound.org/apiv2/apply\">Pedirla</a> y pegarla aquí:")
                color: tema.textoTenue
                linkColor: tema.seleccion
                font.pixelSize: Math.round(panel.f * 0.9)
                onLinkActivated: function (u) { Qt.openUrlExternally(u) }
            }
            Caja {
                width: parent.width
                pista: qsTr("clave de Freesound")
                onIntro: { fuera.claveFreesound = text; if (campoFuera.text.length > 0) campoFuera.intro() }
            }
        }
        // De qué se buscan parecidas o ideas, y que se está en ello.
        Item {
            id: mirada
            readonly property var de: panel.base.length > 0 && (panel.modo === "parecidas" && complementos.activos.parecidas === true
                                                               || panel.modo === "ideas" && panel.esperando) ? panel.base[0] : null
            visible: de !== null && de.previa.length > 0 && !(de.adulto && ajustes.modoSeguro)
            width: parent.width
            height: visible ? Math.round(Math.min(width * 0.62, panel.height * 0.24)) : 0
            Image {
                id: laBase
                anchors.fill: parent
                source: mirada.visible ? nucleo.urlDeRuta(mirada.de.previa) : ""
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                horizontalAlignment: Image.AlignLeft
                mipmap: true
            }
            Escaner {
                width: laBase.paintedWidth
                height: laBase.paintedHeight
                y: Math.round((parent.height - height) / 2)
                fuente: laBase
                enMarcha: (panel.mirando || panel.modo === "ideas") && laBase.status === Image.Ready
            }
        }
        // Por qué no hay nada, o qué falta para que lo haya.
        Text {
            id: explica
            width: parent.width
            visible: text.length > 0
            wrapMode: Text.Wrap
            lineHeight: 1.15
            color: tema.textoTenue
            font.pixelSize: Math.round(panel.f * 0.95)
            text: {
                if (panel.modo === "parecidas") {
                    if (complementos.activos.parecidas !== true) return qsTr("Compara tus imágenes por lo que se ve en ellas, en tu ordenador. Se enciende en Ajustes → complementos.")
                    if (panel.base.length === 0) return qsTr("Elige una imagen para buscar las que se le parecen.")
                    if (parecidas.faltan > 0) return qsTr("Comparando %1 de %2…").arg(parecidas.total - parecidas.faltan).arg(parecidas.total)
                    if (panel.esperando) return ""
                    const quedan = parecidas.enTotal - parecidas.miradas
                    if (panel.hallados.length === 0) return quedan > 0 ? qsTr("Entre las %1 que he mirado no hay ninguna que se le parezca.").arg(parecidas.miradas) : qsTr("No hay ninguna que se le parezca.")
                    if (quedan > 0) return qsTr("Miradas %1 de %2, las más cercanas primero.").arg(parecidas.miradas).arg(parecidas.enTotal)
                } else if (panel.modo === "biblioteca") {
                    if (panel.hallados.length === 0 && campo.text.length > 0) return qsTr("Nada con eso.")
                } else if (panel.modo === "fuera") {
                    if (panel.motivo.length > 0) return panel.motivo
                    if (fuera.buscando > 0) return panel.hallados.length === 0 ? qsTr("Buscando…") : ""
                    if (panel.hallados.length === 0 && campoFuera.text.length > 0 && !(panel.faltaClave && campoFuera.text === panel.deSonido)) return qsTr("Nada con eso. Prueba con menos palabras o en inglés.")
                } else {
                    if (panel.base.length === 0) return qsTr("Elige unas imágenes y vuelve aquí: propone hacia dónde llevarlas.")
                    if (complementos.activos.ideas !== true) return qsTr("Una IA mira tus referencias y propone hacia dónde llevarlas, con paleta y búsquedas. Se enciende en Ajustes → complementos.")
                    if (ia.pega.length > 0) return qsTr("Para dar ideas hace falta la IA, y %1. Se pone en Ajustes → complementos.").arg(ia.pega)
                    if (panel.esperando) return qsTr("Mirando tus imágenes…")
                    if (panel.motivo.length > 0) return panel.motivo
                }
                return ""
            }
        }
        // Cuánto va de la tanda.
        Rectangle {
            visible: panel.mirando
            width: parent.width
            height: 2
            radius: 1
            color: tema.borde
            Rectangle {
                width: parent.width * (parecidas.total > 0 ? 1 - parecidas.faltan / parecidas.total : 0)
                height: parent.height
                radius: 1
                color: tema.seleccion
                Behavior on width { NumberAnimation { duration: 200 * tema.ritmo } }
            }
        }
        Boton {
            centrado: false
            visible: panel.modo === "parecidas" && panel.base.length > 0 && complementos.activos.parecidas === true
                     && !panel.esperando && (panel.mirando || parecidas.miradas < parecidas.enTotal)
            texto: panel.mirando ? qsTr("parar") : qsTr("mirar más")
            onPulsado: panel.mirando ? parecidas.detener() : parecidas.buscar(panel.base.map(function (e) { return e.id }), true)
        }
        Boton {
            centrado: false
            visible: (panel.modo === "parecidas" && complementos.activos.parecidas !== true) || (panel.modo === "ideas" && (ia.pega.length > 0 || complementos.activos.ideas !== true))
            texto: qsTr("abrir complementos")
            onPulsado: ventana.abrirAjustes("complementos")
        }
        Boton {
            centrado: false
            visible: panel.modo === "ideas" && !panel.esperando && panel.base.length > 0 && ia.pega.length === 0 && complementos.activos.ideas === true
            texto: panel.motivo.length > 0 ? qsTr("probar otra vez") : qsTr("otras ideas")
            onPulsado: { panel.motivo = ""; panel.direcciones = []; panel.pedirIdeas() }
        }
    }

    // ------------------------------------------------------- lo que hay
    Flickable {
        id: lista
        HoverHandler { id: sobreLista }
        anchors { left: arriba.left; right: arriba.right; top: arriba.bottom; bottom: parent.bottom }
        anchors.topMargin: Math.round(panel.f * 0.9)
        anchors.bottomMargin: Math.round(panel.f * 0.8)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: panel.modo === "ideas" ? ideas.height : columnas.height

        Row {
            id: columnas
            visible: panel.modo !== "ideas"
            width: parent.width
            spacing: Math.round(panel.f * 0.7)
            readonly property real ancho: (width - spacing) / 2
            /// Cada uno, a la columna que vaya más corta.
            readonly property var reparto: {
                let v = [[], []], h = [0, 0]
                for (let i = 0; i < panel.hallados.length; i++) {
                    const c = h[0] <= h[1] ? 0 : 1
                    v[c].push(panel.hallados[i])
                    h[c] += Math.min(2.2, panel.hallados[i].proporcion) + 0.35
                }
                return v
            }
            Repeater {
                model: 2
                delegate: Column {
                    id: columna
                    required property int index
                    width: columnas.ancho
                    spacing: Math.round(panel.f * 0.9)
                    Repeater {
                        model: columnas.reparto[columna.index]
                        delegate: Item {
                            id: hallado
                            required property var modelData
                            readonly property bool deFuera: modelData.pagina !== undefined
                            readonly property bool girado: !deFuera && modelData.giro % 180 !== 0
                            width: columna.width
                            height: caja.height + pie.height + Math.round(panel.f * 0.3)
                            // La que acaba de aparecer mientras se compara, se posa.
                            readonly property bool recien: panel.modo === "parecidas" && panel.puestos[modelData.id] !== true
                            Component.onCompleted: if (recien) posarse.start()
                            ParallelAnimation {
                                id: posarse
                                NumberAnimation { target: hallado; property: "opacity"; from: 0; to: 1; duration: 320 * tema.ritmo }
                                NumberAnimation { target: hallado; property: "scale"; from: 0.9; to: 1; duration: 420 * tema.ritmo; easing.type: Easing.OutBack }
                            }
                            Rectangle {
                                id: caja
                                width: parent.width
                                height: Math.round(width * Math.min(2.2, hallado.modelData.proporcion))
                                radius: Math.max(2, tema.radio * 0.5)
                                color: tema.fondo
                                clip: true
                                Image {
                                    id: cara
                                    anchors.centerIn: parent
                                    width: hallado.girado ? parent.height : parent.width
                                    height: hallado.girado ? parent.width : parent.height
                                    rotation: hallado.deFuera ? 0 : hallado.modelData.giro
                                    transform: Scale { origin.x: cara.width / 2; xScale: hallado.deFuera ? 1 : Vista.escala(hallado.modelData.giro) }
                                    source: hallado.deFuera ? nucleo.urlDeRuta(hallado.modelData.miniatura)
                                          : hallado.modelData.previa.length > 0 ? nucleo.urlDeRuta(hallado.modelData.previa) : ""
                                    sourceSize.width: !hallado.deFuera && hallado.modelData.adulto && ajustes.modoSeguro ? 5 : 400
                                    asynchronous: true
                                    fillMode: Image.PreserveAspectCrop
                                    mipmap: true
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    color: "transparent"
                                    border.color: tema.seleccion
                                    border.width: tomar.containsMouse ? 2 : 0
                                }
                            }
                            BotonIcono {
                                z: 2
                                visible: hallado.modelData.sonido === true && oido.item !== null
                                centrado: false
                                anchors { right: caja.right; bottom: caja.bottom; margins: Math.round(panel.f * 0.4) }
                                discreto: false
                                icono: "sonido"
                                activo: oido.item !== null && oido.item.sonando && oido.item.de === hallado.modelData.escucha
                                pista: qsTr("escuchar")
                                onPulsado: oido.item.alternar(hallado.modelData.escucha)
                            }
                            Column {
                                id: pie
                                anchors.top: caja.bottom
                                anchors.topMargin: Math.round(panel.f * 0.3)
                                width: parent.width
                                Repeater {
                                    model: hallado.deFuera ? [hallado.modelData.titulo, hallado.modelData.autor, hallado.modelData.licencia].filter(function (x) { return x.length > 0 })
                                                           : [hallado.modelData.nombre]
                                    delegate: Text {
                                        required property string modelData
                                        required property int index
                                        width: pie.width
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                        text: modelData
                                        color: index === 0 && hallado.deFuera ? tema.texto : tema.textoTenue
                                        font.pixelSize: Math.round(panel.f * 0.85)
                                    }
                                }
                            }
                            MouseArea {
                                id: tomar
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                preventStealing: panel.enLienzo
                                property bool llevando: false
                                property real x0: 0
                                property real y0: 0
                                onPressed: function (e) { x0 = e.x; y0 = e.y; llevando = false }
                                onPositionChanged: function (e) {
                                    if (!pressed || !panel.enLienzo) return
                                    if (!llevando && Math.abs(e.x - x0) + Math.abs(e.y - y0) < 8) return
                                    llevando = true
                                    const p = mapToItem(panel.parent, e.x, e.y)
                                    bulto.dato = hallado.modelData
                                    bulto.x = p.x - bulto.width / 2
                                    bulto.y = p.y - bulto.height / 2
                                }
                                onReleased: function (e) {
                                    if (!llevando) return
                                    const d = bulto.dato
                                    bulto.dato = null
                                    const p = mapToItem(null, e.x, e.y)
                                    // Soltarlo encima del panel es arrepentirse.
                                    if (panel.contains(mapToItem(panel, e.x, e.y))) return
                                    const m = panel.lienzo.enMesaDesde(p.x, p.y)
                                    panel.soltar(d, m.x - 130, m.y - 130 * d.proporcion)
                                }
                                onCanceled: { llevando = false; bulto.dato = null }
                                onClicked: if (!llevando) panel.usar(hallado.modelData)
                                onContainsMouseChanged: containsMouse && hallado.deFuera && !hallado.modelData.sonido
                                    ? ventana.pistas.mostrar(hallado, hallado.modelData.fuente) : ventana.pistas.ocultar(hallado)
                                Component.onDestruction: ventana.pistas.ocultar(hallado)
                            }
                        }
                    }
                }
            }
        }

        Column {
            id: ideas
            visible: panel.modo === "ideas"
            width: parent.width
            spacing: Math.round(panel.f * 2)
            Repeater {
                model: panel.modo === "ideas" ? panel.direcciones : []
                delegate: Column {
                    id: idea
                    required property var modelData
                    width: ideas.width
                    spacing: Math.round(panel.f * 0.6)
                    Row {
                        width: parent.width
                        height: Math.round(panel.f * 3)
                        Repeater {
                            model: idea.modelData.colores
                            delegate: Rectangle {
                                required property string modelData
                                width: idea.width / Math.max(1, idea.modelData.colores.length)
                                height: parent.height
                                color: modelData
                            }
                        }
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: idea.modelData.titulo
                        color: tema.texto
                        font.pixelSize: Math.round(panel.f * 1.15)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        lineHeight: 1.15
                        text: idea.modelData.porque
                        color: tema.textoTenue
                        font.pixelSize: Math.round(panel.f * 0.95)
                    }
                    Flow {
                        width: parent.width
                        spacing: Math.round(panel.f * 0.4)
                        Boton {
                            centrado: false
                            visible: complementos.activos.fuera === true && (panel.enLienzo || complementos.activos.lienzo === true)
                            altura: Math.round(panel.f * 2)
                            activo: true
                            texto: qsTr("probar en el lienzo")
                            pista: qsTr("busca fuera y te deja unas cuantas propuestas en la mesa")
                            onPulsado: panel.probar(idea.modelData)
                        }
                        Repeater {
                            model: complementos.activos.fuera === true ? idea.modelData.busquedas : []
                            delegate: Boton {
                                required property string modelData
                                centrado: false
                                altura: Math.round(panel.f * 2)
                                icono: "buscar"
                                texto: modelData
                                onPulsado: { campoFuera.text = modelData; panel.modo = "fuera" }
                            }
                        }
                        Repeater {
                            model: complementos.activos.fuera === true ? idea.modelData.sonidos : []
                            delegate: Boton {
                                required property string modelData
                                centrado: false
                                altura: Math.round(panel.f * 2)
                                icono: "sonido"
                                texto: modelData
                                pista: qsTr("buscar este sonido en Freesound")
                                onPulsado: {
                                    fuera.ponerFuente("freesound", true)
                                    campoFuera.text = modelData
                                    panel.deSonido = modelData
                                    panel.modo = "fuera"
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Oír un sonido antes de traerlo (Escucha.qml).
    Loader { id: oido; active: panel.abierto && panel.modo === "fuera"; source: "Escucha.qml" }

    // Lo que viaja del panel a la mesa.
    Image {
        id: bulto
        parent: panel.parent
        z: 50
        property var dato: null
        visible: dato !== null
        width: Math.round(panel.f * 11)
        height: dato ? Math.round(width * dato.proporcion) : 0
        opacity: 0.85
        source: !dato ? "" : dato.pagina !== undefined ? nucleo.urlDeRuta(dato.miniatura)
              : dato.previa.length > 0 ? nucleo.urlDeRuta(dato.previa) : ""
        sourceSize.width: 400
    }
}
