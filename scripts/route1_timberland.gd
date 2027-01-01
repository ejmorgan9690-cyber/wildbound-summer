extends "res://scripts/sunmeadow_gameplay.gd"

# Route 1: Whispering Timberland — Open-World Forestry Route North of Sunmeadow Village
# Features:
#  - 96m x 96m rolling storybook woodland terrain with winding dirt forest trails & Traveler's Clearing
#  - Sunlit Woodland Pond + 3D Wooden Fishing Pier + 3 Rippling Pond Fishing Spots + Pond Frogs + Leaping Pond Fish
#  - Dense choppable forestry (Birch, Oak, Pine, Willow, Ironbark, Golden Yew — ~44 choppable trees + perimeter treeline)
#  - West Foraging Loop (Sunapple Tree, Blossom Peach Tree, Berry Bushes, Mushrooms, Silvermint, Lavender, Glowcaps, Starberry)
#  - East Quarry Mining Ridge (Copper, Tin, Iron & Mixed Silver ore veins surrounded by rocky outcrops)
#  - 6 Organic Wildkin Tall-Grass Glades (Lv. 2–4 Forest & Pond Wildkin)
#  - Seamless Two-Way South Gate <-> Sunmeadow Village + North Trailhead Preview Signpost

const R1_WORLD_MIN := Vector2(-48.0, -48.0)
const R1_WORLD_SIZE := Vector2(96.0, 96.0)
const R1_SPLAT_PATH := "res://assets/textures/route1_splat.png"
const R1_POND_CENTER := Vector2(-18.5, 13.5)
const R1_POND_RX := 7.8
const R1_POND_RZ := 6.2
# Angled Wooden Fishing Pier: shore end meets the SE dirt spur smoothly while the water tip juts straight into the pond center!
const R1_PIER_CENTER := Vector2(-12.2, 14.8)
const R1_PIER_ROT_DEG := -11.0
const R1_PIER_HALF_LEN := 2.75
const R1_PIER_HALF_W := 1.20
const R1_PIER_RECT := Rect2(-15.1, 13.3, 5.8, 3.0)
const R1_CAMP_CENTER := Vector2(19.6, -13.6)
const R1_CAMP_CLEAR_R := 7.8

var _r1_splat_img: Image = null
var _r1_splat_w: int = 1
var _r1_splat_h: int = 1

func _is_sunmeadow_village() -> bool:
	return false

func _get_zone_id() -> String:
	return "route1_timberland"

func _get_zone_title() -> String:
	return "Whispering Timberland"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(0.2, 0.0, 41.0)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _get_minimap_config() -> Dictionary:
	return {
		"world_min": R1_WORLD_MIN,
		"world_size": R1_WORLD_SIZE,
		"splat_path": R1_SPLAT_PATH,
		"water_kind": "pond",
		"pier_rect": R1_PIER_RECT,
		"pier_center": R1_PIER_CENTER,
		"pier_rot_rad": deg_to_rad(R1_PIER_ROT_DEG),
		"pier_half_len": R1_PIER_HALF_LEN,
		"pier_half_w": R1_PIER_HALF_W,
		"has_bridges": false,
		"has_fountain": false,
		"has_doors": false,
		"is_forest": true,
		"gate_markers": [
			{"pos": Vector2(0.0, 42.5), "label": "South: Sunmeadow Village"},
			{"pos": Vector2(0.0, -42.5), "label": "North: Verdant Highlands"},
		],
		"poi_icons": [
			{"pos": Vector2(22.6, -9.2), "icon": "hunting", "label": "Hunters' Camp (Huntsman Dain)"},
		],
		"neighbors": [
			{
				"side": "north", "seam": -42.5,
				"splat_path": "res://assets/textures/route4_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(0.0, -82.6), "is_forest": true,
			},
			{
				"side": "south", "seam": 42.5,
				"splat_path": "res://assets/textures/sunmeadow_splat.png",
				"world_min": Vector2(-48.0, -42.0), "world_size": Vector2(96.0, 80.0),
				"offset": Vector2(0.2, 79.8), "is_forest": false,
				"buildings": [
					{"pos": Vector2(-12.4, 65.6), "half": Vector2(4.4, 3.2), "col": Color(0.32, 0.45, 0.60, 1.0)},
					{"pos": Vector2(12.8, 65.6),  "half": Vector2(4.2, 3.0), "col": Color(0.36, 0.52, 0.44, 1.0)},
					{"pos": Vector2(-26.6, 66.6), "half": Vector2(3.2, 2.5), "col": Color(0.68, 0.33, 0.22, 1.0)},
					{"pos": Vector2(26.8, 64.4),  "half": Vector2(3.2, 2.5), "col": Color(0.68, 0.33, 0.22, 1.0)},
				],
			},
		],
	}

func _is_pos_near_water(pos: Vector3) -> bool:
	# Near Silas's Sunlit Woodland Pond (~10-12m around the pond banks)
	return _pond_norm_dist(pos.x, pos.z) <= 2.45

func _get_wild_encounter_table(near_water: bool = false) -> Array[Dictionary]:
	# Route 1: Whispering Timberland — Woodland commons (+ Ringkit, Buzznib, Sootpip) + secret Ultra-Rare Morphkin (exact 3/600 = 1 in 200)!
	# Total weight = 600. No Pyrofox here (Pyrofox is Route 3 Amberleaf Foothills exclusive!).
	if near_water:
		return [
			{"id": "puddletad",  "w": 120},
			{"id": "dewsnail",   "w": 84},
			{"id": "twigsprout", "w": 84},
			{"id": "cottontuft", "w": 60},
			{"id": "ringkit",    "w": 54},
			{"id": "fluffseed",  "w": 48},
			{"id": "buzznib",    "w": 48},
			{"id": "sootpip",    "w": 39},
			{"id": "peepchick",  "w": 36},
			{"id": "pipmouse",   "w": 24},
			{"id": "morphkin",   "w": 3},
		]
	return [
		{"id": "twigsprout", "w": 105},
		{"id": "cottontuft", "w": 84},
		{"id": "ringkit",    "w": 78},
		{"id": "fluffseed",  "w": 75},
		{"id": "buzznib",    "w": 66},
		{"id": "sootpip",    "w": 60},
		{"id": "peepchick",  "w": 60},
		{"id": "pipmouse",   "w": 51},
		{"id": "puddletad",  "w": 9},
		{"id": "dewsnail",   "w": 9},
		{"id": "morphkin",   "w": 3},
	]

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	# Walk South right through the South Trailhead Gatehouse Archway -> Return smoothly to Sunmeadow Village!
	if player.global_position.z >= 41.4 and absf(player.global_position.x) <= 3.6:
		if not _check_zone_gate_by_target("sunmeadow_village", Vector3(player.global_position.x, player.global_position.y, 39.8)):
			return
		_transition_to_zone("sunmeadow_village", Vector3(-0.2, 0.0, -33.2), "south")
		return
	# Walk North right through the North Carved-Rock Archway -> Enter Route 4: Verdant Highlands!
	if player.global_position.z <= -40.2 and absf(player.global_position.x) <= 3.8:
		if not _check_zone_gate_by_target("route4_verdant_highlands", Vector3(player.global_position.x, player.global_position.y, -38.4)):
			return
		_transition_to_zone("route4_verdant_highlands", Vector3(0.0, 0.0, 38.2), "north")

func _load_r1_splat() -> void:
	if _r1_splat_img != null:
		return
	var abs_p := ProjectSettings.globalize_path(R1_SPLAT_PATH)
	if FileAccess.file_exists(abs_p):
		_r1_splat_img = Image.load_from_file(abs_p)
		if _r1_splat_img != null:
			_r1_splat_w = maxi(1, _r1_splat_img.get_width())
			_r1_splat_h = maxi(1, _r1_splat_img.get_height())

func _sample_r1_splat(wx: float, wz: float) -> Color:
	if _r1_splat_img == null:
		return Color(0, 0, 0, 1)
	var sx := clampi(int((wx - R1_WORLD_MIN.x) / R1_WORLD_SIZE.x * float(_r1_splat_w)), 0, _r1_splat_w - 1)
	var sy := clampi(int((wz - R1_WORLD_MIN.y) / R1_WORLD_SIZE.y * float(_r1_splat_h)), 0, _r1_splat_h - 1)
	return _r1_splat_img.get_pixel(sx, sy)

func _is_r1_clear_of_roads(wx: float, wz: float, margin: float = 1.2) -> bool:
	if _pond_norm_dist(wx, wz) < 1.24:
		return false
	var c0 := _sample_r1_splat(wx, wz)
	if c0.g > 0.14 or c0.r > 0.14:
		return false
	if margin > 0.1:
		for ang_i in range(8):
			var a := float(ang_i) * (TAU / 8.0)
			var c1 := _sample_r1_splat(wx + cos(a) * margin, wz + sin(a) * margin)
			if c1.g > 0.14 or c1.r > 0.14:
				return false
	return true

func _ensure_r1_clear_and_visible(pos_xz: Vector2, margin: float = 1.35, is_tree_node: bool = false) -> Vector2:
	if _is_r1_clear_of_roads(pos_xz.x, pos_xz.y, margin) and not _is_visually_occluded_by_tall_prop(pos_xz, is_tree_node):
		return pos_xz
	# Prefer nudging SOUTH (+Z, in front of tree canopies!) first, then East/West, then further out!
	var angles: Array[float] = [90.0, 60.0, 120.0, 30.0, 150.0, 0.0, 180.0, -35.0, -145.0, -90.0]
	for r_step in [1.0, 1.9, 2.9, 4.0, 5.2, 6.4]:
		for deg in angles:
			var a := deg_to_rad(deg)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -41.0 or cand.x > 41.0 or cand.y < -40.5 or cand.y > 40.0:
				continue
			if _is_r1_clear_of_roads(cand.x, cand.y, margin) and not _is_visually_occluded_by_tall_prop(cand, is_tree_node):
				return cand
	return _ensure_r1_off_road(pos_xz, margin)

func _ensure_r1_off_road(pos_xz: Vector2, margin: float = 1.35) -> Vector2:
	if _is_r1_clear_of_roads(pos_xz.x, pos_xz.y, margin):
		return pos_xz
	for r_step in [0.9, 1.7, 2.5, 3.4, 4.4, 5.5]:
		for ang_i in range(12):
			var a := float(ang_i) * (TAU / 12.0)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -41.5 or cand.x > 41.5 or cand.y < -41.0 or cand.y > 40.5:
				continue
			if _is_r1_clear_of_roads(cand.x, cand.y, margin):
				return cand
	return pos_xz

func _pond_norm_dist(wx: float, wz: float) -> float:
	var pdx := (wx - R1_POND_CENTER.x) / R1_POND_RX
	var pdz := (wz - R1_POND_CENTER.y) / R1_POND_RZ
	var ang := atan2(pdz, pdx)
	var wave := 1.0 + 0.08 * sin(3.0 * ang + 0.6) + 0.05 * cos(5.0 * ang - 0.4)
	return sqrt(pdx * pdx + pdz * pdz) / maxf(0.2, wave)

func _sample_ground_y(x: float, z: float) -> float:
	# 1. Gentle rolling woodland topography (flattest along trails & clearing, soft hills toward forest edges & east quarry!)
	var edge_x := smoothstep(22.0, 46.0, absf(x))
	var edge_z := smoothstep(26.0, 46.0, absf(z))
	var ridge_east := smoothstep(14.0, 36.0, x) * smoothstep(22.0, -8.0, z)
	var roll := (0.28 * sin(x * 0.09 + 0.5) * cos(z * 0.08 - 0.3) + 0.22 * cos(x * 0.05 - z * 0.07))
	var h := roll * 0.45 + (edge_x * 1.15 + edge_z * 0.95) * (0.72 + 0.28 * sin(x * 0.14 + z * 0.11)) + ridge_east * 1.10

	# Flatten trails, clearing, NE Wayfarer Encampment shelf, and pond pier approach gently so paths & tents sit cleanly!
	var sp := _sample_r1_splat(x, z)
	var road_t := clampf((sp.g + sp.r) * 1.25, 0.0, 1.0)
	h = lerpf(h, clampf(h * 0.42, 0.0, 0.65), road_t)
	var camp_d := Vector2(x, z).distance_to(R1_CAMP_CENTER)
	if camp_d < 9.5:
		var camp_flat := smoothstep(9.5, 5.5, camp_d)
		h = lerpf(h, 0.24, camp_flat)
	# Smoothly level the southern vista beyond the South Gatehouse (z > 44) so mirrored Sunmeadow Village sits on flat village meadow!
	if z > 44.0:
		h = lerpf(h, 0.10, smoothstep(44.0, 52.0, z))
	h = maxf(0.0, h)

	# Keep pond surround gently banked toward water level (y = 0.0) and carve smooth pond basin to y = -1.25!
	var pd := _pond_norm_dist(x, z)
	if pd < 1.65:
		var bank_flatten := smoothstep(1.65, 1.18, pd)
		h = lerpf(h, 0.04, bank_flatten)
	if pd < 1.22:
		var basin_t := smoothstep(1.22, 0.68, pd)
		h = lerpf(h, -1.25, basin_t)
	return h

# ==============================================================================
# 1. PROCEDURAL 3D ROLLING TERRAIN, WOODLAND POND & WOODEN FISHING PIER
# ==============================================================================
func _build_zone_geometry() -> void:
	_load_r1_splat()

	# Ensure standard container nodes exist (shared with SunmeadowGameplay helpers!)
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new()
		vp.name = "VillageProps"
		add_child(vp)

	_build_r1_terrain_mesh()
	_build_r1_pond_and_pier()

