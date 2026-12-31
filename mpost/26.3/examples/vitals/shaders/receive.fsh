#version 330
#extension GL_ARB_separate_shader_objects : require
#include <mpost:protocol.glsl>

uniform sampler2D SceneSampler;
uniform sampler2D PreviousSampler;
layout(location=0) in vec2 texCoord;
layout(location=0) out vec4 fragColor;

void main() {
    int word = int(texCoord.x * 2.0);
    fragColor = vec4(0.0);
    if (!fits(SceneSampler)) return;
    uvec4 header = row(SceneSampler, 0);
    if (header == HALT) return;
    uvec4 previousMeta = row(PreviousSampler, 1);
    if (header != SEALED) {
        // The automatic EOF opens the bus. Keep the cache and disable visual composition.
        fragColor = color(word == 0 ? row(PreviousSampler, 0) : uvec4(previousMeta.rgb, 0));
        return;
    }
    uint session = row(SceneSampler, slot(0) + 11).r;

    int sender = -1;
    int receiver = -1;
    for (int pid = 0; pid < PEERS; ++pid) {
        uvec4 key = row(SceneSampler, slot(pid) + 10);
        // Slot 0 of corner_cmd_sender_slot_0 has stable key 5.
        if (key == uvec4(5, session, 0, 0)) sender = pid;
        if (key == uvec4(2, session, 0, 0)) receiver = pid;
    }
    if (sender < 0 || receiver < 0) {
        fragColor = vec4(0.0);
        return;
    }

    if (previousMeta.r == session && previousMeta.b != 0u) {
        fragColor = color(word == 0 ? row(PreviousSampler, 0) : uvec4(previousMeta.rgb, 1));
    }

    int source = slot(sender);
    uvec4 descriptor = row(SceneSampler, source);
    uvec4 sequence = row(SceneSampler, source + 1);
    uvec4 extent = row(SceneSampler, source + 2);
    uvec4 progress = row(SceneSampler, source + 3);
    if (descriptor != uvec4(READY, 0, uint(receiver), 0) ||
        pair16(sequence.rg) == 0 || pair16(extent.ba) != 1 || pair16(progress.ba) != 0) return;

    int mailbox = slot(receiver);
    uvec4 ack = row(SceneSampler, mailbox + 5);
    uvec4 ackPosition = row(SceneSampler, mailbox + 6);
    uvec4 ackBody = row(SceneSampler, mailbox + 7);
    if (ack != uvec4(ACK, uint(sender), 0, 1) ||
        ackPosition != uvec4(sequence.rg, 0, 0) ||
        row(SceneSampler, mailbox + 8) != stamp(ack, ackPosition, ackBody)) return;

    uint hash = windowHash(SceneSampler, sender, true, 2, 2166136261u);
    if (asUint(row(SceneSampler, source + 13)) != hash ||
        asUint(row(SceneSampler, RECEIPT_BASE + sender)) != hash) return;

    uvec4 front = at(SceneSampler, windowPixel(sender, true, 0));
    uvec4 shadow = at(SceneSampler, windowPixel(sender, true, 1));
    if (front.a != 255u || shadow.a != 255u || (shadow.b < 85u || shadow.b > 87u) || shadow.g > 20u) return;
    // The receiver keeps last accepted vitals in its own persistent target.
    // Data: health (little endian), max health (little endian).
    // Metadata: session, foodLevel, effect mask, current call is the sealed EOF.
    fragColor = color(word == 0 ? uvec4(front.gr, shadow.r, front.b)
                                : uvec4(session, shadow.g, shadow.b - 84u, 1));
}
