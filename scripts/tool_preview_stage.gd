extends Control
class_name ToolPreviewStage

# Live Animated In-Game Tool Showcase Stage
# Renders genuine soft radial bloom halos, pulsing blade/core energy auras, animated metallic/arcane
# light sweeps, and rising luminous glowing embers/starlight wisps matching each tier's in-game VFX!

var tool_tex: Texture2D = null
var tier: int = 1
var accent: Color = Color(0.84, 0.72, 0.42)
var tool_id: String = ""
var is_apex: bool = false
var _t: float = 0.0
var _motes: Array[Dictionary] = []

static var _glow_orb_tex: ImageTexture = null
static var _flare_tex: ImageTexture = null

static func _get_glow_orb_tex() -> ImageTexture:
	if _glow_orb_tex != null:
		return _glow_orb_tex
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - r, 0.0, 1.0), 2.35)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_glow_orb_tex = ImageTexture.create_from_image(img)
	return _glow_orb_tex

static func _get_flare_tex() -> ImageTexture:
	if _flare_tex != null:
		return _flare_tex
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var ax := absf(dx)
			var ay := absf(dy)
			var ray_h := exp(-ay * 18.0) * clampf(1.0 - ax * 1.05, 0.0, 1.0)
			var ray_v := exp(-ax * 18.0) * clampf(1.0 - ay * 1.05, 0.0, 1.0)
			var core := exp(-r * 5.2) * 0.92
			var halo := pow(clampf(1.0 - r, 0.0, 1.0), 2.8) * 0.45
			var v := clampf(ray_h + ray_v + core + halo, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, v))
	_flare_tex = ImageTexture.create_from_image(img)
	return _flare_tex

func configure(tex: Texture2D, p_tier: int, p_accent: Color, p_id: String) -> void:
	tool_tex = tex
	tier = clampi(p_tier, 1, 20)
	accent = p_accent
	tool_id = p_id
	is_apex = ("apex" in p_id or "sovereign" in p_id or tier >= 20)
	_motes.clear()
	var mote_cnt := 10 if tier < 7 else (18 if tier < 13 else (28 if tier < 19 else 38))
	for i in range(mote_cnt):
		_motes.append({
			"ang": (TAU * float(i)) / float(mote_cnt) + randf_range(-0.22, 0.22),
			"rad": randf_range(34.0, 108.0),
			"spd": randf_range(0.50, 1.45) * (1.0 if i % 2 == 0 else -1.0),
			"sz": randf_range(8.0, 22.0) if tier >= 13 else randf_range(5.0, 13.0),
			"phase": randf() * TAU,
			"rise": randf(),
			"drift_x": randf_range(-0.85, 0.85),
			"is_star": (i % 3 == 0),
		})
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	queue_redraw()

func _draw_soft_glow(pos: Vector2, radius: float, col: Color, use_flare: bool = false) -> void:
	var tex := _get_flare_tex() if use_flare else _get_glow_orb_tex()
	draw_texture_rect(tex, Rect2(pos - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0)), false, col)

