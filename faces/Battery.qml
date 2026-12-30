import QtQuick
import qs.plugin
import "../parts"
import "../parts/Pencil.js" as Pencil
import "../parts/Sky.js" as Sky

// The battery, sketched and shaded as far as it is full.
Sheet {
    id: root

    tip: 0.8
    BatteryInfo { id: battery }
    readonly property int percent: Math.round(battery.level * 100)
    readonly property bool small: h < 100
    readonly property string state: {
        if (!battery.present)
            return "No battery";
        if (battery.full)
            return "full";
        const minutes = Math.round(battery.seconds / 60), hours = Math.floor(minutes / 60);
        const time = minutes > 0 ? (hours ? hours + "h " : "") + minutes % 60 + "m" : "";
        return battery.charging ? time ? time + " to full" : "charging" : battery.discharging ? time ? time + " left" : "on battery" : "plugged in";
    }
    readonly property string watts: battery.watts >= 0.1 && (battery.charging || battery.discharging) ? battery.watts.toFixed(1) + " W" : ""
    readonly property string figures: [percent, state, watts, battery.charging, settings.meter].join("|")
    onFiguresChanged: Qt.callLater(face.redraw)

    Ground {
        face: root
        seed: 71
        reach: root.small ? 14 : 26
        ear: root.small ? 0 : 15
        corner: root.small ? 14 : 22
    }

    Marks {
        id: face
        face: root
        seed: 72

        function cell(pen: var, x: real, y: real, bw: real, bh: real): void {
            const level = battery.present ? battery.level : 0;
            if (root.settings.meter === "pills") {
                const step = (bw - 6) / 5;
                for (let i = 0; i < 5; i++)
                    if (i < Math.round(level * 5))
                        pen.bar(x + 5 + i * step, y + 5, step - 4, bh - 10, 1);
            } else if (level > 0) {
                const fill = (bw - 8) * level, box = [x + 4, y + 4, x + 4 + fill, y + 4, x + 4 + fill, y + bh - 4, x + 4, y + bh - 4];
                pen.fill(box, root.tone.ink, 0.14);
                pen.hatch(box, -1.02, 2.8, 1.3, 0.85, 1);
                pen.hatch(box, -0.5, 5, 1, 0.5, 0.8);
            }
            pen.part(41).edge(x, y, x + bw, y, 2, 0.88, 3, 2);
            pen.edge(x + bw, y, x + bw, y + bh, 2.2, 0.9, 3, 2);
            pen.edge(x + bw, y + bh, x, y + bh, 2.2, 0.9, 3, 2);
            pen.edge(x, y + bh, x, y, 2, 0.88, 3, 2);
            const cap = [x + bw + 1, y + bh * 0.3, x + bw + bh * 0.16, y + bh * 0.32, x + bw + bh * 0.16, y + bh * 0.68, x + bw + 1, y + bh * 0.7];
            pen.hatch(cap, -1.02, 2.4, 1.2, 0.8, 0.5);
            pen.stroke(cap, 1.8, 0.9, 0.3, 0.05);
        }

        sketch: pen => {
            const w = root.w, h = root.h;
            if (root.small) {
                if (w > 100)
                    pen.part(30).bar(14, h - (h < 60 ? 14 : 21), w - 28, h < 60 ? 6 : 9, battery.level);
                return;
            }
            const compact = w < 250;
            if (compact)
                cell(pen.part(30), 20, h * 0.54, w - 52, h * 0.2);
            else
                cell(pen.part(30), w * 0.46, 46, w * 0.42, h - 96);
        }
        ink: pen => {
            const w = root.w, h = root.h, value = battery.present ? String(root.percent) : "-", compact = w < 250;
            pen.part(10);
            if (root.small) {
                const chip = h < 60, tile = w <= 100, size = tile ? 28 : chip ? 17 : 25;
                pen.text(tile ? "Bat" : "Battery", tile ? 12 : 15, chip ? 23 : 25, 13, 0.85);
                const nx = tile ? 13 : w - 34 - value.length * size * 0.72;
                const nw = pen.number(value, nx, tile ? 36 : chip ? 9 : 13, size, size * 0.115);
                if (battery.present)
                    pen.text("%", nx + nw + 4, tile ? 63 : chip ? 26 : 37, 13, 0.75);
                return;
            }
            pen.text(battery.charging ? "Charging" : "Battery", 18, 31, 16, 0.92);
            pen.text(root.watts, w - 28, 31, 14, 0.75, "right");
            const size = compact ? h * 0.22 : Math.min(54, h * 0.34), y = compact ? 44 : 50;
            const nw = pen.number(value, 19, y, size, size * 0.115);
            if (battery.present)
                pen.text("%", 19 + nw + 6, y + size, 18, 0.8);
            pen.text(pen.fit(root.state, 15, w - 36), 18, h - 18, 15, 0.85);
            if (battery.charging)
                Sky.bolt(pen.part(50), compact ? w - 44 : w * 0.67, compact ? 46 : h / 2 - 22, compact ? 22 : 24);
        }
    }
}
