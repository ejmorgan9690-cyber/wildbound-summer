extends "res://scripts/sunmeadow_gameplay.gd"

# Route 4: Verdant Highlands — Concept C: Emerald Highland Terrace & Crystal Springs
# Directly North of Route 1: Whispering Timberland!
# Features:
#  - Seamless two-way South Archway <-> Whispering Timberland (mirrored pine ridge + stitched minimap!)
#  - Luminous steaming Turquoise Crystal Springs meandering SW -> NE across the valley
#  - Two handcrafted walkable arched 3D Timber Footbridges (Lower Bridge -> West Shrine, Upper Bridge -> North Pass!)
#  - East Cliff Terrace: Syndicate Research Camp (3 dark canvas tents, crimson banners, campfires, interactive Field Ledger!)
#  - West Bluff Terrace: Ancient Ivy-Draped Highland Ley-Shrine (glowing cyan crystals, wayfarer stone cairns, Mystery Stone pedestal!)
#  - Part 1 Story Climax: Ranger Mina & Cloaked Syndicate Scouts Vane & Nyx ambush at the East Syndicate Camp
#  - Part 2 Story Hook: Dropped Syndicate Field Ledger -> Guildmaster Aldric -> Secrets of the Highland Shrine resonance event!
#  - Full Mid-Tier Living Zone: Lv. 5–8 Wildkin meadows, 4 Crystal Spring fishing spots, Oak/Pine/Willow forestry, Iron/Silver cliff veins, rare Alchemy herbs & Highland wildlife!

const R4_WORLD_MIN := Vector2(-48.0, -48.0)
const R4_WORLD_SIZE := Vector2(96.0, 96.0)
const R4_SPLAT_PATH := "res://assets/textures/route4_splat.png"

const R4_CAMP_CENTER := Vector2(20.5, 4.5)
const R4_CAMP_CLEAR_R := 8.8
const R4_SHRINE_CENTER := Vector2(-18.5, -13.5)
const R4_SHRINE_CLEAR_R := 8.4

const R4_BRIDGE_LOWER_C := Vector2(-8.0, 4.0)
const R4_BRIDGE_UPPER_C := Vector2(8.0, -10.5)
const R4_BRIDGE_ROT_DEG := -52.0
const R4_BRIDGE_SPAN := 11.4
const R4_BRIDGE_HALF_W := 1.80

const R4_SPRING_POINTS: Array[Vector2] = [
	Vector2(-52.0,  22.0),
	Vector2(-36.0,  18.0),
	Vector2(-20.0,  12.0),
	Vector2( -8.0,   4.0),
	Vector2(  0.0,  -3.0),
	Vector2(  8.0, -10.5),
	Vector2( 20.0, -17.5),
	Vector2( 36.0, -22.5),
	Vector2( 52.0, -26.0),
]

const R4_MINA_AMBUSH_XZ := Vector2(17.4, 6.8)
const R4_SCOUT_A_XZ := Vector2(19.6, 1.4)
const R4_SCOUT_B_XZ := Vector2(21.4, 1.6)
const R4_LEDGER_TABLE_XZ := Vector2(22.4, 6.2)
const R4_SHRINE_PEDESTAL_XZ := Vector2(-18.5, -10.4)

var _r4_splat_img: Image = null
var _r4_splat_w: int = 1
var _r4_splat_h: int = 1

var _r4_mina_agent: Dictionary = {}
var _r4_mina_holder: Node3D = null
var _r4_mina_marker: Sprite3D = null
var _r4_mina_marker_base_y: float = 3.25
var _r4_scouts: Array[Dictionary] = []
var _r4_scout_retreat_active: bool = false
var _r4_scout_retreat_on_done: Callable = Callable()
var _r4_scout_retreat_dust_t: float = 0.0
var _r4_hero_walk_active: bool = false
var _r4_hero_walk_target: Vector2 = Vector2.ZERO
var _r4_hero_walk_on_done: Callable = Callable()
var _r4_ambush_running: bool = false
var _r4_ambush_prox_cd: float = 0.0
var _r4_mina_desk_beat_active: bool = false
var _r4_mina_at_desk: bool = false
var _r4_mina_depart_after_desk: bool = false

var _r4_ledger_marker: Sprite3D = null
var _r4_ledger_ring: MeshInstance3D = null
var _r4_ledger_inter: Dictionary = {}
var _r4_shrine_marker: Sprite3D = null
var _r4_shrine_ring: MeshInstance3D = null
var _r4_shrine_inter: Dictionary = {}
var _r4_shrine_light: OmniLight3D = null
var _r4_waystone_sprite: Sprite3D = null
var _r4_waystone_dormant_tex: Texture2D = null
var _r4_waystone_awakened_tex: Texture2D = null
var _r4_waystone_base_y: float = 2.70
var _r4_steam_timer: float = 0.0

func _is_sunmeadow_village() -> bool:
	return false

func _get_zone_id() -> String:
	return "route4_verdant_highlands"

func _get_zone_title() -> String:
	return "Verdant Highlands"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(0.0, 0.0, 38.2)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _roll_wild_encounter_level() -> int:
	return randi_range(5, 8)

func _get_minimap_config() -> Dictionary:
	return {
		"world_min": R4_WORLD_MIN,
		"world_size": R4_WORLD_SIZE,
		"splat_path": R4_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R4_SPRING_POINTS,
		"has_bridges": true,
		"bridges": [
			{"c": R4_BRIDGE_LOWER_C, "a": deg_to_rad(R4_BRIDGE_ROT_DEG), "half_len": R4_BRIDGE_SPAN * 0.5, "half_w": R4_BRIDGE_HALF_W, "wood": true},
			{"c": R4_BRIDGE_UPPER_C, "a": deg_to_rad(R4_BRIDGE_ROT_DEG), "half_len": R4_BRIDGE_SPAN * 0.5, "half_w": R4_BRIDGE_HALF_W, "wood": true},
		],
		"has_fountain": false,
		"has_doors": false,
		"is_forest": true,
		"gate_markers": [
			{"pos": Vector2(0.0, 42.2),    "label": "South: Whispering Timberland"},
			{"pos": Vector2(0.0, -42.2),   "label": "North: Deep Highlands Pass"},
			{"pos": Vector2(-42.0, -11.5), "label": "West: Mossveil Hollow"},
			{"pos": Vector2(42.0, 12.5),   "label": "East: Sunstone Ridge"},
		],
		"extra_buildings": [
			{"pos": R4_SHRINE_CENTER, "half": Vector2(3.6, 2.8), "col": Color(0.36, 0.72, 0.72, 1.0)},
			{"pos": R4_CAMP_CENTER,   "half": Vector2(4.2, 3.2), "col": Color(0.56, 0.22, 0.24, 1.0)},
		],
		"poi_icons": [
			{"pos": R4_SHRINE_CENTER, "icon": "alchemy", "label": "Ancient Solara Waystone Shrine"},
			{"pos": R4_CAMP_CENTER,   "icon": "hunting", "label": "Syndicate Research Camp"},
		],
		"neighbors": [
			{
				"side": "south", "seam": 42.5,
				"splat_path": "res://assets/textures/route1_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(0.0, 82.6), "is_forest": true,
			},
			{
				"side": "east", "seam": 42.5,
				"splat_path": "res://assets/textures/route5_sunstone_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(84.5, 0.0), "is_forest": false,
			},
			{
				"side": "west", "seam": -42.5,
				"splat_path": "res://assets/textures/route6_mossveil_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(-84.5, 0.0), "is_forest": true,
			},
		],
	}

func _is_pos_near_water(pos: Vector3) -> bool:
	return _r4_spring_dist_at(pos.x, pos.z) <= 13.5

func _get_wild_encounter_table(near_water: bool = false) -> Array[Dictionary]:
	# Route 4: Verdant Highlands (Lv. 5–8) — Crystal Spring & Highland Terrace Wildkin!
	# Total weight = 600. Keeps true rarities: Pebblite = 2/600 (1 in 300), Pyrofox = 4/600 (1 in 150), Morphkin = 3/600 (1 in 200)!
	if near_water:
		return [
			{"id": "puddletad",  "w": 130},
			{"id": "dewsnail",   "w": 100},
			{"id": "creeknewt",  "w": 68},
			{"id": "mosshell",   "w": 52},
			{"id": "fluffseed",  "w": 75},
			{"id": "ringkit",    "w": 80},
			{"id": "buzznib",    "w": 70},
			{"id": "twigsprout", "w": 20},
			{"id": "pebblite",   "w": 2},
			{"id": "morphkin",   "w": 3},
		]
	return [
		{"id": "ringkit",    "w": 115},
		{"id": "sootpip",    "w": 100},
		{"id": "buzznib",    "w": 95},
		{"id": "twigsprout", "w": 85},
		{"id": "fluffseed",  "w": 80},
		{"id": "cottontuft", "w": 70},
		{"id": "peepchick",  "w": 46},
		{"id": "pyrofox",    "w": 4},
		{"id": "morphkin",   "w": 3},
		{"id": "pebblite",   "w": 2},
	]

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	# Walk South through the South Archway Gate -> Return smoothly to Route 1: Whispering Timberland!
	if player.global_position.z >= 41.2 and absf(player.global_position.x) <= 3.8:
		if not _check_zone_gate_by_target("route1_timberland", Vector3(player.global_position.x, player.global_position.y, 39.4)):
			return
		_transition_to_zone("route1_timberland", Vector3(0.0, 0.0, -37.2), "south")
	# Walk East through the East Trailhead -> Enter Route 5: Sunstone Ridge!
	elif player.global_position.x >= 41.2 and absf(player.global_position.z - 12.5) <= 4.2:
		if not _check_zone_gate_by_target("route5_sunstone_ridge", Vector3(39.0, player.global_position.y, 12.5)):
			return
		_transition_to_zone("route5_sunstone_ridge", Vector3(-37.5, 0.0, 12.5), "east")
	# Walk West through the West Trailhead -> Enter Route 6: Mossveil Hollow!
	elif player.global_position.x <= -41.2 and absf(player.global_position.z - (-11.5)) <= 4.2:
		if not _check_zone_gate_by_target("route6_mossveil_hollow", Vector3(-39.0, player.global_position.y, -11.5)):
			return
		_transition_to_zone("route6_mossveil_hollow", Vector3(37.5, 0.0, -11.5), "west")

# ==============================================================================
# SPLAT & CRYSTAL SPRINGS GEOMETRY HELPERS
# ==============================================================================
func _load_r4_splat() -> void:
	if _r4_splat_img != null:
		return
	var abs_p := ProjectSettings.globalize_path(R4_SPLAT_PATH)
	if FileAccess.file_exists(abs_p):
		_r4_splat_img = Image.load_from_file(abs_p)
		if _r4_splat_img != null:
			_r4_splat_w = maxi(1, _r4_splat_img.get_width())
			_r4_splat_h = maxi(1, _r4_splat_img.get_height())

func _sample_r4_splat(wx: float, wz: float) -> Color:
	if _r4_splat_img == null:
		return Color(0, 0, 0, 1)
	var sx := clampi(int((wx - R4_WORLD_MIN.x) / R4_WORLD_SIZE.x * float(_r4_splat_w)), 0, _r4_splat_w - 1)
	var sy := clampi(int((wz - R4_WORLD_MIN.y) / R4_WORLD_SIZE.y * float(_r4_splat_h)), 0, _r4_splat_h - 1)
	return _r4_splat_img.get_pixel(sx, sy)

