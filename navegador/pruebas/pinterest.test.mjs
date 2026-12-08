// Pruebas de pinterest-datos.js con la forma de lo que sirve Pinterest: cada
// pin de la cuadrícula en su `data-test-id="pin"`, la imagen fuera del enlace
// (encima van capas con los botones) y su `srcset` con los tamaños del CDN,
// el último «originals».
import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import "./idioma.mjs";
import { JSDOM } from "jsdom";

const require = createRequire(import.meta.url);
const p = require("../pinterest-datos.js");

const H = "e76af72bde051ee3abf252cac2a3ae1e";
const SRCSET = `https://i.pinimg.com/236x/e7/6a/f7/${H}.jpg 1x, https://i.pinimg.com/474x/e7/6a/f7/${H}.jpg 2x, https://i.pinimg.com/736x/e7/6a/f7/${H}.jpg 3x, https://i.pinimg.com/originals/e7/6a/f7/${H}.jpg 4x`;
const V = "0a1b2c3d4e5f60718293a4b5c6d7e8f9";

const HTML = `
<div data-test-id="masonry-container">
  <div data-test-id="pin" data-grid-item="true">
    <a href="/pin/536891047215882350/?n=1&amp;epik=abc" aria-label="Zorro en acuarela"></a>
    <div><img class="foto" src="https://i.pinimg.com/236x/e7/6a/f7/${H}.jpg" srcset="${SRCSET}" alt="Zorro en acuarela   con flores"></div>
  </div>
  <div data-test-id="pin" data-grid-item="true">
    <a href="https://es.pinterest.com/pin/112233445566/"><img class="generica" src="https://i.pinimg.com/236x/aa/bb/cc/aabbccddeeff00112233445566778899.png" alt="Pin"></a>
  </div>
  <div data-test-id="pin" data-grid-item="true">
    <a href="/pin/998877/"></a>
    <video class="video" src="blob:https://www.pinterest.com/1234" poster="https://i.pinimg.com/videos/thumbnails/originals/0a/1b/2c/${V}.0000000.jpg"></video>
  </div>
</div>
<img class="avatar" src="https://i.pinimg.com/75x75_RS/11/22/33/112233.jpg">`;

function pagina(url = "https://www.pinterest.com/") {
  const dom = new JSDOM(HTML, { url });
  return { doc: dom.window.document, loc: dom.window.location };
}

test("el enlace del pin, limpio, aunque la imagen no vaya dentro del enlace", () => {
  const { doc, loc } = pagina();
  assert.equal(p.pinDe(doc.querySelector(".foto"), loc), "https://www.pinterest.com/pin/536891047215882350/");
  assert.equal(p.pinDe(doc.querySelector(".generica"), loc), "https://es.pinterest.com/pin/112233445566/");
});

test("en la página de un pin, sin tarjeta, el pin es la página", () => {
  const dom = new JSDOM(`<img class="grande" src="https://i.pinimg.com/736x/e7/6a/f7/${H}.jpg">`,
                        { url: "https://es.pinterest.com/pin/536891047215882350/?utm=x" });
  const el = dom.window.document.querySelector(".grande");
  assert.equal(p.pinDe(el, dom.window.location), "https://es.pinterest.com/pin/536891047215882350/");
});

test("de la miniatura se guarda la original, con el pin de origen", () => {
  const { doc, loc } = pagina();
  const a = p.archivoPinterest(doc.querySelector(".foto"), loc);
  assert.equal(a.url, `https://i.pinimg.com/originals/e7/6a/f7/${H}.jpg`);
  assert.equal(a.origen, "https://www.pinterest.com/pin/536891047215882350/");
  assert.equal(a.nombre, "Zorro en acuarela con flores");
  assert.equal(a.como, "original");
  // Si la original es otro formato, se prueban; y al final, la de 736 px.
  assert.ok(a.alternativas.includes(`https://i.pinimg.com/originals/e7/6a/f7/${H}.png`));
  assert.ok(a.alternativas.includes(`https://i.pinimg.com/736x/e7/6a/f7/${H}.jpg`));
});

