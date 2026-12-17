extends Control
class_name BattleVfxOverlay

# 60 FPS Canvas Attack Animation Engine faithfully ported from Wildbound's MoveVfxLayer.tsx!
# Renders all 16 move archetypes (burst, wave, leaf, spark, beam, slash, gust, rock,
# shadow, bite, peck, frost, spore, drain, buff, impact) + parabolic Aether Prism throw
# directly across the side-by-side JRPG BattleView arena!

var _effects: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

static func resolve_move_vfx(move_name: String, move_type: String) -> String:
	var n := move_name.to_lower()
	if "ember" in n or "flame" in n or "blaze" in n or "fire" in n or "burn" in n:
		return "burst"
	if "vine" in n or "leaf" in n or "petal" in n or "razor" in n or "root" in n:
		return "leaf"
	if "fang" in n or "bite" in n or "nibble" in n or "crunch" in n:
		return "bite"
	if "peck" in n or "beak" in n:
		return "peck"
	if "gust" in n or "wind" in n or "gale" in n or "wing" in n:
		return "gust"
	if "spore" in n or "pollen" in n or "puff" in n or "seed" in n:
		return "spore"
	if "tide" in n or "aqua" in n or "splash" in n or "water" in n or "wave" in n:
		return "wave"
	if "prism" in n or "ray" in n or "beam" in n or "pulse" in n or "shimmer" in n:
		return "beam"
	if "scratch" in n or "slice" in n or "slash" in n or "claw" in n:
		return "slash"
	if "spark" in n or "volt" in n or "thunder" in n or "shock" in n:
		return "spark"
	if "frost" in n or "ice" in n or "chill" in n:
		return "frost"
	if "rock" in n or "stone" in n or "mud" in n or "quake" in n:
		return "rock"
	if "shadow" in n or "void" in n or "hex" in n:
		return "shadow"
	if "drain" in n or "leech" in n or "siphon" in n:
		return "drain"
	match move_type:
		"Ember": return "burst"
		"Tide": return "wave"
		"Verdant": return "leaf"
		"Aether": return "beam"
		"Gale": return "gust"
		"Volt": return "spark"
		"Frost": return "frost"
		"Stone": return "rock"
		"Shadow": return "shadow"
		_: return "impact"

static func element_color(move_type: String) -> Color:
	match move_type:
		"Ember": return Color(1.0, 0.45, 0.16)
		"Tide": return Color(0.24, 0.78, 1.0)
		"Verdant": return Color(0.28, 0.88, 0.44)
		"Aether": return Color(0.76, 0.56, 1.0)
		"Gale": return Color(0.58, 0.94, 0.88)
		"Volt": return Color(1.0, 0.88, 0.24)
		"Frost": return Color(0.68, 0.94, 1.0)
		"Stone": return Color(0.84, 0.66, 0.42)
		"Shadow": return Color(0.64, 0.34, 0.92)
		_: return Color(0.98, 0.88, 0.62)

func play_move(vfx_type: String, move_type: String, from_pos: Vector2, to_pos: Vector2, supercharged: bool = false, duration: float = 0.58) -> void:
	_effects.append({
		"vfx": vfx_type,
		"col": element_color(move_type),
		"from": from_pos,
		"to": to_pos,
		"t": 0.0,
		"dur": duration,
		"surge": supercharged,
		"seed": randi() % 997,
	})
	queue_redraw()

func play_prism_throw(from_pos: Vector2, to_pos: Vector2, duration: float = 0.48) -> void:
	_effects.append({
		"vfx": "prism_throw",
		"col": Color(0.36, 0.88, 1.0),
		"from": from_pos,
		"to": to_pos,
		"t": 0.0,
		"dur": duration,
		"surge": false,
		"seed": randi() % 997,
	})
	queue_redraw()

func clear_all() -> void:
	_effects.clear()
	queue_redraw()

func _process(delta: float) -> void:
	if _effects.is_empty():
		return
	var kept: Array[Dictionary] = []
	for fx in _effects:
		fx["t"] = float(fx["t"]) + delta
		if float(fx["t"]) < float(fx["dur"]):
			kept.append(fx)
	_effects = kept
	queue_redraw()

