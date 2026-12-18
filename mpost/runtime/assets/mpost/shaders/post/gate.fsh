#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D ClockSampler;
uniform sampler2D LastSampler;
uniform sampler2D RosterSampler;
uniform sampler2D RecordsSampler;
layout(location=0) out vec4 fragColor;
void main() {
    bool same=row(LastSampler,1).r==1u && row(LastSampler,0)==row(ClockSampler,0);
    bool commit=fits(SceneSampler) && row(SceneSampler,0)==SEALED && !same;
    bool stopNow=fits(SceneSampler) && row(SceneSampler,0)==HALT;
    bool blocked=false;
    if (commit) {
        uint session=row(SceneSampler,slot(0)+11).r;
        for (int oldPid=0;oldPid<PEERS;++oldPid) {
            uvec4 oldKey=row(RosterSampler,oldPid);
            uvec4 record=at(RecordsSampler,ivec2(0,oldPid));
            if (oldKey.g!=session || !live(record.r) || record.a==0u) continue;
            bool present=false;
            for (int pid=0;pid<PEERS;++pid)
                if (row(SceneSampler,slot(pid)+9)==oldKey) present=true;
            if (!present) blocked=true;
        }
    }
    fragColor=color(uvec4(stopNow ? 2u : commit && !blocked ? 1u:0u,same ? 1u:0u,blocked ? 1u:0u,0));
}
