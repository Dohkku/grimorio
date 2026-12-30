// Un filtro de la fila de filtros: «tipo ▾», o «tipo: vídeos ×» si está puesto.
//
// Lee y escribe la misma línea del buscador que se teclea a mano (consulta.js):
// no hay estado propio, así que el chip y el texto no pueden discrepar.
import QtQuick
import "consulta.js" as Consulta

Rectangle {
    id: chip
    property string icono: ""
    property string titulo: ""
    /// El campo del lenguaje de búsqueda: `tipo`, `fecha`, `color`…
    property string campo: ""
    /// `[{texto, valor, icono?}]`. El de valor "" es «sin filtro».
    property var opciones: []
    /// Nombres de valores que no salen en la lista pero pueden estar puestos
    /// (los órdenes al revés de la vista en lista): `{valor: texto}`.
    property var otrosNombres: ({})
    /// "lista", "color" o "etiquetas" (varias a la vez, cada una dentro o
    /// fuera; se eligen en su propia lista).
    property string modo: "lista"
    /// Con "grupos" abre el editor de filtros, y enseña los paréntesis puestos,
    /// que son lo único que no tiene otro botón que lo diga.
    readonly property bool deGrupos: modo === "grupos"
    readonly property string frase: modo === "etiquetas" ? Consulta.fraseEtiquetas(ventana.textoBusqueda)
                                  : deGrupos ? Consulta.fraseGrupos(ventana.textoBusqueda) : ""
    readonly property bool deFrase: modo === "etiquetas" || deGrupos
    /// Se pueden poner varios valores, dentro y fuera, sin que el menú se cierre.
    property bool varias: false
    readonly property var puestos: varias ? Consulta.valoresDe(ventana.textoBusqueda, campo) : null
    function nombreDe(v) {
        for (let i = 0; i < opciones.length; i++) if (opciones[i].valor === v) return opciones[i].texto
        return otrosNombres[v] || v
    }
    /// Un chip que no abre nada: se enciende y se apaga (repetidos).
    property string interruptor: ""

    readonly property string valor: deFrase ? "" : Consulta.leer(ventana.textoBusqueda, campo)
    readonly property bool puesto: deFrase ? frase.length > 0
                                   : varias ? puestos.dentro.length + puestos.fuera.length > 0 : valor.length > 0
    readonly property string valorTexto: {
        if (!varias) return nombreDe(valor)
        let s = puestos.dentro.map(nombreDe).join(qsTr(" o "))
        if (puestos.fuera.length > 0)
            s += (s.length > 0 ? " " : "") + qsTr("sin %1").arg(puestos.fuera.map(nombreDe).join(", "))
        return s
    }

    /// Solo el icono (y la flecha): para barras estrechas. El nombre y lo
    /// puesto salen en el menú al abrirlo.
    property bool soloIcono: false
    /// Hasta dónde llega el texto, y lo que ocupa el chip con lo justo para
    /// leerse. La fila de filtros reparte con ellos el sitio que hay.
    property real topeTexto: tema.fuente * 20
    readonly property real minimo: tema.fuente * 2 + tema.hueco * 2.4
                                   + (deFrase || varias ? Math.min(rotulo.implicitWidth, tema.fuente * 8) : rotulo.implicitWidth)
    /// Con su menú abierto son una sola pieza (Liquido.qml): sin marco ni fondo
    /// propios, que se verían dentro de la otra.
    property bool fundido: false
    height: Math.round(tema.fuente * 2)
    width: fila.implicitWidth + tema.hueco * 1.6
    radius: height / 2
    color: puesto || fundido ? "transparent" : (sobre.containsMouse ? tema.borde : "transparent")
    border.color: fundido ? "transparent" : puesto ? tema.seleccion : (sobre.containsMouse ? tema.textoTenue : tema.borde)
    border.width: 1
    Behavior on border.color { ColorAnimation { duration: 90 * tema.ritmo } }

    // El tinte de puesto, como los botones activos.
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: tema.seleccion
        opacity: chip.puesto && !chip.fundido ? 0.14 : 0
    }

    Row {
        id: fila
        anchors.centerIn: parent
        spacing: tema.hueco * 0.4
        Icono {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.modo !== "color" || !chip.puesto
            nombre: chip.icono
            color: chip.puesto ? tema.seleccion : tema.textoTenue
            width: Math.round(tema.fuente * 1.1)
            height: width
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.modo === "color" && chip.puesto
            width: Math.round(tema.fuente * 0.95)
            height: width
            radius: width / 2
            color: chip.modo === "color" && chip.puesto ? chip.valor : "transparent"
            border.color: tema.borde
            border.width: 1
        }
        Text {
            id: rotulo
            anchors.verticalCenter: parent.verticalCenter
            visible: !chip.soloIcono
            // Las etiquetas pueden ser muchas: la frase entera está en el menú.
            width: Math.min(implicitWidth, chip.topeTexto)
            elide: Text.ElideRight
            text: chip.deFrase
                  ? (chip.puesto ? chip.titulo + ": " + chip.frase : chip.titulo)
                  : chip.puesto && chip.interruptor.length === 0 && chip.modo !== "color"
                  ? chip.titulo + ": " + chip.valorTexto : chip.titulo
            color: chip.puesto ? tema.seleccion : tema.texto
            font.pixelSize: tema.fuente * 0.92
        }
        Icono {
            anchors.verticalCenter: parent.verticalCenter
            visible: !chip.puesto && chip.interruptor.length === 0 && !chip.deGrupos
            nombre: "abajo"
            color: tema.textoTenue
            width: Math.round(tema.fuente * 0.9)
            height: width
        }
        // Quitar el filtro sin abrir el menú.
        Icono {
            id: quitar
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.puesto
            nombre: "cerrar"
            color: sobreQuitar.containsMouse ? tema.texto : tema.seleccion
            width: Math.round(tema.fuente * 0.9)
            height: width
            MouseArea {
                id: sobreQuitar
                anchors.fill: parent
                anchors.margins: -tema.hueco * 0.3
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: chip.modo === "etiquetas" ? ventana.quitarFiltroEtiquetas()
                         : chip.varias ? ventana.filtrarValor(chip.campo, "", 0)
                         : chip.deGrupos ? ventana.ponerLinea(Consulta.quitarGrupos(ventana.textoBusqueda))
                                                     : ventana.ponerFiltro(chip.campo, "")
            }
        }
    }

    MouseArea {
        id: sobre
        anchors.fill: parent
        anchors.rightMargin: quitar.visible ? quitar.width + tema.hueco * 0.8 : 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (chip.deGrupos) {
                ventana.editarFiltros()
                return
            }
            if (chip.interruptor.length > 0) {
                ventana.ponerFiltro(chip.campo, chip.puesto ? "" : chip.interruptor)
                return
            }
            ventana.abrirDesplegable(chip, {
                modo: chip.modo,
                opciones: chip.opciones,
                actual: chip.valor,
                estadoDe: !chip.varias ? null : function (v) {
                    return v === "" ? (chip.puesto ? 0 : 1) : Consulta.estadoValor(ventana.textoBusqueda, chip.campo, v)
                },
                alMarcar: function (v, estado) { ventana.filtrarValor(chip.campo, v, estado) },
                alElegir: function (v) { ventana.ponerFiltro(chip.campo, v) }
            })
        }
    }
}
