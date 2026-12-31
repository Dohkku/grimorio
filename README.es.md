[English](README.md) · Español

<p align="center">
  <img src="app/icono/grimorio-256.png" width="128" alt="Grimorio">
</p>

<h1 align="center">Grimorio</h1>

<p align="center">
  Tu biblioteca visual, en tu disco.<br>
  Guarda, ordena y encuentra referencias: imágenes, vídeo, sonido, PDF y modelos 3D.<br>
  Libre, nativa, para Linux y Windows. Sin nube y sin un navegador dentro.
</p>

<p align="center">
  <a href="https://grimorio.frederickandrade.com">Web</a> ·
  <a href="https://grimorio.frederickandrade.com/manual/">Manual</a> ·
  <a href="https://github.com/Dohkku/grimorio/releases/latest">Descargar</a>
</p>

<p align="center">
  <a href="https://grimorio.frederickandrade.com/media/trailer/trailer-v12-sonido.mp4">
    <img src="docs/capturas/trailer.gif" width="760" alt="Fragmento del tráiler de Grimorio: las imágenes vuelan a la ventana y se ordenan solas">
  </a><br>
  <a href="https://grimorio.frederickandrade.com/media/trailer/trailer-v12-sonido.mp4">Ver el tráiler completo (55 s, con sonido)</a>
</p>

## Qué hace

- **Todo en un sitio.** Imágenes (también HEIC, AVIF, JPEG XL, SVG, PSD, AI,
  EPS, Krita, Sketch y RAW),
  vídeo que se reproduce al pasar el ratón, sonido con su onda y su espectro,
  PDF con visor, modelos 3D (STL, OBJ, PLY, glTF, 3MF, y `.blend`/`.fbx` con
  Blender instalado) y **páginas web enteras**, guardadas desde el navegador
  o pegando su dirección, para leerlas sin conexión aunque la web cambie o
  desaparezca.
- **Desde el navegador.** Una extensión para Brave, Chrome, Edge y Vivaldi:
  clic derecho en cualquier web → «Guardar en Grimorio», y en Instagram,
  TikTok, X, 4chan y Pinterest un botón que se lleva el original. Se instala
  desde Ajustes → navegador.
- **Ordenar sin esfuerzo.** Etiquetas con grupos y colores, estrellas, notas,
  carpetas anidadas con color y **carpetas dinámicas** que se rellenan solas
  con un filtro.
- **Encontrar al instante.** Un buscador que entiende `#etiqueta`,
  `estrellas:>=4`, `tipo:vídeo`, fechas y colores, deja fuera con un menos
  (`#comida -#picante`) y sugiere mientras escribes. O monta el filtro con clics,
  con grupos de «y» y de «o» unos dentro de otros. Responde en milisegundos con cien mil elementos.
- **Mirar de verdad.** Visor con zoom hasta el píxel y cuentagotas, onda de
  los sonidos, páginas de los PDF y modelos 3D con ejes como en Blender.
- **Con el teclado.** Estrellas con los números, `Ctrl+K` para etiquetar,
  `F` para archivar, `F2` para renombrar (también en lote, con patrón), `Ctrl+Z` para deshacer
  cualquier cosa.
- **Una referencia siempre a la vista.** `Ctrl+T` deja una imagen, un vídeo, un
  PDF o un modelo 3D flotando en una ventana pequeña por encima de las demás,
  para dibujar o modelar al lado.
- **Lienzos.** Coloca imágenes y vídeos de tu biblioteca en una mesa sin bordes,
  con notas. Se ordena con una tecla y flota encima de otras ventanas. Un lienzo apunta a tus elementos sin copiarlos y vive en la biblioteca
  como un archivo más.
- **Complementos, solo los que quieras.** Encontrar las parecidas a una, buscar
  en museos, Wikimedia Commons, Poly Haven o Freesound y guardar con autor y
  licencia, quitar fondos, o que una IA elegida por ti proponga nombres,
  etiquetas e ideas. La IA está apagada hasta que pones una: Ollama en tu
  ordenador o tu propia clave de Claude.
- **¿Vienes de Eagle?** Trae tu biblioteca entera, con sus carpetas, etiquetas,
  estrellas y notas.
- **La misma imagen, en varios pesos.** Las versiones de una imagen se apilan
  y en la galería se ve una sola. Puedes crear versiones más ligeras y quitar
  el fondo, sin tocar el original.
- **Recortar al momento.** Un editor para vídeos y sonidos (E, o clic
  derecho): entrada, salida y listo. El tramo sale como versión en su pila
  sin recodificar, así que tarda lo mismo con un vídeo de una hora.
- **A tu manera.** En español o en inglés, tema noche o papel, tamaño de la interfaz, modo seguro que
  difumina lo marcado como +18, repetidos, carpetas del disco vinculadas,
  capturas de pantalla, pegar desde el portapapeles o una URL.

## Tus datos son tuyos

La biblioteca es una carpeta. Cada elemento tiene su original y un
`item.json` legible al lado:

