#!/usr/bin/env python3
"""Generate a seamlessly tileable 256x256 cold-press paper grain alpha mask.

Pure Python 3 standard library implementation (PNG encoded via zlib/struct).
Outputs an 8-bit RGBA PNG with RGB = (0, 0, 0) and ALPHA = grain density:
  - Coarse octave: soft slightly-horizontal fibre weave and embossed cold-press
    bumps (~4-10 px vertical, ~6-14 px horizontal, tilted ~10 deg), high-passed
    above ~26 px to prevent repeating macro blotches when tiled.
  - Fine octave: 1-2 px paper tooth pits preferentially gated into bump troughs,
    yielding a peaky distribution (mean ~0.25, most pixels low, speckles to ~0.8)
    so destination-out breaks strokes into graphite speckle while low-opacity
    compositing over warm paper matches cold-press surface grain.
"""

from __future__ import annotations

import argparse
import math
import pathlib
import random
import struct
import zlib

SIZE = 256
DEFAULT_SEED = 20260417
TARGET_MEAN = 0.250


def fft1d_inplace(values: list[complex], invert: bool = False) -> None:
    """Radix-2 Cooley-Tukey FFT in place for power-of-two lengths."""
    n = len(values)
    j = 0
    for i in range(1, n):
        bit = n >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j ^= bit
        if i < j:
            values[i], values[j] = values[j], values[i]

    length = 2
    sign = 2.0 * math.pi if invert else -2.0 * math.pi
    while length <= n:
        ang = sign / length
        wlen = complex(math.cos(ang), math.sin(ang))
        half = length >> 1
        for i in range(0, n, length):
            w = 1.0 + 0.0j
            for k in range(half):
                u = values[i + k]
                v = values[i + k + half] * w
                values[i + k] = u + v
                values[i + k + half] = u - v
                w *= wlen
        length <<= 1

    if invert:
        inv_n = 1.0 / n
        for i in range(n):
            values[i] *= inv_n


def ifft2d_real(spec: list[list[complex]]) -> list[list[float]]:
    """2D inverse FFT returning the real spatial grid."""
    n = len(spec)
    rows = [list(row) for row in spec]
    for r in range(n):
        fft1d_inplace(rows[r], invert=True)

    out = [[0.0] * n for _ in range(n)]
    for c in range(n):
        col = [rows[r][c] for r in range(n)]
        fft1d_inplace(col, invert=True)
        for r in range(n):
            out[r][c] = col[r].real
    return out


def normalize_z(grid: list[list[float]]) -> list[list[float]]:
    """Standardize a 2D grid to zero mean and unit standard deviation."""
    n = len(grid)
    count = n * n
    mean = sum(sum(row) for row in grid) / count
    var = sum((x - mean) ** 2 for row in grid for x in row) / count
    inv_std = 1.0 / (math.sqrt(var) or 1.0)
    return [[(x - mean) * inv_std for x in row] for row in grid]


def make_band_field(rng: random.Random, weight_fn) -> list[list[float]]:
    """Synthesize a real periodic 2D Gaussian field with a Hermitian spectrum."""
    spec = [[0.0j] * SIZE for _ in range(SIZE)]
    half = SIZE // 2
    for ky in range(SIZE):
        fy = (ky if ky <= half else ky - SIZE) / SIZE
        for kx in range(SIZE):
            fx = (kx if kx <= half else kx - SIZE) / SIZE
            if ky == 0 and kx == 0:
                continue
            cy = (-ky) % SIZE
            cx = (-kx) % SIZE
            if (ky, kx) > (cy, cx):
                continue
            w = weight_fn(fx, fy)
            if w <= 0.0:
                continue
            if (ky, kx) == (cy, cx):
                spec[ky][kx] = complex(rng.gauss(0.0, w), 0.0)
            else:
                val = complex(rng.gauss(0.0, w), rng.gauss(0.0, w))
                spec[ky][kx] = val
                spec[cy][cx] = val.conjugate()
    return ifft2d_real(spec)


def softplus(x: float) -> float:
    if x > 20.0:
        return x
    if x < -20.0:
        return math.exp(x)
    return math.log1p(math.exp(x))


