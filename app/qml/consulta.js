// Leer y escribir la línea del buscador.
//
// Los botones de filtro no llevan un estado paralelo: escriben en la misma
// línea de texto que se puede teclear a mano, y la leen de ahí. Así no hay dos
// verdades que puedan discrepar, y lo que se elige con el ratón se puede
// copiar, pegar y —el día que existan las carpetas inteligentes— guardar.
//
// El lenguaje de verdad vive en Rust, con sus pruebas. Aquí solo hace falta
// saber trocear y sustituir un campo.
.pragma library

/// Trocea respetando las comillas, igual que el lado de Rust. Un paréntesis
/// entero es un solo trozo, con lo de dentro tal cual.
function trozos(texto) {
    var out = []
    var actual = ""
    var comillas = false
    for (var i = 0; i < texto.length; ++i) {
        var c = texto.charAt(i)
        if (c === "(" && !comillas && actual.length === 0 && texto.charAt(i - 1) !== '"') {
            var n = cierre(texto, i)
            if (n >= 0) {
                out.push(texto.substring(i, n + 1))
                i = n
            } else {
                actual += c
            }
        } else if (c === '"') {
            comillas = !comillas
        } else if (c === " " && !comillas) {
            if (actual.length > 0) { out.push(actual); actual = "" }
        } else {
            actual += c
        }
    }
    if (actual.length > 0) out.push(actual)
    return out
}

/// Dónde se cierra el paréntesis que se abre en `desde`, o -1.
function cierre(texto, desde) {
    var nivel = 0, comillas = false
    for (var i = desde; i < texto.length; ++i) {
        var c = texto.charAt(i)
        if (c === '"') comillas = !comillas
        else if (comillas) continue
        else if (c === "(") ++nivel
        else if (c === ")" && --nivel === 0)
            return i + 1 === texto.length || texto.charAt(i + 1) === " " ? i : -1
    }
    return -1
}

/// Si un trozo es un paréntesis entero: `(#a | tipo:video)`.
function esGrupo(trozo) {
    return trozo.charAt(0) === "(" && cierre(trozo, 0) === trozo.length - 1
}

/// Las alternativas de un paréntesis: lo que separa una barra suelta.
function alternativas(grupo) {
    var t = grupo.substring(1, grupo.length - 1)
    var out = [], nivel = 0, comillas = false, desde = 0
    for (var i = 0; i < t.length; ++i) {
        var c = t.charAt(i)
        if (c === '"') comillas = !comillas
        else if (comillas) continue
        else if (c === "(") ++nivel
        else if (c === ")") --nivel
        else if (c === "|" && nivel === 0 && (i === 0 || t.charAt(i - 1) === " ")
                 && (i + 1 === t.length || t.charAt(i + 1) === " ")) {
            out.push(t.substring(desde, i))
            desde = i + 1
        }
    }
    out.push(t.substring(desde))
    return out.map(function (x) { return x.trim() }).filter(function (x) { return x.length > 0 })
}

/// Los paréntesis que hay puestos.
function grupos(texto) {
    return trozos(texto).filter(esGrupo)
}

function quitarGrupos(texto) {
    return trozos(texto).filter(function (t) { return !esGrupo(t) }).map(escrito).join(" ")
}

/// Los campos que escriben los botones, con todos los nombres con que el
/// núcleo los entiende (`filtro.rs`). El primero es el de dentro, con el que
/// los piden los botones; el segundo, el que se escribe con la interfaz en
/// inglés. Así quien la tiene en inglés ve `type:image` en el buscador, y una
/// carpeta dinámica guardada en un idioma se sigue leyendo en el otro.
var CAMPOS = {
    tipo: ["tipo", "type", "kind", "familia"],
    orden: ["orden", "sort"],
    fecha: ["fecha", "date", "importado", "cuando"],
    estrellas: ["estrellas", "stars"],
    orientacion: ["orientacion", "orientation", "orientación", "shape", "orient"],
    repetidos: ["repetidos", "duplicates", "repetido", "duplicados", "dupes"],
    papelera: ["papelera", "trash"],
    etiquetado: ["etiquetado", "tagged", "etiquetada"],
    etiqueta: ["etiqueta", "tag", "etiquetas", "tags"],
    adulto: ["adulto", "adult", "+18"],
    ext: ["ext", "ext", "formato", "format"],
    ancho: ["ancho", "width", "w"],
    alto: ["alto", "height", "h"],
    peso: ["peso", "size", "tamaño", "tamano"]
}