func _draw() -> void:
	for fx in _effects:
		var p := clampf(float(fx["t"]) / maxf(0.01, float(fx["dur"])), 0.0, 1.0)
		var vfx: String = str(fx["vfx"])
		var col: Color = fx["col"]
		var a: Vector2 = fx["from"]
		var b: Vector2 = fx["to"]
		var surge: bool = bool(fx["surge"])
		var sd: float = float(fx["seed"])

		# Golden Aether Surge boost aura behind supercharged skills!
		if surge:
			var sa := sin(p * PI) * 0.55
			draw_arc(b, 35.0 + p * 115.0, 0.0, TAU, 36, Color(1.0, 0.86, 0.28, sa), 5.0, true)

		match vfx:
			"burst":
				_draw_burst(a, b, p, col, surge)
			"wave":
				_draw_wave(a, b, p, col)
			"leaf":
				_draw_leaf(a, b, p, col, sd)
			"beam":
				_draw_beam(a, b, p, col)
			"slash":
				_draw_slash(b, p, col)
			"bite":
				_draw_bite(b, p, col)
			"peck":
				_draw_peck(a, b, p, col)
			"gust":
				_draw_gust(a, b, p, col)
			"spore":
				_draw_spore(a, b, p, col, sd)
			"spark":
				_draw_spark(a, b, p, col, sd)
			"frost":
				_draw_frost(b, p, col)
			"rock":
				_draw_rock(a, b, p, col)
			"shadow":
				_draw_shadow(b, p, col)
			"drain":
				_draw_drain(a, b, p, col)
			"buff":
				_draw_buff(a, p, col)
			"prism_throw":
				_draw_prism_throw(a, b, p)
			_:
				_draw_impact(b, p, col)

func _draw_burst(a: Vector2, b: Vector2, p: float, col: Color, surge: bool) -> void:
	var scale_m := 1.25 if surge else 1.0
	if p < 0.45:
		var u := p / 0.45
		var pos := a.lerp(b, u) + Vector2(0.0, -sin(u * PI) * 58.0)
		for i in range(6):
			var tu := maxf(0.0, u - float(i) * 0.055)
			var tp := a.lerp(b, tu) + Vector2(0.0, -sin(tu * PI) * 58.0)
			var r := (24.0 - float(i) * 3.0) * scale_m
			draw_circle(tp, r, Color(col.r, col.g * 0.7, 0.12, (1.0 - float(i) * 0.14) * 0.72))
		draw_circle(pos, 26.0 * scale_m, Color(1.0, 0.56, 0.16, 0.92))
		draw_circle(pos, 14.0 * scale_m, Color(1.0, 0.95, 0.70, 0.98))
	else:
		var u := (p - 0.45) / 0.55
		var alpha := 1.0 - u
		draw_circle(b, (28.0 + u * 88.0) * scale_m, Color(1.0, 0.44, 0.12, alpha * 0.48))
		draw_circle(b, (18.0 + u * 48.0) * scale_m, Color(1.0, 0.86, 0.34, alpha * 0.78))
		draw_arc(b, (20.0 + u * 112.0) * scale_m, 0.0, TAU, 32, Color(1.0, 0.68, 0.22, alpha * 0.88), 6.0 * (1.0 - u * 0.5), true)
		for k in range(12):
			var ang := float(k) * (TAU / 12.0) + u * 0.45
			var rad := (22.0 + u * 110.0) * scale_m
			var ep := b + Vector2(cos(ang), sin(ang)) * rad + Vector2(0.0, -u * 26.0)
			draw_circle(ep, (7.5 - u * 4.5) * scale_m, Color(1.0, 0.82, 0.28, alpha))

