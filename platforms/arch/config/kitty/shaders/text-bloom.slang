#language slang 2026
// Soft, color-preserving bloom for bright terminal glyphs.
// Samples the original Kitty frame so the halo never recursively blooms itself.

import kitty_custom_shader_types;

static const float BLOOM_THRESHOLD = 0.30;
static const float BLOOM_INTENSITY = 0.90;
static const float BLOOM_NEAR_RADIUS = 2.5;
static const float BLOOM_FAR_RADIUS = 6.0;

float3
extract_highlights(float3 sample_color) {
    float peak = max(sample_color.r, max(sample_color.g, sample_color.b));
    float contribution = clamp((peak - BLOOM_THRESHOLD) / max(peak, 0.0001), 0.0, 1.0);
    return sample_color * contribution;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 pixel = 1.0 / float2(d.viewport_size_pixels);

    float2 near_x = float2(pixel.x * BLOOM_NEAR_RADIUS, 0.0);
    float2 near_y = float2(0.0, pixel.y * BLOOM_NEAR_RADIUS);
    float2 near_diag = float2(pixel.x, pixel.y) * (BLOOM_NEAR_RADIUS * 0.70710678);

    float2 far_x = float2(pixel.x * BLOOM_FAR_RADIUS, 0.0);
    float2 far_y = float2(0.0, pixel.y * BLOOM_FAR_RADIUS);
    float2 far_diag = float2(pixel.x, pixel.y) * (BLOOM_FAR_RADIUS * 0.70710678);

    float3 near_glow = float3(0.0);
    near_glow += extract_highlights(t.backbuffer.Sample(t.pos + near_x).rgb);
    near_glow += extract_highlights(t.backbuffer.Sample(t.pos - near_x).rgb);
    near_glow += extract_highlights(t.backbuffer.Sample(t.pos + near_y).rgb);
    near_glow += extract_highlights(t.backbuffer.Sample(t.pos - near_y).rgb);
    near_glow += extract_highlights(t.backbuffer.Sample(t.pos + near_diag).rgb);
    near_glow += extract_highlights(t.backbuffer.Sample(t.pos - near_diag).rgb);
    near_glow += extract_highlights(t.backbuffer.Sample(t.pos + float2(near_diag.x, -near_diag.y)).rgb);
    near_glow += extract_highlights(t.backbuffer.Sample(t.pos + float2(-near_diag.x, near_diag.y)).rgb);

    float3 far_glow = float3(0.0);
    far_glow += extract_highlights(t.backbuffer.Sample(t.pos + far_x).rgb);
    far_glow += extract_highlights(t.backbuffer.Sample(t.pos - far_x).rgb);
    far_glow += extract_highlights(t.backbuffer.Sample(t.pos + far_y).rgb);
    far_glow += extract_highlights(t.backbuffer.Sample(t.pos - far_y).rgb);
    far_glow += extract_highlights(t.backbuffer.Sample(t.pos + far_diag).rgb);
    far_glow += extract_highlights(t.backbuffer.Sample(t.pos - far_diag).rgb);
    far_glow += extract_highlights(t.backbuffer.Sample(t.pos + float2(far_diag.x, -far_diag.y)).rgb);
    far_glow += extract_highlights(t.backbuffer.Sample(t.pos + float2(-far_diag.x, far_diag.y)).rgb);

    near_glow *= 0.125;
    far_glow *= 0.125;

    float3 bloom = near_glow * 0.68 + far_glow * 0.32;
    return float4(color.rgb + bloom * BLOOM_INTENSITY, color.a);
}
