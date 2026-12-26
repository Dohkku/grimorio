// Los tokens de estilo, leídos de un JSON y recargados en caliente.
//
// La regla del proyecto: en la capa visual no hay ni un color ni un número
// mágico escrito a mano. Todo sale de aquí, y el archivo se puede tocar con el
// programa abierto: guardar cambia la ventana sin reiniciar. Eso no es un
// lujo, es lo que hace que alguien pueda hacerse su tema sin compilar nada.
#pragma once
#include <QColor>
#include <QObject>
#include <QString>
#include <QVariantList>

class QFileSystemWatcher;

class Tema : public QObject {
    Q_OBJECT
    Q_PROPERTY(QColor fondo MEMBER m_fondo NOTIFY cambio)
    Q_PROPERTY(QColor panel MEMBER m_panel NOTIFY cambio)
    Q_PROPERTY(QColor texto MEMBER m_texto NOTIFY cambio)
    Q_PROPERTY(QColor textoTenue MEMBER m_textoTenue NOTIFY cambio)
    /// El acento. Con una luz de fondo elegida que traiga el suyo, ese; si no,
    /// el del tema. Así cambiar de colores cambia también la selección, los
    /// botones y los mandos, que antes seguían siempre del mismo azul.
    Q_PROPERTY(QColor seleccion READ seleccion NOTIFY cambio)
    Q_PROPERTY(QColor marcador MEMBER m_marcador NOTIFY cambio)
    Q_PROPERTY(QColor borde MEMBER m_borde NOTIFY cambio)
    /// Los ejes del visor 3D. Rojo, verde y azul para X, Y y Z es lo que
    /// enseña cualquier programa 3D; se cambian, pero mejor no se inventan.
    Q_PROPERTY(QColor ejeX MEMBER m_ejeX NOTIFY cambio)
    Q_PROPERTY(QColor ejeY MEMBER m_ejeY NOTIFY cambio)
    Q_PROPERTY(QColor ejeZ MEMBER m_ejeZ NOTIFY cambio)
    /// La pieza del visor 3D. No es `texto`: en un tema claro el texto es casi
    /// negro y la pieza salía como una silueta sin volumen. Un tono medio deja
    /// sitio a las luces para subir y bajar.
    Q_PROPERTY(QColor pieza3d MEMBER m_pieza3d NOTIFY cambio)
    /// El cristal. Con los valores de fábrica no hay nada de esto: los paneles
    /// son macizos, pegados a los bordes, y el fondo es plano. Un tema que los
    /// pone hace flotar los paneles sobre una luz de ambiente.
    ///
    /// `base`: lo que hay debajo de todo (sin poner, el `fondo`).
    /// `vidrio`: el relleno de los paneles, con transparencia (sin poner, `panel`).
    /// `brillo`: el filo de luz de un cristal; transparente, no hay filo.
    /// `sombra`: la sombra de lo que flota; transparente, no hay sombra.
    /// `ambiente1..3`: las tres manchas de luz de detrás; transparentes, nada.
    Q_PROPERTY(QColor base READ base NOTIFY cambio)
    Q_PROPERTY(QColor vidrio READ vidrio NOTIFY cambio)
    /// El de lo que flota sobre todo (menús, diálogos): con más tinte, para
    /// que se lea encima de cualquier cosa. Sin poner, `vidrio`.
    Q_PROPERTY(QColor vidrioDenso READ vidrioDenso NOTIFY cambio)
    /// El de los mandos que flotan sobre un vídeo: más claro, que lo de detrás
    /// es lo que se mira.
    Q_PROPERTY(QColor vidrioMandos READ vidrioMandos NOTIFY cambio)
    Q_PROPERTY(QColor brillo MEMBER m_brillo NOTIFY cambio)
    Q_PROPERTY(QColor sombra MEMBER m_sombra NOTIFY cambio)
    Q_PROPERTY(QColor ambiente1 MEMBER m_ambiente1 NOTIFY cambio)
    Q_PROPERTY(QColor ambiente2 MEMBER m_ambiente2 NOTIFY cambio)
    Q_PROPERTY(QColor ambiente3 MEMBER m_ambiente3 NOTIFY cambio)
    /// Cuánto se separan los paneles de los bordes y entre sí. 0, pegados.
    Q_PROPERTY(qreal aire READ aire NOTIFY cambio)
    /// Las esquinas de los paneles que flotan.
    Q_PROPERTY(qreal radioPanel READ radioPanel NOTIFY cambio)
    /// El grano que se pone encima de la luz de ambiente, para que los
    /// degradados oscuros no se vean a escalones. Una opacidad; 0, sin grano.
    Q_PROPERTY(qreal grano MEMBER m_grano NOTIFY cambio)
    /// La letra. Vacía, la del sistema.
    Q_PROPERTY(QString letra MEMBER m_letra NOTIFY cambio)
    /// Vidrio líquido: los cristales doblan y esmerilan lo que tienen detrás
    /// de verdad (sombreadores/vidrio.frag) en vez de ser un relleno
    /// translúcido. `vidrio` pasa a ser su tinte, con la cantidad en el alfa.
    /// Con `setPlano`, no: los paneles se quedan en translúcidos.
    Q_PROPERTY(bool liquido READ liquido NOTIFY cambio)
    /// Si el tema trae vidrio líquido, esté puesto o no.
    Q_PROPERTY(bool tieneLiquido MEMBER m_liquido NOTIFY cambio)
    /// Otras luces de fondo para elegir en los ajustes: nombre → tres colores
    /// (los de `ambiente1..3`) y, si se quiere, un cuarto, que es el acento
    /// (`seleccion`) que va con ella. En el orden del archivo, como lista de
    /// `{nombre, colores, acento}`.
    Q_PROPERTY(QVariantList ambientes MEMBER m_ambientes NOTIFY cambio)
    /// La luz de ambiente toma el color de lo elegido.
    Q_PROPERTY(bool ambienteVivo MEMBER m_ambienteVivo NOTIFY cambio)
    Q_PROPERTY(qreal radio READ radio NOTIFY cambio)
    Q_PROPERTY(qreal margen READ margen NOTIFY cambio)
    Q_PROPERTY(qreal hueco READ hueco NOTIFY cambio)
    Q_PROPERTY(qreal celda MEMBER m_celda NOTIFY cambio)
    Q_PROPERTY(qreal realce MEMBER m_realce NOTIFY cambio)
    Q_PROPERTY(qreal realcePx MEMBER m_realcePx NOTIFY cambio)
    Q_PROPERTY(qreal aparicionS MEMBER m_aparicionS NOTIFY cambio)
    Q_PROPERTY(qreal scrollTau MEMBER m_scrollTau NOTIFY cambio)
    Q_PROPERTY(int subidasPorFotograma MEMBER m_subidas NOTIFY cambio)
    Q_PROPERTY(qreal lateral READ lateral NOTIFY cambio)
    Q_PROPERTY(qreal inspector READ inspector NOTIFY cambio)
    Q_PROPERTY(qreal fuente READ fuente NOTIFY cambio)
    Q_PROPERTY(QString archivo READ archivo NOTIFY cambio)
    /// El factor de `Ajustes::escala`. Lo que mide —letra, márgenes, huecos,
    /// esquinas y paneles— sale ya multiplicado, así que el QML no se entera:
    /// sigue pidiendo `tema.fuente` y le llega la de ese tamaño.
    Q_PROPERTY(qreal escala READ escala WRITE setEscala NOTIFY cambio)
    /// El factor de `Ajustes::ritmo`. Toda animación que acompaña a un gesto
    /// multiplica por él su duración; las que laten sin parar (esperas,
    /// avisos), no.
    Q_PROPERTY(qreal ritmo READ ritmo WRITE setRitmo NOTIFY cambio)

public:
    explicit Tema(QObject *padre = nullptr);

