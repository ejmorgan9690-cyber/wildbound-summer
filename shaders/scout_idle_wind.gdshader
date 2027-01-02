shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Living HD-2D Idle Shader for Cloaked Syndicate Scouts:
// - Boots stay 100% planted on the ground
// - Subtle natural breathing rise/fall across shoulders & hood
// - Outer dark cloak panels ripple & billow gently in the Highland breeze!

uniform sampler2D sprite_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sprite_tint : source_color = vec3(1.0, 0.96, 0.89);
uniform float phase_offset = 0.0;
uniform float flip_x = 0.0;

varying float v_cloak_wave;

void vertex() {
	vec2 u_raw = UV;
	vec2 u = vec2(mix(u_raw.x, 1.0 - u_raw.x, flip_x), u_raw.y);
	float t = TIME + phase_offset;

	// 1. Subtle natural breathing (boots at u.y > 0.86 stay 100% grounded!)
	float ground_pin = smoothstep(0.92, 0.62, u.y);
	float breath = sin(t * 2.35) * 0.014 * ground_pin * smoothstep(0.02, 0.28, u.y);
	// Slight alert weight-shift sway in upper body
	float sway = sin(t * 1.18 + 0.7) * 0.010 * smoothstep(0.86, 0.25, u.y);

	// 2. Cloak flanks billowing naturally in the wind (strictly outer left/right cloak panels, never boots or face!)
	float flank = smoothstep(0.18, 0.30, abs(u.x - 0.5));
	float cloak_v = smoothstep(0.24, 0.44, u.y) * smoothstep(0.89, 0.76, u.y);
	float cloak_w = flank * cloak_v;
	float gust = 0.72 + 0.28 * sin(t * 1.05 + phase_offset * 1.4);
	float wave = (sin(t * 3.5 - u.y * 7.2 + u.x * 3.5) + sin(t * 5.8 - u.y * 11.0) * 0.35) * gust;

	VERTEX.y += breath;
	VERTEX.x += sway + wave * 0.042 * cloak_w;
	VERTEX.z += wave * 0.068 * cloak_w;

	v_cloak_wave = wave * cloak_w;
}

vec3 srgb2lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec2 u_raw = UV;
	vec2 u = vec2(mix(u_raw.x, 1.0 - u_raw.x, flip_x), u_raw.y);
	vec4 tex = texture(sprite_tex, u, -0.65);
	if (tex.a < 0.55) {
		discard;
	}
	vec3 srgb = tex.rgb;
	// Subtle fold shading across the wind-rippled cloak hem
	float fold_sh = 1.0 + clamp(v_cloak_wave * 0.12, -0.10, 0.12);
	ALBEDO = srgb2lin(srgb) * sprite_tint * fold_sh;
	ROUGHNESS = 0.86;
	SPECULAR = 0.06;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.55;
}
