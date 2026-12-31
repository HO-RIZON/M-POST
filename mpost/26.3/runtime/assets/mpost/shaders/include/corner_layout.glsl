// Coordinates grow down from the upper-left. The IPC bus uses the lower-left.
bool cornerFits(ivec2 size) { return size.x >= 122 && size.y >= 235; }
ivec2 cornerTop(int slot) { return ivec2(2) + 40 * ivec2(slot % 3, slot / 3); }
ivec2 cornerOffset(int index) {
    if (index < 512) return ivec2(4 + 2 * (index % 16), 4 + index / 16);
    const ivec2 fields[12] = ivec2[12](
        ivec2(0,0), ivec2(32,0), ivec2(0,32), ivec2(8,0), ivec2(12,0), ivec2(2,16),
        ivec2(0,0), ivec2(4,0), ivec2(8,0), ivec2(12,0), ivec2(16,0), ivec2(2,0));
    return fields[index - 512];
}
