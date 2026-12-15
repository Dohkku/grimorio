// Un menú que es un líquido: sale de su botón, se reparte por su sitio y lo
// llena, y abierto sigue siendo una sola pieza con el botón.
//
// Todo es una forma, descrita por su distancia con signo, con su borde nítido:
//
//   la pestaña   el botón, alargado hasta entrar en el panel
//   el panel     una caja redonda, el recipiente
//   el líquido   ocho gotas que salen de la boca del botón y viajan cada una a
//                su rincón, unas antes que otras, fundidas entre sí
//
// Se ve lo que hay de líquido dentro del recipiente, unido a la pestaña con un
// cuello blando. Al final las gotas cubren el panel entero y queda su forma. En
// el borde, como en cualquier vidrio de Grimorio, lo de detrás se dobla y hay
// un filo de luz; mientras se mueve también se dobla lo de dentro.
//
// Compilado a mano a `liquido.frag.qsb`: ver LEEME.md de esta carpeta.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // De 0, solo el botón, a 1, lleno.
    float avance;
    // Todo en px, desde la esquina de este elemento. Rectángulos: x, y, ancho
    // y alto.
    vec2 tam;
    vec4 panel;
    // El botón; ancho 0 si no hay (un clic derecho).
    vec4 pestana;
    vec2 radios;      // del panel y de la pestaña
    // Por dónde entra el líquido: centro y medio ancho.
    vec3 boca;
    float fusion;     // lo blando del cuello
    float bisel;
    float refraccion;
    float filo;
    float brillo;     // luz del filo, con vidrio
    vec4 raya;        // el color del contorno, sin vidrio
};

layout(binding = 1) uniform sampler2D fondo;
layout(binding = 2) uniform sampler2D dentro;

float caja(vec2 p, vec4 r, float radio) {
    vec2 b = r.zw * 0.5;
    vec2 q = abs(p - r.xy - b) - b + min(radio, min(b.x, b.y));
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - min(radio, min(b.x, b.y));
}

float unir(float a, float b, float k) {
    float h = max(k - abs(a - b), 0.0) / max(k, 0.001);
    return min(a, b) - h * h * k * 0.25;
}

float cortar(float a, float b, float k) { return -unir(-a, -b, k); }

// Sale deprisa y llega frenando, como algo espeso.
float llegar(float desde, float dura) {
    float t = clamp((avance - desde) / dura, 0.0, 1.0);
    return 1.0 - (1.0 - t) * (1.0 - t) * (1.0 - t);
}

float gota(vec2 p, vec2 sitio, float desde, float gorda) {
    float t = llegar(desde, 0.62);
    vec2 c = mix(boca.xy, panel.xy + sitio * panel.zw, t);
    float diagonal = length(panel.zw);
    return length(p - c) - mix(min(boca.z, panel.w * 0.2), diagonal * gorda, t * t);
}

// Lo lejos que se está del frente del líquido, sin contar las paredes: lo que
// toca la pared ya está en su sitio y se lee.
float frente;

