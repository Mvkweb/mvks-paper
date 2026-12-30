#!/usr/bin/env python3
"""Draw the bar's icons as small pencil sketches (icons/*.svg).

Every icon is a list of strokes on a 24 x 24 sheet. A stroke becomes a filled
shape whose width follows the pressure of the hand, and is gone over a second
time a hair beside itself. Seeded by name, so the same icon always comes out.
"""

from __future__ import annotations

import math
import random
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "icons"


def curve(p, step=0.8):
    """Catmull-Rom through the points."""
    out = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(0, i - 1)], p[i], p[i + 1], p[min(len(p) - 1, i + 2)]
        n = max(1, math.ceil(math.dist(b, c) / step))
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b[o] + (c[o] - a[o]) * t + (2 * a[o] - 5 * b[o] + 4 * c[o] - d[o]) * t**2
                                    + (3 * b[o] - a[o] - 3 * c[o] + d[o]) * t**3) for o in (0, 1)))
    return out + [p[-1]]


def straight(p, step=0.8):
    out = []
    for a, b in zip(p, p[1:]):
        n = max(1, math.ceil(math.dist(a, b) / step))
        out += [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n)]
    return out + [p[-1]]


def arc(cx, cy, r, start, turn, ry=None):
    n = max(6, int(abs(turn) * r / 50))
    return [(cx + r * math.cos(math.radians(start + turn * i / n)), cy + (ry or r) * math.sin(math.radians(start + turn * i / n)))
            for i in range(n + 1)]


class Hand:
    def __init__(self, name):
        self.r = random.Random(zlib.crc32(name.encode()))
        self.d = []
        self.layers = [(1, self.d)]

    def tone(self, alpha):
        self.d = []
        self.layers.append((alpha, self.d))

    def shape(self, p):
        # All the same way round, so overlapping marks never cut a hole.
        if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(p, p[1:] + p[:1])) < 0:
            p = p[::-1]
        self.d.append("M" + "L".join(f"{x:.2f} {y:.2f}" for x, y in p) + "Z")

    def mark(self, p, width, sway):
        n = len(p)
        short = min(1, math.dist(p[0], p[-1]) / 9 + n / 40)
        sway *= short
        f, a, b = 1 + self.r.random() * 1.5, self.r.random() * 6.28, self.r.random() * 6.28
        left, right = [], []
        for i, (x, y) in enumerate(p):
            t = i / max(1, n - 1)
            q, s = p[max(0, i - 1)], p[min(n - 1, i + 1)]
            dx, dy = s[0] - q[0], s[1] - q[1]
            l = math.hypot(dx, dy) or 1
            dx, dy = dx / l, dy / l
            off = sway * (math.sin(t * 6.28 * f + a) * 0.7 + math.sin(t * 15 * short + b) * 0.3)
            tip = min(1, 0.45 + min(t, 1 - t) / 0.16)
            w = width * (0.86 + 0.14 * math.sin(t * 8 * f * short + b)) * tip / 2
            x, y = x - dy * off, y + dx * off
            left.append((x - dy * w, y + dx * w))
            right.append((x + dy * w, y - dx * w))
        self.shape(left + right[::-1])

    def line(self, *p, w=1.9, again=True):
        """Straight strokes, each pulled on its own and past its corner."""
        for a, b in zip(p, p[1:]):
            l = math.dist(a, b) or 1
            dx, dy, o = (b[0] - a[0]) / l, (b[1] - a[1]) / l, 0.45
            j = lambda: self.r.uniform(-0.22, 0.22)
            ends = [(a[0] - dx * o + j(), a[1] - dy * o + j()), (b[0] + dx * o + j(), b[1] + dy * o + j())]
            self.mark(straight(ends), w, 0.2)
            if again and l > 5:
                self.mark(straight([(x + j() * 1.6, y + j() * 1.6) for x, y in ends]), w * 0.5, 0.35)

    def bow(self, p, w=1.9, again=True):
        self.mark(curve(p), w, 0.22)
        if again:
            j = lambda: self.r.uniform(-0.3, 0.3)
            self.mark(curve([(x + j(), y + j()) for x, y in p]), w * 0.45, 0.35)

    def box(self, x, y, wide, high, **k):
        self.line((x, y), (x + wide, y), (x + wide, y + high), (x, y + high), (x, y), **k)

    def dot(self, x, y, r=1.3):
        self.shape([(x + r * self.r.uniform(0.85, 1.12) * math.cos(i * 0.7), y + r * self.r.uniform(0.85, 1.12) * math.sin(i * 0.7)) for i in range(9)])

    def hatch(self, x1, x2, y1, y2, gap=2.2, w=0.9):
        """Slanted shading between two heights."""
        x = x1
        while x < x2:
            lean = min((y2 - y1) * 0.6, x2 - x)
            self.mark(straight([(x + lean, y1 + (y2 - y1) - lean / 0.6), (x, y2)]), w, 0.1)
            x += gap * self.r.uniform(0.85, 1.15)


