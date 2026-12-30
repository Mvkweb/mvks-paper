import QtQuick
import qs.plugin
import "../parts"
import "../parts/Tones.js" as Tones

// The top bar: a torn strip of paper on each side of the clock.
StyledBar {
    id: root

    // True in Paper Dark (faces/dark).
    property bool dark: false
    readonly property var tone: Tones.pick(dark, options.colour)
    readonly property real half: Math.ceil(boxWidth / 2)

    TornStrip {
        id: left

        w: root.half
        h: root.boxHeight - 8
        crisp: root.crisp
        tone: root.tone
        material: root.options.sheet ?? "solid"
        x: Math.round(root.leftEnd) + torn + 6 - w - bleed
    }

    TornStrip {
        mirrored: true
        w: root.half
        h: root.boxHeight - 8
        crisp: root.crisp
        tone: root.tone
        material: root.options.sheet ?? "solid"
        x: Math.round(root.rightStart) - torn - 6 - bleed
    }
}
