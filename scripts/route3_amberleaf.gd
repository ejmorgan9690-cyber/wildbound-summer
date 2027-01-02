extends "res://scripts/sunmeadow_gameplay.gd"

# Route 3: Amberleaf Foothills — Sunlit Rocky Forestry Foothills East of Sunmeadow Village
# Features:
#  - 96m x 96m rolling sunlit foothill terrain with main East-West timber road, North Quarry Spur & South Meadow Loop
#  - Dense Lv.1 Meadow Birches (~34) + sparse Lv.15 Oaks (4) & Lv.30 Highland Pines (4)
#  - North Foothill Quarry Mining Pocket (8 off-road & 100% camera-visible Copper, Tin, Iron & rare Silver veins)
#  - Woodcutter's Rest Camp (6.0, -3.5) with Forester Leo, permanent cooking campfire & working East-facing bench
#  - Off-road & 100% camera-visible Foraging Glades (Sunapple & Blossom Peach trees, Berries, Mushrooms, Silvermint, Lavender)
#  - Abundant off-road Wildkin Tall-Grass Glades (Lv. 2-5 Gale, Normal, Verdant & rare Aether Wildkin)
#  - Hybrid Option 4 West/East Side-Angled Gatehouse Archways + Layered Mossy Cliff Ridges (Quest-Gate-Ready!)

const R3_WORLD_MIN := Vector2(-48.0, -48.0)
const R3_WORLD_SIZE := Vector2(96.0, 96.0)
const R3_SPLAT_PATH := "res://assets/textures/route3_splat.png"
# Continuous river flowing East out of Sunmeadow Village (z=11.9 -> Route 3 z=14.6), entering Route 3's SW corner
# and curving gracefully South off-screen clear of all trails!
const R3_RIVER_POINTS: Array[Vector2] = [
	Vector2(-84.0, 14.6),
	Vector2(-62.0, 14.6),
	Vector2(-46.0, 14.6),
	Vector2(-37.0, 15.6),
	Vector2(-30.0, 19.8),
	Vector2(-26.0, 27.5),
	Vector2(-24.2, 38.5),
	Vector2(-23.5, 54.0),
	Vector2(-23.0, 82.0),
]

var _r3_splat_img: Image = null
var _r3_splat_w: int = 1
var _r3_splat_h: int = 1
var _vespera_door_marker: Sprite3D = null
var _vespera_door_marker_base_y: float = 0.0

func _is_sunmeadow_village() -> bool:
	return false

func _get_zone_id() -> String:
	return "route3_amberleaf_foothills"

func _get_zone_title() -> String:
	return "Amberleaf Foothills"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(-37.6, 0.0, 1.8)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _get_minimap_config() -> Dictionary:
	return {
		"world_min": R3_WORLD_MIN,
		"world_size": R3_WORLD_SIZE,
		"splat_path": R3_SPLAT_PATH,
		"water_kind": "none",
		"river_points": R3_RIVER_POINTS,
		"has_bridges": false,
		"has_fountain": false,
		"has_doors": false,
		"is_forest": true,
		"gate_markers": [
			{"pos": Vector2(-41.2, 1.8), "label": "West: Sunmeadow Village"},
			{"pos": Vector2(41.2, -1.5), "label": "East: Embercrest Outpost"},
		],
		"neighbors": [
			{
				"side": "west", "seam": -43.2,
				"splat_path": "res://assets/textures/sunmeadow_splat.png",
				"world_min": Vector2(-48.0, -42.0), "world_size": Vector2(96.0, 80.0),
				"offset": Vector2(-87.4, 2.70), "is_forest": false,
				"river_points": [Vector2(-46.0, 14.6), Vector2(-62.0, 14.6), Vector2(-76.0, 13.1)],
				"buildings": [
					{"pos": Vector2(-52.4, -4.1),  "half": Vector2(3.2, 2.4), "col": Color(0.68, 0.33, 0.22, 1.0)},
					{"pos": Vector2(-53.4, 7.9),   "half": Vector2(3.3, 2.5), "col": Color(0.78, 0.48, 0.24, 1.0)},
					{"pos": Vector2(-60.8, -12.7), "half": Vector2(3.2, 2.4), "col": Color(0.68, 0.33, 0.22, 1.0)},
				],
			},
		],
	}

