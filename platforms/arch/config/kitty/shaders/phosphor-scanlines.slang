#language slang 2026
// Subtle horizontal phosphor scanlines.
// This only modulates brightness by row; it does not move or warp pixels.

import kitty_custom_shader_types;

static const float SCANLINE_STRENGTH = 0.085;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float pixel_y = t.pos.y * float(d.viewport_size_pixels.y);
    float stripe = cos(floor(pixel_y * 0.5) * 3.14159265);
    float attenuation = 1.0 - (0.5 + 0.5 * stripe) * SCANLINE_STRENGTH;
    return float4(color.rgb * attenuation, color.a);
}
