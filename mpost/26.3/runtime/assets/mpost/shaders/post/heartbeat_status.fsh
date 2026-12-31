#version 330
#extension GL_ARB_separate_shader_objects : require
uniform sampler2D SceneSampler;
uniform sampler2D StateSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy = ivec2(texCoord * vec2(textureSize(SceneSampler,0)));
    fragColor = texelFetch(SceneSampler,xy,0);
    ivec2 size = textureSize(SceneSampler,0);
    if (size.x < 126 || size.y < 235) return;
    if (xy.x >= 124 && xy.x < 132 && xy.y >= size.y-12 && xy.y < size.y-4) {
        vec4 state = texelFetch(StateSampler,ivec2(1,0),0);
        if (state.r >= 60.0/255.0) fragColor = vec4(1.0,0.25,0.1,1.0);
        else if (state.g < 0.5) fragColor = vec4(1.0,0.75,0.1,1.0);
        else fragColor = vec4(0.1,0.85,0.5,1.0);
    }
}