func _draw() -> void:
	var sz := size
	var c := sz * 0.5
	var base_r := minf(sz.x, sz.y) * 0.44
	var tier_t := clampf(float(tier - 1) / 19.0, 0.0, 1.0)
	var bob_y := sin(_t * 2.1) * 6.0
	var tilt := sin(_t * 1.35) * 0.05
	var draw_pos := c + Vector2(0.0, bob_y - 6.0)

	# Secondary prismatic color for Celestial/Solara Apex tiers!
	var sec_col := Color(0.42, 0.96, 1.0) if is_apex else accent.lightened(0.32)

	# 1. Lush Layered Radial Atmospheric Glow Bloom (scales smoothly from subtle sheen to blazing legendary aura!)
	var pulse1 := 0.84 + sin(_t * 2.6) * 0.16
	var pulse2 := 0.82 + cos(_t * 3.8 + 1.1) * 0.18
	var aura_strength := lerpf(0.14, 0.72, tier_t)
	_draw_soft_glow(draw_pos, base_r * 1.38 * pulse1, Color(accent.r, accent.g, accent.b, aura_strength * 0.42))
	_draw_soft_glow(draw_pos, base_r * 0.95 * pulse2, Color(accent.r, accent.g, accent.b, aura_strength * 0.65))
	if tier >= 10:
		_draw_soft_glow(draw_pos, base_r * 0.62 * pulse1, Color(sec_col.r, sec_col.g, sec_col.b, aura_strength * 0.62))
	if is_apex:
		# Prismatic Solara Apex dual-hue living energy aura!
		var orbit_off := Vector2(cos(_t * 1.6) * 18.0, sin(_t * 1.6) * 14.0)
		_draw_soft_glow(draw_pos + orbit_off, base_r * 0.86, Color(1.0, 0.86, 0.34, 0.38 * pulse1))
		_draw_soft_glow(draw_pos - orbit_off, base_r * 0.82, Color(0.34, 0.92, 1.0, 0.36 * pulse2))

	# 2. Ground Display Pedestal Ellipse with Soft Reflected Aura
	var ped_c := Vector2(c.x, sz.y - 30.0)
	var ped_pts := PackedVector2Array()
	for s in range(32):
		var a := (TAU * float(s)) / 32.0
		ped_pts.append(ped_c + Vector2(cos(a) * 82.0, sin(a) * 16.0))
	draw_colored_polygon(ped_pts, Color(0.05, 0.04, 0.03, 0.72))
	draw_texture_rect(_get_glow_orb_tex(), Rect2(ped_c - Vector2(96.0, 24.0), Vector2(192.0, 48.0)), false, Color(accent.r, accent.g, accent.b, 0.22 + tier_t * 0.28))
	draw_polyline(ped_pts + PackedVector2Array([ped_pts[0]]), Color(accent.r, accent.g, accent.b, 0.42 + tier_t * 0.35), 1.8, true)

	# 3. Subtle Soft Rotating Arcane Halo Rings for Tier 13+
	if tier >= 13:
		var r_outer := base_r * 0.84
		var rot1 := _t * 0.55
		draw_arc(draw_pos, r_outer, rot1, rot1 + TAU * 0.72, 40, Color(accent.r, accent.g, accent.b, 0.36 + sin(_t * 2.8) * 0.14), 2.0, true)
		if tier >= 17:
			var r_inner := base_r * 0.64
			var rot2 := -_t * 0.85
			draw_arc(draw_pos, r_inner, rot2, rot2 + TAU * 0.60, 36, Color(sec_col.r, sec_col.g, sec_col.b, 0.42 + cos(_t * 3.4) * 0.14), 1.8, true)

	# 4. Floating High-Res Tool Sprite WITH True Multi-Pass Luminous Outline Bloom & Live Shimmer Pulse!
	if tool_tex != null:
		var tw := float(tool_tex.get_width())
		var th := float(tool_tex.get_height())
		var max_dim := minf(sz.x, sz.y) * 0.72
		var sc := max_dim / maxf(1.0, maxf(tw, th))
		var dw := tw * sc
		var dh := th * sc

		# Multi-offset soft glowing silhouette bloom right around the entire tool contour (looks just like in-game emission bloom!)
		if tier >= 5:
			var glow_passes := 2 if tier < 13 else 3
			var bloom_base := clampf(0.18 + tier_t * 0.44, 0.18, 0.66) * (0.85 + sin(_t * 3.4) * 0.15)
			for gp in range(glow_passes):
				var spread := 3.0 + float(gp) * 3.2
				var ga := bloom_base / float(gp + 1) * 0.52
				var gcol := Color(accent.r, accent.g, accent.b, ga)
				for off_v in [Vector2(-spread, 0), Vector2(spread, 0), Vector2(0, -spread), Vector2(0, spread)]:
					draw_set_transform(draw_pos + off_v, tilt, Vector2(1.02 + float(gp) * 0.025, 1.02 + float(gp) * 0.025))
					draw_texture_rect(tool_tex, Rect2(-dw * 0.5, -dh * 0.5, dw, dh), false, gcol)

		# Primary crisp tool sprite
		draw_set_transform(draw_pos, tilt, Vector2.ONE)
		draw_texture_rect(tool_tex, Rect2(-dw * 0.5, -dh * 0.5, dw, dh), false, Color.WHITE)

		# Live animated radiant energy shimmer pulse across the tool head/blade!
		if tier >= 8:
			var shim := pow(sin(_t * 2.8) * 0.5 + 0.5, 2.0)
			var shim_a := (0.12 + tier_t * 0.26) * shim
			draw_texture_rect(tool_tex, Rect2(-dw * 0.5, -dh * 0.5, dw, dh), false, Color(sec_col.r, sec_col.g, sec_col.b, shim_a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Radiant glint flare sitting right on the tool's upper blade/gem core!
		if tier >= 11:
			var gem_pos := draw_pos + Vector2(dw * 0.14, -dh * 0.16).rotated(tilt)
			var flare_r := (26.0 + tier_t * 36.0) * (0.78 + sin(_t * 4.4) * 0.22)
			_draw_soft_glow(gem_pos, flare_r, Color(sec_col.r, sec_col.g, sec_col.b, 0.55 + tier_t * 0.30), true)
			_draw_soft_glow(gem_pos, flare_r * 0.45, Color(1.0, 0.99, 0.92, 0.85), true)

	# 5. Live Rising Luminous Embers, Glowing Wisps & Soft Starlight Sparkles!
	for m in _motes:
		var ph := float(m["phase"])
		var rad := float(m["rad"]) * (minf(sz.x, sz.y) / 260.0)
		var msz := float(m["sz"])
		var cycle := fmod(float(m["rise"]) + _t * (0.28 + tier_t * 0.20), 1.0)
		var fade_e := sin(cycle * PI)
		if tier >= 15 or is_apex:
			var use_orbit := bool(m["is_star"])
			var pos := Vector2.ZERO
			if use_orbit:
				var ang := float(m["ang"]) + _t * float(m["spd"]) * 0.85
				pos = draw_pos + Vector2(cos(ang) * rad, sin(ang) * rad * 0.64)
				var twk := 0.45 + sin(_t * 4.6 + ph) * 0.45
				var col_s := Color(1.0, 0.94, 0.58, twk) if (int(ph * 10.0) % 2 == 0) else Color(0.52, 0.96, 1.0, twk)
				_draw_soft_glow(pos, msz * 1.15, col_s, true)
			else:
				var sx := c.x + float(m["drift_x"]) * base_r * 0.88 + sin(_t * 2.1 + ph) * 14.0
				var sy := (sz.y - 28.0) - cycle * (sz.y - 44.0)
				pos = Vector2(sx, sy)
				_draw_soft_glow(pos, msz * 1.1, Color(accent.r, accent.g, accent.b, fade_e * 0.78), false)
				_draw_soft_glow(pos, msz * 0.42, Color(1.0, 0.98, 0.90, fade_e * 0.92), false)
		elif tier >= 7:
			var sx := c.x + float(m["drift_x"]) * base_r * 0.78 + sin(_t * 1.8 + ph) * 10.0
			var sy := (sz.y - 30.0) - cycle * (sz.y - 52.0)
			var pos := Vector2(sx, sy)
			_draw_soft_glow(pos, msz * 0.95, Color(accent.r, accent.g, accent.b, fade_e * 0.68), false)
			_draw_soft_glow(pos, msz * 0.36, Color(1.0, 0.98, 0.88, fade_e * 0.85), false)
		else:
			var ang := float(m["ang"]) + _t * float(m["spd"]) * 0.6
			var pos := draw_pos + Vector2(cos(ang) * rad * 0.8, sin(ang) * rad * 0.65)
			var twk := 0.25 + sin(_t * 3.0 + ph) * 0.20
			_draw_soft_glow(pos, msz * 0.75, Color(accent.r, accent.g, accent.b, twk), false)
