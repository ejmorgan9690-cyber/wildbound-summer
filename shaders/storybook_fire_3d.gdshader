shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://addons/vfx/_building-blocks/noise-3d-fbm.gdshaderinc"

// Hand-Painted Storybook Multi-Tongue Animated Fire Shader!
// Works cleanly over both sunlit stone hearths & dark night campfires:
// bold curling Studio Ghibli / HD-2D flame tongues with distinct temperature bands,
// swaying tips, detaching flame-licks, and zero blurry orange blob artifacts!

uniform vec4 color_core  : source_color = vec4(1.00, 0.98, 0.80, 1.0);
uniform vec4 color_inner : source_color = vec4(1.00, 0.80, 0.22, 1.0);
uniform vec4 color_mid   : source_color = vec4(1.00, 0.38, 0.05, 1.0);
uniform vec4 color_outer : source_color = vec4(0.74, 0.08, 0.01, 1.0);

uniform float speed       : hint_range(0.5, 5.0) = 2.35;
uniform float noise_scale : hint_range(1.0, 7.0) = 3.2;
uniform float sway        : hint_range(0.0, 0.35) = 0.14;
uniform float seed_offset : hint_range(0.0, 50.0) = 0.0;
uniform float energy      : hint_range(0.6, 3.0) = 1.28;
uniform float opacity     : hint_range(0.2, 1.0) = 0.96;
uniform float arch_clip   : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	// Flip UV.y so h = 0 at burning logs (bottom) and h = 1 at flickering flame tips (top).
	float h = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0; // -1..+1 horizontally
	float t = TIME * speed + seed_offset;

	// Natural rising lateral sway (stronger toward the upper licking flame tips!)
	float gust = sin(t * 2.6 + h * 4.4) * sway * h + cos(t * 4.3 + h * 6.8) * (sway * 0.45) * h * h;
	float sx = x + gust;

	// Domain-warped upward scrolling FBM noise to carve curling flame tongues & detaching licks!
	vec3 p1 = vec3(sx * noise_scale * 0.65, h * noise_scale * 0.85 - t * 1.45, t * 0.22);
	float n1 = fbm3(p1);
	vec3 p2 = vec3((sx + (n1 - 0.5) * 0.85) * noise_scale * 1.15, h * noise_scale * 1.35 - t * 2.15, t * 0.35 + 7.3);
	float n2 = fbm3(p2);

	// Compose 3 natural overlapping flame lobes (central tall hearth tongue + left & right side licks)
	float half_w_main = mix(0.72, 0.08, pow(clamp(h, 0.0, 1.0), 0.72));
	float d_main = abs(sx) / max(half_w_main, 0.05);

	float off_l = -0.34 + sin(t * 3.1 + 1.1) * 0.06;
	float d_left = abs(sx - off_l) / max(mix(0.36, 0.04, pow(clamp(h * 1.18, 0.0, 1.0), 0.85)), 0.05) + h * 0.26;

	float off_r = 0.34 + cos(t * 2.8 + 2.4) * 0.06;
	float d_right = abs(sx - off_r) / max(mix(0.34, 0.04, pow(clamp(h * 1.22, 0.0, 1.0), 0.85)), 0.05) + h * 0.30;

	float lobe_dist = min(d_main, min(d_left, d_right));

	// Shape field: positive inside the flame, eroded dynamically by rising turbulent noise!
	float base_shape = 1.0 - lobe_dist * 0.82 - pow(clamp(h, 0.0, 1.0), 1.35) * 0.92;
	float flame_val = base_shape + (n1 * 0.52 + n2 * 0.38 - 0.34) * mix(0.35, 1.18, h);

	// Soft bottom tuck so flames grow naturally out of the burning logs (zero hard bottom box edge!)
	float bottom_fade = smoothstep(0.02, 0.16, h);
	// Arch fireplace clip so flames stay cleanly nestled inside arched hearths/ovens!
	float arch_r = length(vec2(x * 0.92, max(0.0, h - 0.28) * 1.18));
	float arch_mask = mix(1.0, smoothstep(0.98, 0.72, arch_r), arch_clip);
	flame_val *= bottom_fade * arch_mask;

	// Crisp hand-painted silhouette alpha (sharp readable storybook flame edge, never muddy!)
	float alpha = smoothstep(0.14, 0.24, flame_val);
	if (alpha < 0.02) {
		discard;
	}

	// Stylized multi-band temperature ramp (blending soft gradient + crisp Ghibli cel-fire bands!)
	float heat = clamp((flame_val - 0.16) * 1.55 + (1.0 - h) * 0.26, 0.0, 1.0);
	vec3 col = color_outer.rgb;
	col = mix(col, color_mid.rgb,   smoothstep(0.08, 0.28, heat));
	col = mix(col, color_inner.rgb, smoothstep(0.36, 0.58, heat));
	col = mix(col, color_core.rgb,  smoothstep(0.68, 0.88, heat));

	// Living pulse across the core
	float pulse = 0.92 + 0.16 * sin(t * 6.5 + n2 * 4.0);
	ALBEDO = col * energy * pulse;
	ALPHA = alpha * opacity * smoothstep(0.98, 0.78, h);
}
