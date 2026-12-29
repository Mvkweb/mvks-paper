.pragma library
.import "Tones.js" as Tones

// A small drawing hand. Every mark is a filled, tapered
// shape so its pressure varies along the way, the way graphite does. Marks are
// seeded: the same widget always comes out as the same drawing, and a repaint
// for new data never makes the untouched lines jump.

// Digits as one continuous movement of the pen, in a box 0.6 wide and 1 high.
const DIGITS = {
    "0": [[.38,.03,.17,.14,.05,.46,.09,.8,.27,.98,.47,.86,.57,.52,.5,.17,.34,.02]],
    "1": [[.1,.26,.25,.14,.37,.01], [.37,.01,.35,.5,.36,.99]],
    "2": [[.06,.25,.17,.06,.39,.03,.52,.2,.45,.45,.24,.72,.03,.95], [.03,.95,.28,.92,.6,.95]],
    "3": [[.08,.13,.28,.02,.48,.13,.45,.34,.22,.46], [.22,.46,.48,.52,.56,.75,.38,.97,.15,.96,.03,.83]],
    "4": [[.36,.02,.2,.36,.02,.68], [.02,.68,.3,.66,.62,.64], [.44,.36,.43,.7,.41,1]],
    "5": [[.55,.04,.34,.05,.15,.06], [.15,.06,.13,.24,.09,.45], [.09,.45,.3,.37,.52,.49,.55,.75,.36,.96,.05,.92]],
    "6": [[.49,.03,.24,.2,.07,.5,.07,.8,.26,.98,.48,.88,.55,.67,.38,.5,.18,.56,.08,.75]],
    "7": [[.04,.08,.3,.06,.57,.04], [.57,.04,.37,.46,.23,1]],
    "8": [[.47,.16,.29,.02,.11,.16,.2,.37,.43,.57,.53,.79,.31,.98,.07,.83,.15,.58,.41,.36,.48,.14]],
    "9": [[.52,.2,.31,.03,.08,.2,.12,.45,.34,.51,.51,.3,.52,.2], [.52,.2,.49,.6,.35,1]],
    "-": [[.1,.52,.3,.5,.52,.52]]
};

