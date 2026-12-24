#include "fuera.h"

#include "claves.h"
#include "nucleo.h"

#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QImageReader>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QRegularExpression>
#include <QTimer>
#include <QUrlQuery>
#include <algorithm>

namespace {

constexpr int CUANTOS = 12;
constexpr qint64 TOPE_ARCHIVO = 200ll << 20;

/// De un HTML corto (los créditos de Commons), el texto.
QString sinHtml(QString s)
{
    s.remove(QRegularExpression(QStringLiteral("<[^>]*>")));
    return s.replace(QStringLiteral("&amp;"), QStringLiteral("&")).replace(QStringLiteral("&quot;"), QStringLiteral("\""))
        .simplified().left(120);
}

/// Freesound da la licencia como enlace: «CC BY 4.0» en vez de una dirección.
QString licenciaDe(const QString &url)
{
    if (url.contains(QLatin1String("publicdomain/zero"))) return QStringLiteral("CC0");
    static const QRegularExpression CC(QStringLiteral("licenses/([a-z-]+\\+?)/([0-9.]+)"));
    const auto m = CC.match(url);
    return m.hasMatch() ? QStringLiteral("CC %1 %2").arg(m.captured(1).toUpper(), m.captured(2)) : url;
}

QUrl con(const QString &base, std::initializer_list<std::pair<QString, QString>> campos)
{
    QUrl u(base);
    QUrlQuery q;
    // «+» no se escapa solo, y al otro lado sería un espacio.
    for (const auto &[k, v] : campos)
        q.addQueryItem(k, QString::fromLatin1(QUrl::toPercentEncoding(v)));
    u.setQuery(q);
    return u;
}

QJsonObject json(const QByteArray &b) { return QJsonDocument::fromJson(b).object(); }

} // namespace

Fuera::Fuera(Nucleo *nucleo, bool conRed, QObject *padre)
    : QObject(padre), m_nucleo(nucleo), m_conRed(conRed), m_red(new QNetworkAccessManager(this))
{
    connect(nucleo, &Nucleo::importado, this, [this](const QVariantMap &r) {
        const QString etiqueta = r.value(QStringLiteral("etiqueta")).toString();
        if (!m_esperando.contains(etiqueta)) return;
        const auto [pedido, nota] = m_esperando.take(etiqueta);
        const QVariantList nuevos = r.value(QStringLiteral("nuevos")).toList();
        const QVariantList repetidos = r.value(QStringLiteral("repetidos")).toList();
        const QVariantList &hay = nuevos.isEmpty() ? repetidos : nuevos;
        if (hay.isEmpty()) {
            emit aviso(r.value(QStringLiteral("fallos")).toList().value(0).toString(), true);
            return;
        }
        const QString id = hay.first().toMap().value(QStringLiteral("id")).toString();
        // Si ya estaba, su nota es de quien la escribió.
        if (!nuevos.isEmpty()) m_nucleo->nota(id, nota);
        emit traida(pedido, id);
    });
}

QString Fuera::claveFreesound() const { return claves::leer(QStringLiteral("freesound")); }

void Fuera::setClaveFreesound(const QString &v)
{
    claves::guardar(QStringLiteral("freesound"), v.trimmed());
    emit cambio();
}

QVariantList Fuera::fuentes() const
{
    const auto f = [this](const QString &id, const QString &nombre, bool deFabrica, bool sonido = false,
                          const QString &falta = QString()) {
        return QVariantMap { { QStringLiteral("id"), id }, { QStringLiteral("nombre"), nombre },
                             { QStringLiteral("puesta"), m_disco.value(QStringLiteral("fuera/") + id, deFabrica).toBool() },
                             { QStringLiteral("sonido"), sonido }, { QStringLiteral("falta"), falta } };
    };
    return { f(QStringLiteral("museos"), tr("Museos"), true),
             f(QStringLiteral("commons"), QStringLiteral("Commons"), true),
             f(QStringLiteral("polyhaven"), QStringLiteral("Poly Haven"), true),
             f(QStringLiteral("openverse"), QStringLiteral("Openverse"), false),
             f(QStringLiteral("freesound"), QStringLiteral("Freesound"), false, true,
               claveFreesound().isEmpty() ? tr("pide una clave gratuita") : QString()) };
}

