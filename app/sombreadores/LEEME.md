English · [Español](LEEME.es.md)

# Shaders

They are shipped compiled (`.qsb`) next to their source, because the Qt 6.4
in Ubuntu comes without `qsb` or QtShaderTools and the rest of the app does
not need them. A `.qsb` built with the 6.4 `qsb` can also be read by newer Qt
versions, such as the 6.8 used on Windows.

To rebuild one after changing its source, use the 6.4 `qsb` (Ubuntu package
`qt6-shader-baker`; without installing it: `apt-get download` that package and
`libqt6shadertools6`, `dpkg-deb -x`, and point `LD_LIBRARY_PATH` at its `lib`):

```sh
qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o color.frag.qsb color.frag
```

- `color.frag`: corrects video colors on Qt 6.4. The reason is explained in
  `Reproductor.qml`, next to `verdeCambiado`.
- `vidrio.frag`: the liquid glass of themes with `"liquido": true`. It bends
  what is behind at the rim, frosts it in the middle and adds the light edge;
  it takes a second shape melted into the first for droplets. Used by
  `Vidrio.qml`. Our own take on the liquid-glass idea (MIT,
  bilalgursen/liquid-glass). On a system without Qt 6.4 at hand, Ubuntu
  24.04's `qsb` comes from `qt6-shader-baker` and `libqt6shadertools6`, with
  `libqt6core6t64`, `libqt6gui6t64`, `libqt6dbus6t64` and `libicu74` of the
  same release next to it.
- `liquido.frag`: the body of a menu. It flows out of its button, fills its
  place and stays in one piece with the button. Used by `Liquido.qml`. A newer
  `qsb` also works if told to write the 6.4 format: `qsb --qsbversion 64 …`.
- `escaner.frag`: the light that goes over an image while the program looks at
  it. Used by `Escaner.qml`.
- `gris.frag`: an image in grayscale, by its luminance. Used by
  `PiezaLienzo.qml`.
- `deshacer.frag`: an image's background falling apart. Used by the viewer.
- `desvanecer.frag`: fades a scrolling sheet at the top and bottom where there
  is more, instead of cutting it at the edge. Used by the settings.
