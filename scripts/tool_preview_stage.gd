extends Control
class_name ToolPreviewStage

var tool_tex: Texture2D = null
var tier: int = 1
var accent: Color = Color(0.84, 0.72, 0.42)
var tool_id: String = ""
var is_apex: bool = false
var _t: float = 0.0
var _motes: Array[Dictionary] = []

func configure(tex: Texture2D, p_tier: int, p_accent: Color, p_id: String) -> void:
	tool_tex = tex
	tier = clampi(p_tier, 1, 20)
	accent = p_accent
	tool_id = p_id
	is_apex = ("apex" in p_id or "sovereign" in p_id or tier >= 20)
	_motes.clear()
	var mote_cnt := 8 if tier < 7 else (14 if tier < 13 else (22 if tier < 19 else 28))
	for i in range(mote_cnt):
		_motes.append({
			"ang": (TAU * float(i)) / float(mote_cnt) + randf_range(-0.2, 0.2),
			"rad": randf_range(52.0, 108.0),
			"spd": randf_range(0.45, 1.35) * (1.0 if i % 2 == 0 else -1.0),
			"sz": randf_range(2.2, 5.4),
			"phase": randf() * TAU,
			"rise": randf(),
		})
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	queue_redraw()

func _draw_star(pos: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(8):
		var a := (TAU * float(i)) / 8.0
		var rad := r if i % 2 == 0 else r * 0.36
		pts.append(pos + Vector2(cos(a) * rad, sin(a) * rad))
	draw_colored_polygon(pts, col)

func _draw() -> void:
	var sz := size
	var c := sz * 0.5
	var base_r := minf(sz.x, sz.y) * 0.42

	# 1. Deep velvet pedestal radial vignette glow
	for ring_i in range(5):
		var frac := 1.0 - float(ring_i) / 5.0
		var r := base_r * (0.45 + frac * 0.65)
		var pulse := 0.85 + sin(_t * 2.4 + float(ring_i) * 0.7) * 0.15
		var glow_a := (0.045 + float(tier) * 0.0045) * (1.0 - frac * 0.55) * pulse
		draw_circle(c, r, Color(accent.r, accent.g, accent.b, clampf(glow_a, 0.02, 0.26)))

	# 2. Ground display pedestal ellipse beneath the floating tool
	var ped_c := Vector2(c.x, sz.y - 34.0)
	var ped_pts := PackedVector2Array()
	for s in range(32):
		var a := (TAU * float(s)) / 32.0
		ped_pts.append(ped_c + Vector2(cos(a) * 82.0, sin(a) * 18.0))
	draw_colored_polygon(ped_pts, Color(0.05, 0.04, 0.03, 0.72))
	draw_polyline(ped_pts + PackedVector2Array([ped_pts[0]]), Color(accent.r, accent.g, accent.b, 0.42), 2.0, true)

	# 3. Tier 13+ Rotating Runic Aura Ring behind the tool!
	if tier >= 13:
		var r_outer := base_r * 0.84
		var rot1 := _t * 0.55
		var ring_col := Color(accent.r, accent.g, accent.b, 0.45 + sin(_t * 3.0) * 0.14)
		draw_arc(c, r_outer, rot1, rot1 + TAU * 0.78, 36, ring_col, 2.4, true)
		if tier >= 16:
			var r_inner := base_r * 0.64
			var rot2 := -_t * 0.85
			var col2 := Color(1.0, 0.88, 0.42, 0.55) if is_apex else Color(accent.r, accent.g, accent.b, 0.52)
			draw_arc(c, r_inner, rot2, rot2 + TAU * 0.65, 32, col2, 2.2, true)
		if is_apex:
			# Prismatic Solara Apex dual starburst rays!
			for ray_i in range(8):
				var ra := _t * 0.42 + (TAU * float(ray_i)) / 8.0
				var r_len := base_r * (0.72 + sin(_t * 3.2 + float(ray_i)) * 0.14)
				var p0 := c + Vector2(cos(ra), sin(ra)) * 24.0
				var p1 := c + Vector2(cos(ra), sin(ra)) * r_len
				var rc := Color(1.0, 0.90, 0.40, 0.34) if ray_i % 2 == 0 else Color(0.42, 0.96, 1.0, 0.34)
				draw_line(p0, p1, rc, 3.0, true)

	# 4. Floating In-Game High-Res Tool Sprite with gentle showcase sway & breathing!
	var bob_y := sin(_t * 2.1) * 6.5
	var tilt := sin(_t * 1.35) * 0.055
	var draw_pos := c + Vector2(0.0, bob_y - 6.0)
	if tool_tex != null:
		var tw := float(tool_tex.get_width())
		var th := float(tool_tex.get_height())
		var max_dim := minf(sz.x, sz.y) * 0.72
		var sc := max_dim / maxf(1.0, maxf(tw, th))
		var dw := tw * sc
		var dh := th * sc
		# Soft tier aura rim bloom behind sprite for mid-to-legendary tiers
		if tier >= 7:
			var bloom_a := clampf(0.16 + float(tier - 7) * 0.025, 0.16, 0.52)
			draw_set_transform(draw_pos, tilt, Vector2(1.06, 1.06))
			draw_texture_rect(tool_tex, Rect2(-dw * 0.5, -dh * 0.5, dw, dh), false, Color(accent.r, accent.g, accent.b, bloom_a))
		draw_set_transform(draw_pos, tilt, Vector2.ONE)
		draw_texture_rect(tool_tex, Rect2(-dw * 0.5, -dh * 0.5, dw, dh), false, Color.WHITE)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 5. Live Animated Tier Particles (embers, arcane sparks, orbiting starlight!)
	for m in _motes:
		var ph := float(m["phase"])
		var ang := float(m["ang"]) + _t * float(m["spd"])
		var rad := float(m["rad"]) * (minf(sz.x, sz.y) / 260.0)
		var msz := float(m["sz"])
		var pos := Vector2.ZERO
		var alpha := 0.55 + sin(_t * 3.4 + ph) * 0.35
		if tier >= 19 or is_apex:
			# Orbiting starlight constellations (Celestial & Solara Apex!)
			pos = draw_pos + Vector2(cos(ang) * rad, sin(ang) * rad * 0.62)
			var scol := Color(1.0, 0.94, 0.56, alpha) if (int(ph * 10.0) % 2 == 0) else Color(0.56, 0.96, 1.0, alpha)
			_draw_star(pos, msz * 1.45, scol)
		elif tier >= 13:
			# Rising arcane/ember wisps!
			var cycle := fmod(float(m["rise"]) + _t * 0.34, 1.0)
			var sx := c.x + cos(ph * 3.0 + _t * 1.2) * (rad * 0.72)
			var sy := (sz.y - 34.0) - cycle * (sz.y - 60.0)
			pos = Vector2(sx, sy)
			var fade_e := sin(cycle * PI)
			draw_circle(pos, msz * 0.95, Color(accent.r, accent.g, accent.b, fade_e * 0.85))
			draw_circle(pos, msz * 0.45, Color(1.0, 0.98, 0.88, fade_e * 0.95))
		else:
			# Subtle forge shimmer motes for lower/mid tiers
			pos = draw_pos + Vector2(cos(ang) * rad * 0.85, sin(ang) * rad * 0.68)
			draw_circle(pos, msz * 0.55, Color(accent.r, accent.g, accent.b, alpha * 0.42))