func _r4_spring_z_at(x: float) -> float:
	if x <= R4_SPRING_POINTS[0].x:
		return R4_SPRING_POINTS[0].y
	var n := R4_SPRING_POINTS.size()
	for i in range(n - 1):
		if x <= R4_SPRING_POINTS[i + 1].x:
			var p0: Vector2 = R4_SPRING_POINTS[maxi(0, i - 1)]
			var p1: Vector2 = R4_SPRING_POINTS[i]
			var p2: Vector2 = R4_SPRING_POINTS[i + 1]
			var p3: Vector2 = R4_SPRING_POINTS[mini(n - 1, i + 2)]
			var t := clampf((x - p1.x) / maxf(0.001, p2.x - p1.x), 0.0, 1.0)
			var t2 := t * t
			var t3 := t2 * t
			return 0.5 * (2.0 * p1.y + (-p0.y + p2.y) * t + (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2 + (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3)
	return R4_SPRING_POINTS[n - 1].y

func _r4_spring_dist_at(x: float, z: float) -> float:
	var rz := _r4_spring_z_at(x)
	var dz_dx := _r4_spring_z_at(x + 0.5) - _r4_spring_z_at(x - 0.5)
	return absf(z - rz) / sqrt(1.0 + dz_dx * dz_dx)

func _is_r4_clear_of_roads(wx: float, wz: float, margin: float = 1.25) -> bool:
	if _r4_spring_dist_at(wx, wz) < 3.8 + margin * 0.45:
		return false
	var p := Vector2(wx, wz)
	if p.distance_to(R4_BRIDGE_LOWER_C) < 6.4 or p.distance_to(R4_BRIDGE_UPPER_C) < 6.4:
		return false
	if p.distance_to(R4_CAMP_CENTER) < R4_CAMP_CLEAR_R or p.distance_to(R4_SHRINE_CENTER) < R4_SHRINE_CLEAR_R:
		return false
	var c0 := _sample_r4_splat(wx, wz)
	if c0.g > 0.14 or c0.r > 0.14:
		return false
	if margin > 0.1:
		for ang_i in range(8):
			var a := float(ang_i) * (TAU / 8.0)
			var c1 := _sample_r4_splat(wx + cos(a) * margin, wz + sin(a) * margin)
			if c1.g > 0.14 or c1.r > 0.14:
				return false
	return true

func _ensure_r4_off_road(pos_xz: Vector2, margin: float = 1.4) -> Vector2:
	if _is_r4_clear_of_roads(pos_xz.x, pos_xz.y, margin):
		return pos_xz
	for r_step in [1.0, 1.9, 2.9, 4.0, 5.2, 6.4]:
		for ang_i in range(12):
			var a := float(ang_i) * (TAU / 12.0)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -39.5 or cand.x > 39.5 or cand.y < -39.5 or cand.y > 39.5:
				continue
			if _is_r4_clear_of_roads(cand.x, cand.y, margin):
				return cand
	return pos_xz

func _ensure_r4_clear_and_visible(pos_xz: Vector2, margin: float = 1.35, is_tree_node: bool = false) -> Vector2:
	if _is_r4_clear_of_roads(pos_xz.x, pos_xz.y, margin) and not _is_visually_occluded_by_tall_prop(pos_xz, is_tree_node):
		return pos_xz
	var angles: Array[float] = [90.0, 60.0, 120.0, 30.0, 150.0, 0.0, 180.0, -35.0, -145.0, -90.0]
	for r_step in [1.0, 1.9, 2.9, 4.0, 5.2, 6.4]:
		for deg in angles:
			var a := deg_to_rad(deg)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -39.0 or cand.x > 39.0 or cand.y < -39.0 or cand.y > 39.0:
				continue
			if _is_r4_clear_of_roads(cand.x, cand.y, margin) and not _is_visually_occluded_by_tall_prop(cand, is_tree_node):
				return cand
	return _ensure_r4_off_road(pos_xz, margin)

func _sample_ground_y(x: float, z: float) -> float:
	# Gentle terraced highland topography: subtly raised East Syndicate Camp shelf & West Shrine bluff, smooth roads & bridge banks!
	var edge_x := smoothstep(26.0, 46.0, absf(x))
	var edge_z := smoothstep(28.0, 46.0, absf(z))
	var roll := 0.28 * sin(x * 0.08 + 0.5) * cos(z * 0.08 - 0.3) + 0.20 * cos(x * 0.05 + z * 0.06)
	var h := roll * 0.48 + (edge_x * 1.15 + edge_z * 1.05) * (0.76 + 0.24 * sin(x * 0.13 + z * 0.11))

	# Concept C subtle highland terrace rises on East Camp & West Shrine bluffs!
	var camp_d := Vector2(x, z).distance_to(R4_CAMP_CENTER)
	var shrine_d := Vector2(x, z).distance_to(R4_SHRINE_CENTER)
	if camp_d < 13.5:
		h = lerpf(h, 0.42, smoothstep(13.5, 6.5, camp_d))
	if shrine_d < 13.5:
		h = lerpf(h, 0.48, smoothstep(13.5, 6.5, shrine_d))

	var sp := _sample_r4_splat(x, z)
	var road_t := clampf((sp.g + sp.r) * 1.20, 0.0, 1.0)
	h = lerpf(h, clampf(h * 0.55, 0.08, 0.48), road_t)
	h = maxf(0.0, h)

	# Keep both timber bridge landings smoothly graded to y = 0.05 so bridges meet the trail seamlessly!
	for bc in [R4_BRIDGE_LOWER_C, R4_BRIDGE_UPPER_C]:
		var bdist := Vector2(x, z).distance_to(bc)
		if bdist < 9.2:
			h = lerpf(h, 0.05, smoothstep(9.2, 5.2, bdist))

	# Carve the steaming Turquoise Crystal Springs riverbed smoothly with crisp non-jagged banks down to y = -1.35!
	var rdist := _r4_spring_dist_at(x, z)
	if rdist < 6.4:
		h = lerpf(h, 0.06, smoothstep(6.4, 4.15, rdist))
	if rdist < 4.15:
		h = lerpf(h, -1.38, smoothstep(4.15, 2.55, rdist))
	return h

func _sample_walkable_y(wx: float, wz: float) -> float:
	var gy := _sample_ground_y(wx, wz)
	var half_span := R4_BRIDGE_SPAN * 0.5 + 0.35
	var rad := deg_to_rad(R4_BRIDGE_ROT_DEG)
	var cos_a := cos(rad)
	var sin_a := sin(rad)
	for bc: Vector2 in [R4_BRIDGE_LOWER_C, R4_BRIDGE_UPPER_C]:
		var dx := wx - bc.x
		var dz := wz - bc.y
		# Inverse Y rotation by R4_BRIDGE_ROT_DEG to get bridge-local (lx, lz)
		var lx := dx * cos_a - dz * sin_a
		var lz := dx * sin_a + dz * cos_a
		if absf(lx) <= half_span and absf(lz) <= R4_BRIDGE_HALF_W + 0.45:
			var t := clampf((lx + half_span) / (half_span * 2.0), 0.0, 1.0)
			var deck_y := -0.05 + sin(t * PI) * 0.72
			gy = maxf(gy, deck_y)
	return gy

# ==============================================================================
# 1. PROCEDURAL 3D TERRAIN, TURQUOISE CRYSTAL SPRINGS & 2 ARCHED TIMBER BRIDGES
# ==============================================================================
func _build_zone_geometry() -> void:
	_load_r4_splat()
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new()
		vp.name = "VillageProps"
		add_child(vp)
	_build_r4_terrain_mesh()
	_build_r4_crystal_springs_and_bridges()

func _build_r4_terrain_mesh() -> void:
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

			var n00 := _r4_grid_normal(heights, SUBDIV, ix, iz, step_x, step_z)
			var n10 := _r4_grid_normal(heights, SUBDIV, ix + 1, iz, step_x, step_z)
			var n01 := _r4_grid_normal(heights, SUBDIV, ix, iz + 1, step_x, step_z)
			var n11 := _r4_grid_normal(heights, SUBDIV, ix + 1, iz + 1, step_x, step_z)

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
	mat.set_shader_parameter("splat_map", GameState.load_tex(R4_SPLAT_PATH))
	mat.set_shader_parameter("tex_grass", GameState.load_tex("res://assets/textures/tex-meadow-grass.jpg"))
	mat.set_shader_parameter("tex_cobble", GameState.load_tex("res://assets/textures/tex-cobble.jpg"))
	mat.set_shader_parameter("tex_dirt", GameState.load_tex("res://assets/textures/tex-trodden-earth.jpg"))
	mat.set_shader_parameter("tex_bank", GameState.load_tex("res://assets/textures/tex-forest-moss.jpg"))
	mat.set_shader_parameter("world_min", R4_WORLD_MIN)
	mat.set_shader_parameter("world_size", R4_WORLD_SIZE)
	var r1_sp := GameState.load_tex("res://assets/textures/route1_splat.png")
	if r1_sp != null:
		mat.set_shader_parameter("neighbor_splat_map", r1_sp)
		mat.set_shader_parameter("neighbor_side", 3) # South neighbor = Whispering Timberland
		mat.set_shader_parameter("neighbor_world_min", Vector2(-48.0, -48.0))
		mat.set_shader_parameter("neighbor_world_size", Vector2(96.0, 96.0))
		mat.set_shader_parameter("neighbor_offset", Vector2(0.0, 82.6))
		mat.set_shader_parameter("neighbor_seam", 42.5)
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

func _r4_grid_normal(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, sx: float, sz: float) -> Vector3:
	var xm := maxi(0, ix - 1)
	var xp := mini(subdiv, ix + 1)
	var zm := maxi(0, iz - 1)
	var zp := mini(subdiv, iz + 1)
	var hl := heights[iz * (subdiv + 1) + xm]
	var hr := heights[iz * (subdiv + 1) + xp]
	var hd := heights[zm * (subdiv + 1) + ix]
	var hu := heights[zp * (subdiv + 1) + ix]
	var dx := (hr - hl) / maxf(0.01, float(xp - xm) * sx)
	var dz := (hu - hd) / maxf(0.01, float(zp - zm) * sz)
	return Vector3(-dx, 1.0, -dz).normalized()

func _build_r4_crystal_springs_and_bridges() -> void:
	# 1. Luminous Steaming Turquoise Crystal Springs River Surface Mesh!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS := 168
	const HALF_W := 3.95
	var x_min := -84.0
	var x_max := 84.0
	var u_accum := 0.0
	var prev_c := Vector2(x_min, _r4_spring_z_at(x_min))
	var left_pts: Array[Vector3] = []
	var right_pts: Array[Vector3] = []
	var u_vals: Array[float] = []

	for i in range(SEGS + 1):
		var t := float(i) / float(SEGS)
		var rx := lerpf(x_min, x_max, t)
		var rz := _r4_spring_z_at(rx)
		var cur_c := Vector2(rx, rz)
		if i > 0:
			u_accum += cur_c.distance_to(prev_c) * 0.13
		prev_c = cur_c
		var dz_dx := _r4_spring_z_at(rx + 0.4) - _r4_spring_z_at(rx - 0.4)
		var tang := Vector2(0.8, dz_dx).normalized()
		var nrm := Vector2(-tang.y, tang.x)
		var lp := cur_c - nrm * HALF_W
		var rp := cur_c + nrm * HALF_W
		left_pts.append(Vector3(lp.x, -0.50, lp.y))
		right_pts.append(Vector3(rp.x, -0.50, rp.y))
		u_vals.append(u_accum)

	for i in range(SEGS):
		var l0: Vector3 = left_pts[i]
		var r0: Vector3 = right_pts[i]
		var l1: Vector3 = left_pts[i + 1]
		var r1: Vector3 = right_pts[i + 1]
		var u0: float = u_vals[i]
		var u1: float = u_vals[i + 1]
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(l0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(l1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(r1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(l0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(r1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(r0)

	var spring_mi := MeshInstance3D.new()
	spring_mi.name = "CrystalSpringsRiver"
	spring_mi.mesh = st.commit()
	var wsh := load("res://shaders/crystal_spring_water.gdshader") as Shader
	var wmat := ShaderMaterial.new()
	wmat.shader = wsh
	var wtex := GameState.load_tex("res://assets/textures/tex-water-storybook.jpg")
	if wtex != null:
		wmat.set_shader_parameter("tex_water", wtex)
	spring_mi.material_override = wmat
	spring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spring_mi)

	# 2. Both Handcrafted Walkable Arched 3D Timber Footbridges (Lower Shrine Bridge & Upper Pass Bridge!)
	_build_r4_timber_bridge("HighlandLowerTimberBridge", R4_BRIDGE_LOWER_C, R4_BRIDGE_ROT_DEG, R4_BRIDGE_SPAN, R4_BRIDGE_HALF_W)
	_build_r4_timber_bridge("HighlandUpperTimberBridge", R4_BRIDGE_UPPER_C, R4_BRIDGE_ROT_DEG, R4_BRIDGE_SPAN, R4_BRIDGE_HALF_W)

	# 3. Continuous Invisible Layer-2 Riverbank Colliders along BOTH banks (skipping ONLY the 2 timber bridge spans!)
	_build_r4_riverbank_colliders()

func _is_point_in_r4_bridge_opening(wx: float, wz: float) -> bool:
	var half_span := R4_BRIDGE_SPAN * 0.5 + 0.65
	var rad := deg_to_rad(R4_BRIDGE_ROT_DEG)
	var cos_a := cos(rad)
	var sin_a := sin(rad)
	for bc: Vector2 in [R4_BRIDGE_LOWER_C, R4_BRIDGE_UPPER_C]:
		var dx := wx - bc.x
		var dz := wz - bc.y
		var lx := dx * cos_a - dz * sin_a
		var lz := dx * sin_a + dz * cos_a
		if absf(lx) <= half_span and absf(lz) <= R4_BRIDGE_HALF_W - 0.12:
			return true
	return false

func _build_r4_riverbank_colliders() -> void:
	var wall_root := StaticBody3D.new()
	wall_root.name = "RiverBankWall"
	wall_root.collision_layer = 3
	wall_root.collision_mask = 0
	add_child(wall_root)
	var bank_off := 3.85
	var x_cur := -44.0
	var x_step := 2.2
	while x_cur <= 44.0:
		var x_next := x_cur + x_step
		var c0 := Vector2(x_cur, _r4_spring_z_at(x_cur))
		var c1 := Vector2(x_next, _r4_spring_z_at(x_next))
		var seg := c1 - c0
		var slen := seg.length()
		if slen > 0.05:
			var tang := seg / slen
			var nrm := Vector2(-tang.y, tang.x)
			var yaw := atan2(-tang.y, tang.x)
			for side_sign: float in [-1.0, 1.0]:
				var mid := (c0 + c1) * 0.5 + nrm * (side_sign * bank_off)
				if _is_point_in_r4_bridge_opening(mid.x, mid.y):
					continue
				var cs := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(slen + 0.35, 3.0, 0.55)
				cs.shape = bx
				cs.position = Vector3(mid.x, 0.85, mid.y)
				cs.rotation.y = yaw
				wall_root.add_child(cs)
		x_cur = x_next

func _build_r4_timber_bridge(bname: String, center_xz: Vector2, rot_deg: float, span: float, half_w: float) -> void:
	var br_root := Node3D.new()
	br_root.name = bname
	br_root.position = Vector3(center_xz.x, 0.0, center_xz.y)
	br_root.rotation_degrees = Vector3(0.0, rot_deg, 0.0)
	add_child(br_root)

	var plank_mat := StandardMaterial3D.new()
	plank_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	plank_mat.albedo_color = Color(0.95, 0.89, 0.78)
	plank_mat.uv1_scale = Vector3(0.65, 0.65, 0.65)
	plank_mat.roughness = 0.86
	plank_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var timber_mat := StandardMaterial3D.new()
	timber_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	timber_mat.albedo_color = Color(0.72, 0.58, 0.43)
	timber_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	timber_mat.roughness = 0.88
	timber_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var half_span := span * 0.5
	var arch_h := 0.72
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	const B_SEGS := 16
	for i in range(B_SEGS):
		var t0 := float(i) / float(B_SEGS)
		var t1 := float(i + 1) / float(B_SEGS)
		var x0 := lerpf(-half_span - 0.35, half_span + 0.35, t0)
		var x1 := lerpf(-half_span - 0.35, half_span + 0.35, t1)
		var y0 := -0.05 + sin(t0 * PI) * arch_h
		var y1 := -0.05 + sin(t1 * PI) * arch_h
		var p00 := Vector3(x0, y0, -half_w)
		var p10 := Vector3(x1, y1, -half_w)
		var p01 := Vector3(x0, y0,  half_w)
		var p11 := Vector3(x1, y1,  half_w)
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
	var rail_zs: Array[float] = [-half_w + 0.12, half_w - 0.12]
	for rz in rail_zs:
		for pi in range(post_ts.size()):
			var pt: float = post_ts[pi]
			var px := lerpf(-half_span - 0.35, half_span + 0.35, pt)
			var py := -0.05 + sin(pt * PI) * arch_h
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.20, 1.25, 0.20)
			post.mesh = pm
			post.material_override = timber_mat
			post.position = Vector3(px, py + 0.32, rz)
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			br_root.add_child(post)

			if pi == 0 or pi == post_ts.size() - 1:
				var lan_root := Node3D.new()
				lan_root.name = "BridgeLantern_%s_%d" % ["N" if rz < 0.0 else "S", pi]
				lan_root.position = Vector3(px, py + 1.08, rz)
				br_root.add_child(lan_root)
				var iron_mat := StandardMaterial3D.new()
				iron_mat.albedo_color = Color(0.16, 0.17, 0.19)
				iron_mat.roughness = 0.72
				iron_mat.metallic = 0.35
				var lbase := MeshInstance3D.new()
				var lbm := BoxMesh.new(); lbm.size = Vector3(0.26, 0.06, 0.26)
				lbase.mesh = lbm; lbase.material_override = iron_mat; lbase.position = Vector3(0, -0.10, 0)
				lan_root.add_child(lbase)
				var lcap := MeshInstance3D.new()
				var lcm := CylinderMesh.new(); lcm.top_radius = 0.04; lcm.bottom_radius = 0.19; lcm.height = 0.14; lcm.radial_segments = 4
				lcap.mesh = lcm; lcap.material_override = iron_mat; lcap.position = Vector3(0, 0.22, 0); lcap.rotation_degrees.y = 45.0
				lan_root.add_child(lcap)
				var lglass := MeshInstance3D.new()
				var lgm := BoxMesh.new(); lgm.size = Vector3(0.18, 0.24, 0.18)
				var gmat := StandardMaterial3D.new()
				gmat.albedo_color = Color(1.0, 0.86, 0.56, 0.88)
				gmat.emission_enabled = true
				gmat.emission = Color(1.0, 0.72, 0.30)
				gmat.emission_energy_multiplier = 0.45
				gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				lglass.mesh = lgm; lglass.material_override = gmat; lglass.position = Vector3(0, 0.05, 0)
				lan_root.add_child(lglass)
				var halo := _create_soft_lantern_glow_sprite(lan_root, Vector3(0, 0.08, 0), 0.92)
				halo.visible = false
				var lt := OmniLight3D.new()
				lt.light_color = Color(1.0, 0.74, 0.36)
				lt.light_energy = 0.0
				lt.omni_range = 7.2
				lt.omni_attenuation = 1.65
				lt.position = Vector3(0, 0.15, 0)
				lan_root.add_child(lt)
				_street_lamps.append({
					"node": lan_root, "light": lt, "halo": halo,
					"dusk_e": 1.45, "night_e": 2.65,
					"phase": float(pi) * 1.3 + (0.6 if rz > 0.0 else 0.0),
				})

			if pi < post_ts.size() - 1:
				var nt: float = post_ts[pi + 1]
				var nx := lerpf(-half_span - 0.35, half_span + 0.35, nt)
				var ny := -0.05 + sin(nt * PI) * arch_h
				var seg_len := Vector2(nx - px, ny - py).length()
				var seg_ang := atan2(ny - py, nx - px)
				for rail_h in [0.78, 0.42]:
					var rh: float = float(rail_h)
					var rail := MeshInstance3D.new()
					var rm := BoxMesh.new()
					rm.size = Vector3(seg_len + 0.08, 0.12, 0.12)
					rail.mesh = rm
					rail.material_override = timber_mat
					rail.position = Vector3((px + nx) * 0.5, (py + ny) * 0.5 + rh, rz)
					rail.rotation.z = seg_ang
					rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					br_root.add_child(rail)

	# Full-length solid Bridge Side Guardrails (prevents stepping sideways over railings into the river!)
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
		"world_min": R4_WORLD_MIN,
		"world_size": R4_WORLD_SIZE,
		"walk_min": Vector2(-42.5, -40.5),
		"walk_max": Vector2(42.5, 42.5),
		"splat_path": R4_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R4_SPRING_POINTS,
		"river_bank_min_dist": 4.65,
		"bridge_specs": [
			{"c": R4_BRIDGE_LOWER_C, "a": deg_to_rad(R4_BRIDGE_ROT_DEG), "span": R4_BRIDGE_SPAN, "half_w": R4_BRIDGE_HALF_W + 0.35},
			{"c": R4_BRIDGE_UPPER_C, "a": deg_to_rad(R4_BRIDGE_ROT_DEG), "span": R4_BRIDGE_SPAN, "half_w": R4_BRIDGE_HALF_W + 0.35},
		],
		"obstacle_groups": ["VillageProps"],
		"clear_circles": [
			{"pos": Vector2(0.0, 40.5),  "r": 2.6},
			{"pos": Vector2(0.0, -39.5), "r": 2.4},
			{"pos": R4_CAMP_CENTER,      "r": 2.6},
			{"pos": R4_SHRINE_PEDESTAL_XZ, "r": 2.4},
		],
	})
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		for cf in _campfires.values():
			pathfinder.mark_dynamic_circle(cf.get("pos_xz", Vector2.ZERO), 0.92)

# ==============================================================================
# 3. POPULATE CONCEPT C LANDMARKS, SYNDICATE CAMP, ANCIENT SHRINE & MID-TIER CONTENT
# ==============================================================================
func _populate_zone_content() -> void:
	_spawn_r4_gates_and_cairns()
	_spawn_r4_syndicate_research_camp()
	_spawn_r4_ancient_shrine_terrace()
	_spawn_r4_story_characters()
	_spawn_r4_highland_trees_and_cliffs()
	_spawn_r4_harvest_nodes()
	_spawn_r4_mining_outcrops()
	_spawn_r4_crystal_spring_fishing_spots()
	_spawn_r4_tall_grass_meadows()
	_spawn_r4_wildlife()
	_upgrade_world_prop_grounding_and_cleanup()
	_cache_occluders_and_lamps()
	_build_zone_pathfinder()

func _spawn_r4_prop_sprite(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, add_col_r: float = 0.0, y_sink: float = -0.05) -> Node3D:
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
	sp.alpha_scissor_threshold = 0.38
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.97, 0.92, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
		var ww := world_h * aspect
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(clampf(ww * 0.92, 0.95, 5.8), clampf(ww * 0.46, 0.55, 3.2))
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex
		smat.albedo_color = Color(0.10, 0.09, 0.07, 0.76)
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
		cyl.height = 2.2
		cs.shape = cyl
		cs.position = Vector3(0.0, 1.1, 0.0)
		sb.add_child(cs)
		holder.add_child(sb)
	return holder

func _spawn_r4_gates_and_cairns() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. South Carved-Rock Archway Gate <-> Route 1: Whispering Timberland!
	var south_gate_xz := Vector2(0.0, 41.4)
	_spawn_zone_gatehouse_arch(props_root, "R4SouthGatehouse", south_gate_xz, 9.6)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r4_south_gate_arch",
		"label": "Pass Through South Gate -> Whispering Timberland",
		"pos_xz": south_gate_xz,
		"walk_xz": Vector2(0.0, 40.0),
		"ring_xz": south_gate_xz,
		"click_radius": 3.4,
		"target_zone": "route1_timberland",
		"spawn_pos": Vector3(0.0, 0.0, -37.2),
		"facing": "south",
	})
	var south_sign_xz := Vector2(3.8, 37.6)
	_spawn_r4_prop_sprite(props_root, "R4SouthSignpost", "res://assets/sprites/prop-signpost.png", south_sign_xz, 2.05, false, 0.35)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r4_south_gate_sign",
		"label": "Travel South -> Whispering Timberland",
		"pos_xz": south_sign_xz,
		"walk_xz": Vector2(2.0, 38.0),
		"ring_xz": south_sign_xz,
		"click_radius": 2.0,
		"target_zone": "route1_timberland",
		"spawn_pos": Vector3(0.0, 0.0, -37.2),
		"facing": "south",
	})
	_spawn_hd_trail_lantern(props_root, "R4TrailLamp_South", Vector2(-3.6, 36.2))

	# 2. North Deep Highlands Carved-Rock Archway (Ready for Chapter 2 / Region 2!)
	var north_gate_xz := Vector2(0.0, -40.8)
	_spawn_zone_gatehouse_arch(props_root, "R4NorthGatehouse", north_gate_xz, 9.6)
	var north_sign_xz := Vector2(3.8, -37.2)
	_spawn_r4_prop_sprite(props_root, "R4NorthSignpost", "res://assets/sprites/prop-signpost.png", north_sign_xz, 2.05, true, 0.35)
	for g_pair in [
		["r4_north_pass_arch", north_gate_xz, Vector2(0.0, -39.4), 3.4],
		["r4_north_pass_sign", north_sign_xz, Vector2(2.0, -37.0), 2.0],
	]:
		player.interactables.append({
			"kind": "route_sign",
			"id": str(g_pair[0]),
			"label": "Northern Highlands Gate -> Deep Highlands",
			"pos_xz": g_pair[1],
			"walk_xz": g_pair[2],
			"ring_xz": g_pair[1],
			"click_radius": float(g_pair[3]),
			"sign_title": "Deep Highlands Pass",
			"sign_lines": [
				"NORTH: Deep Highlands Ridge & Northern Spire (Commander Vex's scouts fled this way — next chapter!)",
				"WEST: Ancient Highland Ley-Shrine  •  EAST: Crystal Springs Camp  •  SOUTH: Whispering Timberland",
			],
		})
	_spawn_hd_trail_lantern(props_root, "R4TrailLamp_North", Vector2(-3.6, -35.8))

	# 2b. West Trailhead (-> Mossveil Hollow) & East Trailhead (-> Sunstone Ridge) branching right off Verdant Highlands!
	var west_sign_xz := _ensure_r4_off_road(Vector2(-38.6, -15.2), 1.15)
	var west_lamp_xz := _ensure_r4_off_road(Vector2(-38.6, -7.8), 1.15)
	_spawn_r4_prop_sprite(props_root, "R4WestTrailSignpost", "res://assets/sprites/prop-signpost.png", west_sign_xz, 2.05, true, 0.35)
	_spawn_hd_trail_lantern(props_root, "R4TrailLamp_West", west_lamp_xz, false)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r4_west_mossveil_trailhead",
		"label": "Travel West -> Route 6: Mossveil Hollow",
		"pos_xz": west_sign_xz,
		"walk_xz": Vector2(-37.5, -11.8),
		"ring_xz": west_sign_xz,
		"click_radius": 2.4,
		"target_zone": "route6_mossveil_hollow",
		"spawn_pos": Vector3(37.5, 0.0, -11.5),
		"facing": "west",
	})

	var east_sign_xz := _ensure_r4_off_road(Vector2(38.6, 8.8), 1.15)
	var east_lamp_xz := _ensure_r4_off_road(Vector2(38.6, 16.2), 1.15)
	_spawn_r4_prop_sprite(props_root, "R4EastTrailSignpost", "res://assets/sprites/prop-signpost.png", east_sign_xz, 2.05, false, 0.35)
	_spawn_hd_trail_lantern(props_root, "R4TrailLamp_East", east_lamp_xz, true)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r4_east_sunstone_trailhead",
		"label": "Travel East -> Route 5: Sunstone Ridge",
		"pos_xz": east_sign_xz,
		"walk_xz": Vector2(37.5, 11.8),
		"ring_xz": east_sign_xz,
		"click_radius": 2.4,
		"target_zone": "route5_sunstone_ridge",
		"spawn_pos": Vector3(-37.5, 0.0, 12.5),
		"facing": "east",
	})

	# 3. Concept C Iconic Mossy Highland Warden Stone Cairns lining the trails, bridges & Shrine approach (100% on grass, NEVER on road!)
	var cairn_specs: Array = [
		[Vector2(-3.8, 22.5),  1.42, false],
		[Vector2(5.4,  22.8),  1.28, true],
		[Vector2(-12.2, 2.8),  1.48, false],
		[Vector2(-10.8, -8.8), 1.56, true],
		[Vector2(-25.2, -8.4), 1.44, false],
		[Vector2(7.2,  -16.8), 1.38, true],
		[Vector2(13.8,  10.2), 1.32, false],
	]
	for ci in range(cairn_specs.size()):
		var cs: Array = cairn_specs[ci]
		var safe_cairn := _ensure_r4_off_road(cs[0], 1.15)
		_spawn_r4_prop_sprite(props_root, "R4WayfarerCairn_%02d" % ci, "res://assets/sprites/prop-stone-cairn.png", safe_cairn, float(cs[1]), bool(cs[2]), 0.45, -0.06)

	# Trail lanterns framing the fork corner & Shrine plaza (tucked cleanly into grassy corners shining onto the roads!)
	var fork_lamp_xz := _ensure_r4_off_road(Vector2(2.2, 14.2), 1.15)
	var shrine_lamp_xz := _ensure_r4_off_road(Vector2(-13.2, -12.6), 1.10)
	_spawn_hd_trail_lantern(props_root, "R4TrailLamp_Fork", fork_lamp_xz, true)
	_spawn_hd_trail_lantern(props_root, "R4TrailLamp_Shrine", shrine_lamp_xz, false)

