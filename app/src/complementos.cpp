#include "complementos.h"

#include "ia.h"
#include "nucleo.h"
#include "parecidas.h"
#include "recorte.h"

#include <QLocale>

namespace {

const QString LIENZO = QStringLiteral("lienzo");
const QString FONDO = QStringLiteral("fondo");
const QString GENERADA = QStringLiteral("generada");
const QString PARECIDAS = QStringLiteral("parecidas");
const QString FUERA = QStringLiteral("fuera");
const QString IDEAS = QStringLiteral("ideas");
const QString NOMBRAR = QStringLiteral("nombrar");

/// Encendidos, el que venía de siempre y buscar fuera, que no hace nada hasta
/// que alguien busca. Los demás los enciende quien los quiere.
bool deFabrica(const QString &id) { return id == FONDO || id == FUERA; }

} // namespace

Complementos::Complementos(Nucleo *nucleo, Recorte *recorte, Parecidas *parecidas, Ia *ia, QObject *padre)
    : QObject(padre), m_nucleo(nucleo), m_recorte(recorte), m_parecidas(parecidas), m_ia(ia)
{
    connect(parecidas, &Parecidas::cambio, this, &Complementos::cambio);
    connect(ia, &Ia::cambio, this, &Complementos::cambio);
    parecidas->encender(puesto(PARECIDAS));
    connect(recorte, &Recorte::cambio, this, &Complementos::cambio);
    connect(nucleo, &Nucleo::entraron, this, [this](const QStringList &ids) {
        if (puesto(GENERADA)) m_nucleo->leerGeneracion(ids);
    });
}

bool Complementos::puesto(const QString &id) const
{
    return m_disco.value(QStringLiteral("complementos/") + id, deFabrica(id)).toBool();
}

QVariantMap Complementos::activos() const
{
    // Sin el modelo «quitar fondo» se sigue ofreciendo: al usarlo pregunta si
    // bajarlo.
    return { { FONDO, puesto(FONDO) && m_recorte->hayPrograma() },
             { GENERADA, puesto(GENERADA) },
             { PARECIDAS, puesto(PARECIDAS) && m_parecidas->hayPrograma() && m_parecidas->hayModelo() },
             { FUERA, puesto(FUERA) },
             { LIENZO, puesto(LIENZO) },
             { NOMBRAR, puesto(NOMBRAR) },
             { IDEAS, puesto(IDEAS) } };
}

QVariantList Complementos::lista() const
{
    const auto entrada = [this](const QString &id, const QString &nombre, const QString &frase,
                                const QString &detalle, int falta = 0, bool bajando = false, qreal progreso = 0,
                                const QString &estado = QString()) {
        // Qué IA usa: una que pone quien lo usa, un modelo que trabaja aquí, o
        // ninguna.
        const QString con = id == NOMBRAR || id == IDEAS ? QStringLiteral("tuya")
                            : id == FONDO || id == PARECIDAS ? QStringLiteral("local") : QString();
        return QVariantMap { { QStringLiteral("id"), id },
                             { QStringLiteral("nombre"), nombre },
                             { QStringLiteral("frase"), frase },
                             { QStringLiteral("detalle"), detalle },
                             { QStringLiteral("escena"), QStringLiteral("qrc:/complementos/%1.png").arg(id) },
                             { QStringLiteral("puesto"), puesto(id) },
                             { QStringLiteral("falta"), falta },
                             { QStringLiteral("bajando"), bajando },
                             { QStringLiteral("progreso"), progreso }, { QStringLiteral("estado"), estado },
                             { QStringLiteral("ia"), con } };
    };
    QVariantList l;
    l << entrada(LIENZO, tr("lienzos"), tr("Una mesa sin bordes para colocar imágenes y notas."),
                 tr("Apunta a tus imágenes sin copiarlas y se guarda en la biblioteca como un archivo más. Apagado, los que ya tengas se siguen abriendo."));
    // Sin el programa no hay nada que ofrecer (pasa al compilar a medias).
    if (m_recorte->hayPrograma())
        l << entrada(FONDO, tr("quitar el fondo"), tr("Deja solo la figura. El original no se toca."),
                     tr("Mira la imagen que elijas y guarda una versión nueva en su pila. Trabaja en tu ordenador."),
                     m_recorte->hayModelo() ? 0 : m_recorte->megasModelo(), m_recorte->bajando(), m_recorte->progreso());
    if (m_parecidas->hayPrograma())
        l << entrada(PARECIDAS, tr("parecidas"), tr("Elige una imagen y salen las tuyas que se le parecen."),
                     tr("Compara forma, composición y textura. Al buscar mira las más cercanas a la que eliges y las recuerda; la biblioteca entera, solo si se lo pides. Trabaja en tu ordenador; solo usa internet para bajar el modelo."),
                     m_parecidas->hayModelo() ? 0 : m_parecidas->megasModelo(), m_parecidas->bajando(), m_parecidas->progreso(),
                     m_parecidas->enTotal() > 0 ? tr("miradas %1 de %2").arg(QLocale().toString(m_parecidas->miradas()), QLocale().toString(m_parecidas->enTotal()))
                                                : QString());
    l << entrada(NOMBRAR, tr("nombrar y etiquetar"), tr("Pone nombre, nota, etiquetas y carpeta a muchas a la vez."),
                 tr("Mira las imágenes que elijas con la IA que pongas abajo y te enseña lo que propone antes de guardar nada. Se usa con recetas, desde el clic derecho."));
    l << entrada(IDEAS, tr("inspirarme"), tr("Propone hacia dónde llevar tus referencias."),
                 tr("La IA mira hasta seis imágenes y da tres direcciones, cada una con su paleta y qué buscar. En un lienzo, lo que encuentra se posa medio transparente hasta que digas si te lo quedas."));
    l << entrada(FUERA, tr("buscar fuera"), tr("Museos, Commons, Poly Haven y Freesound sin salir de aquí."),
                 tr("Manda las palabras que escribas a las fuentes que actives; tus imágenes, no. Lo que guardes entra con su autor, su licencia y su página."));
    l << entrada(GENERADA, tr("cómo se generó"), tr("Saca el prompt de las imágenes hechas con IA."),
                 tr("Lee lo que ComfyUI, Stable Diffusion, InvokeAI o NovelAI dejan dentro del archivo y lo apunta en la nota, para poder buscarlo. Si ya hay nota, no la toca. No usa internet."));
    return l;
}

void Complementos::encender(const QString &id, bool v)
{
    if (puesto(id) == v) return;
    m_disco.setValue(QStringLiteral("complementos/") + id, v);
    m_disco.sync();
    if (id == PARECIDAS) m_parecidas->encender(v);
    emit cambio();
}

void Complementos::instalar(const QString &id)
{
    encender(id, true);
    if (id == FONDO) m_recorte->bajarModelo();
    if (id == PARECIDAS) m_parecidas->bajarModelo();
}
