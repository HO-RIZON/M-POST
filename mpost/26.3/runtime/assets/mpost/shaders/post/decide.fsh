#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D GateSampler;
uniform sampler2D RecordsSampler;
uniform sampler2D BitmapSampler;
uniform sampler2D RosterSampler;
layout(std140) uniform Policy { vec4 Settings; }; // requester, timeout in committed frames
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;

// Scan 32-bit words, accumulating the free run across word boundaries.
int firstFit(int bank, int size) {
    int run = 0;
    for (int word=0; word<2048; ++word) {
        uvec4 b = at(BitmapSampler, ivec2(word%64, bank*32+word/64));
        uint mask = b.r | (b.g<<8u) | (b.b<<16u) | (b.a<<24u);
        if (mask == 0u) {
            if (run+32 >= size) return word*32-run;
            run += 32;
        } else if (mask == 0xffffffffu) {
            run = 0;
        } else {
            for (int bit=0; bit<32; ++bit) {
                run = ((mask >> uint(bit)) & 1u) == 0u ? run+1 : 0;
                if (run == size) return word*32+bit-size+1;
            }
        }
    }
    return -1;
}
void main() {
    ivec2 xy = ivec2(texCoord * vec2(5, PEERS));
    int pid = xy.y, field = xy.x, sender = int(Settings.x);
    uvec4 old = at(RecordsSampler, xy);
    fragColor = color(old);
    if (row(GateSampler,0).r==2u) { fragColor=vec4(0); return; }
    if (row(GateSampler,0).r==0u) return;
    // A changed registration invalidates the whole prior generation before dispatch.
    for (int peer=0;peer<PEERS;++peer) {
        if (row(SceneSampler,slot(peer)+9)!=row(RosterSampler,peer)) {
            if (sender!=0) return; // Already reconciled by the first ordered pass.
            fragColor=vec4(0);
            uvec4 owner=row(SceneSampler,slot(pid)+9);
            for (int oldPid=0;oldPid<PEERS;++oldPid) {
                uvec4 prior=at(RecordsSampler,ivec2(0,oldPid));
                if (owner.r==0u || owner!=row(RosterSampler,oldPid) ||
                    !live(prior.r) || prior.a!=1u) continue;
                // Retain permanent storage for a surviving owner. A departed
                // receiver loses read access until the owner releases the range.
                int receiver=-1;
                for (int k=0;k<PEERS;++k)
                    if (int(prior.b)<PEERS && row(SceneSampler,slot(k)+9)==row(RosterSampler,int(prior.b)))
                        receiver=k;
                prior.b=uint(receiver<0 ? 255 : receiver);
                if (receiver<0) prior.r=7u;
                if (field==0) fragColor=color(prior);
                else if (field!=4) fragColor=color(at(RecordsSampler,ivec2(field,oldPid)));
            }
            return;
        }
    }
    uvec4 d = at(RecordsSampler, ivec2(0,pid)); // state, bank, receiver, permanent
    uvec4 ident = at(RecordsSampler, ivec2(1,pid)); // serial, idle age
    uvec4 extent = at(RecordsSampler, ivec2(2,pid)); // start, length minus one
    uvec4 progress = at(RecordsSampler, ivec2(3,pid)); // next write, current read
    uvec4 writeEvent = at(RecordsSampler, ivec2(4,pid)); // PUT accepted this frame
    int base = slot(sender);
    uvec4 a = row(SceneSampler,base+5), b = row(SceneSampler,base+6);
    uvec4 body = row(SceneSampler,base+7);
    bool valid = row(RosterSampler,sender).r!=0u && a.r != 0u && row(SceneSampler,base+8) == stamp(a,b,body);
    int serial = pair16(b.rg), index = pair16(b.ba);
    bool matches = serial != 0 && serial == pair16(ident.rg);
    int span=int(a.a)+1;
    int count = pair16(extent.ba)+1;
    if (sender == 0) writeEvent = uvec4(0);
    if (valid && int(a.r)==ALLOC && pid==sender && !live(d.r) && serial>pair16(ident.rg)
            && a.g<4u && a.b<uint(PEERS) && a.a<=1u && row(RosterSampler,int(a.b)).r!=0u) {
        int start = firstFit(int(a.g), index+1);
        d = uvec4(start<0 ? REJECT : WRITING, a.gba);
        ident = uvec4(b.rg,0,0);
        extent = uvec4(bytes16(max(start,0)), b.ba);
        progress = uvec4(0);
    } else if (valid && int(a.r)==PUT && pid==sender && matches && int(d.r)==WRITING
            && index == pair16(progress.rg) && span<=WINDOW_WORDS && index+span<=count &&
            (span==1 || windowHash(SceneSampler,pid,false,span,2166136261u)==asUint(body))) {
        writeEvent = uvec4(1, b.ba, a.a);
        progress.rg = bytes16(index+span);
        ident.ba = uvec2(0);
        if (index+span == count) d.r = uint(READY);
    } else if (valid && int(a.r)==ACK && int(a.g)==pid && int(d.b)==sender
            && matches && int(d.r)==READY && index==pair16(progress.ba) && span<=WINDOW_WORDS && index+span<=count) {
        ident.ba = uvec2(0);
        if (index+span<count) progress.ba = bytes16(index+span);
        else if (d.a==0u) d.r = uint(DONE);
        else d.r = 7u; // permanent, consumed, still occupies its range
    } else if (valid && int(a.r)==FREE && sender==pid && matches && d.a==1u) {
        d.r = uint(CLOSED);
    } else if (valid && int(a.r)==EXIT && (pid==sender || int(d.b)==sender)
            && matches && live(d.r) && d.a==0u) {
        d.r = uint(CLOSED);
    }
    if (field==0) fragColor=color(d);
    if (field==1) fragColor=color(ident);
    if (field==2) fragColor=color(extent);
    if (field==3) fragColor=color(progress);
    if (field==4) fragColor=color(writeEvent);
}
