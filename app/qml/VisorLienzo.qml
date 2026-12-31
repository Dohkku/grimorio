// Un lienzo abierto: una mesa donde se colocan elementos de la biblioteca.
//
// Las piezas son punteros (ver lienzo.rs): aquí se mueven, se agrandan y se
// quitan, y ningún original se entera. Se guarda solo, un momento después de
// cada cambio, y al cerrar se rehace la miniatura con la que sale en la
// galería.
//
//   arrastrar           mover lo elegido; en el hueco, elegir con un recuadro
//   rueda               acercar y alejar donde está el ratón
//   Espacio o el botón
//   de en medio         mover la mesa
//   doble clic          en el hueco, una nota; en una nota, cambiarla
//   Supr                quitar del lienzo
//   Ctrl+Z · Ctrl+Y     deshacer y rehacer, solo lo de este lienzo
//   Ctrl+A · F          elegir todo · ver todo
//   doble clic en una   verla de cerca; otra vez, volver a verlo todo
//   O · Mayús+O         ordenar en mosaico · juntar sin cambiar tamaños
//   P                   parar los vídeos, o ponerlos en marcha
//   G · H               en gris (sin nada elegido, todo) · en espejo
//   Esc                 cerrar
//
// El ratón lo atiende una sola zona que mira qué pieza hay debajo, en vez de
// una por pieza: con cientos de piezas es bastante más ligero, y así arrastrar
// varias, el recuadro y la mesa son el mismo gesto con distinto final.
import QtQuick
import "acomodar.js" as Acomodar

