import QtQuick

// The playing cover, copied out in pencil along the top of its tile. It runs
// out into the paper above the words.
Item {
    id: root

    readonly property var tile: parent?.parent ?? null
    readonly property color paper: "#faf8f5"

    anchors.fill: parent
    anchors.margins: 5

    Print {
        id: cover

        width: parent.width
        height: Math.max(40, parent.height - 88)
        picture: root.tile?.picture ?? ""
        crisp: root.tile?.crisp ?? 1
        paper: root.paper
    }

    Rectangle {
        y: cover.height - height + 1
        width: parent.width
        height: 26
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(root.paper, 0) }
            GradientStop { position: 1; color: root.paper }
        }
    }
}
