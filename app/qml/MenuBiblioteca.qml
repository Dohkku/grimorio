// El menú del nombre de la biblioteca: cambiar a otra, abrir, crear,
// renombrar esta y ver sus carpetas vinculadas.
//
// Vive en la ventana, como el de las carpetas, para poder desbordar la barra.
// Cambiar de biblioteca relanza el programa (el porqué, en bibliotecas.h), así
// que lo que se elige aquí cierra esta ventana y abre otra. Salvo «en una
// ventana nueva» —el botón de la fila o Ctrl y clic—: entonces se quedan las
// dos abiertas, cada una en su proceso.
import QtQuick

Item {
    id: menu
    property bool abierto: false
    // Al cerrar se desvanece en vez de desaparecer de golpe.
    visible: abierto || avance > 0
    enabled: abierto
    /// Cuánto ha inundado su sitio, de 0 a 1 (Liquido.qml).
    property real avance: abierto ? 1 : 0
    Behavior on avance { NumberAnimation { duration: (menu.abierto ? 620 : 380) * tema.ritmo } }

    /// El nombre de la biblioteca, del que cuelga fundido (Liquido.qml).
    property Item boton: null
    property rect ancla: Qt.rect(0, 0, 1, 1)

    function abrir(nombre) {
        const p = nombre.mapToItem(menu, 0, 0)
        boton = nombre
        ancla = Qt.rect(p.x, p.y, nombre.width, nombre.height)
        cuadro.x = Math.max(tema.hueco, Math.min(p.x - tema.fuente * 1.4, menu.width - cuadro.width - tema.hueco))
        cuadro.y = p.y + nombre.height + tema.fuente * 0.5
        abierto = true
    }

    function cerrar() { abierto = false }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: menu.cerrar()
    }

    Rectangle {
        id: cuadro
        // Lo que pida la acción más larga, que cambia con el idioma: con un
        // ancho fijo, en inglés se cortaba por la derecha.
        width: Math.min(menu.width - tema.hueco * 2,
                        Math.max(tema.fuente * 20, tema.lateral, columna.masLarga + tema.hueco * 2))
        height: columna.height + tema.hueco
        // El relleno, el filo y la sombra los pone el líquido.
        color: "transparent"
        border.color: tema.borde
        border.width: 0
        radius: tema.radio

        Column {
            id: columna
            readonly property real masLarga: {
                let m = 0
                for (let i = 0; i < acciones.count; i++) {
                    const a = acciones.itemAt(i)
                    if (a) m = Math.max(m, a.pide)
                }
                return Math.ceil(m)
            }
            y: tema.hueco * 0.5
            width: parent.width

            Text {
                width: parent.width
                leftPadding: tema.hueco
                bottomPadding: tema.hueco * 0.4
                text: qsTr("bibliotecas")
                color: tema.textoTenue
                font.pixelSize: tema.fuente * 0.85
            }

            Repeater {
                model: bibliotecas.recientes
                delegate: Rectangle {
                    id: fila
                    required property string modelData
                    readonly property bool esActual: modelData === bibliotecas.actual
                    width: columna.width
                    height: Math.round(tema.fuente * 2.6)
                    color: sobre.containsMouse && !esActual ? tema.borde : "transparent"

                    Text {
                        id: marca
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: tema.hueco
                        text: fila.esActual ? "●" : ""
                        width: tema.fuente
                        color: tema.seleccion
                        font.pixelSize: tema.fuente * 0.7
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: marca.right
                        anchors.leftMargin: tema.hueco * 0.4
                        anchors.right: aparte.left
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            // La de ahora, del núcleo: así se ve el nombre
                            // nuevo en cuanto se renombra.
                            text: fila.esActual ? nucleo.nombre : bibliotecas.nombreDe(fila.modelData)
                            color: tema.texto
                            font.pixelSize: tema.fuente
                            font.weight: fila.esActual ? Font.DemiBold : Font.Normal
                        }
                        // La ruta entera, porque dos bibliotecas pueden tener el
                        // mismo nombre en sitios distintos.
                        Text {
                            width: parent.width
                            elide: Text.ElideMiddle
                            text: fila.modelData
                            color: tema.textoTenue
                            font.pixelSize: tema.fuente * 0.75
                        }
                    }
                    MouseArea {
                        id: sobre
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: fila.esActual ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: function (raton) {
                            if (fila.esActual) return
                            menu.cerrar()
                            bibliotecas.abrir(fila.modelData, raton.modifiers & Qt.ControlModifier)
                        }
                    }
                    BotonIcono {
                        id: aparte
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: quitar.left
                        visible: !fila.esActual && (sobre.containsMouse || encima || quitar.encima)
                        icono: "externo"
                        pista: qsTr("abrir en una ventana nueva (Ctrl y clic)")
                        onPulsado: {
                            menu.cerrar()
                            bibliotecas.abrir(fila.modelData, true)
                        }
                    }
                    BotonIcono {
                        id: quitar
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: tema.hueco * 0.4
                        visible: !fila.esActual && (sobre.containsMouse || encima || aparte.encima)
                        icono: "cerrar"
                        pista: qsTr("quitar de la lista (no se borra nada)")
                        onPulsado: bibliotecas.olvidar(fila.modelData)
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: tema.borde
            }

            // Las carpetas del disco que entran solas en esta biblioteca: una
            // fila que abre los vínculos como nodos (PanelVinculos.qml).
            Rectangle {
                id: filaVinculos
                width: columna.width
                height: Math.round(tema.fuente * 2.4)
                color: "transparent"
                // La encendida es una pastilla metida en el menú, no una banda de
                // borde a borde, y se enciende fundiéndose.
                Rectangle {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(tema.hueco * 0.4)
                    anchors.rightMargin: Math.round(tema.hueco * 0.4)
                    radius: Math.max(2, tema.radio * 0.7)
                    color: tema.borde
                    opacity: sobreVinculos.containsMouse ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
                }
                Icono {
                    id: iconoVinculos
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.leftMargin: tema.hueco
                    nombre: "nodos"
                    color: nucleo.vigiladas.length > 0 ? tema.seleccion : tema.textoTenue
                    width: Math.round(tema.fuente * 1.1)
                    height: width
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: iconoVinculos.right
                    anchors.leftMargin: tema.hueco * 0.6
                    text: nucleo.vigiladas.length > 0
                          ? qsTr("carpetas vinculadas (%1)").arg(nucleo.vigiladas.length)
                          : qsTr("carpetas vinculadas")
                    color: tema.texto
                    font.pixelSize: tema.fuente
                }
                MouseArea {
                    id: sobreVinculos
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        menu.cerrar()
                        ventana.abrirVinculos()
                    }
                }
            }
            Rectangle {
                width: parent.width
                height: 1
                color: tema.borde
            }

            Repeater {
                id: acciones
                model: [{ "renombrar": true, "texto": qsTr("renombrar esta biblioteca…") },
                        { "nueva": false, "texto": qsTr("abrir otra…") },
                        { "nueva": false, "aparte": true, "texto": qsTr("abrir otra en una ventana nueva…") },
                        { "nueva": true, "texto": qsTr("nueva biblioteca…") },
                        { "enlazar": true, "texto": qsTr("enlazar una carpeta del disco (sin copiar)…") },
                        { "vigilar": true, "texto": qsTr("vincular una carpeta del disco…") },
                        { "eagle": true, "texto": qsTr("traer una biblioteca de Eagle…") }]
                delegate: Rectangle {
                    id: accion
                    required property var modelData
                    readonly property real pide: rotuloAccion.implicitWidth
                    width: columna.width
                    height: Math.round(tema.fuente * 2.2)
                    color: "transparent"
                    // La encendida es una pastilla metida en el menú, no una banda de
                    // borde a borde, y se enciende fundiéndose.
                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(tema.hueco * 0.4)
                        anchors.rightMargin: Math.round(tema.hueco * 0.4)
                        radius: Math.max(2, tema.radio * 0.7)
                        color: tema.borde
                        opacity: sobreAccion.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
                    }
                    Text {
                        id: rotuloAccion
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: tema.hueco
                        width: accion.width - tema.hueco * 2
                        elide: Text.ElideRight
                        text: accion.modelData.texto
                        color: tema.texto
                        font.pixelSize: tema.fuente
                    }
                    MouseArea {
                        id: sobreAccion
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            menu.cerrar()
                            if (accion.modelData.renombrar) ventana.renombrarBiblioteca()
                            else if (accion.modelData.enlazar) vigilancia.enlazar("")
                            else if (accion.modelData.vigilar) vigilancia.vigilar("")
                            else if (accion.modelData.eagle) vigilancia.importarEagle()
                            else if (accion.modelData.nueva) ventana.bibliotecaNueva()
                            else bibliotecas.elegir(accion.modelData.nueva, accion.modelData.aparte === true)
                        }
                    }
                }
            }
        }
    }

    Liquido {
        cuadro: cuadro
        avance: menu.avance
        ancla: menu.ancla
        boton: menu.boton
    }
}
