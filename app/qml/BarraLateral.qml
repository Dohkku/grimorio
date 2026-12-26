// La barra lateral: la biblioteca, las vistas fijas, las carpetas dinámicas
// y el árbol de carpetas, con el peso de la biblioteca al pie.
//
// Una carpeta aquí es una etiqueta con jerarquía, no un sitio donde vive el
// archivo: un elemento puede estar en varias. Pero arrastrar de una carpeta a
// otra **mueve**, porque eso es lo que quiere decir quien arrastra.
//
// De arriba abajo:
//
//   * el nombre de la biblioteca, que es también la puerta a las demás. Vive
//     aquí y no en la barra de arriba porque la barra de arriba es de lo que se
//     mira, y esto es de dónde se mira.
//   * las vistas fijas: «Todo», «Sin etiquetar», «Recientes» y la papelera,
//     en una sola fila de iconos que no se mueve: cada una siempre en su
//     sitio, y su nombre en la pista. Antes la que se miraba se estiraba para
//     enseñarlo, y al cruzar la fila los demás iconos se iban del ratón.
//     Son búsquedas escritas en el buscador como cualquier otra —el buscador
//     sigue siendo lo único que decide qué se ve—, pero con sitio fijo porque
//     son las cuatro que se usan todos los días. No parecen carpetas a
//     propósito: no se renombran ni se arrastran.
//
//     «Todo» es además **no tener ninguna carpeta elegida**: se vuelve también
//     pinchando la carpeta elegida otra vez, o el hueco de debajo del árbol.
//   * las carpetas dinámicas, que son filtros guardados con nombre: lo que
//     hay dentro se calcula al abrirlas.
//   * el árbol. Cada carpeta lleva su punto de color, que se elige en su menú.
//     Crear es el «+» de la cabecera, el «+» que asoma al pasar por una
//     carpeta (la crea dentro) o Ctrl+Mayús+N, y se escribe en una fila que
//     sale donde va a quedar (ver `FilaNueva.qml`).
//   * el pie: cuánto hay y cuánto pesa, con el reparto por tipo en una raya.
//
// El hueco de debajo del árbol no es decoración: soltar ahí es la única manera
// de sacar algo de una carpeta sin meterlo en otra, y de devolver una carpeta a
// la raíz.

import QtQuick
import "consulta.js" as Consulta
import "textos.js" as Textos

