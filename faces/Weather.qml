import QtQuick
import qs.plugin
import "../parts"
import "../parts/Sky.js" as Sky

// The sky outside, sketched over a ridge. Redrawn when the forecast changes;
// under the pointer the sketch is gone over a few times, like a flip book.
Sheet {
    id: root

    tip: 0.6
    Forecast { id: sky }
    readonly property bool isTile: w <= 100 && h <= 100
    readonly property bool isChip: h < 60
    readonly property bool isMini: !isChip && !isTile && h < 100 && w < 240
    readonly property bool isSlim: !isChip && !isTile && h < 100 && w >= 240
    readonly property bool small: isTile || isChip || isMini || isSlim
    readonly property bool wide: !small && w >= 340 && h < 200
    readonly property bool compact: !small && w < 300 && h < 240
    readonly property var now: sky.condition
    readonly property string note: sky.ready ? "" : sky.loading ? "Getting the forecast…" : "Forecast unavailable"
    readonly property int count: Math.min(12, Math.floor((w - 32) / 52))
    readonly property var hours: sky.hours.slice(0, count)
    readonly property string figures: [note, sky.city, sky.code, sky.isDay, Math.round(sky.temp), Math.round(sky.high),
        Math.round(sky.low), sky.humidity, Math.round(sky.wind), hours.map(v => v.hour + ":" + Math.round(v.temp) + ":" + v.code).join(",")].join("|")
    onFiguresChanged: {
        Qt.callLater(words.redraw);
        Qt.callLater(scene.redraw);
    }

    function degrees(value: real): string {
        return String(Math.round(value)).replace("-", "−") + "°";
    }

    // Eight drawings in a second, then the first one again.
    property int frame: 0
    onHoveredChanged: if (hovered && !asleep) {
        frame = 1;
        flip.start();
    }
    Timer {
        id: flip
        interval: 125
        repeat: true
        onTriggered: {
            root.frame = (root.frame + 1) % 9;
            if (root.frame === 0)
                stop();
        }
    }
    onFrameChanged: scene.redraw()

    Ground {
        face: root
        seed: 97
        reach: root.small ? 14 : 26
        ear: root.compact || root.small ? 0 : 15
        corner: root.small ? 14 : 22
    }

    Drawing {
        id: scene
        visible: !root.small
        // Where the picture sits on the sheet.
        readonly property rect area: root.wide ? Qt.rect(16, 16, Math.round(root.w * 0.36), root.h - 34)
            : root.compact ? Qt.rect(root.w * 0.47, 48, root.w * 0.46, root.h * 0.36)
            : Qt.rect(root.w * 0.44, 22, root.w * 0.52, root.h - 124)
        w: area.width
        h: area.height
        bleed: 8
        x: area.x - bleed
        y: area.y - bleed
        crisp: root.crisp
        tone: root.tone
        seed: 11 + root.frame % 3
        transform: Scale { xScale: root.stretchX; yScale: root.stretchY }
        sketch: pen => {
            if (!root.note && !root.small)
                Sky.scene(pen, root.now, 0, 0, w, h, !root.compact);
        }
    }

    Marks {
        id: words
        face: root
        seed: 98

        function temperature(pen: var, x: real, y: real, size: real): real {
            const wide = pen.number(String(Math.round(sky.temp)), x, y, size, size * 0.115);
            pen.stroke([x + wide + size * 0.12, y + 2, x + wide + size * 0.2, y - 2, x + wide + size * 0.27, y + 4, x + wide + size * 0.19, y + 9, x + wide + size * 0.12, y + 3], 2, 0.9, 0.2, 0.1);
            return wide;
        }

        sketch: pen => {
            if (root.note)
                return;
            const w = root.w, h = root.h;
            if (root.isTile) {
                Sky.glyph(pen.part(200), root.now, w / 2, 27);
                return;
            }
            if (root.isChip) {
                Sky.glyph(pen.part(200), root.now, 24, h / 2);
                return;
            }
            if (root.isMini) {
                Sky.glyph(pen.part(200), root.now, 24, 24);
                return;
            }
            if (root.isSlim) {
                Sky.glyph(pen.part(200), root.now, 28, h / 2);
                return;
            }
            if (root.wide || root.compact || !root.hours.length)
                return;
            const col = (w - 32) / root.hours.length;
            pen.edge(18, h - 80, w - 18, h - 80, 1.3, 0.6, 3, 2);
            root.hours.forEach((v, i) => Sky.glyph(pen.part(200 + i), sky.describe(v.code, v.isDay), 16 + col * (i + 0.5), h - 42));
        }
        ink: pen => {
            const w = root.w, h = root.h, city = sky.city || "Weather";
            const range = "high " + root.degrees(sky.high) + "   low " + root.degrees(sky.low);
            if (root.note) {
                pen.text(root.isTile ? "-" : root.note, w / 2, h / 2 + 5, root.small ? 13 : 15, 0.85, "center");
                return;
            }
            pen.part(3);
            if (root.isTile) {
                const tStr = String(Math.round(sky.temp)), sz = 23;
                const est = tStr.length * sz * 0.64 + 8;
                temperature(pen, Math.max(10, (w - est) / 2), h - 34, sz);
                return;
            }
            if (root.isChip) {
                const tStr = root.degrees(sky.temp);
                pen.text(tStr, w - 14, h / 2 + 6, 18, 0.95, "right");
                pen.text(pen.fit(root.now.text, 14, w - 92), 44, h / 2 + 5, 14, 0.85);
                return;
            }
            if (root.isMini) {
                pen.text(pen.fit(root.now.text, 13, w - 56), 44, 28, 13, 0.85);
                temperature(pen, 15, h - 37, 26);
                pen.text(root.degrees(sky.high) + " / " + root.degrees(sky.low), w - 14, h - 14, 13, 0.75, "right");
                return;
            }
            if (root.isSlim) {
                const got = temperature(pen, 50, h / 2 - 15, 30);
                const x = 50 + got + 22, hiLo = root.degrees(sky.high) + " / " + root.degrees(sky.low);
                pen.text(hiLo, w - 16, h / 2 + 5, 14, 0.82, "right");
                const room = Math.max(40, w - x - 76);
                pen.text(pen.fit(root.now.text, 15, room), x, h / 2 - 2, 15, 0.92);
                pen.text(pen.fit(city, 13, room), x, h / 2 + 16, 13, 0.72);
                return;
            }
            if (root.wide) {
                const x = Math.round(w * 0.36) + 40, room = w - x - 16;
                pen.text(pen.fit(city, 17, room), x, 33, 17, 0.95);
                const size = Math.min(56, h * 0.36), got = temperature(pen, x + 1, 47, size);
                const side = x + got + size * 0.42, rest = w - side - 14;
                pen.text(pen.fit(root.now.text, 15, rest), side, 62, 15, 0.9);
                pen.text(pen.fit(root.degrees(sky.high) + " / " + root.degrees(sky.low), 14, rest), side, 82, 14, 0.78);
                pen.text(pen.fit(sky.humidity + "% damp  ·  wind " + Math.round(sky.wind) + " " + sky.windUnit, 14, room), x, h - 18, 14, 0.8);
                return;
            }
            pen.text(pen.fit(city, 17, root.compact ? w - 36 : w * 0.42), 18, 32, 17, 0.95);
            if (root.compact) {
                temperature(pen, 19, h - 92, 46);
                pen.text(pen.fit(root.now.text, 15, w - 34), 18, h - 18, 15, 0.88);
                return;
            }
            pen.text(pen.fit(root.now.text, 15, w * 0.42), 18, 53, 15, 0.82);
            temperature(pen, 19, 70, Math.min(64, h * 0.23));
            pen.text(pen.fit(range, 13, w * 0.44), 18, 70 + Math.min(64, h * 0.23) + 24, 13, 0.78);
            const col = (w - 32) / Math.max(1, root.hours.length);
            root.hours.forEach((v, i) => {
                pen.text(v.hour + ":00", 16 + col * (i + 0.5), h - 62, 12, 0.72, "center");
                pen.text(root.degrees(v.temp), 16 + col * (i + 0.5), h - 13, 15, 0.94, "center");
            });
        }
    }
}
