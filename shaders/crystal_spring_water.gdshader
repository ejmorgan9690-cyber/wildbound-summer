shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D tex_water : filter_linear_mipmap, repeat_enable;

varying vec3 v_world_pos;
varying vec2 v_river_uv;
varying float v_bank_t;

vec3 srgb_to_lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_river_uv = UV;
	v_bank_t = abs(UV.y - 0.5) * 2.0;
	VERTEX.y += sin(UV.x * 10.0 - TIME * 2.1) * 0.016 + cos(UV.y * 8.0 + TIME * 1.5) * 0.011;
}

void fragment() {
	// Luminous Concept C Geothermal Turquoise Mineral Crystal Springs!
	float sway1 = sin(v_river_uv.x * 5.2 - TIME * 1.15) * 0.024;
	float sway2 = cos(v_river_uv.x * 7.8 + v_river_uv.y * 4.4 - TIME * 1.55) * 0.015;

	vec2 uv_main = vec2(v_river_uv.x * 0.94 - TIME * 0.038, v_river_uv.y * 0.90 + sway1);
	vec2 uv_sub  = vec2(v_river_uv.x * 1.42 - TIME * 0.058 + 0.37, v_river_uv.y * 1.24 + sway2 + 0.24);

	vec3 raw1 = texture(tex_water, uv_main).rgb;
	vec3 raw2 = texture(tex_water, uv_sub).rgb;
	vec3 raw_blend = mix(raw1, raw2, 0.16);

	vec3 contrasted = smoothstep(vec3(0.08), vec3(0.92), raw_blend);
	vec3 paint_lin = srgb_to_lin(contrasted);

	// Rich Concept C Studio Ghibli turquoise mineral shallows -> deep emerald-cerulean spring core!
	float center_deep = 1.0 - smoothstep(0.08, 0.78, v_bank_t);
	vec3 depth_mult = mix(vec3(0.14, 0.54, 0.56), vec3(0.04, 0.31, 0.44), center_deep);
	vec3 col = paint_lin * depth_mult;

	float luma1 = dot(raw1, vec3(0.30, 0.52, 0.18));
	float crest = smoothstep(0.70, 0.88, luma1);
	float sun_twinkle = smoothstep(0.80, 0.95, luma1 * 0.74 + (sin(v_world_pos.x * 1.9 + v_world_pos.z * 2.2 - TIME * 2.8) * 0.5 + 0.5) * 0.28);
	vec3 aqua_foam = vec3(0.46, 0.78, 0.78);
	col = mix(col, aqua_foam, clamp(crest * 0.55 + sun_twinkle * 0.40, 0.0, 0.74));

	float bank_wobble = sin(v_river_uv.x * 15.0 - TIME * 2.2) * 0.026 + (luma1 - 0.5) * 0.07;
	float shore_foam = smoothstep(0.80, 0.92, v_bank_t + bank_wobble) * 0.56;
	col = mix(col, aqua_foam, shore_foam);

	ALBEDO = col;
	EMISSION = vec3(0.02, 0.09, 0.11) * (0.65 + 0.35 * sin(TIME * 1.4 + v_world_pos.x * 0.25));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
