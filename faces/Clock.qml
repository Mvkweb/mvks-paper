import QtQuick
import Quickshell
import qs.plugin
import "../parts"
import "../parts/Pencil.js" as Pencil

// A clock cut from paper: a disc lifted off the wall by hatching, and two
// inked hands. No second hand: the hands step once a minute, with a short
// spring, and nothing moves in between.
Sheet {
    id: root

    tip: -1.2
    readonly property real size: w
    readonly property string face: options.numbers ?? "quarters"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    readonly property int minutes: clock.date.getHours() * 60 + clock.date.getMinutes()
    readonly property string today: Qt.formatDate(clock.date, "ddd d")
    // The date goes where the hands are not: under the centre, or above it.
    readonly property bool above: {
        const off = turn => Math.abs(((turn % 360) + 360) % 360 - 180);
        const hour = off(minutes % 720 / 2), minute = off(minutes % 60 * 6);
        return Math.min(hour, minute) < 180 - Math.max(hour, minute);
    }
    onAboveChanged: Qt.callLater(dial.redraw)
    onTodayChanged: Qt.callLater(dial.redraw)
    onFaceChanged: Qt.callLater(dial.redraw)

    Drawing {
        id: dial
        w: root.size
        h: root.size
        crisp: root.crisp
        tone: root.tone
        bleed: 34
        seed: 73
        transform: Scale { xScale: root.stretchX; yScale: root.stretchY }

        material: root.material
        finish: root.finish
        // Cut with scissors: long, slightly flat facets instead of a true circle.
        sheet: pen => {
            const r = root.size / 2 - 6, out = [];
            for (let i = 0; i < 22; i++) {
                const a = i / 22 * 6.2832, k = r + pen.around(r * (root.glass ? 0.003 : 0.014));
                out.push(root.size / 2 + Math.cos(a) * k, root.size / 2 + Math.sin(a) * k);
            }
            return Pencil.curve(out.concat(out.slice(0, 2)), 7);
        }
        sketch: (pen, outline) => {
            const s = root.size, c = s / 2, r = c - 6;
            pen.part(1).shadow(outline, 32);
            pen.part(2);
            if (finish === "framed") {
                pen.trace(Pencil.circle(c, c, r - 6, -0.5, 6.4, 48), 2, 0.88, 2.2);
            } else {
                const rim = finish === "uneven" ? line => pen.wander(line, 3) : line => line;
                pen.stroke(rim(outline), 2.5, 0.92, 0.5, 0.02);
                pen.stroke(rim(Pencil.circle(c + 0.8, c + 0.8, r + 0.6, -0.5, 3.4, 26)), 1.8, 0.8, 1, 0.3);
                pen.stroke(rim(Pencil.circle(c, c, r + 1.2, 2.2, 5.1, 30)), 0.9, 0.5, 1.4, 0.2);
            }
            // A construction circle the ticks are hung on, barely there.
            pen.stroke(Pencil.circle(c, c, r * 0.9, 0.7, 6.7, 40), 0.8, 0.3, 0.8, 0.1);
            for (let i = 0; i < 60; i++) {
                const a = i * Math.PI / 30, dx = Math.cos(a), dy = Math.sin(a), hour = i % 5 === 0;
                const from = r * 0.905 + pen.around(1), to = r * (hour ? 0.82 : 0.865) + pen.around(1.4);
                pen.stroke([c + dx * from, c + dy * from, c + dx * to, c + dy * to], hour ? 2.6 : 1, hour ? 0.92 : 0.5, 0.2, 0.25);
            }
            // Rubbed shade inside the lower right rim, following the light.
            const lens = Pencil.circle(c, c, r * 0.985, -0.35, 2.3, 26)
                .concat(Pencil.circle(c - r * 0.07, c - r * 0.07, r * 0.965, 1.95, -2.3, 26));
            pen.dim(lens, -1.02, 3.2, 1.1, 0.36, 5);
            pen.dim(lens, -0.7, 7, 0.9, 0.24, 3);
        }
        ink: pen => {
            const s = root.size, c = s / 2, r = c - 6;
            pen.part(3);
            if (root.face !== "ticks") {
                const all = root.face === "hours", size = s * (all ? 0.078 : 0.115);
                for (let n = 1; n <= 12; n++) {
                    if (!all && n % 3)
                        continue;
                    const a = n * Math.PI / 6 - Math.PI / 2, d = r * (!all ? 0.66 : n > 9 ? 0.665 : 0.69);
                    const wide = n === 11 ? 0.88 : n >= 10 ? 1.1 : n === 1 ? 0.38 : 0.6;
                    pen.number(String(n), c + Math.cos(a) * d - size * wide / 2, c + Math.sin(a) * d - size / 2, size, size * 0.115);
                }
            }
            if (s >= 240)
                pen.text(root.today, c, c + r * (root.above ? -0.27 : 0.36), s * 0.058, 0.85, "center");
        }
    }

    // Degrees that only ever go forwards, so noon does not spin back.
    readonly property real minuteTurn: minutes * 6
    readonly property real hourTurn: minutes / 2

    // A hand is one still drawing that is turned, never redrawn. Its shade is
    // a second one, always thrown to the lower right.
    component Hand: Item {
        id: hand
        property real length: 100
        property real thick: 8
        property real turn: 0
        property bool shade: false
        property int seed: 1
        x: root.width / 2 + (shade ? thick * 0.55 : 0)
        y: root.height / 2 + (shade ? thick * 0.75 : 0)
        rotation: turn
        Behavior on rotation {
            enabled: root.live && !root.asleep
            NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
        }

        Drawing {
            id: blade
            w: hand.thick * 2
            h: hand.length * 1.2
            crisp: root.crisp
            tone: root.tone
            bleed: 6
            seed: hand.seed
            x: -w / 2 - bleed
            y: -hand.length - bleed
            readonly property var outline: {
                const c = w / 2, l = hand.length, t = hand.thick;
                return [c - t * 0.2, l * 1.14, c - t * 0.6, l * 0.45, c, 0, c + t * 0.6, l * 0.45, c + t * 0.2, l * 1.14];
            }
            sketch: pen => {
                if (hand.shade)
                    pen.dim(outline, 0.55, 2.8, 1.3, 0.55, 1);
            }
            ink: pen => {
                if (hand.shade)
                    return;
                const c = w / 2, l = hand.length, t = hand.thick;
                pen.fill(outline, root.tone.ink, 0.9);
                for (let i = 0; i < 3; i++)
                    pen.stroke([c + pen.around(t * 0.18), l * 1.16, c + pen.around(t * 0.6), l * 0.5, c + pen.around(t * 0.12), -l * 0.02 * pen.rnd()], t * 0.34, 0.85, 0.5, 0.12);
            }
        }
    }

    Hand { shade: true; length: root.size * 0.25; thick: root.size * 0.03; turn: root.hourTurn; seed: 3 }
    Hand { shade: true; length: root.size * 0.375; thick: root.size * 0.021; turn: root.minuteTurn; seed: 4 }
    Hand { length: root.size * 0.25; thick: root.size * 0.03; turn: root.hourTurn; seed: 5 }
    Hand { length: root.size * 0.375; thick: root.size * 0.021; turn: root.minuteTurn; seed: 6 }
    Drawing {
        w: root.size * 0.07
        h: w
        bleed: 2
        crisp: root.crisp
        tone: root.tone
        seed: 7
        x: (root.width - w) / 2 - bleed
        y: (root.height - h) / 2 - bleed
        ink: pen => pen.stroke(Pencil.circle(w / 2, h / 2, root.size * 0.009, 0, 7, 12), root.size * 0.02, 0.95, 0.2, 0)
    }
}
