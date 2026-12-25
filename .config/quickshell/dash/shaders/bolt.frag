#version 440
// The day's magic on the bar: lightning between the two knobs, behind the middle plate (Bolt.qml). The "knobs" below are the crosses
// at the spears' roots: the blaze sits there, and the blade stands inside the beam that runs out of it. After the dragonslayer's
// lightning: a white-hot burst with gold rays and whiskers at its source, a thick braided beam that frays at its tip, and
// short hooked sparks clinging to what it strikes. Both bolts leave their knobs together and meet at the middle of the
// plate: how far each has got is a share of its own way, so the one with the longer way is the faster.
// That is a workspace being made (`undo` 0). When one is closed (`undo` 1) it runs backwards: the plate lets its charge go, the bolts
// run out from its middle, leaving it dark behind them, and the spears drink them in.
// `t` runs 0..1 over one strike; at 1 there is nothing. It is light: added to what is behind it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;             // 0..1 through the strike
    vec2 size;           // px
    float cy;            // px: the bar's centre line
    float xl;            // px: the left knob's tip
    float xr;            // px: the right knob's
    float xm;            // px: the middle of the plate
    float plate;         // px: half the plate's length
    float seed;          // a new shape each strike
    float power;         // 1 = a workspace made or removed, less for a switch
    float launch;        // share of the strike spent gathering at the knobs
    float meet;          // ...and when the bolts meet
    float part;          // 0 = the light behind the plate, 1 = the sparks in front of it
    float undo;          // 0 = made, 1 = closed
    float tail;          // closed: when the last of the light has reached the spears
    float spear;         // px: from the cross to the spear's point
};

float h(float n) { return fract(sin(mod(n, 971.0) * 12.9898) * 43758.5453); }
float kink(float x, float s) { float i = floor(x), f = x - i; return mix(h(i + s * 37.7), h(i + 1.0 + s * 37.7), f) * 2.0 - 1.0; }      // straight between its corners, as lightning is
float ring(float an, float n, float s) { float x = (an / 6.2831853 + 0.5) * n + 0.5 + 3.0 * h(s), i = floor(x), f = x - i; return mix(h(mod(i, n) + s * 37.7), h(mod(i + 1.0, n) + s * 37.7), f) * 2.0 - 1.0; }      // the same round a circle, without a seam
float jag(float x, float s) { return 0.56 * kink(x / 47.0, s) + 0.30 * kink(x / 17.0, s + 3.0) + 0.16 * kink(x / 6.5, s + 7.0); }

float way(float x) { return x < xm ? (x - xl) / (xm - xl) : (xr - x) / (xr - xm); }       // 0 at a knob .. 1 at the middle
float room(float x) {                                                                      // how far a strand may stray: none at the knob, less behind the plate
    float d = min(x - xl, xr - x), in_ = smoothstep(plate + 26.0, plate - 14.0, abs(x - xm));
    return mix(13.0, 7.0, in_) * smoothstep(-2.0, 90.0, d);
}
// a line of light: a white core, a gold body, a dim olive haze
vec3 glow2(float d, float dh, float w) {      // dh: the distance the haze goes by
    d = max(d, 0.0);
    return vec3(1.00, 0.97, 0.80) * exp(-pow(d / (0.62 * w), 2.0)) * 1.15 + vec3(1.00, 0.78, 0.22) * exp(-d / (1.5 * w)) * 0.62 + vec3(0.62, 0.50, 0.07) * exp(-dh / (5.2 * w)) * 0.30;
}
vec3 glow(float d, float w) { return glow2(d, max(d, 0.0), w); }

