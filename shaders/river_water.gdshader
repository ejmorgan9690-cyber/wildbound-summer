shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_water : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 shallow_color : source_color = vec3(0.24, 0.60, 0.66);
uniform vec3 deep_color : source_color = vec3(0.08, 0.34, 0.50);
uniform vec3 foam_color : source_color = vec3(0.86, 0.96, 0.98);

varying vec3 v_world_pos;
varying float v_bank_t;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_bank_t = abs(UV.y - 0.5) * 2.0;
	VERTEX.y += sin(v_world_pos.x * 0.85 + TIME * 1.6) * 0.02 + cos(v_world_pos.z * 1.05 + TIME * 1.3) * 0.016;
}

void fragment() {
	vec2 uv1 = v_world_pos.xz * 0.22 + vec2(TIME * 0.035, TIME * 0.008);
	vec2 uv2 = v_world_pos.xz * 0.31 + vec2(TIME * 0.020, -TIME * 0.012);

	vec3 w1 = texture(tex_water, uv1).rgb;
	vec3 w2 = texture(tex_water, uv2).rgb;
	// Showcase the hand-painted storybook river pebbles & shimmering caustics directly!
	vec3 col = mix(w1, w2, 0.36);

	// Match the rich sunlit cerulean-teal tone of the Market Fountain (preventing bright directional sun washout!)
	float center_deep = 1.0 - smoothstep(0.05, 0.52, v_bank_t);
	col *= mix(vec3(0.68, 0.84, 0.92), vec3(0.46, 0.72, 0.88), center_deep * 0.65);

	// Delicate organic shoreline foam right along the mossy banks
	float bank_foam = smoothstep(0.56, 0.70, v_bank_t + (w1.r - 0.5) * 0.14) * 0.34;
	col = mix(col, foam_color, bank_foam);

	ALBEDO = col;
	ALPHA = 0.92;
	ROUGHNESS = 0.85;
	SPECULAR = 0.08;
}
