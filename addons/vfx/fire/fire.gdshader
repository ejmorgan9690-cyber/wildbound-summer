shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://addons/vfx/_building-blocks/noise-3d-fbm.gdshaderinc"

// Rising Additive Flame Wisps & Glowing Embers GPUParticles3D Shader (from vfx-fire recipe!)
uniform vec4 color_hot   : source_color = vec4(1.00, 0.94, 0.56, 1.0);
uniform vec4 color_mid   : source_color = vec4(1.00, 0.48, 0.10, 1.0);
uniform vec4 color_cool  : source_color = vec4(0.86, 0.12, 0.02, 1.0);
uniform vec4 color_smoke : source_color = vec4(0.05, 0.03, 0.02, 0.0);

uniform float noise_scale     : hint_range(0.5, 8.0)  = 3.2;
uniform float noise_speed     : hint_range(0.0, 4.0)  = 1.8;
uniform float distortion      : hint_range(0.0, 0.6)  = 0.22;
uniform float emission_energy : hint_range(0.0, 8.0)  = 2.6;
uniform float soft_edge       : hint_range(0.01, 0.5) = 0.22;

varying float age;
varying float seed;

void vertex() {
	mat4 mat_world = mat4(
		normalize(INV_VIEW_MATRIX[0]),
		normalize(INV_VIEW_MATRIX[1]),
		normalize(INV_VIEW_MATRIX[2]),
		MODEL_MATRIX[3]);
	mat_world = mat_world * mat4(
		vec4(cos(INSTANCE_CUSTOM.x), -sin(INSTANCE_CUSTOM.x), 0.0, 0.0),
		vec4(sin(INSTANCE_CUSTOM.x),  cos(INSTANCE_CUSTOM.x), 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat_world * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);

	age  = clamp(INSTANCE_CUSTOM.y / max(INSTANCE_CUSTOM.w, 0.0001), 0.0, 1.0);
	seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
}

void fragment() {
	vec3 np = vec3(UV * noise_scale, TIME * noise_speed + seed * 10.0);
	float n = fbm3(np);
	vec2 uv = UV + vec2(n - 0.5) * distortion;

	// Elongated flame droplet mask (tapers toward the top)
	vec2 c = uv - vec2(0.5, 0.56);
	float r = length(c * vec2(1.18, 0.72));
	float mask = smoothstep(0.46, 0.46 - soft_edge, r);

	vec4 col;
	if (age < 0.33) {
		col = mix(color_hot, color_mid, age / 0.33);
	} else if (age < 0.75) {
		col = mix(color_mid, color_cool, (age - 0.33) / 0.42);
	} else {
		col = mix(color_cool, color_smoke, (age - 0.75) / 0.25);
	}

	float flicker = mix(0.65, 1.25, n);
	ALBEDO = col.rgb * flicker * emission_energy * (1.0 - age * 0.45);
	ALPHA = col.a * mask * (1.0 - age * age) * 0.78;
}
