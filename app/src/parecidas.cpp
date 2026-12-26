#include "parecidas.h"

#include "nucleo.h"
#include "recorte.h"

#include <QDir>
#include <QFileInfo>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QProcess>
#include <QStandardPaths>
#include <utility>

namespace {

const char *ARCHIVO = "dinov2-small.onnx";
/// Fijado a una revisión: lo que hay detrás de «main» puede cambiar.
const char *URL_MODELO = "https://huggingface.co/Xenova/dinov2-small/resolve/"
                         "c2bb04a51fab207c420665f1946016107bffc701/onnx/model.onnx";
const char *HUELLA = "83141175ec78b4ff9a2bb58a4c7c264ba0054d1c2e122e5a8114b79a8d4179ea";
/// Cuántas rutas tiene por delante el programa, y de cuántas en cuántas se
/// guardan: si se cierra a medias se pierden estas, no la pasada.
constexpr int POR_DELANTE = 4;
constexpr int TANDA = 12;
/// Cuántas se miran por búsqueda. Son unos segundos: más, y habría que
/// esperarlas; con menos, en una biblioteca grande se escapan demasiadas.
constexpr int RACION = 240;

} // namespace

Parecidas::Parecidas(Nucleo *nucleo, Recorte *recorte, bool conRed, QObject *padre)
    : QObject(padre), m_nucleo(nucleo), m_recorte(recorte), m_conRed(conRed)
{
    connect(nucleo, &Nucleo::huellas, this, &Parecidas::repartir);
    // Otra biblioteca: lo que se estuviera mirando era de la anterior.
    connect(nucleo, &Nucleo::listo, this, [this] {
        parar();
        m_base.clear();
        m_yaMirada.clear();
        m_recorrer = false;
        m_preguntas = 0;
        m_miradas = m_enTotal = m_total = 0;
        emit cambio();
    });
}

Parecidas::~Parecidas() { parar(); }

QString Parecidas::rutaModelo() const
{
    return QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation)
           + QStringLiteral("/modelos/") + QLatin1String(ARCHIVO);
}

bool Parecidas::hayPrograma() const { return m_recorte->hayPrograma(); }

bool Parecidas::hayModelo() const { return QFileInfo::exists(rutaModelo()); }

void Parecidas::encender(bool v)
{
    if (m_encendida == v) return;
    m_encendida = v;
    if (!v) detener();
    emit cambio();
}

void Parecidas::bajarModelo()
{
    if (m_bajada || hayModelo()) return;
    if (!m_conRed) {
        emit aviso(tr("sin red: el modelo no se puede bajar ahora"), true);
        return;
    }
    QDir().mkpath(QFileInfo(rutaModelo()).absolutePath());
    m_parte.setFileName(rutaModelo() + QStringLiteral(".parte"));
    if (!m_parte.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        emit aviso(tr("no pude escribir en %1").arg(m_parte.fileName()), true);
        return;
    }
    m_huella.reset();
    m_progreso = 0;
    if (!m_red) m_red = new QNetworkAccessManager(this);
    QNetworkRequest pedido { QUrl(QString::fromLatin1(URL_MODELO)) };
    pedido.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    m_bajada = m_red->get(pedido);
    const auto llega = [this] {
        const QByteArray t = m_bajada->readAll();
        m_huella.addData(t);
        m_parte.write(t);
    };
    connect(m_bajada, &QNetworkReply::readyRead, this, llega);
    connect(m_bajada, &QNetworkReply::downloadProgress, this, [this](qint64 hecho, qint64 total) {
        m_progreso = total > 0 ? qreal(hecho) / qreal(total) : 0;
        emit cambio();
    });
    connect(m_bajada, &QNetworkReply::finished, this, [this, llega] {
        llega();
        QNetworkReply *r = m_bajada;
        m_bajada = nullptr;
        r->deleteLater();
        m_parte.close();
        if (r->error() != QNetworkReply::NoError) {
            m_parte.remove();
            emit aviso(tr("no se pudo bajar el modelo: %1").arg(r->errorString()), true);
        } else if (m_huella.result().toHex() != QByteArray(HUELLA)) {
            m_parte.remove();
            emit aviso(tr("el modelo bajado no es el que debería (la huella no coincide); no se usa"), true);
        } else {
            m_parte.rename(rutaModelo());
            contar();
        }
        emit cambio();
    });
    emit cambio();
}

void Parecidas::contar()
{
    if (!m_paraMirar && !m_proceso) preguntar({}, 0, false);
}

void Parecidas::preguntar(const QStringList &ids, int tope, bool paraMirar)
{
    ++m_preguntas;
    m_paraMirar = paraMirar;
    m_nucleo->huellasPendientes(ids, tope);
}

void Parecidas::buscar(const QStringList &ids, bool mas)
{
    if (!m_encendida || !hayPrograma() || !hayModelo() || ids.isEmpty()) return;
    const QString firma = ids.join(QLatin1Char(','));
    // A la misma ya se le dio su ración: volver a abrir el panel no mira más.
    if (!mas && firma == m_yaMirada && !m_proceso) {
        emit alDia();
        return;
    }
    if (firma == m_yaMirada && m_proceso) return;
    parar();
    m_base = ids;
    m_yaMirada = firma;
    pedir();
}