func _spawn_r4_syndicate_research_camp() -> void:
	# Concept C East Cliff Terrace — Dark Charcoal Syndicate Research Camp!
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. One central Campfire tucked neatly on the east camp clearing (clear of the direct walk-up path to Scouts Vane & Nyx!)
	_spawn_campfire_instance("r4_syndicate_fire_a", Vector2(22.8, 3.8), "birch_logs", true)

	# 2. Three Dark Charcoal Syndicate Field Tents framing the camp — ALL completely OFF the Upper Bridge road, with trodden dirt paths leading right into every cargo opening!
	_spawn_r4_prop_sprite(props_root, "R4SyndicateTent_North", "res://assets/sprites/prop-syndicate-tent.png", Vector2(21.6, -1.2), 3.70, false, 1.55, -0.10)
	_spawn_r4_prop_sprite(props_root, "R4SyndicateTent_East",  "res://assets/sprites/prop-syndicate-tent.png", Vector2(26.2,  1.6), 3.55, false, 1.50, -0.10)
	var south_tent := _spawn_r4_prop_sprite(props_root, "R4SyndicateTent_South", "res://assets/sprites/prop-syndicate-tent.png", Vector2(24.8,  7.6), 3.35, false, 1.40, -0.10)
	if south_tent != null:
		var st_sp := south_tent.get_node_or_null("Sprite") as Sprite3D
		if st_sp != null:
			st_sp.rotation_degrees = Vector3(-18.0, 20.0, 0.0)

	# 3. Three Wind-Animated Crimson Syndicate Banners bearing Commander Vex's Sigil (clear of NW Upper Bridge road!)
	_spawn_r4_wind_banner(props_root, "R4SyndicateBanner_W", Vector2(14.8,  2.6), 3.10, false, 0.0)
	_spawn_r4_wind_banner(props_root, "R4SyndicateBanner_N", Vector2(24.2, -1.0), 3.25, true,  2.1)
	_spawn_r4_wind_banner(props_root, "R4SyndicateBanner_E", Vector2(28.2,  5.4), 3.05, false, 4.3)

	# 4. Firewood stack beside camp
	_spawn_r4_prop_sprite(props_root, "R4SyndicateWoodpile", "res://assets/sprites/prop-woodpile.png", Vector2(22.2, 9.2), 1.40, false, 0.68, -0.08)

	# 5. Interactive Syndicate Field Research Table & Open Field Ledger (Part 2 Story Hook!)
	var tbl_holder := _spawn_r4_prop_sprite(props_root, "R4SyndicateResearchTable", "res://assets/sprites/prop-syndicate-table.png", R4_LEDGER_TABLE_XZ, 1.72, false, 0.92, -0.06)
	if tbl_holder != null:
		_r4_ledger_ring = _create_quest_objective_ring(tbl_holder, 1.35)
		_r4_ledger_marker = Sprite3D.new()
		_r4_ledger_marker.name = "LedgerQuestMarker"
		_r4_ledger_marker.centered = true
		_r4_ledger_marker.pixel_size = 0.0096
		_r4_ledger_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_r4_ledger_marker.shaded = false
		_r4_ledger_marker.render_priority = 6
		_r4_ledger_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_r4_ledger_marker.position = Vector3(0.0, 2.55, -0.15)
		_r4_ledger_marker.visible = false
		tbl_holder.add_child(_r4_ledger_marker)

	_r4_ledger_inter = {
		"kind": "highland_ledger",
		"id": "r4_syndicate_ledger",
		"label": "Inspect Syndicate Field Ledger",
		"pos_xz": R4_LEDGER_TABLE_XZ,
		"walk_xz": R4_LEDGER_TABLE_XZ + Vector2(0.0, 1.65),
		"ring_xz": R4_LEDGER_TABLE_XZ,
		"click_radius": 1.85,
		"is_quest_objective": false,
	}
	player.interactables.append(_r4_ledger_inter)

