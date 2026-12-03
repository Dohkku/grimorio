import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { JSDOM } from "jsdom";
import "./idioma.mjs";

const require = createRequire(import.meta.url);
Object.assign(globalThis, require("../elegir.js"));
const { imagenesDeLaPagina } = require("../galeria.js");

/// Una página con las medidas puestas a mano: jsdom no pinta.
function pagina(html) {
  const { document } = new JSDOM(html, { url: "https://ejemplo.com/a/" }).window;
  for (const el of document.querySelectorAll("[data-caja]")) {
    const [width, height] = el.dataset.caja.split("x").map(Number);
    el.getBoundingClientRect = () => ({ width, height, left: 0, top: 0, right: width, bottom: height });
  }
  return document;
}

test("coge las grandes a su mayor tamaño y deja los iconos", () => {
  const r = imagenesDeLaPagina(pagina(`
    <img src="p.jpg" srcset="p-400.jpg 400w, p-1600.jpg 1600w" alt="Una casa" data-caja="400x300">
    <img src="icono.png" data-caja="24x24">
    <img src="raya.png" data-caja="600x4">`));
  assert.deepEqual(r.map((i) => i.url), ["https://ejemplo.com/a/p-1600.jpg"]);
  assert.equal(r[0].nombre, "Una casa");
});

test("sin repetir, y con carteles de vídeo y fondos de CSS", () => {
  const r = imagenesDeLaPagina(pagina(`
    <img src="/x.jpg" data-caja="300x300"><img src="https://ejemplo.com/x.jpg" data-caja="300x300">
    <video poster="/cartel.jpg"></video>
    <div style="background-image:url('/fondo.webp')" data-caja="500x400"></div>
    <div style="background-image:url('/chico.webp')" data-caja="40x40"></div>`));
  assert.deepEqual(r.map((i) => new URL(i.url).pathname), ["/x.jpg", "/cartel.jpg", "/fondo.webp"]);
});

test("lo que no se puede bajar desde fuera de la página no sale", () => {
  const r = imagenesDeLaPagina(pagina(`
    <img src="blob:https://ejemplo.com/1" data-caja="300x300">
    <img src="data:image/gif;base64,R0lGODlhAQABAAAAACw=" data-caja="300x300">`));
  assert.equal(r.length, 0);
});