function random(seed) {
    let a = seed | 0;
    return () => {
        a = (a + 0x6D2B79F5) | 0;
        let t = Math.imul(a ^ (a >>> 15), 1 | a);
        t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
}

// Catmull-Rom through flat [x, y, x, y…] points, sampled about every `step` px.
function curve(p, step) {
    const n = p.length / 2, out = [];
    for (let i = 0; i < n - 1; i++) {
        const a = Math.max(0, i - 1) * 2, b = i * 2, c = b + 2, d = Math.min(n - 1, i + 2) * 2;
        const count = Math.max(1, Math.ceil(Math.hypot(p[c] - p[b], p[c + 1] - p[b + 1]) / step));
        for (let k = 0; k < count; k++) {
            const t = k / count, t2 = t * t, t3 = t2 * t;
            for (let o = 0; o < 2; o++)
                out.push(0.5 * (2 * p[b + o] + (p[c + o] - p[a + o]) * t
                    + (2 * p[a + o] - 5 * p[b + o] + 4 * p[c + o] - p[d + o]) * t2
                    + (3 * p[b + o] - p[a + o] - 3 * p[c + o] + p[d + o]) * t3));
        }
    }
    out.push(p[2 * n - 2], p[2 * n - 1]);
    return out;
}

function circle(cx, cy, r, from, turn, count) {
    const out = [];
    for (let i = 0; i <= count; i++) {
        const a = from + turn * i / count;
        out.push(cx + Math.cos(a) * r, cy + Math.sin(a) * r);
    }
    return out;
}

// The same outline the other way round. Sheets run clockwise, which is how the
// light on glass finds their inside.
function reversed(p) {
    const out = [];
    for (let i = p.length - 2; i >= 0; i -= 2)
        out.push(p[i], p[i + 1]);
    return out;
}

class Pencil {
    constructor(ctx, seed, tone) {
        this.ctx = ctx;
        this.seed = seed;
        this.rnd = random(seed);
        this.tone = tone ?? Tones.PAPER;
        this.color = this.tone.ink; // white for the lights on a glass sheet
        this.halo = false;  // lay down only the paper around the words
        this.finish = "clean"; // how sheets are edged: "uneven" and "framed" too
    }

    // Start a part that must look the same whatever was drawn before it.
    part(n) {
        this.rnd = random(this.seed * 131 + n * 7919);
        return this;
    }

    around(amount) {
        return (this.rnd() * 2 - 1) * amount;
    }

    shape(p) {
        const c = this.ctx;
        c.beginPath();
        c.moveTo(p[0], p[1]);
        for (let i = 2; i < p.length; i += 2)
            c.lineTo(p[i], p[i + 1]);
        c.closePath();
    }

    fill(p, color, alpha) {
        this.ctx.globalAlpha = alpha ?? 1;
        this.ctx.fillStyle = color;
        this.shape(p);
        this.ctx.fill();
        this.ctx.globalAlpha = 1;
    }

    // One mark through the points. `sway` is how far the hand drifts off them;
    // `tip` is how much of each end thins out (0 blunt, 0.5 a flick).
    stroke(points, width, alpha, sway, tip) {
        const p = curve(points, 5), n = p.length / 2;
        if (n < 2)
            return;
        const f1 = 1 + this.rnd() * 1.6, a1 = this.rnd() * 6.28, a2 = this.rnd() * 6.28;
        const drift = sway ?? 0.7, end = tip ?? 0.16;
        const left = [], right = [];
        for (let i = 0; i < n; i++) {
            const t = i / (n - 1), j = Math.max(0, i - 1) * 2, k = Math.min(n - 1, i + 1) * 2;
            let dx = p[k] - p[j], dy = p[k + 1] - p[j + 1];
            const l = Math.hypot(dx, dy) || 1;
            dx /= l;
            dy /= l;
            const off = drift * (Math.sin(t * 6.28 * f1 + a1) * 0.7 + Math.sin(t * 17 + a2) * 0.3);
            const press = 0.8 + 0.2 * Math.sin(t * 9 * f1 + a2);
            const thin = end > 0 ? Math.min(1, 0.22 + Math.min(t, 1 - t) / end) : 1;
            const w = width * press * thin / 2;
            const x = p[i * 2] - dy * off, y = p[i * 2 + 1] + dx * off;
            left.push(x - dy * w, y + dx * w);
            right.unshift(x + dy * w, y - dx * w);
        }
        this.fill(left.concat(right), this.color, alpha);
    }

    // A straight edge that runs past both ends, drawn again a little beside itself.
    edge(x1, y1, x2, y2, width, alpha, over, passes) {
        const l = Math.hypot(x2 - x1, y2 - y1) || 1, dx = (x2 - x1) / l, dy = (y2 - y1) / l;
        for (let i = 0; i < (passes ?? 2); i++) {
            const a = over * (0.3 + this.rnd()), b = over * (0.3 + this.rnd()), s = i ? 1.1 : 0.3;
            const bow = this.around(l * 0.004);
            this.stroke([
                x1 - dx * a + this.around(s), y1 - dy * a + this.around(s),
                (x1 + x2) / 2 - dy * bow, (y1 + y2) / 2 + dx * bow,
                x2 + dx * b + this.around(s), y2 + dy * b + this.around(s)
            ], width * (i ? 0.62 : 1), alpha * (i ? 0.6 : 1), 0.5, 0.12);
        }
    }

    // Parallel flicks inside a polygon. Each line has its own seed, so a
    // changing outline only changes the ends of the lines it touches.
    // `ragged` lets the ends fall short or run over by that many pixels.
    hatch(poly, angle, gap, width, alpha, ragged) {
        const ca = Math.cos(angle), sa = Math.sin(angle), n = poly.length / 2;
        let low = Infinity, high = -Infinity;
        for (let i = 0; i < n; i++) {
            const v = poly[i * 2 + 1] * ca - poly[i * 2] * sa;
            low = Math.min(low, v);
            high = Math.max(high, v);
        }
        const c = this.ctx, salt = this.seed * 31;
        c.fillStyle = this.color;
        for (let i = Math.floor(low / gap); i * gap < high; i++) {
            const r = random(salt + i * 977);
            const v = (i + (r() - 0.5) * 0.55) * gap, hits = [];
            for (let k = 0; k < n; k++) {
                const a = k * 2, b = (k + 1) % n * 2;
                const va = poly[a + 1] * ca - poly[a] * sa, vb = poly[b + 1] * ca - poly[b] * sa;
                if ((va <= v) !== (vb <= v)) {
                    const t = (v - va) / (vb - va);
                    hits.push((poly[a] + (poly[b] - poly[a]) * t) * ca + (poly[a + 1] + (poly[b + 1] - poly[a + 1]) * t) * sa);
                }
            }
            hits.sort((x, y) => x - y);
            const heavy = 0.65 + r() * 0.35, lean = (r() - 0.5) * gap * 0.5;
            const e1 = (r() - 0.5) * ragged * 2, e2 = (r() - 0.5) * ragged * 2;
            for (let k = 0; k + 1 < hits.length; k += 2) {
                const u1 = hits[k] + e1, u2 = hits[k + 1] + e2;
                if (u2 - u1 < 1)
                    continue;
                const w = width / 2;
                c.globalAlpha = alpha * heavy;
                this.shape([
                    u1 * ca - (v - w) * sa, u1 * sa + (v - w) * ca,
                    u2 * ca - (v + lean - w * 0.35) * sa, u2 * sa + (v + lean - w * 0.35) * ca,
                    u2 * ca - (v + lean + w * 0.35) * sa, u2 * sa + (v + lean + w * 0.35) * ca,
                    u1 * ca - (v + w) * sa, u1 * sa + (v + w) * ca
                ]);
                c.fill();
            }
        }
        c.globalAlpha = 1;
    }

    // Hatching for a side the light doesn't reach.
    dim(poly, angle, gap, width, alpha, ragged) {
        this.color = this.tone.shade;
        this.hatch(poly, angle, gap, width, alpha, ragged);
        this.color = this.tone.ink;
    }

    // Inked numerals: a heavy mark, then two quick corrections over it.
    // Returns the width they took.
    number(text, x, y, height, weight) {
        const step = height * 0.72;
        let at = x;
        for (let i = 0; i < text.length; i++) {
            const one = text[i] === "1";
            const lift = this.around(height * 0.015), lean = 0.05;
            for (const s of DIGITS[text[i]] ?? DIGITS["-"]) {
                const base = [];
                for (let k = 0; k < s.length; k += 2)
                    base.push(at + (s[k] - (one ? 0.06 : 0)) * height + (0.5 - s[k + 1]) * height * lean, y + s[k + 1] * height + lift);
                this.stroke(base, weight, 0.96, 0.25, 0.1);
                for (let pass = 0; pass < 2; pass++) {
                    const dx = this.around(weight * 0.42), dy = this.around(weight * 0.42);
                    this.stroke(base.map((v, k) => v + (k % 2 ? dy : dx)), weight * 0.42, 0.75, weight * 0.14, 0.3);
                }
            }
            at += one ? height * 0.5 : step;
        }
        return at - x - height * 0.12;
    }

    // Lettering. `align` is "left", "center" or "right"; y is the baseline.
    text(value, x, y, size, alpha, align) {
        const c = this.ctx;
        c.font = `${size}px "Mansalva"`;
        c.textAlign = align ?? "left";
        c.textBaseline = "alphabetic";
        if (this.halo) {
            c.strokeStyle = this.tone.sheet;
            c.lineJoin = "round";
            c.lineWidth = Math.max(6, size * 0.36);
            c.strokeText(value, x, y);
            return;
        }
        c.fillStyle = this.tone.ink;
        c.globalAlpha = alpha ?? 0.9;
        c.fillText(value, x, y);
        c.globalAlpha = 1;
    }

    // Words with no sheet under them: first the paper around all of them,
    // then the ink, so no line's paper covers the next one's writing.
    cutout(bare, draw) {
        for (const halo of bare ? [true, false] : [false]) {
            this.halo = halo;
            draw(alpha => bare ? Math.max(0.72, alpha) : alpha);
        }
    }

    // Shorten with an ellipsis so lettering never runs off its sheet.
    fit(value, size, room) {
        this.ctx.font = `${size}px "Mansalva"`;
        if (this.ctx.measureText(value).width <= room)
            return value;
        while (value.length > 1 && this.ctx.measureText(value + "…").width > room)
            value = value.slice(0, -1);
        return value.trim() + "…";
    }

    // Break lettering into at most `most` lines, the last one shortened.
    wrap(value, size, room, most) {
        this.ctx.font = `${size}px "Mansalva"`;
        const wide = v => this.ctx.measureText(v).width > room, lines = [];
        // Text without spaces (Japanese, say) may break anywhere.
        const parts = value.trim().split(/(\s+)/).reduce((all, p) => all.concat(wide(p) ? Array.from(p) : [p]), []);
        let line = "", at = 0;
        for (; at < parts.length; at++) {
            if (line.trim() && wide(line + parts[at])) {
                if (lines.length === most - 1)
                    break;
                lines.push(line.trim());
                line = "";
            }
            line += line || parts[at].trim() ? parts[at] : "";
        }
        const rest = (line + parts.slice(at).join("")).trim();
        return rest ? lines.concat(this.fit(rest, size, room)) : lines;
    }

    // A sheet that never lies quite flat: corners a touch out of square and
    // edges bowed. `ear` folds the top right corner down by that many pixels.
    // Returns the outline; `edges` keeps each side for outline().
    sheet(w, h, ear) {
        const j = Math.min(3, h * 0.02), e = ear ?? 0;
        const tl = [this.around(j), this.around(j)], tr = [w + this.around(j), this.around(j)];
        const br = [w + this.around(j), h + this.around(j)], bl = [this.around(j), h + this.around(j)];
        const side = (a, b) => {
            const dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy) || 1;
            const bow = this.around(Math.min(3.2, l * 0.014)), at = 0.35 + this.rnd() * 0.3;
            return curve([a[0], a[1], a[0] + dx * at - dy / l * bow, a[1] + dy * at + dx / l * bow, b[0], b[1]], 24);
        };
        const cut = [tr[0] - e, tr[1]], down = [tr[0], tr[1] + e * 0.9];
        this.edges = [side(tl, e ? cut : tr), side(e ? down : tr, br), side(br, bl), side(bl, tl)];
        this.ear = e ? [cut[0], cut[1], down[0], down[1], tr[0] - e * 0.94, tr[1] + e * 1.02] : null;
        return [].concat(...this.edges);
    }

    // How far a tear strays from the line it follows, for each point along it:
    // long pulls, short ones, and the fibres that come out last.
    tear(count, step, amount) {
        const out = new Array(count).fill(0);
        for (const [far, part] of [[70, 0.5], [17, 0.32], [6, 0.2]]) {
            const every = far / step, knots = [];
            for (let i = 0; i <= count / every + 2; i++)
                knots.push(this.around(1));
            for (let i = 0; i < count; i++) {
                const at = i / every, k = Math.floor(at), t = at - k, e = t * t * (3 - 2 * t);
                out[i] += (knots[k] * (1 - e) + knots[k + 1] * e) * part * amount;
            }
        }
        return out;
    }

    // The same line drawn by a less steady hand: pushed off its path by up to
    // `amount` pixels, now this way, now that.
    wander(points, amount) {
        const p = curve(points, 3), n = p.length / 2, off = this.tear(n, 3, amount), out = [];
        for (let i = 0; i < n; i++) {
            const a = Math.max(0, i - 1) * 2, b = Math.min(n - 1, i + 1) * 2;
            const dx = p[b] - p[a], dy = p[b + 1] - p[a + 1], l = Math.hypot(dx, dy) || 1;
            out.push(p[i * 2] - dy / l * off[i], p[i * 2 + 1] + dx / l * off[i]);
        }
        return out;
    }

    // An uneven line all the way round, gone over once more.
    trace(points, width, alpha, amount) {
        this.stroke(this.wander(points, amount), width, alpha, 0.2, 0.01);
        this.stroke(this.wander(points, amount * 1.25), width * 0.45, alpha * 0.5, 0.2, 0.02);
    }

    // The framed sheet: its line stands a little inside the cut, and stops at
    // the folded corner.
    frame() {
        const [top, right, foot] = this.edges, q = 3, e = this.ear ? this.ear[2] - this.ear[0] : 0;
        const x1 = top[0], y1 = top[1], x2 = right[right.length - 2], y2 = foot[1];
        const d = Math.min(x2 - x1, y2 - y1) < 100 ? 4 : 6;
        const l = x1 + d, t = y1 + d, r = x2 - d, b = y2 - d, cx = (l + r) / 2, cy = (t + b) / 2;
        const ring = [r, cy, r, b - q, r - q, b, cx, b, l + q, b, l, b - q, l, cy, l, t + q, l + q, t, cx, t];
        const all = e ? [r, t + e + 1].concat(ring, [r - e - 1, t]) : [r - q, t, r, t + q].concat(ring, [r - q, t]);
        // Close together, so the corners stay corners.
        const line = [];
        for (let i = 0; i + 3 < all.length; i += 2) {
            const n = Math.max(1, Math.round(Math.hypot(all[i + 2] - all[i], all[i + 3] - all[i + 1]) / 8));
            for (let k = 0; k < n; k++)
                line.push(all[i] + (all[i + 2] - all[i]) * k / n, all[i + 1] + (all[i + 3] - all[i + 1]) * k / n);
        }
        this.trace(line.concat(all.slice(-2)), 1.8, 0.85, 2.2);
    }

    // Graphite rubbed around a cut shape so it lifts off the wall: a dark
    // seam on the lower right, then loose diagonal flicks that thin out the
    // further they stray. The inside is lifted clean afterwards.
    shadow(poly, reach) {
        const c = this.ctx, n = poly.length / 2;
        this.color = this.tone.shade;
        for (let i = 0; i < 9; i++)
            this.fill(poly.map((v, k) => v + (k % 2 ? 0.95 : 0.75) * i), this.tone.shade, 0.055 * this.tone.drop);
        let total = 0;
        for (let i = 0; i < n; i++) {
            const a = i * 2, b = (i + 1) % n * 2;
            total += Math.hypot(poly[b] - poly[a], poly[b + 1] - poly[a + 1]);
        }
        let cluster = 0, heavy = 1;
        for (let i = 0; i < n; i++) {
            const a = i * 2, b = (i + 1) % n * 2;
            const dx = poly[b] - poly[a], dy = poly[b + 1] - poly[a + 1], l = Math.hypot(dx, dy);
            if (l < 0.5)
                continue;
            // Outward normal; `lit` runs from 1 at the lower right to 0 up left.
            const nx = dy / l, ny = -dx / l, lit = Math.max(0, Math.min(1, (nx * 0.62 + ny * 0.78) * 0.62 + 0.45));
            const count = l * (0.12 + 0.27 * lit);
            for (let k = 0; k < count; k++) {
                if (--cluster < 0) {
                    cluster = 8 + this.rnd() * 16;
                    heavy = 0.45 + this.rnd() * 0.55;
                }
                const t = this.rnd(), far = Math.pow(this.rnd(), 1.9) * reach * (0.35 + 0.65 * lit) * (0.6 + heavy * 0.4);
                const x = poly[a] + dx * t + nx * far, y = poly[a + 1] + dy * t + ny * far;
                const angle = -0.98 + this.around(0.05), half = reach * (0.3 + 0.5 * this.rnd()) * (0.55 + lit * 0.45);
                const ux = Math.cos(angle) * half, uy = Math.sin(angle) * half, bend = this.around(0.5);
                this.stroke([x + ux, y + uy, x + bend, y + bend, x - ux, y - uy], 0.8 + this.rnd() * 0.5,
                    (0.36 * lit + 0.1) * heavy * (1 - 0.72 * far / reach), 0.15, 0.3);
            }
        }
        // Kept close to the edge: the darkest pass, where the paper touches.
        const near = poly.map((v, k) => v + (k % 2 ? 4.2 : 3.4));
        this.hatch(near, -0.98, 2.6, 1.1, 0.34, 2);
        this.color = this.tone.ink;
        c.globalCompositeOperation = "destination-out";
        this.fill(poly, "black", 1);
        c.globalCompositeOperation = "source-over";
    }

    // Trace the sheet() just cut: sides overshoot their corners, the lower
    // right ones pressed harder and gone over again.
    outline() {
        const uneven = this.finish === "uneven";
        if (this.finish === "framed")
            this.frame();
        else this.edges.forEach((side, i) => {
            const near = i === 1 || i === 2, n = side.length;
            const run = (from, to, over) => [side[to] + (side[to] - side[from]) * over / 24, side[to + 1] + (side[to + 1] - side[from + 1]) * over / 24];
            for (let pass = 0; pass < (near ? 3 : 2); pass++) {
                const over = i === 0 && this.ear ? 0 : 2 + this.rnd() * 6, s = pass ? 1.2 : 0.2;
                const line = run(2, 0, 2 + this.rnd() * 6).concat(side, run(n - 4, n - 2, over));
                const ox = this.around(s), oy = this.around(s);
                const way = line.map((v, k) => v + (k % 2 ? oy : ox));
                this.stroke(uneven ? this.wander(way, pass ? 3.6 : 2.8) : way, pass ? 1.1 : near ? 2.5 : 1.8,
                    pass ? 0.5 : near ? 0.9 : 0.72, pass ? 1.1 : 0.4, 0.1);
            }
        });
        if (this.ear) {
            const e = this.ear;
            this.hatch(e, -1.02, 2.6, 1, 0.55, 0.5);
            this.edge(e[0], e[1], e[2], e[3], 1.4, 0.85, 1.5, 2);
            this.edge(e[2], e[3], e[4], e[5], 1.2, 0.7, 1, 1);
            this.edge(e[4], e[5], e[0], e[1], 1.2, 0.7, 1, 1);
        }
    }

    // A pane with rounded corners, for the glass sheet.
    pane(w, h, r) {
        const p = [], bow = [0, 1, 2, 3].map(() => this.around(1.1));
        [[w - r, r, -1.5708], [w - r, h - r, 0], [r, h - r, 1.5708], [r, r, 3.1416]].forEach(([x, y, from], i) => {
            p.push(...circle(x, y, r + this.around(0.7), from, 1.5708, 6));
            const long = (i % 2 ? w : h) - r * 2, dx = [0, -1, 0, 1][i], dy = [1, 0, -1, 0][i], n = Math.round(long / 9);
            for (let k = 1; k < n; k++) {
                const t = k / n, off = bow[i] * Math.sin(t * 3.1416);
                p.push(x + [r, 0, -r, 0][i] + dx * long * t + dy * off, y + [0, r, 0, -r][i] + dy * long * t - dx * off);
            }
        });
        this.edges = null;
        return curve(p.concat(p.slice(0, 2)), 6);
    }

    // Trace a pane: one closed line, gone over again, then pressed harder
    // along the lower right where the glass is thick.
    rim(poly) {
        if (this.finish === "framed") {
            this.stroke(poly, 0.8, 0.5, 0.4, 0.02);
            this.trace(this.inset(poly, 6), 1.7, 0.85, 1.8);
            return;
        }
        if (this.finish === "uneven")
            poly = this.wander(poly, 2.4);
        const n = poly.length / 2, low = [];
        this.stroke(poly, 1.8, 0.88, 0.4, 0.02);
        this.stroke(poly, 0.8, 0.4, 1.3, 0.05);
        let from = 0, best = -Infinity;
        for (let i = 0; i < n; i++) {
            const v = poly[i * 2] - poly[i * 2 + 1];
            if (v > best) {
                best = v;
                from = i;
            }
        }
        for (let i = 0; i < n * 0.52; i++) {
            const k = (from + i) % (n - 1) * 2;
            low.push(poly[k], poly[k + 1]);
        }
        this.stroke(low, 2.5, 0.88, 0.4, 0.2);
    }

    // The outline moved inwards by d. Good enough for these convex shapes.
    inset(poly, d) {
        const n = poly.length / 2, out = [];
        for (let i = 0; i < n; i++) {
            const a = (i + n - 2) % n * 2, b = (i + 2) % n * 2;
            const dx = poly[b] - poly[a], dy = poly[b + 1] - poly[a + 1], l = Math.hypot(dx, dy) || 1;
            out.push(poly[i * 2] - dy / l * d, poly[i * 2 + 1] + dx / l * d);
        }
        return out;
    }

    // Light on glass, laid under the writing: a bright lip just inside the
    // edge, two slanting glints, and a faint shade gathered at the lower right.
    // `wide` is how wide the lip is, `from` where the glints start.
    shine(poly, w, h, wide, from) {
        const c = this.ctx, lip = this.inset(poly, wide * 0.9), size = Math.min(w, h);
        c.save();
        this.shape(poly);
        c.clip();
        this.stroke(this.inset(poly, wide * 1.85), 0.8, 0.26, 0.7, 0.05);
        this.color = "#ffffff";
        this.stroke(lip, wide, this.tone.lip, 0.3, 0.02);
        for (const [at, broad] of [[0.34, 0.2], [0.68, 0.07]]) {
            const x = from + size * at, t = size * broad;
            this.hatch([x + size * 0.62, 0, x + size * 0.62 + t, 0, x + t - size * 0.1, size * 1.24, x - size * 0.1, size * 1.24], -1.05, 2.3, 2, this.tone.glint, 5);
        }
        this.color = this.tone.ink;
        c.restore();
    }

    // A paperclip over the top edge, bent from one length of wire.
    clip(x, y, size) {
        const k = size / 40, lean = 0.22;
        const wire = [6,14, 6,32, 10,37, 14,32, 14,6, 8,0, 2,6, 2,36, 9,44, 17,36, 17,12];
        const at = (dx, dy) => wire.map((v, i) => {
            const px = wire[i & ~1] * k, py = wire[i | 1] * k;
            return i % 2 ? y + py + px * lean + dy : x + px - py * lean + dx;
        });
        this.stroke(at(1.6, 1.8), 2.2, 0.3, 0.2, 0.05);
        this.stroke(at(0, 0), 2, 0.95, 0.25, 0.04);
        this.stroke(at(0.5, -0.3), 0.8, 0.6, 0.6, 0.04);
    }

    // A pencil box filled to `level` with crossed hatching.
    bar(x, y, w, h, level) {
        const fill = Math.max(0, Math.min(1, level)) * w;
        if (fill > 1) {
            const box = [x, y, x + fill, y, x + fill, y + h, x, y + h];
            this.fill(box, this.tone.ink, 0.16);
            this.hatch(box, -1.02, 2.4, 1.25, 0.85, 0.8);
            this.hatch(box, -0.5, 4.2, 0.9, 0.5, 0.5);
            this.stroke([x + fill, y - 1.5, x + fill, y + h + 1.5], 1.5, 0.9, 0.2, 0.1);
        }
        this.edge(x, y, x + w, y, 1.3, 0.75, 2.5, 1);
        this.edge(x + w, y, x + w, y + h, 1.3, 0.75, 1.5, 1);
        this.edge(x + w, y + h, x, y + h, 1.4, 0.8, 2.5, 2);
        this.edge(x, y + h, x, y, 1.3, 0.75, 1.5, 1);
    }
}
