#if defined(IS_SEE_THROUGH) && !defined(IS_GUI)
#include <minecraft:globals.glsl>
#include <mpost:corner_layout.glsl>
uniform sampler2D Sampler0;

bool routeCorner() {
    ivec2 atlas = textureSize(Sampler0, 0);
    ivec2 at = ivec2(UV0 * vec2(atlas));
    ivec4 tag = ivec4(round(texelFetch(Sampler0, at, 0) * 255.0));
    if (tag.rg != ivec2(199, 61) || tag.a != 255 || tag.b < 200 || tag.b > 203) return false;
    int direction = tag.b - 200;
    ivec2 corner = ivec2(direction % 2, direction / 2);
    ivec2 center = at + 2 * (ivec2(1) - 2 * corner);
    if (any(lessThan(center, ivec2(1))) || any(greaterThanEqual(center + 1, atlas))) return false;
    ivec4 signature = ivec4(round(texelFetch(Sampler0, center - ivec2(1,0), 0) * 255.0));
    if (signature != ivec4(72, 85, 82, 255)) return false;
    ivec3 address = ivec3(round(texelFetch(Sampler0, center + ivec2(1,0), 0).rgb * 255.0));
    int ordinal = address.g * 256 + address.b;
    if (address.r > 12 || ordinal >= 524) return false;
    ivec2 size = ivec2(ScreenSize);
    int alpha = int(round(Color.a * 255.0));
    if (!cornerFits(size) || (address.r == 12 && size.x < 126) || (alpha != 255 && alpha != 128)) {
        gl_Position = vec4(2.0, 2.0, 0.0, 1.0);
        return true;
    }
    ivec2 pixel = address.r == 12 ? ivec2(124, 2) : cornerTop(address.r) + cornerOffset(ordinal) + ivec2(int(alpha == 128));
    vec2 ndc = (vec2(pixel + corner) / ScreenSize) * 2.0 - 1.0;
    gl_Position = vec4(ndc.x, -ndc.y, 0.0, 1.0);
    vertexColor = vec4(Color.rgb, 1.0);
    texCoord0 = (vec2(center) + 0.5) / vec2(atlas);
    return true;
}
#endif
