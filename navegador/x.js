// El botón de X (Twitter): al pasar por encima de una foto, un vídeo o un gif
// sale «a Grimorio».
//
// El clic derecho no basta en X: la foto que se ve es una versión reducida
// («name=small») y está tapada por capas, y el vídeo se reproduce desde un
// «blob:», sin dirección que bajar. Así que se mira qué hay bajo el ratón
// atravesando las capas (`medioBajoX`, de x-datos.js) y:
// - de una foto se pide la original («name=orig»);
// - de un vídeo, el mp4 más grande de los que la página tiene en los datos de
//   su reproductor (los lee el fondo: desde aquí no se ven).
// El botón es el de boton.js.
"use strict";

(() => {
  /// Las versiones del vídeo, de los datos de la página. Se le pone una marca
  /// para que el fondo sepa cuál es, y se le quita al acabar.
  async function variantesDe(video) {
    const marca = Math.random().toString(36).slice(2);
    video.dataset.grimorioVideo = marca;
    try {
      const r = await chrome.runtime.sendMessage({ tipo: "x", marca, clave: claveX(video.getAttribute("poster")) });
      return (r && r.variantes) || [];
    } finally {
      delete video.dataset.grimorioVideo;
    }
  }

  function nombreEnPagina(medio, origen) {
    return nombreX({ text: textoEnPagina(medio) }, origen);
  }

  async function guardarFoto(img) {
    const origen = tuitX(img, location) || location.href;
    const vista = mejorDeImagen(img);
    const url = fotoOriginalX(vista);
    const lista = [{ url, alternativas: url !== vista ? [vista] : [], origen, nombre: nombreEnPagina(img, origen) }];
    return guardarYAvisar(lista, url !== vista ? textoGrimorio("comoOriginal")
                                               : textoGrimorio("comoLoQueSeVe", textoGrimorio("motivoXNoEsDeX")));
  }

  async function guardarVideo(video) {
    const origen = tuitX(video, location);
    // Un gif es un mp4 con dirección de verdad: se baja tal cual.
    if (/^https:\/\/video\.twimg\.com\//.test(video.currentSrc || video.src || "")) {
      const url = video.currentSrc || video.src;
      return guardarYAvisar([{ url, origen: origen || location.href, nombre: nombreEnPagina(video, origen) }],
                            textoGrimorio("comoOriginal"));
    }
    const v = mejorVideoX(await variantesDe(video));
    if (v) {
      return guardarYAvisar([{ url: v.url, alternativas: v.alternativas, origen: origen || location.href,
                               nombre: nombreEnPagina(video, origen) }],
                            v.ancho ? textoGrimorio("comoTamanoOriginal", v.ancho, v.alto) : textoGrimorio("comoOriginal"));
    }
    const motivo = textoGrimorio("motivoXSinVideo");
    avisoGrimorio({ estado: "error", titulo: textoGrimorio("avisoNoGuardado"), detalle: motivo });
    return { ok: false, error: motivo };
  }

  async function guardar(medio) {
    if (medio.tagName === "IMG") return guardarFoto(medio);
    avisoGrimorio({ estado: "en curso", titulo: textoGrimorio("avisoBuscando") });
    return guardarVideo(medio);
  }

  botonGrimorio({ medioBajo: (e) => medioBajoX(document, e.clientX, e.clientY), guardar });
})();
