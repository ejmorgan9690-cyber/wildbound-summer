shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Dedicated Subterranean Multi-Chamber Mine Cave Shader!
// Features:
//  - True triplanar carved cavern rock walls on all steep vertical surfaces (no vertical stretching, zero 2D cliff stickers!)
//  - Rich rocky packed subterranean mine floor with subtle worn rail-shaft dust paths
//  - Deep pitch-black cutaway rock ceiling cap above y > 4.2m (iconic HD-2D dungeon/cave look!)
//  - Warm sunlit outdoor sandstone transition spilling through the South Entrance Tunnel!

uniform sampler2D splat_map : filter_linear, repeat_disable;
uniform sampler2D tex_floor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_wall : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_trail : source_color, filter_linear_mipmap, repeat_enable;

uniform vec2 world_min = vec2(-44.0, -44.0);
uniform vec2 world_size = vec2(88.0, 88.0);

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 splat_uv = clamp((v_world_pos.xz - world_min) / world_size, vec2(0.006), vec2(0.994));
	vec4 splat = texture(splat_map, splat_uv);
	vec3 wn = normalize(v_world_normal);

	// 1. Subterranean Packed Mine Cavern Floor
	vec2 uv_fl = v_world_pos.xz * 0.16;
	vec3 fl_base = texture(tex_floor, uv_fl).rgb * vec3(0.76, 0.70, 0.66);
	vec3 fl_detail = texture(tex_floor, uv_fl * 2.3 + vec2(0.41, 0.27)).rgb;
	float fl_var = sin(v_world_pos.x * 0.24) * cos(v_world_pos.z * 0.22) * 0.09;
	vec3 c_floor = mix(fl_base, fl_base * (0.84 + fl_detail * 0.32), 0.45) * (1.0 + fl_var);

	// Slightly warmer trodden dust along main minecart shafts (splat.g) & sunlit sandstone at South Entrance (splat.b)!
	vec3 c_shaft = texture(tex_trail, v_world_pos.xz * 0.18).rgb * vec3(0.58, 0.48, 0.40);
	vec3 c_entry_sun = texture(tex_trail, v_world_pos.xz * 0.16).rgb * vec3(1.12, 0.96, 0.74);
	c_floor = mix(c_floor, c_shaft, clamp(splat.g * 0.65, 0.0, 0.65));
	c_floor = mix(c_floor, c_entry_sun, clamp(splat.b * 0.85, 0.0, 0.85));

	// 2. Triplanar Carved Subterranean Mine Rock Walls (horizontal strata stay crisp on EVERY wall angle!)
	float strata_w = sin(v_world_pos.x * 0.19 + v_world_pos.z * 0.17) * 0.22;
	vec2 uv_wz = vec2(v_world_pos.x * 0.16, -(v_world_pos.y + strata_w) * 0.20);
	vec2 uv_wx = vec2(v_world_pos.z * 0.16, -(v_world_pos.y + strata_w) * 0.20);
	vec3 rock_z = texture(tex_wall, uv_wz).rgb;
	vec3 rock_x = texture(tex_wall, uv_wx).rgb;
	float side_w = pow(abs(wn.x), 3.0) / max(0.0001, pow(abs(wn.x), 3.0) + pow(abs(wn.z), 3.0));
	vec3 c_wall = mix(rock_z, rock_x, side_w) * vec3(0.82, 0.74, 0.68);
	// Warm subtle daylight tint on the outer rock right beside the South Entrance Tunnel!
	c_wall = mix(c_wall, c_wall * vec3(1.38, 1.18, 0.92), clamp(splat.b * 0.75, 0.0, 0.75));
	// Deep grounded crevice AO right where cavern wall meets cavern floor
	float floor_ao = 1.0 - smoothstep(0.0, 0.95, v_world_pos.y);
	c_wall *= (1.0 - floor_ao * 0.34);

	float slope_amt = 1.0 - clamp(wn.y, 0.0, 1.0);
	float wall_mask = smoothstep(0.14, 0.36, slope_amt + sin(v_world_pos.x * 1.1 + v_world_pos.z * 1.3) * 0.03);
	vec3 col = mix(c_floor, c_wall, wall_mask);

	// 3. Cutaway Subterranean Ceiling Cap:
	// Tall background cavern walls fade smoothly to deep cavern darkness above y = 3.55m,
	// AND low foreground southern cutaway rims outside the walkable chamber (splat.r < 0.12) cleanly cap to pitch dark!
	float tall_cap = smoothstep(3.55, 4.95, v_world_pos.y);
	float low_rim_cap = smoothstep(0.32, 0.78, v_world_pos.y) * (1.0 - smoothstep(0.05, 0.35, splat.r)) * (1.0 - wall_mask * 0.75);
	float cap_dark = clamp(max(tall_cap, low_rim_cap), 0.0, 1.0);
	vec3 cap_col = vec3(0.035, 0.030, 0.038);
	col = mix(col, cap_col, cap_dark);

	// Slight floor darkening right against wall bases for rich cozy torchlit depth
	float base_ao = smoothstep(0.15, 0.85, v_world_pos.y) * (1.0 - wall_mask) * 0.22;
	col *= (1.0 - base_ao);

	ALBEDO = col;
	// Cutaway dark rock ceiling cap is flat matte dark; damp cavern rock & floor catch warm flickering torchlight!
	ROUGHNESS = mix(mix(0.88, 0.78, wall_mask), 1.0, cap_dark);
	SPECULAR = mix(mix(0.14, 0.22, wall_mask), 0.0, cap_dark);
}
