#version 440
// The panel's steel rim, lit live by the open tab's crystal, as the stone is (slab.frag). Two maps from
// design/panel3d/rim.py: `source`, the steel's own tone under an even, directionless light, and `normals`
// (rg = surface direction, b = occlusion). All the light and shade on the rim's form is worked out here from where
// the crystal is: a bead is bright on the side that faces the crystal, wherever that is, and glints there.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float spread;        // 0..1: how far the light has spread since the panel opened
    vec2 lightPos;       // px, in this item's own coordinates
    vec2 size;           // px
    vec2 lightPosB;      // px: the previous tab's crystal, fading out while the new one spreads
    float gainB;         // 0..1
    float front;         // px: how far the light has got on arrival; huge otherwise
    float reach;         // px: the current light's reach
    float reachB;        // px: the previous light's
    float lift;          // px: how far above the surface the lights sit
    float frontRamp;     // px: the front's soft edge
    float hazeR;         // px: the haze's radius
    float gainA;         // 0..1: the current light
    float day;           // 0 = night, 1 = day: white light (and, where the metal is made here, gold)
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D normals;

// By day the magic is white (for now): the same strength as Craft.js lc() gives it. Only ever given light, not metal.
vec3 lc(vec3 c) { float L = 0.5 * c.b + 0.5 * dot(c, vec3(0.30, 0.59, 0.11)); return mix(c, L * vec3(1.0, 0.98, 0.945), day); }

void main() {
    vec4 t = texture(source, qt_TexCoord0);            // premultiplied
    vec4 m = texture(normals, qt_TexCoord0);
    vec3 d3 = m.rgb / max(m.a, 0.001);
    vec2 nxy = d3.rg * 2.0 - 1.0;
    vec3 n = normalize(vec3(nxy, sqrt(max(0.0, 1.0 - dot(nxy, nxy))) + 0.001));
    float ao = d3.b;
    vec2 p = qt_TexCoord0 * size;
    vec3 toA = vec3(lightPos - p, lift), toB = vec3(lightPosB - p, lift);
    float d = length(toA.xy), dB = length(toB.xy);
    vec3 LA = normalize(toA), LB = normalize(toB);
    float fall = 1.0 / (1.0 + (d / reach) * (d / reach)), fallB = 1.0 / (1.0 + (dB / reachB) * (dB / reachB));
    float inFront = smoothstep(front, front - frontRamp, d);
    float gA = fall * (1.25 - 0.25 * spread) * gainA * inFront, gB = fallB * gainB;
    float lam = max(0.0, dot(n, LA)) * gA + max(0.0, dot(n, LB)) * gB;
    vec3 V = vec3(0.0, 0.0, 1.0);
    // Steel, not plastic: little matte light, and two mirror lobes that take the steel's own tone, a broad sheen
    // and a tight hot glint. The glint falls off more slowly than the matte light, so far beads still catch it.
    float hA = max(0.0, dot(n, normalize(LA + V))), hB = max(0.0, dot(n, normalize(LB + V)));
    float sA = sqrt(fall) * (1.25 - 0.25 * spread) * gainA * inFront, sB = sqrt(fallB) * gainB;
    float sheen = pow(hA, 14.0) * sA + pow(hB, 14.0) * sB;
    float glint = pow(hA, 110.0) * sA + pow(hB, 110.0) * sB;
    float amb = (0.15 + 0.18 * n.z) * (0.45 + 0.55 * ao);
    vec3 tone = t.rgb * lc(vec3(0.84, 0.93, 1.05));
    vec3 lit = tone * (amb + 1.05 * lam + 0.85 * sheen) + t.a * ao * glint * 1.15 * lc(vec3(0.80, 0.91, 1.0));
    float tA = d / hazeR, tB = dB / hazeR;
    float zA = (0.16 * exp(-9.0 * tA) + 0.18 * exp(-1.9 * tA) * sqrt(max(0.0, 1.0 - tA))) * 0.5 * gainA * inFront;
    float zB = (0.16 * exp(-9.0 * tB) + 0.18 * exp(-1.9 * tB) * sqrt(max(0.0, 1.0 - tB))) * 0.5 * gainB;
    lit = mix(lit, lc(vec3(0.39, 0.65, 0.98)) * t.a, clamp(zA + zB, 0.0, 1.0));
    fragColor = vec4(lit, t.a) * qt_Opacity;
}