def cloud(h, y=0):
    h.bow([(5.6, 17.5 + y), (2.6, 15.4 + y), (3.6, 11.8 + y), (6.8, 11.2 + y), (8.4, 7.2 + y), (12.8, 5.8 + y), (16.4, 8.6 + y),
           (17, 11 + y), (20.6, 11.6 + y), (21.8, 14.8 + y), (19.2, 17.5 + y)])
    h.line((5.2, 17.6 + y), (19.6, 17.6 + y))


def sun(h):
    h.bow(arc(12, 12, 4.6, -80, 385))
    for i in range(8):
        a = math.radians(i * 45 + 4)
        c, s = math.cos(a), math.sin(a)
        near, far = 7.4, 10.4 + (i % 2) * 0.5
        h.line((12 + c * near, 12 + s * near), (12 + c * far, 12 + s * far), again=False)


def moon(h):
    h.bow([(15.4, 3.2), (9.6, 3.6), (5, 8), (4.6, 14.4), (8.8, 20), (15.4, 20.6), (20.2, 16.8)])
    h.bow([(15.4, 3.2), (12.2, 7), (12, 12), (15, 16), (20.2, 16.8)])
    h.hatch(6.4, 11, 11, 18, gap=1.9, w=0.8)


def speaker(h):
    h.line((3, 9), (7, 9), (12, 4.6), (12, 19.4), (7, 15), (3, 15), (3, 9))
    h.hatch(8, 12, 9, 17, gap=1.7, w=0.8)


def note(h):
    h.line((9, 17.6), (9, 5.4), again=False)
    h.line((18.6, 15.4), (18.6, 3.4), again=False)
    h.line((9, 5.6), (18.6, 3.4), w=2.8)
    for x, y in ((6.7, 18), (16.3, 15.8)):
        h.shape([(x + 3 * math.cos(a / 8) * 1.02, y + 2.3 * math.sin(a / 8) - 0.5 * math.cos(a / 8)) for a in range(0, 50, 4)])


def shield(h):
    h.bow([(12, 2.6), (15.6, 4.8), (20.2, 5.4)])
    h.bow([(20.2, 5.4), (20, 12), (17, 18), (12, 21.4)])
    h.bow([(12, 21.4), (7, 18), (4, 12), (3.8, 5.4)])
    h.bow([(3.8, 5.4), (8.4, 4.8), (12, 2.6)])


def bolt(h, x=0, y=0, k=1):
    p = [(13.6, 2.4), (5.4, 13.4), (11.2, 13.6), (9.8, 21.6), (18.6, 9.8), (12.6, 9.6), (13.6, 2.4)]
    h.line(*[(x + a * k, y + b * k) for a, b in p])


def chip(h):
    h.box(6, 6, 12, 12)
    h.box(9.6, 9.6, 4.8, 4.8, w=1.3, again=False)
    for v in (8.6, 12, 15.4):
        for a, b in (((v, 2.6), (v, 5.4)), ((v, 18.6), (v, 21.4)), ((2.6, v), (5.4, v)), ((18.6, v), (21.4, v))):
            h.line(a, b, w=1.6, again=False)


def memory(h):
    h.box(2.4, 6.4, 19.2, 9.6)
    for x in (5, 10.2, 15.4):
        h.box(x, 9, 3.4, 4, w=1.4, again=False)
    for x in (4.6, 8.4, 12.2, 16, 19.4):
        h.line((x, 16.4), (x, 19), w=1.6, again=False)