void Parecidas::recorrer()
{
    if (!m_encendida || !hayPrograma() || !hayModelo()) return;
    m_recorrer = true;
    m_antes = -1;
    if (!m_proceso) pedir();
    emit cambio();
}

void Parecidas::detener()
{
    m_recorrer = false;
    m_base.clear();
    m_yaMirada.clear();
    parar();
    emit cambio();
}

/// Lo siguiente: lo de una búsqueda y, sin ninguna, lo que quede por recorrer.
void Parecidas::pedir()
{
    if (!m_base.isEmpty()) preguntar(m_base, RACION, true);
    else preguntar({}, m_recorrer ? RACION * 8 : 0, m_recorrer);
}

void Parecidas::repartir(const QVariantList &faltan, int miradas, int total)
{
    m_miradas = miradas;
    m_enTotal = total;
    m_preguntas = qMax(0, m_preguntas - 1);
    if (m_preguntas > 0) return;
    if (!std::exchange(m_paraMirar, false) || !m_encendida || m_proceso) {
        emit cambio();
        return;
    }
    m_cola.clear();
    for (const QVariant &v : faltan) {
        const QVariantList par = v.toList();
        m_cola.enqueue({ par.value(0).toString(), par.value(1).toString() });
    }
    if (m_recorrer && m_base.isEmpty() && !m_cola.isEmpty()) {
        if (miradas <= m_antes) m_cola.clear();
        else m_antes = miradas;
    }
    m_total = int(m_cola.size());
    if (m_cola.isEmpty()) {
        const bool deBusqueda = !m_base.isEmpty();
        m_base.clear();
        if (deBusqueda) emit alDia();
        if (deBusqueda && m_recorrer) pedir();
        else m_recorrer = false;
        emit cambio();
        return;
    }
    emit cambio();
    m_reloj.start();
    m_proceso = new QProcess(this);
    m_proceso->setProcessChannelMode(QProcess::ForwardedErrorChannel);
    connect(m_proceso, &QProcess::readyReadStandardOutput, this, &Parecidas::leer);
    connect(m_proceso, &QProcess::finished, this, [this] {
        const bool aMedias = !m_enCurso.isEmpty() || !m_cola.isEmpty();
        entregar();
        m_proceso->deleteLater();
        m_proceso = nullptr;
        m_cola.clear();
        m_enCurso.clear();
        if (aMedias) m_recorrer = false;
        m_base.clear();
        emit cambio();
        if (aMedias) {
            // Se cayó: no se reintenta en bucle; la próxima vez que entre algo.
            if (m_encendida) emit aviso(tr("el programa que compara imágenes se paró"), true);
            return;
        }
        emit alDia();
        if (m_recorrer) pedir();
        emit cambio();
    });
    connect(m_proceso, &QProcess::errorOccurred, this, [this](QProcess::ProcessError e) {
        if (e != QProcess::FailedToStart) return;
        m_proceso->deleteLater();
        m_proceso = nullptr;
        m_cola.clear();
        m_base.clear();
        m_recorrer = false;
        emit cambio();
        emit alDia();
    });
    m_proceso->start(m_recorte->programa(), { QStringLiteral("--huellas"), QStringLiteral("--modelo"), rutaModelo() });
    leer();
}

void Parecidas::leer()
{
    if (!m_proceso) return;
    while (m_proceso->canReadLine() && !m_enCurso.isEmpty()) {
        const QString hex = QString::fromLatin1(m_proceso->readLine().trimmed());
        const QString id = m_enCurso.dequeue();
        if (!hex.isEmpty()) m_hechas << QVariant(QVariantList { id, hex });
    }
    if (m_hechas.size() >= TANDA) entregar();
    while (m_enCurso.size() < POR_DELANTE && !m_cola.isEmpty()) {
        const auto [id, ruta] = m_cola.dequeue();
        m_enCurso.enqueue(id);
        m_proceso->write(ruta.toUtf8() + '\n');
    }
    // Sin nada más que darle, se le cierra la entrada y él acaba solo.
    if (m_cola.isEmpty()) m_proceso->closeWriteChannel();
    emit cambio();
}

void Parecidas::entregar()
{
    if (m_hechas.isEmpty()) return;
    m_nucleo->guardarHuellas(m_hechas);
    m_miradas += int(m_hechas.size());
    m_hechas.clear();
    if (const int van = m_total - faltan(); van >= TANDA) m_msPorUna = qMax(1, int(m_reloj.elapsed() / van));
    emit avance();
}

void Parecidas::parar()
{
    m_cola.clear();
    m_enCurso.clear();
    m_paraMirar = false;
    if (!m_proceso) return;
    m_proceso->disconnect(this);
    m_proceso->kill();
    m_proceso->waitForFinished(1000);
    delete m_proceso;
    m_proceso = nullptr;
    entregar();
}
