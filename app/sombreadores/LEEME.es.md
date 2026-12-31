[English](LEEME.md) · Español

# Sombreadores

Van compilados (`.qsb`) junto a su fuente, porque el Qt 6.4 de Ubuntu viene sin
`qsb` ni QtShaderTools y el resto de la app no los necesita. Un `.qsb` hecho
con el `qsb` de 6.4 lo leen también los Qt más nuevos, como el 6.8 de Windows.

Para rehacer uno después de tocar su fuente, con el `qsb` de 6.4 (paquete
`qt6-shader-baker` de Ubuntu; sin instalarlo, `apt-get download` de ese y de
`libqt6shadertools6`, `dpkg-deb -x` y `LD_LIBRARY_PATH` a su `lib`):

```sh
qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o color.frag.qsb color.frag
```

- `color.frag`: corrige los colores del vídeo en Qt 6.4. El porqué, en
  `Reproductor.qml`, junto a `verdeCambiado`.
- `vidrio.frag`: el vidrio líquido de los temas con `"liquido": true`. Dobla
  en el canto lo que hay detrás, lo esmerila en el centro y le pone el filo
  de luz; admite una segunda forma fundida para las gotas. Lo usa `Vidrio.qml`.
  Versión propia de la idea de liquid-glass (MIT, bilalgursen/liquid-glass).
  En un sistema sin Qt 6.4 a mano, `qsb` de Ubuntu 24.04 se saca de
  `qt6-shader-baker` y `libqt6shadertools6`, con `libqt6core6t64`,
  `libqt6gui6t64`, `libqt6dbus6t64` y `libicu74` de la misma versión al lado.
- `liquido.frag`: el cuerpo de un menú. Sale de su botón, llena su sitio y se
  queda en una pieza con él. Lo usa `Liquido.qml`. Un `qsb` más nuevo también
  vale si se le pide el formato de 6.4: `qsb --qsbversion 64 …`.
- `escaner.frag`: la luz que recorre una imagen mientras el programa la mira.
  Lo usa `Escaner.qml`.
- `gris.frag`: una imagen en gris, por su luz. Lo usa `PiezaLienzo.qml`.
- `deshacer.frag`: el fondo de una imagen yéndose a motas. Lo usa el visor.
- `desvanecer.frag`: apaga una hoja que se desplaza por arriba y por abajo,
  donde hay más, en vez de cortarla en el borde. Lo usan los ajustes.
