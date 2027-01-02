extends "res://scripts/sunmeadow_gameplay.gd"

# Route 6: Mossveil Hollow — West Branch off Verdant Highlands!
# Faithfully mirrors the Mossveil Hollow concept map:
#  - Seamless two-way East Trailhead <-> Verdant Highlands West Trailhead
#  - Misty emerald-and-teal ancient woodland, giant mossy weeping oak, glowing blue-cyan lantern mushrooms
#  - Winding silver-mist woodland brook crossed by 3 walkable bridges (South Stone Arch Bridge + 2 Timber Footbridges!)
#  - South-Center: Syndicate Forward Excavation Camp beside the Stone Arch Bridge (Tracker Vexen & Scout Orla double-battle!)
#  - South-West: Herbalist Waystation Cottage (Herbalist Sylvi heals team & teaches Alchemy/Harvesting lore + dense herb clusters!)
#  - North-West: Sunken Mossveil Ruins & Emerald-Cyan West Rune Keystone Sanctum!

const R6_WORLD_MIN := Vector2(-48.0, -48.0)
const R6_WORLD_SIZE := Vector2(96.0, 96.0)
const R6_SPLAT_PATH := "res://assets/textures/route6_mossveil_splat.png"

const R6_CAMP_CENTER := Vector2(14.5, 14.5)
const R6_COTTAGE_XZ := Vector2(-24.0, 17.5)
const R6_RUINS_CENTER := Vector2(-21.5, -19.5)
const R6_RUINS_PED_XZ := Vector2(-21.5, -16.0)
const R6_GREAT_OAK_XZ := Vector2(6.0, -2.5)

const R6_BR_STONE_C := Vector2(4.0, 16.5)
const R6_BR_STONE_DEG := -16.0
const R6_BR_MID_C := Vector2(-6.0, 7.5)
const R6_BR_MID_DEG := 52.0
const R6_BR_WEST_C := Vector2(-18.0, 1.5)
const R6_BR_WEST_DEG := 64.0
const R6_BR_SPAN := 11.2
const R6_BR_HALF_W := 1.78

const R6_BROOK_POINTS: Array[Vector2] = [
	Vector2(-48.0,  -4.0),
	Vector2(-32.0,  -2.5),
	Vector2(-18.0,   1.5),
	Vector2( -6.0,   7.5),
	Vector2(  4.0,  16.5),
	Vector2( 12.0,  26.5),
	Vector2( 22.0,  38.0),
	Vector2( 30.0,  50.0),
]

const R6_SCOUT_A_XZ := Vector2(12.8, 13.4)
const R6_SCOUT_B_XZ := Vector2(14.8, 13.6)

var _r6_splat_img: Image = null
var _r6_splat_w: int = 1
var _r6_splat_h: int = 1

var _r6_scouts: Array[Dictionary] = []
var _r6_camp_battle_running: bool = false
var _r6_camp_prox_cd: float = 0.0
var _r6_scout_retreat_active: bool = false
var _r6_scout_retreat_on_done: Callable = Callable()
var _r6_scout_retreat_dust_t: float = 0.0

var _r6_ruins_light: OmniLight3D = null
var _r6_ruins_ring: MeshInstance3D = null
var _r6_ruins_marker: Sprite3D = null
var _r6_ruins_inter: Dictionary = {}

func _is_sunmeadow_village() -> bool:
	return false

func _get_zone_id() -> String:
	return "route6_mossveil_hollow"

func _get_zone_title() -> String:
	return "Mossveil Hollow"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(37.5, 0.0, -11.5)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _roll_wild_encounter_level() -> int:
	return randi_range(6, 10)

func _get_minimap_config() -> Dictionary:
	return {
		"world_min": R6_WORLD_MIN,
		"world_size": R6_WORLD_SIZE,
		"splat_path": R6_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R6_BROOK_POINTS,
		"has_bridges": true,
		"bridges": [
			{"c": R6_BR_STONE_C, "a": deg_to_rad(R6_BR_STONE_DEG), "half_len": R6_BR_SPAN * 0.5, "half_w": R6_BR_HALF_W, "wood": false},
			{"c": R6_BR_MID_C,   "a": deg_to_rad(R6_BR_MID_DEG),   "half_len": R6_BR_SPAN * 0.5, "half_w": R6_BR_HALF_W, "wood": true},
			{"c": R6_BR_WEST_C,  "a": deg_to_rad(R6_BR_WEST_DEG),  "half_len": R6_BR_SPAN * 0.5, "half_w": R6_BR_HALF_W, "wood": true},
		],
		"has_fountain": false,
		"has_doors": false,
		"is_forest": true,
		"gate_markers": [
			{"pos": Vector2(42.0, -11.5), "label": "East: Verdant Highlands"},
		],
		"extra_buildings": [
			{"pos": R6_RUINS_CENTER, "half": Vector2(4.4, 3.6), "col": Color(0.28, 0.78, 0.74, 1.0)},
			{"pos": R6_COTTAGE_XZ,   "half": Vector2(3.8, 3.0), "col": Color(0.46, 0.62, 0.36, 1.0)},
			{"pos": R6_CAMP_CENTER,  "half": Vector2(4.4, 3.4), "col": Color(0.56, 0.22, 0.24, 1.0)},
		],
		"poi_icons": [
			{"pos": R6_RUINS_CENTER, "icon": "alchemy", "label": "Sunken Mossveil Ruins"},
			{"pos": R6_COTTAGE_XZ,   "icon": "alchemy", "label": "Herbalist Waystation"},
			{"pos": R6_CAMP_CENTER,  "icon": "hunting", "label": "Syndicate Excavation Camp"},
		],
		"neighbors": [
			{
				"side": "east", "seam": 42.5,
				"splat_path": "res://assets/textures/route4_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(84.5, 0.0), "is_forest": true,
			},
		],
	}

func _is_pos_near_water(pos: Vector3) -> bool:
	return _r6_brook_dist_at(pos.x, pos.z) <= 12.5

func _get_wild_encounter_table(near_water: bool = false) -> Array[Dictionary]:
	# Mossveil Hollow (Lv. 6–10) — Misty Ancient Woodland & Brook Wildkin!
	if near_water:
		return [
			{"id": "creeknewt",  "w": 135},
			{"id": "mosshell",   "w": 115},
			{"id": "puddletad",  "w": 100},
			{"id": "dewsnail",   "w": 95},
			{"id": "fluffseed",  "w": 85},
			{"id": "twigsprout", "w": 60},
			{"id": "morphkin",   "w": 5},
			{"id": "pebblite",   "w": 3},
			{"id": "pyrofox",    "w": 2},
		]
	return [
		{"id": "fluffseed",   "w": 135},
		{"id": "twigsprout",  "w": 120},
		{"id": "bramblehare", "w": 105},
		{"id": "buzznib",     "w": 95},
		{"id": "ringkit",     "w": 80},
		{"id": "dewsnail",    "w": 55},
		{"id": "morphkin",    "w": 5},
		{"id": "pebblite",    "w": 3},
		{"id": "pyrofox",     "w": 2},
	]

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	# Walk East through East Trailhead -> Return seamlessly to Verdant Highlands West Trailhead!
	if player.global_position.x >= 41.4 and absf(player.global_position.z - (-11.5)) <= 4.2:
		if not _check_zone_gate_by_target("route4_verdant_highlands", Vector3(39.2, player.global_position.y, -11.5)):
			return
		_transition_to_zone("route4_verdant_highlands", Vector3(-38.0, 0.0, -11.5), "east")

# ==============================================================================
# SPLAT & MISTY BROOK GEOMETRY HELPERS
# ==============================================================================
func _load_r6_splat() -> void:
	if _r6_splat_img != null:
		return
	var abs_p := ProjectSettings.globalize_path(R6_SPLAT_PATH)
	if FileAccess.file_exists(abs_p):
		_r6_splat_img = Image.load_from_file(abs_p)
		if _r6_splat_img != null:
			_r6_splat_w = maxi(1, _r6_splat_img.get_width())
			_r6_splat_h = maxi(1, _r6_splat_img.get_height())

func _sample_r6_splat(wx: float, wz: float) -> Color:
	if _r6_splat_img == null:
		return Color(0, 0, 0, 1)
	var sx := clampi(int((wx - R6_WORLD_MIN.x) / R6_WORLD_SIZE.x * float(_r6_splat_w)), 0, _r6_splat_w - 1)
	var sy := clampi(int((wz - R6_WORLD_MIN.y) / R6_WORLD_SIZE.y * float(_r6_splat_h)), 0, _r6_splat_h - 1)
	return _r6_splat_img.get_pixel(sx, sy)

