#!/usr/bin/env python3
"""What changed in Arctic since this plugin was last drawn against it.

    tools/upstream.py /path/to/Arctic-shell          # what is new, gone or not drawn
    tools/upstream.py /path/to/Arctic-shell --save   # after the work: remember this state

Reads Arctic's source, runs nothing. Ends with 1 when there is something to
look at. UPDATING.md says what to do about each line.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
KNOWN = HERE / "upstream.json"


def ids(text: str) -> list[str]:
    return re.findall(r'\{ id: "([\w-]+)"', text)


def read_shell(shell: Path) -> dict:
    source = (shell / "modules/background/Placement.js").read_text()
    lists = dict(re.findall(r"^const (\w+) = \[\n(.*?)^\];", source, re.S | re.M))
    known = {}

    def variants(text: str) -> list[str]:
        return ids(text) + [i for n in re.findall(r"\.\.\.(\w+)", text) for i in known.get(n, [])]

    for name, body in lists.items():
        if name != "catalog":
            known[name] = variants(body)
    widgets = {}
    for block in re.split(r"^    (?=\{ id: )", lists["catalog"], flags=re.M)[1:]:
        own = re.search(r"variants: (?:\[(.*?)\]|(\w+))", block, re.S)
        toggles = re.search(r"toggles: \[(.*?)\]", block, re.S)
        widgets[ids(block)[0]] = {
            "variants": sorted(variants(own[1]) if own and own[1] else known.get(own[2], []) if own else []),
            "settings": sorted(ids(toggles[1])) if toggles else [],
        }

    names = {p.stem for p in (shell / "assets/icons").glob("*.svg")}
    parts = [p for d in ("bar", "sidebar", "control", "dock") for p in (shell / "modules" / d).glob("*.qml") if "skin" in p.read_text().lower()]
    text = "\n".join(p.read_text() for p in parts)
    icons = {s for s in re.findall(r'"([\w-]+)"', text) if s in names} | set(re.findall(r'skin\??\.icon\("([\w-]+)"\)', text))

    tiles = re.search(r"^var catalog = \{(.*?)^\};", (shell / "modules/control/Tiles.js").read_text(), re.S | re.M)
    icons |= set(re.findall(r'icon: "([\w-]+)"', tiles[1]))

    kinds = re.search(r"^BAR_PARTS = \((.*?)\)", (shell / "scripts/plugins-io.py").read_text(), re.M)
    api = json.loads((shell / "plugin/api.json").read_text())
    return {
        "api": f"{api['major']}.{api['minor']}" if "major" in api else str(api.get("version", "")),
        "widgets": widgets,
        "parts": re.findall(r'"(\w+)"', kinds[1]) if kinds else [],
        "tiles": re.findall(r"^    (\w+): \{", tiles[1], re.M),
        "icons": sorted(icons),
    }


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("-")]
    if len(args) != 1 or not (Path(args[0]) / "modules/background/Placement.js").is_file():
        print(__doc__)
        return 2
    now = read_shell(Path(args[0]))
    if "--save" in sys.argv:
        KNOWN.write_text(json.dumps(now, indent=1, sort_keys=True) + "\n")
        print(f"Saved: drawn against API {now['api']}, {len(now['widgets'])} widgets.")
        return 0

    old = json.loads(KNOWN.read_text())
    root = HERE.parent
    faces = json.loads((root / "arctic-plugin.json").read_text())["widgetStyles"][0]["faces"]
    drawn = {p.stem for p in (root / "icons").glob("*.svg")}
    todo, plain = [], []

    if now["api"] != old["api"]:
        todo.append(f"API {old['api']} -> {now['api']}: read what changed in docs/plugins/api.mdx")
    for kind, w in now["widgets"].items():
        before = old["widgets"].get(kind)
        if before is None:
            todo.append(f"new widget '{kind}': keeps its normal look until it has a face")
        elif kind in faces:
            for what in ("variants", "settings"):
                for i in sorted(set(w[what]) - set(before[what])):
                    todo.append(f"{kind}: new {what[:-1]} '{i}' to draw in {faces[kind]}")
                for i in sorted(set(before[what]) - set(w[what])):
                    todo.append(f"{kind}: {what[:-1]} '{i}' is gone, its code in {faces[kind]} can go")
        if kind not in faces and before is not None:
            plain.append(kind)
    for kind in faces:
        if kind not in now["widgets"] and kind not in now["parts"]:
            todo.append(f"'{kind}' is no longer something Arctic has: {faces[kind]} is never used")
    for part in now["parts"]:
        if part not in faces:
            todo.append(f"new bar part '{part}': keeps its normal look until it has a face")
    for tile in now["tiles"]:
        if tile not in old.get("tiles", now["tiles"]):
            todo.append(f"new tile '{tile}' on the control panel: a plain slip until faces/Tile.qml has a drawing for it")
    for icon in now["icons"]:
        if icon not in drawn and icon not in old["icons"]:
            todo.append(f"new icon '{icon}': the bar shows Arctic's own drawing until it is in tools/icons.py")

    if plain:
        print("Not drawn, on purpose so far: " + ", ".join(plain))
    print("\n".join("- " + t for t in todo) if todo else "Up to date with this Arctic.")
    return 1 if todo else 0


if __name__ == "__main__":
    sys.exit(main())
