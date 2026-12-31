#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D RecordsSampler;
uniform sampler2D GateSampler;
layout(std140) uniform Policy { vec4 Settings; };
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(5,PEERS));
    uvec4 value=at(RecordsSampler,xy);
    uvec4 d=at(RecordsSampler,ivec2(0,xy.y));
    if (row(GateSampler,0).r==1u && live(d.r) && d.a==0u) {
        uvec4 ident=at(RecordsSampler,ivec2(1,xy.y));
        int age=pair16(ident.ba)+1;
        if (xy.x==0 && age>int(Settings.y)) value.r=uint(EXPIRED);
        if (xy.x==1) value.ba=bytes16(min(age,65535));
    }
    fragColor=color(value);
}
