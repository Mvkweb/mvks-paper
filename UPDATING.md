# Keeping up with Arctic

For whoever updates this plugin after Arctic changed, person or agent. Nothing here is urgent: a widget, bar part or icon without a paper drawing shows Arctic's own, so an update never breaks a desktop.

## What follows by itself

| Change in Arctic | What happens here |
| --- | --- |
| New or fixed data in a widget (weather, music, CPU, …) | Comes through `qs.plugin`, nothing to do |
| New button, fix or behaviour in the bar, notch, sidebar, dock, launcher or control panel | It is Arctic's own on our paper, nothing to do |
| New tile on the control panel | A plain slip with Arctic's words on it, ready to use. A drawing is optional |
| New setting that only the normal look uses | Hidden while paper is worn, nothing to do |
| New layout (variant) of a widget we draw | Our face gets it and draws its default, which may fit badly: **draw it** |
| New widget | Keeps its normal look until it has a face |
| New icon in the bar | Arctic's own icon, in our ink, until it is drawn |

## 1. See what is new

```bash
tools/upstream.py /path/to/Arctic-shell
```

It compares Arctic's source with `tools/upstream.json`, the state this plugin was last drawn against, and lists each difference. "Up to date" means stop here.

## 2. Work through the list

**`new variant 'x' to draw in faces/Y.qml`** Look up its size in `modules/background/Placement.js`, and what it shows in Arctic's own card (`WidgetFace.qml` says which file). Add a branch on `variant` in our face. Keep the same information, laid out for paper. To leave one to Arctic instead, list the ones we do draw under `variants` in `arctic-plugin.json`.

**`new setting 'x'`** If it makes sense on paper, read `settings.x` in the face and add it to `uses` in the manifest. If not, leave it out: the editor hides it.

**`new widget 'x'`** Copy the face closest to it (a reading: `faces/Meter.qml`; writing: `faces/Notes.qml`; a picture: `faces/Cover.qml`), add it to `faces` in the manifest. Its data must come from `qs.plugin`. If that has no source for it, stop and say what is missing.

**`new bar part 'x'`** Copy `faces/Sidebar.qml`, add it to `faces`. Only the surface is ours.

**`new tile 'x'`** Look at it first: the plain slip is often enough. If it has a big size and something to show, add a case to the `source` switch in `faces/Tile.qml` and a small file next to `parts/TileSketch.qml`. Keep the drawing in the lower right, clear of the words.

**`new icon 'x'`** Add a function to `tools/icons.py` (24 x 24, strokes about 1.9 wide), run it (it writes `icons/` and `icons-dark/`), look at it at 18 px.

**`API a -> b`** Read `docs/plugins/api.mdx`. Raise `api` in the manifest only when the plugin uses something from the new version. A new first number means something was removed: fix that before anything else.

**`… is gone`** Delete its code here.

## 3. The look

- Draw with `parts/Drawing.qml` and `parts/Pencil.js`, never with images. Give each part its own number (`pen.part(3)`) so new data never moves the other lines.
- Lettering is Mansalva. Every colour comes from `parts/Tones.js`: `root.tone.ink`, `root.tone.sheet` and so on, never a hex value in a face. Pass `tone: root.tone` to every `Drawing`; `Marks` and `Ground` take it from their `face`.
- Two styles share the faces. `faces/dark/X.qml` is `faces/X.qml` with `dark: true`; a new face needs both, and an entry under each style in the manifest.
- Dark is not the light one inverted. Shadows and sides away from the light use `tone.shade` (`pen.dim()`), and where the pencil shades the dark side, chalk draws the lit one: see the clouds in `parts/Sky.js` and `chalk` in the shaders.
- A new colour is one entry in `Tones.js` and one choice in the manifest. The ink stays the same, because the bar has one ink per style.
- Every sheet: solid, tracing and glass, each with clean, uneven and framed edges. `Sheet.qml` with `Ground.qml` does it for you. A sheet drawn on its own passes `finish` to its `Drawing` and traces itself with `pen.outline()`, or handles the three itself as `faces/Notch.qml` does. Torn edges stay as they are.
- Redraw only when data changes. No timers, no running animation, no live shader sources.

## 4. Check

```bash
arctic plugins check .            # must say ok
arctic plugins dev .              # run this folder
arctic plugins reload mvkweb.mvks-paper
```

Then look at screenshots of what you changed: each size, the three sheets and the three edges, the control panel (Super+C) with something switched on, the dock with the launcher up, a light and a dark wallpaper, Paper and Paper Dark, Arctic in light and dark mode. The log must have no new warnings. An idle desktop must not repaint. Turn the plugin off once: everything has to go back to normal.

## 5. Finish

```bash
tools/upstream.py /path/to/Arctic-shell --save
```

Raise `version` in `arctic-plugin.json`, and add new widgets to `README.md`. Commit and push only when the owner asks.
