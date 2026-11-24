#language slang 2026
// Live command HUD: thin neon pane rails, corner brackets and a moving scan.
 // Active only while a shell command is running; no text tint or pixel movement.

import kitty_custom_shader_types;

static const float3 HUD_CYAN = float3(0.035, 0.72, 0.82);
static const float3 HUD_GREEN = float3(0.12, 0.92, 0.48);
static const float RAIL_WIDTH = 1.25;
static const float CORNER_LENGTH = 28.0;
static const float SCAN_WIDTH = 2.0;

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float4 g = d.active_window_geometry;
    if (g.z <= 0.0 || g.w <= 0.0 || d.active_window_command_running < 0.5) return color;

    float2 viewport = float2(d.viewport_size_pixels);
    float2 local = (t.pos - g.xy) * viewport;
    float2 size = g.zw * viewport;
    if (any(local < float2(0.0)) || any(local > size)) return color;

    float2 edge = min(local, size - local);
    float rail = 1.0 - smoothstep(RAIL_WIDTH, RAIL_WIDTH + 1.1, min(edge.x, edge.y));

    float corner_x = 1.0 - smoothstep(CORNER_LENGTH - 2.0, CORNER_LENGTH + 2.0, edge.x);
    float corner_y = 1.0 - smoothstep(CORNER_LENGTH - 2.0, CORNER_LENGTH + 2.0, edge.y);
    float corners = max(corner_x * (1.0 - smoothstep(0.7, 2.0, edge.y)),
                        corner_y * (1.0 - smoothstep(0.7, 2.0, edge.x)));

    float pulse = 0.68 + 0.32 * sin(d.wrapped_time(8u) * 6.2831853);
    float scan_y = size.y * frac(d.wrapped_time(6u) / 6.0);
    float scan = exp(-abs(local.y - scan_y) / SCAN_WIDTH);
    float scan_glow = scan * (0.35 + 0.65 * sin(d.wrapped_time(6u) * 6.2831853));

    float3 hud = lerp(HUD_CYAN, HUD_GREEN, saturate(local.x / max(size.x, 1.0)));
    float strength = rail * 0.34 + corners * 0.62 * pulse + scan_glow * 0.20;
    return float4(color.rgb + hud * strength, color.a);
}
