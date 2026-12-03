// «Elegir imágenes de esta página»: todas las que hay, en una cuadrícula, para
// marcar las que se quieran y guardarlas de una vez.
//
// La mete el fondo en la pestaña cuando se pide (ventanita o atajo), detrás de
// aviso.js y elegir.js. Vive en una sombra: los estilos de la página no la
// tocan. Se puede meter varias veces; por eso va todo en `var` y funciones.
"use strict";

/// Las imágenes de la página que son contenido, cada una a su mayor tamaño y
/// sin repetir: las <img> (también las de <picture>), los carteles de los
/// vídeos y los fondos puestos por CSS. `minimo` deja fuera iconos y avatares.
function imagenesDeLaPagina(doc, minimo = 120) {
  const base = doc.baseURI;
  const vistas = new Map();
  const poner = (url, ancho, alto, nombre) => {
    if (!url) return;
    let u;
    try {
      u = new URL(url, base).href;
    } catch (_) {
      return;
    }
    // Un «blob:» solo vale dentro de la página: ni el fondo ni Grimorio pueden
    // bajarlo. Los `data:` pequeños son huecos mientras carga la de verdad.
    if (!/^(https?:|data:image\/)/.test(u) || (u.startsWith("data:") && u.length < 2000)) return;
    if (!vistas.has(u)) vistas.set(u, { url: u, ancho: ancho || 0, alto: alto || 0, nombre: (nombre || "").trim().slice(0, 120) });
  };
  for (const img of doc.images) {
    const caja = img.getBoundingClientRect();
    const ancho = Math.max(img.naturalWidth || 0, caja.width);
    const alto = Math.max(img.naturalHeight || 0, caja.height);
    if (Math.max(ancho, alto) < minimo || Math.min(ancho, alto) < minimo / 3) continue;
    const deFuentes = img.parentElement && img.parentElement.tagName === "PICTURE" && img.currentSrc;
    poner(mejorDeSrcset(img.getAttribute("srcset")) || deFuentes || img.currentSrc || img.src,
          img.naturalWidth, img.naturalHeight, img.alt || img.title);
  }
  for (const v of doc.querySelectorAll("video[poster]")) poner(v.getAttribute("poster"), v.videoWidth, v.videoHeight, v.title);
  const vista = doc.defaultView;
  for (const el of doc.querySelectorAll("div, a, section, figure, span, li, header")) {
    const caja = el.getBoundingClientRect();
    if (caja.width < minimo || caja.height < minimo) continue;
    const m = /url\(["']?([^"')]+)["']?\)/.exec(vista.getComputedStyle(el).backgroundImage || "");
    if (m) poner(m[1], 0, 0, el.getAttribute("aria-label") || el.title);
  }
  return [...vistas.values()];
}

