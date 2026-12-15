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
//     en una sola fila de iconos. Solo lleva su nombre la que se mira —o la
//     que se tiene debajo del ratón—, que se estira para hacerle sitio.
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
        creandoDentro = padre
        creando = true
        Qt.callLater(editor.empezar)
    }

    function indiceDe(id) {
        const cs = nucleo.carpetas
        for (let i = 0; i < cs.length; i++) if (cs[i].id === id) return i
        return -1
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
        Behavior on color { ColorAnimation { duration: 120 } }
        scale: sobreFila.pressed ? 0.97 : 1
        Behavior on scale {
            NumberAnimation {
                duration: sobreFila.pressed ? 60 : 220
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
            Behavior on color { ColorAnimation { duration: 120 } }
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

    // Una de las vistas fijas: un icono, y su nombre cuando toca.
    component Vista: Item {
        id: vista
        property string icono: ""
        property string texto: ""
        property string cuenta: ""
        property bool elegida: false
        /// Si es la que enseña su nombre ahora.
        property bool extendida: false
        property real ancho: 0
        readonly property bool encima: sobreVista.containsMouse
        signal pulsada()

        width: ancho
        height: lateral.altoFila
        clip: true
        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        Icono {
            id: iconoVista
            anchors.verticalCenter: parent.verticalCenter
            x: lateral.relleno
            width: lateral.ladoIcono
            height: width
            nombre: vista.icono
            color: vista.elegida || vista.encima ? tema.texto : tema.textoTenue
            Behavior on color { ColorAnimation { duration: 120 } }
            scale: sobreVista.pressed ? 0.88 : 1
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 2 } }
        }
        Text {
            id: nombreVista
            anchors.verticalCenter: parent.verticalCenter
            x: lateral.inicioTexto
            // Al ancho que tendrá abierta, no al de ahora: recortando el
            // texto mientras se estira, los puntos suspensivos parpadeaban.
            width: Math.max(0, vistas.anchoExtendida - x - lateral.relleno
                               - (cuentaVista.text.length > 0 ? cuentaVista.implicitWidth + lateral.relleno : 0))
            elide: Text.ElideRight
            text: vista.texto
            color: tema.texto
            opacity: vista.extendida ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            font.pixelSize: tema.fuente
            font.weight: vista.elegida ? Font.DemiBold : Font.Normal
        }
        Text {
            id: cuentaVista
            anchors.verticalCenter: parent.verticalCenter
            x: vistas.anchoExtendida - implicitWidth - lateral.relleno
            text: vista.cuenta
            color: tema.textoTenue
            opacity: nombreVista.opacity
            font.pixelSize: tema.fuente * 0.88
        }
        MouseArea {
            id: sobreVista
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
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
        readonly property int rozada: {
            for (let i = 0; i < piezas.length; i++) if (piezas[i].encima) return i
            return -1
        }
        /// La que está estirada. Cambia con un respiro: al estirarse una, las
        /// demás se mueven, y cruzar la fila deprisa era una persecución.
        property int extendida: puesta
        onPuestaChanged: extendida = puesta
        onRozadaChanged: cambio.restart()
        Timer {
            id: cambio
            interval: vistas.rozada >= 0 ? 160 : 320
            onTriggered: vistas.extendida = vistas.rozada >= 0 ? vistas.rozada : vistas.puesta
        }
        readonly property real anchoIcono: lateral.ladoIcono + lateral.relleno * 2
        readonly property real anchoExtendida: width - anchoIcono * (piezas.length - 1)
        // Sin ninguna estirada, los iconos se reparten la fila.
        function anchoDe(i) { return extendida < 0 ? width / piezas.length : i === extendida ? anchoExtendida : anchoIcono }

        // La marca de la puesta: una sola, que se desliza y se estira con ella.
        Rectangle {
            readonly property Item pieza: vistas.puesta >= 0 ? vistas.piezas[vistas.puesta] : null
            visible: opacity > 0 && !tema.liquido
            opacity: pieza ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160 } }
            x: pieza ? pieza.x : 0
            width: pieza ? pieza.width : vistas.anchoIcono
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
                extendida: vistas.extendida === 0
                ancho: vistas.anchoDe(0)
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
                extendida: vistas.extendida === 1
                ancho: vistas.anchoDe(1)
                onPulsada: ventana.aplicarBusqueda(elegida ? "" : ventana.consultaSinEtiquetar)
            }
            Vista {
                id: recientes
                icono: "reloj"
                texto: qsTr("Recientes")
                elegida: ventana.vistaFija === "recientes"
                extendida: vistas.extendida === 2
                ancho: vistas.anchoDe(2)
                onPulsada: ventana.aplicarBusqueda(elegida ? "" : ventana.consultaRecientes)
            }
            Vista {
                id: papelera
                icono: "papelera"
                texto: qsTr("Papelera")
                cuenta: nucleo.tirados > 0 ? Textos.numero(nucleo.tirados) : ""
                elegida: ventana.enPapelera
                extendida: vistas.extendida === 3
                ancho: vistas.anchoDe(3)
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
    }

    ListView {
        id: arbol
        anchors { top: cabecera.bottom; left: parent.left; right: parent.right }
        // Lo que ocupe, no todo el panel: debajo tiene que quedar hueco de
        // verdad, porque ese hueco es «Todo» y es zona de soltar. Un `ListView`
        // estirado hasta abajo se queda con los clics de su parte vacía y no
        // deja que lleguen a nada.
        height: Math.max(0, Math.min(contentHeight,
                                     pie.y - cabecera.y - cabecera.height
                                     - (raiz.visible ? raiz.height : 0)))
        clip: true
        spacing: 1
        model: nucleo.carpetas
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
            Behavior on opacity { NumberAnimation { duration: 90 } }
        }
    }

    // --------------------------------------------------------------- el pie
    // Cuánto hay y cuánto pesa. La raya reparte por tipo: se ve de un vistazo
    // si la biblioteca es de fotos o de vídeos, que es lo que explica el peso.
    Item {
        id: pie
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Math.round(tema.fuente * 3.6)

        readonly property var reparto: nucleo.reparto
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

        // Una pieza por tipo, del más al menos numeroso. Todas del color de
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
            spacing: 1

            Repeater {
                model: pie.reparto
                delegate: Rectangle {
                    id: pieza
                    required property var modelData
                    required property int index
                    width: nucleo.total > 0
                           ? Math.max(2, (raya.width - (pie.reparto.length - 1)) * modelData.n / nucleo.total)
                           : 0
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
