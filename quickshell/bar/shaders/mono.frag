// Tray icons in one colour: the light parts of the icon in `color`, its dark
// parts and its transparent parts left out (Spotify: a disc with the waves cut
// out). With `silhouette` set (symbolic icons, drawn dark on purpose) the
// whole shape is kept instead. Compile: qsb --qt6 -o mono.frag.qsb mono.frag
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 color;
    float silhouette;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 p = texture(source, qt_TexCoord0);
    vec3 rgb = p.a > 0.0 ? p.rgb / p.a : vec3(0.0);
    float lum = dot(rgb, vec3(0.299, 0.587, 0.114));
    float keep = max(smoothstep(0.2, 0.4, lum), silhouette);
    float a = p.a * keep;
    fragColor = vec4(color.rgb * a, a) * qt_Opacity;
}