def wireless(h):
    h.bow(arc(12, 19, 14, -138, 96))
    h.bow(arc(12, 19, 9.2, -138, 96))
    h.bow(arc(12, 19, 4.8, -136, 92), again=False)
    h.dot(12, 19, 1.7)


def network(h):
    h.box(8, 3, 8, 6)
    h.box(2.4, 15, 7.4, 5.8)
    h.box(14.2, 15, 7.4, 5.8)
    h.line((12, 9), (12, 12.2), again=False)
    h.line((6, 14.8), (6, 12.2), (18, 12.2), (18, 14.8), again=False)


def bluetooth(h):
    h.line((6, 7.4), (17.4, 16.4), (12, 21.4), (12, 2.6), (17.4, 7.6), (6, 16.6))


def loud(h):
    speaker(h)
    h.bow(arc(11.4, 12, 5, -46, 92), again=False)
    h.bow(arc(11.4, 12, 8.6, -48, 96))


def muted(h):
    speaker(h)
    h.line((15.4, 9), (21.4, 15))
    h.line((21.4, 9), (15.4, 15))


def coffee(h):
    h.bow([(4, 10), (4.4, 15.4), (6.8, 19.4), (10.4, 20.4), (14, 19.4), (16.2, 15.4), (16.6, 10)])
    h.line((3.6, 10), (17, 10))
    h.bow([(16.6, 11.6), (20.6, 11.6), (20.8, 15.2), (15.8, 16.8)], again=False)
    for x in (7.4, 12.4):
        h.bow([(x, 7.4), (x + 1.2, 5.8), (x - 0.4, 4.2), (x + 0.9, 2.4)], w=1.4, again=False)


def gear(h):
    p = []
    for i in range(8):
        a = i * 45 - 90
        for off, r in ((-15, 7), (-9.5, 9.9), (9.5, 9.9), (15, 7)):
            t = math.radians(a + off)
            p.append((12 + r * math.cos(t), 12 + r * math.sin(t)))
    p.append(p[0])
    for a, b in zip(p, p[1:]):
        h.line(a, b, w=1.7, again=False)
    h.bow(arc(12, 12, 3, -70, 385), w=1.7)


def drops(h, points, length):
    for x, y in points:
        h.line((x + length * 0.35, y), (x, y + length), w=1.7, again=False)


def drizzle(h):
    cloud(h, -3.4)
    drops(h, ((8, 17.6), (14.4, 17.6)), 3)


def rain(h):
    cloud(h, -3.8)
    drops(h, ((5.6, 17), (10.6, 17.2), (15.6, 17)), 4.8)


def snow(h):
    cloud(h, -3.8)
    for x, y in ((6.6, 18.4), (12, 20.6), (17.2, 18.2)):
        h.line((x - 1.6, y), (x + 1.6, y), w=1.2, again=False)
        h.line((x - 0.8, y - 1.4), (x + 0.8, y + 1.4), w=1.2, again=False)
        h.line((x + 0.8, y - 1.4), (x - 0.8, y + 1.4), w=1.2, again=False)


def storm(h):
    cloud(h, -3.8)
    h.line((13.4, 14.4), (9.6, 18.6), (13.6, 18.4), (10.6, 22.6), w=1.8, again=False)


def hourglass(h):
    h.line((5, 3), (19, 3))
    h.line((5, 21), (19, 21))
    h.bow([(6.8, 3.4), (7.4, 8), (12, 12), (16.6, 16), (17.2, 20.6)])
    h.bow([(17.2, 3.4), (16.6, 8), (12, 12), (7.4, 16), (6.8, 20.6)])
    h.hatch(9, 15, 17, 20.4, gap=1.5, w=0.9)


def calendar(h):
    h.box(3.4, 5, 17.2, 15.6)
    h.line((3.4, 10), (20.6, 10))
    h.line((8, 2.6), (8, 6.6), again=False)
    h.line((16, 2.6), (16, 6.6), again=False)
    for x, y in ((8, 13.6), (12, 13.6), (16, 13.6), (8, 17), (12, 17)):
        h.dot(x, y, 0.95)


