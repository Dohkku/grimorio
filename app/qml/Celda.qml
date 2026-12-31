// Una celda de la malla. Su posición y su contenido vienen del mismo modelo,
// así que nunca se pinta en un sitio con los datos de otro.
import QtQuick
import "vista.js" as Vista
import "textos.js" as Textos

Item {
    id: celda

    required property int celdaIndice
    required property real celdaX
    required property real celdaY
    required property real celdaAncho
    required property real celdaAlto
    required property bool celdaActiva
    required property color dominante
    required property bool tieneMiniatura
    required property bool elegido
    required property int estrellas
    required property string idItem
    required property int familia
    required property bool adulto
    /// Con qué giro se mira, en grados: 0, 90, 180 o 270.
    required property int giro
    /// Cuántas versiones tiene debajo. La celda es la principal de su pila;
    /// las versiones no salen en la malla, se eligen al abrirla.
    required property int versiones
    required property string nombre
    /// En lista la celda es una fila: miniatura pequeña a la izquierda y sus
    /// datos en columnas. La misma celda y no otra, para que elegir, arrastrar
    /// a una carpeta, reordenar y moverse con el teclado sean exactamente lo
    /// mismo en las tres vistas.
    readonly property bool enLista: disposicion.modo === 2
    /// Marcado como +18 **y** el modo seguro puesto. La marca sola no esconde
    /// nada: es el modo el que decide, y se apaga desde la barra de arriba.
    readonly property bool censurado: adulto && ajustes.modoSeguro
    /// «Está puesta y no tiene miniatura», en una sola propiedad. Ver el
    /// comentario del papel `SinDibujo` en disposicion.cpp: preguntarlo con dos
    /// propiedades costaba un tercio de los fotogramas.
    required property bool sinDibujo

    /// El ratón entra o sale. Lleva la geometría puesta porque quien la escucha
    /// —la malla— tendría que volver a preguntársela al modelo para saber dónde
    /// poner el vídeo encima, y aquí ya está.
    signal pasada(bool dentro, int indice, real x, real y, real ancho, real alto)

    /// Dónde estaba justo antes de elegirla.
    ///
    /// Elegir abre el panel de detalle, y eso estrecha la malla y rehace las
    /// filas: para cuando alguien se entera de cuál es la elegida, ya no está
    /// donde se pinchó. Sin este aviso, el anillo del foco no tiene de dónde
    /// salir y aparece en el sitio nuevo sin más, que es justo lo que hace que
    /// haya que buscarlo con los ojos.
    signal elegida(real x, real y, real ancho, real alto)


    x: celdaX
    y: celdaY
    width: celdaAncho
    height: celdaAlto
    // Reordenando, las celdas se apartan deslizándose en vez de saltar. Solo
    // entonces: al desplazar la malla una ranura cambia de elemento y de
    // sitio, y animado se vería a cada celda cruzar la pantalla.
    Behavior on x { enabled: disposicion.animando; NumberAnimation { duration: 190 * tema.ritmo; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: disposicion.animando; NumberAnimation { duration: 190 * tema.ritmo; easing.type: Easing.OutCubic } }
    Behavior on width { enabled: disposicion.animando; NumberAnimation { duration: 190 * tema.ritmo; easing.type: Easing.OutCubic } }
    Behavior on height { enabled: disposicion.animando; NumberAnimation { duration: 190 * tema.ritmo; easing.type: Easing.OutCubic } }
    /// Lo que se está arrastrando deja su hueco a la vista, apagado: dice
    /// dónde va a caer.
    readonly property bool esElArrastrado: disposicion.reordenando && celdaIndice === disposicion.arrastrado
    opacity: esElArrastrado ? 0.3 : 1
    Behavior on opacity { NumberAnimation { duration: 120 * tema.ritmo } }
    visible: celdaActiva
    // Una ranura inactiva no debe seguir pidiendo miniaturas ni respondiendo al
    // ratón: es una celda que ahora mismo no existe.
    enabled: celdaActiva

    // El nombre debajo, en el pie que la disposición deja a cada fila. Fuera
    // del dibujo para no crecer con él al pasar el ratón.
    Loader {
        active: !celda.enLista && disposicion.pie > 0 && celda.celdaActiva
        y: celda.height + Math.round(tema.hueco * 0.35)
        width: celda.width
        sourceComponent: Text {
            elide: Text.ElideMiddle
            text: celda.nombre
            color: celda.elegido ? tema.texto : tema.textoTenue
            font.pixelSize: tema.fuente * 0.82
        }
    }

    // En lista, la fila entera se marca al pasar y al elegir: un anillo
    // alrededor de una miniatura de cuarenta píxeles no se ve.
    Loader {
        anchors.fill: parent
        active: celda.enLista && (celda.elegido || raton.containsMouse)
        sourceComponent: Rectangle {
            radius: ventana.radioCelda
            color: celda.elegido ? tema.marcador : tema.borde
        }
    }

    Item {
        anchors.fill: parent
        // Se hunde un poco al apretar y vuelve con un rebote corto al soltar:
        // el clic se nota en la propia celda antes de que el panel responda.
        scale: celda.enLista ? 1
               : raton.pressed && !raton.drag.active ? 1 - 4 * tema.realcePx / Math.max(1, width)
               : raton.containsMouse ? 1 + tema.realcePx / Math.max(1, width) : 1
        Behavior on scale {
            NumberAnimation {
                duration: (raton.pressed ? 70 : 220) * tema.ritmo
                easing.type: raton.pressed ? Easing.OutQuad : Easing.OutBack
                easing.overshoot: 2.2
            }
        }

        // Lo que se dibuja: la celda entera, o en lista la miniatura de la
        // izquierda. Lo de encima —el ratón, el bulto— sigue siendo la celda
        // entera, así que la fila se pincha por cualquier sitio.
        Item {
            id: dibujo
            readonly property real lado: ventana.ladoMiniaturaLista
            x: celda.enLista ? Math.round(tema.hueco * 0.4) : 0
            y: celda.enLista ? Math.round((parent.height - lado) / 2) : 0
            width: celda.enLista ? Math.round(lado * 1.3) : parent.width
            height: celda.enLista ? lado : parent.height

            // Debajo de todo, el color dominante: la celda nunca es un agujero
            // mientras la miniatura viaja desde el disco.
            Rectangle {
                anchors.fill: parent
                radius: ventana.radioCelda
                color: celda.dominante.a > 0 ? celda.dominante : tema.marcador
            }

            Image {
                id: miniatura
                // Girada, con las medidas de la celda cambiadas: la celda ya
                // tiene la forma girada (la disposición la da la vuelta), y la
                // imagen se pinta de pie y luego se gira entera.
                readonly property bool deLado: celda.giro % 180 !== 0
                anchors.centerIn: parent
                width: deLado ? parent.height : parent.width
                height: deLado ? parent.width : parent.height
                rotation: celda.giro
                transform: Scale { origin.x: miniatura.width / 2; xScale: Vista.escala(celda.giro) }
                // Por id y no por índice: el caché de Qt tiene por clave la URL, y
                // con la posición dentro, filtrar hacía que una celda sirviera la
                // miniatura de la que ocupaba ese sitio en la vista anterior.
                source: celda.celdaActiva && celda.tieneMiniatura && celda.idItem.length > 0
                        ? "image://grim/" + celda.idItem + ventana.cara(celda.idItem) : ""
                asynchronous: true
                cache: true
                // Recortado en cuadrícula, entero en justificado: en justificado la
                // celda ya tiene la proporción de la imagen, así que recortar solo
                // quitaría píxeles por un error de redondeo.
                fillMode: disposicion.modo === 1 ? Image.PreserveAspectFit
                                                 : Image.PreserveAspectCrop
                horizontalAlignment: Image.AlignHCenter
                verticalAlignment: Image.AlignVCenter
                // El difuminado es la propia miniatura pedida diminuta y estirada
                // hasta la celda. Sin módulos de efectos —el Qt de Ubuntu 24.04 no
                // trae `QtQuick.Effects` ni el compilador de sombreadores— y sin
                // que los píxeles de verdad lleguen a estar en pantalla: lo que se
                // decodifica son unas decenas de píxeles, no la imagen tapada.
                //
                // Un solo tamaño de decodificación para toda la malla, atado al
                // tamaño objetivo y no al de cada celda. El caché de Qt tiene por
                // clave (imagen, tamaño pedido): con el tamaño exacto de la celda,
                // en justificado cada fila pide uno distinto y la misma miniatura
                // se decodifica una y otra vez. Y sin pedir tamaño se decodifica
                // siempre a 320 px, con lo que caben menos entradas en el caché y
                // vuelve a fallar. Medido en un recorrido completo: tamaño exacto
                // 139.768 decodificaciones, a saltos de 64 px 153.029, sin pedir
                // tamaño 94.976.
                //
                // Y no el objetivo exacto, sino uno de tres escalones. Con el
                // exacto, cada paso del zoom —van de veinte en veinte— cambiaba
                // el tamaño pedido, la clave del caché dejaba de valer y todas
                // las celdas visibles se volvían a decodificar a la vez, justo
                // mientras se está mirando cómo crecen. Con escalones, solo
                // decodifica el paso que cruza uno. Se redondea siempre hacia
                // arriba, para no estirar nunca una miniatura más pequeña que su
                // celda, y lo que sobra lo encoge `mipmap` sin que se note el
                // dentado.
                sourceSize.height: celda.censurado
                                   ? Math.max(4, Math.round(tema.fuente * 0.45))
                                   : escalonDecodificado
                readonly property int escalonDecodificado:
                    disposicion.objetivo <= 120 ? 120 : disposicion.objetivo <= 200 ? 200 : 320
                mipmap: !celda.censurado
                smooth: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: tema.aparicionS * 1000 * tema.ritmo } }
            }

            // Se le está quitando el fondo, o espera turno.
            Loader {
                anchors.fill: parent
                active: recorte.pendientes > 0 && !celda.censurado && recorte.enCurso.indexOf(celda.idItem) >= 0
                sourceComponent: Item {
                    clip: true
                    Escaner {
                        // Con la misma forma que la miniatura, que en cuadrícula
                        // se sale de la celda y se recorta.
                        anchors.centerIn: parent
                        width: miniatura.paintedWidth
                        height: miniatura.paintedHeight
                        rotation: miniatura.rotation
                        transform: Scale { origin.x: miniatura.paintedWidth / 2; xScale: Vista.escala(celda.giro) }
                        fuente: miniatura
                        enMarcha: miniatura.status === Image.Ready
                    }
                }
            }

            // Máscara de esquinas: una textura compartida por toda la malla.
            BorderImage {
                // La máscara pinta las esquinas del color del fondo, y en lista
                // la fila elegida no es del color del fondo: ahí se verían
                // cuatro picos. Una miniatura de cuarenta píxeles no pide
                // esquinas redondas.
                // Sin esquinas (galería sin separación) no hay nada que tapar.
                visible: !celda.enLista && ventana.radioCelda > 0
                anchors.fill: parent
                // Radio y fondo en la URL: con otro tema u otro tamaño de
                // interfaz se pide otra máscara en vez de reutilizar la vieja.
                readonly property int r: Math.max(1, Math.round(ventana.radioCelda))
                source: "image://grim/esquinas/" + r + "/" + tema.fondo.toString().substring(1)
                border.left: r
                border.right: r
                border.top: r
                border.bottom: r
                smooth: true
            }

            // Realce y anillo de selección solo existen cuando hacen falta. Un
            // rectángulo invisible sigue costando un nodo del grafo de escena por
            // celda, y eso son cientos de nodos que no pintan nada.
            Loader {
                anchors.fill: parent
                active: raton.containsMouse && !celda.elegido && !celda.enLista
                sourceComponent: Rectangle {
                    radius: ventana.radioCelda
                    color: tema.seleccion
                    opacity: 0
                    // Entra fundiéndose: de golpe, al pasar el ratón deprisa por
                    // la malla, las celdas parpadeaban.
                    OpacityAnimator on opacity { from: 0; to: tema.realce; duration: 110 * tema.ritmo }
                }
            }

            Loader {
                anchors.fill: parent
                active: celda.elegido && !celda.enLista
                sourceComponent: Rectangle {
                    id: anillo
                    radius: ventana.radioCelda
                    color: "transparent"
                    border.color: tema.seleccion
                    border.width: 2
                    // El anillo se cierra sobre la celda: llega un poco más
                    // grande y transparente y se ajusta. Se ve qué se acaba de
                    // elegir sin tener que buscarlo.
                    ParallelAnimation {
                        running: true
                        OpacityAnimator { target: anillo; from: 0; to: 1; duration: 140 * tema.ritmo }
                        ScaleAnimator { target: anillo; from: 1.06; to: 1; duration: 260 * tema.ritmo; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
                    }
                }
            }

            // Cuánto dura un vídeo o de qué es un documento no está aquí: sale
            // al quedarse encima, y lo pinta la malla (`Malla.qml`, «insignias»).
            Loader {
                anchors.fill: parent
                active: celda.sinDibujo
                sourceComponent: Item {

                    // Lo que todavía no sabemos dibujar no puede ser un rectángulo
                    // gris sin más: un cajón de rectángulos iguales no se puede
                    // usar. Se enseña qué es y cómo se llama, que es lo que hay.
                    Column {
                        anchors.centerIn: parent
                        spacing: tema.hueco * 0.3

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Textos.nombreFamilia(celda.familia)
                            color: tema.textoTenue
                            font.pixelSize: Math.min(tema.fuente * 1.4,
                                                     Math.max(9, celda.celdaAlto * 0.16))
                            font.weight: Font.DemiBold
                        }
                        Text {
                            width: Math.max(10, celda.celdaAncho - tema.hueco * 2)
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideMiddle
                            text: celda.nombre
                            color: tema.textoTenue
                            font.pixelSize: Math.min(tema.fuente * 0.85,
                                                     Math.max(8, celda.celdaAlto * 0.1))
                            visible: celda.celdaAlto > tema.fuente * 4
                        }
                    }
                }
            }

            // La pila: cuántas versiones hay debajo de esta. Arriba a la
            // izquierda, la esquina que nadie más usa, y solo si las hay.
            Loader {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: tema.hueco * 0.5
                active: celda.versiones > 0 && !celda.enLista
                        && celda.celdaAlto > tema.fuente * 3
                sourceComponent: Rectangle {
                    width: filaPila.implicitWidth + tema.hueco * 0.8
                    height: filaPila.implicitHeight + tema.hueco * 0.3
                    radius: height / 2
                    color: tema.fondo
                    opacity: 0.82

                    Row {
                        id: filaPila
                        anchors.centerIn: parent
                        spacing: tema.hueco * 0.25
                        Icono {
                            anchors.verticalCenter: parent.verticalCenter
                            nombre: "pila"
                            width: Math.round(tema.fuente * 0.95)
                            height: width
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            // Las versiones y la principal: la pila entera.
                            text: celda.versiones + 1
                            color: tema.texto
                            font.pixelSize: tema.fuente * 0.8
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }

            // La marca de +18, solo mientras el modo seguro la está tapando. Con el
            // modo apagado la imagen se ve entera y un cartel encima sobraría.
            Loader {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: tema.hueco * 0.5
                active: celda.censurado
                sourceComponent: Rectangle {
                    width: marca.implicitWidth + tema.hueco * 0.8
                    height: marca.implicitHeight + tema.hueco * 0.3
                    radius: height / 2
                    color: tema.fondo
                    opacity: 0.82

                    Text {
                        id: marca
                        anchors.centerIn: parent
                        text: "+18"
                        color: tema.texto
                        font.pixelSize: tema.fuente * 0.8
                        font.weight: Font.DemiBold
                    }
                }
            }

            // Las estrellas se ven al pasar por encima, y en lo elegido solo si es
            // un puñado.
            //
            // Las dos razones van juntas. La de mirar: una selección de diez mil
            // con una hilera de estrellas en cada celda deja de dejar ver las
            // fotos, que es justo para lo que sirve la malla. Y la medida: el texto
            // con contorno es caro, y en un recorrido con diez mil elegidos eran 33
            // fotogramas por encima de 16,6 ms; sin las estrellas, 6. Veintiocho
            // fotogramas por un adorno que además estorbaba.
            Loader {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: tema.hueco * 0.5
                active: celda.estrellas > 0 && !celda.enLista
                        && (raton.containsMouse || (celda.elegido && ventana.seleccionMenuda))
                sourceComponent: Row {
                    spacing: 1
                    Repeater {
                        model: celda.estrellas
                        Text {
                            text: "★"
                            color: tema.seleccion
                            font.pixelSize: tema.fuente * 0.9
                            style: Text.Outline
                            styleColor: tema.fondo
                        }
                    }
                }
            }

        }

        // Los datos de la fila, en las mismas columnas que la cabecera.
        //
        // Solo en las ranuras que se ven. Hay 384 ranuras siempre creadas y
        // la mayoría están vacías; con `enLista` a secas, pasar a la lista
        // montaba las columnas de las 384 —miles de textos— y se quedaba
        // clavada más de un segundo.
        Loader {
            active: celda.enLista && celda.celdaActiva
            x: dibujo.x + dibujo.width + Math.round(tema.hueco * 1.2)
            width: parent.width - x
            height: parent.height
            sourceComponent: Item {
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    anchors.right: columnas.left
                    anchors.rightMargin: tema.hueco
                    elide: Text.ElideMiddle
                    text: celda.nombre
                    color: tema.texto
                    font.pixelSize: tema.fuente
                    font.weight: celda.elegido ? Font.DemiBold : Font.Normal
                }
                Row {
                    id: columnas
                    anchors.right: parent.right
                    anchors.rightMargin: tema.hueco
                    height: parent.height

                    Repeater {
                        model: ventana.columnasLista
                        delegate: Item {
                            id: columna
                            required property var modelData
                            width: modelData.ancho
                            height: columnas.height

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - tema.hueco
                                elide: Text.ElideRight
                                visible: columna.modelData.clave !== "estrellas"
                                text: {
                                    // Leer el id ata el texto al elemento y no
                                    // solo al índice: al reordenar, la fila
                                    // conserva su índice y cambia de elemento,
                                    // y sin esto el nombre y la miniatura se
                                    // movían pero tipo, medidas, peso y fecha
                                    // se quedaban los del de antes.
                                    if (celda.idItem.length === 0) return ""
                                    const i = celda.celdaIndice
                                    switch (columna.modelData.clave) {
                                    case "tipo": return modelo.extDe(i).toUpperCase()
                                    case "medidas": return Textos.medidas(modelo.anchoDe(i), modelo.altoDe(i))
                                    case "peso": return Textos.peso(modelo.pesoDe(i))
                                    case "fecha": return Textos.fecha(modelo.importadoDe(i))
                                    }
                                    return ""
                                }
                                color: tema.textoTenue
                                font.pixelSize: tema.fuente * 0.88
                            }
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: columna.modelData.clave === "estrellas"
                                spacing: 1
                                Repeater {
                                    model: 5
                                    Text {
                                        required property int index
                                        text: "★"
                                        color: index < celda.estrellas ? tema.seleccion : tema.borde
                                        font.pixelSize: tema.fuente * 0.88
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // El clic derecho, aparte: el ratón de abajo solo coge el izquierdo,
        // y así el derecho no puede empezar un arrastre. Sobre algo que no
        // estaba elegido lo elige primero, como en cualquier gestor de
        // archivos; sobre parte de la selección, la deja como está.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onPressed: function (evento) {
                if (!celda.elegido) modelo.elegir(celda.celdaIndice)
                else modelo.actual = celda.celdaIndice
                const p = mapToItem(null, evento.x, evento.y)
                ventana.abrirMenuElemento(p.x, p.y)
            }
        }

        MouseArea {
            id: raton
            /// Si ya se dijo, en este arrastre, que son demasiados para sacarlos.
            property bool avisadoFuera: false
            /// Se apretó con Mayús y todavía no se sabe si es un tramo (clic)
            /// o un reordenar (arrastre): se decide al soltar o al arrastrar.
            property bool mayusPendiente: false
            /// Con el botón de en medio, arrastrar es reordenar sin tener que
            /// apretar Mayús.
            property bool medio: false
            /// Si ya se dijo, en este arrastre, por qué no se puede reordenar.
            property bool avisadoOrden: false
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            // La mano cerrada es la otra mitad del aviso de que se está
            // arrastrando: el fantasma dice qué va, el cursor dice que va.
            cursorShape: raton.drag.active ? Qt.ClosedHandCursor : Qt.ArrowCursor
            onContainsMouseChanged: celda.pasada(containsMouse, celda.celdaIndice,
                                                 celda.celdaX, celda.celdaY,
                                                 celda.celdaAncho, celda.celdaAlto)
            // Con Ctrl, la selección ya cambió al apretar (abajo). Mayús espera
            // hasta aquí: solo un clic sin arrastre es un tramo, porque
            // Mayús+arrastrar es reordenar.
            onClicked: function (evento) {
                if (raton.medio) modelo.elegir(celda.celdaIndice)
                else if (raton.mayusPendiente) modelo.elegirHasta(celda.celdaIndice)
                else if (!(evento.modifiers & Qt.ControlModifier))
                    modelo.elegir(celda.celdaIndice)
                raton.mayusPendiente = false
            }
            // Una página web guardada no se lee aquí (su captura es solo para
            // reconocerla): el doble clic va a la web de verdad. Intro sigue
            // abriendo el visor, con «leer la copia guardada».
            onDoubleClicked: function (evento) {
                if (evento.button !== Qt.LeftButton) return
                modelo.elegir(celda.celdaIndice)
                if (celda.familia === Textos.WEB) ventana.abrirWeb(modelo.idDe(celda.celdaIndice))
                else ventana.visorAbierto = true
            }

            // Arrastrar a la barra lateral. Lo que viaja son los ids de la
            // selección, no los índices: la vista puede cambiar por el camino.
            drag.target: fantasma
            onPressed: function (evento) {
                // Antes de tocar la selección: elegir ya rehace la malla, y el
                // aviso tiene que salir cuando esta celda todavía está donde se
                // pinchó. Va aquí y no en `onClicked` porque elegir pasa al
                // apretar; al soltar ya se ha movido todo.
                celda.elegida(celda.celdaX, celda.celdaY, celda.celdaAncho, celda.celdaAlto)
                raton.avisadoFuera = false
                raton.avisadoOrden = false
                raton.medio = evento.button === Qt.MiddleButton
                // Ctrl decide aquí y no al soltar. Antes se elegía esta sola al
                // apretar y luego Ctrl la alternaba al soltar: la quitaba, y
                // Ctrl+clic dejaba la selección vacía. Mayús no toca nada hasta
                // saber si es clic (tramo) o arrastre (reordenar).
                raton.mayusPendiente = raton.medio || (evento.modifiers & Qt.ShiftModifier) !== 0
                if (!raton.mayusPendiente) {
                    if (evento.modifiers & Qt.ControlModifier) modelo.alternar(celda.celdaIndice)
                    else if (!celda.elegido) modelo.elegir(celda.celdaIndice)
                }
                fantasma.seguir(evento.x, evento.y)
                // De dónde salen, además de cuáles son. Soltarlos en otra
                // carpeta los mueve, y para moverlos hay que saber de dónde:
                // el destino solo no basta. Va a la ventana y no al `mimeData`
                // del arrastre porque en un arrastre interno ese mapa no llega
                // al otro lado; el porqué, entero, en `Ventana.qml`.
                ventana.arrastrarElementos(modelo.seleccion,
                                           ventana.enPapelera ? "" : ventana.carpetaActual)
            }
            onPositionChanged: function (evento) {
                if (!raton.drag.active) return
                fantasma.seguir(evento.x, evento.y)
                // Mayús+arrastrar mueve esta y solo esta: lo que hubiera
                // elegido antes no viaja con ella.
                if (raton.mayusPendiente) {
                    raton.mayusPendiente = false
                    modelo.elegir(celda.celdaIndice)
                    ventana.arrastrarElementos(modelo.seleccion,
                                               ventana.enPapelera ? "" : ventana.carpetaActual)
                }
                // Con Mayús o el botón de en medio, dentro de la malla, arrastrar reordena: el hueco
                // va donde caería y las demás se apartan. Sin Mayús no:
                // arrastrar a secas es para sacarla a otra aplicación o a una
                // carpeta, y que la malla se moviera por el camino estorbaba.
                // Fuera de la malla, o al soltar Mayús a medias, el hueco
                // vuelve a su sitio y el arrastre es el de siempre.
                const conMayus = raton.medio || (evento.modifiers & Qt.ShiftModifier) !== 0
                if (conMayus && !raton.avisadoOrden && !ventana.permiteReorden()) {
                    raton.avisadoOrden = true
                    ventana.avisarSinReorden()
                }
                if (conMayus && ventana.permiteReorden()) {
                    const enMalla = raton.mapToItem(malla, evento.x, evento.y)
                    const dentro = enMalla.x >= 0 && enMalla.y >= 0
                                   && enMalla.x <= malla.width && enMalla.y <= malla.height
                    if (dentro) {
                        if (!disposicion.reordenando) disposicion.empezarReorden(celda.celdaIndice)
                        const c = raton.mapToItem(malla.contentItem, evento.x, evento.y)
                        disposicion.moverReorden(c.x, c.y)
                    } else if (disposicion.reordenando) {
                        disposicion.devolverReorden()
                    }
                } else if (disposicion.reordenando) {
                    disposicion.devolverReorden()
                }
                // Arrastrar sin Mayús es un arrastre del sistema desde el
                // primer momento, con los archivos: se puede soltar en otra
                // aplicación aunque esté encima de Grimorio o Grimorio ocupe
                // la pantalla entera. Antes solo pasaba al cruzar el borde de
                // la ventana, y maximizada no había borde que cruzar. Las
                // carpetas de la barra lateral lo siguen aceptando: ver
                // `Portapapeles::arrastrarFuera`.
                const p = raton.mapToItem(null, evento.x, evento.y)
                const fuera = p.x < 0 || p.y < 0 || p.x > ventana.width || p.y > ventana.height
                if (!conMayus || (fuera && !raton.medio)) {
                    // Demasiados: el arrastre de dentro sigue, para que soltar
                    // en una carpeta funcione igual, y al salir de la ventana
                    // se avisa una vez por arrastre. Ver `maxArrastreFuera`.
                    if (modelo.elegidos > ventana.maxArrastreFuera) {
                        if (fuera && !raton.avisadoFuera) ventana.avisarArrastreGrande()
                        if (fuera) raton.avisadoFuera = true
                        return
                    }
                    if (disposicion.reordenando) disposicion.acabarReorden(false)
                    // El fantasma de la ventana se queda quieto mientras manda
                    // el sistema, que ya pinta la estampa pegada al cursor.
                    ventana.arrastrando = false
                    // Censurada, sin estampa: el sistema la pintaría nítida.
                    // Bloquea hasta soltar; la caída en una carpeta lee los
                    // ids de la ventana, así que se limpia después.
                    if (portapapeles.arrastrarFuera(raton, modelo.urlsElegidas(),
                                                    celda.censurado ? ""
                                                    : modelo.previaDe(celda.celdaIndice)))
                        ventana.acabarArrastre()
                }
            }
            // Primero se entrega la caída y después se limpia.
            onReleased: {
                if (disposicion.reordenando) {
                    const enMalla = raton.mapToItem(malla, raton.mouseX, raton.mouseY)
                    const dentro = enMalla.x >= 0 && enMalla.y >= 0
                                   && enMalla.x <= malla.width && enMalla.y <= malla.height
                    if (dentro && disposicion.reordenMovido()) {
                        const v = disposicion.vecinosReorden()
                        ventana.reordenar(celda.idItem, v.antes, v.despues)
                        disposicion.acabarReorden(true)
                        ventana.acabarArrastre()
                        return
                    }
                    disposicion.acabarReorden(false)
                }
                fantasma.Drag.drop()
                ventana.acabarArrastre()
            }
            onCanceled: if (disposicion.reordenando) disposicion.acabarReorden(false)
        }

        // El bulto que se arrastra. La carga está en la ventana.
        Bulto {
            id: fantasma
            gesto: raton
            clave: "application/x-grimorio-ids"
        }
    }
}