def generate_alpha(seed: int = DEFAULT_SEED) -> list[int]:
    """Generate the 256x256 flattened 8-bit alpha channel."""
    rng = random.Random(seed)

    # Subtle 10 deg grain tilt matching cold-press directional bias
    theta = math.radians(10.0)
    ct, st = math.cos(theta), math.sin(theta)

    # Coarse weave: horizontal 4-10 px vertical / 6-14 px horizontal bumps,
    # suppressed at wavelengths > ~26 px so 2x2 tiling shows no macro repeat.
    def fibre_weight(fx: float, fy: float) -> float:
        rx = fx * ct - fy * st
        ry = fx * st + fy * ct
        f = math.hypot(rx * 1.72, ry)
        if f <= 0.0:
            return 0.0
        hp = (f / 0.052) ** 3.0 / (1.0 + (f / 0.052) ** 3.0)
        lp = 1.0 / ((1.0 + (f / 0.142) ** 2) ** 1.6)
        return hp * lp

    # Embossed bump heightfield for top-left raking shadow troughs
    def relief_weight(fx: float, fy: float) -> float:
        rx = fx * ct - fy * st
        ry = fx * st + fy * ct
        f = math.hypot(rx * 1.32, ry)
        if f <= 0.0:
            return 0.0
        hp = (f / 0.088) ** 3.0 / (1.0 + (f / 0.088) ** 3.0)
        lp = 1.0 / ((1.0 + (f / 0.178) ** 2) ** 1.9)
        return hp * lp

    # Fine paper tooth at 1-2 px feature scale (wavelengths ~2.4-4.2 px)
    def fine_weight(fx: float, fy: float) -> float:
        rx = fx * ct - fy * st
        ry = fx * st + fy * ct
        f = math.hypot(rx * 1.40, ry)
        if f <= 0.0:
            return 0.0
        hp = (f / 0.198) ** 3.5 / (1.0 + (f / 0.198) ** 3.5)
        lp = math.exp(-((math.hypot(fx * 1.06, fy) / 0.39) ** 3.4))
        return hp * lp

    h_fibre = normalize_z(make_band_field(rng, fibre_weight))
    h_relief = normalize_z(make_band_field(rng, relief_weight))

    relief = [[0.0] * SIZE for _ in range(SIZE)]
    for r in range(SIZE):
        rn = (r + 1) % SIZE
        rp = (r - 1) % SIZE
        for c in range(SIZE):
            cn = (c + 1) % SIZE
            cp = (c - 1) % SIZE
            dy = 0.5 * (h_relief[rn][c] - h_relief[rp][c])
            dx = 0.5 * (h_relief[r][cn] - h_relief[r][cp])
            relief[r][c] = -(dy + 0.14 * dx)
    relief = normalize_z(relief)

    coarse = normalize_z(
        [[0.57 * relief[r][c] + 0.43 * h_fibre[r][c] for c in range(SIZE)] for r in range(SIZE)]
    )
    fine = normalize_z(make_band_field(rng, fine_weight))

    # Combine soft coarse bump troughs with valley-gated 1-2 px peaky tooth pits
    unscaled: list[float] = []
    for r in range(SIZE):
        for c in range(SIZE):
            co = coarse[r][c]
            fi = fine[r][c]
            body = 0.115 * (softplus(1.05 * (co + 0.62)) ** 1.18)
            body = 0.44 * math.tanh(body / 0.44)
            valley_gate = 0.22 + 0.54 * softplus(1.12 * (co + 0.25))
            tooth_pit = 0.035 * (softplus(1.52 * (fi - 0.12)) ** 1.62) * valley_gate
            unscaled.append(body + tooth_pit)

    # Calibrate scale to exact target mean with a gentle ceiling shoulder near 0.85
    def map_alpha(scale: float) -> list[float]:
        out: list[float] = []
        for x in unscaled:
            a = x * scale
            if a > 0.75:
                a = 0.75 + 0.10 * math.tanh((a - 0.75) / 0.10)
            out.append(a)
        return out

    lo, hi = 0.4, 3.0
    n_pix = len(unscaled)
    for _ in range(40):
        mid = 0.5 * (lo + hi)
        if sum(map_alpha(mid)) / n_pix < TARGET_MEAN:
            lo = mid
        else:
            hi = mid

    calibrated = map_alpha(0.5 * (lo + hi))
    return [max(0, min(255, int(round(a * 255.0)))) for a in calibrated]


def png_chunk(tag: bytes, data: bytes) -> bytes:
    crc = zlib.crc32(tag + data) & 0xFFFFFFFF
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)


def encode_rgba_png(alpha_u8: list[int]) -> bytes:
    """Encode a 256x256 8-bit RGBA PNG (RGB = black, A = alpha_u8)."""
    raw = bytearray()
    row_bytes = SIZE * 4
    for r in range(SIZE):
        row = bytearray(row_bytes)
        base = r * SIZE
        for c in range(SIZE):
            row[c * 4 + 3] = alpha_u8[base + c]
        # Sub filter (type 1): leverages horizontal grain correlation cleanly
        raw.append(1)
        filtered = bytearray(row_bytes)
        filtered[0:4] = row[0:4]
        for i in range(4, row_bytes):
            filtered[i] = (row[i] - row[i - 4]) & 0xFF
        raw.extend(filtered)

    ihdr = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), level=9)
    return (
        b"\x89PNG\r\n\x1a\n"
        + png_chunk(b"IHDR", ihdr)
        + png_chunk(b"IDAT", idat)
        + png_chunk(b"IEND", b"")
    )


def main() -> None:
    repo_root = pathlib.Path(__file__).resolve().parent.parent
    default_out = repo_root / "assets" / "paper" / "grain.png"

    parser = argparse.ArgumentParser(description="Generate seamless 256x256 paper grain PNG.")
    parser.add_argument("-o", "--output", type=pathlib.Path, default=default_out, help="Output PNG path")
    parser.add_argument("--seed", type=int, default=DEFAULT_SEED, help="Deterministic RNG seed")
    args = parser.parse_args()

    alpha_u8 = generate_alpha(seed=args.seed)
    png_bytes = encode_rgba_png(alpha_u8)

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_bytes(png_bytes)

    mean_a = sum(alpha_u8) / (len(alpha_u8) * 255.0)
    print(f"Wrote {args.output} ({len(png_bytes)} bytes, mean alpha {mean_a:.4f})")


if __name__ == "__main__":
    main()
