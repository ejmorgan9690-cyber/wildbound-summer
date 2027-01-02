shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx, shadows_disabled;

// Independent Top (Jacket/Vest) & Bottom (Pants/Trousers) Garment Dye Shader (3D HD-2D Sprite3D)
// Supports both single-frame sprites and multi-cell horizontal HD-2D sprite sheets via uv_region!

uniform sampler2D sprite_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 uv_region = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 sprite_tint : source_color = vec3(1.0, 0.96, 0.89);
uniform float is_portrait = 0.0;
uniform bool flip_x = false;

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

// 20-Tier Fishing Rod Per-Pixel Material & Animated Prestige Glow Uniforms
uniform float rod_enabled = 0.0;
uniform sampler2D rod_mask_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 rod_shaft_col : source_color = vec3(0.68, 0.56, 0.34);
uniform vec3 rod_reel_col : source_color = vec3(0.82, 0.68, 0.32);
uniform vec3 rod_glow_col : source_color = vec3(0.0, 0.0, 0.0);
uniform float rod_metallic = 0.0;
uniform float rod_glow_strength = 0.0;
uniform float rod_fx_style = 0.0;

// Hand-Drawn Caped Action Sheet 3-Zone Palette Recolor (Royal Crimson Cloak / Plum Mantle / Gold Trim -> All 8 Skill Capes!)
uniform float cape_dye_enabled = 0.0;
uniform vec3 cape_pri_col : source_color = vec3(0.14, 0.36, 0.19);
uniform vec3 cape_sec_col : source_color = vec3(0.56, 0.38, 0.18);
uniform vec3 cape_trim_col : source_color = vec3(0.98, 0.84, 0.32);
uniform float cape_emblem_enabled = 0.0;
uniform sampler2D cape_emblem_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 cape_emblem_rect = vec4(0.50, 0.50, 0.08, 0.11);
uniform float cape_emblem_rot = 0.0;
uniform float cape_emblem_aspect = 1.409;

// Hand-Drawn Tool-in-Hand 20-Tier Metallic Blade Recolor + Elite Prestige Shimmer (Zero bleed into hero/cape!)
uniform float tool_blade_dye_enabled = 0.0;
uniform vec3 tool_blade_col : source_color = vec3(0.76, 0.73, 0.66);
uniform vec3 tool_blade_glow : source_color = vec3(0.0, 0.0, 0.0);
uniform float tool_blade_glow_str = 0.0;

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

