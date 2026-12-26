// Los ajustes de quien está delante, y quién hizo esto.
//
// Una tarjeta en medio, como la de las etiquetas, con las páginas a la
// izquierda. Todo se aplica al tocarlo —no hay «guardar»—: lo que se mueve
// aquí se ve detrás en el acto, que es la mejor vista previa que hay. Se
// guarda en `~/.config/Grimorio/Grimorio.conf` (ver `ajustes.h`), no en el
// tema: el tema es dato del proyecto y esto es de cada uno.
//
// Antes era una sola página larga con todo en fila, rótulo tras rótulo, y se
// leía como un formulario de hacienda. Ahora cada tema tiene su página, y
// dentro de ella los ajustes van en grupos: una caja con filas separadas por
// una raya fina, el texto a la izquierda y el mando a la derecha. Las opciones
// de «una entre varias» son un selector de piezas pegadas con una marca que se
// desliza hasta la elegida, en vez de botones sueltos que no parecían ir juntos.
//
// Las medidas salen de la letra (`aire`) y no de `tema.hueco`: el tema papel
// lleva un hueco de 4 px para que las celdas vayan pegadas, y con eso las
// filas de aquí quedaban apretadísimas.
//
//   Ctrl+,   abrir y cerrar
import QtQuick
import "textos.js" as Textos

