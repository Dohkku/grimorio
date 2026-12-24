// La marca de un selector de piezas seguidas, como una lupa de vidrio que se
// arrastra de una a otra.
//
// Va **encima** de las piezas. Su canto dobla lo que pisa y le separa un poco
// los colores, así que por el camino los iconos y las letras se deforman y
// solo la pieza en la que se para se ve limpia. La cabeza salta deprisa y la
// cola la sigue, fundidas: de viaje se estira como gel y al llegar se recoge.
// Con el ratón sobre otra pieza, se asoma hacia ella.
//
// Solo con vidrio líquido. En los demás temas cada selector pinta su marca.
//
// Vale igual para una columna, con `vertical`: entonces viaja de arriba abajo.
//
// Se pone al lado de la fila, no dentro, y después de ella, ocupando lo mismo.
import QtQuick

Item {
    id: lente
    /// Lo que se mira a través: la fila con sus piezas.
    property Item fila: null
    /// La pieza elegida y, si la hay, la que tiene el ratón encima.
    property Item pieza: null
    property Item rozada: null
    /// Lo que hay detrás de la fila, que la lente tiene que tapar con algo
    /// igual: ella es opaca, porque debajo siguen las piezas de verdad.
    property Component detras: null
    /// El velo que la distingue de lo que no está elegido.
    property color velo: tema.borde

    /// Las piezas van una debajo de otra.
    property bool vertical: false
    /// El redondeo; sin decir nada, una pastilla.
    property real esquina: grueso / 2
    /// Lo que mide a través de la marcha.
    readonly property real grueso: vertical ? width : height
    /// El lado corto de la marca, del que salen el canto y las holguras.
    readonly property real corto: vertical ? ancho : height

    visible: tema.liquido && pieza !== null && fila !== null

    readonly property real destino: !pieza ? 0 : vertical ? pieza.y : pieza.x
    readonly property real ancho: !pieza ? 0 : vertical ? pieza.height : pieza.width
    property real cabeza: destino
    property real cola: destino
    property real anchoVivo: ancho
    /// Al aparecer nace en su sitio; el viaje es para cambiar de pieza.
    property bool suelta: false
    Timer { interval: 150; running: lente.visible && !lente.suelta; onTriggered: lente.suelta = true }
    onVisibleChanged: if (!visible) suelta = false
    Behavior on cabeza { enabled: lente.suelta; NumberAnimation { duration: 200 * tema.ritmo; easing.type: Easing.OutCubic } }
    Behavior on cola { enabled: lente.suelta; NumberAnimation { duration: 460 * tema.ritmo; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
    Behavior on anchoVivo { enabled: lente.suelta; NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }
    // Mientras viaja se aplasta un poco: se estira a lo largo y adelgaza.
    readonly property real estiron: Math.min(1, Math.abs(cabeza - cola) / Math.max(1, anchoVivo))
    readonly property bool viajando: Math.abs(cabeza - cola) > 0.5
    property real asomo: rozada && rozada !== pieza
                         ? (vertical ? rozada.y + rozada.height / 2 : rozada.x + rozada.width / 2) : destino + ancho / 2
    Behavior on asomo { enabled: lente.suelta; NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
    /// Cuánto dobla de más: todo de viaje, lo justo en su sitio.
    property real agitada: viajando ? 1 : 0
    Behavior on agitada { NumberAnimation { duration: (lente.viajando ? 90 : 260) * tema.ritmo; easing.type: Easing.OutCubic } }

    // Lo que hay debajo, para capturarlo. No se pinta en pantalla
    // (`esconderFuente`): una lente no puede mirar a algo que la contenga.
    Item {
        id: debajo
        anchors.fill: parent
        Loader {
            anchors.fill: parent
            anchors.margins: -lente.corto
            sourceComponent: lente.detras
        }
        ShaderEffectSource {
            anchors.fill: parent
            sourceItem: lente.visible ? lente.fila : null
            live: true
            smooth: true
        }
    }

    Vidrio {
        anchors.fill: parent
        anchors.margins: -2
        // En los extremos, sitio para el rebote: sin él, al llegar a la primera
        // o a la última la lente se pasaba y salía cortada.
        readonly property real holgura: Math.round(lente.corto * 0.4)
        anchors.leftMargin: lente.vertical ? -2 : -holgura
        anchors.rightMargin: lente.vertical ? -2 : -holgura
        anchors.topMargin: lente.vertical ? -holgura : -2
        anchors.bottomMargin: lente.vertical ? -holgura : -2
        fuente: debajo
        esconderFuente: true
        radio: lente.esquina
        // Quieta, un canto estrecho que no llega a lo de dentro; de viaje, la
        // lente entera es canto.
        bisel: (lente.corto + 4) * (0.24 + 0.26 * lente.agitada)
        refraccion: tema.fuente * (0.7 + 0.5 * lente.agitada)
        dispersion: 0.3
        escarcha: 0
        tinte: lente.velo
        saturacion: 1
        brillo: 0.9
        /// Una caja a lo largo de la marcha, centrada a través de ella.
        function tramo(desde, largo, grosor) {
            const aTraves = (lente.grueso + 4 - grosor) / 2
            return lente.vertical ? Qt.rect(aTraves, desde + holgura, grosor, largo)
                                  : Qt.rect(desde + holgura, aTraves, largo, grosor)
        }
        readonly property real alto: lente.grueso - lente.estiron * (lente.corto + 4) * 0.18
        caja: tramo(lente.cabeza, lente.anchoVivo, alto)
        // De viaje, la cola; quieta, el bulto que se asoma hacia la rozada:
        // sale de su borde, no cruza la pieza entera.
        readonly property real anchoAsomo: lente.anchoVivo * 0.62
        // Desde donde está y no desde donde va: si no, al elegir otra salía un
        // instante una burbuja suelta en el destino.
        readonly property real centro: lente.cabeza + lente.anchoVivo / 2
        // En columna se asoma menos: ahí el bulto sale por el lado largo.
        readonly property real cuanto: lente.vertical ? 0.28 : 0.42
        readonly property real xAsomo: centro + Math.max(-lente.ancho * cuanto, Math.min(lente.ancho * cuanto,
                                                (lente.asomo - centro) * cuanto)) - anchoAsomo / 2
        gota: lente.viajando ? tramo(lente.cola, lente.anchoVivo, alto)
                             : tramo(xAsomo, anchoAsomo, alto * 0.62)
        radioGota: Math.min(lente.esquina, gota.width / 2, gota.height / 2)
        // Según lo separadas que estén: fundir dos iguales una encima de otra
        // las hincha, y la lente se salía de su sitio.
        readonly property real separadas: lente.viajando ? Math.abs(lente.cabeza - lente.cola)
                                                         : Math.abs(xAsomo + anchoAsomo / 2 - centro)
        blanduraGota: Math.min(lente.anchoVivo * 0.6, alto, separadas * 0.8)
    }
}
