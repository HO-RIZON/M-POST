uvec4 values = row(VitalsSampler, 0);
float maximum = max(1.0, float(pair16(values.ba)));
float missing = 1.0 - clamp(float(pair16(values.rg)) / maximum, 0.0, 1.0);
fragColor.rgb = mix(fragColor.rgb, vec3(0.94, 0.055, 0.055), missing * 0.75);
