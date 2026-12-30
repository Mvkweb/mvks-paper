# Mvk's Paper

A plugin for [Arctic](https://github.com/Dither-shell/Arctic-shell) that draws your desktop in pencil on paper, or in chalk on dark paper.

![Arctic's widgets drawn on paper](assets/cover.webp)

## What it changes

- 14 desktop widgets, including the clock, calendar, weather, music, lyrics, notes and system stats.
- The top bar, notch, sidebar, control panel, dock and launcher.

There are two styles, **Paper** and **Paper Dark**. You can use one for everything or mix them, for example a dark bar with light widgets. They don't follow Arctic's dark mode.

Arctic still runs everything. The plugin only changes how it looks.

## Install

You need a version of Arctic with plugin API 1.2.

1. Open Settings → Plugins and install Mvk's Paper.
2. Open its card. Click **Use on all** for the widgets and turn on **Top bar and panels**.

To change one widget only, right-click the desktop, choose Enter Canvas and pick the widget.

If you turn the plugin off, everything goes back to the normal look. Your layout and notes stay.

## Options

| Option | Choices |
| --- | --- |
| Colour (Paper) | White, cream, kraft, grey |
| Colour (Paper Dark) | Charcoal, OLED (real black), midnight, forest |
| Sheet | Solid, tracing paper, glass |
| Edges | Clean, uneven, framed |
| Numbers (clock) | Quarters, hours, ticks |
| Words (lyrics) | Written, 3D |

## Performance

It runs inside Arctic, not as a second process. Each drawing is painted once and repainted only when its data changes. Nothing loads until you use it.

The lyrics widget sends the song title and artist to lrclib.net to find the words. The plugin sends nothing else.

## Development

```bash
arctic plugins dev .
arctic plugins reload mvkweb.mvks-paper
```

`faces/` has one file per widget or panel. `parts/Pencil.js` draws the strokes and `parts/Tones.js` has the colours. `faces/dark/` holds Paper Dark: the same faces with `dark` set. After an Arctic update, follow [UPDATING.md](UPDATING.md).

## License

MIT. The font is [Mansalva](https://github.com/carolinashort/mansalva) by Carolina Short, under the SIL Open Font License 1.1. The map data is from [Natural Earth](https://www.naturalearthdata.com), public domain.
