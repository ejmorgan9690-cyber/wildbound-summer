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
	VERTEX.y += sin(UV.x * 9.0 - TIME * 1.8) * 0.015 + cos(UV.y * 7.5 + TIME * 1.3) * 0.010;
}

void fragment() {
	// Curve-following hand-painted Studio Ghibli watercolor flow along the meandering Sunmeadow River!
	float sway1 = sin(v_river_uv.x * 4.8 - TIME * 1.05) * 0.022;
	float sway2 = cos(v_river_uv.x * 7.2 + v_river_uv.y * 4.0 - TIME * 1.45) * 0.014;

	vec2 uv_main = vec2(v_river_uv.x * 0.92 - TIME * 0.032, v_river_uv.y * 0.88 + sway1);
	vec2 uv_sub  = vec2(v_river_uv.x * 1.38 - TIME * 0.052 + 0.37, v_river_uv.y * 1.22 + sway2 + 0.24);

	vec3 raw1 = texture(tex_water, uv_main).rgb;
	vec3 raw2 = texture(tex_water, uv_sub).rgb;
	vec3 raw_blend = mix(raw1, raw2, 0.14);

	// Enhance painterly watercolor contrast so dark blue swirls, strokes & river pebbles stand out crisply!
	vec3 contrasted = smoothstep(vec3(0.10), vec3(0.90), raw_blend);
	vec3 paint_lin = srgb_to_lin(contrasted);

	// True linear-calibrated Studio Ghibli watercolor depth: luminous turquoise shallows -> deep cerulean channel!
	float center_deep = 1.0 - smoothstep(0.08, 0.78, v_bank_t);
	vec3 depth_mult = mix(vec3(0.24, 0.46, 0.54), vec3(0.08, 0.26, 0.44), center_deep);
	vec3 col = paint_lin * depth_mult;

	// Crisp hand-painted cream ripple lines strictly on the brightest painted wave crests
	float luma1 = dot(raw1, vec3(0.30, 0.52, 0.18));
	float crest = smoothstep(0.74, 0.89, luma1);
	float sun_twinkle = smoothstep(0.84, 0.96, luma1 * 0.74 + (sin(v_world_pos.x * 1.8 + v_world_pos.z * 2.1 - TIME * 2.5) * 0.5 + 0.5) * 0.28);
	vec3 cream_lin = vec3(0.42, 0.54, 0.56);
	col = mix(col, cream_lin, clamp(crest * 0.55 + sun_twinkle * 0.38, 0.0, 0.74));

	// Delicate animated shoreline foam tucked strictly along both grassy riverbanks
	float bank_wobble = sin(v_river_uv.x * 14.0 - TIME * 2.0) * 0.025 + (luma1 - 0.5) * 0.07;
	float shore_foam = smoothstep(0.82, 0.93, v_bank_t + bank_wobble) * 0.52;
	col = mix(col, cream_lin, shore_foam);

	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