    /// Aplica lo que haya en el archivo; lo que falte conserva su valor de
    /// fábrica. Devuelve false solo si no se pudo leer o parsear.
    bool cargar(const QString &ruta, QString *error);
    /// Vuelve a leer el archivo cada vez que cambie en disco.
    void vigilar();

    QString archivo() const { return m_archivo; }
    qreal radio() const { return m_radio * m_escala; }
    qreal celda() const { return m_celda; }
    qreal margen() const { return m_margen * m_escala; }
    qreal hueco() const { return m_hueco * m_escala; }
    qreal lateral() const { return m_lateral * m_escala; }
    qreal inspector() const { return m_inspector * m_escala; }
    qreal fuente() const { return m_fuente * m_escala; }
    qreal escala() const { return m_escala; }
    qreal aire() const { return m_aire * m_escala; }
    qreal radioPanel() const { return m_radioPanel * m_escala; }
    QColor base() const { return m_base.isValid() ? m_base : m_fondo; }
    QColor vidrio() const { return m_vidrio.isValid() ? m_vidrio : m_panel; }
    QColor vidrioDenso() const { return m_vidrioDenso.isValid() ? m_vidrioDenso : vidrio(); }
    QColor vidrioMandos() const { return m_vidrioMandos.isValid() ? m_vidrioMandos : vidrioDenso(); }
    QString letra() const { return m_letra; }
    void setEscala(qreal e);
    qreal ritmo() const { return m_ritmo; }
    void setRitmo(qreal r);
    /// La luz elegida en los ajustes; vacía, la primera del tema.
    void setAmbiente(const QString &nombre);
    QColor seleccion() const;
    bool liquido() const { return m_liquido && !m_plano; }
    /// Sin vidrio líquido aunque el tema lo traiga (`Ajustes::vidrio`).
    void setPlano(bool v);
    QColor fondo() const { return m_fondo; }

signals:
    void cambio();

private:
    void aplicarDefectos();