func _r6_brook_z_at(x: float) -> float:
	if x <= R6_BROOK_POINTS[0].x:
		return R6_BROOK_POINTS[0].y
	var n := R6_BROOK_POINTS.size()
	for i in range(n - 1):
		if x <= R6_BROOK_POINTS[i + 1].x:
			var p0: Vector2 = R6_BROOK_POINTS[maxi(0, i - 1)]
			var p1: Vector2 = R6_BROOK_POINTS[i]
			var p2: Vector2 = R6_BROOK_POINTS[i + 1]
			var p3: Vector2 = R6_BROOK_POINTS[mini(n - 1, i + 2)]
			var t := clampf((x - p1.x) / maxf(0.001, p2.x - p1.x), 0.0, 1.0)
			var t2 := t * t; var t3 := t2 * t
			return 0.5 * (2.0 * p1.y + (-p0.y + p2.y) * t + (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2 + (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3)
	return R6_BROOK_POINTS[n - 1].y

func _r6_brook_dist_at(x: float, z: float) -> float:
	var rz := _r6_brook_z_at(x)
	var dz_dx := _r6_brook_z_at(x + 0.5) - _r6_brook_z_at(x - 0.5)
	return absf(z - rz) / sqrt(1.0 + dz_dx * dz_dx)

func _is_point_in_r6_bridge_opening(wx: float, wz: float) -> bool:
	for b in [
		{"c": R6_BR_STONE_C, "deg": R6_BR_STONE_DEG},
		{"c": R6_BR_MID_C,   "deg": R6_BR_MID_DEG},
		{"c": R6_BR_WEST_C,  "deg": R6_BR_WEST_DEG},
	]:
		var bc: Vector2 = b["c"]
		var rad := deg_to_rad(float(b["deg"]))
		var dx := wx - bc.x; var dz := wz - bc.y
		var lx := dx * cos(rad) - dz * sin(rad)
		var lz := dx * sin(rad) + dz * cos(rad)
		if absf(lx) <= (R6_BR_SPAN * 0.5 + 0.75) and absf(lz) <= (R6_BR_HALF_W - 0.08):
			return true
	return false

func _is_r6_clear_of_roads(wx: float, wz: float, margin: float = 1.25) -> bool:
	if _r6_brook_dist_at(wx, wz) < 3.9 + margin * 0.45:
		return false
	var p := Vector2(wx, wz)
	if p.distance_to(R6_BR_STONE_C) < 6.4 or p.distance_to(R6_BR_MID_C) < 6.4 or p.distance_to(R6_BR_WEST_C) < 6.4:
		return false
	if p.distance_to(R6_CAMP_CENTER) < 8.6 or p.distance_to(R6_COTTAGE_XZ) < 8.4 or p.distance_to(R6_RUINS_CENTER) < 8.8 or p.distance_to(R6_GREAT_OAK_XZ) < 5.6:
		return false
	var c0 := _sample_r6_splat(wx, wz)
	if c0.g > 0.14 or c0.r > 0.14:
		return false
	if margin > 0.1:
		for ang_i in range(8):
			var a := float(ang_i) * (TAU / 8.0)
			var c1 := _sample_r6_splat(wx + cos(a) * margin, wz + sin(a) * margin)
			if c1.g > 0.14 or c1.r > 0.14:
				return false
	return true

func _ensure_r6_off_road(pos_xz: Vector2, margin: float = 1.35) -> Vector2:
	if _is_r6_clear_of_roads(pos_xz.x, pos_xz.y, margin):
		return pos_xz
	for r_step in [1.0, 1.9, 2.9, 4.0, 5.2]:
		for ang_i in range(12):
			var a := float(ang_i) * (TAU / 12.0)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -39.5 or cand.x > 39.5 or cand.y < -39.5 or cand.y > 39.5:
				continue
			if _is_r6_clear_of_roads(cand.x, cand.y, margin):
				return cand
	return pos_xz

func _sample_ground_y(x: float, z: float) -> float:
	var edge_x := smoothstep(28.0, 46.0, absf(x))
	var edge_z := smoothstep(28.0, 46.0, absf(z))
	var roll := 0.22 * sin(x * 0.08 + 0.3) * cos(z * 0.08 - 0.5) + 0.16 * cos(x * 0.05 + z * 0.06)
	var h := roll * 0.44 + (edge_x * 1.15 + edge_z * 1.05) * 0.78

	var ruins_d := Vector2(x, z).distance_to(R6_RUINS_CENTER)
	if ruins_d < 14.0:
		h = lerpf(h, 0.46, smoothstep(14.0, 6.5, ruins_d))
	var cot_d := Vector2(x, z).distance_to(R6_COTTAGE_XZ)
	if cot_d < 12.0:
		h = lerpf(h, 0.24, smoothstep(12.0, 5.5, cot_d))

	var sp := _sample_r6_splat(x, z)
	var road_t := clampf((sp.g + sp.r) * 1.20, 0.0, 1.0)
	h = lerpf(h, clampf(h * 0.58, 0.06, 0.46), road_t)
	h = maxf(0.0, h)

	for bc in [R6_BR_STONE_C, R6_BR_MID_C, R6_BR_WEST_C]:
		var bdist := Vector2(x, z).distance_to(bc)
		if bdist < 8.8:
			h = lerpf(h, 0.06, smoothstep(8.8, 5.0, bdist))

	var rdist := _r6_brook_dist_at(x, z)
	if rdist < 6.2:
		h = lerpf(h, 0.06, smoothstep(6.2, 4.10, rdist))
	if rdist < 4.10:
		h = lerpf(h, -1.38, smoothstep(4.10, 2.50, rdist))
	return h

func _sample_walkable_y(wx: float, wz: float) -> float:
	var gy := _sample_ground_y(wx, wz)
	var half_span := R6_BR_SPAN * 0.5 + 0.35
	for b in [
		{"c": R6_BR_STONE_C, "deg": R6_BR_STONE_DEG},
		{"c": R6_BR_MID_C,   "deg": R6_BR_MID_DEG},
		{"c": R6_BR_WEST_C,  "deg": R6_BR_WEST_DEG},
	]:
		var bc: Vector2 = b["c"]
		var rad := deg_to_rad(float(b["deg"]))
		var dx := wx - bc.x; var dz := wz - bc.y
		var lx := dx * cos(rad) - dz * sin(rad)
		var lz := dx * sin(rad) + dz * cos(rad)
		if absf(lx) <= half_span and absf(lz) <= R6_BR_HALF_W + 0.45:
			var t := clampf((lx + half_span) / (half_span * 2.0), 0.0, 1.0)
			gy = maxf(gy, -0.04 + sin(t * PI) * 0.68)
	return gy

# ==============================================================================
# 1. PROCEDURAL TERRAIN, MISTY WOODLAND BROOK & 3 BRIDGES
# ==============================================================================
func _build_zone_geometry() -> void:
	_load_r6_splat()
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new(); vp.name = "VillageProps"; add_child(vp)
	_build_r6_terrain_mesh()
	_build_r6_brook_and_bridges()

func _build_r6_terrain_mesh() -> void:
	const MESH_MIN := -82.0
	const MESH_SIZE := 164.0
	const SUBDIV := 240
	var step := MESH_SIZE / float(SUBDIV)
	var heights := PackedFloat32Array()
	heights.resize((SUBDIV + 1) * (SUBDIV + 1))
	for iz in range(SUBDIV + 1):
		var wz := MESH_MIN + float(iz) * step
		for ix in range(SUBDIV + 1):
			var wx := MESH_MIN + float(ix) * step
			heights[iz * (SUBDIV + 1) + ix] = _sample_ground_y(wx, wz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(SUBDIV):
		for ix in range(SUBDIV):
			var p00 := Vector3(MESH_MIN + float(ix) * step, heights[iz * (SUBDIV + 1) + ix], MESH_MIN + float(iz) * step)
			var p10 := Vector3(MESH_MIN + float(ix + 1) * step, heights[iz * (SUBDIV + 1) + (ix + 1)], MESH_MIN + float(iz) * step)
			var p01 := Vector3(MESH_MIN + float(ix) * step, heights[(iz + 1) * (SUBDIV + 1) + ix], MESH_MIN + float(iz + 1) * step)
			var p11 := Vector3(MESH_MIN + float(ix + 1) * step, heights[(iz + 1) * (SUBDIV + 1) + (ix + 1)], MESH_MIN + float(iz + 1) * step)
			var n00 := _r6_grid_normal(heights, SUBDIV, ix, iz, step)
			var n10 := _r6_grid_normal(heights, SUBDIV, ix + 1, iz, step)
			var n01 := _r6_grid_normal(heights, SUBDIV, ix, iz + 1, step)
			var n11 := _r6_grid_normal(heights, SUBDIV, ix + 1, iz + 1, step)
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
	mat.set_shader_parameter("splat_map", GameState.load_tex(R6_SPLAT_PATH))
	mat.set_shader_parameter("tex_grass", GameState.load_tex("res://assets/textures/tex-forest-moss.jpg"))
	mat.set_shader_parameter("tex_cobble", GameState.load_tex("res://assets/textures/tex-cobble.jpg"))
	mat.set_shader_parameter("tex_dirt", GameState.load_tex("res://assets/textures/tex-trodden-earth.jpg"))
	mat.set_shader_parameter("tex_bank", GameState.load_tex("res://assets/textures/tex-forest-moss.jpg"))
	mat.set_shader_parameter("world_min", R6_WORLD_MIN)
	mat.set_shader_parameter("world_size", R6_WORLD_SIZE)
	var r4_sp := GameState.load_tex("res://assets/textures/route4_splat.png")
	if r4_sp != null:
		mat.set_shader_parameter("neighbor_splat_map", r4_sp)
		mat.set_shader_parameter("neighbor_side", 1) # East neighbor = Verdant Highlands
		mat.set_shader_parameter("neighbor_world_min", Vector2(-48.0, -48.0))
		mat.set_shader_parameter("neighbor_world_size", Vector2(96.0, 96.0))
		mat.set_shader_parameter("neighbor_offset", Vector2(84.5, 0.0))
		mat.set_shader_parameter("neighbor_seam", 42.5)
	terrain_mi.material_override = mat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain_mi)

	var sb := StaticBody3D.new(); sb.name = "GroundCollider"; sb.collision_layer = 1; sb.collision_mask = 0
	var cs := CollisionShape3D.new(); cs.shape = mesh.create_trimesh_shape(); sb.add_child(cs)
	terrain_mi.add_child(sb)

func _r6_grid_normal(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, step: float) -> Vector3:
	var xm := maxi(0, ix - 1); var xp := mini(subdiv, ix + 1)
	var zm := maxi(0, iz - 1); var zp := mini(subdiv, iz + 1)
	var hl := heights[iz * (subdiv + 1) + xm]; var hr := heights[iz * (subdiv + 1) + xp]
	var hd := heights[zm * (subdiv + 1) + ix]; var hu := heights[zp * (subdiv + 1) + ix]
	return Vector3(-(hr - hl) / maxf(0.01, float(xp - xm) * step), 1.0, -(hu - hd) / maxf(0.01, float(zp - zm) * step)).normalized()

func _build_r6_brook_and_bridges() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS := 84
	const HALF_W := 4.45
	const WATER_Y := -0.52
	var pts: Array[Vector2] = []
	for i in range(SEGS + 1):
		var x := lerpf(-48.0, 30.0, float(i) / float(SEGS))
		pts.append(Vector2(x, _r6_brook_z_at(x)))
	for i in range(SEGS):
		var c0 := pts[i]; var c1 := pts[i + 1]
		var d0 := (pts[mini(SEGS, i + 1)] - pts[maxi(0, i - 1)]).normalized()
		var d1 := (pts[mini(SEGS, i + 2)] - pts[i]).normalized()
		var n0 := Vector2(-d0.y, d0.x); var n1 := Vector2(-d1.y, d1.x)
		var p00 := Vector3(c0.x - n0.x * HALF_W, WATER_Y, c0.y - n0.y * HALF_W)
		var p01 := Vector3(c0.x + n0.x * HALF_W, WATER_Y, c0.y + n0.y * HALF_W)
		var p10 := Vector3(c1.x - n1.x * HALF_W, WATER_Y, c1.y - n1.y * HALF_W)
		var p11 := Vector3(c1.x + n1.x * HALF_W, WATER_Y, c1.y + n1.y * HALF_W)
		var u0 := float(i) / float(SEGS) * 7.5; var u1 := float(i + 1) / float(SEGS) * 7.5
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p00)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p10)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p11)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p00)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p11)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(p01)
	var water_mi := MeshInstance3D.new()
	water_mi.name = "MossveilBrookWater"
	water_mi.mesh = st.commit()
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://shaders/crystal_spring_water.gdshader") as Shader
	var wtex := GameState.load_tex("res://assets/textures/tex-water-storybook.jpg")
	if wtex != null:
		wmat.set_shader_parameter("tex_water", wtex)
	water_mi.material_override = wmat
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mi)

	# 3 Walkable Bridges: South Stone Arch Bridge + 2 Rustic Woodland Timber Bridges!
	_build_r6_bridge("MossveilBridge_Stone", R6_BR_STONE_C, R6_BR_STONE_DEG, R6_BR_SPAN, R6_BR_HALF_W, true)
	_build_r6_bridge("MossveilBridge_Mid",   R6_BR_MID_C,   R6_BR_MID_DEG,   R6_BR_SPAN, R6_BR_HALF_W, false)
	_build_r6_bridge("MossveilBridge_West",  R6_BR_WEST_C,  R6_BR_WEST_DEG,  R6_BR_SPAN, R6_BR_HALF_W, false)

	# Continuous Solid Riverbank Water-Edge Colliders (skipping ONLY the 3 walkable bridge decks!)
	var wall_root := StaticBody3D.new()
	wall_root.name = "RiverBankWall"; wall_root.collision_layer = 3; wall_root.collision_mask = 0
	add_child(wall_root)
	var x_cur := -46.0
	while x_cur <= 28.0:
		var x_next := x_cur + 2.0
		var c0 := Vector2(x_cur, _r6_brook_z_at(x_cur))
		var c1 := Vector2(x_next, _r6_brook_z_at(x_next))
		var seg := c1 - c0; var slen := seg.length()
		if slen > 0.05:
			var tang := seg / slen; var nrm := Vector2(-tang.y, tang.x); var yaw := atan2(-tang.y, tang.x)
			for side_sign: float in [-1.0, 1.0]:
				var mid := (c0 + c1) * 0.5 + nrm * (side_sign * 3.85)
				if _is_point_in_r6_bridge_opening(mid.x, mid.y):
					continue
				var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
				bx.size = Vector3(slen + 0.35, 3.0, 0.55)
				cs.shape = bx; cs.position = Vector3(mid.x, 0.85, mid.y); cs.rotation.y = yaw
				wall_root.add_child(cs)
		x_cur = x_next

