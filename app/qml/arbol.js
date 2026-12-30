// Los filtros como un árbol de condiciones y grupos, para el editor de filtros
// (EditorFiltros.qml), y su ida y vuelta a la línea del buscador.
//
//   grupo      { y: true|false, hijos: [...] }   todas, o basta con una
//   condición  { campo, op, valor } o { campo, op, valores: [...] }
//
// La línea manda, como siempre: el editor la lee al abrirse y la reescribe con
// cada cambio. Lo que no sabe enseñar con filas lo guarda tal cual, en una
// condición `crudo`, para no perderle a nadie lo que escribió a mano.
.pragma library
.import "consulta.js" as Consulta

/// Lo que no es una condición de cada elemento, sino de la vista entera. No
/// entra en el árbol: se deja donde estaba.
var DE_LA_VISTA = ["orden", "papelera", "repetidos", "color"]

/// Los que admiten varios valores en una sola condición.
var VARIOS = ["etiqueta", "tipo"]

/// Las comparaciones de cada campo; la primera, la de partida.
var OPS = {
    etiqueta: ["alguna", "todas", "ninguna"],
    tipo: ["es", "no"],
    texto: ["contiene", "no"],
    estrellas: [">=", "<=", "="],
    fecha: ["es", ">=", "<=", "="],
    orientacion: ["es"],
    ext: ["es", "no"],
    ancho: [">=", "<=", "="],
    alto: [">=", "<=", "="],
    peso: [">=", "<="],
    etiquetado: ["es"],
    adulto: ["es"]
}

/// El orden en que se ofrecen.
var CAMPOS = ["etiqueta", "tipo", "texto", "estrellas", "fecha", "orientacion",
              "ext", "ancho", "alto", "peso", "etiquetado", "adulto"]

var FAMILIAS = ["imagen", "video", "audio", "modelo", "documento", "tipografia", "raw", "web", "lienzo"]
var FECHAS = ["hoy", "ayer", "7d", "30d", "año"]

function nueva(campo) {
    var c = { campo: campo, op: OPS[campo][0] }
    if (VARIOS.indexOf(campo) >= 0) c.valores = []
    else c.valor = ""
    return c
}

function esNodo(n) { return n.hijos !== undefined }

/// La línea entera: `resto`, lo de la vista, y `raiz`, el árbol.
function leer(texto) {
    var resto = [], suyos = []
    var t = Consulta.trozos(texto)
    for (var i = 0; i < t.length; ++i) {
        var fuera = DE_LA_VISTA.some(function (c) { return Consulta.esCampo(t[i], c) })
        ;(fuera ? resto : suyos).push(t[i])
    }
    var raiz = deTrozos(suyos)
    // Un solo grupo es la raíz: no hace falta uno dentro de otro.
    if (raiz.hijos.length === 1 && esNodo(raiz.hijos[0])) raiz = raiz.hijos[0]
    return { resto: resto.map(Consulta.escrito).join(" "), raiz: raiz }
}

/// La línea otra vez. Las condiciones a medias no se escriben.
function escribir(resto, raiz) {
    var s = deNodo(raiz)
    return resto.length > 0 && s.length > 0 ? s + " " + resto : s + resto
}

// ------------------------------------------------------------- línea → árbol

