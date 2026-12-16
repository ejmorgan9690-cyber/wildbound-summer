shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

// Warm espresso anime ink outline (inverted hull), alpha-scissor aware & mobile-safe.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_alpha_scissor = false;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.45;
uniform vec4 outline_color : source_color = vec4(0.18, 0.11, 0.08, 1.0);
uniform float outline_width : hint_range(0.0, 0.03) = 0.0026;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	if (use_alpha_scissor) {
		float a = texture(albedo_tex, UV).a;
		if (a < alpha_scissor) {
			discard;
		}
	}
	ALBEDO = outline_color.rgb;
}
