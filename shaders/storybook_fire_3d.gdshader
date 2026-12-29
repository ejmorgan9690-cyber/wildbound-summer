shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://addons/vfx/_building-blocks/noise-3d-fbm.gdshaderinc"

// High-Detail Procedural Multi-Octave Animated Fire Shader!
// Replaces chunky waving flame cutouts with genuine volumetric-feeling procedural fire:
// - Glowing hot ember & coal bed nestled at the base
// - 4-scale domain-warped turbulent flame advection (broad hearth body + swirling mid-tongues + fine wispy curling tips)
// - Blackbody physical temperature gradient (smoky crimson -> fiery orange -> bright gold -> incandescent white-gold core)
// - Soft feathered edges & subtle internal dancing spark flecks

uniform vec4 color_core  : source_color = vec4(1.00, 0.99, 0.88, 1.0);
uniform vec4 color_inner : source_color = vec4(1.00, 0.82, 0.24, 1.0);
uniform vec4 color_mid   : source_color = vec4(1.00, 0.36, 0.04, 1.0);
uniform vec4 color_outer : source_color = vec4(0.58, 0.05, 0.01, 1.0);

uniform float speed       : hint_range(0.5, 5.0) = 2.45;
uniform float noise_scale : hint_range(1.0, 8.0) = 3.6;
uniform float sway        : hint_range(0.0, 0.35) = 0.10;
uniform float seed_offset : hint_range(0.0, 50.0) = 0.0;
uniform float energy      : hint_range(0.6, 3.0) = 1.42;
uniform float opacity     : hint_range(0.2, 1.0) = 0.96;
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

	// Subtle organic convective draft (never robotic left-right windshield-wiper waving!)
	float draft_n = fbm3(vec3(x * 0.7, h * 1.1 - t * 0.65, t * 0.28)) - 0.5;
	float sx = x + draft_n * sway * 2.2 * pow(h, 0.85);

	// 3-scale advected FBM turbulence: broad body + curling eddies + fine fast licking flame tendrils!
	vec3 q_broad = vec3(sx * noise_scale * 0.58, h * noise_scale * 0.78 - t * 1.35, t * 0.19);
	float n_broad = fbm3(q_broad);

	vec3 q_mid = vec3((sx + (n_broad - 0.5) * 0.68) * noise_scale * 1.25, h * noise_scale * 1.45 - t * 2.25, t * 0.34 + 4.7);
	float n_mid = fbm3(q_mid);

	vec3 q_fine = vec3((sx + (n_mid - 0.5) * 0.45) * noise_scale * 2.55, h * noise_scale * 2.90 - t * 3.55, t * 0.52 + 11.3);
	float n_fine = fbm3(q_fine);

	// Smooth natural teardrop/pyramid fire envelope tapering organically toward the top
	float env_width = mix(0.76, 0.14, pow(h, 0.78));
	float radial = abs(sx) / max(env_width, 0.06);
	float base_density = 1.0 - radial * radial * 0.72 - pow(h, 1.22) * 0.96;

	// Carve rich high-frequency curling flame tongues & wispy detached curls
	float turb = (n_broad * 0.46 + n_mid * 0.36 + n_fine * 0.18) - 0.44;
	float flame = base_density + turb * mix(0.42, 1.55, pow(h, 0.72));

	// Incandescent glowing ember/coal bed tucked along the bottom logs
	float coal_bed = exp(-pow(h / 0.14, 2.0)) * smoothstep(0.95, 0.25, abs(x)) * (0.55 + 0.45 * n_mid);
	flame = max(flame, coal_bed * 0.85);

	// Soft bottom tuck & arched fireplace containment
	float bottom_fade = smoothstep(0.00, 0.11, h);
	float arch_r = length(vec2(x * 0.94, max(0.0, h - 0.26) * 1.16));
	float arch_mask = mix(1.0, smoothstep(0.98, 0.68, arch_r), arch_clip);
	float top_fade = smoothstep(1.0, 0.76, h);

	float density = flame * bottom_fade * arch_mask * top_fade;

	// Soft volumetric edge alpha (NO chunky flat cartoon outline!)
	float alpha = smoothstep(0.04, 0.34, density);

	// Tiny rising incandescent spark flecks inside the flame column
	vec2 sp_uv = vec2(sx * 9.0, h * 11.0 - t * 2.8);
	vec2 sp_id = floor(sp_uv);
	vec2 sp_f = fract(sp_uv) - 0.5;
	float sp_rnd = hash21(sp_id + floor(seed_offset));
	float spark = 0.0;
	if (sp_rnd > 0.92 && h > 0.18 && h < 0.92 && abs(x) < 0.68) {
		float d_sp = length(sp_f + vec2(sin(t * 5.0 + sp_rnd * 20.0) * 0.18, 0.0));
		spark = smoothstep(0.16, 0.02, d_sp) * arch_mask * top_fade;
	}

	float final_a = clamp(alpha * opacity + spark * 0.85, 0.0, 1.0);
	if (final_a < 0.015) {
		discard;
	}

	// Rich blackbody temperature gradient from outer smoky crimson -> deep orange -> bright gold -> white-hot heart
	float heat = clamp(density * 1.38 + (1.0 - h) * 0.22 + (n_fine - 0.5) * 0.18, 0.0, 1.0);
	vec3 col = color_outer.rgb;
	col = mix(col, color_mid.rgb,   smoothstep(0.06, 0.36, heat));
	col = mix(col, color_inner.rgb, smoothstep(0.32, 0.68, heat));
	col = mix(col, color_core.rgb,  smoothstep(0.64, 0.94, heat));

	// Add bright warm spark highlights
	col = mix(col, color_core.rgb * 1.35, clamp(spark, 0.0, 1.0));

	float pulse = 0.93 + 0.14 * sin(t * 7.2 + n_mid * 5.0);
	ALBEDO = col * energy * pulse;
	ALPHA = final_a;
}
