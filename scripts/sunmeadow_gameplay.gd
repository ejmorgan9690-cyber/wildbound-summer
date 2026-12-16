extends Node3D

# Runtime Gameplay Controller attached to SunmeadowVillage root node.
# Spawns HD-2D Player + Wildkin Follower + Village NPCs + Interactive Doors/Benches/Trees/Fishing/Waystone.

const PlayerScript := preload("res://scripts/player_controller.gd")
const HudScript := preload("res://scripts/hud_controller.gd")
const PathfinderScript := preload("res://scripts/village_pathfinder.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var pathfinder: RefCounted

var _tree_cooldowns: Dictionary = {}
var _farm_animals: Array[Dictionary] = []
var _npc_agents: Array[Dictionary] = []
var _occluders: Array[Dictionary] = []
var _street_lamps: Array[Dictionary] = []
var _talking_npc_id: String = ""
var _tex_cow_stand: Texture2D = null
var _tex_cow_graze: Texture2D = null
var _tex_cow_walk: Texture2D = null
var _tex_horse_stand: Texture2D = null
var _tex_horse_walk: Texture2D = null
var _tex_hen_stand: Texture2D = null
var _tex_hen_peck: Texture2D = null
var _tex_hen_walk: Texture2D = null

# Static circular obstacles in Market Square & village plazas so roaming NPCs NEVER walk through benches/fountains!
const NPC_OBSTACLES: Array[Vector3] = [
	Vector3(0.0, -0.8, 3.0),   # Central Fountain
	Vector3(0.0, -5.0, 1.55),  # BenchNorth
	Vector3(0.0, 2.7, 1.55),   # BenchSouth
	Vector3(-4.2, -1.2, 1.45), # BenchWest
	Vector3(4.2, -1.2, 1.45),  # BenchEast
	Vector3(0.0, 7.6, 1.55),   # Waystone
	Vector3(4.6, 5.2, 1.40),   # Quest Notice Board
	Vector3(-5.4, 4.2, 1.75),  # Produce Cart
	Vector3(-7.1, -2.2, 1.85), # StallBlueNW
	Vector3(-3.3, -7.2, 1.85), # StallRedNNW
	Vector3(3.3, -7.2, 1.85),  # StallGreenNNE
	Vector3(7.1, -2.2, 1.85),  # StallCreamNE
	Vector3(-18.5, 22.8, 4.2), # Red Barn
	Vector3(-8.6, 27.0, 2.4),  # Chicken Coop
]

func _ready() -> void:
	# Spawn HUD
	hud = HudScript.new()
	add_child(hud)
	hud.set_location_name("Sunmeadow Village")

	# Spawn Player right outside Your Home Cottage (or saved doorstep/position)
	player = PlayerScript.new()
	player.is_interior_mode = false
	var start_pos := GameState.return_world_pos
	if start_pos.length() < 0.01:
		start_pos = Vector3(-24.6, 0.0, -10.8)
	player.position = Vector3(start_pos.x, _sample_ground_y(start_pos.x, start_pos.z) + 0.15, start_pos.z)
	add_child(player)

	# Build Road-Aware A* Pathfinder over roads, plazas, obstacles, and BOTH arched bridges!
	pathfinder = PathfinderScript.new()
	pathfinder.build_from_scene(self)
	player.pathfinder = pathfinder

	# Switch from static overview camera to live 3/4 Gameplay Follow Camera
	var overview_cam := get_node_or_null("Concept1OverviewCamera") as Camera3D
	if overview_cam:
		overview_cam.current = false
	var play_cam := get_node_or_null("GameplayCamera") as Camera3D
	if play_cam == null:
		play_cam = Camera3D.new()
		play_cam.name = "GameplayCamera"
		play_cam.fov = 35.0
		add_child(play_cam)
	player.attach_camera(play_cam)

	# Wire HUD <-> Player
	hud.modal_state_changed.connect(func(is_open: bool):
		player.input_locked = is_open
		if not is_open:
			_talking_npc_id = ""
	)
	hud.time_cycle_requested.connect(_cycle_time_of_day)
	hud.zoom_delta_requested.connect(func(dz: float): player.adjust_zoom(dz))
	hud.mobile_vector_changed.connect(func(v: Vector2): player.mobile_move_vec = v)
	hud.mobile_interact_pressed.connect(func():
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
	)
	player.nearest_prompt_changed.connect(hud.set_prompt_text)
	player.interact_triggered.connect(_on_player_interact)
	player.wild_grass_step.connect(_on_wild_grass_encounter)

	# Populate living village NPCs, interactive triggers, grazing farm animals, lamps & see-through occluders
	_spawn_village_npcs()
	_register_world_interactables()
	_cache_ambient_animals()
	_cache_occluders_and_lamps()
	_apply_time_of_day()

	if not GameState.starter_chosen:
		hud.show_toast("Welcome to Sunmeadow Village, %s! Head to the NW Wildbound Guildhall to meet Guildmaster Aldric." % GameState.player_name)

func _sample_ground_y(x: float, z: float) -> float:
	if z < -19.0:
		var north_t := smoothstep(-19.0, -42.0, z)
		var road_x := sin(z * 0.14) * 1.4
		var valley_carve := smoothstep(2.8, 12.0, absf(x - road_x))
		var hill_wave := 0.85 + 0.22 * sin(x * 0.11 + 0.6) + 0.14 * cos(z * 0.15)
		return north_t * north_t * (3.2 + 5.0 * valley_carve) * hill_wave
	return 0.0

func _cache_ambient_animals() -> void:
	_tex_cow_stand = GameState.load_tex("res://assets/sprites/prop-cow-stand-25d.png")
	_tex_cow_graze = GameState.load_tex("res://assets/sprites/prop-cow-graze-25d.png")
	_tex_cow_walk = GameState.load_tex("res://assets/sprites/prop-cow-walk-sheet.png")
	_tex_horse_stand = GameState.load_tex("res://assets/sprites/prop-horse-25d.png")
	_tex_horse_walk = GameState.load_tex("res://assets/sprites/prop-horse-walk-sheet.png")
	_tex_hen_stand = GameState.load_tex("res://assets/sprites/prop-chicken-25d.png")
	_tex_hen_peck = GameState.load_tex("res://assets/sprites/prop-chicken-peck-25d.png")
	_tex_hen_walk = GameState.load_tex("res://assets/sprites/prop-chicken-walk-sheet.png")

	var farms := get_node_or_null("Farmlands")
	if farms == null:
		return

	# 1 Horse gently roaming/grazing west pasture with real 4-frame stepping hooves!
	var horse := farms.get_node_or_null("Horse1") as Node3D
	if horse:
		_farm_animals.append({
			"kind": "horse", "node": horse, "sprite": horse.get_node_or_null("Sprite") as Sprite3D,
			"bounds": Rect2(-25.0, 26.2, 6.2, 5.8), "target": Vector2(horse.position.x, horse.position.z),
			"state": "idle", "timer": 3.5, "speed": 1.05, "base_h": 2.42, "walk_h": 2.48, "walk_phase": 0.0, "sep_r": 2.5, "phase": 0.4,
		})

	# 2 Natural Dairy Cows that step with real 4-frame walking legs, lower heads to graze grass, and never collide!
	var cow_idx := 0
	for cname in ["Cow1", "Cow2"]:
		var cn := farms.get_node_or_null(cname) as Node3D
		if cn:
			_farm_animals.append({
				"kind": "cow", "node": cn, "sprite": cn.get_node_or_null("Sprite") as Sprite3D,
				"bounds": Rect2(-21.5, 26.2, 9.0, 5.8), "target": Vector2(cn.position.x, cn.position.z),
				"state": "graze" if cow_idx == 1 else "idle", "timer": 2.8 + float(cow_idx) * 2.5,
				"speed": 0.85, "base_h": 2.15, "walk_h": 2.20, "graze_h": 1.98, "walk_phase": 0.0, "sep_r": 2.4, "phase": float(cow_idx) * 1.9,
			})
			cow_idx += 1

	# 4 Lively Farm Chickens stepping with real 4-frame legs & pecking inside the coop yard (never overlapping!)
	for i in range(4):
		var hn := farms.get_node_or_null("Hen%d" % i) as Node3D
		if hn:
			_farm_animals.append({
				"kind": "chicken", "node": hn, "sprite": hn.get_node_or_null("Sprite") as Sprite3D,
				"bounds": Rect2(-11.8, 25.8, 6.0, 5.8), "target": Vector2(hn.position.x, hn.position.z),
				"state": "peck" if i % 2 == 0 else "idle", "timer": 1.2 + float(i) * 0.9,
				"speed": 1.15, "base_h": 0.64, "walk_h": 0.66, "peck_h": 0.62, "walk_phase": 0.0, "sep_r": 0.95, "phase": float(i) * 1.4,
			})

func _cache_occluders_and_lamps() -> void:
	# MMO-ready client-side see-through fade when local player walks behind any building or tall village tree!
	var b_root := get_node_or_null("Buildings")
	if b_root:
		for child in b_root.get_children():
			var sp := child.get_node_or_null("Sprite") as Sprite3D
			if sp and sp.texture:
				var w_world := float(sp.texture.get_width()) * sp.pixel_size
				var h_world := float(sp.texture.get_height()) * sp.pixel_size
				_occluders.append({
					"node": child, "sprite": sp,
					"half_w": w_world * 0.44, "depth_z": h_world * 0.85, "cur_tr": 0.0,
				})
	var farms := get_node_or_null("Farmlands")
	if farms:
		for fname in ["CarpenterTimberShed", "ChickenCoop"]:
			var fn := farms.get_node_or_null(fname)
			if fn:
				var sp := fn.get_node_or_null("Sprite") as Sprite3D
				if sp and sp.texture:
					var w_world := float(sp.texture.get_width()) * sp.pixel_size
					var h_world := float(sp.texture.get_height()) * sp.pixel_size
					_occluders.append({
						"node": fn, "sprite": sp,
						"half_w": w_world * 0.42, "depth_z": h_world * 0.78, "cur_tr": 0.0,
					})
	var props := get_node_or_null("VillageProps")
	if props:
		for child in props.get_children():
			if child.name.begins_with("Tree"):
				var sp := child.get_node_or_null("Sprite") as Sprite3D
				if sp and sp.texture:
					var w_world := float(sp.texture.get_width()) * sp.pixel_size
					var h_world := float(sp.texture.get_height()) * sp.pixel_size
					_occluders.append({
						"node": child, "sprite": sp,
						"half_w": w_world * 0.34, "depth_z": h_world * 0.72, "cur_tr": 0.0,
					})

	# Cache all 10 Market Square streetlamp lights & lantern halos for Dusk/Night illumination!
	var plaza := get_node_or_null("MarketSquare")
	if plaza:
		for i in range(10):
			var lnode := plaza.get_node_or_null("Lamp%d" % i)
			if lnode:
				_street_lamps.append({
					"light": lnode.get_node_or_null("LampGlowLight") as OmniLight3D,
					"halo": lnode.get_node_or_null("LampFlameHalo") as MeshInstance3D,
					"phase": float(i) * 1.17,
				})

func _spawn_village_npcs() -> void:
	var npc_root := Node3D.new()
	npc_root.name = "VillageNPCs"
	add_child(npc_root)

	# Unified ~6.5-head Storybook HD-2D Village NPCs (exact proportions & art style matching Wayfarer M1!)
	var npc_defs: Array[Dictionary] = [
		{
			"id": "scout_lena", "name": "Scout Lena", "sprite": "res://assets/sprites/npc_hd2d/npc-scout-lena.png",
			"pos_xz": Vector2(2.6, 5.8), "height": 2.16,
			"lines": [
				"Welcome to Sunmeadow Village, %s! The cobbled Market Square is the heart of our valley." % GameState.player_name,
				"If you haven't bonded with your first Wildkin yet, head up the northwest cobblestone path to the Wildbound Guildhall. Guildmaster Aldric is waiting inside!",
			],
		},
		{
			"id": "herbalist_bram", "name": "Herbalist Bram", "sprite": "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png",
			"pos_xz": Vector2(-3.3, -5.6), "height": 2.26, "shop": "herb_stall",
			"lines": [
				"Stock up on Herb Tonics and River Bait before exploring the outer meadows or crossing the southern bridges!",
			],
		},
		{
			"id": "grocer_claire", "name": "Grocer Claire", "sprite": "res://assets/sprites/npc_hd2d/npc-grocer-claire.png",
			"pos_xz": Vector2(3.3, -5.6), "height": 2.24, "shop": "market_grocer",
			"lines": [
				"Fresh Sunmeadow produce and travel supplies! I also pay fair gold for any berries you harvest or fish you reel in from the river.",
			],
		},
		{
			"id": "baker_talia", "name": "Baker Talia", "sprite": "res://assets/sprites/npc_hd2d/npc-baker-talia.png",
			"pos_xz": Vector2(13.6, 0.2), "height": 2.16, "shop": "bakery",
			"lines": [
				"Smell those fresh Sunberry Tarts? Step inside the bakery anytime, or pick up a warm tart right here to keep your Wildkin lively!",
			],
		},
		{
			"id": "keeper_orin", "name": "Keeper Orin", "sprite": "res://assets/sprites/npc_hd2d/npc-keeper-orin.png",
			"pos_xz": Vector2(18.6, -12.6), "height": 2.26,
			"lines": [
				"The Sunapple tree beside my cottage bears crisp golden-red fruit every few minutes. Give it a solid shake to build your Harvesting skill!",
				"Our village Waystone by the river peninsula hums with ancient Solara energy — touch it anytime to heal your Wildkin and record your journey.",
			],
		},
		{
			"id": "angler_barnaby", "name": "Angler Barnaby", "sprite": "res://assets/sprites/npc_hd2d/npc-angler-barnaby.png",
			"pos_xz": Vector2(-21.5, 7.0), "height": 2.30,
			"lines": [
				"Best fishing in Solara is right here along this sunny bend of Sunmeadow River! Click the shoreline by the mooring stone or press E near the water to cast your line.",
				"Reel in when the bobber hits the green zone — you'll land Sunmeadow Trout, Golden Carp, or even hook a wild aquatic Wildkin!",
			],
		},
		{
			"id": "farmhand_milo", "name": "Farmhand Milo", "sprite": "res://assets/sprites/npc_hd2d/npc-farmhand-milo.png",
			"pos_xz": Vector2(-12.5, 19.6), "height": 2.26,
			"lines": [
				"The horses love grazing inside the southern pasture, and the hens keep the coop busy all morning. Feel free to step inside the Red Barn anytime!",
			],
		},
		{
			"id": "carpenter_rowan", "name": "Carpenter Rowan", "sprite": "res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png",
			"pos_xz": Vector2(18.8, 19.4), "height": 2.28,
			"lines": [
				"Both stone-and-timber bridges were rebuilt to curve right over Sunmeadow River. Solid oak beams — not a squeak when you cross!",
			],
		},
		{
			"id": "apprentice_leo", "name": "Apprentice Leo", "sprite": "res://assets/sprites/npc_hd2d/npc-apprentice-leo.png",
			"pos_xz": Vector2(4.2, 2.2), "height": 2.18,
			"lines": [
				"Have you tried sitting on the benches around the fountain? If you've bonded with a Wildkin, they'll hop right up and sit beside you!",
			],
		},
	]

	for nd in npc_defs:
		var holder := Node3D.new()
		holder.name = str(nd["id"])
		var xz: Vector2 = nd["pos_xz"]
		holder.position = Vector3(xz.x, _sample_ground_y(xz.x, xz.y), xz.y)
		npc_root.add_child(holder)

		var sp := Sprite3D.new()
		var tex := GameState.load_tex(str(nd["sprite"]))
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
		holder.add_child(sp)

		var ao := MeshInstance3D.new()
		ao.name = "ContactAO"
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
			"walk_xz": xz + Vector2(0.0, 1.25),
			"ring_xz": xz,
			"click_radius": 1.5,
			"npc_data": nd,
		}
		player.interactables.append(inter_entry)

		# Clean obstacle-free neighborhood stroll routes (4 animated roamers + 5 comfortable post-keepers!)
		var waypoints: Array[Vector2] = [xz]
		var stationary := true
		var walk_sheet_path := ""
		match str(nd["id"]):
			"scout_lena":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-scout-lena.png"
				waypoints = [Vector2(2.4, 5.4), Vector2(-2.2, 5.4), Vector2(-2.4, 4.2), Vector2(2.2, 4.2)]
			"apprentice_leo":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-apprentice-leo.png"
				waypoints = [Vector2(5.6, 1.2), Vector2(6.0, -3.4), Vector2(4.2, -5.0), Vector2(5.8, -1.2)]
			"keeper_orin":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-keeper-orin.png"
				waypoints = [Vector2(18.6, -12.6), Vector2(22.2, -12.4), Vector2(22.6, -9.8), Vector2(18.8, -10.0)]
			"farmhand_milo":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-farmhand-milo.png"
				waypoints = [Vector2(-12.5, 19.6), Vector2(-7.8, 19.2), Vector2(-11.4, 17.8), Vector2(-14.2, 18.8)]

		_npc_agents.append({
			"id": str(nd["id"]),
			"node": holder,
			"sprite": sp,
			"idle_tex": tex,
			"walk_tex": GameState.load_tex(walk_sheet_path) if not walk_sheet_path.is_empty() else null,
			"height": float(nd["height"]),
			"interactable": inter_entry,
			"waypoints": waypoints,
			"wp_idx": 0,
			"wait_timer": randf_range(1.2, 3.8),
			"move_speed": 1.45,
			"walk_phase": 0.0,
			"dir4": "down",
			"stationary": stationary,
			"phase": randf_range(0.0, TAU),
		})

