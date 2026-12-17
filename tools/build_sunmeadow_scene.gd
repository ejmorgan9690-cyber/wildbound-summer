extends SceneTree

# Builds res://scenes/sunmeadow_village.tscn in TRUE HD-2D STORYBOOK STYLE (Concept 1: Riverbend Storybook Village)
# v3: Zero ground-clipping (y_sink=0), unobstructed doorstep roads for all 11 buildings,
# clean plaza entrances between stalls, Chicken Coop tucked inside grassy pasture, zero floating wall/fence stubs!

const WORLD_MIN_X := -48.0
const WORLD_MAX_X := 48.0
const WORLD_MIN_Z := -42.0
const WORLD_MAX_Z := 38.0
const WORLD_W := 96.0
const WORLD_D := 80.0
const WATER_Y := -0.52

var _tex_cache: Dictionary = {}
var _mat_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_rng.seed = 20261215
	print("[BuildSunmeadow HD-2D v3] Starting clean Concept 1 scene build...")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes"))

	var root := Node3D.new()
	root.name = "SunmeadowVillage"

	_build_environment_and_lighting(root)
	_build_cameras(root)

	var splat_tex := _bake_splat_texture()
	_build_terrain(root, splat_tex)
	_build_river_water(root)

	var buildings := Node3D.new()
	buildings.name = "Buildings"
	root.add_child(buildings)
	_build_all_11_buildings(buildings)

	var plaza := Node3D.new()
	plaza.name = "MarketSquare"
	root.add_child(plaza)
	_build_market_square(plaza)

	var bridges := Node3D.new()
	bridges.name = "Bridges"
	root.add_child(bridges)
	_build_arched_bridge(bridges, "BridgeSW", Vector3(-11.2, 0.0, 10.4), 42.0)
	_build_arched_bridge(bridges, "BridgeSE", Vector3(11.2, 0.0, 10.4), -42.0)

	var farmlands := Node3D.new()
	farmlands.name = "Farmlands"
	root.add_child(farmlands)
	_build_farmlands(farmlands)

	var props := Node3D.new()
	props.name = "VillageProps"
	root.add_child(props)
	_build_trees_and_props(props)

	_set_owner_recursive(root, root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err != OK:
		push_error("[BuildSunmeadow HD-2D v3] Failed to pack scene: %d" % err)
		root.free()
		quit(1)
		return
	var save_path := "res://scenes/sunmeadow_village.tscn"
	err = ResourceSaver.save(packed, save_path)
	if err != OK:
		push_error("[BuildSunmeadow HD-2D v3] Failed to save scene: %d" % err)
		root.free()
		quit(1)
		return
	print("[BuildSunmeadow HD-2D v3] Successfully built and saved %s" % save_path)
	root.free()
	quit(0)

# ==============================================================================
# MATHEMATICAL TERRAIN & RIVER BLUEPRINT
# ==============================================================================
func river_z_at(x: float) -> float:
	var pts: Array[Vector2] = [
		Vector2(-52.0, 17.5),
		Vector2(-38.0, 15.2),
		Vector2(-24.0, 11.4),
		Vector2(-15.5, 9.0),
		Vector2(-11.2, 10.4),
		Vector2(-6.8, 13.6),
		Vector2(0.0, 15.0),
		Vector2(6.8, 13.6),
		Vector2(11.2, 10.4),
		Vector2(15.5, 9.0),
		Vector2(24.0, 10.6),
		Vector2(38.0, 11.4),
		Vector2(52.0, 12.2),
	]
	if x <= pts[0].x:
		return pts[0].y
	for i in range(pts.size() - 1):
		if x <= pts[i + 1].x:
			var p0: Vector2 = pts[max(0, i - 1)]
			var p1: Vector2 = pts[i]
			var p2: Vector2 = pts[i + 1]
			var p3: Vector2 = pts[min(pts.size() - 1, i + 2)]
			var t := clampf((x - p1.x) / maxf(0.001, p2.x - p1.x), 0.0, 1.0)
			var t2 := t * t
			var t3 := t2 * t
			return 0.5 * (
				2.0 * p1.y
				+ (-p0.y + p2.y) * t
				+ (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2
				+ (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3
			)
	return pts[pts.size() - 1].y

func river_dist_at(x: float, z: float) -> float:
	var rz := river_z_at(x)
	var rz_dx := (river_z_at(x + 0.5) - river_z_at(x - 0.5))
	var slope_scale := 1.0 / sqrt(1.0 + rz_dx * rz_dx)
	return absf(z - rz) * slope_scale

func height_at(x: float, z: float) -> float:
	var h := 0.0
	if z < -19.0:
		var north_t := smoothstep(-19.0, -42.0, z)
		var road_x := sin(z * 0.14) * 1.4
		var valley_carve := smoothstep(2.8, 12.0, absf(x - road_x))
		var hill_wave := 0.85 + 0.22 * sin(x * 0.11 + 0.6) + 0.14 * cos(z * 0.15)
		h += north_t * north_t * (3.2 + 5.0 * valley_carve) * hill_wave

	var edge_x := smoothstep(39.0, 48.0, absf(x))
	h += edge_x * 1.5 * (0.7 + 0.3 * sin(z * 0.16))

	var rdist := river_dist_at(x, z)
	var half_w := 2.45 + 0.35 * sin(x * 0.17)
	if absf(x) < 7.5:
		half_w += 0.45 * (1.0 - absf(x) / 7.5)
	if rdist < half_w + 1.8:
		var dip := 1.0 - smoothstep(half_w * 0.35, half_w + 1.6, rdist)
		h = lerpf(h, -1.72, dip)
	return h

func _dist_to_polyline(p: Vector2, pts: Array[Vector2]) -> float:
	var best := 9999.0
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var len_sq := ab.length_squared()
		var t := 0.0 if len_sq < 0.0001 else clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
	return best

func _get_road_polylines() -> Array:
	return [
		# 0. North Hilltop Road climbing cleanly between Red & Green stalls up over the northern hills
		[2.05, [Vector2(0.0, -9.2), Vector2(-0.8, -16.5), Vector2(1.4, -25.0), Vector2(-0.8, -34.0), Vector2(1.0, -42.0)]],
		# 1. West Village Road — sweeps smoothly SOUTH of Outfitter Shop (zero buildings in road!)
		[1.8, [Vector2(-8.8, 0.8), Vector2(-15.5, 2.0), Vector2(-23.5, 1.4), Vector2(-31.5, 0.2), Vector2(-40.0, -0.5), Vector2(-48.0, -0.8)]],
		# 2. East Village Road — sweeps smoothly SOUTH of Baker Talia's Bakery (zero buildings in road!)
		[1.8, [Vector2(8.8, 0.8), Vector2(15.5, 2.0), Vector2(24.5, 1.4), Vector2(32.5, 0.4), Vector2(40.0, -0.4), Vector2(48.0, -0.8)]],

		# === ALL 11 UNOBSTRUCTED DOORSTEP FOOTPATHS (reaching DIRECTLY under every front step & porch — ZERO green gap!) ===
		# 1. Wildbound Guildhall: directly under stone steps at (-10.2, -14.2)
		[1.65, [Vector2(-6.4, -6.2), Vector2(-8.2, -10.4), Vector2(-9.6, -13.2), Vector2(-10.2, -14.8)]],
		# 1b. Natural curving dirt footpaths branching from North Road & Guildhall Path to the South-Facing Quest Notice Board!
		[0.98, [Vector2(-0.4, -10.6), Vector2(-2.3, -11.4), Vector2(-4.5, -11.8)]],
		[0.98, [Vector2(-8.0, -10.2), Vector2(-6.2, -11.3), Vector2(-4.5, -11.8)]],
		# 2. Sanctuary Lodge: directly under stone steps at (+10.3, -14.2)
		[1.65, [Vector2(6.4, -6.2), Vector2(8.2, -10.4), Vector2(9.6, -13.2), Vector2(10.3, -14.8)]],
		# 3. Outfitter Shop: straight north from West Road right under front door at (-15.5, -1.6)
		[1.45, [Vector2(-15.5, 2.0), Vector2(-15.5, -2.4)]],
		# 4. Baker Talia's Bakery: straight north from East Road right under front porch at (+16.0, -1.6)
		[1.45, [Vector2(15.5, 2.0), Vector2(16.0, -2.4)]],
		# 5. Your Home Cottage: cleanly west of Outfitter Shop, directly under stone steps at (-24.8, -13.2)
		[1.45, [Vector2(-23.8, 1.3), Vector2(-24.3, -6.8), Vector2(-24.8, -14.2)]],
		# 6. Carpenter Rowan's Cottage: directly under front door at (-33.0, -4.4)
		[1.45, [Vector2(-31.8, 0.2), Vector2(-32.5, -2.4), Vector2(-33.1, -5.2)]],
		# 7. Kael's Cottage: clean direct footpath straight out from the front stone step up to the West Road!
		[1.18, [Vector2(-29.4, 5.8), Vector2(-27.8, 4.9), Vector2(-26.8, 3.0), Vector2(-26.6, 1.2)]],
		# 8. Keeper Orin's Cottage: cleanly east of Talia's Bakery, directly under stone steps at (+24.6, -15.4)
		[1.45, [Vector2(24.5, 1.4), Vector2(24.6, -7.2), Vector2(24.6, -16.4)]],
		# 9. Herbalist Fern's Cottage: directly under stone steps at (+33.0, -7.0)
		[1.45, [Vector2(32.5, 0.4), Vector2(32.8, -3.6), Vector2(33.0, -7.8)]],
		# 10. Miller Pip's Cottage: clean direct footpath straight out from the front stone step up to the East Road!
		[1.18, [Vector2(31.9, 5.5), Vector2(30.4, 4.4), Vector2(29.4, 2.5), Vector2(29.2, 0.8)]],

		# === TWIN ANGLED BRIDGES (+-42 deg) & CLEAN SOUTHERN FARMLANDS ROADS ===
		# SW Bridge Landings: Peninsula (-7.85, 7.4) <-> Farmlands Bank (-14.55, 13.4)
		[1.65, [Vector2(-5.2, 5.8), Vector2(-7.85, 7.4)]],
		[1.75, [Vector2(-14.55, 13.4), Vector2(-14.0, 16.8)]],
		# 11. Red Barn Double Doors: wide barnyard approach wrapping directly under BOTH open barn doors!
		[1.9, [Vector2(-14.0, 16.8), Vector2(-15.0, 20.6), Vector2(-16.6, 22.0)]],
		# SE Bridge Landings: Peninsula (+7.85, 7.4) <-> Farmlands Bank (+14.55, 13.4)
		[1.65, [Vector2(5.2, 5.8), Vector2(7.85, 7.4)]],
		[1.75, [Vector2(14.55, 13.4), Vector2(14.2, 16.8)]],
		# Cross-Farm Road (cleanly NORTH of Chicken Coop & Pasture at Z=16.8..20.4!)
		[1.85, [Vector2(-14.0, 16.8), Vector2(-6.5, 19.2), Vector2(0.0, 20.4), Vector2(6.5, 19.2), Vector2(14.2, 16.8)]],
		# South Valley Road straight down center between Horse Pasture & Crop Plots!
		[1.95, [Vector2(0.0, 20.4), Vector2(-0.3, 28.0), Vector2(-0.6, 38.0)]],
		# Pasture Gate spur (connects South Valley Road into East Horse Pasture Gate at (-4.5, 27.0))
		[1.3, [Vector2(-0.3, 27.0), Vector2(-4.8, 27.0)]],
		# Carpenter Shed apron & STRAIGHT SE Crop Plots center corridor + farmer work paths around BOTH plots!
		[1.45, [Vector2(14.2, 16.8), Vector2(21.2, 18.2)]],
		[1.65, [Vector2(14.2, 16.8), Vector2(18.5, 20.4), Vector2(18.5, 38.0)]],
		# Trodden farmer walkways wrapping along front & back of BOTH crop plots!
		[1.25, [Vector2(18.5, 22.8), Vector2(7.0, 22.8)]],
		[1.20, [Vector2(18.5, 32.8), Vector2(7.0, 32.8)]],
		[1.25, [Vector2(18.5, 21.8), Vector2(31.0, 21.8)]],
		[1.20, [Vector2(18.5, 32.0), Vector2(31.0, 32.0)]],
	]

func _bake_splat_texture() -> ImageTexture:
	var res := 512
	var img := Image.create(res, res, false, Image.FORMAT_RGBA8)
	var roads := _get_road_polylines()
	# Flared trodden-earth doorstep & porch aprons around ALL 11 entrances so dirt flows seamlessly under every step!
	var porch_aprons: Array = [
		[Vector2(-10.2, -14.2), 2.8], # 1. Wildbound Guildhall steps & barrels
		[Vector2(10.3, -14.2), 2.8],  # 2. Sanctuary Lodge porch & steps
		[Vector2(-15.5, -2.0), 2.3],  # 3. Outfitter Shop doorway
		[Vector2(16.0, -2.0), 2.3],   # 4. Baker Talia's Bakery porch
		[Vector2(-24.8, -13.4), 2.3], # 5. Your Home Cottage doorstep
		[Vector2(-33.0, -4.4), 2.3],  # 6. Carpenter Rowan's Cottage doorstep
		[Vector2(-29.4, 5.8), 1.45],  # 7. Kael's Cottage doorstep (neat threshold right at stone step!)
		[Vector2(24.6, -15.6), 2.3],  # 8. Keeper Orin's Cottage doorstep
		[Vector2(33.0, -7.0), 2.3],   # 9. Herbalist Fern's Cottage doorstep
		[Vector2(31.9, 5.5), 1.55],   # 10. Miller Pip's Cottage doorstep (neat threshold right at stone step!)
		[Vector2(-16.6, 22.0), 3.0],  # 11. Sunmeadow Red Barn double-door threshold!
		[Vector2(-15.2, 22.4), 2.5],  # Red Barn right-door flare
		[Vector2(-4.5, -12.1), 1.45], # South-Facing Village Quest Notice Board viewing apron!
	]

	for py in range(res):
		var z := WORLD_MIN_Z + (float(py) + 0.5) / float(res) * WORLD_D
		for px in range(res):
			var x := WORLD_MIN_X + (float(px) + 0.5) / float(res) * WORLD_W
			var p := Vector2(x, z)

			# R = Circular Cobblestone Market Square + Rounded Waystone Peninsula
			var d_circle := p.distance_to(Vector2(0.0, -1.2))
			var cobble_circle := 1.0 - smoothstep(8.7, 9.4, d_circle)
			var pen_p := Vector2(clampf(x, -1.5, 1.5), clampf(z, 1.5, 7.3))
			var d_pen := p.distance_to(pen_p)
			var cobble_pen := 1.0 - smoothstep(4.5, 5.2, d_pen)
			var w_cobble := maxf(cobble_circle, cobble_pen)

			# G = Winding Dirt Roads & Flared Porch/Doorstep Aprons
			var w_dirt := 0.0
			for rd in roads:
				var half_w: float = rd[0]
				var pts_raw: Array = rd[1]
				var pts: Array[Vector2] = []
				for v in pts_raw:
					pts.append(v)
				var d := _dist_to_polyline(p, pts)
				var wobble := sin(x * 0.9 + z * 0.7) * 0.14
				var w := 1.0 - smoothstep(half_w - 0.35 + wobble, half_w + 0.45 + wobble, d)
				if w > w_dirt:
					w_dirt = w
			for ap in porch_aprons:
				var ap_center: Vector2 = ap[0]
				var ap_r: float = ap[1]
				var da := p.distance_to(ap_center)
				var wa := 1.0 - smoothstep(ap_r * 0.55, ap_r + sin(x * 1.1 + z * 0.9) * 0.15, da)
				if wa > w_dirt:
					w_dirt = wa

			var rdist := river_dist_at(x, z)
			var water_mask := 1.0 - smoothstep(2.0, 3.0, rdist)
			w_dirt *= (1.0 - water_mask)
			w_cobble *= (1.0 - water_mask)

			# B = Mossy Riverbanks; A = 0.02 inside dark plowed Crop Plot beds
			var w_bank := (1.0 - smoothstep(2.1, 4.0, rdist))
			var soil_a := 1.0
			if x > 7.2 and x < 16.0 and z > 24.2 and z < 31.4:
				soil_a = 0.02
			if x > 21.0 and x < 30.8 and z > 23.0 and z < 30.6:
				soil_a = 0.02

			img.set_pixel(px, py, Color(w_cobble, w_dirt, w_bank, soil_a))

	img.save_png(ProjectSettings.globalize_path("res://assets/textures/sunmeadow_splat.png"))
	return ImageTexture.create_from_image(img)

# ==============================================================================
# WARM STORYBOOK LIGHTING, SKY & CAMERAS
# ==============================================================================
func _build_environment_and_lighting(root: Node3D) -> void:
	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.54, 0.80)
	sky_mat.sky_horizon_color = Color(0.70, 0.80, 0.86)
	sky_mat.ground_bottom_color = Color(0.24, 0.34, 0.18)
	sky_mat.ground_horizon_color = Color(0.50, 0.60, 0.44)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.78, 0.70)
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.90
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.06
	env_node.environment = env
	root.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 0.94
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 140.0
	root.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "SkyFillLight"
	fill.rotation_degrees = Vector3(-28.0, -140.0, 0.0)
	fill.light_color = Color(0.68, 0.80, 0.96)
	fill.light_energy = 0.24
	fill.shadow_enabled = false
	root.add_child(fill)

func _build_cameras(root: Node3D) -> void:
	var cam := Camera3D.new()
	cam.name = "Concept1OverviewCamera"
	cam.fov = 34.0
	cam.current = true
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 38.0, 54.0), Vector3(0.0, -0.5, 2.5), Vector3.UP)

	var play_cam := Camera3D.new()
	play_cam.name = "GameplayCamera"
	play_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	play_cam.size = 19.26
	play_cam.near = 0.2
	play_cam.far = 160.0
	play_cam.current = false
	root.add_child(play_cam)
	play_cam.look_at_from_position(Vector3(0.0, 26.0, 33.6), Vector3(0.0, 0.95, -0.4), Vector3.UP)

