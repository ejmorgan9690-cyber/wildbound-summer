extends "res://scripts/sunmeadow_gameplay.gd"

# Route 2: Willowmist Riverway — Lush Riverside Forestry Route West of Sunmeadow Village
# Features:
#  - 96m x 96m rolling willow-lined riverbank terrain + meandering animated storybook river
#  - Handcrafted walkable arched 3D Wooden River Bridge spanning the river at (0.0, 2.0)
#  - 4 Rippling River Fishing Spots + Riverbank Frogs + Leaping River Fish
#  - Dense Lv.1 Meadow Birches + sparse Lv.15 Oaks, riverbank Lv.45 Silver Willows & 1 Highland Pine
#  - Off-road & 100% camera-visible Foraging Hollows + Riverside Rest Camp (Scout Lena + Campfire + Bench)
#  - Abundant off-road Wildkin Tall-Grass Glades (Lv. 2-4 Tide & Verdant Wildkin)
#  - Hybrid Option 4 East/West Side-Angled Gatehouse Archways + Layered Mossy Cliff Ridges (Quest-Gate-Ready!)

const R2_WORLD_MIN := Vector2(-48.0, -48.0)
const R2_WORLD_SIZE := Vector2(96.0, 96.0)
const R2_SPLAT_PATH := "res://assets/textures/route2_splat.png"
const R2_BRIDGE_CENTER := Vector2(0.0, 2.0)
const R2_BRIDGE_ROT_DEG := 55.0
const R2_BRIDGE_SPAN := 11.2
const R2_BRIDGE_HALF_W := 1.80

const R2_RIVER_POINTS: Array[Vector2] = [
	Vector2(-52.0, -16.0),
	Vector2(-36.0, -15.0),
	Vector2(-22.0, -11.5),
	Vector2(-10.0, -5.0),
	Vector2(0.0, 2.0),
	Vector2(10.0, 9.0),
	Vector2(22.0, 15.0),
	Vector2(36.0, 19.5),
	Vector2(52.0, 21.5),
]

var _r2_splat_img: Image = null
var _r2_splat_w: int = 1
var _r2_splat_h: int = 1

func _is_sunmeadow_village() -> bool:
	return false

func _get_zone_id() -> String:
	return "route2_willowmist_riverway"

func _get_zone_title() -> String:
	return "Willowmist Riverway"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(37.6, 0.0, 1.8)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _get_minimap_config() -> Dictionary:
	return {
		"world_min": R2_WORLD_MIN,
		"world_size": R2_WORLD_SIZE,
		"splat_path": R2_SPLAT_PATH,
		"water_kind": "river",
		"has_bridges": true,
		"bridges": [
			{"c": R2_BRIDGE_CENTER, "a": deg_to_rad(R2_BRIDGE_ROT_DEG), "half_len": R2_BRIDGE_SPAN * 0.5, "half_w": R2_BRIDGE_HALF_W, "wood": true},
		],
		"has_fountain": false,
		"has_doors": false,
		"is_forest": true,
		"gate_markers": [
			{"pos": Vector2(41.2, 1.8), "label": "East: Sunmeadow Village"},
			{"pos": Vector2(-41.2, -2.0), "label": "West: Willowbrook Crossing"},
		],
		"extra_buildings": [
			{"pos": Vector2(-6.5, -25.8), "half": Vector2(2.6, 2.0), "col": Color(0.54, 0.38, 0.22, 1.0)},
			{"pos": Vector2(2.6, 21.8),   "half": Vector2(2.6, 2.0), "col": Color(0.54, 0.38, 0.22, 1.0)},
		],
		"neighbors": [
			{
				"side": "east", "seam": 43.2,
				"splat_path": "res://assets/textures/sunmeadow_splat.png",
				"world_min": Vector2(-48.0, -42.0), "world_size": Vector2(96.0, 80.0),
				"offset": Vector2(87.2, 2.55), "is_forest": false,
				"river_points": [Vector2(36.0, 19.5), Vector2(52.0, 21.5), Vector2(68.0, 17.5), Vector2(76.0, 13.0)],
				"buildings": [
					{"pos": Vector2(52.6, -1.65),  "half": Vector2(3.2, 2.4), "col": Color(0.68, 0.33, 0.22, 1.0)},
					{"pos": Vector2(56.0, 8.75),   "half": Vector2(3.1, 2.4), "col": Color(0.76, 0.56, 0.26, 1.0)},
					{"pos": Vector2(60.4, -10.65), "half": Vector2(3.1, 2.4), "col": Color(0.76, 0.56, 0.26, 1.0)},
					{"pos": Vector2(69.8, 0.75),   "half": Vector2(3.4, 2.5), "col": Color(0.32, 0.45, 0.60, 1.0)},
				],
			},
		],
	}

func _is_pos_near_water(pos: Vector3) -> bool:
	# Grass glades within ~13.5m of Willowmist River's centerline (~9.5m from riverbank)
	return _r2_river_dist_at(pos.x, pos.z) <= 13.5

func _get_wild_encounter_table(near_water: bool = false) -> Array[Dictionary]:
	# Route 2: Willowmist Riverway — Pure riverside & willow-woodland commons (+ Ringkit, Buzznib, Sootpip; no Pyrofox/Morphkin).
	# Total weight = 600. Nibblefin is caught by fishing Willowmist River!
	if near_water:
		return [
			{"id": "puddletad",  "w": 138},
			{"id": "dewsnail",   "w": 102},
			{"id": "twigsprout", "w": 72},
			{"id": "fluffseed",  "w": 60},
			{"id": "ringkit",    "w": 54},
			{"id": "buzznib",    "w": 48},
			{"id": "cottontuft", "w": 42},
			{"id": "sootpip",    "w": 36},
			{"id": "peepchick",  "w": 24},
			{"id": "pipmouse",   "w": 24},
		]
	return [
		{"id": "twigsprout", "w": 102},
		{"id": "fluffseed",  "w": 90},
		{"id": "cottontuft", "w": 78},
		{"id": "ringkit",    "w": 72},
		{"id": "buzznib",    "w": 72},
		{"id": "peepchick",  "w": 60},
		{"id": "sootpip",    "w": 54},
		{"id": "pipmouse",   "w": 48},
		{"id": "puddletad",  "w": 12},
		{"id": "dewsnail",   "w": 12},
	]

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	# Walk East down the open East Woodland Trail -> Return smoothly to Sunmeadow Village!
	if player.global_position.x >= 39.8 and absf(player.global_position.z - 1.8) <= 4.2:
		if not _check_zone_gate_by_target("sunmeadow_village", Vector3(38.2, player.global_position.y, player.global_position.z)):
			return
		_transition_to_zone("sunmeadow_village", Vector3(-39.5, 0.0, -0.75), "east")

func _load_r2_splat() -> void:
	if _r2_splat_img != null:
		return
	var abs_p := ProjectSettings.globalize_path(R2_SPLAT_PATH)
	if FileAccess.file_exists(abs_p):
		_r2_splat_img = Image.load_from_file(abs_p)
		if _r2_splat_img != null:
			_r2_splat_w = maxi(1, _r2_splat_img.get_width())
			_r2_splat_h = maxi(1, _r2_splat_img.get_height())

func _sample_r2_splat(wx: float, wz: float) -> Color:
	if _r2_splat_img == null:
		return Color(0, 0, 0, 1)
	var sx := clampi(int((wx - R2_WORLD_MIN.x) / R2_WORLD_SIZE.x * float(_r2_splat_w)), 0, _r2_splat_w - 1)
	var sy := clampi(int((wz - R2_WORLD_MIN.y) / R2_WORLD_SIZE.y * float(_r2_splat_h)), 0, _r2_splat_h - 1)
	return _r2_splat_img.get_pixel(sx, sy)

