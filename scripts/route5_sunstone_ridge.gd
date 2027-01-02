extends "res://scripts/sunmeadow_gameplay.gd"

# Route 5: Sunstone Ridge — East Branch off Verdant Highlands!
# Faithfully mirrors the Sunstone Ridge concept map:
#  - Seamless two-way West Trailhead <-> Verdant Highlands East Trailhead
#  - Sun-drenched terracotta canyon cliffs, autumn-gold birch & cedar groves, red-earth switchback trails
#  - Canyon Stream meandering NW -> SE crossed by 3 handcrafted walkable arched Timber Footbridges
#  - South-Center: Highland Prospectors' Mining Camp (enterable Sunstone Mine Cave tunnel, ore minecarts,
#    stone smelting furnace, cozy cream-canvas pavilion tent, Foreman Brann & RuneScape-style dense 3-4 ore clusters!)
#  - East-Center: Hijacked Frontier Caravan Watchpost (wooden watchtower gatehouse, log palisade walls,
#    crimson Syndicate banners, Sergeant Korr & Scout Vel double-battle!)
#  - North-East Plateau: Ancient Sunstone Cairn Sanctuary housing the golden-amber Sunstone Rune Keystone!

const R5_WORLD_MIN := Vector2(-48.0, -48.0)
const R5_WORLD_SIZE := Vector2(96.0, 96.0)
const R5_SPLAT_PATH := "res://assets/textures/route5_sunstone_splat.png"

const R5_CAMP_CENTER := Vector2(-6.5, 22.5)
const R5_MINE_DOOR_XZ := Vector2(-15.5, 13.5)
const R5_WATCHPOST_CENTER := Vector2(24.5, 9.0)
const R5_CAIRN_CENTER := Vector2(20.5, -22.5)
const R5_CAIRN_PED_XZ := Vector2(20.5, -19.2)

const R5_BR_WEST_C := Vector2(-14.5, -9.5)
const R5_BR_WEST_DEG := -34.0
const R5_BR_LOWER_C := Vector2(12.0, 15.5)
const R5_BR_LOWER_DEG := -36.0
const R5_BR_UPPER_C := Vector2(10.5, 2.5)
const R5_BR_UPPER_DEG := 28.0
const R5_BR_SPAN := 11.2
const R5_BR_HALF_W := 1.78

const R5_STREAM_POINTS: Array[Vector2] = [
	Vector2(-30.0, -48.0),
	Vector2(-24.0, -28.0),
	Vector2(-15.0, -10.0),
	Vector2( -4.0,   1.0),
	Vector2(  8.0,  10.0),
	Vector2( 16.0,  22.0),
	Vector2( 22.0,  36.0),
	Vector2( 26.0,  50.0),
]

const R5_SCOUT_A_XZ := Vector2(23.5, 7.8)
const R5_SCOUT_B_XZ := Vector2(25.4, 8.0)

var _r5_splat_img: Image = null
var _r5_splat_w: int = 1
var _r5_splat_h: int = 1

var _r5_scouts: Array[Dictionary] = []
var _r5_watchpost_battle_running: bool = false
var _r5_watchpost_prox_cd: float = 0.0
var _r5_scout_retreat_active: bool = false
var _r5_scout_retreat_on_done: Callable = Callable()
var _r5_scout_retreat_dust_t: float = 0.0

var _r5_cairn_light: OmniLight3D = null
var _r5_cairn_ring: MeshInstance3D = null
var _r5_cairn_marker: Sprite3D = null
var _r5_cairn_inter: Dictionary = {}
var _r5_furnace_light: OmniLight3D = null
var _r5_smoke_timer: float = 0.0

func _is_sunmeadow_village() -> bool:
	return false

func _get_zone_id() -> String:
	return "route5_sunstone_ridge"

func _get_zone_title() -> String:
	return "Sunstone Ridge"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(-37.5, 0.0, 12.5)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _roll_wild_encounter_level() -> int:
	return randi_range(6, 10)

func _get_minimap_config() -> Dictionary:
	return {
		"world_min": R5_WORLD_MIN,
		"world_size": R5_WORLD_SIZE,
		"splat_path": R5_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R5_STREAM_POINTS,
		"has_bridges": true,
		"bridges": [
			{"c": R5_BR_WEST_C,  "a": deg_to_rad(R5_BR_WEST_DEG),  "half_len": R5_BR_SPAN * 0.5, "half_w": R5_BR_HALF_W, "wood": true},
			{"c": R5_BR_LOWER_C, "a": deg_to_rad(R5_BR_LOWER_DEG), "half_len": R5_BR_SPAN * 0.5, "half_w": R5_BR_HALF_W, "wood": true},
			{"c": R5_BR_UPPER_C, "a": deg_to_rad(R5_BR_UPPER_DEG), "half_len": R5_BR_SPAN * 0.5, "half_w": R5_BR_HALF_W, "wood": true},
		],
		"has_fountain": false,
		"has_doors": false,
		"is_forest": false,
		"gate_markers": [
			{"pos": Vector2(-42.0, 12.5), "label": "West: Verdant Highlands"},
			{"pos": R5_MINE_DOOR_XZ,      "label": "Sunstone Mine Cave"},
		],
		"extra_buildings": [
			{"pos": R5_CAMP_CENTER,      "half": Vector2(6.5, 4.5), "col": Color(0.68, 0.50, 0.30, 1.0)},
			{"pos": R5_WATCHPOST_CENTER, "half": Vector2(4.4, 3.6), "col": Color(0.56, 0.22, 0.24, 1.0)},
			{"pos": R5_CAIRN_CENTER,     "half": Vector2(4.0, 3.4), "col": Color(0.92, 0.70, 0.24, 1.0)},
		],
		"poi_icons": [
			{"pos": R5_MINE_DOOR_XZ,     "icon": "mining",  "label": "Sunstone Mine Cave"},
			{"pos": R5_WATCHPOST_CENTER, "icon": "hunting", "label": "Hijacked Frontier Watchpost"},
			{"pos": R5_CAIRN_CENTER,     "icon": "alchemy", "label": "Ancient Sunstone Cairn"},
		],
		"neighbors": [
			{
				"side": "west", "seam": -42.5,
				"splat_path": "res://assets/textures/route4_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(-84.5, 0.0), "is_forest": true,
			},
		],
	}

func _is_pos_near_water(pos: Vector3) -> bool:
	return _r5_stream_dist_at(pos.x, pos.z) <= 12.0

func _get_wild_encounter_table(near_water: bool = false) -> Array[Dictionary]:
	# Sunstone Ridge (Lv. 6–10) — Warm Canyon & Highland Wildkin!
	if near_water:
		return [
			{"id": "puddletad", "w": 110},
			{"id": "creeknewt", "w": 95},
			{"id": "dewsnail",  "w": 85},
			{"id": "mosshell",  "w": 70},
			{"id": "ringkit",   "w": 120},
			{"id": "sootpip",   "w": 111},
			{"id": "pebblite",  "w": 4},
			{"id": "morphkin",  "w": 3},
			{"id": "pyrofox",   "w": 2},
		]
	return [
		{"id": "sootpip",    "w": 150},
		{"id": "ringkit",    "w": 125},
		{"id": "buzznib",    "w": 95},
		{"id": "peepchick",  "w": 85},
		{"id": "cottontuft", "w": 75},
		{"id": "twigsprout", "w": 59},
		{"id": "pyrofox",    "w": 5},
		{"id": "pebblite",   "w": 4},
		{"id": "morphkin",   "w": 2},
	]

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	# Walk West through the West Trailhead -> Return seamlessly to Verdant Highlands East Trailhead!
	if player.global_position.x <= -41.4 and absf(player.global_position.z - 12.5) <= 4.2:
		if not _check_zone_gate_by_target("route4_verdant_highlands", Vector3(-39.2, player.global_position.y, 12.5)):
			return
		_transition_to_zone("route4_verdant_highlands", Vector3(38.0, 0.0, 12.5), "west")

# ==============================================================================
# SPLAT & CANYON STREAM GEOMETRY HELPERS
# ==============================================================================
func _load_r5_splat() -> void:
	if _r5_splat_img != null:
		return
	var abs_p := ProjectSettings.globalize_path(R5_SPLAT_PATH)
	if FileAccess.file_exists(abs_p):
		_r5_splat_img = Image.load_from_file(abs_p)
		if _r5_splat_img != null:
			_r5_splat_w = maxi(1, _r5_splat_img.get_width())
			_r5_splat_h = maxi(1, _r5_splat_img.get_height())

func _sample_r5_splat(wx: float, wz: float) -> Color:
	if _r5_splat_img == null:
		return Color(0, 0, 0, 1)
	var sx := clampi(int((wx - R5_WORLD_MIN.x) / R5_WORLD_SIZE.x * float(_r5_splat_w)), 0, _r5_splat_w - 1)
	var sy := clampi(int((wz - R5_WORLD_MIN.y) / R5_WORLD_SIZE.y * float(_r5_splat_h)), 0, _r5_splat_h - 1)
	return _r5_splat_img.get_pixel(sx, sy)

