import QtQuick

// The sheet a widget is drawn on, lifted off the wall by its shadow. Painted
// once, and again only when its size or material changes.
Drawing {
    id: ground

    required property Sheet face
    property int ear: 15          // folded corner
    property int corner: 22       // of the glass pane
    property int reach: 26        // how far the shadow strays
    property var marks: null      // drawn on it: rules, stacked sheets

    w: face.w
    h: face.h
    crisp: face.crisp
    tone: face.tone
    bleed: Math.min(30, reach + 4)
    material: face.material
    finish: face.finish
    transform: Scale { xScale: ground.face.stretchX; yScale: ground.face.stretchY }
    sheet: pen => face.glass ? pen.pane(w, h, corner) : pen.sheet(w, h, ear)
    sketch: (pen, outline) => {
        pen.part(1).shadow(outline, reach);
        pen.part(2);
        if (face.glass)
            pen.rim(outline);
        else
            pen.outline();
        if (marks)
            marks(pen);
    }
}
