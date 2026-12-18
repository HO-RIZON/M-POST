#version 330
#extension GL_ARB_separate_shader_objects : require

layout(location = 0) out vec4 fragColor;

void main() {
    int slot = int(gl_FragCoord.x);
    // 32 candidate pixels, with 0, 9..11 and 31 already occupied.
    fragColor = slot == 0 ? vec4(1.0, 14.0, 0.0, 128.0) / 255.0 : vec4(0.0);
}
