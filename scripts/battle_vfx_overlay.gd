extends Control
class_name BattleVfxOverlay

# 60 FPS Canvas Attack Animation Engine faithfully ported from Wildbound's MoveVfxLayer.tsx!
# Renders all 16 move archetypes (burst, wave, leaf, spark, beam, slash, gust, rock,
# shadow, bite, peck, frost, spore, drain, buff, impact) + parabolic Aether Prism throw
# directly across the side-by-side JRPG BattleView arena!

var _effects: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _glow_layer: Control = null
var _screen_flash_col: Color = Color(0, 0, 0, 0)
var _screen_flash_t: float = 0.0
var _screen_flash_dur: float = 0.35

static var _tex_glow: ImageTexture = null
static var _tex_star: ImageTexture = null
static var _tex_flame: ImageTexture = null
static var _tex_slash: ImageTexture = null
static var _tex_ring: ImageTexture = null
static var _tex_leaf: ImageTexture = null
static var _tex_drop: ImageTexture = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ensure_vfx_textures()
	_glow_layer = Control.new()
	_glow_layer.name = "AdditiveGlowLayer"
	_glow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	var amat := CanvasItemMaterial.new()
	amat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_layer.material = amat
	_glow_layer.draw.connect(_draw_additive_layer)
	add_child(_glow_layer)

static func _ensure_vfx_textures() -> void:
	if _tex_glow != null:
		return
	# 1. Soft Quadratic Radiant Bloom Orb (64x64)
	var ig := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var dx := (float(x) - 31.5) / 31.5
			var dy := (float(y) - 31.5) / 31.5
			var d := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.15)
			var core := pow(clampf(1.0 - d * 1.65, 0.0, 1.0), 2.0) * 0.55
			ig.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(a + core, 0.0, 1.0)))
	_tex_glow = ImageTexture.create_from_image(ig)

	# 2. Crisp 4-Point Anime Lens-Flare Star (64x64)
	var ist := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var dx := absf((float(x) - 31.5) / 31.5)
			var dy := absf((float(y) - 31.5) / 31.5)
			var d := sqrt(dx * dx + dy * dy)
			var ray_h := pow(clampf(1.0 - dx, 0.0, 1.0), 1.6) * pow(clampf(1.0 - dy * 7.5, 0.0, 1.0), 1.8)
			var ray_v := pow(clampf(1.0 - dy, 0.0, 1.0), 1.6) * pow(clampf(1.0 - dx * 7.5, 0.0, 1.0), 1.8)
			var diag := pow(clampf(1.0 - d * 1.45, 0.0, 1.0), 2.4) * 0.85
			var a := clampf(maxf(maxf(ray_h, ray_v), diag), 0.0, 1.0)
			ist.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_star = ImageTexture.create_from_image(ist)

	# 3. Feathered Painterly Flame / Wisp Tongue pointing RIGHT (+X) (64x64)
	var ifl := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var nx := (float(x) - 31.5) / 31.5 # -1 left tail -> +1 right tip
			var ny := (float(y) - 31.5) / 31.5
			var width_at_x := clampf(0.58 * sin(clampf((nx + 1.0) * 0.5, 0.0, 1.0) * PI), 0.02, 0.65)
			if nx > 0.0:
				width_at_x *= (1.0 - nx * 0.45)
			var wisp := sin(nx * 5.2) * 0.08
			var ey := absf(ny - wisp) / maxf(0.05, width_at_x)
			var ex := absf(nx - 0.12) / 0.88
			var d := sqrt(ex * ex * 0.72 + ey * ey)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.55)
			var hot := clampf(1.0 - sqrt((nx - 0.28) * (nx - 0.28) + ny * ny) * 1.75, 0.0, 1.0)
			ifl.set_pixel(x, y, Color(1.0, lerpf(0.68, 1.0, hot), lerpf(0.28, 0.96, hot * hot), a))
	_tex_flame = ImageTexture.create_from_image(ifl)

	# 4. Luminous Razor Crescent Slash Arc (96x96)
	var isl := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in range(96):
		for x in range(96):
			var nx := (float(x) - 47.5) / 47.5
			var ny := (float(y) - 47.5) / 47.5
			var r := sqrt(nx * nx + ny * ny)
			var ang := atan2(ny, nx)
			var arc_env := clampf(1.0 - absf(ang) / 1.45, 0.0, 1.0)
			var thick := 0.16 * pow(arc_env, 0.75)
			var band := clampf(1.0 - absf(r - 0.72) / maxf(0.015, thick), 0.0, 1.0)
			var a := pow(band, 1.4) * pow(arc_env, 0.8)
			isl.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_slash = ImageTexture.create_from_image(isl)

	# 5. Soft Feathered Shockwave Ring (96x96)
	var ir := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y in range(96):
		for x in range(96):
			var nx := (float(x) - 47.5) / 47.5
			var ny := (float(y) - 47.5) / 47.5
			var r := sqrt(nx * nx + ny * ny)
			var band := clampf(1.0 - absf(r - 0.78) / 0.16, 0.0, 1.0)
			ir.set_pixel(x, y, Color(1.0, 1.0, 1.0, pow(band, 1.8)))
	_tex_ring = ImageTexture.create_from_image(ir)

	# 6. Pointed Painterly Leaf / Petal Stamp (48x48)
	var ilf := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(48):
			var nx := (float(x) - 23.5) / 23.5
			var ny := (float(y) - 23.5) / 23.5
			var env := clampf(1.0 - nx * nx, 0.0, 1.0)
			var ly := absf(ny) / maxf(0.04, 0.46 * env)
			var a := clampf((1.0 - ly) * 2.2, 0.0, 1.0) * clampf((1.0 - absf(nx)) * 3.0, 0.0, 1.0)
			var vein := 1.0 - clampf(absf(ny) * 14.0, 0.0, 1.0) * 0.22
			ilf.set_pixel(x, y, Color(vein, 1.0, vein * 0.92, a))
	_tex_leaf = ImageTexture.create_from_image(ilf)

	# 7. Glossy Water Splash Droplet (48x48)
	var idr := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in range(48):
		for x in range(48):
			var nx := (float(x) - 23.5) / 23.5
			var ny := (float(y) - 23.5) / 23.5
			var w_x := clampf(0.46 * (1.0 - nx * 0.55), 0.04, 0.60)
			var d := sqrt((nx * 0.85) * (nx * 0.85) + (ny / w_x) * (ny / w_x))
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.35)
			var spec := clampf(1.0 - sqrt((nx + 0.15) * (nx + 0.15) + (ny + 0.18) * (ny + 0.18)) * 3.0, 0.0, 1.0)
			idr.set_pixel(x, y, Color(lerpf(0.75, 1.0, spec), lerpf(0.92, 1.0, spec), 1.0, a))
	_tex_drop = ImageTexture.create_from_image(idr)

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
	if "sting" in n or "lance" in n or "horn" in n:
		return "sting"
	if "swarm" in n or "buzz" in n or "chitin" in n:
		return "bug_swarm"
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
		"Fire", "Ember": return "burst"
		"Water", "Tide": return "wave"
		"Grass", "Verdant": return "leaf"
		"Aether": return "beam"
		"Flying", "Gale": return "gust"
		"Bug": return "bug_swarm"
		"Volt": return "spark"
		"Frost": return "frost"
		"Earth", "Stone": return "rock"
		"Shadow": return "shadow"
		_: return "impact"

