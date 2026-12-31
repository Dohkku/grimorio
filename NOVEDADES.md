# Novedades de Grimorio

Lo que cambia en cada versión, de la más nueva a la más vieja.

Este archivo es la única fuente: Grimorio lo lleva dentro y lo enseña al abrir
una versión nueva después de actualizar (y en Ajustes → acerca de →
«novedades»); la publicación copia el apartado de cada versión en su release de
GitHub, y la web lo enseña en su página de novedades. Cada versión es un
apartado `## X.Y.Z`; lo que va debajo, en Markdown sencillo.

## 1.0.4

- **Los lienzos se ordenan solos.** «Ordenar» (o la O) coloca las piezas en un mosaico
  sin huecos. Mayús+O las junta sin cambiarles el tamaño. Doble clic en una para verla
  de cerca.
- **Los vídeos y los GIF se mueven dentro del lienzo**, sin sonido y en bucle. La P los
  para. Se mueven hasta cuatro vídeos a la vez; pincha otro para darle el turno.
- **Un lienzo entero flotando.** Se queda encima de tus otras ventanas mientras trabajas
  y sigue los cambios que hagas en Grimorio.
- **En gris y en espejo en el lienzo,** con G y H. El original no cambia.
- **Voltear imágenes y vídeos en horizontal** con Mayús+H o desde el menú. Como al
  girar, Grimorio lo recuerda, se deshace y el archivo no se toca.
- **El editor gira y voltea vídeos.** Lo que ves es lo que sale: recórtalo, gíralo, y el
  archivo nuevo sale así para cualquier otro programa.
- **Las flechas siguen al vídeo de al lado.** ← y → se mueven por el vídeo como antes, y
  en cada extremo otra pulsación pasa al anterior o al siguiente. RePág y AvPág pasan
  siempre.
- **Arreglos.** La pieza elegida de un lienzo ya no se ve negra al acercarse mucho.
- Si usas la misma biblioteca en varios ordenadores, actualízalos todos: las versiones
  anteriores enseñan sin voltear lo volteado, y al guardar pierden el volteo, el gris y
  el espejo.

## 1.0.3

- **Dos etiquetas enseñan lo que lleve cualquiera de las dos.** Antes solo salía lo que
  llevaba ambas, y nada lo decía. El menú de etiquetas enseña ahora «o» e «y» entre
  ellas: un clic cambia una por otra. Pinchar etiquetas en el panel de detalle funciona
  igual.
- **Filtros avanzados.** El botón nuevo «avanzado» junta condiciones de etiqueta, tipo,
  texto, estrellas, fecha, medidas y más, en grupos de «y» y de «o», unos dentro de
  otros. La biblioteca cambia mientras editas, y se guarda como carpeta dinámica.
- **Varios tipos a la vez.** Elige imágenes y vídeos sin que el menú se cierre, o deja
  un tipo fuera. El clic derecho en un tipo o una etiqueta de su menú la deja fuera.
- **Paréntesis en el buscador**, para lo mismo a mano:
  `(#comida tipo:vídeo | estrellas:5)`.
- **Etiquetar a muchos se ve.** Con muchos elegidos, la etiqueta gira mientras se pone y
  luego dice cuántos la llevan. Las sugerencias también llegan antes, y desaparecen las
  que ya llevan todos.
- Si usas la misma biblioteca en varios ordenadores, actualízalos todos antes de guardar
  carpetas dinámicas con grupos: las versiones anteriores no los entienden.

## 1.0.2

- **Vuelven a guardarse los vídeos de X.** X cambió su web: el botón «a Grimorio»
  desaparecía y los vídeos fallaban con «X contestó 403». Ahora la extensión
  encuentra el vídeo en la misma página que estás viendo.
- Después de actualizar, recarga la extensión en la página de extensiones del
  navegador (↻) y luego las pestañas de X que tengas abiertas.

## 1.0.1

- **Marcas en los vídeos.** Pulsa K y queda una marca en la barra con su nombre
  puesto: Intro lo acepta, o escribe otro. Mayús+← y Mayús+→ van de una a otra. Se
  guardan con el vídeo y el buscador encuentra sus nombres. En los sonidos, igual.
- **Ajustar el recorte.** En una imagen sin fondo cambias cuánto se queda, el
  borde, el margen y el halo, y lo ves al momento. Pinta lo que falte o sobre: el
  pincel sigue los contornos y se para en los bordes.
- **Quitar el fondo se ve.** Una luz recorre la imagen mientras trabaja, y pulsarlo
  dos veces ya no saca dos copias.
- **Lo transparente se nota**, con un tablero detrás en el visor y en la galería.
  La T lo cambia por blanco, negro, un color que contraste o nada.
- **Aceptas solo lo que quieras de la IA.** Cada nombre, nota y etiqueta se pone o
  se quita por separado, y lo corriges ahí mismo. También puede mirar otra vez una
  imagen.
- **«Parecidas» ya no recorre la biblioteca entera.** Mira primero las más cercanas
  y las enseña según las encuentra. «Mirar más» sigue buscando.