Item {
    id: panel
    anchors.fill: parent
    // Al cerrar se desvanece en vez de desaparecer de golpe. Cerrándose ya no
    // atiende a nada.
    visible: abierto || opacity > 0
    enabled: abierto
    opacity: abierto ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo; easing.type: Easing.OutQuad } }

    property bool abierto: false
    /// "general", "galeria", "atajos", "edicion", "complementos", "navegador", "versiones" o "acerca".
    property string pagina: "general"
    /// La letra con la que arrancó la ventana. Los textos de Qt Quick toman la
    /// letra al crearse y no se enteran si cambia después, así que un tema con
    /// otra letra la pone al volver a abrir; el resto del tema, al momento.
    property string letraAlAbrir: ""
    function nombreLuz(n) {
        switch (n) {
        case "violeta": return qsTr("violeta")
        case "oceano": return qsTr("océano")
        case "bosque": return qsTr("bosque")
        case "ambar": return qsTr("ámbar")
        case "rosa": return qsTr("rosa")
        case "grafito": return qsTr("grafito")
        case "nada": return qsTr("sin luz")
        default: return n
        }
    }
    Component.onCompleted: letraAlAbrir = tema.letra

    /// El espacio de respirar de todo el panel.
    readonly property real aire: Math.round(tema.fuente * 0.9)
    /// Las esquinas de las cajas: las del tema, un poco más suaves.
    readonly property real esquina: tema.radio + Math.round(tema.fuente * 0.2)
    /// Hay una versión nueva, o se está instalando.
    readonly property bool hayVersion: novedades.nueva.length > 0 || novedades.fase.length > 0

    readonly property var paginas: [
        { clave: "general", texto: qsTr("general"), icono: "engranaje",
          lema: qsTr("cómo se ve Grimorio, en qué idioma y a qué tamaño") },
        { clave: "galeria", texto: qsTr("galería"), icono: "cuadricula",
          lema: qsTr("las celdas, los vídeos y lo que se difumina") },
        { clave: "atajos", texto: qsTr("atajos"), icono: "teclado",
          lema: qsTr("pincha una tecla para cambiarla por otra") },
        { clave: "edicion", texto: qsTr("pilas y editor"), icono: "pila",
          lema: qsTr("qué pasa al tirar versiones y cómo se recorta un vídeo") },
        { clave: "complementos", texto: qsTr("complementos"), icono: "complemento",
          lema: qsTr("lo que Grimorio sabe hacer de más; enciende solo lo que uses") },
        { clave: "navegador", texto: qsTr("navegador"), icono: "externo",
          lema: qsTr("guardar desde Brave, Chrome y compañía con un clic") },
        { clave: "versiones", texto: qsTr("versiones"), icono: "importar",
          lema: qsTr("cuándo te avisa Grimorio de que hay una nueva") },
        { clave: "acerca", texto: qsTr("acerca de"), icono: "info", lema: "" }
    ]
    readonly property var paginaActual: {
        for (let i = 0; i < paginas.length; i++)
            if (paginas[i].clave === pagina) return paginas[i]
        return paginas[0]
    }

    // Esc lo cierra desde el atajo de la ventana, que es quien se lleva la
    // tecla antes que nadie.
    function abrir(p) {
        pagina = p
        abierto = true
    }
    function cerrar() {
        abierto = false
        ventana.devolverTeclas()
    }

    onPaginaChanged: {
        hoja.contentY = 0
        entrada.restart()
    }
    onAbiertoChanged: if (abierto) {
        hoja.contentY = 0
        entrada.restart()
    }

    // ------------------------------------------------------------ piezas

    // Una caja de ajustes con su rótulo encima. Lo que se mete dentro va en
    // columna, y cada fila pinta su raya de arriba menos la primera.
    component Grupo: Column {
        id: grupo
        property string titulo: ""
        default property alias filas: lista.data
        width: parent ? parent.width : 0
        spacing: Math.round(panel.aire * 0.55)

        Text {
            visible: grupo.titulo.length > 0
            leftPadding: Math.round(panel.aire * 0.25)
            text: grupo.titulo
            color: tema.textoTenue
            font.pixelSize: Math.round(tema.fuente * 0.78)
            font.weight: Font.DemiBold
            font.letterSpacing: tema.fuente * 0.09
            font.capitalization: Font.AllUppercase
        }
        Rectangle {
            width: parent.width
            height: lista.height
            radius: panel.esquina
            color: tema.fondo
            border.color: tema.borde
            border.width: 1
            Column {
                id: lista
                width: parent.width
            }
        }
    }

    // Una fila: el título y su explicación a la izquierda, el mando a la
    // derecha (o debajo, con `debajo`, para los selectores anchos). Con
    // `pulsable`, la fila entera responde: en un interruptor nadie apunta a
    // la llavecita.
    component Fila: Item {
        id: fila
        property string titulo: ""
        property string detalle: ""
        property bool debajo: false
        property bool pulsable: false
        /// El título en tenue y el valor en claro: para los datos de «acerca de».
        property bool dato: false
        default property alias control: lado.data
        signal pulsada()

        width: parent ? parent.width : 0
        height: (debajo ? textosFila.height + Math.round(panel.aire * 0.7) + lado.height
                        : Math.max(textosFila.height, lado.height)) + panel.aire * (dato ? 1.5 : 2)

        Rectangle {
            visible: !fila.Positioner.isFirstItem
            anchors { left: parent.left; right: parent.right; top: parent.top }
            anchors.leftMargin: panel.aire * 1.2
            anchors.rightMargin: panel.aire * 1.2
            height: 1
            color: tema.borde
        }

        // El velo de encima, solo si toda la fila hace algo.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: panel.esquina - 1
            color: tema.texto
            opacity: fila.pulsable && raton.containsMouse ? tema.realce * 0.5 : 0
            Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
        }

        Column {
            id: textosFila
            x: panel.aire * 1.2
            y: fila.debajo ? panel.aire
                           : Math.round((fila.height - height) / 2)
            width: fila.debajo ? fila.width - panel.aire * 2.4
                               : fila.width - panel.aire * 3.4 - lado.width
            spacing: Math.round(tema.fuente * 0.2)
            Text {
                width: parent.width
                text: fila.titulo
                color: fila.dato ? tema.textoTenue : tema.texto
                font.pixelSize: tema.fuente
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                visible: fila.detalle.length > 0
                text: fila.detalle
                color: tema.textoTenue
                font.pixelSize: Math.round(tema.fuente * 0.85)
                lineHeight: 1.1
                wrapMode: Text.Wrap
            }
        }

        MouseArea {
            id: raton
            anchors.fill: parent
            enabled: fila.pulsable
            hoverEnabled: true
            cursorShape: fila.pulsable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: fila.pulsada()
        }

        // Encima de la zona de la fila, para que sus botones reciban el clic.
        Item {
            id: lado
            x: fila.debajo ? panel.aire * 1.2 : fila.width - width - panel.aire * 1.2
            y: fila.debajo ? textosFila.y + textosFila.height + Math.round(panel.aire * 0.7)
                           : Math.round((fila.height - height) / 2)
            width: childrenRect.width
            height: childrenRect.height
        }
    }

    // La llave de encender y apagar.
    component Llave: Rectangle {
        id: llave
        property bool puesto: false
        width: Math.round(tema.fuente * 2.7)
        height: Math.round(tema.fuente * 1.5)
        radius: height / 2
        color: puesto ? tema.seleccion : tema.panel
        border.color: puesto ? tema.seleccion : tema.borde
        border.width: 1
        Behavior on color { ColorAnimation { duration: 140 * tema.ritmo } }

        Rectangle {
            // Como la lente: la cabeza sale antes y la cola la sigue, y por el
            // camino la bola se estira y adelgaza como una gota.
            readonly property real lado: parent.height - 6
            readonly property real destino: llave.puesto ? llave.width - lado - 3 : 3
            property real cabeza: destino
            property real cola: destino
            Behavior on cabeza { NumberAnimation { duration: 150 * tema.ritmo; easing.type: Easing.OutCubic } }
            Behavior on cola { NumberAnimation { duration: 320 * tema.ritmo; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            x: Math.min(cabeza, cola)
            width: lado + Math.abs(cabeza - cola)
            height: lado - Math.min(lado * 0.28, Math.abs(cabeza - cola) * 0.4)
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            color: llave.puesto ? tema.fondo : tema.textoTenue
        }
    }

    // Un interruptor: una fila entera que se pulsa, con su llave.
    component Interruptor: Fila {
        id: inter
        property bool puesto: false
        signal cambiado(bool v)
        pulsable: true
        onPulsada: inter.cambiado(!inter.puesto)
        Llave { puesto: inter.puesto }
    }

    // Un dato que se escribe: se guarda al pulsar Intro o al salir.
    component CampoIa: Rectangle {
        id: cia
        property string inicial: ""
        property string pista: ""
        property bool secreto: false
        signal puesto(string v)
        function vaciar() { dentroIa.text = "" }
        width: Math.round(tema.fuente * 17)
        height: Math.round(tema.fuente * 2.1)
        radius: tema.radio
        color: tema.panel
        border.color: dentroIa.activeFocus ? tema.seleccion : tema.borde
        border.width: 1
        onInicialChanged: if (!dentroIa.activeFocus) dentroIa.text = inicial
        Component.onCompleted: dentroIa.text = inicial
        TextInput {
            id: dentroIa
            anchors.fill: parent
            anchors.leftMargin: Math.round(tema.fuente * 0.6)
            anchors.rightMargin: anchors.leftMargin
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            echoMode: cia.secreto ? TextInput.Password : TextInput.Normal
            color: tema.texto
            selectionColor: tema.seleccion
            selectedTextColor: tema.fondo
            font.pixelSize: tema.fuente
            onEditingFinished: if (text.trim() !== cia.inicial) cia.puesto(text.trim())
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: parent.text.length === 0
                text: cia.pista
                color: tema.textoTenue
                font.pixelSize: tema.fuente
            }
        }
    }

    // Una entre varias: piezas pegadas en una sola caja y la marca de la
    // elegida, que se desliza de una a otra.
    component Segmentos: Rectangle {
        id: seg
        /// [{ valor, texto }]
        property var opciones: []
        property var valor
        signal elegido(var v)

        function igual(a, b) {
            return typeof a === "number" && typeof b === "number" ? Math.abs(a - b) < 0.001 : a === b
        }
        readonly property int activo: {
            for (let i = 0; i < opciones.length; i++)
                if (igual(opciones[i].valor, valor)) return i
            return -1
        }
        readonly property Item piezaActiva: repetidor.count > 0 && activo >= 0 ? repetidor.itemAt(activo) : null

        width: filaSeg.width + 6
        height: Math.round(tema.fuente * 2.2)
        radius: panel.esquina
        color: tema.panel
        border.color: tema.borde
        border.width: 1

        Item {
            id: marca
            visible: seg.piezaActiva !== null && !tema.liquido
            x: 3 + (seg.piezaActiva ? seg.piezaActiva.x : 0)
            y: 3
            width: seg.piezaActiva ? seg.piezaActiva.width : 0
            height: seg.height - 6
            Behavior on x { NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutCubic } }
            Rectangle {
                anchors.fill: parent
                radius: Math.max(0, panel.esquina - 2)
                color: tema.fondo
                border.color: tema.seleccion
                border.width: 1
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, panel.esquina - 3)
                color: tema.seleccion
                opacity: 0.14
            }
        }

        Row {
            id: filaSeg
            x: 3
            y: 3
            Repeater {
                id: repetidor
                model: seg.opciones
                delegate: Item {
                    id: pieza
                    required property var modelData
                    required property int index
                    readonly property bool elegida: seg.activo === index
                    readonly property bool encima: toque.containsMouse
                    width: Math.max(Math.round(tema.fuente * 2.6), rotulo.implicitWidth + panel.aire * 1.6)
                    height: seg.height - 6

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.max(0, panel.esquina - 2)
                        color: tema.texto
                        // Con la lente, quien avisa es ella, que se asoma.
                        opacity: !pieza.elegida && toque.containsMouse && !tema.liquido ? tema.realce : 0
                        Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
                    }
                    Text {
                        id: rotulo
                        anchors.centerIn: parent
                        text: pieza.modelData.texto
                        color: pieza.elegida ? tema.seleccion : tema.texto
                        font.pixelSize: Math.round(tema.fuente * 0.95)
                        font.weight: pieza.elegida ? Font.DemiBold : Font.Normal
                        Behavior on color { ColorAnimation { duration: 140 * tema.ritmo } }
                    }
                    MouseArea {
                        id: toque
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: seg.elegido(pieza.modelData.valor)
                    }
                }
            }
        }

        Lente {
            anchors.fill: filaSeg
            fila: filaSeg
            pieza: seg.piezaActiva
            rozada: {
                for (let i = 0; i < repetidor.count; i++) {
                    const p = repetidor.itemAt(i)
                    if (p && p.encima) return p
                }
                return null
            }
            detras: Rectangle { color: tema.panel }
        }
    }

    // Un complemento: lo que hace, visto, y su llave. Si le falta algo por
    // bajar, en vez de la llave va el botón que lo baja, y dice cuánto es.
    component Complemento: Column {
        id: comp
        required property var modelData
        spacing: Math.round(panel.aire * 0.6)

        Image {
            width: parent.width
            height: Math.round(width * 214 / 360)
            source: comp.modelData.escena
            sourceSize.width: 720
            smooth: true
            mipmap: true
            opacity: comp.modelData.puesto && comp.modelData.falta === 0 ? 1 : 0.55
            Behavior on opacity { NumberAnimation { duration: 180 * tema.ritmo } }
        }
        Item {
            width: parent.width
            height: Math.max(nombreComp.height, mando.height)
            Text {
                id: nombreComp
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - mando.width - panel.aire
                elide: Text.ElideRight
                text: comp.modelData.nombre.charAt(0).toUpperCase() + comp.modelData.nombre.slice(1)
                color: tema.texto
                font.pixelSize: Math.round(tema.fuente * 1.1)
                font.weight: Font.DemiBold
            }
            Item {
                id: mando
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                readonly property Item puesto: comp.modelData.falta > 0 ? bajarComp : llaveComp
                width: puesto.width
                height: puesto.height
                Llave {
                    id: llaveComp
                    visible: comp.modelData.falta === 0
                    puesto: comp.modelData.puesto
                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Math.round(panel.aire * 0.5)
                        cursorShape: Qt.PointingHandCursor
                        onClicked: complementos.encender(comp.modelData.id, !comp.modelData.puesto)
                    }
                }
                Boton {
                    id: bajarComp
                    centrado: false
                    visible: comp.modelData.falta > 0
                    enabled: !comp.modelData.bajando
                    texto: comp.modelData.bajando ? Math.round(comp.modelData.progreso * 100) + " %"
                                                  : qsTr("instalar · %1 MB").arg(comp.modelData.falta)
                    onPulsado: complementos.instalar(comp.modelData.id)
                }
            }
        }
        // Si lleva IA y cuál. La que hay que poner es también el camino a
        // ponerla.
        Item {
            id: conIa
            readonly property bool pendiente: comp.modelData.ia === "tuya" && ia.pega.length > 0
            width: parent.width
            height: lineaIa.height
            Row {
                id: lineaIa
                spacing: Math.round(panel.aire * 0.4)
                Icono {
                    visible: comp.modelData.ia.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(tema.fuente * 1.05)
                    height: width
                    nombre: "ia"
                    color: textoIa.color
                }
                Text {
                    id: textoIa
                    text: comp.modelData.ia === "tuya" ? (conIa.pendiente ? qsTr("requiere IA · ponerla") : qsTr("requiere IA · lista"))
                        : comp.modelData.ia === "local" ? qsTr("IA incluida, en tu ordenador")
                                                        : qsTr("sin IA")
                    color: conIa.pendiente ? tema.seleccion : tema.textoTenue
                    font.pixelSize: Math.round(tema.fuente * 0.85)
                }
            }
            MouseArea {
                anchors.fill: lineaIa
                enabled: conIa.pendiente
                cursorShape: Qt.PointingHandCursor
                onClicked: hoja.contentY = Math.max(0, Math.min(grupoIa.mapToItem(hoja.contentItem, 0, 0).y - tema.fuente * 2, hoja.contentHeight - hoja.height))
            }
        }
        Text {
            width: parent.width
            text: comp.modelData.frase
            color: tema.texto
            font.pixelSize: Math.round(tema.fuente * 0.95)
            wrapMode: Text.Wrap
        }
        Text {
            width: parent.width
            text: comp.modelData.detalle
            color: tema.textoTenue
            font.pixelSize: Math.round(tema.fuente * 0.85)
            lineHeight: 1.1
            wrapMode: Text.Wrap
        }
        Text {
            width: parent.width
            visible: text.length > 0 && comp.modelData.puesto
            text: comp.modelData.estado
            color: tema.seleccion
            font.pixelSize: Math.round(tema.fuente * 0.85)
            wrapMode: Text.Wrap
        }
        // La biblioteca entera solo si se pide: en una grande son horas de
        // procesador.
        Boton {
            centrado: false
            visible: comp.modelData.id === "parecidas" && comp.modelData.puesto && comp.modelData.falta === 0
                     && (parecidas.recorriendo || parecidas.miradas < parecidas.enTotal)
            texto: parecidas.recorriendo ? qsTr("parar") : qsTr("recorrer la biblioteca entera")
            pista: parecidas.recorriendo ? "" : parecidas.minutos > 0 ? qsTr("unos %1 min, por detrás; se puede parar").arg(parecidas.minutos)
                                                                      : qsTr("menos de un minuto")
            onPulsado: parecidas.recorriendo ? parecidas.detener() : parecidas.recorrer()
        }
        // Encenderlo vale para lo que entre desde ahora; lo de antes se lee
        // cuando se pide, porque escribe en muchas notas de una vez.
        Boton {
            centrado: false
            visible: comp.modelData.id === "generada" && comp.modelData.puesto
            texto: qsTr("leer las que ya tengo")
            onPulsado: { panel.cerrar(); nucleo.leerGeneracion([]) }
        }
    }

    // Lo de la versión nueva: arriba del todo, con el color de la selección.
    // Abajo, como una fila más, no la veía nadie.
    component TarjetaVersion: Rectangle {
        id: tv
        readonly property bool enMarcha: novedades.fase.length > 0
        visible: panel.hayVersion
        width: parent ? parent.width : 0
        height: visible ? contenidoVersion.height + panel.aire * 2.6 : 0
        radius: panel.esquina
        color: "transparent"
        border.color: tema.seleccion
        border.width: Math.max(1, Math.round(tema.fuente * 0.12))

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: tema.seleccion
            opacity: tema.realce * 1.5
        }

        Column {
            id: contenidoVersion
            anchors { left: parent.left; right: parent.right; top: parent.top }
            anchors.margins: panel.aire * 1.3
            spacing: Math.round(panel.aire * 0.7)

            Row {
                spacing: Math.round(panel.aire * 0.6)
                Icono {
                    anchors.verticalCenter: parent.verticalCenter
                    nombre: "importar"
                    color: tema.seleccion
                    width: Math.round(tema.fuente * 1.4)
                    height: width
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Grimorio %1 está disponible").arg(novedades.nueva)
                    color: tema.texto
                    font.pixelSize: Math.round(tema.fuente * 1.25)
                    font.weight: Font.DemiBold
                }
            }
            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: tv.enMarcha
                      ? (novedades.fase === "bajando"
                         ? (novedades.progreso >= 0
                            ? qsTr("bajando… %1 %").arg(Math.round(novedades.progreso * 100))
                            : qsTr("bajando…"))
                         : qsTr("instalando; Grimorio se cierra y se vuelve a abrir solo"))
                      : novedades.instalable
                        ? qsTr("tienes la %1. Se baja de las publicadas, se comprueba que es la misma y se instala; Grimorio se vuelve a abrir solo, con esta biblioteca.").arg(novedades.actual)
                        : qsTr("tienes la %1. Se abre la página de descargas para bajar la nueva.").arg(novedades.actual)
                color: tema.textoTenue
                font.pixelSize: Math.round(tema.fuente * 0.95)
            }

            // Si el intento anterior falló, aquí y no solo abajo: la barra de
            // estado queda tapada por este panel.
            Text {
                visible: novedades.error.length > 0 && !tv.enMarcha
                width: parent.width
                wrapMode: Text.WordWrap
                text: qsTr("no se ha podido actualizar: %1").arg(novedades.error)
                color: tema.seleccion
                font.pixelSize: Math.round(tema.fuente * 0.95)
                font.weight: Font.DemiBold
            }

            // Lo bajado.
            Rectangle {
                visible: novedades.fase === "bajando"
                width: parent.width
                height: Math.max(3, Math.round(tema.fuente * 0.35))
                radius: height / 2
                color: tema.borde
                Rectangle {
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    radius: parent.radius
                    width: novedades.progreso > 0 ? parent.width * Math.min(1, novedades.progreso) : 0
                    color: tema.seleccion
                    Behavior on width { NumberAnimation { duration: 120 * tema.ritmo } }
                }
            }

            Row {
                spacing: Math.round(panel.aire * 0.6)
                visible: !tv.enMarcha
                Boton {
                    principal: true
                    altura: Math.round(tema.fuente * 2.4)
                    icono: "importar"
                    texto: novedades.instalable ? qsTr("actualizar ahora") : qsTr("descargar")
                    onPulsado: novedades.actualizar()
                }
                Boton {
                    visible: novedades.instalable
                    altura: Math.round(tema.fuente * 2.4)
                    texto: qsTr("ver la página")
                    onPulsado: novedades.abrir()
                }
                Boton {
                    altura: Math.round(tema.fuente * 2.4)
                    texto: qsTr("ahora no")
                    onPulsado: novedades.ignorar()
                }
            }
        }
    }

    // Una página de la izquierda.
    component Entrada: Item {
        id: entradaIndice
        required property var modelData
        readonly property bool activa: panel.pagina === modelData.clave
        /// El punto de «hay algo nuevo aquí».
        readonly property bool aviso: (modelData.clave === "versiones" && panel.hayVersion)
                                      || (modelData.clave === "navegador" && puerta.extensionVieja)
        width: parent ? parent.width : 0
        height: Math.round(tema.fuente * 2.5)

        readonly property bool encima: toqueEntrada.containsMouse
        Rectangle {
            anchors.fill: parent
            radius: panel.esquina
            // Con vidrio líquido la elegida la marca la lente (Lente.qml).
            color: entradaIndice.activa ? tema.seleccion : tema.texto
            opacity: entradaIndice.activa ? (tema.liquido ? 0 : 0.13)
                     : (toqueEntrada.pressed ? tema.realce * 1.6
                        : (toqueEntrada.containsMouse ? tema.realce : 0))
            Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
        }
        // La raya de la elegida, en el borde.
        Rectangle {
            visible: !tema.liquido
            anchors.verticalCenter: parent.verticalCenter
            x: 0
            width: Math.max(2, Math.round(tema.fuente * 0.22))
            height: entradaIndice.activa ? Math.round(parent.height * 0.55) : 0
            radius: width / 2
            color: tema.seleccion
            Behavior on height { NumberAnimation { duration: 160 * tema.ritmo; easing.type: Easing.OutCubic } }
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(panel.aire * 0.9)
            spacing: Math.round(panel.aire * 0.65)
            Icono {
                anchors.verticalCenter: parent.verticalCenter
                nombre: entradaIndice.modelData.icono
                color: entradaIndice.activa ? tema.seleccion : tema.textoTenue
                width: Math.round(tema.fuente * 1.25)
                height: width
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: entradaIndice.modelData.texto
                color: entradaIndice.activa ? tema.seleccion : tema.texto
                font.pixelSize: tema.fuente
                font.weight: entradaIndice.activa ? Font.DemiBold : Font.Normal
            }
        }
        Rectangle {
            visible: entradaIndice.aviso
            anchors { right: parent.right; rightMargin: panel.aire; verticalCenter: parent.verticalCenter }
            width: Math.round(tema.fuente * 0.55)
            height: width
            radius: width / 2
            color: tema.seleccion
        }
        MouseArea {
            id: toqueEntrada
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: panel.pagina = entradaIndice.modelData.clave
        }
    }

    // Un atajo: se pincha su tecla, se pulsa la nueva y ya está. Esc lo deja
    // como estaba.
    component FilaAtajo: Fila {
        id: fa
        required property var modelData
        property string queja: ""
        titulo: modelData.texto
        detalle: queja
        pulsable: true
        onPulsada: captor.forceActiveFocus()

        Row {
            spacing: Math.round(panel.aire * 0.5)
            BotonIcono {
                centrado: false
                anchors.verticalCenter: parent.verticalCenter
                visible: ventana.teclado.cambiado(fa.modelData.clave) && !captor.activeFocus
                icono: "restablecer"
                pista: qsTr("como venía")
                onPulsado: fa.queja = ventana.teclado.restablecer(fa.modelData.clave)
            }
            Rectangle {
                id: captor
                width: Math.max(Math.round(tema.fuente * 3), rotuloTecla.implicitWidth + panel.aire * 1.4)
                height: Math.round(tema.fuente * 2)
                radius: tema.radio
                color: tema.panel
                border.width: 1
                border.color: activeFocus ? tema.seleccion : tema.borde
                activeFocusOnTab: true
                onActiveFocusChanged: if (activeFocus) fa.queja = ""

                // Los atajos de la ventana se llevan la tecla antes que nadie,
                // salvo que quien tiene el foco diga que es suya.
                Keys.onShortcutOverride: function (e) { e.accepted = true }
                Keys.onPressed: function (e) {
                    e.accepted = true
                    if (e.key === Qt.Key_Escape) { focus = false; return }
                    const t = ajustes.nombreDeTecla(e.key, e.modifiers)
                    // Solo Ctrl o Mayús: todavía está componiéndola.
                    if (t.length === 0) return
                    fa.queja = ventana.teclado.poner(fa.modelData.clave, t)
                    if (fa.queja.length === 0) focus = false
                }
                Text {
                    id: rotuloTecla
                    anchors.centerIn: parent
                    text: captor.activeFocus ? qsTr("pulsa las teclas…")
                                             : ventana.teclado.rotulo(fa.modelData.clave)
                    color: captor.activeFocus ? tema.seleccion
                           : ventana.teclado.cambiado(fa.modelData.clave) ? tema.seleccion : tema.texto
                    font.pixelSize: Math.round(tema.fuente * 0.92)
                    font.weight: Font.Medium
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: captor.forceActiveFocus()
                }
            }
        }
    }

    // El valor de un dato, a la derecha de su fila.
    component Valor: Text {
        width: Math.min(implicitWidth, Math.round(tema.fuente * 22))
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideMiddle
        color: tema.texto
        font.pixelSize: tema.fuente
    }

    // ------------------------------------------------------------ el panel

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: panel.cerrar()
        // La rueda que sobra al llegar al final de una página no baja la
        // galería de detrás.
        onWheel: function (rueda) { rueda.accepted = true }
    }

    Rectangle {
        anchors.fill: parent
        color: tema.fondo
        opacity: 0.75
    }

    // La sombra, fuera: la tarjeta recorta lo suyo y se la comería.
    Cristal {
        parte: "sombra"
        altura: 2
        radio: tarjeta.radius
        visible: tarjeta.visible
        x: tarjeta.x; y: tarjeta.y; width: tarjeta.width; height: tarjeta.height
        scale: tarjeta.scale; opacity: tarjeta.opacity
    }
    Rectangle {
        id: tarjeta
        Cristal {
            id: cristalTarjeta
            anchors.fill: parent
            radio: parent.radius
            relleno: tema.panel
            marco: true
            altura: 2
            entrada: true
            desde: Item.Center
            parte: "cuerpo"
        }
        anchors.centerIn: parent
        // En píxeles enteros: la hoja se pinta en una capa, y con medio píxel
        // de más se perdía una fila de las letras.
        width: Math.round(Math.min(tema.fuente * 56, panel.width * 0.9))
        height: Math.round(Math.min(tema.fuente * 40, panel.height * 0.88))
        radius: Math.max(panel.esquina, tema.radioPanel)
        // El relleno, el filo y la sombra los pone el cristal de dentro.
        color: "transparent"
        border.color: tema.borde
        border.width: 0
        clip: true

        MouseArea { anchors.fill: parent }

        // ------------------------------------------------------ el índice
        Item {
            id: indice
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
            width: Math.round(tema.fuente * 14)

            // Un velo apenas más oscuro que la hoja, y una raya que los separa.
            Rectangle {
                id: veloIndice
                anchors.fill: parent
                anchors.margins: 1
                radius: panel.esquina
                color: tema.texto
                opacity: tema.realce * 0.35
            }
            Rectangle {
                anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                width: 1
                color: tema.borde
            }

            Text {
                id: tituloIndice
                x: Math.round(panel.aire * 1.9)
                y: Math.round(panel.aire * 1.4)
                bottomPadding: Math.round(panel.aire * 1.25)
                text: qsTr("Ajustes")
                color: tema.texto
                font.pixelSize: Math.round(tema.fuente * 1.3)
                font.weight: Font.DemiBold
            }
            Column {
                id: entradas
                anchors { left: parent.left; right: parent.right; top: tituloIndice.bottom }
                anchors.leftMargin: Math.round(panel.aire)
                anchors.rightMargin: Math.round(panel.aire)
                spacing: Math.round(panel.aire * 0.25)
                Repeater {
                    id: repetidorPaginas
                    model: panel.paginas
                    delegate: Entrada {}
                }
            }
            Lente {
                id: lenteIndice
                anchors.fill: entradas
                vertical: true
                esquina: panel.esquina
                fila: entradas
                velo: tema.marcador
                // Por la página y no por cuál dice `activa`: al cambiar, la
                // vieja deja de serlo antes de que lo sea la nueva, y en ese
                // instante sin ninguna la lente se apagaba y saltaba.
                pieza: {
                    const i = panel.paginas.findIndex(function (p) { return p.clave === panel.pagina })
                    return i >= 0 && i < repetidorPaginas.count ? repetidorPaginas.itemAt(i) : null
                }
                rozada: {
                    for (let i = 0; i < repetidorPaginas.count; i++) {
                        const p = repetidorPaginas.itemAt(i)
                        if (p && p.encima) return p
                    }
                    return null
                }
                // El mismo cristal de la tarjeta, por el trozo que cae debajo:
                // así la lente no se distingue de lo que tapa.
                detras: Item {
                    id: trasLente
                    ShaderEffectSource {
                        anchors.fill: parent
                        sourceItem: lenteIndice.visible ? cristalTarjeta : null
                        sourceRect: Qt.rect(entradas.x - lenteIndice.corto, entradas.y - lenteIndice.corto,
                                            trasLente.width, trasLente.height)
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: veloIndice.color
                        opacity: veloIndice.opacity
                    }
                }
            }

            // Abajo: qué versión es y cómo se vuelve aquí.
            Column {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                anchors.margins: panel.aire * 1.2
                anchors.leftMargin: panel.aire * 1.9
                spacing: Math.round(panel.aire * 0.5)
                Text {
                    text: "Grimorio " + versionGrimorio
                    color: tema.textoTenue
                    font.pixelSize: Math.round(tema.fuente * 0.85)
                }
                Row {
                    spacing: Math.round(panel.aire * 0.5)
                    Rectangle {
                        width: tecla.implicitWidth + panel.aire * 0.9
                        height: tecla.implicitHeight + panel.aire * 0.35
                        radius: Math.max(2, tema.radio * 0.6)
                        color: tema.fondo
                        border.color: tema.borde
                        Text {
                            id: tecla
                            anchors.centerIn: parent
                            text: ventana.teclado.rotulo("ajustes")
                            color: tema.textoTenue
                            font.pixelSize: Math.round(tema.fuente * 0.78)
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: qsTr("abre y cierra")
                        color: tema.textoTenue
                        font.pixelSize: Math.round(tema.fuente * 0.78)
                    }
                }
            }
        }

        // La cabecera de la página, quieta: lo que se desplaza va por debajo y no
        // se cruza con la × de cerrar.
        Column {
            id: cabeceraHoja
            visible: panel.pagina !== "acerca"
            anchors { top: parent.top; left: indice.right; right: parent.right }
            anchors.topMargin: Math.round(panel.aire * 1.6)
            anchors.leftMargin: panel.aire * 2.2
            anchors.rightMargin: panel.aire * 4.7
            height: Math.ceil(implicitHeight)
            spacing: Math.round(tema.fuente * 0.3)
            Text {
                // Mayúscula solo la primera: «Pilas y editor».
                text: panel.paginaActual.texto.charAt(0).toUpperCase()
                      + panel.paginaActual.texto.slice(1)
                color: tema.texto
                font.pixelSize: Math.round(tema.fuente * 1.55)
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                visible: text.length > 0
                text: panel.paginaActual.lema
                color: tema.textoTenue
                font.pixelSize: Math.round(tema.fuente * 0.95)
                wrapMode: Text.Wrap
            }
        }

        // ------------------------------------------------------ la hoja
        Flickable {
            id: hoja
            anchors {
                top: cabeceraHoja.visible ? cabeceraHoja.bottom : parent.top
                bottom: parent.bottom
                left: indice.right; right: parent.right
                // Con aire a los dos lados: las cajas no llegan al filo.
                topMargin: Math.round(panel.aire * (cabeceraHoja.visible ? 0.6 : 1.4))
                bottomMargin: Math.round(panel.aire * 1.2)
            }
            contentHeight: contenido.height + contenido.y * 2
            clip: true
            // Donde hay más, se apaga en vez de cortarse a cuchillo.
            readonly property real fundido: tema.fuente * 2.2
            layer.enabled: contentHeight > height + 1
            layer.smooth: true
            layer.effect: ShaderEffect {
                property real alto: hoja.height
                property real arriba: Math.max(0, Math.min(hoja.fundido, hoja.contentY))
                property real abajo: Math.max(0, Math.min(hoja.fundido, hoja.contentHeight - hoja.height - hoja.contentY))
                fragmentShader: "qrc:/sombreadores/desvanecer.frag.qsb"
            }
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: contenido
                x: panel.aire * 2.2
                y: panel.aire * 0.6
                width: hoja.width - panel.aire * 4.4
                spacing: Math.round(panel.aire * 1.5)

                // Al cambiar de página, lo nuevo entra subiendo un poco.
                transform: Translate { id: desliz }
                ParallelAnimation {
                    id: entrada
                    NumberAnimation { target: contenido; property: "opacity"; from: 0; to: 1; duration: 160 * tema.ritmo }
                    NumberAnimation { target: desliz; property: "y"; from: panel.aire * 0.8; to: 0; duration: 220 * tema.ritmo; easing.type: Easing.OutCubic }
                }

                // -------------------------------------------- complementos
                Grid {
                    id: rejillaComplementos
                    onVisibleChanged: if (visible) parecidas.contar()
                    visible: panel.pagina === "complementos"
                    width: parent.width
                    columns: 2
                    columnSpacing: Math.round(panel.aire * 1.5)
                    rowSpacing: Math.round(panel.aire * 2)
                    Repeater {
                        model: rejillaComplementos.visible ? complementos.lista : []
                        delegate: Complemento {
                            width: Math.floor((rejillaComplementos.width - rejillaComplementos.columnSpacing) / 2)
                        }
                    }
                }

                // El motor de lo que lleva IA. Ninguno viene puesto.
                Grupo {
                    id: grupoIa
                    visible: panel.pagina === "complementos"
                    titulo: qsTr("la IA que usan nombrar e inspirarme")

                    Fila {
                        titulo: qsTr("quién mira las imágenes")
                        detalle: ia.motor === "claude" ? qsTr("las que elijas se mandan a Anthropic, reducidas, y se cobran en tu cuenta; según el modelo, las guarda hasta 30 días")
                               : ia.motor === "ollama" ? qsTr("un modelo en tu ordenador; no sale nada de aquí")
                                                       : qsTr("apagada: Grimorio no manda ninguna imagen a ningún sitio")
                        Segmentos {
                            opciones: [{ valor: "", texto: qsTr("nadie") }, { valor: "ollama", texto: "Ollama" }, { valor: "claude", texto: "Claude" }]
                            valor: ia.motor
                            onElegido: function (v) { ia.motor = v }
                        }
                    }
                    Fila {
                        visible: ia.motor === "claude"
                        titulo: qsTr("clave")
                        detalle: ia.hayClave ? qsTr("guardada en un archivo que solo lees tú; pega otra para cambiarla")
                                             : qsTr("de console.anthropic.com; se guarda en un archivo que solo lees tú")
                        CampoIa { secreto: true; pista: ia.hayClave ? "••••••••••••" : "sk-ant-…"; onPuesto: function (v) { if (v.length > 0) { ia.ponerClave(v); vaciar() } } }
                    }
                    Fila {
                        visible: ia.motor === "ollama"
                        titulo: qsTr("dirección")
                        detalle: qsTr("donde escucha Ollama; de fábrica, en este ordenador")
                        CampoIa { inicial: ia.servidor; onPuesto: function (v) { ia.servidor = v } }
                    }
                    Fila {
                        visible: ia.motor.length > 0
                        titulo: qsTr("modelo")
                        detalle: ia.motor === "claude" ? qsTr("cualquiera de Claude que vea imágenes; los pequeños salen más baratos")
                               : ia.modelos.length > 0 ? qsTr("tienes: %1").arg(ia.modelos.slice(0, 6).join(", "))
                                                       : qsTr("uno que vea imágenes, como qwen3-vl:8b-instruct")
                        CampoIa { inicial: ia.modelo; onPuesto: function (v) { ia.modelo = v } }
                    }
                    Fila {
                        id: filaProbar
                        property string dicho: ""
                        visible: ia.motor.length > 0
                        titulo: qsTr("comprobar")
                        detalle: dicho.length > 0 ? dicho : ia.pega.length > 0 ? ia.pega : qsTr("pregunta si contesta, sin mandar nada")
                        Boton { centrado: false; texto: qsTr("comprobar"); onPulsado: { filaProbar.dicho = qsTr("preguntando…"); ia.mirar() } }
                        Connections {
                            target: ia
                            function onMirado(bien, mensaje) { filaProbar.dicho = mensaje }
                        }
                    }
                }

                TarjetaVersion {
                    visible: panel.hayVersion && (panel.pagina === "general" || panel.pagina === "versiones")
                }

                // -------------------------------------------- general
                Grupo {
                    visible: panel.pagina === "general"
                    titulo: qsTr("apariencia")

                    Fila {
                        titulo: qsTr("tema")
                        detalle: tema.letra !== panel.letraAlAbrir
                                 ? qsTr("su letra se pone al volver a abrir Grimorio")
                                 : qsTr("noche, oscuro y con aire; papel, claro y con las celdas juntas; cristal, paneles de vidrio que flotan sobre una luz que toma el color de lo elegido")
                        Segmentos {
                            opciones: [
                                { valor: "oscuro", texto: qsTr("noche") },
                                { valor: "papel", texto: qsTr("papel") },
                                { valor: "cristal", texto: qsTr("cristal") }
                            ]
                            valor: ajustes.tema
                            onElegido: function (v) { ajustes.tema = v }
                        }
                    }
                    // La luz de detrás de los cristales. Solo con un tema que
                    // traiga varias; cada una con sus tres colores en pequeño.
                    Fila {
                        visible: tema.ambientes.length > 0
                        titulo: qsTr("colores")
                        detalle: qsTr("la luz que se ve a través del vidrio y el color de la selección, los botones y los mandos de vídeo")
                        Row {
                            spacing: Math.round(tema.fuente * 0.35)
                            Repeater {
                                model: tema.ambientes
                                delegate: Rectangle {
                                    id: muestraLuz
                                    required property var modelData
                                    readonly property bool puesta: ajustes.ambiente === modelData.nombre
                                        || (ajustes.ambiente.length === 0 && modelData.nombre === tema.ambientes[0].nombre)
                                    width: Math.round(tema.fuente * 2.2)
                                    height: width
                                    radius: width / 2
                                    color: tema.base
                                    border.width: puesta ? 2 : 1
                                    border.color: puesta ? tema.seleccion : tema.borde
                                    scale: sobreLuz.pressed ? 0.9 : sobreLuz.containsMouse ? 1.08 : 1
                                    Behavior on scale { NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutBack } }
                                    // Los tres colores, en tres gajos superpuestos.
                                    Repeater {
                                        model: 3
                                        delegate: Rectangle {
                                            required property int index
                                            width: muestraLuz.width * 0.46
                                            height: width
                                            radius: width / 2
                                            x: muestraLuz.width / 2 - width / 2 + Math.cos(index * 2.094 - 1.57) * muestraLuz.width * 0.17
                                            y: muestraLuz.height / 2 - height / 2 + Math.sin(index * 2.094 - 1.57) * muestraLuz.width * 0.17
                                            color: muestraLuz.modelData.colores[index]
                                        }
                                    }
                                    MouseArea {
                                        id: sobreLuz
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ajustes.ambiente = muestraLuz.modelData.nombre
                                        onContainsMouseChanged: containsMouse
                                            ? ventana.pistas.mostrar(muestraLuz, panel.nombreLuz(muestraLuz.modelData.nombre))
                                            : ventana.pistas.ocultar(muestraLuz)
                                    }
                                }
                            }
                        }
                    }

                    Interruptor {
                        visible: tema.tieneLiquido
                        titulo: qsTr("vidrio líquido")
                        detalle: qsTr("los paneles doblan y desenfocan lo que tienen detrás; si Grimorio va a tirones, apágalo")
                        puesto: ajustes.vidrio
                        onCambiado: function (v) { ajustes.vidrio = v }
                    }

                    Fila {
                        titulo: qsTr("animaciones")
                        detalle: qsTr("lo que tardan los menús, los paneles y los botones en moverse")
                        Segmentos {
                            opciones: [
                                { valor: 0, texto: qsTr("ninguna") },
                                { valor: 0.5, texto: qsTr("rápidas") },
                                { valor: 1, texto: qsTr("normales") },
                                { valor: 1.6, texto: qsTr("lentas") }
                            ]
                            valor: ajustes.ritmo
                            onElegido: function (v) { ajustes.ritmo = v }
                        }
                    }

                    // Los nombres de los idiomas, cada uno en el suyo: quien
                    // no entiende el que está puesto tiene que reconocer el
                    // propio.
                    Fila {
                        titulo: qsTr("idioma")
                        detalle: (ajustes.idioma.length > 0 ? ajustes.idioma : ajustes.idiomaEnUso)
                                 !== ajustes.idiomaEnUso
                                 ? qsTr("se cambia al volver a abrir Grimorio") : ""
                        Segmentos {
                            opciones: [
                                { valor: "", texto: qsTr("el del sistema") },
                                { valor: "es", texto: "Español" },
                                { valor: "en", texto: "English" }
                            ]
                            valor: ajustes.idioma
                            onElegido: function (v) { ajustes.idioma = v }
                        }
                    }
                    Fila {
                        titulo: qsTr("tamaño de la interfaz")
                        detalle: qsTr("letra, iconos y paneles; Ctrl y ± desde cualquier sitio; las miniaturas, con Ctrl y la rueda")
                        Row {
                            spacing: Math.round(panel.aire * 0.5)
                            Boton {
                                centrado: false
                                discreto: true
                                visible: Math.abs(ajustes.escala - 1) > 0.001
                                anchors.verticalCenter: parent.verticalCenter
                                texto: qsTr("100 %")
                                pista: qsTr("volver al tamaño normal")
                                onPulsado: ventana.pasoEscala(0)
                            }
                            // Menos, el número y más, en una sola pieza.
                            Rectangle {
                                width: filaEscala.width + 6
                                height: Math.round(tema.fuente * 2.2)
                                radius: panel.esquina
                                color: tema.panel
                                border.color: tema.borde
                                Row {
                                    id: filaEscala
                                    x: 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    Boton {
                                        discreto: true
                                        altura: Math.round(tema.fuente * 2.2) - 6
                                        icono: "menos"
                                        pista: qsTr("más pequeño (Ctrl+−)")
                                        onPulsado: ventana.pasoEscala(-1)
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Math.round(tema.fuente * 3.8)
                                        horizontalAlignment: Text.AlignHCenter
                                        text: Math.round(ajustes.escala * 100) + " %"
                                        color: tema.texto
                                        font.pixelSize: tema.fuente
                                        font.weight: Font.DemiBold
                                    }
                                    Boton {
                                        discreto: true
                                        altura: Math.round(tema.fuente * 2.2) - 6
                                        icono: "mas"
                                        pista: qsTr("más grande (Ctrl++)")
                                        onPulsado: ventana.pasoEscala(1)
                                    }
                                }
                            }
                        }
                    }
                }

                Grupo {
                    visible: panel.pagina === "general"
                    titulo: qsTr("paneles")

                    Fila {
                        titulo: qsTr("visita guiada")
                        detalle: qsTr("un repaso corto por las partes de la ventana")
                        Boton {
                            texto: qsTr("ver la visita guiada")
                            onPulsado: ventana.abrirTutorial()
                        }
                    }
                    Interruptor {
                        titulo: qsTr("avisar al mandar a la papelera")
                        detalle: qsTr("explica qué pasa con tus archivos antes de tirar algo")
                        puesto: ajustes.avisoPapelera
                        onCambiado: function (v) { ajustes.avisoPapelera = v }
                    }
                    Interruptor {
                        titulo: qsTr("barra lateral")
                        detalle: qsTr("también con %1, o arrastrando su borde hasta el filo").arg(ventana.teclado.rotulo("lateral"))
                        puesto: ajustes.verLateral
                        onCambiado: function (v) { ajustes.verLateral = v }
                    }
                    Interruptor {
                        titulo: qsTr("panel de detalle")
                        detalle: qsTr("también con %1, o arrastrando su borde hasta el filo").arg(ventana.teclado.rotulo("inspector"))
                        puesto: ajustes.verInspector
                        onCambiado: function (v) { ajustes.verInspector = v }
                    }
                    Fila {
                        titulo: qsTr("anchos de los paneles")
                        detalle: ajustes.anchoLateral > 0 || ajustes.anchoInspector > 0
                                 ? qsTr("los has movido tú; esto los deja como vienen en el tema")
                                 : qsTr("los que vienen en el tema; se cambian arrastrando su borde")
                        Boton {
                            centrado: false
                            icono: "restablecer"
                            texto: qsTr("los del tema")
                            enabled: ajustes.anchoLateral > 0 || ajustes.anchoInspector > 0
                            opacity: enabled ? 1 : 0.4
                            onPulsado: {
                                ajustes.anchoLateral = 0
                                ajustes.anchoInspector = 0
                            }
                        }
                    }
                }

                // -------------------------------------------- galería
                Grupo {
                    visible: panel.pagina === "galeria"

                    Fila {
                        titulo: qsTr("separación")
                        detalle: qsTr("el aire entre las celdas; sin separación quedan pegadas, como un mosaico")
                        Segmentos {
                            opciones: [
                                { valor: "normal", texto: qsTr("normal") },
                                { valor: "fina", texto: qsTr("fina") },
                                { valor: "nada", texto: qsTr("ninguna") }
                            ]
                            valor: ajustes.separacion
                            onElegido: function (v) { ajustes.separacion = v }
                        }
                    }
                    Fila {
                        titulo: qsTr("detrás de lo transparente")
                        detalle: qsTr("lo que se ve en el visor por donde una imagen no tiene fondo; con la T se cambia allí")
                        Segmentos {
                            opciones: [
                                { valor: "tablero", texto: qsTr("tablero") }, { valor: "blanco", texto: qsTr("blanco") },
                                { valor: "negro", texto: qsTr("negro") }, { valor: "contraste", texto: qsTr("contraste") },
                                { valor: "nada", texto: qsTr("nada") }
                            ]
                            valor: ajustes.vacio
                            onElegido: function (v) { ajustes.vacio = v }
                        }
                    }
                    Interruptor {
                        titulo: qsTr("nombres bajo las celdas")
                        puesto: ajustes.verNombres
                        onCambiado: function (v) { ajustes.verNombres = v }
                    }
                    Interruptor {
                        titulo: qsTr("vídeo al dejar el ratón encima")
                        detalle: qsTr("se pone en marcha en la propia galería al quedarse un momento")
                        puesto: ajustes.videoAlPasar
                        onCambiado: function (v) { ajustes.videoAlPasar = v }
                    }
                    Interruptor {
                        visible: ajustes.videoAlPasar
                        titulo: qsTr("con sonido")
                        detalle: qsTr("el de la galería va callado mientras no lo enciendas aquí")
                        puesto: ajustes.sonidoAlPasar
                        onCambiado: function (v) { ajustes.sonidoAlPasar = v }
                    }
                    Interruptor {
                        titulo: qsTr("reproducir solo en el panel de detalle")
                        detalle: qsTr("el vídeo o el sonido que eliges arranca sin darle al play")
                        puesto: ajustes.arrancarPanel
                        onCambiado: function (v) { ajustes.arrancarPanel = v }
                    }
                    Interruptor {
                        titulo: qsTr("sonido en el panel de detalle")
                        detalle: qsTr("lo que suena a la derecha, vídeo o sonido, con su sonido o callado")
                        puesto: ajustes.sonidoPanel
                        onCambiado: function (v) { ajustes.sonidoPanel = v }
                    }
                }

                Grupo {
                    visible: panel.pagina === "galeria"
                    titulo: qsTr("privacidad")

                    Interruptor {
                        titulo: qsTr("modo seguro")
                        detalle: qsTr("lo marcado como +18 sale difuminado, también al arrastrarlo")
                        puesto: ajustes.modoSeguro
                        onCambiado: function (v) { ajustes.modoSeguro = v }
                    }
                }

                Grupo {
                    visible: panel.pagina === "galeria"
                    titulo: qsTr("miniaturas")
                    Fila {
                        titulo: qsTr("rehacer las que faltan")
                        detalle: qsTr("vuelve a mirar lo que sale sin imagen en la galería")
                        Boton { centrado: false; texto: qsTr("rehacer"); onPulsado: nucleo.rehacerCaras() }
                    }
                }

                // -------------------------------------------- atajos
                // Arriba y siempre puesto: abajo del todo, y solo con algo
                // cambiado, no lo encontraba nadie.
                Grupo {
                    visible: panel.pagina === "atajos"
                    Fila {
                        titulo: qsTr("atajos de fábrica")
                        detalle: ajustes.atajos.length > 0
                                 ? qsTr("deja todos los atajos como venían")
                                 : qsTr("no has cambiado ninguno")
                        Boton {
                            centrado: false
                            icono: "restablecer"
                            texto: qsTr("restablecer todos")
                            enabled: ajustes.atajos.length > 0
                            opacity: enabled ? 1 : 0.4
                            onPulsado: ventana.teclado.restablecerTodos()
                        }
                    }
                }
                Repeater {
                    model: panel.pagina === "atajos" ? ventana.teclado.lista : []
                    delegate: Grupo {
                        id: grupoAtajos
                        required property var modelData
                        titulo: modelData.grupo
                        Repeater {
                            model: grupoAtajos.modelData.acciones
                            delegate: FilaAtajo {}
                        }
                    }
                }
                Grupo {
                    visible: panel.pagina === "atajos"
                    titulo: qsTr("los que no se cambian")
                    Fila { dato: true; titulo: qsTr("soltar lo elegido, cerrar"); Valor { text: "Esc" } }
                    Fila { dato: true; titulo: qsTr("estrellas"); Valor { text: "0 – 5" } }
                    Fila { dato: true; titulo: qsTr("elegir un tramo"); Valor { text: qsTr("Mayús + clic") } }
                    Fila { dato: true; titulo: qsTr("cambiar de sitio en la galería"); Valor { text: qsTr("arrastrar con Mayús o con el botón central") } }
                    Fila { dato: true; titulo: qsTr("tamaño de las miniaturas"); Valor { text: qsTr("Ctrl + rueda") } }
                }
                // -------------------------------------------- pilas y editor
                // Lo que se contestó con «recordar» al tirar una principal con
                // versiones. Aquí se cambia, y «preguntar» lo olvida.
                Grupo {
                    visible: panel.pagina === "edicion"
                    titulo: qsTr("pilas")

                    Fila {
                        debajo: true
                        titulo: qsTr("al tirar una imagen con versiones")
                        detalle: qsTr("sola: la versión más pesada ocupa su sitio. Las dos cosas se deshacen con Ctrl+Z")
                        Segmentos {
                            opciones: [
                                { valor: "", texto: qsTr("preguntar") },
                                { valor: "sola", texto: qsTr("va sola") },
                                { valor: "todas", texto: qsTr("toda la pila") }
                            ]
                            valor: ajustes.borrarPila
                            onElegido: function (v) { ajustes.borrarPila = v }
                        }
                    }
                }

                // El imán del editor de vídeo: a cada cuánto se pegan el
                // inicio y el fin al arrastrarlos.
                Grupo {
                    visible: panel.pagina === "edicion"
                    titulo: qsTr("editor")

                    Fila {
                        debajo: true
                        titulo: qsTr("el imán al recortar")
                        detalle: qsTr("con el imán puesto, el inicio y el fin se pegan a múltiplos de este tiempo: con 0,5 s, un corte en 8,04 queda en 8,0")
                        Segmentos {
                            opciones: [0.1, 0.25, 0.5, 1, 2, 5].map(function (s) {
                                return { valor: s, texto: Textos.decimal(s) + " s" }
                            })
                            valor: ajustes.pasoIman
                            onElegido: function (v) { ajustes.pasoIman = v }
                        }
                    }
                }

                // -------------------------------------------- navegador
                // La extensión no se instala desde aquí: va desempaquetada y
                // el navegador solo la carga a mano. Lo que sí se puede es
                // dejar cada paso a un clic y decir si ya funciona: la
                // extensión saluda al cargarla y en cada uso (Puerta).
                Grupo {
                    visible: panel.pagina === "navegador"

                    Fila {
                        id: estadoExtension
                        readonly property bool vista: !isNaN(puerta.extensionVista.getTime())
                        titulo: !vista ? qsTr("la extensión todavía no ha hablado con Grimorio")
                                : puerta.extensionVieja
                                  ? qsTr("hay una versión nueva de la extensión")
                                  : qsTr("la extensión está conectada")
                        detalle: !vista
                                 ? qsTr("con ella, clic derecho en cualquier web → «Guardar en Grimorio»: imágenes, vídeos y páginas enteras. En Instagram, TikTok, X, 4chan y Pinterest, un botón encima de cada foto o vídeo que se lleva el original. Va de tu navegador a tu biblioteca sin pasar por internet.")
                                 : puerta.extensionVieja
                                   ? qsTr("tienes cargada la %1 y Grimorio trae la %2. En chrome://extensions, pulsa ↻ en la tarjeta de Grimorio para que coja lo nuevo.")
                                         .arg(puerta.versionExtension).arg(puerta.versionIncluida)
                                   : qsTr("habló con Grimorio por última vez: %1")
                                         .arg(puerta.extensionVista.toLocaleString(Qt.locale(), Locale.ShortFormat))
                        Icono {
                            nombre: "externo"
                            color: estadoExtension.vista && !puerta.extensionVieja ? tema.seleccion : tema.textoTenue
                            width: Math.round(tema.fuente * 1.3)
                            height: width
                        }
                    }
                }

                Grupo {
                    visible: panel.pagina === "navegador"
                    titulo: qsTr("instalarla, una sola vez")

                    Fila {
                        id: pasoConectar
                        property string dicho: ""
                        titulo: qsTr("1. conecta Grimorio con tus navegadores")
                        detalle: dicho.length > 0 ? dicho
                                 : qsTr("deja que Brave, Chrome, Chromium, Edge y Vivaldi hablen con Grimorio. Si instalas otro navegador después, vuelve a pulsarlo.")
                        Boton {
                            centrado: false
                            texto: qsTr("conectar")
                            onPulsado: pasoConectar.dicho = puerta.conectarNavegadores()
                        }
                    }
                    Fila {
                        id: pasoPagina
                        property bool copiada: false
                        titulo: qsTr("2. abre la página de extensiones")
                        detalle: qsTr("pega chrome://extensions en la barra de direcciones (vale en Brave, Edge y Vivaldi) y activa el «modo de desarrollador», arriba a la derecha.")
                        Boton {
                            centrado: false
                            icono: "copiar"
                            texto: pasoPagina.copiada ? qsTr("copiada") : qsTr("copiar la dirección")
                            onPulsado: {
                                portapapeles.copiarTexto("chrome://extensions")
                                pasoPagina.copiada = true
                            }
                        }
                    }
                    Fila {
                        id: pasoCargar
                        property bool copiada: false
                        debajo: true
                        titulo: qsTr("3. carga la extensión")
                        detalle: qsTr("pulsa «cargar descomprimida» y elige esta carpeta. En la ventana de elegir puedes pegar la ruta: %1").arg(puerta.carpetaExtension)
                        Row {
                            spacing: Math.round(panel.aire * 0.5)
                            Boton {
                                centrado: false
                                icono: "copiar"
                                texto: pasoCargar.copiada ? qsTr("copiada") : qsTr("copiar la ruta")
                                onPulsado: {
                                    portapapeles.copiarTexto(puerta.carpetaExtension)
                                    pasoCargar.copiada = true
                                }
                            }
                            Boton {
                                centrado: false
                                icono: "carpeta"
                                texto: qsTr("abrir la carpeta")
                                onPulsado: puerta.abrirCarpetaExtension()
                            }
                        }
                    }
                    Fila {
                        titulo: qsTr("4. listo")
                        detalle: qsTr("esta página dirá «conectada» en cuanto la extensión salude. Cuando actualices Grimorio, pulsa ↻ en su tarjeta de chrome://extensions para que coja lo nuevo.")
                    }
                }

                // -------------------------------------------- versiones
                Grupo {
                    visible: panel.pagina === "versiones"

                    Interruptor {
                        titulo: qsTr("avisar de versiones nuevas")
                        detalle: qsTr("una vez al día pregunta a grimorio.frederickandrade.com cuál es la última; no envía nada tuyo, y no baja ni instala nada si no pulsas «actualizar»")
                        puesto: ajustes.buscarVersiones
                        onCambiado: function (v) { ajustes.buscarVersiones = v }
                    }
                    Fila {
                        titulo: qsTr("la tuya es la %1").arg(versionGrimorio)
                        detalle: novedades.preguntando
                                 ? qsTr("preguntando…")
                                 : novedades.ultimaVez.getTime() > 0
                                   ? qsTr("última comprobación: %1").arg(
                                         novedades.ultimaVez.toLocaleString(Qt.locale(), Locale.ShortFormat))
                                   : qsTr("todavía no se ha comprobado")
                        Boton {
                            centrado: false
                            icono: "restablecer"
                            texto: qsTr("comprobar ahora")
                            enabled: !novedades.preguntando
                            opacity: enabled ? 1 : 0.4
                            onPulsado: novedades.comprobar()
                        }
                    }
                    Fila {
                        titulo: qsTr("novedades")
                        detalle: qsTr("qué trae cada versión, de la última a la primera")
                        pulsable: true
                        onPulsada: ventana.abrirNovedades(true)
                        Icono {
                            nombre: "derecha"
                            color: tema.textoTenue
                            width: Math.round(tema.fuente * 1.2)
                            height: width
                        }
                    }
                }

                // -------------------------------------------- acerca de
                Item {
                    visible: panel.pagina === "acerca"
                    width: parent.width
                    height: cabeceraAcerca.height + panel.aire

                    Column {
                        id: cabeceraAcerca
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: panel.aire
                        spacing: Math.round(panel.aire * 0.6)
                        // El icono de la aplicación, el mismo del escritorio.
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.round(tema.fuente * 5.4)
                            height: width
                            source: "qrc:/icono/grimorio-256.png"
                            sourceSize: Qt.size(256, 256)
                            smooth: true
                            mipmap: true
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Grimorio"
                            color: tema.texto
                            font.pixelSize: Math.round(tema.fuente * 1.9)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: qsTr("biblioteca visual de referencias")
                            color: tema.textoTenue
                            font.pixelSize: Math.round(tema.fuente * 1.0)
                        }
                    }
                }

                Grupo {
                    visible: panel.pagina === "acerca"
                    titulo: qsTr("versión")
                    Fila {
                        dato: true
                        titulo: qsTr("Grimorio")
                        Valor { text: versionGrimorio }
                    }
                    Fila {
                        dato: true
                        titulo: qsTr("biblioteca")
                        Valor { text: nucleo.nombre }
                    }
                    Fila {
                        titulo: qsTr("novedades: qué trae cada versión")
                        pulsable: true
                        onPulsada: ventana.abrirNovedades(true)
                        Icono {
                            nombre: "derecha"
                            color: tema.textoTenue
                            width: Math.round(tema.fuente * 1.2)
                            height: width
                        }
                    }
                }

                // Opinar es cosa de quien quiera: aquí no se envía nada. Se abre
                // el navegador con la versión y el sistema ya escritos, a la
                // vista, y se manda desde allí o no se manda.
                Grupo {
                    id: opinar
                    visible: panel.pagina === "acerca"
                    titulo: qsTr("tu opinión")
                    function abrir(asunto, pregunta) {
                        const pie = "\n\n---\nGrimorio " + versionGrimorio + " · Qt " + versionQt + " · " + Qt.platform.os
                        Qt.openUrlExternally("https://github.com/Dohkku/grimorio/issues/new?title="
                                             + encodeURIComponent(asunto) + "&body=" + encodeURIComponent(pregunta + pie))
                    }
                    Repeater {
                        model: [
                            { titulo: qsTr("contar una idea"), detalle: qsTr("qué echas en falta o qué cambiarías"),
                              asunto: qsTr("Idea: "), pregunta: qsTr("¿Qué te gustaría poder hacer?") },
                            { titulo: qsTr("algo va mal"), detalle: qsTr("se abre GitHub con la versión y el sistema ya escritos; pide una cuenta y no se envía nada hasta que tú lo envíes"),
                              asunto: qsTr("Fallo: "), pregunta: qsTr("¿Qué hiciste, qué pasó y qué esperabas?") }
                        ]
                        delegate: Fila {
                            required property var modelData
                            titulo: modelData.titulo
                            detalle: modelData.detalle
                            pulsable: true
                            onPulsada: opinar.abrir(modelData.asunto, modelData.pregunta)
                            Icono {
                                nombre: "externo"
                                color: tema.textoTenue
                                width: Math.round(tema.fuente * 1.1)
                                height: width
                            }
                        }
                    }
                }

                Grupo {
                    visible: panel.pagina === "acerca"
                    titulo: qsTr("quién")
                    Fila {
                        dato: true
                        titulo: qsTr("creado por")
                        pulsable: true
                        onPulsada: Qt.openUrlExternally("https://github.com/Dohkku")
                        Row {
                            spacing: Math.round(panel.aire * 0.5)
                            Valor { text: "dohkku · github.com/Dohkku" }
                            Icono {
                                anchors.verticalCenter: parent.verticalCenter
                                nombre: "externo"
                                color: tema.textoTenue
                                width: Math.round(tema.fuente * 1.1)
                                height: width
                            }
                        }
                    }
                    Fila {
                        dato: true
                        titulo: qsTr("licencia")
                        Valor { text: qsTr("© 2026 · AGPL-3.0, software libre") }
                    }
                }
            }
        }

        // La barrita de dónde se está, solo si hay más de lo que cabe.
        Rectangle {
            visible: hoja.contentHeight > hoja.height + 1
            anchors.right: parent.right
            anchors.rightMargin: 3
            y: hoja.y + hoja.visibleArea.yPosition * hoja.height
            width: Math.max(3, Math.round(tema.fuente * 0.25))
            height: hoja.visibleArea.heightRatio * hoja.height
            radius: width / 2
            color: tema.textoTenue
            opacity: hoja.moving ? 0.7 : 0.3
            Behavior on opacity { NumberAnimation { duration: 200 * tema.ritmo } }
        }

        BotonIcono {
            centrado: false
            anchors { top: parent.top; right: parent.right; margins: panel.aire }
            icono: "cerrar"
            pista: qsTr("cerrar (Esc)")
            onPulsado: panel.cerrar()
        }
    }
}
