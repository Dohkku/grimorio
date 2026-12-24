// Crear una biblioteca: cómo se llama, dónde va y cómo se llama su carpeta.
//
// Antes se elegía una carpeta con el diálogo del sistema y la biblioteca salía
// llamándose «Grimorio» o como esa carpeta, sin preguntar. Ahora son tres datos
// a la vista, ya rellenos menos el nombre: se escribe, Intro, y lista. La
// carpeta sigue al nombre mientras nadie la toque.
import QtQuick

Item {
    id: nueva
    anchors.fill: parent
    visible: abierto || opacity > 0
    enabled: abierto
    opacity: abierto ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo; easing.type: Easing.OutQuad } }

    property bool abierto: false
    /// La carpeta la ha escrito alguien: deja de seguir al nombre.
    property bool carpetaSuya: false
    readonly property string pega: abierto ? bibliotecas.pega(sitio.texto, carpeta.texto) : ""

    function abrir() {
        nombre.texto = ""
        sitio.texto = bibliotecas.sitioPropuesto()
        carpeta.texto = ""
        carpetaSuya = false
        abierto = true
        nombre.enfocar()
    }
    function crear() {
        if (nombre.texto.trim().length === 0) { nombre.enfocar(); return }
        if (pega.length > 0) return
        if (bibliotecas.crear(nombre.texto.trim(), sitio.texto, carpeta.texto)) abierto = false
    }

    Connections {
        target: bibliotecas
        function onSitioElegido(ruta) { sitio.texto = ruta }
    }

    // Una línea: qué es y dónde se escribe.
    component Campo: Item {
        id: campo
        property string rotulo: ""
        property string pista: ""
        property alias texto: dentro.text
        /// Sitio para un botón a la derecha.
        property real aparte: 0
        signal editado()
        function enfocar() { dentro.forceActiveFocus(); dentro.selectAll() }
        width: parent ? parent.width : 0
        height: titulo.height + caja.height + Math.round(tema.fuente * 0.4)

        Text {
            id: titulo
            text: campo.rotulo
            color: tema.textoTenue
            font.pixelSize: Math.round(tema.fuente * 0.92)
        }
        Rectangle {
            id: caja
            anchors.bottom: parent.bottom
            width: parent.width - campo.aparte
            height: Math.round(tema.fuente * 2.5)
            radius: tema.radio
            color: tema.fondo
            border.color: dentro.activeFocus ? tema.seleccion : tema.borde
            border.width: 1
            TextInput {
                id: dentro
                anchors.fill: parent
                anchors.leftMargin: Math.round(tema.fuente * 0.8)
                anchors.rightMargin: Math.round(tema.fuente * 0.8)
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                activeFocusOnTab: true
                color: tema.texto
                selectionColor: tema.seleccion
                selectedTextColor: tema.fondo
                font.pixelSize: tema.fuente
                onTextEdited: campo.editado()
                onAccepted: nueva.crear()
                Keys.onEscapePressed: nueva.abierto = false
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: dentro.text.length === 0
                    text: campo.pista
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: nueva.abierto = false
    }
    Rectangle {
        anchors.fill: parent
        color: tema.fondo
        opacity: 0.75
    }

    Rectangle {
        id: tarjeta
        Cristal {
            anchors.fill: parent
            radio: parent.radius
            relleno: tema.panel
            marco: true
            altura: 2
            entrada: true
            desde: Item.Center
        }
        readonly property real aire: Math.round(tema.fuente * 1.8)
        anchors.centerIn: parent
        width: Math.round(Math.min(tema.fuente * 38, nueva.width * 0.9))
        height: columna.height + aire * 2
        radius: Math.max(tema.radio, tema.radioPanel)
        color: "transparent"

        MouseArea { anchors.fill: parent }

        Column {
            id: columna
            x: tarjeta.aire
            y: tarjeta.aire
            width: parent.width - tarjeta.aire * 2
            spacing: Math.round(tema.fuente * 1.2)

            Text {
                text: qsTr("Biblioteca nueva")
                color: tema.texto
                font.pixelSize: Math.round(tema.fuente * 1.45)
                font.weight: Font.DemiBold
            }
            Campo {
                id: nombre
                rotulo: qsTr("Nombre")
                pista: qsTr("Referencias, Cliente, Personajes…")
                onEditado: if (!nueva.carpetaSuya) carpeta.texto = bibliotecas.carpetaPara(texto)
            }
            Campo {
                id: sitio
                rotulo: qsTr("Dónde")
                aparte: elegir.width + Math.round(tema.fuente * 0.6)
                Boton {
                    id: elegir
                    centrado: false
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    altura: Math.round(tema.fuente * 2.5)
                    texto: qsTr("elegir…")
                    onPulsado: bibliotecas.pedirSitio()
                }
            }
            Campo {
                id: carpeta
                rotulo: qsTr("Carpeta")
                pista: qsTr("sale del nombre")
                onEditado: nueva.carpetaSuya = texto.length > 0
            }
            // Lo que va a pasar o por qué no puede, siempre en el mismo sitio:
            // el diálogo no crece ni encoge mientras se escribe.
            Text {
                readonly property bool mal: nueva.pega.length > 0 && carpeta.texto.length > 0
                width: parent.width
                height: Math.round(tema.fuente * 1.4)
                elide: mal ? Text.ElideRight : Text.ElideMiddle
                text: mal ? nueva.pega
                          : carpeta.texto.length > 0 ? bibliotecas.rutaDe(sitio.texto, carpeta.texto) : ""
                color: mal ? tema.seleccion : tema.textoTenue
                font.pixelSize: Math.round(tema.fuente * 0.92)
            }
            Row {
                anchors.right: parent.right
                spacing: Math.round(tema.fuente * 0.6)
                Boton {
                    centrado: false
                    altura: Math.round(tema.fuente * 2.4)
                    texto: qsTr("cancelar")
                    onPulsado: nueva.abierto = false
                }
                Boton {
                    centrado: false
                    altura: Math.round(tema.fuente * 2.4)
                    texto: qsTr("crear y abrir")
                    activo: true
                    enabled: nombre.texto.trim().length > 0 && nueva.pega.length === 0
                    opacity: enabled ? 1 : 0.45
                    onPulsado: nueva.crear()
                }
            }
        }
    }
}