func _register_world_interactables() -> void:
	# 1. All 11 Enterable Building Doors (click right on the doorway or walk up and press E!)
	for d in GameState.BUILDING_DOORS:
		player.interactables.append({
			"kind": "door",
			"id": d["id"],
			"label": "Enter %s" % d["name"],
			"pos_xz": d["door_xz"],
			"walk_xz": d["exit_xz"],
			"ring_xz": d["door_xz"],
			"click_radius": 2.2,
			"door_data": d,
		})

	# 2. All 4 Inward Fountain Benches (walk to front of bench, sit facing Fountain with Wildkin!)
	for b in GameState.FOUNTAIN_BENCHES:
		player.interactables.append({
			"kind": "bench",
			"id": b["id"],
			"label": "Sit on %s" % b["name"],
			"pos_xz": b["pos_xz"],
			"walk_xz": b["front_xz"],
			"ring_xz": b["pos_xz"],
			"click_radius": 1.4,
			"bench_data": b,
		})

	# 3. Waystone Obelisk & Centered Village Quest Board on Market Square
	player.interactables.append({
		"kind": "waystone",
		"id": "sunmeadow_waystone",
		"label": "Touch Sunmeadow Waystone (Heal & Save)",
		"pos_xz": Vector2(0.0, 7.6),
		"walk_xz": Vector2(0.0, 6.2),
		"ring_xz": Vector2(0.0, 7.6),
		"click_radius": 1.8,
	})
	player.interactables.append({
		"kind": "quest_board",
		"id": "village_quest_board",
		"label": "Read Sunmeadow Quest Board",
		"pos_xz": Vector2(4.6, 5.2),
		"walk_xz": Vector2(3.8, 5.9),
		"ring_xz": Vector2(4.6, 5.2),
		"click_radius": 1.6,
	})

	# 4. Harvestable Fruit Trees (Sunapple & Blossom Peach)
	var fruit_trees: Array[Dictionary] = [
		{"id": "tree_sunapple", "name": "Crisp Sunapple Tree", "item": "crisp_sunapple", "pos_xz": Vector2(20.6, -13.0), "walk_xz": Vector2(20.6, -11.3), "xp": 28},
		{"id": "tree_blossom", "name": "Blossom Peach Tree", "item": "blossom_peach", "pos_xz": Vector2(-20.4, -12.6), "walk_xz": Vector2(-20.4, -10.9), "xp": 36},
	]
	for ft in fruit_trees:
		player.interactables.append({
			"kind": "fruit_tree",
			"id": ft["id"],
			"label": "Shake %s" % ft["name"],
			"pos_xz": ft["pos_xz"],
			"walk_xz": ft["walk_xz"],
			"ring_xz": ft["pos_xz"],
			"click_radius": 2.2,
			"tree_data": ft,
		})

	# 5. Riverbank Fishing Spots (updated West Riverbank spot in open sunlight beside Angler Barnaby!)
	var fish_spots: Array[Dictionary] = [
		{"id": "fish_mooring", "label": "Cast Fishing Rod (West Riverbank)", "pos_xz": Vector2(-20.4, 8.2), "walk_xz": Vector2(-20.4, 7.2)},
		{"id": "fish_peninsula", "label": "Cast Fishing Rod (Waystone Bend)", "pos_xz": Vector2(-3.2, 11.4), "walk_xz": Vector2(-3.2, 10.2)},
		{"id": "fish_east", "label": "Cast Fishing Rod (East Riverbank)", "pos_xz": Vector2(20.5, 13.0), "walk_xz": Vector2(20.5, 14.0)},
	]
	for fs in fish_spots:
		player.interactables.append({
			"kind": "fishing",
			"id": fs["id"],
			"label": fs["label"],
			"pos_xz": fs["pos_xz"],
			"walk_xz": fs["walk_xz"],
			"ring_xz": fs["pos_xz"],
			"click_radius": 2.3,
		})

