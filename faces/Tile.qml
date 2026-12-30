import QtQuick
import qs.plugin
import "../parts"
import "../parts/Tones.js" as Tones
import "../parts/Pencil.js" as Pencil

// A slip of paper on the control panel: a card, a button, or a slider rubbed
// full of graphite. Switched on it is graphite all over. Where there is room,
// a small drawing of what the tile is about sits in its lower right.
StyledTile {
    id: root

    // True in Paper Dark (faces/dark).
    property bool dark: false
    readonly property var tone: Tones.pick(dark, options.colour)
    readonly property real w: boxWidth
    readonly property real h: boxHeight
    readonly property color sheet: root.tone.slip
    // Buttons and marks are smaller marks than cards.
    readonly property bool button: about === "button" || about === "mark" || about === "round"
    readonly property bool round: about === "round"
    readonly property bool bare: about === "track" || about === "empty" || about === "search" || own
    // Drawn whole by a part of its own.
    readonly property bool own: about === "board" || about === "answer"
    readonly property int seed: {
        let n = 7;
        for (const c of about)
            n = (n * 31 + c.charCodeAt(0)) % 9973;
        return n + Math.round(w) + Math.round(h);
    }

    onLitChanged: card.redraw()

    // The outline of the slip: its corners cut a little round by hand.
    function cut(pen: var, inset: real): var {
        const r = round ? Math.min(w, h) / 2 - inset : Math.min(button ? h * 0.24 : 9, button ? 7 : Math.min(w, h) / 2 - inset - 0.5);
        if (round)
            return Pencil.circle(w / 2, h / 2, r, -1.4, 6.2832, 24);
        const p = [], j = () => pen.around(0.7);
        for (const [x, y, from] of [[w - inset - r, inset + r, -1.5708], [w - inset - r, h - inset - r, 0], [inset + r, h - inset - r, 1.5708], [inset + r, inset + r, 3.1416]])
            p.push(...Pencil.circle(x + j(), y + j(), r, from, 1.5708, 5));
        return p.concat(p.slice(0, 2));
    }

    // Rubbed with the side of the lead until hardly any paper shows.
    function patch(pen: var, outline: var, ink: real): void {
        pen.fill(outline, root.tone.ink, 0.8 * ink);
        pen.hatch(outline, -0.98, 2.3, 1.7, 0.75 * ink, 0.6);
        pen.hatch(outline, -0.62, 4.4, 1.3, 0.5 * ink, 0.4);
        pen.stroke(outline, 1.4, 0.85 * ink, 0.35, 0.02);
    }

    Drawing {
        id: card

        w: root.w
        h: root.h
        crisp: root.crisp
        tone: root.tone
        bleed: 6
        seed: root.seed
        finish: root.options.edge ?? "clean"
        paper: root.sheet

        sheet: root.button && !root.lit || root.bare ? null : pen => root.cut(pen.part(1), 1.5)
        sketch: (pen, outline) => {
            if (!outline || root.button)
                return;
            // Where it lies on the page: a soft dark seam at the lower right.
            for (let i = 1; i < 5; i++)
                pen.fill(outline.map((v, k) => v + (k % 2 ? 0.8 : 0.55) * i), root.tone.shade, 0.075);
            pen.ctx.globalCompositeOperation = "destination-out";
            pen.fill(outline, "black", 1);
            pen.ctx.globalCompositeOperation = "source-over";
        }
        ink: pen => {
            const line = root.cut(pen.part(1), 1.5);
            // Under the clock, a ruled line for who and where.
            if (root.about === "hero")
                pen.part(8).edge(14, h - 45, w * 0.52, h - 45, 1.2, 0.6, 1, 1);
            if (root.lit) {
                root.patch(pen.part(2), root.cut(pen.part(1), 2), 1);
                return;
            }
            if (root.about === "empty" || root.own)
                return;
            // What you type stands on a ruled line.
            if (root.about === "search") {
                pen.part(2).edge(4, h - 2, w - 4, h - 2, 1.3, 0.62, 2, 2);
                return;
            }
            if (root.about === "track") {
                pen.fill(line, root.tone.ink, 0.05);
                pen.part(2).stroke(line, 0.9, 0.42, 0.5, 0.02);
                return;
            }
            if (finish !== "clean") {
                const way = finish === "framed" && !root.button ? root.cut(pen.part(1), 4) : line;
                pen.part(2).trace(way, root.button ? 1 : 1.3, root.button ? 0.62 : 0.72, root.button ? 1.3 : 2);
                return;
            }
            pen.part(2).stroke(line, root.button ? 1 : 1.15, root.button ? 0.6 : 0.66, 0.4, 0.02);
            pen.stroke(line, 0.7, 0.26, 0.9, 0.04);
        }
    }

    // Under the pointer the paper takes a little shade.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        radius: root.round ? width / 2 : root.button ? 5 : 8
        color: root.lit ? root.tone.slip : root.tone.ink
        visible: !root.own
        opacity: root.hovered ? root.lit ? 0.12 : 0.055 : 0

        Behavior on opacity {
            NumberAnimation { duration: 140 }
        }
    }

    // Sliders: the whole track is rubbed once, and shown as far as it is full.
    Loader {
        active: root.level >= 0
        anchors.fill: parent
        sourceComponent: Item {
            Item {
                readonly property real share: Math.max(0, Math.min(1, root.level))

                y: root.upright ? root.h * (1 - share) : 0
                width: root.upright ? root.w : root.w * share
                height: root.upright ? root.h * share : root.h
                clip: true
                opacity: root.dim ? 0.28 : 1

                Behavior on opacity {
                    NumberAnimation { duration: 160 }
                }

                Drawing {
                    y: -bleed - parent.y
                    w: root.w
                    h: root.h
                    crisp: root.crisp
                    tone: root.tone
                    bleed: 2
                    seed: root.seed + 3
                    ink: pen => root.patch(pen, root.cut(pen.part(1), 5.5), 1)
                }
            }

            // Where the lead stopped.
            Drawing {
                readonly property real share: Math.max(0, Math.min(1, root.level))

                x: root.upright ? 4 - bleed : root.w * share - w / 2 - bleed
                y: root.upright ? root.h * (1 - share) - h / 2 - bleed : 4 - bleed
                w: root.upright ? root.w - 8 : 3
                h: root.upright ? 3 : root.h - 8
                visible: share > 0.02 && share < 0.97
                opacity: root.dim ? 0.4 : 1
                crisp: root.crisp
                tone: root.tone
                bleed: 3
                seed: root.seed + 5
                ink: pen => root.upright ? pen.edge(1, h / 2, w - 1, h / 2, 2, 0.9, 1, 3) : pen.edge(w / 2, 1, w / 2, h - 1, 2, 0.9, 1, 3)
            }
        }
    }

    Loader {
        anchors.fill: parent
        source: {
            switch (root.about) {
            case "net":
            case "bt":
            case "vpn":
                return "../parts/TileSketch.qml";
            case "night":
                return "../parts/TileDusk.qml";
            case "metric":
                return "../parts/TileGraph.qml";
            case "hero":
                return "../parts/TileSky.qml";
            case "board":
                return "../parts/TileBoard.qml";
            case "answer":
                return "../parts/TileUnderline.qml";
            case "media":
                return String(root.picture) !== "" ? "../parts/TilePrint.qml" : "";
            default:
                return "";
            }
        }
    }
}
