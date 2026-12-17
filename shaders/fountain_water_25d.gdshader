shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D sprite_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.45;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float stream_mask(vec2 uv, float x_top, float x_bot, float y_top, float y_bot, float half_w) {
	float t = clamp((uv.y - y_top) / max(0.001, y_bot - y_top), 0.0, 1.0);
	float cx = mix(x_top, x_bot, t);
	float in_y = smoothstep(y_top - 0.015, y_top + 0.025, uv.y) * (1.0 - smoothstep(y_bot - 0.025, y_bot + 0.02, uv.y));
	float in_x = 1.0 - smoothstep(half_w * 0.55, half_w * 1.15, abs(uv.x - cx));
	return in_y * in_x;
}

float splash_ripple(vec2 uv, vec2 center, float t_off) {
	vec2 d = (uv - center) * vec2(1.0, 1.85);
	float r = length(d);
	float ring_wave = sin(r * 78.0 - (TIME * 5.2 + t_off));
	float ring_crest = smoothstep(0.45, 0.96, ring_wave);
	float envelope = smoothstep(0.012, 0.032, r) * (1.0 - smoothstep(0.045, 0.145, r));
	float core_foam = (1.0 - smoothstep(0.005, 0.038, r)) * (0.65 + 0.35 * sin(TIME * 11.5 + t_off * 2.7 + atan(d.y, d.x) * 4.0));
	return ring_crest * envelope * 0.65 + core_foam * 0.72;
}