func _r2_river_z_at(x: float) -> float:
	if x <= R2_RIVER_POINTS[0].x:
		return R2_RIVER_POINTS[0].y
	var n := R2_RIVER_POINTS.size()
	for i in range(n - 1):
		if x <= R2_RIVER_POINTS[i + 1].x:
			var p0: Vector2 = R2_RIVER_POINTS[maxi(0, i - 1)]
			var p1: Vector2 = R2_RIVER_POINTS[i]
			var p2: Vector2 = R2_RIVER_POINTS[i + 1]
			var p3: Vector2 = R2_RIVER_POINTS[mini(n - 1, i + 2)]
			var t := clampf((x - p1.x) / maxf(0.001, p2.x - p1.x), 0.0, 1.0)
			var t2 := t * t
			var t3 := t2 * t
			return 0.5 * (2.0 * p1.y + (-p0.y + p2.y) * t + (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2 + (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3)
	return R2_RIVER_POINTS[n - 1].y

func _r2_river_dist_at(x: float, z: float) -> float:
	var rz := _r2_river_z_at(x)
	var dz_dx := _r2_river_z_at(x + 0.5) - _r2_river_z_at(x - 0.5)
	return absf(z - rz) / sqrt(1.0 + dz_dx * dz_dx)

func _is_r2_clear_of_roads(wx: float, wz: float, margin: float = 1.25) -> bool:
	if _r2_river_dist_at(wx, wz) < 3.6 + margin * 0.45:
		return false
	if Vector2(wx, wz).distance_to(R2_BRIDGE_CENTER) < 6.4:
		return false
	var c0 := _sample_r2_splat(wx, wz)
	if c0.g > 0.14 or c0.r > 0.14:
		return false
	if margin > 0.1:
		for ang_i in range(8):
			var a := float(ang_i) * (TAU / 8.0)
			var c1 := _sample_r2_splat(wx + cos(a) * margin, wz + sin(a) * margin)
			if c1.g > 0.14 or c1.r > 0.14:
				return false
	return true

func _ensure_r2_off_road(pos_xz: Vector2, margin: float = 1.45) -> Vector2:
	if _is_r2_clear_of_roads(pos_xz.x, pos_xz.y, margin):
		return pos_xz
	var radii: Array[float] = [1.0, 1.9, 2.9, 4.0, 5.2, 6.4]
	for r_step in radii:
		for ang_i in range(12):
			var a := float(ang_i) * (TAU / 12.0)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -39.5 or cand.x > 39.5 or cand.y < -39.5 or cand.y > 39.5:
				continue
			if _is_r2_clear_of_roads(cand.x, cand.y, margin):
				return cand
	return pos_xz

func _ensure_r2_clear_and_visible(pos_xz: Vector2, margin: float = 1.35, is_tree_node: bool = false) -> Vector2:
	if _is_r2_clear_of_roads(pos_xz.x, pos_xz.y, margin) and not _is_visually_occluded_by_tall_prop(pos_xz, is_tree_node):
		return pos_xz
	var angles: Array[float] = [90.0, 60.0, 120.0, 30.0, 150.0, 0.0, 180.0, -35.0, -145.0, -90.0]
	var radii: Array[float] = [1.0, 1.9, 2.9, 4.0, 5.2, 6.4]
	for r_step in radii:
		for deg in angles:
			var a := deg_to_rad(deg)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -39.0 or cand.x > 39.0 or cand.y < -39.0 or cand.y > 39.0:
				continue
			if _is_r2_clear_of_roads(cand.x, cand.y, margin) and not _is_visually_occluded_by_tall_prop(cand, is_tree_node):
				return cand
	return _ensure_r2_off_road(pos_xz, margin)

func _sample_ground_y(x: float, z: float) -> float:
	var edge_x := smoothstep(26.0, 46.0, absf(x))
	var edge_z := smoothstep(26.0, 46.0, absf(z))
	var roll := 0.24 * sin(x * 0.08 + 0.4) * cos(z * 0.09 - 0.2) + 0.18 * cos(x * 0.05 + z * 0.06)
	var h := roll * 0.45 + (edge_x * 0.72 + edge_z * 1.05) * (0.75 + 0.25 * sin(x * 0.13 + z * 0.11))

	# Soft rolling grassy hills framing the West frontier trail, while keeping East village vista gently graded for Sunmeadow's cottages!
	if x < -40.0:
		var hill_t := smoothstep(40.0, 58.0, absf(x))
		var road_saddle := smoothstep(2.4, 8.8, absf(z + 2.0))
		h += hill_t * 2.55 * road_saddle * (0.86 + 0.18 * sin(x * 0.08 + z * 0.09))
	elif x > 42.0:
		# Level Sunmeadow's western village yard (z = -16..+14) while softly rolling hills rise beyond north/south flanks!
		var village_yard := smoothstep(42.0, 50.0, x) * smoothstep(20.0, 12.0, absf(z - 0.5))
		h = lerpf(h, 0.14, village_yard)

	# Gently level roads, camp clearing & bridge landings so trails feel smooth and graded!
	var sp := _sample_r2_splat(x, z)
	var road_t := clampf((sp.g + sp.r) * 1.25, 0.0, 1.0)
	h = lerpf(h, clampf(h * 0.35, 0.0, 0.42), road_t)
	h = maxf(0.0, h)

	# Keep bridge landings gently graded to y = 0.04 so the arched wooden bridge meets dry ground seamlessly!
	var bdist := Vector2(x, z).distance_to(R2_BRIDGE_CENTER)
	if bdist < 9.5:
		h = lerpf(h, 0.04, smoothstep(9.5, 5.2, bdist))

	# Smoothly bank riverbanks & carve the riverbed down to y = -1.35!
	var rdist := _r2_river_dist_at(x, z)
	if rdist < 6.4:
		var bank_t := smoothstep(6.4, 3.6, rdist)
		h = lerpf(h, 0.04, bank_t)
	if rdist < 3.55:
		var bed_t := smoothstep(3.55, 2.05, rdist)
		h = lerpf(h, -1.35, bed_t)
	return h

# ==============================================================================
# 1. PROCEDURAL 3D TERRAIN, WILLOWMIST RIVER & WALKABLE ARCHED WOODEN BRIDGE
# ==============================================================================
func _build_zone_geometry() -> void:
	_load_r2_splat()
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new()
		vp.name = "VillageProps"
		add_child(vp)

	_build_r2_terrain_mesh()
	_build_r2_river_and_bridge()

func _build_r2_terrain_mesh() -> void:
	const MESH_MIN := -82.0
	const MESH_SIZE := 164.0
	const SUBDIV := 148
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

			var n00 := _r2_grid_normal(heights, SUBDIV, ix, iz, step_x, step_z)
			var n10 := _r2_grid_normal(heights, SUBDIV, ix + 1, iz, step_x, step_z)
			var n01 := _r2_grid_normal(heights, SUBDIV, ix, iz + 1, step_x, step_z)
			var n11 := _r2_grid_normal(heights, SUBDIV, ix + 1, iz + 1, step_x, step_z)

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
	mat.set_shader_parameter("splat_map", GameState.load_tex(R2_SPLAT_PATH))
	mat.set_shader_parameter("tex_grass", GameState.load_tex("res://assets/textures/tex-meadow-grass.jpg"))
	mat.set_shader_parameter("tex_cobble", GameState.load_tex("res://assets/textures/tex-cobble.jpg"))
	mat.set_shader_parameter("tex_dirt", GameState.load_tex("res://assets/textures/tex-trodden-earth.jpg"))
	mat.set_shader_parameter("tex_bank", GameState.load_tex("res://assets/textures/tex-forest-moss.jpg"))
	mat.set_shader_parameter("world_min", R2_WORLD_MIN)
	mat.set_shader_parameter("world_size", R2_WORLD_SIZE)
	var sm_sp := GameState.load_tex("res://assets/textures/sunmeadow_splat.png")
	if sm_sp != null:
		mat.set_shader_parameter("neighbor_splat_map", sm_sp)
		mat.set_shader_parameter("neighbor_side", 1)
		mat.set_shader_parameter("neighbor_world_min", Vector2(-48.0, -42.0))
		mat.set_shader_parameter("neighbor_world_size", Vector2(96.0, 80.0))
		mat.set_shader_parameter("neighbor_offset", Vector2(87.2, 2.55))
		mat.set_shader_parameter("neighbor_seam", 43.2)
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

func _r2_grid_normal(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, sx: float, sz: float) -> Vector3:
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

func _build_r2_river_and_bridge() -> void:
	# 1. Animated Winding Willowmist River Surface Mesh following R2_RIVER_POINTS!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS := 168
	const HALF_W := 3.85
	var x_min := -84.0
	var x_max := 84.0
	var u_accum := 0.0
	var prev_c := Vector2(x_min, _r2_river_z_at(x_min))

	var left_pts: Array[Vector3] = []
	var right_pts: Array[Vector3] = []
	var u_vals: Array[float] = []

	for i in range(SEGS + 1):
		var t := float(i) / float(SEGS)
		var rx := lerpf(x_min, x_max, t)
		var rz := _r2_river_z_at(rx)
		var cur_c := Vector2(rx, rz)
		if i > 0:
			u_accum += cur_c.distance_to(prev_c) * 0.12
		prev_c = cur_c
		var dz_dx := _r2_river_z_at(rx + 0.4) - _r2_river_z_at(rx - 0.4)
		var tang := Vector2(0.8, dz_dx).normalized()
		var nrm := Vector2(-tang.y, tang.x) # perpendicular in XZ
		var lp := cur_c - nrm * HALF_W
		var rp := cur_c + nrm * HALF_W
		left_pts.append(Vector3(lp.x, -0.52, lp.y))
		right_pts.append(Vector3(rp.x, -0.52, rp.y))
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

	var river_mi := MeshInstance3D.new()
	river_mi.name = "WillowmistRiver"
	river_mi.mesh = st.commit()
	var wsh := load("res://shaders/river_water.gdshader") as Shader
	var wmat := ShaderMaterial.new()
	wmat.shader = wsh
	var wtex := GameState.load_tex("res://assets/textures/tex-water-storybook.jpg")
	if wtex != null:
		wmat.set_shader_parameter("tex_water", wtex)
	river_mi.material_override = wmat
	river_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river_mi)

	# 2. Handcrafted Walkable Arched 3D Wooden River Bridge at (0.0, 2.0) angled +55 deg across the river!
	var br_root := Node3D.new()
	br_root.name = "WillowmistRiverBridge"
	br_root.position = Vector3(R2_BRIDGE_CENTER.x, 0.0, R2_BRIDGE_CENTER.y)
	br_root.rotation_degrees = Vector3(0.0, R2_BRIDGE_ROT_DEG, 0.0)
	add_child(br_root)

	var plank_mat := StandardMaterial3D.new()
	plank_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	plank_mat.albedo_color = Color(0.95, 0.89, 0.78)
	plank_mat.uv1_scale = Vector3(0.65, 0.65, 0.65)
	plank_mat.roughness = 0.86
	plank_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var timber_mat := StandardMaterial3D.new()
	timber_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	timber_mat.albedo_color = Color(0.74, 0.60, 0.45)
	timber_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	timber_mat.roughness = 0.88
	timber_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# Build smoothly arched wooden bridge deck mesh running flush into the dirt road at both ends (no stone end blocks!)
	var half_span := R2_BRIDGE_SPAN * 0.5
	var arch_h := 0.68
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	const B_SEGS := 16
	for i in range(B_SEGS):
		var t0 := float(i) / float(B_SEGS)
		var t1 := float(i + 1) / float(B_SEGS)
		var x0 := lerpf(-half_span - 0.35, half_span + 0.35, t0)
		var x1 := lerpf(-half_span - 0.35, half_span + 0.35, t1)
		var y0 := -0.06 + sin(t0 * PI) * arch_h
		var y1 := -0.06 + sin(t1 * PI) * arch_h
		var p00 := Vector3(x0, y0, -R2_BRIDGE_HALF_W)
		var p10 := Vector3(x1, y1, -R2_BRIDGE_HALF_W)
		var p01 := Vector3(x0, y0,  R2_BRIDGE_HALF_W)
		var p11 := Vector3(x1, y1,  R2_BRIDGE_HALF_W)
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

	# Walkable Layer-1 Bridge Deck Collider (named PierDeckCollider so pathfinder obstacle scan never blocks the bridge!)
	var br_sb := StaticBody3D.new()
	br_sb.name = "PierDeckCollider"
	br_sb.collision_layer = 1
	br_sb.collision_mask = 0
	var br_cs := CollisionShape3D.new()
	br_cs.shape = deck_mesh.create_trimesh_shape()
	br_sb.add_child(br_cs)
	br_root.add_child(br_sb)

	# Sturdy timber posts & arched handrails along both edges (planks descend straight into the earth — zero stone end blocks!)
	var post_ts: Array[float] = [0.05, 0.23, 0.41, 0.59, 0.77, 0.95]
	var rail_zs: Array[float] = [-R2_BRIDGE_HALF_W + 0.12, R2_BRIDGE_HALF_W - 0.12]
	for rz in rail_zs:
		for pi in range(post_ts.size()):
			var pt: float = post_ts[pi]
			var px := lerpf(-half_span - 0.35, half_span + 0.35, pt)
			var py := -0.06 + sin(pt * PI) * arch_h
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.20, 1.25, 0.20)
			post.mesh = pm
			post.material_override = timber_mat
			post.position = Vector3(px, py + 0.32, rz)
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			br_root.add_child(post)

			# Mount 4 sculpted wrought-iron glowing Bridge Lanterns atop the 4 corner bridge posts (lit at Dusk/Night/Storm!)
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
					"node": lan_root,
					"light": lt,
					"halo": halo,
					"dusk_e": 1.45,
					"night_e": 2.65,
					"phase": float(pi) * 1.4 + (0.7 if rz > 0.0 else 0.0),
				})

			if pi < post_ts.size() - 1:
				var nt: float = post_ts[pi + 1]
				var nx := lerpf(-half_span - 0.35, half_span + 0.35, nt)
				var ny := -0.06 + sin(nt * PI) * arch_h
				var seg_len := Vector2(nx - px, ny - py).length()
				var seg_ang := atan2(ny - py, nx - px)
				for rail_h in [0.78, 0.42]:
					var rh: float = float(rail_h)
					var rail := MeshInstance3D.new()
					var rm := BoxMesh.new()
					rm.size = Vector3(seg_len + 0.08, 0.11, 0.12)
					rail.mesh = rm
					rail.material_override = timber_mat
					rail.position = Vector3((px + nx) * 0.5, (py + ny) * 0.5 + rh, rz)
					rail.rotation.z = seg_ang
					rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					br_root.add_child(rail)

	# Full-length solid Layer-2 Railing Colliders along BOTH sides of the bridge (extending past all 4 end lantern posts!)
	# Prevents walking through the bridge sides or off the middle into the river at ANY point along the span!
	for side_idx: int in range(2):
		var rz_wall: float = (-R2_BRIDGE_HALF_W - 0.04) if side_idx == 0 else (R2_BRIDGE_HALF_W + 0.04)
		var rail_sb := StaticBody3D.new()
		rail_sb.name = "BridgeRailWall_%s" % ("N" if side_idx == 0 else "S")
		rail_sb.collision_layer = 2
		rail_sb.collision_mask = 0
		var rail_cs := CollisionShape3D.new()
		var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(R2_BRIDGE_SPAN + 1.15, 2.8, 0.44)
		rail_cs.shape = rail_box
		rail_cs.position = Vector3(0.0, 1.10, rz_wall)
		rail_sb.add_child(rail_cs)
		br_root.add_child(rail_sb)