func _build_r6_bridge(bname: String, center_xz: Vector2, rot_deg: float, span: float, half_w: float, is_stone: bool) -> void:
	var br_root := Node3D.new()
	br_root.name = bname
	br_root.position = Vector3(center_xz.x, 0.0, center_xz.y)
	br_root.rotation_degrees = Vector3(0.0, rot_deg, 0.0)
	add_child(br_root)

	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-cobble.jpg" if is_stone else "res://assets/textures/tex-bridge-planks.jpg")
	deck_mat.albedo_color = Color(0.84, 0.86, 0.82) if is_stone else Color(0.84, 0.78, 0.68)
	deck_mat.uv1_scale = Vector3(0.65, 0.65, 0.65); deck_mat.roughness = 0.88
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-cobble.jpg" if is_stone else "res://assets/textures/tex-wood-timber.jpg")
	rail_mat.albedo_color = Color(0.76, 0.80, 0.74) if is_stone else Color(0.62, 0.52, 0.40)
	rail_mat.roughness = 0.90

	var half_span := span * 0.5; var arch_h := 0.68
	var bst := SurfaceTool.new(); bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	const B_SEGS := 16
	for i in range(B_SEGS):
		var t0 := float(i) / float(B_SEGS); var t1 := float(i + 1) / float(B_SEGS)
		var x0 := lerpf(-half_span - 0.35, half_span + 0.35, t0); var x1 := lerpf(-half_span - 0.35, half_span + 0.35, t1)
		var y0 := -0.04 + sin(t0 * PI) * arch_h; var y1 := -0.04 + sin(t1 * PI) * arch_h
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
	var deck_mi := MeshInstance3D.new(); deck_mi.mesh = deck_mesh; deck_mi.material_override = deck_mat
	deck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; br_root.add_child(deck_mi)

	var br_sb := StaticBody3D.new(); br_sb.name = "PierDeckCollider"; br_sb.collision_layer = 1; br_sb.collision_mask = 0
	var br_cs := CollisionShape3D.new(); br_cs.shape = deck_mesh.create_trimesh_shape(); br_sb.add_child(br_cs)
	br_root.add_child(br_sb)

	var post_ts: Array[float] = [0.05, 0.23, 0.41, 0.59, 0.77, 0.95]
	for rz: float in [-half_w + 0.12, half_w - 0.12]:
		for pi in range(post_ts.size()):
			var pt: float = post_ts[pi]
			var px := lerpf(-half_span - 0.35, half_span + 0.35, pt)
			var py := -0.04 + sin(pt * PI) * arch_h
			var post := MeshInstance3D.new(); var pm := BoxMesh.new()
			pm.size = Vector3(0.32, 1.15, 0.32) if is_stone else Vector3(0.20, 1.25, 0.20)
			post.mesh = pm; post.material_override = rail_mat; post.position = Vector3(px, py + 0.30, rz)
			br_root.add_child(post)
			if pi < post_ts.size() - 1:
				var nt: float = post_ts[pi + 1]
				var nx := lerpf(-half_span - 0.35, half_span + 0.35, nt); var ny := -0.04 + sin(nt * PI) * arch_h
				var seg_len := Vector2(nx - px, ny - py).length(); var seg_ang := atan2(ny - py, nx - px)
				var heights_r: Array = [0.55] if is_stone else [0.78, 0.42]
				for rh_v in heights_r:
					var rh: float = float(rh_v)
					var rail := MeshInstance3D.new(); var rm := BoxMesh.new()
					rm.size = Vector3(seg_len + 0.08, 0.58 if is_stone else 0.12, 0.26 if is_stone else 0.12)
					rail.mesh = rm; rail.material_override = rail_mat
					rail.position = Vector3((px + nx) * 0.5, (py + ny) * 0.5 + rh, rz)
					rail.rotation.z = seg_ang; br_root.add_child(rail)

	for side_idx: int in range(2):
		var rz_wall: float = (-half_w - 0.04) if side_idx == 0 else (half_w + 0.04)
		var rail_sb := StaticBody3D.new(); rail_sb.name = "BridgeRailWall_%s" % ("N" if side_idx == 0 else "S")
		rail_sb.collision_layer = 3; rail_sb.collision_mask = 0
		var rail_cs := CollisionShape3D.new(); var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(span + 1.20, 2.8, 0.44); rail_cs.shape = rail_box; rail_cs.position = Vector3(0.0, 1.10, rz_wall)
		rail_sb.add_child(rail_cs); br_root.add_child(rail_sb)

