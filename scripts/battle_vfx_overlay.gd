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

static func resolve_move_vfx(move_name: String, move_type: String, explicit_vfx: String = "") -> String:
	if not explicit_vfx.is_empty():
		return explicit_vfx
	var n := move_name.to_lower()
	if "growl" in n: return "growl"
	if "glare" in n or "taunt" in n: return "glare"
	if "guard" in n or "curl" in n or "shield" in n: return "shield"
	if "rally" in n or "focus" in n: return "rally"
	if "swift" in n or "step" in n: return "haste"
	if "smoke" in n or "ash" in n: return "smoke"
	if "lullaby" in n: return "lullaby"
	if "vortex" in n or "whirl" in n: return "vortex"
	if "caldera" in n or "eruption" in n: return "eruption"
	if ("ember" in n or "sear" in n or "flame" in n) and "bite" in n: return "ember_bite"
	if "pounce" in n: return "pounce"
	if "tackle" in n or "bump" in n: return "tackle"
	if "ember" in n or "flame" in n or "blaze" in n or "fire" in n or "burn" in n or "magma" in n:
		return "burst"
	if "vine" in n or "leaf" in n or "petal" in n or "razor" in n or "root" in n or "sylvan" in n:
		return "leaf"
	if "fang" in n or "bite" in n or "nibble" in n or "crunch" in n:
		return "bite"
	if "peck" in n or "beak" in n:
		return "peck"
	if "gust" in n or "wind" in n or "gale" in n or "wing" in n:
		return "gust"
	if "spore" in n or "pollen" in n or "puff" in n or "seed" in n:
		return "spore"
	if "tide" in n or "aqua" in n or "splash" in n or "water" in n or "wave" in n or "reef" in n or "abyssal" in n:
		return "wave"
	if "prism" in n or "ray" in n or "beam" in n or "pulse" in n or "shimmer" in n or "gleam" in n:
		return "beam"
	if "scratch" in n or "slice" in n or "slash" in n or "claw" in n or "swipe" in n:
		return "slash"
	if "spark" in n or "volt" in n or "thunder" in n or "shock" in n:
		return "spark"
	if "frost" in n or "ice" in n or "chill" in n:
		return "frost"
	if "rock" in n or "stone" in n or "mud" in n or "quake" in n:
		return "rock"
	if "shadow" in n or "void" in n or "hex" in n:
		return "shadow"
	if "drain" in n or "leech" in n or "siphon" in n or "sap" in n:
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
			"supernova":
				_draw_supernova(a, b, p, surge)
			"maelstrom":
				_draw_maelstrom(b, p, surge)
			"worldbloom":
				_draw_worldbloom(a, b, p, surge)
			"obsidian_guard":
				_draw_obsidian_guard(a, p)
			"tide_barrier":
				_draw_tide_barrier(a, p)
			"root_ward":
				_draw_root_ward(a, p)
			"ember_dash":
				_draw_ember_dash(a, b, p)
			"aqua_jet":
				_draw_aqua_jet(a, b, p)
			"abyssal_bite":
				_draw_abyssal_bite(b, p)
			"overdrive":
				_draw_overdrive(a, p)
			"meteor":
				_draw_meteor(b, p, surge)
			"inferno_vortex":
				_draw_inferno_vortex(b, p, surge)
			"tsunami":
				_draw_tsunami(a, b, p, surge)
			"thorn_barrage":
				_draw_thorn_barrage(a, b, p, sd)
			"aether_nova":
				_draw_aether_nova(b, p, surge)
			"tail_flick":
				_draw_tail_flick(a, b, p)
			"dust_kick":
				_draw_dust_kick(a, b, p, sd)
			"burrow_ambush":
				_draw_burrow_ambush(a, b, p, sd)
			"chirp":
				_draw_chirp(a, b, p, col)
			"feather_fluff":
				_draw_feather_fluff(a, b, p, sd)
			"sky_plunge":
				_draw_sky_plunge(a, b, p)
			"cotton_fluff":
				_draw_cotton_fluff(a, p, sd)
			"root_snare":
				_draw_root_snare(b, p, sd)
			"pollen_drift":
				_draw_pollen_drift(a, b, p, sd)
			"dew_trail":
				_draw_dew_trail(a, b, p, sd)
			"prism_shroud":
				_draw_prism_shroud(a, p)
			"crystal_snap":
				_draw_crystal_snap(a, b, p, sd)
			"cobble_roll":
				_draw_cobble_roll(a, b, p)
			"cinder_wisp":
				_draw_cinder_wisp(a, b, p, sd)
			"tackle":
				_draw_tackle(a, b, p, col, false)
			"pounce":
				_draw_tackle(a, b, p, Color(1.0, 0.90, 0.42), true)
			"growl":
				_draw_growl(a, b, p)
			"glare":
				_draw_glare(a, b, p)
			"shield":
				_draw_shield(a, p, col)
			"rally":
				_draw_rally(a, p, Color(1.0, 0.80, 0.24))
			"haste":
				_draw_haste(a, p, Color(0.36, 0.92, 0.96))
			"smoke":
				_draw_smoke(a, b, p, sd)
			"ember_bite":
				_draw_ember_bite(b, p)
			"vortex":
				_draw_vortex(b, p, col)
			"eruption":
				_draw_eruption(b, p, surge)
			"lullaby":
				_draw_lullaby(a, b, p, sd)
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

func _draw_chevron(center: Vector2, dir_up: bool, sz: float, col: Color, width: float = 4.0) -> void:
	var sy := -1.0 if dir_up else 1.0
	var p0 := center + Vector2(-sz, -sy * sz * 0.55)
	var p1 := center + Vector2(0.0, sy * sz * 0.55)
	var p2 := center + Vector2(sz, -sy * sz * 0.55)
	draw_line(p0, p1, col, width, true)
	draw_line(p1, p2, col, width, true)

