#include <mpost:corner_layout.glsl>
layout(std140) uniform Lane { vec4 Codec; };
ivec2 origin(sampler2D scene) {
    ivec2 size = textureSize(scene, 0);
    if (Codec.y < 1.0) return size / 2 - ivec2(128);
    ivec2 top = cornerTop(int(Codec.y) - 1);
    return ivec2(top.x, size.y - top.y - 40);
}
