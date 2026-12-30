import QtQuick
import qs.plugin
import "../parts"

// A list on squared paper. A tick is drawn into its box and the task gets
// crossed out; click the words to change them, empty them to drop the task.
Sheet {
    id: root

    tip: 0.6
    readonly property bool full: h >= 220
    readonly property int rowHeight: full ? 34 : 30
    readonly property int open: tasks.items.filter(t => !t.done).length
    onOpenChanged: Qt.callLater(head.redraw)

    TaskStore {
        id: tasks
        key: root.contentKey
        onItemsChanged: Qt.callLater(head.redraw)
    }

    function change(at: int, fields: var): void {
        const next = tasks.items.map((t, i) => i === at ? Object.assign({}, t, fields) : t);
        tasks.save(next.filter(t => t.text.trim()));
    }
    function add(text: string): void {
        if (!text.trim())
            return;
        const undone = tasks.items.filter(t => !t.done);
        tasks.save([...undone, { text: text.trim(), done: false }, ...tasks.items.filter(t => t.done)]);
    }

    FontLoader { id: hand; source: Qt.resolvedUrl("../assets/Mansalva-Regular.ttf") }

    Ground {
        face: root
        seed: 151
        marks: pen => {
            for (let y = 52 + root.rowHeight; y < root.h - 14; y += root.rowHeight)
                pen.edge(14, y, root.w - 12, y, 0.8, 0.18, 3, 1);
            pen.part(8).edge(14, 50, root.w - 12, 50, 1.3, 0.6, 3, 2);
        }
    }
    Marks {
        id: head
        face: root
        seed: 152
        ink: pen => {
            const total = tasks.items.length;
            pen.text("To do", 18, 34, 20, 0.95);
            pen.text(!total ? "" : root.open ? root.open + " left" : "all done", root.w - 32, 34, 15, 0.75, "right");
        }
    }

    ListView {
        id: list
        x: 14
        y: 51
        width: parent.width - 26
        height: Math.floor((parent.height - y - 10) / root.rowHeight) * root.rowHeight - (root.full ? root.rowHeight : 0)
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        snapMode: ListView.SnapToItem
        model: tasks.items.length

        delegate: Item {
            id: row
            required property int index
            readonly property var task: tasks.items[index] ?? ({ text: "", done: false })
            readonly property bool done: task.done
            width: list.width
            height: root.rowHeight
            onDoneChanged: mark.redraw()

            Drawing {
                id: mark
                w: row.width
                h: row.height
                bleed: 0
                crisp: root.crisp
                tone: root.tone
                seed: 200 + row.index
                ink: pen => {
                    const y = h / 2 + 1, s = 7.5;
                    pen.edge(5, y - s, 5 + s * 2, y - s, 1.4, 0.85, 1.5, 1);
                    pen.edge(5 + s * 2, y - s, 5 + s * 2, y + s, 1.6, 0.88, 1.5, 1);
                    pen.edge(5 + s * 2, y + s, 5, y + s, 1.6, 0.88, 1.5, 1);
                    pen.edge(5, y + s, 5, y - s, 1.4, 0.85, 1.5, 1);
                    if (!row.done)
                        return;
                    pen.part(1).stroke([7, y - 1, 11.5, y + 5, 23, y - 11], 3, 0.95, 0.4, 0.2);
                    const long = Math.min(words.contentWidth, words.width);
                    pen.stroke([30, y + 1, 32 + long * 0.5, y - 1.5, 37 + long, y + 0.5], 1.7, 0.75, 1, 0.15);
                }
            }
            Reveal {
                id: tick
                drawing: mark
                crisp: root.crisp
                duration: 320
            }
            TextInput {
                id: words
                x: 32
                width: parent.width - 40
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                readOnly: !root.live || !root.full
                activeFocusOnPress: !readOnly
                text: row.task.text
                opacity: row.done ? 0.5 : 0.95
                color: root.tone.ink
                selectionColor: root.tone.marked
                selectedTextColor: root.tone.ink
                font { family: hand.name; pixelSize: root.full ? 18 : 17 }
                onEditingFinished: {
                    if (text !== row.task.text)
                        root.change(row.index, { text });
                }
                Keys.onEscapePressed: {
                    text = row.task.text;
                    focus = false;
                }
                onContentWidthChanged: if (row.done) Qt.callLater(mark.redraw)
            }
            MouseArea {
                width: 30
                height: parent.height
                enabled: root.live
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.CheckBox
                Accessible.name: row.task.text
                onClicked: {
                    tick.play();
                    root.change(row.index, { done: !row.done });
                }
            }
        }
    }

    Text {
        x: 20
        y: 51
        height: root.rowHeight
        verticalAlignment: Text.AlignVCenter
        visible: !tasks.items.length && !root.full
        text: "Nothing to do."
        color: root.tone.ink
        opacity: 0.5
        font { family: hand.name; pixelSize: 17 }
    }

    TextInput {
        id: fresh
        x: 46
        y: Math.min(list.y + list.count * root.rowHeight, list.y + list.height)
        width: parent.width - 66
        height: root.rowHeight
        visible: root.full
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        readOnly: !root.live
        activeFocusOnPress: root.live
        color: root.tone.ink
        selectionColor: root.tone.marked
        selectedTextColor: root.tone.ink
        font { family: hand.name; pixelSize: 18 }
        onAccepted: {
            root.add(text);
            text = "";
            list.positionViewAtEnd();
        }
        Keys.onEscapePressed: focus = false
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: !fresh.text && !fresh.activeFocus
            text: "Add something…"
            color: root.tone.ink
            opacity: 0.38
            font: fresh.font
        }
    }
}