    QString m_archivo;
    QFileSystemWatcher *m_vigia = nullptr;
    // No es del archivo: aplicarDefectos() no lo toca.
    qreal m_escala = 1.0;
    qreal m_ritmo = 1.0;
    QString m_ambiente;
    bool m_plano = false;

    QColor m_fondo { QStringLiteral("#12100f") };
    QColor m_panel { QStringLiteral("#1a1817") };
    QColor m_texto { QStringLiteral("#e8e3dc") };
    QColor m_textoTenue { QStringLiteral("#8a8179") };
    QColor m_seleccion { QStringLiteral("#63b6bb") };
    QColor m_marcador { QStringLiteral("#282c30") };
    QColor m_borde { QStringLiteral("#2a2624") };
    QColor m_ejeX { QStringLiteral("#e0545c") };
    QColor m_ejeY { QStringLiteral("#86b84a") };
    QColor m_ejeZ { QStringLiteral("#4c8ce0") };
    QColor m_pieza3d { QStringLiteral("#d9d2c7") };
    QColor m_base;
    QColor m_vidrio;
    QColor m_vidrioDenso;
    QColor m_vidrioMandos;
    QColor m_brillo { Qt::transparent };
    QColor m_sombra { Qt::transparent };
    QColor m_ambiente1 { Qt::transparent };
    QColor m_ambiente2 { Qt::transparent };
    QColor m_ambiente3 { Qt::transparent };
    qreal m_aire = 0.0;
    qreal m_radioPanel = 0.0;
    qreal m_grano = 0.0;
    QString m_letra;
    bool m_ambienteVivo = false;
    bool m_liquido = false;
    QVariantList m_ambientes;
    qreal m_radio = 6.0;
    qreal m_margen = 20.0;
    qreal m_hueco = 10.0;
    qreal m_celda = 200.0;
    qreal m_realce = 0.06;
    qreal m_realcePx = 2.0;
    qreal m_aparicionS = 0.12;
    qreal m_scrollTau = 0.055;
    int m_subidas = 24;
    qreal m_lateral = 240.0;
    qreal m_inspector = 300.0;
    qreal m_fuente = 13.0;
};
