shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D banner_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint_color : source_color = vec4(1.0, 0.97, 0.92, 1.0);
uniform float wind_speed : hint_range(0.5, 8.0) = 3.2;
uniform float wind_strength : hint_range(0.0, 0.35) = 0.14;
uniform float phase_offset = 0.0;
uniform float flip_x = 0.0;

varying float v_wave_shade;

float compute_cloth_weight(vec2 u) {
	// Pin crossbar and vertical wooden pole completely rigid; only the hanging crimson cloth billows!
	float v_bar = mix(0.24, 0.11, clamp(u.x / 0.72, 0.0, 1.0));
	float hang = smoothstep(0.02, 0.36, u.y - v_bar);
	float cloth_region = clamp(
		smoothstep(0.43, 0.50, u.x) + (1.0 - smoothstep(0.35, 0.44, u.y)) * smoothstep(0.16, 0.25, u.x),
		0.0, 1.0
	);
	return hang * cloth_region;
}

void vertex() {
	vec2 u_raw = UV;
	vec2 u = vec2(mix(u_raw.x, 1.0 - u_raw.x, flip_x), u_raw.y);
	float w = compute_cloth_weight(u);

	float t = TIME * wind_speed + phase_offset;
	float gust = 0.72 + 0.28 * sin(TIME * 1.15 + phase_offset * 1.7);
	float travel = u.x * 7.5 + u.y * 5.2;
	float wave1 = sin(t - travel);
	float wave2 = sin(t * 1.85 - travel * 1.65 + 1.1) * 0.42;
	float ripple = (wave1 + wave2) * gust;

	float flip_sign = mix(1.0, -1.0, flip_x);
	// Out-of-plane billow + gentle lateral/vertical wind tug on the tattered tips!
	VERTEX.z += ripple * wind_strength * w;
	VERTEX.x += (0.35 + ripple * 0.55) * wind_strength * 0.42 * w * flip_sign;
	VERTEX.y += cos(t - travel) * wind_strength * 0.20 * w * gust;

	v_wave_shade = ripple * w;
}

void fragment() {
	vec2 u_raw = UV;
	vec2 u = vec2(mix(u_raw.x, 1.0 - u_raw.x, flip_x), u_raw.y);
	vec4 tex = texture(banner_tex, u);
	if (tex.a < 0.38) {
		discard;
	}
	float fold_light = 1.0 + clamp(v_wave_shade * 0.14, -0.14, 0.16);
	ALBEDO = tex.rgb * tint_color.rgb * fold_light;
	ROUGHNESS = 0.86;
	SPECULAR = 0.15;
}