func _spawn_r4_wind_banner(parent: Node3D, node_name: String, pos_xz: Vector2, world_h: float, flip_h: bool, phase_off: float) -> Node3D:
	var tex := GameState.load_crisp_tex("res://assets/sprites/prop-syndicate-banner.png")
	if tex == null:
		return null
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var world_w := world_h * aspect
	var qm := QuadMesh.new()
	qm.size = Vector2(world_w, world_h)
	qm.subdivide_width = 16
	qm.subdivide_depth = 20

	var sh := load("res://shaders/banner_wind.gdshader") as Shader
	var smat := ShaderMaterial.new()
	smat.shader = sh
	smat.set_shader_parameter("banner_tex", tex)
	smat.set_shader_parameter("tint_color", Color(1.0, 0.97, 0.92, 1.0))
	smat.set_shader_parameter("wind_speed", 3.1)
	smat.set_shader_parameter("wind_strength", 0.16)
	smat.set_shader_parameter("phase_offset", phase_off)
	smat.set_shader_parameter("flip_x", 1.0 if flip_h else 0.0)

	var mi := MeshInstance3D.new()
	mi.name = "BannerCloth"
	mi.mesh = qm
	mi.material_override = smat
	mi.position = Vector3(0.0, world_h * 0.5 - 0.06, 0.0)
	mi.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(mi)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.95, 0.55)
		ao.mesh = pm
		var amat := StandardMaterial3D.new()
		amat.albedo_texture = ao_tex
		amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		amat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		amat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = amat
		ao.position = Vector3(0.0, 0.025, 0.0)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.35
	cyl.height = 2.6
	cs.shape = cyl
	cs.position = Vector3(0.0, 1.3, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	return holder

func _spawn_r4_ancient_shrine_terrace() -> void:
	# Concept C West Bluff Terrace — Ancient Ivy-Draped Highland Ley-Shrine!
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	var sh_holder := _spawn_r4_prop_sprite(props_root, "R4AncientHighlandShrine", "res://assets/sprites/prop-highland-shrine.png", R4_SHRINE_CENTER, 7.6, false, 2.65, -0.14)
	if sh_holder != null:
		# Physical Carved Ancient Solara Waystone Relic Cradle resting directly atop the central stone altar table!
		_r4_waystone_dormant_tex = GameState.load_crisp_tex("res://assets/sprites/prop-waystone-dormant.png")
		_r4_waystone_awakened_tex = GameState.load_crisp_tex("res://assets/sprites/prop-waystone-awakened.png")
		if _r4_waystone_dormant_tex != null:
			_r4_waystone_sprite = Sprite3D.new()
			_r4_waystone_sprite.name = "SolaraWaystonePedestal"
			var is_awakened := bool(GameState.flags.get("waystone_highlands_awakened", false)) or GameState.get_highland_shrine_stage() >= 3
			var init_wtex: Texture2D = _r4_waystone_awakened_tex if (is_awakened and _r4_waystone_awakened_tex != null) else _r4_waystone_dormant_tex
			_r4_waystone_sprite.texture = init_wtex
			_r4_waystone_sprite.centered = false
			_r4_waystone_sprite.pixel_size = (1.42 if is_awakened else 1.22) / maxf(1.0, float(init_wtex.get_height()))
			_r4_waystone_sprite.offset = Vector2(-float(init_wtex.get_width()) * 0.5, 0.0)
			_r4_waystone_sprite.position = Vector3(0.0, _r4_waystone_base_y, -0.62)
			_r4_waystone_sprite.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			_r4_waystone_sprite.shaded = false if is_awakened else true
			_r4_waystone_sprite.double_sided = true
			_r4_waystone_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			_r4_waystone_sprite.alpha_scissor_threshold = 0.28
			_r4_waystone_sprite.render_priority = 2
			_r4_waystone_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			_r4_waystone_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
			_r4_waystone_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sh_holder.add_child(_r4_waystone_sprite)

		# Softly pulsing cyan ley-crystal aura glowing from the shrine's steps & Waystone pedestal!
		_r4_shrine_light = OmniLight3D.new()
		_r4_shrine_light.light_color = Color(0.32, 0.92, 0.96)
		_r4_shrine_light.light_energy = 1.65
		_r4_shrine_light.omni_range = 10.5
		_r4_shrine_light.omni_attenuation = 1.45
		_r4_shrine_light.position = Vector3(0.0, 3.1, 1.2)
		sh_holder.add_child(_r4_shrine_light)

		var ped_anchor := Node3D.new()
		ped_anchor.name = "ShrinePedestalAnchor"
		ped_anchor.position = Vector3(0.0, 0.0, 3.1)
		sh_holder.add_child(ped_anchor)

		_r4_shrine_ring = _create_quest_objective_ring(ped_anchor, 1.65)
		_r4_shrine_marker = Sprite3D.new()
		_r4_shrine_marker.name = "ShrineQuestMarker"
		_r4_shrine_marker.centered = true
		_r4_shrine_marker.pixel_size = 0.0102
		_r4_shrine_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_r4_shrine_marker.shaded = false
		_r4_shrine_marker.render_priority = 6
		_r4_shrine_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_r4_shrine_marker.position = Vector3(0.0, 4.4, -0.15)
		_r4_shrine_marker.visible = false
		ped_anchor.add_child(_r4_shrine_marker)

	_r4_shrine_inter = {
		"kind": "highland_shrine",
		"id": "r4_ancient_shrine_pedestal",
		"label": "Inspect Ancient Solara Waystone Shrine",
		"pos_xz": R4_SHRINE_PEDESTAL_XZ,
		"walk_xz": R4_SHRINE_PEDESTAL_XZ + Vector2(0.0, 1.45),
		"ring_xz": R4_SHRINE_PEDESTAL_XZ,
		"glint_pos": Vector3(R4_SHRINE_CENTER.x, _sample_ground_y(R4_SHRINE_CENTER.x, R4_SHRINE_CENTER.y) + 3.55, R4_SHRINE_CENTER.y - 0.35),
		"click_radius": 2.45,
		"is_quest_objective": false,
	}
	player.interactables.append(_r4_shrine_inter)

func _create_quest_objective_ring(parent: Node3D, radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = radius * 0.84
	tor.outer_radius = radius
	tor.rings = 24
	tor.ring_segments = 8
	mi.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.88, 0.30, 0.88)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.82, 0.22)
	mat.emission_energy_multiplier = 1.65
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(0.0, 0.08, 0.0)
	mi.scale = Vector3(1.0, 0.16, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	return mi

# ==============================================================================
# 4. PART 1 STORY (RANGER MINA & SYNDICATE SCOUTS) + PART 2 STORY (LEDGER & SHRINE)
# ==============================================================================
func _spawn_r4_story_characters() -> void:
	var npc_root := get_node_or_null("VillageNPCs")
	if npc_root == null:
		npc_root = Node3D.new()
		npc_root.name = "VillageNPCs"
		add_child(npc_root)

	# 1. Ranger Mina (present at the East Syndicate Camp during mina_pass_stage == 2!)
	var mina_tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-camp-mina.png")
	var mina_walk := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-camp-mina.png")
	var m_holder := Node3D.new()
	m_holder.name = "camp_cook_mina"
	m_holder.position = Vector3(R4_MINA_AMBUSH_XZ.x, _sample_ground_y(R4_MINA_AMBUSH_XZ.x, R4_MINA_AMBUSH_XZ.y), R4_MINA_AMBUSH_XZ.y)
	npc_root.add_child(m_holder)

	var msp := Sprite3D.new()
	if mina_tex != null:
		msp.texture = mina_tex
		msp.pixel_size = 2.22 / maxf(1.0, float(mina_tex.get_height()))
		msp.centered = false
		msp.offset = Vector2(-float(mina_tex.get_width()) * 0.5, 0.0)
	msp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	msp.position = Vector3(0.0, -0.04, 0.0)
	msp.shaded = true
	msp.double_sided = true
	msp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	msp.alpha_scissor_threshold = 0.45
	msp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	msp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	msp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mcmat := ShaderMaterial.new()
	mcmat.shader = CrispCharShader
	mcmat.set_shader_parameter("sprite_tex", mina_tex)
	mcmat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.89))
	msp.material_override = mcmat
	m_holder.add_child(msp)

	var mao := MeshInstance3D.new()
	var mpm := PlaneMesh.new()
	mpm.size = Vector2(0.95, 0.56)
	mao.mesh = mpm
	var msmat := StandardMaterial3D.new()
	msmat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	msmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	msmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	msmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	msmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mao.material_override = msmat
	mao.position = Vector3(0.0, 0.025, 0.0)
	mao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m_holder.add_child(mao)

	_r4_mina_holder = m_holder
	var mina_inter := {
		"kind": "npc",
		"id": "camp_cook_mina",
		"label": "Talk to Ranger Mina",
		"pos_xz": R4_MINA_AMBUSH_XZ,
		"pos_y": m_holder.position.y,
		"walk_xz": R4_MINA_AMBUSH_XZ + Vector2(0.0, 1.60),
		"ring_xz": R4_MINA_AMBUSH_XZ,
		"click_radius": 1.75,
		"has_4dir": true,
		"is_npc": true,
		"npc_data": {
			"id": "camp_cook_mina",
			"name": "Ranger Mina",
			"portrait": "res://assets/sprites/npc_hd2d/npc-camp-mina.png",
			"lines": ["Watch yourself — those Syndicate scouts are dangerous!"],
		},
	}
	_r4_mina_agent = {
		"id": "camp_cook_mina",
		"node": m_holder,
		"sprite": msp,
		"mat": mcmat,
		"home": R4_MINA_AMBUSH_XZ,
		"height": 2.22,
		"base_height": 2.22,
		"base_tint": Color(1.0, 0.96, 0.89, 1.0),
		"stationary": true,
		"routine": "",
		"waypoints": [],
		"wp_idx": 0,
		"wait_timer": 0.0,
		"move_speed": 2.15,
		"has_4dir": true,
		"walk_tex": mina_walk,
		"walk_side_6f": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-camp-mina-side-6f.png"),
		"walk_up_6f": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-camp-mina-up-6f.png"),
		"walk_diag_tex": _load_npc_diag_walk_tex("res://assets/sprites/npc_hd2d/walk-camp-mina.png"),
		"idle_tex": mina_tex,
		"interactable": mina_inter,
		"state": "idle",
		"timer": 0.0,
		"target": R4_MINA_AMBUSH_XZ,
		"walk_phase": 0.0,
		"dir4": "up",
		"dir8": "up",
		"phase": 1.2,
		"highlight_timer": 0.0,
	}
	_npc_agents.append(_r4_mina_agent)

	# 2. Cloaked Syndicate Scouts Vane & Nyx (proportionate human scale + living breathing & cloak-wind idle shader!)
	_r4_scouts.clear()
	var scout_tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-syndicate-scout.png")
	var scout_idle_sh := load("res://shaders/scout_idle_wind.gdshader") as Shader
	if scout_tex != null:
		var specs := [
			{"id": "syndicate_scout_vane", "name": "Syndicate Scout Vane", "xz": R4_SCOUT_A_XZ, "flip": false, "phase": 0.0},
			{"id": "syndicate_scout_nyx",  "name": "Syndicate Scout Nyx",  "xz": R4_SCOUT_B_XZ, "flip": true,  "phase": 2.35},
		]
		var s_aspect := float(scout_tex.get_width()) / maxf(1.0, float(scout_tex.get_height()))
		var s_world_h := 1.90 # Proportionate to Hero & Ranger Mina (~1.88m visual height!)
		var s_world_w := s_world_h * s_aspect
		for sc in specs:
			var sxz: Vector2 = sc["xz"]
			var sh := Node3D.new()
			sh.name = str(sc["id"])
			sh.position = Vector3(sxz.x, _sample_ground_y(sxz.x, sxz.y), sxz.y)
			npc_root.add_child(sh)

			# Living idle mesh with subtle breathing + dark cloak blowing gently in the Highland wind!
			var idle_qm := QuadMesh.new()
			idle_qm.size = Vector2(s_world_w, s_world_h)
			idle_qm.subdivide_width = 16
			idle_qm.subdivide_depth = 20
			var idle_mat := ShaderMaterial.new()
			idle_mat.shader = scout_idle_sh
			idle_mat.set_shader_parameter("sprite_tex", scout_tex)
			idle_mat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.89))
			idle_mat.set_shader_parameter("phase_offset", float(sc["phase"]))
			idle_mat.set_shader_parameter("flip_x", 1.0 if bool(sc["flip"]) else 0.0)
			var idle_mi := MeshInstance3D.new()
			idle_mi.name = "ScoutIdleCloth"
			idle_mi.mesh = idle_qm
			idle_mi.material_override = idle_mat
			idle_mi.position = Vector3(0.0, s_world_h * 0.5 - 0.04, 0.0)
			idle_mi.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			idle_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			sh.add_child(idle_mi)

			# 6-frame back-view running Sprite3D (hidden while idle; shown when turning around & sprinting across the bridge!)
			var ssp := Sprite3D.new()
			ssp.texture = scout_tex
			ssp.pixel_size = s_world_h / maxf(1.0, float(scout_tex.get_height()))
			ssp.centered = false
			ssp.offset = Vector2(-float(scout_tex.get_width()) * 0.5, 0.0)
			ssp.flip_h = bool(sc["flip"])
			ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			ssp.position = Vector3(0.0, -0.04, 0.0)
			ssp.shaded = true
			ssp.double_sided = true
			ssp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			ssp.alpha_scissor_threshold = 0.52
			ssp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			ssp.modulate = Color(1.0, 0.96, 0.89, 1.0)
			ssp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			ssp.visible = false
			sh.add_child(ssp)

			var sao := MeshInstance3D.new()
			var spm := PlaneMesh.new()
			spm.size = Vector2(0.86, 0.50)
			sao.mesh = spm
			var ssmat := StandardMaterial3D.new()
			ssmat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
			ssmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ssmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ssmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			ssmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			sao.material_override = ssmat
			sao.position = Vector3(0.0, 0.025, 0.0)
			sao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sh.add_child(sao)

			var sinter := {
				"kind": "npc",
				"id": str(sc["id"]),
				"label": "Confront %s" % str(sc["name"]),
				"pos_xz": sxz,
				"pos_y": sh.position.y,
				"walk_xz": sxz + Vector2(0.0, 2.3),
				"ring_xz": sxz,
				"click_radius": 1.85,
				"has_4dir": false,
				"is_npc": true,
				"npc_data": {
					"id": str(sc["id"]),
					"name": str(sc["name"]),
					"portrait": "res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
					"lines": ["Stand back — the Verdant Highlands are under Syndicate lockdown!"],
				},
			}
			_r4_scouts.append({
				"id": str(sc["id"]),
				"node": sh,
				"idle_mesh": idle_mi,
				"sprite": ssp,
				"xz": sxz,
				"flip": bool(sc["flip"]),
				"inter": sinter,
				"idle_tex": scout_tex,
				"walk_up_6f": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-syndicate-scout-up-6f.png"),
				"retreat_path": [],
				"retreat_wp": 0,
				"retreat_phase": 0.0,
				"retreat_done": false,
			})

	_sync_r4_story_state()
	if not GameState.state_changed.is_connected(_sync_r4_story_state):
		GameState.state_changed.connect(_sync_r4_story_state)

