extends "res://scripts/sunmeadow_gameplay.gd"

# Sunstone Mine Cave — Multi-Sectioned 3D Sculpted Subterranean Mountain Mine!
# Completely underground (ZERO rain, ZERO puddles, ZERO street lamps, ZERO flat cliff stickers!):
#  - Real 3D carved subterranean rock cavern walls rising to a dark cutaway ceiling rim
#  - Sunlit South Entrance Tunnel carved straight into the mountain rock wall with 3D timber shoring beams & unobstructed exit
#  - Continuous 3D steel-and-timber minecart rail network running from the entrance hub into the West & East drifts
#  - Burning wall torches (animated StorybookFire), timber mine support arches with hanging brass lanterns, and mine crate lanterns
#  - Low-to-Medium Tier Ore Progression ONLY (Copper, Tin, Iron, Silver & Gold — saving high-tier Mythril/Sunstone for a later deep cavern!):
#     * South Entry Alcoves (Lv. 1–10): 3× Copper + 3× Tin
#     * West Iron Drift (Lv. 22): 6× Iron clustered tight
#     * East Silver & Iron Workings (Lv. 22–35): 4× Iron + 5× Silver + Old Grizzled Miner Torrik actively swinging his pickaxe!
#     * North Deep Gold Vault (Lv. 35–48): 4× Silver + 5× Gold past twin carved passages around a central rock pillar!

const CAVE_WORLD_MIN := Vector2(-44.0, -44.0)
const CAVE_WORLD_SIZE := Vector2(88.0, 88.0)
const CAVE_SPLAT_PATH := "res://assets/textures/sunstone_mine_cave_splat.png"
const CAVE_EXIT_XZ := Vector2(0.0, 27.6)

var _cave_torch_lights: Array[Dictionary] = []
var _cave_hanging_lanterns: Array[Dictionary] = []
var _torrik_node: Node3D = null
var _torrik_sprite: Sprite3D = null
var _torrik_mat: ShaderMaterial = null
var _torrik_idle_tex: Texture2D = null
var _torrik_mine_tex: Texture2D = null
var _torrik_walk_tex: Texture2D = null
var _torrik_anim_t: float = 0.0
var _torrik_last_frame: int = -1
var _torrik_talking: bool = false
var _torrik_xz := Vector2(22.05, -1.55)
var _torrik_home_xz := Vector2(22.05, -1.55)
var _torrik_state: String = "mining" # "mining" | "rest" | "walk_out" | "break_idle" | "walk_back"
var _torrik_state_timer: float = 11.5
var _torrik_walk_target: Vector2 = Vector2(22.05, -1.55)
var _torrik_stride_t: float = 0.0
var _torrik_inter: Dictionary = {}

func _is_sunmeadow_village() -> bool:
	return false

func _is_underground_zone() -> bool:
	return true

func _get_zone_id() -> String:
	return "sunstone_mine_cave"

func _get_zone_title() -> String:
	return "Sunstone Mine Cave"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(0.0, 0.0, 22.5)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _roll_wild_encounter_level() -> int:
	return randi_range(6, 10)

func _get_wild_encounter_table(_near_water: bool = false) -> Array[Dictionary]:
	# Sunstone Mine Cave subterranean pool (Total weight = 100):
	# Echowing (42%), Glimmole (34%), Sootpip (12%), Pebblite (7%), Rare Lumenmoth (5%)!
	return [
		{"id": "echowing",  "w": 42},
		{"id": "glimmole",  "w": 34},
		{"id": "sootpip",   "w": 12},
		{"id": "pebblite",  "w": 7},
		{"id": "lumenmoth", "w": 5},
	]

func _get_minimap_config() -> Dictionary:
	return {
		"world_min": CAVE_WORLD_MIN,
		"world_size": CAVE_WORLD_SIZE,
		"splat_path": CAVE_SPLAT_PATH,
		"water_kind": "none",
		"has_bridges": false,
		"has_fountain": false,
		"has_doors": false,
		"is_forest": false,
		"is_cave": true,
		"gate_markers": [
			{"pos": CAVE_EXIT_XZ, "label": "Exit -> Sunstone Ridge"},
		],
		"extra_buildings": [],
		"poi_icons": [
			{"pos": Vector2(-21.5,   1.5), "icon": "mining", "label": "West Iron Drift (Lv. 22)"},
			{"pos": Vector2( 21.5,   0.5), "icon": "mining", "label": "East Silver Workings (Lv. 22–35)"},
			{"pos": Vector2(  0.0, -22.5), "icon": "mining", "label": "North Gold Vault (Lv. 35–48)"},
		],
		"neighbors": [],
	}

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	# Clean, completely unobstructed South Entrance Tunnel exit back outside to Sunstone Ridge!
	if player.global_position.z >= 26.2 and absf(player.global_position.x) <= 3.8:
		_transition_to_zone("route5_sunstone_ridge", Vector3(-15.0, 0.55, 17.6), "south")

# ==============================================================================
# MULTI-CHAMBER 3D SCULPTED CAVERN SDF HEIGHTFIELD
# ==============================================================================
func _cave_seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _cave_ellipse_sdf(p: Vector2, center: Vector2, radii: Vector2) -> float:
	var q := Vector2((p.x - center.x) / radii.x, (p.y - center.y) / radii.y)
	return (q.length() - 1.0) * minf(radii.x, radii.y)

