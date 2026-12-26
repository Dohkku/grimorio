// El fondo de una imagen deshaciéndose: `antes` se va de arriba abajo, a
// motas, y en el filo por donde se va queda una brasa. Solo donde `despues` ya
// no tiene nada; la figura no se toca. Se pinta encima de la imagen buena.
//
// Compilado a mano a `deshacer.frag.qsb`: ver LEEME.md de esta carpeta.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float avance; // de 0, entera, a 1, sin fondo
    vec4 tinta;
    vec2 tam; // en px de pantalla
};

layout(binding = 1) uniform sampler2D antes;
layout(binding = 2) uniform sampler2D despues;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float ruido(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x),
               mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 a = texture(antes, uv);
    float fondo = clamp(a.a - texture(despues, uv).a, 0.0, 1.0);
    vec2 px = uv * tam;
    float r = ruido(px / 46.0) * 0.55 + ruido(px / 13.0) * 0.3 + ruido(px / 3.0) * 0.15;
    float v = uv.y + (r - 0.5) * 0.7;
    float corte = avance * 2.0 - 0.5;
    float queda = smoothstep(corte - 0.012, corte + 0.02, v);
    float brasa = exp(-abs(v - corte) * 26.0) * fondo;
    float vivo = brasa * step(0.001, avance) * (1.0 - smoothstep(0.85, 1.0, avance));
    vec4 sale = a * queda * fondo;
    sale.rgb += mix(tinta.rgb, vec3(1.0), brasa * 0.5) * vivo;
    sale.a = max(sale.a, vivo * 0.75);
    fragColor = sale * qt_Opacity;
}