func _on_player_interact(target: Dictionary) -> void:
	var kind: String = str(target.get("kind", ""))
	match kind:
		"door":
			var d: Dictionary = target["door_data"]
			GameState.current_interior_id = str(d["id"])
			var ex: Vector2 = d["exit_xz"]
			GameState.return_world_pos = Vector3(ex.x, 0.0, ex.y)
			GameState.save_game()
			get_tree().change_scene_to_file("res://scenes/interior_room.tscn")

		"npc":
			var nd: Dictionary = target["npc_data"]
			_talking_npc_id = str(nd["id"])
			# Mutual face-to-face greeting: NPC stops, switches to idle facing Wayfarer M1, and Wayfarer M1 faces NPC!
			for ag in _npc_agents:
				if str(ag["id"]) == _talking_npc_id:
					var n_node: Node3D = ag["node"]
					var n_sp: Sprite3D = ag["sprite"]
					if n_node and n_sp:
						var dx := player.global_position.x - n_node.position.x
						var dz := player.global_position.z - n_node.position.z
						_set_npc_idle_facing(ag, dx, dz)
						player.face_toward_xz(Vector2(n_node.position.x, n_node.position.z))
					break
			var lines_arr: Array[String] = []
			for ln in nd["lines"]:
				lines_arr.append(str(ln))
			var btns: Array[Dictionary] = []
			var shop_type: String = str(nd.get("shop", ""))
			if shop_type == "market_grocer":
				btns.append({"label": "Browse Market Stall", "callback": func(): hud.open_shop_modal("Grocer Claire's Stall", ["crisp_sunapple", "blossom_peach", "earthworm_bait", "aether_prism"])})
			elif shop_type == "herb_stall":
				btns.append({"label": "Browse Herbalist Stall", "callback": func(): hud.open_shop_modal("Herbalist Bram's Remedies", ["herb_tonic", "super_tonic", "earthworm_bait"])})
			elif shop_type == "bakery":
				btns.append({"label": "Browse Hearth Bakery", "callback": func(): hud.open_shop_modal("Talia's Hearth Bakery", ["sunberry_tart", "crisp_sunapple"])})
			hud.open_dialogue(str(nd["name"]), lines_arr, str(nd["sprite"]), btns)

		"quest_board":
			hud.open_dialogue("Sunmeadow Daily Quest Board", [
				"Current Notice: %s" % GameState.get_active_quest_text(),
				"Daily Village Tasks (Coming Soon): Fresh River Trout for Baker Talia, Timber Harvest for Carpenter Rowan, and Rare Wildkin Sightings in the northern hills!",
			])

		"waystone":
			GameState.heal_party_full()
			GameState.return_world_pos = player.global_position
			GameState.save_game()
			hud.show_toast("The Sunmeadow Waystone hums warmly — your Wildkin are fully restored and your adventure is saved!")

		"fruit_tree":
			var td: Dictionary = target["tree_data"]
			var tid: String = str(td["id"])
			var now_s := Time.get_ticks_msec() / 1000.0
			var ready_at: float = float(_tree_cooldowns.get(tid, 0.0))
			if now_s < ready_at:
				hud.show_toast("This tree's branches are still regrowing fresh fruit. Try another tree!")
				return
			_tree_cooldowns[tid] = now_s + 75.0
			var lvl: int = int(GameState.skills["harvesting"]["level"])
			var chance := clampf(0.65 + float(lvl) * 0.012, 0.65, 0.96)
			if randf() <= chance:
				var item_id: String = str(td["item"])
				GameState.add_item(item_id, 1)
				GameState.flags["harvested_first_fruit"] = true
				GameState.add_skill_xp("harvesting", int(td["xp"]))
				hud.show_toast("Shook the branches and harvested a %s! (+%d Harvesting XP)" % [GameState.ITEMS_DB[item_id]["name"], int(td["xp"])])
			else:
				GameState.add_skill_xp("harvesting", 10)
				hud.show_toast("Leaves rustled down, but no ripe fruit dropped this time. (+10 Harvesting XP)")

		"fishing":
			hud.start_fishing_minigame()