# ==============================================================================
# TERRAIN, WATER & ZERO-CLIP HD-2D SPRITE3D HELPERS
# ==============================================================================
func _load_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	# Prefer external imported Resource so sunmeadow_village.tscn saves compact ext_resource refs (~1-2MB instead of 52MB!)
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path) as Texture2D
		if loaded != null:
			_tex_cache[res_path] = loaded
			return loaded
	var abs_path := ProjectSettings.globalize_path(res_path)
	var img := Image.load_from_file(abs_path)
	if img == null:
		push_warning("[BuildSunmeadow HD-2D v3] Could not load image: %s" % res_path)
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[res_path] = tex
	return tex

func _make_tex_mat(key: String, tex_path: String, tint := Color.WHITE, uv_scale := Vector3(1, 1, 1), rough := 0.85, triplanar := false, world_triplanar := true) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	if tex_path != "":
		m.albedo_texture = _load_tex(tex_path)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.uv1_scale = uv_scale
		m.uv1_triplanar = triplanar
		m.uv1_world_triplanar = world_triplanar if triplanar else false
	_mat_cache[key] = m
	return m

var _bottom_pad_cache: Dictionary = {}
var _ao_mat_cache: StandardMaterial3D = null
var _vcol_shadow_mat_cache: StandardMaterial3D = null
var _grass_tuft_mat_cache: StandardMaterial3D = null

const ORTHO_DZ_PER_DY := 34.0 / 25.05

func _get_ao_shadow_mat() -> StandardMaterial3D:
	if _ao_mat_cache != null:
		return _ao_mat_cache
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - smoothstep(0.18, 0.98, r), 0.0, 1.0)
			a = pow(a, 1.45) * 0.62
			img.set_pixel(x, y, Color(0.05, 0.07, 0.03, a))
	var ao_path := "res://assets/textures/contact_ao_soft.png"
	img.save_png(ProjectSettings.globalize_path(ao_path))
	var tex := ImageTexture.create_from_image(img)
	var m := StandardMaterial3D.new()
	m.albedo_texture = ResourceLoader.load(ao_path) if ResourceLoader.exists(ao_path) else tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ao_mat_cache = m
	return m

func _get_vcol_shadow_mat() -> StandardMaterial3D:
	if _vcol_shadow_mat_cache != null:
		return _vcol_shadow_mat_cache
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_vcol_shadow_mat_cache = m
	return m

func _get_grass_tuft_mat() -> StandardMaterial3D:
	if _grass_tuft_mat_cache != null:
		return _grass_tuft_mat_cache
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.92
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_grass_tuft_mat_cache = m
	return m