func _cave_open_sdf(x: float, z: float) -> float:
	# Negative = carved flat walkable cavern floor; Positive = solid 3D cavern rock walls!
	var p := Vector2(x, z)
	# 1. South Sunlit Entrance Tunnel (carved cleanly through the southern mountain rock!)
	var d := _cave_seg_dist(p, Vector2(0.0, 35.0), Vector2(0.0, 14.0)) - 3.6
	# 2. Central Rail Hub & Copper/Tin Entry Alcoves
	d = minf(d, _cave_ellipse_sdf(p, Vector2(0.0, 13.0), Vector2(11.5, 6.8)))
	# 3. West Iron Drift Passage & Chamber
	d = minf(d, _cave_seg_dist(p, Vector2(-7.5, 9.0), Vector2(-18.5, 3.5)) - 3.4)
	d = minf(d, _cave_ellipse_sdf(p, Vector2(-21.5, 1.5), Vector2(9.6, 9.2)))
	# 4. East Silver & Iron Workings Passage & Chamber
	d = minf(d, _cave_seg_dist(p, Vector2(7.5, 9.0), Vector2(18.5, 3.5)) - 3.4)
	d = minf(d, _cave_ellipse_sdf(p, Vector2(21.5, 0.5), Vector2(9.8, 9.8)))
	# 5. Twin North Tunnels curving around Central Sculpted Cavern Pillar (0, -7.5)
	d = minf(d, _cave_seg_dist(p, Vector2(-6.5,  6.5), Vector2(-9.5, -6.5)) - 3.2)
	d = minf(d, _cave_seg_dist(p, Vector2(-9.5, -6.5), Vector2(-5.5,-17.5)) - 3.2)
	d = minf(d, _cave_seg_dist(p, Vector2( 6.5,  6.5), Vector2( 9.5, -6.5)) - 3.2)
	d = minf(d, _cave_seg_dist(p, Vector2( 9.5, -6.5), Vector2( 5.5,-17.5)) - 3.2)
	# 6. North Deep Gold Vault Chamber
	d = minf(d, _cave_ellipse_sdf(p, Vector2(0.0, -22.5), Vector2(13.5, 8.2)))
	# Organic chiseled rock wall wobble (never wobble inside the straight South Exit Tunnel!)
	var exit_guard := smoothstep(21.0, 26.0, z) * (1.0 - smoothstep(3.5, 6.5, absf(x)))
	var wob := (sin(x * 0.42 + cos(z * 0.37) * 1.4) * 0.55 + cos(x * 0.85 - z * 0.78) * 0.24) * (1.0 - exit_guard * 0.85)
	return d + wob

func _sample_ground_y(x: float, z: float) -> float:
	var sdf := _cave_open_sdf(x, z)
	# Subtle natural rocky floor undulation inside chambers; steep cavern rock walls outside!
	var floor_undul := (sin(x * 0.24) * cos(z * 0.22) * 0.045)
	if sdf <= -0.35:
		return maxf(0.0, floor_undul)
	var wall_t := smoothstep(-0.35, 2.25, sdf)
	var crag := sin(x * 0.55 + z * 0.48) * 0.16
	# CRITICAL 2.5D CAMERA CUTAWAY FIX:
	# Keep North/West/East background walls tall & dramatic (5.35m), while tapering foreground South cutaway rims
	# (rock sitting directly SOUTH of walkable floor, between camera and player!) down to a sleek 0.95m bevel
	# so foreground rock NEVER projects a 7m black overhang hiding ore or the player!
	var north_open_sdf := minf(_cave_open_sdf(x, z - 2.6), minf(_cave_open_sdf(x, z - 5.4), _cave_open_sdf(x, z - 8.4)))
	# Keep the carved South Entrance Tunnel's East/West side walls tall (z >= 20, abs(x) in [3, 9]) so the tunnel portal looks deep!
	var in_portal_walls := smoothstep(19.0, 22.0, z) * (1.0 - smoothstep(6.2, 10.0, absf(x)))
	var south_lip_t := (1.0 - smoothstep(-1.4, 2.4, north_open_sdf)) * (1.0 - in_portal_walls)
	var max_wall_h := lerpf(5.35 + crag * wall_t, 0.95, south_lip_t)
	return maxf(0.0, floor_undul + wall_t * max_wall_h)

func _sample_walkable_y(wx: float, wz: float) -> float:
	return _sample_ground_y(wx, wz)

# ==============================================================================
# 1. HIGH-RES 3D SCULPTED CAVERN TERRAIN, TIMBER ARCHES, RAILS & TORCHES
# ==============================================================================
func _build_zone_geometry() -> void:
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new()
		vp.name = "VillageProps"
		add_child(vp)
	_build_cave_terrain_mesh()
	_build_cave_entrance_tunnel_and_arches()
	_build_cave_continuous_minecart_rails()
	_build_cave_wall_safety_colliders()

