#version 440

// Turns album art into a pencil and ink drawing on warm paper.
// Contours come from smoothed Sobel + DoG sampled through a low-frequency
// hand wobble; tone is built purely from four levels of irregular hatching
// so highlights stay bare paper, midtones stay open, and edges fray out in
// loose hatch ends.
// Build: /usr/lib/qt6/bin/qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o sketch.frag.qsb sketch.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 resolution;
    vec4 ink;
    vec4 paper;
    float chalk;    // 1: light on dark paper, so the light is what gets hatched
};

layout(binding = 1) uniform sampler2D source;

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash12(i);
    float b = hash12(i + vec2(1.0, 0.0));
    float c = hash12(i + vec2(0.0, 1.0));
    float d = hash12(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float luma(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

// Composite premultiplied samples over white so transparent pixels never read as black.
vec3 overWhite(vec4 s) {
    return s.rgb + vec3(1.0 - s.a);
}

vec4 sampleClamped4(vec2 uv) {
    return texture(source, clamp(uv, vec2(0.012), vec2(0.988)));
}

vec3 sampleClamped(vec2 uv) {
    return overWhite(sampleClamped4(uv));
}

// Fibrous paper tooth aligned lightly with diagonal sketching, no regular grid.
float paperTooth(vec2 px) {
    vec2 r1 = vec2(px.x * 0.56 - px.y * 0.83, px.x * 0.83 + px.y * 0.56);
    float fine = vnoise(r1 * vec2(0.22, 0.65) + vec2(3.1, 7.4));
    float grain = vnoise(px * 0.56 + vec2(19.7, 5.2));
    return mix(fine, grain, 0.42);
}

// Softly rounded inward distance from the item boundary so corners never poke out square.
float softEdgeDist(vec2 px, vec2 res, float cornerR) {
    vec2 halfS = 0.5 * res;
    vec2 q = abs(px - halfS) - (halfS - vec2(cornerR));
    float sd = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - cornerR;
    return -sd;
}

// One hand-drawn hatch pass: per-stroke position, lean, bow, length, weight,
// and ragged edge overshoot evaluated across 3 adjacent bands to avoid clipping.
float hatchLayer(
    vec2 px,
    float angle,
    float spacing,
    float width,
    float segLen,
    float seed,
    float darkness,
    float tLo,
    float tHi,
    float edgePx,
    float margin
) {
    float ca = cos(angle);
    float sa = sin(angle);
    float u = px.x * ca + px.y * sa;
    float v = -px.x * sa + px.y * ca;

    float baseRow = floor(v / spacing);
    float best = 0.0;

    for (float d = -1.0; d <= 1.0; d += 1.0) {
        float row = baseRow + d;
        float rs = row + seed * 137.0;
        float r1 = hash11(rs * 1.13 + 0.7);
        float r2 = hash11(rs * 2.41 + 5.3);
        float r3 = hash11(rs * 3.79 + 11.1);
        float r4 = hash11(rs * 5.17 + 23.7);
        float r5 = hash11(rs * 6.91 + 41.3);

        // Per-row position jitter and segment phase offset.
        float vCenter = (row + 0.5 + (r1 - 0.5) * 0.52) * spacing;
        float rowLen = segLen * (0.76 + 0.52 * r2);
        float uShift = u + r3 * rowLen * 3.7;
        float segId = floor(uShift / rowLen);
        float segT = fract(uShift / rowLen);

        vec2 sid = vec2(row + seed * 53.0, segId + seed * 19.0);
        float s1 = hash12(sid + vec2(1.3, 4.7));
        float s2 = hash12(sid + vec2(9.2, 2.1));
        float s3 = hash12(sid + vec2(17.5, 8.9));
        float s4 = hash12(sid + vec2(29.1, 14.3));

        // Slight per-stroke lean and gentle hand bow along the segment.
        float lean = (s1 - 0.5) * 1.55;
        float bow = (s2 - 0.5) * 1.30 * sin(segT * 3.14159265);
        float dist = abs(v - (vCenter + (segT - 0.5) * lean + bow));

        // Confident hand-length strokes with occasional gentle lifts and tapered tips.
        float tStart = 0.02 + s3 * 0.08;
        float tEnd = 0.98 - s4 * 0.08;
        float tip = smoothstep(tStart, tStart + 0.11, segT)
                  * smoothstep(tEnd, tEnd - 0.11, segT);

        // Per-stroke tonal threshold jitter softens transitions between levels.
        float bias = (s3 - 0.5) * 0.10 + (r4 - 0.5) * 0.06;
        float toneOn = smoothstep(tLo + bias, tHi + bias, darkness);

        // Loose ragged hatch ends: longest strokes taper out just inside the frame,
        // shorter strokes stop earlier, so nothing ever clips flush against a box edge.
        float ragged = edgePx - margin * 0.55 + (r5 - 0.5) * margin * 0.96 + (s4 - 0.5) * margin * 0.36;
        float edgeKeep = smoothstep(0.0, margin * 0.42, ragged);
        float hardSafe = smoothstep(0.5, 2.5, edgePx);

        float wVar = 0.74 + 0.48 * fract(r3 + s1 * 0.7);
        float halfW = 0.5 * width * wVar * (0.55 + 0.45 * tip) * (0.55 + 0.45 * edgeKeep);
        float strokeCov = smoothstep(halfW + 0.50, max(halfW - 0.42, 0.0), dist);

        float pressure = 0.70 + 0.30 * r4;
        float val = strokeCov * smoothstep(0.0, 0.26, tip) * toneOn * edgeKeep * hardSafe * pressure;
        best = max(best, val);
    }

    return best;
}

void main() {
    vec2 res = max(resolution, vec2(1.0));
    vec2 uv = qt_TexCoord0;
    vec2 px = uv * res;
    float minRes = min(res.x, res.y);
    float margin = clamp(minRes * 0.09, 9.0, 20.0);

    // Low-frequency hand-trace wobble so straight lines and contours sway gently.
    float wobAmp = clamp(minRes / 170.0, 0.65, 1.15) * 1.65;
    vec2 wob = vec2(
        vnoise(px * 0.030 + vec2(4.2, 1.7)) * 0.72 + vnoise(px * 0.082 + vec2(13.1, 7.9)) * 0.28 - 0.5,
        vnoise(px * 0.030 + vec2(27.5, 16.3)) * 0.72 + vnoise(px * 0.082 + vec2(3.8, 22.4)) * 0.28 - 0.5
    ) * (2.0 * wobAmp);
    vec2 uvW = clamp(uv + wob / res, vec2(0.012), vec2(0.988));

    // Inner 3x3 ring (9 reads) for crisp fine Gaussian blur and Sobel.
    vec2 s1 = vec2(0.92) / res;
    vec4 s11 = sampleClamped4(uvW);
    float srcAlpha = s11.a;
    if (srcAlpha < 0.01) {
        fragColor = vec4(0.0);
        return;
    }

    vec3 c00 = sampleClamped(uvW + vec2(-s1.x, -s1.y));
    vec3 c10 = sampleClamped(uvW + vec2(  0.0, -s1.y));
    vec3 c20 = sampleClamped(uvW + vec2( s1.x, -s1.y));
    vec3 c01 = sampleClamped(uvW + vec2(-s1.x,   0.0));
    vec3 c11 = overWhite(s11);
    vec3 c21 = sampleClamped(uvW + vec2( s1.x,   0.0));
    vec3 c02 = sampleClamped(uvW + vec2(-s1.x,  s1.y));
    vec3 c12 = sampleClamped(uvW + vec2(  0.0,  s1.y));
    vec3 c22 = sampleClamped(uvW + vec2( s1.x,  s1.y));

    float l00 = luma(c00), l10 = luma(c10), l20 = luma(c20);
    float l01 = luma(c01), l11 = luma(c11), l21 = luma(c21);
    float l02 = luma(c02), l12 = luma(c12), l22 = luma(c22);

    float g1 = (l11 * 4.0 + (l10 + l01 + l21 + l12) * 2.0 + (l00 + l20 + l02 + l22)) * 0.0625;

    float gx1 = (l20 + 2.0 * l21 + l22) - (l00 + 2.0 * l01 + l02);
    float gy1 = (l02 + 2.0 * l12 + l22) - (l00 + 2.0 * l10 + l20);
    float lumGrad1 = length(vec2(gx1, gy1)) * 0.25;

    vec3 cgx = (c20 + 2.0 * c21 + c22) - (c00 + 2.0 * c01 + c02);
    vec3 cgy = (c02 + 2.0 * c12 + c22) - (c00 + 2.0 * c10 + c20);
    float chromaGrad = length(vec2(length(cgx), length(cgy))) * 0.17;

    // Medium 8-tap ring (8 reads) for smoothed Sobel and Difference-of-Gaussians.
    vec2 s2 = vec2(1.80) / res;
    float m00 = luma(sampleClamped(uvW + vec2(-s2.x, -s2.y)));
    float m10 = luma(sampleClamped(uvW + vec2(  0.0, -s2.y)));
    float m20 = luma(sampleClamped(uvW + vec2( s2.x, -s2.y)));
    float m01 = luma(sampleClamped(uvW + vec2(-s2.x,   0.0)));
    float m21 = luma(sampleClamped(uvW + vec2( s2.x,   0.0)));
    float m02 = luma(sampleClamped(uvW + vec2(-s2.x,  s2.y)));
    float m12 = luma(sampleClamped(uvW + vec2(  0.0,  s2.y)));
    float m22 = luma(sampleClamped(uvW + vec2( s2.x,  s2.y)));

    float mRing = ((m10 + m01 + m21 + m12) * 2.0 + (m00 + m20 + m02 + m22)) / 12.0;
    float g2 = mix(g1, mRing, 0.58);

    float gx2 = (m20 + 2.0 * m21 + m22) - (m00 + 2.0 * m01 + m02);
    float gy2 = (m02 + 2.0 * m12 + m22) - (m00 + 2.0 * m10 + m20);
    float lumGrad2 = length(vec2(gx2, gy2)) * 0.25;

    // Local wide context (4 reads) for subtle local tonal separation.
    float locMean = 0.25 * (
        luma(sampleClamped(uvW + vec2(-0.11, -0.11))) +
        luma(sampleClamped(uvW + vec2( 0.11, -0.11))) +
        luma(sampleClamped(uvW + vec2(-0.11,  0.11))) +
        luma(sampleClamped(uvW + vec2( 0.11,  0.11)))
    );

    // Global 4x4 grid (16 reads) so dark and pale covers both normalize cleanly
    // without haloing large flat regions. Total: 37 texture reads.
    float gSum = 0.0;
    float gSq = 0.0;
    float gMin = 1.0;
    float gMax = 0.0;
    float darkCount = 0.0;
    for (float gy = 0.0; gy < 4.0; gy += 1.0) {
        for (float gx = 0.0; gx < 4.0; gx += 1.0) {
            vec2 guv = vec2(0.14 + gx * 0.24, 0.14 + gy * 0.24);
            float gl = luma(overWhite(texture(source, guv)));
            gSum += gl;
            gSq += gl * gl;
            gMin = min(gMin, gl);
            gMax = max(gMax, gl);
            darkCount += step(gl, 0.22);
        }
    }
    float gMean = gSum * 0.0625;
    float gStd = sqrt(max(gSq * 0.0625 - gMean * gMean, 0.0));
    float darkFrac = darkCount * 0.0625;

    float span = max(gStd * 1.85, 0.07);
    float estLo = max(0.0, max(gMin - 0.03, gMean - span));
    float estHi = min(1.0, min(gMax + 0.03, gMean + span));
    float lo = mix(0.03, estLo, 0.86);
    float hi = mix(0.97, estHi, 0.86);
    if (hi - lo < 0.18) {
        if (gMean > 0.5)
            lo = max(0.0, hi - 0.18);
        else
            hi = min(1.0, lo + 0.18);
    }

    float invRange = 1.0 / max(hi - lo, 0.18);
    float baseLum = mix(g1, g2, 0.45);
    float normTone = clamp((baseLum - lo) * invRange, 0.0, 1.0);

    // Local separation + fine bright-detail lift so hair strands and highlights keep breathing.
    float localLift = clamp((g2 - locMean) * invRange, -0.45, 0.45) * 0.16;
    float strandLift = clamp((g1 - g2) * invRange, 0.0, 0.45) * 0.42;
    float tone = clamp(normTone + localLift + strandLift, 0.0, 1.0);

    // Toe curve keeps midtones open and reserves near-solid ink for true blacks.
    float darkness = pow(mix(1.0 - tone, tone, chalk), mix(1.22, 1.0, chalk));

    // Softly rounded inward distance from the item boundary.
    float edgePx = softEdgeDist(px, res, margin * 1.35);
    float edgeWob = (vnoise(px * 0.052 + vec2(8.1, 19.3)) - 0.5) * margin * 0.90;
    float tooth = paperTooth(px);

    // Crisp hand-drawn contours: fine-weighted Sobel + DoG with varied weight and breaks.
    float grad = max(mix(lumGrad2, lumGrad1, 0.65), chromaGrad * 0.56) * invRange;
    float dog = max(0.0, mix(g2 - g1, g1 - g2, chalk)) * invRange;
    float edgeSig = max(grad * 1.08, dog * 2.80);

    float wVar = vnoise(px * 0.068 + vec2(11.3, 4.7));
    float bVar = vnoise(px * 0.135 + vec2(37.1, 19.4));
    float cLo = mix(0.22, 0.32, wVar);
    float cHi = mix(0.37, 0.52, wVar);
    float contour = smoothstep(cLo, cHi, edgeSig);

    // Dry pencil breaks on lighter contours while strong silhouettes stay dark and continuous.
    float breakKeep = smoothstep(0.22, 0.52, bVar + edgeSig * 0.58);
    float contourEdge = smoothstep(margin * 0.38, margin * 1.10, edgePx + edgeWob);
    contour *= breakKeep * contourEdge * (0.80 + 0.20 * tooth) * mix(0.94, 0.62, chalk);

    // Four levels of hand hatching; highlights stay bare paper, midtones stay airy,
    // and dark regions keep visible white paper breathing between strokes.
    float h1 = hatchLayer(px, -0.9774, 4.9, 1.00, 54.0, 1.0, darkness, 0.22, 0.46, edgePx, margin) * 0.50;
    float h2 = hatchLayer(px, -0.9425, 4.6, 1.12, 60.0, 2.0, darkness, 0.42, 0.66, edgePx, margin) * 0.68;
    float h3 = hatchLayer(px, -0.5236, 3.9, 1.20, 44.0, 3.0, darkness, 0.60, 0.82, edgePx, margin) * 0.78;
    float h4s = hatchLayer(px, -0.7854, 2.9, 1.38, 34.0, 4.0, darkness, 0.76, 0.93, edgePx, margin) * 0.82;

    // Near-solid ink only for deepest blacks; if a cover is heavily dark (> ~1/3),
    // raise the threshold and preserve fibrous diagonal paper slivers between strokes.
    float excessDark = clamp((darkFrac - 0.28) / 0.35, 0.0, 1.0);
    float deepLo = mix(0.87, 0.94, excessDark);
    vec2 rDiag = vec2(px.x * 0.56 - px.y * 0.83, px.x * 0.83 + px.y * 0.56);
    float slivers = smoothstep(0.18, 0.72, vnoise(rDiag * vec2(0.08, 0.68) + vec2(5.7, 13.2)));
    float coreEdge = smoothstep(margin * 0.95, margin * 1.95, edgePx + edgeWob);
    float deepInk = smoothstep(deepLo, 0.99, darkness) * coreEdge * (0.48 + 0.36 * slivers) * (0.82 + 0.18 * tooth);
    float h4 = max(h4s, deepInk);

    // Fibrous graphite tooth without dots.
    float hatchTooth = 0.85 + 0.15 * tooth;
    h1 *= hatchTooth;
    h2 *= hatchTooth;
    h3 *= hatchTooth;

    // Layer ink naturally so crossed strokes darken where they overlap.
    float mark = 1.0 - (1.0 - h1) * (1.0 - h2) * (1.0 - h3) * (1.0 - h4) * (1.0 - contour);
    mark = clamp(mark, 0.0, 1.0);

    // Soft feathered paper backing at the outer margin so the picture never sits in a hard box.
    float paperEdge = smoothstep(margin * 0.15, margin * 1.10, edgePx + edgeWob * 0.75);
    float inkA = ink.a * mark;
    float paperA = paper.a * paperEdge;

    float outA = inkA + paperA * (1.0 - inkA);
    vec3 outRgb = ink.rgb * inkA + paper.rgb * paperA * (1.0 - inkA);
    fragColor = vec4(outRgb, outA) * srcAlpha * qt_Opacity;
}
