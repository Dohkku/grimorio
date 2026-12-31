// Los mandos de vídeo y sonido: la barra y la fila de botones.
//
// No importa QtMultimedia: manda a través de `rep`, el reproductor, que es el
// que sabe de tuberías. Así este archivo se puede revisar con qmllint sin el
// módulo de multimedia, y el reproductor sigue siendo el único sitio donde un
// import que falta puede romper algo.
//
// Todo con rectángulos, texto y `MouseArea`, sin `Controls`: el estilo sale
// entero del tema, como en el resto de la aplicación.
import QtQuick
import "vista.js" as Vista
import "textos.js" as Textos

Rectangle {
    id: transporte
    /// El reproductor (`Reproductor.qml`).
    property var rep: null
    /// Solo parar, tiempo y barra: para el panel de la derecha.
    property bool compacto: false
    /// Fuera de la vista: el vídeo corre y el ratón lleva un rato quieto.
    property bool escondido: false

    /// El ratón está encima de los mandos.
    readonly property bool encima: raton.containsMouse || barraRaton.containsMouse
                                   || puntoA.viva || puntoB.viva || nombrando >= 0 || marcasVivas > 0
    /// La marca a la que se le está poniendo nombre, o -1.
    property int nombrando: -1
    property int marcasVivas: 0
    readonly property var marcas: hayRep ? rep.marcas : []
    /// La que se nombra se acaba de poner: Esc la quita.
    property bool estrenando: false
    property real msNombrando: -1
    onNombrandoChanged: if (nombrando >= 0) msNombrando = marcas[nombrando].ms
    // La ficha llega más de una vez tras guardar: el nombre a medias solo se
    // cierra si su marca ya no está donde estaba.
    onMarcasChanged: {
        if (!hayRep || rep.marcaNueva < 0) {
            if (nombrando < 0 || nombrando < marcas.length && marcas[nombrando].ms === msNombrando) return
            nombrando = -1
            nombre.focus = false
            soltarTeclas()
            return
        }
        const i = marcas.findIndex(function (m) { return m.ms === rep.marcaNueva })
        if (i < 0) return
        rep.marcaNueva = -1
        estrenando = true
        nombrando = i
    }
    readonly property bool hayRep: rep !== null && rep !== undefined
    readonly property real dur: hayRep ? rep.duracion : 0
    readonly property real pos: hayRep ? rep.posicion : 0
    readonly property bool esVideo: hayRep && !rep.soloSonido
    readonly property real fila: Math.round(tema.fuente * 2.2)

    /// De los cantos a la barra y los botones: con las esquinas redondas, más.
    readonly property real orilla: deCristal ? tema.hueco * 1.75 : tema.hueco
    height: barra.height + fila + tema.hueco * (deCristal ? 2.25 : 1.5)
    /// Lo que se ve a través, si van de vidrio.
    property Item detras: null
    readonly property bool deCristal: detras !== null
    color: deCristal ? "transparent" : tema.panel
    Loader {
        anchors.fill: parent
        // Apartados no se captura el vídeo para nadie.
        active: transporte.deCristal && transporte.opacity > 0
        sourceComponent: Cristal {
            fuente: transporte.detras
            radio: tema.radioPanel
            altura: 1.6
            tinte: tema.vidrioMandos
        }
    }
    // Un salto con las teclas los trae aunque estén apartados: la cuenta va en
    // la bola, y a pantalla completa no se vería.
    opacity: escondido && !(hayRep && rep.contandoSalto) && nombrando < 0 ? 0
             : encima || hayRep && rep.contandoSalto || !(hayRep && rep.enMarcha)
             || deCristal ? (deCristal ? 1 : 0.96) : 0.55
    enabled: opacity > 0
    Behavior on opacity { NumberAnimation { duration: tema.aparicionS * 1000 * tema.ritmo } }

    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        // Se traga el clic: aquí abajo se maneja, no se pausa.
        acceptedButtons: Qt.LeftButton | Qt.RightButton
    }

    /// Los dos botones que se dibujan solos: el altavoz con sus ondas y
    /// reproducir, que se convierte en pausa sin cambiar de tamaño.
    Component {
        id: dibujoSonido
        IconoSonido {
            volumen: transporte.hayRep ? transporte.rep.volumen : 1
            silencio: transporte.hayRep && transporte.rep.silencio
        }
    }
    Component {
        id: dibujoReproducir
        IconoReproducir {
            color: tema.fondo
            enMarcha: transporte.hayRep && transporte.rep.enMarcha
        }
    }

    /// El principio (A) o el final (B) del tramo, como un asa en la barra.
    ///
    /// Se arrastra a lo largo para moverlo, y el vídeo lo sigue. Hacia arriba
    /// se despega de la barra, y soltarlo despegado lo quita; devolverlo a la
    /// barra antes de soltar lo deja como estaba. El asa queda por fuera del
    /// tramo, con su canto justo en el punto: así no se tapan una a otra por
    /// corto que sea el tramo.
    component Punto: Item {
        id: punto
        required property bool esB
        readonly property string letra: esB ? "B" : "A"
        readonly property real puesto: !transporte.hayRep ? -1
                                       : esB ? transporte.rep.puntoB : transporte.rep.puntoA
        readonly property bool hay: puesto >= 0 && transporte.dur > 0
        /// Donde está, o donde estaba mientras se desvanece.
        property real ms: 0
        onPuestoChanged: if (puesto >= 0) ms = puesto
        /// Cuánto se ha levantado de la barra, en px.
        property real subida: 0
        onHayChanged: if (hay) subida = 0
        readonly property real umbral: tema.fuente * 2.4
        readonly property bool agarrada: agarre.pressed && agarre.movido
        readonly property bool fuera: agarrada && subida > umbral
        readonly property bool viva: agarre.containsMouse || agarre.pressed
        readonly property real canto: transporte.dur > 0 ? barra.width * ms / transporte.dur : 0

        width: Math.round(tema.fuente * 1.25)
        height: barra.height
        // En las puntas de la barra, hacia dentro: fuera se saldría de los mandos.
        x: Math.max(-tema.hueco * 0.6, Math.min(barra.width + tema.hueco * 0.6 - width, esB ? canto : canto - width))
        y: -subida
        z: viva ? 3 : 2
        enabled: hay
        visible: opacity > 0
        opacity: !hay ? 0 : fuera ? 0.6 : 1
        scale: !hay ? 0.4 : fuera ? 0.85 : 1
        Behavior on opacity { NumberAnimation { duration: 150 * tema.ritmo } }
        Behavior on scale { NumberAnimation { duration: 220 * tema.ritmo; easing.type: Easing.OutBack } }
        // Soltada sin llegar a despegarse, vuelve sola a la barra.
        Behavior on subida {
            enabled: !agarre.pressed
            NumberAnimation { duration: 200 * tema.ritmo; easing.type: Easing.OutCubic }
        }

        Rectangle {
            anchors.fill: parent
            radius: Math.min(tema.radio, width * 0.35)
            color: punto.viva && !punto.fuera ? tema.seleccion : tema.texto
            border.color: tema.fondo
            border.width: 1
            Behavior on color { ColorAnimation { duration: 90 * tema.ritmo } }
        }
        Text {
            anchors.centerIn: parent
            text: punto.fuera ? "×" : punto.letra
            color: tema.fondo
            font.pixelSize: tema.fuente * (punto.fuera ? 1.1 : 0.82)
            font.weight: Font.DemiBold
        }

        Timer {
            id: esperaPista
            interval: 500
            running: agarre.containsMouse && !agarre.pressed && punto.hay
            onTriggered: ventana.pistas.mostrar(punto,
                qsTr("arrastra para mover %1 · clic derecho lo quita").arg(punto.letra), true)
        }
        onVivaChanged: if (!viva) ventana.pistas.ocultar(punto)
        Component.onDestruction: ventana.pistas.ocultar(punto)

        MouseArea {
            id: agarre
            anchors.fill: parent
            anchors.topMargin: -tema.hueco / 2
            anchors.bottomMargin: -tema.hueco / 2
            hoverEnabled: true
            preventStealing: true
            cursorShape: punto.fuera ? Qt.ClosedHandCursor : Qt.SizeHorCursor
            /// Del ratón al canto del asa, y la altura a la que se apretó.
            property real desfase: 0
            property real alto0: 0
            property real x0: 0
            property bool movido: false
            property bool seguia: false
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: function (e) {
                if (e.button === Qt.RightButton) {
                    ventana.pistas.ocultar(punto)
                    transporte.rep.quitarPunto(punto.esB ? "b" : "a")
                    e.accepted = false
                    return
                }
                const p = mapToItem(barra, e.x, e.y)
                desfase = p.x - punto.canto
                x0 = p.x
                alto0 = p.y
                movido = false
                seguia = false
                ventana.pistas.ocultar(punto)
            }
            onPositionChanged: function (e) {
                if (!pressed || !transporte.hayRep || transporte.dur <= 0) return
                const p = mapToItem(barra, e.x, e.y)
                if (!movido) {
                    if (Math.abs(p.x - x0) + Math.abs(p.y - alto0) < 4) return
                    movido = true
                    // En pausa mientras se arrastra, como al buscar en la barra.
                    seguia = transporte.rep.enMarcha
                    if (seguia) transporte.rep.alternar()
                }
                punto.subida = Math.max(0, alto0 - p.y)
                // Levantándola ya no se mueve a lo largo: se está quitando.
                if (punto.subida > punto.umbral * 0.6) return
                transporte.rep.moverPunto(punto.esB ? "b" : "a",
                                          (p.x - desfase) / barra.width * transporte.dur)
                transporte.rep.irA(punto.ms)
            }
            function acabar() {
                if (seguia && transporte.hayRep && !transporte.rep.enMarcha) transporte.rep.alternar()
                seguia = false
            }
            onReleased: {
                if (movido && punto.subida > punto.umbral)
                    transporte.rep.quitarPunto(punto.esB ? "b" : "a")
                else if (movido)
                    punto.subida = 0
                else
                    transporte.rep.irA(punto.ms)
                acabar()
            }
            onCanceled: { punto.subida = 0; acabar() }
        }
    }

    /// Una marca: parte la barra y se pincha para ir a ella. Se arrastra a lo
    /// largo para moverla y hacia arriba para quitarla, como las asas.
    component Senal: Item {
        id: senal
        required property var modelData
        required property int index
        readonly property bool viva: toque.containsMouse || toque.pressed
        onVivaChanged: transporte.marcasVivas += viva ? 1 : -1
        Component.onDestruction: if (viva) transporte.marcasVivas -= 1
        property real ms: modelData.ms
        property real subida: 0
        readonly property bool fuera: subida > tema.fuente * 2.4
        width: Math.round(tema.fuente * 0.9)
        height: barra.height
        x: barra.width * Math.min(ms, transporte.dur) / transporte.dur - width / 2
        y: -subida
        z: viva ? 3 : 1
        opacity: fuera ? 0.4 : 1
        Rectangle {
            anchors.centerIn: parent
            width: Math.max(3, Math.round(tema.fuente * 0.28))
            height: senal.viva ? parent.height * 0.95 : parent.height * 0.62
            radius: width / 2
            color: senal.viva ? tema.seleccion : tema.texto
            border.width: 1
            border.color: tema.fondo
            Behavior on height { NumberAnimation { duration: 100 * tema.ritmo } }
        }
        MouseArea {
            id: toque
            anchors.fill: parent
            anchors.topMargin: -tema.hueco / 2
            anchors.bottomMargin: -tema.hueco / 2
            enabled: !transporte.compacto
            hoverEnabled: true
            preventStealing: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            property point desde
            property bool movida: false
            onPressed: function (e) { desde = mapToItem(barra, e.x, e.y); movida = false; ventana.pistas.ocultar(senal) }
            onPositionChanged: function (e) {
                if (!(pressedButtons & Qt.LeftButton)) return
                const p = mapToItem(barra, e.x, e.y)
                if (!movida && Math.abs(p.x - desde.x) + Math.abs(p.y - desde.y) < 4) return
                movida = true
                senal.subida = Math.max(0, desde.y - p.y)
                if (senal.subida > tema.fuente) return
                senal.ms = Math.max(0, Math.min(transporte.dur, senal.modelData.ms + (p.x - desde.x) / barra.width * transporte.dur))
                transporte.rep.irA(senal.ms)
            }
            onReleased: function (e) {
                if (e.button === Qt.RightButton) {
                    const p = mapToItem(null, e.x, e.y)
                    ventana.abrirMenu(p.x, p.y, [{ texto: qsTr("poner nombre…"), valor: "nombre", icono: "lapiz" },
                                                 { texto: qsTr("quitar esta marca"), valor: "quitar", icono: "papelera" },
                                                 { texto: qsTr("quitar todas"), valor: "todas" }], function (v) {
                        if (v === "nombre") transporte.nombrando = senal.index
                        else if (v === "quitar") transporte.rep.quitarMarca(senal.index)
                        else nucleo.ponerMarcas(transporte.rep.idElemento, [])
                    })
                } else if (!movida) transporte.rep.irA(senal.ms)
                else if (senal.fuera) transporte.rep.quitarMarca(senal.index)
                else {
                    senal.subida = 0
                    if (Math.round(senal.ms) !== senal.modelData.ms) transporte.rep.cambiarMarca(senal.index, senal.ms, senal.modelData.name || "")
                }
            }
            onDoubleClicked: function (e) { if (e.button === Qt.LeftButton) transporte.nombrando = senal.index }
            onContainsMouseChanged: containsMouse
                ? ventana.pistas.mostrar(senal, transporte.rep.nombreMarca(senal.index) + "  ·  " + Textos.tiempoFino(senal.ms / 1000)) : ventana.pistas.ocultar(senal)
        }
    }

    /// Tras escribir un nombre, las teclas vuelven a quien mira el vídeo.
    signal soltarTeclas()

    // ---------------------------------------------------------------- la barra
    Item {
        id: barra
        anchors { left: parent.left; right: parent.right; top: parent.top }
        anchors.leftMargin: transporte.orilla
        anchors.rightMargin: transporte.orilla
        anchors.topMargin: tema.hueco / 2
        height: Math.round(tema.fuente * 1.6)

        readonly property real avance: transporte.dur > 0 ? transporte.pos / transporte.dur : 0
        readonly property real grosor: Math.max(3, Math.round(tema.fuente * 0.28))

        Rectangle {
            id: carril
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: barraRaton.containsMouse ? barra.grosor * 1.8 : barra.grosor
            radius: height / 2
            color: tema.marcador
            Behavior on height { NumberAnimation { duration: 90 * tema.ritmo } }
        }
        // El tramo A-B, encima del carril y debajo del avance. Se apaga al
        // despegar una de sus asas: es lo que se pierde si se suelta ahí.
        Rectangle {
            visible: transporte.hayRep && transporte.dur > 0 && transporte.rep.hayTramo
            x: puntoA.canto
            width: Math.max(0, puntoB.canto - puntoA.canto)
            anchors.verticalCenter: parent.verticalCenter
            height: barra.height * 0.8
            color: tema.seleccion
            opacity: puntoA.fuera || puntoB.fuera ? 0.1 : 0.3
            Behavior on opacity { NumberAnimation { duration: 120 * tema.ritmo } }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * barra.avance
            height: carril.height
            radius: height / 2
            color: tema.seleccion
        }
        Rectangle {
            // Abierta no se sale por las puntas de la barra.
            x: Math.max(Math.min(0, -tema.fuente * 0.45), Math.min(parent.width - width + tema.fuente * 0.45, parent.width * barra.avance - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            // Al saltar se abre y dice cuánto se lleva; luego vuelve a ser la bola.
            id: bola
            z: 5
            readonly property bool abierta: transporte.hayRep && transporte.rep.contandoSalto
            property string texto: ""
            readonly property string dice: {
                if (!abierta) return ""
                if (transporte.rep.letrero.length > 0) return transporte.rep.letrero
                const s = transporte.rep.saltado / 1000
                return (s < 0 ? "−" : "+") + Textos.decimal(Math.abs(Math.round(s * 10) / 10)) + " s"
            }
            // Al cerrarse conserva lo que ponía: si no, encogería vacía.
            onDiceChanged: if (dice.length > 0) { texto = dice; latido.restart() }
            width: abierta ? cuenta.implicitWidth + tema.fuente * 1.2 : tema.fuente * 0.9
            height: abierta ? tema.fuente * 1.7 : tema.fuente * 0.9
            radius: height / 2
            color: tema.texto
            border.color: tema.seleccion
            border.width: 2
            visible: transporte.hayRep && transporte.rep.sePuedeSaltar
            Behavior on width { NumberAnimation { duration: 170 * tema.ritmo; easing.type: Easing.OutBack } }
            Behavior on height { NumberAnimation { duration: 170 * tema.ritmo; easing.type: Easing.OutBack } }
            SequentialAnimation {
                id: latido
                NumberAnimation { target: bola; property: "scale"; to: 1.12; duration: 60 * tema.ritmo }
                NumberAnimation { target: bola; property: "scale"; to: 1; duration: 160 * tema.ritmo; easing.type: Easing.OutBack }
            }
            Text {
                id: cuenta
                anchors.centerIn: parent
                text: bola.texto
                textFormat: Text.PlainText
                color: tema.fondo
                opacity: bola.abierta ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 90 * tema.ritmo } }
                font.pixelSize: tema.fuente * 0.95
                font.weight: Font.DemiBold
            }
        }

        MouseArea {
            id: barraRaton
            anchors.fill: parent
            anchors.topMargin: -tema.hueco / 2
            anchors.bottomMargin: -tema.hueco / 2
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            // Atado a `mouseX` y no apuntado al moverse: al entrar sin
            // moverse, la vista previa salía en el principio y con 0:00.
            readonly property real sobre: Math.max(0, Math.min(1, mouseX / barra.width))
            // Arrastrar es buscar: el vídeo sigue al ratón punto a punto, y
            // soltar deja la reproducción como estaba.
            //
            // En pausa mientras se arrastra. Saltar con el vídeo corriendo
            // obliga a vaciar la tubería y volver a ponerla en marcha en cada
            // salto, y el visor iba a tirones donde el editor —que salta con
            // el vídeo parado— iba fino. Al soltar sigue si estaba siguiendo.
            property bool seguia: false
            function llevar(x) {
                if (transporte.hayRep && transporte.dur > 0)
                    transporte.rep.irA(Math.max(0, Math.min(1, x / barra.width)) * transporte.dur)
            }
            onPressed: function (e) {
                seguia = transporte.hayRep && transporte.rep.enMarcha
                if (seguia) transporte.rep.alternar()
                llevar(e.x)
            }
            onPositionChanged: function (e) { if (pressed) llevar(e.x) }
            onReleased: if (seguia && transporte.hayRep && !transporte.rep.enMarcha) transporte.rep.alternar()
            onCanceled: if (seguia && transporte.hayRep && !transporte.rep.enMarcha) transporte.rep.alternar()
        }

        Repeater {
            model: transporte.dur > 0 ? transporte.marcas : []
            delegate: Senal {}
        }

        // Ponerle nombre, encima de ella.
        Rectangle {
            visible: transporte.nombrando >= 0
            readonly property var m: visible ? transporte.marcas[transporte.nombrando] : null
            width: Math.round(tema.fuente * 15)
            height: Math.round(tema.fuente * 2.2)
            x: m ? Math.max(0, Math.min(barra.width - width, barra.width * m.ms / transporte.dur - width / 2)) : 0
            y: -height - tema.hueco * 0.5
            z: 6
            radius: tema.radio
            color: tema.fondo
            border.color: tema.seleccion
            // Lo que el campo no usa —una flecha en la punta— tampoco pasa.
            Keys.onPressed: function (e) { e.accepted = true }
            onVisibleChanged: if (visible) { nombre.text = transporte.rep.nombreMarca(transporte.nombrando); nombre.forceActiveFocus(); nombre.selectAll() }
            TextInput {
                id: nombre
                anchors.fill: parent
                anchors.leftMargin: tema.hueco
                anchors.rightMargin: tema.hueco
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                maximumLength: 120
                color: tema.texto
                selectionColor: tema.seleccion
                selectedTextColor: tema.fondo
                font.pixelSize: tema.fuente
                function acabar(guardar) {
                    const i = transporte.nombrando
                    if (i < 0) return
                    transporte.nombrando = -1
                    // Si no, devolver las teclas al visor las trae otra vez aquí:
                    // es el último que las tuvo dentro de él.
                    focus = false
                    const m = transporte.marcas[i]
                    // El nombre de serie no se guarda: así las partes se
                    // vuelven a contar solas al poner otra en medio.
                    const t = text.trim() === transporte.rep.nombreDeSerie(i) ? "" : text.trim()
                    if (guardar && m && t !== (m.name || "")) transporte.rep.cambiarMarca(i, m.ms, t)
                    else if (!guardar && transporte.estrenando) transporte.rep.quitarMarca(i)
                    transporte.estrenando = false
                    transporte.soltarTeclas()
                }
                onAccepted: acabar(true)
                onActiveFocusChanged: if (!activeFocus) acabar(true)
                Keys.onEscapePressed: acabar(false)
                // El campo suelta Intro después de aceptarlo, y el visor lo
                // tomaría por suyo.
                Keys.onReturnPressed: acabar(true)
                Keys.onEnterPressed: acabar(true)
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: nombre.text.length === 0
                    text: qsTr("nombre de esta parte")
                    color: tema.textoTenue
                    font.pixelSize: tema.fuente
                }
            }
        }

        Punto { id: puntoA; esB: false }
        Punto { id: puntoB; esB: true }
        /// El asa que se está arrastrando, o null.
        readonly property Item enMano: puntoA.agarrada ? puntoA : puntoB.agarrada ? puntoB : null

        // Qué pasa si se suelta ahora, encima del asa despegada.
        Rectangle {
            visible: barra.enMano !== null && barra.enMano.fuera
            width: quitarTexto.implicitWidth + tema.hueco * 1.4
            height: quitarTexto.implicitHeight + tema.hueco * 0.7
            x: barra.enMano ? Math.max(0, Math.min(barra.width - width, barra.enMano.x + barra.enMano.width / 2 - width / 2)) : 0
            y: barra.enMano ? barra.enMano.y - height - tema.hueco * 0.5 : 0
            z: 4
            radius: tema.radio
            color: tema.fondo
            border.color: tema.borde
            Text {
                id: quitarTexto
                anchors.centerIn: parent
                text: qsTr("suelta para quitar %1").arg(barra.enMano ? barra.enMano.letra : "")
                color: tema.texto
                font.pixelSize: tema.fuente * 0.9
            }
        }

        // La vista previa: el tiempo exacto, y en un vídeo el fotograma de la
        // tira más cercano. Recortar de la tira no decodifica nada mientras
        // el ratón se mueve: la imagen entera ya está cargada.
        Rectangle {
            id: previa
            visible: transporte.dur > 0 && (barra.enMano ? !barra.enMano.fuera : barraRaton.containsMouse)
            /// Qué momento se enseña: el del asa que se arrastra o el del ratón.
            readonly property real sobre: barra.enMano ? barra.enMano.ms / transporte.dur : barraRaton.sobre
            readonly property var t: transporte.hayRep ? transporte.rep.tira : ({})
            readonly property bool conFoto: transporte.esVideo && t.ok === true && tiraImagen.status === Image.Ready
            readonly property real fotoAncho: conFoto ? tiraImagen.sourceSize.width / t.columnas : 0
            readonly property real fotoAlto: conFoto ? tiraImagen.sourceSize.height / t.filas : 0
            readonly property real segundos: sobre * transporte.dur / 1000
            readonly property int indice: conFoto ? Math.min(t.n - 1, Math.floor(segundos / t.cadaS)) : 0

            width: Math.max(hora.implicitWidth + tema.hueco * 2, conFoto ? fotoAncho + 4 : 0)
            height: (conFoto ? fotoAlto + 4 : 0) + hora.implicitHeight + tema.hueco / 2
            x: Math.max(0, Math.min(barra.width - width, sobre * barra.width - width / 2))
            y: -height - tema.hueco / 2
            radius: tema.radio
            color: tema.fondo
            border.color: tema.borde

            Item {
                x: 2; y: 2
                width: previa.fotoAncho
                height: previa.fotoAlto
                clip: true
                visible: previa.conFoto
                Image {
                    id: tiraImagen
                    source: previa.t.ok === true ? derivados.url(previa.t.ruta) : ""
                    asynchronous: true
                    cache: true
                    x: -(previa.indice % Math.max(1, previa.t.columnas || 1)) * previa.fotoAncho
                    y: -Math.floor(previa.indice / Math.max(1, previa.t.columnas || 1)) * previa.fotoAlto
                }
            }
            Text {
                id: hora
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: tema.hueco / 4
                readonly property int parte: transporte.hayRep ? transporte.rep.parteEn(previa.sobre * transporte.dur) : -1
                text: (parte >= 0 && !transporte.compacto ? transporte.rep.nombreMarca(parte) + "  ·  " : "") + Textos.tiempoFino(previa.segundos)
                textFormat: Text.PlainText
                color: tema.texto
                font.pixelSize: tema.fuente * 0.9
            }
        }
    }

    // ------------------------------------------------------------- los botones
    Item {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        anchors.leftMargin: transporte.orilla
        anchors.rightMargin: transporte.orilla
        anchors.bottomMargin: transporte.deCristal ? tema.hueco * 1.1 : tema.hueco / 2
        height: transporte.fila

        Row {
            id: izquierda
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: tema.hueco / 2

            Boton {
                texto: "−10 s"
                pista: transporte.marcas.length > 0 ? qsTr("10 segundos atrás") : qsTr("10 segundos atrás (Mayús+←)")
                visible: !transporte.compacto
                onPulsado: transporte.rep.saltar(-10)
            }
            Boton {
                visible: !transporte.compacto
                // Un fotograma atrás. En el sonido no hay fotogramas: una décima.
                texto: transporte.esVideo ? "‹ 1" : "‹ " + Textos.decimal(0.1) + " s"
                pista: transporte.esVideo ? qsTr("un fotograma atrás (,)") : qsTr("una décima atrás (,)")
                onPulsado: transporte.esVideo ? transporte.rep.paso(-1) : transporte.rep.irA(transporte.pos - 100)
            }
            Boton {
                dibujo: dibujoReproducir
                principal: true
                pista: transporte.hayRep && transporte.rep.enMarcha ? qsTr("pausa (Espacio)")
                                                                    : qsTr("reproducir (Espacio)")
                onPulsado: transporte.rep.alternar()
            }
            Boton {
                visible: !transporte.compacto
                texto: transporte.esVideo ? "1 ›" : Textos.decimal(0.1) + " s ›"
                pista: transporte.esVideo ? qsTr("un fotograma adelante (.)") : qsTr("una décima adelante (.)")
                onPulsado: transporte.esVideo ? transporte.rep.paso(1) : transporte.rep.irA(transporte.pos + 100)
            }
            Boton {
                visible: !transporte.compacto
                texto: "+10 s"
                pista: transporte.marcas.length > 0 ? qsTr("10 segundos adelante") : qsTr("10 segundos adelante (Mayús+→)")
                onPulsado: transporte.rep.saltar(10)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: tema.hueco / 2
                text: Textos.tiempoFino(transporte.pos / 1000) + "  /  "
                      + Textos.tiempoFino(transporte.dur / 1000)
                color: transporte.deCristal ? tema.texto : tema.textoTenue
                font.pixelSize: tema.fuente * 0.95
                font.family: "monospace"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: tema.hueco
                readonly property int parte: transporte.hayRep && !transporte.compacto ? transporte.rep.parteEn(transporte.pos) : -1
                visible: parte >= 0 && transporte.width > tema.fuente * 88
                width: Math.min(implicitWidth, tema.fuente * 14)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: visible ? transporte.rep.nombreMarca(parte) : ""
                color: tema.texto
                font.pixelSize: tema.fuente * 0.95
            }
            // En el panel, el sonido sí: es lo que más se cambia ahí, y el
            // resto de la fila no cabe.
            Boton {
                visible: transporte.compacto && transporte.esVideo
                discreto: true
                dibujo: dibujoSonido
                pista: transporte.hayRep && transporte.rep.silencio ? qsTr("con sonido") : qsTr("silencio")
                onPulsado: transporte.rep.silencio = !transporte.rep.silencio
            }
            BarraVolumen { rep: transporte.rep; height: transporte.fila;
                visible: transporte.compacto && transporte.esVideo
                width: tema.fuente * 4.5
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: tema.hueco / 2
            visible: !transporte.compacto

            // La velocidad: clic sube un escalón, clic derecho o rueda abajo
            // lo baja. Es un número que se lee, no un menú que se abre.
            Boton {
                id: botonVelocidad
                readonly property real v: transporte.hayRep ? transporte.rep.velocidad : 1
                texto: Textos.decimal(v) + "×"
                activo: v !== 1
                pista: qsTr("velocidad: clic sube, clic derecho baja, rueda ([ y ])")
                onPulsado: transporte.rep.cambiarVelocidad(1)
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton | Qt.MiddleButton
                    onClicked: function (e) {
                        if (e.button === Qt.MiddleButton) transporte.rep.velocidad = 1
                        else transporte.rep.cambiarVelocidad(-1)
                    }
                    onWheel: function (r) { transporte.rep.cambiarVelocidad(r.angleDelta.y > 0 ? 1 : -1) }
                }
            }

            Item { width: tema.hueco / 2; height: 1 }

            Boton {
                icono: "marca"
                visible: transporte.hayRep && transporte.rep.puedeMarcar
                pista: transporte.marcas.length > 0 ? qsTr("marcar aquí otra parte (K); Mayús+← y Mayús+→ van de una a otra")
                                                    : qsTr("marcar aquí el principio de una parte (K)")
                onPulsado: transporte.rep.ponerMarca()
            }
            Boton {
                texto: "A"
                pista: activo ? qsTr("quitar el principio del tramo (I)") : qsTr("principio del tramo que se repite (I)")
                activo: transporte.hayRep && transporte.rep.puntoA >= 0
                onPulsado: transporte.rep.marcar("a")
            }
            Boton {
                texto: "B"
                pista: activo ? qsTr("quitar el final del tramo (O)") : qsTr("final del tramo que se repite (O)")
                activo: transporte.hayRep && transporte.rep.puntoB >= 0
                onPulsado: transporte.rep.marcar("b")
            }
            Boton {
                texto: qsTr("quitar")
                pista: qsTr("quitar el tramo (X)")
                visible: transporte.hayRep && (transporte.rep.puntoA >= 0 || transporte.rep.puntoB >= 0)
                onPulsado: transporte.rep.quitarTramo()
            }
            Boton {
                texto: qsTr("bucle")
                pista: qsTr("volver a empezar al terminar (L)")
                activo: transporte.hayRep && transporte.rep.bucle
                onPulsado: transporte.rep.bucle = !transporte.rep.bucle
            }

            Item { width: tema.hueco / 2; height: 1 }

            Boton {
                dibujo: dibujoSonido
                pista: transporte.hayRep && transporte.rep.silencio ? qsTr("con sonido (M)") : qsTr("silencio (M)")
                onPulsado: transporte.rep.silencio = !transporte.rep.silencio
            }
            BarraVolumen { rep: transporte.rep; height: transporte.fila; width: tema.fuente * 6 }

            Item { width: tema.hueco / 2; height: 1 }

            BotonIcono {
                visible: transporte.esVideo
                icono: "girarIzq"
                pista: qsTr("girar a la izquierda (Mayús+R)")
                onPulsado: transporte.rep.girar(-1)
            }
            BotonIcono {
                visible: transporte.esVideo
                icono: "girarDer"
                pista: qsTr("girar a la derecha (R)")
                onPulsado: transporte.rep.girar(1)
            }
            BotonIcono {
                visible: transporte.esVideo
                icono: "voltear"
                activo: transporte.hayRep && Vista.enEspejo(transporte.rep.giro)
                pista: qsTr("voltear en horizontal (Mayús+H)")
                onPulsado: transporte.rep.pedirVoltear()
            }
            Boton {
                icono: "pantalla"
                activo: transporte.hayRep && transporte.rep.enPantallaCompleta
                pista: transporte.hayRep && transporte.rep.enPantallaCompleta
                       ? qsTr("salir de pantalla completa (F o Esc)")
                       : qsTr("pantalla completa (F o doble clic)")
                onPulsado: transporte.rep.pedirPantallaCompleta()
            }
        }
    }
}