func _build_cave_terrain_mesh() -> void:
	const MESH_MIN := -56.0
	const MESH_SIZE := 112.0
	const SUBDIV := 224 # 0.5m crisp vertex resolution so every carved chamber wall & rock pillar looks sharp!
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
			var n00 := _cave_grid_normal(heights, SUBDIV, ix, iz, step)
			var n10 := _cave_grid_normal(heights, SUBDIV, ix + 1, iz, step)
			var n01 := _cave_grid_normal(heights, SUBDIV, ix, iz + 1, step)
			var n11 := _cave_grid_normal(heights, SUBDIV, ix + 1, iz + 1, step)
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
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "CaveTerrain"
	floor_mi.mesh = mesh

	var sh := load("res://shaders/terrain_mine_cave.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("splat_map", GameState.load_tex(CAVE_SPLAT_PATH))
	mat.set_shader_parameter("tex_floor", GameState.load_tex("res://assets/textures/tex-mine-cave-floor.jpg"))
	mat.set_shader_parameter("tex_wall", GameState.load_tex("res://assets/textures/tex-mine-cave-rock.jpg"))
	mat.set_shader_parameter("tex_trail", GameState.load_tex("res://assets/textures/tex-red-earth-trail.jpg"))
	mat.set_shader_parameter("world_min", CAVE_WORLD_MIN)
	mat.set_shader_parameter("world_size", CAVE_WORLD_SIZE)
	floor_mi.material_override = mat
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(floor_mi)

	var sb := StaticBody3D.new()
	sb.name = "GroundCollider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	floor_mi.add_child(sb)

func _cave_grid_normal(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, s: float) -> Vector3:
	var xm := maxi(0, ix - 1); var xp := mini(subdiv, ix + 1)
	var zm := maxi(0, iz - 1); var zp := mini(subdiv, iz + 1)
	var hl := heights[iz * (subdiv + 1) + xm]; var hr := heights[iz * (subdiv + 1) + xp]
	var hd := heights[zm * (subdiv + 1) + ix]; var hu := heights[zp * (subdiv + 1) + ix]
	return Vector3(-(hr - hl) / maxf(0.01, float(xp - xm) * s), 1.0, -(hu - hd) / maxf(0.01, float(zp - zm) * s)).normalized()

func _build_mine_timber_arch(parent: Node3D, arch_name: String, center_xz: Vector2, rot_deg: float, width: float, height: float, with_lantern: bool = true) -> void:
	# Authentic Hand-Painted Storybook Mine Timber Shoring Arch + Swaying Hand-Painted Brass Hanging Miner's Lantern!
	var arch := Node3D.new()
	arch.name = arch_name
	arch.position = Vector3(center_xz.x, 0.0, center_xz.y)
	arch.rotation_degrees = Vector3(0.0, rot_deg, 0.0)
	parent.add_child(arch)

	var arch_tex := GameState.load_crisp_tex("res://assets/sprites/prop-mine-timber-arch.png")
	if arch_tex != null:
		var asp := Sprite3D.new()
		asp.name = "TimberArchSprite"
		asp.texture = arch_tex
		asp.centered = false
		# Span full tunnel width cleanly so both iron-shod timber posts anchor squarely into the cavern rock walls!
		var world_w := width + 1.15
		asp.pixel_size = world_w / maxf(1.0, float(arch_tex.get_width()))
		asp.offset = Vector2(-float(arch_tex.get_width()) * 0.5, 0.0)
		asp.position = Vector3(0.0, -0.06, 0.0)
		asp.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
		asp.shaded = true
		asp.double_sided = true
		asp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		asp.alpha_scissor_threshold = 0.36
		asp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		asp.modulate = Color(1.0, 0.94, 0.86, 1.0)
		asp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		arch.add_child(asp)

	# Optional Hand-Painted Brass & Wrought-Iron Hanging Miner's Oil Lantern swaying softly from the overhead beam!
	if with_lantern:
		var arch_h_eff := (width + 1.15) * (525.0 / 1024.0)
		# Beam underside sits at ~82% of the arch sprite height along its -16 deg tilt
		var beam_s := arch_h_eff * 0.82
		var pivot_y := -0.06 + beam_s * cos(deg_to_rad(16.0))
		var pivot_z := -beam_s * sin(deg_to_rad(16.0)) + 0.14

		var lan_pivot := Node3D.new()
		lan_pivot.name = "HangingLanternPivot"
		lan_pivot.position = Vector3(0.0, pivot_y, pivot_z)
		arch.add_child(lan_pivot)

		var ltex := GameState.load_crisp_tex("res://assets/sprites/prop-mine-hanging-lantern.png")
		if ltex != null:
			var lsp := Sprite3D.new()
			lsp.name = "HangingLanternSprite"
			lsp.texture = ltex
			lsp.centered = false
			var lan_h := 1.18
			lsp.pixel_size = lan_h / maxf(1.0, float(ltex.get_height()))
			# Anchor top ceiling hook directly at pivot (0, 0) so it swings naturally like a real pendulum!
			lsp.offset = Vector2(-float(ltex.get_width()) * 0.5, -float(ltex.get_height()))
			lsp.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
			lsp.shaded = false
			lsp.double_sided = true
			lsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			lsp.alpha_scissor_threshold = 0.34
			lsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			lsp.modulate = Color(1.06, 1.00, 0.90, 1.0)
			lsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lan_pivot.add_child(lsp)

		# Soft warm golden glass halo glowing gently around the brass lantern chamber
		var halo := MeshInstance3D.new()
		var hq := QuadMesh.new(); hq.size = Vector2(1.05, 1.05)
		halo.mesh = hq
		var hmat := StandardMaterial3D.new()
		hmat.albedo_texture = StorybookFireScript._get_soft_glow_tex()
		hmat.albedo_color = Color(1.0, 0.78, 0.30, 0.42)
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		hmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		halo.material_override = hmat
		halo.position = Vector3(0.0, -0.82, 0.06)
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lan_pivot.add_child(halo)

		var lt := OmniLight3D.new()
		lt.light_color = Color(1.0, 0.74, 0.34)
		lt.light_energy = 2.65
		lt.omni_range = 15.0
		lt.position = Vector3(0.0, -0.82, 0.16)
		lan_pivot.add_child(lt)
		_cave_torch_lights.append({"light": lt, "base": 2.65, "phase": center_xz.x * 0.3 + center_xz.y * 0.2})
		_cave_hanging_lanterns.append({"pivot": lan_pivot, "halo": halo, "hmat": hmat, "phase": center_xz.y * 0.37})

func _build_cave_torch(parent: Node3D, torch_name: String, pos_xz: Vector2, phase: float) -> void:
	# Authentic Hand-Painted Storybook Wrought-Iron & Timber Brazier Torch Stand + Live StorybookFire "torch" Flames!
	var holder := Node3D.new()
	holder.name = torch_name
	holder.position = Vector3(pos_xz.x, _sample_ground_y(pos_xz.x, pos_xz.y), pos_xz.y)
	parent.add_child(holder)

	var stand_tex := GameState.load_crisp_tex("res://assets/sprites/prop-cave-torch-stand.png")
	if stand_tex != null:
		var sp := Sprite3D.new()
		sp.name = "TorchStandSprite"
		sp.texture = stand_tex
		sp.centered = false
		var world_h := 2.32
		sp.pixel_size = world_h / maxf(1.0, float(stand_tex.get_height()))
		sp.offset = Vector2(-float(stand_tex.get_width()) * 0.5, 0.0)
		sp.position = Vector3(0.0, -0.05, 0.0)
		sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.alpha_scissor_threshold = 0.36
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sp.modulate = Color(1.0, 0.94, 0.86, 1.0)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(sp)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(1.05, 0.65)
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex; smat.albedo_color = Color(0.05, 0.03, 0.02, 0.72)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		ao.material_override = smat; ao.position = Vector3(0.0, 0.025, 0.02)
		holder.add_child(ao)

	# Genuine multi-tongue dancing StorybookFire ("torch" preset) nested cleanly INSIDE the wrought-iron fire basket!
	# TorchStandSprite tilts -18° backward, so the glowing coal bed at 82% height sits at (0, 1.76, -0.59) in 3D space.
	var play_cam: Camera3D = (player._camera if player != null else null) as Camera3D
	if play_cam == null:
		play_cam = get_node_or_null("GameplayCamera") as Camera3D
	var fire_fx := StorybookFireScript.create("torch", 1.12, 0.0, play_cam)
	if fire_fx != null:
		fire_fx.position = Vector3(0.0, 2.04, -0.64)
		holder.add_child(fire_fx)

	# Layer the hand-painted front wrought-iron cage rim cleanly IN FRONT of the fire base along the camera ray
	# so the flames visually burn INSIDE the iron basket (never floating outside or below it)!
	var front_bars_tex := GameState.load_crisp_tex("res://assets/sprites/prop-cave-torch-front-bars.png")
	if front_bars_tex != null:
		var fb := Sprite3D.new()
		fb.name = "TorchFrontCageBars"
		fb.texture = front_bars_tex
		fb.centered = false
		fb.pixel_size = 2.32 / maxf(1.0, float(front_bars_tex.get_height()))
		fb.offset = Vector2(-float(front_bars_tex.get_width()) * 0.5, 0.0)
		# Step slightly toward camera along the 37.7° view ray (0, +0.11, +0.14) so screen alignment stays 100% locked
		# while depth-sorting cleanly IN FRONT of the flames inside the iron bowl!
		fb.position = Vector3(0.0, -0.05 + 0.11, 0.14)
		fb.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		fb.shaded = true
		fb.double_sided = true
		fb.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		fb.alpha_scissor_threshold = 0.36
		fb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		fb.modulate = Color(1.0, 0.94, 0.86, 1.0)
		fb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(fb)

	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.64, 0.24)
	lt.light_energy = 2.75
	lt.omni_range = 16.0
	lt.position = Vector3(0.0, 2.18, -0.45)
	holder.add_child(lt)
	_cave_torch_lights.append({"light": lt, "base": 2.75, "phase": phase})