# ==============================================================================
# 2. PATHFINDER & ZONE CONTENT POPULATION
# ==============================================================================
func _build_zone_pathfinder() -> void:
	if player != null:
		player.world_bounds_min = Vector2(-40.5, -42.5)
		player.world_bounds_max = Vector2(42.5, 42.5)
	pathfinder.build_from_route_config(self, {
		"world_min": R2_WORLD_MIN,
		"world_size": R2_WORLD_SIZE,
		"walk_min": Vector2(-40.5, -42.5),
		"walk_max": Vector2(42.5, 42.5),
		"splat_path": R2_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R2_RIVER_POINTS,
		"bridge_specs": [
			{"c": R2_BRIDGE_CENTER, "a": deg_to_rad(R2_BRIDGE_ROT_DEG), "span": R2_BRIDGE_SPAN, "half_w": R2_BRIDGE_HALF_W},
		],
		"obstacle_groups": ["VillageProps"],
		"clear_circles": [
			{"pos": Vector2(41.2, 1.8),  "r": 2.4},
			{"pos": Vector2(37.6, 1.8),  "r": 2.2},
			{"pos": Vector2(-40.0, -2.0), "r": 2.2},
			{"pos": Vector2(-13.5, 11.5), "r": 2.4},
			{"pos": Vector2(-14.2, 8.8),  "r": 1.3},
			{"pos": Vector2(-19.5, 15.0), "r": 1.6},
			{"pos": Vector2(-18.2, 17.0), "r": 1.8},
		],
	})
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		for cf in _campfires.values():
			pathfinder.mark_dynamic_circle(cf.get("pos_xz", Vector2.ZERO), 0.92)

func _populate_zone_content() -> void:
	_spawn_r2_landmarks_and_gates()
	_spawn_r2_ranger_npc()
	# Spawn Timber Trees FIRST so every Harvestable Plant checks real tree canopies for 100% visibility!
	_spawn_r2_timber_forest()
	_spawn_r2_harvest_nodes()
	_spawn_r2_river_fishing_spots()
	_spawn_r2_tall_grass_glades()
	_spawn_r2_forest_floor_details()
	_init_r2_ambient_wildlife()
	_spawn_r2_world_vignettes()
	_cache_occluders_and_lamps()
	_build_zone_pathfinder()

func _spawn_r2_prop_sprite(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, col_radius: float = 0.0, y_bias: float = -0.05) -> Node3D:
	var tex := GameState.load_crisp_tex(tex_path)
	if tex == null:
		return null
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = tex
	sp.centered = false
	sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.position = Vector3(0.0, y_bias, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.38
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if world_h >= 1.1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sp)

	if col_radius > 0.05:
		var sb := StaticBody3D.new()
		sb.collision_layer = 2
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = col_radius
		cyl.height = 2.6
		cs.shape = cyl
		cs.position = Vector3(0.0, 1.3, 0.0)
		sb.add_child(cs)
		holder.add_child(sb)
	if "outcrop" in tex_path.to_lower() or "boulder" in tex_path.to_lower():
		_ground_hillside_prop_node(holder, "outcrop" in tex_path.to_lower() or world_h >= 1.45)
	return holder

func _spawn_r2_trail_lantern(parent: Node3D, node_name: String, pos_xz: Vector2, flip_h: bool = false, facing_dir: String = "") -> void:
	_spawn_hd_trail_lantern(parent, node_name, pos_xz, flip_h, facing_dir)