func _is_pos_near_water(pos: Vector3) -> bool:
	# Check distance to the SW Amberleaf Foothills river curve!
	var p := Vector2(pos.x, pos.z)
	var min_d := 999.0
	for i in range(R3_RIVER_POINTS.size() - 1):
		var a: Vector2 = R3_RIVER_POINTS[i]
		var b: Vector2 = R3_RIVER_POINTS[i + 1]
		var ab := b - a
		var denom := maxf(0.001, ab.length_squared())
		var t := clampf((p - a).dot(ab) / denom, 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < min_d:
			min_d = d
	return min_d <= 13.5

func _get_wild_encounter_table(near_water: bool = false) -> Array[Dictionary]:
	# Route 3: Amberleaf Foothills — Sunlit foothill commons (+ Ringkit, Buzznib, Sootpip) + Rare Pyrofox (4/600 = 1/150) + Secret Ultra-Rare Pebblite (2/600 = 1/300)!
	# Total weight = 600. No Morphkin here (Morphkin is Route 1 Whispering Timberland exclusive!).
	if near_water:
		return [
			{"id": "puddletad",  "w": 108},
			{"id": "dewsnail",   "w": 78},
			{"id": "peepchick",  "w": 72},
			{"id": "pipmouse",   "w": 60},
			{"id": "twigsprout", "w": 54},
			{"id": "ringkit",    "w": 54},
			{"id": "buzznib",    "w": 54},
			{"id": "sootpip",    "w": 54},
			{"id": "cottontuft", "w": 36},
			{"id": "fluffseed",  "w": 24},
			{"id": "pebblite",   "w": 2},
			{"id": "pyrofox",    "w": 4},
		]
	return [
		{"id": "peepchick",  "w": 102},
		{"id": "pipmouse",   "w": 90},
		{"id": "twigsprout", "w": 78},
		{"id": "cottontuft", "w": 66},
		{"id": "ringkit",    "w": 66},
		{"id": "buzznib",    "w": 66},
		{"id": "sootpip",    "w": 66},
		{"id": "fluffseed",  "w": 48},
		{"id": "puddletad",  "w": 6},
		{"id": "dewsnail",   "w": 6},
		{"id": "pebblite",   "w": 2},
		{"id": "pyrofox",    "w": 4},
	]

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	# Walk West down the open West Woodland Trail -> Return smoothly to Sunmeadow Village!
	if player.global_position.x <= -39.8 and absf(player.global_position.z - 1.8) <= 4.2:
		if not _check_zone_gate_by_target("sunmeadow_village", Vector3(-38.2, player.global_position.y, player.global_position.z)):
			return
		_transition_to_zone("sunmeadow_village", Vector3(39.5, 0.0, -0.90), "west")

func _load_r3_splat() -> void:
	if _r3_splat_img != null:
		return
	var abs_p := ProjectSettings.globalize_path(R3_SPLAT_PATH)
	if FileAccess.file_exists(abs_p):
		_r3_splat_img = Image.load_from_file(abs_p)
		if _r3_splat_img != null:
			_r3_splat_w = maxi(1, _r3_splat_img.get_width())
			_r3_splat_h = maxi(1, _r3_splat_img.get_height())

func _sample_r3_splat(wx: float, wz: float) -> Color:
	if _r3_splat_img == null:
		return Color(0, 0, 0, 1)
	var sx := clampi(int((wx - R3_WORLD_MIN.x) / R3_WORLD_SIZE.x * float(_r3_splat_w)), 0, _r3_splat_w - 1)
	var sy := clampi(int((wz - R3_WORLD_MIN.y) / R3_WORLD_SIZE.y * float(_r3_splat_h)), 0, _r3_splat_h - 1)
	return _r3_splat_img.get_pixel(sx, sy)

func _r3_river_dist_at(wx: float, wz: float) -> float:
	var p := Vector2(wx, wz)
	var best_d := 9999.0
	for i in range(R3_RIVER_POINTS.size() - 1):
		var a: Vector2 = R3_RIVER_POINTS[i]
		var b: Vector2 = R3_RIVER_POINTS[i + 1]
		var ab := b - a
		var len_sq := ab.length_squared()
		var t := clampf((p - a).dot(ab) / maxf(0.001, len_sq), 0.0, 1.0)
		var proj := a + ab * t
		best_d = minf(best_d, p.distance_to(proj))
	return best_d

func _is_r3_clear_of_roads(wx: float, wz: float, margin: float = 1.25) -> bool:
	if _r3_river_dist_at(wx, wz) < (3.9 + margin):
		return false
	var c0 := _sample_r3_splat(wx, wz)
	if c0.g > 0.14 or c0.r > 0.14:
		return false
	if margin > 0.1:
		for ang_i in range(8):
			var a := float(ang_i) * (TAU / 8.0)
			var c1 := _sample_r3_splat(wx + cos(a) * margin, wz + sin(a) * margin)
			if c1.g > 0.14 or c1.r > 0.14:
				return false
	return true

func _ensure_r3_off_road(pos_xz: Vector2, margin: float = 1.45) -> Vector2:
	if _is_r3_clear_of_roads(pos_xz.x, pos_xz.y, margin):
		return pos_xz
	var radii: Array[float] = [1.0, 1.9, 2.9, 4.0, 5.2, 6.4]
	for r_step in radii:
		for ang_i in range(12):
			var a := float(ang_i) * (TAU / 12.0)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -39.5 or cand.x > 39.5 or cand.y < -39.5 or cand.y > 39.5:
				continue
			if _is_r3_clear_of_roads(cand.x, cand.y, margin):
				return cand
	return pos_xz

func _ensure_r3_clear_and_visible(pos_xz: Vector2, margin: float = 1.35, is_tree_node: bool = false) -> Vector2:
	if _is_r3_clear_of_roads(pos_xz.x, pos_xz.y, margin) and not _is_visually_occluded_by_tall_prop(pos_xz, is_tree_node):
		return pos_xz
	var angles: Array[float] = [90.0, 60.0, 120.0, 30.0, 150.0, 0.0, 180.0, -35.0, -145.0, -90.0]
	var radii: Array[float] = [1.0, 1.9, 2.9, 4.0, 5.2, 6.4]
	for r_step in radii:
		for deg in angles:
			var a := deg_to_rad(deg)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -39.0 or cand.x > 39.0 or cand.y < -39.0 or cand.y > 39.0:
				continue
			if _is_r3_clear_of_roads(cand.x, cand.y, margin) and not _is_visually_occluded_by_tall_prop(cand, is_tree_node):
				return cand
	return _ensure_r3_off_road(pos_xz, margin)

func _sample_ground_y(x: float, z: float) -> float:
	# Gentle sunlit foothills climbing toward the North Quarry Ridge & eastern flanks!
	var edge_x := smoothstep(24.0, 46.0, absf(x))
	var edge_z := smoothstep(24.0, 46.0, absf(z))
	var north_hill := smoothstep(-6.0, -34.0, z) * smoothstep(-10.0, 26.0, x) * 1.45
	var roll := 0.30 * sin(x * 0.085 - 0.3) * cos(z * 0.08 + 0.5) + 0.24 * cos(x * 0.055 + z * 0.065)
	var h := roll * 0.50 + (edge_x * 1.10 + edge_z * 1.15) * (0.76 + 0.24 * sin(x * 0.12 + z * 0.13)) + north_hill

	# Soft rolling grassy foothills framing the East frontier trail, while keeping West village vista gently graded for Sunmeadow's cottages!
	if x > 40.0:
		var hill_t := smoothstep(40.0, 58.0, absf(x))
		var road_saddle := smoothstep(2.4, 8.8, absf(z + 1.5))
		h += hill_t * 2.65 * road_saddle * (0.86 + 0.18 * sin(x * 0.08 - z * 0.09))
	elif x < -42.0:
		var village_yard := smoothstep(-42.0, -50.0, x) * smoothstep(20.0, 12.0, absf(z - 0.5))
		h = lerpf(h, 0.14, village_yard)

	# Gently level roads & Woodcutter's Rest Clearing so paths feel crisp & natural!
	var sp := _sample_r3_splat(x, z)
	var road_t := clampf((sp.g + sp.r) * 1.25, 0.0, 1.0)
	h = lerpf(h, clampf(h * 0.40, 0.0, 0.58), road_t)
	h = maxf(0.0, h)

	# Smoothly bank & carve Route 3's SW river bend feeding directly in from Sunmeadow Village's East river!
	var rdist := _r3_river_dist_at(x, z)
	if rdist < 6.4:
		var bank_t := smoothstep(6.4, 3.6, rdist)
		h = lerpf(h, 0.04, bank_t)
	if rdist < 3.55:
		var bed_t := smoothstep(3.55, 2.05, rdist)
		h = lerpf(h, -1.35, bed_t)
	return h

# ==============================================================================
# 1. PROCEDURAL 3D ROLLING FOOTHILLS TERRAIN + SW SUNMEADOW RIVER BEND
# ==============================================================================
func _build_zone_geometry() -> void:
	_load_r3_splat()
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new()
		vp.name = "VillageProps"
		add_child(vp)

	_build_r3_terrain_mesh()
	_build_r3_sw_river()

func _build_r3_terrain_mesh() -> void:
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

			var n00 := _r3_grid_normal(heights, SUBDIV, ix, iz, step_x, step_z)
			var n10 := _r3_grid_normal(heights, SUBDIV, ix + 1, iz, step_x, step_z)
			var n01 := _r3_grid_normal(heights, SUBDIV, ix, iz + 1, step_x, step_z)
			var n11 := _r3_grid_normal(heights, SUBDIV, ix + 1, iz + 1, step_x, step_z)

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
	mat.set_shader_parameter("splat_map", GameState.load_tex(R3_SPLAT_PATH))
	mat.set_shader_parameter("tex_grass", GameState.load_tex("res://assets/textures/tex-meadow-grass.jpg"))
	mat.set_shader_parameter("tex_cobble", GameState.load_tex("res://assets/textures/tex-cobble.jpg"))
	mat.set_shader_parameter("tex_dirt", GameState.load_tex("res://assets/textures/tex-trodden-earth.jpg"))
	mat.set_shader_parameter("tex_bank", GameState.load_tex("res://assets/textures/tex-forest-moss.jpg"))
	mat.set_shader_parameter("world_min", R3_WORLD_MIN)
	mat.set_shader_parameter("world_size", R3_WORLD_SIZE)
	var sm_sp := GameState.load_tex("res://assets/textures/sunmeadow_splat.png")
	if sm_sp != null:
		mat.set_shader_parameter("neighbor_splat_map", sm_sp)
		mat.set_shader_parameter("neighbor_side", 2)
		mat.set_shader_parameter("neighbor_world_min", Vector2(-48.0, -42.0))
		mat.set_shader_parameter("neighbor_world_size", Vector2(96.0, 80.0))
		mat.set_shader_parameter("neighbor_offset", Vector2(-87.4, 2.70))
		mat.set_shader_parameter("neighbor_seam", -43.2)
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

func _r3_grid_normal(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, sx: float, sz: float) -> Vector3:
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

func _build_r3_sw_river() -> void:
	# Smooth Catmull-Rom ribbon following R3_RIVER_POINTS using the exact storybook river shader as Sunmeadow & Route 2!
	var sampled: Array[Vector2] = []
	var n := R3_RIVER_POINTS.size()
	const STEPS_PER_SEG := 16
	for i in range(n - 1):
		var p0: Vector2 = R3_RIVER_POINTS[maxi(0, i - 1)]
		var p1: Vector2 = R3_RIVER_POINTS[i]
		var p2: Vector2 = R3_RIVER_POINTS[i + 1]
		var p3: Vector2 = R3_RIVER_POINTS[mini(n - 1, i + 2)]
		for si in range(STEPS_PER_SEG):
			var t := float(si) / float(STEPS_PER_SEG)
			var t2 := t * t
			var t3 := t2 * t
			var pt := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			sampled.append(pt)
	sampled.append(R3_RIVER_POINTS[n - 1])

	const HALF_W := 3.75
	var left_pts: Array[Vector3] = []
	var right_pts: Array[Vector3] = []
	var u_vals: Array[float] = []
	var u_accum := 0.0
	for i in range(sampled.size()):
		var cur: Vector2 = sampled[i]
		if i > 0:
			u_accum += cur.distance_to(sampled[i - 1]) * 0.12
		var prev_p: Vector2 = sampled[maxi(0, i - 1)]
		var next_p: Vector2 = sampled[mini(sampled.size() - 1, i + 1)]
		var tang := (next_p - prev_p).normalized()
		var nrm := Vector2(-tang.y, tang.x)
		var lp := cur - nrm * HALF_W
		var rp := cur + nrm * HALF_W
		left_pts.append(Vector3(lp.x, -0.52, lp.y))
		right_pts.append(Vector3(rp.x, -0.52, rp.y))
		u_vals.append(u_accum)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(sampled.size() - 1):
		var l0: Vector3 = left_pts[i]; var r0: Vector3 = right_pts[i]
		var l1: Vector3 = left_pts[i + 1]; var r1: Vector3 = right_pts[i + 1]
		var u0: float = u_vals[i]; var u1: float = u_vals[i + 1]
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(l0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(l1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(r1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(l0)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(r1)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(r0)

	var river_mi := MeshInstance3D.new()
	river_mi.name = "AmberleafSWRiver"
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

	# Keep players out of the SW river bend with clean invisible riverbank colliders
	var rcol := StaticBody3D.new()
	rcol.name = "AmberleafSWRiverCollider"
	rcol.collision_layer = 2
	rcol.collision_mask = 0
	for i in range(0, sampled.size(), 4):
		var pt: Vector2 = sampled[i]
		if pt.x < -46.0 or pt.y > 46.0:
			continue
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 3.25
		cyl.height = 5.0
		cs.shape = cyl
		cs.position = Vector3(pt.x, 1.5, pt.y)
		rcol.add_child(cs)
	add_child(rcol)

# ==============================================================================
# 2. PATHFINDER & ZONE CONTENT POPULATION
# ==============================================================================
func _build_zone_pathfinder() -> void:
	_tighten_all_building_colliders()
	_tighten_all_large_prop_colliders()
	if player != null:
		player.world_bounds_min = Vector2(-42.5, -42.5)
		player.world_bounds_max = Vector2(40.5, 42.5)
	pathfinder.build_from_route_config(self, {
		"world_min": R3_WORLD_MIN,
		"world_size": R3_WORLD_SIZE,
		"walk_min": Vector2(-42.5, -42.5),
		"walk_max": Vector2(40.5, 42.5),
		"splat_path": R3_SPLAT_PATH,
		"water_kind": "none",
		"obstacle_groups": ["VillageProps"],
		"clear_circles": [
			{"pos": Vector2(-41.2, 1.8), "r": 2.4},
			{"pos": Vector2(-37.6, 1.8), "r": 2.2},
			{"pos": Vector2(40.0, -1.5), "r": 2.2},
			{"pos": Vector2(6.0, -3.5),  "r": 2.4},
			{"pos": Vector2(5.2, -6.2),  "r": 1.3},
		],
	})
	# Mark Route 3's SW Sunmeadow river bend unwalkable in A* pathfinder so smart pathing routes neatly around the riverbank!
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		for i in range(R3_RIVER_POINTS.size() - 1):
			var a: Vector2 = R3_RIVER_POINTS[i]
			var b: Vector2 = R3_RIVER_POINTS[i + 1]
			var seg_len := a.distance_to(b)
			var steps := maxi(1, int(ceil(seg_len / 2.2)))
			for si in range(steps + 1):
				var pt := a.lerp(b, float(si) / float(steps))
				if pt.x >= -44.0 and pt.x <= 44.0 and pt.y >= -44.0 and pt.y <= 44.0:
					pathfinder.mark_dynamic_circle(pt, 3.5)
		for cf in _campfires.values():
			pathfinder.mark_dynamic_circle(cf.get("pos_xz", Vector2.ZERO), 0.92)

func _populate_zone_content() -> void:
	_spawn_r3_landmarks_and_gates()
	_spawn_r3_forester_npc()
	# Spawn Timber Trees FIRST so every Harvest Plant & Ore Vein checks real tree canopies for 100% visibility!
	_spawn_r3_timber_forest()
	_spawn_r3_harvest_nodes()
	_spawn_r3_mining_pocket()
	_spawn_r3_tall_grass_glades()
	_spawn_r3_forest_floor_details()
	_init_r3_ambient_wildlife()
	_cache_occluders_and_lamps()
	_build_zone_pathfinder()

func _spawn_r3_prop_sprite(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, col_radius: float = 0.0, y_bias: float = -0.05) -> Node3D:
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

func _spawn_r3_trail_lantern(parent: Node3D, node_name: String, pos_xz: Vector2, flip_h: bool = false, facing_dir: String = "") -> void:
	_spawn_hd_trail_lantern(parent, node_name, pos_xz, flip_h, facing_dir)

func _spawn_r3_landmarks_and_gates() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. OPTION 1: Open Rolling Hills & Natural Woodland Pass on West (keeping mirrored Sunmeadow cottage yards 100% open!)
	var west_gate_xz := Vector2(-41.2, 1.8)
	var r3_cottage_excl: Array = [
		Vector3(-52.4, -4.1, 7.8),
		Vector3(-53.4, 7.9, 8.2),
		Vector3(-60.8, -12.7, 7.4),
		Vector3(-42.0, 14.6, 6.2),
		Vector3(-36.0, 16.2, 6.2),
	]
	_spawn_woodland_pass_border(props_root, "R3WestWoodlandPass", west_gate_xz, true, 40.0, 39.0, 4.6, 14.6, Callable(), r3_cottage_excl)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r3_west_gate_arch",
		"label": "Follow West Trail -> Sunmeadow Village",
		"pos_xz": west_gate_xz,
		"walk_xz": Vector2(-39.6, 1.8),
		"ring_xz": west_gate_xz,
		"click_radius": 3.5,
		"target_zone": "sunmeadow_village",
		"spawn_pos": Vector3(39.5, 0.0, -0.90),
		"facing": "west",
	})
	var west_sign_xz := Vector2(-36.8, -1.6)
	_spawn_r3_prop_sprite(props_root, "R3WestSignpost", "res://assets/sprites/prop-signpost.png", west_sign_xz, 2.05, true, 0.35)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r3_west_gate_sign",
		"label": "Travel West -> Sunmeadow Village",
		"pos_xz": west_sign_xz,
		"walk_xz": Vector2(-36.8, 0.6),
		"ring_xz": west_sign_xz,
		"click_radius": 2.0,
		"target_zone": "sunmeadow_village",
		"spawn_pos": Vector3(39.5, 0.0, -0.90),
		"facing": "west",
	})
	_spawn_r3_trail_lantern(props_root, "R3Lamp_West", _snap_to_road_edge(Vector2(-36.0, 3.8), Vector2(0.0, 1.0), 0.35, _r3_splat_img, R3_WORLD_MIN, R3_WORLD_SIZE), false, "north")

	# 2. OPTION 1: Open Rolling Hills & Natural Woodland Pass on East (toward future Embercrest Outpost!)
	var east_gate_xz := Vector2(41.2, -1.5)
	_spawn_woodland_pass_border(props_root, "R3EastWoodlandPass", east_gate_xz, false, 38.0, 41.0, 4.6)
	var east_sign_xz := Vector2(36.6, -4.8)
	_spawn_r3_prop_sprite(props_root, "R3EastSignpost", "res://assets/sprites/prop-signpost.png", east_sign_xz, 2.05, false, 0.35)
	for g_pair in [
		["r3_east_frontier_arch", east_gate_xz, Vector2(39.4, -1.5), 3.5],
		["r3_east_frontier_sign", east_sign_xz, Vector2(36.6, -2.4), 2.0],
	]:
		player.interactables.append({
			"kind": "zone_gate",
			"id": str(g_pair[0]),
			"label": "Eastern Trailhead -> Embercrest Outpost",
			"pos_xz": g_pair[1],
			"walk_xz": g_pair[2],
			"ring_xz": g_pair[1],
			"click_radius": float(g_pair[3]),
			"preview_only": true,
			"preview_title": "Eastern Trailhead • Embercrest Outpost",
			"preview_lines": [
				"EAST: Embercrest Outpost & Sunstone Ridge (Outer Frontier — finish your Sunmeadow Valley business before venturing beyond!)",
				"WEST: Sunmeadow Village  •  NORTH: Foothill Mining Pocket  •  SOUTH: Sunlit Meadow Loop",
			],
		})
	_spawn_r3_trail_lantern(props_root, "R3Lamp_East", _snap_to_road_edge(Vector2(33.4, -3.5), Vector2(0.0, -1.0), 0.35, _r3_splat_img, R3_WORLD_MIN, R3_WORLD_SIZE), false, "south")

	# 3. Foothill Trail Lanterns (auto-snapped onto pure grass beside the dirt roads!)
	_spawn_r3_trail_lantern(props_root, "R3Lamp_Camp", _snap_to_road_edge(Vector2(10.2, -6.2), Vector2(0.0, -1.0), 0.15, _r3_splat_img, R3_WORLD_MIN, R3_WORLD_SIZE), false, "south")
	_spawn_r3_trail_lantern(props_root, "R3Lamp_Quarry", _snap_to_road_edge(Vector2(-2.5, -14.8), Vector2(-1.0, 0.0), 0.40, _r3_splat_img, R3_WORLD_MIN, R3_WORLD_SIZE), false)

	# 4. Weathered Roadside Wooden Horse Wagon parked cleanly in the OPEN off Route 3's West-Center foothill trail (zero trees blocking it!)
	var r3_wagon_xz := _snap_to_road_edge(Vector2(-21.2, 2.5), Vector2(0.0, 1.0), 1.35, _r3_splat_img, R3_WORLD_MIN, R3_WORLD_SIZE)
	_spawn_roadside_wagon(
		props_root,
		"R3RoadsideWagon",
		r3_wagon_xz,
		2.68,
		true,
		"r3_roadside_wagon",
		"Foothill Timber Wagon",
		[
			"A sturdy weathered supply wagon resting off the Amberleaf trail, its iron-rimmed wheels dusted with foothill clay.",
			"There's open space in the wooden cargo bed behind a couple of lashed crates and a folded canvas tarp.",
		]
	)

	# 5. Apothecary Vespera's Woodland Alchemy Cabin at the end of Route 3's NE Foothill Spur (Enterable Interior!)
	_spawn_woodland_shack(
		props_root,
		"R3NorthWoodlandCabin",
		"res://assets/sprites/prop-woodland-shack-c.png",
		Vector2(24.5, -24.2),
		6.35,
		false,
		"",
		"",
		[],
		Vector2(0.28, 0.10),
		Vector2(0.60, 0.68)
	)
	# Exact front porch doorway center on prop-woodland-shack-c.png (door sits left at u=0.285!)
	var v_door_xz := Vector2(23.14, -24.05)
	var v_door_gy := _sample_ground_y(v_door_xz.x, v_door_xz.y)
	player.interactables.append({
		"kind": "door",
		"label": "Enter Apothecary Vespera's Cabin",
		"pos_xz": v_door_xz,
		"pos_y": v_door_gy,
		"walk_xz": Vector2(23.14, -21.75),
		"ring_xz": v_door_xz,
		"click_radius": 2.15,
		"door_data": {
			"id": "alchemist_cabin",
			"name": "Apothecary Vespera's Cabin",
			"door_y": 1.45,
			"door_w": 1.35,
			"door_h": 2.10,
			"exit_xz": Vector2(23.14, -21.35),
		},
	})
	# Subtle overhead quest badge cleanly above Vespera's left porch door (syncs live when Alchemy unlocks!)
	var vmk := Sprite3D.new()
	vmk.name = "VesperaCabinDoorMarker"
	vmk.centered = true
	vmk.pixel_size = 0.0115
	vmk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vmk.shaded = false
	vmk.render_priority = 6
	vmk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vespera_door_marker_base_y = v_door_gy + 3.45
	vmk.position = Vector3(v_door_xz.x, _vespera_door_marker_base_y, v_door_xz.y + 0.25)
	props_root.add_child(vmk)
	_vespera_door_marker = vmk
	_sync_vespera_cabin_door_marker()
	if not GameState.state_changed.is_connected(_sync_vespera_cabin_door_marker):
		GameState.state_changed.connect(_sync_vespera_cabin_door_marker)

	# 6. Abandoned Broken Wooden Cart cleanly visible in the OPEN grass off the southern meadow trail (zero trees blocking it!)
	var r3_cart_xz := _snap_to_road_edge(Vector2(-8.8, 19.2), Vector2(0.0, 1.0), 1.35, _r3_splat_img, R3_WORLD_MIN, R3_WORLD_SIZE)
	_spawn_scenery_landmark(
		props_root, "R3BrokenCart", "res://assets/sprites/prop-broken-cart.png", r3_cart_xz, 2.25, false, 1.25, -0.08,
		"r3_broken_cart", "Foothill Wrecked Cart",
		[
			"A broken wooden supply handcart half-reclaimed by ivy and moss along the southern wildflower ridge.",
		]
	)

