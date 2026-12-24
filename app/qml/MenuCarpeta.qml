// El menú de una carpeta: crear dentro, renombrar, borrar. También el de una
// carpeta dinámica, que solo se renombra o se borra: sus filtros se cambian
// desde dentro.
//
// Vive en la ventana y no dentro de la fila que lo abre. Dentro de la fila
// tendría la altura de una fila y el ancho del panel —que se puede estrechar
// hasta que no quepa una palabra—, y encima el árbol recorta lo que se sale.
// Aquí puede desbordar el panel, que es lo que un menú tiene que poder hacer.
//
// Crear y renombrar son la misma pantalla con otro rótulo: las dos piden un
// nombre y ninguna necesita más. Borrar no pregunta, porque se deshace como
// todo lo demás; lo que no se deshace es lo único que pregunta en este
// programa, y eso es vaciar la papelera.
import QtQuick
import "consulta.js" as Consulta

Item {
    id: menu
    property bool abierto: false
    // Al cerrar se desvanece en vez de desaparecer de golpe.
    visible: abierto || avance > 0
    enabled: abierto
    /// Cuánto ha inundado su sitio, de 0 a 1 (Liquido.qml).
    property real avance: abierto ? 1 : 0
    Behavior on avance { NumberAnimation { duration: (menu.abierto ? 620 : 380) * tema.ritmo } }

    /// La carpeta sobre la que se abrió, o "" si se abrió sobre el hueco del
    /// panel: entonces lo único que se puede hacer es crear en la raíz.
    property string idCarpeta: ""
    property string nombreCarpeta: ""
    /// Su color, para enseñar los dibujos como van a quedar.
    readonly property string colorCarpeta: {
        const cs = nucleo.carpetas
        for (let i = 0; i < cs.length; i++) if (cs[i].id === idCarpeta) return cs[i].color || ""
        return ""
    }
    /// "acciones" mientras se elige qué hacer, "nueva" o "renombrar" cuando ya
    /// se está escribiendo el nombre, "color" mientras se elige su color,
    /// "icono" mientras se elige su icono.
    property string modo: "acciones"
    /// Si `idCarpeta` es una carpeta dinámica (una búsqueda guardada) y no una
    /// carpeta de verdad.
    property bool dinamica: false

    /// Dónde se pinchó.
    property rect ancla: Qt.rect(0, 0, 1, 1)

    function abrir(px, py, id, nombre, esDinamica) {
        idCarpeta = id
        nombreCarpeta = nombre
        dinamica = esDinamica === true
        modo = id.length > 0 ? "acciones" : "nueva"
        // Que no se salga por abajo ni por la derecha. Un menú al que hay que
        // mover la ventana para leerlo no es un menú.
        cuadro.x = Math.min(px, menu.width - cuadro.width - tema.hueco)
        cuadro.y = Math.min(py, menu.height - cuadro.height - tema.hueco)
        ancla = Qt.rect(px, py, 1, 1)
        abierto = true
        if (modo === "nueva") empezarAEscribir("")
    }

    function cerrar() {
        abierto = false
        campo.focus = false
    }

    function empezarAEscribir(texto) {
        campo.text = texto
        campo.forceActiveFocus()
        campo.selectAll()
    }

    function confirmar() {
        const nombre = campo.text.trim()
        if (nombre.length === 0 && menu.modo === "etiquetas") nucleo.etiquetasCarpeta(menu.idCarpeta, [])
        if (nombre.length > 0) {
            if (menu.modo === "etiquetas") nucleo.etiquetasCarpeta(menu.idCarpeta, nombre.split(",").map(function (t) { return t.trim() }).filter(function (t) { return t.length > 0 }))
            else if (menu.modo === "icono") nucleo.iconoCarpeta(menu.idCarpeta, nombre)
            else if (menu.modo === "nueva") nucleo.crearCarpeta(nombre, menu.idCarpeta)
            else if (nombre !== menu.nombreCarpeta) {
                if (menu.dinamica) nucleo.renombrarBusqueda(menu.idCarpeta, nombre)
                else nucleo.renombrarCarpeta(menu.idCarpeta, nombre)
            }
        }
        menu.cerrar()
    }

    // Pinchar fuera cierra. Va antes que el cuadro para quedar por debajo.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: menu.cerrar()
    }

    Rectangle {
        id: cuadro
        width: Math.max(tema.fuente * 12, tema.lateral)
        height: columna.height + tema.hueco
        // Los iconos ocupan más que la lista de la que se viene.
        onHeightChanged: if (menu.abierto) y = Math.max(tema.hueco, Math.min(y, menu.height - height - tema.hueco))
        // El relleno, el filo y la sombra los pone el líquido.
        color: "transparent"
        border.color: tema.borde
        border.width: 0
        radius: tema.radio

        Column {
            id: columna
            y: tema.hueco * 0.5
            width: parent.width

            // El rótulo dice sobre qué se está actuando. Sin él, dos carpetas
            // con el nombre a medio leer en un panel estrecho son la misma.
            Text {
                visible: menu.modo !== "acciones"
                width: parent.width
                leftPadding: tema.hueco
                rightPadding: tema.hueco
                bottomPadding: tema.hueco * 0.4
                elide: menu.modo === "etiquetas" ? Text.ElideNone : Text.ElideMiddle
                wrapMode: menu.modo === "etiquetas" ? Text.Wrap : Text.NoWrap
                text: menu.modo === "renombrar"
                      ? qsTr("renombrar «%1»").arg(menu.nombreCarpeta)
                      : menu.modo === "color"
                      ? qsTr("color de «%1»").arg(menu.nombreCarpeta)
                      : menu.modo === "etiquetas"
                      ? qsTr("etiquetas para lo que entre en «%1»").arg(menu.nombreCarpeta)
                      : menu.modo === "icono"
                      ? qsTr("icono de «%1»").arg(menu.nombreCarpeta)
                      : (menu.idCarpeta.length > 0
                         ? qsTr("nueva dentro de «%1»").arg(menu.nombreCarpeta)
                         : qsTr("nueva carpeta"))
                color: tema.textoTenue
                font.pixelSize: tema.fuente * 0.9
            }

            // Las muestras son las mismas que las del filtro de color: datos que
            // se guardan en `folders.json`, no colores de la interfaz. La
            // primera, vacía, le quita el color.
            Flow {
                visible: menu.modo === "color"
                x: tema.hueco
                width: parent.width - tema.hueco * 2
                bottomPadding: tema.hueco * 0.4
                spacing: tema.hueco * 0.5

                Repeater {
                    model: Consulta.muestrasConNinguna()
                    delegate: Rectangle {
                        id: muestra
                        required property string modelData
                        width: Math.round(tema.fuente * 1.6)
                        height: width
                        radius: width / 2
                        color: modelData.length > 0 ? modelData : "transparent"
                        border.color: sobreMuestra.containsMouse ? tema.texto : tema.borde
                        border.width: modelData.length > 0 ? 1 : 1.5

                        // La vacía lleva una raya: «ninguno», no «blanco».
                        Rectangle {
                            visible: muestra.modelData.length === 0
                            anchors.centerIn: parent
                            width: parent.width * 0.7
                            height: 1.5
                            rotation: -45
                            color: tema.textoTenue
                        }
                        MouseArea {
                            id: sobreMuestra
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                nucleo.colorCarpeta(menu.idCarpeta, muestra.modelData)
                                menu.cerrar()
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: menu.modo === "nueva" || menu.modo === "renombrar" || menu.modo === "icono" || menu.modo === "etiquetas"
                x: tema.hueco
                width: parent.width - tema.hueco * 2
                height: Math.round(tema.fuente * 2)
                radius: tema.radio
                color: tema.fondo
                border.color: campo.activeFocus ? tema.seleccion : tema.borde
                border.width: 1

                TextInput {
                    id: campo
                    anchors.fill: parent
                    anchors.leftMargin: tema.hueco * 0.6
                    anchors.rightMargin: tema.hueco * 0.6
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    color: tema.texto
                    selectionColor: tema.seleccion
                    selectedTextColor: tema.fondo
                    font.pixelSize: tema.fuente
                    onAccepted: menu.confirmar()
                    Keys.onEscapePressed: menu.cerrar()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: (menu.modo === "icono" || menu.modo === "etiquetas") && campo.text.length === 0
                        text: menu.modo === "icono" ? qsTr("escribe o pega un emoji…") : qsTr("separadas por comas…")
                        color: tema.textoTenue
                        font.pixelSize: tema.fuente
                    }
                }
            }

            // Unos cuantos a mano: los dibujos de la interfaz, que cogen el
            // color de la carpeta, y emojis. El primero lo quita.
            Grid {
                id: rejillaIconos
                visible: menu.modo === "icono"
                x: tema.hueco * 0.6
                topPadding: tema.hueco * 0.6
                bottomPadding: tema.hueco * 0.2
                columns: 8
                readonly property real lado: Math.floor((columna.width - x * 2) / columns)

                Repeater {
                    model: menu.modo !== "icono" ? []
                           : ["", ":carpeta", ":estrella", ":biblioteca", ":etiqueta", ":lapiz", ":color", ":forma",
                              ":fotograma", ":video", ":captura", ":cubo", ":reloj", ":ojo", ":inteligente", ":nodos",
                              "🎨", "🖼️", "📷", "🎬", "🎵", "🎮", "✏️", "🔤",
                              "👤", "👗", "🏠", "🏛️", "🌿", "🐾", "🍽️", "🚗",
                              "⭐", "❤️", "🔥", "💡", "📌", "📦", "💼", "🌍"].concat(nucleo.iconosPropios().slice(0, 32))
                    delegate: Rectangle {
                        id: opcionIcono
                        required property string modelData
                        width: rejillaIconos.lado
                        height: width
                        radius: Math.max(2, tema.radio * 0.7)
                        color: sobreIcono.containsMouse ? tema.borde : "transparent"

                        IconoCarpeta {
                            anchors.centerIn: parent
                            icono: opcionIcono.modelData
                            tinte: menu.colorCarpeta
                        }
                        MouseArea {
                            id: sobreIcono
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                nucleo.iconoCarpeta(menu.idCarpeta, opcionIcono.modelData)
                                menu.cerrar()
                            }
                        }
                    }
                }
            }

            // Una imagen propia: se queda en la biblioteca y sale con los demás.
            Boton {
                visible: menu.modo === "icono"
                x: tema.hueco
                centrado: false
                icono: "mas"
                texto: qsTr("usar una imagen…")
                onPulsado: { const id = menu.idCarpeta; menu.cerrar(); traer.elegirIcono(id) }
            }

            Repeater {
                model: menu.modo !== "acciones" ? []
                       : menu.dinamica
                       ? [{ "clave": "renombrar", "texto": qsTr("renombrar") },
                          { "clave": "borrar", "texto": qsTr("borrar") }]
                       : [{ "clave": "nueva", "texto": qsTr("+ carpeta dentro") },
                          { "clave": "renombrar", "texto": qsTr("renombrar") },
                          { "clave": "color", "texto": qsTr("color…") },
                          { "clave": "icono", "texto": qsTr("icono…") },
                          { "clave": "etiquetas", "texto": qsTr("etiquetas automáticas…") },
                          nucleo.vigiladaDe(menu.idCarpeta).length > 0
                          ? { "clave": "novigilar", "texto": qsTr("desvincular %1").arg(nucleo.vigiladaDe(menu.idCarpeta)) }
                          : { "clave": "vigilar", "texto": qsTr("vincular una carpeta del disco…") },
                          { "clave": "borrar", "texto": qsTr("borrar") }]

                delegate: Rectangle {
                    id: opcion
                    required property var modelData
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
                        opacity: sobre.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: tema.hueco
                        anchors.right: parent.right
                        anchors.rightMargin: tema.hueco
                        elide: Text.ElideRight
                        text: opcion.modelData.texto
                        color: tema.texto
                        font.pixelSize: tema.fuente
                    }

                    MouseArea {
                        id: sobre
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const clave = opcion.modelData.clave
                            if (clave === "borrar" && menu.dinamica) {
                                // Como la «×» de la fila: se va el filtro
                                // guardado, no lo que encaja en él.
                                nucleo.borrarBusqueda(menu.idCarpeta)
                                menu.cerrar()
                                return
                            }
                            if (clave === "borrar") {
                                nucleo.borrarCarpeta(menu.idCarpeta)
                                // La vista puede estar enseñando justo esa
                                // carpeta: hay que sacarla de ahí o se queda
                                // mirando algo que ya no existe.
                                if (ventana.carpetaActual === menu.idCarpeta)
                                    ventana.irACarpeta("")
                                menu.cerrar()
                                return
                            }
                            if (clave === "vigilar") {
                                const destino = menu.idCarpeta
                                menu.cerrar()
                                vigilancia.vigilar(destino)
                                return
                            }
                            if (clave === "novigilar") {
                                const vs = nucleo.vigiladas
                                for (let i = 0; i < vs.length; i++)
                                    if (vs[i].carpeta === menu.idCarpeta) nucleo.dejarDeVigilar(vs[i].id)
                                menu.cerrar()
                                return
                            }
                            // Crear dentro ya no se escribe aquí: se escribe
                            // en el árbol, donde va a quedar.
                            if (clave === "nueva") {
                                const madre = menu.idCarpeta
                                menu.cerrar()
                                ventana.nuevaCarpeta(madre)
                                return
                            }
                            if (clave === "color") {
                                menu.modo = "color"
                                return
                            }
                            // Cambiar el modo vacía esta lista y se lleva por
                            // delante esta opción: después ya no ve `menu`.
                            // Por eso se guarda antes.
                            const m = menu
                            const c = nucleo.carpetas.find(function (x) { return x.id === m.idCarpeta })
                            m.modo = clave
                            m.empezarAEscribir(clave === "renombrar" ? m.nombreCarpeta
                                               : clave === "etiquetas" && c ? c.etiquetas.join(", ") : "")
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
    }
}
