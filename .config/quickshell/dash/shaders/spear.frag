#version 440
// By day a panel arrives on a thrown spear of lightning (Spear.qml). It charges on the open tab's crystal, flies dead straight to the
// piece set in the middle of the bottom rail (panel/rim/day/seat-v3*, design/panel3d/rim.py) and bursts there; from there light spreads back
// up to the crystal, making the slab as it goes (the real stone and rail, from their own maps, lit by it); then it is drawn into the
// crystal and leaves the finished panel behind.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;      // 0..1 over the whole arrival
    vec2 origin;         // screen px of this item's top-left: everything below is in screen px
    vec2 lightPos;       // the tab's crystal
    vec2 size;
    vec4 rect;           // the slab (x, y, w, h)
    vec4 seat;           // the piece it strikes (x, y, w, h)
    float coverAt;       // progress at which the slab is whole
    float catchAt;       // ...and at which the light starts back into the crystal
    float overhang;      // px: the rim stands this far outside the slab
    float seed;
};
layout(binding = 1) uniform sampler2D stone;
layout(binding = 2) uniform sampler2D rimTone;
layout(binding = 3) uniform sampler2D rimData;
layout(binding = 4) uniform sampler2D seatTone;
layout(binding = 5) uniform sampler2D seatData;
layout(binding = 6) uniform sampler2D seatLit;      // the garnet in it, lit red, and its glow

float h(float n) { return fract(sin(mod(n, 971.0) * 12.9898) * 43758.5453); }
float kink(float x, float s) { float i = floor(x), f = x - i; return mix(h(i + s * 37.7), h(i + 1.0 + s * 37.7), f) * 2.0 - 1.0; }
float jag(float x, float s) { return 0.56 * kink(x / 47.0, s) + 0.30 * kink(x / 17.0, s + 3.0) + 0.16 * kink(x / 6.5, s + 7.0); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y); }
vec3 glow(float d, float w) { d = max(d, 0.0); return vec3(1.00, 0.97, 0.80) * exp(-pow(d / (0.62 * w), 2.0)) * 1.15 + vec3(1.00, 0.78, 0.22) * exp(-d / (1.5 * w)) * 0.62 + vec3(0.62, 0.50, 0.07) * exp(-d / (5.2 * w)) * 0.30; }


// The light is one body, not beams: only a slow, wide unevenness in it, blurred across the angle, and none at all near its source.
// It drifts outwards (t growing) or inwards.
float shimmer(float an, float r, float t) {
    float a = 0.0;
    for (int i = -2; i <= 2; i++) { float x = an + float(i) * 0.075; a += noise(vec2(x * 4.5 + seed, r / 700.0 - t)) * 0.13 + noise(vec2(x * 10.0 + seed * 2.0, r / 520.0 - t * 1.4)) * 0.07; }
    return mix(0.5, a, smoothstep(40.0, 420.0, r));
}
vec3 gold(float k) {                // k: 0 = the last amber, 1 = white-hot
    return mix(mix(vec3(0.46, 0.22, 0.03), vec3(1.0, 0.66, 0.17), smoothstep(0.0, 0.55, k)), vec3(1.0, 0.95, 0.76), smoothstep(0.5, 1.0, k));
}


vec4 metal(vec4 t, vec4 m, vec3 L, vec3 lamp) {
    vec3 d3 = m.rgb / max(m.a, 0.001); vec2 nx = d3.rg * 2.0 - 1.0; float nz = sqrt(max(0.0, 1.0 - dot(nx, nx)));
    return vec4(t.rgb * vec3(0.93, 0.92, 0.88) * (0.15 + 0.18 * nz + 0.9 * max(0.0, dot(vec3(nx, nz), L)) * lamp) * (0.45 + 0.55 * d3.b), t.a);
}
float fold(float x, float s) { return 0.55 * kink(x, s) + 0.30 * kink(x * 2.7, s + 3.0) + 0.15 * kink(x * 6.1, s + 7.0); }       // crinkled, as lightning is
// a loose thread of it: leaves `a` along `dir`, bends by `bend` of its length, kinked; x = how near (1 on it), y = how far along
vec2 whip(vec2 q, vec2 dir, float len, float bend, float sd, float thick) {
    float x = dot(q, dir), y = dot(q, vec2(-dir.y, dir.x)), t = x / len; if (t < 0.0 || t > 1.0 || abs(y) > len) return vec2(0.0);
    float d = abs(y - len * bend * t * t - fold(t * 4.0, sd) * len * 0.07 * smoothstep(0.0, 0.2, t)) / sqrt(1.0 + 4.0 * bend * bend * t * t), k = thick * (1.0 - 0.75 * t);
    return vec2((exp(-pow(d / k, 2.0)) + 0.32 * exp(-d / (3.4 * k))) * smoothstep(1.0, 0.72, t) * smoothstep(0.0, 0.06, t), t);
}