func _build_r1_terrain_mesh() -> void:
	# Extend visual terrain skirt 18m beyond the 96x96 playable zone on all sides (-66..+66)
	# so the camera NEVER sees a bare terrain edge at the South or North trailheads!
	const MESH_MIN := -82.0
	const MESH_SIZE := 164.0
	const SUBDIV := 148 # ~1.1m resolution across 164m x 164m continuous horizon!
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
			var p00 := _grid_vertex_ext(heights, SUBDIV, ix, iz, MESH_MIN, step_x, step_z)
			var p10 := _grid_vertex_ext(heights, SUBDIV, ix + 1, iz, MESH_MIN, step_x, step_z)
			var p01 := _grid_vertex_ext(heights, SUBDIV, ix, iz + 1, MESH_MIN, step_x, step_z)
			var p11 := _grid_vertex_ext(heights, SUBDIV, ix + 1, iz + 1, MESH_MIN, step_x, step_z)

			var n00 := _grid_normal(heights, SUBDIV, ix, iz, step_x, step_z)
			var n10 := _grid_normal(heights, SUBDIV, ix + 1, iz, step_x, step_z)
			var n01 := _grid_normal(heights, SUBDIV, ix, iz + 1, step_x, step_z)
			var n11 := _grid_normal(heights, SUBDIV, ix + 1, iz + 1, step_x, step_z)

			var uv00 := Vector2(float(ix) / float(SUBDIV), float(iz) / float(SUBDIV))
			var uv10 := Vector2(float(ix + 1) / float(SUBDIV), float(iz) / float(SUBDIV))
			var uv01 := Vector2(float(ix) / float(SUBDIV), float(iz + 1) / float(SUBDIV))
			var uv11 := Vector2(float(ix + 1) / float(SUBDIV), float(iz + 1) / float(SUBDIV))

			# Triangle 1 (upward facing CW from +Y)
			st.set_normal(n00); st.set_uv(uv00); st.add_vertex(p00)
			st.set_normal(n10); st.set_uv(uv10); st.add_vertex(p10)
			st.set_normal(n11); st.set_uv(uv11); st.add_vertex(p11)
			# Triangle 2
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
	mat.set_shader_parameter("splat_map", GameState.load_crisp_tex(R1_SPLAT_PATH))
	mat.set_shader_parameter("tex_grass", GameState.load_tex("res://assets/textures/tex-meadow-grass.jpg"))
	mat.set_shader_parameter("tex_cobble", GameState.load_tex("res://assets/textures/tex-cobble.jpg"))
	mat.set_shader_parameter("tex_dirt", GameState.load_tex("res://assets/textures/tex-trodden-earth.jpg"))
	mat.set_shader_parameter("tex_bank", GameState.load_tex("res://assets/textures/tex-forest-moss.jpg"))
	mat.set_shader_parameter("world_min", R1_WORLD_MIN)
	mat.set_shader_parameter("world_size", R1_WORLD_SIZE)
	var sm_sp := GameState.load_tex("res://assets/textures/sunmeadow_splat.png")
	if sm_sp != null:
		mat.set_shader_parameter("neighbor_splat_map", sm_sp)
		mat.set_shader_parameter("neighbor_side", 3)
		mat.set_shader_parameter("neighbor_world_min", Vector2(-48.0, -42.0))
		mat.set_shader_parameter("neighbor_world_size", Vector2(96.0, 80.0))
		mat.set_shader_parameter("neighbor_offset", Vector2(0.2, 79.8))
		mat.set_shader_parameter("neighbor_seam", 42.5)
	terrain_mi.material_override = mat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain_mi)

	# Exact trimesh floor collider on Layer 1 (for Player walk + Click-to-Move raycasts!)
	var sb := StaticBody3D.new()
	sb.name = "GroundCollider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	terrain_mi.add_child(sb)

func _grid_vertex_ext(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, m_min: float, sx: float, sz: float) -> Vector3:
	return Vector3(
		m_min + float(ix) * sx,
		heights[iz * (subdiv + 1) + ix],
		m_min + float(iz) * sz
	)

func _grid_normal(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, sx: float, sz: float) -> Vector3:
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

func _build_r1_pond_and_pier() -> void:
	# 1. Calm Sunlit Woodland Pond Water Surface (dedicated tranquil pond shader — NO rushing river currents!)
	var pond_mi := MeshInstance3D.new()
	pond_mi.name = "PondWater"
	var pm := PlaneMesh.new()
	pm.size = Vector2(21.0, 17.0)
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	pond_mi.mesh = pm
	pond_mi.position = Vector3(R1_POND_CENTER.x, -0.52, R1_POND_CENTER.y)
	var wsh := load("res://shaders/pond_water.gdshader") as Shader
	var wmat := ShaderMaterial.new()
	wmat.shader = wsh
	wmat.set_shader_parameter("tex_water", GameState.load_tex("res://assets/textures/tex-water-storybook.jpg"))
	wmat.set_shader_parameter("pond_center", R1_POND_CENTER)
	wmat.set_shader_parameter("pond_rx", R1_POND_RX)
	wmat.set_shader_parameter("pond_rz", R1_POND_RZ)
	pond_mi.material_override = wmat
	pond_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pond_mi)

	# 2. Angled Handcrafted 3D Wooden Fishing Pier (shore end angled south-east to meet the dirt spur seamlessly!)
	# Uses load_crisp_tex + TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC to guarantee razor-sharp planks with ZERO blur/shimmer!
	var pier_root := Node3D.new()
	pier_root.name = "WoodenFishingPier"
	pier_root.position = Vector3(R1_PIER_CENTER.x, 0.0, R1_PIER_CENTER.y)
	pier_root.rotation_degrees = Vector3(0.0, R1_PIER_ROT_DEG, 0.0)
	add_child(pier_root)

	var plank_mat := StandardMaterial3D.new()
	plank_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	plank_mat.albedo_color = Color(0.96, 0.90, 0.80)
	plank_mat.uv1_scale = Vector3(1.5, 1.1, 1.0)
	plank_mat.roughness = 0.86
	plank_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	post_mat.albedo_color = Color(0.76, 0.64, 0.50)
	post_mat.roughness = 0.88
	post_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# Main wooden plank deck (local X: -2.75 pond tip -> +2.75 shore landing, top cleanly at y = 0.16!)
	var deck := MeshInstance3D.new()
	var deck_box := BoxMesh.new()
	deck_box.size = Vector3(R1_PIER_HALF_LEN * 2.0, 0.22, R1_PIER_HALF_W * 2.0)
	deck.mesh = deck_box
	deck.material_override = plank_mat
	deck.position = Vector3(0.0, 0.05, 0.0)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pier_root.add_child(deck)

	# Smoothly sloped timber shore ramp (visual + collider!) connecting the SE dirt trail cleanly up onto the pier deck!
	var ramp_vis := MeshInstance3D.new()
	var ramp_box := BoxMesh.new()
	ramp_box.size = Vector3(1.55, 0.16, R1_PIER_HALF_W * 1.96)
	ramp_vis.mesh = ramp_box
	ramp_vis.material_override = plank_mat
	ramp_vis.position = Vector3(R1_PIER_HALF_LEN + 0.62, -0.02, 0.0)
	ramp_vis.rotation_degrees = Vector3(0.0, 0.0, -9.5)
	ramp_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pier_root.add_child(ramp_vis)

	# Crisp side curb beams slightly raised above deck (no Z-fighting!)
	for cz in [-R1_PIER_HALF_W + 0.09, R1_PIER_HALF_W - 0.09]:
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(R1_PIER_HALF_LEN * 2.0, 0.11, 0.16)
		beam.mesh = bm
		beam.material_override = post_mat
		beam.position = Vector3(0.0, 0.215, cz)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pier_root.add_child(beam)

	# Walkable collider for the pier deck + sloped shore ramp (Layer 1 so player walks & clicks effortlessly right onto the pier!)
	var pier_sb := StaticBody3D.new()
	pier_sb.name = "PierDeckCollider"
	pier_sb.collision_layer = 1
	pier_sb.collision_mask = 0
	var pier_cs := CollisionShape3D.new()
	var pier_bs := BoxShape3D.new()
	pier_bs.size = Vector3(R1_PIER_HALF_LEN * 2.0 + 0.2, 0.24, R1_PIER_HALF_W * 2.0)
	pier_cs.shape = pier_bs
	pier_cs.position = Vector3(0.0, 0.04, 0.0)
	pier_sb.add_child(pier_cs)

	var ramp_cs := CollisionShape3D.new()
	var ramp_bs := BoxShape3D.new()
	ramp_bs.size = Vector3(1.85, 0.18, R1_PIER_HALF_W * 2.0)
	ramp_cs.shape = ramp_bs
	ramp_cs.position = Vector3(R1_PIER_HALF_LEN + 0.68, -0.04, 0.0)
	ramp_cs.rotation_degrees = Vector3(0.0, 0.0, -10.5)
	pier_sb.add_child(ramp_cs)
	pier_root.add_child(pier_sb)

	# 8 Sturdy Timber Support Pilings along the angled pier edges as mooring bollards!
	var post_xs: Array[float] = [-2.62, -0.92, 0.82, 2.52]
	var post_zs: Array[float] = [-R1_PIER_HALF_W + 0.08, R1_PIER_HALF_W - 0.08]
	for px in post_xs:
		for pz in post_zs:
			var post := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.13
			cyl.bottom_radius = 0.16
			cyl.height = 1.90
			post.mesh = cyl
			post.material_override = post_mat
			post.position = Vector3(px, -0.35, pz)
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			pier_root.add_child(post)

	# Tied Wooden Tackle Bucket & Coil of Rope tucked neatly on the NE shore-side corner of the pier!
	var bucket_tex := GameState.load_crisp_tex("res://assets/sprites/prop-tackle-bucket.png")
	if bucket_tex != null:
		var bsp := Sprite3D.new()
		bsp.name = "PierTackleBucket"
		bsp.texture = bucket_tex
		bsp.centered = false
		bsp.pixel_size = 0.62 / maxf(1.0, float(bucket_tex.get_height()))
		bsp.offset = Vector2(-float(bucket_tex.get_width()) * 0.5, 0.0)
		bsp.position = Vector3(1.85, 0.16, -0.76)
		bsp.rotation_degrees = Vector3(-18.0, -R1_PIER_ROT_DEG, 0.0)
		bsp.shaded = true
		bsp.double_sided = true
		bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		bsp.alpha_scissor_threshold = 0.42
		bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		pier_root.add_child(bsp)

# ==============================================================================
# 2. PATHFINDER & PLAYER WORLD BOUNDS
# ==============================================================================
func _build_zone_pathfinder() -> void:
	_tighten_all_building_colliders()
	_tighten_all_large_prop_colliders()
	if player != null:
		player.world_bounds_min = Vector2(-42.5, -40.5)
		player.world_bounds_max = Vector2(42.5, 42.5)
	pathfinder.build_from_route_config(self, {
		"world_min": R1_WORLD_MIN,
		"world_size": R1_WORLD_SIZE,
		"walk_min": Vector2(-42.5, -40.5),
		"walk_max": Vector2(42.5, 42.5),
		"splat_path": R1_SPLAT_PATH,
		"water_kind": "pond",
		"pond_center": R1_POND_CENTER,
		"pond_rx": R1_POND_RX,
		"pond_rz": R1_POND_RZ,
		"pier_rect": R1_PIER_RECT,
		"pier_center": R1_PIER_CENTER,
		"pier_rot_rad": deg_to_rad(R1_PIER_ROT_DEG),
		"pier_half_len": R1_PIER_HALF_LEN,
		"pier_half_w": R1_PIER_HALF_W,
		"obstacle_groups": ["VillageProps"],
		"clear_circles": [
			{"pos": Vector2(0.2, 41.2), "r": 2.4},    # South Trailhead Gate
			{"pos": Vector2(0.0, -40.0), "r": 2.2},   # North Trailhead
			{"pos": Vector2(6.8, -2.5), "r": 2.6},    # Traveler's Clearing
			{"pos": R1_CAMP_CENTER, "r": 2.6},        # NE Wayfarer Encampment Firepad
			{"pos": Vector2(-9.2, 15.5), "r": 1.8},   # Angled Pier SE Entrance
		],
	})
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		for cf in _campfires.values():
			pathfinder.mark_dynamic_circle(cf.get("pos_xz", Vector2.ZERO), 0.92)

# ==============================================================================
# 3. POPULATE ROUTE 1 FORESTRY, FORAGING, QUARRY, POND FISHING, TALL GRASS & WILDLIFE
# ==============================================================================
func _populate_zone_content() -> void:
	_spawn_r1_landmarks_and_gates()
	_spawn_r1_ranger_npc()
	_spawn_r1_ne_encampment()
	_spawn_r1_timber_forest()
	_spawn_r1_harvest_nodes()
	_spawn_r1_mining_ridge()
	_spawn_r1_pond_fishing_spots()
	_spawn_r1_tall_grass_glades()
	_spawn_r1_forest_floor_details()
	_upgrade_world_prop_grounding_and_cleanup()
	_init_r1_ambient_wildlife()
	_spawn_r1_world_vignettes()
	_cache_occluders_and_lamps()
	# Rebuild pathfinder AFTER all trees, tents, boulders, bench, ore veins & lanterns have StaticBody3D colliders!
	_build_zone_pathfinder()

func _spawn_r1_prop_sprite(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, add_col_r: float = 0.0, y_sink: float = -0.05) -> Node3D:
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
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	# Soft elliptical ground contact AO so every grounded prop sits naturally on dirt & grass (never hovering!)
	if not node_name.begins_with("R1_CampTent") and not node_name.begins_with("TrailSign"):
		var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		if ao_tex != null:
			var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
			var ww := world_h * aspect
			var ao := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(clampf(ww * 0.94, 0.95, 3.6), clampf(ww * 0.48, 0.55, 1.9))
			ao.mesh = pm
			var smat := StandardMaterial3D.new()
			smat.albedo_texture = ao_tex
			smat.albedo_color = Color(0.10, 0.08, 0.06, 0.76)
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			smat.cull_mode = BaseMaterial3D.CULL_DISABLED
			ao.material_override = smat
			ao.position = Vector3(0.0, 0.022, 0.04)
			ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(ao)

	if add_col_r > 0.05:
		var sb := StaticBody3D.new()
		sb.collision_layer = 2
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = add_col_r
		cyl.height = 2.0
		cs.shape = cyl
		cs.position = Vector3(0.0, 1.0, 0.0)
		sb.add_child(cs)
		holder.add_child(sb)

	return holder

func _spawn_r1_trail_lantern(parent: Node3D, lname: String, pos_xz: Vector2, flip_h: bool = false) -> void:
	_spawn_hd_trail_lantern(parent, lname, pos_xz, flip_h)

