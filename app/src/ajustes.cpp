#include "ajustes.h"

#include <QKeySequence>
#include <QLocale>

Ajustes::Ajustes(QObject *padre) : QObject(padre)
{
    m_anchoLateral = m_disco.value(QStringLiteral("paneles/lateral"), 0.0).toReal();
    m_anchoInspector = m_disco.value(QStringLiteral("paneles/inspector"), 0.0).toReal();
    m_videoAlPasar = m_disco.value(QStringLiteral("video/alPasar"), true).toBool();
    m_sonidoAlPasar = m_disco.value(QStringLiteral("video/sonidoAlPasar"), false).toBool();
    m_atajos = m_disco.value(QStringLiteral("atajos/cambiados")).toString();
    m_sonidoPanel = m_disco.value(QStringLiteral("video/sonidoPanel"), false).toBool();
    m_arrancarPanel = m_disco.value(QStringLiteral("video/arrancarPanel"), true).toBool();
    m_volumen = qBound(0.0, m_disco.value(QStringLiteral("video/volumen"), 1.0).toReal(), 1.0);
    m_guardarVolumen.setSingleShot(true);
    m_guardarVolumen.setInterval(400);
    connect(&m_guardarVolumen, &QTimer::timeout, this, [this] { guardar("video/volumen", m_volumen); });
    m_modoSeguro = m_disco.value(QStringLiteral("seguro/puesto"), true).toBool();
    m_verNombres = m_disco.value(QStringLiteral("malla/nombres"), false).toBool();
    m_vacio = m_disco.value(QStringLiteral("visor/vacio"), QStringLiteral("tablero")).toString();
    m_separacion = m_disco.value(QStringLiteral("malla/separacion"), QStringLiteral("nada")).toString();
    m_verInspector = m_disco.value(QStringLiteral("paneles/verInspector"), true).toBool();
    m_verLateral = m_disco.value(QStringLiteral("paneles/verLateral"), true).toBool();
    m_tutorialVisto = m_disco.value(QStringLiteral("tutorial/visto"), false).toBool();
    m_avisoPapelera = m_disco.value(QStringLiteral("avisos/papelera"), true).toBool();
    m_vista = m_disco.value(QStringLiteral("malla/vista"), -1).toInt();
    m_escala = qBound(0.7, m_disco.value(QStringLiteral("interfaz/escala"), 1.0).toReal(), 1.6);
    m_ritmo = qBound(0.0, m_disco.value(QStringLiteral("interfaz/ritmo"), 0.5).toReal(), 3.0);
    m_recetas = m_disco.value(QStringLiteral("recetas/lista")).toString();
    m_tema = m_disco.value(QStringLiteral("interfaz/tema"), QStringLiteral("oscuro")).toString();
    m_ambiente = m_disco.value(QStringLiteral("interfaz/ambiente")).toString();
    m_vidrio = m_disco.value(QStringLiteral("interfaz/vidrio"), true).toBool();
    m_cristalOfrecido = m_disco.value(QStringLiteral("avisos/cristal"), false).toBool();
    m_buscarVersiones = m_disco.value(QStringLiteral("novedades/buscar"), true).toBool();
    m_borrarPila = m_disco.value(QStringLiteral("pilas/borrar"), QString()).toString();
    m_pasoIman = qBound(0.05, m_disco.value(QStringLiteral("editor/pasoIman"), 0.5).toReal(), 60.0);
    m_idioma = m_disco.value(QStringLiteral("interfaz/idioma"), QString()).toString();
    m_idiomaEnUso = idiomaEfectivo(m_idioma);
}

Ajustes::~Ajustes()
{
    // Cerrar justo después de mover el volumen no se lo puede llevar.
    if (m_guardarVolumen.isActive()) m_disco.setValue(QStringLiteral("video/volumen"), m_volumen);
}

