shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D tex_water : filter_linear_mipmap, repeat_enable;
uniform vec2 pond_center = vec2(-18.5, 13.5);
uniform float pond_rx = 7.8;
uniform float pond_rz = 6.2;

varying vec3 v_world_pos;

vec3 srgb_to_lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

float pond_norm(vec2 xz) {
	vec2 d = vec2((xz.x - pond_center.x) / max(0.1, pond_rx), (xz.y - pond_center.y) / max(0.1, pond_rz));
	float r = length(d);
	vec2 dir = d / max(0.001, r);
	float c3 = dir.x * (4.0 * dir.x * dir.x - 3.0);
	float s3 = dir.y * (3.0 - 4.0 * dir.y * dir.y);
	float wave = 1.0 + 0.06 * (s3 * 0.825 + c3 * 0.565) + 0.04 * (dir.x * dir.x - dir.y * dir.y);
	return r / max(0.2, wave);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Calm, gentle pond surface breath — zero rushing current!
	float r = length(v_world_pos.xz - pond_center);
	VERTEX.y += sin(r * 1.3 - TIME * 0.9) * 0.009 + cos(v_world_pos.x * 0.8 + v_world_pos.z * 0.7 + TIME * 0.65) * 0.006;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float nd = pond_norm(wp);
	float t = TIME;

	// Crisp hand-painted Studio Ghibli watercolor texture matching Sunmeadow River,
	// animated with ultra-gentle circular calm pond sway (ZERO directional river flow & ZERO procedural blotches!)
	vec2 base_uv = (wp - pond_center) * 0.095;
	vec2 sway1 = vec2(sin(t * 0.28 + base_uv.y * 3.2), cos(t * 0.24 + base_uv.x * 3.0)) * 0.016;
	vec2 sway2 = vec2(cos(t * 0.22 - base_uv.x * 2.6), sin(t * 0.26 - base_uv.y * 2.8)) * 0.012;

	vec2 uv1 = base_uv + sway1 + vec2(sin(t * 0.07) * 0.04, cos(t * 0.06) * 0.04);
	// Second layer rotated ~60 deg to break up any directional grain into natural isotropic calm pond water
	mat2 rot60 = mat2(vec2(0.50, -0.866), vec2(0.866, 0.50));
	vec2 uv2 = (rot60 * base_uv) * 1.18 + sway2 + vec2(0.37, 0.29);

	vec3 raw1 = texture(tex_water, uv1).rgb;
	vec3 raw2 = texture(tex_water, uv2).rgb;
	vec3 raw_blend = mix(raw1, raw2, 0.34);

	// Crisp painterly watercolor contrast matching river_water.gdshader
	vec3 contrasted = smoothstep(vec3(0.10), vec3(0.90), raw_blend);
	vec3 paint_lin = srgb_to_lin(contrasted);

	// Smooth linear-calibrated storybook depth: luminous sunlit turquoise shallows -> rich tranquil cerulean pond heart
	float center_deep = 1.0 - smoothstep(0.14, 0.90, nd);
	vec3 depth_mult = mix(vec3(0.24, 0.48, 0.54), vec3(0.08, 0.26, 0.44), center_deep);
	vec3 col = paint_lin * depth_mult;

	// Delicate hand-painted cream wave crests & calm sunlit water glints
	float luma = dot(raw_blend, vec3(0.30, 0.52, 0.18));
	float crest = smoothstep(0.75, 0.90, luma);
	float shimmer_wave = sin(wp.x * 1.5 - wp.y * 1.3 + t * 1.4) * cos(wp.x * 1.1 + wp.y * 1.7 - t * 1.1);
	float sun_twinkle = smoothstep(0.82, 0.96, luma * 0.76 + (shimmer_wave * 0.5 + 0.5) * 0.26);
	vec3 cream_lin = vec3(0.42, 0.55, 0.57);
	col = mix(col, cream_lin, clamp(crest * 0.42 + sun_twinkle * 0.32, 0.0, 0.64));

	// Gentle concentric shore-lap foam tucked neatly right along the grassy pond edge
	float shore_wobble = sin(wp.x * 2.2 + wp.y * 2.1 - t * 1.1) * 0.018 + (luma - 0.5) * 0.045;
	float shore_foam = smoothstep(0.86, 0.96, nd + shore_wobble) * (1.0 - smoothstep(0.99, 1.08, nd)) * 0.46;
	col = mix(col, cream_lin, shore_foam);

	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
