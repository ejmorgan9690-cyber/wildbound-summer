shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

// Warm dark-espresso storybook ink outline (inverted hull), mobile-safe.
uniform vec4 outline_color : source_color = vec4(0.16, 0.10, 0.07, 1.0);
uniform float outline_width : hint_range(0.0, 0.03) = 0.0085;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