// little hooked sparks along a row of 26 px cells: arcs of small circles, a little kinked. lo, hi: how far they sit from the centre line
vec3 hooks(vec2 p, float y, float beat2, float lo, float hi, float x0min, float x0max, float gap, float sc) {
    vec3 c = vec3(0.0);
    for (int j = -1; j <= 1; j++) for (int row = 0; row < 2; row++) {
        float cell = floor(p.x / 26.0) + float(j), id = cell + float(row) * 77.0 + beat2 * 13.0 + seed, r = h(id);
        if (r < 0.42) continue;
        float x0 = (cell + h(id + 1.0)) * 26.0, sg = row == 0 ? -1.0 : 1.0;
        if (x0 < x0min || x0 > x0max || abs(x0 - xm) < gap) continue;
        vec2 q = vec2(p.x - x0, y - sg * mix(lo, hi, h(id + 2.0)));
        float R = (4.0 + 5.5 * h(id + 3.0)) * sc, an = atan(q.y, q.x), a0 = 6.2832 * h(id + 4.0), span = 1.0 + 1.5 * h(id + 5.0);
        float da = abs(mod(an - a0 + 3.14159, 6.28318) - 3.14159);
        c += glow(abs(length(q) - R - 0.9 * kink(an * 5.0 + 30.0, id)), 0.72) * smoothstep(span, span * 0.6, da);
    }
    return c;
}

