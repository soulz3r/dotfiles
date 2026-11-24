#language slang 2026
// Holographic pane-focus overlay.
// Thin corner brackets and a cyan-green scan sweep; no pixel displacement.

import kitty_custom_shader_types;

static const float CORNER_LENGTH = 25.0;
static const float BRACKET_THICKNESS = 1.8;
static const float SCAN_THICKNESS = 2.2;
static const float SCAN_TAIL_LENGTH = 34.0;
static const float3 HUD_COLOR = float3(0.08, 0.86, 0.72);

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 g = d.active_window_geometry;
    if (g.z <= 0.0 || g.w <= 0.0) return color;

    float2 viewport = float2(d.viewport_size_pixels);
    float2 local = (t.pos - g.xy) * viewport;
    float2 size = g.zw * viewport;

    if (any(local < float2(0.0)) || any(local > size)) return color;

    float2 edge = min(local, size - local);
    float x_from_corner = edge.x;
    float y_from_corner = edge.y;
    float corner_length = min(CORNER_LENGTH, min(size.x, size.y) * 0.18);

    float horizontal = (1.0 - smoothstep(0.8, BRACKET_THICKNESS, y_from_corner))
                     * (1.0 - smoothstep(corner_length - 2.0, corner_length + 2.0, x_from_corner));
    float vertical = (1.0 - smoothstep(0.8, BRACKET_THICKNESS, x_from_corner))
                   * (1.0 - smoothstep(corner_length - 2.0, corner_length + 2.0, y_from_corner));
    float brackets = max(horizontal, vertical);

    float progress = t.animation_progress;
    float scan_y = size.y * progress;
    float scan_distance = abs(local.y - scan_y);
    float scan_line = exp(-scan_distance / SCAN_THICKNESS);
    float behind_scan = scan_y - local.y;
    float scan_tail = exp(-max(behind_scan, 0.0) / SCAN_TAIL_LENGTH)
                    * (1.0 - smoothstep(-1.0, 1.0, -behind_scan));
    float scan_envelope = sin(progress * 3.14159265);
    float scan = max(scan_line, scan_tail * 0.14) * scan_envelope;

    float bracket_strength = 0.52 * (1.0 - 0.55 * progress);
    float scan_strength = 0.48;
    float overlay = brackets * bracket_strength + scan * scan_strength;

    return float4(color.rgb + HUD_COLOR * overlay, color.a);
}
