// Lo que acaba de pasar, en una gota abajo en el centro.
//
// Solo está cuando tiene algo que decir: un aviso, algo en marcha, una versión
// nueva o varios elegidos. Nace en el centro, crece a los lados lo que ocupe
// lo que dice, y se va. Antes era una barra de lado a lado que pasaba el día
// vacía, o con un «rehacer» en una esquina, tapando la última fila de fotos.
import QtQuick
import "textos.js" as Textos

Rectangle {
    id: estado
    height: Math.round(tema.fuente * 2.4)
    color: "transparent"
    clip: true

    /// Lo más ancha que puede ser.
    property real tope: 0

    property string mensaje: ""
    property bool esError: false
    property int hechos: 0
    property int deCuantos: 0
    /// Qué está en marcha, con el nombre que le puso quien lo mandó: «etiquetar
    /// como rótulo», «vaciar la papelera». Sin esto, una barra que avanza no
    /// dice de qué.
    property string que: ""

    readonly property bool trabajando: deCuantos > 0
    readonly property color tinta: tema.texto

    /// Deshacer y rehacer se ofrecen un rato después de hacer algo, que es
    /// cuando se quieren; luego siguen en Ctrl+Z.
    property bool reciente: false
    readonly property bool conDeshacer: reciente && nucleo.queSeDeshace.length > 0
    readonly property bool conRehacer: reciente && nucleo.queSeRehace.length > 0
    /// El panel de detalle ya dice cuántos hay elegidos; plegado, lo dice esto.
    readonly property bool conCuenta: modelo.elegidos > 1 && !ajustes.verInspector

    readonly property bool conVersion: novedades.nueva.length > 0 || novedades.fase.length > 0

    readonly property bool abierta: trabajando || mensaje.length > 0 || conVersion
                                    || conDeshacer || conRehacer || conCuenta
    /// De 0, nada, a 1, entera.
    property real abertura: abierta ? 1 : 0
    Behavior on abertura {
        NumberAnimation {
            duration: (estado.abierta ? 360 : 240) * tema.ritmo
            easing.type: estado.abierta ? Easing.OutBack : Easing.InOutCubic
            easing.overshoot: 0.8
        }
    }
    visible: abierta || abertura > 0.01
    opacity: Math.max(0, Math.min(1, abertura * 2))

    /// A saltos de dos letras: con un contador en marcha, la gota temblaba a
    /// cada cifra. Al irse se queda con el ancho de lo último que dijo.
    readonly property real pedido: Math.ceil((fila.implicitWidth + tema.hueco * 3) / (tema.fuente * 2)) * tema.fuente * 2
    property real ancho: 0
    onPedidoChanged: if (abierta) ancho = pedido
    onAbiertaChanged: if (abierta) ancho = pedido
    property real anchoVivo: ancho
    Behavior on anchoVivo { enabled: estado.abertura > 0.5; NumberAnimation { duration: 220 * tema.ritmo; easing.type: Easing.OutCubic } }
    width: Math.min(tope, height + Math.max(0, anchoVivo - height) * abertura)

    HoverHandler {
        id: sobre
        // Con el ratón encima no se va: se está leyendo, o a punto de pulsar.
        onHoveredChanged: if (hovered) olvido.stop(); else olvido.restart()
    }
    // Lo de debajo son fotos: un clic en la gota no es para ellas.
    MouseArea { anchors.fill: parent }

    // Barra de progreso: el fondo entero, no una barrita perdida en un rincón.
    // Con un brillo que la recorre mientras hay algo en marcha y una raya
    // fuerte en su borde: una barra quieta, del mismo gris que todo, no
    // parecía estar haciendo nada (enlazar una carpeta grande era un rato de
    // «¿está pasando algo?»).
    Item {
        id: relleno
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: estado.trabajando ? parent.width * Math.max(0.02, estado.hechos / estado.deCuantos) : 0
        visible: width > 0
        clip: true
        Behavior on width { NumberAnimation { duration: 220 * tema.ritmo; easing.type: Easing.OutCubic } }

        Rectangle {
            // Del ancho de la gota entera y recortado por `relleno`: así la
            // punta izquierda sigue el redondeo.
            width: estado.width
            height: parent.height
            radius: height / 2
            color: tema.seleccion
            opacity: tema.realce * 4
        }
        Rectangle {
            id: brillo
            width: Math.max(tema.fuente * 6, estado.width * 0.12)
            height: parent.height
            opacity: 0.22
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: tema.seleccion }
                GradientStop { position: 1; color: "transparent" }
            }
            NumberAnimation on x {
                running: estado.trabajando
                loops: Animation.Infinite
                from: -brillo.width
                to: estado.width
                duration: 1600
            }
        }
    }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: tema.hueco

        // Un círculo que gira, delante del texto, mientras dura.
        Item {
            id: rueda
            anchors.verticalCenter: parent.verticalCenter
            width: estado.trabajando ? Math.round(tema.fuente * 0.95) : 0
            height: width
            visible: estado.trabajando
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: Math.max(1.5, width * 0.16)
                border.color: tema.borde
            }
            Item {
                clip: true
                // Un cuarto del aro, del color de la selección, dando vueltas.
                Rectangle {
                    width: rueda.width
                    height: rueda.height
                    radius: width / 2
                    color: "transparent"
                    border.width: Math.max(1.5, width * 0.16)
                    border.color: tema.seleccion
                }
                width: parent.width / 2
                height: parent.height / 2
            }
            RotationAnimation on rotation {
                running: estado.trabajando
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 900
            }
        }

        Text {
            id: rotulo
            anchors.verticalCenter: parent.verticalCenter
            visible: text.length > 0
            // Lo de la derecha no se corta; esto, si no cabe, sí.
            width: Math.min(implicitWidth, Math.max(tema.fuente * 8,
                   estado.tope - tema.hueco * 3 - derecha.width - fila.spacing * 2 - rueda.width))
            elide: Text.ElideRight
            text: estado.trabajando
                  ? Textos.enMarcha(estado.que, estado.hechos, estado.deCuantos)
                  : estado.mensaje
            color: estado.esError && !estado.trabajando ? tema.seleccion : estado.tinta
            font.pixelSize: tema.fuente * 0.92
        }

        Row {
            id: derecha
            anchors.verticalCenter: parent.verticalCenter
            visible: estado.conVersion || estado.conDeshacer || estado.conRehacer || estado.conCuenta
            width: visible ? implicitWidth : 0
            spacing: tema.hueco * 1.5

            // La versión nueva, si la hay: una píldora del color de la selección,
            // que es lo único que destaca en una ventana gris. Como texto suelto
            // del mismo tamaño que los avisos pasaba por uno más y no se veía.
            // Se queda puesta (no se borra a los seis segundos como los avisos)
            // hasta que se actualiza o se ignora. Ver novedades.h.
            Rectangle {
                id: pildora
                anchors.verticalCenter: parent.verticalCenter
                visible: estado.conVersion
                readonly property bool enMarcha: novedades.fase.length > 0
                height: Math.round(tema.fuente * 1.7)
                width: filaPildora.implicitWidth + tema.hueco * 1.4
                radius: height / 2
                color: tema.seleccion
                opacity: sobrePildora.containsMouse && !enMarcha ? 0.85 : 1

                // Lo bajado, de izquierda a derecha, por dentro de la píldora.
                Rectangle {
                    anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
                    radius: parent.radius
                    width: novedades.progreso > 0 ? parent.width * Math.min(1, novedades.progreso) : 0
                    color: tema.fondo
                    opacity: tema.realce * 3
                    visible: pildora.enMarcha
                }

                MouseArea {
                    id: sobrePildora
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !pildora.enMarcha
                    cursorShape: Qt.PointingHandCursor
                    onClicked: novedades.actualizar()
                }

                Row {
                    id: filaPildora
                    anchors.centerIn: parent
                    spacing: tema.hueco * 0.5

                    Icono {
                        anchors.verticalCenter: parent.verticalCenter
                        nombre: "importar"
                        color: tema.fondo
                        width: Math.round(tema.fuente * 0.95)
                        height: width
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: novedades.fase === "bajando"
                              ? (novedades.progreso >= 0
                                 ? qsTr("bajando la %1… %2 %").arg(novedades.nueva).arg(Math.round(novedades.progreso * 100))
                                 : qsTr("bajando la %1…").arg(novedades.nueva))
                              : novedades.fase === "instalando"
                                ? qsTr("instalando la %1…").arg(novedades.nueva)
                                : novedades.instalable
                                  ? qsTr("Grimorio %1 disponible · actualizar").arg(novedades.nueva)
                                  : qsTr("Grimorio %1 disponible · descargar").arg(novedades.nueva)
                        color: tema.fondo
                        font.pixelSize: tema.fuente * 0.95
                        font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !pildora.enMarcha
                        text: "×"
                        color: tema.fondo
                        opacity: ignorarRaton.containsMouse ? 1 : 0.7
                        font.pixelSize: tema.fuente * 1.1

                        MouseArea {
                            id: ignorarRaton
                            anchors.fill: parent
                            anchors.margins: -tema.hueco * 0.3
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: novedades.ignorar()
                        }
                    }
                }
            }

            // Deshacer, con el nombre de lo que va a deshacer: se lee justo
            // después de haberlo hecho, y enseña lo que hace mejor que
            // cualquier ayuda. Con la palabra delante: sin ella, «poner 3
            // estrellas» parece un botón que las pone.
            Accion {
                visible: estado.conDeshacer
                icono: "restablecer"
                texto: qsTr("deshacer %1").arg(nucleo.queSeDeshace)
                onPulsada: nucleo.deshacer()
            }
            Accion {
                visible: estado.conRehacer
                icono: "rehacer"
                texto: qsTr("rehacer")
                onPulsada: nucleo.rehacer()
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: estado.conCuenta
                text: Textos.elegidos(modelo.elegidos)
                color: estado.tinta
                font.pixelSize: tema.fuente * 0.92
            }
        }
    }

    component Accion: Item {
        id: accion
        property string icono: ""
        property string texto: ""
        readonly property color tinta: sobreAccion.containsMouse ? tema.seleccion : estado.tinta
        signal pulsada()
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: rotuloAccion.x + rotuloAccion.width
        height: rotuloAccion.height
        Icono {
            id: dibujoAccion
            anchors.verticalCenter: parent.verticalCenter
            nombre: accion.icono
            color: accion.tinta
            width: Math.round(tema.fuente * 1.1)
            height: width
        }
        Text {
            id: rotuloAccion
            x: dibujoAccion.width + Math.round(tema.hueco * 0.5)
            width: Math.min(implicitWidth, tema.fuente * 20)
            elide: Text.ElideRight
            text: accion.texto
            color: accion.tinta
            font.pixelSize: tema.fuente * 0.92
        }
        MouseArea {
            id: sobreAccion
            anchors.fill: parent
            anchors.margins: -tema.hueco * 0.3
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: accion.pulsada()
        }
    }

    Timer {
        id: olvido
        interval: 6000
        onTriggered: {
            if (sobre.hovered) return
            estado.mensaje = ""
            estado.reciente = false
        }
    }

    /// Un aviso que no viene del núcleo: lo que pasa solo en la ventana
    /// —copiar, pegar—, que también tiene que decir que ha pasado.
    function avisar(mensaje, error) {
        estado.mensaje = mensaje
        estado.esError = error === true
        olvido.restart()
    }

    Connections {
        target: traer
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
    }

    Connections {
        target: captura
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
    }

    Connections {
        target: recorte
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
        function onCambio() {
            if (recorte.bajando)
                estado.avisar(qsTr("bajando el modelo para quitar fondos… %1 %")
                              .arg(Math.round(recorte.progreso * 100)), false)
        }
    }

    Connections {
        target: bibliotecas
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
    }

    Connections {
        target: exportar
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
    }

    Connections {
        target: novedades
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
    }

    Connections {
        target: flotantes
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
    }
    Connections {
        target: vigilancia
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
    }

    // Lo que había para deshacer, para no enseñarlo al arrancar ni cada vez
    // que el registro avisa sin que haya cambiado nada.
    property string registro: ""
    Connections {
        target: nucleo
        function onRegistroCambio() {
            const ahora = nucleo.queSeDeshace + "/" + nucleo.queSeRehace
            if (ahora === estado.registro) return
            estado.registro = ahora
            estado.reciente = true
            olvido.restart()
        }
        function onAviso(mensaje, error) {
            estado.mensaje = mensaje
            estado.esError = error
            olvido.restart()
        }
        function onProgreso(que, hechos, total) {
            estado.hechos = hechos
            estado.deCuantos = hechos >= total ? 0 : total
            estado.que = que
        }
    }
}
