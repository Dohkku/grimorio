// Lo que entra de fuera sin pasar por «importar»: pegar con Ctrl+V y lo que se
// suelta en la ventana, venga de un gestor de archivos o de un navegador.
//
// Las dos cosas llegan igual —unos archivos, una imagen suelta, unas URL— y se
// reparten igual:
//
//   archivos del ordenador        se importan, como siempre
//   elementos de esta biblioteca  no se duplican: se añaden a la carpeta que
//                                 se está mirando (copiar en Grimorio y pegar
//                                 en otra carpeta es «ponlo también aquí»)
//   una imagen sin archivo        se guarda y se importa (una captura, «copiar
//                                 imagen» en el navegador)
//   una URL http(s)               se descarga: si es una imagen o un vídeo, eso;
//                                 si es una página, la página entera, con sus
//                                 estilos e imágenes dentro (ver pagina.h).
//                                 La URL queda como origen.
#pragma once
#include <QImage>
#include <QList>
#include <QObject>
#include <QString>
#include <QUrl>

class Nucleo;
class QNetworkAccessManager;

class Traer : public QObject {
    Q_OBJECT
public:
    Traer(Nucleo *nucleo, QObject *padre = nullptr);

    /// Lo que haya en el portapapeles, a la carpeta `carpeta` ("" es ninguna).
    Q_INVOKABLE void pegar(const QString &carpeta);
    /// Lo que se soltó en la ventana.
    Q_INVOKABLE void soltar(const QList<QUrl> &urls, const QString &carpeta);
    /// Como `soltar`, pero contando cómo acaba: lo nuevo llega con
    /// `Nucleo::importado` y esta `etiqueta`. Devuelve los ids de lo que ya
    /// era de esta biblioteca, que no hace falta traer.
    Q_INVOKABLE QStringList soltarCon(const QList<QUrl> &urls, const QString &etiqueta);
    /// Lo que se soltó desde la ventana de otra biblioteca, la de `raiz`: se
    /// copia con lo que se sabe de cada cosa, no solo el archivo.
    Q_INVOKABLE void deOtra(const QList<QUrl> &urls, const QString &raiz,
                            const QString &carpeta);
    /// Si un arrastre viene de otra biblioteca: la raíz de esa, o "" si es de
    /// esta o de ninguna.
    Q_INVOKABLE QString otraBiblioteca(const QString &raiz) const;
    /// Descarga una URL y la importa con ella como origen.
    Q_INVOKABLE void descargar(const QUrl &url, const QString &carpeta);
    /// Pregunta qué archivos importar (diálogo del escritorio) y los importa.
    /// Pide una imagen y se la pone de icono a la carpeta.
    Q_INVOKABLE void elegirIcono(const QString &carpeta);
    Q_INVOKABLE void elegirEImportar(const QString &carpeta);

    /// Lo que llega del navegador (ver puerta.h). `origen` es la página de la
    /// que sale —el post de Instagram, no la dirección de la imagen, que
    /// caduca—; `nombre`, cómo se llamará si se sabe algo mejor que la URL.
    ///
    /// `etiqueta` es la de quien quiere saber cómo acabó (la puerta): la
    /// importación la devuelve en `Nucleo::importado`, y si falla antes de
    /// importar, sale en `falloTraer`.
    void traerDesde(const QUrl &url, const QString &origen, const QString &carpeta,
                    const QString &etiqueta = QString());
    /// Lo mismo cuando el navegador ya trae los bytes: lo que solo se puede
    /// bajar con la sesión de quien mira, o lo que ya estaba en pantalla.
    bool guardarDatos(const QByteArray &datos, const QString &tipo, const QString &nombre,
                      const QString &carpeta, const QString &origen,
                      const QString &etiqueta = QString());

signals:
    /// Lo que pidió saber cómo acababa (`etiqueta`) no llegó a importarse.
    void falloTraer(const QString &etiqueta, const QString &mensaje);
    /// Quien usa Grimorio trajo algo de la web a mano (pegó o soltó una
    /// dirección, o una imagen copiada en el navegador): es el momento de
    /// contarle que la extensión lo hace con un clic.
    void desdeLaWeb();
    /// Para la barra de estado.
    void aviso(const QString &mensaje, bool error);

private:
    void repartir(const QList<QUrl> &urls, const QString &carpeta);
    /// El id si la ruta es de esta biblioteca (un original o su copia con
    /// nombre en cache/salida), o "".
    QString idPropio(const QString &ruta) const;
    /// Lo mismo para la biblioteca de `raiz`.
    static QString idEn(const QString &raiz, const QString &ruta);
    QString dirTemporal() const;
    void guardarImagen(const QImage &img, const QString &carpeta, const QString &origen,
                       const QString &etiqueta = QString());
    /// `paginaEntera`: si es una página, guardarla entera (pegar, soltar) y
    /// no solo su imagen principal (un enlace desde la extensión).
    void bajar(const QUrl &url, const QString &carpeta, const QString &origen, int saltos,
               const QImage &reserva, const QString &etiqueta = QString(), bool paginaEntera = false);
    void archivar(const QByteArray &html, const QString &tipo, const QUrl &url, const QString &carpeta,
                  const QString &etiqueta);
    /// Un error: a la barra de estado y, si alguien espera, a quien espera.
    void mal(const QString &etiqueta, const QString &mensaje);

    Nucleo *m_nucleo;
    QNetworkAccessManager *m_red;
};