func _spawn_r2_landmarks_and_gates() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. OPTION 1: Open Rolling Hills & Natural Woodland Pass on East (keeping mirrored Sunmeadow cottage yards 100% open!)
	var east_gate_xz := Vector2(41.2, 1.8)
	var r2_cottage_excl: Array = [
		Vector3(52.6, -1.65, 7.6),
		Vector3(56.0, 8.75, 7.6),
		Vector3(60.4, -10.65, 7.4),
	]
	_spawn_woodland_pass_border(props_root, "R2EastWoodlandPass", east_gate_xz, false, 40.0, 39.0, 4.6, 21.5, Callable(), r2_cottage_excl)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r2_east_gate_arch",
		"label": "Follow East Trail -> Sunmeadow Village",
		"pos_xz": east_gate_xz,
		"walk_xz": Vector2(39.6, 1.8),
		"ring_xz": east_gate_xz,
		"click_radius": 3.5,
		"target_zone": "sunmeadow_village",
		"spawn_pos": Vector3(-39.5, 0.0, -0.75),
		"facing": "east",
	})
	var east_sign_xz := Vector2(36.8, -1.6)
	_spawn_r2_prop_sprite(props_root, "R2EastSignpost", "res://assets/sprites/prop-signpost.png", east_sign_xz, 2.05, false, 0.35)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r2_east_gate_sign",
		"label": "Travel East -> Sunmeadow Village",
		"pos_xz": east_sign_xz,
		"walk_xz": Vector2(36.8, 0.6),
		"ring_xz": east_sign_xz,
		"click_radius": 2.0,
		"target_zone": "sunmeadow_village",
		"spawn_pos": Vector3(-39.5, 0.0, -0.75),
		"facing": "east",
	})
	_spawn_r2_trail_lantern(props_root, "R2Lamp_East", _snap_to_road_edge(Vector2(36.2, 4.2), Vector2(0.0, 1.0), 0.35, _r2_splat_img, R2_WORLD_MIN, R2_WORLD_SIZE), false, "north")

	# 2. OPTION 1: Open Rolling Hills & Natural Woodland Pass on West (toward future Willowbrook Crossing!)
	var west_gate_xz := Vector2(-41.2, -2.0)
	_spawn_woodland_pass_border(props_root, "R2WestWoodlandPass", west_gate_xz, true, 39.0, 40.0, 4.6, -16.0)
	var west_sign_xz := Vector2(-36.6, -5.2)
	_spawn_r2_prop_sprite(props_root, "R2WestSignpost", "res://assets/sprites/prop-signpost.png", west_sign_xz, 2.05, true, 0.35)
	for g_pair in [
		["r2_west_frontier_arch", west_gate_xz, Vector2(-39.4, -2.0), 3.5],
		["r2_west_frontier_sign", west_sign_xz, Vector2(-36.6, -2.8), 2.0],
	]:
		player.interactables.append({
			"kind": "zone_gate",
			"id": str(g_pair[0]),
			"label": "Western Trailhead -> Willowbrook Crossing",
			"pos_xz": g_pair[1],
			"walk_xz": g_pair[2],
			"ring_xz": g_pair[1],
			"click_radius": float(g_pair[3]),
			"preview_only": true,
			"preview_title": "Western Trailhead • Willowbrook Crossing",
			"preview_lines": [
				"WEST: Willowbrook Crossing & Misty Marshlands (Coming in a future chapter — some passages will unlock through story quests and rival battles!)",
				"EAST: Sunmeadow Village  •  CENTER: Willowmist Wooden Bridge & River Fishing Spots",
			],
		})
	_spawn_r2_trail_lantern(props_root, "R2Lamp_West", _snap_to_road_edge(Vector2(-33.4, -3.5), Vector2(0.0, -1.0), 0.35, _r2_splat_img, R2_WORLD_MIN, R2_WORLD_SIZE), false, "south")

	# 3. Bridge Approaches (every lamp auto-snapped to exact pure-grass road edge via splat map!) & Scout Lena's Off-Path Grass Meadow Camp!
	_spawn_r2_trail_lantern(props_root, "R2Lamp_BridgeN", _snap_to_road_edge(Vector2(5.2, -3.0), Vector2(0.0, -1.0), 0.08, _r2_splat_img, R2_WORLD_MIN, R2_WORLD_SIZE), false, "south")
	_spawn_r2_trail_lantern(props_root, "R2Lamp_BridgeS", _snap_to_road_edge(Vector2(-6.2, 8.8), Vector2(0.45, 0.89), 0.42, _r2_splat_img, R2_WORLD_MIN, R2_WORLD_SIZE), true)

	# Scout Lena's Off-Path Riverside Meadow Camp (cleanly grounded Tent with zero buried corner + Campfire + Grounded Woodpile + Camp Chair!)
	var camp_tent_xz := Vector2(-23.2, 14.6)
	var lena_tent := _spawn_r2_prop_sprite(props_root, "R2LenaCampTent", "res://assets/sprites/prop-camp-tent-a.png", camp_tent_xz, 3.25, false, 1.55, -0.10)
	if lena_tent != null:
		var l_ao := MeshInstance3D.new()
		var l_pm := PlaneMesh.new(); l_pm.size = Vector2(3.75, 2.05)
		l_ao.mesh = l_pm
		var l_mat := StandardMaterial3D.new()
		l_mat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		l_mat.albedo_color = Color(0.10, 0.08, 0.06, 0.78)
		l_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		l_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		l_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		l_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		l_ao.material_override = l_mat
		l_ao.position = Vector3(0.0, 0.025, 0.06)
		l_ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lena_tent.add_child(l_ao)
	var r2_wp := _spawn_r2_prop_sprite(props_root, "R2CampWoodpile", "res://assets/sprites/prop-woodpile.png", Vector2(-16.8, 17.8), 1.42, false, 0.70, -0.10)
	if r2_wp != null:
		var w_ao := MeshInstance3D.new()
		var w_pm := PlaneMesh.new(); w_pm.size = Vector2(1.95, 1.05)
		w_ao.mesh = w_pm
		var w_mat := StandardMaterial3D.new()
		w_mat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		w_mat.albedo_color = Color(0.10, 0.08, 0.06, 0.76)
		w_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		w_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		w_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		w_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		w_ao.material_override = w_mat
		w_ao.position = Vector3(0.0, 0.022, 0.04)
		w_ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r2_wp.add_child(w_ao)

	# Cozy South-facing Wooden & Canvas Folding Camp Chair tucked right beside Lena's campfire (sized & seated cleanly!)
	var chair_xz := Vector2(-19.5, 14.0)
	var b_gy := _sample_ground_y(chair_xz.x, chair_xz.y)
	_spawn_r2_prop_sprite(props_root, "R2CampChair", "res://assets/sprites/prop-camp-chair.png", chair_xz, 1.68, false, 0.45, -0.05)
	var b_front_xz := chair_xz + Vector2(0.0, 1.25)
	var b_seat_pos := Vector3(chair_xz.x, b_gy - 0.14, chair_xz.y + 0.12)
	var b_wk_pos := Vector3(chair_xz.x - 1.45, b_gy + 0.04, chair_xz.y + 0.55)
	player.interactables.append({
		"kind": "bench",
		"id": "r2_camp_chair",
		"label": "Rest in Camp Chair",
		"pos_xz": chair_xz,
		"walk_xz": b_front_xz,
		"ring_xz": chair_xz,
		"click_radius": 1.55,
		"bench_data": {
			"id": "r2_camp_chair",
			"name": "Camp Chair",
			"seat_label": "Camp Chair",
			"pos_xz": chair_xz,
			"front_xz": b_front_xz,
			"face_dir": "down",
			"seat_player": b_seat_pos,
			"seat_wk": b_wk_pos,
			"wk_stand": b_wk_pos,
		},
	})

	# Permanent warm Riverside Campfire tucked cleanly OFF the path in the grassy meadow beside Lena's tent!
	_spawn_campfire_instance("r2_riverside_campfire", Vector2(-19.5, 16.4), "oak_logs", true)

	# 4. Old Garrick's Enterable Timber Cabin (North Spur — Woodcutting Master Quest!) & Southern Shack
	_spawn_woodland_shack(
		props_root,
		"R2NorthWoodlandShack",
		"res://assets/sprites/prop-woodland-shack-a.png",
		Vector2(-6.5, -25.8),
		6.2,
		false,
		"",
		"Old Garrick's Timber Cabin",
		[],
		Vector2(0.65, 0.08),
		Vector2(0.45, 0.67)
	)
	var g_door_xz := Vector2(-7.84, -25.60)
	var g_door_gy := _sample_ground_y(g_door_xz.x, g_door_xz.y)
	player.interactables.append({
		"kind": "door",
		"label": "Enter Old Garrick's Timber Cabin",
		"pos_xz": g_door_xz,
		"pos_y": g_door_gy,
		"walk_xz": Vector2(-7.84, -23.75),
		"ring_xz": g_door_xz,
		"click_radius": 2.05,
		"door_data": {
			"id": "garrick_cabin",
			"name": "Old Garrick's Timber Cabin",
			"door_y": 0.96,
			"door_w": 1.35,
			"door_h": 2.10,
			"exit_xz": Vector2(-7.84, -23.35),
		},
	})
	_sync_garrick_woodpile_quest_prop()
	_sync_garrick_cabin_door_marker()
	if not GameState.state_changed.is_connected(_sync_garrick_cabin_door_marker):
		GameState.state_changed.connect(_sync_garrick_cabin_door_marker)
	_spawn_woodland_shack(
		props_root,
		"R2SouthWoodlandShack",
		"res://assets/sprites/prop-woodland-shack-b.png",
		Vector2(2.6, 21.8),
		6.2,
		false,
		"r2_south_shack_door",
		"Riverside Log Shack",
		[
			"An old log-and-shingle woodsman's shack sitting peacefully at the end of the southern meadow lane, a coil of hemp rope resting on the porch.",
			"Warm embers faintly scent the air, though the latched door stays quiet for now.",
		],
		Vector2(0.68, 0.10),
		Vector2(0.14, 0.69)
	)

	# 5. Weathered Roadside Wooden Horse Wagon parked off the East approach road (quest-ready landmark!)
	var r2_wagon_xz := _snap_to_road_edge(Vector2(23.5, -2.0), Vector2(0.0, -1.0), 1.05, _r2_splat_img, R2_WORLD_MIN, R2_WORLD_SIZE)
	_spawn_roadside_wagon(
		props_root,
		"R2RoadsideWagon",
		r2_wagon_xz,
		2.68,
		false,
		"r2_roadside_wagon",
		"Roadside Supply Wagon",
		[
			"An unhitched wooden supply wagon parked cleanly on the grassy shoulder beside the Willowmist trail.",
			"A folded burlap tarp and a couple of weathered crates sit in the open back bed, leaving plenty of room for cargo.",
		]
	)

	# 6. Lived-In Willowmist Riverway Scenery Landmarks (Fish Rack & Solo Angler Tent near Hal, NW Mossy Stone Shrine, SE Broken Cart!)
	var r2_fish_xz := _ensure_r2_off_road(Vector2(-10.5, -7.2), 1.25)
	_spawn_scenery_landmark(
		props_root, "R2HalFishRack", "res://assets/sprites/prop-fish-rack.png", r2_fish_xz, 1.90, true, 0.85, -0.06,
		"r2_hal_fish_rack", "River Angler's Fish Rack",
		[
			"River Angler Hal's weathered timber drying rack along the Willowmist bank, freshly strung with silver trout and golden carp.",
		]
	)
	var r2_solo_tent_xz := _ensure_r2_off_road(Vector2(-8.1, -10.3), 1.35)
	_spawn_scenery_landmark(
		props_root, "R2HalSoloTent", "res://assets/sprites/prop-solo-angler-tent.png", r2_solo_tent_xz, 2.12, false, 1.15, -0.06,
		"r2_hal_solo_tent", "Angler Hal's Solo Tent",
		[
			"A compact single-person olive canvas pup-tent pitched quietly beside the Willowmist bank, with a neatly rolled wool blanket tucked inside.",
		]
	)
	var r2_cart_xz := _ensure_r2_off_road(Vector2(18.5, 22.8), 1.6)
	_spawn_scenery_landmark(
		props_root, "R2BrokenCart", "res://assets/sprites/prop-broken-cart.png", r2_cart_xz, 2.25, true, 1.25, -0.08,
		"r2_broken_cart", "Mossy Abandoned Cart",
		[
			"An old timber cart tilted into the meadow grass with a splintered spoked wheel and two moss-grown supply crates resting beside the axle.",
		]
	)

