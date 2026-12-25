#version 440
// By day, a change of workspace: a streak of lightning along the pips' line (Zap.qml). It rides with the frame: a small ball at
// its centre, nothing ahead of that, a tail drawn out behind. It keeps to the middle of the plate's opening, clear of the metal. As long and as strong for one step as for many.
// `t` runs 0..1; at 0 and 1 there is nothing.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    vec2 size;           // px
    float cy;            // px: the pips' line
    float xa;            // px: the old pip
    float xb;            // px: the new one
    float seed;
    float xk;            // px: the frame, wherever it is just now
    float pace;          // the share of t the frame takes to travel
};
float h(float n) { return fract(sin(mod(n, 971.0) * 12.9898) * 43758.5453); }
float kink(float x, float s) { float i = floor(x), f = x - i; return mix(h(i + s * 37.7), h(i + 1.0 + s * 37.7), f) * 2.0 - 1.0; }
vec3 glow(float d, float w) { return vec3(1.00, 0.97, 0.80) * exp(-pow(d / (0.62 * w), 2.0)) * 1.15 + vec3(1.00, 0.78, 0.22) * exp(-d / (1.5 * w)) * 0.62 + vec3(0.62, 0.50, 0.07) * exp(-d / (5.2 * w)) * 0.30; }

void main() {
    vec2 p = qt_TexCoord0 * size;
    float y = p.y - cy, dir = xb < xa ? -1.0 : 1.0, beat = floor(t * 9.0);
    vec3 c = vec3(0.0);
    if (t > 0.0 && t < 1.0) {
        float K = smoothstep(0.0, 0.06, t) * (t < pace ? 1.0 : exp(-(t - pace) * 3.6)) * smoothstep(1.0, 0.82, t);
        float after = smoothstep(pace, 0.95, t), u = (p.x - xk) * dir;                          // u: px ahead of the frame
        float tail = mix(60.0, 18.0, after), nose = 9.0, into = smoothstep(4.0, 34.0, -u);      // the tail is drawn in once it has landed; its strands run together into the ball
        float s = u < 0.0 ? -u / tail : u / nose, taper = max(0.0, 1.0 - s);
        for (int i = 0; i < 4; i++) {
            float fi = float(i), sd = i == 0 ? seed : seed + fi * 11.0 + beat * 1.7, e = 1.2;
            float A = (i == 0 ? 2.6 : 5.2) * smoothstep(0.0, 0.5, taper) * into, off = i == 0 ? 0.0 : (fi - 2.0) * 2.6 * smoothstep(0.0, 0.6, taper) * into;
            float v0 = 0.75 * kink(p.x / 19.0, sd) + 0.25 * kink(p.x / 6.0, sd + 4.0), v1 = 0.75 * kink((p.x + e) / 19.0, sd) + 0.25 * kink((p.x + e) / 6.0, sd + 4.0);
            float sl = A * (v1 - v0) / e, d = abs(y - off - A * v0) / sqrt(1.0 + sl * sl);
            float br = i == 0 ? 1.0 : 0.70 * smoothstep(-0.5, 0.2, kink(p.x / 38.0, sd + 7.0));       // the thin ones come and go along their length
            c += glow(d, i == 0 ? mix(0.5, 1.5, taper) : 0.62) * smoothstep(0.0, 0.30, taper) * br * (0.85 + 0.3 * h(sd + 2.0)) * K;
        }
        // the ball, a little uneven, and the light along the tail
        float r = length(vec2(u, y)), an = atan(y, u), R = 1.0 + 0.10 * sin(an * 3.0 + beat * 2.1 + seed) + 0.07 * sin(an * 5.0 - beat * 3.7);
        c += (vec3(1.0, 0.97, 0.80) * exp(-pow(r * R / 6.8, 2.0)) * 1.05 + vec3(1.0, 0.77, 0.22) * exp(-r * R / 6.0) * 0.85) * K * smoothstep(26.0, 14.0, r);
        float rt = length(vec2(min(u, 0.0) / (0.055 * tail) + max(u, 0.0), y));
        c += vec3(1.0, 0.74, 0.20) * exp(-rt / 5.0) * 0.40 * K;
    }
    c *= smoothstep(20.0, 12.0, abs(y)) * smoothstep(24.0, 44.0, p.x) * smoothstep(size.x - 24.0, size.x - 44.0, p.x);          // inside the opening, off the scrollwork
    c = 1.0 - exp(-c * 1.25);
    fragColor = vec4(c, clamp(max(c.r, max(c.g, c.b)) * 0.60, 0.0, 1.0)) * qt_Opacity;
}