# ==============================================================================
# 2. PATHFINDER & ZONE POPULATION
# ==============================================================================
func _build_zone_pathfinder() -> void:
	_tighten_all_building_colliders()
	_tighten_all_large_prop_colliders()
	if player != null:
		player.world_bounds_min = Vector2(-42.5, -40.5)
		player.world_bounds_max = Vector2(42.5, 42.5)
	pathfinder.build_from_route_config(self, {
		"world_min": R6_WORLD_MIN,
		"world_size": R6_WORLD_SIZE,
		"walk_min": Vector2(-42.5, -40.5),
		"walk_max": Vector2(42.5, 42.5),
		"splat_path": R6_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R6_BROOK_POINTS,
		"river_bank_min_dist": 4.65,
		"bridge_specs": [
			{"c": R6_BR_STONE_C, "a": deg_to_rad(R6_BR_STONE_DEG), "span": R6_BR_SPAN, "half_w": R6_BR_HALF_W + 0.35},
			{"c": R6_BR_MID_C,   "a": deg_to_rad(R6_BR_MID_DEG),   "span": R6_BR_SPAN, "half_w": R6_BR_HALF_W + 0.35},
			{"c": R6_BR_WEST_C,  "a": deg_to_rad(R6_BR_WEST_DEG),  "span": R6_BR_SPAN, "half_w": R6_BR_HALF_W + 0.35},
		],
		"obstacle_groups": ["VillageProps"],
		"clear_circles": [
			{"pos": Vector2(40.5, -11.5), "r": 2.8},
			{"pos": R6_CAMP_CENTER,       "r": 2.6},
			{"pos": R6_RUINS_PED_XZ,      "r": 2.6},
		],
	})
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		for cf in _campfires.values():
			pathfinder.mark_dynamic_circle(cf.get("pos_xz", Vector2.ZERO), 0.92)

func _populate_zone_content() -> void:
	_spawn_r6_east_gate_and_landmarks()
	_spawn_r6_herbalist_waystation()
	_spawn_r6_syndicate_excavation_camp()
	_spawn_r6_sunken_ruins_sanctum()
	_spawn_r6_woodland_trees_and_mushrooms()
	_spawn_r6_harvest_clusters_and_fishing()
	_spawn_r6_tall_grass_and_wildlife()
	_upgrade_world_prop_grounding_and_cleanup()
	_cache_occluders_and_lamps()
	_build_zone_pathfinder()

func _spawn_r6_prop(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, add_col_r: float = 0.0, y_sink: float = -0.05, tint: Color = Color(0.94, 0.99, 0.95, 1.0)) -> Node3D:
	var tex := GameState.load_crisp_tex(tex_path)
	if tex == null:
		return null
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name; holder.set_meta("prop_tex_path", tex_path)
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"; sp.texture = tex; sp.centered = false
	sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h; sp.position = Vector3(0.0, y_sink, 0.0); sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true; sp.double_sided = true; sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; sp.alpha_scissor_threshold = 0.36
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = tint; sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ww := world_h * (float(tex.get_width()) / maxf(1.0, float(tex.get_height())))
		var ao := MeshInstance3D.new(); var pm := PlaneMesh.new()
		pm.size = Vector2(clampf(ww * 0.90, 0.95, 6.4), clampf(ww * 0.45, 0.55, 3.5))
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex; smat.albedo_color = Color(0.08, 0.12, 0.10, 0.72)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat; ao.position = Vector3(0.0, 0.024, 0.04)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

	if add_col_r > 0.05:
		var sb := StaticBody3D.new(); sb.collision_layer = 2; sb.collision_mask = 0
		var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new()
		cyl.radius = add_col_r; cyl.height = 2.4; cs.shape = cyl; cs.position = Vector3(0.0, 1.2, 0.0)
		sb.add_child(cs); holder.add_child(sb)
	return holder

func _spawn_r6_wind_banner(parent: Node3D, node_name: String, pos_xz: Vector2, world_h: float, flip_h: bool, phase_off: float) -> void:
	var tex := GameState.load_crisp_tex("res://assets/sprites/prop-syndicate-banner.png")
	if tex == null: return
	var holder := Node3D.new(); holder.name = node_name
	holder.position = Vector3(pos_xz.x, _sample_ground_y(pos_xz.x, pos_xz.y), pos_xz.y)
	parent.add_child(holder)
	var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var qm := QuadMesh.new(); qm.size = Vector2(world_h * aspect, world_h); qm.subdivide_width = 16; qm.subdivide_depth = 20
	var smat := ShaderMaterial.new(); smat.shader = load("res://shaders/banner_wind.gdshader") as Shader
	smat.set_shader_parameter("banner_tex", tex); smat.set_shader_parameter("tint_color", Color(0.96, 0.96, 0.94, 1.0))
	smat.set_shader_parameter("wind_speed", 2.9); smat.set_shader_parameter("wind_strength", 0.16)
	smat.set_shader_parameter("phase_offset", phase_off); smat.set_shader_parameter("flip_x", 1.0 if flip_h else 0.0)
	var mi := MeshInstance3D.new(); mi.mesh = qm; mi.material_override = smat
	mi.position = Vector3(0.0, world_h * 0.5 - 0.06, 0.0); mi.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; holder.add_child(mi)