func _spawn_r1_landmarks_and_gates() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. South Trailhead Option B Carved-Rock Archway (EXACT 9.6m match to Sunmeadow North Gatehouse!) + Signpost + Trail Lantern
	var south_gate_xz := Vector2(0.0, 41.4)
	_spawn_zone_gatehouse_arch(props_root, "R1SouthGatehouse", south_gate_xz, 9.6)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r1_south_gate_arch",
		"label": "Pass Through South Gate -> Sunmeadow Village",
		"pos_xz": south_gate_xz,
		"walk_xz": Vector2(0.0, 40.4),
		"ring_xz": south_gate_xz,
		"click_radius": 3.4,
		"target_zone": "sunmeadow_village",
		"spawn_pos": Vector3(-0.2, 0.0, -33.2),
		"facing": "south",
	})
	var south_sign_xz := Vector2(3.8, 37.8)
	_spawn_r1_prop_sprite(props_root, "SouthGateSignpost", "res://assets/sprites/prop-signpost.png", south_sign_xz, 2.05, false, 0.35)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r1_south_gate_sunmeadow",
		"label": "Travel South -> Sunmeadow Village",
		"pos_xz": south_sign_xz,
		"walk_xz": Vector2(2.0, 38.2),
		"ring_xz": south_sign_xz,
		"click_radius": 2.0,
		"target_zone": "sunmeadow_village",
		"spawn_pos": Vector3(-0.2, 0.0, -33.2),
		"facing": "south",
	})
	_spawn_r1_trail_lantern(props_root, "TrailLamp_South", Vector2(-3.6, 36.2))

	# 2. North Trailhead Option B Carved-Rock Archway -> Seamless Two-Way Gate to Route 4: Verdant Highlands!
	var north_gate_xz := Vector2(0.0, -40.8)
	_spawn_zone_gatehouse_arch(props_root, "R1NorthGatehouse", north_gate_xz, 9.6)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r1_north_highlands_arch",
		"label": "Pass Through North Gate -> Verdant Highlands",
		"pos_xz": north_gate_xz,
		"walk_xz": Vector2(0.0, -39.4),
		"ring_xz": north_gate_xz,
		"click_radius": 3.4,
		"target_zone": "route4_verdant_highlands",
		"spawn_pos": Vector3(0.0, 0.0, 38.2),
		"facing": "north",
	})
	var north_sign_xz := Vector2(3.8, -37.2)
	_spawn_r1_prop_sprite(props_root, "NorthGateSignpost", "res://assets/sprites/prop-signpost.png", north_sign_xz, 2.05, true, 0.35)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r1_north_highlands_sign",
		"label": "Travel North -> Verdant Highlands",
		"pos_xz": north_sign_xz,
		"walk_xz": Vector2(2.0, -37.0),
		"ring_xz": north_sign_xz,
		"click_radius": 2.0,
		"target_zone": "route4_verdant_highlands",
		"spawn_pos": Vector3(0.0, 0.0, 38.2),
		"facing": "north",
	})
	_spawn_r1_trail_lantern(props_root, "TrailLamp_North", Vector2(-3.6, -35.8))

	# 3. Traveler's Clearing Landmark (6.8, -2.5): Rest Bench (off-road on NW grass edge!), Trail Lanterns (angled INWARD toward clearing & pier!), Woodpile & Cozy Campfire!
	_spawn_r1_trail_lantern(props_root, "TrailLamp_Clearing", _ensure_r1_off_road(Vector2(10.6, -5.2), 0.7), true)
	_spawn_r1_trail_lantern(props_root, "TrailLamp_Pier", _ensure_r1_off_road(Vector2(-8.8, 12.0), 0.75), true)
	_spawn_r1_prop_sprite(props_root, "ClearingWoodpile", "res://assets/sprites/prop-woodpile.png", _ensure_r1_off_road(Vector2(10.6, -1.0), 0.85), 1.45, false, 0.72, -0.10)
	_spawn_r1_prop_sprite(props_root, "PierMooringStone", "res://assets/sprites/prop-mooring-stone.png", _ensure_r1_off_road(Vector2(-10.8, 17.5), 0.75), 1.05, false, 0.45, -0.08)

	# Lived-In Woodland Scenery Landmarks across Whispering Timberland (Broken Cart & Lakeside Fish Rack — Stone Shrines reserved for future quests!)
	var r1_cart_xz := _ensure_r1_off_road(Vector2(-20.4, 26.8), 1.6)
	_spawn_scenery_landmark(
		props_root, "R1BrokenCart", "res://assets/sprites/prop-broken-cart.png", r1_cart_xz, 2.25, false, 1.25, -0.08,
		"r1_broken_cart", "Abandoned Broken Cart",
		[
			"A weathered merchant handcart left off the timber trail years ago, one spoked wheel snapped off in the moss beside two overgrown crates.",
		]
	)
	# Relocated Pondside Fish Drying Rack to an open sunny grassy spot overlooking the NE pond curve (well clear of TrailLamp_Pier & rocks!)
	var r1_fish_rack_xz := Vector2(-10.8, 7.2)
	_spawn_scenery_landmark(
		props_root, "R1PondFishRack", "res://assets/sprites/prop-fish-rack.png", r1_fish_rack_xz, 1.88, false, 0.85, -0.06,
		"r1_pond_fish_rack", "Pondside Fish Drying Rack",
		[
			"Angler Silas's lashed-timber drying rack set out on the sunlit knoll beside Woodland Pond, hung with fresh trout and golden carp.",
		]
	)

func _spawn_r1_ranger_npc() -> void:
	var npc_root := Node3D.new()
	npc_root.name = "VillageNPCs"
	add_child(npc_root)

	var nd := {
		"id": "trailwarden_bram",
		"name": "Trailwarden Bram",
		"sprite": "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png",
		"portrait": "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png",
		"pos_xz": Vector2(4.6, -0.5),
		"height": 2.28,
		"lines": [
			"Welcome to Whispering Timberland, %s! You're well beyond the cottages of Sunmeadow now — nothing out here but tall timber, wild flora, and untamed Wildkin." % GameState.player_name,
			"Take the west path down to the Sunlit Woodland Pond if you've got your Fishing Rod — bass, golden carp, and catfish love the waters off that old wooden pier!",
			"Or follow the rocky spur east for Copper, Tin, and Iron veins, and explore the western loop for peaches, mushrooms, and silvermint. Stay sharp in the tall grass — wild Wildkin here are stronger than back in Sunmeadow!",
		],
	}

	var holder := Node3D.new()
	holder.name = str(nd["id"])
	var xz: Vector2 = nd["pos_xz"]
	holder.position = Vector3(xz.x, _sample_ground_y(xz.x, xz.y), xz.y)
	npc_root.add_child(holder)

	var sp := Sprite3D.new()
	var tex := GameState.load_crisp_tex(str(nd["sprite"]))
	if tex != null:
		sp.texture = tex
		sp.pixel_size = float(nd["height"]) / maxf(1.0, float(tex.get_height()))
		sp.centered = false
		sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.position = Vector3(0.0, -0.04, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.45
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var cmat := ShaderMaterial.new()
	cmat.shader = CrispCharShader
	cmat.set_shader_parameter("sprite_tex", tex)
	cmat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.89))
	sp.material_override = cmat
	holder.add_child(sp)

	var ao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.95, 0.56)
	ao.mesh = pm
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ao.material_override = smat
	ao.position = Vector3(0.0, 0.025, 0.0)
	ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ao)

	_bram_holder = holder
	_bram_marker_base_y = float(nd["height"]) + 1.05
	_sync_bram_quest_marker()
	if not GameState.state_changed.is_connected(_sync_bram_quest_marker):
		GameState.state_changed.connect(_sync_bram_quest_marker)

	var inter_entry := {
		"kind": "npc",
		"id": nd["id"],
		"label": "Talk to %s" % nd["name"],
		"pos_xz": xz,
		"pos_y": holder.position.y,
		"walk_xz": xz + Vector2(0.0, 1.55),
		"ring_xz": xz,
		"click_radius": 1.65,
		"has_4dir": true,
		"npc_data": nd,
		"is_npc": true,
	}
	player.interactables.append(inter_entry)

	var bram_waypoints: Array[Vector2] = [
		Vector2(4.6, -0.5),
		Vector2(5.2, -5.2),
		Vector2(7.6, -6.2),
		Vector2(7.8, 1.0),
	]
	_npc_agents.append({
		"id": str(nd["id"]),
		"node": holder,
		"sprite": sp,
		"mat": cmat,
		"home": xz,
		"height": float(nd["height"]),
		"base_height": float(nd["height"]),
		"base_tint": Color(1.0, 0.96, 0.89, 1.0),
		"stationary": false,
		"waypoints": bram_waypoints,
		"wp_idx": 1,
		"wait_timer": 1.6,
		"move_speed": 1.38,
		"has_4dir": true,
		"walk_tex": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-herbalist-bram.png"),
		"walk_diag_tex": _load_npc_diag_walk_tex("res://assets/sprites/npc_hd2d/walk-herbalist-bram.png"),
		"idle_tex": tex,
		"interactable": inter_entry,
		"state": "idle",
		"timer": 3.0,
		"target": xz,
		"walk_phase": 0.0,
		"dir4": "down",
		"dir8": "down",
		"phase": 0.7,
		"highlight_timer": 0.0,
	})

	# Spawn Living-Routine Woodland Pond Fisherman ("Pond Angler Silas"):
	# Fishes naturally into Woodland Pond -> stows pole -> walks to the fish drying rack -> inspects & reaches to adjust hanging fish -> walks back to fish!
	var silas_fish_xz := Vector2(-10.8, 11.2)
	var silas_rack_stand_xz := Vector2(-10.72, 8.05) # Centered cleanly directly in front of the 5 hanging fish!
	var silas_bobber := Vector3(-14.65, -0.48, 11.85)
	var silas_ag := _spawn_river_angler_npc(npc_root, {
		"id": "pond_angler_silas",
		"name": "Pond Angler Silas",
		"sprite": "res://assets/sprites/npc_hd2d/npc-pond-angler-fishing.png",
		"portrait": "res://assets/sprites/npc_hd2d/npc-pond-angler.png",
		"walk_sheet": "res://assets/sprites/npc_hd2d/walk-pond-angler.png",
		"tend_sheet": "res://assets/sprites/npc_hd2d/npc-pond-angler-tend.png",
		"pos_xz": silas_fish_xz,
		"walk_xz": silas_fish_xz + Vector2(1.45, 0.55),
		"height": 2.26,
		"foot_cx": 92.2,
		"tip_x_px": 765.0,
		"tip_y_px": 346.0,
		"flip_h": true,
		"stationary": false,
		"move_speed": 1.28,
		"bobber_pos": silas_bobber,
		"phase": 0.9,
		"lines": [
			"Afternoon, %s! Name's Silas — I spend my days out here by Woodland Pond switching between casting my bamboo rod and curing the morning's trout on my drying rack." % GameState.player_name,
			"Give the water a quiet moment and watch the surface rings — golden carp and plump bass love cruising right off the end of that timber pier.",
			"Nothing beats fresh air, a steady float, and smoked pond trout drying in the breeze!",
		],
	})
	if not silas_ag.is_empty():
		silas_ag["routine"] = "pond_angler"
		silas_ag["routine_state"] = "fishing"
		silas_ag["routine_timer"] = 35.0
		silas_ag["fish_pos_xz"] = silas_fish_xz
		silas_ag["rack_stand_xz"] = silas_rack_stand_xz

