extends "res://scripts/sunmeadow_gameplay.gd"

# Sunstone Mine Cave — Enterable Deep Subterranean Mining Cavern beneath Sunstone Ridge!
# Extends sunmeadow_gameplay.gd so 100% of Mining pickaxe animations, tool belts, skill capes,
# ore chips, gems, respawns & Wildkin follower work natively underground!
# Progressive RuneScape-style underground ore galleries:
#  - West Gallery (Lv. 22–35): 4× Iron Veins + 4× Silver Veins clustered tight
#  - East Gallery (Lv. 35–48): 4× Silver Veins + 4× Gold Veins clustered tight
#  - Deep North Crystal Chamber (Lv. 60–85): 4× Mythril + 3× Sunstone + 2× Ancient Aether Crystal Veins!

const CAVE_WORLD_MIN := Vector2(-28.0, -28.0)
const CAVE_WORLD_SIZE := Vector2(56.0, 56.0)
const CAVE_SPLAT_PATH := "res://assets/textures/sunstone_mine_cave_splat.png"
const CAVE_EXIT_XZ := Vector2(0.0, 20.5)

var _cave_crystal_lights: Array[OmniLight3D] = []

func _is_sunmeadow_village() -> bool:
	return false

func _get_zone_id() -> String:
	return "sunstone_mine_cave"

func _get_zone_title() -> String:
	return "Sunstone Mine Cave"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(0.0, 0.0, 17.2)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _roll_wild_encounter_level() -> int:
	return randi_range(8, 12)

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
		"gate_markers": [
			{"pos": CAVE_EXIT_XZ, "label": "Exit -> Sunstone Ridge"},
		],
		"extra_buildings": [],
		"poi_icons": [
			{"pos": Vector2(-12.5,  3.5), "icon": "mining", "label": "Iron & Silver Gallery"},
			{"pos": Vector2( 12.5, -6.5), "icon": "mining", "label": "Silver & Gold Gallery"},
			{"pos": Vector2(  0.0,-17.5), "icon": "mining", "label": "Deep Mythril & Sunstone Cavern"},
		],
		"neighbors": [],
	}

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	if player.global_position.z >= 19.8 and absf(player.global_position.x) <= 3.4:
		_transition_to_zone("route5_sunstone_ridge", Vector3(-15.5, 0.0, 16.5), "south")

func _sample_ground_y(x: float, z: float) -> float:
	var roll := 0.06 * sin(x * 0.25) * cos(z * 0.25)
	var edge := smoothstep(18.5, 25.0, maxf(absf(x), absf(z))) * 0.55
	return maxf(0.0, roll + edge)

func _build_zone_geometry() -> void:
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new()
		vp.name = "VillageProps"
		add_child(vp)

	# Subterranean rocky cavern floor mesh!
	const SUBDIV := 72
	var step := CAVE_WORLD_SIZE.x / float(SUBDIV)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(SUBDIV):
		for ix in range(SUBDIV):
			var x0 := CAVE_WORLD_MIN.x + float(ix) * step
			var z0 := CAVE_WORLD_MIN.y + float(iz) * step
			var x1 := x0 + step
			var z1 := z0 + step
			var p00 := Vector3(x0, _sample_ground_y(x0, z0), z0)
			var p10 := Vector3(x1, _sample_ground_y(x1, z0), z0)
			var p01 := Vector3(x0, _sample_ground_y(x0, z1), z1)
			var p11 := Vector3(x1, _sample_ground_y(x1, z1), z1)
			var u00 := Vector2(float(ix) / float(SUBDIV), float(iz) / float(SUBDIV))
			var u10 := Vector2(float(ix + 1) / float(SUBDIV), float(iz) / float(SUBDIV))
			var u01 := Vector2(float(ix) / float(SUBDIV), float(iz + 1) / float(SUBDIV))
			var u11 := Vector2(float(ix + 1) / float(SUBDIV), float(iz + 1) / float(SUBDIV))
			st.set_normal(Vector3.UP); st.set_uv(u00); st.add_vertex(p00)
			st.set_normal(Vector3.UP); st.set_uv(u10); st.add_vertex(p10)
			st.set_normal(Vector3.UP); st.set_uv(u11); st.add_vertex(p11)
			st.set_normal(Vector3.UP); st.set_uv(u00); st.add_vertex(p00)
			st.set_normal(Vector3.UP); st.set_uv(u11); st.add_vertex(p11)
			st.set_normal(Vector3.UP); st.set_uv(u01); st.add_vertex(p01)

	var mesh := st.commit()
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "CaveFloor"
	floor_mi.mesh = mesh
	var fmat := StandardMaterial3D.new()
	fmat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-trodden-earth.jpg")
	fmat.albedo_color = Color(0.46, 0.40, 0.36, 1.0)
	fmat.uv1_scale = Vector3(10.0, 10.0, 10.0)
	fmat.roughness = 0.94
	floor_mi.material_override = fmat
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)

	var sb := StaticBody3D.new()
	sb.name = "GroundCollider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	floor_mi.add_child(sb)