static func element_color(move_type: String) -> Color:
	match move_type:
		"Fire", "Ember": return Color(1.0, 0.45, 0.16)
		"Water", "Tide": return Color(0.24, 0.78, 1.0)
		"Grass", "Verdant": return Color(0.28, 0.88, 0.44)
		"Aether": return Color(0.76, 0.56, 1.0)
		"Flying", "Gale": return Color(0.58, 0.94, 0.88)
		"Bug": return Color(0.76, 0.92, 0.24)
		"Volt": return Color(1.0, 0.88, 0.24)
		"Frost": return Color(0.68, 0.94, 1.0)
		"Earth", "Stone": return Color(0.84, 0.66, 0.42)
		"Shadow": return Color(0.64, 0.34, 0.92)
		"Normal", "Feral": return Color(0.88, 0.78, 0.58)
		_: return Color(0.94, 0.86, 0.66)

func play_move(vfx_type: String, move_type: String, from_pos: Vector2, to_pos: Vector2, supercharged: bool = false, duration: float = 0.62) -> void:
	var col := element_color(move_type)
	var fx := {
		"vfx": vfx_type,
		"col": col,
		"move_type": move_type,
		"from": from_pos,
		"to": to_pos,
		"t": 0.0,
		"dur": duration,
		"surge": supercharged,
		"seed": randi() % 997,
		"impact_spawned": false,
	}
	_effects.append(fx)
	# Atmospheric subtle elemental screen flash for dramatic Spirit/Ultimate/Elemental moves!
	if vfx_type in ["supernova", "maelstrom", "worldbloom", "eruption", "meteor", "inferno_vortex", "tsunami", "aether_nova", "sky_plunge", "crystal_snap"]:
		_screen_flash_col = col
		_screen_flash_t = 0.0
		_screen_flash_dur = 0.52
	elif move_type != "Normal" and move_type != "Feral":
		_screen_flash_col = col
		_screen_flash_t = 0.0
		_screen_flash_dur = 0.26
	# Spawn immediate cast-origin burst particles + projectile trail particles!
	_spawn_cast_particles(vfx_type, move_type, from_pos, to_pos, col, supercharged)
	queue_redraw()
	if _glow_layer != null:
		_glow_layer.queue_redraw()

func trigger_impact_burst(pos: Vector2, move_type: String, vfx_type: String, is_crit: bool = false, is_super: bool = false) -> void:
	var col := element_color(move_type)
	var count := 28 if (is_crit or is_super) else 18
	var p_kind := _particle_kind_for(vfx_type, move_type)
	# Expanding shockwave ring + bright lens-flare star on impact!
	_particles.append({
		"kind": "ring", "pos": pos, "vel": Vector2.ZERO, "grav": 0.0, "drag": 1.0,
		"rot": 0.0, "vrot": 0.0, "sz0": 26.0, "sz1": 168.0 if (is_crit or is_super) else 124.0,
		"col": Color(1.0, 0.94, 0.62) if is_crit else col, "t": 0.0, "dur": 0.34,
	})
	_particles.append({
		"kind": "star", "pos": pos, "vel": Vector2.ZERO, "grav": 0.0, "drag": 1.0,
		"rot": randf() * PI, "vrot": 2.4, "sz0": 135.0 if (is_crit or is_super) else 94.0, "sz1": 18.0,
		"col": Color(1.0, 0.96, 0.78), "t": 0.0, "dur": 0.28,
	})
	if is_crit or is_super:
		_screen_flash_col = Color(1.0, 0.90, 0.42) if is_crit else col
		_screen_flash_t = 0.0
		_screen_flash_dur = 0.28
	for i in range(count):
		var ang := randf() * TAU
		var spd := randf_range(120.0, 440.0 if (is_crit or is_super) else 320.0)
		var sz := randf_range(16.0, 42.0 if (is_crit or is_super) else 32.0)
		_particles.append({
			"kind": p_kind if (i % 3 != 0) else "star",
			"pos": pos + Vector2(randf_range(-16, 16), randf_range(-16, 16)),
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"grav": 240.0 if p_kind in ["drop", "leaf"] else -45.0,
			"drag": 0.92,
			"rot": ang, "vrot": randf_range(-6.0, 6.0),
			"sz0": sz, "sz1": sz * 0.18,
			"col": col.lerp(Color(1.0, 0.98, 0.86), randf() * 0.45),
			"t": 0.0, "dur": randf_range(0.28, 0.56),
		})
	queue_redraw()
	if _glow_layer != null:
		_glow_layer.queue_redraw()

func _particle_kind_for(vfx_type: String, move_type: String) -> String:
	if vfx_type in ["burst", "cinder_wisp", "ember_bite", "ember_dash", "eruption", "supernova", "meteor", "inferno_vortex", "overdrive"] or move_type in ["Fire", "Ember"]:
		return "flame"
	if vfx_type in ["wave", "aqua_jet", "vortex", "maelstrom", "tsunami", "dew_trail", "tide_barrier"] or move_type in ["Water", "Tide"]:
		return "drop"
	if vfx_type in ["leaf", "thorn_barrage", "worldbloom", "root_ward", "root_snare", "pollen_drift", "spore", "lullaby"] or move_type in ["Grass", "Verdant"]:
		return "leaf"
	if vfx_type in ["slash", "crystal_snap", "gale_cutter", "sky_plunge", "sting"]:
		return "slash"
	return "star"

