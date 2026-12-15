shader_type canvas_item;

// Independent Top (Jacket/Vest) & Bottom (Pants/Trousers) Garment Dye Shader (2D UI)
// Strictly separates upper body vs lower body by UV band + HSV mask — ZERO bleed onto skin, hair, shirt, or boots!

uniform float is_portrait = 0.0;

// Top / Jacket uniforms
uniform float top_enabled = 0.0;
uniform float top_src_hue = 0.50;
uniform float top_hue_tol = 0.15;
uniform float top_min_sat = 0.10;
uniform float top_max_val = 0.96;
uniform float top_max_y = 0.56;
uniform float top_dst_hue = 0.50;
uniform float top_dst_sat_mult = 1.0;
uniform float top_dst_val_mult = 1.0;

// Bottom / Pants uniforms
uniform float bot_enabled = 0.0;
uniform float bot_min_y = 0.55;
uniform float bot_max_y = 0.81;
uniform float bot_dst_hue = 0.60;
uniform float bot_dst_sat = 0.45;
uniform float bot_dst_val_mult = 1.0;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a > 0.05) {
		vec3 hsv = rgb2hsv(tex.rgb);
		float top_mask = 0.0;

		// 1. TOP / JACKET MASK (strictly restricted to upper body on full-body sprites!)
		float y_top_ok = (is_portrait > 0.5)
			? smoothstep(0.32, 0.38, UV.y)
			: (smoothstep(0.22, 0.27, UV.y) * (1.0 - smoothstep(top_max_y - 0.02, top_max_y + 0.02, UV.y)));

		if (y_top_ok > 0.01) {
			float dh = abs(hsv.x - top_src_hue);
			dh = min(dh, 1.0 - dh);
			float hue_m = 1.0 - smoothstep(top_hue_tol * 0.65, top_hue_tol, dh);
			float sat_m = smoothstep(top_min_sat * 0.70, top_min_sat * 1.25, hsv.y);
			float dark_m = smoothstep(0.14, 0.24, hsv.z);
			float bright_m = 1.0 - smoothstep(top_max_val, top_max_val + 0.06, hsv.z);
			top_mask = y_top_ok * hue_m * sat_m * dark_m * bright_m;
		}

		if (top_enabled > 0.5 && top_mask > 0.01) {
			float hue_off = hsv.x - top_src_hue;
			if (hue_off > 0.5) hue_off -= 1.0;
			if (hue_off < -0.5) hue_off += 1.0;
			float new_h = fract(top_dst_hue + hue_off * 0.30);
			float new_s = clamp(hsv.y * top_dst_sat_mult, 0.0, 0.94);
			float new_v = clamp(hsv.z * top_dst_val_mult, 0.10, 0.95);
			tex.rgb = mix(tex.rgb, hsv2rgb(vec3(new_h, new_s, new_v)), top_mask);
		}

		// 2. BOTTOM / PANTS MASK (strictly lower-body trouser region on full-body sprites — excludes hands, belt, shirt, boots & jacket!)
		if (is_portrait < 0.5 && bot_enabled > 0.5 && top_mask < 0.35) {
			float y_bot_ok = smoothstep(bot_min_y - 0.015, bot_min_y + 0.015, UV.y) * (1.0 - smoothstep(bot_max_y - 0.015, bot_max_y + 0.015, UV.y));
			// Center leg corridor excludes hanging hands/wrists at outer arms
			float x_leg_ok = 1.0 - smoothstep(0.14, 0.18, abs(UV.x - 0.5));
			if (y_bot_ok * x_leg_ok > 0.01) {
				// Trousers are dark/mid muted fabric (exclude dark ink lines < 0.13, bright cream shirts > 0.56, and warm leather/skin!)
				float val_m = smoothstep(0.13, 0.19, hsv.z) * (1.0 - smoothstep(0.47, 0.55, hsv.z));
				// Exclude warm orange/brown skin & leather pouches (hue 0.03..0.11 with higher saturation)
				float warm_skin = (1.0 - smoothstep(0.02, 0.05, abs(hsv.x - 0.075))) * smoothstep(0.28, 0.42, hsv.y);
				float bot_mask = y_bot_ok * x_leg_ok * val_m * (1.0 - warm_skin) * (1.0 - top_mask);
				if (bot_mask > 0.01) {
					float new_v = clamp(hsv.z * bot_dst_val_mult, 0.12, 0.86);
					vec3 recolored = hsv2rgb(vec3(bot_dst_hue, bot_dst_sat, new_v));
					tex.rgb = mix(tex.rgb, recolored, bot_mask);
				}
			}
		}
	}
	COLOR = tex;
}