// Convert linear RGB (from source_color sampler) <-> sRGB so HSV thresholds match 2D UI 1:1!
vec3 lin2srgb(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
}
vec3 srgb2lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec2 uv = UV;
	if (flip_x) {
		uv.x = 1.0 - uv.x;
	}
	vec4 tex = texture(sprite_tex, uv, -0.80);
	if (tex.a < 0.62) {
		discard;
	}

	// Contrast-Adaptive Sharpening (CAS) inside opaque pixels for razor-sharp anime lineart & faces!
	vec2 off = (1.0 / vec2(textureSize(sprite_tex, 0))) * 0.82;
	vec4 n = texture(sprite_tex, uv + vec2(0.0, -off.y), -0.80);
	vec4 s = texture(sprite_tex, uv + vec2(0.0,  off.y), -0.80);
	vec4 e = texture(sprite_tex, uv + vec2( off.x, 0.0), -0.80);
	vec4 w = texture(sprite_tex, uv + vec2(-off.x, 0.0), -0.80);
	float interior = step(0.80, tex.a) * step(0.70, n.a) * step(0.70, s.a) * step(0.70, e.a) * step(0.70, w.a);
	vec3 avg4 = (n.rgb + s.rgb + e.rgb + w.rgb) * 0.25;
	vec3 mn = min(tex.rgb, min(min(n.rgb, s.rgb), min(e.rgb, w.rgb)));
	vec3 mx = max(tex.rgb, max(max(n.rgb, s.rgb), max(e.rgb, w.rgb)));
	vec3 sharp_srgb = clamp(tex.rgb + (tex.rgb - avg4) * 0.65, mn * 0.92, min(vec3(1.0), mx * 1.06));

	// Normalized 0..1 coordinates within the current sprite-sheet cell!
	vec2 cell_uv = clamp((uv - uv_region.xy) / max(uv_region.zw, vec2(0.0001)), vec2(0.0), vec2(1.0));
	// sprite_tex is lossless sRGB ImageTexture with generated mipmaps -> already exact sRGB for HSV matching!
	vec3 srgb = mix(tex.rgb, sharp_srgb, interior);
	// Eliminate subtle white cutout halo on semi-transparent bilinear silhouette edges!
	float edge_fringe = (1.0 - smoothstep(0.62, 0.96, tex.a)) * (1.0 - interior);
	if (edge_fringe > 0.01) {
		float edge_luma = dot(srgb, vec3(0.299, 0.587, 0.114));
		float white_bleed = smoothstep(0.42, 0.82, edge_luma);
		srgb = mix(srgb, srgb * 0.34, edge_fringe * white_bleed);
	}
	vec3 hsv = rgb2hsv(srgb);
	float top_mask = 0.0;

	// 1. TOP / JACKET MASK (strictly upper body inside current cell)
	float y_top_ok = smoothstep(0.20, 0.25, cell_uv.y) * (1.0 - smoothstep(top_max_y - 0.02, top_max_y + 0.02, cell_uv.y));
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
		srgb = mix(srgb, hsv2rgb(vec3(new_h, new_s, new_v)), top_mask);
	}

	// 2. BOTTOM / PANTS MASK (strictly lower body trousers inside current cell)
	if (bot_enabled > 0.5 && top_mask < 0.35) {
		float y_bot_ok = smoothstep(bot_min_y - 0.015, bot_min_y + 0.015, cell_uv.y) * (1.0 - smoothstep(bot_max_y - 0.015, bot_max_y + 0.015, cell_uv.y));
		float x_leg_ok = 1.0 - smoothstep(0.13, 0.17, abs(cell_uv.x - 0.5));
		if (y_bot_ok * x_leg_ok > 0.01) {
			float val_m = smoothstep(0.13, 0.19, hsv.z) * (1.0 - smoothstep(0.47, 0.55, hsv.z));
			float warm_skin = (1.0 - smoothstep(0.02, 0.05, abs(hsv.x - 0.075))) * smoothstep(0.26, 0.40, hsv.y);
			float bot_mask = y_bot_ok * x_leg_ok * val_m * (1.0 - warm_skin) * (1.0 - top_mask);
			if (bot_mask > 0.01) {
				float new_v = clamp(hsv.z * bot_dst_val_mult, 0.12, 0.86);
				srgb = mix(srgb, hsv2rgb(vec3(bot_dst_hue, bot_dst_sat, new_v)), bot_mask);
			}
		}
	}

	// 3. HAND-DRAWN CAPED ACTION SHEET 3-ZONE PALETTE RECOLOR (Zero bleed into brown hair, peach skin, teal jacket, navy pants, or brown boots!)
	if (cape_dye_enabled > 0.5) {
		float orig_luma_c = dot(srgb, vec3(0.299, 0.587, 0.114));
		float ink_keep_c = smoothstep(0.07, 0.21, orig_luma_c);
		// Zone A: Deep Plum-Purple Shoulder Mantle & Standing Collar (Hue 0.69..0.89, Sat > 0.20)
		float m_plum = smoothstep(0.68, 0.72, hsv.x) * (1.0 - smoothstep(0.87, 0.91, hsv.x)) * smoothstep(0.18, 0.28, hsv.y) * smoothstep(0.10, 0.20, hsv.z);
		// Zone B: Royal Crimson Main Cloak Cloth (Hue >= 0.89 or <= 0.024, Sat > 0.34)
		float h_crim = (hsv.x >= 0.88) ? smoothstep(0.88, 0.92, hsv.x) : (1.0 - smoothstep(0.016, 0.032, hsv.x));
		float m_crim = h_crim * smoothstep(0.32, 0.44, hsv.y) * smoothstep(0.12, 0.22, hsv.z) * (1.0 - m_plum);
		// Zone C: Bright Warm Gold Embroidered Border Trim & Clasps (Hue 0.10..0.18, Sat > 0.42, Val > 0.46)
		float m_gold = smoothstep(0.095, 0.115, hsv.x) * (1.0 - smoothstep(0.165, 0.195, hsv.x)) * smoothstep(0.40, 0.52, hsv.y) * smoothstep(0.44, 0.56, hsv.z) * (1.0 - m_plum) * (1.0 - m_crim);

		if (m_plum > 0.01) {
			float sh_p = clamp(orig_luma_c / 0.26, 0.22, 1.62);
			vec3 dst_p = clamp(lin2srgb(cape_sec_col) * sh_p, vec3(0.0), vec3(1.0));
			vec3 out_p = mix(srgb * 0.48, dst_p, ink_keep_c);
			srgb = mix(srgb, out_p, m_plum);
		}
		if (m_crim > 0.01) {
			float sh_c = clamp(orig_luma_c / 0.30, 0.22, 1.65);
			vec3 dst_c = clamp(lin2srgb(cape_pri_col) * sh_c, vec3(0.0), vec3(1.0));
			vec3 out_c = mix(srgb * 0.48, dst_c, ink_keep_c);
			srgb = mix(srgb, out_c, m_crim);
			// Embroider the real skill cape emblem directly onto the rear cloak cloth, naturally shaded by the cape's hand-drawn folds!
			if (cape_emblem_enabled > 0.5 && m_crim > 0.12) {
				vec2 d_px = (cell_uv - cape_emblem_rect.xy) * vec2(cape_emblem_aspect, 1.0);
				float ca = cos(cape_emblem_rot);
				float sa = sin(cape_emblem_rot);
				// Exact inverse rotation in Y-down pixel space so negative leanRad (bottom swept left) tilts emblem bottom LEFT with the cloak!
				vec2 r_px = vec2(d_px.x * ca + d_px.y * sa, -d_px.x * sa + d_px.y * ca);
				vec2 r_uv = r_px / vec2(cape_emblem_aspect, 1.0);
				vec2 euv = r_uv / max(cape_emblem_rect.zw * 2.0, vec2(0.001)) + vec2(0.5);
				if (euv.x > 0.005 && euv.x < 0.995 && euv.y > 0.005 && euv.y < 0.995) {
					vec4 em = texture(cape_emblem_tex, euv, -0.5);
					if (em.a > 0.05) {
						float fold_sh = clamp(orig_luma_c / 0.29, 0.56, 1.18);
						vec3 em_col = clamp(em.rgb * fold_sh, vec3(0.0), vec3(1.0));
						srgb = mix(srgb, em_col, em.a * smoothstep(0.12, 0.45, m_crim));
					}
				}
			}
		}
		if (m_gold > 0.01) {
			float sh_g = clamp(orig_luma_c / 0.72, 0.42, 1.32);
			vec3 dst_g = clamp(lin2srgb(cape_trim_col) * sh_g, vec3(0.0), vec3(1.0));
			srgb = mix(srgb, dst_g, m_gold * 0.92);
		}
	}

	vec3 rod_emit = vec3(0.0);
	float final_rough = 0.85;
	float final_metal = 0.0;
	if (tool_blade_dye_enabled > 0.5) {
		float orig_luma_b = dot(srgb, vec3(0.299, 0.587, 0.114));
		float ink_keep_b = smoothstep(0.10, 0.28, orig_luma_b);
		// Cool neutral silver-steel blade ONLY (never warm cream shirt, skin, wood, teal jacket, navy pants, or cape!)
		float cool_neut = smoothstep(-0.035, -0.004, srgb.b - srgb.r);
		float sat_ok = 1.0 - smoothstep(0.09, 0.15, hsv.y);
		float val_ok = smoothstep(0.36, 0.44, hsv.z) * (1.0 - smoothstep(0.90, 0.96, hsv.z));
		float m_blade = cool_neut * sat_ok * val_ok;
		if (m_blade > 0.02) {
			float sh_b = clamp(orig_luma_b / 0.64, 0.36, 1.40);
			vec3 dst_b = clamp(lin2srgb(tool_blade_col) * sh_b, vec3(0.0), vec3(1.0));
			srgb = mix(srgb, mix(srgb * 0.55, dst_b, ink_keep_b), m_blade * 0.90);
			if (tool_blade_glow_str > 0.01) {
				float pulse_b = 0.72 + 0.28 * sin(TIME * 3.8 + cell_uv.x * 8.0 - cell_uv.y * 6.0);
				rod_emit += tool_blade_glow * tool_blade_glow_str * 0.65 * pulse_b * m_blade * ink_keep_b;
			}
		}
	}
	if (rod_enabled > 0.5) {
		vec4 rmask = texture(rod_mask_tex, uv, -0.5);
		float rod_a = smoothstep(0.22, 0.72, rmask.a) * max(rmask.r, rmask.g);
		// Keep hero's face/chin/neck center strictly clean so behind-the-neck rod segments never tint skin!
		if (abs(cell_uv.x - 0.5) < 0.042 && cell_uv.y > 0.35 && cell_uv.y < 0.50) {
			rod_a = 0.0;
		}
		if (rod_a > 0.02) {
			float orig_luma = dot(srgb, vec3(0.299, 0.587, 0.114));
			float ink_keep = smoothstep(0.09, 0.25, orig_luma);
			float reel_w = smoothstep(0.35, 0.78, rmask.g);
			vec3 target_rgb = mix(rod_shaft_col, rod_reel_col, reel_w);
			float shade = clamp(orig_luma * 1.46, 0.26, 1.36);
			float sheen_wave = pow(clamp(sin(rmask.b * 9.0 - TIME * 1.35 + orig_luma * 3.5) * 0.5 + 0.5, 0.0, 1.0), 5.0);
			vec3 painted_rod = clamp(target_rgb * shade + vec3(sheen_wave * rod_metallic * 0.42), vec3(0.0), vec3(1.0));
			vec3 outline_col = mix(srgb * 0.52, target_rgb * 0.24, 0.45);
			srgb = mix(srgb, mix(outline_col, painted_rod, ink_keep), rod_a);
			final_rough = mix(0.85, clamp(0.76 - rod_metallic * 0.52, 0.18, 0.82), rod_a);
			final_metal = mix(0.0, rod_metallic * 0.55, rod_a);

			if (rod_glow_strength > 0.01) {
				float rod_t = rmask.b;
				float tip_bias = mix(0.22, 1.05, smoothstep(0.16, 0.92, rod_t)) + reel_w * 0.72;
				float pulse = 0.72 + 0.28 * sin(TIME * 3.4 - rod_t * 7.5);
				vec3 g_col = rod_glow_col;
				if (rod_fx_style > 1.5 && rod_fx_style < 2.5) {
					// T14 Stormglass: electric cyan crackle arcs
					float crack = pow(abs(sin(TIME * 9.5 - rod_t * 15.0)), 3.0) * 0.60 + pow(abs(sin(TIME * 14.0 + rod_t * 24.0)), 5.0) * 0.40;
					pulse = 0.48 + crack * 0.85;
				} else if (rod_fx_style > 2.5 && rod_fx_style < 3.5) {
					// T18 Leviathan Spine: deep bioluminescent ocean tide wave
					pulse = 0.62 + 0.42 * sin(TIME * 2.7 - rod_t * 6.5);
					g_col = mix(rod_glow_col, vec3(0.55, 1.0, 0.96), smoothstep(0.65, 1.0, rod_t) * 0.45);
				} else if (rod_fx_style > 3.5 && rod_fx_style < 4.5) {
					// T19 Celestial Current: twinkling starlight shimmer
					float twink = pow(abs(sin(TIME * 5.2 + rod_t * 19.0)), 4.0);
					pulse = 0.56 + 0.58 * twink;
					g_col = mix(rod_glow_col, vec3(1.0, 0.96, 0.74), twink * 0.55);
				} else if (rod_fx_style > 4.5) {
					// T20 Solara Apex: prestigious radiant white-gold + Waystone-cyan dual aura!
					float w = sin(TIME * 3.6 - rod_t * 8.0) * 0.5 + 0.5;
					g_col = mix(vec3(1.0, 0.86, 0.34), vec3(0.32, 0.94, 1.0), clamp(w * 0.55 + reel_w * 0.50, 0.0, 1.0));
					pulse = 0.78 + 0.34 * sin(TIME * 4.2 - rod_t * 9.0);
				}
				rod_emit = srgb2lin(g_col) * rod_glow_strength * tip_bias * pulse * rod_a * (0.35 + 0.65 * ink_keep);
			}
		}
	}

	if (NORMAL.z < 0.0) {
		NORMAL = -NORMAL;
	}
	ALBEDO = srgb2lin(srgb) * sprite_tint;
	EMISSION = rod_emit;
	ROUGHNESS = final_rough;
	METALLIC = final_metal;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = 0.62;
}
