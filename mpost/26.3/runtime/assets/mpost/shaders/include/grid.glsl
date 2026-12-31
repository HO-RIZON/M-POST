#include <mpost:sample_origin.glsl>
// The three reference dots are 32 design pixels apart along the two axes.
bool basis(sampler2D anchors,out vec2 start,out vec2 dx,out vec2 dy) {
    vec2 p[3];
    for (int i=0;i<3;++i) {
        uvec4 box=uvec4(round(texelFetch(anchors,ivec2(i,0),0)*255.0));
        if (any(greaterThan(box.rg,box.ba)) || any(greaterThan(box.ba-box.rg,uvec2(24)))) return false;
        p[i]=(vec2(box.rg)+vec2(box.ba))*0.5;
    }
    start=p[0]; dx=(p[1]-start)/32.0; dy=(p[2]-start)/32.0;
    return length(dx)>=1.0 && length(dy)>=1.0 && abs(dx.x*dy.y-dx.y*dy.x)>=1.0;
}
uvec4 gridSample(sampler2D s,vec2 local) {
    ivec2 xy=origin(s)+ivec2(floor(local+0.5));
    if (any(lessThan(xy,ivec2(0))) || any(greaterThanEqual(xy,textureSize(s,0)))) return uvec4(0);
    return uvec4(uvec3(round(texelFetch(s,xy,0).rgb*255.0)),255);
}