func _spawn_cast_particles(vfx_type: String, move_type: String, a: Vector2, b: Vector2, col: Color, surge: bool) -> void:
	var dir := (b - a).normalized()
	if dir.length() < 0.01:
		dir = Vector2.RIGHT
	var perp := Vector2(-dir.y, dir.x)
	# Physical melee contact moves do NOT throw glowing stars across the arena!
	# Only kick up soft earthy push-off dust puffs behind the attacker's feet.
	if vfx_type in ["tackle", "pounce", "slash", "peck", "ember_dash"]:
		for i in range(6):
			var back_dir := (-dir).rotated(randf_range(-0.55, 0.35))
			var spd := randf_range(55.0, 145.0)
			_particles.append({
				"kind": "flame" if vfx_type in ["ember_bite", "ember_dash"] else "dust",
				"pos": a + Vector2(-dir.x * 24.0 + randf_range(-16.0, 16.0), 56.0 + randf_range(-8.0, 10.0)),
				"vel": back_dir * spd + Vector2(0.0, -randf_range(16.0, 48.0)),
				"grav": 70.0, "drag": 0.90,
				"rot": randf() * TAU, "vrot": randf_range(-2.2, 2.2),
				"sz0": randf_range(14.0, 24.0), "sz1": randf_range(24.0, 38.0),
				"col": Color(1.0, 0.54, 0.20, 0.78) if vfx_type in ["ember_bite", "ember_dash"] else Color(0.84, 0.78, 0.64, 0.60),
				"t": 0.0, "dur": randf_range(0.24, 0.40),
			})
		return
	var p_kind := _particle_kind_for(vfx_type, move_type)
	# Cast aura ring around attacker!
	_particles.append({
		"kind": "ring", "pos": a, "vel": Vector2.ZERO, "grav": 0.0, "drag": 1.0,
		"rot": 0.0, "vrot": 0.0, "sz0": 24.0, "sz1": 115.0 if surge else 86.0,
		"col": col, "t": 0.0, "dur": 0.30,
	})
	var n := 22 if surge else 14
	for i in range(n):
		var spread := randf_range(-0.55, 0.55)
		var vdir := dir.rotated(spread)
		var spd := randf_range(140.0, 420.0)
		var sz := randf_range(18.0, 44.0)
		_particles.append({
			"kind": p_kind,
			"pos": a + perp * randf_range(-24.0, 24.0) + Vector2(0.0, randf_range(-16.0, 16.0)),
			"vel": vdir * spd,
			"grav": 180.0 if p_kind == "drop" else (-55.0 if p_kind == "flame" else 30.0),
			"drag": 0.94,
			"rot": atan2(vdir.y, vdir.x), "vrot": randf_range(-4.5, 4.5) if p_kind == "leaf" else 0.0,
			"sz0": sz, "sz1": sz * 0.25,
			"col": col.lerp(Color(1.0, 0.96, 0.80), randf() * 0.35),
			"t": 0.0, "dur": randf_range(0.32, 0.58),
		})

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

func play_bond_arc(from_pos: Vector2, to_pos: Vector2, is_heirloom: bool = false, duration: float = 0.56) -> void:
	_effects.append({
		"vfx": "bond_arc",
		"col": Color(1.0, 0.88, 0.42) if is_heirloom else Color(0.42, 0.90, 1.0),
		"from": from_pos,
		"to": to_pos,
		"t": 0.0,
		"dur": duration,
		"surge": is_heirloom,
		"seed": randi() % 997,
		"impact_spawned": true,
	})
	queue_redraw()

func play_bond_seal(center: Vector2, seal_idx: int, is_heirloom: bool = false, duration: float = 0.72) -> void:
	_effects.append({
		"vfx": "bond_seal",
		"col": Color(1.0, 0.88, 0.42) if (seal_idx >= 3 or is_heirloom) else Color(0.42, 0.92, 1.0),
		"from": center,
		"to": center,
		"t": 0.0,
		"dur": duration,
		"surge": is_heirloom,
		"seal_idx": clampi(seal_idx, 1, 3),
		"seed": randi() % 997,
		"impact_spawned": true,
	})
	for i in range(8 + seal_idx * 4):
		var ang := randf() * TAU
		var rad := randf_range(95.0, 145.0)
		var start_p := center + Vector2(cos(ang), sin(ang)) * rad
		var vel := (center - start_p).normalized() * randf_range(120.0, 210.0)
		_particles.append({
			"kind": "sparkle",
			"pos": start_p,
			"vel": vel,
			"grav": 0.0,
			"drag": 0.96,
			"rot": ang, "vrot": randf_range(-4.0, 4.0),
			"sz0": randf_range(14.0, 26.0), "sz1": 4.0,
			"col": Color(1.0, 0.92, 0.52) if (i % 2 == 0 or seal_idx >= 3) else Color(0.46, 0.94, 1.0),
			"t": 0.0, "dur": randf_range(0.36, 0.58),
		})
	queue_redraw()

func play_bond_shatter(center: Vector2, failed_seal: int = 1, duration: float = 0.52) -> void:
	_effects.append({
		"vfx": "bond_shatter",
		"col": Color(0.62, 0.88, 1.0),
		"from": center,
		"to": center,
		"t": 0.0,
		"dur": duration,
		"surge": false,
		"seal_idx": clampi(failed_seal, 1, 3),
		"seed": randi() % 997,
		"impact_spawned": true,
	})
	for i in range(18):
		var ang := (TAU * float(i)) / 18.0 + randf_range(-0.15, 0.15)
		var spd := randf_range(170.0, 340.0)
		_particles.append({
			"kind": "sparkle",
			"pos": center + Vector2(cos(ang), sin(ang)) * randf_range(28.0, 68.0),
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"grav": 240.0,
			"drag": 0.95,
			"rot": ang, "vrot": randf_range(-9.0, 9.0),
			"sz0": randf_range(14.0, 24.0), "sz1": 2.0,
			"col": Color(0.75, 0.94, 1.0) if (i % 2 == 0) else Color(1.0, 0.82, 0.58),
			"t": 0.0, "dur": randf_range(0.36, 0.56),
		})
	queue_redraw()

