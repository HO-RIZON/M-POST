// Probe geometry is experimental. Desk fields are not assigned here.
const int CELL_SIZE = 24;
const ivec2 BUS_ORIGIN = ivec2(32, 32);
const ivec2 BUS_SIZE = ivec2(4 * CELL_SIZE, CELL_SIZE);
const ivec2 SNAPSHOT_TAG = ivec2(0, CELL_SIZE);
const int RECEIPT_START = 1;
const int RECEIPT_END = 4;
const int PHASE_NONE = 0;
const int PHASE_PUBLISHED = 43;
const int PHASE_CONSUMED = 109;
const uvec4 SIGNATURE = uvec4(37, 171, 93, 241);
const uvec3 PHASE_TAG = uvec3(211, 71, 149);
const uvec4 SNAPSHOT_SIGNATURE = uvec4(49, 133, 229, 197);
const uvec4 FIRST_WORD = uvec4(0, 1, 127, 128);
const uvec4 SECOND_WORD = uvec4(254, 255, 85, 170);

uvec4 readBytes(sampler2D source, ivec2 pixel) {
    return uvec4(round(texelFetch(source, pixel, 0) * 255.0));
}

vec4 encodeBytes(uvec4 value) {
    return vec4(value) / 255.0;
}

ivec2 scenePixel(sampler2D source, vec2 uv) {
    return ivec2(uv * vec2(textureSize(source, 0)));
}

bool busFits(sampler2D source) {
    return all(greaterThanEqual(textureSize(source, 0), BUS_ORIGIN + BUS_SIZE));
}

bool insideBus(ivec2 pixel) {
    ivec2 relative = pixel - BUS_ORIGIN;
    return all(greaterThanEqual(relative, ivec2(0))) && all(lessThan(relative, BUS_SIZE));
}

int busCell(ivec2 pixel) {
    return (pixel.x - BUS_ORIGIN.x) / CELL_SIZE;
}

ivec2 sampleCell(int cell) {
    return BUS_ORIGIN + ivec2(cell * CELL_SIZE + CELL_SIZE / 2, CELL_SIZE / 2);
}

int busPhase(sampler2D source) {
    if (!busFits(source) || readBytes(source, sampleCell(0)) != SIGNATURE) {
        return PHASE_NONE;
    }
    uvec4 header = readBytes(source, sampleCell(1));
    if (header.rgb != PHASE_TAG) {
        return PHASE_NONE;
    }
    int phase = int(header.a);
    return phase == PHASE_PUBLISHED || phase == PHASE_CONSUMED ? phase : PHASE_NONE;
}

vec4 encodePhase(int phase) {
    return encodeBytes(uvec4(PHASE_TAG, uint(phase)));
}

bool fixtureMatches(sampler2D source) {
    return readBytes(source, sampleCell(2)) == FIRST_WORD &&
           readBytes(source, sampleCell(3)) == SECOND_WORD;
}
