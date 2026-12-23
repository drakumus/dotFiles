#version 440
// The panel arrives out of black smoke: it billows from the open tab's crystal, and the slab phases in behind
// the front as the smoke thins. progress 0..1.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;      // 0..1 over the whole arrival (cover, hold, drain)
    vec2 origin;         // screen px of this item's top-left: everything below is in screen px
    vec2 lightPos;       // screen px: the tab's crystal
    vec2 size;           // px
    vec4 rect;           // screen px: the slab itself (x, y, w, h); the smoke keeps to it
    float coverAt;       // progress at which the smoke has covered the slab (Arrival.coverAt)
    float catchAt;       // progress at which the crystal catches and the smoke starts to give way (Arrival.catchAt)
    float overhang;      // px: the rim stands this far outside the slab; the smoke stays solid over it
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
    float a = 0.5, s = 0.0;
    for (int k = 0; k < 5; k++) { s += a * vnoise(p); p = p * 2.03 + vec2(17.0, 9.0); a *= 0.5; }
    return s;
}

void main() {
    vec2 p = qt_TexCoord0 * size + origin;
    float time = progress * 1.9;
    vec2 away = p - lightPos;
    float dist = length(away);
    float d = dist / 1150.0;
    float burn = clamp((progress - catchAt) / (1.0 - catchAt), 0.0, 1.0);              // 0 until the crystal kindles, then 0..1 as its light expands
    // before the light: the smoke rolls and sinks. Once the crystal kindles, its light shoves the smoke outward.
    vec2 drift = vec2(time * 0.45, time * 1.25);
    vec2 q = p - normalize(away + vec2(0.001)) * burn * 230.0;
    float warp = fbm(q / 170.0 + drift * 0.55);
    float n = fbm(q / 105.0 + drift + warp * 2.2);                       // churning: the noise is dragged through itself
    float wisps = fbm(q / 44.0 + drift * 2.1 + n * 2.0);

    // 1. the smoke forms: it seeps out of the dark crystal as thin tendrils that thicken into a solid cloud. `age` is
    //    how long ago the leading edge passed this point; the densest wisps show first, then the gaps close. By
    //    coverAt it is solid over the whole slab (the panel is put underneath only then).
    // The thickening takes nearly the whole time up to coverAt everywhere (distance from the crystal only delays it a
    // little), so there is no stretch where finished smoke just sits waiting.
    float age = (progress / coverAt) * 1.72 - d * 0.35 - (n - 0.5) * 0.45;
    float billow = mix(n, wisps, 0.55);
    float thr = mix(0.60, 0.26, clamp(age, 0.0, 1.0));                  // what a wisp must be to show yet: only the densest at first
    float cover = max(smoothstep(thr - 0.07, thr + 0.09, billow) * smoothstep(0.0, 0.10, age), smoothstep(0.80, 1.15, age));
    // 2. from catchAt the crystal lights and its light expands from it, pushing the smoke away ahead of it
    float clear = smoothstep(0.0, 0.26, burn * 1.75 - d * 1.25 - (n - 0.5) * 0.34);

    // Solid while it holds (it hides the panel arriving underneath); it only breaks up into wisps where the light is
    // already pushing through it.
    float thin = clamp(0.55 + 0.9 * (wisps - 0.4), 0.0, 1.0);
    float dens = cover * (1.0 - clear) * mix(1.0, thin, smoothstep(0.0, 0.35, clear));
    // where it may be: the slab, plus the crystal it pours from and the neck between them
    float inside = min(min(p.x - rect.x, rect.x + rect.z - p.x), min(p.y - rect.y, rect.y + rect.w - p.y));
    float plume = max(30.0 - dist, min(24.0 - abs(away.x), min(away.y, rect.y + 12.0 - p.y)));
    dens *= smoothstep(-(overhang + 24.0), -(overhang + 3.0), max(inside, plume - (overhang + 3.0)) + (wisps - 0.5) * 18.0);     // solid over the slab and its overhanging rim, a ragged billowing edge beyond
    vec3 smoke = mix(vec3(0.003, 0.004, 0.008), vec3(0.085, 0.105, 0.185), smoothstep(0.35, 0.85, wisps) * (0.35 + 1.1 * n));   // black, with indigo in its folds
    float edge = clear * (1.0 - clear) * 4.0;                            // the retreating edge is lit by the light that drives it
    smoke += vec3(0.16, 0.34, 0.75) * (edge * 0.85 + burn * (1.0 - burn) * 0.25 / (1.0 + d * 6.0));
    vec4 col = vec4(smoke, 1.0) * dens;                                  // smoke only, over whatever is beneath
    fragColor = col * qt_Opacity;
}