FocusScope {
    id: lienzo
    visible: abierto

    property bool abierto: false
    property string idLienzo: ""
    property string nombre: ""
    /// Ha llegado del núcleo. Antes no se guarda nada: se guardaría vacío.
    property bool listo: false
    /// Hay cambios sin guardar, y si ha cambiado algo desde que se abrió.
    property bool sucio: false
    property bool tocado: false

    readonly property real zoomMin: 0.05
    readonly property real zoomMax: 6
    property real zoom: 1
    property real mesaX: 0
    property real mesaY: 0

    property var elegidas: ({})
    readonly property int cuantas: Object.keys(elegidas).length
    /// La nota que se está escribiendo, o -1.
    property int nota: -1
    property bool espacio: false

    /// Cómo es cada elemento apuntado, por id: lo da el núcleo.
    property var elementos: ({})
    property var atras: []
    property var delante: []

    ListModel { id: piezas }
    onZoomChanged: videos.repartir()
    onMesaXChanged: videos.repartir()
    onMesaYChanged: videos.repartir()
    onElegidasChanged: videos.repartir()
    VideosLienzo {
        id: videos
        candidatas: function () {
            let v = []
            if (!lienzo.abierto) return v
            for (let i = 0; i < pintadas.count; i++) {
                const p = pintadas.itemAt(i)
                if (!p || !p.foto.esVideo) continue
                const x = lienzo.mesaX + p.x * lienzo.zoom, y = lienzo.mesaY + p.y * lienzo.zoom
                const w = p.width * lienzo.zoom, h = p.height * lienzo.zoom
                if (x < mesa.width && y < mesa.height && x + w > 0 && y + h > 0 && w > 30)
                    v.push({ pieza: p.foto, primero: p.puesta, lado: w * h })
            }
            return v
        }
    }
    readonly property bool hayVideos: {
        for (let i = 0; i < piezas.count; i++) {
            const e = elementos[piezas.get(i).pid]
            if (e && e.movil !== "") return true
        }
        return false
    }
    function pararVideos() {
        videos.parados = !videos.parados
    }
    function vaciar() {
        videos.soltar()
        piezas.clear()
    }
    function poner(p) {
        piezas.append({ pid: p.pid || "", texto: p.texto || "", px: p.px, py: p.py, pw: p.pw,
                        gris: p.gris === true, espejo: p.espejo === true })
    }
    /// Todo en gris, solo para mirar: no se guarda con el lienzo.
    property bool todoGris: false
    /// La pieza que se está viendo de cerca, o -1.
    property int cerca: -1

    /// Está cargado y a la vista.
    signal preparado()

    function abrir(id, titulo) {
        if (abierto) cerrar()
        idLienzo = id
        nombre = titulo
        listo = false
        sucio = tocado = false
        elementos = ({})
        elegidas = ({})
        atras = []
        delante = []
        nota = -1
        todoGris = false
        vaciar()
        abierto = true
        forceActiveFocus()
        nucleo.abrirLienzo(id)
    }

    function cerrar() {
        if (!abierto) return
        soltarNota()
        guardado.stop()
        if (listo && tocado) nucleo.guardarLienzo(idLienzo, comoLista(), true)
        sucio = tocado = false
        abierto = false
        listo = false
        vaciar()
        propuestas.clear()
        datosPropuestas = []
        sitios = []
    }

    /// Lo que se guarda: solo el puntero y el sitio.
    function comoLista() {
        let v = []
        for (let i = 0; i < piezas.count; i++) {
            const p = piezas.get(i)
            const r = function (n) { return Math.round(n * 10) / 10 }
            const o = { x: r(p.px), y: r(p.py), w: r(p.pw) }
            if (p.pid.length > 0) o.id = p.pid
            else o.texto = p.texto
            if (p.gris) o.gris = true
            if (p.espejo) o.espejo = true
            v.push(o)
        }
        return v
    }

    function cargar(lista) {
        nota = -1
        elegidas = ({})
        vaciar()
        for (let i = 0; i < lista.length; i++) {
            const p = lista[i]
            poner({ pid: p.id, texto: p.texto, px: p.x, py: p.y, pw: p.w, gris: p.gris, espejo: p.espejo })
        }
    }

    Connections {
        target: nucleo
        function onLienzo(id, lista, els) {
            if (!lienzo.abierto) return
            if (id.length > 0 && id !== lienzo.idLienzo) return
            const e = Object.assign({}, lienzo.elementos)
            for (let i = 0; i < els.length; i++) e[els[i].id] = els[i]
            lienzo.elementos = e
            if (id.length === 0) {
                const s = lienzo.sitios
                lienzo.sitios = s.filter(function (x) { return e[x.id] === undefined })
                for (let i = 0; i < s.length; i++)
                    if (e[s[i].id] !== undefined) lienzo.ponerEn(s[i].id, s[i].x, s[i].y, s[i].w)
                lienzo.colocarPendientes()
                return
            }
            lienzo.cargar(lista)
            lienzo.listo = true
            lienzo.verTodo()
            lienzo.preparado()
        }
        // Lo soltado desde fuera: primero entra en la biblioteca, como
        // cualquier otra cosa, y cuando está dentro se apunta aquí.
        function onImportado(r) {
            if (!lienzo.abierto || r.etiqueta !== "lienzo:" + lienzo.idLienzo) return
            const todos = r.nuevos.concat(r.repetidos)
            lienzo.ponerCuandoSepa(todos.map(function (x) { return x.id }))
            if (r.fallos.length > 0) estado.avisar(r.fallos[0], true)
        }
    }

    property var pendientes: []
    function ponerCuandoSepa(ids) {
        if (ids.length === 0) return
        pendientes = pendientes.concat(ids)
        nucleo.piezasDe(ids)
    }
    property point caida: Qt.point(0, 0)
    function colocarPendientes() {
        const ids = pendientes.filter(function (id) { return lienzo.elementos[id] !== undefined })
        pendientes = pendientes.filter(function (id) { return ids.indexOf(id) < 0 })
        if (ids.length === 0) return
        apuntar()
        const n = Math.ceil(Math.sqrt(ids.length))
        let hasta = Array(n).fill(caida.y), e = {}
        for (let i = 0; i < ids.length; i++) {
            const c = hasta.indexOf(Math.min.apply(null, hasta))
            poner({ pid: ids[i], px: caida.x + c * 280, py: hasta[c], pw: 260 })
            hasta[c] += 260 * elementos[ids[i]].proporcion + 20
            e[piezas.count - 1] = true
        }
        elegidas = e
        cambiado()
    }

    /// Un elemento en un sitio de la mesa. Sin saber aún cómo es, espera.
    function ponerEn(id, x, y, w) {
        if (elementos[id] === undefined) {
            sitios = sitios.concat([{ id: id, x: x, y: y, w: w }])
            nucleo.piezasDe([id])
            return
        }
        apuntar()
        poner({ pid: id, px: x, py: y, pw: w })
        let e = {}
        e[piezas.count - 1] = true
        elegidas = e
        cambiado()
    }
    property var sitios: []
    /// Un sitio a la vista que no pise nada, para lo que se pone con un clic.
    function huecoLibre(proporcion) {
        const w = 260, h = w * proporcion, aire = 20
        const libre = function (x, y) {
            for (let i = 0; i < piezas.count; i++) {
                const p = piezas.get(i)
                if (x < p.px + anchoDe(i) + aire && x + w + aire > p.px && y < p.py + altoDe(i) + aire && y + h + aire > p.py) return false
            }
            for (let i = 0; i < propuestas.count; i++) {
                const p = propuestas.get(i)
                if (x < p.px + 240 + aire && x + w + aire > p.px && y < p.py + 240 * p.proporcion + aire && y + h + aire > p.py) return false
            }
            return true
        }
        // A la vista, y de los que hay, el más cercano al centro: así cae junto
        // a lo demás. Si está todo lleno, a la derecha de lo que haya.
        const x0 = -mesaX / zoom + aire, y0 = -mesaY / zoom + aire
        const cx = x0 + aLaVista / zoom / 2 - w / 2, cy = y0 + mesa.height / zoom / 2 - h / 2
        let mejor = null, cuanto = Infinity
        for (let y = y0; y + h < y0 + mesa.height / zoom - aire * 2; y += 40) {
            for (let x = x0; x + w < x0 + aLaVista / zoom - aire * 2; x += 40) {
                const d = (x - cx) * (x - cx) + (y - cy) * (y - cy)
                if (d < cuanto && libre(x, y)) { mejor = Qt.point(x, y); cuanto = d }
            }
        }
        if (mejor !== null) return mejor
        let derecha = 0
        for (let i = 0; i < piezas.count; i++) derecha = Math.max(derecha, piezas.get(i).px + anchoDe(i))
        for (let i = 0; i < propuestas.count; i++) derecha = Math.max(derecha, propuestas.get(i).px + 240)
        let y = 0
        while (!libre(derecha + 40, y)) y += 40
        return Qt.point(derecha + 40, y)
    }
    /// De un punto de la ventana a la mesa.
    function enMesaDesde(x, y) {
        const p = mesa.mapFromItem(null, x, y)
        return Qt.point((p.x - mesaX) / zoom, (p.y - mesaY) / zoom)
    }
    /// Los elementos elegidos, o todos si no hay ninguno, para buscar a partir
    /// de ellos.
    function deQue() {
        const v = cuantas > 0 ? indices() : Array.from({ length: piezas.count }, function (_, i) { return i })
        return v.map(function (i) { return elementos[piezas.get(i).pid] }).filter(function (e) { return e !== undefined })
    }

    // --------------------------------------------------------- propuestas
    //
    // Lo que trae una idea: se ve en la mesa, más tenue, y no es de nadie hasta
    // que se acepta. Aceptarla la guarda en la biblioteca y la deja puesta. No
    // se guardan con el lienzo: cerrarlo es decir que no a las que queden.
    ListModel { id: propuestas }
    property var datosPropuestas: []
    function proponer(r) {
        let derecha = 0, arriba = 0
        for (let i = 0; i < piezas.count; i++) {
            const p = piezas.get(i)
            if (i === 0 || p.px + anchoDe(i) > derecha) derecha = p.px + anchoDe(i)
            if (i === 0 || p.py < arriba) arriba = p.py
        }
        const n = propuestas.count
        let y = arriba
        for (let i = n - 2; i >= 0; i -= 2) y = Math.max(y, propuestas.get(i).py + 240 * propuestas.get(i).proporcion + 20)
        datosPropuestas = datosPropuestas.concat([r])
        propuestas.append({ px: derecha + 60 + (n % 2) * 260, py: y, proporcion: r.proporcion, miniatura: r.miniatura, dato: datosPropuestas.length - 1 })
        verTodo()
    }
    function decidir(i, si) {
        const p = propuestas.get(i)
        if (si) ventana.panelDeBuscar.traerDeFuera(datosPropuestas[p.dato], p.px, p.py, 240)
        propuestas.remove(i)
    }

    // ------------------------------------------------------------ guardar
    function cambiado() {
        tocado = true
        sucio = true
        guardado.restart()
    }
    Timer {
        id: guardado
        interval: 120
        onTriggered: {
            if (!lienzo.abierto || !lienzo.listo) return
            nucleo.guardarLienzo(lienzo.idLienzo, lienzo.comoLista(), false)
            lienzo.sucio = false
        }
    }
    // Cerrar el programa con el lienzo abierto no se lleva lo último.
    Connections {
        target: Qt.application
        function onAboutToQuit() { lienzo.cerrar() }
    }

    /// Guarda cómo está todo antes de cambiarlo.
    function apuntar() {
        const v = atras.slice(-99)
        v.push(JSON.stringify(comoLista()))
        atras = v
        delante = []
    }
    function saltarA(de, a) {
        if (de.length === 0) return false
        const v = de.slice()
        const era = v.pop()
        a.push(JSON.stringify(comoLista()))
        cargar(JSON.parse(era))
        cambiado()
        return v
    }
    function deshacer() { soltarNota(); const d = delante.slice(); const v = saltarA(atras, d); if (v) { atras = v; delante = d } }
    function rehacer() { soltarNota(); const d = atras.slice(); const v = saltarA(delante, d); if (v) { delante = v; atras = d } }

    // ------------------------------------------------------------- piezas
    function altoDe(i) {
        const p = piezas.get(i)
        if (p.pid.length === 0) { const it = pintadas.itemAt(i); return it ? it.height : p.pw * 1.3 }
        const e = elementos[p.pid]
        return p.pw * (e ? e.proporcion : 0.75)
    }
    function anchoDe(i) {
        const p = piezas.get(i)
        if (p.pid.length > 0) return p.pw
        const it = pintadas.itemAt(i)
        return it ? it.width : p.pw * 8
    }
    /// La de más arriba que haya en ese punto de la mesa, o -1.
    function piezaEn(x, y) {
        for (let i = piezas.count - 1; i >= 0; i--) {
            const p = piezas.get(i)
            if (x >= p.px && y >= p.py && x <= p.px + anchoDe(i) && y <= p.py + altoDe(i)) return i
        }
        return -1
    }
    function indices() { return Object.keys(elegidas).map(Number).sort(function (a, b) { return a - b }) }

    function quitar() {
        const v = indices()
        if (v.length === 0) return
        apuntar()
        videos.soltar()
        elegidas = ({})
        for (let k = v.length - 1; k >= 0; k--) piezas.remove(v[k])
        videos.repartir()
        cambiado()
    }
    function alFrente(si) {
        const v = indices()
        if (v.length === 0) return
        apuntar()
        elegidas = ({})
        if (si) for (let k = 0; k < v.length; k++) piezas.move(v[k] - k, piezas.count - 1, 1)
        else for (let k = 0; k < v.length; k++) piezas.move(v[k], k, 1)
        let e = {}
        for (let k = 0; k < v.length; k++) e[si ? piezas.count - v.length + k : k] = true
        elegidas = e
        cambiado()
    }
    function elegirTodo() {
        let e = {}
        for (let i = 0; i < piezas.count; i++) e[i] = true
        elegidas = e
    }

    // ------------------------------------------------------------ ordenar
    /// Las elegidas, o todas si no hay al menos dos.
    function cuales() {
        if (cuantas > 1) return indices()
        let v = []
        for (let i = 0; i < piezas.count; i++) v.push(i)
        return v
    }
    /// Mueve piezas a la vez y a la vista: se ve de dónde sale cada una.
    property bool moviendose: false
    Timer { id: finMovimiento; interval: 340 * tema.ritmo; onTriggered: lienzo.moviendose = false }

    /// Coloca las imágenes: "mosaico", llenando filas sin huecos; "juntas", sin
    /// tocarles el tamaño; "altura", todas igual de altas. Las notas van debajo,
    /// para que ninguna imagen las tape.
    function ordenar(como) {
        const v = cuales()
        const cajas = v.map(function (i) {
            const p = piezas.get(i)
            return { i: i, nota: p.pid.length === 0, x: p.px, y: p.py, w: anchoDe(i), h: altoDe(i) }
        })
        let fotos = cajas.filter(function (c) { return !c.nota })
        const notas = cajas.filter(function (c) { return c.nota })
        if (fotos.length < 2) return
        fotos = Acomodar.lectura(fotos).map(function (k) { return fotos[k] })
        const x0 = Math.min.apply(null, cajas.map(function (c) { return c.x }))
        const y0 = Math.min.apply(null, cajas.map(function (c) { return c.y }))
        const area = fotos.reduce(function (a, c) { return a + c.w * c.h }, 0)
        const aspecto = Math.max(0.5, Math.min(2.5, aLaVista / Math.max(1, mesa.height)))
        let sitios
        if (como === "mosaico") {
            sitios = Acomodar.mosaico(fotos.map(function (c) { return c.w / c.h }), area, aspecto)
        } else {
            if (como === "altura") {
                // La altura con la que siguen ocupando lo mismo entre todas.
                const h = Math.sqrt(area / fotos.reduce(function (a, c) { return a + c.w / c.h }, 0))
                for (let k = 0; k < fotos.length; k++) { fotos[k].w = fotos[k].w / fotos[k].h * h; fotos[k].h = h }
            }
            sitios = Acomodar.juntar(fotos, aspecto)
        }
        apuntar()
        cerca = -1
        finMovimiento.restart()
        moviendose = true
        let abajo = 0
        for (let k = 0; k < fotos.length; k++) {
            const c = fotos[k], w = sitios[k].w || c.w
            piezas.setProperty(c.i, "px", x0 + sitios[k].x)
            piezas.setProperty(c.i, "py", y0 + sitios[k].y)
            piezas.setProperty(c.i, "pw", w)
            abajo = Math.max(abajo, sitios[k].y + w * c.h / c.w)
        }
        let x = 0
        const aire = Math.sqrt(area) * 0.03
        for (let k = 0; k < notas.length; k++) {
            piezas.setProperty(notas[k].i, "px", x0 + x)
            piezas.setProperty(notas[k].i, "py", y0 + abajo + aire)
            x += notas[k].w + aire
        }
        cambiado()
        if (cuantas < 2) verTodo()
    }

    /// Pone o quita `que` ("gris" o "espejo") a las imágenes elegidas: si ya lo
    /// tienen todas, se quita.
    function alternarEn(que) {
        const v = indices().filter(function (i) { return piezas.get(i).pid.length > 0 })
        if (v.length === 0) return
        const si = v.some(function (i) { return !piezas.get(i)[que] })
        apuntar()
        for (let k = 0; k < v.length; k++) piezas.setProperty(v[k], que, si)
        cambiado()
    }
    function agrisar() {
        if (cuantas > 0) alternarEn("gris")
        else todoGris = !todoGris
    }

    /// Una pieza llenando la mesa; si ya lo hace, de vuelta a verlo todo.
    function verDeCerca(i) {
        if (cerca === i) { verTodo(); return }
        const p = piezas.get(i), w = anchoDe(i), h = altoDe(i), aire = tema.fuente * 2
        zoom = Math.max(zoomMin, Math.min(zoomMax, (aLaVista - aire * 2) / w, (mesa.height - aire * 2) / h))
        mesaX = aLaVista / 2 - (p.px + w / 2) * zoom
        mesaY = mesa.height / 2 - (p.py + h / 2) * zoom
        cerca = i
    }

    /// Lo que el panel de buscar no tapa.
    readonly property real aLaVista: mesa.width - (ventana.panelDeBuscar.abierto ? ventana.panelDeBuscar.width + tema.margen : 0)
    function verTodo() {
        cerca = -1
        if (piezas.count === 0) {
            zoom = 1
            mesaX = mesa.width / 2
            mesaY = mesa.height / 2
            return
        }
        let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity
        for (let i = 0; i < piezas.count; i++) {
            const p = piezas.get(i)
            x0 = Math.min(x0, p.px); y0 = Math.min(y0, p.py)
            x1 = Math.max(x1, p.px + anchoDe(i)); y1 = Math.max(y1, p.py + altoDe(i))
        }
        for (let i = 0; i < propuestas.count; i++) {
            const p = propuestas.get(i)
            x1 = Math.max(x1, p.px + 240); y1 = Math.max(y1, p.py + 240 * p.proporcion)
        }
        const aire = tema.fuente * 4
        zoom = Math.max(zoomMin, Math.min(1.5, (aLaVista - aire * 2) / (x1 - x0), (mesa.height - aire * 2) / (y1 - y0)))
        mesaX = (aLaVista - (x1 - x0) * zoom) / 2 - x0 * zoom
        mesaY = (mesa.height - (y1 - y0) * zoom) / 2 - y0 * zoom
    }
    function acercar(factor, x, y) {
        const z = Math.max(zoomMin, Math.min(zoomMax, zoom * factor))
        mesaX = x - (x - mesaX) * z / zoom
        mesaY = y - (y - mesaY) * z / zoom
        zoom = z
        cerca = -1
    }

    // -------------------------------------------------------------- notas
    /// Lo que había antes de ponerse a escribir, para el deshacer.
    property string antesDeNota: ""
    function escribirEn(x, y) {
        soltarNota()
        antesDeNota = JSON.stringify(comoLista())
        poner({ px: x, py: y, pw: Math.max(8, Math.round(26 / zoom)) })
        elegidas = ({})
        nota = piezas.count - 1
    }
    function cambiarNota(i) {
        soltarNota()
        antesDeNota = JSON.stringify(comoLista())
        elegidas = ({})
        nota = i
    }
    /// Deja de escribir. Una nota vacía no se queda.
    function soltarNota() {
        if (nota < 0) return
        const i = nota
        const it = pintadas.itemAt(i)
        const t = it ? it.escrito.trim() : ""
        nota = -1
        if (t.length > 0) piezas.setProperty(i, "texto", t)
        else piezas.remove(i)
        if (JSON.stringify(comoLista()) !== antesDeNota) {
            const v = atras.slice(-99)
            v.push(antesDeNota)
            atras = v
            delante = []
            cambiado()
        }
        lienzo.forceActiveFocus()
    }

    Keys.onPressed: function (e) {
        const ctrl = e.modifiers & Qt.ControlModifier
        e.accepted = true
        if (e.key === Qt.Key_Escape) {
            if (ventana.menuDesplegado) ventana.cerrarMenu()
            else if (ventana.panelDeBuscar.abierto) ventana.panelDeBuscar.cerrar()
            else if (cuantas > 0) elegidas = ({})
            else cerrar()
        } else if (e.key === Qt.Key_Delete || e.key === Qt.Key_Backspace) quitar()
        else if (ctrl && e.key === Qt.Key_Z) (e.modifiers & Qt.ShiftModifier) ? rehacer() : deshacer()
        else if (ctrl && e.key === Qt.Key_Y) rehacer()
        else if (ctrl && e.key === Qt.Key_A) elegirTodo()
        else if (!ctrl && e.key === Qt.Key_F) verTodo()
        else if (!ctrl && e.key === Qt.Key_O) ordenar((e.modifiers & Qt.ShiftModifier) ? "juntas" : "mosaico")
        else if (!ctrl && e.key === Qt.Key_G) agrisar()
        else if (!ctrl && e.key === Qt.Key_P) pararVideos()
        else if (!ctrl && e.key === Qt.Key_H) alternarEn("espejo")
        else if (e.key === Qt.Key_Space) espacio = true
        else e.accepted = false
    }
    Keys.onReleased: function (e) { if (e.key === Qt.Key_Space && !e.isAutoRepeat) espacio = false }

    // ------------------------------------------------------------ la mesa
    Rectangle { anchors.fill: parent; color: tema.base }

    Item {
        id: mesa
        anchors { left: parent.left; right: parent.right; top: barra.bottom; bottom: parent.bottom }
        clip: true

        Item {
            x: lienzo.mesaX
            y: lienzo.mesaY
            scale: lienzo.zoom
            transformOrigin: Item.TopLeft

            Repeater {
                id: pintadas
                model: piezas
                delegate: Item {
                    id: pieza
                    required property int index
                    required property string pid
                    required property string texto
                    required property real px
                    required property real py
                    required property real pw
                    required property bool gris
                    required property bool espejo
                    readonly property bool esNota: pid.length === 0
                    readonly property var el: esNota ? undefined : lienzo.elementos[pid]
                    readonly property bool puesta: lienzo.elegidas[index] === true
                    /// Lo escrito ahora mismo, se haya guardado o no.
                    readonly property string escrito: letras.text
                    x: px
                    y: py
                    width: esNota ? letras.width : pw
                    height: esNota ? letras.height : pw * (el ? el.proporcion : 0.75)
                    Behavior on x { enabled: lienzo.moviendose; NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: lienzo.moviendose; NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }
                    Behavior on width { enabled: lienzo.moviendose; NumberAnimation { duration: 260 * tema.ritmo; easing.type: Easing.OutCubic } }

                    readonly property Item foto: retrato
                    PiezaLienzo {
                        id: retrato
                        anchors.fill: parent
                        original: pieza.el ? nucleo.urlDeRuta(pieza.el.original) : ""
                        quieto: videos.parados
                        onEsVideoChanged: videos.repartir()
                        visible: !pieza.esNota
                        el: pieza.el
                        fuente: pieza.el && pieza.el.previa.length > 0 ? nucleo.urlDeRuta(pieza.el.previa) : ""
                        gris: pieza.gris || lienzo.todoGris
                        espejo: pieza.espejo
                        sabido: lienzo.listo
                        zoom: lienzo.zoom
                    }
                    TextEdit {
                        id: letras
                        visible: pieza.esNota
                        readonly property bool escribiendo: lienzo.nota === pieza.index
                        width: Math.max(implicitWidth, pieza.pw)
                        text: pieza.texto
                        textFormat: TextEdit.PlainText
                        color: tema.texto
                        selectionColor: tema.seleccion
                        selectedTextColor: tema.fondo
                        font.pixelSize: Math.max(1, Math.round(pieza.pw))
                        font.weight: Font.DemiBold
                        readOnly: !escribiendo
                        activeFocusOnPress: false
                        onEscribiendoChanged: if (escribiendo) { forceActiveFocus(); selectAll() } else deselect()
                        Component.onCompleted: if (escribiendo) forceActiveFocus()
                        Keys.onEscapePressed: lienzo.soltarNota()
                    }
                    // En tamaño de pantalla y encogido, y no con el borde partido
                    // por el zoom: por debajo de medio píxel, `Rectangle` lo da
                    // por cero y pinta el centro de negro.
                    Rectangle {
                        x: -2 / lienzo.zoom
                        y: x
                        width: pieza.width * lienzo.zoom + 4
                        height: pieza.height * lienzo.zoom + 4
                        scale: 1 / lienzo.zoom
                        transformOrigin: Item.TopLeft
                        visible: pieza.puesta || lienzo.nota === pieza.index
                        color: "transparent"
                        border.color: tema.seleccion
                        border.width: 2
                    }
                }
            }
        }

        // Encima de la zona del ratón no: los botones van aparte, abajo.
        Repeater {
            model: propuestas
            delegate: Item {
                required property int index
                required property real px
                required property real py
                required property real proporcion
                required property string miniatura
                x: lienzo.mesaX + px * lienzo.zoom
                y: lienzo.mesaY + py * lienzo.zoom
                z: 2
                width: 240 * lienzo.zoom
                height: width * proporcion
                Image {
                    anchors.fill: parent
                    source: nucleo.urlDeRuta(parent.miniatura)
                    opacity: sobrePropuesta.hovered ? 1 : 0.55
                    asynchronous: true
                    mipmap: true
                }
                Rectangle {
                    anchors.fill: parent
                    color: "transparent"
                    border.color: tema.seleccion
                    border.width: 1
                }
                HoverHandler { id: sobrePropuesta }
                Row {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: tema.fuente * 0.5 }
                    spacing: Math.round(tema.fuente * 0.3)
                    BotonIcono { icono: "mas"; discreto: false; activo: true; pista: qsTr("quedármela"); onPulsado: lienzo.decidir(index, true) }
                    BotonIcono { icono: "cerrar"; discreto: false; pista: qsTr("no"); onPulsado: lienzo.decidir(index, false) }
                }
            }
        }

        // La esquina de la que se tira para cambiar el tamaño, siempre igual
        // de grande en pantalla. Solo con una elegida.
        Rectangle {
            id: asa
            readonly property int de: lienzo.cuantas === 1 ? lienzo.indices()[0] : -1
            readonly property Item pieza: de >= 0 && de < pintadas.count ? pintadas.itemAt(de) : null
            visible: pieza !== null
            width: Math.round(tema.fuente * 1.1)
            height: width
            radius: width / 2
            color: tema.seleccion
            border.color: tema.base
            border.width: 2
            x: pieza ? lienzo.mesaX + (pieza.x + pieza.width) * lienzo.zoom - width / 2 : 0
            y: pieza ? lienzo.mesaY + (pieza.y + pieza.height) * lienzo.zoom - height / 2 : 0
        }

        Rectangle {
            id: recuadro
            visible: raton.gesto === "recuadro"
            color: tema.seleccion
            opacity: 0.18
        }

        Text {
            anchors.centerIn: parent
            visible: lienzo.listo && piezas.count === 0
            text: qsTr("Pulsa «añadir» para buscar en tu biblioteca, o suelta aquí archivos.")
            color: tema.textoTenue
            font.pixelSize: tema.fuente
        }

        MouseArea {
            id: raton
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: gesto === "mesa" ? Qt.ClosedHandCursor : lienzo.espacio ? Qt.OpenHandCursor
                       : enAsa ? Qt.SizeFDiagCursor : Qt.ArrowCursor
            /// "", "mesa", "mover", "tamano" o "recuadro".
            property string gesto: ""
            property bool enAsa: false
            property real x0: 0
            property real y0: 0
            property var antes: []
            property var yaEstaban: ({})
            property bool movido: false
            function enMesa(e) { return Qt.point((e.x - lienzo.mesaX) / lienzo.zoom, (e.y - lienzo.mesaY) / lienzo.zoom) }
            function sobreAsa(e) {
                const m = tema.fuente * 0.5
                return asa.visible && e.x >= asa.x - m && e.y >= asa.y - m
                       && e.x <= asa.x + asa.width + m && e.y <= asa.y + asa.height + m
            }

            onPressed: function (e) {
                lienzo.soltarNota()
                lienzo.forceActiveFocus()
                x0 = e.x
                y0 = e.y
                movido = false
                const p = enMesa(e)
                const i = lienzo.piezaEn(p.x, p.y)
                if (e.button === Qt.MiddleButton || (e.button === Qt.LeftButton && lienzo.espacio)) {
                    gesto = "mesa"
                    antes = [lienzo.mesaX, lienzo.mesaY]
                    return
                }
                if (e.button === Qt.LeftButton && sobreAsa(e)) {
                    gesto = "tamano"
                    antes = [asa.de, piezas.get(asa.de).pw, asa.pieza.width]
                    return
                }
                const suma = e.modifiers & (Qt.ControlModifier | Qt.ShiftModifier)
                if (i >= 0) {
                    let s = Object.assign({}, lienzo.elegidas)
                    if (suma && e.button === Qt.LeftButton) { if (s[i]) delete s[i]; else s[i] = true }
                    else if (!s[i]) { s = {}; s[i] = true }
                    lienzo.elegidas = s
                } else if (!suma) lienzo.elegidas = ({})
                if (e.button === Qt.RightButton) {
                    const g = mapToItem(ventana.contentItem, e.x, e.y)
                    lienzo.menu(g.x, g.y, p)
                    return
                }
                if (i >= 0) {
                    gesto = "mover"
                    antes = lienzo.indices().map(function (k) { const q = piezas.get(k); return [k, q.px, q.py] })
                } else {
                    gesto = "recuadro"
                    yaEstaban = Object.assign({}, lienzo.elegidas)
                    recuadro.x = e.x; recuadro.y = e.y; recuadro.width = 0; recuadro.height = 0
                }
            }
            onPositionChanged: function (e) {
                if (gesto === "") { enAsa = sobreAsa(e); return }
                const dx = e.x - x0, dy = e.y - y0
                // Un clic con la mano poco firme no es arrastrar.
                if (!movido && Math.abs(dx) + Math.abs(dy) < 4) return
                if (gesto === "mesa") {
                    lienzo.mesaX = antes[0] + dx
                    lienzo.mesaY = antes[1] + dy
                } else if (gesto === "mover") {
                    if (!movido) lienzo.apuntar()
                    for (let k = 0; k < antes.length; k++) {
                        piezas.setProperty(antes[k][0], "px", antes[k][1] + dx / lienzo.zoom)
                        piezas.setProperty(antes[k][0], "py", antes[k][2] + dy / lienzo.zoom)
                    }
                } else if (gesto === "tamano") {
                    if (!movido) lienzo.apuntar()
                    // En proporción a lo que mide: en una nota, `pw` es la letra.
                    const ancho = Math.max(12 / lienzo.zoom, antes[2] + dx / lienzo.zoom)
                    piezas.setProperty(antes[0], "pw", Math.max(4, antes[1] * ancho / antes[2]))
                } else if (gesto === "recuadro") {
                    recuadro.x = Math.min(x0, e.x); recuadro.y = Math.min(y0, e.y)
                    recuadro.width = Math.abs(dx); recuadro.height = Math.abs(dy)
                    const a = enMesa({ x: recuadro.x, y: recuadro.y })
                    const b = enMesa({ x: recuadro.x + recuadro.width, y: recuadro.y + recuadro.height })
                    let s = Object.assign({}, yaEstaban)
                    for (let k = 0; k < piezas.count; k++) {
                        const q = piezas.get(k)
                        if (q.px < b.x && q.py < b.y && q.px + lienzo.anchoDe(k) > a.x && q.py + lienzo.altoDe(k) > a.y) s[k] = true
                    }
                    lienzo.elegidas = s
                }
                movido = true
            }
            onReleased: {
                if (movido && (gesto === "mover" || gesto === "tamano")) lienzo.cambiado()
                gesto = ""
            }
            onCanceled: gesto = ""
            onDoubleClicked: function (e) {
                if (e.button !== Qt.LeftButton) return
                gesto = ""
                const p = enMesa(e)
                const i = lienzo.piezaEn(p.x, p.y)
                if (i < 0) lienzo.escribirEn(p.x, p.y)
                else if (piezas.get(i).pid.length === 0) lienzo.cambiarNota(i)
                else lienzo.verDeCerca(i)
            }
            onWheel: function (r) {
                if (gesto !== "" && gesto !== "mesa") return
                lienzo.acercar(Math.exp(r.angleDelta.y * 0.0014), r.x, r.y)
                if (gesto === "mesa") { x0 = r.x; y0 = r.y; antes = [lienzo.mesaX, lienzo.mesaY] }
            }
        }

        DropArea {
            anchors.fill: parent
            onEntered: function (c) { c.accepted = c.hasUrls }
            onDropped: function (c) {
                if (!c.hasUrls) return
                lienzo.caida = Qt.point((c.x - lienzo.mesaX) / lienzo.zoom, (c.y - lienzo.mesaY) / lienzo.zoom)
                lienzo.ponerCuandoSepa(traer.soltarCon(c.urls, "lienzo:" + lienzo.idLienzo))
                c.accept()
            }
        }
    }

    function menu(x, y, p) {
        let o = []
        const colocar = cuales().filter(function (i) { return piezas.get(i).pid.length > 0 }).length < 2 ? [] : [
            { texto: qsTr("ordenar en mosaico"), valor: "mosaico", icono: "justificado", atajo: "O" },
            { texto: qsTr("juntar sin cambiar tamaños"), valor: "juntas", icono: "cuadricula", atajo: qsTr("Mayús+O") },
            { texto: qsTr("igualar la altura"), valor: "altura", icono: "ajustar" },
            { separador: true }]
        const conFoto = indices().some(function (i) { return piezas.get(i).pid.length > 0 })
        if (cuantas > 0)
            o = (conFoto ? [{ texto: qsTr("en gris"), valor: "gris", icono: "color", atajo: "G" },
                            { texto: qsTr("en espejo"), valor: "espejo", icono: "voltear", atajo: "H" },
                            { separador: true }] : []).concat(cuantas > 1 ? colocar : [],
                [{ texto: qsTr("traer al frente"), valor: "frente", icono: "pila" },
                 { texto: qsTr("mandar al fondo"), valor: "fondo", icono: "pila" },
                 { separador: true },
                 { texto: qsTr("quitar del lienzo"), valor: "quitar", icono: "cerrar", atajo: qsTr("Supr") }])
        else
            o = colocar.concat([{ texto: qsTr("añadir imágenes…"), valor: "anadir", icono: "buscar" },
                 { texto: qsTr("escribir una nota"), valor: "nota", icono: "lapiz" },
                 { texto: todoGris ? qsTr("ver en color") : qsTr("ver todo en gris"), valor: "gris", icono: "color", atajo: "G" },
                 { texto: qsTr("ver todo"), valor: "todo", icono: "pantalla", atajo: "F" }])
        if (deQue().length > 0) {
            let con = []
            if (complementos.activos.parecidas === true) con.push({ texto: qsTr("parecidas en mi biblioteca"), valor: "parecidas", icono: "todo" })
            if (complementos.activos.fuera === true) con.push({ texto: qsTr("buscar fuera"), valor: "fuera", icono: "alambre" })
            if (complementos.activos.ideas === true) con.push({ texto: cuantas > 0 ? qsTr("ideas a partir de esto") : qsTr("ideas para este lienzo"), valor: "ideas", icono: "inteligente" })
            if (con.length > 0) o = con.concat([{ separador: true }], o)
        }
        ventana.abrirMenu(x, y, o, function (v) {
            if (v === "anadir") { ventana.panelDeBuscar.abrir("biblioteca", []); return }
            if (v === "parecidas" || v === "fuera" || v === "ideas") { ventana.panelDeBuscar.abrir(v, deQue()); return }
            lienzo.forceActiveFocus()
            if (v === "frente") alFrente(true)
            else if (v === "fondo") alFrente(false)
            else if (v === "quitar") quitar()
            else if (v === "nota") escribirEn(p.x, p.y)
            else if (v === "todo") verTodo()
            else if (v === "gris") agrisar()
            else if (v === "espejo") alternarEn("espejo")
            else if (v === "mosaico" || v === "juntas" || v === "altura") ordenar(v)
        })
    }

    // ------------------------------------------------------------ la barra
    Item {
        id: barra
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: Math.round(tema.fuente * 3.6)

        BotonIcono {
            id: volver
            anchors.verticalCenter: parent.verticalCenter
            x: tema.margen * 0.6
            altura: Math.round(tema.fuente * 2.3)
            icono: "cerrar"
            pista: qsTr("volver a la galería (Esc)")
            onPulsado: lienzo.cerrar()
        }
        TextInput {
            id: titulo
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: volver.right
            anchors.leftMargin: tema.hueco
            width: Math.min(Math.max(implicitWidth, tema.fuente * 3), barra.width * 0.5)
            clip: true
            text: lienzo.nombre
            color: tema.texto
            selectionColor: tema.seleccion
            selectedTextColor: tema.fondo
            font.pixelSize: Math.round(tema.fuente * 1.2)
            font.weight: Font.DemiBold
            onAccepted: lienzo.forceActiveFocus()
            Keys.onEscapePressed: { text = lienzo.nombre; lienzo.forceActiveFocus() }
            onActiveFocusChanged: {
                if (activeFocus) return
                const t = text.trim()
                if (t.length > 0 && t !== lienzo.nombre && lienzo.idLienzo.length > 0) {
                    lienzo.nombre = t
                    nucleo.renombrar(lienzo.idLienzo, t)
                }
                text = Qt.binding(function () { return lienzo.nombre })
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: titulo.right
            anchors.leftMargin: tema.hueco
            text: lienzo.cuantas > 1 ? qsTr("%1 elegidas").arg(lienzo.cuantas) : ""
            color: tema.textoTenue
            font.pixelSize: tema.fuente
        }
        Row {
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: tema.margen * 0.6
            spacing: Math.round(tema.hueco * 0.4)
            Boton {
                anchors.verticalCenter: parent.verticalCenter
                altura: Math.round(tema.fuente * 2.1)
                icono: "buscar"
                texto: qsTr("añadir")
                activo: ventana.panelDeBuscar.abierto
                onPulsado: ventana.panelDeBuscar.abierto ? ventana.panelDeBuscar.cerrar() : ventana.panelDeBuscar.abrir("biblioteca", lienzo.deQue())
            }
            Boton {
                anchors.verticalCenter: parent.verticalCenter
                altura: Math.round(tema.fuente * 2.1)
                icono: "justificado"
                texto: qsTr("ordenar")
                enabled: piezas.count > 1
                opacity: enabled ? 1 : 0.35
                pista: qsTr("en mosaico, sin huecos (O)")
                onPulsado: { lienzo.ordenar("mosaico"); lienzo.forceActiveFocus() }
            }
            Boton {
                anchors.verticalCenter: parent.verticalCenter
                altura: Math.round(tema.fuente * 2.1)
                icono: "flotar"
                texto: qsTr("flotar")
                pista: qsTr("el lienzo en una ventana siempre encima de las demás")
                onPulsado: { flotantes.abrirLienzo(lienzo.idLienzo, lienzo.nombre); lienzo.forceActiveFocus() }
            }
            BotonIcono {
                icono: "video"
                visible: lienzo.hayVideos
                activo: !videos.parados
                pista: videos.parados ? qsTr("poner los vídeos en marcha (P)") : qsTr("parar los vídeos (P)")
                onPulsado: { lienzo.pararVideos(); lienzo.forceActiveFocus() }
            }
            BotonIcono {
                icono: "restablecer"
                enabled: lienzo.atras.length > 0
                opacity: enabled ? 1 : 0.35
                pista: qsTr("deshacer (Ctrl+Z)")
                onPulsado: { lienzo.deshacer(); lienzo.forceActiveFocus() }
            }
            BotonIcono {
                icono: "rehacer"
                enabled: lienzo.delante.length > 0
                opacity: enabled ? 1 : 0.35
                pista: qsTr("rehacer (Ctrl+Y)")
                onPulsado: { lienzo.rehacer(); lienzo.forceActiveFocus() }
            }
            BotonIcono {
                icono: "pantalla"
                pista: qsTr("ver todo (F)")
                onPulsado: { lienzo.verTodo(); lienzo.forceActiveFocus() }
            }
            Boton {
                anchors.verticalCenter: parent.verticalCenter
                discreto: true
                altura: Math.round(tema.fuente * 1.8)
                texto: Math.round(lienzo.zoom * 100) + " %"
                pista: qsTr("al 100 %")
                onPulsado: { lienzo.acercar(1 / lienzo.zoom, mesa.width / 2, mesa.height / 2); lienzo.forceActiveFocus() }
            }
        }
    }
}
