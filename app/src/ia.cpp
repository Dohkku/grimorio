#include "ia.h"

#include "ajustes.h"
#include "claves.h"

#include <QBuffer>
#include <QImage>
#include <QPainter>
#include <QJsonArray>
#include <QJsonDocument>
#include <QLocale>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QTimer>

namespace {

const QString OLLAMA = QStringLiteral("ollama");
const QString CLAUDE = QStringLiteral("claude");
// Al compilar se puede apuntar a otro sitio, para probar sin gastar.
#ifndef GRIMORIO_ANTHROPIC
#define GRIMORIO_ANTHROPIC "https://api.anthropic.com"
#endif
const char *MODELO_CLAUDE = "claude-opus-5-6";
/// Con la imagen a este lado basta para describirla, y cuesta bastante menos
/// que mandarla entera.
constexpr int LADO = 768;
constexpr int ESPERA_MS = 180000;

QByteArray enBase64(const QString &previa)
{
    QImage img(previa);
    if (img.isNull()) return {};
    if (qMax(img.width(), img.height()) > LADO)
        img = img.scaled(LADO, LADO, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    QByteArray b;
    QBuffer f(&b);
    f.open(QIODevice::WriteOnly);
    // Lo transparente, sobre blanco: si no, ve el fondo que ya no está.
    if (img.hasAlphaChannel()) {
        QImage lisa(img.size(), QImage::Format_RGB32);
        lisa.fill(Qt::white);
        QPainter(&lisa).drawImage(0, 0, img);
        img = lisa;
    }
    img.convertToFormat(QImage::Format_RGB32).save(&f, "JPEG", 85);
    return b.toBase64();
}

QJsonObject objeto(const QJsonObject &props)
{
    return { { QStringLiteral("type"), QStringLiteral("object") }, { QStringLiteral("properties"), props },
             { QStringLiteral("required"), QJsonArray::fromStringList(props.keys()) },
             { QStringLiteral("additionalProperties"), false } };
}
QJsonObject cadena() { return { { QStringLiteral("type"), QStringLiteral("string") } }; }
QJsonObject lista(const QJsonObject &de)
{
    return { { QStringLiteral("type"), QStringLiteral("array") }, { QStringLiteral("items"), de } };
}

/// En qué idioma tiene que contestar: el de la ventana.
QString idioma()
{
    return Ajustes::idiomaEfectivo(QSettings().value(QStringLiteral("interfaz/idioma")).toString()) == QLatin1String("es")
               ? QStringLiteral("Spanish") : QStringLiteral("English");
}

} // namespace

Ia::Ia(bool conRed, QObject *padre) : QObject(padre), m_conRed(conRed), m_red(new QNetworkAccessManager(this))
{
    m_motor = m_disco.value(QStringLiteral("ia/motor")).toString();
    if (m_motor != OLLAMA && m_motor != CLAUDE) m_motor.clear();
    // Los de la última vez: así se puede usar sin preguntar antes.
    m_modelos = m_disco.value(QStringLiteral("ia/modelos-ollama")).toStringList();
}

void Ia::setMotor(const QString &v)
{
    if (v == m_motor) return;
    cancelar();
    m_motor = v;
    m_caido.clear();
    m_disco.setValue(QStringLiteral("ia/motor"), v);
    emit cambio();
    if (v == OLLAMA) mirar();
}

QString Ia::modelo() const
{
    const QString puesto = m_disco.value(QStringLiteral("ia/modelo-") + m_motor).toString();
    if (!puesto.isEmpty()) return puesto;
    if (m_motor == CLAUDE) return QString::fromLatin1(MODELO_CLAUDE);
    // El primero que sepa mirar imágenes, por cómo se llaman.
    static const QRegularExpression VE(QStringLiteral("vl|vision|llava|gemma|minicpm-v|moondream"));
    for (const QString &m : m_modelos)
        if (m.contains(VE) && m.contains(QLatin1String("instruct"))) return m;
    for (const QString &m : m_modelos)
        if (m.contains(VE)) return m;
    return m_modelos.value(0);
}

void Ia::setModelo(const QString &v)
{
    m_disco.setValue(QStringLiteral("ia/modelo-") + m_motor, v.trimmed());
    emit cambio();
}

QString Ia::servidor() const
{
    return m_disco.value(QStringLiteral("ia/servidor"), QStringLiteral("http://localhost:11434")).toString();
}

void Ia::setServidor(const QString &v)
{
    QString s = v.trimmed();
    while (s.endsWith(QLatin1Char('/'))) s.chop(1);
    if (s.isEmpty()) m_disco.remove(QStringLiteral("ia/servidor"));
    else m_disco.setValue(QStringLiteral("ia/servidor"), s);
    emit cambio();
    mirar();
}

bool Ia::hayClave() const { return !claves::leer(CLAUDE).isEmpty(); }

void Ia::ponerClave(const QString &v)
{
    claves::guardar(CLAUDE, v.trimmed());
    m_caido.clear();
    emit cambio();
}

QString Ia::pega() const
{
    if (m_motor.isEmpty()) return tr("la IA está apagada");
    if (!m_conRed && m_motor == CLAUDE) return tr("sin red");
    if (m_motor == CLAUDE && !hayClave()) return tr("falta la clave de Claude");
    if (!m_caido.isEmpty()) return m_caido;
    if (modelo().isEmpty()) return tr("falta elegir el modelo de Ollama");
    return {};
}

void Ia::mirar()
{
    if (m_motor.isEmpty()) return;
    const bool claude = m_motor == CLAUDE;
    QNetworkRequest r(QUrl(claude ? QStringLiteral(GRIMORIO_ANTHROPIC "/v1/models?limit=1")
                                  : servidor() + QStringLiteral("/api/tags")));
    if (claude) {
        r.setRawHeader("x-api-key", claves::leer(CLAUDE).toUtf8());
        r.setRawHeader("anthropic-version", "2026-10-21");
    }
    r.setTransferTimeout(10000);
    QNetworkReply *n = m_red->get(r);
    connect(n, &QNetworkReply::finished, this, [this, n, claude, motor = m_motor] {
        n->deleteLater();
        if (motor != m_motor) return;
        const QByteArray b = n->readAll();
        m_caido.clear();
        if (n->error() != QNetworkReply::NoError) {
            m_caido = error(n, b);
        } else if (!claude) {
            m_modelos.clear();
            for (const QJsonValue &v : QJsonDocument::fromJson(b).object()[QStringLiteral("models")].toArray())
                m_modelos << v[QStringLiteral("name")].toString();
            m_disco.setValue(QStringLiteral("ia/modelos-ollama"), m_modelos);
            if (m_modelos.isEmpty()) m_caido = tr("Ollama no tiene ningún modelo; prueba «ollama pull qwen3-vl:8b-instruct»");
        }
        emit cambio();
        emit mirado(m_caido.isEmpty(), m_caido.isEmpty() ? tr("contesta bien") : m_caido);
    });
}

QString Ia::error(QNetworkReply *r, const QByteArray &cuerpo) const
{
    const int codigo = r->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
    if (m_motor == OLLAMA && codigo == 0) return tr("Ollama no contesta en %1; ¿está abierto?").arg(servidor());
    if (codigo == 401) return tr("Claude no reconoce la clave");
    if (codigo == 429) return tr("demasiadas peticiones seguidas; prueba en un rato");
    if (codigo == 529) return tr("Claude está saturado; prueba en un rato");
    const QJsonValue e = QJsonDocument::fromJson(cuerpo).object()[QStringLiteral("error")];
    const QString dicho = e.isString() ? e.toString() : e[QStringLiteral("message")].toString();
    return dicho.isEmpty() ? r->errorString() : dicho.left(200);
}

// ----------------------------------------------------------------- la cola

void Ia::encargar(Encargo e)
{
    m_cola.enqueue(std::move(e));
    emit cambio();
    siguiente();
}

void Ia::cancelar()
{
    ++m_turno;
    m_cola.clear();
    m_enMarcha = 0;
    emit cambio();
}

void Ia::siguiente()
{
    // En el ordenador de uno, de una en una: dos a la vez van a la mitad.
    const int aLaVez = m_motor == CLAUDE ? 3 : 1;
    while (m_enMarcha < aLaVez && !m_cola.isEmpty()) {
        ++m_enMarcha;
        mandar(m_cola.dequeue());
    }
}

void Ia::mandar(const Encargo &e)
{
    const bool claude = m_motor == CLAUDE;
    QJsonArray partes, sueltas;
    for (const QString &p : e.previas) {
        const QString b = QString::fromLatin1(enBase64(p));
        if (b.isEmpty()) continue;
        sueltas << b;
        partes << QJsonObject { { QStringLiteral("type"), QStringLiteral("image") },
                                { QStringLiteral("source"), QJsonObject { { QStringLiteral("type"), QStringLiteral("base64") },
                                                                          { QStringLiteral("media_type"), QStringLiteral("image/jpeg") },
                                                                          { QStringLiteral("data"), b } } } };
    }
    QNetworkRequest r;
    QJsonObject cuerpo { { QStringLiteral("model"), modelo() } };
    if (claude) {
        partes << QJsonObject { { QStringLiteral("type"), QStringLiteral("text") }, { QStringLiteral("text"), e.texto } };
        r.setUrl(QUrl(QStringLiteral(GRIMORIO_ANTHROPIC "/v1/messages")));
        r.setRawHeader("x-api-key", claves::leer(CLAUDE).toUtf8());
        r.setRawHeader("anthropic-version", "2026-10-21");
        // Si el modelo se niega por precaución, que lo intente otro en la misma
        // llamada: con fotos normales, casi siempre es un falso aviso.
        r.setRawHeader("anthropic-beta", "server-side-fallback-2026-07-01");
        cuerpo[QStringLiteral("fallbacks")] = QStringLiteral("default");
        cuerpo[QStringLiteral("max_tokens")] = 16000;
        cuerpo[QStringLiteral("output_config")] = QJsonObject {
            { QStringLiteral("effort"), QStringLiteral("low") },
            { QStringLiteral("format"), QJsonObject { { QStringLiteral("type"), QStringLiteral("json_schema") },
                                                      { QStringLiteral("schema"), e.esquema } } } };
        cuerpo[QStringLiteral("messages")] = QJsonArray { QJsonObject {
            { QStringLiteral("role"), QStringLiteral("user") }, { QStringLiteral("content"), partes } } };
    } else {
        r.setUrl(QUrl(servidor() + QStringLiteral("/api/chat")));
        cuerpo[QStringLiteral("stream")] = false;
        // Sin pensar en voz alta, a quien haga caso; y con sitio para varias
        // imágenes, que con el de fábrica se queda a medias.
        cuerpo[QStringLiteral("think")] = false;
        cuerpo[QStringLiteral("options")] = QJsonObject { { QStringLiteral("num_ctx"), 8192 } };
        cuerpo[QStringLiteral("format")] = e.esquema;
        cuerpo[QStringLiteral("messages")] = QJsonArray { QJsonObject {
            { QStringLiteral("role"), QStringLiteral("user") }, { QStringLiteral("content"), e.texto },
            { QStringLiteral("images"), sueltas } } };
    }
    r.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    r.setTransferTimeout(ESPERA_MS);
    QNetworkReply *n = m_red->post(r, QJsonDocument(cuerpo).toJson(QJsonDocument::Compact));
    connect(n, &QNetworkReply::finished, this, [this, n, claude, listo = e.listo, turno = m_turno] {
        n->deleteLater();
        if (turno != m_turno) return;
        const QByteArray b = n->readAll();
        const QJsonObject o = QJsonDocument::fromJson(b).object();
        QString mal, texto;
        if (n->error() != QNetworkReply::NoError) {
            mal = error(n, b);
        } else if (claude) {
            const QString fin = o[QStringLiteral("stop_reason")].toString();
            if (fin == QLatin1String("refusal")) mal = tr("Claude ha preferido no contestar sobre esta imagen");
            else if (fin != QLatin1String("end_turn")) mal = tr("la respuesta llegó a medias");
            for (const QJsonValue &v : o[QStringLiteral("content")].toArray())
                if (v[QStringLiteral("type")].toString() == QLatin1String("text")) texto += v[QStringLiteral("text")].toString();
        } else {
            const QJsonValue m = o[QStringLiteral("message")];
            texto = m[QStringLiteral("content")].toString();
            // Los que piensan siempre se gastan el sitio pensando y no llegan
            // a contestar.
            if (texto.trimmed().isEmpty() && !m[QStringLiteral("thinking")].toString().isEmpty())
                mal = tr("%1 piensa y no llega a contestar; prueba la variante «instruct», como qwen3-vl:8b-instruct").arg(modelo());
        }
        const QJsonObject dicho = QJsonDocument::fromJson(texto.toUtf8()).object();
        if (mal.isEmpty() && dicho.isEmpty()) mal = tr("la respuesta no se entiende");
        --m_enMarcha;
        listo(mal.isEmpty() ? dicho : QJsonObject(), mal);
        emit cambio();
        siguiente();
    });
}

// ------------------------------------------------------------- los encargos

void Ia::proponer(const QVariantList &elementos, const QStringList &pide, const QStringList &etiquetas,
                  const QVariantList &carpetas, const QString &extra)
{
    QStringList reglas;
    QJsonObject props;
    if (pide.contains(QStringLiteral("nombre"))) {
        props[QStringLiteral("name")] = cadena();
        reglas << QStringLiteral("name: 2 to 6 words saying what is seen, no file extension, no quotes.");
    }
    if (pide.contains(QStringLiteral("nota"))) {
        props[QStringLiteral("note")] = cadena();
        reglas << QStringLiteral("note: one or two plain sentences with what is seen, its style, colors and composition, "
                                 "using naturally the words someone would type to find it. No keyword lists.");
    }
    if (pide.contains(QStringLiteral("etiquetas"))) {
        props[QStringLiteral("tags")] = lista(cadena());
        reglas << (etiquetas.isEmpty()
                       ? QStringLiteral("tags: 3 to 6 short lowercase tags, plain words with their accents and spaces.")
                       : QStringLiteral("tags: 2 to 6 tags. Prefer these existing ones, spelled exactly the same, and add a "
                                        "new one only if none fits: ") + etiquetas.join(QStringLiteral(", ")));
    }
    QHash<QString, QString> porRuta;
    if (pide.contains(QStringLiteral("carpeta")) && !carpetas.isEmpty()) {
        QStringList rutas;
        for (const QVariant &c : carpetas) {
            const QVariantMap m = c.toMap();
            rutas << m.value(QStringLiteral("ruta")).toString();
            porRuta.insert(rutas.last(), m.value(QStringLiteral("id")).toString());
        }
        props[QStringLiteral("folder")] = cadena();
        reglas << QStringLiteral("folder: the one that fits best, copied exactly, or an empty string if none clearly "
                                 "does: ") + rutas.join(QStringLiteral(" | "));
    }
    if (props.isEmpty()) return;
    const QString texto = QStringLiteral("You are cataloguing one image for a designer's reference library. Write in %1.\n- %2%3")
                              .arg(idioma(), reglas.join(QStringLiteral("\n- ")),
                                   extra.trimmed().isEmpty() ? QString() : QStringLiteral("\nThe owner asks: ") + extra.trimmed());
    for (const QVariant &v : elementos) {
        const QVariantMap el = v.toMap();
        const QString id = el.value(QStringLiteral("id")).toString();
        encargar({ { el.value(QStringLiteral("previa")).toString() }, texto, objeto(props),
                   [this, id, porRuta](const QJsonObject &o, const QString &mal) {
                       QVariantMap p { { QStringLiteral("id"), id } };
                       if (!mal.isEmpty()) p[QStringLiteral("error")] = mal;
                       const QString nombre = o[QStringLiteral("name")].toString().simplified().left(120);
                       if (!nombre.isEmpty()) p[QStringLiteral("nombre")] = nombre;
                       const QString nota = o[QStringLiteral("note")].toString().trimmed().left(1000);
                       if (!nota.isEmpty()) p[QStringLiteral("nota")] = nota;
                       QStringList tags;
                       for (const QJsonValue &t : o[QStringLiteral("tags")].toArray()) {
                           QString s = t.toString().simplified();
                           while (s.startsWith(QLatin1Char('#'))) s.remove(0, 1);
                           // «fuegos_artificiales»: así etiquetan las redes, no la gente.
                           s = s.replace(QLatin1Char('_'), QLatin1Char(' ')).simplified();
                           if (!s.isEmpty() && s.size() <= 40 && !tags.contains(s) && tags.size() < 8) tags << s;
                       }
                       if (!tags.isEmpty()) p[QStringLiteral("etiquetas")] = tags;
                       // Solo una de las que hay: una inventada no se crea.
                       const QString carpeta = porRuta.value(o[QStringLiteral("folder")].toString().trimmed());
                       if (!carpeta.isEmpty()) p[QStringLiteral("carpeta")] = carpeta;
                       emit propuesta(p);
                   } });
    }
}

void Ia::idear(const QStringList &previas)
{
    if (!pega().isEmpty()) {
        emit ideas({}, pega());
        return;
    }
    const QJsonObject una = objeto({ { QStringLiteral("title"), cadena() }, { QStringLiteral("why"), cadena() },
                                     { QStringLiteral("colors"), lista(cadena()) },
                                     { QStringLiteral("searches"), lista(cadena()) },
                                     { QStringLiteral("sounds"), lista(cadena()) } });
    const QString texto = QStringLiteral(
        "These images are the references a designer has on the table. Propose three visual directions that would push "
        "them somewhere interesting: one close to what is there, one that contrasts, one unexpected.\n"
        "- title: 2 to 4 words, in %1.\n"
        "- why: one or two sentences in %1 that point at something concrete in these images and say what to borrow "
        "(an era, a technique, an author, a material).\n"
        "- colors: four hex colors like #1f6b72, from dark to light.\n"
        "- searches: three short English queries for museum and stock archives that would find such images.\n"
        "- sounds: two short English queries for a sound library, for the ambience of that direction.").arg(idioma());
    encargar({ previas.mid(0, 6), texto, objeto({ { QStringLiteral("directions"), lista(una) } }),
               [this](const QJsonObject &o, const QString &mal) {
                   static const QRegularExpression HEX(QStringLiteral("^#[0-9a-fA-F]{6}$"));
                   QVariantList l;
                   for (const QJsonValue &v : o[QStringLiteral("directions")].toArray()) {
                       QStringList colores, busquedas;
                       for (const QJsonValue &c : v[QStringLiteral("colors")].toArray())
                           if (HEX.match(c.toString()).hasMatch() && colores.size() < 6) colores << c.toString();
                       for (const QJsonValue &b : v[QStringLiteral("searches")].toArray())
                           if (!b.toString().simplified().isEmpty() && busquedas.size() < 4)
                               busquedas << b.toString().simplified().left(80);
                       QStringList sonidos;
                       for (const QJsonValue &b : v[QStringLiteral("sounds")].toArray())
                           if (!b.toString().simplified().isEmpty() && sonidos.size() < 2)
                               sonidos << b.toString().simplified().left(80);
                       const QString titulo = v[QStringLiteral("title")].toString().simplified();
                       if (titulo.isEmpty() || l.size() >= 4) continue;
                       l << QVariantMap { { QStringLiteral("titulo"), titulo },
                                          { QStringLiteral("porque"), v[QStringLiteral("why")].toString().simplified() },
                                          { QStringLiteral("colores"), colores }, { QStringLiteral("busquedas"), busquedas },
                                          { QStringLiteral("sonidos"), sonidos } };
                   }
                   emit ideas(l, !mal.isEmpty() ? mal : l.isEmpty() ? tr("la respuesta no se entiende") : QString());
               } });
}
