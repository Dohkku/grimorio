// Qué hacen ← y → sin más teclas con un vídeo o un sonido delante: moverse por
// él o pasar a otro. Se pasa cuando moverse ya no tiene sentido: contra el
// principio, contra el final, o si dura menos que un salto.
.pragma library

var SALTO = 5000

/// Si ya no queda a dónde moverse hacia ese lado. Hacia delante, cuando falta
/// menos de un salto: nunca se va al final mismo, que con el bucle puesto es
/// otra vez el principio, y la flecha no saldría nunca de ahí. Y haber llegado
/// se recuerda un momento, por si entretanto el bucle da la vuelta.
function enElBorde(e) {
    if (!(e.dura > 0)) return false
    if (e.borde === e.sentido && e.haceSalto < 3500) return true
    return e.sentido > 0 ? e.dura - e.pos <= SALTO : e.pos < 1000
}

/// "saltar", "pasar" o "nada". `e` lleva:
///   sentido     -1 o 1
///   pos, dura   en milisegundos; `dura` es 0 mientras no se sabe
///   repetida    la tecla sigue apretada desde antes
///   paso        esa misma pulsación ya pasó de elemento
///   haceSalto   milisegundos desde el último salto, y `seguidos`, cuántos van
///   borde       -1 o 1 si ese salto llegó al principio o al último tramo; si no, 0
///   hacePase    milisegundos desde que se pasó de elemento, y `pase`, hacia dónde
function decidir(e) {
    // Tener la tecla apretada recorre, y al llegar se queda: pasar es otra
    // pulsación, que si no, rebobinar acabaría en otro vídeo.
    if (e.repetida) return e.paso || enElBorde(e) ? "nada" : "saltar"
    // Recién llegado pasando, se sigue pasando: ir al quinto son cinco toques.
    if (e.hacePase < 1200 && e.pase === e.sentido) return "pasar"
    if (e.dura > 0 && e.dura <= SALTO) return "pasar"
    if (!enElBorde(e)) return "saltar"
    // A golpes es fácil dar uno de más.
    return e.seguidos > 1 && e.haceSalto < 450 ? "nada" : "pasar"
}
