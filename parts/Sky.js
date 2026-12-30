.pragma library
.import "Pencil.js" as Pencil

// Things in the sky, each from a few strokes. `pen` is a Pencil.

function sun(pen, x, y, r) {
    pen.stroke(Pencil.circle(x, y, r, -0.6, 6.7, 22), 2, 0.92, 0.7, 0.06);
    pen.stroke(Pencil.circle(x, y, r * 1.03, 1.4, 5.4, 20), 1, 0.55, 1.1, 0.2);
    pen.hatch(Pencil.circle(x, y, r * 0.94, 0, 6.283, 24), -1.02, r * 0.22, 1.1, 0.4, r * 0.1);
    const rays = 14;
    for (let i = 0; i < rays; i++) {
        const a = i / rays * 6.283 + pen.around(0.07), from = r * 1.28 + pen.around(r * 0.05), to = r * (i % 2 ? 1.55 : 1.86) + pen.around(r * 0.1);
        pen.stroke([x + Math.cos(a) * from, y + Math.sin(a) * from, x + Math.cos(a) * to, y + Math.sin(a) * to], 1.9, 0.85, 0.3, 0.35);
    }
}

function star(pen, x, y, r) {
    pen.stroke([x - r, y, x + r, y + pen.around(0.6)], 1.2, 0.8, 0.1, 0.4);
    pen.stroke([x, y - r, x + pen.around(0.6), y + r], 1.2, 0.8, 0.1, 0.4);
}

function moon(pen, x, y, r) {
    const outer = Pencil.circle(x, y, r, -0.75, -4.6, 22);
    const n = outer.length, ax = outer[n - 2], ay = outer[n - 1], bx = outer[0], by = outer[1];
    const cx = x + r * 0.46, cy = y - r * 0.34;
    const a0 = Math.atan2(ay - cy, ax - cx), a1 = Math.atan2(by - cy, bx - cx);
    const back = Pencil.circle(cx, cy, Math.hypot(ax - cx, ay - cy), a0, ((a1 - a0) % 6.2832 + 6.2832) % 6.2832, 16);
    const shape = outer.concat(back);
    pen.hatch(shape, -1.02, Math.max(2.4, r * 0.13), 1.1, 0.55, 0.6);
    pen.stroke(outer, 2.2, 0.92, 0.5, 0.08);
    pen.stroke(back, 1.6, 0.85, 0.4, 0.1);
}

// The upper edge of a few circles side by side, closed by a flat belly.
function cloud(pen, x, y, w, dark) {
    const h = w * 0.5, puffs = [[0.16, 0.75, 0.155], [0.4, 0.42, 0.25], [0.66, 0.52, 0.2], [0.86, 0.78, 0.135]]
        .map(([a, b, c]) => [x + a * w + pen.around(w * 0.012), y + b * h, c * w]);
    const top = [], floor = y + h, count = Math.max(24, Math.round(w / 3));
    for (let i = 0; i <= count; i++) {
        const px = x + w * i / count;
        let py = floor;
        for (const [cx, cy, r] of puffs)
            if (Math.abs(px - cx) < r)
                py = Math.min(py, cy - Math.sqrt(r * r - (px - cx) * (px - cx)));
        top.push(px, py);
    }
    const shape = top.concat([x + w, floor, x, floor]);
    const c = pen.ctx;
    // Whatever was drawn behind the cloud is rubbed out first.
    c.globalCompositeOperation = "destination-out";
    pen.fill(shape, "black", 1);
    c.globalCompositeOperation = "source-over";
    // The pencil shades its belly, chalk catches the light on its back.
    const chalk = pen.tone.dark;
    const belly = chalk ? top.concat(top.map((v, i) => i % 2 ? Math.min(floor, v + h * (dark ? 0.16 : 0.42)) : v).reduce((all, v, i, l) => i % 2 ? [l[i - 1], v].concat(all) : all, [])) : top.map((v, i) => i % 2 ? Math.max(v + h * 0.12, floor - h * (dark ? 0.62 : 0.34)) : v).concat([x + w, floor, x, floor]);
    pen.hatch(belly, -1.02, Math.max(2.6, w * (chalk && !dark ? 0.028 : 0.035)), 1.4, dark ? 0.8 : chalk ? 0.9 : 0.6, 1.5);
    if (dark && !chalk)
        pen.hatch(belly, -0.5, Math.max(4, w * 0.06), 1, 0.45, 1);
    pen.stroke(top, 2.7, 0.96, 0.5, 0.05);
    pen.stroke(top.map((v, i) => v + (i % 2 ? -1.1 : 0.9)), 1, 0.5, 0.9, 0.15);
    pen.stroke([x + w * 0.03, floor, x + w * 0.5, floor + pen.around(1), x + w * 0.98, floor], 2.2, 0.9, 0.6, 0.1);
}

function fall(pen, x, y, w, h, snow) {
    const n = Math.round(w * h / (snow ? 210 : 120));
    for (let i = 0; i < n; i++) {
        // One per cell of a loose grid, so the drops never clump.
        const px = x + (i * 0.618 % 1) * w + pen.around(2), py = y + (i + pen.rnd() * 0.7) / n * h;
        if (snow) {
            for (let k = 0; k < 3; k++) {
                const a = k * 1.047 + 0.3, r = 2.7;
                pen.stroke([px - Math.cos(a) * r, py - Math.sin(a) * r, px + Math.cos(a) * r, py + Math.sin(a) * r], 1.1, 0.8, 0, 0.2);
            }
        } else {
            const l = 5 + pen.rnd() * 6;
            pen.stroke([px + l * 0.32, py - l / 2, px - l * 0.32, py + l / 2], 1.4, 0.75, 0.1, 0.35);
        }
    }
}

