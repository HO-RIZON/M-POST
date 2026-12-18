#version 330
#extension GL_ARB_separate_shader_objects : require

#include <mpost_probe:bus.glsl>

uniform sampler2D SceneSampler;
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;

void main() {
    ivec2 pixel = scenePixel(SceneSampler, texCoord);
    fragColor = texelFetch(SceneSampler, pixel, 0);
    // Visible diagnostics are opt-in and deliberately outside the bus rectangle.
    if (!insideBus(pixel) && texCoord.x >= 0.06 && texCoord.x < 0.20 &&
        texCoord.y >= 0.44 && texCoord.y < 0.52) {
        int phase = busPhase(SceneSampler);
        if (phase == PHASE_NONE) {
            fragColor = vec4(0.15, 0.38, 1.0, 1.0);
        } else if (!fixtureMatches(SceneSampler)) {
            fragColor = vec4(1.0, 0.25, 0.18, 1.0);
        } else if (phase == PHASE_CONSUMED) {
            fragColor = vec4(0.10, 0.85, 0.76, 1.0);
        } else {
            fragColor = vec4(1.0, 0.55, 0.16, 1.0);
        }
    }
}
