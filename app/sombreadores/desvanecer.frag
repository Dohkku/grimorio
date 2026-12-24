// Una hoja que se desplaza, apagándose por arriba y por abajo donde sigue
// habiendo cosas, en vez de cortarlas a cuchillo en el borde.
//
// Compilado a mano a `desvanecer.frag.qsb`: ver LEEME.md de esta carpeta.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // Todo en px: el alto de la hoja y cuánto se apaga en cada lado; 0, nada.
    float alto;
    float arriba;
    float abajo;
};

layout(binding = 1) uniform sampler2D source;

void main() {
    float y = qt_TexCoord0.y * alto;
    float a = arriba > 0.5 ? smoothstep(0.0, arriba, y) : 1.0;
    float b = abajo > 0.5 ? smoothstep(0.0, abajo, alto - y) : 1.0;
    fragColor = texture(source, qt_TexCoord0) * a * b * qt_Opacity;
}