func _sync_r4_story_state() -> void:
	if not is_inside_tree():
		return
	var mp := GameState.get_mina_pass_stage()
	var hs := int(GameState.flags.get("highland_shrine_stage", 0))
	var scouts_fled := bool(GameState.flags.get("r4_scouts_fled", false))
	var ambush_active := (mp == 2)
	var scouts_present := (mp == 2 and not scouts_fled)

	# 1. Ranger Mina & Cloaked Syndicate Scouts visibility at the East Camp!
	if _r4_mina_holder != null and is_instance_valid(_r4_mina_holder):
		if ambush_active:
			_r4_mina_holder.visible = true
			if str(_r4_mina_agent.get("routine", "")) != "scripted_walk":
				_r4_mina_holder.position = Vector3(R4_MINA_AMBUSH_XZ.x, _sample_ground_y(R4_MINA_AMBUSH_XZ.x, R4_MINA_AMBUSH_XZ.y), R4_MINA_AMBUSH_XZ.y)
				if not _r4_ambush_running and not scouts_fled:
					_set_npc_walk_frame(_r4_mina_agent, "up_right", 1)
			if player != null and not player.interactables.has(_r4_mina_agent["interactable"]):
				player.interactables.append(_r4_mina_agent["interactable"])
		else:
			if not _r4_ambush_running and not _r4_mina_desk_beat_active and str(_r4_mina_agent.get("routine", "")) != "scripted_walk":
				_r4_mina_holder.visible = false
			if player != null and player.interactables.has(_r4_mina_agent["interactable"]):
				player.interactables.erase(_r4_mina_agent["interactable"])

		if _r4_mina_marker == null and ambush_active:
			var mk_tex := GameState.get_quest_marker_texture("gold_exclaim")
			if mk_tex != null:
				_r4_mina_marker = Sprite3D.new()
				_r4_mina_marker.name = "R4MinaQuestMarker"
				_r4_mina_marker.texture = mk_tex
				_r4_mina_marker.centered = true
				_r4_mina_marker.pixel_size = 0.0096
				_r4_mina_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				_r4_mina_marker.shaded = false
				_r4_mina_marker.render_priority = 6
				_r4_mina_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_r4_mina_marker.position = Vector3(0.0, _r4_mina_marker_base_y, -0.18)
				_r4_mina_holder.add_child(_r4_mina_marker)
		if _r4_mina_marker != null and is_instance_valid(_r4_mina_marker):
			_r4_mina_marker.visible = ambush_active and not _r4_ambush_running

	for sc in _r4_scouts:
		var hn: Node3D = sc["node"]
		var im: MeshInstance3D = sc.get("idle_mesh", null)
		var ssp: Sprite3D = sc["sprite"]
		var sinter: Dictionary = sc["inter"]
		if hn != null and is_instance_valid(hn):
			if scouts_present and not _r4_scout_retreat_active:
				var sxz: Vector2 = sc["xz"]
				hn.position = Vector3(sxz.x, _sample_ground_y(sxz.x, sxz.y), sxz.y)
				if im != null and is_instance_valid(im):
					im.visible = true
				if ssp != null and is_instance_valid(ssp):
					ssp.visible = false
			if not _r4_scout_retreat_active:
				hn.visible = scouts_present
		if player != null:
			var has_it: bool = player.interactables.has(sinter)
			if scouts_present and not has_it:
				player.interactables.append(sinter)
			elif not scouts_present and has_it:
				player.interactables.erase(sinter)

	# 2. Part 2 Objective 1: Syndicate Field Ledger glows & shows gold '!' right after defeating the scouts (mp >= 3, hs == 0)!
	var ledger_active := (mp >= 3 and hs == 0)
	_r4_ledger_inter["is_quest_objective"] = ledger_active
	if _r4_ledger_ring != null and is_instance_valid(_r4_ledger_ring):
		_r4_ledger_ring.visible = ledger_active
	if _r4_ledger_marker != null and is_instance_valid(_r4_ledger_marker):
		if ledger_active and _r4_ledger_marker.texture == null:
			_r4_ledger_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_r4_ledger_marker.visible = ledger_active

	# 3. Part 2 Objective 2: Ancient Solara Waystone Pedestal glows & shows gold '!' once Aldric sends you back (hs == 2)!
	var shrine_active := (hs == 2)
	var shrine_awakened := bool(GameState.flags.get("waystone_highlands_awakened", false)) or hs >= 3
	_r4_shrine_inter["is_quest_objective"] = shrine_active
	_r4_shrine_inter["label"] = "Commune at Solara Waystone Shrine (Heal & Fast-Travel)" if shrine_awakened else "Inspect Ancient Solara Waystone Shrine"
	if _r4_shrine_ring != null and is_instance_valid(_r4_shrine_ring):
		_r4_shrine_ring.visible = shrine_active
	if _r4_shrine_marker != null and is_instance_valid(_r4_shrine_marker):
		if shrine_active and _r4_shrine_marker.texture == null:
			_r4_shrine_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_r4_shrine_marker.visible = shrine_active
	if _r4_waystone_sprite != null and is_instance_valid(_r4_waystone_sprite):
		var target_wtex: Texture2D = _r4_waystone_awakened_tex if (shrine_awakened and _r4_waystone_awakened_tex != null) else _r4_waystone_dormant_tex
		if target_wtex != null and _r4_waystone_sprite.texture != target_wtex:
			_r4_waystone_sprite.texture = target_wtex
			_r4_waystone_sprite.pixel_size = (1.42 if shrine_awakened else 1.22) / maxf(1.0, float(target_wtex.get_height()))
			_r4_waystone_sprite.offset = Vector2(-float(target_wtex.get_width()) * 0.5, 0.0)
			_r4_waystone_sprite.shaded = not shrine_awakened

func _trigger_northern_pass_ambush() -> void:
	if _r4_ambush_running or GameState.get_mina_pass_stage() != 2:
		return
	if bool(GameState.flags.get("r4_scouts_fled", false)):
		_trigger_mina_post_ambush_talk()
		return
	_r4_ambush_running = true
	if _r4_mina_marker != null and is_instance_valid(_r4_mina_marker):
		_r4_mina_marker.visible = false
	if player != null and is_instance_valid(player):
		player.reset_navigation()
		player.input_locked = true
		player.face_toward_xz(R4_MINA_AMBUSH_XZ)
	if not _r4_mina_agent.is_empty() and _r4_mina_holder != null and is_instance_valid(_r4_mina_holder) and player != null:
		_r4_mina_agent["lock_facing"] = true
		_set_npc_idle_facing(_r4_mina_agent, player.global_position.x - _r4_mina_holder.position.x, player.global_position.z - _r4_mina_holder.position.z)

	hud.open_dialogue(
		"Ranger Mina",
		[
			"%s! Thank goodness you made it across the pass — I tracked them straight to this research camp overlooking the turquoise springs!" % GameState.player_name,
			"Before I could slip back to report, two of them spotted me and knocked my whole team of Wildkin out cold! They're mapping that ancient stone shrine across the upper bridge — please, stop them before they seal the Highlands!"
		],
		"res://assets/sprites/npc_hd2d/npc-camp-mina.png",
		[],
		func():
			# Walk hero naturally across the open camp dirt straight up in front of Scouts Vane & Nyx (100% clear of campfire!)
			_start_r4_hero_walk_to(Vector2(20.4, 3.7), func():
				if player != null and is_instance_valid(player):
					player.face_toward_xz((R4_SCOUT_A_XZ + R4_SCOUT_B_XZ) * 0.5)
				# Turn Ranger Mina all the way NE (3/4 back-right) toward you & the Syndicate scouts so she watches the battle unfold!
				if not _r4_mina_agent.is_empty() and _r4_mina_holder != null and is_instance_valid(_r4_mina_holder):
					var action_xz := (R4_SCOUT_A_XZ + R4_SCOUT_B_XZ + Vector2(20.4, 3.7)) / 3.0
					_set_npc_idle_facing(_r4_mina_agent, action_xz.x - _r4_mina_holder.position.x, action_xz.y - _r4_mina_holder.position.z)
				hud.open_dialogue(
					"Syndicate Scout Vane",
					[
						"Heh — another Meadowborn coming to try and run us off? Your ranger friend here already found out how that ends. Commander Vex ordered this camp sealed until we finish charting that ancient shrine across the springs.",
						"Nyx, flank 'em — both of us at once! Let's see how long your Wildkin last in a double battle!"
					],
					"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
					[],
					func():
						# Two distinct early-route non-starter Wildkin: Front = Ringkit Lv.5 (auto-targeted), Back = Sootpip Lv.6!
						var scout_team := [
							{"species_id": "ringkit", "level": 5, "owner_name": "Scout Vane"},
							{"species_id": "sootpip", "level": 6, "owner_name": "Scout Nyx"},
						]
						hud.start_double_trainer_battle("Scouts Vane & Nyx", scout_team, 180, func(won: bool):
							if won:
								_finish_r4_ambush_victory()
							else:
								_r4_ambush_running = false
								_r4_ambush_prox_cd = 6.0
								if player != null and is_instance_valid(player):
									player.input_locked = false
								if not _r4_mina_agent.is_empty():
									_r4_mina_agent["lock_facing"] = false
									_r4_mina_agent["dir4"] = "up_right"
									_r4_mina_agent["dir8"] = "up_right"
									_set_npc_walk_frame(_r4_mina_agent, "up_right", 1)
								hud.show_toast("Both Syndicate scouts held the East Camp! Train up or catch another Wildkin and try again when ready.")
						)
				)
			)
	)

func _start_r4_hero_walk_to(target_xz: Vector2, on_done: Callable) -> void:
	_r4_hero_walk_active = true
	_r4_hero_walk_target = target_xz
	_r4_hero_walk_on_done = on_done
	if player != null and is_instance_valid(player):
		player.input_locked = true

func _start_r4_scouts_bridge_retreat(on_done: Callable) -> void:
	_r4_scout_retreat_active = true
	_r4_scout_retreat_on_done = on_done
	_r4_scout_retreat_dust_t = 0.0
	var paths: Array = [
		# Scout Vane: turns around & runs briskly NW straight across the arched Upper Timber Bridge and out of sight!
		[
			Vector2(15.6, -2.0),
			Vector2(11.7, -5.8),
			Vector2(8.0, -10.5),
			Vector2(4.3, -15.2),
			Vector2(0.8, -22.5),
			Vector2(-0.2, -28.0),
		],
		# Scout Nyx: turns around right beside Vane & sprints across the Upper Timber Bridge right behind him!
		[
			Vector2(17.8, -1.6),
			Vector2(12.4, -5.2),
			Vector2(8.6, -10.0),
			Vector2(4.9, -14.8),
			Vector2(1.6, -22.0),
			Vector2(0.8, -28.0),
		],
	]
	for i in range(_r4_scouts.size()):
		var sc: Dictionary = _r4_scouts[i]
		var im: MeshInstance3D = sc.get("idle_mesh", null)
		if im != null and is_instance_valid(im):
			im.visible = false
		var ssp: Sprite3D = sc["sprite"]
		var wtex: Texture2D = sc.get("walk_up_6f", null)
		if ssp != null and is_instance_valid(ssp) and wtex != null:
			ssp.visible = true
			ssp.texture = wtex
			ssp.hframes = 6
			ssp.vframes = 1
			ssp.frame = (i * 3) % 6
			ssp.flip_h = false
			ssp.pixel_size = 2.04 / maxf(1.0, float(wtex.get_height()))
			ssp.offset = Vector2(-float(wtex.get_width()) / 12.0, 0.0)
			ssp.modulate = Color(1.0, 0.96, 0.89, 1.0)
		sc["retreat_path"] = paths[mini(i, paths.size() - 1)]
		sc["retreat_wp"] = 0
		sc["retreat_phase"] = float(i) * 2.5
		sc["retreat_done"] = false

func _finish_r4_ambush_victory() -> void:
	# Keep player standing right in front of Vane & Nyx with input locked until BOTH scouts run completely off-screen!
	if player != null and is_instance_valid(player):
		player.input_locked = true
		player.face_toward_xz((R4_SCOUT_A_XZ + R4_SCOUT_B_XZ) * 0.5)
	hud.open_dialogue(
		"Syndicate Scout Vane",
		[
			"Tch... a Meadowborn?! Beat BOTH of our Wildkin?! Grab the survey charts and pull back across the upper bridge — warn the Deep Highlands watchpost that the Guild found the shrine!"
		],
		"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
		[],
		func():
			# Turn both Syndicate Scouts around and run briskly over the Upper Timber Bridge completely off-screen while hero stays locked!
			_start_r4_scouts_bridge_retreat(func():
				GameState.flags["r4_scouts_fled"] = true
				GameState.save_game()
				GameState.state_changed.emit()
				_r4_ambush_running = false
				if not _r4_mina_agent.is_empty():
					_r4_mina_agent["lock_facing"] = false
				_sync_r4_story_state()
				if player != null and is_instance_valid(player):
					player.input_locked = false
				hud.show_toast("Scouts Vane & Nyx fled across the upper bridge! Go talk to Ranger Mina.")
			)
	)

