#version 330
#extension GL_ARB_separate_shader_objects : require
// M-POST text pipeline for the Java 26.3 vertex layout.
#include <minecraft:projection.glsl>
#include <minecraft:dynamictransforms.glsl>

layout(location=0) in vec3 Position;
layout(location=2) in vec2 UV0;
layout(location=1) in vec4 Color;
layout(location=3) out vec2 texCoord0;
layout(location=2) out vec4 vertexColor;

#if defined(IS_SEE_THROUGH) && !defined(IS_GUI)
#include <mpost:corner_hook.glsl>
#elif !defined(IS_GUI)
#include <minecraft:sample_lightmap.glsl>
layout(location=3) in ivec2 UV2;
uniform sampler2D Sampler2;
layout(location=1) out float cylindricalVertexDistance;
layout(location=0) out float sphericalVertexDistance;

vec4 litGlyph(vec4 tint) {
    float planar = length(Position.xz);
    cylindricalVertexDistance = max(planar, abs(Position.y));
    sphericalVertexDistance = length(Position);
    return sample_lightmap(Sampler2, UV2) * tint;
}
#endif

void main() {
#if defined(IS_SEE_THROUGH) && !defined(IS_GUI)
    if (routeCorner()) return;
#endif
    vec4 cameraPosition = ModelViewMat * vec4(Position.xyz, 1.);
    gl_Position = ProjMat * cameraPosition;
    texCoord0 = UV0;
#if defined(IS_GUI) || defined(IS_SEE_THROUGH)
    vertexColor = Color;
#else
    vertexColor = litGlyph(Color);
#endif
}