func _on_wild_grass_encounter() -> void:
	var pool := ["pipmouse", "peepchick", "cottontuft", "twigsprout"]
	var sp_id: String = pool[randi() % pool.size()]
	hud.start_wild_battle(sp_id, randi_range(2, 4))

# ==============================================================================
# DAY / DUSK / NIGHT LIGHTING CYCLE & SUBTLE AMBIENT MOTION
# ==============================================================================
func _cycle_time_of_day() -> void:
	if GameState.time_of_day == "day":
		GameState.time_of_day = "dusk"
	elif GameState.time_of_day == "dusk":
		GameState.time_of_day = "night"
	else:
		GameState.time_of_day = "day"
	_apply_time_of_day()
	hud.show_toast("Time of Day: %s" % GameState.time_of_day.capitalize())

func _apply_time_of_day() -> void:
	var sun := get_node_or_null("SunLight") as DirectionalLight3D
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if sun == null or we == null or we.environment == null:
		return
	var env := we.environment
	match GameState.time_of_day:
		"day":
			sun.light_color = Color(1.0, 0.92, 0.78)
			sun.light_energy = 0.94
			sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
			env.ambient_light_color = Color(0.76, 0.78, 0.70)
			env.ambient_light_energy = 0.44
			env.tonemap_exposure = 0.90
		"dusk":
			sun.light_color = Color(1.0, 0.62, 0.38)
			sun.light_energy = 0.78
			sun.rotation_degrees = Vector3(-18.0, 62.0, 0.0)
			env.ambient_light_color = Color(0.72, 0.54, 0.56)
			env.ambient_light_energy = 0.40
			env.tonemap_exposure = 0.86
		"night":
			sun.light_color = Color(0.55, 0.70, 0.98)
			sun.light_energy = 0.36
			sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
			env.ambient_light_color = Color(0.26, 0.34, 0.54)
			env.ambient_light_energy = 0.36
			env.tonemap_exposure = 0.80

	# Illuminate all 6 Market Square streetlamps warmly at Dusk & Night!
	var lamp_energy := 0.0
	var lamp_on := false
	if GameState.time_of_day == "dusk":
		lamp_energy = 1.65
		lamp_on = true
	elif GameState.time_of_day == "night":
		lamp_energy = 3.10
		lamp_on = true
	for ldata in _street_lamps:
		var lt: OmniLight3D = ldata["light"]
		var hl: MeshInstance3D = ldata["halo"]
		if lt:
			lt.light_energy = lamp_energy
		if hl:
			hl.visible = lamp_on
	if hud:
		hud._refresh_top_bar()

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_update_farm_animals(delta, t)
	_update_living_npcs(delta, t)
	_update_occlusion_fade(delta)

	# Subtle living lantern flame flicker at Dusk & Night
	if GameState.time_of_day != "day":
		var base_e := 1.65 if GameState.time_of_day == "dusk" else 3.10
		for ldata in _street_lamps:
			var lt: OmniLight3D = ldata["light"]
			if lt:
				lt.light_energy = base_e + sin(t * 7.2 + float(ldata["phase"])) * 0.22 + cos(t * 11.5 + float(ldata["phase"])) * 0.10