- **Los lienzos son un complemento.** Si ya usabas Grimorio siguen encendidos.
- **Mandos de vidrio en el vídeo**, con el tema cristal: flotan sobre la imagen y la
  dejan ver a través.
- **Al saltar en un vídeo, la barra dice cuánto**, y va sumando si pulsas varias
  veces.
- **El tramo que se repite se quita como se pone:** otra vez I u O, o clic derecho
  en la letra.
- **Ollama contesta.** Algunos modelos, como `qwen3-vl:8b`, piensan hasta quedarse
  sin sitio. Ahora Grimorio lo dice y propone `qwen3-vl:8b-instruct`, que sí
  funciona.
- **Arreglos.** El editor suena al volumen que tienes puesto, y se cambia ahí mismo. La F vuelve a ser pantalla completa en el visor. Hacer principal una
  versión ya no deja el visor en blanco. Las fotos del móvil no se tumban al
  quitarles el fondo. La raya del espacio usado no se sale del panel.

## 1.0.0

Grimorio llega a la 1.0. Tu biblioteca se abre como siempre, sin convertir nada.

- **Lienzos.** Una mesa sin bordes para colocar tus imágenes y escribir notas al
  lado. Elige varias, clic derecho → «llevar a un lienzo…». Un lienzo apunta a
  tus elementos sin copiarlos y sale en la galería como un archivo más; doble
  clic para abrirlo. Con «añadir» buscas en tu biblioteca y arrastras a la mesa
  sin salir.
- **Complementos.** En Ajustes → complementos enciendes solo lo que uses, y lo
  apagado no sale en ningún menú:
  - **Parecidas**: eliges una imagen y salen las tuyas que se le parecen.
    Trabaja en tu ordenador.
  - **Buscar fuera**: museos, Wikimedia Commons, Poly Haven, Openverse y
    Freesound. Lo que guardes entra con su autor, su licencia y su página.
  - **Nombrar y etiquetar**: una receta dice qué mirar y qué rellenar. Pruébala
    con tres, repasa lo que propone, quita lo que no te guste y aplica.
    Ctrl+Z lo deshace entero.
  - **Inspirarme**: propone tres direcciones para tus referencias, con su
    paleta. Lo que encuentra se posa en el lienzo hasta que decides.
  - **Cómo se generó**: saca el prompt de las imágenes hechas con ComfyUI,
    Stable Diffusion, InvokeAI o NovelAI y lo deja en la nota.
- **La IA viene apagada.** La enciendes tú y eliges: Ollama, en tu ordenador, o
  Claude con tu clave. Con Claude, las imágenes que elijas se mandan a Anthropic
  y las pagas en tu cuenta.
- **Archivar con el teclado.** Con algo elegido, pulsa F, escribe unas letras de
  la carpeta e Intro. Mayús+D repite la última carpeta.
- **Carpetas con más vida.** Ponles un emoji, un dibujo o una
  imagen tuya de icono, búscalas y fíltralas
  desde la barra lateral, y dales etiquetas que se ponen solas a lo que entre.
- **Varias referencias flotando.** Elige varias y Ctrl+T las deja todas encima,
  repartidas por la pantalla. Esc cierra una y Mayús+Esc, todas.
- **Fotos del iPhone y más formatos.** HEIC, AVIF, JPEG XL y SVG se ven y se
  editan como las demás. Para HEIC, AVIF y JPEG XL hace falta ffmpeg.
- **Eagle, mejor.** La importación aguanta fichas raras sin dejarse nada fuera,
  te dice lo que no puede traer y conserva los iconos y las etiquetas de las
  carpetas.
- **Tamaño de las miniaturas con una barra**, al lado de las vistas.
- **Animaciones más rápidas**, y a tu ritmo. En Ajustes puedes hacerlas más
  lentas o quitarlas.
- **Al crear una biblioteca** te pregunta el nombre y dónde guardarla.
- El clic derecho ya no da tirones, los ajustes tienen aire a los lados y las
  vistas fijas de la barra lateral se quedan quietas.
- **Icono nuevo.** El libro de siempre, más sencillo y con una hoja dorada a
  medio pasar.
- **Cuéntanos.** En Ajustes → acerca de puedes mandar una idea o un fallo.

## 0.1.34

- **Las flechas mandan en el vídeo.** Con un vídeo o un sonido abierto en el
  visor, izquierda y derecha saltan 5 segundos atrás o adelante, y arriba y
  abajo cambian el volumen. Con Ctrl+izquierda y Ctrl+derecha pasas al anterior
  o al siguiente. En las fotos no cambia nada: las flechas siguen pasando de una
  a otra.

## 0.1.33

- **Trae tu biblioteca de Eagle.** En el menú de la biblioteca, «traer una
  biblioteca de Eagle…»: entran los archivos con sus carpetas, etiquetas,
  estrellas, notas, fechas y la web de la que vino cada cosa. La de Eagle no se
  toca, y si lo repites solo entra lo que falte.