func play_bond_forged(center: Vector2, from_pos: Vector2, duration: float = 1.05) -> void:
	_effects.append({
		"vfx": "bond_forged",
		"col": Color(1.0, 0.90, 0.42),
		"from": from_pos,
		"to": center,
		"t": 0.0,
		"dur": duration,
		"surge": true,
		"seed": randi() % 997,
		"impact_spawned": true,
	})
	_screen_flash_col = Color(1.0, 0.94, 0.68, 0.28)
	_screen_flash_dur = 0.45
	_screen_flash_t = 0.0
	for i in range(26):
		var ang := randf() * TAU
		var rad := randf_range(14.0, 88.0)
		_particles.append({
			"kind": "sparkle",
			"pos": center + Vector2(cos(ang) * rad, sin(ang) * rad * 0.75),
			"vel": Vector2(randf_range(-65.0, 65.0), randf_range(-190.0, -75.0)),
			"grav": -25.0,
			"drag": 0.96,
			"rot": randf() * TAU, "vrot": randf_range(-5.0, 5.0),
			"sz0": randf_range(16.0, 34.0), "sz1": 4.0,
			"col": Color(1.0, 0.90, 0.42) if (i % 3 == 0) else (Color(0.38, 0.98, 0.72) if (i % 3 == 1) else Color(0.54, 0.94, 1.0)),
			"t": 0.0, "dur": randf_range(0.55, 0.95),
		})
	queue_redraw()

func clear_all() -> void:
	_effects.clear()
	_particles.clear()
	_screen_flash_t = _screen_flash_dur
	queue_redraw()
	if _glow_layer != null:
		_glow_layer.queue_redraw()

func _process(delta: float) -> void:
	var dirty := false
	if _screen_flash_t < _screen_flash_dur:
		_screen_flash_t = minf(_screen_flash_dur, _screen_flash_t + delta)
		dirty = true
	if not _effects.is_empty():
		var kept: Array[Dictionary] = []
		for fx in _effects:
			fx["t"] = float(fx["t"]) + delta
			var p := clampf(float(fx["t"]) / maxf(0.01, float(fx["dur"])), 0.0, 1.0)
			if p >= 0.44 and not bool(fx.get("impact_spawned", false)):
				fx["impact_spawned"] = true
				var dest: Vector2 = fx["to"]
				var mtype := str(fx.get("move_type", "Normal"))
				var vtype := str(fx.get("vfx", "impact"))
				if vtype != "prism_throw" and not (vtype in ["tackle", "pounce", "slash", "peck", "ember_dash"]):
					trigger_impact_burst(dest, mtype, vtype, false, bool(fx.get("surge", false)))
			if float(fx["t"]) < float(fx["dur"]):
				kept.append(fx)
		_effects = kept
		dirty = true
	if not _particles.is_empty():
		var p_kept: Array[Dictionary] = []
		for pt in _particles:
			pt["t"] = float(pt["t"]) + delta
			if float(pt["t"]) < float(pt["dur"]):
				var vel: Vector2 = pt["vel"]
				vel.y += float(pt["grav"]) * delta
				vel *= pow(float(pt["drag"]), delta * 60.0)
				pt["vel"] = vel
				pt["pos"] = (pt["pos"] as Vector2) + vel * delta
				var vr := float(pt["vrot"])
				if absf(vr) > 0.01:
					pt["rot"] = float(pt["rot"]) + vr * delta
				elif vel.length() > 12.0:
					pt["rot"] = atan2(vel.y, vel.x)
				p_kept.append(pt)
		_particles = p_kept
		dirty = true
	if dirty:
		queue_redraw()
		if _glow_layer != null:
			_glow_layer.queue_redraw()