func _set_animal_single_tex(sp: Sprite3D, tex: Texture2D, world_h: float) -> void:
	if sp == null or tex == null:
		return
	sp.region_enabled = false
	sp.texture = tex
	sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)

func _set_animal_walk_frame(sp: Sprite3D, sheet: Texture2D, frame_idx: int, world_h: float) -> void:
	if sp == null or sheet == null:
		return
	var cw := float(sheet.get_width()) / 4.0
	var ch := float(sheet.get_height())
	sp.texture = sheet
	sp.region_enabled = true
	sp.region_rect = Rect2(float(frame_idx % 4) * cw, 0.0, cw, ch)
	sp.pixel_size = world_h / maxf(1.0, ch)
	sp.offset = Vector2(-cw * 0.5, 0.0)

func _update_farm_animals(delta: float, t: float) -> void:
	var coop_pos := Vector2(-8.6, 27.0)
	for i in range(_farm_animals.size()):
		var a: Dictionary = _farm_animals[i]
		var node: Node3D = a["node"]
		var sp: Sprite3D = a["sprite"]
		if node == null or sp == null:
			continue
		var kind: String = str(a["kind"])
		var state: String = str(a["state"])
		var bounds: Rect2 = a["bounds"]
		var phase: float = float(a["phase"])
		a["timer"] = float(a["timer"]) - delta

		if state == "walk":
			var tgt: Vector2 = a["target"]
			var cur := Vector2(node.position.x, node.position.z)
			var diff := tgt - cur
			var dist := diff.length()
			if dist < 0.25 or float(a["timer"]) <= 0.0:
				# Arrive -> transition naturally to grazing (cows), idle (horse), or pecking (chickens)!
				if kind == "cow":
					a["state"] = "graze"
					a["timer"] = randf_range(4.2, 8.2)
					_set_animal_single_tex(sp, _tex_cow_graze, float(a["graze_h"]))
				elif kind == "chicken":
					a["state"] = "peck"
					a["timer"] = randf_range(2.0, 4.5)
					_set_animal_single_tex(sp, _tex_hen_peck, float(a["peck_h"]))
				else:
					a["state"] = "idle"
					a["timer"] = randf_range(3.2, 6.5)
					_set_animal_single_tex(sp, _tex_horse_stand, float(a["base_h"]))
				sp.position.y = -0.06
				sp.rotation_degrees.z = 0.0
			else:
				var move_dir := diff.normalized()
				# Live Animal-to-Animal separation + Chicken Coop avoidance so ZERO animals overlap each other!
				var sep_push := Vector2.ZERO
				for j in range(_farm_animals.size()):
					if i == j: continue
					var other_n: Node3D = _farm_animals[j]["node"]
					if other_n == null: continue
					var op := Vector2(other_n.position.x, other_n.position.z)
					var d_vec := cur - op
					var d_len := d_vec.length()
					var min_d := maxf(float(a["sep_r"]), float(_farm_animals[j]["sep_r"]))
					if d_len < min_d and d_len > 0.001:
						sep_push += (d_vec / d_len) * ((min_d - d_len) / min_d) * 1.8
				var coop_d := cur - coop_pos
				if coop_d.length() < 2.25 and coop_d.length() > 0.001:
					sep_push += coop_d.normalized() * 2.0

				var steer := move_dir + sep_push
				if steer.length() > 0.05:
					steer = steer.normalized()
				var step_dist := float(a["speed"]) * delta
				var nx := clampf(node.position.x + steer.x * step_dist, bounds.position.x, bounds.end.x)
				var nz := clampf(node.position.z + steer.y * step_dist, bounds.position.y, bounds.end.y)
				var actual_step := Vector2(nx - node.position.x, nz - node.position.z).length()
				node.position.x = nx
				node.position.z = nz
				if absf(steer.x) > 0.08:
					sp.flip_h = (steer.x < 0.0)

				# Advance REAL 4-frame animated hoof/leg walk cycle synced to actual distance walked!
				var stride_cycle := 0.85 if kind == "chicken" else 1.85
				var wp := fposmod(float(a["walk_phase"]) + (actual_step / stride_cycle) * 4.0, 4.0)
				a["walk_phase"] = wp
				var walk_sheet := _tex_cow_walk if kind == "cow" else (_tex_horse_walk if kind == "horse" else _tex_hen_walk)
				_set_animal_walk_frame(sp, walk_sheet, int(floor(wp)) % 4, float(a["walk_h"]))
				sp.position.y = -0.06 + absf(sin(wp * PI * 0.5)) * (0.025 if kind == "chicken" else 0.018)
				sp.rotation_degrees.z = 0.0
		else:
			if state == "graze":
				sp.rotation_degrees.z = sin(t * 2.6 + phase) * 2.2
				sp.scale.y = 1.0 + sin(t * 2.2 + phase) * 0.016
			elif state == "peck":
				var pk := maxf(0.0, sin(t * 6.5 + phase))
				sp.rotation_degrees.z = (-1.0 if sp.flip_h else 1.0) * pk * 6.5
				sp.scale.y = 1.0 - pk * 0.035
			else:
				sp.rotation_degrees.z = sin(t * 0.9 + phase) * 1.2
				sp.scale.y = 1.0 + sin(t * 1.8 + phase) * 0.012

			if float(a["timer"]) <= 0.0:
				sp.scale = Vector3.ONE
				sp.rotation_degrees.z = 0.0
				var cur := Vector2(node.position.x, node.position.z)
				var rad := 2.4 if kind == "chicken" else 3.6
				# Pick a clear non-overlapping destination inside the pasture!
				var best_pt := cur
				for _try in range(6):
					var cand := Vector2(
						clampf(cur.x + randf_range(-rad, rad), bounds.position.x, bounds.end.x),
						clampf(cur.y + randf_range(-rad, rad), bounds.position.y, bounds.end.y)
					)
					var clear := cand.distance_to(coop_pos) > 2.3
					if clear:
						for j in range(_farm_animals.size()):
							if i == j: continue
							var on: Node3D = _farm_animals[j]["node"]
							if on and cand.distance_to(Vector2(on.position.x, on.position.z)) < float(a["sep_r"]):
								clear = false
								break
					if clear:
						best_pt = cand
						break
				a["target"] = best_pt
				a["state"] = "walk"
				a["timer"] = randf_range(3.5, 6.5)

