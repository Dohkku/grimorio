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
    /// Lo que no se aplica: `id`, la imagen entera; `id:campo`, solo eso; y
    /// `id:etiquetas:cual`, una etiqueta.
    property var fuera: ({})
    /// Lo que se ha escrito encima de lo propuesto: `id` → `{nombre, nota}`.
    property var retoques: ({})
    /// Las que ya se aplicaron una a una.
    property var hechas: ({})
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
        retoques = {}
        hechas = {}
        pedidas = 0
        repitiendo = {}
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
        retoques = {}
        hechas = {}
        pedidas = n
        for (const k in grupos) pedirle(grupos[k], k.split(","), r)
        return n
    }
    function pedirle(l, pide, r) {
        const etiquetas = nucleo.etiquetas.map(function (t) { return t.nombre }).slice(0, 120)
        const carpetas = nucleo.carpetas.map(function (c) { return { id: c.id, ruta: ventana.rutaDeCarpeta(c.id) } })
        ia.proponer(l, pide, etiquetas, carpetas, (r || receta).extra)
    }
    function empezar(cuantas) {
        prueba = cuantas < elementos.length
        const l = prueba ? elementos.filter(function (e) { return falta(receta, e).length > 0 }).slice(0, cuantas) : elementos
        if (pasar(l, receta) === 0) estado.avisar(qsTr("todas tienen ya lo que pide esta receta"))
    }
    /// Pone o quita algo de una imagen. Con la imagen entera quitada, tocar
    /// algo suyo es querer solo eso.
    function conmutar(id, que) {
        const c = Object.assign({}, fuera)
        const p = propuestas.find(function (x) { return x.id === id })
        if (c[id]) {
            delete c[id]
            campos.forEach(function (k) { if (p[k] !== undefined && k !== que) c[id + ":" + k] = true })
            if (que.indexOf("etiquetas:") === 0) {
                delete c[id + ":etiquetas"]
                valor(p, "etiquetas").forEach(function (t) { if (que !== "etiquetas:" + t) c[id + ":etiquetas:" + t] = true; else delete c[id + ":" + que] })
            } else delete c[id + ":" + que]
        } else if (que.indexOf("etiquetas:") === 0 && c[id + ":etiquetas"]) {
            delete c[id + ":etiquetas"]
            valor(p, "etiquetas").forEach(function (t) { if (que !== "etiquetas:" + t) c[id + ":etiquetas:" + t] = true; else delete c[id + ":" + que] })
        } else if (c[id + ":" + que]) delete c[id + ":" + que]
        else c[id + ":" + que] = true
        fuera = c
    }
    function quitar(clave) {
        const c = Object.assign({}, fuera)
        if (c[clave]) delete c[clave]
        else c[clave] = true
        fuera = c
    }
    readonly property var campos: ["nombre", "nota", "etiquetas", "carpeta"]
    function valor(p, k) {
        const r = retoques[p.id]
        return r !== undefined && r[k] !== undefined ? r[k] : p[k]
    }
    function retocar(id, k, v) {
        const c = Object.assign({}, retoques)
        c[id] = Object.assign({}, c[id])
        c[id][k] = v
        retoques = c
    }
    /// Lo que se escribiría en `p` ahora mismo, o null si nada.
    function loDe(p) {
        if (p.error !== undefined || hechas[p.id] || fuera[p.id]) return null
        const o = { id: p.id }
        let algo = false
        for (let i = 0; i < campos.length; i++) {
            const k = campos[i]
            let v = valor(p, k)
            if (v === undefined || fuera[p.id + ":" + k]) continue
            if (k === "etiquetas") v = v.filter(function (t) { return !fuera[p.id + ":etiquetas:" + t] })
            if (v.length === 0) continue
            o[k] = v
            algo = true
        }
        return algo ? o : null
    }
    readonly property var validas: propuestas.map(loDe).filter(function (x) { return x !== null })

    /// Cuántas veces sale cada campo, y en cuántas está puesto.
    readonly property var cuentas: {
        const c = {}
        propuestas.forEach(function (p) {
            if (p.error !== undefined || hechas[p.id]) return
            campos.forEach(function (k) {
                if (valor(p, k) === undefined) return
                if (!c[k]) c[k] = { hay: 0, puestos: 0 }
                c[k].hay++
                if (!fuera[p.id] && !fuera[p.id + ":" + k]) c[k].puestos++
            })
        })
        return c
    }
    /// Las etiquetas que se proponen en más de una, de más a menos.
    readonly property var repetidas: {
        const c = {}
        propuestas.forEach(function (p) {
            if (p.error !== undefined || hechas[p.id]) return
            ;(valor(p, "etiquetas") || []).forEach(function (t) {
                if (!c[t]) c[t] = { t: t, hay: 0, puestos: 0 }
                c[t].hay++
                if (!fuera[p.id] && !fuera[p.id + ":etiquetas"] && !fuera[p.id + ":etiquetas:" + t]) c[t].puestos++
            })
        })
        return Object.keys(c).map(function (k) { return c[k] }).filter(function (x) { return x.hay > 1 })
                     .sort(function (a, b) { return b.hay - a.hay }).slice(0, 12)
    }
    /// Pone o quita un campo, o una etiqueta, en todas a la vez.
    function enTodas(k, etiqueta, poner) {
        const c = Object.assign({}, fuera)
        propuestas.forEach(function (p) {
            if (hechas[p.id]) return
            const v = valor(p, k)
            if (v === undefined || (etiqueta.length > 0 && v.indexOf(etiqueta) < 0)) return
            const clave = p.id + ":" + k + (etiqueta.length > 0 ? ":" + etiqueta : "")
            if (poner) {
                delete c[clave]
                delete c[p.id]
                if (etiqueta.length > 0) delete c[p.id + ":" + k]
            } else c[clave] = true
        })
        fuera = c
    }
    function ponerTodo() { fuera = {} }
    function quitarTodo() {
        const c = {}
        propuestas.forEach(function (p) { c[p.id] = true })
        fuera = c
    }
    function anadirEtiqueta(p, t) {
        t = t.trim().replace(/^#+/, "").trim().slice(0, 40)
        const hay = valor(p, "etiquetas") || []
        if (t.length === 0) return
        const c = Object.assign({}, fuera)
        delete c[p.id + ":etiquetas"]
        delete c[p.id + ":etiquetas:" + t]
        fuera = c
        if (hay.indexOf(t) < 0) retocar(p.id, "etiquetas", hay.concat([t]))
    }
    /// Aplica solo esta y la deja marcada: se puede ir de una en una.
    function aplicarUna(p) {
        const o = loDe(p)
        if (o === null) return
        nucleo.aplicarPropuestas([o])
        const c = Object.assign({}, hechas)
        c[p.id] = true
        hechas = c
    }
    /// La vuelve a mirar, con lo que pide la receta, y cambia lo propuesto.
    property var repitiendo: ({})
    function otraVez(p) {
        const e = elementos.find(function (x) { return x.id === p.id })
        if (!e || repitiendo[p.id]) return
        const c = Object.assign({}, repitiendo)
        c[p.id] = true
        repitiendo = c
        pedirle([e], p.error === undefined ? campos.filter(function (k) { return p[k] !== undefined }) : falta(receta, e))
    }
    function aplicar() {
        if (validas.length > 0) nucleo.aplicarPropuestas(validas)
        const vistas = {}
        for (let i = 0; i < propuestas.length; i++) vistas[propuestas[i].id] = true
        const quedan = elementos.filter(function (e) { return !vistas[e.id] })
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
            if (raiz.repitiendo[p.id]) {
                const c = Object.assign({}, raiz.repitiendo)
                delete c[p.id]
                raiz.repitiendo = c
                // Lo nuevo entra limpio: lo quitado y lo escrito era de lo de antes.
                const q = {}
                for (const k in raiz.fuera) if (k !== p.id && k.indexOf(p.id + ":") !== 0) q[k] = true
                raiz.fuera = q
                const t = Object.assign({}, raiz.retoques)
                delete t[p.id]
                raiz.retoques = t
                raiz.propuestas = raiz.propuestas.map(function (x) { return x.id === p.id ? p : x })
                return
            }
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
                                      : qsTr("esto es lo que propone; pulsa lo que no quieras")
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
        // Algo que se acepta o no, de un clic: puesto, macizo; quitado, solo el
        // borde y tachado.
        component Ficha: Rectangle {
            id: ficha
            property string texto: ""
            property bool puesta: true
            property bool fuerte: false
            property string pista: ""
            signal pulsada()
            width: Math.min(letras.implicitWidth, raiz.f * 26) + Math.round(raiz.f * 1.5)
            height: Math.round(raiz.f * 1.9)
            radius: Math.round(raiz.f * 0.5)
            color: puesta ? tema.marcador : "transparent"
            border.width: 1
            border.color: sobreFicha.containsMouse ? tema.seleccion : puesta && fuerte ? tema.textoTenue : tema.borde
            Text {
                id: letras
                anchors.centerIn: parent
                width: Math.min(implicitWidth, raiz.f * 26)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: ficha.texto
                color: ficha.puesta ? tema.texto : tema.textoTenue
                font.pixelSize: Math.round(raiz.f * 0.95)
                font.weight: ficha.fuerte ? Font.DemiBold : Font.Normal
                font.strikeout: !ficha.puesta
            }
            MouseArea {
                id: sobreFicha
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { ventana.pistas.ocultar(ficha); ficha.pulsada() }
                onContainsMouseChanged: containsMouse && ficha.pista.length > 0 ? ventana.pistas.mostrar(ficha, ficha.pista) : ventana.pistas.ocultar(ficha)
                Component.onDestruction: ventana.pistas.ocultar(ficha)
            }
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
        // Lo que vale para todas a la vez: cada campo y las etiquetas que se
        // repiten, con en cuántas está puesto.
        Flow {
            id: deTodas
            visible: raiz.revisando && !raiz.trabajando && raiz.propuestas.length > 1
            x: Math.round(raiz.f * 1.8)
            y: cabeza.y + cabeza.height + Math.round(raiz.f * 0.6)
            width: parent.width - x * 2
            height: visible ? implicitHeight : 0
            spacing: Math.round(raiz.f * 0.4)
            Repeater {
                model: deTodas.visible ? [{ k: "nombre", t: qsTr("nombres") }, { k: "nota", t: qsTr("notas") }, { k: "etiquetas", t: qsTr("etiquetas") }, { k: "carpeta", t: qsTr("carpetas") }]
                                             .filter(function (x) { return raiz.cuentas[x.k] !== undefined }) : []
                delegate: Ficha {
                    required property var modelData
                    readonly property var c: raiz.cuentas[modelData.k] || ({ hay: 0, puestos: 0 })
                    fuerte: true
                    texto: modelData.t + "  " + c.puestos + "/" + c.hay
                    puesta: c.puestos > 0
                    pista: puesta ? qsTr("quitarlo en todas") : qsTr("ponerlo en todas")
                    onPulsada: raiz.enTodas(modelData.k, "", !puesta)
                }
            }
            Item { visible: raiz.repetidas.length > 0; width: Math.round(raiz.f * 0.8); height: 1 }
            Repeater {
                model: deTodas.visible ? raiz.repetidas : []
                delegate: Ficha {
                    required property var modelData
                    texto: "#" + modelData.t + "  " + modelData.puestos + "/" + modelData.hay
                    puesta: modelData.puestos > 0
                    pista: puesta ? qsTr("quitarla de todas") : qsTr("ponerla en todas")
                    onPulsada: raiz.enTodas("etiquetas", modelData.t, !puesta)
                }
            }
        }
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
            anchors.topMargin: Math.round(raiz.f * 2) + (deTodas.height > 0 ? deTodas.height + Math.round(raiz.f * 0.6) : 0)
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
                readonly property string clave: modelData.id
                readonly property bool no: raiz.fuera[clave] === true
                readonly property bool hecha: raiz.hechas[clave] === true
                readonly property bool mal: modelData.error !== undefined
                readonly property bool mirandose: raiz.repitiendo[clave] === true
                width: revision.width
                height: Math.max(foto.height, datos.height)
                Image {
                    id: foto
                    width: Math.round(raiz.f * 9)
                    height: Math.round(raiz.f * 7)
                    source: fila.e.previa.length > 0 ? nucleo.urlDeRuta(fila.e.previa) : ""
                    sourceSize.width: 300
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    opacity: fila.no || fila.hecha ? 0.4 : 1
                }
                Escaner {
                    anchors.centerIn: foto
                    width: foto.paintedWidth
                    height: foto.paintedHeight
                    fuente: foto
                    enMarcha: fila.mirandose
                }
                Column {
                    id: datos
                    anchors { left: foto.right; leftMargin: Math.round(raiz.f * 1.2); right: mandos.left; rightMargin: Math.round(raiz.f * 1) }
                    spacing: Math.round(raiz.f * 0.6)
                    enabled: !fila.hecha && !fila.mirandose
                    opacity: fila.no || fila.hecha ? 0.45 : 1
                    // Un texto propuesto: su casilla y él mismo, que se corrige
                    // escribiendo encima.
                    component Escrito: Item {
                        id: escrito
                        property string campo: ""
                        property bool titular: false
                        readonly property bool quitado: fila.no || raiz.fuera[fila.clave + ":" + campo] === true
                        visible: fila.modelData[campo] !== undefined
                        width: datos.width
                        height: visible ? Math.max(casilla.height, letra.height) : 0
                        Marca {
                            id: casilla
                            width: Math.round(raiz.f * 1.8)
                            puesta: !escrito.quitado
                            onPulsada: raiz.conmutar(fila.clave, escrito.campo)
                        }
                        TextEdit {
                            id: letra
                            anchors { left: casilla.right; right: parent.right }
                            y: Math.round((casilla.height - raiz.f * 1.25) / 2)
                            wrapMode: TextEdit.Wrap
                            textFormat: TextEdit.PlainText
                            text: raiz.valor(fila.modelData, escrito.campo) || ""
                            readOnly: escrito.quitado
                            selectByMouse: true
                            color: escrito.quitado ? tema.textoTenue : tema.texto
                            selectionColor: tema.seleccion
                            selectedTextColor: tema.fondo
                            font.pixelSize: raiz.f
                            font.weight: escrito.titular ? Font.DemiBold : Font.Normal
                            font.strikeout: escrito.quitado
                            onActiveFocusChanged: if (!activeFocus) guardar()
                            Component.onDestruction: if (activeFocus) guardar()
                            function guardar() {
                                const t = text.replace(/\s+/g, " ").trim()
                                if (!escrito.visible || t === (raiz.valor(fila.modelData, escrito.campo) || "")) return
                                raiz.retocar(fila.clave, escrito.campo, t)
                            }
                            Keys.onReturnPressed: raiz.forceActiveFocus()
                            Keys.onEscapePressed: { text = raiz.valor(fila.modelData, escrito.campo) || ""; raiz.forceActiveFocus() }
                            Rectangle {
                                anchors { left: parent.left; right: parent.right; top: parent.bottom; topMargin: 2 }
                                height: 1
                                color: tema.seleccion
                                visible: letra.activeFocus
                            }
                        }
                    }
                    Text {
                        width: parent.width
                        elide: Text.ElideMiddle
                        textFormat: Text.PlainText
                        text: fila.modelData.nombre === undefined ? fila.e.nombre : qsTr("ahora «%1»").arg(fila.e.nombre)
                        color: tema.textoTenue
                        font.pixelSize: Math.round(raiz.f * 0.9)
                    }
                    Text {
                        visible: text.length > 0
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: fila.modelData.error || ""
                        color: tema.seleccion
                        font.pixelSize: raiz.f
                    }
                    Escrito { campo: "nombre"; titular: true }
                    Escrito { campo: "nota" }
                    Flow {
                        width: parent.width
                        spacing: Math.round(raiz.f * 0.4)
                        visible: !fila.mal
                        Repeater {
                            model: raiz.valor(fila.modelData, "etiquetas") || []
                            delegate: Ficha {
                                required property string modelData
                                texto: "#" + modelData
                                puesta: !fila.no && raiz.fuera[fila.clave + ":etiquetas"] !== true && raiz.fuera[fila.clave + ":etiquetas:" + modelData] !== true
                                onPulsada: raiz.conmutar(fila.clave, "etiquetas:" + modelData)
                            }
                        }
                        Ficha {
                            visible: fila.modelData.carpeta !== undefined
                            texto: fila.modelData.carpeta ? qsTr("a la carpeta «%1»").arg(ventana.nombreDeCarpeta(fila.modelData.carpeta)) : ""
                            puesta: !fila.no && raiz.fuera[fila.clave + ":carpeta"] !== true
                            onPulsada: raiz.conmutar(fila.clave, "carpeta")
                        }
                        // Una que la IA no ha visto.
                        Rectangle {
                            width: Math.round(raiz.f * 8)
                            height: Math.round(raiz.f * 1.9)
                            radius: Math.round(raiz.f * 0.5)
                            color: "transparent"
                            border.width: 1
                            border.color: otra.activeFocus ? tema.seleccion : tema.borde
                            TextInput {
                                id: otra
                                anchors.fill: parent
                                anchors.leftMargin: Math.round(raiz.f * 0.7)
                                anchors.rightMargin: anchors.leftMargin
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                color: tema.texto
                                selectionColor: tema.seleccion
                                selectedTextColor: tema.fondo
                                font.pixelSize: Math.round(raiz.f * 0.95)
                                onAccepted: { const t = text; text = ""; raiz.anadirEtiqueta(fila.modelData, t) }
                                Keys.onEscapePressed: { text = ""; raiz.forceActiveFocus() }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: otra.text.length === 0
                                    text: qsTr("+ etiqueta")
                                    color: tema.textoTenue
                                    font.pixelSize: otra.font.pixelSize
                                }
                            }
                        }
                    }
                }
                Row {
                    id: mandos
                    anchors { right: parent.right; top: parent.top }
                    spacing: Math.round(raiz.f * 0.3)
                    BotonIcono {
                        centrado: false
                        visible: !fila.hecha
                        enabled: !fila.mirandose && !raiz.trabajando
                        icono: "repetir"
                        pista: qsTr("que la vuelva a mirar")
                        onPulsado: raiz.otraVez(fila.modelData)
                    }
                    BotonIcono {
                        centrado: false
                        visible: !fila.hecha && !fila.mal
                        icono: fila.no ? "mas" : "cerrar"
                        pista: fila.no ? qsTr("ponerla") : qsTr("dejarla como está")
                        onPulsado: raiz.quitar(fila.clave)
                    }
                    BotonIcono {
                        centrado: false
                        visible: !fila.mal
                        enabled: !fila.hecha && !fila.mirandose && raiz.loDe(fila.modelData) !== null
                        opacity: enabled || fila.hecha ? 1 : 0.4
                        icono: "hecho"
                        activo: fila.hecha
                        pista: fila.hecha ? qsTr("aplicada") : qsTr("aplicar solo esta")
                        onPulsado: {
                            // Lo que se estaba escribiendo se guarda al perder
                            // el foco, y un botón no lo quita.
                            const p = fila.modelData
                            raiz.forceActiveFocus()
                            raiz.aplicarUna(p)
                        }
                    }
                }
            }
        }

        Row {
            id: pie
            anchors { right: parent.right; bottom: parent.bottom; margins: Math.round(raiz.f * 1.8) }
            height: Math.round(raiz.f * 2.4)
            spacing: Math.round(raiz.f * 0.6)
            Boton {
                visible: raiz.revisando && !raiz.trabajando && raiz.propuestas.length > 1
                texto: raiz.validas.length > 0 ? qsTr("quitar todo") : qsTr("ponerlo todo")
                onPulsado: raiz.validas.length > 0 ? raiz.quitarTodo() : raiz.ponerTodo()
            }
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
                onPulsado: { raiz.forceActiveFocus(); raiz.aplicar() }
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
