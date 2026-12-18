#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
layout(std140) uniform Closing { vec4 Mode; };
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(SceneSampler,0)));
    fragColor=texelFetch(SceneSampler,xy,0);
    if (fits(SceneSampler) && xy==ivec2(0) && row(SceneSampler,0)==OPEN) fragColor=color(Mode.x>0.0 ? HALT : SEALED);
}
