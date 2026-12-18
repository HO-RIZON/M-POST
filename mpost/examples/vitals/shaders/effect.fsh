#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>

uniform sampler2D SceneSampler;
uniform sampler2D VitalsSampler;
EXTRA_UNIFORMS
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;

void main() {
    ivec2 size = textureSize(SceneSampler, 0);
    ivec2 pixel = ivec2(texCoord * vec2(size));
    fragColor = texelFetch(SceneSampler, pixel, 0);
    uvec4 metadata = row(VitalsSampler, 1);
    if (metadata.a != 1u || (metadata.b & EFFECT_MASK) == 0u) return;
    APPLY_VITALS
}
