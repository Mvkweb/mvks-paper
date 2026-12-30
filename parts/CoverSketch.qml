import QtQuick
import qs.plugin

// The playing track's cover, copied out in pencil. The copy is made once per
// track by a shader and kept; a new one is scribbled in over the old.
Item {
    id: picture

    required property Sheet face
    required property rect frame
    // Stays true while a resize reloads the picture, so the old copy is kept.
    property bool hasArt: false
    default property alias over: top.data

    x: frame.x * face.stretchX
    y: frame.y * face.stretchY
    width: frame.width * face.stretchX
    height: frame.height * face.stretchY

    // The crop has to happen before the shader reads it. Both layers here
    // stay enabled for good: turning one off from inside a resize takes its
    // listener away while Qt is still calling it, and that crashes.
    Item {
        id: cropped
        width: picture.frame.width
        height: picture.frame.height
        visible: false
        clip: true
        layer.enabled: true
        layer.smooth: true
        layer.textureSize: Qt.size(Math.ceil(width * picture.face.crisp), Math.ceil(height * picture.face.crisp))

        Image {
            anchors.fill: parent
            source: Arctic.mediaArt
            sourceSize: Qt.size(Math.ceil(width * picture.face.crisp), Math.ceil(height * picture.face.crisp))
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            retainWhileLoading: true
            property url drawn
            onStatusChanged: {
                if (status === Image.Loading)
                    return;
                picture.hasArt = status === Image.Ready;
                if (picture.hasArt && source !== drawn && picture.face.live && !picture.face.asleep && !picture.face.entering && !(picture.face.carried && String(drawn) === ""))
                    scribble.play();
                drawn = source;
            }
        }
    }
    Item {
        id: copy
        anchors.fill: parent
        // The layer keeps the finished copy, so the shader runs once.
        ShaderEffect {
            anchors.fill: parent
            visible: picture.hasArt
            layer.enabled: true
            layer.textureSize: Qt.size(Math.ceil(picture.frame.width * picture.face.crisp), Math.ceil(picture.frame.height * picture.face.crisp))
            property var source: cropped
            property vector2d resolution: Qt.vector2d(picture.frame.width * picture.face.crisp, picture.frame.height * picture.face.crisp)
            property color ink: picture.face.tone.ink
            property color paper: picture.face.tone.sheet
            property real chalk: picture.face.tone.dark ? 1 : 0
            fragmentShader: Qt.resolvedUrl("../shaders/sketch.frag.qsb")
        }
    }
    Reveal {
        id: scribble
        drawing: copy
        crisp: picture.face.crisp
    }
    Item {
        id: top
        anchors.fill: parent
    }
}
