import QtQuick
import qs.plugin
import "../parts"
import "../parts/Tones.js" as Tones
import "../parts/Pencil.js" as Pencil

// The sidebar: a strip of paper up the left of the screen, torn off along its
// right side. Drawn once at its full width; the shell slides it in and out.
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
        bleed: 16
        seed: 83
        lip: 2
        material: root.options.sheet ?? "solid"

        readonly property real step: 4

        // Down the torn side. `inset` follows it inside the paper, where the
        // top layer let go before the fibres did.
        function tear(pen: var, inset: real): var {
            const n = Math.ceil((h + bleed * 2) / step), a = pen.tear(n + 1, step, 3), b = pen.tear(n + 1, step, 3), out = [];
            for (let i = 0; i <= n; i++)
                out.push(w - 2 + a[i] - (inset ? Math.max(0.9, inset + b[i]) : 0), i * step - bleed);
            return out;
        }

        sheet: pen => tear(pen.part(1), 0).concat([-bleed, h + bleed, -bleed, -bleed])
        sketch: (pen, outline) => pen.part(2).shadow(outline, 9)
        ink: pen => {
            const rim = tear(pen.part(1), 0), lead = tear(pen.part(1), 2.6), n = lead.length / 2;
            for (const [width, alpha] of [[3.2, 0.06], [1.8, 0.09]])
                pen.part(3).stroke(lead, width, alpha, 0, 0);
            pen.part(4);
            for (let i = 0; i < n - 3;) {
                const run = 5 + Math.floor(pen.rnd() * 26);
                pen.stroke(lead.slice(i * 2, Math.min(n, i + run) * 2), 0.7 + pen.rnd() * 0.45, 0.3 + pen.rnd() * 0.34, 0.25, 0.2);
                i += run + Math.floor(pen.rnd() * 5);
            }
            pen.part(6).stroke(rim, 0.8, 0.34, 0.1, 0);
        }
    }
}