# Scans the sprite PNG bottom opaque silhouette and projects it along the exact orthographic camera ray
# onto the 3D terrain plane, producing a smooth array of local Vector2(gx, gz) ground-contact points!
func _extract_ground_contact_curve(tex: Texture2D, world_h: float, bottom_pad: int, flip_h: bool, tilt_x: float, seat_y: float, max_sy_frac: float, n_samples: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var img := tex.get_image()
	if img == null:
		return pts
	var w := img.get_width()
	var h := img.get_height()
	var px_size := world_h / maxf(1.0, float(h))
	var max_sy_world := world_h * max_sy_frac
	var tilt_rad := deg_to_rad(absf(tilt_x))
	var cos_t := cos(tilt_rad)
	var sin_t := sin(tilt_rad)

	var raw_pts: Array[Vector2] = []
	for i in range(n_samples):
		var u := (float(i) + 0.5) / float(n_samples)
		var px_x := clampi(int(round(u * float(w - 1))), 0, w - 1)
		var sample_x := (w - 1 - px_x) if flip_h else px_x
		var lowest_y := -1
		for py_y in range(h - 1, -1, -1):
			if img.get_pixel(sample_x, py_y).a >= 0.52:
				lowest_y = py_y
				break
		if lowest_y < 0:
			continue
		var sy_px := float((h - 1 - bottom_pad) - lowest_y)
		var sy_world := maxf(0.0, sy_px * px_size)
		if sy_world > max_sy_world:
			continue
		var sx_world := (float(px_x) - float(w) * 0.5) * px_size
		var py_3d := seat_y + sy_world * cos_t
		var pz_3d := -sy_world * sin_t
		var gz := pz_3d - py_3d * ORTHO_DZ_PER_DY
		raw_pts.append(Vector2(sx_world, gz))

	if raw_pts.size() < 2:
		return raw_pts

	# 3-tap light smoothing so pixel stairs become a natural ground curve
	for i in range(raw_pts.size()):
		if i == 0 or i == raw_pts.size() - 1:
			pts.append(raw_pts[i])
		else:
			var avg_z := (raw_pts[i - 1].y + raw_pts[i].y * 2.0 + raw_pts[i + 1].y) * 0.25
			pts.append(Vector2(raw_pts[i].x, avg_z))
	return pts

func _add_terrain_ribbon(parent: Node3D, node_name: String, pos_xz: Vector2, gy: float, curve: Array[Vector2], inner_offset: Vector2, outer_offset: Vector2, c_inner: Color, c_mid: Color, c_outer: Color, y_lift: float) -> void:
	if curve.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := curve.size()
	for i in range(n - 1):
		var a: Vector2 = curve[i]
		var b: Vector2 = curve[i + 1]
		var a_in := a + inner_offset
		var b_in := b + inner_offset
		var a_out := a + outer_offset
		var b_out := b + outer_offset

		# Soft end-cap fade at the very left/right ends so corners never clip sharply
		var fa := 0.35 if i == 0 else 1.0
		var fb := 0.35 if (i + 1 == n - 1) else 1.0
		var ci_a := Color(c_inner.r, c_inner.g, c_inner.b, c_inner.a * fa)
		var ci_b := Color(c_inner.r, c_inner.g, c_inner.b, c_inner.a * fb)
		var cm_a := Color(c_mid.r, c_mid.g, c_mid.b, c_mid.a * fa)
		var cm_b := Color(c_mid.r, c_mid.g, c_mid.b, c_mid.a * fb)
		var co_a := Color(c_outer.r, c_outer.g, c_outer.b, c_outer.a * fa)
		var co_b := Color(c_outer.r, c_outer.g, c_outer.b, c_outer.a * fb)

		var va_in := Vector3(a_in.x, height_at(pos_xz.x + a_in.x, pos_xz.y + a_in.y) - gy + y_lift, a_in.y)
		var vb_in := Vector3(b_in.x, height_at(pos_xz.x + b_in.x, pos_xz.y + b_in.y) - gy + y_lift, b_in.y)
		var va_m := Vector3(a.x, height_at(pos_xz.x + a.x, pos_xz.y + a.y) - gy + y_lift, a.y)
		var vb_m := Vector3(b.x, height_at(pos_xz.x + b.x, pos_xz.y + b.y) - gy + y_lift, b.y)
		var va_out := Vector3(a_out.x, height_at(pos_xz.x + a_out.x, pos_xz.y + a_out.y) - gy + y_lift, a_out.y)
		var vb_out := Vector3(b_out.x, height_at(pos_xz.x + b_out.x, pos_xz.y + b_out.y) - gy + y_lift, b_out.y)

		# Inner band (in -> mid)
		st.set_color(ci_a); st.add_vertex(va_in)
		st.set_color(ci_b); st.add_vertex(vb_in)
		st.set_color(cm_b); st.add_vertex(vb_m)
		st.set_color(ci_a); st.add_vertex(va_in)
		st.set_color(cm_b); st.add_vertex(vb_m)
		st.set_color(cm_a); st.add_vertex(va_m)

		# Outer feathered band (mid -> out)
		st.set_color(cm_a); st.add_vertex(va_m)
		st.set_color(cm_b); st.add_vertex(vb_m)
		st.set_color(co_b); st.add_vertex(vb_out)
		st.set_color(cm_a); st.add_vertex(va_m)
		st.set_color(co_b); st.add_vertex(vb_out)
		st.set_color(co_a); st.add_vertex(va_out)

	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = _get_vcol_shadow_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# Terrain-conforming soft oval decal (used for tree canopy shade pools on sloped hills!)
func _add_terrain_oval_shadow(parent: Node3D, node_name: String, pos_xz: Vector2, gy: float, center_off: Vector2, rad_x: float, rad_z: float, col: Color, y_lift: float) -> void:
	var segs := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_y := height_at(pos_xz.x + center_off.x, pos_xz.y + center_off.y) - gy + y_lift
	var vc := Vector3(center_off.x, c_y, center_off.y)
	var col_mid := Color(col.r, col.g, col.b, col.a * 0.55)
	var col_out := Color(col.r, col.g, col.b, 0.0)
	for i in range(segs):
		var a0 := float(i) / float(segs) * TAU
		var a1 := float(i + 1) / float(segs) * TAU
		var m0 := center_off + Vector2(cos(a0) * rad_x * 0.55, sin(a0) * rad_z * 0.55)
		var m1 := center_off + Vector2(cos(a1) * rad_x * 0.55, sin(a1) * rad_z * 0.55)
		var o0 := center_off + Vector2(cos(a0) * rad_x, sin(a0) * rad_z)
		var o1 := center_off + Vector2(cos(a1) * rad_x, sin(a1) * rad_z)

		var vm0 := Vector3(m0.x, height_at(pos_xz.x + m0.x, pos_xz.y + m0.y) - gy + y_lift, m0.y)
		var vm1 := Vector3(m1.x, height_at(pos_xz.x + m1.x, pos_xz.y + m1.y) - gy + y_lift, m1.y)
		var vo0 := Vector3(o0.x, height_at(pos_xz.x + o0.x, pos_xz.y + o0.y) - gy + y_lift, o0.y)
		var vo1 := Vector3(o1.x, height_at(pos_xz.x + o1.x, pos_xz.y + o1.y) - gy + y_lift, o1.y)

		st.set_color(col); st.add_vertex(vc)
		st.set_color(col_mid); st.add_vertex(vm0)
		st.set_color(col_mid); st.add_vertex(vm1)

		st.set_color(col_mid); st.add_vertex(vm0)
		st.set_color(col_out); st.add_vertex(vo0)
		st.set_color(col_out); st.add_vertex(vo1)
		st.set_color(col_mid); st.add_vertex(vm0)
		st.set_color(col_out); st.add_vertex(vo1)
		st.set_color(col_mid); st.add_vertex(vm1)

	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = _get_vcol_shadow_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

# Adds subtle rooted meadow grass tufts right along the stone foundation / tree root contact seam!
func _add_rooted_grass_tufts(parent: Node3D, pos_xz: Vector2, gy: float, curve: Array[Vector2], is_tree: bool) -> void:
	if curve.size() < 2:
		return
	# Skip tufts inside cobblestone market plaza!
	if pos_xz.distance_to(Vector2(0.0, -1.2)) < 9.5 or (absf(pos_xz.x) < 5.0 and pos_xz.y > 0.0 and pos_xz.y < 9.0):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_col := Color(0.14, 0.30, 0.10)
	var tip_col := Color(0.32, 0.56, 0.18)
	var step := 1 if is_tree else 3
	var blade_count := 0
	for i in range(0, curve.size(), step):
		var p: Vector2 = curve[i]
		# Keep doorways clear on cottages (skip narrow band near x = +0.5..+2.2 on front side)
		if not is_tree and p.x > 0.25 and p.x < 2.25 and p.y > -0.6:
			continue
		var wx := pos_xz.x + p.x
		var wz := pos_xz.y + p.y + 0.08
		var wy := height_at(wx, wz) - gy
		for b in range(3):
			var ox := (float(b) - 1.0) * 0.14 + _rng.randf_range(-0.06, 0.06)
			var oz := _rng.randf_range(-0.06, 0.08)
			var bh := _rng.randf_range(0.16, 0.28)
			var bw := 0.075
			var lean_x := (float(b) - 1.0) * 0.09
			var bx := p.x + ox
			var bz := p.y + 0.08 + oz
			var v0 := Vector3(bx - bw, wy - 0.02, bz)
			var v1 := Vector3(bx + bw, wy - 0.02, bz)
			var vt := Vector3(bx + lean_x, wy + bh, bz + 0.04)
			st.set_normal(Vector3(0.0, 0.5, 0.86))
			st.set_color(base_col); st.add_vertex(v0)
			st.set_color(base_col); st.add_vertex(v1)
			st.set_color(tip_col); st.add_vertex(vt)
			blade_count += 1
	if blade_count == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "RootedGrassTufts"
	mi.mesh = st.commit()
	mi.material_override = _get_grass_tuft_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _measure_bottom_pad_px(tex_path: String, tex: Texture2D) -> int:
	if _bottom_pad_cache.has(tex_path):
		return int(_bottom_pad_cache[tex_path])
	var img := tex.get_image()
	if img == null:
		_bottom_pad_cache[tex_path] = 0
		return 0
	var w := img.get_width()
	var h := img.get_height()
	var pad := 0
	var found := false
	for y in range(h - 1, -1, -1):
		for x in range(0, w, 2):
			if img.get_pixel(x, y).a >= 0.45:
				pad = (h - 1) - y
				found = true
				break
		if found:
			break
	_bottom_pad_cache[tex_path] = pad
	return pad

# Places a crisp hand-painted 2.5D Sprite3D ROOTED FIRMLY INTO the 3D terrain:
# - Samples minimum terrain elevation across footprint so sloped hills NEVER cause hovering!
# - Auto-trims transparent bottom padding and computes the EXACT silhouette ground-contact contour!
# - Builds terrain-conforming Contact AO Crease + cohesive NW Sun Cast Shadow + rooted grass tufts!
func _place_hd2d_sprite(parent: Node3D, sname: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h := false, col_size := Vector3.ZERO, tilt_x := -18.0) -> Node3D:
	var tex := _load_tex(tex_path)
	if tex == null:
		return null
	var is_building := ("house" in tex_path or "cottage" in tex_path or "guildhall" in tex_path or "lodge" in tex_path or "barn" in tex_path or "shed" in tex_path or "coop" in tex_path)
	var is_tree := ("tree" in tex_path or "pine" in tex_path or "oak" in tex_path)
	var is_horse_or_chicken := ("horse" in tex_path or "chicken" in tex_path)
	var is_lamp_or_post := ("lamp" in tex_path or "signpost" in tex_path or "notice-board" in tex_path or "clothesline" in tex_path)

	# Sample minimum terrain height across footprint so trees/boulders on northern slopes NEVER float!
	var sample_r := 0.95 if is_tree else (col_size.x * 0.34 if (is_building and col_size.x > 0.1) else 0.45)
	var gy := minf(
		height_at(pos_xz.x, pos_xz.y),
		minf(
			minf(height_at(pos_xz.x - sample_r, pos_xz.y), height_at(pos_xz.x + sample_r, pos_xz.y)),
			minf(height_at(pos_xz.x, pos_xz.y + sample_r * 0.55), height_at(pos_xz.x, pos_xz.y - sample_r * 0.45))
		)
	)

	var holder := Node3D.new()
	holder.name = sname
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var bottom_pad := _measure_bottom_pad_px(tex_path, tex)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = tex
	sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
	sp.centered = false
	# Shift down by exact transparent bottom padding so visible stone base / roots sit flush on ground!
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, -float(bottom_pad))
	sp.flip_h = flip_h
	sp.rotation_degrees = Vector3(tilt_x, 0.0, 0.0)
	# Plant foundations, trunks, bushes, and bases firmly into terrain!
	var is_boulder := ("boulder" in tex_path or "mooring" in tex_path or "outcrop" in tex_path)
	var seat_y := -0.22 if is_building else (-0.22 if is_tree else (-0.22 if is_boulder else (-0.06 if is_horse_or_chicken else -0.10)))
	sp.position = Vector3(0.0, seat_y, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.56
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sp)

	# Build EXACT pixel-silhouette grounded Contact Crease + NW Sun Cast Shadow on the 3D terrain!
	if is_building:
		var curve := _extract_ground_contact_curve(tex, world_h, bottom_pad, flip_h, tilt_x, seat_y, 0.34, 28)
		# 1. Deep Ground-Foundation Contact Occlusion Seam (sews stone base into grass & dirt!)
		_add_terrain_ribbon(
			holder, "FoundationContactAO", pos_xz, gy, curve,
			Vector2(0.0, -0.80), Vector2(0.0, 0.46),
			Color(0.03, 0.04, 0.02, 0.64),
			Color(0.02, 0.03, 0.01, 0.78),
			Color(0.03, 0.04, 0.02, 0.0),
			0.028
		)
		# 2. Cohesive NW Sun Cast Shadow stretching directly from the stone foundation (matching Hero's sun angle!)
		var sh_len := clampf(world_h * 0.36, 2.0, 3.8)
		_add_terrain_ribbon(
			holder, "BuildingSunShadow", pos_xz, gy, curve,
			Vector2(0.0, -0.15), Vector2(-sh_len * 0.68, -sh_len * 0.88),
			Color(0.03, 0.06, 0.03, 0.50),
			Color(0.03, 0.06, 0.03, 0.36),
			Color(0.03, 0.06, 0.03, 0.0),
			0.020
		)
		# 3. Subtle meadow grass blades growing right against the stone foundation seam
		_add_rooted_grass_tufts(holder, pos_xz, gy, curve, false)
	elif is_tree:
		var root_curve := _extract_ground_contact_curve(tex, world_h, bottom_pad, flip_h, tilt_x, seat_y, 0.14, 18)
		# 1. Tight dark root-collar crease anchoring bark directly into soil/grass
		_add_terrain_ribbon(
			holder, "RootContactAO", pos_xz, gy, root_curve,
			Vector2(0.0, -0.48), Vector2(0.0, 0.36),
			Color(0.02, 0.04, 0.01, 0.66),
			Color(0.02, 0.03, 0.01, 0.80),
			Color(0.02, 0.04, 0.01, 0.0),
			0.028
		)
		# 2. Broad terrain-conforming canopy shade pool cast toward NW!
		_add_terrain_oval_shadow(
			holder, "TreeCanopyShadow", pos_xz, gy,
			Vector2(-world_h * 0.15, -world_h * 0.14),
			world_h * 0.36, world_h * 0.24,
			Color(0.03, 0.06, 0.03, 0.48), 0.020
		)
		# 3. Subtle grass blades hugging the tree roots
		_add_rooted_grass_tufts(holder, pos_xz, gy, root_curve, true)
	elif is_lamp_or_post:
		var post_curve := _extract_ground_contact_curve(tex, world_h, bottom_pad, flip_h, tilt_x, seat_y, 0.16, 12)
		_add_terrain_ribbon(
			holder, "PostContactAO", pos_xz, gy, post_curve,
			Vector2(0.0, -0.24), Vector2(0.0, 0.24),
			Color(0.03, 0.04, 0.02, 0.62),
			Color(0.02, 0.03, 0.01, 0.74),
			Color(0.03, 0.04, 0.02, 0.0),
			0.026
		)
		_add_terrain_ribbon(
			holder, "PostSunShadow", pos_xz, gy, post_curve,
			Vector2(0.0, -0.05), Vector2(-world_h * 0.38, -world_h * 0.48),
			Color(0.03, 0.05, 0.03, 0.44),
			Color(0.03, 0.05, 0.03, 0.30),
			Color(0.03, 0.05, 0.03, 0.0),
			0.020
		)
	else:
		# Fountain, Waystone, Stalls, Cart, Benches, Bushes, Boulders, Barrels, Horses, Chickens
		var max_f := 0.30 if ("fountain" in tex_path or "stall" in tex_path or "cart" in tex_path or "waystone" in tex_path) else 0.22
		var n_samp := 22 if ("fountain" in tex_path or "stall" in tex_path) else 14
		var prop_curve := _extract_ground_contact_curve(tex, world_h, bottom_pad, flip_h, tilt_x, seat_y, max_f, n_samp)
		_add_terrain_ribbon(
			holder, "PropContactAO", pos_xz, gy, prop_curve,
			Vector2(0.0, -0.42), Vector2(0.0, 0.30),
			Color(0.03, 0.04, 0.02, 0.62),
			Color(0.02, 0.03, 0.01, 0.76),
			Color(0.03, 0.04, 0.02, 0.0),
			0.026
		)
		var sh_p := clampf(world_h * 0.34, 0.50, 2.2)
		_add_terrain_ribbon(
			holder, "PropSunShadow", pos_xz, gy, prop_curve,
			Vector2(0.0, -0.08), Vector2(-sh_p * 0.65, -sh_p * 0.82),
			Color(0.03, 0.06, 0.03, 0.46),
			Color(0.03, 0.06, 0.03, 0.32),
			Color(0.03, 0.06, 0.03, 0.0),
			0.019
		)

	if col_size != Vector3.ZERO:
		var sb := StaticBody3D.new()
		sb.name = "Collider"
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = col_size
		cs.shape = bs
		sb.position = Vector3(0.0, col_size.y * 0.5, -col_size.z * 0.22)
		sb.add_child(cs)
		holder.add_child(sb)

	return holder

