// Pruebas del baremo que elige el tema en una instalación nueva. La medida en
// sí depende de cada tarjeta; aquí se prueba lo que se decide con ella.
#include "grafica.h"

#include <QTest>

using grafica::Medida;
using grafica::Nivel;

class PruebaGrafica : public QObject {
    Q_OBJECT

private slots:
    void sin_tarjeta_va_noche()
    {
        QVERIFY(grafica::esPorSoftware(""));
        QVERIFY(grafica::esPorSoftware("llvmpipe (LLVM 20.1.2, 256 bits)"));
        QVERIFY(grafica::esPorSoftware("Microsoft Basic Render Driver"));
        QVERIFY(grafica::esPorSoftware("GDI Generic"));
        QVERIFY(grafica::decidir(Medida { "llvmpipe", true, 0 }) == Nivel::Noche);
        QVERIFY(grafica::decidir(Medida {}) == Nivel::Noche);
    }

    void las_tarjetas_de_verdad_se_miden()
    {
        QVERIFY(!grafica::esPorSoftware("NVIDIA GeForce RTX 5060 Ti/PCIe/SSE2"));
        QVERIFY(!grafica::esPorSoftware("Mesa Intel(R) UHD Graphics 620 (KBL GT2)"));
        QVERIFY(!grafica::esPorSoftware("AMD Radeon Graphics (radeonsi, renoir)"));
    }

    void holgada_va_el_vidrio_entero_y_justa_el_plano()
    {
        QVERIFY(grafica::decidir(Medida { "x", false, 1.2 }) == Nivel::Liquido);
        QVERIFY(grafica::decidir(Medida { "x", false, grafica::TOPE_MS }) == Nivel::Liquido);
        QVERIFY(grafica::decidir(Medida { "x", false, grafica::TOPE_MS + 0.1 }) == Nivel::Plano);
    }

    // El sombreador no compiló o no hubo dónde pintar: no se sabe, y ante la
    // duda no se pone lo que cuesta.
    void sin_medida_va_el_plano()
    {
        QVERIFY(grafica::decidir(Medida { "x", false, 0 }) == Nivel::Plano);
    }
};

QTEST_GUILESS_MAIN(PruebaGrafica)
#include "grafica_test.moc"