- **Una referencia siempre a la vista.** «Dejar flotando encima» (Ctrl+T) abre
  lo elegido en una ventana pequeña que se queda por encima de las demás, para
  dibujar, animar o modelar al lado. Vale para imágenes, GIF, vídeo, sonido,
  PDF, modelos 3D y tipografías. La rueda cambia el tamaño y Ctrl+rueda, la
  transparencia; en los vídeos, Espacio para y «,» y «.» van fotograma a
  fotograma.
- **Conecta Claude, Codex u otro asistente.** Con `grim mcp` puede buscar en tu
  biblioteca, ver las imágenes, etiquetar y ordenar en carpetas. No puede borrar
  nada y lo marcado como +18 no lo ve. Cómo se pone, en el README.
- **La interfaz se aparta.** Las barras de arriba y de abajo se recogen solas y
  dejan la pantalla a tus imágenes; acerca el ratón y la de arriba vuelve. Las
  vistas fijas de la barra lateral son ahora una fila de iconos.
- **Cambia los atajos de teclado.** En Ajustes → atajos, pincha uno y pulsa la
  tecla nueva. F11 pone la ventana a pantalla completa.
- **Un visor más tranquilo.** Tiene un botón para salir, un clic suelto ya no
  pasa de foto, y las fotos y los vídeos cambian sin saltos ni huecos negros.
- **El vídeo de la galería arranca en silencio** cuando dejas el ratón encima.
  Si lo quieres con sonido, actívalo en Ajustes.
- **Menús y selectores de vidrio líquido.** Los menús salen de su botón como una
  gota y quedan unidos a él, y una lente se desliza hasta lo que eliges, también
  en el índice de Ajustes.
- **La lista, sin estorbos.** En ventanas estrechas quita columnas en vez de
  taparte los nombres, y los vídeos ya no se ponen en marcha en medio de la fila.

## 0.1.32

- **El tema cristal, de entrada.** Las instalaciones nuevas salen con él si el
  ordenador lo mueve bien: Grimorio lo mide la primera vez y, si va justo, pone
  una versión más ligera. Si ya usabas otro tema no cambia nada; te ofrece
  probarlo una vez y vuelves al tuyo con un clic. El efecto se apaga en
  Ajustes → general → «vidrio líquido».
- **Cambiar de colores cambia también la selección, los botones y los mandos de
  vídeo**, que antes seguían azules. Y la letra de las barras de vidrio se lee
  encima de cualquier foto.
- **Los puntos A y B se arrastran en la barra del vídeo.** El vídeo los sigue.
  Súbelos y suelta para quitarlos.
- **Mandos de vídeo más cuidados.** Un altavoz que enseña cuánto suena, un
  botón de reproducir que no cambia de tamaño y ningún icono en medio de la
  imagen al parar.
- **Un buscador más limpio.** Los filtros puestos con los botones ya no se
  escriben en la caja; el embudo de dentro los enseña cuando quieras. La
  papelera se abre siempre sin filtros.
- **Los paneles se pliegan antes** al estrecharlos, y mientras arrastras se ve
  cómo quedaría la galería.
- **Los menús y las ventanas se cierran con una transición**, como se abren.

## 0.1.31

- **La galería, sin separación.** Las celdas van pegadas y con esquinas
  rectas, como un mosaico: se ve más imagen y menos fondo. Si prefieres el
  aire de antes, en Ajustes → galería → «separación» eliges entre normal, fina
  y ninguna.

## 0.1.30

- **La barra de arriba cabe en ventanas estrechas.** El número de elementos y
  el buscador ya no se meten debajo del título. Cuando falta sitio, la barra
  recoge lo que sobra: el buscador se estrecha, las vistas pasan a Ctrl+L y,
  si hace falta, el buscador se queda en una lupa que se abre al pulsarla o
  con Ctrl+F.

## 0.1.29

- **Un tema nuevo, cristal.** Los paneles flotan como vidrio sobre una luz de
  colores: lo que tienen detrás se dobla en su canto y se esmerila en el
  centro. La galería pasa por debajo de la barra de arriba al desplazarte, el
  panel de detalle se tiñe del color de lo que eliges, y la luz de fondo se
  elige en Ajustes → general (violeta, océano, bosque, ámbar, rosa, grafito o
  ninguna). Lleva su propia letra, Inter.
- **Todo responde al tocarlo.** Celdas, botones y filas se hunden un poco al
  apretar y vuelven con un rebote; menús y ventanas entran creciendo. En el
  tema cristal, los menús de los filtros brotan de su botón y la marca de la
  vista se estira como una gota al cambiar.
- **Pasar a la lista ya no se atasca.** Cambiar a la vista en lista dejaba la
  ventana parada más de un segundo; ahora es al momento.
- **Una visita guiada.** La primera vez que abres Grimorio, unos pocos pasos
  te enseñan cada parte de la ventana. Se vuelve a ver cuando quieras desde
  Ajustes → general.
- **Elegir va más suelto.** Mayús+clic, Ctrl+clic y arrastrar ya no frenan la
  ventana en bibliotecas con muchos vídeos y sonidos.
