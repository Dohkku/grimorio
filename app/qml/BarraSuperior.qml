// La barra de arriba del centro: qué se está mirando y cómo.
//
// En reposo es una gota: el nombre de lo que se mira y cuántos hay, en el
// filo de arriba del lienzo y sin tapar una sola foto. Al pasar por ella crece
// desde el centro hasta lo que ocupan sus mandos, y al irse el ratón o rodar
// la galería se recoge. Lo que se viene a ver son las fotos; los mandos, cuando
// se buscan. Dónde está y cuándo se abre lo decide esto; el vidrio de debajo
// lo pone la ventana, que es quien tiene la escena que se ve a través.
//
// Abierta: a la izquierda, el nombre de lo que se mira —«Todo», una carpeta, una
// dinámica— y cuántos elementos tiene. A la derecha, en este orden, lo que
// cambia lo que se ve: el buscador, la vista (justificado, cuadrícula, lista),
// el orden y los filtros; y, apartado por una raya, lo que no cambia la vista
// sino lo que entra o cómo se enseña: importar, el modo seguro, el vídeo al
// pasar y el panel de detalle.
//
// La biblioteca ya no está aquí: es de dónde se mira, y eso es la barra
// lateral.
//
// Los filtros van plegados en una segunda fila. Antes estaban siempre a la
// vista, y el razonamiento era bueno —lo que no se ve no se usa—, así que el
// botón que los abre dice cuántos hay puestos: plegados no esconden nada que
// esté actuando. Cada chip escribe en la misma línea
// que el buscador, pero en la caja no sale: ya lo enseña el chip. La caja es
// para lo que se añade a mano, y un botón en ella enseña la línea entera.
import QtQuick
import "textos.js" as Textos
import "consulta.js" as Consulta

