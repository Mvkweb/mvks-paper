import QtQuick
import qs.plugin
import "../parts"
import "../parts/Tones.js" as Tones
import "../parts/Pencil.js" as Pencil

// What the notch opens into: a page pulled out from behind the frame, cut at
// the sides and torn along its foot. A shade darker than the sheets on it, and
// always solid: it opens over windows, whose text would shine through.
StyledBar {
    id: root

    // True in Paper Dark (faces/dark).
    property bool dark: false
    readonly property var tone: Tones.pick(dark, options.colour)
    // Arctic runs this on the page while the notch opens and closes: pulled
    // down in one go and pencilled in on the way.
    readonly property url opening: Qt.resolvedUrl(tone === Tones.PAPER ? "../shaders/pull.frag.qsb" : "../shaders/pull-tinted.frag.qsb")

    Drawing {
        id: page

        w: root.boxWidth
        h: root.boxHeight
        crisp: root.crisp
        tone: root.tone
        bleed: 34
        seed: 61
        paper: root.tone.page

        // Left to right along the foot; the top runs on above the screen, for
        // when the page is pulled a little too far.
        function foot(pen: var, inset: real): var {
            const n = Math.ceil(w / 4), a = pen.tear(n + 1, 4, 4), b = pen.tear(n + 1, 4, 3), out = [];
            for (let i = 0; i <= n; i++)
                out.push(3 + (w - 6) * i / n, h - 3 + a[i] - (inset ? Math.max(0.9, inset + b[i]) : 0));
            return out;
        }

        sheet: pen => Pencil.reversed(foot(pen.part(1), 0).concat([w - 1, h * 0.5, w - 2, -bleed, 2, -bleed, 1.4, h * 0.45]))
        sketch: (pen, outline) => pen.part(2).shadow(outline, 15)
        ink: pen => {
            const rim = foot(pen.part(1), 0), step = foot(pen.part(1), 2.8), n = step.length / 2;
            pen.part(3).stroke(rim, 0.9, 0.4, 0.1, 0);
            pen.stroke(step, 3, 0.07, 0, 0);
            pen.part(4);
            for (let i = 0; i < n - 3;) {
                const run = 5 + Math.floor(pen.rnd() * 26);
                pen.stroke(step.slice(i * 2, Math.min(n, i + run) * 2), 0.7 + pen.rnd() * 0.45, 0.3 + pen.rnd() * 0.34, 0.25, 0.2);
                i += run + Math.floor(pen.rnd() * 5);
            }
            pen.part(5).edge(2, -bleed, 3, h - 4, 1.1, 0.7, 0, 2);
            pen.edge(w - 2, -bleed, w - 3, h - 4, 1.3, 0.8, 0, 2);
        }
    }
}