func _draw_tex_centered(canvas: Control, tex: Texture2D, pos: Vector2, size_px: float, rot: float, col: Color, stretch_x: float = 1.0) -> void:
	if tex == null or col.a <= 0.005:
		return
	var hs := size_px * 0.5
	canvas.draw_set_transform(pos, rot, Vector2(stretch_x, 1.0))
	canvas.draw_texture_rect(tex, Rect2(-hs, -hs, size_px, size_px), false, col)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_additive_layer() -> void:
	if _glow_layer == null:
		return
	# 1. Atmospheric elemental wash during big casts / impacts!
	if _screen_flash_t < _screen_flash_dur:
		var fp := _screen_flash_t / maxf(0.01, _screen_flash_dur)
		var fa := sin(fp * PI) * 0.16
		_glow_layer.draw_rect(Rect2(Vector2.ZERO, size), Color(_screen_flash_col.r, _screen_flash_col.g, _screen_flash_col.b, fa), true)

	# 2. Luminous additive glow halos, flame plumes, crescent slashes & star flares per active move!
	for fx in _effects:
		var p := clampf(float(fx["t"]) / maxf(0.01, float(fx["dur"])), 0.0, 1.0)
		var vfx := str(fx["vfx"])
		var col: Color = fx["col"]
		var a: Vector2 = fx["from"]
		var b: Vector2 = fx["to"]
		var dir := (b - a).normalized()
		if dir.length() < 0.01:
			dir = Vector2.RIGHT
		var ang := atan2(dir.y, dir.x)
		var alpha := sin(p * PI)
		if vfx == "prism_throw":
			continue

		# Cast-origin radiant glow pulse
		if p < 0.55:
			var ca := sin((p / 0.55) * PI)
			_draw_tex_centered(_glow_layer, _tex_glow, a, 128.0 + p * 60.0, 0.0, Color(col.r, col.g, col.b, ca * 0.55))

		# High-impact painterly additive blooms for projectiles & slashes!
		if vfx in ["cinder_wisp", "burst", "ember_dash", "eruption", "supernova", "meteor", "inferno_vortex"]:
			var u := clampf(p / 0.62, 0.0, 1.0)
			var head := a.lerp(b, u)
			_draw_tex_centered(_glow_layer, _tex_glow, head, 130.0 if vfx in ["supernova", "inferno_vortex"] else 92.0, 0.0, Color(1.0, 0.52, 0.14, alpha * 0.75))
			_draw_tex_centered(_glow_layer, _tex_flame, head, 96.0, ang, Color(1.0, 0.88, 0.42, alpha * 0.92), 1.45)
			if p > 0.36:
				var iu := clampf((p - 0.36) / 0.64, 0.0, 1.0)
				_draw_tex_centered(_glow_layer, _tex_glow, b, 150.0 + iu * 120.0, 0.0, Color(1.0, 0.46, 0.12, (1.0 - iu) * 0.80))
				_draw_tex_centered(_glow_layer, _tex_star, b, 110.0 + iu * 40.0, iu * 2.5, Color(1.0, 0.94, 0.65, (1.0 - iu) * 0.92))
		elif vfx in ["slash", "gale_cutter", "crystal_snap"]:
			var su := clampf((p - 0.15) / 0.72, 0.0, 1.0)
			if su > 0.0:
				var sa := sin(su * PI)
				_draw_tex_centered(_glow_layer, _tex_slash, b, 168.0, -0.65 + su * 1.1, Color(col.r, col.g, col.b, sa * 0.95), 1.25)
				_draw_tex_centered(_glow_layer, _tex_slash, b, 142.0, 2.35 - su * 1.1, Color(1.0, 0.98, 0.92, sa * 0.88), 1.15)
				_draw_tex_centered(_glow_layer, _tex_glow, b, 145.0, 0.0, Color(col.r, col.g, col.b, sa * 0.58))
		elif vfx in ["wave", "aqua_jet", "vortex", "maelstrom", "tsunami", "dew_trail"]:
			var u := clampf(p / 0.64, 0.0, 1.0)
			var head := a.lerp(b, u)
			_draw_tex_centered(_glow_layer, _tex_glow, head, 108.0, 0.0, Color(0.20, 0.82, 1.0, alpha * 0.68))
			_draw_tex_centered(_glow_layer, _tex_drop, head, 78.0, ang, Color(0.75, 0.96, 1.0, alpha * 0.92), 1.55)
			if p > 0.38:
				var iu := clampf((p - 0.38) / 0.62, 0.0, 1.0)
				_draw_tex_centered(_glow_layer, _tex_ring, b, 50.0 + iu * 165.0, 0.0, Color(0.38, 0.90, 1.0, (1.0 - iu) * 0.88))
		elif vfx in ["beam", "aether_nova", "prism_shroud", "worldbloom"]:
			var mid := a.lerp(b, 0.5)
			_draw_tex_centered(_glow_layer, _tex_glow, mid, 140.0, ang, Color(col.r, col.g, col.b, alpha * 0.55), 2.4)
			_draw_tex_centered(_glow_layer, _tex_star, b, 128.0 + p * 54.0, p * 4.0, Color(1.0, 0.95, 1.0, alpha * 0.92))
		elif vfx in ["tackle", "pounce", "bite", "peck"]:
			if p >= 0.48:
				var iu := clampf((p - 0.48) / 0.52, 0.0, 1.0)
				var hit_pt := b - dir * 32.0
				_draw_tex_centered(_glow_layer, _tex_glow, hit_pt, 96.0 + iu * 64.0, 0.0, Color(1.0, 0.94, 0.76, (1.0 - iu) * 0.58))
				_draw_tex_centered(_glow_layer, _tex_star, hit_pt, 84.0 + iu * 36.0, iu * 2.2, Color(1.0, 0.97, 0.84, (1.0 - iu) * 0.72))
		else:
			if p > 0.34:
				var iu := clampf((p - 0.34) / 0.66, 0.0, 1.0)
				_draw_tex_centered(_glow_layer, _tex_glow, b, 118.0 + iu * 74.0, 0.0, Color(col.r, col.g, col.b, (1.0 - iu) * 0.62))

	# 3. Real 60 FPS Additive Physics Particles (skip opaque earthy dust clouds, drawn in _draw())!
	for pt in _particles:
		var kind := str(pt["kind"])
		if kind == "dust":
			continue
		var u := clampf(float(pt["t"]) / maxf(0.01, float(pt["dur"])), 0.0, 1.0)
		var fade := sin(u * PI) if u < 0.25 else (1.0 - u)
		var sz := lerpf(float(pt["sz0"]), float(pt["sz1"]), u)
		var col: Color = pt["col"]
		var draw_col := Color(col.r, col.g, col.b, clampf(fade * 0.95, 0.0, 1.0))
		var pos: Vector2 = pt["pos"]
		var rot := float(pt["rot"])
		match kind:
			"flame":
				_draw_tex_centered(_glow_layer, _tex_flame, pos, sz, rot, draw_col, 1.35)
			"star":
				_draw_tex_centered(_glow_layer, _tex_star, pos, sz, rot, draw_col, 1.0)
			"slash":
				_draw_tex_centered(_glow_layer, _tex_slash, pos, sz, rot, draw_col, 1.2)
			"ring":
				_draw_tex_centered(_glow_layer, _tex_ring, pos, sz, 0.0, draw_col, 1.0)
			"leaf":
				_draw_tex_centered(_glow_layer, _tex_leaf, pos, sz, rot, draw_col, 1.15)
			"drop":
				_draw_tex_centered(_glow_layer, _tex_drop, pos, sz, rot, draw_col, 1.35)
			_:
				_draw_tex_centered(_glow_layer, _tex_glow, pos, sz, 0.0, draw_col, 1.0)