func _spawn_r6_east_gate_and_landmarks() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null: return

	var east_sign_xz := _ensure_r6_off_road(Vector2(38.6, -15.2), 1.15)
	var east_lamp_xz := _ensure_r6_off_road(Vector2(38.6,  -7.8), 1.15)
	_spawn_r6_prop(props_root, "R6EastSignpost", "res://assets/sprites/prop-signpost.png", east_sign_xz, 2.05, false, 0.35)
	_spawn_hd_trail_lantern(props_root, "R6TrailLamp_East", east_lamp_xz, true)
	player.interactables.append({
		"kind": "zone_gate", "id": "r6_east_gate_sign", "label": "Travel East -> Verdant Highlands",
		"pos_xz": east_sign_xz, "walk_xz": Vector2(37.8, -11.8), "ring_xz": east_sign_xz,
		"click_radius": 2.4, "target_zone": "route4_verdant_highlands",
		"spawn_pos": Vector3(-38.0, 0.0, -11.5), "facing": "east",
	})

	# Center Ancient Giant Mossy Weeping Oak (Hero centerpiece of Mossveil Hollow!)
	var oak := _spawn_r6_prop(props_root, "MossveilGreatOak", "res://assets/sprites/prop-mossveil-great-oak.png", R6_GREAT_OAK_XZ, 9.2, false, 2.25, -0.14)
	if oak != null:
		var ol := OmniLight3D.new()
		ol.light_color = Color(0.32, 0.92, 0.96); ol.light_energy = 1.25; ol.omni_range = 9.0
		ol.position = Vector3(0.0, 1.2, 1.8)
		oak.add_child(ol)

	_spawn_hd_trail_lantern(props_root, "R6Lamp_Bridge", _ensure_r6_off_road(Vector2(14.2, 21.8), 1.1), false)
	_spawn_hd_trail_lantern(props_root, "R6Lamp_Cottage", _ensure_r6_off_road(Vector2(-18.2, 23.2), 1.0), true)

func _spawn_r6_herbalist_waystation() -> void:
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if npc_root == null:
		npc_root = Node3D.new(); npc_root.name = "VillageNPCs"; add_child(npc_root)
	if props_root == null: return

	# Cozy Mossy-Roof Herbalist Waystation Cottage (SW clearing matching concept map!)
	var cot := _spawn_r6_prop(props_root, "MossveilHerbalistCottage", "res://assets/sprites/prop-mossveil-cottage.png", R6_COTTAGE_XZ, 6.1, false, 2.45, -0.12)
	if cot != null:
		var cl := OmniLight3D.new(); cl.light_color = Color(1.0, 0.80, 0.44); cl.light_energy = 1.65; cl.omni_range = 10.0
		cl.position = Vector3(-0.4, 2.0, 2.2); cot.add_child(cl)
	_spawn_campfire_instance("r6_herbalist_fire", Vector2(-17.8, 19.5), "willow_logs", true)

	# Herbalist Sylvi (Friendly Botanist — heals Wildkin & guides you to the Sunken Mossveil Ruins!)
	var sxz := Vector2(-21.2, 21.8)
	var stex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-healer-mira.png")
	var sh := Node3D.new(); sh.name = "herbalist_sylvi"
	sh.position = Vector3(sxz.x, _sample_ground_y(sxz.x, sxz.y), sxz.y)
	npc_root.add_child(sh)
	var ssp := Sprite3D.new()
	if stex != null:
		ssp.texture = stex; ssp.pixel_size = 2.16 / maxf(1.0, float(stex.get_height()))
		ssp.centered = false; ssp.offset = Vector2(-float(stex.get_width()) * 0.5, 0.0)
	ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0); ssp.position = Vector3(0.0, -0.04, 0.0)
	ssp.shaded = true; ssp.double_sided = true; ssp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	var scmat := ShaderMaterial.new(); scmat.shader = CrispCharShader
	scmat.set_shader_parameter("sprite_tex", stex); scmat.set_shader_parameter("sprite_tint", Color(0.96, 1.0, 0.94))
	ssp.material_override = scmat; sh.add_child(ssp)

	var sylvi_inter := {
		"kind": "npc", "id": "herbalist_sylvi", "label": "Talk to Herbalist Sylvi",
		"pos_xz": sxz, "pos_y": sh.position.y, "walk_xz": sxz + Vector2(0.0, 1.55), "ring_xz": sxz,
		"click_radius": 1.85, "has_4dir": false, "is_npc": true,
		"npc_data": {
			"id": "herbalist_sylvi", "name": "Herbalist Sylvi (Mossveil Waystation)",
			"portrait": "res://assets/sprites/npc_hd2d/npc-healer-mira.png",
			"lines": [
				"Welcome to Mossveil Hollow, Warden! You're always welcome to rest by my hearth — I've brewed a fresh batch of silvermint tea, and the woods around my cottage are bursting with rare herbs and Twilight Glowcap Mushrooms.",
				"Those crimson-cloaked Syndicate scouts pitched an excavation camp right by the stone brook bridge trying to chart the Sunken Mossveil Ruins northwest of here!",
				"Legend says the emerald-cyan Rune Keystone resting beneath the mossy archway belongs to the ancient Waystone Shrine back east in Verdant Highlands. Please secure it before Commander Vex's crew gets their hands on it!"
			],
		},
	}
	player.interactables.append(sylvi_inter)
	_npc_agents.append({
		"id": "herbalist_sylvi", "node": sh, "sprite": ssp, "mat": scmat,
		"home": sxz, "height": 2.16, "base_height": 2.16, "base_tint": Color(0.96, 1.0, 0.94, 1.0),
		"stationary": true, "routine": "", "waypoints": [], "wp_idx": 0, "wait_timer": 0.0, "move_speed": 1.8,
		"has_4dir": false, "walk_tex": null, "walk_diag_tex": null, "idle_tex": stex,
		"interactable": sylvi_inter, "state": "idle", "timer": 0.0, "target": sxz,
		"walk_phase": 0.0, "dir4": "down", "dir8": "down", "phase": 1.1, "highlight_timer": 0.0,
	})

func _spawn_r6_syndicate_excavation_camp() -> void:
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if props_root == null or npc_root == null: return

	_spawn_campfire_instance("r6_syndicate_fire", Vector2(14.5, 16.5), "birch_logs", true)
	_spawn_r6_prop(props_root, "R6SyndicateTent_N", "res://assets/sprites/prop-syndicate-tent.png", Vector2(12.2, 10.6), 3.45, false, 1.45, -0.10)
	_spawn_r6_prop(props_root, "R6SyndicateTent_E", "res://assets/sprites/prop-syndicate-tent.png", Vector2(19.2, 15.2), 3.45, false, 1.45, -0.10)
	_spawn_r6_wind_banner(props_root, "R6Banner_W", Vector2( 9.4, 12.2), 3.10, false, 0.6)
	_spawn_r6_wind_banner(props_root, "R6Banner_E", Vector2(18.6, 11.4), 3.10, true,  2.8)
	_spawn_r6_wind_banner(props_root, "R6Banner_S", Vector2(12.8, 18.2), 3.00, false, 4.4)

	_r6_scouts.clear()
	var scout_tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-syndicate-scout.png")
	var scout_idle_sh := load("res://shaders/scout_idle_wind.gdshader") as Shader
	if scout_tex != null:
		var s_aspect := float(scout_tex.get_width()) / maxf(1.0, float(scout_tex.get_height()))
		var s_h := 1.90
		for sc in [
			{"id": "syndicate_tracker_vexen", "name": "Syndicate Tracker Vexen", "xz": R6_SCOUT_A_XZ, "flip": false, "phase": 0.0},
			{"id": "syndicate_scout_orla",    "name": "Syndicate Scout Orla",    "xz": R6_SCOUT_B_XZ, "flip": true,  "phase": 1.9},
		]:
			var sxz: Vector2 = sc["xz"]
			var sh := Node3D.new(); sh.name = str(sc["id"])
			sh.position = Vector3(sxz.x, _sample_ground_y(sxz.x, sxz.y), sxz.y)
			npc_root.add_child(sh)
			var idle_qm := QuadMesh.new(); idle_qm.size = Vector2(s_h * s_aspect, s_h); idle_qm.subdivide_width = 16; idle_qm.subdivide_depth = 20
			var idle_mat := ShaderMaterial.new(); idle_mat.shader = scout_idle_sh
			idle_mat.set_shader_parameter("sprite_tex", scout_tex); idle_mat.set_shader_parameter("sprite_tint", Color(0.96, 0.98, 0.94))
			idle_mat.set_shader_parameter("phase_offset", float(sc["phase"])); idle_mat.set_shader_parameter("flip_x", 1.0 if bool(sc["flip"]) else 0.0)
			var idle_mi := MeshInstance3D.new(); idle_mi.mesh = idle_qm; idle_mi.material_override = idle_mat
			idle_mi.position = Vector3(0.0, s_h * 0.5 - 0.04, 0.0); idle_mi.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			idle_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; sh.add_child(idle_mi)

			var ssp := Sprite3D.new(); ssp.texture = scout_tex
			ssp.pixel_size = s_h / maxf(1.0, float(scout_tex.get_height())); ssp.centered = false
			ssp.offset = Vector2(-float(scout_tex.get_width()) * 0.5, 0.0); ssp.flip_h = bool(sc["flip"])
			ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0); ssp.position = Vector3(0.0, -0.04, 0.0)
			ssp.shaded = true; ssp.double_sided = true; ssp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; ssp.visible = false
			sh.add_child(ssp)

			var sinter := {
				"kind": "npc", "id": str(sc["id"]), "label": "Confront %s" % str(sc["name"]),
				"pos_xz": sxz, "pos_y": sh.position.y, "walk_xz": sxz + Vector2(0.0, 2.2),
				"ring_xz": sxz, "click_radius": 1.9, "has_4dir": false, "is_npc": true,
				"npc_data": {"id": str(sc["id"]), "name": str(sc["name"]), "portrait": "res://assets/sprites/npc_hd2d/npc-syndicate-scout.png", "lines": ["Back off! This excavation site belongs to the Ember Syndicate!"]},
			}
			_r6_scouts.append({
				"id": str(sc["id"]), "node": sh, "idle_mesh": idle_mi, "sprite": ssp,
				"xz": sxz, "inter": sinter,
				"walk_up_6f": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-syndicate-scout-up-6f.png"),
				"retreat_path": [], "retreat_wp": 0, "retreat_phase": 0.0, "retreat_done": false,
			})
	_sync_r6_story_state()

