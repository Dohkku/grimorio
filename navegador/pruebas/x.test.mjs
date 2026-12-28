// Pruebas de x-datos.js con la forma de lo que X sirve: un tuit en el feed
// con su hora enlazada, una foto que enlaza a «/photo/1», un tuit citado y los
// datos que React cuelga del reproductor. Sin clases de X, igual que el código.
import { test } from "node:test";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { JSDOM } from "jsdom";

const require = createRequire(import.meta.url);
const x = require("../x-datos.js");

const HTML = `
<main>
  <article>
    <a href="/aranita"><img class="avatar" src="https://pbs.twimg.com/profile_images/1/a_normal.jpg"></a>
    <a href="/aranita/status/1800000000000000001"><time datetime="2026-10-01">1 oct</time></a>
    <div data-testid="tweetText" lang="es">Bocetos de hoy https://t.co/AbC123</div>
    <a href="/aranita/status/1800000000000000001/photo/1">
      <div><img class="foto" src="https://pbs.twimg.com/media/GaBcDeF?format=jpg&amp;name=small"></div>
    </a>
    <div><video class="video" poster="https://pbs.twimg.com/ext_tw_video_thumb/1575559336759263233/pu/img/Kvc2.jpg" src="blob:https://x.com/1"></video></div>
    <div role="link"><a href="/otro/status/1700000000000000002">citado</a></div>
  </article>
  <img class="suelta" src="https://pbs.twimg.com/media/Zz?format=png&amp;name=900x900">
</main>`;

function pagina(url = "https://x.com/home") {
  const dom = new JSDOM(HTML, { url });
  return { doc: dom.window.document, loc: dom.window.location };
}

function variantes(id) {
  const base = `https://video.twimg.com/ext_tw_video/${id}/pu`;
  return [
    { bitrate: null, content_type: "application/x-mpegURL", url: `${base}/pl/3qM.m3u8?tag=12` },
    { bitrate: 256000, content_type: "video/mp4", url: `${base}/vid/480x270/Yq.mp4?tag=12` },
    { bitrate: 2176000, content_type: "video/mp4", url: `${base}/vid/1280x720/AO.mp4?tag=12` },
  ];
}

/// `variantesEnPagina` corre dentro de la página: aquí, con los globales de jsdom.
function enPagina(doc, video, clave) {
  video.dataset.grimorioVideo = "m1";
  const antes = { document: globalThis.document, window: globalThis.window, Node: globalThis.Node };
  Object.assign(globalThis, { document: doc, window: doc.defaultView, Node: doc.defaultView.Node });
  try {
    return x.variantesEnPagina("m1", clave);
  } finally {
    Object.assign(globalThis, antes);
  }
}

const ID = "1575559336759263233";

test("el enlace de un tuit, limpio, venga de x.com o de twitter.com", () => {
  const { loc } = pagina();
  assert.equal(x.enlaceX("/aranita/status/18/photo/1?s=20", loc), "https://x.com/aranita/status/18");
  assert.equal(x.enlaceX("https://twitter.com/a_b/status/123", loc), "https://x.com/a_b/status/123");
  assert.equal(x.enlaceX("/i/web/status/99", loc), "https://x.com/i/status/99");
  assert.equal(x.enlaceX("/aranita", loc), null);
  assert.equal(x.enlaceX("https://example.com/a/status/1", loc), null);
});

test("el tuit de una foto es el de su enlace; el de un vídeo, el de la hora", () => {
  const { doc, loc } = pagina();
  assert.equal(x.tuitX(doc.querySelector(".foto"), loc), "https://x.com/aranita/status/1800000000000000001");
  assert.equal(x.tuitX(doc.querySelector(".video"), loc), "https://x.com/aranita/status/1800000000000000001");
});

test("fuera de un tuit, la página si es la de uno (el visor de fotos)", () => {
  const { doc, loc } = pagina("https://x.com/aranita/status/555/photo/2");
  assert.equal(x.tuitX(doc.querySelector(".suelta"), loc), "https://x.com/aranita/status/555");
  assert.equal(x.tuitX(pagina().doc.querySelector(".suelta"), pagina().loc), null);
});

