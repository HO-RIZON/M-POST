#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(SceneSampler,0)));
    fragColor=texelFetch(SceneSampler,xy,0);
    if (!fits(SceneSampler) || row(SceneSampler,0)!=OPEN || (xy.y<HEIGHT && xy.x<WIDTH) ||
        texCoord.x<0.06 || texCoord.x>=0.20) return;
    bool second=texCoord.y<0.44;
    float panelY=texCoord.y+(second ? 0.11 : 0.0);
    if (panelY<0.44 || panelY>=0.52) return;
    int source=-1, receiver=-1;
    uint state=0u, serial=0u, bank=0u;
    uvec4 received=uvec4(0),expected=uvec4(0);
    for (int pid=0;pid<PEERS;++pid) {
        uvec4 registered=row(SceneSampler,slot(pid)+9);
        if (registered.r==2u) receiver=pid;
        if ((second ? registered.r==4u : registered.r==1u || registered.r==3u) && registered==row(SceneSampler,slot(pid)+10)) {
            source=pid;
            expected=row(SceneSampler,slot(pid)+13);
            state=row(SceneSampler,slot(pid)).r;
            bank=row(SceneSampler,slot(pid)).g;
            serial=uint(pair16(row(SceneSampler,slot(pid)+1).rg));
        }
    }
    if (second && source<0) return;
    if (source>=0 && receiver>=0) received=row(SceneSampler,RECEIPT_BASE+source);
    // Opt-in 18-bit readout: LSB first, 16 serial bits followed by two bank bits.
    if (panelY>=0.507) {
        // First 16 bits: unseen sequence values; next 16: repeated valid samples.
        uvec4 counts=source<0 ? uvec4(0) : row(SceneSampler,slot(source)+15);
        int bit=min(31,int((texCoord.x-0.06)*32.0/0.14));
        uint group=uint(bit<16 ? pair16(counts.rg) : pair16(counts.ba));
        fragColor=((group>>uint(bit%16)) & 1u)!=0u ? vec4(1) : vec4(0,0,0,1);
        return;
    }
    if (panelY<0.46) {
        int bit=min(17,int((texCoord.x-0.06)*18.0/0.14));
        bool on=(((serial | (bank<<16u)) >> uint(bit)) & 1u)!=0u;
        fragColor=on ? vec4(1) : vec4(0,0,0,1);
        return;
    }
    if (state==uint(DONE)) fragColor=color(received==expected ? uvec4(26,217,194,255) : uvec4(231,54,48,255));
    else if (state==uint(EXPIRED) || state==uint(REJECT)) fragColor=color(uvec4(231,54,48,255));
    else fragColor=color(uvec4(255,149,30,255));
}