func _draw_wave(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	var dir_s := 1.0 if b.x >= a.x else -1.0
	if p < 0.52:
		var u := p / 0.52
		var pos := a.lerp(b, u)
		for layer_i in range(3):
			var off := Vector2(-dir_s * float(layer_i) * 24.0, float(layer_i) * 6.0)
			var c := pos + off
			var ang0 := -1.15 if dir_s > 0.0 else (PI - 1.15)
			var ang1 := 1.15 if dir_s > 0.0 else (PI + 1.15)
			draw_arc(c, 42.0 - float(layer_i) * 6.0, ang0, ang1, 18, Color(col.r, col.g, 1.0, 0.88 - float(layer_i) * 0.22), 11.0 - float(layer_i) * 2.5, true)
			draw_arc(c + Vector2(dir_s * 6.0, 0.0), 40.0 - float(layer_i) * 6.0, ang0, ang1, 16, Color(0.90, 0.98, 1.0, 0.85 - float(layer_i) * 0.2), 4.0, true)
	else:
		var u := (p - 0.52) / 0.48
		var alpha := 1.0 - u
		draw_arc(b, 24.0 + u * 96.0, 0.0, TAU, 32, Color(0.32, 0.82, 1.0, alpha * 0.85), 7.0 * alpha, true)
		draw_arc(b, 14.0 + u * 66.0, 0.0, TAU, 28, Color(0.88, 0.98, 1.0, alpha * 0.90), 4.0 * alpha, true)
		for k in range(10):
			var ang := -PI + float(k) * (TAU / 10.0)
			var dp := b + Vector2(cos(ang) * (24.0 + u * 86.0), sin(ang) * (18.0 + u * 64.0) - sin(u * PI) * 22.0)
			draw_circle(dp, 6.5 * alpha + 1.5, Color(0.75, 0.95, 1.0, alpha))

func _draw_leaf(a: Vector2, b: Vector2, p: float, col: Color, sd: float) -> void:
	# Whipping emerald vine curve + spinning razor leaves!
	var vine_u := minf(1.0, p / 0.48)
	var fade := 1.0 - maxf(0.0, (p - 0.58) / 0.42)
	var pts := PackedVector2Array()
	var steps := 14
	for i in range(steps + 1):
		var s := (float(i) / float(steps)) * vine_u
		var pt := a.lerp(b, s)
		pt.y += sin(s * PI * 2.5 + p * 8.0) * 34.0 * sin(s * PI)
		pts.append(pt)
	if pts.size() >= 2:
		draw_polyline(pts, Color(0.16, 0.68, 0.28, fade * 0.92), 7.0, true)
		draw_polyline(pts, Color(0.62, 1.0, 0.56, fade * 0.85), 2.8, true)

	for k in range(7):
		var lu := clampf((p - float(k) * 0.045) / 0.62, 0.0, 1.0)
		if lu <= 0.0 or lu >= 1.0:
			continue
		var lp := a.lerp(b, lu) + Vector2(sin(lu * 9.0 + float(k) + sd) * 26.0, cos(lu * 7.0 + float(k)) * 28.0 - sin(lu * PI) * 30.0)
		var ang := lu * 12.0 + float(k)
		var fwd := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-fwd.y, fwd.x)
		var poly := PackedVector2Array([lp + fwd * 14.0, lp + perp * 6.5, lp - fwd * 14.0, lp - perp * 6.5])
		draw_colored_polygon(poly, Color(col.r, col.g, col.b, (1.0 - lu * 0.6) * 0.95))

	if p > 0.44:
		var iu := (p - 0.44) / 0.56
		draw_arc(b, 18.0 + iu * 76.0, 0.0, TAU, 24, Color(0.42, 0.96, 0.52, (1.0 - iu) * 0.85), 4.5, true)

