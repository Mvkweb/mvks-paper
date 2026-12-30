import QtQuick
import "Pencil.js" as Pencil
import "Tones.js" as Tones

// One drawing, painted into a still picture and only painted again when it is
// told to (`redraw`). Nothing here runs between two drawings.
//
// `sketch` and `ink` are functions taking the pencil. The sketch gets the full
// paper tooth, the ink keeps more of its black. With `sheet` set, a cut sheet
// (or whatever outline the function returns) is laid underneath.
Canvas {
    id: layer

    required property real w
    required property real h
    // On-screen scale of the widget, so strokes are drawn at real pixels.
    property real crisp: 1
    // Room around the widget for the shadow and for lines that overshoot.
    property real bleed: 20
    property int seed: 1
    property var sheet: null
    // What the sheet is: "solid", "tracing" (milky, the wall shows through)
    // or "glass" (clear, with drawn light on it). All of them are painted
    // once like everything else; nothing behind the widget is sampled.
    property string material: "solid"
    onMaterialChanged: redraw()
    // How its sheet is edged: "clean", "uneven" (a less steady hand) or
    // "framed" (the line stands a little inside the cut).
    property string finish: "clean"
    onFinishChanged: redraw()
    // Glass: the width of its bright lip, and where along it the glints fall.
    property real lip: 4.6
    property real glint: 0
    // The colours it is drawn in, one of Tones.js.
    property var tone: Tones.PAPER
    onToneChanged: redraw()
    property color paper: tone.sheet
    property var sketch: null
    property var ink: null

    readonly property url grain: Qt.resolvedUrl("../assets/grain.png")

    x: -bleed
    y: -bleed
    width: Math.ceil((w + bleed * 2) * crisp)
    height: Math.ceil((h + bleed * 2) * crisp)
    scale: 1 / crisp
    transformOrigin: Item.TopLeft
    renderTarget: Canvas.Image

    function redraw(): void {
        requestPaint();
    }

    FontLoader {
        source: Qt.resolvedUrl("../assets/Mansalva-Regular.ttf")
        onStatusChanged: if (status === FontLoader.Ready) layer.redraw()
    }

    onAvailableChanged: if (available) loadImage(grain)
    onImageLoaded: redraw()
    onCrispChanged: redraw()
    onWChanged: redraw()
    onHChanged: redraw()

    function tooth(ctx: var, mode: string, amount: real): void {
        if (!isImageLoaded(grain))
            return;
        ctx.save();
        ctx.setTransform(1, 0, 0, 1, 0, 0);
        ctx.globalCompositeOperation = mode;
        ctx.globalAlpha = amount;
        for (let y = 0; y < height; y += 256)
            for (let x = 0; x < width; x += 256)
                ctx.drawImage(grain, x, y);
        ctx.restore();
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.scale(crisp, crisp);
        ctx.translate(bleed, bleed);
        const pen = new Pencil.Pencil(ctx, seed, tone);
        pen.finish = finish;
        const outline = sheet ? sheet(pen) : null;
        if (sketch)
            sketch(pen, outline);
        tooth(ctx, "destination-out", 0.85);
        tooth(ctx, "destination-out", 0.45);
        if (ink)
            ink(pen, outline);
        tooth(ctx, "destination-out", 0.35);
        if (outline) {
            // Slide the paper in under the drawing, then give it its grain.
            ctx.globalCompositeOperation = "destination-over";
            if (material === "glass") {
                pen.part(90).shine(outline, w, h, lip, glint);
                const body = ctx.createLinearGradient(0, 0, w * 0.6, h);
                [0, 0.55, 1].forEach((at, i) => body.addColorStop(at, tone.pane[i]));
                pen.fill(outline, body, 1);
            } else {
                pen.fill(outline, paper, material === "tracing" ? tone.veil : 1);
                tooth(ctx, "source-atop", (material === "tracing" ? 0.04 : 0.07) * tone.grain);
            }
        }
    }
}