function bolt(pen, x, y, s) {
    const p = [x + s * 0.3, y, x - s * 0.18, y + s * 0.62, x + s * 0.1, y + s * 0.6, x - s * 0.16, y + s * 1.2, x + s * 0.44, y + s * 0.42, x + s * 0.14, y + s * 0.44, x + s * 0.44, y];
    pen.fill(p, pen.tone.ink, 0.88);
    for (let i = 0; i < p.length - 2; i += 2)
        pen.edge(p[i], p[i + 1], p[i + 2], p[i + 3], 1.4, 0.9, 1, 1);
}

// A ridge of peaks along the foot of the scene, snow above the zigzags.
function mountains(pen, x, y, w, h) {
    const peaks = [[0.2, 0.62], [0.5, 1], [0.8, 0.72]], line = [x, y + h];
    peaks.forEach(([at, up], i) => {
        line.push(x + w * at, y + h - h * up);
        if (i < 2)
            line.push(x + w * (at + peaks[i + 1][0]) / 2, y + h - h * 0.3);
    });
    line.push(x + w, y + h);
    const c = pen.ctx;
    c.globalCompositeOperation = "destination-out";
    pen.fill(line, "black", 1);
    c.globalCompositeOperation = "source-over";
    for (const [at, up] of peaks) {
        const px = x + w * at, py = y + h - h * up, run = w * 0.17 * up, drop = h * up;
        // The side away from the light, below a ragged snow line.
        const snow = [px, py, px + run * 0.42, py + drop * 0.42, px + run * 0.2, py + drop * 0.36, px + run * 0.12, py + drop * 0.55, px - run * 0.02, py + drop * 0.34];
        pen.hatch([px, py + drop * 0.34, px + run * 0.12, py + drop * 0.55, px + run * 0.2, py + drop * 0.36, px + run * 0.42, py + drop * 0.42, px + run, y + h, px + run * 0.1, y + h],
            -1.02, pen.tone.dark ? 5 : 2.8, pen.tone.dark ? 1 : 1.5, pen.tone.dark ? 0.3 : 0.8, 1);
        // On dark paper the snow and the slope in the light are what is drawn.
        if (pen.tone.dark)
            pen.hatch([px, py + 2, px + run * 0.12, py + drop * 0.5, px - run * 0.02, py + drop * 0.34, px - run * 0.2, py + drop * 0.5, px - run * 0.36, py + drop * 0.38],
                -0.8, 2, 1.3, 0.8, 0.5);
        pen.stroke(snow.slice(2).concat([px - run * 0.2, py + drop * 0.5, px - run * 0.36, py + drop * 0.38]), 1.2, 0.7, 0.2, 0.1);
    }
    for (let i = 0; i < line.length - 2; i += 2)
        pen.edge(line[i], line[i + 1], line[i + 2], line[i + 3], 2.6, 0.96, 1.5, 2);
    pen.edge(x - 4, y + h, x + w + 4, y + h, 1.4, 0.75, 4, 2);
}

// The whole scene for a Weather.describe() result, in a box.
function scene(pen, sky, x, y, w, h, ridge) {
    const low = ridge ? h * 0.36 : 0, s = Math.min(w, (h - low) * 1.45), cx = x + w / 2;
    const wet = sky.scene >= 3, cloudy = sky.clouds > 0.5;
    if (sky.scene === 0)
        sun(pen, cx + (cloudy ? s * 0.16 : 0), y + s * 0.34, s * (cloudy ? 0.145 : 0.17));
    if (sky.scene === 1) {
        moon(pen, cx + (cloudy ? s * 0.16 : 0), y + s * 0.3, s * 0.2);
        for (const [a, b, r] of [[0.1, 0.16, 3.4], [0.24, 0.42, 2.4], [0.86, 0.12, 3], [0.94, 0.46, 2.2]])
            star(pen, x + w * a, y + s * 0.66 * b + 3, r);
    }
    if (ridge)
        mountains(pen, x, y + h - low, w, low);
    if (sky.clouds > 0 && !wet && sky.scene !== 2)
        cloud(pen, cx - s * (cloudy ? 0.42 : 0.46), y + s * (cloudy ? 0.28 : 0.4), s * (cloudy ? 0.62 : 0.4), false);
    if (sky.scene >= 2) {
        const cw = s * 0.92;
        cloud(pen, cx - cw * 0.1, y + s * 0.02, cw * 0.55, false);
        cloud(pen, cx - cw * 0.56, y + s * 0.09, cw, wet);
        const from = y + s * 0.09 + cw * 0.5 + 5;
        if (wet)
            fall(pen, cx - cw * 0.46, from, cw * 0.88, Math.max(12, y + h - low * 0.45 - from), sky.scene === 4);
        if (sky.scene === 5)
            bolt(pen, cx + cw * 0.05, from - 3, s * 0.2);
    }
}

// The same sky at the size of a letter, for the hours.
function glyph(pen, sky, x, y) {
    if (sky.scene === 0)
        sun(pen, x, y, sky.clouds > 0.5 ? 4 : 4.8);
    else if (sky.scene === 1)
        moon(pen, x, y, 7);
    if (sky.scene >= 2 || sky.clouds > 0.5) {
        cloud(pen, x - 10, y - 6 + (sky.scene < 2 ? 3 : 0), 20, sky.scene >= 3);
        for (let i = 0; i < 3 && sky.scene >= 3; i++) {
            const px = x - 5 + i * 5;
            pen.stroke([px + 1, y + 7, px - 1, y + 11], sky.scene === 4 ? 2.2 : 1.4, 0.85, 0, 0.3);
        }
    }
}