func _r5_stream_z_at(x: float) -> float:
	if x <= R5_STREAM_POINTS[0].x:
		return R5_STREAM_POINTS[0].y
	var n := R5_STREAM_POINTS.size()
	for i in range(n - 1):
		if x <= R5_STREAM_POINTS[i + 1].x:
			var p0: Vector2 = R5_STREAM_POINTS[maxi(0, i - 1)]
			var p1: Vector2 = R5_STREAM_POINTS[i]
			var p2: Vector2 = R5_STREAM_POINTS[i + 1]
			var p3: Vector2 = R5_STREAM_POINTS[mini(n - 1, i + 2)]
			var t := clampf((x - p1.x) / maxf(0.001, p2.x - p1.x), 0.0, 1.0)
			var t2 := t * t
			var t3 := t2 * t
			return 0.5 * (2.0 * p1.y + (-p0.y + p2.y) * t + (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2 + (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3)
	return R5_STREAM_POINTS[n - 1].y

func _r5_stream_dist_at(x: float, z: float) -> float:
	var rz := _r5_stream_z_at(x)
	var dz_dx := _r5_stream_z_at(x + 0.5) - _r5_stream_z_at(x - 0.5)
	return absf(z - rz) / sqrt(1.0 + dz_dx * dz_dx)

func _is_point_in_r5_bridge_opening(wx: float, wz: float) -> bool:
	for b in [
		{"c": R5_BR_WEST_C,  "deg": R5_BR_WEST_DEG},
		{"c": R5_BR_LOWER_C, "deg": R5_BR_LOWER_DEG},
		{"c": R5_BR_UPPER_C, "deg": R5_BR_UPPER_DEG},
	]:
		var bc: Vector2 = b["c"]
		var rad := deg_to_rad(float(b["deg"]))
		var dx := wx - bc.x
		var dz := wz - bc.y
		var lx := dx * cos(rad) - dz * sin(rad)
		var lz := dx * sin(rad) + dz * cos(rad)
		if absf(lx) <= (R5_BR_SPAN * 0.5 + 0.75) and absf(lz) <= (R5_BR_HALF_W - 0.08):
			return true
	return false

func _is_r5_clear_of_roads(wx: float, wz: float, margin: float = 1.25) -> bool:
	if _r5_stream_dist_at(wx, wz) < 3.9 + margin * 0.45:
		return false
	var p := Vector2(wx, wz)
	if p.distance_to(R5_BR_WEST_C) < 6.4 or p.distance_to(R5_BR_LOWER_C) < 6.4 or p.distance_to(R5_BR_UPPER_C) < 6.4:
		return false
	if p.distance_to(R5_CAMP_CENTER) < 10.2 or p.distance_to(R5_WATCHPOST_CENTER) < 8.4 or p.distance_to(R5_CAIRN_CENTER) < 8.2:
		return false
	if p.distance_to(R5_MINE_DOOR_XZ) < 5.2:
		return false
	var c0 := _sample_r5_splat(wx, wz)
	if c0.g > 0.14 or c0.r > 0.14:
		return false
	if margin > 0.1:
		for ang_i in range(8):
			var a := float(ang_i) * (TAU / 8.0)
			var c1 := _sample_r5_splat(wx + cos(a) * margin, wz + sin(a) * margin)
			if c1.g > 0.14 or c1.r > 0.14:
				return false
	return true

func _ensure_r5_off_road(pos_xz: Vector2, margin: float = 1.35) -> Vector2:
	if _is_r5_clear_of_roads(pos_xz.x, pos_xz.y, margin):
		return pos_xz
	for r_step in [1.0, 1.9, 2.9, 4.0, 5.2]:
		for ang_i in range(12):
			var a := float(ang_i) * (TAU / 12.0)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -39.5 or cand.x > 39.5 or cand.y < -39.5 or cand.y > 39.5:
				continue
			if _is_r5_clear_of_roads(cand.x, cand.y, margin):
				return cand
	return pos_xz

func _sample_ground_y(x: float, z: float) -> float:
	var edge_x := smoothstep(28.0, 46.0, absf(x))
	var edge_z := smoothstep(28.0, 46.0, absf(z))
	var roll := 0.24 * sin(x * 0.08 + 0.4) * cos(z * 0.08 - 0.2) + 0.18 * cos(x * 0.05 + z * 0.06)
	var h := roll * 0.44 + (edge_x * 1.25 + edge_z * 1.15) * (0.76 + 0.24 * sin(x * 0.12 + z * 0.11))

	# Gently terraced highland plateaus matching the concept map (NE Sunstone Cairn bluff & Watchpost shelf)!
	var cairn_d := Vector2(x, z).distance_to(R5_CAIRN_CENTER)
	if cairn_d < 16.0:
		h = lerpf(h, 0.72, smoothstep(16.0, 7.5, cairn_d))
	var wp_d := Vector2(x, z).distance_to(R5_WATCHPOST_CENTER)
	if wp_d < 13.0:
		h = lerpf(h, 0.44, smoothstep(13.0, 6.0, wp_d))
	var camp_d := Vector2(x, z).distance_to(R5_CAMP_CENTER)
	if camp_d < 14.5:
		h = lerpf(h, 0.26, smoothstep(14.5, 7.5, camp_d))

	var sp := _sample_r5_splat(x, z)
	var road_t := clampf((sp.g + sp.r) * 1.20, 0.0, 1.0)
	h = lerpf(h, clampf(h * 0.62, 0.08, 0.72), road_t)
	h = maxf(0.0, h)

	for bc in [R5_BR_WEST_C, R5_BR_LOWER_C, R5_BR_UPPER_C]:
		var bdist := Vector2(x, z).distance_to(bc)
		if bdist < 8.8:
			h = lerpf(h, 0.06, smoothstep(8.8, 5.0, bdist))

	var rdist := _r5_stream_dist_at(x, z)
	if rdist < 6.2:
		h = lerpf(h, 0.06, smoothstep(6.2, 4.10, rdist))
	if rdist < 4.10:
		h = lerpf(h, -1.42, smoothstep(4.10, 2.50, rdist))
	return h

func _sample_walkable_y(wx: float, wz: float) -> float:
	var gy := _sample_ground_y(wx, wz)
	var half_span := R5_BR_SPAN * 0.5 + 0.35
	for b in [
		{"c": R5_BR_WEST_C,  "deg": R5_BR_WEST_DEG},
		{"c": R5_BR_LOWER_C, "deg": R5_BR_LOWER_DEG},
		{"c": R5_BR_UPPER_C, "deg": R5_BR_UPPER_DEG},
	]:
		var bc: Vector2 = b["c"]
		var rad := deg_to_rad(float(b["deg"]))
		var dx := wx - bc.x
		var dz := wz - bc.y
		var lx := dx * cos(rad) - dz * sin(rad)
		var lz := dx * sin(rad) + dz * cos(rad)
		if absf(lx) <= half_span and absf(lz) <= R5_BR_HALF_W + 0.45:
			var t := clampf((lx + half_span) / (half_span * 2.0), 0.0, 1.0)
			var deck_y := -0.04 + sin(t * PI) * 0.68
			gy = maxf(gy, deck_y)
	return gy

# ==============================================================================
# 1. PROCEDURAL TERRAIN, CANYON STREAM & 3 TIMBER FOOTBRIDGES
# ==============================================================================
func _build_zone_geometry() -> void:
	_load_r5_splat()
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new()
		vp.name = "VillageProps"
		add_child(vp)
	_build_r5_terrain_mesh()
	_build_r5_stream_and_bridges()

func _build_r5_terrain_mesh() -> void:
	const MESH_MIN := -82.0
	const MESH_SIZE := 164.0
	const SUBDIV := 240
	var step_x := MESH_SIZE / float(SUBDIV)
	var step_z := MESH_SIZE / float(SUBDIV)

	var heights := PackedFloat32Array()
	heights.resize((SUBDIV + 1) * (SUBDIV + 1))
	for iz in range(SUBDIV + 1):
		var wz := MESH_MIN + float(iz) * step_z
		for ix in range(SUBDIV + 1):
			var wx := MESH_MIN + float(ix) * step_x
			heights[iz * (SUBDIV + 1) + ix] = _sample_ground_y(wx, wz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(SUBDIV):
		for ix in range(SUBDIV):
			var p00 := Vector3(MESH_MIN + float(ix) * step_x, heights[iz * (SUBDIV + 1) + ix], MESH_MIN + float(iz) * step_z)
			var p10 := Vector3(MESH_MIN + float(ix + 1) * step_x, heights[iz * (SUBDIV + 1) + (ix + 1)], MESH_MIN + float(iz) * step_z)
			var p01 := Vector3(MESH_MIN + float(ix) * step_x, heights[(iz + 1) * (SUBDIV + 1) + ix], MESH_MIN + float(iz + 1) * step_z)
			var p11 := Vector3(MESH_MIN + float(ix + 1) * step_x, heights[(iz + 1) * (SUBDIV + 1) + (ix + 1)], MESH_MIN + float(iz + 1) * step_z)
			var n00 := _r5_grid_normal(heights, SUBDIV, ix, iz, step_x, step_z)
			var n10 := _r5_grid_normal(heights, SUBDIV, ix + 1, iz, step_x, step_z)
			var n01 := _r5_grid_normal(heights, SUBDIV, ix, iz + 1, step_x, step_z)
			var n11 := _r5_grid_normal(heights, SUBDIV, ix + 1, iz + 1, step_x, step_z)
			var uv00 := Vector2(float(ix) / float(SUBDIV), float(iz) / float(SUBDIV))
			var uv10 := Vector2(float(ix + 1) / float(SUBDIV), float(iz) / float(SUBDIV))
			var uv01 := Vector2(float(ix) / float(SUBDIV), float(iz + 1) / float(SUBDIV))
			var uv11 := Vector2(float(ix + 1) / float(SUBDIV), float(iz + 1) / float(SUBDIV))
			st.set_normal(n00); st.set_uv(uv00); st.add_vertex(p00)
			st.set_normal(n10); st.set_uv(uv10); st.add_vertex(p10)
			st.set_normal(n11); st.set_uv(uv11); st.add_vertex(p11)
			st.set_normal(n00); st.set_uv(uv00); st.add_vertex(p00)
			st.set_normal(n11); st.set_uv(uv11); st.add_vertex(p11)
			st.set_normal(n01); st.set_uv(uv01); st.add_vertex(p01)

	var mesh := st.commit()
	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "GroundTerrain"
	terrain_mi.mesh = mesh

	var sh := load("res://shaders/terrain_concept1.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("splat_map", GameState.load_tex(R5_SPLAT_PATH))
	mat.set_shader_parameter("tex_grass", GameState.load_tex("res://assets/textures/tex-meadow-grass.jpg"))
	mat.set_shader_parameter("tex_cobble", GameState.load_tex("res://assets/textures/tex-cobble.jpg"))
	mat.set_shader_parameter("tex_dirt", GameState.load_tex("res://assets/textures/tex-trodden-earth.jpg"))
	mat.set_shader_parameter("tex_bank", GameState.load_tex("res://assets/textures/tex-forest-moss.jpg"))
	mat.set_shader_parameter("world_min", R5_WORLD_MIN)
	mat.set_shader_parameter("world_size", R5_WORLD_SIZE)
	var r4_sp := GameState.load_tex("res://assets/textures/route4_splat.png")
	if r4_sp != null:
		mat.set_shader_parameter("neighbor_splat_map", r4_sp)
		mat.set_shader_parameter("neighbor_side", 0) # West neighbor = Verdant Highlands
		mat.set_shader_parameter("neighbor_world_min", Vector2(-48.0, -48.0))
		mat.set_shader_parameter("neighbor_world_size", Vector2(96.0, 96.0))
		mat.set_shader_parameter("neighbor_offset", Vector2(-84.5, 0.0))
		mat.set_shader_parameter("neighbor_seam", -42.5)
	terrain_mi.material_override = mat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain_mi)

	var sb := StaticBody3D.new()
	sb.name = "GroundCollider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	terrain_mi.add_child(sb)

func _r5_grid_normal(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, sx: float, sz: float) -> Vector3:
	var xm := maxi(0, ix - 1); var xp := mini(subdiv, ix + 1)
	var zm := maxi(0, iz - 1); var zp := mini(subdiv, iz + 1)
	var hl := heights[iz * (subdiv + 1) + xm]; var hr := heights[iz * (subdiv + 1) + xp]
	var hd := heights[zm * (subdiv + 1) + ix]; var hu := heights[zp * (subdiv + 1) + ix]
	return Vector3(-(hr - hl) / maxf(0.01, float(xp - xm) * sx), 1.0, -(hu - hd) / maxf(0.01, float(zp - zm) * sz)).normalized()

func _build_r5_stream_and_bridges() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS := 76
	const HALF_W := 4.45
	const WATER_Y := -0.52
	var pts: Array[Vector2] = []
	for i in range(SEGS + 1):
		var t := float(i) / float(SEGS)
		var x := lerpf(-31.0, 27.0, t)
		pts.append(Vector2(x, _r5_stream_z_at(x)))
	for i in range(SEGS):
		var c0 := pts[i]
		var c1 := pts[i + 1]
		var dir0 := (pts[mini(SEGS, i + 1)] - pts[maxi(0, i - 1)]).normalized()
		var dir1 := (pts[mini(SEGS, i + 2)] - pts[i]).normalized()
		var n0 := Vector2(-dir0.y, dir0.x)
		var n1 := Vector2(-dir1.y, dir1.x)
		var p00 := Vector3(c0.x - n0.x * HALF_W, WATER_Y, c0.y - n0.y * HALF_W)
		var p01 := Vector3(c0.x + n0.x * HALF_W, WATER_Y, c0.y + n0.y * HALF_W)
		var p10 := Vector3(c1.x - n1.x * HALF_W, WATER_Y, c1.y - n1.y * HALF_W)
		var p11 := Vector3(c1.x + n1.x * HALF_W, WATER_Y, c1.y + n1.y * HALF_W)
		var u0 := float(i) / float(SEGS) * 6.5
		var u1 := float(i + 1) / float(SEGS) * 6.5
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p00)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p10)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p11)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p00)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p11)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(p01)
	var water_mi := MeshInstance3D.new()
	water_mi.name = "CanyonStreamWater"
	water_mi.mesh = st.commit()
	var wsh := load("res://shaders/crystal_spring_water.gdshader") as Shader
	var wmat := ShaderMaterial.new()
	wmat.shader = wsh
	var wtex := GameState.load_tex("res://assets/textures/tex-water-storybook.jpg")
	if wtex != null:
		wmat.set_shader_parameter("tex_water", wtex)
	water_mi.material_override = wmat
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mi)

	# 3 Handcrafted Walkable Timber Footbridges spanning the Canyon Stream (exact concept map layout!)
	_build_r5_timber_bridge("SunstoneBridge_West",  R5_BR_WEST_C,  R5_BR_WEST_DEG,  R5_BR_SPAN, R5_BR_HALF_W)
	_build_r5_timber_bridge("SunstoneBridge_Lower", R5_BR_LOWER_C, R5_BR_LOWER_DEG, R5_BR_SPAN, R5_BR_HALF_W)
	_build_r5_timber_bridge("SunstoneBridge_Upper", R5_BR_UPPER_C, R5_BR_UPPER_DEG, R5_BR_SPAN, R5_BR_HALF_W)

	# Continuous Solid Riverbank Water-Edge Walls (skipping ONLY the 3 walkable bridge decks!)
	var wall_root := StaticBody3D.new()
	wall_root.name = "RiverBankWall"
	wall_root.collision_layer = 3
	wall_root.collision_mask = 0
	add_child(wall_root)
	var bank_off := 3.85
	var x_cur := -30.0
	var x_step := 2.0
	while x_cur <= 26.0:
		var x_next := x_cur + x_step
		var c0 := Vector2(x_cur, _r5_stream_z_at(x_cur))
		var c1 := Vector2(x_next, _r5_stream_z_at(x_next))
		var seg := c1 - c0
		var slen := seg.length()
		if slen > 0.05:
			var tang := seg / slen
			var nrm := Vector2(-tang.y, tang.x)
			var yaw := atan2(-tang.y, tang.x)
			for side_sign: float in [-1.0, 1.0]:
				var mid := (c0 + c1) * 0.5 + nrm * (side_sign * bank_off)
				if _is_point_in_r5_bridge_opening(mid.x, mid.y):
					continue
				var cs := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(slen + 0.35, 3.0, 0.55)
				cs.shape = bx
				cs.position = Vector3(mid.x, 0.85, mid.y)
				cs.rotation.y = yaw
				wall_root.add_child(cs)
		x_cur = x_next

