import QtQuick
import "Tones.js" as Tones

// Under the calculator's answer: two quick strokes of the marker.
Item {
    id: root

    readonly property var tile: parent?.parent ?? null

    Drawing {
        w: root.tile?.w ?? 0
        h: root.tile?.h ?? 0
        crisp: root.tile?.crisp ?? 1
        tone: root.tile?.tone ?? Tones.PAPER
        bleed: 4
        seed: 29
        ink: pen => {
            const y = h - 12;
            pen.part(1).stroke([4, y + 1, w * 0.4, y - 2.4, w - 6, y - 1], 4.6, 0.94, 0.6, 0.06);
            pen.part(2).stroke([w - 12, y + 5, w * 0.55, y + 4.4, w * 0.2, y + 7.6], 3.2, 0.88, 0.5, 0.2);
        }
    }
}