- **La lista ordena de verdad.** Al pinchar una columna cambiaban el nombre y
  la miniatura, pero el tipo, las medidas, el peso y la fecha se quedaban los
  de antes. Ahora todas las columnas ordenan, y un segundo clic da la vuelta
  al orden.
- **La rueda acelera.** Si giras seguido en el mismo sentido, la galería va
  cada vez más deprisa, hasta ocho veces, y a la derecha ves por dónde vas.
  Una muesca suelta sigue moviendo poco, para afinar.
- **Paneles más cómodos.** Al arrastrar el borde de un panel ves dónde va a
  quedar y la galería se recoloca al soltar. Llévalo hasta el filo y el panel
  se pliega. La barra de la izquierda ahora también se pliega, con Ctrl+B.
- **Tú decides si el panel reproduce solo.** Un ajuste nuevo hace que el vídeo
  o el sonido que eliges espere a que le des al play. Y plegar el panel ya no
  reanuda lo que habías pausado.
- **Carpetas enlazadas con más vida.** Mientras se lee una carpeta grande, la
  barra de abajo se mueve, dice el porcentaje y lo que entra va apareciendo en
  la galería. Al desenlazarla, sus elementos van a la papelera y sus carpetas
  se quitan; tus archivos del disco no se tocan.
- **La papelera explica qué borra.** Antes de mandar algo a la papelera se
  cuenta qué pasa con tus archivos, con una casilla para no volver a verlo. Y
  los avisos de borrar para siempre dicen qué se pierde y qué no.
- **Los .blend de montaje se entienden.** Un proyecto del editor de vídeo de
  Blender dice que no tiene nada en 3D y ofrece abrirlo en Blender, en lugar
  de quedarse en «abriendo con Blender…».

## 0.1.28

- **Los modelos 3D se ven en Linux con NVIDIA.** En Wayland con una tarjeta
  NVIDIA, el visor 3D se quedaba vacío con cualquier modelo. Ya se ven y se
  pueden girar como en el resto de equipos.
- **Doble clic en una página web te lleva a la web.** Abre la página original
  en tu navegador. Si no se sabe de dónde vino, abre la copia guardada, que
  funciona sin conexión. Intro sigue abriendo el visor con la captura.
- **El origen se lee y se abre.** En el panel de detalle ves el sitio y la
  página de donde salió cada cosa («huggingface.co/…/modelo»), no solo el
  sitio. Un clic encima y se abre.

## 0.1.27

- **Pinterest en la extensión.** Al pasar el ratón por un pin sale «a
  Grimorio», y el clic derecho guarda lo mismo. De una foto se guarda la
  original que se subió, más grande que la que enseña Pinterest; de un vídeo,
  el mp4 entero.
- **Siempre sabes de dónde salió.** Lo guardado de Pinterest lleva como
  origen el enlace del pin, para poder citar la fuente si lo usas.
- Para tenerlo, pulsa ↻ en la tarjeta de Grimorio en las extensiones del
  navegador (Ajustes → navegador te lo recuerda).

## 0.1.26

- **Enlazar una carpeta sin copiarla.** En el menú de la biblioteca →
  «carpetas vinculadas», pulsa «enlazar una carpeta del disco…». Grimorio la
  lee donde está, con sus subcarpetas, y no ocupa espacio de más. La carpeta
  del disco no se toca nunca, ni al borrar en Grimorio.
- **Tus notas siguen al archivo.** Puedes poner notas, etiquetas y estrellas a
  lo enlazado como a cualquier otra cosa. Si mueves o renombras un archivo en
  el disco, conserva todo eso.
- **Al día con el disco.** Lo que añades aparece solo, lo que editas se
  actualiza y lo que borras pasa a la papelera de Grimorio. Si vuelve, sale
  de ella solo. Con un disco desconectado no se pierde nada.
- Vincular, como hasta ahora, sigue copiando dentro de la biblioteca lo nuevo
  que aparece en una carpeta.

## 0.1.25

- **La extensión del navegador, en Windows.** «conectar», en Ajustes →
  navegador, ya funciona en Windows con Chrome, Edge, Brave, Vivaldi y
  Chromium. Hasta ahora solo lo hacía en Linux. Si te da problemas, cuéntalo
  en GitHub.
- **Elegir imágenes de una página.** Pulsa el botón de la extensión → «Elegir
  imágenes» (`Alt+Mayús+I`) y salen todas las imágenes grandes de la página en
  una cuadrícula. Marca las que quieras, con Mayús para un tramo, y guárdalas
  de una vez.
- **Más cosas en el botón de la extensión.** Guarda la página entera
  (`Alt+Mayús+S`) o una captura de lo que ves, en claro u oscuro según tu
  navegador. Si Grimorio no está conectado, enseña los pasos.
- **El botón encima de las fotos, opcional.** Puedes apagar el que sale en
  Instagram, TikTok, X y 4chan. El clic derecho sigue funcionando.

Si ya usas la extensión, pulsa ↻ en su tarjeta de `chrome://extensions` para
que coja la versión nueva.