func _start_r4_mina_south_departure() -> void:
	if not is_inside_tree() or _r4_mina_agent.is_empty() or _r4_mina_holder == null or not is_instance_valid(_r4_mina_holder):
		_r4_mina_desk_beat_active = false
		return
	_r4_mina_holder.visible = true
	_r4_mina_agent["lock_facing"] = false
	_r4_mina_agent["stationary"] = false
	_r4_mina_agent["routine"] = "scripted_walk"
	_r4_mina_agent["walk_phase"] = 0.0
	_r4_mina_agent["scripted_path"] = [
		Vector2(18.6, 9.6),
		Vector2(14.0, 12.2),
		Vector2(4.0, 18.5),
		Vector2(0.0, 26.0),
		Vector2(0.0, 41.0),
	]
	_r4_mina_agent["scripted_wp_idx"] = 0
	_r4_mina_agent["scripted_speed"] = 2.25
	_r4_mina_agent["scripted_restore_routine"] = ""
	_r4_mina_agent["scripted_on_done"] = func():
		_r4_mina_desk_beat_active = false
		if _r4_mina_holder != null and is_instance_valid(_r4_mina_holder):
			_r4_mina_holder.visible = false

func _schedule_r4_mina_desk_pause_then_leave() -> void:
	var tw := get_tree().create_timer(1.05)
	tw.timeout.connect(func():
		if is_inside_tree():
			_start_r4_mina_south_departure()
	)

func _trigger_mina_post_ambush_talk() -> void:
	if _r4_ambush_running:
		return
	_r4_ambush_running = true
	_r4_mina_desk_beat_active = true
	_r4_mina_at_desk = false
	_r4_mina_depart_after_desk = false
	if _r4_mina_marker != null and is_instance_valid(_r4_mina_marker):
		_r4_mina_marker.visible = false
	if player != null and is_instance_valid(player):
		player.reset_navigation()
		player.input_locked = true
	if not _r4_mina_agent.is_empty() and _r4_mina_holder != null and is_instance_valid(_r4_mina_holder) and player != null:
		_r4_mina_holder.visible = true
		_r4_mina_agent["lock_facing"] = true
		_set_npc_idle_facing(_r4_mina_agent, player.global_position.x - _r4_mina_holder.position.x, player.global_position.z - _r4_mina_holder.position.z)
		player.face_toward_xz(Vector2(_r4_mina_holder.position.x, _r4_mina_holder.position.z))
	hud.open_dialogue(
		"Ranger Mina",
		[
			"Whoa — %s, that was unreal!! Everybody back in town always talks like Meadowborn ain't built for getting their hands dirty, and you just beat BOTH of those Syndicate scouts clean and sent 'em running across the upper bridge!" % GameState.player_name,
			"Seriously, huge props — I can't believe how smoothly you handled them after they wiped my whole squad. Take these 2 Herb Tonics and 3 Bond Crystals from my satchel, you earned every bit of 'em! I'm heading back south to patch up my Wildkin and tell Huntsman Dain everything I just saw."
		],
		"res://assets/sprites/npc_hd2d/npc-camp-mina.png",
		[],
		func():
			# As Mina spots the Field Ledger, she walks right over to the Syndicate desk while pointing it out!
			if not _r4_mina_agent.is_empty() and _r4_mina_holder != null and is_instance_valid(_r4_mina_holder):
				_r4_mina_holder.visible = true
				_r4_mina_agent["stationary"] = false
				_r4_mina_agent["routine"] = "scripted_walk"
				_r4_mina_agent["walk_phase"] = 0.0
				_r4_mina_agent["scripted_path"] = [
					Vector2(19.4, 7.6),
					Vector2(21.0, 7.2),
				]
				_r4_mina_agent["scripted_wp_idx"] = 0
				_r4_mina_agent["scripted_speed"] = 2.45
				_r4_mina_agent["scripted_restore_routine"] = ""
				_r4_mina_agent["scripted_on_done"] = func():
					_r4_mina_at_desk = true
					if not _r4_mina_agent.is_empty() and _r4_mina_holder != null and is_instance_valid(_r4_mina_holder):
						_r4_mina_agent["stationary"] = true
						_r4_mina_agent["lock_facing"] = true
						_set_npc_idle_facing(_r4_mina_agent, R4_LEDGER_TABLE_XZ.x - _r4_mina_holder.position.x, R4_LEDGER_TABLE_XZ.y - _r4_mina_holder.position.z)
					if _r4_ledger_ring != null and is_instance_valid(_r4_ledger_ring):
						_r4_ledger_ring.visible = true
					if _r4_ledger_marker != null and is_instance_valid(_r4_ledger_marker):
						if _r4_ledger_marker.texture == null:
							_r4_ledger_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
						_r4_ledger_marker.visible = true
					if _r4_mina_depart_after_desk:
						_r4_mina_depart_after_desk = false
						_schedule_r4_mina_desk_pause_then_leave()
			hud.open_dialogue(
				"Ranger Mina",
				[
					"Wait — look! In their hurry to bolt, they left their Field Ledger sitting open right here on the table! Give it a look before you head back — if there's anything useful in there, Guildmaster Aldric in Sunmeadow is definitely going to want to see it. I'll head south and let Huntsman Dain know!"
				],
				"res://assets/sprites/npc_hd2d/npc-camp-mina.png",
				[],
				func():
					_r4_ambush_running = false
					GameState.flags["mina_pass_stage"] = 3
					GameState.flags["r4_scouts_fled"] = false
					GameState.add_item("herb_tonic", 2)
					GameState.add_item("aether_prism", 3)
					GameState.save_game()
					GameState.state_changed.emit()
					_sync_r4_story_state()
					if player != null and is_instance_valid(player):
						player.input_locked = false
					hud.show_item_received("herb_tonic", 2, "Syndicate Camp Cleared! Received 2× Herb Tonic, 3× Bond Crystal & +180 Gold!")
					# Pause ~1 second standing at the desk looking at the ledger, then walk smoothly down the south trail toward Huntsman Dain!
					if _r4_mina_at_desk:
						_schedule_r4_mina_desk_pause_then_leave()
					else:
						_r4_mina_depart_after_desk = true
			)
	)

func _on_interact_highland_ledger() -> void:
	var mp := GameState.get_mina_pass_stage()
	var hs := int(GameState.flags.get("highland_shrine_stage", 0))
	if mp < 3:
		hud.open_dialogue("Syndicate Field Research Table", [
			"Cloaked Syndicate scouts are guarding this camp right now — better back up Ranger Mina first!"
		])
		return
	var on_ledger_close := Callable()
	if hs == 0:
		on_ledger_close = func():
			GameState.flags["highland_shrine_stage"] = 1
			GameState.save_game()
			GameState.state_changed.emit()
			AudioManager.item_received()
			hud.open_dialogue(
				GameState.player_name,
				[
					"Commander Vex's scouts were trying to break into that ancient stone shrine across the upper bridge — and they know a crystal matching its resonance is somewhere near Sunmeadow.",
					"I have to show Guildmaster Aldric this right away. Better head back south to Sunmeadow Guildhall."
				],
				"",
				[],
				func():
					hud.show_toast("Quest Updated: Return to Guildmaster Aldric in Sunmeadow Guildhall with the Field Ledger!")
			)
	# Open the actual handwritten aged-parchment Field Ledger right in the center of the screen!
	hud.open_book_reader("syndicate_field_ledger", 0, true, on_ledger_close)

func _on_interact_highland_shrine() -> void:
	var hs := int(GameState.flags.get("highland_shrine_stage", 0))
	var awakened := bool(GameState.flags.get("waystone_highlands_awakened", false)) or hs >= 3
	if hs < 2 and not awakened:
		hud.open_dialogue("Ancient Solara Waystone Shrine", [
			"An ancient moss-and-ivy-draped stone sanctuary overlooking the turquoise springs. Atop the central stone altar sits a carved limestone-and-bronze Waystone cradle holding a dormant milky crystal.",
			"Two empty hexagonal Rune Sockets flank its left and right sides — faint harmonics hum beneath the stonework as you step close, as if waiting for a matching crystal."
		])
		return
	if hs == 2 and not awakened:
		var has_w := bool(GameState.flags.get("has_west_keystone", false))
		var has_e := bool(GameState.flags.get("has_east_keystone", false))
		var sock_line := "Both hexagonal Rune Sockets on the flanks are carved with directional star-glyphs: the left points West toward Mossveil Hollow (%s), and the right points East toward Sunstone Ridge (%s)." % [
			"Keystone Ready" if has_w else "Empty Socket",
			"Keystone Ready" if has_e else "Empty Socket",
		]
		var cb_clues := func():
			hud.open_dialogue("Carved Solara Rune Sockets", [
				"LEFT SOCKET (Emerald-Cyan Glyph): Points straight West down the mossy trailhead toward Mossveil Hollow and its sunken woodland ruins.",
				"RIGHT SOCKET (Amber-Gold Glyph): Points straight East past the ridge camp toward Sunstone Ridge and its sunlit canyon monoliths."
			])
		hud.open_dialogue(
			"Ancient Solara Waystone Shrine",
			[
				"As you step onto the mossy plaza, the crystal your parents left behind hums in deep harmonic resonance with the dormant Waystone cradle atop the central altar!",
				sock_line,
				"Even with the ancient stone slumbering, a shimmering azure ward ripples across the columns — as though an ancient Shrine Guardian stands ready to test whoever dares awaken the Waystone."
			],
			"",
			[
				{
					"label": "Hold Your Crystal to the Waystone (Begin Guardian Trial)",
					"color": Color(0.16, 0.56, 0.62),
					"callback": Callable(self, "_begin_highland_guardian_trial"),
				},
				{
					"label": "Inspect West & East Rune Clues",
					"color": Color(0.36, 0.44, 0.30),
					"callback": cb_clues,
				},
				{
					"label": "Step Back for Now",
					"color": Color(0.38, 0.40, 0.46),
					"callback": func(): pass,
				},
			]
		)
		return

	# Awakened Permanent Solara Waystone Shrine — Healing + Cross-Region Fast-Travel + Vision Replay!
	var cb_heal := func():
		AudioManager.heal()
		GameState.heal_party_full()
		GameState.return_world_pos = player.global_position
		GameState.save_game()
		hud.show_toast("The Verdant Highlands Waystone hums warmly — your Wildkin team is fully restored and saved!")
	var ws_buttons: Array = [
		{
			"label": "Restore Wildkin Team (Waystone Blessing)",
			"color": Color(0.20, 0.52, 0.34),
			"callback": cb_heal,
		},
	]
	for ws_d: Dictionary in GameState.get_awakened_waystones():
		if str(ws_d["zone_id"]) == _get_zone_id():
			continue
		var wid: String = str(ws_d["id"])
		var wname: String = str(ws_d["name"])
		var cb_warp := func():
			AudioManager.capture_success()
			GameState.fast_travel_to_waystone(wid)
		ws_buttons.append({
			"label": "Fast-Travel -> %s" % wname,
			"color": Color(0.16, 0.50, 0.58),
			"callback": cb_warp,
		})
	ws_buttons.append({
		"label": "Commune with the Waystone Vision",
		"color": Color(0.46, 0.38, 0.22),
		"callback": Callable(self, "_show_highland_waystone_vision"),
	})
	hud.open_dialogue(
		"Verdant Highlands Solara Waystone",
		[
			"The awakened Solara Waystone levitates gently above the carved altar, bathing the mossy columns in steady turquoise-and-gold light.",
			"Its harmonic link hums cleanly across Solara — ready to restore your Wildkin or carry you instantly between awakened Waystones."
		],
		"",
		ws_buttons
	)

func _begin_highland_guardian_trial() -> void:
	AudioManager.capture_success()
	if _r4_shrine_light != null and is_instance_valid(_r4_shrine_light):
		var tw := create_tween()
		tw.tween_property(_r4_shrine_light, "light_energy", 5.2, 0.45)
		tw.tween_property(_r4_shrine_light, "light_energy", 2.4, 0.65)
	hud.open_dialogue(
		"Ancient Shrine Guardian — Runestag",
		[
			"A chime rings out across the entire crystal valley! Azure light pours from the dormant Waystone cradle, coalescing into an ancient moss-and-crystal-antlered guardian stag!",
			"Runestag lowers its luminous antlers across the steps — testing whether you carry the crystal to protect Solara, or to exploit it like Commander Vex!"
		],
		"res://assets/sprites/runestag.png",
		[],
		func():
			hud.start_trainer_battle("Highland Shrine Guardian", "runestag", 9, 250, func(won: bool):
				if won:
					_complete_highland_shrine_awakening()
				else:
					hud.show_toast("Runestag held the Waystone Shrine! Heal up and challenge the Shrine Guardian again when ready.")
			)
	)

func _complete_highland_shrine_awakening() -> void:
	AudioManager.capture_success()
	if _r4_shrine_light != null and is_instance_valid(_r4_shrine_light):
		var tw := create_tween()
		tw.tween_property(_r4_shrine_light, "light_energy", 6.5, 0.55)
		tw.tween_property(_r4_shrine_light, "light_energy", 2.8, 1.15)
	var ped_y := _sample_ground_y(R4_SHRINE_CENTER.x, R4_SHRINE_CENTER.y)
	for _k in range(24):
		_spawn_micro_particle(
			Vector3(R4_SHRINE_CENTER.x + randf_range(-1.6, 1.6), ped_y + randf_range(2.4, 4.2), R4_SHRINE_CENTER.y + randf_range(-1.0, 1.0)),
			Vector3(randf_range(-0.7, 0.7), randf_range(1.4, 3.0), randf_range(-0.7, 0.7)),
			Color(0.38, 0.96, 1.0, 0.95) if (_k % 2 == 0) else Color(1.0, 0.86, 0.42, 0.95),
			0.24, 1.55, -0.30
		)
	GameState.flags["highland_shrine_stage"] = 3
	GameState.flags["shrine_guardian_beaten"] = true
	GameState.flags["waystone_highlands_awakened"] = true
	GameState.add_item("fine_bond_crystal", 2)
	GameState.heal_party_full()
	GameState.save_game()
	GameState.state_changed.emit()
	_sync_r4_story_state()
	hud.open_dialogue(
		"Ancient Solara Waystone Awakened!",
		[
			"Runestag bows its glowing crystal antlers in solemn respect before dissolving back into warm turquoise-gold light! The Waystone crystal rises into the air above the carved cradle, locking the shrine's ward permanently against Syndicate siphons.",
			"A fleeting vision echoes through your family's crystal: three ancient beams of light converging beneath the northern peaks — Commander Vex isn't just hunting crystals for raw power, he's trying to force Solara's dormant Waystone network open all at once.",
			"For a heartbeat, the crystal in your hand pulses with a warm, familiar echo — as if someone close to your family once stood at a Waystone just like this one. Two radiant Fine Bond Crystals settle onto the altar steps, and the Verdant Highlands Waystone is now linked to Sunmeadow Village!"
		],
		"res://assets/sprites/runestag.png",
		[],
		func():
			hud.show_item_received("fine_bond_crystal", 2, "Verdant Highlands Waystone Awakened! Fast-Travel & Healing Unlocked + 2× Fine Bond Crystal!")
	)