void Fuera::ponerFuente(const QString &id, bool v)
{
    m_disco.setValue(QStringLiteral("fuera/") + id, v);
    emit cambio();
}

void Fuera::olvidar()
{
    ++m_turno;
    m_pendientes = 0;
    emit cambio();
}

void Fuera::enPinterest(const QString &texto)
{
    QDesktopServices::openUrl(con(QStringLiteral("https://www.pinterest.com/search/pins/"), { { QStringLiteral("q"), texto } }));
}

// ------------------------------------------------------------------- la red

QNetworkRequest Fuera::pedido(const QUrl &url) const
{
    QNetworkRequest r(url);
    // Con nombre y dónde encontrarnos: Commons y Poly Haven lo piden, y a
    // quien no lo pone lo acaban cortando.
    const QByteArray quien = QByteArrayLiteral("Grimorio/" GRIMORIO_VERSION " (+https://grimorio.frederickandrade.com)");
    r.setRawHeader("User-Agent", quien);
    if (url.host().endsWith(QLatin1String("artic.edu"))) r.setRawHeader("AIC-User-Agent", quien);
    r.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    r.setTransferTimeout(20000);
    return r;
}

void Fuera::pedir(const QUrl &url, const QString &fuente, Listo listo)
{
    ++m_pendientes;
    emit cambio();
    QNetworkReply *r = m_red->get(pedido(url));
    connect(r, &QNetworkReply::finished, this, [this, r, fuente, listo, turno = m_turno] {
        r->deleteLater();
        if (turno != m_turno) return;
        const int codigo = r->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (r->error() == QNetworkReply::NoError) listo(r->readAll());
        else if (!fuente.isEmpty())
            emit fallo(fuente, codigo == 429 ? tr("ha llegado a su límite de búsquedas por hoy")
                               : codigo == 401 || codigo == 403 ? tr("no acepta la clave")
                                                                : tr("no contesta"));
        acabada();
    });
}

void Fuera::acabada()
{
    m_pendientes = qMax(0, m_pendientes - 1);
    emit cambio();
}

void Fuera::proponer(QVariantMap r, const QUrl &miniatura)
{
    pedir(miniatura, {}, [this, r](const QByteArray &b) mutable {
        const QString ruta = m_dir.filePath(QStringLiteral("m%1").arg(++m_numero));
        QFile f(ruta);
        if (!f.open(QIODevice::WriteOnly) || f.write(b) != b.size()) return;
        f.close();
        const QSize t = QImageReader(ruta).size();
        if (!t.isValid() || t.isEmpty()) return;
        r[QStringLiteral("miniatura")] = ruta;
        r[QStringLiteral("proporcion")] = qreal(t.height()) / t.width();
        emit resultado(r);
    });
}

void Fuera::buscar(const QString &texto, bool sonidos)
{
    olvidar();
    const QString t = texto.simplified();
    if (t.isEmpty()) return;
    if (!m_conRed) {
        emit aviso(tr("sin red: no se puede buscar fuera"), true);
        return;
    }
    for (const QVariant &v : fuentes()) {
        const QVariantMap f = v.toMap();
        if (!f.value(QStringLiteral("puesta")).toBool() || !f.value(QStringLiteral("falta")).toString().isEmpty()) continue;
        if (sonidos && !f.value(QStringLiteral("sonido")).toBool()) continue;
        const QString id = f.value(QStringLiteral("id")).toString();
        if (id == QLatin1String("museos")) { chicago(t); cleveland(t); met(t); }
        else if (id == QLatin1String("commons")) commons(t);
        else if (id == QLatin1String("polyhaven")) polyhaven(t);
        else if (id == QLatin1String("openverse")) openverse(t);
        else if (id == QLatin1String("freesound")) freesound(t);
    }
}

