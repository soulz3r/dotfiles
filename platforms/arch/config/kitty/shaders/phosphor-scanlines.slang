#language slang 2026
// Flat green-phosphor CRT treatment for Kitty.
// Keeps the full-color ANSI palette readable while adding restrained
// phosphor response, fine scanlines and soft edge falloff.
// Deliberately does not warp, curve or move terminal pixels.

import kitty_custom_shader_types;

static const float PHOSPHOR_MIX = 0.075;
static const float SCANLINE_STRENGTH = 0.065;
static const float VIGNETTE_STRENGTH = 0.045;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    // A small P1-green bias: green highlights feel luminous without
    // converting red, blue and yellow ANSI output into muddy green.
    float luminance = dot(color.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 phosphor = float3(luminance * 0.68, luminance, luminance * 0.74);
    float3 graded = color.rgb * (1.0 - PHOSPHOR_MIX) + phosphor * PHOSPHOR_MIX;

    // One-pixel horizontal beam structure. Keep contrast low to avoid
    // moire and preserve thin glyph strokes at normal font sizes.
    float pixel_y = t.pos.y * float(d.viewport_size_pixels.y);
    float scan = 0.5 + 0.5 * cos(floor(pixel_y) * 3.14159265);
    float scanline = 1.0 - scan * SCANLINE_STRENGTH;

    // Soft edge falloff, with no geometric distortion.
    float2 centered = t.pos * 2.0 - float2(1.0, 1.0);
    float edge = dot(centered, centered);
    float vignette = 1.0 - min(edge * VIGNETTE_STRENGTH, 0.065);

    return float4(graded * scanline * vignette, color.a);
}
