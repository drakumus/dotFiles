#version 440
// A scrolling list fading out at its foot (ScrollFade.qml): the list itself goes clear, so whatever it lies on shows through.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float foot;          // the faded part, as a fraction of the list's height
};
layout(binding = 1) uniform sampler2D source;
void main() { fragColor = texture(source, qt_TexCoord0) * smoothstep(0.0, foot, 1.0 - qt_TexCoord0.y) * qt_Opacity; }