func _set_npc_walk_frame(ag: Dictionary, dir4: String, frame_idx: int) -> void:
	var sp: Sprite3D = ag["sprite"]
	var wtex: Texture2D = ag["walk_tex"]
	if sp == null or wtex == null:
		return
	var cw := float(wtex.get_width()) / 4.0
	var ch := float(wtex.get_height()) / 3.0
	var row := 0
	var flip := false
	if dir4 == "right":
		row = 1; flip = false
	elif dir4 == "left":
		row = 1; flip = true
	elif dir4 == "up":
		row = 2; flip = false
	else:
		row = 0; flip = false
	sp.texture = wtex
	sp.region_enabled = true
	sp.region_rect = Rect2(float(frame_idx % 4) * cw, float(row) * ch, cw, ch)
	sp.pixel_size = float(ag["height"]) / maxf(1.0, ch)
	sp.offset = Vector2(-cw * 0.5, 0.0)
	sp.flip_h = flip

func _set_npc_idle_facing(ag: Dictionary, dx: float, dz: float) -> void:
	var sp: Sprite3D = ag["sprite"]
	if sp == null:
		return
	if ag["walk_tex"] != null:
		var d4 := "down"
		if absf(dx) > absf(dz) * 1.15:
			d4 = "right" if dx > 0.0 else "left"
		elif dz < -0.25:
			d4 = "up"
		else:
			d4 = "down"
		ag["dir4"] = d4
		# Frame 1 of each row is the clean upright neutral standing pose facing that exact direction!
		_set_npc_walk_frame(ag, d4, 1)
	else:
		var itex: Texture2D = ag["idle_tex"]
		if itex != null:
			sp.region_enabled = false
			sp.texture = itex
			sp.pixel_size = float(ag["height"]) / maxf(1.0, float(itex.get_height()))
			sp.offset = Vector2(-float(itex.get_width()) * 0.5, 0.0)
			if absf(dx) > 0.15:
				sp.flip_h = (dx < 0.0)

