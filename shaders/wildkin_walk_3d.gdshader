shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Crisp HD-2D Wildkin Companion Shader with Smooth 60 FPS 4-Directional Tail Sway!
// Animates ONLY the tail region naturally across South, East, West, and gentler North
// (plus gentle idle/bench tail wags!) while keeping the body, legs & ink lineart razor-sharp.

uniform sampler2D sprite_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sprite_tint : source_color = vec3(1.0, 0.96, 0.89);
uniform float sharpen_strength = 0.40;
uniform float mip_bias = 0.0;
uniform int is_sheet = 1;       // 1 = 4x3 directional walk sheet, 0 = single sprite
uniform int walk_row = 0;       // 0 = South, 1 = East/West, 2 = North
uniform float tail_phase = 0.0; // Continuous stride / wag phase (radians)
uniform float tail_amp = 0.0;   // Sway amplitude (0.0 = still, ~1.0 = walking, ~1.25 = bench wag)
uniform float ember_glow = 0.0; // Dim nighttime tail-diamond glow for Blazeling (0.0 in daytime)

vec3 srgb2lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec2 tex_sz = vec2(textureSize(sprite_tex, 0));
	vec2 texel = 1.0 / tex_sz;
	vec2 sample_uv = UV;
	float tail_mask = 0.0;

	if (is_sheet == 1 && tail_amp > 0.001) {
		vec2 grid = vec2(4.0, 3.0);
		vec2 cell_id = floor(UV * grid);
		vec2 cell_min = (cell_id + vec2(0.004)) / grid;
		vec2 cell_max = (cell_id + vec2(0.996)) / grid;
		vec2 cell_uv = fract(UV * grid); // Local 0..1 inside the active 256x256 frame!

		float s = sin(tail_phase);
		float s2 = sin(tail_phase * 2.0 + 0.6);
		vec2 local_shift = vec2(0.0);

		if (walk_row == 1) {
			// EAST & WEST: Tail extends cleanly behind the hip at cell_uv.x < 0.39!
			float dist_t = clamp((0.39 - cell_uv.x) / 0.34, 0.0, 1.0);
			float v_band = smoothstep(0.18, 0.32, cell_uv.y) * (1.0 - smoothstep(0.80, 0.92, cell_uv.y));
			tail_mask = pow(dist_t, 1.35) * v_band;
			// Smooth natural vertical bob + subtle curl wave along the tail length!
			float wave = sin(tail_phase - dist_t * 1.45);
			local_shift.y = wave * 0.044 * tail_mask * tail_amp;
			local_shift.x = (s2 * 0.012 + abs(wave) * 0.010) * tail_mask * tail_amp;
		} else if (walk_row == 0) {
			// SOUTH: Natural smooth back-and-forth tail wag matching East/West liveliness (body & legs stay rock-solid!)
			float r_dist = clamp((cell_uv.x - 0.63) / 0.29, 0.0, 1.0);
			float l_dist = clamp((0.37 - cell_uv.x) / 0.29, 0.0, 1.0);
			float v_band = smoothstep(0.20, 0.32, cell_uv.y) * (1.0 - smoothstep(0.80, 0.92, cell_uv.y));
			float r_mask = pow(r_dist, 1.25) * v_band;
			float l_mask = pow(l_dist, 1.25) * v_band;
			tail_mask = max(r_mask, l_mask);
			float dir_sign = (r_mask >= l_mask) ? 1.0 : -1.0;
			float wave = sin(tail_phase - tail_mask * 1.25);
			local_shift.x = wave * 0.034 * tail_mask * tail_amp;
			local_shift.y = (sin(tail_phase * 2.0) * 0.014 - dir_sign * wave * 0.022) * tail_mask * tail_amp;
		} else {
			// NORTH: Natural smooth back-and-forth tail wag matching East/West liveliness (body & legs stay rock-solid!)
			float r_dist = clamp((cell_uv.x - 0.61) / 0.30, 0.0, 1.0);
			float l_dist = clamp((0.39 - cell_uv.x) / 0.30, 0.0, 1.0);
			float v_band = smoothstep(0.32, 0.44, cell_uv.y) * (1.0 - smoothstep(0.82, 0.93, cell_uv.y));
			float r_mask = pow(r_dist, 1.25) * v_band;
			float l_mask = pow(l_dist, 1.25) * v_band;
			tail_mask = max(r_mask, l_mask);
			float dir_sign = (r_mask >= l_mask) ? 1.0 : -1.0;
			float wave = sin(tail_phase - tail_mask * 1.30);
			local_shift.x = wave * 0.036 * tail_mask * tail_amp;
			local_shift.y = (sin(tail_phase * 2.0) * 0.014 - dir_sign * wave * 0.024) * tail_mask * tail_amp;
		}

		sample_uv = clamp(UV + local_shift / grid, cell_min, cell_max);
	}

	vec4 c = texture(sprite_tex, sample_uv, mip_bias);
	if (c.a < 0.45) {
		discard;
	}

	// Crisp Contrast-Adaptive Sharpening strictly inside opaque pixels (zero edge halo!)
	vec2 off = texel * 0.80;
	vec4 n = texture(sprite_tex, sample_uv + vec2(0.0, -off.y), mip_bias);
	vec4 s_px = texture(sprite_tex, sample_uv + vec2(0.0,  off.y), mip_bias);
	vec4 e = texture(sprite_tex, sample_uv + vec2( off.x, 0.0), mip_bias);
	vec4 w = texture(sprite_tex, sample_uv + vec2(-off.x, 0.0), mip_bias);

	float interior = step(0.45, n.a) * step(0.45, s_px.a) * step(0.45, e.a) * step(0.45, w.a);
	vec3 avg4 = (n.rgb + s_px.rgb + e.rgb + w.rgb) * 0.25;
	vec3 mn = min(c.rgb, min(min(n.rgb, s_px.rgb), min(e.rgb, w.rgb)));
	vec3 mx = max(c.rgb, max(max(n.rgb, s_px.rgb), max(e.rgb, w.rgb)));
	vec3 sharp = clamp(c.rgb + (c.rgb - avg4) * sharpen_strength, mn * 0.92, min(vec3(1.0), mx * 1.06));
	vec3 final_srgb = mix(c.rgb, sharp, interior);

	ALBEDO = srgb2lin(final_srgb) * sprite_tint;
	ROUGHNESS = 0.86;
	SPECULAR = 0.06;

	// Subtle animated warm crimson-amber glow strictly on Blazeling's tail-tip diamond at Dusk & Night!
	if (ember_glow > 0.01 && is_sheet == 1) {
		vec2 cell_uv2 = fract(sample_uv * vec2(4.0, 3.0));
		float on_tail_tip = (1.0 - smoothstep(0.24, 0.34, cell_uv2.x))
			* smoothstep(0.20, 0.32, cell_uv2.y)
			* (1.0 - smoothstep(0.76, 0.86, cell_uv2.y));
		float warmth = smoothstep(0.22, 0.46, c.r - c.b);
		float bright_r = smoothstep(0.54, 0.82, c.r);
		float is_flame_gem = warmth * bright_r;
		float pulse = 0.78 + 0.22 * sin(TIME * 3.4) + 0.08 * sin(TIME * 7.8);
		EMISSION = vec3(1.0, 0.36, 0.07) * (is_flame_gem * on_tail_tip * ember_glow * pulse * 1.45);
	}

	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