func _spawn_r2_ranger_npc() -> void:
	var npc_root := Node3D.new()
	npc_root.name = "VillageNPCs"
	add_child(npc_root)

	var nd := {
		"id": "river_scout_lena",
		"name": "River Scout Lena",
		"sprite": "res://assets/sprites/npc_hd2d/npc-scout-lena.png",
		"portrait": "res://assets/sprites/npc_hd2d/npc-scout-lena.png",
		"pos_xz": Vector2(-14.6, 13.4),
		"height": 2.22,
		"lines": [
			"Hey there, %s! Welcome to Willowmist Riverway — the Sunmeadow River widens right out here under the weeping willows." % GameState.player_name,
			"Keep an eye out for rippling eddies along both riverbanks! Trout, perch, and silver salmon love the current below the wooden bridge.",
			"And watch your step in the riverside tall grass — Tide and Verdant Wildkin roam these meadows, stronger than the ones back near Sunmeadow!",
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

	var lena_raw_wps: Array[Vector2] = [
		Vector2(-18.2, 16.2),
		Vector2(-15.0, 11.2),
		Vector2(-18.0, 9.2),
		Vector2(-22.0, 7.2),
		Vector2(-26.0, 4.2),
		Vector2(-30.0, 1.6),
	]
	var lena_waypoints: Array[Vector2] = _snap_waypoints_to_road_center(lena_raw_wps, _r2_splat_img, R2_WORLD_MIN, R2_WORLD_SIZE, true)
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
		"waypoints": lena_waypoints,
		"wp_idx": 1,
		"wp_step": 1,
		"ping_pong": true,
		"wait_timer": 1.8,
		"look_timer": 2.0,
		"move_speed": 1.42,
		"has_4dir": true,
		"walk_tex": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-scout-lena.png"),
		"walk_diag_tex": _load_npc_diag_walk_tex("res://assets/sprites/npc_hd2d/walk-scout-lena.png"),
		"idle_tex": tex,
		"interactable": inter_entry,
		"state": "idle",
		"timer": 3.0,
		"target": xz,
		"walk_phase": 0.0,
		"dir4": "down",
		"dir8": "down",
		"phase": 0.9,
		"highlight_timer": 0.0,
	})

	# Spawn wandering trail traveler Wayfarer Galen strolling cleanly back-and-forth along Route 2's straight East-West road
	# (stopping to look around naturally near the bridge and East approach — pure cardinal walking, zero diagonal sliding!)
	var galen_r2_raw: Array[Vector2] = [
		Vector2(32.5, 1.7),
		Vector2(25.0, 1.0),
		Vector2(17.5, -0.8),
		Vector2(11.5, -2.0),
		Vector2(7.5, -2.2),
	]
	var galen_r2_wps: Array[Vector2] = _snap_waypoints_to_road_center(galen_r2_raw, _r2_splat_img, R2_WORLD_MIN, R2_WORLD_SIZE, false)
	_spawn_route_traveler_galen(npc_root, galen_r2_wps, [
		"Well met, %s! I'm Galen — I spend my days wandering the trails between Sunmeadow and the outer riverways, sketching landmarks and watching the Wildkin." % GameState.player_name,
		"River Scout Lena pitched her camp in the grassy clearing just past the bridge. You can smell her cedar campfire clear across the water at dusk!",
	])

	# Spawn NEW Fisherman character ("River Angler Hal") fishing peacefully on the dry north bank beside the bridge!
	var hal_x := -6.2
	var hal_river_z := _r2_river_z_at(hal_x)
	var hal_pos := Vector2(hal_x, hal_river_z - 4.65)
	var hal_bobber := Vector3(hal_x + 2.65, -0.50, _r2_river_z_at(hal_x + 2.65) - 2.15)
	_spawn_river_angler_npc(npc_root, {
		"id": "river_angler_hal",
		"name": "River Angler Hal",
		"sprite": "res://assets/sprites/npc_hd2d/npc-angler-hal-fishing.png",
		"portrait": "res://assets/sprites/npc_hd2d/npc-angler-hal.png",
		"pos_xz": hal_pos,
		"walk_xz": hal_pos + Vector2(-1.4, -0.8),
		"height": 2.26,
		"foot_cx": 100.0,
		"tip_x_px": 723.0,
		"tip_y_px": 334.0,
		"bobber_pos": hal_bobber,
		"phase": 1.6,
		"lines": [
			"Hey there, %s! Name's Hal — Barnaby taught me how to read the river currents, and this bend right by the wooden bridge is my favorite spot in all of Willowmist." % GameState.player_name,
			"Trout and silver salmon love resting in the cool eddies just downstream of those bridge pilings. Cast into the rippling rings whenever you see 'em!",
			"Keep an eye on the deep woods up north and south, too — folks say a wild brown bear and a lone gray wolf have been spotted wandering out here lately!",
		],
	})

func _spawn_r2_timber_forest() -> void:
	_timber_trees.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var stump_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")

	# Dense Lv.1 Meadow Birches (~32) + 4 iconic riverbank Silver Willows (Lv.45) + 3 Oaks (Lv.15) + 1 Highland Pine (Lv.30)
	var tree_specs: Array = [
		# --- East Sunmeadow Approach & North-East River Woods ---
		["meadow_birch",   Vector2(33.5, -8.5),  6.8, false],
		["meadow_birch",   Vector2(26.0, -7.2),  6.6, true],
		["meadow_birch",   Vector2(31.5, 9.2),   6.9, false],
		["silver_willow",  Vector2(22.5, 9.6),   7.3, false],
		["meadow_birch",   Vector2(18.5, 7.2),   6.5, true],
		["meadow_birch",   Vector2(34.2, -19.5), 7.0, true],
		["sunmeadow_oak",  Vector2(25.5, -21.0), 7.7, false],
		["meadow_birch",   Vector2(18.0, -28.0), 6.9, false],
		["meadow_birch",   Vector2(32.5, -31.0), 7.1, true],
		["meadow_birch",   Vector2(22.5, 25.5),  6.8, false],
		["meadow_birch",   Vector2(33.5, 29.5),  6.9, true],

		# --- North Foraging Woods & Upper Riverbank ---
		["meadow_birch",   Vector2(8.5, -13.5),  6.7, false],
		["meadow_birch",   Vector2(2.2, -28.5),  6.9, true],
		["meadow_birch",   Vector2(-9.5, -29.5), 7.0, false],
		["highland_pine",  Vector2(-21.5, -31.5), 8.2, true],
		["meadow_birch",   Vector2(-32.5, -29.5), 6.9, false],
		["silver_willow",  Vector2(-15.5, -15.5), 7.2, true],
		["meadow_birch",   Vector2(-26.5, -22.5), 6.8, false],
		["meadow_birch",   Vector2(-35.5, -23.0), 6.7, true],
		["meadow_birch",   Vector2(10.5, -34.5),  7.0, false],

		# --- Central Riverbank & South Willow Meadows ---
		["silver_willow",  Vector2(9.2, 16.2),   7.4, false],
		["meadow_birch",   Vector2(14.5, 24.5),  6.8, true],
		["meadow_birch",   Vector2(4.5, 28.5),   6.9, false],
		["meadow_birch",   Vector2(8.2, 19.5),   6.6, true],
		["meadow_birch",   Vector2(-4.5, 31.5),  7.0, false],
		["sunmeadow_oak",  Vector2(-17.5, 28.5), 7.7, true],
		["meadow_birch",   Vector2(-27.5, 26.5), 6.9, false],
		["meadow_birch",   Vector2(-34.5, 21.5), 7.0, true],
		["meadow_birch",   Vector2(-28.8, 21.0), 6.8, false],

		# --- West Gatehouse Approach & Willow Grove ---
		["silver_willow",  Vector2(-25.5, -4.5), 7.3, false],
		["meadow_birch",   Vector2(-17.5, -1.5), 6.7, true],
		["meadow_birch",   Vector2(-34.5, 9.5),  6.9, false],
		["meadow_birch",   Vector2(-28.5, 11.2), 6.6, true],
		["meadow_birch",   Vector2(-35.5, -8.5), 6.8, false],
		["sunmeadow_oak",  Vector2(-12.5, 34.5), 7.6, false],
		["meadow_birch",   Vector2(26.5, 34.0),  6.8, true],
		["meadow_birch",   Vector2(-33.5, 33.5), 6.9, false],
		["meadow_birch",   Vector2(1.5, -13.0),  6.6, true],
		["meadow_birch",   Vector2(-8.0, 2.5),   6.5, false],
	]

	var r2_keep_open: Array[Vector3] = [
		Vector3(23.5, -1.0, 5.8), # R2RoadsideWagon + south sightline
		Vector3(18.5, 24.0, 5.8), # R2BrokenCart + south sightline
	]
	var t_idx := 0
	for spec in tree_specs:
		var sp_id: String = str(spec[0])
		var pxz: Vector2 = _ensure_r2_off_road(spec[1], 1.65)
		if not _is_r2_clear_of_roads(pxz.x, pxz.y, 1.35):
			continue
		var blocks_lm := false
		for ko in r2_keep_open:
			if pxz.distance_to(Vector2(ko.x, ko.y)) < ko.z:
				blocks_lm = true
				break
		if blocks_lm:
			continue
		var holder := _spawn_extra_timber_tree(props_root, "R2_Timber_%02d" % t_idx, sp_id, pxz, float(spec[2]), bool(spec[3]))
		if holder != null:
			var spr := holder.get_node_or_null("Sprite") as Sprite3D
			if spr != null:
				_register_timber_tree_node("r2_tree_%02d" % t_idx, holder, spr, sp_id, stump_tex)
				t_idx += 1

	# HYBRID OPTION 4: Layered Mossy Stone Cliff Ridges framing ALL 4 borders (leaving East/West gates & river passes open!)
	var rim_root := Node3D.new()
	rim_root.name = "PerimeterCliffRidges"
	add_child(rim_root)

	var ns_zs: Array[float] = [-42.2, 43.2]
	for ns_z in ns_zs:
		var is_north: bool = (ns_z < 0.0)
		var xs: Array[float] = [-44.0, -33.0, -22.0, -11.0, 0.0, 11.0, 22.0, 33.0, 44.0]
		for xi in range(xs.size()):
			var cx: float = xs[xi]
			var cz: float = ns_z + (0.7 if (xi % 2 == 0) else -0.5)
			_spawn_cliff_ridge_segment(rim_root, "R2Cliff_%s_%02d" % ["N" if is_north else "S", xi], Vector2(cx, cz), 6.2 if is_north else 5.8, (xi % 2 == 1), Color(0.98, 0.96, 0.90, 1.0))
		if is_north:
			var back_xs: Array[float] = [-38.0, -25.0, -12.0, 1.0, 14.0, 27.0, 40.0]
			for bx in back_xs:
				_spawn_cliff_ridge_segment(rim_root, "R2CliffBackN_%d" % int(bx + 50.0), Vector2(bx, -47.8), 7.0, (int(bx) % 2 == 0), Color(0.91, 0.92, 0.86, 1.0))

	# OPTION A EXACT EAST BORDER MIRROR: Looking East past Route 2's woodland pass literally shows Sunmeadow Village's western cottages!
	# Exact coordinate transform from Sunmeadow -> Route 2 East: delta = Vector2(+87.2, +2.55)
	var mirror_root := Node3D.new()
	mirror_root.name = "SunmeadowEastBorderMirror"
	rim_root.add_child(mirror_root)
	var r2_excl: Array = []

	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_RowanCottage", "res://assets/sprites/prop-house-shingle-right.png", Vector2(52.6, -1.65),  0.032340426, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_KaelCottage",  "res://assets/sprites/prop-house-thatch-left.png",   Vector2(56.0, 8.75),   0.030522088, 0.0, true,  Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_YourHome",     "res://assets/sprites/prop-house-thatch-left.png",   Vector2(60.4, -10.65), 0.030522088, 0.0, true,  Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_Outfitter",    "res://assets/sprites/prop-cottage-blue-c1.png",     Vector2(69.8, 0.75),   0.016049383, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)

	r2_excl.append(Vector3(52.6, -1.65, 7.6))
	r2_excl.append(Vector3(56.0, 8.75, 7.6))
	r2_excl.append(Vector3(60.4, -10.65, 7.4))
	r2_excl.append(Vector3(69.8, 0.75, 8.2))

	# Lush distant woodland & willow riverbank backdrop beyond ALL 4 borders (skipping Sunmeadow's mirrored cottages!)
	_spawn_distant_horizon_woods(rim_root, {
		"seed": 62041,
		"inner_rect": Rect2(-46.5, -45.5, 93.0, 91.5),
		"outer_rect": Rect2(-80.0, -72.0, 160.0, 144.0),
		"clear_z_roads": [Vector2(1.8, 5.4), Vector2(-2.0, 5.4)],
		"west_river_z": -16.0,
		"east_river_z": 21.5,
		"exclude_circles": r2_excl,
	})

