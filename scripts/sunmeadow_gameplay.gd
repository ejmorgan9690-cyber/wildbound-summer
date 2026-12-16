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
var _tex_hen_stand: Texture2D = null
var _tex_hen_peck: Texture2D = null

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
	_tex_hen_stand = GameState.load_tex("res://assets/sprites/prop-chicken-25d.png")
	_tex_hen_peck = GameState.load_tex("res://assets/sprites/prop-chicken-peck-25d.png")

	var farms := get_node_or_null("Farmlands")
	if farms == null:
		return

	# 1 Horse gently roaming/grazing west pasture
	var horse := farms.get_node_or_null("Horse1") as Node3D
	if horse:
		_farm_animals.append({
			"kind": "horse", "node": horse, "sprite": horse.get_node_or_null("Sprite") as Sprite3D,
			"bounds": Rect2(-24.8, 25.4, 6.2, 6.2), "target": Vector2(horse.position.x, horse.position.z),
			"state": "idle", "timer": 3.5, "speed": 0.95, "base_h": 2.42, "phase": 0.4,
		})

	# 2 Natural Dairy Cows that wander, lower heads to graze grass, and chew peacefully!
	var cow_idx := 0
	for cname in ["Cow1", "Cow2"]:
		var cn := farms.get_node_or_null(cname) as Node3D
		if cn:
			_farm_animals.append({
				"kind": "cow", "node": cn, "sprite": cn.get_node_or_null("Sprite") as Sprite3D,
				"bounds": Rect2(-21.5, 25.4, 9.2, 6.4), "target": Vector2(cn.position.x, cn.position.z),
				"state": "graze" if cow_idx == 1 else "idle", "timer": 2.8 + float(cow_idx) * 2.5,
				"speed": 0.78, "base_h": 2.15, "graze_h": 1.98, "phase": float(cow_idx) * 1.9,
			})
			cow_idx += 1

	# 4 Lively Farm Chickens wandering & pecking inside the coop yard!
	for i in range(4):
		var hn := farms.get_node_or_null("Hen%d" % i) as Node3D
		if hn:
			_farm_animals.append({
				"kind": "chicken", "node": hn, "sprite": hn.get_node_or_null("Sprite") as Sprite3D,
				"bounds": Rect2(-11.8, 25.4, 6.0, 6.0), "target": Vector2(hn.position.x, hn.position.z),
				"state": "peck" if i % 2 == 0 else "idle", "timer": 1.2 + float(i) * 0.9,
				"speed": 1.15, "base_h": 0.64, "peck_h": 0.62, "phase": float(i) * 1.4,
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

	# Cache all 6 Market Square streetlamp lights & lantern halos for Dusk/Night illumination!
	var plaza := get_node_or_null("MarketSquare")
	if plaza:
		for i in range(6):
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
			"pos_xz": Vector2(-19.5, 14.2), "height": 2.30,
			"lines": [
				"Best fishing in Solara is right here along Sunmeadow River! Click the shoreline by the mooring stone or press E near the water to cast your line.",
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

		# Smart living village patrol routes (roamers stroll neighborhoods; stall/shop keepers stay near posts!)
		var waypoints: Array[Vector2] = [xz]
		var stationary := false
		match str(nd["id"]):
			"scout_lena":
				waypoints = [Vector2(2.6, 5.8), Vector2(-2.8, 5.6), Vector2(-3.2, 2.2), Vector2(2.8, 3.6)]
			"apprentice_leo":
				waypoints = [Vector2(4.2, 2.2), Vector2(5.4, -1.0), Vector2(2.6, -4.6), Vector2(4.6, 0.4)]
			"keeper_orin":
				waypoints = [Vector2(18.6, -12.6), Vector2(21.4, -11.8), Vector2(23.5, -13.2), Vector2(19.6, -10.8)]
			"farmhand_milo":
				waypoints = [Vector2(-12.5, 19.6), Vector2(-9.6, 18.8), Vector2(-14.2, 17.8), Vector2(-15.0, 20.6)]
			"herbalist_bram":
				waypoints = [Vector2(-3.3, -5.6), Vector2(-2.5, -5.4), Vector2(-4.0, -5.5)]
			"grocer_claire":
				waypoints = [Vector2(3.3, -5.6), Vector2(4.0, -5.4), Vector2(2.6, -5.5)]
			"baker_talia":
				waypoints = [Vector2(13.6, 0.2), Vector2(14.5, 0.6), Vector2(13.2, -0.4)]
			"carpenter_rowan":
				waypoints = [Vector2(18.8, 19.4), Vector2(18.0, 18.6), Vector2(19.4, 20.0)]
			"angler_barnaby":
				stationary = true

		_npc_agents.append({
			"id": str(nd["id"]),
			"node": holder,
			"sprite": sp,
			"interactable": inter_entry,
			"waypoints": waypoints,
			"wp_idx": 0,
			"wait_timer": randf_range(1.5, 4.5),
			"move_speed": 1.35 if waypoints.size() >= 4 else 0.72,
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

	# 5. Riverbank Fishing Spots
	var fish_spots: Array[Dictionary] = [
		{"id": "fish_mooring", "label": "Cast Fishing Rod (West Riverbank)", "pos_xz": Vector2(-18.0, 14.5), "walk_xz": Vector2(-17.8, 15.2)},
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
			# Mutual face-to-face greeting: NPC stops & turns toward Wayfarer M1, and Wayfarer M1 faces the NPC!
			for ag in _npc_agents:
				if str(ag["id"]) == _talking_npc_id:
					var n_node: Node3D = ag["node"]
					var n_sp: Sprite3D = ag["sprite"]
					if n_node and n_sp:
						var dx := player.global_position.x - n_node.position.x
						if absf(dx) > 0.15:
							n_sp.flip_h = (dx < 0.0)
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

func _update_farm_animals(delta: float, t: float) -> void:
	for a in _farm_animals:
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
			if dist < 0.22 or float(a["timer"]) <= 0.0:
				# Arrive -> transition naturally to grazing (cows/horse) or pecking (chickens)!
				if kind == "cow":
					a["state"] = "graze"
					a["timer"] = randf_range(4.2, 8.2)
					if _tex_cow_graze != null:
						sp.texture = _tex_cow_graze
						sp.pixel_size = float(a["graze_h"]) / maxf(1.0, float(_tex_cow_graze.get_height()))
						sp.offset = Vector2(-float(_tex_cow_graze.get_width()) * 0.5, 0.0)
				elif kind == "chicken":
					a["state"] = "peck"
					a["timer"] = randf_range(2.0, 4.5)
					if _tex_hen_peck != null:
						sp.texture = _tex_hen_peck
						sp.pixel_size = float(a["peck_h"]) / maxf(1.0, float(_tex_hen_peck.get_height()))
						sp.offset = Vector2(-float(_tex_hen_peck.get_width()) * 0.5, 0.0)
				else:
					a["state"] = "idle"
					a["timer"] = randf_range(3.0, 6.5)
				sp.position.y = -0.06
				sp.rotation_degrees.z = 0.0
			else:
				var step_v := diff.normalized() * float(a["speed"]) * delta
				node.position.x = clampf(node.position.x + step_v.x, bounds.position.x, bounds.end.x)
				node.position.z = clampf(node.position.z + step_v.y, bounds.position.y, bounds.end.y)
				if absf(diff.x) > 0.08:
					sp.flip_h = (diff.x < 0.0)
				# Natural hoof/chicken waddle bob!
				var bob_freq := 11.0 if kind == "chicken" else 5.2
				var bob_amp := 0.045 if kind == "chicken" else 0.032
				sp.position.y = -0.06 + absf(sin(t * bob_freq + phase)) * bob_amp
				sp.rotation_degrees.z = sin(t * bob_freq + phase) * (3.5 if kind == "chicken" else 1.8)
		else:
			# Grazing / Pecking / Idle animation!
			if state == "graze":
				# Gentle natural chewing/munching nod with head down on the grass
				sp.rotation_degrees.z = sin(t * 2.6 + phase) * 2.4
				sp.scale.y = 1.0 + sin(t * 2.2 + phase) * 0.018
			elif state == "peck":
				# Quick cute chicken pecking bobs
				var pk := maxf(0.0, sin(t * 6.5 + phase))
				sp.rotation_degrees.z = (-1.0 if sp.flip_h else 1.0) * pk * 7.5
				sp.scale.y = 1.0 - pk * 0.04
			else:
				sp.rotation_degrees.z = sin(t * 0.9 + phase) * 1.6
				sp.scale.y = 1.0 + sin(t * 1.8 + phase) * 0.012

			if float(a["timer"]) <= 0.0:
				# Lift head & choose a new cozy spot inside the pasture!
				if kind == "cow" and _tex_cow_stand != null:
					sp.texture = _tex_cow_stand
					sp.pixel_size = float(a["base_h"]) / maxf(1.0, float(_tex_cow_stand.get_height()))
					sp.offset = Vector2(-float(_tex_cow_stand.get_width()) * 0.5, 0.0)
				elif kind == "chicken" and _tex_hen_stand != null:
					sp.texture = _tex_hen_stand
					sp.pixel_size = float(a["base_h"]) / maxf(1.0, float(_tex_hen_stand.get_height()))
					sp.offset = Vector2(-float(_tex_hen_stand.get_width()) * 0.5, 0.0)
				sp.scale = Vector3.ONE
				sp.rotation_degrees.z = 0.0

				var cur := Vector2(node.position.x, node.position.z)
				var rad := 2.4 if kind == "chicken" else 3.4
				var nx := clampf(cur.x + randf_range(-rad, rad), bounds.position.x, bounds.end.x)
				var nz := clampf(cur.y + randf_range(-rad, rad), bounds.position.y, bounds.end.y)
				a["target"] = Vector2(nx, nz)
				a["state"] = "walk"
				a["timer"] = randf_range(3.5, 6.5)

func _update_living_npcs(delta: float, t: float) -> void:
	for ag in _npc_agents:
		var node: Node3D = ag["node"]
		var sp: Sprite3D = ag["sprite"]
		var inter: Dictionary = ag["interactable"]
		var phase: float = float(ag["phase"])
		if node == null or sp == null:
			continue

		# Breathing idle always active
		node.scale.y = 1.0 + sin(t * 2.2 + phase) * 0.012

		# Pause completely when stationary OR currently speaking with the player
		if bool(ag["stationary"]) or str(ag["id"]) == _talking_npc_id or player.input_locked:
			sp.position.y = lerpf(sp.position.y, -0.04, clampf(delta * 10.0, 0.0, 1.0))
			sp.rotation_degrees.z = lerpf(sp.rotation_degrees.z, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			continue

		var wps: Array = ag["waypoints"]
		if wps.size() < 2:
			continue

		if float(ag["wait_timer"]) > 0.0:
			ag["wait_timer"] = float(ag["wait_timer"]) - delta
			sp.position.y = lerpf(sp.position.y, -0.04, clampf(delta * 10.0, 0.0, 1.0))
			sp.rotation_degrees.z = lerpf(sp.rotation_degrees.z, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			continue

		var wp_idx: int = int(ag["wp_idx"]) % wps.size()
		var tgt: Vector2 = wps[wp_idx]
		var cur := Vector2(node.position.x, node.position.z)
		var diff := tgt - cur
		if diff.length() < 0.20:
			ag["wp_idx"] = (wp_idx + 1) % wps.size()
			ag["wait_timer"] = randf_range(2.8, 6.5)
		else:
			var step_v := diff.normalized() * float(ag["move_speed"]) * delta
			node.position.x += step_v.x
			node.position.z += step_v.y
			node.position.y = _sample_ground_y(node.position.x, node.position.z)
			if absf(diff.x) > 0.06:
				sp.flip_h = (diff.x < 0.0)
			# Subtle natural walking cadence bob
			sp.position.y = -0.04 + absf(sin(t * 7.2 + phase)) * 0.04
			sp.rotation_degrees.z = sin(t * 7.2 + phase) * 1.6
			# Sync live position back into player's interactables so click-to-talk always walks straight to them!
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
