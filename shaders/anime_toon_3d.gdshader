shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_toon, specular_toon;

// True Anime MToon-style Textured 2-Band Cel-Shader for Wildbound VRoid 3D Characters.
// Mobile-safe (Forward+ / Mobile / Compatibility). Preserves hand-painted anime eyes,
// lashes, blush, hair highlights, and garment folds while enabling clean live recoloring.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float recolor_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 recolor_target : source_color = vec3(0.18, 0.50, 0.47);
uniform float recolor_lum_gain : hint_range(0.4, 2.5) = 1.45;
uniform float recolor_lum_bias : hint_range(0.0, 0.5) = 0.16;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.45;
uniform bool use_alpha_scissor = false;
uniform bool is_unlit_eye = false;
uniform bool is_face_skin = false;

uniform vec3 shadow_tint : source_color = vec3(0.76, 0.65, 0.70);
uniform float shadow_threshold : hint_range(-0.4, 0.6) = 0.04;
uniform float shadow_softness : hint_range(0.01, 0.35) = 0.10;
uniform float rim_strength : hint_range(0.0, 0.6) = 0.15;
uniform float rim_power : hint_range(1.5, 8.0) = 3.8;
uniform vec3 rim_color : source_color = vec3(1.0, 0.96, 0.88);

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (use_alpha_scissor && tex.a < alpha_scissor) {
		discard;
	}
	vec3 col = tex.rgb * tint_color.rgb;
	if (recolor_strength > 0.001) {
		// Preserve painted fabric folds, creases, and anime hair shine bands even when
		// the base texture is dark charcoal/black, so Khaki/Indigo/Chestnut render vividly!
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		float shade_curve = mix(recolor_lum_bias, recolor_lum_gain, clamp(sqrt(max(lum, 0.0)), 0.0, 1.0));
		vec3 dyed = recolor_target * clamp(shade_curve, 0.25, 1.35);
		col = mix(col, dyed, recolor_strength);
	}
	ALBEDO = col;
	ROUGHNESS = 0.84;
	METALLIC = 0.0;
	if (is_unlit_eye) {
		EMISSION = col * 0.34;
	}
}

void light() {
	if (is_unlit_eye) {
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * 0.50;
	} else {
		float ndl = dot(NORMAL, LIGHT);
		// Keep anime faces softly lit (gentler shadow threshold so cheeks/nose never get harsh polygons)
		float thresh = is_face_skin ? (shadow_threshold - 0.14) : shadow_threshold;
		float soft = is_face_skin ? (shadow_softness + 0.10) : shadow_softness;
		float band = smoothstep(thresh - soft, thresh + soft, ndl);
		vec3 st = is_face_skin ? mix(shadow_tint, vec3(0.92, 0.82, 0.82), 0.45) : shadow_tint;
		vec3 tone = mix(st, vec3(1.0), band * ATTENUATION);
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * tone * 0.70;

		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
		float rim_mask = fresnel * smoothstep(-0.15, 0.4, ndl) * ATTENUATION;
		DIFFUSE_LIGHT += rim_color * rim_mask * rim_strength * LIGHT_COLOR;
	}
}
