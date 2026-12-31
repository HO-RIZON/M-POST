#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D SavedSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(WIDTH,HEIGHT));
    uvec4 header = row(SceneSampler, 0);
    fragColor = texelFetch(SavedSampler, xy, 0);
    if (fits(SceneSampler) && header != OPEN && header != SEALED && header != HALT)
        fragColor = texelFetch(SceneSampler, xy, 0);
}
