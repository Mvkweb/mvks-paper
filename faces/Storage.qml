import QtQuick
import qs.plugin
import "../parts"

// Where the space goes: one drive, its largest folders told apart by the way
// they are hatched, or up to three drives.
Sheet {
    id: root

    readonly property string view: variant || "card"
    readonly property bool folders: view === "parts" || view === "list"
    readonly property bool drives: view === "drives"
    readonly property bool small: !folders && !drives && h < 100
    readonly property var parts: folders ? disk.largest(3) : []
    readonly property var disks: drives ? disk.list.slice(0, 3) : []
    readonly property string figures: folders ? disk.measured + JSON.stringify(parts.map(p => [p.name, size(p.used)]))
        : drives ? JSON.stringify(disks.map(d => [d.name, size(d.used), size(d.total)]))
        : Math.round(stats.disk * 100) + size(stats.diskUsedGb * 1073741824) + (settings.meter ?? "")
    onFiguresChanged: Qt.callLater(face.redraw)

    function size(bytes: real): string {
        return disk.format(bytes, bytes, false);
    }

    Stats {
        id: stats
        active: root.kind !== "" && !root.folders && !root.drives
    }
    DiskInfo {
        id: disk
        folders: root.folders
        drives: root.drives
    }

    Ground {
        face: root
        seed: 67
        reach: root.small ? 14 : 26
        ear: root.small ? 0 : 15
        corner: root.small ? 14 : 22
    }

    Marks {
        id: face
        face: root
        seed: 68

        // Four ways to shade, darkest first.
        function shade(pen: var, i: int, x: real, y: real, bw: real, bh: real): void {
            const box = [x, y, x + bw, y, x + bw, y + bh, x, y + bh];
            if (i === 0) {
                pen.fill(box, root.tone.ink, 0.3);
                pen.hatch(box, -1.02, 2.2, 1.5, 0.95, 0.4);
                pen.hatch(box, -0.4, 3.4, 1.2, 0.75, 0.4);
            } else if (i === 1) {
                pen.hatch(box, -1.02, 3, 1.3, 0.85, 0.4);
                pen.hatch(box, -0.4, 5.5, 1, 0.5, 0.4);
            } else if (i === 2) {
                pen.hatch(box, -1.02, 4, 1.2, 0.75, 0.4);
            } else {
                pen.hatch(box, -2.1, 7.5, 1.1, 0.5, 0.4);
            }
        }

        sketch: pen => {
            const w = root.w, h = root.h;
            if (root.folders) {
                if (!disk.measured)
                    return;
                const y = 46, bh = 15, bw = w - 36;
                let x = 18;
                root.parts.forEach((p, i) => {
                    const pw = bw * p.used / Math.max(1, disk.total), slot = p.name === "Other" ? 3 : i;
                    if (pw > 1.5) {
                        shade(pen.part(30 + i), slot, x, y, pw, bh);
                        pen.edge(x + pw, y - 1, x + pw, y + bh + 1, 1.4, 0.85, 1, 1);
                    }
                    x += pw;
                });
                pen.part(40).bar(18, y, bw, bh, 0);
                const list = root.view === "list", col = bw / 4;
                root.parts.forEach((p, i) => {
                    const sx = list ? 18 : 18 + col * i, sy = list ? 76 + i * (h - 88) / 4 : 74;
                    shade(pen.part(50 + i), p.name === "Other" ? 3 : i, sx, sy, 10, 10);
                    pen.bar(sx, sy, 10, 10, 0);
                });
                return;
            }
            if (root.drives) {
                const step = (h - 48) / Math.max(1, root.disks.length);
                root.disks.forEach((d, i) => pen.part(60 + i).bar(18, 40 + step * i + step * 0.5, w - 36, Math.min(12, step * 0.3), d.used / d.total));
                return;
            }
            if (root.small) {
                if (w > 100) {
                    const bw = w - 28, bh = h < 60 ? 6 : 9, by = h - (h < 60 ? 14 : 21);
                    if (root.settings.meter === "pills") {
                        const count = Math.max(5, Math.floor(bw / 13)), step = bw / count;
                        for (let i = 0; i < count; i++)
                            pen.part(30).bar(14 + i * step, by, step - 4, bh, i < Math.round(stats.disk * count) ? 1 : 0);
                    } else {
                        pen.part(30).bar(14, by, bw, bh, stats.disk);
                    }
                }
                return;
            }
            pen.part(30).bar(18, h - 54, w - 36, 15, stats.disk);
        }
        ink: pen => {
            const w = root.w, h = root.h;
            pen.part(10);
            if (root.small) {
                const chip = h < 60, tile = w <= 100, ready = stats.diskTotalGb > 0;
                const value = ready ? String(Math.round(stats.disk * 100)) : "-";
                pen.text(tile ? "Disk" : "Storage", tile ? 12 : 15, chip ? 23 : 25, 13, 0.85);
                const size = tile ? 28 : chip ? 17 : 25;
                const nx = tile ? 13 : w - 34 - value.length * size * 0.72;
                const nw = pen.number(value, nx, tile ? 36 : chip ? 9 : 13, size, size * 0.115);
                if (ready)
                    pen.text("%", nx + nw + 4, tile ? 63 : chip ? 26 : 37, 13, 0.75);
                return;
            }
            pen.text(root.drives ? "Drives" : "Storage", 18, 31, 16, 0.92);
            if (root.folders) {
                if (!disk.measured) {
                    pen.text("measuring…", w - 26, 31, 14, 0.7, "right");
                    return;
                }
                const list = root.view === "list", col = (w - 36) / 4;
                pen.text(list ? Math.round(100 * disk.used / disk.total) + "%"
                    : disk.format(disk.used, disk.total, true) + " of " + disk.format(disk.total, disk.total, false), w - 26, 31, 14, 0.85, "right");
                root.parts.forEach((p, i) => {
                    if (list) {
                        const y = 86 + i * (h - 88) / 4;
                        pen.text(pen.fit(p.name, 13, w - 114), 34, y, 13, 0.85);
                        pen.text(root.size(p.used), w - 18, y, 13, 0.94, "right");
                    } else {
                        pen.text(pen.fit(p.name, 13, col - 18), 33 + col * i, 84, 13, 0.82);
                        pen.text(root.size(p.used), 18 + col * i, 103, 14, 0.95);
                    }
                });
                return;
            }
            if (root.drives) {
                const step = (h - 48) / Math.max(1, root.disks.length);
                root.disks.forEach((d, i) => {
                    const y = 34 + step * i + step * 0.5;
                    pen.text(pen.fit(d.name, 13, w * 0.4), 18, y, 13, 0.9);
                    pen.text(disk.format(d.used, d.total, true) + " of " + disk.format(d.total, d.total, false), w - 18, y, 13, 0.85, "right");
                });
                return;
            }
            const total = stats.diskTotalGb, value = total > 0 ? String(Math.round(stats.disk * 100)) : "-";
            const size = 42, got = pen.number(value, 19, 42, size, size * 0.115);
            if (total > 0) {
                pen.text("%", 25 + got, 42 + size, 18, 0.8);
                const used = root.size(stats.diskUsedGb * 1073741824);
                pen.text(pen.fit(used + " of " + root.size(total * 1073741824), 14, w - 36), 18, h - 18, 14, 0.85);
            }
        }
    }
}
