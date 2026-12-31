#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D ArmedSampler;
uniform sampler2D GateSampler;
layout(location=0) out vec4 fragColor;
void main() {
    uvec4 gate=row(GateSampler,0);
    if (gate.r==2u) { fragColor=vec4(0); return; }
    if (gate.b==1u) { fragColor=color(uvec4(1,0,0,0)); return; }
    fragColor=gate.g==1u ? color(row(ArmedSampler,0)) : color(uvec4(gate.r,0,0,0));
}
