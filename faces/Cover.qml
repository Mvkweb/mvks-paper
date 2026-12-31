import QtQuick
import qs.plugin
import "../parts"

// What is playing, with its cover copied out in pencil. The copy is made once
// per track by a shader and kept; a new track is scribbled in over the old.
Sheet {
    id: root

    tip: -0.9
    readonly property bool isTile: w <= 100 && h <= 100
    readonly property bool isChip: h < 60
    readonly property bool isMini: !isChip && !isTile && h < 100
    readonly property bool isCompact: !isChip && !isTile && !isMini && w < 220
    readonly property bool small: isTile || isChip || isMini
    readonly property bool strip: !small && !isCompact && h < 180
    readonly property bool caption: settings.caption !== false || !Arctic.mediaTitle
    readonly property bool controls: settings.controls !== false
    readonly property string title: Arctic.mediaTitle || "Nothing playing"
    readonly property alias hasArt: picture.hasArt
    // The picture, and the lettering beside or below it.
    readonly property int foot: (strip || small) ? 0 : (caption ? (isCompact ? 34 : 46) : 0) + (controls ? (isCompact ? 34 : 40) : 0)
    readonly property rect frame: isTile ? Qt.rect(10, 10, w - 20, h - 20)
        : isChip ? Qt.rect(8, 8, h - 16, h - 16)
        : isMini ? Qt.rect(12, 12, Math.min(h - 24, 52), Math.min(h - 24, 52))
        : strip ? Qt.rect(14, 14, Math.min(h - 28, w - 200), h - 28)
        : isCompact ? Qt.rect(14, 14, w - 28, Math.max(40, h - 28 - foot))
        : Qt.rect(16, 16, w - 32, h - 32 - foot)
    readonly property string figures: [title, Arctic.mediaArtist, Arctic.mediaPlaying, caption, controls, hasArt].join("|")
    onFiguresChanged: Qt.callLater(words.redraw)

    // Middle of the three buttons, and how far apart they are.
    readonly property real playX: isMini || isChip ? w - (isChip ? 22 : 24)
        : strip ? frame.x + frame.width + 74 : w / 2
    readonly property real playY: isMini || isChip ? h / 2
        : strip ? h - 30 : isCompact ? h - 22 : h - 28
    readonly property int gap: isCompact ? 36 : 46

    Ground {
        face: root
        seed: 83
        reach: root.small ? 14 : 26
        ear: 0
        corner: root.small ? 14 : 22
    }

    CoverSketch {
        id: picture
        face: root
        frame: root.frame
    }

    Marks {
        id: words
        face: root
        seed: 84

        sketch: pen => {
            const f = root.frame, x2 = f.x + f.width, y2 = f.y + f.height;
            pen.part(1).edge(f.x, f.y, x2, f.y, 1.5, 0.8, 4, 2);
            pen.edge(x2, f.y, x2, y2, 1.7, 0.85, 4, 2);
            pen.edge(x2, y2, f.x, y2, 1.7, 0.85, 4, 2);
            pen.edge(f.x, y2, f.x, f.y, 1.5, 0.8, 4, 2);
            if (root.hasArt)
                return;
            // No picture: a pair of notes on an empty, shaded page.
            pen.hatch([f.x + 5, f.y + 5, x2 - 5, f.y + 5, x2 - 5, y2 - 5, f.x + 5, y2 - 5], -1.02, 8, 1, 0.24, 7);
            const s = Math.min(f.width, f.height) * 0.2, cx = f.x + f.width / 2, cy = f.y + f.height / 2;
            for (const dx of [-0.8, 0.8]) {
                const nx = cx + dx * s, ny = cy + s * 0.9 - dx * s * 0.15;
                pen.stroke([nx - s * 0.24, ny, nx, ny - s * 0.12, nx + s * 0.2, ny - s * 0.02], s * 0.42, 0.92, 0.2, 0.2);
                pen.stroke([nx + s * 0.24, ny, nx + s * 0.26, ny - s * 1.7], 2.6, 0.92, 0.3, 0.05);
            }
            pen.stroke([cx - s * 0.55, cy - s * 0.68, cx + s * 1.08, cy - s * 0.94], s * 0.24, 0.92, 0.2, 0.04);
        }
        ink: pen => {
            const w = root.w, h = root.h, f = root.frame;
            if (root.isTile)
                return;
            pen.part(3);
            if (root.isMini || root.isChip) {
                const x = f.x + f.width + 10, rightPad = root.controls ? (root.isChip ? 40 : 44) : 14;
                const room = Math.max(24, w - x - rightPad);
                if (root.isChip) {
                    pen.text(pen.fit(root.title, 14, room), x, h / 2 + 5, 14, 0.94);
                } else {
                    const y = Arctic.mediaArtist ? h / 2 - 2 : h / 2 + 5;
                    pen.text(pen.fit(root.title, 14, room), x, y, 14, 0.95);
                    if (Arctic.mediaArtist)
                        pen.text(pen.fit(Arctic.mediaArtist, 12, room), x, y + 16, 12, 0.74);
                }
                if (root.controls) {
                    const px = root.playX, py = root.playY, pr = root.isChip ? 11 : 13;
                    pen.part(5).stroke(root.ring(px, py, pr), 1.7, 0.9, 0.6, 0.1);
                    if (Arctic.mediaPlaying) {
                        pen.stroke([px - 3, py - 5, px - 3.2, py + 5], 2.8, 0.94, 0.2, 0.06);
                        pen.stroke([px + 3.2, py - 5, px + 3, py + 5], 2.8, 0.94, 0.2, 0.06);
                    } else {
                        const t = [px - 3, py - 5, px + 5.5, py, px - 3, py + 5];
                        pen.fill(t, root.tone.ink, 0.9);
                        pen.edge(t[0], t[1], t[2], t[3], 1.2, 0.9, 1, 1);
                        pen.edge(t[2], t[3], t[4], t[5], 1.2, 0.9, 1, 1);
                    }
                }
                return;
            }
            if (root.caption) {
                const fsz = root.isCompact ? 14 : 17, asz = root.isCompact ? 12 : 14;
                const x = root.strip ? f.x + f.width + 16 : (root.isCompact ? 14 : 18);
                const room = w - x - (root.isCompact ? 14 : 16);
                const y = root.strip ? 34 : f.y + f.height + (root.isCompact ? 18 : 24);
                pen.text(pen.fit(root.title, fsz, room), x, y, fsz, 0.95);
                if (!root.isCompact || Arctic.mediaArtist)
                    pen.text(pen.fit(Arctic.mediaArtist, asz, room), x, y + (root.isCompact ? 14 : 19), asz, 0.76);
            }
            if (!root.controls)
                return;
            const x = root.playX, y = root.playY, g = root.gap, pr = root.isCompact ? 12 : 15;
            pen.part(5);
            for (const side of [-1, 1]) {
                const cx = x + side * g, s = root.isCompact ? 5 : 6.5;
                const t = [cx - side * s, y - s, cx + side * (s * 0.65), y, cx - side * s, y + s];
                pen.fill(t, root.tone.ink, 0.88);
                pen.edge(t[0], t[1], t[2], t[3], 1.4, 0.9, 1, 1);
                pen.edge(t[2], t[3], t[4], t[5], 1.4, 0.9, 1, 1);
                pen.stroke([cx + side * s, y - s, cx + side * (s + 0.4), y + s], 2.2, 0.92, 0.2, 0.1);
            }
            pen.stroke(root.ring(x, y, pr), 1.9, 0.9, 0.7, 0.1);
            if (Arctic.mediaPlaying) {
                pen.stroke([x - 3.8, y - 6, x - 4, y + 6], 3.2, 0.94, 0.2, 0.06);
                pen.stroke([x + 4, y - 6, x + 3.8, y + 6], 3.2, 0.94, 0.2, 0.06);
            } else {
                const t = [x - 3.5, y - 6.5, x + 7, y, x - 3.5, y + 6.5];
                pen.fill(t, root.tone.ink, 0.9);
                pen.edge(t[0], t[1], t[2], t[3], 1.4, 0.9, 1, 1);
                pen.edge(t[2], t[3], t[4], t[5], 1.4, 0.9, 1, 1);
            }
        }
    }

    function ring(x: real, y: real, r: real): var {
        const out = [];
        for (let i = 0; i <= 18; i++)
            out.push(x + Math.cos(i * 0.37 - 1) * r, y + Math.sin(i * 0.37 - 1) * r);
        return out;
    }

    component Press: MouseArea {
        property real spot: 0
        x: (root.playX + spot) * root.stretchX - 18
        y: root.playY * root.stretchY - 18
        width: 36
        height: 36
        visible: root.controls
        enabled: root.live
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
    }
    Press {
        spot: -root.gap
        visible: root.controls && !root.small
        Accessible.name: "Previous"
        onClicked: Arctic.mediaPrevious()
    }
    Press {
        visible: root.controls && !root.isTile
        Accessible.name: Arctic.mediaPlaying ? "Pause" : "Play"
        onClicked: Arctic.mediaToggle()
    }
    Press {
        spot: root.gap
        visible: root.controls && !root.small
        Accessible.name: "Next"
        onClicked: Arctic.mediaNext()
    }
    MouseArea {
        anchors.fill: parent
        visible: root.isTile
        enabled: root.live
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: Arctic.mediaPlaying ? "Pause" : "Play"
        onClicked: Arctic.mediaToggle()
    }
}
