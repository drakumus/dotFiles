#version 440
// The garnet in the panel's bottom rail as a small light source (GemLight.qml): what it adds to the stone, the rail and its own setting,
// from their surface maps. Only adds light (alpha 0), and only where there is stone or metal to catch it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;
    vec2 pos;            // px: this item's top-left on the slab
    vec2 slab;           // px: the slab's size
    vec2 gem;            // px: the garnet, on the slab
    float overhang;      // px: the rim stands this far outside the slab
};
layout(binding = 1) uniform sampler2D stone;
layout(binding = 2) uniform sampler2D rimTone;
layout(binding = 3) uniform sampler2D rimData;
layout(binding = 4) uniform sampler2D seatTone;
layout(binding = 5) uniform sampler2D seatData;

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
    vec2 p = pos + qt_TexCoord0 * size, v = p - gem, su = (v + vec2(36.0, 28.0)) / vec2(72.0, 56.0), ru = (p + overhang) / (slab + 2.0 * overhang);
    vec3 c = vec3(0.0);
    if (p.x > 0.0 && p.y > 0.0 && p.x < slab.x && p.y < slab.y) c = gemOnStone(texture(stone, p / slab), v);
    vec4 r = texture(rimTone, ru); c = gemOnMetal(r, texture(rimData, ru), v) + c * (1.0 - r.a);
    if (su.x > 0.0 && su.x < 1.0 && su.y > 0.0 && su.y < 1.0) { vec4 s = texture(seatTone, su); c = gemOnMetal(s, texture(seatData, su), v) + c * (1.0 - s.a); }
    fragColor = vec4(c, 0.0) * qt_Opacity;
}
