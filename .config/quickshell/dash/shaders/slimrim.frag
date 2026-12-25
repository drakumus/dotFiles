#version 440
// The slim forged rim of buttons and boxes, in the panel rim's steel and lit the same way (rimrelit.frag): by the
// open tab's crystal, wherever it is. There is no image: the rim is a rounded rectangle's outline with a worked
// section (a round outer bead, a groove, a lower inner band), and its surface direction comes from that section.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float spread;
    vec2 lightPos;       // px, in this item's own coordinates
    vec2 size;           // px
    vec2 lightPosB;
    float gainB;
    float front;
    float reach;
    float reachB;
    float lift;
    float frontRamp;
    float gainA;
    float r;             // corner radius of the rim's centre line
    float inset;         // the centre line's distance in from the item's edge
    float rimW;          // the section's scale: the rim is about 4.6 * rimW across
    float level;         // 0..1: how bright this rim is held (an unselected button's is a little duller)
    float own;           // 0..1: the control's own light (hover, selected), which its rim catches from inside
    float cham;          // > 0: the corners are cut straight across, this far along each edge (a window frame's); 0: round
    float halo;          // > 0: a light outside the rim, this strong (the active window's glow, over its neighbours)
    float haloW;         // px: how far it reaches (it has faded to about a third by then)
    float keyline;       // px: a black band this wide outside the rim (fills the slit between two windows' rails); 0: none
    float day;           // 0 = night, 1 = day: white light (and, where the metal is made here, gold)
};

float box(vec2 p) {      // signed distance to the centre line; negative inside
    if (cham > 0.0) {    // a box with its corners cut at 45 degrees, the cuts' ends eased a little
        vec2 q = abs(p - size * 0.5) - (size * 0.5 - inset - 1.5);
        q = (q.y > q.x) ? q.yx : q.xy;
        q.y += cham;
        if (q.y < 0.0 && q.y + q.x * (1.0 - 1.41421356) < 0.0) return q.x - 1.5;
        if (q.x < q.y) return (q.x + q.y) * 0.70710678 - 1.5;
        return length(q) - 1.5;
    }
    vec2 q = abs(p - size * 0.5) - (size * 0.5 - inset - r);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
// the section: height 0..1 at distance s from the centre line (outward positive)
float sect(float s) {
    float a = (s - 0.62 * rimW) / (0.95 * rimW);         // outer bead, round and proud
    float b = (s + 1.05 * rimW) / (1.25 * rimW);         // inner band, lower
    return max(sqrt(max(0.0, 1.0 - a * a)), 0.62 * sqrt(max(0.0, 1.0 - b * b)));
}

// By day the magic is white (for now): the same strength as Craft.js lc() gives it. Only ever given light, not metal.
vec3 lc(vec3 c) { float L = 0.5 * c.b + 0.5 * dot(c, vec3(0.30, 0.59, 0.11)); return mix(c, L * vec3(1.0, 0.98, 0.945), day); }

void main() {
    vec2 p = qt_TexCoord0 * size;
    float s = box(p), e = 0.35;
    vec2 g = normalize(vec2(box(p + vec2(e, 0.0)) - box(p - vec2(e, 0.0)), box(p + vec2(0.0, e)) - box(p - vec2(0.0, e))) + 1e-5);
    float h = sect(s);
    float dh = (sect(s + e) - sect(s - e)) / (2.0 * e) * rimW * 1.5;
    vec3 n = normalize(vec3(-dh * g, 1.0));
    float outer = 1.57 * rimW, inner = -2.3 * rimW;
    float cover = smoothstep(outer + 0.55, outer - 0.25, s) * smoothstep(inner - 0.55, inner + 0.25, s);
    float ao = 0.35 + 0.65 * smoothstep(0.0, 0.55, h);

    vec3 toA = vec3(lightPos - p, lift), toB = vec3(lightPosB - p, lift);
    float d = length(toA.xy), dB = length(toB.xy);
    vec3 LA = normalize(toA), LB = normalize(toB);
    float fall = 1.0 / (1.0 + (d / reach) * (d / reach)), fallB = 1.0 / (1.0 + (dB / reachB) * (dB / reachB));
    float inFront = smoothstep(front, front - frontRamp, d);
    float gA = fall * (1.25 - 0.25 * spread) * gainA * inFront, gB = fallB * gainB;
    float lam = max(0.0, dot(n, LA)) * gA + max(0.0, dot(n, LB)) * gB;
    vec3 V = vec3(0.0, 0.0, 1.0);
    float hA = max(0.0, dot(n, normalize(LA + V))), hB = max(0.0, dot(n, normalize(LB + V)));
    float sA = sqrt(fall) * (1.25 - 0.25 * spread) * gainA * inFront, sB = sqrt(fallB) * gainB;
    float sheen = pow(hA, 14.0) * sA + pow(hB, 14.0) * sB;
    float glint = pow(hA, 110.0) * sA + pow(hB, 110.0) * sB;
    float amb = (0.15 + 0.18 * n.z) * (0.45 + 0.55 * ao);
    // the control's own light, from inside: the faces that look inward take it
    float inward = max(0.0, dot(n.xy, -g)) * own;
    vec3 tone = mix(vec3(0.62, 0.66, 0.72), vec3(0.76, 0.64, 0.38), day) * lc(vec3(0.84, 0.93, 1.05));
    vec3 lit = tone * (amb + 1.05 * lam + 0.85 * sheen) * level + ao * glint * 1.15 * level * lc(vec3(0.80, 0.91, 1.0))
             + lc(vec3(0.42, 0.66, 1.0)) * inward * 0.9;
    // the shadow it casts on whatever it sits on, as the bar's and the panel rim's do
    float ss = box(p - vec2(0.6, 2.0));
    float shadow = 0.55 * smoothstep(outer + 2.6, outer - 0.6, ss) * smoothstep(inner - 2.6, inner + 0.6, ss) * (1.0 - cover);
    // the halo: light spilling outward from the rim's outer edge. It is added to whatever it falls on (little of it
    // covers), so it shows on a neighbour's bright rail as well as on anything dark.
    float hl = halo * exp(-max(0.0, s - outer) / max(haloW, 0.1)) * smoothstep(outer - 0.5, outer + 0.5, s) * (1.0 - cover);
    vec3 col = lit * cover + lc(vec3(0.66, 0.78, 0.97)) * hl;
    float key = keyline > 0.0 ? smoothstep(outer + keyline + 0.5, outer + keyline - 0.5, s) * (1.0 - cover) * step(inner, s) : 0.0;
    fragColor = vec4(col, max(max(cover + shadow * (1.0 - min(1.0, halo * 2.0)), key), hl * 0.35)) * qt_Opacity;
}