func _build_terrain(root: Node3D, splat_tex: ImageTexture) -> void:
	var nx := 152
	var nz := 128
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var verts: Array[Vector3] = []
	verts.resize((nx + 1) * (nz + 1))
	for iz in range(nz + 1):
		var z := WORLD_MIN_Z + float(iz) / float(nz) * WORLD_D
		for ix in range(nx + 1):
			var x := WORLD_MIN_X + float(ix) / float(nx) * WORLD_W
			verts[iz * (nx + 1) + ix] = Vector3(x, height_at(x, z), z)

	for iz in range(nz):
		for ix in range(nx):
			var i00 := iz * (nx + 1) + ix
			var i10 := i00 + 1
			var i01 := (iz + 1) * (nx + 1) + ix
			var i11 := i01 + 1
			st.set_uv(Vector2(float(ix) / float(nx), float(iz) / float(nz))); st.add_vertex(verts[i00])
			st.set_uv(Vector2(float(ix + 1) / float(nx), float(iz) / float(nz))); st.add_vertex(verts[i10])
			st.set_uv(Vector2(float(ix + 1) / float(nx), float(iz + 1) / float(nz))); st.add_vertex(verts[i11])
			st.set_uv(Vector2(float(ix) / float(nx), float(iz) / float(nz))); st.add_vertex(verts[i00])
			st.set_uv(Vector2(float(ix + 1) / float(nx), float(iz + 1) / float(nz))); st.add_vertex(verts[i11])
			st.set_uv(Vector2(float(ix) / float(nx), float(iz + 1) / float(nz))); st.add_vertex(verts[i01])

	st.generate_normals()
	var mesh := st.commit()

	var shader := load("res://shaders/terrain_concept1.gdshader") as Shader
	var smat := ShaderMaterial.new()
	smat.shader = shader
	smat.set_shader_parameter("splat_map", splat_tex)
	smat.set_shader_parameter("tex_grass", _load_tex("res://assets/textures/tex-meadow-grass.jpg"))
	smat.set_shader_parameter("tex_cobble", _load_tex("res://assets/textures/tex-cobble.jpg"))
	smat.set_shader_parameter("tex_dirt", _load_tex("res://assets/textures/tex-trodden-earth.jpg"))
	smat.set_shader_parameter("tex_bank", _load_tex("res://assets/textures/tex-forest-moss.jpg"))
	smat.set_shader_parameter("world_min", Vector2(WORLD_MIN_X, WORLD_MIN_Z))
	smat.set_shader_parameter("world_size", Vector2(WORLD_W, WORLD_D))

	var mi := MeshInstance3D.new()
	mi.name = "TerrainMesh"
	mi.mesh = mesh
	mi.material_override = smat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)

	var body := StaticBody3D.new()
	body.name = "TerrainCollision"
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
	mi.add_child(body)

func _build_river_water(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 110
	var ribbon_half_w := 4.4
	for i in range(steps):
		var x0 := WORLD_MIN_X + float(i) / float(steps) * WORLD_W
		var x1 := WORLD_MIN_X + float(i + 1) / float(steps) * WORLD_W
		var z0 := river_z_at(x0)
		var z1 := river_z_at(x1)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(x0 * 0.1, 0.0)); st.add_vertex(Vector3(x0, WATER_Y, z0 - ribbon_half_w))
		st.set_uv(Vector2(x1 * 0.1, 0.0)); st.add_vertex(Vector3(x1, WATER_Y, z1 - ribbon_half_w))
		st.set_uv(Vector2(x1 * 0.1, 1.0)); st.add_vertex(Vector3(x1, WATER_Y, z1 + ribbon_half_w))
		st.set_uv(Vector2(x0 * 0.1, 0.0)); st.add_vertex(Vector3(x0, WATER_Y, z0 - ribbon_half_w))
		st.set_uv(Vector2(x1 * 0.1, 1.0)); st.add_vertex(Vector3(x1, WATER_Y, z1 + ribbon_half_w))
		st.set_uv(Vector2(x0 * 0.1, 1.0)); st.add_vertex(Vector3(x0, WATER_Y, z0 + ribbon_half_w))

	var mesh := st.commit()
	var wshader := load("res://shaders/river_water.gdshader") as Shader
	var wmat := ShaderMaterial.new()
	wmat.shader = wshader
	wmat.set_shader_parameter("tex_water", _load_tex("res://assets/textures/tex-water-storybook.jpg"))

	var water := MeshInstance3D.new()
	water.name = "RiverWater"
	water.mesh = mesh
	water.material_override = wmat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(water)

