#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:display.glsl>
#include <mpost:sample_origin.glsl>
uniform sampler2D SceneSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 tile=ivec2(texCoord*vec2(48,16));
    int marker=tile.x/16;
    uvec3 key=marker==0 ? MARK_A : marker==1 ? MARK_B : MARK_SHADOW;
    if (Codec.x==4.0)
        key=marker==0 ? uvec3(233,71,151) : marker==1 ? uvec3(31,193,249) : uvec3(199,109,53);
    if (Codec.x==5.0)
        key=marker==0 ? uvec3(239,91,29) : marker==1 ? uvec3(157,211,61) : uvec3(73,45,221);
    ivec2 first=ivec2(255), last=ivec2(0), size=textureSize(SceneSampler,0);
    ivec2 base=ivec2(tile.x%16,tile.y)*16;
    for (int y=0;y<16;++y) for (int x=0;x<16;++x) {
        ivec2 local=base+ivec2(x,y), pos=origin(SceneSampler)+local;
        if (any(lessThan(pos,ivec2(0))) || any(greaterThanEqual(pos,size))) continue;
        if (rgbaAt(SceneSampler,pos).rgb==key) {
            first=min(first,local); last=max(last,local);
        }
    }
    fragColor=packBytes(uvec4(first,last));
}
