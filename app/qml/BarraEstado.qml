// Una línea abajo: lo último que ha pasado y el progreso de lo que esté en marcha.
import QtQuick
import "textos.js" as Textos

Rectangle {
    id: estado
    height: Math.round(tema.fuente * 2.2)
    color: "transparent"

    property string mensaje: ""
    property bool esError: false
    property int hechos: 0
    property int deCuantos: 0
    /// Qué está en marcha, con el nombre que le puso quien lo mandó: «etiquetar
    /// como rótulo», «vaciar la papelera». Sin esto, una barra que avanza no
    /// dice de qué.
    property string que: ""

    Rectangle {
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 1
        color: tema.borde
        // Flotando de vidrio, la barra ya tiene su forma.
        visible: !tema.liquido
    }

    readonly property bool trabajando: deCuantos > 0
    /// La letra de los avisos. De vidrio, la barra va encima de las fotos y la
    /// letra tenue se perdía en cuanto debajo había algo claro.
    readonly property color tinta: tema.liquido ? tema.texto : tema.textoTenue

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
        Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

        Rectangle {
            anchors.fill: parent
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
        Rectangle {
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            width: 2
            color: tema.seleccion
        }
    }

    // Un círculo que gira, delante del texto, mientras dura.
    Item {
        id: rueda
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: tema.hueco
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
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: rueda.right
        anchors.leftMargin: estado.trabajando ? tema.hueco * 0.6 : 0
        anchors.right: derecha.left
        elide: Text.ElideRight
        text: estado.deCuantos > 0
              ? Textos.enMarcha(estado.que, estado.hechos, estado.deCuantos)
              : estado.mensaje
        color: estado.esError ? tema.seleccion : estado.tinta
        font.pixelSize: tema.fuente * 0.92
    }

    Row {
        id: derecha
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: tema.hueco
        spacing: tema.hueco

        // La versión nueva, si la hay: una píldora del color de la selección,
        // que es lo único que destaca en una ventana gris. Como texto suelto
        // del mismo tamaño que los avisos pasaba por uno más y no se veía.
        // Se queda puesta (no se borra a los seis segundos como los avisos)
        // hasta que se actualiza o se ignora. Ver novedades.h.
        Rectangle {
            id: pildora
            anchors.verticalCenter: parent.verticalCenter
            visible: novedades.nueva.length > 0 || novedades.fase.length > 0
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

        // Deshacer, con el nombre de lo que va a deshacer. Va aquí y no arriba
        // porque esta barra ya cuenta lo que acaba de pasar, y porque un botón
        // que dice «deshacer poner 4 estrellas» enseña el atajo mejor que
        // cualquier ayuda: se lee justo después de haberlo hecho.
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: nucleo.queSeDeshace.length > 0
            // Con tope y elipsis: una etiqueta larga en el título empujaba la
            // cuenta de elegidos fuera de la ventana.
            width: Math.min(implicitWidth, estado.width * 0.3)
            elide: Text.ElideRight
            // Con la palabra delante. Sin ella se lee «poner 3 estrellas» y
            // parece un botón que las pone, que es lo contrario de lo que hace.
            text: qsTr("↶ deshacer %1").arg(nucleo.queSeDeshace)
            color: deshacerRaton.containsMouse ? (tema.liquido ? tema.seleccion : tema.texto) : estado.tinta
            font.pixelSize: tema.fuente * 0.92

            MouseArea {
                id: deshacerRaton
                anchors.fill: parent
                anchors.margins: -tema.hueco * 0.3
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: nucleo.deshacer()
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: nucleo.queSeRehace.length > 0
            text: qsTr("↷ rehacer")
            color: rehacerRaton.containsMouse ? (tema.liquido ? tema.seleccion : tema.texto) : estado.tinta
            font.pixelSize: tema.fuente * 0.92

            MouseArea {
                id: rehacerRaton
                anchors.fill: parent
                anchors.margins: -tema.hueco * 0.3
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: nucleo.rehacer()
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: modelo.elegidos > 0 ? Textos.elegidos(modelo.elegidos) : ""
            color: estado.tinta
            font.pixelSize: tema.fuente * 0.92
        }
    }

    Timer {
        id: olvido
        interval: 6000
        onTriggered: estado.mensaje = ""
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
        target: vigilancia
        function onAviso(mensaje, error) { estado.avisar(mensaje, error) }
    }

    Connections {
        target: nucleo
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