func _add_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO, with_collision := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _add_cyl(parent: Node3D, node_name: String, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs := 14, rot_deg := Vector3.ZERO, with_collision := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = maxf(r_top, r_bot)
		sh.height = h
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

# ==============================================================================
# ALL 11 HAND-PAINTED CONCEPT 1 BUILDINGS (Wide Clean Spacing, Zero Overlaps!)
# ==============================================================================
func _build_all_11_buildings(parent: Node3D) -> void:
	# 1. Wildbound Guildhall (NW Plaza — front stone steps at (-10.0, -13.6))
	_place_hd2d_sprite(parent, "WildboundGuildhall", "res://assets/sprites/prop-guildhall-c1.png", Vector2(-12.6, -14.2), 11.2, false, Vector3(8.5, 5.0, 5.2))
	# 2. Sanctuary Lodge (NE Plaza — front stone steps at (+10.0, -13.6))
	_place_hd2d_sprite(parent, "SanctuaryLodge", "res://assets/sprites/prop-lodge-c1.png", Vector2(12.6, -14.2), 10.8, false, Vector3(8.2, 5.0, 5.2))
	# 3. Outfitter Supply Shop (West Plaza — cleanly north of West Road, door at (-15.5, -1.6))
	_place_hd2d_sprite(parent, "OutfitterShop", "res://assets/sprites/prop-cottage-blue-c1.png", Vector2(-17.4, -1.8), 7.8, false, Vector3(5.4, 3.6, 4.0))
	# 4. Baker Talia's Hearth Bakery (East Plaza — cleanly north of East Road, door at (+15.5, -1.6))
	_place_hd2d_sprite(parent, "TaliaBakery", "res://assets/sprites/prop-house-redtile-front.png", Vector2(17.4, -1.8), 7.5, false, Vector3(5.6, 3.6, 4.0))
	# 5. Your Home Cottage (Upper-West — 11.4m north & 9.4m west of Outfitter Shop, ZERO roof overlap!)
	_place_hd2d_sprite(parent, "YourHomeCottage", "res://assets/sprites/prop-house-thatch-left.png", Vector2(-26.8, -13.2), 7.6, true, Vector3(5.4, 3.4, 3.8))
	# 6. Carpenter Rowan's Cottage (Mid-West — door at (-32.4, -4.0))
	_place_hd2d_sprite(parent, "RowanCottage", "res://assets/sprites/prop-house-shingle-right.png", Vector2(-34.6, -4.2), 7.6, false, Vector3(5.4, 3.4, 3.8))
	# 7. Kael's Family Cottage (Lower-West — door at (-29.2, 6.2))
	_place_hd2d_sprite(parent, "KaelCottage", "res://assets/sprites/prop-house-thatch-left.png", Vector2(-31.2, 6.2), 7.6, true, Vector3(5.4, 3.4, 3.8))
	# 8. Keeper Orin's Lore Cottage (Upper-East — cleanly north-east of Talia's Bakery & apple tree!)
	_place_hd2d_sprite(parent, "OrinCottage", "res://assets/sprites/prop-house-thatch-left.png", Vector2(26.6, -15.4), 7.6, false, Vector3(5.4, 3.4, 3.8))
	# 9. Herbalist Fern's Cottage (Mid-East — unobstructed front path at (+33.0, -6.6)!)
	_place_hd2d_sprite(parent, "FernCottage", "res://assets/sprites/prop-house-thatch-left.png", Vector2(35.0, -6.8), 7.6, false, Vector3(5.4, 3.4, 3.8))
	# 10. Miller Pip's Cottage (Lower-East — clean front path at (+31.8, 5.2)!)
	_place_hd2d_sprite(parent, "PipCottage", "res://assets/sprites/prop-house-mossstone-left.png", Vector2(34.0, 5.2), 7.4, false, Vector3(5.4, 3.4, 3.8))
	# 11. Sunmeadow Red Timber Barn (SW Farmlands — flush on grass, zero bottom clipping!)
	_place_hd2d_sprite(parent, "SunmeadowRedBarn", "res://assets/sprites/prop-barn-red.png", Vector2(-18.5, 22.8), 9.2, false, Vector3(7.4, 4.5, 5.0))

# ==============================================================================
# HAND-PAINTED MARKET SQUARE (Open NW/NE Corridors to Guildhall & Sanctuary!)
# ==============================================================================
func _build_market_square(parent: Node3D) -> void:
	# 1. Tiered Stone Fountain at (0, -0.8) with SOLID cylinder collision & LIVE ANIMATED WATER SPRAY!
	var ftn := _place_hd2d_sprite(parent, "CentralFountain", "res://assets/sprites/prop-fountain-25d.png", Vector2(0.0, -0.8), 5.0, false, Vector3.ZERO, -20.0)
	if ftn:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 2.4
		sh.height = 2.2
		cs.shape = sh
		sb.position = Vector3(0.0, 1.1, -0.4)
		sb.add_child(cs)
		ftn.add_child(sb)

		# Live Animated Hand-Painted Fountain Water Shader (continuous pouring waterfalls + concentric basin ripples + caustics — ZERO hopping balls!)
		var f_sp := ftn.get_node_or_null("Sprite") as Sprite3D
		if f_sp != null and f_sp.texture != null:
			var f_shader := load("res://shaders/fountain_water_25d.gdshader") as Shader
			if f_shader != null:
				var f_smat := ShaderMaterial.new()
				f_smat.shader = f_shader
				f_smat.set_shader_parameter("sprite_tex", f_sp.texture)
				f_smat.set_shader_parameter("alpha_scissor", 0.45)
				f_sp.material_override = f_smat

	# 2. 4 Inward-Facing Hand-Painted Benches around the Fountain
	_place_hd2d_sprite(parent, "BenchNorth", "res://assets/sprites/prop-bench.png", Vector2(0.0, -5.0), 1.85, false, Vector3(2.0, 1.0, 0.8), -20.0)
	_place_hd2d_sprite(parent, "BenchSouth", "res://assets/sprites/prop-bench-north.png", Vector2(0.0, 2.7), 1.85, false, Vector3(2.0, 1.0, 0.8), -20.0)
	_place_hd2d_sprite(parent, "BenchWest", "res://assets/sprites/prop-bench-east.png", Vector2(-4.2, -1.2), 2.0, false, Vector3(0.9, 1.0, 1.8), -20.0)
	_place_hd2d_sprite(parent, "BenchEast", "res://assets/sprites/prop-bench-east.png", Vector2(4.2, -1.2), 2.0, true, Vector3(0.9, 1.0, 1.8), -20.0)

	# 3. 5 Market Stalls & Produce Cart — positioned to leave WIDE OPEN NW & NE walkways to Guildhall & Sanctuary!
	_place_hd2d_sprite(parent, "StallBlueNW", "res://assets/sprites/prop-market-stall.png", Vector2(-7.1, -2.2), 3.5, false, Vector3(2.4, 2.0, 1.4))
	_place_hd2d_sprite(parent, "StallRedNNW", "res://assets/sprites/prop-stall-striped.png", Vector2(-3.3, -7.2), 3.5, false, Vector3(2.4, 2.0, 1.4))
	_place_hd2d_sprite(parent, "StallGreenNNE", "res://assets/sprites/prop-stall-green.png", Vector2(3.3, -7.2), 3.5, true, Vector3(2.4, 2.0, 1.4))
	_place_hd2d_sprite(parent, "StallCreamNE", "res://assets/sprites/prop-market-stall.png", Vector2(7.1, -2.2), 3.5, true, Vector3(2.4, 2.0, 1.4))
	_place_hd2d_sprite(parent, "ProduceCartSW", "res://assets/sprites/prop-cart-stall.png", Vector2(-5.4, 4.2), 3.1, false, Vector3(2.0, 1.6, 1.2))

	# 4. Waystone Obelisk on the Southern Peninsula
	var ws := _place_hd2d_sprite(parent, "WaystoneObelisk", "res://assets/sprites/prop-waystone.png", Vector2(0.0, 7.6), 3.9, false, Vector3(1.6, 2.8, 1.4))
	if ws:
		var wlight := OmniLight3D.new()
		wlight.position = Vector3(0, 2.2, 0.8)
		wlight.light_color = Color(0.38, 0.85, 1.0)
		wlight.light_energy = 0.85
		wlight.omni_range = 6.5
		ws.add_child(wlight)

	# 5. 10 Streetlamps around Center Market Square & Gateways with REAL Nighttime Warm Lantern Glows!
	var lamp_pts := [
		[Vector2(-8.0, -0.6), false],
		[Vector2(8.0, -0.6), true],
		[Vector2(-6.6, 3.0), false],
		[Vector2(6.6, 3.0), true],
		[Vector2(-3.8, 7.8), false],
		[Vector2(3.8, 7.8), true],
		[Vector2(-5.4, -5.6), false],
		[Vector2(5.4, -5.6), true],
		[Vector2(-2.6, -9.2), false],
		[Vector2(2.6, -9.2), true],
	]
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(1.0, 0.82, 0.36, 0.36)
	halo_mat.emission_enabled = true
	halo_mat.emission = Color(1.0, 0.74, 0.24)
	halo_mat.emission_energy_multiplier = 1.9
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var halo_sphere := SphereMesh.new()
	halo_sphere.radius = 0.12; halo_sphere.height = 0.24; halo_sphere.radial_segments = 10; halo_sphere.rings = 6

	for i in range(lamp_pts.size()):
		var lp: Array = lamp_pts[i]
		var is_flip: bool = bool(lp[1])
		var lnode := _place_hd2d_sprite(parent, "Lamp%d" % i, "res://assets/sprites/prop-lamp.png", lp[0], 3.3, is_flip)
		if lnode:
			var lantern_x := -0.42 if is_flip else 0.42
			var llight := OmniLight3D.new()
			llight.name = "LampGlowLight"
			llight.position = Vector3(lantern_x, 2.35, 0.25)
			llight.light_color = Color(1.0, 0.76, 0.36)
			llight.light_energy = 0.0 # Automatically blooms warmly at Dusk & Night!
			llight.omni_range = 9.2
			llight.omni_attenuation = 1.20
			lnode.add_child(llight)

			var halo := MeshInstance3D.new()
			halo.name = "LampFlameHalo"
			halo.mesh = halo_sphere
			halo.material_override = halo_mat
			halo.position = Vector3(lantern_x, 2.02, 0.14)
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			halo.visible = false
			lnode.add_child(halo)

	# South-Facing Sunmeadow Daily Quest Notice Board tucked in the open lawn north of the red market stall!
	_place_hd2d_sprite(parent, "NoticeBoard", "res://assets/sprites/prop-notice-board-south.png", Vector2(-4.5, -13.2), 2.45, false, Vector3(1.8, 1.8, 0.7), -20.0)
	_place_hd2d_sprite(parent, "SignpostE", "res://assets/sprites/prop-signpost.png", Vector2(10.8, 4.8), 2.1, false)

# ==============================================================================
# TWIN ANGLED 3D ARCHED STONE BRIDGES (+-42 deg, SEAMLESS SINGLE-MESH — ZERO Z-FIGHTING/BLUR!)
# ==============================================================================
func _add_quad_st(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2) -> void:
	st.set_uv(uv0); st.add_vertex(p0)
	st.set_uv(uv1); st.add_vertex(p1)
	st.set_uv(uv2); st.add_vertex(p2)
	st.set_uv(uv0); st.add_vertex(p0)
	st.set_uv(uv2); st.add_vertex(p2)
	st.set_uv(uv3); st.add_vertex(p3)

func _build_arched_bridge(parent: Node3D, bname: String, pos: Vector3, rot_y_deg: float) -> void:
	var br := Node3D.new()
	br.name = bname
	br.position = Vector3(pos.x, 0.0, pos.z)
	br.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(br)

	# Crisp Anisotropic Non-Triplanar Materials (zero swimming/blur under orthographic camera motion or zoom!)
	var mat_stone := _make_tex_mat("bridge_stone_crisp", "res://assets/textures/tex-fieldstone.jpg", Color(0.84, 0.80, 0.73), Vector3(1.0, 1.0, 1.0), 0.92, false, false)
	var mat_plank := _make_tex_mat("bridge_plank_crisp", "res://assets/textures/tex-bridge-planks.jpg", Color(0.96, 0.90, 0.82), Vector3(1.0, 1.0, 1.0), 0.88, false, false)
	var mat_rail := _make_tex_mat("bridge_rail_crisp", "res://assets/textures/tex-wood-timber.jpg", Color(0.78, 0.68, 0.56), Vector3(1.0, 1.0, 1.0), 0.88, false, false)

	var span := 9.2
	var deck_w := 2.75
	var hw := deck_w * 0.5
	var arch_h := 1.15
	var deck_thick := 0.24
	var apron_len := 1.45

	# 1. CONTINUOUS SINGLE-MESH WOODEN PLANK DECK + SEAMLESS CURVED LANDING APRONS (ZERO overlapping boxes!)
	var deck_pts: Array[Vector2] = [] # (x, y_top)
	for r_i in range(3):
		var rt := float(r_i) / 3.0
		var rx := -span * 0.5 - apron_len * (1.0 - rt)
		var ry := lerpf(-0.18, 0.14, rt)
		deck_pts.append(Vector2(rx, ry))
	var arch_segs := 20
	for i in range(arch_segs + 1):
		var t := float(i) / float(arch_segs)
		var ax := (t - 0.5) * span
		var ay := sin(t * PI) * arch_h + 0.14
		deck_pts.append(Vector2(ax, ay))
	for r_i in range(1, 4):
		var rt := float(r_i) / 3.0
		var rx := span * 0.5 + apron_len * rt
		var ry := lerpf(0.14, -0.18, rt)
		deck_pts.append(Vector2(rx, ry))

	var st_deck := SurfaceTool.new()
	st_deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arc_s := 0.0
	for i in range(deck_pts.size() - 1):
		var a := deck_pts[i]
		var b := deck_pts[i + 1]
		var seg_d := a.distance_to(b)
		var u0 := arc_s * 0.42
		var u1 := (arc_s + seg_d) * 0.42
		arc_s += seg_d
		_add_quad_st(
			st_deck,
			Vector3(a.x, a.y, -hw), Vector3(b.x, b.y, -hw), Vector3(b.x, b.y, hw), Vector3(a.x, a.y, hw),
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.15), Vector2(u0, 1.15)
		)
		_add_quad_st(
			st_deck,
			Vector3(a.x, a.y, hw), Vector3(b.x, b.y, hw), Vector3(b.x, b.y - deck_thick, hw), Vector3(a.x, a.y - deck_thick, hw),
			Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.16), Vector2(u0, 0.16)
		)
		_add_quad_st(
			st_deck,
			Vector3(b.x, b.y, -hw), Vector3(a.x, a.y, -hw), Vector3(a.x, a.y - deck_thick, -hw), Vector3(b.x, b.y - deck_thick, -hw),
			Vector2(u1, 0.0), Vector2(u0, 0.0), Vector2(u0, 0.16), Vector2(u1, 0.16)
		)
	st_deck.generate_normals()
	var deck_mesh := st_deck.commit()

	var deck_mi := MeshInstance3D.new()
	deck_mi.name = "BridgeDeckMesh"
	deck_mi.mesh = deck_mesh
	deck_mi.material_override = mat_plank
	deck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	br.add_child(deck_mi)

	var deck_col_body := StaticBody3D.new()
	deck_col_body.name = "BridgeDeckCollision"
	var deck_cs := CollisionShape3D.new()
	deck_cs.shape = deck_mesh.create_trimesh_shape()
	deck_col_body.add_child(deck_cs)
	br.add_child(deck_col_body)

	# 2. CONTINUOUS SINGLE-MESH ARCHED STONE SIDE WALLS (ZERO overlapping stone boxes!)
	var st_stone := SurfaceTool.new()
	st_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_t := 0.36
	for sz_v in [-1.0, 1.0]:
		var sz: float = float(sz_v)
		var z_in := sz * (hw - 0.02)
		var z_out := sz * (hw + wall_t)
		var z0 := minf(z_in, z_out)
		var z1 := maxf(z_in, z_out)
		var s_arc := 0.0
		for i in range(arch_segs):
			var t0 := float(i) / float(arch_segs)
			var t1 := float(i + 1) / float(arch_segs)
			var x0 := (t0 - 0.5) * span
			var x1 := (t1 - 0.5) * span
			var y0_top := sin(t0 * PI) * arch_h + 0.16
			var y1_top := sin(t1 * PI) * arch_h + 0.16
			var y0_bot := -1.85 if (t0 < 0.16 or t0 > 0.84) else (sin(t0 * PI) * (arch_h - 0.28) - 0.38)
			var y1_bot := -1.85 if (t1 < 0.16 or t1 > 0.84) else (sin(t1 * PI) * (arch_h - 0.28) - 0.38)
			var seg_w := absf(x1 - x0)
			var u0 := s_arc * 0.45
			var u1 := (s_arc + seg_w) * 0.45
			s_arc += seg_w
			var v_bot0 := (y0_top - y0_bot) * 0.45
			var v_bot1 := (y1_top - y1_bot) * 0.45
			_add_quad_st(
				st_stone,
				Vector3(x0, y0_top, z0), Vector3(x1, y1_top, z0), Vector3(x1, y1_top, z1), Vector3(x0, y0_top, z1),
				Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.20), Vector2(u0, 0.20)
			)
			_add_quad_st(
				st_stone,
				Vector3(x0, y0_top, z1), Vector3(x1, y1_top, z1), Vector3(x1, y1_bot, z1), Vector3(x0, y0_bot, z1),
				Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, v_bot1), Vector2(u0, v_bot0)
			)
			_add_quad_st(
				st_stone,
				Vector3(x1, y1_top, z0), Vector3(x0, y0_top, z0), Vector3(x0, y0_bot, z0), Vector3(x1, y1_bot, z0),
				Vector2(u1, 0.0), Vector2(u0, 0.0), Vector2(u0, v_bot0), Vector2(u1, v_bot1)
			)
	st_stone.generate_normals()
	var stone_mi := MeshInstance3D.new()
	stone_mi.name = "BridgeStoneWalls"
	stone_mi.mesh = st_stone.commit()
	stone_mi.material_override = mat_stone
	stone_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	br.add_child(stone_mi)

	# 3. CONTINUOUS SINGLE-MESH CURVED TIMBER HANDRAILS (ZERO overlapping rail boxes!)
	var st_rail := SurfaceTool.new()
	st_rail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rail_specs := [[0.96, 0.075], [0.55, 0.050]]
	for rs in rail_specs:
		var rh: float = float(rs[0])
		var rt: float = float(rs[1])
		for sz_v in [-1.0, 1.0]:
			var sz: float = float(sz_v)
			var rz := sz * (hw + 0.06)
			var r_arc := 0.0
			for i in range(arch_segs):
				var t0 := float(i) / float(arch_segs)
				var t1 := float(i + 1) / float(arch_segs)
				var x0 := (t0 - 0.5) * span
				var x1 := (t1 - 0.5) * span
				var y0 := sin(t0 * PI) * arch_h + rh
				var y1 := sin(t1 * PI) * arch_h + rh
				var seg_d := Vector2(x1 - x0, y1 - y0).length()
				var u0 := r_arc * 0.55
				var u1 := (r_arc + seg_d) * 0.55
				r_arc += seg_d
				_add_quad_st(
					st_rail,
					Vector3(x0, y0 + rt, rz - rt), Vector3(x1, y1 + rt, rz - rt), Vector3(x1, y1 + rt, rz + rt), Vector3(x0, y0 + rt, rz + rt),
					Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.22), Vector2(u0, 0.22)
				)
				_add_quad_st(
					st_rail,
					Vector3(x0, y0 + rt, rz + rt), Vector3(x1, y1 + rt, rz + rt), Vector3(x1, y1 - rt, rz + rt), Vector3(x0, y0 - rt, rz + rt),
					Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 0.22), Vector2(u0, 0.22)
				)
				_add_quad_st(
					st_rail,
					Vector3(x1, y1 + rt, rz - rt), Vector3(x0, y0 + rt, rz - rt), Vector3(x0, y0 - rt, rz - rt), Vector3(x1, y1 - rt, rz - rt),
					Vector2(u1, 0.0), Vector2(u0, 0.0), Vector2(u0, 0.22), Vector2(u1, 0.22)
				)
	st_rail.generate_normals()
	var rail_mi := MeshInstance3D.new()
	rail_mi.name = "BridgeTimberRails"
	rail_mi.mesh = st_rail.commit()
	rail_mi.material_override = mat_rail
	rail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	br.add_child(rail_mi)

	# Continuous smooth invisible side guardrails so players stay cleanly centered on the deck and never clip sideways!
	for sz_v in [-1.0, 1.0]:
		var sz: float = float(sz_v)
		var gb := StaticBody3D.new()
		gb.name = "Guardrail_%d" % int(sz)
		var gcs := CollisionShape3D.new()
		var gbs := BoxShape3D.new()
		gbs.size = Vector3(span + 0.4, 2.6, 0.42)
		gcs.shape = gbs
		gb.position = Vector3(0.0, 1.2, sz * (hw + 0.18))
		gb.add_child(gcs)
		br.add_child(gb)

	for p_idx in range(7):
		var tp := float(p_idx) / 6.0
		var xp := (tp - 0.5) * span
		var yp := sin(tp * PI) * arch_h
		for sz in [-1.0, 1.0]:
			_add_box(br, "Post%d_%d" % [p_idx, int(sz)], Vector3(0.18, 1.05, 0.18), Vector3(xp, yp + 0.56, sz * (hw + 0.06)), mat_rail)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_cyl(br, "StonePier", 0.42, 0.48, 2.2, Vector3(sx * (span * 0.5 + 0.14), -0.45, sz * (hw + 0.20)), mat_stone, 10)

