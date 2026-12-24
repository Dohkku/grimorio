// Lo que distingue a una carpeta en el árbol: un emoji, uno de los dibujos de
// `iconos.js` («:estrella»), una imagen propia o, sin icono, su punto de color.
//
// El punto sin color es un aro: dice «aquí va un color» sin inventarse uno.
import QtQuick

Item {
    id: icono
    property string icono: ""
    /// En "#rrggbb", o "" sin color. Tiñe el punto y los dibujos; un emoji ya
    /// trae los suyos.
    property string tinte: ""
    /// Uno propio, de una imagen: «@0a1b2c3d4e.png».
    readonly property bool propio: icono.icono.charAt(0) === "@" && icono.icono.length > 5
    readonly property bool dibujado: icono.icono.charAt(0) === ":" && icono.icono.length > 1

    width: Math.round(tema.fuente * 1.25)
    height: width

    Rectangle {
        // También si la imagen de uno propio ya no está.
        visible: icono.icono.length === 0 || (icono.propio && imagen.status === Image.Error)
        anchors.centerIn: parent
        width: Math.round(tema.fuente * 0.62)
        height: width
        radius: width / 2
        color: icono.tinte.length > 0 ? icono.tinte : "transparent"
        border.color: icono.tinte.length > 0 ? "transparent" : tema.textoTenue
        border.width: 1
    }
    Image {
        id: imagen
        visible: icono.propio
        anchors.fill: parent
        source: icono.propio ? nucleo.urlDeIcono(icono.icono) : ""
        sourceSize.width: 128
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        mipmap: true
    }
    Loader {
        anchors.fill: parent
        active: icono.dibujado
        sourceComponent: Icono {
            nombre: icono.icono.substring(1)
            color: icono.tinte.length > 0 ? icono.tinte : tema.textoTenue
        }
    }
    Text {
        visible: icono.icono.length > 0 && !icono.dibujado && !icono.propio
        anchors.centerIn: parent
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        // Dos letras, o un emoji que esta letra no sepa juntar, se encogen en
        // vez de pisar el nombre.
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 6
        maximumLineCount: 1
        clip: true
        textFormat: Text.PlainText
        text: icono.dibujado || icono.propio ? "" : icono.icono
        color: icono.tinte.length > 0 ? icono.tinte : tema.texto
        font.pixelSize: Math.round(tema.fuente * 1.05)
    }
}
