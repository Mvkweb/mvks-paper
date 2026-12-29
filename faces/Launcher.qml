import QtQuick
import qs.plugin
import "../parts"
import "../parts/Tones.js" as Tones
import "../parts/Pencil.js" as Pencil

// The launcher: a page pulled up from behind the dock, torn along its top. And
// without an edge to come from, a loose sheet: window previews and the player.
// Always solid, like the other pages that open over windows.
StyledBar {
    id: root

    // True in Paper Dark (faces/dark).
    property bool dark: false
    readonly property var tone: Tones.pick(dark, options.colour)
    readonly property bool loose: side === ""

    Item {
        transform: Scale {
            xScale: root.width / Math.max(1, root.boxWidth)
            yScale: root.height / Math.max(1, root.boxHeight)
        }

        Drawing {
            w: root.boxWidth
            h: root.boxHeight
            crisp: root.crisp
            tone: root.tone
            bleed: root.loose ? 22 : 34
            seed: root.loose ? 41 : 73
            finish: root.options.edge ?? "clean"
            paper: root.loose ? root.tone.loose : root.tone.page

            // Along the torn top; the page goes on below the screen, for when it
            // is pulled a little too far.
            function brow(pen: var, inset: real): var {
                const n = Math.ceil(w / 4), a = pen.tear(n + 1, 4, 4), b = pen.tear(n + 1, 4, 3), out = [];
                for (let i = 0; i <= n; i++)
                    out.push(3 + (w - 6) * i / n, 4 + a[i] + (inset ? Math.max(0.9, inset + b[i]) : 0));
                return out;
            }

            sheet: pen => root.loose ? pen.part(1).sheet(w, h, 0)
                : brow(pen.part(1), 0).concat([w - 1.4, h * 0.5, w - 2, h + bleed, 2, h + bleed, 1.2, h * 0.45])
            sketch: (pen, outline) => pen.part(2).shadow(outline, root.loose ? 12 : 15)
            ink: pen => {
                if (root.loose) {
                    pen.part(1).sheet(w, h, 0);
                    pen.part(3).outline();
                    return;
                }
                const rim = brow(pen.part(1), 0), lead = brow(pen.part(1), 2.8), n = lead.length / 2;
                pen.part(3).stroke(rim, 0.9, 0.4, 0.1, 0);
                pen.stroke(lead, 3, 0.07, 0, 0);
                pen.part(4);
                for (let i = 0; i < n - 3;) {
                    const run = 5 + Math.floor(pen.rnd() * 26);
                    pen.stroke(lead.slice(i * 2, Math.min(n, i + run) * 2), 0.7 + pen.rnd() * 0.45, 0.3 + pen.rnd() * 0.34, 0.25, 0.2);
                    i += run + Math.floor(pen.rnd() * 5);
                }
                pen.part(5).edge(2, 5, 2, h + bleed, 1.1, 0.7, 0, 2);
                pen.edge(w - 2, 5, w - 2, h + bleed, 1.4, 0.8, 0, 2);
            }
        }
    }
}