func _build_r5_timber_bridge(bname: String, center_xz: Vector2, rot_deg: float, span: float, half_w: float) -> void:
	var br_root := Node3D.new()
	br_root.name = bname
	br_root.position = Vector3(center_xz.x, 0.0, center_xz.y)
	br_root.rotation_degrees = Vector3(0.0, rot_deg, 0.0)
	add_child(br_root)

	var plank_mat := StandardMaterial3D.new()
	plank_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	plank_mat.albedo_color = Color(0.96, 0.86, 0.72)
	plank_mat.uv1_scale = Vector3(0.65, 0.65, 0.65)
	plank_mat.roughness = 0.86
	plank_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var timber_mat := StandardMaterial3D.new()
	timber_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	timber_mat.albedo_color = Color(0.70, 0.54, 0.38)
	timber_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	timber_mat.roughness = 0.88
	timber_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var half_span := span * 0.5
	var arch_h := 0.68
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	const B_SEGS := 16
	for i in range(B_SEGS):
		var t0 := float(i) / float(B_SEGS)
		var t1 := float(i + 1) / float(B_SEGS)
		var x0 := lerpf(-half_span - 0.35, half_span + 0.35, t0)
		var x1 := lerpf(-half_span - 0.35, half_span + 0.35, t1)
		var y0 := -0.04 + sin(t0 * PI) * arch_h
		var y1 := -0.04 + sin(t1 * PI) * arch_h
		var p00 := Vector3(x0, y0, -half_w); var p10 := Vector3(x1, y1, -half_w)
		var p01 := Vector3(x0, y0,  half_w); var p11 := Vector3(x1, y1,  half_w)
		var nrm := Vector3(y0 - y1, x1 - x0, 0.0).normalized()
		bst.set_normal(nrm); bst.set_uv(Vector2(t0 * 3.0, 0.0)); bst.add_vertex(p00)
		bst.set_normal(nrm); bst.set_uv(Vector2(t1 * 3.0, 0.0)); bst.add_vertex(p10)
		bst.set_normal(nrm); bst.set_uv(Vector2(t1 * 3.0, 1.0)); bst.add_vertex(p11)
		bst.set_normal(nrm); bst.set_uv(Vector2(t0 * 3.0, 0.0)); bst.add_vertex(p00)
		bst.set_normal(nrm); bst.set_uv(Vector2(t1 * 3.0, 1.0)); bst.add_vertex(p11)
		bst.set_normal(nrm); bst.set_uv(Vector2(t0 * 3.0, 1.0)); bst.add_vertex(p01)
	var deck_mesh := bst.commit()
	var deck_mi := MeshInstance3D.new()
	deck_mi.name = "BridgeDeck"
	deck_mi.mesh = deck_mesh
	deck_mi.material_override = plank_mat
	deck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	br_root.add_child(deck_mi)

	var br_sb := StaticBody3D.new()
	br_sb.name = "PierDeckCollider"
	br_sb.collision_layer = 1
	br_sb.collision_mask = 0
	var br_cs := CollisionShape3D.new()
	br_cs.shape = deck_mesh.create_trimesh_shape()
	br_sb.add_child(br_cs)
	br_root.add_child(br_sb)

	var post_ts: Array[float] = [0.05, 0.23, 0.41, 0.59, 0.77, 0.95]
	for rz: float in [-half_w + 0.12, half_w - 0.12]:
		for pi in range(post_ts.size()):
			var pt: float = post_ts[pi]
			var px := lerpf(-half_span - 0.35, half_span + 0.35, pt)
			var py := -0.04 + sin(pt * PI) * arch_h
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new(); pm.size = Vector3(0.20, 1.25, 0.20)
			post.mesh = pm; post.material_override = timber_mat
			post.position = Vector3(px, py + 0.32, rz)
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			br_root.add_child(post)
			if pi < post_ts.size() - 1:
				var nt: float = post_ts[pi + 1]
				var nx := lerpf(-half_span - 0.35, half_span + 0.35, nt)
				var ny := -0.04 + sin(nt * PI) * arch_h
				var seg_len := Vector2(nx - px, ny - py).length()
				var seg_ang := atan2(ny - py, nx - px)
				for rh: float in [0.78, 0.42]:
					var rail := MeshInstance3D.new()
					var rm := BoxMesh.new(); rm.size = Vector3(seg_len + 0.08, 0.12, 0.12)
					rail.mesh = rm; rail.material_override = timber_mat
					rail.position = Vector3((px + nx) * 0.5, (py + ny) * 0.5 + rh, rz)
					rail.rotation.z = seg_ang
					rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					br_root.add_child(rail)

	for side_idx: int in range(2):
		var rz_wall: float = (-half_w - 0.04) if side_idx == 0 else (half_w + 0.04)
		var rail_sb := StaticBody3D.new()
		rail_sb.name = "BridgeRailWall_%s" % ("N" if side_idx == 0 else "S")
		rail_sb.collision_layer = 3
		rail_sb.collision_mask = 0
		var rail_cs := CollisionShape3D.new()
		var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(span + 1.20, 2.8, 0.44)
		rail_cs.shape = rail_box
		rail_cs.position = Vector3(0.0, 1.10, rz_wall)
		rail_sb.add_child(rail_cs)
		br_root.add_child(rail_sb)