def battery(h):
    h.box(2.6, 7, 16, 10)
    h.line((21.4, 10.2), (21.4, 13.8), w=2.2, again=False)
    h.hatch(4.6, 14, 9.2, 15, gap=1.6, w=1)


# Arctic's own logo on its 12 x 12 grid: x, y, width, height of the runs in
# its light, middle and dark tone.
LOGO = (
    ((5,0,2,1),(4,1,3,1),(2,2,4,2),(7,5,1,1),(1,6,7,1),(1,7,6,1),(9,7,1,1),(0,8,6,1),(9,8,1,1),(0,9,4,1),(8,9,2,1)),
    ((7,1,1,3),(2,4,2,1),(5,4,1,1),(8,5,1,1),(7,7,1,1),(6,8,1,1),(10,8,2,1),(4,9,2,1),(10,9,2,1),(1,10,1,2),(8,10,1,2)),
    ((6,9,1,1),(2,10,2,2),(9,10,1,2)),
)


def arctic(h):
    """The logo as an ink stamp, its three tones in thinner and thinner ink."""
    j = lambda: h.r.uniform(-0.1, 0.1)
    for tone, runs in enumerate(LOGO):
        h.tone((1, 0.34, 0.6)[tone])
        for x, y, w, high in runs:
            x, y, w, high = x * 2, y * 2, w * 2, high * 2
            h.shape([(x + j(), y + j()), (x + w + j(), y + j()), (x + w + j(), y + high + j()), (x + j(), y + high + j())])


def workspace(h):
    """The current workspace: a patch of soft pencil, 40 x 26."""
    h.shape([(20 + (18.2 + h.r.uniform(-0.5, 0.5)) * math.copysign(abs(math.cos(a)) ** 0.62, math.cos(a)),
              13 + (10.8 + h.r.uniform(-0.6, 0.6)) * math.copysign(abs(math.sin(a)) ** 0.8, math.sin(a)))
             for a in (i * math.pi / 32 for i in range(64))])
    for i in range(6):
        y = 4 + i * 3.6
        inset = 4.6 * abs((y - 13) / 10) ** 2.4
        h.mark(curve([(1.2 + inset + h.r.uniform(-0.6, 0.9), y + 1.4), (20, y + h.r.uniform(-0.5, 0.5)), (38.8 - inset + h.r.uniform(-0.9, 0.6), y - 1.2)]), 2.6, 0.3)


def ring(h):
    """Round a workspace with windows, or the note while music plays."""
    h.bow([(18.6, 4.2), (12, 2.6), (5, 4.6), (2.4, 11.4), (4.2, 18.6), (12, 21.4), (19.4, 19), (21.8, 12), (19.4, 5.6), (15, 3.4)], w=1.25)


def dot(h):
    """An empty workspace in the sidebar."""
    h.bow([(17, 5), (11, 3.4), (4.6, 8), (4, 15), (9.6, 20.6), (17, 19), (20.8, 12.4), (18.6, 6), (13, 3.6)], w=3)


def dot_used(h):
    """One with windows: rubbed full."""
    h.dot(12, 12, 8.8)
    h.bow([(18, 5), (11, 2.8), (4, 8), (3.4, 15.4), (9.6, 21), (17.4, 19), (21, 12), (18, 5.4)], w=2.6)


def microphone(h):
    h.bow([(9, 11), (9, 6), (12, 2.8), (15, 6), (15, 11), (12, 14.2), (9, 11)])
    h.bow([(5.4, 10.4), (6.6, 15.4), (12, 17.8), (17.4, 15.4), (18.6, 10.4)], again=False)
    h.line((12, 17.8), (12, 21.2))
    h.line((8, 21.4), (16, 21.4), again=False)
    h.hatch(10, 14.4, 5, 12, gap=1.6, w=0.8)


def camera(h):
    h.line((2.8, 7.6), (7.4, 7.4), (9, 4.4), (15, 4.4), (16.6, 7.4), (21.2, 7.6), (21.2, 19.4), (2.8, 19.4), (2.8, 7.6))
    h.bow(arc(12, 13.2, 3.9, -70, 385))


