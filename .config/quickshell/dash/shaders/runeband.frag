#version 440
// The band of runes round the knob on a stone's end: bar/rune-band.png (the band laid flat) wrapped round a cylinder
// whose axis is the bar's centre line. `bulge` would show it a little from the plate's side (each ring an arc); it is
// 0, square-on like the knob, so the rings are straight. The near half is bright; the far half shows dimly above and below the knob, which hides the
// rest of it. It is light, so it is added to what is behind it.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;        // px: this item
    float radius;     // px: the band's radius (half its height on screen)
    float bulge;      // px: how far the middle of the near half stands toward the plate
    float band;       // px: the texture's width along the stone
    float dir;        // 1: the plate is to the right, -1: to the left
    float turn;       // turns: which part of the band faces us (0.05 = the first rune, 0.15 = the second ...)
    float lit;        // 0.35 resting .. 1 flaring
    float knob;       // px: radius of the knob the band floats round; it hides the far half behind it
    float spread;     // 1 = the filaments at their usual distance; more = pulled apart
    float day;           // 0 = night, 1 = day: white light (and, where the metal is made here, gold)
};
layout(binding = 1) uniform sampler2D source;
// By day the magic is white (for now): the same strength as Craft.js lc() gives it. Only ever given light, not metal.
vec3 lc(vec3 c) { float L = 0.5 * c.b + 0.5 * dot(c, vec3(0.30, 0.59, 0.11)); return mix(c, L * vec3(1.0, 0.98, 0.945), day); }


vec3 strip(float along, float around) {              // along: px from the band's middle toward the plate; around: turns
    float u = along / (band * spread) + 0.5;         // always sampled, never inside a branch: the texture repeats, so the
    return texture(source, vec2(u, around)).rgb * step(0.0, u) * step(u, 1.0);      // coordinates run on smoothly and its mip level is always defined
}

void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * size;
    float s = clamp(p.y / radius, -0.9999, 0.9999);
    float th = asin(s), c = sqrt(1.0 - s * s), x = p.x * dir;
    // near half: brightest where it faces us, and brighter still on the rune at the front
    vec3 near = strip(x - bulge * c, dir * th / 6.2831853 + turn);
    near *= (0.30 + 0.70 * pow(c, 0.9)) * (1.0 + 0.55 * exp(-(th * th) / 0.10));
    // far half: seen from behind, through the air above and below the knob
    float xa = x + bulge * c;
    vec3 far = strip(xa, dir * (3.14159265 - th) / 6.2831853 + turn) * 0.15 * (0.35 + 0.65 * c) * smoothstep(knob - 0.5, knob + 1.5, abs(p.y));
    vec3 col = (near + far) * smoothstep(1.0, 0.93, abs(p.y / radius));      // the rim of the cylinder, softened
    col = lc(col) * (0.42 + 0.58 * lit);
    float a = clamp(max(col.r, max(col.g, col.b)) * 0.55, 0.0, 1.0);
    fragColor = vec4(col, a) * qt_Opacity;
}
