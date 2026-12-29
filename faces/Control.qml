import QtQuick
import qs.plugin
import "../parts"
import "../parts/Tones.js" as Tones
import "../parts/Pencil.js" as Pencil

// What the control panel lies on: a page pulled out from the edge of the
// screen, torn along the side that faces the desk. Solid, like the notch's
// page, since it opens over windows.
StyledBar {
    id: root

    // True in Paper Dark (faces/dark).
    property bool dark: false
    readonly property var tone: Tones.pick(dark, options.colour)
    Drawing {
        w: root.boxWidth
        h: root.boxHeight
        crisp: root.crisp
        tone: root.tone
        bleed: 40
        seed: 97
        paper: root.tone.page

        readonly property bool flipped: root.side === "left"
        readonly property real step: 4

        // Points along the sheet, for a page on the right of the screen.
        function put(points: var): var {
            return flipped ? points.map((v, i) => i % 2 ? v : w - v) : points;
        }

        // Up the torn side. `inset` follows it inside the paper, where the top
        // layer let go before the fibres did.
        function tear(pen: var, inset: real): var {
            const n = Math.ceil((h - 6) / step), a = pen.tear(n + 1, step, 4), b = pen.tear(n + 1, step, 3), out = [];
            for (let i = 0; i <= n; i++)
                out.push(3 + a[i] + (inset ? Math.max(0.9, inset + b[i]) : 0), h - 3 - (h - 6) * i / n);
            return out;
        }

        sheet: pen => {
            const p = put(tear(pen.part(1), 0).concat([w * 0.5, 1.6, w + bleed, 2, w + bleed, h - 2, w * 0.45, h - 1.4]));
            return flipped ? Pencil.reversed(p) : p;
        }
        sketch: (pen, outline) => pen.part(2).shadow(outline, 15)
        ink: pen => {
            const rim = put(tear(pen.part(1), 0)), lead = put(tear(pen.part(1), 2.8)), n = lead.length / 2;
            pen.part(3).stroke(rim, 0.9, 0.4, 0.1, 0);
            pen.stroke(lead, 3, 0.07, 0, 0);
            pen.part(4);
            for (let i = 0; i < n - 3;) {
                const run = 5 + Math.floor(pen.rnd() * 26);
                pen.stroke(lead.slice(i * 2, Math.min(n, i + run) * 2), 0.7 + pen.rnd() * 0.45, 0.3 + pen.rnd() * 0.34, 0.25, 0.2);
                i += run + Math.floor(pen.rnd() * 5);
            }
            const top = put([4, 2.4, w + bleed, 2.6]), foot = put([4, h - 2.4, w + bleed, h - 2.6]);
            pen.part(5).edge(...top, 1, 0.6, 0, 2);
            pen.edge(...foot, 1.4, 0.8, 0, 2);
        }
    }
}
