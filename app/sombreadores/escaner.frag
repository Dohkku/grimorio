// Una imagen mientras el programa la mira: una línea de luz la recorre de lado
// a lado y, por donde acaba de pasar, se encienden los contornos y unos puntos
// donde hay forma.
//
// Compilado a mano a `escaner.frag.qsb`: ver LEEME.md de esta carpeta.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Dónde va la línea, de 0 a 1, y hacia dónde: 1 baja, -1 sube.
    float fase;
    float sentido;
    // Cuánto se nota, de 0 a 1: entra y se va con esto.
    float fuerza;
    vec4 tinta;
    vec2 tam; // en px de pantalla
};

layout(binding = 1) uniform sampler2D source;

float luz(vec2 p) {
    vec4 c = texture(source, p);
    return dot(c.rgb, vec3(0.299, 0.587, 0.114));
}

float contorno(vec2 p, vec2 d) {
    float gx = luz(p + vec2(d.x, 0.0)) - luz(p - vec2(d.x, 0.0));
    float gy = luz(p + vec2(0.0, d.y)) - luz(p - vec2(0.0, d.y));
    return length(vec2(gx, gy));
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 c = texture(source, uv);
    float lejos = (uv.y - fase) * sentido;              // negativo: ya pasó
    float estela = lejos < 0.0 ? exp(lejos * 4.5) : 0.0;
    float linea = exp(-abs(uv.y - fase) * tam.y / 2.5);
    float halo = exp(-abs(uv.y - fase) * tam.y / 26.0);

    vec2 d = 1.4 / tam;
    float borde = smoothstep(0.05, 0.28, contorno(uv, d));

    // Una rejilla de puntos: cada uno se enciende según la forma que tenga
    // debajo, medida en su centro.
    float paso = clamp(min(tam.x, tam.y) / 16.0, 9.0, 34.0);
    vec2 celda = uv * tam / paso;
    vec2 centro = (floor(celda) + 0.5) * paso / tam;
    float hay = smoothstep(0.06, 0.3, contorno(centro, 3.0 / tam));
    float punto = (1.0 - smoothstep(0.07, 0.13, length(fract(celda) - 0.5))) * hay;

    vec3 apagada = mix(c.rgb, vec3(dot(c.rgb, vec3(0.299, 0.587, 0.114))), 0.55) * 0.62;
    vec3 v = mix(apagada, c.rgb, 0.25 + 0.75 * estela);
    v += tinta.rgb * c.a * (borde * estela * 0.9 + halo * 0.22);
    v = mix(v, mix(tinta.rgb, vec3(1.0), 0.45) * c.a, max(punto * estela, linea * 0.85));
    fragColor = vec4(mix(c.rgb, v, fuerza), c.a) * qt_Opacity;
}