# ==============================================================================
# 2. PATHFINDER & WORLD BOUNDS
# ==============================================================================
func _build_zone_pathfinder() -> void:
	_tighten_all_building_colliders()
	_tighten_all_large_prop_colliders()
	if player != null:
		player.world_bounds_min = Vector2(-42.5, -40.5)
		player.world_bounds_max = Vector2(42.5, 42.5)
	pathfinder.build_from_route_config(self, {
		"world_min": R5_WORLD_MIN,
		"world_size": R5_WORLD_SIZE,
		"walk_min": Vector2(-42.5, -40.5),
		"walk_max": Vector2(42.5, 42.5),
		"splat_path": R5_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R5_STREAM_POINTS,
		"river_bank_min_dist": 4.65,
		"bridge_specs": [
			{"c": R5_BR_WEST_C,  "a": deg_to_rad(R5_BR_WEST_DEG),  "span": R5_BR_SPAN, "half_w": R5_BR_HALF_W + 0.35},
			{"c": R5_BR_LOWER_C, "a": deg_to_rad(R5_BR_LOWER_DEG), "span": R5_BR_SPAN, "half_w": R5_BR_HALF_W + 0.35},
			{"c": R5_BR_UPPER_C, "a": deg_to_rad(R5_BR_UPPER_DEG), "span": R5_BR_SPAN, "half_w": R5_BR_HALF_W + 0.35},
		],
		"obstacle_groups": ["VillageProps"],
		"clear_circles": [
			{"pos": Vector2(-40.5, 12.5), "r": 2.8},
			{"pos": R5_CAMP_CENTER,       "r": 2.6},
			{"pos": R5_MINE_DOOR_XZ + Vector2(0.0, 2.4), "r": 2.4},
			{"pos": R5_CAIRN_PED_XZ,      "r": 2.6},
		],
	})
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		for cf in _campfires.values():
			pathfinder.mark_dynamic_circle(cf.get("pos_xz", Vector2.ZERO), 0.92)

# ==============================================================================
# 3. POPULATE SUNSTONE RIDGE LANDMARKS, MINING CAMP, WATCHPOST & CAIRN
# ==============================================================================
func _populate_zone_content() -> void:
	_spawn_r5_west_gate_and_trails()
	_spawn_r5_prospectors_mining_camp()
	_spawn_r5_hijacked_watchpost()
	_spawn_r5_ancient_sunstone_cairn()
	_spawn_r5_terracotta_cliffs_and_trees()
	_spawn_r5_mining_clusters()
	_spawn_r5_harvest_and_fishing()
	_spawn_r5_tall_grass_and_wildlife()
	_upgrade_world_prop_grounding_and_cleanup()
	_cache_occluders_and_lamps()
	_build_zone_pathfinder()

func _spawn_r5_prop(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, add_col_r: float = 0.0, y_sink: float = -0.05, tint: Color = Color(1.0, 0.96, 0.88, 1.0)) -> Node3D:
	var tex := GameState.load_crisp_tex(tex_path)
	if tex == null:
		return null
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.set_meta("prop_tex_path", tex_path)
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = tex
	sp.centered = false
	sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.position = Vector3(0.0, y_sink, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.36
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = tint
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
		var ww := world_h * aspect
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(clampf(ww * 0.90, 0.95, 6.2), clampf(ww * 0.45, 0.55, 3.4))
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex
		smat.albedo_color = Color(0.12, 0.09, 0.06, 0.72)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.024, 0.04)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

	if add_col_r > 0.05:
		var sb := StaticBody3D.new()
		sb.collision_layer = 2
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = add_col_r
		cyl.height = 2.4
		cs.shape = cyl
		cs.position = Vector3(0.0, 1.2, 0.0)
		sb.add_child(cs)
		holder.add_child(sb)
	return holder

func _spawn_r5_wind_banner(parent: Node3D, node_name: String, pos_xz: Vector2, world_h: float, flip_h: bool, phase_off: float) -> void:
	var tex := GameState.load_crisp_tex("res://assets/sprites/prop-syndicate-banner.png")
	if tex == null:
		return
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)
	var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var qm := QuadMesh.new()
	qm.size = Vector2(world_h * aspect, world_h)
	qm.subdivide_width = 16
	qm.subdivide_depth = 20
	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/banner_wind.gdshader") as Shader
	smat.set_shader_parameter("banner_tex", tex)
	smat.set_shader_parameter("tint_color", Color(1.0, 0.96, 0.88, 1.0))
	smat.set_shader_parameter("wind_speed", 3.3)
	smat.set_shader_parameter("wind_strength", 0.17)
	smat.set_shader_parameter("phase_offset", phase_off)
	smat.set_shader_parameter("flip_x", 1.0 if flip_h else 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = qm; mi.material_override = smat
	mi.position = Vector3(0.0, world_h * 0.5 - 0.06, 0.0)
	mi.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(mi)

func _spawn_r5_west_gate_and_trails() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var west_sign_xz := _ensure_r5_off_road(Vector2(-38.6, 8.8), 1.15)
	var west_lamp_xz := _ensure_r5_off_road(Vector2(-38.6, 16.2), 1.15)
	_spawn_r5_prop(props_root, "R5WestSignpost", "res://assets/sprites/prop-signpost.png", west_sign_xz, 2.05, true, 0.35)
	_spawn_hd_trail_lantern(props_root, "R5TrailLamp_West", west_lamp_xz, false)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r5_west_gate_sign",
		"label": "Travel West -> Verdant Highlands",
		"pos_xz": west_sign_xz,
		"walk_xz": Vector2(-37.8, 12.2),
		"ring_xz": west_sign_xz,
		"click_radius": 2.4,
		"target_zone": "route4_verdant_highlands",
		"spawn_pos": Vector3(38.0, 0.0, 12.5),
		"facing": "west",
	})
	# Warm highland lanterns framing the Prospectors' Camp & Cairn approach (strictly off-road!)
	_spawn_hd_trail_lantern(props_root, "R5Lamp_CampW", _ensure_r5_off_road(Vector2(-15.5, 26.2), 1.0), false)
	_spawn_hd_trail_lantern(props_root, "R5Lamp_CampE", _ensure_r5_off_road(Vector2(2.8, 17.8), 1.0), true)
	_spawn_hd_trail_lantern(props_root, "R5Lamp_Cairn", _ensure_r5_off_road(Vector2(13.8, -15.5), 1.0), false)

