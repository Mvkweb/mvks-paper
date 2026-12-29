import QtQuick

// Scribbles a finished drawing in. Only exists while it is appearing: before
// and after, the drawing is shown directly and this costs nothing.
Loader {
    id: root

    required property Item drawing
    property real crisp: 1
    property int margin: 0
    property int duration: 820
    property real progress: 1

    function play(): void {
        progress = 0;
        run.restart();
    }

    SequentialAnimation {
        id: run
        // The drawing itself is made in the first frame.
        PauseAnimation { duration: 60 }
        NumberAnimation {
            target: root
            property: "progress"
            to: 1
            duration: root.duration
            easing.type: Easing.InOutSine
        }
    }

    active: progress < 1
    x: drawing.x - margin
    y: drawing.y - margin
    sourceComponent: ShaderEffect {
        width: root.drawing.width + root.margin * 2
        height: root.drawing.height + root.margin * 2
        property real progress: root.progress
        property vector2d resolution: Qt.vector2d(width, height)
        property real seed: width * 0.013
        property var source: ShaderEffectSource {
            sourceItem: root.drawing
            hideSource: true
            sourceRect: Qt.rect(-root.margin, -root.margin, root.drawing.width + root.margin * 2, root.drawing.height + root.margin * 2)
            textureSize: Qt.size(Math.ceil(sourceRect.width * root.crisp), Math.ceil(sourceRect.height * root.crisp))
        }
        fragmentShader: Qt.resolvedUrl("../shaders/reveal.frag.qsb")
    }
}