function deTrozos(t) {
    var hijos = []
    // Lo que en la línea va en varios trozos y en el editor es una sola fila.
    var juntas = {}
    function junta(clave, cond) {
        if (!juntas[clave]) { juntas[clave] = cond; hijos.push(cond) }
        return juntas[clave]
    }
    var sueltas = []
    for (var i = 0; i < t.length; ++i) {
        var trozo = t[i]
        if (Consulta.esGrupo(trozo)) {
            var alts = Consulta.alternativas(trozo).map(function (a) {
                var n = deTrozos(Consulta.trozos(a))
                return n.hijos.length === 1 ? n.hijos[0] : n
            }).filter(function (n) { return !esNodo(n) || n.hijos.length > 0 })
            if (alts.length === 1) hijos.push(alts[0])
            else if (alts.length > 1) hijos.push({ y: false, hijos: alts })
            continue
        }
        var e = Consulta.etiquetasDe(trozo)
        if (e) {
            if (e.fuera) {
                var n = junta("sin", { campo: "etiqueta", op: "ninguna", valores: [] })
                n.valores = n.valores.concat(e.nombres)
            } else if (e.nombres.length > 1) {
                hijos.push({ campo: "etiqueta", op: "alguna", valores: e.nombres })
            } else {
                var c = junta("con", { campo: "etiqueta", op: "todas", valores: [] })
                c.valores.push(e.nombres[0])
                sueltas.push(c)
            }
            continue
        }
        var fuera = trozo.charAt(0) === "-" && trozo.length > 1
        var limpio = fuera ? trozo.substring(1) : trozo
        var v = Consulta.valorDe(limpio)
        if (Consulta.esCampo(limpio, "tipo") || Consulta.esCampo(limpio, "ext")) {
            if (v.length === 0) continue
            var f = Consulta.valorDeDentro("tipo", v.toLowerCase())
            if (FAMILIAS.indexOf(f) >= 0) {
                junta("tipo" + fuera, { campo: "tipo", op: fuera ? "no" : "es", valores: [] }).valores.push(f)
            } else {
                var x = junta("ext" + fuera, { campo: "ext", op: fuera ? "no" : "es", valor: "" })
                x.valor += (x.valor.length > 0 ? ", " : "") + v.replace(/^\.+/, "")
            }
            continue
        }
        if (!fuera) {
            var cond = deCampo(limpio, v)
            if (cond) { hijos.push(cond); continue }
        }
        if (/^[^:]+:/.test(limpio) && Object.keys(Consulta.CAMPOS).some(function (c) { return Consulta.esCampo(limpio, c) })) {
            hijos.push({ campo: "crudo", op: "", valor: trozo })
            continue
        }
        if (fuera) hijos.push({ campo: "texto", op: "no", valor: limpio })
        else {
            var libre = junta("texto", { campo: "texto", op: "contiene", valor: "" })
            libre.valor += (libre.valor.length > 0 ? " " : "") + limpio
        }
    }
    // Una sola etiqueta se lee igual de las dos maneras, y así, al añadirle
    // otra, trae las dos.
    for (var k = 0; k < sueltas.length; ++k)
        if (sueltas[k].valores.length === 1) sueltas[k].op = "alguna"
    return { y: true, hijos: hijos }
}

function deCampo(trozo, v) {
    var numeros = ["estrellas", "ancho", "alto", "peso"]
    for (var i = 0; i < numeros.length; ++i) {
        if (!Consulta.esCampo(trozo, numeros[i])) continue
        var m = /^(>=|<=|=)?(\d[\d.]*[a-z]*)$/i.exec(v)
        if (!m) return null
        var op = m[1] || (numeros[i] === "peso" ? ">=" : "=")
        return { campo: numeros[i], op: op, valor: m[2] }
    }
    if (Consulta.esCampo(trozo, "fecha")) {
        var d = Consulta.valorDeDentro("fecha", v)
        if (FECHAS.indexOf(d) >= 0) return { campo: "fecha", op: "es", valor: d }
        var f = /^(>=|<=)?([\d-]+)$/.exec(v)
        return f ? { campo: "fecha", op: f[1] || "=", valor: f[2] } : null
    }
    var fijos = { orientacion: ["apaisada", "vertical", "cuadrada"], etiquetado: ["si", "no"], adulto: ["si", "no"] }
    for (var c in fijos) {
        if (!Consulta.esCampo(trozo, c)) continue
        var w = Consulta.valorDeDentro(c, v)
        return fijos[c].indexOf(w) >= 0 ? { campo: c, op: "es", valor: w } : null
    }
    return null
}

// ------------------------------------------------------------- árbol → línea