func _spawn_r6_sunken_ruins_sanctum() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null: return
	var rh := _spawn_r6_prop(props_root, "SunkenMossveilRuins", "res://assets/sprites/prop-mossveil-ruins.png", R6_RUINS_CENTER, 7.6, false, 2.55, -0.14, Color(0.96, 1.0, 0.98, 1.0))
	if rh != null:
		_r6_ruins_light = OmniLight3D.new()
		_r6_ruins_light.light_color = Color(0.24, 0.96, 0.86); _r6_ruins_light.light_energy = 2.3; _r6_ruins_light.omni_range = 12.5
		_r6_ruins_light.position = Vector3(0.0, 2.8, 1.4)
		rh.add_child(_r6_ruins_light)

		var ped := Node3D.new(); ped.position = Vector3(0.0, 0.0, 3.3); rh.add_child(ped)
		_r6_ruins_ring = _create_r6_objective_ring(ped, 1.65)
		_r6_ruins_marker = Sprite3D.new()
		_r6_ruins_marker.centered = true; _r6_ruins_marker.pixel_size = 0.0102
		_r6_ruins_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _r6_ruins_marker.shaded = false; _r6_ruins_marker.render_priority = 6
		_r6_ruins_marker.position = Vector3(0.0, 4.4, -0.15)
		ped.add_child(_r6_ruins_marker)

	_r6_ruins_inter = {
		"kind": "mossveil_sanctum",
		"id": "r6_mossveil_keystone_sanctum",
		"label": "Inspect Sunken Mossveil Keystone Sanctum",
		"pos_xz": R6_RUINS_PED_XZ,
		"walk_xz": R6_RUINS_PED_XZ + Vector2(0.0, 1.55),
		"ring_xz": R6_RUINS_PED_XZ,
		"glint_pos": Vector3(R6_RUINS_CENTER.x, _sample_ground_y(R6_RUINS_CENTER.x, R6_RUINS_CENTER.y) + 2.75, R6_RUINS_CENTER.y + 0.45),
		"click_radius": 2.55,
		"is_quest_objective": false,
	}
	player.interactables.append(_r6_ruins_inter)
	_sync_r6_story_state()

