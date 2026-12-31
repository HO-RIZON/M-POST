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
