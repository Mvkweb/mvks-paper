import QtQuick
import "Pencil.js" as Pencil
import "Tones.js" as Tones

// The network's globe, Bluetooth's waves and the VPN's tunnel, cut off by the
// corner of their tile. Fainter while they are off.
Item {
    id: root

    readonly property var tile: parent?.parent ?? null
    readonly property string about: tile?.about ?? ""
    readonly property real w: tile?.w ?? 0
    readonly property real h: tile?.h ?? 0
    readonly property bool on: (tile?.values[0] ?? 0) > 0.5

    anchors.fill: parent
    anchors.margins: 3
    clip: true

    Drawing {
        x: -3 - bleed
        y: -3 - bleed
        w: root.w
        h: root.h
        crisp: root.tile?.crisp ?? 1
        tone: root.tile?.tone ?? Tones.PAPER
        bleed: 0
        seed: 23
        opacity: root.on ? 1 : 0.4

        Behavior on opacity {
            NumberAnimation { duration: 220 }
        }

        ink: pen => {
            const big = h > 130, r = big ? Math.min(w, h) * 0.44 : h * 0.62;
            const cx = w - r * (big ? 0.46 : 0.7), cy = h - r * (big ? 0.5 : 0.36);
            if (root.about === "net")
                globe(pen, cx, cy, r);
            else if (root.about === "bt")
                waves(pen, cx, cy, r);
            else
                tunnel(pen, w - (big ? 74 : h * 0.62), big ? h * 0.4 : h * 0.56, big ? 46 : h * 0.42);
        }

        function turned(cx: real, cy: real, rx: real, ry: real, lean: real, from: real, to: real): var {
            const out = [], c = Math.cos(lean), s = Math.sin(lean);
            for (let i = 0; i <= 22; i++) {
                const a = from + (to - from) * i / 22, x = Math.cos(a) * rx, y = Math.sin(a) * ry;
                out.push(cx + x * c - y * s, cy + x * s + y * c);
            }
            return out;
        }

        function globe(pen: var, cx: real, cy: real, r: real): void {
            const lean = 0.32, ring = turned(cx, cy, r, r, 0, 0, 6.2832);
            // The side away from the light; in chalk, the side towards it.
            const from = tone.dark ? lean + 3.1416 : lean;
            pen.hatch(turned(cx, cy, r, r, from, -1.2, 1.35).concat(turned(cx, cy, r * 0.42, r, from, 1.35, -1.2)), -0.98, 3.6, 1, 0.34, 1);
            for (const x of [0.34, 0.74])
                for (const side of [1, -1])
                    pen.stroke(turned(cx, cy, r * x * side, r, lean, -1.5708, 1.5708), 0.9, 0.42, 0.4, 0.05);
            for (const y of [-0.55, 0, 0.55]) {
                const wide = Math.sqrt(1 - y * y);
                pen.stroke(turned(cx - Math.sin(lean) * r * y, cy + Math.cos(lean) * r * y, r * wide, r * wide * 0.2, lean, 0, 3.1416), 0.9, 0.42, 0.4, 0.05);
            }
            pen.stroke(ring, 1.7, 0.72, 0.5, 0.02);
            pen.stroke(ring, 0.8, 0.36, 1.5, 0.03);
        }

        function waves(pen: var, cx: real, cy: real, r: real): void {
            for (let i = 0; i < 6; i++) {
                const k = 0.16 + i * 0.24, ring = turned(cx + i * 2, cy, r * k * 1.15, r * k, -0.3, 0.4 * i, 0.4 * i + 6.2832);
                pen.stroke(ring.map(v => v + pen.around(0.6)), 1.5 - i * 0.14, 0.7 - i * 0.09, 1.2, 0.05);
            }
            pen.fill(Pencil.circle(cx, cy, 2.4, 0, 6.2832, 8), tone.ink, 0.75);
        }

        function tunnel(pen: var, cx: real, cy: real, r: real): void {
            for (let i = 0; i < 5; i++) {
                const k = Math.pow(0.68, i), x = cx + (1 - k) * r * 0.5, y = cy + r * 0.72;
                const arch = [x - r * k, y, x - r * k, y - r * k * 0.7].concat(turned(x, y - r * k * 0.7, r * k, r * k, 0, 3.1416, 6.2832), [x + r * k, y]);
                pen.stroke(arch, 1.6 - i * 0.16, 0.74 - i * 0.07, 0.5, 0.04);
                if (i === 4)
                    pen.hatch(arch, -0.98, 2.2, 1.2, 0.8, 0.3);
            }
            pen.edge(cx - r * 1.2, cy + r * 0.74, cx + r * 1.5, cy + r * 0.74, 1.3, 0.7, 2, 2);
        }
    }
}
