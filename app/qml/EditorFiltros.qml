// El editor de filtros: condiciones en filas y grupos de «y» y de «o», unos
// dentro de otros, para lo que los botones de la barra no saben decir.
//
// Es otra manera de escribir la línea del buscador (arbol.js): la lee al
// abrirse y la reescribe con cada cambio, y la galería se actualiza detrás.
// Mientras está abierto manda el árbol, que guarda también las filas a medias.
import QtQuick
import "arbol.js" as Arbol
import "textos.js" as Textos

Item {
    id: raiz
    anchors.fill: parent
    visible: abierto || opacity > 0
    enabled: abierto
    opacity: abierto ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo; easing.type: Easing.OutQuad } }

    property bool abierto: false
    /// Lo de la línea que no son condiciones: el orden, el color…
    property string resto: ""
    property var arbol: ({ y: true, hijos: [] })
    /// El árbol aplanado. Solo se rehace al cambiar de forma: teclear en una
    /// fila no la vuelve a montar, que se perdería el cursor.
    property var filas: []
    /// Las mismas filas, para que cada una coja de aquí su nodo: lo que llega
    /// por el modelo del `Repeater` es una copia, y cambiarla no cambia nada.
    readonly property var nodos: ({ lista: [] })
    function montar() {
        nodos.lista = Arbol.filas(arbol)
        filas = nodos.lista
    }

    readonly property real altoPieza: Math.round(tema.fuente * 2.1)
    readonly property real sangria: Math.round(tema.fuente * 1.5)

    readonly property var nombres: ({
        "etiqueta": qsTr("etiqueta"), "tipo": qsTr("tipo"), "texto": qsTr("texto"),
        "estrellas": qsTr("estrellas"), "fecha": qsTr("importado"), "orientacion": qsTr("forma"),
        "ext": qsTr("extensión"), "ancho": qsTr("ancho"), "alto": qsTr("alto"), "peso": qsTr("peso"),
        "etiquetado": qsTr("tiene etiquetas"), "adulto": qsTr("marcado +18")
    })
    readonly property var iconos: ({
        "etiqueta": "etiqueta", "tipo": "carpeta", "texto": "buscar", "estrellas": "estrella",
        "fecha": "fecha", "orientacion": "forma", "ext": "copiar", "ancho": "pantalla", "alto": "pantalla",
        "peso": "info", "etiquetado": "etiqueta", "adulto": "escudo"
    })
    readonly property var familias: ({
        "imagen": qsTr("imágenes"), "video": qsTr("vídeos"), "audio": qsTr("audio"), "modelo": qsTr("3D"),
        "documento": qsTr("documentos"), "tipografia": qsTr("fuentes"), "raw": "RAW",
        "web": qsTr("páginas web"), "lienzo": qsTr("lienzos")
    })
    readonly property var valores: ({
        "estrellas": [["0", "0"], ["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"]],
        "fecha": [["hoy", qsTr("hoy")], ["ayer", qsTr("ayer")], ["7d", qsTr("7 días")],
                  ["30d", qsTr("30 días")], ["año", qsTr("este año")]],
        "orientacion": [["apaisada", qsTr("apaisada")], ["vertical", qsTr("vertical")], ["cuadrada", qsTr("cuadrada")]],
        "etiquetado": [["si", qsTr("sí")], ["no", qsTr("no")]],
        "adulto": [["si", qsTr("sí")], ["no", qsTr("no")]]
    })

    function nombreOp(campo, op) {
        switch (op) {
        case "alguna": return qsTr("alguna de")
        case "todas": return qsTr("todas")
        case "ninguna": return qsTr("ninguna de")
        case "contiene": return qsTr("contiene")
        case "no": return campo === "texto" ? qsTr("no contiene") : qsTr("no es")
        case ">=": return campo === "fecha" ? qsTr("desde") : "≥"
        case "<=": return campo === "fecha" ? qsTr("hasta") : "≤"
        case "=": return campo === "fecha" ? qsTr("en la fecha") : "="
        }
        return campo === "fecha" ? qsTr("hace poco") : qsTr("es")
    }
    function nombreValor(c, v) {
        if (c.campo === "tipo") return familias[v] || v
        const vs = valores[c.campo] || []
        for (let i = 0; i < vs.length; i++) if (vs[i][0] === v) return vs[i][1]
        return v
    }
    function pistaDe(c) {
        switch (c.campo) {
        case "fecha": return qsTr("2026-10 o 2026-10-31")
        case "peso": return qsTr("500k, 10mb…")
        case "ext": return "png, jpg"
        case "ancho":
        case "alto": return qsTr("píxeles")
        }
        return qsTr("nombre, nota…")
    }
    /// Si el valor se elige de una lista, y no se escribe.
    function deLista(c) {
        return c.campo === "fecha" ? c.op === "es" : valores[c.campo] !== undefined
    }

    function abrir() {
        const l = Arbol.leer(ventana.textoBusqueda)
        resto = l.resto
        arbol = l.raiz
        montar()
        lienzo.contentY = 0
        abierto = true
        // Quitarle el teclado a la caja del buscador, que si no se escribe en ella.
        tarjeta.forceActiveFocus()
    }
    function cerrar() {
        if (!abierto) return
        if (espera.running) aplicar()
        abierto = false
        // Un campo escondido con el foco apaga los atajos de la ventana.
        tarjeta.forceActiveFocus()
        tarjeta.focus = false
    }

    function aplicar() {
        espera.stop()
        const t = Arbol.escribir(resto, arbol)
        if (t !== ventana.textoBusqueda.trim()) ventana.ponerLinea(t)
    }
    /// Ha cambiado la forma del árbol, o lo que enseña una fila.
    function cambio() {
        montar()
        aplicar()
    }
    Timer { id: espera; interval: 250; onTriggered: raiz.aplicar() }

    /// Quita una fila, y el grupo que se quede vacío con ella.
    function quitar(nodo, padre) {
        padre.hijos.splice(padre.hijos.indexOf(nodo), 1)
        if (padre.hijos.length === 0 && padre !== arbol) {
            const f = nodos.lista.find(function (x) { return x.nodo === padre })
            quitar(padre, f.padre)
            return
        }
        cambio()
    }

    /// La condición cuyo valor se pide en cuanto esté su fila: se elige el
    /// campo y lo siguiente ya está abierto, sin ir a buscarlo.
    property var porPedir: null
    signal pedirValor(var c)
    Timer {
        id: pedir
        interval: 40
        onTriggered: {
            const c = raiz.porPedir
            raiz.porPedir = null
            if (c && raiz.abierto) raiz.pedirValor(c)
        }
    }
    function pedirDe(c) {
        porPedir = c
        pedir.restart()
    }
    /// Añadir una condición: primero de qué, y después su valor.
    function anadirCondicion(boton, nodo) {
        menuCampos(boton, "", function (campo) {
            const c = Arbol.nueva(campo)
            nodo.hijos.push(c)
            raiz.cambio()
            raiz.pedirDe(c)
        })
    }
    function anadirGrupo(boton, nodo) {
        menuCampos(boton, "", function (campo) {
            const c = Arbol.nueva(campo)
            // Nace al revés que el suyo: uno igual dentro de otro no cambia nada.
            nodo.hijos.push({ y: !nodo.y, hijos: [c] })
            raiz.cambio()
            raiz.pedirDe(c)
        })
    }
    function cambiarCampo(c, campo) {
        if (campo === c.campo) return
        const n = Arbol.nueva(campo)
        delete c.valor
        delete c.valores
        for (const k in n) c[k] = n[k]
        cambio()
        pedirDe(c)
    }
    function cambiarOp(c, op) {
        // «hace poco» se elige y las demás fechas se escriben: no valen unas por otras.
        if (c.campo === "fecha" && (op === "es") !== (c.op === "es")) c.valor = ""
        c.op = op
        cambio()
        if (c.valor === "") pedirDe(c)
    }

    /// Un menú bajo un botón. Va por el sitio y no colgado de él: elegir
    /// rehace las filas y el botón deja de existir.
    function menu(boton, def) {
        const p = boton.mapToItem(null, 0, boton.height + tema.fuente * 0.3)
        ventana.abrirDesplegableEn(p.x, p.y, def)
    }
    function menuCampos(boton, actual, alElegir) {
        menu(boton, {
            opciones: Arbol.CAMPOS.map(function (k) { return { texto: raiz.nombres[k], valor: k, icono: raiz.iconos[k] } }),
            actual: actual,
            alElegir: alElegir
        })
    }
    function elegirCampo(boton, c) {
        menuCampos(boton, c.campo, function (v) { raiz.cambiarCampo(c, v) })
    }
    /// Con dos comparaciones, un clic pasa a la otra; con más, se elige.
    function elegirOp(boton, c) {
        const ops = Arbol.OPS[c.campo]
        if (ops.length < 3) {
            if (ops.length === 2) cambiarOp(c, ops[1 - ops.indexOf(c.op)])
            return
        }
        menu(boton, {
            opciones: Arbol.OPS[c.campo].map(function (o) { return { texto: raiz.nombreOp(c.campo, o), valor: o } }),
            actual: c.op,
            alElegir: function (v) { raiz.cambiarOp(c, v) }
        })
    }
    function elegirValor(boton, c) {
        menu(boton, {
            opciones: valores[c.campo].map(function (v) { return { texto: v[1], valor: v[0] } }),
            actual: c.valor,
            alElegir: function (v) { c.valor = v; raiz.cambio() }
        })
    }
    function anadirValor(boton, c) {
        if (c.campo === "etiqueta") {
            menu(boton, {
                modo: "etiquetas",
                elegidas: c.valores,
                alElegir: function (vs) { c.valores = vs; raiz.cambio() }
            })
            return
        }
        menu(boton, {
            opciones: Arbol.FAMILIAS.map(function (f) { return { texto: raiz.familias[f], valor: f } }),
            soloDentro: true,
            // Leer `filas` hace que las marcas se repinten a cada cambio.
            estadoDe: function (v) { return raiz.filas && c.valores.indexOf(v) >= 0 ? 1 : 0 },
            alMarcar: function (v, estado) {
                c.valores = c.valores.filter(function (x) { return x !== v }).concat(estado === 1 ? [v] : [])
                raiz.cambio()
            }
        })
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: raiz.cerrar()
        onWheel: function (r) { r.accepted = true }
    }

    Rectangle {
        id: tarjeta
        Cristal {
            anchors.fill: parent
            radio: parent.radius
            relleno: tema.panel
            marco: true
            altura: 2
            entrada: true
            desde: Item.Top
        }
        // Arriba y sin oscurecer lo de detrás: lo que se mira al filtrar es la
        // galería cambiando.
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(Math.min(tema.fuente * 7.5, parent.height * 0.12))
        width: Math.min(tema.fuente * 56, raiz.width * 0.94)
        height: contenido.height + tema.margen * 2
        radius: Math.max(tema.radio, tema.radioPanel)
        color: "transparent"
        Keys.onEscapePressed: raiz.cerrar()

        MouseArea { anchors.fill: parent; onClicked: tarjeta.forceActiveFocus() }

        Column {
            id: contenido
            anchors.centerIn: parent
            width: parent.width - tema.margen * 2
            spacing: tema.hueco

            Item {
                width: parent.width
                height: raiz.altoPieza
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("editar filtros")
                    color: tema.texto
                    font.pixelSize: tema.fuente * 1.15
                    font.weight: Font.DemiBold
                }
                BotonIcono {
                    anchors.right: parent.right
                    icono: "cerrar"
                    pista: qsTr("cerrar (Esc)")
                    onPulsado: raiz.cerrar()
                }
            }

            Flickable {
                id: lienzo
                width: parent.width
                height: Math.min(lista.height, raiz.height - tarjeta.y - tema.fuente * 11)
                contentHeight: lista.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: lista
                    width: parent.width
                    Repeater {
                        model: raiz.filas
                        delegate: Item {
                            id: fila
                            required property var modelData
                            required property int index
                            readonly property var nodo: raiz.nodos.lista[index].nodo
                            readonly property var padre: raiz.nodos.lista[index].padre
                            width: lista.width
                            height: pieza.height + tema.hueco * 0.7

                            // Una raya por cada grupo en el que se está dentro.
                            Repeater {
                                model: fila.modelData.hondo
                                delegate: Rectangle {
                                    required property int index
                                    x: Math.round((index + 0.5) * raiz.sangria)
                                    width: 1
                                    height: fila.height
                                    color: tema.borde
                                }
                            }

                            Loader {
                                id: pieza
                                x: fila.modelData.hondo * raiz.sangria
                                width: parent.width - x
                                anchors.verticalCenter: parent.verticalCenter
                                sourceComponent: fila.modelData.que === "grupo" ? unGrupo
                                               : fila.modelData.que === "anadir" ? unAnadir : unaCondicion
                            }

                            // ------------------------------------------ grupo
                            Component {
                                id: unGrupo
                                Item {
                                    height: raiz.altoPieza
                                    Row {
                                        height: parent.height
                                        spacing: tema.hueco * 0.4
                                        Boton {
                                            texto: qsTr("y")
                                            activo: fila.nodo.y
                                            onPulsado: { fila.nodo.y = true; raiz.cambio() }
                                        }
                                        Boton {
                                            texto: qsTr("o")
                                            activo: !fila.nodo.y
                                            onPulsado: { fila.nodo.y = false; raiz.cambio() }
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            leftPadding: tema.hueco * 0.4
                                            text: fila.nodo.y ? qsTr("se cumplen todas") : qsTr("basta con una")
                                            color: tema.textoTenue
                                            font.pixelSize: tema.fuente * 0.9
                                        }
                                    }
                                    BotonIcono {
                                        anchors.right: parent.right
                                        visible: fila.padre !== null
                                        icono: "cerrar"
                                        pista: qsTr("quitar el grupo")
                                        onPulsado: raiz.quitar(fila.nodo, fila.padre)
                                    }
                                }
                            }

                            // ----------------------------------------- añadir
                            Component {
                                id: unAnadir
                                Row {
                                    height: raiz.altoPieza
                                    spacing: tema.hueco * 0.4
                                    Boton {
                                        id: masCondicion
                                        discreto: true
                                        icono: "mas"
                                        texto: qsTr("condición")
                                        onPulsado: raiz.anadirCondicion(masCondicion, fila.nodo)
                                    }
                                    Boton {
                                        id: masGrupo
                                        discreto: true
                                        icono: "mas"
                                        texto: qsTr("grupo")
                                        onPulsado: raiz.anadirGrupo(masGrupo, fila.nodo)
                                    }
                                }
                            }

                            // -------------------------------------- condición
                            Component {
                                id: unaCondicion
                                Item {
                                    id: cond
                                    readonly property var c: fila.nodo
                                    readonly property bool cruda: c.campo === "crudo"
                                    readonly property bool varios: c.valores !== undefined
                                    height: Math.max(raiz.altoPieza, valoresC.height)
                                    Connections {
                                        target: raiz
                                        function onPedirValor(c) {
                                            if (c !== cond.c) return
                                            // Que se vea, si la lista es larga.
                                            lienzo.contentY = Math.max(0, Math.min(lienzo.contentHeight - lienzo.height,
                                                Math.max(lienzo.contentY, fila.y + fila.height - lienzo.height)))
                                            if (cond.varios) raiz.anadirValor(masC, c)
                                            else if (raiz.deLista(c)) raiz.elegirValor(listaC, c)
                                            else escritoC.forceActiveFocus()
                                        }
                                    }

                                    Boton {
                                        id: campoC
                                        centrado: false
                                        visible: !cond.cruda
                                        width: Math.round(tema.fuente * 10)
                                        recortar: true
                                        texto: raiz.nombres[cond.c.campo] || ""
                                        onPulsado: raiz.elegirCampo(campoC, cond.c)
                                    }
                                    Boton {
                                        id: opC
                                        centrado: false
                                        visible: !cond.cruda
                                        anchors.left: campoC.right
                                        anchors.leftMargin: tema.hueco * 0.5
                                        width: Math.round(tema.fuente * 8)
                                        recortar: true
                                        texto: raiz.nombreOp(cond.c.campo, cond.c.op)
                                        onPulsado: raiz.elegirOp(opC, cond.c)
                                    }
                                    Flow {
                                        id: valoresC
                                        anchors.left: cond.cruda ? parent.left : opC.right
                                        anchors.leftMargin: cond.cruda ? 0 : tema.hueco * 0.5
                                        anchors.right: quitarC.left
                                        anchors.rightMargin: tema.hueco * 0.5
                                        spacing: tema.hueco * 0.4

                                        Repeater {
                                            model: cond.varios ? cond.c.valores : []
                                            delegate: Boton {
                                                required property string modelData
                                                centrado: false
                                                activo: true
                                                texto: raiz.nombreValor(cond.c, modelData) + "  ×"
                                                pista: qsTr("quitar")
                                                onPulsado: {
                                                    const v = modelData
                                                    cond.c.valores = cond.c.valores.filter(function (x) { return x !== v })
                                                    raiz.cambio()
                                                }
                                            }
                                        }
                                        Boton {
                                            id: masC
                                            centrado: false
                                            visible: cond.varios
                                            icono: "mas"
                                            texto: !cond.varios || cond.c.valores.length > 0 ? "" : qsTr("elegir…")
                                            onPulsado: raiz.anadirValor(masC, cond.c)
                                        }
                                        Boton {
                                            id: listaC
                                            centrado: false
                                            visible: !cond.varios && !cond.cruda && raiz.deLista(cond.c)
                                            activo: visible && cond.c.valor.length > 0
                                            texto: !visible ? "" : activo ? raiz.nombreValor(cond.c, cond.c.valor) : qsTr("elegir…")
                                            onPulsado: raiz.elegirValor(listaC, cond.c)
                                        }
                                        Rectangle {
                                            visible: !cond.varios && !listaC.visible
                                            width: valoresC.width
                                            height: raiz.altoPieza
                                            radius: tema.radio
                                            color: tema.fondo
                                            border.width: 1
                                            border.color: escritoC.activeFocus ? tema.seleccion : tema.borde
                                            TextInput {
                                                id: escritoC
                                                anchors.fill: parent
                                                anchors.leftMargin: tema.hueco * 0.6
                                                anchors.rightMargin: avisoC.visible ? avisoC.width + tema.hueco : tema.hueco * 0.6
                                                verticalAlignment: TextInput.AlignVCenter
                                                clip: true
                                                color: tema.texto
                                                selectionColor: tema.seleccion
                                                selectedTextColor: tema.fondo
                                                font.pixelSize: tema.fuente
                                                property bool vale: true
                                                Component.onCompleted: {
                                                    if (cond.varios) return
                                                    text = cond.c.valor
                                                    vale = cond.cruda || Arbol.vale(cond.c)
                                                }
                                                onTextEdited: {
                                                    cond.c.valor = text
                                                    vale = cond.cruda || Arbol.vale(cond.c)
                                                    espera.restart()
                                                }
                                                onAccepted: raiz.aplicar()
                                                Keys.onEscapePressed: raiz.cerrar()
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    visible: escritoC.text.length === 0
                                                    text: raiz.pistaDe(cond.c)
                                                    color: tema.textoTenue
                                                    font: escritoC.font
                                                }
                                            }
                                            Text {
                                                id: avisoC
                                                visible: !escritoC.vale
                                                anchors.right: parent.right
                                                anchors.rightMargin: tema.hueco * 0.6
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: raiz.pistaDe(cond.c)
                                                color: tema.textoTenue
                                                font.pixelSize: tema.fuente * 0.85
                                            }
                                        }
                                    }
                                    BotonIcono {
                                        id: quitarC
                                        anchors.right: parent.right
                                        centrado: false
                                        y: Math.round((raiz.altoPieza - height) / 2)
                                        icono: "cerrar"
                                        pista: qsTr("quitar la condición")
                                        onPulsado: raiz.quitar(fila.nodo, fila.padre)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: raiz.altoPieza
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Textos.elementos(modelo.total)
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente * 0.95
                }
                Row {
                    anchors.right: parent.right
                    height: parent.height
                    spacing: tema.hueco * 0.6
                    Boton {
                        texto: qsTr("quitar todo")
                        onPulsado: {
                            raiz.arbol = { y: true, hijos: [] }
                            raiz.cambio()
                        }
                    }
                    Boton {
                        principal: true
                        texto: qsTr("listo")
                        onPulsado: raiz.cerrar()
                    }
                }
            }
        }
    }
}
