shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D splat_map : filter_linear, repeat_disable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_cobble : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_bank : source_color, filter_linear_mipmap, repeat_enable;

uniform vec2 world_min = vec2(-48.0, -42.0);
uniform vec2 world_size = vec2(96.0, 80.0);

uniform sampler2D neighbor_splat_map : filter_linear, repeat_disable;
uniform int neighbor_side = 0; // 0=none, 1=east (x>seam), 2=west (x<seam), 3=south (z>seam)
uniform vec2 neighbor_world_min = vec2(-48.0, -42.0);
uniform vec2 neighbor_world_size = vec2(96.0, 80.0);
uniform vec2 neighbor_offset = vec2(0.0, 0.0);
uniform float neighbor_seam = 44.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 splat_uv = clamp((v_world_pos.xz - world_min) / world_size, vec2(0.014), vec2(0.986));
	vec4 splat = texture(splat_map, splat_uv);
	if (neighbor_side != 0) {
		float nb_blend = 0.0;
		if (neighbor_side == 1) {
			nb_blend = smoothstep(neighbor_seam - 2.2, neighbor_seam + 2.2, v_world_pos.x);
		} else if (neighbor_side == 2) {
			nb_blend = smoothstep(neighbor_seam + 2.2, neighbor_seam - 2.2, v_world_pos.x);
		} else if (neighbor_side == 3) {
			nb_blend = smoothstep(neighbor_seam - 1.6, neighbor_seam + 1.6, v_world_pos.z);
		}
		if (nb_blend > 0.001) {
			vec2 nb_xz = v_world_pos.xz - neighbor_offset;
			vec2 nb_uv = clamp((nb_xz - neighbor_world_min) / neighbor_world_size, vec2(0.014), vec2(0.986));
			vec4 nb_splat = texture(neighbor_splat_map, nb_uv);
			splat = mix(splat, nb_splat, nb_blend);
		}
	}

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

	// High-Detail Storybook Dirt Paths: layered earth grain + scattered warm river pebbles + grassy edge tufts!
	vec3 dirt_base = texture(tex_dirt, uv_dirt).rgb * vec3(1.02, 0.90, 0.70);
	vec3 dirt_fine = texture(tex_dirt, uv_dirt * 2.7 + vec2(0.31, 0.67)).rgb;
	float dirt_var = sin(v_world_pos.x * 0.48 + cos(v_world_pos.z * 0.42) * 1.6) * 0.07;
	vec3 c_dirt = mix(dirt_base, dirt_base * (0.86 + dirt_fine * 0.32), 0.55) * (1.0 + dirt_var);

	// Subtle earthy trail pebbles embedded naturally into the trodden dirt (warm muted stone tones, never polka dots!)
	vec2 peb_cell = floor(v_world_pos.xz * 2.1);
	vec2 peb_f = fract(v_world_pos.xz * 2.1) - vec2(0.5);
	float h1 = fract(sin(dot(peb_cell, vec2(127.1, 311.7))) * 43758.5453);
	float h2 = fract(sin(dot(peb_cell, vec2(269.5, 183.3))) * 43758.5453);
	vec2 peb_off = vec2(h1 - 0.5, h2 - 0.5) * 0.54;
	float peb_d = length((peb_f - peb_off) * vec2(1.0, 1.35));
	float peb_rad = 0.06 + 0.08 * fract(h1 * 17.3);
	float peb_mask = (1.0 - smoothstep(peb_rad * 0.55, peb_rad, peb_d)) * step(0.79, h2);
	vec3 peb_col = mix(vec3(0.32, 0.26, 0.19), vec3(0.48, 0.41, 0.31), fract(h1 * 9.1));
	float peb_rim = (1.0 - smoothstep(peb_rad * 0.85, peb_rad * 1.45, peb_d)) * step(0.79, h2);
	c_dirt = mix(c_dirt, c_dirt * 0.76, peb_rim * 0.35);
	c_dirt = mix(c_dirt, peb_col, peb_mask * 0.58);

	// Small organic grass & clover tufts peeking along the worn edges of dirt paths
	float edge_band = smoothstep(0.08, 0.42, splat.g) * (1.0 - smoothstep(0.46, 0.88, splat.g));
	float patch_noise = sin(v_world_pos.x * 2.1 + cos(v_world_pos.z * 2.4) * 1.8) * 0.5 + 0.5;
	float grass_specks = smoothstep(0.48, 0.78, patch_noise * (0.65 + dirt_fine.g * 0.6)) * edge_band;
	c_dirt = mix(c_dirt, c_grass * 0.92, grass_specks * 0.78);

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

	// Natural damp earth & muddy riverbank shoreline transition EVERYWHERE terrain dips into rivers/ponds!
	float bank_noise = sin(v_world_pos.x * 1.35 + cos(v_world_pos.z * 1.15) * 1.4) * 0.045
		+ cos(v_world_pos.x * 2.9 - v_world_pos.z * 2.4) * 0.025;
	float shore_y = v_world_pos.y + bank_noise;
	// Upper damp earth/dirt edge transitioning naturally out of grass right before the bank slope
	float damp_earth = smoothstep(0.08, -0.14, shore_y) * (1.0 - w_cobble * 0.85);
	vec3 c_river_earth = c_dirt * vec3(0.84, 0.74, 0.58);
	col = mix(col, c_river_earth, clamp(damp_earth * 0.88, 0.0, 0.92));
	// Darker wet mud rim right along the water's edge
	float wet_mud = smoothstep(-0.10, -0.44, shore_y) * (1.0 - w_cobble * 0.65);
	vec3 c_river_mud = dirt_base * vec3(0.48, 0.39, 0.30);
	col = mix(col, c_river_mud, clamp(wet_mud * 0.92, 0.0, 0.95));

	// Darken submerged riverbed naturally under the water plane
	float wet_dip = smoothstep(-0.42, -1.28, v_world_pos.y);
	col = mix(col, col * vec3(0.32, 0.48, 0.52), wet_dip * 0.80);

	ALBEDO = col;
	ROUGHNESS = mix(mix(0.92, 0.54, wet_mud * 0.75), 0.82, w_cobble);
	SPECULAR = mix(mix(0.08, 0.24, wet_mud * 0.70), 0.18, w_cobble);
}
