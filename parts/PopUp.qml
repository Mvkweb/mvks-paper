import QtQuick
import "Pencil.js" as Pencil

// Words that stand up from the page: cut out thick, shaded down their sides,
// throwing a shadow, with the lines around them lying flat into the distance.
// It is all one perspective drawn by the pencil, so there is no 3D scene and
// nothing to keep in memory but two still pictures. New words fold up from
// the page like a pop-up card.
Item {
    id: root

    required property Sheet face
    // Where the words may go.
    property rect area: Qt.rect(20, 40, face.w - 40, face.h - 60)
    property string text: ""
    property string before: ""
    property string after: ""
    property int most: 2
    property real largest: 58
    property int seed: 160
    // No sheet underneath: every line brings its own bit of paper.
    property bool bare: false
    onBareChanged: take()
    // The point everything runs away to: above the sheet, in the middle.
    readonly property point far: Qt.point(area.x + area.width / 2, area.y - face.h * 0.55)

    transform: Scale { xScale: root.face.stretchX; yScale: root.face.stretchY }

    // What is on the page now. It changes while the old words lie down.
    property var shown: ({ text: "", before: "", after: "" })
    readonly property string figures: [text, before, after].join("\n")
    onFiguresChanged: Qt.callLater(turnTo)
    Component.onCompleted: take()

    function take(): void {
        shown = { text, before, after };
        flat.redraw();
        up.redraw();
    }
    function turnTo(): void {
        if (shown.text === text && shown.before === before && shown.after === after)
            return;
        if (face.live && !face.asleep && !face.entering && shown.text !== text)
            change.restart();
        else
            take();
    }

    SequentialAnimation {
        id: change
        onStopped: up.fold = 0
        NumberAnimation { target: up; property: "fold"; to: 88; duration: 130; easing.type: Easing.InQuad }
        ScriptAction { script: root.take() }
        // Two frames for the new drawing to be there.
        PauseAnimation { duration: 34 }
        NumberAnimation { target: up; property: "fold"; to: 0; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
    }

    // The largest lettering that fits: rows, their size and their baselines.
    function layout(pen: var): var {
        const words = shown.text.trim(), room = area.width - 14;
        const top = area.y + (shown.before ? 26 : 4), bottom = area.y + area.height - (shown.after ? 32 : 8);
        let size = Math.min(largest, bottom - top), rows = [];
        for (; size > 15; size -= 1.5) {
            const n = Math.max(1, Math.min(most, Math.floor((bottom - top) / (size * 1.22))));
            rows = pen.wrap(words, size, room, n);
            const whole = rows.join("").replace(/\s/g, "") === words.replace(/\s/g, "");
            if (whole && words.split(/\s+/).every(p => pen.ctx.measureText(p).width <= room))
                break;
        }
        // Rows of about the same length instead of one word left over.
        for (let tight = room; rows.length > 1 && tight > room * 0.5; tight -= 8) {
            const even = pen.wrap(words, size, tight, rows.length);
            if (even.join(" ") !== rows.join(" ") || words.split(/\s+/).some(p => pen.ctx.measureText(p).width > tight))
                break;
            rows = even;
        }
        const step = size * 1.22, first = (top + bottom) / 2 - rows.length * step / 2 + size * 0.98;
        return { size, rows: rows.map((text, i) => ({ text, y: first + step * i })) };
    }

    // A line lying on the page, letter by letter towards the far point.
    function lay(pen: var, value: string, y: real, size: real, alpha: real): void {
        const c = pen.ctx, deep = area.y + area.height - far.y, s = (y - far.y) / deep;
        const line = pen.fit(value, size, (area.width - 10) / Math.max(0.6, s));
        // Joined scripts have to stay in one piece.
        const parts = /[\u0300-\u036f\u0590-\u08ff\u0900-\u0dff\u0e00-\u0eff]/.test(line) ? [line] : Array.from(line);
        const long = c.measureText(line).width;
        let at = "";
        for (const p of parts) {
            const own = c.measureText(p).width, x = far.x + (c.measureText(at).width + own / 2 - long / 2) * s;
            c.save();
            c.transform(s, 0, (x - far.x) / deep, (y - far.y) / deep, x, y);
            pen.text(p, 0, 0, size, alpha, "center");
            c.restore();
            at += p;
        }
    }

    Marks {
        id: flat
        face: root.face
        transform: []
        seed: root.seed
        ink: pen => {
            const c = pen.ctx, a = root.area, plan = root.layout(pen);
            // Shadows, thrown towards us and to the right.
            c.fillStyle = pen.tone.shade;
            c.textAlign = "center";
            c.textBaseline = "alphabetic";
            c.font = plan.size + 'px "Mansalva"';
            for (const row of plan.rows)
                for (let i = 0; i < 5; i++) {
                    c.save();
                    c.transform(1, 0, -0.62 - i * 0.012, -0.36 - i * 0.012, root.far.x + 1, row.y + 1);
                    c.globalAlpha = pen.tone.cast;
                    c.fillText(row.text, 0, 0);
                    c.restore();
                }
            pen.cutout(root.bare, ink => {
                if (root.shown.before)
                    root.lay(pen, root.shown.before, a.y + 14, 29, ink(0.55));
                if (root.shown.after)
                    root.lay(pen, root.shown.after, a.y + a.height - 1, 20, ink(0.6));
            });
        }
    }

    Marks {
        id: up
        property real fold: 0
        property real foot: root.area.y + root.area.height
        face: root.face
        bleed: 12
        seed: root.seed + 1
        visible: fold < 87
        transform: Rotation {
            origin.x: root.far.x + up.bleed
            origin.y: up.foot + up.bleed
            axis: Qt.vector3d(1, 0, 0)
            angle: up.fold
        }
        ink: pen => {
            const c = pen.ctx, plan = root.layout(pen), size = plan.size;
            foot = plan.rows.length ? plan.rows[plan.rows.length - 1].y : foot;
            c.textAlign = "center";
            c.textBaseline = "alphabetic";
            c.lineJoin = "round";
            // The rows behind come first, each standing in front of the last.
            for (const row of plan.rows) {
                const away = row.y - root.far.y, deep = Math.min(0.2, size * (size < 34 ? 0.24 : 0.34) / away);
                const steps = Math.ceil(away * deep / 0.8);
                c.font = size + 'px "Mansalva"';
                const at = k => {
                    c.save();
                    c.translate(root.far.x, root.far.y);
                    c.scale(1 - deep * k, 1 - deep * k);
                    c.translate(0, away);
                };
                // The sides: the same letters again and again into the depth.
                for (let i = steps; i > 0; i--) {
                    const k = i / steps;
                    at(k);
                    c.fillStyle = c.strokeStyle = i === steps ? pen.tone.rim : pen.tone.sides[i % 3 ? 0 : 1];
                    c.lineWidth = Math.min(i === steps ? 3.4 : 2, size * 0.05);
                    if (root.bare && i === steps) {
                        c.strokeStyle = pen.tone.sheet;
                        c.lineWidth = 9;
                    }
                    c.strokeText(row.text, 0, 0);
                    c.fillText(row.text, 0, 0);
                    c.restore();
                }
                // The front, bare paper with an inked edge.
                at(0);
                c.strokeStyle = pen.tone.rim;
                c.lineWidth = Math.max(1.7, size * 0.07);
                c.strokeText(row.text, 0, 0);
                const face = c.createLinearGradient(0, -size * 0.8, 0, size * 0.1);
                face.addColorStop(0, pen.tone.front[0]);
                face.addColorStop(1, pen.tone.front[1]);
                c.fillStyle = face;
                c.fillText(row.text, 0, 0);
                c.restore();
            }
        }
    }
}
