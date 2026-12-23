#version 440
// Runtime lighting for a dash panel: one point light (the active tab).
//  - stone: albedo * (ambient + lambert(normal map) * falloff * light colour)
//  - shadows: the metal layer occludes the stone along the ray to the light
//  - metal: unlit layer * (ambient + falloff), extra shine near the light
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;          // effect size (px)
    vec2 stoneOrigin;   // stone rect inside the effect (px)
    vec2 stoneSize;
    vec3 light;         // light position (px), z = height above the panel
    vec4 lightColor;
    float radius;       // falloff radius (px)
    float ambient;
    float intensity;
    float fillRadius;   // second, wider light behind the key (same x/y, higher)
    float fillHeight;
    float fillIntensity;
    vec3 hover;           // hover light: position (px) + height
    vec4 hoverColor;
    float hoverRadius;
    float hoverIntensity; // 0 = off (fades in/out)
};
layout(binding = 1) uniform sampler2D albedo;
layout(binding = 2) uniform sampler2D normalMap;
layout(binding = 3) uniform sampler2D metal;

float falloff(vec2 p) { float d = length(vec3(light.xy - p, light.z)); return 1.0 / (1.0 + (d / radius) * (d / radius)); }
float hoverFalloff(vec2 p) { float d = length(vec3(hover.xy - p, hover.z)); return 1.0 / (1.0 + (d / hoverRadius) * (d / hoverRadius)); }
float fillFalloff(vec2 p) { float d = length(vec3(light.xy - p, fillHeight)); return 1.0 / (1.0 + (d / fillRadius) * (d / fillRadius)); }

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec4 mt = texture(metal, qt_TexCoord0);
    float f = falloff(p);
    float ff = fillFalloff(p);
    float hf = hoverIntensity > 0.0 ? hoverFalloff(p) * hoverIntensity : 0.0;

    // stone
    vec2 su = (p - stoneOrigin) / stoneSize;
    vec4 st = vec4(0.0);
    if (su.x >= 0.0 && su.y >= 0.0 && su.x <= 1.0 && su.y <= 1.0) {
        vec4 a = texture(albedo, su);
        vec3 n = texture(normalMap, su).rgb * 2.0 - 1.0;
        n.y = -n.y;                                  // image y runs down
        vec3 L = normalize(vec3(light.xy - p, light.z));
        L.y = -L.y;
        float lam = max(dot(normalize(n), L), 0.0);
        vec3 L2 = normalize(vec3(light.xy - p, fillHeight)); L2.y = -L2.y;   // fill: higher, so softer relief
        float lam2 = max(dot(normalize(n), L2), 0.0);
        vec3 L3 = normalize(vec3(hover.xy - p, hover.z)); L3.y = -L3.y;
        float lam3 = max(dot(normalize(n), L3), 0.0);
        vec3 lit = a.rgb * (ambient + (lam * f * intensity + lam2 * ff * fillIntensity) * lightColor.rgb + lam3 * hf * 1.6 * hoverColor.rgb);
        // shadow: metal between this pixel and the light (soft: 3 taps)
        vec2 toL = normalize(light.xy - p);
        float occ = 0.0;
        for (int k = 1; k <= 3; k++) occ += texture(metal, (p + toL * float(k) * 2.2) / size).a;
        lit *= 1.0 - 0.55 * clamp(occ / 3.0, 0.0, 1.0);
        st = vec4(lit * a.a, a.a);
    }

    // metal: same light, shinier close to it
    vec3 mrgb = mt.a > 0.0 ? mt.rgb / mt.a : vec3(0.0);
    vec3 ml = mrgb * (ambient * 1.6 + (f * intensity + ff * fillIntensity) * 0.7 * lightColor.rgb + hf * 1.2 * hoverColor.rgb)
            + pow(f, 3.0) * 0.25 * lightColor.rgb + pow(hf, 2.0) * 0.3 * hoverColor.rgb;
    vec4 mo = vec4(ml * mt.a, mt.a);

    fragColor = (mo + st * (1.0 - mo.a)) * qt_Opacity;
}