// --------------------------------------------------------------- las fuentes
//
// Cada una pide a su manera y acaba en `proponer`. De los museos, solo lo que
// ellos mismos marcan como dominio público o CC0.

namespace {
QVariantMap uno(const QString &fuente, const QString &titulo, const QString &autor, const QString &licencia,
                const QString &pagina, const QString &archivo)
{
    return { { QStringLiteral("fuente"), fuente }, { QStringLiteral("titulo"), titulo },
             { QStringLiteral("autor"), autor }, { QStringLiteral("licencia"), licencia },
             { QStringLiteral("pagina"), pagina }, { QStringLiteral("archivo"), archivo },
             { QStringLiteral("sonido"), false } };
}
} // namespace

void Fuera::chicago(const QString &t)
{
    const QString quien = QStringLiteral("Art Institute of Chicago");
    pedir(con(QStringLiteral("https://api.artic.edu/api/v1/artworks/search"),
              { { QStringLiteral("q"), t }, { QStringLiteral("query[term][is_public_domain]"), QStringLiteral("true") },
                { QStringLiteral("limit"), QString::number(CUANTOS) },
                { QStringLiteral("fields"), QStringLiteral("id,title,image_id,artist_title,date_display") } }),
          quien, [this, quien](const QByteArray &b) {
              const QJsonObject d = json(b);
              const QString iiif = d[QStringLiteral("config")][QStringLiteral("iiif_url")].toString();
              for (const QJsonValue &v : d[QStringLiteral("data")].toArray()) {
                  const QString img = v[QStringLiteral("image_id")].toString();
                  if (img.isEmpty() || !iiif.startsWith(QLatin1String("https://"))) continue;
                  const QString base = iiif + QLatin1Char('/') + img + QStringLiteral("/full/");
                  proponer(uno(quien, v[QStringLiteral("title")].toString(), v[QStringLiteral("artist_title")].toString(),
                               tr("dominio público"),
                               QStringLiteral("https://www.artic.edu/artworks/%1").arg(v[QStringLiteral("id")].toInt()),
                               base + QStringLiteral("1686,/0/default.jpg")),
                           QUrl(base + QStringLiteral("400,/0/default.jpg")));
              }
          });
}

void Fuera::cleveland(const QString &t)
{
    const QString quien = QStringLiteral("Cleveland Museum of Art");
    pedir(con(QStringLiteral("https://openaccess-api.clevelandart.org/api/artworks/"),
              { { QStringLiteral("q"), t }, { QStringLiteral("has_image"), QStringLiteral("1") },
                { QStringLiteral("cc0"), QStringLiteral("1") }, { QStringLiteral("limit"), QString::number(CUANTOS) } }),
          quien, [this, quien](const QByteArray &b) {
              for (const QJsonValue &v : json(b)[QStringLiteral("data")].toArray()) {
                  const QJsonValue im = v[QStringLiteral("images")];
                  const QString web = im[QStringLiteral("web")][QStringLiteral("url")].toString();
                  const QString buena = im[QStringLiteral("print")][QStringLiteral("url")].toString();
                  if (web.isEmpty()) continue;
                  proponer(uno(quien, v[QStringLiteral("title")].toString(),
                               v[QStringLiteral("creators")][0][QStringLiteral("description")].toString(), QStringLiteral("CC0"),
                               v[QStringLiteral("url")].toString(), buena.isEmpty() ? web : buena),
                           QUrl(web));
              }
          });
}

