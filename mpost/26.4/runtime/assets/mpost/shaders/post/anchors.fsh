#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:display.glsl>
uniform sampler2D TilesSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    int marker=int(texCoord.x*3.0);
    uvec2 first=uvec2(255), last=uvec2(0);
    for (int y=0;y<16;++y) for (int x=0;x<16;++x) {
        uvec4 bounds=rgbaAt(TilesSampler,ivec2(marker*16+x,y));
        first=min(first,bounds.rg); last=max(last,bounds.ba);
    }
    fragColor=packBytes(uvec4(first,last));
}