## 0.1.24

- **Clic derecho en las carpetas dinámicas.** Clic derecho en una carpeta
  dinámica de la barra lateral para renombrarla o borrarla, igual que con las
  carpetas. El doble clic en su nombre sigue renombrándola, y borrarla nunca
  toca lo que hay dentro.
- **Renombrar una carpeta desde su menú vuelve a funcionar.** Elegir
  «renombrar» tras el clic derecho en una carpeta sacaba la caja vacía y no
  guardaba el nombre nuevo. Ahora la caja sale con el nombre actual, lista
  para cambiarlo.
- **La lista de etiquetas se cierra al pinchar fuera.** Las sugerencias de
  debajo del buscador seguían abiertas hasta pulsar Esc. Ahora se cierran en
  cuanto pinchas en otro sitio, y ese clic hace lo que querías, como elegir
  un elemento. Pincha en el buscador para que vuelvan.

## 0.1.23

- **La extensión del navegador, a la vista.** Ajustes tiene una página nueva,
  «navegador», con los pasos para instalar la extensión, cada uno a un clic
  (conectar, copiar la dirección de extensiones, copiar la carpeta), y te
  dice si ya está conectada. Si se queda atrás después de actualizar
  Grimorio, te avisa de que la recargues.
- **Una pista en el momento justo.** La primera vez que pegas o sueltas algo
  de una web, Grimorio te cuenta que la extensión lo hace con un clic. Sale
  una vez; «no, gracias» y no vuelve.
- **Copiar dónde vive un archivo.** Clic derecho en cualquier cosa y «copiar
  la ruta» (Ctrl+Mayús+C) copia como texto dónde está en el disco, lista para
  pegarla en una terminal, en el «abrir» de otro programa o en un documento.
  Con varios elegidos, una ruta por línea. En Windows sale con sus barras
  (`C:\…`). Lo que vino de una web también ofrece «copiar la dirección web»,
  la página de donde vino.
- **Arreglado: etiquetas cambiadas buscando.** Con una búsqueda puesta,
  quitar o poner una etiqueta en el panel de detalle se guardaba, pero el
  panel seguía enseñando las de antes hasta volver a elegir el elemento.
  Ahora se ve al momento.

## 0.1.22

- **Guardar páginas web enteras para leerlas sin conexión.** Pega en
  Grimorio la dirección de una página (Ctrl+V) o suelta un enlace en la
  ventana, y se guarda la página entera en un solo `.html`, con sus estilos,
  imágenes y tipografías dentro, que se abre aunque no haya conexión o la web
  cambie. Antes solo se guardaba su imagen de portada. Las webs hechas
  enteras con JavaScript pueden salir incompletas así; para esas, clic
  derecho en la página del navegador y «Guardar en Grimorio»: la extensión
  guarda la página tal como se ve. Las páginas son un tipo nuevo, con su
  filtro «páginas web» (`tipo:web`) y su imagen de portada (o una captura,
  desde la extensión) como miniatura. Desde el visor, el clic derecho o el
  panel de detalle se puede «leer la copia guardada» en el navegador o «abrir
  la web original».
- **Guardar fotos y vídeos de X.** La extensión del navegador enseña ahora el
  botón «a Grimorio» también en X (Twitter), y el clic derecho guarda lo que
  hay bajo el ratón: las fotos a su tamaño original y los vídeos con la mayor
  calidad que da X. Hay que actualizar la extensión del navegador para tener
  las dos cosas.
- **Volumen en el panel de detalle.** Los vídeos del panel de la derecha
  tienen una barra de volumen junto al botón de silencio: se arrastra, se
  pulsa o se mueve con la rueda.
- **Un volumen que suena como se espera.** La barra sigue ahora cómo oye el
  oído: cada paso suena al mismo cambio, de fuerte a flojo. Antes casi toda la
  barra apenas cambiaba nada y todo el cambio estaba en el último cuarto.
- **El volumen se recuerda.** El que elijas es el mismo en el panel y en el
  visor, y sigue igual al cerrar Grimorio. Antes volvía al máximo cada vez.
- **Filtrar y dejar fuera etiquetas con clics.** La fila de filtros tiene un
  botón nuevo, «etiquetas»: busca una etiqueta y pulsa ✓ para ver solo lo que
  la lleva, o ⊘ para esconderlo. Se pueden combinar varias. Con clic derecho
  en una etiqueta del panel de detalle también se filtra o se deja fuera.
  Escribe `#etiqueta` y `-#etiqueta` en el buscador, así que se pueden seguir
  tecleando a mano.
- **Lo que no tiene miniatura enseña su propio nombre.** Después de importar
  algo nuevo, un archivo sin miniatura podía enseñar el nombre del que antes
  estaba en su sitio.

## 0.1.21

- **El sonido sale por donde lo tiene el sistema también con Qt 6.10.** En
  distribuciones con Qt 6.10 o más nuevo, los vídeos podían sonar por otra
  salida (por ejemplo, un altavoz Bluetooth) en vez de por los auriculares
  elegidos en el escritorio, y cambiar de salida no los movía. Ahora siguen
  a la salida del sistema como antes.

