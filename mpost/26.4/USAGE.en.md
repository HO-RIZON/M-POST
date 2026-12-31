# M-POST User Guide

M-POST is an unofficial project. It is not approved by or associated with Mojang or Microsoft.

Install the supplied ZIPs directly as described below. Only source builds require Python 3.10+ and Pillow. Run these commands from the repository root to rebuild.

```sh
python3 mpost/26.4/build_runtime.py
python3 mpost/26.4/examples/vitals/build_vitals.py
```

[한국어](USAGE.ko.md) · [Full command and indicator reference (Korean)](README.md)

[Start the vitals example](#vitals) · [Troubleshooting](#support)

## Requirements and limitations

This guide covers packs ending in `-26.4.zip`. **Match the Runtime and Commands versions.** Use the same version for all three optional Vitals files. For Java 26.3, use the [26.3 downloads](https://github.com/HO-RIZON/M-POST/releases/tag/v0.1.0-alpha.1).

Publisher and support · RA-IDER (GitHub: HO-RIZON)

Support email · [hurb.project.contact@gmail.com](mailto:hurb.project.contact@gmail.com) · Discord `@ra_ider`

| Component | Requirement |
|---|---|
| Game | Minecraft Java Edition 26.4, single-player world with commands enabled |
| Base packs | Matching Runtime resource pack (format 104.0) and Commands data pack (format 129.0) |
| Rendering | The client must load the M-POST text vertex shader and run post effects. |
| Render size | Corner Display input and the bus together require an internal render target at least 158 pixels wide and 235 pixels high. These thresholds come from code checks. |
| Tools | The ZIPs run in vanilla without mods, plugins or Python. Source builds use Python 3.10+ and Pillow. |

**Tested configuration** — Java 26.4.1 on macOS, Apple M1. The initial 26.4 release and other patches are unverified. Minimum CPU, GPU and memory requirements have not been measured. Windows, Linux, other GPUs and sustained heavy workloads remain unverified.

- Support covers single-player. Signal pixels may be visible at the top of the screen.
- Packs overriding `minecraft:end_of_frame` or `minecraft:core/text` can interrupt reception or scene restoration. Place the matching Vitals Health and Hunger packs above Runtime.
- CMD sends to GLSL. ACKs stay on the GPU, so commands cannot query delivery status.
- Tick and frame rates differ. Pauses or slow rendering can skip intermediate values. Keep authoritative state in CMD and resend the latest snapshot on resume.

## Install and run

Use a Minecraft Java 26.4 single-player test world with commands enabled. Put `M-POST-Runtime-Candidate-26.4.zip` in the client’s `resourcepacks/` directory and enable it. Disable older EOF and AB probe packs. Put `M-POST-Commands-26.4.zip` in the world’s `datapacks/` directory.

Run `/reload` in chat, then `/function mpost:start_multichannel_short`. Teal indicates that the received copy passed its checksum and received an internal GPU ACK. Orange means waiting or in progress. Red means rejection, timeout, or a checksum mismatch. Run `/function mpost:stop` when finished.

## Write an .mcfunction in your own datapack

1. Put `pack.mcmeta` in your datapack root. Use the [bundled pack.mcmeta](commands/pack.mcmeta) as a Java 26.4 format reference.
2. Create a UTF-8 file named `data/mygame/function/start_mpost.mcfunction`.
3. Write one command per line without the leading slash. Run the start function as a player so it can place the test Displays and register that player’s post effects.

```mcfunction
# Register the test streams for the single-player world’s player.
execute as @p at @s run function mpost:start_multichannel_short
```

Run `/reload`, then `/function mygame:start_mpost` in chat. For a stop function, put `execute as @p at @s run function mpost:stop` in `data/mygame/function/stop_mpost.mcfunction`. Call the start function once. Calling it every tick resets the test state.

## Change the transmitted data

The [short packet update function](commands/data/mpost/function/corner/state_next.mcfunction) updates the Display for channel 17, Register 0, stream A. It assembles text components in command storage, encodes data in M-POST glyphs and foreground/shadow colors, then copies the result into the Display’s `text` field. See the [fixture generator](build_corner.py) and [dense packet generator](build_dense.py) to change the packet data or layout. Editing individual colors can invalidate the header or checksum.

The functions in this prerelease are test profiles. There is no general-purpose `mpost:send` function for arbitrary values. The ACK stays on the GPU and is unavailable as a CMD function result.

## Read received data in GLSL

In the [receiver effect](runtime/assets/mpost/post_effect/receiver.json), the `consume` pass copies data from the M-POST bus into `consumed`. A blit then copies it to the persistent `inbox` target. The next pass binds `inbox` as `sampler_name: "Receipt"`, which becomes `uniform sampler2D ReceiptSampler;` in the [participant shader](runtime/assets/mpost/shaders/post/participant.fsh).

Start with the existing `participant.fsh`. In its receiver branch, after the final-window checks match the session, sender, sequence, and word index and the branch prepares an ACK, read the first four bytes as follows:

```glsl
int word = 0; // Index in 4-byte words. This reads the short fixture's first word.
ivec2 pos = ivec2(word % 256, tx * 257 + word / 256);
uvec4 payload = at(ReceiptSampler, pos); // Bytes in R, G, B, A order.
```

Use the sender slot `tx` resolved by the receiver. Channel numbers 17 and 18 are not sender slot indices. The `at()` helper in [protocol.glsl](runtime/assets/mpost/shaders/include/protocol.glsl) reads RGBA8 as bytes. Keep multiword reads within the actual payload length and check completion and checksum before applying the data to game shader state. If you add a consumer pass, bind `inbox` as an input and write to a separate output target. Do not read and write the same target in a pass. The ACK and received bytes stay on the GLSL side.

## Transport and packet layout

CMD updates a text_display with dedicated glyphs. The core vertex shader moves them into per-slot corner cells. Anchor pixels locate the RGB bytes. [Decode](runtime/assets/mpost/shaders/post/decode.fsh) and [latch](runtime/assets/mpost/shaders/post/latch.fsh) validate the sample before the sender submits it to the GPU bus. These logical fields describe the **short profile** only.

| RGB field | Meaning |
|---|---|
| id | Channel 17 or 18, zero, register 0 or 1. A/B use separate Display slots |
| text, shade | Three bytes each. Decoded words have alpha 255 |
| seq | Zero, sequence high byte, low byte. Start at 1 and never wrap to zero within a session |
| check | `text ^ shade.gbr ^ seq ^ id ^ uvec3(101,81,45)` |

Bus integers are **little-endian**. Sequence 258 is (0,1,2) on screen and (2,1) in the bus transfer ID. Ticks and frames are asynchronous. Intermediate samples can be skipped, so republish current state on resume.

## Sending and receiving through shared GPU RAM

Try `/function mpost:start` in chat. The [GLSL-only init](commands/data/mpost/function/start.mcfunction) registers begin or begin_alt → sender → receiver → status → seal → minecraft:end_of_frame. Begin opens the bus, seal closes it and EOF handles frame-boundary state. Independent effects communicate through reserved main pixels. Persistent RAM and inbox targets are local to their owning effects.

In the [complete participant shader](runtime/assets/mpost/shaders/post/participant.fsh), role 0 sends and role 1 receives. Copy the input pixel first and check OPEN, session and registered PID. Issue ALLOC when the descriptor is empty and PUT on a **later frame** in WRITING. This one-word fragment belongs inside the existing shader.

```glsl
if (role == 0 && desc.r == 0u) {
    a = uvec4(ALLOC, 0, rx, 0);
    b = uvec4(1, 0, 0, 0); // ID 1, length - 1 = 0
} else if (role == 0 && desc.r == uint(WRITING) && pair16(id.rg) == 1) {
    a = uvec4(PUT, 0, 0, 0);
    b = uvec4(1, 0, 0, 0); // ID 1, offset 0
    body = uvec4(0, 127, 128, 255);
}
```

Output a, b, body and stamp(a,b,body) at the respective pixels `slot(pid)+5…8`. EOF validates requests and delivers data from RAM mapped by `ramXY(bank,address)` to a receive window of up to 128 words. On READY, [consume](runtime/assets/mpost/shaders/post/consume.fsh) copies the window into inbox. At metadata row `tx*257+256`, x=0 holds ID and starting index, x=1 holds session, sender slot, valid flag and word count minus one, and x=2 holds the running hash. The receiver ACKs matching windows. Read with ReceiptSampler as shown above. Change TEST_WORD on the sender. The receiver checks the running hash.

## Memory access and reusable receiver modules

### Public RAM and Private RAM

Public RAM here means M-POST Shared RAM. It is separate from Hurb PR. The EOF graph owns the physical `ram` target. Bind it as `{"sampler_name":"Ram","target":"ram"}` inside that graph. A valid transfer provides its bank in descriptor.g, start address in extent.rg and word count minus one in extent.ba. Validate ownership and bounds before reading. Independent effects read the delivered copy through the receiver module below.

To create Private RAM, declare a fixed-size target such as `"private_state":{"width":16,"height":1,"persistent":true}` in your JSON and bind it as sampler `Private`. These helpers assume four RGBA8 bytes per pixel. Write to a separate output target and copy back to `private_state` in a later pass.

```glsl
// Include <mpost:protocol.glsl> in the enclosing shader.
uniform sampler2D RamSampler;
uniform sampler2D PrivateSampler;

uvec4 readSharedWord(int bank, int address) {
    return at(RamSampler, ramXY(bank, address));
}

uvec4 readPrivateWord(ivec2 pixel) {
    return at(PrivateSampler, pixel);
}
```

### GLSL → GLSL and CMD → GLSL receiver modules

Add this GLSL to a shader that includes `protocol.glsl`. Insert the consumer in [receiver.json](runtime/assets/mpost/post_effect/receiver.json) just after the `consumed → inbox` copy. Bind `Scene → minecraft:main` and `Receipt → inbox`, and output to a separate target. Keep the existing participant pass to send ACKs. The helper returns the requested word only when session, PIDs, transfer ID, final window and running hash match. Deduplicate by session, sender key and transfer ID before applying one-shot state updates.

```glsl
uniform sampler2D SceneSampler;
uniform sampler2D ReceiptSampler;

bool receiveWord(uint senderKey, int word, out uvec4 payload) {
    payload = uvec4(0);
    if (!fits(SceneSampler) || row(SceneSampler, 0) != OPEN || word < 0)
        return false;

    uint session = row(SceneSampler, slot(0) + 11).r;
    int tx = -1;
    int rx = -1;
    for (int pid = 0; pid < PEERS; ++pid) {
        uvec4 owner = row(SceneSampler, slot(pid) + 10);
        if (owner == uvec4(senderKey, session, 0, 0)) tx = pid;
        if (owner == uvec4(2u, session, 0, 0)) rx = pid;
    }
    if (tx < 0 || rx < 0) return false;

    int base = slot(tx);
    uvec4 descriptor = row(SceneSampler, base);
    if (descriptor.r != uint(READY) || descriptor.b != uint(rx)) return false;
    int count = pair16(row(SceneSampler, base + 2).ba) + 1;
    int offset = pair16(row(SceneSampler, base + 3).ba);
    if (offset >= count || word >= count) return false;

    int metaY = tx * 257 + 256;
    uvec2 serial = row(SceneSampler, base + 1).rg;
    uvec4 tag = at(ReceiptSampler, ivec2(1, metaY));
    if (all(equal(serial, uvec2(0))) ||
        at(ReceiptSampler, ivec2(0, metaY)) != uvec4(serial, bytes16(offset)) ||
        tag != uvec4(session, uint(tx), 1u, uint(count - offset - 1)) ||
        count - offset > WINDOW_WORDS ||
        at(ReceiptSampler, ivec2(2, metaY)) != row(SceneSampler, base + 13))
        return false;

    payload = at(ReceiptSampler, ivec2(word % 256, tx * 257 + word / 256));
    return true;
}

// GLSL -> GLSL. Stock sender key 1. Repeat for other words as needed.
bool receiveGLSL(int word, out uvec4 payload) {
    return receiveWord(1u, word, payload);
}

// CMD -> GLSL. Use the stable key configured by the selected sender effect.
bool receiveCMD(uint senderKey, int word, out uvec4 payload) {
    payload = uvec4(0);
    return cmdSource(senderKey) && receiveWord(senderKey, word, payload);
}
```

### CMD → GLSL sending example

In the world, run `/function mpost:start_multichannel_short` then `/function mpost:corner/state_next`. For channel 17/A slot 0 transfer 2, `receiveCMD(5u, 0, payload)` reads the foreground word `uvec4(24,127,255,255)`. This fixture always publishes sequence 2. Reinitialize the fixture if that sequence was already processed.

For live values, capture scores as in the [Vitals sample function](examples/vitals/commands/data/mpost_vitals/function/sample.mcfunction). Use the [encoder](examples/vitals/commands/data/mpost_vitals/function/encode/packet.mcfunction) to produce the two RGB words, sequence and check color. The [macro](examples/vitals/commands/data/mpost_vitals/function/encode/display.mcfunction) updates the slot 0 Display. Call `receiveCMD(5u, 0, front)` and `receiveCMD(5u, 1, shadow)` in the same invocation and decode using the tutorial layout below. For other lanes, read the stable key from `Layout.y` in the sender JSON. Payloads must follow the chosen lane's word count, packet format and checksum.

<a id="vitals"></a>

## Tutorial — drive two independent shader packs with player vitals

Use a Java 26.4 single-player test world. Stop any running fixture. Install these ZIPs without extracting them. Skip GitHub's source archive. Both effects together require five files.

| Location | File | Purpose |
|---|---|---|
| World datapacks/ | M-POST-Commands-26.4.zip | Display creation and cleanup |
| World datapacks/ | M-POST-Vitals-Commands-26.4.zip | Sample, encode and register |
| Client resourcepacks/ | M-POST-Runtime-Candidate-26.4.zip | Bus and decoder |
| Client resourcepacks/ | M-POST-Vitals-Health-26.4.zip | More red as current / maximum health falls |
| Client resourcepacks/ | M-POST-Vitals-Hunger-26.4.zip | Time-varying distortion increases as food falls |

Enable the resource packs and run these lines in order. With only one effect installed replace init with init_health or init_hunger. Run /function mpost_vitals:stop before removing packs.
```mcfunction
/reload
/function mpost_vitals:init
```
### 1. Write init.mcfunction and order the effects

In the [function directory](examples/vitals/commands/data/mpost_vitals/function/), init.mcfunction selects the nearest player. The load tag sets up objectives first. Use this line in your own data/mygame/function/init.mcfunction.
```mcfunction
execute as @p at @s run function mpost_vitals:mode_both
```

The mode selector sets mv_mode and calls restart.mcfunction below. Run init once. Calling it every tick resets the session and sequence. For motion sensitivity, use /function mpost_vitals:init_health to enable tint alone.

```mcfunction
function mpost_vitals:teardown
posteffect remove @s mpost:halt
posteffect remove @s minecraft:end_of_frame
scoreboard players add @s mpost_session 1
execute if score @s mpost_session matches 2.. run scoreboard players set @s mpost_session 0
execute if score @s mpost_session matches 0 run posteffect add @s mpost:begin
execute if score @s mpost_session matches 1 run posteffect add @s mpost:begin_alt
posteffect add @s mpost:corner_cmd_sender_slot_0
posteffect add @s mpost:receiver
posteffect add @s mpost:seal
posteffect add @s minecraft:end_of_frame
tag @s add mv_active
scoreboard players set @s mv_seq 0
scoreboard players set @s mv_delay 4
function mpost_vitals:sample
```

Data consumers can read the bus after receiver and before seal. Insert full-screen effects after the EOF exchange restores the lower-left 158×73 pixels. Applying them earlier loses the effect in the restored rectangle and can pull bus data into the image during distortion.

### 2. Capture command results in registers

These lines from sample.mcfunction store numeric results in scores. Run as the player. Using success would store only a success flag.
```mcfunction
execute store result score #health mv_data run data get entity @s Health 100
execute store result score #max mv_data run attribute @s minecraft:max_health get 100
execute store result score #food mv_data run data get entity @s foodLevel
```
During normal operation tick → update → sample refreshes every four ticks. Health and maximum health use hundredths capped at 655.35. The encoded maximum has a floor of 1. Food is 0–20 and excludes saturation. encode/packet computes bytes and check bytes. The encode/display macro uses storage fields to update slot 0. Scores alone do not reach the GPU.

This example uses channel 17, register 0, lane A. For health 10, maximum 20 and food 8, the scaled values are 1000 = 0x03E8 and 2000 = 0x07D0.
```glsl
// text = (HP high, HP low, max high, 255) = (3,232,7,255)
// shade = (max low, food, signature, 255) = (208,8,87,255)
float hp = float(text.r * 256u + text.g);
float maximum = float(text.b * 256u + shade.r);
float healthRatio = clamp(hp / max(maximum, 1.0), 0.0, 1.0);
float foodRatio = clamp(float(shade.g) / 20.0, 0.0, 1.0);
```

Signature equals 84 plus the effect mask. Health alone uses 85, hunger alone 86 and both 87.

### 3. Build the two resource packs separately

Run this from the repository root. Python is only required at build time.

```sh
python3 mpost/26.4/examples/vitals/build_vitals.py
```

The [builder](examples/vitals/build_vitals.py) creates three example ZIPs under examples/vitals/dist/. Keep pack.mcmeta and assets/ or data/ at the archive root.

**Resource pack priority** — place Health and Hunger above Runtime in either order. Both ZIPs from the same build supply an identical minecraft:end_of_frame graph and distinct effect files. Minecraft resolves duplicate JSON paths by priority. Combine unrelated EOF changes into one graph at build time. Use the matching Runtime version.

1. The [receiver](examples/vitals/shaders/receive.fsh) resolves sender key 5 and receiver key 2 in the sealed main buffer. It verifies READY, a two-word extent, ACK position and stamp, and hashes before retaining a sample.
2. Exchange restores the saved scene so displaced samples cannot pick up bus bytes.
3. Distort the restored scene for hunger, then feed that image into the health tint pass. Use separate output targets and copy the final image to main.

[example_eof()](examples/vitals/build_vitals.py) prepends receive and cache-copy passes to the original EOF graph, then appends main → vitals_screen → main. Pixel zero of vitals_cache stores health and maximum as low/high pairs. Pixel one holds session, food, effect mask and a compose flag. The automatic EOF opening the bus skips composition.

Edit the files below and rebuild both packs together. The [shared template](examples/vitals/shaders/effect.fsh) checks each effect bit. At food 20 the original coordinates remain unchanged. Lower food moves the sample point over time by up to eight pixels per axis, including in the restored lower-left rectangle. Distortion tapers near the separate upper-left ingress to prevent signal smearing.

[hunger.glsl](examples/vitals/shaders/hunger.glsl) → `assets/mpost_hunger/shaders/post/effect.fsh`

```glsl
float missing = 1.0 - float(metadata.g) / 20.0;
if (missing <= 0.0) return;
// GameTime wraps each Minecraft day. Integer cycles keep the phase continuous at wrap.
float angle = 6.2831853 * uintBitsToFloat(asUint(row(ClockSampler, 0)));
vec2 wave = vec2(sin(600.0 * angle + texCoord.y * 7.0),
                 cos(420.0 * angle + texCoord.x * 6.0));
float amplitude = min(8.0, max(2.0, float(size.y) * 0.012));
// Keep the top-left command glyphs from being spread into the visible scene.
float glyphDistance = float(max(pixel.x - 42, size.y - pixel.y - 42));
float avoidGlyphs = smoothstep(0.0, 16.0, glyphDistance);
vec2 source = vec2(pixel) + wave * amplitude * missing * avoidGlyphs;
ivec2 samplePixel = clamp(ivec2(round(source)), ivec2(0), size - ivec2(1));
fragColor = texelFetch(SceneSampler, samplePixel, 0);
```

[health.glsl](examples/vitals/shaders/health.glsl) → `assets/mpost_health/shaders/post/effect.fsh`

```glsl
uvec4 values = row(VitalsSampler, 0);
float maximum = max(1.0, float(pair16(values.ba)));
float missing = 1.0 - clamp(float(pair16(values.rg)) / maximum, 0.0, 1.0);
fragColor.rgb = mix(fragColor.rgb, vec3(0.94, 0.055, 0.055), missing * 0.75);
```

<a id="support"></a>

### 4. Acceptance checks and troubleshooting

The table gives calculated expectations. Observe health and hunger independently as they change in a survival test world.

| Condition | Expected result or check |
|---|---|
| Health 20/20, food 20 | Original colors |
| Health 10/20, food 8 | Distortion at 60% food deficit, then 37.5% red blend |
| Unknown function | Check both data packs with /datapack list enabled, inspect ZIP roots and run /reload |
| No visible change | Inspect scores and advancing sequence below. Full health and food should be neutral. Check enabled resource packs and latest.log for shader errors |
| Only scores change | Inspect storage fields, slot 0 Display and conflicting fixtures. Try each single-effect init separately |
| Stale values | Same-session cache may still be displayed. Run stop then init. CMD cannot read the ACK |

```mcfunction
/scoreboard players get #health mv_data
/scoreboard players get #max mv_data
/scoreboard players get #food mv_data
/scoreboard players get @s mv_seq
/data get storage mpost_vitals:wire fields
/data get entity @e[type=minecraft:text_display,tag=mpost_corner_0,limit=1] text
```