func _spawn_r1_ne_encampment() -> void:
	# Cozy Wayfarer Woodland Encampment nestled in Route 1's Northeast Clearing around (19.6, -13.6)!
	# Features 3 hand-painted traveler tents, a 2nd cookable campfire & kettle, camp bench, firewood,
	# trail lantern, and 3 animated 4-directional walking camp NPCs (Scout Kestrel, Prospector Dain & Mina)!
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if props_root == null or npc_root == null:
		return

	# 1. Permanent Cookable Campfire & Kettle dead-center on the NE cobblestone camp pad!
	_spawn_campfire_instance("r1_ne_camp_fire", R1_CAMP_CENTER, "pine_logs", true)

	# 2. Three Hand-Painted Woodland Camp Tents resting cleanly on the dirt clearing (zero buried corners, soft grounded AO!)
	var tent_specs: Array = [
		["R1_CampTent_Pavilion", "res://assets/sprites/prop-camp-tent-b.png", Vector2(18.6, -18.5), 3.85, false, 1.65, -0.10],
		["R1_CampTent_West",     "res://assets/sprites/prop-camp-tent-a.png", Vector2(14.5, -14.2), 3.25, false, 1.35, -0.10],
		["R1_CampTent_East",     "res://assets/sprites/prop-camp-tent-a.png", Vector2(24.7, -15.4), 3.20, true,  1.35, -0.10],
	]
	for ts in tent_specs:
		var t_pos: Vector2 = ts[2]
		var th := _spawn_r1_prop_sprite(props_root, str(ts[0]), str(ts[1]), t_pos, float(ts[3]), bool(ts[4]), float(ts[5]), float(ts[6]))
		if th != null:
			var ao := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			var ao_w := float(ts[3]) * 1.14
			pm.size = Vector2(ao_w, ao_w * 0.58)
			ao.mesh = pm
			var smat := StandardMaterial3D.new()
			smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
			smat.albedo_color = Color(0.10, 0.08, 0.06, 0.78)
			smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			smat.cull_mode = BaseMaterial3D.CULL_DISABLED
			ao.material_override = smat
			ao.position = Vector3(0.0, 0.025, 0.06)
			ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			th.add_child(ao)

	# 3. Cozy Hunter Camp Accents: Trail Lantern, Grounded Firewood (clear of Kestrel!), Flipped Hide Drying Frame & Rustic Camp Log Seat!
	_spawn_r1_trail_lantern(props_root, "TrailLamp_NECamp", Vector2(16.2, -10.8))
	_spawn_r1_prop_sprite(props_root, "NECampWoodpile", "res://assets/sprites/prop-woodpile.png", Vector2(21.8, -16.8), 1.42, true, 0.68, -0.10)
	_spawn_scenery_landmark(
		props_root, "NECampDryingFrame", "res://assets/sprites/prop-drying-frame.png", Vector2(24.6, -11.8), 2.18, true, 0.92, -0.06,
		"r1_camp_drying_frame", "Hunter's Hide & Herb Drying Frame",
		[
			"A sturdy lashed-pine drying frame built by the Hunters' Camp — tanned woodland hide stretched taut alongside hanging bundles of dried sage and lavender.",
		]
	)
	_spawn_scenery_landmark(
		props_root, "NECampArcheryTarget", "res://assets/sprites/prop-archery-target.png", Vector2(29.8, -14.8), 1.66, false, 0.62, -0.06,
		"r1_camp_archery_target", "Rustic Straw Archery Target",
		[
			"A braided straw practice target lashed onto a pine tripod east of the Hunters' Camp — three red-fletched arrows sit clustered tight around the bullseye.",
		]
	)

	var cbench_xz := Vector2(18.0, -10.4)
	var cb_gy := _sample_ground_y(cbench_xz.x, cbench_xz.y)
	_spawn_r1_prop_sprite(props_root, "NECampBench", "res://assets/sprites/prop-camp-log-seat.png", cbench_xz, 0.96, false, 0.56, -0.06)
	var cb_front_xz := cbench_xz + Vector2(0.0, 1.20)
	var cb_seat_pos := Vector3(cbench_xz.x - 0.15, cb_gy - 0.06, cbench_xz.y + 0.14)
	var cb_wk_pos := Vector3(cbench_xz.x - 1.50, cb_gy + 0.04, cbench_xz.y + 0.55)
	player.interactables.append({
		"kind": "bench",
		"id": "r1_ne_camp_bench",
		"label": "Rest on Camp Log Seat",
		"pos_xz": cbench_xz,
		"walk_xz": cb_front_xz,
		"ring_xz": cbench_xz,
		"click_radius": 1.65,
		"bench_data": {
			"id": "r1_ne_camp_bench",
			"name": "Camp Log Seat",
			"seat_label": "Camp Log Seat",
			"pos_xz": cbench_xz,
			"front_xz": cb_front_xz,
			"face_dir": "down",
			"seat_player": cb_seat_pos,
			"seat_wk": cb_wk_pos,
			"wk_stand": cb_wk_pos,
		},
	})

	# 4. Three Brand-New Animated 4-Directional Walking Camp Characters!
	var camp_npcs: Array[Dictionary] = [
		{
			"id": "camp_scout_kestrel",
			"name": "Scout Kestrel",
			"sprite": "res://assets/sprites/npc_hd2d/npc-camp-kestrel.png",
			"walk": "res://assets/sprites/npc_hd2d/walk-camp-kestrel.png",
			"pos_xz": Vector2(21.6, -15.8),
			"height": 2.24,
			"phase": 0.4,
			"waypoints": [
				Vector2(21.6, -15.8),
				Vector2(22.2, -13.2),
				Vector2(19.0, -15.9),
				Vector2(21.0, -11.4),
			],
			"lines": [
				"Easy step, %s — welcome to our Wayfarer Camp! We pitched tents in this sunny clearing to watch the deer trails up toward the Northern Pass." % GameState.player_name,
				"Try crouching with Ctrl or C when you spot a stag or woodland rabbit in the glades — they'll bolt in a heartbeat if you charge straight up!",
				"Before long we'll be crafting recurve bows and baited woodland traps right out here. Grab a seat by the fire whenever you need a breather!",
			],
		},
		{
			"id": "camp_prospector_dain",
			"name": "Huntsman Dain",
			"sprite": "res://assets/sprites/npc_hd2d/npc-camp-dain.png",
			"walk": "res://assets/sprites/npc_hd2d/walk-camp-dain.png",
			"pos_xz": Vector2(22.6, -9.2),
			"height": 2.28,
			"phase": 1.8,
			"waypoints": [
				Vector2(22.6, -9.2),
				Vector2(24.4, -10.2),
				Vector2(20.4, -9.2),
				Vector2(20.6, -13.0),
			],
			"lines": [
				"Easy footsteps out here, %s! Kestrel, Mina, and I pitched this hunter's camp right beside the northern timber trails to track stags and wild rabbits." % GameState.player_name,
				"Keep your eyes peeled along the eastern quarry ridge too — plenty of Copper, Tin, and Iron veins glint right beside the game paths.",
				"Once we finish stringing fresh yew bows and carving snare traps, I'll teach you every trick to proper woodland hunting!",
			],
		},
		{
			"id": "camp_cook_mina",
			"name": "Ranger Mina",
			"sprite": "res://assets/sprites/npc_hd2d/npc-camp-mina.png",
			"walk": "res://assets/sprites/npc_hd2d/walk-camp-mina.png",
			"pos_xz": Vector2(17.5, -14.2),
			"height": 2.22,
			"phase": 3.1,
			"waypoints": [
				Vector2(17.5, -14.2),
				Vector2(17.4, -12.2),
				Vector2(19.6, -15.6),
				Vector2(18.6, -12.1),
			],
			"lines": [
				"Pull up close to the kettle, %s! Fresh pine logs keep our stew simmering hot from sunrise straight past dusk." % GameState.player_name,
				"You're welcome to cook your Woodland Pond catch or forage herbs right on our campfire — click the fire any time to open the Cooking menu!",
				"Don't forget you can pack hearty snacks for your Wildkin to hold during battle, or feed them warm skewers to patch up any partner in your party!",
			],
		},
	]

	for nd in camp_npcs:
		var holder := Node3D.new()
		holder.name = str(nd["id"])
		var xz: Vector2 = nd["pos_xz"]
		holder.position = Vector3(xz.x, _sample_ground_y(xz.x, xz.y), xz.y)
		npc_root.add_child(holder)

		var sp := Sprite3D.new()
		var tex := GameState.load_crisp_tex(str(nd["sprite"]))
		if tex != null:
			sp.texture = tex
			sp.pixel_size = float(nd["height"]) / maxf(1.0, float(tex.get_height()))
			sp.centered = false
			sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
		sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		sp.position = Vector3(0.0, -0.04, 0.0)
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.alpha_scissor_threshold = 0.45
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var cmat := ShaderMaterial.new()
		cmat.shader = CrispCharShader
		cmat.set_shader_parameter("sprite_tex", tex)
		cmat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.89))
		sp.material_override = cmat
		holder.add_child(sp)

		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.95, 0.56)
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.025, 0.0)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

		var dain_tag_lbl: Node3D = null
		if str(nd["id"]) == "camp_prospector_dain":
			_dain_holder = holder
			dain_tag_lbl = _create_merchant_overhead_tag(holder, "Huntsman Dain\nBows, Arrows & Traps", float(nd["height"]) + 0.12)
			_sync_dain_quest_marker()
			if not GameState.state_changed.is_connected(_sync_dain_quest_marker):
				GameState.state_changed.connect(_sync_dain_quest_marker)
		elif str(nd["id"]) == "camp_cook_mina":
			_mina_holder = holder
			_sync_mina_quest_marker()
			if not GameState.state_changed.is_connected(_sync_mina_quest_marker):
				GameState.state_changed.connect(_sync_mina_quest_marker)

		var npc_dialog := {
			"id": nd["id"],
			"name": nd["name"],
			"portrait": nd["sprite"],
			"lines": nd["lines"],
		}
		var inter_entry := {
			"kind": "npc",
			"id": nd["id"],
			"label": "Talk to %s" % nd["name"],
			"pos_xz": xz,
			"pos_y": holder.position.y,
			"walk_xz": xz + Vector2(0.0, 1.50),
			"ring_xz": xz,
			"click_radius": 1.65,
			"has_4dir": true,
			"npc_data": npc_dialog,
			"is_npc": true,
		}
		player.interactables.append(inter_entry)

		var wp_typed: Array[Vector2] = []
		for wpt in nd["waypoints"]:
			wp_typed.append(wpt as Vector2)

		var camp_action_texs: Dictionary = {}
		var camp_stages: Array = []
		var init_stage_timer := 22.0 + float(nd["phase"]) * 2.5
		match str(nd["id"]):
			"camp_cook_mina":
				camp_action_texs["sit_fire"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-camp-mina-sit.png")
				holder.position = Vector3(18.22, _sample_ground_y(18.22, -13.38), -13.38)
				inter_entry["pos_xz"] = Vector2(18.22, -13.38)
				inter_entry["ring_xz"] = Vector2(18.22, -13.38)
				init_stage_timer = 12.5
				camp_stages = [
					{"kind": "action", "action_id": "sit_fire", "tex_key": "sit_fire", "frames": 2, "height_mult": 0.64, "flip_h": false, "dur_min": 10.0, "dur_max": 15.0},
					{"kind": "walk", "path": [Vector2(17.35, -14.25), Vector2(18.55, -12.15)], "speed": 1.28},
					{"kind": "action", "action_id": "inspect", "face_dir": "down_right", "alt_dir": "right", "dur_min": 7.0, "dur_max": 12.0},
					{"kind": "walk", "path": [Vector2(17.45, -13.55), Vector2(18.22, -13.38)], "speed": 1.28},
				]
			"camp_scout_kestrel":
				camp_action_texs["hide"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-camp-kestrel-hide.png")
				# Positioned squarely in front-left (SW) of NECampDryingFrame (24.6, -11.8), facing NORTHEAST directly into the stretched tan deerskin hide!
				holder.position = Vector3(24.06, _sample_ground_y(24.06, -11.26), -11.26)
				inter_entry["pos_xz"] = Vector2(24.06, -11.26)
				inter_entry["ring_xz"] = Vector2(24.06, -11.26)
				camp_stages = [
					{"kind": "action", "action_id": "hide", "tex_key": "hide", "frames": 2, "height_mult": 1.0, "flip_h": false, "dur_min": 20.0, "dur_max": 32.0},
					{"kind": "walk", "path": [Vector2(22.25, -13.55), Vector2(21.65, -15.80), Vector2(19.25, -15.85)], "speed": 1.34},
					{"kind": "action", "action_id": "inspect", "face_dir": "up", "alt_dir": "up_right", "dur_min": 8.0, "dur_max": 14.0},
					{"kind": "walk", "path": [Vector2(21.75, -15.30), Vector2(22.85, -12.65), Vector2(24.06, -11.26)], "speed": 1.34},
				]
			"camp_prospector_dain":
				camp_action_texs["warm"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-camp-dain-warm.png")
				holder.position = Vector3(20.32, _sample_ground_y(20.32, -14.32), -14.32)
				inter_entry["pos_xz"] = Vector2(20.32, -14.32)
				inter_entry["ring_xz"] = Vector2(20.32, -14.32)
				camp_stages = [
					{"kind": "action", "action_id": "warm", "tex_key": "warm", "frames": 2, "height_mult": 1.0, "flip_h": false, "dur_min": 22.0, "dur_max": 34.0},
					{"kind": "walk", "path": [Vector2(21.25, -11.65), Vector2(22.20, -9.80), Vector2(20.40, -9.80)], "speed": 1.32},
					{"kind": "action", "action_id": "inspect", "face_dir": "down", "alt_dir": "down_left", "dur_min": 8.0, "dur_max": 14.0},
					{"kind": "walk", "path": [Vector2(21.15, -12.10), Vector2(20.32, -14.32)], "speed": 1.32},
				]

		_npc_agents.append({
			"id": str(nd["id"]),
			"node": holder,
			"sprite": sp,
			"shop_tag_lbl": dain_tag_lbl,
			"mat": cmat,
			"home": xz,
			"height": float(nd["height"]),
			"base_height": float(nd["height"]),
			"base_tint": Color(1.0, 0.96, 0.89, 1.0),
			"stationary": false,
			"routine": "stages",
			"stages": camp_stages,
			"stage_idx": 0,
			"stage_wp_idx": 0,
			"stage_timer": init_stage_timer,
			"action_phase": float(nd["phase"]),
			"action_last_pulse": -1,
			"action_textures": camp_action_texs,
			"waypoints": wp_typed,
			"wp_idx": 1,
			"wait_timer": 1.2 + float(nd["phase"]) * 0.4,
			"move_speed": 1.32,
			"has_4dir": true,
			"walk_tex": GameState.load_crisp_tex(str(nd["walk"])),
			"walk_diag_tex": _load_npc_diag_walk_tex(str(nd["walk"])),
			"idle_tex": tex,
			"interactable": inter_entry,
			"state": "idle",
			"timer": 2.4,
			"target": xz,
			"walk_phase": 0.0,
			"dir4": "down",
			"dir8": "down",
			"phase": float(nd["phase"]),
			"highlight_timer": 0.0,
		})
		if str(nd["id"]) == "camp_cook_mina":
			_mina_agent = _npc_agents[_npc_agents.size() - 1]
			_mina_agent["walk_side_6f"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-camp-mina-side-6f.png")
			_mina_agent["walk_up_6f"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-camp-mina-up-6f.png")
	_spawn_r1_northern_pass_scouts(npc_root)
	_sync_northern_pass_ambush_state()

func _spawn_r1_timber_forest() -> void:
	_timber_trees.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var stump_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")

	# 44 Curated Choppable Woodland Timber Trees — OSRS-authentic density:
	# Dense, abundant Lv.1 Meadow Birches everywhere (~34), with just a few spaced-out Lv.15 Oaks (4),
	# 3 Lv.30 Highland Pines on the deep northern/east ridges, and 2 Lv.45 Silver Willows beside the Woodland Pond!
	# Format: [species_id, Vector2(x, z), world_h, flip_h]
	var tree_specs: Array = [
		# --- South Trailhead & Entry Woods (Dense Lv.1 Meadow Birch + 1 Oak!) ---
		["meadow_birch",   Vector2(-7.8, 35.5),  6.6, false],
		["meadow_birch",   Vector2(8.5, 34.8),   6.8, true],
		["meadow_birch",   Vector2(-15.5, 34.0), 7.0, false],
		["meadow_birch",   Vector2(16.2, 33.2),  7.1, true],
		["meadow_birch",   Vector2(-6.8, 26.8),  6.5, true],
		["meadow_birch",   Vector2(9.2, 24.5),   6.9, false],
		["meadow_birch",   Vector2(18.5, 22.8),  7.0, false],
		["sunmeadow_oak",  Vector2(28.5, 28.5),  7.8, true],
		["meadow_birch",   Vector2(-28.0, 32.5), 6.9, false],

		# --- Sunlit Woodland Pond Shoreline (2 Silver Willows Lv.45 + Lv.1 Birches — Pier & south shoreline 100% open!) ---
		["silver_willow",  Vector2(-27.2, 19.6), 7.2, false],
		["meadow_birch",   Vector2(-28.2, 8.2),  6.9, true],
		["silver_willow",  Vector2(-16.8, 4.8),  7.0, false],
		["meadow_birch",   Vector2(-24.8, 25.6), 6.6, true],
		["meadow_birch",   Vector2(-7.0, 29.2),  6.4, false],

		# --- Central Timberland Heart (Dense Lv.1 Meadow Birch + 1 Oak!) ---
		["meadow_birch",   Vector2(-4.5, 11.5),  6.6, false],
		["meadow_birch",   Vector2(-7.8, 1.5),   7.0, true],
		["meadow_birch",   Vector2(-16.0, -3.5), 6.8, false],
		["sunmeadow_oak",  Vector2(-11.5, -11.8), 7.6, false],
		["meadow_birch",   Vector2(-1.2, -9.2),  6.5, true],
		["meadow_birch",   Vector2(12.2, 12.2),  6.9, false],
		["meadow_birch",   Vector2(14.0, -10.5), 6.7, true],
		["meadow_birch",   Vector2(19.5, 12.0),  7.0, false],

		# --- West Foraging Loop & Western Woods (Dense Lv.1 Birch + 1 Oak + 1 Highland Pine!) ---
		["meadow_birch",   Vector2(-36.5, 19.5), 7.0, true],
		["meadow_birch",   Vector2(-37.8, 5.5),  6.9, false],
		["sunmeadow_oak",  Vector2(-36.2, -9.5), 7.6, false],
		["highland_pine",  Vector2(-35.2, -23.0), 8.2, true],
		["meadow_birch",   Vector2(-25.5, -28.5), 7.0, false],
		["meadow_birch",   Vector2(-15.5, -8.5), 6.6, true],
		["meadow_birch",   Vector2(-36.5, -34.0), 7.1, false],

		# --- East Quarry Ridge Fringes (Dense Lv.1 Birch + 1 Highland Pine!) ---
		["meadow_birch",   Vector2(35.8, 15.2),  7.0, false],
		["meadow_birch",   Vector2(37.2, 1.5),   6.9, true],
		["highland_pine",  Vector2(36.5, -13.5), 8.2, false],
		["meadow_birch",   Vector2(34.5, -27.5), 7.0, true],
		["meadow_birch",   Vector2(28.5, 10.5),  6.9, true],

		# --- Northern Deepwood & Highlands Approach (Dense Lv.1 Birch + 1 Oak + 1 Highland Pine!) ---
		["highland_pine",  Vector2(-11.5, -31.5), 8.3, false],
		["meadow_birch",   Vector2(11.8, -30.2),  7.0, true],
		["meadow_birch",   Vector2(-8.8, -38.2),  6.7, true],
		["meadow_birch",   Vector2(9.2, -37.5),   6.9, false],
		["meadow_birch",   Vector2(-19.5, -37.2), 7.1, false],
		["sunmeadow_oak",  Vector2(20.5, -36.5),  7.7, true],
		["meadow_birch",   Vector2(-16.5, -24.5), 6.8, false],
		["meadow_birch",   Vector2(15.2, -24.8),  6.9, true],
		["meadow_birch",   Vector2(-26.5, 29.0),  6.8, false],
		["meadow_birch",   Vector2(24.5, 34.5),   6.8, true],
	]

	var t_idx := 0
	for spec in tree_specs:
		var sp_id: String = str(spec[0])
		var pxz: Vector2 = _ensure_r1_off_road(spec[1], 1.65)
		if not _is_r1_clear_of_roads(pxz.x, pxz.y, 1.35):
			continue
		# Keep the scenic south front of the Wooden Fishing Pier & the NE Wayfarer Encampment 100% open!
		if pxz.x > -20.5 and pxz.x < -8.0 and pxz.y > 12.0 and pxz.y < 25.5:
			continue
		if pxz.distance_to(R1_CAMP_CENTER) < R1_CAMP_CLEAR_R:
			continue
		var holder := _spawn_extra_timber_tree(props_root, "R1_Timber_%02d" % t_idx, sp_id, pxz, float(spec[2]), bool(spec[3]))
		if holder != null:
			var spr := holder.get_node_or_null("Sprite") as Sprite3D
			if spr != null:
				# Attach modest hand-painted bracket fungi / shelf mushrooms onto the shaded bark of select older oaks, pines & birches!
				var add_fungi := (sp_id == "sunmeadow_oak" or sp_id == "highland_pine" or (t_idx in [2, 9, 17]))
				if add_fungi:
					var ftex := GameState.load_crisp_tex("res://assets/sprites/prop-bracket-fungi.png")
					if ftex != null:
						var fsp := Sprite3D.new()
						fsp.name = "TrunkBracketFungi"
						fsp.texture = ftex
						fsp.centered = true
						fsp.pixel_size = (0.54 if sp_id != "meadow_birch" else 0.44) / maxf(1.0, float(ftex.get_height()))
						var f_flip := (t_idx % 2 == 1)
						fsp.flip_h = f_flip
						fsp.position = Vector3(-0.24 if f_flip else 0.24, 1.38 if sp_id != "meadow_birch" else 1.24, 0.04)
						fsp.shaded = true
						fsp.double_sided = true
						fsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
						fsp.alpha_scissor_threshold = 0.40
						fsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						fsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						spr.add_child(fsp)
				_register_timber_tree_node("r1_tree_%02d" % t_idx, holder, spr, sp_id, stump_tex)
				t_idx += 1

	# HYBRID OPTION 4: Natural Layered Mossy Stone Cliff Ridges framing ALL 4 outer borders of Route 1!
	# ZERO unchoppable fake-wall trees anywhere — every single tree in Whispering Timberland is 100% real & choppable!
	var rim_root := Node3D.new()
	rim_root.name = "PerimeterCliffRidges"
	add_child(rim_root)

	# North & South limestone cliff ridges locking FLUSH into BOTH upper rock shoulders of the 9.6m carved-rock archways!
	# Along the South border (facing Sunmeadow Village), add a raised upper cliff tier flanking the archway so the
	# mountainside towers ABOVE the archway brow — matching Sunmeadow North's exact towering cliff silhouette!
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
			var seg_h := 6.6 if is_north else 7.4
			var seg_n := _spawn_cliff_ridge_segment(rim_root, "R1Cliff_%s_%02d" % ["N" if is_north else "S", xi], Vector2(cx, cz), seg_h, (xi % 2 == 1), Color(1.00, 0.98, 0.94, 1.0) if is_abut else Color(0.98, 0.96, 0.92, 1.0))
			if not is_north and seg_n != null:
				seg_n.position.y += 0.65
		# Second higher terraced ridge rising ABOVE the front cliff & archway brow on BOTH North AND South borders!
		var back_xs: Array[float] = [-40.0, -27.0, -13.8, 13.8, 27.0, 40.0]
		var back_z := -46.8 if is_north else 39.8
		var back_h := 7.2 if is_north else 7.6
		for bx in back_xs:
			var bn := _spawn_cliff_ridge_segment(rim_root, "R1CliffBack%s_%d" % ["N" if is_north else "S", int(bx + 50.0)], Vector2(bx, back_z), back_h, (int(bx) % 2 == 0), Color(0.93, 0.94, 0.90, 1.0))
			if not is_north and bn != null:
				bn.position.y += 1.65

	# West & East Natural North-South Dense Woodland Forest Rim (replaces awkward E-W stacked cliff slabs!)
	# Pairs deep forest shade, dense layered pines/birches, mossy boulders, and fallen hollow logs running naturally North-South!
	var side_rng := RandomNumberGenerator.new()
	side_rng.seed = 41927
	var side_tree_texs: Array[String] = [
		"res://assets/sprites/prop-pine-25d.png",
		"res://assets/sprites/prop-tree-birch-25d.png",
		"res://assets/sprites/prop-oak-25d.png",
	]
	for side_sign: float in [-1.0, 1.0]:
		var sname: String = "W" if side_sign < 0.0 else "E"
		var z_cur := -38.5
		var si := 0
		while z_cur <= 38.5:
			# Front treeline row (dense, slightly deeper forest shade) + back depth row
			for layer_i in range(2):
				var sx := side_sign * (44.8 + float(layer_i) * 4.4 + side_rng.randf_range(-1.1, 1.2))
				var sz := z_cur + side_rng.randf_range(-1.4, 1.4)
				var t_path := side_tree_texs[(si + layer_i) % side_tree_texs.size()]
				var t_h := side_rng.randf_range(6.4, 8.2) + float(layer_i) * 0.7
				var t_tint := Color(0.84, 0.90, 0.82, 1.0) if layer_i == 0 else Color(0.70, 0.78, 0.70, 1.0)
				var tsp := _spawn_border_mirror_sprite(rim_root, "R1SideWood_%s_%02d_%d" % [sname, si, layer_i], t_path, Vector2(sx, sz), 0.0, t_h, side_rng.randf() < 0.5, Callable(self, "_sample_ground_y"), -0.14)
				if tsp != null:
					tsp.modulate = t_tint
			# Natural mossy boulder / fallen log undergrowth tucked organically along the N-S treeline edge!
			if si % 2 == 0:
				var bx := side_sign * (43.4 + side_rng.randf_range(-0.6, 0.9))
				var bz := z_cur + side_rng.randf_range(-1.0, 1.0)
				var b_tex := "res://assets/sprites/prop-wild-outcrop-25d.png" if (si % 4 == 0) else "res://assets/sprites/prop-wild-hollow-log.png"
				var b_h := side_rng.randf_range(1.65, 2.35) if (si % 4 == 0) else side_rng.randf_range(1.25, 1.65)
				var bsp := _spawn_border_mirror_sprite(rim_root, "R1SideEdge_%s_%02d" % [sname, si], b_tex, Vector2(bx, bz), 0.0, b_h, side_sign > 0.0, Callable(self, "_sample_ground_y"), -0.12)
				if bsp != null:
					bsp.modulate = Color(0.92, 0.94, 0.88, 1.0)
			z_cur += 4.2
			si += 1

	# OPTION A EXACT SOUTH BORDER MIRROR: Looking South past Route 1's South Gate literally shows Sunmeadow Village!
	# Exact coordinate transform from Sunmeadow -> Route 1 South: delta = Vector2(+0.2, +79.8)
	var mirror_root := Node3D.new()
	mirror_root.name = "SunmeadowSouthBorderMirror"
	rim_root.add_child(mirror_root)
	var r1_excl: Array = []

	# Sunmeadow North Signpost, Wildbound Guildhall, Sanctuary Lodge, Cottages, Peach & Sunapple Trees at exact world offsets!
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_NorthSign",   "res://assets/sprites/prop-signpost.png",           Vector2(3.8, 46.6),   0.0, 2.05, false, Callable(self, "_sample_ground_y"), -0.05)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_Guildhall",   "res://assets/sprites/prop-guildhall-c1.png",       Vector2(-12.4, 65.6), 0.019444445, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_Sanctuary",   "res://assets/sprites/prop-lodge-c1.png",           Vector2(12.8, 65.6),  0.019285715, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_PeachTree",   "res://assets/sprites/prop-tree-blossom.png",       Vector2(-20.2, 67.2), 0.0, 6.4, false, Callable(self, "_sample_ground_y"), -0.10)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_AppleTree",   "res://assets/sprites/prop-tree-sunapple.png",      Vector2(20.8, 66.8),  0.0, 6.5, false, Callable(self, "_sample_ground_y"), -0.10)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_YourHome",    "res://assets/sprites/prop-house-thatch-left.png",  Vector2(-26.6, 66.6), 0.030522088, 0.0, true, Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_OrinCottage", "res://assets/sprites/prop-house-thatch-left.png",  Vector2(26.8, 64.4),  0.030522088, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)

	# Keep mirrored village buildings, front yards & central village meadow clear of random distant trees!
	r1_excl.append(Vector3(3.8, 46.6, 2.8))
	r1_excl.append(Vector3(-12.4, 65.6, 8.8))
	r1_excl.append(Vector3(12.8, 65.6, 8.8))
	r1_excl.append(Vector3(-20.2, 67.2, 5.2))
	r1_excl.append(Vector3(20.8, 66.8, 5.2))
	r1_excl.append(Vector3(-26.6, 66.6, 7.2))
	r1_excl.append(Vector3(26.8, 64.4, 7.2))
	r1_excl.append(Vector3(0.0, 62.0, 9.5))

	# Exact Sunmeadow northern meadow trees right south of the archway so the foliage silhouette matches Sunmeadow North!
	for sm_tr in [
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(-8.6, 48.2),  7.0, false],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(9.2, 48.4),   7.1, true],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(-17.8, 49.4), 7.2, true],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(18.6, 49.6),  7.0, false],
		["res://assets/sprites/prop-pine-25d.png",       Vector2(23.2, 56.5),  8.0, false],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(-24.0, 52.0), 7.0, false],
	]:
		_spawn_border_mirror_sprite(mirror_root, "MirrorSM_Tree_%d" % r1_excl.size(), str(sm_tr[0]), sm_tr[1], 0.0, float(sm_tr[2]), bool(sm_tr[3]), Callable(self, "_sample_ground_y"), -0.08)
		r1_excl.append(Vector3(float(sm_tr[1].x), float(sm_tr[1].y), 4.2))

	# Lush distant woodland backdrop beyond ALL 4 borders (skipping Sunmeadow's mirrored buildings & yards!)
	_spawn_distant_horizon_woods(rim_root, {
		"seed": 51091,
		"inner_rect": Rect2(-46.5, -45.5, 93.0, 91.5),
		"outer_rect": Rect2(-74.0, -72.0, 148.0, 144.0),
		"clear_x_roads": [Vector2(0.0, 5.4)],
		"exclude_circles": r1_excl,
	})

