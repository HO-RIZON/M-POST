#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D PacketSampler;
uniform sampler2D WordsSampler;
layout(std140) uniform Transfer { vec4 Layout; };
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(SceneSampler,0)));
    fragColor=texelFetch(SceneSampler,xy,0);
    if (!fits(SceneSampler) || row(SceneSampler,0)!=OPEN || xy.x>=WIDTH || xy.y>=HEIGHT) return;
    uint session=row(SceneSampler,slot(0)+11).r;
    uvec4 key=uvec4(uint(Layout.y),session,0,0);
    int pid=-1, receiver=-1;
    for (int i=0;i<PEERS;++i) {
        if (pid<0 && row(SceneSampler,slot(i)+9).r==0u) pid=i;
        if (row(SceneSampler,slot(i)+10)==uvec4(2,session,0,0)) receiver=i;
    }
    if (pid<0) return;
    int base=slot(pid);
    if (xy.y==0 && xy.x==base+9) { fragColor=color(key); return; }
    // Unused owner-mailbox words expose sampled sequence gaps and withholding under load.
    if (xy.y==0 && xy.x==base+15) {
        fragColor=color(uvec4(row(PacketSampler,5).ba,row(PacketSampler,6).rg)); return;
    }
    uvec4 id=row(PacketSampler,0), seq=row(PacketSampler,3);
    if (row(SceneSampler,base+10)!=key || id.a!=255u || receiver<0) return;
    int length=int(Layout.x);
    if (xy.y==0 && xy.x==base+13) {
        uvec4 expected=row(PacketSampler,1);
        if (length==2) expected=asBytes(hashWord(hashWord(2166136261u,expected),row(PacketSampler,2)));
        fragColor=color(expected); return;
    }
    int serial=int(seq.g)*256+int(seq.b);
    uvec4 d=row(SceneSampler,base), a=uvec4(0), b=uvec4(0), body=uvec4(0);
    int current=pair16(row(SceneSampler,base+1).rg);
    int offset=pair16(row(SceneSampler,base+3).rg);
    int span=min(WINDOW_WORDS,length-offset);
    int firstWord=(length==2 ? 1 : 0)+offset;
    if (xy.y!=0) {
        int local=(xy.y-windowPixel(pid,false,0).y)*32+xy.x;
        if (d.r==uint(WRITING) && serial==current && xy.x<32 && local>=0 && local<span)
            fragColor=color(row(WordsSampler,firstWord+local));
        return;
    }
    if (xy.x<base+5 || xy.x>base+8) return;
    if (!live(d.r) && serial>current) {
        a=uvec4(ALLOC,(id.r-17u)*2u+id.b,uint(receiver),0);
        b=uvec4(bytes16(serial),bytes16(length-1));
    } else if (d.r==uint(WRITING) && serial==current) {
        if (span<=0) return;
        a=uvec4(PUT,0,0,span-1); b=uvec4(bytes16(serial),bytes16(offset));
        if (span==1) body=row(WordsSampler,firstWord);
        else {
            uint hash=2166136261u;
            for (int i=0;i<span;++i) hash=hashWord(hash,row(WordsSampler,firstWord+i));
            body=asBytes(hash);
        }
    }
    if (xy.y==0 && xy.x==base+5) fragColor=color(a);
    if (xy.y==0 && xy.x==base+6) fragColor=color(b);
    if (xy.y==0 && xy.x==base+7) fragColor=color(body);
    if (xy.y==0 && xy.x==base+8 && a.r!=0u) fragColor=color(stamp(a,b,body));
}
