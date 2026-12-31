#version 330
#extension GL_ARB_separate_shader_objects : require

#include <mpost_probe:bus.glsl>

uniform sampler2D SceneSampler;
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;

void main() {
    ivec2 pixel = scenePixel(SceneSampler, texCoord);
    fragColor = texelFetch(SceneSampler, pixel, 0);
    if (insideBus(pixel) && busCell(pixel) == 1 && busPhase(SceneSampler) == PHASE_PUBLISHED &&
        fixtureMatches(SceneSampler)) {
        fragColor = encodePhase(PHASE_CONSUMED);
    }
}