func _spawn_r1_harvest_nodes() -> void:
	_harvest_nodes.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# Rich Woodland Foraging Glade & Trailside Botanicals (Lv.1 -> Lv.70!)
	var patch_specs: Array = [
		# Fruit Trees in the sunny West Foraging Glade!
		["sunapple_tree",      Vector2(-24.2, -1.8),  false],
		["blossom_peach_tree", Vector2(-21.6, -13.5), true],

		# Wild Berry Bushes (Lv.1) along South & West trails
		["wild_berry_bush",    Vector2(-5.5, 31.2),   false],
		["wild_berry_bush",    Vector2(6.4, 18.8),    true],
		["wild_berry_bush",    Vector2(-15.8, 25.5),  false],
		["wild_berry_bush",    Vector2(-32.8, 10.2),  true],

		# Meadow Mushroom Patches (Lv.12) in shaded timber hollows
		["meadow_mushroom",    Vector2(-9.5, 29.0),   false],
		["meadow_mushroom",    Vector2(-25.8, 1.5),   true],
		["meadow_mushroom",    Vector2(9.2, -18.2),   false],
		["meadow_mushroom",    Vector2(-6.8, -26.5),  true],

		# Silvermint Herbs (Lv.25) near the Woodland Pond & West Loop
		["silvermint_herb",    Vector2(-23.0, 21.0),  false],
		["silvermint_herb",    Vector2(-14.2, 6.2),   true],
		["silvermint_herb",    Vector2(-28.2, -5.5),  false],

		# Golden Lavender (Lv.40) in sunlit NW clearing
		["golden_lavender",    Vector2(-17.8, -17.5), false],
		["golden_lavender",    Vector2(-27.5, -13.2), true],

		# Twilight Glowcap Mushrooms (Lv.55) in deep shady northern hollows
		["glowcap_mushroom",   Vector2(-31.8, -26.2), false],
		["glowcap_mushroom",   Vector2(10.5, -34.2),  true],

		# Starberry Briar (Lv.70) prized deep-north woodland bush
		["starberry_briar",    Vector2(-13.8, -35.8), false],
	]

	var h_idx := 0
	for ps in patch_specs:
		var sp_id: String = str(ps[0])
		var is_t := ("tree" in sp_id)
		var margin := 1.95 if is_t else 1.35
		var pxz: Vector2 = _ensure_r1_clear_and_visible(ps[1], margin, is_t)
		if not _is_r1_clear_of_roads(pxz.x, pxz.y, 1.0) or _is_visually_occluded_by_tall_prop(pxz, is_t):
			continue
		var spawned := _spawn_harvest_patch(props_root, "R1_Harvest_%02d" % h_idx, sp_id, pxz, bool(ps[2]))
		if not spawned.is_empty():
			_register_harvest_node("r1_harvest_%02d" % h_idx, spawned["holder"], spawned["sprite"], spawned["depleted"], sp_id, spawned["glow"])
			h_idx += 1

func _spawn_r1_mining_ridge() -> void:
	_mining_spots.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# Rocky Quarry Outcrops & Ore Veins relocated cleanly to the Far East & Southeast Quarry Ridge
	# (completely clear of the new NE Wayfarer Encampment & smooth curved roads!)
	var rock_specs: Array = [
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(22.5, 9.8),   3.2, false, 1.35],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(33.4, 4.5),   3.8, true,  1.50],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(35.8, -7.8),  4.0, false, 1.55],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(34.5, -21.2), 3.6, true,  1.40],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(25.2, -31.8), 3.1, false, 1.25],
		["res://assets/sprites/prop-boulder.png",          Vector2(30.2, 8.2),   1.65, false, 0.75],
		["res://assets/sprites/prop-boulder.png",          Vector2(32.5, -14.2), 1.85, true,  0.80],
	]
	for ri in range(rock_specs.size()):
		var rs: Array = rock_specs[ri]
		var rpos: Vector2 = _ensure_r1_off_road(rs[1], 1.75)
		if rpos.distance_to(R1_CAMP_CENTER) < R1_CAMP_CLEAR_R + 1.0:
			continue
		_spawn_r1_prop_sprite(props_root, "R1_QuarryRock_%02d" % ri, str(rs[0]), rpos, float(rs[2]), bool(rs[3]), float(rs[4]))

	# 7 Weighted Ore Vein Spots strictly OFF-ROAD & well clear of the NE Encampment along the Far East/SE Quarry Ridge!
	var spots: Array[Dictionary] = [
		{"id": "r1_quarry_copper_0", "pos_xz": Vector2(20.5, 6.2),   "ores": [{"species": "copper_vein", "weight": 85}, {"species": "tin_vein", "weight": 15}]},
		{"id": "r1_quarry_copper_1", "pos_xz": Vector2(27.2, 5.4),   "ores": [{"species": "copper_vein", "weight": 80}, {"species": "tin_vein", "weight": 20}]},
		{"id": "r1_quarry_tin_0",    "pos_xz": Vector2(33.2, -1.8),  "ores": [{"species": "tin_vein", "weight": 75}, {"species": "copper_vein", "weight": 25}]},
		{"id": "r1_quarry_tin_1",    "pos_xz": Vector2(33.8, -11.8), "ores": [{"species": "tin_vein", "weight": 70}, {"species": "iron_vein", "weight": 30}]},
		{"id": "r1_quarry_iron_0",   "pos_xz": Vector2(32.2, -18.5), "ores": [{"species": "iron_vein", "weight": 75}, {"species": "tin_vein", "weight": 25}]},
		{"id": "r1_quarry_iron_1",   "pos_xz": Vector2(29.8, -25.8), "ores": [{"species": "iron_vein", "weight": 70}, {"species": "silver_vein", "weight": 30}]},
		{"id": "r1_quarry_rich_0",   "pos_xz": Vector2(23.8, -29.2), "ores": [{"species": "silver_vein", "weight": 45}, {"species": "iron_vein", "weight": 40}, {"species": "tin_vein", "weight": 15}]},
	]
	for sp_cfg in spots:
		var safe_ore_xz := _ensure_r1_clear_and_visible(sp_cfg["pos_xz"], 1.45, false)
		_register_mining_spot(props_root, str(sp_cfg["id"]), safe_ore_xz, sp_cfg["ores"])

