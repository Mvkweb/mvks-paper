import QtQuick
import qs.plugin
import "../parts"
import "../parts/Tones.js" as Tones
import "../parts/Pencil.js" as Pencil

// The clock's notch: a cut slip hanging from the top of the screen, one corner
// turned up. Drawn at its resting width and stretched while that springs.
StyledBar {
    id: root

    // True in Paper Dark (faces/dark).
    property bool dark: false
    readonly property var tone: Tones.pick(dark, options.colour)
    Item {
        width: root.boxWidth
        height: root.boxHeight
        transform: Scale { xScale: root.width / Math.max(1, root.boxWidth) }

        Drawing {
            id: slip

            readonly property real ear: 11
            readonly property real foot: root.boxHeight - 5

            w: root.boxWidth
            h: root.boxHeight
            crisp: root.crisp
            tone: root.tone
            bleed: 16
            seed: 23
            lip: 2.6
            glint: -14
            material: root.options.sheet ?? "solid"
            finish: root.options.edge ?? "clean"

            // The left side, foot, turned corner and right side.
            function sides(pen: var): var {
                const lean = 2.4;
                return [
                    [3 - lean, -18, 3 + 0.6, foot * 0.5, 3 + lean, foot - 0.6],
                    [3 + lean, foot - 0.6, w * 0.4, foot + 1.1, w - 4 - ear, foot + 0.2],
                    [w - 4 - ear, foot + 0.2, w - 3.4, foot - ear],
                    [w - 3.4, foot - ear, w - 2.4, foot * 0.4, w - 0.6, -18]
                ];
            }

            sheet: pen => Pencil.reversed([].concat(...sides(pen).map(s => Pencil.curve(s, 5))))
            sketch: (pen, outline) => {
                pen.part(1).shadow(outline, 11);
                // Under the turned corner.
                pen.part(2).hatch([w - 5 - ear, foot, w - 3.6, foot - ear, w - 6 - ear * 0.9, foot - ear * 0.86], -0.98, 1.8, 0.9, 0.5, 0.6);
            }
            ink: pen => {
                const s = sides(pen);
                pen.part(3);
                if (finish === "framed") {
                    // One line inside the slip, up to the turned corner.
                    pen.trace([5.4, -18, 6.6, foot * 0.5, 9.2, foot - 4.4, w * 0.4, foot - 2.8, w - 7 - ear, foot - 3.6], 1.4, 0.8, 1.4);
                    pen.trace([w - 7, foot - ear - 1, w - 6, foot * 0.4, w - 4.4, -18], 1.3, 0.8, 1.4);
                } else s.forEach((side, i) => {
                    if (finish === "uneven")
                        side = pen.wander(side, 2);
                    pen.stroke(side, i === 1 ? 1.5 : 1.2, 0.82, 0.35, 0.06);
                    pen.stroke(side.map(v => v + pen.around(0.7)), 0.7, 0.4, 0.5, 0.2);
                });
                pen.stroke([w - 4 - ear, foot + 0.2, w - 5.4 - ear * 0.86, foot - ear * 0.84, w - 3.4, foot - ear], 1.1, 0.8, 0.2, 0.1);
            }
        }
    }
}
