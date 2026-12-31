import QtQuick
import qs.plugin
import "../parts"
import "../parts/Pencil.js" as Pencil

// The song, written down line by line: the one being sung in full ink and
// underlined, the ones around it still in pencil. Drawn again per line, not
// per moment.
Sheet {
    id: root

    tip: 0.5
    SongLyrics {
        id: song
        active: root.live && !root.asleep
    }
    readonly property bool player: variant === "player"
    readonly property bool quote: variant === "quote"
    readonly property bool isChip: variant === "chip" || h < 60
    readonly property bool isMini: !isChip && (variant === "mini" || h < 100)
    readonly property bool isCompact: !isChip && !isMini && (variant === "compact" || w < 240)
    readonly property bool small: isChip || isMini
    readonly property bool page: !player && !quote && !isCompact && !small
    // Only the words, straight on the wallpaper.
    readonly property bool bare: page && settings.textOnly === true
    readonly property bool standing: options.words === "standing" && !small && !isCompact
    readonly property bool timed: song.status === "synced"
    readonly property string note: {
        if (!live)
            return "Looks the words up at lrclib.net, by title and artist.";
        if (!Arctic.mediaTitle)
            return "Play a song and its words appear here.";
        switch (song.status) {
        case "synced": case "plain": return "";
        case "instrumental": return "Instrumental";
        case "none": return "No lyrics for this one.";
        case "error": return "Couldn’t get the lyrics.";
        default: return "Looking for the words…";
        }
    }
    readonly property var plainLines: song.status === "plain" ? song.plain.split("\n").map(s => s.trim()).filter(s => s) : []
    readonly property int line: song.line
    readonly property string words: note || (timed ? song.lines[line]?.text || (line < 0 ? song.lines[0]?.text ?? "" : "~") : plainLines[0] ?? "")
    readonly property string figures: [words, line, Arctic.mediaTitle, Arctic.mediaArtist, Arctic.mediaPlaying, song.status, plainLines.length].join("|")
    onFiguresChanged: Qt.callLater(face.redraw)
    onBareChanged: Qt.callLater(face.redraw)
    onStandingChanged: Qt.callLater(face.redraw)
    onLineChanged: if (!standing && live && !asleep && !entering)
        next.restart()

    // The new line settles in, then all is still again.
    ParallelAnimation {
        id: next
        NumberAnimation { target: face; property: "opacity"; from: 0.25; to: 1; duration: 260 }
        NumberAnimation { target: face; property: "rise"; from: 7; to: 0; duration: 320; easing.type: Easing.OutCubic }
    }

    Loader {
        id: stage
        z: 1
        active: root.standing
        sourceComponent: PopUp {
            face: root
            bare: root.bare
            area: root.page ? Qt.rect(22, 20, root.w - 44, root.h - 40)
                : root.quote ? Qt.rect(18, 14, root.w - 36, root.h - 46)
                : Qt.rect(root.side, 40, root.w - root.side - 16, root.h - 54)
            most: root.note && root.page ? 3 : 2
            largest: root.page ? 62 : 44
            text: root.words === "~" ? ". . ." : root.words
            before: root.page && root.timed ? song.lines[root.line - 1]?.text ?? "" : ""
            after: !root.page || root.note ? "" : root.timed ? song.lines[Math.max(0, root.line) + 1]?.text ?? "" : root.plainLines[1] ?? ""
        }
    }

    readonly property rect frame: Qt.rect(14, 14, h - 28, h - 28)
    readonly property real side: player ? frame.x + frame.width + 16 : 20

    Ground {
        face: root
        visible: !root.bare
        seed: 113
        reach: root.small ? 14 : 26
        ear: root.page ? 15 : 0
        corner: root.small ? 14 : 22
        marks: pen => {
            if (!root.page)
                return;
            if (root.standing) {
                // The rules run off into the distance.
                const far = stage.item?.far.y ?? -140, deep = root.h - 14 - far;
                for (let i = 0; i < 9; i++) {
                    const y = far + deep / (1 + i * 0.1);
                    if (y > 14)
                        pen.edge(14, y, root.w - 12, y, 0.9, 0.2, 3, 1);
                }
                return;
            }
            // Ruled like a page from a notebook, with a margin.
            for (let y = 62; y < root.h - 14; y += 32)
                pen.edge(14, y, root.w - 12, y, 0.9, 0.2, 3, 1);
            pen.edge(42, 12, 42, root.h - 12, 0.9, 0.3, 3, 1);
        }
    }

    Loader {
        active: root.player
        sourceComponent: CoverSketch {
            face: root
            frame: root.frame
            Marks {
                face: root
                w: root.frame.width
                h: root.frame.height
                bleed: 6
                seed: 114
                sketch: pen => {
                    pen.edge(0, 0, w, 0, 1.5, 0.8, 4, 2);
                    pen.edge(w, 0, w, h, 1.7, 0.85, 4, 2);
                    pen.edge(w, h, 0, h, 1.7, 0.85, 4, 2);
                    pen.edge(0, h, 0, 0, 1.5, 0.8, 4, 2);
                }
            }
        }
    }

    Marks {
        id: face
        visible: !root.standing || !root.page
        property real rise: 0
        face: root
        seed: 115
        y: rise

        // Under the line, twice, quickly.
        function underline(pen: var, x: real, y: real, long: real): void {
            if (pen.halo) {
                pen.color = root.tone.sheet;
                pen.stroke([x - 6, y + 1, x + long * 0.5, y + 2.6, x + long + 9, y + 0.4], 11, 1, 0.8, 0.05);
                pen.color = root.tone.ink;
                return;
            }
            pen.stroke([x - 2, y, x + long * 0.5, y + 1.6, x + long + 5, y - 0.8], 2.2, 0.85, 0.8, 0.25);
            pen.stroke([x + long * 0.12, y + 4, x + long * 0.6, y + 4.4, x + long * 0.94, y + 3], 1.1, 0.5, 0.8, 0.3);
        }
        function reach(pen: var, value: string, size: real): real {
            pen.ctx.font = size + 'px "Mansalva"';
            return pen.ctx.measureText(value).width;
        }

        ink: pen => {
            if (root.standing && root.page)
                return;
            const w = root.w, h = root.h, x = root.bare ? 14 : root.page ? 54 : root.side, room = w - x - 18;
            pen.part(3);
            if (root.isChip) {
                for (const dx of [0, 6])
                    pen.stroke([16 + dx, h / 2 - 5, 13 + dx, h / 2, 14 + dx, h / 2 + 5], 3.4, 0.8, 0.3, 0.2);
                pen.text(pen.fit(root.words, 15, w - 48), 32, h / 2 + 5, 15, 0.95);
                return;
            }
            if (root.isMini) {
                pen.text(pen.fit(Arctic.mediaTitle || "Lyrics", 12, w - 28), 14, 21, 12, 0.7);
                const lines = pen.wrap(root.words, 15, w - 28, 2);
                lines.forEach((l, i) => pen.text(l, 14, 44 + 19 * i, 15, 0.95));
                return;
            }
            if (root.isCompact) {
                pen.text(pen.fit(Arctic.mediaTitle || "Lyrics", 13, w - 28), 14, 25, 13, 0.72);
                for (const dx of [0, 7])
                    pen.stroke([18 + dx, 40, 14 + dx, 46, 15 + dx, 52], 4, 0.75, 0.3, 0.2);
                const lines = pen.wrap(root.words, 18, w - 28, 4);
                lines.forEach((l, i) => pen.text(l, 14, 72 + 23 * i, 18, 0.95));
                return;
            }
            if (!root.page) {
                const head = [Arctic.mediaTitle || "Lyrics", Arctic.mediaArtist].filter(s => s).join("  ·  ");
                pen.text(pen.fit(head, 13, room), x, root.quote ? h - 16 : 31, 13, 0.7);
                if (root.standing)
                    return;
                const size = root.player ? 21 : 25, step = size * 1.16, most = Math.max(1, Math.floor((h - 56) / step));
                const lines = pen.wrap(root.words, size, room - (root.quote ? 16 : 0), most);
                const top = (root.quote ? (h - 24) / 2 : 40 + (h - 54) / 2) - lines.length * step / 2 + size * 0.86;
                if (root.quote) {
                    // An opening quotation mark, two dabs of the pencil.
                    for (const dx of [0, 9])
                        pen.stroke([x + 5 + dx, 14, x + dx, 21, x + 2 + dx, 28], 5, 0.8, 0.3, 0.25);
                }
                lines.forEach((l, i) => pen.text(l, x + (root.quote ? 24 : 0), top + step * i, size, 0.96));
                return;
            }
            if (root.note) {
                pen.cutout(root.bare, () => pen.wrap(root.note, 24, room, 3).forEach((l, i) => pen.text(l, x, 86 + 32 * i, 24, 0.9)));
                return;
            }
            // Lines sit on the rules; the current one near the middle.
            const rows = Math.floor((h - 44) / 32), base = 56, all = root.timed ? song.lines.map((l, i) => l.text || (i === root.line ? "~" : "")) : root.plainLines;
            pen.cutout(root.bare, ink => {
                let row = 0, at = root.timed ? Math.max(0, root.line - (rows > 4 ? 2 : 1)) : 0;
                for (; at < all.length && row < rows; at++) {
                    const now = root.timed && at === root.line, size = now ? 25 : 19;
                    const lines = pen.wrap(all[at], size, room, now ? 2 : 1);
                    for (const l of lines) {
                        if (row >= rows)
                            break;
                        pen.text(l, x, base + 32 * row, size, ink(now ? 0.98 : !root.timed ? 0.85 : at < root.line ? 0.36 : 0.52));
                        if (now && l === lines[lines.length - 1])
                            underline(pen.part(9), x, base + 32 * row + 7, Math.min(room, reach(pen, l, size)));
                        row++;
                    }
                }
            });
        }
    }
}