func _spawn_r1_pond_fishing_spots() -> void:
	_dynamic_fish_spots.clear()
	var spots_root := Node3D.new()
	spots_root.name = "DynamicFishingSpots"
	add_child(spots_root)

	# 4 Scenic Woodland Pond Fishing Spots (3 active at once — including right off the newly centered Wooden Fishing Pier tip!)
	var candidates: Array[Dictionary] = [
		{"id": "r1_pond_pier_tip",   "label": "Rippling Pond Spot (Wooden Pier)",  "water_xz": Vector2(-16.8, 14.0), "bank_xz": Vector2(-14.1, 14.4)},
		{"id": "r1_pond_north_cove", "label": "Rippling Pond Spot (North Cove)",   "water_xz": Vector2(-18.6, 10.2), "bank_xz": Vector2(-18.6, 6.2)},
		{"id": "r1_pond_south_reed", "label": "Rippling Pond Spot (South Reeds)",  "water_xz": Vector2(-17.8, 16.6), "bank_xz": Vector2(-17.5, 20.8)},
		{"id": "r1_pond_west_shade", "label": "Rippling Pond Spot (Willow Shade)", "water_xz": Vector2(-22.2, 13.2), "bank_xz": Vector2(-27.2, 13.2)},
	]

	for i in range(candidates.size()):
		var c: Dictionary = candidates[i]
		var wxz: Vector2 = c["water_xz"]
		var bxz: Vector2 = c["bank_xz"]

		var spot_root := Node3D.new()
		spot_root.name = str(c["id"])
		spot_root.position = Vector3(wxz.x, -0.50, wxz.y)
		spots_root.add_child(spot_root)

		var vfx := _create_natural_fishing_spot_vfx(spot_root)

		var inter := {
			"kind": "fishing",
			"id": str(c["id"]),
			"label": str(c["label"]),
			"habitat": "pond",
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
			"phase_offset": float(i) * 0.41,
		})

	var initial_ids := ["r1_pond_pier_tip", "r1_pond_north_cove", "r1_pond_south_reed"]
	for sp in _dynamic_fish_spots:
		_set_fish_spot_active(sp, str(sp["id"]) in initial_ids, randf_range(65.0, 175.0))

func _spawn_r1_tall_grass_glades() -> void:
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

	# 13 Abundant, Lush Organic Woodland Tall-Grass Encounter Glades across the entire route (strictly OFF dirt roads!)
	var glades: Array = [
		[-13.5, 32.5, 10.2, 7.6, 1.4],   # SW Entry Meadow
		[-31.5, 29.0, 9.2, 8.0,  2.1],   # Far SW Deep Meadow
		[15.5, 30.5,  10.8, 7.8, 2.7],   # SE Forest Glade
		[31.5, 24.5,  8.5, 8.2,  3.3],   # Far SE Woodland Clearing
		[15.5, 12.5,  9.0, 7.8,  3.9],   # East Midwood Meadow
		[-4.5, 17.5,  6.2, 6.0,  4.4],   # Central South Meadow
		[-10.2, -3.5, 10.0, 8.2, 5.1],   # Heartwood Clearing Glade
		[-32.0, 4.0,  8.2, 9.5,  5.8],   # West Pondside Meadow
		[-27.5, -15.5, 9.5, 8.0, 6.5],   # NW Deep Forage Glade
		[-13.5, -31.0, 10.8, 7.8, 7.8],  # North-West Timber Glade
		[-31.5, -31.5, 8.8, 7.8, 8.4],   # Far NW Forest Clearing
		[13.5, -30.5, 10.5, 7.8, 9.1],   # North-East Timber Glade
		[28.0, -30.0, 8.5, 7.2,  9.8],   # Far NE Quarry Rim Meadow
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 67419
	var idx := 0
	var step_x := 1.12
	var step_z := 0.94
	var row_i := 0
	var gz := -41.0
	while gz <= 40.0:
		var x_off := (step_x * 0.5) if (row_i % 2 == 1) else 0.0
		var gx := -41.0 + x_off
		while gx <= 41.0:
			var jx := gx + rng.randf_range(-0.44, 0.44)
			var jz := gz + rng.randf_range(-0.36, 0.36)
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
			# Strictly NEVER grow tall grass on dirt trails, cobblestone clearing, pond, gatehouse stonework, or covering harvestable plants/ore!
			if not _is_r1_clear_of_roads(jx, jz, 0.85):
				gx += step_x; continue
			var pt_xz := Vector2(jx, jz)
			if pt_xz.distance_to(Vector2(0.0, 41.4)) < 6.4 or pt_xz.distance_to(Vector2(0.0, -40.8)) < 6.4 or pt_xz.distance_to(R1_CAMP_CENTER) < R1_CAMP_CLEAR_R:
				gx += step_x; continue
			var near_node := false
			for hn in _harvest_nodes.values():
				if Vector2(jx, jz).distance_to(hn["pos_xz"]) < 1.25:
					near_node = true; break
			if not near_node:
				for ms in _mining_spots.values():
					if Vector2(jx, jz).distance_to(ms["pos_xz"]) < 1.35:
						near_node = true; break
			if near_node:
				gx += step_x; continue

			var gy := _sample_ground_y(jx, jz)
			var roll := rng.randf()
			var chosen_tex: Texture2D = tex_pool[0] if roll < 0.56 else (tex_pool[1] if roll < 0.80 else tex_pool[2])
			var tuft_h := rng.randf_range(0.95, 1.32)

			var sp := Sprite3D.new()
			sp.name = "R1TallGrass_%04d" % idx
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
			sp.alpha_scissor_threshold = 0.38
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			var tint_v := rng.randf_range(0.92, 1.04)
			sp.modulate = Color(tint_v, tint_v * 0.99, tint_v * 0.92, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_g.add_child(sp)

			_tall_grass_tufts.append({
				"sprite": sp,
				"x": jx,
				"z": jz,
				"pos_xz": Vector2(jx, jz),
				"phase": rng.randf_range(0.0, TAU),
				"wind_amp": rng.randf_range(1.6, 3.0),
				"rustle": 0.0,
				"rustle_dir": 1.0,
			})
			idx += 1
			gx += step_x
		gz += step_z
		row_i += 1

	# Register encounter Rect2 zones on PlayerController!
	player.tall_grass_zones.clear()
	for gl in glades:
		var cx := float(gl[0]); var cz := float(gl[1])
		var rx := float(gl[2]) * 0.92; var rz := float(gl[3]) * 0.92
		player.tall_grass_zones.append(Rect2(cx - rx, cz - rz, rx * 2.0, rz * 2.0))

func _spawn_r1_forest_floor_details() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var floor_root := Node3D.new()
	floor_root.name = "ForestFloorDetails"
	add_child(floor_root)

	# 1. Hand-placed Scenic Woodland Landmarks (Mossy Hollow Logs, Boulders, Ancient Stumps & Fern Beds!)
	var landmarks: Array = [
		["res://assets/sprites/prop-wild-hollow-log.png", Vector2(-6.5, 19.2),   1.35, false, 0.72],
		["res://assets/sprites/prop-wild-hollow-log.png", Vector2(12.2, 2.8),    1.40, true,  0.72],
		["res://assets/sprites/prop-wild-hollow-log.png", Vector2(-19.2, -23.5), 1.38, false, 0.72],
		["res://assets/sprites/prop-wild-stump.png",      Vector2(7.5, 29.8),    1.10, false, 0.50],
		["res://assets/sprites/prop-wild-stump.png",      Vector2(-12.5, 3.2),   1.12, true,  0.50],
		["res://assets/sprites/prop-wild-stump.png",      Vector2(3.5, -26.5),   1.08, false, 0.50],
		["res://assets/sprites/prop-mossy-stones.png",    Vector2(-27.4, 16.8),  1.15, false, 0.55],
		["res://assets/sprites/prop-mossy-stones.png",    Vector2(-14.2, 8.2),   1.10, true,  0.55],
		["res://assets/sprites/prop-mossy-stones.png",    Vector2(10.5, -8.5),   1.12, false, 0.55],
		["res://assets/sprites/prop-boulder.png",         Vector2(-30.5, 22.8),  1.75, false, 0.78],
		["res://assets/sprites/prop-boulder.png",         Vector2(-29.2, -19.5), 1.65, true,  0.74],
		["res://assets/sprites/prop-boulder.png",         Vector2(14.8, -35.8),  1.70, false, 0.76],
	]
	for li in range(landmarks.size()):
		var lm: Array = landmarks[li]
		var safe_lm := _ensure_r1_off_road(lm[1], 1.45)
		_spawn_r1_prop_sprite(props_root, "R1_Landmark_%02d" % li, str(lm[0]), safe_lm, float(lm[2]), bool(lm[3]), float(lm[4]))

	# 2. Natural Scatter of Ferns, Fallen Branches, Mossy Pebbles, Weed Tufts & Wildflowers across the Forest Floor!
	var rng := RandomNumberGenerator.new()
	rng.seed = 88213
	var decor_pool: Array = [
		["res://assets/sprites/prop-wild-ferns.png",        0.95, 1.25],
		["res://assets/sprites/prop-wildflowers.png",       0.78, 1.05],
		["res://assets/sprites/prop-flower-buttercup.png",  0.62, 0.82],
		["res://assets/sprites/prop-flower-clover.png",     0.58, 0.78],
		["res://assets/sprites/prop-flower-forgetmenot.png", 0.62, 0.84],
		["res://assets/sprites/prop-weed-tuft.png",         0.68, 0.92],
		["res://assets/sprites/prop-fallen-branch.png",     0.72, 0.98],
		["res://assets/sprites/prop-town-rock-a.png",       0.55, 0.78],
		["res://assets/sprites/prop-town-rock-b.png",       0.55, 0.78],
	]
	_village_flower_spots.clear()
	for i in range(155):
		var rx := rng.randf_range(-40.5, 40.5)
		var rz := rng.randf_range(-40.5, 40.5)
		if _pond_norm_dist(rx, rz) < 1.12:
			continue
		if Vector2(rx, rz).distance_to(Vector2(-12.55, 17.60)) < 2.8:
			continue
		var spc := _sample_r1_splat(rx, rz)
		if spc.g > 0.16 or spc.r > 0.16 or Vector2(rx, rz).distance_to(R1_CAMP_CENTER) < R1_CAMP_CLEAR_R:
			continue
		var entry: Array = decor_pool[rng.randi() % decor_pool.size()]
		var path_s: String = str(entry[0])
		var wh := rng.randf_range(float(entry[1]), float(entry[2]))
		var h_node := _spawn_r1_prop_sprite(floor_root, "R1_Floor_%03d" % i, path_s, Vector2(rx, rz), wh, rng.randf() < 0.5, 0.0, -0.04)
		if h_node != null and ("flower" in path_s):
			_village_flower_spots.append(Vector3(rx, _sample_ground_y(rx, rz), rz))

func _init_r1_ambient_wildlife() -> void:
	_ambient_butterflies.clear()
	_ambient_songbirds.clear()
	_ambient_frogs.clear()
	_ambient_jump_fish.clear()
	_ambient_water_ripples.clear()

	var wildlife_root := Node3D.new()
	wildlife_root.name = "AmbientWildlife"
	add_child(wildlife_root)
	_wildlife_root = wildlife_root
	var rng := RandomNumberGenerator.new()
	rng.seed = 55391

	# 1. Woodland Butterflies fluttering around wildflowers & pond meadows!
	var b_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-butterfly-gold-sheet.png")
	if b_tex != null and not _village_flower_spots.is_empty():
		var b_tints: Array[Color] = [
			Color(1.0, 0.96, 0.86, 1.0), Color(0.86, 0.96, 1.0, 1.0),
			Color(1.04, 0.92, 0.82, 1.0), Color(0.98, 0.98, 0.90, 1.0),
		]
		for bi in range(6):
			var home3: Vector3 = _village_flower_spots[rng.randi() % _village_flower_spots.size()]
			var home2 := Vector2(home3.x, home3.z)
			var start_p := Vector3(home2.x, _sample_ground_y(home2.x, home2.y) + 0.95, home2.y)
			var tgt2 := home2 + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.2, 3.2))
			var bsp := Sprite3D.new()
			bsp.name = "R1Butterfly_%d" % bi
			bsp.texture = b_tex
			bsp.region_enabled = true
			bsp.region_rect = Rect2(0.0, 0.0, 128.0, 128.0)
			bsp.centered = true
			bsp.pixel_size = rng.randf_range(0.44, 0.52) / 128.0
			bsp.position = start_p
			bsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			bsp.shaded = false
			bsp.double_sided = true
			bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			var btint := b_tints[bi % b_tints.size()]
			bsp.modulate = btint
			bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wildlife_root.add_child(bsp)
			_ambient_butterflies.append({
				"sprite": bsp,
				"home": home2,
				"pos": start_p,
				"target": Vector3(tgt2.x, _sample_ground_y(tgt2.x, tgt2.y) + 0.95, tgt2.y),
				"state": "flutter",
				"timer": rng.randf_range(3.5, 8.5),
				"flap_phase": rng.randf() * 10.0,
				"wobble_seed": rng.randf() * TAU,
				"base_tint": btint,
			})

	# 2. Woodland Songbirds roosting in Route 1's timber trees!
	var bird_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-songbird-robin-sheet.png")
	var tree_ids := _timber_trees.keys()
	if bird_tex != null and not tree_ids.is_empty():
		for si in range(mini(4, tree_ids.size())):
			var tid: String = str(tree_ids[(si * 7 + 2) % tree_ids.size()])
			var ssp := Sprite3D.new()
			ssp.name = "R1Songbird_%d" % si
			ssp.texture = bird_tex
			ssp.region_enabled = true
			ssp.region_rect = Rect2(0.0, 0.0, 128.0, 128.0)
			ssp.centered = true
			ssp.pixel_size = rng.randf_range(0.56, 0.64) / 128.0
			ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			ssp.shaded = false
			ssp.double_sided = true
			ssp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			ssp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			ssp.modulate = Color(1.0, 0.98, 0.94, 0.0)
			ssp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ssp.visible = false
			wildlife_root.add_child(ssp)
			_ambient_songbirds.append({
				"sprite": ssp,
				"state": "hidden_in_tree",
				"roost_tree_id": tid,
				"target_tree_id": "",
				"timer": 2.5 if si == 0 else rng.randf_range(9.0 + float(si) * 5.0, 16.0 + float(si) * 6.0),
				"start_pos": Vector3.ZERO,
				"end_pos": Vector3.ZERO,
				"flight_t": 0.0,
				"flight_dur": 6.0,
				"arc_h": 2.4,
				"flap_phase": rng.randf() * 10.0,
			})

	# 3. Woodland Pond Frogs sitting along the grassy pond banks (ribbit & splash-dive when you walk past!)
	var frog_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-river-frog-sheet.png")
	if frog_tex != null:
		var frog_angles: Array[float] = [-2.35, -1.45, -0.58, 0.72, 1.85, 2.75]
		for fi in range(frog_angles.size()):
			var ang: float = frog_angles[fi]
			var wave := 1.0 + 0.08 * sin(3.0 * ang + 0.6) + 0.05 * cos(5.0 * ang - 0.4)
			var bank_r := 1.18 * wave
			var water_r := 0.76 * wave
			var bx := R1_POND_CENTER.x + cos(ang) * R1_POND_RX * bank_r
			var bz := R1_POND_CENTER.y + sin(ang) * R1_POND_RZ * bank_r
			var wx := R1_POND_CENTER.x + cos(ang) * R1_POND_RX * water_r
			var wz := R1_POND_CENTER.y + sin(ang) * R1_POND_RZ * water_r
			var bank_pos := Vector3(bx, _sample_ground_y(bx, bz), bz)
			var water_pos := Vector3(wx, -0.52, wz)

			var fsp := Sprite3D.new()
			fsp.name = "PondFrog_%d" % fi
			fsp.texture = frog_tex
			fsp.region_enabled = true
			fsp.region_rect = Rect2(0.0, 0.0, 256.0, 256.0)
			fsp.centered = false
			fsp.pixel_size = 0.44 / 256.0
			fsp.offset = Vector2(-128.0, 0.0)
			fsp.position = bank_pos + Vector3(0.0, -0.02, 0.0)
			fsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			fsp.flip_h = (wx < bx)
			fsp.shaded = false
			fsp.double_sided = true
			fsp.render_priority = 1
			fsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			fsp.alpha_scissor_threshold = 0.38
			fsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			fsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			wildlife_root.add_child(fsp)

			_ambient_frogs.append({
				"sprite": fsp,
				"bank_pos": bank_pos,
				"water_pos": water_pos,
				"state": "sitting",
				"jump_t": 0.0,
				"jump_dur": 0.52,
				"timer": rng.randf_range(3.0, 8.0),
				"phase": rng.randf_range(0.0, TAU),
				"hop_t": -1.0,
				"facing_left": (wx < bx),
			})

	# 4. Habitat-Authentic Leaping Pond Fish!
	_fish_jump_timer = 2.2

	# 5. Natural Wandering Woodland Rabbits & Deer (Wilderness-only — Hunting-ready!)
	var r1_rabbits: Array[Vector2] = [
		Vector2(-12.5, 31.0),
		Vector2(15.5, 16.5),
		Vector2(-24.5, -14.5),
		Vector2(14.0, -29.5),
	]
	var r1_deer: Array[Vector2] = [
		Vector2(-28.5, 27.5),
		Vector2(-12.0, -29.5),
		Vector2(26.0, 26.5),
	]
	var r1_wolves: Array[Vector2] = [
		Vector2(-24.0, -24.0),
	]
	var r1_boars: Array[Vector2] = [
		Vector2(21.5, 16.5),
		Vector2(-22.0, 12.0),
	]
	_init_route_woodland_fauna(r1_rabbits, r1_deer, [], r1_wolves, r1_boars)