def pipette(h):
    h.line((13.4, 6.8), (5, 15.2), (3.6, 20.4), (8.8, 19), (17.2, 10.6))
    h.line((11.6, 5), (19, 12.4), w=2.4)
    h.bow([(14.6, 6.8), (17.6, 3.4), (20.6, 3.6), (20.6, 6.6), (17.2, 9.6)])


def image(h):
    h.box(2.8, 4, 18.4, 16)
    h.line((3.4, 17.4), (8.8, 11.4), (12.6, 15.4), (15.4, 12.8), (20.6, 17.6), again=False)
    h.bow(arc(16, 8.4, 1.6, -60, 380), w=1.5, again=False)


def record(h):
    h.bow(arc(12, 12, 9, -70, 385))
    h.dot(12, 12, 4.4)


def stop(h):
    h.shape([(6, 6.3), (17.8, 5.9), (18.2, 17.8), (6.2, 18.2)])
    h.box(5.6, 5.8, 12.6, 12.6, w=1.6)


def pause(h):
    for x in (7.2, 14.4):
        h.shape([(x, 5), (x + 3.4, 4.7), (x + 3.2, 19.3), (x + 0.1, 19)])
        h.line((x + 0.4, 5), (x + 0.4, 19), w=1.2)


def play(h):
    h.shape([(7.4, 4.8), (19.4, 12.1), (7.2, 19.4)])
    h.line((7.4, 4.6), (19.6, 12), (7.4, 19.4), (7.4, 4.6), w=1.4)


def skip(h, way):
    at = lambda x: 12 + (x - 12) * way
    h.shape([(at(5), 5.6), (at(15.4), 12.1), (at(5), 18.6)])
    h.line((at(5), 5.4), (at(15.6), 12), (at(5), 18.6), (at(5), 5.4), w=1.3)
    h.line((at(18.4), 5.4), (at(18.4), 18.6), w=2.4)


def padlock(h):
    h.box(4.8, 10.4, 14.4, 10.2)
    h.bow([(7.8, 10), (7.8, 6.4), (12, 3), (16.2, 6.4), (16.2, 10)])
    h.dot(12, 14.6, 1.5)
    h.line((12, 15), (12, 17.6), again=False)


def restore(h):
    h.bow(arc(12, 12.6, 8, -140, 300))
    h.line((4.6, 2.8), (5.4, 8), (10.6, 7.6))


def pencil(h):
    h.line((15.6, 3.6), (20.4, 8.4), (8.8, 20), (3.4, 20.8), (4.2, 15.2), (15.6, 3.6))
    h.line((13, 6.4), (17.6, 11), again=False)


def check(h):
    h.bow([(3.8, 12.8), (7.4, 15.6), (9.4, 19)], w=2.3)
    h.bow([(9.4, 19), (13.6, 10.6), (20.6, 4.4)], w=2.3)


def cross(h):
    h.bow([(5, 5.2), (12.2, 11.8), (19.2, 18.8)], w=2.1)
    h.bow([(19, 4.8), (11.8, 12.2), (4.8, 19.2)], w=2.1)


def chevron(h):
    h.bow([(8.4, 4.4), (12.6, 8.6), (16.2, 12)], w=2.2)
    h.bow([(16.2, 12), (12.6, 15.6), (8.4, 19.6)], w=2.2)


def trash(h):
    h.line((3.8, 6.6), (20.2, 6.6))
    h.line((8.8, 6), (9.4, 3.2), (14.6, 3.2), (15.2, 6), again=False)
    h.line((5.6, 7), (6.8, 20.8), (17.2, 20.8), (18.4, 7))
    h.line((10, 10.4), (10.4, 17.4), again=False, w=1.5)
    h.line((14, 10.4), (13.6, 17.4), again=False, w=1.5)


def bell(h):
    h.bow([(4, 17.4), (6.4, 14.4), (6.6, 9.4), (9, 5.4), (12, 4.4), (15, 5.4), (17.4, 9.4), (17.6, 14.4), (20, 17.4)])
    h.line((3.8, 17.6), (20.2, 17.6))
    h.bow([(9.8, 19), (12, 21.2), (14.2, 19)], again=False)
    h.line((12, 2.4), (12, 4.4), again=False)


