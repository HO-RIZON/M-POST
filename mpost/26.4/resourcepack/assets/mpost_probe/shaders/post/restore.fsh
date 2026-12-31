#version 330
#extension GL_ARB_separate_shader_objects : require

#include <mpost_probe:bus.glsl>

uniform sampler2D SceneSampler;
uniform sampler2D HistorySampler;
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;

void main() {
    ivec2 pixel = scenePixel(SceneSampler, texCoord);
    fragColor = texelFetch(SceneSampler, pixel, 0);
    if (insideBus(pixel) &&
        busPhase(SceneSampler) != PHASE_NONE &&
        readBytes(HistorySampler, SNAPSHOT_TAG) == SNAPSHOT_SIGNATURE) {
        fragColor = texelFetch(HistorySampler, pixel - BUS_ORIGIN, 0);
    }
}
