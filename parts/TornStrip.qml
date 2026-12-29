import QtQuick
import "Pencil.js" as Pencil

// A strip of paper tucked under the top of the screen and torn off towards the
// clock. It is as long as its half of the screen and drawn once: when what is
// written on it gets longer, the strip slides further out.
Drawing {
    id: strip

    // Torn on its left end instead of its right.
    property bool mirrored: false
    // How much of its end is tear.
    readonly property real torn: 46
    readonly property real step: 4

    seed: mirrored ? 47 : 11
    bleed: 14
    lip: 2
    glint: mirrored ? 14 : w - 74

    // Along the foot, then up the torn end. `inset` follows it inside the
    // paper, where the top layer let go before the fibres did.
    function edge(pen: var, inset: real): var {
        const line = [], from = w - torn, foot = Math.ceil((from + bleed) / step), rise = 15;
        for (let i = 0; i < foot; i++)
            line.push(from - (foot - i) * step, h);
        // Leans over first and steepens towards the top, as a pulled tear does.
        for (let i = 0; i <= rise; i++) {
            const t = i / rise, u = 1 - t;
            line.push(u * u * from + 2 * u * t * (from + torn * 0.7) + t * t * w, u * u * h + 2 * u * t * (h - 1) - t * t * 9);
        }
        const n = line.length / 2, a = pen.tear(n, step, 3.4), b = pen.tear(n, step, 3), out = [];
        for (let i = 0; i < n; i++) {
            const p = Math.max(0, i - 1) * 2, q = Math.min(n - 1, i + 1) * 2;
            const dx = line[q] - line[p], dy = line[q + 1] - line[p + 1], l = Math.hypot(dx, dy) || 1;
            const wild = 1 + 1.1 * Math.max(0, Math.min(1, (i - foot + 4) / 8));
            const off = a[i] * wild - (inset ? Math.max(0.9, inset + b[i]) * wild : 0);
            const x = line[i * 2] - dy / l * off;
            out.push(mirrored ? w - x : x, line[i * 2 + 1] + dx / l * off);
        }
        return out;
    }

    sheet: pen => {
        const lead = edge(pen.part(1), 0), far = mirrored ? w + bleed : -bleed;
        const all = lead.concat([mirrored ? -2 : w + 2, -bleed, far, -bleed]);
        return mirrored ? all : Pencil.reversed(all);
    }
    sketch: (pen, outline) => pen.part(2).shadow(outline, 9)
    ink: pen => {
        const lead = edge(pen.part(1), 2.4), n = lead.length / 2, c = pen.ctx;
        // The step down to the bare fibres: shaded on its low side, then a line
        // that comes and goes.
        for (const [width, alpha] of [[3.2, 0.06], [1.8, 0.09]])
            pen.part(3).stroke(lead, width, alpha, 0, 0);
        pen.part(4);
        for (let i = 0; i < n - 3;) {
            const run = 5 + Math.floor(pen.rnd() * 26);
            pen.stroke(lead.slice(i * 2, Math.min(n, i + run) * 2), 0.7 + pen.rnd() * 0.45, 0.3 + pen.rnd() * 0.34, 0.25, 0.2);
            i += run + Math.floor(pen.rnd() * 5);
        }
        // The very edge, only just there: enough to part it from a pale wall.
        const rim = edge(pen.part(1), 0);
        pen.part(6).stroke(rim, 0.8, 0.34, 0.1, 0);
        // A few loose fibres across the rim.
        pen.part(5);
        for (let i = 0; i < n; i++) {
            if (pen.rnd() > 0.22)
                continue;
            const x = lead[i * 2] + pen.around(2), y = lead[i * 2 + 1] + 1;
            pen.stroke([x, y, x + pen.around(1.6), y + 1.4 + pen.rnd() * 1.4], 0.5, 0.3, 0.1, 0.3);
        }
    }
}
