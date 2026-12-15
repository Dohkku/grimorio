// Los títulos de las columnas de la vista en lista.
//
// Las columnas son las de `ventana.columnasLista`, igual que las de cada fila
// (ver `Celda.qml`): la cabecera no sabe nada que las filas no sepan, así que
// no se pueden desalinear. Pinchar un título ordena por esa columna; otra vez,
// al revés; la tercera, vuelve al orden de cada uno.
import QtQuick
import "consulta.js" as Consulta

Rectangle {
    id: cabecera
    implicitHeight: Math.round(tema.fuente * 2.3)
    color: tema.fondo
    clip: true

    /// Los dos órdenes de cada columna, en el lenguaje del buscador: el
    /// primero es el que se espera al pinchar (lo más nuevo, lo más pesado, de
    /// la A a la Z) y el segundo, el mismo al revés.
    readonly property var ordenDe: ({
        "nombre": ["nombre", "nombre-desc"],
        "tipo": ["tipo", "tipo-desc"],
        "medidas": ["medidas", "medidas-asc"],
        "peso": ["peso", "peso-asc"],
        "estrellas": ["estrellas", "estrellas-asc"],
        "fecha": ["recientes", "antiguos"]
    })
    readonly property string ordenPuesto: Consulta.leer(ventana.textoBusqueda, "orden")

    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: tema.borde
    }

    // Primer clic, su orden; segundo, al revés; tercero, se quita. La flecha
    // dice cuál de los dos está puesto.
    component Titulo: Text {
        id: titulo
        property string clave: ""
        property string rotulo: ""
        readonly property var ordenes: cabecera.ordenDe[clave] || []
        readonly property int puestoEn: ordenes.indexOf(cabecera.ordenPuesto)
        readonly property bool puesto: puestoEn >= 0
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        elide: Text.ElideRight
        text: rotulo + (puestoEn === 0 ? "  ↓" : puestoEn === 1 ? "  ↑" : "")
        color: puesto || raton.containsMouse ? tema.texto : tema.textoTenue
        font.pixelSize: tema.fuente * 0.85
        font.weight: puesto ? Font.DemiBold : Font.Medium

        MouseArea {
            id: raton
            anchors.fill: parent
            hoverEnabled: true
            enabled: titulo.ordenes.length > 0
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: ventana.ponerFiltro("orden", titulo.puestoEn === 0 ? titulo.ordenes[1]
                                                     : titulo.puestoEn === 1 ? "" : titulo.ordenes[0])
        }
    }

    // El sitio de la miniatura, y el nombre a continuación hasta las columnas.
    Titulo {
        // Las mismas cuentas que la fila (Celda.qml): sangría, miniatura y aire.
        x: ventana.orillaMalla + Math.round(tema.hueco * 0.4) + Math.round(ventana.ladoMiniaturaLista * 1.3)
           + Math.round(tema.hueco * 1.2)
        width: columnas.x - x - tema.hueco
        clave: "nombre"
        rotulo: qsTr("nombre")
    }

    Row {
        id: columnas
        anchors.right: parent.right
        anchors.rightMargin: ventana.orillaMalla + tema.hueco
        height: parent.height

        Repeater {
            model: ventana.columnasLista
            delegate: Item {
                id: hueco
                required property var modelData
                width: modelData.ancho
                height: columnas.height
                Titulo {
                    width: parent.width - tema.hueco
                    clave: hueco.modelData.clave
                    rotulo: hueco.modelData.titulo
                }
            }
        }
    }
}