void main() {
    vec2 p = qt_TexCoord0 * size;
    float y = p.y - cy, s = way(p.x), beat = floor(t * 22.0);                               // the shape jumps, it does not flow
    float reach = clamp((t - launch) / (meet - launch), 0.0, 1.0); reach = reach * (0.55 + 0.45 * reach);      // the bolts gather speed
    float after = max(0.0, t - meet), fade = exp(-after * 6.5) * smoothstep(1.0, 0.86, t);
    float fl = t < 1.0 ? 0.80 + 0.35 * h(beat + seed * 5.0) : 1.0;
    float hot = (t < meet ? 1.0 : fade) * step(0.0001, t) * step(t, 0.9999) * fl * power;
    float shown = smoothstep(reach + 0.004, reach - 0.03, s) * smoothstep(-0.022, 0.004, s);             // up to the tip
    float body = smoothstep(0.0, 0.42, reach - s);                                          // thick behind, frayed toward the tip
    if (t >= meet) { shown = smoothstep(-0.022, 0.004, s); body = 1.0; }
    float left = smoothstep(launch + 0.06, tail, t), end = exp(-max(0.0, t - tail) * 7.0) * smoothstep(1.0, 0.86, t), far0 = 1.0 - s;      // closing: how much of the way the light has let go of
    if (undo > 0.5) {
        shown = smoothstep(reach + 0.004, reach - 0.03, far0) * smoothstep(left * 1.06 - 0.07, left * 1.06, far0) * smoothstep(-0.022, 0.004, s) * step(t, tail);
        body = smoothstep(0.0, 0.42, reach - far0) * smoothstep(0.0, 0.30, far0 - left);
        hot = step(0.0001, t) * fl * power;
    }
    vec3 c = vec3(0.0);

    if (part < 0.5) {
        // ---- the bolt: one trunk that keeps its line through the strike, and three strands that jump about it
        float a = room(p.x);
        for (int i = 0; i < 4; i++) {
            float fi = float(i), sd = i == 0 ? seed : seed * 3.0 + fi * 11.0 + beat * 1.7;
            float k0 = jag(p.x, seed), k1 = i == 0 ? jag(p.x, seed + 50.0 + beat) : jag(p.x, sd);
            float v = i == 0 ? 0.80 * k0 + 0.20 * k1 : 0.45 * k0 + 0.80 * k1;
            float q0 = jag(p.x + 1.5, i == 0 ? seed : sd), q1 = jag(p.x - 1.5, i == 0 ? seed : sd), sl = a * (q0 - q1) / 3.0;
            float w = i == 0 ? mix(0.75, 2.3, body) : mix(0.55, 0.95, body);
            float dy = abs(y - a * v), d = dy / sqrt(1.0 + sl * sl);
            float br = i == 0 ? 1.0 : 0.55 * smoothstep(-0.55, 0.15, kink(p.x / 60.0, fi * 7.0 + beat * 3.1));          // a strand comes and goes along its length
            c += glow2(d, dy * 0.85, w * mix(0.7, 1.0, power)) * br * hot * shown;
        }
        // forks: short, hooked, off the trunk
        for (int j = -1; j <= 1; j++) {
            float cell = floor(p.x / 52.0) + float(j), r = h(cell + beat * 5.3 + seed), x0 = (cell + h(cell * 1.7 + beat)) * 52.0;
            if (r < 0.45) continue;
            float dr = x0 < xm ? 1.0 : -1.0, len = 16.0 + 22.0 * h(cell + 9.0 + beat), u = (p.x - x0) * dr / len;
            if (u < 0.0 || u > 1.0) continue;
            float sg = h(cell + 4.0 + beat) < 0.5 ? -1.0 : 1.0, yy = room(x0) * 0.8 * jag(x0, seed) + sg * (4.0 + 13.0 * r) * pow(u, 0.7) * (1.25 - 0.45 * u) + 1.6 * kink(p.x / 5.0, cell + beat);
            float far = way(x0);
            c += glow(abs(y - yy) * 0.8, 0.80 * (1.0 - 0.7 * u)) * 0.75 * hot * (undo > 0.5 ? step(1.0 - far, reach) * step(left, 1.0 - far) * step(t, tail) : step(far, reach)) * step(0.0, far);
        }
        // ---- the bursts at the knobs: gather, blaze as the bolt leaves, sink
        float gather = smoothstep(0.0, launch, t) * (t < launch ? 1.0 : mix(1.0, 0.55, smoothstep(launch, meet, t))) * (t < meet ? 1.0 : fade);
        float small = 1.0;
        if (undo > 0.5) { gather = smoothstep(meet - 0.05, meet + 0.03, t) * end * 0.85; small = mix(1.0, 0.45, smoothstep(meet + 0.05, 0.9, t)); }      // blazes as the bolts arrive, then draws in to the point
        for (int k = 0; k < 2; k++) {
            float dir = k == 0 ? 1.0 : -1.0; vec2 q = vec2((p.x - (k == 0 ? xl : xr)) * dir, y) / small; float r = length(q);
            if (r > 170.0) continue;
            float stone = mix(0.40, 1.0, smoothstep(-26.0, -5.0, q.x));                  // behind the cross is the stone: lit, not drowned
            float an = atan(q.y, q.x), B = gather * fl * power * stone, edge = smoothstep(170.0, 110.0, r), rw = length(q * vec2(0.55, 1.0));      // the bar is low, so the blaze spreads along it                        // nothing is cut off by the window's edge
            c += (vec3(1.0, 0.98, 0.86) * exp(-pow(rw / 9.0, 2.0)) * 1.9 + vec3(1.0, 0.80, 0.25) * exp(-rw / 13.0) * 1.35 + vec3(0.80, 0.55, 0.09) * exp(-rw / 24.0) * 0.60) * B * edge;
            float ray = pow(0.5 + 0.5 * ring(an, 41.0, seed + beat * 0.5), 3.0) + 0.6 * pow(0.5 + 0.5 * ring(an, 94.0, seed + 5.0 + beat * 0.5), 4.0);
            c += vec3(1.0, 0.74, 0.24) * ray * exp(-r / (20.0 + 26.0 * abs(cos(an)))) * smoothstep(3.0, 11.0, r) * 1.25 * B * edge;
            for (int w = 0; w < 5; w++) {                                                   // whiskers
                float fw = float(w), aw = 6.2832 * h(fw * 3.3 + seed + floor(beat / 2.0) * 2.1), L = 26.0 + 50.0 * h(fw + beat * 0.7);
                float da = an - aw; da = abs(mod(da + 3.14159, 6.28318) - 3.14159);
                float bend = 0.22 * kink(r / 9.0, fw + seed + beat);
                da = abs(mod(an - aw - bend + 3.14159, 6.28318) - 3.14159);
                c += glow(r * da, 0.55) * smoothstep(L, L * 0.5, r) * smoothstep(4.0, 10.0, r) * step(da, 1.2) * 0.7 * B * edge;
            }
        }
        // ---- the beam the blade stands in: thick at the cross, thinning past the point. It climbs the blade before the bolt leaves
        for (int k = 0; k < 2; k++) {
            float u = (k == 0 ? p.x - xl : xr - p.x) / spear;
            if (u < -0.12 || u > 1.9) continue;
            float lead = undo > 0.5 ? 1.0 : 1.35 * smoothstep(0.0, launch * 1.1, t) + 0.6 * smoothstep(launch, launch + 0.05, t), k2 = k == 0 ? 0.0 : 31.0;
            float on = smoothstep(lead + 0.02, lead - 0.35, u) * smoothstep(-0.12, 0.03, u) * smoothstep(1.9, 0.7, u) * gather * fl * power;
            float w = mix(4.6, 1.3, smoothstep(0.0, 1.5, u)) * (0.85 + 0.30 * h(beat + k2)), rag = 1.9 * kink(p.x / 7.0, seed + beat + k2) + 1.1 * kink(p.x / 3.1, seed + beat * 2.0 + k2);
            float d = abs(y + 0.55 * rag * smoothstep(0.1, 0.9, u)) + 0.5 * max(0.0, rag) * smoothstep(0.0, 0.4, u);
            c += (vec3(1.0, 0.98, 0.84) * exp(-pow(d / w, 2.0)) * 1.25 + vec3(1.0, 0.80, 0.24) * exp(-d / (1.5 * w)) * 0.75 + vec3(0.66, 0.56, 0.08) * exp(-abs(y) / (3.6 * w)) * 0.42) * on;
        }
        // ---- where they meet
        vec2 m = vec2((p.x - xm) / 2.6, y); float rm = length(m), F = exp(-after * 16.0) * step(meet, t) * step(t, 0.9999) * power;
        if (undo > 0.5) F = smoothstep(0.0, launch, t) * exp(-max(0.0, t - launch) * 14.0) * power;
        c += (vec3(1.0, 0.97, 0.82) * exp(-pow(rm / 9.0, 2.0)) * 1.3 + vec3(1.0, 0.76, 0.22) * exp(-rm / 12.0) * 0.8) * F;
    } else {
        // ---- in front: hooked sparks. On the plate's metal: from the middle outward once it is struck; when one is closed they leave the middle first
        float beat2 = floor(t * 16.0), S = step(meet, t) * step(t, 0.96) * exp(-after * 5.0) * power, wide = min(clamp(after * 6.0, 0.0, 1.0) * plate, plate - 12.0), gap = 0.0;
        if (undo > 0.5) { S = smoothstep(0.0, 0.03, t) * step(t, meet) * power; wide = plate - 12.0; gap = plate * smoothstep(launch, meet, t); }
        if (S > 0.0 && abs(p.x - xm) < plate + 14.0) c += hooks(p, y, beat2, 12.0, 19.0, xm - wide, xm + wide, gap, 1.0) * S * 1.15;
        // ...and on the spears, for as long as they are charged
        float C = undo > 0.5 ? smoothstep(meet - 0.02, meet + 0.03, t) * end : smoothstep(0.0, launch, t) * (t < meet ? 1.0 : exp(-after * 5.0)) * step(t, 0.96);
        if (C > 0.0) {
            if (p.x < xl + spear + 30.0) c += hooks(p, y, beat2, 3.0, 13.0, xl + 6.0, xl + spear + 12.0, 0.0, 0.85) * C * power;
            if (p.x > xr - spear - 30.0) c += hooks(p, y, beat2, 3.0, 13.0, xr - spear - 12.0, xr - 6.0, 0.0, 0.85) * C * power;
        }
    }
    c *= smoothstep(0.0, 11.0, p.y) * smoothstep(size.y, size.y - 11.0, p.y);                   // gone before the window ends
    c = 1.0 - exp(-c * 1.25);                                                               // burns to white, never clips
    float al = clamp(max(c.r, max(c.g, c.b)) * 0.60, 0.0, 1.0);
    fragColor = vec4(c, al) * qt_Opacity;
}
