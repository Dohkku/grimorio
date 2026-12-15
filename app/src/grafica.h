// Si este ordenador mueve el tema cristal con soltura.
//
// El vidrio líquido lee doce veces lo que tiene detrás por cada píxel, en cada
// fotograma. En una tarjeta normal no se nota; sin tarjeta, o con una integrada
// vieja y una pantalla 4K, la ventana entera va a tirones. Y quien estrena
// Grimorio no tiene por qué saber que la culpa es del tema.
//
// No se decide por el nombre de la tarjeta, que pediría una lista que envejece:
// se hace el mismo trabajo fuera de la pantalla, se cronometra y se echa la
// cuenta para el tamaño de esta. El nombre solo se mira para reconocer el
// OpenGL por software, que no hace falta ni medir.
#pragma once
#include <QSize>
#include <QString>

namespace grafica {

enum class Nivel {
    Noche,   ///< sin tarjeta que ayude: el tema de siempre
    Plano,   ///< cristal, con los paneles translúcidos y sin doblar lo de detrás
    Liquido, ///< cristal entero
};

struct Medida {
    QString tarjeta;
    /// Lo pinta el procesador (llvmpipe, opengl32sw…), o no hay OpenGL.
    bool porSoftware = true;
    /// Lo que costaría el vidrio en un fotograma a pantalla completa.
    double ms = 0;
};

/// Lo más que puede llevarse el vidrio. A 60 Hz hay 16,7 ms por fotograma, y
/// ahí tienen que caber también la galería y los vídeos.
constexpr double TOPE_MS = 6.0;

bool esPorSoftware(const QString &tarjeta);
Nivel decidir(const Medida &m);

/// Mide. Tarda del orden de una décima de segundo, así que se hace una vez y se
/// guarda. `pantalla` va en píxeles de verdad.
Medida medir(const QSize &pantalla);

} // namespace grafica
