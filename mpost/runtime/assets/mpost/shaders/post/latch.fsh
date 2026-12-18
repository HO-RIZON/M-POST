#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D InputSampler;
uniform sampler2D PreviousSampler;
layout(std140) uniform Lane { vec4 Codec; };
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    int x=int(texCoord.x*7.0);
    uvec4 oldField=row(PreviousSampler,x);
    fragColor=color(oldField);
    if (!fits(SceneSampler) || row(SceneSampler,0)!=OPEN) return;
    uint session=row(SceneSampler,slot(0)+11).r;
    bool registered=false;
    for(int pid=0;pid<PEERS;++pid)
        if(row(SceneSampler,slot(pid)+10)==uvec4(uint(Codec.x),session,0,0)) registered=true;
    bool fresh=!registered || row(PreviousSampler,4).r!=session;
    if (x==4) { fragColor=color(uvec4(session,0,0,0)); return; }
    if (fresh) fragColor=vec4(0);
    if (row(InputSampler,0).a!=255u) return;
    uvec4 incoming=row(InputSampler,3), prior=row(PreviousSampler,3);
    int seq=int(incoming.g)*256+int(incoming.b);
    int old=fresh ? 0 : int(prior.g)*256+int(prior.b);
    uvec4 sightings=fresh ? uvec4(0) : row(PreviousSampler,5);
    int seen=pair16(sightings.rg), gaps=pair16(sightings.ba);
    if (x==5) {
        if (seq>seen) {
            int missed=seen==0 ? 0 : seq-seen-1;
            fragColor=color(uvec4(bytes16(seq),bytes16(min(65535,gaps+missed))));
        }
        return;
    }
    bool retired=old==0;
    for (int pid=0;pid<PEERS;++pid) {
        if (row(SceneSampler,slot(pid)+10)==uvec4(uint(Codec.x),session,0,0) &&
            pair16(row(SceneSampler,slot(pid)+1).rg)==old &&
            !live(row(SceneSampler,slot(pid)).r)) retired=true;
    }
    if (x==6) {
        uvec4 counts=fresh ? uvec4(0) : oldField;
        int repeats=pair16(counts.rg)+(seq==seen ? 1 : 0);
        int busy=pair16(counts.ba)+(seq>seen && !retired ? 1 : 0);
        fragColor=color(uvec4(bytes16(min(65535,repeats)),bytes16(min(65535,busy))));
        return;
    }
    int dataSlot=int(Codec.y)-1;
    int bank=dataSlot<0 ? 0 : dataSlot/3;
    uvec4 control=row(SceneSampler,CONTROL_BASE+bank);
    uint laneBit=dataSlot<0 ? (Codec.x==3.0 ? 1u : 2u) : (1u<<uint(dataSlot%3));
    bool enabled=control.a==0u || control.g!=row(InputSampler,0).r || (control.r & laneBit)!=0u;
    if (seq>old && retired && enabled) fragColor=color(row(InputSampler,x));
}