/// Los valores que cambian de un idioma a otro, de dentro → en inglés. Los que
/// no están aquí (números, colores, `7d`) se escriben igual en los dos.
var VALORES = {
    tipo: { imagen: "image", video: "video", audio: "audio", modelo: "model",
            documento: "document", tipografia: "font", raw: "raw", web: "web" },
    orden: { recientes: "newest", antiguos: "oldest", nombre: "name", peso: "size",
             estrellas: "stars", azar: "random", manual: "manual",
             "nombre-desc": "name-desc", "peso-asc": "size-asc", "estrellas-asc": "stars-asc",
             tipo: "type", "tipo-desc": "type-desc", medidas: "dimensions", "medidas-asc": "dimensions-asc" },
    fecha: { hoy: "today", ayer: "yesterday", "año": "year" },
    orientacion: { apaisada: "landscape", vertical: "portrait", cuadrada: "square" },
    repetidos: { si: "yes", no: "no" },
    papelera: { si: "yes", no: "no" },
    etiquetado: { si: "yes", no: "no" },
    adulto: { si: "yes", no: "no" }
}

function enIngles() {
    return Qt.uiLanguage === "en"
}

/// Cómo se escribe un campo en el buscador, en el idioma de la interfaz.
function nombreCampo(campo) {
    var c = CAMPOS[campo]
    return c && enIngles() ? c[1] : campo
}

/// Un valor de dentro, como se escribe en el buscador.
function valorEscrito(campo, valor) {
    var v = VALORES[campo]
    return v && enIngles() && v[valor] !== undefined ? v[valor] : valor
}

/// Un valor escrito en cualquiera de los dos idiomas, como se piensa dentro.
function valorDeDentro(campo, valor) {
    var v = VALORES[campo]
    if (!v) return valor
    var l = valor.toLowerCase()
    if (l === "sí") return "si"
    for (var k in v)
        if (v[k] === l || k === l) return k
    return valor
}

/// Si el trozo es ese campo, con cualquiera de sus nombres.
function esCampo(trozo, campo) {
    var l = trozo.toLowerCase()
    var nombres = CAMPOS[campo] || [campo]
    for (var i = 0; i < nombres.length; ++i)
        if (l.indexOf(nombres[i] + ":") === 0) return true
    return false
}

/// Lo que va detrás de los dos puntos.
function valorDe(trozo) {
    return trozo.substring(trozo.indexOf(":") + 1)
}

/// El valor de un campo, o "" si no está. Como se piensa dentro: `si`, y no
/// `yes`, aunque esté escrito en inglés.
function leer(texto, campo) {
    var t = trozos(texto)
    for (var i = 0; i < t.length; ++i) {
        if (esCampo(t[i], campo)) return valorDeDentro(campo, valorDe(t[i]))
    }
    return ""
}

/// Un filtro entero como se escribe en el buscador: `tipo:video`, o
/// `type:video` con la interfaz en inglés.
function filtro(campo, valor) {
    return nombreCampo(campo) + ":" + valorEscrito(campo, valor)
}

/// Pone un campo, lo cambia o lo quita si el valor va vacío.
///
/// El campo se escribe al final y en el sitio donde estaba si ya existía: que
/// pulsar un botón no le reordene a nadie lo que estaba escribiendo.
function poner(texto, campo, valor) {
    var t = trozos(texto)
    var salida = []
    var puesto = false
    var dicho = valorEscrito(campo, valor)
    var nuevo = valor.length === 0 ? "" : nombreCampo(campo) + ":"
                + (dicho.indexOf(" ") >= 0 ? '"' + dicho + '"' : dicho)
    for (var i = 0; i < t.length; ++i) {
        if (esCampo(t[i], campo)) {
            if (nuevo.length > 0 && !puesto) { salida.push(nuevo); puesto = true }
        } else {
            salida.push(escrito(t[i]))
        }
    }
    if (nuevo.length > 0 && !puesto) salida.push(nuevo)
    return salida.join(" ")
}

