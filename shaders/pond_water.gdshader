shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform vec2 pond_center = vec2(-18.5, 13.5);
uniform float pond_rx = 7.8;
uniform float pond_rz = 6.2;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.02 + vec2(7.3, 4.1);
		a *= 0.5;
	}
	return v;
}

float pond_norm(vec2 xz) {
	vec2 d = vec2((xz.x - pond_center.x) / max(0.1, pond_rx), (xz.y - pond_center.y) / max(0.1, pond_rz));
	float r = length(d);
	vec2 dir = d / max(0.001, r);
	// Smooth branch-cut-free directional modulation (zero atan discontinuity!)
	float c3 = dir.x * (4.0 * dir.x * dir.x - 3.0);
	float s3 = dir.y * (3.0 - 4.0 * dir.y * dir.y);
	float wave = 1.0 + 0.06 * (s3 * 0.825 + c3 * 0.565) + 0.04 * (dir.x * dir.x - dir.y * dir.y);
	return r / max(0.2, wave);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Ultra-gentle breathing pond surface — calm still woodland water (zero rushing current!)
	float r = length(v_world_pos.xz - pond_center);
	VERTEX.y += sin(r * 1.4 - TIME * 0.85) * 0.008 + cos(v_world_pos.x * 0.9 + v_world_pos.z * 0.8 + TIME * 0.65) * 0.006;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float nd = pond_norm(wp);
	float t = TIME;

	// Soft isotropic slow-breathing pond caustics (two counter-drifting organic noise fields — NO directional river streaks!)
	vec2 p1 = wp * 0.36 + vec2(sin(t * 0.14) * 0.35, cos(t * 0.11) * 0.30);
	vec2 p2 = wp * 0.54 + vec2(-cos(t * 0.12) * 0.28, sin(t * 0.15) * 0.32);
	float n1 = fbm(p1);
	float n2 = fbm(p2 + vec2(n1 * 0.75, -n1 * 0.65));
	float caustic_cell = abs(n1 - n2);
	float caustic_web = 1.0 - smoothstep(0.03, 0.20, caustic_cell);

	// Richer storybook pond depth: clear mossy-emerald shallows -> serene sapphire-teal mid -> deep tranquil woodland blue center
	float depth_t = clamp(1.0 - smoothstep(0.08, 0.96, nd), 0.0, 1.0);
	vec3 shallow_col = vec3(0.09, 0.30, 0.30);   // Translucent sunlit mossy-jade shallows
	vec3 mid_col     = vec3(0.05, 0.23, 0.38);   // Serene storybook cerulean pond
	vec3 deep_col    = vec3(0.025, 0.12, 0.25);  // Deep calm woodland blue heart
	vec3 base_col = mix(shallow_col, mid_col, smoothstep(0.0, 0.52, depth_t));
	base_col = mix(base_col, deep_col, smoothstep(0.45, 1.0, depth_t));

	// Subtle dappled sky & canopy watercolor mottling across the still pond
	float sky_mottle = smoothstep(0.32, 0.74, n1 * 0.58 + n2 * 0.42);
	vec3 sky_tint = vec3(0.11, 0.33, 0.46);
	vec3 col = mix(base_col, sky_tint, sky_mottle * 0.32);

	// Delicate slow sunlit caustic lace & soft breathing shoreline ripple bands
	vec3 gleam_col = vec3(0.38, 0.58, 0.62);
	col = mix(col, gleam_col, caustic_web * (0.16 + 0.14 * (1.0 - depth_t)));

	float ring_wave = sin(nd * 19.0 - t * 0.78 + n1 * 3.8) * 0.5 + 0.5;
	float subtle_ring = smoothstep(0.84, 0.97, ring_wave) * smoothstep(0.42, 0.95, nd) * (1.0 - smoothstep(0.95, 1.06, nd));
	col = mix(col, gleam_col, subtle_ring * 0.30);

	// Tiny scattered calm sun sparkles dancing slowly on the still water
	float sp_n = vnoise(wp * 2.2 + vec2(t * 0.22, -t * 0.18)) * vnoise(wp * 3.1 - vec2(t * 0.16, t * 0.21));
	float sparkle = smoothstep(0.55, 0.74, sp_n) * (1.0 - smoothstep(0.82, 1.02, nd));
	col = mix(col, vec3(0.68, 0.80, 0.78), sparkle * 0.46);

	// Soft mossy shoreline transition right where pond meets the grassy bank
	float shore_wob = (n1 - 0.5) * 0.07;
	float shore_edge = smoothstep(0.87, 0.98, nd + shore_wob) * (1.0 - smoothstep(1.00, 1.12, nd));
	col = mix(col, vec3(0.30, 0.44, 0.36), shore_edge * 0.42);

	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