## 0.1.20

- **Grimorio ya no se congela si lo dejas abierto.** Cuando el sistema
  cambiaba de salida de sonido (por ejemplo, unos auriculares Bluetooth que
  se apagan solos al rato) con un vídeo abierto o en pausa, la ventana se
  quedaba congelada y había que cerrarla a la fuerza. Ya no pasa.
- **El vídeo que ya suena cambia de salida siempre.** Si unos auriculares se
  apagaban y volvían con un vídeo abierto, ese vídeo seguía sonando por ellos
  aunque eligieras el altavoz. Ahora pasa a la salida que elijas.

## 0.1.19

- **El sonido sigue a la salida del sistema.** Si cambias de altavoz a
  auriculares (o al revés) con Grimorio abierto, los vídeos suenan por la
  salida nueva, también los que abras después. Antes se quedaban en la que
  había al abrir Grimorio. Lo mismo al conectar o quitar unos auriculares
  Bluetooth.

## 0.1.18

- **Ajustes renovados.** El panel de ajustes (Ctrl+,) ya no es una sola
  lista larga: tiene cinco páginas (general, galería, pilas y editor,
  versiones y acerca de), cada una con su título y una línea que dice de
  qué va. Los ajustes van agrupados en cajas, los interruptores se pulsan
  en toda la fila y las opciones de elegir una (tema, idioma, pilas, imán)
  son un selector con una marca que se desliza a la elegida. En el tema
  papel ya no sale todo apretado.
- **La rueda dentro de los ajustes** ya no mueve la galería de detrás al
  llegar al final de una página.

## 0.1.17

- **Grimorio en inglés.** En Ajustes → apariencia → idioma eliges español,
  English o el del sistema (si tu sistema está en español, sigue en
  español). Se aplica al volver a abrir Grimorio. Va todo: menús, avisos,
  lo que se deshace con Ctrl+Z, las novedades y la extensión del navegador,
  que habla el idioma del navegador.
- **El buscador entiende los dos idiomas.** `tipo:vídeo` y `type:video`,
  `estrellas:>=4` y `stars:>=4`, `fecha:hoy` y `date:today`. Los botones de
  filtro escriben en el idioma de la interfaz, y una carpeta dinámica
  guardada en uno sigue funcionando en el otro. Al renombrar en lote valen
  también `{name}` y `{date}`.
- **Los colores de los vídeos, bien al reproducir.** En Linux, al dar al
  play algunos vídeos cambiaban de color: los rojos tiraban a naranja y la
  piel amarilleaba, aunque la miniatura se veía bien. Era un fallo del Qt
  que trae Ubuntu con los vídeos en HD (casi todos: OBS, YouTube, móviles).
  Ahora se ven con los mismos colores que la miniatura.
- **Botones del panel de detalle más cortos**, para que no se corten.

## 0.1.16

- **Más sitio para mirar.** En el visor, la foto o el vídeo ya no queda
  tapado por la barra de reproducción ni por las versiones de su pila. Y con
  H, o el botón del ojo, desaparece toda la interfaz y lo que miras ocupa la
  ventana entera sin pasar a pantalla completa. La interfaz vuelve al mover
  el ratón y se va sola al dejarlo quieto. H o Esc la devuelven.
- **Botones en el visor.** Arriba a la derecha tienes editar, quitar el fondo
  (en fotos), guardar fotograma (en vídeos), solo el elemento y pantalla
  completa.
- **Clic derecho en el visor.** Abre el menú de lo que estás viendo en vez de
  cerrar el visor. Para salir siguen Esc y el doble clic.
- **Supr borra la versión que ves.** Con una pila abierta en el visor, Supr
  manda a la papelera la versión que tienes en grande, no la pila entera.
  Ctrl+Z la devuelve.
- **Guardar un fotograma.** En un vídeo, «guardar fotograma» (o S) guarda lo
  que se ve como imagen en tu biblioteca, en las mismas carpetas y con las
  mismas etiquetas que el vídeo.
- **Un editor de vídeo más cómodo.** Se abre con el vídeo entero elegido.
  Las asas de los extremos son más grandes y enseñan su tiempo, y el tramo se
  arrastra entero sin cambiar lo que dura. El imán pega el inicio y el fin a
  tiempos redondos, cada medio segundo (se cambia en Ajustes, «editor»). El
  recorte se guarda como versión o como vídeo nuevo, y antes de guardar ves
  si será instantáneo o si hay que recodificar.
- **Arrastrar la barra de un vídeo** lo pausa mientras arrastras y lo vuelve
  a poner en marcha al soltar.
- **Arreglado:** al abrir el editor por segunda vez con el mismo vídeo, el
  tramo se quedaba en un solo fotograma, en bucle.

## 0.1.15

- **Arreglado:** al cambiar la salida de sonido del ordenador (de cascos a
  altavoces, por ejemplo) con Grimorio abierto, los vídeos y sonidos seguían
  sonando por la de antes. Ahora siguen a la que elijas.

