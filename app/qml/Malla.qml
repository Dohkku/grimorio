// La malla.
//
// Un Flickable con la disposición calculada en C++ y un anillo de ranuras que
// se reasignan al desplazarse. No es GridView porque GridView solo hace celdas
// iguales, y las filas justificadas son la mitad de por qué una galería de
// referencias se mira a gusto.
import QtQuick
import "textos.js" as Textos

Flickable {
    id: malla

    contentWidth: width
    contentHeight: Math.max(height, disposicion.alturaTotal)
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    focus: true
    maximumFlickVelocity: 6000
    flickDeceleration: 3500

    // Tres cuartos de pantalla de precarga a cada lado, que es lo que midió el
    // spike: con menos, un desplazamiento rápido enseña celdas vacías; con más,
    // se decodifica trabajo que nunca se ve.
    function actualizar() {
        const margen = height * 0.75
        disposicion.mirar(contentY - margen, contentY + height + margen)
        pedirReparto()
    }

    // La rueda, toda en un solo manejador y aceptando cualquier dispositivo y
    // cualquier tecla apretada: con dos (uno con Ctrl y otro sin nada) y los
    // dispositivos por defecto, en Wayland la rueda del ratón no llegaba a
    // ninguno y la malla rodaba con el Flickable de serie, sin el paso a mano
    // ni la aceleración. (Visto en su PC: GNOME en Wayland presenta el ratón
    // como «touchpad», con muescas de 120 y sin fases.)
    //
    // Ctrl y la rueda, el tamaño de las miniaturas. Ctrl y ± es el de la
    // interfaz entera, como en un navegador. Se cuenta por muescas: un panel
    // táctil manda la rueda a trocitos, y cada trocito un paso sería un salto
    // de golpe hasta el tope.
    //
    // La rueda sola, a mano. El Flickable de Qt convierte cada muesca en un
    // lanzamiento con inercia, y las muescas seguidas se suman: se daba un poco
    // y la malla seguía resbalando mucho más allá, que mareaba. Aquí cada
    // muesca mueve lo mismo —unas tres líneas—, se desliza y para donde tiene
    // que parar. Un panel táctil manda píxeles y esos se siguen uno a uno, sin
    // animación: el dedo ya es la animación.
    WheelHandler {
        id: rueda
        target: null
        acceptedDevices: PointerDevice.AllDevices
        acceptedModifiers: Qt.KeyboardModifierMask
        property real acumulado: 0
        onWheel: function (e) {
            if (e.modifiers & Qt.ControlModifier) {
                acumulado += e.angleDelta.y
                while (Math.abs(acumulado) >= 120) {
                    ventana.pasoCelda(acumulado > 0 ? 1 : -1)
                    acumulado -= acumulado > 0 ? 120 : -120
                }
                return
            }
            malla.rodar(e)
        }
    }

    NumberAnimation {
        id: deslizar
        target: malla
        property: "contentY"
        duration: 120
        easing.type: Easing.OutCubic
    }

    /// Alguien ha rodado la galería, con la rueda, el panel táctil o el dedo.
    /// No se avisa al mover `contentY` por programa: buscar también la mueve.
    signal rodada()

    function rodar(e) {
        if (contentHeight > height) rodada()
        const tope = Math.max(0, contentHeight - height)
        // Un panel táctil manda la rueda por fases (empieza, sigue, acaba) y
        // en píxeles: esos se siguen uno a uno, sin animar ni acelerar, que el
        // dedo ya es la animación. Una rueda de ratón no tiene fases, aunque
        // en Wayland también traiga píxeles o venga a trocitos (las ruedas de
        // alta resolución): antes eso iba por el camino del panel táctil y la
        // rueda no aceleraba nunca.
        if (e.phase !== Qt.NoScrollPhase && e.pixelDelta.y !== 0) {
            deslizar.stop()
            contentY = Math.max(0, Math.min(tope, contentY - e.pixelDelta.y))
            return
        }
        const dy = e.angleDelta.y !== 0 ? e.angleDelta.y : e.pixelDelta.y * 8
        if (dy === 0) return
        // Desde donde iba a parar, no desde donde está: tres muescas seguidas
        // son tres pasos, no uno y pico.
        const desde = deslizar.running ? deslizar.to : contentY
        // El paso de una muesca, más corto que una línea de celdas: ratones que
        // mandan muescas muy seguidas ya corren solos sin acelerar, y con 2,5
        // las primeras vueltas iban notablemente más deprisa que antes.
        const paso = Qt.styleHints.wheelScrollLines * tema.fuente * 1.3 * acelerar(dy)
        const hasta = Math.max(0, Math.min(tope, desde - dy / 120 * paso))
        deslizar.stop()
        // Con la racha larga el viaje también: si no, cada muesca llega antes
        // de que acabe la anterior y el movimiento va a tirones.
        deslizar.duration = multiplicador > 2 ? 200 : 120
        deslizar.from = contentY
        deslizar.to = hasta
        deslizar.start()
    }

    // La rueda acelera: girar seguido en el mismo sentido va sumando
    // velocidad, y basta con parar un momento o cambiar de sentido para volver
    // al paso de siempre. Una muesca suelta sigue moviendo lo justo para
    // afinar; girar la rueda con ganas cruza una carpeta grande sin tener que
    // ir a la barra. La racha se cuenta en muescas (120 de `angleDelta`) y no
    // en avisos: una rueda de alta resolución manda varios por muesca.
    property real racha: 0
    property int sentidoRacha: 0
    property double ultimaMuesca: 0
    /// Lo que multiplica ahora mismo el paso de la rueda, para el indicador.
    property real multiplicador: 1
    /// Cuándo empezó la racha en marcha.
    property double inicioRacha: 0
    function acelerar(dy) {
        const ahora = Date.now()
        const sentido = dy > 0 ? 1 : -1
        if (sentido === sentidoRacha && ahora - ultimaMuesca < 260) {
            racha += Math.abs(dy) / 120
        } else {
            racha = 0
            inicioRacha = ahora
        }
        sentidoRacha = sentido
        ultimaMuesca = ahora
        // Por tiempo girando, no por muescas: hay ratones que mandan una cada
        // 15 ms al girar con ganas, y contando muescas se plantaban en 8× en
        // un quinto de segundo. Así, el primer medio segundo va al paso de
        // siempre (afinar no cambia), y desde ahí sube poco a poco hasta 8× a
        // los tres segundos de girar sin parar. Y hacen falta unas cuantas
        // muescas: dos sueltas dentro del tiempo no son una racha.
        const t = (ahora - inicioRacha - 500) / 2500
        multiplicador = racha < 4 || t <= 0 ? 1 : Math.min(8, 1 + Math.pow(Math.min(1, t), 1.6) * 7)
        indicadorRueda.avivar()
        return multiplicador
    }

    // Se ve cuánto va acelerando: una guía a la derecha con la posición en la
    // carpeta, que se ensancha y se enciende con la velocidad, y el «×3» a su
    // lado. Se apaga sola al dejar la rueda.
    Item {
        id: indicadorRueda
        z: 30
        x: malla.width - width - Math.round(tema.hueco * 0.4)
        y: malla.contentY + tema.hueco
        width: Math.round(tema.fuente * 5)
        height: malla.height - tema.hueco * 2
        opacity: 0
        visible: opacity > 0 && malla.contentHeight > malla.height
        readonly property real fuerza: Math.min(1, (malla.multiplicador - 1) / 4)

        function avivar() {
            apagar.stop()
            opacity = 1
            apagar.start()
        }
        SequentialAnimation {
            id: apagar
            PauseAnimation { duration: 500 }
            NumberAnimation { target: indicadorRueda; property: "opacity"; to: 0; duration: 350 }
        }

        // La guía.
        Rectangle {
            id: guia
            anchors.right: parent.right
            width: Math.round(3 + indicadorRueda.fuerza * 4)
            height: parent.height
            radius: width / 2
            color: tema.borde
            opacity: 0.8
            Behavior on width { NumberAnimation { duration: 120 * tema.ritmo } }
            // Dónde se está.
            Rectangle {
                width: parent.width
                radius: width / 2
                height: Math.max(tema.fuente * 2, parent.height * malla.height / Math.max(1, malla.contentHeight))
                y: (parent.height - height) * (malla.contentY / Math.max(1, malla.contentHeight - malla.height))
                color: indicadorRueda.fuerza > 0 ? tema.seleccion : tema.textoTenue
            }
        }

        // El multiplicador, solo cuando ya acelera.
        Rectangle {
            anchors.right: guia.left
            anchors.rightMargin: Math.round(tema.hueco * 0.5)
            anchors.verticalCenter: parent.verticalCenter
            visible: malla.multiplicador >= 1.5
            width: rotuloRueda.implicitWidth + tema.hueco * 1.2
            height: rotuloRueda.implicitHeight + tema.hueco * 0.6
            radius: height / 2
            color: tema.panel
            border.color: tema.seleccion
            scale: 1 + indicadorRueda.fuerza * 0.25
            Behavior on scale { NumberAnimation { duration: 120 * tema.ritmo } }
            Text {
                id: rotuloRueda
                anchors.centerIn: parent
                text: (malla.sentidoRacha > 0 ? "↑ " : "↓ ") + "×" + Math.round(malla.multiplicador)
                color: tema.seleccion
                font.pixelSize: tema.fuente * 0.95
                font.weight: Font.DemiBold
            }
        }
    }

    onMovementStarted: { deslizar.stop(); rodada() }

    /// Qué vídeo se mueve y dónde: `{indice, x, y, ancho, alto}`, o nada.
    ///
    /// Uno. Hubo un modo que movía todos los que se veían y se quitó midiendo:
    /// cada vídeo en marcha es una tubería de decodificación entera, y cinco
    /// costaban 0,88 GB y un tercio de un núcleo contra los 0,19 GB del
    /// programa sin vídeo.
    property var videoEncima: undefined


    // El reparto se pide, no se hace en el acto.
    //
    // Al desplazarse cambia en cada fotograma, y cambiar la fuente sesenta
    // veces por segundo no reproduce nada: solo tira tuberías de decodificación
    // a medio montar. Y al pasar el ratón por encima de una fila entera, sin
    // espera, cada celda por la que se pasa de largo arrancaría su vídeo.
    Timer {
        id: espera
        interval: 180
        // Con un menú desplegándose, no: arrancar o soltar un vídeo lo cortaba.
        onTriggered: ventana.menuDesplegado ? restart() : malla.repartirVideos()
    }

    // Mientras la malla se mueve, la cuenta se aplaza —cada reasignación tira
    // una tubería de decodificación a medio montar—. Parada, el reparto llega
    // como muy tarde a los 180 ms de la primera petición, no de la última: al
    // arrancar, la geometría se asienta en varias pasadas y con `restart` en
    // todas el primer vídeo tardaba tres segundos en moverse.
    function pedirReparto() {
        if (malla.moving) espera.restart()
        else if (!espera.running) espera.start()
    }

    // Con el visor abierto, ninguno. La malla sigue debajo y el ratón sigue
    // pasando por encima de sus celdas, así que el vídeo de la celda que
    // quedaba bajo el cursor arrancaba detrás del visor y sonaba con él: el
    // mismo vídeo dos veces, uno al abrirlo y otro al mover el ratón.
    function repartirVideos() {
        videos.sitio = ajustes.videoAlPasar && !ventana.visorAbierto ? videoEncima : undefined
    }

    Connections {
        target: ventana
        function onVisorAbiertoChanged() { malla.repartirVideos() }
    }

    /// El vídeo no arranca al pasar sino al quedarse: cruzando la galería, cada
    /// celda del camino se ponía en marcha y el ojo se iba detrás.
    property var candidato: undefined
    Timer {
        id: quedarse
        interval: 700
        onTriggered: {
            malla.videoEncima = malla.candidato
            malla.pedirReparto()
        }
    }
    function marcarPasada(dentro, indice, x, y, ancho, alto) {
        if (dentro) {
            candidato = { "indice": indice, "x": x, "y": y,
                          "ancho": ancho, "alto": alto }
            quedarse.restart()
        } else if (candidato !== undefined && candidato.indice === indice) {
            quedarse.stop()
            candidato = undefined
            videoEncima = undefined
            pedirReparto()
        }
    }

    // ----------------------------------------------------------- insignias
    //
    // Cuánto dura un vídeo, de qué es un documento. Antes estaba en cada celda
    // a todas horas; ahora sale al quedarse encima y aguanta un momento al
    // salir, para poder leerla sin dejar el ratón clavado.
    //
    // Son dos para toda la malla, por encima de los vídeos: una para la celda
    // de ahora y otra que se va despidiendo de la anterior.
    property int turno: 0
    property var pedida: undefined
    // Las celdas que solo se cruzan no piden sitio: si no, le quitaban el suyo
    // a la que se estaba despidiendo.
    Timer {
        id: esperaInsignia
        interval: 220
        onTriggered: {
            malla.turno = 1 - malla.turno
            insignias.itemAt(malla.turno).llegar(malla.pedida)
        }
    }
    function insignia(dentro, indice, familia, x, y, ancho, alto) {
        if (dentro) {
            pedida = { indice: indice, familia: familia, x: x + ancho, y: y + alto, alto: alto }
            esperaInsignia.restart()
        } else {
            if (pedida !== undefined && pedida.indice === indice) esperaInsignia.stop()
            for (let k = 0; k < insignias.count; k++)
                if (insignias.itemAt(k).indice === indice) insignias.itemAt(k).salir()
        }
    }
    // Rodando, la celda de debajo del ratón es otra sin que nadie haya salido.
    onRodada: { esperaInsignia.stop(); for (let k = 0; k < insignias.count; k++) insignias.itemAt(k).salir() }
    function quitarInsignias() {
        esperaInsignia.stop()
        for (let k = 0; k < insignias.count; k++) insignias.itemAt(k).quitar()
    }

    Connections {
        target: ajustes
        function onCambio() { malla.repartirVideos() }
    }

    // Otra consulta: lo que había repartido ya no vale, y hay que soltarlo en
    // el acto.
    //
    // El reparto lleva índices, y un índice de la vista de antes apunta en la
    // nueva a otra cosa. Muchas veces a una foto —el reproductor la decodifica
    // como un vídeo de un solo fotograma y la pinta donde estaba el vídeo
    // viejo, con el tamaño del vídeo viejo—: eso es el cuadro que aparecía
    // flotando fuera de su sitio al entrar en una carpeta. Y el vídeo bueno de
    // la carpeta no arrancaba hasta que el reparto se rehacía.
    //
    // Vaciarlo aquí también apaga el que estuviera sonando: la vista que lo
    // enseñaba ya no está.
    Connections {
        target: modelo
        function onModelReset() {
            quedarse.stop()
            videos.sitio = undefined
            malla.candidato = undefined
            malla.videoEncima = undefined
            malla.quitarInsignias()
            malla.pedirReparto()
        }
    }

    function llevarHasta(i) {
        deslizar.stop()
        const y = disposicion.yDe(i)
        const h = disposicion.altoDe(i)
        if (y < contentY) contentY = Math.max(0, y - tema.hueco)
        else if (y + h > contentY + height)
            contentY = Math.min(contentHeight - height, y + h - height + tema.hueco)
    }

    onWidthChanged: disposicion.ancho = width
    onContentYChanged: actualizar()
    onMovingChanged: pedirReparto()
    onHeightChanged: actualizar()
    Component.onCompleted: disposicion.ancho = width

    Connections {
        target: disposicion
        function onGeometriaCambio() {
            malla.quitarInsignias()
            malla.actualizar()
            malla.situarFoco()
        }
    }

    // --------------------------------------------------------------- el foco

    /// Dónde está ahora mismo lo que enseña el panel de detalle, o `undefined`.
    property var focoSitio: undefined
    /// Para poner el anillo en su sitio de golpe la primera vez, en vez de
    /// hacerlo cruzar la malla desde la esquina.
    property bool focoSinViaje: true

    /// Pone el anillo donde estaba la celda al pincharla, sin viaje: ese es el
    /// punto de partida del que sale cuando la malla se rehace.
    function sembrarFoco(x, y, ancho, alto) {
        ultimoFoco = 0
        latido.restart()
        focoSinViaje = true
        focoSitio = { "x": x, "y": y, "ancho": ancho, "alto": alto }
        focoSinViaje = false
    }

    /// Cuándo se movió el foco por última vez, para saber si vienen seguidos.
    property double ultimoFoco: 0

    function situarFoco() {
        // Con las teclas apretadas seguidas, el anillo salta en vez de viajar.
        //
        // El viaje y el brillo están para no perderle la pista a un salto, y
        // eso solo tiene sentido cuando hay un salto que mirar. Yendo deprisa
        // no se mira ninguno —se mira el final del camino— y en cambio se
        // pagan: cada uno repinta las tres bandas del halo sesenta veces por
        // segundo durante medio segundo, y con una tecla cada sesenta
        // milisegundos eso no para nunca. Medido paseando con las flechas:
        // 262 ms por tecla con el anillo, 175 ms sin él.
        const ahora = Date.now()
        const seguido = ahora - ultimoFoco < 250
        ultimoFoco = ahora

        const habia = focoSitio !== undefined
        const s = modelo.actual >= 0 ? disposicion.sitioDe(modelo.actual) : undefined
        focoSinViaje = !habia || seguido
        focoSitio = (s !== undefined && s.alto !== undefined) ? s : undefined
        focoSinViaje = false
        if (!seguido) latido.restart()
    }

    Connections {
        target: modelo
        function onActualCambio() { malla.situarFoco() }
    }

    // Un clic en el hueco entre celdas deselecciona: es lo que espera cualquiera
    // que venga de un explorador de archivos. Y también devuelve el foco, que
    // el hueco es malla igual que las celdas.
    MouseArea {
        anchors.fill: parent
        z: -1
        onClicked: {
            malla.forceActiveFocus()
            modelo.limpiarSeleccion()
        }
    }

    Repeater {
        model: disposicion
        delegate: Celda {
            onElegida: function (cx, cy, cancho, calto) {
                // Tocar la malla se lleva el foco de vuelta. Pinchar una
                // carpeta o escribir en el buscador se lo lleva —tiene que
                // llevárselo—, y sin esto las flechas se quedaban hablándole al
                // panel el resto de la sesión: se elegía una foto con el ratón
                // y moverse con el teclado no hacía nada.
                malla.forceActiveFocus()
                malla.sembrarFoco(cx, cy, cancho, calto)
            }
            onPasada: function (dentro, indice, cx, cy, cancho, calto) {
                // Sin miniatura, la celda ya dice qué es; en lista hay columnas.
                if (familia !== Textos.IMAGEN && !sinDibujo && !enLista)
                    malla.insignia(dentro, indice, familia, cx, cy, cancho, calto)
                // En lista no: la fila es casi toda texto, y el vídeo salía
                // flotando en medio.
                if (familia === Textos.VIDEO && !censurado && !enLista)
                    malla.marcarPasada(dentro, indice, cx, cy, cancho, calto)
            }
        }
    }

    // Después del `Repeater`: los vídeos van por encima de las celdas.
    MallaVideos {
        id: videos
        anchors.fill: parent
    }

    Repeater {
        id: insignias
        model: 2
        delegate: Rectangle {
            id: insignia
            property int indice: -1
            property bool puesta: false
            property real cx: 0
            property real cy: 0

            function llegar(p) {
                despedida.stop()
                indice = p.indice
                cx = p.x
                cy = p.y
                rotulo.text = p.alto > tema.fuente * 3
                    ? Textos.insignia(p.familia, modelo.extDe(p.indice), modelo.duracionDe(p.indice)) : ""
                puesta = true
            }
            function salir() { if (puesta) despedida.restart() }
            function quitar() {
                despedida.stop()
                puesta = false
                indice = -1
            }
            Timer { id: despedida; interval: 1400; onTriggered: insignia.quitar() }

            z: 5
            x: cx - width - Math.round(tema.hueco * 0.5)
            y: cy - height - Math.round(tema.hueco * 0.5)
            width: rotulo.implicitWidth + tema.hueco * 0.8
            height: rotulo.implicitHeight + tema.hueco * 0.3
            radius: height / 2
            color: tema.fondo
            opacity: puesta && rotulo.text.length > 0 ? 0.82 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 160 * tema.ritmo } }
            Text {
                id: rotulo
                anchors.centerIn: parent
                color: tema.texto
                font.pixelSize: tema.fuente * 0.8
            }
        }
    }

    // El anillo del foco, por encima de todo, incluidos los vídeos.
    //
    // Elegir algo abre el panel de detalle, y abrirlo estrecha la malla: la
    // fila entera se rehace y lo que se acaba de elegir cambia de sitio, a
    // veces de fila. Con el borde de la propia celda y nada más hay que volver
    // a buscarlo con los ojos. Este anillo va aparte de las celdas y se desliza
    // hasta el sitio nuevo, así que se sigue mirando y no hay que buscarlo.
    //
    // Uno solo para toda la malla, no uno por celda: preguntar en cada una de
    // las trescientas ochenta y cuatro si es ella la elegida son trescientas
    // ochenta y cuatro ataduras a `modelo.actual`, y esto pinta lo mismo con un
    // nodo. Es la misma razón por la que los vídeos van aquí arriba y no dentro.
    Item {
        id: foco
        // Sin nada elegido, sin anillo: `modelo.actual` se queda donde estaba
        // para que las flechas sigan desde ahí, pero eso no es una elección, y
        // con el anillo puesto parecía que deseleccionar no hacía nada.
        visible: malla.focoSitio !== undefined && modelo.elegidos > 0 && !disposicion.reordenando
        x: malla.focoSitio !== undefined ? malla.focoSitio.x : 0
        y: malla.focoSitio !== undefined ? malla.focoSitio.y : 0
        width: malla.focoSitio !== undefined ? malla.focoSitio.ancho : 0
        height: malla.focoSitio !== undefined ? malla.focoSitio.alto : 0

        readonly property int grosor: Math.max(2, Math.round(tema.fuente * 0.25))
        readonly property int aire: Math.max(2, Math.round(tema.fuente * 0.35))
        /// El golpe de luz mientras se mueve, que es lo que engancha el ojo.
        property real pulso: 0

        // El viaje es lo que hace el trabajo: se ve **ir**, no aparecer en otro
        // sitio. Corto, que esto acompaña a un cambio de sitio, no lo anuncia.
        Behavior on x { enabled: !malla.focoSinViaje; NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: !malla.focoSinViaje; NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutCubic } }
        Behavior on width { enabled: !malla.focoSinViaje; NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutCubic } }
        Behavior on height { enabled: !malla.focoSinViaje; NumberAnimation { duration: 180 * tema.ritmo; easing.type: Easing.OutCubic } }

        // Brilla al cambiar de sitio y se apaga solo.
        //
        // Lo enciende quien mueve el foco, no el propio movimiento: atado a
        // `onXChanged` se reiniciaba en cada fotograma del viaje, y con el
        // brillo clavado arriba las tres bandas del halo se repintaban a
        // sesenta por segundo sin parar. Paseando con las flechas eso costaba
        // 87 ms por tecla, un tercio de todo lo que costaba una tecla.

        NumberAnimation {
            id: latido
            target: foco
            property: "pulso"
            from: 0.5
            to: 0
            duration: 550 * tema.ritmo
            easing.type: Easing.OutCubic
        }

        // El halo: lo que se ve de reojo. Un anillo pegado al borde y nada más
        // se pierde contra una foto clara.
        //
        // Tres bandas y no una, cada una más ancha y más tenue, porque sin
        // módulo de efectos —el Qt de Ubuntu 24.04 no trae `QtQuick.Effects`—
        // un degradado es esto. Son tres nodos de una sola instancia, no tres
        // por celda.
        //
        // Bordes anchos y no rectángulos rellenos: relleno tiñe la foto entera
        // de cian, y lo que hay que resaltar es la foto, no taparla. Un borde
        // se dibuja hacia dentro de sus límites, así que con el margen negativo
        // justo cae **fuera** de la celda y ni la roza.
        Repeater {
            model: 3
            delegate: Rectangle {
                required property int index
                readonly property int fuera: foco.aire * (index + 1)
                anchors.fill: parent
                anchors.margins: -fuera
                radius: ventana.radioCelda + fuera
                color: "transparent"
                border.color: tema.seleccion
                border.width: fuera
                opacity: (0.34 / (index + 1)) + foco.pulso / (index + 1)
            }
        }

        // Un filo del color del fondo por fuera del anillo. Sin él, el cian
        // sobre una foto con cian dentro deja de ser un borde.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -foco.grosor
            radius: ventana.radioCelda + foco.grosor
            color: "transparent"
            border.color: tema.fondo
            border.width: foco.grosor
            opacity: 0.55
        }

        Rectangle {
            anchors.fill: parent
            radius: ventana.radioCelda
            color: "transparent"
            border.color: tema.seleccion
            border.width: foco.grosor
        }
    }

    Text {
        // Dentro del contenido pero anclado a la vista: si no, con la malla
        // vacía el mensaje se iría a la coordenada cero y quedaría fuera.
        y: malla.contentY + malla.height / 2 - height / 2
        x: malla.width / 2 - width / 2
        visible: modelo.total === 0
        width: malla.width * 0.6
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        // Tres mensajes y no uno: una papelera vacía es una buena noticia, una
        // biblioteca vacía es una invitación, y una búsqueda sin resultados es
        // lo único que merece que se repita lo que se buscó.
        text: ventana.enPapelera
              ? qsTr("la papelera está vacía")
              : (ventana.textoBusqueda.length > 0
                 ? qsTr("nada que encaje con «%1»").arg(ventana.textoBusqueda)
                 : qsTr("arrastra imágenes aquí para empezar"))
        color: tema.textoTenue
        font.pixelSize: tema.fuente * 1.1
    }

    Keys.onPressed: function (evento) {
        let destino = modelo.actual
        if (destino < 0) destino = 0
        switch (evento.key) {
        case Qt.Key_Left:  destino = Math.max(0, destino - 1); break
        case Qt.Key_Right: destino = Math.min(modelo.total - 1, destino + 1); break
        case Qt.Key_Up:    destino = disposicion.vecinoVertical(destino, -1); break
        case Qt.Key_Down:  destino = disposicion.vecinoVertical(destino, 1); break
        case Qt.Key_Home:  destino = 0; break
        case Qt.Key_End:   destino = modelo.total - 1; break
        case Qt.Key_PageDown: deslizar.stop()
            malla.contentY = Math.min(malla.contentHeight - malla.height,
                                      malla.contentY + malla.height * 0.9)
            evento.accepted = true; return
        case Qt.Key_PageUp: deslizar.stop()
            malla.contentY = Math.max(0, malla.contentY - malla.height * 0.9)
            evento.accepted = true; return
        default: return
        }
        if (evento.modifiers & Qt.ShiftModifier) modelo.elegirHasta(destino)
        else modelo.elegir(destino)
        malla.llevarHasta(destino)
        evento.accepted = true
    }
}