func _spawn_r3_forester_npc() -> void:
	var npc_root := Node3D.new()
	npc_root.name = "VillageNPCs"
	add_child(npc_root)

	var nd := {
		"id": "forester_leo",
		"name": "Forester Leo",
		"sprite": "res://assets/sprites/npc_hd2d/npc-apprentice-leo.png",
		"portrait": "res://assets/sprites/npc_hd2d/npc-apprentice-leo.png",
		"pos_xz": Vector2(4.8, -1.2),
		"height": 2.22,
		"lines": [
			"Welcome to Amberleaf Foothills, %s! Carpenter Rowan sends me out here every week to haul birch timber and scout the northern mineral ridge." % GameState.player_name,
			"If you brought your Pickaxe, check the rocky hillside woods north of the trail — there are good starter Copper and Tin veins tucked up among the outcrops!",
			"And the southern meadow loop is bursting with wild berries, silvermint, and feisty Wildkin up to Level 5. You can light your own campfire right out here whenever you want to cook!",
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

	# Emberkeeper Torin — Kindling Master seated comfortably in his camp chair beside a crackling woodland campfire,
	# backed by his cozy weathered canvas tent & tidy firewood rick!
	var torin_xz := Vector2(10.2, 6.8)
	var torin_fire_xz := Vector2(12.0, 7.5)
	_spawn_campfire_instance("r3_torin_campfire", torin_fire_xz, "oak_logs", true)
	var r3_props := get_node_or_null("VillageProps")
	var tent_parent: Node3D = r3_props if r3_props != null else npc_root
	var torin_tent_xz := Vector2(7.8, 3.6)
	var torin_tent_h := _spawn_r3_prop_sprite(tent_parent, "R3_TorinCampTent", "res://assets/sprites/prop-camp-tent-a.png", torin_tent_xz, 3.35, false, 1.38, -0.08)
	if torin_tent_h != null:
		var t_ao := MeshInstance3D.new()
		var t_pm := PlaneMesh.new()
		t_pm.size = Vector2(3.82, 2.35)
		t_ao.mesh = t_pm
		var t_smat := StandardMaterial3D.new()
		t_smat.albedo_color = Color(0.05, 0.04, 0.02, 0.42)
		t_smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		t_smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t_smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t_smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		t_smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		t_ao.material_override = t_smat
		t_ao.position = Vector3(0.0, 0.025, 0.12)
		t_ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		torin_tent_h.add_child(t_ao)
	_spawn_r3_prop_sprite(tent_parent, "R3_TorinFirewoodRick", "res://assets/sprites/prop-woodpile.png", Vector2(10.5, 4.0), 1.38, true, 0.65, -0.08)
	var torin_nd := {
		"id": "emberkeeper_torin",
		"name": "Emberkeeper Torin",
		"sprite": "res://assets/sprites/npc_hd2d/npc-emberkeeper-torin-sit.png",
		"portrait": "res://assets/sprites/npc_hd2d/npc-emberkeeper-torin-sit.png",
		"pos_xz": torin_xz,
		"height": 2.02,
		"lines": [
			"Pull up a patch of grass by the coals, %s! A good fire turns any lonely trail into a home." % GameState.player_name,
		],
	}
	var tholder := Node3D.new()
	tholder.name = "emberkeeper_torin"
	tholder.position = Vector3(torin_xz.x, _sample_ground_y(torin_xz.x, torin_xz.y), torin_xz.y)
	npc_root.add_child(tholder)
	var tsp := Sprite3D.new()
	var ttex := GameState.load_crisp_tex(str(torin_nd["sprite"]))
	if ttex != null:
		tsp.texture = ttex
		tsp.pixel_size = float(torin_nd["height"]) / maxf(1.0, float(ttex.get_height()))
		tsp.centered = false
		tsp.offset = Vector2(-float(ttex.get_width()) * 0.5, 0.0)
	tsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	tsp.position = Vector3(0.0, -0.04, 0.0)
	tsp.shaded = true
	tsp.double_sided = true
	tsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	tsp.alpha_scissor_threshold = 0.45
	tsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tsp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	tsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var tcmat := ShaderMaterial.new()
	tcmat.shader = CrispCharShader
	tcmat.set_shader_parameter("sprite_tex", ttex)
	tcmat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.89))
	tsp.material_override = tcmat
	tholder.add_child(tsp)
	player.interactables.append({
		"kind": "npc",
		"id": "emberkeeper_torin",
		"label": "Talk to Emberkeeper Torin (Kindling Master)",
		"pos_xz": torin_xz,
		"pos_y": tholder.position.y,
		"walk_xz": torin_xz + Vector2(-1.45, 1.25),
		"ring_xz": torin_xz,
		"click_radius": 1.85,
		"has_4dir": false,
		"npc_data": torin_nd,
		"is_npc": true,
	})
	_sync_challenger_and_master_markers()

	var leo_raw_wps: Array[Vector2] = [
		Vector2(-30.0, 1.5),
		Vector2(-22.0, 0.3),
		Vector2(-14.0, -1.2),
		Vector2(-6.0, -2.2),
		Vector2(2.0, -3.1),
		Vector2(10.0, -3.0),
		Vector2(18.0, -2.2),
		Vector2(26.0, -1.7),
		Vector2(32.0, -1.6),
	]
	var leo_waypoints: Array[Vector2] = _snap_waypoints_to_road_center(leo_raw_wps, _r3_splat_img, R3_WORLD_MIN, R3_WORLD_SIZE, false)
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
		"waypoints": leo_waypoints,
		"wp_idx": 3,
		"wp_step": 1,
		"ping_pong": true,
		"wait_timer": 1.8,
		"look_timer": 2.1,
		"move_speed": 1.48,
		"has_4dir": true,
		"walk_tex": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-apprentice-leo.png"),
		"walk_diag_tex": _load_npc_diag_walk_tex("res://assets/sprites/npc_hd2d/walk-apprentice-leo.png"),
		"idle_tex": tex,
		"interactable": inter_entry,
		"state": "idle",
		"timer": 3.0,
		"target": xz,
		"walk_phase": 0.0,
		"dir4": "down",
		"dir8": "down",
		"phase": 0.6,
		"highlight_timer": 0.0,
	})

	# Spawn Outfitter Galen strolling cleanly & naturally along the straight East-West southern meadow trail (zero diagonal curve twitching!)
	var galen_r3_raw: Array[Vector2] = [
		Vector2(-9.5, 17.5),
		Vector2(-2.0, 17.5),
		Vector2(6.5, 17.5),
	]
	var galen_r3_wps: Array[Vector2] = _snap_waypoints_to_road_center(galen_r3_raw, _r3_splat_img, R3_WORLD_MIN, R3_WORLD_SIZE, false)
	_spawn_route_traveler_galen(npc_root, galen_r3_wps, [
		"Hey there, %s! Walking the Amberleaf Foothills meadow lane is my favorite stretch of road — sunlit wildflowers all around and cool copper ridges to the north." % GameState.player_name,
		"Keep an ear out for deer rustling between the pines off the trail. One day I'm sure hunters from Sunmeadow will track these ridges!",
	])

