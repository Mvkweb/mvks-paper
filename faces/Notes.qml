import QtQuick
import qs.plugin
import "../parts"

// Notes on ruled paper, written straight onto it. Small ones only turn the
// page. The text belongs to Arctic, so it is the same in every style.
Sheet {
    id: root

    tip: -0.5
    readonly property bool isChip: h < 60
    readonly property bool isMini: !isChip && h < 100
    readonly property bool small: isChip || isMini
    readonly property bool board: !small && h >= 240
    readonly property int rule: 26
    // Where the rules start and the writing sits on them.
    readonly property int ruled: isMini ? 36 : 58

    NoteStore {
        id: store
        key: root.contentKey
        // Our own typing comes back here; only take in what is new.
        onItemsChanged: root.take()
    }
    property var notes: []
    property int current: 0
    readonly property var note: notes[current] ?? null

    function take(): void {
        const next = store.items.slice().sort((a, b) => a.pinned !== b.pinned ? (a.pinned ? -1 : 1) : 0);
        if (JSON.stringify(next) === JSON.stringify(notes))
            return;
        notes = next;
        current = Math.max(0, Math.min(current, notes.length - 1));
        show();
    }
    function show(): void {
        if (!page.item)
            return;
        page.item.title = note?.title ?? "";
        page.item.body = note?.body ?? "";
    }
    function write(fields: var): void {
        const next = notes.length ? notes.slice() : [{ uid: Date.now().toString(36), title: "", body: "", tag: "", pinned: false, updated: 0 }];
        next[current] = Object.assign({}, next[current], fields, { updated: Date.now() });
        notes = next;
        store.save(next);
    }
    function turn(by: int): void {
        if (notes.length < 2)
            return;
        current = (current + by + notes.length) % notes.length;
        flip.restart();
        show();
    }
    function add(): void {
        if (note && !note.title.trim() && !note.body.trim())
            return;
        const at = notes.filter(n => n.pinned).length;
        notes = [...notes.slice(0, at), { uid: Date.now().toString(36), title: "", body: "", tag: "", pinned: false, updated: Date.now() }, ...notes.slice(at)];
        current = at;
        flip.restart();
        show();
    }
    function remove(): void {
        notes = notes.filter((n, i) => i !== current);
        current = Math.max(0, Math.min(current, notes.length - 1));
        store.save(notes);
        flip.restart();
        show();
    }
    onNotesChanged: Qt.callLater(foot.redraw)
    onCurrentChanged: Qt.callLater(foot.redraw)

    Ground {
        face: root
        seed: 131
        reach: root.small ? 14 : 26
        ear: root.small ? 0 : 15
        corner: root.small ? 14 : 22
        marks: pen => {
            if (root.isChip)
                return;
            if (root.isMini) {
                pen.edge(12, 34, root.w - 12, 34, 0.9, 0.45, 2, 1);
                return;
            }
            for (let y = root.ruled; y < root.h - (root.board ? 34 : 14); y += root.board ? root.rule : 22)
                pen.edge(14, y, root.w - 12, y, 0.9, y === root.ruled ? 0.5 : 0.22, 3, 1);
            if (!root.glass)
                pen.part(7).clip(26, -17, 32);
        }
    }

    Loader {
        id: page
        anchors.fill: parent
        sourceComponent: root.board ? editor : reader
        onLoaded: root.show()
        NumberAnimation on opacity { id: flip; running: false; from: 0; to: 1; duration: 240 }
    }

    FontLoader { id: hand; source: Qt.resolvedUrl("../assets/Mansalva-Regular.ttf") }

    Component {
        id: reader
        Item {
            property string title
            property string body
            Text {
                x: root.small ? 14 : root.glass ? 18 : 44
                y: root.isChip ? Math.round((parent.height - height) / 2) : root.isMini ? 10 : 21
                width: parent.width - (root.small ? 28 : 74)
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: parent.title || (root.note ? (root.small ? parent.body.trim().split("\n")[0] || "Note" : "Note") : "No notes yet")
                color: root.tone.ink
                opacity: root.note ? 1 : 0.55
                font { family: hand.name; pixelSize: root.small ? 16 : 18 }
            }
            Text {
                visible: !root.isChip
                x: root.isMini ? 14 : 18
                y: root.isMini ? 39 : root.ruled + 3
                width: parent.width - (root.isMini ? 28 : 34)
                height: Math.max(0, parent.height - y - 8)
                clip: true
                wrapMode: root.isMini ? Text.NoWrap : Text.Wrap
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: parent.body || (root.note ? "" : root.isMini ? "Pick Board to write" : "Nothing written yet. Pick the Board layout to write.")
                color: root.tone.ink
                opacity: root.note ? 0.85 : 0.45
                lineHeight: root.isMini ? 1 : 22
                lineHeightMode: root.isMini ? Text.ProportionalHeight : Text.FixedHeight
                font { family: hand.name; pixelSize: root.isMini ? 14 : 15 }
            }
            TapHandler {
                enabled: root.live
                onTapped: root.turn(1)
            }
        }
    }

    Component {
        id: editor
        Item {
            property alias title: heading.text
            property alias body: text.text
            TextInput {
                id: heading
                x: root.glass ? 18 : 44
                y: 23
                width: parent.width - 74
                clip: true
                readOnly: !root.live
                activeFocusOnPress: root.live
                maximumLength: 60
                color: root.tone.ink
                selectionColor: root.tone.marked
                selectedTextColor: root.tone.ink
                font { family: hand.name; pixelSize: 22 }
                onTextEdited: root.write({ title: heading.text })
                Keys.onReturnPressed: text.forceActiveFocus()
                Keys.onEscapePressed: focus = false
            }
            Text {
                anchors.fill: heading
                visible: !heading.text && !heading.activeFocus
                text: "Title"
                color: root.tone.ink
                opacity: 0.35
                font: heading.font
            }
            Flickable {
                id: view
                x: 18
                y: root.ruled + 1
                width: parent.width - 34
                height: Math.floor((parent.height - y - 34) / root.rule) * root.rule
                contentHeight: Math.max(height, text.height)
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds
                // Whole lines, so the writing never leaves its rules.
                onMovementEnded: contentY = Math.round(contentY / root.rule) * root.rule
                function follow(): void {
                    const r = text.cursorRectangle, step = root.rule;
                    if (r.y < contentY)
                        contentY = Math.floor(r.y / step) * step;
                    else if (r.y + r.height > contentY + height)
                        contentY = Math.ceil((r.y + r.height - height) / step) * step;
                }
                TextEdit {
                    id: text
                    width: view.width
                    height: Math.max(view.height, contentHeight)
                    readOnly: !root.live
                    activeFocusOnPress: root.live
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    color: root.tone.ink
                    selectionColor: root.tone.marked
                    selectedTextColor: root.tone.ink
                    font { family: hand.name; pixelSize: 17 }
                    onTextChanged: {
                        if (activeFocus)
                            root.write({ body: text.text });
                    }
                    onCursorRectangleChanged: if (activeFocus) view.follow()
                    Keys.onEscapePressed: focus = false
                }
                Text {
                    visible: !text.text && !text.activeFocus
                    text: "Click and write."
                    color: root.tone.ink
                    opacity: 0.35
                    font: text.font
                }
            }
        }
    }

    // The foot of the board: which note this is, and three small drawings to
    // turn, add and throw away.
    Marks {
        id: foot
        visible: root.board
        face: root
        seed: 133
        ink: pen => {
            if (!root.board)
                return;
            const y = root.h - 17, w = root.w;
            pen.text(root.notes.length ? (root.current + 1) + " of " + root.notes.length : "", w / 2, y + 5, 14, 0.7, "center");
            if (root.notes.length > 1)
                for (const side of [-1, 1]) {
                    const x = w / 2 + side * 36;
                    pen.part(5 + side).stroke([x - side * 3, y - 6, x + side * 3, y], 1.8, 0.88, 0.2, 0.2);
                    pen.stroke([x + side * 3, y, x - side * 3, y + 6], 1.8, 0.88, 0.2, 0.2);
                }
            pen.part(9).stroke([w - 32, y, w - 18, y - 0.6], 2.2, 0.9, 0.3, 0.1);
            pen.stroke([w - 25.4, y - 7, w - 25, y + 7], 2.2, 0.9, 0.3, 0.1);
            if (root.note) {
                pen.part(10).stroke([19, y - 5, 30, y + 6], 2, 0.8, 0.4, 0.15);
                pen.stroke([30, y - 6, 19, y + 6], 2, 0.8, 0.4, 0.15);
            }
        }
    }
    component Press: MouseArea {
        y: root.height - 34
        width: 34
        height: 34
        visible: root.board
        enabled: root.live
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
    }
    Press { x: 7; enabled: root.live && !!root.note; Accessible.name: "Throw this note away"; onClicked: root.remove() }
    Press { x: root.width - 42; Accessible.name: "New note"; onClicked: root.add() }
    Press { x: root.width / 2 - 53; enabled: root.live && root.notes.length > 1; Accessible.name: "Previous note"; onClicked: root.turn(-1) }
    Press { x: root.width / 2 + 19; enabled: root.live && root.notes.length > 1; Accessible.name: "Next note"; onClicked: root.turn(1) }
}
