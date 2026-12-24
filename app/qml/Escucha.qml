// Oír un sonido de fuera antes de traerlo. En su archivo por lo mismo que
// Reproductor.qml: sin QtMultimedia, lo que no carga es esto y nada más.
import QtQuick
import QtMultimedia

Item {
    id: raiz
    property string de: ""
    readonly property bool sonando: medio.playbackState === MediaPlayer.PlayingState
    function alternar(url) {
        if (sonando && de === url) { medio.stop(); return }
        de = url
        medio.source = url
        medio.play()
    }
    function parar() { medio.stop() }
    MediaPlayer { id: medio; audioOutput: AudioOutput { } }
}
