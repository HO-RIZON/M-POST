#version 330
#extension GL_ARB_separate_shader_objects : require

#include <mpost_probe:bus.glsl>

uniform sampler2D SceneSampler;
uniform sampler2D HistorySampler;
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;

void main() {
    ivec2 slot = scenePixel(HistorySampler, texCoord);
    fragColor = texelFetch(HistorySampler, slot, 0);
    if (!busFits(SceneSampler)) {
        return;
    }

    int phase = busPhase(SceneSampler);
    if (phase == PHASE_NONE) {
        // Capture each source texel before the bus is drawn, including varying alpha.
        if (slot.y < BUS_SIZE.y) {
            fragColor = texelFetch(SceneSampler, BUS_ORIGIN + slot, 0);
        } else if (slot == SNAPSHOT_TAG) {
            fragColor = encodeBytes(SNAPSHOT_SIGNATURE);
        }
    } else if (slot.y == SNAPSHOT_TAG.y && slot.x >= RECEIPT_START && slot.x < RECEIPT_END &&
               readBytes(HistorySampler, SNAPSHOT_TAG) == SNAPSHOT_SIGNATURE &&
               fixtureMatches(SceneSampler)) {
        // Metadata occupies the row after the saved rectangle.
        fragColor = texelFetch(SceneSampler, sampleCell(slot.x), 0);
    }
}