func _build_cave_entrance_tunnel_and_arches() -> void:
	var arch_root := Node3D.new()
	arch_root.name = "MineTimberStructures"
	add_child(arch_root)
	_cave_torch_lights.clear()

	# Frame the carved South Entrance Tunnel with ONE stout timber portal beam embedded directly into BOTH rock walls,
	# carrying the swaying hand-painted brass miner's lantern!
	_build_mine_timber_arch(arch_root, "EntranceArch_Outer", Vector2(0.0, 27.4), 0.0, 7.2, 3.85, true)

	# Warm golden daylight spilling inward through the carved South Entrance Tunnel!
	var sun_spill := OmniLight3D.new()
	sun_spill.light_color = Color(1.0, 0.90, 0.64)
	sun_spill.light_energy = 4.2
	sun_spill.omni_range = 19.0
	sun_spill.position = Vector3(0.0, 3.2, 28.5)
	arch_root.add_child(sun_spill)

	var sun_spill_inner := OmniLight3D.new()
	sun_spill_inner.light_color = Color(1.0, 0.86, 0.56)
	sun_spill_inner.light_energy = 2.4
	sun_spill_inner.omni_range = 14.0
	sun_spill_inner.position = Vector3(0.0, 2.4, 24.0)
	arch_root.add_child(sun_spill_inner)

	# Soft warm golden ground glow pad right at the sunlit tunnel mouth so exit is unmistakable!
	var exit_glow := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(6.2, 5.4)
	exit_glow.mesh = pm
	var emat := StandardMaterial3D.new()
	var soft_t := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if soft_t != null:
		emat.albedo_texture = soft_t
	emat.albedo_color = Color(1.0, 0.88, 0.56, 0.34)
	emat.emission_enabled = true; emat.emission = Color(1.0, 0.84, 0.44); emat.emission_energy_multiplier = 0.85
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	exit_glow.material_override = emat
	exit_glow.position = Vector3(0.0, 0.08, 27.6)
	exit_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arch_root.add_child(exit_glow)

func _build_rail_segment(parent: Node3D, a: Vector2, b: Vector2) -> void:
	var tie_mat := StandardMaterial3D.new()
	tie_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	tie_mat.albedo_color = Color(0.46, 0.32, 0.20)
	tie_mat.roughness = 0.92

	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.50, 0.52, 0.56)
	steel_mat.metallic = 0.58; steel_mat.roughness = 0.40

	var seg := b - a
	var slen := seg.length()
	if slen < 0.2:
		return
	var dir := seg / slen
	var nrm := Vector2(-dir.y, dir.x)
	var yaw := atan2(-dir.y, dir.x)
	var n_ties := maxi(3, int(round(slen / 0.62)))
	for i in range(n_ties + 1):
		var tp := a.lerp(b, float(i) / float(n_ties))
		var gy := _sample_ground_y(tp.x, tp.y)
		var tie := MeshInstance3D.new()
		var tm := BoxMesh.new(); tm.size = Vector3(0.22, 0.08, 1.24)
		tie.mesh = tm; tie.material_override = tie_mat
		tie.position = Vector3(tp.x, gy + 0.03, tp.y)
		tie.rotation.y = yaw
		parent.add_child(tie)

	var mid := (a + b) * 0.5
	var gy_mid := (_sample_ground_y(a.x, a.y) + _sample_ground_y(b.x, b.y)) * 0.5
	for side_s: float in [-0.40, 0.40]:
		var rp := mid + nrm * side_s
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new(); rm.size = Vector3(slen + 0.16, 0.09, 0.08)
		rail.mesh = rm; rail.material_override = steel_mat
		rail.position = Vector3(rp.x, gy_mid + 0.08, rp.y)
		rail.rotation.y = yaw
		parent.add_child(rail)

func _build_cave_continuous_minecart_rails() -> void:
	# Continuous 3D iron minecart rails from the South Entrance Tunnel straight through the Central Hub into the West & East drifts!
	# (ZERO isolated cutout rail stubs!)
	var rails_root := Node3D.new()
	rails_root.name = "MinecartRails3D"
	add_child(rails_root)

	# Main Spine from South Entrance Tunnel straight to Central Switch Hub (0, 10.2)
	_build_rail_segment(rails_root, Vector2(0.0, 31.0), Vector2(0.0, 10.2))
	# West Iron Drift Spur
	_build_rail_segment(rails_root, Vector2(0.0, 10.2), Vector2(-10.5, 7.2))
	_build_rail_segment(rails_root, Vector2(-10.5, 7.2), Vector2(-18.5, 3.2))
	# East Silver Workings Spur
	_build_rail_segment(rails_root, Vector2(0.0, 10.2), Vector2( 10.5, 7.2))
	_build_rail_segment(rails_root, Vector2( 10.5, 7.2), Vector2( 18.2, 3.0))

func _build_cave_wall_safety_colliders() -> void:
	# Smooth rounded Cylinder colliders tucked cleanly at the real rock base (sdf > 0.35) on Layer 2 ONLY:
	# - NEVER hijacks Layer-1 mouse ground clicks!
	# - NEVER creates a 1.5m invisible dead-zone or jagged square corners that snag click-to-move / hold-to-walk!
	var wall_sb := StaticBody3D.new()
	wall_sb.name = "CaveRockWallCollider"
	wall_sb.collision_layer = 2
	wall_sb.collision_mask = 0
	add_child(wall_sb)
	const STEP := 0.90
	var x := -38.0
	while x <= 38.0:
		var z := -38.0
		while z <= 34.0:
			# Keep South Exit Tunnel center (abs(x) < 3.0, z > 18) wide open for walking straight out!
			if z >= 18.0 and absf(x) < 3.0:
				z += STEP
				continue
			var sdf := _cave_open_sdf(x, z)
			if sdf > 0.35 and sdf < 2.35:
				var cs := CollisionShape3D.new()
				var cyl := CylinderShape3D.new(); cyl.radius = 0.56; cyl.height = 5.6
				cs.shape = cyl
				cs.position = Vector3(x, 2.6, z)
				wall_sb.add_child(cs)
			z += STEP
		x += STEP

