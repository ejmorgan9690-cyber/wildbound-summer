shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Organic Storybook Rain Puddle Shader
// - Irregular damp-earth rim blending naturally into dirt/cobble (never a geometric blue oval!)
// - Subtle dark glassy sky-reflection surface matching Day / Dusk / Night mood
// - Delicate animated concentric raindrop ripples strictly confined inside the wet puddle surface!

uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float rain_active : hint_range(0.0, 1.0) = 0.0; // 0 = dry/post-rain calm, 0.5 = light rain, 1.0 = heavy storm
uniform float puddle_seed = 1.0;
uniform vec3 sky_reflect_col = vec3(0.36, 0.44, 0.50);
uniform vec3 mud_rim_col = vec3(0.11, 0.08, 0.05);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += 0.58 * vnoise(p);
	v += 0.28 * vnoise(p * 2.13 + vec2(3.1, 1.7));
	v += 0.14 * vnoise(p * 4.31 + vec2(7.4, 5.2));
	return v;
}

float single_ripple(vec2 p, float t, float seed, float speed, float max_r) {
	float phase = t * speed + seed * 17.3;
	float cycle = floor(phase);
	float age = fract(phase);
	vec2 center = vec2(
		(hash21(vec2(cycle, seed * 3.1)) - 0.5) * 0.85,
		(hash21(vec2(cycle + 19.0, seed * 7.7)) - 0.5) * 0.85
	);
	float dist = length(p - center);
	float r = age * max_r;
	// Razor-thin delicate expanding ring with soft double-crest
	float ring1 = exp(-pow((dist - r) / 0.028, 2.0));
	float ring2 = exp(-pow((dist - max(0.0, r - 0.075)) / 0.022, 2.0)) * 0.45;
	float fade = smoothstep(0.0, 0.12, age) * pow(1.0 - age, 1.65);
	return (ring1 + ring2) * fade;
}

void fragment() {
	if (wetness <= 0.008) {
		ALPHA = 0.0;
	} else {
		vec2 p = UV * 2.0 - 1.0;
		// Organic irregular puddle depression via multi-octave fBM distortion
		float n = fbm(p * 2.1 + vec2(puddle_seed * 4.3, puddle_seed * 2.9));
		float d = length(p * vec2(0.95, 1.08)) + (n - 0.5) * 0.44;

		// 1. Subtle darkened damp-earth collar surrounding the puddle edge
		float damp_mask = 1.0 - smoothstep(0.62, 0.96, d);
		// 2. Actual glossy water pool interior
		float water_mask = 1.0 - smoothstep(0.56, 0.72, d);

		// Gentle organic surface sky-reflection shimmer (dark glassy wet rainwater blending naturally into brown dirt!)
		float sky_grad = clamp(0.35 + (-p.y * 0.32 + (n - 0.5) * 0.28), 0.0, 1.0);
		float edge_meniscus = smoothstep(0.50, 0.68, d) * water_mask * 0.14;
		vec3 water_col = mix(mud_rim_col * 1.10, sky_reflect_col, 0.34 + sky_grad * 0.28);
		water_col += vec3(0.18, 0.22, 0.26) * edge_meniscus;

		// 3. Delicate animated concentric raindrop ripples ONLY inside the water surface while raining!
		float rip = 0.0;
		if (rain_active > 0.02 && water_mask > 0.05) {
			float spd = mix(0.85, 1.45, rain_active);
			rip += single_ripple(p, TIME, puddle_seed + 1.1, spd, 0.46);
			rip += single_ripple(p, TIME, puddle_seed + 3.7, spd * 1.13, 0.42);
			rip += single_ripple(p, TIME, puddle_seed + 6.9, spd * 0.92, 0.38) * rain_active;
			rip *= water_mask * mix(0.34, 0.62, rain_active);
		}
		vec3 rip_col = mix(sky_reflect_col + vec3(0.34, 0.38, 0.42), vec3(0.92, 0.96, 1.0), 0.50);

		// Composite damp mud collar -> dark glossy reflective rainwater -> crisp gentle ripples
		vec3 col = mix(mud_rim_col, water_col, water_mask);
		col = mix(col, rip_col, clamp(rip, 0.0, 0.72));

		float damp_a = damp_mask * 0.34;
		float water_a = water_mask * 0.42;
		float final_a = clamp((max(damp_a, water_a) + rip * 0.38) * wetness, 0.0, 0.66);

		ALBEDO = col;
		ALPHA = final_a;
	}
}
