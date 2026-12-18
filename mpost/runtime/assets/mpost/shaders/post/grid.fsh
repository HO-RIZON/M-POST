#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:grid.glsl>
uniform sampler2D SceneSampler;
uniform sampler2D AnchorsSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
void main() {
    vec2 start,dx,dy;
    fragColor=vec4(0);
    if (!basis(AnchorsSampler,start,dx,dy)) return;
    ivec2 pos=ivec2(texCoord*32.0);
    // Front dots use even columns. Shadows shift one column and one row.
    fragColor=vec4(gridSample(SceneSampler,start+float(4+pos.x)*dx+
                           float(4+pos.y+(pos.x%2))*dy))/255.0;
}
