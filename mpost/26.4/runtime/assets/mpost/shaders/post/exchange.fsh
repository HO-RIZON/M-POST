#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D GateSampler;
uniform sampler2D SavedSampler;
uniform sampler2D ArmedSampler;
uniform sampler2D RosterSampler;
uniform sampler2D RecordsSampler;
uniform sampler2D RamSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(SceneSampler,0)));
    fragColor=texelFetch(SceneSampler,xy,0);
    if (!fits(SceneSampler)) return;
    if (xy.y>=HEIGHT || xy.x>=WIDTH) {
        // A persisted timeout produces a visible warning even without the monitor.
        if (row(SceneSampler,0)==SEALED && xy.x>=WIDTH+2 && xy.x<WIDTH+18 && xy.y>=6 && xy.y<22) {
            for (int i=0;i<PEERS;++i) if (at(RecordsSampler,ivec2(0,i)).r==uint(EXPIRED) || row(GateSampler,0).b==1u) {
                bool mark=(xy.x>=WIDTH+9 && xy.x<WIDTH+12 && ((xy.y>=12 && xy.y<19) || xy.y==9));
                fragColor=mark ? vec4(0,0,0,1) : color(uvec4(255,175,36,255));
            }
        }
        return;
    }
    uvec4 header=row(SceneSampler,0);
    if (header==SEALED || header==OPEN || header==HALT) {
        fragColor=texelFetch(SavedSampler,xy,0);
        return;
    }
    if (row(ArmedSampler,0).r!=1u || row(GateSampler,0).g==1u) return;
    if (xy.y>0) {
        int group=(xy.y-1)/WINDOW_ROWS;
        if (group<PEERS || xy.x>=32) return;
        int owner=group-PEERS;
        uvec4 desc=at(RecordsSampler,ivec2(0,owner));
        if (desc.r!=uint(READY)) return;
        uvec4 extent=at(RecordsSampler,ivec2(2,owner));
        int offset=pair16(at(RecordsSampler,ivec2(3,owner)).ba);
        int within=((xy.y-1)%WINDOW_ROWS)*32+xy.x;
        if (offset+within<=pair16(extent.ba))
            fragColor=texelFetch(RamSampler,ramXY(int(desc.g),pair16(extent.rg)+offset+within),0);
        return;
    }
    if (xy.x==0) { fragColor=color(OPEN); return; }
    int pid=(xy.x-1)/STRIDE, field=(xy.x-1)%STRIDE;
    fragColor=vec4(0);
    // A receiver may run before the sender publishes this frame.
    if (field==13 && row(RosterSampler,pid).r==1u) fragColor=color(at(RosterSampler,ivec2(pid,1)));
    if (field==10) fragColor=color(row(RosterSampler,pid));
    if (field<4) fragColor=color(at(RecordsSampler,ivec2(field,pid)));
    uvec4 d=at(RecordsSampler,ivec2(0,pid));
    if (field==4 && d.r==uint(READY)) {
        int start=pair16(at(RecordsSampler,ivec2(2,pid)).rg);
        int offset=pair16(at(RecordsSampler,ivec2(3,pid)).ba);
        fragColor=texelFetch(RamSampler,ramXY(int(d.g),start+offset),0);
    }
}
