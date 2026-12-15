shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D splat_map : filter_linear, repeat_disable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_cobble : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_bank : source_color, filter_linear_mipmap, repeat_enable;

uniform vec2 world_min = vec2(-48.0, -42.0);
uniform vec2 world_size = vec2(96.0, 80.0);

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 splat_uv = clamp((v_world_pos.xz - world_min) / world_size, vec2(0.001), vec2(0.999));
	vec4 splat = texture(splat_map, splat_uv);

	vec2 uv_grass = v_world_pos.xz * 0.13;
	vec2 uv_cobble = v_world_pos.xz * 0.24;
	vec2 uv_dirt = v_world_pos.xz * 0.16;
	vec2 uv_bank = v_world_pos.xz * 0.20;

	// Rich, grounded Concept 1 storybook palette (warm sunlit greens, never neon or washed out!)
	vec3 c_grass = texture(tex_grass, uv_grass).rgb * vec3(0.76, 0.84, 0.66);
	float meadow_var = sin(v_world_pos.x * 0.11) * cos(v_world_pos.z * 0.13) * 0.08
		+ sin((v_world_pos.x + v_world_pos.z) * 0.05) * 0.05;
	c_grass *= (1.0 + meadow_var);
	// Warm golden-olive sunlit hillside gradient
	float hill_warm = smoothstep(0.6, 5.8, v_world_pos.y);
	c_grass = mix(c_grass, c_grass * vec3(1.10, 1.04, 0.82), hill_warm * 0.55);

	vec3 c_cobble = texture(tex_cobble, uv_cobble).rgb * vec3(0.84, 0.80, 0.72);
	vec3 c_dirt = texture(tex_dirt, uv_dirt).rgb * vec3(1.04, 0.92, 0.72);
	vec3 c_bank = texture(tex_bank, uv_bank).rgb * vec3(0.64, 0.70, 0.56);
	// Rich dark plowed farmland soil with horizontal furrow ridges (stored in splat.a < 0.9)
	float furrow = sin(v_world_pos.z * 4.5) * 0.16;
	vec3 c_soil = texture(tex_dirt, uv_dirt * 1.4).rgb * vec3(0.46, 0.32, 0.20) * (0.94 + furrow);

	float w_cobble = splat.r;
	float w_dirt = splat.g;
	float w_bank = splat.b;
	float w_soil = 1.0 - splat.a;

	vec3 col = c_grass;
	col = mix(col, c_bank, clamp(w_bank, 0.0, 1.0));
	col = mix(col, c_dirt, clamp(w_dirt, 0.0, 1.0));
	col = mix(col, c_soil, clamp(w_soil, 0.0, 1.0));

	// Subtle dark mossy rim where cobblestone meets grass/dirt
	float cobble_rim = smoothstep(0.08, 0.45, w_cobble) * (1.0 - smoothstep(0.55, 0.92, w_cobble));
	col = mix(col, col * vec3(0.60, 0.58, 0.50), cobble_rim * 0.52);
	col = mix(col, c_cobble, clamp(w_cobble, 0.0, 1.0));

	// Darken submerged riverbed naturally under the water plane
	float wet_dip = smoothstep(-0.30, -1.30, v_world_pos.y);
	col = mix(col, col * vec3(0.28, 0.44, 0.48), wet_dip * 0.82);

	ALBEDO = col;
	ROUGHNESS = mix(0.92, 0.82, w_cobble);
	SPECULAR = mix(0.08, 0.18, w_cobble);
}
