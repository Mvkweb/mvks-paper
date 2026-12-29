.pragma library

// What a style is drawn in. Every drawing takes its colours from one of these,
// so a second paper is a second entry here and not a second set of faces.
//
// `ink` draws and writes, `shade` is where no light falls. On white paper that
// is the same pencil; on dark paper the chalk is the light, so shade stays dark
// and Pencil.dim() and Sky.js know which of the two a mark is.

const PAPER = Object.freeze({
    dark: false,
    ink: "#1f1d1c",
    shade: "#1f1d1c",
    sheet: "#f8f6f3",
    page: "#ece8e2",      // the big sheets that others lie on
    loose: "#f4f1ec",     // previews, popups
    slip: "#faf8f5",      // tiles on a page
    board: "#fdfcfb",     // the calculator
    marked: "#c9c4bd",    // selected writing
    grain: 1,             // how much of the paper's tooth shows
    drop: 1,              // how dark a sheet's shadow is
    // Glass: its lip, its glints, and the pane from upper left to lower right.
    lip: 0.95,
    glint: 0.6,
    pane: ["rgba(255,255,255,0.7)", "rgba(250,249,247,0.5)", "rgba(238,236,233,0.64)"],
    // Words that stand up: outline, sides, and the front from top to foot.
    rim: "#1f1d1c",
    sides: ["#55504c", "#8f8a85"],
    front: ["#fffefc", "#ddd9d4"],
    cast: 0.085
});

const CHARCOAL = Object.freeze({
    dark: true,
    ink: "#ece7de",
    shade: "#0c0b0b",
    sheet: "#343230",
    page: "#282624",
    loose: "#2f2d2b",
    slip: "#393735",
    board: "#2e2d2c",
    marked: "#5a5550",
    grain: 3,
    drop: 1.35,
    lip: 0.34,
    glint: 0.13,
    pane: ["rgba(62,59,57,0.62)", "rgba(40,38,37,0.56)", "rgba(26,25,24,0.7)"],
    rim: "#141312",
    sides: ["#6d6862", "#8d8780"],
    front: ["#f6f2ea", "#c8c2b8"],
    cast: 0.17
});