func _draw() -> void:
	for pt in _particles:
		if str(pt["kind"]) != "dust":
			continue
		var u := clampf(float(pt["t"]) / maxf(0.01, float(pt["dur"])), 0.0, 1.0)
		var fade := (sin(u * PI) if u < 0.25 else (1.0 - u)) * 0.56
		var sz := lerpf(float(pt["sz0"]), float(pt["sz1"]), u) * 0.5
		var pos: Vector2 = pt["pos"]
		var c: Color = pt["col"]
		draw_circle(pos, sz, Color(c.r, c.g, c.b, fade))
		draw_circle(pos + Vector2(sz * 0.45, sz * 0.15), sz * 0.72, Color(c.r * 1.04, c.g * 1.04, c.b * 1.02, fade * 0.8))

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
			"sting":
				_draw_sting(a, b, p, col)
			"bug_swarm":
				_draw_bug_swarm(a, b, p, col, sd)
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
			"bond_arc":
				_draw_bond_arc(a, b, p, col)
			"bond_seal":
				_draw_bond_seal(b, p, int(fx.get("seal_idx", 1)), col)
			"bond_shatter":
				_draw_bond_shatter(b, p, int(fx.get("seal_idx", 1)), col)
			"bond_forged":
				_draw_bond_forged(a, b, p, col)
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
	# Pure physical melee contact VFX — ZERO thrown projectiles across the field!
	# 1. Soft earthy dust puffs kicked up behind the charging attacker's stride (p = 0.16..0.60)
	var dir := (b - a).normalized()
	var contact_pt := b - dir * 34.0
	if p >= 0.14 and p < 0.66:
		var steps := 5 if is_fast else 4
		for i in range(steps):
			var t0 := 0.18 + float(i) * 0.072
			var du := clampf((p - t0) / 0.28, 0.0, 1.0)
			if du <= 0.0 or du >= 1.0:
				continue
			var frac := clampf(float(i) / float(steps), 0.06, 0.80)
			var base_p := a.lerp(contact_pt, frac) + Vector2(-dir.x * (16.0 + du * 24.0), 62.0 - du * 18.0)
			var rad := (11.0 + du * 13.0) * (1.0 - du * 0.25)
			var al := (1.0 - du) * 0.46
			draw_circle(base_p, rad, Color(0.86, 0.81, 0.68, al))
			draw_circle(base_p + Vector2(-dir.x * 10.0, 4.0), rad * 0.68, Color(0.92, 0.88, 0.76, al * 0.72))
	# 2. Heavy physical collision crunch right where the two bodies slam together (p >= 0.48)!
	if p >= 0.48:
		var iu := clampf((p - 0.48) / 0.52, 0.0, 1.0)
		var alpha := pow(1.0 - iu, 1.25)
		draw_circle(contact_pt, 18.0 + iu * 42.0, Color(1.0, 0.96, 0.86, alpha * 0.56))
		draw_arc(contact_pt, 20.0 + iu * 72.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, alpha * 0.88), 5.5 * (1.0 - iu * 0.5), true)
		for k in range(10):
			var ang := float(k) * (TAU / 10.0) + (0.35 if is_fast else 0.12)
			var r0 := 16.0 + iu * 22.0
			var r1 := 34.0 + iu * 62.0
			draw_line(contact_pt + Vector2(cos(ang), sin(ang)) * r0, contact_pt + Vector2(cos(ang), sin(ang)) * r1, Color(1.0, 0.95, 0.78, alpha), 3.8, true)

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
	# MASSIVE molten orange-hot jaws clamping down + giant fiery canine fangs & blazing sparks!
	var clamp_u := sin(clampf(p / 0.56, 0.0, 1.0) * PI)
	var gap := lerpf(132.0, 6.0, clamp_u)
	var alpha := 1.0 - maxf(0.0, (p - 0.66) / 0.34)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		# Fiery curved jaw ridge behind the fangs
		var arch_pts := PackedVector2Array()
		for ai in range(-6, 7):
			var u := float(ai) / 6.0
			var ax := b.x + u * 108.0
			var ay := b.y + side * (gap + 14.0 + u * u * 24.0)
			arch_pts.append(Vector2(ax, ay))
		draw_polyline(arch_pts, Color(1.0, 0.34, 0.08, alpha * 0.85), 14.0, true)
		draw_polyline(arch_pts, Color(1.0, 0.78, 0.24, alpha * 0.90), 5.0, true)
		# 5 massive sculpted fangs per jaw (outer canines extra long & fierce!)
		for ti in range(-2, 3):
			var tx: float = b.x + float(ti) * 40.0
			var is_canine: bool = (absi(ti) == 2 or absi(ti) == 1)
			var fang_h: float = 68.0 if absi(ti) == 1 else (58.0 if absi(ti) == 2 else 46.0)
			var fang_hw: float = 17.5 if is_canine else 14.5
			var base_y: float = b.y + side * (gap + absf(float(ti)) * 7.0)
			var tip_y: float = base_y - side * fang_h
			# Outer fiery halo glow around each giant tooth
			var halo := PackedVector2Array([Vector2(tx - fang_hw - 4.0, base_y + side * 4.0), Vector2(tx + fang_hw + 4.0, base_y + side * 4.0), Vector2(tx, tip_y - side * 7.0)])
			draw_colored_polygon(halo, Color(1.0, 0.36, 0.08, alpha * 0.52))
			# Molten orange-gold tooth body
			var tri := PackedVector2Array([Vector2(tx - fang_hw, base_y), Vector2(tx + fang_hw, base_y), Vector2(tx, tip_y)])
			draw_colored_polygon(tri, Color(1.0, 0.62, 0.16, alpha * 0.96))
			# White-hot luminous core
			var inner := PackedVector2Array([Vector2(tx - fang_hw * 0.52, base_y), Vector2(tx + fang_hw * 0.52, base_y), Vector2(tx, tip_y + side * 11.0)])
			draw_colored_polygon(inner, Color(1.0, 0.96, 0.76, alpha * 0.98))
	if p > 0.24:
		var cr := (p - 0.24) / 0.76
		draw_arc(b, 34.0 + cr * 145.0, 0.0, TAU, 32, Color(1.0, 0.44, 0.12, (1.0 - cr) * 0.92), 9.0, true)
		draw_arc(b, 20.0 + cr * 108.0, 0.0, TAU, 26, Color(1.0, 0.86, 0.34, (1.0 - cr) * 0.80), 4.5, true)
		for k in range(14):
			var ang := float(k) * (TAU / 14.0) + cr * 0.7
			var rad := 36.0 + cr * (120.0 + float(k % 3) * 18.0)
			draw_circle(b + Vector2(cos(ang), sin(ang)) * rad, 8.5 * (1.0 - cr) + 1.5, Color(1.0, 0.82, 0.28, 1.0 - cr))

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

