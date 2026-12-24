// La luz de detrás de todo en los temas de cristal.
//
// Tres manchas grandes de color sobre `tema.base` y un grano encima para que
// los degradados no se vean a escalones. Con `tema.ambienteVivo`, la tercera
// toma el color de lo elegido y cambia despacio de uno a otro: el panel de
// detalle se tiñe de lo que se está mirando.
//
// Sin manchas en el tema (todas transparentes) no se crea nada y queda el
// color de la base, que en los temas de siempre es el del fondo.
import QtQuick

Rectangle {
    id: ambiente
    color: tema.base

    /// El color de lo elegido, o transparente si no hay nada.
    property color vivo: "transparent"
    /// Los tres colores: los de la luz elegida en los ajustes, si el tema la
    /// tiene, o los del tema.
    readonly property var colores: {
        const elegida = ajustes.ambiente
        const ls = tema.ambientes
        for (let i = 0; i < ls.length; i++)
            if (ls[i].nombre === elegida) return ls[i].colores
        return [tema.ambiente1, tema.ambiente2, tema.ambiente3]
    }
    readonly property color luz1: colores[0]
    readonly property color luz2: colores[1]
    readonly property color luz3: colores[2]
    readonly property bool hayLuz: luz1.a > 0 || luz2.a > 0 || luz3.a > 0
                                   || (tema.ambienteVivo && vivo.a > 0)
    readonly property real lado: Math.max(width, height)

    component Mancha: Image {
        id: mancha
        required property color tinte
        property real cx: 0
        property real cy: 0
        property real r: ambiente.lado * 0.5
        x: cx - r
        y: cy - r
        width: r * 2
        height: r * 2
        visible: tinte.a > 0
        source: visible ? "image://grim/luz/" + tinte.toString().substring(1) : ""
        smooth: true
        asynchronous: false
        cache: true
    }

    Loader {
        anchors.fill: parent
        active: ambiente.hayLuz
        sourceComponent: Item {
            id: luces
            Mancha {
                tinte: ambiente.luz1
                cx: luces.width * 0.08
                cy: luces.height * 0.05
                r: ambiente.lado * 0.55
            }
            Mancha {
                tinte: ambiente.luz2
                cx: luces.width * 0.55
                cy: luces.height * 1.05
                r: ambiente.lado * 0.6
            }

            // La del lado del panel de detalle. Dos capas que se cruzan: al
            // cambiar de color, la nueva sale encima de la vieja en vez de
            // saltar de golpe.
            Item {
                id: viva
                anchors.fill: parent
                // El color de una foto llega macizo; el del tema ya trae su alfa.
                opacity: tema.ambienteVivo && ambiente.vivo.a > 0 ? 0.6 : 1
                Behavior on opacity { NumberAnimation { duration: 700 * tema.ritmo } }
                readonly property color quiere: tema.ambienteVivo && ambiente.vivo.a > 0
                                                ? ambiente.vivo : ambiente.luz3
                property bool turnoA: true
                property color colorA: quiere
                property color colorB: "transparent"
                onQuiereChanged: {
                    if (turnoA) colorB = quiere
                    else colorA = quiere
                    turnoA = !turnoA
                }
                Mancha {
                    tinte: viva.colorA
                    cx: luces.width * 0.95
                    cy: luces.height * 0.22
                    r: ambiente.lado * 0.5
                    opacity: viva.turnoA ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 700 * tema.ritmo; easing.type: Easing.InOutQuad } }
                }
                Mancha {
                    tinte: viva.colorB
                    cx: luces.width * 0.95
                    cy: luces.height * 0.22
                    r: ambiente.lado * 0.5
                    opacity: viva.turnoA ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 700 * tema.ritmo; easing.type: Easing.InOutQuad } }
                }
            }
        }
    }

    Image {
        anchors.fill: parent
        visible: tema.grano > 0
        source: visible ? "image://grim/grano" : ""
        fillMode: Image.Tile
        opacity: tema.grano
        smooth: false
    }
}
