import QtQuick
import qs.plugin
import "Tones.js" as Tones

// What every widget here shares: its size, its sheet, and the two things it
// does when touched. It scribbles itself in once when it appears, and lifts a
// little off the wall under the pointer. Both end; then nothing runs.
StyledWidget {
    id: face

    // True in Paper Dark (faces/dark).
    property bool dark: false
    readonly property var tone: Tones.pick(dark, options.colour)
    readonly property string material: options.sheet ?? "solid"
    readonly property string finish: options.edge ?? "clean"
    readonly property bool glass: material === "glass"

    // The size it is laid out at. During an edge drag the item itself springs
    // for a moment; the finished picture is stretched with it, not redrawn.
    readonly property real w: boxWidth
    readonly property real h: boxHeight
    readonly property real stretchX: width / w
    readonly property real stretchY: height / h
    // Which way it tips when lifted, different for each kind.
    property real tip: 0.7

    default property alias content: stage.data
    readonly property alias hovered: hover.hovered

    readonly property bool entering: enter.active
    // Set before the first frame, so the finished drawing never shows early.
    onLiveChanged: if (live && !asleep && !carried)
        enter.play()

    HoverHandler {
        id: hover
        enabled: face.live
    }

    Item {
        id: stage
        width: face.width
        height: face.height
        y: hover.hovered ? -3 : 0
        rotation: hover.hovered ? face.tip : 0
        Behavior on y { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2 } }
        Behavior on rotation { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
    }

    Reveal {
        id: enter
        drawing: stage
        crisp: face.crisp
        margin: 36
    }
}