# ==============================================================================
# 2. SLOPE-AWARE CAVERN PATHFINDER & WORLD BOUNDS
# ==============================================================================
func _build_zone_pathfinder() -> void:
	_tighten_all_large_prop_colliders()
	if player != null:
		player.world_bounds_min = Vector2(-36.0, -34.0)
		player.world_bounds_max = Vector2(36.0, 31.5)
	pathfinder.build_from_route_config(self, {
		"world_min": CAVE_WORLD_MIN,
		"world_size": CAVE_WORLD_SIZE,
		"walk_min": Vector2(-35.5, -33.5),
		"walk_max": Vector2(35.5, 30.5),
		"splat_path": CAVE_SPLAT_PATH,
		"water_kind": "none",
		"cliff_slope_check": true,
		"min_walk_y": -0.5,
		"max_walk_slope": 0.78,
		"obstacle_groups": ["VillageProps", "CaveRockWallCollider"],
		"clear_circles": [
			{"pos": Vector2(0.0, 29.0), "r": 2.8},
			{"pos": Vector2(0.0, 26.5), "r": 2.8},
			{"pos": Vector2(0.0, 23.0), "r": 2.8},
			{"pos": Vector2(0.0, 18.0), "r": 2.8},
			{"pos": Vector2(0.0, 12.0), "r": 2.8},
			{"pos": Vector2(-20.0, 1.5), "r": 2.6},
			{"pos": Vector2( 20.0, 0.5), "r": 2.6},
			{"pos": Vector2(  0.0,-22.5), "r": 3.0},
		],
	})

