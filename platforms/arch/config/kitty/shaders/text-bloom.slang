#language slang 2026
// Selective neon bloom.
// Only saturated green, cyan and amber accents emit light.
// Pale default text, white, gray, red, blue and purple remain crisp.

import kitty_custom_shader_types;

static const float BLOOM_THRESHOLD = 0.24;
static const float BLOOM_INTENSITY = 1.18;
static const float BLOOM_NEAR_RADIUS = 2.8;
static const float BLOOM_FAR_RADIUS = 7.5;
// The configured ANSI green/cyan/amber accents sit around 0.44-0.54 saturation.
// Keep the pale default foreground (~0.21) outside the effect.
static const float MIN_ACCENT_SATURATION = 0.30;

float
accent_hue_mask(float3 c) {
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
    float green = 1.0 - smoothstep(142.0, 160.0, hue);
    green *= smoothstep(72.0, 88.0, hue);
    float cyan = smoothstep(148.0, 164.0, hue) * (1.0 - smoothstep(188.0, 202.0, hue));
    float amber = smoothstep(30.0, 38.0, hue) * (1.0 - smoothstep(62.0, 72.0, hue));
    float selected_hues = max(green, max(cyan, amber));
    return selected_hues * smoothstep(MIN_ACCENT_SATURATION, MIN_ACCENT_SATURATION + 0.12, saturation);
}

float3
extract_accents(float3 sample_color) {
    float peak = max(sample_color.r, max(sample_color.g, sample_color.b));
    float brightness = smoothstep(BLOOM_THRESHOLD, BLOOM_THRESHOLD + 0.30, peak);
    return sample_color * accent_hue_mask(sample_color) * brightness;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 pixel = 1.0 / float2(d.viewport_size_pixels);

    float2 nx = float2(pixel.x * BLOOM_NEAR_RADIUS, 0.0);
    float2 ny = float2(0.0, pixel.y * BLOOM_NEAR_RADIUS);
    float2 nd = float2(pixel.x, pixel.y) * (BLOOM_NEAR_RADIUS * 0.70710678);
    float2 fx = float2(pixel.x * BLOOM_FAR_RADIUS, 0.0);
    float2 fy = float2(0.0, pixel.y * BLOOM_FAR_RADIUS);
    float2 fd = float2(pixel.x, pixel.y) * (BLOOM_FAR_RADIUS * 0.70710678);

    float3 near_glow = float3(0.0);
    near_glow += extract_accents(t.backbuffer.Sample(t.pos + nx).rgb);
    near_glow += extract_accents(t.backbuffer.Sample(t.pos - nx).rgb);
    near_glow += extract_accents(t.backbuffer.Sample(t.pos + ny).rgb);
    near_glow += extract_accents(t.backbuffer.Sample(t.pos - ny).rgb);
    near_glow += extract_accents(t.backbuffer.Sample(t.pos + nd).rgb);
    near_glow += extract_accents(t.backbuffer.Sample(t.pos - nd).rgb);
    near_glow += extract_accents(t.backbuffer.Sample(t.pos + float2(nd.x, -nd.y)).rgb);
    near_glow += extract_accents(t.backbuffer.Sample(t.pos + float2(-nd.x, nd.y)).rgb);

    float3 far_glow = float3(0.0);
    far_glow += extract_accents(t.backbuffer.Sample(t.pos + fx).rgb);
    far_glow += extract_accents(t.backbuffer.Sample(t.pos - fx).rgb);
    far_glow += extract_accents(t.backbuffer.Sample(t.pos + fy).rgb);
    far_glow += extract_accents(t.backbuffer.Sample(t.pos - fy).rgb);
    far_glow += extract_accents(t.backbuffer.Sample(t.pos + fd).rgb);
    far_glow += extract_accents(t.backbuffer.Sample(t.pos - fd).rgb);
    far_glow += extract_accents(t.backbuffer.Sample(t.pos + float2(fd.x, -fd.y)).rgb);
    far_glow += extract_accents(t.backbuffer.Sample(t.pos + float2(-fd.x, fd.y)).rgb);

    near_glow *= 0.125;
    far_glow *= 0.125;
    float3 bloom = near_glow * 0.70 + far_glow * 0.30;
    return float4(color.rgb + bloom * BLOOM_INTENSITY, color.a);
}