test("la foto a su tamaño original", () => {
  assert.equal(x.fotoOriginalX("https://pbs.twimg.com/media/GaBcDeF?format=jpg&name=small"),
               "https://pbs.twimg.com/media/GaBcDeF?format=jpg&name=orig");
  assert.equal(x.fotoOriginalX("https://pbs.twimg.com/media/GaBcDeF.png:large"),
               "https://pbs.twimg.com/media/GaBcDeF?format=png&name=orig");
  assert.equal(x.fotoOriginalX("https://pbs.twimg.com/media/FeWr?format=webp&name=small"),
               "https://pbs.twimg.com/media/FeWr?format=jpg&name=orig");
  assert.equal(x.fotoOriginalX("https://pbs.twimg.com/media/Cita.jpg"),
               "https://pbs.twimg.com/media/Cita?format=jpg&name=orig");
  // Los avatares y lo que no es de X se quedan como están.
  assert.equal(x.fotoOriginalX("https://pbs.twimg.com/profile_images/1/a_normal.jpg"),
               "https://pbs.twimg.com/profile_images/1/a_normal.jpg");
  assert.equal(x.fotoOriginalX("https://example.com/a.jpg?name=small"), "https://example.com/a.jpg?name=small");
});

test("del vídeo, el mp4 más grande con su tamaño de verdad, y los demás de repuesto", () => {
  const v = x.mejorVideoX(variantes(ID));
  assert.match(v.url, /1280x720/);
  assert.deepEqual([v.ancho, v.alto], [1280, 720]);
  assert.equal(v.alternativas.length, 1);
  assert.ok(!v.alternativas.some((u) => /m3u8/.test(u)));
  assert.equal(x.mejorVideoX([]), null);
  assert.equal(x.mejorVideoX(variantes(ID).slice(0, 1)), null);
});

test("las versiones del vídeo salen de los datos del reproductor", () => {
  const { doc } = pagina();
  const video = doc.querySelector(".video");
  const media = { duration_millis: 1, variants: variantes(ID) };
  media.yo = media;
  video.parentElement.__reactProps$abc = { children: [null, { props: { media, el: video } }] };
  assert.deepEqual(enPagina(doc, video, ID).map((v) => v.bitrate), [0, 256000, 2176000]);
  assert.equal(enPagina(doc, video, "").length, 3);
});

test("no se elige un vídeo ajeno: ni otro id, ni con dudas, ni fuera del tuit", () => {
  const { doc } = pagina();
  const video = doc.querySelector(".video");
  const caja = video.parentElement;
  caja.__reactProps$abc = { a: { variants: variantes("1") }, b: { variants: variantes("2") } };
  assert.deepEqual(enPagina(doc, video, ID), []);
  assert.deepEqual(enPagina(doc, video, ""), []);
  assert.match(enPagina(doc, video, "2")[0].url, /\/2\//);
  delete caja.__reactProps$abc;
  doc.querySelector("main").__reactProps$abc = { a: { variants: variantes(ID) } };
  assert.deepEqual(enPagina(doc, video, ID), []);
  // Una dirección que no es de los vídeos de X no vale.
  caja.__reactProps$abc = { variants: [{ url: `https://example.com/${ID}/a.mp4`, content_type: "video/mp4" }] };
  assert.deepEqual(enPagina(doc, video, ID), []);
});

test("el nombre: autor y texto, sin los enlaces t.co", () => {
  assert.equal(x.nombreX({ text: "Absolutely heartbreaking footage https://t.co/xyz" }, "https://x.com/MesoMax919/status/1"), "@MesoMax919 · Absolutely heartbreaking footage");
  assert.equal(x.nombreX({ text: "" }, "https://x.com/aranita/status/18"), "@aranita · x 18");
  assert.equal(x.nombreX({}, "https://x.com/i/status/18"), "x 18");
  const { doc } = pagina();
  assert.equal(x.textoEnPagina(doc.querySelector(".foto")).trim(), "Bocetos de hoy https://t.co/AbC123");
});
