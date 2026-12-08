// Qué guardar de Pinterest: la imagen original, no la reducida que se ve, y
// el pin del que sale, que es lo que queda como origen para poder citar la
// fuente.
//
// Va aparte de pinterest.js para poder probarlo sin navegador (ver
// pruebas/pinterest.test.mjs). Nada de aquí usa las clases de Pinterest, que
// cambian: se apoya en las direcciones de su CDN (i.pinimg.com), en los
// enlaces a los pines («/pin/123/») y en el `data-test-id` que marca cada pin
// de una cuadrícula.
//
// Cada imagen de Pinterest está en el CDN en varios tamaños con el mismo
// nombre: «…/236x/ab/cd/ef/<hash>.jpg», «…/736x/…», «…/originals/…». La de
// «originals» es la que subió quien la pineó. Su extensión no siempre es la
// de las reducidas (un png original se sirve reducido en jpg), así que se
// prueban varias y, si ninguna, la de 736 px.
//
// Los vídeos se reproducen desde un «blob:» por trozos (HLS), sin dirección
// que bajar. El cartel y la lista de trozos llevan el mismo nombre que el mp4
// entero, que se deduce de ellos.
"use strict";

const RE_PINIMG = /^https?:\/\/i\.pinimg\.com\/(?:\d+x\d*|originals)\/([0-9a-f]{2}\/[0-9a-f]{2}\/[0-9a-f]{2}\/[0-9a-f]+)\.(jpe?g|png|gif|webp)(?:[?#].*)?$/i;

/// La dirección limpia de un pin («https://www.pinterest.com/pin/123/») a
/// partir de un enlace o de la dirección de la página, o null si no lo es.
/// Sin «?»: Pinterest le cuelga parámetros de seguimiento.
function enlacePin(href, loc) {
  if (!href) return null;
  let u;
  try {
    u = new URL(href, loc.href);
  } catch (_) {
    return null;
  }
  if (!/(^|\.)pinterest\.[a-z.]+$/.test(u.hostname)) return null;
  const m = u.pathname.match(/^\/pin\/([^/?#]+)/);
  return m ? `${u.origin}/pin/${m[1]}/` : null;
}

/// El pin de lo que hay bajo el ratón: el enlace de su tarjeta en una
/// cuadrícula (la imagen no siempre va dentro del enlace: encima hay capas
/// con los botones), o la página si es la de un pin.
function pinDe(el, loc) {
  const a = el.closest && el.closest('a[href*="/pin/"]');
  const deEnlace = a && enlacePin(a.getAttribute("href"), loc);
  if (deEnlace) return deEnlace;
  const tarjeta = el.closest && el.closest('[data-test-id="pin"], [data-test-id="pinWrapper"], [data-grid-item]');
  if (tarjeta) {
    for (const enlace of tarjeta.querySelectorAll('a[href*="/pin/"]')) {
      const e = enlacePin(enlace.getAttribute("href"), loc);
      if (e) return e;
    }
  }
  return enlacePin(loc.href, loc);
}

/// Las direcciones de la imagen original, de mejor a peor, a partir de
/// cualquiera de sus tamaños. Vacío si no es del CDN de Pinterest.
function originalesPinterest(url) {
  const m = String(url || "").match(RE_PINIMG);
  if (!m) return [];
  const [, ruta, ext] = m;
  const base = "https://i.pinimg.com/";
  const exts = [ext.toLowerCase(), "jpg", "png", "gif", "webp"].filter((e, i, l) => l.indexOf(e) === i);
  return [...exts.map((e) => `${base}originals/${ruta}.${e}`), `${base}736x/${ruta}.${ext}`];
}

/// El mp4 entero de un vídeo, a partir de su cartel o de su lista de trozos:
/// - «i.pinimg.com/videos/thumbnails/originals/ab/cd/ef/<hash>.0000000.jpg»
/// - «v1.pinimg.com/videos/mc/hls/ab/cd/ef/<hash>.m3u8»
/// - «v1.pinimg.com/videos/iht/hls/ab/cd/ef/<hash>_720w.m3u8»
/// Vacío si no es ninguna de esas.
///
/// Hoy (diciembre de 2026) el bueno es «iht/expMp4/…_720w.mp4», el mayor que
/// sirven; «mc/720p/…» es como estaban los vídeos más viejos. Los menores van
/// de repuesto.
function videosPinterest(url) {
  const m = String(url || "").match(
    /\/videos\/(?:iht\/hls|mc\/hls|thumbnails\/originals)\/([0-9a-f]{2}\/[0-9a-f]{2}\/[0-9a-f]{2}\/[0-9a-f]{16,})(?:_\d+w)?(?:\.\d+)?\.(?:m3u8|jpe?g|png)/i);
  if (!m) return [];
  const v = "https://v1.pinimg.com/videos/";
  return [`${v}iht/expMp4/${m[1]}_720w.mp4`, `${v}mc/720p/${m[1]}.mp4`,
          `${v}iht/expMp4/${m[1]}_540w.mp4`, `${v}iht/expMp4/${m[1]}_360w.mp4`];
}

/// El nombre: el texto alternativo de la imagen, que en Pinterest es el
/// título o la descripción del pin. «Pin» a secas no dice nada.
function nombrePinterest(el) {
  const img = el.tagName === "IMG" ? el : el.closest && (el.closest('[data-test-id="pin"], [data-grid-item]') || el.parentElement);
  const fuente = img && img.tagName === "IMG" ? img : img && img.querySelector && img.querySelector("img[alt]");
  const alt = String((fuente && fuente.getAttribute("alt")) || "").replace(/\s+/g, " ").trim();
  if (!alt || /^(pin|this may contain:?)$/i.test(alt)) return "";
  return alt.replace(/^this may contain:?\s*/i, "").slice(0, 80).trim();
}

/// Lo que se manda a guardar para `el` (una <img> o un <video>), con `como`
/// para el aviso; null si no es de Pinterest. `cargados` son las direcciones
/// que ha bajado la página, para encontrar la lista de trozos de un vídeo.
function archivoPinterest(el, loc, cargados = []) {
  const origen = pinDe(el, loc) || loc.href;
  const nombre = nombrePinterest(el) || "pinterest";
  if (el.tagName === "VIDEO") {
    const cartel = el.getAttribute("poster") || "";
    const fuentes = [el.currentSrc, el.getAttribute("src"), ...[...el.querySelectorAll("source")].map((s) => s.getAttribute("src"))];
    // La lista de trozos de este vídeo, si se sabe cuál es: la que comparte
    // nombre con el cartel o con alguna fuente.
    const hash = (s) => (String(s).match(/\/([0-9a-f]{16,})[._]/i) || [])[1];
    const propios = new Set([cartel, ...fuentes].map(hash).filter(Boolean));
    const listas = cargados.filter((u) => /\.m3u8/.test(u) && propios.has(hash(u)));
    const videos = [...fuentes, ...listas, cartel].flatMap(videosPinterest);
    const unicos = [...new Set(videos)];
    // Si el vídeo no se encuentra, al menos el cartel.
    const resto = cartel && /^https?:/.test(cartel) ? [cartel] : [];
    if (unicos.length) {
      return { url: unicos[0], alternativas: [...unicos.slice(1), ...resto], origen, nombre,
               como: chrome.i18n.getMessage("comoOriginal") };
    }
    if (resto.length) return { url: resto[0], alternativas: [], origen, nombre, como: chrome.i18n.getMessage("comoCartel") };
    return null;
  }
  const vista = mejorDeSrcsetPinterest(el.getAttribute("srcset")) || el.currentSrc || el.getAttribute("src") || "";
  const originales = originalesPinterest(vista);
  if (!originales.length) {
    return /^https?:/.test(vista) ? { url: vista, alternativas: [], origen, nombre, como: "" } : null;
  }
  return { url: originales[0], alternativas: [...originales.slice(1), vista].filter((u, i, l) => l.indexOf(u) === i),
           origen, nombre, como: chrome.i18n.getMessage("comoOriginal") };
}

/// Lo más grande del `srcset`, que en Pinterest ya suele ser «originals»
/// («… 4x»). Igual que `mejorDeSrcset` de elegir.js, aquí para no depender de
/// él en las pruebas.
function mejorDeSrcsetPinterest(srcset) {
  if (!srcset) return null;
  let mejor = null;
  let n = -1;
  for (const trozo of srcset.split(/,\s+(?=\S)/)) {
    const [url, d = "1x"] = trozo.trim().split(/\s+/);
    const v = d.endsWith("w") ? parseFloat(d) : parseFloat(d) * 1000;
    if (url && v > n) {
      n = v;
      mejor = url;
    }
  }
  return mejor;
}

/// El medio que se guardaría bajo el ratón: la imagen o el vídeo de un pin.
/// Pinterest tapa la imagen con capas (botones, degradado), así que se mira
/// todo lo que hay en ese punto.
function medioDePinterest(doc, x, y) {
  for (const el of doc.elementsFromPoint(x, y)) {
    if (el.tagName === "VIDEO") return el;
    if (el.tagName !== "IMG") continue;
    const src = el.currentSrc || el.getAttribute("src") || "";
    // Avatares y logos también son del CDN; los pines no bajan de 150 px.
    const r = el.getBoundingClientRect();
    if (/pinimg\.com/.test(src) && !/\/(75x75|30x30|60x60|140x140)(_RS)?\//.test(src) && Math.max(r.width, r.height) >= 100) return el;
  }
  return null;
}

// Para las pruebas en Node; en el navegador esto no existe y no hace nada.
if (typeof module !== "undefined") {
  module.exports = { enlacePin, pinDe, originalesPinterest, videosPinterest, nombrePinterest, archivoPinterest, medioDePinterest };
}