```json
{
  "name": "estudio de iluminación nocturna",
  "tags": ["nocturno", "referencia"],
  "stars": 4,
  "note": "textura del reflejo en el asfalto",
  "folders": ["01JKF…"]
}
```

`index.sqlite` y las miniaturas son derivados: se pueden borrar y
`grim reindex` los rehace. La carpeta se sincroniza con Syncthing o Dropbox y
se copia como cualquier otra. El formato está especificado en
[docs/FORMATO.es.md](docs/FORMATO.es.md).

## Las cuatro decisiones

1. **Tus datos son tuyos y son legibles.** Un JSON por elemento; el índice se
   reconstruye.
2. **Nada de webview.** Ni Electron, ni Tauri, ni WebKitGTK. Qt 6 nativo.
3. **El núcleo no sabe qué es una ventana.** `grimorio-core` compila y se
   prueba sin escritorio; la interfaz y `grim` son clientes.
4. **El estilo es dato.** Ni un color ni una medida a mano en la interfaz:
   todo sale de un tema JSON que se recarga al guardarlo.

## Instalar

- **Windows:** el instalador `Grimorio-x.y.z-windows-x64-instalador.exe` o el `.zip` portable
  de la [última versión](https://github.com/Dohkku/grimorio/releases/latest).
- **Linux:** el `.tar.gz` de la misma página (usa el Qt 6 del sistema), o compilar (abajo).

Opcionales, para sacar más de cada archivo: `ffmpeg` (vídeo y sonido),
`pdftoppm` de Poppler (PDF), Blender (`.blend`, `.fbx`), ImageMagick (PSD,
AI, EPS). Sin ellos los archivos entran igual, con menos detalle.

## Compilar

Hace falta Rust estable, CMake y Qt 6.4 o más nuevo (Quick, Qml, Multimedia,
OpenGL, Network; DBus en Linux).

```sh
cargo build --release                         # núcleo y `grim`
cmake -S app -B app/build -DCMAKE_BUILD_TYPE=Release
cmake --build app/build -j
./app/build/grimorio ~/Referencias.grimorio
```

En Ubuntu 24.04 los paquetes están listados en
[docs/DEPENDENCIAS.es.md](docs/DEPENDENCIAS.es.md); Windows, en
[docs/WINDOWS.es.md](docs/WINDOWS.es.md).

### Desde la terminal

```sh
export GRIMORIO_LIB=~/Referencias.grimorio
grim init $GRIMORIO_LIB
grim import ~/Descargas/imagenes --tag inspiración
grim search "#cartel estrellas:>=4 orientacion:vertical"
grim stats
grim eagle ~/Mia.library            # traer una biblioteca de Eagle
```

### Con un asistente (MCP)

`grim mcp` abre la biblioteca a Claude, Codex o cualquier cliente MCP: puede
buscar, ver imágenes, etiquetar, poner estrellas, escribir notas y ordenar en
carpetas. No puede borrar nada, y lo marcado como +18 queda fuera salvo que se
añada `--con-adultos`. Con Grimorio abierto los cambios se ven al momento y
Ctrl+Z los deshace. Las imágenes que mira el asistente van a su proveedor.

```sh
claude mcp add grimorio -- grim -L ~/Referencias.grimorio mcp
```

## Probar y medir

```sh
cargo test --release                          # núcleo, CLI y puente
(cd app/build && ctest)                       # interfaz: lint, malla, arrastre
grim synth /tmp/cien-mil.grimorio --items 100000
grim -L /tmp/cien-mil.grimorio bench query    # presupuesto: p95 < 30 ms
```

Y pruebas de usuario de verdad: la app manejada con ratón y teclado simulados
en una pantalla virtual, comprobando en disco cada gesto
([herramientas/recorrido](herramientas/recorrido/recorrido.py)).

## Documentación

- [NOVEDADES.md](NOVEDADES.md): qué trae cada versión (en inglés: [CHANGELOG.md](CHANGELOG.md))
- [docs/PLAN.es.md](docs/PLAN.es.md): alcance, arquitectura e hitos
- [docs/FORMATO.es.md](docs/FORMATO.es.md): el formato de biblioteca
- [docs/DEPENDENCIAS.es.md](docs/DEPENDENCIAS.es.md): qué entra y con qué licencia
- [app/README.es.md](app/README.es.md): la aplicación y todos sus atajos
- [CONTRIBUTING.es.md](CONTRIBUTING.es.md): cómo contribuir

## Licencia

Copyright © 2026 Frederick Andrade Pérez.

Grimorio es software libre: puedes redistribuirlo y modificarlo bajo los
términos de la [GNU Affero General Public License, versión 3](LICENSE.md). Se
distribuye SIN NINGUNA GARANTÍA. Los componentes de terceros (Qt, SQLite y las
bibliotecas de Rust) conservan sus licencias, que están en
[installer/AVISOS-TERCEROS.txt](installer/AVISOS-TERCEROS.txt) y
[docs/DEPENDENCIAS.es.md](docs/DEPENDENCIAS.es.md).

Hecho por [Frederick Andrade](https://frederickandrade.com).
