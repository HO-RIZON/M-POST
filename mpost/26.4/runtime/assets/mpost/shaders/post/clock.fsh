#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:globals.glsl>
layout(location=0) out vec4 fragColor;
void main() {
    uint bits=floatBitsToUint(GameTime);
    fragColor=vec4(uvec4(bits,bits>>8u,bits>>16u,bits>>24u) & 255u)/255.0;
}
