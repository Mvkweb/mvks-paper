import QtQuick
import qs.plugin
import "Sky.js" as Sky
import "Tones.js" as Tones

// Beside the clock on the control panel: the sky as it is outside, over a
// ridge. Before the forecast is there, a clear one by the time of day.
Drawing {
    id: root

    readonly property var tile: parent?.parent ?? null
    readonly property var now: {
        if (sky.ready)
            return sky.condition;
        const hour = new Date().getHours();
        return { scene: hour > 6 && hour < 20 ? 0 : 1, clouds: 0 };
    }

    x: Math.round((tile?.w ?? 0) * 0.5) - bleed
    y: 42 - bleed
    w: (tile?.w ?? 0) * 0.46
    h: (tile?.h ?? 0) - 87
    crisp: tile?.crisp ?? 1
    tone: tile?.tone ?? Tones.PAPER
    bleed: 8
    seed: 11
    onNowChanged: redraw()

    Forecast { id: sky }

    sketch: pen => Sky.scene(pen, now, 0, 0, w, h, true)
}
