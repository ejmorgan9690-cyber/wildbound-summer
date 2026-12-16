shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_water : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow_color : source_color = vec3(0.18, 0.58, 0.66);
uniform vec3 deep_color : source_color = vec3(0.06, 0.30, 0.48);
uniform vec3 foam_color : source_color = vec3(0.92, 0.98, 1.00);

varying vec3 v_world_pos;
varying float v_bank_t;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_bank_t = abs(UV.y - 0.5) * 2.0;
	VERTEX.y += sin(v_world_pos.x * 1.05 + TIME * 2.1) * 0.025 + cos(v_world_pos.z * 1.25 - TIME * 1.6) * 0.018;
}

void fragment() {
	// Dual animated hand-painted current layers scrolling smoothly downstream
	vec2 uv1 = v_world_pos.xz * 0.24 + vec2(TIME * 0.075, sin(v_world_pos.x * 0.4 + TIME * 0.9) * 0.018);
	vec2 uv2 = v_world_pos.xz * 0.36 + vec2(TIME * 0.048, -TIME * 0.018);

	vec3 w1 = texture(tex_water, uv1).rgb;
	vec3 w2 = texture(tex_water, uv2).rgb;
	vec3 caustics = mix(w1, w2, 0.42);

	// Rich luminous storybook cerulean-teal river water with crisp animated caustics
	float center_deep = 1.0 - smoothstep(0.06, 0.56, v_bank_t);
	vec3 water_tint = mix(shallow_color, deep_color, center_deep * 0.72);
	float caustic_hi = smoothstep(0.56, 0.88, (caustics.r * 0.35 + caustics.g * 0.45 + caustics.b * 0.20));
	vec3 col = mix(caustics * vec3(0.56, 0.78, 0.92), water_tint * 1.15, 0.28);

	// Lively flowing whitewater current streaks & shimmering sunlight glints
	float streak_wave = sin(v_world_pos.x * 1.35 + sin(v_world_pos.z * 1.4) * 2.0 - TIME * 2.8) * 0.5 + 0.5;
	float shimmer = smoothstep(0.76, 0.95, caustic_hi * 0.72 + streak_wave * 0.34);
	col = mix(col, foam_color, clamp(caustic_hi * 0.24 + shimmer * 0.52, 0.0, 0.65));

	// Organic animated foam lapping gently against the mossy shoreline
	float bank_wave = sin(v_world_pos.x * 2.2 - TIME * 2.4) * 0.04 + (w1.r - 0.5) * 0.14;
	float shore_foam = smoothstep(0.55, 0.70, v_bank_t + bank_wave) * 0.48;
	col = mix(col, foam_color, shore_foam);

	ALBEDO = col;
	ALPHA = 0.92;
	ROUGHNESS = 0.82;
	SPECULAR = 0.10;
}
