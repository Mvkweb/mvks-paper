import QtQuick
import Quickshell
import qs.plugin
import "../parts"
import "../parts/Pencil.js" as Pencil

// A month pencilled on the top sheet of a clipped stack. Days gone by are
// struck out and today is ringed. Turning the page tears the sheet off.
Sheet {
    id: root

    tip: -0.6

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    readonly property date today: new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate())
    readonly property string dayKey: today.toDateString()
    property int offset: 0
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + offset, 1)

    readonly property bool isTile: w <= 100 && h <= 100
    readonly property bool isChip: h < 60
    readonly property bool isMini: !isChip && !isTile && h < 100
    readonly property bool isCompact: !isChip && !isTile && !isMini && w < 240
    readonly property bool small: isTile || isChip || isMini
    readonly property bool wide: !small && !isCompact && w >= 400
    // The day grid: left edge, width, weekday baseline.
    readonly property real gx: wide ? Math.round(w * 0.36) : isCompact ? 10 : 16
    readonly property real gw: w - gx - (isCompact ? 10 : 14)
    readonly property real gy: wide ? 64 : isCompact ? 48 : 88

    onDayKeyChanged: Qt.callLater(page.redraw)
    onOffsetChanged: events.want(shown)

    // The sheet being torn off is a still of the old month. It is taken
    // first, then the new month is drawn underneath, then it falls.
    function turn(by: int): void {
        if (torn.active)
            return;
        torn.by = by;
        torn.active = true;
    }
    Loader {
        id: torn
        property int by: 0
        active: false
        z: 1
        x: -page.bleed
        y: -page.bleed
        sourceComponent: ShaderEffectSource {
            id: still
            width: page.w + page.bleed * 2
            height: page.h + page.bleed * 2
            sourceItem: page
            live: false
            textureSize: Qt.size(page.width, page.height)
            transformOrigin: Item.TopLeft
            onScheduledUpdateCompleted: {
                if (tear.running)
                    return;
                root.offset = torn.by === 0 ? 0 : root.offset + torn.by;
                page.redraw();
                tear.start();
            }
            Component.onCompleted: scheduleUpdate()
            ParallelAnimation {
                id: tear
                // One beat for the new page to be on the paper below.
                SequentialAnimation {
                    PauseAnimation { duration: 40 }
                    ParallelAnimation {
                        NumberAnimation { target: still; property: "rotation"; to: 13; duration: 480; easing.type: Easing.InQuad }
                        NumberAnimation { target: still; property: "y"; to: 150; duration: 480; easing.type: Easing.InQuad }
                        NumberAnimation { target: still; property: "x"; to: 26; duration: 480; easing.type: Easing.OutQuad }
                        SequentialAnimation {
                            PauseAnimation { duration: 180 }
                            NumberAnimation { target: still; property: "opacity"; to: 0; duration: 300 }
                        }
                    }
                }
                onStopped: torn.active = false
            }
        }
    }
    CalendarEvents {
        id: events
        onUpdated: page.redraw()
    }

    Drawing {
        id: page
        w: root.w
        h: root.h
        crisp: root.crisp
        tone: root.tone
        bleed: 32
        seed: 29
        transform: Scale { xScale: root.stretchX; yScale: root.stretchY }

        material: root.material
        finish: root.finish
        sheet: pen => root.glass ? pen.pane(root.w, root.h, root.small ? 14 : 22) : pen.sheet(root.w, root.h, root.small ? 0 : 15)
        sketch: (pen, outline) => {
            const w = root.w, h = root.h, x = root.gx, gw = root.gw;
            pen.part(1).shadow(outline, root.small ? 14 : 28);
            pen.part(2);
            if (root.glass) {
                pen.rim(outline);
            } else {
                pen.outline();
                if (!root.small) {
                    // The sheets below, showing at the right and the foot.
                    pen.edge(w + 3.5, 7, w + 4.5, h + 4, 1.1, 0.75, 2, 1);
                    pen.edge(6, h + 3.6, w + 4, h + 4.6, 1.2, 0.8, 2, 2);
                }
            }
            if (root.isTile || root.isChip)
                return;
            if (root.isMini) {
                pen.part(4).edge(12, 27, w - 12, 27, 1.0, 0.55, 2, 1);
                return;
            }
            // Rules under the weekdays, and down beside the big day.
            pen.part(4).edge(x + 2, root.gy + 6, x + gw - 2, root.gy + 6, 1.1, 0.6, 3, 2);
            if (root.wide) {
                const side = [2, 2, x - 14, 2, x - 14, h - 2, 2, h - 2];
                pen.hatch(side, -1.02, 6.5, 0.8, 0.16, 5);
                pen.edge(x - 14, 14, x - 14, h - 14, 1.1, 0.6, 4, 2);
            }
        }
        ink: pen => {
            const w = root.w, h = root.h, x = root.gx, col = root.gw / 7, now = root.today.getTime();
            const month = Qt.formatDate(root.shown, "MMMM yyyy");
            pen.part(5);
            if (root.isTile) {
                pen.text(Qt.formatDate(root.today, "ddd"), w / 2, 24, 13, 0.8, "center");
                const dayStr = String(root.today.getDate()), size = 32;
                const est = dayStr.length * size * 0.62;
                pen.number(dayStr, Math.max(10, (w - est) / 2), 33, size, size * 0.115);
                return;
            }
            if (root.isChip) {
                const cx = 26, cy = h / 2;
                pen.text(String(root.today.getDate()), cx, cy + 6, 17, 0.95, "center");
                const loop = Pencil.circle(0, 0, 14, -2.1, 6.9, 18).map((v, k) => k % 2 ? cy + v * 0.88 : cx + v * 1.1);
                pen.part(8).stroke(loop, 1.9, 0.9, 0.7, 0.12);
                pen.text(pen.fit(Qt.formatDate(root.today, "ddd · MMM yyyy"), 15, w - 62), 48, cy + 6, 15, 0.88);
                return;
            }
            if (root.isMini) {
                pen.text(Qt.formatDate(root.today, "MMM yyyy"), 12, 21, 13, 0.88);
                pen.text(Qt.formatDate(root.today, "ddd"), w - 12, 21, 13, 0.75, "right");
                const dow = (root.today.getDay() + 6) % 7, mcol = (w - 16) / 7;
                for (let i = 0; i < 7; i++) {
                    const d = new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate() - dow + i);
                    const cx = 8 + mcol * (i + 0.5), cur = i === dow, past = d.getTime() < now;
                    pen.text(["M", "T", "W", "T", "F", "S", "S"][i], cx, 42, 10, i > 4 ? 0.5 : 0.7, "center");
                    pen.text(String(d.getDate()), cx, 63, cur ? 15 : 13, d.getMonth() !== root.today.getMonth() ? 0.3 : past ? 0.65 : 0.95, "center");
                    pen.part(100 + i);
                    if (past && d.getMonth() === root.today.getMonth())
                        pen.stroke([cx - 6, 62, cx + 6, 55], 1.0, 0.45, 0.6, 0.3);
                    if (cur) {
                        const loop = Pencil.circle(0, 0, 10, -2.1, 6.9, 16).map((v, k) => k % 2 ? 58 + v * 0.9 : cx + v * 1.1);
                        pen.stroke(loop, 1.8, 0.95, 0.7, 0.12);
                    }
                }
                return;
            }
            if (root.wide) {
                pen.text(Qt.formatDate(root.today, "dddd"), 18, 40, 17, 0.92);
                pen.number(String(root.today.getDate()), 20, h / 2 - 38, 72, 8);
                const last = new Date(root.today.getFullYear(), root.today.getMonth() + 1, 0).getDate() - root.today.getDate();
                pen.text(last ? last + (last === 1 ? " day left" : " days left") : "last day", 18, h - 18, 14, 0.78);
                pen.text(pen.fit(month, 18, root.gw - 64), x + 4, 34, 18, 0.95);
            } else if (root.isCompact) {
                pen.text(pen.fit(Qt.formatDate(root.shown, "MMM yyyy"), 15, w - 58), 12, 27, 15, 0.95);
            } else {
                let at = 18;
                if (!root.offset)
                    at += pen.number(String(root.today.getDate()), 19, 18, 42, 5) + 16;
                pen.text(pen.fit(month, 18, w - at - 66), at, 36, 18, 0.95);
                pen.text(root.offset ? "back to today" : Qt.formatDate(root.today, "dddd"), at, 57, 14, 0.78);
            }
            if (!root.glass && !root.isCompact)
                pen.part(7).clip(root.wide ? 30 : w - 68, -17, 32);
            // Turning arrows, two flicks each.
            pen.part(6);
            for (const side of [-1, 1]) {
                const ax = w - (root.isCompact ? (side < 0 ? 34 : 16) : (side < 0 ? 50 : 22)), ay = root.isCompact ? 22 : 29;
                const s = root.isCompact ? 4.5 : 6;
                pen.stroke([ax - side * 2.5, ay - s, ax + side * 2.5, ay], 1.6, 0.9, 0.2, 0.2);
                pen.stroke([ax + side * 2.5, ay, ax - side * 2.5, ay + s], 1.6, 0.9, 0.2, 0.2);
            }
            ["M", "T", "W", "T", "F", "S", "S"].forEach((d, i) => pen.text(d, x + col * (i + 0.5), root.gy, root.isCompact ? 11 : 13, i > 4 ? 0.5 : 0.7, "center"));

            const y = root.shown.getFullYear(), m = root.shown.getMonth();
            const lead = (new Date(y, m, 1).getDay() + 6) % 7, days = new Date(y, m + 1, 0).getDate();
            const rows = Math.ceil((lead + days) / 7), top = root.gy + 8, step = (h - top - 10) / rows;
            for (let i = 0; i < rows * 7; i++) {
                const date = new Date(y, m, 1 - lead + i), inside = date.getMonth() === m;
                const cx = x + col * (i % 7 + 0.5), cy = top + step * (Math.floor(i / 7) + 0.5);
                const past = inside && date.getTime() < now, current = date.getTime() === now;
                const fsz = root.isCompact ? (current ? 13 : 12) : (current ? 17 : 15);
                pen.text(String(date.getDate()), cx, cy + (root.isCompact ? 4 : 5), fsz, !inside ? 0.26 : past ? 0.68 : 0.95, "center");
                pen.part(100 + i);
                if (past)
                    pen.stroke([cx - (root.isCompact ? 5 : 8), cy + 4, cx, cy + 0.5, cx + (root.isCompact ? 5.5 : 8.5), cy - 3.5], 1.0, 0.42, 0.7, 0.35);
                if (current) {
                    const r = Math.min(root.isCompact ? 10 : 14, step / 2 + 1.5), from = -2.2 + pen.around(0.3);
                    const loop = (grow, turn) => Pencil.circle(0, 0, r, from, turn, 18)
                        .map((v, k) => k % 2 ? cy + v * 0.88 : cx + v * (1.12 + grow));
                    pen.stroke(loop(0, 6.9), root.isCompact ? 1.8 : 2.1, 0.95, 0.9, 0.12);
                    pen.stroke(loop(0.12, 5.4), 1.1, 0.8, 1.1, 0.3);
                }
                if (events.any && inside && events.on(date).length)
                    pen.stroke([cx - 3, cy + (root.isCompact ? 7 : 9), cx + 3, cy + (root.isCompact ? 6.6 : 8.6)], 1.8, 0.95, 0.2, 0.2);
            }
        }
    }

    TapHandler {
        enabled: !root.small
        onTapped: point => {
            const px = point.position.x, py = point.position.y;
            const edge = root.isCompact ? 46 : 64, mid = root.isCompact ? 24 : 36;
            if (py < 46 && px > root.width - edge)
                root.turn(px > root.width - mid ? 1 : -1);
            else if (py < 56 && root.offset)
                root.turn(0);
        }
    }
    HoverHandler {
        enabled: !root.small
        cursorShape: point.position.y < 46 && point.position.x > root.width - (root.isCompact ? 46 : 64) ? Qt.PointingHandCursor : Qt.ArrowCursor
    }
}
