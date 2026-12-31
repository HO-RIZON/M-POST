#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D PreviousSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(PreviousSampler,0)));
    fragColor=texelFetch(PreviousSampler,xy,0);
    if (!fits(SceneSampler) || row(SceneSampler,0)!=OPEN) return;
    uint session=row(SceneSampler,slot(0)+11).r;
    int receiver=-1;
    for (int i=0;i<PEERS;++i)
        if (row(SceneSampler,slot(i)+10)==uvec4(2,session,0,0)) receiver=i;
    ivec2 grantSlot=ivec2(0,PEERS*257);
    if (receiver<0) {
        if (xy==grantSlot || xy.y%257==256) fragColor=vec4(0);
        return;
    }
    uvec4 last=at(PreviousSampler,grantSlot);
    int sender=-1;
    for (int n=1;n<=PEERS;++n) {
        int i=(int(last.g)+n)%PEERS, base=slot(i);
        uvec4 key=row(SceneSampler,base+10), d=row(SceneSampler,base);
        if (key.g==session && (key.r==1u || cmdSource(key.r)) &&
            d.r==uint(READY) && int(d.b)==receiver) { sender=i; break; }
    }
    if (sender<0) return;
    int base=slot(sender), metaY=sender*257+256;
    uvec4 id=row(SceneSampler,base+1);
    int index=pair16(row(SceneSampler,base+3).ba);
    int span=min(WINDOW_WORDS,pair16(row(SceneSampler,base+2).ba)+1-index);
    if (span<=0) return;
    uvec4 tag=uvec4(session,sender,1,span-1);
    uvec4 next=uvec4(id.rg,bytes16(index));
    uvec4 previous=at(PreviousSampler,ivec2(0,metaY));
    uvec4 oldTag=at(PreviousSampler,ivec2(1,metaY));
    bool sameStream=oldTag.rgb==tag.rgb && previous.rg==id.rg;
    if (index!=0 && (!sameStream || (previous!=next && pair16(previous.ba)+int(oldTag.a)+1!=index))) return;
    int local=(xy.y%257)*256+xy.x-index;
    bool dataPixel=xy.y/257==sender && xy.y%257<256 && local>=0 && local<span;
    if (xy!=grantSlot && !(xy.y==metaY && xy.x<=2) && !dataPixel) return;
    if (row(SceneSampler,base+10).r==1u && index+span==pair16(row(SceneSampler,base+2).ba)+1) {
        if (xy==grantSlot || xy.y/257==sender) {
            uint before=index==0 ? 2166136261u : asUint(at(PreviousSampler,ivec2(2,metaY)));
            uint digest=(sameStream && previous==next) ? asUint(at(PreviousSampler,ivec2(2,metaY)))
                                                      : windowHash(SceneSampler,sender,true,span,before);
            if (digest!=asUint(row(SceneSampler,base+13))) return;
        }
    }
    if (xy==grantSlot) { fragColor=color(tag); return; }
    if (sameStream && previous==next) return;
    if (xy==ivec2(2,metaY)) {
        uint hash=index==0 ? 2166136261u : asUint(at(PreviousSampler,xy));
        fragColor=color(asBytes(windowHash(SceneSampler,sender,true,span,hash)));
    }
    if (xy.y/257==sender && xy.y%257<256) {
        if (local>=0 && local<span) fragColor=color(at(SceneSampler,windowPixel(sender,true,local)));
    }
    if (xy==ivec2(0,metaY)) fragColor=color(next);
    if (xy==ivec2(1,metaY)) fragColor=color(tag);
}