void Fuera::met(const QString &t)
{
    const QString quien = QStringLiteral("The Met");
    pedir(con(QStringLiteral("https://collectionapi.metmuseum.org/public/collection/v1.1/search"),
              { { QStringLiteral("q"), t }, { QStringLiteral("hasImages"), QStringLiteral("true") },
                { QStringLiteral("limit"), QString::number(CUANTOS * 2) } }),
          quien, [this, quien](const QByteArray &b) {
              // Aquí solo vienen números: hay que preguntar uno a uno, y la
              // mitad no son de dominio público.
              for (const QJsonValue &v : json(b)[QStringLiteral("objectIDs")].toArray()) {
                  pedir(QUrl(QStringLiteral("https://collectionapi.metmuseum.org/public/collection/v1/objects/%1").arg(v.toInt())), {},
                        [this, quien](const QByteArray &b) {
                            const QJsonObject o = json(b);
                            const QString chica = o[QStringLiteral("primaryImageSmall")].toString();
                            if (!o[QStringLiteral("isPublicDomain")].toBool() || chica.isEmpty()) return;
                            proponer(uno(quien, o[QStringLiteral("title")].toString(),
                                         o[QStringLiteral("artistDisplayName")].toString(), tr("dominio público"),
                                         o[QStringLiteral("objectURL")].toString(), o[QStringLiteral("primaryImage")].toString()),
                                     QUrl(chica));
                        });
              }
          });
}

void Fuera::commons(const QString &t, bool otraVez)
{
    const QString quien = QStringLiteral("Wikimedia Commons");
    pedir(con(QStringLiteral("https://commons.wikimedia.org/w/api.php"),
              { { QStringLiteral("action"), QStringLiteral("query") }, { QStringLiteral("format"), QStringLiteral("json") },
                { QStringLiteral("generator"), QStringLiteral("search") },
                { QStringLiteral("gsrsearch"), t + QStringLiteral(" filemime:jpeg") },
                { QStringLiteral("gsrnamespace"), QStringLiteral("6") }, { QStringLiteral("gsrlimit"), QString::number(CUANTOS) },
                { QStringLiteral("prop"), QStringLiteral("imageinfo") },
                { QStringLiteral("iiprop"), QStringLiteral("url|extmetadata") }, { QStringLiteral("iiurlwidth"), QStringLiteral("400") },
                { QStringLiteral("iiextmetadatafilter"), QStringLiteral("LicenseShortName|Artist") } }),
          quien, [this, quien, t, otraVez](const QByteArray &b) {
              const QJsonObject d = json(b);
              if (d.contains(QStringLiteral("error"))) {
                  // A ratos contesta que está ocupado, y a la segunda suele
                  // poder. Sin `filemime` contesta eso casi siempre.
                  if (otraVez) emit fallo(quien, tr("está saturado; prueba en un momento"));
                  else QTimer::singleShot(1500, this, [this, t, turno = m_turno] { if (turno == m_turno) commons(t, true); });
                  return;
              }
              for (const QJsonValue &v : d[QStringLiteral("query")][QStringLiteral("pages")].toObject()) {
                  const QJsonValue i = v[QStringLiteral("imageinfo")][0], m = i[QStringLiteral("extmetadata")];
                  QString titulo = v[QStringLiteral("title")].toString().section(QLatin1Char(':'), 1);
                  titulo.truncate(qMax(titulo.lastIndexOf(QLatin1Char('.')), 0));
                  proponer(uno(quien, titulo, sinHtml(m[QStringLiteral("Artist")][QStringLiteral("value")].toString()),
                               sinHtml(m[QStringLiteral("LicenseShortName")][QStringLiteral("value")].toString()),
                               i[QStringLiteral("descriptionurl")].toString(), i[QStringLiteral("url")].toString()),
                           QUrl(i[QStringLiteral("thumburl")].toString()));
              }
          });
}