function deNodo(n) {
    if (!n.y) {
        var alts = n.hijos.map(function (h) { return esNodo(h) ? deNodo(h) : deCondicion(h) })
                          .filter(function (s) { return s.length > 0 })
        return alts.length > 1 ? "(" + alts.join(" | ") + ")" : alts.join("")
    }
    // En la línea, dos `tipo:` seguidos son «uno u otro» y dos `fecha:`, la
    // última. En un grupo de «y» tienen que cumplirse las dos: la segunda va
    // en su paréntesis, que es una condición aparte.
    var vistos = {}
    var partes = []
    for (var i = 0; i < n.hijos.length; ++i) {
        var h = n.hijos[i]
        var s = esNodo(h) ? deNodo(h) : deCondicion(h)
        if (s.length === 0) continue
        var junta = esNodo(h) ? h.y : h.campo !== "etiqueta" && h.campo !== "texto" && h.op !== "no"
                                      && vistos[h.campo] === true
        if (!esNodo(h) && h.op !== "no") vistos[h.campo] = true
        partes.push(junta ? "(" + s + ")" : s)
    }
    return partes.join(" ")
}

function deCondicion(c) {
    if (c.campo === "crudo") return Consulta.escrito(c.valor)
    if (c.campo === "etiqueta") {
        if (c.valores.length === 0) return ""
        if (c.op === "alguna") return Consulta.comoEtiqueta(c.valores.join("|"))
        return c.valores.map(function (v) { return (c.op === "ninguna" ? "-" : "") + Consulta.comoEtiqueta(v) }).join(" ")
    }
    var menos = c.op === "no" ? "-" : ""
    if (c.campo === "tipo")
        return c.valores.map(function (v) { return menos + Consulta.filtro("tipo", v) }).join(" ")
    var v = c.valor.trim()
    if (c.campo === "texto") {
        // Los signos del lenguaje aquí son letras de lo que se busca, y al
        // buscar texto no cuentan.
        v = v.replace(/[#:()"|]/g, " ").split(/\s+/).map(function (p) { return p.replace(/^-+/, "") })
             .filter(function (p) { return p.length > 0 }).join(" ")
        return v.length === 0 ? "" : menos.length > 0 ? Consulta.escrito("-" + v) : v
    }
    if (c.campo === "ext")
        return v.split(/[\s,]+/).map(function (x) { return x.replace(/[^\w]/g, "") })
                .filter(function (x) { return x.length > 0 })
                .map(function (x) { return menos + "ext:" + x }).join(" ")
    v = v.replace(/\s+/g, "")
    if (v.length === 0 || !vale(c)) return ""
    return Consulta.nombreCampo(c.campo) + ":" + (c.op === "es" || c.op === "=" ? "" : c.op)
           + Consulta.valorEscrito(c.campo, v)
}

/// Si lo escrito se puede buscar. A media palabra no se busca, y se avisa.
function vale(c) {
    if (c.valor === undefined) return true
    var v = c.valor.replace(/\s+/g, "")
    if (v.length === 0) return true
    if (c.campo === "ancho" || c.campo === "alto") return /^\d+$/.test(v)
    if (c.campo === "peso") return /^\d+(\.\d+)?([kmg]b?)?$/i.test(v)
    if (c.campo === "fecha" && c.op !== "es") return /^(19|2\d)\d\d(-(0?[1-9]|1[0-2])(-(0?[1-9]|[12]\d|3[01]))?)?$/.test(v)
    return true
}

/// El árbol en filas, para pintarlo: cada grupo, sus hijos con un paso más de
/// sangría y al final el sitio de añadir.
function filas(raiz) {
    var out = []
    function baja(n, padre, hondo) {
        out.push({ que: "grupo", nodo: n, padre: padre, hondo: hondo })
        for (var i = 0; i < n.hijos.length; ++i) {
            if (esNodo(n.hijos[i])) baja(n.hijos[i], n, hondo + 1)
            else out.push({ que: "condicion", nodo: n.hijos[i], padre: n, hondo: hondo + 1 })
        }
        out.push({ que: "anadir", nodo: n, padre: padre, hondo: hondo + 1 })
    }
    baja(raiz, null, 0)
    return out
}
