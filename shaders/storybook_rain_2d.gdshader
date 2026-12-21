shader_type canvas_item;

// Cozy Storybook HD-2D Multi-Layered Atmospheric Rain Overlay
// Renders soft, tapered, wind-slanted rain streaks across 3 parallax depth planes
// plus a subtle cool wet-atmosphere sheen & mist (zero chunky 3D sticks or opaque O rings!).

uniform float rain_intensity : hint_range(0.0, 1.0) = 0.0; // 0 = Clear, ~0.48 = Light Rain, 1.0 = Heavy Rain
uniform float night_factor : hint_range(0.0, 1.0) = 0.0;   // Subtle cool moonlit tint at night
uniform float wind_slant : hint_range(-0.45, 0.45) = 0.19; // Diagonal wind angle
uniform vec2 cam_scroll = vec2(0.0, 0.0);                  // Subtle world-coupled camera parallax!

float hash21(vec2 p) {
	p = fract(p * vec2(127.31, 311.73));
	p += dot(p, p + 41.29);
	return fract(p.x * p.y);
}

// One depth layer of soft, tapered, feathered raindrop streaks
float rain_layer(vec2 uv, vec2 aspect, float cols, float rows, float speed, float density, float thickness, float streak_len, float seed, float t) {
	vec2 p = uv * aspect;
	// Wind-slanted coordinate space
	p.x += p.y * wind_slant;
	// Depth-accurate camera world parallax (closer foreground streaks shift faster than distant mist)
	float parallax_scale = 0.0085 * (52.0 / max(cols, 12.0));
	p += cam_scroll * parallax_scale;

	vec2 grid = vec2(cols, rows);
	vec2 gp = p * grid;
	float col_id = floor(gp.x);
	float col_rnd = hash21(vec2(col_id, seed));

	// Per-column varied falling speed & phase offset so streaks never fall in lockstep!
	float spd = speed * (0.82 + 0.38 * col_rnd);
	gp.y -= t * spd + col_rnd * 27.0;

	vec2 cell_id = floor(gp);
	vec2 f = fract(gp);

	float cell_rnd = hash21(cell_id + vec2(seed * 13.7, seed * 7.3));
	if (cell_rnd > density) {
		return 0.0;
	}

	// Random horizontal jitter within the cell
	float x_off = 0.18 + 0.64 * hash21(cell_id + vec2(19.1, seed * 5.1));
	float dx = abs(f.x - x_off);
	// Razor-thin feathered streak width (ascending smoothstep edges for portable GPU compliance)
	float w_mask = 1.0 - smoothstep(thickness * 0.12, thickness, dx);

	// Tapered raindrop streak along Y: soft tail at top, bright teardrop head near bottom, smooth fade-out!
	float y_start = 0.08 + 0.25 * hash21(cell_id + vec2(3.7, seed * 11.3));
	float y_local = (f.y - y_start) / max(0.05, streak_len);
	if (y_local < 0.0 || y_local > 1.0) {
		return 0.0;
	}
	float tail_fade = smoothstep(0.0, 0.72, y_local);
	float head_fade = 1.0 - smoothstep(0.86, 1.0, y_local);
	float sparkle = 0.65 + 0.35 * sin(t * 9.0 + cell_rnd * 40.0);

	return w_mask * tail_fade * head_fade * sparkle;
}

void fragment() {
	if (rain_intensity <= 0.005) {
		COLOR = vec4(0.0);
	} else {
		float t = TIME;
		vec2 px = 1.0 / max(SCREEN_PIXEL_SIZE, vec2(0.0001));
		vec2 aspect = vec2(px.x / max(px.y, 1.0), 1.0);
		vec2 uv = UV;

		// Layer 1: Fine distant misty rain veil (delicate, fast, dense atmosphere)
		float d1 = mix(0.20, 0.48, rain_intensity);
		float l1 = rain_layer(uv, aspect, 118.0, 7.5, 5.4, d1, 0.085, 0.54, 1.1, t);

		// Layer 2: Midground storybook rain streaks (main visible slanted rainfall)
		float d2 = mix(0.16, 0.44, rain_intensity);
		float l2 = rain_layer(uv, aspect, 68.0, 4.8, 6.8, d2, 0.068, 0.62, 2.7, t);

		// Layer 3: Soft foreground sweeping rain streaks (depth & cinematic motion)
		float d3 = mix(0.08, 0.28, rain_intensity);
		float l3 = rain_layer(uv, aspect, 36.0, 3.0, 8.6, d3, 0.052, 0.66, 4.3, t);

		float rain_mask = l1 * 0.34 + l2 * 0.52 + l3 * 0.46;

		// Subtle drifting wet rain-mist sheet across the upper/outer edges (adds lush cozy weather mood!)
		float mist_wave = 0.5 + 0.5 * sin(uv.x * 3.8 + t * 0.35 + uv.y * 2.1);
		float edge_vig = smoothstep(0.15, 0.95, length((uv - vec2(0.5)) * vec2(1.15, 1.0)));
		float mist_alpha = rain_intensity * (0.032 + 0.045 * edge_vig + 0.015 * mist_wave);

		// Soft atmospheric silver-blue raindrop tint (cooler moonlit silver at night, gentle sky-mist by day)
		vec3 day_drop = vec3(0.84, 0.91, 0.98);
		vec3 night_drop = vec3(0.66, 0.78, 0.95);
		vec3 drop_col = mix(day_drop, night_drop, night_factor);

		vec3 day_mist = vec3(0.68, 0.78, 0.88);
		vec3 night_mist = vec3(0.28, 0.38, 0.56);
		vec3 mist_col = mix(day_mist, night_mist, night_factor);

		float streak_alpha = clamp(rain_mask * mix(0.24, 0.44, rain_intensity), 0.0, 0.52);
		float total_a = clamp(mist_alpha + streak_alpha, 0.0, 0.58);
		vec3 final_col = mix(mist_col, drop_col, clamp(streak_alpha / max(total_a, 0.001), 0.0, 1.0));

		COLOR = vec4(final_col, total_a);
	}
}
