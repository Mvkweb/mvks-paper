import QtQuick
import qs.plugin
import "../parts"

// CPU, GPU, RAM and storage use on a loose sheet: an inked reading, a
// pencilled history line with hatching below it, and a hatched bar. One
// drawing covers every size, and it is redrawn only when a figure on it changes.
Sheet {
    id: root

    // The counters only run while something asks for them.
    Stats {
        id: stats
        active: root.kind !== ""
        system: !root.gpu
        gpu: root.gpu
    }
    readonly property bool gpu: kind === "gpu"
    readonly property bool ram: kind === "ram"
    readonly property bool disk: kind === "disk"
    readonly property bool ready: gpu ? stats.gpuReady : ram ? stats.memTotalGb > 0 : disk ? stats.diskTotalGb > 0 : true
    readonly property int percent: Math.round(100 * (gpu ? stats.gpuSteady : ram ? stats.mem : disk ? stats.disk : stats.cpuSteady))
    readonly property int degrees: gpu ? Math.round(stats.gpuTemp) : ram || disk ? 0 : Math.round(stats.cpuTemp)
    readonly property int watts: gpu ? Math.round(stats.gpuPower) : 0
    readonly property var history: gpu ? stats.gpuHistory : ram ? stats.memHistory : disk ? [] : stats.cpuHistory
    // The line of figures under the graph: video memory, or what RAM is used.
    readonly property bool memory: gpu && settings.vram !== false && stats.gpuVramTotalGb > 0 || ram && ready
    readonly property real memoryLevel: gpu ? stats.gpuVram : stats.mem
    readonly property string memoryText: gpu
        ? stats.gpuVramUsedGb.toFixed(1) + " / " + stats.gpuVramTotalGb.toFixed(1) + " GiB"
        : stats.memUsedGb.toFixed(1) + " / " + stats.memTotalGb.toFixed(1) + " GiB"
    readonly property string name: gpu ? stats.gpuName || "GPU" : ram ? "RAM" : disk ? "Storage" : "CPU"
    readonly property string shortName: gpu ? "GPU" : disk ? "Disk" : name

    readonly property bool small: h < 100
    readonly property bool wide: !small && w >= 360
    readonly property string figures: [ready, percent, degrees, watts, memory && (!small || w >= 240) ? memoryText : "", name, settings.meter ?? ""].join("|")

    // A plain list of whole percents: an unchanged graph is not drawn again.
    readonly property string trace: small ? "" : history.map(v => Math.round(v * 100)).join(" ")

    onFiguresChanged: Qt.callLater(face.redraw)
    onTraceChanged: Qt.callLater(face.redraw)

    function graph(pen: var, x: real, y: real, gw: real, gh: real): void {
        const list = trace === "" ? [] : trace.split(" ").map(Number);
        // Ruled first, faint: the floor, the side and a half-way mark.
        pen.part(20).edge(x, y + gh, x + gw, y + gh, 1.5, 0.85, 4, 2);
        pen.edge(x, y, x, y + gh, 1.3, 0.75, 4, 1);
        pen.edge(x, y + gh / 2, x + gw, y + gh / 2, 0.8, 0.22, 2, 1);
        if (list.length < 2)
            return;
        const top = Math.max(...list) * 1.2;
        const ceiling = top <= 25 ? 25 : top <= 50 ? 50 : top <= 75 ? 75 : 100;
        const line = [];
        for (let i = 0; i < list.length; i++) {
            const v = (list[Math.max(0, i - 2)] + 2 * list[Math.max(0, i - 1)] + list[i]) / 4;
            line.push(x + 1 + (gw - 2) * i / (list.length - 1), y + gh - 1 - (gh - 3) * v / ceiling);
        }
        const area = line.concat([x + gw - 1, y + gh, x + 1, y + gh]);
        pen.hatch(area, -1.02, 4, 1.1, 0.6, 0.6);
        pen.hatch(area, -0.62, 8.5, 0.9, 0.38, 0.4);
        pen.part(21).stroke(line, 2.6, 0.95, 0.35, 0.03);
        pen.stroke(line.map((v, i) => i % 2 ? v - 1.1 : v), 0.9, 0.55, 0.8, 0.08);
    }

    function level(pen: var, x: real, y: real, bw: real, bh: real, value: real): void {
        if (settings.meter !== "pills") {
            pen.bar(x, y, bw, bh, value);
            return;
        }
        const count = Math.max(5, Math.floor(bw / 13)), step = bw / count;
        for (let i = 0; i < count; i++)
            pen.bar(x + i * step, y, step - 4, bh, i < Math.round(value * count) ? 1 : 0);
    }

    Ground {
        face: root
        reach: root.small ? 14 : 26
        ear: root.small ? 0 : 15
        corner: root.small ? 14 : 22
        seed: root.gpu ? 41 : root.ram ? 53 : root.disk ? 67 : 17
    }

    Marks {
        id: face
        face: root
        seed: root.gpu ? 41 : root.ram ? 53 : root.disk ? 67 : 17

        sketch: pen => {
            const w = root.w, h = root.h;
            if (root.small) {
                if (w > 100)
                    root.level(pen.part(30), 14, h - (h < 60 ? 14 : 21), w - 28, h < 60 ? 6 : 9, root.ready ? root.percent / 100 : 0);
                return;
            }
            if (root.wide) {
                const gx = 164, gw = w - gx - 18;
                root.graph(pen, gx, 20, gw, h - 20 - (root.memory ? 58 : 20));
                if (root.memory)
                    pen.part(31).bar(gx, h - 27, gw, 9, root.memoryLevel);
                return;
            }
            const foot = root.memory && h > 178 ? 42 : 0;
            root.graph(pen, 18, 92, w - 36, h - 110 - foot);
            if (foot)
                pen.part(31).bar(18, h - 27, w - 36, 9, root.memoryLevel);
        }
        ink: pen => {
            const w = root.w, h = root.h, value = root.ready ? String(root.percent) : "-";
            const heat = root.degrees > 0 ? root.degrees + "°C" : "";
            pen.part(10);
            if (root.small) {
                const chip = h < 60, tile = w <= 100;
                pen.text(pen.fit(root.shortName, 13, w - 24), tile ? 12 : 15, chip ? 23 : 25, 13, 0.85);
                if (!chip && w >= 240) {
                    const extra = root.gpu
                        ? [heat, root.memory ? root.memoryText : ""].filter(s => s).join("  ·  ")
                        : root.ram && root.ready ? root.memoryText : heat;
                    if (extra)
                        pen.text(pen.fit(extra, 12, w - 135), 54, 25, 12, 0.65);
                }
                const size = tile ? 28 : chip ? 17 : 25;
                const nx = tile ? 13 : w - 34 - value.length * size * 0.72;
                const nw = pen.number(value, nx, tile ? 36 : chip ? 9 : 13, size, size * 0.115);
                if (root.ready)
                    pen.text("%", nx + nw + 4, tile ? 63 : chip ? 26 : 37, 13, 0.75);
                return;
            }
            const col = root.wide ? 132 : w - 36;
            const label = pen.fit(root.name, 16, col - (root.wide || !heat ? 0 : 48));
            pen.text(label, 18, 30, 16, 0.92);
            const y = root.wide ? 46 : 40, size = root.wide ? 54 : 40;
            const nw = pen.number(value, 19, y, size, size * 0.115);
            if (root.ready)
                pen.text("%", 19 + nw + 6, y + size, root.wide ? 22 : 18, 0.8);
            if (root.wide) {
                const foot = [heat, root.watts > 0 ? root.watts + " W" : ""].filter(s => s).join("  ·  ");
                pen.text(foot, 18, h - 18, 15, 0.82);
                if (root.memory) {
                    pen.text(root.gpu ? "VRAM" : "used", 164, h - 34, 13, 0.75);
                    pen.text(root.memoryText, w - 18, h - 34, 14, 0.9, "right");
                }
                return;
            }
            pen.text(heat, w - 24, 30, 14, 0.75, "right");
            if (root.memory && h > 178) {
                pen.text(root.gpu ? "VRAM" : "used", 18, h - 34, 13, 0.75);
                pen.text(root.memoryText, w - 18, h - 34, 14, 0.9, "right");
            }
            // Average and peak sit beside the reading when there is room.
            const list = root.trace === "" ? [] : root.trace.split(" ").map(Number);
            if (w < 250 || !list.length)
                return;
            const avg = Math.round(list.reduce((a, b) => a + b, 0) / list.length);
            pen.text("avg " + avg + "%", w - 18, 57, 14, 0.8, "right");
            pen.text("peak " + Math.max(...list) + "%", w - 18, 76, 14, 0.8, "right");
        }
    }
}