func _spawn_r3_timber_forest() -> void:
	_timber_trees.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var stump_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")

	# Dense Lv.1 Meadow Birches (~34) + 4 sparse Lv.15 Oaks + 4 sparse Lv.30 Highland Pines on upper foothill ridges!
	var tree_specs: Array = [
		# --- West Sunmeadow Approach & NW Birch Slope ---
		["meadow_birch",   Vector2(-33.5, -7.5),  6.8, false],
		["meadow_birch",   Vector2(-25.5, -8.5),  6.7, true],
		["meadow_birch",   Vector2(-32.5, 10.5),  6.9, false],
		["meadow_birch",   Vector2(-24.5, 11.2),  6.6, true],
		["meadow_birch",   Vector2(-34.0, -19.5), 7.0, true],
		["sunmeadow_oak",  Vector2(-24.5, -22.0), 7.7, false],
		["meadow_birch",   Vector2(-15.5, -16.5), 6.8, false],
		["meadow_birch",   Vector2(-14.5, -28.5), 7.0, true],
		["highland_pine",  Vector2(-26.5, -33.5), 8.2, false],
		["meadow_birch",   Vector2(-35.5, -32.0), 6.9, true],

		# --- Central Foothill Woods & North Quarry Fringe ---
		["meadow_birch",   Vector2(-10.5, -9.5),  6.6, false],
		["meadow_birch",   Vector2(-7.5, 6.2),    6.7, true],
		["meadow_birch",   Vector2(2.5, 7.5),     6.8, false],
		["sunmeadow_oak",  Vector2(10.5, 8.2),    7.6, true],
		["meadow_birch",   Vector2(16.5, -10.5),  6.9, false],
		["highland_pine",  Vector2(26.5, -14.5),  8.3, true],
		["highland_pine",  Vector2(33.5, -24.5),  8.4, false],
		["meadow_birch",   Vector2(34.5, -12.0),  7.0, true],
		["meadow_birch",   Vector2(-6.5, -34.5),  7.0, false],
		["highland_pine",  Vector2(6.5, -35.5),   8.3, true],
		["meadow_birch",   Vector2(22.5, -35.0),  7.1, false],
		["meadow_birch",   Vector2(33.5, -34.5),  6.9, true],

		# --- South Sunlit Meadow Loop & Southern Timber ---
		["meadow_birch",   Vector2(-34.5, 22.5),  7.0, false],
		["meadow_birch",   Vector2(-25.5, 24.5),  6.9, true],
		["sunmeadow_oak",  Vector2(-14.5, 29.5),  7.7, false],
		["meadow_birch",   Vector2(-4.5, 29.5),   6.8, true],
		["meadow_birch",   Vector2(6.5, 28.5),    7.0, false],
		["meadow_birch",   Vector2(16.5, 27.5),   6.9, true],
		["meadow_birch",   Vector2(26.5, 23.5),   7.0, false],
		["meadow_birch",   Vector2(34.5, 19.5),   6.9, true],
		["meadow_birch",   Vector2(-29.5, 34.5),  6.8, false],
		["meadow_birch",   Vector2(-19.5, 35.5),  6.9, true],
		["meadow_birch",   Vector2(2.5, 35.5),    7.0, false],
		["meadow_birch",   Vector2(14.5, 35.0),   6.8, true],
		["meadow_birch",   Vector2(27.5, 34.5),   7.0, false],
		["meadow_birch",   Vector2(35.5, 31.5),   6.9, true],

		# --- East Gatehouse Approach ---
		["meadow_birch",   Vector2(28.5, 9.5),    6.8, false],
		["meadow_birch",   Vector2(35.0, 8.2),    6.7, true],
		["sunmeadow_oak",  Vector2(26.5, -8.5),   7.6, false],
		["meadow_birch",   Vector2(31.5, -7.2),   6.6, true],
		["meadow_birch",   Vector2(-20.5, 19.5),  6.7, false],
		["meadow_birch",   Vector2(13.5, 12.5),   6.6, true],
	]

	# Keep trees cleanly clear of the cabin, both wagons/carts & their south camera sightlines so NOTHING is ever hidden behind a tree!
	var r3_keep_open: Array[Vector3] = [
		Vector3(24.5, -24.2, 7.6), # R3NorthWoodlandCabin + front porch sightline
		Vector3(24.5, -18.5, 5.2), # Clear south view to cabin front door
		Vector3(11.1, 7.1, 7.4),   # Emberkeeper Torin's Grassy Campfire Clearing (off-road & unobstructed!)
		Vector3(-21.2, 3.8, 6.4),  # R3RoadsideWagon + south sightline
		Vector3(-8.8, 20.6, 6.4),  # R3BrokenCart + south sightline
	]
	var t_idx := 0
	for spec in tree_specs:
		var sp_id: String = str(spec[0])
		var pxz: Vector2 = _ensure_r3_off_road(spec[1], 1.65)
		if not _is_r3_clear_of_roads(pxz.x, pxz.y, 1.35):
			continue
		var blocks_landmark := false
		for ko in r3_keep_open:
			if pxz.distance_to(Vector2(ko.x, ko.y)) < ko.z:
				blocks_landmark = true
				break
		if blocks_landmark:
			continue
		var holder := _spawn_extra_timber_tree(props_root, "R3_Timber_%02d" % t_idx, sp_id, pxz, float(spec[2]), bool(spec[3]))
		if holder != null:
			var spr := holder.get_node_or_null("Sprite") as Sprite3D
			if spr != null:
				_register_timber_tree_node("r3_tree_%02d" % t_idx, holder, spr, sp_id, stump_tex)
				t_idx += 1

	# HYBRID OPTION 4: Layered Mossy Stone Cliff Ridges framing ALL 4 borders (leaving ONLY West & East Gatehouse passes open!)
	var rim_root := Node3D.new()
	rim_root.name = "PerimeterCliffRidges"
	add_child(rim_root)

	var ns_zs: Array[float] = [-42.2, 43.2]
	for ns_z in ns_zs:
		var is_north: bool = (ns_z < 0.0)
		var xs: Array[float] = [-44.0, -33.0, -22.0, -11.0, 0.0, 11.0, 22.0, 33.0, 44.0]
		for xi in range(xs.size()):
			var cx: float = xs[xi]
			# Leave a clean natural canyon channel on the South cliff where Route 3's SW river exits South!
			if not is_north and absf(cx + 22.0) < 4.0:
				continue
			var cz: float = ns_z + (0.7 if (xi % 2 == 0) else -0.5)
			_spawn_cliff_ridge_segment(rim_root, "R3Cliff_%s_%02d" % ["N" if is_north else "S", xi], Vector2(cx, cz), 6.2 if is_north else 5.8, (xi % 2 == 1), Color(0.98, 0.96, 0.90, 1.0))
		if is_north:
			var back_xs: Array[float] = [-38.0, -25.0, -12.0, 1.0, 14.0, 27.0, 40.0]
			for bx in back_xs:
				_spawn_cliff_ridge_segment(rim_root, "R3CliffBackN_%d" % int(bx + 50.0), Vector2(bx, -47.8), 7.0, (int(bx) % 2 == 0), Color(0.91, 0.92, 0.86, 1.0))

	# OPTION A EXACT WEST BORDER MIRROR: Looking West past Route 3's woodland pass literally shows Sunmeadow Village's eastern cottages!
	# Exact coordinate transform from Sunmeadow -> Route 3 West: delta = Vector2(-87.4, +2.70)
	var mirror_root := Node3D.new()
	mirror_root.name = "SunmeadowWestBorderMirror"
	rim_root.add_child(mirror_root)
	var r3_excl: Array = []

	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_FernCottage", "res://assets/sprites/prop-house-thatch-left.png",   Vector2(-52.4, -4.1),  0.030522088, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_PipCottage",  "res://assets/sprites/prop-house-mossstone-left.png", Vector2(-53.4, 7.9), 0.031223629, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_OrinCottage", "res://assets/sprites/prop-house-thatch-left.png",   Vector2(-60.8, -12.7), 0.030522088, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_Bakery",      "res://assets/sprites/prop-house-redtile-front.png", Vector2(-70.0, 0.9),   0.017605635, 0.0, false, Callable(self, "_sample_ground_y"), -0.22)
	_spawn_border_mirror_sprite(mirror_root, "MirrorSM_Willow1",     "res://assets/sprites/prop-tree-willow-25d.png",     Vector2(-58.5, 11.2),  0.0, 7.2, false, Callable(self, "_sample_ground_y"), -0.08)

	r3_excl.append(Vector3(-52.4, -4.1, 7.8))
	r3_excl.append(Vector3(-53.4, 7.9, 8.2))
	r3_excl.append(Vector3(-60.8, -12.7, 7.4))
	r3_excl.append(Vector3(-70.0, 0.9, 8.2))
	r3_excl.append(Vector3(-58.5, 11.2, 4.5))
	r3_excl.append(Vector3(-42.0, 14.6, 6.2))
	r3_excl.append(Vector3(-36.0, 16.2, 6.2))
	r3_excl.append(Vector3(-25.0, 48.0, 6.5))

	# Lush distant foothill forest backdrop beyond ALL 4 borders (skipping Sunmeadow's mirrored cottages!)
	_spawn_distant_horizon_woods(rim_root, {
		"seed": 73019,
		"inner_rect": Rect2(-46.5, -45.5, 93.0, 91.5),
		"outer_rect": Rect2(-80.0, -72.0, 160.0, 144.0),
		"clear_z_roads": [Vector2(1.8, 5.4), Vector2(-1.5, 5.4)],
		"west_river_z": 14.6,
		"exclude_circles": r3_excl,
	})

