import QtQuick
import "Pencil.js" as Pencil
import "Tones.js" as Tones

// The calculator's whiteboard: a frame, a tray with a marker and a sponge on
// it, and what is left of the sums before this one. The middle stays clean for
// Arctic's own numbers.
Item {
    id: root

    readonly property var tile: parent?.parent ?? null

    Drawing {
        readonly property real tray: h - 27

        w: root.tile?.w ?? 0
        h: root.tile?.h ?? 0
        crisp: root.tile?.crisp ?? 1
        tone: root.tile?.tone ?? Tones.PAPER
        bleed: 8
        seed: 87
        paper: tone.board

        function box(l: real, t: real, r: real, b: real, round: real): var {
            const p = [];
            for (const [x, y, from] of [[r - round, t + round, -1.5708], [r - round, b - round, 0], [l + round, b - round, 1.5708], [l + round, t + round, 3.1416]])
                p.push(...Pencil.circle(x, y, round, from, 1.5708, 6));
            return p.concat(p.slice(0, 2));
        }

        sheet: () => box(2, 2, w - 2, tray, 9)
        sketch: (pen, outline) => {
            // Hung a little off the page.
            for (let i = 1; i < 6; i++)
                pen.fill(outline.map((v, k) => v + (k % 2 ? 0.95 : 0.6) * i), tone.shade, 0.06);
            pen.ctx.globalCompositeOperation = "destination-out";
            pen.fill(outline, "black", 1);
            pen.ctx.globalCompositeOperation = "source-over";

            // Wiped with the side of a sponge, and never quite clean.
            const c = pen.ctx, wipe = (n, x, y, long, lean) => {
                pen.part(n);
                for (let i = 0; i < 7; i++) {
                    const o = i * 6 + pen.around(2), l = long * (0.75 + pen.rnd() * 0.25);
                    pen.stroke([x + pen.around(9), y + o, x + l * 0.5, y + o - lean, x + l, y + o - lean * 0.6], 8, 0.028 + pen.rnd() * 0.02, 1, 0.3);
                }
            };
            wipe(40, 22, h * 0.52, w * 0.24, 14);
            wipe(41, w * 0.7, h * 0.2, w * 0.24, 10);
            if (h > 240)
                wipe(42, w * 0.32, h * 0.7, w * 0.3, 8);

            // The light of a window, on the gloss.
            for (const [x, wide] of [[w * 0.8, 20], [w * 0.8 + 32, 7]])
                pen.fill([x, 14, x + wide, 14, x + wide - h * 0.4, tray - 13, x - h * 0.4, tray - 13], tone.ink, 0.016);
            c.globalAlpha = 1;
        }
        ink: pen => {
            // The frame: two lines and its corners.
            const rim = box(2, 2, w - 2, tray, 9), inner = box(8.5, 8.5, w - 8.5, tray - 6.5, 5);
            pen.part(1).stroke(rim, 1.9, 0.86, 0.35, 0.02);
            pen.stroke(rim, 0.8, 0.35, 0.8, 0.04);
            pen.part(2).stroke(inner, 1, 0.6, 0.35, 0.02);
            for (const [x, y, dx, dy] of [[2, 2, 1, 1], [w - 2, 2, -1, 1], [2, tray, 1, -1], [w - 2, tray, -1, -1]]) {
                const p = [x + dx * 1.5, y + dy * 5, x + dx * 5, y + dy * 1.5, x + dx * 23, y + dy * 1.5, x + dx * 23, y + dy * 6.5, x + dx * 6.5, y + dy * 6.5, x + dx * 6.5, y + dy * 23, x + dx * 1.5, y + dy * 23];
                pen.fill(p, tone.ink, 0.62);
                pen.hatch(p, -0.98, 2.2, 1.2, 0.6, 0.4);
            }

            ghosts(pen);
            shelf(pen);
        }

        // Older sums, wiped but still there if you look.
        function ghosts(pen: var): void {
            const big = h > 240, faint = 0.15;
            // A parabola on its axes.
            const s = big ? 1 : 0.62, gx = 34, gy = tray - (big ? 30 : 20);
            pen.part(50).stroke([gx, gy, gx + 88 * s, gy - 1], 1.5, faint * 1.3, 0.4, 0.1);
            pen.stroke([gx + 12, gy + 9, gx + 11, gy - 70 * s], 1.5, faint * 1.3, 0.4, 0.1);
            const curve = [];
            for (let i = 0; i <= 8; i++)
                curve.push(gx + (18 + i * 8) * s, gy - (10 + Math.pow(i - 4, 2) * 3) * s);
            pen.stroke(curve, 2, faint * 1.7, 0.4, 0.1);
            if (big)
                pen.text("y = x²", gx + 72, gy - 58, 14, faint * 1.7);
            // A circle with its radius, and what somebody made of it.
            const r = big ? 25 : 15, cx = w - 40 - r, cy = tray - 18 - r;
            pen.part(51).stroke(Pencil.circle(cx, cy, r, -1.2, 6.5, 28), 1.8, faint * 1.6, 0.6, 0.06);
            pen.stroke([cx, cy, cx + r * 0.8, cy - r * 0.55], 1.4, faint * 1.5, 0.3, 0.1);
            pen.text("π r²", cx - r - (big ? 48 : 40), cy + 6, big ? 17 : 14, faint * 1.7);
            if (!big)
                return;
            pen.text("7 × 8 = 56", 30, 78, 15, faint * 1.3);
            pen.part(52).stroke([28, 74, 70, 71, 112, 73], 1.6, faint * 1.6, 0.8, 0.1);
            pen.text("√2", w - 66, 82, 18, faint * 1.4);
        }

        // The tray, seen a little from above.
        function shelf(pen: var): void {
            const l = w * 0.16, r = w * 0.84, t = tray + 11, b = t + 8;
            const lip = [l, t, r, t, r - 3, b, l + 3, b];
            pen.fill(lip.map((v, k) => v + (k % 2 ? 3 : 1.5)), tone.shade, 0.12);
            pen.fill(lip, paper, 1);
            pen.part(3).hatch([l + 3, b - 3.4, r - 3, b - 3.4, r - 3, b, l + 3, b], -0.98, 2.4, 1, 0.5, 0.4);
            pen.part(4).edge(l, t, r, t, 1.5, 0.85, 2, 2);
            pen.edge(l + 3, b, r - 3, b, 1.4, 0.8, 1, 1);
            pen.edge(l, t, l + 3, b, 1.2, 0.8, 0, 1);
            pen.edge(r, t, r - 3, b, 1.2, 0.8, 0, 1);

            // A marker lying down, its cap on.
            const x = l + 26, y = t - 8, body = [x, y, x + 58, y, x + 58, y + 7.5, x, y + 7.5];
            pen.fill(body, paper, 1);
            pen.part(5).edge(x, y, x + 58, y, 1.2, 0.85, 0, 1);
            pen.edge(x, y + 7.5, x + 58, y + 7.5, 1.3, 0.85, 0, 1);
            pen.edge(x, y, x, y + 7.5, 1.2, 0.8, 0, 1);
            const cap = [x + 40, y - 0.8, x + 60, y - 0.4, x + 62, y + 1.6, x + 62, y + 6, x + 60, y + 8, x + 40, y + 8.2];
            pen.fill(cap, tone.ink, 0.82);
            pen.edge(x + 6, y + 3.6, x + 30, y + 3.6, 1.1, 0.4, 0, 1);

            // The sponge: felt under a wooden back.
            const ex = r - 84, ey = t - 14, felt = [ex + 1, ey + 7, ex + 55, ey + 7, ex + 55, ey + 13.6, ex + 1, ey + 13.6];
            const wood = [ex, ey + 1.5, ex + 2, ey, ex + 54, ey, ex + 56, ey + 1.5, ex + 56, ey + 7.4, ex, ey + 7.4];
            pen.fill(wood, paper, 1);
            pen.fill(felt, paper, 1);
            pen.part(6).hatch(felt, -0.98, 1.9, 1.3, 0.7, 0.5);
            pen.stroke(wood.concat(wood.slice(0, 2)), 1.2, 0.85, 0.2, 0.02);
            pen.stroke(felt.concat(felt.slice(0, 2)), 1, 0.7, 0.2, 0.02);
        }
    }
}
