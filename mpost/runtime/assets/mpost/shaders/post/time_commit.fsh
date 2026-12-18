#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D GateSampler;
uniform sampler2D ClockSampler;
uniform sampler2D LastSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    int x=int(texCoord.x*2.0);
    fragColor=color(row(LastSampler,x));
    if (row(GateSampler,0).r==1u)
        fragColor=color(x==0 ? row(ClockSampler,0) : uvec4(1,0,0,0));
}