func _create_r6_objective_ring(parent: Node3D, radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var tor := TorusMesh.new()
	tor.inner_radius = radius * 0.84; tor.outer_radius = radius; mi.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.96, 0.86, 0.90)
	mat.emission_enabled = true; mat.emission = Color(0.22, 0.92, 0.84); mat.emission_energy_multiplier = 1.65
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat; mi.position = Vector3(0.0, 0.08, 0.0); mi.scale = Vector3(1.0, 0.16, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false
	parent.add_child(mi)
	return mi

func _sync_r6_story_state() -> void:
	var camp_cleared := bool(GameState.flags.get("r6_excavation_cleared", false))
	var has_west_ks := bool(GameState.flags.get("has_west_keystone", false))
	for sc in _r6_scouts:
		var hn: Node3D = sc["node"]
		var sinter: Dictionary = sc["inter"]
		if hn != null and is_instance_valid(hn) and not _r6_scout_retreat_active:
			hn.visible = not camp_cleared
		if player != null:
			var has_it: bool = player.interactables.has(sinter)
			if not camp_cleared and not has_it:
				player.interactables.append(sinter)
			elif camp_cleared and has_it:
				player.interactables.erase(sinter)
	var ruins_obj := not has_west_ks
	_r6_ruins_inter["is_quest_objective"] = ruins_obj
	if _r6_ruins_ring != null and is_instance_valid(_r6_ruins_ring):
		_r6_ruins_ring.visible = ruins_obj
	if _r6_ruins_marker != null and is_instance_valid(_r6_ruins_marker):
		if ruins_obj and _r6_ruins_marker.texture == null:
			_r6_ruins_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_r6_ruins_marker.visible = ruins_obj

func _trigger_r6_camp_confrontation() -> void:
	if _r6_camp_battle_running or bool(GameState.flags.get("r6_excavation_cleared", false)):
		return
	_r6_camp_battle_running = true
	if player != null and is_instance_valid(player):
		player.reset_navigation(); player.input_locked = true
		player.face_toward_xz((R6_SCOUT_A_XZ + R6_SCOUT_B_XZ) * 0.5)
	hud.open_dialogue(
		"Syndicate Tracker Vexen",
		[
			"Well, well — another Warden poking their nose into Mossveil Hollow! Commander Vex ordered this brook bridge sealed until our survey team pulls the emerald Rune Keystone out of the Sunken Ruins!",
			"Orla, cut 'em off! Let's see how your team handles our woodland Wildkin!"
		],
		"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
		[],
		func():
			var team := [
				{"species_id": "creeknewt",  "level": 7, "owner_name": "Tracker Vexen"},
				{"species_id": "cloverwing", "level": 8, "owner_name": "Scout Orla"},
			]
			hud.start_double_trainer_battle("Tracker Vexen & Scout Orla", team, 240, func(won: bool):
				if won:
					_finish_r6_camp_victory()
				else:
					_r6_camp_battle_running = false; _r6_camp_prox_cd = 6.0
					if player != null and is_instance_valid(player):
						player.input_locked = false
					hud.show_toast("Tracker Vexen's team held the brook bridge! Rest at Herbalist Sylvi's hearth and try again.")
			)
	)

func _finish_r6_camp_victory() -> void:
	if player != null and is_instance_valid(player):
		player.input_locked = true
	hud.open_dialogue(
		"Syndicate Tracker Vexen",
		[
			"No way — a Meadowborn beat BOTH of us?! Grab the survey maps, Orla — fall back north before the Guild catches up!"
		],
		"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
		[],
		func():
			_r6_scout_retreat_active = true; _r6_scout_retreat_dust_t = 0.0
			var paths := [
				[Vector2(20.0, 5.0), Vector2(28.0, -5.0), Vector2(36.0, -10.5)],
				[Vector2(21.8, 5.6), Vector2(29.8, -4.4), Vector2(37.5, -10.0)],
			]
			for i in range(_r6_scouts.size()):
				var sc: Dictionary = _r6_scouts[i]
				var im: MeshInstance3D = sc.get("idle_mesh", null)
				if im != null and is_instance_valid(im): im.visible = false
				var ssp: Sprite3D = sc["sprite"]; var wtex: Texture2D = sc.get("walk_up_6f", null)
				if ssp != null and is_instance_valid(ssp) and wtex != null:
					ssp.visible = true; ssp.texture = wtex; ssp.hframes = 6; ssp.vframes = 1
					ssp.frame = (i * 3) % 6; ssp.flip_h = false
					ssp.pixel_size = 2.04 / maxf(1.0, float(wtex.get_height()))
					ssp.offset = Vector2(-float(wtex.get_width()) / 12.0, 0.0)
				sc["retreat_path"] = paths[mini(i, paths.size() - 1)]
				sc["retreat_wp"] = 0; sc["retreat_phase"] = float(i) * 2.5; sc["retreat_done"] = false
			_r6_scout_retreat_on_done = func():
				GameState.flags["r6_excavation_cleared"] = true
				GameState.save_game(); GameState.state_changed.emit()
				_r6_camp_battle_running = false; _sync_r6_story_state()
				if player != null and is_instance_valid(player):
					player.input_locked = false
				hud.show_toast("Syndicate Excavation Camp Cleared! Head northwest to the Sunken Mossveil Ruins for the Mossveil Rune Keystone!")
	)

func _on_interact_mossveil_sanctum() -> void:
	if bool(GameState.flags.get("has_west_keystone", false)):
		hud.open_dialogue("Sunken Mossveil Keystone Sanctum", [
			"Soft emerald-cyan runes shimmer peacefully beneath the vine-draped stone archway. You have already secured the Mossveil Rune Keystone safely from Commander Vex's grasp."
		])
		return
	AudioManager.capture_success()
	var py := _sample_ground_y(R6_RUINS_CENTER.x, R6_RUINS_CENTER.y)
	for _k in range(22):
		_spawn_micro_particle(
			Vector3(R6_RUINS_CENTER.x + randf_range(-1.8, 1.8), py + randf_range(1.6, 3.6), R6_RUINS_CENTER.y + randf_range(-1.2, 1.2)),
			Vector3(randf_range(-0.7, 0.7), randf_range(1.4, 2.8), randf_range(-0.7, 0.7)),
			Color(0.24, 0.96, 0.88, 0.95), 0.24, 1.45, -0.30
		)
	GameState.flags["has_west_keystone"] = true
	GameState.add_item("west_rune_keystone", 1)
	GameState.save_game(); GameState.state_changed.emit(); _sync_r6_story_state()
	hud.open_dialogue(
		"Sunken Mossveil Keystone Sanctum",
		[
			"A cool harmonic chime ripples through the misty canopy as the emerald-cyan Mossveil Rune Keystone rises smoothly from the ancient plinth into your hand!",
			"Its engraved Solara glyphs match the left-hand socket of the Verdant Highlands Waystone Shrine — safely out of Commander Vex's reach."
		],
		"",
		[],
		func():
			hud.show_item_received("west_rune_keystone", 1, "Obtained Mossveil Rune Keystone (West Keystone)!")
	)

# ==============================================================================
# 3. ANCIENT WOODLAND TREES, LUMINOUS MUSHROOMS, DENSE HERB CLUSTERS & WILDLIFE
# ==============================================================================
func _spawn_r6_woodland_trees_and_mushrooms() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null: return
	var rim_root := Node3D.new(); rim_root.name = "PerimeterCliffRidges"; add_child(rim_root)

	# Dense ancient woodland border perimeter (leaving East Trailhead at z=-11.5 wide open!)
	var rim_rng := RandomNumberGenerator.new(); rim_rng.seed = 66109
	var rim_texs: Array[String] = ["res://assets/sprites/prop-oak-25d.png", "res://assets/sprites/prop-pine-25d.png", "res://assets/sprites/prop-tree-willow-25d.png"]
	for x_i in range(-40, 44, 7):
		_spawn_r6_prop(rim_root, "R6Rim_N_%d" % (x_i + 50), rim_texs[abs(x_i) % 3], Vector2(float(x_i), -42.0 + rim_rng.randf_range(-1.2, 1.2)), rim_rng.randf_range(7.2, 8.8), x_i % 2 == 0, 0.0, -0.14, Color(0.76, 0.90, 0.84, 1.0))
		_spawn_r6_prop(rim_root, "R6Rim_S_%d" % (x_i + 50), rim_texs[(abs(x_i) + 1) % 3], Vector2(float(x_i), 42.5 + rim_rng.randf_range(-1.2, 1.2)), rim_rng.randf_range(7.2, 8.8), x_i % 2 != 0, 0.0, -0.14, Color(0.76, 0.90, 0.84, 1.0))
	for z_i in range(-36, 40, 7):
		_spawn_r6_prop(rim_root, "R6Rim_W_%d" % (z_i + 50), rim_texs[abs(z_i) % 3], Vector2(-43.2, float(z_i)), rim_rng.randf_range(7.0, 8.6), false, 0.0, -0.14, Color(0.74, 0.88, 0.82, 1.0))
		if absf(float(z_i) - (-11.5)) > 5.8:
			_spawn_r6_prop(rim_root, "R6Rim_E_%d" % (z_i + 50), rim_texs[(abs(z_i) + 2) % 3], Vector2(43.2, float(z_i)), rim_rng.randf_range(7.0, 8.6), true, 0.0, -0.14, Color(0.74, 0.88, 0.82, 1.0))

	# Choppable Silver Willow, Valley Oak, Ironbark & Aetherwood trees!
	_timber_trees.clear()
	var stump_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")
	var tree_specs: Array = [
		["silver_willow", Vector2( 22.0, -24.0), 6.8, false],
		["valley_oak",    Vector2( 31.0,  -1.5), 6.6, true],
		["silver_willow", Vector2( 26.5,  22.5), 6.9, false],
		["ironbark",      Vector2( -6.5, -28.0), 7.2, true],
		["valley_oak",    Vector2(-32.5, -14.0), 6.8, false],
		["silver_willow", Vector2(-33.5,   8.5), 6.7, true],
		["ironbark",      Vector2(-10.5,  29.5), 7.1, false],
		["aetherwood",    Vector2(-29.5, -29.0), 7.2, true],
		["aetherwood",    Vector2(  4.5, -27.0), 7.0, false],
	]
	var ti := 0
	for ts in tree_specs:
		var sp_id: String = str(ts[0])
		var pos_c: Vector2 = _ensure_r6_off_road(ts[1], 1.85)
		if not _is_r6_clear_of_roads(pos_c.x, pos_c.y, 1.3): continue
		var th := _spawn_extra_timber_tree(props_root, "R6Tree_%02d" % ti, sp_id, pos_c, float(ts[2]), bool(ts[3]))
		if th != null:
			var spr := th.get_node_or_null("Sprite") as Sprite3D
			if spr != null:
				_register_timber_tree_node("r6_tree_%02d" % ti, th, spr, sp_id, stump_tex)
				ti += 1

	# Luminous Blue-Cyan Lantern Mushroom clusters glowing throughout the misty woods!
	var mush_spots: Array[Vector2] = [
		Vector2( 31.5, -15.5), Vector2( 16.5,  -8.0), Vector2(  1.5,  -7.5),
		Vector2(-12.5, -12.5), Vector2(-28.5, -17.0), Vector2(-29.0,   4.5),
		Vector2(-13.5,  24.5), Vector2( 22.5,  26.0), Vector2( -2.5,  23.5),
	]
	for mi in range(mush_spots.size()):
		var mp := _ensure_r6_off_road(mush_spots[mi], 1.1)
		var mh := _spawn_r6_prop(props_root, "R6GlowMush_%02d" % mi, "res://assets/sprites/prop-mossveil-mushrooms.png", mp, 1.25, mi % 2 == 1, 0.0, -0.04, Color(0.92, 1.0, 1.0, 1.0))
		if mh != null and mi % 2 == 0:
			var ml := OmniLight3D.new(); ml.light_color = Color(0.28, 0.90, 1.0); ml.light_energy = 0.85; ml.omni_range = 5.5
			ml.position = Vector3(0.0, 0.65, 0.35); mh.add_child(ml)

func _spawn_r6_harvest_clusters_and_fishing() -> void:
	# Rich RuneScape-style Harvesting Clusters around Herbalist Sylvi's cottage & Sunken Ruins!
	_harvest_nodes.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root != null:
		var patches := [
			# Glowcap Mushroom Cluster near Great Oak & Ruins!
			["glowcap_mushroom", Vector2( -11.5, -17.5), false],
			["glowcap_mushroom", Vector2(  -9.2, -19.2), true],
			["glowcap_mushroom", Vector2( -12.8, -20.5), false],
			["glowcap_mushroom", Vector2(   9.8,  -5.5), true],
			["glowcap_mushroom", Vector2(  11.8,  -3.5), false],
			# Silvermint & Lavender Garden Cluster around Herbalist Sylvi's Cottage!
			["silvermint_herb",  Vector2( -26.5,  25.0), false],
			["silvermint_herb",  Vector2( -24.2,  26.4), true],
			["silvermint_herb",  Vector2( -21.8,  26.0), false],
			["golden_lavender",  Vector2( -15.5,  24.8), true],
			["golden_lavender",  Vector2( -13.2,  25.8), false],
			# High-Tier Starberry & Ancient Aetherbloom tucked deep in the hollow!
			["starberry_briar",     Vector2( -30.5, -24.5), false],
			["starberry_briar",     Vector2(  17.5, -26.5), true],
			["ancient_aetherbloom", Vector2( -27.5, -26.5), false],
		]
		for hi in range(patches.size()):
			var ps: Array = patches[hi]
			var pxz := _ensure_r6_off_road(ps[1], 1.15)
			var spawned := _spawn_harvest_patch(props_root, "R6_Harvest_%02d" % hi, str(ps[0]), pxz, bool(ps[2]))
			if not spawned.is_empty():
				_register_harvest_node("r6_harvest_%02d" % hi, spawned["holder"], spawned["sprite"], spawned["depleted"], str(ps[0]), spawned["glow"])

	_dynamic_fish_spots.clear()
	var spots_root := Node3D.new(); spots_root.name = "DynamicFishingSpots"; add_child(spots_root)
	var fspots := [
		{"id": "r6_brook_west",   "label": "Misty Brook Pool (West)",    "water_xz": Vector2(-28.0, -1.6), "bank_xz": Vector2(-28.0,  3.6)},
		{"id": "r6_brook_center", "label": "Great Oak Eddy (Central)",   "water_xz": Vector2( -1.0, 11.2), "bank_xz": Vector2( -1.0,  6.0)},
		{"id": "r6_brook_south",  "label": "Stone Bridge Pool (South)",  "water_xz": Vector2( 14.5, 29.0), "bank_xz": Vector2(  9.5, 29.0)},
	]
	for i in range(fspots.size()):
		var c: Dictionary = fspots[i]; var wxz: Vector2 = c["water_xz"]
		var sr := Node3D.new(); sr.name = str(c["id"]); sr.position = Vector3(wxz.x, -0.48, wxz.y); spots_root.add_child(sr)
		var vfx := _create_natural_fishing_spot_vfx(sr)
		var inter := {"kind": "fishing", "id": str(c["id"]), "label": str(c["label"]), "habitat": "river", "pos_xz": wxz, "walk_xz": c["bank_xz"], "ring_xz": wxz, "click_radius": 2.45, "active": false}
		player.interactables.append(inter)
		_dynamic_fish_spots.append({"id": str(c["id"]), "root": sr, "ring1": vfx["ring1"], "ring2": vfx["ring2"], "splash": vfx["splash"], "interactable": inter, "active": false, "time_left": 0.0, "phase_offset": float(i) * 0.41})
	for sp in _dynamic_fish_spots:
		_set_fish_spot_active(sp, true, randf_range(75.0, 175.0))

func _spawn_r6_tall_grass_and_wildlife() -> void:
	var tex_lush := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass.png")
	var tex_flower := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass-wildflower.png")
	if tex_lush == null: return
	var root_g := Node3D.new(); root_g.name = "WildTallGrassMeadows"; add_child(root_g)
	var glades := [
		[-28.0, 29.0, 7.5, 6.0],
		[ 28.5, 22.0, 7.5, 6.5],
		[ 25.0,-22.5, 8.0, 6.5],
		[ -2.0,-25.0, 8.0, 6.0],
		[-32.0,  9.5, 6.5, 6.0],
	]
	var rng := RandomNumberGenerator.new(); rng.seed = 66924
	for gl in glades:
		var cx: float = float(gl[0]); var cz: float = float(gl[1]); var rx: float = float(gl[2]); var rz: float = float(gl[3])
		for _k in range(28):
			var jx := cx + rng.randf_range(-rx, rx); var jz := cz + rng.randf_range(-rz, rz)
			if not _is_r6_clear_of_roads(jx, jz, 0.9): continue
			var gy := _sample_ground_y(jx, jz)
			var sp := Sprite3D.new()
			sp.texture = tex_flower if (tex_flower != null and rng.randf() < 0.35) else tex_lush
			sp.centered = false; var th := rng.randf_range(0.95, 1.28)
			sp.pixel_size = th / maxf(1.0, float(sp.texture.get_height()))
			sp.offset = Vector2(-float(sp.texture.get_width()) * 0.5, 0.0); sp.flip_h = rng.randf() < 0.5
			sp.position = Vector3(jx, gy - 0.05, jz); sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true; sp.double_sided = true; sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.modulate = Color(0.88, 1.0, 0.92, 1.0); sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_g.add_child(sp)
			_tall_grass_tufts.append({"sprite": sp, "x": jx, "z": jz, "pos_xz": Vector2(jx, jz), "base_x": jx, "base_y": gy - 0.05, "phase": rng.randf_range(0.0, TAU), "rustle": 0.0})

	var wildlife_root := Node3D.new(); wildlife_root.name = "AmbientWildlife"; add_child(wildlife_root)
	_wildlife_root = wildlife_root
	_init_route_woodland_fauna(
		[Vector2(-26.0, 28.0), Vector2(26.5, 22.0)],
		[Vector2(24.0, -21.5), Vector2(-4.0, -24.0)],
		[],
		[Vector2(-30.0, -10.5)],
		[]
	)

func _process(delta: float) -> void:
	super._process(delta)
	var t := Time.get_ticks_msec() * 0.001

	if _r6_ruins_light != null and is_instance_valid(_r6_ruins_light):
		_r6_ruins_light.light_energy = 2.15 + sin(t * 2.0) * 0.35
	if _r6_ruins_marker != null and is_instance_valid(_r6_ruins_marker) and _r6_ruins_marker.visible:
		_r6_ruins_marker.position.y = 4.4 + (sin(t * 3.4) * 0.5 + 0.5) * 0.18
	if _r6_ruins_ring != null and is_instance_valid(_r6_ruins_ring) and _r6_ruins_ring.visible:
		var ps := 1.0 + sin(t * 3.6) * 0.08
		_r6_ruins_ring.scale = Vector3(ps, 0.16, ps)

	if _r6_scout_retreat_active:
		_r6_scout_retreat_dust_t -= delta
		var emit_d := _r6_scout_retreat_dust_t <= 0.0
		if emit_d: _r6_scout_retreat_dust_t = 0.15
		var all_done := true
		for sc in _r6_scouts:
			if bool(sc.get("retreat_done", false)): continue
			all_done = false
			var hn: Node3D = sc["node"]; var ssp: Sprite3D = sc["sprite"]
			var path: Array = sc.get("retreat_path", []); var wp_idx: int = int(sc.get("retreat_wp", 0))
			if hn == null or not is_instance_valid(hn) or wp_idx >= path.size():
				sc["retreat_done"] = true; continue
			var cur_xz := Vector2(hn.position.x, hn.position.z); var tgt_xz: Vector2 = path[wp_idx]
			var diff := tgt_xz - cur_xz; var step := 6.2 * delta
			if diff.length() <= step: cur_xz = tgt_xz; wp_idx += 1; sc["retreat_wp"] = wp_idx
			else: cur_xz += diff.normalized() * step
			hn.position = Vector3(cur_xz.x, _sample_walkable_y(cur_xz.x, cur_xz.y), cur_xz.y)
			sc["retreat_phase"] = float(sc.get("retreat_phase", 0.0)) + delta * 12.0
			if ssp != null and is_instance_valid(ssp) and ssp.hframes == 6:
				ssp.frame = int(floor(float(sc["retreat_phase"]))) % 6
			if emit_d:
				_spawn_micro_particle(Vector3(cur_xz.x, hn.position.y + 0.08, cur_xz.y), Vector3(0, 0.5, 0), Color(0.66, 0.72, 0.64, 0.45), 0.22, 0.45, -0.15)
			if wp_idx >= path.size():
				sc["retreat_done"] = true; hn.visible = false
		if all_done:
			_r6_scout_retreat_active = false
			var cb := _r6_scout_retreat_on_done; _r6_scout_retreat_on_done = Callable()
			if cb.is_valid(): cb.call()

	if _r6_camp_prox_cd > 0.0:
		_r6_camp_prox_cd = maxf(0.0, _r6_camp_prox_cd - delta)
	elif not _r6_camp_battle_running and not bool(GameState.flags.get("r6_excavation_cleared", false)) and player != null and is_instance_valid(player) and not player.input_locked and hud != null and not hud._any_modal_open and not hud._battle_active:
		var p_xz := Vector2(player.global_position.x, player.global_position.z)
		if p_xz.distance_to(R6_SCOUT_A_XZ) <= 4.4:
			_trigger_r6_camp_confrontation()
