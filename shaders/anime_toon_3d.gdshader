shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_toon, specular_toon, ambient_light_disabled;

// True Storybook Anime MToon 2-Band Cel-Shader for Wildbound VRoid 3D Characters.
// Uses ambient_light_disabled so faces & hands NEVER blow out to paper-white in direct sun,
// keeping painted anime eyes, eyebrows, nose, cheek blush, and mouth crisp and warm!
// Also supports two_tone_split so jackets dye independently from cream inner shirts/sleeves.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float recolor_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec3 recolor_target : source_color = vec3(0.18, 0.50, 0.47);
uniform float recolor_lum_gain : hint_range(0.4, 2.5) = 1.24;
uniform float recolor_lum_bias : hint_range(0.0, 0.9) = 0.58;

// Optional two-tone garment split (e.g., open adventurer jacket + warm cream inner shirt/sleeves!)
uniform bool use_two_tone_split = false;
uniform float split_lum_thresh : hint_range(0.05, 0.95) = 0.36;
uniform vec3 secondary_color : source_color = vec3(0.92, 0.87, 0.77);
uniform bool strip_neon_logo = false;

uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.45;
uniform bool use_alpha_scissor = false;
uniform bool is_unlit_eye = false;
uniform bool is_face_skin = false;

uniform vec3 shadow_tint : source_color = vec3(0.76, 0.65, 0.69);
uniform float shadow_threshold : hint_range(-0.4, 0.6) = 0.05;
uniform float shadow_softness : hint_range(0.01, 0.35) = 0.11;
uniform float rim_strength : hint_range(0.0, 0.6) = 0.14;
uniform float rim_power : hint_range(1.5, 8.0) = 3.6;
uniform vec3 rim_color : source_color = vec3(1.0, 0.95, 0.86);

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (use_alpha_scissor && tex.a < alpha_scissor) {
		discard;
	}
	vec3 base_rgb = tex.rgb;
	// Cleanly replace any bright modern neon magenta/cyan chest logo on skin-body undershirts with warm cream linen!
	if (strip_neon_logo) {
		float maxc = max(base_rgb.r, max(base_rgb.g, base_rgb.b));
		float minc = min(base_rgb.r, min(base_rgb.g, base_rgb.b));
		float sat = (maxc > 0.001) ? ((maxc - minc) / maxc) : 0.0;
		bool is_dark_under = maxc < 0.28;
		bool is_neon = sat > 0.45 && (base_rgb.b > 0.38 || base_rgb.r > 0.65);
		if (is_dark_under || is_neon) {
			base_rgb = vec3(0.92, 0.87, 0.78);
		}
	}

	vec3 col = base_rgb * tint_color.rgb;
	if (recolor_strength > 0.001) {
		float lum = dot(base_rgb, vec3(0.299, 0.587, 0.114));
		if (use_two_tone_split) {
			float mask = smoothstep(split_lum_thresh - 0.06, split_lum_thresh + 0.06, lum);
			float jacket_shade = mix(recolor_lum_bias, recolor_lum_gain, clamp(lum / max(split_lum_thresh, 0.05), 0.0, 1.0));
			float shirt_shade = mix(0.84, 1.04, clamp((lum - split_lum_thresh) / max(1.0 - split_lum_thresh, 0.05), 0.0, 1.0));
			vec3 jacket_col = recolor_target * clamp(jacket_shade, 0.35, 1.25);
			vec3 shirt_col = secondary_color * shirt_shade;
			col = mix(col, mix(jacket_col, shirt_col, mask), recolor_strength);
		} else {
			float shade_curve = mix(recolor_lum_bias, recolor_lum_gain, clamp(sqrt(max(lum, 0.0)), 0.0, 1.0));
			vec3 dyed = recolor_target * clamp(shade_curve, 0.25, 1.25);
			col = mix(col, dyed, recolor_strength);
		}
	}

	ALBEDO = col;
	ROUGHNESS = 0.86;
	METALLIC = 0.0;
	// Gentle base readability in shadow / night without ever blowing out whites!
	EMISSION = is_unlit_eye ? (col * 0.48) : (col * 0.16);
}

void light() {
	if (is_unlit_eye) {
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * 0.38;
	} else {
		float ndl = dot(NORMAL, LIGHT);
		float thresh = is_face_skin ? (shadow_threshold - 0.10) : shadow_threshold;
		float soft = is_face_skin ? (shadow_softness + 0.08) : shadow_softness;
		float band = smoothstep(thresh - soft, thresh + soft, ndl);
		// Warm peach-rose shadow on face/skin, warm storybook plum-brown shadow on garments
		vec3 st = is_face_skin ? vec3(0.84, 0.72, 0.68) : shadow_tint;
		vec3 tone = mix(st, vec3(1.0), band * ATTENUATION);
		// Controlled 0.76 ceiling keeps anime face, nose, mouth & blush crisp (NEVER blown-out paper white!)
		DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * tone * 0.74;

		float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
		float rim_mask = fresnel * smoothstep(-0.15, 0.4, ndl) * ATTENUATION;
		DIFFUSE_LIGHT += rim_color * rim_mask * rim_strength * LIGHT_COLOR;
	}
}