function galeriaGrimorio() {
  const anterior = document.querySelector("[data-grimorio-galeria]");
  if (anterior) {
    // Pedirla otra vez con ella abierta la cierra.
    anterior.cerrar ? anterior.cerrar() : anterior.remove();
    return;
  }
  const t = textoGrimorio;
  const imagenes = imagenesDeLaPagina(document);
  if (imagenes.length === 0) {
    avisoGrimorio({ estado: "error", titulo: t("galeriaVacia"), detalle: t("galeriaVaciaPista") });
    return;
  }
  const raiz = document.createElement("div");
  raiz.dataset.grimorioGaleria = "";
  raiz.style.cssText = "position:fixed;inset:0;z-index:2147483646;";
  const sombra = raiz.attachShadow({ mode: "open" });
  sombra.innerHTML = `
    <style>
      * { box-sizing: border-box; }
      .todo { position: absolute; inset: 0; display: flex; flex-direction: column;
              font: 14px/1.4 system-ui, sans-serif; color: #efece6; background: #17171a; }
      .barra { display: flex; flex-wrap: wrap; gap: 10px; align-items: center; padding: 12px 20px; border-bottom: 1px solid #303037; }
      .titulo { font-weight: 650; font-size: 15px; margin-right: auto; }
      button { font: 600 13px/1 system-ui, sans-serif; color: #efece6; background: #26262c;
               border: 1px solid #44444d; border-radius: 8px; padding: 10px 14px; cursor: pointer; }
      button:hover { background: #31313a; }
      button:focus-visible { outline: 2px solid #67b7bd; outline-offset: 2px; }
      .guardar { background: #67b7bd; border-color: #67b7bd; color: #101214; }
      .guardar:hover { background: #7cc5ca; }
      .guardar[disabled] { opacity: .45; cursor: default; }
      .rejilla { flex: 1; overflow: auto; overscroll-behavior: contain; padding: 20px; display: grid; gap: 12px;
                 grid-template-columns: repeat(auto-fill, minmax(170px, 1fr)); align-content: start; }
      .pieza { position: relative; height: 170px; padding: 0; overflow: hidden; background: #202025; border: 2px solid transparent; }
      .pieza img { width: 100%; height: 100%; object-fit: contain; display: block; }
      .pieza[aria-pressed="true"] { border-color: #67b7bd; }
      .marca { position: absolute; top: 8px; left: 8px; width: 22px; height: 22px; border-radius: 6px;
               background: rgba(20,20,22,.8); border: 1px solid #8d8a83; display: grid; place-items: center; font-size: 13px; }
      .pieza[aria-pressed="true"] .marca { background: #67b7bd; border-color: #67b7bd; color: #101214; }
      .pieza[aria-pressed="true"] .marca::after { content: "✓"; }
      .medida { position: absolute; right: 6px; bottom: 6px; font-size: 11px; font-weight: 500; line-height: 1;
                padding: 4px 6px; border-radius: 4px; background: rgba(20,20,22,.8); }
    </style>
    <div class="todo" role="dialog" aria-modal="true">
      <div class="barra"><span class="titulo"></span>
        <button class="marcar"></button><button class="cerrar"></button><button class="guardar"></button></div>
      <div class="rejilla"></div>
    </div>`;
  const $ = (s) => sombra.querySelector(s);
  $(".todo").setAttribute("aria-label", t("accionElegir"));
  $(".titulo").textContent = t("galeriaTitulo", imagenes.length);
  $(".cerrar").textContent = t("galeriaCerrar");
  const marcadas = new Set();
  const piezas = [];

  function pintar() {
    for (const p of piezas) p.boton.setAttribute("aria-pressed", String(marcadas.has(p.imagen)));
    $(".guardar").disabled = marcadas.size === 0;
    $(".guardar").textContent = marcadas.size ? t("galeriaGuardar", marcadas.size) : t("galeriaNinguna");
    $(".marcar").textContent = marcadas.size === piezas.length ? t("galeriaQuitar") : t("galeriaTodas");
  }

  let ultima = -1;
  imagenes.forEach((imagen) => {
    const boton = document.createElement("button");
    boton.className = "pieza";
    boton.title = imagen.nombre;
    boton.setAttribute("aria-label", imagen.nombre || t("galeriaImagen"));
    const img = document.createElement("img");
    img.alt = "";
    const medida = document.createElement("span");
    medida.className = "medida";
    medida.hidden = true;
    img.addEventListener("load", () => {
      medida.hidden = !img.naturalWidth;
      medida.textContent = `${img.naturalWidth}×${img.naturalHeight}`;
    });
    // Sin `loading=lazy`: la rejilla es lo único que se ve, y casi todas están
    // ya en la caché de la página.
    img.src = imagen.url;
    const marca = document.createElement("span");
    marca.className = "marca";
    boton.append(img, marca, medida);
    const pieza = { boton, imagen };
    piezas.push(pieza);
    boton.addEventListener("click", (e) => {
      const i = piezas.indexOf(pieza);
      const poner = !marcadas.has(imagen);
      // Con Mayús, de la última pulsada hasta esta.
      const desde = e.shiftKey && ultima >= 0 ? Math.min(ultima, i) : i;
      const hasta = e.shiftKey && ultima >= 0 ? Math.max(ultima, i) : i;
      for (let k = desde; k <= hasta; k++) poner ? marcadas.add(piezas[k].imagen) : marcadas.delete(piezas[k].imagen);
      ultima = i;
      pintar();
    });
    $(".rejilla").append(boton);
  });

  function cerrar() {
    removeEventListener("keydown", tecla, true);
    raiz.remove();
  }
  // En captura y sin dejarla pasar: las teclas no son para la página de debajo.
  function tecla(e) {
    e.stopPropagation();
    if (e.key === "Escape") cerrar();
  }
  raiz.cerrar = cerrar;
  addEventListener("keydown", tecla, true);
  $(".cerrar").addEventListener("click", cerrar);
  $(".marcar").addEventListener("click", () => {
    const todas = marcadas.size === piezas.length;
    for (const p of piezas) todas ? marcadas.delete(p.imagen) : marcadas.add(p.imagen);
    pintar();
  });
  $(".guardar").addEventListener("click", () => {
    const lista = imagenes.filter((i) => marcadas.has(i));
    cerrar();
    guardarDeLaGaleria(lista);
  });
  pintar();
  document.documentElement.append(raiz);
  $(".cerrar").focus();
}

/// De una en una, contando por dónde va: veinte fotos grandes tardan, y un
/// solo mensaje con todas no diría nada hasta el final.
async function guardarDeLaGaleria(lista) {
  const resultados = [];
  for (const [i, imagen] of lista.entries()) {
    avisoGrimorio({ estado: "en curso", titulo: lista.length === 1 ? textoGrimorio("avisoGuardando")
                                                                   : textoGrimorio("galeriaVaPor", i + 1, lista.length) });
    let r;
    try {
      r = await chrome.runtime.sendMessage({ tipo: "guardar", lista: [
        { url: imagen.url, origen: location.href, nombre: imagen.nombre || document.title }] });
    } catch (e) {
      r = { resultados: [{ ok: false, error: String(e.message || e) }] };
    }
    const uno = ((r && r.resultados) || [])[0] || { ok: false, error: textoGrimorio("errorSinRespuesta") };
    resultados.push(uno);
    // Sin conexión con Grimorio las demás van a fallar igual.
    if (uno.sinConectar) break;
  }
  avisoGrimorio(avisoDeResultado({ resultados }, lista.length));
}

if (typeof module !== "undefined") module.exports = { imagenesDeLaPagina };
