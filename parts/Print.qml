import QtQuick
import "Tones.js" as Tones

// Any picture, copied out in pencil once and kept. Its edges fray into the
// paper, so it needs no frame.
Item {
    id: copy

    required property url picture
    property real crisp: 1
    property var tone: Tones.PAPER
    property color paper: tone.sheet
    readonly property bool ready: image.status === Image.Ready
    readonly property size pixels: Qt.size(Math.ceil(width * crisp), Math.ceil(height * crisp))

    Item {
        id: cropped

        width: copy.width
        height: copy.height
        visible: false
        clip: true
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: copy.pixels

        Image {
            id: image

            anchors.fill: parent
            source: copy.picture
            sourceSize: copy.pixels
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            retainWhileLoading: true
        }
    }

    ShaderEffect {
        property var source: cropped
        property vector2d resolution: Qt.vector2d(copy.pixels.width, copy.pixels.height)
        property color ink: copy.tone.ink
        property color paper: copy.paper
        property real chalk: copy.tone.dark ? 1 : 0

        anchors.fill: parent
        layer.enabled: true
        layer.textureSize: copy.pixels
        fragmentShader: Qt.resolvedUrl("../shaders/sketch.frag.qsb")
        opacity: copy.ready ? 1 : 0

        Behavior on opacity {
            NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
        }
    }
}
