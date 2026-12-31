import QtQuick
import Quickshell
import qs.plugin
import "../parts"
import "../parts/Pencil.js" as Pencil

// The Earth on a sheet, rising from the edge of a wide one, or as a globe on
// its stand when it has no card.
Sheet {
    id: root

    readonly property bool stand: variant === "clear"
    readonly property bool isTile: !stand && w <= 100 && h <= 100
    readonly property bool isChip: !stand && h < 60
    readonly property bool isMini: !stand && !isChip && !isTile && h < 100 && w < 240
    readonly property bool isSlim: !stand && !isChip && !isTile && h < 100 && w >= 240
    readonly property bool small: isTile || isChip || isMini || isSlim
    readonly property bool wide: !stand && !small && w > h * 1.35
    tip: stand ? 0 : 0.6

    readonly property real size: Math.min(w, h)
    readonly property real r: stand ? size * 0.365
        : isTile ? size * 0.37
        : isChip ? Math.min(h * 0.34, 16)
        : isMini ? Math.min(h * 0.52, 40)
        : isSlim ? Math.min(h * 0.72, 56)
        : wide ? Math.min(h * 0.72, w * 0.34)
        : Math.min(w * 0.38, h * 0.355)
    readonly property point middle: stand ? Qt.point(w * 0.49, h / 2 - size * 0.075)
        : isTile ? Qt.point(w / 2, h / 2)
        : isChip ? Qt.point(26, h / 2)
        : isMini ? Qt.point(w - 28, h * 0.56)
        : isSlim ? Qt.point(w - 52, h * 0.56)
        : wide ? Qt.point(w * 0.72, h * 0.6)
        : Qt.point(w / 2, h * 0.43)

    Forecast { id: sky }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    function minutes(time: string): int {
        const p = time.split(":");
        return p.length === 2 ? Number(p[0]) * 60 + Number(p[1]) : -1;
    }
    readonly property string now: Qt.formatTime(clock.date, "HH:mm")
    readonly property int rise: minutes(sky.sunrise)
    readonly property int down: minutes(sky.sunset)
    readonly property bool known: sky.ready && rise >= 0 && down > rise
    readonly property real gone: known ? Math.max(0, Math.min(1, (minutes(now) - rise) / (down - rise))) : 0

    readonly property string figures: [now, sky.city, sky.sunrise, sky.sunset, r].join("|")
    onFiguresChanged: Qt.callLater(words.redraw)

    Loader {
        active: !root.stand
        sourceComponent: Ground {
            face: root
            seed: 151
            reach: root.small ? 14 : 26
            ear: root.small ? 0 : 15
            corner: root.small ? 14 : 22
        }
    }

    // The stand: a foot, a stem, and the arc the globe hangs in.
    Loader {
        active: root.stand
        sourceComponent: Item {
            component Piece: Drawing {
                w: root.w
                h: root.h
                crisp: root.crisp
                tone: root.tone
                bleed: 26
                transform: Scale { xScale: root.stretchX; yScale: root.stretchY }
            }
            readonly property real cx: root.middle.x
            readonly property real cy: root.middle.y
            id: rack
            Piece {
                seed: 152
                sheet: () => {
                    const s = root.size, y = root.h / 2 + s * 0.425, x = rack.cx + s * 0.02, a = s * 0.2, out = [];
                    // A turned foot, seen a little from above.
                    out.push(x - s * 0.022, y - s * 0.13, x + s * 0.022, y - s * 0.13, x + s * 0.03, y - s * 0.06, x + s * 0.075, y - s * 0.028);
                    out.push(...Pencil.circle(0, 0, 1, -0.7, 4.54, 24).map((v, i) => i % 2 ? y + v * s * 0.042 : x + v * a));
                    out.push(x - s * 0.075, y - s * 0.028, x - s * 0.03, y - s * 0.06);
                    return out;
                }
                sketch: (pen, outline) => {
                    const s = root.size, y = root.h / 2 + s * 0.425, x = rack.cx + s * 0.02, a = s * 0.2;
                    const oval = (k, dy, from, turn) => Pencil.circle(0, 0, 1, from, turn, 26).map((v, i) => i % 2 ? y + dy + v * s * 0.042 * k : x + v * a * k);
                    pen.part(1).shadow(outline, 22);
                    pen.part(2).stroke(outline.concat(outline.slice(0, 2)), 2.2, 0.92, 0.4, 0.02);
                    pen.stroke(oval(0.93, -s * 0.013, 0.1, 2.95), 1.1, 0.6, 0.6, 0.2);
                    pen.stroke(oval(0.42, -s * 0.012, 0.2, 2.7), 1.2, 0.6, 0.4, 0.2);
                    pen.dim([x + a * 0.1, y - s * 0.02, x + a * 0.92, y - s * 0.012, x + a * 0.8, y + s * 0.024, x, y + s * 0.036], -1.02, 3, 1.1, 0.6, 1.5);
                    pen.dim([x + s * 0.003, y - s * 0.13, x + s * 0.022, y - s * 0.13, x + s * 0.03, y - s * 0.06, x + s * 0.06, y - s * 0.03, x + s * 0.01, y - s * 0.03], -1.02, 2.4, 1.1, 0.7, 0.5);
                }
            }
            Piece {
                seed: 153
                sheet: () => Pencil.circle(rack.cx, rack.cy, root.r * 1.15, -1.5708 + 0.3, 3.1416, 40)
                    .concat(Pencil.circle(rack.cx, rack.cy, root.r * 1.065, 1.5708 + 0.3, -3.1416, 40))
                sketch: (pen, outline) => {
                    const r = root.r, a = -1.5708 + 0.3;
                    pen.part(1).shadow(outline, 16);
                    pen.part(2).stroke(outline.concat(outline.slice(0, 2)), 1.8, 0.92, 0.3, 0.02);
                    // Marked off in degrees, as a real one is.
                    for (let i = 1; i < 36; i++) {
                        const t = a + 3.1416 * i / 36, k = i % 3 ? 1.115 : 1.09;
                        pen.stroke([rack.cx + Math.cos(t) * r * 1.145, rack.cy + Math.sin(t) * r * 1.145, rack.cx + Math.cos(t) * r * k, rack.cy + Math.sin(t) * r * k], i % 3 ? 0.8 : 1.2, 0.7, 0.1, 0.2);
                    }
                    // The pins it turns on.
                    for (const t of [a, a + 3.1416])
                        pen.stroke([rack.cx + Math.cos(t) * r * 1.19, rack.cy + Math.sin(t) * r * 1.19, rack.cx + Math.cos(t) * r, rack.cy + Math.sin(t) * r], root.size * 0.022, 0.95, 0.1, 0.05);
                }
            }
            Piece {
                seed: 154
                material: root.material
                sheet: () => Pencil.circle(rack.cx, rack.cy, root.r, 0, 6.2832, 48)
                sketch: (pen, outline) => pen.part(1).shadow(outline, 18)
            }
        }
    }

    Earth {
        face: root
        x: 3
        y: 3
        width: root.w - 6
        height: root.h - 6
        middle: Qt.point(root.middle.x - 3, root.middle.y - 3)
        radius: root.r
        roll: root.stand || !root.wide ? -0.3 : -0.2
        transform: Scale { xScale: root.stretchX; yScale: root.stretchY }
    }

    // The rim, gone over the way a circle is drawn freehand.
    Marks {
        face: root
        seed: 155
        readonly property real r: root.r
        onRChanged: redraw()
        sketch: pen => {
            const x = root.middle.x, y = root.middle.y;
            pen.stroke(Pencil.circle(x, y, r, -0.9, 6.5, 50), 1.9, 0.9, 0.7, 0.06);
            pen.stroke(Pencil.circle(x + 0.8, y + 0.8, r + 0.5, -0.6, 3.3, 30), 1.9, 0.8, 0.9, 0.3);
            pen.stroke(Pencil.circle(x, y, r + 1.1, 2.4, 4.2, 34), 0.8, 0.45, 1.3, 0.2);
        }
    }

    Marks {
        id: words
        face: root
        seed: 156
        ink: pen => {
            const w = root.w, h = root.h, city = sky.city || "Earth";
            if (root.stand || root.isTile)
                return;
            if (root.isChip) {
                pen.text(root.now, w - 14, h / 2 + 6, 15, 0.92, "right");
                pen.text(pen.fit(city, 14, w - 102), 50, h / 2 + 6, 14, 0.8);
                return;
            }
            const at = root.minutes(root.now), night = at < root.rise || at >= root.down;
            const phase = !root.known ? root.now : night ? "Night" : "Day";
            if (root.isMini) {
                const room = Math.max(40, w - 76);
                pen.text(pen.fit(city, 13, room), 14, 24, 13, 0.75);
                pen.text(phase, 14, 52, 23, 0.95);
                if (root.known)
                    pen.text(root.now, 14, h - 11, 13, 0.78);
                return;
            }
            if (root.isSlim) {
                const room = Math.max(80, root.middle.x - root.r - 24);
                pen.text(pen.fit(city, 13, room), 16, 22, 13, 0.75);
                pen.text(phase, 16, 48, 22, 0.95);
                if (root.known) {
                    pen.text(sky.sunrise + " - " + sky.sunset, 16 + Math.min(72, room * 0.42), 46, 13, 0.78);
                    pen.bar(16, h - 16, Math.min(132, room), 6, root.gone);
                }
                return;
            }
            if (!root.wide) {
                const fsize = w < 220 ? 14 : 17;
                pen.text(root.now, w - 14, h - 15, fsize, 0.92, "right");
                pen.text(pen.fit(city, fsize, w - (w < 220 ? 74 : 100)), 14, h - 15, fsize, 0.75);
                return;
            }
            const room = root.middle.x - root.r - 30;
            pen.text(pen.fit(city, 17, room), 18, 33, 17, 0.75);
            pen.text(phase, 18, h - 66, 34, 0.96);
            if (!root.known)
                return;
            pen.bar(19, h - 51, Math.min(112, room), 8, root.gone);
            pen.text(sky.sunrise, 18, h - 19, 15, 0.8);
            pen.text(sky.sunset, 19 + Math.min(112, room), h - 19, 15, 0.8, "right");
        }
    }
}
