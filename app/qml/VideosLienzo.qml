// Los vídeos de un lienzo, en marcha dentro de sus piezas: callados y en bucle,
// como los mira quien tiene un tablero al lado mientras trabaja.
//
// Unos pocos reproductores que se reparten las piezas, y no uno por pieza: cada
// vídeo en marcha es una tubería de decodificación entera (ver MallaVideos.qml),
// y montarlas y desmontarlas sin parar tira el programa. Aquí se hacen según
// hacen falta, hasta `tope`, y ya no se deshacen: cambian de pieza. Las que se
// quedan sin uno enseñan su portada.
import QtQuick

Item {
    id: videos
    visible: false

    /// Las piezas con vídeo que están a la vista, `[{pieza, primero, lado}]`:
    /// `primero`, si se ha elegido, y `lado`, lo grande que se ve. Las da quien
    /// tiene la mesa, y las vuelve a pedir con `repartir`.
    property var candidatas: function () { return [] }
    property bool parados: false
    readonly property int tope: 4

    /// Qué pieza lleva cada reproductor.
    property var puestas: []
    /// Tras moverse la mesa, con calma: mientras se arrastra no cambia nada.
    function repartir() { calma.restart() }
    Timer { id: calma; interval: 250; onTriggered: videos.repartirYa() }

    function repartirYa() {
        const antes = puestas
        const pedir = candidatas
        const c = pedir()
        // Lo elegido manda; después, lo que ya se movía, para no saltar de uno
        // a otro; después, lo que se ve más grande.
        c.sort(function (a, b) {
            return (b.primero ? 1 : 0) - (a.primero ? 1 : 0)
                   || (antes.indexOf(b.pieza) >= 0 ? 1 : 0) - (antes.indexOf(a.pieza) >= 0 ? 1 : 0)
                   || b.lado - a.lado
        })
        const tocan = c.slice(0, tope).map(function (x) { return x.pieza })
        // Cada una sigue con su reproductor, y las nuevas van a los libres.
        let v = antes.map(function (p) { return p && tocan.indexOf(p) >= 0 ? p : null })
        for (let i = 0; i < tocan.length; i++) {
            if (v.indexOf(tocan[i]) >= 0) continue
            const libre = v.indexOf(null)
            if (libre >= 0) v[libre] = tocan[i]
            else v.push(tocan[i])
        }
        while (hechos.count < v.length) hechos.append({})
        puestas = v
    }
    /// Suelta todas las piezas: se va a vaciar la mesa.
    function soltar() {
        calma.stop()
        puestas = puestas.map(function () { return null })
    }

    // Una lista que solo crece: con un número, `Repeater` los haría todos otra vez.
    ListModel { id: hechos }
    Repeater {
        model: hechos
        delegate: Item {
            id: puesto
            required property int index
            readonly property Item pieza: videos.puestas[index] || null
            Loader {
                id: cargador
                // Dentro de la pieza, bajo lo que tenga encima y con su espejo.
                parent: puesto.pieza ? puesto.pieza.huecoVideo : puesto
                anchors.fill: parent
                // Si falta QtMultimedia, se queda en error y se ve la portada.
                source: "qrc:/qml/Reproductor.qml"
                onLoaded: {
                    item.conMandos = false
                    item.bucle = true
                    item.silencio = true
                    item.volumen = 0
                    poner()
                }
                function poner() {
                    if (!item) return
                    const p = puesto.pieza
                    // La fuente se queda al soltarla: si vuelve la misma, no cuesta.
                    if (p) {
                        item.idElemento = p.el.id
                        item.giro = p.el.giro % 360
                        item.fuente = p.original
                    }
                    item.enPantalla = p !== null
                    obedecer()
                }
                /// Parados, congelados donde iban. El reproductor sin mandos se
                /// pone en marcha solo al llegarle un vídeo: aquí manda esto.
                function obedecer() {
                    if (item && puesto.pieza && item.enMarcha === videos.parados
                            && (videos.parados || item.duracion > 0)) item.alternar()
                }
            }
            Connections {
                target: cargador.item
                function onEnMarchaChanged() { if (videos.parados) cargador.obedecer() }
            }
            Connections {
                target: videos
                function onParadosChanged() { cargador.obedecer() }
            }
            onPiezaChanged: cargador.poner()
        }
    }
}
