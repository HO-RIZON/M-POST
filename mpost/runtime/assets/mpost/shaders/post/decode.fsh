#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:display.glsl>
#include <mpost:sample_origin.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D AnchorsSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
bool sampleRGB(vec2 local,out uvec3 rgb) {
    ivec2 pos=origin(SceneSampler)+ivec2(floor(local+0.5));
    if (any(lessThan(pos,ivec2(0))) || any(greaterThanEqual(pos,textureSize(SceneSampler,0)))) return false;
    rgb=rgbaAt(SceneSampler,pos).rgb;
    return true;
}
void main() {
    fragColor=vec4(0);
    vec2 centers[3];
    for (int i=0;i<3;++i) {
        uvec4 bounds=rgbaAt(AnchorsSampler,ivec2(i,0));
        if (any(greaterThan(bounds.rg,bounds.ba)) || any(greaterThan(bounds.ba-bounds.rg,uvec2(24)))) return;
        centers[i]=(vec2(bounds.rg)+vec2(bounds.ba))*0.5;
    }
    vec2 start=centers[0], stepVec=centers[1]-start, shadow=centers[2]-start;
    if (length(stepVec)<2.0 || length(stepVec)>48.0 || length(shadow)<1.0 || length(shadow)>32.0) return;
    uvec3 text,shade,seq,check,id;
    // Reference glyphs occupy adjacent advances. Their midpoint falls in background.
    if (!sampleRGB(start+2.0*stepVec,text) || !sampleRGB(start+2.0*stepVec+shadow,shade) ||
        !sampleRGB(start+3.0*stepVec,seq) || !sampleRGB(start+4.0*stepVec,check) ||
        !sampleRGB(start+0.5*stepVec,id)) return;
    if (id.r<17u || id.r>18u || id.g!=0u || id.b>1u || seq.r!=0u || all(equal(seq,uvec3(0)))) return;
    if (check!=(text ^ shade.gbr ^ seq ^ id ^ uvec3(101,81,45))) return;
    int field=int(texCoord.x*4.0);
    uvec3 value=field==0 ? id : field==1 ? text : field==2 ? shade : seq;
    fragColor=packBytes(uvec4(value,255));
}