void Fuera::polyhaven(const QString &t)
{
    const QString quien = QStringLiteral("Poly Haven");
    const auto mirar = [this, quien, t](const QByteArray &b) {
        m_polyhaven = b;
        const QStringList palabras = t.toLower().split(QLatin1Char(' '), Qt::SkipEmptyParts);
        const QJsonObject todo = json(b);
        int n = 0;
        for (auto it = todo.begin(); it != todo.end() && n < CUANTOS; ++it) {
            const QJsonObject o = it.value().toObject();
            QString donde = o[QStringLiteral("name")].toString();
            for (const char *k : { "tags", "categories" })
                for (const QJsonValue &x : o[QLatin1String(k)].toArray()) donde += QLatin1Char(' ') + x.toString();
            donde = donde.toLower();
            if (!std::all_of(palabras.begin(), palabras.end(), [&](const QString &p) { return donde.contains(p); })) continue;
            ++n;
            // El archivo bueno se pregunta al traerlo (ver `traer`).
            proponer(uno(quien, o[QStringLiteral("name")].toString(), o[QStringLiteral("authors")].toObject().keys().join(QStringLiteral(", ")),
                         QStringLiteral("CC0"), QStringLiteral("https://polyhaven.com/a/") + it.key(),
                         QStringLiteral("https://api.polyhaven.com/files/") + it.key()),
                     QUrl(QStringLiteral("https://cdn.polyhaven.com/asset_img/thumbs/%1.png?width=400").arg(it.key())));
        }
    };
    // La lista entera es una sola respuesta y no cambia de un minuto a otro.
    if (!m_polyhaven.isEmpty()) mirar(QByteArray(m_polyhaven));
    else pedir(QUrl(QStringLiteral("https://api.polyhaven.com/assets?t=textures")), quien, mirar);
}

void Fuera::openverse(const QString &t)
{
    pedir(con(QStringLiteral("https://api.openverse.org/v1/images/"),
              { { QStringLiteral("q"), t }, { QStringLiteral("page_size"), QString::number(CUANTOS) } }),
          QStringLiteral("Openverse"), [this](const QByteArray &b) {
              for (const QJsonValue &v : json(b)[QStringLiteral("results")].toArray())
                  proponer(uno(QStringLiteral("Openverse"), v[QStringLiteral("title")].toString(), v[QStringLiteral("creator")].toString(),
                               QStringLiteral("CC %1 %2").arg(v[QStringLiteral("license")].toString().toUpper(),
                                                              v[QStringLiteral("license_version")].toString()),
                               v[QStringLiteral("foreign_landing_url")].toString(), v[QStringLiteral("url")].toString()),
                           QUrl(v[QStringLiteral("thumbnail")].toString()));
          });
}

void Fuera::freesound(const QString &t)
{
    pedir(con(QStringLiteral("https://freesound.org/apiv2/search/"),
              { { QStringLiteral("query"), t }, { QStringLiteral("page_size"), QString::number(CUANTOS) },
                { QStringLiteral("fields"), QStringLiteral("id,name,username,license,previews,images,url,duration") },
                { QStringLiteral("token"), claveFreesound() } }),
          QStringLiteral("Freesound"), [this](const QByteArray &b) {
              for (const QJsonValue &v : json(b)[QStringLiteral("results")].toArray()) {
                  QString nombre = v[QStringLiteral("name")].toString();
                  nombre.remove(QRegularExpression(QStringLiteral("\\.(wav|aiff?|flac|ogg|mp3|m4a)$"), QRegularExpression::CaseInsensitiveOption));
                  // La escucha en MP3: bajar el original pide entrar con su cuenta.
                  QVariantMap r = uno(QStringLiteral("Freesound"), nombre, v[QStringLiteral("username")].toString(),
                                      licenciaDe(v[QStringLiteral("license")].toString()), v[QStringLiteral("url")].toString(),
                                      v[QStringLiteral("previews")][QStringLiteral("preview-hq-mp3")].toString());
                  r[QStringLiteral("sonido")] = true;
                  r[QStringLiteral("escucha")] = r.value(QStringLiteral("archivo"));
                  r[QStringLiteral("duracion")] = v[QStringLiteral("duration")].toDouble();
                  proponer(r, QUrl(v[QStringLiteral("images")][QStringLiteral("waveform_m")].toString()));
              }
          });
}

