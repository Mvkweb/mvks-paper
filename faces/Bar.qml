import QtQuick
import qs.plugin
import "../parts"

// The top bar: a torn strip of paper on each side of the clock.
StyledBar {
    id: root

    readonly property real half: Math.ceil(boxWidth / 2)

    TornStrip {
        id: left

        w: root.half
        h: root.boxHeight - 8
        crisp: root.crisp
        material: root.options.sheet ?? "solid"
        x: Math.round(root.leftEnd) + torn + 6 - w - bleed
    }

    TornStrip {
        mirrored: true
        w: root.half
        h: root.boxHeight - 8
        crisp: root.crisp
        material: root.options.sheet ?? "solid"
        x: Math.round(root.rightStart) - torn - 6 - bleed
    }
}