## 0.1.14

- **Vídeos largos sin tirones.** Al abrir un vídeo largo, preparar la vista
  previa de la barra ocupaba el ordenador entero unos segundos (más cuanto
  más largo), justo mientras se pinchaba la barra. Ahora es unas treinta
  veces más ligero. Y pinchar o arrastrar la barra deprisa ya no amontona
  saltos.
- **Arreglado:** después de abrir algo con Intro y cerrarlo con Esc, las
  flechas dejaban de moverse por la galería.

## 0.1.13

- **Recortar vídeos y sonidos.** Con un vídeo o un sonido elegido, pulsa E (o
  clic derecho, «abrir en el editor»): marca la entrada y la salida sobre los
  fotogramas o la onda, con I y O, y guarda. El trozo sale como versión en su
  pila, sin tocar el original, y al momento: no se recodifica, así que tarda
  lo mismo con un vídeo de una hora. «Exacto» recodifica para cortar en el
  fotograma justo.
- **Dejar fuera en el buscador.** Un menos delante quita lo que diga:
  `#comida -#picante`, `-tipo:video`, `-borrador`. Y una barra vale cualquiera
  de las dos: `#comida|postre`.
- **Carpetas dinámicas que se editan.** El + crea la carpeta al momento,
  aunque esté vacía, y lo que filtres con ella abierta se queda como sus
  filtros. «Guardar como carpeta» le pone de nombre sus filtros («comida ·
  sin picante»); doble clic para cambiarlo.
- **Etiquetas sugeridas.** Debajo de las etiquetas de lo elegido salen
  propuestas: por su nombre, por las imágenes que se le parecen, por las que
  suelen ir con las que ya tiene y por su carpeta. También nuevas (en
  cursiva), sacadas del nombre del archivo o de la carpeta de la que vino. Un
  clic y se pone.
- **Modelos 3D con sus texturas.** GLB, glTF, .blend y .fbx se ven con sus
  colores y texturas en la galería y en el visor. Los que ya tenías se ponen
  al día con `grim miniaturas` (con Grimorio cerrado).
- **Retoques en el clic derecho.** Girar, crear versión, quitar el fondo y el
  editor, juntos.
- **Arreglado:** al elegir una etiqueta del buscador y pulsar la cruz, se
  quitaba el filtro pero el texto se quedaba escrito.

## 0.1.12

- **Las versiones de un vídeo, a la vista.** En el visor, con un vídeo que
  tiene versiones apiladas, la fila para elegir versión quedaba tapada por el
  propio vídeo. Ahora va siempre por encima, y las estrellas también a
  pantalla completa.

## 0.1.11

- **Dos bibliotecas a la vez.** En el menú de la biblioteca, cada una tiene un
  botón para abrirla en una ventana nueva (o Ctrl + clic), y hay «abrir otra en
  una ventana nueva…». La que tenías abierta se queda.
- **Copiar de una biblioteca a otra arrastrando.** Arrastra desde la galería de
  una ventana a la de otra biblioteca: se copia con su nombre, etiquetas,
  estrellas, nota, fuente y giro. La de origen no pierde nada.
- **Desplazarse con la rueda, sin resbalar.** Cada muesca baja lo mismo y la
  galería para donde tiene que parar; con el panel táctil sigue al dedo.
- **Vídeos repetidos en una pila.** En el visor se ven sus versiones también
  con vídeos, y se reproduce la que elijas. V pasa a la siguiente versión y
  Mayús + V a la anterior, también con fotos.
- **Ordenar por «antiguos»**, lo primero que entró arriba.
- **Arreglado:** en las carpetas vinculadas, lo que mandabas a la papelera
  podía volver a entrar solo. Y si una importación de una carpeta vinculada
  fallaba, esa carpeta dejaba de traer cosas hasta reiniciar.

## 0.1.10

- **Girar fotos y vídeos.** En el visor, R gira a la derecha y Mayús + R a la
  izquierda, o con sus botones. Se queda girado en la galería, el panel y el
  visor, y se deshace con Ctrl + Z. El archivo no se toca.
- **Vídeo a pantalla completa.** F, doble clic o su botón. Con el ratón quieto,
  los mandos se apartan y solo queda el vídeo.
- **Acercar un vídeo sin pararlo.** La rueda lo acerca hasta ver los píxeles,
  como en las fotos; Z lo devuelve. Los saltos con Mayús + flecha son ahora de
  10 segundos.
- **Tamaño de la interfaz con el teclado.** Ctrl + «+» y Ctrl + «−», como en
  un navegador; Ctrl + 0 la deja al 100 %. El tamaño de las miniaturas pasa a
  Ctrl + rueda.
- **El vídeo del panel de detalle, callado.** Tiene su botón de sonido y un
  ajuste para que suene siempre. Espacio lo para y lo sigue, y doble clic lo
  abre en grande.
