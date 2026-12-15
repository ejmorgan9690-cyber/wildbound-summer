shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_water : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow_color : source_color = vec3(0.28, 0.62, 0.68);
uniform vec3 deep_color : source_color = vec3(0.12, 0.38, 0.50);
uniform vec3 foam_color : source_color = vec3(0.88, 0.96, 0.98);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(v_world_pos.x * 0.9 + TIME * 1.8) * 0.022 + cos(v_world_pos.z * 1.1 + TIME * 1.4) * 0.018;
}

void fragment() {
	vec2 uv1 = v_world_pos.xz * 0.14 + vec2(TIME * 0.04, TIME * 0.01);
	vec2 uv2 = v_world_pos.xz * 0.21 + vec2(TIME * 0.025, -TIME * 0.015);

	vec3 w1 = texture(tex_water, uv1).rgb;
	vec3 w2 = texture(tex_water, uv2).rgb;
	vec3 tex = mix(w1, w2, 0.45);

	// Painterly storybook current streaks & sparkling water crests
	float current = sin(v_world_pos.x * 0.9 + sin(v_world_pos.z * 0.7) * 2.2 - TIME * 2.0) * 0.5 + 0.5;
	float sparkle = smoothstep(0.72, 0.94, (tex.r + tex.g) * 0.52 + current * 0.26);

	vec3 base_col = mix(deep_color, shallow_color, clamp(tex.g * 0.85 + 0.15, 0.0, 1.0));
	vec3 col = mix(base_col, foam_color, sparkle * 0.52);

	ALBEDO = col;
	ALPHA = 0.86;
	ROUGHNESS = 0.22;
	SPECULAR = 0.55;
}
