// Las recetas: qué tiene que mirar la IA en unas imágenes y qué se rellena con
// lo que vea.
//
// Una receta es una cadena de piezas que se lee de izquierda a derecha: de
// dónde salen las imágenes, quién las mira, qué se rellena y qué se respeta.
// Se prueba con tres antes de soltarla con todas.
//
// La IA propone y nada más. Lo que sale va a una lista con lo de antes y lo de
// ahora, se quita lo que no convence y solo entonces se escribe, en un solo
// paso que Ctrl+Z deshace entero.
import QtQuick

Item {
    id: raiz
    anchors.fill: parent
    visible: abierto || opacity > 0
    enabled: abierto
    opacity: abierto ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo; easing.type: Easing.OutQuad } }

    property bool abierto: false
    readonly property real f: tema.fuente

    /// `[{id, nombre, pide, respetar, extra, carpeta}]`. `carpeta`: se pasa
    /// sola a lo que entre ahí; vacía, solo cuando se pide.
    readonly property var lista: {
        try {
            const l = JSON.parse(ajustes.recetas || "[]")
            if (Array.isArray(l) && l.length > 0) return l
        } catch (e) { }
        return [{ id: "orden", nombre: qsTr("poner en orden"), pide: ["nombre", "nota", "etiquetas"], respetar: true, extra: "", carpeta: "" },
                { id: "etiquetas", nombre: qsTr("solo etiquetas"), pide: ["etiquetas"], respetar: false, extra: "", carpeta: "" },
                { id: "carpetas", nombre: qsTr("repartir en carpetas"), pide: ["carpeta"], respetar: true, extra: "", carpeta: "" }]
    }
    property string puesta: "orden"
    readonly property var receta: {
        for (let i = 0; i < lista.length; i++) if (lista[i].id === puesta) return lista[i]
        return lista[0]
    }
    function cambiar(k, v) {
        const id = receta.id
        ajustes.recetas = JSON.stringify(lista.map(function (r) {
            if (r.id !== id) return r
            const n = Object.assign({}, r)
            n[k] = v
            return n
        }))
    }
    function nueva() {
        const id = "r" + Date.now()
        ajustes.recetas = JSON.stringify(lista.concat([{ id: id, nombre: qsTr("receta nueva"), pide: ["etiquetas"], respetar: true, extra: "", carpeta: "" }]))
        puesta = id
        nombreReceta.forceActiveFocus()
        nombreReceta.selectAll()
    }
    function borrar() {
        const id = receta.id
        const l = lista.filter(function (r) { return r.id !== id })
        ajustes.recetas = l.length > 0 ? JSON.stringify(l) : ""
        puesta = lista[0].id
    }

    // ----------------------------------------------------------- en marcha
    /// Las imágenes sobre las que se abrió.
    property var elementos: []
    /// Lo propuesto: `{id, nombre?, nota?, etiquetas?, carpeta?, error?}`.
    property var propuestas: []
    /// `id` → true: esa no se aplica. Y `id:campo`, solo eso.
    property var fuera: ({})
    property int pedidas: 0
    property bool prueba: false
    readonly property bool trabajando: pedidas > 0 && propuestas.length < pedidas
    readonly property bool revisando: pedidas > 0
    /// Las que pasó sola una receta y nadie ha mirado aún.
    property bool sola: false

    /// Las que se pueden mirar: con cara y sin contar los lienzos.
    function mirables(l) { return l.filter(function (e) { return e.previa.length > 0 && !e.lienzo }) }

    function abrir(l) {
        if (!sola || propuestas.length === 0) {
            elementos = mirables(l)
            limpiar()
        }
        abierto = true
        if (ia.pega.length > 0) ia.mirar()
        forceActiveFocus()
    }
    function limpiar() {
        ia.cancelar()
        propuestas = []
        fuera = {}
        pedidas = 0
        sola = false
    }
    function cerrar() {
        abierto = false
        limpiar()
        ventana.devolverTeclas()
    }

    /// Qué hay que pedir de un elemento, visto lo que ya tiene.
    function falta(r, e) {
        if (!r.respetar) return r.pide
        const soso = /^(img|dsc|dscn|pxl|image|imagen|screenshot|screen|captura|photo|foto|whatsapp|untitled|sin t|download|descarga|\d|[0-9a-f]{8,}$)/i.test(e.nombre)
        return r.pide.filter(function (p) {
            if (p === "nombre") return soso
            if (p === "nota") return !e.nota
            if (p === "etiquetas") return e.etiquetas.length === 0
            return e.carpetas.length === 0
        })
    }
    function pasar(l, r) {
        const grupos = {}
        let n = 0
        for (let i = 0; i < l.length; i++) {
            const q = falta(r, l[i])
            if (q.length === 0) continue
            const k = q.join()
            if (grupos[k] === undefined) grupos[k] = []
            grupos[k].push(l[i])
            n++
        }
        propuestas = []
        fuera = {}
        pedidas = n
        const etiquetas = nucleo.etiquetas.map(function (t) { return t.nombre }).slice(0, 120)
        const carpetas = nucleo.carpetas.map(function (c) { return { id: c.id, ruta: ventana.rutaDeCarpeta(c.id) } })
        for (const k in grupos) ia.proponer(grupos[k], k.split(","), etiquetas, carpetas, r.extra)
        return n
    }
    function empezar(cuantas) {
        prueba = cuantas < elementos.length
        const l = prueba ? elementos.filter(function (e) { return falta(receta, e).length > 0 }).slice(0, cuantas) : elementos
        if (pasar(l, receta) === 0) estado.avisar(qsTr("todas tienen ya lo que pide esta receta"))
    }
    function quitar(clave) {
        const c = Object.assign({}, fuera)
        if (c[clave]) delete c[clave]
        else c[clave] = true
        fuera = c
    }
    readonly property var validas: propuestas.filter(function (p) {
        return p.error === undefined && !fuera[p.id] && ["nombre", "nota", "etiquetas", "carpeta"].some(function (k) { return p[k] !== undefined && !fuera[p.id + ":" + k] })
    })
    function aplicar() {
        nucleo.aplicarPropuestas(validas.map(function (p) {
            const o = { id: p.id }
            for (const k of ["nombre", "nota", "etiquetas", "carpeta"])
                if (p[k] !== undefined && !fuera[p.id + ":" + k]) o[k] = p[k]
            return o
        }))
        const hechas = {}
        for (let i = 0; i < propuestas.length; i++) hechas[propuestas[i].id] = true
        const quedan = elementos.filter(function (e) { return !hechas[e.id] })
        // Tras una prueba que ha gustado, quedan las demás.
        if (prueba && quedan.length > 0) {
            limpiar()
            elementos = quedan
        } else cerrar()
    }

    Connections {
        target: ia
        function onPropuesta(p) {
            if (raiz.pedidas === 0) return
            raiz.propuestas = raiz.propuestas.concat([p])
            if (raiz.sola && raiz.propuestas.length >= raiz.pedidas && !raiz.abierto && raiz.validas.length === 0) raiz.limpiar()
        }
    }
    // La pieza «cuando entre algo en…».
    Connections {
        target: nucleo
        function onEntraron(ids) {
            if (complementos.activos.nombrar !== true || ia.pega.length > 0 || raiz.abierto || raiz.pedidas > 0) return
            const con = raiz.lista.filter(function (r) { return r.carpeta.length > 0 })
            if (con.length === 0) return
            ventana.pedirElementos(ids.slice(0, 200), function (l) {
                if (raiz.abierto || raiz.pedidas > 0) return
                for (let i = 0; i < con.length; i++) {
                    const suyos = raiz.mirables(l).filter(function (e) { return e.carpetas.indexOf(con[i].carpeta) >= 0 })
                    if (suyos.length === 0) continue
                    raiz.elementos = suyos
                    raiz.puesta = con[i].id
                    raiz.prueba = false
                    raiz.sola = raiz.pasar(suyos, con[i]) > 0
                    return
                }
            })
        }
    }

    // ------------------------------------------------------------ el marco
    MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: function (r) { r.accepted = true } }
    Rectangle { anchors.fill: parent; color: tema.fondo; opacity: 0.75 }

    Item {
        id: tarjeta
        anchors.centerIn: parent
        width: Math.min(raiz.width - raiz.f * 4, raiz.f * 68)
        height: Math.min(raiz.height - raiz.f * 4, raiz.revisando ? raiz.f * 52 : contenido.y + contenido.height + pie.height + raiz.f * 4)
        Cristal {
            anchors.fill: parent
            radio: Math.max(tema.radio, tema.radioPanel)
            relleno: tema.panel
            marco: true
            altura: 2
        }
        MouseArea { anchors.fill: parent }

        Row {
            id: cabeza
            x: Math.round(raiz.f * 1.8)
            y: Math.round(raiz.f * 1.4)
            spacing: Math.round(raiz.f * 0.5)
            Repeater {
                model: raiz.revisando ? [] : raiz.lista
                delegate: Boton {
                    required property var modelData
                    texto: modelData.nombre
                    activo: modelData.id === raiz.receta.id
                    onPulsado: raiz.puesta = modelData.id
                }
            }
            BotonIcono { visible: !raiz.revisando; icono: "mas"; pista: qsTr("receta nueva"); onPulsado: raiz.nueva() }
            Text {
                visible: raiz.revisando
                height: Math.round(raiz.f * 2.1)
                verticalAlignment: Text.AlignVCenter
                text: raiz.trabajando ? qsTr("mirando: %1 de %2").arg(raiz.propuestas.length).arg(raiz.pedidas)
                                      : qsTr("esto es lo que propone; quita lo que no te convenza")
                color: tema.texto
                font.pixelSize: Math.round(raiz.f * 1.15)
                font.weight: Font.DemiBold
            }
        }
        BotonIcono {
            anchors { right: parent.right; rightMargin: Math.round(raiz.f * 1.2); verticalCenter: cabeza.verticalCenter }
            icono: "cerrar"
            onPulsado: raiz.cerrar()
        }

        // ------------------------------------------------------- la cadena
        component Pieza: Item {
            id: pieza
            property string titulo: ""
            property string icono: ""
            property bool ultima: false
            default property alias dentro: cuerpo.data
            width: Math.floor((contenido.width - Math.round(raiz.f * 2.2) * 3) / 4)
            height: caja.height
            Rectangle {
                id: caja
                width: parent.width
                height: Math.max(cuerpo.y + cuerpo.height + Math.round(raiz.f * 1.1), raiz.f * 18.5)
                radius: tema.radio
                color: tema.fondo
                Icono { id: dib; x: Math.round(raiz.f * 1.1); y: Math.round(raiz.f * 1.1); nombre: pieza.icono; color: tema.seleccion; width: Math.round(raiz.f * 1.5); height: width }
                Text {
                    id: rotulo
                    anchors { left: dib.right; leftMargin: Math.round(raiz.f * 0.6); right: parent.right; verticalCenter: dib.verticalCenter }
                    text: pieza.titulo
                    color: tema.texto
                    font.pixelSize: raiz.f
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Column {
                    id: cuerpo
                    x: Math.round(raiz.f * 1.1)
                    y: dib.y + dib.height + Math.round(raiz.f * 1)
                    width: parent.width - x * 2
                    spacing: Math.round(raiz.f * 0.6)
                }
            }
            Icono {
                visible: !pieza.ultima
                anchors { left: parent.right; leftMargin: Math.round(raiz.f * 0.6); verticalCenter: caja.verticalCenter }
                nombre: "derecha"
                color: tema.textoTenue
            }
        }
        component Letra: Text {
            width: parent ? parent.width : 0
            wrapMode: Text.Wrap
            color: tema.textoTenue
            font.pixelSize: Math.round(raiz.f * 0.9)
            lineHeight: 1.1
        }
        component Marca: Item {
            id: marca
            property string texto: ""
            property bool puesta: false
            signal pulsada()
            width: parent ? parent.width : 0
            height: Math.round(raiz.f * 1.8)
            Rectangle {
                id: cuadrito
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(raiz.f * 1.15)
                height: width
                radius: Math.round(raiz.f * 0.25)
                color: marca.puesta ? tema.seleccion : "transparent"
                border.color: marca.puesta ? tema.seleccion : tema.textoTenue
                border.width: 1
                Icono { anchors.centerIn: parent; visible: marca.puesta; nombre: "hecho"; color: tema.fondo; width: Math.round(raiz.f * 0.9); height: width }
            }
            Text {
                anchors { left: cuadrito.right; leftMargin: Math.round(raiz.f * 0.6); right: parent.right; verticalCenter: parent.verticalCenter }
                text: marca.texto
                elide: Text.ElideRight
                color: tema.texto
                font.pixelSize: raiz.f
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: marca.pulsada() }
        }

        Column {
            id: contenido
            visible: !raiz.revisando
            x: Math.round(raiz.f * 1.8)
            y: cabeza.y + cabeza.height + Math.round(raiz.f * 1.4)
            width: parent.width - x * 2
            spacing: Math.round(raiz.f * 1.2)

            Row {
                spacing: Math.round(raiz.f * 0.4)
                Rectangle {
                    width: Math.round(raiz.f * 20)
                    height: Math.round(raiz.f * 2.2)
                    radius: tema.radio
                    color: tema.fondo
                    border.width: 1
                    border.color: nombreReceta.activeFocus ? tema.seleccion : tema.borde
                    TextInput {
                        id: nombreReceta
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(raiz.f * 0.7)
                        anchors.rightMargin: anchors.leftMargin
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        text: raiz.receta.nombre
                        color: tema.texto
                        selectionColor: tema.seleccion
                        selectedTextColor: tema.fondo
                        font.pixelSize: raiz.f
                        onEditingFinished: if (text.trim().length > 0 && text !== raiz.receta.nombre) raiz.cambiar("nombre", text.trim())
                        Keys.onEscapePressed: raiz.forceActiveFocus()
                    }
                }
                BotonIcono { icono: "papelera"; pista: qsTr("borrar esta receta"); onPulsado: raiz.borrar() }
            }

            Row {
                spacing: Math.round(raiz.f * 2.2)
                Pieza {
                    titulo: raiz.elementos.length === 1 ? qsTr("una imagen") : qsTr("%1 imágenes").arg(raiz.elementos.length)
                    icono: "cuadricula"
                    Flow {
                        width: parent.width
                        spacing: Math.round(raiz.f * 0.3)
                        Repeater {
                            model: raiz.elementos.slice(0, 6)
                            delegate: Image {
                                required property var modelData
                                width: Math.floor((parent.width - parent.spacing * 2) / 3)
                                height: width
                                source: nucleo.urlDeRuta(modelData.previa)
                                sourceSize.width: 160
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                    }
                    Letra {
                        text: raiz.receta.carpeta.length > 0
                              ? qsTr("y sola, con lo que entre en «%1»").arg(ventana.nombreDeCarpeta(raiz.receta.carpeta))
                              : qsTr("solo cuando la pidas")
                    }
                    Boton {
                        id: botonCuando
                        centrado: false
                        texto: qsTr("cuándo…")
                        onPulsado: {
                            const p = mapToItem(null, 0, height)
                            let o = [{ texto: qsTr("solo cuando la pida"), valor: "" }, { separador: true }]
                            nucleo.carpetas.forEach(function (c) { o.push({ texto: " ".repeat(c.nivel) + qsTr("al entrar en «%1»").arg(c.nombre), valor: c.id, icono: "carpeta" }) })
                            ventana.abrirMenu(p.x, p.y, o, function (v) { raiz.cambiar("carpeta", v) })
                        }
                    }
                }
                Pieza {
                    titulo: ia.motor === "claude" ? qsTr("Claude las mira") : ia.motor === "ollama" ? qsTr("Ollama las mira") : qsTr("nadie las mira")
                    icono: "ojo"
                    Letra {
                        text: ia.motor.length === 0 ? qsTr("Hace falta poner una IA: una en tu ordenador o la tuya de Claude.")
                              : ia.pega.length > 0 ? ia.pega
                              : ia.motor === "claude" ? qsTr("Con %1. Las imágenes que elijas se mandan a Anthropic, reducidas, y se cobran en tu cuenta.").arg(ia.modelo)
                                                      : qsTr("Con %1, en tu ordenador.").arg(ia.modelo)
                    }
                    Boton {
                        centrado: false
                        texto: qsTr("cambiar…")
                        onPulsado: { raiz.cerrar(); ventana.abrirAjustes("complementos") }
                    }
                }
                Pieza {
                    titulo: qsTr("y rellena")
                    icono: "lapiz"
                    Repeater {
                        model: [{ k: "nombre", t: qsTr("nombre") }, { k: "nota", t: qsTr("nota") },
                                { k: "etiquetas", t: qsTr("etiquetas") }, { k: "carpeta", t: qsTr("carpeta") }]
                        delegate: Marca {
                            required property var modelData
                            texto: modelData.t
                            puesta: raiz.receta.pide.indexOf(modelData.k) >= 0
                            onPulsada: raiz.cambiar("pide", puesta ? raiz.receta.pide.filter(function (x) { return x !== modelData.k })
                                                                   : raiz.receta.pide.concat([modelData.k]))
                        }
                    }
                }
                Pieza {
                    titulo: qsTr("a tu manera")
                    icono: "filtro"
                    ultima: true
                    Marca {
                        texto: qsTr("respetar lo ya puesto")
                        puesta: raiz.receta.respetar
                        onPulsada: raiz.cambiar("respetar", !puesta)
                    }
                    Letra { text: qsTr("Solo rellena lo vacío y los nombres de cámara o de captura.") }
                    Rectangle {
                        width: parent.width
                        height: Math.round(raiz.f * 6.5)
                        radius: tema.radio
                        color: tema.panel
                        border.width: 1
                        border.color: extra.activeFocus ? tema.seleccion : tema.borde
                        TextEdit {
                            id: extra
                            anchors.fill: parent
                            anchors.margins: Math.round(raiz.f * 0.6)
                            wrapMode: TextEdit.Wrap
                            clip: true
                            text: raiz.receta.extra
                            color: tema.texto
                            selectionColor: tema.seleccion
                            selectedTextColor: tema.fondo
                            font.pixelSize: Math.round(raiz.f * 0.95)
                            onActiveFocusChanged: if (!activeFocus && text !== raiz.receta.extra) raiz.cambiar("extra", text.slice(0, 600))
                            Keys.onEscapePressed: raiz.forceActiveFocus()
                            Text {
                                width: parent.width
                                wrapMode: Text.Wrap
                                visible: extra.text.length === 0
                                text: qsTr("algo más que deba saber: «etiqueta también la época y la técnica»")
                                color: tema.textoTenue
                                font.pixelSize: extra.font.pixelSize
                            }
                        }
                    }
                }
            }
        }

        // ------------------------------------------------------ la revisión
        // Un fondo liso: es lo que hay que leer con calma, y sobre el cristal
        // del tema se perdía.
        Rectangle {
            visible: raiz.revisando
            anchors.fill: revision
            anchors.margins: -Math.round(raiz.f * 0.9)
            radius: tema.radio
            color: tema.fondo
        }
        ListView {
            id: revision
            visible: raiz.revisando
            anchors { left: parent.left; right: parent.right; top: cabeza.bottom; bottom: pie.top }
            anchors.margins: Math.round(raiz.f * 2.7)
            anchors.topMargin: Math.round(raiz.f * 2)
            anchors.bottomMargin: Math.round(raiz.f * 2)
            clip: true
            spacing: Math.round(raiz.f * 1.2)
            boundsBehavior: Flickable.StopAtBounds
            model: raiz.revisando ? raiz.propuestas : []
            // El modelo es una lista nueva con cada una que llega: sin esto,
            // volvía arriba cada vez.
            property real donde: 0
            onContentYChanged: if (moving) donde = contentY
            onCountChanged: contentY = Math.min(donde, Math.max(0, contentHeight - height))
            delegate: Item {
                id: fila
                required property var modelData
                readonly property var e: raiz.elementos.find(function (x) { return x.id === modelData.id }) || ({ nombre: "", previa: "", etiquetas: [] })
                readonly property bool no: raiz.fuera[modelData.id] === true
                width: revision.width
                height: Math.max(foto.height, datos.height)
                opacity: no ? 0.4 : 1
                Image {
                    id: foto
                    width: Math.round(raiz.f * 7)
                    height: Math.round(raiz.f * 5.5)
                    source: fila.e.previa.length > 0 ? nucleo.urlDeRuta(fila.e.previa) : ""
                    sourceSize.width: 240
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                Column {
                    id: datos
                    anchors { left: foto.right; leftMargin: Math.round(raiz.f * 1.2); right: llave.left; rightMargin: Math.round(raiz.f * 1) }
                    spacing: Math.round(raiz.f * 0.45)
                    component Cambio: Item {
                        id: cambio
                        property string clave: ""
                        property string antes: ""
                        property string ahora: ""
                        readonly property bool quitado: raiz.fuera[fila.modelData.id + ":" + clave] === true
                        visible: fila.modelData[clave] !== undefined
                        width: datos.width
                        height: visible ? renglon.height : 0
                        Text {
                            id: renglon
                            width: parent.width
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                            text: (cambio.antes.length > 0 ? cambio.antes + " → " : "") + cambio.ahora
                            color: cambio.quitado ? tema.textoTenue : tema.texto
                            font.pixelSize: raiz.f
                            font.strikeout: cambio.quitado
                            font.weight: cambio.clave === "nombre" ? Font.DemiBold : Font.Normal
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: raiz.quitar(fila.modelData.id + ":" + cambio.clave)
                            onContainsMouseChanged: containsMouse ? ventana.pistas.mostrar(cambio, cambio.quitado ? qsTr("ponerlo") : qsTr("quitar solo esto"))
                                                                  : ventana.pistas.ocultar(cambio)
                            Component.onDestruction: ventana.pistas.ocultar(cambio)
                        }
                    }
                    Text {
                        visible: fila.modelData.nombre === undefined
                        width: parent.width
                        elide: Text.ElideMiddle
                        text: fila.e.nombre
                        color: tema.textoTenue
                        font.pixelSize: raiz.f
                    }
                    Text {
                        visible: text.length > 0
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: fila.modelData.error || ""
                        color: tema.seleccion
                        font.pixelSize: raiz.f
                    }
                    Cambio { clave: "nombre"; antes: fila.e.nombre; ahora: fila.modelData.nombre || "" }
                    Cambio { clave: "nota"; ahora: fila.modelData.nota || "" }
                    Cambio { clave: "etiquetas"; ahora: (fila.modelData.etiquetas || []).map(function (t) { return "#" + t }).join("  ") }
                    Cambio { clave: "carpeta"; ahora: fila.modelData.carpeta ? qsTr("a la carpeta «%1»").arg(ventana.nombreDeCarpeta(fila.modelData.carpeta)) : "" }
                }
                BotonIcono {
                    id: llave
                    centrado: false
                    anchors { right: parent.right; top: parent.top }
                    visible: fila.modelData.error === undefined
                    icono: fila.no ? "mas" : "cerrar"
                    pista: fila.no ? qsTr("ponerla") : qsTr("dejarla como está")
                    onPulsado: raiz.quitar(fila.modelData.id)
                }
            }
        }

        Row {
            id: pie
            anchors { right: parent.right; bottom: parent.bottom; margins: Math.round(raiz.f * 1.8) }
            height: Math.round(raiz.f * 2.4)
            spacing: Math.round(raiz.f * 0.6)
            Boton {
                visible: raiz.revisando && !raiz.sola
                texto: qsTr("volver a la receta")
                onPulsado: raiz.limpiar()
            }
            Boton {
                visible: raiz.revisando
                enabled: raiz.validas.length > 0 && !raiz.trabajando
                opacity: enabled ? 1 : 0.5
                activo: true
                texto: raiz.validas.length === 1 ? qsTr("aplicar a una") : qsTr("aplicar a %1").arg(raiz.validas.length)
                onPulsado: raiz.aplicar()
            }
            Boton {
                visible: !raiz.revisando && raiz.elementos.length > 3
                enabled: ia.pega.length === 0 && raiz.receta.pide.length > 0
                opacity: enabled ? 1 : 0.5
                texto: qsTr("probar con 3")
                onPulsado: raiz.empezar(3)
            }
            Boton {
                visible: !raiz.revisando
                enabled: ia.pega.length === 0 && raiz.receta.pide.length > 0 && raiz.elementos.length > 0
                opacity: enabled ? 1 : 0.5
                activo: true
                texto: raiz.elementos.length === 1 ? qsTr("mirarla") : qsTr("mirar las %1").arg(raiz.elementos.length)
                onPulsado: raiz.empezar(raiz.elementos.length)
            }
        }
    }
}
