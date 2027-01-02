shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Dedicated Hand-Painted Storybook Terracotta Canyon Terrain Shader for Route 5: Sunstone Ridge!
// Features:
//  - True triplanar horizontal-strata Terracotta Sandstone Cliff Rock on all steep slopes (zero vertical stretching!)
//  - Sunlit Golden-Olive Highland Grass on plateaus & mesas
//  - Warm Terracotta Red-Earth Canyon Trails + Flagstone / Cobble plaza accents
//  - Deep shaded Gorge Riverbed & wet cliff waterlines + seamless West transition into Verdant Highlands

uniform sampler2D splat_map : filter_linear, repeat_disable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_cobble : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_cliff : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_meadow_west : source_color, filter_linear_mipmap, repeat_enable;

uniform vec2 world_min = vec2(-48.0, -48.0);
uniform vec2 world_size = vec2(96.0, 96.0);
uniform float water_level_y = -3.15;

uniform sampler2D neighbor_splat_map : filter_linear, repeat_disable;
uniform int neighbor_side = 0; // 0=none, 1=east, 2=west, 3=south
uniform vec2 neighbor_world_min = vec2(-48.0, -48.0);
uniform vec2 neighbor_world_size = vec2(96.0, 96.0);
uniform vec2 neighbor_offset = vec2(0.0, 0.0);
uniform float neighbor_seam = -42.5;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 splat_uv = clamp((v_world_pos.xz - world_min) / world_size, vec2(0.008), vec2(0.992));
	vec4 splat = texture(splat_map, splat_uv);

	float west_zone_blend = 0.0;
	if (neighbor_side == 2) {
		west_zone_blend = smoothstep(neighbor_seam + 5.5, neighbor_seam - 2.5, v_world_pos.x);
		float nb_blend = smoothstep(neighbor_seam + 2.2, neighbor_seam - 2.2, v_world_pos.x);
		if (nb_blend > 0.001) {
			vec2 nb_xz = v_world_pos.xz - neighbor_offset;
			vec2 nb_uv = clamp((nb_xz - neighbor_world_min) / neighbor_world_size, vec2(0.008), vec2(0.992));
			vec4 nb_splat = texture(neighbor_splat_map, nb_uv);
			splat = mix(splat, nb_splat, nb_blend);
		}
	}

	vec3 wn = normalize(v_world_normal);

	// 1. Warm Sunlit Golden-Olive Highland Grass (distinct sunlit canyon atmosphere!)
	vec2 uv_grass = v_world_pos.xz * 0.125;
	vec3 c_gold_grass = texture(tex_grass, uv_grass).rgb * vec3(1.02, 0.98, 0.84);
	// Subtle broad painterly color variation across mesas (warm sunlit gold vs sage olive)
	float macro_var = sin(v_world_pos.x * 0.075 + 0.6) * cos(v_world_pos.z * 0.085 - 0.3) * 0.10
		+ sin((v_world_pos.x - v_world_pos.z) * 0.045) * 0.06;
	c_gold_grass *= (1.0 + macro_var);
	// Higher sunlit plateaus (Sunstone Cairn) glow subtly warmer golden-amber!
	float elev_warm = smoothstep(1.2, 5.8, v_world_pos.y);
	c_gold_grass = mix(c_gold_grass, c_gold_grass * vec3(1.10, 1.04, 0.86), elev_warm * 0.45);
	// Smoothly blend West trailhead border back into Verdant Highlands meadow green
	vec3 c_west_meadow = texture(tex_meadow_west, v_world_pos.xz * 0.13).rgb * vec3(0.76, 0.84, 0.66);
	vec3 c_grass = mix(c_gold_grass, c_west_meadow, west_zone_blend * 0.82);

	// 2. Warm Terracotta Red-Earth Canyon Trails (concept-art ochre/terracotta roads!)
	vec2 uv_dirt = v_world_pos.xz * 0.15;
	vec3 dirt_base = texture(tex_dirt, uv_dirt).rgb * vec3(1.02, 0.92, 0.80);
	vec3 dirt_fine = texture(tex_dirt, uv_dirt * 2.4 + vec2(0.37, 0.61)).rgb;
	float dirt_var = sin(v_world_pos.x * 0.36 + cos(v_world_pos.z * 0.32) * 1.4) * 0.07;
	vec3 c_dirt = mix(dirt_base, dirt_base * (0.88 + dirt_fine * 0.28), 0.48) * (1.0 + dirt_var);
	// Organic highland grass flecks encroaching softly on road edges
	float road_edge = smoothstep(0.08, 0.40, splat.g) * (1.0 - smoothstep(0.46, 0.88, splat.g));
	float tuft_n = sin(v_world_pos.x * 2.2 + cos(v_world_pos.z * 2.5) * 1.7) * 0.5 + 0.5;
	c_dirt = mix(c_dirt, c_grass * 0.92, smoothstep(0.50, 0.80, tuft_n) * road_edge * 0.72);

	// 3. Sunlit Sandstone Cobble / Flagstone (around Smelter Furnace & Sunstone Cairn plaza)
	vec3 c_cobble = texture(tex_cobble, v_world_pos.xz * 0.23).rgb * vec3(0.98, 0.88, 0.72);

	// 4. Flat-surface splat blend
	float w_cobble = clamp(splat.r, 0.0, 1.0);
	float w_dirt = clamp(splat.g, 0.0, 1.0);
	float w_rock_flat = clamp(splat.b, 0.0, 1.0); // Exposed flat sandstone ledges / cairn rock

	vec3 c_flat_rock = texture(tex_cliff, v_world_pos.xz * 0.14).rgb * vec3(0.96, 0.86, 0.74);
	vec3 flat_col = c_grass;
	flat_col = mix(flat_col, c_flat_rock, w_rock_flat * 0.88);
	flat_col = mix(flat_col, c_dirt, w_dirt);
	float cobble_rim = smoothstep(0.08, 0.44, w_cobble) * (1.0 - smoothstep(0.56, 0.92, w_cobble));
	flat_col = mix(flat_col, flat_col * vec3(0.68, 0.60, 0.50), cobble_rim * 0.42);
	flat_col = mix(flat_col, c_cobble, w_cobble);

	// 5. TRUE TRIPLANAR HORIZONTAL-STRATA TERRACOTTA CANYON CLIFF ROCK!
	// Projects rock seamlessly onto all vertical/steep faces using world Y as V so sandstone layers stay horizontal!
	float strata_warp = sin(v_world_pos.x * 0.14 + v_world_pos.z * 0.12) * 0.28;
	vec2 uv_cliff_z = vec2(v_world_pos.x * 0.135, -(v_world_pos.y + strata_warp) * 0.175);
	vec2 uv_cliff_x = vec2(v_world_pos.z * 0.135, -(v_world_pos.y + strata_warp) * 0.175);
	vec3 rock_z = texture(tex_cliff, uv_cliff_z).rgb;
	vec3 rock_x = texture(tex_cliff, uv_cliff_x).rgb;
	float side_w = pow(abs(wn.x), 3.0) / max(0.0001, pow(abs(wn.x), 3.0) + pow(abs(wn.z), 3.0));
	vec3 c_cliff = mix(rock_z, rock_x, side_w);

	// Rich sunlit sandstone depth: warmer burnt-terracotta on sunlit faces, deeper cool umber-sienna in canyon recesses!
	float strata_band = sin((v_world_pos.y + strata_warp) * 2.6) * 0.08 + cos((v_world_pos.y - strata_warp) * 5.2) * 0.04;
	c_cliff *= (1.02 + strata_band);
	// Gorge depth ambient occlusion: cliff walls deepen dramatically down inside the canyon chasm!
	float gorge_ao = smoothstep(1.6, -3.4, v_world_pos.y);
	c_cliff = mix(c_cliff, c_cliff * vec3(0.62, 0.52, 0.46), gorge_ao * 0.65);

	// Steepness mask: crisp transition from grassy mesa top into exposed terracotta cliff face!
	float slope_amt = 1.0 - clamp(wn.y, 0.0, 1.0);
	float rim_noise = sin(v_world_pos.x * 1.4 + v_world_pos.z * 1.1) * 0.022;
	// Keep walkable dirt roads slightly more forgiving so gentle ramps stay red-earth instead of rock
	float rock_lo = mix(0.095, 0.21, w_dirt * 0.85);
	float rock_hi = mix(0.24,  0.38, w_dirt * 0.85);
	float cliff_mask = smoothstep(rock_lo, rock_hi, slope_amt + rim_noise);

	// Subtle dark crevice shadow line right under the grassy cliff overhang lip (signature storybook look!)
	float lip_shadow = smoothstep(0.06, 0.20, slope_amt) * (1.0 - smoothstep(0.20, 0.36, slope_amt)) * (1.0 - w_dirt * 0.8);
	vec3 col = mix(flat_col, c_cliff, cliff_mask);
	col = mix(col, col * vec3(0.68, 0.58, 0.48), lip_shadow * 0.48);

	// 6. Canyon Gorge Waterline & Submerged Riverbed Shading (around y = water_level_y = -3.15)
	float w_noise = sin(v_world_pos.x * 1.3 + cos(v_world_pos.z * 1.2) * 1.3) * 0.08;
	float rel_w = (v_world_pos.y + w_noise) - water_level_y;
	// Damp darker rock & canyon pebbles right along the gorge water edge
	float wet_band = smoothstep(0.55, -0.05, rel_w);
	col = mix(col, col * vec3(0.56, 0.50, 0.45), wet_band * 0.72);
	// Deep cerulean-slate submerged canyon riverbed
	float sub_dip = smoothstep(-0.02, -0.95, rel_w);
	col = mix(col, col * vec3(0.24, 0.44, 0.52), sub_dip * 0.85);

	ALBEDO = col;
	ROUGHNESS = mix(mix(0.92, 0.86, cliff_mask), 0.42, wet_band * 0.75);
	SPECULAR = mix(mix(0.08, 0.14, cliff_mask), 0.28, wet_band * 0.70);
}