func _draw_sting(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	var dir := (b - a).normalized()
	if dir.length() < 0.01:
		dir = Vector2.RIGHT
	var perp := Vector2(-dir.y, dir.x)
	var lp := clampf(p / 0.65, 0.0, 1.0)
	var tip := a.lerp(b, lp)
	var alpha := sin(clampf(p, 0.0, 1.0) * PI)
	var pts := PackedVector2Array([
		tip + dir * 28.0,
		tip - dir * 26.0 + perp * 11.0,
		tip - dir * 18.0,
		tip - dir * 26.0 - perp * 11.0,
	])
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, alpha * 0.95))
	draw_line(tip - dir * 48.0, tip + dir * 24.0, Color(1.0, 0.98, 0.72, alpha), 3.5, true)
	if p > 0.45:
		var ip := clampf((p - 0.45) / 0.55, 0.0, 1.0)
		draw_arc(b, 14.0 + ip * 62.0, 0.0, TAU, 24, Color(col.r, col.g, col.b, (1.0 - ip) * 0.85), 4.0, true)

func _draw_bug_swarm(a: Vector2, b: Vector2, p: float, col: Color, sd: float) -> void:
	var dir := (b - a).normalized()
	if dir.length() < 0.01:
		dir = Vector2.RIGHT
	var perp := Vector2(-dir.y, dir.x)
	for i in range(10):
		var fi := float(i)
		var delay := fi * 0.045
		var lp := clampf((p - delay) / 0.58, 0.0, 1.0)
		if lp <= 0.0 or lp >= 1.0:
			continue
		var wave := sin(lp * TAU * 2.2 + fi * 1.7 + sd) * (24.0 + (i % 3) * 14.0)
		var pos := a.lerp(b, lp) + perp * wave
		var alpha := sin(lp * PI)
		draw_line(pos - dir * 22.0, pos + dir * 8.0, Color(col.r, col.g, col.b, alpha * 0.92), 4.5, true)
		draw_circle(pos + dir * 6.0, 4.2, Color(1.0, 0.96, 0.62, alpha))
	if p > 0.35:
		var rp := clampf((p - 0.35) / 0.65, 0.0, 1.0)
		draw_arc(b, 18.0 + rp * 82.0, 0.0, TAU, 28, Color(col.r, col.g, col.b, (1.0 - rp) * 0.75), 3.2, true)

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

func _draw_diamond_seal(pos: Vector2, radius: float, fill_col: Color, rim_col: Color, glow_a: float = 0.0) -> void:
	if glow_a > 0.01:
		draw_circle(pos, radius * 1.9, Color(rim_col.r, rim_col.g, rim_col.b, glow_a * 0.35))
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -radius * 1.32),
		pos + Vector2(radius * 0.92, 0.0),
		pos + Vector2(0.0, radius * 1.32),
		pos + Vector2(-radius * 0.92, 0.0),
	])
	draw_colored_polygon(pts, fill_col)
	draw_polyline(pts + PackedVector2Array([pts[0]]), rim_col, 2.4, true)

func _draw_bond_arc(a: Vector2, b: Vector2, p: float, col: Color) -> void:
	var steps := 26
	var head_i := maxi(1, int(round(p * float(steps))))
	var pts_main := PackedVector2Array()
	var pts_wave := PackedVector2Array()
	for i in range(head_i + 1):
		var u := float(i) / float(steps)
		var base := a.lerp(b, u) + Vector2(0.0, -sin(u * PI) * 112.0)
		var osc := sin(u * PI * 5.0 - p * 12.0) * 12.0 * sin(u * PI)
		pts_main.append(base)
		pts_wave.append(base + Vector2(0.0, osc))
	var fade := clampf(1.0 - maxf(0.0, (p - 0.78) / 0.22), 0.0, 1.0)
	if pts_main.size() >= 2:
		draw_polyline(pts_main, Color(col.r, col.g, col.b, 0.34 * fade), 11.0, true)
		draw_polyline(pts_main, Color(1.0, 0.98, 0.88, 0.88 * fade), 3.2, true)
		draw_polyline(pts_wave, Color(1.0, 0.88, 0.44, 0.72 * fade), 2.4, true)
	var head_pos := a.lerp(b, p) + Vector2(0.0, -sin(p * PI) * 112.0)
	_draw_diamond_seal(head_pos, 13.0, Color(0.55, 0.95, 1.0, 0.96 * fade), Color(1.0, 0.96, 0.78, 0.98 * fade), fade)
	draw_circle(a, 16.0 + sin(p * PI) * 14.0, Color(col.r, col.g, col.b, 0.35 * fade))

func _draw_bond_seal(center: Vector2, p: float, seal_idx: int, col: Color) -> void:
	var env := clampf(sin(minf(p, 0.92) * PI), 0.25, 1.0) * clampf((1.0 - p) * 5.5, 0.0, 1.0)
	var ring_radii := [104.0, 82.0, 62.0]
	var seal_offsets := [
		Vector2(-78.0, -48.0),
		Vector2(78.0, -48.0),
		Vector2(0.0, -108.0),
	]
	for ri in range(seal_idx):
		var r: float = ring_radii[ri]
		var is_cur := (ri == seal_idx - 1)
		var sweep := clampf(p * 1.85, 0.0, 1.0) if is_cur else 1.0
		var rot := (p * 1.4 if ri % 2 == 0 else -p * 1.6) + float(ri) * 0.8
		var rcol := Color(1.0, 0.88, 0.38, 0.90 * env) if (ri == 2 or is_cur) else Color(0.42, 0.92, 1.0, 0.72 * env)
		var segs := 36
		var rpts := PackedVector2Array()
		var max_s := maxi(2, int(round(sweep * float(segs))))
		for s in range(max_s + 1):
			var ang := rot + (TAU * float(s)) / float(segs)
			rpts.append(center + Vector2(cos(ang) * r, sin(ang) * r * 0.78))
		if rpts.size() >= 2:
			draw_polyline(rpts, Color(rcol.r, rcol.g, rcol.b, rcol.a * 0.32), 9.0, true)
			draw_polyline(rpts, rcol, 3.0 if is_cur else 2.2, true)
	if p < 0.55:
		var sp := p / 0.55
		var sr := 36.0 + sp * 96.0
		draw_arc(center, sr, 0.0, TAU, 36, Color(col.r, col.g, col.b, (1.0 - sp) * 0.85), 3.6 * (1.0 - sp) + 1.0, true)
	for si in range(3):
		var spos: Vector2 = center + seal_offsets[si]
		spos.y += sin(p * PI * 2.0 + float(si) * 1.4) * 4.0
		if si < seal_idx:
			var is_new := (si == seal_idx - 1)
			var sc := 1.0 + (sin(minf(1.0, p * 2.2) * PI) * 0.45 if is_new else 0.0)
			var d_fill := Color(1.0, 0.90, 0.42, 0.98 * env) if si == 2 else Color(0.46, 0.94, 1.0, 0.98 * env)
			_draw_diamond_seal(spos, 11.5 * sc, d_fill, Color(1.0, 0.98, 0.88, env), env if is_new else env * 0.55)
		else:
			_draw_diamond_seal(spos, 8.0, Color(0.14, 0.24, 0.36, 0.45 * env), Color(0.45, 0.70, 0.88, 0.55 * env), 0.0)

