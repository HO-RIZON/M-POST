#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
layout(std140) uniform Session { vec4 Profile; };
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(SceneSampler,0)));
    fragColor=texelFetch(SceneSampler,xy,0);
    if (fits(SceneSampler) && xy.y==0 && xy.x<WIDTH && row(SceneSampler,0)!=OPEN)
        fragColor=xy.x==0 ? color(OPEN) : vec4(0);
    if (fits(SceneSampler) && xy==ivec2(slot(0)+11,0)) fragColor=color(uvec4(uint(Profile.x),0,0,0));
}
