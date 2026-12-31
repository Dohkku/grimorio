// Una imagen en gris: solo su luz, para mirar los valores sin que el color
// engañe.
//
// Compilado a mano a `gris.frag.qsb`: ver LEEME.md de esta carpeta.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
};

layout(binding = 1) uniform sampler2D fuente;

void main() {
    vec4 c = texture(fuente, qt_TexCoord0);
    // El alfa viene ya multiplicado, así que lo transparente sigue siéndolo.
    fragColor = vec4(vec3(dot(c.rgb, vec3(0.2126, 0.7152, 0.0722))), c.a) * qt_Opacity;
}
