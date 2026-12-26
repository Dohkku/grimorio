// Un botón sin QtQuick.Controls: son cuatro propiedades y así el estilo entero
// sale del tema en vez de pelearse con el de Controls.
//
// Tres estados que se tienen que distinguir de un vistazo:
//
//   normal   fondo de panel y borde suave: se ve que es un botón, pero no grita
//   encima   un velo claro y el borde se aviva: «esto responde»
//   activo   tinte del color de selección, borde y texto del mismo color
//
// El activo era un bloque macizo del color de selección con el texto en negro,
// y en una barra con dos o tres activos a la vez se comía la vista: era lo más
// llamativo de la pantalla, más que las propias imágenes. Con el tinte se lee
// igual de «encendido» y deja de competir.
//
// Los velos son el color del tema con opacidad, no colores hechos aquí: la
// prueba `sin_colores_a_mano` no deja construir colores en el QML, y hace bien.
import QtQuick

Item {
    id: boton
    property string texto: ""
    /// Un icono de `iconos.js`. Solo, el botón es cuadrado; con texto, va
    /// delante.
    property string icono: ""
    /// En vez de `icono`, un dibujo propio, del mismo tamaño: para los que se
    /// mueven (el altavoz, reproducir y pausa).
    property Component dibujo: null
    property bool activo: false
    /// Sin borde ni fondo hasta pasar por encima: para lo que va dentro de
    /// otra cosa y no tiene que pesar (el «+» de las carpetas, por ejemplo).
    property bool discreto: false
    /// Relleno macizo del color de selección: para la acción que manda en un
    /// sitio y solo para esa —el play de los mandos—. Uno por zona; dos ya no
    /// mandan.
    property bool principal: false
    /// Activo, solo con el icono y el texto del color de selección: el fondo
    /// lo pone otro. Para los grupos con una marca que se desliza de uno a
    /// otro (las vistas de la barra de arriba).
    property bool soloTinta: false
    /// Lo que hace, dicho con palabras, y su atajo si lo tiene. Sale en una
    /// pista al quedarse encima medio segundo.
    property string pista: ""
    /// Con su menú abierto son una sola pieza (Liquido.qml): sin marco ni fondo
    /// propios, que se verían dentro de la otra.
    property bool fundido: false
    /// Lo que hace ya está en marcha: no se puede volver a pulsar y una raya
    /// de luz lo recorre.
    property bool ocupado: false
    signal pulsado()

    width: Math.max(altura, contenido.implicitWidth + (texto.length > 0 ? tema.hueco * 2 : 0))
    height: altura
    property real altura: Math.round(tema.fuente * 2.1)
    /// Dentro de un `Row` los elementos se apoyan arriba, así que el botón se
    /// centra solo. Dentro de un `Flow` no puede: `Flow` coloca a sus hijos y
    /// un ancla se lo impide (y avisa por consola). Por eso se puede apagar.
    property bool centrado: true
    /// Con un ancho puesto desde fuera, el texto que no cabe se corta con
    /// «…» en vez de salirse del botón. Solo así: con el ancho por defecto,
    /// que sale del texto, cortarlo sería un bucle.
    property bool recortar: false
    anchors.verticalCenter: centrado && parent ? parent.verticalCenter : undefined

    readonly property bool encima: raton.containsMouse
    readonly property bool apretado: raton.pressed && !ocupado

    Item {
        id: cara
        anchors.fill: parent
        // Hundirse un poco al apretar: sin esto, el clic no se siente hasta
        // que pasa lo que el botón hace, y eso a veces tarda.
        // Al soltar vuelve con un rebote corto, como un botón físico.
        scale: boton.apretado ? 0.94 : 1
        Behavior on scale {
            NumberAnimation {
                duration: (boton.apretado ? 60 : 240) * tema.ritmo
                easing.type: boton.apretado ? Easing.OutQuad : Easing.OutBack
                easing.overshoot: 2.4
            }
        }

        Rectangle {
            id: fondo
            visible: !boton.fundido
            anchors.fill: parent
            radius: tema.radio
            color: boton.principal ? tema.seleccion
                   : (boton.discreto && (!boton.activo || boton.soloTinta) ? "transparent" : tema.panel)
            // En un grupo con marca propia no hay marco nunca: el de pasar por
            // encima se leía como una segunda pastilla al lado de la puesta.
            border.width: boton.soloTinta || (boton.discreto && !boton.encima && !boton.activo) ? 0 : 1
            border.color: (boton.activo && !boton.soloTinta) || boton.principal ? tema.seleccion
                          : (boton.encima ? tema.textoTenue : tema.borde)
            Behavior on border.color { ColorAnimation { duration: 90 * tema.ritmo } }
        }

        // El tinte del activo.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: tema.radio - 1
            color: tema.seleccion
            opacity: boton.fundido ? 0 : boton.activo && !boton.principal && !boton.soloTinta ? (boton.encima ? 0.24 : 0.16) : 0
            Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
        }

        // El velo de encima y de apretar.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: tema.radio - 1
            color: boton.principal ? tema.fondo : tema.texto
            opacity: boton.fundido || boton.soloTinta && tema.liquido ? 0
                     : boton.activo && !boton.principal && !boton.soloTinta ? 0
                     : (boton.apretado ? tema.realce * 2 : (boton.encima ? tema.realce : 0))
            Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
        }

        Item {
            id: carril
            visible: boton.ocupado
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: tema.radio; rightMargin: tema.radio; bottomMargin: 1 }
            height: 2
            clip: true
            Rectangle {
                width: tema.ritmo > 0 ? parent.width * 0.35 : parent.width
                height: parent.height
                radius: 1
                color: tema.seleccion
                NumberAnimation on x {
                    running: boton.ocupado && boton.visible && tema.ritmo > 0
                    loops: Animation.Infinite
                    from: -carril.width * 0.35
                    to: carril.width
                    duration: 1100
                    easing.type: Easing.InOutQuad
                }
            }
        }

        Row {
            id: contenido
            opacity: boton.ocupado ? 0.65 : 1
            anchors.centerIn: parent
            spacing: tema.hueco * 0.45
            readonly property color tinta: boton.principal ? tema.fondo
                                           : (boton.activo ? tema.seleccion : tema.texto)
            Icono {
                anchors.verticalCenter: parent.verticalCenter
                visible: boton.icono.length > 0
                nombre: boton.icono
                color: contenido.tinta
                width: Math.round(boton.altura * 0.6)
                height: width
            }
            Loader {
                anchors.verticalCenter: parent.verticalCenter
                visible: boton.dibujo !== null
                sourceComponent: boton.dibujo
                width: Math.round(boton.altura * 0.7)
                height: width
            }
            Text {
                id: etiqueta
                anchors.verticalCenter: parent.verticalCenter
                visible: boton.texto.length > 0
                width: boton.recortar
                       ? Math.min(implicitWidth, boton.width - tema.hueco * 2
                                  - (boton.icono.length > 0 ? Math.round(boton.altura * 0.6) + contenido.spacing : 0))
                       : implicitWidth
                elide: Text.ElideRight
                text: boton.texto
                color: contenido.tinta
                font.pixelSize: tema.fuente
                font.weight: Font.Medium
                font.letterSpacing: tema.fuente * 0.01
            }
        }
    }

    Timer {
        id: espera
        interval: 500
        running: boton.encima && boton.pista.length > 0
    }

    // Pulsado, la pista sobra —ya se sabe qué hace— y además se metía debajo
    // del menú que el botón abre. Vuelve al salir y entrar otra vez.
    property bool pistaUsada: false
    onEncimaChanged: if (!encima) pistaUsada = false
    onPulsado: pistaUsada = true

    // La pista se pinta en la capa de pistas de la ventana, no aquí: dentro
    // del botón la tapaba la malla. Ver `Pista.qml`.
    readonly property bool conPista: boton.encima && !espera.running
                                      && boton.pista.length > 0 && !boton.pistaUsada
    onConPistaChanged: conPista ? ventana.pistas.mostrar(boton, boton.pista)
                                : ventana.pistas.ocultar(boton)
    onPistaChanged: if (conPista) ventana.pistas.mostrar(boton, boton.pista)
    Component.onDestruction: ventana.pistas.ocultar(boton)

    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: boton.ocupado ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: if (!boton.ocupado) boton.pulsado()
    }
}
