#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D GateSampler;
uniform sampler2D PreviousSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    int pid=int(texCoord.x*float(PEERS));
    int line=int(texCoord.y*2.0);
    fragColor=texelFetch(PreviousSampler,ivec2(pid,line),0);
    if (row(GateSampler,0).r==2u) { fragColor=vec4(0); return; }
    if (row(GateSampler,0).r==1u)
        fragColor=color(row(SceneSampler,slot(pid)+(line==0 ? 9 : 13)));
}
