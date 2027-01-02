shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx, shadows_disabled;

// High-Craft Painted 20-Tier Fishing Rod Shader
// Renders the ACTUAL hand-painted concept art sprite for each rod with:
// - Contrast-Adaptive Sharpening (CAS) for razor-sharp coral, bone, wings, fins, rings & sun-crest detail
// - Subtle metallic sheen on forged metal rods (T7-T20)
// - Animated EMISSION strictly inside each prestige rod's OWN painted glow/crystal/lightning/rune pixels (T13-T20)
//   (Zero blurry glow blobs hiding the artwork!)

uniform sampler2D sprite_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 sprite_tint : source_color = vec3(1.0, 0.96, 0.89);
uniform float metallic_sheen = 0.0;
uniform float glow_strength = 0.0;
uniform float fx_style = 0.0; // 0=none, 1=arcane_wave, 2=storm_crackle, 3=biolum_tide, 4=celestial_twinkle, 5=solara_apex
uniform vec3 glow_tint : source_color = vec3(1.0, 0.85, 0.35);
uniform float carry_reel_up = 0.0; // 1.0 = reflect across rod diagonal so reel sits UP in open air over shoulder (never into chest/arm/backpack!)

vec3 srgb2lin(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec2 uv = (carry_reel_up > 0.5) ? vec2(1.0 - UV.y, 1.0 - UV.x) : UV;
	vec4 tex = texture(sprite_tex, uv, -0.70);
	float min_a = (glow_strength > 0.01) ? 0.14 : 0.48;
	if (tex.a < min_a) {
		discard;
	}

	// Contrast-Adaptive Sharpening inside opaque rod detail
	vec2 off = (1.0 / vec2(textureSize(sprite_tex, 0))) * 0.78;
	vec4 n = texture(sprite_tex, uv + vec2(0.0, -off.y), -0.70);
	vec4 s = texture(sprite_tex, uv + vec2(0.0,  off.y), -0.70);
	vec4 e = texture(sprite_tex, uv + vec2( off.x, 0.0), -0.70);
	vec4 w = texture(sprite_tex, uv + vec2(-off.x, 0.0), -0.70);
	float interior = step(0.82, tex.a) * step(0.82, n.a) * step(0.82, s.a) * step(0.82, e.a) * step(0.82, w.a);
	vec3 avg4 = (n.rgb + s.rgb + e.rgb + w.rgb) * 0.25;
	vec3 mn = min(tex.rgb, min(min(n.rgb, s.rgb), min(e.rgb, w.rgb)));
	vec3 mx = max(tex.rgb, max(max(n.rgb, s.rgb), max(e.rgb, w.rgb)));
	vec3 srgb = mix(tex.rgb, clamp(tex.rgb + (tex.rgb - avg4) * 0.52, mn * 0.92, min(vec3(1.0), mx * 1.06)), interior);

	// Diagonal length coordinate along the painted rod (0 = handle bottom-left -> 1 = tip top-right)
	float rod_t = clamp((uv.x + (1.0 - uv.y)) * 0.5, 0.0, 1.0);
	float maxc = max(srgb.r, max(srgb.g, srgb.b));
	float minc = min(srgb.r, min(srgb.g, srgb.b));
	float sat = (maxc > 0.001) ? ((maxc - minc) / maxc) : 0.0;
	float luma = dot(srgb, vec3(0.299, 0.587, 0.114));

	// Strip subtle white cutout halo on low-saturation semi-transparent silhouette edges of held/swinging tools!
	float edge_fringe = (1.0 - smoothstep(0.55, 0.95, tex.a)) * (1.0 - interior);
	float neutral_white = smoothstep(0.45, 0.85, luma) * (1.0 - smoothstep(0.10, 0.28, sat));
	if (edge_fringe > 0.01 && neutral_white > 0.05) {
		if (tex.a < 0.62) {
			discard;
		}
		srgb = mix(srgb, srgb * 0.35, edge_fringe * neutral_white);
	}

	// Subtle traveling metallic glint strictly on bright metallic highlights (T7+)
	if (metallic_sheen > 0.01) {
		float sheen = pow(clamp(sin(rod_t * 10.0 - TIME * 1.45) * 0.5 + 0.5, 0.0, 1.0), 8.0);
		float hi = smoothstep(0.42, 0.82, luma) * smoothstep(0.65, 0.95, tex.a);
		srgb = clamp(srgb + vec3(sheen * hi * metallic_sheen * 0.30), vec3(0.0), vec3(1.0));
	}

	// Animated prestige emission strictly on the rod's OWN painted bright energy / crystal / lightning / star pixels (Lv. 70–95: T15–T20)!
	vec3 emit = vec3(0.0);
	if (glow_strength > 0.01) {
		// Detect bright painted energy highlights, saturated energy edges, and luminous crystal/spark pixels
		float bright_energy = smoothstep(0.42, 0.80, maxc) * smoothstep(0.16, 0.48, sat) + smoothstep(0.74, 0.94, luma) * 0.90;
		// Crisp colored energy wisps around prestige tools glow cleanly — never low-saturation white anti-alias fringes!
		float wisp_aura = (1.0 - smoothstep(0.48, 0.96, tex.a)) * smoothstep(0.14, 0.45, tex.a) * smoothstep(0.18, 0.42, sat) * 1.25;
		float energy_mask = clamp(bright_energy + wisp_aura, 0.0, 1.0);

		// Living breathing in-and-out pulse + traveling energy surge along the rod shaft!
		float breathe = 0.40 + 0.60 * (0.5 + 0.5 * sin(TIME * 3.2 - rod_t * 6.5));
		float pulse = breathe;
		vec3 emit_col = mix(srgb, glow_tint, 0.42);

		if (fx_style > 1.5 && fx_style < 2.5) {
			// T15 Stormglass (Lv. 70): electric cyan arcs & sparks crackling/breathing in and out along the shaft!
			float spark = pow(0.5 + 0.5 * sin(TIME * 9.5 - rod_t * 15.0 + uv.x * 14.0), 3.0);
			float surge = 0.35 + 0.65 * (0.5 + 0.5 * sin(TIME * 4.4 - rod_t * 8.0));
			pulse = surge * 0.75 + spark * 1.25;
			emit_col = mix(srgb, vec3(0.26, 0.96, 1.0), 0.52);
		} else if (fx_style > 2.5 && fx_style < 3.5) {
			// T16 Sunforged (Lv. 75): warm molten golden-amber embers breathing in & out along the forged shaft!
			float ember = pow(0.5 + 0.5 * sin(TIME * 5.2 - rod_t * 10.5 + uv.y * 9.0), 2.2);
			pulse = 0.42 + ember * 1.15;
			emit_col = mix(srgb, vec3(1.0, 0.72, 0.18), 0.50);
		} else if (fx_style > 3.5 && fx_style < 4.5) {
			// T17 Grandmaster Aether (Lv. 80): arcane violet-gold rune surge breathing cleanly along the shaft!
			float rune_wave = 0.5 + 0.5 * sin(TIME * 4.2 - rod_t * 9.5);
			float crackle = pow(0.5 + 0.5 * sin(TIME * 8.4 + rod_t * 16.0), 3.0);
			pulse = 0.45 + rune_wave * 0.65 + crackle * 0.75;
			emit_col = mix(srgb, mix(vec3(0.82, 0.42, 1.0), vec3(1.0, 0.84, 0.36), rune_wave * 0.40), 0.52);
		} else if (fx_style > 4.5 && fx_style < 5.5) {
			// T18 Leviathan Spine (Lv. 85): deep ocean bioluminescent turquoise tide pulsing in & out!
			float tide = 0.5 + 0.5 * sin(TIME * 3.6 - rod_t * 8.0);
			float glint = pow(0.5 + 0.5 * sin(TIME * 7.8 + uv.x * 15.0), 3.0);
			pulse = 0.45 + tide * 0.75 + glint * 0.70;
			emit_col = mix(srgb, vec3(0.18, 0.98, 0.92), 0.54);
		} else if (fx_style > 5.5 && fx_style < 6.5) {
			// T19 Celestial Current (Lv. 90): twinkling silver-gold starlight & orbiting moon shimmer!
			float twink = pow(0.5 + 0.5 * sin(TIME * 6.8 + rod_t * 18.0 + uv.y * 12.0), 3.0);
			pulse = 0.50 + 0.45 * breathe + twink * 0.95;
			emit_col = mix(srgb, mix(vec3(0.84, 0.90, 1.0), vec3(1.0, 0.88, 0.42), twink * 0.45), 0.50);
		} else if (fx_style > 6.5 && fx_style < 7.5) {
			// T20 Solara Apex (Lv. 95): radiant pulsing gold & Waystone-cyan solar-aether surge across sun-crest & shaft!
			float wave = 0.5 + 0.5 * sin(TIME * 4.2 - rod_t * 9.0);
			float flare = pow(0.5 + 0.5 * sin(TIME * 8.6 + rod_t * 14.0), 3.0);
			pulse = 0.58 + wave * 0.65 + flare * 0.85;
			emit_col = mix(srgb, mix(vec3(1.0, 0.88, 0.36), vec3(0.28, 0.96, 1.0), wave * 0.52), 0.52);
		} else if (fx_style > 7.5) {
			// T18 Elderwood Titan Axe (Lv. 85): living emerald-jade Worldtree heart-crystal & forest rune surge!
			float heart = 0.5 + 0.5 * sin(TIME * 3.8 - rod_t * 8.5);
			float leaf_spark = pow(0.5 + 0.5 * sin(TIME * 7.6 + uv.x * 14.0 - uv.y * 10.0), 3.0);
			pulse = 0.48 + heart * 0.72 + leaf_spark * 0.78;
			emit_col = mix(srgb, mix(vec3(0.20, 0.96, 0.52), vec3(0.84, 0.98, 0.44), leaf_spark * 0.35), 0.54);
		}
		// Boost linear emission cleanly so every Lv.70-95 prestige rod visibly glows & breathes even in bright daylight!
		emit = srgb2lin(emit_col) * glow_strength * 2.15 * energy_mask * pulse;
	}

	if (NORMAL.z < 0.0) {
		NORMAL = -NORMAL;
	}
	ALBEDO = srgb2lin(srgb) * sprite_tint;
	BACKLIGHT = vec3(0.55);
	EMISSION = emit;
	ROUGHNESS = clamp(0.80 - metallic_sheen * 0.48, 0.22, 0.84);
	METALLIC = metallic_sheen * 0.45;
	ALPHA = tex.a;
}
