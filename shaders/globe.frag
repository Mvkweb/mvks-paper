#version 440

// The Earth as an engraver would draw it: inked coasts, hatched land, water
// lines hugging the shore and a cross-hatched night. Only the inside of the
// disc; its rim is drawn by the pencil. It has no clock, so it is painted
// when an input changes and never by itself.
// assets/land.png is Natural Earth 1:50m, equirectangular, public domain.
// Build: /usr/lib/qt6/bin/qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o globe.frag.qsb globe.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 resolution;   // item size, px
    vec2 center;       // globe centre, px
    float radius;      // px
    float crisp;       // on-screen scale
    float spin;        // turn about the axis, radians
    float tilt;        // lean of the axis towards the viewer, radians
    float roll;        // lean of the axis sideways, radians
    vec4 sun;          // xyz: towards the sun, on the Earth; w: 1 shown
    vec4 home;         // xyz: the marked place, on the Earth; w: 1 shown
    vec4 ink;
    float chalk;       // 1: light on dark paper, so day is drawn and night left bare
};

layout(binding = 1) uniform sampler2D land;
layout(binding = 2) uniform sampler2D grain;

const float PI = 3.14159265;

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 toWorld(vec3 v) {
    float cs = cos(spin), ss = sin(spin), ct = cos(tilt), st = sin(tilt);
    float y1 = v.y * ct - v.z * st;
    float z1 = v.y * st + v.z * ct;
    return vec3(v.x * cs + z1 * ss, y1, -v.x * ss + z1 * cs);
}

vec3 toView(vec3 w) {
    float cs = cos(spin), ss = sin(spin), ct = cos(tilt), st = sin(tilt);
    float x1 = w.x * cs - w.z * ss;
    float z1 = w.x * ss + w.z * cs;
    return vec3(x1, w.y * ct + z1 * st, -w.y * st + z1 * ct);
}