func _update_living_npcs(delta: float, t: float) -> void:
	for i in range(_npc_agents.size()):
		var ag: Dictionary = _npc_agents[i]
		var node: Node3D = ag["node"]
		var sp: Sprite3D = ag["sprite"]
		var inter: Dictionary = ag["interactable"]
		var phase: float = float(ag["phase"])
		if node == null or sp == null:
			continue

		node.scale.y = 1.0 + sin(t * 2.2 + phase) * 0.011

		if bool(ag["stationary"]) or str(ag["id"]) == _talking_npc_id or player.input_locked:
			sp.position.y = lerpf(sp.position.y, -0.04, clampf(delta * 10.0, 0.0, 1.0))
			sp.rotation_degrees.z = 0.0
			continue

		var wps: Array = ag["waypoints"]
		if wps.size() < 2:
			continue

		if float(ag["wait_timer"]) > 0.0:
			ag["wait_timer"] = float(ag["wait_timer"]) - delta
			if ag["walk_tex"] != null:
				_set_npc_walk_frame(ag, str(ag["dir4"]), 1)
			sp.position.y = lerpf(sp.position.y, -0.04, clampf(delta * 10.0, 0.0, 1.0))
			continue

		var wp_idx: int = int(ag["wp_idx"]) % wps.size()
		var tgt: Vector2 = wps[wp_idx]
		var cur := Vector2(node.position.x, node.position.z)
		var diff := tgt - cur
		if diff.length() < 0.28:
			ag["wp_idx"] = (wp_idx + 1) % wps.size()
			ag["wait_timer"] = randf_range(2.8, 6.0)
			if ag["walk_tex"] != null:
				_set_npc_walk_frame(ag, "down", 1)
				ag["dir4"] = "down"
		else:
			var steer := diff.normalized()
			# Obstacle repulsion (benches, fountain, waystone, stalls, notice board) + NPC-to-NPC & Player separation!
			for obs in NPC_OBSTACLES:
				var op := Vector2(obs.x, obs.y)
				var dv := cur - op
				var dl := dv.length()
				if dl < obs.z and dl > 0.001:
					steer += (dv / dl) * ((obs.z - dl) / obs.z) * 2.4
			for j in range(_npc_agents.size()):
				if i == j: continue
				var on: Node3D = _npc_agents[j]["node"]
				if on == null: continue
				var dv2 := cur - Vector2(on.position.x, on.position.z)
				var dl2 := dv2.length()
				if dl2 < 1.55 and dl2 > 0.001:
					steer += (dv2 / dl2) * ((1.55 - dl2) / 1.55) * 2.2
			if player != null:
				var dvp := cur - Vector2(player.global_position.x, player.global_position.z)
				var dlp := dvp.length()
				if dlp < 1.35 and dlp > 0.001:
					steer += (dvp / dlp) * ((1.35 - dlp) / 1.35) * 2.0

			if steer.length() > 0.05:
				steer = steer.normalized()
			var step_dist := float(ag["move_speed"]) * delta
			node.position.x += steer.x * step_dist
			node.position.z += steer.y * step_dist
			node.position.y = _sample_ground_y(node.position.x, node.position.z)

			# Choose exact 4-directional facing & advance smooth 4-frame leg/arm stride cycle (ZERO sliding!)
			var d4 := "down"
			if absf(steer.x) > absf(steer.y) * 0.95:
				d4 = "right" if steer.x > 0.0 else "left"
			else:
				d4 = "down" if steer.y > 0.0 else "up"
			ag["dir4"] = d4
			var wp := fposmod(float(ag["walk_phase"]) + (step_dist / 1.75) * 4.0, 4.0)
			ag["walk_phase"] = wp
			_set_npc_walk_frame(ag, d4, int(floor(wp)) % 4)
			sp.position.y = -0.04 + absf(sin(wp * PI * 0.5)) * 0.028

			var live_xz := Vector2(node.position.x, node.position.z)
			inter["pos_xz"] = live_xz
			inter["ring_xz"] = live_xz
			inter["walk_xz"] = live_xz + Vector2(0.0, 1.25)

func _update_occlusion_fade(delta: float) -> void:
	if player == null:
		return
	var px := player.global_position.x
	var pz := player.global_position.z
	for occ in _occluders:
		var node: Node3D = occ["node"]
		var sp: Sprite3D = occ["sprite"]
		if node == null or sp == null:
			continue
		var bx := node.global_position.x
		var bz := node.global_position.z
		# Only fade when the local player is actually tucked behind the structure's roof/back wall!
		var behind := absf(px - bx) < float(occ["half_w"]) and pz < (bz - 0.90) and pz > (bz - float(occ["depth_z"]))
		var target_tr := 0.58 if behind else 0.0
		var cur_tr := lerpf(float(occ["cur_tr"]), target_tr, clampf(delta * 9.0, 0.0, 1.0))
		occ["cur_tr"] = cur_tr
		if cur_tr > 0.02:
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			sp.modulate.a = 1.0 - cur_tr
		else:
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.modulate.a = 1.0
		sp.transparency = 0.0
