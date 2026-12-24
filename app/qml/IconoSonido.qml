// El altavoz de los mandos, que dice cuánto suena y no solo si suena.
//
// Las dos ondas se encienden con el volumen: la de cerca en el primer tercio
// de la barra y la de lejos de la mitad hacia arriba. En silencio se recogen y
// en su sitio sale un aspa. Antes era un emoji, que lo pinta la letra del
// sistema: cada ordenador enseñaba el suyo, a color y sin seguir al tema.
import QtQuick
import QtQuick.Shapes

Item {
    id: icono
    property color color: tema.texto
    property real grosor: 1.7
    /// Dónde está la barra del volumen, de 0 a 1.
    property real volumen: 1
    property bool silencio: false

    readonly property bool callado: silencio || volumen <= 0
    /// Cuánto se enciende cada onda, de 0 a 1.
    readonly property real cerca: callado ? 0 : Math.min(1, 0.3 + volumen * 2.1)
    readonly property real lejos: callado ? 0 : Math.max(0.22, Math.min(1, (volumen - 0.45) / 0.35))

    layer.enabled: true
    layer.samples: 4
    layer.smooth: true

    component Trazo: Shape {
        id: trazo
        property string camino: ""
        property color relleno: "transparent"
        width: 24
        height: 24
        Behavior on opacity { NumberAnimation { duration: 160 * tema.ritmo; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220 * tema.ritmo; easing.type: Easing.OutBack } }
        ShapePath {
            strokeColor: icono.color
            strokeWidth: icono.grosor
            fillColor: trazo.relleno
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: trazo.camino }
        }
    }

    Item {
        width: 24
        height: 24
        transformOrigin: Item.TopLeft
        scale: Math.min(icono.width, icono.height) / 24
        x: (icono.width - 24 * scale) / 2
        y: (icono.height - 24 * scale) / 2

        Trazo {
            relleno: icono.color
            camino: "M3.8 9.6 H7 L11.4 6 V18 L7 14.4 H3.8 Z"
        }
        Trazo {
            camino: "M14.8 9.2 A4 4 0 0 1 14.8 14.8"
            opacity: icono.cerca
            scale: icono.callado ? 0.6 : 1
        }
        Trazo {
            camino: "M17.6 6.5 A7.8 7.8 0 0 1 17.6 17.5"
            opacity: icono.lejos
            scale: icono.callado ? 0.6 : 1
        }
        Trazo {
            camino: "M15.4 9.6 L20.2 14.4 M20.2 9.6 L15.4 14.4"
            opacity: icono.callado ? 1 : 0
            scale: icono.callado ? 1 : 0.6
        }
    }
}
