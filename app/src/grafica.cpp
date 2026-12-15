#include "grafica.h"

#include <QElapsedTimer>
#include <QOffscreenSurface>
#include <QOpenGLContext>
#include <QOpenGLFramebufferObject>
#include <QOpenGLFunctions>
#include <QOpenGLShaderProgram>
#include <QVector>
#include <algorithm>

namespace grafica {

namespace {

constexpr int LADO = 1024;
/// Qué parte de la ventana es vidrio con los dos paneles abiertos: un tercio
/// largo, contando las barras que flotan.
constexpr double PARTE_DE_VIDRIO = 0.4;
/// Si una sola vuelta pasa de esto no hay nada más que averiguar.
constexpr double DEMASIADO_MS = 80.0;

const char *VERTICES = R"(
attribute vec2 posicion;
varying vec2 uv;
void main() {
    uv = posicion * 0.5 + 0.5;
    gl_Position = vec4(posicion, 0.0, 1.0);
}
)";

// El esmerilado de `sombreadores/vidrio.frag`, que es casi todo su coste, en
// el GLSL más viejo: lo entienden OpenGL de escritorio y OpenGL ES.
const char *FRAGMENTOS = R"(
#ifdef GL_ES
precision highp float;
#endif
varying vec2 uv;
uniform sampler2D fondo;
void main() {
    vec3 suma = vec3(0.0);
    float total = 0.0;
    for (int i = 0; i < 12; i++) {
        float f = float(i) + 0.5;
        float r = sqrt(f / 12.0) * 2.2;
        float a = f * 2.39996323;
        float w = exp(-0.5 * r * r);
        suma += texture2D(fondo, uv + r * 0.012 * vec2(cos(a), sin(a)), 2.5).rgb * w;
        total += w;
    }
    gl_FragColor = vec4(suma / total, 1.0);
}
)";

} // namespace

bool esPorSoftware(const QString &tarjeta)
{
    if (tarjeta.trimmed().isEmpty()) return true;
    for (const char *s : { "llvmpipe", "softpipe", "swrast", "swiftshader", "software",
                           "microsoft basic render", "gdi generic" })
        if (tarjeta.contains(QLatin1String(s), Qt::CaseInsensitive)) return true;
    return false;
}

Nivel decidir(const Medida &m)
{
    if (m.porSoftware) return Nivel::Noche;
    return m.ms > 0 && m.ms <= TOPE_MS ? Nivel::Liquido : Nivel::Plano;
}

Medida medir(const QSize &pantalla)
{
    Medida m;
    QOpenGLContext ctx;
    if (!ctx.create()) return m;
    QOffscreenSurface superficie;
    superficie.setFormat(ctx.format());
    superficie.create();
    if (!superficie.isValid() || !ctx.makeCurrent(&superficie)) return m;

    auto *gl = ctx.functions();
    m.tarjeta = QString::fromLatin1(reinterpret_cast<const char *>(gl->glGetString(GL_RENDERER)));
    m.porSoftware = esPorSoftware(m.tarjeta);
    if (m.porSoftware) {
        ctx.doneCurrent();
        return m;
    }

    {
        QOpenGLShaderProgram programa;
        programa.addShaderFromSourceCode(QOpenGLShader::Vertex, VERTICES);
        programa.addShaderFromSourceCode(QOpenGLShader::Fragment, FRAGMENTOS);
        programa.bindAttributeLocation("posicion", 0);
        QOpenGLFramebufferObject lienzo(LADO, LADO);
        if (programa.link() && lienzo.isValid()) {
            // Ruido y no un color liso: algunas tarjetas comprimen lo liso y
            // leerlo les sale gratis.
            QVector<quint32> ruido(LADO * LADO);
            quint32 x = 2463534242u;
            for (quint32 &p : ruido) {
                x ^= x << 13; x ^= x >> 17; x ^= x << 5;
                p = x;
            }
            GLuint textura = 0;
            gl->glGenTextures(1, &textura);
            gl->glBindTexture(GL_TEXTURE_2D, textura);
            gl->glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, LADO, LADO, 0, GL_RGBA, GL_UNSIGNED_BYTE,
                             ruido.constData());
            gl->glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR);
            gl->glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

            static const GLfloat cuadro[] = { -1, -1, 1, -1, -1, 1, 1, 1 };
            lienzo.bind();
            gl->glViewport(0, 0, LADO, LADO);
            gl->glDisable(GL_BLEND);
            programa.bind();
            programa.setUniformValue("fondo", 0);
            programa.enableAttributeArray(0);
            programa.setAttributeArray(0, cuadro, 2);

            // Cada vuelta, lo que hace un fotograma: rehacer los niveles de lo
            // de detrás y pintar el vidrio. Leer un píxel al final obliga a
            // que esté terminado; `glFinish` a secas hay controladores que se
            // lo saltan.
            const auto vuelta = [&] {
                QElapsedTimer reloj;
                reloj.start();
                gl->glGenerateMipmap(GL_TEXTURE_2D);
                gl->glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
                quint32 pixel = 0;
                gl->glReadPixels(0, 0, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, &pixel);
                return reloj.nsecsElapsed() / 1e6;
            };

            // Las primeras no cuentan: compilan el sombreador y despiertan a
            // la tarjeta, que en reposo va a medio gas.
            QElapsedTimer total;
            total.start();
            double ultima = 0;
            for (int i = 0; i < 200 && total.elapsed() < 70; ++i) {
                ultima = vuelta();
                if (i > 0 && ultima > DEMASIADO_MS) break;
            }
            double media = ultima;
            if (ultima <= DEMASIADO_MS) {
                QVector<double> tiempos;
                for (int i = 0; i < 9; ++i) tiempos << vuelta();
                std::sort(tiempos.begin(), tiempos.end());
                media = tiempos.at(tiempos.size() / 2);
            }
            const double pixeles = double(pantalla.width()) * pantalla.height() * PARTE_DE_VIDRIO;
            m.ms = media * pixeles / (double(LADO) * LADO);

            programa.disableAttributeArray(0);
            programa.release();
            lienzo.release();
            gl->glDeleteTextures(1, &textura);
        }
    }
    ctx.doneCurrent();
    return m;
}

} // namespace grafica
