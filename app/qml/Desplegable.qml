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
//                  para poner varias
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
    /// Dónde se pidió. El cuadro se coloca con bindings y no a mano porque su
    /// alto se sabe un instante después de poner las opciones.
    property real pedidoX: 0
    property real pedidoY: 0
    /// Lo que se pulsó para abrirlo, en coordenadas del menú. Con vidrio
    /// líquido el menú brota de ahí: sale de su botón estirándose por un
    /// cuello de gel y se queda unido a él mientras está abierto.
    property rect ancla: Qt.rect(0, 0, 0, 0)
    readonly property bool conGota: tema.liquido && ancla.width > 0 && cuadro.y > ancla.y
    /// 0 recién pulsado, 1 abierto del todo (con un pequeño rebote).
    property real brote: 1

    NumberAnimation {
        id: brotar
        target: menu; property: "brote"
        from: 0; to: 1; duration: 460
        easing.type: Easing.OutBack; easing.overshoot: 1.1
    }

    // Al cerrar, el camino de vuelta, más corto que el de ida: con vidrio
    // líquido el cuadro se recoge en el botón del que salió; sin él se
    // desvanece subiendo un poco.
    SequentialAnimation {
        id: recoger
        ParallelAnimation {
            NumberAnimation {
                target: menu; property: "brote"
                to: menu.conGota ? 0 : menu.brote; duration: menu.conGota ? 210 : 0
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                target: menu; property: "opacity"
                to: menu.conGota ? 1 : 0; duration: menu.conGota ? 210 : 150
                easing.type: Easing.OutQuad
            }
        }
        ScriptAction { script: { menu.visible = false; menu.opacity = 1; menu.brote = 1 } }
    }

    function abrir(anclaje, def) {
        const p = anclaje.mapToItem(menu, 0, 0)
        abrirEn(p.x, p.y + anclaje.height + tema.hueco * 0.4, def)
        ancla = Qt.rect(p.x, p.y, anclaje.width, anclaje.height)
        if (conGota) brotar.restart()
    }

    /// Abre con la esquina de arriba a la izquierda en (px, py), en
    /// coordenadas de la ventana. Si no cabe debajo, sube; si no cabe a la
    /// derecha, se va a la izquierda: un menú al que hay que mover la ventana
    /// para leerlo no es un menú.
    function abrirEn(px, py, def) {
        recoger.stop()
        opacity = 1
        modo = def.modo || "lista"
        opciones = def.opciones || []
        actual = def.actual || ""
        pista = def.pista || ""
        titulo = def.titulo || ""
        alElegir = def.alElegir || null
        pedidoX = px
        pedidoY = py
        ancla = Qt.rect(0, 0, 0, 0)
        brote = 1
        visible = true
        abierto = true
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
        brotar.stop()
        recoger.restart()
    }

    function elegir(valor) {
        const f = alElegir
        cerrar()
        if (f) f(valor)
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: menu.cerrar()
    }

    // El vidrio que brota: el cuadro del menú fundido con el botón del que
    // sale. Crece hacia abajo desde el botón; lo de dentro aparece al final.
    Cristal {
        parte: "sombra"
        visible: menu.conGota
        opacity: Math.min(1, menu.brote)
        altura: 1.4
        x: cuadro.x; y: cuadro.y; width: cuadro.width; height: cuadro.height * Math.min(1, menu.brote)
    }
    Vidrio {
        id: brotado
        visible: menu.conGota
        readonly property real orilla: tema.hueco
        x: Math.min(menu.ancla.x, cuadro.x) - orilla
        y: menu.ancla.y - orilla
        width: Math.max(menu.ancla.x + menu.ancla.width, cuadro.x + cuadro.width) - x + orilla
        height: cuadro.y + cuadro.height - y + orilla * 2
        fuente: visible ? ventana.fondoCristal : null
        tinte: tema.vidrioDenso
        escarcha: tema.fuente * 1.6
        radio: cuadro.radius
        caja: Qt.rect(cuadro.x - x, cuadro.y - y, cuadro.width,
                      Math.max(1, cuadro.height * menu.brote))
        gota: Qt.rect(menu.ancla.x - x, menu.ancla.y - y, menu.ancla.width, menu.ancla.height)
        radioGota: menu.ancla.height / 2
        blanduraGota: tema.fuente * 1.3
        gotaClara: 1
    }

    Rectangle {
        id: cuadro
        // Brotando, lo de dentro llega al final, cuando ya tiene sitio.
        opacity: menu.conGota ? Math.max(0, Math.min(1, (menu.brote - 0.55) / 0.35)) : 1
        Cristal {
            visible: !menu.conGota
            anchors.fill: parent
            radio: parent.radius
            relleno: tema.panel
            marco: true
            altura: 1.4
            entrada: true
            desde: Item.Top
        }
        x: Math.max(tema.hueco, Math.min(menu.pedidoX, menu.width - width - tema.hueco))
        y: menu.pedidoY + height + tema.hueco <= menu.height
           ? menu.pedidoY : Math.max(tema.hueco, menu.height - height - tema.hueco)
        // Ancho fijo: atarlo al de las filas, que se atan al suyo, era un bucle
        // de maquetación. Cabe lo más largo que hay («vigilar una carpeta del
        // disco…» con su atajo).
        width: menu.modo === "lista" ? tema.fuente * 21 : tema.fuente * 20
        height: contenido.height + tema.hueco
        radius: tema.radio
        // El relleno, el filo y la sombra los pone el cristal de dentro.
        color: "transparent"
        border.color: tema.borde
        border.width: 0

        MouseArea { anchors.fill: parent }

        Column {
            id: contenido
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
                        readonly property bool puesta: !raya && (modelData.valor || "") === menu.actual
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
                            Behavior on opacity { NumberAnimation { duration: 90 } }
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
                                color: op.puesta ? tema.seleccion : tema.texto
                                font.pixelSize: tema.fuente
                            }
                        }
                        Text {
                            visible: !op.raya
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
                            onClicked: menu.elegir(op.modelData.valor)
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
                            Behavior on scale { NumberAnimation { duration: 80 } }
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
                            if (fs.length > 0) ventana.filtrarEtiqueta(fs[0].nombre, 1)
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
                        readonly property int estado: Consulta.estadoEtiqueta(ventana.textoBusqueda,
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
                            Behavior on opacity { NumberAnimation { duration: 90 } }
                        }

                        // Clic en el nombre: dentro, o quitar si ya lo estaba.
                        MouseArea {
                            id: sobreE
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ventana.filtrarEtiqueta(filaE.modelData.nombre,
                                                               filaE.estado === 1 ? 0 : 1)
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
                        Row {
                            id: botonesE
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.right: parent.right
                            anchors.rightMargin: tema.hueco * 0.6
                            spacing: tema.hueco * 0.3
                            Repeater {
                                model: [
                                    { estado: 1, marca: "✓", pista: qsTr("filtrar por esta") },
                                    { estado: -1, marca: "⊘", pista: qsTr("dejar fuera esta") }
                                ]
                                delegate: Rectangle {
                                    id: interruptorE
                                    required property var modelData
                                    readonly property bool puesto: filaE.estado === modelData.estado
                                    width: Math.round(tema.fuente * 1.7)
                                    height: width
                                    radius: tema.radio
                                    color: puesto ? tema.seleccion : "transparent"
                                    border.color: puesto ? tema.seleccion
                                                : sobreI.containsMouse ? tema.textoTenue : tema.borde
                                    border.width: 1
                                    Component.onDestruction: ventana.pistas.ocultar(interruptorE)
                                    Text {
                                        anchors.centerIn: parent
                                        text: interruptorE.modelData.marca
                                        color: interruptorE.puesto ? tema.fondo : tema.textoTenue
                                        font.pixelSize: tema.fuente * 0.9
                                    }
                                    MouseArea {
                                        id: sobreI
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onContainsMouseChanged: containsMouse
                                            ? ventana.pistas.mostrar(interruptorE, interruptorE.modelData.pista)
                                            : ventana.pistas.ocultar(interruptorE)
                                        onClicked: ventana.filtrarEtiqueta(filaE.modelData.nombre,
                                            interruptorE.puesto ? 0 : interruptorE.modelData.estado)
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
                    text: qsTr("✓ filtra por ella · ⊘ la deja fuera · otro clic la quita")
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
}