/// Añade o quita un valor de un campo que admite varios, como `etiqueta:`.
function alternar(texto, campo, valor) {
    var t = trozos(texto)
    var salida = []
    var estaba = false
    for (var i = 0; i < t.length; ++i) {
        var esta = esCampo(t[i], campo) && valorDe(t[i]) === valor
        if (esta) { estaba = true; continue }
        salida.push(escrito(t[i]))
    }
    if (!estaba) {
        salida.push(nombreCampo(campo) + ":" + (valor.indexOf(" ") >= 0 ? '"' + valor + '"' : valor))
    }
    return salida.join(" ")
}

/// Los valores puestos de un campo que admite varios (`tipo:`): los de
/// `dentro`, de los que basta uno, y los de `fuera`.
function valoresDe(texto, campo) {
    var t = trozos(texto)
    var out = { dentro: [], fuera: [] }
    for (var i = 0; i < t.length; ++i) {
        var fuera = t[i].charAt(0) === "-"
        var limpio = fuera ? t[i].substring(1) : t[i]
        if (esCampo(limpio, campo) && valorDe(limpio).length > 0)
            (fuera ? out.fuera : out.dentro).push(valorDeDentro(campo, valorDe(limpio)))
    }
    return out
}

/// 1 si el valor está dentro, -1 si está fuera, 0 si no está.
function estadoValor(texto, campo, valor) {
    var v = valoresDe(texto, campo)
    return v.dentro.indexOf(valor) >= 0 ? 1 : v.fuera.indexOf(valor) >= 0 ? -1 : 0
}

/// Pone un valor dentro (1) o fuera (-1), o lo quita (0), sin tocar los demás
/// del campo. Con el valor vacío los quita todos.
function ponerValor(texto, campo, valor, estado) {
    var t = trozos(texto)
    var salida = []
    for (var i = 0; i < t.length; ++i) {
        var limpio = t[i].charAt(0) === "-" ? t[i].substring(1) : t[i]
        var suyo = esCampo(limpio, campo)
                   && (valor.length === 0 || valorDeDentro(campo, valorDe(limpio)) === valor)
        if (!suyo) salida.push(escrito(t[i]))
    }
    if (valor.length > 0 && estado !== 0) salida.push((estado < 0 ? "-" : "") + filtro(campo, valor))
    return salida.join(" ")
}

