#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D ControlSampler;
layout(std140) uniform ControlRoute { vec4 Route; };
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    ivec2 xy=ivec2(texCoord*vec2(textureSize(SceneSampler,0)));
    fragColor=texelFetch(SceneSampler,xy,0);
    if (fits(SceneSampler) && row(SceneSampler,0)==OPEN && xy==ivec2(CONTROL_BASE+int(Route.x),0))
        fragColor=color(row(ControlSampler,0));
}
