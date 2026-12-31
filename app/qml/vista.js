// Cómo se mira un elemento: su giro y, si va en espejo, 3600 más. Viajan en un
// solo número (`Item::vista` en el núcleo) y son vueltas enteras, así que rotar
// esos grados ya gira bien; el espejo lo pone quien pinta, con `escala`.
.pragma library

function enEspejo(vista) { return vista >= 3600 }

/// El `xScale` de lo que ya está girado: le da la vuelta a lo que se ve.
function escala(vista) { return enEspejo(vista) ? -1 : 1 }

/// El giro tras un cuarto de vuelta: 1 a la derecha, -1 a la izquierda, como se
/// ve. En espejo, por dentro es al revés.
function girada(vista, sentido) {
    return (vista % 360 + 90 * sentido * escala(vista) + 360) % 360
}
