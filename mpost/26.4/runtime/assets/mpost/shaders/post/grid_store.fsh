#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D OldMetaSampler;
uniform sampler2D NewMetaSampler;
uniform sampler2D DecodedSampler;
uniform sampler2D SamplesSampler;
uniform sampler2D PreviousSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    int word=int(texCoord.x*768.0);
    fragColor=texelFetch(PreviousSampler,ivec2(word,0),0);
    if (row(DecodedSampler,0).a!=255u || row(DecodedSampler,3)!=row(NewMetaSampler,3) ||
        (row(OldMetaSampler,3)==row(NewMetaSampler,3) && row(OldMetaSampler,4)==row(NewMetaSampler,4))) return;
    uvec4 value=uvec4(0);
    for (int j=0;j<4;++j) {
        int b=word*4+j, pixel=b/3;
        value[j]=at(SamplesSampler,ivec2(pixel%32,pixel/32))[b%3];
    }
    fragColor=color(value);
}
