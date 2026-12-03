// La ventanita del botón de la extensión: qué hacer con esta pestaña, dónde
// guardar y lo último guardado. Sin conexión, los pasos para conectar.
"use strict";

/// Un texto en el idioma del navegador (_locales/).
const t = (clave, ...huecos) => chrome.i18n.getMessage(clave, huecos.map(String)) || clave;

// Los textos fijos de ventana.html, que en una página de la extensión no se
// pueden poner con __MSG_…__.
document.documentElement.lang = t("idioma");
for (const el of document.querySelectorAll("[data-texto]")) el.textContent = t(el.dataset.texto);

/// Hace cuánto, en corto: «ahora», «5 min», «2 h», «3 d».
function haceCuanto(ms) {
  const s = Math.max(0, (Date.now() - ms) / 1000);
  if (s < 60) return t("haceAhora");
  if (s < 3600) return t("haceMinutos", Math.floor(s / 60));
  if (s < 86400) return t("haceHoras", Math.floor(s / 3600));
  return t("haceDias", Math.floor(s / 86400));
}

/// Lo último guardado: qué pasó con cada cosa, y pulsar lleva a Grimorio.
async function pintarUltimas() {
  const { ultimas = [] } = await chrome.storage.local.get("ultimas");
  if (ultimas.length === 0) return;
  document.getElementById("ultimas").hidden = false;
  const lista = document.getElementById("lista");
  const MARCA = { guardada: "✓", repetida: "●", error: "✕", "en camino": "◌" };
  const TEXTO = { guardada: t("ultimaGuardada"), repetida: t("ultimaRepetida"), error: t("ultimaError"),
                  "en camino": t("ultimaEnCamino") };
  for (const u of ultimas) {
    const fila = document.createElement("button");
    fila.disabled = !u.id;
    fila.className = "ultima " + (u.estado === "en camino" ? "camino" : u.estado);
    fila.title = u.estado === "error" ? u.error : TEXTO[u.estado] || "";
    const marca = document.createElement("span");
    marca.className = "marca";
    marca.textContent = MARCA[u.estado] || "·";
    const nombre = document.createElement("span");
    nombre.className = "nombre";
    nombre.textContent = u.nombre || TEXTO[u.estado] || "";
    const cuando = document.createElement("span");
    cuando.className = "cuando";
    cuando.textContent = haceCuanto(u.cuando);
    fila.append(marca, nombre, cuando);
    if (u.id) {
      fila.dataset.id = u.id;
      fila.addEventListener("click", () => {
        chrome.runtime.sendMessage({ tipo: "mostrar", id: u.id });
        window.close();
      });
    }
    lista.append(fila);
  }
}

/// Las acciones sobre la pestaña, cada una con su atajo si lo tiene (se
/// cambian en chrome://extensions/shortcuts).
async function prepararAcciones() {
  const [tab] = await chrome.tabs.query({ active: true, currentWindow: true });
  // Las páginas del propio navegador no dejan entrar a ninguna extensión.
  const sePuede = Boolean(tab && /^https?:/.test(tab.url || ""));
  const atajos = await chrome.commands.getAll();
  for (const b of document.querySelectorAll("[data-que]")) {
    const atajo = atajos.find((a) => a.name === b.dataset.que);
    b.querySelector("kbd").textContent = (atajo && atajo.shortcut) || "";
    b.disabled = !sePuede;
    b.addEventListener("click", () => {
      chrome.runtime.sendMessage({ tipo: "pestana", que: b.dataset.que });
      window.close();
    });
  }
}

async function prepararBoton() {
  const casilla = document.getElementById("boton");
  const { sinBoton } = await chrome.storage.local.get("sinBoton");
  casilla.checked = !sinBoton;
  casilla.addEventListener("change", () => chrome.storage.local.set({ sinBoton: !casilla.checked }));
}

/// Pregunta a Grimorio si está y enseña lo que toque.
async function mirar() {
  const estado = document.getElementById("estado");
  estado.textContent = t("ventanaMirando");
  const r = await chrome.runtime.sendMessage({ tipo: "estado" });
  const hola = (r && r.hola) || { ok: false };
  const listo = hola.ok || Boolean(hola.cerrada);
  document.getElementById("conectar").hidden = listo;
  document.getElementById("listo").hidden = !listo;

  if (!listo) {
    estado.textContent = hola.sinConectar ? t("ventanaSinConectar") : hola.error || t("ventanaSinRespuesta");
    return;
  }
  // Cerrada también vale: guardar algo la abre.
  if (!hola.ok) {
    estado.textContent = t("ventanaCerrada");
    return;
  }
  estado.textContent = t("ventanaConectado", hola.biblioteca);
  const select = document.getElementById("carpeta");
  document.getElementById("destino").hidden = false;
  select.replaceChildren(new Option(t("ventanaSinCarpeta"), ""));
  for (const c of r.carpetas) {
    select.add(new Option("\u00a0\u00a0".repeat(c.nivel || 0) + c.nombre, c.id));
  }
  select.value = r.carpetas.some((c) => c.id === r.carpeta) ? r.carpeta : "";
  select.onchange = () => chrome.storage.local.set({ carpeta: select.value });
}

document.getElementById("reintentar").addEventListener("click", mirar);
pintarUltimas();
prepararAcciones();
prepararBoton();
mirar();
