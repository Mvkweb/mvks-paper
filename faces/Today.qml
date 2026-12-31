import QtQuick
import Quickshell
import qs.plugin
import "../parts"
import "../parts/Pencil.js" as Pencil

// Today, off a tear-off block: one big number, a strip of the month, or the
// week with the days gone by struck out.
Sheet {
    id: root

    tip: 1
    SystemClock {
        id: clock
        precision: SystemClock.Hours
    }
    readonly property date now: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
    readonly property string figures: now.toDateString() + settings.bar
    onFiguresChanged: Qt.callLater(face.redraw)
    readonly property bool isTile: w <= 100 && h <= 100
    readonly property bool isChip: h < 60
    readonly property bool isMini: !isChip && !isTile && h < 100
    readonly property bool small: isTile || isChip || isMini
    readonly property bool strip: !small && w >= 300 && h < 140
    readonly property bool week: !small && w >= 300 && !strip
    readonly property int days: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()

    Ground {
        face: root
        seed: 31
        reach: root.small ? 14 : 26
        ear: root.strip || root.small ? 0 : 15
        corner: root.small ? 14 : 22
        marks: pen => {
            if (root.glass || root.week || root.small)
                return;
            // The rest of the block, showing below.
            pen.edge(6, root.h + 3.4, root.w + 3, root.h + 4.2, 1.2, 0.8, 2, 2);
            pen.edge(9, root.h + 6.4, root.w + 5, root.h + 7.4, 1, 0.6, 2, 1);
        }
    }

    Marks {
        id: face
        face: root
        seed: 32

        // One tick per day: the ones gone are pressed, today is a tall one.
        function month(pen: var, x: real, y: real, wide: real, high: real): void {
            const today = root.now.getDate(), step = wide / (root.days - 1);
            pen.part(20).edge(x - 2, y + high, x + wide + 2, y + high, 1.1, 0.6, 2, 1);
            for (let d = 1; d <= root.days; d++) {
                const cx = x + step * (d - 1), tall = d === today ? high * 1.7 : high * 0.72;
                pen.part(100 + d).stroke([cx + 0.8, y + high - tall, cx - 0.6, y + high - 1], d === today ? 3 : 1.5, d <= today ? 0.92 : 0.3, 0.3, 0.15);
            }
        }

        ink: pen => {
            const w = root.w, h = root.h, day = root.now.getDate(), bar = root.settings.bar !== false;
            pen.part(5);
            if (root.isChip) {
                pen.text(Qt.formatDate(root.now, "ddd"), 16, h / 2 + 6, 15, 0.78);
                pen.text(Qt.formatDate(root.now, "MMM d"), w - 16, h / 2 + 6, 17, 0.95, "right");
                return;
            }
            if (root.isTile) {
                pen.text(Qt.formatDate(root.now, "ddd"), w / 2, 21, 12, 0.8, "center");
                const dstr = String(day), sz = 29, est = dstr.length * sz * 0.62;
                pen.number(dstr, Math.max(10, (w - est) / 2), bar ? 25 : 30, sz, sz * 0.115);
                if (bar)
                    pen.bar(12, h - 14, w - 24, 5, day / root.days);
                return;
            }
            if (root.isMini) {
                const sz = 36, got = pen.number(String(day), 14, bar ? 12 : (h - sz) / 2, sz, sz * 0.115);
                const x = 14 + got + 14;
                pen.text(pen.fit(Qt.formatDate(root.now, "dddd"), 16, w - x - 12), x, bar ? 30 : h / 2 - 2, 16, 0.95);
                pen.text(pen.fit(Qt.formatDate(root.now, "MMM yyyy"), 13, w - x - 12), x, bar ? 48 : h / 2 + 16, 13, 0.75);
                if (bar)
                    month(pen, 14, h - 19, w - 28, 7);
                return;
            }
            if (root.week) {
                const monday = new Date(root.now.getFullYear(), root.now.getMonth(), day - (root.now.getDay() + 6) % 7);
                const thursday = new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + 3);
                const first = new Date(thursday.getFullYear(), 0, 1);
                pen.text(Qt.formatDate(root.now, "MMMM"), 18, 33, 18, 0.95);
                pen.text("week " + (1 + Math.floor((thursday - first) / 604800000 + 0.02)), w - 30, 32, 14, 0.75, "right");
                const col = (w - 28) / 7, foot = bar ? 40 : 16, y = 52 + (h - 52 - foot) / 2;
                for (let i = 0; i < 7; i++) {
                    const d = new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + i), cx = 14 + col * (i + 0.5);
                    const past = d < root.now, current = d.getTime() === root.now.getTime();
                    pen.text(["M", "T", "W", "T", "F", "S", "S"][i], cx, y - 8, 13, i > 4 ? 0.5 : 0.7, "center");
                    pen.text(String(d.getDate()), cx, y + 17, current ? 21 : 18, past ? 0.62 : 0.95, "center");
                    pen.part(60 + i);
                    if (past)
                        pen.stroke([cx - 11, y + 16, cx, y + 10.5, cx + 12, y + 4.5], 1.3, 0.5, 0.8, 0.35);
                    if (current) {
                        const loop = Pencil.circle(0, 0, 16, -2.1, 6.9, 20).map((v, k) => k % 2 ? y + 10 + v * 0.86 : cx + v * 1.14);
                        pen.stroke(loop, 2.2, 0.95, 0.9, 0.12);
                        pen.stroke(loop.map((v, k) => v + (k % 2 ? 0.8 : 1.6)), 1.1, 0.6, 1.4, 0.3);
                    }
                }
                if (bar)
                    month(pen, 20, h - 31, w - 40, 12);
                return;
            }
            const size = Math.min(root.strip ? h * 0.56 : h * 0.37, 110);
            if (root.strip) {
                const got = pen.number(String(day), 20, (h - size) / 2, size, size * 0.115), x = 20 + got + 24;
                pen.text(pen.fit(Qt.formatDate(root.now, "dddd"), 24, w - x - 16), x, bar ? h * 0.36 : h * 0.48, 24, 0.95);
                pen.text(pen.fit(Qt.formatDate(root.now, "MMMM yyyy"), 16, w - x - 16), x, bar ? h * 0.36 + 23 : h * 0.48 + 24, 16, 0.78);
                if (bar)
                    month(pen, x + 2, h - 32, w - x - 24, 12);
                return;
            }
            pen.text(pen.fit(Qt.formatDate(root.now, "dddd"), 18, w - 48), 18, 33, 18, 0.95);
            pen.number(String(day), 20, (26 + h - (bar ? 52 : 32)) / 2 - size / 2 + 6, size, size * 0.115);
            pen.text(Qt.formatDate(root.now, "MMMM"), 18, h - (bar ? 38 : 18), 16, 0.8);
            if (bar)
                month(pen, 20, h - 27, w - 40, 11);
        }
    }
}