Rectangle {
    id: lateral
    /// Para que el tutorial pueda señalarlo.
    readonly property Item botonDeAjustes: botonAjustes
    // El relleno lo pone el cristal de debajo (Ventana.qml).
    color: "transparent"

    Rectangle {
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: 1
        color: tema.borde
        z: 3
        // Flotando, el panel ya tiene su filo; la raya sobra.
        visible: tema.aire === 0
    }

    // ------------------------------------------------ renombrar la biblioteca
    /// El nombre de arriba se está escribiendo (desde el menú de la biblioteca).
    property bool renombrando: false

    function renombrarBiblioteca() {
        campoNombre.text = nucleo.nombre
        renombrando = true
        campoNombre.forceActiveFocus()
        campoNombre.selectAll()
    }

    // ------------------------------------------------------ crear carpetas
    /// Si se está escribiendo el nombre de una carpeta nueva, y de quién
    /// colgará ("" es la raíz).
    property bool creando: false
    property string creandoDentro: ""

    function nuevaCarpeta(padre) {
        // Con el árbol filtrado, la fila de escribir no tendría su sitio.
        cerrarFiltro()
        creandoDentro = padre
        creando = true
        Qt.callLater(editor.empezar)
    }

    function indiceDe(id) {
        const cs = nucleo.carpetas
        for (let i = 0; i < cs.length; i++) if (cs[i].id === id) return i
        return -1
    }

    // ----------------------------------------------------- buscar carpetas
    //
    // Se filtra el árbol donde está, sin otra lista: las que encajan salen con
    // sus madres, más tenues, para que se vea de dónde cuelga cada una.
    property bool filtrando: false
    /// Los colores puestos en el filtro (basta con uno de ellos) y si solo se
    /// quieren las vacías o las vinculadas a una carpeta del disco.
    property var filtroColores: []
    property bool soloVacias: false
    property bool soloVinculadas: false
    readonly property bool conFiltros: filtrando && (filtroColores.length > 0 || soloVacias || soloVinculadas)
    /// Solo se ofrece lo que hay: los colores que alguna carpeta lleva puestos.
    readonly property var coloresEnUso: {
        let v = []
        const cs = nucleo.carpetas
        for (let i = 0; i < cs.length; i++)
            if (cs[i].color && v.indexOf(cs[i].color) < 0) v.push(cs[i].color)
        return v
    }
    readonly property bool hayVacias: nucleo.carpetas.some(function (c) { return c.cuenta === 0 })
    readonly property bool hayVinculadas: nucleo.vigiladas.length > 0
    function pasaFiltros(c) {
        return (filtroColores.length === 0 || filtroColores.indexOf(c.color) >= 0)
               && (!soloVacias || c.cuenta === 0)
               && (!soloVinculadas || nucleo.vigiladaDe(c.id).length > 0)
    }
    function alternarColor(color) {
        filtroColores = filtroColores.indexOf(color) >= 0
            ? filtroColores.filter(function (x) { return x !== color }) : filtroColores.concat([color])
    }
    function sinTildes(t) { return t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase() }
    readonly property var arbolVisible: {
        const cs = nucleo.carpetas
        const palabras = filtrando ? sinTildes(campoFiltro.text).split(/\s+/).filter(function (p) { return p.length > 0 }) : []
        if (palabras.length === 0 && !conFiltros) return cs
        let salida = []
        // Las madres de la que se mira, por nivel, que aún no han salido.
        let madres = []
        for (let i = 0; i < cs.length; i++) {
            const c = cs[i]
            madres.length = Math.min(madres.length, c.nivel)
            const nombre = sinTildes(c.nombre)
            if (palabras.every(function (p) { return nombre.indexOf(p) >= 0 }) && pasaFiltros(c)) {
                for (let k = 0; k < madres.length; k++) {
                    if (madres[k]) salida.push(Object.assign({ dePaso: true }, madres[k]))
                    madres[k] = null
                }
                salida.push(c)
                madres[c.nivel] = null
            } else {
                madres[c.nivel] = c
            }
        }
        return salida
    }
    function buscarCarpeta() {
        filtrando = true
        campoFiltro.forceActiveFocus()
        campoFiltro.selectAll()
    }
    function cerrarFiltro() {
        campoFiltro.text = ""
        campoFiltro.focus = false
        filtroColores = []
        soloVacias = false
        soloVinculadas = false
        filtrando = false
    }

    readonly property real altoFila: Math.round(tema.fuente * 2.3)
    /// Las filas no van de borde a borde: con su margen y sus esquinas se leen
    /// como cosas que se pinchan, no como renglones de una tabla.
    readonly property real sangria: Math.round(tema.hueco * 0.6)
    /// Del filo de una fila a lo que lleva dentro. Con la sangría, la columna
    /// en la que empieza todo el panel —iconos, rótulos, el pie— y, en
    /// espejo, la columna en la que acaba: las cuentas y los «+».
    readonly property real relleno: Math.round(tema.hueco * 0.7)
    readonly property real orilla: sangria + relleno
    readonly property real anchoFila: width - sangria * 2
    /// Del icono de una fila a su texto.
    readonly property real ladoIcono: Math.round(tema.fuente * 1.15)
    readonly property real inicioTexto: relleno * 2 + ladoIcono
    /// Entre una sección y la siguiente. Dentro de una, las filas van seguidas.
    readonly property real entreSecciones: Math.round(tema.hueco * 1.25)

    /// Soltar en «Todo» o en el hueco: una carpeta vuelve a la raíz, unos
    /// elementos salen de la carpeta que se está mirando sin entrar en ninguna.
    /// Qué viaja se lee de la ventana: en un arrastre interno el `mimeData` no
    /// llega al otro lado. El porqué, en `Ventana.qml`.
    function soltarFuera(caida) {
        if (ventana.arrastreCarpeta.length > 0) {
            nucleo.moverCarpeta(ventana.arrastreCarpeta, "")
            caida.accept()
            return
        }
        // Sin carpeta de la que venir no hay de dónde sacarlos.
        if (ventana.arrastreOrigen.length === 0) return
        if (ventana.arrastreIds.length === 0) return
        nucleo.sacarDeCarpeta(ventana.arrastreIds, ventana.arrastreOrigen)
        caida.accept()
    }

    // Una fila de las de arriba: vista fija o carpeta dinámica.
    component Fila: Rectangle {
        id: fila
        property string icono: ""
        property string texto: ""
        property string cuenta: ""
        property bool elegida: false
        /// Se tapa la cuenta cuando asoma algo en su sitio (el «×» de borrar).
        property bool cuentaTapada: false
        readonly property bool encima: sobreFila.containsMouse
        signal pulsada()
        signal dobleClic()
        /// Clic derecho, con el punto en coordenadas de la ventana. Solo lo
        /// atienden las carpetas dinámicas: las vistas fijas no tienen menú.
        signal menu(real px, real py)

        x: lateral.sangria
        width: lateral.anchoFila
        height: lateral.altoFila
        radius: tema.radio
        color: elegida ? tema.marcador : (encima ? tema.borde : "transparent")
        Behavior on color { ColorAnimation { duration: 120 * tema.ritmo } }
        scale: sobreFila.pressed ? 0.97 : 1
        Behavior on scale {
            NumberAnimation {
                duration: (sobreFila.pressed ? 60 : 220) * tema.ritmo
                easing.type: sobreFila.pressed ? Easing.OutQuad : Easing.OutBack
                easing.overshoot: 2
            }
        }

        Icono {
            id: iconoFila
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: lateral.relleno
            width: lateral.ladoIcono
            height: width
            nombre: fila.icono
            color: fila.elegida ? tema.texto : tema.textoTenue
            Behavior on color { ColorAnimation { duration: 120 * tema.ritmo } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: lateral.inicioTexto
            anchors.right: cuentaFila.left
            anchors.rightMargin: tema.hueco * 0.5
            elide: Text.ElideRight
            text: fila.texto
            color: tema.texto
            font.pixelSize: tema.fuente
            font.weight: fila.elegida ? Font.DemiBold : Font.Normal
        }
        Text {
            id: cuentaFila
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: lateral.relleno
            text: fila.cuenta
            color: tema.textoTenue
            opacity: fila.cuentaTapada ? 0 : 1
            font.pixelSize: tema.fuente * 0.88
        }
        MouseArea {
            id: sobreFila
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function (evento) {
                // Tocar el panel se lleva el foco de la malla: si no, las
                // teclas siguen hablándole a las fotos.
                lateral.forceActiveFocus()
                if (evento.button === Qt.RightButton) {
                    const p = mapToItem(ventana.contentItem, evento.x, evento.y)
                    fila.menu(p.x, p.y)
                    return
                }
                fila.pulsada()
            }
            onDoubleClicked: function (evento) {
                if (evento.button === Qt.LeftButton) fila.dobleClic()
            }
        }
    }

    // Una cabecera de sección: rótulo en versalitas y, si se dice, un «+».
    // Los dos centrados en la misma línea y del alto de una fila; el «+» acaba
    // donde acaban las cuentas de las filas de debajo.
    component Cabecera: Item {
        id: cab
        property string texto: ""
        property string pista: ""
        property bool conMas: true
        /// Una lupa al lado del «+».
        property bool conLupa: false
        property bool lupaPuesta: false
        property string pistaLupa: ""
        signal lupa()
        /// Lo que es la sección, para quien se quede encima del rótulo.
        property string explicacion: ""
        signal mas()
        width: lateral.width
        height: lateral.altoFila

        Text {
            id: rotuloCab
            anchors.left: parent.left
            anchors.leftMargin: lateral.orilla
            anchors.verticalCenter: parent.verticalCenter
            text: cab.texto.toUpperCase()
            color: tema.textoTenue
            font.pixelSize: tema.fuente * 0.78
            font.weight: Font.Medium
            font.letterSpacing: tema.fuente * 0.06
        }
        BotonIcono {
            visible: cab.conLupa
            anchors.right: botonMas.left
            icono: "buscar"
            activo: cab.lupaPuesta
            soloTinta: true
            pista: cab.pistaLupa
            onPulsado: cab.lupa()
        }
        BotonIcono {
            id: botonMas
            visible: cab.conMas
            anchors.right: parent.right
            // Se alinea el signo, no el botón: el trazo del «+» ocupa el
            // centro de la caja y quedaba metido respecto a las cuentas.
            anchors.rightMargin: lateral.orilla - Math.round(altura * 0.2 + altura * 0.6 * 5 / 24)
            icono: "mas"
            pista: cab.pista
            onPulsado: cab.mas()
        }
        HoverHandler { id: sobreCab; enabled: cab.explicacion.length > 0 }
        Timer {
            interval: 450
            running: sobreCab.hovered
            onTriggered: ventana.pistas.mostrar(rotuloCab, cab.explicacion)
        }
        Connections {
            target: sobreCab
            function onHoveredChanged() { if (!sobreCab.hovered) ventana.pistas.ocultar(rotuloCab) }
        }
    }

    // Una de las vistas fijas: un icono. Cuál es lo dicen su pista y, puesta,
    // el título de arriba.
    component Vista: Item {
        id: vista
        property string icono: ""
        property string texto: ""
        property string cuenta: ""
        property bool elegida: false
        readonly property bool encima: sobreVista.containsMouse
        signal pulsada()

        width: vistas.width / 4
        height: lateral.altoFila

        Rectangle {
            anchors.fill: parent
            radius: tema.radio
            color: tema.borde
            opacity: vista.encima && !vista.elegida ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 120 * tema.ritmo } }
        }
        Icono {
            anchors.centerIn: parent
            width: lateral.ladoIcono
            height: width
            nombre: vista.icono
            color: vista.elegida || vista.encima ? tema.texto : tema.textoTenue
            Behavior on color { ColorAnimation { duration: 120 * tema.ritmo } }
            scale: sobreVista.pressed ? 0.88 : 1
            Behavior on scale { NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutBack; easing.overshoot: 2 } }
        }
        Timer {
            interval: 250
            running: vista.encima
            onTriggered: ventana.pistas.mostrar(vista, vista.cuenta.length > 0 ? vista.texto + " · " + vista.cuenta : vista.texto)
        }
        MouseArea {
            id: sobreVista
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: if (!containsMouse) ventana.pistas.ocultar(vista)
            onClicked: {
                // Como las filas: tocar el panel se lleva el foco de la malla.
                lateral.forceActiveFocus()
                vista.pulsada()
            }
        }
    }

    // --------------------------------------------------------- la biblioteca
    // Con el alto de la barra de arriba, para que las dos rayas de debajo sean
    // una sola raya que cruza la ventana.
    Item {
        id: cabeza
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: ventana.altoBarra

        // Los ajustes, arriba a la izquierda y del alto del nombre: a la
        // derecha, al final de una fila de iconos del mismo tamaño, no se
        // encontraban. El punto avisa de que hay una versión nueva, que se
        // instala desde ahí.
        BotonIcono {
            id: botonAjustes
            anchors.verticalCenter: parent.verticalCenter
            x: lateral.sangria
            altura: Math.round(tema.fuente * 2.6)
            icono: "engranaje"
            pista: novedades.nueva.length > 0 ? qsTr("ajustes: hay una versión nueva") + ventana.tecla("ajustes")
                                               : qsTr("ajustes") + ventana.tecla("ajustes")
            onPulsado: ventana.abrirAjustes()

            Rectangle {
                visible: novedades.nueva.length > 0
                anchors { top: parent.top; right: parent.right; margins: Math.round(tema.hueco * 0.2) }
                width: Math.round(tema.fuente * 0.75)
                height: width
                radius: width / 2
                color: tema.seleccion
                border.color: tema.panel
                border.width: Math.max(1, Math.round(tema.fuente * 0.12))
            }
        }

        Rectangle {
            id: nombreBiblio
            anchors.verticalCenter: parent.verticalCenter
            x: botonAjustes.x + botonAjustes.width + tema.hueco * 0.3
            // Al renombrar, todo el ancho que haya: el nombre nuevo puede ser
            // más largo que el de ahora.
            width: lateral.renombrando
                   ? parent.width - x - lateral.sangria
                   : Math.min(parent.width - x - lateral.sangria,
                              rotuloBiblio.implicitWidth + flecha.width + tema.hueco * 2)
            height: Math.round(tema.fuente * 2.3)
            radius: tema.radio
            color: lateral.renombrando ? tema.fondo
                                       : (sobreNombre.containsMouse && !ventana.bibliotecaAbierta ? tema.borde : "transparent")
            border.color: lateral.renombrando ? tema.seleccion : "transparent"
            border.width: lateral.renombrando ? 1 : 0

            // El nombre nuevo. Intro lo guarda, Esc lo deja como estaba, y
            // salir del campo también guarda, como al crear una carpeta.
            TextInput {
                id: campoNombre
                visible: lateral.renombrando
                anchors.fill: parent
                anchors.leftMargin: tema.hueco * 0.7
                anchors.rightMargin: tema.hueco * 0.7
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: tema.texto
                selectionColor: tema.seleccion
                selectedTextColor: tema.fondo
                font.pixelSize: tema.fuente * 1.05
                font.weight: Font.DemiBold
                onAccepted: focus = false
                Keys.onEscapePressed: {
                    text = nucleo.nombre
                    focus = false
                }
                onActiveFocusChanged: {
                    if (activeFocus || !lateral.renombrando) return
                    lateral.renombrando = false
                    const nuevo = text.trim()
                    if (nuevo.length > 0 && nuevo !== nucleo.nombre) nucleo.renombrarBiblioteca(nuevo)
                }
            }

            Text {
                id: rotuloBiblio
                visible: !lateral.renombrando
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: tema.hueco * 0.7
                width: Math.min(implicitWidth, nombreBiblio.width - flecha.width - tema.hueco * 1.6)
                elide: Text.ElideRight
                text: nucleo.nombre.length > 0 ? nucleo.nombre : qsTr("sin biblioteca")
                color: tema.texto
                font.pixelSize: tema.fuente * 1.05
                font.weight: Font.DemiBold
            }
            Icono {
                id: flecha
                visible: !lateral.renombrando
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: rotuloBiblio.right
                anchors.leftMargin: tema.hueco * 0.35
                nombre: "abajo"
                color: tema.textoTenue
                width: Math.round(tema.fuente * 0.9)
                height: width
            }
            MouseArea {
                id: sobreNombre
                anchors.fill: parent
                enabled: !lateral.renombrando
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ventana.abrirMenuBiblioteca(nombreBiblio)
                }
            }
        }

        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: tema.borde
        }
    }

    // ------------------------------------------------------ las vistas fijas
    Item {
        id: vistas
        anchors { top: cabeza.bottom; left: parent.left; right: parent.right }
        anchors.topMargin: lateral.sangria
        anchors.leftMargin: lateral.sangria
        anchors.rightMargin: lateral.sangria
        height: lateral.altoFila

        readonly property var piezas: [todo, sinEtiquetar, recientes, papelera]
        /// La que se mira, o -1 dentro de una carpeta o de una búsqueda.
        readonly property int puesta: {
            for (let i = 0; i < piezas.length; i++) if (piezas[i].elegida) return i
            return -1
        }

        // La marca de la puesta: una sola, que se desliza y se estira con ella.
        Rectangle {
            readonly property Item pieza: vistas.puesta >= 0 ? vistas.piezas[vistas.puesta] : null
            visible: opacity > 0 && !tema.liquido
            opacity: pieza ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 * tema.ritmo } }
            x: pieza ? pieza.x : 0
            width: pieza ? pieza.width : 0
            height: parent.height
            radius: tema.radio
            color: tema.marcador
        }
        Rectangle {
            anchors.fill: filaVistas
            radius: tema.radio
            color: tema.borde
            visible: soltarTodo.containsDrag
        }

        Row {
            id: filaVistas
            Vista {
                id: todo
                icono: "todo"
                texto: qsTr("Todo")
                cuenta: nucleo.total > 0 ? Textos.numero(nucleo.total) : ""
                elegida: ventana.vistaFija === "todo"
                // Desde una carpeta dinámica o una vista fija, «Todo» es quitar
                // su búsqueda; desde una carpeta, salir de ella.
                onPulsada: {
                    if (ventana.carpetaActual.length > 0) ventana.irACarpeta("")
                    else ventana.aplicarBusqueda("")
                }
            }
            Vista {
                id: sinEtiquetar
                icono: "etiqueta"
                texto: qsTr("Sin etiquetar")
                elegida: ventana.vistaFija === "sinEtiquetar"
                onPulsada: ventana.aplicarBusqueda(elegida ? "" : ventana.consultaSinEtiquetar)
            }
            Vista {
                id: recientes
                icono: "reloj"
                texto: qsTr("Recientes")
                elegida: ventana.vistaFija === "recientes"
                onPulsada: ventana.aplicarBusqueda(elegida ? "" : ventana.consultaRecientes)
            }
            Vista {
                id: papelera
                icono: "papelera"
                texto: qsTr("Papelera")
                cuenta: nucleo.tirados > 0 ? Textos.numero(nucleo.tirados) : ""
                elegida: ventana.enPapelera
                onPulsada: ventana.verPapelera(!ventana.enPapelera)
            }
        }

        Lente {
            anchors.fill: filaVistas
            fila: filaVistas
            pieza: vistas.puesta >= 0 ? vistas.piezas[vistas.puesta] : null
            velo: tema.marcador
            // Igual que el cristal del panel (Ventana.qml).
            detras: Vidrio {
                fuente: ventana.luzCristal
                radio: 0
                refraccion: 0
                dispersion: 0
                brillo: 0
            }
        }

        // Soltar en la fila es soltar en «Todo».
        DropArea {
            id: soltarTodo
            anchors.fill: parent
            keys: ["application/x-grimorio-ids", "application/x-grimorio-carpeta"]
            onDropped: function (caida) { lateral.soltarFuera(caida) }
        }
    }

    // ---------------------------------------------------- carpetas dinámicas
    //
    // Búsquedas con nombre (busquedas.rs). Encima de las carpetas porque se
    // usan igual —un clic y se ve lo que hay dentro— pero no son un árbol: ni
    // se anidan ni se arrastran, así que van en lista y aparte.
    property bool guardando: false
    /// La carpeta dinámica que se está renombrando, o "" si la fila de
    /// escribir es para una nueva.
    property string renombrandoDinamica: ""
    /// Pide el nombre de una carpeta dinámica nueva en la fila donde va a
    /// quedar. Nace con los filtros de ahora si los hay, o vacía; los filtros
    /// se le ponen o se le cambian ya dentro.
    function guardarDinamica() {
        renombrandoDinamica = ""
        guardando = true
        // Un tick después: la fila tiene que estar visible para darle el foco.
        empezarNombre.start()
    }
    function renombrarDinamica(id, nombre) {
        renombrandoDinamica = id
        guardando = true
        empezarNombre.start()
    }
    Timer {
        id: empezarNombre
        interval: 0
        onTriggered: {
            const d = ventana.dinamica(lateral.renombrandoDinamica)
            nombreBusqueda.empezar(d ? d.nombre
                                     : ventana.hayFiltroGuardable ? Consulta.nombreDe(ventana.textoBusqueda) : "")
        }
    }
    readonly property string busquedaActual: ventana.dinamicaAbierta

    Cabecera {
        id: cabeceraDinamicas
        anchors.top: vistas.bottom
        anchors.topMargin: lateral.entreSecciones
        texto: qsTr("carpetas dinámicas")
        explicacion: qsTr("Se llenan solas con lo que encaje en sus filtros. Pulsa + para crear una, o filtra algo y «guardar como carpeta».")
        // Sin nada escrito no hay qué guardar, y el botón lo dice en vez de no
        // hacer nada.
        pista: ventana.hayFiltroGuardable
               ? qsTr("nueva carpeta dinámica con lo que se ve")
               : qsTr("nueva carpeta dinámica: los filtros se le ponen dentro")
        onMas: lateral.guardarDinamica()
    }

    Column {
        id: dinamicas
        anchors { top: cabeceraDinamicas.bottom; left: parent.left; right: parent.right }
        spacing: 1

        Repeater {
            model: nucleo.busquedas
            delegate: Fila {
                id: filaB
                required property var modelData
                icono: "dinamica"
                texto: modelData.nombre
                cuenta: Textos.numero(modelData.cuenta)
                elegida: lateral.busquedaActual === modelData.id
                cuentaTapada: quitarB.visible
                // Pinchar la elegida vuelve a «Todo», como una carpeta.
                onPulsada: elegida ? ventana.aplicarBusqueda("") : ventana.abrirDinamica(modelData.id)
                onDobleClic: lateral.renombrarDinamica(modelData.id)
                onMenu: function (px, py) {
                    ventana.abrirMenuDinamica(px, py, filaB.modelData.id, filaB.modelData.nombre)
                }

                BotonIcono {
                    id: quitarB
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: lateral.relleno - Math.round(altura * 0.2)
                    visible: filaB.encima || encima
                    icono: "cerrar"
                    pista: qsTr("borrar «%1» (no borra nada de dentro)").arg(filaB.modelData.nombre)
                    onPulsado: nucleo.borrarBusqueda(filaB.modelData.id)
                }
            }
        }

        FilaNueva {
            id: nombreBusqueda
            x: lateral.sangria
            width: lateral.anchoFila
            icono: "dinamica"
            visible: lateral.guardando
            height: visible ? lateral.altoFila : 0
            seguir: false
            pista: qsTr("nombre de la carpeta…")
            onNombrado: function (nombre) {
                if (lateral.renombrandoDinamica.length > 0)
                    nucleo.renombrarBusqueda(lateral.renombrandoDinamica, nombre)
                else
                    ventana.crearDinamica(nombre, ventana.hayFiltroGuardable ? ventana.textoBusqueda.trim() : "")
            }
            onAcabada: { lateral.guardando = false; lateral.renombrandoDinamica = "" }
        }
    }

    // ------------------------------------------------------------ carpetas
    Cabecera {
        id: cabecera
        anchors.top: dinamicas.bottom
        anchors.topMargin: lateral.entreSecciones
        texto: qsTr("carpetas")
        pista: qsTr("nueva carpeta") + ventana.tecla("carpeta")
        onMas: lateral.nuevaCarpeta("")
        conLupa: nucleo.carpetas.length > 0
        lupaPuesta: lateral.filtrando
        pistaLupa: qsTr("buscar y filtrar carpetas") + ventana.tecla("buscarCarpeta")
        onLupa: lateral.filtrando ? lateral.cerrarFiltro() : lateral.buscarCarpeta()
    }

    // El filtro: Intro va a la primera que encaja y Esc lo quita.
    Item {
        id: filtroCarpetas
        anchors { top: cabecera.bottom; left: parent.left; right: parent.right }
        height: !lateral.filtrando ? 0
                : lateral.altoFila + tema.hueco * 0.5 + (chips.height > 0 ? chips.height + tema.hueco * 0.5 : 0)
        visible: lateral.filtrando

        Rectangle {
            x: lateral.sangria
            width: lateral.anchoFila
            height: lateral.altoFila
            radius: tema.radio
            color: tema.fondo
            border.color: campoFiltro.activeFocus ? tema.seleccion : tema.borde
            border.width: 1

            TextInput {
                id: campoFiltro
                anchors.fill: parent
                anchors.leftMargin: lateral.relleno
                anchors.rightMargin: lateral.relleno
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: tema.texto
                selectionColor: tema.seleccion
                selectedTextColor: tema.fondo
                font.pixelSize: tema.fuente
                onTextChanged: arbol.positionViewAtBeginning()
                onAccepted: {
                    const cs = lateral.arbolVisible
                    for (let i = 0; i < cs.length; i++) {
                        if (cs[i].dePaso || (text.trim().length === 0 && !lateral.conFiltros)) continue
                        ventana.irACarpeta(cs[i].id)
                        return
                    }
                }
                Keys.onEscapePressed: lateral.cerrarFiltro()

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    elide: Text.ElideRight
                    visible: campoFiltro.text.length === 0
                    text: qsTr("buscar carpeta…")
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente
                }
            }
        }
        // Debajo, lo que se puede pedir además del nombre. Se suman: rojas y
        // vacías son las rojas que están vacías.
        Flow {
            id: chips
            x: lateral.orilla
            y: lateral.altoFila + tema.hueco * 0.6
            width: parent.width - lateral.orilla * 2
            spacing: Math.round(tema.hueco * 0.5)

            Repeater {
                model: lateral.coloresEnUso
                delegate: Item {
                    id: chipColor
                    required property string modelData
                    readonly property bool puesto: lateral.filtroColores.indexOf(modelData) >= 0
                    width: Math.round(tema.fuente * 1.6)
                    height: width
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.color: chipColor.puesto ? tema.texto : sobreChip.containsMouse ? tema.textoTenue : "transparent"
                        border.width: 1.5
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.round(tema.fuente * 0.9)
                        height: width
                        radius: width / 2
                        color: chipColor.modelData
                    }
                    MouseArea {
                        id: sobreChip
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: lateral.alternarColor(chipColor.modelData)
                    }
                }
            }
            Boton {
                centrado: false
                visible: lateral.hayVacias || lateral.soloVacias
                altura: Math.round(tema.fuente * 1.7)
                texto: qsTr("vacías")
                activo: lateral.soloVacias
                onPulsado: lateral.soloVacias = !lateral.soloVacias
            }
            Boton {
                centrado: false
                visible: lateral.hayVinculadas || lateral.soloVinculadas
                altura: Math.round(tema.fuente * 1.7)
                texto: qsTr("vinculadas")
                activo: lateral.soloVinculadas
                onPulsado: lateral.soloVinculadas = !lateral.soloVinculadas
            }
        }
        Text {
            visible: lateral.arbolVisible.length === 0
            x: lateral.orilla
            y: parent.height
            width: parent.width - lateral.orilla * 2
            elide: Text.ElideRight
            text: qsTr("ninguna carpeta encaja")
            color: tema.textoTenue
            font.pixelSize: tema.fuente * 0.9
        }
    }

    ListView {
        id: arbol
        anchors { top: filtroCarpetas.bottom; left: parent.left; right: parent.right }
        // Lo que ocupe, no todo el panel: debajo tiene que quedar hueco de
        // verdad, porque ese hueco es «Todo» y es zona de soltar. Un `ListView`
        // estirado hasta abajo se queda con los clics de su parte vacía y no
        // deja que lleguen a nada.
        height: Math.max(0, Math.min(contentHeight,
                                     pie.y - filtroCarpetas.y - filtroCarpetas.height
                                     - (raiz.visible ? raiz.height : 0)))
        clip: true
        spacing: 1
        model: lateral.arbolVisible
        boundsBehavior: Flickable.StopAtBounds

        // Cada fila deja debajo el sitio de la fila de escritura si es su
        // madre. La fila de escritura no va dentro: crear una carpeta rehace el
        // árbol entero, y con ella dentro se destruía a mitad de escribir.
        delegate: Item {
            id: ranura
            required property var modelData
            width: ListView.view.width
            readonly property bool esMadre: lateral.creando
                                            && lateral.creandoDentro === modelData.id
            height: fila.height + (esMadre ? lateral.altoFila : 0)

            FilaCarpeta {
                id: fila
                x: lateral.sangria
                width: lateral.anchoFila
                height: lateral.altoFila
                nombre: ranura.modelData.nombre
                cuenta: ranura.modelData.cuenta
                nivel: ranura.modelData.nivel
                idCarpeta: ranura.modelData.id
                padre: ranura.modelData.padre
                colorCarpeta: ranura.modelData.color || ""
                icono: ranura.modelData.icono || ""
                opacity: ranura.modelData.dePaso ? 0.55 : 1
                elegida: ventana.carpetaActual === ranura.modelData.id && !ventana.enPapelera
                // Pinchar la que ya está elegida vuelve a «Todo»: es la salida
                // que está siempre a mano, tenga el árbol el alto que tenga.
                onPulsada: ventana.irACarpeta(elegida ? "" : ranura.modelData.id)
                onNuevaDentro: lateral.nuevaCarpeta(ranura.modelData.id)
            }
        }
    }

    // Sitio de la fila de escritura cuando la carpeta va a la raíz: debajo de
    // la última, que es donde va a aparecer.
    Item {
        id: raiz
        anchors { top: arbol.bottom; left: parent.left; right: parent.right }
        height: lateral.altoFila
        visible: lateral.creando && lateral.creandoDentro.length === 0
    }

    FilaNueva {
        id: editor
        visible: lateral.creando
        x: lateral.sangria
        width: lateral.anchoFila
        height: lateral.altoFila
        padre: lateral.creandoDentro
        readonly property int indice: lateral.creandoDentro.length > 0
                                      ? lateral.indiceDe(lateral.creandoDentro) : -1
        nivel: indice >= 0 ? nucleo.carpetas[indice].nivel + 1 : 0
        // Debajo de su madre, en el sitio que ella deja; si no está a la vista
        // (o es la raíz), al final del árbol.
        y: {
            // Se lee para que la posición se recalcule al rodar el árbol o al
            // crecer: `itemAtIndex` no avisa de nada por sí solo.
            void (arbol.contentY + arbol.contentHeight)
            const fila = indice >= 0 ? arbol.itemAtIndex(indice) : null
            if (fila) return arbol.y + fila.y - arbol.contentY + lateral.altoFila
            return raiz.y
        }
        z: 2
        onNombrado: function (nombre) { nucleo.crearCarpeta(nombre, lateral.creandoDentro) }
        onAcabada: lateral.creando = false
    }

    // El hueco: «Todo» sin escribirlo.
    Item {
        id: hueco
        anchors {
            top: raiz.visible ? raiz.bottom : arbol.bottom
            bottom: pie.top
            left: parent.left
            right: parent.right
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function (evento) {
                // Pinchar el panel se lleva el foco de la malla. Si no, seguir
                // escribiendo después de tocar aquí le hablaba a la malla, que
                // es la que tiene las teclas de estrellas y de papelera.
                lateral.forceActiveFocus()
                // El botón derecho sobre el hueco sigue creando, que es lo que
                // ya se sabía hacer, pero ahora en su sitio y sin menú.
                if (evento.button === Qt.RightButton) {
                    lateral.nuevaCarpeta("")
                    return
                }
                // Y, como cualquier hueco de la ventana, suelta lo elegido.
                modelo.limpiarSeleccion()
                if (ventana.carpetaActual.length > 0 || ventana.dinamicaActual.length > 0) ventana.irACarpeta("")
            }
        }

        // Soltar en el hueco: una carpeta vuelve a la raíz, unos elementos
        // salen de la carpeta que se está mirando sin entrar en ninguna.
        DropArea {
            id: soltarHueco
            anchors.fill: parent
            keys: ["application/x-grimorio-ids", "application/x-grimorio-carpeta"]
            onDropped: function (caida) { lateral.soltarFuera(caida) }
        }

        // Que se vea que aquí se puede soltar: sin esto, el hueco parece el
        // final del panel y no un sitio.
        Rectangle {
            anchors.fill: parent
            color: tema.seleccion
            opacity: soltarHueco.containsDrag ? tema.realce * 2 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
        }
    }

    // --------------------------------------------------------------- el pie
    // Cuánto hay y cuánto pesa. La raya reparte por tipo: se ve de un vistazo
    // si la biblioteca es de fotos o de vídeos, que es lo que explica el peso.
    Item {
        id: pie
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Math.round(tema.fuente * 3.6)

        /// Del que más ocupa al que menos: la raya va al lado del peso.
        readonly property var reparto: nucleo.reparto.slice().sort(function (a, b) { return b.bytes - a.bytes })
        readonly property real bytes: {
            let b = 0
            for (let i = 0; i < reparto.length; i++) b += reparto[i].bytes
            return b
        }

        Rectangle {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            height: 1
            color: tema.borde
        }

        Text {
            id: rotuloPie
            anchors.left: parent.left
            anchors.leftMargin: lateral.orilla
            anchors.right: parent.right
            anchors.rightMargin: lateral.orilla
            // El texto y la raya, juntos, en el centro del pie.
            y: Math.round((pie.height - height - raya.height - raya.anchors.topMargin) / 2)
            elide: Text.ElideRight
            text: pie.bytes > 0 ? Textos.elementos(nucleo.total) + " · " + Textos.peso(pie.bytes)
                                : Textos.elementos(nucleo.total)
            color: tema.textoTenue
            font.pixelSize: tema.fuente * 0.85
        }

        // Una pieza por tipo, según lo que ocupa. Todas del color de
        // selección, cada una más tenue: el tema tiene un acento, no una paleta,
        // y lo que importa aquí es la proporción, no qué tipo es cuál —eso lo
        // dice la pista al pasar—.
        Row {
            id: raya
            anchors.left: rotuloPie.left
            anchors.right: rotuloPie.right
            anchors.top: rotuloPie.bottom
            anchors.topMargin: tema.hueco * 0.55
            height: Math.max(3, Math.round(tema.fuente * 0.3))
            spacing: 2
            /// El ancho de cada pieza. Suman justo la raya: las que no llegan al
            /// mínimo se quedan en él, y lo que cogen de más sale de las otras.
            readonly property var anchos: {
                const r = pie.reparto
                const minimo = height
                let quedaAncho = width - spacing * (r.length - 1), quedaPeso = pie.bytes
                let v = new Array(r.length).fill(0)
                // De la más ligera a la más pesada, así el recorte ya está
                // hecho al llegar a las grandes.
                for (let i = r.length - 1; i >= 0; i--) {
                    v[i] = quedaPeso > 0 ? Math.min(quedaAncho, Math.max(minimo, quedaAncho * r[i].bytes / quedaPeso)) : 0
                    quedaAncho -= v[i]
                    quedaPeso -= r[i].bytes
                }
                return v
            }

            Repeater {
                model: pie.reparto
                delegate: Rectangle {
                    id: pieza
                    required property var modelData
                    required property int index
                    width: Math.max(0, raya.anchos[index] || 0)
                    height: raya.height
                    radius: height / 2
                    color: tema.seleccion
                    opacity: Math.max(0.25, 1 - index * 0.22)

                    MouseArea {
                        id: sobrePieza
                        anchors.fill: parent
                        anchors.margins: -tema.hueco * 0.4
                        hoverEnabled: true
                        onContainsMouseChanged: containsMouse
                            ? ventana.pistas.mostrar(pieza,
                                                     Textos.nombreFamiliaPorClave(pieza.modelData.familia) + " · "
                                                     + Textos.numero(pieza.modelData.n) + " · "
                                                     + Textos.peso(pieza.modelData.bytes), true)
                            : ventana.pistas.ocultar(pieza)
                    }
                }
            }
        }
    }
}
