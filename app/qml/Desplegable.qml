// Un menú que se abre debajo de lo que se pulsa —los chips de filtro, el menú
// de importar— o donde se hace clic derecho, con `abrirEn`.
//
// Vive en la ventana y no en quien lo abre, por lo de siempre: colgando de la
// barra quedaría debajo de la malla, que se dibuja después. Quien lo abre le
// pasa qué enseñar y qué hacer al elegir; el desplegable no sabe de filtros.
//
//   modo "lista"   opciones con icono, atajo y marca en la elegida
//   modo "color"   las muestras de color y un campo para un hex
//   modo "texto"   un campo, para lo que se escribe (una dirección web)
//   modo "etiquetas"  todas las etiquetas con un buscador; cada una se pone
//                  dentro (✓) o fuera (⊘) del filtro, y el menú sigue abierto
//                  para poner varias. Debajo, lo puesto, con sus «y» y «o»
import QtQuick
import "consulta.js" as Consulta

Item {
    id: menu
    anchors.fill: parent
    /// Abierto de verdad. `visible` dura un poco más: lo que tarda en irse.
    property bool abierto: false
    visible: false
    enabled: abierto

    property string modo: "lista"
    /// `[{texto, valor, icono?, atajo?}]`, y `{separador: true}` para una raya
    /// entre grupos.
    property var opciones: []
    /// Un rótulo pequeño arriba, que dice sobre qué se actúa. Vacío, nada.
    property string titulo: ""
    /// El valor elegido ahora, para marcarlo.
    property string actual: ""
    property string pista: ""
    property var alElegir: null
    /// En "lista", si se pueden poner varias: el estado de cada valor (1 dentro,
    /// -1 fuera, 0 sin poner) y qué hacer al cambiarlo. El menú sigue abierto.
    property var estadoDe: null
    property var alMarcar: null
    property bool soloDentro: false
    /// En "etiquetas", las ya elegidas: con ellas el menú no toca el filtro,
    /// solo marca y desmarca, y avisa de la lista entera a cada clic.
    property var elegidas: null
    function marcar(nombre) {
        const quita = elegidas.indexOf(nombre) >= 0
        elegidas = quita ? elegidas.filter(function (x) { return x !== nombre }) : elegidas.concat([nombre])
        const f = alElegir
        if (f) f(elegidas)
    }
    function estadoDeValor(v) {
        const f = estadoDe
        return f ? f(v) : 0
    }
    function marcarValor(v, estado) {
        const f = alMarcar
        if (f) f(v, estado)
    }
    /// Dónde se pidió. El cuadro se coloca con bindings y no a mano porque su
    /// alto se sabe un instante después de poner las opciones.
    property real pedidoX: 0
    property real pedidoY: 0
    /// De dónde sale, en coordenadas del menú: lo que se pulsó, o el punto del
    /// clic derecho. Se suma a mano, y no con `mapToItem`, para que siga al
    /// botón: el de etiquetas crece, y la barra se recoloca, con el menú abierto.
    readonly property rect ancla: {
        if (!boton) return punto
        let x = 0, y = 0
        for (let i = boton; i && i !== menu.parent; i = i.parent) { x += i.x; y += i.y }
        return Qt.rect(x, y, boton.width, boton.height)
    }
    property rect punto: Qt.rect(0, 0, 1, 1)
    /// El botón del que cuelga, si lo hay: él y el menú son una sola pieza
    /// mientras está abierto (Liquido.qml), así que se quita su marco.
    property Item boton: null
    onBotonChanged: {
        if (fundido) fundido.fundido = false
        fundido = boton && boton.fundido !== undefined ? boton : null
        if (fundido) fundido.fundido = true
    }
    property var fundido: null
    /// Cuánto ha llenado su sitio: 0 recién pulsado, 1 abierto del todo.
    property real avance: 0
    NumberAnimation {
        id: brotar
        target: menu; property: "avance"
        from: 0; to: 1; duration: 620 * tema.ritmo
    }
    // Sale cuando ya se ha pintado una vez: montar una lista larga se lleva un
    // fotograma largo, y la animación, que va por reloj, llegaba empezada.
    FrameAnimation {
        id: arranque
        property bool esperando: false
        property int cuenta: 0
        running: esperando
        onTriggered: {
            cuenta += 1
            if (cuenta < 3) return
            esperando = false
            if (menu.abierto) brotar.restart()
        }
    }
    SequentialAnimation {
        id: recoger
        NumberAnimation {
            target: menu; property: "avance"
            to: 0; duration: 380 * tema.ritmo
        }
        ScriptAction { script: { menu.visible = false; menu.boton = null } }
    }

    function abrir(anclaje, def) {
        const p = anclaje.mapToItem(menu, 0, 0)
        // Un poco más a la izquierda que el botón: así el cuello tiene su curva
        // a los dos lados, en vez de salir de una esquina.
        abrirEn(p.x - tema.fuente * 1.4, p.y + anclaje.height + tema.fuente * 0.5, def)
        boton = anclaje
    }

    /// Abre con la esquina de arriba a la izquierda en (px, py), en
    /// coordenadas de la ventana. Si no cabe debajo, sube; si no cabe a la
    /// derecha, se va a la izquierda: un menú al que hay que mover la ventana
    /// para leerlo no es un menú.
    function abrirEn(px, py, def) {
        recoger.stop()
        modo = def.modo || "lista"
        opciones = def.opciones || []
        actual = def.actual || ""
        pista = def.pista || ""
        titulo = def.titulo || ""
        alElegir = def.alElegir || null
        elegidas = def.elegidas || null
        estadoDe = def.estadoDe || null
        alMarcar = def.alMarcar || null
        soloDentro = def.soloDentro === true
        pedidoX = px
        pedidoY = py
        punto = Qt.rect(px, py, 1, 1)
        boton = null
        visible = true
        abierto = true
        brotar.stop()
        avance = 0
        arranque.cuenta = 0
        arranque.esperando = true
        if (modo === "texto") {
            campo.text = ""
            campo.forceActiveFocus()
        } else if (modo === "color") {
            hex.text = Consulta.MUESTRAS.indexOf(actual) < 0 ? actual : ""
        } else if (modo === "etiquetas") {
            // La lista se pide al abrir, como en el gestor: puede haber
            // cambiado desde la última vez.
            nucleo.pedirTodasEtiquetas()
            buscaEtiqueta.text = ""
            listaEtiquetas.positionViewAtBeginning()
            buscaEtiqueta.forceActiveFocus()
        }
    }

    function cerrar() {
        campo.focus = false
        hex.focus = false
        buscaEtiqueta.focus = false
        if (!abierto) return
        abierto = false
        arranque.esperando = false
        brotar.stop()
        recoger.restart()
    }

    function elegir(valor) {
        const f = alElegir
        cerrar()
        if (f) f(valor)
    }

    // Los dos botones de una fila que se pone dentro (✓) o fuera (⊘) del filtro.
    component DentroFuera: Row {
        id: dosBotones
        property int estado: 0
        property bool soloDentro: false
        signal pedido(int estado)
        spacing: tema.hueco * 0.3
        Repeater {
            model: dosBotones.soloDentro ? [{ estado: 1, marca: "✓", pista: "" }]
                 : [{ estado: 1, marca: "✓", pista: qsTr("filtrar por esto") },
                    { estado: -1, marca: "⊘", pista: qsTr("dejar fuera (clic derecho)") }]
            delegate: Rectangle {
                id: interruptor
                required property var modelData
                readonly property bool puesto: dosBotones.estado === modelData.estado
                width: Math.round(tema.fuente * 1.7)
                height: width
                radius: tema.radio
                color: puesto ? tema.seleccion : "transparent"
                border.color: puesto ? tema.seleccion : sobreI.containsMouse ? tema.textoTenue : tema.borde
                border.width: 1
                Behavior on color { ColorAnimation { duration: 90 * tema.ritmo } }
                Component.onDestruction: ventana.pistas.ocultar(interruptor)
                Text {
                    anchors.centerIn: parent
                    text: interruptor.modelData.marca
                    color: interruptor.puesto ? tema.fondo : tema.textoTenue
                    font.pixelSize: tema.fuente * 0.9
                }
                MouseArea {
                    id: sobreI
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: containsMouse && interruptor.modelData.pista.length > 0
                        ? ventana.pistas.mostrar(interruptor, interruptor.modelData.pista)
                        : ventana.pistas.ocultar(interruptor)
                    onClicked: dosBotones.pedido(interruptor.puesto ? 0 : interruptor.modelData.estado)
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: menu.cerrar()
    }

    Rectangle {
        id: cuadro
        x: Math.max(tema.hueco, Math.min(menu.pedidoX, menu.width - width - tema.hueco))
        y: menu.pedidoY + height + tema.hueco <= menu.height
           ? menu.pedidoY : Math.max(tema.hueco, menu.height - height - tema.hueco)
        // Ancho fijo: atarlo al de las filas, que se atan al suyo, era un bucle
        // de maquetación. Cabe lo más largo que hay («vigilar una carpeta del
        // disco…» con su atajo).
        width: menu.modo === "lista" ? tema.fuente * 21 : tema.fuente * 20
        height: contenido.height + tema.hueco
        radius: tema.radio
        // El relleno, el filo y la sombra los pone el líquido.
        color: "transparent"
        border.color: tema.borde
        border.width: 0

        MouseArea { anchors.fill: parent }

        Column {
            id: contenido
            // Mientras llega no se puede elegir.
            enabled: menu.avance > 0.7
            y: tema.hueco * 0.5
            width: parent.width

            Text {
                visible: menu.titulo.length > 0 && menu.modo === "lista"
                width: parent.width
                leftPadding: tema.hueco
                rightPadding: tema.hueco
                topPadding: tema.hueco * 0.2
                bottomPadding: tema.hueco * 0.5
                elide: Text.ElideMiddle
                text: menu.titulo
                color: tema.textoTenue
                font.pixelSize: tema.fuente * 0.8
                font.letterSpacing: tema.fuente * 0.06
                font.capitalization: Font.AllUppercase
            }

            // --------------------------------------------------- lista
            Column {
                id: lista
                visible: menu.modo === "lista"
                width: parent.width
                Repeater {
                    model: menu.modo === "lista" ? menu.opciones : []
                    delegate: Rectangle {
                        id: op
                        required property var modelData
                        readonly property bool raya: modelData.separador === true
                        /// Se pone y se quita sin cerrar. La de valor vacío no: es «todo».
                        readonly property bool varias: !raya && menu.estadoDe !== null
                        readonly property int estado: varias ? menu.estadoDeValor(modelData.valor) : 0
                        readonly property bool puesta: varias ? estado === 1
                                                       : !raya && (modelData.valor || "") === menu.actual
                                                         && modelData.valor !== undefined
                        width: lista.width
                        height: raya ? tema.hueco : Math.round(tema.fuente * 2.3)
                        color: "transparent"
                        // La encendida es una pastilla metida en el menú, no una banda de
                        // borde a borde, y se enciende fundiéndose.
                        Rectangle {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(tema.hueco * 0.4)
                            anchors.rightMargin: Math.round(tema.hueco * 0.4)
                            radius: Math.max(2, tema.radio * 0.7)
                            color: tema.borde
                            opacity: !op.raya && sobre.containsMouse ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
                        }

                        Rectangle {
                            visible: op.raya
                            anchors.verticalCenter: parent.verticalCenter
                            x: tema.hueco
                            width: parent.width - tema.hueco * 2
                            height: 1
                            color: tema.borde
                        }
                        Row {
                            visible: !op.raya
                            anchors.verticalCenter: parent.verticalCenter
                            x: tema.hueco
                            spacing: tema.hueco * 0.6
                            Icono {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: (op.modelData.icono || "").length > 0
                                nombre: op.modelData.icono || ""
                                color: op.puesta ? tema.seleccion : tema.textoTenue
                                width: Math.round(tema.fuente * 1.2)
                                height: width
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: op.modelData.texto || ""
                                color: op.puesta ? tema.seleccion : op.estado === -1 ? tema.textoTenue : tema.texto
                                font.strikeout: op.estado === -1
                                font.pixelSize: tema.fuente
                            }
                        }
                        Text {
                            visible: !op.raya && !dosOp.visible
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: tema.hueco
                            text: op.puesta ? "✓" : (op.modelData.atajo || "")
                            color: op.puesta ? tema.seleccion : tema.textoTenue
                            font.pixelSize: tema.fuente * (op.puesta ? 1 : 0.85)
                        }
                        MouseArea {
                            id: sobre
                            anchors.fill: parent
                            enabled: !op.raya
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: op.varias ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
                            onClicked: function (r) {
                                if (!op.varias) { menu.elegir(op.modelData.valor); return }
                                const e = r.button === Qt.RightButton ? -1 : 1
                                menu.marcarValor(op.modelData.valor, op.estado === e ? 0 : e)
                            }
                        }
                        DentroFuera {
                            id: dosOp
                            visible: op.varias && op.modelData.valor !== ""
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: tema.hueco * 0.6
                            soloDentro: menu.soloDentro
                            estado: op.estado
                            onPedido: function (e) { menu.marcarValor(op.modelData.valor, e) }
                        }
                    }
                }
            }

            // --------------------------------------------------- color
            Column {
                visible: menu.modo === "color"
                width: parent.width
                padding: tema.hueco
                spacing: tema.hueco * 0.6
                Text {
                    text: qsTr("ordena por cercanía a ese color")
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente * 0.85
                }
                Flow {
                    width: parent.width - tema.hueco * 2
                    spacing: tema.hueco * 0.45
                    Repeater {
                        model: Consulta.MUESTRAS
                        delegate: Rectangle {
                            required property string modelData
                            readonly property bool puesta: menu.actual.toLowerCase() === modelData
                            width: Math.round(tema.fuente * 1.9)
                            height: width
                            radius: tema.radio
                            color: modelData
                            border.width: puesta ? 2 : 1
                            border.color: puesta ? tema.texto : tema.borde
                            scale: sobreM.containsMouse ? 1.1 : 1
                            Behavior on scale { NumberAnimation { duration: 80 * tema.ritmo } }
                            MouseArea {
                                id: sobreM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: menu.elegir(parent.modelData)
                            }
                        }
                    }
                }
                Row {
                    spacing: tema.hueco * 0.5
                    Rectangle {
                        width: tema.fuente * 7
                        height: Math.round(tema.fuente * 2)
                        radius: tema.radio
                        color: tema.fondo
                        border.color: hex.activeFocus ? tema.seleccion : tema.borde
                        border.width: 1
                        TextInput {
                            id: hex
                            anchors.fill: parent
                            anchors.leftMargin: tema.hueco * 0.5
                            verticalAlignment: TextInput.AlignVCenter
                            color: tema.texto
                            font.pixelSize: tema.fuente * 0.9
                            font.family: "monospace"
                            maximumLength: 7
                            onAccepted: {
                                let t = text.trim()
                                if (t.length > 0 && t.charAt(0) !== "#") t = "#" + t
                                menu.elegir(t)
                            }
                            Keys.onEscapePressed: menu.cerrar()
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: hex.text.length === 0 && !hex.activeFocus
                                text: "#hex"
                                color: tema.textoTenue
                                font: hex.font
                            }
                        }
                    }
                    Boton {
                        centrado: false
                        altura: Math.round(tema.fuente * 2)
                        visible: menu.actual.length > 0
                        texto: qsTr("quitar")
                        onPulsado: menu.elegir("")
                    }
                }
            }

            // --------------------------------------------------- etiquetas
            Column {
                id: etiquetasMenu
                visible: menu.modo === "etiquetas"
                width: parent.width
                spacing: tema.hueco * 0.4

                readonly property var filas: {
                    if (menu.modo !== "etiquetas" || !menu.visible) return []
                    const f = buscaEtiqueta.text.trim().toLowerCase()
                    const todas = nucleo.todasEtiquetas
                    let out = []
                    for (let i = 0; i < todas.length; i++)
                        if (f.length === 0 || todas[i].nombre.toLowerCase().indexOf(f) >= 0)
                            out.push(todas[i])
                    return out
                }
                readonly property real altoFila: Math.round(tema.fuente * 2.1)
                readonly property var puestas: menu.modo === "etiquetas" && menu.visible && !menu.elegidas
                    ? Consulta.filtroEtiquetas(ventana.textoBusqueda) : { dentro: [], fuera: [] }
                /// Lo puesto, un renglón por condición. Cada pieza es una
                /// etiqueta o lo que la une con la de al lado; las uniones
                /// saben qué cambian al pulsarlas.
                readonly property var renglones: {
                    const p = puestas
                    let out = []
                    for (let g = 0; g < p.dentro.length; g++) {
                        let piezas = []
                        if (g > 0) piezas.push({ union: qsTr("y"), g: g - 1, k: p.dentro[g - 1].length - 1,
                                                 pista: qsTr("tiene que cumplir las dos · pulsa para «o»") })
                        for (let k = 0; k < p.dentro[g].length; k++) {
                            if (k > 0) piezas.push({ union: qsTr("o"), g: g, k: k - 1,
                                                     pista: qsTr("basta con una · pulsa para «y»") })
                            piezas.push({ nombre: p.dentro[g][k], fuera: false })
                        }
                        out.push(piezas)
                    }
                    if (p.fuera.length > 0) {
                        let piezas = [{ rotulo: qsTr("sin") }]
                        for (let i = 0; i < p.fuera.length; i++) piezas.push({ nombre: p.fuera[i], fuera: true })
                        out.push(piezas)
                    }
                    return out
                }

                Rectangle {
                    x: tema.hueco
                    width: parent.width - tema.hueco * 2
                    height: Math.round(tema.fuente * 2.1)
                    radius: tema.radio
                    color: tema.fondo
                    border.color: buscaEtiqueta.activeFocus ? tema.seleccion : tema.borde
                    border.width: 1
                    TextInput {
                        id: buscaEtiqueta
                        anchors.fill: parent
                        anchors.leftMargin: tema.hueco * 0.6
                        anchors.rightMargin: tema.hueco * 0.6
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        color: tema.texto
                        font.pixelSize: tema.fuente * 0.95
                        // Intro pone la primera que encaja, para ir con el teclado.
                        onAccepted: {
                            const fs = etiquetasMenu.filas
                            if (fs.length > 0 && menu.elegidas) menu.marcar(fs[0].nombre)
                            else if (fs.length > 0) ventana.filtrarEtiqueta(fs[0].nombre, 1)
                            // Y a por la siguiente, sin borrar a mano.
                            if (fs.length > 0) buscaEtiqueta.text = ""
                        }
                        Keys.onEscapePressed: menu.cerrar()
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: buscaEtiqueta.text.length === 0
                            text: qsTr("buscar etiqueta…")
                            color: tema.textoTenue
                            font: buscaEtiqueta.font
                        }
                    }
                }

                Text {
                    visible: etiquetasMenu.filas.length === 0
                    x: tema.hueco
                    width: parent.width - tema.hueco * 2
                    topPadding: tema.hueco * 0.3
                    bottomPadding: tema.hueco * 0.3
                    wrapMode: Text.WordWrap
                    text: nucleo.todasEtiquetas.length === 0 ? qsTr("aún no hay etiquetas")
                                                             : qsTr("ninguna etiqueta encaja")
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente * 0.9
                }

                ListView {
                    id: listaEtiquetas
                    visible: etiquetasMenu.filas.length > 0
                    width: parent.width
                    height: Math.min(etiquetasMenu.filas.length, 12) * etiquetasMenu.altoFila
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: etiquetasMenu.filas
                    delegate: Rectangle {
                        id: filaE
                        required property var modelData
                        /// 1 dentro del filtro, -1 fuera, 0 sin poner.
                        readonly property int estado: menu.elegidas
                            ? (menu.elegidas.indexOf(modelData.nombre) >= 0 ? 1 : 0)
                            : Consulta.estadoEtiqueta(ventana.textoBusqueda,
                                                                               modelData.nombre)
                        width: ListView.view.width
                        height: etiquetasMenu.altoFila
                        color: "transparent"
                        // La encendida es una pastilla metida en el menú, no una banda de
                        // borde a borde, y se enciende fundiéndose.
                        Rectangle {
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(tema.hueco * 0.4)
                            anchors.rightMargin: Math.round(tema.hueco * 0.4)
                            radius: Math.max(2, tema.radio * 0.7)
                            color: tema.borde
                            opacity: sobreE.containsMouse ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
                        }

                        function poner(e) {
                            if (menu.elegidas) menu.marcar(modelData.nombre)
                            else ventana.filtrarEtiqueta(modelData.nombre, e)
                        }

                        // Clic en el nombre: dentro, o quitar si ya lo estaba.
                        // Con el derecho, lo mismo pero fuera.
                        MouseArea {
                            id: sobreE
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: menu.elegidas ? Qt.LeftButton : Qt.LeftButton | Qt.RightButton
                            onClicked: function (r) {
                                const e = r.button === Qt.RightButton ? -1 : 1
                                filaE.poner(filaE.estado === e ? 0 : e)
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            x: tema.hueco
                            width: parent.width - x - cuentaE.width - botonesE.width - tema.hueco * 2
                            elide: Text.ElideRight
                            text: filaE.modelData.nombre
                            color: filaE.estado === 1 ? tema.seleccion
                                 : filaE.estado === -1 ? tema.textoTenue : tema.texto
                            font.strikeout: filaE.estado === -1
                            font.pixelSize: tema.fuente * 0.95
                        }
                        Text {
                            id: cuentaE
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: botonesE.left
                            anchors.rightMargin: tema.hueco * 0.6
                            text: filaE.modelData.n
                            color: tema.textoTenue
                            font.pixelSize: tema.fuente * 0.8
                        }
                        DentroFuera {
                            id: botonesE
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: tema.hueco * 0.6
                            estado: filaE.estado
                            soloDentro: menu.elegidas !== null
                            onPedido: function (e) { filaE.poner(e) }
                        }
                    }
                }

                // Lo que pide el filtro, para leerlo y cambiarlo: el «y» y el
                // «o» son botones, y una etiqueta se quita pulsándola. Va
                // debajo: encima empujaría la lista mientras se va pinchando.
                Flickable {
                    visible: etiquetasMenu.renglones.length > 0
                    x: tema.hueco
                    width: parent.width - tema.hueco * 2
                    height: Math.min(renglonesE.height, etiquetasMenu.altoFila * 5)
                    contentHeight: renglonesE.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: renglonesE
                        width: parent.width
                        spacing: tema.hueco * 0.3
                        Repeater {
                            model: etiquetasMenu.renglones
                            delegate: Flow {
                                id: renglonE
                                required property var modelData
                                width: renglonesE.width
                                spacing: tema.hueco * 0.3
                                Repeater {
                                    model: renglonE.modelData
                                    delegate: Rectangle {
                                        id: piezaE
                                        required property var modelData
                                        readonly property bool esUnion: modelData.union !== undefined
                                        readonly property bool esRotulo: modelData.rotulo !== undefined
                                        readonly property color tinta: esUnion ? tema.seleccion
                                            : esRotulo || modelData.fuera ? tema.textoTenue : tema.texto
                                        width: Math.min(renglonE.width,
                                                        dichoE.implicitWidth + tema.hueco * (esRotulo ? 0 : esUnion ? 2 : 1.2))
                                        height: Math.round(tema.fuente * 1.8)
                                        radius: esUnion ? height / 2 : tema.radio
                                        color: esRotulo ? "transparent"
                                             : sobreP.containsMouse ? tema.borde
                                             : esUnion ? "transparent" : tema.fondo
                                        border.color: esUnion ? tema.seleccion : tema.borde
                                        border.width: esRotulo ? 0 : 1
                                        Component.onDestruction: ventana.pistas.ocultar(piezaE)
                                        Text {
                                            id: dichoE
                                            anchors.centerIn: parent
                                            width: Math.min(implicitWidth, parent.width - (piezaE.esRotulo ? 0 : tema.hueco))
                                            elide: Text.ElideRight
                                            text: piezaE.modelData.union || piezaE.modelData.rotulo
                                                  || piezaE.modelData.nombre + "  ×"
                                            color: piezaE.tinta
                                            font.pixelSize: tema.fuente * 0.88
                                            font.weight: piezaE.esUnion ? Font.DemiBold : Font.Normal
                                        }
                                        MouseArea {
                                            id: sobreP
                                            anchors.fill: parent
                                            enabled: !piezaE.esRotulo
                                            hoverEnabled: true
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onContainsMouseChanged: containsMouse
                                                ? ventana.pistas.mostrar(piezaE, piezaE.modelData.pista || qsTr("quitar del filtro"))
                                                : ventana.pistas.ocultar(piezaE)
                                            onClicked: piezaE.esUnion
                                                ? ventana.cambiarUnionEtiquetas(piezaE.modelData.g, piezaE.modelData.k)
                                                : ventana.filtrarEtiqueta(piezaE.modelData.nombre, 0)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    x: tema.hueco
                    width: parent.width - tema.hueco * 2
                    wrapMode: Text.WordWrap
                    visible: !menu.elegidas
                    text: etiquetasMenu.puestas.dentro.length > 1
                          || (etiquetasMenu.puestas.dentro[0] || []).length > 1
                          ? qsTr("pulsa «o» para exigir las dos, o «y» para que baste con una")
                          : qsTr("✓ filtra por ella · ⊘ o clic derecho la deja fuera · otro clic la quita")
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente * 0.78
                }
            }

            // --------------------------------------------------- texto
            Rectangle {
                visible: menu.modo === "texto"
                x: tema.hueco
                width: parent.width - tema.hueco * 2
                height: Math.round(tema.fuente * 2.2)
                radius: tema.radio
                color: tema.fondo
                border.color: tema.seleccion
                border.width: 1
                TextInput {
                    id: campo
                    anchors.fill: parent
                    anchors.leftMargin: tema.hueco * 0.6
                    anchors.rightMargin: tema.hueco * 0.6
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: tema.texto
                    font.pixelSize: tema.fuente
                    onAccepted: if (text.trim().length > 0) menu.elegir(text.trim())
                    Keys.onEscapePressed: menu.cerrar()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: campo.text.length === 0
                        text: menu.pista
                        color: tema.textoTenue
                        font.pixelSize: tema.fuente
                    }
                }
            }
        }
    }

    Liquido {
        cuadro: cuadro
        avance: menu.avance
        ancla: menu.ancla
        boton: menu.boton
    }
}
