shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Hand-Drawn Lv.99 Skill Mastery Cape Shader:
// - Exact Contrast-Adaptive Sharpening + Forward+ lighting match with crisp_character_3d.gdshader
// - Smooth vertex cloth sway: shoulders/collar pinned (UV.y < 0.16), full ground-grazing hem ripples & billows when walking!
// - Subtle golden sheen glint when Trimmed (2+ Lv.99 skills)

uniform sampler2D cape_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sprite_tint : source_color = vec3(1.0, 0.96, 0.89);
uniform float sharpen_strength = 0.58;
uniform float mip_bias = -0.65;

uniform float walk_amt = 0.0;        // 0.0 idle -> 1.0 full walk/run stride
uniform float sway_phase = 0.0;      // Continuous phase driven by hero stride + breeze
uniform float trail_x = 0.0;         // Horizontal trailing flare (-1..+1 when moving East/West)
uniform float trail_z = 0.0;         // Depth trailing billow (+Z flares out away from boots)
uniform float is_trimmed = 0.0;      // 1.0 at 2+ Lv.99 skills -> subtle gilded border shimmer
uniform float flip_x = 0.0;          // 1.0 mirrors UVs horizontally (clean Left/Right side profile!)
uniform float sway_scale = 1.0;      // 0.0 pins front collar mantle rigid; 1.0 full flowing cloak!
uniform float v_cut_back = 1.0;      // Optional upper-mantle UV.y cutoff at back edge (1.0 = full cape)
uniform float v_cut_front = 1.0;     // Optional upper-mantle UV.y cutoff at front clasp edge (1.0 = full cape)
uniform float shoulder_lift_l = 0.0; // Lifts unflipped left shoulder (uv_s.x < 0.44) UP with raised arm!
uniform float shoulder_lift_r = 0.0; // Lifts unflipped right shoulder / front hem (uv_s.x > 0.56) UP!

varying float v_fold_shade;

vec3 srgb2lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	// QuadMesh UV.y = 0 at top collar, 1 at bottom hem
	float w = pow(smoothstep(0.14, 1.0, UV.y), 1.55) * sway_scale;
	float edge_w = abs(UV.x - 0.5) * 2.0; // Outer vertical edges flutter slightly more than center spine

	// Gentle living breeze while idle + natural rhythmic stride sway & trailing flare while walking!
	float breeze_x = sin(TIME * 1.85 + UV.y * 2.6 + UV.x * 1.4) * 0.022;
	float breeze_z = cos(TIME * 1.55 + UV.y * 3.1) * 0.018;

	float stride_x = sin(sway_phase + UV.y * 3.4) * (0.068 * walk_amt);
	float stride_z = sin(sway_phase * 1.35 + UV.y * 4.2 + UV.x * 2.2) * (0.055 * walk_amt);
	float edge_flutter = sin(sway_phase * 1.8 + UV.y * 5.0 + UV.x * 4.5) * (0.024 * (0.35 + walk_amt * 0.65)) * edge_w;

	// Trailing inertia pulls the lower hem behind the hero's boots during movement
	float dx = (breeze_x + stride_x + trail_x * 0.14 * walk_amt) * w;
	float dz = (breeze_z + stride_z + edge_flutter + trail_z * 0.16 * walk_amt) * w;
	// Subtle upward lift when billowing outward so cloth length stays physically realistic
	float dy = (abs(dz) * 0.16 + abs(trail_x) * 0.04 * walk_amt) * w;

	VERTEX.x += dx;
	VERTEX.y += dy;
	VERTEX.z += dz;

	// Dynamic fabric shoulder-lift when hero raises/extends an arm (neck clasp stays pinned; outer pauldron rides up naturally over upper arm!)
	float u_s = flip_x > 0.5 ? (1.0 - UV.x) : UV.x;
	if (sway_scale < 0.5) {
		// Front shoulder collar quad: lift outer pauldron smoothly pivoting from the neck!
		float wl = pow(clamp((0.44 - u_s) / 0.44, 0.0, 1.0), 1.25) * (1.0 - smoothstep(0.68, 1.0, UV.y) * 0.22);
		float wr = pow(clamp((u_s - 0.56) / 0.44, 0.0, 1.0), 1.25) * (1.0 - smoothstep(0.68, 1.0, UV.y) * 0.22);
		VERTEX.y += (wl * shoulder_lift_l + wr * shoulder_lift_r) * 0.175;
		VERTEX.x += (wl * shoulder_lift_l * (flip_x > 0.5 ? -0.022 : 0.022)) + (wr * shoulder_lift_r * (flip_x > 0.5 ? 0.022 : -0.022));
	} else {
		// Full cloak mesh (back view or side profile): lift outer shoulder pauldron cleanly while keeping collar & lower hem grounded!
		float wl = pow(clamp((0.42 - u_s) / 0.42, 0.0, 1.0), 1.35) * (1.0 - smoothstep(0.18, 0.46, UV.y));
		float wr = pow(clamp((u_s - 0.58) / 0.42, 0.0, 1.0), 1.35) * (1.0 - smoothstep(0.18, 0.46, UV.y));
		VERTEX.y += (wl * shoulder_lift_l + wr * shoulder_lift_r) * 0.145;
	}

	// Pass soft cloth ripple shading into fragment so moving folds catch light naturally
	v_fold_shade = clamp(1.0 + (stride_z + edge_flutter) * 2.1 * w, 0.88, 1.12);
}

void fragment() {
	vec2 uv_s = vec2(flip_x > 0.5 ? (1.0 - UV.x) : UV.x, UV.y);
	float v_lim = mix(v_cut_back, v_cut_front, uv_s.x);
	if (uv_s.y > v_lim) {
		discard;
	}
	vec2 texel = 1.0 / vec2(textureSize(cape_tex, 0));
	vec4 c = texture(cape_tex, uv_s, mip_bias);
	if (c.a < 0.45) {
		discard;
	}

	// Contrast-Adaptive 4-neighbor sharpening strictly inside opaque cape pixels (zero edge halo!)
	vec2 off = texel * 0.80;
	vec4 n = texture(cape_tex, uv_s + vec2(0.0, -off.y), mip_bias);
	vec4 s = texture(cape_tex, uv_s + vec2(0.0,  off.y), mip_bias);
	vec4 e = texture(cape_tex, uv_s + vec2( off.x, 0.0), mip_bias);
	vec4 w = texture(cape_tex, uv_s + vec2(-off.x, 0.0), mip_bias);

	float interior = step(0.45, n.a) * step(0.45, s.a) * step(0.45, e.a) * step(0.45, w.a);
	vec3 avg4 = (n.rgb + s.rgb + e.rgb + w.rgb) * 0.25;
	vec3 mn = min(c.rgb, min(min(n.rgb, s.rgb), min(e.rgb, w.rgb)));
	vec3 mx = max(c.rgb, max(max(n.rgb, s.rgb), max(e.rgb, w.rgb)));
	vec3 sharp = clamp(c.rgb + (c.rgb - avg4) * sharpen_strength, mn * 0.92, min(vec3(1.0), mx * 1.06));
	vec3 final_srgb = mix(c.rgb, sharp, interior);

	vec3 lin = srgb2lin(final_srgb) * sprite_tint * v_fold_shade;

	ALBEDO = lin;
	ROUGHNESS = 0.88;
	SPECULAR = 0.04;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
