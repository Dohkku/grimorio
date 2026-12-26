// Los mandos del recorte: que cada uno haga lo que dice y nada más.
#include "original.h"
#include "retoque.h"

#include <QtTest>

// Aquí no se abre ningún archivo: sin esto habría que enlazar el núcleo.
QImage leerOriginal(const QString &) { return {}; }

class RetoqueTest : public QObject {
    Q_OBJECT
    QImage foto { 200, 100, QImage::Format_ARGB32 };
    QImage mascara { 200, 100, QImage::Format_Grayscale8 };

    static int alfa(const QImage &i, int x, int y = 50) { return qAlpha(i.pixel(x, y)); }

private slots:
    void initTestCase()
    {
        // Figura roja a la izquierda, fondo azul a la derecha y, entre 90 y
        // 110, una rampa con los dos colores mezclados.
        for (int y = 0; y < 100; ++y)
            for (int x = 0; x < 200; ++x) {
                const double t = qBound(0.0, (110 - x) / 20.0, 1.0);
                foto.setPixel(x, y, qRgb(int(255 * t), 0, int(255 * (1 - t))));
                mascara.scanLine(y)[x] = uchar(255 * t);
            }
    }
    void sinTocarNadaSaleLaMascara()
    {
        const QImage r = Retoque::componer(foto, mascara, {}, {});
        for (int x : { 10, 95, 100, 105, 190 }) QVERIFY(qAbs(alfa(r, x) - mascara.constScanLine(50)[x]) <= 1);
        QCOMPARE(r.pixel(10, 50), foto.pixel(10, 50));
    }
    void cuantoSoloMueveLoDudoso()
    {
        const QImage mas = Retoque::componer(foto, mascara, {}, { 0.6, 0, 0, 0 });
        const QImage menos = Retoque::componer(foto, mascara, {}, { -0.6, 0, 0, 0 });
        QVERIFY(alfa(mas, 105) > 120 && alfa(menos, 95) < 130);
        for (const QImage &i : { mas, menos }) QVERIFY(alfa(i, 10) == 255 && alfa(i, 190) == 0);
    }
    void durezaMargenYHalo()
    {
        const QImage duro = Retoque::componer(foto, mascara, {}, { 0, 1, 0, 0 });
        QVERIFY(alfa(duro, 97) == 255 && alfa(duro, 103) == 0);
        const QImage ancho = Retoque::componer(foto, mascara, {}, { 0, 0, 1, 0 });
        const QImage corto = Retoque::componer(foto, mascara, {}, { 0, 0, -1, 0 });
        QVERIFY(alfa(ancho, 100) > alfa(corto, 100) + 50);
        const QImage limpio = Retoque::componer(foto, mascara, {}, { 0, 0, 0, 1 });
        QVERIFY(qBlue(foto.pixel(92, 50)) > 20);
        QVERIFY(qBlue(limpio.pixel(92, 50)) < qBlue(foto.pixel(92, 50)) / 2);
    }
    void elHaloEnGrandeEsElDeEnPequeno()
    {
        // 4000 px: el color del borde se calcula encogido, y tiene que salir
        // el mismo, sin cuadros.
        const QImage f = foto.scaled(4000, 2000, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
        const QImage m = mascara.scaled(4000, 2000, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
        const QImage r = Retoque::componer(f, m, {}, { 0, 0, 0, 1 });
        for (int x : { 1840, 1848, 1856 }) {
            QVERIFY(qBlue(f.pixel(x, 1000)) > 5);
            QVERIFY2(qBlue(r.pixel(x, 1000)) < qBlue(f.pixel(x, 1000)) / 2 + 3, qPrintable(QString::number(qBlue(r.pixel(x, 1000)))));
            QVERIFY(qAbs(qRed(r.pixel(x, 1000)) - qRed(r.pixel(x + 1, 1000))) < 12);
        }
    }
    void loPintadoManda()
    {
        QImage p(200, 100, QImage::Format_Grayscale8);
        p.fill(128);
        for (int y = 40; y < 60; ++y) { memset(p.scanLine(y) + 5, 0, 10); memset(p.scanLine(y) + 180, 255, 10); }
        const QImage r = Retoque::componer(foto, mascara, p, { -1, 0, 0, 0 });
        QVERIFY(alfa(r, 10) == 0 && alfa(r, 185) == 255 && alfa(r, 30) == 255 && alfa(r, 10, 10) == 255);
    }
    void elPincelListoSeParaEnElBorde()
    {
        // Rojo y azul con el corte en 100, y ruido: el pincel, sobre el rojo y
        // montado en el corte.
        QImage f(200, 100, QImage::Format_ARGB32);
        for (int y = 0; y < 100; ++y)
            for (int x = 0; x < 200; ++x) {
                const int r = (x * 31 + y * 17) % 12;
                f.setPixel(x, y, x < 100 ? qRgb(200 + r, 40 + r, 40) : qRgb(40, 60 + r, 190 + r));
            }
        QRect s;
        const QImage m = Retoque::alcanzar(f, QPointF(85, 50), 30, 0.3, &s);
        const auto coge = [&](int x, int y) { return s.contains(x, y) ? m.constScanLine(y - s.y())[x - s.x()] : 0; };
        QVERIFY(coge(85, 50) == 255 && coge(96, 50) > 200 && coge(70, 45) > 200);
        QVERIFY2(coge(104, 50) < 20 && coge(112, 50) == 0, "no cruza al azul");
        // Más alcance, más lejos; y sin alcance no se sale del pincel.
        const auto ancho = [&](qreal a) { QRect q; const QImage i = Retoque::alcanzar(f, QPointF(50, 50), 10, a, &q); int n = 0; for (int x = 0; x < i.width(); ++x) n += i.constScanLine(i.height() / 2)[x] > 128; return n; };
        QVERIFY(ancho(0) <= 22 && ancho(1) > ancho(0) * 2);
    }
    void elPincelListoSigueALaMano()
    {
        // El mayor pincel con todo el alcance, en una foto del tamaño de la vista.
        const QImage g = foto.scaled(1400, 900, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
        QElapsedTimer t;
        t.start();
        for (int i = 0; i < 5; ++i) QVERIFY(!Retoque::alcanzar(g, QPointF(300 + i, 450), 210, 1, nullptr).isNull());
        qInfo("cada toque, %lld ms", t.elapsed() / 5);
        QVERIFY(t.elapsed() / 5 < 150);
    }
    void enPequenoYEnGrandeIgual()
    {
        const QImage g = foto.scaled(800, 400, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
        const Retoque::Mandos m { 0.3, 0.4, 0.5, 0.5 };
        const QImage a = Retoque::componer(foto, mascara, {}, m), b = Retoque::componer(g, mascara, {}, m);
        for (int x = 80; x < 120; x += 5) QVERIFY2(qAbs(alfa(a, x) - alfa(b, x * 4 + 2, 200)) < 40, qPrintable(QString::number(x)));
    }
};

QTEST_MAIN(RetoqueTest)
#include "retoque_test.moc"
