shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://addons/vfx/_building-blocks/noise-3d-fbm.gdshaderinc"

// High-Detail Procedural Multi-Octave Animated Fire Shader!
// Replaces chunky waving flame cutouts with genuine volumetric-feeling procedural fire:
// - Glowing hot ember & coal bed nestled at the base
// - 4-scale domain-warped turbulent flame advection (broad hearth body + swirling mid-tongues + fine wispy curling tips)
// - Blackbody physical temperature gradient (smoky crimson -> fiery orange -> bright gold -> incandescent white-gold core)
// - Soft feathered edges & subtle internal dancing spark flecks

uniform vec4 color_core  : source_color = vec4(1.00, 0.96, 0.76, 1.0);
uniform vec4 color_inner : source_color = vec4(1.00, 0.72, 0.18, 1.0);
uniform vec4 color_mid   : source_color = vec4(0.98, 0.30, 0.03, 1.0);
uniform vec4 color_outer : source_color = vec4(0.48, 0.04, 0.01, 1.0);

uniform float speed       : hint_range(0.5, 5.0) = 2.65;
uniform float noise_scale : hint_range(1.0, 8.0) = 3.9;
uniform float sway        : hint_range(0.0, 0.35) = 0.11;
uniform float seed_offset : hint_range(0.0, 50.0) = 0.0;
uniform float energy      : hint_range(0.6, 3.0) = 1.18;
uniform float opacity     : hint_range(0.2, 1.0) = 0.94;
uniform float arch_clip   : hint_range(0.0, 1.0) = 0.88;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	// h = 0 at burning log/coal base, h = 1 at upper tapering flame tips
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float x = (UV.x - 0.5) * 2.0; // -1..+1
	float t = TIME * speed + seed_offset;

	// Natural convective rising draft with subtle multi-frequency curl
	float draft_n = fbm3(vec3(x * 0.85, h * 1.3 - t * 0.78, t * 0.30)) - 0.5;
	float sx = x + draft_n * sway * 2.3 * pow(h, 0.82);

	// 3-scale domain-warped FBM turbulence for organic licking wood-fire flames
	vec3 q_broad = vec3(sx * noise_scale * 0.62, h * noise_scale * 0.84 - t * 1.48, t * 0.21);
	float n_broad = fbm3(q_broad);

	vec3 q_mid = vec3((sx + (n_broad - 0.5) * 0.76) * noise_scale * 1.35, h * noise_scale * 1.55 - t * 2.45, t * 0.36 + 4.7);
	float n_mid = fbm3(q_mid);

	vec3 q_fine = vec3((sx + (n_mid - 0.5) * 0.50) * noise_scale * 2.85, h * noise_scale * 3.10 - t * 3.85, t * 0.54 + 11.3);
	float n_fine = fbm3(q_fine);

	// Multi-tongue organic wood-fire silhouette (3 lively asymmetric flame peaks instead of a flat white triangle!)
	float c_main = exp(-pow((sx - sin(t * 2.1) * 0.06) / mix(0.46, 0.14, pow(h, 0.75)), 2.0)) * (1.0 - pow(h, 1.15) * 0.92);
	float c_left = exp(-pow((sx + 0.30 + sin(t * 2.9 + 1.4) * 0.05) / mix(0.28, 0.10, pow(h, 0.80)), 2.0)) * (0.86 - pow(h, 1.02) * 1.06);
	float c_right = exp(-pow((sx - 0.28 + cos(t * 2.5 + 2.3) * 0.05) / mix(0.28, 0.10, pow(h, 0.80)), 2.0)) * (0.84 - pow(h, 1.05) * 1.08);
	float base_density = max(c_main, max(c_left, c_right));

	// Carve crisp, wispy licking flame tendrils & detached flickering tips
	float turb = (n_broad * 0.42 + n_mid * 0.38 + n_fine * 0.20) - 0.46;
	float flame = base_density + turb * mix(0.36, 1.45, pow(h, 0.65));

	// Glowing ember coal bed nestled along the base logs
	float coal_bed = exp(-pow(h / 0.15, 2.0)) * smoothstep(0.92, 0.22, abs(x)) * (0.52 + 0.48 * n_mid);
	flame = max(flame, coal_bed * 0.82);

	// Soft bottom tuck & arched fireplace containment
	float bottom_fade = smoothstep(0.00, 0.10, h);
	float arch_r = length(vec2(x * 0.94, max(0.0, h - 0.26) * 1.16));
	float arch_mask = mix(1.0, smoothstep(0.98, 0.68, arch_r), arch_clip);
	float top_fade = smoothstep(1.0, 0.72, h);

	float density = flame * bottom_fade * arch_mask * top_fade;

	// Soft feathered translucent outer edges
	float alpha = smoothstep(0.06, 0.40, density);

	// Crisp rising glowing ember flecks drifting upward from the fire
	vec2 sp_uv = vec2(sx * 10.0, h * 12.0 - t * 3.1);
	vec2 sp_id = floor(sp_uv);
	vec2 sp_f = fract(sp_uv) - 0.5;
	float sp_rnd = hash21(sp_id + floor(seed_offset));
	float spark = 0.0;
	if (sp_rnd > 0.91 && h > 0.16 && h < 0.96 && abs(x) < 0.74) {
		float d_sp = length(sp_f + vec2(sin(t * 5.2 + sp_rnd * 20.0) * 0.20, 0.0));
		spark = smoothstep(0.14, 0.015, d_sp) * arch_mask * top_fade;
	}

	float final_a = clamp(alpha * opacity + spark * 0.90, 0.0, 1.0);
	if (final_a < 0.015) {
		discard;
	}

	// Rich natural wood-fire color ramp: deep smoky red-orange -> vibrant orange -> warm golden amber -> small bright cream-gold base core
	float heat = clamp(density * 1.18 + (1.0 - h) * 0.28 * (1.0 - abs(x) * 0.7) + (n_fine - 0.5) * 0.22, 0.0, 1.0);
	vec3 col = color_outer.rgb;
	col = mix(col, color_mid.rgb,   smoothstep(0.08, 0.42, heat));
	col = mix(col, color_inner.rgb, smoothstep(0.40, 0.76, heat));
	col = mix(col, color_core.rgb,  smoothstep(0.76, 0.98, heat));

	// Bright warm ember flecks
	col = mix(col, vec3(1.0, 0.88, 0.48) * 1.35, clamp(spark, 0.0, 1.0));

	float pulse = 0.94 + 0.12 * sin(t * 7.6 + n_mid * 5.5);
	ALBEDO = col * energy * pulse;
	ALPHA = final_a;
}
