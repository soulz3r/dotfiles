#language slang 2026
// Holographic pane-focus overlay.
// Dual scan sweeps, luminous corner brackets and edge glints.
// No pixel displacement, curvature or geometry distortion.

import kitty_custom_shader_types;

static const float CORNER_LENGTH = 30.0;
static const float BRACKET_THICKNESS = 1.8;
static const float SCAN_THICKNESS = 2.0;
static const float SCAN_TAIL_LENGTH = 42.0;
static const float3 HUD_CYAN = float3(0.045, 0.72, 0.82);
static const float3 HUD_GREEN = float3(0.08, 0.92, 0.48);

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 g = d.active_window_geometry;
    if (g.z <= 0.0 || g.w <= 0.0) return color;

    float2 viewport = float2(d.viewport_size_pixels);
    float2 local = (t.pos - g.xy) * viewport;
    float2 size = g.zw * viewport;
    if (any(local < float2(0.0)) || any(local > size)) return color;

    float2 edge = min(local, size - local);
    float corner_length = min(CORNER_LENGTH, min(size.x, size.y) * 0.20);

    float horizontal = (1.0 - smoothstep(0.7, BRACKET_THICKNESS, edge.y))
                     * (1.0 - smoothstep(corner_length - 2.0, corner_length + 2.0, edge.x));
    float vertical = (1.0 - smoothstep(0.7, BRACKET_THICKNESS, edge.x))
                   * (1.0 - smoothstep(corner_length - 2.0, corner_length + 2.0, edge.y));
    float brackets = max(horizontal, vertical);

    float corner_distance = min(
        min(length(local), length(local - float2(size.x, 0.0))),
        min(length(local - float2(0.0, size.y)), length(local - size))
    );
    float corner_nodes = exp(-corner_distance / 3.2);

    float progress = t.animation_progress;
    float envelope = sin(progress * 3.14159265);
    float scan_y = size.y * progress;
    float scan_x = size.x * (1.0 - progress);

    float y_distance = abs(local.y - scan_y);
    float x_distance = abs(local.x - scan_x);
    float scan_h = exp(-y_distance / SCAN_THICKNESS);
    float scan_v = exp(-x_distance / SCAN_THICKNESS);

    float y_tail = exp(-max(scan_y - local.y, 0.0) / SCAN_TAIL_LENGTH);
    float x_tail = exp(-max(local.x - scan_x, 0.0) / SCAN_TAIL_LENGTH);
    float scan = max(scan_h, scan_v) + 0.12 * max(y_tail, x_tail);
    scan *= envelope;

    float edge_halo = exp(-min(edge.x, edge.y) / 5.5) * 0.12 * envelope;
    float3 hud = lerp(HUD_CYAN, HUD_GREEN, saturate(local.x / max(size.x, 1.0)));

    float overlay = brackets * 0.58 * (1.0 - 0.35 * progress)
                  + corner_nodes * 0.26 * envelope
                  + scan * 0.42
                  + edge_halo;

    return float4(color.rgb + hud * overlay, color.a);
}
