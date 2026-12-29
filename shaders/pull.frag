#version 440

// How the notch's page opens: pulled straight down from behind the frame, and
// drawn on the way with quick strokes from the top left. It goes back up as it
// is. `source` is the finished page, `sheet` where it lies in it.
// Build: /usr/lib/qt6/bin/qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o pull.frag.qsb pull.frag
// and once more with -D TINTED -o pull-tinted.frag.qsb, for paper in other colours.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;
    float reached;
    vec2 resolution;
    vec4 sheet;
};

layout(binding = 1) uniform sampler2D source;

const float BAND = 15.0;                      // from one stroke to the next, px
const vec2 ALONG = vec2(0.559193, -0.829038); // the way the hand goes
const vec2 ACROSS = vec2(0.829038, 0.559193);

float hash(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    return fract(p * (p + p));
}

float grain(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// How far this one stroke has come past the point: 0 not yet, 1 well past.
float stroke(float idx, float u, float across, float length_, float t) {
    float start = clamp(idx * BAND / across, 0.0, 1.0) * 0.62 + hash(idx + 7.0) * 0.06;
    float way = clamp(u / length_ + 0.5, 0.0, 1.0);
    if (mod(idx, 2.0) > 0.5)
        way = 1.0 - way;
    return clamp((t - start) / 0.32 * 1.25 - way, 0.0, 0.25) * 4.0;
}

void main() {
    if (progress >= 1.0) {
        fragColor = texture(source, qt_TexCoord0) * qt_Opacity;
        return;
    }
    if (progress <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }

    // Down fast, then gently to a stop.
    float left = 1.0 - min(progress / 0.86, 1.0);
    left *= left * left;
    vec2 px = qt_TexCoord0 * resolution - sheet.xy;
    px.y += left * (sheet.w + 24.0);
    if (px.y > sheet.w + 60.0) {
        fragColor = vec4(0.0);
        return;
    }
    vec4 page = texture(source, (px + sheet.xy) / resolution);

    float t = clamp((reached - 0.05) / 0.89, 0.0, 1.0);
    if (t < 1.0) {
        vec2 mid = px - sheet.zw * 0.5;
        float across = dot(sheet.zw, ACROSS), long_ = sheet.w / 0.829038 + 80.0;
        float u = dot(px, ALONG);
        float s = dot(px, ACROSS) + 2.5 * sin(u * 0.03) + 2.0 * (grain(floor(px * 0.7)) - 0.5);
        // Where along its band: strokes are as long as the page is high.
        float at = (sheet.w * 0.5 - px.y) / 0.829038;
        float idx = floor(s / BAND), f = fract(s / BAND);
        // Each stroke is broader than its band, so none leaves a gap.
        float now = stroke(idx, at, across, long_, t);
        float near = f < 0.5 ? stroke(idx - 1.0, at, across, long_, t) * (1.0 - smoothstep(0.1, 0.3, f))
                             : stroke(idx + 1.0, at, across, long_, t) * smoothstep(0.7, 0.9, f);
        float drawn = max(now, near);
        // The page itself is there from the start, up to its edges.
        vec2 edge = min(px, sheet.zw - px);
        float inside = smoothstep(5.0, 13.0, min(edge.x, edge.y));
#ifdef TINTED
        // The colour of the page, from along its top where nothing lies on it.
        vec3 bare = vec3(0.0);
        for (float i = 0.0; i < 8.0; i += 1.0)
            bare += texture(source, (sheet.xy + vec2(20.0 + i * 13.0, 18.0 + mod(i, 3.0) * 5.0)) / resolution).rgb * 0.125;
#else
        vec3 bare = vec3(0.925, 0.91, 0.886);
#endif
        bare *= (0.985 + 0.02 * grain(floor(px)));
        // Lead still loose at the tip of the stroke.
        float tip = drawn * (1.0 - drawn) * 4.0;
        bare *= 1.0 - 0.22 * tip * step(0.35, grain(floor(px * 0.8) + 3.0));
        page.rgb = mix(page.rgb, bare * page.a, inside * (1.0 - smoothstep(0.35, 1.0, drawn)));
    }
    fragColor = page * qt_Opacity;
}