func _spawn_r1_world_vignettes() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. Weathered Cedar Rowboat pulled naturally halfway onto the grassy shoreline south of the pier (stern in water, bow resting on the bank, moored to the shoreline bollard!)
	var boat_tex := GameState.load_crisp_tex("res://assets/sprites/prop-pond-rowboat.png")
	if boat_tex != null:
		var boat_xz := Vector2(-12.55, 17.60)
		var boat_gy := _sample_ground_y(boat_xz.x, boat_xz.y)
		var b_holder := Node3D.new()
		b_holder.name = "PondMooredRowboat"
		b_holder.position = Vector3(boat_xz.x, maxf(-0.34, boat_gy - 0.10), boat_xz.y)
		props_root.add_child(b_holder)
		var bsp := Sprite3D.new()
		bsp.texture = boat_tex
		bsp.pixel_size = 1.66 / maxf(1.0, float(boat_tex.get_height()))
		bsp.centered = true
		bsp.rotation_degrees = Vector3(-26.0, 0.0, 7.5)
		bsp.position = Vector3(0.0, 0.30, 0.0)
		bsp.shaded = true
		bsp.double_sided = true
		bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		bsp.alpha_scissor_threshold = 0.40
		bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b_holder.add_child(bsp)

		var rope_mesh := ImmediateMesh.new()
		var rope_mi := MeshInstance3D.new()
		rope_mi.name = "RowboatMooringRope"
		rope_mi.mesh = rope_mesh
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.68, 0.55, 0.36, 0.92)
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		rope_mi.material_override = rmat
		rope_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		props_root.add_child(rope_mi)
		var post_xz := _ensure_r1_off_road(Vector2(-10.8, 17.5), 0.75)
		var post_gy := _sample_ground_y(post_xz.x, post_xz.y)
		_pond_rowboat = {
			"node": b_holder,
			"sprite": bsp,
			"base_pos": b_holder.position,
			"base_rot_z": 7.5,
			"beached": true,
			"rope_mesh": rope_mesh,
			"post_pos": Vector3(post_xz.x, post_gy + 0.36, post_xz.y),
		}
		player.interactables.append({
			"kind": "scenery",
			"id": "r1_pond_rowboat",
			"label": "Inspect Beached Wooden Rowboat",
			"pos_xz": boat_xz,
			"walk_xz": Vector2(-10.6, 17.9),
			"ring_xz": boat_xz,
			"click_radius": 1.65,
			"title": "Silas's Wooden Rowboat",
			"lines": [
				"A weathered cedar rowboat hauled halfway up onto the grassy bank beside Woodland Pond, its bow line looped snugly around the mooring bollard.",
			],
		})

	# 2. Cattail Reeds & Bulrush Clusters tucked naturally along Woodland Pond's mud edges & pier ramp (swaying gently in the breeze!)
	var reed_tex := GameState.load_crisp_tex("res://assets/sprites/prop-cattail-reeds.png")
	if reed_tex != null:
		var reed_specs: Array = [
			[Vector2(-19.8, 7.65),  1.46, false],
			[Vector2(-24.4, 9.65),  1.54, true],
			[Vector2(-25.8, 15.55), 1.40, false],
			[Vector2(-21.8, 19.25), 1.44, true],
			[Vector2(-11.15, 12.65), 1.28, false], # Right beside the north shore edge of the wooden pier ramp!
		]
		for ri in range(reed_specs.size()):
			var rs: Array = reed_specs[ri]
			var rxz: Vector2 = rs[0]
			var rgy := _sample_ground_y(rxz.x, rxz.y)
			var rsp := Sprite3D.new()
			rsp.name = "PondCattailReeds_%d" % ri
			rsp.texture = reed_tex
			rsp.centered = false
			rsp.pixel_size = float(rs[1]) / maxf(1.0, float(reed_tex.get_height()))
			rsp.offset = Vector2(-float(reed_tex.get_width()) * 0.5, 0.0)
			rsp.flip_h = bool(rs[2])
			rsp.position = Vector3(rxz.x, maxf(-0.46, rgy - 0.08), rxz.y)
			rsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			rsp.shaded = true
			rsp.double_sided = true
			rsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			rsp.alpha_scissor_threshold = 0.38
			rsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			rsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			props_root.add_child(rsp)
			_yard_flower_sprites.append({"sprite": rsp, "phase": float(ri) * 1.45 + 0.6})

	# 2b. Half-Submerged Mossy Stepping Stones & Driftwood resting along the quiet far-west shallows of Woodland Pond!
	var dw_tex := GameState.load_crisp_tex("res://assets/sprites/prop-pond-driftwood.png")
	if dw_tex != null:
		var dw_xz := Vector2(-25.4, 13.4)
		var dw_h := Node3D.new()
		dw_h.name = "PondWestDriftwood"
		dw_h.position = Vector3(dw_xz.x, -0.44, dw_xz.y)
		props_root.add_child(dw_h)
		var dw_sp := Sprite3D.new()
		dw_sp.texture = dw_tex
		dw_sp.centered = false
		dw_sp.pixel_size = 1.18 / maxf(1.0, float(dw_tex.get_height()))
		dw_sp.offset = Vector2(-float(dw_tex.get_width()) * 0.5, 0.0)
		dw_sp.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
		dw_sp.position = Vector3(0.0, 0.02, 0.0)
		dw_sp.shaded = true
		dw_sp.double_sided = true
		dw_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		dw_sp.alpha_scissor_threshold = 0.40
		dw_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		dw_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dw_h.add_child(dw_sp)

	# 3. Lily Pads & Blooming Water Lilies nestled cleanly into quiet Woodland Pond coves!
	var pad_a := GameState.load_crisp_tex("res://assets/sprites/prop-lily-pad-a.png")
	var pad_b := GameState.load_crisp_tex("res://assets/sprites/prop-lily-pad-bloom.png")
	if pad_a != null and pad_b != null:
		var lily_specs: Array = [
			[Vector2(-23.2, 11.4), true,  0.92, false],
			[Vector2(-22.1, 12.6), false, 0.78, true],
			[Vector2(-19.4, 8.6),  true,  0.86, true],
			[Vector2(-17.8, 8.9),  false, 0.72, false],
			[Vector2(-22.4, 16.5), false, 0.84, false],
			[Vector2(-20.8, 17.8), true,  0.88, true],
		]
		for li in range(lily_specs.size()):
			var ls: Array = lily_specs[li]
			var lxz: Vector2 = ls[0]
			var ltex: Texture2D = pad_b if bool(ls[1]) else pad_a
			var lsp := Sprite3D.new()
			lsp.name = "PondLilyPad_%d" % li
			lsp.texture = ltex
			lsp.pixel_size = float(ls[2]) / maxf(1.0, float(ltex.get_height()))
			lsp.centered = true
			lsp.flip_h = bool(ls[3])
			lsp.rotation_degrees = Vector3(-86.0, float(li * 37), 0.0)
			lsp.position = Vector3(lxz.x, -0.495, lxz.y)
			lsp.shaded = true
			lsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			lsp.alpha_scissor_threshold = 0.40
			lsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			lsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			props_root.add_child(lsp)
			_lily_pad_nodes.append({"node": lsp, "base_y": -0.495, "phase": float(li) * 1.15})

	# 3. Forest Squirrels nibbling acorns near prominent central woodland tree trunks -> scamper up the bark when player approaches!
	var sq_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-squirrel-sheet.png")
	if sq_tex != null:
		var squirrel_trees: Array = []
		for t_val in _timber_trees.values():
			var txz_c: Vector2 = t_val.get("pos_xz", Vector2.ZERO)
			if txz_c.y >= -18.0 and txz_c.y <= 22.0 and absf(txz_c.x) <= 22.0:
				var far_enough := true
				for prev_st in squirrel_trees:
					if txz_c.distance_to(prev_st[0]) < 12.0:
						far_enough = false; break
				if far_enough:
					squirrel_trees.append([txz_c, txz_c + Vector2(1.15, 0.65)])
					if squirrel_trees.size() >= 3:
						break
		if squirrel_trees.is_empty():
			squirrel_trees = [[Vector2(-7.8, 22.0), Vector2(-6.65, 22.65)]]
		for si in range(squirrel_trees.size()):
			var st_pair: Array = squirrel_trees[si]
			var tree_xz: Vector2 = st_pair[0]
			var forage_xz: Vector2 = st_pair[1]
			var fy := _sample_ground_y(forage_xz.x, forage_xz.y)
			var ssp := Sprite3D.new()
			ssp.name = "ForestSquirrel_%d" % si
			ssp.texture = sq_tex
			ssp.region_enabled = true
			ssp.region_rect = Rect2(0.0, 0.0, 192.0, 160.0)
			ssp.centered = false
			ssp.pixel_size = 0.54 / 160.0
			ssp.offset = Vector2(-96.0, 0.0)
			ssp.position = Vector3(forage_xz.x, fy - 0.02, forage_xz.y)
			ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			ssp.flip_h = (tree_xz.x < forage_xz.x)
			ssp.shaded = true
			ssp.double_sided = true
			ssp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			ssp.alpha_scissor_threshold = 0.40
			ssp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			ssp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			props_root.add_child(ssp)
			_ambient_squirrels.append({
				"sprite": ssp,
				"tree_xz": tree_xz,
				"forage_xz": forage_xz,
				"state": "nibble",
				"timer": randf_range(0.0, 2.0),
				"climb_h": 0.0,
				"phase": float(si) * 2.1,
			})

var _bram_holder: Node3D = null
var _bram_quest_marker: Sprite3D = null
var _bram_marker_base_y: float = 3.33
var _dain_holder: Node3D = null
var _dain_quest_marker: Sprite3D = null
var _dain_marker_base_y: float = 4.35
var _mina_holder: Node3D = null
var _mina_agent: Dictionary = {}
var _mina_quest_marker: Sprite3D = null
var _mina_marker_base_y: float = 3.28
var _pass_scouts: Array[Dictionary] = []
var _ambush_running: bool = false
var _ambush_prox_cd: float = 0.0

const R1_PASS_MINA_XZ := Vector2(0.0, -32.8)
const R1_PASS_SCOUT_A_XZ := Vector2(-1.20, -35.6)
const R1_PASS_SCOUT_B_XZ := Vector2(1.40, -35.5)

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_sync_bram_quest_marker):
		GameState.state_changed.disconnect(_sync_bram_quest_marker)
	if GameState.state_changed.is_connected(_sync_dain_quest_marker):
		GameState.state_changed.disconnect(_sync_dain_quest_marker)
	if GameState.state_changed.is_connected(_sync_mina_quest_marker):
		GameState.state_changed.disconnect(_sync_mina_quest_marker)

func _spawn_r1_northern_pass_scouts(npc_root: Node3D) -> void:
	_pass_scouts.clear()
	var scout_specs := [
		{"id": "syndicate_scout_vane", "name": "Syndicate Scout Vane", "xz": R1_PASS_SCOUT_A_XZ, "flip": false},
		{"id": "syndicate_scout_nyx",  "name": "Syndicate Scout Nyx",  "xz": R1_PASS_SCOUT_B_XZ, "flip": true},
	]
	var tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-syndicate-scout.png")
	for sc in scout_specs:
		var holder := Node3D.new()
		holder.name = str(sc["id"])
		var xz: Vector2 = sc["xz"]
		holder.position = Vector3(xz.x, _sample_ground_y(xz.x, xz.y), xz.y)
		npc_root.add_child(holder)

		var sp := Sprite3D.new()
		if tex != null:
			sp.texture = tex
			sp.pixel_size = 2.34 / maxf(1.0, float(tex.get_height()))
			sp.centered = false
			sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
		sp.flip_h = bool(sc["flip"])
		sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		sp.position = Vector3(0.0, -0.04, 0.0)
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.alpha_scissor_threshold = 0.45
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var cmat := ShaderMaterial.new()
		cmat.shader = CrispCharShader
		cmat.set_shader_parameter("sprite_tex", tex)
		cmat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.89))
		sp.material_override = cmat
		holder.add_child(sp)

		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.95, 0.56)
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.025, 0.0)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

		var inter := {
			"kind": "npc",
			"id": str(sc["id"]),
			"label": "Confront %s" % str(sc["name"]),
			"pos_xz": xz,
			"pos_y": holder.position.y,
			"walk_xz": xz + Vector2(0.0, 2.2),
			"ring_xz": xz,
			"click_radius": 1.65,
			"npc_data": {
				"id": str(sc["id"]),
				"name": str(sc["name"]),
				"portrait": "res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
				"lines": ["Out of our way, rookie!"],
			},
			"is_npc": true,
		}
		_pass_scouts.append({"id": str(sc["id"]), "node": holder, "sprite": sp, "inter": inter, "home_xz": xz})