// --------------------------------------------------------------------- traer

void Fuera::traer(const QVariantMap &r, const QString &carpeta, const QString &pedido)
{
    const QUrl url(r.value(QStringLiteral("archivo")).toString());
    if (url.host() != QLatin1String("api.polyhaven.com")) {
        bajar(url, r, carpeta, pedido);
        return;
    }
    QNetworkReply *n = m_red->get(this->pedido(url));
    connect(n, &QNetworkReply::finished, this, [=] {
        n->deleteLater();
        const QString buena = json(n->readAll())[QStringLiteral("Diffuse")][QStringLiteral("2k")][QStringLiteral("jpg")]
                                                [QStringLiteral("url")].toString();
        if (buena.isEmpty()) emit aviso(tr("no se pudo bajar «%1»").arg(r.value(QStringLiteral("titulo")).toString()), true);
        else bajar(QUrl(buena), r, carpeta, pedido);
    });
}

void Fuera::bajar(const QUrl &url, const QVariantMap &r, const QString &carpeta, const QString &pedido)
{
    const QString titulo = r.value(QStringLiteral("titulo")).toString();
    if (url.scheme() != QLatin1String("https")) {
        emit aviso(tr("no se pudo bajar «%1»").arg(titulo), true);
        return;
    }
    QNetworkRequest p = this->pedido(url);
    p.setTransferTimeout(90000);
    QNetworkReply *n = m_red->get(p);
    connect(n, &QNetworkReply::downloadProgress, n, [n](qint64 hecho, qint64) { if (hecho > TOPE_ARCHIVO) n->abort(); });
    connect(n, &QNetworkReply::finished, this, [=] {
        n->deleteLater();
        const QByteArray b = n->readAll();
        const QString tipo = n->header(QNetworkRequest::ContentTypeHeader).toString();
        QString ext = n->url().path().section(QLatin1Char('/'), -1).section(QLatin1Char('.'), -1).toLower();
        static const QStringList BUENAS { "jpg", "jpeg", "png", "gif", "webp", "tif", "tiff", "svg", "mp3", "ogg", "wav" };
        if (!BUENAS.contains(ext)) ext = tipo.contains(QLatin1String("png")) ? QStringLiteral("png") : QStringLiteral("jpg");
        // El nombre del archivo es el nombre con el que entra.
        QString nombre = titulo;
        nombre.replace(QRegularExpression(QStringLiteral("[\\\\/:*?\"<>|\\x00-\\x1f]")), QStringLiteral(" "));
        nombre = nombre.simplified().left(90);
        while (nombre.startsWith(QLatin1Char('.'))) nombre.remove(0, 1);
        if (nombre.isEmpty()) nombre = r.value(QStringLiteral("fuente")).toString();
        const QString etiqueta = QStringLiteral("fuera:%1").arg(++m_numero);
        QDir(m_dir.path()).mkpath(QString::number(m_numero));
        const QString ruta = m_dir.filePath(QStringLiteral("%1/%2.%3").arg(QString::number(m_numero), nombre, ext));
        QFile f(ruta);
        if (n->error() != QNetworkReply::NoError || tipo.startsWith(QLatin1String("text/")) || b.isEmpty()
            || !f.open(QIODevice::WriteOnly) || f.write(b) != b.size()) {
            emit aviso(tr("no se pudo bajar «%1»").arg(titulo), true);
            return;
        }
        f.close();
        QStringList nota;
        for (const char *k : { "titulo", "autor", "licencia", "fuente" }) {
            const QString v = r.value(QLatin1String(k)).toString();
            if (!v.isEmpty()) nota << v;
        }
        m_esperando.insert(etiqueta, { pedido, nota.join(QStringLiteral(" · ")) });
        m_nucleo->importarDeFuera({ ruta }, carpeta, r.value(QStringLiteral("pagina")).toString(), true, etiqueta);
    });
}
