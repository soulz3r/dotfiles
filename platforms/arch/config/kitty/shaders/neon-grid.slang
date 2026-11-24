#language slang 2026
// Optional low-intensity neon grid for dark terminal backgrounds.
// Draws only over near-black pixels, leaving text and colored cells untouched.

import kitty_custom_shader_types;

static const float3 GRID_COLOR = float3(0.018, 0.20, 0.19);
static const float3 SWEEP_COLOR = float3(0.025, 0.42, 0.36);
static const float MAJOR_CELL = 96.0;
static const float MINOR_CELL = 24.0;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float luminance = dot(color.rgb, float3(0.2126, 0.7152, 0.0722));
    float background_only = 1.0 - smoothstep(0.012, 0.045, luminance);
    if (background_only <= 0.001) return color;

    float2 pixel = t.pos * float2(d.viewport_size_pixels);
    float2 major_pos = abs(frac(pixel / MAJOR_CELL) - 0.5) * MAJOR_CELL;
    float major_line = 1.0 - smoothstep(0.55, 1.45, min(major_pos.x, major_pos.y));

    float2 minor_pos = abs(frac(pixel / MINOR_CELL) - 0.5) * MINOR_CELL;
    float minor_line = 1.0 - smoothstep(0.35, 0.95, min(minor_pos.x, minor_pos.y));

    float sweep_y = frac(d.wrapped_time(12u) / 12.0) * float(d.viewport_size_pixels.y);
    float sweep = exp(-abs(pixel.y - sweep_y) / 10.0);
    float pulse = 0.55 + 0.45 * sin(d.wrapped_time(9u) * 0.6981317);

    float3 overlay = GRID_COLOR * (major_line * 0.55 + minor_line * 0.12);
    overlay += SWEEP_COLOR * sweep * pulse * 0.18;
    return float4(color.rgb + overlay * background_only, color.a);
}
