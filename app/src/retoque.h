// Retocar un recorte de fondo sin volver a pasar por el modelo.
//
// Lo que tarda es el modelo, y lo que da es una máscara. Con ella guardada,
// decidir cuánto se queda, cómo de duro es el borde o si se come un poco es
// cuestión de milisegundos: se calcula en pequeño a cada movimiento, y en
// grande una sola vez, al guardar, con el mismo código.
//
// Encima de la máscara va lo que se pinta a mano: «esto se queda», «esto no».
// Y si el modelo se ha perdido algo, se le puede pedir que mire otra vez solo
// un trozo; lo de fuera del trozo no cambia.
//
// La máscara, lo pintado y los mandos se guardan en `cache/recortes/`, para
// poder seguir otro día. Es derivado: sin ellos se parte del recorte hecho.
#pragma once
#include <QColor>
#include <QImage>
#include <QList>
#include <QQuickItem>
#include <QRectF>

class Retoque : public QQuickItem {
    Q_OBJECT
    /// Cuánto se queda, de -1 (solo lo seguro) a 1 (lo dudoso también).
    Q_PROPERTY(qreal cuanto READ cuanto WRITE setCuanto NOTIFY mandos)
    /// De 0, como lo dio el modelo, a 1, un borde a cuchillo.
    Q_PROPERTY(qreal dureza READ dureza WRITE setDureza NOTIFY mandos)
    /// De -1, comerse el borde, a 1, dejar más alrededor.
    Q_PROPERTY(qreal margen READ margen WRITE setMargen NOTIFY mandos)
    /// Quitar del borde el color que traía del fondo, de 0 a 1.
    Q_PROPERTY(qreal halo READ halo WRITE setHalo NOTIFY mandos)
    /// Enseñar apagado lo quitado, para poder señalarlo.
    Q_PROPERTY(bool fantasma MEMBER m_fantasma WRITE setFantasma NOTIFY mandos)
    /// Con qué color se tiñe lo que se va a coger.
    Q_PROPERTY(QColor tinte MEMBER m_tinte NOTIFY mandos)
    Q_PROPERTY(bool listo READ listo NOTIFY estado)
    Q_PROPERTY(bool guardando READ guardando NOTIFY estado)
    Q_PROPERTY(bool hayPasos READ hayPasos NOTIFY estado)
    Q_PROPERTY(bool cambiado READ cambiado NOTIFY estado)

public:
    struct Mandos {
        qreal cuanto = 0, dureza = 0, margen = 0, halo = 0;
    };

    explicit Retoque(QQuickItem *padre = nullptr);

    qreal cuanto() const { return m_m.cuanto; }
    qreal dureza() const { return m_m.dureza; }
    qreal margen() const { return m_m.margen; }
    qreal halo() const { return m_m.halo; }
    void setCuanto(qreal v) { poner(m_m.cuanto, qBound(-1.0, v, 1.0)); }
    void setDureza(qreal v) { poner(m_m.dureza, qBound(0.0, v, 1.0)); }
    void setMargen(qreal v) { poner(m_m.margen, qBound(-1.0, v, 1.0)); }
    void setHalo(qreal v) { poner(m_m.halo, qBound(0.0, v, 1.0)); }
    void setFantasma(bool v);
    bool listo() const { return !m_foto.isNull(); }
    bool guardando() const { return m_guardando; }
    bool hayPasos() const { return !m_pasos.isEmpty(); }
    bool cambiado() const { return m_cambiado; }

    /// Empieza con la foto de `original`; `recorte` es lo que hay hecho y
    /// `carpeta`, `cache/recortes/` de la biblioteca.
    Q_INVOKABLE void abrir(const QString &id, const QString &original, const QString &recorte, const QString &carpeta);
    /// Un trazo, en partes de la imagen (0 a 1); `radio`, del lado mayor.
    Q_INVOKABLE void trazo(qreal x0, qreal y0, qreal x1, qreal y1, qreal radio, bool dejar);
    /// Como `trazo`, pero mirando la foto: desde donde se pasa, coge lo que es
    /// de lo mismo y se para en los contornos. `alcance`, de 0 (no salirse del
    /// pincel) a 1 (hasta cuatro veces más allá).
    Q_INVOKABLE void trazoListo(qreal x0, qreal y0, qreal x1, qreal y1, qreal radio, qreal alcance, bool dejar);
    /// Enseña teñido lo que cogería ahí `trazoListo`. Con radio 0, nada.
    Q_INVOKABLE void tantear(qreal x, qreal y, qreal radio, qreal alcance);
    /// Antes de cada trazo o cambio que se quiera poder deshacer.
    Q_INVOKABLE void apuntarPaso();
    Q_INVOKABLE void deshacerPaso();
    /// Como salió del modelo, sin nada pintado.
    Q_INVOKABLE void reiniciar();
    /// Recorta de la foto el trozo que hay que volver a mirar y lo deja en un
    /// archivo; su máscara se pone luego con `ponerTrozo`. Vacío si no cabe.
    Q_INVOKABLE QString sacarTrozo(qreal x, qreal y, qreal ancho, qreal alto);
    Q_INVOKABLE void ponerTrozo(const QString &mascara);
    /// En grande y a disco, en `carpetaVersiones`. Acaba en `guardado`.
    Q_INVOKABLE void guardar(const QString &carpetaVersiones);

    /// Lo que coge el pincel listo en (x, y), en píxeles de `foto`: una máscara
    /// del tamaño de `donde`, que dice en qué sitio de la foto va.
    static QImage alcanzar(const QImage &foto, QPointF centro, qreal radio, qreal alcance, QRect *donde);

    /// Lo de verdad: la foto con lo que se queda. `pintado`, en grises, 128 es
    /// «lo que diga la máscara». `suelo`: lo mínimo que se ve de lo quitado.
    static QImage componer(const QImage &foto, const QImage &mascara, const QImage &pintado, const Mandos &m, int suelo = 0);

signals:
    void mandos();
    void estado();
    void guardado(const QString &ruta);

protected:
    QSGNode *updatePaintNode(QSGNode *viejo, UpdatePaintNodeData *) override;

private:
    struct Paso {
        QImage mascara, pintado;
        Mandos m;
    };
    void poner(qreal &cual, qreal v);
    void rehacer();
    QString base() const { return m_carpeta + QLatin1Char('/') + m_id; }

    QString m_id, m_original, m_carpeta;
    QImage m_foto;     // reducida, para verla mientras se toca
    QImage m_mascara;  // la del modelo, a su medida
    QImage m_pintado;  // a la medida de m_foto
    QImage m_vista;    // lo compuesto
    Mandos m_m;
    bool m_fantasma = false;
    bool m_guardando = false;
    bool m_cambiado = false;
    bool m_calculando = false;
    bool m_otraVez = false;
    bool m_nueva = false;
    QColor m_tinte;
    QImage m_tanteo; // lo que se va a coger, ya teñido
    QRect m_dondeTanteo;
    bool m_tanteoNuevo = false;
    quint64 m_vuelta = 0;
    QRectF m_trozo;
    QList<Paso> m_pasos;
};
