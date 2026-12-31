#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:display.glsl>
#include <mpost:sample_origin.glsl>
uniform sampler2D SceneSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    int i = int(texCoord.x * 3.0);
    int slotIndex = int(Codec.y) - 1;
    int role = slotIndex % 3;
    const uvec3 keys[9] = uvec3[9](MARK_A, MARK_B, MARK_SHADOW,
        uvec3(233,71,151), uvec3(31,193,249), uvec3(199,109,53),
        uvec3(239,91,29), uvec3(157,211,61), uvec3(73,45,221));
    bool dense = Codec.z > 0.0;
    ivec2 offset = dense ? cornerOffset(512 + i) :
        (i == 2 ? ivec2(1) : cornerOffset(518 + i));
    ivec2 pos = ivec2(offset.x, 39 - offset.y);
    ivec2 idOffset = cornerOffset(dense ? 517 : 523);
    ivec2 idPos = ivec2(idOffset.x, 39 - idOffset.y);
    fragColor = vec4(1,1,0,0);
    if (!cornerFits(textureSize(SceneSampler, 0))) return;
    ivec2 base = origin(SceneSampler);
    if (rgbaAt(SceneSampler, base + idPos).rgb != uvec3(17 + slotIndex / 6, 0, (slotIndex / 3) % 2)) return;
    if (rgbaAt(SceneSampler, base + pos).rgb == keys[3 * role + i])
        fragColor = packBytes(uvec4(pos, pos));
}
