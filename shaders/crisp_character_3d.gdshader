shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

// Crisp Contrast-Adaptive Sharpening (CAS) Shader for Hand-Painted HD-2D Village & Interior NPCs
// Restores razor-sharp anime ink lineart, facial details & clothing seams without pixelation or haloing!

uniform sampler2D sprite_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sprite_tint : source_color = vec3(1.0, 0.96, 0.89);
uniform float sharpen_strength = 0.52;
uniform float mip_bias = -0.35;

vec3 srgb2lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec2 texel = 1.0 / vec2(textureSize(sprite_tex, 0));
	vec4 c = texture(sprite_tex, UV, mip_bias);
	if (c.a < 0.45) {
		discard;
	}

	// Contrast-Adaptive 4-neighbor sharpening strictly inside opaque sprite pixels (zero edge halo!)
	vec2 off = texel * 0.82;
	vec4 n = texture(sprite_tex, UV + vec2(0.0, -off.y), mip_bias);
	vec4 s = texture(sprite_tex, UV + vec2(0.0,  off.y), mip_bias);
	vec4 e = texture(sprite_tex, UV + vec2( off.x, 0.0), mip_bias);
	vec4 w = texture(sprite_tex, UV + vec2(-off.x, 0.0), mip_bias);

	float interior = step(0.45, n.a) * step(0.45, s.a) * step(0.45, e.a) * step(0.45, w.a);
	vec3 avg4 = (n.rgb + s.rgb + e.rgb + w.rgb) * 0.25;
	vec3 mn = min(c.rgb, min(min(n.rgb, s.rgb), min(e.rgb, w.rgb)));
	vec3 mx = max(c.rgb, max(max(n.rgb, s.rgb), max(e.rgb, w.rgb)));
	vec3 sharp = clamp(c.rgb + (c.rgb - avg4) * sharpen_strength, mn * 0.92, min(vec3(1.0), mx * 1.06));
	vec3 final_srgb = mix(c.rgb, sharp, interior);

	ALBEDO = srgb2lin(final_srgb) * sprite_tint;
	ROUGHNESS = 0.86;
	SPECULAR = 0.06;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
}