Rectangle {
    id: barra
    readonly property real altoArriba: Math.round(tema.fuente * 2.8)
    readonly property real altoFiltros: Math.round(tema.fuente * 2.9)
    color: "transparent"
    clip: true

    // ------------------------------------------------------ la gota
    /// Dónde puede estar, en coordenadas de su padre (el lienzo).
    property rect sitio: Qt.rect(0, 0, 0, 0)
    /// Si la gota en reposo se ve. Con la galería rodada está de más: ahí
    /// arriba ya hay fotos.
    property bool asoma: true
    /// Alguien de fuera la necesita abierta (la visita guiada).
    property bool fijada: false
    /// Si hay un menú colgando de ella: mientras dure, no se mueve.
    property bool congelada: false

    property bool abierta: false
    /// De 0, gota, a 1, barra.
    property real abertura: abierta ? 1 : 0
    Behavior on abertura {
        NumberAnimation {
            duration: (barra.abierta ? 340 : 260) * tema.ritmo
            easing.type: barra.abierta ? Easing.OutBack : Easing.OutCubic
            easing.overshoot: 0.7
        }
    }
    readonly property bool encima: sobreBarra.hovered || sobreZona.hovered
    /// Un nombre distinto se enseña un momento aunque la galería esté rodada.
    property bool asomada: false
    Timer { id: recuerdo; interval: 1800; onTriggered: barra.asomada = false }
    Connections {
        target: ventana
        function onTituloVistaChanged() { barra.asomada = true; recuerdo.restart() }
    }

    onEncimaChanged: {
        if (encima) { cerrarse.stop(); if (!abierta) abrirse.restart() }
        else { abrirse.stop(); if (!fijada) cerrarse.restart() }
    }
    onFijadaChanged: if (fijada) abierta = true; else if (!encima) cerrarse.restart()
    onCongeladaChanged: if (!congelada && !encima) cerrarse.restart()
    // Un respiro antes de abrirse: cruzar el borde de camino a otro sitio no
    // es pedir la barra.
    Timer { id: abrirse; interval: 110; onTriggered: barra.abierta = true }
    Timer {
        id: cerrarse
        interval: 900
        onTriggered: {
            if (barra.encima || barra.fijada || barra.congelada || campo.activeFocus) return
            barra.abierta = false
        }
    }
    /// Se ha rodado la galería: se mira lo de abajo, no esto.
    function recoger() {
        if (fijada || congelada) return
        abrirse.stop()
        cerrarse.stop()
        // Escondido y con foco, el campo se quedaría con las teclas.
        if (campo.activeFocus) malla.forceActiveFocus()
        abierta = false
    }

    readonly property real altoGota: Math.round(tema.fuente * 1.55)
    readonly property real anchoGota: Math.round(filaGota.implicitWidth + altoGota * 1.3)
    /// Lo que piden los mandos, sin estirar el buscador más de lo que sirve.
    readonly property real anchoAbierta: Math.round(Math.min(
        sitio.width - ventana.aireBarra * 2,
        Math.max(tema.fuente * (ventana.verFiltros ? 74 : 60),
                 tema.fuente * (disposicion.modo === 2 ? 56 : 63) + titulo.natural)))
    readonly property real altoAbierta: altoArriba + (ventana.verFiltros ? altoFiltros : 0)
    readonly property real yGota: ventana.yGota
    property real altoVivo: altoAbierta
    Behavior on altoVivo { NumberAnimation { duration: 160 * tema.ritmo; easing.type: Easing.OutCubic } }
    property real anchoVivo: anchoAbierta
    Behavior on anchoVivo { enabled: barra.abierta; NumberAnimation { duration: 200 * tema.ritmo; easing.type: Easing.OutCubic } }

    width: Math.min(sitio.width, anchoGota + (anchoVivo - anchoGota) * abertura)
    height: altoGota + (altoVivo - altoGota) * Math.max(0, abertura)
    x: sitio.x + (sitio.width - width) / 2
    y: sitio.y + yGota + (ventana.aireBarra - yGota) * abertura
    /// Las esquinas del vidrio: las de una pastilla de una fila, también con
    /// los filtros abiertos.
    readonly property real redondez: Math.min(height, altoArriba) / 2
    opacity: abierta || asoma || asomada ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 220 * tema.ritmo; easing.type: Easing.OutQuad } }

    HoverHandler { id: sobreBarra }
    /// Alrededor de la gota también vale: es pequeña, y apuntar cansa. Va en
    /// el padre para no agrandar la barra.
    Item {
        parent: barra.parent
        readonly property real ancho: Math.max(barra.anchoGota + tema.fuente * 4, tema.fuente * 16)
        x: barra.sitio.x + (barra.sitio.width - ancho) / 2
        y: 0
        width: ancho
        // En lista, solo la franja de la gota: justo debajo están los títulos
        // de las columnas, y acercarse a uno no puede taparlo con la barra.
        height: barra.sitio.y + (disposicion.modo === 2 ? ventana.orillaMalla
                                 : Math.round(tema.fuente * (barra.asoma ? 2.4 : 1.4)))
        HoverHandler { id: sobreZona }
    }

    // Lo que dice en reposo.
    Row {
        id: filaGota
        anchors.horizontalCenter: parent.horizontalCenter
        y: (barra.altoGota - height) / 2
        spacing: Math.round(tema.hueco * 0.7)
        opacity: Math.max(0, 1 - barra.abertura * 2.5)
        visible: opacity > 0
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, tema.fuente * 18)
            elide: Text.ElideRight
            text: ventana.tituloVista
            color: tema.texto
            font.pixelSize: tema.fuente * 0.85
            font.weight: Font.DemiBold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Textos.numero(modelo.total)
            color: tema.liquido ? tema.texto : tema.textoTenue
            opacity: 0.75
            font.pixelSize: tema.fuente * 0.85
        }
        // Con filtros puestos se dice: lo que se ve no es todo lo que hay.
        Icono {
            anchors.verticalCenter: parent.verticalCenter
            visible: barra.filtrosPuestos > 0
            nombre: "filtro"
            color: tema.seleccion
            width: Math.round(tema.fuente * 0.85)
            height: width
        }
    }
    // El fondo de la barra es de la barra: un clic entre dos botones no llega a
    // la foto de debajo, ni el ratón la realza.
    MouseArea {
        anchors.fill: parent
        enabled: barra.opacity > 0
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: barra.abierta ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: barra.abierta = true
    }

    /// El buscador, para colgar de él el ayudante.
    readonly property Item cajaBusqueda: caja
    readonly property TextInput campoBusqueda: campo
    /// Para que el tutorial pueda señalarlos.
    readonly property Item botonTraer: botonImportar
    readonly property Item filaVistas: vistas

    /// Cuántos filtros de la fila hay puestos, para decirlo en su botón.
    readonly property int filtrosPuestos: {
        const t = ventana.textoBusqueda
        let n = 0
        const campos = ["tipo", "color", "fecha", "estrellas", "orientacion", "repetidos"]
        for (let i = 0; i < campos.length; i++)
            if (Consulta.leer(t, campos[i]).length > 0) n += 1
        if (Consulta.leer(t, "tipo").length === 0 && Consulta.valoresDe(t, "tipo").fuera.length > 0) n += 1
        if (Consulta.cuantasEtiquetas(t) > 0) n += 1
        if (Consulta.grupos(t).length > 0) n += 1
        return n
    }

    // La línea entera vive en `ventana.textoBusqueda`, que es lo que se busca.
    // Aquí se parte en dos: lo de la caja y lo que ya se ve en otro sitio.

    /// Los filtros puestos que no salen en la caja.
    property string ocultos: ""
    /// Enseñar la línea entera en la caja, con esos filtros escritos. Dura
    /// mientras se esté en ella.
    property bool revelado: false
    /// Lo que había tecleado al revelar, para que se quede al volver.
    property var tecleados: []

    /// Reparte la línea de la ventana entre la caja y lo escondido.
    function repartir(suyos) {
        rebote.stop()
        const p = revelado ? { ocultos: "", libre: ventana.textoBusqueda }
                           : Consulta.repartir(ventana.textoBusqueda, suyos)
        ocultos = p.ocultos
        if (campo.text !== p.libre) campo.text = p.libre
    }
    /// Busca con lo que hay en la caja más lo escondido.
    function buscar() {
        rebote.stop()
        ventana.textoBusqueda = Consulta.juntar(ocultos, campo.text)
        ventana.consultar()
        ventana.guardarEnDinamica()
    }
    function escribir(t) {
        campo.text = t
        buscar()
    }
    function revelar(si) {
        if (si === revelado) return
        if (rebote.running) buscar()
        if (si) {
            tecleados = Consulta.trozos(campo.text)
            revelado = true
            repartir([])
            campo.forceActiveFocus()
            campo.cursorPosition = campo.text.length
            ventana.ayudante.cerrado = true
        } else {
            revelado = false
            repartir(tecleados)
        }
    }
    /// La cruz y Esc: primero se va lo escrito y los filtros se quedan, que
    /// cada uno tiene su cruz; sin nada escrito se va todo. Dentro de una
    /// carpeta dinámica salen de ella sin tocarle los filtros.
    function vaciarCaja() {
        const soloEscrito = !revelado && campo.text.length > 0 && ventana.dinamicaActual.length === 0
        revelado = false
        if (soloEscrito) escribir("")
        else {
            campo.text = ""
            ventana.aplicarBusqueda("")
        }
    }
    Component.onCompleted: repartir([])

    function enfocarBusqueda() {
        abierta = true
        campo.forceActiveFocus()
        campo.selectAll()
    }

    // Los mandos van puestos a su ancho definitivo y la gota los va
    // descubriendo: recolocarlos mientras crece los hacía bailar.
    Item {
        id: mandos
        anchors.horizontalCenter: parent.horizontalCenter
        width: barra.anchoAbierta
        height: barra.altoAbierta
        visible: barra.abierta || barra.abertura > 0.3
        enabled: barra.abierta
        opacity: Math.max(0, Math.min(1, (barra.abertura - 0.3) / 0.5))

        // ------------------------------------------------------ qué se mira
        Row {
            id: titulo
            x: tema.margen
            visible: !derecha.cajaAbierta
            height: barra.altoArriba
            spacing: tema.hueco * 0.8
            // Lo que sobre después de lo de la derecha; el nombre se acorta antes
            // de empujar al buscador.
            /// Lo que ocuparía entero, para saber cuánta barra pedir.
            readonly property real natural: Math.min(tema.fuente * 16, rotulo.implicitWidth) + cuenta.implicitWidth + spacing
                                            + (guardarFiltro.visible ? tema.fuente * 14 : 0)
                                            + (sacarLateral.visible ? sacarLateral.width + spacing : 0)
            readonly property real cabe: Math.max(tema.fuente * 4, derecha.x - x - tema.hueco * 2)
            // Nunca se mete debajo del buscador: lo que no cabe se corta aquí. En
            // ventanas estrechas la cuenta de elementos asomaba por debajo de la
            // caja de buscar.
            width: cabe
            clip: true

            // Con la barra lateral plegada, su botón para sacarla, donde estaba.
            BotonIcono {
                id: sacarLateral
                anchors.verticalCenter: parent.verticalCenter
                visible: !ajustes.verLateral
                icono: "lateral"
                pista: qsTr("abrir la barra lateral") + ventana.tecla("lateral")
                onPulsado: ajustes.verLateral = true
            }
            Text {
                id: rotulo
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, titulo.cabe - (cuenta.visible ? cuenta.implicitWidth + titulo.spacing : 0)
                                - (guardarFiltro.visible ? guardarFiltro.width + titulo.spacing : 0)
                                - (sacarLateral.visible ? sacarLateral.width + titulo.spacing : 0))
                elide: Text.ElideRight
                text: ventana.tituloVista
                color: tema.texto
                font.pixelSize: tema.fuente * 1.15
                font.weight: Font.DemiBold
            }
            Text {
                id: cuenta
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: tema.fuente * 0.05
                text: Textos.elementos(modelo.total)
                // Primero se va la cuenta y luego se acorta el nombre.
                visible: titulo.cabe >= Math.min(rotulo.implicitWidth, tema.fuente * 6) + implicitWidth + titulo.spacing
                                        + (sacarLateral.visible ? sacarLateral.width + titulo.spacing : 0)
                color: tema.textoTenue
                font.pixelSize: tema.fuente * 0.92
            }
            // Guardar lo que se ve, al lado de su nombre: es donde se mira cuando
            // se acaba de filtrar. El «+» de la barra lateral hace lo mismo, pero
            // nadie lo relacionaba con el filtro que tenía puesto.
            Boton {
                id: guardarFiltro
                anchors.verticalCenter: parent.verticalCenter
                visible: ventana.hayFiltroGuardable
                altura: Math.round(tema.fuente * 1.9)
                icono: "dinamica"
                // Con poco sitio, solo el icono y la frase en su pista: el nombre
                // de lo que se mira no se puede quedar en nada por un botón.
                readonly property bool holgado: titulo.cabe > rotulo.implicitWidth + cuenta.implicitWidth
                                                            + tema.fuente * 14
                texto: holgado ? qsTr("guardar como carpeta") : ""
                onEncimaChanged: encima && !holgado
                                 ? ventana.pistas.mostrar(guardarFiltro, qsTr("guardar como carpeta dinámica"))
                                 : ventana.pistas.ocultar(guardarFiltro)
                onPulsado: ventana.guardarComoDinamica()
            }
        }

        // ------------------------------------------------------ cómo se mira
        Row {
            id: derecha
            anchors.right: parent.right
            // El mismo aire a la derecha del último botón que encima y debajo.
            anchors.rightMargin: Math.round((barra.altoArriba - tema.fuente * 1.8) / 2)
            height: barra.altoArriba
            spacing: tema.hueco * 0.6

            // En ventanas estrechas no cabe todo. Lo que se recoge, por orden:
            // la barra del tamaño (queda en los filtros y en Ctrl+rueda),
            // el buscador se estrecha, luego se van las tres vistas (siguen en
            // Ctrl+L) y al final el buscador queda en una lupa que lo abre en el
            // sitio del título. Antes los botones se metían por debajo del título.
            readonly property real minimoTitulo: tema.fuente * 3.5
            readonly property real minimoCaja: tema.fuente * 6.5
            /// Muy estrecha: «orden» y «filtros» se quedan en su icono.
            readonly property bool compacta: barra.anchoAbierta < tema.fuente * 40
            readonly property real fijos: {
                let s = 0
                for (let i = 0; i < children.length; i++) {
                    const h = children[i]
                    if (h !== caja && h !== vistas && h !== zoom && h !== lupaSola && h.visible) s += h.width + spacing
                }
                return s
            }
            readonly property real libre: barra.anchoAbierta - tema.margen - tema.hueco - minimoTitulo - fijos
            readonly property bool conVistas: libre - (vistas.width + spacing) >= minimoCaja + spacing
            readonly property bool conCaja: libre - (conVistas ? vistas.width + spacing : 0) >= minimoCaja + spacing
            readonly property bool conZoom: disposicion.modo !== 2 && conVistas
                && libre - vistas.width - zoom.width - spacing * 2 >= tema.fuente * 14 + spacing
            /// Sin sitio, escribiendo: la caja sale igual, en el sitio del título.
            readonly property bool cajaAbierta: !conCaja && (campo.activeFocus || campo.text.length > 0)

            BotonIcono {
                id: lupaSola
                anchors.verticalCenter: parent.verticalCenter
                visible: !derecha.conCaja && !derecha.cajaAbierta
                icono: "buscar"
                pista: qsTr("buscar") + ventana.tecla("buscar")
                onPulsado: campo.forceActiveFocus()
            }

            // El buscador. Más estrecho que cuando iba centrado en la ventana: el
            // ayudante de debajo sí es ancho, que es donde hace falta leer.
            Rectangle {
                id: caja
                anchors.verticalCenter: parent.verticalCenter
                // Lo que dejen libre los demás botones y un mínimo para el nombre
                // de lo que se mira; en ventanas estrechas el buscador cede antes
                // que el título.
                visible: derecha.conCaja || derecha.cajaAbierta
                width: derecha.cajaAbierta
                       ? Math.max(derecha.minimoCaja, derecha.libre + derecha.minimoTitulo - tema.hueco)
                       : Math.max(derecha.minimoCaja,
                                  Math.min(tema.fuente * 22, barra.anchoAbierta * 0.3,
                                           derecha.libre - (derecha.conVistas ? vistas.width + derecha.spacing : 0)
                                           - (derecha.conZoom ? zoom.width + derecha.spacing : 0)
                                           - derecha.spacing))
                height: Math.round(tema.fuente * 2.3)
                radius: tema.radio
                color: tema.panel
                border.color: campo.activeFocus ? tema.seleccion : (sobreCaja.containsMouse ? tema.textoTenue : tema.borde)
                border.width: 1
                Behavior on border.color { ColorAnimation { duration: 90 * tema.ritmo } }

                // El anillo de foco: un halo del color de selección que se abre
                // alrededor al entrar a escribir y se recoge al salir.
                Rectangle {
                    readonly property real halo: Math.max(2, Math.round(tema.fuente * 0.25))
                    anchors.fill: parent
                    anchors.margins: campo.activeFocus ? -halo : 0
                    radius: parent.radius + (campo.activeFocus ? halo : 0)
                    color: "transparent"
                    border.color: tema.seleccion
                    border.width: halo
                    opacity: campo.activeFocus ? 0.35 : 0
                    Behavior on anchors.margins { NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 180 * tema.ritmo } }
                }

                MouseArea {
                    id: sobreCaja
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.IBeamCursor
                    onClicked: campo.forceActiveFocus()
                }

                Icono {
                    id: lupa
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: tema.hueco * 0.7
                    nombre: "buscar"
                    color: campo.activeFocus ? tema.seleccion : tema.textoTenue
                    width: Math.round(tema.fuente * 1.15)
                    height: width
                }

                TextInput {
                    id: campo
                    anchors.left: lupa.right
                    anchors.leftMargin: tema.hueco * 0.5
                    anchors.right: revelar.visible ? revelar.left : vaciar.visible ? vaciar.left : parent.right
                    anchors.rightMargin: tema.hueco * 0.5
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: tema.texto
                    selectionColor: tema.seleccion
                    selectedTextColor: tema.fondo
                    font.pixelSize: tema.fuente
                    // Buscar mientras se escribe, pero no en cada tecla: con
                    // 100.000 elementos, una consulta por pulsación deja la
                    // ventana pegajosa sin que se note por qué.
                    onTextEdited: rebote.restart()
                    // El ayudante de debajo se maneja desde aquí: el foco no sale del
                    // buscador mientras se elige una etiqueta.
                    Keys.onUpPressed: ventana.ayudante.mover(-1)
                    Keys.onDownPressed: ventana.ayudante.mover(1)
                    onAccepted: {
                        if (ventana.ayudante.aceptar()) {
                            cursorPosition = text.length
                            return
                        }
                        barra.buscar()
                        ventana.ayudante.cerrado = true
                    }
                    Keys.onEscapePressed: {
                        // Primero se cierra el ayudante; otro Esc vacía la búsqueda.
                        if (ventana.ayudante.abierto) {
                            ventana.ayudante.cerrado = true
                            return
                        }
                        barra.vaciarCaja()
                        focus = false
                    }
                    // Al irse, la caja vuelve a lo suyo.
                    onActiveFocusChanged: if (!activeFocus) barra.revelar(false)

                    Timer {
                        id: rebote
                        interval: 140
                        onTriggered: barra.buscar()
                    }

                    // La búsqueda cambia también por otros lados: un filtro, una
                    // carpeta dinámica, la papelera. Se vuelve a repartir, dejando
                    // en la caja lo que ya estaba tecleado en ella.
                    Connections {
                        target: ventana
                        function onTextoBusquedaChanged() {
                            if (Consulta.juntar(barra.ocultos, campo.text) !== ventana.textoBusqueda)
                                barra.repartir(Consulta.trozos(campo.text))
                        }
                    }
                }

                Text {
                    anchors.fill: campo
                    verticalAlignment: Text.AlignVCenter
                    visible: campo.text.length === 0 && !campo.activeFocus
                    elide: Text.ElideRight
                    text: qsTr("buscar, #etiqueta, tipo:vídeo…")
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente
                }

                // Los filtros que están actuando, escritos en la caja mientras se
                // mira: para copiarlos, corregirlos o saber qué hay puesto.
                BotonIcono {
                    id: revelar
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: vaciar.visible ? vaciar.left : parent.right
                    anchors.rightMargin: vaciar.visible ? 0 : tema.hueco * 0.3
                    visible: barra.ocultos.length > 0 || barra.revelado
                    icono: "filtro"
                    activo: barra.revelado
                    soloTinta: true
                    pista: barra.revelado ? qsTr("esconder los filtros") : qsTr("ver los filtros puestos, escritos")
                    onPulsado: barra.revelar(!barra.revelado)
                }

                BotonIcono {
                    id: vaciar
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: tema.hueco * 0.3
                    visible: campo.text.length > 0 || ventana.dinamicaActual.length > 0
                    icono: "cerrar"
                    pista: ventana.dinamicaActual.length > 0 ? qsTr("salir de la carpeta (Esc)")
                                                             : qsTr("vaciar la búsqueda (Esc)")
                    onPulsado: barra.vaciarCaja()
                }
            }

            // Las tres vistas, juntas en una pieza: se elige una de tres, no se
            // encienden y apagan por separado.
            Rectangle {
                id: vistas
                visible: derecha.conVistas && !derecha.cajaAbierta
                anchors.verticalCenter: parent.verticalCenter
                width: filaVistas.width + 2
                height: Math.round(tema.fuente * 2.3)
                radius: tema.radio
                color: "transparent"
                border.color: tema.borde
                border.width: 1

                // La marca de la vista puesta, una sola que se desliza de un botón
                // a otro: se ve el cambio, no solo el resultado.
                Rectangle {
                    id: marcaVista
                    readonly property Item puesto: {
                        for (let i = 0; i < botonesVista.count; i++) {
                            const b = botonesVista.itemAt(i)
                            if (b && b.activo) return b
                        }
                        return null
                    }
                    visible: puesto !== null && !tema.liquido
                    x: puesto ? filaVistas.x + puesto.x : 0
                    y: filaVistas.y
                    width: puesto ? puesto.width : 0
                    height: filaVistas.height
                    radius: tema.radio - 1
                    color: "transparent"
                    border.color: tema.seleccion
                    Behavior on x { NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: parent.radius - 1
                        color: tema.seleccion
                        opacity: 0.18
                    }
                }

                Row {
                    id: filaVistas
                    anchors.centerIn: parent
                    Repeater {
                        id: botonesVista
                        model: [
                            { modo: 1, icono: "justificado", pista: qsTr("justificado") + ventana.tecla("vistas") },
                            { modo: 0, icono: "cuadricula", pista: qsTr("cuadrícula") + ventana.tecla("vistas") },
                            { modo: 2, icono: "lista", pista: qsTr("lista") + ventana.tecla("vistas") }
                        ]
                        delegate: BotonIcono {
                            required property var modelData
                            altura: vistas.height - 2
                            width: Math.round(altura * 1.25)
                            icono: modelData.icono
                            pista: modelData.pista
                            activo: disposicion.modo === modelData.modo
                            soloTinta: true
                            onPulsado: disposicion.modo = modelData.modo
                        }
                    }
                }

                // Con vidrio líquido, la marca es una lupa encima de los iconos.
                Lente {
                    anchors.fill: filaVistas
                    fila: filaVistas
                    pieza: marcaVista.puesto
                    rozada: {
                        for (let i = 0; i < botonesVista.count; i++) {
                            const b = botonesVista.itemAt(i)
                            if (b && b.encima) return b
                        }
                        return null
                    }
                    detras: Vidrio {
                        fuente: ventana.escenaCristal
                        compartida: ventana.capturaEscena
                        radio: 0
                        refraccion: 0
                        dispersion: 0
                        brillo: 0
                        tinte: tema.vidrioDenso
                    }
                }
            }

            // El tamaño de las celdas: arrastrar, un clic en un punto o la rueda
            // encima. En lista no hay celdas que agrandar.
            Item {
                id: zoom
                visible: derecha.conZoom && !derecha.cajaAbierta
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(tema.fuente * 7)
                height: Math.round(tema.fuente * 2)
                readonly property real mando: Math.round(tema.fuente * 0.95)
                readonly property real v: (ventana.celda - ventana.celdaMin) / (ventana.celdaMax - ventana.celdaMin)
                function poner(x) {
                    const t = Math.max(0, Math.min(1, (x - mando / 2) / (width - mando)))
                    ventana.celda = Math.round((ventana.celdaMin + t * (ventana.celdaMax - ventana.celdaMin)) / 5) * 5
                }

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: Math.max(2, Math.round(tema.fuente * 0.22))
                    radius: height / 2
                    color: tema.textoTenue
                    opacity: 0.45
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: bola.x + bola.width / 2
                    height: Math.max(2, Math.round(tema.fuente * 0.22))
                    radius: height / 2
                    color: tema.seleccion
                }
                Rectangle {
                    id: bola
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.max(0, Math.min(1, zoom.v)) * (zoom.width - width)
                    width: zoom.mando
                    height: width
                    radius: width / 2
                    color: tema.texto
                    scale: ratonZoom.pressed ? 1.2 : ratonZoom.containsMouse ? 1.1 : 1
                    Behavior on scale { NumberAnimation { duration: 90 * tema.ritmo } }
                }
                MouseArea {
                    id: ratonZoom
                    anchors.fill: parent
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: function (e) { zoom.poner(e.x) }
                    onPositionChanged: function (e) { if (pressed) zoom.poner(e.x) }
                    onWheel: function (r) { ventana.pasoCelda(r.angleDelta.y > 0 ? 1 : -1) }
                    onContainsMouseChanged: containsMouse
                        ? ventana.pistas.mostrar(zoom, qsTr("tamaño de las celdas (Ctrl+rueda)"))
                        : ventana.pistas.ocultar(zoom)
                }
            }

            Chip {
                anchors.verticalCenter: parent.verticalCenter
                soloIcono: derecha.compacta
                titulo: qsTr("orden")
                icono: "orden"
                campo: "orden"
                opciones: [
                    { texto: qsTr("a mano"), valor: "" },
                    { texto: qsTr("recientes"), valor: "recientes" },
                    { texto: qsTr("antiguos"), valor: "antiguos" },
                    { texto: qsTr("nombre"), valor: "nombre" },
                    { texto: qsTr("peso"), valor: "peso" },
                    { texto: qsTr("estrellas"), valor: "estrellas" },
                    { texto: qsTr("azar"), valor: "azar" }
                ]
                otrosNombres: ({
                    "nombre-desc": qsTr("nombre, de la Z a la A"),
                    "peso-asc": qsTr("peso, de menos a más"),
                    "estrellas-asc": qsTr("estrellas, de menos a más"),
                    "tipo": qsTr("tipo"),
                    "tipo-desc": qsTr("tipo, al revés"),
                    "medidas": qsTr("medidas"),
                    "medidas-asc": qsTr("medidas, de menos a más")
                })
            }

            Boton {
                anchors.verticalCenter: parent.verticalCenter
                icono: "ajustes"
                texto: derecha.compacta ? (barra.filtrosPuestos > 0 ? String(barra.filtrosPuestos) : "")
                       : barra.filtrosPuestos > 0 ? qsTr("filtros · %1").arg(barra.filtrosPuestos)
                                                  : qsTr("filtros")
                pista: derecha.compacta ? qsTr("filtros") : ""
                altura: Math.round(tema.fuente * 2)
                discreto: !ventana.verFiltros && barra.filtrosPuestos === 0
                activo: ventana.verFiltros || barra.filtrosPuestos > 0
                onPulsado: ventana.verFiltros = !ventana.verFiltros
            }

            Rectangle { width: 1; height: tema.fuente * 1.4; color: tema.borde; anchors.verticalCenter: parent.verticalCenter }

            BotonIcono {
                id: botonImportar
                anchors.verticalCenter: parent.verticalCenter
                icono: "importar"
                pista: qsTr("importar, pegar, capturar…")
                onPulsado: ventana.abrirMenuImportar(botonImportar)
            }
            // En la papelera, borrar de verdad: el único botón de este programa
            // que no tiene vuelta atrás, y por eso solo aparece donde hace algo.
            Boton {
                anchors.verticalCenter: parent.verticalCenter
                texto: qsTr("vaciar papelera")
                altura: Math.round(tema.fuente * 2)
                visible: ventana.enPapelera && nucleo.tirados > 0
                onPulsado: ventana.pedirVaciarPapelera()
            }
            // El modo seguro, solo si hay algo marcado o si está puesto.
            BotonIcono {
                anchors.verticalCenter: parent.verticalCenter
                visible: ajustes.modoSeguro || nucleo.hayAdultos
                icono: ajustes.modoSeguro ? "escudo" : "ojo"
                activo: ajustes.modoSeguro
                pista: ajustes.modoSeguro ? qsTr("modo seguro: lo +18 sale difuminado")
                                          : qsTr("sin censura: se ve todo")
                onPulsado: ajustes.modoSeguro = !ajustes.modoSeguro
            }
            BotonIcono {
                anchors.verticalCenter: parent.verticalCenter
                icono: "video"
                activo: ajustes.videoAlPasar
                pista: ajustes.videoAlPasar ? qsTr("vídeo al dejar el ratón encima")
                                            : qsTr("vídeo quieto")
                onPulsado: ajustes.videoAlPasar = !ajustes.videoAlPasar
            }
            BotonIcono {
                anchors.verticalCenter: parent.verticalCenter
                icono: "panel"
                activo: ajustes.verInspector
                pista: (ajustes.verInspector ? qsTr("plegar el panel de detalle")
                                             : qsTr("abrir el panel de detalle")) + ventana.tecla("inspector")
                onPulsado: ajustes.verInspector = !ajustes.verInspector
            }
        }

        // --------------------------------------------------------- los filtros
        Item {
            id: filtros
            anchors { left: parent.left; right: parent.right }
            y: barra.altoArriba
            height: barra.altoFiltros
            visible: ventana.verFiltros

            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                anchors.leftMargin: tema.margen
                anchors.rightMargin: tema.margen
                height: 1
                color: tema.borde
            }

            Row {
                id: filaChips
                // Lo que falta (negativo) o sobra con cada chip en lo justo. Lo
                // que sobra es para las frases; si falta, los que no están
                // puestos se quedan en su icono.
                readonly property real sobra: {
                    let suma = 0
                    for (let i = 0; i < children.length; i++) {
                        const c = children[i]
                        if (c.minimo !== undefined) suma += c.minimo + spacing
                        else if (c.visible) suma += c.width + spacing
                    }
                    return filtros.width - tema.margen - tema.hueco * 2 - filaCeldas.width - suma
                }
                readonly property bool compacta: sobra < 0
                readonly property real topeFrase: {
                    let n = 0
                    for (let i = 0; i < children.length; i++)
                        if ((children[i].deFrase === true || children[i].varias === true) && children[i].puesto) n += 1
                    return Math.min(tema.fuente * 20, tema.fuente * 8 + Math.max(0, sobra) / Math.max(1, n))
                }
                anchors.verticalCenter: parent.verticalCenter
                x: tema.margen
                spacing: tema.hueco * 0.5

                Chip {
                    soloIcono: filaChips.compacta && !puesto
                    titulo: qsTr("tipo")
                    icono: "carpeta"
                    campo: "tipo"
                    varias: true
                    topeTexto: filaChips.topeFrase
                    opciones: [
                        { texto: qsTr("todo"), valor: "", icono: "todo" },
                        { texto: qsTr("imágenes"), valor: "imagen", icono: "cuadricula" },
                        { texto: qsTr("vídeos"), valor: "video", icono: "video" },
                        { texto: qsTr("audio"), valor: "audio", icono: "orden" },
                        { texto: qsTr("3D"), valor: "modelo", icono: "forma" },
                        { texto: qsTr("documentos"), valor: "documento", icono: "pegar" },
                        { texto: qsTr("fuentes"), valor: "tipografia", icono: "etiqueta" },
                        { texto: qsTr("RAW"), valor: "raw", icono: "captura" },
                        { texto: qsTr("páginas web"), valor: "web", icono: "externo" },
                        { texto: qsTr("lienzos"), valor: "lienzo", icono: "lienzo" }
                    ].filter(function (o) { return o.valor !== "lienzo" || complementos.activos.lienzo === true || ventana.lienzos.length > 0 })
                }
                Chip {
                    soloIcono: filaChips.compacta && !puesto
                    titulo: qsTr("etiquetas")
                    icono: "etiqueta"
                    campo: "etiqueta"
                    modo: "etiquetas"
                    topeTexto: filaChips.topeFrase
                }
                Chip {
                    soloIcono: filaChips.compacta && !puesto
                    titulo: qsTr("color")
                    icono: "color"
                    campo: "color"
                    modo: "color"
                }
                Chip {
                    soloIcono: filaChips.compacta && !puesto
                    titulo: qsTr("importado")
                    icono: "fecha"
                    campo: "fecha"
                    opciones: [
                        { texto: qsTr("cuando sea"), valor: "" },
                        { texto: qsTr("hoy"), valor: "hoy" },
                        { texto: qsTr("ayer"), valor: "ayer" },
                        { texto: qsTr("7 días"), valor: "7d" },
                        { texto: qsTr("30 días"), valor: "30d" },
                        { texto: qsTr("este año"), valor: "año" }
                    ]
                }
                Chip {
                    soloIcono: filaChips.compacta && !puesto
                    titulo: qsTr("estrellas")
                    icono: "estrella"
                    campo: "estrellas"
                    opciones: [
                        { texto: qsTr("todas"), valor: "" },
                        { texto: qsTr("sin estrellas"), valor: "0" },
                        { texto: "≥ 3", valor: ">=3" },
                        { texto: "≥ 4", valor: ">=4" },
                        { texto: "5", valor: "5" }
                    ]
                }
                Chip {
                    soloIcono: filaChips.compacta && !puesto
                    titulo: qsTr("forma")
                    icono: "forma"
                    campo: "orientacion"
                    opciones: [
                        { texto: qsTr("cualquiera"), valor: "" },
                        { texto: qsTr("apaisada"), valor: "apaisada" },
                        { texto: qsTr("vertical"), valor: "vertical" },
                        { texto: qsTr("cuadrada"), valor: "cuadrada" }
                    ]
                }
                Chip {
                    soloIcono: filaChips.compacta && !puesto
                    titulo: qsTr("repetidos")
                    icono: "repetidos"
                    campo: "repetidos"
                    interruptor: "si"
                }
                Chip {
                    soloIcono: filaChips.compacta && !puesto
                    titulo: qsTr("avanzado")
                    icono: "nodos"
                    modo: "grupos"
                    topeTexto: filaChips.topeFrase
                }
                // Mirando repetidos, la limpieza a un clic (solo copias exactas).
                Boton {
                    altura: Math.round(tema.fuente * 2)
                    visible: Consulta.leer(ventana.textoBusqueda, "repetidos") === "si"
                    texto: qsTr("quitar copias exactas")
                    onPulsado: nucleo.quitarCopiasExactas()
                }
            }

            // Cómo se pinta cada celda: con su nombre o sin él, y de qué tamaño.
            Row {
                id: filaCeldas
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: tema.hueco
                spacing: tema.hueco * 0.35

                Boton {
                    altura: Math.round(tema.fuente * 2)
                    discreto: true
                    texto: qsTr("nombres")
                    activo: ajustes.verNombres
                    visible: disposicion.modo !== 2
                    onPulsado: ajustes.verNombres = !ajustes.verNombres
                }
                BotonIcono {
                    icono: "menos"
                    visible: disposicion.modo !== 2 && !derecha.conZoom
                    pista: qsTr("celdas más pequeñas (Ctrl+rueda)")
                    onPulsado: ventana.pasoCelda(-1)
                }
                BotonIcono {
                    icono: "mas"
                    visible: disposicion.modo !== 2 && !derecha.conZoom
                    pista: qsTr("celdas más grandes (Ctrl+rueda)")
                    onPulsado: ventana.pasoCelda(1)
                }
            }
        }
    }
}