# ==============================================================================
# SOUTHERN FARMLANDS: CLEAN PASTURE FENCE, COOP OFF ROAD, HORSES, SHED & CROPS
# ==============================================================================
func _build_farmlands(parent: Node3D) -> void:
	# 1. Clean Complete Horse & Farmyard Pasture Fence (X=-26.5..-4.5, Z=23.2..33.5, East Gate at Z=25.5..28.5, ZERO overlap with Coop or Road!)
	_build_fence_run(parent, Vector3(-26.5, 0, 23.2), Vector3(-26.5, 0, 33.5))
	_build_fence_run(parent, Vector3(-26.5, 0, 33.5), Vector3(-4.5, 0, 33.5))
	_build_fence_run(parent, Vector3(-4.5, 0, 33.5), Vector3(-4.5, 0, 28.5))
	_build_fence_run(parent, Vector3(-4.5, 0, 25.5), Vector3(-4.5, 0, 23.2))
	_build_fence_run(parent, Vector3(-12.2, 0, 23.2), Vector3(-4.5, 0, 23.2))
	_build_fence_run(parent, Vector3(-26.5, 0, 23.2), Vector3(-22.2, 0, 23.2))

	# 1 Grazing Horse + 2 Natural Grazing Dairy Cows inside the pasture + Stacked Golden Hay Bales right with the cattle!
	_place_hd2d_sprite(parent, "Horse1", "res://assets/sprites/prop-horse-25d.png", Vector2(-22.2, 28.4), 2.42, false, Vector3.ZERO, -20.0)
	_place_hd2d_sprite(parent, "Cow1", "res://assets/sprites/prop-cow-stand-25d.png", Vector2(-17.4, 30.4), 2.15, true, Vector3.ZERO, -20.0)
	_place_hd2d_sprite(parent, "Cow2", "res://assets/sprites/prop-cow-graze-25d.png", Vector2(-13.4, 28.4), 2.02, false, Vector3.ZERO, -20.0)
	_place_hd2d_sprite(parent, "Haystack1", "res://assets/sprites/prop-haystack-25d.png", Vector2(-24.4, 24.5), 1.82, false, Vector3(2.0, 1.3, 1.3), -20.0)
	_place_hd2d_sprite(parent, "Haystack2", "res://assets/sprites/prop-haystack-25d.png", Vector2(-21.8, 24.2), 1.66, true, Vector3(1.8, 1.2, 1.2), -20.0)
	_place_hd2d_sprite(parent, "Haystack3", "res://assets/sprites/prop-haystack-25d.png", Vector2(-13.4, 24.3), 1.72, false, Vector3(1.9, 1.2, 1.2), -20.0)

	# 2. Chicken Coop tucked cleanly INSIDE the grassy pasture yard (calibrated scale!) + 4 Farm Hens
	_place_hd2d_sprite(parent, "ChickenCoop", "res://assets/sprites/prop-chicken-coop-25d.png", Vector2(-8.6, 27.0), 3.15, false, Vector3(2.4, 2.0, 2.0))
	var hen_pts := [Vector2(-10.4, 28.6), Vector2(-8.2, 29.2), Vector2(-6.6, 28.4), Vector2(-11.4, 29.4)]
	for i in range(4):
		_place_hd2d_sprite(parent, "Hen%d" % i, "res://assets/sprites/prop-chicken-25d.png", hen_pts[i], 0.64, i % 2 == 1, Vector3.ZERO, -20.0)

	# 3. Hand-Painted SE Carpenter Woodworking Shed + Human-Scaled Chopping Block & Timber Stack!
	_place_hd2d_sprite(parent, "CarpenterTimberShed", "res://assets/sprites/prop-carpenter-shed-25d.png", Vector2(22.2, 18.2), 5.15, false, Vector3(4.8, 3.0, 3.4))
	_place_hd2d_sprite(parent, "TimberStack", "res://assets/sprites/prop-woodpile.png", Vector2(20.6, 20.6), 1.08, false)

	# 4. SE Fenced Hand-Painted Storybook Cabbage & Pumpkin Crop Plots + Stacked Golden Hay Bales!
	_build_fence_run(parent, Vector3(6.8, 0, 23.8), Vector3(16.4, 0, 23.8))
	_build_fence_run(parent, Vector3(6.8, 0, 23.8), Vector3(6.8, 0, 31.8))
	_build_fence_run(parent, Vector3(6.8, 0, 31.8), Vector3(16.4, 0, 31.8))
	for row in range(5):
		for col in range(6):
			var cx := 8.15 + col * 1.38 + _rng.randf_range(-0.08, 0.08)
			var cz := 25.0 + row * 1.40 + _rng.randf_range(-0.08, 0.08)
			var ch := _rng.randf_range(0.74, 0.86)
			_place_hd2d_sprite(parent, "CabbageW_%d_%d" % [row, col], "res://assets/sprites/prop-cabbage-25d.png", Vector2(cx, cz), ch, (row + col) % 2 == 1, Vector3.ZERO, -22.0)

	_build_fence_run(parent, Vector3(20.6, 0, 22.6), Vector3(31.2, 0, 22.6))
	_build_fence_run(parent, Vector3(31.2, 0, 22.6), Vector3(31.2, 0, 31.0))
	_build_fence_run(parent, Vector3(20.6, 0, 31.0), Vector3(31.2, 0, 31.0))
	for row in range(5):
		for col in range(6):
			var px := 21.95 + col * 1.56 + _rng.randf_range(-0.08, 0.08)
			var pz := 23.8 + row * 1.48 + _rng.randf_range(-0.08, 0.08)
			if col < 3 and row < 3:
				var ph := _rng.randf_range(0.76, 0.88)
				_place_hd2d_sprite(parent, "Pumpkin_%d_%d" % [row, col], "res://assets/sprites/prop-pumpkin-25d.png", Vector2(px, pz), ph, (row + col) % 2 == 1, Vector3.ZERO, -22.0)
			else:
				var ch2 := _rng.randf_range(0.74, 0.86)
				_place_hd2d_sprite(parent, "CabbageE_%d_%d" % [row, col], "res://assets/sprites/prop-cabbage-25d.png", Vector2(px, pz), ch2, (row + col) % 2 == 0, Vector3.ZERO, -22.0)

	# (Hay bales relocated cleanly over to the Cattle & Horse Pasture beside the Red Barn!)