func _spawn_r3_harvest_nodes() -> void:
	_harvest_nodes.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	var patch_specs: Array = [
		# Fruit Trees in sunlit foothill clearings
		["sunapple_tree",      Vector2(-19.5, -8.5),  false],
		["blossom_peach_tree", Vector2(22.5, 14.5),   true],

		# Wild Berry Bushes (Lv.1)
		["wild_berry_bush",    Vector2(-29.5, 5.8),   false],
		["wild_berry_bush",    Vector2(-10.5, 10.2),  true],
		["wild_berry_bush",    Vector2(15.5, 4.2),    false],
		["wild_berry_bush",    Vector2(29.5, 3.8),    true],

		# Meadow Mushroom Patches (Lv.12)
		["meadow_mushroom",    Vector2(-18.5, -22.5), false],
		["meadow_mushroom",    Vector2(-3.5, 12.2),   true],
		["meadow_mushroom",    Vector2(23.5, -9.8),   false],

		# Silvermint Herbs (Lv.25)
		["silvermint_herb",    Vector2(-22.0, 15.5),  false],
		["silvermint_herb",    Vector2(5.5, 12.2),    true],
		["silvermint_herb",    Vector2(-7.5, -17.5),  false],

		# Golden Lavender (Lv.40) on sunlit southern & western ridges
		["golden_lavender",    Vector2(-28.5, 18.5),  false],
		["golden_lavender",    Vector2(13.5, 22.5),   true],
		["golden_lavender",    Vector2(-30.5, -13.5), false],

		# Twilight Glowcap Mushrooms (Lv.55)
		["glowcap_mushroom",   Vector2(-21.5, -31.5), false],
		["glowcap_mushroom",   Vector2(29.5, 28.5),   true],
	]

	var h_idx := 0
	for ps in patch_specs:
		var sp_id: String = str(ps[0])
		var is_t := ("tree" in sp_id)
		var margin := 1.95 if is_t else 1.35
		var pxz: Vector2 = _ensure_r3_clear_and_visible(ps[1], margin, is_t)
		if not _is_r3_clear_of_roads(pxz.x, pxz.y, 1.0) or _is_visually_occluded_by_tall_prop(pxz, is_t):
			continue
		var spawned := _spawn_harvest_patch(props_root, "R3_Harvest_%02d" % h_idx, sp_id, pxz, bool(ps[2]))
		if not spawned.is_empty():
			_register_harvest_node("r3_harvest_%02d" % h_idx, spawned["holder"], spawned["sprite"], spawned["depleted"], sp_id, spawned["glow"])
			h_idx += 1