// The light the garnet in the bottom rail casts: the warm white of the small gems on the controls, close to the surface and short of
// reach, lying low and wide along the rail. v = px from the garnet. The same text is in gemlight.frag and spear.frag: keep them alike.
const vec3 GEMLIGHT = vec3(1.0, 0.965, 0.91);
float gemFall(vec2 v) { float d = length(v * vec2(0.66, 2.35)); return smoothstep(185.0, 40.0, d) / (1.0 + (d / 66.0) * (d / 66.0)); }
vec3 gemOnStone(vec4 t, vec2 v) {
    vec2 q = t.rg * 2.0 - 1.0; vec3 n = vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))));
    return (vec3(53.0, 51.0, 52.0) / 255.0 * (t.b * 1.2) * 0.95 * max(0.0, dot(n, normalize(vec3(-v * vec2(0.35, 0.8), 34.0)))) + 0.016) * GEMLIGHT * gemFall(v) * t.a;
}
vec3 gemOnMetal(vec4 t, vec4 m, vec2 v) {
    vec3 d3 = m.rgb / max(m.a, 0.001); vec2 q = d3.rg * 2.0 - 1.0; vec3 n = normalize(vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))) + 0.001)), L = normalize(vec3(-v * vec2(0.5, 1.0), 22.0));
    float h = max(0.0, dot(n, normalize(L + vec3(0.0, 0.0, 1.0)))), f = gemFall(v);
    return (t.rgb * (0.26 * max(0.0, dot(n, L)) + 0.22 * pow(h, 14.0)) * f + t.a * d3.b * pow(h, 90.0) * 0.20 * sqrt(f) * smoothstep(0.0, 0.12, f)) * GEMLIGHT;
}

