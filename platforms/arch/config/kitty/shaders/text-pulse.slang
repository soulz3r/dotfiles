#language slang 2026
// A restrained brightness pulse for selected ANSI accent glyphs.
// No neighboring-pixel sampling, blur, or geometry movement.
// Kitty shaders see rendered colors, not semantic tokens.
import kitty_custom_shader_types;

static const float MIN_SATURATION = 0.30;
static const float PULSE_AMOUNT = 0.035;

static float
accent_mask(float3 c) {
    float hi = max(c.r, max(c.g, c.b));
    float lo = min(c.r, min(c.g, c.b));
    float chroma = hi - lo;
    if (hi < 0.0001 || chroma < 0.0001) return 0.0;

    float hue;
    if (hi == c.r) {
        hue = 60.0 * ((c.g - c.b) / chroma);
        if (hue < 0.0) hue += 360.0;
    } else if (hi == c.g) {
        hue = 60.0 * (((c.b - c.r) / chroma) + 2.0);
    } else {
        hue = 60.0 * (((c.r - c.g) / chroma) + 4.0);
    }

    float saturation = chroma / max(hi, 0.0001);
    float green = smoothstep(78.0, 94.0, hue) * (1.0 - smoothstep(142.0, 158.0, hue));
    float cyan = smoothstep(158.0, 174.0, hue) * (1.0 - smoothstep(188.0, 204.0, hue));
    float amber = smoothstep(32.0, 40.0, hue) * (1.0 - smoothstep(60.0, 70.0, hue));
    float selected = max(green, max(cyan, amber));
    float bright = smoothstep(0.12, 0.28, hi);
    return selected * smoothstep(MIN_SATURATION, MIN_SATURATION + 0.12, saturation) * bright;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float mask = accent_mask(color.rgb);
    if (mask <= 0.001) return color;

    float phase = d.wrapped_time(4);
    float pulse = 0.5 + 0.5 * sin(phase * 6.2831853 * 0.65);
    float brightness = 1.0 + mask * PULSE_AMOUNT * pulse;
    return float4(color.rgb * brightness, color.a);
}
