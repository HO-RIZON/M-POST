#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D InputSampler;
uniform sampler2D PreviousSampler;
layout(std140) uniform ControlRoute { vec4 Route; };
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    int x=int(texCoord.x*2.0);
    fragColor=color(row(PreviousSampler,x));
    if (!fits(SceneSampler) || row(SceneSampler,0)!=OPEN) return;
    uint session=row(SceneSampler,slot(0)+11).r;
    uvec4 old=row(PreviousSampler,0), id=row(InputSampler,0), seq=row(InputSampler,3);
    bool fresh=old.b!=session;
    if (fresh) fragColor=x==0 ? color(uvec4(3,17,session,0)) : vec4(0);
    uvec4 value=row(InputSampler,1);
    if (id.a==0u || (Route.x<0.0 && id.b!=0u) || value.rg!=uvec2(77,80) || value.b>3u ||
        row(InputSampler,2).rgb!=uvec3(67,84,1)) return;
    uvec4 prior=row(PreviousSampler,1);
    if (!fresh && int(seq.g)*256+int(seq.b)<=int(prior.g)*256+int(prior.b)) return;
    fragColor=x==0 ? color(uvec4(value.b,id.r,session,255)) : color(seq);
}
