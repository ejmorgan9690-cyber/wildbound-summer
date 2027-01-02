shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, blend_mix, depth_draw_opaque;

// Animated Hand-Painted Storybook Canyon Waterfall Shader!
uniform sampler2D tex_waterfall : source_color, filter_linear_mipmap, repeat_enable;
uniform float scroll_speed = 0.62;
uniform float foam_boost = 0.24;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	// Gentle organic rushing water ripple perpendicular to waterfall sheet
	float wave = sin(UV.y * 14.0 - TIME * 7.5 + UV.x * 5.0) * 0.045;
	VERTEX.z += wave * sin(UV.x * 3.14159) * sin(UV.y * 3.14159);
}

void fragment() {
	vec2 uv1 = vec2(v_uv.x * 1.15, v_uv.y * 1.35 - TIME * scroll_speed);
	vec2 uv2 = vec2(v_uv.x * 1.65 + 0.31, v_uv.y * 1.85 - TIME * (scroll_speed * 1.42));

	vec3 c1 = texture(tex_waterfall, uv1).rgb;
	vec3 c2 = texture(tex_waterfall, uv2).rgb;
	vec3 col = mix(c1, c2, 0.36);

	// Extra frothy white crest at the cliff lip (top) and misty plunge pool spray (bottom)!
	float top_lip = smoothstep(0.22, 0.0, v_uv.y);
	float bot_spray = smoothstep(0.76, 1.0, v_uv.y);
	float edge_fade = smoothstep(0.0, 0.12, v_uv.x) * smoothstep(1.0, 0.88, v_uv.x);

	vec3 mist_white = vec3(0.90, 0.98, 1.0);
	col = mix(col, mist_white, clamp(top_lip * 0.62 + bot_spray * 0.72 + foam_boost * 0.3, 0.0, 0.90));

	float alpha = edge_fade * (0.94 + top_lip * 0.06);
	ALBEDO = col;
	EMISSION = col * 0.18;
	ALPHA = clamp(alpha, 0.0, 0.98);
	ROUGHNESS = 0.85;
}