func _set_pass_scouts_active(active: bool) -> void:
	for sc in _pass_scouts:
		var holder: Node3D = sc["node"]
		var sp: Sprite3D = sc["sprite"]
		var inter: Dictionary = sc["inter"]
		if holder != null and is_instance_valid(holder):
			var xz: Vector2 = sc["home_xz"]
			if active:
				holder.position = Vector3(xz.x, _sample_ground_y(xz.x, xz.y), xz.y)
				if sp != null and is_instance_valid(sp):
					sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
			holder.visible = active
		if player != null:
			var has_it: bool = player.interactables.has(inter)
			if active and not has_it:
				player.interactables.append(inter)
			elif not active and has_it:
				player.interactables.erase(inter)

func _place_mina_at_northern_pass() -> void:
	# Ranger Mina has now crossed through the North Archway Gate into Route 4: Verdant Highlands!
	if _mina_holder != null and is_instance_valid(_mina_holder):
		_mina_holder.visible = false
	if not _mina_agent.is_empty():
		_mina_agent["routine"] = ""
		_mina_agent["stationary"] = true
		var inter: Dictionary = _mina_agent.get("interactable", {})
		if player != null and player.interactables.has(inter):
			player.interactables.erase(inter)
	_set_pass_scouts_active(false)
	_sync_mina_quest_marker()

func _sync_northern_pass_ambush_state() -> void:
	if GameState.get_mina_pass_stage() == 2:
		if str(_mina_agent.get("routine", "")) != "scripted_walk":
			_place_mina_at_northern_pass()
	else:
		_set_pass_scouts_active(false)
		if _mina_holder != null and is_instance_valid(_mina_holder):
			_mina_holder.visible = true
			if not _mina_agent.is_empty() and player != null:
				var inter: Dictionary = _mina_agent.get("interactable", {})
				if not player.interactables.has(inter):
					player.interactables.append(inter)
	_sync_mina_quest_marker()

func _sync_mina_quest_marker() -> void:
	if not is_inside_tree() or _mina_holder == null or not is_instance_valid(_mina_holder):
		return
	var mk := GameState.get_mina_quest_marker()
	if mk.is_empty():
		if _mina_quest_marker != null and is_instance_valid(_mina_quest_marker):
			_mina_quest_marker.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		return
	if _mina_quest_marker == null or not is_instance_valid(_mina_quest_marker):
		_mina_quest_marker = Sprite3D.new()
		_mina_quest_marker.name = "MinaPassQuestMarker"
		_mina_quest_marker.centered = true
		_mina_quest_marker.pixel_size = 0.0096
		_mina_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mina_quest_marker.shaded = false
		_mina_quest_marker.no_depth_test = false
		_mina_quest_marker.render_priority = 6
		_mina_quest_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mina_quest_marker.position = Vector3(0.0, _mina_marker_base_y, -0.18)
		_mina_holder.add_child(_mina_quest_marker)
	_mina_quest_marker.texture = tex
	_mina_quest_marker.visible = true

func _trigger_mina_pass_dispatch() -> void:
	if GameState.get_mina_pass_stage() != 1:
		return
	# Stand Ranger Mina up cleanly so she's ready beside Dain & the player!
	if not _mina_agent.is_empty() and _mina_holder != null and is_instance_valid(_mina_holder):
		_mina_agent["routine"] = ""
		_mina_agent["stationary"] = true
		_mina_agent["height"] = float(_mina_agent.get("base_height", 2.22))
		var dx_m := (player.global_position.x - _mina_holder.position.x) if player != null else 1.0
		var dz_m := (player.global_position.z - _mina_holder.position.z) if player != null else 0.0
		_set_npc_idle_facing(_mina_agent, dx_m, dz_m)
	hud.open_dialogue(
		"Huntsman Dain",
		[
			"Glad to hear your team of Wildkin is ready, %s! Ranger Mina — grab your pack and head north through the archway into the Verdant Highlands ahead of us." % GameState.player_name,
			"Find where those cloaked Syndicate scouts set up their camp beyond the pass, and hold tight until %s catches up!" % GameState.player_name,
		],
		"res://assets/sprites/npc_hd2d/npc-camp-dain.png",
		[],
		func():
			hud.open_dialogue(
				"Ranger Mina",
				[
					"On it, Dain! Don't take too long catching up, %s — I'm heading straight through the North Gate into the Verdant Highlands right now to keep eyes on them!" % GameState.player_name,
				],
				"res://assets/sprites/npc_hd2d/npc-camp-mina.png",
				[],
				func():
					GameState.flags["mina_pass_stage"] = 2
					GameState.save_game()
					GameState.state_changed.emit()
					if player != null and is_instance_valid(player):
						player.input_locked = true
						player.face_toward_xz(Vector2(10.0, -24.0))
					if not _mina_agent.is_empty() and _mina_holder != null and is_instance_valid(_mina_holder):
						_mina_agent["stationary"] = false
						_mina_agent["routine"] = "scripted_walk"
						_mina_agent["walk_phase"] = 0.0
						# Clean obstacle-free path out of NE Camp -> pure West onto the main brown dirt road -> ALL THE WAY north straight THROUGH the North Archway Gate into Verdant Highlands!
						_mina_agent["scripted_path"] = [
							Vector2(17.2, -12.2),
							Vector2(6.5, -12.2),
							Vector2(4.2, -19.0),
							Vector2(1.5, -27.5),
							Vector2(0.0, -35.5),
							Vector2(0.0, -42.2),
						]
						_mina_agent["scripted_wp_idx"] = 0
						_mina_agent["scripted_speed"] = 2.35
						_mina_agent["scripted_restore_routine"] = ""
						_mina_agent["scripted_on_done"] = func():
							_place_mina_at_northern_pass()
							if player != null and is_instance_valid(player):
								player.input_locked = false
						# Release player control cleanly once Mina clears camp onto the north trail while she finishes walking straight through the North Archway Gate!
						get_tree().create_timer(5.2).timeout.connect(func():
							if is_inside_tree() and not _ambush_running and player != null and is_instance_valid(player):
								player.input_locked = false
								hud.show_toast("Ranger Mina crossed north toward the Verdant Highlands! Follow her through the North Archway Gate!")
						)
					else:
						_place_mina_at_northern_pass()
						if player != null and is_instance_valid(player):
							player.input_locked = false
						hud.show_toast("Ranger Mina crossed north toward the Verdant Highlands! Follow her through the North Archway Gate!")
			)
	)

func _trigger_northern_pass_ambush() -> void:
	if _ambush_running or GameState.get_mina_pass_stage() != 2:
		return
	_ambush_running = true
	if player != null and is_instance_valid(player):
		player.input_locked = true
		player.face_toward_xz(R1_PASS_SCOUT_A_XZ)
	if not _mina_agent.is_empty() and _mina_holder != null and is_instance_valid(_mina_holder) and player != null:
		_set_npc_idle_facing(_mina_agent, player.global_position.x - _mina_holder.position.x, player.global_position.z - _mina_holder.position.z)

	hud.open_dialogue(
		"Ranger Mina",
		[
			"%s! Watch out — they spotted me along the ridge before I could fall back!" % GameState.player_name,
			"My Wildkin gave it everything they had, but two of them boxed us in and knocked my whole team out cold! I'm out of healthy Wildkin — please, don't let them seal the Northern Pass!"
		],
		"res://assets/sprites/npc_hd2d/npc-camp-mina.png",
		[],
		func():
			hud.open_dialogue(
				"Syndicate Scout Vane",
				[
					"Heh — another Sunmeadow rookie chasing after the ranger? Commander Vex gave strict orders to seal this pass while we sweep the northern ley-stones.",
					"Your ranger friend's Wildkin couldn't stop us, and yours won't either. Send out your team — let's finish this!"
				],
				"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
				[],
				func():
					if player != null and is_instance_valid(player):
						player.input_locked = false
					var scout_team := [
						{"species": "sootpip", "level": 4},
						{"species": "ringkit", "level": 5},
					]
					hud.start_trainer_team_battle("Syndicate Scout Vane", scout_team, 150, func(won: bool):
						if won:
							_finish_northern_pass_victory()
						else:
							_ambush_running = false
							_ambush_prox_cd = 6.0
							if not _mina_agent.is_empty():
								_mina_agent["dir4"] = "up"
								_mina_agent["dir8"] = "up"
								_set_npc_walk_frame(_mina_agent, "up", 1)
							hud.show_toast("The Syndicate scouts held the Northern Pass! Heal up your team of Wildkin and head back north when ready.")
					)
			)
	)

func _finish_northern_pass_victory() -> void:
	if player != null and is_instance_valid(player):
		player.input_locked = true
		player.face_toward_xz(R1_PASS_SCOUT_A_XZ)
	hud.open_dialogue(
		"Syndicate Scout Vane",
		[
			"Tch... this Sunmeadow kid's Wildkin hits way harder than Vex's briefing warned! Pull back through the Northern Pass — alert the Highlands watchpost that the Guild is already onto us!"
		],
		"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
		[],
		func():
			# Animate both Cloaked Syndicate Scouts sprinting north through the archway & vanishing!
			var rtw := create_tween().set_parallel(true)
			for sc in _pass_scouts:
				var hn: Node3D = sc["node"]
				var sp: Sprite3D = sc["sprite"]
				if hn != null and is_instance_valid(hn):
					var end_z := -47.5
					rtw.tween_property(hn, "position:z", end_z, 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				if sp != null and is_instance_valid(sp):
					rtw.tween_property(sp, "modulate:a", 0.0, 1.15).set_delay(0.25)
			rtw.chain().tween_callback(func():
				_set_pass_scouts_active(false)
				GameState.flags["mina_pass_stage"] = 3
				GameState.add_item("herb_tonic", 2)
				GameState.add_item("aether_prism", 3)
				GameState.save_game()
				GameState.state_changed.emit()
				_sync_challenger_and_master_markers()
				if not _mina_agent.is_empty() and _mina_holder != null and is_instance_valid(_mina_holder) and player != null:
					_set_npc_idle_facing(_mina_agent, player.global_position.x - _mina_holder.position.x, player.global_position.z - _mina_holder.position.z)
					player.face_toward_xz(Vector2(_mina_holder.position.x, _mina_holder.position.z))
				hud.open_dialogue(
					"Ranger Mina",
					[
						"You actually sent both of them running back through the Northern Pass, %s! That was incredible — my Wildkin and I owe you big time!" % GameState.player_name,
						"Here, take these 2 Herb Tonics and 3 Aether Prisms from my scout satchel. I'll head back down to camp to patch up my team and brief Huntsman Dain — swing by camp whenever you want, and be sure Guildmaster Aldric hears what those scouts said about the northern stones!"
					],
					"res://assets/sprites/npc_hd2d/npc-camp-mina.png",
					[],
					func():
						_ambush_running = false
						if player != null and is_instance_valid(player):
							player.input_locked = false
						hud.show_item_received("herb_tonic", 2, "Northern Pass Secured! Received 2× Herb Tonic, 3× Aether Prism & +150 Gold!")
						# Ranger Mina walks smoothly south down the main dirt trail back to the Hunters' Camp!
						if not _mina_agent.is_empty() and _mina_holder != null and is_instance_valid(_mina_holder):
							_mina_agent["stationary"] = false
							_mina_agent["routine"] = "scripted_walk"
							_mina_agent["walk_phase"] = 0.0
							_mina_agent["scripted_path"] = [
								Vector2(2.6, -24.5),
								Vector2(4.2, -19.0),
								Vector2(6.5, -12.2),
								Vector2(17.2, -12.2),
								Vector2(18.22, -13.38),
							]
							_mina_agent["scripted_wp_idx"] = 0
							_mina_agent["scripted_speed"] = 2.15
							_mina_agent["scripted_restore_routine"] = "stages"
							_mina_agent["scripted_on_done"] = func():
								_mina_agent["stage_idx"] = 0
								_mina_agent["stage_timer"] = 10.0
				)
			)
	)

func _sync_bram_quest_marker() -> void:
	if not is_inside_tree() or _bram_holder == null or not is_instance_valid(_bram_holder):
		return
	var mk := GameState.get_bram_quest_marker()
	if mk.is_empty():
		if _bram_quest_marker != null and is_instance_valid(_bram_quest_marker):
			_bram_quest_marker.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		return
	if _bram_quest_marker == null or not is_instance_valid(_bram_quest_marker):
		_bram_quest_marker = Sprite3D.new()
		_bram_quest_marker.name = "BramStoryQuestMarker"
		_bram_quest_marker.centered = true
		_bram_quest_marker.pixel_size = 0.0096
		_bram_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bram_quest_marker.shaded = false
		_bram_quest_marker.no_depth_test = false
		_bram_quest_marker.render_priority = 6
		_bram_quest_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bram_quest_marker.position = Vector3(0.0, _bram_marker_base_y, -0.18)
		_bram_holder.add_child(_bram_quest_marker)
	_bram_quest_marker.texture = tex
	_bram_quest_marker.visible = true

func _sync_dain_quest_marker() -> void:
	if not is_inside_tree() or _dain_holder == null or not is_instance_valid(_dain_holder):
		return
	var mk := GameState.get_dain_quest_marker()
	if mk.is_empty():
		if _dain_quest_marker != null and is_instance_valid(_dain_quest_marker):
			_dain_quest_marker.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		return
	if _dain_quest_marker == null or not is_instance_valid(_dain_quest_marker):
		_dain_quest_marker = Sprite3D.new()
		_dain_quest_marker.name = "DainHuntQuestMarker"
		_dain_quest_marker.centered = true
		_dain_quest_marker.pixel_size = 0.0096
		_dain_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_dain_quest_marker.shaded = false
		_dain_quest_marker.no_depth_test = false
		_dain_quest_marker.render_priority = 6
		_dain_quest_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dain_quest_marker.position = Vector3(0.0, _dain_marker_base_y, -0.18)
		_dain_holder.add_child(_dain_quest_marker)
	_dain_quest_marker.texture = tex
	_dain_quest_marker.visible = true

func _process(delta: float) -> void:
	super._process(delta)
	var t := Time.get_ticks_msec() * 0.001
	if _bram_quest_marker != null and is_instance_valid(_bram_quest_marker) and _bram_quest_marker.visible:
		_bram_quest_marker.position.y = _bram_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _dain_quest_marker != null and is_instance_valid(_dain_quest_marker) and _dain_quest_marker.visible:
		_dain_quest_marker.position.y = _dain_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _mina_quest_marker != null and is_instance_valid(_mina_quest_marker):
		_mina_quest_marker.visible = false
	# Part 1 Ambush now takes place across the North Gate in Route 4: Verdant Highlands!
