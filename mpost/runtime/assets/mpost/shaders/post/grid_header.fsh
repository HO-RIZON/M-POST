#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:grid.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D AnchorsSampler;
uniform sampler2D SamplesSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    vec2 start,dx,dy;
    fragColor=vec4(0);
    if (!basis(AnchorsSampler,start,dx,dy)) return;
    uvec4 id=gridSample(SceneSampler,start+2.0*dx+16.0*dy);
    uvec4 seq=gridSample(SceneSampler,start+8.0*dx);
    uvec4 low=gridSample(SceneSampler,start+12.0*dx);
    uvec4 high=gridSample(SceneSampler,start+13.0*dx+dy);
    if (id.a==0u || seq.a==0u || high.a==0u || low.a==0u ||
        id.r<17u || id.r>18u || id.g!=0u || id.b>1u ||
        seq.r!=0u || (seq.g==0u && seq.b==0u) || high.gb!=uvec2(81,45)) return;
    uint expected=low.r | (low.g<<8u) | (low.b<<16u) | (high.r<<24u);
    uint actual=2166136261u;
    for (int y=0;y<32;++y) for (int x=0;x<32;++x) {
        uvec4 b=uvec4(round(texelFetch(SamplesSampler,ivec2(x,y),0)*255.0));
        if (b.a==0u) return;
        actual=(actual^b.r)*16777619u; actual=(actual^b.g)*16777619u; actual=(actual^b.b)*16777619u;
    }
    if (actual!=expected) return;
    int field=int(texCoord.x*4.0);
    fragColor=vec4(field==0 ? id : field==3 ? seq : field==1 ? uvec4(low.rgb,high.r) : uvec4(0))/255.0;
}