void main() {
    vec2 p = qt_TexCoord0 * size + origin, M = seat.xy + seat.zw * 0.5, A = lightPos;
    float dA = length(p - A), dM = length(p - M), beat = floor(progress * 40.0);
    vec2 s0 = p - rect.xy; float inside = min(min(s0.x, rect.z - s0.x), min(s0.y, rect.w - s0.y));
    vec2 far = max(abs(rect.xy - A), abs(rect.xy + rect.zw - A)); float RA = length(far) + 60.0;
    float RM = length(vec2(rect.z * 0.5, rect.w + 40.0)) + 80.0;

    float u = progress / coverAt;
    float charge = smoothstep(0.0, 0.22, u), fly = (u - 0.24) / 0.265, hit = (u - 0.505) / 0.495;       // hit: 0 = the strike, 1 = the slab is whole
    float form = clamp((hit - 0.10) / 0.90, 0.0, 1.0), suck = clamp((progress - catchAt) / (0.965 - catchAt), 0.0, 1.0), back = step(0.0001, suck);

    // ---- how far the light reaches: out from the strike, then in to the crystal
    vec2 C = mix(M, A, back); float dist = mix(dM, dA, back), an = atan(p.x - C.x, (p.y - C.y) * (back * 2.0 - 1.0));      // the angle wraps on the side away from the slab
    float F = mix(RM * 1.12 * (1.0 - pow(1.0 - form, 1.7)), RA * 1.10 * (1.0 - pow(suck, 1.75)), back);
    float st = shimmer(an, dist, back > 0.5 ? -pow(suck, 1.6) * 5.0 : form * 2.4), n = noise(p / 41.0 + seed) * 0.6 + noise(p.yx / 17.0 + seed) * 0.4;
    float v = F + (st - 0.5) * 0.55 * min(F, 420.0) + (n - 0.5) * 22.0 * smoothstep(60.0, 300.0, F) - dist;

    // ---- the panel's own stone and rail (slab.frag, rimrelit.frag), lit from the strike, then from the crystal
    float toA = max(smoothstep(0.55, 1.0, form), back);
    vec3 LM = normalize(vec3(M - p, 150.0)), LA = normalize(vec3(A - p, 150.0));
    vec3 gl = vec3(1.0, 0.74, 0.32), wave = gl * 0.9 * exp(-pow(v / 190.0, 2.0));
    float pM = (0.75 + 2.9 * exp(-dM / 460.0)) * (1.0 - toA), pA = (0.75 + 2.9 * exp(-dA / 460.0)) * toA;
    vec3 L = normalize(LM * pM + LA * pA + vec3(0.0, 0.0, 0.001)); vec3 lamp = gl * (pM + pA) + wave;
    vec4 body = vec4(0.0); float gem = smoothstep(0.0, 0.10, hit);
    if (inside > 0.0) { vec4 t = texture(stone, s0 / rect.zw); vec2 nx = t.rg * 2.0 - 1.0; float nz = sqrt(max(0.0, 1.0 - dot(nx, nx)));
        body = vec4(vec3(53.0, 51.0, 52.0) / 255.0 * (t.b * 1.2) * (0.30 + 0.20 * nz + 1.7 * max(0.0, dot(vec3(nx, nz), L)) * lamp), 1.0) * t.a; body.rgb += gemOnStone(t, p - M) * gem; }
    vec2 ru = (s0 + overhang) / (rect.zw + 2.0 * overhang);
    if (inside > -overhang && inside < 60.0) { vec4 rt = texture(rimTone, ru), rd = texture(rimData, ru), r = metal(rt, rd, L, lamp); r.rgb += gemOnMetal(rt, rd, p - M) * gem; body = r + body * (1.0 - r.a); }
    float made = back > 0.5 ? smoothstep(-60.0, 420.0, v) : smoothstep(-20.0, 190.0, v);
    if (form >= 1.0 && back < 0.5) made = 1.0;
    made *= step(0.0, hit);
    vec4 col = body * made;
    // the piece itself is there from the moment it is struck
    vec2 su = (p - seat.xy) / seat.zw; float mask = 0.0;
    if (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) {
        vec4 rt = texture(seatTone, su), rd = texture(seatData, su), r = metal(rt, rd, normalize(vec3(L.xy, 1.2)), lamp); r.rgb += gemOnMetal(rt, rd, p - M) * gem; float there = max(made, smoothstep(0.0, 0.10, hit) * (1.0 - back));
        r *= there; col = r + col * (1.0 - r.a); vec4 g4 = texture(seatLit, su) * there; col = g4 + col * (1.0 - g4.a); mask = smoothstep(0.75, 1.0, g4.a); }

    // ---- the glow
    float lit = smoothstep(-150.0, 230.0, v), full = back > 0.5 ? 1.0 - 0.45 * suck : form;
    float alive = back > 0.5 ? 1.0 : smoothstep(0.0, 0.10, form);
    float bA = 0.62 * exp(-dA / (45.0 + 60.0 * full)) + 0.60 * exp(-dA / (120.0 + 230.0 * full));
    float bM = 0.50 * exp(-dM / (40.0 + 50.0 * form)) + 0.55 * exp(-dM / (120.0 + 200.0 * form));
    float bloom = mix(bM, bA, toA) + 0.085;
    float swell = exp(-pow(v / 190.0, 2.0)) * 0.24 + exp(-max(-v, 0.0) / 120.0) * 0.10 * (1.0 - lit);
    float tight = smoothstep(-14.0, 0.0, inside), where = mix(exp(-min(dA, dM) / 300.0) * smoothstep(-155.0, -20.0, inside), 1.0, tight);
    where = mix(max(where, pow(smoothstep(-158.0, 30.0, inside), 1.5)), where, smoothstep(0.35, 1.0, form));
    float g = (lit * bloom + swell * mix(1.0, 0.75, smoothstep(200.0, 1000.0, dist))) * alive * (0.30 + 1.40 * st) * where;
    vec3 c = gold(clamp(g * 0.95, 0.0, 1.0)) * g;

    // ---- the charge: a flickering mass of it round the crystal, with loose ends
    vec3 lemon = vec3(1.0, 0.78, 0.22), white = vec3(1.0, 0.98, 0.82);
    float held = charge * (1.0 - smoothstep(0.05, 0.75, fly));
    if (held > 0.001 && dA < 170.0) { vec2 q = (p - A) / 26.0; float fz = noise(q * 1.6 + vec2(beat * 3.1, -progress * 60.0)) * 0.6 + noise(q * 3.7 - beat) * 0.4;
        float m = exp(-pow(max(dA - 12.0, 0.0) / (13.0 + 24.0 * fz * charge), 1.4));
        c += (mix(lemon, white, smoothstep(0.45, 1.0, m * (0.5 + fz))) * m * (0.45 + 0.9 * fz) + vec3(0.85, 0.52, 0.10) * exp(-dA / 55.0) * 0.45) * held * smoothstep(170.0, 90.0, dA);
        for (int i = 0; i < 4; i++) { float fi = float(i), sd = seed + fi * 13.0 + floor(beat / 2.0) * 5.0, a = 6.2832 * h(sd), on = step(0.35, h(sd + 2.0));
            vec2 dir = vec2(sin(a), cos(a)), wp = whip(p - A - dir * 12.0, dir, 55.0 + 70.0 * h(sd + 1.0), (h(sd + 3.0) - 0.5) * 1.3, sd, 1.9); c += mix(white, lemon, 0.25 + wp.y) * wp.x * on * held * 1.1; } }

    // ---- the bolt, as thrown: z = px behind its point. In front white strands twisted together and crinkled; then a tangled gold body with
    //      ends peeling off it, swept back; then a long thin trail of gold light, going amber; all in one soft drawn-out glow
    vec2 ab = M - A; float len = length(ab); vec2 dir = ab / len; float s = dot(p - A, dir), w = dot(p - A, vec2(-dir.y, dir.x)), aw = abs(w);
    float z = len * fly - s, gone = 1.0 - smoothstep(0.30, 0.62, hit);
    if (fly > 0.0 && gone > 0.0 && aw < 150.0 && z > -130.0 && z < 1000.0) {
        float path = smoothstep(-4.0, 14.0, s) * smoothstep(3.0, -3.0, s - len), ahead = smoothstep(-120.0, 70.0, z) * smoothstep(-4.0, 14.0, s) * smoothstep(70.0, -60.0, s - len), fl = 0.80 + 0.35 * h(beat * 3.0);
        float belly = exp(-pow((z - 215.0) / 120.0, 2.0)), front = smoothstep(0.0, 26.0, z) * (1.0 - smoothstep(230.0, 400.0, z));
        vec3 b = vec3(0.0);
        // the glow
        c += gone * ahead * smoothstep(150.0, 90.0, aw) * (vec3(1.0, 0.70, 0.16) * exp(-pow((z - 205.0) / 215.0, 2.0) - pow(w / 30.0, 2.0)) * 0.62 + vec3(0.80, 0.50, 0.08) * exp(-pow((z - 235.0) / 270.0, 2.0) - pow(w / 62.0, 2.0)) * 0.40) * fl;
        // the trail
        float tz = clamp((z - 120.0) / 800.0, 0.0, 1.0), tr = smoothstep(60.0, 220.0, z) * pow(1.0 - tz, 1.3);
        b += mix(vec3(1.0, 0.86, 0.45), vec3(1.0, 0.56, 0.12), smoothstep(0.05, 0.7, tz)) * tr * (exp(-pow(w / mix(3.4, 1.0, tz), 2.0)) * 1.1 + exp(-aw / mix(15.0, 7.0, tz)) * 0.44 + exp(-pow(w / mix(44.0, 20.0, tz), 2.0)) * 0.30);
        // the strands
        for (int i = 0; i < 3; i++) { float fi = float(i), o = (fold(z / 34.0, seed + fi * 11.0 + beat * 1.7) * 13.0 + sin(z / 23.0 + fi * 2.09 + beat * 1.1) * 3.4) * smoothstep(0.0, 60.0, z) * (1.0 - 0.7 * smoothstep(240.0, 400.0, z));
            float d = abs(w - o) * 0.72, on = front * (0.55 + 0.75 * h(floor(z / 41.0) + fi * 5.0 + beat * 7.0));
            b += (white * exp(-pow(d / mix(1.15, 2.1, belly), 2.0)) * 1.35 + lemon * exp(-d / 3.6) * 0.50) * on; }
        // the body: ragged, hot
        float rag = 4.0 + 9.0 * belly * (0.45 + 0.9 * noise(vec2(z / 17.0 - beat * 1.3, sign(w) * 3.0 + seed)));
        b += mix(lemon, white, exp(-aw / 4.0)) * exp(-pow(w / rag, 2.0)) * belly * 0.95;
        // what dances round it: arcs that leave it and come back, and ends that lift off and trail
        for (int i = 0; i < 8; i++) { float fi = float(i), sd = seed + fi * 17.0 + floor((beat + fi) / 2.0) * 3.0, z0 = 40.0 + 330.0 * h(sd), L = 60.0 + 120.0 * h(sd + 1.0), t = (z - z0) / L; if (t < 0.0 || t > 1.0) continue;
            float side = h(sd + 2.0) < 0.5 ? -1.0 : 1.0, H = 12.0 + 30.0 * h(sd + 3.0), loop = step(0.5, h(sd + 4.0));
            float y = side * H * mix(pow(t, 1.35) * 1.15, sin(3.1416 * t) * 0.75, loop) + fold(t * 3.5, sd) * 5.0 * smoothstep(0.0, 0.2, t);
            float slope = H / L * mix(1.5, 2.4 * abs(cos(3.1416 * t)), loop), d = abs(w - y) / sqrt(1.0 + slope * slope), k = mix(1.7, 0.7, t * (1.0 - loop));
            b += (mix(white, lemon, 0.35 + 0.4 * t) * exp(-pow(d / k, 2.0)) * 1.0 + lemon * exp(-d / 4.5) * 0.26) * mix(1.0 - 0.6 * t, 1.0, loop) * smoothstep(1.0, 0.78, t) * smoothstep(0.0, 0.08, t); }
        c += b * path * gone; }
    // ---- the burst where it strikes
    if (hit > 0.0 && back < 0.5) { float b = smoothstep(0.0, 0.10, hit), die = 1.0 - smoothstep(0.16, 0.72, hit);
        vec2 dv = (p - M) / max(dM, 1.0); float petal = noise(dv * 1.5 + seed) * 0.65 + noise(dv * 3.1 + seed * 2.0) * 0.35, grow = 0.55 + 0.75 * smoothstep(0.0, 0.5, hit);
        float ball = exp(-pow(dM / (40.0 * b * grow), 2.0)), pt = exp(-dM / ((22.0 + 62.0 * petal) * b * grow + 1.0));
        c += (white * ball * 1.9 + mix(lemon, white, pt) * pt * 1.15 + vec3(0.92, 0.62, 0.12) * exp(-dM / 120.0) * 0.45) * b * die;
        for (int i = 0; i < 6; i++) { float fi = float(i), sd = seed + 200.0 + fi * 7.0, a = (h(sd) - 0.5) * 4.4; vec2 dir = vec2(sin(a), -cos(a));         // ends thrown off it, mostly upwards
            float run = smoothstep(0.0, 0.40, hit); vec2 wp = whip(p - M - dir * 70.0 * run, dir, 40.0 + 95.0 * run * h(sd + 1.0) + 25.0, (h(sd + 3.0) - 0.5) * 1.1, sd, 1.5); c += mix(white, lemon, 0.4 + 0.6 * wp.y) * wp.x * b * (1.0 - smoothstep(0.25, 0.75, hit)); } }
    // ---- the garnet is left white-hot, and cools to its own red as the light leaves
    float ember = smoothstep(0.0, 0.08, hit) * (1.0 - smoothstep(0.15, 0.95, suck));
    c += mix(lemon, white, 0.35) * mask * ember * 1.25 + vec3(0.9, 0.60, 0.14) * exp(-dM / 26.0) * ember * 0.42;

    // ---- the crystal: takes the light in, and closes on it
    float close = smoothstep(0.80, 1.0, suck), end = 1.0 - smoothstep(0.965, 1.0, progress), rays = 0.42 + 0.30 * noise(vec2(an * 2.5 + seed, progress * 7.0));
    float corona = exp(-max(dA - 20.0, 0.0) / (8.0 + 30.0 * (0.4 + rays))) * max(smoothstep(0.55, 1.0, form) * 0.6 * (1.0 - back), back * (0.45 + 0.75 * close));
    float rc = 20.0 + 70.0 * (1.0 - close), a = (corona + exp(-pow((dA - rc) / 11.0, 2.0)) * smoothstep(0.0, 0.4, close) * back * 0.45) * end;
    c += gold(clamp(a, 0.0, 1.0)) * a;

    c = 1.0 - exp(-c * 1.35);
    col.rgb = col.rgb + c * (1.0 - col.rgb * 0.7);
    col.a = max(col.a, clamp(max(c.r, max(c.g, c.b)) * 0.55, 0.0, 1.0));
    col.rgb = max(col.rgb + (hash2(p + progress) - 0.5) / 200.0 * step(0.004, col.a), 0.0);          // a grain, so the long gradients do not band
    fragColor = col * qt_Opacity;
}
