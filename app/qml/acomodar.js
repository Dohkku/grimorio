// Dónde va cada pieza de un lienzo al ordenarlo. Solo cuentas: ni piezas ni
// mesa, para poder probarlas solas.
.pragma library

/// En qué orden se leen unas cajas `{x, y, w, h}` puestas a mano: por filas, de
/// arriba abajo, y en cada una de izquierda a derecha. Ordenar parte de aquí,
/// así que lo que estaba junto sigue junto.
function lectura(cajas) {
    var v = cajas.map(function (c, i) { return { i: i, x: c.x, medio: c.y + c.h / 2, y: c.y, h: c.h } })
    v.sort(function (a, b) { return a.medio - b.medio || a.x - b.x })
    var salida = [], fila = []
    function cerrar() {
        fila.sort(function (a, b) { return a.x - b.x || a.i - b.i })
        for (var k = 0; k < fila.length; ++k) salida.push(fila[k].i)
        fila = []
    }
    var abajo = 0
    for (var i = 0; i < v.length; ++i) {
        // De otra fila si su mitad ya cae por debajo de la primera de esta.
        if (fila.length > 0 && v[i].medio > abajo) cerrar()
        if (fila.length === 0) abajo = v[i].y + v[i].h
        fila.push(v[i])
    }
    cerrar()
    return salida
}

/// Filas que llenan todas el mismo ancho, sin huecos: cambia los tamaños.
/// `formas` es ancho entre alto de cada una, por orden; `area`, lo que ocupan
/// ahora entre todas, para que el conjunto no crezca ni encoja; `aspecto`, el
/// ancho entre alto al que se quiere parecer. Devuelve `[{x, y, w}]`.
function mosaico(formas, area, aspecto) {
    var n = formas.length
    if (n === 0) return []
    var total = formas.reduce(function (a, b) { return a + b }, 0)
    // Con k filas, el alto entre el ancho es más o menos k² / total.
    var cerca = Math.sqrt(total / aspecto)
    var mejor = null, falta = Infinity
    for (var k = Math.max(1, Math.floor(cerca) - 2); k <= Math.min(n, Math.ceil(cerca) + 2); ++k) {
        var filas = repartir(formas, total, k)
        var alto = filas.reduce(function (a, f) { return a + 1 / f.suma }, 0)
        // El doble de ancho está tan mal como el doble de alto. Y una fila
        // mucho más alta que otra, también.
        var sumas = filas.map(function (f) { return f.suma })
        var d = Math.abs(Math.log(1 / alto / aspecto))
                + 0.5 * Math.log(Math.max.apply(null, sumas) / Math.min.apply(null, sumas))
        if (d < falta) { falta = d; mejor = { filas: filas, alto: alto } }
    }
    if (mejor === null) mejor = { filas: repartir(formas, total, Math.min(n, 1)), alto: 1 / total }
    var ancho = Math.sqrt(area / mejor.alto)
    var aire = ancho * 0.006
    var salida = [], y = 0, i = 0
    for (var f = 0; f < mejor.filas.length; ++f) {
        var fila = mejor.filas[f]
        var h = (ancho - aire * (fila.n - 1)) / fila.suma
        var x = 0
        for (var c = 0; c < fila.n; ++c, ++i) {
            salida.push({ x: x, y: y, w: h * formas[i] })
            x += h * formas[i] + aire
        }
        y += h + aire
    }
    return salida
}

/// Reparte por orden en `k` filas de suma parecida, ninguna vacía.
function repartir(formas, total, k) {
    var filas = [], suma = 0, n = 0, llevo = 0
    for (var i = 0; i < formas.length; ++i) {
        var quedan = k - filas.length
        var meta = (total - llevo) / quedan
        // Se corta donde quede más cerca de lo que toca, o si a las filas de
        // detrás les faltaría con qué llenarse.
        if (n > 0 && quedan > 1 && (suma + formas[i] / 2 > meta || formas.length - i < quedan)) {
            filas.push({ n: n, suma: suma })
            llevo += suma
            suma = 0
            n = 0
        }
        suma += formas[i]
        ++n
    }
    filas.push({ n: n, suma: suma })
    return filas
}

/// Junta cajas `{w, h}` sin tocarles el tamaño: cada una, donde menos asome por
/// abajo. Devuelve `[{x, y}]` en el orden en que llegan.
function juntar(cajas, aspecto) {
    if (cajas.length === 0) return []
    var area = 0, mayor = 0
    for (var i = 0; i < cajas.length; ++i) {
        area += cajas[i].w * cajas[i].h
        mayor = Math.max(mayor, cajas[i].w)
    }
    var aire = Math.sqrt(area) * 0.006
    var ancho = Math.max(mayor, Math.sqrt(area * aspecto * 1.12))
    // Las altas primero: las bajas rellenan los huecos que dejan.
    var orden = cajas.map(function (c, k) { return k })
                     .sort(function (a, b) { return cajas[b].h - cajas[a].h || a - b })
    var perfil = [{ x: 0, y: 0, w: ancho }]
    var salida = new Array(cajas.length)
    for (var o = 0; o < orden.length; ++o) {
        var c = cajas[orden[o]]
        var w = c.w + aire, h = c.h + aire
        var mejor = null
        for (var p = 0; p < perfil.length; ++p) {
            if (perfil[p].x + c.w > ancho + 0.01) break
            var y = 0
            for (var q = p; q < perfil.length && perfil[q].x < perfil[p].x + w - 0.001; ++q) y = Math.max(y, perfil[q].y)
            if (mejor === null || y < mejor.y - 0.001) mejor = { x: perfil[p].x, y: y }
        }
        salida[orden[o]] = { x: mejor.x, y: mejor.y }
        perfil = subir(perfil, mejor.x, w, mejor.y + h)
    }
    return salida
}

/// El perfil de arriba con un escalón nuevo puesto encima.
function subir(perfil, x, w, y) {
    var salida = [], fin = x + w
    for (var i = 0; i < perfil.length; ++i) {
        var t = perfil[i], a = t.x, b = t.x + t.w
        if (a < x) salida.push({ x: a, y: t.y, w: Math.min(b, x) - a })
        if (b > fin) salida.push({ x: Math.max(a, fin), y: t.y, w: b - Math.max(a, fin) })
    }
    salida.push({ x: x, y: y, w: w })
    salida.sort(function (m, n) { return m.x - n.x })
    return salida
}
