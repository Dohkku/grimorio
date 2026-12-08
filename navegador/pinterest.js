// El botón de Pinterest: al pasar por encima de un pin sale «a Grimorio», y
// el clic derecho guarda lo mismo. Se guarda la imagen original, no la
// reducida que se ve, y como origen el enlace del pin («/pin/123/»), para
// tener siempre de dónde salió (ver pinterest-datos.js). El botón es el de
// boton.js.
"use strict";

(() => {
  /// Las listas de trozos de vídeo que ha bajado la página. Las lee el fondo
  /// en el mundo de la página: desde aquí no se ven.
  async function listasDeVideo() {
    try {
      const r = await chrome.runtime.sendMessage({ tipo: "cargadas", que: "m3u8" });
      return ((r && r.entradas) || []).map((e) => e.name);
    } catch (_) {
      return [];
    }
  }

  async function guardar(medio) {
    const cargados = medio.tagName === "VIDEO" ? await listasDeVideo() : [];
    const a = archivoPinterest(medio, location, cargados);
    if (!a) return guardarYAvisar([], textoGrimorio("motivoSinArchivo"));
    return guardarYAvisar([{ url: a.url, alternativas: a.alternativas, origen: a.origen, nombre: a.nombre }], a.como);
  }

  botonGrimorio({ medioBajo: (e) => medioDePinterest(document, e.clientX, e.clientY), guardar });
})();
