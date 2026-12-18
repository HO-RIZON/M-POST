#version 330
#extension GL_ARB_separate_shader_objects : require

uniform sampler2D SceneSampler;
uniform sampler2D StateSampler;
layout(location = 0) in vec2 texCoord;
layout(location = 0) out vec4 fragColor;

uvec4 bytesAt(int x) {
    return uvec4(round(texelFetch(StateSampler, ivec2(x, 0), 0) * 255.0));
}

void main() {
    ivec2 pixel = ivec2(texCoord * vec2(textureSize(SceneSampler, 0)));
    fragColor = texelFetch(SceneSampler, pixel, 0);
    if (texCoord.x >= 0.06 && texCoord.x < 0.20 &&
        texCoord.y >= 0.44 && texCoord.y < 0.52) {
        bool passed = bytesAt(0) == uvec4(255, 255, 255, 143) &&
                      bytesAt(1) == uvec4(1, 3, 1, 213) &&
                      bytesAt(2) == uvec4(4, 5, 1, 213) &&
                      bytesAt(3) == uvec4(12, 16, 1, 213) &&
                      bytesAt(4) == uvec4(0, 5, 0, 213);
        fragColor = passed ? vec4(0.10, 0.85, 0.76, 1.0)
                           : vec4(1.0, 0.25, 0.18, 1.0);
    }
}
