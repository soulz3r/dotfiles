#language slang 2026
// Green-phosphor CRT treatment.
// Adds a restrained phosphor tint, horizontal scanlines and edge falloff.
// Pixels never move: no curvature, barrel distortion or geometry warp.

import kitty_custom_shader_types;

static const float PHOSPHOR_MIX = 0.16;
static const float SCANLINE_STRENGTH = 0.13;
static const float VIGNETTE_STRENGTH = 0.075;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    // Convert the rendered pixel toward a green phosphor response while
    // retaining enough original chroma for readable ANSI syntax colors.
    float luminance = dot(color.rgb, float3(0.2126, 0.7152, 0.0722));
    float3 phosphor = float3(luminance * 0.72, luminance, luminance * 0.78);
    float3 graded = color.rgb * (1.0 - PHOSPHOR_MIX) + phosphor * PHOSPHOR_MIX;

    // Fine horizontal scanlines, tied to physical output pixels.
    float pixel_y = t.pos.y * float(d.viewport_size_pixels.y);
    float stripe = 0.5 + 0.5 * cos(floor(pixel_y * 0.5) * 3.14159265);
    float scanline = 1.0 - stripe * SCANLINE_STRENGTH;

    // Very subtle CRT edge falloff. This darkens edges without moving pixels.
    float2 centered = t.pos * 2.0 - float2(1.0, 1.0);
    float edge = dot(centered, centered);
    float vignette = 1.0 - min(edge * VIGNETTE_STRENGTH, 0.10);

    return float4(graded * scanline * vignette, color.a);
}
