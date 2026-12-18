#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D ReceiptSampler;
layout(std140) uniform Endpoint { vec4 Config; }; // stable key and role
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
const uvec4 TEST_WORD = uvec4(0, 127, 128, 255);
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(SceneSampler,0)));
    fragColor=texelFetch(SceneSampler,xy,0);
    if (!fits(SceneSampler) || row(SceneSampler,0)!=OPEN) return;
    int role=int(Config.y), pid=-1, tx=-1, rx=-1;
    uint session=row(SceneSampler,slot(0)+11).r;
    uvec4 identity=uvec4(uint(Config.x)+1u,session,0,0);
    for (int i=0;i<PEERS;++i) {
        if (pid<0 && row(SceneSampler,slot(i)+9).r==0u) pid=i;
        uvec4 previous=row(SceneSampler,slot(i)+10);
        if (previous==uvec4(1,session,0,0) || previous==uvec4(3,session,0,0)) tx=i;
        if (previous==uvec4(2,session,0,0)) rx=i;
    }
    if (pid<0) return;
    int base=slot(pid);
    if (xy==ivec2(base+9,0)) { fragColor=color(identity); return; }
    int hashSource=xy.x-RECEIPT_BASE;
    if (xy.y==0 && role==1 && hashSource>=0 && hashSource<PEERS) {
        fragColor=color(at(ReceiptSampler,ivec2(2,hashSource*257+256))); return;
    }
    if (role==1) {
        uvec4 grant=at(ReceiptSampler,ivec2(0,PEERS*257));
        tx=grant.r==session && grant.b==1u ? int(grant.g) : -1;
    }
    if (xy==ivec2(base+13,0) && role==0) {
        fragColor=color(asBytes(hashWord(2166136261u,TEST_WORD))); return;
    }
    if (tx<0 || rx<0 || row(SceneSampler,base+10)!=identity) return;
    uvec4 desc=row(SceneSampler,slot(tx));
    uvec4 id=row(SceneSampler,slot(tx)+1);
    uvec4 a=uvec4(0), b=uvec4(0), body=uvec4(0);
    if (role==0 && desc.r==0u) {
        a=uvec4(ALLOC,0,rx,0); b=uvec4(1,0,0,0);
    } else if (role==0 && desc.r==uint(WRITING) && pair16(id.rg)==1) {
        a=uvec4(PUT,0,0,0); b=uvec4(1,0,0,0); body=TEST_WORD;
    } else if (role==1 && desc.r==uint(READY) && desc.b==uint(pid) &&
               at(ReceiptSampler,ivec2(1,tx*257+256)).rgb==uvec3(session,tx,1) &&
               at(ReceiptSampler,ivec2(0,tx*257+256))==uvec4(id.rg,row(SceneSampler,slot(tx)+3).ba)) {
        a=uvec4(ACK,tx,0,at(ReceiptSampler,ivec2(1,tx*257+256)).a); b=at(ReceiptSampler,ivec2(0,tx*257+256));
    }
    if (xy.y!=0 || xy.x<base+5 || xy.x>base+8) return;
    if (xy.x==base+5) fragColor=color(a);
    if (xy.x==base+6) fragColor=color(b);
    if (xy.x==base+7) fragColor=color(body);
    if (xy.x==base+8 && a.r!=0u) fragColor=color(stamp(a,b,body));
}
