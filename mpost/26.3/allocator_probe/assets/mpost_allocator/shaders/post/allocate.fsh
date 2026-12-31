#version 330
#extension GL_ARB_separate_shader_objects : require

uniform sampler2D PreviousSampler;
layout(std140) uniform ProbeRequest {
    vec4 Request;
};
layout(location = 0) out vec4 fragColor;

void main() {
    int slot = int(gl_FragCoord.x);
    uvec4 bitmap = uvec4(round(texelFetch(PreviousSampler, ivec2(0, 0), 0) * 255.0));
    int length = int(Request.x);
    int resultSlot = int(Request.y);
    int start = -1;
    int run = 0;

    for (int address = 0; address < 32; ++address) {
        bool occupied = (bitmap[address / 8] & (1u << uint(address % 8))) != 0u;
        run = occupied ? 0 : run + 1;
        if (run == length) {
            start = address - length + 1;
            break;
        }
    }

    if (slot == 0 && start >= 0) {
        for (int address = start; address < start + length; ++address) {
            bitmap[address / 8] |= 1u << uint(address % 8);
        }
        fragColor = vec4(bitmap) / 255.0;
    } else if (slot == resultSlot) {
        // Probe-only bytes: start, length, accepted, tag. Values are not a wire ABI.
        fragColor = vec4(float(max(start, 0)), float(length),
                         start >= 0 ? 1.0 : 0.0, 213.0) / 255.0;
    } else {
        fragColor = texelFetch(PreviousSampler, ivec2(slot, 0), 0);
    }
}