func _spawn_r3_mining_pocket() -> void:
	_mining_spots.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# Rocky Hillside Outcrops tucked in the North-Northwest Foothill Woods (cleanly clear of the NE Woodland Cabin!)
	var rock_specs: Array = [
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(2.8, -30.5),  3.6, false, 1.45],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(12.2, -31.8), 3.9, true,  1.55],
		["res://assets/sprites/prop-wild-outcrop-25d.png", Vector2(-5.5, -26.2), 3.2, false, 1.30],
		["res://assets/sprites/prop-boulder.png",          Vector2(7.5, -18.2),  1.65, false, 0.75],
	]
	for ri in range(rock_specs.size()):
		var rs: Array = rock_specs[ri]
		var rpos: Vector2 = _ensure_r3_off_road(rs[1], 1.75)
		_spawn_r3_prop_sprite(props_root, "R3_QuarryRock_%02d" % ri, str(rs[0]), rpos, float(rs[2]), bool(rs[3]), float(rs[4]))

	# 4 Balanced Early-Zone Starter Ore Veins (2 Copper + 2 Tin) set out in the rocky woods AWAY from the NE cabin!
	var spots: Array[Dictionary] = [
		{"id": "r3_quarry_copper_0", "pos_xz": Vector2(-6.2, -20.8), "ores": [{"species": "copper_vein", "weight": 100}]},
		{"id": "r3_quarry_copper_1", "pos_xz": Vector2(4.2, -24.6),  "ores": [{"species": "copper_vein", "weight": 100}]},
		{"id": "r3_quarry_tin_0",    "pos_xz": Vector2(10.6, -26.8), "ores": [{"species": "tin_vein", "weight": 100}]},
		{"id": "r3_quarry_tin_1",    "pos_xz": Vector2(15.2, -29.2), "ores": [{"species": "tin_vein", "weight": 100}]},
	]
	for sp_cfg in spots:
		var safe_ore_xz := _ensure_r3_clear_and_visible(sp_cfg["pos_xz"], 1.45, false)
		_register_mining_spot(props_root, str(sp_cfg["id"]), safe_ore_xz, sp_cfg["ores"])

	# Cozy Prospector's Mine Lantern & Woven Ore Basket tucked beside the starter Copper/Tin hillside!
	var claim_xz := _ensure_r3_clear_and_visible(Vector2(8.8, -21.2), 1.45, false)
	var claim_holder := _spawn_r3_prop_sprite(props_root, "R3_MineProspectorClaim", "res://assets/sprites/prop-mine-lantern-basket.png", claim_xz, 1.32, false, 0.62, -0.05)
	if claim_holder != null:
		var halo := _create_soft_lantern_glow_sprite(claim_holder, Vector3(-0.24, 0.60, 0.14), 0.88)
		halo.visible = false
		var lt := OmniLight3D.new()
		lt.light_color = Color(1.0, 0.74, 0.36)
		lt.light_energy = 0.0
		lt.omni_range = 7.5
		lt.omni_attenuation = 1.6
		lt.position = Vector3(-0.22, 0.72, 0.25)
		claim_holder.add_child(lt)
		_street_lamps.append({
			"node": claim_holder,
			"light": lt,
			"halo": halo,
			"dusk_e": 1.55,
			"night_e": 2.85,
			"phase": 2.4,
		})
		player.interactables.append({
			"kind": "scenery",
			"id": "r3_prospector_claim",
			"label": "Inspect Prospector's Ore Basket & Lantern",
			"pos_xz": claim_xz,
			"walk_xz": claim_xz + Vector2(0.0, 1.45),
			"ring_xz": claim_xz,
			"click_radius": 1.50,
			"title": "Foothill Prospector's Claim",
			"lines": [
				"A sturdy wicker basket brimming with freshly chipped copper and iron ore sits beside a brass miner's oil lantern — Huntsman Dain and Carpenter Rowan clearly work these rich northern seams.",
			],
		})

