// Las etiquetas de lo que hay elegido: fichas que se quitan y un campo que
// autocompleta.
//
// Funciona igual con uno que con mil elementos. Con varios, la ficha dice
// cuántos la llevan, para que quitar una etiqueta no sea a ciegas.
import QtQuick

Column {
    id: raiz
    spacing: tema.hueco * 0.5

    /// Las etiquetas del elemento en foco.
    property var lista: []
    /// Cuántos elementos hay elegidos, para saber si se está editando en lote.
    property int cuantos: 1
    /// Los elegidos, para pedir las sugerencias.
    property var ids: []

    // Las sugerencias se piden con un momento de calma: al pasar con las
    // flechas por la galería, los de paso no encargan nada. Y otra vez al
    // cambiar sus etiquetas, porque lo que va junto depende de ellas.
    onIdsChanged: { contar.restart(); pedir.restart() }
    onListaChanged: pedir.restart()
    Timer {
        id: pedir
        interval: 250
        onTriggered: nucleo.pedirSugerencias(raiz.ids)
    }
    // Cuántos llevan cada una. Va aparte y antes que las sugerencias porque es
    // una sola consulta. El respiro junta en una petición los avisos de un
    // lote, que llegan de uno en uno.
    Timer {
        id: contar
        interval: 60
        onTriggered: {
            raiz.contadas = raiz.queHay
            nucleo.pedirEtiquetasDe(raiz.ids)
        }
    }

    /// De qué selección es la cuenta pedida y de cuál la que ha llegado: con la
    /// de otra, un «5/3» estaría a la vista un momento en cada clic.
    property string contadas: ""
    property string llegadas: ""
    readonly property bool cuentaAlDia: llegadas === queHay
    /// Cuántos de los elegidos llevan cada etiqueta: `{nombre: n}`.
    readonly property var cuenta: {
        const c = ({})
        for (const e of nucleo.etiquetasElegidas) c[e.nombre] = e.n
        return c
    }
    /// Las fichas que se enseñan. Con uno, las suyas en su orden; con varios,
    /// las de todos, las más repetidas primero.
    readonly property var fichas: cuantos > 1
        ? nucleo.etiquetasElegidas.slice(0, tope).map(function (e) { return e.nombre })
        : lista
    /// Cuántas fichas caben con varios elegidos: mil elementos pueden sumar
    /// cientos de etiquetas, y el campo de añadir quedaría fuera de la vista.
    readonly property int tope: 40
    readonly property int sobran: cuantos > 1 ? Math.max(0, nucleo.etiquetasElegidas.length - tope) : 0

    /// Lo que se ha mandado poner o quitar y aún no se ve: `{etiqueta: número
    /// del comando}`, y 0 cuando ya acabó y solo falta la cuenta nueva. La
    /// ficha gira mientras tanto: con muchos elegidos tarda, y sin nada que lo
    /// diga parecía que el clic no había llegado.
    property var pendientes: ({})
    /// Con otra selección, lo pendiente de la anterior ya no se enseña. Se
    /// compara así y no con `onIdsChanged` porque rehacer la vista avisa de la
    /// selección aunque siga siendo la misma.
    /// Van todos los ids: con la cantidad y los extremos, cambiar uno de en
    /// medio por otro pasaba por la misma selección.
    readonly property string queHay: ids.join(" ")
    onQueHayChanged: pendientes = ({})

    function esperar(etiqueta, cmd) {
        if (!cmd) return
        const p = Object.assign({}, pendientes)
        p[etiqueta] = cmd
        pendientes = p
    }

    Connections {
        target: nucleo
        function onItemCambiado() { contar.restart() }
        function onVistaNueva() { contar.restart(); pedir.restart() }
        function onTerminado(numero, bien) {
            for (const t in raiz.pendientes) {
                if (raiz.pendientes[t] !== numero) continue
                const p = Object.assign({}, raiz.pendientes)
                if (bien) p[t] = 0
                else delete p[t]
                raiz.pendientes = p
                contar.restart()
                pedir.restart()
                return
            }
        }
        function onEtiquetasElegidasCambio() {
            raiz.llegadas = raiz.contadas
            const p = ({})
            for (const t in raiz.pendientes)
                if (raiz.pendientes[t] !== 0) p[t] = raiz.pendientes[t]
            raiz.pendientes = p
        }
    }

    readonly property var porqueNueva: ({
        "nombre": qsTr("etiqueta nueva, de su nombre"),
        "carpeta": qsTr("etiqueta nueva, de la carpeta de la que vino")
    })
    readonly property var porque: ({
        "nombre": qsTr("por su nombre"),
        "parecidas": qsTr("las parecidas la llevan"),
        "juntas": qsTr("suele ir con las que ya tiene"),
        "carpeta": qsTr("la llevan las de su carpeta"),
        "origen": qsTr("la llevan las de la misma web")
    })

    signal anadir(string etiqueta)
    signal quitar(string etiqueta)
    /// Pinchar una ficha busca por ella: es la forma más corta de llegar a
    /// «enséñame todo lo que tenga esto».
    signal buscar(string etiqueta)

    /// Si no queda nadie de lo elegido sin ella.
    function laLlevanTodos(etiqueta) {
        return cuantos > 0 && cuentaAlDia && cuenta[etiqueta] >= cuantos
    }

    function enfocar() {
        campo.forceActiveFocus()
    }

    /// Escribe en el campo como si se hubiera tecleado. La usa el guion, que
    /// es como se revisa esta parte sin una persona delante: poner `text` a
    /// secas no dispara `onTextEdited` y el desplegable no se abriría.
    function escribir(t) {
        campo.text = t
        campo.cursorPosition = t.length
        campo.forceActiveFocus()
        sugeridas.elegida = -1
        nucleo.pedirEtiquetas(t.trim())
    }

    // Con varios elegidos, lo que se hace va a todos. Decirlo es la diferencia
    // entre editar en lote y quitarle una etiqueta a nueve elementos sin querer.
    Text {
        width: raiz.width
        wrapMode: Text.Wrap
        visible: raiz.cuantos > 1
        text: qsTr("lo que hagas va a los %1").arg(raiz.cuantos)
        color: tema.textoTenue
        font.pixelSize: tema.fuente * 0.85
    }

    Flow {
        width: raiz.width
        spacing: tema.hueco * 0.5
        visible: raiz.fichas.length > 0

        Repeater {
            model: raiz.fichas
            delegate: Rectangle {
                id: ficha
                required property string modelData
                /// El color de su grupo (gestor de etiquetas), o "".
                readonly property string colorGrupo: nucleo.grupos.length >= 0
                                                     ? nucleo.colorDeEtiqueta(modelData) : ""
                readonly property bool pendiente: raiz.pendientes[modelData] !== undefined
                /// Con varios, cuántos la llevan; vacío si la llevan todos.
                readonly property string parte: raiz.cuantos > 1 && raiz.cuentaAlDia
                                                && raiz.cuenta[modelData] < raiz.cuantos
                                                ? raiz.cuenta[modelData] + "/" + raiz.cuantos : ""
                height: Math.round(tema.fuente * 1.7)
                width: nombre.implicitWidth + cruz.width + tema.hueco * 1.4
                       + (ficha.parte.length > 0 ? parte.implicitWidth + tema.hueco * 0.4 : 0)
                       + (colorGrupo.length > 0 ? punto.width + tema.hueco * 0.4 : 0)
                radius: height / 2
                color: fichaRaton.containsMouse ? tema.borde : tema.fondo
                border.color: colorGrupo.length > 0 ? colorGrupo : tema.borde
                border.width: 1

                Rectangle {
                    id: punto
                    visible: ficha.colorGrupo.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: tema.hueco * 0.6
                    width: tema.fuente * 0.55
                    height: width
                    radius: width / 2
                    color: ficha.colorGrupo.length > 0 ? ficha.colorGrupo : "transparent"
                }

                Text {
                    id: nombre
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: punto.visible ? punto.right : parent.left
                    anchors.leftMargin: punto.visible ? tema.hueco * 0.4 : tema.hueco * 0.7
                    text: ficha.modelData
                    color: tema.texto
                    font.pixelSize: tema.fuente * 0.9
                }
                Text {
                    id: parte
                    anchors.baseline: nombre.baseline
                    anchors.left: nombre.right
                    anchors.leftMargin: tema.hueco * 0.4
                    visible: ficha.parte.length > 0
                    text: ficha.parte
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente * 0.8
                }

                // Clic: filtrar por ella. Clic derecho: filtrar, dejar fuera
                // o quitarla del filtro.
                MouseArea {
                    id: fichaRaton
                    anchors.fill: parent
                    anchors.rightMargin: cruz.width
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: function (e) {
                        if (e.button === Qt.RightButton) {
                            const p = mapToItem(null, e.x, e.y)
                            ventana.menuEtiqueta(ficha.modelData, p.x, p.y)
                        } else {
                            raiz.buscar(ficha.modelData)
                        }
                    }
                }

                Item {
                    id: cruz
                    anchors.right: parent.right
                    height: parent.height
                    width: Math.round(tema.fuente * 1.3)

                    Rueda {
                        anchors.centerIn: parent
                        visible: ficha.pendiente
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !ficha.pendiente
                        text: "×"
                        color: cruzRaton.containsMouse ? tema.seleccion : tema.textoTenue
                        font.pixelSize: tema.fuente
                    }

                    MouseArea {
                        id: cruzRaton
                        anchors.fill: parent
                        // Recién cambiada la selección, las fichas son aún las
                        // de la anterior: quitar una se la quitaría a otros.
                        enabled: !ficha.pendiente && (raiz.cuantos === 1 || raiz.cuentaAlDia)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: raiz.quitar(ficha.modelData)
                    }
                }
            }
        }
    }

    Text {
        visible: raiz.sobran > 0
        text: qsTr("y %1 más").arg(raiz.sobran)
        color: tema.textoTenue
        font.pixelSize: tema.fuente * 0.85
    }

    // Sugeridas: un clic y se pone. Con borde de puntos en el tono tenue para
    // que no se confundan con las que ya tiene.
    Flow {
        width: raiz.width
        spacing: tema.hueco * 0.4
        visible: nucleo.sugerencias.some(function (s) { return !raiz.laLlevanTodos(s.etiqueta) })

        Text {
            height: Math.round(tema.fuente * 1.7)
            verticalAlignment: Text.AlignVCenter
            text: qsTr("sugeridas")
            color: tema.textoTenue
            font.pixelSize: tema.fuente * 0.85
        }
        Repeater {
            model: nucleo.sugerencias
            delegate: Rectangle {
                id: propuesta
                required property var modelData
                readonly property bool pendiente: raiz.pendientes[modelData.etiqueta] !== undefined
                // Se quita en cuanto la llevan todos, sin esperar a que lleguen
                // las sugerencias nuevas.
                visible: !raiz.laLlevanTodos(modelData.etiqueta)
                height: Math.round(tema.fuente * 1.7)
                width: texto.implicitWidth + tema.hueco * 1.4
                       + (pendiente ? girando.width + tema.hueco * 0.4 : 0)
                radius: height / 2
                color: propuestaRaton.containsMouse ? tema.borde : "transparent"
                border.color: propuestaRaton.containsMouse ? tema.seleccion : tema.borde
                border.width: 1
                opacity: pendiente ? 1 : 0.55 + 0.45 * propuesta.modelData.puntos
                Rueda {
                    id: girando
                    visible: propuesta.pendiente
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: tema.hueco * 0.7
                }
                Text {
                    id: texto
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: tema.hueco * 0.7
                    // Las nuevas en cursiva: ponerla la crea, y conviene verlo.
                    text: (propuesta.pendiente ? "" : "+ ") + propuesta.modelData.etiqueta
                    font.italic: propuesta.modelData.nueva === true
                    color: propuestaRaton.containsMouse ? tema.texto : tema.textoTenue
                    font.pixelSize: tema.fuente * 0.9
                }
                MouseArea {
                    id: propuestaRaton
                    anchors.fill: parent
                    enabled: !propuesta.pendiente
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: containsMouse
                        ? ventana.pistas.mostrar(propuesta, (propuesta.modelData.nueva
                                                               ? raiz.porqueNueva[propuesta.modelData.porque]
                                                               : raiz.porque[propuesta.modelData.porque]) || "")
                        : ventana.pistas.ocultar(propuesta)
                    onClicked: {
                        ventana.pistas.ocultar(propuesta)
                        raiz.anadir(propuesta.modelData.etiqueta)
                    }
                }
            }
        }
    }

    Rectangle {
        id: caja
        width: raiz.width
        height: Math.round(tema.fuente * 2)
        radius: tema.radio
        color: tema.fondo
        border.color: campo.activeFocus ? tema.seleccion : tema.borde
        border.width: 1

        TextInput {
            id: campo
            anchors.fill: parent
            anchors.leftMargin: tema.hueco * 0.8
            anchors.rightMargin: tema.hueco * 0.8
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: tema.texto
            selectionColor: tema.seleccion
            selectedTextColor: tema.fondo
            font.pixelSize: tema.fuente

            // Las sugerencias se piden al núcleo, no se filtran aquí: la lista
            // completa de etiquetas de una biblioteca grande no tiene por qué
            // caber en la ventana, y quien sabe ordenarlas por uso es el índice.
            onTextEdited: {
                // Nada preseleccionado a propósito: si la primera sugerencia
                // quedara marcada, escribir una etiqueta nueva que empieza
                // como otra que ya existe —«rótul» con «rótulo» dentro— sería
                // imposible, porque Intro pondría la de la lista. Las flechas
                // sí eligen; el teclado a secas escribe lo que escribe.
                sugeridas.elegida = -1
                nucleo.pedirEtiquetas(campo.text.trim())
            }
            onActiveFocusChanged: if (activeFocus) nucleo.pedirEtiquetas(campo.text.trim())

            onAccepted: raiz.aceptar()

            Keys.onDownPressed: sugeridas.mover(1)
            Keys.onUpPressed: sugeridas.mover(-1)
            Keys.onEscapePressed: { campo.text = ""; campo.focus = false }
            Keys.onTabPressed: function (evento) {
                // Tab completa con la primera sugerencia. Es lo que hace
                // cualquier consola y lo que la mano espera aquí.
                if (sugeridas.visible && sugeridas.model.length > 0) {
                    campo.text = sugeridas.model[Math.max(0, sugeridas.elegida)].nombre
                    campo.cursorPosition = campo.text.length
                    evento.accepted = true
                } else {
                    evento.accepted = false
                }
            }
        }

        Text {
            anchors.fill: campo
            anchors.leftMargin: campo.anchors.leftMargin
            verticalAlignment: Text.AlignVCenter
            visible: campo.text.length === 0 && !campo.activeFocus
            text: qsTr("añadir etiqueta…")
            color: tema.textoTenue
            font.pixelSize: tema.fuente
        }
    }

    function aceptar() {
        var t = campo.text.trim()
        // Si hay una sugerencia marcada con las flechas, manda esa: quien
        // baja con el teclado espera que Intro elija lo marcado.
        if (sugeridas.visible && sugeridas.elegida >= 0 && sugeridas.model.length > sugeridas.elegida) {
            t = sugeridas.model[sugeridas.elegida].nombre
        }
        if (t.length === 0) return
        // Varias de una vez separadas por comas: escribir «nocturno, asfalto»
        // y pulsar Intro es lo natural.
        var partes = t.split(",")
        for (var i = 0; i < partes.length; ++i) {
            var p = partes[i].trim()
            if (p.length > 0) raiz.anadir(p)
        }
        campo.text = ""
        sugeridas.elegida = -1
    }

    // El desplegable de sugerencias. Va dentro de la columna y no flotando por
    // encima porque el panel es estrecho: un menú flotante aquí taparía justo
    // las etiquetas que se están mirando.
    Column {
        id: sugeridas
        width: raiz.width
        spacing: 1
        property int elegida: -1
        property var model: nucleo.etiquetas
        visible: campo.activeFocus && model.length > 0

        function mover(d) {
            if (!visible) return
            elegida = Math.max(0, Math.min(model.length - 1, elegida + d))
        }

        Repeater {
            model: sugeridas.visible ? sugeridas.model.slice(0, 6) : []
            delegate: Rectangle {
                id: sug
                required property var modelData
                required property int index
                width: sugeridas.width
                height: Math.round(tema.fuente * 1.8)
                radius: tema.radio
                color: index === sugeridas.elegida || sugRaton.containsMouse
                       ? tema.borde : "transparent"

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: tema.hueco * 0.7
                    text: sug.modelData.nombre
                    color: tema.texto
                    font.pixelSize: tema.fuente * 0.95
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: tema.hueco * 0.7
                    text: sug.modelData.n
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente * 0.85
                }

                MouseArea {
                    id: sugRaton
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        raiz.anadir(sug.modelData.nombre)
                        campo.text = ""
                        sugeridas.elegida = -1
                    }
                }
            }
        }
    }
}
