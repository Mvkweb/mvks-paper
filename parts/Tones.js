.pragma library

// What a style is drawn in. Every drawing takes its colours from one of these,
// so another paper is another entry here and not another set of faces.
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
    veil: 0.74,           // how much of the wall tracing paper hides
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
    veil: 0.88,
    grain: 3,
    drop: 1.35,
    lip: 0.34,
    glint: 0.13,
    pane: ["rgba(62,59,57,0.8)", "rgba(40,38,37,0.76)", "rgba(26,25,24,0.87)"],
    rim: "#141312",
    sides: ["#6d6862", "#8d8780"],
    front: ["#f6f2ea", "#c8c2b8"],
    cast: 0.17
});

// The other papers. Pencil and chalk stay the same, which is what keeps every
// one of them readable: the bar's words have one ink per style.
const LIGHT = {
    white: PAPER,
    cream: tint(PAPER, { sheet: "#f5ecd9", page: "#e8dcc3", loose: "#f0e5ce", slip: "#f8f0df", board: "#fbf5e8", marked: "#d3c19b",
        pane: ["rgba(255,250,236,0.72)", "rgba(248,238,214,0.54)", "rgba(236,222,190,0.66)"], front: ["#fffaee", "#e2d5b8"] }),
    kraft: tint(PAPER, { sheet: "#d2b48c", page: "#bf9f75", loose: "#c9aa80", slip: "#d8bc96", board: "#dfc6a3", marked: "#ab8a5e",
        pane: ["rgba(228,204,168,0.72)", "rgba(210,180,140,0.56)", "rgba(188,155,112,0.68)"], front: ["#ecd6b4", "#c4a478"], grain: 1.5, lip: 0.5, glint: 0.3 }),
    grey: tint(PAPER, { sheet: "#d3d3d1", page: "#bebebc", loose: "#c9c9c7", slip: "#dbdbd9", board: "#e2e2e0", marked: "#a6a6a3",
        pane: ["rgba(236,236,234,0.7)", "rgba(214,214,212,0.52)", "rgba(190,190,188,0.66)"], front: ["#f4f4f2", "#bdbdba"], grain: 1.3, lip: 0.7, glint: 0.4 })
};
const DARK = {
    charcoal: CHARCOAL,
    // Real black, so an OLED screen can leave the pixels off.
    oled: tint(CHARCOAL, { shade: "#000000", sheet: "#000000", page: "#000000", loose: "#000000", slip: "#0b0b0b", board: "#050505", marked: "#4a4642",
        pane: ["rgba(22,22,22,0.8)", "rgba(0,0,0,0.76)", "rgba(0,0,0,0.87)"], rim: "#000000", sides: ["#4c4844", "#6f6a64"], grain: 0 }),
    midnight: tint(CHARCOAL, { shade: "#070a10", sheet: "#232b3a", page: "#1a202c", loose: "#1f2634", slip: "#283142", board: "#1f2733", marked: "#4a5870",
        pane: ["rgba(52,64,86,0.8)", "rgba(30,38,52,0.76)", "rgba(18,23,33,0.87)"], rim: "#0d1119", sides: ["#55617a", "#78849c"] }),
    forest: tint(CHARCOAL, { shade: "#070b09", sheet: "#24332c", page: "#1a2620", loose: "#1f2d26", slip: "#2a3a32", board: "#203029", marked: "#48614f",
        pane: ["rgba(54,76,65,0.8)", "rgba(32,45,39,0.76)", "rgba(19,28,23,0.87)"], rim: "#0c120f", sides: ["#556b5f", "#788d81"] })
};

function tint(base, own) {
    return Object.freeze(Object.assign({}, base, own));
}

// The paper picked in the style's `colour` option.
function pick(dark, colour) {
    return dark ? DARK[colour] ?? CHARCOAL : LIGHT[colour] ?? PAPER;
}