QString Ajustes::idiomaEfectivo(const QString &elegido)
{
    if (elegido == QLatin1String("es") || elegido == QLatin1String("en"))
        return elegido;
    // El primero de los que prefiere el sistema que sepamos hablar. Con
    // `LANGUAGE=gl:es` (gallego, y si no, español) sale español; con un
    // sistema en alemán, inglés, que se entiende en más sitios.
    for (const QString &l : QLocale::system().uiLanguages()) {
        if (l.startsWith(QLatin1String("es")))
            return QStringLiteral("es");
        if (l.startsWith(QLatin1String("en")))
            return QStringLiteral("en");
    }
    return QStringLiteral("en");
}

void Ajustes::setIdioma(const QString &v)
{
    if (m_idioma == v) return;
    m_idioma = v;
    guardar("interfaz/idioma", v);
}

void Ajustes::guardar(const char *clave, const QVariant &valor)
{
    m_disco.setValue(QString::fromLatin1(clave), valor);
    // Al vuelo y no al cerrar: un programa que se va abajo no puede llevarse
    // por delante los anchos que alguien acaba de colocar.
    m_disco.sync();
    emit cambio();
}

void Ajustes::setAnchoLateral(qreal v)
{
    if (qFuzzyCompare(m_anchoLateral, v)) return;
    m_anchoLateral = v;
    guardar("paneles/lateral", v);
}

void Ajustes::setAnchoInspector(qreal v)
{
    if (qFuzzyCompare(m_anchoInspector, v)) return;
    m_anchoInspector = v;
    guardar("paneles/inspector", v);
}

void Ajustes::setVideoAlPasar(bool v)
{
    if (m_videoAlPasar == v) return;
    m_videoAlPasar = v;
    guardar("video/alPasar", v);
}

void Ajustes::setSonidoAlPasar(bool v)
{
    if (m_sonidoAlPasar == v) return;
    m_sonidoAlPasar = v;
    guardar("video/sonidoAlPasar", v);
}

void Ajustes::setAtajos(const QString &v)
{
    if (m_atajos == v) return;
    m_atajos = v;
    guardar("atajos/cambiados", v);
    emit cambioAtajos();
}

QString Ajustes::nombreDeTecla(int tecla, int modificadores) const
{
    switch (tecla) {
    case 0:
    case Qt::Key_unknown:
    case Qt::Key_Control:
    case Qt::Key_Shift:
    case Qt::Key_Alt:
    case Qt::Key_AltGr:
    case Qt::Key_Meta:
    case Qt::Key_Super_L:
    case Qt::Key_Super_R:
    case Qt::Key_CapsLock:
    case Qt::Key_NumLock:
        return {};
    default:
        break;
    }
    // El teclado numérico no se distingue: Ctrl+1 es Ctrl+1 en los dos sitios.
    const auto mods = Qt::KeyboardModifiers(modificadores)
                      & (Qt::ControlModifier | Qt::ShiftModifier | Qt::AltModifier | Qt::MetaModifier);
    return QKeySequence(QKeyCombination(mods, Qt::Key(tecla))).toString(QKeySequence::PortableText);
}

void Ajustes::setSonidoPanel(bool v)
{
    if (m_sonidoPanel == v) return;
    m_sonidoPanel = v;
    guardar("video/sonidoPanel", v);
}

void Ajustes::setArrancarPanel(bool v)
{
    if (m_arrancarPanel == v) return;
    m_arrancarPanel = v;
    guardar("video/arrancarPanel", v);
}

void Ajustes::setVolumen(qreal v)
{
    v = qBound(0.0, v, 1.0);
    if (qFuzzyCompare(1.0 + m_volumen, 1.0 + v)) return;
    m_volumen = v;
    emit cambio();
    m_guardarVolumen.start();
}

void Ajustes::setModoSeguro(bool v)
{
    if (m_modoSeguro == v) return;
    m_modoSeguro = v;
    guardar("seguro/puesto", v);
}

void Ajustes::setVerNombres(bool v)
{
    if (m_verNombres == v) return;
    m_verNombres = v;
    guardar("malla/nombres", v);
}

void Ajustes::setVacio(const QString &v)
{
    if (m_vacio == v) return;
    m_vacio = v;
    guardar("visor/vacio", v);
}

