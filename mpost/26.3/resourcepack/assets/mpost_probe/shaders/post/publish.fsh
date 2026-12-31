#version 330
#extension GL_ARB_separate_shader_objects : require

#include <mpost_probe:bus.glsl>

uniform sampler2D SceneSampler;
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;

void main() {
    ivec2 pixel = scenePixel(SceneSampler, texCoord);
    fragColor = texelFetch(SceneSampler, pixel, 0);
    if (!insideBus(pixel) || !busFits(SceneSampler) || busPhase(SceneSampler) != PHASE_NONE) {
        return;
    }

    int cell = busCell(pixel);
    if (cell == 0) {
        fragColor = encodeBytes(SIGNATURE);
    } else if (cell == 1) {
        fragColor = encodePhase(PHASE_PUBLISHED);
    } else {
        fragColor = encodeBytes(cell == 2 ? FIRST_WORD : SECOND_WORD);
    }
}
