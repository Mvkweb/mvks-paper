#version 440

// Reveals a premultiplied drawing as diagonal pencil strokes swept back and
// forth from top-left to bottom-right. Progress 0 shows nothing; 1 shows the
// untouched source. Single texture read for 144 Hz animation.
// Build: /usr/lib/qt6/bin/qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o reveal.frag.qsb reveal.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    vec2 resolution;
    float seed;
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

void main() {
    if (progress <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    vec4 src = texture(source, qt_TexCoord0);
    if (progress >= 1.0) {
        fragColor = src * qt_Opacity;
        return;
    }

    vec2 res = max(resolution, vec2(1.0));
    vec2 px = qt_TexCoord0 * res;

    // -56 degree stroke axis (bottom-left to top-right) and top-left -> bottom-right sweep axis.
    vec2 dir = vec2(0.559193, -0.829038);
    vec2 sweep = vec2(0.829038, 0.559193);

    float u = dot(px, dir);
    float s = dot(px, sweep);
    float sMax = max(res.x * sweep.x + res.y * sweep.y, 1.0);

    // Gentle hand sway along the stroke so bands never look ruler-straight.
    float sway = 1.15 * sin(u * 0.046 + seed * 3.17)
               + 0.70 * (vnoise(vec2(u * 0.030, s * 0.018) + vec2(seed * 7.1, 2.3)) - 0.5);
    float sW = s + sway;

    // Directional graphite grain stretched along the stroke for dry leading tips.
    float streak = vnoise(vec2(u * 0.09, s * 0.55) + vec2(seed * 11.3, 4.1));
    float grain = vnoise(px * 0.52 + vec2(19.2, seed * 5.7));
    float tooth = mix(streak, grain, 0.42);

    // Pitch 5.2 px with settled widths 6.8..9.0 px guarantees full overlap with zero gaps.
    float bandStep = 5.2;
    float baseIdx = floor(sW / bandStep);
    float strokeDur = 0.115;
    float maxStagger = 0.030;
    float sRange = 1.0 - strokeDur - 2.0 * maxStagger;
    float tNow = progress * (1.0 + 0.42 * strokeDur);

    float mask = 0.0;
    for (float d = -1.0; d <= 1.0; d += 1.0) {
        float idx = baseIdx + d;
        float h = idx + seed * 41.3;
        float r1 = hash11(h * 1.17 + 0.9);
        float r2 = hash11(h * 2.53 + 6.1);
        float r3 = hash11(h * 3.89 + 14.7);

        float bandCenter = (idx + 0.5 + (r2 - 0.5) * 0.18) * bandStep;
        float sNorm = clamp(bandCenter / sMax, 0.0, 1.0);

        // Area-balanced sweep pacing so corners move crisply and 0.2/0.5/0.8 read evenly.
        float sArea = sNorm < 0.5
            ? 2.0 * sNorm * sNorm
            : 1.0 - 2.0 * (1.0 - sNorm) * (1.0 - sNorm);
        float sPace = mix(sNorm, sArea, 0.72);

        // Clip this diagonal band to the rectangle to normalize stroke travel 0..1.
        float sClamp = clamp(bandCenter, 0.0, sMax);
        float uMin = max(-sClamp * sweep.x / dir.x, (res.y - sClamp * sweep.y) / dir.y);
        float uMax = min((res.x - sClamp * sweep.x) / dir.x, -sClamp * sweep.y / dir.y);
        float uFrac = clamp((u - uMin) / max(uMax - uMin, 1.0), 0.0, 1.0);

        // Alternate sweep direction each band for back-and-forth scribbling.
        float parity = step(0.5, fract(idx * 0.5));
        float travel = mix(uFrac, 1.0 - uFrac, parity);

        // Slight per-stroke stagger so neighbours run slightly out of step.
        float stagger = (r3 - 0.5) * 2.0 * maxStagger;
        float startT = sPace * sRange + maxStagger + stagger;
        float strokeT = (tNow - startT) / strokeDur;

        // Soft graphite-broken leading edge; reaches solid 1.0 cleanly behind the tip.
        float behind = strokeT - travel;
        float lead = smoothstep(0.0, 0.24, behind - (1.0 - tooth) * 0.18);

        // Width starts around ~5 px at the dry tip and settles to 6.8..9.0 px.
        float fullW = mix(6.8, 9.0, r1);
        float tipScale = mix(0.66, 1.0, smoothstep(0.0, 0.22, behind));
        float sideTooth = (1.0 - smoothstep(0.16, 0.40, behind)) * (tooth - 0.5) * 1.6;
        float halfW = 0.5 * fullW * tipScale + sideTooth;

        float dist = abs(sW - bandCenter);
        float bandCov = smoothstep(halfW + 0.70, max(halfW - 0.60, 0.0), dist);

        mask = max(mask, bandCov * lead);
    }

    fragColor = src * clamp(mask, 0.0, 1.0) * qt_Opacity;
}