# ==============================================================================
# 3. POPULATE CAVE PROPS, ANIMATED GRIZZLED MINER & LOW-TO-MID ORE GALLERIES
# ==============================================================================
func _populate_zone_content() -> void:
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if npc_root == null:
		npc_root = Node3D.new(); npc_root.name = "VillageNPCs"; add_child(npc_root)
	if props_root == null:
		return

	# 1. Clickable + Walkable Sunlit South Cave Exit Trigger (100% unobstructed!)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunstone_cave_exit",
		"label": "Exit Sunstone Mine Cave -> Sunstone Ridge",
		"pos_xz": CAVE_EXIT_XZ,
		"walk_xz": Vector2(0.0, 26.6),
		"ring_xz": CAVE_EXIT_XZ,
		"glint_pos": Vector3(0.0, 1.5, 27.6),
		"click_radius": 3.4,
		"target_zone": "route5_sunstone_ridge",
		"spawn_pos": Vector3(-15.0, 0.55, 17.6),
		"facing": "south",
	})

	# 2. Clean Trackless Loaded Ore Minecarts seated squarely ON the continuous 3D rails!
	_spawn_cave_prop(props_root, "CaveMinecart_Hub",  "res://assets/sprites/prop-minecart-ore.png", Vector2(-5.4, 8.7), 1.68, false, 0.72)
	_spawn_cave_prop(props_root, "CaveMinecart_West", "res://assets/sprites/prop-minecart-ore.png", Vector2(-16.2, 4.3), 1.65, true,  0.72)
	_spawn_cave_prop(props_root, "CaveMinecart_East", "res://assets/sprites/prop-minecart-ore.png", Vector2( 15.8, 4.2), 1.65, false, 0.72)

	# 3. Burning Cave Wall/Post Torches spawned AFTER GameplayCamera exists so StorybookFire flames face the camera crisply!
	var arch_root := get_node_or_null("MineTimberStructures")
	if arch_root == null:
		arch_root = props_root
	var torch_pts := [
		Vector2( -8.4,  17.6), # South hub SW rock wall
		Vector2(  8.4,  17.6), # South hub SE rock wall
		Vector2( -3.2,   5.4), # Central rock pillar SW face (off tracks!)
		Vector2(  3.2,   5.4), # Central rock pillar SE face (off tracks!)
		Vector2(-11.8,  -6.2), # West north-tunnel outer wall (off road!)
		Vector2( 11.8,  -6.2), # East north-tunnel outer wall (off road!)
		Vector2(-14.8,   9.6), # West drift south rock wall
		Vector2(-28.4,  -4.8), # West Iron Drift NW rock wall behind ore
		Vector2(-18.8,  -6.8), # West Iron Drift north rock wall
		Vector2( 14.8,   9.6), # East drift south rock wall
		Vector2( 29.8,   1.6), # East Silver Workings far-east rock wall
		Vector2( 18.8,  -7.8), # East Silver Workings north rock wall
		# 3 Furthest-North Gold Vault torches (kept in their exact verified spots!)
		Vector2(-10.8, -23.0),
		Vector2( 10.8, -23.0),
		Vector2(  0.0, -28.4),
	]
	for ti in range(torch_pts.size()):
		_build_cave_torch(arch_root, "CaveTorch_%02d" % ti, torch_pts[ti], float(ti) * 1.15)

	# 4. Cozy Underground Mine Supply Crates & Glowing Brass Lantern Clusters (authentic cave lighting!)
	var crate_spots := [
		[Vector2( -3.8,  18.2), false],
		[Vector2(  4.2,  14.2), true],
		[Vector2(-15.2,  -1.8), false],
		[Vector2( 16.5,  -4.2), true],
		[Vector2( -5.2, -25.2), false],
		[Vector2(  5.6, -25.0), true],
	]
	for ci in range(crate_spots.size()):
		var cp: Vector2 = crate_spots[ci][0]
		_spawn_cave_prop(props_root, "CaveCratesLantern_%02d" % ci, "res://assets/sprites/prop-cave-crates-lantern.png", cp, 2.05, bool(crate_spots[ci][1]), 0.82, Color(1.0, 0.94, 0.84, 1.0))
		var cl := OmniLight3D.new()
		cl.light_color = Color(1.0, 0.78, 0.36); cl.light_energy = 1.95; cl.omni_range = 10.5
		cl.position = Vector3(cp.x, 1.65, cp.y)
		props_root.add_child(cl)
		_cave_torch_lights.append({"light": cl, "base": 1.95, "phase": float(ci) * 1.7 + 0.5})

	# 4. Old Grizzled Miner Torrik — Working deep in the East Silver Drift, actively mining, resting & walking with genuine 4-frame walk animation!
	_torrik_idle_tex = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-grizzled-miner.png")
	_torrik_mine_tex = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-grizzled-miner-mine-4f.png")
	_torrik_walk_tex = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-grizzled-miner-walk-4f.png")
	var th := Node3D.new()
	th.name = "grizzled_miner_torrik"
	th.position = Vector3(_torrik_xz.x, _sample_ground_y(_torrik_xz.x, _torrik_xz.y), _torrik_xz.y)
	npc_root.add_child(th)
	_torrik_node = th

	var tsp := Sprite3D.new()
	tsp.name = "Sprite"
	if _torrik_mine_tex != null:
		tsp.texture = _torrik_mine_tex
		tsp.hframes = 4; tsp.vframes = 1; tsp.frame = 0
		tsp.pixel_size = 2.38 / maxf(1.0, float(_torrik_mine_tex.get_height()))
		tsp.centered = false
		tsp.offset = Vector2(-float(_torrik_mine_tex.get_width()) / 8.0, 0.0)
	elif _torrik_idle_tex != null:
		tsp.texture = _torrik_idle_tex
		tsp.pixel_size = 2.18 / maxf(1.0, float(_torrik_idle_tex.get_height()))
		tsp.centered = false
		tsp.offset = Vector2(-float(_torrik_idle_tex.get_width()) * 0.5, 0.0)
	tsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	tsp.position = Vector3(0.0, -0.05, 0.0)
	tsp.shaded = true; tsp.double_sided = true
	tsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; tsp.alpha_scissor_threshold = 0.42
	tsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tsp.modulate = Color(1.0, 0.94, 0.84, 1.0)
	th.add_child(tsp)
	_torrik_sprite = tsp

	# Contact AO shadow beneath Old Miner Torrik
	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ao := MeshInstance3D.new()
		var apm := PlaneMesh.new(); apm.size = Vector2(1.35, 0.72)
		ao.mesh = apm
		var amat := StandardMaterial3D.new()
		amat.albedo_texture = ao_tex; amat.albedo_color = Color(0.06, 0.04, 0.03, 0.72)
		amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		amat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		ao.material_override = amat; ao.position = Vector3(0.0, 0.03, 0.02)
		th.add_child(ao)

	var torrik_inter := {
		"kind": "npc", "id": "grizzled_miner_torrik", "label": "Talk to Old Miner Torrik",
		"pos_xz": _torrik_xz, "pos_y": th.position.y, "walk_xz": _torrik_xz + Vector2(-1.75, 0.85),
		"ring_xz": _torrik_xz, "click_radius": 1.95, "has_4dir": false, "is_npc": true,
		"npc_data": {
			"id": "grizzled_miner_torrik", "name": "Old Miner Torrik",
			"portrait": "res://assets/sprites/npc_hd2d/npc-grizzled-miner.png",
			"lines": [
				"Hah! Easy there, Warden — almost caught a splinter from this stubborn silver seam! Nothing wakes up old bones like swingin' iron in the cool dark.",
				"This mine's the finest training ground in the eastern Highlands: you've got Copper and Tin right off the south entrance shaft, a whole drift of rich Iron to the west, Iron and Silver right here in my east gallery, and gleaming Gold veins back in the north vault past the central pillar.",
				"Lookin' for Mythril, Sunstone, or the truly rare stuff? Heh — you won't strike veins that deep in a frontier hillside mine like this! Rumor says those only run beneath the high volcanic peaks far north of the Highlands Pass."
			],
		},
	}
	_torrik_inter = torrik_inter
	player.interactables.append(torrik_inter)
	_npc_agents.append({
		"id": "grizzled_miner_torrik", "node": th, "sprite": tsp, "mat": null,
		"home": _torrik_xz, "height": 2.18, "base_height": 2.18, "base_tint": Color(1.0, 0.94, 0.84, 1.0),
		"stationary": true, "routine": "", "waypoints": [], "wp_idx": 0, "wait_timer": 0.0, "move_speed": 1.8,
		"has_4dir": false, "walk_tex": null, "walk_diag_tex": null, "idle_tex": _torrik_idle_tex,
		"interactable": torrik_inter, "state": "idle", "timer": 0.0, "target": _torrik_xz,
		"walk_phase": 0.0, "dir4": "right", "dir8": "right", "phase": 0.8, "highlight_timer": 0.0,
	})

	# 5. RUNESCAPE-STYLE LOW-TO-MEDIUM ORE GALLERIES (Strictly inside open chamber floor — ZERO ore near dark cutaway rims!)
	_mining_spots.clear()
	var cave_ores: Array[Dictionary] = [
		# SECTION 1 — SOUTH ENTRY ALCOVES (Lv. 1–10: Copper & Tin, cleanly tucked away from the south cutaway!)
		{"id": "cave_s_copper_0", "pos_xz": Vector2( -8.2, 13.8), "ores": [{"species": "copper_vein", "weight": 100}]},
		{"id": "cave_s_copper_1", "pos_xz": Vector2( -9.6, 11.8), "ores": [{"species": "copper_vein", "weight": 85}, {"species": "tin_vein", "weight": 15}]},
		{"id": "cave_s_copper_2", "pos_xz": Vector2( -6.8, 11.6), "ores": [{"species": "copper_vein", "weight": 100}]},
		{"id": "cave_s_tin_0",    "pos_xz": Vector2(  8.2, 13.6), "ores": [{"species": "tin_vein",    "weight": 100}]},
		{"id": "cave_s_tin_1",    "pos_xz": Vector2(  9.8, 11.6), "ores": [{"species": "tin_vein",    "weight": 85}, {"species": "copper_vein", "weight": 15}]},
		{"id": "cave_s_tin_2",    "pos_xz": Vector2(  6.8, 11.4), "ores": [{"species": "tin_vein",    "weight": 100}]},

		# SECTION 2 — WEST IRON DRIFT (Lv. 22: 6× Dense Iron Veins cleanly inside the well-lit open floor!)
		{"id": "cave_w_iron_0",   "pos_xz": Vector2(-23.8,  4.2), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_iron_1",   "pos_xz": Vector2(-26.8,  2.4), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_iron_2",   "pos_xz": Vector2(-26.4, -0.4), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_iron_3",   "pos_xz": Vector2(-23.8, -2.6), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_iron_4",   "pos_xz": Vector2(-20.4, -3.6), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_iron_5",   "pos_xz": Vector2(-20.2,  4.4), "ores": [{"species": "iron_vein",   "weight": 100}]},

		# SECTION 3 — EAST IRON & SILVER WORKINGS (Lv. 22–35, right where Old Miner Torrik works snug beside cave_e_silver_0!)
		{"id": "cave_e_iron_0",   "pos_xz": Vector2( 22.8,  4.4), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_e_iron_1",   "pos_xz": Vector2( 25.8,  3.8), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_e_iron_2",   "pos_xz": Vector2( 27.6,  1.2), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_e_silver_0", "pos_xz": Vector2( 23.15,-1.55), "ores": [{"species": "silver_vein", "weight": 100}]}, # Snug right at Torrik's pickaxe tip!
		{"id": "cave_e_silver_1", "pos_xz": Vector2( 26.8, -2.4), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_e_silver_2", "pos_xz": Vector2( 25.4, -5.4), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_e_silver_3", "pos_xz": Vector2( 22.2, -6.2), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_e_silver_4", "pos_xz": Vector2( 19.2, -5.6), "ores": [{"species": "silver_vein", "weight": 100}]},

		# SECTION 4 — NORTH DEEP GOLD VAULT (Lv. 35–48: Silver & Gold mid-tier pinnacle!)
		{"id": "cave_n_silver_0", "pos_xz": Vector2( -9.4, -20.8), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_n_silver_1", "pos_xz": Vector2( -8.2, -23.8), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_n_silver_2", "pos_xz": Vector2(  9.4, -20.8), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_n_silver_3", "pos_xz": Vector2(  8.2, -23.8), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_n_gold_0",   "pos_xz": Vector2( -4.2, -26.4), "ores": [{"species": "gold_vein",   "weight": 100}]},
		{"id": "cave_n_gold_1",   "pos_xz": Vector2( -1.6, -27.2), "ores": [{"species": "gold_vein",   "weight": 100}]},
		{"id": "cave_n_gold_2",   "pos_xz": Vector2(  1.6, -27.2), "ores": [{"species": "gold_vein",   "weight": 100}]},
		{"id": "cave_n_gold_3",   "pos_xz": Vector2(  4.2, -26.4), "ores": [{"species": "gold_vein",   "weight": 100}]},
		{"id": "cave_n_gold_4",   "pos_xz": Vector2(  0.0, -24.8), "ores": [{"species": "gold_vein",   "weight": 100}]},
	]
	for sp_cfg in cave_ores:
		_register_mining_spot(props_root, str(sp_cfg["id"]), sp_cfg["pos_xz"], sp_cfg["ores"])

	_upgrade_world_prop_grounding_and_cleanup()
	_cache_occluders_and_lamps()
	_build_zone_pathfinder()

func _spawn_cave_prop(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, add_col_r: float = 0.0, tint: Color = Color(0.92, 0.86, 0.78, 1.0)) -> Node3D:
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
	sp.texture = tex; sp.centered = false
	sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.position = Vector3(0.0, -0.06, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true; sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; sp.alpha_scissor_threshold = 0.36
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = tint
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
		var ww := world_h * aspect
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(clampf(ww * 0.85, 0.9, 3.6), clampf(ww * 0.44, 0.55, 2.2))
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex; smat.albedo_color = Color(0.06, 0.04, 0.03, 0.72)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		ao.material_override = smat; ao.position = Vector3(0.0, 0.025, 0.02)
		holder.add_child(ao)

	if add_col_r > 0.05:
		var sb := StaticBody3D.new(); sb.collision_layer = 2; sb.collision_mask = 0
		var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new()
		cyl.radius = add_col_r; cyl.height = 2.2; cs.shape = cyl; cs.position = Vector3(0.0, 1.1, 0.0)
		sb.add_child(cs); holder.add_child(sb)
	return holder

func _process(delta: float) -> void:
	super._process(delta)
	var t := Time.get_ticks_msec() * 0.001

	# Cozy organic torchlight & brass lantern flicker throughout all 4 cavern chambers!
	for entry in _cave_torch_lights:
		var lt: OmniLight3D = entry["light"]
		if lt != null and is_instance_valid(lt):
			var ph: float = float(entry["phase"])
			var base_e: float = float(entry["base"])
			lt.light_energy = base_e + sin(t * 7.2 + ph) * 0.22 + cos(t * 13.4 + ph * 1.7) * 0.11

	# Gentle natural draft sway on hanging brass mine lanterns
	for le in _cave_hanging_lanterns:
		var pv: Node3D = le.get("pivot", null)
		if pv != null and is_instance_valid(pv):
			var ph: float = float(le["phase"])
			pv.rotation_degrees.z = sin(t * 1.65 + ph) * 2.2
			var hmat: StandardMaterial3D = le.get("hmat", null)
			if hmat != null:
				hmat.albedo_color.a = 0.36 + 0.10 * sin(t * 6.5 + ph)

	# Living 4-phase routine for Old Grizzled Miner Torrik: Mine -> Stand & Rest -> Stroll Around Chamber -> Return & Mine!
	_update_torrik_living_routine(delta, t)

func _set_torrik_sprite_mode(mode: String) -> void:
	if _torrik_sprite == null or not is_instance_valid(_torrik_sprite):
		return
	if mode == "mine" and _torrik_mine_tex != null:
		if _torrik_sprite.texture != _torrik_mine_tex:
			_torrik_sprite.texture = _torrik_mine_tex
			_torrik_sprite.hframes = 4; _torrik_sprite.vframes = 1; _torrik_sprite.frame = 0
			_torrik_sprite.pixel_size = 2.38 / maxf(1.0, float(_torrik_mine_tex.get_height()))
			_torrik_sprite.offset = Vector2(-float(_torrik_mine_tex.get_width()) / 8.0, 0.0)
	elif mode == "walk" and _torrik_walk_tex != null:
		if _torrik_sprite.texture != _torrik_walk_tex:
			_torrik_sprite.texture = _torrik_walk_tex
			_torrik_sprite.hframes = 4; _torrik_sprite.vframes = 1; _torrik_sprite.frame = 0
			_torrik_sprite.pixel_size = 2.34 / maxf(1.0, float(_torrik_walk_tex.get_height()))
			_torrik_sprite.offset = Vector2(-float(_torrik_walk_tex.get_width()) / 8.0, 0.0)
	elif _torrik_idle_tex != null:
		if _torrik_sprite.texture != _torrik_idle_tex:
			_torrik_sprite.texture = _torrik_idle_tex
			_torrik_sprite.hframes = 1; _torrik_sprite.vframes = 1; _torrik_sprite.frame = 0
			_torrik_sprite.pixel_size = 2.18 / maxf(1.0, float(_torrik_idle_tex.get_height()))
			_torrik_sprite.offset = Vector2(-float(_torrik_idle_tex.get_width()) * 0.5, 0.0)

func _sync_torrik_interactable() -> void:
	if _torrik_inter.is_empty():
		return
	var gy := _sample_ground_y(_torrik_xz.x, _torrik_xz.y)
	_torrik_inter["pos_xz"] = _torrik_xz
	_torrik_inter["pos_y"] = gy
	_torrik_inter["ring_xz"] = _torrik_xz
	_torrik_inter["walk_xz"] = _torrik_xz + Vector2(-1.65, 0.75)

func _update_torrik_living_routine(delta: float, t: float) -> void:
	if _torrik_sprite == null or not is_instance_valid(_torrik_sprite) or _torrik_node == null or not is_instance_valid(_torrik_node):
		return
	var is_chatting: bool = (hud != null and bool(hud._any_modal_open))
	if is_chatting:
		_set_torrik_sprite_mode("idle")
		_torrik_sprite.position.y = -0.05
		_torrik_sprite.rotation_degrees.z = 0.0
		if player != null and is_instance_valid(player):
			_torrik_sprite.flip_h = (player.global_position.x < _torrik_xz.x)
		return

	_torrik_state_timer -= delta

	match _torrik_state:
		"mining":
			_set_torrik_sprite_mode("mine")
			_torrik_sprite.flip_h = false
			_torrik_sprite.position.y = -0.05
			_torrik_sprite.rotation_degrees.z = 0.0
			_torrik_anim_t = fposmod(_torrik_anim_t + delta, 1.55)
			var f_idx := 0
			if _torrik_anim_t < 0.38: f_idx = 0
			elif _torrik_anim_t < 0.86: f_idx = 1
			elif _torrik_anim_t < 1.06: f_idx = 2
			else: f_idx = 3
			_torrik_sprite.frame = f_idx
			if f_idx == 3 and _torrik_last_frame != 3:
				var gy := _sample_ground_y(_torrik_xz.x + 0.95, _torrik_xz.y)
				for _s in range(5):
					_spawn_micro_particle(
						Vector3(_torrik_xz.x + 0.95 + randf_range(-0.14, 0.14), gy + randf_range(0.65, 1.05), _torrik_xz.y + randf_range(-0.14, 0.14)),
						Vector3(randf_range(-1.1, 0.4), randf_range(1.1, 2.2), randf_range(-0.6, 0.6)),
						Color(1.0, 0.82, 0.36, 0.95), randf_range(0.08, 0.14), 0.38, -4.8
					)
			_torrik_last_frame = f_idx
			if _torrik_state_timer <= 0.0:
				_torrik_state = "rest"
				_torrik_state_timer = randf_range(4.0, 6.2)
				_torrik_last_frame = -1

		"rest":
			# Take a breather resting his pickaxe on his shoulder & looking around!
			_set_torrik_sprite_mode("idle")
			_torrik_sprite.position.y = -0.05 + sin(t * 2.1) * 0.012
			_torrik_sprite.rotation_degrees.z = 0.0
			if _torrik_state_timer < 2.2:
				_torrik_sprite.flip_h = true
			if _torrik_state_timer <= 0.0:
				# Pick a cozy break spot in the East chamber to stroll over to!
				var break_spots := [
					Vector2(18.0, -2.8), # Supply crates & warm brass lantern
					Vector2(18.8,  2.4), # East minecart & iron seam
					Vector2(24.0, -3.6), # Upper silver veins
					Vector2(20.2,  1.2), # Open cavern stretch
				]
				_torrik_walk_target = break_spots[randi() % break_spots.size()]
				_torrik_state = "walk_out"
				_torrik_state_timer = 10.0

		"walk_out", "walk_back":
			# Genuine 4-frame hand-painted walking animation synced to distance covered (ZERO sliding!)
			_set_torrik_sprite_mode("walk")
			var diff := _torrik_walk_target - _torrik_xz
			var dist := diff.length()
			var spd := 1.72
			if dist <= spd * delta + 0.06 or _torrik_state_timer <= 0.0:
				_torrik_xz = _torrik_walk_target
				_torrik_node.position = Vector3(_torrik_xz.x, _sample_ground_y(_torrik_xz.x, _torrik_xz.y), _torrik_xz.y)
				_torrik_sprite.position.y = -0.05
				_torrik_sprite.rotation_degrees.z = 0.0
				_sync_torrik_interactable()
				if _torrik_state == "walk_out":
					_torrik_state = "break_idle"
					_torrik_state_timer = randf_range(4.2, 6.8)
				else:
					_torrik_state = "mining"
					_torrik_state_timer = randf_range(11.0, 16.0)
					_torrik_anim_t = 0.0
			else:
				var dir := diff / dist
				var step_m := spd * delta
				_torrik_xz += dir * step_m
				_torrik_node.position = Vector3(_torrik_xz.x, _sample_ground_y(_torrik_xz.x, _torrik_xz.y), _torrik_xz.y)
				if absf(dir.x) > 0.06:
					_torrik_sprite.flip_h = (dir.x < 0.0)
				# Distance-driven 4-beat stride cycle (~1.85m full stride = 4 natural walk frames!)
				_torrik_stride_t = fposmod(_torrik_stride_t + (step_m / 1.85) * 4.0, 4.0)
				_torrik_sprite.frame = int(floor(_torrik_stride_t)) % 4
				_torrik_sprite.position.y = -0.05
				_torrik_sprite.rotation_degrees.z = 0.0
				_sync_torrik_interactable()

		"break_idle":
			# Standing comfortably taking a break by the crates/minecart/seams before heading back to work!
			_set_torrik_sprite_mode("idle")
			_torrik_sprite.position.y = -0.05 + sin(t * 2.0) * 0.012
			_torrik_sprite.rotation_degrees.z = 0.0
			if _torrik_state_timer <= 0.0:
				_torrik_walk_target = _torrik_home_xz
				_torrik_state = "walk_back"
				_torrik_state_timer = 10.0