func _spawn_r5_prospectors_mining_camp() -> void:
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if npc_root == null:
		npc_root = Node3D.new(); npc_root.name = "VillageNPCs"; add_child(npc_root)
	if props_root == null:
		return

	# 1. ENTERABLE SUNSTONE MINE CAVE TUNNEL (Concept Map Mine Entrance!)
	var mine_holder := _spawn_r5_prop(props_root, "SunstoneMineTunnel", "res://assets/sprites/prop-mine-tunnel.png", R5_MINE_DOOR_XZ, 5.10, false, 1.95, -0.10)
	if mine_holder != null:
		var ml := OmniLight3D.new()
		ml.light_color = Color(1.0, 0.78, 0.38)
		ml.light_energy = 1.65
		ml.omni_range = 8.5
		ml.position = Vector3(1.1, 2.2, 1.3)
		mine_holder.add_child(ml)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunstone_mine_cave_entrance",
		"label": "Enter Sunstone Mine Cave (Silver, Gold, Mythril & Sunstone Veins)",
		"pos_xz": R5_MINE_DOOR_XZ + Vector2(0.0, 1.6),
		"walk_xz": R5_MINE_DOOR_XZ + Vector2(0.0, 2.65),
		"ring_xz": R5_MINE_DOOR_XZ + Vector2(0.0, 1.6),
		"glint_pos": Vector3(R5_MINE_DOOR_XZ.x, _sample_ground_y(R5_MINE_DOOR_XZ.x, R5_MINE_DOOR_XZ.y) + 2.35, R5_MINE_DOOR_XZ.y + 1.1),
		"click_radius": 2.95,
		"target_zone": "sunstone_mine_cave",
		"spawn_pos": Vector3(0.0, 0.0, 17.5),
		"facing": "north",
	})

	# 2. Loaded Ore Minecarts rolling out from the tunnel!
	_spawn_r5_prop(props_root, "SunstoneMinecart_A", "res://assets/sprites/prop-minecart-ore.png", Vector2(-12.2, 17.2), 1.72, false, 0.78, -0.05)
	_spawn_r5_prop(props_root, "SunstoneMinecart_B", "res://assets/sprites/prop-minecart-ore.png", Vector2(-9.6, 18.8),  1.65, false, 0.74, -0.05)

	# 3. Highland Stone Smelting Furnace with warm ember glow & rising chimney smoke!
	var furn := _spawn_r5_prop(props_root, "SunstoneSmelterFurnace", "res://assets/sprites/prop-smelter-furnace.png", Vector2(-1.8, 14.8), 3.35, false, 1.35, -0.08)
	if furn != null:
		_r5_furnace_light = OmniLight3D.new()
		_r5_furnace_light.light_color = Color(1.0, 0.56, 0.18)
		_r5_furnace_light.light_energy = 2.1
		_r5_furnace_light.omni_range = 9.0
		_r5_furnace_light.position = Vector3(-0.3, 1.3, 1.3)
		furn.add_child(_r5_furnace_light)

	# 4. Rustic Prospectors' Cabins + Cream-Canvas Tavern Pavilion Tent (exact concept map camp!)
	_spawn_r5_prop(props_root, "ProspectorCabin_West",  "res://assets/sprites/prop-house-shingle-right.png",  Vector2(-23.2, 24.5), 5.6, false, 2.35, -0.10, Color(1.0, 0.93, 0.82, 1.0))
	_spawn_r5_prop(props_root, "ProspectorCabin_South", "res://assets/sprites/prop-house-mossstone-left.png", Vector2(-13.8, 30.8), 5.4, false, 2.25, -0.10, Color(1.0, 0.93, 0.82, 1.0))
	_spawn_r5_prop(props_root, "ProspectorPavilion",    "res://assets/sprites/prop-prospector-tent.png",      Vector2(4.5, 25.5),   4.6, false, 2.05, -0.10)
	_spawn_r5_prop(props_root, "ProspectorWoodpile",    "res://assets/sprites/prop-woodpile.png",             Vector2(-10.2, 27.6), 1.45, false, 0.68, -0.06)

	# 5. Friendly Campfire beside Pavilion
	_spawn_campfire_instance("r5_prospector_fire", Vector2(-0.5, 25.8), "oak_logs", true)

	# 6. Foreman Brann (Friendly Head Prospector NPC — introduces Mining clusters, deep Mine Cave & Hijacked Watchpost!)
	var brann_xz := Vector2(-7.8, 23.2)
	var btex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png")
	var bwalk := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-carpenter-rowan.png")
	var bh := Node3D.new()
	bh.name = "prospector_foreman_brann"
	bh.position = Vector3(brann_xz.x, _sample_ground_y(brann_xz.x, brann_xz.y), brann_xz.y)
	npc_root.add_child(bh)
	var bsp := Sprite3D.new()
	if btex != null:
		bsp.texture = btex
		bsp.pixel_size = 2.18 / maxf(1.0, float(btex.get_height()))
		bsp.centered = false
		bsp.offset = Vector2(-float(btex.get_width()) * 0.5, 0.0)
	bsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	bsp.position = Vector3(0.0, -0.04, 0.0)
	bsp.shaded = true; bsp.double_sided = true
	bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; bsp.alpha_scissor_threshold = 0.45
	bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var bcmat := ShaderMaterial.new()
	bcmat.shader = CrispCharShader
	bcmat.set_shader_parameter("sprite_tex", btex)
	bcmat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.88))
	bsp.material_override = bcmat
	bh.add_child(bsp)

	var brann_inter := {
		"kind": "npc",
		"id": "prospector_foreman_brann",
		"label": "Talk to Foreman Brann",
		"pos_xz": brann_xz,
		"pos_y": bh.position.y,
		"walk_xz": brann_xz + Vector2(0.0, 1.55),
		"ring_xz": brann_xz,
		"click_radius": 1.85,
		"has_4dir": true,
		"is_npc": true,
		"npc_data": {
			"id": "prospector_foreman_brann",
			"name": "Foreman Brann (Sunstone Prospectors)",
			"portrait": "res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png",
			"lines": [
				"Welcome to Sunstone Ridge, Warden! Feel free to swing your pickaxe at our outdoor Copper, Tin, and Iron rock clusters right around camp — we grouped 'em tight so honest miners can train without trekking half a mile.",
				"Once your Mining skill climbs higher, head right through that timbered tunnel mouth behind the minecarts into Sunstone Mine Cave! Silver, Gold, Mythril, and rare glowing Sunstone veins run deep inside.",
				"Fair warning though: those crimson-cloaked Syndicate thugs hijacked the old Frontier Caravan Watchpost across the lower canyon bridge! That palisade was built decades ago to keep mountain boars off our ore wagons — now Commander Vex's scouts locked it down to stop anyone reaching the Ancient Sunstone Cairn up on the northeast plateau!"
			],
		},
	}
	player.interactables.append(brann_inter)
	_npc_agents.append({
		"id": "prospector_foreman_brann", "node": bh, "sprite": bsp, "mat": bcmat,
		"home": brann_xz, "height": 2.18, "base_height": 2.18, "base_tint": Color(1.0, 0.96, 0.88, 1.0),
		"stationary": true, "routine": "", "waypoints": [], "wp_idx": 0, "wait_timer": 0.0, "move_speed": 2.0,
		"has_4dir": true, "walk_tex": bwalk, "walk_diag_tex": _load_npc_diag_walk_tex("res://assets/sprites/npc_hd2d/walk-carpenter-rowan.png"),
		"idle_tex": btex, "interactable": brann_inter, "state": "idle", "timer": 0.0, "target": brann_xz,
		"walk_phase": 0.0, "dir4": "down", "dir8": "down", "phase": 0.4, "highlight_timer": 0.0,
	})

func _spawn_r5_hijacked_watchpost() -> void:
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if props_root == null or npc_root == null:
		return

	# Old Frontier Caravan Watchtower Gatehouse + Flanking Log Palisade Walls (hijacked by Vex's Syndicate!)
	_spawn_r5_prop(props_root, "WatchpostGatehouse", "res://assets/sprites/prop-watchtower-gate.png", Vector2(24.5, 14.5), 5.8, false, 1.85, -0.10)
	_spawn_r5_prop(props_root, "WatchpostPalisade_W1", "res://assets/sprites/prop-palisade-wall.png", Vector2(18.6, 10.6), 2.55, false, 1.15, -0.08)
	_spawn_r5_prop(props_root, "WatchpostPalisade_E1", "res://assets/sprites/prop-palisade-wall.png", Vector2(30.6, 11.4), 2.55, true,  1.15, -0.08)
	_spawn_r5_prop(props_root, "WatchpostPalisade_N1", "res://assets/sprites/prop-palisade-wall.png", Vector2(20.4,  3.2), 2.50, false, 1.10, -0.08)
	_spawn_r5_prop(props_root, "WatchpostPalisade_N2", "res://assets/sprites/prop-palisade-wall.png", Vector2(29.8,  3.8), 2.50, true,  1.10, -0.08)

	# Charcoal Syndicate Tents & Wind-Animated Crimson Banners inside the hijacked Watchpost!
	_spawn_r5_prop(props_root, "WatchpostTent_E", "res://assets/sprites/prop-syndicate-tent.png", Vector2(29.2, 7.6), 3.45, false, 1.45, -0.10)
	_spawn_r5_prop(props_root, "WatchpostTent_N", "res://assets/sprites/prop-syndicate-tent.png", Vector2(26.2, 3.6), 3.40, false, 1.45, -0.10)
	_spawn_r5_wind_banner(props_root, "WatchpostBanner_W", Vector2(19.6, 13.0), 3.15, false, 0.3)
	_spawn_r5_wind_banner(props_root, "WatchpostBanner_E", Vector2(29.2, 13.2), 3.15, true,  2.4)
	_spawn_r5_wind_banner(props_root, "WatchpostBanner_N", Vector2(22.4,  5.0), 3.05, false, 4.1)

	# Syndicate Sergeant Korr & Scout Vel (living breathing/wind-cloak idle shader + 6f back-sprint retreat!)
	_r5_scouts.clear()
	var scout_tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-syndicate-scout.png")
	var scout_idle_sh := load("res://shaders/scout_idle_wind.gdshader") as Shader
	if scout_tex != null:
		var s_aspect := float(scout_tex.get_width()) / maxf(1.0, float(scout_tex.get_height()))
		var s_h := 1.90
		for sc in [
			{"id": "syndicate_sgt_korr", "name": "Syndicate Sergeant Korr", "xz": R5_SCOUT_A_XZ, "flip": false, "phase": 0.0},
			{"id": "syndicate_scout_vel", "name": "Syndicate Scout Vel",    "xz": R5_SCOUT_B_XZ, "flip": true,  "phase": 2.1},
		]:
			var sxz: Vector2 = sc["xz"]
			var sh := Node3D.new()
			sh.name = str(sc["id"])
			sh.position = Vector3(sxz.x, _sample_ground_y(sxz.x, sxz.y), sxz.y)
			npc_root.add_child(sh)

			var idle_qm := QuadMesh.new()
			idle_qm.size = Vector2(s_h * s_aspect, s_h)
			idle_qm.subdivide_width = 16; idle_qm.subdivide_depth = 20
			var idle_mat := ShaderMaterial.new()
			idle_mat.shader = scout_idle_sh
			idle_mat.set_shader_parameter("sprite_tex", scout_tex)
			idle_mat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.88))
			idle_mat.set_shader_parameter("phase_offset", float(sc["phase"]))
			idle_mat.set_shader_parameter("flip_x", 1.0 if bool(sc["flip"]) else 0.0)
			var idle_mi := MeshInstance3D.new()
			idle_mi.mesh = idle_qm; idle_mi.material_override = idle_mat
			idle_mi.position = Vector3(0.0, s_h * 0.5 - 0.04, 0.0)
			idle_mi.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			idle_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			sh.add_child(idle_mi)

			var ssp := Sprite3D.new()
			ssp.texture = scout_tex
			ssp.pixel_size = s_h / maxf(1.0, float(scout_tex.get_height()))
			ssp.centered = false
			ssp.offset = Vector2(-float(scout_tex.get_width()) * 0.5, 0.0)
			ssp.flip_h = bool(sc["flip"])
			ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			ssp.position = Vector3(0.0, -0.04, 0.0)
			ssp.shaded = true; ssp.double_sided = true
			ssp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; ssp.alpha_scissor_threshold = 0.52
			ssp.visible = false
			sh.add_child(ssp)

			var sinter := {
				"kind": "npc", "id": str(sc["id"]), "label": "Confront %s" % str(sc["name"]),
				"pos_xz": sxz, "pos_y": sh.position.y, "walk_xz": sxz + Vector2(0.0, 2.2),
				"ring_xz": sxz, "click_radius": 1.9, "has_4dir": false, "is_npc": true,
				"npc_data": {"id": str(sc["id"]), "name": str(sc["name"]), "portrait": "res://assets/sprites/npc_hd2d/npc-syndicate-scout.png", "lines": ["Halt! This watchpost belongs to the Ember Syndicate now!"]},
			}
			_r5_scouts.append({
				"id": str(sc["id"]), "node": sh, "idle_mesh": idle_mi, "sprite": ssp,
				"xz": sxz, "inter": sinter,
				"walk_up_6f": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-syndicate-scout-up-6f.png"),
				"retreat_path": [], "retreat_wp": 0, "retreat_phase": 0.0, "retreat_done": false,
			})
	_sync_r5_story_state()