func _spawn_r2_harvest_nodes() -> void:
	_harvest_nodes.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	var patch_specs: Array = [
		# Fruit Trees in sunny riverside clearings
		["sunapple_tree",      Vector2(18.5, -14.5), false],
		["blossom_peach_tree", Vector2(-29.8, 15.2), true],

		# Wild Berry Bushes (Lv.1)
		["wild_berry_bush",    Vector2(28.5, 4.8),   false],
		["wild_berry_bush",    Vector2(18.5, 5.2),   true],
		["wild_berry_bush",    Vector2(-19.2, 4.8),  false],
		["wild_berry_bush",    Vector2(-31.2, 5.2),  true],

		# Meadow Mushroom Patches (Lv.12) in cool riverside hollows
		["meadow_mushroom",    Vector2(6.5, -21.5),  false],
		["meadow_mushroom",    Vector2(-3.5, 18.8),  true],
		["meadow_mushroom",    Vector2(24.5, -11.2), false],

		# Silvermint Herbs (Lv.25) thriving along Willowmist's misty riverbanks!
		["silvermint_herb",    Vector2(16.2, 18.5),  false],
		["silvermint_herb",    Vector2(-6.5, -11.5), true],
		["silvermint_herb",    Vector2(-21.5, -6.2), false],
		["silvermint_herb",    Vector2(4.2, 13.5),   true],

		# Golden Lavender (Lv.40)
		["golden_lavender",    Vector2(-8.2, -23.5), false],
		["golden_lavender",    Vector2(-27.8, 17.5), true],

		# Twilight Glowcap Mushrooms (Lv.55)
		["glowcap_mushroom",   Vector2(-29.5, -26.5), false],
		["glowcap_mushroom",   Vector2(28.5, 25.5),   true],
	]

	var h_idx := 0
	for ps in patch_specs:
		var sp_id: String = str(ps[0])
		var is_t := ("tree" in sp_id)
		var margin := 1.95 if is_t else 1.35
		var pxz: Vector2 = _ensure_r2_clear_and_visible(ps[1], margin, is_t)
		if not _is_r2_clear_of_roads(pxz.x, pxz.y, 1.0) or _is_visually_occluded_by_tall_prop(pxz, is_t):
			continue
		var spawned := _spawn_harvest_patch(props_root, "R2_Harvest_%02d" % h_idx, sp_id, pxz, bool(ps[2]))
		if not spawned.is_empty():
			_register_harvest_node("r2_harvest_%02d" % h_idx, spawned["holder"], spawned["sprite"], spawned["depleted"], sp_id, spawned["glow"])
			h_idx += 1

func _spawn_r2_river_fishing_spots() -> void:
	_dynamic_fish_spots.clear()
	var spots_root := Node3D.new()
	spots_root.name = "DynamicFishingSpots"
	add_child(spots_root)

	# 4 Scenic Willowmist River Fishing Spots (3 active at once — both North & South banks!)
	var candidates: Array[Dictionary] = [
		{"id": "r2_river_east_bend",  "label": "Rippling River Spot (East Willow Bend)",  "x": 16.5,  "north_bank": true},
		{"id": "r2_river_bridge_s",   "label": "Rippling River Spot (Below Wooden Bridge)", "x": 6.2,   "north_bank": false},
		{"id": "r2_river_west_eddy",  "label": "Rippling River Spot (Misty Eddy)",        "x": -13.5, "north_bank": false},
		{"id": "r2_river_far_west",   "label": "Rippling River Spot (Willow Reach)",      "x": -30.0, "north_bank": false},
	]

	for i in range(candidates.size()):
		var c: Dictionary = candidates[i]
		var rx := float(c["x"])
		var rz := _r2_river_z_at(rx)
		var wxz := Vector2(rx, rz)
		var b_off := -4.3 if bool(c["north_bank"]) else 4.3
		var bxz := Vector2(rx, rz + b_off)

		var spot_root := Node3D.new()
		spot_root.name = str(c["id"])
		spot_root.position = Vector3(wxz.x, -0.50, wxz.y)
		spots_root.add_child(spot_root)

		var ring1 := MeshInstance3D.new()
		var t1 := TorusMesh.new(); t1.inner_radius = 0.28; t1.outer_radius = 0.36; t1.rings = 28; t1.ring_segments = 8
		ring1.mesh = t1
		var m1 := StandardMaterial3D.new()
		m1.albedo_color = Color(0.88, 0.97, 1.0, 0.72)
		m1.emission_enabled = true; m1.emission = Color(0.62, 0.88, 1.0); m1.emission_energy_multiplier = 0.45
		m1.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m1.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring1.material_override = m1
		ring1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot_root.add_child(ring1)

		var ring2 := MeshInstance3D.new()
		ring2.mesh = t1
		ring2.material_override = m1.duplicate()
		ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot_root.add_child(ring2)

		var splash := CPUParticles3D.new()
		splash.amount = 6
		splash.lifetime = 0.85
		splash.preprocess = 0.3
		splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		splash.emission_ring_radius = 0.42
		splash.emission_ring_inner_radius = 0.08
		splash.emission_ring_height = 0.04
		splash.direction = Vector3(0.0, 1.0, 0.0)
		splash.spread = 32.0
		splash.initial_velocity_min = 0.65
		splash.initial_velocity_max = 1.25
		splash.gravity = Vector3(0.0, -3.4, 0.0)
		var sm := SphereMesh.new(); sm.radius = 0.055; sm.height = 0.09
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.92, 0.98, 1.0, 0.85)
		smat.emission_enabled = true; smat.emission = Color(0.75, 0.94, 1.0); smat.emission_energy_multiplier = 0.55
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = smat
		splash.mesh = sm
		splash.position = Vector3(0.0, 0.05, 0.0)
		spot_root.add_child(splash)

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
			"ring1": ring1,
			"ring2": ring2,
			"splash": splash,
			"interactable": inter,
			"active": false,
			"time_left": 0.0,
			"phase_offset": float(i) * 0.43,
		})

	var initial_ids := ["r2_river_east_bend", "r2_river_bridge_s", "r2_river_west_eddy"]
	for sp in _dynamic_fish_spots:
		_set_fish_spot_active(sp, str(sp["id"]) in initial_ids, randf_range(320.0, 580.0))

