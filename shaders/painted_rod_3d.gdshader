shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;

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
	if (tex.a < 0.02) {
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

	// Subtle traveling metallic glint strictly on bright metallic highlights (T7+)
	if (metallic_sheen > 0.01) {
		float sheen = pow(clamp(sin(rod_t * 10.0 - TIME * 1.45) * 0.5 + 0.5, 0.0, 1.0), 8.0);
		float hi = smoothstep(0.42, 0.82, luma) * smoothstep(0.65, 0.95, tex.a);
		srgb = clamp(srgb + vec3(sheen * hi * metallic_sheen * 0.30), vec3(0.0), vec3(1.0));
	}

	// Animated prestige emission strictly on the rod's OWN painted bright energy / crystal / lightning / star pixels!
	vec3 emit = vec3(0.0);
	if (glow_strength > 0.01) {
		// Detect bright painted energy highlights (vivid saturated glow OR luminous crystal/star cores)
		float bright_energy = smoothstep(0.50, 0.84, maxc) * smoothstep(0.20, 0.54, sat) + smoothstep(0.80, 0.96, luma) * 0.95;
		// Pure un-premultiplied glowing sparkles/wisps (soft alpha pixels) glow cleanly without dark edges!
		float wisp_aura = (1.0 - smoothstep(0.55, 0.96, tex.a)) * smoothstep(0.06, 0.45, tex.a) * 1.15;
		float energy_mask = clamp(bright_energy + wisp_aura, 0.0, 1.0);

		float pulse = 0.72 + 0.28 * sin(TIME * 3.4 - rod_t * 7.5);
		vec3 emit_col = mix(srgb, glow_tint, 0.28);
		if (fx_style > 1.5 && fx_style < 2.5) {
			// T14 Stormglass: crackling electric lightning surge inside the painted cyan lightning arcs!
			float bolt = pow(abs(sin(TIME * 10.5 - rod_t * 16.0)), 3.0) * 0.65 + pow(abs(sin(TIME * 16.0 + UV.x * 22.0)), 5.0) * 0.35;
			pulse = 0.58 + bolt * 1.05;
		} else if (fx_style > 2.5 && fx_style < 3.5) {
			// T18 Leviathan Spine: smooth ocean bioluminescent pulse along painted turquoise fin-gems & reel!
			pulse = 0.68 + 0.44 * sin(TIME * 2.8 - rod_t * 6.5);
		} else if (fx_style > 3.5 && fx_style < 4.5) {
			// T19 Celestial Current: twinkling starlight pulse inside the painted stars, orbiting rings & crescent moon!
			float twink = pow(abs(sin(TIME * 5.8 + rod_t * 18.0 + UV.y * 11.0)), 4.0);
			pulse = 0.65 + twink * 0.78;
		} else if (fx_style > 4.5) {
			// T20 Solara Apex: radiant pulsing gold & Waystone-cyan shimmer across the sun-crest & crystal reel!
			float wave = sin(TIME * 3.8 - rod_t * 8.5) * 0.5 + 0.5;
			pulse = 0.80 + 0.42 * wave;
			emit_col = mix(srgb, mix(vec3(1.0, 0.88, 0.38), vec3(0.32, 0.95, 1.0), wave * 0.45), 0.30);
		}
		emit = srgb2lin(emit_col) * glow_strength * energy_mask * pulse;
	}

	ALBEDO = srgb2lin(srgb) * sprite_tint;
	EMISSION = emit;
	ROUGHNESS = clamp(0.80 - metallic_sheen * 0.48, 0.22, 0.84);
	METALLIC = metallic_sheen * 0.45;
	ALPHA = tex.a;
}