func _spawn_r5_ancient_sunstone_cairn() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var ch := _spawn_r5_prop(props_root, "AncientSunstoneCairn", "res://assets/sprites/prop-sunstone-cairn.png", R5_CAIRN_CENTER, 7.2, false, 2.45, -0.14, Color(1.0, 0.98, 0.90, 1.0))
	if ch != null:
		_r5_cairn_light = OmniLight3D.new()
		_r5_cairn_light.light_color = Color(1.0, 0.78, 0.24)
		_r5_cairn_light.light_energy = 2.2
		_r5_cairn_light.omni_range = 12.5
		_r5_cairn_light.position = Vector3(0.0, 3.0, 1.2)
		ch.add_child(_r5_cairn_light)

		var ped := Node3D.new()
		ped.position = Vector3(0.0, 0.0, 3.1)
		ch.add_child(ped)
		_r5_cairn_ring = _create_r5_objective_ring(ped, 1.65)
		_r5_cairn_marker = Sprite3D.new()
		_r5_cairn_marker.centered = true
		_r5_cairn_marker.pixel_size = 0.0102
		_r5_cairn_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_r5_cairn_marker.shaded = false
		_r5_cairn_marker.render_priority = 6
		_r5_cairn_marker.position = Vector3(0.0, 4.4, -0.15)
		ped.add_child(_r5_cairn_marker)

	_r5_cairn_inter = {
		"kind": "sunstone_cairn",
		"id": "r5_ancient_sunstone_cairn",
		"label": "Inspect Ancient Sunstone Cairn",
		"pos_xz": R5_CAIRN_PED_XZ,
		"walk_xz": R5_CAIRN_PED_XZ + Vector2(0.0, 1.55),
		"ring_xz": R5_CAIRN_PED_XZ,
		"glint_pos": Vector3(R5_CAIRN_CENTER.x, _sample_ground_y(R5_CAIRN_CENTER.x, R5_CAIRN_CENTER.y) + 2.85, R5_CAIRN_CENTER.y + 0.35),
		"click_radius": 2.55,
		"is_quest_objective": false,
	}
	player.interactables.append(_r5_cairn_inter)
	_sync_r5_story_state()