def globe(h):
    h.bow(arc(12, 12, 9.2, -70, 385))
    h.bow(arc(12, 12, 4, -90, 370, ry=9), w=1.4, again=False)
    h.line((3, 12), (21, 12), w=1.4, again=False)


def arrow(h):
    h.line((3.4, 12), (20, 12))
    h.bow([(14, 5.8), (17.4, 9.4), (20.4, 12)])
    h.bow([(20.4, 12), (17.4, 14.8), (14, 18.4)])


def plus(h):
    h.line((12, 4), (12, 20), w=2.2)
    h.line((4, 12), (20, 12), w=2.2)


def resize(h):
    h.line((5, 5), (19, 19))
    h.line((4.6, 11), (4.6, 4.6), (11, 4.6))
    h.line((13, 19.4), (19.4, 19.4), (19.4, 13))


def gamepad(h):
    h.bow([(7, 6.6), (12, 7.2), (17, 6.6), (20.4, 9.4), (21.8, 16), (20, 19), (16.6, 15.6), (12, 15), (7.4, 15.6), (4, 19), (2.2, 16), (3.6, 9.4), (7, 6.6)])
    h.line((8.2, 9), (8.2, 13.2), w=1.6, again=False)
    h.line((6.1, 11.1), (10.3, 11.1), w=1.6, again=False)
    h.dot(15, 12.4, 1.1)
    h.dot(17.4, 9.9, 1.1)


def computer(h):
    h.box(2.8, 4, 18.4, 12.4)
    h.line((12, 16.6), (12, 20), again=False)
    h.line((7.4, 20.4), (16.6, 20.4))


def area(h):
    for x, y, a, b in ((4, 4, 1, 1), (20, 4, -1, 1), (20, 20, -1, -1), (4, 20, 1, -1)):
        h.line((x, y + 5 * b), (x, y), (x + 5 * a, y))


def headphones(h):
    h.bow([(4, 15), (3.8, 9.6), (7, 4.8), (12, 3.4), (17, 4.8), (20.2, 9.6), (20, 15)])
    for x in (3.4, 16.4):
        h.box(x, 13, 4.2, 7.4)


def clipboard(h):
    h.line((8, 4.6), (4.4, 4.6), (4.4, 21), (19.6, 21), (19.6, 4.6), (16, 4.6))
    h.line((8.4, 2.8), (15.6, 2.8), (15.6, 6.8), (8.4, 6.8), (8.4, 2.8), again=False)
    for y in (11.4, 15.6):
        h.line((8, y), (16, y), w=1.4, again=False)


def smile(h):
    h.bow(arc(12, 12, 9.2, -70, 385))
    h.dot(8.8, 9.6, 1.2)
    h.dot(15.2, 9.6, 1.2)
    h.bow([(7.4, 14), (9.4, 16.6), (12, 17.4), (14.6, 16.6), (16.6, 14)])


def search(h):
    h.bow(arc(10, 10, 6.6, -60, 385))
    h.line((15, 15), (21, 21), w=2.5)


def place(h):
    h.bow([(12, 21.4), (6.8, 14.4), (5.2, 9.4), (7.4, 4.6), (12, 2.8), (16.6, 4.6), (18.8, 9.4), (17.2, 14.4), (12, 21.4)])
    h.bow(arc(12, 9.4, 2.5, -60, 385), w=1.6, again=False)


def page(h):
    h.line((14.6, 3), (5, 3), (5, 21), (19, 21), (19, 7.6), (14.6, 3))
    h.line((14.4, 3.4), (14.6, 7.8), (18.8, 7.8), w=1.4, again=False)
    for y, x in ((12, 15.6), (16, 13.4)):
        h.line((8.2, y), (x, y), w=1.4, again=False)


def link(h):
    h.bow([(10, 14), (8.8, 11), (10.4, 8.4), (13.8, 5), (17, 3.8), (19.8, 5.6), (20.2, 8.8), (17.4, 12.4)])
    h.bow([(14, 10), (15.2, 13), (13.6, 15.6), (10.2, 19), (7, 20.2), (4.2, 18.4), (3.8, 15.2), (6.6, 11.6)])