func _draw_tackle(a: Vector2, b: Vector2, p: float, col: Color, is_fast: bool) -> void:
	var dir := (b - a).normalized()
	var perp := Vector2(-dir.y, dir.x)
	# 1. Speed dash streaks from attacker toward target!
	if p < 0.50:
		var u := p / 0.50
		for i in range(5 if is_fast else 3):
			var lat := (float(i) - (2.0 if is_fast else 1.0)) * 18.0
			var head := a.lerp(b, minf(1.0, u * 1.15)) + perp * lat
			var tail := head - dir * (74.0 if is_fast else 46.0)
			draw_line(tail, head, Color(col.r, col.g, col.b, (1.0 - u * 0.35) * 0.78), 5.0 if is_fast else 4.0, true)
		# Dust kick behind attacker
		for d in range(3):
			var dp := a - dir * (18.0 + u * 36.0) + Vector2(float(d - 1) * 14.0, 26.0 - u * 14.0)
			draw_circle(dp, (11.0 - u * 5.0), Color(0.86, 0.80, 0.68, (1.0 - u) * 0.55))
	# 2. Crisp impact shockburst on contact!
	if p >= 0.34:
		var iu := clampf((p - 0.34) / 0.66, 0.0, 1.0)
		var alpha := 1.0 - iu
		draw_circle(b, 14.0 + iu * 48.0, Color(1.0, 0.96, 0.84, alpha * 0.62))
		draw_arc(b, 16.0 + iu * 82.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha * 0.92), 5.5 * (1.0 - iu * 0.45), true)
		for k in range(8):
			var ang := float(k) * (TAU / 8.0) + (0.4 if is_fast else 0.15)
			draw_line(b + Vector2(cos(ang), sin(ang)) * (14.0 + iu * 18.0), b + Vector2(cos(ang), sin(ang)) * (36.0 + iu * 66.0), Color(1.0, 0.94, 0.70, alpha), 4.2, true)

