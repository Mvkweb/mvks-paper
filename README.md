# Mvk's Paper

Your [Arctic](https://github.com/Dither-shell/Arctic-shell) desktop widgets, drawn in pencil.

![The widgets on a grey desktop](assets/cover.webp)

Clock, date, calendar, weather, globe, music cover, lyrics, CPU, GPU, RAM, drives, battery, notes and tasks. Every size and layout of each.

- **Sheet**: solid paper, tracing paper or glass.
- **Numbers** on the clock: quarters, hours or ticks.
- **Words**: lyrics written on the page, or standing up from it in 3D. Turn on "Transparent lyrics" to lose the sheet and keep only the words.
- The globe turns when you push it, and shows where it is night. Its Clear layout stands on a foot.
- Music covers are redrawn as pencil sketches.

And the top bar: two strips of torn paper with the clock on a slip between them. Point at the clock and a page slides down with your music, weather, calendar and system on it. If you use the sidebar, that is paper too, with your apps in grey until you point at them.

The control panel (Super+C) slides out as a torn page, with a paper slip for every tile, sliders you fill with pencil, and your inbox.

The dock is a torn strip along the bottom, its apps in grey until you point at them. The launcher (Super) comes up from behind it as a page: apps, calculator, clipboard, emoji and wallpapers. Window previews and the music player are loose sheets.

It goes well with light mode: Settings → Appearance → Mode → Light.

## Use it

1. Settings → Plugins → Mvk's Paper → Install. It needs an Arctic with plugin API 1.2.
2. Right-click the desktop → Enter Canvas, pick a widget, and choose **Paper** under its style. "Use on every widget" does the rest.

3. For the bar: Settings → Notch → Style → **Paper**.

Turn the plugin off or remove it and every widget is back to its normal look, the bar to Drift, with its text, size and place kept.

## What it costs

A drawing is made once and stays still until its data changes, so an idle desktop repaints nothing. The code is loaded only while a widget wears the look.

The lyrics widget uses Arctic's own lookup: it asks lrclib.net for the words, by title and artist, while a lyrics widget is on your desktop. Nothing else goes online.

## Change it

```bash
arctic plugins dev .                          # run this folder
arctic plugins reload mvkweb.mvks-paper       # after an edit
```

`faces/` has one file per widget, `parts/Pencil.js` the strokes, `shaders/` the album sketch and the draw-in. After editing a `.frag`, rebuild its `.qsb` with the command at the top of the file. `tools/grain.py` makes `assets/grain.png`, `tools/icons.py` the bar's icons.

Arctic changed? [UPDATING.md](UPDATING.md) says how to find out what is new and draw it.

## Licence

MIT. The handwriting is [Mansalva](https://github.com/carolinashort/mansalva) by Carolina Short, under the SIL Open Font License 1.1 (`assets/Mansalva-OFL.txt`). The map is [Natural Earth](https://www.naturalearthdata.com) 1:50m, public domain.
