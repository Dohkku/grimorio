// El triángulo de reproducir que se convierte en las dos barras de la pausa.
//
// Es un solo dibujo con dos formas: el triángulo, partido por la mitad, son
// dos piezas de cuatro esquinas, y cada una se estira hasta su barra. Ocupa lo
// mismo en las dos, así que el botón no cambia de tamaño. Antes eran los
// signos «▶» y «❚❚», que no miden igual, y el botón daba un salto al pulsarlo.
import QtQuick
import QtQuick.Shapes

Item {
    id: icono
    property color color: tema.texto
    property bool enMarcha: false

    /// 0, el triángulo; 1, las dos barras.
    property real paso: enMarcha ? 1 : 0
    Behavior on paso { NumberAnimation { duration: 200 * tema.ritmo; easing.type: Easing.InOutCubic } }
    function entre(a, b) { return a + (b - a) * paso }

    layer.enabled: true
    layer.samples: 4
    layer.smooth: true

    Shape {
        width: 24
        height: 24
        transformOrigin: Item.TopLeft
        scale: Math.min(icono.width, icono.height) / 24
        x: (icono.width - 24 * scale) / 2
        y: (icono.height - 24 * scale) / 2

        // Con un filo del mismo color: redondea las esquinas y tapa la junta
        // de las dos mitades.
        ShapePath {
            strokeColor: icono.color
            strokeWidth: 1.6
            joinStyle: ShapePath.RoundJoin
            fillColor: icono.color
            startX: icono.entre(7.5, 7); startY: icono.entre(5, 5.5)
            PathLine { x: icono.entre(13.2, 9.6); y: icono.entre(8.5, 5.5) }
            PathLine { x: icono.entre(13.2, 9.6); y: icono.entre(15.5, 18.5) }
            PathLine { x: icono.entre(7.5, 7); y: icono.entre(19, 18.5) }
            PathLine { x: icono.entre(7.5, 7); y: icono.entre(5, 5.5) }
        }
        ShapePath {
            strokeColor: icono.color
            strokeWidth: 1.6
            joinStyle: ShapePath.RoundJoin
            fillColor: icono.color
            startX: icono.entre(13.2, 14.4); startY: icono.entre(8.5, 5.5)
            PathLine { x: icono.entre(19, 17); y: icono.entre(12, 5.5) }
            PathLine { x: icono.entre(19, 17); y: icono.entre(12, 18.5) }
            PathLine { x: icono.entre(13.2, 14.4); y: icono.entre(15.5, 18.5) }
            PathLine { x: icono.entre(13.2, 14.4); y: icono.entre(8.5, 5.5) }
        }
    }
}
