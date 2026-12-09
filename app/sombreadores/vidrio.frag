// Vidrio líquido: lo que hay detrás de un panel, doblado, esmerilado y con luz.
//
// Versión propia de la idea de liquid-glass (MIT, github.com/bilalgursen/
// liquid-glass): una forma redonda descrita por su distancia con signo, un
// bisel cerca del borde donde la imagen de detrás se dobla hacia fuera como en
// el canto de una lente, los colores un poco separados en ese canto, el centro
// esmerilado, más saturado y teñido, y un filo de luz que depende de hacia
// dónde mira cada punto del borde.
//
// La forma puede llevar una segunda caja fundida con la primera (`gota`): dos
// pastillas que se acercan se unen con un puente blando en vez de solaparse,
// y una que se estira de un sitio a otro se lee como una gota de gel.
//
// `fondo` es lo de detrás, capturado con un margen de `margen` px por cada
// lado para que el canto pueda leer lo que queda justo fuera del panel. Lleva
// mipmaps: el esmerilado lee niveles pequeños en vez de promediar cientos de
// píxeles.
//
// Compilado a mano a `vidrio.frag.qsb`: ver LEEME.md de esta carpeta.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Tamaño del elemento en px, y el margen capturado alrededor.
    vec2 tam;
    float margen;
    // La caja principal: centro y medio tamaño en px (desde la esquina de
    // arriba a la izquierda del elemento) y su radio.
    vec4 caja;
    float radio;
    // La segunda caja fundida (medio tamaño 0 = no hay) y su radio y
    // blandura del puente.
    vec4 gota;
    vec2 gotaForma;
    // El canto: ancho del bisel en px, cuánto dobla (px) y cuánto separa
    // los colores (0..0.3).
    float bisel;
    float refraccion;
    float dispersion;
    // El centro: desviación del esmerilado en px, saturación y tinte.
    float escarcha;
    float saturacion;
    vec4 tinte;
    // La luz: dirección (hacia donde está), fuerza del filo y su ancho en px.
    vec2 luz;
    float brillo;
    float filo;
    // Un resplandor que sigue al puntero al apretar: posición en px y fuerza.
    vec3 toque;
    // Dónde cae la zona de este vidrio dentro de la textura (x, y, ancho,
    // alto, de 0 a 1): toda, con captura propia; un trozo, con una compartida.
    vec4 trozo;
    // Lo de la gota (fuera de la caja principal) se ve más claro: ni
    // esmerilado ni apenas tinte. Un menú que brota de su botón deja leer el
    // botón a través. 0, igual que la caja; 1, claro del todo.
    float gotaClara;
};

layout(binding = 1) uniform sampler2D fondo;

float cajaRedonda(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float fundir(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (a - b) / k, 0.0, 1.0);
    return mix(a, b, h) - k * h * (1.0 - h);
}

float forma(vec2 p) {
    float d = cajaRedonda(p - caja.xy, caja.zw, min(radio, min(caja.z, caja.w)));
    if (gota.z > 0.0 && gota.w > 0.0) {
        float g = cajaRedonda(p - gota.xy, gota.zw, min(gotaForma.x, min(gota.z, gota.w)));
        d = fundir(g, d, max(gotaForma.y, 0.001));
    }
    return d;
}

vec2 aTextura(vec2 p) {
    vec2 t = clamp((p + margen) / (tam + 2.0 * margen), vec2(0.001), vec2(0.999));
    return trozo.xy + t * trozo.zw;
}

vec3 leer(vec2 p, float lod) {
    vec4 c = textureLod(fondo, aTextura(p), lod);
    return c.rgb;
}

