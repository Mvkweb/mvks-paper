import QtQuick
import "Pencil.js" as Pencil
import "Tones.js" as Tones

// Night light: a sun over two ridges. It comes up when the light goes on and
// sinks as the screen gets warmer. Two finished drawings, one slid behind the
// other.
Item {
    id: root

    readonly property var tile: parent?.parent ?? null
    readonly property var tone: tile?.tone ?? Tones.PAPER
    readonly property real w: tile?.w ?? 0
    readonly property real h: tile?.h ?? 0
    readonly property real lit: tile?.values[0] ?? 0
    readonly property real warm: tile?.values[1] ?? 0.5
    readonly property real r: Math.min(h * 0.24, 26)
    readonly property real line: h * 0.7

    anchors.fill: parent
    anchors.margins: 3
    clip: true

    Drawing {
        id: sun

        x: root.w - root.r * 3.4 - 3
        y: root.line - root.r * (2.3 - 1.1 * root.warm) + (1 - root.lit) * root.r * 1.8 - root.r - 3
        w: root.r * 2 + 8
        h: root.r * 2 + 8
        crisp: root.tile?.crisp ?? 1
        tone: root.tile?.tone ?? Tones.PAPER
        bleed: 0
        seed: 5
        opacity: 0.35 + 0.65 * root.lit
        ink: pen => {
            const disc = Pencil.circle(w / 2, h / 2, root.r, 0.5, 6.4, 26);
            pen.hatch(disc, -0.98, 3, 1.2, 0.5, 0.5);
            pen.stroke(disc, 1.8, 0.82, 0.4, 0.03);
            pen.stroke(disc, 0.8, 0.4, 1.1, 0.05);
        }
    }

    Drawing {
        x: -3
        y: -3
        w: root.w
        h: root.h
        crisp: root.tile?.crisp ?? 1
        tone: root.tile?.tone ?? Tones.PAPER
        bleed: 0
        seed: 11
        ink: pen => {
            const y = root.line, from = Math.max(w * 0.42, w - 150);
            const ridge = (rise, at, drop) => {
                const p = [];
                for (let i = 0; i <= 14; i++) {
                    const t = i / 14;
                    p.push(from + at + (w - from - at) * t, y + drop - rise * Math.sin(t * 2.6 + 0.25) * (0.8 + 0.2 * Math.sin(t * 9)) + pen.around(0.8));
                }
                return p;
            };
            const far = ridge(13, 0, 6), near = ridge(8, 26, 15), foot = p => p.concat([w, h, p[0], h]);
            for (const [line, gap, shade] of (tone.dark ? [[far, 3.4, 0.5], [near, 5, 0.26]] : [[far, 3.8, 0.42], [near, 2.7, 0.7]])) {
                pen.fill(foot(line), tone.slip, 1);
                pen.hatch(foot(line), -0.98, gap, 1.1, shade, 0.4);
                pen.stroke(line, 1.6, 0.8, 0.4, 0.1);
            }
        }
    }

    // The ridges run out into the paper on the left, clear of the words.
    Rectangle {
        x: Math.max(root.w * 0.42, root.w - 150) - 5
        y: root.line - 10
        width: 72
        height: root.h - y - 5
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.36; color: root.tone.slip }
            GradientStop { position: 1; color: Qt.alpha(root.tone.slip, 0) }
        }
    }
}