void Ajustes::setSeparacion(const QString &v)
{
    if (m_separacion == v) return;
    m_separacion = v;
    guardar("malla/separacion", v);
}

void Ajustes::setVerInspector(bool v)
{
    if (m_verInspector == v) return;
    m_verInspector = v;
    guardar("paneles/verInspector", v);
}

void Ajustes::setAvisoPapelera(bool v)
{
    if (m_avisoPapelera == v) return;
    m_avisoPapelera = v;
    guardar("avisos/papelera", v);
}

void Ajustes::setTutorialVisto(bool v)
{
    if (m_tutorialVisto == v) return;
    m_tutorialVisto = v;
    guardar("tutorial/visto", v);
}

void Ajustes::setVerLateral(bool v)
{
    if (m_verLateral == v) return;
    m_verLateral = v;
    guardar("paneles/verLateral", v);
}

void Ajustes::setVista(int v)
{
    if (m_vista == v) return;
    m_vista = v;
    guardar("malla/vista", v);
}

void Ajustes::setEscala(qreal v)
{
    // Más allá de estos topes la ventana deja de caber o la letra de leerse.
    v = qBound(0.7, v, 1.6);
    if (qFuzzyCompare(m_escala, v)) return;
    m_escala = v;
    guardar("interfaz/escala", v);
}

void Ajustes::setRecetas(const QString &v)
{
    if (m_recetas == v) return;
    m_recetas = v;
    guardar("recetas/lista", v);
}

void Ajustes::setRitmo(qreal v)
{
    v = qBound(0.0, v, 3.0);
    // Con el 1 sumado: qFuzzyCompare no sabe comparar con cero.
    if (qFuzzyCompare(1.0 + m_ritmo, 1.0 + v)) return;
    m_ritmo = v;
    guardar("interfaz/ritmo", v);
}

void Ajustes::setTema(const QString &v)
{
    if (m_tema == v) return;
    m_tema = v;
    guardar("interfaz/tema", v);
}

void Ajustes::setAmbiente(const QString &v)
{
    if (m_ambiente == v) return;
    m_ambiente = v;
    guardar("interfaz/ambiente", v);
}

bool Ajustes::vidrioDecidido() const
{
    return m_disco.contains(QStringLiteral("interfaz/vidrio"));
}

void Ajustes::setVidrio(bool v)
{
    // Aunque no cambie: guardarlo es lo que dice que ya está decidido.
    if (m_vidrio == v && vidrioDecidido()) return;
    m_vidrio = v;
    guardar("interfaz/vidrio", v);
}

void Ajustes::setCristalOfrecido(bool v)
{
    if (m_cristalOfrecido == v) return;
    m_cristalOfrecido = v;
    guardar("avisos/cristal", v);
}

void Ajustes::setBuscarVersiones(bool v)
{
    if (m_buscarVersiones == v) return;
    m_buscarVersiones = v;
    guardar("novedades/buscar", v);
}

int Ajustes::orientacion3d(const QString &id) const
{
    return m_disco.value(QStringLiteral("modelos3d/") + id, 0).toInt();
}

void Ajustes::ponerOrientacion3d(const QString &id, int v)
{
    const QString clave = QStringLiteral("modelos3d/") + id;
    // Sin corrección no se guarda nada: el archivo no se llena de ceros.
    if (v == 0) m_disco.remove(clave);
    else m_disco.setValue(clave, v);
    m_disco.sync();
}

void Ajustes::setPasoIman(qreal v)
{
    v = qBound(0.05, v, 60.0);
    if (qFuzzyCompare(m_pasoIman, v)) return;
    m_pasoIman = v;
    guardar("editor/pasoIman", v);
}

void Ajustes::setBorrarPila(const QString &v)
{
    // Lo que no sea una de las dos respuestas es «preguntar»: un valor raro
    // escrito a mano en el archivo no puede decidir un borrado.
    const QString limpio = (v == QLatin1String("sola") || v == QLatin1String("todas"))
                           ? v : QString();
    if (m_borrarPila == limpio) return;
    m_borrarPila = limpio;
    guardar("pilas/borrar", limpio);
}