- **Los botones dicen su atajo** al dejar el ratón encima.
- **Arrastrar una imagen a otra aplicación** funciona aunque Grimorio ocupe la
  pantalla entera.
- **Arreglado:** con el visor abierto, Supr dejaba el visor sin nada y las
  flechas volvían al principio. Ahora pasa a la siguiente.

## 0.1.9

- **Reordenar con Mayús.** Para cambiar de sitio una imagen en la biblioteca,
  arrástrala con Mayús apretada. Arrastrar sin más ya no mueve la galería, así
  que sacar una imagen a otra aplicación es más cómodo. Mayús + clic sigue
  eligiendo un tramo.

## 0.1.8

- **Arreglado:** un vídeo podía sonar dos veces a la vez. Pasaba al elegirlo
  y al abrirlo en grande con doble clic: seguía sonando también debajo.

## 0.1.7

- **Borrar para siempre.** En la papelera, Supr o el botón borran del disco
  lo que elijas, después de preguntar. Antes lo devolvían a la biblioteca.
- **Recuperar.** En la papelera, el botón de la ficha recupera la imagen.
- **Enter confirma** las preguntas, como «vaciar papelera».
- **Arreglado:** importar justo después de otra importación podía decir
  «otro proceso está escribiendo» sin que lo hubiera.

## 0.1.6

- **Versiones de una imagen.** La misma imagen en varios pesos se apila, y en
  la galería se ve una sola. Al abrirla eliges cuál ver.
- **Versiones más ligeras.** Clic derecho, «crear versión…». En JPEG, PNG o
  WebP, y ves cuánto pesará antes de crearla. El original no se toca.
- **Quitar el fondo.** Clic derecho, «quitar el fondo». Se hace en tu
  ordenador y queda como otra versión de la imagen.
- **Imágenes repetidas.** Si importas una que ya tenías en otro tamaño,
  Grimorio te ofrece apilarlas.
- **Actualizar en Linux trae todo.** Si vienes de la 0.1.5, Grimorio termina
  de instalarse solo la primera vez que lo abras.

## 0.1.5

- **Carpetas vinculadas, como nodos.** El menú de la biblioteca abre una vista
  nueva: tu biblioteca a la izquierda, con la carpeta del disco donde vive, y
  cada carpeta vinculada a la derecha, unidas por una línea por la que corre lo
  que entra. Cuando llega algo nuevo, su línea late. Desde ahí conectas una
  carpeta nueva (el nodo «+») o desconectas una (su ×); lo que ya entró se
  queda. Una carpeta que no está, como la de un disco sin conectar, se ve
  apagada y vuelve a funcionar sola cuando vuelve.
- **«Vincular» en lugar de «vigilar».** Es lo mismo de antes —lo que aparece
  en esa carpeta entra solo en la biblioteca— con un nombre que dice mejor lo
  que hace. En el árbol, la carpeta vinculada lleva un eslabón; pulsarlo abre
  la vista de nodos.
- **Renombrar la biblioteca.** «Renombrar esta biblioteca…» en el menú de su
  nombre. Cambia el nombre que ves, no la carpeta del disco, así que nada de lo
  que apunta a ella se rompe.
- **Novedades al actualizar.** Al abrir una versión nueva por primera vez,
  Grimorio enseña esto mismo. Para volver a verlo: Ajustes → acerca de →
  «novedades».
- **La versión portable de Windows, más clara.** Al abrir el zip solo se ven
  `Grimorio.exe`, un `LEEME.txt` y la carpeta `programa`, en lugar de
  doscientos archivos sueltos.

## 0.1.4

- **Actualizar desde dentro.** «Actualizar ahora» baja la versión nueva,
  comprueba que es exactamente la publicada y la instala; Grimorio se cierra y
  se vuelve a abrir solo, con tu biblioteca. En Windows con el instalador, y en
  Linux si la carpeta del programa es tuya; si no, abre la página de descargas.
- **Un aviso de versión nueva que se ve.** Una píldora de color en la barra de
  abajo, un punto en el engranaje y una tarjeta arriba del todo en Ajustes.
- **Los ajustes, arriba a la izquierda.** El engranaje está ahora junto al
  nombre de la biblioteca, y algo más grande.

## 0.1.3

- **Una biblioteca que no está ya no deja sin ventana.** Si la biblioteca que
  se abría no se encuentra (un disco sin montar, una carpeta movida), Grimorio
  abre la última que usaste, o crea una en Documentos, y te dice cuál no
  encontró. Antes se cerraba sin decir nada.

## 0.1.2

- Ajustes en el panel «acerca de».

## 0.1.1

- **Aviso de versión nueva.** Una vez al día Grimorio pregunta a su web cuál es
  la última versión, sin mandar nada tuyo, y te avisa si hay una nueva. Se
  apaga en Ajustes.

## 0.1.0

- La primera versión publicada: biblioteca visual para Linux y Windows con
  imágenes, vídeo, sonido, PDF y modelos 3D en una carpeta tuya; etiquetas,
  carpetas, carpetas dinámicas, búsqueda por texto, color y fecha, y un visor
  para cada cosa.