test("sin srcset, de la reducida sale la original; «Pin» no es un nombre", () => {
  const { doc, loc } = pagina();
  const a = p.archivoPinterest(doc.querySelector(".generica"), loc);
  assert.equal(a.url, "https://i.pinimg.com/originals/aa/bb/cc/aabbccddeeff00112233445566778899.png");
  assert.equal(a.nombre, "pinterest");
});

test("de un vídeo, el mp4 entero que dice su cartel; si no, el cartel", () => {
  const { doc, loc } = pagina();
  const a = p.archivoPinterest(doc.querySelector(".video"), loc);
  assert.equal(a.url, `https://v1.pinimg.com/videos/iht/expMp4/0a/1b/2c/${V}_720w.mp4`);
  assert.ok(a.alternativas.includes(`https://v1.pinimg.com/videos/mc/720p/0a/1b/2c/${V}.mp4`));
  assert.equal(a.origen, "https://www.pinterest.com/pin/998877/");
  assert.equal(a.alternativas.at(-1), `https://i.pinimg.com/videos/thumbnails/originals/0a/1b/2c/${V}.0000000.jpg`);
});

test("de la lista de trozos sale el mp4 de 720 aunque la página bajara el de 360", () => {
  assert.equal(p.videosPinterest(`https://v1.pinimg.com/videos/iht/hls/0a/1b/2c/${V}_360w.m3u8`)[0],
               `https://v1.pinimg.com/videos/iht/expMp4/0a/1b/2c/${V}_720w.mp4`);
});

test("sin cartel, la lista de trozos de este vídeo; la de otro, no", () => {
  const dom = new JSDOM(`<div data-test-id="pin"><a href="/pin/5/"></a>
    <video class="v" src="https://v1.pinimg.com/videos/iht/hls/0a/1b/2c/${V}.m3u8"></video></div>`,
                        { url: "https://www.pinterest.com/" });
  const cargados = [
    `https://v1.pinimg.com/videos/iht/hls/0a/1b/2c/${V}_720w.m3u8`,
    "https://v1.pinimg.com/videos/iht/hls/ff/ee/dd/ffeeddccbbaa99887766554433221100_720w.m3u8",
  ];
  const a = p.archivoPinterest(dom.window.document.querySelector(".v"), dom.window.location, cargados);
  const todas = [a.url, ...a.alternativas];
  assert.equal(a.url, `https://v1.pinimg.com/videos/iht/expMp4/0a/1b/2c/${V}_720w.mp4`);
  assert.ok(!todas.some((u) => u.includes("ffeedd")));
});

test("bajo el ratón: el pin aunque haya capas encima; los avatares no", () => {
  const { doc } = pagina();
  const foto = doc.querySelector(".foto");
  const avatar = doc.querySelector(".avatar");
  const capa = doc.createElement("div");
  const caja = (el, lado) => (el.getBoundingClientRect = () => ({ left: 0, top: 0, right: lado, bottom: lado, width: lado, height: lado }));
  caja(foto, 236);
  caja(avatar, 236);
  doc.elementsFromPoint = () => [capa, foto];
  assert.equal(p.medioDePinterest(doc, 10, 10), foto);
  doc.elementsFromPoint = () => [capa, avatar];
  assert.equal(p.medioDePinterest(doc, 10, 10), null);
});

test("direcciones que no son de Pinterest no se tocan", () => {
  assert.deepEqual(p.originalesPinterest("https://example.com/a.jpg"), []);
  assert.deepEqual(p.videosPinterest("blob:https://www.pinterest.com/1"), []);
  assert.equal(p.enlacePin("https://example.com/pin/1/", new URL("https://www.pinterest.com/")), null);
});
