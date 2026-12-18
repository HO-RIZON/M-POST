// RGB bytes in the final scene. Markers calibrate scale and shadow displacement.
const uvec3 MARK_A = uvec3(251, 19, 173);
const uvec3 MARK_B = uvec3(37, 239, 119);
const uvec3 MARK_SHADOW = uvec3(89, 67, 253);
uvec4 rgbaAt(sampler2D s, ivec2 xy) {
    return uvec4(round(texelFetch(s,xy,0)*255.0));
}
vec4 packBytes(uvec4 b) { return vec4(b)/255.0; }
