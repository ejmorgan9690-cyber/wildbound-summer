shader_type canvas_item;

uniform vec2 uv_center = vec2(0.5, 0.5);
uniform vec2 uv_radius = vec2(0.25, 0.25);

void fragment() {
	vec2 d = UV - vec2(0.5);
	float dist = length(d) * 2.0;
	if (dist > 1.0) {
		discard;
	}
	vec2 map_uv = uv_center + (UV - vec2(0.5)) * 2.0 * uv_radius;
	vec4 col;
	if (map_uv.x < 0.0 || map_uv.x > 1.0 || map_uv.y < 0.0 || map_uv.y > 1.0) {
		// Deep forest border outside world bounds
		col = vec4(0.13, 0.24, 0.14, 1.0);
	} else {
		col = texture(TEXTURE, map_uv);
	}
	// Subtle warm inner glass rim vignette + smooth anti-aliased circular edge
	float vig = smoothstep(0.76, 1.0, dist) * 0.24;
	col.rgb = mix(col.rgb, vec3(0.08, 0.06, 0.04), vig);
	float edge_aa = 1.0 - smoothstep(0.975, 1.0, dist);
	COLOR = vec4(col.rgb, col.a * edge_aa);
}