func _draw_beam(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	var dir := (b - a).normalized()
	var perp := Vector2(-dir.y, dir.x)
	var reach := clampf(p / 0.30, 0.0, 1.0)
	var end_pt := a.lerp(b, reach)
	var alpha := sin(clampf(p, 0.0, 1.0) * PI)
	var thick := (26.0 + sin(p * 34.0) * 5.0) * alpha
	draw_line(a, end_pt, Color(col.r, col.g, col.b, alpha * 0.45), thick * 1.9, true)
	draw_line(a, end_pt, Color(col.r, col.g, col.b, alpha * 0.88), thick, true)
	draw_line(a, end_pt, Color(1.0, 0.98, 1.0, alpha * 0.96), thick * 0.42, true)
	for r_i in range(4):
		var ru := fposmod(p * 2.2 + float(r_i) * 0.25, 1.0)
		var rp := a.lerp(end_pt, ru)
		draw_line(rp - perp * (24.0 * alpha), rp + perp * (24.0 * alpha), Color(0.95, 0.92, 1.0, alpha * 0.72), 3.0, true)
	if reach > 0.85:
		draw_circle(b, 38.0 * alpha, Color(col.r, col.g, col.b, alpha * 0.55))
		draw_circle(b, 18.0 * alpha, Color(1.0, 1.0, 1.0, alpha * 0.90))

func _draw_slash(b: Vector2, p: float, col: Color) -> void:
	var alpha := 1.0 - maxf(0.0, (p - 0.55) / 0.45)
	var offsets := [Vector2(-26, -18), Vector2(0, 0), Vector2(26, 18)]
	for i in range(3):
		var su := clampf((p - float(i) * 0.09) / 0.32, 0.0, 1.0)
		if su <= 0.0:
			continue
		var c: Vector2 = b + offsets[i]
		var s0 := c + Vector2(-46.0, -48.0)
		var s1 := s0.lerp(c + Vector2(46.0, 48.0), su)
		draw_line(s0, s1, Color(col.r, col.g, col.b, alpha * 0.65), 11.0 * (1.0 - p * 0.4), true)
		draw_line(s0, s1, Color(1.0, 1.0, 1.0, alpha * 0.96), 4.5 * (1.0 - p * 0.35), true)

func _draw_bite(b: Vector2, p: float, col: Color) -> void:
	var clamp_u := sin(clampf(p / 0.60, 0.0, 1.0) * PI)
	var gap := lerpf(58.0, 6.0, clamp_u)
	var alpha := 1.0 - maxf(0.0, (p - 0.65) / 0.35)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		for ti in range(-2, 3):
			var tx: float = b.x + float(ti) * 20.0
			var base_y: float = b.y + side * (gap + absf(float(ti)) * 4.0)
			var tip_y: float = base_y - side * 26.0
			var tri := PackedVector2Array([
				Vector2(tx - 8.5, base_y),
				Vector2(tx + 8.5, base_y),
				Vector2(tx, tip_y),
			])
			draw_colored_polygon(tri, Color(1.0, 0.98, 0.92, alpha * 0.96))
	if p > 0.28:
		var cr := (p - 0.28) / 0.72
		draw_arc(b, 16.0 + cr * 78.0, 0.0, TAU, 24, Color(col.r, col.g, col.b, (1.0 - cr) * 0.85), 5.0, true)

func _draw_peck(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	var dir := (b - a).normalized()
	for i in range(3):
		var pu := clampf((p - float(i) * 0.16) / 0.28, 0.0, 1.0)
		if pu <= 0.0 or pu >= 1.0:
			continue
		var hit_c := b + Vector2(float(i - 1) * 18.0, float((i % 2) * 20 - 10))
		var tip := hit_c - dir * (1.0 - pu) * 70.0
		var tail := tip - dir * 36.0
		draw_line(tail, tip, Color(1.0, 0.96, 0.80, 1.0 - pu * 0.5), 6.0, true)
		if pu > 0.45:
			var sp := (pu - 0.45) / 0.55
			draw_arc(hit_c, 10.0 + sp * 42.0, 0.0, TAU, 16, Color(col.r, col.g, col.b, 1.0 - sp), 4.0, true)

func _draw_gust(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	var fade := sin(p * PI)
	for k in range(4):
		var pts := PackedVector2Array()
		var offset_y := (float(k) - 1.5) * 26.0
		for i in range(18):
			var s := float(i) / 17.0
			var u := clampf(p * 1.35 - (1.0 - s) * 0.45, 0.0, 1.0)
			var pt := a.lerp(b, u)
			pt.y += offset_y + sin(s * TAU * 2.0 + p * 14.0 + float(k)) * 18.0
			pts.append(pt)
		if pts.size() >= 2:
			draw_polyline(pts, Color(col.r, col.g, col.b, fade * 0.78), 5.0 - float(k) * 0.6, true)

func _draw_spore(a: Vector2, b: Vector2, p: float, col: Color, sd: float) -> void:
	for k in range(14):
		var u := clampf((p - float(k % 5) * 0.05) / 0.78, 0.0, 1.0)
		if u <= 0.0:
			continue
		var alpha := sin(u * PI)
		var pos := a.lerp(b, u) + Vector2(sin(u * 6.0 + float(k) * 1.7 + sd) * 34.0, cos(u * 5.0 + float(k) * 2.1) * 32.0 - 14.0)
		var rad := 7.0 + sin(u * PI) * 11.0
		draw_circle(pos, rad, Color(col.r, col.g, col.b, alpha * 0.52))
		draw_circle(pos, rad * 0.48, Color(0.95, 1.0, 0.76, alpha * 0.90))

func _draw_spark(a: Vector2, b: Vector2, p: float, col: Color, sd: float) -> void:
	var alpha := sin(p * PI)
	for bolt in range(2):
		var pts := PackedVector2Array([a])
		var segs := 8
		for i in range(1, segs):
			var u := float(i) / float(segs)
			var jitter := sin(float(i) * 17.3 + p * 48.0 + float(bolt) * 3.1 + sd) * 28.0
			pts.append(a.lerp(b, u) + Vector2(0.0, jitter))
		pts.append(b)
		draw_polyline(pts, Color(col.r, col.g, col.b, alpha * 0.85), 7.0, true)
		draw_polyline(pts, Color(1.0, 1.0, 0.92, alpha), 2.8, true)
	draw_circle(b, 22.0 + sin(p * PI) * 36.0, Color(1.0, 0.96, 0.62, alpha * 0.60))

func _draw_frost(b: Vector2, p: float, col: Color) -> void:
	var alpha := 1.0 - maxf(0.0, (p - 0.55) / 0.45)
	for k in range(6):
		var ang := float(k) * (TAU / 6.0) + p * 1.6
		var r := 20.0 + p * 68.0
		var tip := b + Vector2(cos(ang), sin(ang)) * r
		draw_line(b, tip, Color(col.r, col.g, 1.0, alpha * 0.90), 5.0, true)
		draw_line(b, tip, Color(1.0, 1.0, 1.0, alpha * 0.95), 2.0, true)
	draw_arc(b, 18.0 + p * 74.0, 0.0, TAU, 6, Color(0.75, 0.96, 1.0, alpha * 0.85), 4.0, true)

func _draw_rock(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	for k in range(4):
		var u := clampf((p - float(k) * 0.07) / 0.55, 0.0, 1.0)
		if u <= 0.0:
			continue
		var pos := a.lerp(b, u) + Vector2((float(k) - 1.5) * 14.0, -sin(u * PI) * (76.0 + float(k) * 12.0))
		var fade := 1.0 - maxf(0.0, (p - 0.68) / 0.32)
		draw_circle(pos, 15.0, Color(col.r * 0.65, col.g * 0.55, col.b * 0.45, fade))
		draw_circle(pos + Vector2(-3, -3), 10.0, Color(col.r, col.g, col.b, fade))
	if p > 0.48:
		var du := (p - 0.48) / 0.52
		draw_arc(b, 20.0 + du * 84.0, 0.0, TAU, 24, Color(0.85, 0.72, 0.50, (1.0 - du) * 0.80), 6.0, true)

func _draw_shadow(b: Vector2, p: float, col: Color) -> void:
	var alpha := sin(p * PI)
	draw_circle(b, 26.0 + p * 72.0, Color(0.12, 0.04, 0.22, alpha * 0.62))
	draw_arc(b, 22.0 + p * 84.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha * 0.92), 6.0, true)
	for k in range(8):
		var ang := float(k) * (TAU / 8.0) - p * 3.2
		var p0 := b + Vector2(cos(ang), sin(ang)) * (78.0 * (1.0 - p * 0.45))
		draw_line(p0, b, Color(col.r, col.g, col.b, alpha * 0.75), 4.0, true)

func _draw_drain(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	for k in range(7):
		var u := clampf((p - float(k) * 0.07) / 0.55, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var pos := b.lerp(a, u) + Vector2(0.0, sin(u * PI * 2.0 + float(k)) * 28.0)
		draw_circle(pos, 11.0, Color(col.r, col.g, col.b, 0.85))
		draw_circle(pos, 5.5, Color(1.0, 1.0, 0.85, 0.95))

func _draw_buff(a: Vector2, p: float, col: Color) -> void:
	var alpha := sin(p * PI)
	for k in range(3):
		var ry := a.y + 42.0 - p * 110.0 - float(k) * 22.0
		draw_arc(Vector2(a.x, ry), 44.0 + float(k) * 10.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha * 0.82), 4.0, true)

func _draw_impact(b: Vector2, p: float, col: Color) -> void:
	var alpha := 1.0 - p
	draw_circle(b, 18.0 + p * 54.0, Color(1.0, 0.96, 0.84, alpha * 0.65))
	draw_arc(b, 14.0 + p * 92.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha * 0.92), 6.0 * (1.0 - p * 0.4), true)
	for k in range(8):
		var ang := float(k) * (TAU / 8.0) + 0.25
		var p0 := b + Vector2(cos(ang), sin(ang)) * (14.0 + p * 22.0)
		var p1 := b + Vector2(cos(ang), sin(ang)) * (36.0 + p * 74.0)
		draw_line(p0, p1, Color(1.0, 0.92, 0.65, alpha), 4.5, true)

func _draw_prism_throw(a: Vector2, b: Vector2, p: float) -> void:
	var pos := a.lerp(b, p) + Vector2(0.0, -sin(p * PI) * 135.0)
	for i in range(6):
		var tu := maxf(0.0, p - float(i) * 0.045)
		var tp := a.lerp(b, tu) + Vector2(0.0, -sin(tu * PI) * 135.0)
		draw_circle(tp, 12.0 - float(i) * 1.6, Color(0.38, 0.88, 1.0, 0.55 - float(i) * 0.08))
	var ang := p * 14.0
	var r := 18.0
	var pts := PackedVector2Array([
		pos + Vector2(cos(ang), sin(ang)) * r,
		pos + Vector2(cos(ang + PI * 0.5), sin(ang + PI * 0.5)) * (r * 0.72),
		pos + Vector2(cos(ang + PI), sin(ang + PI)) * r,
		pos + Vector2(cos(ang + PI * 1.5), sin(ang + PI * 1.5)) * (r * 0.72),
	])
	draw_colored_polygon(pts, Color(0.42, 0.92, 1.0, 0.96))
	draw_circle(pos, 7.0, Color(1.0, 1.0, 1.0, 0.98))
