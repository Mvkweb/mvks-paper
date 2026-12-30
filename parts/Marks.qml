import QtQuick

// What is drawn on the sheet: the part that changes with the data.
Drawing {
    id: marks

    required property Sheet face

    w: face.w
    h: face.h
    crisp: face.crisp
    tone: face.tone
    bleed: 0
    transform: Scale { xScale: marks.face.stretchX; yScale: marks.face.stretchY }
}