func _show_highland_waystone_vision() -> void:
	hud.open_dialogue(
		"Echo of the Solara Waystone",
		[
			"Three luminous threads arc across an ancient map of Solara — linking the mossy ruins West in Mossveil Hollow, the sunlit canyon monoliths East on Sunstone Ridge, and a deeper fortress beyond the North Deep Highlands Pass.",
			"Whatever Commander Vex is assembling in the northern peaks, the ancient Waystones still remember the hands that once kept them safe..."
		]
	)

# ==============================================================================
# 5. HIGHLAND FORESTRY, CLIFF PERIMETER, FORAGING, MINING, FISHING, GRASS & WILDLIFE
# ==============================================================================
func _spawn_r4_highland_trees_and_cliffs() -> void:
	_timber_trees.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var stump_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")

	var tree_specs: Array = [
		# South Timberland Border Blend (Meadow Birch + Oaks + Highland Pines)
		["meadow_birch",  Vector2(-9.5, 34.5),   6.8, false],
		["meadow_birch",  Vector2(9.2,  35.0),   6.9, true],
		["sunmeadow_oak", Vector2(-18.5, 32.5),  7.6, false],
		["sunmeadow_oak", Vector2(18.0,  31.5),  7.7, true],
		["highland_pine", Vector2(-31.0, 32.0),  8.0, false],
		["highland_pine", Vector2(31.5,  30.5),  8.1, true],
		["meadow_birch",  Vector2(-10.5, 24.5),  6.7, true],
		["sunmeadow_oak", Vector2(11.5,  24.0),  7.5, false],

		# Turquoise Crystal Spring Banks (Lush Silver Willows Lv.45 + Oaks!)
		["silver_willow", Vector2(-28.5, 19.5),  7.5, false],
		["silver_willow", Vector2(-17.0, 17.5),  7.4, true],
		["silver_willow", Vector2(-15.5, 5.5),   7.3, false],
		["silver_willow", Vector2(0.5,   4.8),   7.2, true],
		["silver_willow", Vector2(15.5, -19.5),  7.5, false],
		["silver_willow", Vector2(28.5, -24.5),  7.6, true],

		# West Bluff & Shrine Canopy (Highland Pines & Oaks framing the Ancient Shrine!)
		["sunmeadow_oak", Vector2(-27.8, -8.5),  7.7, false],
		["highland_pine", Vector2(-29.5, -20.5), 8.2, true],
		["sunmeadow_oak", Vector2(-12.2, -23.5), 7.6, false],
		["highland_pine", Vector2(-36.5, -2.5),  8.1, false],
		["highland_pine", Vector2(-36.2, -29.5), 8.3, true],
		["sunmeadow_oak", Vector2(-22.5, -32.5), 7.8, false],

		# East Terrace & South-East Highland Woods (Highland Pines & Oaks framing the Syndicate Camp!)
		["highland_pine", Vector2(32.8,  15.5),  8.2, false],
		["sunmeadow_oak", Vector2(26.5,  19.5),  7.6, true],
		["highland_pine", Vector2(35.8,   4.0),  8.3, false],
		["highland_pine", Vector2(35.2, -10.5),  8.2, true],
		["sunmeadow_oak", Vector2(23.5, -29.5),  7.7, false],

		# Northern Highlands Approach
		["highland_pine", Vector2(-10.5, -33.5), 8.3, false],
		["highland_pine", Vector2(10.8,  -33.0), 8.2, true],
		["sunmeadow_oak", Vector2(-32.5, -36.5), 7.8, false],
		["highland_pine", Vector2(32.0,  -35.5), 8.4, true],
		["meadow_birch",  Vector2(-9.2,  -38.0), 6.8, true],
		["meadow_birch",  Vector2(9.4,   -38.2), 6.9, false],
	]

	var t_idx := 0
	for spec in tree_specs:
		var sp_id: String = str(spec[0])
		var pxz: Vector2 = _ensure_r4_off_road(spec[1], 1.6)
		if not _is_r4_clear_of_roads(pxz.x, pxz.y, 1.3):
			continue
		var holder := _spawn_extra_timber_tree(props_root, "R4_Timber_%02d" % t_idx, sp_id, pxz, float(spec[2]), bool(spec[3]))
		if holder != null:
			var spr := holder.get_node_or_null("Sprite") as Sprite3D
			if spr != null:
				_register_timber_tree_node("r4_tree_%02d" % t_idx, holder, spr, sp_id, stump_tex)
				t_idx += 1

	# Perimeter Layered Mossy Highland Cliffs (North & South) + Dense Highland Pine Forest Rim (West & East)!
	var rim_root := Node3D.new()
	rim_root.name = "PerimeterCliffRidges"
	add_child(rim_root)

	var ns_configs: Array = [
		{"is_north": true,  "z_abut": -41.25, "z_base": -40.7},
		{"is_north": false, "z_abut":  41.85, "z_base":  42.1},
	]
	for ncfg in ns_configs:
		var is_north: bool = bool(ncfg["is_north"])
		var z_abut: float = float(ncfg["z_abut"])
		var z_base: float = float(ncfg["z_base"])
		var xs: Array[float] = [-42.2, -31.8, -21.0, -9.8, 9.8, 21.0, 31.8, 42.2]
		if not is_north:
			xs = [-42.8, -32.4, -21.8, -11.0, 11.0, 21.8, 32.4, 42.8]
		for xi in range(xs.size()):
			var cx: float = xs[xi]
			var is_abut: bool = absf(cx) < 12.0
			var cz: float = z_abut if is_abut else (z_base + (0.45 if (xi % 2 == 0) else -0.35))
			var seg_h := 6.8 if is_north else 7.4
			var seg_n := _spawn_cliff_ridge_segment(rim_root, "R4Cliff_%s_%02d" % ["N" if is_north else "S", xi], Vector2(cx, cz), seg_h, (xi % 2 == 1), Color(0.98, 0.98, 0.94, 1.0))
			if not is_north and seg_n != null:
				seg_n.position.y += 0.65
		var back_xs: Array[float] = [-40.0, -27.0, -13.8, 13.8, 27.0, 40.0]
		var back_z := -46.8 if is_north else 39.8
		for bx in back_xs:
			var bn := _spawn_cliff_ridge_segment(rim_root, "R4CliffBack%s_%d" % ["N" if is_north else "S", int(bx + 50.0)], Vector2(bx, back_z), 7.5, (int(bx) % 2 == 0), Color(0.92, 0.95, 0.92, 1.0))
			if not is_north and bn != null:
				bn.position.y += 1.65

	var side_rng := RandomNumberGenerator.new()
	side_rng.seed = 94112
	var side_tree_texs: Array[String] = [
		"res://assets/sprites/prop-pine-25d.png",
		"res://assets/sprites/prop-oak-25d.png",
		"res://assets/sprites/prop-tree-birch-25d.png",
	]
	for side_sign: float in [-1.0, 1.0]:
		var sname: String = "W" if side_sign < 0.0 else "E"
		var z_cur := -38.5
		var si := 0
		while z_cur <= 38.5:
			# Leave clean open trailhead corridors for West Route (Mossveil Hollow, z ~ -11.5) & East Route (Sunstone Ridge, z ~ +12.5)!
			var in_side_gate_gap := (side_sign < 0.0 and absf(z_cur - (-11.5)) < 4.8) or (side_sign > 0.0 and absf(z_cur - 12.5) < 4.8)
			if not in_side_gate_gap:
				for layer_i in range(2):
					var sx := side_sign * (44.8 + float(layer_i) * 4.4 + side_rng.randf_range(-1.0, 1.1))
					var sz := z_cur + side_rng.randf_range(-1.3, 1.3)
					var t_path := side_tree_texs[(si + layer_i) % side_tree_texs.size()]
					var t_h := side_rng.randf_range(6.6, 8.4) + float(layer_i) * 0.7
					var tsp := _spawn_border_mirror_sprite(rim_root, "R4SideWood_%s_%02d_%d" % [sname, si, layer_i], t_path, Vector2(sx, sz), 0.0, t_h, side_rng.randf() < 0.5, Callable(self, "_sample_ground_y"), -0.14)
					if tsp != null:
						tsp.modulate = Color(0.84, 0.92, 0.86, 1.0) if layer_i == 0 else Color(0.68, 0.78, 0.74, 1.0)
				if si % 2 == 0:
					var bx := side_sign * (43.4 + side_rng.randf_range(-0.6, 0.8))
					var bz := z_cur + side_rng.randf_range(-1.0, 1.0)
					_spawn_border_mirror_sprite(rim_root, "R4SideRock_%s_%02d" % [sname, si], "res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(bx, bz), 0.0, side_rng.randf_range(1.8, 2.5), side_sign > 0.0, Callable(self, "_sample_ground_y"), -0.12)
			z_cur += 4.2
			si += 1

	# Distant Highland Horizon Backdrop beyond all 4 borders!
	_spawn_distant_horizon_woods(rim_root, {
		"seed": 88421,
		"inner_rect": Rect2(-46.5, -45.5, 93.0, 91.5),
		"outer_rect": Rect2(-74.0, -72.0, 148.0, 144.0),
		"clear_x_roads": [Vector2(0.0, 5.4)],
		"exclude_circles": [],
		"ground_fn": Callable(self, "_sample_ground_y"),
	})

func _spawn_r4_harvest_nodes() -> void:
	_harvest_nodes.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	var patch_specs: Array = [
		["silvermint_herb",  Vector2(-12.5, 16.5),  false],
		["silvermint_herb",  Vector2(4.5,   2.5),   true],
		["silvermint_herb",  Vector2(-24.0, 8.5),   false],
		["golden_lavender",  Vector2(-25.5, -4.5),  false],
		["golden_lavender",  Vector2(-10.5, -24.5), true],
		["golden_lavender",  Vector2(14.5,  20.5),  false],
		["glowcap_mushroom", Vector2(-31.0, -14.5), false],
		["glowcap_mushroom", Vector2(12.5,  -25.5), true],
		["glowcap_mushroom", Vector2(-6.5,  -30.5), false],
		["starberry_briar",  Vector2(-28.0, -27.5), false],
		["starberry_briar",  Vector2(28.5,  -15.5), true],
		["meadow_mushroom",  Vector2(-6.5,  28.5),  false],
		["sunberry_bush",    Vector2(8.5,   29.0),  true],
		["peach_tree",       Vector2(18.5,  25.5),  false],
	]
	var h_idx := 0
	for ps in patch_specs:
		var sp_id: String = str(ps[0])
		var is_t := ("tree" in sp_id)
		var pxz: Vector2 = _ensure_r4_clear_and_visible(ps[1], 1.85 if is_t else 1.35, is_t)
		if not _is_r4_clear_of_roads(pxz.x, pxz.y, 1.0):
			continue
		var spawned := _spawn_harvest_patch(props_root, "R4_Harvest_%02d" % h_idx, sp_id, pxz, bool(ps[2]))
		if not spawned.is_empty():
			_register_harvest_node("r4_harvest_%02d" % h_idx, spawned["holder"], spawned["sprite"], spawned["depleted"], sp_id, spawned["glow"])
			h_idx += 1

func _spawn_r4_mining_outcrops() -> void:
	_mining_spots.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	var rock_specs: Array = [
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(33.0,  -4.0),  3.8, false, 1.45],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(31.5,  22.0),  3.5, true,  1.35],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(-33.5, -24.0), 3.9, false, 1.50],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(18.5,  -33.5), 3.6, true,  1.40],
		["res://assets/sprites/prop-boulder.png",          Vector2(-29.5, 2.5),   1.85, false, 0.80],
		["res://assets/sprites/prop-boulder.png",          Vector2(27.5,  -9.5),  1.75, true,  0.75],
	]
	for ri in range(rock_specs.size()):
		var rs: Array = rock_specs[ri]
		var rpos: Vector2 = _ensure_r4_off_road(rs[1], 1.75)
		_spawn_r4_prop_sprite(props_root, "R4_CliffRock_%02d" % ri, str(rs[0]), rpos, float(rs[2]), bool(rs[3]), float(rs[4]))

	var spots: Array[Dictionary] = [
		{"id": "r4_ore_iron_0",   "pos_xz": Vector2(29.8,  18.5), "ores": [{"species": "iron_vein", "weight": 70}, {"species": "tin_vein", "weight": 30}]},
		{"id": "r4_ore_iron_1",   "pos_xz": Vector2(31.5,  -7.5), "ores": [{"species": "iron_vein", "weight": 65}, {"species": "silver_vein", "weight": 35}]},
		{"id": "r4_ore_silver_0", "pos_xz": Vector2(21.5, -31.5), "ores": [{"species": "silver_vein", "weight": 65}, {"species": "iron_vein", "weight": 35}]},
		{"id": "r4_ore_silver_1", "pos_xz": Vector2(-31.5, -21.5), "ores": [{"species": "silver_vein", "weight": 60}, {"species": "iron_vein", "weight": 40}]},
		{"id": "r4_ore_mixed_0",  "pos_xz": Vector2(-31.0,  6.5), "ores": [{"species": "iron_vein", "weight": 55}, {"species": "copper_vein", "weight": 25}, {"species": "silver_vein", "weight": 20}]},
		{"id": "r4_ore_mixed_1",  "pos_xz": Vector2(-17.5, -34.5), "ores": [{"species": "silver_vein", "weight": 55}, {"species": "iron_vein", "weight": 45}]},
	]
	for sp_cfg in spots:
		var safe_ore := _ensure_r4_clear_and_visible(sp_cfg["pos_xz"], 1.45, false)
		_register_mining_spot(props_root, str(sp_cfg["id"]), safe_ore, sp_cfg["ores"])

