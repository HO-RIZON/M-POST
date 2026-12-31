#version 330
#extension GL_ARB_separate_shader_objects : require
uniform sampler2D SceneSampler;
uniform sampler2D PreviousSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;
uint counter(vec3 rgb) {
    uvec3 bytes = uvec3(round(rgb * 255.0));
    return (bytes.r << 16u) | (bytes.g << 8u) | bytes.b;
}
void main() {
    ivec2 size = textureSize(SceneSampler,0);
    ivec2 field = ivec2(texCoord * vec2(2,1));
    vec4 previous = texelFetch(PreviousSampler,ivec2(0,0),0);
    vec4 state = texelFetch(PreviousSampler,ivec2(1,0),0);
    if (size.x < 126 || size.y < 235) { fragColor = vec4(0); return; }
    vec3 value = texelFetch(SceneSampler,ivec2(124,size.y-3),0).rgb;
    uint advance = (counter(value) - counter(previous.rgb)) & 0xffffffu;
    bool forward = previous.a > 0.5 && advance > 0u && advance <= 240u;
    bool discontinuity = previous.a < 0.5 || advance > 240u;
    float streak = discontinuity ? 0.0 : min(state.b + (forward ? 1.0/255.0 : 0.0), 2.0/255.0);
    bool advancing = forward && streak >= 2.0/255.0;
    if (field.x == 0) {
        fragColor = vec4(value,1.0);
    } else {
        float age = advancing ? 0.0 : min(state.r + 1.0/255.0, 1.0);
        if (age >= 60.0/255.0 && !forward) streak = 0.0;
        fragColor = vec4(age, advancing || (!discontinuity && state.g > 0.5) ? 1.0 : 0.0, streak, 1.0);
    }
}