vec2 turn(vec2 p, float a) {
    float c = cos(a), s = sin(a);
    return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

float landAt(vec3 w) {
    return textureLod(land, vec2(atan(w.x, w.z) / (2.0 * PI) + 0.5, 0.5 - asin(clamp(w.y, -1.0, 1.0)) / PI), 0.0).r;
}

// One set of parallel flicks: each line has its own weight, wavers a little
// and lifts off the paper here and there.
float flicks(vec2 px, float angle, float gap, float width, float seed) {
    vec2 q = turn(px, -angle);
    q.y += (noise(q * vec2(0.03, 0.2) + seed) - 0.5) * gap * 0.7;
    float id = floor(q.y / gap), own = hash(vec2(id, seed));
    float d = abs(fract(q.y / gap) - 0.5) * gap;
    float lift = smoothstep(0.16, 0.42, noise(vec2(q.x * 0.045 + own * 40.0, id * 3.7 + seed)));
    float w = width * (0.6 + 0.6 * own);
    float aa = 0.55 / crisp;
    return (1.0 - smoothstep(w * 0.5 - aa, w * 0.5 + aa, d)) * lift * (0.6 + 0.4 * own);
}

// A line where `value` crosses zero, `width` px wide.
float line(float value, float width) {
    float px = abs(value) / max(fwidth(value) * crisp, 1e-5);
    return 1.0 - smoothstep(width * 0.5 - 0.35, width * 0.5 + 0.55, px);
}

float over(float a, float b) {
    return 1.0 - (1.0 - a) * (1.0 - b);
}

void main() {
    vec2 px = qt_TexCoord0 * resolution;
    // The hand doesn't follow the coast exactly.
    vec2 shake = (vec2(noise(px * 0.11), noise(px * 0.11 + 31.0)) - 0.5) * 1.8
        + (vec2(noise(px * 0.4), noise(px * 0.4 + 71.0)) - 0.5) * 0.7;
    vec2 at = px + shake;
    vec2 n = turn(vec2(at.x - center.x, center.y - at.y) / radius, roll);
    float r2 = dot(n, n);
    vec3 view = vec3(n, sqrt(max(0.0, 1.0 - r2)));
    vec3 w = toWorld(view);

    // The map is coarse, so its steps are smoothed out along the coast.
    vec3 side = normalize(cross(w, vec3(0.0, 1.0, 0.001))), up = cross(side, w);
    float L = landAt(w) * 0.2, shore = 0.0;
    for (int i = 0; i < 8; i++) {
        float a = float(i) * PI / 4.0;
        vec3 way = side * cos(a) + up * sin(a);
        L += landAt(normalize(w + way * 0.017)) * 0.1;
        shore += landAt(normalize(w + way * 0.05)) + landAt(normalize(w + way * 0.085));
    }
    shore = shore / 16.0 * (1.0 - smoothstep(0.35, 0.5, L));
    float lon = atan(w.x, w.z), lat = asin(clamp(w.y, -1.0, 1.0));
    float coast = line(L - 0.5, 1.5 + noise(px * 0.05) * 0.9);
    float rings = max(line(sin(lat * 6.0), 0.8), line(sin(lon * 6.0), 0.8) * smoothstep(1.35, 1.1, abs(lat)));

    float day = dot(w, sun.xyz);
    float night = sun.w * smoothstep(0.08, -0.16, day + (noise(px * 0.09) - 0.5) * 0.12);
    // Without the real sun it is lit like everything else here: from up left.
    float form = smoothstep(0.35, 1.05, dot(vec2(at.x - center.x, at.y - center.y) / radius, vec2(0.6, 0.72)) + r2 * 0.32);
    float landIn = smoothstep(0.45, 0.6, L);

    float mark = 0.0;
    mark = over(mark, rings * 0.17 * (1.0 - landIn * 0.6));
    mark = over(mark, flicks(px, 0.0, 3.1, 0.85, 5.0) * smoothstep(0.0, 0.16, shore) * 0.7);
    float dusk = chalk * max(night, form * 0.7 * (1.0 - sun.w));
    float lit = 1.0 - dusk * 0.8;
    mark = over(mark, flicks(px, -1.0, 3.6, 1.25, 11.0) * landIn * mix(0.62, 0.85, chalk) * lit);
    mark = over(mark, landIn * mix(0.09, 0.22, chalk) * lit);
    mark = over(mark, flicks(px, -1.0, 2.9, 1.15, 23.0) * form * 0.5 * (1.0 - chalk));
    mark = over(mark, flicks(px, -0.55, 3.3, 1.2, 37.0) * night * 0.72 * (1.0 - chalk));
    mark = over(mark, flicks(px, -1.35, 4.2, 1.1, 41.0) * night * 0.6 * (1.0 - chalk));
    mark = over(mark, night * 0.13 * (1.0 - chalk));
    mark = over(mark, coast * mix(0.92, 0.8 * (1.0 - dusk * 0.4), chalk) * smoothstep(1.0, 0.93, r2));

    float bite = texture(grain, px * crisp / 256.0).a;
    mark *= 1.0 - bite * 0.75;

    // The marked place: the paper left bare around a ringed dot.
    vec3 pin = toView(home.xyz);
    if (home.w > 0.5 && pin.z > 0.0) {
        vec2 spot = turn(pin.xy, -roll) * vec2(1.0, -1.0) * radius + center;
        float d = length(px - spot) + (noise(px * 0.5) - 0.5) * 0.8;
        float soft = 0.7 / crisp;
        mark *= smoothstep(8.5, 10.0, d);
        mark = max(mark, 1.0 - smoothstep(3.0 - soft, 3.0 + soft, d));
        mark = max(mark, 1.0 - smoothstep(0.8 - soft, 0.8 + soft, abs(d - 6.6)));
    }

    float inside = 1.0 - smoothstep(radius - 0.8, radius + 0.2, length(px - center));
    float a = clamp(mark, 0.0, 1.0) * inside * ink.a * qt_Opacity;
    fragColor = vec4(ink.rgb * a, a);
}