def droplet(h):
    h.bow([(12, 2.8), (8.4, 8), (5.6, 13), (6.4, 18), (12, 21), (17.6, 18), (18.4, 13), (15.6, 8), (12, 2.8)])
    h.hatch(8, 14, 12, 19, gap=1.8, w=0.8)


def pin(h):
    h.line((8, 3), (16, 3), w=2.3)
    h.line((9.2, 3.6), (8.8, 10.4), (5.8, 14), (18.2, 14), (15.2, 10.4), (14.8, 3.6))
    h.line((12, 14.4), (12, 21.4))


def copy(h):
    h.box(8.4, 8, 12, 13)
    h.line((5.6, 15.6), (3.6, 15.6), (3.6, 3), (15.4, 3), (15.4, 5.2))


def clock(h):
    h.bow(arc(12, 12, 9.2, -70, 385))
    h.line((12, 6.4), (12, 12.2), (16, 14.4))


def shuffle(h):
    h.bow([(2.8, 6.6), (7, 7), (10.6, 11), (14, 16.4), (20, 17.4)])
    h.bow([(2.8, 17.4), (7, 17), (10.6, 13), (14, 7.6), (20, 6.6)])
    h.line((17.4, 3.6), (20.8, 6.6), (17.6, 9.6), again=False)
    h.line((17.4, 14.4), (20.8, 17.4), (17.6, 20.4), again=False)


def repeat(h):
    h.bow([(3.8, 11.6), (4.4, 7.6), (8, 6.2), (20, 6.2)])
    h.line((16.8, 2.8), (20.4, 6.2), (16.8, 9.4), again=False)
    h.bow([(20.2, 12.4), (19.6, 16.4), (16, 17.8), (4, 17.8)])
    h.line((7.2, 14.6), (3.6, 17.8), (7.2, 21.2), again=False)


ICONS = {
    "clipboard": clipboard, "smile": smile, "search": search, "location-pin": place, "note": page, "link": link,
    "droplet": droplet, "pin": pin, "copy": copy, "clock": clock, "shuffle": shuffle, "repeat": repeat,
    "microphone": microphone, "camera": camera, "pipette": pipette, "image": image, "record": record, "stop": stop,
    "media-pause": pause, "media-play": play, "media-next": lambda h: skip(h, 1), "media-prev": lambda h: skip(h, -1),
    "padlock": padlock, "restore": restore, "pencil": pencil, "check": check, "diagonal-cross": cross,
    "chevron-right": chevron, "trash": trash, "bell": bell, "globe": globe, "arrow-right": arrow, "plus": plus,
    "resize-diagonal": resize, "gamepad": gamepad, "desktop-computer": computer, "area": area, "headphones": headphones,
    "arctic": arctic, "chip": chip, "memory": memory, "wireless": wireless, "three-networked-computers": network,
    "shield": shield, "shield-on": lambda h: (shield(h), h.line((8, 11.6), (11, 14.8), (16.2, 8.6))),
    "bluetooth": bluetooth, "speaker-with-three-sound-waves": loud, "speaker-with-cancellation-stroke": muted,
    "coffee": coffee, "gear": gear, "black-sun-with-rays": sun, "crescent-moon": moon, "musical-note": note,
    "notch-sun": sun, "notch-moon": moon, "notch-cloud": cloud, "notch-drizzle": drizzle, "notch-rain": rain,
    "notch-snow": snow, "notch-storm": storm, "hourglass": hourglass, "calendar": calendar, "battery": battery,
    "high-voltage-sign": bolt, "workspace": workspace, "ring": ring, "dot": dot, "dot-used": dot_used,
}

if __name__ == "__main__":
    # Once for each style in arctic-plugin.json, in its ink.
    for out, ink in ((OUT, "#1f1d1c"), (OUT.with_name("icons-dark"), "#ece7de")):
        out.mkdir(exist_ok=True)
        for name, draw in ICONS.items():
            hand = Hand(name)
            draw(hand)
            box = "0 0 40 26" if name == "workspace" else "0 0 24 24"
            (out / f"{name}.svg").write_text(
                f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}">'
                + "".join(f'<path fill="{ink}" fill-opacity="{a}" fill-rule="nonzero" d="{"".join(d)}"/>' for a, d in hand.layers if d)
                + "</svg>\n")
