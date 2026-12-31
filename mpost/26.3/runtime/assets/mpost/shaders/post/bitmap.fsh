#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D RecordsSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy = ivec2(texCoord * vec2(64, 128));
    int bank = xy.y / 32;
    int base = 32 * ((xy.y % 32) * 64 + xy.x);
    uint mask = 0u;
    for (int pid=0; pid<PEERS; ++pid) {
        uvec4 d = at(RecordsSampler, ivec2(0,pid));
        if (!live(d.r) || int(d.g) != bank) continue;
        uvec4 extent = at(RecordsSampler, ivec2(2,pid));
        int start = pair16(extent.rg);
        int lo = clamp(start-base, 0, 32), hi = clamp(start+pair16(extent.ba)+1-base, 0, 32);
        if (hi > lo) mask |= (0xffffffffu >> uint(32-(hi-lo))) << uint(lo);
    }
    fragColor = color(uvec4(mask, mask>>8u, mask>>16u, mask>>24u) & 255u);
}