func _spawn_r2_tall_grass_glades() -> void:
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

	# 11 Lush Riverside Tall-Grass Wildkin Glades (strictly OFF roads, river & harvest patches!)
	var glades: Array = [
		[28.5, -13.5, 9.5, 7.6, 1.3],   # NE Entry Meadow
		[11.5, -26.5, 10.0, 7.5, 2.1],  # North Foraging Glade
		[-9.5, -26.5, 9.8, 7.2, 2.9],   # NW Upland Meadow
		[-28.5, -27.0, 8.8, 6.8, 3.6],  # Far NW Riverside Glade
		[27.5, 9.2,   8.2, 5.2, 4.2],   # East Riverbank Glade
		[15.5, 26.5,  10.2, 7.8, 5.0],  # SE South-Bank Meadow
		[29.5, 31.0,  8.5, 6.8, 5.7],   # Far SE Meadow
		[-4.5, 29.5,  9.5, 7.6, 6.4],   # South Willow Meadow
		[-25.5, 25.5, 10.2, 8.2, 7.2],  # SW Riverway Glade
		[-16.5, 1.8,  7.6, 5.6, 8.0],   # Central West Meadow
		[-32.5, 11.5, 7.8, 7.4, 8.8],   # Far SW Approach Glade
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 49217
	var idx := 0
	var step_x := 1.12
	var step_z := 0.94
	var row_i := 0
	var gz := -40.0
	while gz <= 40.0:
		var x_off := (step_x * 0.5) if (row_i % 2 == 1) else 0.0
		var gx := -40.0 + x_off
		while gx <= 40.0:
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
			if not _is_r2_clear_of_roads(jx, jz, 0.85):
				gx += step_x; continue
			var pt_xz := Vector2(jx, jz)
			if pt_xz.distance_to(Vector2(41.2, 1.8)) < 6.4 or pt_xz.distance_to(Vector2(-41.2, -2.0)) < 6.4 or pt_xz.distance_to(Vector2(-20.2, 15.4)) < 5.6 or pt_xz.distance_to(Vector2(-6.5, -25.0)) < 6.4 or pt_xz.distance_to(Vector2(2.6, 21.8)) < 6.4 or pt_xz.distance_to(Vector2(23.5, -3.8)) < 4.2:
				gx += step_x; continue
			var near_node := false
			for hn in _harvest_nodes.values():
				if Vector2(jx, jz).distance_to(hn["pos_xz"]) < 1.25:
					near_node = true; break
			if near_node:
				gx += step_x; continue

			var gy := _sample_ground_y(jx, jz)
			var roll := rng.randf()
			var chosen_tex: Texture2D = tex_pool[0] if roll < 0.58 else (tex_pool[1] if roll < 0.78 else tex_pool[2])
			var tuft_h := rng.randf_range(0.95, 1.32)

			var sp := Sprite3D.new()
			sp.name = "R2TallGrass_%04d" % idx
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
			sp.modulate = Color(tint_v * 0.96, tint_v, tint_v * 0.94, 1.0)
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

	player.tall_grass_zones.clear()
	for gl in glades:
		var cx := float(gl[0]); var cz := float(gl[1])
		var rx := float(gl[2]) * 0.92; var rz := float(gl[3]) * 0.92
		player.tall_grass_zones.append(Rect2(cx - rx, cz - rz, rx * 2.0, rz * 2.0))

func _spawn_r2_forest_floor_details() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var floor_root := Node3D.new()
	floor_root.name = "ForestFloorDetails"
	add_child(floor_root)

	var landmarks: Array = [
		["res://assets/sprites/prop-wild-hollow-log.png", Vector2(29.5, -10.5),  1.38, false, 0.72],
		["res://assets/sprites/prop-wild-hollow-log.png", Vector2(-19.5, 22.0),  1.35, true,  0.72],
		["res://assets/sprites/prop-wild-stump.png",      Vector2(14.5, -18.5),  1.10, false, 0.50],
		["res://assets/sprites/prop-wild-stump.png",      Vector2(-26.5, 4.5),   1.12, true,  0.50],
		["res://assets/sprites/prop-mossy-stones.png",    Vector2(11.8, 13.8),   1.15, false, 0.55],
		# Positioned cleanly ~3m to the LEFT of R2HalFishRack so zero rock sits beneath the hanging fish!
		["res://assets/sprites/prop-mossy-stones.png",    Vector2(-14.8, -8.6),  1.08, true,  0.55],
		["res://assets/sprites/prop-boulder.png",         Vector2(30.5, -24.5),  1.72, false, 0.78],
		["res://assets/sprites/prop-boulder.png",         Vector2(-30.2, 27.5),  1.68, true,  0.76],
	]
	for li in range(landmarks.size()):
		var lm: Array = landmarks[li]
		var safe_lm := _ensure_r2_off_road(lm[1], 1.45)
		_spawn_r2_prop_sprite(props_root, "R2_Landmark_%02d" % li, str(lm[0]), safe_lm, float(lm[2]), bool(lm[3]), float(lm[4]))

	var rng := RandomNumberGenerator.new()
	rng.seed = 31907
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
	var r2_fish_clear := _ensure_r2_off_road(Vector2(-10.5, -7.2), 1.25)
	var r2_tent_clear := _ensure_r2_off_road(Vector2(-8.1, -10.3), 1.35)
	var r2_garrick_clear := Vector2(-6.5, -25.8)
	_village_flower_spots.clear()
	for i in range(150):
		var rx := rng.randf_range(-40.0, 40.0)
		var rz := rng.randf_range(-40.0, 40.0)
		if _r2_river_dist_at(rx, rz) < 3.7:
			continue
		if Vector2(rx, rz).distance_to(r2_fish_clear) < 2.6 or Vector2(rx, rz).distance_to(r2_tent_clear) < 2.4 or Vector2(rx, rz).distance_to(r2_garrick_clear) < 5.2:
			continue
		var spc := _sample_r2_splat(rx, rz)
		if spc.g > 0.16 or spc.r > 0.16:
			continue
		var entry: Array = decor_pool[rng.randi() % decor_pool.size()]
		var path_s: String = str(entry[0])
		var wh := rng.randf_range(float(entry[1]), float(entry[2]))
		var h_node := _spawn_r2_prop_sprite(floor_root, "R2_Floor_%03d" % i, path_s, Vector2(rx, rz), wh, rng.randf() < 0.5, 0.0, -0.04)
		if h_node != null and ("flower" in path_s):
			_village_flower_spots.append(Vector3(rx, _sample_ground_y(rx, rz), rz))

func _init_r2_ambient_wildlife() -> void:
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
	rng.seed = 77103

	# 1. Butterflies
	var b_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-butterfly-gold-sheet.png")
	if b_tex != null and not _village_flower_spots.is_empty():
		var b_tints: Array[Color] = [
			Color(0.86, 0.96, 1.0, 1.0), Color(1.0, 0.96, 0.86, 1.0),
			Color(0.98, 0.98, 0.92, 1.0), Color(0.92, 1.0, 0.90, 1.0),
		]
		for bi in range(6):
			var home3: Vector3 = _village_flower_spots[rng.randi() % _village_flower_spots.size()]
			var home2 := Vector2(home3.x, home3.z)
			var start_p := Vector3(home2.x, _sample_ground_y(home2.x, home2.y) + 0.95, home2.y)
			var tgt2 := home2 + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.2, 3.2))
			var bsp := Sprite3D.new()
			bsp.name = "R2Butterfly_%d" % bi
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

	# 2. Songbirds
	var bird_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-songbird-robin-sheet.png")
	var tree_ids := _timber_trees.keys()
	if bird_tex != null and not tree_ids.is_empty():
		for si in range(mini(4, tree_ids.size())):
			var tid: String = str(tree_ids[(si * 7 + 1) % tree_ids.size()])
			var ssp := Sprite3D.new()
			ssp.name = "R2Songbird_%d" % si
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

	# 3. Riverbank Frogs sitting along Willowmist River (ribbit & splash-dive when you walk past!)
	var frog_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-river-frog-sheet.png")
	if frog_tex != null:
		var frog_xs: Array[float] = [-26.0, -16.5, -8.0, 8.5, 19.0, 30.5]
		for fi in range(frog_xs.size()):
			var fx: float = frog_xs[fi]
			var rz := _r2_river_z_at(fx)
			var side_sign: float = -1.0 if (fi % 2 == 0) else 1.0
			var bz := rz + side_sign * 4.15
			var wz := rz + side_sign * 1.45
			var bank_pos := Vector3(fx, _sample_ground_y(fx, bz), bz)
			var water_pos := Vector3(fx, -0.52, wz)

			var fsp := Sprite3D.new()
			fsp.name = "R2RiverFrog_%d" % fi
			fsp.texture = frog_tex
			fsp.region_enabled = true
			fsp.region_rect = Rect2(0.0, 0.0, 256.0, 256.0)
			fsp.centered = false
			fsp.pixel_size = 0.44 / 256.0
			fsp.offset = Vector2(-128.0, 0.0)
			fsp.position = bank_pos + Vector3(0.0, -0.02, 0.0)
			fsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			fsp.flip_h = (fi % 2 == 1)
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
				"facing_left": (fi % 2 == 1),
			})

	# 4. Leaping River Fish (uses VillagePathfinder's custom R2 river spline automatically!)
	_fish_jump_timer = 2.4

	# 5. Natural Wandering Riverside Rabbits & Deer (Wilderness-only — Hunting-ready!)
	var r2_rabbits: Array[Vector2] = [
		Vector2(26.5, -12.5),
		Vector2(-12.2, -23.5),
		Vector2(14.5, 25.5),
		Vector2(-26.5, 23.5),
	]
	var r2_deer: Array[Vector2] = [
		Vector2(11.5, -26.5),
		Vector2(-25.5, -26.0),
	]
	# Rare wilderness predators (normally rare in starter routes, placed in Route 2 right now for testing & design review!)
	var r2_bears: Array[Vector2] = [
		Vector2(13.0, -20.5),
	]
	var r2_wolves: Array[Vector2] = [
		Vector2(-8.0, 23.5),
	]
	var r2_boars: Array[Vector2] = [
		Vector2(-19.5, -18.5),
		Vector2(18.0, 22.0),
	]
	_init_route_woodland_fauna(r2_rabbits, r2_deer, r2_bears, r2_wolves, r2_boars)

