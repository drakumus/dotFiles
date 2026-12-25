#version 440
// The panel's stone, lit live: a normal map (rg = normal xy, b = cavity, a = shape) under one point light, the
// open tab's crystal on the bar. No light is painted into the texture.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float spread;        // 0..1: how far the light has spread since the panel opened
    vec2 lightPos;       // px, in the slab's own coordinates
    vec2 size;           // px
    vec2 lightPosB;      // px: the previous tab's crystal, fading out while the new one spreads
    float gainB;         // 0..1
    float front;         // px: how far the light has got on arrival (it follows the retreating smoke at a distance); huge otherwise
    float reach;         // px: the current light's reach (Light.reach)
    float reachB;        // px: the previous light's (Light.fullReach)
    float lift;          // px: how far above the surface the lights sit
    float frontRamp;     // px: the front's soft edge
    float hazeR;         // px: the haze's radius
    float gainA;         // 0..1: the current light; gainA + gainB stays 1 through a tab switch, so the stone keeps an even level
    float day;           // 0 = night, 1 = day: white light (and, where the metal is made here, gold)
};
layout(binding = 1) uniform sampler2D source;

// By day the magic is white (for now): the same strength as Craft.js lc() gives it. Only ever given light, not metal.
vec3 lc(vec3 c) { float L = 0.5 * c.b + 0.5 * dot(c, vec3(0.30, 0.59, 0.11)); return mix(c, L * vec3(1.0, 0.98, 0.945), day); }

void main() {
    vec4 t = texture(source, qt_TexCoord0);
    vec3 n = normalize(vec3(t.r * 2.0 - 1.0, t.g * 2.0 - 1.0, 0.0) + vec3(0.0, 0.0, sqrt(max(0.0, 1.0 - dot(t.rg * 2.0 - 1.0, t.rg * 2.0 - 1.0)))));
    vec2 p = qt_TexCoord0 * size;
    vec3 toL = vec3(lightPos - p, lift);
    float d = length(toL.xy);
    vec3 L = normalize(toL);
    float lam = max(0.0, dot(n, L));
    float fall = 1.0 / (1.0 + (d / reach) * (d / reach));
    float amb = 0.30 + 0.20 * n.z;                                     // no direction: only how much the surface faces out
    vec3 base = mix(vec3(46.0, 48.0, 66.0), vec3(53.0, 51.0, 52.0), day) / 255.0 * (t.b * 1.2);
    vec3 toB = vec3(lightPosB - p, lift);
    float dB = length(toB.xy);
    float lamB = max(0.0, dot(n, normalize(toB)));
    float fallB = 1.0 / (1.0 + (dB / reachB) * (dB / reachB));
    float inFront = smoothstep(front, front - frontRamp, d);
    vec3 lit = base * (amb + 2.1 * (lam * fall * (1.25 - 0.25 * spread) * gainA * inFront + lamB * fallB * gainB) * lc(vec3(0.70, 0.84, 1.0)));
    // the haze: a soft bluish veil that is strongest at the crystal, independent of the relief
    float tA = d / hazeR, tB = dB / hazeR;
    float hA = (0.16 * exp(-9.0 * tA) + 0.18 * exp(-1.9 * tA) * sqrt(max(0.0, 1.0 - tA))) * 0.5 * gainA * inFront;
    float hB = (0.16 * exp(-9.0 * tB) + 0.18 * exp(-1.9 * tB) * sqrt(max(0.0, 1.0 - tB))) * 0.5 * gainB;
    lit = mix(lit, lc(vec3(0.39, 0.65, 0.98)), clamp(hA + hB, 0.0, 1.0));
    fragColor = vec4(lit, 1.0) * t.a * qt_Opacity;
}