func _draw_growl(a: Vector2, b: Vector2, p: float) -> void:
	# Concentric amber soundwaves pulsing out from caster toward enemy + red ATK-down chevrons on enemy!
	var dir := (b - a).normalized()
	var base_ang := atan2(dir.y, dir.x)
	for i in range(4):
		var u := clampf((p - float(i) * 0.11) / 0.58, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var c := a.lerp(b, u * 0.82)
		var rad := 22.0 + u * 58.0
		var alpha := sin(u * PI)
		draw_arc(c, rad, base_ang - 0.85, base_ang + 0.85, 18, Color(1.0, 0.72, 0.28, alpha * 0.90), 5.0 * (1.0 - u * 0.35), true)
		draw_arc(c, rad - 8.0, base_ang - 0.65, base_ang + 0.65, 14, Color(1.0, 0.95, 0.78, alpha * 0.75), 2.5, true)
	if p > 0.42:
		var du := (p - 0.42) / 0.58
		var alpha := sin(du * PI)
		for k in range(3):
			var cy := b.y - 38.0 + du * 68.0 + float(k) * 18.0
			_draw_chevron(Vector2(b.x + float(k - 1) * 26.0, cy), false, 12.0, Color(0.98, 0.32, 0.34, alpha * 0.95), 4.0)

func _draw_glare(a: Vector2, b: Vector2, p: float) -> void:
	# Piercing eye-gleam flash at caster -> sharp intimidation cross-flare + DEF-down chevrons on enemy!
	if p < 0.46:
		var u := p / 0.46
		var alpha := sin(u * PI)
		var eye := a + Vector2(18.0 if b.x > a.x else -18.0, -24.0)
		draw_line(eye - Vector2(36.0 * alpha, 0.0), eye + Vector2(36.0 * alpha, 0.0), Color(0.96, 0.98, 1.0, alpha), 4.5, true)
		draw_line(eye - Vector2(0.0, 26.0 * alpha), eye + Vector2(0.0, 26.0 * alpha), Color(0.36, 0.92, 1.0, alpha), 3.5, true)
		draw_circle(eye, 10.0 * alpha, Color(1.0, 1.0, 1.0, alpha))
	if p > 0.30:
		var du := (p - 0.30) / 0.70
		var alpha := sin(du * PI)
		draw_arc(b, 26.0 + du * 56.0, 0.0, TAU, 24, Color(0.96, 0.38, 0.48, alpha * 0.80), 3.5, true)
		for k in range(3):
			var cy := b.y - 36.0 + du * 72.0 + float(k) * 16.0
			_draw_chevron(Vector2(b.x + float(k - 1) * 24.0, cy), false, 12.0, Color(0.42, 0.76, 1.0, alpha * 0.95), 4.0)

func _draw_shield(a: Vector2, p: float, col: Color) -> void:
	# Hexagonal translucent emerald-gold barrier dome snapping around caster + rising DEF-up chevrons!
	var alpha := sin(p * PI)
	var rad := 56.0 + sin(p * PI) * 18.0
	var pts := PackedVector2Array()
	for i in range(7):
		var ang := float(i) * (TAU / 6.0) - PI * 0.5
		pts.append(a + Vector2(cos(ang), sin(ang)) * rad)
	draw_colored_polygon(pts.slice(0, 6), Color(0.28, 0.86, 0.62, alpha * 0.24))
	draw_polyline(pts, Color(0.56, 1.0, 0.78, alpha * 0.92), 4.5, true)
	draw_arc(a, rad * 0.76, 0.0, TAU, 6, Color(col.r, col.g, col.b, alpha * 0.65), 2.5, true)
	for k in range(3):
		var cy := a.y + 38.0 - p * 82.0 - float(k) * 16.0
		_draw_chevron(Vector2(a.x + float(k - 1) * 26.0, cy), true, 11.0, Color(0.42, 0.98, 0.72, alpha * 0.95), 3.8)

func _draw_rally(a: Vector2, p: float, col: Color) -> void:
	# Rising golden battle-aura pillars + upward ATK-boost chevrons!
	var alpha := sin(p * PI)
	for k in range(4):
		var x_off := (float(k) - 1.5) * 28.0
		var y_bot := a.y + 52.0
		var y_top := y_bot - (34.0 + p * 110.0)
		draw_line(Vector2(a.x + x_off, y_bot), Vector2(a.x + x_off, y_top), Color(col.r, col.g, col.b, alpha * 0.72), 6.0, true)
	draw_arc(a + Vector2(0.0, 26.0), 48.0 + p * 34.0, 0.0, TAU, 28, Color(1.0, 0.88, 0.36, alpha * 0.85), 4.0, true)
	for k in range(3):
		var cy := a.y + 34.0 - p * 86.0 - float(k) * 16.0
		_draw_chevron(Vector2(a.x + float(k - 1) * 26.0, cy), true, 12.0, Color(1.0, 0.84, 0.26, alpha * 0.96), 4.0)

func _draw_haste(a: Vector2, p: float, col: Color) -> void:
	# Crisp speed afterimage rings & wind streaks swirling around caster + upward SPD chevrons!
	var alpha := sin(p * PI)
	for i in range(4):
		var y_o := (float(i) - 1.5) * 24.0
		var x_shift := sin(p * TAU * 1.5 + float(i)) * 46.0
		draw_line(a + Vector2(x_shift - 36.0, y_o), a + Vector2(x_shift + 36.0, y_o), Color(col.r, col.g, col.b, alpha * 0.85), 4.0, true)
	for k in range(3):
		var cy := a.y + 36.0 - p * 90.0 - float(k) * 16.0
		_draw_chevron(Vector2(a.x + float(k - 1) * 24.0, cy), true, 12.0, Color(0.42, 0.96, 1.0, alpha * 0.96), 4.0)

func _draw_smoke(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	# Billowing charcoal smoke & glowing orange cinders drifting over the target!
	for k in range(12):
		var u := clampf((p - float(k % 4) * 0.05) / 0.78, 0.0, 1.0)
		if u <= 0.0:
			continue
		var alpha := sin(u * PI)
		var pos := a.lerp(b, minf(1.0, u * 1.25)) + Vector2(sin(u * 5.0 + float(k) * 1.8 + sd) * 38.0, cos(u * 4.5 + float(k) * 2.1) * 28.0 - u * 18.0)
		var r := 16.0 + u * 18.0
		draw_circle(pos, r, Color(0.18, 0.16, 0.20, alpha * 0.65))
		if k % 3 == 0:
			draw_circle(pos + Vector2(5, -4), 4.5, Color(1.0, 0.56, 0.16, alpha * 0.92))
	if p > 0.45:
		var du := (p - 0.45) / 0.55
		var alpha := sin(du * PI)
		_draw_chevron(Vector2(b.x, b.y - 26.0 + du * 56.0), false, 12.0, Color(0.98, 0.42, 0.24, alpha * 0.92), 4.0)

func _draw_ember_bite(b: Vector2, p: float) -> void:
	# Molten orange-hot jaws clamping down + blazing sparks!
	var clamp_u := sin(clampf(p / 0.58, 0.0, 1.0) * PI)
	var gap := lerpf(62.0, 5.0, clamp_u)
	var alpha := 1.0 - maxf(0.0, (p - 0.64) / 0.36)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		for ti in range(-2, 3):
			var tx: float = b.x + float(ti) * 21.0
			var base_y: float = b.y + side * (gap + absf(float(ti)) * 4.0)
			var tip_y: float = base_y - side * 28.0
			var tri := PackedVector2Array([Vector2(tx - 9.0, base_y), Vector2(tx + 9.0, base_y), Vector2(tx, tip_y)])
			draw_colored_polygon(tri, Color(1.0, 0.62, 0.18, alpha * 0.95))
			var inner := PackedVector2Array([Vector2(tx - 4.5, base_y), Vector2(tx + 4.5, base_y), Vector2(tx, tip_y + side * 6.0)])
			draw_colored_polygon(inner, Color(1.0, 0.94, 0.68, alpha * 0.95))
	if p > 0.26:
		var cr := (p - 0.26) / 0.74
		draw_arc(b, 18.0 + cr * 84.0, 0.0, TAU, 26, Color(1.0, 0.48, 0.14, (1.0 - cr) * 0.90), 5.5, true)
		for k in range(8):
			var ang := float(k) * (TAU / 8.0) + cr * 0.6
			draw_circle(b + Vector2(cos(ang), sin(ang)) * (22.0 + cr * 76.0), 5.5 * (1.0 - cr) + 1.0, Color(1.0, 0.84, 0.30, 1.0 - cr))

func _draw_vortex(b: Vector2, p: float, col: Color) -> void:
	# Spinning layered tidal whirlpool closing around target!
	var alpha := sin(p * PI)
	for ring_i in range(4):
		var r := (76.0 - float(ring_i) * 14.0) * (1.0 - p * 0.22)
		var ang0 := p * 10.0 + float(ring_i) * 1.4
		draw_arc(b + Vector2(0.0, (float(ring_i) - 1.5) * 12.0), r, ang0, ang0 + PI * 1.45, 22, Color(col.r, col.g, 1.0, alpha * 0.88), 7.5 - float(ring_i) * 1.2, true)
		draw_arc(b + Vector2(0.0, (float(ring_i) - 1.5) * 12.0), r - 5.0, ang0 + 0.3, ang0 + PI * 1.15, 16, Color(0.88, 0.98, 1.0, alpha * 0.78), 3.0, true)

func _draw_eruption(b: Vector2, p: float, surge: bool) -> void:
	# Organic volcanic magma plume erupting upward from beneath target + raining fiery embers!
	var sm := 1.22 if surge else 1.0
	var alpha := sin(p * PI)
	var col_h := (42.0 + p * 148.0) * sm
	var base_pt := b + Vector2(0.0, 46.0)
	for seg in range(7):
		var s := float(seg) / 6.0
		var y := base_pt.y - s * col_h
		var sway := sin(p * 14.0 + s * 4.2) * (10.0 * s)
		var r := lerpf(36.0, 12.0, s) * sm * (0.75 + 0.35 * sin(p * PI))
		draw_circle(Vector2(base_pt.x + sway, y), r, Color(1.0, lerpf(0.28, 0.56, s), 0.08, alpha * (0.76 - s * 0.20)))
		draw_circle(Vector2(base_pt.x + sway * 0.6, y - 3.0), r * 0.52, Color(1.0, lerpf(0.76, 0.96, s), 0.32, alpha * 0.90))
	draw_arc(base_pt, (24.0 + p * 82.0) * sm, 0.0, TAU, 28, Color(1.0, 0.50, 0.14, alpha * 0.85), 5.5, true)
	for k in range(10):
		var ang := -PI * 0.85 + float(k) * (PI * 0.70 / 9.0)
		var ep := b + Vector2(cos(ang) * (35.0 + p * 98.0), sin(ang) * (40.0 + p * 115.0) + p * p * 85.0)
		draw_circle(ep, (7.5 - p * 4.0) * sm, Color(1.0, 0.84, 0.32, alpha))

func _draw_lullaby(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	# Soft drifting glowing green/lavender pollen clouds & gentle sleepy ripples over target!
	for k in range(10):
		var u := clampf((p - float(k % 4) * 0.06) / 0.76, 0.0, 1.0)
		if u <= 0.0:
			continue
		var alpha := sin(u * PI)
		var pos := a.lerp(b, u) + Vector2(sin(u * 5.0 + float(k) * 1.9 + sd) * 30.0, -sin(u * PI) * 34.0 + cos(float(k) * 2.3) * 18.0)
		draw_circle(pos, 10.0, Color(0.54, 0.96, 0.74, alpha * 0.45))
		draw_circle(pos, 4.5, Color(0.95, 1.0, 0.85, alpha * 0.92))
	if p > 0.45:
		var du := (p - 0.45) / 0.55
		var alpha := sin(du * PI)
		draw_arc(b + Vector2(0.0, -30.0 - du * 24.0), 16.0 + du * 24.0, 0.0, TAU, 20, Color(0.76, 0.68, 1.0, alpha * 0.85), 3.0, true)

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
	if p > 0.45:
		var hu := (p - 0.45) / 0.55
		var ha := sin(hu * PI)
		draw_arc(a, 24.0 + hu * 48.0, 0.0, TAU, 24, Color(0.42, 0.98, 0.58, ha * 0.88), 4.5, true)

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

# ==============================================================================
# LV.50 EXCLUSIVE STARTER ULTIMATES & LATE-GAME BESPOKE VFX
# ==============================================================================
func _draw_supernova(a: Vector2, b: Vector2, p: float, surge: bool) -> void:
	# Blazeling Lv.50 Exclusive: Gathering miniature sun -> blazing star detonation!
	var sm := 1.18 if surge else 1.0
	if p < 0.42:
		var u := p / 0.42
		var pos := a.lerp(b, u * u) + Vector2(0.0, -sin(u * PI) * 85.0)
		var r := (18.0 + u * 34.0) * sm
		draw_circle(pos, r * 1.45, Color(1.0, 0.32, 0.06, 0.42))
		draw_circle(pos, r, Color(1.0, 0.68, 0.14, 0.92))
		draw_circle(pos, r * 0.55, Color(1.0, 0.98, 0.80, 0.98))
		draw_arc(pos, r * 1.35, u * 6.0, u * 6.0 + TAU * 0.72, 24, Color(1.0, 0.86, 0.30, 0.85), 5.0, true)
	else:
		var u := (p - 0.42) / 0.58
		var alpha := 1.0 - u
		draw_circle(b, (28.0 + u * 118.0) * sm, Color(1.0, 0.38, 0.08, alpha * 0.55))
		draw_circle(b, (18.0 + u * 78.0) * sm, Color(1.0, 0.82, 0.24, alpha * 0.82))
		draw_circle(b, (12.0 + u * 44.0) * sm, Color(1.0, 1.0, 0.92, alpha * 0.96))
		draw_arc(b, (26.0 + u * 142.0) * sm, 0.0, TAU, 36, Color(1.0, 0.72, 0.18, alpha * 0.92), 8.0 * alpha + 1.5, true)
		for k in range(12):
			var ang := float(k) * (TAU / 12.0) + u * 0.55
			var p0 := b + Vector2(cos(ang), sin(ang)) * (18.0 + u * 26.0) * sm
			var p1 := b + Vector2(cos(ang), sin(ang)) * (56.0 + u * 112.0) * sm
			draw_line(p0, p1, Color(1.0, 0.88, 0.36, alpha * 0.95), 5.5 * alpha + 1.2, true)

func _draw_maelstrom(b: Vector2, p: float, surge: bool) -> void:
	# Finspark Lv.50 Exclusive: Colossal abyssal whirlpool + luminescent sea-foam crests!
	var sm := 1.18 if surge else 1.0
	var alpha := sin(p * PI)
	draw_circle(b, (44.0 + p * 74.0) * sm, Color(0.06, 0.28, 0.62, alpha * 0.42))
	for ring_i in range(6):
		var fi := float(ring_i)
		var r := (112.0 - fi * 14.0) * sm * (0.78 + 0.25 * sin(p * PI))
		var ang0 := p * 12.0 + fi * 1.15
		var y_off := (fi - 2.5) * 14.0
		draw_arc(b + Vector2(0.0, y_off), r, ang0, ang0 + PI * 1.55, 28, Color(0.14, 0.62, 1.0, alpha * 0.88), (9.0 - fi * 0.9) * sm, true)
		draw_arc(b + Vector2(0.0, y_off), r - 6.0, ang0 + 0.35, ang0 + PI * 1.15, 20, Color(0.86, 0.98, 1.0, alpha * 0.85), 3.2, true)
	for k in range(12):
		var ang := float(k) * (TAU / 12.0) + p * 6.5
		var dist := (32.0 + p * 92.0) * sm
		var sp := b + Vector2(cos(ang) * dist, sin(ang) * dist * 0.68 - sin(p * PI) * 24.0)
		draw_circle(sp, 6.0 * alpha + 1.5, Color(0.76, 0.96, 1.0, alpha * 0.92))

func _draw_worldbloom(a: Vector2, b: Vector2, p: float, surge: bool) -> void:
	# Bramblet Lv.50 Exclusive: Radiant emerald-gold spirit roots & giant blooming golden lotus + heal siphon!
	var sm := 1.18 if surge else 1.0
	var alpha := sin(p * PI)
	draw_circle(b, (28.0 + p * 76.0) * sm, Color(0.20, 0.82, 0.42, alpha * 0.42))
	for k in range(8):
		var ang := float(k) * (TAU / 8.0) + p * 1.4
		var fwd := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-fwd.y, fwd.x)
		var reach := (34.0 + sin(p * PI) * 76.0) * sm
		var tip := b + fwd * reach
		var mid := b + fwd * (reach * 0.55)
		var petal := PackedVector2Array([b, mid + perp * (18.0 * sm), tip, mid - perp * (18.0 * sm)])
		draw_colored_polygon(petal, Color(0.28, 0.90, 0.48, alpha * 0.78) if k % 2 == 0 else Color(0.98, 0.88, 0.36, alpha * 0.82))
	draw_circle(b, (18.0 + sin(p * PI) * 20.0) * sm, Color(1.0, 0.96, 0.68, alpha * 0.95))
	draw_arc(b, (32.0 + p * 105.0) * sm, 0.0, TAU, 32, Color(0.62, 1.0, 0.56, alpha * 0.88), 5.0, true)
	# Vitality siphon motes streaming back to Bramblet!
	for m in range(6):
		var u := clampf((p - 0.18 - float(m) * 0.06) / 0.52, 0.0, 1.0)
		if u > 0.0 and u < 1.0:
			var mp := b.lerp(a, u) + Vector2(0.0, -sin(u * PI) * 58.0 + sin(u * 12.0 + float(m)) * 12.0)
			draw_circle(mp, 8.5, Color(0.96, 0.90, 0.38, 0.92))
			draw_circle(mp, 4.0, Color(1.0, 1.0, 0.95, 0.98))

func _draw_obsidian_guard(a: Vector2, p: float) -> void:
	var alpha := sin(p * PI)
	var r := 58.0 + sin(p * PI) * 14.0
	var pts := PackedVector2Array()
	for i in range(7):
		var ang := float(i) * (TAU / 6.0) - PI * 0.5
		pts.append(a + Vector2(cos(ang), sin(ang)) * r)
	draw_polyline(pts, Color(0.26, 0.18, 0.22, alpha * 0.95), 9.0, true)
	draw_polyline(pts, Color(1.0, 0.48, 0.14, alpha * 0.92), 3.5, true)
	_draw_chevron(Vector2(a.x, a.y + 18.0 - p * 54.0), true, 12.0, Color(1.0, 0.66, 0.22, alpha * 0.95), 4.0)

func _draw_tide_barrier(a: Vector2, p: float) -> void:
	var alpha := sin(p * PI)
	draw_circle(a, 54.0 + p * 14.0, Color(0.18, 0.68, 0.98, alpha * 0.28))
	draw_arc(a, 56.0 + p * 14.0, 0.0, TAU, 32, Color(0.45, 0.90, 1.0, alpha * 0.92), 5.5, true)
	draw_arc(a, 44.0 + p * 10.0, p * 6.0, p * 6.0 + PI * 1.4, 22, Color(0.92, 0.98, 1.0, alpha * 0.88), 3.5, true)
	_draw_chevron(Vector2(a.x, a.y + 16.0 - p * 52.0), true, 12.0, Color(0.68, 0.96, 1.0, alpha * 0.95), 4.0)

func _draw_root_ward(a: Vector2, p: float) -> void:
	var alpha := sin(p * PI)
	for k in range(3):
		var ry := a.y + 42.0 - p * 88.0 - float(k) * 16.0
		var r := 46.0 + float(k) * 8.0
		draw_arc(Vector2(a.x, ry), r, p * 4.0, p * 4.0 + PI * 1.65, 24, Color(0.24, 0.82, 0.40, alpha * 0.90), 5.0, true)
		var lx := a.x + cos(p * 5.0 + float(k) * 2.1) * r
		draw_circle(Vector2(lx, ry), 6.0, Color(0.86, 0.98, 0.42, alpha * 0.92))
	_draw_chevron(Vector2(a.x, a.y + 18.0 - p * 52.0), true, 12.0, Color(0.46, 0.98, 0.56, alpha * 0.95), 4.0)

func _draw_ember_dash(a: Vector2, b: Vector2, p: float) -> void:
	var u := clampf(p / 0.48, 0.0, 1.0)
	var pos := a.lerp(b, u)
	var fade := 1.0 - maxf(0.0, (p - 0.48) / 0.52)
	for i in range(6):
		var tu := maxf(0.0, u - float(i) * 0.06)
		var tp := a.lerp(b, tu)
		draw_circle(tp, 20.0 - float(i) * 2.6, Color(1.0, 0.46 + float(i) * 0.06, 0.12, fade * (0.78 - float(i) * 0.11)))
	if p >= 0.44:
		var iu := (p - 0.44) / 0.56
		draw_arc(b, 18.0 + iu * 82.0, 0.0, TAU, 26, Color(1.0, 0.56, 0.16, (1.0 - iu) * 0.94), 6.0, true)

func _draw_aqua_jet(a: Vector2, b: Vector2, p: float) -> void:
	var u := clampf(p / 0.46, 0.0, 1.0)
	var pos := a.lerp(b, u)
	var fade := 1.0 - maxf(0.0, (p - 0.46) / 0.54)
	draw_line(a.lerp(b, maxf(0.0, u - 0.35)), pos, Color(0.24, 0.80, 1.0, fade * 0.85), 18.0, true)
	draw_line(a.lerp(b, maxf(0.0, u - 0.25)), pos, Color(0.92, 0.99, 1.0, fade * 0.96), 7.0, true)
	if p >= 0.42:
		var iu := (p - 0.42) / 0.58
		draw_arc(b, 16.0 + iu * 84.0, 0.0, TAU, 24, Color(0.42, 0.90, 1.0, (1.0 - iu) * 0.92), 5.5, true)

func _draw_abyssal_bite(b: Vector2, p: float) -> void:
	var clamp_u := sin(clampf(p / 0.58, 0.0, 1.0) * PI)
	var gap := lerpf(64.0, 4.0, clamp_u)
	var alpha := 1.0 - maxf(0.0, (p - 0.64) / 0.36)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		for ti in range(-2, 3):
			var tx: float = b.x + float(ti) * 22.0
			var base_y: float = b.y + side * (gap + absf(float(ti)) * 4.0)
			var tip_y: float = base_y - side * 30.0
			var tri := PackedVector2Array([Vector2(tx - 9.5, base_y), Vector2(tx + 9.5, base_y), Vector2(tx, tip_y)])
			draw_colored_polygon(tri, Color(0.14, 0.56, 0.98, alpha * 0.95))
			var inner := PackedVector2Array([Vector2(tx - 4.5, base_y), Vector2(tx + 4.5, base_y), Vector2(tx, tip_y + side * 6.0)])
			draw_colored_polygon(inner, Color(0.84, 0.97, 1.0, alpha * 0.96))
	if p > 0.28:
		var cr := (p - 0.28) / 0.72
		draw_arc(b, 18.0 + cr * 88.0, 0.0, TAU, 26, Color(0.24, 0.78, 1.0, (1.0 - cr) * 0.92), 6.0, true)

func _draw_overdrive(a: Vector2, p: float) -> void:
	var alpha := sin(p * PI)
	for k in range(5):
		var ox := (float(k) - 2.0) * 18.0
		var y0 := a.y + 42.0
		var y1 := y0 - (48.0 + sin(p * PI + float(k)) * 62.0)
		draw_line(Vector2(a.x + ox, y0), Vector2(a.x + ox, y1), Color(1.0, 0.42, 0.12, alpha * 0.75), 9.0, true)
		draw_line(Vector2(a.x + ox, y0), Vector2(a.x + ox, y1 + 12.0), Color(1.0, 0.88, 0.34, alpha * 0.90), 3.5, true)
	for c_i in range(2):
		_draw_chevron(Vector2(a.x, a.y + 18.0 - p * 68.0 - float(c_i) * 16.0), true, 14.0, Color(1.0, 0.86, 0.32, alpha * 0.96), 4.5)

func _draw_meteor(b: Vector2, p: float, surge: bool) -> void:
	var sm := 1.18 if surge else 1.0
	var start_pt := b + Vector2(-185.0, -240.0)
	if p < 0.52:
		var u := p / 0.52
		var pos := start_pt.lerp(b, u * u)
		for i in range(6):
			var tu := maxf(0.0, u - float(i) * 0.05)
			var tp := start_pt.lerp(b, tu * tu)
			draw_circle(tp, (24.0 - float(i) * 3.0) * sm, Color(1.0, 0.44 + float(i) * 0.07, 0.12, 0.78 - float(i) * 0.11))
		draw_circle(pos, 26.0 * sm, Color(0.42, 0.24, 0.18, 0.96))
		draw_circle(pos + Vector2(-5, -5), 14.0 * sm, Color(1.0, 0.76, 0.26, 0.92))
	else:
		var u := (p - 0.52) / 0.48
		var alpha := 1.0 - u
		draw_circle(b, (24.0 + u * 96.0) * sm, Color(1.0, 0.42, 0.10, alpha * 0.65))
		draw_arc(b, (22.0 + u * 124.0) * sm, 0.0, TAU, 32, Color(1.0, 0.74, 0.24, alpha * 0.92), 7.5 * alpha + 1.5, true)

func _draw_inferno_vortex(b: Vector2, p: float, surge: bool) -> void:
	var sm := 1.18 if surge else 1.0
	var alpha := sin(p * PI)
	for ring_i in range(5):
		var fi := float(ring_i)
		var r := (84.0 - fi * 10.0) * sm
		var ang0 := p * 11.0 + fi * 1.3
		var y_off := 36.0 - fi * 22.0
		draw_arc(b + Vector2(0.0, y_off), r, ang0, ang0 + PI * 1.4, 22, Color(1.0, 0.40 + fi * 0.08, 0.10, alpha * 0.90), 8.0, true)
		draw_arc(b + Vector2(0.0, y_off), r - 5.0, ang0 + 0.25, ang0 + PI * 1.05, 16, Color(1.0, 0.88, 0.34, alpha * 0.85), 3.5, true)

func _draw_tsunami(a: Vector2, b: Vector2, p: float, surge: bool) -> void:
	var sm := 1.18 if surge else 1.0
	var dir_s := 1.0 if b.x >= a.x else -1.0
	var u := clampf(p / 0.62, 0.0, 1.0)
	var fade := 1.0 - maxf(0.0, (p - 0.60) / 0.40)
	var pos := a.lerp(b, u)
	for layer_i in range(4):
		var c := pos + Vector2(-dir_s * float(layer_i) * 22.0, -16.0 + float(layer_i) * 8.0)
		var ang0 := -1.35 if dir_s > 0.0 else (PI - 1.35)
		var ang1 := 1.35 if dir_s > 0.0 else (PI + 1.35)
		draw_arc(c, (68.0 - float(layer_i) * 8.0) * sm, ang0, ang1, 24, Color(0.10, 0.48, 0.94, fade * (0.90 - float(layer_i) * 0.16)), 14.0 * sm, true)
		draw_arc(c + Vector2(dir_s * 8.0, 0.0), (66.0 - float(layer_i) * 8.0) * sm, ang0, ang1, 20, Color(0.90, 0.98, 1.0, fade * 0.90), 4.5, true)

func _draw_thorn_barrage(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	var dir := (b - a).normalized()
	var perp := Vector2(-dir.y, dir.x)
	for k in range(6):
		var u := clampf((p - float(k) * 0.05) / 0.48, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var lane := (float(k) - 2.5) * 16.0 + sin(sd + float(k)) * 6.0
		var pos := a.lerp(b, u) + perp * lane
		var tail := pos - dir * 34.0
		draw_line(tail, pos, Color(0.18, 0.68, 0.28, 0.94), 6.0, true)
		draw_line(pos - dir * 14.0, pos + dir * 10.0, Color(0.84, 1.0, 0.56, 0.96), 3.0, true)
	if p > 0.42:
		var iu := (p - 0.42) / 0.58
		draw_arc(b, 18.0 + iu * 82.0, 0.0, TAU, 24, Color(0.32, 0.92, 0.46, (1.0 - iu) * 0.88), 5.0, true)

func _draw_aether_nova(b: Vector2, p: float, surge: bool) -> void:
	var sm := 1.18 if surge else 1.0
	var alpha := sin(p * PI)
	draw_circle(b, (24.0 + p * 82.0) * sm, Color(0.62, 0.36, 0.98, alpha * 0.42))
	draw_arc(b, (22.0 + p * 110.0) * sm, 0.0, TAU, 32, Color(0.84, 0.68, 1.0, alpha * 0.92), 6.0, true)
	for k in range(8):
		var ang := float(k) * (TAU / 8.0) + p * 2.8
		var p0 := b + Vector2(cos(ang), sin(ang)) * (16.0 + p * 24.0) * sm
		var p1 := b + Vector2(cos(ang), sin(ang)) * (48.0 + p * 88.0) * sm
		draw_line(p0, p1, Color(1.0, 0.90, 0.52, alpha * 0.94), 4.2, true)

func _draw_tail_flick(a: Vector2, b: Vector2, p: float) -> void:
	var alpha := sin(p * PI)
	var swing := sin(p * PI * 3.0) * 28.0
	draw_arc(a + Vector2(0.0, 8.0), 46.0, -0.8 + swing * 0.02, 0.8 + swing * 0.02, 18, Color(1.0, 0.88, 0.52, alpha * 0.92), 6.0, true)
	if p > 0.35:
		var u := (p - 0.35) / 0.65
		_draw_chevron(b + Vector2(0.0, -26.0 + u * 34.0), false, 20.0, Color(1.0, 0.52, 0.38, (1.0 - u) * 0.95), 4.5)

func _draw_dust_kick(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	for i in range(10):
		var fi := float(i)
		var u := clampf((p - fi * 0.03) / 0.72, 0.0, 1.0)
		if u <= 0.0:
			continue
		var arc_y := -sin(u * PI) * (32.0 + fmod(sd + fi * 13.0, 26.0))
		var spread := (fi - 4.5) * 9.0
		var pos := a.lerp(b, u) + Vector2(spread * 0.4, arc_y + spread * 0.6)
		var r := 7.0 + u * 16.0
		draw_circle(pos, r, Color(0.84, 0.72, 0.50, (1.0 - u) * 0.68))

func _draw_burrow_ambush(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	if p < 0.42:
		var u := p / 0.42
		for i in range(6):
			var pos := a.lerp(b, clampf(u - float(i) * 0.08, 0.0, 1.0)) + Vector2(0.0, 28.0)
			draw_circle(pos, 10.0 + float(i) * 2.2, Color(0.58, 0.42, 0.24, (1.0 - float(i) * 0.14) * 0.78))
	else:
		var u := (p - 0.42) / 0.58
		var alpha := 1.0 - u
		draw_arc(b + Vector2(0.0, 18.0), 18.0 + u * 78.0, 0.0, TAU, 24, Color(0.88, 0.68, 0.36, alpha * 0.92), 6.5, true)
		for k in range(7):
			var ang := -PI * 0.15 - float(k) * (PI * 0.7 / 6.0)
			var dist := 18.0 + u * (74.0 + fmod(sd + float(k) * 19.0, 24.0))
			var pt := b + Vector2(cos(ang), sin(ang)) * dist
			draw_circle(pt, 9.0 * (1.0 - u * 0.45), Color(0.72, 0.54, 0.32, alpha * 0.95))

func _draw_chirp(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	for k in range(3):
		var u := clampf((p - float(k) * 0.12) / 0.68, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var pos := a.lerp(b, u) + Vector2(0.0, -sin(u * TAU * 1.5) * 18.0)
		var fade := sin(u * PI)
		draw_arc(pos, 14.0 + u * 28.0, 0.0, TAU, 20, Color(col.r, col.g, col.b, fade * 0.90), 3.6, true)
		draw_circle(pos + Vector2(8.0, -8.0), 5.0, Color(1.0, 0.96, 0.72, fade * 0.95))

func _draw_feather_fluff(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	var c := a.lerp(b, 0.35)
	var alpha := sin(p * PI)
	for i in range(10):
		var ang := float(i) * (TAU / 10.0) + p * 3.4 + sd * 0.01
		var rad := 20.0 + p * 66.0
		var pt := c + Vector2(cos(ang) * rad, sin(ang) * rad * 0.75 - p * 18.0)
		var tip := pt + Vector2(cos(ang + 0.6), sin(ang + 0.6)) * 16.0
		draw_line(pt, tip, Color(0.78, 0.94, 1.0, alpha * 0.92), 5.0, true)
		draw_line(pt, tip, Color(1.0, 0.98, 0.92, alpha * 0.95), 2.4, true)

func _draw_sky_plunge(a: Vector2, b: Vector2, p: float) -> void:
	var apex := b + Vector2((a.x - b.x) * 0.35, -185.0)
	if p < 0.52:
		var u := p / 0.52
		var pos := apex.lerp(b, u * u)
		for i in range(6):
			var tu := clampf(u - float(i) * 0.06, 0.0, 1.0)
			var tp := apex.lerp(b, tu * tu)
			draw_circle(tp, 20.0 - float(i) * 2.6, Color(0.56, 0.92, 1.0, (0.78 - float(i) * 0.11)))
		draw_line(apex.lerp(b, maxf(0.0, u - 0.18)), pos, Color(0.92, 0.98, 1.0, 0.95), 6.0, true)
	else:
		var u := (p - 0.52) / 0.48
		var alpha := 1.0 - u
		draw_arc(b, 20.0 + u * 104.0, 0.0, TAU, 28, Color(0.62, 0.96, 1.0, alpha * 0.92), 7.0 * alpha + 1.5, true)
		draw_circle(b, 16.0 + u * 54.0, Color(0.92, 0.98, 1.0, alpha * 0.45))

func _draw_cotton_fluff(a: Vector2, p: float, sd: float) -> void:
	var alpha := sin(p * PI)
	for i in range(8):
		var ang := float(i) * (TAU / 8.0) + p * 1.9 + sd * 0.01
		var r := 34.0 + sin(p * PI) * 22.0
		var pt := a + Vector2(cos(ang) * r, sin(ang) * r * 0.78)
		draw_circle(pt, 16.0, Color(1.0, 0.97, 0.92, alpha * 0.84))
		draw_circle(pt + Vector2(-3.0, -3.0), 9.0, Color(1.0, 1.0, 1.0, alpha * 0.92))
	_draw_chevron(a + Vector2(0.0, -18.0 - p * 28.0), true, 18.0, Color(0.68, 0.96, 0.82, alpha * 0.95), 4.2)

func _draw_root_snare(b: Vector2, p: float, sd: float) -> void:
	var alpha := sin(p * PI)
	for k in range(5):
		var off_x := (float(k) - 2.0) * 20.0 + sin(sd + float(k)) * 5.0
		var base := b + Vector2(off_x, 42.0)
		var top := b + Vector2(off_x * 0.55, 42.0 - p * 86.0)
		var mid := base.lerp(top, 0.5) + Vector2(sin(p * 8.0 + float(k)) * 12.0, 0.0)
		draw_line(base, mid, Color(0.28, 0.56, 0.22, alpha * 0.95), 6.5, true)
		draw_line(mid, top, Color(0.42, 0.82, 0.34, alpha * 0.95), 4.5, true)

func _draw_pollen_drift(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	for i in range(12):
		var fi := float(i)
		var u := clampf((p - fi * 0.025) / 0.74, 0.0, 1.0)
		if u <= 0.0:
			continue
		var wave_y := sin(u * TAU + fi * 0.9 + sd * 0.05) * 22.0
		var pos := a.lerp(b, u) + Vector2(0.0, wave_y + (fi - 5.5) * 6.0)
		var fade := sin(u * PI)
		draw_circle(pos, 6.5, Color(1.0, 0.96, 0.72, fade * 0.88))
		draw_circle(pos, 3.0, Color(0.76, 1.0, 0.64, fade * 0.96))

func _draw_dew_trail(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	for i in range(9):
		var fi := float(i)
		var u := clampf((p - fi * 0.03) / 0.72, 0.0, 1.0)
		if u <= 0.0:
			continue
		var pos := a.lerp(b, u) + Vector2(0.0, 18.0 + sin(fi * 1.4 + sd) * 8.0)
		var fade := sin(u * PI)
		draw_circle(pos, 10.0 + u * 8.0, Color(0.32, 0.86, 0.98, fade * 0.62))
		draw_circle(pos + Vector2(-3.0, -3.0), 4.0, Color(0.92, 0.99, 1.0, fade * 0.88))

func _draw_prism_shroud(a: Vector2, p: float) -> void:
	var alpha := sin(p * PI)
	draw_arc(a, 42.0 + p * 26.0, 0.0, TAU, 6, Color(0.72, 0.88, 1.0, alpha * 0.92), 5.0, true)
	draw_arc(a, 54.0 + p * 18.0, p * 2.4, p * 2.4 + TAU, 6, Color(0.90, 0.64, 1.0, alpha * 0.82), 3.2, true)
	for k in range(6):
		var ang := float(k) * (TAU / 6.0) + p * 2.2
		var pt := a + Vector2(cos(ang), sin(ang)) * (48.0 + p * 18.0)
		draw_circle(pt, 5.5, Color(1.0, 0.96, 1.0, alpha * 0.95))

func _draw_crystal_snap(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	var dir := (b - a).normalized()
	var perp := Vector2(-dir.y, dir.x)
	for k in range(5):
		var u := clampf((p - float(k) * 0.05) / 0.52, 0.0, 1.0)
		if u <= 0.0:
			continue
		var lane := (float(k) - 2.0) * 18.0 + sin(sd + float(k)) * 4.0
		var pos := a.lerp(b, u) + perp * lane
		var pts := PackedVector2Array([
			pos + dir * 18.0,
			pos + perp * 7.0,
			pos - dir * 14.0,
			pos - perp * 7.0,
		])
		draw_colored_polygon(pts, Color(0.78, 0.92, 1.0, (1.0 - u * 0.35) * 0.94))
	if p > 0.45:
		var iu := (p - 0.45) / 0.55
		draw_arc(b, 18.0 + iu * 82.0, 0.0, TAU, 24, Color(0.86, 0.66, 1.0, (1.0 - iu) * 0.92), 5.5, true)

func _draw_cobble_roll(a: Vector2, b: Vector2, p: float) -> void:
	var u := clampf(p / 0.68, 0.0, 1.0)
	var pos := a.lerp(b, u) + Vector2(0.0, -absf(sin(u * PI * 2.5)) * 22.0)
	var fade := 1.0 - maxf(0.0, (p - 0.65) / 0.35)
	draw_circle(pos, 26.0, Color(0.64, 0.58, 0.48, fade * 0.95))
	draw_arc(pos, 26.0, p * 14.0, p * 14.0 + PI * 1.3, 16, Color(0.92, 0.84, 0.68, fade * 0.90), 4.5, true)
	if p > 0.58:
		var iu := (p - 0.58) / 0.42
		draw_arc(b, 20.0 + iu * 74.0, 0.0, TAU, 20, Color(0.88, 0.72, 0.44, (1.0 - iu) * 0.90), 5.0, true)

func _draw_cinder_wisp(a: Vector2, b: Vector2, p: float, sd: float) -> void:
	for k in range(5):
		var u := clampf((p - float(k) * 0.06) / 0.68, 0.0, 1.0)
		if u <= 0.0:
			continue
		var swirl := sin(u * TAU * 1.4 + float(k) * 1.2 + sd * 0.03) * 24.0
		var pos := a.lerp(b, u) + Vector2(0.0, swirl - 10.0)
		var fade := sin(u * PI)
		draw_circle(pos, 15.0, Color(1.0, 0.44, 0.12, fade * 0.72))
		draw_circle(pos, 8.0, Color(1.0, 0.86, 0.34, fade * 0.96))