float forma(vec2 p) {
    frente = -1e5;
    float lleno = smoothstep(0.62, 1.0, avance);
    // Al llegar a las paredes empuja un poco y vuelve.
    float golpe = clamp((avance - 0.6) / 0.4, 0.0, 1.0);
    float empuje = sin(golpe * 3.14159) * (1.0 - golpe) * bisel * 0.45;
    float d = 1e5;

    if (avance < 1.0) {
        float k = length(panel.zw) * 0.14;
        // La boca, de 0 a 1 a lo ancho: hacia el lado que tiene más sitio va
        // el grueso, y el otro se llena con lo que rebosa.
        float m = clamp((boca.x - panel.x) / panel.z, 0.0, 1.0);
        float liq = gota(p, vec2(m, 0.12), 0.00, 0.16);
        liq = unir(liq, gota(p, vec2(mix(m, 0.5, 0.35), 0.42), 0.05, 0.20), k);
        liq = unir(liq, gota(p, vec2(m * 0.35, 0.28), 0.12, 0.17), k);
        liq = unir(liq, gota(p, vec2(mix(m, 1.0, 0.6), 0.20), 0.14, 0.19), k);
        liq = unir(liq, gota(p, vec2(0.20, 0.72), 0.19, 0.22), k);
        liq = unir(liq, gota(p, vec2(0.72, 0.62), 0.23, 0.23), k);
        liq = unir(liq, gota(p, vec2(0.45, 0.95), 0.29, 0.22), k);
        liq = unir(liq, gota(p, vec2(0.96, 0.90), 0.35, 0.24), k);
        // Primero baja el cuello y por él sale el líquido. Con todas las gotas
        // juntas en la boca desde el principio, el menú nacía como una burbuja
        // suelta debajo del botón y se unían después.
        if (pestana.z > 0.0) liq += (1.0 - smoothstep(0.03, 0.17, avance)) * length(panel.zw) * 0.4;
        // Los huecos que queden entre gotas se cierran solos.
        liq -= lleno * length(panel.zw) * 0.6;
        frente = liq;
        d = cortar(caja(p, panel, radios.x) - empuje, liq, mix(fusion * 1.4, 0.001, lleno));
    } else {
        d = caja(p, panel, radios.x);
    }

    if (pestana.z > 0.0) {
        // El botón baja hasta meterse en el panel, antes de que haya líquido.
        float t = llegar(0.0, 0.06);
        vec4 r = pestana;
        r.w = mix(pestana.w, max(pestana.w, panel.y + radios.x * 1.5 - pestana.y), t);
        d = unir(d, caja(p, r, radios.y), fusion * t + 0.001);
    }
    return d;
}

void main() {
    vec2 p = qt_TexCoord0 * tam;
    float d = forma(p);
    float alFrente = frente;
    float aa = max(fwidth(d), 0.0001) * 0.75;
    float mascara = 1.0 - smoothstep(-aa, aa, d);
    if (mascara <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }
    vec2 n = vec2(forma(p + vec2(1.0, 0.0)) - forma(p - vec2(1.0, 0.0)),
                  forma(p + vec2(0.0, 1.0)) - forma(p - vec2(0.0, 1.0)));
    n = length(n) > 0.0001 ? normalize(n) : vec2(0.0);

    // El canto, como en `vidrio.frag`: un cuarto de círculo.
    float t = clamp(-d / max(bisel, 0.001), 0.0, 1.0);
    float canto = 1.0 - sqrt(1.0 - (1.0 - t) * (1.0 - t));
    float movido = 1.0 - smoothstep(0.75, 1.0, avance);
    vec2 doblez = n * refraccion * canto;
    // Lo que dice el botón no se mueve ni se apaga: estaba ahí antes.
    if (pestana.z > 0.0) movido *= smoothstep(pestana.y + pestana.w, panel.y + 1.0, p.y);
    float tl = clamp(-alFrente / max(bisel * 1.6, 0.001), 0.0, 1.0);
    vec2 arrastre = n * refraccion * 1.6 * (1.0 - tl) * (1.0 - tl) * movido;

    vec3 col;
    col.r = texture(fondo, clamp((p + doblez * 1.12) / tam, 0.001, 0.999)).r;
    col.g = texture(fondo, clamp((p + doblez) / tam, 0.001, 0.999)).g;
    col.b = texture(fondo, clamp((p + doblez * 0.88) / tam, 0.001, 0.999)).b;

    // Lo de dentro: quieto se lee tal cual; en marcha el borde lo dobla y lo
    // deja asomar según se hace hondo.
    vec4 c = texture(dentro, clamp((p - arrastre) / tam, 0.0, 1.0));
    float hondo = mix(1.0, tl, movido);
    col = mix(col, vec3(0.0), c.a * hondo) + c.rgb * hondo;

    // El filo de luz, o la raya del contorno en los temas sin vidrio.
    float linea = 1.0 - smoothstep(0.0, filo, -d);
    float cara = dot(n, normalize(vec2(-0.35, -1.0)));
    col += vec3(linea * brillo * (0.25 + 0.75 * max(cara, 0.0) + 0.35 * max(-cara, 0.0))
                + canto * brillo * 0.18 * (0.5 + 0.5 * cara));
    col = mix(col, raya.rgb, linea * raya.a);

    fragColor = vec4(clamp(col, 0.0, 1.0) * mascara, mascara) * qt_Opacity;
}
