#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 size = textureSize(SceneSampler,0);
    ivec2 xy = ivec2(texCoord * vec2(size));
    fragColor = texelFetch(SceneSampler,xy,0);
    if (!fits(SceneSampler) || row(SceneSampler,0)!=OPEN) return;
    ivec2 panel = ivec2(xy.x-136,size.y-1-xy.y-2);
    if (panel.x<0 || panel.x>=80 || panel.y<0 || panel.y>=80 || panel.y%10>=8) return;
    uint key = 5u + uint(panel.y/10);
    for (int pid=0; pid<PEERS; ++pid) {
        int base = slot(pid);
        uvec4 current = row(SceneSampler,base+9);
        if (current.r!=key || current!=row(SceneSampler,base+10)) continue;
        uvec4 descriptor = row(SceneSampler,base);
        if (panel.x>=8) {
            int bit = (panel.x-8)/4;
            uint serialAndBank = uint(pair16(row(SceneSampler,base+1).rg)) | (descriptor.g<<16u);
            fragColor = ((serialAndBank>>uint(bit)) & 1u)!=0u ? vec4(1) : vec4(0,0,0,1);
        } else if (descriptor.r==uint(DONE)) {
            bool valid = row(SceneSampler,RECEIPT_BASE+pid)==row(SceneSampler,base+13);
            fragColor = valid ? vec4(0.10,0.85,0.76,1) : vec4(0.91,0.21,0.19,1);
        } else {
            fragColor = descriptor.r==0u ? vec4(0.25,0.25,0.25,1) :
                        (descriptor.r==uint(REJECT) || descriptor.r==uint(EXPIRED) ?
                        vec4(0.91,0.21,0.19,1) : vec4(1,0.58,0.12,1));
        }
        return;
    }
}
