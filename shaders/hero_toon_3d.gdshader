shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon;

// Hand-painted 2-band storybook cel-shader for Wildbound 3D characters.
// Mobile-safe (Forward+ / Mobile / Compatibility) with warm storybook shadows and soft rim glow.

uniform vec4 albedo_color : source_color = vec4(0.85, 0.85, 0.85, 1.0);
uniform vec3 shadow_tint : source_color = vec3(0.60, 0.48, 0.52);
uniform float shadow_threshold : hint_range(-0.4, 0.6) = 0.06;
uniform float shadow_softness : hint_range(0.01, 0.35) = 0.10;
uniform float highlight_boost : hint_range(0.0, 0.4) = 0.0;
uniform float rim_strength : hint_range(0.0, 0.8) = 0.14;
uniform float rim_power : hint_range(1.5, 8.0) = 4.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.94, 0.84);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_val : hint_range(0.05, 1.0) = 0.76;
uniform float subtle_gradient : hint_range(0.0, 0.25) = 0.08;

varying float v_local_y;

void vertex() {
	v_local_y = VERTEX.y;
}

void fragment() {
	// Soft storybook top-to-bottom painterly warmth (brighter toward crown/shoulders, grounded at boots)
	float grad = clamp(v_local_y * 0.52, 0.0, 1.0);
	float shade_mul = mix(1.0 - subtle_gradient, 1.0 + subtle_gradient * 0.35, grad);
	ALBEDO = albedo_color.rgb * shade_mul;
	METALLIC = metallic_val;
	ROUGHNESS = roughness_val;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit_band = smoothstep(shadow_threshold - shadow_softness, shadow_threshold + shadow_softness, ndl);
	float shadow_mask = lit_band * ATTENUATION;

	// Two-band warm storybook shading: sunlit warmth vs warm plum-brown shadow (never blown out or muddy black)
	vec3 tone = mix(shadow_tint, vec3(1.0 + highlight_boost), shadow_mask);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * tone * 0.66;

	// Crisp subtle anime specular highlight on metallic trim / hair / boots
	if (metallic_val > 0.1 || roughness_val < 0.55) {
		vec3 half_vec = normalize(LIGHT + VIEW);
		float ndh = max(dot(NORMAL, half_vec), 0.0);
		float spec_band = smoothstep(0.90, 0.95, pow(ndh, mix(14.0, 36.0, 1.0 - roughness_val)));
		SPECULAR_LIGHT += LIGHT_COLOR * spec_band * (0.28 + metallic_val * 0.55) * shadow_mask;
	}

	// Soft warm storybook rim light on sunlit edge
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float rim_mask = fresnel * smoothstep(-0.15, 0.35, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += rim_color * rim_mask * rim_strength * LIGHT_COLOR;
}