func _spawn_r2_world_vignettes() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. Lily Pads & Blooming Water Lilies tucked into quiet Willowmist River eddies (clear of bridge & Hal's bobber!)
	var pad_a := GameState.load_crisp_tex("res://assets/sprites/prop-lily-pad-a.png")
	var pad_b := GameState.load_crisp_tex("res://assets/sprites/prop-lily-pad-bloom.png")
	if pad_a != null and pad_b != null:
		var r2_lilies: Array = [
			[-19.5, -2.0, true,  0.88, false],
			[-18.0, -2.1, false, 0.74, true],
			[10.8,  -1.9, true,  0.86, true],
			[12.2,  -1.8, false, 0.72, false],
			[21.4,   1.9, true,  0.90, false],
		]
		for li in range(r2_lilies.size()):
			var ls: Array = r2_lilies[li]
			var lx: float = float(ls[0])
			var lz: float = _r2_river_z_at(lx) + float(ls[1])
			var ltex: Texture2D = pad_b if bool(ls[2]) else pad_a
			var lsp := Sprite3D.new()
			lsp.name = "R2RiverLilyPad_%d" % li
			lsp.texture = ltex
			lsp.pixel_size = float(ls[3]) / maxf(1.0, float(ltex.get_height()))
			lsp.centered = true
			lsp.flip_h = bool(ls[4])
			lsp.rotation_degrees = Vector3(-86.0, float(li * 41), 0.0)
			lsp.position = Vector3(lx, -0.495, lz)
			lsp.shaded = true
			lsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			lsp.alpha_scissor_threshold = 0.40
			lsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			lsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			props_root.add_child(lsp)
			_lily_pad_nodes.append({"node": lsp, "base_y": -0.495, "phase": float(li) * 1.35})

	# 2. Sunning River Turtles basking along Willowmist River's sunny banks (stay calm if sneaking, dive plop if approached fast!)
	var tur_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-river-turtle-sheet.png")
	if tur_tex != null:
		var turtle_specs: Array = [
			{"x": -14.2, "side": -1.0},
			{"x": 12.8,  "side": -1.0},
			{"x": 23.6,  "side": 1.0},
		]
		for ti in range(turtle_specs.size()):
			var tx: float = float(turtle_specs[ti]["x"])
			var side: float = float(turtle_specs[ti]["side"])
			var rz: float = _r2_river_z_at(tx)
			var bank_z: float = rz + side * 4.15
			var bank_y: float = maxf(-0.18, _sample_ground_y(tx, bank_z))
			var water_pos := Vector3(tx + (0.85 if side < 0.0 else -0.85), -0.52, rz + side * 1.15)
			var bank_pos := Vector3(tx, bank_y, bank_z)
			var tsp := Sprite3D.new()
			tsp.name = "RiverTurtle_%d" % ti
			tsp.texture = tur_tex
			tsp.region_enabled = true
			tsp.region_rect = Rect2(0.0, 0.0, 192.0, 160.0)
			tsp.centered = false
			tsp.pixel_size = 0.62 / 160.0
			tsp.offset = Vector2(-96.0, 0.0)
			tsp.position = bank_pos + Vector3(0.0, -0.02, 0.0)
			tsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			tsp.flip_h = (water_pos.x < tx)
			tsp.shaded = true
			tsp.double_sided = true
			tsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			tsp.alpha_scissor_threshold = 0.40
			tsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			tsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			props_root.add_child(tsp)
			_ambient_turtles.append({
				"sprite": tsp,
				"bank_pos": bank_pos,
				"water_pos": water_pos,
				"state": "sunning",
				"timer": 0.0,
				"dive_t": 0.0,
				"phase": float(ti) * 1.8,
			})

var _garrick_woodpile_fx: Node3D = null
var _garrick_woodpile_ring: MeshInstance3D = null
var _garrick_woodpile_click_pulse: float = 0.0
var _garrick_door_marker: Sprite3D = null
var _garrick_door_marker_base_y: float = 0.0

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_sync_garrick_cabin_door_marker):
		GameState.state_changed.disconnect(_sync_garrick_cabin_door_marker)

func _on_resume_from_interior_hook() -> void:
	_sync_garrick_woodpile_quest_prop()
	_sync_garrick_cabin_door_marker()

func _sync_garrick_woodpile_quest_prop() -> void:
	var active := (int(GameState.flags.get("garrick_wc_stage", 0)) == 1)
	if not active:
		if _garrick_woodpile_fx != null and is_instance_valid(_garrick_woodpile_fx):
			_garrick_woodpile_fx.queue_free()
			_garrick_woodpile_fx = null
			_garrick_woodpile_ring = null
		if player != null:
			var kept: Array[Dictionary] = []
			for it in player.interactables:
				if str(it.get("kind", "")) != "garrick_woodpile":
					kept.append(it)
			player.interactables = kept
		return

	# Exact 3D dead-center of the stacked birch firewood tucked under Old Garrick's east lean-to eaves!
	# Cabin is at (-6.5, -25.8), world_h=6.2, tex=733x720, tilted -18 deg X -> centered squarely on the log stack.
	var wp_xz := Vector2(-3.78, -26.15)
	var wy := _sample_ground_y(wp_xz.x, wp_xz.y)
	if _garrick_woodpile_fx == null or not is_instance_valid(_garrick_woodpile_fx):
		_garrick_woodpile_fx = Node3D.new()
		_garrick_woodpile_fx.name = "GarrickWoodpileQuestHighlight"
		_garrick_woodpile_fx.position = Vector3(wp_xz.x, wy + 1.66, wp_xz.y + 0.16)
		add_child(_garrick_woodpile_fx)

		# Pulsing golden RPG quest ring centered squarely in the middle of the stacked birch logs!
		var ring_m := TorusMesh.new()
		ring_m.inner_radius = 0.35
		ring_m.outer_radius = 0.43
		ring_m.rings = 24
		ring_m.ring_segments = 10
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.90, 0.38, 0.92)
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.84, 0.26)
		rmat.emission_energy_multiplier = 2.2
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.render_priority = 4
		ring_m.material = rmat
		_garrick_woodpile_ring = MeshInstance3D.new()
		_garrick_woodpile_ring.mesh = ring_m
		_garrick_woodpile_ring.rotation_degrees = Vector3(72.0, 0.0, 0.0)
		_garrick_woodpile_ring.position = Vector3(0.0, 0.0, 0.04)
		_garrick_woodpile_fx.add_child(_garrick_woodpile_ring)

		# Warm glowing golden quest beacon light illuminating ONLY the stacked birch logs!
		var ql := OmniLight3D.new()
		ql.light_color = Color(1.0, 0.86, 0.36)
		ql.light_energy = 1.9
		ql.omni_range = 3.0
		ql.position = Vector3(0.0, 0.0, 0.42)
		ql.shadow_enabled = false
		_garrick_woodpile_fx.add_child(ql)

		# Rising golden quest sparkles right off the stacked firewood logs!
		var spk := CPUParticles3D.new()
		spk.amount = 14
		spk.lifetime = 1.25
		spk.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		spk.emission_box_extents = Vector3(0.36, 0.38, 0.12)
		spk.direction = Vector3(0.0, 1.0, 0.0)
		spk.spread = 20.0
		spk.initial_velocity_min = 0.36
		spk.initial_velocity_max = 0.78
		spk.gravity = Vector3.ZERO
		var sm := SphereMesh.new(); sm.radius = 0.05; sm.height = 0.10
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(1.0, 0.94, 0.48, 0.95)
		smat.emission_enabled = true
		smat.emission = Color(1.0, 0.88, 0.32)
		smat.emission_energy_multiplier = 2.6
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = smat
		spk.mesh = sm
		spk.position = Vector3(0.0, 0.0, 0.12)
		_garrick_woodpile_fx.add_child(spk)

	if player != null:
		var exists := false
		for it in player.interactables:
			if str(it.get("kind", "")) == "garrick_woodpile":
				exists = true
				break
		if not exists:
			player.interactables.append({
				"kind": "garrick_woodpile",
				"is_quest_objective": true,
				"fx_world_pos": Vector3(wp_xz.x, wy + 1.66, wp_xz.y + 0.16),
				"fx_upright": true,
				"label": "Gather Seasoned Birch Logs (Quest)",
				"pos_xz": wp_xz,
				"pos_y": wy + 0.85,
				"walk_xz": Vector2(-3.15, -24.70),
				"ring_xz": wp_xz,
				"click_radius": 1.35,
			})

func _on_quest_objective_clicked_hook(target: Dictionary) -> void:
	if str(target.get("kind", "")) == "garrick_woodpile":
		_garrick_woodpile_click_pulse = 1.0

func _sync_garrick_cabin_door_marker() -> void:
	if not is_inside_tree():
		return
	var mk := GameState.get_garrick_quest_marker()
	if mk.is_empty():
		if _garrick_door_marker != null and is_instance_valid(_garrick_door_marker):
			_garrick_door_marker.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		return
	if _garrick_door_marker == null or not is_instance_valid(_garrick_door_marker):
		var door_xz := Vector2(-7.84, -24.31)
		var gy := _sample_ground_y(door_xz.x, door_xz.y)
		_garrick_door_marker = Sprite3D.new()
		_garrick_door_marker.name = "GarrickCabinDoorQuestMarker"
		_garrick_door_marker.centered = true
		_garrick_door_marker.pixel_size = 0.0125
		_garrick_door_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_garrick_door_marker.shaded = false
		_garrick_door_marker.no_depth_test = false
		_garrick_door_marker.render_priority = 6
		_garrick_door_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_garrick_door_marker_base_y = gy + 3.92
		_garrick_door_marker.position = Vector3(door_xz.x, _garrick_door_marker_base_y, door_xz.y + 0.18)
		add_child(_garrick_door_marker)
	_garrick_door_marker.texture = tex
	_garrick_door_marker.visible = true

func _process(delta: float) -> void:
	super._process(delta)
	var t := Time.get_ticks_msec() * 0.001
	if _garrick_woodpile_ring != null and is_instance_valid(_garrick_woodpile_ring):
		if _garrick_woodpile_click_pulse > 0.0:
			_garrick_woodpile_click_pulse = maxf(0.0, _garrick_woodpile_click_pulse - delta * 2.4)
		var locked_on := (player != null and str(player._pending_interact.get("kind", "")) == "garrick_woodpile")
		var pop_bonus := sin(_garrick_woodpile_click_pulse * PI) * 0.42
		var pulse_spd := 6.8 if locked_on else 3.8
		var s := 0.94 + 0.10 * sin(t * pulse_spd) + pop_bonus
		_garrick_woodpile_ring.scale = Vector3(s, 1.0, s)
		_garrick_woodpile_ring.position.y = 0.04 * sin(t * pulse_spd)
		var tm := _garrick_woodpile_ring.mesh as TorusMesh
		if tm != null and tm.material is StandardMaterial3D:
			var rmat := tm.material as StandardMaterial3D
			var target_e := (4.8 if _garrick_woodpile_click_pulse > 0.05 else (3.3 if locked_on else 2.2))
			rmat.emission_energy_multiplier = lerpf(rmat.emission_energy_multiplier, target_e, clampf(delta * 14.0, 0.0, 1.0))
	if _garrick_door_marker != null and is_instance_valid(_garrick_door_marker) and _garrick_door_marker.visible:
		_garrick_door_marker.position.y = _garrick_door_marker_base_y + sin(t * 3.4) * 0.12