/// Las etiquetas de un trozo, `{nombres, fuera}`; si no es de etiquetas, null.
/// Vale `#x`, `etiqueta:x` (o `tag:x`), varias con barra (`#a|b`, basta con
/// una) y lo mismo con `-` delante, que las deja fuera.
function etiquetasDe(trozo) {
    var fuera = trozo.charAt(0) === "-"
    var t = fuera ? trozo.substring(1) : trozo
    var dicho = null
    if (t.charAt(0) === "#") dicho = t.substring(1)
    else if (esCampo(t, "etiqueta")) dicho = valorDe(t)
    if (dicho === null) return null
    var nombres = []
    var partes = dicho.split("|")
    for (var i = 0; i < partes.length; ++i) {
        var n = partes[i].trim().replace(/^#+/, "")
        if (n.length > 0 && nombres.indexOf(n) < 0) nombres.push(n)
    }
    return nombres.length > 0 ? { nombres: nombres, fuera: fuera } : null
}

/// El filtro de etiquetas entero: `dentro` son las condiciones, que se cumplen
/// todas, y cada una es la lista de etiquetas de las que basta una. `fuera`,
/// las que no puede llevar.
function filtroEtiquetas(texto) {
    var t = trozos(texto)
    var dentro = [], fuera = []
    for (var i = 0; i < t.length; ++i) {
        var e = etiquetasDe(t[i])
        if (!e) continue
        if (e.fuera) fuera = fuera.concat(e.nombres)
        else dentro.push(e.nombres)
    }
    return { dentro: dentro, fuera: fuera }
}

/// 1 si se filtra por la etiqueta, -1 si se deja fuera, 0 si no está.
function estadoEtiqueta(texto, nombre) {
    var f = filtroEtiquetas(texto)
    for (var i = 0; i < f.dentro.length; ++i)
        if (f.dentro[i].indexOf(nombre) >= 0) return 1
    return f.fuera.indexOf(nombre) >= 0 ? -1 : 0
}

/// Pone la etiqueta en ese estado (1 filtrar, -1 dejar fuera, 0 quitar).
/// Va en el sitio donde ya estaba, o al final; cualquier otra aparición de la
/// misma etiqueta se quita, para que no queden `#x -#x` a la vez.
///
/// La segunda se une con «o»: marcar dos es querer ver las dos. De ahí en
/// adelante se sigue con lo último que se eligió, «o» o «y».
function ponerEtiqueta(texto, nombre, estado) {
    if (estado !== 0 && estadoEtiqueta(texto, nombre) === estado) return texto
    var t = trozos(texto)
    var salida = []
    var nuevo = estado === 0 ? "" : (estado < 0 ? "-" : "") + comoEtiqueta(nombre)
    var puesto = false
    var ultima = -1, grupo = null, condiciones = 0
    for (var i = 0; i < t.length; ++i) {
        var e = etiquetasDe(t[i])
        if (e && e.nombres.indexOf(nombre) >= 0) {
            var resto = e.nombres.filter(function (n) { return n !== nombre })
            if (resto.length > 0) salida.push((e.fuera ? "-" : "") + comoEtiqueta(resto.join("|")))
            else if (nuevo.length > 0 && !puesto) { salida.push(nuevo); puesto = true }
            continue
        }
        salida.push(escrito(t[i]))
        if (e && !e.fuera) { ultima = salida.length - 1; grupo = e.nombres; ++condiciones }
    }
    if (nuevo.length > 0 && !puesto) {
        if (estado > 0 && grupo && (grupo.length > 1 || condiciones === 1))
            salida[ultima] = comoEtiqueta(grupo.concat([nombre]).join("|"))
        else salida.push(nuevo)
    }
    return salida.join(" ")
}

/// Cambia lo que une una etiqueta con la siguiente: «y» por «o», y al revés.
/// Es la número `k` de la condición número `g` (ver `filtroEtiquetas`). Entre
/// dos de la misma condición hay un «o», y la parte en dos; detrás de la
/// última hay un «y», y la junta con la condición que sigue.
function cambiarUnion(texto, g, k) {
    var t = trozos(texto)
    var sitios = []
    for (var i = 0; i < t.length; ++i) {
        var e = etiquetasDe(t[i])
        if (e && !e.fuera) sitios.push({ i: i, nombres: e.nombres })
    }
    if (g < 0 || g >= sitios.length) return texto
    var este = sitios[g].nombres
    var cambios = {}
    if (k < este.length - 1) {
        cambios[sitios[g].i] = comoEtiqueta(este.slice(0, k + 1).join("|")) + " "
                               + comoEtiqueta(este.slice(k + 1).join("|"))
    } else {
        if (g + 1 >= sitios.length) return texto
        var otras = sitios[g + 1].nombres.filter(function (n) { return este.indexOf(n) < 0 })
        cambios[sitios[g].i] = comoEtiqueta(este.concat(otras).join("|"))
        cambios[sitios[g + 1].i] = ""
    }
    var salida = []
    for (var j = 0; j < t.length; ++j) {
        var c = cambios[j]
        if (c === undefined) salida.push(escrito(t[j]))
        else if (c.length > 0) salida.push(c)
    }
    return salida.join(" ")
}

/// El filtro de etiquetas dicho en una frase: «(comida o postre) y verano sin
/// picante». Los paréntesis, solo cuando sin ellos se leería de dos maneras.
function fraseEtiquetas(texto) {
    var en = enIngles()
    var f = filtroEtiquetas(texto)
    var partes = f.dentro.map(function (g) {
        var s = g.join(en ? " or " : " o ")
        return g.length > 1 && f.dentro.length > 1 ? "(" + s + ")" : s
    })
    var s = partes.join(en ? " and " : " y ")
    if (f.fuera.length > 0)
        s += (s.length > 0 ? " " : "") + (en ? "without " : "sin ") + f.fuera.join(", ")
    return s
}

/// Quita del buscador todas las etiquetas, dentro y fuera.
function quitarEtiquetas(texto) {
    var t = trozos(texto)
    var salida = []
    for (var i = 0; i < t.length; ++i)
        if (!etiquetasDe(t[i])) salida.push(escrito(t[i]))
    return salida.join(" ")
}

/// Cuántas etiquetas hay puestas en el buscador, dentro y fuera.
function cuantasEtiquetas(texto) {
    var f = filtroEtiquetas(texto)
    var n = f.fuera.length
    for (var i = 0; i < f.dentro.length; ++i) n += f.dentro[i].length
    return n
}

/// Las muestras del filtro de color. Son valores que se buscan, no colores de
/// la interfaz: por eso viven aquí como datos y no en el tema. Doce tonos que
/// cubren la rueda y los neutros, que es lo que se busca de verdad —«algo
/// azul», «algo oscuro»—; para afinar está el campo de al lado.
var MUESTRAS = [
    "#d93636", "#e8862a", "#e8c82a", "#3fae4a", "#2ab3b0", "#2f6fd6",
    "#8a46c9", "#e05aa8", "#8a5a36", "#141414", "#8a8a8a", "#f2f2f2"
]

/// Las muestras con una vacía delante: «sin color», para el color de carpeta.
function muestrasConNinguna() {
    return [""].concat(MUESTRAS)
}

/// Si hay palabras sueltas (texto que buscar), no solo filtros y etiquetas.
function tieneTextoLibre(texto) {
    var t = trozos(texto)
    for (var i = 0; i < t.length; ++i)
        if (!esGrupo(t[i]) && t[i].indexOf(":") < 0 && t[i].charAt(0) !== "#" && t[i].charAt(0) !== "-") return true
    return false
}

/// La palabra que se está escribiendo: el último trozo, o "" si el texto acaba
/// en espacio (se empieza una nueva).
function ultimaPalabra(texto) {
    if (texto.length === 0 || texto.charAt(texto.length - 1) === " ") return ""
    var t = trozos(texto)
    return t.length > 0 ? t[t.length - 1] : ""
}

/// Cambia la palabra que se está escribiendo por `nuevo` y deja un espacio
/// detrás, para seguir. Si `nuevo` va vacío, la quita.
function cambiarUltima(texto, nuevo) {
    var t = trozos(texto)
    var empieza = texto.length === 0 || texto.charAt(texto.length - 1) === " "
    if (!empieza && t.length > 0) t.pop()
    var salida = []
    for (var i = 0; i < t.length; ++i)
        salida.push(escrito(t[i]))
    if (nuevo.length > 0) salida.push(nuevo)
    var s = salida.join(" ")
    return s.length > 0 ? s + " " : ""
}

/// Un trozo como se escribe: entre comillas si lleva espacios o paréntesis.
function escrito(trozo) {
    return !esGrupo(trozo) && /[ ()]/.test(trozo) ? '"' + trozo + '"' : trozo
}

/// Los campos que tienen su botón en la barra de arriba, que ya enseña lo
/// puesto: escribirlo también en el buscador era decirlo dos veces.
var CON_BOTON = ["tipo", "color", "fecha", "estrellas", "orientacion", "repetidos", "orden"]

/// Con qué campo con botón casa un trozo, o "".
function campoConBoton(trozo) {
    for (var i = 0; i < CON_BOTON.length; ++i)
        if (esCampo(trozo, CON_BOTON[i]) && valorDe(trozo).length > 0) return CON_BOTON[i]
    return ""
}

/// Reparte la línea entera en lo que se ve en la caja del buscador (`libre`)
/// y lo que no, porque ya lo enseña otra cosa (`ocultos`): los filtros con
/// botón, las etiquetas, los paréntesis, la papelera y «Sin etiquetar».
///
/// `tecleados` son los trozos que ya estaban en la caja. Esos se quedan en
/// ella aunque tengan botón: lo que alguien escribe no se le quita de delante.
/// Un campo repetido tampoco se esconde, que el botón solo enseña el primero;
/// menos `tipo`, que los enseña todos.
function repartir(texto, tecleados) {
    var t = trozos(texto)
    var suyos = (tecleados || []).slice()
    var vistos = {}
    var ocultos = [], libre = []
    for (var i = 0; i < t.length; ++i) {
        var campo = campoConBoton(t[i])
        var repetido = campo.length > 0 && vistos[campo] === true
        if (campo.length > 0) vistos[campo] = true
        var k = suyos.indexOf(t[i])
        if (k >= 0) {
            suyos.splice(k, 1)
            libre.push(escrito(t[i]))
            continue
        }
        var seVe = (campo.length > 0 && !repetido) || campo === "tipo"
                   || (t[i].charAt(0) === "-" && esCampo(t[i].substring(1), "tipo")) || esGrupo(t[i]) || etiquetasDe(t[i]) !== null
                   || (esCampo(t[i], "papelera") && leer(t[i], "papelera") === "si")
                   || (t.length === 1 && esCampo(t[i], "etiquetado"))
        if (seVe) ocultos.push(escrito(t[i]))
        else libre.push(escrito(t[i]))
    }
    return { ocultos: ocultos.join(" "), libre: libre.join(" ") }
}

/// La línea entera otra vez: lo escondido y lo que hay en la caja. Si se
/// teclea un campo que también está escondido, manda lo tecleado.
function juntar(ocultos, libre) {
    var tecleados = {}
    var l = trozos(libre)
    for (var i = 0; i < l.length; ++i) {
        var c = campoConBoton(l[i])
        if (c.length > 0) tecleados[c] = true
    }
    var o = trozos(ocultos)
    var salida = []
    for (var k = 0; k < o.length; ++k) {
        var campo = campoConBoton(o[k])
        if (campo.length === 0 || tecleados[campo] !== true) salida.push(escrito(o[k]))
    }
    if (salida.length === 0) return libre
    return libre.trim().length === 0 ? salida.join(" ") : salida.join(" ") + " " + libre
}

/// Un nombre para una carpeta dinámica hecho con sus filtros: «comida · sin
/// picante · vídeos». Se pone de partida; quien quiera otro, la renombra.
function nombreDe(texto) {
    var en = Qt.uiLanguage === "en"
    var n = partesDe(texto).join(" · ")
    if (n.length > 60) n = n.substring(0, 59) + "…"
    return n.length > 0 ? n : (en ? "smart folder" : "carpeta dinámica")
}

/// Los paréntesis puestos, dichos con palabras.
function fraseGrupos(texto) {
    return partesDe(grupos(texto).join(" ")).join(" · ")
}

/// Cada filtro de la línea, dicho con palabras.
function partesDe(texto) {
    var en = Qt.uiLanguage === "en"
    var FAMILIAS = en
        ? { imagen: "images", video: "videos", audio: "audio", modelo: "3D",
            documento: "documents", tipografia: "fonts", raw: "RAW", web: "web pages" }
        : { imagen: "imágenes", video: "vídeos", audio: "audio", modelo: "3D",
            documento: "documentos", tipografia: "fuentes", raw: "RAW", web: "páginas web" }
    var o = en ? " or " : " o "
    var partes = []
    var t = trozos(texto)
    for (var i = 0; i < t.length; ++i) {
        var trozo = t[i]
        if (esGrupo(trozo)) {
            var alts = alternativas(trozo).map(function (a) { return partesDe(a).join(" + ") })
                                          .filter(function (a) { return a.length > 0 })
            if (alts.length > 0) partes.push(alts.length > 1 && t.length > 1 ? "(" + alts.join(o) + ")" : alts.join(o))
            continue
        }
        var fuera = trozo.charAt(0) === "-" && trozo.length > 1
        if (fuera) trozo = trozo.substring(1)
        var dicho = ""
        var sug = null
        for (var k = 0; k < SUGERENCIAS.length; ++k)
            if (esSugerencia(trozo, SUGERENCIAS[k])) sug = SUGERENCIAS[k]
        if (sug) {
            dicho = textoDe(sug).replace(/^(tipo|type|forma|shape): /, "")
        } else if (trozo.charAt(0) === "#") {
            dicho = trozo.substring(1).split("|").join(o)
        } else if (esCampo(trozo, "etiqueta")) {
            dicho = valorDe(trozo).split("|").join(o)
        } else if (esCampo(trozo, "tipo") || esCampo(trozo, "ext")) {
            var v = valorDeDentro("tipo", valorDe(trozo).toLowerCase())
            dicho = FAMILIAS[v] || v
        } else if (esCampo(trozo, "estrellas")) {
            dicho = valorDe(trozo).replace(">=", "≥").replace("<=", "≤") + " ★"
        } else if (esCampo(trozo, "orden")) {
            continue
        } else {
            dicho = trozo.replace(":", " ")
        }
        if (dicho.length > 0) partes.push((fuera ? (en ? "without " : "sin ") : "") + dicho)
    }
    return partes
}

/// `#etiqueta` como se escribe en el buscador: entre comillas si lleva
/// espacios, que si no serían dos palabras, o paréntesis.
function comoEtiqueta(nombre) {
    return /[ ()]/.test(nombre) ? '#"' + nombre + '"' : "#" + nombre
}

/// Filtros que se sugieren al escribir: lo que se teclea, y lo que se pone.
var SUGERENCIAS = [
    { claves: ["imagen", "imágenes", "foto", "fotos", "image", "images", "photo", "photos", "picture"], texto: "tipo: imágenes", en: "type: images", token: "tipo:imagen", icono: "cuadricula" },
    { claves: ["video", "vídeo", "vídeos", "videos", "clip"], texto: "tipo: vídeos", en: "type: videos", token: "tipo:video", icono: "video" },
    { claves: ["audio", "sonido", "música", "musica", "sound", "music"], texto: "tipo: audio", en: "type: audio", token: "tipo:audio", icono: "orden" },
    { claves: ["3d", "modelo", "stl", "malla", "model", "mesh"], texto: "tipo: 3D", en: "type: 3D", token: "tipo:modelo", icono: "forma" },
    { claves: ["pdf", "documento", "document"], texto: "tipo: documentos", en: "type: documents", token: "tipo:documento", icono: "pegar" },
    { claves: ["fuente", "tipografía", "tipografia", "letra", "font", "typeface"], texto: "tipo: fuentes", en: "type: fonts", token: "tipo:tipografia", icono: "etiqueta" },
    { claves: ["web", "webs", "página", "páginas", "pagina", "paginas", "html", "page", "pages", "website"], texto: "tipo: páginas web", en: "type: web pages", token: "tipo:web", icono: "externo" },
    { claves: ["hoy", "today"], texto: "importado hoy", en: "imported today", token: "fecha:hoy", icono: "fecha" },
    { claves: ["ayer", "yesterday"], texto: "importado ayer", en: "imported yesterday", token: "fecha:ayer", icono: "fecha" },
    { claves: ["semana", "reciente", "recientes", "week", "recent"], texto: "importado esta semana", en: "imported this week", token: "fecha:7d", icono: "fecha" },
    { claves: ["mes", "month"], texto: "importado este mes", en: "imported this month", token: "fecha:30d", icono: "fecha" },
    { claves: ["repetidos", "duplicados", "copias", "duplicates", "dupes"], texto: "solo repetidos", en: "duplicates only", token: "repetidos:si", icono: "repetidos" },
    { claves: ["estrellas", "favoritos", "mejores", "stars", "rating", "favorites", "best"], texto: "4 estrellas o más", en: "4 stars or more", token: "estrellas:>=4", icono: "estrella" },
    { claves: ["apaisada", "horizontal", "landscape"], texto: "forma: apaisada", en: "shape: landscape", token: "orientacion:apaisada", icono: "forma" },
    { claves: ["vertical", "retrato", "portrait"], texto: "forma: vertical", en: "shape: portrait", token: "orientacion:vertical", icono: "forma" },
    { claves: ["cuadrada", "square"], texto: "forma: cuadrada", en: "shape: square", token: "orientacion:cuadrada", icono: "forma" },
    { claves: ["papelera", "tirado", "trash", "deleted"], texto: "la papelera", en: "the trash", token: "papelera:si", icono: "papelera" },
    { claves: ["+18", "adulto", "adult", "nsfw"], texto: "marcado +18", en: "marked 18+", token: "adulto:si", icono: "escudo" }
]

/// Lo que escribe una sugerencia en el buscador, en el idioma de la interfaz.
function tokenDe(sug) {
    var i = sug.token.indexOf(":")
    return filtro(sug.token.substring(0, i), sug.token.substring(i + 1))
}

/// Si un trozo del buscador es esa sugerencia, escrita en cualquier idioma.
function esSugerencia(trozo, sug) {
    var i = sug.token.indexOf(":")
    var campo = sug.token.substring(0, i)
    return esCampo(trozo, campo)
           && valorDeDentro(campo, valorDe(trozo)) === sug.token.substring(i + 1)
}

/// Lo que se enseña de una sugerencia, en el idioma de la interfaz. El token
/// que se escribe en el buscador es el mismo en los dos: el núcleo los
/// entiende todos (ver `filtro.rs`).
function textoDe(sug) {
    return Qt.uiLanguage === "en" ? sug.en : sug.texto
}