func _create_r5_objective_ring(parent: Node3D, radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = radius * 0.84; tor.outer_radius = radius
	mi.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.82, 0.24, 0.90)
	mat.emission_enabled = true; mat.emission = Color(1.0, 0.76, 0.18); mat.emission_energy_multiplier = 1.65
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat; mi.position = Vector3(0.0, 0.08, 0.0); mi.scale = Vector3(1.0, 0.16, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false
	parent.add_child(mi)
	return mi

func _sync_r5_story_state() -> void:
	var wp_cleared := bool(GameState.flags.get("r5_watchpost_cleared", false))
	var has_east_ks := bool(GameState.flags.get("has_east_keystone", false))
	for sc in _r5_scouts:
		var hn: Node3D = sc["node"]
		var sinter: Dictionary = sc["inter"]
		if hn != null and is_instance_valid(hn) and not _r5_scout_retreat_active:
			hn.visible = not wp_cleared
		if player != null:
			var has_it: bool = player.interactables.has(sinter)
			if not wp_cleared and not has_it:
				player.interactables.append(sinter)
			elif wp_cleared and has_it:
				player.interactables.erase(sinter)
	var cairn_obj := not has_east_ks
	_r5_cairn_inter["is_quest_objective"] = cairn_obj
	if _r5_cairn_ring != null and is_instance_valid(_r5_cairn_ring):
		_r5_cairn_ring.visible = cairn_obj
	if _r5_cairn_marker != null and is_instance_valid(_r5_cairn_marker):
		if cairn_obj and _r5_cairn_marker.texture == null:
			_r5_cairn_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_r5_cairn_marker.visible = cairn_obj

func _trigger_r5_watchpost_confrontation() -> void:
	if _r5_watchpost_battle_running or bool(GameState.flags.get("r5_watchpost_cleared", false)):
		return
	_r5_watchpost_battle_running = true
	if player != null and is_instance_valid(player):
		player.reset_navigation()
		player.input_locked = true
		player.face_toward_xz((R5_SCOUT_A_XZ + R5_SCOUT_B_XZ) * 0.5)
	hud.open_dialogue(
		"Syndicate Sergeant Korr",
		[
			"Hold it right there! This old caravan watchpost is under Ember Syndicate lockdown — none of those miners or Wardens are climbing up to the Sunstone Cairn!",
			"Commander Vex wants that Amber-Gold Rune Keystone pulled from the plateau by sundown. Vel, move up — let's throw this Meadowborn right back across the gorge!"
		],
		"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
		[],
		func():
			var team := [
				{"species_id": "rufftail",  "level": 7, "owner_name": "Sergeant Korr"},
				{"species_id": "emberback", "level": 8, "owner_name": "Scout Vel"},
			]
			hud.start_double_trainer_battle("Sergeant Korr & Scout Vel", team, 240, func(won: bool):
				if won:
					_finish_r5_watchpost_victory()
				else:
					_r5_watchpost_battle_running = false
					_r5_watchpost_prox_cd = 6.0
					if player != null and is_instance_valid(player):
						player.input_locked = false
					hud.show_toast("Sergeant Korr's squad held the Watchpost! Heal up and challenge them again when ready.")
			)
	)

func _finish_r5_watchpost_victory() -> void:
	if player != null and is_instance_valid(player):
		player.input_locked = true
	hud.open_dialogue(
		"Syndicate Sergeant Korr",
		[
			"Tch — the same Meadowborn Vane warned us about?! Fall back, Vel! Pull out up the ridge and tell Lieutenant Cael the Sunstone watchpost fell!"
		],
		"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
		[],
		func():
			_r5_scout_retreat_active = true
			_r5_scout_retreat_dust_t = 0.0
			var paths := [
				[Vector2(28.0, 2.0), Vector2(34.0, -4.0), Vector2(40.5, -10.0)],
				[Vector2(29.8, 2.5), Vector2(35.5, -3.5), Vector2(41.5, -9.5)],
			]
			for i in range(_r5_scouts.size()):
				var sc: Dictionary = _r5_scouts[i]
				var im: MeshInstance3D = sc.get("idle_mesh", null)
				if im != null and is_instance_valid(im):
					im.visible = false
				var ssp: Sprite3D = sc["sprite"]
				var wtex: Texture2D = sc.get("walk_up_6f", null)
				if ssp != null and is_instance_valid(ssp) and wtex != null:
					ssp.visible = true; ssp.texture = wtex; ssp.hframes = 6; ssp.vframes = 1
					ssp.frame = (i * 3) % 6; ssp.flip_h = false
					ssp.pixel_size = 2.04 / maxf(1.0, float(wtex.get_height()))
					ssp.offset = Vector2(-float(wtex.get_width()) / 12.0, 0.0)
				sc["retreat_path"] = paths[mini(i, paths.size() - 1)]
				sc["retreat_wp"] = 0; sc["retreat_phase"] = float(i) * 2.5; sc["retreat_done"] = false
			_r5_scout_retreat_on_done = func():
				GameState.flags["r5_watchpost_cleared"] = true
				GameState.save_game()
				GameState.state_changed.emit()
				_r5_watchpost_battle_running = false
				_sync_r5_story_state()
				if player != null and is_instance_valid(player):
					player.input_locked = false
				hud.show_toast("Frontier Watchpost Cleared! Cross the upper bridge to claim the Sunstone Rune Keystone at the NE Cairn!")
	)

func _on_interact_sunstone_cairn() -> void:
	if bool(GameState.flags.get("has_east_keystone", false)):
		hud.open_dialogue("Ancient Sunstone Cairn", [
			"The sunlit monoliths hum peacefully above the golden canyon. You have already claimed the Sunstone Rune Keystone safely before Commander Vex's scouts could seize it."
		])
		return
	AudioManager.capture_success()
	var py := _sample_ground_y(R5_CAIRN_CENTER.x, R5_CAIRN_CENTER.y)
	for _k in range(22):
		_spawn_micro_particle(
			Vector3(R5_CAIRN_CENTER.x + randf_range(-1.8, 1.8), py + randf_range(1.6, 3.6), R5_CAIRN_CENTER.y + randf_range(-1.2, 1.2)),
			Vector3(randf_range(-0.7, 0.7), randf_range(1.4, 2.8), randf_range(-0.7, 0.7)),
			Color(1.0, 0.80, 0.24, 0.95), 0.24, 1.45, -0.30
		)
	GameState.flags["has_east_keystone"] = true
	GameState.add_item("east_rune_keystone", 1)
	GameState.save_game()
	GameState.state_changed.emit()
	_sync_r5_story_state()
	hud.open_dialogue(
		"Ancient Sunstone Cairn",
		[
			"Warm amber-gold light chimes across the monolith circle as the hexagonal Sunstone Rune Keystone lifts cleanly into your palm!",
			"Carved with the exact twin Solara sunburst matching the right-hand socket of the Verdant Highlands Waystone Shrine — Commander Vex won't be laying hands on this one."
		],
		"",
		[],
		func():
			hud.show_item_received("east_rune_keystone", 1, "Obtained Sunstone Rune Keystone (East Keystone)!")
	)

# ==============================================================================
# 4. TERRACOTTA CANYON CLIFFS, AUTUMN-GOLD TREES, RUNESCAPE ORE CLUSTERS & WILDLIFE
# ==============================================================================
func _spawn_r5_terracotta_cliffs_and_trees() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var rim_root := Node3D.new()
	rim_root.name = "PerimeterCliffRidges"
	add_child(rim_root)

	# Sunlit Terracotta Canyon Cliff Walls framing North, South, East & West edges (leaving West Trailhead at z=12.5 wide open!)
	for x_i in range(-38, 42, 11):
		_spawn_r5_prop(rim_root, "R5Cliff_N_%d" % (x_i + 50), "res://assets/sprites/prop-terracotta-cliff.png", Vector2(float(x_i), -42.5), 5.6, (x_i % 2 == 0), 0.0, -0.16)
		_spawn_r5_prop(rim_root, "R5Cliff_S_%d" % (x_i + 50), "res://assets/sprites/prop-terracotta-cliff.png", Vector2(float(x_i),  43.0), 5.8, (x_i % 2 != 0), 0.0, -0.16)
	for z_i in range(-36, 40, 10):
		_spawn_r5_prop(rim_root, "R5Cliff_E_%d" % (z_i + 50), "res://assets/sprites/prop-terracotta-cliff.png", Vector2(44.2, float(z_i)), 5.4, true, 0.0, -0.14)
		if absf(float(z_i) - 12.5) > 5.8:
			_spawn_r5_prop(rim_root, "R5Cliff_W_%d" % (z_i + 50), "res://assets/sprites/prop-terracotta-cliff.png", Vector2(-44.2, float(z_i)), 5.4, false, 0.0, -0.14)

	# Autumn-Gold Birch, Highland Pine & Golden Yew Trees framing the canyon ridges (strictly off-road!)
	_timber_trees.clear()
	var stump_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")
	var tree_specs: Array = [
		["meadow_birch",  Vector2(-33.5,  22.0), 6.2, false],
		["meadow_birch",  Vector2(-28.0,  31.5), 6.4, true],
		["highland_pine", Vector2(-35.0,   1.5), 7.0, false],
		["meadow_birch",  Vector2(-26.5, -18.5), 6.2, true],
		["highland_pine", Vector2(-11.0, -28.0), 7.2, false],
		["meadow_birch",  Vector2(  2.5, -27.5), 6.4, true],
		["highland_pine", Vector2( 34.5, -18.0), 7.2, false],
		["golden_yew",    Vector2( 33.5,  22.0), 6.6, true],
		["meadow_birch",  Vector2(  7.5,  33.0), 6.1, false],
		["highland_pine", Vector2( 34.0,  -2.5), 7.0, true],
		["meadow_birch",  Vector2(-21.5,   4.5), 5.8, false],
	]
	var ti := 0
	for ts in tree_specs:
		var sp_id: String = str(ts[0])
		var pos_c: Vector2 = _ensure_r5_off_road(ts[1], 1.85)
		if not _is_r5_clear_of_roads(pos_c.x, pos_c.y, 1.4):
			continue
		var th := _spawn_extra_timber_tree(props_root, "R5Tree_%02d" % ti, sp_id, pos_c, float(ts[2]), bool(ts[3]))
		if th != null:
			var spr := th.get_node_or_null("Sprite") as Sprite3D
			if spr != null:
				if sp_id == "meadow_birch":
					spr.modulate = Color(1.06, 0.90, 0.56, 1.0) # Warm autumn-gold birch matching Sunstone Ridge concept map!
				_register_timber_tree_node("r5_tree_%02d" % ti, th, spr, sp_id, stump_tex)
				ti += 1

func _spawn_r5_mining_clusters() -> void:
	_mining_spots.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# RUNESCAPE-STYLE DENSE ORE CLUSTERS RIGHT AROUND THE PROSPECTORS' MINING CAMP!
	# Cluster 1: 4 Copper & Tin rocks side-by-side (West of camp, Lv. 1–10 power-leveling spot!)
	# Cluster 2: 4 Iron rocks side-by-side (Right beside minecarts & smelting furnace, Lv. 22 power-leveling spot!)
	# Cluster 3: 3 Silver rocks side-by-side (Upper terrace near mine mouth, Lv. 35!)
	# Cluster 4: 3 Gold & Iron Canyon Veins (Near Watchpost & Sunstone Cairn bluff!)
	var spots: Array[Dictionary] = [
		# Copper & Tin 4-Rock Cluster
		{"id": "r5_c1_copper_0", "pos_xz": Vector2(-19.8, 17.6), "ores": [{"species": "copper_vein", "weight": 85}, {"species": "tin_vein", "weight": 15}]},
		{"id": "r5_c1_copper_1", "pos_xz": Vector2(-18.0, 19.2), "ores": [{"species": "copper_vein", "weight": 80}, {"species": "tin_vein", "weight": 20}]},
		{"id": "r5_c1_tin_0",    "pos_xz": Vector2(-20.4, 20.4), "ores": [{"species": "tin_vein", "weight": 80}, {"species": "copper_vein", "weight": 20}]},
		{"id": "r5_c1_tin_1",    "pos_xz": Vector2(-18.4, 21.8), "ores": [{"species": "tin_vein", "weight": 75}, {"species": "iron_vein", "weight": 25}]},

		# Iron 4-Rock Cluster (Sit right between them & power-level!)
		{"id": "r5_c2_iron_0",   "pos_xz": Vector2(-5.8, 16.8),  "ores": [{"species": "iron_vein", "weight": 90}, {"species": "tin_vein", "weight": 10}]},
		{"id": "r5_c2_iron_1",   "pos_xz": Vector2(-3.8, 17.6),  "ores": [{"species": "iron_vein", "weight": 90}, {"species": "silver_vein", "weight": 10}]},
		{"id": "r5_c2_iron_2",   "pos_xz": Vector2(-6.2, 19.4),  "ores": [{"species": "iron_vein", "weight": 85}, {"species": "copper_vein", "weight": 15}]},
		{"id": "r5_c2_iron_3",   "pos_xz": Vector2(-4.0, 19.8),  "ores": [{"species": "iron_vein", "weight": 85}, {"species": "silver_vein", "weight": 15}]},

		# Silver 3-Rock Cluster (North cliff terrace above mine mouth!)
		{"id": "r5_c3_silver_0", "pos_xz": Vector2(-12.2, 9.8),  "ores": [{"species": "silver_vein", "weight": 80}, {"species": "iron_vein", "weight": 20}]},
		{"id": "r5_c3_silver_1", "pos_xz": Vector2(-10.0, 10.6), "ores": [{"species": "silver_vein", "weight": 80}, {"species": "gold_vein", "weight": 20}]},
		{"id": "r5_c3_silver_2", "pos_xz": Vector2(-11.4, 12.2), "ores": [{"species": "silver_vein", "weight": 75}, {"species": "iron_vein", "weight": 25}]},

		# Canyon Ridge Gold & Silver Veins (Near Cairn Plateau!)
		{"id": "r5_c4_gold_0",   "pos_xz": Vector2(12.2, -24.5), "ores": [{"species": "gold_vein", "weight": 75}, {"species": "silver_vein", "weight": 25}]},
		{"id": "r5_c4_gold_1",   "pos_xz": Vector2(28.5, -19.5), "ores": [{"species": "gold_vein", "weight": 70}, {"species": "sunstone_vein", "weight": 30}]},
		{"id": "r5_c4_gold_2",   "pos_xz": Vector2(28.2, -22.2), "ores": [{"species": "gold_vein", "weight": 75}, {"species": "silver_vein", "weight": 25}]},
	]
	for sp_cfg in spots:
		_register_mining_spot(props_root, str(sp_cfg["id"]), sp_cfg["pos_xz"], sp_cfg["ores"])

func _spawn_r5_harvest_and_fishing() -> void:
	_harvest_nodes.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root != null:
		var patches := [
			["golden_lavender", Vector2(-31.5, 19.5), false],
			["golden_lavender", Vector2(  6.5, -24.5), true],
			["silvermint_herb", Vector2(-24.5, -15.5), false],
			["starberry_briar", Vector2( 31.5, -10.5), true],
			["sunberry_bush",   Vector2(-2.5,  31.5),  false],
		]
		for hi in range(patches.size()):
			var ps: Array = patches[hi]
			var pxz := _ensure_r5_off_road(ps[1], 1.35)
			var spawned := _spawn_harvest_patch(props_root, "R5_Harvest_%02d" % hi, str(ps[0]), pxz, bool(ps[2]))
			if not spawned.is_empty():
				_register_harvest_node("r5_harvest_%02d" % hi, spawned["holder"], spawned["sprite"], spawned["depleted"], str(ps[0]), spawned["glow"])

	_dynamic_fish_spots.clear()
	var spots_root := Node3D.new()
	spots_root.name = "DynamicFishingSpots"
	add_child(spots_root)
	var fspots := [
		{"id": "r5_canyon_pool_nw",  "label": "Canyon Waterfall Pool (Upper)",  "water_xz": Vector2(-20.0, -19.5), "bank_xz": Vector2(-25.2, -19.5)},
		{"id": "r5_canyon_pool_mid", "label": "Sunstone Gorge Pool (Central)",  "water_xz": Vector2( -1.5,   3.2), "bank_xz": Vector2( -6.8,   3.2)},
		{"id": "r5_canyon_pool_se",  "label": "Canyon Rapids Pool (Lower)",     "water_xz": Vector2( 18.5,  27.5), "bank_xz": Vector2( 13.0,  27.5)},
	]
	for i in range(fspots.size()):
		var c: Dictionary = fspots[i]
		var wxz: Vector2 = c["water_xz"]
		var sr := Node3D.new(); sr.name = str(c["id"]); sr.position = Vector3(wxz.x, -0.48, wxz.y)
		spots_root.add_child(sr)
		var vfx := _create_natural_fishing_spot_vfx(sr)
		var inter := {
			"kind": "fishing", "id": str(c["id"]), "label": str(c["label"]), "habitat": "river",
			"pos_xz": wxz, "walk_xz": c["bank_xz"], "ring_xz": wxz, "click_radius": 2.45, "active": false,
		}
		player.interactables.append(inter)
		_dynamic_fish_spots.append({
			"id": str(c["id"]), "root": sr, "ring1": vfx["ring1"], "ring2": vfx["ring2"], "splash": vfx["splash"],
			"interactable": inter, "active": false, "time_left": 0.0, "phase_offset": float(i) * 0.45,
		})
	for sp in _dynamic_fish_spots:
		_set_fish_spot_active(sp, true, randf_range(75.0, 175.0))

func _spawn_r5_tall_grass_and_wildlife() -> void:
	var tex_gold := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass-gold.png")
	var tex_lush := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass.png")
	if tex_gold == null:
		tex_gold = tex_lush
	if tex_gold == null:
		return
	var root_g := Node3D.new(); root_g.name = "WildTallGrassMeadows"; add_child(root_g)
	var glades := [
		[-32.0,  26.0, 7.5, 6.2],
		[-31.0,  -4.0, 7.0, 6.5],
		[ -8.0, -26.0, 8.5, 6.5],
		[ 32.0, -10.0, 6.5, 7.5],
		[ 31.0,  26.0, 7.5, 6.5],
	]
	var rng := RandomNumberGenerator.new(); rng.seed = 55812
	var idx := 0
	for gl in glades:
		var cx: float = float(gl[0]); var cz: float = float(gl[1])
		var rx: float = float(gl[2]); var rz: float = float(gl[3])
		for _k in range(28):
			var jx := cx + rng.randf_range(-rx, rx)
			var jz := cz + rng.randf_range(-rz, rz)
			if not _is_r5_clear_of_roads(jx, jz, 0.9):
				continue
			var gy := _sample_ground_y(jx, jz)
			var sp := Sprite3D.new()
			sp.texture = tex_gold if rng.randf() < 0.72 else tex_lush
			sp.centered = false
			var th := rng.randf_range(0.92, 1.25)
			sp.pixel_size = th / maxf(1.0, float(sp.texture.get_height()))
			sp.offset = Vector2(-float(sp.texture.get_width()) * 0.5, 0.0)
			sp.flip_h = rng.randf() < 0.5
			sp.position = Vector3(jx, gy - 0.05, jz)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true; sp.double_sided = true; sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.modulate = Color(1.0, 0.94, 0.80, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_g.add_child(sp)
			_tall_grass_tufts.append({"sprite": sp, "x": jx, "z": jz, "pos_xz": Vector2(jx, jz), "base_x": jx, "base_y": gy - 0.05, "phase": rng.randf_range(0.0, TAU), "rustle": 0.0})
			idx += 1

	var wildlife_root := Node3D.new(); wildlife_root.name = "AmbientWildlife"; add_child(wildlife_root)
	_wildlife_root = wildlife_root
	_init_route_woodland_fauna(
		[Vector2(-31.5, 25.0)],
		[Vector2(-8.0, -25.0)],
		[],
		[Vector2(31.0, -11.0)],
		[Vector2(30.0, 24.5), Vector2(-30.0, -3.5)]
	)

func _process(delta: float) -> void:
	super._process(delta)
	var t := Time.get_ticks_msec() * 0.001

	if _r5_cairn_light != null and is_instance_valid(_r5_cairn_light):
		_r5_cairn_light.light_energy = 2.15 + sin(t * 2.2) * 0.35
	if _r5_furnace_light != null and is_instance_valid(_r5_furnace_light):
		_r5_furnace_light.light_energy = 1.95 + sin(t * 7.5) * 0.25
	if _r5_cairn_marker != null and is_instance_valid(_r5_cairn_marker) and _r5_cairn_marker.visible:
		_r5_cairn_marker.position.y = 4.4 + (sin(t * 3.4) * 0.5 + 0.5) * 0.18
	if _r5_cairn_ring != null and is_instance_valid(_r5_cairn_ring) and _r5_cairn_ring.visible:
		var ps := 1.0 + sin(t * 3.6) * 0.08
		_r5_cairn_ring.scale = Vector3(ps, 0.16, ps)

	# Cozy chimney smoke wisps rising from the Prospectors' Stone Smelting Furnace!
	_r5_smoke_timer -= delta
	if _r5_smoke_timer <= 0.0:
		_r5_smoke_timer = 0.45
		var fy := _sample_ground_y(-1.8, 14.8)
		_spawn_micro_particle(
			Vector3(-1.8 + randf_range(-0.15, 0.15), fy + 3.05, 14.5),
			Vector3(randf_range(0.15, 0.35), randf_range(0.75, 1.15), randf_range(-0.12, 0.12)),
			Color(0.84, 0.80, 0.74, 0.38), randf_range(0.32, 0.52), 1.85, -0.05
		)

	# Syndicate Watchpost scouts retreat animation!
	if _r5_scout_retreat_active:
		_r5_scout_retreat_dust_t -= delta
		var emit_d := _r5_scout_retreat_dust_t <= 0.0
		if emit_d:
			_r5_scout_retreat_dust_t = 0.15
		var all_done := true
		for sc in _r5_scouts:
			if bool(sc.get("retreat_done", false)):
				continue
			all_done = false
			var hn: Node3D = sc["node"]
			var ssp: Sprite3D = sc["sprite"]
			var path: Array = sc.get("retreat_path", [])
			var wp_idx: int = int(sc.get("retreat_wp", 0))
			if hn == null or not is_instance_valid(hn) or wp_idx >= path.size():
				sc["retreat_done"] = true; continue
			var cur_xz := Vector2(hn.position.x, hn.position.z)
			var tgt_xz: Vector2 = path[wp_idx]
			var diff := tgt_xz - cur_xz
			var step := 6.2 * delta
			if diff.length() <= step:
				cur_xz = tgt_xz; wp_idx += 1; sc["retreat_wp"] = wp_idx
			else:
				cur_xz += diff.normalized() * step
			hn.position = Vector3(cur_xz.x, _sample_walkable_y(cur_xz.x, cur_xz.y), cur_xz.y)
			sc["retreat_phase"] = float(sc.get("retreat_phase", 0.0)) + delta * 12.0
			if ssp != null and is_instance_valid(ssp) and ssp.hframes == 6:
				ssp.frame = int(floor(float(sc["retreat_phase"]))) % 6
			if emit_d:
				_spawn_micro_particle(Vector3(cur_xz.x, hn.position.y + 0.08, cur_xz.y), Vector3(0, 0.5, 0), Color(0.80, 0.68, 0.52, 0.45), 0.22, 0.45, -0.15)
			if wp_idx >= path.size():
				sc["retreat_done"] = true; hn.visible = false
		if all_done:
			_r5_scout_retreat_active = false
			var cb := _r5_scout_retreat_on_done
			_r5_scout_retreat_on_done = Callable()
			if cb.is_valid():
				cb.call()

	# Auto-trigger Watchpost confrontation cleanly when stepping into the hijacked Watchpost courtyard!
	if _r5_watchpost_prox_cd > 0.0:
		_r5_watchpost_prox_cd = maxf(0.0, _r5_watchpost_prox_cd - delta)
	elif not _r5_watchpost_battle_running and not bool(GameState.flags.get("r5_watchpost_cleared", false)) and player != null and is_instance_valid(player) and not player.input_locked and hud != null and not hud._any_modal_open and not hud._battle_active:
		var p_xz := Vector2(player.global_position.x, player.global_position.z)
		if p_xz.distance_to(R5_SCOUT_A_XZ) <= 4.4:
			_trigger_r5_watchpost_confrontation()