func _spawn_r3_tall_grass_glades() -> void:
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

	# 12 Abundant Sunlit Foothill Wildkin Glades (strictly OFF roads & harvest/ore spots!)
	var glades: Array = [
		[-29.5, -13.5, 9.2, 7.6, 1.2],   # NW Entry Meadow
		[-29.5, 13.5,  9.5, 7.8, 2.0],   # SW Entry Meadow
		[-16.5, -26.5, 9.2, 7.4, 2.8],   # North-West Ridge Glade
		[-11.5, -12.5, 7.2, 6.2, 3.5],   # Mid-West Birch Glade
		[-1.5, 9.2,    10.2, 6.8, 4.3],  # Heart of the South Meadow Loop
		[-25.5, 29.5,  9.5, 7.5, 5.1],   # Far SW Foothill Clearing
		[-6.5, 29.5,   10.2, 7.8, 5.9],  # South Foothill Meadow
		[11.5, 28.5,   10.0, 7.8, 6.7],  # SE Foothill Meadow
		[28.5, 24.5,   8.8, 7.6, 7.5],   # Far SE Glade
		[29.5, 9.5,    8.5, 7.2, 8.3],   # East Foothill Glade
		[29.5, -12.5,  8.5, 7.2, 9.1],   # NE Pine Glade
		[12.5, -10.5,  7.5, 5.5, 9.8],   # Central North Meadow
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 91823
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
			if not _is_r3_clear_of_roads(jx, jz, 0.85):
				gx += step_x; continue
			var pt_xz := Vector2(jx, jz)
			if pt_xz.distance_to(Vector2(-41.2, 1.8)) < 6.4 or pt_xz.distance_to(Vector2(41.2, -1.5)) < 6.4:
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
			# Warm golden-sunlit Amberleaf Foothills grass mix (slightly more golden tufts!)
			var chosen_tex: Texture2D = tex_pool[0] if roll < 0.46 else (tex_pool[1] if roll < 0.82 else tex_pool[2])
			var tuft_h := rng.randf_range(0.95, 1.34)

			var sp := Sprite3D.new()
			sp.name = "R3TallGrass_%04d" % idx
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
			var tint_v := rng.randf_range(0.93, 1.05)
			sp.modulate = Color(tint_v * 1.02, tint_v * 0.98, tint_v * 0.89, 1.0)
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

func _spawn_r3_forest_floor_details() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var floor_root := Node3D.new()
	floor_root.name = "ForestFloorDetails"
	add_child(floor_root)

	var landmarks: Array = [
		["res://assets/sprites/prop-wild-hollow-log.png", Vector2(-24.0, -3.5),  1.38, false, 0.72],
		["res://assets/sprites/prop-wild-hollow-log.png", Vector2(18.5, 20.5),   1.36, true,  0.72],
		["res://assets/sprites/prop-wild-stump.png",      Vector2(-11.2, 23.5),  1.10, false, 0.50],
		["res://assets/sprites/prop-wild-stump.png",      Vector2(21.5, -6.5),   1.12, true,  0.50],
		["res://assets/sprites/prop-mossy-stones.png",    Vector2(-2.5, -10.5),  1.15, false, 0.55],
		["res://assets/sprites/prop-mossy-stones.png",    Vector2(14.5, 16.5),   1.12, true,  0.55],
		["res://assets/sprites/prop-boulder.png",         Vector2(-31.5, -24.5), 1.75, false, 0.78],
		["res://assets/sprites/prop-boulder.png",         Vector2(31.2, 14.5),   1.68, true,  0.75],
	]
	for li in range(landmarks.size()):
		var lm: Array = landmarks[li]
		var safe_lm := _ensure_r3_off_road(lm[1], 1.45)
		_spawn_r3_prop_sprite(props_root, "R3_Landmark_%02d" % li, str(lm[0]), safe_lm, float(lm[2]), bool(lm[3]), float(lm[4]))

	var rng := RandomNumberGenerator.new()
	rng.seed = 64219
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
		var rx := rng.randf_range(-40.0, 40.0)
		var rz := rng.randf_range(-40.0, 40.0)
		if _r3_river_dist_at(rx, rz) < 4.5:
			continue
		var spc := _sample_r3_splat(rx, rz)
		if spc.g > 0.16 or spc.r > 0.16:
			continue
		var entry: Array = decor_pool[rng.randi() % decor_pool.size()]
		var path_s: String = str(entry[0])
		var wh := rng.randf_range(float(entry[1]), float(entry[2]))
		var h_node := _spawn_r3_prop_sprite(floor_root, "R3_Floor_%03d" % i, path_s, Vector2(rx, rz), wh, rng.randf() < 0.5, 0.0, -0.04)
		if h_node != null and ("flower" in path_s):
			_village_flower_spots.append(Vector3(rx, _sample_ground_y(rx, rz), rz))

func _init_r3_ambient_wildlife() -> void:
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
	rng.seed = 83411

	# 1. Sunlit Foothill Butterflies
	var b_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-butterfly-gold-sheet.png")
	if b_tex != null and not _village_flower_spots.is_empty():
		var b_tints: Array[Color] = [
			Color(1.0, 0.96, 0.84, 1.0), Color(1.06, 0.92, 0.80, 1.0),
			Color(0.98, 0.98, 0.90, 1.0), Color(0.88, 0.96, 1.0, 1.0),
		]
		for bi in range(6):
			var home3: Vector3 = _village_flower_spots[rng.randi() % _village_flower_spots.size()]
			var home2 := Vector2(home3.x, home3.z)
			var start_p := Vector3(home2.x, _sample_ground_y(home2.x, home2.y) + 0.95, home2.y)
			var tgt2 := home2 + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.2, 3.2))
			var bsp := Sprite3D.new()
			bsp.name = "R3Butterfly_%d" % bi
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

	# 2. Foothill Songbirds
	var bird_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-songbird-robin-sheet.png")
	var tree_ids := _timber_trees.keys()
	if bird_tex != null and not tree_ids.is_empty():
		for si in range(mini(4, tree_ids.size())):
			var tid: String = str(tree_ids[(si * 7 + 3) % tree_ids.size()])
			var ssp := Sprite3D.new()
			ssp.name = "R3Songbird_%d" % si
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

	# 3. Natural Wandering Foothill Rabbits & Deer (Wilderness-only — Hunting-ready!)
	var r3_rabbits: Array[Vector2] = [
		Vector2(-27.5, -12.0),
		Vector2(-26.5, 14.5),
		Vector2(-1.5, 10.5),
		Vector2(26.5, 10.5),
		Vector2(27.5, -11.5),
	]
	var r3_deer: Array[Vector2] = [
		Vector2(-16.5, -25.5),
		Vector2(-6.5, 28.5),
		Vector2(25.5, 23.5),
	]
	var r3_boars: Array[Vector2] = [
		Vector2(20.5, -22.5),
		Vector2(-22.0, 21.5),
	]
	_init_route_woodland_fauna(r3_rabbits, r3_deer, [], [], r3_boars)

func _sync_vespera_cabin_door_marker() -> void:
	if _vespera_door_marker == null or not is_instance_valid(_vespera_door_marker):
		return
	var mk := ""
	if not GameState.is_skill_unlocked("alchemy"):
		var vst := int(GameState.flags.get("vespera_alchemy_stage", 0))
		if vst == 0:
			mk = "gold_exclaim"
		elif vst == 1:
			mk = "silver_question"
		elif vst == 2:
			mk = "gold_question"
	if mk.is_empty():
		_vespera_door_marker.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		_vespera_door_marker.visible = false
		return
	_vespera_door_marker.texture = tex
	_vespera_door_marker.visible = true

func _on_resume_from_interior_hook() -> void:
	_sync_vespera_cabin_door_marker()
	_sync_challenger_and_master_markers()

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_sync_vespera_cabin_door_marker):
		GameState.state_changed.disconnect(_sync_vespera_cabin_door_marker)
