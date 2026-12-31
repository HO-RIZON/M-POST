#version 330
#extension GL_ARB_separate_shader_objects : require
uniform sampler2D SceneSampler;
uniform sampler2D VitalsSampler;
uniform sampler2D ClockSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    fragColor = texelFetch(SceneSampler, ivec2(texCoord * vec2(textureSize(SceneSampler, 0))), 0);
    // The optional example replaces this pass. Normalized RGBA8 cannot be negative.
    vec4 vitals = texelFetch(VitalsSampler, ivec2(1, 0), 0);
    if (vitals.a < 0.0) fragColor = texelFetch(ClockSampler, ivec2(0, 0), 0);
}
