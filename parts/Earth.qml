import QtQuick
import Quickshell
import qs.plugin

// The Earth, drawn: turned by hand, and otherwise still. It faces the side
// where it is day, so it moves on by a quarter of a degree a minute.
ShaderEffect {
    id: earth

    required property Sheet face
    property point middle: Qt.point(width / 2, height / 2)
    property real radius: 100
    property real roll: -0.3
    readonly property bool sunlit: face.settings.sunlit !== false
    readonly property bool homely: face.settings.home === true && face.live && Number.isFinite(sky.latitude)

    readonly property vector2d resolution: Qt.vector2d(width, height)
    readonly property vector2d center: Qt.vector2d(middle.x, middle.y)
    readonly property real crisp: face.crisp
    readonly property color ink: face.tone.ink
    readonly property real chalk: face.tone.dark ? 1 : 0
    readonly property real spin: (overhead.lon + turned) * Math.PI / 180
    readonly property real tilt: -(16 + leaned) * Math.PI / 180
    readonly property vector4d sun: at(overhead.lat, overhead.lon, sunlit)
    readonly property vector4d home: homely ? at(sky.latitude, sky.longitude, true) : Qt.vector4d(0, 0, 1, 0)
    property var land: Image {
        source: Qt.resolvedUrl("../assets/land.png")
    }
    property var grain: ShaderEffectSource {
        sourceItem: Image { source: Qt.resolvedUrl("../assets/grain.png") }
        wrapMode: ShaderEffectSource.Repeat
        live: false
    }
    fragmentShader: Qt.resolvedUrl("../shaders/globe.frag.qsb")

    function at(lat: real, lon: real, shown: bool): vector4d {
        const p = lat * Math.PI / 180, l = lon * Math.PI / 180;
        return Qt.vector4d(Math.cos(p) * Math.sin(l), Math.sin(p), Math.cos(p) * Math.cos(l), shown ? 1 : 0);
    }

    Forecast { id: sky }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
    // Where the sun stands overhead right now.
    readonly property var overhead: {
        const d = clock.date, day = (d.getTime() - Date.UTC(d.getUTCFullYear(), 0, 0)) / 86400000;
        const b = 2 * Math.PI * (day - 81) / 364;
        const late = 9.87 * Math.sin(2 * b) - 7.53 * Math.cos(b) - 1.5 * Math.sin(b);
        const hours = d.getUTCHours() + d.getUTCMinutes() / 60;
        return {
            lat: -23.44 * Math.cos(2 * Math.PI / 365 * (Math.floor(day) + 10)),
            lon: ((-15 * (hours - 12) - late / 4 + 540) % 360) - 180
        };
    }

    property real turned: 0
    property real leaned: 0
    property real pace: 0   // degrees a second, left over from the push

    // A push runs out within a second or two, and then nothing runs.
    FrameAnimation {
        running: earth.pace !== 0 && !hand.pressed && earth.face.live && !earth.face.asleep
        onTriggered: {
            const dt = Math.min(0.05, frameTime);
            earth.turned = (earth.turned + earth.pace * dt) % 360;
            earth.pace *= Math.exp(-2.4 * dt);
            if (Math.abs(earth.pace) < 1.5)
                earth.pace = 0;
        }
    }

    MouseArea {
        id: hand
        x: earth.middle.x - earth.radius
        y: earth.middle.y - earth.radius
        width: earth.radius * 2
        height: width
        enabled: earth.face.live
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property point last
        property real since: 0
        onPressed: mouse => {
            last = Qt.point(mouse.x, mouse.y);
            since = Date.now();
            earth.pace = 0;
        }
        onPositionChanged: mouse => {
            const now = Date.now(), dt = Math.max(0.004, Math.min(0.08, (now - since) / 1000));
            const by = 180 / Math.PI / Math.max(1, earth.radius), step = (last.x - mouse.x) * by;
            earth.turned = (earth.turned + step) % 360;
            earth.leaned = Math.max(-70, Math.min(50, earth.leaned + (mouse.y - last.y) * by));
            earth.pace = Math.max(-420, Math.min(420, earth.pace * 0.5 + step / dt * 0.5));
            last = Qt.point(mouse.x, mouse.y);
            since = now;
        }
        onReleased: if (Date.now() - since > 90)
            earth.pace = 0
        onCanceled: earth.pace = 0
    }
}
