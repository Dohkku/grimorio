// La ventana: barra lateral de carpetas, malla y panel de detalle.
//
// Regla del proyecto, también aquí: ni un color ni una medida escritos a mano.
// Todo sale de `tema`, que lee un JSON y se recarga al guardarlo. La prueba
// `sin_colores_a_mano` recorre este directorio y falla si aparece un hexadecimal.

import QtQuick
import QtQuick.Window
import "vista.js" as Vista
import "consulta.js" as Consulta
import "textos.js" as Textos

Window {
    id: ventana
    visible: true
    width: anchoInicial
    height: altoInicial
    color: tema.fondo
    title: nucleo.nombre.length > 0
           ? qsTr("%1 · Grimorio").arg(nucleo.nombre)
           : qsTr("Grimorio")

    property real celda: celdaInicial
    onCeldaChanged: disposicion.objetivo = celda
    property string carpetaActual: ""
    /// La línea del buscador entera, con sus filtros escritos: es lo único que
    /// decide qué se ve. Los botones de filtro y la papelera escriben aquí en
    /// vez de llevar un estado paralelo que pudiera discrepar de lo escrito.
    property string textoBusqueda: filtroInicial
    readonly property bool enPapelera: Consulta.leer(textoBusqueda, "papelera") === "si"
    property bool visorAbierto: false
    readonly property bool editorAbierto: editor.abierto
    // El visor y el editor se quedan el foco al abrirse para sus teclas. Al
    // cerrarse se ocultan con él, y el foco no volvía a ningún sitio: las
    // flechas dejaban de moverse por la galería hasta pinchar en ella.
    // Un lienzo no se mira en el visor: tiene el suyo. Se desvía aquí y no en
    // cada sitio que abre el visor, que son muchos.
    onVisorAbiertoChanged: {
        if (visorAbierto && modelo.actual >= 0 && modelo.familiaDe(modelo.actual) === Textos.LIENZO) {
            const i = modelo.actual
            visorAbierto = false
            visorLienzo.abrir(modelo.idDe(i), modelo.nombreDe(i))
            return
        }
        if (!visorAbierto && !editorAbierto && !visorLienzo.abierto) malla.forceActiveFocus()
    }
    onEditorAbiertoChanged: if (!editorAbierto && !visorAbierto) malla.forceActiveFocus()

    // ---------------------------------------------------- los espacios
    //
    // Todos salen de aquí o del tema, y cada uno tiene un porqué:
    //
    //   orillaMalla   de las fotos al filo del lienzo, **igual por los cuatro
    //                 lados**. Es el margen del tema, o lo que pida la gota de
    //                 arriba si es más: en reposo no tapa ninguna foto.
    //   aireBarra     de una barra que flota al filo del lienzo, la de arriba
    //                 y la de abajo, las dos igual.
    //   yGota         la gota en reposo, a caballo del filo del lienzo si los
    //                 paneles flotan; dentro y pegada arriba si no.
    readonly property real aireBarra: Math.max(tema.aire, Math.round(tema.fuente * 0.5))
    readonly property real yGota: tema.aire > 0 ? -Math.round(tema.aire / 2) : Math.round(tema.fuente * 0.15)
    readonly property real orillaMalla: Math.max(tema.margen, yGota + superior.altoGota + Math.round(tema.fuente * 0.15))

    /// El alto de la cabeza de la barra lateral.
    readonly property real altoBarra: Math.round(tema.fuente * 3.4)
    /// Lo que ven a través los menús y diálogos de vidrio líquido: la ventana
    /// con sus paneles, sin ellos mismos. Con el visor o el editor abiertos, lo
    /// que hay detrás de un menú son ellos: mirando a la ventana, el menú
    /// enseñaba la galería difuminada en medio de la foto.
    readonly property Item fondoCristal: editor.abierto ? editor : visorLienzo.abierto ? visorLienzo : visorAbierto ? visor : principal
    /// Lo que ven a través los vidrios de los paneles fijos: la escena sola.
    readonly property Item escenaCristal: escena
    /// Y la luz sola, que es lo que ven los paneles de los lados.
    readonly property Item luzCristal: luzDeFondo
    readonly property Item capturaEscena: capturaDeEscena

    // Las vistas fijas de la barra lateral son búsquedas como cualquier otra.
    // Escritas aquí una vez, para que la fila que las pone y la que dice cuál
    // está puesta no puedan discrepar.
    readonly property string consultaSinEtiquetar: Consulta.filtro("etiquetado", "no")
    readonly property string consultaRecientes: Consulta.filtro("fecha", "7d")

    /// La carpeta dinámica abierta, o "". Con una abierta, lo que se toque en
    /// el buscador (escribir, quitar un #, un filtro de la fila) cambia sus
    /// filtros: se crea la carpeta y se le ponen dentro, o se le cambian.
    /// Irse a otra vista la cierra sin tocarla.
    property string dinamicaActual: ""
    function dinamica(id) {
        const bs = nucleo.busquedas
        for (let i = 0; i < bs.length; i++) if (bs[i].id === id) return bs[i]
        return null
    }
    function abrirDinamica(id) {
        const b = dinamica(id)
        if (!b) return
        aplicarBusqueda(b.consulta)
        dinamicaActual = id
    }
    /// Lo que hay en el buscador pasa a ser la búsqueda de la abierta.
    function guardarEnDinamica() {
        if (dinamicaActual === "") return
        const b = dinamica(dinamicaActual)
        if (!b) { dinamicaActual = ""; return }
        const c = textoBusqueda.trim()
        if (c !== b.consulta) nucleo.cambiarBusqueda(dinamicaActual, c)
    }
    /// Crea una carpeta dinámica con los filtros de ahora (o ninguno) y la deja
    /// abierta. El id lo pone el núcleo: se reconoce al llegar la lista nueva.
    property var dinamicasAntes: null
    function crearDinamica(nombre, consulta) {
        let ids = []
        const bs = nucleo.busquedas
        for (let i = 0; i < bs.length; i++) ids.push(bs[i].id)
        dinamicasAntes = ids
        nucleo.guardarBusqueda(nombre, consulta)
    }
    Connections {
        target: nucleo
        function onBusquedasCambiaron() {
            if (!ventana.dinamicasAntes) {
                if (ventana.dinamicaActual !== "" && !ventana.dinamica(ventana.dinamicaActual))
                    ventana.dinamicaActual = ""
                return
            }
            const bs = nucleo.busquedas
            for (let i = 0; i < bs.length; i++) {
                if (ventana.dinamicasAntes.indexOf(bs[i].id) < 0) {
                    ventana.dinamicasAntes = null
                    ventana.abrirDinamica(bs[i].id)
                    ventana.enfocarBusqueda()
                    return
                }
            }
        }
    }

    /// Qué vista fija se está mirando: "todo", "sinEtiquetar", "recientes",
    /// "papelera", o "" si es una carpeta o una búsqueda cualquiera.
    readonly property string vistaFija: {
        if (enPapelera) return "papelera"
        if (carpetaActual.length > 0 || dinamicaActual.length > 0) return ""
        const t = textoBusqueda.trim()
        if (t.length === 0) return "todo"
        if (t === consultaSinEtiquetar) return "sinEtiquetar"
        if (t === consultaRecientes) return "recientes"
        return ""
    }

    /// La carpeta dinámica cuyo filtro es justo el que se ve, o "".
    readonly property string dinamicaAbierta: {
        if (carpetaActual.length > 0 || enPapelera) return ""
        if (dinamicaActual.length > 0) return dinamicaActual
        const t = textoBusqueda.trim()
        if (t.length === 0) return ""
        const bs = nucleo.busquedas
        for (let i = 0; i < bs.length; i++)
            if (bs[i].consulta === t) return bs[i].id
        return ""
    }
    /// Si lo que se ve es un filtro que se puede guardar como carpeta
    /// dinámica: hay algo escrito o algún filtro puesto, no es una vista fija
    /// ni está ya guardado. Dentro de una carpeta no, porque la carpeta no
    /// viaja en el texto y lo guardado no sería lo que se ve.
    readonly property bool hayFiltroGuardable: vistaFija === "" && carpetaActual.length === 0
                                               && dinamicaAbierta === ""
                                               && textoBusqueda.trim().length > 0

    /// El botón «guardar como carpeta»: se crea en el acto, con los filtros
    /// por nombre. Para otro nombre, doble clic en la carpeta.
    function guardarComoDinamica() {
        crearDinamica(Consulta.nombreDe(textoBusqueda), textoBusqueda.trim())
    }

    /// El rótulo de lo que se está mirando, para la barra de arriba.
    readonly property string tituloVista: {
        switch (vistaFija) {
        case "papelera": return qsTr("Papelera")
        case "sinEtiquetar": return qsTr("Sin etiquetar")
        case "recientes": return qsTr("Recientes")
        case "todo": return qsTr("Todo")
        }
        if (carpetaActual.length > 0) return nombreDeCarpeta(carpetaActual)
        const d = dinamica(dinamicaAbierta)
        if (d) return d.nombre
        return qsTr("Búsqueda")
    }

    /// La fila de filtros, plegada mientras no se pida. Con algún filtro
    /// puesto el botón lo dice, así que plegarla no esconde nada.
    property bool verFiltros: false

    /// Las columnas de la vista en lista, de izquierda a derecha después del
    /// nombre: anchos en múltiplos de la letra, para que crezcan con ella. La
    /// cabecera y las filas las leen de aquí y no pueden desalinearse.
    ///
    /// Si no caben todas y un nombre legible, sobran por este orden: antes se
    /// montaban encima del nombre y de la miniatura.
    readonly property var columnasLista: {
        let c = todasLasColumnas.slice()
        let libre = lienzo.width - orillaMalla * 2 - ladoMiniaturaLista * 1.3 - tema.fuente * 14
        const prescindibles = ["estrellas", "medidas", "fecha", "peso", "tipo"]
        for (let i = 0; i < prescindibles.length; i++) {
            if (c.reduce(function (s, o) { return s + o.ancho }, 0) <= libre) break
            c = c.filter(function (o) { return o.clave !== prescindibles[i] })
        }
        return c
    }
    readonly property var todasLasColumnas: [
        { clave: "tipo", titulo: qsTr("tipo"), ancho: tema.fuente * 5.5 },
        { clave: "medidas", titulo: qsTr("medidas"), ancho: tema.fuente * 8.5 },
        { clave: "peso", titulo: qsTr("peso"), ancho: tema.fuente * 6 },
        { clave: "estrellas", titulo: qsTr("estrellas"), ancho: tema.fuente * 6.5 },
        { clave: "fecha", titulo: qsTr("llegó"), ancho: tema.fuente * 8 }
    ]
    readonly property real ladoMiniaturaLista: Math.round(tema.fuente * 3.4)
    /// Si lo elegido cabe en la cabeza. Por debajo de esto la malla puede
    /// permitirse adornar cada celda elegida; por encima, adornar cien mil
    /// celdas no informa de nada y cuesta fotogramas. El número es el mismo que
    /// usa el puente para decidir si avisa de uno en uno.
    readonly property bool seleccionMenuda: modelo.elegidos <= 64
    /// Cuántos elementos se pueden sacar de la ventana arrastrando.
    ///
    /// Arrastrar fuera entrega los originales con su nombre, y darles nombre
    /// es un enlace en disco por elemento (`Modelo::urlConNombre`), hecho en el
    /// hilo de la interfaz porque el sistema pide la lista entera al empezar el
    /// arrastre. Con todo elegido en una biblioteca de cien mil eran cien mil
    /// enlaces seguidos y la ventana congelada, y bastaba con pasarse del borde
    /// al llevar algo a una carpeta. Por encima de esto se avisa y se ofrece
    /// exportar, que es el camino para sacar muchos.
    readonly property int maxArrastreFuera: 1000

    /// El aviso de que son demasiados para arrastrarlos fuera.
    function avisarArrastreGrande() {
        estado.avisar(qsTr("son %1: demasiados para arrastrarlos fuera (como mucho %2). "
                           + "Para sacarlos todos, usa Exportar")
                      .arg(Textos.numero(modelo.elegidos)).arg(Textos.numero(maxArrastreFuera)),
                      true)
    }

    // Qué se está arrastrando ahora mismo dentro de la ventana.
    //
    // Esto parece que sobra, porque el sitio evidente para llevarlo es el
    // `Drag.mimeData` del arrastre. Pero en un arrastre interno de Qt Quick ese
    // mapa **no llega**: quien lo recibe ve las `keys` y la fuente, y `formats`
    // vacío, así que `getDataAsString` devuelve siempre cadena vacía. Con eso,
    // la fila de destino se iluminaba al pasar por encima —la iluminación solo
    // mira las claves— y al soltar no pasaba nada, porque el identificador que
    // había que mover llegaba en blanco. Ni un elemento entraba en una carpeta
    // ni una carpeta cambiaba de sitio.
    //
    // Las `keys` siguen puestas y siguen sirviendo: son las que dicen qué zona
    // acepta qué. Lo que va aquí es la carga.
    property string arrastreCarpeta: ""
    property var arrastreIds: []
    /// De qué carpeta salen los elementos, para que soltarlos en otra los mueva
    /// en vez de dejarlos en las dos.
    property string arrastreOrigen: ""
    /// Dónde está el cursor, en la ventana, mientras se arrastra.
    property point arrastrePunto: Qt.point(0, 0)
    /// Si hay un arrastre **en marcha**. No basta con que haya carga: la carga
    /// se apunta al apretar, y apretar sin mover es un clic.
    property bool arrastrando: false

    function arrastrarCarpeta(id) {
        arrastreCarpeta = id
        arrastreIds = []
        arrastreOrigen = ""
    }

    function arrastrarElementos(ids, origen) {
        arrastreCarpeta = ""
        arrastreIds = ids
        arrastreOrigen = origen
    }

    function moverArrastre(punto) {
        arrastrePunto = punto
        arrastrando = true
    }

    /// Se llama al soltar el botón, **después** de entregar la caída: quien la
    /// recibe lee de aquí.
    function acabarArrastre() {
        arrastreCarpeta = ""
        arrastreIds = []
        arrastreOrigen = ""
        arrastrando = false
    }

    /// Si el foco está dentro de un campo de texto.
    ///
    /// Un `Shortcut` de ventana se lleva la tecla **antes** de que llegue al
    /// campo que tiene el foco, y eso convertía escribir en un campo de nombre
    /// en una ruleta: con una imagen elegida, el Intro que cerraba el nombre de
    /// una carpeta abría el visor; Esc no cancelaba, cerraba lo que hubiera
    /// abierto; Supr no borraba una letra, tiraba lo elegido a la papelera; y
    /// un «3» en un nombre le ponía tres estrellas a otra cosa.
    ///
    /// Todo atajo que compita con una tecla de escribir se apaga mientras haya
    /// un campo con el foco. Los que llevan Ctrl y no chocan con nada —buscar,
    /// etiquetar— se quedan.
    /// Con un lienzo abierto, igual: sus teclas son suyas.
    /// En el editor de filtros, lo mismo: un Supr ahí no es para la galería.
    /// Retocando un recorte, también: su Ctrl+Z y su Esc son del retoque.
    readonly property bool escribiendo: esCampoDeTexto(activeFocusItem) || visorLienzo.abierto || visor.retocando
                                       || editorFiltros.abierto

    /// Se pregunta por lo que sabe hacer y no por lo que es: `activeFocusItem`
    /// llega como `Item` pelado, y un `instanceof TextInput` contra un tipo de
    /// QML es justo lo que `qmllint` no puede comprobar.
    function esCampoDeTexto(cosa) {
        return cosa !== null && cosa !== undefined
               && typeof cosa.selectAll === "function"
               && typeof cosa.selectedText === "string"
    }

    /// Hay un menú de clic derecho o de un botón a la vista, también mientras se
    /// recoge. Lo que congela la interfaz un momento espera a que acabe.
    readonly property bool menuDesplegado: desplegable.visible

    // Los anchos de los paneles: lo que diga el tema mientras nadie los toque,
    // y lo que haya decidido quien está delante en cuanto los mueva. Los topes
    // salen del tamaño de letra, no de números redondos: con una letra grande
    // un panel de 160 px no cabe ni el nombre de una carpeta.
    readonly property real anchoLateralMin: tema.fuente * 11
    readonly property real anchoLateralMax: Math.min(width * 0.4, tema.fuente * 30)
    /// El color que tiñe la luz de ambiente en los temas de cristal: el más
    /// vivo de la paleta de lo elegido, pesando cuánto ocupa. El dominante a
    /// secas casi siempre es un gris o un negro, y una luz gris no se ve.
    /// Transparente sin elegido, con varios o con el modo seguro tapándolo.
    readonly property color colorVivo: {
        if (!tema.ambienteVivo || modelo.elegidos !== 1 || modelo.actual < 0) return "transparent"
        const f = nucleo.ficha
        if (!f || f.id !== modelo.idDe(modelo.actual) || !f.paleta || f.paleta.length === 0
                || (modelo.adultoFoco && ajustes.modoSeguro)) return "transparent"
        let mejor = null, nota = -1
        for (let i = 0; i < f.paleta.length; i++) {
            const m = f.paleta[i]
            const h = String(m.color).replace("#", "").slice(-6)
            const r = parseInt(h.substr(0, 2), 16) / 255, g = parseInt(h.substr(2, 2), 16) / 255,
                  b = parseInt(h.substr(4, 2), 16) / 255
            const max = Math.max(r, g, b), min = Math.min(r, g, b), luz = (max + min) / 2
            const sat = max === min ? 0 : (max - min) / (1 - Math.abs(2 * luz - 1))
            const n = m.peso * (0.15 + sat) * (luz > 0.12 && luz < 0.9 ? 1 : 0.2)
            if (n > nota) { nota = n; mejor = m.color }
        }
        return mejor !== null ? mejor : "transparent"
    }

    readonly property real anchoInspectorMin: tema.fuente * 14
    readonly property real anchoInspectorMax: Math.min(width * 0.5, tema.fuente * 40)
    readonly property real anchoLateral: ajustes.anchoLateral > 0
        ? Math.max(anchoLateralMin, Math.min(anchoLateralMax, ajustes.anchoLateral))
        : tema.lateral
    readonly property real anchoInspector: ajustes.anchoInspector > 0
        ? Math.max(anchoInspectorMin, Math.min(anchoInspectorMax, ajustes.anchoInspector))
        : tema.inspector

    // Mover un borde: mientras se arrastra solo se proyecta (el fantasma, más
    // abajo) y al soltar se aplica. Llevarlo más allá del mínimo, hacia el
    // filo de la ventana, pliega el panel; y desde el filo, con el panel
    // plegado, se saca otra vez.

    /// El recorrido del arrastre en marcha, o NaN si no se arrastra.
    property real arrastreLateral: NaN
    property real arrastreInspector: NaN

    /// El ancho al que se está llevando cada panel, sin topes.
    readonly property real anchoLateralPedido:
        (ajustes.verLateral ? anchoLateral : 0) + (isNaN(arrastreLateral) ? 0 : arrastreLateral)
    readonly property real anchoInspectorPedido:
        (ajustes.verInspector ? anchoInspector : 0) - (isNaN(arrastreInspector) ? 0 : arrastreInspector)

    /// Por debajo de esto, soltar pliega. Un poco más allá del mínimo: lo
    /// justo para no cerrarse por rozarlo, y lo bastante cerca para que se
    /// descubra estrechando. Estaba en la mitad del mínimo, y en la barra
    /// lateral, que es estrecha, eso era llegar casi al filo de la ventana.
    function plegaria(pedido, minimo) { return pedido < minimo * 0.85 }
    readonly property bool plegandoLateral: !isNaN(arrastreLateral) && plegaria(anchoLateralPedido, anchoLateralMin)
    readonly property bool plegandoInspector: !isNaN(arrastreInspector) && plegaria(anchoInspectorPedido, anchoInspectorMin)

    /// Cuánto lleva recogido cada panel mientras se arrastra su borde: 0, en
    /// su sitio; 1, plegado. Va y vuelve animado al pasar el punto en el que
    /// soltar lo pliega, y con él se apartan el panel y el fantasma: se ve
    /// cómo quedaría antes de soltar.
    property real recogidoLateral: plegandoLateral ? 1 : 0
    property real recogidoInspector: plegandoInspector ? 1 : 0
    Behavior on recogidoLateral { NumberAnimation { duration: 240 * tema.ritmo; easing.type: Easing.OutCubic } }
    Behavior on recogidoInspector { NumberAnimation { duration: 240 * tema.ritmo; easing.type: Easing.OutCubic } }

    function soltarLateral(total) {
        arrastreLateral = total
        const pedido = anchoLateralPedido
        arrastreLateral = NaN
        if (plegaria(pedido, anchoLateralMin)) {
            ajustes.verLateral = false
            return
        }
        ajustes.anchoLateral = Math.max(anchoLateralMin, Math.min(anchoLateralMax, pedido))
        ajustes.verLateral = true
    }
    function soltarInspector(total) {
        arrastreInspector = total
        const pedido = anchoInspectorPedido
        arrastreInspector = NaN
        if (plegaria(pedido, anchoInspectorMin)) {
            ajustes.verInspector = false
            return
        }
        ajustes.anchoInspector = Math.max(anchoInspectorMin, Math.min(anchoInspectorMax, pedido))
        ajustes.verInspector = true
    }

    // El estilo manda también sobre la disposición: cambiar el tema mueve la
    // malla entera sin recompilar nada.
    Binding { target: disposicion; property: "margen"; value: ventana.orillaMalla }
    Binding { target: disposicion; property: "hueco"; value: ventana.huecoCeldas }
    /// El aire entre celdas y sus esquinas, según «separación» en los ajustes.
    /// Sin separación las celdas van pegadas y con esquinas rectas: redondas y
    /// juntas dejaban un rombo de fondo en cada cruce.
    readonly property real huecoCeldas: ajustes.separacion === "nada" ? 0
        : ajustes.separacion === "fina" ? Math.max(1, Math.round(tema.hueco * 0.25)) : tema.hueco
    readonly property real radioCelda: ajustes.separacion === "nada" ? 0
        : ajustes.separacion === "fina" ? Math.min(tema.radio, Math.round(tema.fuente * 0.2)) : tema.radio
    // En lista, el margen de arriba ya lo pone la cabecera de las columnas.
    Binding {
        target: disposicion; property: "arriba"
        value: cabeceraLista.visible ? Math.round(tema.hueco * 0.5) - ventana.orillaMalla : 0
    }
    // El sitio del nombre bajo cada celda: una línea de letra pequeña y su aire.
    Binding { target: disposicion; property: "pie"; value: ajustes.verNombres ? Math.round(tema.fuente * 1.9) : 0 }
    Binding { target: disposicion; property: "altoLista"; value: ventana.ladoMiniaturaLista + Math.round(tema.hueco * 0.8) }
    Component.onCompleted: disposicion.objetivo = ventana.celda

    // Una sola función arma la consulta: así no hay dos sitios que puedan
    // discrepar sobre qué está enseñando la malla.
    //
    // La carpeta va en la consulta y no en el texto porque se elige señalando,
    // no escribiendo; todo lo demás sale de la línea del buscador, que el
    // núcleo entiende entera.
    function consultar() {
        var q = { "limit": 0 }
        // El orden por defecto es el de cada uno: el que se pone arrastrando,
        // y por fecha de llegada lo que nunca se ha movido —así, sin tocar
        // nada, es lo mismo que «recientes»—. Buscando palabras no: ahí manda
        // lo que mejor encaja.
        if (!Consulta.tieneTextoLibre(textoBusqueda)) q["sort"] = "manual"
        if (carpetaActual.length > 0) q["folder"] = carpetaActual
        nucleo.consultar(q, textoBusqueda)
    }

    /// El nombre de una carpeta por su id, para escribirlo en un rótulo.
    function nombreDeCarpeta(id) {
        const lista = nucleo.carpetas
        for (var i = 0; i < lista.length; i++)
            if (lista[i].id === id) return lista[i].nombre
        return ""
    }

    /// «Marca / Rótulos»: con sus madres delante.
    function rutaDeCarpeta(id) {
        const lista = nucleo.carpetas
        let v = []
        for (let vueltas = 0; id && vueltas < 40; vueltas++) {
            const c = lista.find(function (x) { return x.id === id })
            if (c === undefined) break
            v.unshift(c.nombre)
            id = c.padre
        }
        return v.join(" / ")
    }

    /// La hermana que va justo detrás de `id`, o "" si es la última.
    ///
    /// Es lo que hace falta para soltar «detrás de esta»: colocarse detrás de la
    /// última es quedarse al final, y eso se dice con la cadena vacía. La lista
    /// viene aplanada, así que entre una carpeta y su hermana siguiente están
    /// sus hijas: se saltan solas porque su padre es otro.
    function hermanaSiguiente(id) {
        const lista = nucleo.carpetas
        var padre = null
        for (var i = 0; i < lista.length; i++) {
            if (padre === null) {
                if (lista[i].id === id) padre = lista[i].padre
                continue
            }
            if (lista[i].padre === padre) return lista[i].id
        }
        return ""
    }

    /// Abre el menú de una carpeta. Con `id` vacío, el del hueco del panel: solo
    /// crear, y en la raíz.
    readonly property bool bibliotecaAbierta: menuBiblioteca.visible
    function abrirMenuBiblioteca(nombre) {
        menuBiblioteca.abrir(nombre)
    }

    function abrirMenuCarpeta(px, py, id, nombre) {
        menuCarpeta.abrir(px, py, id, nombre)
    }

    /// El mismo menú para una carpeta dinámica, con lo que tiene sentido en
    /// ella: renombrar y borrar.
    function abrirMenuDinamica(px, py, id, nombre) {
        menuCarpeta.abrir(px, py, id, nombre, true)
    }

    /// Lo que se puede hacer con lo elegido. Una sola lista para el clic
    /// derecho y para los botones del panel, así no dicen cosas distintas.
    /// La dirección http(s) de la que vino el elemento en foco, o "". Sale de
    /// la ficha, que es la del foco cuando ya ha llegado.
    function webOriginal() {
        if (modelo.actual < 0 || nucleo.ficha.id !== modelo.idDe(modelo.actual)) return ""
        const f = String(nucleo.ficha.fuente || "")
        return /^https?:\/\//i.test(f) ? f : ""
    }

    /// Abre una página web guardada donde se lee: la web original si se sabe
    /// cuál es, y si no, la copia guardada, que el navegador abre sin
    /// conexión. La dirección está en la ficha, que llega un poco después de
    /// elegir: si aún no está, se espera a ella.
    property string webPendiente: ""
    function abrirWeb(id) {
        if (nucleo.ficha.id !== id) {
            // Con el panel de detalle cerrado nadie más la pide.
            webPendiente = id
            nucleo.pedirFicha(id)
            return
        }
        webPendiente = ""
        const f = String(nucleo.ficha.fuente || "")
        if (/^https?:\/\//i.test(f)) Qt.openUrlExternally(f)
        else nucleo.abrirFuera(id)
    }
    Connections {
        target: nucleo
        function onFichaCambio() {
            if (ventana.webPendiente.length > 0 && nucleo.ficha.id === ventana.webPendiente)
                ventana.abrirWeb(ventana.webPendiente)
        }
    }

    /// Cuántas se dejan flotando de una vez: más no caben en una pantalla.
    readonly property int topeFlotantes: 16
    function flotarVarios() {
        const ids = modelo.idsElegidos()
        let l = []
        for (let k = 0; k < ids.length && l.length < topeFlotantes; k++) {
            const i = modelo.indiceDe(ids[k])
            // Un lienzo es una mesa, no algo que mirar de reojo.
            if (i < 0 || modelo.familiaDe(i) === Textos.LIENZO) continue
            l.push({ id: ids[k], url: modelo.urlDe(i), nombre: modelo.nombreDe(i), ext: modelo.extDe(i), familia: modelo.familiaDe(i),
                     giro: modelo.giroDe(i), ancho: modelo.anchoDe(i), alto: modelo.altoDe(i), desde: 0 })
        }
        flotantes.abrirVarios(l)
        if (ids.length > topeFlotantes) estado.avisar(qsTr("flotando los %1 primeros").arg(topeFlotantes))
    }

    /// Deja lo del foco en una ventana encima de las demás (Flotante.qml). Lo
    /// que se estuviera reproduciendo sigue allí por donde iba y aquí se para:
    /// si no, sonaría dos veces.
    function flotar() {
        if (!visorAbierto && modelo.elegidos > 1) { flotarVarios(); return }
        const i = modelo.actual
        if (i < 0) return
        if (modelo.familiaDe(i) === Textos.LIENZO) {
            flotantes.abrirLienzo(modelo.idDe(i), modelo.nombreDe(i))
            return
        }
        const v = visorAbierto ? visor.version : null
        const rep = visorAbierto ? visor.rep : inspector.rep
        const suena = rep && rep.enMarcha
        flotantes.abrir({
            id: v ? v.id : modelo.idDe(i),
            url: v ? nucleo.urlDeRuta(v.ruta) : modelo.urlDe(i),
            nombre: modelo.nombreDe(i),
            ext: modelo.extDe(i),
            familia: modelo.familiaDe(i),
            giro: v && v.derecha ? 0 : modelo.giroDe(i),
            ancho: v ? v.ancho : modelo.anchoDe(i),
            alto: v ? v.alto : modelo.altoDe(i),
            desde: suena ? rep.posicion : 0
        })
        if (suena) rep.alternar()
    }

    function accionesElemento() {
        const varios = modelo.elegidos > 1
        // `corto`, si lo hay, es para los botones del panel de detalle, que
        // son estrechos; el menú enseña `texto`.
        // Una página web guardada se abre fuera, en el navegador: Grimorio no
        // lleva uno dentro. Y si se sabe de qué web vino, también esa.
        const esWeb = modelo.actual >= 0 && modelo.familiaDe(modelo.actual) === Textos.WEB
        const web = webOriginal()
        let a = [
            { texto: qsTr("ver"), valor: "ver", icono: "ojo", atajo: atajos.rotulo("ver") },
            esWeb ? { texto: qsTr("abrir la copia guardada"), corto: qsTr("abrir copia"), valor: "fuera", icono: "externo" }
                  : { texto: qsTr("abrir fuera"), valor: "fuera", icono: "externo" },
            { texto: qsTr("copiar"), valor: "copiar", icono: "copiar", atajo: atajos.rotulo("copiar") },
            // Dónde está en el disco, como texto: para pegarlo en una
            // terminal, en «abrir» de otro programa o en un documento.
            { texto: varios ? qsTr("copiar las rutas") : qsTr("copiar la ruta"),
              corto: qsTr("copiar ruta"), valor: "ruta", icono: "copiar", atajo: atajos.rotulo("ruta") },
            { texto: qsTr("exportar…"), valor: "exportar", icono: "exportar", atajo: atajos.rotulo("exportar") },
            { separador: true },
            { texto: qsTr("mover a…"), valor: "mover", icono: "carpeta", atajo: teclaArchivar ? atajos.rotulo("archivar") : "" },
            { texto: varios ? qsTr("renombrar…") : qsTr("renombrar"),
              valor: "renombrar", icono: "lapiz", atajo: atajos.rotulo("renombrar") }
        ]
        if (!enPapelera && !(!varios && modelo.actual >= 0 && modelo.familiaDe(modelo.actual) === Textos.LIENZO)) {
            if (complementos.activos.lienzo === true) a.push({ texto: qsTr("llevar a un lienzo…"), corto: qsTr("a un lienzo"), valor: "lienzo", icono: "lienzo" })
        }
        if (modelo.actual >= 0)
            a.splice(1, 0, { texto: qsTr("dejar flotando encima"), corto: qsTr("flotar"),
                             valor: "flotar", icono: "flotar", atajo: atajos.rotulo("flotar") })
        if (!varios && web.length > 0) {
            a.splice(a.findIndex(function (o) { return o.valor === "fuera" }) + 1, 0, { texto: qsTr("abrir la web original"), corto: qsTr("web original"),
                             valor: "web", icono: "externo" })
            // Detrás de «copiar la ruta», que es su pareja: dónde está aquí
            // y de dónde vino.
            const i = a.findIndex(function (o) { return o.valor === "ruta" })
            a.splice(i + 1, 0, { texto: qsTr("copiar la dirección web"), corto: qsTr("copiar web"),
                                 valor: "copiarWeb", icono: "copiar" })
        }
        if (carpetaActual.length > 0)
            a.push({ texto: qsTr("sacar de la carpeta"), valor: "sacar", icono: "salir" })
        // Las pilas. Apilar pide más de uno —el del foco es la principal—.
        if (!enPapelera) {
            const foco = modelo.actual
            if (varios)
                a.push({ texto: qsTr("apilar como versiones"), corto: qsTr("apilar"), valor: "apilar", icono: "pila" })
            if (foco >= 0 && modelo.versionesDe(foco) > 0)
                a.push({ texto: qsTr("deshacer la pila"), valor: "desapilar", icono: "pila" })
        }
        if (!enPapelera && !(!varios && modelo.actual >= 0 && modelo.familiaDe(modelo.actual) === Textos.LIENZO)) {
            // Lo de los complementos: cada uno, solo si está encendido.
            const c = complementos.activos
            let x = []
            if (c.parecidas === true) x.push({ texto: qsTr("parecidas en mi biblioteca"), corto: qsTr("parecidas"), valor: "parecidas", icono: "todo" })
            if (c.fuera === true) x.push({ texto: qsTr("buscar fuera"), valor: "buscarFuera", icono: "alambre" })
            if (c.ideas === true) x.push({ texto: qsTr("ideas a partir de esto"), corto: qsTr("ideas"), valor: "ideas", icono: "inteligente" })
            if (c.nombrar === true) x.push({ texto: qsTr("nombrar y etiquetar…"), corto: qsTr("receta"), valor: "receta", icono: "etiqueta" })
            if (x.length > 0) a = a.concat([{ separador: true }], x)
        }
        // Editar: lo rápido se hace aquí mismo; lo que pide mirar, en el editor.
        // Nada de esto toca el original: girar es un dato del elemento, y lo
        // demás sale como versión en su pila.
        if (!enPapelera && modelo.actual >= 0) {
            const f = modelo.familiaDe(modelo.actual)
            let ed = []
            if (f === Textos.IMAGEN || f === Textos.VIDEO) {
                ed.push({ texto: qsTr("girar a la izquierda"), valor: "girarIzq", icono: "girarIzq" })
                ed.push({ texto: qsTr("girar a la derecha"), valor: "girarDer", icono: "girarDer" })
                ed.push({ texto: qsTr("voltear en horizontal"), corto: qsTr("voltear"), valor: "voltear", icono: "voltear" })
            }
            if (!varios && f === Textos.IMAGEN)
                ed.push({ texto: qsTr("crear versión…"), valor: "version", icono: "pila" })
            if (complementos.activos.fondo === true && f === Textos.IMAGEN)
                ed.push({ texto: qsTr("quitar el fondo"), corto: qsTr("sin fondo"), valor: "fondo", icono: "recorte" })
            if (!varios && editor.sabe(modelo.actual))
                ed.push({ texto: qsTr("abrir en el editor (recortar)"), corto: qsTr("editor"), valor: "editor", icono: "lapiz", atajo: atajos.rotulo("editor") })
            if (ed.length > 0) a = a.concat([{ separador: true }], ed)
        }
        a.push({ texto: modelo.adultoFoco ? qsTr("quitar +18") : qsTr("marcar +18"),
                 valor: "adulto", icono: "escudo" })
        a.push({ separador: true })
        if (enPapelera) {
            a.push({ texto: qsTr("recuperar"), valor: "recuperar", icono: "papelera" })
            a.push({ texto: qsTr("borrar para siempre…"), valor: "papelera", icono: "papelera", atajo: atajos.rotulo("tirar") })
        } else {
            a.push({ texto: qsTr("a la papelera"), valor: "papelera", icono: "papelera", atajo: atajos.rotulo("tirar") })
        }
        return a
    }

    /// Hace una de `accionesElemento()`. `px, py` es desde dónde se pidió, para
    /// lo que abre otro menú (mover a…).
    function hacerConElemento(accion, px, py) {
        if (modelo.elegidos === 0) return
        switch (accion) {
        case "ver": if (modelo.actual >= 0) visorAbierto = true; break
        case "fuera": nucleo.abrirFuera(modelo.seleccion[0]); break
        case "flotar": flotar(); break
        case "web": Qt.openUrlExternally(webOriginal()); break
        case "copiar": copiarElegidos(); break
        case "ruta": copiarRutas(); break
        case "copiarWeb":
            portapapeles.copiarTexto(webOriginal())
            estado.avisar(qsTr("dirección web copiada"))
            break
        case "exportar": exportar.exportar(modelo.urlsElegidas()); break
        case "mover": archivar(); break
        case "renombrar": renombrar(); break
        case "lienzo": elegirLienzo(px, py); break
        case "parecidas": case "ideas": buscarDesde(accion); break
        case "buscarFuera": buscarDesde("fuera"); break
        case "receta": pedirElementos(modelo.seleccion, function (l) { recetas.abrir(l) }); break
        case "sacar": nucleo.sacarDeCarpeta(modelo.seleccion, carpetaActual); break
        case "adulto": nucleo.marcarAdulto(modelo.seleccion, !modelo.adultoFoco); break
        case "papelera": tirar(); break
        case "recuperar": recuperar(); break
        case "apilar": {
            const principal = modelo.idDe(modelo.actual)
            nucleo.apilar(principal, modelo.seleccion.filter(function (x) { return x !== principal }))
            break
        }
        case "version": {
            const i = modelo.actual
            crearVersion.abrir(modelo.idDe(i), modelo.nombreDe(i), modelo.anchoDe(i), modelo.altoDe(i))
            break
        }
        case "desapilar": nucleo.desapilar([modelo.idDe(modelo.actual)]); break
        case "girarIzq": nucleo.girar(modelo.seleccion, Vista.girada(modelo.giroFoco, -1)); break
        case "girarDer": nucleo.girar(modelo.seleccion, Vista.girada(modelo.giroFoco, 1)); break
        case "voltear": nucleo.voltear(modelo.seleccion); break
        case "editor": visorAbierto = false; editor.abrir(modelo.actual); break
        case "fondo": quitarFondo(); break
        }
    }

    /// Quita el fondo de las imágenes elegidas: cada una gana una versión sin
    /// fondo en su pila. La primera vez hay que bajar el modelo, y eso se
    /// pregunta: son 170 MB, y es la única vez que esto toca la red.
    property var fondoPendiente: null
    /// A todo lo elegido se le está quitando ya.
    readonly property bool quitandoFondos: recorte.enCurso.length > 0
        && modelo.seleccion.length > 0 && modelo.seleccion.every(function (x) { return recorte.enCurso.indexOf(x) >= 0 })
    function quitarFondo() {
        let ids = [], urls = []
        const elegidos = modelo.indicesElegidos()
        for (let i = 0; i < elegidos.length; i++) {
            const k = elegidos[i]
            if (modelo.familiaDe(k) !== Textos.IMAGEN) continue
            ids.push(modelo.idDe(k))
            urls.push(modelo.urlDe(k))
        }
        if (ids.length === 0) return
        if (ids.every(function (x) { return recorte.enCurso.indexOf(x) >= 0 })) {
            estado.avisar(qsTr("ya se le está quitando el fondo"))
            return
        }
        if (recorte.hayModelo) {
            recorte.quitarFondo(ids, urls)
            return
        }
        fondoPendiente = { ids: ids, urls: urls }
        confirmarModelo.preguntar(
            qsTr("Falta el modelo para quitar fondos"),
            qsTr("Grimorio lo trae dentro, pero esta instalación no lo tiene (pasa al compilar desde el código). Son %1 MB (ISNet, licencia Apache-2.0) que se bajan una vez de las releases de Grimorio en github.com. Tus fotos no salen de aquí: el recorte se hace en tu ordenador.").arg(recorte.megasModelo),
            qsTr("bajar el modelo"))
    }

    /// Manda lo elegido a la papelera, o lo recupera estando en ella.
    ///
    /// Si entre lo elegido hay una principal con versiones, qué pasa con ellas
    /// lo decide quien tira: o se lo pregunta cada vez, o contestó una y pidió
    /// que se recordara (se cambia en ajustes, en «pilas»).
    function tirar() {
        const ids = modelo.seleccion
        if (ids.length === 0) return
        apuntarSitio()
        if (enPapelera) {
            // Dentro de la papelera, borrar es borrar de verdad. Se pregunta
            // siempre: es lo único que no tiene vuelta atrás.
            borrarPendiente = ids
            confirmarBorrado.preguntar(
                ids.length === 1 ? qsTr("¿Borrar para siempre?")
                                 : qsTr("¿Borrar para siempre %1?").arg(Textos.elementos(ids.length)),
                qsTr("Se borran las copias que guarda Grimorio. Lo enlazado solo sale de la biblioteca: sus archivos del disco siguen donde estaban. No se puede deshacer."),
                qsTr("borrar para siempre"))
            return
        }
        // Mandar a la papelera no destruye nada, pero la primera vez se dice
        // qué pasa y qué no, hasta que se pide no volver a verlo.
        if (ajustes.avisoPapelera) {
            papeleraPendiente = ids
            avisoPapelera.preguntar(
                ids.length === 1 ? qsTr("¿Mandar a la papelera?")
                                 : qsTr("¿Mandar %1 a la papelera?").arg(Textos.elementos(ids.length)),
                qsTr("Se pueden sacar de ahí cuando quieras. Tus archivos del disco no se tocan: lo enlazado nunca, y lo que trajiste copiado solo se borra de Grimorio si vacías la papelera."),
                qsTr("a la papelera"),
                qsTr("no volver a mostrar"))
            return
        }
        mandarAPapelera(ids)
    }

    function mandarAPapelera(ids) {
        if (!modelo.hayPilasElegidas()) { nucleo.papelera(ids, true); return }
        switch (ajustes.borrarPila) {
        case "sola": nucleo.papelera(ids, true, false); break
        case "todas": nucleo.papelera(ids, true, true); break
        default: preguntaPila.preguntar(ids)
        }
    }

    /// Los pasos del tamaño de la interfaz. Sueltos y no un deslizador: entre
    /// 100 y 103 % no se ve diferencia y el deslizador invita a buscarla.
    readonly property var escalas: [0.8, 0.9, 1.0, 1.1, 1.2, 1.35, 1.5]

    /// Un paso más grande (1), más pequeño (-1) o de vuelta al 100 % (0).
    function pasoEscala(dir) {
        if (dir === 0) {
            ajustes.escala = 1
        } else {
            const e = ajustes.escala
            let i = 0
            for (let k = 0; k < escalas.length; k++)
                if (Math.abs(escalas[k] - e) < Math.abs(escalas[i] - e)) i = k
            i = Math.max(0, Math.min(escalas.length - 1, i + dir))
            ajustes.escala = escalas[i]
        }
        estado.avisar(qsTr("interfaz al %1 %").arg(Math.round(ajustes.escala * 100)))
    }

    /// El tamaño de las miniaturas, un paso arriba o abajo.
    readonly property real celdaMin: 80
    readonly property real celdaMax: 420
    function pasoCelda(dir) {
        celda = Math.max(celdaMin, Math.min(celdaMax, celda + 20 * dir))
    }

    /// Sacar de la papelera lo elegido.
    function recuperar() {
        if (modelo.elegidos === 0) return
        apuntarSitio()
        nucleo.papelera(modelo.seleccion, false)
    }

    /// Dónde estaba lo que se está quitando de la vista, o -1.
    ///
    /// Al tirar, borrar o recuperar, lo que estaba en foco desaparece de la
    /// vista y el modelo se queda sin elegido. Con eso el visor no tenía qué
    /// enseñar y las flechas volvían al principio, porque se movían desde
    /// «ninguno». Se apunta el sitio antes de quitarlo y, cuando llega la
    /// vista nueva —por el bus, no en el mismo paso—, se elige la que ha
    /// ocupado su lugar, o la anterior si era la última: como pasar página.
    /// Se apunta al pedirlo y no en `tirar` a secas porque las preguntas
    /// (pilas, borrar para siempre) se pueden cancelar.
    property int sitioQuitado: -1

    function apuntarSitio() { sitioQuitado = modelo.actual }

    Connections {
        target: modelo
        function onTotalCambio() {
            const sitio = ventana.sitioQuitado
            ventana.sitioQuitado = -1
            if (sitio < 0) return
            // Después y no aquí: el modelo avisa del total antes que del foco.
            // Eligiendo aquí, el foco pasaba de 2 a 2 sin que nadie lo viera
            // cambiar, y el visor seguía enseñando la imagen ya tirada.
            Qt.callLater(function () {
                // Si lo que estaba en foco sigue —no se pudo quitar, o la
                // vista cambió por otra cosa—, no hay nada que recolocar.
                if (modelo.actual >= 0) return
                if (modelo.total === 0) { ventana.visorAbierto = false; return }
                modelo.elegir(Math.min(sitio, modelo.total - 1))
            })
        }
    }

    /// El menú del clic derecho sobre una celda, en coordenadas de la ventana.
    function abrirMenuElemento(px, py) {
        // Para cuando elija «llevar a un lienzo»: la lista llega enseguida.
        nucleo.pedirLienzos()
        desplegable.abrirEn(px, py, {
            titulo: modelo.elegidos > 1 ? Textos.elementos(modelo.elegidos) : "",
            opciones: accionesElemento(),
            alElegir: function (v) { ventana.hacerConElemento(v, px, py) }
        })
    }

    /// El menú del clic derecho dentro del visor: el de la celda, sobre lo que
    /// se ve en grande. Sin «ver», que ya se está viendo. Con una versión de
    /// la pila delante, copiar, abrir fuera y tirar van a esa versión, como
    /// Supr; y se puede hacer principal desde aquí.
    function abrirMenuVisor(px, py) {
        const v = visor.version
        let opciones = accionesElemento().filter(function (o) { return o.valor !== "ver" })
        if (v) {
            // Lo que trabaja sobre el archivo de la principal no se ofrece
            // mirando otra: girar o exportar «esto» tocaría lo que no se ve.
            const deLaPrincipal = ["exportar", "renombrar", "girarIzq", "girarDer", "voltear",
                                   "version", "fondo", "editor"]
            opciones = opciones.filter(function (o) { return deLaPrincipal.indexOf(o.valor) < 0 })
            // Sin lo de en medio, dos rayas pueden quedar juntas.
            opciones = opciones.filter(function (o, i, a) {
                return !(o.separador && i > 0 && a[i - 1].separador)
            })
            opciones = opciones.map(function (o) {
                if (o.valor === "copiar") return Object.assign({}, o, { texto: qsTr("copiar esta versión") })
                if (o.valor === "ruta") return Object.assign({}, o, { texto: qsTr("copiar la ruta de esta versión") })
                if (o.valor === "papelera") return Object.assign({}, o, { texto: qsTr("esta versión a la papelera") })
                return o
            })
            opciones.unshift({ texto: qsTr("hacer principal"), valor: "principal", icono: "pila" },
                             { separador: true })
        }
        desplegable.abrirEn(px, py, {
            titulo: v ? qsTr("esta versión · %1×%2").arg(v.ancho).arg(v.alto) : "",
            opciones: opciones,
            alElegir: function (valor) { ventana.hacerEnVisor(valor, px, py) }
        })
    }

    function hacerEnVisor(accion, px, py) {
        const v = visor.version
        switch (accion) {
        case "principal":
            if (v) ventana.hacerPrincipal(v.id)
            break
        case "copiar":
            if (v) {
                if (portapapeles.copiarArchivos([nucleo.urlDeRuta(v.ruta)]) > 0)
                    estado.avisar(qsTr("copiada esta versión"))
            } else {
                copiarElegidos()
            }
            break
        case "ruta":
            if (v) {
                if (portapapeles.copiarRutas([nucleo.urlDeRuta(v.ruta)]) > 0)
                    estado.avisar(qsTr("ruta de esta versión copiada"))
            } else {
                copiarRutas()
            }
            break
        case "fuera": nucleo.abrirFuera(v ? v.id : modelo.idDe(modelo.actual)); break
        case "papelera":
            if (enPapelera || modelo.elegidos !== 1 || !visor.tirarLoQueSeVe()) tirar()
            break
        // El nombre se escribe en el panel, que el visor tapa.
        case "renombrar": visorAbierto = false; renombrar(); break
        default: hacerConElemento(accion, px, py)
        }
    }

    function abrirAjustes(pagina) {
        panelAjustes.abrir(pagina || "general")
    }

    /// Qué hay de nuevo (PanelNovedades.qml). Con `todas`, todas las
    /// versiones; sin, las que no se habían visto.
    function abrirNovedades(todas) {
        panelAjustes.cerrar()
        panelNovedades.abrir(todas)
    }

    /// Las carpetas vinculadas, como nodos (PanelVinculos.qml).
    function abrirVinculos() {
        panelVinculos.abrir()
    }

    /// Escribir el nombre nuevo de la biblioteca, arriba a la izquierda.
    function renombrarBiblioteca() {
        lateral.renombrarBiblioteca()
    }

    /// Captura una zona de la pantalla y la mete en la carpeta que se mira.
    ///
    /// La ventana se minimiza primero: lo que se quiere capturar casi siempre
    /// está debajo. La espera es la animación de minimizar; sin ella, la
    /// captura salía con media ventana de Grimorio encogiéndose.
    function capturarPantalla() {
        if (captura.enMarcha) return
        if (ventana.enPapelera) ventana.verPapelera(false)
        visibilidadAntes = ventana.visibility
        ventana.showMinimized()
        apartada.restart()
    }
    /// Cómo estaba antes de apartarse: maximizada tiene que volver
    /// maximizada, no al tamaño de antes de maximizar.
    property int visibilidadAntes: Window.Windowed

    Timer {
        id: apartada
        interval: 400
        onTriggered: captura.capturar(ventana.carpetaActual)
    }

    Connections {
        target: captura
        function onAcabada() {
            ventana.visibility = ventana.visibilidadAntes === Window.Minimized
                                 ? Window.Windowed : ventana.visibilidadAntes
            ventana.raise()
            ventana.requestActivate()
        }
    }

    /// Reordenar arrastrando tiene sentido mirando por orden de llegada o a
    /// mano, de uno en uno, y sin texto ni color: ordenado por nombre, o por
    /// pertinencia al buscar, «ponlo aquí» no significa nada.
    function permiteReorden() {
        if (modelo.elegidos > 1 || ventana.enPapelera) return false
        const orden = Consulta.leer(textoBusqueda, "orden")
        if (orden !== "" && orden !== "manual" && orden !== "recientes") return false
        if (Consulta.tieneTextoLibre(textoBusqueda)) return false
        const t = Consulta.trozos(textoBusqueda)
        for (let i = 0; i < t.length; i++)
            if (Consulta.esCampo(t[i], "color") || Consulta.esCampo(t[i], "repetidos")) return false
        return true
    }

    /// Guarda el orden nuevo y pasa a mirar «a mano»: primero el orden y
    /// después la consulta, para que la vista que llega ya venga ordenada y
    /// no haya un instante con el orden viejo.
    function reordenar(id, antes, despues) {
        nucleo.reordenar(id, carpetaActual, antes, despues)
        // Mirando por «recientes» a secas, se pasa al orden de cada uno, que es
        // donde se ve lo que se acaba de mover.
        if (Consulta.leer(textoBusqueda, "orden") === "recientes") ponerFiltro("orden", "")
    }

    function abrirDesplegable(anclaje, def) {
        desplegable.abrir(anclaje, def)
    }
    function abrirDesplegableEn(px, py, def) {
        desplegable.abrirEn(px, py, def)
    }

    /// Todas las maneras de meter algo, en un sitio: el botón de captura de
    /// la barra se fue aquí, con los demás.
    function abrirMenuImportar(anclaje) {
        desplegable.abrir(anclaje, {
            opciones: [
                { texto: qsTr("importar archivos…"), valor: "archivos", icono: "importar" },
                { texto: qsTr("pegar"), valor: "pegar", icono: "pegar", atajo: atajos.rotulo("pegar") },
                { texto: qsTr("desde una dirección web…"), valor: "url", icono: "exportar" },
                { texto: qsTr("lienzo nuevo"), valor: "lienzo", icono: "lienzo" },
                { texto: qsTr("capturar una zona"), valor: "captura", icono: "captura", atajo: atajos.rotulo("capturar") },
                { texto: qsTr("enlazar una carpeta del disco (sin copiar)…"), valor: "enlazar", icono: "vincular" },
                { texto: qsTr("vincular una carpeta del disco…"), valor: "vigilar", icono: "vincular" }
            ].filter(function (o) { return o.valor !== "lienzo" || complementos.activos.lienzo === true }),
            alElegir: function (v) {
                if (ventana.enPapelera) ventana.verPapelera(false)
                switch (v) {
                case "archivos": traer.elegirEImportar(ventana.carpetaActual); break
                case "pegar": traer.pegar(ventana.carpetaActual); break
                case "lienzo": ventana.lienzoNuevo([]); break
                case "captura": ventana.capturarPantalla(); break
                case "vigilar": vigilancia.vigilar(ventana.carpetaActual); break
                case "enlazar": vigilancia.enlazar(ventana.carpetaActual); break
                case "url":
                    desplegable.abrir(anclaje, {
                        modo: "texto",
                        pista: "https://…",
                        alElegir: function (u) { traer.descargar(u, ventana.carpetaActual) }
                    })
                    break
                }
            }
        })
    }

    function abrirEtiquetas() {
        gestorEtiquetas.abrir()
    }

    function renombrar() {
        if (modelo.elegidos === 1) inspector.renombrar()
        else if (modelo.elegidos > 1) renombrarLote.abrir()
    }

    /// Copia lo elegido al portapapeles, como lo copia el gestor de archivos.
    function copiarElegidos() {
        const n = portapapeles.copiarArchivos(modelo.urlsElegidas())
        if (n > 0) estado.avisar(n === 1 ? qsTr("copiado al portapapeles")
                                         : qsTr("%1 copiados al portapapeles").arg(n))
    }

    /// Copia como texto dónde está lo elegido en el disco, una ruta por línea.
    function copiarRutas() {
        const n = portapapeles.copiarRutas(modelo.originalesElegidos())
        if (n > 0) estado.avisar(n === 1 ? qsTr("ruta copiada")
                                         : qsTr("%1 rutas copiadas").arg(n))
    }

    /// Empieza a escribir una carpeta nueva en el panel, en su sitio. `padre`
    /// vacío es la raíz.
    function nuevaCarpeta(padre) {
        lateral.nuevaCarpeta(padre)
    }

    function irACarpeta(id) {
        // Los filtros de una carpeta dinámica, de «Recientes» o de «Sin
        // etiquetar» son suyos y se quedan en ellas. Los que se han puesto a
        // mano sí vienen: filtrar y pasar de carpeta en carpeta es normal.
        if (id.length > 0 && (dinamicaAbierta !== "" || vistaFija === "recientes" || vistaFija === "sinEtiquetar"))
            textoBusqueda = ""
        dinamicaActual = ""
        carpetaActual = id
        // Elegir una carpeta saca de la papelera: mirar dentro de una carpeta
        // y ver solo lo tirado sería la sorpresa más tonta posible.
        if (enPapelera) textoBusqueda = Consulta.poner(textoBusqueda, "papelera", "")
        consultar()
    }

    /// Abre una carpeta dinámica: su búsqueda en el buscador, sobre toda la
    /// biblioteca. Vacía, vuelve a «Todo».
    function aplicarBusqueda(consulta) {
        dinamicaActual = ""
        carpetaActual = ""
        textoBusqueda = consulta
        consultar()
    }

    function enfocarBusqueda() {
        superior.enfocarBusqueda()
    }

    /// Pone `t` en la caja del buscador como si se hubiera tecleado: se suma a
    /// los filtros puestos con los botones, que no se ven en ella.
    function escribirBusqueda(t) {
        superior.escribir(t)
    }

    function verPapelera(si) {
        if (si) { carpetaActual = ""; dinamicaActual = "" }
        // Se entra sin filtros de antes: una papelera que sale vacía por un
        // color puesto hace un rato parece que ha perdido lo tirado.
        textoBusqueda = Consulta.poner(si ? "" : textoBusqueda, "papelera", si ? "si" : "")
        consultar()
    }

    /// Pinchar una etiqueta la añade al filtro, y volver a pincharla la quita.
    /// Clic en una etiqueta: filtra por ella, y otro clic lo quita. Si estaba
    /// fuera (`-#x`), pasa a filtrar.
    function filtrarPorEtiqueta(t) {
        filtrarEtiqueta(t, Consulta.estadoEtiqueta(textoBusqueda, t) === 1 ? 0 : 1)
    }

    /// Una etiqueta en el buscador: 1 filtra por ella, -1 la deja fuera y 0
    /// la quita. Escribe `#x` o `-#x` en la misma línea que se teclea.
    function filtrarEtiqueta(t, estado) {
        textoBusqueda = Consulta.ponerEtiqueta(textoBusqueda, t, estado)
        consultar()
        guardarEnDinamica()
    }

    /// Cambia un «y» del filtro de etiquetas por «o», o al revés.
    function cambiarUnionEtiquetas(g, k) {
        textoBusqueda = Consulta.cambiarUnion(textoBusqueda, g, k)
        consultar()
        guardarEnDinamica()
    }

    /// La línea del buscador entera, escrita por el editor de filtros.
    function ponerLinea(t) {
        textoBusqueda = t
        consultar()
        guardarEnDinamica()
    }
    function editarFiltros() { editorFiltros.abrir() }

    function quitarFiltroEtiquetas() {
        textoBusqueda = Consulta.quitarEtiquetas(textoBusqueda)
        consultar()
        guardarEnDinamica()
    }

    /// El menú de una etiqueta (clic derecho en sus fichas): filtrar, dejar
    /// fuera o quitarla del filtro, en (px, py) de la ventana.
    function menuEtiqueta(t, px, py) {
        const e = Consulta.estadoEtiqueta(textoBusqueda, t)
        let ops = [
            { texto: qsTr("filtrar por esta etiqueta"), valor: "1", icono: "buscar" },
            { texto: qsTr("dejar fuera esta etiqueta"), valor: "-1", icono: "cerrar" }
        ]
        if (e !== 0) ops.push({ texto: qsTr("quitar del filtro"), valor: "0", icono: "menos" })
        desplegable.abrirEn(px, py, {
            titulo: "#" + t,
            opciones: ops,
            actual: e === 0 ? "" : String(e),
            alElegir: function (v) { ventana.filtrarEtiqueta(t, Number(v)) }
        })
    }

    /// Un valor de un campo que admite varios: 1 dentro, -1 fuera, 0 quitarlo.
    function filtrarValor(campo, valor, estado) {
        ponerLinea(Consulta.ponerValor(textoBusqueda, campo, valor, estado))
    }

    function ponerFiltro(campo, valor) {
        textoBusqueda = Consulta.poner(textoBusqueda, campo, valor)
        consultar()
        guardarEnDinamica()
    }

    function pedirVaciarPapelera() {
        confirmacion.preguntar(
            qsTr("¿Borrar %1 de la papelera?").arg(Textos.elementos(nucleo.tirados)),
            qsTr("Se borran las copias que guarda Grimorio. Lo enlazado solo sale de la biblioteca: sus archivos del disco siguen donde estaban. No se puede deshacer, y también se pierde el resto del historial."),
            qsTr("borrar para siempre"))
    }

    // Arrastrar archivos a cualquier punto de la ventana los importa. Si hay
    // una carpeta seleccionada, caen dentro de ella.
    //
    // La clave no es adorno. Sin ella esta zona acepta **cualquier** arrastre,
    // también los de dentro, y como ocupa la ventana entera era la que se
    // quedaba con el arrastre de una foto o de una carpeta mientras no estuviera
    // encima de una fila del árbol: el velo de «suelta aquí para importar» se
    // encendía al mover algo de sitio dentro del programa. `text/uri-list` es
    // exactamente lo que trae un archivo de fuera, y es lo mismo que ya pedía
    // este `onDropped` al preguntar por `hasUrls`.
    DropArea {
        id: soltarAqui
        anchors.fill: parent
        keys: ["text/uri-list"]
        // Lo que sale de la propia malla también trae `text/uri-list`: es un
        // arrastre del sistema para poder soltarlo en otra aplicación. Volver
        // a soltarlo aquí no es importarlo otra vez; se rechaza al entrar, y
        // así ni se enciende el velo.
        //
        // Salvo si sale de la ventana de **otra** biblioteca: eso se copia, y
        // con lo que se sabe de cada cosa (`traer.deOtra`). Copiar y no mover,
        // como al arrastrar a cualquier sitio: la otra no pierde nada.
        function deOtra(caida) {
            if (caida.formats.indexOf("application/x-grimorio-biblioteca") < 0) return ""
            return traer.otraBiblioteca(caida.getDataAsString("application/x-grimorio-biblioteca"))
        }
        onEntered: function (caida) {
            if (caida.formats.indexOf("application/x-grimorio-ids") >= 0 && deOtra(caida) === "")
                caida.accepted = false
        }
        onDropped: function (caida) {
            const otra = deOtra(caida)
            if (otra !== "") {
                if (ventana.enPapelera) ventana.verPapelera(false)
                traer.deOtra(caida.urls, otra, ventana.carpetaActual)
                caida.accept(Qt.CopyAction)
                return
            }
            if (caida.formats.indexOf("application/x-grimorio-ids") >= 0) return
            if (caida.hasUrls) {
                // Salir de la papelera antes de importar: lo que entra no está
                // tirado, así que se quedaría fuera de la vista y parecería que
                // no ha pasado nada.
                if (ventana.enPapelera) ventana.verPapelera(false)
                // Por `traer` y no derecho al núcleo: lo que se suelta desde
                // un navegador son direcciones web, que hay que descargar.
                traer.soltar(caida.urls, ventana.carpetaActual)
                caida.accept()
            }
        }
    }

    // Dos capas. La escena es lo que se ve a través del vidrio: la luz de
    // ambiente, el lienzo y la malla. Encima flotan los paneles, cuyo vidrio
    // mira a la escena. Una capa no puede verse a sí misma a través de su
    // propio vidrio, por eso van separadas; los menús y diálogos, que flotan
    // sobre todo, miran a `principal` entero.
    Item {
        id: principal
        anchors.fill: parent

        // Los huecos que no son de nadie —el aire entre paneles, el de detrás
        // de las barras— también sueltan lo elegido.
        MouseArea {
            anchors.fill: parent
            onClicked: ventana.soltarElegido()
        }

        Item {
            id: escena
            anchors.fill: parent

            Ambiente {
                id: luzDeFondo
                anchors.fill: parent
                vivo: ventana.colorVivo
            }

            Cristal {
                fuente: null
                relleno: tema.fondo
                x: lienzo.x; y: lienzo.y; width: lienzo.width; height: lienzo.height
            }

            // La malla ocupa el lienzo entero: las dos barras son gotas que
            // flotan encima cuando hacen falta. En lista empieza debajo de
            // los títulos de las columnas, que no se mueven.
            Malla {
                id: malla
                x: lienzo.x
                width: lienzo.width
                y: cabeceraLista.visible ? cabeceraLista.y + cabeceraLista.height : lienzo.y
                height: lienzo.y + lienzo.height - y
                onRodada: superior.recoger()
            }

            // Los títulos de las columnas en la vista en lista. Fuera de la malla
            // para que no se vayan al desplazarse, y en la escena para que la
            // barra de arriba, al abrirse, los desenfoque como a lo demás.
            CabeceraLista {
                id: cabeceraLista
                x: lienzo.x
                width: lienzo.width
                y: lienzo.y + ventana.orillaMalla
                visible: disposicion.modo === 2
                height: visible ? implicitHeight : 0
            }
        }

        // Una sola captura de la escena por fotograma para todo el vidrio que
        // flota sobre la malla (las dos barras, la gota de las vistas). Cada
        // uno con la suya pintaba la escena entera otra vez.
        ShaderEffectSource {
            id: capturaDeEscena
            width: 0
            height: 0
            sourceItem: tema.liquido ? escena : null
            // Solo el lienzo, que es donde flota ese vidrio: capturar la
            // ventana entera repintaba también la luz de los lados.
            readonly property real orilla: tema.fuente * 2
            sourceRect: Qt.rect(lienzo.x - orilla, lienzo.y - orilla,
                                lienzo.width + orilla * 2, lienzo.height + orilla * 2)
            live: true
            recursive: false
            mipmap: true
            smooth: true
        }

        // Tres columnas, como un estudio: de dónde se mira a la izquierda, lo
        // que se mira en el centro y lo elegido a la derecha. Las dos de los
        // lados van de arriba abajo; la barra de arriba y la de estado son
        // solo del centro, porque solo hablan de lo que hay en el centro.
        Item {
            id: lienzo
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: lateral.right
                right: inspector.left
                margins: tema.aire
                leftMargin: lateral.visible ? tema.aire : 0
            }
        }
        // Los cristales van aquí y no dentro de cada panel: el del panel de
        // detalle recorta lo suyo (`clip`), y se comería la sombra. Primero
        // todas las sombras y luego los cuerpos.
        Repeater {
            model: ["sombra", "cuerpo"]
            delegate: Item {
                id: pasada
                required property string modelData
                anchors.fill: parent
                // Los paneles de los lados miran solo a la luz: no tienen la
                // malla debajo, y así no se vuelven a capturar cada vez que
                // la malla se mueve, que era lo que más costaba al desplazar
                // y al cambiar de vista.
                Cristal {
                    parte: pasada.modelData
                    fuente: luzDeFondo
                    visible: lateral.visible
                    opacity: lateral.opacity
                    x: lateral.x + lateral.apartado; y: lateral.y; width: lateral.width; height: lateral.height
                }
                Cristal {
                    parte: pasada.modelData
                    fuente: luzDeFondo
                    visible: inspector.visible
                    opacity: inspector.opacity
                    x: inspector.x + inspector.apartado; y: inspector.y; width: inspector.width; height: inspector.height
                }
                // Las dos gotas, la de arriba y la de abajo, flotando sobre la
                // malla: de vidrio si el tema lo tiene; si no, del color de los
                // paneles con su filo.
                Cristal {
                    parte: pasada.modelData
                    fuente: escena
                    compartida: capturaDeEscena
                    relleno: tema.panel
                    marco: true
                    visible: superior.opacity > 0
                    opacity: superior.opacity
                    radio: superior.redondez
                    altura: 0.6
                    escarcha: tema.fuente * 0.9
                    // Con el tinte de los menús y no el de los paneles: debajo
                    // pasan fotos de cualquier color y encima hay letra pequeña.
                    tinte: tema.vidrioDenso
                    x: superior.x; y: superior.y
                    width: superior.width
                    height: superior.height
                }
                Cristal {
                    parte: pasada.modelData
                    fuente: escena
                    compartida: capturaDeEscena
                    relleno: tema.panel
                    marco: true
                    visible: estado.visible
                    opacity: estado.opacity
                    radio: height / 2
                    altura: 0.6
                    escarcha: tema.fuente * 0.9
                    // Con el tinte de los menús y no el de los paneles: debajo
                    // pasan fotos de cualquier color y encima hay letra pequeña.
                    tinte: tema.vidrioDenso
                    x: estado.x
                    y: estado.y
                    width: estado.width
                    height: estado.height
                }
            }
        }

        BarraLateral {
            id: lateral
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left; margins: tema.aire }
            width: ajustes.verLateral ? ventana.anchoLateral : 0
            visible: width > 0
            // Se aparta con una traslación y no con el ancho: cambiar el ancho
            // recoloca la galería entera en cada fotograma.
            readonly property real apartado: -width * 0.5 * ventana.recogidoLateral
            opacity: 1 - ventana.recogidoLateral
            transform: Translate { x: lateral.apartado }
        }

        Divisor {
            id: divisorLateral
            // Por encima de la malla, que empieza justo en su raya y le tapaba
            // la mitad de la zona que se agarra.
            z: 2
            anchors { top: parent.top; bottom: parent.bottom; left: lateral.right }
            onMoviendo: function (t) { ventana.arrastreLateral = t }
            onSoltado: function (t) { ventana.soltarLateral(t) }
            onCancelado: ventana.arrastreLateral = NaN
            onRestablecido: { ajustes.anchoLateral = 0; ajustes.verLateral = true }
        }

        BarraSuperior {
            id: superior
            z: 3
            sitio: Qt.rect(lienzo.x, lienzo.y, lienzo.width, lienzo.height)
            // En lista la franja de arriba está siempre libre.
            asoma: disposicion.modo === 2 || malla.contentY < ventana.orillaMalla * 0.5
            fijada: tutorial.abierta
            congelada: desplegable.abierto || ayudanteBusqueda.abierto
        }

        // Siempre puesto, con o sin nada elegido. Antes salía al elegir y se
        // iba al soltar, y la malla rehacía sus filas en cada cambio: lo que
        // se acababa de pinchar cambiaba de sitio debajo del ratón. Se pliega
        // con Ctrl+I o con su botón, y eso es una decisión, no un efecto.
        Inspector {
            id: inspector
            anchors { top: parent.top; bottom: parent.bottom; margins: tema.aire }
            width: ajustes.verInspector ? ventana.anchoInspector : 0
            x: parent.width - width - (visible ? tema.aire : 0)
            visible: width > 0
            readonly property real apartado: width * 0.5 * ventana.recogidoInspector
            opacity: 1 - ventana.recogidoInspector
            transform: Translate { x: inspector.apartado }
        }

        // Visible también con el panel plegado, pegado al filo: de ahí se saca.
        Divisor {
            id: divisorInspector
            z: 2
            anchors { top: parent.top; bottom: parent.bottom; right: inspector.left }
            onMoviendo: function (t) { ventana.arrastreInspector = t }
            onSoltado: function (t) { ventana.soltarInspector(t) }
            onCancelado: ventana.arrastreInspector = NaN
            onRestablecido: { ajustes.anchoInspector = 0; ajustes.verInspector = true }
        }

        // El fantasma del borde que se arrastra: hasta dónde llegaría lo del
        // centro al soltar. Es un marco del tamaño que tendría la galería; nada
        // de lo de debajo cambia de sitio hasta soltar.
        //
        // El borde va pegado al ratón. Por debajo del ancho mínimo se resiste,
        // como si tirara de vuelta, y pasado el punto de plegar corre solo hasta
        // el filo mientras el panel se aparta.
        Item {
            id: fantasmaBorde
            anchors.fill: parent
            z: 50
            readonly property bool deLateral: !isNaN(ventana.arrastreLateral)
            readonly property bool deInspector: !isNaN(ventana.arrastreInspector)
            visible: deLateral || deInspector
            readonly property real recogido: deLateral ? ventana.recogidoLateral : ventana.recogidoInspector
            readonly property real pedido: deLateral ? ventana.anchoLateralPedido : ventana.anchoInspectorPedido
            readonly property real minimo: deLateral ? ventana.anchoLateralMin : ventana.anchoInspectorMin
            readonly property real maximo: deLateral ? ventana.anchoLateralMax : ventana.anchoInspectorMax
            /// El ancho del panel que se enseña, sin contar lo recogido.
            readonly property real seguido: pedido >= minimo ? Math.min(maximo, pedido)
                                                             : minimo - (minimo - pedido) * 0.35
            readonly property real ancho: Math.max(0, seguido * (1 - recogido))

            Rectangle {
                id: marcoCentro
                readonly property real izq: fantasmaBorde.deLateral
                    ? fantasmaBorde.ancho + (fantasmaBorde.ancho > 0 ? Math.min(tema.aire * 2, fantasmaBorde.ancho) : 0)
                    : lienzo.x
                readonly property real der: fantasmaBorde.deInspector
                    ? fantasmaBorde.width - fantasmaBorde.ancho - Math.min(tema.aire * 2, fantasmaBorde.ancho)
                    : lienzo.x + lienzo.width
                x: Math.max(tema.aire, izq)
                width: Math.min(fantasmaBorde.width - tema.aire, der) - x
                y: lienzo.y
                height: lienzo.height
                radius: tema.radioPanel
                color: "transparent"
                border.color: tema.seleccion
                border.width: 2
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: tema.seleccion
                    opacity: 0.05 + 0.05 * fantasmaBorde.recogido
                }
            }

            // Qué pasa al soltar, en el hueco que deja el panel.
            Rectangle {
                visible: opacity > 0
                opacity: fantasmaBorde.recogido
                anchors.verticalCenter: parent.verticalCenter
                x: (fantasmaBorde.deLateral ? tema.margen : parent.width - width - tema.margen)
                width: aviso.implicitWidth + tema.hueco * 1.4
                height: aviso.implicitHeight + tema.hueco * 0.8
                radius: tema.radio
                color: tema.panel
                border.color: tema.borde
                Text {
                    id: aviso
                    anchors.centerIn: parent
                    text: fantasmaBorde.deLateral ? qsTr("suelta para plegar la barra lateral")
                                                  : qsTr("suelta para plegar el panel de detalle")
                    color: tema.texto
                    font.pixelSize: tema.fuente * 0.9
                }
            }
        }

        BarraEstado {
            id: estado
            z: 3
            tope: lienzo.width - ventana.aireBarra * 2
            x: lienzo.x + (lienzo.width - width) / 2
            y: lienzo.y + lienzo.height - height - ventana.aireBarra
        }

        SugerenciaPila {
            id: sugerencia
            anchors { bottom: sugerenciaCristal.abierta ? sugerenciaCristal.top : lienzo.bottom; right: lienzo.right; margins: ventana.orillaMalla }
            z: 4
        }

        // Encima de la de las pilas si salen las dos a la vez.
        SugerenciaExtension {
            id: sugerenciaExtension
            anchors {
                bottom: sugerencia.abierta ? sugerencia.top : sugerenciaCristal.abierta ? sugerenciaCristal.top : lienzo.bottom
                right: lienzo.right
                margins: ventana.orillaMalla
            }
            z: 4
            onInstrucciones: ventana.abrirAjustes("navegador")
        }

        // Sola en su esquina: si hay otra sugerencia, espera a que se vaya.
        SugerenciaReceta {
            recetas: ventana.lasRecetas
            anchors { bottom: lienzo.bottom; right: lienzo.right; margins: ventana.orillaMalla }
            z: 5
        }
        SugerenciaCristal {
            id: sugerenciaCristal
            anchors { bottom: lienzo.bottom; right: lienzo.right; margins: ventana.orillaMalla }
            z: 4
        }
        Timer {
            interval: 4000
            running: !ajustes.cristalOfrecido && ajustes.tema !== "cristal" && !sugerenciaCristal.abierta
                     && !sugerencia.abierta && !sugerenciaExtension.abierta && !ventana.visorAbierto
                     && !tutorial.abierta && !panelNovedades.abierto && !panelAjustes.abierto
                     && !novedades.cambiosPendientes && (ajustes.tutorialVisto || !novedades.primeraVez)
            onTriggered: sugerenciaCristal.ofrecer()
        }
    }

    // El visor tapa todo lo demás. Se abre con Intro o doble clic.
    Visor {
        id: visor
        anchors.fill: parent
        visible: ventana.visorAbierto
        onCerrar: ventana.visorAbierto = false
        onMenu: function (x, y) { ventana.abrirMenuVisor(x, y) }
    }

    VisorLienzo {
        id: visorLienzo
        anchors.fill: parent
        onAbiertoChanged: if (!abierto) malla.forceActiveFocus()
    }
    PanelBuscar {
        id: panelBuscar
        lienzo: visorLienzo
        width: Math.round(Math.min(tema.fuente * 27, ventana.width * 0.4))
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        anchors.margins: Math.max(tema.aire, Math.round(tema.fuente * 0.6))
        anchors.topMargin: visorLienzo.abierto ? Math.round(tema.fuente * 3.8) : anchors.margins
    }
    readonly property Item panelDeBuscar: panelBuscar
    readonly property Item lasRecetas: recetas
    /// Abre el panel a partir de lo elegido en la galería: primero hay que
    /// saber cómo es cada uno.
    function buscarDesde(que) {
        pedirElementos(modelo.seleccion.slice(0, 24), function (l) { panelBuscar.abrir(que, l) })
    }
    /// Cómo es cada uno de `ids`; `luego` recibe la lista. Las respuestas
    /// llegan en orden y sin decir de quién son: se reconocen por lo que traen.
    property var pedidosElementos: []
    function pedirElementos(ids, luego) {
        if (ids.length === 0) return
        pedidosElementos.push({ ids: Array.from(ids), luego: luego })
        nucleo.piezasDe(ids)
    }
    /// Las teclas, a lo que se ve: al cerrar algo donde se escribía.
    function devolverTeclas() {
        if (visorLienzo.abierto) visorLienzo.forceActiveFocus()
        else malla.forceActiveFocus()
    }
    function archivar() {
        if (nucleo.carpetas.length === 0 && modelo.elegidos === 0) return
        elegirCarpeta.abrir(modelo.seleccion)
    }
    /// Cuántas veces ha cambiado la miniatura de cada lienzo. Va en la URL:
    /// con la misma, Qt enseña la que ya tenía.
    property var caras: ({})
    /// Detrás va lo que se ve por lo transparente, que el proveedor pinta ya en
    /// la miniatura: al cambiarlo cambia la URL, y se vuelve a pedir.
    function cara(id) {
        return caras[id] || ajustes.vacio !== "tablero" ? "?" + (caras[id] || 0) + "-" + ajustes.vacio : ""
    }
    property real lienzoPedido: 0
    property var lienzos: []
    Connections {
        target: nucleo
        function onLienzoCara(id) {
            const c = Object.assign({}, ventana.caras)
            c[id] = (c[id] || 0) + 1
            ventana.caras = c
        }
        function onLienzos(lista) { ventana.lienzos = lista }
        function onLienzo(id, piezas, elementos) {
            if (id.length > 0 || elementos.length === 0) return
            const i = ventana.pedidosElementos.findIndex(function (p) { return p.ids.indexOf(elementos[0].id) >= 0 && elementos.length <= p.ids.length })
            if (i < 0) return
            const p = ventana.pedidosElementos.splice(i, 1)[0]
            ventana.pedidosElementos = ventana.pedidosElementos.slice(-8)
            p.luego(elementos)
        }
        // Recién creado se abre, para seguir con él.
        function onTerminado(numero, bien, mensaje, id) {
            if (numero !== ventana.lienzoPedido || !bien || id.length === 0) return
            ventana.lienzoPedido = 0
            nucleo.pedirLienzos()
            visorLienzo.abrir(id, qsTr("Lienzo"))
        }
        function onListo() { nucleo.pedirLienzos() }
    }
    /// `luego` se llama con el lienzo ya abierto y a la vista.
    property var trasAbrir: null
    Connections {
        target: visorLienzo
        function onPreparado() {
            const f = ventana.trasAbrir
            ventana.trasAbrir = null
            if (f) f()
        }
        function onAbiertoChanged() { if (!visorLienzo.abierto) panelBuscar.cerrar() }
    }
    function lienzoNuevo(ids, luego) {
        trasAbrir = luego || null
        lienzoPedido = nucleo.crearLienzo(qsTr("Lienzo"), ids, carpetaActual)
    }
    /// A qué lienzo llevar lo elegido: a uno nuevo o a uno de los que hay.
    function elegirLienzo(px, py) {
        // Desde los botones del panel no hay punto: al lado del panel.
        if (px === undefined) { px = inspector.x - tema.fuente * 21; py = height * 0.4 }
        const ids = modelo.seleccion
        if (lienzos.length === 0) { lienzoNuevo(ids); return }
        let o = [{ texto: qsTr("lienzo nuevo"), valor: "nuevo", icono: "mas" }, { separador: true }]
        for (let i = 0; i < lienzos.length && i < 12; i++)
            o.push({ texto: lienzos[i].nombre, valor: lienzos[i].id, icono: "lienzo" })
        abrirMenu(px, py, o, function (v) { v !== "nuevo" ? nucleo.anadirALienzo(v, ids) : lienzoNuevo(ids) })
    }
    function abrirMenu(px, py, opciones, alElegir) {
        desplegable.abrirEn(px, py, { opciones: opciones, alElegir: alElegir })
    }
    function cerrarMenu() { desplegable.cerrar() }

    Editor {
        id: editor
        anchors.fill: parent
    }

    // El menú de carpeta va aquí y no dentro de la fila que lo abre: dentro
    // tendría el alto de una fila, el ancho del panel y el recorte del árbol.
    MenuCarpeta {
        id: menuCarpeta
        anchors.fill: parent
    }

    MenuBiblioteca {
        id: menuBiblioteca
        anchors.fill: parent
    }

    ElegirCarpeta { id: elegirCarpeta }
    Recetas { id: recetas }

    RenombrarLote {
        id: renombrarLote
    }

    GestorEtiquetas {
        id: gestorEtiquetas
    }

    EditorFiltros {
        id: editorFiltros
    }

    // Lo que sale bajo el buscador al escribir: etiquetas, carpetas, filtros.
    AyudanteBusqueda {
        id: ayudanteBusqueda
        caja: superior.cajaBusqueda
        campo: superior.campoBusqueda
    }
    readonly property Item ayudante: ayudanteBusqueda

    PanelAjustes {
        id: panelAjustes
    }

    PanelVinculos {
        id: panelVinculos
    }

    PanelNovedades {
        id: panelNovedades
    }

    Tutorial {
        id: tutorial
    }

    /// La visita guiada, cuando se pida (Ajustes) o sola la primera vez.
    function abrirTutorial() {
        panelAjustes.cerrar()
        tutorial.abrir()
    }

    /// Los pasos de la visita. Cada objetivo es una función porque los
    /// paneles se pliegan y se mueven: se mira dónde están al llegar al paso.
    function pasosTutorial() {
        return [
            { objetivo: null,
              titulo: qsTr("Bienvenido a Grimorio"),
              texto: qsTr("Tu biblioteca visual: imágenes, vídeos, sonidos, modelos 3D, PDF y páginas web, todo en tu ordenador. Unos pocos pasos para ubicarte; puedes saltarlo y volver a verlo en Ajustes.") },
            { objetivo: function () { return superior.botonTraer },
              titulo: qsTr("Traer cosas"),
              texto: qsTr("Arrastra archivos o carpetas a la ventana, pega con <b>Ctrl+V</b> (también una dirección web) o usa este botón. Con la extensión del navegador guardas desde la web con un clic.") },
            { objetivo: function () { return ajustes.verLateral ? lateral : null },
              titulo: qsTr("Carpetas"),
              texto: qsTr("Arrastra elementos encima de una carpeta para guardarlos ahí. Las carpetas dinámicas se llenan solas con lo que cumpla un filtro, y puedes enlazar una carpeta del disco sin copiar nada.") },
            { objetivo: function () { return superior.cajaBusqueda },
              titulo: qsTr("Buscar y filtrar"),
              texto: qsTr("Escribe un nombre, <b>#etiqueta</b>, <b>tipo:video</b> u <b>orden:recientes</b>. Los botones de al lado cambian la vista (mosaico, cuadrícula o lista) y abren los filtros.") },
            { objetivo: function () { return malla },
              titulo: qsTr("La galería"),
              texto: qsTr("Clic elige; <b>Ctrl+clic</b> suma; <b>Mayús+clic</b> elige un tramo. Doble clic o <b>espacio</b> para verlo en grande. <b>Ctrl+rueda</b> cambia el tamaño, y en la lista se ordena pinchando las columnas.") },
            { objetivo: function () { return ajustes.verInspector ? inspector : null },
              titulo: qsTr("El panel de detalle"),
              texto: qsTr("Lo elegido: etiquetas, estrellas, notas y de dónde vino. Se pliega con <b>Ctrl+I</b> o arrastrando su borde hasta el filo; la barra de la izquierda igual, con <b>Ctrl+B</b>.") },
            { objetivo: function () { return lateral.botonDeAjustes },
              titulo: qsTr("Ajustes"),
              texto: ajustes.tema === "cristal"
                     ? qsTr("Ahora ves el tema <b>cristal</b>: aquí se cambian sus colores, o se pone <b>noche</b> o <b>papel</b>, que son más sobrios. También el idioma, el tamaño y la extensión del navegador, y esta visita otra vez.")
                     : qsTr("Tema, idioma, tamaño, la extensión del navegador y más. Desde aquí puedes volver a ver esta visita cuando quieras.") }
        ]
    }

    // La primera vez, sola, con un momento para que la ventana se vea antes.
    Timer {
        interval: 1200
        running: novedades.primeraVez && !ajustes.tutorialVisto
        onTriggered: ventana.abrirTutorial()
    }

    // Después de actualizar, lo nuevo, una vez. Con un momento de margen: que
    // la ventana se vea antes de taparla.
    Timer {
        interval: 900
        running: novedades.cambiosPendientes
        onTriggered: if (novedades.cambiosPendientes) panelNovedades.abrir(false)
    }

    // Encima de todo lo demás: los chips de filtro y el menú de importar.
    Desplegable {
        id: desplegable
    }

    BibliotecaNueva {
        id: dialogoBiblioteca
    }
    function bibliotecaNueva() { dialogoBiblioteca.abrir() }

    Confirmar {
        id: confirmacion
        onAceptado: nucleo.vaciarPapelera()
    }

    // Encima del resto, como las otras preguntas: declarado antes que la
    // ventana quedaba tapado por ella.
    property var papeleraPendiente: []
    Confirmar {
        id: avisoPapelera
        onAceptado: {
            if (avisoPapelera.marcada) ajustes.avisoPapelera = false
            ventana.mandarAPapelera(ventana.papeleraPendiente)
            ventana.papeleraPendiente = []
        }
    }

    // Desenlazar una carpeta quita de la biblioteca todo lo que venía de ella:
    // se pregunta antes, diciendo que el disco no se toca.
    property string desenlacePendiente: ""
    function preguntarDesenlace(id, nombre) {
        desenlacePendiente = id
        confirmarDesenlace.preguntar(
            qsTr("¿Desenlazar «%1»?").arg(nombre),
            qsTr("Sus elementos van a la papelera y sus carpetas se quitan. Los archivos del disco no se tocan: si la vuelves a enlazar, vuelven."),
            qsTr("desenlazar"))
    }
    Confirmar {
        id: confirmarDesenlace
        onAceptado: {
            nucleo.dejarDeVigilar(ventana.desenlacePendiente)
            ventana.desenlacePendiente = ""
        }
    }

    property var borrarPendiente: []
    Confirmar {
        id: confirmarBorrado
        onAceptado: {
            ventana.apuntarSitio()
            nucleo.borrarParaSiempre(ventana.borrarPendiente)
            ventana.borrarPendiente = []
        }
    }

    Confirmar {
        id: confirmarModelo
        onAceptado: {
            const p = ventana.fondoPendiente
            ventana.fondoPendiente = null
            if (p) recorte.quitarFondo(p.ids, p.urls)
            recorte.bajarModelo()
        }
    }

    PreguntaPila {
        id: preguntaPila
        onElegido: function (ids, conVersiones, recordar) {
            if (recordar) ajustes.borrarPila = conVersiones ? "todas" : "sola"
            ventana.apuntarSitio()
            nucleo.papelera(ids, true, conVersiones)
        }
    }

    CrearVersion {
        id: crearVersion
    }

    // Un velo mientras se arrastra: la ventana entera es la zona de soltar, así
    // que hay que decirlo, no dejar que se adivine.
    Rectangle {
        anchors.fill: parent
        color: tema.seleccion
        opacity: soltarAqui.containsDrag ? tema.realce * 2 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 120 * tema.ritmo } }
    }

    // Qué se está arrastrando, pegado al cursor.
    //
    // Sin esto, arrastrar era un acto de fe: el ratón no cambiaba, no se veía
    // nada moverse y la única señal llegaba al final del camino, cuando la fila
    // de destino se encendía. Aquí se ve desde el primer píxel qué carpeta va
    // en la mano, o cuántos elementos.
    //
    // No se lleva el ratón por dentro: la posición la manda el propio bulto que
    // se arrastra, que es el que ya la sabe.
    Item {
        id: fantasmaArrastre
        visible: ventana.arrastrando
        // Abajo y a la derecha del cursor, como cualquier cosa que se arrastra:
        // encima taparía justo el sitio al que se está apuntando.
        x: ventana.arrastrePunto.x + tema.hueco
        y: ventana.arrastrePunto.y + tema.hueco
        width: caja.width
        height: caja.height
        opacity: 0.9

        Rectangle {
            id: caja
            visible: ventana.arrastreCarpeta.length > 0
            width: visible ? rotulo.width + tema.hueco * 2 : 0
            height: visible ? rotulo.height + tema.hueco : 0
            radius: tema.radio
            color: tema.panel
            border.color: tema.seleccion
            border.width: 1

            // Una carpeta viaja como su nombre: no tiene miniatura, y un icono
            // genérico diría menos que la palabra.
            Text {
                id: rotulo
                anchors.centerIn: parent
                visible: ventana.arrastreCarpeta.length > 0
                text: ventana.nombreDeCarpeta(ventana.arrastreCarpeta)
                color: tema.texto
                font.pixelSize: tema.fuente
            }

            // Lo elegido no viaja como miniatura: la celda ya se mueve en la
            // malla y se ve dónde va a caer, y una copia pegada al cursor era
            // la foto sin difuminar aunque fuera +18. Solo va el número, si
            // van varios.
        }

        // Cuántos van, cuando van varios: la celda que se mueve es una sola, y
        // eso hace dudar de si se llevan los cuarenta.
        Rectangle {
            visible: ventana.arrastreIds.length > 1
            width: cuantos.width + tema.hueco * 0.8
            height: cuantos.height + tema.hueco * 0.3
            radius: height / 2
            color: tema.seleccion

            Text {
                id: cuantos
                anchors.centerIn: parent
                text: Textos.numero(ventana.arrastreIds.length)
                color: tema.fondo
                font.pixelSize: tema.fuente * 0.9
            }
        }
    }

    // La primera consulta la manda la ventana y **solo** la ventana.
    //
    // Antes la mandaba también `main.cpp`, y pasaban dos cosas: la biblioteca
    // entera se consultaba dos veces en cada arranque, y arrancar con un filtro
    // puesto no servía de nada porque la consulta sin filtrar llegaba después y
    // pisaba a la buena.
    Connections {
        target: nucleo
        function onListo() { ventana.consultar() }
        // Una pila cambia sin que cambie el elemento en foco: deshacer una
        // versión nueva, sacar otra de la pila. La ficha es la que lista las
        // versiones, así que se vuelve a pedir. Solo si hay pila de por medio:
        // cada letra del buscador publica una vista, y pedir la ficha en cada
        // una no aportaría nada.
        function onVistaNueva() { refrescoPila.restart() }
        function onSugerenciaPila(pares) { sugerencia.mostrar(pares) }
    }

    // Un turno después de la vista nueva y no en el mismo: el modelo la recoge
    // por la misma señal, y hasta entonces el foco es el de la vista vieja.
    Timer {
        id: refrescoPila
        interval: 0
        onTriggered: {
            ventana.refrescarPila()
            ventana.ensenarPendiente()
        }
    }

    // «Ver en Grimorio» desde el navegador: la ventana delante, en «Todo» y
    // sin filtros —lo recién guardado podría no encajar en lo que se miraba—,
    // y el elemento elegido y a la vista en cuanto llega la vista nueva.
    Connections {
        target: puerta
        function onMostrar(id) { ventana.mostrarElemento(id) }
    }

    // Traer algo de la web a mano: la ocasión de contar que la extensión lo
    // hace con un clic (SugerenciaExtension.qml).
    Connections {
        target: traer
        function onDesdeLaWeb() { sugerenciaExtension.ofrecer() }
    }
    property string porEnsenar: ""
    /// Cuántas vistas puede faltar antes de darla por perdida: hay cosas que
    /// llegan en varios pasos, y la primera vista aún no la trae.
    property int esperasEnsenar: 0
    function mostrarElemento(id) {
        visorAbierto = false
        carpetaActual = ""
        dinamicaActual = ""
        textoBusqueda = ""
        porEnsenar = id
        consultar()
        if (ventana.visibility === Window.Minimized) ventana.showNormal()
        ventana.raise()
        ventana.requestActivate()
    }
    /// La que mande cambia de elemento: la de antes deja de estar en la galería.
    /// Se apunta cuál enseñar, o el visor y el panel se quedan mirando a nadie.
    function hacerPrincipal(id) {
        const de = modelo.actual >= 0 ? modelo.idDe(modelo.actual) : ""
        if (de.length > 0) {
            porEnsenar = id
            herencia = { de: de, a: id }
        }
        nucleo.hacerPrincipal(id)
    }
    function ensenarPendiente() {
        if (porEnsenar.length === 0) return
        const i = modelo.indiceDe(porEnsenar)
        if (i < 0 && esperasEnsenar > 0) {
            esperasEnsenar -= 1
            return
        }
        porEnsenar = ""
        esperasEnsenar = 0
        if (i < 0) return
        modelo.elegir(i)
        malla.llevarHasta(i)
    }

    function refrescarPila() {
        const i = modelo.actual
        if (i < 0) return
        const id = modelo.idDe(i)
        const habia = nucleo.ficha.id === id && nucleo.ficha.versiones
                      && nucleo.ficha.versiones.length > 0
        if (habia || modelo.versionesDe(i) > 0) nucleo.pedirFicha(id)
    }

    // ------------------------------------------------------- los atajos
    //
    // Los que se pueden cambiar sacan su tecla de `Atajos.qml`.
    Atajos { id: atajos }
    readonly property QtObject teclado: atajos

    /// « (Ctrl+F)», para el final de la pista de un botón.
    function tecla(clave) {
        const t = atajos.rotulo(clave)
        return t.length > 0 ? " (" + t + ")" : ""
    }

    // Uno de los que se cambian. `puede` es cuándo tiene sentido; lo de no
    // quitarle las letras a un campo lo pone él, según la tecla que tenga.
    component Atajo: Shortcut {
        property string clave: ""
        property bool puede: true
        sequences: atajos.de(clave)
        enabled: puede && !visorLienzo.abierto && !visor.retocando && (!ventana.escribiendo || atajos.conMando(clave))
    }

    /// Suelta lo elegido y deja las teclas en la galería.
    function soltarElegido() {
        malla.forceActiveFocus()
        modelo.limpiarSeleccion()
    }

    /// Reordenar a mano donde no se puede, dicho en vez de no hacer nada.
    function avisarSinReorden() {
        estado.avisar(enPapelera ? qsTr("en la papelera no se puede cambiar el orden")
                                 : qsTr("para mover a mano, pon el orden en «a mano» y quita la búsqueda"), true)
    }

    Atajo {
        clave: "buscar"
        onActivated: superior.enfocarBusqueda()
    }
    Atajo {
        clave: "copiar"
        puede: modelo.elegidos > 0 && !ventana.escribiendo
        onActivated: ventana.copiarElegidos()
    }
    Atajo {
        clave: "ruta"
        puede: modelo.elegidos > 0 && !ventana.escribiendo
        onActivated: visorAbierto ? ventana.hacerEnVisor("ruta") : ventana.copiarRutas()
    }
    Atajo {
        clave: "flotar"
        puede: modelo.elegidos > 0 && !ventana.escribiendo
        onActivated: ventana.flotar()
    }
    Atajo {
        clave: "pegar"
        puede: !ventana.escribiendo
        onActivated: {
            // Lo pegado entra sin tirar: desde la papelera no se vería.
            if (ventana.enPapelera) ventana.verPapelera(false)
            traer.pegar(ventana.carpetaActual)
        }
    }
    Atajo {
        clave: "capturar"
        puede: !ventana.escribiendo
        onActivated: ventana.capturarPantalla()
    }
    Atajo {
        clave: "todo"
        puede: !ventana.escribiendo
        onActivated: modelo.elegirTodo()
    }
    Shortcut {
        sequence: "Escape"
        enabled: !ventana.escribiendo
                 || (editorFiltros.abierto && !ventana.esCampoDeTexto(ventana.activeFocusItem))
        onActivated: {
            if (confirmacion.abierto) confirmacion.abierto = false
            else if (dialogoBiblioteca.abierto) dialogoBiblioteca.abierto = false
            else if (confirmarBorrado.abierto) confirmarBorrado.abierto = false
            else if (confirmarModelo.abierto) confirmarModelo.abierto = false
            else if (preguntaPila.abierto) preguntaPila.abierto = false
            else if (crearVersion.abierto) crearVersion.abierto = false
            else if (desplegable.abierto) desplegable.cerrar()
            else if (editorFiltros.abierto) editorFiltros.cerrar()
            else if (menuCarpeta.abierto) menuCarpeta.cerrar()
            else if (menuBiblioteca.abierto) menuBiblioteca.cerrar()
            else if (panelAjustes.abierto) panelAjustes.cerrar()
            else if (recetas.abierto) recetas.cerrar()
            else if (panelBuscar.abierto) panelBuscar.cerrar()
            else if (panelVinculos.abierto) panelVinculos.cerrar()
            else if (panelNovedades.abierto) panelNovedades.cerrar()
            else if (editor.abierto) editor.cerrar()
            // A pantalla completa, Esc sale de ella y deja el visor abierto,
            // como en cualquier reproductor; el siguiente Esc ya lo cierra.
            else if (ventana.visorAbierto && visor.pantallaCompleta) visor.alternarPantallaCompleta()
            // Igual con «solo el elemento»: el primer Esc devuelve la interfaz.
            else if (ventana.visorAbierto && visor.limpio) visor.alternarLimpio()
            else if (ventana.visorAbierto) ventana.visorAbierto = false
            else if (modelo.elegidos > 0) modelo.limpiarSeleccion()
        }
    }
    Atajo {
        clave: "ver"
        puede: modelo.elegidos > 0 && modelo.actual >= 0 && !ventana.visorAbierto && !ventana.editorAbierto && !ventana.escribiendo
                 && !confirmacion.abierto && !confirmarBorrado.abierto
        onActivated: ventana.visorAbierto = true
    }
    Atajo {
        clave: "deshacer"
        puede: !ventana.escribiendo
        onActivated: {
            // Deshacer la principal tirada desde el visor devuelve la heredera
            // a la pila, y el visor se quedaba en negro mirándola. Si es lo
            // que se mira, se vuelve a enseñar la que se había tirado.
            const h = ventana.herencia
            ventana.herencia = null
            if (h && modelo.actual >= 0
                    && modelo.idDe(modelo.actual) === h.a)
                ventana.porEnsenar = h.de
            nucleo.deshacer()
        }
    }
    /// Saca el fotograma de `ms` del vídeo `url` (que es el de `idVideo`: la
    /// principal o una versión) y lo guarda como imagen aparte, con las
    /// carpetas y las etiquetas de `idDestino`.
    property var fotogramasPedidos: ({})
    /// Con `vista`, el fotograma sale con ese giro y ese espejo ya hechos; sin
    /// ella, se mira con los del elemento.
    function sacarFotograma(idVideo, url, idDestino, ms, vista) {
        if (idVideo.length === 0 || String(url).length === 0) return
        ms = Math.max(0, Math.round(ms))
        const clave = derivados.pedir("fotograma", idVideo, url, { "ms": ms, "vista": vista || 0 })
        const p = fotogramasPedidos
        p[clave] = { id: idDestino, ms: ms, vista: vista === undefined ? -1 : vista }
        fotogramasPedidos = p
        estado.avisar(qsTr("sacando el fotograma…"))
    }
    Connections {
        target: derivados
        function onListo(clave, r) {
            const p = ventana.fotogramasPedidos[clave]
            if (!p) return
            delete ventana.fotogramasPedidos[clave]
            if (r.ok) nucleo.anadirFotograma(p.id, r.ruta, p.ms, p.vista)
            else estado.avisar(qsTr("no se pudo sacar el fotograma: %1").arg(r.error))
        }
    }

    /// La última principal tirada desde el visor y la versión que la heredó,
    /// para que Ctrl+Z vuelva a enseñar la de antes (`Visor.tirarLoQueSeVe`).
    property var herencia: null
    Atajo {
        clave: "rehacer"
        puede: !ventana.escribiendo
        onActivated: nucleo.rehacer()
    }
    Atajo {
        clave: "tirar"
        puede: modelo.elegidos > 0 && !ventana.escribiendo && !ventana.editorAbierto
        // En la papelera, Supr borra para siempre, pero siempre preguntando
        // antes: la tecla que se pulsa sin mirar no puede borrar sin más.
        // Con el visor abierto sobre una pila, lo que se tira es la versión
        // que se ve en grande (`Visor.tirarLoQueSeVe`).
        onActivated: {
            if (ventana.visorAbierto && !ventana.enPapelera && modelo.elegidos === 1
                    && visor.tirarLoQueSeVe())
                return
            ventana.tirar()
        }
    }
    Atajo {
        clave: "carpeta"
        puede: !ventana.escribiendo
        onActivated: ventana.nuevaCarpeta("")
    }
    Atajo {
        clave: "buscarCarpeta"
        puede: nucleo.carpetas.length > 0 && !ventana.visorAbierto && !ventana.editorAbierto
        onActivated: { ajustes.verLateral = true; lateral.buscarCarpeta() }
    }
    // F2 con uno, el nombre en el panel; con varios, el patrón.
    Atajo {
        clave: "renombrar"
        puede: modelo.elegidos > 0 && !ventana.escribiendo
        onActivated: ventana.renombrar()
    }
    // En el visor, la F es pantalla completa. Quien le haya puesto otra tecla a
    // archivar la tiene también ahí.
    readonly property bool teclaArchivar: !visorAbierto || atajos.de("archivar").indexOf("F") < 0
    Atajo {
        clave: "archivar"
        puede: ventana.teclaArchivar && modelo.elegidos > 0 && !ventana.escribiendo && !ventana.enPapelera && !ventana.editorAbierto && !recetas.abierto
        onActivated: ventana.archivar()
    }
    Atajo {
        clave: "repetir"
        puede: modelo.elegidos > 0 && !ventana.escribiendo && !ventana.enPapelera && !ventana.editorAbierto && !recetas.abierto
        onActivated: elegirCarpeta.repetir(modelo.seleccion)
    }
    Atajo {
        clave: "exportar"
        puede: modelo.elegidos > 0 && !ventana.escribiendo
        onActivated: exportar.exportar(modelo.urlsElegidas())
    }
    Atajo {
        clave: "etiquetar"
        puede: modelo.elegidos > 0 && !ventana.escribiendo
        onActivated: inspector.enfocarEtiquetas()
    }
    // Pasa por las tres vistas: justificado, cuadrícula, lista.
    Atajo {
        clave: "vistas"
        onActivated: disposicion.modo = disposicion.modo === 1 ? 0 : (disposicion.modo === 0 ? 2 : 1)
    }
    // El editor, con lo del foco, desde la galería o desde el visor.
    Atajo {
        clave: "editor"
        puede: modelo.elegidos > 0 && modelo.actual >= 0 && !ventana.editorAbierto && !ventana.escribiendo
                 && editor.sabe(modelo.actual)
        onActivated: {
            ventana.visorAbierto = false
            editor.abrir(modelo.actual)
        }
    }
    Atajo {
        clave: "inspector"
        onActivated: ajustes.verInspector = !ajustes.verInspector
    }
    // La ventana entera a pantalla completa. En el visor es la del visor, que
    // además lleva lo que se mira de borde a borde.
    property int visibilidadSinPantalla: Window.Windowed
    Atajo {
        clave: "pantalla"
        onActivated: {
            if (ventana.visorAbierto) {
                visor.alternarPantallaCompleta()
            } else if (ventana.visibility === Window.FullScreen) {
                ventana.visibility = ventana.visibilidadSinPantalla
            } else {
                ventana.visibilidadSinPantalla = ventana.visibility
                ventana.visibility = Window.FullScreen
            }
        }
    }
    Atajo {
        clave: "lateral"
        onActivated: ajustes.verLateral = !ajustes.verLateral
    }
    Atajo {
        clave: "ajustes"
        onActivated: panelAjustes.abierto ? panelAjustes.cerrar() : ventana.abrirAjustes()
    }
    // Ctrl y ± agrandan o achican la interfaz entera, como en un navegador,
    // y Ctrl+0 la devuelve a su tamaño. El de las miniaturas va con Ctrl y la
    // rueda sobre la malla (`Malla.qml`). Con el visor abierto no: ahí + y −
    // acercan la foto, y la interfaz cambiando detrás sería una sorpresa al
    // salir.
    Atajo {
        clave: "agrandar"
        puede: !ventana.visorAbierto
        onActivated: ventana.pasoEscala(1)
    }
    Atajo {
        clave: "achicar"
        puede: !ventana.visorAbierto
        onActivated: ventana.pasoEscala(-1)
    }
    // El espacio para y sigue el vídeo del panel de detalle, como en el
    // visor. Solo encendido cuando hay uno: si no, el espacio no es de nadie
    // aquí y no hay por qué quitárselo a quien lo quiera.
    Atajo {
        clave: "reproducir"
        puede: !ventana.visorAbierto && !ventana.editorAbierto && !ventana.escribiendo && inspector.hayReproductor
        onActivated: inspector.alternarReproduccion()
    }
    Atajo {
        clave: "normal"
        puede: !ventana.visorAbierto
        onActivated: ventana.pasoEscala(0)
    }
    // Las estrellas del 0 al 5, como en cualquier gestor de fotos.
    Repeater {
        model: 6
        delegate: Item {
            id: atajo
            // Con id propio y no `parent.index`: dentro de un delegado `parent`
            // no siempre es lo que parece, y aquí el error habría sido que la
            // tecla 3 pusiera otra cosa.
            required property int index
            Shortcut {
                sequence: String(atajo.index)
                enabled: modelo.elegidos > 0 && !ventana.escribiendo
                onActivated: nucleo.estrellas(modelo.seleccion, atajo.index)
            }
        }
    }

    // Banco del visor: la puerta de M1 es que abrir una imagen a pantalla
    // completa se vea en menos de 120 ms. Se mide con el programa entero
    // cargado, no con una maqueta.
    Item {
        id: bancoVisor
        property int quedan: pruebaVisor
        property real t0: 0
        property var tiempos: []

        function siguiente() {
            if (quedan <= 0) {
                let ms = tiempos.slice().sort(function (a, b) { return a - b })
                const p = function (q) { return ms[Math.floor((ms.length - 1) * q)] }
                console.log("\nbanco del visor")
                console.log("  aperturas           " + ms.length)
                console.log("  media               "
                            + (ms.reduce(function (a, b) { return a + b }, 0) / ms.length).toFixed(1) + " ms")
                console.log("  p50 / p95 / máximo  " + p(0.5).toFixed(1) + " / "
                            + p(0.95).toFixed(1) + " / " + ms[ms.length - 1].toFixed(1) + " ms")
                console.log("  presupuesto         120 ms  →  "
                            + (p(0.95) <= 120 ? "dentro" : "FUERA"))
                Qt.callLater(Qt.quit)
                return
            }
            quedan -= 1
            ventana.visorAbierto = false
            // Repartidos por toda la biblioteca: abrir siempre el mismo mediría
            // el caché, no el disco.
            const i = Math.floor(modelo.total * (quedan + 1) / (pruebaVisor + 2))
            modelo.elegir(i)
            t0 = banco.transcurridos() * 1000
            ventana.visorAbierto = true
            // Si se pidieron más aperturas que elementos hay, dos seguidas caen
            // en el mismo y la imagen ya está puesta: entonces no llega ningún
            // cambio de `grandeLista` y el banco se quedaba esperando para
            // siempre. Se anota aquí y sigue.
            if (visor.grandeLista) Qt.callLater(bancoVisor.anotar)
        }

        function anotar() {
            if (!visor.grandeLista || !ventana.visorAbierto) return
            tiempos.push(banco.transcurridos() * 1000 - t0)
            Qt.callLater(siguiente)
        }

        Connections {
            target: visor
            enabled: pruebaVisor > 0
            function onGrandeListaChanged() { bancoVisor.anotar() }
        }

        Connections {
            target: nucleo
            enabled: pruebaVisor > 0
            function onVistaNueva() {
                if (bancoVisor.tiempos.length === 0 && bancoVisor.quedan === pruebaVisor)
                    Qt.callLater(bancoVisor.siguiente)
            }
        }
    }

    // `--ver`: el visor abierto con el primer elemento en cuanto llega la
    // primera vista. Solo una vez.
    Connections {
        target: nucleo
        enabled: verAlArrancar && !ventana.visorAbierto
        function onVistaNueva() {
            if (modelo.total === 0) return
            modelo.elegir(0)
            ventana.visorAbierto = true
        }
    }

    // Guion: recorre la interfaz solo y deja una captura de cada paso. No es
    // una demo bonita, es la forma de revisar diseño y comportamiento juntos
    // sin una persona delante haciendo clics.
    Item {
        id: guionista
        property int paso: 0
        property string carpeta: ""
        readonly property string etiqueta: "rótulo"
        property real escalaAntes: 1
        property string temaAntes: ""
        property string borrarPilaAntes: ""

        Timer {
            id: reloj
            interval: 900
            running: guion.length > 0 && modelo.total > 0
            repeat: true
            onTriggered: guionista.siguiente()
        }

        function siguiente() {
            paso += 1
            switch (paso) {
            case 1:
                app.capturar(guion + "1-malla-justificada.png")
                break
            case 2:
                modelo.elegir(4)
                modelo.alternar(5)
                modelo.alternar(11)
                break
            case 3:
                app.capturar(guion + "2-seleccion-e-inspector.png")
                nucleo.estrellas(modelo.seleccion, 4)
                break
            case 4:
                app.capturar(guion + "3-estrellas-puestas.png")
                nucleo.etiquetar(modelo.seleccion, [guionista.etiqueta], [])
                break
            case 5:
                app.capturar(guion + "4-etiquetas-en-lote.png")
                inspector.escribirEtiqueta(guionista.etiqueta.substring(0, 3))
                break
            case 6:
                app.capturar(guion + "5-autocompletado.png")
                inspector.escribirEtiqueta("")
                ventana.filtrarPorEtiqueta(guionista.etiqueta)
                break
            case 7:
                app.capturar(guion + "6-filtrado-por-etiqueta.png")
                ventana.filtrarPorEtiqueta(guionista.etiqueta)
                break
            case 8:
                // Uno solo: la nota es de un elemento, y el panel lo dice
                // escondiéndola cuando hay varios.
                modelo.elegir(4)
                nucleo.nota(modelo.idDe(4), "para el moodboard de otoño")
                break
            case 9:
                app.capturar(guion + "7-nota.png")
                nucleo.crearCarpeta("Moodboard", "")
                break
            case 10:
                if (nucleo.carpetas.length > 0) {
                    guionista.carpeta = nucleo.carpetas[0].id
                    nucleo.moverAcarpeta(modelo.seleccion, guionista.carpeta)
                }
                break
            case 11:
                app.capturar(guion + "8-carpeta-con-tres.png")
                ventana.irACarpeta(guionista.carpeta)
                break
            case 12:
                app.capturar(guion + "9-dentro-de-la-carpeta.png")
                ventana.visorAbierto = true
                break
            case 13:
                app.capturar(guion + "10-visor.png")
                ventana.visorAbierto = false
                ventana.irACarpeta("")
                break
            case 14:
                // Elegir en el paso siguiente y no aquí: la vista nueva llega
                // por el bus, así que elegir en el mismo paso en que se pide
                // señala filas de la vista vieja.
                modelo.elegir(4)
                modelo.alternar(5)
                nucleo.papelera(modelo.seleccion, true)
                break
            case 15:
                app.capturar(guion + "11-tirados.png")
                ventana.verPapelera(true)
                break
            case 16:
                app.capturar(guion + "12-la-papelera.png")
                ventana.pedirVaciarPapelera()
                break
            case 17:
                app.capturar(guion + "13-lo-que-no-tiene-vuelta.png")
                confirmacion.abierto = false
                ventana.verPapelera(false)
                break
            case 18:
                ventana.textoBusqueda = "tipo:imagen estrellas:>=3"
                ventana.consultar()
                break
            case 19:
                app.capturar(guion + "14-filtros.png")
                ventana.textoBusqueda = ""
                ventana.consultar()
                disposicion.modo = 0
                break
            case 20:
                app.capturar(guion + "15-cuadricula.png")
                break
            // A partir de aquí el guion se limpia lo suyo con el propio
            // deshacer: la carpeta, la papelera, la nota, la etiqueta y las
            // estrellas. Si no, cada pasada dejaría rastro y la siguiente
            // mediría otra cosa —y de paso se comprueba que la pila deshace
            // seis cosas seguidas sin equivocarse de orden.
            // Los ajustes y el clic derecho. Cambian preferencias de verdad, así
            // que se devuelven a como estaban al acabar.
            case 21:
                guionista.escalaAntes = ajustes.escala
                guionista.temaAntes = ajustes.tema
                modelo.elegir(0)
                ventana.abrirMenuElemento(ventana.width * 0.4, ventana.height * 0.35)
                break
            case 22:
                app.capturar(guion + "17-menu-del-clic-derecho.png")
                desplegable.cerrar()
                // Una pista de la barra encima de la malla: antes se metía debajo.
                ventana.pistas.mostrar(superior.cajaBusqueda, qsTr("modo seguro: lo +18 sale difuminado"))
                break
            case 23:
                app.capturar(guion + "18-pista-encima-de-la-malla.png")
                ventana.pistas.ocultar(superior.cajaBusqueda)
                ventana.abrirAjustes("general")
                break
            case 24:
                app.capturar(guion + "19-ajustes.png")
                ajustes.escala = 1.2
                ajustes.tema = "papel"
                break
            case 25:
                app.capturar(guion + "20-ajustes-papel-120.png")
                ventana.abrirAjustes("acerca")
                break
            case 26:
                app.capturar(guion + "21-acerca-de.png")
                panelAjustes.cerrar()
                ajustes.escala = guionista.escalaAntes
                ajustes.tema = guionista.temaAntes
                break
            // Las pilas: sacar una versión ligera y tirar la principal, que
            // pregunta qué hacer con sus versiones. La versión se va con el
            // deshacer del final, como todo lo demás.
            case 27:
                modelo.elegir(0)
                crearVersion.abrir(modelo.idDe(0), modelo.nombreDe(0), modelo.anchoDe(0), modelo.altoDe(0))
                break
            case 28:
                app.capturar(guion + "22-crear-version.png")
                crearVersion.crear()
                break
            case 29:
                guionista.borrarPilaAntes = ajustes.borrarPila
                ajustes.borrarPila = ""
                modelo.elegir(0)
                ventana.tirar()
                break
            case 30:
                app.capturar(guion + "23-tirar-una-pila.png")
                preguntaPila.abierto = false
                ajustes.borrarPila = guionista.borrarPilaAntes
                break
            // Una versión en el visor: no está en la malla, así que se pinta
            // por su ruta. Por id se quedaba en negro.
            case 31:
                ventana.visorAbierto = true
                break
            case 32: {
                const p = visor.pila
                for (let i = p.length - 1; i >= 0; i--)
                    if (!p[i].principal) { visor.idVersion = p[i].id; break }
                break
            }
            case 33:
                app.capturar(guion + "24-visor-una-version.png")
                ventana.visorAbierto = false
                break
            // La pregunta de después de importar, con una pareja de verdad de
            // la biblioteca: la primera imagen y la segunda.
            case 34:
                sugerencia.mostrar([{
                    nuevo: modelo.idDe(1), nombre_nuevo: modelo.nombreDe(1), peso_nuevo: 18000,
                    existente: modelo.idDe(0), nombre_existente: modelo.nombreDe(0), peso_existente: 52000
                }])
                break
            case 35:
                app.capturar(guion + "25-ya-la-tenias.png")
                sugerencia.mostrar([])
                break
            // Quitar el fondo, si hay con qué: el programa y el modelo. El guion
            // no baja nada —las pasadas automáticas no tocan la red—, así que
            // sin el modelo puesto de antes estos pasos se saltan.
            case 36:
                if (!recorte.hayPrograma || !recorte.hayModelo) {
                    guionista.paso = 40
                    break
                }
                modelo.elegir(0)
                ventana.quitarFondo()
                break
            case 37:
                // Esperar a que acabe: se vuelve a este paso mientras quede algo.
                if (recorte.pendientes > 0) guionista.paso -= 1
                break
            case 38:
                ventana.visorAbierto = true
                break
            case 39: {
                const p = visor.pila
                for (let i = 0; i < p.length; i++)
                    if (p[i].receta === "sin fondo") { visor.idVersion = p[i].id; break }
                break
            }
            case 40:
                if (ventana.visorAbierto) {
                    app.capturar(guion + "26-sin-fondo.png")
                    ventana.visorAbierto = false
                }
                break
            case 41:
                if (guionista.carpeta.length > 0) nucleo.borrarCarpeta(guionista.carpeta)
                break
            default:
                if (nucleo.queSeDeshace.length > 0) {
                    nucleo.deshacer()
                    reloj.interval = 300
                    return
                }
                app.capturar(guion + "16-todo-deshecho.png")
                reloj.running = false
                Qt.quit()
            }
        }
    }

    // Banco de edición en lote: la puerta de M2. Etiqueta N elementos mientras
    // la malla se está desplazando, que es la única forma honrada de comprobar
    // «sin congelar la interfaz»: medir el hilo del núcleo por su cuenta diría
    // que va rápido aunque la ventana se quedara quieta.
    Item {
        id: bancoLote
        property bool lanzado: false
        property real t0: 0
        property real tSeleccion: 0
        // Los fotogramas de la ventana en la que el lote está en marcha, que es
        // lo único que la puerta de M2 pregunta. Medir la media de los doce
        // segundos enteros diluiría justo lo que se quiere ver.
        property real peor: 0
        property int malos: 0
        property int cuantos: 0
        property real yAntes: 0

        Connections {
            target: nucleo
            enabled: pruebaLote > 0
            function onVistaNueva(n) {
                if (bancoLote.lanzado || n < pruebaLote) return
                bancoLote.lanzado = true
                // Un segundo de desplazamiento antes de tocar nada: así el peor
                // fotograma del arranque no se cuela en la medida del lote.
                arranque.start()
            }
            function onAviso(mensaje, error) {
                if (!bancoLote.lanzado || bancoLote.t0 === 0) return
                console.log("\nbanco de edición en lote")
                console.log("  elegir " + pruebaLote + "        "
                            + bancoLote.tSeleccion.toFixed(1) + " ms")
                console.log("  etiquetar           "
                            + (banco.transcurridos() * 1000 - bancoLote.t0).toFixed(1) + " ms")
                console.log("  respuesta           " + mensaje)
                console.log("  posición al empezar " + bancoLote.yAntes.toFixed(0))
                console.log("  posición al acabar  " + malla.contentY.toFixed(0))
                console.log("  fotogramas          " + bancoLote.cuantos)
                console.log("  peor fotograma      " + bancoLote.peor.toFixed(1) + " ms")
                console.log("  por encima de 16,6  " + bancoLote.malos)
                bancoLote.t0 = 0
                // Deshacerlo al terminar: un banco que deja diez mil elementos
                // etiquetados cambia la biblioteca que mide, y la siguiente
                // pasada ya no mide lo mismo.
                nucleo.deshacer()
            }
        }

        Timer {
            id: arranque
            interval: 1000
            onTriggered: {
                const antes = banco.transcurridos() * 1000
                modelo.elegirPrimeros(pruebaLote)
                bancoLote.tSeleccion = banco.transcurridos() * 1000 - antes
                bancoLote.t0 = banco.transcurridos() * 1000
                bancoLote.yAntes = malla.contentY
                nucleo.etiquetar(modelo.seleccion, ["banco-lote"], [])
            }
        }
    }

    // Recorrido automático, el mismo que midió el spike. Mide el programa de
    // verdad, con su barra lateral y su inspector puestos.
    FrameAnimation {
        running: banco.activo
        onTriggered: {
            const t = banco.transcurridos()
            if (t > banco.segundos) {
                running = false
                app.terminar(qsTr("banco de pruebas"))
                return
            }
            if (bancoLote.t0 > 0) {
                const ms = frameTime * 1000
                bancoLote.cuantos += 1
                if (ms > bancoLote.peor) bancoLote.peor = ms
                if (ms > 16.6) bancoLote.malos += 1
            }
            const recorrido = Math.max(1, malla.contentHeight - malla.height)
            const v = (recorrido / banco.segundos) * 2.0
            const dir = Math.floor(t / (banco.segundos / 2)) % 2 === 0 ? 1 : -1
            malla.contentY = Math.max(0, Math.min(recorrido, malla.contentY + v * frameTime * dir))
        }
    }

    // Las pistas de los botones, encima de todo: ver `Pista.qml`.
    Pista {
        id: capaPistas
    }
    readonly property Item pistas: capaPistas
}