void fragment() {
	vec2 uv = UV;
	vec4 base = texture(sprite_tex, uv);
	if (base.a < alpha_scissor) {
		discard;
	}

	// Cleanly isolate ONLY painted turquoise water & bright waterfall foam (stone/moss stays 100% crisp!)
	float blue_dom = base.b - base.r;
	float cyan_dom = base.g - base.r;
	float is_cyan = smoothstep(0.045, 0.14, blue_dom) * smoothstep(0.015, 0.08, cyan_dom);
	float is_foam = smoothstep(0.70, 0.86, base.b) * smoothstep(0.64, 0.82, base.g) * smoothstep(-0.02, 0.06, base.b - base.r);
	float in_basin_v = smoothstep(0.16, 0.20, uv.y) * (1.0 - smoothstep(0.78, 0.82, uv.y));
	float water_mask = clamp(max(is_cyan, is_foam * 0.85), 0.0, 1.0) * in_basin_v;

	// 1. Continuous Downward-Pouring Waterfall Streams (all 4 front/side arcs + 2 back streams!)
	float s_fl = stream_mask(uv, 0.295, 0.272, 0.235, 0.600, 0.030);
	float s_il = stream_mask(uv, 0.392, 0.378, 0.295, 0.698, 0.033);
	float s_ir = stream_mask(uv, 0.608, 0.622, 0.295, 0.698, 0.033);
	float s_fr = stream_mask(uv, 0.705, 0.728, 0.235, 0.600, 0.030);
	float s_bl = stream_mask(uv, 0.368, 0.358, 0.365, 0.525, 0.022);
	float s_br = stream_mask(uv, 0.632, 0.642, 0.365, 0.525, 0.022);
	float all_streams = clamp(s_fl + s_il + s_ir + s_fr + s_bl + s_br, 0.0, 1.0) * water_mask;

	vec3 col = base.rgb;
	if (all_streams > 0.01) {
		// Advect painted waterfall texture smoothly downward + add continuous silky foam streaks!
		float flow_shift = sin(uv.y * 34.0 - TIME * 8.5) * 0.0028;
		vec2 fuv1 = vec2(uv.x + flow_shift, uv.y - fract(TIME * 0.62) * 0.045);
		vec2 fuv2 = vec2(uv.x - flow_shift, uv.y - fract(TIME * 0.62 + 0.5) * 0.045);
		float blend_f = abs(fract(TIME * 0.62) * 2.0 - 1.0);
		vec3 flow_tex = mix(texture(sprite_tex, fuv1).rgb, texture(sprite_tex, fuv2).rgb, blend_f);

		float streak1 = vnoise(vec2(uv.x * 58.0, uv.y * 16.0 - TIME * 7.8));
		float streak2 = vnoise(vec2(uv.x * 92.0 + 3.1, uv.y * 24.0 - TIME * 11.4));
		float foam_ribbons = smoothstep(0.46, 0.84, streak1 * 0.62 + streak2 * 0.38);
		float sheen = smoothstep(0.62, 0.94, sin(uv.y * 55.0 - TIME * 12.0 + uv.x * 24.0) * 0.5 + 0.5);

		vec3 stream_col = mix(base.rgb, flow_tex, 0.48);
		stream_col = mix(stream_col, vec3(0.86, 0.97, 1.0), foam_ribbons * 0.42 + sheen * 0.16);
		col = mix(col, stream_col, all_streams);
	}

	// 2. Upper Bowl Gently Swirling Surface (v = 0.17..0.33)
	float upper_zone = smoothstep(0.17, 0.21, uv.y) * (1.0 - smoothstep(0.30, 0.34, uv.y)) * water_mask * (1.0 - all_streams * 0.6);
	if (upper_zone > 0.01) {
		vec2 ud = (uv - vec2(0.50, 0.255)) * vec2(1.0, 2.2);
		float ur = length(ud);
		float u_ring = smoothstep(0.50, 0.96, sin(ur * 64.0 - TIME * 4.4));
		float u_glint = smoothstep(0.68, 0.94, vnoise(uv * 28.0 + vec2(TIME * 0.8, -TIME * 0.6)));
		col = mix(col, vec3(0.84, 0.97, 1.0), (u_ring * 0.26 + u_glint * 0.24) * upper_zone);
	}

	// 3. Lower Octagonal Basin Expanding Concentric Ripples + Animated Caustic Shimmer (v = 0.42..0.79)
	float basin_zone = smoothstep(0.42, 0.47, uv.y) * (1.0 - smoothstep(0.76, 0.80, uv.y)) * water_mask * (1.0 - all_streams * 0.72);
	if (basin_zone > 0.01) {
		float ripples = 0.0;
		ripples += splash_ripple(uv, vec2(0.272, 0.592), 0.0);
		ripples += splash_ripple(uv, vec2(0.378, 0.688), 1.7);
		ripples += splash_ripple(uv, vec2(0.622, 0.688), 3.1);
		ripples += splash_ripple(uv, vec2(0.728, 0.592), 4.8);
		ripples += splash_ripple(uv, vec2(0.358, 0.520), 2.3) * 0.55;
		ripples += splash_ripple(uv, vec2(0.642, 0.520), 5.4) * 0.55;
		ripples = clamp(ripples, 0.0, 1.0);

		float c1 = vnoise(uv * vec2(26.0, 40.0) + vec2(TIME * 0.55, TIME * 0.35));
		float c2 = vnoise(uv * vec2(34.0, 48.0) - vec2(TIME * 0.42, -TIME * 0.48));
		float caustics = smoothstep(0.54, 0.88, c1 * c2 * 1.9);

		// Subtle refractive micro-ripple on basin color + shimmering white foam rings & sunlit caustics!
		vec2 w_off = vec2(sin(uv.y * 45.0 + TIME * 3.0), cos(uv.x * 38.0 - TIME * 2.6)) * 0.0022;
		vec3 refract_col = texture(sprite_tex, uv + w_off).rgb;
		vec3 basin_col = mix(col, refract_col, 0.45 * basin_zone);
		basin_col = mix(basin_col, vec3(0.88, 0.98, 1.0), (ripples * 0.46 + caustics * 0.24) * basin_zone);
		col = basin_col;
	}

	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.25, water_mask);
	SPECULAR = mix(0.08, 0.48, water_mask);
	EMISSION = vec3(0.45, 0.78, 0.90) * (all_streams * 0.14 + basin_zone * 0.06);
}
