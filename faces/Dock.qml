import QtQuick
import qs.plugin
import "../parts"
import "../parts/Tones.js" as Tones
import "../parts/Pencil.js" as Pencil

// The dock: a strip of paper up out of the bottom edge, torn along its top and
// its ends like the ones the bar is written on.
StyledBar {
    id: root

    // True in Paper Dark (faces/dark).
    property bool dark: false
    readonly property var tone: Tones.pick(dark, options.colour)
    Item {
        // The shell widens it for a moment when an app joins.
        transform: Scale { xScale: root.width / Math.max(1, root.boxWidth) }

        Drawing {
            id: strip

            w: root.boxWidth
            h: root.boxHeight
            crisp: root.crisp
            tone: root.tone
            bleed: 26
            seed: 29
            lip: 2
            glint: 26
            material: root.options.sheet ?? "solid"

            readonly property real step: 4

            // Up the left end, along the top and down the right one. `inset`
            // follows it inside the paper, where the top layer let go first.
            function tear(pen: var, inset: real): var {
                const line = [], foot = h + 8, top = 5, rise = 20, lean = 20, corner = 24;
                const end = t => {
                    const u = 1 - t;
                    return [u * u * -lean + 2 * u * t * -1 + t * t * corner, u * u * foot + 2 * u * t * 9 + t * t * top];
                };
                for (let i = 0; i < rise; i++)
                    line.push(...end(i / rise));
                const n = Math.max(1, Math.round((w - corner * 2) / step));
                for (let i = 0; i <= n; i++)
                    line.push(corner + (w - corner * 2) * i / n, top);
                for (let i = rise - 1; i >= 0; i--) {
                    const [x, y] = end(i / rise);
                    line.push(w - x, y);
                }
                const m = line.length / 2, a = pen.tear(m, step, 3.6), b = pen.tear(m, step, 3), out = [];
                for (let i = 0; i < m; i++) {
                    const p = Math.max(0, i - 1) * 2, q = Math.min(m - 1, i + 1) * 2;
                    const dx = line[q] - line[p], dy = line[q + 1] - line[p + 1], l = Math.hypot(dx, dy) || 1;
                    // The ends came off in one pull and stray further.
                    const wild = 1 + 0.7 * Math.max(0, 1 - Math.min(i, m - 1 - i) / (rise + 4));
                    const off = a[i] * wild - (inset ? Math.max(0.9, inset + b[i]) * wild : 0);
                    out.push(line[i * 2] + dy / l * off, line[i * 2 + 1] - dx / l * off);
                }
                return out;
            }

            sheet: pen => tear(pen.part(1), 0)
            sketch: (pen, outline) => {
                pen.part(2).shadow(outline, 12);
                // It stands up from the bottom, so it is shaded over its top too.
                pen.part(7);
                const c = pen.ctx, n = outline.length / 2;
                c.globalCompositeOperation = "destination-over";
                for (let i = 1; i < 6; i++)
                    pen.fill(outline.map((v, k) => v - (k % 2 ? 1.1 : 0) * i), root.tone.shade, 0.05);
                pen.color = root.tone.shade;
                let heavy = 1, run = 0;
                for (let i = 2; i < n - 3; i += 0.45) {
                    if (--run < 0) {
                        run = 10 + pen.rnd() * 26;
                        heavy = 0.25 + pen.rnd() * 0.75;
                    }
                    const k = Math.floor(i) * 2, t = i % 1, far = 3 + pen.rnd() * 5 * heavy;
                    const x = outline[k] + (outline[k + 2] - outline[k]) * t + pen.around(0.8), y = outline[k + 1] + 3;
                    pen.stroke([x, y, x + far * 0.9, y - 3 - far], 0.8 + pen.rnd() * 0.3, 0.3 * heavy, 0.1, 0.4);
                }
                pen.color = root.tone.ink;
                c.globalCompositeOperation = "destination-out";
                pen.fill(outline, "black", 1);
                c.globalCompositeOperation = "source-over";
            }
            ink: pen => {
                const rim = tear(pen.part(1), 0), lead = tear(pen.part(1), 2.4), n = lead.length / 2;
                for (const [width, alpha] of [[3.2, 0.06], [1.8, 0.09]])
                    pen.part(3).stroke(lead, width, alpha, 0, 0);
                pen.part(4);
                for (let i = 0; i < n - 3;) {
                    const run = 5 + Math.floor(pen.rnd() * 26);
                    pen.stroke(lead.slice(i * 2, Math.min(n, i + run) * 2), 0.7 + pen.rnd() * 0.45, 0.3 + pen.rnd() * 0.34, 0.25, 0.2);
                    i += run + Math.floor(pen.rnd() * 5);
                }
                pen.part(6).stroke(rim, 1, 0.55, 0.1, 0);
                // A few loose fibres across the rim.
                pen.part(5);
                for (let i = 0; i < n; i++) {
                    if (pen.rnd() > 0.2)
                        continue;
                    const x = lead[i * 2] + pen.around(2), y = lead[i * 2 + 1] - 1;
                    pen.stroke([x, y, x + pen.around(1.6), y - 1.4 - pen.rnd() * 1.4], 0.5, 0.3, 0.1, 0.3);
                }
            }
        }
    }
}
