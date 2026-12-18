#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D GateSampler;
uniform sampler2D RecordsSampler;
uniform sampler2D RamSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(RamSampler,0)));
    fragColor=texelFetch(RamSampler,xy,0);
    if (row(GateSampler,0).r==2u) { fragColor=vec4(0); return; }
    if (row(GateSampler,0).r==0u) return;
    for (int pid=0;pid<PEERS;++pid) {
        uvec4 event=at(RecordsSampler,ivec2(4,pid));
        if (event.r==0u) continue;
        uvec4 extent=at(RecordsSampler,ivec2(2,pid));
        int bank=int(at(RecordsSampler,ivec2(0,pid)).g);
        if (xy.y/256!=bank) continue;
        int local=(xy.y%256)*256+xy.x-pair16(extent.rg)-pair16(event.gb);
        if (local>=0 && local<=int(event.a))
            fragColor=color(event.a==0u ? row(SceneSampler,slot(pid)+7)
                                        : at(SceneSampler,windowPixel(pid,false,local)));
    }
}