// Esmerilado: doce tomas en espiral de ángulo áureo, cada una de un nivel de
// mipmap tan ancho como el hueco entre tomas.
vec3 esmerilado(vec2 p, float sigma) {
    if (sigma < 0.5) return leer(p, 0.0);
    float lod = max(log2(sigma * 0.9) - 0.6, 0.0);
    vec3 suma = vec3(0.0);
    float total = 0.0;
    for (int i = 0; i < 12; i++) {
        float f = float(i) + 0.5;
        float r = sqrt(f / 12.0) * 2.2 * sigma;
        float a = f * 2.39996323;
        float w = exp(-0.5 * r * r / (sigma * sigma));
        suma += leer(p + r * vec2(cos(a), sin(a)), lod) * w;
        total += w;
    }
    return suma / total;
}

void main() {
    vec2 p = qt_TexCoord0 * tam;
    float d = forma(p);
    float aa = max(fwidth(d), 0.0001);
    float mascara = 1.0 - smoothstep(-aa, aa, d);
    if (mascara <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    // Hacia dónde mira el borde aquí: el gradiente de la distancia.
    float e = 1.0;
    vec2 n = vec2(forma(p + vec2(e, 0.0)) - forma(p - vec2(e, 0.0)),
                  forma(p + vec2(0.0, e)) - forma(p - vec2(0.0, e)));
    n = length(n) > 0.0001 ? normalize(n) : vec2(0.0);

    // El canto: 0 en el borde, 1 pasado el bisel. El perfil es el de un
    // cuarto de círculo, como el canto pulido de una lente.
    float t = clamp(-d / max(bisel, 0.001), 0.0, 1.0);
    float canto = 1.0 - sqrt(1.0 - (1.0 - t) * (1.0 - t));
    // Doblar hacia fuera: el canto enseña lo que queda un poco más allá del
    // borde, encogido, como mira una lente gruesa.

    // El centro esmerilado se funde con el canto nítido: el canto se lee
    // como vidrio y el centro como escarcha.
    float fueraCaja = 0.0;
    if (gotaClara > 0.0) {
        float dc = cajaRedonda(p - caja.xy, caja.zw, min(radio, min(caja.z, caja.w)));
        fueraCaja = gotaClara * smoothstep(-4.0, 4.0, dc);
    }
    float sigma = escarcha * mix(0.35, 1.0, smoothstep(0.0, 1.0, t)) * (1.0 - fueraCaja);
    // En la gota apenas dobla: el botón de debajo se lee a su tamaño.
    vec2 doblez = n * refraccion * canto * (1.0 - 0.85 * fueraCaja);
    vec3 col;
    if (dispersion > 0.0 && canto > 0.001) {
        float s = dispersion * canto;
        col = vec3(esmerilado(p + doblez * (1.0 + s), sigma).r,
                   esmerilado(p + doblez, sigma).g,
                   esmerilado(p + doblez * (1.0 - s), sigma).b);
    } else {
        col = esmerilado(p + doblez, sigma);
    }

    // Más vivo que lo de detrás, y teñido.
    float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
    col = mix(vec3(luma), col, saturacion);
    col = mix(col, tinte.rgb, tinte.a * (1.0 - 0.8 * fueraCaja));

    // El filo de luz: una raya fina pegada al borde, más clara del lado que
    // mira a la luz y un reflejo más tenue en el contrario, como un canto
    // de vidrio con luz de arriba.
    float raya = 1.0 - smoothstep(0.0, filo, -d);
    float cara = dot(n, normalize(luz));
    float luzFilo = raya * brillo * (0.25 + 0.75 * max(cara, 0.0) + 0.35 * max(-cara, 0.0));
    // El canto también recoge algo de luz por dentro, más ancho y suave.
    float luzCanto = canto * brillo * 0.18 * (0.5 + 0.5 * cara);
    col += vec3(luzFilo + luzCanto);

    // Al apretar: un resplandor blando donde está el dedo.
    if (toque.z > 0.0) {
        float r = length(p - toque.xy) / max(min(tam.x, tam.y) * 0.6, 1.0);
        col += vec3(toque.z * 0.22 * exp(-r * r * 2.0));
    }

    fragColor = vec4(clamp(col, 0.0, 1.0) * mascara, mascara) * qt_Opacity;
}