func _draw_bond_shatter(center: Vector2, p: float, failed_seal: int, col: Color) -> void:
	var fade := clampf(1.0 - p, 0.0, 1.0)
	var expand := 1.0 + p * 0.72
	for ri in range(failed_seal):
		var r := (104.0 - float(ri) * 20.0) * expand
		for seg in range(6):
			var a0 := (TAU * float(seg)) / 6.0 + p * 0.65 + float(ri) * 0.4
			var a1 := a0 + 0.52 * fade
			draw_arc(center, r, a0, a1, 8, Color(col.r, col.g, col.b, fade * 0.88), 3.2, true)

func _draw_bond_forged(from_pos: Vector2, center: Vector2, p: float, col: Color) -> void:
	var fade := clampf(1.0 - maxf(0.0, (p - 0.68) / 0.32), 0.0, 1.0)
	var tether_pts := PackedVector2Array()
	for i in range(21):
		var u := float(i) / 20.0
		var pt := from_pos.lerp(center, u) + Vector2(0.0, -sin(u * PI) * 48.0 + sin(u * PI * 4.0 - p * 8.0) * 6.0 * sin(u * PI))
		tether_pts.append(pt)
	draw_polyline(tether_pts, Color(1.0, 0.88, 0.38, 0.30 * fade), 10.0, true)
	draw_polyline(tether_pts, Color(0.48, 0.98, 0.78, 0.85 * fade), 3.0, true)
	var conv := clampf(p * 2.4, 0.0, 1.0)
	var crest_c := center + Vector2(0.0, -74.0)
	var crest_offs: Array[Vector2] = [Vector2(-78.0, -48.0), Vector2(78.0, -48.0), Vector2(0.0, -108.0)]
	for off: Vector2 in crest_offs:
		var sp: Vector2 = (center + off).lerp(crest_c, conv)
		_draw_diamond_seal(sp, lerpf(11.0, 15.0, conv), Color(1.0, 0.92, 0.46, fade), Color(1.0, 1.0, 0.94, fade), fade)
	draw_arc(center, 44.0 + p * 98.0, 0.0, TAU, 40, Color(0.38, 0.98, 0.68, fade * 0.82), 4.2 * fade + 1.0, true)
	draw_arc(center, 26.0 + p * 68.0, 0.0, TAU, 36, Color(col.r, col.g, col.b, fade * 0.90), 3.2 * fade + 1.0, true)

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
	var dir := (b - a).normalized()
	var ang := atan2(dir.y, dir.x)
	var fade := 1.0 - maxf(0.0, (p - 0.48) / 0.52)
	for i in range(6):
		var tu := maxf(0.0, u - float(i) * 0.055)
		var tp := a.lerp(b, tu)
		var sz := 66.0 - float(i) * 8.0
		_draw_tex_centered(self, _tex_flame, tp, sz, ang, Color(1.0, 0.46 + float(i) * 0.07, 0.14, fade * (0.86 - float(i) * 0.11)), 1.55)
	if p >= 0.44:
		var iu := (p - 0.44) / 0.56
		_draw_tex_centered(self, _tex_ring, b, 42.0 + iu * 140.0, 0.0, Color(1.0, 0.56, 0.16, (1.0 - iu) * 0.90))

func _draw_aqua_jet(a: Vector2, b: Vector2, p: float) -> void:
	var u := clampf(p / 0.48, 0.0, 1.0)
	var dir := (b - a).normalized()
	var ang := atan2(dir.y, dir.x)
	var fade := 1.0 - maxf(0.0, (p - 0.48) / 0.52)
	for i in range(7):
		var tu := maxf(0.0, u - float(i) * 0.055)
		var tp := a.lerp(b, tu) + Vector2(0.0, sin(float(i) * 1.6 + p * 18.0) * 6.0)
		var sz := 62.0 - float(i) * 6.5
		_draw_tex_centered(self, _tex_drop, tp, sz, ang, Color(0.24, 0.84, 1.0, fade * (0.88 - float(i) * 0.10)), 1.75)
		_draw_tex_centered(self, _tex_glow, tp, sz * 0.72, 0.0, Color(0.88, 0.99, 1.0, fade * (0.62 - float(i) * 0.07)))
	if p >= 0.42:
		var iu := (p - 0.42) / 0.58
		_draw_tex_centered(self, _tex_ring, b, 38.0 + iu * 144.0, 0.0, Color(0.42, 0.92, 1.0, (1.0 - iu) * 0.92))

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
	var dir := (b - a).normalized()
	var base_ang := atan2(dir.y, dir.x)
	for k in range(5):
		var u := clampf((p - float(k) * 0.055) / 0.68, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		var swirl := sin(u * TAU * 1.3 + float(k) * 1.2 + sd * 0.03) * 26.0
		var pos := a.lerp(b, u) + Vector2(0.0, swirl - 10.0)
		var fade := sin(u * PI)
		_draw_tex_centered(self, _tex_flame, pos, 54.0, base_ang, Color(1.0, 0.42, 0.10, fade * 0.90), 1.45)
		_draw_tex_centered(self, _tex_glow, pos, 44.0, 0.0, Color(1.0, 0.86, 0.34, fade * 0.78))