func _spawn_r4_crystal_spring_fishing_spots() -> void:
	_dynamic_fish_spots.clear()
	var spots_root := Node3D.new()
	spots_root.name = "DynamicFishingSpots"
	add_child(spots_root)

	# 4 Shimmering Turquoise Crystal Spring Fishing Spots along the meandering pools!
	var candidates: Array[Dictionary] = [
		{"id": "r4_spring_west_pool",   "label": "Turquoise Spring Pool (West)",    "water_xz": Vector2(-17.5, 10.6), "bank_xz": Vector2(-15.5, 15.2)},
		{"id": "r4_spring_central",     "label": "Turquoise Spring Pool (Central)", "water_xz": Vector2(-0.5,  -2.6), "bank_xz": Vector2(2.2,   2.4)},
		{"id": "r4_spring_upper_eddy",  "label": "Turquoise Spring Pool (Upper)",   "water_xz": Vector2(15.5, -15.2), "bank_xz": Vector2(17.8, -10.2)},
		{"id": "r4_spring_shrine_bend", "label": "Turquoise Spring Pool (Shrine)",  "water_xz": Vector2(-2.2,  -1.2), "bank_xz": Vector2(-5.4,  -6.0)},
	]
	for i in range(candidates.size()):
		var c: Dictionary = candidates[i]
		var wxz: Vector2 = c["water_xz"]
		var bxz: Vector2 = c["bank_xz"]
		var spot_root := Node3D.new()
		spot_root.name = str(c["id"])
		spot_root.position = Vector3(wxz.x, -0.48, wxz.y)
		spots_root.add_child(spot_root)
		var vfx := _create_natural_fishing_spot_vfx(spot_root)
		var inter := {
			"kind": "fishing",
			"id": str(c["id"]),
			"label": str(c["label"]),
			"habitat": "river",
			"pos_xz": wxz,
			"walk_xz": bxz,
			"ring_xz": wxz,
			"click_radius": 2.45,
			"active": false,
		}
		player.interactables.append(inter)
		_dynamic_fish_spots.append({
			"id": str(c["id"]),
			"root": spot_root,
			"ring1": vfx["ring1"],
			"ring2": vfx["ring2"],
			"splash": vfx["splash"],
			"interactable": inter,
			"active": false,
			"time_left": 0.0,
			"phase_offset": float(i) * 0.39,
		})
	var initial_ids := ["r4_spring_west_pool", "r4_spring_central", "r4_spring_upper_eddy"]
	for sp in _dynamic_fish_spots:
		_set_fish_spot_active(sp, str(sp["id"]) in initial_ids, randf_range(65.0, 175.0))

func _spawn_r4_tall_grass_meadows() -> void:
	var tex_lush := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass.png")
	var tex_gold := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass-gold.png")
	var tex_flower := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass-wildflower.png")
	if tex_lush == null:
		return
	var tex_pool: Array[Texture2D] = [
		tex_lush,
		tex_gold if tex_gold != null else tex_lush,
		tex_flower if tex_flower != null else tex_lush,
	]
	var root_g := Node3D.new()
	root_g.name = "WildTallGrassMeadows"
	add_child(root_g)

	var glades: Array = [
		[-14.5, 31.0,  9.5, 7.2, 1.3],
		[14.5,  30.5,  9.8, 7.4, 2.2],
		[-28.5, 28.5,  8.5, 7.0, 3.1],
		[28.5,  24.0,  8.2, 7.2, 3.8],
		[-28.0,  4.0,  8.6, 8.0, 4.7],
		[-6.5,  -26.0, 8.5, 7.2, 5.4],
		[14.5,  -27.5, 9.2, 7.2, 6.2],
		[-29.5, -29.5, 8.4, 7.4, 7.1],
		[29.5,  -29.5, 8.2, 7.0, 8.0],
		[7.5,    10.5, 6.2, 5.8, 8.9],
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 44719
	var idx := 0
	var step_x := 1.15
	var step_z := 0.96
	var row_i := 0
	var gz := -40.0
	while gz <= 39.5:
		var x_off := (step_x * 0.5) if (row_i % 2 == 1) else 0.0
		var gx := -40.5 + x_off
		while gx <= 40.5:
			var jx := gx + rng.randf_range(-0.42, 0.42)
			var jz := gz + rng.randf_range(-0.35, 0.35)
			var best_norm := 999.0
			for gl in glades:
				var dx := (jx - float(gl[0])) / float(gl[2])
				var dz := (jz - float(gl[1])) / float(gl[3])
				var ang := atan2(dz, dx)
				var sd := float(gl[4])
				var wave := 1.0 + 0.16 * sin(ang * 3.0 + sd) + 0.10 * cos(ang * 5.0 - sd * 1.3)
				var nd := sqrt(dx * dx + dz * dz) / wave
				if nd < best_norm:
					best_norm = nd
			if best_norm > 1.0 or (best_norm > 0.82 and rng.randf() > (1.0 - best_norm) / 0.18):
				gx += step_x; continue
			if not _is_r4_clear_of_roads(jx, jz, 0.85):
				gx += step_x; continue
			var pt_xz := Vector2(jx, jz)
			if pt_xz.distance_to(Vector2(0.0, 41.4)) < 6.4 or pt_xz.distance_to(Vector2(0.0, -40.8)) < 6.4:
				gx += step_x; continue
			var near_node := false
			for hn in _harvest_nodes.values():
				if pt_xz.distance_to(hn["pos_xz"]) < 1.25:
					near_node = true; break
			if not near_node:
				for ms in _mining_spots.values():
					if pt_xz.distance_to(ms["pos_xz"]) < 1.35:
						near_node = true; break
			if near_node:
				gx += step_x; continue

			var gy := _sample_ground_y(jx, jz)
			var roll := rng.randf()
			var chosen_tex: Texture2D = tex_pool[0] if roll < 0.54 else (tex_pool[1] if roll < 0.78 else tex_pool[2])
			var tuft_h := rng.randf_range(0.95, 1.30)
			var sp := Sprite3D.new()
			sp.name = "R4TallGrass_%04d" % idx
			sp.texture = chosen_tex
			sp.centered = false
			sp.pixel_size = tuft_h / maxf(1.0, float(chosen_tex.get_height()))
			sp.offset = Vector2(-float(chosen_tex.get_width()) * 0.5, 0.0)
			sp.flip_h = rng.randf() < 0.5
			sp.position = Vector3(jx, gy - 0.05, jz)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.alpha_scissor_threshold = 0.36
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			sp.modulate = Color(0.96, 1.0, 0.94, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_g.add_child(sp)
			_tall_grass_tufts.append({
				"sprite": sp, "x": jx, "z": jz, "pos_xz": pt_xz, "base_x": jx, "base_y": gy - 0.05,
				"phase": rng.randf_range(0.0, TAU), "rustle": 0.0,
			})
			idx += 1
			gx += step_x
		row_i += 1
		gz += step_z

func _spawn_r4_wildlife() -> void:
	# Roaming Highland Hunting Wildlife (Rabbits, Deer, Wolves & Boars!)
	var wildlife_root := Node3D.new()
	wildlife_root.name = "AmbientWildlife"
	add_child(wildlife_root)
	_wildlife_root = wildlife_root
	var r4_rabbits: Array[Vector2] = [Vector2(-12.5, 29.0), Vector2(14.0, 28.5)]
	var r4_deer: Array[Vector2] = [Vector2(-28.0, 3.5), Vector2(14.0, -26.5)]
	var r4_wolves: Array[Vector2] = [Vector2(-26.5, -28.5)]
	var r4_boars: Array[Vector2] = [Vector2(28.5, 22.5)]
	_init_route_woodland_fauna(r4_rabbits, r4_deer, [], r4_wolves, r4_boars)

func _process(delta: float) -> void:
	super._process(delta)
	var t := Time.get_ticks_msec() * 0.001

	# Gentle pulse on Ancient Solara Waystone Shrine's cyan-gold aura & floating crystal pedestal!
	if _r4_shrine_light != null and is_instance_valid(_r4_shrine_light):
		var hs_cur := int(GameState.flags.get("highland_shrine_stage", 0))
		var base_e := 2.65 if hs_cur >= 3 else 1.55
		_r4_shrine_light.light_energy = base_e + sin(t * 2.1) * 0.35
	if _r4_waystone_sprite != null and is_instance_valid(_r4_waystone_sprite):
		var is_aw := bool(GameState.flags.get("waystone_highlands_awakened", false)) or int(GameState.flags.get("highland_shrine_stage", 0)) >= 3
		if is_aw:
			_r4_waystone_sprite.position.y = _r4_waystone_base_y + sin(t * 2.2) * 0.045
		else:
			_r4_waystone_sprite.position.y = _r4_waystone_base_y
	if _r4_mina_marker != null and is_instance_valid(_r4_mina_marker) and _r4_mina_marker.visible:
		_r4_mina_marker.position.y = _r4_mina_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _r4_ledger_marker != null and is_instance_valid(_r4_ledger_marker) and _r4_ledger_marker.visible:
		_r4_ledger_marker.position.y = 2.55 + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _r4_shrine_marker != null and is_instance_valid(_r4_shrine_marker) and _r4_shrine_marker.visible:
		_r4_shrine_marker.position.y = 4.4 + (sin(t * 3.4) * 0.5 + 0.5) * 0.18
	if _r4_ledger_ring != null and is_instance_valid(_r4_ledger_ring) and _r4_ledger_ring.visible:
		var ps := 1.0 + sin(t * 4.0) * 0.08
		_r4_ledger_ring.scale = Vector3(ps, 0.16, ps)
	if _r4_shrine_ring != null and is_instance_valid(_r4_shrine_ring) and _r4_shrine_ring.visible:
		var ps2 := 1.0 + sin(t * 3.6) * 0.08
		_r4_shrine_ring.scale = Vector3(ps2, 0.16, ps2)

	# Smooth scripted hero walk forward to confront Scouts Vane & Nyx right in front of them!
	if _r4_hero_walk_active and player != null and is_instance_valid(player):
		var cur_p := Vector2(player.global_position.x, player.global_position.z)
		var d_p := _r4_hero_walk_target - cur_p
		var dist_p := d_p.length()
		var p_step := 3.6 * delta
		if dist_p <= p_step:
			player.global_position = Vector3(_r4_hero_walk_target.x, _sample_walkable_y(_r4_hero_walk_target.x, _r4_hero_walk_target.y), _r4_hero_walk_target.y)
			player.velocity = Vector3.ZERO
			if player.has_method("stop_scripted_walk"):
				player.stop_scripted_walk()
			_r4_hero_walk_active = false
			var cb_hw := _r4_hero_walk_on_done
			_r4_hero_walk_on_done = Callable()
			if cb_hw.is_valid():
				cb_hw.call()
		else:
			var dir_p := d_p / dist_p
			var nxt_p := cur_p + dir_p * p_step
			player.global_position = Vector3(nxt_p.x, _sample_walkable_y(nxt_p.x, nxt_p.y), nxt_p.y)
			if player.has_method("animate_scripted_walk"):
				player.animate_scripted_walk(dir_p, delta, p_step)
			# Smoothly turn Ranger Mina to watch the hero walk past her toward the Syndicate scouts!
			if not _r4_mina_agent.is_empty() and _r4_mina_holder != null and is_instance_valid(_r4_mina_holder):
				_set_npc_idle_facing(_r4_mina_agent, nxt_p.x - _r4_mina_holder.position.x, nxt_p.y - _r4_mina_holder.position.z)

	# Brisk turn-around-and-run retreat for both Cloaked Syndicate Scouts across the Upper Timber Bridge!
	if _r4_scout_retreat_active:
		_r4_scout_retreat_dust_t -= delta
		var emit_dust := (_r4_scout_retreat_dust_t <= 0.0)
		if emit_dust:
			_r4_scout_retreat_dust_t = 0.14
		var all_done := true
		const RETREAT_SPEED := 6.45
		for sc in _r4_scouts:
			if bool(sc.get("retreat_done", false)):
				continue
			all_done = false
			var hn: Node3D = sc["node"]
			var ssp: Sprite3D = sc["sprite"]
			var path: Array = sc.get("retreat_path", [])
			var wp_idx: int = int(sc.get("retreat_wp", 0))
			if hn == null or not is_instance_valid(hn) or wp_idx >= path.size():
				sc["retreat_done"] = true
				continue
			var cur_xz := Vector2(hn.position.x, hn.position.z)
			var tgt_xz: Vector2 = path[wp_idx]
			var diff := tgt_xz - cur_xz
			var dist := diff.length()
			var step := RETREAT_SPEED * delta
			if dist <= step:
				cur_xz = tgt_xz
				wp_idx += 1
				sc["retreat_wp"] = wp_idx
			else:
				cur_xz += diff.normalized() * step
			hn.position = Vector3(cur_xz.x, _sample_walkable_y(cur_xz.x, cur_xz.y), cur_xz.y)
			var ph: float = float(sc.get("retreat_phase", 0.0)) + delta * 12.0
			sc["retreat_phase"] = ph
			if ssp != null and is_instance_valid(ssp):
				if ssp.hframes == 6:
					ssp.frame = int(floor(ph)) % 6
				# Gentle fade ONLY once well across the upper bridge & disappearing up the North Pass!
				if cur_xz.y < -21.5:
					var fade_a := clampf(inverse_lerp(-27.8, -21.5, cur_xz.y), 0.0, 1.0)
					ssp.modulate = Color(1.0, 0.96, 0.89, fade_a)
			if emit_dust and cur_xz.y > -29.0:
				_spawn_micro_particle(
					Vector3(cur_xz.x + randf_range(-0.18, 0.18), hn.position.y + 0.08, cur_xz.y + randf_range(-0.18, 0.18)),
					Vector3(randf_range(-0.25, 0.25), randf_range(0.35, 0.72), randf_range(-0.25, 0.25)),
					Color(0.76, 0.68, 0.56, 0.48),
					randf_range(0.16, 0.28),
					0.48,
					-0.15
				)
			if wp_idx >= path.size():
				sc["retreat_done"] = true
				hn.visible = false
		# Have Ranger Mina smoothly turn & watch the defeated scouts sprint across the Upper Timber Bridge!
		if not _r4_mina_agent.is_empty() and _r4_mina_holder != null and is_instance_valid(_r4_mina_holder) and _r4_scouts.size() > 0:
			var lead_hn: Node3D = _r4_scouts[0]["node"]
			if lead_hn != null and is_instance_valid(lead_hn) and lead_hn.visible:
				_set_npc_idle_facing(_r4_mina_agent, lead_hn.position.x - _r4_mina_holder.position.x, lead_hn.position.z - _r4_mina_holder.position.z)
		if all_done:
			_r4_scout_retreat_active = false
			var cb_done := _r4_scout_retreat_on_done
			_r4_scout_retreat_on_done = Callable()
			if cb_done.is_valid():
				cb_done.call()

	# Have the hero naturally watch Ranger Mina walk over to inspect the Syndicate Field Ledger desk!
	if _r4_ambush_running and _r4_mina_desk_beat_active and str(_r4_mina_agent.get("routine", "")) == "scripted_walk" and player != null and is_instance_valid(player) and _r4_mina_holder != null and is_instance_valid(_r4_mina_holder):
		player.face_toward_xz(Vector2(_r4_mina_holder.position.x, _r4_mina_holder.position.z))

	# Auto-trigger Part 1 Ambush cleanly as soon as the player walks up to Ranger Mina at the East Syndicate Camp!
	if _r4_ambush_prox_cd > 0.0:
		_r4_ambush_prox_cd = maxf(0.0, _r4_ambush_prox_cd - delta)
	elif not _r4_ambush_running and GameState.get_mina_pass_stage() == 2 and not bool(GameState.flags.get("r4_scouts_fled", false)) and player != null and is_instance_valid(player) and not player.input_locked and hud != null and not hud._any_modal_open and not hud._battle_active:
		var p_xz := Vector2(player.global_position.x, player.global_position.z)
		if p_xz.distance_to(R4_MINA_AMBUSH_XZ) <= 4.2:
			_trigger_northern_pass_ambush()