func _build_zone_pathfinder() -> void:
	_tighten_all_large_prop_colliders()
	if player != null:
		player.world_bounds_min = Vector2(-21.5, -22.0)
		player.world_bounds_max = Vector2(21.5, 21.0)
	pathfinder.build_from_route_config(self, {
		"world_min": CAVE_WORLD_MIN,
		"world_size": CAVE_WORLD_SIZE,
		"walk_min": Vector2(-21.5, -22.0),
		"walk_max": Vector2(21.5, 21.0),
		"splat_path": CAVE_SPLAT_PATH,
		"water_kind": "none",
		"obstacle_groups": ["VillageProps"],
		"clear_circles": [
			{"pos": Vector2(0.0, 17.5), "r": 3.0},
			{"pos": Vector2(0.0, 0.0),  "r": 2.8},
			{"pos": Vector2(0.0, -16.5), "r": 3.0},
		],
	})

func _populate_zone_content() -> void:
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if npc_root == null:
		npc_root = Node3D.new(); npc_root.name = "VillageNPCs"; add_child(npc_root)
	if props_root == null:
		return

	# 1. Perimeter Cavern Cliff Walls enclosing the subterranean chamber!
	for x_i in range(-22, 24, 9):
		_spawn_cave_prop(props_root, "CaveWall_N_%d" % (x_i + 30), "res://assets/sprites/prop-terracotta-cliff.png", Vector2(float(x_i), -24.2), 5.6, (x_i % 2 == 0), 0.0, Color(0.54, 0.44, 0.38, 1.0))
		if absf(float(x_i)) > 4.5:
			_spawn_cave_prop(props_root, "CaveWall_S_%d" % (x_i + 30), "res://assets/sprites/prop-terracotta-cliff.png", Vector2(float(x_i), 22.8), 5.4, (x_i % 2 != 0), 0.0, Color(0.50, 0.42, 0.36, 1.0))
	for z_i in range(-20, 22, 9):
		_spawn_cave_prop(props_root, "CaveWall_W_%d" % (z_i + 30), "res://assets/sprites/prop-terracotta-cliff.png", Vector2(-23.5, float(z_i)), 5.4, false, 0.0, Color(0.52, 0.43, 0.37, 1.0))
		_spawn_cave_prop(props_root, "CaveWall_E_%d" % (z_i + 30), "res://assets/sprites/prop-terracotta-cliff.png", Vector2( 23.5, float(z_i)), 5.4, true,  0.0, Color(0.52, 0.43, 0.37, 1.0))

	# 2. Exit Tunnel Archway -> Back outside to Sunstone Ridge!
	_spawn_cave_prop(props_root, "CaveExitArch", "res://assets/sprites/prop-mine-tunnel.png", CAVE_EXIT_XZ + Vector2(0.0, 1.4), 4.6, false, 0.0, Color(1.0, 0.92, 0.76, 1.0))
	var exit_lt := OmniLight3D.new()
	exit_lt.light_color = Color(1.0, 0.88, 0.62); exit_lt.light_energy = 2.6; exit_lt.omni_range = 13.0
	exit_lt.position = Vector3(0.0, 2.5, 19.2)
	props_root.add_child(exit_lt)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunstone_cave_exit",
		"label": "Exit Cave -> Sunstone Ridge",
		"pos_xz": CAVE_EXIT_XZ,
		"walk_xz": Vector2(0.0, 18.8),
		"ring_xz": CAVE_EXIT_XZ,
		"click_radius": 2.9,
		"target_zone": "route5_sunstone_ridge",
		"spawn_pos": Vector3(-15.5, 0.0, 16.5),
		"facing": "south",
	})

	# 3. Underground Mining Props (Minecarts & Warm Cave Lanterns!)
	_spawn_cave_prop(props_root, "CaveMinecart_1", "res://assets/sprites/prop-minecart-ore.png", Vector2(3.6, 12.2), 1.70, false, 0.75)
	_spawn_cave_prop(props_root, "CaveMinecart_2", "res://assets/sprites/prop-minecart-ore.png", Vector2(-3.8, -4.5), 1.70, true, 0.75)
	for lpos: Vector2 in [
		Vector2(-5.8, 14.5), Vector2(3.6, 6.0), Vector2(-11.0, 4.5),
		Vector2(11.0, -5.5), Vector2(-5.5, -15.5), Vector2(5.5, -15.5),
	]:
		_spawn_hd_trail_lantern(props_root, "CaveLantern_%d_%d" % [int(lpos.x + 30), int(lpos.y + 30)], lpos, lpos.x > 0.0)
		var cl := OmniLight3D.new()
		cl.light_color = Color(1.0, 0.74, 0.36); cl.light_energy = 1.95; cl.omni_range = 11.5
		cl.position = Vector3(lpos.x, 2.2, lpos.y)
		props_root.add_child(cl)

	# Glowing Cyan & Sunstone-Gold Crystal Aura Lights in the Deep North Chamber!
	_cave_crystal_lights.clear()
	for cspec in [
		{"pos": Vector3(-5.0, 2.2, -18.5), "col": Color(0.38, 0.92, 1.0)},
		{"pos": Vector3( 5.0, 2.2, -18.5), "col": Color(1.0, 0.72, 0.24)},
		{"pos": Vector3( 0.0, 2.4, -20.5), "col": Color(0.42, 0.96, 0.98)},
	]:
		var crl := OmniLight3D.new()
		crl.light_color = cspec["col"]; crl.light_energy = 2.4; crl.omni_range = 12.5
		crl.position = cspec["pos"]
		props_root.add_child(crl)
		_cave_crystal_lights.append(crl)

	# 4. Master Delver Torrik (Friendly Veteran Miner NPC inside the cave!)
	var txz := Vector2(-3.4, 13.5)
	var ttex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-old-garrick.png")
	var th := Node3D.new(); th.name = "master_delver_torrik"
	th.position = Vector3(txz.x, _sample_ground_y(txz.x, txz.y), txz.y)
	npc_root.add_child(th)
	var tsp := Sprite3D.new()
	if ttex != null:
		tsp.texture = ttex; tsp.pixel_size = 2.15 / maxf(1.0, float(ttex.get_height()))
		tsp.centered = false; tsp.offset = Vector2(-float(ttex.get_width()) * 0.5, 0.0)
	tsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0); tsp.position = Vector3(0.0, -0.04, 0.0)
	tsp.shaded = true; tsp.double_sided = true; tsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	var tcmat := ShaderMaterial.new(); tcmat.shader = CrispCharShader
	tcmat.set_shader_parameter("sprite_tex", ttex); tcmat.set_shader_parameter("sprite_tint", Color(1.0, 0.94, 0.84))
	tsp.material_override = tcmat
	th.add_child(tsp)
	var torrik_inter := {
		"kind": "npc", "id": "master_delver_torrik", "label": "Talk to Master Delver Torrik",
		"pos_xz": txz, "pos_y": th.position.y, "walk_xz": txz + Vector2(1.4, 0.5), "ring_xz": txz,
		"click_radius": 1.85, "has_4dir": false, "is_npc": true,
		"npc_data": {
			"id": "master_delver_torrik", "name": "Master Delver Torrik",
			"portrait": "res://assets/sprites/npc_hd2d/npc-old-garrick.png",
			"lines": [
				"Mind your lantern down here, Warden! You're standing inside the richest mine in the eastern Highlands.",
				"West gallery holds tight Iron and Silver clusters (Lv. 22–35). East gallery is stacked with Silver and Gold (Lv. 35–48). And all the way north in the crystal chamber lie rare Mythril, glowing Sunstone, and Ancient Aether Crystal veins (Lv. 60–85)!"
			],
		},
	}
	player.interactables.append(torrik_inter)
	_npc_agents.append({
		"id": "master_delver_torrik", "node": th, "sprite": tsp, "mat": tcmat,
		"home": txz, "height": 2.15, "base_height": 2.15, "base_tint": Color(1.0, 0.94, 0.84, 1.0),
		"stationary": true, "routine": "", "waypoints": [], "wp_idx": 0, "wait_timer": 0.0, "move_speed": 1.8,
		"has_4dir": false, "walk_tex": null, "walk_diag_tex": null, "idle_tex": ttex,
		"interactable": torrik_inter, "state": "idle", "timer": 0.0, "target": txz,
		"walk_phase": 0.0, "dir4": "down", "dir8": "down", "phase": 0.8, "highlight_timer": 0.0,
	})

	# 5. RUNESCAPE-STYLE UNDERGROUND ORE GALLERIES (3 Progressive Tiers — Dense 3–4 Vein Clusters!)
	_mining_spots.clear()
	var cave_ores: Array[Dictionary] = [
		# WEST GALLERY: 4× Iron + 4× Silver clustered side-by-side!
		{"id": "cave_w_iron_0",   "pos_xz": Vector2(-11.5,  7.2), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_iron_1",   "pos_xz": Vector2(-13.8,  6.4), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_iron_2",   "pos_xz": Vector2(-15.5,  4.5), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_iron_3",   "pos_xz": Vector2(-11.8,  4.2), "ores": [{"species": "iron_vein",   "weight": 100}]},
		{"id": "cave_w_silver_0", "pos_xz": Vector2(-14.5,  0.5), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_w_silver_1", "pos_xz": Vector2(-16.8, -0.4), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_w_silver_2", "pos_xz": Vector2(-15.2, -2.6), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_w_silver_3", "pos_xz": Vector2(-12.8, -2.2), "ores": [{"species": "silver_vein", "weight": 100}]},

		# EAST GALLERY: 4× Silver + 4× Gold clustered side-by-side!
		{"id": "cave_e_silver_0", "pos_xz": Vector2( 10.8,  1.8), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_e_silver_1", "pos_xz": Vector2( 13.2,  1.0), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_e_silver_2", "pos_xz": Vector2( 15.2, -0.8), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_e_silver_3", "pos_xz": Vector2( 12.2, -1.6), "ores": [{"species": "silver_vein", "weight": 100}]},
		{"id": "cave_e_gold_0",   "pos_xz": Vector2( 13.5, -6.2), "ores": [{"species": "gold_vein",   "weight": 100}]},
		{"id": "cave_e_gold_1",   "pos_xz": Vector2( 16.0, -7.2), "ores": [{"species": "gold_vein",   "weight": 100}]},
		{"id": "cave_e_gold_2",   "pos_xz": Vector2( 15.0, -9.8), "ores": [{"species": "gold_vein",   "weight": 100}]},
		{"id": "cave_e_gold_3",   "pos_xz": Vector2( 12.4, -9.2), "ores": [{"species": "gold_vein",   "weight": 100}]},

		# DEEP NORTH CRYSTAL CHAMBER: Higher-Tier Rare Veins (Mythril, Sunstone & Ancient Aether Crystal!)
		{"id": "cave_n_mythril_0",  "pos_xz": Vector2(-8.2, -15.5), "ores": [{"species": "mythril_vein",        "weight": 100}]},
		{"id": "cave_n_mythril_1",  "pos_xz": Vector2(-6.2, -17.5), "ores": [{"species": "mythril_vein",        "weight": 100}]},
		{"id": "cave_n_mythril_2",  "pos_xz": Vector2(-8.8, -18.6), "ores": [{"species": "mythril_vein",        "weight": 100}]},
		{"id": "cave_n_mythril_3",  "pos_xz": Vector2(-4.4, -19.2), "ores": [{"species": "mythril_vein",        "weight": 100}]},
		{"id": "cave_n_sunstone_0", "pos_xz": Vector2( 5.4, -15.8), "ores": [{"species": "sunstone_vein",       "weight": 100}]},
		{"id": "cave_n_sunstone_1", "pos_xz": Vector2( 7.8, -17.2), "ores": [{"species": "sunstone_vein",       "weight": 100}]},
		{"id": "cave_n_sunstone_2", "pos_xz": Vector2( 6.2, -19.4), "ores": [{"species": "sunstone_vein",       "weight": 100}]},
		{"id": "cave_n_aether_0",   "pos_xz": Vector2(-1.4, -20.2), "ores": [{"species": "aether_crystal_vein", "weight": 100}]},
		{"id": "cave_n_aether_1",   "pos_xz": Vector2( 1.6, -20.2), "ores": [{"species": "aether_crystal_vein", "weight": 100}]},
	]
	for sp_cfg in cave_ores:
		_register_mining_spot(props_root, str(sp_cfg["id"]), sp_cfg["pos_xz"], sp_cfg["ores"])

	_upgrade_world_prop_grounding_and_cleanup()
	_cache_occluders_and_lamps()
	_build_zone_pathfinder()

func _spawn_cave_prop(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, add_col_r: float = 0.0, tint: Color = Color(0.88, 0.82, 0.76, 1.0)) -> Node3D:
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
	sp.position = Vector3(0.0, -0.08, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true; sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; sp.alpha_scissor_threshold = 0.36
	sp.modulate = tint
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)
	if add_col_r > 0.05:
		var sb := StaticBody3D.new(); sb.collision_layer = 2; sb.collision_mask = 0
		var cs := CollisionShape3D.new(); var cyl := CylinderShape3D.new()
		cyl.radius = add_col_r; cyl.height = 2.2; cs.shape = cyl; cs.position = Vector3(0.0, 1.1, 0.0)
		sb.add_child(cs); holder.add_child(sb)
	return holder

func _process(delta: float) -> void:
	super._process(delta)
	var t := Time.get_ticks_msec() * 0.001
	for i in range(_cave_crystal_lights.size()):
		var cl := _cave_crystal_lights[i]
		if cl != null and is_instance_valid(cl):
			cl.light_energy = 2.25 + sin(t * 2.2 + float(i) * 1.4) * 0.42
