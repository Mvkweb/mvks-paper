import QtQuick
import "Pencil.js" as Pencil
import "Tones.js" as Tones

// The last minutes of a meter, in the corner of its tile. Drawn again only
// when a whole percent of it changed.
Drawing {
    id: root

    readonly property var tile: parent?.parent ?? null
    readonly property string trace: (tile?.values ?? []).map(v => Math.round(v * 100)).join(" ")

    w: tile?.w ?? 0
    h: tile?.h ?? 0
    crisp: tile?.crisp ?? 1
    tone: tile?.tone ?? Tones.PAPER
    bleed: 0
    seed: 31
    onTraceChanged: redraw()

    ink: pen => {
        const list = trace === "" ? [] : trace.split(" ").map(Number);
        if (list.length < 2)
            return;
        // Beside the reading on a low card, under it on a tall one.
        const low = h < 120, x = low ? w * 0.6 : 14, wide = w - x - 14, foot = h - 13, high = low ? h - 48 : h * 0.4;
        const top = Math.max(...list) * 1.15, ceiling = top <= 25 ? 25 : top <= 50 ? 50 : top <= 75 ? 75 : 100;
        const line = [];
        for (let i = 0; i < list.length; i++)
            line.push(x + wide * i / (list.length - 1), foot - 2 - (high - 2) * Math.min(1, list[i] / ceiling));
        const area = line.concat([x + wide, foot, x, foot]);
        pen.hatch(area, -1.02, 3.6, 1.05, 0.5, 0.4);
        pen.hatch(area, -0.62, 8, 0.8, 0.3, 0.3);
        pen.part(3).edge(x, foot, x + wide, foot, 1, 0.6, 2, 1);
        pen.part(2).stroke(line, 1.9, 0.9, 0.3, 0.03);
    }
}