func _build_fence_run(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var mat_wood := _make_tex_mat("fence_wood_storybook", "res://assets/textures/tex-wood-timber.jpg", Color(0.86, 0.77, 0.68), Vector3(0.65, 0.65, 0.65), 0.90, true, false)
	var dist := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
	var steps := maxi(1, int(ceil(dist / 2.2)))
	var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var px := lerpf(a.x, b.x, t)
		var pz := lerpf(a.z, b.z, t)
		var py := height_at(px, pz)
		_add_box(parent, "FencePost", Vector3(0.18, 1.04, 0.18), Vector3(px, py + 0.48, pz), mat_wood)
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var tm := (t0 + t1) * 0.5
		var mx := lerpf(a.x, b.x, tm)
		var mz := lerpf(a.z, b.z, tm)
		var my := height_at(mx, mz)
		var seg := dist / float(steps)
		_add_box(parent, "RailTop", Vector3(0.10, 0.13, seg), Vector3(mx, my + 0.80, mz), mat_wood, Vector3(0, yaw, 0), true)
		_add_box(parent, "RailLow", Vector3(0.10, 0.13, seg), Vector3(mx, my + 0.42, mz), mat_wood, Vector3(0, yaw, 0))

# ==============================================================================
# HAND-PAINTED 2.5D TREES, BUSHES, BOULDERS & CHARM PROPS (ZERO floating walls!)
# ==============================================================================
func _build_trees_and_props(parent: Node3D) -> void:
	var tree_list := [
		# Existing Village Rim & Accent Trees (keep indices 11 & 12 as Blossom & Sunapple harvestable trees!)
		[Vector2(-38.0, -25.0), "res://assets/sprites/prop-oak-25d.png", 10.6, false],
		[Vector2(-30.0, -22.5), "res://assets/sprites/prop-oak-25d.png", 8.8, true],
		[Vector2(-19.5, -19.5), "res://assets/sprites/prop-oak-25d.png", 8.0, false],
		[Vector2(-41.5, -10.5), "res://assets/sprites/prop-pine-25d.png", 10.4, false],
		[Vector2(-41.0, 4.5), "res://assets/sprites/prop-oak-25d.png", 9.0, true],
		[Vector2(-36.5, 25.5), "res://assets/sprites/prop-pine-25d.png", 11.2, false],
		[Vector2(17.5, -24.5), "res://assets/sprites/prop-pine-25d.png", 10.0, false],
		[Vector2(30.5, -24.8), "res://assets/sprites/prop-pine-25d.png", 9.5, true],
		[Vector2(39.5, -22.5), "res://assets/sprites/prop-oak-25d.png", 10.8, false],
		[Vector2(42.5, -14.0), "res://assets/sprites/prop-pine-25d.png", 9.8, false],
		[Vector2(42.0, 7.0), "res://assets/sprites/prop-oak-25d.png", 9.0, true],
		# Village Accent Fruit & Blossom Trees (clear of all doors and paths!)
		[Vector2(-20.4, -12.6), "res://assets/sprites/prop-tree-blossom.png", 6.5, false],
		[Vector2(20.6, -13.0), "res://assets/sprites/prop-tree-sunapple.png", 6.5, true],
		[Vector2(28.5, 14.8), "res://assets/sprites/prop-oak-25d.png", 8.0, false],
		[Vector2(37.5, 19.5), "res://assets/sprites/prop-oak-25d.png", 8.8, true],
		[Vector2(-31.5, 21.0), "res://assets/sprites/prop-oak-25d.png", 8.0, false],
		[Vector2(38.0, 31.0), "res://assets/sprites/prop-pine-25d.png", 9.4, false],

		# === NEW NORTHERN HILLS WOODLAND & BIRCH GROVES (Framing the Rolling Hills & Wild Grass!) ===
		# Western Northern Hilltop & Slopes (Birch, Oak & Pine mix, leaving clear winding North Road!)
		[Vector2(-8.2, -32.8), "res://assets/sprites/prop-tree-birch-25d.png", 8.6, false],
		[Vector2(-14.6, -28.4), "res://assets/sprites/prop-tree-birch-25d.png", 7.8, true],
		[Vector2(-22.8, -32.2), "res://assets/sprites/prop-oak-25d.png", 9.6, false],
		[Vector2(-12.2, -39.4), "res://assets/sprites/prop-pine-25d.png", 10.8, true],
		[Vector2(-21.4, -39.8), "res://assets/sprites/prop-tree-birch-25d.png", 9.2, false],
		[Vector2(-31.8, -35.4), "res://assets/sprites/prop-pine-25d.png", 10.5, false],
		[Vector2(-41.2, -34.2), "res://assets/sprites/prop-oak-25d.png", 10.2, true],
		[Vector2(-36.2, -39.8), "res://assets/sprites/prop-tree-birch-25d.png", 9.4, false],
		[Vector2(-5.8, -40.8), "res://assets/sprites/prop-oak-25d.png", 8.8, true],
		# Eastern Northern Hilltop & Slopes
		[Vector2(8.8, -31.8), "res://assets/sprites/prop-tree-birch-25d.png", 8.8, true],
		[Vector2(15.2, -37.2), "res://assets/sprites/prop-oak-25d.png", 10.2, false],
		[Vector2(7.2, -39.8), "res://assets/sprites/prop-pine-25d.png", 10.6, false],
		[Vector2(24.6, -33.2), "res://assets/sprites/prop-tree-birch-25d.png", 8.9, false],
		[Vector2(22.8, -40.2), "res://assets/sprites/prop-pine-25d.png", 10.4, true],
		[Vector2(34.2, -35.8), "res://assets/sprites/prop-oak-25d.png", 10.0, false],
		[Vector2(41.8, -31.2), "res://assets/sprites/prop-tree-birch-25d.png", 9.2, true],
		[Vector2(37.4, -40.5), "res://assets/sprites/prop-pine-25d.png", 10.8, false],
		# Outer West, East & South Woodland Perimeter Birches & Pines (STRICTLY on dry land, clear of Sunmeadow River!)
		[Vector2(-41.8, -19.2), "res://assets/sprites/prop-tree-birch-25d.png", 8.8, false],
		[Vector2(-42.2, -3.2), "res://assets/sprites/prop-tree-birch-25d.png", 8.4, true],
		[Vector2(-41.6, 22.4), "res://assets/sprites/prop-pine-25d.png", 10.2, false],
		[Vector2(-32.2, 34.4), "res://assets/sprites/prop-tree-birch-25d.png", 8.6, false],
		[Vector2(-19.2, 37.8), "res://assets/sprites/prop-oak-25d.png", 9.2, true],
		[Vector2(42.4, -4.2), "res://assets/sprites/prop-tree-birch-25d.png", 8.6, false],
		[Vector2(41.6, 19.2), "res://assets/sprites/prop-pine-25d.png", 9.8, true],
		[Vector2(33.2, 36.2), "res://assets/sprites/prop-tree-birch-25d.png", 8.8, false],
		[Vector2(10.8, 38.4), "res://assets/sprites/prop-oak-25d.png", 9.0, true],
	]
	for i in range(tree_list.size()):
		var td: Array = tree_list[i]
		var tpos: Vector2 = td[0]
		if river_dist_at(tpos.x, tpos.y) < 4.6 or height_at(tpos.x, tpos.y) < -0.10:
			push_warning("[BuildSunmeadow] Skipped river-overlapping tree at %s" % str(tpos))
			continue
		_place_hd2d_sprite(parent, "Tree%d" % i, td[1], tpos, td[2], td[3], Vector3(1.4, 3.0, 1.4))

	# === HIGHLAND MOSSY ROCK OUTCROPS (Anchoring the Northern Hills & Woodland Edges!) ===
	var outcrop_list := [
		[Vector2(-16.8, -33.2), 2.85, false],
		[Vector2(-28.4, -29.8), 3.10, true],
		[Vector2(-7.8, -37.2), 2.55, false],
		[Vector2(-36.8, -31.0), 2.90, true],
		[Vector2(11.4, -28.8), 2.75, true],
		[Vector2(21.2, -36.4), 3.15, false],
		[Vector2(32.2, -30.4), 2.80, true],
		[Vector2(38.4, -26.8), 2.60, false],
		[Vector2(-39.6, -15.4), 2.45, false],
		[Vector2(-38.8, 9.2), 2.50, true],
		[Vector2(40.2, 1.4), 2.40, false],
		[Vector2(36.2, 24.8), 2.65, true],
	]
	for oi in range(outcrop_list.size()):
		var od: Array = outcrop_list[oi]
		var opos: Vector2 = od[0]
		if river_dist_at(opos.x, opos.y) < 4.4 or height_at(opos.x, opos.y) < -0.10:
			continue
		_place_hd2d_sprite(parent, "WildOutcrop%d" % oi, "res://assets/sprites/prop-wild-outcrop-25d.png", opos, od[1], od[2], Vector3(2.2, 1.8, 1.5), -20.0)

	# === WILDERNESS FOREST FLOOR ASSETS (Hollow Logs, Toadstool Stumps, Arching Ferns & Wild Berry Bushes!) ===
	var wild_props := [
		# Mossy Hollow Fallen Logs with Shelf Mushrooms
		[Vector2(-11.4, -26.8), "res://assets/sprites/prop-wild-hollow-log.png", 1.42, false, Vector3(1.5, 0.8, 0.8)],
		[Vector2(-24.8, -26.2), "res://assets/sprites/prop-wild-hollow-log.png", 1.50, true, Vector3(1.6, 0.8, 0.8)],
		[Vector2(-18.2, -37.6), "res://assets/sprites/prop-wild-hollow-log.png", 1.46, false, Vector3(1.5, 0.8, 0.8)],
		[Vector2(13.6, -24.2), "res://assets/sprites/prop-wild-hollow-log.png", 1.40, true, Vector3(1.5, 0.8, 0.8)],
		[Vector2(26.8, -29.2), "res://assets/sprites/prop-wild-hollow-log.png", 1.52, false, Vector3(1.6, 0.8, 0.8)],
		[Vector2(10.2, -35.8), "res://assets/sprites/prop-wild-hollow-log.png", 1.38, true, Vector3(1.5, 0.8, 0.8)],
		[Vector2(-37.8, -19.6), "res://assets/sprites/prop-wild-hollow-log.png", 1.35, false, Vector3(1.4, 0.8, 0.8)],
		[Vector2(38.4, -18.8), "res://assets/sprites/prop-wild-hollow-log.png", 1.38, true, Vector3(1.4, 0.8, 0.8)],
		[Vector2(-28.8, 35.6), "res://assets/sprites/prop-wild-hollow-log.png", 1.42, false, Vector3(1.5, 0.8, 0.8)],
		[Vector2(33.2, 34.4), "res://assets/sprites/prop-wild-hollow-log.png", 1.44, true, Vector3(1.5, 0.8, 0.8)],
		# Ancient Mossy Stumps with Red Forest Toadstools
		[Vector2(-6.4, -22.2), "res://assets/sprites/prop-wild-stump.png", 1.15, false, Vector3(0.9, 0.9, 0.9)],
		[Vector2(-20.6, -29.4), "res://assets/sprites/prop-wild-stump.png", 1.24, true, Vector3(1.0, 0.9, 0.9)],
		[Vector2(-32.4, -26.6), "res://assets/sprites/prop-wild-stump.png", 1.18, false, Vector3(0.9, 0.9, 0.9)],
		[Vector2(-10.8, -35.2), "res://assets/sprites/prop-wild-stump.png", 1.22, true, Vector3(1.0, 0.9, 0.9)],
		[Vector2(6.8, -24.4), "res://assets/sprites/prop-wild-stump.png", 1.16, false, Vector3(0.9, 0.9, 0.9)],
		[Vector2(18.6, -31.6), "res://assets/sprites/prop-wild-stump.png", 1.26, true, Vector3(1.0, 0.9, 0.9)],
		[Vector2(29.4, -36.8), "res://assets/sprites/prop-wild-stump.png", 1.20, false, Vector3(0.9, 0.9, 0.9)],
		[Vector2(-38.6, -6.4), "res://assets/sprites/prop-wild-stump.png", 1.14, true, Vector3(0.9, 0.9, 0.9)],
		[Vector2(38.8, -9.2), "res://assets/sprites/prop-wild-stump.png", 1.16, false, Vector3(0.9, 0.9, 0.9)],
		[Vector2(-34.6, 20.4), "res://assets/sprites/prop-wild-stump.png", 1.18, true, Vector3(0.9, 0.9, 0.9)],
		[Vector2(35.4, 14.6), "res://assets/sprites/prop-wild-stump.png", 1.15, false, Vector3(0.9, 0.9, 0.9)],
		# Wild Woodland Berry Bushes
		[Vector2(-12.6, -22.8), "res://assets/sprites/prop-wild-berry-bush.png", 1.52, false, Vector3(1.1, 1.1, 0.9)],
		[Vector2(-26.4, -22.2), "res://assets/sprites/prop-wild-berry-bush.png", 1.58, true, Vector3(1.1, 1.1, 0.9)],
		[Vector2(-16.2, -30.8), "res://assets/sprites/prop-wild-berry-bush.png", 1.62, false, Vector3(1.1, 1.1, 0.9)],
		[Vector2(-28.6, -37.2), "res://assets/sprites/prop-wild-berry-bush.png", 1.65, true, Vector3(1.1, 1.1, 0.9)],
		[Vector2(-5.2, -34.2), "res://assets/sprites/prop-wild-berry-bush.png", 1.48, false, Vector3(1.0, 1.1, 0.9)],
		[Vector2(11.6, -21.8), "res://assets/sprites/prop-wild-berry-bush.png", 1.54, true, Vector3(1.1, 1.1, 0.9)],
		[Vector2(23.4, -25.4), "res://assets/sprites/prop-wild-berry-bush.png", 1.60, false, Vector3(1.1, 1.1, 0.9)],
		[Vector2(14.8, -33.6), "res://assets/sprites/prop-wild-berry-bush.png", 1.64, true, Vector3(1.1, 1.1, 0.9)],
		[Vector2(31.8, -33.2), "res://assets/sprites/prop-wild-berry-bush.png", 1.58, false, Vector3(1.1, 1.1, 0.9)],
		[Vector2(5.4, -36.8), "res://assets/sprites/prop-wild-berry-bush.png", 1.50, true, Vector3(1.0, 1.1, 0.9)],
		[Vector2(-37.4, -12.6), "res://assets/sprites/prop-wild-berry-bush.png", 1.48, false, Vector3(1.0, 1.1, 0.9)],
		[Vector2(-37.8, 3.6), "res://assets/sprites/prop-wild-berry-bush.png", 1.52, true, Vector3(1.0, 1.1, 0.9)],
		[Vector2(38.2, -14.8), "res://assets/sprites/prop-wild-berry-bush.png", 1.50, false, Vector3(1.0, 1.1, 0.9)],
		[Vector2(38.6, 5.2), "res://assets/sprites/prop-wild-berry-bush.png", 1.48, true, Vector3(1.0, 1.1, 0.9)],
		[Vector2(-12.4, 36.2), "res://assets/sprites/prop-wild-berry-bush.png", 1.52, false, Vector3(1.0, 1.1, 0.9)],
		[Vector2(19.4, 36.4), "res://assets/sprites/prop-wild-berry-bush.png", 1.54, true, Vector3(1.0, 1.1, 0.9)],
		# Lush Woodland Arching Ferns (walkable soft ground cover tucked beside trees, logs & outcrops!)
		[Vector2(-9.6, -24.6), "res://assets/sprites/prop-wild-ferns.png", 1.05, false, Vector3.ZERO],
		[Vector2(-18.2, -22.2), "res://assets/sprites/prop-wild-ferns.png", 1.12, true, Vector3.ZERO],
		[Vector2(-23.4, -30.4), "res://assets/sprites/prop-wild-ferns.png", 1.15, false, Vector3.ZERO],
		[Vector2(-14.0, -35.6), "res://assets/sprites/prop-wild-ferns.png", 1.08, true, Vector3.ZERO],
		[Vector2(-29.8, -32.2), "res://assets/sprites/prop-wild-ferns.png", 1.18, false, Vector3.ZERO],
		[Vector2(-7.2, -31.2), "res://assets/sprites/prop-wild-ferns.png", 1.02, true, Vector3.ZERO],
		[Vector2(-35.4, -27.4), "res://assets/sprites/prop-wild-ferns.png", 1.10, false, Vector3.ZERO],
		[Vector2(8.4, -22.6), "res://assets/sprites/prop-wild-ferns.png", 1.06, false, Vector3.ZERO],
		[Vector2(16.4, -26.8), "res://assets/sprites/prop-wild-ferns.png", 1.14, true, Vector3.ZERO],
		[Vector2(21.8, -30.8), "res://assets/sprites/prop-wild-ferns.png", 1.12, false, Vector3.ZERO],
		[Vector2(11.8, -32.4), "res://assets/sprites/prop-wild-ferns.png", 1.08, true, Vector3.ZERO],
		[Vector2(28.2, -26.4), "res://assets/sprites/prop-wild-ferns.png", 1.16, false, Vector3.ZERO],
		[Vector2(35.2, -32.6), "res://assets/sprites/prop-wild-ferns.png", 1.12, true, Vector3.ZERO],
		[Vector2(6.4, -33.6), "res://assets/sprites/prop-wild-ferns.png", 1.04, false, Vector3.ZERO],
		[Vector2(-36.8, -22.4), "res://assets/sprites/prop-wild-ferns.png", 1.05, true, Vector3.ZERO],
		[Vector2(-38.2, -1.8), "res://assets/sprites/prop-wild-ferns.png", 1.00, false, Vector3.ZERO],
		[Vector2(-34.8, 17.8), "res://assets/sprites/prop-wild-ferns.png", 1.08, true, Vector3.ZERO],
		[Vector2(37.6, -21.2), "res://assets/sprites/prop-wild-ferns.png", 1.06, false, Vector3.ZERO],
		[Vector2(39.2, -2.4), "res://assets/sprites/prop-wild-ferns.png", 1.02, true, Vector3.ZERO],
		[Vector2(35.8, 21.8), "res://assets/sprites/prop-wild-ferns.png", 1.10, false, Vector3.ZERO],
		[Vector2(-22.4, 36.0), "res://assets/sprites/prop-wild-ferns.png", 1.06, true, Vector3.ZERO],
		[Vector2(14.6, 36.2), "res://assets/sprites/prop-wild-ferns.png", 1.08, false, Vector3.ZERO],
	]
	for wi in range(wild_props.size()):
		var wp: Array = wild_props[wi]
		var wpos: Vector2 = wp[0]
		if river_dist_at(wpos.x, wpos.y) < 4.2 or height_at(wpos.x, wpos.y) < -0.10:
			continue
		_place_hd2d_sprite(parent, "WildProp%d" % wi, str(wp[1]), wpos, float(wp[2]), bool(wp[3]), wp[4], -22.0)

	# Clean Village Charm Props on dry grass (human-calibrated scales, clear of front porches & hidden barn backs!)
	_place_hd2d_sprite(parent, "ClotheslineNW", "res://assets/sprites/prop-clothesline.png", Vector2(-20.2, -10.4), 2.15, false)
	_place_hd2d_sprite(parent, "ClotheslineSW", "res://assets/sprites/prop-clothesline.png", Vector2(-24.2, 7.6), 2.10, true)
	_place_hd2d_sprite(parent, "GuildBarrels", "res://assets/sprites/prop-bakery-barrels.png", Vector2(-17.4, -12.4), 1.38, false)
	_place_hd2d_sprite(parent, "BakeryBarrels", "res://assets/sprites/prop-bakery-barrels.png", Vector2(14.0, -1.6), 1.38, true)
	# Mooring Stone planted cleanly on open dry meadow grass east of Angler Barnaby (clear of clothesline & water!)
	_place_hd2d_sprite(parent, "MooringStone", "res://assets/sprites/prop-mooring-stone.png", Vector2(-17.2, 5.8), 1.15, false)

	# Natural Ground Life Scatter: wild weed tufts, fallen oak branches near trees, mossy pebbles & wildflowers!
	var scatter_specs := [
		["res://assets/sprites/prop-weed-tuft.png", 0.58, 0.85],
		["res://assets/sprites/prop-fallen-branch.png", 0.52, 0.78],
		["res://assets/sprites/prop-mossy-stones.png", 0.44, 0.68],
		["res://assets/sprites/prop-wildflowers.png", 0.52, 0.76],
	]
	var scatter_pts: Array[Vector3] = [
		# Meadow weeds, wildflowers & mossy stones across village greens & roadsides (x, z, type_idx)
		Vector3(-21.2, -6.4, 0), Vector3(-19.0, -3.6, 3), Vector3(-12.2, -4.6, 0), Vector3(-11.4, -8.2, 3),
		Vector3(-6.8, -14.8, 2), Vector3(-2.6, -14.4, 0), Vector3(3.6, -13.0, 3), Vector3(7.2, -15.6, 0),
		Vector3(12.2, -6.2, 3), Vector3(13.8, -4.2, 0), Vector3(20.6, -6.8, 2), Vector3(21.4, -2.4, 3),
		Vector3(28.4, -11.2, 0), Vector3(29.8, -4.8, 3), Vector3(26.4, 3.8, 0), Vector3(24.0, 6.2, 2),
		Vector3(-21.4, 4.4, 3), Vector3(-25.8, -3.4, 0), Vector3(-29.2, -9.8, 3), Vector3(-36.4, -9.2, 0),
		Vector3(-36.2, 2.8, 2), Vector3(-35.4, 8.6, 0), Vector3(-16.2, 5.2, 3), Vector3(15.2, 5.6, 0),
		Vector3(-7.4, 16.2, 0), Vector3(7.6, 16.4, 3), Vector3(2.8, 22.8, 0), Vector3(-2.6, 23.4, 3),
		Vector3(3.6, 32.0, 2), Vector3(-3.8, 34.4, 0), Vector3(-28.6, 26.8, 3), Vector3(-28.4, 32.0, 0),
		Vector3(-19.5, 35.0, 3), Vector3(-9.5, 35.2, 0), Vector3(10.4, 35.4, 3), Vector3(26.6, 34.8, 0),
		Vector3(34.2, 26.5, 3), Vector3(33.8, 17.8, 0), Vector3(26.2, 16.4, 2), Vector3(-24.6, 17.4, 0),
		Vector3(-12.2, -21.0, 3), Vector3(-4.2, -22.5, 0), Vector3(5.6, -21.8, 3), Vector3(14.0, -21.2, 0),
		Vector3(-25.6, -20.8, 0), Vector3(24.4, -21.6, 3), Vector3(-13.6, 11.2, 2), Vector3(14.8, 11.6, 2),
		# Fallen weathered oak branches naturally nestled near trees & wooded margins!
		Vector3(-35.4, -23.4, 1), Vector3(-28.2, -20.8, 1), Vector3(-18.2, -18.2, 1), Vector3(-39.2, -8.8, 1),
		Vector3(-38.6, 5.8, 1), Vector3(-34.2, 24.4, 1), Vector3(18.8, -22.8, 1), Vector3(31.8, -23.0, 1),
		Vector3(37.4, -20.6, 1), Vector3(40.2, -12.4, 1), Vector3(39.8, 8.2, 1), Vector3(-19.0, -11.4, 1),
		Vector3(21.8, -11.8, 1), Vector3(29.8, 16.0, 1), Vector3(35.8, 21.0, 1), Vector3(-30.0, 22.4, 1),
		Vector3(36.2, 29.8, 1),
	]
	for si in range(scatter_pts.size()):
		var sp_v: Vector3 = scatter_pts[si]
		var xz_s := Vector2(sp_v.x, sp_v.y)
		if river_dist_at(xz_s.x, xz_s.y) < 3.4 or height_at(xz_s.x, xz_s.y) < -0.05:
			continue
		var kind_i := int(sp_v.z)
		var spec: Array = scatter_specs[kind_i]
		var h_s := _rng.randf_range(float(spec[1]), float(spec[2]))
		_place_hd2d_sprite(parent, "GroundScatter%d" % si, str(spec[0]), xz_s, h_s, si % 2 == 1, Vector3.ZERO, -24.0)

	# Hand-painted Riverbank Boulders GUARANTEED on dry grassy riverbanks (never in water or near bridges!)
	var rock_xs := [-35.0, -28.0, -22.0, -5.6, -2.2, 2.4, 5.6, 24.5, 32.5, 39.0]
	for i in range(rock_xs.size()):
		var rx: float = rock_xs[i]
		var side := 1.0 if (i % 2 == 0) else -1.0
		var rz := river_z_at(rx) + side * 3.8
		var tries := 0
		while (height_at(rx, rz) < -0.10 or river_dist_at(rx, rz) < 3.65) and tries < 10:
			rz += side * 0.45
			tries += 1
		if height_at(rx, rz) >= -0.10:
			_place_hd2d_sprite(parent, "Boulder%d" % i, "res://assets/sprites/prop-boulder.png", Vector2(rx, rz), _rng.randf_range(1.15, 1.55), i % 2 == 1, Vector3.ZERO, -20.0)

	# Wildflower Bushes strictly on dry meadow grass (natural waist-high scale!)
	var bush_pts := [
		Vector2(-15.5, -10.0), Vector2(15.5, -10.0), Vector2(-24.4, 4.6), Vector2(22.0, 4.4),
		Vector2(-8.2, 17.8), Vector2(8.2, 17.8), Vector2(-28.5, 16.5), Vector2(28.5, 16.5),
		Vector2(-3.2, 28.5), Vector2(3.8, 28.0), Vector2(-31.5, -15.5), Vector2(31.5, -15.5),
	]
	for i in range(bush_pts.size()):
		_place_hd2d_sprite(parent, "FlowerBush%d" % i, "res://assets/sprites/prop-flower-bush.png", bush_pts[i], _rng.randf_range(1.25, 1.55), i % 2 == 1, Vector3.ZERO, -20.0)

func _set_owner_recursive(node: Node, owner_root: Node) -> void:
	for child in node.get_children():
		child.owner = owner_root
		_set_owner_recursive(child, owner_root)
