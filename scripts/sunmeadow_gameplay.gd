extends Node3D

# Runtime Gameplay Controller attached to SunmeadowVillage root node.
# Spawns HD-2D Player + Wildkin Follower + Village NPCs + Interactive Doors/Benches/Trees/Fishing/Waystone.

const PlayerScript := preload("res://scripts/player_controller.gd")
const HudScript := preload("res://scripts/hud_controller.gd")
const PathfinderScript := preload("res://scripts/village_pathfinder.gd")
const CrispCharShader := preload("res://shaders/crisp_character_3d.gdshader")
const StorybookFireScript := preload("res://scripts/storybook_fire.gd")

var player: CharacterBody3D
var hud: CanvasLayer
var pathfinder: RefCounted

var _tree_cooldowns: Dictionary = {}
var _tree_shakes_left: Dictionary = {}
var _tree_sprites: Dictionary = {}
var _farm_animals: Array[Dictionary] = []
var _npc_agents: Array[Dictionary] = []
var _occluders: Array[Dictionary] = []
var _street_lamps: Array[Dictionary] = []
var _window_glows: Array[Dictionary] = []
var _tall_grass_tufts: Array[Dictionary] = []
var _side_cliff_tiles: Array[Dictionary] = []
var _no_starter_grass_toast_cd: float = 0.0
var _bird_chirp_timer: float = 9.0
var _bgm_zone: String = ""
var _talking_npc_id: String = ""
var _barnaby_line_mesh: ImmediateMesh = null
var _barnaby_line_mi: MeshInstance3D = null
var _barnaby_bobber: Node3D = null
var _barnaby_ripple: MeshInstance3D = null
var _barnaby_sprite: Sprite3D = null
var _barnaby_holder: Node3D = null
var _barnaby_quest_marker: Sprite3D = null
var _barnaby_marker_base_y: float = 3.35
var _barnaby_bobber_base: Vector3 = Vector3(-17.80, -0.56, 9.25)
var _windmill_sails_pivot: Node3D = null
var _windmill_tower_sp: Sprite3D = null
var _windmill_sails_sp: Sprite3D = null
var _player_fish_rig: Node3D = null
var _player_line_mesh: ImmediateMesh = null
var _player_bobber: Node3D = null
var _player_bobber_ripple: MeshInstance3D = null
var _player_fish_water_pos: Vector3 = Vector3.ZERO
var _player_fish_spot_id: String = ""
var _player_fish_active: bool = false
var _player_fish_phase: String = "idle"
var _player_fish_on_target: bool = false
var _dynamic_fish_spots: Array[Dictionary] = []
var _fish_spot_respawn_cd: float = 0.0
var _brass_reel_node: Node3D = null
# Live Woodcutting Trees (all non-harvestable village timber trees + new Willow/Ironbark/Yew/Aetherwood groves!)
var _timber_trees: Dictionary = {} # tree_id -> live state Dictionary
var _active_chop_tree_id: String = ""
var _chop_swing_accum: float = 0.0
var _chop_swing_hit_done: bool = false
var _chop_swing_count: int = 0
var _chop_log_progress: float = 0.0
var _chop_session_logs: int = 0
var _chop_dry_swings: int = 0
# Live Harvesting Nodes (Sunapple/Peach trees + 7 progressive flora/fungi tiers across Sunmeadow!)
var _harvest_nodes: Dictionary = {} # node_id -> live state Dictionary
var _active_harvest_node_id: String = ""
var _harvest_swing_accum: float = 0.0
var _harvest_swing_hit_done: bool = false
var _harvest_swing_count: int = 0
var _harvest_progress: float = 0.0
var _harvest_session_items: int = 0
var _harvest_dry_swings: int = 0
# Live Mining Spawn Spots (Weighted Ore Vein Spots — 1 test Copper Vein in Sunmeadow woods, full 8-tier DB ready for future caves!)
var _mining_spots: Dictionary = {} # spot_id -> live state Dictionary
var _active_mining_spot_id: String = ""
var _mine_swing_accum: float = 0.0
var _mine_swing_hit_done: bool = false
var _mine_swing_count: int = 0
var _mine_progress: float = 0.0
var _mine_session_ores: int = 0
var _mine_dry_swings: int = 0
# Live Cooking Campfires (permanent Village Kettle + OSRS-style Player-Lit Log Campfires!) & Batch Cooking!
var _campfires: Dictionary = {} # fire_id -> state Dictionary
var _campfire_seq: int = 1
var _cook_active: bool = false
var _cook_fire_id: String = ""
var _cook_recipe_id: String = ""
var _cook_remaining: int = 0
var _cook_progress: float = 0.0
var _cook_sizzle_done: bool = false
var _cook_session_ok: int = 0
var _cook_session_burnt: int = 0
var _cook_anim_t: float = 0.0
var _stoke_active: bool = false
var _stoke_fire_id: String = ""
var _stoke_log_id: String = ""
var _stoke_remaining: int = 0
var _stoke_progress: float = 0.0
var _stoke_session_done: int = 0
# Timed Animated 7-Tool Kindling Fire-Starting (Unlit Timber Stack + Bespoke Per-Tool Spark/Lightning/Sun-Beam/Solara VFX!)
var _ignite_active: bool = false
var _ignite_log_id: String = ""
var _ignite_fs_id: String = ""
var _ignite_pos_xz: Vector2 = Vector2.ZERO
var _ignite_elapsed: float = 0.0
var _ignite_dur: float = 10.0
var _ignite_spark_cd: float = 0.0
var _ignite_pile_root: Node3D = null
# Overhead Battle Crest / Favor / Torin Quest Markers across Village & Routes
var _challenger_markers: Dictionary = {} # npc_id -> {sprite, base_y}
# Outdoor Quest Markers above Sunmeadow Building Doors (for all indoor quest givers!) & Windmill Quest Beacon
var _building_door_markers: Dictionary = {} # door_id -> {sprite, base_y}
var _windmill_quest_beacon: Node3D = null
var _windmill_beacon_ring: MeshInstance3D = null
var _windmill_beacon_sp: Sprite3D = null
var _windmill_beacon_base_y: float = 0.0
var _windmill_beacon_spark_cd: float = 0.0
var _windmill_click_pulse: float = 0.0
# Timed Animated Windmill Wheat Milling (2.8s per sheaf — unlocked via Miller Pip's "The Jammed Millstone" quest!)
var _mill_active: bool = false
var _mill_remaining: int = 0
var _mill_done: int = 0
var _mill_progress: float = 0.0
var _mill_dur: float = 2.8
var _mill_anim_t: float = 0.0
var _mill_dust_cd: float = 0.0
var _mill_pos_xz: Vector2 = Vector2(29.35, 19.95)
# Hand-painted Village Yard Scenery (flowers & mossy town stones) + Ambient Wildlife (butterflies & tree-roosting songbirds!)
var _village_flower_spots: Array[Vector3] = []
var _yard_flower_sprites: Array[Dictionary] = []
var _ambient_butterflies: Array[Dictionary] = []
var _ambient_songbirds: Array[Dictionary] = []
var _ambient_frogs: Array[Dictionary] = []
var _ambient_jump_fish: Array[Dictionary] = []
var _ambient_water_ripples: Array[Dictionary] = []
var _woodland_fauna: Array[Dictionary] = [] # Natural wandering Rabbits & Deer on wilderness routes (8-Dir + Skittish Hunting AI!)
var _hunting_trap_nodes: Dictionary = {} # trap_uid -> {root, lbl, interactable}
var _hunting_target_fauna: Dictionary = {}
var _hunting_aim_origin_xz: Vector2 = Vector2.ZERO
var _hunting_auto_draw_t: float = 0.0
var _hunting_auto_draw_uid: String = ""
var _hunting_loot_bags: Array[Dictionary] = [] # Clickable 3D leather loot pouches dropped on the ground!
var _ground_book_nodes: Dictionary = {} # drop_id -> {"root": Node3D, "interactable": Dictionary}
var _ground_book_prune_accum: float = 0.0
var _book_aura_entries: Array[Dictionary] = [] # Soft radiating golden aura halos around ground lore books!
var _hunting_loot_seq: int = 1
var _loot_ring_tex: ImageTexture = null
var _loot_beam_tex: ImageTexture = null
var _hunting_track_prints: Array[Dictionary] = [] # Clean ground hoof/paw prints left by wounded wildlife
var _hunt_hoof_tex: ImageTexture = null
var _hunt_paw_tex: ImageTexture = null
var _hunter_invuln_t: float = 0.0
var _hunter_regen_t: float = 0.0
var _hunter_knockout_active: bool = false
var _tex_rabbit_8dir: Texture2D = null
var _tex_deer_8dir: Texture2D = null
var _tex_doe_8dir: Texture2D = null
var _tex_ghost_stag_8dir: Texture2D = null
var _tex_bear_8dir: Texture2D = null
var _tex_wolf_8dir: Texture2D = null
var _tex_boar_8dir: Texture2D = null
var _extra_angler_rigs: Array[Dictionary] = []
var _tex_rabbit_idle: Texture2D = null
var _tex_rabbit_hop: Texture2D = null
var _tex_deer_stand: Texture2D = null
var _tex_deer_graze: Texture2D = null
var _tex_doe_graze: Texture2D = null
var _tex_ghost_stag_graze: Texture2D = null
var _tex_deer_walk: Texture2D = null
var _tree_magic_fx: Array[Dictionary] = []
var _chimney_smoke_nodes: Array[CPUParticles3D] = []
var _firefly_glow_tex: ImageTexture = null
var _lantern_glow_tex: ImageTexture = null
var _wildlife_root: Node3D = null
var _fish_jump_timer: float = 2.6
var _frog_ribbit_cd: float = 0.0
var _zone_transitioning: bool = false
var _zone_gate_grace: float = 1.25
var _tex_cow_stand: Texture2D = null
var _tex_cow_graze: Texture2D = null
var _tex_cow_walk: Texture2D = null
var _tex_horse_stand: Texture2D = null
var _tex_horse_walk: Texture2D = null
var _tex_hen_stand: Texture2D = null
var _tex_hen_peck: Texture2D = null
var _tex_hen_walk: Texture2D = null
var _chicken_feed_target: Vector2 = Vector2.ZERO
var _chicken_feed_timer: float = 0.0
var _micro_particles: Array[Dictionary] = []
var _micro_particle_root: Node3D = null
var _micro_particle_mesh: QuadMesh = null
var _soft_dot_tex: ImageTexture = null
var _prev_time_of_day: String = ""
var _dusk_ignite_elapsed: float = 99.0
var _world_life_root: Node3D = null
var _ambient_fireflies: Array[Dictionary] = []
var _ambient_lamp_moths: Array[Dictionary] = []
var _ambient_drifters: Array[Dictionary] = []
var _world_interactable_sparkles: Array[Dictionary] = []
var _world_sparkle_tex: ImageTexture = null
var _storm_puddles: Array[Dictionary] = []
var _mud_track_decals: Array[Dictionary] = []
var _puddle_wetness: float = 0.0
var _rain_ripple_timer: float = 0.45
var _ambient_dragonflies: Array[Dictionary] = []
var _village_pets: Array[Dictionary] = []
var _active_pet_anim: Dictionary = {} # {"pet": Dictionary, "mode": "head"|"belly", "timer": float, "elapsed": float, "heart_t": float}
var _rowan_stump_log: Node3D = null
var _split_log_pieces: Array[Dictionary] = []
var _pond_rowboat: Dictionary = {}
var _ambient_squirrels: Array[Dictionary] = []
var _ambient_turtles: Array[Dictionary] = []
var _lily_pad_nodes: Array[Dictionary] = []
var _night_owl_timer: float = 22.0

# Static circular obstacles in Market Square & village plazas so roaming NPCs NEVER walk through benches/fountains!
const NPC_OBSTACLES: Array[Vector3] = [
	Vector3(0.0, -0.8, 3.0),   # Central Fountain
	Vector3(0.0, 2.7, 1.55),   # BenchSouth
	Vector3(-4.2, -1.2, 1.45), # BenchWest
	Vector3(4.2, -1.2, 1.45),  # BenchEast
	Vector3(0.0, 7.6, 1.55),   # Waystone
	Vector3(-4.5, -13.2, 1.55), # South-Facing Quest Notice Board
	Vector3(-5.4, 4.2, 1.75),  # Produce Cart
	Vector3(-7.1, -2.2, 1.85), # StallBlueNW
	Vector3(-3.3, -7.2, 1.85), # StallRedNNW
	Vector3(3.3, -7.2, 1.85),  # StallGreenNNE
	Vector3(7.1, -2.2, 1.85),  # StallCreamNE
	Vector3(-18.5, 22.8, 4.2), # Red Barn
	Vector3(-8.6, 27.0, 2.4),  # Chicken Coop
]

# ==============================================================================
# VIRTUAL ZONE HOOKS (Overridden cleanly by surrounding open-world routes!)
# ==============================================================================
func _is_sunmeadow_village() -> bool:
	return true

func _get_zone_id() -> String:
	return "sunmeadow_village"

func _get_zone_title() -> String:
	return "Sunmeadow Village"

func _is_rift_crisis_active() -> bool:
	return bool(GameState.flags.get("seen_prologue_cutscene", false)) and not bool(GameState.flags.get("seen_guildhall_cutscene", false))

func _get_zone_bgm() -> String:
	if _is_sunmeadow_village() and _is_rift_crisis_active():
		return "rift_omen"
	return "village"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(-2.4, 0.0, 7.6)

func _get_minimap_config() -> Dictionary:
	return {
		"world_min": Vector2(-48.0, -42.0),
		"world_size": Vector2(96.0, 80.0),
		"splat_path": "res://assets/textures/sunmeadow_splat.png",
		"water_kind": "river",
		"has_bridges": true,
		"has_fountain": true,
		"has_doors": true,
		"gate_markers": [
			{"pos": Vector2(-0.2, -38.4), "label": "North: Route 1"},
			{"pos": Vector2(-46.0, -0.75), "label": "West: Route 2"},
			{"pos": Vector2(46.2, -0.90), "label": "East: Route 3"},
		],
		"neighbors": [
			{
				"side": "north", "seam": -39.2,
				"splat_path": "res://assets/textures/route1_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(-0.2, -79.8), "is_forest": true,
			},
			{
				"side": "west", "seam": -46.0,
				"splat_path": "res://assets/textures/route2_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(-87.2, -2.55), "is_forest": true,
				"river_points": [Vector2(-35.2, 18.95), Vector2(-51.2, 16.95), Vector2(-65.2, 12.45), Vector2(-77.2, 6.45)],
			},
			{
				"side": "east", "seam": 46.2,
				"splat_path": "res://assets/textures/route3_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(87.4, -2.70), "is_forest": true,
				"river_points": [Vector2(41.4, 11.9), Vector2(50.4, 12.9), Vector2(57.4, 17.1), Vector2(61.4, 24.8), Vector2(63.2, 35.8)],
			},
		],
	}

func _build_zone_geometry() -> void:
	pass

static var _merchant_ribbon_tex: ImageTexture = null

static func _get_merchant_ribbon_tex() -> ImageTexture:
	if _merchant_ribbon_tex != null:
		return _merchant_ribbon_tex
	var w := 384
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var notch := 26.0
	for y in range(h):
		var yn := float(y) / float(h - 1)
		var v_dist := absf(yn - 0.5) * 2.0
		var x_cut := notch * (1.0 - v_dist)
		var top_col := Color(0.16, 0.115, 0.08, 0.90)
		var bot_col := Color(0.085, 0.06, 0.042, 0.94)
		var base_col := top_col.lerp(bot_col, yn)
		for x in range(w):
			var lx := float(x)
			var rx := float(w - 1 - x)
			var edge_d := minf(lx, rx) - x_cut
			if edge_d < 0.0:
				continue
			var y_edge := minf(float(y), float(h - 1 - y))
			if y_edge < 4.0:
				continue
			var outer_d := minf(edge_d, y_edge - 4.0)
			if outer_d < 2.2:
				img.set_pixel(x, y, Color(0.86, 0.70, 0.34, clampf(outer_d / 1.2, 0.45, 0.96)))
			elif outer_d >= 5.0 and outer_d < 6.4 and lx > notch + 10.0 and rx > notch + 10.0:
				img.set_pixel(x, y, Color(0.94, 0.80, 0.42, 0.34))
			else:
				img.set_pixel(x, y, base_col)
	for cx in [34, w - 35]:
		var cy := h / 2
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				if abs(dx) + abs(dy) <= 5:
					img.set_pixel(cx + dx, cy + dy, Color(0.98, 0.84, 0.44, 0.96))
	_merchant_ribbon_tex = ImageTexture.create_from_image(img)
	return _merchant_ribbon_tex

func _create_merchant_overhead_tag(holder: Node3D, tag_text: String, y_height: float) -> Node3D:
	var parts := tag_text.split("\n")
	var npc_name := parts[0].strip_edges() if parts.size() >= 1 else tag_text
	var role_sub := parts[1].replace("[", "").replace("]", "").strip_edges() if parts.size() >= 2 else ""

	var root_t := Node3D.new()
	root_t.name = "MerchantOverheadTag"
	root_t.position = Vector3(0.0, y_height + 0.96, -0.18)
	root_t.visible = false
	holder.add_child(root_t)

	var max_chars := maxi(npc_name.length(), role_sub.length() + 4)
	var world_w := clampf(float(max_chars) * 0.125 + 0.88, 2.40, 3.80)
	var world_h := 0.76 if not role_sub.is_empty() else 0.48

	var bg := Sprite3D.new()
	bg.name = "MerchantTagBg"
	bg.texture = _get_merchant_ribbon_tex()
	bg.centered = true
	bg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bg.shaded = false
	bg.no_depth_test = true
	bg.render_priority = 10
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.pixel_size = 1.0
	bg.scale = Vector3(world_w / 384.0, world_h / 96.0, 1.0)
	bg.modulate = Color(1.0, 1.0, 1.0, 0.0)
	root_t.add_child(bg)

	var l_name := Label3D.new()
	l_name.name = "TagNameLbl"
	l_name.text = npc_name
	l_name.font_size = 38
	l_name.outline_size = 6
	l_name.pixel_size = 0.0066
	l_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l_name.no_depth_test = true
	l_name.render_priority = 11
	l_name.modulate = Color(1.0, 0.98, 0.90, 0.0)
	l_name.outline_modulate = Color(0.06, 0.04, 0.02, 0.0)
	l_name.position = Vector3.ZERO
	l_name.offset = Vector2(0.0, 19.5 if not role_sub.is_empty() else 0.0)
	root_t.add_child(l_name)

	if not role_sub.is_empty():
		var l_sub := Label3D.new()
		l_sub.name = "TagSubLbl"
		l_sub.text = "✦ %s ✦" % role_sub
		l_sub.font_size = 28
		l_sub.outline_size = 5
		l_sub.pixel_size = 0.0062
		l_sub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l_sub.no_depth_test = true
		l_sub.render_priority = 11
		l_sub.modulate = Color(1.0, 0.85, 0.40, 0.0)
		l_sub.outline_modulate = Color(0.06, 0.04, 0.02, 0.0)
		l_sub.position = Vector3.ZERO
		l_sub.offset = Vector2(0.0, -21.0)
		root_t.add_child(l_sub)

	return root_t

func _update_merchant_overhead_tags() -> void:
	if player == null or not is_instance_valid(player):
		return
	var pxz := Vector2(player.global_position.x, player.global_position.z)
	for ag in _npc_agents:
		var tag_root: Node3D = ag.get("shop_tag_lbl", null)
		var nd: Node3D = ag.get("node", null)
		if tag_root == null or nd == null or not is_instance_valid(tag_root) or not is_instance_valid(nd):
			continue
		var d := pxz.distance_to(Vector2(nd.position.x, nd.position.z))
		var alpha := clampf((10.2 - d) / 3.0, 0.0, 1.0)
		tag_root.visible = alpha > 0.02
		if tag_root.visible:
			var bg := tag_root.get_node_or_null("MerchantTagBg") as Sprite3D
			if bg != null:
				bg.modulate = Color(1.0, 1.0, 1.0, alpha)
			var ln := tag_root.get_node_or_null("TagNameLbl") as Label3D
			if ln != null:
				ln.modulate = Color(1.0, 0.97, 0.88, alpha)
				ln.outline_modulate = Color(0.08, 0.05, 0.02, alpha * 0.95)
			var ls := tag_root.get_node_or_null("TagSubLbl") as Label3D
			if ls != null:
				ls.modulate = Color(0.98, 0.80, 0.36, alpha)
				ls.outline_modulate = Color(0.08, 0.05, 0.02, alpha * 0.95)

func _build_zone_pathfinder() -> void:
	_tighten_all_building_colliders()
	_tighten_all_large_prop_colliders()
	pathfinder.build_from_scene(self)

func _tighten_all_building_colliders() -> void:
	# Prevent players from EVER clipping underneath side/corner walls of houses or buildings!
	# Expands undersized building BoxShape3Ds to match each sprite's actual painted stone foundation width
	# while mathematically preserving full clearance around every front door exit_xz apron.
	var door_exits: Array[Vector2] = []
	for d in GameState.BUILDING_DOORS:
		if d.has("exit_xz"):
			door_exits.append(d["exit_xz"])
	for container_name: String in ["Buildings", "Farmlands", "VillageProps"]:
		var grp := get_node_or_null(container_name)
		if grp == null:
			continue
		for child in grp.get_children():
			if not (child is Node3D):
				continue
			var cn := child.name.to_lower()
			var is_bldg := (container_name == "Buildings") or (cn in ["carpentertimbershed", "chickencoop", "r2garrickcabin", "r2northwoodlandshack", "r2southwoodlandshack"])
			if not is_bldg:
				continue
			var sp := child.get_node_or_null("Sprite") as Sprite3D
			var sb := child.get_node_or_null("Collider") as StaticBody3D
			if sp == null or sp.texture == null or sb == null:
				continue
			var cs: CollisionShape3D = null
			for sc in sb.get_children():
				if sc is CollisionShape3D and (sc as CollisionShape3D).shape is BoxShape3D:
					cs = sc as CollisionShape3D
					break
			if cs == null:
				continue
			var bs := (cs.shape as BoxShape3D).duplicate() as BoxShape3D
			cs.shape = bs
			var world_w := float(sp.texture.get_width()) * sp.pixel_size * absf(sp.scale.x)
			if world_w < 2.5:
				continue
			# Target width covers 85% of painted building width (matching actual stone foundation walls left-to-right!)
			var cur_w := bs.size.x
			var cur_d := bs.size.z
			var target_w := maxf(cur_w, world_w * 0.85)
			var target_d := maxf(cur_d, 4.15)
			var h_pos := (child as Node3D).global_position
			var sb_off := sb.position
			var half_w := target_w * 0.5
			var half_d := target_d * 0.5
			var z_min := sb_off.z - half_d
			var z_max := sb_off.z + half_d
			var x_min := sb_off.x - half_w
			var x_max := sb_off.x + half_w
			# Guarantee at least 0.92m open walkable clearance around EVERY building doorstep exit_xz!
			for ex in door_exits:
				var rel := Vector2(ex.x - h_pos.x, ex.y - h_pos.z)
				if absf(rel.x) <= half_w + 1.15 and absf(rel.y) <= half_d + 1.65:
					# If doorstep is primarily South of building center, trim front z_max cleanly behind doorstep
					if rel.y > 0.35 and rel.y >= absf(rel.x) * 0.45:
						z_max = minf(z_max, rel.y - 0.92)
					elif rel.x > 0.5:
						x_max = minf(x_max, rel.x - 0.92)
					elif rel.x < -0.5:
						x_min = maxf(x_min, rel.x + 0.92)
			# Ensure collider front stays at least slightly in front of sprite plane (z >= +0.42) so hero NEVER slips behind sprite z=0 into front walls!
			if z_max < 0.42 and (z_max > -0.6):
				z_max = maxf(z_max, 0.38)
			var final_w := maxf(cur_w, x_max - x_min)
			var final_d := maxf(cur_d * 0.90, z_max - z_min)
			bs.size = Vector3(final_w, bs.size.y, final_d)
			sb.position = Vector3((x_min + x_max) * 0.5, sb_off.y, (z_min + z_max) * 0.5)

func _tighten_all_large_prop_colliders() -> void:
	# Prevent the player or companion Wildkin from EVER clipping underneath tents, woodpiles, market stalls,
	# wagons, carts, shrines, wells, or large boulders/outcrops across ALL maps!
	# Upgrades undersized circular colliders into exact ground-footprint BoxShape3Ds whose front edge sits cleanly
	# ahead of the -18 deg tilted 2.5D sprite plane (zero "hovering tent" clipping!), while keeping NPC talk spots open.
	var npc_spots: Array[Vector2] = []
	if player != null and "interactables" in player:
		for inter_v in player.interactables:
			var inter: Dictionary = inter_v
			if str(inter.get("kind", "")) == "npc" and inter.has("pos_xz"):
				npc_spots.append(inter["pos_xz"])
	var prop_keywords := ["tent", "woodpile", "firewood", "stall", "wagon", "cart", "drying", "fishrack", "shrine", "well", "outcrop", "boulder", "gazebo", "coop", "shed", "rack", "crate"]
	for container_name: String in ["VillageProps", "NPCs", "Farmlands"]:
		var grp := get_node_or_null(container_name)
		if grp == null:
			continue
		for child in grp.get_children():
			if not (child is Node3D):
				continue
			var cn := child.name.to_lower()
			var tpath := str(child.get_meta("prop_tex_path")).to_lower() if child.has_meta("prop_tex_path") else ""
			if "tree" in cn or "gate" in cn or "bridge" in cn or "fence" in cn or "campfire" in cn or "mining" in cn or "harvest" in cn or "hollow_log" in cn:
				continue
			var matched := false
			for kw in prop_keywords:
				if kw in cn or kw in tpath:
					matched = true
					break
			if not matched:
				continue
			var sp: Sprite3D = child.get_node_or_null("Sprite") as Sprite3D
			if sp == null:
				for ch in child.get_children():
					if ch is Sprite3D:
						sp = ch as Sprite3D
						break
			if sp == null or sp.texture == null:
				continue
			var sb: StaticBody3D = null
			for ch in child.get_children():
				if ch is StaticBody3D:
					sb = ch as StaticBody3D
					break
			if sb == null:
				continue
			var world_w := float(sp.texture.get_width()) * sp.pixel_size * absf(sp.scale.x)
			if world_w < 1.30:
				continue
			var is_tent := ("tent" in cn or "tent" in tpath)
			var is_wood := ("woodpile" in cn or "firewood" in cn or "woodpile" in tpath)
			var is_shrine := ("shrine" in cn or "shrine" in tpath)
			var target_w := world_w * (0.90 if is_shrine else (0.86 if is_tent else (0.84 if is_wood else 0.82)))
			var target_d := clampf(world_w * (0.50 if is_shrine else (0.54 if is_tent else 0.48)), 1.05, 4.35 if is_shrine else (2.55 if is_tent else 2.85))
			var h_pos := (child as Node3D).global_position
			var x_min := -target_w * 0.5
			var x_max := target_w * 0.5
			var z_min := -target_d * (0.45 if is_shrine else 0.42)
			var z_max := target_d * (0.55 if is_shrine else 0.58) # Front edge sits cleanly ahead of sprite z=0 so legs never clip underneath!
			# Preserve clean talking clearance around nearby seated/standing NPCs (e.g., Torin beside his tent!)
			for np in npc_spots:
				var rel := Vector2(np.x - h_pos.x, np.y - h_pos.z)
				if absf(rel.x) <= target_w * 0.5 + 0.95 and absf(rel.y) <= target_d * 0.65 + 0.95:
					if rel.y > 0.35 and rel.y >= absf(rel.x) * 0.45:
						z_max = minf(z_max, maxf(0.32, rel.y - 0.85))
			var final_w := maxf(1.0, x_max - x_min)
			var final_d := maxf(0.95, z_max - z_min)
			var cs: CollisionShape3D = null
			for sc in sb.get_children():
				if sc is CollisionShape3D:
					cs = sc as CollisionShape3D
					break
			if cs == null:
				continue
			var new_box := BoxShape3D.new()
			new_box.size = Vector3(final_w, 2.6, final_d)
			cs.shape = new_box
			cs.position = Vector3(0.0, 1.3, 0.0)
			sb.position = Vector3((x_min + x_max) * 0.5, 0.0, (z_min + z_max) * 0.5)

func _populate_zone_content() -> void:
	_upgrade_world_prop_grounding_and_cleanup()
	_swap_galen_bags_stall()
	_upgrade_river_water_texture()
	_spawn_village_npcs()
	_register_world_interactables()
	_spawn_sunmeadow_north_trailhead()
	_spawn_sunmeadow_east_west_trailheads()
	_cache_ambient_animals()
	_cache_occluders_and_lamps()
	_spawn_north_tall_grass()
	_populate_town_yard_scenery()
	_init_ambient_wildlife()
	# Rebuild A* Pathfinder AFTER all dynamic trees, harvest bushes, ore veins, campfire & trailhead signposts are spawned!
	_build_zone_pathfinder()
	if _is_sunmeadow_village():
		_init_sunmeadow_wooded_wildlife()

func _upgrade_world_prop_grounding_and_cleanup() -> void:
	# 1. Strip ALL legacy low-poly 3D triangular grass cone meshes ("RootedGrassTufts") across the entire scene!
	_hide_legacy_triangle_grass_recursive(self)
	# 1B. Fix mipmap + anisotropic filtering & wood-grain UV scale on ALL farmland fences & bridges (eliminates wavy moire blur!)
	_upgrade_farmland_and_bridge_materials()

	# 1C. Clear legacy props/outcrops/outer-edge trees in the West & East Gatehouse road corridors BEFORE woodcutting/harvest init!
	var props_pre := get_node_or_null("VillageProps")
	if props_pre != null and _is_sunmeadow_village():
		var to_strip: Array[Node] = []
		for child in props_pre.get_children():
			if not (child is Node3D):
				continue
			var n3 := child as Node3D
			var nm := n3.name
			var px := n3.position.x
			var pz := n3.position.z
			var in_west_gate_corridor := (px <= -36.8 and pz >= -5.2 and pz <= 8.2)
			var in_east_gate_corridor := (px >= 37.2 and pz >= -5.2 and pz <= 8.2)
			var in_north_gate_corridor := (absf(px + 0.2) <= 7.4 and pz <= -32.2)
			var is_outer_edge_tree := (absf(px) >= 40.5 and (nm.begins_with("Tree") or nm.begins_with("WildOutcrop") or nm.begins_with("WildProp") or nm.begins_with("GroundScatter")))
			var is_south_cliff_shrub := (nm == "WildProp36" or nm == "WildProp58")
			var is_floating_mooring := (nm == "MooringStone")
			if in_west_gate_corridor or in_east_gate_corridor or in_north_gate_corridor or is_outer_edge_tree or is_south_cliff_shrub or is_floating_mooring:
				to_strip.append(n3)
		for rm in to_strip:
			props_pre.remove_child(rm)
			rm.queue_free()

	# 1D. Remove the BenchNorth directly behind the Market Square fountain so the plaza stays open & unobstructed!
	if _is_sunmeadow_village():
		var bench_n := get_node_or_null("MarketSquare/BenchNorth")
		if bench_n != null:
			bench_n.get_parent().remove_child(bench_n)
			bench_n.queue_free()

	# 2. Upgrade legacy low-res scene sprites (Oak, Pine, Sunapple, Boulder) to crisp HD while preserving exact world meters!
	var legacy_heights := {
		"prop-oak-25d.png": 205.0,
		"prop-pine-25d.png": 340.0,
		"prop-tree-sunapple.png": 174.0,
		"prop-boulder.png": 112.0,
	}
	var props_root := get_node_or_null("VillageProps")
	if props_root != null:
		for ch in props_root.get_children():
			if not (ch is Node3D):
				continue
			var n3 := ch as Node3D
			var sp := n3.get_node_or_null("Sprite") as Sprite3D
			if _is_sunmeadow_village() and sp != null and sp.texture != null:
				var rp := sp.texture.resource_path
				for fname in legacy_heights.keys():
					if rp.ends_with(fname) and not sp.has_meta("_hd_rescaled"):
						var crisp := GameState.load_crisp_tex(rp)
						if crisp != null and crisp.get_height() > int(legacy_heights[fname]):
							sp.pixel_size = sp.pixel_size * (float(legacy_heights[fname]) / float(crisp.get_height()))
							sp.offset = Vector2(-float(crisp.get_width()) * 0.5, 0.0)
							sp.texture = crisp
							sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
							sp.alpha_scissor_threshold = 0.40
							sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
							sp.set_meta("_hd_rescaled", true)
							sp.set_meta("orig_tex_path", rp)
						break

			# 3. Fix hillside rocks, outcrops & wilderness props so sloped ground NEVER slices their bottoms flat
			#    and flat PropContactAO discs NEVER float out below them!
			var cname := n3.name
			if cname.begins_with("WildOutcrop") or cname.begins_with("WildProp") or cname.begins_with("R1_QuarryRock") or cname.begins_with("R1_Landmark"):
				_ground_hillside_prop_node(n3, cname.begins_with("WildOutcrop") or cname.begins_with("R1_QuarryRock"))

func _hide_legacy_triangle_grass_recursive(node: Node) -> void:
	for ch in node.get_children():
		if ch.name == "RootedGrassTufts":
			if ch is Node3D:
				(ch as Node3D).visible = false
			ch.queue_free()
		else:
			_hide_legacy_triangle_grass_recursive(ch)

func _upgrade_farmland_and_bridge_materials() -> void:
	var shared_fence_mat: StandardMaterial3D = null
	for grp_name in ["Farmlands", "Bridges"]:
		var grp := get_node_or_null(grp_name)
		if grp == null:
			continue
		var stack: Array[Node] = [grp]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			if cur is MeshInstance3D:
				var mi := cur as MeshInstance3D
				var mat := mi.material_override as StandardMaterial3D
				if mat != null:
					var atex := mat.albedo_texture
					var rp := atex.resource_path if atex != null else ""
					if grp_name == "Farmlands" and (rp.ends_with("tex-wood-timber.jpg") or "Fence" in mi.name or "Rail" in mi.name):
						if shared_fence_mat == null:
							shared_fence_mat = StandardMaterial3D.new()
							shared_fence_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
							shared_fence_mat.albedo_color = Color(0.84, 0.72, 0.56)
							shared_fence_mat.uv1_scale = Vector3(0.45, 0.45, 0.45) # Broad calm wood grain — ZERO wavy moire shimmer!
							shared_fence_mat.roughness = 0.92
							shared_fence_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
							shared_fence_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						mi.material_override = shared_fence_mat
					else:
						if not rp.is_empty():
							var crisp := GameState.load_crisp_tex(rp)
							if crisp != null:
								mat.albedo_texture = crisp
						mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			for c in cur.get_children():
				stack.append(c)

func _ground_hillside_prop_node(holder: Node3D, add_base_foliage: bool) -> void:
	var sp := holder.get_node_or_null("Sprite") as Sprite3D
	if sp == null or sp.texture == null:
		return
	var px := holder.position.x
	var pz := holder.position.z
	var gy_c := _sample_ground_y(px, pz)
	holder.position.y = gy_c

	# Measure local terrain slope across the prop's exact width & front edge so terrain triangles NEVER slice its bottom flat!
	var half_w := clampf(float(sp.texture.get_width()) * sp.pixel_size * 0.34, 0.45, 2.2)
	var gy_l := _sample_ground_y(px - half_w, pz)
	var gy_r := _sample_ground_y(px + half_w, pz)
	var gy_f := _sample_ground_y(px, pz + 0.42)
	var gy_b := _sample_ground_y(px, pz - 0.35)
	var max_rim_gy := maxf(maxf(gy_c, gy_f), maxf(gy_l, gy_r))
	var slope_lift := maxf(0.0, max_rim_gy - gy_c)
	# Also account for forward-sloping hills (where terrain rises toward +Z or -Z)
	var slope_z := absf(gy_b - gy_f)
	sp.position.y = slope_lift + clampf(slope_z * 0.18, 0.0, 0.14) + 0.02
	sp.offset.y = 0.0
	sp.alpha_scissor_threshold = 0.38
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Gently tilt the rock with the hill's lateral slope so it looks naturally bedded into the earth!
	var tilt_z := clampf(rad_to_deg(atan2(gy_r - gy_l, maxf(0.4, half_w * 2.0))) * 0.55, -8.5, 8.5)
	sp.rotation_degrees = Vector3(-18.0, 0.0, tilt_z)

	# Hide legacy flat horizontal contact shadow circles (they float/clip on slopes — real sun shadow handles grounding cleanly!)
	var old_ao := holder.get_node_or_null("PropContactAO") as Node3D
	if old_ao != null:
		old_ao.visible = false
	var old_sh := holder.get_node_or_null("PropSunShadow") as Node3D
	if old_sh != null:
		old_sh.visible = false

	# Tuck 2-3 hand-painted fern/grass accents along the front-bottom seam of big rock outcrops so they blend organically into the grass!
	if add_base_foliage and holder.get_node_or_null("BaseBlendTufts") == null:
		var fern_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-ferns.png")
		var tuft_tex := GameState.load_crisp_tex("res://assets/sprites/prop-weed-tuft.png")
		if fern_tex != null or tuft_tex != null:
			var bgrp := Node3D.new()
			bgrp.name = "BaseBlendTufts"
			holder.add_child(bgrp)
			var offsets: Array = [
				[-half_w * 0.62, 0.28, 0.82, false, tuft_tex],
				[half_w * 0.58,  0.26, 0.86, true,  fern_tex],
				[-half_w * 0.08, 0.36, 0.72, false, tuft_tex],
			]
			for k in range(offsets.size()):
				var o: Array = offsets[k]
				var ttex: Texture2D = o[4] if o[4] != null else (fern_tex if fern_tex != null else tuft_tex)
				var ox := float(o[0])
				var oz := float(o[1])
				var ogy := _sample_ground_y(px + ox, pz + oz) - gy_c
				var bsp := Sprite3D.new()
				bsp.texture = ttex
				bsp.centered = false
				bsp.pixel_size = float(o[2]) / maxf(1.0, float(ttex.get_height()))
				bsp.offset = Vector2(-float(ttex.get_width()) * 0.5, 0.0)
				bsp.flip_h = bool(o[3])
				bsp.position = Vector3(ox, ogy - 0.04, oz)
				bsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
				bsp.shaded = true
				bsp.double_sided = true
				bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				bsp.alpha_scissor_threshold = 0.38
				bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				bsp.modulate = Color(0.95, 0.94, 0.86, 1.0)
				bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bgrp.add_child(bsp)

func _is_pos_near_water(pos: Vector3) -> bool:
	# Sunmeadow River curves gently from z=17.0 (West) to z=12.0 (East)
	var rz := lerpf(17.0, 12.0, clampf((pos.x + 48.0) / 96.0, 0.0, 1.0))
	return absf(pos.z - rz) <= 13.0

func _roll_wild_encounter_level() -> int:
	var r := randf()
	if _is_sunmeadow_village():
		# Sunmeadow Village: mostly Lv. 1 (85%), very occasionally Lv. 2 (15%)!
		return 1 if r < 0.85 else 2
	# All 3 starting routes: weighted Lv. 1-4 (40% Lv.1, 32% Lv.2, 20% Lv.3, 8% Lv.4)
	if r < 0.40:
		return 1
	if r < 0.72:
		return 2
	if r < 0.92:
		return 3
	return 4

func _get_wild_encounter_table(near_water: bool = false) -> Array[Dictionary]:
	# Sunmeadow Village tall grass: safe starter species + amphibious Tide Wildkin near Sunmeadow River!
	if near_water:
		return [
			{"id": "puddletad",  "w": 18},
			{"id": "dewsnail",   "w": 14},
			{"id": "pipmouse",   "w": 18},
			{"id": "peepchick",  "w": 16},
			{"id": "cottontuft", "w": 14},
			{"id": "twigsprout", "w": 11},
			{"id": "fluffseed",  "w": 9},
		]
	return [
		{"id": "pipmouse",   "w": 25},
		{"id": "peepchick",  "w": 23},
		{"id": "cottontuft", "w": 19},
		{"id": "twigsprout", "w": 15},
		{"id": "fluffseed",  "w": 14},
		{"id": "puddletad",  "w": 2},
		{"id": "dewsnail",   "w": 2},
	]

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	if _is_sunmeadow_village() and _is_rift_crisis_active():
		return "rift_omen"
	return "village"

func _check_zone_gate_by_target(target_zone_id: String, push_back_pos: Vector3) -> bool:
	if player == null:
		return true
	for inter in player.interactables:
		if str(inter.get("kind", "")) == "zone_gate" and str(inter.get("target_zone", "")) == target_zone_id:
			if not _can_pass_zone_gate(inter):
				_zone_gate_grace = 1.25
				player.reset_navigation()
				player.global_position = push_back_pos
				return false
			break
	return true

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	# Walk North right through the Sunmeadow North Gatehouse Archway -> Route 1: Whispering Timberland!
	if player.global_position.z <= -37.2 and absf(player.global_position.x + 0.2) <= 3.4:
		if not _check_zone_gate_by_target("route1_timberland", Vector3(player.global_position.x, player.global_position.y, -35.8)):
			return
		_transition_to_zone("route1_timberland", Vector3(0.0, 0.0, 38.6), "north")
		return
	# Walk West down the open West Woodland Trail -> Route 2: Willowmist Riverway!
	if player.global_position.x <= -44.6 and absf(player.global_position.z + 0.75) <= 4.2:
		if not _check_zone_gate_by_target("route2_willowmist_riverway", Vector3(-43.0, player.global_position.y, player.global_position.z)):
			return
		_transition_to_zone("route2_willowmist_riverway", Vector3(37.6, 0.0, 1.8), "west")
		return
	# Walk East down the open East Woodland Trail -> Route 3: Amberleaf Foothills!
	if player.global_position.x >= 44.8 and absf(player.global_position.z + 0.90) <= 4.2:
		if not _check_zone_gate_by_target("route3_amberleaf_foothills", Vector3(43.2, player.global_position.y, player.global_position.z)):
			return
		_transition_to_zone("route3_amberleaf_foothills", Vector3(-37.6, 0.0, 1.8), "east")
		return

func _can_pass_zone_gate(gate_info: Dictionary) -> bool:
	# Data-driven Quest-Gate Lock Hook for Wildbound's future story chapters, quests & gatekeeper rivals!
	var req_flag := str(gate_info.get("required_flag", ""))
	if not req_flag.is_empty() and not bool(GameState.flags.get(req_flag, false)):
		var ltitle := str(gate_info.get("locked_title", "Route Gate Locked"))
		var llines_raw: Array = gate_info.get("locked_lines", [])
		var llines: Array[String] = []
		for ln in llines_raw:
			llines.append(str(ln))
		if llines.is_empty():
			llines.append(str(gate_info.get("locked_msg", "This passage is currently sealed. Complete the required quest or challenge first!")))
		if hud != null:
			hud.open_dialogue(ltitle, llines)
		AudioManager.blip()
		return false
	if bool(gate_info.get("preview_only", false)):
		var todo_hints: Array[String] = []
		if not bool(GameState.flags.get("home_desk_claimed", false)):
			todo_hints.append("Visit Clara & Harlan at your Family Home in Sunmeadow for the Bonding Rite send-off letter your parents entrusted to them")
		if not bool(GameState.skills.get("woodcutting", {}).get("unlocked", false)):
			todo_hints.append("Learn Woodcutting from Old Garrick on Willowmist Riverway")
		if not bool(GameState.skills.get("hunting", {}).get("unlocked", false)):
			todo_hints.append("Learn Hunting from Huntsman Dain at the NE Hunters' Camp in Whispering Timberland")
		var msg1 := "There's still unfinished business in the Sunmeadow region before heading deeper into Solara's outer frontier!"
		var msg2 := ("Still waiting in Sunmeadow: " + " • ".join(todo_hints) + ".") if not todo_hints.is_empty() else "The outer frontier road beyond Solara's three starter routes is sealed while Guild scouts survey the sky fracture."
		if hud != null:
			hud.open_dialogue("Unfinished Business in Sunmeadow", [msg1, msg2])
		AudioManager.blip()
		return false
	return true

func _transition_to_zone(target_zone_id: String, spawn_pos: Vector3, facing: String = "north") -> void:
	if _zone_transitioning:
		return
	_zone_transitioning = true
	if _player_fish_active and hud != null:
		hud.stop_fishing()
	if not _active_chop_tree_id.is_empty():
		_stop_woodcutting()
	if not _active_harvest_node_id.is_empty():
		_stop_harvesting()
	if not _active_mining_spot_id.is_empty():
		_stop_mining()
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	if _mill_active:
		_stop_windmill_milling()
	if player != null:
		player.reset_navigation()
		player.input_locked = true
	AudioManager.confirm()
	# Pop up the official Wildbound Key-Art Loading Screen immediately & threaded-load the destination zone!
	GameState.transition_to_zone_with_loading(target_zone_id, spawn_pos, facing)

func _get_lantern_glow_tex() -> ImageTexture:
	if _lantern_glow_tex != null:
		return _lantern_glow_tex
	const SZ := 64
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	var half := float(SZ) * 0.5
	for py in range(SZ):
		for px in range(SZ):
			var dx := (float(px) + 0.5 - half) / half
			var dy := (float(py) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(pow(maxf(0.0, 1.0 - d), 2.35), 0.0, 1.0)
			var r := lerpf(1.0, 1.0, a)
			var g := lerpf(0.68, 0.94, a)
			var b := lerpf(0.24, 0.62, a)
			img.set_pixel(px, py, Color(r, g, b, a * 0.62))
	_lantern_glow_tex = ImageTexture.create_from_image(img)
	return _lantern_glow_tex

func _create_soft_lantern_glow_sprite(parent: Node3D, local_pos: Vector3, world_size: float = 0.90) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.name = "SoftLanternGlow"
	sp.texture = _get_lantern_glow_tex()
	sp.centered = true
	sp.pixel_size = world_size / 64.0
	sp.position = local_pos
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = sp.texture
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sp.material_override = mat
	parent.add_child(sp)
	return sp

func _sample_splat_road_strength(splat_img: Image, pos_xz: Vector2, world_min: Vector2, world_size: Vector2) -> float:
	if splat_img == null:
		return 0.0
	var sw := maxi(1, splat_img.get_width())
	var sh := maxi(1, splat_img.get_height())
	var sx := clampi(int((pos_xz.x - world_min.x) / world_size.x * float(sw)), 0, sw - 1)
	var sy := clampi(int((pos_xz.y - world_min.y) / world_size.y * float(sh)), 0, sh - 1)
	var c := splat_img.get_pixel(sx, sy)
	return maxf(c.g, c.r)

func _snap_to_road_edge(pos_xz: Vector2, dir_into_grass: Vector2, grass_margin_m: float, splat_img: Image, world_min: Vector2, world_size: Vector2) -> Vector2:
	if splat_img == null or dir_into_grass.length() < 0.01:
		return pos_xz
	var d := dir_into_grass.normalized()
	var cur := pos_xz
	# If already deep in pure grass, walk back toward the road first so we hug the actual road edge!
	if _sample_splat_road_strength(splat_img, cur, world_min, world_size) < 0.05:
		var probe := cur
		for _b in range(28):
			var nxt := probe - d * 0.25
			if _sample_splat_road_strength(splat_img, nxt, world_min, world_size) >= 0.35:
				cur = nxt
				break
			probe = nxt
	# Walk outward in dir_into_grass until the entire lamp base footprint (0.45m radius) is 100% pure grass!
	for _i in range(44):
		var on_road := false
		for off in [Vector2.ZERO, Vector2(0.42, 0.0), Vector2(-0.42, 0.0), Vector2(0.0, 0.42), Vector2(0.0, -0.42)]:
			if _sample_splat_road_strength(splat_img, cur + off, world_min, world_size) > 0.06:
				on_road = true
				break
		if not on_road:
			return cur + d * grass_margin_m
		cur += d * 0.22
	return cur

func _snap_waypoints_to_road_center(raw_wps: Array[Vector2], splat_img: Image, world_min: Vector2, world_size: Vector2, keep_first_exact: bool = false) -> Array[Vector2]:
	if splat_img == null or raw_wps.size() < 2:
		return raw_wps
	# 1. Subdivide segments > 3.6m so curved dirt trails are followed smoothly without cutting across grass!
	var dense: Array[Vector2] = []
	for i in range(raw_wps.size() - 1):
		var a: Vector2 = raw_wps[i]
		var b: Vector2 = raw_wps[i + 1]
		var dist := a.distance_to(b)
		var steps := maxi(1, int(ceilf(dist / 3.6)))
		for si in range(steps):
			dense.append(a.lerp(b, float(si) / float(steps)))
	dense.append(raw_wps[raw_wps.size() - 1])

	# 2. For every road point, scan perpendicular to the local travel direction across the painted road and snap to exact centerline!
	var out: Array[Vector2] = []
	for i in range(dense.size()):
		var pt: Vector2 = dense[i]
		if keep_first_exact and i == 0:
			out.append(pt)
			continue
		var prev_p: Vector2 = dense[maxi(0, i - 1)]
		var next_p: Vector2 = dense[mini(dense.size() - 1, i + 1)]
		var tang := (next_p - prev_p)
		if tang.length() < 0.05:
			out.append(pt)
			continue
		tang = tang.normalized()
		var perp := Vector2(-tang.y, tang.x)

		# First locate the nearest painted road pixel along perp (up to ±5.5m)
		var seed_t := 0.0
		var found := false
		if _sample_splat_road_strength(splat_img, pt, world_min, world_size) >= 0.45:
			found = true
		else:
			for step_i in range(1, 28):
				var off_d := float(step_i) * 0.20
				if _sample_splat_road_strength(splat_img, pt + perp * off_d, world_min, world_size) >= 0.45:
					seed_t = off_d; found = true; break
				if _sample_splat_road_strength(splat_img, pt - perp * off_d, world_min, world_size) >= 0.45:
					seed_t = -off_d; found = true; break
		if not found:
			out.append(pt)
			continue

		# Expand symmetrically from seed_t to both road edges (capped at ±3.2m so T-junctions never pull the center off-axis!)
		var lo_t := seed_t
		var hi_t := seed_t
		for _k in range(16):
			if _sample_splat_road_strength(splat_img, pt + perp * (lo_t - 0.20), world_min, world_size) >= 0.42:
				lo_t -= 0.20
			else:
				break
		for _k in range(16):
			if _sample_splat_road_strength(splat_img, pt + perp * (hi_t + 0.20), world_min, world_size) >= 0.42:
				hi_t += 0.20
			else:
				break
		var mid_t := (lo_t + hi_t) * 0.5
		out.append(pt + perp * mid_t)
	return out

func _spawn_woodland_shack(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool, door_id: String, door_title: String, door_lines: Array[String], chimney_uv: Vector2 = Vector2(0.62, 0.16), lantern_uv: Vector2 = Vector2(0.28, 0.64)) -> Node3D:
	var tex := GameState.load_crisp_tex(tex_path)
	if tex == null or parent == null:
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
	sp.position = Vector3(0.0, -0.14, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.38
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	# Ground contact AO shadow under the shack
	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(world_h * 1.15, world_h * 0.72)
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.03, -0.35)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

	# Solid cabin footprint collider so players & wildlife walk cleanly around the shack
	var sb := StaticBody3D.new()
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(world_h * 0.78, 3.6, world_h * 0.54)
	cs.shape = bx
	cs.position = Vector3(0.0, 1.8, -0.45)
	sb.add_child(cs)
	holder.add_child(sb)

	# Cozy Dusk/Night porch lantern glow
	var lu := (1.0 - lantern_uv.x) if flip_h else lantern_uv.x
	var l_local := Vector3((sp.offset.x + lu * float(tex.get_width())) * sp.pixel_size, (1.0 - lantern_uv.y) * float(tex.get_height()) * sp.pixel_size, 0.0)
	var cam_ray := (PlayerScript.ORTHO_CAM_OFFSET - Vector3(0.0, 0.95, -0.4)).normalized()
	var glow_local := holder.to_local(sp.to_global(l_local) + cam_ray * 0.14)
	var halo := _create_soft_lantern_glow_sprite(holder, glow_local, 0.86)
	halo.visible = false
	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.76, 0.38)
	lt.light_energy = 0.0
	lt.omni_range = 8.2
	lt.position = glow_local + Vector3(0.0, 0.08, 0.75)
	lt.shadow_enabled = false
	holder.add_child(lt)
	_street_lamps.append({
		"light": lt,
		"halo": halo,
		"dusk_e": 1.60,
		"night_e": 3.00,
		"phase": pos_xz.x * 0.37 + pos_xz.y * 0.23,
	})

	# Gentle nighttime chimney smoke rising from the shack's stone chimney!
	var cu := (1.0 - chimney_uv.x) if flip_h else chimney_uv.x
	var c_local := Vector3((sp.offset.x + cu * float(tex.get_width())) * sp.pixel_size, (1.0 - chimney_uv.y) * float(tex.get_height()) * sp.pixel_size, 0.0)
	var smoke := CPUParticles3D.new()
	smoke.name = "ShackChimneySmoke"
	smoke.amount = 14
	smoke.lifetime = 3.2
	smoke.preprocess = 1.5
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.14
	smoke.direction = Vector3(0.18, 1.0, -0.08).normalized()
	smoke.spread = 14.0
	smoke.initial_velocity_min = 0.52
	smoke.initial_velocity_max = 0.85
	smoke.gravity = Vector3(0.08, 0.06, 0.0)
	var sm_mesh := SphereMesh.new(); sm_mesh.radius = 0.20; sm_mesh.height = 0.34; sm_mesh.radial_segments = 10; sm_mesh.rings = 6
	var sm_mat := StandardMaterial3D.new()
	sm_mat.albedo_color = Color(0.84, 0.82, 0.86, 0.34)
	sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm_mesh.material = sm_mat
	smoke.mesh = sm_mesh
	smoke.position = holder.to_local(sp.to_global(c_local)) + Vector3(0.0, 0.08, 0.0)
	smoke.emitting = false
	smoke.visible = false
	holder.add_child(smoke)
	_chimney_smoke_nodes.append(smoke)

	# Interactive latched front door (ready for future story NPCs & interiors!)
	if not door_id.is_empty():
		var door_xz := pos_xz + Vector2(-world_h * 0.18 if not flip_h else world_h * 0.18, world_h * 0.24)
		player.interactables.append({
			"kind": "route_sign",
			"id": door_id,
			"label": "Inspect %s" % door_title,
			"pos_xz": door_xz,
			"walk_xz": door_xz + Vector2(0.0, 1.35),
			"ring_xz": door_xz,
			"click_radius": 1.85,
			"sign_title": door_title,
			"sign_lines": door_lines,
		})
	return holder

func _is_searchable_cart_id(inspect_id: String) -> bool:
	return inspect_id.ends_with("_wagon") or inspect_id.ends_with("_cart")

func _get_world_sparkle_tex() -> ImageTexture:
	if _world_sparkle_tex != null:
		return _world_sparkle_tex
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var halo := exp(-r * r * 7.2) * 0.38
			var star_h := exp(-absf(dy) * 15.0) * exp(-absf(dx) * 2.8)
			var star_v := exp(-absf(dx) * 15.0) * exp(-absf(dy) * 2.8)
			var core := exp(-r * r * 36.0) * 0.95
			var a := clampf(halo + (star_h + star_v) * 0.82 + core, 0.0, 1.0)
			if r >= 0.98:
				a = 0.0
			var bright := clampf(core + (star_h + star_v) * 0.35, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, lerpf(0.88, 1.0, bright), lerpf(0.54, 0.95, bright), a))
	_world_sparkle_tex = ImageTexture.create_from_image(img)
	return _world_sparkle_tex

func _add_world_interactable_sparkle(parent_node: Node3D, local_pos: Vector3, tint: Color = Color(1.0, 0.90, 0.56)) -> Node3D:
	if parent_node == null:
		return null
	var stex := _get_world_sparkle_tex()
	var holder := Node3D.new()
	holder.name = "SubtleInteractableSparkle"
	holder.position = local_pos
	parent_node.add_child(holder)

	var main_sp := Sprite3D.new()
	main_sp.texture = stex
	main_sp.centered = true
	main_sp.pixel_size = 0.0114
	main_sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	main_sp.shaded = false
	main_sp.no_depth_test = false
	main_sp.render_priority = 5
	main_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main_sp.position = Vector3(0.0, 0.0, 0.14)
	main_sp.modulate = Color(tint.r, tint.g, tint.b, 0.55)
	holder.add_child(main_sp)

	var motes: Array = []
	for _mi in range(2):
		var m_sp := Sprite3D.new()
		m_sp.texture = stex
		m_sp.centered = true
		m_sp.pixel_size = 0.0080
		m_sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		m_sp.shaded = false
		m_sp.no_depth_test = false
		m_sp.render_priority = 5
		m_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m_sp.position = Vector3(0.0, 0.0, 0.12)
		m_sp.modulate = Color(tint.r, tint.g, tint.b, 0.34)
		holder.add_child(m_sp)
		motes.append(m_sp)

	_world_interactable_sparkles.append({
		"holder": holder,
		"main": main_sp,
		"motes": motes,
		"phase": float(_world_interactable_sparkles.size()) * 1.85,
		"tint": tint,
	})
	return holder

func _attach_searchable_glint(holder: Node3D, y_height: float) -> Node3D:
	return _add_world_interactable_sparkle(holder, Vector3(0.0, y_height, 0.16), Color(1.0, 0.90, 0.52))

func _populate_world_interactable_sparkles() -> void:
	# Adds the same subtle bedroom-chest twinkle over special outdoor interactable objects
	# (Stone Wells, Notice Boards, Waystones, Windmill, Signs, Syndicate Ledger, Ancient Shrine, Unsearched Carts)
	# while intentionally keeping trees, herbs, mushrooms, ores, fishing spots, NPCs, doors & benches uncluttered!
	if _world_life_root == null or player == null:
		return
	var special_world_kinds := {
		"waystone":           [2.35, Color(0.68, 0.94, 1.0)],
		"notice_board":       [1.85, Color(1.0, 0.90, 0.56)],
		"sunmeadow_windmill": [2.25, Color(1.0, 0.90, 0.58)],
		"highland_ledger":    [1.35, Color(1.0, 0.90, 0.54)],
		"highland_shrine":    [2.15, Color(0.64, 0.96, 1.0)],
		"sunstone_cairn":     [2.25, Color(1.0, 0.84, 0.34)],
		"mossveil_sanctum":   [2.25, Color(0.28, 0.96, 0.88)],
		"route_sign":         [1.45, Color(1.0, 0.90, 0.58)],
	}
	for it in player.interactables:
		var k := str(it.get("kind", ""))
		var iid := str(it.get("id", ""))
		var is_gate_sign := (k == "zone_gate" and "sign" in iid)
		if not special_world_kinds.has(k) and not is_gate_sign:
			continue
		if not bool(it.get("active", true)):
			continue
		# Carts & wagons already attach their removable sparkle at spawn; never re-add once searched!
		if _is_searchable_cart_id(iid):
			continue
		if it.get("glint_node", null) != null and is_instance_valid(it.get("glint_node")):
			continue
		var pxz: Vector2 = it.get("pos_xz", Vector2.ZERO)
		var spec: Array = special_world_kinds[k] if special_world_kinds.has(k) else [1.65, Color(1.0, 0.90, 0.58)]
		var hy: float = float(spec[0])
		var tint: Color = spec[1]
		if iid.ends_with("_stone_well"):
			hy = 1.48
			tint = Color(0.68, 0.94, 1.0)
		var sparkle_world: Vector3 = it["glint_pos"] if it.has("glint_pos") else Vector3(pxz.x, _sample_ground_y(pxz.x, pxz.y) + hy, pxz.y + 0.14)
		var gn := _add_world_interactable_sparkle(_world_life_root, sparkle_world, tint)
		it["glint_node"] = gn

func _spawn_roadside_wagon(parent: Node3D, node_name: String, pos_xz: Vector2, world_h: float, flip_h: bool, inspect_id: String, inspect_title: String, inspect_lines: Array[String]) -> Node3D:
	var tex := GameState.load_crisp_tex("res://assets/sprites/prop-roadside-wagon.png")
	if tex == null or parent == null:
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
	sp.position = Vector3(0.0, -0.24, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.38
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(world_h * 1.62, world_h * 0.96)
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex
		smat.albedo_color = Color(0.06, 0.08, 0.04, 0.82)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.022, 0.08)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

	var sb := StaticBody3D.new()
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(world_h * 1.42, 2.0, world_h * 0.92)
	cs.shape = bx
	cs.position = Vector3(0.0, 1.0, 0.08)
	sb.add_child(cs)
	holder.add_child(sb)
	if pathfinder != null and pathfinder.has_method("add_circle_obstacle"):
		pathfinder.add_circle_obstacle(pos_xz.x, pos_xz.y + 0.08, world_h * 0.56)

	if not inspect_id.is_empty():
		var can_search := _is_searchable_cart_id(inspect_id) and not GameState.has_searched_container(inspect_id)
		var glint_n: Node3D = _attach_searchable_glint(holder, world_h * 0.56) if can_search else null
		player.interactables.append({
			"kind": "route_sign",
			"id": inspect_id,
			"label": ("Search %s" % inspect_title) if can_search else ("Inspect %s" % inspect_title),
			"pos_xz": pos_xz,
			"walk_xz": pos_xz + Vector2(0.0, 1.65),
			"ring_xz": pos_xz,
			"click_radius": 2.0,
			"sign_title": inspect_title,
			"sign_lines": inspect_lines,
			"glint_node": glint_n,
		})
	return holder

func _spawn_scenery_landmark(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, col_r: float = 0.85, y_offset: float = -0.08, inspect_id: String = "", inspect_title: String = "", inspect_lines: Array = []) -> Node3D:
	var tex := GameState.load_crisp_tex(tex_path)
	if tex == null or parent == null:
		return null
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var world_w := world_h * aspect

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = tex
	sp.centered = false
	sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.position = Vector3(0.0, y_offset, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.36
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.97, 0.91, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(clampf(world_w * 0.96, 1.15, 5.2), clampf(world_w * 0.52, 0.72, 2.8))
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.024, 0.04)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

	if col_r > 0.05:
		var sb := StaticBody3D.new()
		sb.collision_layer = 2
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = col_r
		cyl.height = 2.0
		cs.shape = cyl
		cs.position = Vector3(0.0, 1.0, 0.0)
		sb.add_child(cs)
		holder.add_child(sb)

	if not inspect_id.is_empty() and player != null:
		var can_search_l := _is_searchable_cart_id(inspect_id) and not GameState.has_searched_container(inspect_id)
		var glint_l: Node3D = _attach_searchable_glint(holder, world_h * 0.58) if can_search_l else null
		var prompt_lbl := ("Draw Water at %s" % inspect_title) if inspect_id.ends_with("_stone_well") else (("Search %s" % inspect_title) if can_search_l else ("Inspect %s" % inspect_title))
		player.interactables.append({
			"kind": "route_sign",
			"id": inspect_id,
			"label": prompt_lbl,
			"pos_xz": pos_xz,
			"walk_xz": pos_xz + Vector2(0.0, maxf(1.45, col_r + 0.75)),
			"ring_xz": pos_xz,
			"click_radius": maxf(1.65, world_w * 0.45),
			"sign_title": inspect_title,
			"sign_lines": inspect_lines,
			"glint_node": glint_l,
		})
	return holder

func _spawn_sunmeadow_windmill(keep_clear: Array) -> void:
	var bld_parent := get_node_or_null("Buildings") as Node3D
	if bld_parent == null:
		bld_parent = self
	var tower_tex := GameState.load_crisp_tex("res://assets/sprites/prop-windmill-tower.png")
	var sails_tex := GameState.load_crisp_tex("res://assets/sprites/prop-windmill-sails.png")
	if tower_tex == null or sails_tex == null:
		return

	# Sunny Southeast Farmlands bluff overlooking the cabbage & pumpkin plots (balances Sunmeadow Red Barn on the west!)
	var pos_xz := Vector2(29.8, 19.3)
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)

	var holder := Node3D.new()
	holder.name = "SunmeadowWindmill"
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	bld_parent.add_child(holder)

	var tower_h := 8.8
	var aspect := float(tower_tex.get_width()) / maxf(1.0, float(tower_tex.get_height()))
	var tower_w := tower_h * aspect

	var tower_sp := Sprite3D.new()
	tower_sp.name = "Sprite"
	tower_sp.texture = tower_tex
	tower_sp.centered = false
	tower_sp.pixel_size = tower_h / maxf(1.0, float(tower_tex.get_height()))
	tower_sp.offset = Vector2(-float(tower_tex.get_width()) * 0.5, 0.0)
	tower_sp.position = Vector3(0.0, -0.10, 0.0)
	tower_sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	tower_sp.shaded = true
	tower_sp.double_sided = true
	tower_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	tower_sp.alpha_scissor_threshold = 0.36
	tower_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tower_sp.modulate = Color(1.0, 0.97, 0.91, 1.0)
	tower_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(tower_sp)
	_windmill_tower_sp = tower_sp

	# Animated 4-Blade Wooden Sails mounted cleanly in front of the iron axle hub (zero roof/wall clipping at all 360 deg!)
	var sails_pivot := Node3D.new()
	sails_pivot.name = "SailsPivot"
	var hub_x := (0.3362 - 0.5) * tower_w
	var hub_y := 0.8761 * tower_h
	sails_pivot.position = Vector3(hub_x, hub_y, 0.72)
	sails_pivot.rotation_degrees = Vector3(0.0, -6.0, 24.0)
	tower_sp.add_child(sails_pivot)
	_windmill_sails_pivot = sails_pivot

	var sails_diam := 7.0
	var sails_sp := Sprite3D.new()
	sails_sp.name = "SailsSprite"
	sails_sp.texture = sails_tex
	sails_sp.centered = true
	sails_sp.pixel_size = sails_diam / maxf(1.0, float(sails_tex.get_height()))
	sails_sp.position = Vector3.ZERO
	sails_sp.shaded = true
	sails_sp.double_sided = true
	sails_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sails_sp.alpha_scissor_threshold = 0.36
	sails_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sails_sp.modulate = Color(1.0, 0.97, 0.92, 1.0)
	sails_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sails_pivot.add_child(sails_sp)
	_windmill_sails_sp = sails_sp

	# Grounded contact AO shadow beneath stone foundation & grain lean-to shed
	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(tower_w * 1.12, tower_w * 0.68)
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.025, 0.08)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

	# Solid stone foundation collider (BoxShape3D so minimap auto-paints footprint & POI icon cleanly!)
	var sb := StaticBody3D.new()
	sb.name = "Collider"
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(4.2, 3.6, 3.2)
	cs.shape = bx
	cs.position = Vector3(0.0, 1.8, -0.35)
	sb.add_child(cs)
	holder.add_child(sb)

	# Core building see-through fade when player walks behind the windmill tower!
	_register_occluder(holder, tower_sp, tower_w * 0.46, tower_h * 0.88, 1.65, 0.62, true)
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		pathfinder.mark_dynamic_circle(pos_xz + Vector2(0.0, -0.35), 2.35)
	keep_clear.append(Vector3(pos_xz.x, pos_xz.y, 4.4))

	if player != null:
		# Exact door center on prop-windmill-tower.png (arched wooden door sits at u=0.335, v_bot=0.095 on -18 deg tilted tower!)
		var wm_door_xz := Vector2(pos_xz.x + (0.335 - 0.5) * tower_w, pos_xz.y + 0.08)
		var wm_gy := _sample_ground_y(wm_door_xz.x, wm_door_xz.y)
		player.interactables.append({
			"kind": "door",
			"id": "sunmeadow_windmill",
			"label": "Enter Sunmeadow Windmill",
			"pos_xz": wm_door_xz,
			"pos_y": wm_gy,
			"walk_xz": Vector2(wm_door_xz.x, pos_xz.y + 2.15),
			"ring_xz": wm_door_xz,
			"click_radius": 2.35,
			"door_data": {
				"id": "sunmeadow_windmill",
				"name": "Sunmeadow Windmill",
				"door_y": 0.25,
				"door_w": 1.35,
				"door_h": 2.05,
				"exit_xz": Vector2(wm_door_xz.x, pos_xz.y + 2.25),
			},
		})

func _swap_galen_bags_stall() -> void:
	if not _is_sunmeadow_village():
		return
	var stall_sp := get_node_or_null("MarketSquare/StallCreamNE/Sprite") as Sprite3D
	if stall_sp == null:
		return
	var tex := GameState.load_crisp_tex("res://assets/sprites/prop-stall-bags-belts.png")
	if tex == null:
		return
	stall_sp.texture = tex
	stall_sp.flip_h = false
	stall_sp.centered = false
	stall_sp.pixel_size = 3.75 / maxf(1.0, float(tex.get_height()))
	stall_sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	stall_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	stall_sp.alpha_scissor_threshold = 0.36
	stall_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func _start_windmill_milling(qty: int) -> void:
	var avail := GameState.get_item_qty("golden_wheat")
	var cnt := mini(avail, maxi(1, qty))
	if cnt <= 0:
		hud.show_toast("You don't have any Golden Wheat to mill! Pick some up from Miller Pip across the river.")
		return
	if not GameState.can_add_item("wheat_flour", 1) and avail > 1:
		hud.show_toast("Your bag is full (%d/%d slots)! Free 1 slot before milling Golden Wheat into Flour." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
		return
	if _player_fish_active:
		hud.stop_fishing()
	if not _active_chop_tree_id.is_empty():
		_stop_woodcutting()
	if not _active_harvest_node_id.is_empty():
		_stop_harvesting()
	if not _active_mining_spot_id.is_empty():
		_stop_mining()
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	_mill_active = true
	_mill_remaining = cnt
	_mill_done = 0
	_mill_progress = 0.0
	_mill_anim_t = 0.0
	_mill_dust_cd = 0.18
	if player != null and is_instance_valid(player):
		player.reset_navigation()
		if player.has_method("face_toward_xz"):
			player.face_toward_xz(_mill_pos_xz)
	AudioManager.confirm()
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, "Milled Wheat Flour", "Sunmeadow Windmill", 0.0, _mill_remaining, _mill_done, 0, false)

func _stop_windmill_milling(toast_msg: String = "") -> void:
	var was_active := _mill_active
	var done_cnt := _mill_done
	_mill_active = false
	_mill_remaining = 0
	_mill_done = 0
	_mill_progress = 0.0
	if player != null and is_instance_valid(player):
		var sp_node := player.get_node_or_null("Sprite") as Sprite3D
		if sp_node != null:
			sp_node.position.y = 0.0
	if hud != null and hud.has_method("set_cooking_dock") and not _cook_active and not _stoke_active:
		hud.set_cooking_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)
	elif was_active and done_cnt > 0 and hud != null:
		hud.show_toast("Finished milling %d× Milled Wheat Flour at the Sunmeadow Windmill." % done_cnt)

func _spawn_mill_flour_puff() -> void:
	var base := Vector3(_mill_pos_xz.x, _sample_ground_y(_mill_pos_xz.x, _mill_pos_xz.y) + 1.05, _mill_pos_xz.y + 0.55)
	for _i in range(4):
		_spawn_micro_particle(
			base + Vector3(randf_range(-0.32, 0.32), randf_range(-0.15, 0.25), randf_range(-0.18, 0.28)),
			Vector3(randf_range(-0.28, 0.28), randf_range(0.45, 0.95), randf_range(0.18, 0.48)),
			Color(0.98, 0.94, 0.80, 0.72),
			randf_range(0.16, 0.30),
			randf_range(0.55, 0.95),
			-0.18
		)

func _process_windmill_milling(delta: float, _t: float) -> void:
	if not _mill_active:
		return
	if player == null or not is_instance_valid(player):
		_stop_windmill_milling()
		return
	# Cancel automatically if player walks away or opens movement
	var p_xz := Vector2(player.global_position.x, player.global_position.z)
	if p_xz.distance_to(_mill_pos_xz) > 3.9 or player.velocity.length() > 0.25:
		_stop_windmill_milling()
		return
	if GameState.get_item_qty("golden_wheat") <= 0:
		_stop_windmill_milling("Out of Golden Wheat! Milled %d× Milled Wheat Flour." % _mill_done)
		return
	if not GameState.can_add_item("wheat_flour", 1) and GameState.get_item_qty("golden_wheat") > 1:
		_stop_windmill_milling("Bag full (%d/%d slots)! Free a slot to mill more flour." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
		return

	_mill_anim_t += delta
	_mill_progress += delta
	_mill_dust_cd -= delta
	if _mill_dust_cd <= 0.0:
		_mill_dust_cd = 0.48
		_spawn_mill_flour_puff()
	var sp_node := player.get_node_or_null("Sprite") as Sprite3D
	if sp_node != null:
		sp_node.position.y = absf(sin(_mill_anim_t * 5.2)) * 0.055

	var frac := clampf(_mill_progress / maxf(0.1, _mill_dur), 0.0, 1.0)
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, "Milled Wheat Flour", "Sunmeadow Windmill", frac, _mill_remaining, _mill_done, 0, false)

	if _mill_progress >= _mill_dur:
		_mill_progress -= _mill_dur
		if not GameState.consume_item("golden_wheat", 1):
			_stop_windmill_milling()
			return
		GameState.add_item("wheat_flour", 1)
		_mill_done += 1
		_mill_remaining -= 1
		if GameState.is_skill_unlocked("cooking"):
			GameState.add_skill_xp("cooking", 5, "wheat_flour", 1)
		_spawn_mill_flour_puff()
		AudioManager.pickup()
		if hud != null and hud.has_method("show_overhead_loot"):
			hud.show_overhead_loot("wheat_flour", 1, "Milled: ")
		GameState.save_game()
		GameState.state_changed.emit()
		if _mill_remaining <= 0 or GameState.get_item_qty("golden_wheat") <= 0:
			var xp_note := " (+%d Cooking XP)" % (_mill_done * 5) if GameState.is_skill_unlocked("cooking") else ""
			_stop_windmill_milling("Milled %d× Golden Wheat into Milled Wheat Flour!%s" % [_mill_done, xp_note])

func _spawn_hd_trail_lantern(parent: Node3D, node_name: String, pos_xz: Vector2, flip_h: bool = false, facing_dir: String = "") -> Node3D:
	var tex_path := "res://assets/sprites/prop-lamp-25d.png"
	var uv_x := 0.800
	var uv_y := 0.281
	var eff_flip := flip_h
	if facing_dir == "south":
		tex_path = "res://assets/sprites/prop-lamp-25d-south.png"
		uv_x = 0.503
		uv_y = 0.299
		eff_flip = false
	elif facing_dir == "north":
		tex_path = "res://assets/sprites/prop-lamp-25d-north.png"
		uv_x = 0.717
		uv_y = 0.250
		eff_flip = flip_h
	elif facing_dir == "west":
		eff_flip = true
	elif facing_dir == "east":
		eff_flip = false
	var tex := GameState.load_crisp_tex(tex_path)
	if tex == null:
		return null
	var world_h := 3.05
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
	sp.flip_h = eff_flip
	sp.position = Vector3(0.0, -0.05, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.38
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var sb := StaticBody3D.new()
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.28
	cyl.height = 2.6
	cs.shape = cyl
	cs.position = Vector3(0.0, 1.3, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)

	# Compute exact candle glass center in 3D space (automatically matches directional lamp UV & flip_h!)
	var candle_u := (1.0 - uv_x) if eff_flip else uv_x
	var lx_px := candle_u * float(tex.get_width())
	var ly_px := (1.0 - uv_y) * float(tex.get_height())
	var local_pt := Vector3((sp.offset.x + lx_px) * sp.pixel_size, (sp.offset.y + ly_px) * sp.pixel_size, 0.0)
	var cam_ray := (PlayerScript.ORTHO_CAM_OFFSET - Vector3(0.0, 0.95, -0.4)).normalized()
	var glow_local := holder.to_local(sp.to_global(local_pt) + cam_ray * 0.14)

	var halo := _create_soft_lantern_glow_sprite(holder, glow_local, 0.96)
	halo.visible = false

	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.78, 0.40)
	lt.light_energy = 0.0
	lt.omni_range = 9.0
	lt.position = glow_local + Vector3(0.0, 0.06, 0.55)
	lt.shadow_enabled = false
	holder.add_child(lt)

	_street_lamps.append({
		"light": lt,
		"halo": halo,
		"dusk_e": 1.75,
		"night_e": 3.25,
		"phase": pos_xz.x * 0.41 + pos_xz.y * 0.29,
	})
	return holder

func _spawn_cliff_ridge_segment(parent: Node3D, node_name: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, tint: Color = Color(0.98, 0.95, 0.89, 1.0)) -> Node3D:
	var ctex := GameState.load_crisp_tex("res://assets/sprites/prop-mossy-cliff-ridge.png")
	if ctex == null:
		return null
	var gy := _sample_ground_y(pos_xz.x, clampf(pos_xz.y, -41.5, 41.5))
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = ctex
	sp.centered = false
	sp.pixel_size = world_h / maxf(1.0, float(ctex.get_height()))
	sp.offset = Vector2(-float(ctex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.position = Vector3(0.0, -0.32, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.40
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = tint
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	# Solid physics + A* pathfinder rock-wall collider so players NEVER clip inside cliffs or rock faces!
	var world_w := float(ctex.get_width()) * sp.pixel_size
	var sb := StaticBody3D.new()
	sb.name = "CliffCollider"
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(world_w * 0.84, 4.8, maxf(2.8, world_h * 0.46))
	cs.shape = bx
	cs.position = Vector3(0.0, 2.2, 0.25)
	sb.add_child(cs)
	holder.add_child(sb)
	# Register every cliff ridge segment for smooth see-through occlusion when the player walks behind it!
	_register_occluder(holder, sp, world_w * 0.62, world_h * 1.48, 0.35, 0.78)
	return holder

func _spawn_zone_gatehouse_arch(parent: Node3D, node_name: String, pos_xz: Vector2, world_h: float = 7.4) -> Node3D:
	# OPTION B: Natural Carved-in-Rock Cliffside Archway with heavy iron-strapped weathered oak timber beam,
	# dressed-stone jambs, mossy grass & vine brow overhead, and twin wrought-iron lanterns!
	var gtex := GameState.load_crisp_tex("res://assets/sprites/prop-cliff-arch-north.png")
	if gtex == null:
		return null
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = gtex
	sp.centered = false
	sp.pixel_size = world_h / maxf(1.0, float(gtex.get_height()))
	sp.offset = Vector2(-float(gtex.get_width()) * 0.5, 0.0)
	sp.position = Vector3(0.0, -0.26, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.40
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.97, 0.92, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	# Solid rock-shoulder colliders strictly on the LEFT and RIGHT carved-cliff wings —
	# leaving the central 4.5m open archway (x in [-2.25, +2.25]) 100% open & walkable!
	var world_w := float(gtex.get_width()) * sp.pixel_size
	_register_occluder(holder, sp, world_w * 0.58, world_h * 1.42, 0.35, 0.76)
	var wing_w := maxf(3.6, world_w * 0.32)
	var wing_cx := 2.25 + wing_w * 0.5
	for side_s in [-1.0, 1.0]:
		var sb := StaticBody3D.new()
		sb.name = "GatePillarCol_%s" % ("L" if side_s < 0.0 else "R")
		sb.collision_layer = 2
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(wing_w, 4.8, 2.4)
		cs.shape = bx
		cs.position = Vector3(side_s * wing_cx, 2.2, 0.1)
		sb.add_child(cs)
		holder.add_child(sb)

	# Warm Dusk/Night glowing hanging iron lanterns tucked right inside the stone jambs!
	var cam_ray := (PlayerScript.ORTHO_CAM_OFFSET - Vector3(0.0, 0.95, -0.4)).normalized()
	for lu in [0.358, 0.642]:
		var lu_f: float = float(lu)
		var lx_px: float = lu_f * float(gtex.get_width())
		var ly_px := (1.0 - 0.715) * float(gtex.get_height())
		var local_pt := Vector3((sp.offset.x + lx_px) * sp.pixel_size, (sp.offset.y + ly_px) * sp.pixel_size, 0.0)
		var world_pt := sp.to_global(local_pt) + cam_ray * 0.16
		var local_h := holder.to_local(world_pt)

		var halo := _create_soft_lantern_glow_sprite(holder, local_h, 0.90)
		halo.visible = false

		var lt := OmniLight3D.new()
		lt.light_color = Color(1.0, 0.78, 0.40)
		lt.light_energy = 0.0
		lt.omni_range = 9.5
		lt.position = local_h + Vector3(0.0, 0.12, 0.75)
		lt.shadow_enabled = false
		holder.add_child(lt)

		_street_lamps.append({
			"light": lt,
			"halo": halo,
			"dusk_e": 1.85,
			"night_e": 3.40,
			"phase": pos_xz.x * 0.33 + lu_f * 9.0,
		})
	return holder

func _spawn_woodland_pass_border(parent: Node3D, node_name: String, pos_xz: Vector2, is_west_edge: bool, north_span: float = 30.0, south_span: float = 12.0, road_half_clear: float = 4.5, river_z_skip: float = -9999.0, height_fn: Callable = Callable(), excl_circles: Array = []) -> Node3D:
	# OPTION 1 NATURAL WOODLAND PASS (ZERO sideways rock walls, ZERO crooked archways!):
	# Frames an open East/West dirt road exit with organic layered trees (Birch, Oak, Pine, riverside Willow),
	# mossy boulders, wild bushes, ferns & wildflowers nestled into the rolling grassy hills flanking the trail!
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, 0.0, pos_xz.y)
	parent.add_child(holder)

	var h_fn: Callable = height_fn if height_fn.is_valid() else Callable(self, "_sample_ground_y")
	var out_sign: float = -1.0 if is_west_edge else 1.0

	var tex_birch := GameState.load_crisp_tex("res://assets/sprites/prop-tree-birch-25d.png")
	var tex_oak := GameState.load_crisp_tex("res://assets/sprites/prop-oak-25d.png")
	var tex_pine := GameState.load_crisp_tex("res://assets/sprites/prop-pine-25d.png")
	var tex_willow := GameState.load_crisp_tex("res://assets/sprites/prop-tree-willow-25d.png")
	var tex_boulder := GameState.load_crisp_tex("res://assets/sprites/prop-boulder.png")
	var tex_stones := GameState.load_crisp_tex("res://assets/sprites/prop-mossy-stones.png")
	var tex_bush := GameState.load_crisp_tex("res://assets/sprites/prop-wild-berry-bush.png")
	var tex_fern := GameState.load_crisp_tex("res://assets/sprites/prop-wild-ferns.png")
	var tex_flowers := GameState.load_crisp_tex("res://assets/sprites/prop-wildflowers.png")
	var tex_grass := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass.png")

	var rng := RandomNumberGenerator.new()
	rng.seed = abs(node_name.hash()) + 9147

	# 1. Invisible off-road boundary colliders along the wooded flanks ONLY (road opening stays 100% open!)
	var col_body := StaticBody3D.new()
	col_body.name = "WoodlandBorderCollider"
	col_body.collision_layer = 2
	col_body.collision_mask = 0
	holder.add_child(col_body)
	var col_gap := maxf(3.8, road_half_clear - 0.5)
	if north_span > col_gap + 1.0:
		var n_len := north_span - col_gap
		var cs_n := CollisionShape3D.new()
		var bn := BoxShape3D.new()
		bn.size = Vector3(2.4, 8.0, n_len)
		cs_n.shape = bn
		cs_n.position = Vector3(out_sign * 0.9, 3.0, -(col_gap + n_len * 0.5))
		col_body.add_child(cs_n)
	if south_span > col_gap + 1.0:
		var s_len := south_span - col_gap
		var cs_s := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.4, 8.0, s_len)
		cs_s.shape = bs
		cs_s.position = Vector3(out_sign * 0.9, 3.0, col_gap + s_len * 0.5)
		col_body.add_child(cs_s)

	# 2. Organic Layered Woodland Trees flanking North & South of the open trail (two staggered depth bands!)
	var placed_trees: Array[Vector2] = []
	var z_min := pos_xz.y - north_span
	var z_max := pos_xz.y + south_span
	var z_step := 4.4
	var z_cur := z_min
	var idx := 0
	while z_cur <= z_max:
		var dz_signed := z_cur - pos_xz.y
		var min_clear := (road_half_clear + 3.4) if dz_signed > 0.0 else road_half_clear
		if absf(dz_signed) >= min_clear:
			var near_river := (river_z_skip > -9000.0 and absf(z_cur - river_z_skip) < 6.5)
			var in_river := (river_z_skip > -9000.0 and absf(z_cur - river_z_skip) < 4.6)
			if not in_river:
				# Front hill-shoulder tree + deeper hillside tree for lush layered woodland depth!
				for band in range(2):
					var x_off := (rng.randf_range(0.6, 2.8) if band == 0 else rng.randf_range(4.2, 8.0)) * out_sign
					var wz := z_cur + rng.randf_range(-1.4, 1.4)
					var wz_clear := (road_half_clear + 3.4) if (wz > pos_xz.y) else road_half_clear
					if absf(wz - pos_xz.y) < wz_clear:
						continue
					if river_z_skip > -9000.0 and absf(wz - river_z_skip) < 4.6:
						continue
					var wx := pos_xz.x + x_off
					var p2 := Vector2(wx, wz)
					var clash := false
					for prev in placed_trees:
						if p2.distance_to(prev) < 3.9:
							clash = true
							break
					if not clash:
						for ec in excl_circles:
							var ev: Vector3 = ec
							if Vector2(wx - ev.x, wz - ev.y).length() < ev.z:
								clash = true
								break
					if clash:
						continue
					placed_trees.append(p2)

					var roll := rng.randf()
					var ttex: Texture2D = tex_birch
					var wh := rng.randf_range(6.4, 7.6)
					if near_river and tex_willow != null and roll < 0.50:
						ttex = tex_willow
						wh = rng.randf_range(6.8, 7.8)
					elif roll < 0.44 and tex_birch != null:
						ttex = tex_birch
						wh = rng.randf_range(6.4, 7.5)
					elif roll < 0.74 and tex_oak != null:
						ttex = tex_oak
						wh = rng.randf_range(7.0, 8.2)
					elif tex_pine != null:
						ttex = tex_pine
						wh = rng.randf_range(7.4, 8.6)
					if ttex == null:
						continue

					# Sample highest ground across the trunk base (+front slope) so rolling hill triangles NEVER clip trunks!
					var gy := maxf(float(h_fn.call(wx, wz)), maxf(float(h_fn.call(wx, wz + 0.9)), float(h_fn.call(wx + out_sign * 0.6, wz))))
					var sp := Sprite3D.new()
					sp.name = "PassTree_%02d_%d" % [idx, band]
					sp.texture = ttex
					sp.centered = false
					sp.pixel_size = wh / maxf(1.0, float(ttex.get_height()))
					sp.offset = Vector2(-float(ttex.get_width()) * 0.5, 0.0)
					sp.flip_h = (rng.randf() < 0.5)
					sp.position = Vector3(wx - pos_xz.x, gy - 0.06, wz - pos_xz.y)
					sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
					sp.shaded = true
					sp.double_sided = true
					sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
					sp.alpha_scissor_threshold = 0.40
					sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					# IDEA #1: Subtle cooler deep-forest shadow shade on impassable border woods so sunlit choppable trees stand out naturally!
					var dim := rng.randf_range(0.84, 0.91) if band == 0 else rng.randf_range(0.75, 0.83)
					sp.modulate = Color(dim * 0.91, dim * 1.00, dim * 0.93, 1.0)
					sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					holder.add_child(sp)
				# Dense natural undergrowth hedge (bushes, mossy rocks, fallen logs & ferns) tucked right along the impassable treeline base!
				var ug_x := pos_xz.x + out_sign * rng.randf_range(-0.4, 2.6)
				var ug_z := z_cur + rng.randf_range(-1.5, 1.5)
				var ug_excl := false
				for ec in excl_circles:
					var ev: Vector3 = ec
					if Vector2(ug_x - ev.x, ug_z - ev.y).length() < ev.z:
						ug_excl = true; break
				if not ug_excl and absf(ug_z - pos_xz.y) >= (road_half_clear + 0.6) and (river_z_skip <= -9000.0 or absf(ug_z - river_z_skip) >= 5.0):
					var tex_log := GameState.load_crisp_tex("res://assets/sprites/prop-wild-hollow-log.png")
					var tex_br := GameState.load_crisp_tex("res://assets/sprites/prop-fallen-branch.png")
					for ui in range(2):
						var ux := ug_x + rng.randf_range(-1.6, 1.6)
						var uz := ug_z + rng.randf_range(-1.3, 1.3)
						if absf(uz - pos_xz.y) < (road_half_clear + 0.4):
							continue
						var uroll := rng.randf()
						var utex: Texture2D = tex_bush if (uroll < 0.36 and tex_bush != null) else (tex_boulder if (uroll < 0.56 and tex_boulder != null) else (tex_stones if (uroll < 0.72 and tex_stones != null) else (tex_log if (uroll < 0.84 and tex_log != null) else (tex_br if (uroll < 0.92 and tex_br != null) else tex_fern))))
						if utex == null:
							continue
						var ugy := maxf(float(h_fn.call(ux, uz)), float(h_fn.call(ux, uz + 0.6)))
						var uh := rng.randf_range(1.15, 1.62) if (utex == tex_bush or utex == tex_boulder) else rng.randf_range(0.95, 1.35)
						var usp := Sprite3D.new()
						usp.name = "PassUndergrowth_%02d_%d" % [idx, ui]
						usp.texture = utex
						usp.centered = false
						usp.pixel_size = uh / maxf(1.0, float(utex.get_height()))
						usp.offset = Vector2(-float(utex.get_width()) * 0.5, 0.0)
						usp.flip_h = (rng.randf() < 0.5)
						usp.position = Vector3(ux - pos_xz.x, ugy - 0.06, uz - pos_xz.y)
						usp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
						usp.shaded = true
						usp.double_sided = true
						usp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
						usp.alpha_scissor_threshold = 0.38
						usp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						usp.modulate = Color(0.82, 0.89, 0.80, 1.0)
						usp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
						holder.add_child(usp)
		z_cur += z_step
		idx += 1

	# 3. Cozy Hill-Shoulder Accent Cluster framing the trail mouth (mossy rocks, bushes, ferns & wildflowers)
	var shoulder_offsets: Array = [
		[Vector2(out_sign * 1.4, -road_half_clear + 0.1), tex_boulder, 1.25],
		[Vector2(out_sign * 3.8, -road_half_clear - 0.8), tex_bush,    1.35],
		[Vector2(out_sign * 0.4, -road_half_clear - 0.9), tex_fern,    1.10],
		[Vector2(out_sign * 2.2, -road_half_clear - 0.4), tex_flowers, 0.95],
		[Vector2(out_sign * 1.6,  road_half_clear - 0.1), tex_stones,  1.15],
		[Vector2(out_sign * 4.0,  road_half_clear + 0.9), tex_bush,    1.30],
		[Vector2(out_sign * 0.5,  road_half_clear + 0.8), tex_fern,    1.08],
		[Vector2(out_sign * 2.4,  road_half_clear + 0.3), tex_grass,   1.12],
	]
	for si in range(shoulder_offsets.size()):
		var so: Array = shoulder_offsets[si]
		var off2: Vector2 = so[0]
		var dtex: Texture2D = so[1]
		var dh: float = float(so[2])
		if dtex == null:
			continue
		var wx := pos_xz.x + off2.x
		var wz := pos_xz.y + off2.y
		if river_z_skip > -9000.0 and absf(wz - river_z_skip) < 4.8:
			continue
		var gy := float(h_fn.call(wx, wz))
		var dsp := Sprite3D.new()
		dsp.name = "PassShoulder_%02d" % si
		dsp.texture = dtex
		dsp.centered = false
		dsp.pixel_size = dh / maxf(1.0, float(dtex.get_height()))
		dsp.offset = Vector2(-float(dtex.get_width()) * 0.5, 0.0)
		dsp.flip_h = (si % 2 == 1)
		dsp.position = Vector3(off2.x, gy - 0.08, off2.y)
		dsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		dsp.shaded = true
		dsp.double_sided = true
		dsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		dsp.alpha_scissor_threshold = 0.38
		dsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		dsp.modulate = Color(0.96, 0.96, 0.90, 1.0)
		dsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(dsp)

	return holder

func _spawn_side_gatehouse_arch(parent: Node3D, node_name: String, pos_xz: Vector2, _world_h: float = 9.2, flip_h: bool = false, north_span: float = 28.0, south_span: float = 12.0, taper_north: bool = false, taper_south: bool = false) -> Node3D:
	# OPTION B STRAIGHT 3D LIMESTONE-AND-TIMBER SIDE ARCHWAY + SEAMLESS HAND-PAINTED CLIFF WALLS!
	# - Zero paper-thin sideways sprites & zero crooked diagonals:
	#   1. Twin solid 3D dressed pale-limestone archway jamb pillars embedded straight North-South (only a gentle
	#      6-deg toe-in toward the camera so the stone masonry & hanging lanterns read warmly without looking crooked!)
	#   2. Heavy dark weathered oak timber lintel beam + 4 forged-iron straps + angled wooden knee braces +
	#      twin warm glowing wrought-iron hanging sconce lanterns spanning straight over the wide open dirt road!
	#   3. Thick, chunky hand-painted cool-limestone cliff walls (prop-cliff-ridge-ns.png) running straight & flush
	#      into BOTH stone jambs, plus a continuous hand-painted cliff-top brow arching smoothly overhead!
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	# Outward normal along X: West border faces outward to -X (flip_h = true); East border faces outward to +X (flip_h = false)
	var out_x: float = -1.0 if flip_h else 1.0
	var ridge_tex := GameState.load_crisp_tex("res://assets/sprites/prop-cliff-ridge-ns.png")
	var moss_stones_tex := GameState.load_crisp_tex("res://assets/sprites/prop-mossy-stones.png")
	var rock_tex_a := GameState.load_crisp_tex("res://assets/sprites/prop-town-rock-a.png")
	var fern_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-ferns.png")

	# Exact pale cool-limestone, weathered dark-oak, and wrought-iron materials matching prop-cliff-arch-north.png!
	var jamb_mat := StandardMaterial3D.new()
	jamb_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-cobble.jpg")
	jamb_mat.albedo_color = Color(0.86, 0.83, 0.75)
	jamb_mat.uv1_triplanar = true
	jamb_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	jamb_mat.roughness = 0.88
	jamb_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var plinth_mat := StandardMaterial3D.new()
	plinth_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-fieldstone.jpg")
	plinth_mat.albedo_color = Color(0.76, 0.74, 0.68)
	plinth_mat.uv1_triplanar = true
	plinth_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	plinth_mat.roughness = 0.92
	plinth_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var timber_mat := StandardMaterial3D.new()
	timber_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	timber_mat.albedo_color = Color(0.56, 0.41, 0.27)
	timber_mat.uv1_triplanar = true
	timber_mat.uv1_scale = Vector3(0.60, 0.60, 0.60)
	timber_mat.roughness = 0.86
	timber_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.16, 0.16, 0.17)
	iron_mat.roughness = 0.46
	iron_mat.metallic = 0.74

	# Gentle 14-degree turn toward the village/camera so the archway looks straight & solid while clearly displaying
	# BOTH dressed-stone jambs, the dark-oak timber lintel & braces, and BOTH hanging lanterns!
	var arch_frame := Node3D.new()
	arch_frame.name = "StraightArchFrame"
	arch_frame.position = Vector3(out_x * 0.15, 0.0, 0.0)
	arch_frame.rotation_degrees = Vector3(0.0, -14.0 if flip_h else 14.0, 0.0)
	holder.add_child(arch_frame)

	const JAMB_Z := 2.70 # 5.4m center-to-center -> wide 4.3m open roadway dead-centered on the dirt road!

	# --- 1. SOLID 3D DRESSED LIMESTONE JAMBS + WEATHERED OAK LINTEL + BRACES + TWIN GLOWING LANTERNS ---
	for ji in range(2):
		var z_sign: float = -1.0 if ji == 0 else 1.0
		var pz: float = z_sign * JAMB_Z

		# Stepped limestone base plinth
		var plinth := MeshInstance3D.new()
		var pbm := BoxMesh.new(); pbm.size = Vector3(2.25, 0.46, 1.32)
		plinth.mesh = pbm; plinth.material_override = plinth_mat
		plinth.position = Vector3(0.0, 0.15, pz)
		plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		arch_frame.add_child(plinth)

		# Solid dressed limestone jamb pillar embedded cleanly into the cliff shoulder
		var jamb := MeshInstance3D.new()
		var jbm := BoxMesh.new(); jbm.size = Vector3(1.85, 3.25, 1.06)
		jamb.mesh = jbm; jamb.material_override = jamb_mat
		jamb.position = Vector3(0.0, 1.92, pz)
		jamb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		arch_frame.add_child(jamb)

		# Carved stone cornice ledge capping each stone jamb cleanly under the timber lintel
		var jcap := MeshInstance3D.new()
		var jcm := BoxMesh.new(); jcm.size = Vector3(2.12, 0.22, 1.24)
		jcap.mesh = jcm; jcap.material_override = plinth_mat
		jcap.position = Vector3(0.0, 3.46, pz)
		jcap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		arch_frame.add_child(jcap)

		# Heavy vertical oak timber framing post inset along the inner village-facing edge of each stone jamb
		var post := MeshInstance3D.new()
		var pom := BoxMesh.new(); pom.size = Vector3(0.32, 3.30, 0.32)
		post.mesh = pom; post.material_override = timber_mat
		post.position = Vector3(-out_x * 0.88, 1.94, pz - z_sign * 0.42)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		arch_frame.add_child(post)

		# Angled dark-oak knee brace supporting the overhead lintel beam
		var brace := MeshInstance3D.new()
		var brm := BoxMesh.new(); brm.size = Vector3(0.28, 1.48, 0.28)
		brace.mesh = brm; brace.material_override = timber_mat
		brace.position = Vector3(-out_x * 0.84, 2.94, pz - z_sign * 0.96)
		brace.rotation_degrees = Vector3(z_sign * 44.0, 0.0, 0.0)
		brace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		arch_frame.add_child(brace)

		# Twin hanging wrought-iron sconce lanterns mounted cleanly on the inner jambs (facing the village!)
		var lz := pz - z_sign * 0.88
		var ly := 2.48
		var bracket := MeshInstance3D.new()
		var bkm := BoxMesh.new(); bkm.size = Vector3(0.10, 0.10, 0.44)
		bracket.mesh = bkm; bracket.material_override = iron_mat
		bracket.position = Vector3(-out_x * 1.06, ly + 0.30, pz - z_sign * 0.66)
		arch_frame.add_child(bracket)

		var cage := MeshInstance3D.new()
		var cgm := BoxMesh.new(); cgm.size = Vector3(0.24, 0.36, 0.24)
		cage.mesh = cgm; cage.material_override = iron_mat
		cage.position = Vector3(-out_x * 1.10, ly + 0.04, lz)
		arch_frame.add_child(cage)

		var halo_local := Vector3(-out_x * 1.18, ly + 0.02, lz)
		var halo := _create_soft_lantern_glow_sprite(arch_frame, halo_local, 0.92)
		halo.visible = false

		var lt := OmniLight3D.new()
		lt.light_color = Color(1.0, 0.78, 0.40)
		lt.light_energy = 0.0
		lt.omni_range = 10.5
		lt.position = halo_local + Vector3(-out_x * 0.25, -0.06, 0.0)
		lt.shadow_enabled = false
		arch_frame.add_child(lt)

		_street_lamps.append({
			"light": lt,
			"halo": halo,
			"dusk_e": 1.85,
			"night_e": 3.45,
			"phase": pos_xz.y * 0.31 + float(ji) * 4.5,
		})

	# Heavy Weathered Dark-Oak Overhead Timber Lintel Beam (crisp 1.35m beam width, NOT a wide slab!) + 4 Forged-Iron Straps!
	var lintel := MeshInstance3D.new()
	var ltm := BoxMesh.new(); ltm.size = Vector3(1.38, 0.50, JAMB_Z * 2.0 + 1.45)
	lintel.mesh = ltm; lintel.material_override = timber_mat
	lintel.position = Vector3(-out_x * 0.22, 3.68, 0.0)
	lintel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	arch_frame.add_child(lintel)

	for sz_f in [-2.25, -1.25, 1.25, 2.25]:
		var strap := MeshInstance3D.new()
		var stm := BoxMesh.new(); stm.size = Vector3(1.48, 0.56, 0.18)
		strap.mesh = stm; strap.material_override = iron_mat
		strap.position = Vector3(-out_x * 0.22, 3.68, float(sz_f))
		arch_frame.add_child(strap)

	# --- 2. HAND-PAINTED COOL-LIMESTONE CLIFF BROW RESTING CLEANLY BEHIND THE OAK LINTEL ---
	if ridge_tex != null:
		var brow := Sprite3D.new()
		brow.name = "ArchwayOverheadCliffBrow"
		brow.texture = ridge_tex
		brow.centered = true
		brow.flip_h = flip_h
		var brow_w := 5.60
		brow.pixel_size = brow_w / maxf(1.0, float(ridge_tex.get_width()))
		var brow_raw_h := float(ridge_tex.get_height()) * brow.pixel_size
		brow.scale = Vector3(1.0, 6.40 / maxf(0.1, brow_raw_h), 1.0)
		brow.position = Vector3(out_x * 2.25, 3.94, 0.15)
		brow.rotation_degrees = Vector3(-90.0, 0.0, 12.0 * out_x)
		brow.shaded = true
		brow.double_sided = true
		brow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		brow.alpha_scissor_threshold = 0.36
		brow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		brow.modulate = Color(0.99, 0.98, 0.94, 1.0)
		brow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(brow)

	# --- 3. THICK, CHUNKY, SLOPE-MATCHED COOL-LIMESTONE CLIFF WALLS LINED UP DEAD-STRAIGHT WITH BOTH JAMBS! ---
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(pos_xz.x * 173.0 + pos_xz.y * 91.0)) + 409
	const RIDGE_WORLD_W := 8.60
	const SEG_Z_LEN := 9.20
	const STRIDE_Z := 5.20

	var wings: Array = [
		{"dir": -1.0, "span": north_span, "taper": taper_north, "tag": "N", "start_z": -4.00},
		{"dir":  1.0, "span": south_span, "taper": taper_south, "tag": "S", "start_z":  4.00},
	]
	for w_cfg in wings:
		var z_dir: float = float(w_cfg["dir"])
		var span: float = float(w_cfg["span"])
		var do_taper: bool = bool(w_cfg["taper"])
		var tag: String = str(w_cfg["tag"])
		var start_z: float = float(w_cfg["start_z"])
		if span < 1.2:
			continue

		if ridge_tex != null:
			var seg_count := maxi(1, int(ceil(span / STRIDE_Z)))
			var actual_stride := span / float(seg_count)

			for si in range(seg_count):
				var seg_z_len := minf(SEG_Z_LEN, maxf(actual_stride * 1.45, minf(span + 1.4, SEG_Z_LEN)))
				var dist_center := (float(si) + 0.5) * actual_stride
				var lz := start_z + z_dir * dist_center
				# Dead-straight alignment with BOTH stone jambs, curving gently inward only at the far NW/NE valley corner!
				var corner_curve := smoothstep(18.0, 30.0, dist_center) * (-out_x * 3.0) if (z_dir < 0.0 and north_span > 22.0) else 0.0
				var x_off := out_x * 1.95 + corner_curve + rng.randf_range(-0.14, 0.14)
				var wx := pos_xz.x + x_off
				var wz := pos_xz.y + lz
				var local_gy := _sample_ground_y(wx, clampf(wz, -44.0, 44.0)) - gy

				var rsp := Sprite3D.new()
				rsp.name = "SideCliffRidge_%s_%02d" % [tag, si]
				rsp.texture = ridge_tex
				rsp.centered = true
				rsp.flip_h = flip_h
				rsp.pixel_size = RIDGE_WORLD_W / maxf(1.0, float(ridge_tex.get_width()))
				var raw_h_m := float(ridge_tex.get_height()) * rsp.pixel_size
				rsp.scale = Vector3(1.0, seg_z_len / maxf(0.1, raw_h_m), 1.0)
				var y_lift := 0.88 + float(si) * 0.020
				rsp.position = Vector3(x_off, local_gy + y_lift, lz)
				rsp.rotation_degrees = Vector3(-90.0, 0.0, 22.0 * out_x)
				rsp.shaded = true
				rsp.double_sided = true
				rsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				rsp.alpha_scissor_threshold = 0.36
				rsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				rsp.modulate = Color(0.99, 0.98, 0.94, 1.0)
				rsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(rsp)
				_side_cliff_tiles.append({
					"node": rsp,
					"wx": wx,
					"wz": wz,
					"half_z": seg_z_len * 0.44,
					"y_lift": y_lift,
					"out_x": out_x,
					"is_flat": true,
				})

				# Natural meadow boulders & ferns tucked along the inner cliff foot to ground the rocky base into grass!
				var foot_tex: Texture2D = rock_tex_a if (si % 2 == 0) else fern_tex
				if foot_tex != null:
					var fsp := Sprite3D.new()
					fsp.texture = foot_tex
					fsp.centered = false
					fsp.pixel_size = 1.25 / maxf(1.0, float(foot_tex.get_height()))
					fsp.offset = Vector2(-float(foot_tex.get_width()) * 0.5, 0.0)
					fsp.flip_h = rng.randf() < 0.5
					var fx := x_off - out_x * (RIDGE_WORLD_W * 0.44)
					fsp.position = Vector3(fx, local_gy - 0.04, lz)
					fsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
					fsp.shaded = true
					fsp.double_sided = true
					fsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
					fsp.alpha_scissor_threshold = 0.38
					fsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					fsp.modulate = Color(0.98, 0.96, 0.92, 1.0)
					fsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					holder.add_child(fsp)
					_side_cliff_tiles.append({
						"node": fsp,
						"wx": pos_xz.x + fx,
						"wz": wz,
						"half_z": 0.0,
						"y_lift": -0.04,
						"is_flat": false,
					})

			# Riverbank rocky boulder cap right where a tapered cliff wing meets the water's edge!
			if do_taper and moss_stones_tex != null:
				var tip_z := start_z + z_dir * (span + 0.35)
				var tip_x := out_x * 1.15
				var tip_gy := _sample_ground_y(pos_xz.x + tip_x, clampf(pos_xz.y + tip_z, -44.0, 44.0)) - gy
				var bsp := Sprite3D.new()
				bsp.name = "SideCliffRiverRocks_%s" % tag
				bsp.texture = moss_stones_tex
				bsp.centered = false
				bsp.pixel_size = 2.25 / maxf(1.0, float(moss_stones_tex.get_height()))
				bsp.offset = Vector2(-float(moss_stones_tex.get_width()) * 0.5, 0.0)
				bsp.flip_h = flip_h
				bsp.position = Vector3(tip_x, tip_gy - 0.14, tip_z)
				bsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
				bsp.shaded = true
				bsp.double_sided = true
				bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				bsp.alpha_scissor_threshold = 0.38
				bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				bsp.modulate = Color(0.96, 0.95, 0.92, 1.0)
				bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				holder.add_child(bsp)
				_side_cliff_tiles.append({
					"node": bsp,
					"wx": pos_xz.x + tip_x,
					"wz": pos_xz.y + tip_z,
					"half_z": 0.0,
					"y_lift": -0.10,
					"is_flat": false,
				})

		# Solid StaticBody3D CliffCollider covering the ENTIRE North or South cliff wing + stone jamb!
		# Leaves the wide 4.4m central roadway (z in [-2.2, +2.2]) 100% open & walkable!
		var col_len := span + 1.40
		var col_cz := z_dir * (2.20 + col_len * 0.5)
		var sb := StaticBody3D.new()
		sb.name = "CliffCollider_SideWing_%s" % tag
		sb.collision_layer = 2
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(5.6, 6.2, col_len)
		cs.shape = bx
		cs.position = Vector3(out_x * 1.65, 2.8, col_cz)
		sb.add_child(cs)
		holder.add_child(sb)

	call_deferred("_ground_side_cliffs_to_terrain")
	return holder

func _ground_side_cliffs_to_terrain() -> void:
	# Snaps AND slope-pitches every hand-painted N-S side cliff ridge cleanly onto the ACTUAL 3D TerrainMesh
	# height (Layer 1 only!) so rising NW/NE hillslopes NEVER create gaps or swallow any tile!
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var excl: Array[RID] = []
	if player != null:
		excl.append(player.get_rid())
	for entry in _side_cliff_tiles:
		var n3: Node3D = entry["node"]
		if n3 == null or not is_instance_valid(n3):
			continue
		var wx: float = float(entry["wx"])
		var wz: float = float(entry["wz"])
		var hz: float = float(entry["half_z"])
		var y_lift: float = float(entry["y_lift"])
		var is_flat: bool = bool(entry["is_flat"])

		var sample_y := func(sx: float, sz: float) -> float:
			var fallback := _sample_ground_y(sx, clampf(sz, -44.0, 44.0))
			var q := PhysicsRayQueryParameters3D.create(Vector3(sx, 28.0, sz), Vector3(sx, -6.0, sz))
			q.collision_mask = 1
			q.exclude = excl
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				return maxf(fallback, float((hit["position"] as Vector3).y))
			return fallback

		if is_flat and hz > 0.2:
			var ox: float = float(entry.get("out_x", 1.0))
			var yn: float = float(sample_y.call(wx, wz - hz))
			var ym: float = float(sample_y.call(wx, wz))
			var ys: float = float(sample_y.call(wx, wz + hz))
			var y_in: float = float(sample_y.call(wx - ox * 3.0, wz))
			var y_out: float = float(sample_y.call(wx + ox * 3.0, wz))
			var mid_y := maxf(ym, maxf((yn + ys) * 0.5, (y_in + y_out) * 0.5))
			# Pitch along N-S hillslope AND roll outward (+Z/+X) to ride seamlessly over the rising highland plateau!
			var pitch_deg := clampf(rad_to_deg(atan2(yn - ys, maxf(1.0, hz * 2.0))), -26.0, 26.0)
			var roll_deg := clampf(rad_to_deg(atan2(maxf(0.8, y_out - y_in + 1.6), 6.0)), 14.0, 34.0) * ox
			n3.global_position.y = mid_y + y_lift
			n3.rotation_degrees = Vector3(-90.0 + pitch_deg, 0.0, roll_deg)
		else:
			n3.global_position.y = float(sample_y.call(wx, wz)) + y_lift

var _sm_horizon_heights: PackedFloat32Array = PackedFloat32Array()
var _sm_horizon_nx: int = 0
var _sm_horizon_nz: int = 0

func _build_sunmeadow_seamless_horizon() -> void:
	# Replaces disjoint flat skirts with ONE continuous outer terrain ring sharing TerrainMesh's exact terrain_concept1.gdshader
	# + sunmeadow_splat.png (edge-clamped!) AND continuous RiverWater extensions West & East so roads, hills, grass & river
	# flow naturally past every border with ZERO straight cutoff seams and ZERO blue sky corners!
	var horizon_root := Node3D.new()
	horizon_root.name = "SunmeadowSeamlessHorizon"
	add_child(horizon_root)

	var tm := get_node_or_null("TerrainMesh") as MeshInstance3D
	var tmat: Material = tm.material_override if tm != null else null
	if tmat is ShaderMaterial:
		var sp_abs := ProjectSettings.globalize_path("res://assets/textures/sunmeadow_splat.png")
		if FileAccess.file_exists(sp_abs):
			var sp_img := Image.load_from_file(sp_abs)
			if sp_img != null:
				(tmat as ShaderMaterial).set_shader_parameter("splat_map", ImageTexture.create_from_image(sp_img))
	if tmat != null and tm.mesh != null:
		# Read Sunmeadow's EXACT baked TerrainMesh boundary heights & normals so the extended horizon joins at 0.000m with ZERO seam!
		var west_edge_h: Dictionary = {}  # round(z) -> y
		var east_edge_h: Dictionary = {}  # round(z) -> y
		var north_edge_h: Dictionary = {} # round(x) -> y
		var south_edge_h: Dictionary = {} # round(x) -> y
		var arrs := tm.mesh.surface_get_arrays(0)
		if arrs.size() > Mesh.ARRAY_VERTEX:
			var verts: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
			for v in verts:
				if v.x <= -47.4:
					west_edge_h[int(round(v.z))] = v.y
				elif v.x >= 47.4:
					east_edge_h[int(round(v.z))] = v.y
				if v.z <= -41.4:
					north_edge_h[int(round(v.x))] = v.y
				elif v.z >= 37.4:
					south_edge_h[int(round(v.x))] = v.y

		# Build 172m x 156m outer terrain ring (-86..+86 in X, -78..+78 in Z) skipping strictly the interior [-48..+48, -42..+38]
		const STEP := 2.0
		const X_MIN := -86.0
		const X_MAX := 86.0
		const Z_MIN := -78.0
		const Z_MAX := 78.0
		var nx := int((X_MAX - X_MIN) / STEP)
		var nz := int((Z_MAX - Z_MIN) / STEP)

		var heights := PackedFloat32Array()
		heights.resize((nx + 1) * (nz + 1))
		for iz in range(nz + 1):
			var wz := Z_MIN + float(iz) * STEP
			for ix in range(nx + 1):
				var wx := X_MIN + float(ix) * STEP
				var h := _sample_sunmeadow_horizon_y_exact(wx, wz, west_edge_h, east_edge_h, north_edge_h, south_edge_h)
				heights[iz * (nx + 1) + ix] = h
		_sm_horizon_heights = heights
		_sm_horizon_nx = nx
		_sm_horizon_nz = nz

		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for iz in range(nz):
			var z0 := Z_MIN + float(iz) * STEP
			var z1 := z0 + STEP
			for ix in range(nx):
				var x0 := X_MIN + float(ix) * STEP
				var x1 := x0 + STEP
				# Skip cells strictly inside Sunmeadow's existing 96x80 TerrainMesh!
				if x0 >= -48.0 and x1 <= 48.0 and z0 >= -42.0 and z1 <= 38.0:
					continue
				var p00 := Vector3(x0, heights[iz * (nx + 1) + ix], z0)
				var p10 := Vector3(x1, heights[iz * (nx + 1) + (ix + 1)], z0)
				var p01 := Vector3(x0, heights[(iz + 1) * (nx + 1) + ix], z1)
				var p11 := Vector3(x1, heights[(iz + 1) * (nx + 1) + (ix + 1)], z1)

				var n00 := _horizon_grid_normal(heights, nx, nz, ix, iz, STEP)
				var n10 := _horizon_grid_normal(heights, nx, nz, ix + 1, iz, STEP)
				var n01 := _horizon_grid_normal(heights, nx, nz, ix, iz + 1, STEP)
				var n11 := _horizon_grid_normal(heights, nx, nz, ix + 1, iz + 1, STEP)

				st.set_normal(n00); st.add_vertex(p00)
				st.set_normal(n10); st.add_vertex(p10)
				st.set_normal(n11); st.add_vertex(p11)
				st.set_normal(n00); st.add_vertex(p00)
				st.set_normal(n11); st.add_vertex(p11)
				st.set_normal(n01); st.add_vertex(p01)

		var ring_mi := MeshInstance3D.new()
		ring_mi.name = "HorizonTerrainRing"
		ring_mi.mesh = st.commit()
		ring_mi.material_override = tmat
		ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		horizon_root.add_child(ring_mi)
		ring_mi.create_trimesh_collision()

	# Continuous West & East River Extensions using Sunmeadow's EXACT RiverWater ShaderMaterial!
	var rw := get_node_or_null("RiverWater") as MeshInstance3D
	var wmat: Material = rw.material_override if rw != null else null
	if wmat != null:
		for side_cfg in [
			{"name": "RiverExtWest", "x0": -86.0, "x1": -47.6, "z_edge": 16.9, "z_far": 17.5},
			{"name": "RiverExtEast", "x0": 47.6,  "x1": 86.0,  "z_edge": 11.9, "z_far": 12.2},
		]:
			var x_start := float(side_cfg["x0"])
			var x_end := float(side_cfg["x1"])
			var z_edge := float(side_cfg["z_edge"])
			var z_far := float(side_cfg["z_far"])
			var is_w := (x_start < 0.0)
			var rst := SurfaceTool.new()
			rst.begin(Mesh.PRIMITIVE_TRIANGLES)
			const RSEGS := 24
			const RHALF := 3.65
			for ri in range(RSEGS):
				var t0 := float(ri) / float(RSEGS)
				var t1 := float(ri + 1) / float(RSEGS)
				var rx0 := lerpf(x_start, x_end, t0)
				var rx1 := lerpf(x_start, x_end, t1)
				var rz0 := lerpf(z_far, z_edge, t0) if is_w else lerpf(z_edge, z_far, t0)
				var rz1 := lerpf(z_far, z_edge, t1) if is_w else lerpf(z_edge, z_far, t1)
				var u0 := rx0 * 0.12
				var u1 := rx1 * 0.12
				var l0 := Vector3(rx0, -0.52, rz0 - RHALF)
				var r0 := Vector3(rx0, -0.52, rz0 + RHALF)
				var l1 := Vector3(rx1, -0.52, rz1 - RHALF)
				var r1 := Vector3(rx1, -0.52, rz1 + RHALF)
				rst.set_normal(Vector3.UP); rst.set_uv(Vector2(u0, 0.0)); rst.add_vertex(l0)
				rst.set_normal(Vector3.UP); rst.set_uv(Vector2(u1, 0.0)); rst.add_vertex(l1)
				rst.set_normal(Vector3.UP); rst.set_uv(Vector2(u1, 1.0)); rst.add_vertex(r1)
				rst.set_normal(Vector3.UP); rst.set_uv(Vector2(u0, 0.0)); rst.add_vertex(l0)
				rst.set_normal(Vector3.UP); rst.set_uv(Vector2(u1, 1.0)); rst.add_vertex(r1)
				rst.set_normal(Vector3.UP); rst.set_uv(Vector2(u0, 1.0)); rst.add_vertex(r0)
			var rmi := MeshInstance3D.new()
			rmi.name = str(side_cfg["name"])
			rmi.mesh = rst.commit()
			rmi.material_override = wmat
			rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			horizon_root.add_child(rmi)

	# Populate exact visual-only Neighbor Border Mirrors (Route 1 North, Route 2 West, Route 3 East) + lush distant woods!
	var mirror_root := Node3D.new()
	mirror_root.name = "NeighborBorderMirrors"
	horizon_root.add_child(mirror_root)
	var sm_h_fn := Callable(self, "_sample_sunmeadow_horizon_y")
	var sm_excl: Array = []

	# A. North Border Mirror (Route 1: Whispering Timberland REAL southern trees, exact offset delta = (-0.2, -79.8))
	# ZERO phantom oaks — mirrors Route 1's actual Meadow Birches, South Signpost & South Trail Lantern!
	_spawn_border_mirror_sprite(mirror_root, "MirrorR1_SouthSign", "res://assets/sprites/prop-signpost.png", Vector2(3.6, -42.0), 0.0, 2.05, false, sm_h_fn, -0.02)
	var r1_lamp := _spawn_hd_trail_lantern(mirror_root, "MirrorR1_SouthLamp", Vector2(-3.8, -43.6), false)
	if r1_lamp != null:
		r1_lamp.position.y = float(sm_h_fn.call(-3.8, -43.6)) + 0.04
	for r1_tr in [
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(-8.0, -44.3),  6.6, false],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(8.3, -45.0),   6.8, true],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(-15.7, -45.8), 7.0, false],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(16.0, -46.6),  7.1, true],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(-7.0, -53.0),  6.5, true],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(9.0, -55.3),   6.9, false],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(18.3, -57.0),  7.0, false],
	]:
		_spawn_border_mirror_sprite(mirror_root, "MirrorR1_Tree_%d" % sm_excl.size(), str(r1_tr[0]), r1_tr[1], 0.0, float(r1_tr[2]), bool(r1_tr[3]), sm_h_fn, -0.04)
		sm_excl.append(Vector3(float(r1_tr[1].x), float(r1_tr[1].y), 4.2))
	# Keep the central Route 1 South clearing free of random horizon oaks/pines so it matches Route 1's actual entrance!
	sm_excl.append(Vector3(0.0, -50.0, 14.5))

	# B. West Border Mirror (Route 2: Willowmist Riverway REAL East approach, exact offset delta = (-87.2, -2.55))
	var r2_lamp := _spawn_hd_trail_lantern(mirror_root, "MirrorR2_EastLamp", Vector2(-51.0, 2.65), false, "north")
	if r2_lamp != null:
		r2_lamp.position.y = float(sm_h_fn.call(-51.0, 2.65)) + 0.04
	for r2_tr in [
		["res://assets/sprites/prop-tree-birch-25d.png",  Vector2(-53.7, -11.05), 6.8, false],
		["res://assets/sprites/prop-tree-birch-25d.png",  Vector2(-61.2, -9.75),  6.6, true],
		["res://assets/sprites/prop-tree-birch-25d.png",  Vector2(-55.7, 6.65),   6.9, false],
		["res://assets/sprites/prop-tree-willow-25d.png", Vector2(-64.7, 7.05),   7.3, false],
		["res://assets/sprites/prop-tree-birch-25d.png",  Vector2(-68.7, 4.65),   6.5, true],
		["res://assets/sprites/prop-tree-birch-25d.png",  Vector2(-53.0, -22.05), 7.0, true],
		["res://assets/sprites/prop-oak-25d.png",         Vector2(-61.7, -23.55), 7.7, false],
	]:
		_spawn_border_mirror_sprite(mirror_root, "MirrorR2_Tree_%d" % sm_excl.size(), str(r2_tr[0]), r2_tr[1], 0.0, float(r2_tr[2]), bool(r2_tr[3]), sm_h_fn, -0.04)
		sm_excl.append(Vector3(float(r2_tr[1].x), float(r2_tr[1].y), 4.0))
	# Mirror Route 2's iconic riverside tall-grass glades north & south of the West road!
	_spawn_border_mirror_tall_grass_patch(mirror_root, "MirrorR2_GrassN", Vector2(-60.0, -9.5), Vector2(10.0, 4.2), 26, sm_h_fn, 7101)
	_spawn_border_mirror_tall_grass_patch(mirror_root, "MirrorR2_GrassS", Vector2(-60.5, 7.8),  Vector2(9.0, 3.8),  24, sm_h_fn, 7102)
	sm_excl.append(Vector3(-56.0, -1.0, 12.5))
	sm_excl.append(Vector3(-50.0, 7.0, 6.5))

	# C. East Border Mirror (Route 3: Amberleaf Foothills REAL West approach, exact offset delta = (+87.4, -2.70))
	var r3_lamp := _spawn_hd_trail_lantern(mirror_root, "MirrorR3_WestLamp", Vector2(51.4, 2.7), false, "north")
	if r3_lamp != null:
		r3_lamp.position.y = float(sm_h_fn.call(51.4, 2.7)) + 0.04
	for r3_tr in [
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(53.9, -10.2), 6.8, false],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(61.9, -11.2), 6.7, true],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(54.9, 7.8),   6.9, false],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(62.9, 8.5),   6.6, true],
		["res://assets/sprites/prop-tree-birch-25d.png", Vector2(53.4, -22.2), 7.0, true],
		["res://assets/sprites/prop-oak-25d.png",        Vector2(62.9, -24.7), 7.7, false],
	]:
		_spawn_border_mirror_sprite(mirror_root, "MirrorR3_Tree_%d" % sm_excl.size(), str(r3_tr[0]), r3_tr[1], 0.0, float(r3_tr[2]), bool(r3_tr[3]), sm_h_fn, -0.04)
		sm_excl.append(Vector3(float(r3_tr[1].x), float(r3_tr[1].y), 4.0))
	# Mirror Route 3's lush foothill tall-grass glades right alongside those birches!
	_spawn_border_mirror_tall_grass_patch(mirror_root, "MirrorR3_GrassN", Vector2(60.0, -9.2), Vector2(10.0, 4.4), 28, sm_h_fn, 7201)
	_spawn_border_mirror_tall_grass_patch(mirror_root, "MirrorR3_GrassS", Vector2(59.0, 7.8),  Vector2(9.5, 4.2),  26, sm_h_fn, 7202)
	sm_excl.append(Vector3(57.0, -0.8, 12.5))

	# Populate lush distant continuing forest & meadow vista outside Sunmeadow's borders (dense wooded hills on East & West!)
	_spawn_distant_horizon_woods(horizon_root, {
		"seed": 41029,
		"inner_rect": Rect2(-47.5, -42.5, 95.0, 86.5),
		"outer_rect": Rect2(-82.0, -72.0, 164.0, 140.0),
		"clear_x_roads": [Vector2(0.75, 5.2)], # Keep North road (x=-1.1..2.6) wide open!
		"clear_z_roads": [Vector2(-0.82, 5.4)], # Asymmetric road clearance below keeps canopies off road while lush trees hug the hills!
		"west_river_z": 17.1,
		"east_river_z": 12.0,
		"exclude_circles": sm_excl,
		"height_fn": sm_h_fn,
	})

func _lookup_edge_h(tbl: Dictionary, coord: float, fallback: float) -> float:
	var k := int(round(coord))
	if tbl.has(k):
		return float(tbl[k])
	for d in [1, -1, 2, -2]:
		if tbl.has(k + d):
			return float(tbl[k + d])
	return fallback

func _sample_sunmeadow_horizon_y_exact(wx: float, wz: float, west_h: Dictionary, east_h: Dictionary, north_h: Dictionary, south_h: Dictionary) -> float:
	var clamped_x := clampf(wx, -48.0, 48.0)
	var clamped_z := clampf(wz, -42.0, 38.0)
	var base_h := _sample_ground_y(clamped_x, clamped_z)
	if wx <= -46.0 and wz >= -42.0 and wz <= 38.0:
		base_h = _lookup_edge_h(west_h, wz, base_h)
	elif wx >= 46.0 and wz >= -42.0 and wz <= 38.0:
		base_h = _lookup_edge_h(east_h, wz, base_h)
	elif wz <= -40.0 and wx >= -48.0 and wx <= 48.0:
		base_h = _lookup_edge_h(north_h, wx, base_h)
	elif wz >= 36.0 and wx >= -48.0 and wx <= 48.0:
		base_h = _lookup_edge_h(south_h, wx, base_h)
	elif wx < -48.0 and wz < -42.0:
		base_h = _lookup_edge_h(west_h, -42.0, base_h)
	elif wx > 48.0 and wz < -42.0:
		base_h = _lookup_edge_h(east_h, -42.0, base_h)
	elif wx < -48.0 and wz > 38.0:
		base_h = _lookup_edge_h(west_h, 38.0, base_h)
	elif wx > 48.0 and wz > 38.0:
		base_h = _lookup_edge_h(east_h, 38.0, base_h)

	# Soft, natural rolling grassy hills beyond Sunmeadow's West (x < -48) and East (x > +48) borders:
	# Starts smoothly past ±49.8m so the join at ±48m has ZERO normal crease while hills swell gently on both flanks of the road!
	if wx < -48.0:
		var hill_w := smoothstep(-49.8, -68.0, wx)
		var road_carve_w := smoothstep(2.4, 9.2, absf(wz + 0.75))
		var river_z_w := lerpf(16.9, 17.5, clampf((-48.0 - wx) / 38.0, 0.0, 1.0))
		var rdist_w := absf(wz - river_z_w)
		var river_carve_w := smoothstep(4.2, 9.6, rdist_w)
		var south_fade_w := smoothstep(28.0, 10.0, wz)
		var hill_roll := 0.86 + 0.18 * sin(wx * 0.085 + wz * 0.075) + 0.12 * cos(wz * 0.12 - 0.4)
		var lift_w := hill_w * (3.1 * south_fade_w + 1.35) * road_carve_w * river_carve_w * hill_roll
		base_h = maxf(base_h, base_h + lift_w)
		if rdist_w < 3.8:
			base_h = lerpf(base_h, -1.35, smoothstep(3.8, 2.0, rdist_w))
	elif wx > 48.0:
		var hill_e := smoothstep(49.8, 68.0, wx)
		var road_carve_e := smoothstep(2.4, 9.2, absf(wz + 0.90))
		var river_z_e := lerpf(11.9, 12.2, clampf((wx - 48.0) / 38.0, 0.0, 1.0))
		var rdist_e := absf(wz - river_z_e)
		var river_carve_e := smoothstep(4.2, 9.6, rdist_e)
		var south_fade_e := smoothstep(28.0, 10.0, wz)
		var hill_roll := 0.86 + 0.18 * sin(wx * 0.085 - wz * 0.075) + 0.12 * cos(wz * 0.12 + 0.4)
		var lift_e := hill_e * (3.1 * south_fade_e + 1.35) * road_carve_e * river_carve_e * hill_roll
		base_h = maxf(base_h, base_h + lift_e)
		if rdist_e < 3.8:
			base_h = lerpf(base_h, -1.35, smoothstep(3.8, 2.0, rdist_e))
	return base_h

func _sample_sunmeadow_horizon_y(wx: float, wz: float) -> float:
	# Exact bilinear sample directly from the rendered HorizonTerrainRing vertex grid when outside TerrainMesh [-48..48, -42..38]!
	# Guarantees 0.000m ground precision so mirrored lamp posts, trees & bushes NEVER sink into rising hills!
	if not _sm_horizon_heights.is_empty() and (wx < -48.0 or wx > 48.0 or wz < -42.0 or wz > 38.0):
		var gx := clampf((wx - (-86.0)) / 2.0, 0.0, float(_sm_horizon_nx) - 0.001)
		var gz := clampf((wz - (-78.0)) / 2.0, 0.0, float(_sm_horizon_nz) - 0.001)
		var ix := int(floor(gx))
		var iz := int(floor(gz))
		var fx := gx - float(ix)
		var fz := gz - float(iz)
		var stride := _sm_horizon_nx + 1
		var h00 := _sm_horizon_heights[iz * stride + ix]
		var h10 := _sm_horizon_heights[iz * stride + (ix + 1)]
		var h01 := _sm_horizon_heights[(iz + 1) * stride + ix]
		var h11 := _sm_horizon_heights[(iz + 1) * stride + (ix + 1)]
		return lerpf(lerpf(h00, h10, fx), lerpf(h01, h11, fx), fz)
	return _sample_ground_y(clampf(wx, -48.0, 48.0), clampf(wz, -42.0, 38.0))

func _horizon_grid_normal(heights: PackedFloat32Array, nx: int, nz: int, ix: int, iz: int, step: float) -> Vector3:
	var xm := maxi(0, ix - 1)
	var xp := mini(nx, ix + 1)
	var zm := maxi(0, iz - 1)
	var zp := mini(nz, iz + 1)
	var hl := heights[iz * (nx + 1) + xm]
	var hr := heights[iz * (nx + 1) + xp]
	var hd := heights[zm * (nx + 1) + ix]
	var hu := heights[zp * (nx + 1) + ix]
	var dx := (hr - hl) / maxf(0.01, float(xp - xm) * step)
	var dz := (hu - hd) / maxf(0.01, float(zp - zm) * step)
	return Vector3(-dx, 1.0, -dz).normalized()

func _spawn_border_mirror_sprite(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, px_size: float = 0.0, world_h: float = 0.0, flip_h: bool = false, height_fn: Callable = Callable(), y_bias: float = -0.14) -> Sprite3D:
	# Lightweight visual-only exact landmark mirror for neighboring zones (ZERO colliders/AI/scripts — blazing fast on PC & mobile!)
	var tex := GameState.load_crisp_tex(tex_path)
	if tex == null:
		return null
	var h_fn: Callable = height_fn if height_fn.is_valid() else Callable(self, "_sample_ground_y")
	var gy := maxf(float(h_fn.call(pos_xz.x, pos_xz.y)), float(h_fn.call(pos_xz.x, pos_xz.y + 0.8)))
	var sp := Sprite3D.new()
	sp.name = node_name
	sp.texture = tex
	sp.centered = false
	if px_size > 0.0:
		sp.pixel_size = px_size
	else:
		sp.pixel_size = maxf(0.5, world_h) / maxf(1.0, float(tex.get_height()))
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.position = Vector3(pos_xz.x, gy + y_bias, pos_xz.y)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.45
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(0.98, 0.96, 0.91, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(sp)
	return sp

func _spawn_border_mirror_tall_grass_patch(parent: Node3D, node_name: String, center_xz: Vector2, half_ext: Vector2, count: int, height_fn: Callable, seed_v: int) -> void:
	# Lightweight visual-only tall-grass glade mirroring Route 2 & Route 3's lush wildflower meadows across the border!
	var tex_g := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass.png")
	var tex_gold := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass-gold.png")
	var tex_wf := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass-wildflower.png")
	if tex_g == null:
		return
	var holder := Node3D.new()
	holder.name = node_name
	parent.add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in range(count):
		var gx := center_xz.x + rng.randf_range(-half_ext.x, half_ext.x)
		var gz := center_xz.y + rng.randf_range(-half_ext.y, half_ext.y)
		var gy := float(height_fn.call(gx, gz))
		var r := rng.randf()
		var t: Texture2D = tex_g if r < 0.58 else (tex_gold if (r < 0.80 and tex_gold != null) else (tex_wf if tex_wf != null else tex_g))
		var sp := Sprite3D.new()
		sp.texture = t
		sp.centered = false
		sp.pixel_size = rng.randf_range(0.92, 1.25) / maxf(1.0, float(t.get_height()))
		sp.offset = Vector2(-float(t.get_width()) * 0.5, 0.0)
		sp.flip_h = (rng.randf() < 0.5)
		sp.position = Vector3(gx, gy - 0.03, gz)
		sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.alpha_scissor_threshold = 0.36
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sp.modulate = Color(0.95, 0.96, 0.90, 1.0)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(sp)

func _spawn_distant_horizon_woods(parent: Node3D, cfg: Dictionary) -> void:
	# Reusable visual-only distant woodland backdrop placed BEYOND the playable borders & trailheads
	# so every zone looks like natural continuous land stretching seamlessly into the next route!
	var inner_r: Rect2 = cfg.get("inner_rect", Rect2(-46.0, -46.0, 92.0, 92.0))
	var outer_r: Rect2 = cfg.get("outer_rect", Rect2(-74.0, -72.0, 148.0, 144.0))
	var clear_x: Array = cfg.get("clear_x_roads", [])
	var clear_z: Array = cfg.get("clear_z_roads", [])
	var excl_circles: Array = cfg.get("exclude_circles", [])
	var w_rz: float = float(cfg.get("west_river_z", -9999.0))
	var e_rz: float = float(cfg.get("east_river_z", -9999.0))
	var h_fn: Callable = cfg.get("height_fn", Callable(self, "_sample_ground_y"))

	var tex_birch := GameState.load_crisp_tex("res://assets/sprites/prop-tree-birch-25d.png")
	var tex_oak := GameState.load_crisp_tex("res://assets/sprites/prop-oak-25d.png")
	var tex_pine := GameState.load_crisp_tex("res://assets/sprites/prop-pine-25d.png")
	var tex_willow := GameState.load_crisp_tex("res://assets/sprites/prop-tree-willow-25d.png")
	var tex_grass := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass.png")
	var tex_fern := GameState.load_crisp_tex("res://assets/sprites/prop-wild-ferns.png")
	var tex_boulder := GameState.load_crisp_tex("res://assets/sprites/prop-boulder.png")
	if tex_birch == null:
		return

	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.get("seed", 55101))
	var placed: Array[Vector2] = []

	# 1. Lush Natural Distant Woodland Trees (dense rolling-hill woods visible beyond East, West, North & South borders!)
	# Pass A: Rich focused groves in the visible East & West beyond-border corridors so the next zone looks full & forested!
	# Pass B: Broad outer horizon fill across all 4 sides.
	for pass_i in range(2):
		var attempts := 420 if pass_i == 0 else 520
		var min_spacing := 3.7 if pass_i == 0 else 4.1
		for _attempt in range(attempts):
			var rx: float
			var rz: float
			if pass_i == 0:
				var pick_west := (rng.randf() < 0.5)
				rx = rng.randf_range(outer_r.position.x + 2.0, inner_r.position.x - 1.2) if pick_west else rng.randf_range(inner_r.end.x + 1.2, outer_r.end.x - 2.0)
				rz = rng.randf_range(inner_r.position.y - 6.0, inner_r.end.y + 6.0)
			else:
				rx = rng.randf_range(outer_r.position.x, outer_r.end.x)
				rz = rng.randf_range(outer_r.position.y, outer_r.end.y)
			if inner_r.has_point(Vector2(rx, rz)):
				continue
			# Keep continuing North/South & East/West dirt road corridors 100% open & scenic!
			# South-of-road trees get extra clearance (+2.4m) so their upper canopy never covers the dirt road!
			var blocked := false
			for cx_info in clear_x:
				var cv: Vector2 = cx_info
				if absf(rx - cv.x) < cv.y and (rz < inner_r.position.y or rz > inner_r.end.y):
					blocked = true; break
			if blocked:
				continue
			for cz_info in clear_z:
				var cv: Vector2 = cz_info
				var dz_s := rz - cv.x
				var cz_clear := (cv.y + 2.4) if dz_s > 0.0 else cv.y
				if absf(dz_s) < cz_clear and (rx < inner_r.position.x or rx > inner_r.end.x):
					blocked = true; break
			if blocked:
				continue
			for ec in excl_circles:
				var ev: Vector3 = ec
				if Vector2(rx - ev.x, rz - ev.y).length() < ev.z:
					blocked = true; break
			if blocked:
				continue
			# Keep distant continuing river channel clear!
			var near_river := false
			if rx < inner_r.position.x and w_rz > -9000.0:
				var rd := absf(rz - w_rz)
				if rd < 4.8:
					continue
				near_river = (rd < 7.8)
			elif rx > inner_r.end.x and e_rz > -9000.0:
				var rd := absf(rz - e_rz)
				if rd < 4.8:
					continue
				near_river = (rd < 7.8)

			var pos2 := Vector2(rx, rz)
			var too_close := false
			for prev in placed:
				if pos2.distance_to(prev) < min_spacing:
					too_close = true; break
			if too_close:
				continue
			placed.append(pos2)

			var roll := rng.randf()
			var ttex: Texture2D = tex_birch
			var wh := rng.randf_range(6.4, 7.6)
			if near_river and tex_willow != null and roll < 0.45:
				ttex = tex_willow; wh = rng.randf_range(7.0, 7.8)
			elif roll < 0.56:
				ttex = tex_birch; wh = rng.randf_range(6.4, 7.5)
			elif roll < 0.80 and tex_oak != null:
				ttex = tex_oak; wh = rng.randf_range(7.2, 8.2)
			elif tex_pine != null:
				ttex = tex_pine; wh = rng.randf_range(7.6, 8.8)

			var gy: float = maxf(float(h_fn.call(rx, rz)), float(h_fn.call(rx, rz + 0.9)))
			var sp := Sprite3D.new()
			sp.texture = ttex
			sp.centered = false
			sp.pixel_size = wh / maxf(1.0, float(ttex.get_height()))
			sp.offset = Vector2(-float(ttex.get_width()) * 0.5, 0.0)
			sp.flip_h = (rng.randf() < 0.5)
			sp.position = Vector3(rx, gy - 0.06, rz)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.alpha_scissor_threshold = 0.40
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			# Subtle deeper cool forest-shadow shade on distant outer woods so sunlit playable trees stand out unmistakably!
			var dim := rng.randf_range(0.78, 0.88)
			sp.modulate = Color(dim * 0.90, dim * 1.00, dim * 0.93, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(sp)

	# 2. Natural Distant Ground Scatter (Grass tufts, Ferns, Bushes & Mossy Rocks along the distant continuing hills & roads!)
	var tex_bush := GameState.load_crisp_tex("res://assets/sprites/prop-wild-berry-bush.png")
	for _gi in range(320):
		var rx := rng.randf_range(outer_r.position.x + 2.0, outer_r.end.x - 2.0)
		var rz := rng.randf_range(outer_r.position.y + 2.0, outer_r.end.y - 2.0)
		if inner_r.has_point(Vector2(rx, rz)):
			continue
		var on_road := false
		for cx_info in clear_x:
			var cv: Vector2 = cx_info
			if absf(rx - cv.x) < (cv.y - 1.2) and (rz < inner_r.position.y or rz > inner_r.end.y):
				on_road = true; break
		for cz_info in clear_z:
			var cv: Vector2 = cz_info
			if absf(rz - cv.x) < (cv.y - 1.2) and (rx < inner_r.position.x or rx > inner_r.end.x):
				on_road = true; break
		if on_road:
			continue
		if (rx < inner_r.position.x and w_rz > -9000.0 and absf(rz - w_rz) < 4.5) or (rx > inner_r.end.x and e_rz > -9000.0 and absf(rz - e_rz) < 4.5):
			continue
		var in_excl := false
		for ec in excl_circles:
			var ev: Vector3 = ec
			if Vector2(rx - ev.x, rz - ev.y).length() < ev.z * 0.85:
				in_excl = true; break
		if in_excl:
			continue
		var r2 := rng.randf()
		var dtex: Texture2D = tex_grass if (r2 < 0.42 and tex_grass != null) else (tex_fern if (r2 < 0.68 and tex_fern != null) else (tex_bush if (r2 < 0.85 and tex_bush != null) else tex_boulder))
		if dtex == null:
			continue
		var gy: float = maxf(float(h_fn.call(rx, rz)), float(h_fn.call(rx, rz + 0.5)))
		var dh := rng.randf_range(0.95, 1.48)
		var dsp := Sprite3D.new()
		dsp.texture = dtex
		dsp.centered = false
		dsp.pixel_size = dh / maxf(1.0, float(dtex.get_height()))
		dsp.offset = Vector2(-float(dtex.get_width()) * 0.5, 0.0)
		dsp.flip_h = (rng.randf() < 0.5)
		dsp.position = Vector3(rx, gy - 0.05, rz)
		dsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		dsp.shaded = true
		dsp.double_sided = true
		dsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		dsp.alpha_scissor_threshold = 0.38
		dsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		dsp.modulate = Color(0.92, 0.94, 0.86, 1.0)
		dsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(dsp)

func _spawn_sunmeadow_north_trailhead() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var sign_xz := Vector2(3.6, -33.2)
	var sign_tex := GameState.load_crisp_tex("res://assets/sprites/prop-signpost.png")
	if sign_tex != null:
		var gy := _sample_ground_y(sign_xz.x, sign_xz.y)
		var holder := Node3D.new()
		holder.name = "NorthTrailheadSignpost"
		holder.position = Vector3(sign_xz.x, gy, sign_xz.y)
		props_root.add_child(holder)

		var sp := Sprite3D.new()
		sp.texture = sign_tex
		sp.centered = false
		sp.pixel_size = 2.05 / maxf(1.0, float(sign_tex.get_height()))
		sp.offset = Vector2(-float(sign_tex.get_width()) * 0.5, 0.0)
		sp.position = Vector3(0.0, -0.05, 0.0)
		sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.alpha_scissor_threshold = 0.38
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(sp)

	# HYBRID OPTION 4: Grand Stone-and-Timber Village Gatehouse Archway + Natural Layered Mossy Stone Cliff Ridges!
	# Continuous terrain, continuing dirt road & lush distant woodland beyond the cliffs handled seamlessly by _build_sunmeadow_seamless_horizon()!
	var border_root := Node3D.new()
	border_root.name = "NorthCliffGateBorder"
	add_child(border_root)

	# Option B Tall High-Brow Carved-in-Rock North Archway flush with the high northern ridge at (-0.2, -38.4)!
	var gate_xz := Vector2(-0.2, -38.4)
	_spawn_zone_gatehouse_arch(props_root, "SunmeadowNorthGatehouse", gate_xz, 9.6)

	# Sweeping Multi-Tier Limestone Cliff Ridges connecting FLUSH into BOTH upper rock shoulders of the North Archway,
	# gently tapering at the far NW & NE ends into the rolling grassy hills & woodland passes!
	var cliff_specs: Array = [
		# Innermost cliff walls tucked 0.45m behind (z = -38.85) at x = -10.0 / +9.6 so upper rock faces lock seamlessly into the arch!
		[Vector2(-10.0, -38.85), 6.6, false, Color(1.00, 0.98, 0.94, 1.0)],
		[Vector2(-21.2, -38.3),  6.6, true,  Color(0.98, 0.96, 0.92, 1.0)],
		[Vector2(-32.2, -36.5),  6.2, false, Color(0.97, 0.95, 0.91, 1.0)],
		[Vector2(-41.8, -34.2),  5.2, true,  Color(0.96, 0.95, 0.90, 1.0)],
		[Vector2(9.6, -38.85),   6.6, true,  Color(1.00, 0.98, 0.94, 1.0)],
		[Vector2(20.8, -38.3),   6.6, false, Color(0.98, 0.96, 0.92, 1.0)],
		[Vector2(31.8, -36.5),   6.2, true,  Color(0.97, 0.95, 0.91, 1.0)],
		[Vector2(41.6, -34.2),   5.2, false, Color(0.96, 0.95, 0.90, 1.0)],
		# Upper terraced highland cliff tier tapering smoothly into the NW & NE rolling hills!
		[Vector2(-13.8, -43.8), 7.2, false, Color(0.92, 0.93, 0.89, 1.0)],
		[Vector2(-26.5, -43.4), 7.2, true,  Color(0.91, 0.92, 0.88, 1.0)],
		[Vector2(-38.6, -41.6), 6.4, false, Color(0.90, 0.92, 0.88, 1.0)],
		[Vector2(13.4, -43.8),  7.2, true,  Color(0.92, 0.93, 0.89, 1.0)],
		[Vector2(26.2, -43.4),  7.2, false, Color(0.91, 0.92, 0.88, 1.0)],
		[Vector2(38.4, -41.6),  6.4, true,  Color(0.90, 0.92, 0.88, 1.0)],
	]
	for ci in range(cliff_specs.size()):
		var cs: Array = cliff_specs[ci]
		_spawn_cliff_ridge_segment(border_root, "NorthCliffRidge_%02d" % ci, cs[0], float(cs[1]), bool(cs[2]), cs[3])

	# Register BOTH the Gatehouse Archway AND the Trailhead Signpost as clickable travel gates into Route 1!
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunmeadow_north_gate_arch",
		"label": "Pass Through North Gate -> Route 1: Whispering Timberland",
		"pos_xz": gate_xz,
		"walk_xz": Vector2(-0.2, -36.2),
		"ring_xz": gate_xz,
		"click_radius": 3.4,
		"target_zone": "route1_timberland",
		"spawn_pos": Vector3(0.0, 0.0, 38.6),
		"facing": "north",
	})
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunmeadow_north_gate",
		"label": "Travel North -> Route 1: Whispering Timberland",
		"pos_xz": sign_xz,
		"walk_xz": Vector2(1.8, -33.8),
		"ring_xz": sign_xz,
		"click_radius": 2.0,
		"target_zone": "route1_timberland",
		"spawn_pos": Vector3(0.0, 0.0, 38.6),
		"facing": "north",
	})

func _spawn_sunmeadow_east_west_trailheads() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. Build Sunmeadow's continuous extended terrain ring, extended river & lush distant woodland on ALL 4 sides!
	_build_sunmeadow_seamless_horizon()

	var border_root := Node3D.new()
	border_root.name = "EastWestCliffGateBorders"
	add_child(border_root)

	# 2. OPTION 1: Open Rolling Hills & Natural Woodland Pass on West (leaving Route 2's mirrored lamp, birches & willow 100% unobstructed!)
	var west_pass_xz := Vector2(-46.0, -0.75)
	var sm_west_pass_excl: Array = [
		Vector3(-52.0, -0.75, 16.5),
	]
	_spawn_woodland_pass_border(props_root, "SunmeadowWestWoodlandPass", west_pass_xz, true, 33.5, 34.0, 4.6, 17.0, Callable(self, "_sample_sunmeadow_horizon_y"), sm_west_pass_excl)
	var sign_tex := GameState.load_crisp_tex("res://assets/sprites/prop-signpost.png")
	if sign_tex != null:
		var wsign_xz := Vector2(-41.2, -3.6)
		var wh := Node3D.new()
		wh.name = "WestTrailheadSignpost"
		wh.position = Vector3(wsign_xz.x, _sample_ground_y(wsign_xz.x, wsign_xz.y), wsign_xz.y)
		props_root.add_child(wh)
		var wsp := Sprite3D.new()
		wsp.texture = sign_tex
		wsp.centered = false
		wsp.pixel_size = 2.0 / maxf(1.0, float(sign_tex.get_height()))
		wsp.offset = Vector2(-float(sign_tex.get_width()) * 0.5, 0.0)
		wsp.flip_h = true
		wsp.position = Vector3(0.0, -0.05, 0.0)
		wsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		wsp.shaded = true
		wsp.double_sided = true
		wsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		wsp.alpha_scissor_threshold = 0.38
		wsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		wsp.modulate = Color(1.0, 0.96, 0.89, 1.0)
		wsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		wh.add_child(wsp)

		var esign_xz := Vector2(41.4, -3.7)
		var eh := Node3D.new()
		eh.name = "EastTrailheadSignpost"
		eh.position = Vector3(esign_xz.x, _sample_ground_y(esign_xz.x, esign_xz.y), esign_xz.y)
		props_root.add_child(eh)
		var esp := Sprite3D.new()
		esp.texture = sign_tex
		esp.centered = false
		esp.pixel_size = 2.0 / maxf(1.0, float(sign_tex.get_height()))
		esp.offset = Vector2(-float(sign_tex.get_width()) * 0.5, 0.0)
		esp.position = Vector3(0.0, -0.05, 0.0)
		esp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		esp.shaded = true
		esp.double_sided = true
		esp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		esp.alpha_scissor_threshold = 0.38
		esp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		esp.modulate = Color(1.0, 0.96, 0.89, 1.0)
		esp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		eh.add_child(esp)

	# 3. Open Rolling Hills & Natural Woodland Pass on East (leaving x=+46..+64, z=-14..+12 open for Route 3's exact mirror!)
	var east_pass_xz := Vector2(46.2, -0.90)
	var sm_east_pass_excl: Array = [
		Vector3(54.0, -0.90, 13.5),
	]
	_spawn_woodland_pass_border(props_root, "SunmeadowEastWoodlandPass", east_pass_xz, false, 33.5, 36.0, 4.6, 12.0, Callable(self, "_sample_sunmeadow_horizon_y"), sm_east_pass_excl)

	# 4. Continue the horizontal mossy rock cliff cleanly along the unwalkable SE southern edge (leaving central-south open for the future South Route!)
	_spawn_cliff_ridge_segment(border_root, "SunmeadowSECliff_00", Vector2(39.4, 38.6), 5.8, false, Color(0.96, 0.94, 0.88, 1.0))
	_spawn_cliff_ridge_segment(border_root, "SunmeadowSECliff_01", Vector2(28.4, 39.4), 5.6, true,  Color(0.95, 0.93, 0.87, 1.0))
	_spawn_cliff_ridge_segment(border_root, "SunmeadowSECliff_02", Vector2(17.6, 39.8), 5.5, false, Color(0.95, 0.93, 0.87, 1.0))

	# Warm HD wrought-iron street lamps lighting the southern bridge crossroads & south farmland road at Dusk/Night!
	_spawn_hd_trail_lantern(props_root, "SouthLamp_SWBridge",    Vector2(-10.4, 21.3), false)
	_spawn_hd_trail_lantern(props_root, "SouthLamp_CrossroadsE", Vector2(3.3, 22.8),   true)
	_spawn_hd_trail_lantern(props_root, "SouthLamp_RoadWest",    Vector2(-3.3, 32.5),  false)
	_spawn_hd_trail_lantern(props_root, "SouthLamp_RoadEast",    Vector2(3.6, 33.8),   true)

	# 5. Register clickable West & East Woodland Trailheads + Signposts (in addition to seamless walk-through auto-loading!)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunmeadow_west_gate_arch",
		"label": "Follow West Trail -> Route 2: Willowmist Riverway",
		"pos_xz": west_pass_xz,
		"walk_xz": Vector2(-44.8, -0.75),
		"ring_xz": west_pass_xz,
		"click_radius": 4.2,
		"target_zone": "route2_willowmist_riverway",
		"spawn_pos": Vector3(37.6, 0.0, 1.8),
		"facing": "west",
	})
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunmeadow_west_gate_sign",
		"label": "Travel West -> Route 2: Willowmist Riverway",
		"pos_xz": Vector2(-41.2, -3.6),
		"walk_xz": Vector2(-41.2, -1.2),
		"ring_xz": Vector2(-41.2, -3.6),
		"click_radius": 2.0,
		"target_zone": "route2_willowmist_riverway",
		"spawn_pos": Vector3(37.6, 0.0, 1.8),
		"facing": "west",
	})
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunmeadow_east_gate_arch",
		"label": "Follow East Trail -> Route 3: Amberleaf Foothills",
		"pos_xz": east_pass_xz,
		"walk_xz": Vector2(45.0, -0.90),
		"ring_xz": east_pass_xz,
		"click_radius": 4.2,
		"target_zone": "route3_amberleaf_foothills",
		"spawn_pos": Vector3(-37.6, 0.0, 1.8),
		"facing": "east",
	})
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunmeadow_east_gate_sign",
		"label": "Travel East -> Route 3: Amberleaf Foothills",
		"pos_xz": Vector2(41.4, -3.7),
		"walk_xz": Vector2(41.4, -1.3),
		"ring_xz": Vector2(41.4, -3.7),
		"click_radius": 2.0,
		"target_zone": "route3_amberleaf_foothills",
		"spawn_pos": Vector3(-37.6, 0.0, 1.8),
		"facing": "east",
	})

func _ready() -> void:
	GameState.current_zone_id = _get_zone_id()
	_zone_transitioning = false
	_zone_gate_grace = 1.25

	# Build procedural terrain / water / landmarks first for surrounding route scenes!
	_build_zone_geometry()
	_tighten_all_building_colliders()

	# Spawn HUD
	hud = HudScript.new()
	add_child(hud)
	hud.set_location_name(_get_zone_title())

	# Spawn Player at EXACT saved world coordinates (or zone default spawn for brand-new saves)
	player = PlayerScript.new()
	player.is_interior_mode = false
	var start_pos := GameState.return_world_pos
	if not GameState.has_saved_world_pos and start_pos.length() < 0.01:
		start_pos = _get_default_spawn_pos()
	var ground_y := _sample_ground_y(start_pos.x, start_pos.z)
	# Preserve elevated Y when saved on top of a bridge or wooden pier so you NEVER drop underneath it!
	var spawn_y := maxf(start_pos.y, ground_y + 0.08) if GameState.has_saved_world_pos else (ground_y + 0.15)
	player.position = Vector3(start_pos.x, spawn_y, start_pos.z)
	add_child(player)
	GameState.register_active_player(player, false)

	# Build Road-Aware A* Pathfinder over trails, plazas, obstacles, bridges/piers!
	pathfinder = PathfinderScript.new()
	_build_zone_pathfinder()
	player.pathfinder = pathfinder

	# Apply requested zone-transition facing OR restore exact saved facing yaw on login!
	var req_face := GameState.pending_spawn_facing
	GameState.pending_spawn_facing = ""
	if req_face == "north":
		player.face_toward_xz(Vector2(start_pos.x, start_pos.z - 4.0))
	elif req_face == "south":
		player.face_toward_xz(Vector2(start_pos.x, start_pos.z + 4.0))
	elif req_face == "east":
		player.face_toward_xz(Vector2(start_pos.x + 4.0, start_pos.z))
	elif req_face == "west":
		player.face_toward_xz(Vector2(start_pos.x - 4.0, start_pos.z))
	elif player.has_method("set_facing_yaw_direct"):
		player.set_facing_yaw_direct(GameState.saved_facing_yaw)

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
	hud.set_local_player_ref(player)
	hud.modal_state_changed.connect(func(is_open: bool):
		player.input_locked = is_open
		if not is_open:
			_talking_npc_id = ""
	)
	hud.time_cycle_requested.connect(_cycle_time_of_day)
	hud.weather_cycle_requested.connect(_cycle_weather)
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
	player.interactable_clicked.connect(_on_interactable_clicked)
	player.water_clicked.connect(_on_plain_water_clicked)
	player.wild_grass_step.connect(_on_wild_grass_encounter)
	player.footstep_planted.connect(_on_player_footstep_planted)
	player.fishing_cancelled.connect(func():
		if _player_fish_active:
			hud.stop_fishing()
	)
	player.chopping_cancelled.connect(func():
		if not _active_chop_tree_id.is_empty():
			_stop_woodcutting()
	)
	player.harvesting_cancelled.connect(func():
		if not _active_harvest_node_id.is_empty():
			_stop_harvesting()
	)
	player.mining_cancelled.connect(func():
		if not _active_mining_spot_id.is_empty():
			_stop_mining()
	)
	player.cooking_cancelled.connect(func():
		if _cook_active:
			_stop_cooking()
		if _stoke_active:
			_stop_stoking()
		if _mill_active:
			_stop_windmill_milling()
	)
	if hud.has_signal("cooking_dock_stop_requested"):
		hud.cooking_dock_stop_requested.connect(func():
			if _mill_active:
				_stop_windmill_milling()
		)
	hud.fishing_state_changed.connect(_on_hud_fishing_state_changed)
	hud.fishing_catch_visual.connect(_on_hud_fishing_catch_visual)
	hud.light_fire_requested.connect(_on_light_fire_requested)
	hud.stoke_fire_requested.connect(_on_stoke_fire_requested)
	hud.stoke_batch_requested.connect(_on_stoke_batch_requested)
	hud.cook_batch_requested.connect(_on_cook_batch_requested)
	hud.place_trap_requested.connect(_on_place_trap_requested)
	hud.hunting_shot_released.connect(_on_hunting_shot_released)
	hud.hunting_aim_cancelled.connect(_on_hunting_aim_cancelled)
	hud.hunting_loot_take_one_requested.connect(_on_take_one_hunting_loot)
	hud.hunting_loot_take_all_requested.connect(_on_collect_hunting_loot_bag)
	if not GameState.state_changed.is_connected(_on_world_state_changed):
		GameState.state_changed.connect(_on_world_state_changed)

	# Build player fishing rig & populate zone-specific NPCs, nodes, foliage & wildlife!
	_build_player_fishing_rig()
	_populate_zone_content()
	_register_existing_hollow_logs()
	_spawn_rare_world_book()
	_sync_ground_book_drops()
	_sync_zone_hunting_traps()
	_init_world_life_atmosphere()
	hud.init_minimap(self, pathfinder, _get_minimap_config())
	_apply_time_of_day()
	_init_weather_fx()
	_bgm_zone = _get_zone_bgm()
	AudioManager.play_music(_bgm_zone)

	if _is_sunmeadow_village():
		if not bool(GameState.flags.get("seen_prologue_cutscene", false)):
			player.face_toward_xz(Vector2(0.0, 4.0))
			call_deferred("_trigger_opening_prologue")
		elif not GameState.starter_chosen and not bool(GameState.flags.get("seen_welcome_toast", false)):
			GameState.flags["seen_welcome_toast"] = true
			hud.show_toast("A crash echoed from the NW Warden's Guildhall — hurry up the path to check on Guildmaster Aldric!")

func _trigger_opening_prologue() -> void:
	hud.play_cutscene("prologue_fracture", func():
		GameState.flags["seen_prologue_cutscene"] = true
		_bgm_zone = "rift_omen"
		AudioManager.set_overworld_music_memory("rift_omen")
		AudioManager.play_music("rift_omen", 0.0)
		GameState.save_game()
		hud.show_toast("A crash echoed from the NW Warden's Guildhall! Hurry up the northwest path to check on Guildmaster Aldric.")
	)

func _upgrade_river_water_texture() -> void:
	var river := get_node_or_null("RiverWater") as MeshInstance3D
	if river == null:
		return
	var smat := river.material_override as ShaderMaterial
	if smat == null:
		return
	var tex := GameState.load_tex("res://assets/textures/tex-water-storybook.jpg")
	if tex != null:
		smat.set_shader_parameter("tex_water", tex)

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

	# Remove Haystack3 (-13.4, 24.3) that sat awkwardly right in the barn walkway & blocked Barley the Farm Dog!
	var blk_hay := farms.get_node_or_null("Haystack3") as Node3D
	if blk_hay != null:
		blk_hay.visible = false
		if blk_hay.get_parent() != null:
			blk_hay.get_parent().remove_child(blk_hay)
		blk_hay.queue_free()

	# Normalize HD ChickenCoop sprite to exact original world height (~3.15m) with crisp mipmaps & clean grounding!
	var coop_sp := farms.get_node_or_null("ChickenCoop/Sprite") as Sprite3D
	if coop_sp != null:
		var ctex := GameState.load_crisp_tex("res://assets/sprites/prop-chicken-coop-25d.png")
		if ctex != null:
			coop_sp.texture = ctex
		if coop_sp.texture != null:
			var cw := float(coop_sp.texture.get_width())
			var ch := float(coop_sp.texture.get_height())
			coop_sp.pixel_size = 3.15 / maxf(ch, 1.0)
			coop_sp.offset = Vector2(-cw * 0.5, 0.0)
			coop_sp.position.y = -0.08
			coop_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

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

	# Spawn 2 additional real living hens (Hen4 warm auburn-brown, Hen5 bright white) replacing the old static coop chickens!
	var hen_tpl := farms.get_node_or_null("Hen0") as Node3D
	if hen_tpl != null:
		var extra_hens: Array[Dictionary] = [
			{"name": "Hen4", "pos": Vector3(-10.8, 0.0, 27.6), "tint": Color(0.95, 0.72, 0.54, 1.0), "flip": false},
			{"name": "Hen5", "pos": Vector3(-6.3, 0.0, 27.4), "tint": Color(1.04, 1.03, 1.00, 1.0), "flip": true},
		]
		for eh in extra_hens:
			var ename: String = String(eh["name"])
			if farms.get_node_or_null(ename) == null:
				var nh := hen_tpl.duplicate() as Node3D
				nh.name = ename
				nh.position = eh["pos"]
				var nsp := nh.get_node_or_null("Sprite") as Sprite3D
				if nsp != null:
					nsp.modulate = eh["tint"]
					nsp.flip_h = bool(eh["flip"])
				farms.add_child(nh)

	# 6 Lively Farm Chickens stepping with real 4-frame legs & pecking inside the coop yard (never overlapping!)
	for i in range(6):
		var hn := farms.get_node_or_null("Hen%d" % i) as Node3D
		if hn:
			var hsp := hn.get_node_or_null("Sprite") as Sprite3D
			if hsp != null and _tex_hen_walk != null:
				_set_animal_walk_frame(hsp, _tex_hen_walk, 0, 0.66)
				hsp.position.y = -0.04
			_farm_animals.append({
				"kind": "chicken", "node": hn, "sprite": hsp,
				"bounds": Rect2(-11.8, 25.8, 6.0, 5.8), "target": Vector2(hn.position.x, hn.position.z),
				"state": "peck" if i % 2 == 0 else "idle", "timer": 1.1 + float(i) * 0.75,
				"speed": 1.15, "base_h": 0.64, "walk_h": 0.66, "peck_h": 0.62, "walk_phase": 0.0, "sep_r": 0.90, "phase": float(i) * 1.4,
			})

var _occluder_sprite_ids: Dictionary = {}

func _register_occluder(node: Node3D, sp: Sprite3D, half_w: float, depth_z: float, min_behind: float = 2.20, fade_amt: float = 0.58, is_core: bool = true) -> void:
	if node == null or sp == null or not is_instance_valid(node) or not is_instance_valid(sp):
		return
	var sid := sp.get_instance_id()
	if _occluder_sprite_ids.has(sid):
		return
	_occluder_sprite_ids[sid] = true
	_occluders.append({
		"node": node, "sprite": sp,
		"half_w": half_w, "depth_z": depth_z,
		"min_behind": min_behind, "fade_amt": fade_amt,
		"is_core": is_core,
		"cur_tr": 0.0,
	})

func _register_all_tall_props_as_occluders() -> void:
	# Core occluders (Houses/Buildings/Cabins & Outer Boundary Hillsides/Cliffs) ALWAYS fade by default.
	# Non-core tall props (Trees, Camp Tents, Tall Rocks/Props) ONLY fade when Settings -> "See-Through Objects: All Props & Trees" is ON!
	for container_name: String in ["Buildings", "Farmlands", "VillageProps", "PerimeterCliffRidges", "WildernessBorders", "BorderCliffs"]:
		var root_c := get_node_or_null(container_name)
		if root_c == null:
			continue
		for child in root_c.get_children():
			if not (child is Node3D):
				continue
			var cn := str(child.name).to_lower()
			var is_bldg: bool = (container_name == "Buildings") or (cn in ["carpentertimbershed", "chickencoop", "r2garrickcabin", "r2northwoodlandshack", "r2southwoodlandshack"])
			var is_cliff: bool = (container_name == "PerimeterCliffRidges") or ("cliff" in cn) or ("gatehouse" in cn)
			var is_core_occ: bool = is_bldg or is_cliff
			if not is_core_occ and ("flower" in cn or "grass" in cn or "sign" in cn or "lamp" in cn or "fence" in cn or "bench" in cn or "stump" in cn or "mushroom" in cn or "herb" in cn or "berry" in cn):
				continue
			var sp := child.get_node_or_null("Sprite") as Sprite3D
			if sp == null:
				for sub in child.get_children():
					if sub is Sprite3D and (sub as Sprite3D).texture != null:
						sp = sub as Sprite3D
						break
			if sp == null or sp.texture == null:
				continue
			var w_world := float(sp.texture.get_width()) * sp.pixel_size * absf(sp.scale.x)
			var h_world := float(sp.texture.get_height()) * sp.pixel_size * absf(sp.scale.y)
			if not is_core_occ and h_world < 2.25:
				continue
			var hw := w_world * (0.62 if is_cliff else (0.44 if is_bldg else 0.36))
			var dz := h_world * (1.48 if is_cliff else (0.85 if is_bldg else 0.78))
			var mb := 0.35 if is_cliff else (2.05 if is_bldg else 0.65)
			var fa := 0.78 if is_cliff else 0.58
			_register_occluder(child as Node3D, sp, hw, dz, mb, fa, is_core_occ)

func _cache_occluders_and_lamps() -> void:
	# Client-side see-through fade ONLY when local player walks behind Houses/Buildings or Outer Boundary Cliffs/Hillsides!
	var b_root := get_node_or_null("Buildings")
	if b_root:
		for child in b_root.get_children():
			var sp := child.get_node_or_null("Sprite") as Sprite3D
			if sp and sp.texture:
				var w_world := float(sp.texture.get_width()) * sp.pixel_size
				var h_world := float(sp.texture.get_height()) * sp.pixel_size
				_register_occluder(child as Node3D, sp, w_world * 0.46, h_world * 0.88, 0.75, 0.58)
	var farms := get_node_or_null("Farmlands")
	if farms:
		for fname in ["CarpenterTimberShed", "ChickenCoop"]:
			var fn := farms.get_node_or_null(fname)
			if fn:
				var sp := fn.get_node_or_null("Sprite") as Sprite3D
				if sp and sp.texture:
					var w_world := float(sp.texture.get_width()) * sp.pixel_size
					var h_world := float(sp.texture.get_height()) * sp.pixel_size
					_register_occluder(fn as Node3D, sp, w_world * 0.42, h_world * 0.78, 1.80, 0.58)
	var props := get_node_or_null("VillageProps")
	if props:
		for child in props.get_children():
			var cname := child.name
			if cname in ["R2NorthWoodlandShack", "R2SouthWoodlandShack", "R2GarrickCabin"]:
				var sp := child.get_node_or_null("Sprite") as Sprite3D
				if sp and sp.texture:
					var w_world := float(sp.texture.get_width()) * sp.pixel_size
					var h_world := float(sp.texture.get_height()) * sp.pixel_size
					_register_occluder(child as Node3D, sp, w_world * 0.44, h_world * 0.85, 1.95, 0.58)
	call_deferred("_register_all_tall_props_as_occluders")

	# Cache all 10 Market Square streetlamp lights & upgrade to HD lantern sprite + soft radial centered candle glow!
	var plaza := get_node_or_null("MarketSquare")
	var play_cam := get_node_or_null("GameplayCamera") as Camera3D
	var hd_lamp_tex := GameState.load_crisp_tex("res://assets/sprites/prop-lamp-25d.png")
	if plaza:
		for i in range(10):
			var lnode := plaza.get_node_or_null("Lamp%d" % i)
			if lnode:
				var lsp := lnode.get_node_or_null("Sprite") as Sprite3D
				if lsp != null and hd_lamp_tex != null:
					lsp.texture = hd_lamp_tex
					lsp.centered = false
					lsp.pixel_size = 3.0 / maxf(1.0, float(hd_lamp_tex.get_height()))
					lsp.offset = Vector2(-float(hd_lamp_tex.get_width()) * 0.5, 0.0)
					# Face every Market Square lamp arm INWARD toward the plaza road!
					lsp.flip_h = (lnode.position.x > 0.0)
					lsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				var old_halo := lnode.get_node_or_null("LampFlameHalo") as MeshInstance3D
				if old_halo != null:
					old_halo.visible = false
				var flip_sign := -1.0 if (lsp != null and lsp.flip_h) else 1.0
				var candle_pos := Vector3(0.327 * flip_sign, 2.15, 0.14)
				var soft_halo := _create_soft_lantern_glow_sprite(lnode, candle_pos, 0.92)
				soft_halo.visible = false
				var lt := lnode.get_node_or_null("LampGlowLight") as OmniLight3D
				if lt != null:
					lt.position = candle_pos + Vector3(0.0, 0.05, 0.45)
				_street_lamps.append({
					"light": lt,
					"halo": soft_halo,
					"dusk_e": 1.65,
					"night_e": 3.10,
					"phase": float(i) * 1.17,
				})

	# Normalize all 4 Market Square benches to crisp HD resolution at exact original world dimensions!
	if plaza:
		var bench_specs: Dictionary = {
			"BenchSouth": {"tex": "res://assets/sprites/prop-bench-north.png", "h": 1.85},
			"BenchWest":  {"tex": "res://assets/sprites/prop-bench-east.png",  "h": 2.00},
			"BenchEast":  {"tex": "res://assets/sprites/prop-bench-east.png",  "h": 2.00},
		}
		for bname in bench_specs.keys():
			var bnode := plaza.get_node_or_null(str(bname)) as Node3D
			if bnode == null:
				continue
			var bsp := bnode.get_node_or_null("Sprite") as Sprite3D
			var bspec: Dictionary = bench_specs[bname]
			var btex := GameState.load_crisp_tex(str(bspec["tex"]))
			if bsp != null and btex != null:
				bsp.texture = btex
				bsp.centered = false
				bsp.pixel_size = float(bspec["h"]) / maxf(1.0, float(btex.get_height()))
				bsp.offset = Vector2(-float(btex.get_width()) * 0.5, 0.0)
				bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# Hide stone end piers on village bridges so wooden bridge decks descend cleanly straight into the ground,
	# AND guarantee full-length solid Layer-2 side railing colliders extending past both ends so players never clip off!
	var bridges_root := get_node_or_null("Bridges") as Node3D
	if bridges_root != null:
		for bchild in bridges_root.get_children():
			for part in bchild.get_children():
				if part is MeshInstance3D:
					var mi := part as MeshInstance3D
					if mi.name == "StonePier" or (mi.mesh is CylinderMesh and absf(mi.position.x) > 4.0):
						mi.visible = false
			if bchild is Node3D and bchild.get_node_or_null("BridgeRailWall_N") == null:
				for side_i: int in range(2):
					var rz_w: float = -1.92 if side_i == 0 else 1.92
					var r_sb := StaticBody3D.new()
					r_sb.name = "BridgeRailWall_%s" % ("N" if side_i == 0 else "S")
					r_sb.collision_layer = 2
					r_sb.collision_mask = 0
					var r_cs := CollisionShape3D.new()
					var r_box := BoxShape3D.new()
					r_box.size = Vector3(11.6, 2.8, 0.44)
					r_cs.shape = r_box
					r_cs.position = Vector3(0.0, 1.10, rz_w)
					r_sb.add_child(r_cs)
					bchild.add_child(r_sb)

	# Depth-split BenchSouth (seat plank behind occupant, wooden backrest cleanly in front of occupant!)
	_setup_south_bench_depth_split()

	# Attach animated Dusk/Night lanterns to every exterior hanging lantern on village buildings & market stalls!
	_attach_exterior_house_lanterns(play_cam)
	# Attach cozy warm Dusk/Night interior window glows across every cottage & hall in Sunmeadow Village!
	_attach_exterior_window_glows(play_cam)
	# Attach cozy nighttime chimney smoke rising gently from every village house chimney!
	_attach_chimney_smoke()

func _setup_south_bench_depth_split() -> void:
	var bench_s := get_node_or_null("MarketSquare/BenchSouth") as Node3D
	if bench_s == null:
		return
	var base_sp := bench_s.get_node_or_null("Sprite") as Sprite3D
	if base_sp == null or base_sp.texture == null:
		return
	if bench_s.get_node_or_null("BenchBackrestOverlay") != null:
		return
	# Shift full bench sprite (with top seat plank) strictly backward along the orthographic camera ray,
	# and place a pixel-locked backrest-only overlay strictly forward along the same ray -> ZERO screen shift,
	# while EJ & Wildkin sit squarely ON the seat plank with their backs pressed flush against the backrest!
	var cam_ray := (PlayerScript.ORTHO_CAM_OFFSET - Vector3(0.0, 0.95, -0.4)).normalized()
	var orig_pos := base_sp.position
	base_sp.position = orig_pos - cam_ray * 0.55

	var overlay := Sprite3D.new()
	overlay.name = "BenchBackrestOverlay"
	overlay.texture = base_sp.texture
	overlay.pixel_size = base_sp.pixel_size
	overlay.centered = base_sp.centered
	overlay.offset = base_sp.offset
	overlay.flip_h = base_sp.flip_h
	overlay.rotation = base_sp.rotation
	overlay.shaded = base_sp.shaded
	overlay.alpha_cut = base_sp.alpha_cut
	overlay.alpha_scissor_threshold = base_sp.alpha_scissor_threshold
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overlay.region_enabled = true
	# Top ~17.5% of prop-bench-north.png is the seat plank & far armrests; lower ~82.5% is the wooden backrest & legs!
	var b_tw := float(base_sp.texture.get_width())
	var b_th := float(base_sp.texture.get_height())
	var split_y: float = roundf(b_th * 0.175)
	overlay.region_rect = Rect2(0.0, split_y, b_tw, b_th - split_y)
	overlay.position = orig_pos + cam_ray * 0.55
	bench_s.add_child(overlay)

func _attach_exterior_house_lanterns(play_cam: Camera3D) -> void:
	var cam_ray := (PlayerScript.ORTHO_CAM_OFFSET - Vector3(0.0, 0.95, -0.4)).normalized()
	# Exact pixel-measured hanging lanterns on every village building & market stall sprite!
	var lantern_defs: Array[Dictionary] = [
		{"node_path": "Buildings/PipCottage",      "px": Vector2(85.5, 178.5),  "fire_s": 1.18, "halo_r": 0.14, "range": 8.6, "dusk_e": 1.65, "night_e": 3.10},
		{"node_path": "Buildings/SanctuaryLodge",  "px": Vector2(104.5, 210.0), "fire_s": 1.24, "halo_r": 0.15, "range": 9.0, "dusk_e": 1.65, "night_e": 3.10},
		{"node_path": "Buildings/OutfitterShop",   "px": Vector2(178.0, 173.0), "fire_s": 1.08, "halo_r": 0.13, "range": 8.4, "dusk_e": 1.65, "night_e": 3.05},
		{"node_path": "MarketSquare/StallBlueNW",  "px": Vector2(21.5, 79.0),   "fire_s": 0.72, "halo_r": 0.08, "range": 4.6, "dusk_e": 0.80, "night_e": 1.50},
		{"node_path": "MarketSquare/StallBlueNW",  "px": Vector2(55.5, 103.5),  "fire_s": 0.76, "halo_r": 0.09, "range": 5.0, "dusk_e": 0.90, "night_e": 1.65},
	]
	var idx := 0
	for ldef in lantern_defs:
		var holder := get_node_or_null(str(ldef["node_path"])) as Node3D
		if holder == null:
			continue
		var sp := holder.get_node_or_null("Sprite") as Sprite3D
		if sp == null or sp.texture == null:
			continue
		var tw := float(sp.texture.get_width())
		var th := float(sp.texture.get_height())
		var hd_scale := 2.0 if th > 360.0 else 1.0
		var px_pt: Vector2 = (ldef["px"] as Vector2) * hd_scale
		var x_px := (tw - px_pt.x) if sp.flip_h else px_pt.x
		var y_px := th - px_pt.y
		var local_on_sprite := Vector3((sp.offset.x + x_px) * sp.pixel_size, (sp.offset.y + y_px) * sp.pixel_size, 0.0)
		var world_on_sprite := sp.to_global(local_on_sprite)

		# Place animated StorybookFire lantern flame + soft warm halo strictly along camera ray in front of the wall sprite!
		var fx_world := world_on_sprite + cam_ray * 0.34
		var fx_local := holder.to_local(fx_world)

		var halo := MeshInstance3D.new()
		halo.name = "WallLanternHalo_%d" % idx
		var sm := SphereMesh.new()
		var hr := float(ldef["halo_r"])
		sm.radius = hr
		sm.height = hr * 2.0
		sm.radial_segments = 10
		sm.rings = 6
		halo.mesh = sm
		var hmat := StandardMaterial3D.new()
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hmat.albedo_color = Color(1.0, 0.82, 0.36, 0.42)
		halo.material_override = hmat
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position = fx_local
		halo.visible = false
		holder.add_child(halo)

		# Warm flickering OmniLight3D just out from the doorway wall so the lantern casts cozy golden light over the porch & player!
		var lt := OmniLight3D.new()
		lt.name = "WallLanternLight_%d" % idx
		lt.light_color = Color(1.0, 0.76, 0.36)
		lt.light_energy = 0.0
		lt.omni_range = float(ldef["range"])
		lt.omni_attenuation = 1.2
		lt.position = holder.to_local(world_on_sprite + Vector3(0.0, 0.28, 1.05))
		holder.add_child(lt)

		_street_lamps.append({
			"light": lt,
			"halo": halo,
			"dusk_e": float(ldef["dusk_e"]),
			"night_e": float(ldef["night_e"]),
			"phase": 12.4 + float(idx) * 1.43,
		})
		idx += 1

func _make_window_glow_tex() -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) + 0.5) / float(sz) * 2.0 - 1.0
			var ny := (float(y) + 0.5) / float(sz) * 2.0 - 1.0
			# Rounded window-pane superellipse falloff -> bright warm window core + soft golden exterior halo!
			var r_box := pow(absf(nx), 2.8) + pow(absf(ny), 2.8)
			var r := pow(r_box, 1.0 / 2.8)
			var core := pow(clampf(1.0 - r * 1.15, 0.0, 1.0), 1.6)
			var halo := pow(clampf(1.0 - r, 0.0, 1.0), 2.4) * 0.55
			var a := clampf(core * 0.92 + halo, 0.0, 1.0)
			var col := Color(1.0, 0.72 + core * 0.24, 0.24 + core * 0.44, a)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _attach_exterior_window_glows(play_cam: Camera3D) -> void:
	var cam_ray := (PlayerScript.ORTHO_CAM_OFFSET - Vector3(0.0, 0.95, -0.4)).normalized()
	var glow_tex := _make_window_glow_tex()
	# Pixel-measured window rectangles (center_x, center_y, width, height) for all 10 Sunmeadow buildings!
	var bldg_windows: Dictionary = {
		"Buildings/WildboundGuildhall": {
			"wins": [
				Rect2(68, 150, 18, 28), Rect2(124, 165, 20, 26), Rect2(184, 163, 20, 28), Rect2(229, 143, 18, 28),
				Rect2(124, 229, 20, 26), Rect2(170, 232, 14, 24), Rect2(234, 206, 14, 24),
			],
			"spill_px": Vector2(176, 198), "spill_e": 1.65,
		},
		"Buildings/SanctuaryLodge": {
			"wins": [
				Rect2(82, 117, 22, 32), Rect2(212, 130, 20, 30), Rect2(42, 200, 18, 28),
				Rect2(130, 222, 24, 32), Rect2(184, 214, 20, 32), Rect2(228, 198, 20, 30),
			],
			"spill_px": Vector2(184, 214), "spill_e": 1.45,
		},
		"Buildings/OutfitterShop": {
			"wins": [Rect2(157, 179, 22, 36)],
			"spill_px": Vector2(157, 179), "spill_e": 0.90,
		},
		"Buildings/TaliaBakery": {
			"wins": [Rect2(43, 141, 24, 32), Rect2(147, 163, 26, 34)],
			"spill_px": Vector2(115, 162), "spill_e": 1.65,
		},
		"Buildings/YourHomeCottage": {
			"wins": [Rect2(104, 176, 32, 32), Rect2(193, 171, 30, 34)],
			"spill_px": Vector2(128, 176), "spill_e": 1.55,
		},
		"Buildings/RowanCottage": {
			"wins": [Rect2(214, 165, 28, 34)],
			"spill_px": Vector2(214, 168), "spill_e": 1.45,
		},
		"Buildings/KaelCottage": {
			"wins": [Rect2(104, 176, 32, 32), Rect2(193, 171, 30, 34)],
			"spill_px": Vector2(128, 176), "spill_e": 1.55,
		},
		"Buildings/OrinCottage": {
			"wins": [Rect2(104, 176, 32, 32), Rect2(193, 171, 30, 34)],
			"spill_px": Vector2(128, 176), "spill_e": 1.55,
		},
		"Buildings/FernCottage": {
			"wins": [Rect2(104, 176, 32, 32), Rect2(193, 171, 30, 34)],
			"spill_px": Vector2(128, 176), "spill_e": 1.55,
		},
		"Buildings/PipCottage": {
			"wins": [Rect2(64, 111, 16, 18), Rect2(212, 122, 14, 18), Rect2(134, 180, 24, 30), Rect2(211, 166, 24, 30)],
			"spill_px": Vector2(158, 178), "spill_e": 1.15,
		},
	}
	var w_idx := 0
	for bpath in bldg_windows.keys():
		var holder := get_node_or_null(str(bpath)) as Node3D
		if holder == null:
			continue
		var sp := holder.get_node_or_null("Sprite") as Sprite3D
		if sp == null or sp.texture == null:
			continue
		var tw := float(sp.texture.get_width())
		var th := float(sp.texture.get_height())
		var hd_scale := 2.0 if th > 360.0 else 1.0
		var cfg: Dictionary = bldg_windows[bpath]
		var wins: Array = cfg["wins"]
		var meshes: Array[MeshInstance3D] = []
		var mats: Array[StandardMaterial3D] = []
		for wr in wins:
			var r_raw: Rect2 = wr
			var r := Rect2(r_raw.position * hd_scale, r_raw.size * hd_scale)
			var x_px := (tw - r.position.x) if sp.flip_h else r.position.x
			var y_px := th - r.position.y
			var local_pt := Vector3((sp.offset.x + x_px) * sp.pixel_size, (sp.offset.y + y_px) * sp.pixel_size, 0.0)
			var world_pt := sp.to_global(local_pt) + cam_ray * 0.24

			var mi := MeshInstance3D.new()
			mi.name = "WindowGlow_%d" % w_idx
			var qm := QuadMesh.new()
			qm.size = Vector2(r.size.x * sp.pixel_size * 1.22, r.size.y * sp.pixel_size * 1.22)
			mi.mesh = qm
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = glow_tex
			mat.albedo_color = Color(1.0, 0.78, 0.34, 0.0)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visible = false
			holder.add_child(mi)
			mi.position = holder.to_local(world_pt)
			if play_cam != null and is_instance_valid(play_cam):
				mi.global_basis = play_cam.global_basis
			meshes.append(mi)
			mats.append(mat)
			w_idx += 1

		# Soft warm cozy window spill light on exterior wall & grass below
		var spill_px: Vector2 = (cfg["spill_px"] as Vector2) * hd_scale
		var sx_px := (tw - spill_px.x) if sp.flip_h else spill_px.x
		var sy_px := th - spill_px.y
		var sworld := sp.to_global(Vector3((sp.offset.x + sx_px) * sp.pixel_size, (sp.offset.y + sy_px) * sp.pixel_size, 0.0))
		var wlt := OmniLight3D.new()
		wlt.name = "WindowWarmLight"
		wlt.light_color = Color(1.0, 0.74, 0.34)
		wlt.light_energy = 0.0
		wlt.omni_range = 7.4
		wlt.omni_attenuation = 1.35
		wlt.position = holder.to_local(sworld + Vector3(0.0, 0.15, 1.35))
		holder.add_child(wlt)

		_window_glows.append({
			"meshes": meshes,
			"mats": mats,
			"light": wlt,
			"night_e": float(cfg["spill_e"]),
			"phase": float(w_idx) * 0.93,
		})

func _make_smoke_puff_tex() -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			# Soft organic multi-lobe cloud puff so smoke reads wispy and hand-painted (never hard circles!)
			var r0 := sqrt(dx * dx + dy * dy)
			var r1 := sqrt((dx - 0.18) * (dx - 0.18) + (dy + 0.12) * (dy + 0.12))
			var r2 := sqrt((dx + 0.16) * (dx + 0.16) + (dy - 0.10) * (dy - 0.10))
			var a := maxf(0.0, 1.0 - r0) * 0.65 + maxf(0.0, 1.0 - r1 * 1.15) * 0.25 + maxf(0.0, 1.0 - r2 * 1.15) * 0.25
			a = pow(clampf(a, 0.0, 1.0), 1.75) * 0.52
			img.set_pixel(x, y, Color(0.86, 0.88, 0.92, a))
	return ImageTexture.create_from_image(img)

func _attach_chimney_smoke() -> void:
	_chimney_smoke_nodes.clear()
	var b_root := get_node_or_null("Buildings")
	if b_root == null:
		return
	var cam_ray := (PlayerScript.ORTHO_CAM_OFFSET - Vector3(0.0, 0.95, -0.4)).normalized()
	var smoke_tex := _make_smoke_puff_tex()

	# Exact measured chimney flue openings (normalized u=x/w, v=y/h from top-left of each unflipped house sprite!)
	var flue_uv_by_name: Dictionary = {
		"WildboundGuildhall": Vector2(0.642, 0.064),
		"SanctuaryLodge":     Vector2(0.650, 0.024),
		"OutfitterShop":      Vector2(0.315, 0.132),
		"TaliaBakery":        Vector2(0.802, 0.055),
		"YourHomeCottage":    Vector2(0.608, 0.155),
		"RowanCottage":       Vector2(0.382, 0.044),
		"KaelCottage":        Vector2(0.608, 0.155),
		"OrinCottage":        Vector2(0.608, 0.155),
		"FernCottage":        Vector2(0.608, 0.155),
		"PipCottage":         Vector2(0.384, 0.072),
	}

	var smoke_mat := StandardMaterial3D.new()
	smoke_mat.albedo_texture = smoke_tex
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smoke_mat.vertex_color_use_as_albedo = true
	smoke_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smoke_mat.albedo_color = Color(0.86, 0.90, 0.96, 0.72)

	var smoke_quad := QuadMesh.new()
	smoke_quad.size = Vector2(0.92, 0.92)
	smoke_quad.material = smoke_mat

	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.36))
	scale_curve.add_point(Vector2(0.45, 0.88))
	scale_curve.add_point(Vector2(1.0, 1.55))

	var fade_grad := Gradient.new()
	fade_grad.offsets = PackedFloat32Array([0.0, 0.18, 0.68, 1.0])
	fade_grad.colors = PackedColorArray([
		Color(0.90, 0.92, 0.98, 0.0),
		Color(0.88, 0.91, 0.98, 0.62),
		Color(0.82, 0.86, 0.94, 0.32),
		Color(0.78, 0.82, 0.90, 0.0),
	])

	for bname in flue_uv_by_name.keys():
		var holder := b_root.get_node_or_null(str(bname)) as Node3D
		if holder == null:
			continue
		var sp := holder.get_node_or_null("Sprite") as Sprite3D
		if sp == null or sp.texture == null:
			continue
		var uv: Vector2 = flue_uv_by_name[bname]
		var tw := float(sp.texture.get_width())
		var th := float(sp.texture.get_height())
		var x_px := (1.0 - uv.x) * tw if sp.flip_h else uv.x * tw
		var y_px := (1.0 - uv.y) * th
		var local_pt := Vector3((sp.offset.x + x_px) * sp.pixel_size, (sp.offset.y + y_px) * sp.pixel_size, 0.0)
		var world_flue := sp.to_global(local_pt) + cam_ray * 0.14

		var cp := CPUParticles3D.new()
		cp.name = "ChimneySmoke"
		cp.position = holder.to_local(world_flue)
		cp.amount = 14
		cp.lifetime = 3.6
		cp.preprocess = 2.4
		cp.randomness = 0.25
		cp.mesh = smoke_quad
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		cp.emission_sphere_radius = 0.16
		cp.direction = Vector3(0.28, 1.0, -0.14).normalized()
		cp.spread = 14.0
		cp.initial_velocity_min = 0.58
		cp.initial_velocity_max = 0.92
		cp.gravity = Vector3(0.18, 0.08, -0.06)
		cp.damping_min = 0.08
		cp.damping_max = 0.18
		cp.scale_amount_curve = scale_curve
		cp.color_ramp = fade_grad
		cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cp.emitting = (GameState.time_of_day == "night")
		cp.visible = (GameState.time_of_day == "night")
		holder.add_child(cp)
		_chimney_smoke_nodes.append(cp)

func _spawn_north_tall_grass() -> void:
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

	# 20 Abundant Organic Curving Wild-Grass Glades carpeting the rolling northern hills
	# AND weaving generously around the outer west, east, and southern village meadows (strictly OFF all dirt/cobble roads!)
	# Format: [center_x, center_z, radius_x, radius_z, wave_seed]
	var glades: Array = [
		# --- NORTHERN HILLS (Full lush hillside coverage from z=-15 all the way up to z=-42.8!) ---
		[-7.2, -20.0, 6.4, 5.8, 1.1],     # Lower NW Roadside Glade
		[7.4, -20.0, 6.4, 5.8, 2.3],      # Lower NE Roadside Glade
		[-13.0, -29.2, 12.2, 9.2, 3.7],   # Mid NW Rolling Hillside
		[13.0, -29.2, 12.2, 9.2, 4.9],    # Mid NE Rolling Hillside
		[-13.5, -39.0, 13.5, 6.8, 6.2],   # Upper NW Hill Crest
		[13.5, -39.0, 13.5, 6.8, 7.4],    # Upper NE Hill Crest
		[-30.5, -31.5, 13.8, 11.5, 8.8],  # Far NW Wild Woodland Slope
		[30.5, -31.5, 13.8, 11.5, 9.6],   # Far NE Wild Woodland Slope
		[-34.5, -40.0, 11.2, 5.8, 11.2],  # Far NW Ridge Crest
		[34.5, -40.0, 11.2, 5.8, 12.5],   # Far NE Ridge Crest
		# --- ABUNDANT VILLAGE PERIMETER GLADES (West, East & South Woodland Fringes!) ---
		[-36.2, -15.5, 7.6, 8.4, 13.4],   # West Meadow behind Your Home & Rowan's
		[-38.2, 5.5, 6.8, 8.0, 14.7],     # West Woodland Edge beside Kael's Cottage
		[-34.5, 20.5, 7.8, 7.6, 15.9],    # SW Woodland Fringe west of Red Barn
		[36.2, -16.2, 7.6, 8.4, 16.8],    # East Meadow behind Orin's & Fern's
		[38.2, 4.8, 6.8, 7.8, 17.6],      # East Woodland Edge beside Pip's Cottage
		[35.2, 23.8, 7.4, 8.8, 18.9],     # SE Wildflower Fringe east of Crop Plots
		[-14.5, 35.2, 13.0, 4.2, 20.1],   # Far South Meadow behind Horse Pasture
		[15.8, 35.0, 13.5, 4.2, 21.4],    # Far South Meadow behind Crop Plots
		[-27.5, -21.5, 7.2, 6.0, 22.7],   # NW Orchard Fringe
		[27.5, -21.5, 7.2, 6.0, 23.9],    # NE Orchard Fringe
	]

	var sm_splat_path := ProjectSettings.globalize_path("res://assets/textures/sunmeadow_splat.png")
	var sm_splat_img: Image = Image.load_from_file(sm_splat_path) if FileAccess.file_exists(sm_splat_path) else null
	var sm_sw := sm_splat_img.get_width() if sm_splat_img != null else 1
	var sm_sh := sm_splat_img.get_height() if sm_splat_img != null else 1

	# Automatically gather EVERY tree trunk, rock outcrop, wild log/stump/bush, gatehouse, and building footprint to keep clear!
	var avoid_pts: Array[Vector3] = [
		# Buildings (generous yard & doorstep clearance)
		Vector3(-12.6, -14.2, 6.2), Vector3(12.6, -14.2, 6.2),
		Vector3(-17.4, -1.8, 5.2),  Vector3(17.4, -1.8, 5.2),
		Vector3(-26.8, -13.2, 5.6), Vector3(-34.6, -4.2, 5.4),
		Vector3(-31.2, 6.2, 5.4),   Vector3(26.6, -15.4, 5.6),
		Vector3(35.0, -6.8, 5.4),   Vector3(34.0, 5.2, 5.4),
		Vector3(-18.5, 22.8, 6.4),  Vector3(22.2, 18.2, 4.8),
		# Gatehouses & Archways (ZERO weeds or tall grass touching stone brickwork!)
		Vector3(-0.2, -37.8, 6.8),
		Vector3(-41.6, -0.75, 5.8),
		Vector3(42.0, -0.90, 5.8),
	]
	var vp := get_node_or_null("VillageProps")
	if vp != null:
		for ch in vp.get_children():
			if ch is Node3D:
				var cn := ch.name
				var p3 := (ch as Node3D).position
				if cn.begins_with("Tree"):
					avoid_pts.append(Vector3(p3.x, p3.z, 2.3))
				elif cn.begins_with("WildOutcrop"):
					avoid_pts.append(Vector3(p3.x, p3.z, 2.4))
				elif cn.begins_with("WildProp"):
					avoid_pts.append(Vector3(p3.x, p3.z, 1.35))
				elif cn.begins_with("HarvestNode") or cn.begins_with("OreVein"):
					avoid_pts.append(Vector3(p3.x, p3.z, 1.25))
				elif cn.contains("Gatehouse"):
					avoid_pts.append(Vector3(p3.x, p3.z, 6.2))
				elif cn.contains("Signpost"):
					avoid_pts.append(Vector3(p3.x, p3.z, 2.0))

	var rng := RandomNumberGenerator.new()
	rng.seed = 94821
	var idx := 0

	# Staggered hexagonal-jitter sweep across the entire valley & northern hills (lush continuous meadow beds, ZERO grid lines!)
	var step_x := 1.16
	var step_z := 0.96
	var row_i := 0
	var gz := -42.6
	while gz <= 37.2:
		var x_offset := (step_x * 0.5) if (row_i % 2 == 1) else 0.0
		var gx := -43.2 + x_offset
		while gx <= 43.2:
			var jx := gx + rng.randf_range(-0.46, 0.46)
			var jz := gz + rng.randf_range(-0.38, 0.38)

			# Evaluate organic multi-frequency glade membership (curved wavy edges — zero straight boxes!)
			var best_norm := 999.0
			for gl in glades:
				var dx := (jx - float(gl[0])) / float(gl[2])
				var dz := (jz - float(gl[1])) / float(gl[3])
				var ang := atan2(dz, dx)
				var sd := float(gl[4])
				var wave := 1.0 + 0.18 * sin(ang * 3.0 + sd) + 0.11 * cos(ang * 5.0 - sd * 1.4)
				var nd := sqrt(dx * dx + dz * dz) / wave
				if nd < best_norm:
					best_norm = nd

			# Soft organic edge feathering so tall grass thins out naturally into meadow grass!
			if best_norm > 1.02 or (best_norm > 0.84 and rng.randf() > (1.02 - best_norm) / 0.18):
				gx += step_x
				continue

			# Keep ALL village roads, bridges, river, farm pasture & crop plots 100% clear!
			if sm_splat_img != null:
				var sx_g := clampi(int((jx + 48.0) / 96.0 * float(sm_sw)), 0, sm_sw - 1)
				var sy_g := clampi(int((jz + 42.0) / 80.0 * float(sm_sh)), 0, sm_sh - 1)
				var px_g := sm_splat_img.get_pixel(sx_g, sy_g)
				if px_g.r > 0.10 or px_g.g > 0.10:
					gx += step_x; continue
			var north_road_cx := sin(jz * 0.14) * 1.4
			if jz < -8.0 and absf(jx - north_road_cx) < 3.05:
				gx += step_x; continue
			# West & East Village Roads (z ≈ -1.5..+3.5)
			if absf(jz - 0.8) < 3.4 and absf(jx) > 8.0:
				gx += step_x; continue
			# South Valley Road (x ≈ -0.4, z > 18)
			if jz > 17.5 and absf(jx + 0.3) < 3.2:
				gx += step_x; continue
			# River valley band (keep clear of water & mossy banks!)
			if jz > 6.5 and jz < 16.5:
				gx += step_x; continue
			# Horse & Cattle Pasture + Chicken Coop Yard
			if jx > -27.4 and jx < -3.6 and jz > 22.0 and jz < 34.2:
				gx += step_x; continue
			# SE Crop Plots & Farmer Paths
			if jx > 5.8 and jx < 32.0 and jz > 21.0 and jz < 33.4:
				gx += step_x; continue
			# Village center plaza, outer side cliff ridges & cottage yards
			if jx > -31.5 and jx < 31.5 and jz > -17.2 and jz < 21.5:
				gx += step_x; continue
			if absf(jx) > 38.6:
				gx += step_x; continue

			var blocked := false
			for ap in avoid_pts:
				if Vector2(jx, jz).distance_to(Vector2(ap.x, ap.y)) < ap.z:
					blocked = true
					break
			if blocked:
				gx += step_x; continue

			# Organic natural species blending:
			# Lush emerald grass everywhere, sunlit golden seeded grass clustered on sunny upper slopes, wildflowers dotted naturally!
			var roll := rng.randf()
			var hill_bias := clampf((-jz - 26.0) / 16.0, 0.0, 1.0)
			var chosen_tex: Texture2D = tex_pool[0]
			var is_gold := false
			var is_flower := false
			if roll < 0.16 + hill_bias * 0.18:
				chosen_tex = tex_pool[1]
				is_gold = true
			elif roll < 0.32 + hill_bias * 0.14:
				chosen_tex = tex_pool[2]
				is_flower = true

			var sp := Sprite3D.new()
			sp.name = "TallGrass_%d" % idx
			sp.texture = chosen_tex
			var tuft_h := rng.randf_range(1.42, 1.84) if is_gold else rng.randf_range(1.26, 1.62)
			sp.pixel_size = tuft_h / maxf(1.0, float(chosen_tex.get_height()))
			sp.centered = false
			sp.offset = Vector2(-float(chosen_tex.get_width()) * 0.5, 0.0)
			sp.flip_h = (rng.randf() < 0.5)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.alpha_scissor_threshold = 0.44
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			# Warm natural sunlit shading preserving each grass species' authentic hand-painted colors!
			var shade := rng.randf_range(0.86, 1.02)
			if is_gold:
				sp.modulate = Color(shade * 1.00, shade * 0.96, shade * 0.84, 1.0)
			elif is_flower:
				sp.modulate = Color(shade * 0.96, shade * 0.98, shade * 0.92, 1.0)
			else:
				sp.modulate = Color(shade * 0.88, shade * 0.96, shade * 0.80, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sp.position = Vector3(jx, _sample_ground_y(jx, jz) - 0.08, jz)
			root_g.add_child(sp)
			_tall_grass_tufts.append({
				"sprite": sp, "x": jx, "z": jz, "base_y": sp.position.y,
				"phase": rng.randf_range(0.0, TAU), "rustle": 0.0,
			})
			idx += 1
			gx += step_x
		gz += step_z
		row_i += 1

	# Snap every single tuft flush onto the actual 3D hillside terrain mesh once physics is ready!
	call_deferred("_ground_tall_grass_to_terrain")

func _ground_tall_grass_to_terrain() -> void:
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var excl: Array[RID] = []
	if player != null:
		excl.append(player.get_rid())
	for g in _tall_grass_tufts:
		var sp: Sprite3D = g["sprite"]
		if sp == null:
			continue
		var gx := float(g["x"])
		var gz := float(g["z"])
		var q := PhysicsRayQueryParameters3D.create(Vector3(gx, 24.0, gz), Vector3(gx, -4.0, gz))
		q.collision_mask = 1 # STRICTLY Layer 1 terrain collider — NEVER snap grass onto Layer 2 cliff boxes!
		q.exclude = excl
		var hit := space.intersect_ray(q)
		var gy := _sample_ground_y(gx, gz) - 0.06
		if not hit.is_empty():
			gy = float((hit["position"] as Vector3).y) - 0.06
		g["base_y"] = gy
		sp.position.y = gy

func _spawn_village_npcs() -> void:
	var npc_root := Node3D.new()
	npc_root.name = "VillageNPCs"
	add_child(npc_root)

	# Unified ~6.5-head Storybook HD-2D Village NPCs (exact proportions & art style matching Warden M1!)
	var npc_defs: Array[Dictionary] = [
		{
			"id": "scout_lena", "name": "Scout Lena", "sprite": "res://assets/sprites/npc_hd2d/npc-scout-lena.png",
			"pos_xz": Vector2(2.6, 5.8), "height": 2.16,
			"lines": [
				"Welcome to Sunmeadow Village, %s! The cobbled Market Square is the heart of our valley." % GameState.player_name,
				"If you haven't bonded with your first Wildkin yet, head up the northwest cobblestone path to the Warden's Guildhall. Guildmaster Aldric is waiting inside!",
			],
		},
		{
			"id": "herbalist_bram", "name": "Herbalist Bram", "sprite": "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png",
			"pos_xz": Vector2(-3.3, -5.6), "height": 2.26, "shop": "herb_stall",
			"shop_tag": "Herbalist Bram\n[Sickles & Tonics]",
			"lines": [
				"Stock up on Herb Tonics, Aether Dew, and upgraded Forager's Sickles before exploring the outer meadows or crossing the southern bridges!",
			],
		},
		{
			"id": "grocer_claire", "name": "Grocer Claire", "sprite": "res://assets/sprites/npc_hd2d/npc-grocer-claire.png",
			"pos_xz": Vector2(3.3, -5.6), "height": 2.24, "shop": "market_grocer",
			"shop_tag": "Grocer Claire\n[Produce & Buckets]",
			"lines": [
				"Fresh-picked Sunmeadow orchard produce, sweet berries, and sturdy Wooden Buckets for drawing fresh water at the village well!",
				"Looking for Bond Crystals? Guildmaster Aldric stocks Basic through Sovereign Bond Crystals right inside the Warden's Guildhall!",
			],
		},
		{
			"id": "forager_tobias", "name": "Forager Tobias", "sprite": "res://assets/sprites/npc_hd2d/npc-forager-tobias.png",
			"pos_xz": Vector2(19.2, -12.6), "height": 2.24,
			"lines": [
				"Morning, %s! I wander between the Sunapple tree, the cottage yards, and the eastern woods gathering wild berries and herbs." % GameState.player_name,
			],
		},
		{
			"id": "angler_barnaby", "name": "Angler Barnaby",
			"sprite": "res://assets/sprites/npc_hd2d/npc-angler-barnaby-fishing.png",
			"portrait": "res://assets/sprites/npc_hd2d/npc-angler-barnaby.png",
			"pos_xz": Vector2(-21.2, 7.5), "height": 2.30, "foot_cx_px": 98.3, "yaw_deg": -14.0,
			"lines": [
				"Best fishing in Solara is right here along this sunny bend of Sunmeadow River! Click any rippling river spot where fish are splashing or press E near the shoreline to cast your line.",
				"If you want to buy or sell Fishing Rods, fresh fish, or specialized river baits, step right inside Merchant Corin's Hook & Line Tackle shop behind me!",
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
			"pos_xz": Vector2(18.8, 19.4), "height": 2.28, "shop": "timber_axes",
			"shop_tag": "Carpenter Rowan\n[Woodcutting Axes]",
			"lines": [
				"Both stone-and-timber bridges were rebuilt to curve right over Sunmeadow River. Solid oak beams — not a squeak when you cross!",
				"I craft and sharpen Woodcutting Axes right out here at the Timber Shed — and Apprentice Leo keeps our forged Mining Pickaxes stocked inside the Craft Workshop!",
			],
		},
		{
			"id": "wayfarer_galen", "name": "Outfitter Galen", "sprite": "res://assets/sprites/npc_hd2d/npc-wayfarer-galen.png",
			"pos_xz": Vector2(5.1, -0.5), "height": 2.20, "shop": "bags_belts",
			"shop_tag": "Outfitter Galen\n[Bags & Tool Belts]",
			"lines": [
				"Welcome to my Outfitter Stall, %s! Every serious Warden outgrows their starter pack sooner or later." % GameState.player_name,
				"I stitch sturdy leather tool belts so you can keep your favorite tools right at your hip, along with reinforced travel packs roomy enough for the longest expeditions across Solara.",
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
		var tex := GameState.load_crisp_tex(str(nd["sprite"]))
		if tex != null:
			sp.texture = tex
			sp.pixel_size = float(nd["height"]) / maxf(1.0, float(tex.get_height()))
			sp.centered = false
			var custom_cx := float(nd.get("foot_cx_px", -1.0))
			var off_x := -custom_cx if custom_cx > 0.0 else -float(tex.get_width()) * 0.5
			sp.offset = Vector2(off_x, 0.0)
		sp.rotation_degrees = Vector3(-18.0, float(nd.get("yaw_deg", 0.0)), 0.0)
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

		# Live 3D taut fishing line + floating red-and-white cork bobber + water ripple + quest marker for Angler Barnaby!
		if str(nd["id"]) == "angler_barnaby":
			_barnaby_sprite = sp
			_barnaby_holder = holder
			_barnaby_marker_base_y = float(nd["height"]) + 1.05
			_build_barnaby_fishing_rig(npc_root)
			_sync_barnaby_quest_marker()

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

		var has_4dir := str(nd["id"]) in ["scout_lena", "wayfarer_galen", "forager_tobias", "farmhand_milo", "carpenter_rowan"]
		var inter_entry := {
			"kind": "npc",
			"id": nd["id"],
			"label": "Talk to %s" % nd["name"],
			"pos_xz": xz,
			"pos_y": holder.position.y,
			"walk_xz": xz + Vector2(0.0, 1.42),
			"ring_xz": xz,
			"click_radius": 1.65,
			"has_4dir": has_4dir,
			"npc_data": nd,
		}
		player.interactables.append(inter_entry)

		# Clean obstacle-free neighborhood stroll routes & living multi-stage daily routines!
		var waypoints: Array[Vector2] = [xz]
		var stationary := true
		var walk_sheet_path := ""
		var routine_name := ""
		var routine_stages: Array = []
		var action_textures: Dictionary = {}
		match str(nd["id"]):
			"scout_lena":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-scout-lena.png"
				waypoints = [Vector2(2.4, 5.4), Vector2(-2.2, 5.4), Vector2(-2.4, 4.2), Vector2(2.2, 4.2)]
			"wayfarer_galen":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-wayfarer-galen.png"
				# Stroll strictly in front of his Bags & Tool Belts Stall on open cobblestone (never walking behind the roof!)
				waypoints = [Vector2(5.1, -0.5), Vector2(5.6, 0.4), Vector2(4.7, -1.0)]
			"forager_tobias":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-forager-tobias.png"
				routine_name = "stages"
				action_textures["harvest"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-forager-tobias-harvest.png")
				holder.position = Vector3(19.2, _sample_ground_y(19.2, -12.6), -12.6)
				inter_entry["pos_xz"] = Vector2(19.2, -12.6)
				inter_entry["ring_xz"] = Vector2(19.2, -12.6)
				inter_entry["walk_xz"] = Vector2(19.2, -11.2)
				routine_stages = [
					{"kind": "action", "action_id": "inspect", "face_dir": "right", "alt_dir": "up_right", "dur_min": 8.0, "dur_max": 13.0},
					{"kind": "walk", "path": [Vector2(21.4, -10.2), Vector2(21.6, -5.8)], "speed": 1.38},
					{"kind": "action", "action_id": "harvest", "tex_key": "harvest", "frames": 2, "height_mult": 1.0, "flip_h": false, "dur_min": 11.0, "dur_max": 16.0, "fx_xz": Vector2(22.65, -5.85)},
					{"kind": "walk", "path": [Vector2(26.0, -8.8), Vector2(28.8, -11.4)], "speed": 1.38},
					{"kind": "action", "action_id": "harvest", "tex_key": "harvest", "frames": 2, "height_mult": 1.0, "flip_h": false, "dur_min": 10.0, "dur_max": 15.0, "fx_xz": Vector2(29.8, -11.4)},
					{"kind": "walk", "path": [Vector2(34.2, -13.2), Vector2(34.4, -20.2), Vector2(32.3, -20.2)], "speed": 1.36},
					{"kind": "action", "action_id": "harvest", "tex_key": "harvest", "frames": 2, "height_mult": 1.0, "flip_h": false, "dur_min": 12.0, "dur_max": 18.0, "fx_xz": Vector2(33.2, -20.4)},
					{"kind": "walk", "path": [Vector2(32.4, -24.0), Vector2(21.5, -24.8), Vector2(18.6, -18.4)], "speed": 1.38},
					{"kind": "action", "action_id": "harvest", "tex_key": "harvest", "frames": 2, "height_mult": 1.0, "flip_h": false, "dur_min": 10.0, "dur_max": 15.0, "fx_xz": Vector2(19.6, -18.4)},
					{"kind": "walk", "path": [Vector2(17.8, -15.5), Vector2(19.2, -12.6)], "speed": 1.38},
				]
			"carpenter_rowan":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-carpenter-rowan.png"
				routine_name = "stages"
				action_textures["chop"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-carpenter-rowan-chop.png")
				# Spawn Rowan's seasoned wood-chopping block + upright split-able firewood log right beside his yard!
				if npc_root.get_node_or_null("RowanChoppingBlock") == null:
					var blk := Node3D.new()
					blk.name = "RowanChoppingBlock"
					var blk_xz := Vector2(18.00, 20.32)
					blk.position = Vector3(blk_xz.x, _sample_ground_y(blk_xz.x, blk_xz.y), blk_xz.y)
					npc_root.add_child(blk)
					var btex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")
					if btex != null:
						var bsp := Sprite3D.new()
						bsp.texture = btex
						bsp.pixel_size = 0.88 / maxf(1.0, float(btex.get_height()))
						bsp.centered = false
						bsp.offset = Vector2(-float(btex.get_width()) * 0.5, 0.0)
						bsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
						bsp.position = Vector3(0.0, -0.05, 0.0)
						bsp.shaded = true
						bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
						bsp.alpha_scissor_threshold = 0.45
						bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
						blk.add_child(bsp)
					# Hand-painted upright oak firewood round perched DEAD-CENTER on top of the flat chopping stump (splits into 2 hand-painted tumbling halves on each axe strike!)
					var ltex := GameState.load_crisp_tex("res://assets/sprites/prop-split-log-upright.png")
					if ltex != null:
						var lsp := Sprite3D.new()
						lsp.name = "UprightSplitLog"
						lsp.texture = ltex
						lsp.pixel_size = 0.38 / maxf(1.0, float(ltex.get_height()))
						lsp.centered = false
						lsp.offset = Vector2(-float(ltex.get_width()) * 0.5, 0.0)
						lsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
						# Exact mathematical center of prop-wild-stump.png's flat cut ring top (76% up along -18 deg tilt -> y=+0.54, z=-0.15)!
						lsp.position = Vector3(-0.02, 0.54, -0.15)
						lsp.shaded = true
						lsp.double_sided = true
						lsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
						lsp.alpha_scissor_threshold = 0.42
						lsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						lsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
						blk.add_child(lsp)
						_rowan_stump_log = lsp
				holder.position = Vector3(18.66, _sample_ground_y(18.66, 20.16), 20.16)
				inter_entry["pos_xz"] = Vector2(18.66, 20.16)
				inter_entry["ring_xz"] = Vector2(18.66, 20.16)
				inter_entry["walk_xz"] = Vector2(18.66, 21.56)
				routine_stages = [
					{"kind": "action", "action_id": "chop", "tex_key": "chop", "frames": 4, "height_mult": 1.125, "flip_h": false, "dur_min": 18.0, "dur_max": 28.0, "fx_xz": Vector2(17.98, 20.18)},
					{"kind": "walk", "path": [Vector2(19.65, 19.05)], "speed": 1.32},
					{"kind": "action", "action_id": "inspect", "face_dir": "up_right", "alt_dir": "right", "dur_min": 12.0, "dur_max": 18.0},
					{"kind": "walk", "path": [Vector2(18.66, 20.16)], "speed": 1.32},
				]
			"farmhand_milo":
				stationary = false
				walk_sheet_path = "res://assets/sprites/npc_hd2d/walk-farmhand-milo.png"
				routine_name = "stages"
				action_textures["kneel"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-farmhand-milo-kneel.png")
				action_textures["feed"] = GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-farmhand-milo-feed.png")
				# Clean 100% fence-free, scarecrow-free & dog-free walkway route:
				# Coop fence north rail is z=23.2 (x=-12.2..-4.5); Cabbage fence north rail is z=23.8 (x=6.8..16.4); Scarecrow is (16.4, 26.8)!
				# Milo steps west around x=-12.75 -> straight along sunlit dirt lane z=22.10 -> south around x=17.65 -> kneels beside eastern cabbage row!
				holder.position = Vector3(-11.45, _sample_ground_y(-11.45, 25.15), 25.15)
				inter_entry["pos_xz"] = Vector2(-11.45, 25.15)
				inter_entry["ring_xz"] = Vector2(-11.45, 25.15)
				inter_entry["walk_xz"] = Vector2(-11.45, 23.85)
				routine_stages = [
					{"kind": "action", "action_id": "feed", "tex_key": "feed", "frames": 2, "height_mult": 1.0, "flip_h": false, "dur_min": 14.0, "dur_max": 20.0, "fx_xz": Vector2(-9.20, 26.25)},
					{"kind": "walk", "path": [Vector2(-12.75, 25.15), Vector2(-12.75, 22.10), Vector2(17.65, 22.10), Vector2(17.65, 25.05), Vector2(16.55, 25.05)], "speed": 1.42},
					{"kind": "action", "action_id": "kneel", "tex_key": "kneel", "frames": 2, "height_mult": 1.0, "flip_h": true, "dur_min": 16.0, "dur_max": 24.0, "fx_xz": Vector2(15.55, 25.05)},
					{"kind": "walk", "path": [Vector2(17.65, 25.05), Vector2(17.65, 22.10), Vector2(-12.75, 22.10), Vector2(-12.75, 25.15), Vector2(-11.45, 25.15)], "speed": 1.42},
				]

		# Crisp proximity-fading overhead Merchant Tag (fades in smoothly when walking within ~10m!)
		var tag_lbl: Node3D = null
		var shop_tag_txt := str(nd.get("shop_tag", ""))
		if not shop_tag_txt.is_empty():
			tag_lbl = _create_merchant_overhead_tag(holder, shop_tag_txt, float(nd["height"]) + 0.12)

		if walk_sheet_path.is_empty():
			walk_sheet_path = _auto_walk_sheet_for_sprite(str(nd.get("portrait", nd.get("sprite", ""))))
		var walk_tex_loaded: Texture2D = GameState.load_crisp_tex(walk_sheet_path) if not walk_sheet_path.is_empty() else null
		var walk_diag_loaded: Texture2D = _load_npc_diag_walk_tex(walk_sheet_path) if not walk_sheet_path.is_empty() else null
		inter_entry["has_4dir"] = (walk_tex_loaded != null)
		var is_barnaby := (str(nd["id"]) == "angler_barnaby")
		var idle_tex_loaded: Texture2D = GameState.load_crisp_tex(str(nd.get("portrait", nd["sprite"]))) if is_barnaby else tex
		_npc_agents.append({
			"id": str(nd["id"]),
			"node": holder,
			"sprite": sp,
			"shop_tag_lbl": tag_lbl,
			"idle_tex": idle_tex_loaded,
			"fish_tex": tex if is_barnaby else null,
			"fish_foot_cx": 98.3 if is_barnaby else 100.0,
			"fish_flip_h": false,
			"walk_tex": walk_tex_loaded,
			"walk_diag_tex": walk_diag_loaded,
			"action_textures": action_textures,
			"routine": routine_name,
			"stages": routine_stages,
			"stage_idx": 0,
			"stage_wp_idx": 0,
			"stage_timer": 18.0,
			"action_phase": 0.0,
			"action_last_pulse": -1,
			"height": float(nd["height"]),
			"interactable": inter_entry,
			"waypoints": waypoints,
			"wp_idx": 0,
			"wait_timer": randf_range(1.2, 3.8),
			"move_speed": 1.45,
			"walk_phase": 0.0,
			"dir4": "down",
			"dir8": "down",
			"stationary": stationary,
			"phase": randf_range(0.0, TAU),
			"highlight_timer": 0.0,
		})

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_on_world_state_changed):
		GameState.state_changed.disconnect(_on_world_state_changed)

func _on_world_state_changed() -> void:
	if _player_fish_active and not GameState.is_fishing_rod_equipped():
		hud.stop_fishing()
	if not _active_chop_tree_id.is_empty() and not GameState.is_woodcutting_axe_equipped():
		_stop_woodcutting()
	if not _active_harvest_node_id.is_empty():
		var active_hn: Dictionary = _harvest_nodes.get(_active_harvest_node_id, {})
		var active_is_bug_log := bool((active_hn.get("def", {}) as Dictionary).get("is_bug_log", false))
		if not active_is_bug_log and not GameState.is_harvesting_sickle_equipped():
			_stop_harvesting()
	if not _active_mining_spot_id.is_empty() and not GameState.is_mining_pickaxe_equipped():
		_stop_mining()
	_sync_barnaby_quest_marker()
	_sync_hollow_log_interactables()
	_sync_challenger_and_master_markers()
	_sync_building_door_quest_markers()
	_sync_windmill_quest_beacon()
	_sync_ground_book_drops()

func _get_building_door_quest_marker_kind(door_id: String) -> String:
	match door_id:
		"wayfarer_lab":
			if not GameState.starter_chosen:
				return "gold_exclaim"
			if GameState.get_highland_shrine_stage() == 1:
				return "gold_question"
			return ""
		"sunmeadow_home":
			return "gold_exclaim" if not bool(GameState.flags.get("home_desk_claimed", false)) else ""
		"orin_cottage":
			return GameState.get_orin_quest_marker()
		"fern_cottage":
			return GameState.get_fern_quest_marker()
		"kael_home":
			return GameState.get_maren_quest_marker()
		"pip_cottage":
			return GameState.get_pip_quest_marker()
	return ""

func _sync_building_door_quest_markers() -> void:
	if not _is_sunmeadow_village():
		return
	for d in GameState.BUILDING_DOORS:
		var did := str(d.get("id", ""))
		var mk := _get_building_door_quest_marker_kind(did)
		var entry: Dictionary = _building_door_markers.get(did, {})
		var sp: Sprite3D = entry.get("sprite", null)
		if mk.is_empty():
			if sp != null and is_instance_valid(sp):
				sp.visible = false
			continue
		var tex := GameState.get_quest_marker_texture(mk)
		if tex == null:
			continue
		if sp == null or not is_instance_valid(sp):
			sp = Sprite3D.new()
			sp.name = "DoorQuestMarker_%s" % did
			sp.centered = true
			sp.pixel_size = 0.0112
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.shaded = false
			sp.no_depth_test = false
			sp.render_priority = 7
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var dxz: Vector2 = d["door_xz"]
			var by := _sample_ground_y(dxz.x, dxz.y) + float(d.get("door_y", 1.5)) + 1.55
			sp.position = Vector3(dxz.x, by, dxz.y + 0.35)
			add_child(sp)
			_building_door_markers[did] = {"sprite": sp, "base_y": by}
		sp.texture = tex
		sp.visible = true

func _update_building_door_quest_markers(t: float) -> void:
	for did in _building_door_markers.keys():
		var entry: Dictionary = _building_door_markers[did]
		var sp: Sprite3D = entry.get("sprite", null)
		if sp != null and is_instance_valid(sp) and sp.visible:
			sp.position.y = float(entry.get("base_y", 3.0)) + (sin(t * 3.4 + float(did.hash() % 9)) * 0.5 + 0.5) * 0.18

func _sync_windmill_quest_beacon() -> void:
	if not _is_sunmeadow_village():
		return
	var show_beacon := (int(GameState.flags.get("pip_mill_stage", 0)) == 2)
	var target_xz := Vector2(28.88, 19.38)
	var gy := _sample_ground_y(target_xz.x, target_xz.y)
	if not show_beacon:
		if _windmill_quest_beacon != null and is_instance_valid(_windmill_quest_beacon):
			_windmill_quest_beacon.visible = false
		return
	if _windmill_quest_beacon == null or not is_instance_valid(_windmill_quest_beacon):
		_windmill_quest_beacon = Node3D.new()
		_windmill_quest_beacon.name = "WindmillDoorQuestMarker"
		_windmill_quest_beacon.position = Vector3(target_xz.x, gy, target_xz.y + 0.18)
		add_child(_windmill_quest_beacon)

		# Clean golden '!' floating squarely above the arched Windmill doorway!
		_windmill_beacon_sp = Sprite3D.new()
		_windmill_beacon_sp.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_windmill_beacon_sp.centered = true
		_windmill_beacon_sp.pixel_size = 0.0112
		_windmill_beacon_sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_windmill_beacon_sp.shaded = false
		_windmill_beacon_sp.render_priority = 8
		_windmill_beacon_base_y = 2.05
		_windmill_beacon_sp.position = Vector3(0.0, _windmill_beacon_base_y, 0.18)
		_windmill_quest_beacon.add_child(_windmill_beacon_sp)
	_windmill_quest_beacon.visible = true

func _update_windmill_quest_beacon(_delta: float, t: float) -> void:
	if _windmill_quest_beacon == null or not is_instance_valid(_windmill_quest_beacon) or not _windmill_quest_beacon.visible:
		return
	if _windmill_beacon_sp != null and is_instance_valid(_windmill_beacon_sp):
		_windmill_beacon_sp.position.y = _windmill_beacon_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.18

func _sync_challenger_and_master_markers() -> void:
	var npc_root := get_node_or_null("VillageNPCs")
	if npc_root == null:
		return
	for child in npc_root.get_children():
		var nid := str(child.name)
		var mk := ""
		if nid == "emberkeeper_torin":
			var ts := int(GameState.flags.get("torin_kindling_stage", 0))
			if ts == 0: mk = "!"
			elif ts == 2: mk = "?"
		elif nid == "carpenter_rowan":
			if int(GameState.flags.get("pip_mill_stage", 0)) == 1:
				mk = "gold_exclaim"
		elif GameState.TRAINER_CHALLENGER_DB.has(nid):
			mk = GameState.get_challenger_marker(nid)
		else:
			continue
		var entry: Dictionary = _challenger_markers.get(nid, {})
		var sp: Sprite3D = entry.get("sprite", null)
		if mk.is_empty():
			if sp != null and is_instance_valid(sp):
				sp.visible = false
			continue
		var tex := GameState.get_quest_marker_texture(mk)
		if tex == null:
			continue
		if sp == null or not is_instance_valid(sp):
			sp = Sprite3D.new()
			sp.name = "OverheadQuestBattleMarker"
			sp.centered = true
			sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sp.shaded = false
			sp.no_depth_test = false
			sp.render_priority = 6
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var by := 2.48 if nid == "emberkeeper_torin" else 2.66
			sp.position = Vector3(0.0, by, -0.18)
			child.add_child(sp)
			_challenger_markers[nid] = {"sprite": sp, "base_y": by}
		sp.texture = tex
		sp.pixel_size = 0.0029 if mk == "battle" else 0.0096
		sp.visible = true

func _update_challenger_and_master_markers(t: float) -> void:
	for nid in _challenger_markers.keys():
		var entry: Dictionary = _challenger_markers[nid]
		var sp: Sprite3D = entry.get("sprite", null)
		if sp != null and is_instance_valid(sp) and sp.visible:
			sp.position.y = float(entry.get("base_y", 2.66)) + (sin(t * 3.4 + float(nid.hash() % 11)) * 0.5 + 0.5) * 0.16

func _sync_barnaby_quest_marker() -> void:
	if _barnaby_holder == null or not is_instance_valid(_barnaby_holder):
		return
	var mk := GameState.get_barnaby_quest_marker()
	if mk.is_empty():
		if _barnaby_quest_marker != null and is_instance_valid(_barnaby_quest_marker):
			_barnaby_quest_marker.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		return
	if _barnaby_quest_marker == null or not is_instance_valid(_barnaby_quest_marker):
		_barnaby_quest_marker = Sprite3D.new()
		_barnaby_quest_marker.name = "BarnabyFishQuestMarker"
		_barnaby_quest_marker.centered = true
		_barnaby_quest_marker.pixel_size = 0.0096
		_barnaby_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_barnaby_quest_marker.shaded = false
		_barnaby_quest_marker.no_depth_test = false
		_barnaby_quest_marker.render_priority = 6
		_barnaby_quest_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_barnaby_quest_marker.position = Vector3(0.0, _barnaby_marker_base_y, -0.18)
		_barnaby_holder.add_child(_barnaby_quest_marker)
	_barnaby_quest_marker.texture = tex
	_barnaby_quest_marker.visible = true

func _build_barnaby_fishing_rig(parent: Node3D) -> void:
	# Taut crisp fishing line connecting exact rod tip -> floating cork bobber in Sunmeadow River!
	_barnaby_line_mesh = ImmediateMesh.new()
	var line_mi := MeshInstance3D.new()
	line_mi.name = "BarnabyFishingLine"
	line_mi.mesh = _barnaby_line_mesh
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.95, 0.98, 1.0, 0.88)
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	line_mi.material_override = lmat
	line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(line_mi)
	_barnaby_line_mi = line_mi

	# Floating Red-and-White Cork Fishing Bobber sitting right on the river surface!
	_barnaby_bobber = Node3D.new()
	_barnaby_bobber.name = "BarnabyBobber"
	_barnaby_bobber.position = _barnaby_bobber_base
	parent.add_child(_barnaby_bobber)

	var top_sp := MeshInstance3D.new()
	var sm_top := SphereMesh.new()
	sm_top.radius = 0.085; sm_top.height = 0.14; sm_top.radial_segments = 12; sm_top.rings = 8
	top_sp.mesh = sm_top
	top_sp.position = Vector3(0.0, 0.05, 0.0)
	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.92, 0.18, 0.14)
	red_mat.roughness = 0.35
	top_sp.material_override = red_mat
	_barnaby_bobber.add_child(top_sp)

	var bot_sp := MeshInstance3D.new()
	var sm_bot := SphereMesh.new()
	sm_bot.radius = 0.082; sm_bot.height = 0.12; sm_bot.radial_segments = 12; sm_bot.rings = 8
	bot_sp.mesh = sm_bot
	bot_sp.position = Vector3(0.0, -0.02, 0.0)
	var wht_mat := StandardMaterial3D.new()
	wht_mat.albedo_color = Color(0.98, 0.96, 0.92)
	wht_mat.roughness = 0.40
	bot_sp.material_override = wht_mat
	_barnaby_bobber.add_child(bot_sp)

	# Expanding translucent water ripple ring right around the floating bobber!
	_barnaby_ripple = MeshInstance3D.new()
	_barnaby_ripple.name = "BarnabyWaterRipple"
	var rip_t := TorusMesh.new()
	rip_t.inner_radius = 0.16; rip_t.outer_radius = 0.21; rip_t.rings = 20; rip_t.ring_segments = 6
	_barnaby_ripple.mesh = rip_t
	_barnaby_ripple.scale = Vector3(1.0, 0.18, 1.0)
	_barnaby_ripple.position = Vector3(_barnaby_bobber_base.x, -0.55, _barnaby_bobber_base.z)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.92, 0.98, 1.0, 0.55)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_barnaby_ripple.material_override = rmat
	_barnaby_ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(_barnaby_ripple)

func _auto_walk_sheet_for_sprite(sprite_path: String) -> String:
	if sprite_path.is_empty():
		return ""
	var fname := sprite_path.get_file().get_basename()
	if not fname.begins_with("npc-"):
		return ""
	var stem := fname.substr(4)
	if stem.ends_with("-fishing"):
		stem = stem.substr(0, stem.length() - 8)
	var wp := "%s/walk-%s.png" % [sprite_path.get_base_dir(), stem]
	if ResourceLoader.exists(wp) or FileAccess.file_exists(wp):
		return wp
	return ""

func _load_npc_diag_walk_tex(walk_path: String) -> Texture2D:
	if walk_path.is_empty() or not ("walk-" in walk_path):
		return null
	var diag_path := walk_path.replace("walk-", "walk_diag-")
	return GameState.load_crisp_tex(diag_path)

func _spawn_river_angler_npc(npc_root: Node3D, cfg: Dictionary) -> Dictionary:
	if npc_root == null:
		return {}
	var xz: Vector2 = cfg["pos_xz"]
	var tex := GameState.load_crisp_tex(str(cfg["sprite"]))
	var flip_fish: bool = bool(cfg.get("flip_h", false))
	var holder := Node3D.new()
	holder.name = str(cfg["id"])
	holder.position = Vector3(xz.x, _sample_ground_y(xz.x, xz.y), xz.y)
	npc_root.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	var world_h: float = float(cfg.get("height", 2.28))
	var foot_cx: float = float(cfg.get("foot_cx", 100.0))
	if tex != null:
		sp.texture = tex
		sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
		sp.centered = false
		sp.flip_h = flip_fish
		sp.offset = Vector2(-(float(tex.get_width()) - foot_cx) if flip_fish else -foot_cx, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.position = Vector3(0.0, -0.04, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.42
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
	var pm := PlaneMesh.new(); pm.size = Vector2(1.02, 0.58)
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
		"id": str(cfg["id"]),
		"label": "Talk to %s" % str(cfg["name"]),
		"pos_xz": xz,
		"pos_y": holder.position.y,
		"walk_xz": cfg.get("walk_xz", xz + Vector2(-1.45, -0.45)),
		"ring_xz": xz,
		"click_radius": 1.75,
		"npc_data": cfg,
		"is_npc": true,
	}
	player.interactables.append(inter_entry)

	var walk_p := str(cfg.get("walk_sheet", ""))
	if walk_p.is_empty():
		walk_p = _auto_walk_sheet_for_sprite(str(cfg.get("portrait", cfg.get("sprite", ""))))
	var ag_entry := {
		"id": str(cfg["id"]),
		"node": holder,
		"sprite": sp,
		"mat": cmat,
		"idle_tex": GameState.load_crisp_tex(str(cfg.get("portrait", cfg["sprite"]))),
		"fish_tex": tex,
		"fish_foot_cx": foot_cx,
		"fish_flip_h": flip_fish,
		"tend_tex": GameState.load_crisp_tex(str(cfg.get("tend_sheet", ""))) if not str(cfg.get("tend_sheet", "")).is_empty() else null,
		"walk_tex": GameState.load_crisp_tex(walk_p) if not walk_p.is_empty() else null,
		"walk_diag_tex": _load_npc_diag_walk_tex(walk_p) if not walk_p.is_empty() else null,
		"height": world_h,
		"interactable": inter_entry,
		"waypoints": [] as Array[Vector2],
		"wp_idx": 0,
		"wait_timer": 99.0,
		"move_speed": float(cfg.get("move_speed", 1.32)),
		"walk_phase": 0.0,
		"dir4": "left" if flip_fish else "right",
		"dir8": "left" if flip_fish else "right",
		"stationary": bool(cfg.get("stationary", true)),
		"phase": float(cfg.get("phase", 1.4)),
		"highlight_timer": 0.0,
	}
	_npc_agents.append(ag_entry)

	# Build animated fishing line + bobbing red-and-white cork bobber + expanding water ripple!
	var line_mesh := ImmediateMesh.new()
	var line_mi := MeshInstance3D.new()
	line_mi.name = "%s_FishingLine" % str(cfg["id"])
	line_mi.mesh = line_mesh
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.95, 0.98, 1.0, 0.88)
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	line_mi.material_override = lmat
	line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	npc_root.add_child(line_mi)

	var bob_base: Vector3 = cfg["bobber_pos"]
	var bobber := Node3D.new()
	bobber.name = "%s_Bobber" % str(cfg["id"])
	bobber.position = bob_base
	npc_root.add_child(bobber)

	var top_sp := MeshInstance3D.new()
	var sm_top := SphereMesh.new(); sm_top.radius = 0.085; sm_top.height = 0.14; sm_top.radial_segments = 12; sm_top.rings = 8
	top_sp.mesh = sm_top; top_sp.position = Vector3(0.0, 0.05, 0.0)
	var red_mat := StandardMaterial3D.new(); red_mat.albedo_color = Color(0.92, 0.18, 0.14); red_mat.roughness = 0.35
	top_sp.material_override = red_mat
	bobber.add_child(top_sp)

	var bot_sp := MeshInstance3D.new()
	var sm_bot := SphereMesh.new(); sm_bot.radius = 0.082; sm_bot.height = 0.12; sm_bot.radial_segments = 12; sm_bot.rings = 8
	bot_sp.mesh = sm_bot; bot_sp.position = Vector3(0.0, -0.02, 0.0)
	var wht_mat := StandardMaterial3D.new(); wht_mat.albedo_color = Color(0.98, 0.96, 0.92); wht_mat.roughness = 0.40
	bot_sp.material_override = wht_mat
	bobber.add_child(bot_sp)

	var ripple := MeshInstance3D.new()
	ripple.name = "%s_Ripple" % str(cfg["id"])
	var rip_t := TorusMesh.new(); rip_t.inner_radius = 0.16; rip_t.outer_radius = 0.21; rip_t.rings = 20; rip_t.ring_segments = 6
	ripple.mesh = rip_t; ripple.scale = Vector3(1.0, 0.18, 1.0)
	ripple.position = Vector3(bob_base.x, bob_base.y - 0.02, bob_base.z)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.92, 0.98, 1.0, 0.55)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ripple.material_override = rmat
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	npc_root.add_child(ripple)

	var rig_entry := {
		"id": str(cfg["id"]),
		"sprite": sp,
		"line_mi": line_mi,
		"line_mesh": line_mesh,
		"bobber": bobber,
		"ripple": ripple,
		"bob_base": bob_base,
		"tip_dx_px": float(cfg.get("tip_x_px", 732.0)) - foot_cx,
		"tip_from_bottom_px": float(tex.get_height() if tex != null else 480) - float(cfg.get("tip_y_px", 337.0)),
		"phase": float(cfg.get("phase", 1.7)),
		"active": true,
	}
	_extra_angler_rigs.append(rig_entry)
	ag_entry["angler_rig"] = rig_entry
	return ag_entry

func _update_barnaby_fishing_rig(t: float) -> void:
	for rig in _extra_angler_rigs:
		var rsp: Sprite3D = rig["sprite"]
		var rlm: ImmediateMesh = rig["line_mesh"]
		var rlmi: MeshInstance3D = rig.get("line_mi", null)
		var rbob: Node3D = rig["bobber"]
		var rrip: MeshInstance3D = rig["ripple"]
		if rsp == null or not is_instance_valid(rsp) or rlm == null or rbob == null:
			continue
		var is_talking_here := (str(rig.get("id", "")) == _talking_npc_id)
		var is_act := bool(rig.get("active", true)) and not is_talking_here
		if rlmi != null and is_instance_valid(rlmi):
			rlmi.visible = is_act
		rbob.visible = is_act
		if rrip != null and is_instance_valid(rrip):
			rrip.visible = is_act
		if not is_act:
			if is_talking_here:
				rsp.rotation_degrees.z = 0.0
				rsp.scale = Vector3.ONE
			continue

		var rph := t + float(rig["phase"])
		# Natural gentle fisherman body breathing, weight-shift sway & occasional rod-tip jig/twitch!
		var dir_sign := -1.0 if rsp.flip_h else 1.0
		var body_rock := sin(rph * 1.15) * 1.10 + sin(rph * 0.48) * 0.55
		var rod_jig := pow(maxf(0.0, sin(rph * 0.62 + 0.9)), 12.0) * 2.35
		var rod_lift := (body_rock + rod_jig) * dir_sign
		rsp.rotation_degrees.z = rod_lift
		rsp.rotation_degrees.y = sin(rph * 0.72) * 2.1
		var breath := sin(rph * 1.85) * 0.011
		rsp.scale = Vector3(1.0 - breath * 0.45, 1.0 + breath, 1.0)
		rsp.position.y = -0.04 + maxf(0.0, rod_jig * 0.008)

		var rpx := rsp.pixel_size
		var rtip_w := rsp.to_global(Vector3(dir_sign * float(rig["tip_dx_px"]) * rpx, float(rig["tip_from_bottom_px"]) * rpx, 0.0))
		var rnib := maxf(0.0, sin(rph * 0.68)) * maxf(0.0, sin(rph * 9.2)) * 0.055
		var jig_pull := pow(maxf(0.0, sin(rph * 0.62 + 0.9)), 12.0) * 0.04
		var rb_base: Vector3 = rig["bob_base"]
		var rb_pos := Vector3(rb_base.x + sin(rph * 1.15) * 0.045 - dir_sign * jig_pull * 0.5, rb_base.y + sin(rph * 2.5) * 0.025 - rnib + jig_pull * 0.4, rb_base.z + cos(rph * 1.35) * 0.035)
		rbob.global_position = rb_pos
		rlm.clear_surfaces()
		rlm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for si in range(11):
			var u := float(si) / 10.0
			var pt := rtip_w.lerp(rb_pos + Vector3(0.0, 0.07, 0.0), u)
			pt.y -= sin(u * PI) * 0.06
			# Keep fishing line cleanly ABOVE sloped riverbank grass so it NEVER clips mid-air!
			if u < 0.82:
				var gy_line := _sample_ground_y(pt.x, pt.z)
				pt.y = maxf(pt.y, gy_line + 0.14)
			rlm.surface_add_vertex(pt + Vector3(-0.011, 0.0, 0.0))
			rlm.surface_add_vertex(pt + Vector3(0.011, 0.0, 0.0))
		rlm.surface_end()
		if rrip != null and is_instance_valid(rrip):
			var rc := fposmod(rph * 0.62, 1.0)
			var rs := 0.65 + rc * 1.65
			rrip.global_position = Vector3(rb_pos.x, rb_base.y - 0.015, rb_pos.z)
			rrip.scale = Vector3(rs, 0.16, rs)
			var rrmat := rrip.material_override as StandardMaterial3D
			if rrmat != null:
				rrmat.albedo_color.a = (1.0 - rc) * 0.58
	if _barnaby_sprite == null or _barnaby_line_mesh == null or _barnaby_bobber == null:
		return
	var barnaby_talking := (_talking_npc_id == "angler_barnaby")
	if _barnaby_line_mi != null and is_instance_valid(_barnaby_line_mi):
		_barnaby_line_mi.visible = not barnaby_talking
	_barnaby_bobber.visible = not barnaby_talking
	if _barnaby_ripple != null and is_instance_valid(_barnaby_ripple):
		_barnaby_ripple.visible = not barnaby_talking
	if barnaby_talking:
		_barnaby_sprite.rotation_degrees.z = 0.0
		_barnaby_sprite.scale = Vector3.ONE
		return
	# Subtle natural fisherman motion on Barnaby too!
	var b_rock := sin(t * 1.12) * 1.05 + sin(t * 0.44) * 0.50
	var b_jig := pow(maxf(0.0, sin(t * 0.58 + 1.4)), 12.0) * 2.15
	_barnaby_sprite.rotation_degrees.z = b_rock + b_jig
	_barnaby_sprite.rotation_degrees.y = sin(t * 0.68) * 1.8
	var b_br := sin(t * 1.78) * 0.010
	_barnaby_sprite.scale = Vector3(1.0 - b_br * 0.45, 1.0 + b_br, 1.0)
	# Exact rod tip pixel (812, 370) in 819x512 sprite (from_bottom=142, foot_cx=98.3) -> 3D world space!
	var px := _barnaby_sprite.pixel_size
	var tip_local := Vector3((812.0 - 98.3) * px, 142.0 * px, 0.0)
	var tip_w := _barnaby_sprite.to_global(tip_local)

	# Gentle natural river bobbing + occasional fish nibble dip!
	var nibble := maxf(0.0, sin(t * 0.65)) * maxf(0.0, sin(t * 9.5)) * 0.05
	var bob_y := _barnaby_bobber_base.y + sin(t * 2.6) * 0.025 - nibble
	var bob_x := _barnaby_bobber_base.x + sin(t * 1.1) * 0.04
	var bob_z := _barnaby_bobber_base.z + cos(t * 1.3) * 0.03
	var bob_pos := Vector3(bob_x, bob_y, bob_z)
	_barnaby_bobber.global_position = bob_pos

	# Draw crisp thin 2-triangle ribbon fishing line with natural gentle catenary sag from rod tip to bobber!
	_barnaby_line_mesh.clear_surfaces()
	_barnaby_line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var segs := 8
	var half_thick := 0.011
	var p0 := tip_w
	var p1 := bob_pos + Vector3(0.0, 0.07, 0.0)
	for s_i in range(segs + 1):
		var u := float(s_i) / float(segs)
		var pt := p0.lerp(p1, u)
		pt.y -= sin(u * PI) * 0.08 # Realistic gentle fishing-line slack curve!
		_barnaby_line_mesh.surface_add_vertex(pt + Vector3(-half_thick, 0.0, 0.0))
		_barnaby_line_mesh.surface_add_vertex(pt + Vector3(half_thick, 0.0, 0.0))
	_barnaby_line_mesh.surface_end()

	if _barnaby_ripple != null:
		var rc := fposmod(t * 0.65, 1.0)
		var rs := 0.65 + rc * 1.65
		_barnaby_ripple.global_position = Vector3(bob_x, -0.555, bob_z)
		_barnaby_ripple.scale = Vector3(rs, 0.16, rs)
		var rmat := _barnaby_ripple.material_override as StandardMaterial3D
		if rmat != null:
			rmat.albedo_color.a = (1.0 - rc) * 0.58

func _on_interactable_clicked(target: Dictionary) -> void:
	if bool(target.get("is_quest_objective", false)) or str(target.get("kind", "")) in ["garrick_woodpile", "brass_reel_pickup"]:
		_play_quest_objective_click_fx(target)
		_on_quest_objective_clicked_hook(target)
		return
	if str(target.get("kind", "")) != "npc":
		return
	var tid: String = str(target.get("id", ""))
	for ag in _npc_agents:
		if str(ag["id"]) == tid:
			# Instantly light up the clicked NPC for ~0.5s AND pause roaming so the player walks right up to them!
			ag["highlight_timer"] = 0.52
			ag["wait_timer"] = maxf(float(ag["wait_timer"]), 3.5)
			break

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
		"pos_xz": Vector2(-4.5, -13.2),
		"walk_xz": Vector2(-4.5, -11.4),
		"ring_xz": Vector2(-4.5, -13.2),
		"click_radius": 1.8,
	})

	# 4A. Choppable Woodcutting Timber Trees FIRST so harvest plants & ore veins NEVER spawn hidden behind any tree canopy!
	_init_woodcutting_trees()

	# 4B. Harvestable Fruit Trees, Berry Bushes, Mushrooms & Herbs (100% clear of tree/building occlusion!)
	_init_harvesting_nodes()
	_init_mining_spots()
	_init_village_cooking_campfire()

	# 5. Dynamic Rippling River Fishing Spots (3-5 active at once, each lasting 5-10 minutes!)
	_init_dynamic_fishing_spots()

	# 6. Angler Barnaby's Lost Brass Fishing Reel (appears across the bridge once Barnaby gives his Rod Quest!)
	_sync_brass_reel_quest_prop()

func _on_quest_objective_clicked_hook(target: Dictionary) -> void:
	if str(target.get("kind", "")) == "sunmeadow_windmill":
		_windmill_click_pulse = 1.0

func _play_quest_objective_click_fx(target: Dictionary) -> void:
	# Universal tactile lock-on feedback for ANY clickable world quest objective (chime + golden flash + expanding ripple + sparks!)
	AudioManager.quest_objective_click()
	var fx_pos := Vector3.ZERO
	if target.has("fx_world_pos") and target["fx_world_pos"] is Vector3:
		fx_pos = target["fx_world_pos"]
	else:
		var pxz: Vector2 = target.get("pos_xz", Vector2.ZERO)
		fx_pos = Vector3(pxz.x, _sample_ground_y(pxz.x, pxz.y) + 0.22, pxz.y)
	var is_upright := bool(target.get("fx_upright", false))

	var fx_root := Node3D.new()
	fx_root.name = "QuestObjectiveClickFX"
	fx_root.position = fx_pos
	add_child(fx_root)

	# 1. Expanding white-gold confirmation ripple ring right off the clicked objective!
	var rip_m := TorusMesh.new()
	rip_m.inner_radius = 0.36
	rip_m.outer_radius = 0.46
	rip_m.rings = 24
	rip_m.ring_segments = 10
	var rip_mat := StandardMaterial3D.new()
	rip_mat.albedo_color = Color(1.0, 0.97, 0.72, 0.95)
	rip_mat.emission_enabled = true
	rip_mat.emission = Color(1.0, 0.92, 0.45)
	rip_mat.emission_energy_multiplier = 3.6
	rip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rip_mat.render_priority = 6
	rip_m.material = rip_mat
	var rip := MeshInstance3D.new()
	rip.mesh = rip_m
	if is_upright:
		rip.rotation_degrees = Vector3(72.0, 0.0, 0.0)
		rip.position = Vector3(0.0, 0.0, 0.08)
	else:
		rip.position = Vector3(0.0, 0.04, 0.0)
	rip.scale = Vector3(0.85, 1.0, 0.85)
	fx_root.add_child(rip)

	# 2. Bright warm golden confirmation flash light illuminating the objective!
	var flash_lt := OmniLight3D.new()
	flash_lt.light_color = Color(1.0, 0.94, 0.56)
	flash_lt.light_energy = 4.4
	flash_lt.omni_range = 3.8
	flash_lt.position = Vector3(0.0, 0.12, 0.45 if is_upright else 0.12)
	flash_lt.shadow_enabled = false
	fx_root.add_child(flash_lt)

	# 3. Crisp burst of 12 bright golden sparks popping off the clicked objective!
	var burst := CPUParticles3D.new()
	burst.amount = 12
	burst.lifetime = 0.52
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 0.30
	burst.direction = Vector3(0.0, 1.0, 0.25 if is_upright else 0.0).normalized()
	burst.spread = 52.0
	burst.initial_velocity_min = 1.15
	burst.initial_velocity_max = 2.35
	burst.gravity = Vector3(0.0, -2.4, 0.0)
	var sm := SphereMesh.new(); sm.radius = 0.06; sm.height = 0.12
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.98, 0.72, 1.0)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.90, 0.36)
	smat.emission_energy_multiplier = 3.2
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = smat
	burst.mesh = sm
	fx_root.add_child(burst)
	burst.emitting = true

	var tw := create_tween().set_parallel(true)
	tw.tween_property(rip, "scale", Vector3(2.35, 1.0, 2.35), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(rip_mat, "albedo_color:a", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(flash_lt, "light_energy", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.68).timeout.connect(func():
		if is_instance_valid(fx_root):
			fx_root.queue_free()
	)

func _sync_brass_reel_quest_prop() -> void:
	var should_show := bool(GameState.flags.get("barnaby_rod_quest_started", false)) and not bool(GameState.flags.get("found_brass_reel", false)) and not GameState.has_any_fishing_rod()
	if not should_show:
		if _brass_reel_node != null and is_instance_valid(_brass_reel_node):
			_brass_reel_node.queue_free()
			_brass_reel_node = null
		var kept: Array[Dictionary] = []
		for it in player.interactables:
			if str(it.get("kind", "")) != "brass_reel_pickup":
				kept.append(it)
		player.interactables = kept
		return

	if _brass_reel_node == null or not is_instance_valid(_brass_reel_node):
		var rxz := Vector2(8.6, 18.8)
		var ry := _sample_ground_y(rxz.x, rxz.y)
		_brass_reel_node = Node3D.new()
		_brass_reel_node.name = "BrassReelPickup"
		_brass_reel_node.position = Vector3(rxz.x, ry, rxz.y)
		add_child(_brass_reel_node)

		# Grounded ContactAO shadow so the Heirloom Brass Reel rests naturally in the meadow grass!
		var ao := MeshInstance3D.new()
		ao.name = "BrassReelAO"
		var aom := PlaneMesh.new()
		aom.size = Vector2(0.76, 0.44)
		ao.mesh = aom
		var aomat := StandardMaterial3D.new()
		aomat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		aomat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		aomat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		aomat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		aomat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = aomat
		ao.position = Vector3(0.0, 0.02, 0.0)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_brass_reel_node.add_child(ao)

		# Crisp hand-drawn antique Heirloom Brass Reel sprite resting on the grass!
		var reel_sp := Sprite3D.new()
		reel_sp.name = "BrassReelSprite"
		var rtex := GameState.load_crisp_tex("res://assets/sprites/item-brass_reel.png")
		if rtex != null:
			reel_sp.texture = rtex
			reel_sp.pixel_size = 0.68 / maxf(1.0, float(rtex.get_height()))
		reel_sp.centered = false
		if rtex != null:
			reel_sp.offset = Vector2(-float(rtex.get_width()) * 0.5, 0.0)
		reel_sp.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
		reel_sp.position = Vector3(0.0, 0.02, 0.0)
		reel_sp.shaded = true
		reel_sp.double_sided = true
		reel_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		reel_sp.alpha_scissor_threshold = 0.40
		reel_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		reel_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_brass_reel_node.add_child(reel_sp)

		# Subtle warm golden beacon ring + tiny occasional glint sparkle so players can spot it in the grass (never a giant glowing orb!)
		var ring_mi := MeshInstance3D.new()
		ring_mi.name = "BrassReelRing"
		var rm := TorusMesh.new()
		rm.inner_radius = 0.36
		rm.outer_radius = 0.42
		rm.rings = 24
		rm.ring_segments = 8
		ring_mi.mesh = rm
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.88, 0.38, 0.55)
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.84, 0.32)
		rmat.emission_energy_multiplier = 0.9
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		ring_mi.material_override = rmat
		ring_mi.position = Vector3(0.0, 0.03, 0.0)
		ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_brass_reel_node.add_child(ring_mi)

		var glint := CPUParticles3D.new()
		glint.name = "BrassReelGlint"
		glint.position = Vector3(0.0, 0.28, 0.04)
		glint.amount = 4
		glint.lifetime = 1.15
		glint.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		glint.emission_sphere_radius = 0.22
		glint.direction = Vector3(0.0, 1.0, 0.0)
		glint.spread = 35.0
		glint.initial_velocity_min = 0.14
		glint.initial_velocity_max = 0.32
		glint.gravity = Vector3.ZERO
		var gm := SphereMesh.new()
		gm.radius = 0.025
		gm.height = 0.05
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(1.0, 0.96, 0.72, 0.92)
		gmat.emission_enabled = true
		gmat.emission = Color(1.0, 0.88, 0.42)
		gmat.emission_energy_multiplier = 1.5
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gm.material = gmat
		glint.mesh = gm
		_brass_reel_node.add_child(glint)

		player.interactables.append({
			"kind": "brass_reel_pickup",
			"id": "brass_reel_pickup",
			"is_quest_objective": true,
			"fx_world_pos": Vector3(rxz.x, ry + 0.22, rxz.y),
			"fx_upright": false,
			"label": "Pick up Heirloom Brass Fishing Reel",
			"pos_xz": rxz,
			"walk_xz": rxz + Vector2(0.0, 1.15),
			"ring_xz": rxz,
			"click_radius": 1.8,
		})

func _on_player_interact(target: Dictionary) -> void:
	var kind: String = str(target.get("kind", ""))
	match kind:
		"door":
			if _cook_active:
				_stop_cooking()
			if _stoke_active:
				_stop_stoking()
			AudioManager.door_creak()
			var d: Dictionary = target["door_data"]
			GameState.clear_active_player()
			GameState.current_interior_id = str(d["id"])
			var ex: Vector2 = d["exit_xz"]
			GameState.return_world_pos = Vector3(ex.x, _sample_ground_y(ex.x, ex.y) + 0.12, ex.y)
			GameState.has_saved_world_pos = true
			GameState.has_saved_interior_pos = false
			GameState.saved_interior_floor = 1
			GameState.save_game()
			_enter_interior_instant()

		"npc":
			var nd: Dictionary = target["npc_data"]
			_talking_npc_id = str(nd["id"])
			# Mutual face-to-face greeting: NPC stops, switches to idle facing Warden M1, and Warden M1 faces NPC!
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
			var btns: Array[Dictionary] = []
			var portrait_path: String = str(nd.get("portrait", nd.get("sprite", "")))

			if str(nd["id"]) == "scout_lena":
				if not GameState.starter_chosen:
					lines_arr = [
						"Welcome to Sunmeadow Village, %s! The cobbled Market Square is the heart of our valley." % GameState.player_name,
						"If you haven't bonded with your first Wildkin yet, head up the northwest cobblestone path to the Warden's Guildhall. Guildmaster Aldric is waiting inside!",
					]
				else:
					var comp_name := str(GameState.SPECIES_DB.get(GameState.starter_species, {}).get("name", "Wildkin"))
					lines_arr = [
						"Look at your %s trotting right beside you, %s — you two already look like true Wardens!" % [comp_name, GameState.player_name],
						"Before venturing past the valley, check in with Sunmeadow's craft mentors — Herbalist Fern (east cottage), Grandma Maren (west hearth kitchen), Angler Barnaby by the river, Old Garrick west in Willowmist, and Huntsman Dain north in Whispering Timberland!",
					]
			elif str(nd["id"]) == "forager_tobias":
				var f_stg := int(GameState.flags.get("fern_harv_stage", 0))
				if not GameState.is_skill_unlocked("harvesting"):
					if f_stg == 1 or f_stg == 2:
						lines_arr = [
							"Hey, I spot Herbalist Fern's Flint Sickle on your belt, %s! Looks like she's putting you through her Forager Trial!" % GameState.player_name,
							"There's a plump Wild Berry Bush right down this path by the cottages and more tucked along the eastern woods — gather 3 fresh Sunberries and bring them back inside Herbalist Fern's Cottage!",
						]
					else:
						lines_arr = [
							"Morning, %s! I'm Tobias — I spend my days wandering from the Sunapple tree past the beehives and out into the eastern woods foraging wild sunberries, herbs, and mushrooms." % GameState.player_name,
							"Solara's meadows are full of useful plants, but tugging them bare-handed ruins the stems! If you want to learn proper Harvesting and earn your first Forager's Sickle, head right inside Herbalist Fern's Cottage just east of the beehives — Fern's the finest herbalist in the valley!",
						]
				else:
					lines_arr = [
						"Good to see another proper forager working the glades, %s! Keep an eye on the eastern woods behind the cottages — Woodland Chanterelles open up at Harvesting Lv.12 and fragrant Silvermint at Lv.25." % GameState.player_name,
						"Don't forget to drop back inside Herbalist Fern's Cottage each day for her Daily Foraging Orders — she pays great Gold and Harvesting XP for fresh baskets!",
					]
					_prepend_rain_dialogue("forager_tobias", lines_arr)
				hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
				return
			elif str(nd["id"]) == "angler_barnaby":
				if not GameState.starter_chosen and not GameState.has_any_fishing_rod():
					lines_arr = [
						"Howdy, %s! Fine afternoon down by Sunmeadow River, isn't it?" % GameState.player_name,
						"You'll need a proper Fishing Rod before casting out here. Head up to the Warden's Guildhall and bond with your first Wildkin Companion first — then swing back down and I'll set you on the path to earning your first Reed Fishing Rod!",
					]
				elif not GameState.has_any_fishing_rod():
					if bool(GameState.flags.get("found_brass_reel", false)):
						hud.play_cutscene("barnaby_fish_complete", func():
							GameState.consume_item("brass_reel", 1)
							if GameState.get_item_qty("reed_rod") <= 0:
								GameState.add_item("reed_rod", 1)
							GameState.add_item("river_worm", 5)
							GameState.flags["earned_fishing_rod"] = true
							GameState.flags["fishing_unlocked"] = true
							if GameState.skills.has("fishing"):
								GameState.skills["fishing"]["unlocked"] = true
								GameState.skills["fishing"]["level"] = maxi(1, int(GameState.skills["fishing"].get("level", 1)))
							GameState.save_game()
							GameState.state_changed.emit()
							_sync_brass_reel_quest_prop()
							_sync_barnaby_quest_marker()
							hud.show_toast("FISHING UNLOCKED! Angler Barnaby gifted you the Reed Fishing Rod & 5 River Worms — Fishing starts at Lv. 1!")
						)
						return
					elif bool(GameState.flags.get("barnaby_rod_quest_started", false)):
						lines_arr = [
							"Still looking for my Heirloom Brass Reel? I dropped it near the southern riverbank grass just across the wooden bridge!",
							"Bring it back to me and I'll gift you your very own Reed Fishing Rod and starter River Worms!",
						]
					else:
						hud.play_cutscene("barnaby_fish_intro", func():
							GameState.flags["barnaby_rod_quest_started"] = true
							GameState.save_game()
							GameState.state_changed.emit()
							_sync_brass_reel_quest_prop()
							_sync_barnaby_quest_marker()
							hud.show_toast("Quest Started: Find Angler Barnaby's Heirloom Brass Reel across the wooden bridge on the south riverbank!")
						)
						return
				else:
					var best_rod := GameState.get_best_fishing_rod()
					var f_lvl := int(GameState.skills["fishing"]["level"])
					lines_arr = [
						"Good to see you back at the bend, %s! You're fishing at Lv.%d with your %s." % [GameState.player_name, f_lvl, str(best_rod.get("name", "Reed Fishing Rod"))],
						"Whenever you're ready for a stronger Fishing Rod, fresh Bait, or want to sell your catch or old rods, step right inside Merchant Corin's Hook & Line Tackle cottage behind me!",
					]
					_maybe_inject_lv99_mastery_cape("fishing", lines_arr, btns)
					_prepend_rain_dialogue("angler_barnaby", lines_arr)
				hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
				return

			# Starting Questline — Chapter 1: Shadows on the Border (Route 1 Trailwarden Bram & Hunters' Camp!)
			if str(nd["id"]) == "trailwarden_bram" and GameState.starter_chosen and not bool(GameState.flags.get("warned_bram_r1", false)):
				GameState.flags["warned_bram_r1"] = true
				GameState.add_item("herb_tonic", 2)
				GameState.save_game()
				GameState.state_changed.emit()
				lines_arr = [
					"Hold on, %s — Commander Vex actually stepped into Sunmeadow's Guildhall through a rift?! No wonder the birds went dead quiet an hour ago!" % GameState.player_name,
					"You did right coming straight up here. I spotted two dark-cloaked scouts skirting the northern tree line just east of the bend — they weren't locals, and they were carrying humming crystal gear.",
					"Take these two Herb Tonics for your Wildkin. Follow the trail northeast to the Hunters' Camp and warn Huntsman Dain and Scout Kestrel — if those scouts left tracks toward the Northern Pass, Dain will already be on them.",
				]
				hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns, func():
					hud.show_item_received("herb_tonic", 2, "Received 2× Herb Tonic! Main Quest Updated: Warn Huntsman Dain at the NE Hunters' Camp!")
				)
				return

			if str(nd["id"]) == "camp_prospector_dain" and bool(GameState.flags.get("warned_bram_r1", false)) and not bool(GameState.flags.get("checked_hunters_camp_r1", false)):
				GameState.flags["checked_hunters_camp_r1"] = true
				GameState.flags["mina_pass_stage"] = 1
				GameState.add_item("aether_prism", 3)
				GameState.save_game()
				GameState.state_changed.emit()
				var ready_pass := GameState.is_party_ready_for_northern_pass()
				lines_arr = [
					"Guildmaster Aldric sent you? Good timing, %s — we saw those cloaked Syndicate scouts cutting past the ridge at dawn. They spooked every deer herd halfway up toward the Northern Pass!" % GameState.player_name,
					"Kestrel found a charred Syndicate prism casing dropped along the northern mud track — looks like they're setting up a watchpost right where the road leaves Whispering Timberland.",
					"Funny thing too... right before they passed through, a tall, quiet silver-bearded traveler walked past the pond asking strange questions about an old unmarked stone. Here — take 3 spare Aether Prisms!",
					(
						"Your Wildkin already looks battle-tested! Whenever you're ready to move on those scouts, speak to me again and I'll send Ranger Mina ahead up the north trail to scout their watchpost!"
						if ready_pass else
						"Taking a look at your Wildkin there... they've got real spark, but you're going to want to train up your team of Wildkin a little more in the tall grass before we move on that pass. Come speak to me once they're stronger, and I'll send Ranger Mina ahead to scout!"
					),
				]
				hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns, func():
					var toast_s := (
						"Received 3× Aether Prism! Speak to Huntsman Dain when you're ready to send Ranger Mina ahead!"
						if ready_pass else
						"Received 3× Aether Prism! Main Quest Updated: Train a Wildkin to Lv. 5 (check your Quest Journal), then return to Huntsman Dain!"
					)
					hud.show_item_received("aether_prism", 3, toast_s)
				)
				return

			# Ranger Mina & Northern Pass Cloaked Syndicate Scouts (Chapter 1 Main Story!)
			if str(nd["id"]) in ["syndicate_scout_vane", "syndicate_scout_nyx"]:
				if GameState.get_mina_pass_stage() == 2:
					_trigger_northern_pass_ambush()
				return

			if str(nd["id"]) == "camp_cook_mina":
				var mp_m := GameState.get_mina_pass_stage()
				if mp_m == 2:
					_trigger_northern_pass_ambush()
					return
				elif mp_m == 1:
					lines_arr = [
						"Huntsman Dain told me about those cloaked Syndicate scouts up by the Northern Pass, %s." % GameState.player_name,
						"Take your time training up your team of Wildkin — the second you tell Dain you're ready, I'll grab my pack and scout straight up the north trail ahead of you!",
					]
					hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
					return
				elif mp_m >= 3:
					lines_arr = [
						"Still can't believe how cleanly your Wildkin sent those Syndicate scouts running at the Northern Pass, %s! My partners and I owe you a huge one." % GameState.player_name,
						"Whenever you want to keep your team of Wildkin sharp before heading deeper into Solara, I'm always up for a friendly Ranger spar!",
					]
					btns.append({
						"label": "Friendly Spar with Ranger Mina",
						"color": Color(0.22, 0.48, 0.28),
						"callback": func():
							hud.start_trainer_team_battle("Ranger Mina", [
								{"species": "twigsprout", "level": 5},
								{"species": "peepchick", "level": 6},
							], 75, func(won: bool):
								if won:
									hud.show_toast("Great spar with Ranger Mina! Your team of Wildkin is looking sharp! (+75 Gold)")
							)
					})
					_prepend_rain_dialogue("camp_cook_mina", lines_arr)
					hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
					return

			# Hunting Skill Unlock Quest & Main Story Priority — Huntsman Dain (NE Hunters' Camp in Whispering Timberland!)
			if str(nd["id"]) == "camp_prospector_dain":
				var mp_dain := GameState.get_mina_pass_stage()
				var dain_mina_note := ""
				if mp_dain == 3 and not bool(GameState.flags.get("mina_pass_reported_dain", false)):
					GameState.flags["mina_pass_reported_dain"] = true
					GameState.save_game()
					GameState.state_changed.emit()
					dain_mina_note = "Mina made it back safe and told me everything, %s! Backing her up and driving two Syndicate scouts clean off the Northern Pass — you and your Wildkin have got real grit!" % GameState.player_name
				if mp_dain == 1:
					var secondary_lbl := "Learn Hunting (Dain's Bow Trial)" if int(GameState.flags.get("dain_hunt_stage", 0)) == 0 else "Hunting Orders & Camp Outfitter"
					if GameState.is_party_ready_for_northern_pass():
						lines_arr = [
							"Your team of Wildkin looks sharp and ready, %s. Say the word and I'll send Ranger Mina up the north trail through the North Gate to scout those Syndicate scouts in the Verdant Highlands." % GameState.player_name,
							"Are you ready to move out?",
						]
						btns.append({
							"label": "We're Ready — Send Ranger Mina Ahead",
							"color": Color(0.64, 0.42, 0.10),
							"callback": func(): _trigger_mina_pass_dispatch(),
						})
					else:
						lines_arr = [
							"Taking a look at your Wildkin, %s — they've got real spark, but you're going to want to train a little more in the tall grass before moving on those Syndicate scouts beyond the Northern Pass." % GameState.player_name,
							"Come back and speak to me once they've grown stronger, and I'll send Ranger Mina ahead to scout!",
						]
					btns.append({
						"label": secondary_lbl,
						"color": Color(0.24, 0.34, 0.46),
						"callback": func(): _open_dain_hunting_menu(nd, portrait_path, ""),
					})
					hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
					return
				elif mp_dain == 2:
					var secondary_lbl_2 := "Learn Hunting (Dain's Bow Trial)" if int(GameState.flags.get("dain_hunt_stage", 0)) == 0 else "Hunting Orders & Camp Outfitter"
					lines_arr = [
						"Ranger Mina's already headed up through the North Archway Gate into the Verdant Highlands, %s! Follow the dirt trail straight north and back her up before those cloaked Syndicate scouts corner her!" % GameState.player_name,
						"Once you've driven those scouts off and made sure Mina's safe, come back and let me know what you found.",
					]
					btns.append({
						"label": secondary_lbl_2,
						"color": Color(0.24, 0.34, 0.46),
						"callback": func(): _open_dain_hunting_menu(nd, portrait_path, ""),
					})
					hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
					return
				_open_dain_hunting_menu(nd, portrait_path, dain_mina_note)
				return

			# Emberkeeper Torin — Route 3 Kindling Master (Seated by Campfire!) + Firestriker Outfitter Shop!
			if str(nd["id"]) == "emberkeeper_torin":
				var ts := int(GameState.flags.get("torin_kindling_stage", 0))
				var torin_shop_btn := {
					"label": "Browse Torin's Firestrikers",
					"color": Color(0.56, 0.28, 0.10),
					"callback": func(): hud.open_shop_modal("Emberkeeper Torin's Firestrikers", [
						"iron_strike_steel", "brass_tinderbox", "spark_wheel_striker",
						"stormflint_igniter", "emberglass_sun_lens", "solara_hearthstone"
					]),
				}
				if ts == 0:
					hud.play_cutscene("torin_kindling_intro", func():
						GameState.flags["torin_kindling_stage"] = 1
						if GameState.get_item_qty("flint_dry_moss") <= 0:
							GameState.add_item("flint_dry_moss", 1)
						if GameState.get_item_qty("birch_logs") < 2:
							GameState.add_item("birch_logs", 2)
						GameState.save_game()
						GameState.state_changed.emit()
						AudioManager.item_received()
						hud.show_toast("Kindling Trial Started! Open your Bag and click 'Light Fire' on your Birch Logs!")
					)
					return
				elif ts == 1:
					var gave_spare := false
					if GameState.get_item_qty("flint_dry_moss") <= 0:
						GameState.add_item("flint_dry_moss", 1)
						gave_spare = true
					if GameState.get_item_qty("birch_logs") < 1:
						GameState.add_item("birch_logs", 2)
						gave_spare = true
					if gave_spare:
						GameState.save_game()
						GameState.state_changed.emit()
					lines_arr = [
						"Go on and test that Flint & Dry Moss, %s! Open your Bag, click your Birch Logs, and strike a fresh campfire right out here in the clearing." % GameState.player_name,
						"Once it catches flame, come right back over and tell me how it felt!" + (" (Tossed a couple spare logs in your pack just in case!)" if gave_spare else ""),
					]
				elif ts == 2:
					hud.play_cutscene("torin_kindling_complete", func():
						GameState.flags["torin_kindling_stage"] = 3
						GameState.flags["kindling_unlocked"] = true
						if GameState.skills.has("kindling"):
							GameState.skills["kindling"]["unlocked"] = true
							GameState.skills["kindling"]["level"] = maxi(1, int(GameState.skills["kindling"].get("level", 1)))
						GameState.skill_unlocked.emit("kindling")
						GameState.save_game()
						GameState.state_changed.emit()
						AudioManager.level_up()
						hud.show_toast("KINDLING UNLOCKED! Starts at Lv. 1 — Upgrade Firestrikers with Emberkeeper Torin!")
					)
					return
				else:
					var k_lvl := int(GameState.skills.get("kindling", {}).get("level", 1))
					lines_arr = [
						"Good to see the embers treating you well, %s! You're tending fires at Kindling Lv.%d." % [GameState.player_name, k_lvl],
						"Remember: stoking a lit fire with matching timber is much quicker than striking a brand-new blaze — and higher Firestrikers cut ignition time way down!",
					]
					btns.append(torin_shop_btn)
					_maybe_inject_lv99_mastery_cape("kindling", lines_arr, btns)
					_prepend_rain_dialogue("emberkeeper_torin", lines_arr)
				hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
				return

			# Mid-mission Trailwarden Bram reminders while the Northern Pass sequence is still underway
			if str(nd["id"]) == "trailwarden_bram" and bool(GameState.flags.get("warned_bram_r1", false)) and GameState.get_mina_pass_stage() < 3:
				var mp_b := GameState.get_mina_pass_stage()
				if mp_b == 2:
					lines_arr = [
						"Ranger Mina just hurried past heading north toward the Northern Pass, %s! Get up the trail and back her up before those Syndicate scouts corner her!" % GameState.player_name,
					]
				elif mp_b == 1:
					lines_arr = [
						"Good, you checked in with Huntsman Dain! Train up your team of Wildkin along the glades, then let Dain know when you're ready to send Ranger Mina up toward the Northern Pass." ,
					]
				else:
					lines_arr = [
						"Follow the dirt trail northeast to the Hunters' Camp and warn Huntsman Dain right away, %s — those dark-cloaked scouts were headed straight for the Northern Pass!" % GameState.player_name,
					]
				hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
				return

			# Townsfolk & Route NPC Trainer Challengers -> Favor Quests -> 24h +1-Level Rematches!
			var cid := str(nd["id"])
			var bram_locked := (cid == "trailwarden_bram" and GameState.get_mina_pass_stage() < 3)
			if not bram_locked and GameState.TRAINER_CHALLENGER_DB.has(cid) and GameState.starter_chosen and not GameState.party.is_empty():
				if _open_challenger_npc_dialogue(cid, nd, portrait_path):
					return

			if str(nd["id"]) == "carpenter_rowan" and int(GameState.flags.get("pip_mill_stage", 0)) == 1:
				lines_arr = [
					"Aha — Miller Pip's drive pin sheared clean off, did it? I warned him that old pine peg wouldn't survive another harvest breeze!",
					"Here you go, %s — one hand-turned Seasoned Oak Mill Pin, fresh off my lathe. Step right inside the Sunmeadow Windmill just east of here and slot it into the stone gristmill!" % GameState.player_name,
				]
				# Wait until AFTER the player finishes Rowan's dialogue before giving the pin & showing the Windmill door marker!
				hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, [], func():
					if int(GameState.flags.get("pip_mill_stage", 0)) == 1:
						GameState.flags["pip_mill_stage"] = 2
						GameState.add_item("oak_mill_pin", 1)
						GameState.save_game()
						GameState.state_changed.emit()
						AudioManager.item_received()
						hud.show_toast("Received Seasoned Oak Mill Pin! Step inside the Sunmeadow Windmill to fit it into the gristmill.")
				)
				return
			else:
				for ln in nd["lines"]:
					lines_arr.append(str(ln))
			var shop_type: String = str(nd.get("shop", ""))
			if shop_type == "market_grocer":
				btns.append({"label": "Browse Claire's Produce & Buckets", "callback": func(): hud.open_shop_modal("Grocer Claire's Produce & Buckets", ["wooden_bucket", "crisp_sunapple", "blossom_peach", "sunberries"])})
			elif shop_type == "herb_stall":
				var bram_stock: Array[String] = ["herb_tonic", "super_tonic", "aether_ether", "solara_elixir"]
				for sk in GameState.HARVESTING_SICKLE_TIERS:
					var sid: String = str(sk["id"])
					if int(sk["price"]) > 0:
						bram_stock.append(sid)
				btns.append({"label": "Browse Bram's Sickles & Remedies", "callback": func(): hud.open_shop_modal("Herbalist Bram's Sickles & Remedies", bram_stock)})
			elif shop_type == "timber_axes":
				var axe_stock: Array[String] = []
				for ax in GameState.WOODCUTTING_AXE_TIERS:
					var aid: String = str(ax["id"])
					if int(ax["price"]) > 0:
						axe_stock.append(aid)
				btns.append({"label": "Rowan's Timber & Axe Workshop", "callback": func(): hud.open_shop_modal("Rowan's Timber & Axe Workshop", axe_stock)})
			elif shop_type == "bags_belts":
				btns.append({
					"label": "Browse Galen's Bags & Tool Belts",
					"color": Color(0.20, 0.48, 0.26),
					"callback": func(): hud.open_shop_modal("Outfitter Galen's Bags & Tool Belts", [
						"tool_belt_2", "tool_belt_3", "tool_belt_4", "tool_belt_5",
						"bag_satchel_24", "bag_rucksack_36", "bag_wayfarer_52", "bag_expedition_75", "bag_solara_110",
					]),
				})
			_prepend_rain_dialogue(str(nd["id"]), lines_arr)
			hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)

		"brass_reel_pickup":
			AudioManager.item_received()
			GameState.flags["found_brass_reel"] = true
			GameState.add_item("brass_reel", 1)
			GameState.save_game()
			GameState.state_changed.emit()
			_sync_brass_reel_quest_prop()
			hud.show_toast("Found Angler Barnaby's Heirloom Brass Reel! Bring it back to him at the West Riverbank.")

		"rare_world_book":
			var bid := str(target.get("book_id", ""))
			var bnode: Node3D = target.get("node_ref", null)
			if not bid.is_empty() and GameState.BOOKS_DB.has(bid):
				if not GameState.can_add_item(bid, 1):
					hud.show_toast("Your bag is full (%d/%d slots)! Free a slot to pick up this rare book." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
					return
				AudioManager.item_received()
				GameState.add_item(bid, 1)
				GameState.unlock_book(bid)
				GameState.save_game()
				GameState.state_changed.emit()
				if bnode != null and is_instance_valid(bnode):
					bnode.queue_free()
				var kept_b: Array[Dictionary] = []
				for it in player.interactables:
					if str(it.get("id", "")) != str(target.get("id", "")):
						kept_b.append(it)
				player.interactables = kept_b
				hud.show_toast("Found Rare Book: \"%s\"! Read it in your Bag, keep it, or sell it to Keeper Orin!" % str(GameState.BOOKS_DB[bid]["title"]))

		"garrick_woodpile":
			AudioManager.item_received()
			GameState.add_item("garrick_birch_bundle", 1)
			GameState.flags["garrick_wc_stage"] = 2
			GameState.save_game()
			GameState.state_changed.emit()
			_on_resume_from_interior_hook()
			hud.show_toast("Gathered Seasoned Birch Bundle! Bring it back inside Old Garrick's cabin.")

		"quest_board":
			hud.open_dialogue("Sunmeadow Daily Quest Board", [
				"Current Notice: %s" % GameState.get_active_quest_text(),
				"Daily Village Tasks (Coming Soon): Fresh River Trout for Baker Talia, Timber Harvest for Carpenter Rowan, and Rare Wildkin Sightings in the northern hills!",
			])

		"waystone":
			AudioManager.heal()
			GameState.return_world_pos = player.global_position
			var awakened_ws := GameState.get_awakened_waystones()
			if GameState.party.is_empty():
				GameState.save_game()
				hud.show_toast("The Sunmeadow Waystone hums softly — your journey has been saved!")
			else:
				GameState.heal_party_full()
				GameState.save_game()
				if awakened_ws.size() <= 1:
					hud.show_toast("The Sunmeadow Waystone hums warmly — your Wildkin are fully restored and your adventure is saved!")
				else:
					var ws_btns: Array = []
					for ws_d: Dictionary in awakened_ws:
						if str(ws_d["zone_id"]) == _get_zone_id():
							continue
						var wid: String = str(ws_d["id"])
						var wname: String = str(ws_d["name"])
						var cb_warp_sm := func():
							AudioManager.capture_success()
							GameState.fast_travel_to_waystone(wid)
						ws_btns.append({
							"label": "Fast-Travel -> %s" % wname,
							"color": Color(0.16, 0.50, 0.58),
							"callback": cb_warp_sm,
						})
					hud.open_dialogue(
						"Sunmeadow Solara Waystone",
						[
							"The Sunmeadow Waystone hums in warm harmonic resonance! Your Wildkin team is fully restored and your journey is saved.",
							"Its ancient runes pulse in sync with the Solara Waystones you have awakened across the Highlands. Where would you like to travel?"
						],
						"",
						ws_btns
					)

		"harvest_node":
			_start_harvesting_node(str(target.get("id", "")))

		"mining_vein":
			_start_mining_spot(str(target.get("id", "")))

		"hunting_trap":
			_on_collect_hunting_trap(str(target.get("id", "")))

		"hunting_loot_bag":
			_on_open_hunting_loot_bag(str(target.get("id", "")))

		"ground_book_drop":
			var drop_id := str(target.get("drop_id", ""))
			var gres := GameState.collect_ground_book_drop(drop_id)
			if bool(gres.get("ok", false)):
				AudioManager.capture_success()
				_sync_ground_book_drops()
				var b_title := str(gres.get("title", "Rare Tome"))
				var b_id := str(gres.get("book_id", ""))
				hud.open_dialogue(
					"Picked Up Rare Book!",
					[
						"You brushed off the leaves and tucked \"%s\" safely into your Bag!" % b_title,
						"Read it from Bag → Books to learn any hidden skill lore, or check if Keeper Orin is offering a Collector's Bounty for it!",
					],
					"",
					[
						{"label": "Read \"%s\" Now" % b_title, "color": Color(0.24, 0.38, 0.56), "callback": func(): hud.open_book_reader(b_id)},
					]
				)
			else:
				AudioManager.blip()
				hud.show_toast(str(gres.get("msg", "Your Bag is full!")))

		"wild_prey":
			_try_hunt_woodland_fauna(str(target.get("id", "")))

		"cooking_fire":
			_open_campfire_cooking(str(target.get("id", "")))

		"timber_tree":
			_start_woodcutting_tree(str(target.get("id", "")))

		"zone_gate":
			if not _can_pass_zone_gate(target):
				return
			var tz := str(target.get("target_zone", "route1_timberland"))
			var sp: Vector3 = target.get("spawn_pos", Vector3(0.2, 0.0, 41.2))
			var fc := str(target.get("facing", "north"))
			_transition_to_zone(tz, sp, fc)

		"village_pet":
			var pid := str(target.get("id", ""))
			for pet in _village_pets:
				if str(pet["id"]) == pid:
					var pxz_pet: Vector2 = pet["pos_xz"]
					var py_pet := _sample_ground_y(pxz_pet.x, pxz_pet.y)
					if player != null and target.has("walk_xz"):
						var pwxz: Vector2 = target["walk_xz"]
						player.global_position = Vector3(pwxz.x, _sample_ground_y(pwxz.x, pwxz.y), pwxz.y)
					if pid == "village_porch_cat":
						pet["petted_timer"] = 10.0
						pet["state"] = "happy"
						AudioManager.pet_purr()
						if player != null and player.has_method("set_petting_stance"):
							player.face_toward_xz(pxz_pet)
							_active_pet_anim = {"pet": pet, "mode": "head", "timer": 1.5, "elapsed": 0.0, "heart_t": 0.0, "target_pos": Vector3(pxz_pet.x, py_pet, pxz_pet.y)}
							player.set_petting_stance(true, Vector3(pxz_pet.x, py_pet, pxz_pet.y), 0.0)
						hud.show_toast("Cinnamon purrs warmly and leans right into your hand!")
					else:
						# Barley the Barn Dog: Click 1 = Bend over & pat head -> flops onto back for belly rub! Click 2 = Bend over & rub belly!
						var cur_st := str(pet.get("state", "nap"))
						var is_belly := (cur_st == "belly_up" or cur_st == "belly_rub")
						var mode := "belly" if is_belly else "head"
						pet["state"] = "belly_rub" if is_belly else "head_pat"
						pet["petted_timer"] = 2.1 if is_belly else 1.75
						pet["next_state"] = "sit_happy" if is_belly else "belly_up"
						AudioManager.pet_bark()
						if player != null and player.has_method("set_petting_stance"):
							player.face_toward_xz(pxz_pet)
							_active_pet_anim = {"pet": pet, "mode": mode, "timer": 2.0 if is_belly else 1.65, "elapsed": 0.0, "heart_t": 0.0, "target_pos": Vector3(pxz_pet.x, py_pet, pxz_pet.y)}
							player.set_petting_stance(true, Vector3(pxz_pet.x, py_pet, pxz_pet.y), 0.0)
						if is_belly:
							hud.show_toast("Barley kicks his paws in pure bliss as you rub his belly!")
						else:
							hud.show_toast("You pat Barley's head — he rolls playfully onto his back for a belly rub!")
					break

		"highland_ledger":
			if has_method("_on_interact_highland_ledger"):
				call("_on_interact_highland_ledger")

		"highland_shrine":
			if has_method("_on_interact_highland_shrine"):
				call("_on_interact_highland_shrine")

		"sunstone_cairn":
			if has_method("_on_interact_sunstone_cairn"):
				call("_on_interact_sunstone_cairn")

		"mossveil_sanctum":
			if has_method("_on_interact_mossveil_sanctum"):
				call("_on_interact_mossveil_sanctum")

		"route_sign":
			var sign_id := str(target.get("id", ""))
			var title := str(target.get("sign_title", "Trailhead Signpost"))
			if sign_id.ends_with("_stone_well"):
				var empty_cnt := GameState.get_item_qty("wooden_bucket")
				if empty_cnt <= 0:
					var has_full := GameState.get_item_qty("water_bucket") > 0
					var no_b_lines: Array[String] = [
						"I don't have an empty bucket to draw water here." if has_full else "I don't have a bucket to get water here.",
						"Grocer Claire at the Market Square stall sells sturdy Wooden Buckets — bring one back here anytime to draw fresh spring water for teas, broths, stews, and porridge!",
					]
					hud.open_dialogue(title, no_b_lines)
				else:
					GameState.consume_item("wooden_bucket", empty_cnt)
					GameState.add_item("water_bucket", empty_cnt)
					AudioManager.item_received()
					GameState.save_game()
					GameState.state_changed.emit()
					var s_plural := "s" if empty_cnt != 1 else ""
					hud.show_toast("Drew %d Bucket%s of Fresh Water from the %s!" % [empty_cnt, s_plural, title])
				return
			if _is_searchable_cart_id(sign_id):
				var sres := GameState.search_world_container_once(sign_id, 7, 12)
				var gn: Node3D = target.get("glint_node", null)
				if gn != null and is_instance_valid(gn):
					gn.queue_free()
					target["glint_node"] = null
				target["label"] = "Inspect %s" % title
				if bool(sres.get("ok", false)):
					var found_g := int(sres.get("gold", 0))
					AudioManager.item_received()
					if hud != null and hud.has_method("show_overhead_note"):
						hud.show_overhead_note("+%d Gold!" % found_g, Color(1.0, 0.88, 0.34))
					hud.show_toast("Searched %s and found %d Gold!" % [title, found_g])
					var search_lines: Array[String] = [
						"You search through the weathered crates and folded tarp in the %s and discover %d Gold tucked into a loose coin pouch!" % [title, found_g],
					]
					hud.open_dialogue(title, search_lines)
				else:
					var empty_lines: Array[String] = []
					for ln in target.get("sign_lines", []):
						empty_lines.append(str(ln))
					empty_lines.append("You've already searched this cart — nothing else of value remains inside.")
					hud.open_dialogue(title, empty_lines)
				return
			var lines_raw: Array = target.get("sign_lines", ["Follow the winding forest road."])
			var lines_typed: Array[String] = []
			for ln in lines_raw:
				lines_typed.append(str(ln))
			hud.open_dialogue(title, lines_typed)

		"sunmeadow_windmill":
			var pip_stg := int(GameState.flags.get("pip_mill_stage", 0))
			var mill_ready := pip_stg >= 4
			var w_lines: Array[String] = []
			var w_btns: Array[Dictionary] = []
			if not mill_ready:
				if pip_stg == 3:
					w_lines = [
						"The Stone Gristmill's drive pin sits snug and solid in the oak shaft, ready to grind fresh flour as soon as Miller Pip gives the word.",
						"Return to Miller Pip inside Miller Pip's Cottage across the river to complete his quest and unlock free milling!",
					]
				elif pip_stg == 2 and GameState.get_item_qty("oak_mill_pin") >= 1:
					w_lines = [
						"The great wooden sails turn overhead, but the stone hopper gear sits uncoupled — the old drive pin sheared right out of the axle slot.",
						"Carpenter Rowan's Seasoned Oak Mill Pin looks like an exact fit!",
					]
					w_btns.append({
						"label": "Fit Seasoned Oak Mill Pin & Repair Windmill",
						"color": Color(0.20, 0.50, 0.24),
						"callback": func():
							if not GameState.consume_item("oak_mill_pin", 1):
								return
							GameState.flags["pip_mill_stage"] = 3
							GameState.save_game()
							GameState.state_changed.emit()
							AudioManager.capture_success()
							_spawn_mill_flour_puff()
							hud.show_toast("Windmill Repaired! Return to Miller Pip across the river to complete his quest and unlock free milling!")
					})
				elif pip_stg == 1:
					w_lines = [
						"The Sunmeadow Windmill's stone hopper is jammed — its oak drive pin sheared clean off!",
						"Speak with Carpenter Rowan right outside his Timber Shed (just west of here) to get a replacement Seasoned Oak Mill Pin.",
					]
				else:
					w_lines = [
						"The Sunmeadow Windmill's canvas sails catch the valley breeze, but the stone hopper gear inside is jammed and won't turn.",
						"Talk to Miller Pip inside Miller Pip's Cottage across the river — he owns the mill and needs a hand repairing it!",
					]
				hud.open_dialogue("Sunmeadow Windmill", w_lines, "", w_btns)
			else:
				var wheat_qty := GameState.get_item_qty("golden_wheat")
				w_lines = [
					"The Sunmeadow Windmill hums smoothly as the valley breeze turns its great canvas sails, steadily grinding Golden Wheat into fresh flour (~2.8s per sheaf).",
				]
				if wheat_qty > 0:
					w_lines.append("You have %d× Golden Wheat in your pack! Feed the hopper to grind fresh Milled Wheat Flour for free." % wheat_qty)
					w_btns.append({
						"label": "Mill 1× Golden Wheat",
						"color": Color(0.24, 0.50, 0.24),
						"callback": func(): _start_windmill_milling(1),
					})
					if wheat_qty >= 5:
						w_btns.append({
							"label": "Mill 5× Golden Wheat",
							"color": Color(0.28, 0.44, 0.56),
							"callback": func(): _start_windmill_milling(5),
						})
					if wheat_qty >= 2:
						w_btns.append({
							"label": "Mill All (%d×) Wheat" % wheat_qty,
							"color": Color(0.56, 0.38, 0.14),
							"callback": func(): _start_windmill_milling(wheat_qty),
						})
				else:
					w_lines.append("Bring Golden Wheat from Miller Pip's Mill & Pantry across the river to grind fresh Milled Wheat Flour here for free!")
				hud.open_dialogue("Sunmeadow Windmill", w_lines, "", w_btns)

		"fishing":
			if not GameState.has_any_fishing_rod():
				if not GameState.starter_chosen:
					hud.show_toast("You need a Fishing Rod to fish here! Bond with your first Wildkin, then speak with Angler Barnaby.")
				elif bool(GameState.flags.get("found_brass_reel", false)):
					hud.show_toast("Bring the Heirloom Brass Reel back to Angler Barnaby to earn your Reed Fishing Rod!")
				elif bool(GameState.flags.get("barnaby_rod_quest_started", false)):
					hud.show_toast("Find Angler Barnaby's lost Brass Reel across the bridge first to earn your Fishing Rod!")
				else:
					hud.show_toast("You don't have a Fishing Rod yet! Speak with Angler Barnaby by the West Riverbank.")
				return
			if not GameState.is_fishing_rod_equipped():
				if GameState.auto_equip_belt_tool_for_kind("fishing_rod").is_empty():
					var belt_tip := " (or buy a Tool Belt from Outfitter Galen for quick-switching!)" if GameState.tool_belt_capacity <= 0 else " or pin it to your Tool Belt!"
					hud.show_toast("Equip a Fishing Rod from Bag -> Tools first%s" % belt_tip)
					return
			if _mill_active:
				_stop_windmill_milling()
			if not _active_chop_tree_id.is_empty():
				_stop_woodcutting()
			if not _active_harvest_node_id.is_empty():
				_stop_harvesting()
			if not _active_mining_spot_id.is_empty():
				_stop_mining()
			if _cook_active:
				_stop_cooking()
			if _stoke_active:
				_stop_stoking()
			var spot_xz: Vector2 = target["pos_xz"]
			var spot_water_y: float = float(target.get("water_y", -0.54))
			_player_fish_water_pos = Vector3(spot_xz.x, spot_water_y, spot_xz.y)
			_player_fish_spot_id = str(target.get("id", ""))
			player.set_fishing_stance(true, _player_fish_water_pos)
			hud.start_fishing_minigame(_player_fish_spot_id, str(target.get("label", "Sunmeadow River")), str(target.get("habitat", "river")))

func _on_plain_water_clicked(_hit_pos: Vector3) -> void:
	var water_word := "pond" if (pathfinder != null and str(pathfinder.get("water_kind")) == "pond") else "river"
	if not GameState.has_any_fishing_rod():
		hud.show_toast("Speak with Angler Barnaby on the West Riverbank in Sunmeadow Village to earn your first Fishing Rod.")
	elif not GameState.is_fishing_rod_equipped():
		hud.show_toast("Equip your Fishing Rod in hand and click an active rippling fishing spot in the %s!" % water_word)
	else:
		hud.show_toast("No fish schooling right here — look for active rippling fishing spots in the %s!" % water_word)

func _on_hud_fishing_state_changed(is_active: bool, phase: String, on_target: bool) -> void:
	_player_fish_active = is_active
	_player_fish_phase = phase
	_player_fish_on_target = on_target
	if not is_active:
		_player_fish_spot_id = ""
	if _player_fish_rig != null:
		_player_fish_rig.visible = is_active
	if not is_active and player != null and is_instance_valid(player):
		player.set_fishing_stance(false)

func _on_hud_fishing_catch_visual(item_or_species_id: String, is_wildkin: bool, is_trophy: bool) -> void:
	if player == null or not is_instance_valid(player):
		return
	# Each catch thins out the active fishing school (OSRS-style anti-AFK balance alongside the <3 min timer!)
	if not _player_fish_spot_id.is_empty():
		for sp in _dynamic_fish_spots:
			if str(sp.get("id", "")) == _player_fish_spot_id and bool(sp.get("active", false)):
				sp["time_left"] = maxf(0.0, float(sp.get("time_left", 0.0)) - randf_range(12.0, 20.0))
				break
	var start_w := _player_fish_water_pos + Vector3(0.0, 0.16, 0.0)
	var end_w := player.global_position + Vector3(0.0, 1.15, 0.0)
	var tex: Texture2D = null
	if is_wildkin:
		var sp_def: Dictionary = GameState.SPECIES_DB.get(item_or_species_id, {})
		tex = GameState.load_crisp_tex(str(sp_def.get("sprite", "res://assets/sprites/puddletad.png")))
	else:
		tex = GameState.get_item_icon(item_or_species_id)
	if tex == null:
		return

	# 1. Sparkling river splash burst right at the bobber!
	var splash := CPUParticles3D.new()
	splash.position = start_w
	splash.amount = 18 if (is_trophy or is_wildkin) else 12
	splash.lifetime = 0.72
	splash.one_shot = true
	splash.explosiveness = 0.88
	splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	splash.emission_sphere_radius = 0.22
	splash.direction = Vector3(0.0, 1.0, 0.0)
	splash.spread = 48.0
	splash.initial_velocity_min = 2.0
	splash.initial_velocity_max = 3.8
	splash.gravity = Vector3(0.0, -7.8, 0.0)
	var drop_m := SphereMesh.new()
	drop_m.radius = 0.075
	drop_m.height = 0.11
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(1.0, 0.90, 0.42, 0.94) if (is_trophy and not is_wildkin) else (Color(0.45, 0.92, 1.0, 0.95) if is_wildkin else Color(0.88, 0.97, 1.0, 0.92))
	drop_mat.emission_enabled = true
	drop_mat.emission = drop_mat.albedo_color
	drop_mat.emission_energy_multiplier = 0.85
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_m.material = drop_mat
	splash.mesh = drop_m
	add_child(splash)
	splash.emitting = true
	get_tree().create_timer(1.1).timeout.connect(func():
		if is_instance_valid(splash):
			splash.queue_free()
	)

	# 2. Crisp 3D painted fish / Water Wildkin leaping out of the ripples!
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.shaded = false
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.render_priority = 42
	var tex_h := maxf(32.0, float(tex.get_height()))
	var desired_h := (1.30 if is_wildkin else (1.18 if is_trophy else 0.96))
	spr.pixel_size = desired_h / tex_h
	spr.flip_h = (end_w.x < start_w.x)
	add_child(spr)
	spr.global_position = start_w

	var peek_and_dive := (is_wildkin and not is_trophy) # Surfaced without starter in party -> splash up & dive back!
	var dur := 1.05 if peek_and_dive else (0.70 if is_wildkin else 0.96)
	var peak_h := 1.65 if peek_and_dive else (1.85 if is_wildkin else 2.15)
	var tw := create_tween()
	tw.tween_method(func(u: float):
		if not is_instance_valid(spr):
			return
		var arc_y := sin(u * PI) * peak_h
		if peek_and_dive:
			var p := start_w + Vector3(sin(u * PI) * 0.28, arc_y, 0.0)
			spr.global_position = p
			spr.scale = Vector3.ONE * (0.65 + sin(u * PI) * 0.45)
			spr.modulate.a = clampf((1.0 - maxf(0.0, (u - 0.78) / 0.22)), 0.0, 1.0)
		elif is_wildkin:
			var p := start_w.lerp(start_w.lerp(end_w, 0.52), u)
			p.y += arc_y
			spr.global_position = p
			spr.scale = Vector3.ONE * (0.70 + sin(minf(1.0, u * 1.4) * PI * 0.5) * 0.48)
		else:
			var p := start_w.lerp(end_w, u)
			p.y += arc_y
			spr.global_position = p
			var wiggle := sin(u * 26.0) * 0.08
			var sc := 0.78 + sin(u * PI) * 0.34
			if u > 0.82:
				sc *= clampf((1.0 - u) / 0.18, 0.15, 1.0)
			spr.scale = Vector3(sc * (1.0 + wiggle), sc * (1.0 - wiggle * 0.5), 1.0)
	, 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if is_instance_valid(spr):
			spr.queue_free()
	)

func _build_player_fishing_rig() -> void:
	_player_fish_rig = Node3D.new()
	_player_fish_rig.name = "PlayerFishingRig"
	_player_fish_rig.visible = false
	add_child(_player_fish_rig)

	_player_line_mesh = ImmediateMesh.new()
	var line_mi := MeshInstance3D.new()
	line_mi.name = "PlayerFishingLine"
	line_mi.mesh = _player_line_mesh
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.95, 0.98, 1.0, 0.90)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	line_mi.material_override = lmat
	line_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_player_fish_rig.add_child(line_mi)

	_player_bobber = Node3D.new()
	_player_bobber.name = "PlayerFishingBobber"
	_player_fish_rig.add_child(_player_bobber)

	var top_b := MeshInstance3D.new()
	var ts := SphereMesh.new(); ts.radius = 0.085; ts.height = 0.14
	top_b.mesh = ts
	top_b.position = Vector3(0.0, 0.045, 0.0)
	var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.96, 0.22, 0.16); rmat.roughness = 0.32
	top_b.material_override = rmat
	_player_bobber.add_child(top_b)

	var bot_b := MeshInstance3D.new()
	var bs := SphereMesh.new(); bs.radius = 0.075; bs.height = 0.12
	bot_b.mesh = bs
	bot_b.position = Vector3(0.0, -0.025, 0.0)
	var wmat := StandardMaterial3D.new(); wmat.albedo_color = Color(0.98, 0.98, 0.96); wmat.roughness = 0.42
	bot_b.material_override = wmat
	_player_bobber.add_child(bot_b)

	_player_bobber_ripple = MeshInstance3D.new()
	var rt := TorusMesh.new(); rt.inner_radius = 0.16; rt.outer_radius = 0.22; rt.rings = 24; rt.ring_segments = 8
	_player_bobber_ripple.mesh = rt
	var rpmat := StandardMaterial3D.new()
	rpmat.albedo_color = Color(0.86, 0.96, 1.0, 0.58)
	rpmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rpmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_player_bobber_ripple.material_override = rpmat
	_player_bobber_ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_player_fish_rig.add_child(_player_bobber_ripple)

func _update_player_fishing_rig(t: float) -> void:
	if not _player_fish_active or _player_fish_rig == null or _player_line_mesh == null or player == null:
		return
	var tip_w: Vector3 = player.get_rod_tip_world_pos()
	var bob_base := _player_fish_water_pos
	var bob_offset := Vector3.ZERO
	if _player_fish_phase == "reeling":
		# Lively side-to-side tug & splash plunge while fighting the hooked fish!
		var tug := 0.22 if not _player_fish_on_target else 0.12
		bob_offset.x = sin(t * 11.5) * tug
		bob_offset.z = cos(t * 9.2) * tug * 0.7
		bob_offset.y = -0.055 + sin(t * 14.0) * 0.035
	else:
		bob_offset.y = sin(t * 2.8) * 0.028 - maxf(0.0, sin(t * 0.85) - 0.86) * 0.14
	var bob_w := bob_base + bob_offset
	_player_bobber.global_position = bob_w

	var rip_phase := fposmod(t * (1.25 if _player_fish_phase == "reeling" else 0.60), 1.0)
	_player_bobber_ripple.global_position = Vector3(bob_w.x, bob_base.y + 0.015, bob_w.z)
	_player_bobber_ripple.scale = Vector3(0.55 + rip_phase * 2.4, 0.05, 0.55 + rip_phase * 2.4)
	var rpmat := _player_bobber_ripple.material_override as StandardMaterial3D
	if rpmat != null:
		rpmat.albedo_color.a = (1.0 - rip_phase) * (0.68 if _player_fish_phase == "reeling" else 0.45)

	# Draw crisp taut catenary fishing line from exact rod tip -> floating bobber!
	_player_line_mesh.clear_surfaces()
	_player_line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 12
	var sag := 0.04 if _player_fish_phase == "reeling" else 0.12
	var prev_pt := tip_w
	for i in range(1, segs + 1):
		var u := float(i) / float(segs)
		var pt := tip_w.lerp(bob_w + Vector3(0.0, 0.06, 0.0), u)
		pt.y -= sin(u * PI) * sag
		var half_w := Vector3(0.013, 0.0, 0.008)
		_player_line_mesh.surface_add_vertex(prev_pt - half_w)
		_player_line_mesh.surface_add_vertex(prev_pt + half_w)
		_player_line_mesh.surface_add_vertex(pt + half_w)
		_player_line_mesh.surface_add_vertex(prev_pt - half_w)
		_player_line_mesh.surface_add_vertex(pt + half_w)
		_player_line_mesh.surface_add_vertex(pt - half_w)
		prev_pt = pt
	_player_line_mesh.surface_end()

var _fish_shimmer_tex: Texture2D = null

func _get_fish_shimmer_tex() -> Texture2D:
	if _fish_shimmer_tex != null:
		return _fish_shimmer_tex
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(sz * 0.5, sz * 0.5)
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(x, y) - c
			var r := p.length() / (sz * 0.5)
			if r >= 1.0:
				continue
			var ang := atan2(p.y, p.x)
			# Soft organic wavy water-disturbance ripples (broken wispy arcs, never solid bullseye rings!)
			var wave := sin(r * 16.0 + sin(ang * 3.0) * 1.4) * 0.5 + 0.5
			var arc_break := clampf(sin(ang * 2.0 + r * 5.0) * 0.55 + 0.55, 0.0, 1.0)
			var falloff := smoothstep(1.0, 0.25, r) * smoothstep(0.0, 0.16, r)
			var foam := pow(wave, 3.0) * arc_break * falloff * 0.42
			# Gentle central water-glint glow
			var glint := exp(-r * r * 7.5) * 0.18
			var a := clampf(foam + glint, 0.0, 0.52)
			img.set_pixel(x, y, Color(0.84, 0.96, 1.0, a))
	_fish_shimmer_tex = ImageTexture.create_from_image(img)
	return _fish_shimmer_tex

func _create_natural_fishing_spot_vfx(spot_root: Node3D) -> Dictionary:
	# 1. Subtle organic water-disturbance shimmer (soft wispy caustic ripples — ZERO thick cartoon white circles!)
	var shimmer1 := MeshInstance3D.new()
	var q1 := QuadMesh.new(); q1.size = Vector2(1.55, 1.25)
	shimmer1.mesh = q1
	shimmer1.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	shimmer1.position = Vector3(0.0, 0.025, 0.0)
	var sm1 := StandardMaterial3D.new()
	sm1.albedo_texture = _get_fish_shimmer_tex()
	sm1.albedo_color = Color(0.88, 0.98, 1.0, 0.55)
	sm1.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm1.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm1.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	shimmer1.material_override = sm1
	shimmer1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spot_root.add_child(shimmer1)

	var shimmer2 := MeshInstance3D.new()
	shimmer2.mesh = q1
	shimmer2.rotation_degrees = Vector3(-90.0, 62.0, 0.0)
	shimmer2.position = Vector3(0.08, 0.032, -0.05)
	var sm2 := sm1.duplicate() as StandardMaterial3D
	shimmer2.material_override = sm2
	shimmer2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spot_root.add_child(shimmer2)

	# 2. Natural rising water bubbles popping gently on the surface!
	var bubbles := CPUParticles3D.new()
	bubbles.amount = 14
	bubbles.lifetime = 1.35
	bubbles.preprocess = 0.6
	bubbles.randomness = 0.45
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.52
	bubbles.direction = Vector3(0.0, 1.0, 0.0)
	bubbles.spread = 22.0
	bubbles.initial_velocity_min = 0.22
	bubbles.initial_velocity_max = 0.48
	bubbles.gravity = Vector3(0.0, -0.35, 0.0)
	bubbles.scale_amount_min = 0.55
	bubbles.scale_amount_max = 1.25
	var bm := SphereMesh.new(); bm.radius = 0.048; bm.height = 0.096; bm.radial_segments = 10; bm.rings = 6
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.90, 0.98, 1.0, 0.78)
	bmat.emission_enabled = true; bmat.emission = Color(0.72, 0.94, 1.0); bmat.emission_energy_multiplier = 0.40
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = bmat
	bubbles.mesh = bm
	bubbles.position = Vector3(0.0, 0.02, 0.0)
	spot_root.add_child(bubbles)

	return {"ring1": shimmer1, "ring2": shimmer2, "splash": bubbles}

func _init_dynamic_fishing_spots() -> void:
	_dynamic_fish_spots.clear()
	var spots_root := Node3D.new()
	spots_root.name = "DynamicFishingSpots"
	add_child(spots_root)

	# 8 scenic candidate spots spanning Sunmeadow River (3-5 active at once, each stays 5-10 minutes!)
	var candidates: Array[Dictionary] = [
		{"id": "fish_west_bend",     "label": "Rippling Fishing Spot (West Bend)",        "x": -23.5, "side": "north"},
		{"id": "fish_barnaby_reach", "label": "Rippling Fishing Spot (Barnaby's Bend)",   "x": -16.8, "side": "north"},
		{"id": "fish_waystone_w",    "label": "Rippling Fishing Spot (Waystone West)",    "x": -5.6,  "side": "north"},
		{"id": "fish_waystone_bend", "label": "Rippling Fishing Spot (Waystone Bend)",    "x": -1.0,  "side": "north"},
		{"id": "fish_waystone_e",    "label": "Rippling Fishing Spot (Waystone East)",    "x": 5.4,   "side": "north"},
		{"id": "fish_south_meadow",  "label": "Rippling Fishing Spot (South Farm Shore)", "x": -3.8,  "side": "south"},
		{"id": "fish_east_creek",    "label": "Rippling Fishing Spot (East Bridge Bank)", "x": 17.5,  "side": "north"},
		{"id": "fish_far_east",      "label": "Rippling Fishing Spot (East Shallows)",    "x": 24.5,  "side": "north"},
	]

	for i in range(candidates.size()):
		var c: Dictionary = candidates[i]
		var wx: float = float(c["x"])
		var wz: float = pathfinder._river_z_at(wx)
		var water_pt := Vector3(wx, -0.54, wz)
		var side_hint := Vector3(wx, 0.0, wz - 6.0 if str(c["side"]) == "north" else wz + 6.0)
		var bank_pt: Vector3 = pathfinder.find_nearest_bank_point(side_hint, water_pt)

		var spot_root := Node3D.new()
		spot_root.name = str(c["id"])
		spot_root.position = Vector3(wx, -0.52, wz)
		spots_root.add_child(spot_root)

		var vfx := _create_natural_fishing_spot_vfx(spot_root)

		var inter := {
			"kind": "fishing",
			"id": str(c["id"]),
			"label": str(c["label"]),
			"habitat": "river",
			"pos_xz": Vector2(wx, wz),
			"walk_xz": Vector2(bank_pt.x, bank_pt.z),
			"ring_xz": Vector2(wx, wz),
			"click_radius": 2.35,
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
			"phase_offset": float(i) * 0.37,
			"leap_cd": randf_range(2.2, 6.8),
		})

	# Start with 4 active spots immediately (including Waystone Bend & Barnaby's Bend so players see them right away!)
	var initial_ids := ["fish_barnaby_reach", "fish_waystone_bend", "fish_waystone_e", "fish_east_creek"]
	for sp in _dynamic_fish_spots:
		var on := str(sp["id"]) in initial_ids
		_set_fish_spot_active(sp, on, randf_range(65.0, 175.0))

func _set_fish_spot_active(sp: Dictionary, active: bool, duration_sec: float = 120.0) -> void:
	sp["active"] = active
	sp["time_left"] = duration_sec if active else 0.0
	(sp["interactable"] as Dictionary)["active"] = active
	var root: Node3D = sp["root"]
	if root != null:
		root.visible = active
	var splash: CPUParticles3D = sp["splash"]
	if splash != null:
		splash.emitting = active

func _update_dynamic_fishing_spots(delta: float, t: float) -> void:
	var active_count := 0
	for sp in _dynamic_fish_spots:
		if bool(sp["active"]):
			active_count += 1
			sp["time_left"] = float(sp["time_left"]) - delta
			if float(sp["time_left"]) <= 0.0:
				var sid := str(sp["id"])
				var is_player_here := _player_fish_active and (_player_fish_spot_id == sid)
				# Let an active 0.75s bite reel-in finish, then despawn the school and notify the player!
				if is_player_here and _player_fish_phase == "reeling":
					sp["time_left"] = 1.5
				else:
					_set_fish_spot_active(sp, false)
					active_count -= 1
					if is_player_here:
						hud.stop_fishing()
						if hud != null and hud.has_method("show_overhead_note"):
							hud.show_overhead_note("Fish school moved", Color(0.66, 0.90, 1.0))
					continue
			# Subtle natural water shimmer & organic drift beneath the rising fishing bubbles!
			var off: float = float(sp["phase_offset"])
			var p1 := fposmod(t * 0.36 + off, 1.0)
			var p2 := fposmod(t * 0.36 + off + 0.5, 1.0)
			var r1: MeshInstance3D = sp["ring1"]
			var r2: MeshInstance3D = sp["ring2"]
			r1.scale = Vector3(0.68 + p1 * 0.52, 0.68 + p1 * 0.52, 1.0)
			r2.scale = Vector3(0.62 + p2 * 0.56, 0.62 + p2 * 0.56, 1.0)
			r1.rotation_degrees.y = sin(t * 0.55 + off * 6.0) * 18.0
			r2.rotation_degrees.y = 62.0 + cos(t * 0.48 + off * 6.0) * 20.0
			(r1.material_override as StandardMaterial3D).albedo_color.a = sin(p1 * PI) * 0.52
			(r2.material_override as StandardMaterial3D).albedo_color.a = sin(p2 * PI) * 0.46
			# Occasional natural leaping fish + splash ring so active fishing spots look alive!
			var l_cd := float(sp.get("leap_cd", 4.5)) - delta
			if l_cd <= 0.0:
				sp["leap_cd"] = randf_range(5.2, 10.8)
				var s_root: Node3D = sp["root"]
				if s_root != null and is_instance_valid(s_root):
					_spawn_fish_spot_leap(s_root.global_position)
			else:
				sp["leap_cd"] = l_cd

	# Maintain 3-4 active rippling spots organically across the river (each lasts ~1-2.9 min max and thins on catches!)
	if active_count < 4:
		_fish_spot_respawn_cd -= delta
		if _fish_spot_respawn_cd <= 0.0:
			var inactive: Array[Dictionary] = []
			for sp in _dynamic_fish_spots:
				if not bool(sp["active"]):
					inactive.append(sp)
			if not inactive.is_empty():
				var pick: Dictionary = inactive[randi() % inactive.size()]
				_set_fish_spot_active(pick, true, randf_range(65.0, 175.0))
			_fish_spot_respawn_cd = randf_range(2.5, 6.5)

func _spawn_fish_spot_leap(water_pos: Vector3) -> void:
	# Only animate leaps within visible proximity of the player to stay ultra-lightweight!
	if player != null and player.global_position.distance_to(water_pos) > 26.0:
		return
	var fish_paths := [
		"res://assets/sprites/fish-silver_trout.png",
		"res://assets/sprites/fish-brook_perch.png",
		"res://assets/sprites/fish-sunmeadow_minnow.png",
	]
	var ftex := GameState.load_crisp_tex(fish_paths[randi() % fish_paths.size()])
	if ftex == null:
		return
	var leap_root := Node3D.new()
	leap_root.name = "RiverFishLeap"
	var off_x := randf_range(-0.55, 0.55)
	var off_z := randf_range(-0.35, 0.35)
	leap_root.position = Vector3(water_pos.x + off_x, water_pos.y - 0.02, water_pos.z + off_z)
	add_child(leap_root)

	var dir_sign := 1.0 if randf() < 0.5 else -1.0
	var arc_w := randf_range(0.58, 0.86) * dir_sign
	var arc_h := randf_range(0.42, 0.64)
	var dur := randf_range(0.56, 0.74)

	var fsp := Sprite3D.new()
	fsp.texture = ftex
	fsp.centered = true
	fsp.pixel_size = 0.36 / maxf(1.0, float(ftex.get_width()))
	fsp.flip_h = dir_sign < 0.0
	fsp.shaded = false
	fsp.double_sided = true
	fsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	fsp.alpha_scissor_threshold = 0.35
	fsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	fsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fsp.modulate = Color(0.95, 0.99, 1.0, 0.0)
	fsp.rotation_degrees = Vector3(-16.0, 0.0, 38.0 * dir_sign)
	leap_root.add_child(fsp)

	# Crisp expanding white splash ring when the fish jumps out & dives back in!
	var sring := MeshInstance3D.new()
	var sm := TorusMesh.new()
	sm.inner_radius = 0.16; sm.outer_radius = 0.22
	sm.rings = 18; sm.ring_segments = 6
	sring.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.92, 0.98, 1.0, 0.72)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sring.material_override = smat
	sring.position = Vector3(0.0, 0.02, 0.0)
	sring.scale = Vector3(0.55, 0.22, 0.55)
	sring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leap_root.add_child(sring)

	var tw := create_tween()
	tw.tween_method(func(u: float):
		if not is_instance_valid(fsp) or not is_instance_valid(sring):
			return
		var lx := lerpf(-arc_w * 0.5, arc_w * 0.5, u)
		var ly := sin(u * PI) * arc_h - 0.06
		fsp.position = Vector3(lx, ly, 0.0)
		var pitch_z := lerpf(42.0, -48.0, u) * dir_sign
		fsp.rotation_degrees = Vector3(-16.0, 0.0, pitch_z)
		var alpha := sin(clampf(u, 0.0, 1.0) * PI)
		fsp.modulate.a = clampf(alpha * 2.4, 0.0, 0.96)
		if u < 0.5:
			var su := u * 2.0
			sring.position = Vector3(-arc_w * 0.5, 0.02, 0.0)
			sring.scale = Vector3(0.55 + su * 1.45, 0.22, 0.55 + su * 1.45)
			smat.albedo_color.a = (1.0 - su) * 0.65
		else:
			var du := (u - 0.5) * 2.0
			sring.position = Vector3(arc_w * 0.5, 0.02, 0.0)
			sring.scale = Vector3(0.45 + du * 1.65, 0.22, 0.45 + du * 1.65)
			smat.albedo_color.a = (1.0 - du) * 0.72
	, 0.0, 1.0, dur)
	tw.tween_callback(func():
		if is_instance_valid(leap_root):
			leap_root.queue_free()
	)

var _vfx_woodchip_texs: Array[Texture2D] = []
var _vfx_leaf_texs: Array[Texture2D] = []

func _get_woodchip_textures() -> Array[Texture2D]:
	if _vfx_woodchip_texs.is_empty():
		for i in range(1, 5):
			var t := GameState.load_crisp_tex("res://assets/sprites/vfx/vfx-woodchip-%d.png" % i)
			if t != null:
				_vfx_woodchip_texs.append(t)
	return _vfx_woodchip_texs

func _get_leaf_vfx_textures() -> Array[Texture2D]:
	if _vfx_leaf_texs.is_empty():
		for i in range(1, 5):
			var t := GameState.load_crisp_tex("res://assets/sprites/vfx/vfx-leaf-%d.png" % i)
			if t != null:
				_vfx_leaf_texs.append(t)
	return _vfx_leaf_texs

func _spawn_fluttering_leaves(pos_xz: Vector2, leaf_col: Color, count: int = 8, start_h: float = 3.6, spread_r: float = 1.55) -> void:
	var ltexs := _get_leaf_vfx_textures()
	if ltexs.is_empty():
		return
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	# Keep painted shading & ink crisp while tinting gently toward the tree's foliage hue
	var tint_c := Color(1.0, 1.0, 1.0, 1.0).lerp(leaf_col.lightened(0.24), 0.52)
	for i in range(count):
		var sp := Sprite3D.new()
		sp.texture = ltexs[randi() % ltexs.size()]
		sp.centered = true
		var sz_m := randf_range(0.24, 0.36)
		sp.pixel_size = sz_m / 128.0
		sp.shaded = true
		sp.double_sided = true
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.modulate = tint_c
		var sx := pos_xz.x + randf_range(-spread_r, spread_r)
		var sy := gy + start_h + randf_range(-0.55, 0.65)
		var sz := pos_xz.y + 0.35 + randf_range(-0.55, 0.85)
		var start_p := Vector3(sx, sy, sz)
		sp.position = start_p
		var base_ang := randf_range(-35.0, 35.0)
		sp.rotation_degrees = Vector3(-18.0, 0.0, base_ang)
		add_child(sp)
		var dur := randf_range(1.05, 1.55)
		var sway_amp := randf_range(0.38, 0.78) * (1.0 if randf() < 0.5 else -1.0)
		var sway_freq := randf_range(3.6, 5.4)
		var phase := randf_range(0.0, TAU)
		var drift_x := randf_range(-0.55, 0.55)
		var drift_z := randf_range(0.15, 0.65)
		var fall_dist := maxf(1.2, (sy - gy) - randf_range(0.15, 0.45))
		var tw := create_tween()
		tw.tween_method(func(u: float):
			if not is_instance_valid(sp):
				return
			var wave := sin(u * sway_freq + phase)
			sp.position = Vector3(
				start_p.x + drift_x * u + wave * sway_amp * (1.0 - u * 0.35),
				start_p.y - fall_dist * pow(u, 0.88),
				start_p.z + drift_z * u
			)
			sp.rotation_degrees = Vector3(-18.0, 0.0, base_ang + wave * 34.0)
			if u > 0.72:
				sp.modulate.a = clampf(1.0 - (u - 0.72) / 0.28, 0.0, 1.0)
		, 0.0, 1.0, dur)
		tw.tween_callback(func():
			if is_instance_valid(sp):
				sp.queue_free()
		)

func _play_tree_shake_fx(tid: String, pos_xz: Vector2, leaf_col: Color) -> void:
	# 1. Snappy decaying spring wobble on the 3D tree canopy sprite!
	var sp: Sprite3D = _tree_sprites.get(tid, null)
	if sp != null and is_instance_valid(sp):
		var base_rx := sp.rotation_degrees.x
		var base_ry := sp.rotation_degrees.y
		var tw := create_tween()
		tw.tween_property(sp, "rotation_degrees", Vector3(base_rx, base_ry, 4.6), 0.06).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation_degrees", Vector3(base_rx, base_ry, -4.0), 0.07).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation_degrees", Vector3(base_rx, base_ry, 2.4), 0.07).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation_degrees", Vector3(base_rx, base_ry, -1.3), 0.07).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation_degrees", Vector3(base_rx, base_ry, 0.0), 0.08).set_trans(Tween.TRANS_SINE)

	# 2. Shower of crisp hand-painted storybook leaves fluttering lazily from the canopy!
	_spawn_fluttering_leaves(pos_xz, leaf_col, 10, 3.6, 1.55)

func _on_wild_grass_encounter() -> void:
	var is_cave := _is_underground_zone()
	if GameState.party.is_empty():
		if _no_starter_grass_toast_cd <= 0.0:
			_no_starter_grass_toast_cd = 6.0
			if is_cave:
				hud.show_toast("Wild cavern Wildkin stir in the shadows! Visit Guildmaster Aldric in the NW Guildhall to bond with your first Wildkin first.")
			else:
				hud.show_toast("Wild Wildkin rustle in the tall grass! Visit Guildmaster Aldric in the NW Guildhall to bond with your first Wildkin first.")
		return
	var near_water := (not is_cave and player != null and _is_pos_near_water(player.global_position))
	# Outdoor Kindling Ward Smoke & Alchemy Warden's Ward Mist calm weak common encounters (~70% peaceful bypass!)
	# (Underground caves already scale encounter frequency directly via GameState.get_cave_encounter_rate_mult()!)
	if not is_cave and (GameState.has_ward_smoke_active() or GameState.has_ward_mist_active()) and randf() < 0.70:
		return
	var table: Array[Dictionary] = _get_wild_encounter_table(near_water)
	var use_incense := GameState.has_ember_incense_active()
	var use_lure := GameState.has_lure_elixir_active()
	var use_cave_rare := (is_cave and GameState.has_cave_rare_lure_active())
	var total_w := 0
	for entry in table:
		var ew := int(entry["w"])
		var sp_id := str(entry["id"])
		var sp_meta: Dictionary = GameState.SPECIES_DB.get(sp_id, {})
		if use_incense and (str(sp_meta.get("type", "")) in ["Fire", "Ember"] or str(sp_meta.get("rarity_tier", "")) in ["rare", "ultra_rare"]):
			ew = int(round(float(ew) * 2.4))
		if use_lure and str(sp_meta.get("rarity_tier", "")) in ["uncommon", "rare", "ultra_rare"]:
			ew = int(round(float(ew) * 2.2))
		if use_cave_rare and str(sp_meta.get("rarity_tier", "")) in ["rare", "ultra_rare"]:
			ew = int(round(float(ew) * 2.4))
		total_w += ew
	var roll: int = randi() % maxi(1, total_w)
	var chosen: Dictionary = table[0]
	var acc := 0
	for entry in table:
		var ew := int(entry["w"])
		var sp_id := str(entry["id"])
		var sp_meta: Dictionary = GameState.SPECIES_DB.get(sp_id, {})
		if use_incense and (str(sp_meta.get("type", "")) in ["Fire", "Ember"] or str(sp_meta.get("rarity_tier", "")) in ["rare", "ultra_rare"]):
			ew = int(round(float(ew) * 2.4))
		if use_lure and str(sp_meta.get("rarity_tier", "")) in ["uncommon", "rare", "ultra_rare"]:
			ew = int(round(float(ew) * 2.2))
		if use_cave_rare and str(sp_meta.get("rarity_tier", "")) in ["rare", "ultra_rare"]:
			ew = int(round(float(ew) * 2.4))
		acc += ew
		if roll < acc:
			chosen = entry
			break
	var lvl := _roll_wild_encounter_level()
	hud.start_wild_battle(str(chosen["id"]), lvl, 0, "cave" if is_cave else "grass")

# ==============================================================================
# ZERO-LOAD INSTANT BUILDING ENTER / EXIT (KEEPS SUNMEADOW CACHED IN MEMORY!)
# ==============================================================================
func _enter_interior_instant() -> void:
	player.reset_navigation()
	player.input_locked = true
	# Render a crisp dark doorway curtain BEFORE loading the interior/cutscene so the hero never appears frozen mid-step!
	GameState.play_quick_door_fade(0.45)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(self):
		return
	var play_cam := get_node_or_null("GameplayCamera") as Camera3D
	if play_cam != null:
		play_cam.current = false
	if hud != null:
		hud.visible = false
	if _rain_canvas != null and is_instance_valid(_rain_canvas):
		_rain_canvas.visible = false
	AudioManager.update_ambient_soundscapes(0.0, 0.0, false, false, true, false)
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	GameState.cached_overworld = self

	var interior_scene := load("res://scenes/interior_room.tscn") as PackedScene
	if interior_scene != null:
		var inst := interior_scene.instantiate()
		get_tree().root.add_child(inst)
		get_tree().current_scene = inst
		GameState.play_quick_door_fade(0.28)

func resume_from_interior() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT
	visible = true
	if _rain_canvas != null and is_instance_valid(_rain_canvas):
		_rain_canvas.visible = true
	get_tree().current_scene = self
	var ret := GameState.return_world_pos
	if ret.length() < 0.01:
		ret = Vector3(-24.6, 0.0, -10.8)
	player.reset_navigation()
	player.suppress_world_clicks(0.25)
	player.input_locked = false
	player.global_position = Vector3(ret.x, _sample_ground_y(ret.x, ret.z) + 0.15, ret.z)
	player.face_toward_xz(Vector2(ret.x, ret.z + 2.0))
	GameState.register_active_player(player, false)
	player._refresh_follower_visuals()
	player.snap_follower_beside(Vector3(-0.95, 0.0, 0.45))
	var play_cam := get_node_or_null("GameplayCamera") as Camera3D
	if play_cam != null:
		player.attach_camera(play_cam)
	if hud != null:
		hud.visible = true
		hud._refresh_top_bar()
	_apply_time_of_day()
	_apply_weather_fx()
	_bgm_zone = _get_zone_bgm()
	AudioManager.play_music(_bgm_zone)
	_on_resume_from_interior_hook()

func _on_resume_from_interior_hook() -> void:
	pass

var _rain_canvas: CanvasLayer = null
var _rain_overlay_rect: ColorRect = null
var _rain_shader_mat: ShaderMaterial = null
var _rain_intensity_cur: float = 0.0
var _rain_intensity_tgt: float = 0.0
var _thunder_timer: float = 18.0
var _lightning_flash: float = 0.0
var _base_tonemap_exposure: float = 0.90

func _cycle_weather() -> void:
	GameState.cycle_weather_manual()
	_apply_time_of_day()
	_apply_weather_fx()

func _init_weather_fx() -> void:
	if _rain_canvas != null and is_instance_valid(_rain_canvas):
		return
	# Cozy Storybook Multi-Layered Screen-Space Rain Overlay (soft wind-slanted parallax streaks + wet atmospheric mist!)
	# Renders on Layer 2 — cleanly behind the HUD (Layer 10) with ZERO chunky 3D sticks or opaque white O rings on grass!
	_rain_canvas = CanvasLayer.new()
	_rain_canvas.name = "StorybookRainLayer"
	_rain_canvas.layer = 2
	add_child(_rain_canvas)

	_rain_overlay_rect = ColorRect.new()
	_rain_overlay_rect.name = "RainShaderRect"
	_rain_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rain_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_overlay_rect.color = Color(1, 1, 1, 1)
	var sh := load("res://shaders/storybook_rain_2d.gdshader") as Shader
	if sh != null:
		_rain_shader_mat = ShaderMaterial.new()
		_rain_shader_mat.shader = sh
		_rain_shader_mat.set_shader_parameter("rain_intensity", 0.0)
		_rain_shader_mat.set_shader_parameter("night_factor", 0.0)
		_rain_shader_mat.set_shader_parameter("wind_slant", 0.19)
		_rain_shader_mat.set_shader_parameter("cam_scroll", Vector2.ZERO)
		_rain_overlay_rect.material = _rain_shader_mat
	_rain_overlay_rect.visible = false
	_rain_canvas.add_child(_rain_overlay_rect)

	_apply_weather_fx()

func _is_underground_zone() -> bool:
	return false

func _apply_weather_fx() -> void:
	if _is_underground_zone():
		_rain_intensity_tgt = 0.0
		_rain_intensity_cur = 0.0
		if _rain_overlay_rect != null and is_instance_valid(_rain_overlay_rect):
			_rain_overlay_rect.visible = false
		AudioManager.set_weather_audio("clear", true)
		if hud != null:
			hud._refresh_top_bar()
		return
	var w := GameState.weather
	_rain_intensity_tgt = 1.0 if w == "heavy_rain" else (0.48 if w == "light_rain" else 0.0)
	if _rain_overlay_rect != null and is_instance_valid(_rain_overlay_rect):
		if _rain_intensity_tgt > 0.005:
			_rain_overlay_rect.visible = true
	if _rain_shader_mat != null:
		_rain_shader_mat.set_shader_parameter("wind_slant", 0.23 if w == "heavy_rain" else 0.16)
	AudioManager.set_weather_audio(w, false)
	if hud != null:
		hud._refresh_top_bar()

func _update_weather_fx(delta: float) -> void:
	if _is_underground_zone():
		if _rain_overlay_rect != null and is_instance_valid(_rain_overlay_rect):
			_rain_overlay_rect.visible = false
		return
	_rain_intensity_cur = move_toward(_rain_intensity_cur, _rain_intensity_tgt, delta * 1.4)
	if _rain_overlay_rect != null and is_instance_valid(_rain_overlay_rect):
		_rain_overlay_rect.visible = (_rain_intensity_cur > 0.005)
	if _rain_shader_mat != null:
		_rain_shader_mat.set_shader_parameter("rain_intensity", _rain_intensity_cur)
		var nf := 1.0 if GameState.time_of_day == "night" else (0.45 if GameState.time_of_day == "dusk" else 0.0)
		_rain_shader_mat.set_shader_parameter("night_factor", nf)
		if player != null:
			_rain_shader_mat.set_shader_parameter("cam_scroll", Vector2(player.global_position.x, player.global_position.z))
	if GameState.weather == "heavy_rain":
		_thunder_timer -= delta
		if _thunder_timer <= 0.0:
			_thunder_timer = randf_range(26.0, 52.0)
			_lightning_flash = 0.28
			AudioManager.distant_thunder()
	if _lightning_flash > 0.0:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 1.45)
		var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
		if we != null and we.environment != null:
			we.environment.tonemap_exposure = _base_tonemap_exposure + _lightning_flash * 0.42

func _prepend_rain_dialogue(npc_id: String, lines_arr: Array[String]) -> void:
	if _is_underground_zone() or GameState.weather == "clear":
		return
	var heavy := (GameState.weather == "heavy_rain")
	var rain_line := ""
	match npc_id:
		"angler_barnaby":
			rain_line = "Ha! Nothing wakes up the river trout like a real downpour — the ripples hide our line and the big ones bite hard!" if heavy else "Lovely little drizzle today, eh? Soft rain like this gets the trout rising right near the surface."
		"river_angler_hal":
			rain_line = "Whew, what a downpour! Good thing I wore my oiled bucket hat and river waders — the salmon below this wooden bridge go wild in a storm!" if heavy else "A soft river drizzle like this is pure gold for angling — the silver trout rise right up to the surface."
		"carpenter_rowan":
			rain_line = "Better haul the dry birch under the eaves before this storm soaks it through! Wet timber's a pain to split." if heavy else "A light shower keeps the dust down on the road, though I'm keeping a tarp over my fresh-cut lumber."
		"herbalist_bram":
			rain_line = "Listen to that rain! Tomorrow morning every mushroom glade and sunberry bush in Solara is going to burst with fresh growth." if heavy else "Gentle rain is the finest tonic nature brews — the valley herbs smell twice as sweet in this drizzle."
		"baker_talia":
			rain_line = "Oh, what a storm out there! Step near the hearth anytime if you want to warm up with a fresh sunberry tart." if heavy else "A cozy bit of rain always makes the bakery smell extra warm, doesn't it?"
		"river_scout_lena":
			rain_line = "Good thing I pitched my tent off the muddy trail! That downpour's got the Willowmist River rushing fast today." if heavy else "Nothing beats a soft rain by the river — just watch your footing on the wooden bridge planks."
		"forester_leo":
			rain_line = "Whew, heavy rain in the foothills! Good thing the pine canopy breaks the worst of it while I'm patrolling the trails." if heavy else "Light drizzle like this makes the amberleaf woods smell incredible, doesn't it?"
		"wayfarer_galen":
			rain_line = "Glad I brought my oiled traveler's cape today! Walking the Solara roads in a heavy rainstorm sure makes the village lanterns look welcoming." if heavy else "A gentle rain never slows a true wayfarer down — the quiet trails feel peaceful in the mist."
		"trailwarden_bram":
			rain_line = "Keep your boots steady in this downpour, traveler! Heavy rain makes the forest tracks slick, though the pond fish love it." if heavy else "A light woodland shower keeps the timberland cool and green."
		"camp_cook_mina":
			rain_line = "Trying to keep the stew kettle bubbling through a heavy rainstorm is an art form! Grab a warm bowl if you're soaked." if heavy else "A little drizzle just makes campfire stew taste twice as good!"
		"camp_scout_kestrel":
			rain_line = "Rain like this washes away deer tracks fast — tough weather for scouting, great weather for staying dry by a fire." if heavy else "Soft mist through the pines... quietest patrol all week."
		"camp_prospector_dain":
			rain_line = "Hmph! Rainwater's streaming right off the quarry boulders, washing fresh copper seams clean enough to spot from ten paces!" if heavy else "A bit of drizzle keeps the rock dust out of my beard while I prospect."
		_:
			rain_line = "Whew, it's really coming down out here today! Hope you're staying dry between trails, %s." % GameState.player_name if heavy else "Nice gentle rain we're getting today — makes the whole meadow smell fresh."
	if not rain_line.is_empty():
		lines_arr.insert(0, rain_line)

func _spawn_route_traveler_galen(npc_root: Node3D, waypoints: Array[Vector2], zone_lines: Array[String]) -> void:
	# Brand-new 4-directional wandering route traveler (Outfitter Galen) with long ping-pong trail walks & natural look-around stops!
	if npc_root == null or waypoints.is_empty():
		return
	var start_xz: Vector2 = waypoints[0]
	var tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-wayfarer-galen.png")
	var walk_tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-wayfarer-galen.png")
	var nd := {
		"id": "wayfarer_galen",
		"name": "Outfitter Galen",
		"sprite": "res://assets/sprites/npc_hd2d/npc-wayfarer-galen.png",
		"portrait": "res://assets/sprites/npc_hd2d/npc-wayfarer-galen.png",
		"pos_xz": start_xz,
		"height": 2.24,
		"lines": zone_lines,
	}
	var holder := Node3D.new()
	holder.name = "wayfarer_galen"
	holder.position = Vector3(start_xz.x, _sample_ground_y(start_xz.x, start_xz.y), start_xz.y)
	npc_root.add_child(holder)

	var sp := Sprite3D.new()
	if tex != null:
		sp.texture = tex
		sp.pixel_size = 2.24 / maxf(1.0, float(tex.get_height()))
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
		"id": "wayfarer_galen",
		"label": "Talk to Outfitter Galen",
		"pos_xz": start_xz,
		"pos_y": holder.position.y,
		"walk_xz": start_xz + Vector2(0.0, 1.55),
		"ring_xz": start_xz,
		"click_radius": 1.65,
		"has_4dir": true,
		"npc_data": nd,
		"is_npc": true,
	}
	player.interactables.append(inter_entry)

	_npc_agents.append({
		"id": "wayfarer_galen",
		"node": holder,
		"sprite": sp,
		"mat": cmat,
		"home": start_xz,
		"height": 2.24,
		"base_height": 2.24,
		"base_tint": Color(1.0, 0.96, 0.89, 1.0),
		"stationary": false,
		"waypoints": waypoints,
		"wp_idx": 1 if waypoints.size() > 1 else 0,
		"wp_step": 1,
		"ping_pong": true,
		"wait_timer": 1.4,
		"look_timer": 2.2,
		"move_speed": 1.55,
		"has_4dir": true,
		"walk_tex": walk_tex,
		"walk_diag_tex": _load_npc_diag_walk_tex("res://assets/sprites/npc_hd2d/walk-wayfarer-galen.png"),
		"idle_tex": tex,
		"interactable": inter_entry,
		"state": "idle",
		"timer": 2.5,
		"target": start_xz,
		"walk_phase": 0.0,
		"dir4": "down",
		"dir8": "down",
		"phase": 1.4,
		"highlight_timer": 0.0,
	})

# ==============================================================================
# DAY / DUSK / NIGHT LIGHTING CYCLE & SUBTLE AMBIENT MOTION
# ==============================================================================
func _cycle_time_of_day() -> void:
	if GameState.time_of_day == "day":
		GameState.set_time_phase_manual("dusk")
	elif GameState.time_of_day == "dusk":
		GameState.set_time_phase_manual("night")
	else:
		GameState.set_time_phase_manual("day")
	_apply_time_of_day()
	hud.show_toast("Time of Day: %s" % GameState.time_of_day.capitalize())

func _apply_time_of_day() -> void:
	if _is_underground_zone():
		return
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
			# Soft, readable twilight dusk (brighter than night, gentle lavender-blue tint, NOT heavy orange!)
			sun.light_color = Color(0.84, 0.85, 0.96)
			sun.light_energy = 0.56
			sun.rotation_degrees = Vector3(-24.0, 56.0, 0.0)
			env.ambient_light_color = Color(0.56, 0.62, 0.78)
			env.ambient_light_energy = 0.44
			env.tonemap_exposure = 0.88
		"night":
			sun.light_color = Color(0.55, 0.70, 0.98)
			sun.light_energy = 0.36
			sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
			env.ambient_light_color = Color(0.26, 0.34, 0.54)
			env.ambient_light_energy = 0.36
			env.tonemap_exposure = 0.80

	# Natural overcast atmospheric shift during Light Rain & Heavy Rain (layered cleanly over Day / Dusk / Night!)
	if GameState.weather == "light_rain":
		sun.light_color = sun.light_color.lerp(Color(0.74, 0.80, 0.88), 0.36)
		sun.light_energy *= 0.82
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.56, 0.63, 0.72), 0.34)
		env.tonemap_exposure -= 0.03
	elif GameState.weather == "heavy_rain":
		sun.light_color = sun.light_color.lerp(Color(0.58, 0.66, 0.78), 0.58)
		sun.light_energy *= 0.64
		env.ambient_light_color = env.ambient_light_color.lerp(Color(0.42, 0.49, 0.60), 0.48)
		env.tonemap_exposure -= 0.06
	_base_tonemap_exposure = env.tonemap_exposure

	# Illuminate all Market Square streetlamps + exterior hanging house & stall lanterns warmly at Dusk, Night & Heavy Storms!
	# At Dusk (when transitioning from Day), cascade lamps organically on one-by-one over ~4.8 seconds!
	var lamp_on := (GameState.time_of_day == "dusk" or GameState.time_of_day == "night" or GameState.weather == "heavy_rain")
	var entering_dusk := (GameState.time_of_day == "dusk" and _prev_time_of_day == "day")
	_prev_time_of_day = GameState.time_of_day
	if entering_dusk:
		_dusk_ignite_elapsed = 0.0
	else:
		_dusk_ignite_elapsed = 99.0
	var lamp_count := maxi(1, _street_lamps.size())
	for li in range(_street_lamps.size()):
		var ldata: Dictionary = _street_lamps[li]
		if not ldata.has("ignite_delay"):
			# Deterministic organic stagger order spread cleanly across 0.0..4.6s!
			var frac := fposmod(float(li) * 0.61803398875, 1.0)
			ldata["ignite_delay"] = frac * 4.6
		var lt: OmniLight3D = ldata["light"]
		var hl: Node3D = ldata["halo"]
		var lf: Node3D = ldata.get("fire", null)
		var target_e := 0.0
		if GameState.time_of_day == "dusk":
			target_e = float(ldata.get("dusk_e", 1.65))
		elif GameState.time_of_day == "night":
			target_e = float(ldata.get("night_e", 3.10))
		elif GameState.weather == "heavy_rain":
			target_e = float(ldata.get("dusk_e", 1.65)) * 0.75
		var lit_now := lamp_on and (not entering_dusk or float(ldata["ignite_delay"]) <= 0.05)
		if lt:
			lt.light_energy = target_e if lit_now else 0.0
		if hl:
			hl.visible = lit_now
		if lf:
			lf.visible = lit_now
	if lamp_count == 0:
		pass

	# Cozy warm glowing home windows at Dusk & Night (subtle candlelit warmth, OFF during Day!)
	var win_on := (GameState.time_of_day == "dusk" or GameState.time_of_day == "night")
	var win_a := 0.22 if GameState.time_of_day == "dusk" else (0.42 if GameState.time_of_day == "night" else 0.0)
	var win_lmult := 0.28 if GameState.time_of_day == "dusk" else (0.55 if GameState.time_of_day == "night" else 0.0)
	for wg in _window_glows:
		for mi in wg["meshes"]:
			(mi as MeshInstance3D).visible = win_on
		for mt in wg["mats"]:
			(mt as StandardMaterial3D).albedo_color.a = win_a
		var wlt: OmniLight3D = wg["light"]
		if wlt:
			wlt.light_energy = float(wg["night_e"]) * win_lmult
	# Cozy nighttime chimney smoke rising gently from every village house chimney (ON at Night, OFF during Day/Dusk!)
	var smoke_on := (GameState.time_of_day == "night")
	for cp in _chimney_smoke_nodes:
		if cp != null and is_instance_valid(cp):
			cp.visible = smoke_on
			cp.emitting = smoke_on
	if hud:
		hud._refresh_top_bar()

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var clock_ev := GameState.advance_world_clock(delta)
	if bool(clock_ev.get("time_changed", false)) or bool(clock_ev.get("weather_changed", false)):
		_apply_time_of_day()
		if bool(clock_ev.get("weather_changed", false)):
			_apply_weather_fx()
	_update_weather_fx(delta)

	if _no_starter_grass_toast_cd > 0.0:
		_no_starter_grass_toast_cd = maxf(0.0, _no_starter_grass_toast_cd - delta)
	if _zone_gate_grace > 0.0:
		_zone_gate_grace = maxf(0.0, _zone_gate_grace - delta)
	_check_zone_gate_transitions()
	_update_farm_animals(delta, t)
	_process_woodcutting(delta)
	_process_harvesting(delta)
	_process_mining(delta)
	_process_cooking(delta, t)
	_process_windmill_milling(delta, t)
	_update_living_npcs(delta, t)
	_update_merchant_overhead_tags()
	_update_barnaby_fishing_rig(t)
	if _windmill_sails_pivot != null and is_instance_valid(_windmill_sails_pivot):
		var windy := (GameState.weather != "clear")
		var base_spd := (1.05 if GameState.weather == "heavy_rain" else 0.72) if windy else 0.44
		var gust := 1.0 + 0.18 * sin(t * 0.55) + 0.08 * sin(t * 1.37)
		_windmill_sails_pivot.rotation.z -= base_spd * gust * delta
		if _windmill_tower_sp != null and _windmill_sails_sp != null and is_instance_valid(_windmill_tower_sp) and is_instance_valid(_windmill_sails_sp):
			_windmill_sails_sp.modulate.a = _windmill_tower_sp.modulate.a
			_windmill_sails_sp.alpha_cut = _windmill_tower_sp.alpha_cut
	if _barnaby_quest_marker != null and is_instance_valid(_barnaby_quest_marker) and _barnaby_quest_marker.visible:
		_barnaby_quest_marker.position.y = _barnaby_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _challenger_markers.is_empty():
		_sync_challenger_and_master_markers()
	if _building_door_markers.is_empty() and _is_sunmeadow_village():
		_sync_building_door_quest_markers()
		_sync_windmill_quest_beacon()
	_update_challenger_and_master_markers(t)
	_update_building_door_quest_markers(t)
	_update_windmill_quest_beacon(delta, t)
	_process_fire_ignition(delta, t)
	_update_player_fishing_rig(t)
	_update_dynamic_fishing_spots(delta, t)
	_update_occlusion_fade(delta)
	_update_tall_grass_sway(delta, t)
	_update_ambient_wildlife(delta, t)
	_update_woodland_fauna(delta, t)
	_update_hunting_track_prints(delta)
	_update_hunter_vitality(delta)
	_update_hunting_aim_watch(delta)
	_update_hunting_loot_bags(delta, t)
	_update_book_auras(t)
	_ground_book_prune_accum += delta
	if _ground_book_prune_accum >= 5.0:
		_ground_book_prune_accum = 0.0
		if GameState.prune_expired_ground_book_drops():
			_sync_ground_book_drops()
	_update_zone_hunting_trap_visuals(t)
	_update_magical_tree_fx(t)
	_update_micro_particles(delta)
	_update_world_life_atmosphere(delta, t)

	# Seamless Village <-> Wilderness BGM transition + occasional daytime birdsong!
	if player != null and (hud == null or not hud._battle_active) and not AudioManager.cutscene_active:
		var desired_zone := _get_bgm_zone_for_pos(player.global_position)
		if desired_zone != _bgm_zone:
			_bgm_zone = desired_zone
			AudioManager.play_music(desired_zone)
		if GameState.time_of_day == "day":
			_bird_chirp_timer -= delta
			if _bird_chirp_timer <= 0.0:
				_bird_chirp_timer = randf_range(16.0, 28.0)
				AudioManager.village_bird()
		elif GameState.time_of_day == "night" and GameState.weather != "heavy_rain":
			_night_owl_timer -= delta
			if _night_owl_timer <= 0.0:
				_night_owl_timer = randf_range(26.0, 48.0)
				AudioManager.night_owl()

		# Proximity Ambient Soundscapes: gentle water lapping near rivers/pond, warm campfire crackle near lit fires, & night crickets!
		var pxz_a := Vector2(player.global_position.x, player.global_position.z)
		var water_prox := 0.0
		if pathfinder != null:
			var wk := str(pathfinder.get("water_kind"))
			if wk == "pond":
				var pc: Vector2 = pathfinder.get("pond_center")
				var pr := maxf(float(pathfinder.get("pond_rx")), float(pathfinder.get("pond_rz")))
				var edge_d := maxf(0.0, pxz_a.distance_to(pc) - pr)
				water_prox = clampf(1.0 - (edge_d / 16.0), 0.0, 1.0)
			elif wk == "river" and pathfinder.has_method("_river_dist_at"):
				var rd := maxf(0.0, float(pathfinder._river_dist_at(pxz_a.x, pxz_a.y)) - 3.2)
				water_prox = clampf(1.0 - (rd / 15.0), 0.0, 1.0)
		var fire_prox := 0.0
		for cf_v in _campfires.values():
			if bool(cf_v.get("lit", false)):
				var fd := pxz_a.distance_to(cf_v.get("pos_xz", Vector2(999, 999)))
				fire_prox = maxf(fire_prox, clampf(1.0 - maxf(0.0, fd - 2.0) / 11.5, 0.0, 1.0))
		AudioManager.update_ambient_soundscapes(
			water_prox, fire_prox,
			GameState.time_of_day == "night",
			GameState.weather in ["light_rain", "heavy_rain"],
			false,
			false
		)
	else:
		AudioManager.update_ambient_soundscapes(0.0, 0.0, false, false, false, true)

	# Subtle living lantern flame, staggered Dusk ignition cascade & cozy hearth-lit window flicker!
	if GameState.time_of_day != "day" or GameState.weather == "heavy_rain":
		if _dusk_ignite_elapsed < 12.0:
			_dusk_ignite_elapsed += delta
		var is_dusk := (GameState.time_of_day == "dusk")
		var is_storm_day := (GameState.time_of_day == "day" and GameState.weather == "heavy_rain")
		for ldata in _street_lamps:
			var delay_s := float(ldata.get("ignite_delay", 0.0))
			var ramp := 1.0
			if is_dusk and _dusk_ignite_elapsed < 10.0:
				ramp = clampf((_dusk_ignite_elapsed - delay_s) / 0.65, 0.0, 1.0)
			var lit_now := (ramp > 0.04)
			var hl: Node3D = ldata.get("halo", null)
			var lf: Node3D = ldata.get("fire", null)
			if hl != null and is_instance_valid(hl):
				hl.visible = lit_now
			if lf != null and is_instance_valid(lf):
				lf.visible = lit_now
			var lt: OmniLight3D = ldata["light"]
			if lt:
				var base_e := (float(ldata.get("dusk_e", 1.65)) * 0.75) if is_storm_day else (float(ldata.get("dusk_e", 1.65)) if is_dusk else float(ldata.get("night_e", 3.10)))
				var flick_amp := base_e * 0.09
				lt.light_energy = ramp * (base_e + sin(t * 7.2 + float(ldata["phase"])) * flick_amp + cos(t * 11.5 + float(ldata["phase"])) * (flick_amp * 0.45))
		if GameState.time_of_day != "day":
			var base_wa := 0.22 if is_dusk else 0.42
			var base_wl := 0.28 if is_dusk else 0.55
			for wg in _window_glows:
				var ph := float(wg["phase"])
				var shimmer := sin(t * 3.4 + ph) * 0.032 + cos(t * 6.1 + ph * 1.4) * 0.018
				for mt in wg["mats"]:
					(mt as StandardMaterial3D).albedo_color.a = clampf(base_wa + shimmer, 0.10, 0.56)
				var wlt: OmniLight3D = wg["light"]
				if wlt:
					wlt.light_energy = float(wg["night_e"]) * base_wl * (1.0 + shimmer * 1.1)

func _update_tall_grass_sway(delta: float, t: float) -> void:
	if _tall_grass_tufts.is_empty():
		return
	var px := player.global_position.x if player != null else 9999.0
	var pz := player.global_position.z if player != null else 9999.0
	var p_moving: bool = (player != null and bool(player.get("_is_walking")))
	var touching_any := false
	for g in _tall_grass_tufts:
		var sp: Sprite3D = g["sprite"]
		if sp == null:
			continue
		var dx := float(g["x"]) - px
		var dz := float(g["z"]) - pz
		var dist_sq := dx * dx + dz * dz
		if dist_sq < 1.35:
			touching_any = true
		var r := float(g["rustle"])
		if dist_sq < 1.45 and p_moving:
			r = 1.0
		elif r > 0.0:
			r = maxf(0.0, r - delta * 3.2)
		g["rustle"] = r
		# Only compute gentle sway for tufts within visible viewport range to keep FPS silky-smooth!
		if dist_sq < 950.0 or r > 0.0:
			var ph := float(g["phase"])
			var wind := sin(t * 2.1 + ph) * 2.4
			var rustle_sway := sin(t * 22.0 + ph) * 11.5 * r
			sp.rotation_degrees.z = wind + rustle_sway
			sp.scale.y = 1.0 - r * 0.10
	if player != null:
		player.in_tall_grass = touching_any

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

func _stop_animal_naturally(a: Dictionary, sp: Sprite3D) -> void:
	var kind: String = str(a["kind"])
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

func _update_farm_animals(delta: float, _t: float) -> void:
	if _chicken_feed_timer > 0.0:
		_chicken_feed_timer = maxf(0.0, _chicken_feed_timer - delta)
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
		a["timer"] = float(a["timer"]) - delta

		# When Farmhand Milo tosses grain at the coop yard edge, nearby hens excitedly walk over to peck!
		if kind == "chicken" and _chicken_feed_timer > 0.0 and state != "walk":
			var cur_c := Vector2(node.position.x, node.position.z)
			var feed_tgt := Vector2(
				clampf(_chicken_feed_target.x + randf_range(-1.35, 1.35), bounds.position.x + 0.35, bounds.end.x - 0.35),
				clampf(_chicken_feed_target.y + randf_range(-0.35, 0.95), bounds.position.y + 0.25, bounds.end.y - 0.45)
			)
			if cur_c.distance_to(_chicken_feed_target) > 1.45 and float(a["timer"]) < 1.2:
				a["target"] = feed_tgt
				a["state"] = "walk"
				a["timer"] = randf_range(3.2, 5.2)
				state = "walk"

		# Ensure standing hens always use crisp right-facing frame 0 (prop-chicken-25d faces opposite & is low-res!)
		if kind == "chicken" and state == "idle" and sp.texture == _tex_hen_stand and _tex_hen_walk != null:
			_set_animal_walk_frame(sp, _tex_hen_walk, 0, float(a["walk_h"]))

		if state == "walk":
			var tgt: Vector2 = a["target"]
			var cur := Vector2(node.position.x, node.position.z)
			var diff := tgt - cur
			var dist := diff.length()
			if dist < 0.25 or float(a["timer"]) <= 0.0:
				_stop_animal_naturally(a, sp)
			else:
				# Strict side-profile walk cone (|dz| <= |dx| * 0.32) so side-facing cows/horses/hens NEVER slide sideways!
				var dx := diff.x
				var dz := clampf(diff.y, -absf(dx) * 0.32, absf(dx) * 0.32)
				if absf(dx) < 0.12:
					_stop_animal_naturally(a, sp)
					continue
				var move_dir := Vector2(dx, dz).normalized()

				# Look slightly ahead along the walk path — if another animal or the coop is ahead, stop & graze naturally instead of shoving sideways!
				var probe := cur + move_dir * (1.2 if kind == "chicken" else 1.85)
				var blocked := probe.distance_to(coop_pos) < 2.25
				if not blocked:
					for j in range(_farm_animals.size()):
						if i == j: continue
						var other_n: Node3D = _farm_animals[j]["node"]
						if other_n == null: continue
						var op := Vector2(other_n.position.x, other_n.position.z)
						var min_d := maxf(float(a["sep_r"]), float(_farm_animals[j]["sep_r"])) * 0.92
						if probe.distance_to(op) < min_d and cur.distance_to(op) > probe.distance_to(op):
							blocked = true
							break
				if blocked:
					_stop_animal_naturally(a, sp)
					continue

				var step_dist := float(a["speed"]) * delta
				var nx := clampf(node.position.x + move_dir.x * step_dist, bounds.position.x, bounds.end.x)
				var nz := clampf(node.position.z + move_dir.y * step_dist, bounds.position.y, bounds.end.y)
				var actual_dx := nx - node.position.x
				var actual_dz := nz - node.position.z
				var actual_step := Vector2(actual_dx, actual_dz).length()
				if actual_step < 0.0005 or absf(actual_dz) > absf(actual_dx) * 0.38:
					_stop_animal_naturally(a, sp)
					continue
				node.position.x = nx
				node.position.z = nz
				sp.flip_h = (move_dir.x < 0.0)

				# Advance REAL 4-frame animated hoof/leg walk cycle synced tightly to actual horizontal distance walked!
				var stride_cycle := 0.68 if kind == "chicken" else 1.45
				var wp := fposmod(float(a["walk_phase"]) + (actual_step / stride_cycle) * 4.0, 4.0)
				a["walk_phase"] = wp
				var walk_sheet := _tex_cow_walk if kind == "cow" else (_tex_horse_walk if kind == "horse" else _tex_hen_walk)
				_set_animal_walk_frame(sp, walk_sheet, int(floor(wp)) % 4, float(a["walk_h"]))
				sp.position.y = -0.06
				sp.rotation_degrees.z = 0.0
				sp.scale = Vector3.ONE
		else:
			# Grounded natural standing / grazing / pecking (hooves & feet stay planted solidly!)
			sp.position.y = -0.06
			sp.rotation_degrees.z = 0.0
			sp.scale = Vector3.ONE

			if float(a["timer"]) <= 0.0:
				# Cows alternate naturally between standing upright -> lowering head to graze -> strolling!
				if kind == "cow" and state == "idle" and randf() < 0.55:
					a["state"] = "graze"
					a["timer"] = randf_range(4.0, 7.5)
					_set_animal_single_tex(sp, _tex_cow_graze, float(a["graze_h"]))
					continue
				if kind == "cow" and state == "graze" and randf() < 0.45:
					a["state"] = "idle"
					a["timer"] = randf_range(2.8, 5.2)
					_set_animal_single_tex(sp, _tex_cow_stand, float(a["base_h"]))
					continue
				if kind == "chicken" and state == "idle" and randf() < 0.55:
					a["state"] = "peck"
					a["timer"] = randf_range(1.8, 3.6)
					_set_animal_single_tex(sp, _tex_hen_peck, float(a["peck_h"]))
					continue
				if kind == "chicken" and state == "peck" and randf() < 0.40:
					a["state"] = "idle"
					a["timer"] = randf_range(1.4, 2.8)
					_set_animal_walk_frame(sp, _tex_hen_walk, 0, float(a["walk_h"]))
					continue

				# Pick a primarily horizontal East/West stroll target (within +-16 deg of side profile -> ZERO sideways sliding!)
				var cur := Vector2(node.position.x, node.position.z)
				var min_dx := 1.1 if kind == "chicken" else 1.8
				var max_dx := 2.8 if kind == "chicken" else 4.2
				var best_pt := cur
				var found := false
				for _try in range(10):
					var dir_sign := 1.0 if randf() < 0.5 else -1.0
					# Prefer turning inward if close to left/right pasture fence
					if cur.x < bounds.position.x + 1.6:
						dir_sign = 1.0
					elif cur.x > bounds.end.x - 1.6:
						dir_sign = -1.0
					var step_x := dir_sign * randf_range(min_dx, max_dx)
					var cand_x := clampf(cur.x + step_x, bounds.position.x, bounds.end.x)
					var real_dx := cand_x - cur.x
					if absf(real_dx) < min_dx * 0.75:
						continue
					# Gentle natural Z drift strictly capped at 28% of horizontal travel!
					var max_dz := absf(real_dx) * 0.28
					var cand_z := clampf(cur.y + randf_range(-max_dz, max_dz), bounds.position.y, bounds.end.y)
					var cand := Vector2(cand_x, cand_z)
					if cand.distance_to(coop_pos) < 2.35:
						continue
					var clear := true
					for j in range(_farm_animals.size()):
						if i == j: continue
						var on: Node3D = _farm_animals[j]["node"]
						if on and cand.distance_to(Vector2(on.position.x, on.position.z)) < float(a["sep_r"]):
							clear = false
							break
					if clear:
						best_pt = cand
						found = true
						break
				if found:
					a["target"] = best_pt
					a["state"] = "walk"
					a["timer"] = randf_range(3.5, 6.5)
					sp.flip_h = (best_pt.x < cur.x)
				else:
					a["timer"] = randf_range(2.0, 4.0)

func _vec_to_dir8(vx: float, vz: float, prev_dir: String = "down", has_diag: bool = true) -> String:
	if not has_diag:
		if absf(vx) > absf(vz) * 0.95:
			return "right" if vx > 0.0 else "left"
		return "down" if vz >= 0.0 else "up"
	var deg := fposmod(rad_to_deg(atan2(vx, vz)) + 360.0, 360.0)
	# Hysteresis keeps borderline walks from flickering between octants
	var centers: Dictionary = {
		"down": 0.0, "down_right": 45.0, "right": 90.0, "up_right": 135.0,
		"up": 180.0, "up_left": 225.0, "left": 270.0, "down_left": 315.0,
	}
	if centers.has(prev_dir):
		var cdeg: float = float(centers[prev_dir])
		var adiff := absf(fposmod(deg - cdeg + 540.0, 360.0) - 180.0)
		if adiff <= 28.0:
			return prev_dir
	if deg >= 337.5 or deg < 22.5:
		return "down"
	elif deg < 67.5:
		return "down_right"
	elif deg < 112.5:
		return "right"
	elif deg < 157.5:
		return "up_right"
	elif deg < 202.5:
		return "up"
	elif deg < 247.5:
		return "up_left"
	elif deg < 292.5:
		return "left"
	return "down_left"

func _load_npc_6f_walk_tex(walk_path: String, suffix: String) -> Texture2D:
	if walk_path.is_empty() or not walk_path.ends_with(".png"):
		return null
	var p := walk_path.substr(0, walk_path.length() - 4) + "-" + suffix + "-6f.png"
	var abs_p := ProjectSettings.globalize_path(p)
	if not (FileAccess.file_exists(abs_p) or ResourceLoader.exists(p)):
		return null
	return GameState.load_crisp_tex(p)

func _ensure_npc_6f_strips(ag: Dictionary) -> void:
	if bool(ag.get("_checked_6f", false)):
		return
	ag["_checked_6f"] = true
	var wtex: Texture2D = ag.get("walk_tex", null)
	if wtex == null:
		return
	var wp := str(wtex.get_meta("src_res_path", "")) if wtex.has_meta("src_res_path") else wtex.resource_path
	if wp.is_empty():
		return
	if ag.get("walk_side_6f", null) == null:
		var s6 := _load_npc_6f_walk_tex(wp, "side")
		if s6 != null:
			ag["walk_side_6f"] = s6
	if ag.get("walk_up_6f", null) == null:
		var u6 := _load_npc_6f_walk_tex(wp, "up")
		if u6 != null:
			ag["walk_up_6f"] = u6
	if ag.get("walk_down_6f", null) == null:
		var d6 := _load_npc_6f_walk_tex(wp, "down")
		if d6 != null:
			ag["walk_down_6f"] = d6

func _npc_walk_strip_for_dir(ag: Dictionary, dir8: String) -> Dictionary:
	_ensure_npc_6f_strips(ag)
	if dir8 in ["right", "down_right", "up_right"]:
		var s6: Texture2D = ag.get("walk_side_6f", null)
		if s6 != null:
			return {"tex": s6, "frames": 6, "flip": false}
	elif dir8 in ["left", "down_left", "up_left"]:
		var s6l: Texture2D = ag.get("walk_side_6f", null)
		if s6l != null:
			return {"tex": s6l, "frames": 6, "flip": true}
	elif dir8 == "up":
		var u6: Texture2D = ag.get("walk_up_6f", null)
		if u6 != null:
			return {"tex": u6, "frames": 6, "flip": false}
	elif dir8 == "down":
		var d6: Texture2D = ag.get("walk_down_6f", null)
		if d6 != null:
			return {"tex": d6, "frames": 6, "flip": false}
	return {}

func _set_npc_walk_frame(ag: Dictionary, dir8: String, frame_idx: int, is_moving: bool = false) -> void:
	var sp: Sprite3D = ag["sprite"]
	if sp == null:
		return
	if is_moving:
		var strip := _npc_walk_strip_for_dir(ag, dir8)
		if not strip.is_empty():
			var stex: Texture2D = strip["tex"]
			var nf: int = maxi(1, int(strip["frames"]))
			var scw := float(stex.get_width()) / float(nf)
			var sch := float(stex.get_height())
			sp.texture = stex
			sp.region_enabled = true
			sp.region_rect = Rect2(float(posmod(frame_idx, nf)) * scw, 0.0, scw, sch)
			sp.pixel_size = float(ag["height"]) / maxf(1.0, sch)
			sp.offset = Vector2(-scw * 0.5, 0.0)
			sp.flip_h = bool(strip["flip"])
			var scmat := sp.material_override as ShaderMaterial
			if scmat != null:
				scmat.set_shader_parameter("sprite_tex", stex)
			return
	var wtex: Texture2D = ag.get("walk_tex", null)
	if wtex == null:
		return
	# When standing still / turning to look (not mid-stride), use 4x2 diagonal sheet if available for true 8-way facing!
	var dtex: Texture2D = ag.get("walk_diag_tex", null)
	if not is_moving and dtex != null and dir8 in ["down_right", "down_left", "up_right", "up_left"]:
		var dcw := float(dtex.get_width()) / 4.0
		var dch := float(dtex.get_height()) / 2.0
		var drow := 1 if dir8 in ["up_right", "up_left"] else 0
		var dflip := dir8 in ["down_left", "up_left"]
		sp.texture = dtex
		sp.region_enabled = true
		sp.region_rect = Rect2(float(posmod(frame_idx, 4)) * dcw, float(drow) * dch, dcw, dch)
		sp.pixel_size = float(ag["height"]) / maxf(1.0, dch)
		sp.offset = Vector2(-dcw * 0.5, 0.0)
		sp.flip_h = dflip
		var dcmat := sp.material_override as ShaderMaterial
		if dcmat != null:
			dcmat.set_shader_parameter("sprite_tex", dtex)
		return
	# Use consistent 4-directional cardinal sheets across all 4 frames so NPCs NEVER head-snap SE->S->SE->S mid-stride!
	var tex_use: Texture2D = wtex
	var cw := float(tex_use.get_width()) / 4.0
	var ch := float(tex_use.get_height()) / 3.0
	var row := 0
	var flip := false
	if dir8 in ["right", "down_right", "up_right"]:
		row = 1; flip = false
	elif dir8 in ["left", "down_left", "up_left"]:
		row = 1; flip = true
	elif dir8 == "up":
		row = 2; flip = false
	else:
		row = 0; flip = false
	sp.texture = tex_use
	sp.region_enabled = true
	sp.region_rect = Rect2(float(posmod(frame_idx, 4)) * cw, float(row) * ch, cw, ch)
	sp.pixel_size = float(ag["height"]) / maxf(1.0, ch)
	sp.offset = Vector2(-cw * 0.5, 0.0)
	sp.flip_h = flip
	var cmat := sp.material_override as ShaderMaterial
	if cmat != null:
		cmat.set_shader_parameter("sprite_tex", tex_use)

func _advance_npc_walk_cycle(ag: Dictionary, dir8: String, step_dist: float, stride_4f: float = 1.48) -> float:
	var strip := _npc_walk_strip_for_dir(ag, dir8)
	var nf := 6 if not strip.is_empty() else 4
	var stride := (stride_4f * 1.08) if nf == 6 else stride_4f
	var prev_nf := int(ag.get("_walk_nf", nf))
	var cur_wp := float(ag.get("walk_phase", 0.0))
	if prev_nf != nf and prev_nf > 0:
		cur_wp = fposmod(cur_wp / float(prev_nf), 1.0) * float(nf)
	ag["_walk_nf"] = nf
	var wp := fposmod(cur_wp + (step_dist / maxf(0.1, stride)) * float(nf), float(nf))
	ag["walk_phase"] = wp
	_set_npc_walk_frame(ag, dir8, int(floor(wp)) % nf, true)
	return wp / float(nf)

func _set_npc_tend_frame(ag: Dictionary, frame_idx: int, flip_h: bool = false) -> void:
	var sp: Sprite3D = ag["sprite"]
	var ttex: Texture2D = ag.get("tend_tex", null)
	if sp == null or ttex == null:
		return
	var cw := float(ttex.get_width()) / 2.0
	var ch := float(ttex.get_height())
	sp.texture = ttex
	sp.region_enabled = true
	sp.region_rect = Rect2(float(frame_idx % 2) * cw, 0.0, cw, ch)
	sp.pixel_size = float(ag["height"]) / maxf(1.0, ch)
	sp.offset = Vector2(-cw * 0.5, 0.0)
	sp.flip_h = flip_h
	var cmat := sp.material_override as ShaderMaterial
	if cmat != null:
		cmat.set_shader_parameter("sprite_tex", ttex)

func _set_npc_action_frame(ag: Dictionary, tex: Texture2D, frame_idx: int, n_frames: int, flip_h: bool = false, height_mult: float = 1.0) -> void:
	var sp: Sprite3D = ag["sprite"]
	if sp == null or tex == null:
		return
	var nf := maxi(1, n_frames)
	var cw := float(tex.get_width()) / float(nf)
	var ch := float(tex.get_height())
	sp.texture = tex
	sp.region_enabled = true
	sp.region_rect = Rect2(float(frame_idx % nf) * cw, 0.0, cw, ch)
	sp.pixel_size = (float(ag["height"]) * height_mult) / maxf(1.0, ch)
	sp.offset = Vector2(-cw * 0.5, 0.0)
	sp.flip_h = flip_h
	var cmat := sp.material_override as ShaderMaterial
	if cmat != null:
		cmat.set_shader_parameter("sprite_tex", tex)

func _get_soft_dot_tex() -> ImageTexture:
	if _soft_dot_tex != null:
		return _soft_dot_tex
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) + 0.5) / float(sz) * 2.0 - 1.0
			var ny := (float(y) + 0.5) / float(sz) * 2.0 - 1.0
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf(1.0 - smoothstep(0.45, 0.98, d), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_soft_dot_tex = ImageTexture.create_from_image(img)
	return _soft_dot_tex

func _spawn_micro_particle(pos: Vector3, vel: Vector3, col: Color, size: float, life: float, grav: float = 4.2) -> void:
	if _micro_particles.size() >= 110:
		return
	if _micro_particle_root == null or not is_instance_valid(_micro_particle_root):
		_micro_particle_root = Node3D.new()
		_micro_particle_root.name = "WorldMicroParticles"
		add_child(_micro_particle_root)
	if _micro_particle_mesh == null:
		_micro_particle_mesh = QuadMesh.new()
		_micro_particle_mesh.size = Vector2(1.0, 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _micro_particle_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_soft_dot_tex()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.no_depth_test = false
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	mi.scale = Vector3(size, size, size)
	_micro_particle_root.add_child(mi)
	_micro_particles.append({
		"node": mi,
		"mat": mat,
		"vel": vel,
		"life": life,
		"max_life": life,
		"grav": grav,
		"base_a": col.a,
		"base_size": size,
	})

func _update_micro_particles(delta: float) -> void:
	var idx := _micro_particles.size() - 1
	while idx >= 0:
		var p: Dictionary = _micro_particles[idx]
		var life := float(p["life"]) - delta
		var mi: MeshInstance3D = p["node"]
		if life <= 0.0 or mi == null or not is_instance_valid(mi):
			if mi != null and is_instance_valid(mi):
				mi.queue_free()
			_micro_particles.remove_at(idx)
		else:
			p["life"] = life
			var vel: Vector3 = p["vel"]
			vel.y -= float(p["grav"]) * delta
			p["vel"] = vel
			mi.position += vel * delta
			var frac := clampf(life / maxf(0.05, float(p["max_life"])), 0.0, 1.0)
			var mat: StandardMaterial3D = p["mat"]
			mat.albedo_color.a = float(p["base_a"]) * frac
			var sz := float(p["base_size"]) * (0.65 + 0.35 * frac)
			mi.scale = Vector3(sz, sz, sz)
		idx -= 1

func _ensure_npc_rain_umbrella(_ag: Dictionary) -> Sprite3D:
	return null

func _update_npc_rain_umbrella(_ag: Dictionary, _delta: float, _t: float, _hands_busy: bool) -> void:
	pass

func _update_stage_routine(ag: Dictionary, ag_idx: int, delta: float, t: float) -> bool:
	# Returns true if the NPC's hands are actively busy with a two-handed chore (stows umbrella cleanly).
	var stages: Array = ag.get("stages", [])
	if stages.is_empty():
		return false
	var node: Node3D = ag["node"]
	var sp: Sprite3D = ag["sprite"]
	var inter: Dictionary = ag["interactable"]
	var sidx := clampi(int(ag.get("stage_idx", 0)), 0, stages.size() - 1)
	var stg: Dictionary = stages[sidx]
	var kind := str(stg.get("kind", "action"))
	var ph := float(ag.get("phase", 0.0))
	var hands_busy := false

	if kind == "walk":
		var path: Array = stg.get("path", [])
		var wp_i := clampi(int(ag.get("stage_wp_idx", 0)), 0, maxi(0, path.size() - 1))
		if path.is_empty():
			ag["stage_idx"] = (sidx + 1) % stages.size()
			return false
		var tgt: Vector2 = path[wp_i]
		var cur := Vector2(node.position.x, node.position.z)
		var diff := tgt - cur
		if diff.length() <= 0.18:
			node.position.x = tgt.x
			node.position.z = tgt.y
			node.position.y = _sample_ground_y(tgt.x, tgt.y)
			sp.position.y = -0.04
			sp.rotation_degrees.z = 0.0
			wp_i += 1
			if wp_i >= path.size():
				ag["stage_wp_idx"] = 0
				var next_i := (sidx + 1) % stages.size()
				ag["stage_idx"] = next_i
				var nstg: Dictionary = stages[next_i]
				var dmin := float(nstg.get("dur_min", 14.0))
				var dmax := float(nstg.get("dur_max", 24.0))
				# Huntsman Dain lingers even longer warming hands by the fire at Dusk & Night!
				if str(nstg.get("action_id", "")) == "warm" and GameState.time_of_day != "day":
					dmin *= 1.45; dmax *= 1.45
				ag["stage_timer"] = randf_range(dmin, dmax)
				ag["action_phase"] = 0.0
				ag["action_last_pulse"] = -1
			else:
				ag["stage_wp_idx"] = wp_i
		else:
			var steer := diff.normalized()
			# Curated stage paths already hug clean walkways — apply ONLY gentle campfire/NPC separation (never stall against fences!)
			for cf_key in _campfires.keys():
				var cf: Dictionary = _campfires[cf_key]
				var cf_pos: Vector2 = cf.get("pos_xz", Vector2.ZERO)
				var dvf := cur - cf_pos
				var dlf := dvf.length()
				if dlf < 1.25 and dlf > 0.001:
					steer += (dvf / dlf) * ((1.25 - dlf) / 1.25) * 1.6
			for j in range(_npc_agents.size()):
				if ag_idx == j:
					continue
				var on: Node3D = _npc_agents[j]["node"]
				if on == null:
					continue
				var dv2 := cur - Vector2(on.position.x, on.position.z)
				var dl2 := dv2.length()
				if dl2 < 1.10 and dl2 > 0.001:
					steer += (dv2 / dl2) * ((1.10 - dl2) / 1.10) * 1.2
			# Ensure steering never pushes NPC backward into a mid-stride freeze!
			if steer.dot(diff.normalized()) < 0.25:
				steer = diff.normalized()
			elif steer.length() > 0.05:
				steer = steer.normalized()
			var spd := float(stg.get("speed", 1.32))
			var step_dist := minf(diff.length(), spd * delta)
			node.position.x += steer.x * step_dist
			node.position.z += steer.y * step_dist
			node.position.y = _sample_ground_y(node.position.x, node.position.z)
			var prev_d8 := str(ag.get("dir8", "down"))
			var d8 := _vec_to_dir8(steer.x, steer.y, prev_d8, false)
			ag["dir4"] = d8
			ag["dir8"] = d8
			if step_dist > 0.001:
				var wnorm := _advance_npc_walk_cycle(ag, d8, step_dist, 1.48)
				sp.position.y = -0.04 + absf(sin(wnorm * TAU)) * 0.028
				sp.rotation_degrees.z = clampf(-steer.x * 1.4, -1.6, 1.6)
			else:
				_set_npc_walk_frame(ag, d8, 1)
				sp.position.y = -0.04
				sp.rotation_degrees.z = 0.0
	else:
		var aid := str(stg.get("action_id", "inspect"))
		var rem := float(ag.get("stage_timer", 16.0)) - delta
		ag["stage_timer"] = rem
		var ap := float(ag.get("action_phase", 0.0)) + delta
		ag["action_phase"] = ap
		var atexs: Dictionary = ag.get("action_textures", {})
		var tkey := str(stg.get("tex_key", ""))
		var atex: Texture2D = atexs.get(tkey, null)
		var fx_xz: Vector2 = stg.get("fx_xz", Vector2(node.position.x, node.position.z))
		var fx_gy := _sample_ground_y(fx_xz.x, fx_xz.y)

		if aid == "chop" and atex != null:
			hands_busy = true
			# Natural firewood splitting cadence: upright log sits on stump during Ready & Windup -> splits into 2 tumbling log halves on strike!
			var cyc := 2.15
			var c_num := int(floor(ap / cyc))
			var ct := fposmod(ap, cyc)
			var f_idx := 0
			if ct < 0.72:
				f_idx = 0
				if _rowan_stump_log != null and is_instance_valid(_rowan_stump_log):
					_rowan_stump_log.visible = (ct >= 0.22)
			elif ct < 1.18:
				f_idx = 1
				if _rowan_stump_log != null and is_instance_valid(_rowan_stump_log):
					_rowan_stump_log.visible = true
			elif ct < 1.48:
				f_idx = 2
				if _rowan_stump_log != null and is_instance_valid(_rowan_stump_log):
					_rowan_stump_log.visible = false
				if int(ag.get("action_last_pulse", -1)) != c_num:
					ag["action_last_pulse"] = c_num
					# Launch two hand-painted tumbling split firewood halves off the chopping block!
					var half_tex := GameState.load_crisp_tex("res://assets/sprites/prop-split-log-half.png")
					for h_sign: float in [-1.0, 1.0]:
						var hsp := Sprite3D.new()
						hsp.texture = half_tex
						if half_tex != null:
							hsp.pixel_size = 0.22 / maxf(1.0, float(half_tex.get_height()))
						hsp.centered = true
						hsp.flip_h = (h_sign < 0.0)
						hsp.shaded = true
						hsp.double_sided = true
						hsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
						hsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
						hsp.position = Vector3(fx_xz.x + h_sign * 0.10, fx_gy + 0.62, fx_xz.y + 0.08)
						hsp.rotation_degrees = Vector3(-18.0, 0.0, h_sign * 14.0)
						hsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
						add_child(hsp)
						_split_log_pieces.append({
							"node": hsp, "mat": null,
							"vel": Vector3(h_sign * randf_range(1.10, 1.48), randf_range(1.65, 2.20), randf_range(0.22, 0.68)),
							"rot_v": Vector3(0.0, 0.0, -h_sign * randf_range(5.5, 8.8)),
							"floor_y": fx_gy + 0.14, "life": 1.65, "max_life": 1.65,
						})
					for _k in range(5):
						_spawn_micro_particle(
							Vector3(fx_xz.x + randf_range(-0.14, 0.14), fx_gy + 0.50, fx_xz.y + randf_range(-0.10, 0.10)),
							Vector3(randf_range(-1.4, 1.2), randf_range(1.6, 2.8), randf_range(-0.8, 0.8)),
							Color(0.84, 0.66, 0.42, 0.95), randf_range(0.055, 0.085), randf_range(0.42, 0.68), 6.2
						)
					if player != null and Vector2(player.global_position.x, player.global_position.z).distance_to(fx_xz) < 15.0:
						AudioManager.wood_chop_soft()
			else:
				f_idx = 3
				if _rowan_stump_log != null and is_instance_valid(_rowan_stump_log):
					_rowan_stump_log.visible = false
			_set_npc_action_frame(ag, atex, f_idx, 4, bool(stg.get("flip_h", false)), float(stg.get("height_mult", 1.125)))
			sp.position.y = -0.04
			sp.rotation_degrees.z = 0.0
		elif aid == "sweep" and atex != null:
			hands_busy = true
			var cyc := 1.48
			var c_num := int(floor(ap / cyc))
			var f_idx := int(floor(fposmod(ap, cyc) / (cyc * 0.25))) % 4
			if f_idx == 2 and int(ag.get("action_last_pulse", -1)) != c_num:
				ag["action_last_pulse"] = c_num
				for _k in range(3):
					_spawn_micro_particle(
						Vector3(fx_xz.x + randf_range(-0.22, 0.22), fx_gy + 0.08, fx_xz.y + randf_range(-0.12, 0.12)),
						Vector3(randf_range(-0.45, 0.15), randf_range(0.28, 0.55), randf_range(-0.2, 0.2)),
						Color(0.86, 0.80, 0.68, 0.42), randf_range(0.08, 0.13), randf_range(0.55, 0.85), 0.35
					)
			_set_npc_action_frame(ag, atex, f_idx, 4, bool(stg.get("flip_h", false)), 1.0)
			sp.position.y = -0.04
			sp.rotation_degrees.z = sin(ap * 4.2 + ph) * 0.9
		elif aid == "kneel" and atex != null:
			hands_busy = true
			var f_idx := int(floor(ap / 1.45)) % 2
			_set_npc_action_frame(ag, atex, f_idx, 2, bool(stg.get("flip_h", false)), 1.0)
			sp.position.y = -0.04
			sp.rotation_degrees.z = sin(t * 1.4 + ph) * 0.7
		elif aid == "feed" and atex != null:
			hands_busy = true
			var cyc := 2.15
			var c_num := int(floor(ap / cyc))
			var ct := fposmod(ap, cyc)
			var f_idx := 1 if (ct >= 0.85 and ct < 1.55) else 0
			if f_idx == 1 and int(ag.get("action_last_pulse", -1)) != c_num:
				ag["action_last_pulse"] = c_num
				_chicken_feed_target = fx_xz
				_chicken_feed_timer = 5.5
				for _k in range(8):
					_spawn_micro_particle(
						Vector3(node.position.x + 0.38, node.position.y + 1.05, node.position.z + 0.20),
						Vector3(randf_range(0.45, 1.35), randf_range(0.85, 1.55), randf_range(0.85, 1.75)),
						Color(0.98, 0.84, 0.36, 0.95), randf_range(0.045, 0.065), randf_range(0.65, 0.95), 4.6
					)
			_set_npc_action_frame(ag, atex, f_idx, 2, bool(stg.get("flip_h", false)), 1.0)
			sp.position.y = -0.04
			sp.rotation_degrees.z = (-1.1 if f_idx == 1 else 0.4)
		elif aid == "sit_fire" and atex != null:
			hands_busy = true
			var f_idx := int(floor(ap / 3.4)) % 2
			_set_npc_action_frame(ag, atex, f_idx, 2, bool(stg.get("flip_h", false)), float(stg.get("height_mult", 0.64)))
			sp.position.y = -0.06
			sp.rotation_degrees.z = 0.0
		elif aid == "hide" and atex != null:
			hands_busy = true
			var f_idx := int(floor(ap / 1.55)) % 2
			_set_npc_action_frame(ag, atex, f_idx, 2, bool(stg.get("flip_h", false)), 1.0)
			sp.position.y = -0.04
			sp.rotation_degrees.z = (-1.1 + sin(t * 2.8 + ph) * 0.7) if f_idx == 1 else (sin(t * 1.1 + ph) * 0.5)
		elif aid == "warm" and atex != null:
			hands_busy = true
			var f_idx := int(floor(ap / 2.2)) % 2
			_set_npc_action_frame(ag, atex, f_idx, 2, bool(stg.get("flip_h", false)), 1.0)
			sp.position.y = -0.04
			sp.rotation_degrees.z = sin(t * 1.2 + ph) * 0.65
		else:
			var fdir := str(stg.get("face_dir", "down"))
			var adir := str(stg.get("alt_dir", fdir))
			var use_d := adir if (int(floor(ap / 3.4)) % 2 == 1) else fdir
			ag["dir4"] = use_d
			ag["dir8"] = use_d
			_set_npc_walk_frame(ag, use_d, 1)
			sp.position.y = -0.04
			sp.rotation_degrees.z = 0.0

		if rem <= 0.0:
			ag["stage_idx"] = (sidx + 1) % stages.size()
			ag["stage_wp_idx"] = 0
			ag["walk_phase"] = 0.0
			sp.rotation_degrees.z = 0.0
			sp.position.y = -0.04

	var live_xz := Vector2(node.position.x, node.position.z)
	inter["pos_xz"] = live_xz
	inter["pos_y"] = node.position.y
	inter["ring_xz"] = live_xz
	inter["walk_xz"] = live_xz + Vector2(0.0, 1.42)
	return hands_busy

func _set_npc_fishing_sprite(ag: Dictionary) -> void:
	var sp: Sprite3D = ag["sprite"]
	var ftex: Texture2D = ag.get("fish_tex", null)
	if sp == null or ftex == null:
		return
	var fcx: float = float(ag.get("fish_foot_cx", 100.0))
	var fflip: bool = bool(ag.get("fish_flip_h", false))
	sp.region_enabled = false
	sp.texture = ftex
	sp.pixel_size = float(ag["height"]) / maxf(1.0, float(ftex.get_height()))
	sp.flip_h = fflip
	sp.offset = Vector2(-(float(ftex.get_width()) - fcx) if fflip else -fcx, 0.0)
	var cmat := sp.material_override as ShaderMaterial
	if cmat != null:
		cmat.set_shader_parameter("sprite_tex", ftex)

func _set_npc_idle_facing(ag: Dictionary, dx: float, dz: float) -> void:
	var sp: Sprite3D = ag["sprite"]
	if sp == null:
		return
	if ag.get("walk_tex", null) != null:
		var has_diag: bool = (ag.get("walk_diag_tex", null) != null)
		var d8 := _vec_to_dir8(dx, dz, "", has_diag)
		ag["dir4"] = d8
		ag["dir8"] = d8
		sp.rotation_degrees.y = 0.0
		sp.rotation_degrees.z = 0.0
		sp.scale = Vector3.ONE
		# Frame 1 of each row is the clean upright neutral standing pose facing that exact direction!
		_set_npc_walk_frame(ag, d8, 1)
	else:
		var itex: Texture2D = ag["idle_tex"]
		var chosen_tex: Texture2D = itex
		var flip_x := false
		var use_yaw := true
		var rtex: Texture2D = ag.get("dir_tex_right", null)
		var utex: Texture2D = ag.get("dir_tex_up", null)
		if rtex != null and absf(dx) > absf(dz) * 0.72:
			chosen_tex = rtex
			flip_x = (dx < 0.0)
			use_yaw = false
		elif utex != null and dz < -0.25 and absf(dz) >= absf(dx) * 0.72:
			chosen_tex = utex
			flip_x = false
			use_yaw = false
		if chosen_tex != null:
			sp.region_enabled = false
			sp.hframes = 1
			sp.vframes = 1
			sp.frame = 0
			sp.texture = chosen_tex
			sp.pixel_size = float(ag["height"]) / maxf(1.0, float(chosen_tex.get_height()))
			sp.offset = Vector2(-float(chosen_tex.get_width()) * 0.5, 0.0)
			sp.flip_h = flip_x
			var yaw_deg := clampf(rad_to_deg(atan2(dx, maxf(dz, 0.35))) * 0.42, -22.0, 22.0) if use_yaw else 0.0
			sp.rotation_degrees.y = yaw_deg
			var cmat := sp.material_override as ShaderMaterial
			if cmat != null:
				cmat.set_shader_parameter("sprite_tex", chosen_tex)

func _update_pond_angler_routine(ag: Dictionary, delta: float, t: float) -> void:
	var node: Node3D = ag["node"]
	var sp: Sprite3D = ag["sprite"]
	var inter: Dictionary = ag["interactable"]
	var rig: Dictionary = ag.get("angler_rig", {})
	var rstate := str(ag.get("routine_state", "fishing"))
	var rtimer := float(ag.get("routine_timer", 40.0))
	var fish_xz: Vector2 = ag.get("fish_pos_xz", Vector2(node.position.x, node.position.z))
	var rack_xz: Vector2 = ag.get("rack_stand_xz", fish_xz)
	var ph: float = float(ag.get("phase", 0.0))

	if rstate == "fishing":
		if not rig.is_empty():
			rig["active"] = true
		if sp.texture != ag.get("fish_tex", null):
			_set_npc_fishing_sprite(ag)
		rtimer -= delta
		ag["routine_timer"] = rtimer
		if rtimer <= 0.0:
			# Stow pole cleanly & walk over to tend the fish drying rack!
			if not rig.is_empty():
				rig["active"] = false
			sp.rotation_degrees.y = 0.0
			sp.rotation_degrees.z = 0.0
			sp.scale = Vector3.ONE
			ag["routine_state"] = "walk_to_rack"
			ag["walk_phase"] = 0.0
	elif rstate == "walk_to_rack" or rstate == "walk_to_fish":
		if not rig.is_empty():
			rig["active"] = false
		var tgt_xz: Vector2 = rack_xz if rstate == "walk_to_rack" else fish_xz
		var cur := Vector2(node.position.x, node.position.z)
		var diff := tgt_xz - cur
		if diff.length() <= 0.16:
			node.position.x = tgt_xz.x
			node.position.z = tgt_xz.y
			node.position.y = _sample_ground_y(tgt_xz.x, tgt_xz.y)
			sp.position.y = -0.04
			sp.rotation_degrees.z = 0.0
			if rstate == "walk_to_rack":
				ag["routine_state"] = "tending_rack"
				ag["routine_timer"] = randf_range(85.0, 130.0)
				ag["tend_reach_active"] = false
				ag["tend_sub_timer"] = randf_range(1.6, 3.2)
				_set_npc_tend_frame(ag, 0, false)
			else:
				ag["routine_state"] = "fishing"
				ag["routine_timer"] = randf_range(105.0, 155.0)
				_set_npc_fishing_sprite(ag)
				if not rig.is_empty():
					rig["active"] = true
					if player != null and Vector2(player.global_position.x, player.global_position.z).distance_to(fish_xz) < 16.0:
						AudioManager.splash()
		else:
			var steer := diff.normalized()
			var step_dist := minf(diff.length(), float(ag.get("move_speed", 1.28)) * delta)
			node.position.x += steer.x * step_dist
			node.position.z += steer.y * step_dist
			node.position.y = _sample_ground_y(node.position.x, node.position.z)
			var prev_d8 := str(ag.get("dir8", "down"))
			var d8 := _vec_to_dir8(steer.x, steer.y, prev_d8, ag.get("walk_diag_tex", null) != null)
			ag["dir4"] = d8
			ag["dir8"] = d8
			var wnorm_p := _advance_npc_walk_cycle(ag, d8, step_dist, 1.48)
			sp.position.y = -0.04 + absf(sin(wnorm_p * TAU)) * 0.028
			sp.rotation_degrees.z = clampf(-steer.x * 1.4, -1.6, 1.6)
	elif rstate == "tending_rack":
		if not rig.is_empty():
			rig["active"] = false
		var sub_t := float(ag.get("tend_sub_timer", 2.4)) - delta
		var reach_on := bool(ag.get("tend_reach_active", false))
		if sub_t <= 0.0:
			reach_on = not reach_on
			ag["tend_reach_active"] = reach_on
			sub_t = randf_range(1.5, 2.8) if reach_on else randf_range(2.6, 5.4)
		ag["tend_sub_timer"] = sub_t
		_set_npc_tend_frame(ag, 1 if reach_on else 0, false)
		# Gentle living arm-adjust lean & breathing while tending the hanging fish!
		sp.rotation_degrees.z = (-1.6 + sin(t * 2.6 + ph) * 0.9) if reach_on else (sin(t * 1.2 + ph) * 0.65)
		sp.rotation_degrees.y = sin(t * 0.85 + ph) * 2.2
		sp.position.y = -0.04 + (0.012 if reach_on else 0.0)
		rtimer -= delta
		ag["routine_timer"] = rtimer
		if rtimer <= 0.0:
			sp.rotation_degrees.y = 0.0
			sp.rotation_degrees.z = 0.0
			ag["routine_state"] = "walk_to_fish"
			ag["walk_phase"] = 0.0

	var live_xz := Vector2(node.position.x, node.position.z)
	inter["pos_xz"] = live_xz
	inter["pos_y"] = node.position.y
	inter["ring_xz"] = live_xz
	inter["walk_xz"] = live_xz + Vector2(1.45, 0.55)

func _update_living_npcs(delta: float, t: float) -> void:
	var base_mod := Color(1.0, 0.96, 0.89, 1.0)
	var flash_mod := Color(1.78, 1.65, 1.28, 1.0)
	for i in range(_npc_agents.size()):
		var ag: Dictionary = _npc_agents[i]
		var node: Node3D = ag["node"]
		var sp: Sprite3D = ag["sprite"]
		var inter: Dictionary = ag["interactable"]
		var phase: float = float(ag["phase"])
		if node == null or sp == null:
			continue

		# Crisp warm click highlight flash when clicked/tapped (shows immediately that the NPC was selected!)
		var ht: float = float(ag.get("highlight_timer", 0.0))
		var cur_tint := base_mod
		if ht > 0.0:
			ht = maxf(0.0, ht - delta)
			ag["highlight_timer"] = ht
			var glow_k := sin(clampf(ht / 0.52, 0.0, 1.0) * PI)
			cur_tint = base_mod.lerp(flash_mod, glow_k)
		sp.modulate = cur_tint
		var cmat := sp.material_override as ShaderMaterial
		if cmat != null:
			cmat.set_shader_parameter("sprite_tint", cur_tint)

		node.scale.y = 1.0 + sin(t * 2.2 + phase) * 0.008

		var pend_npc_id := ""
		if player != null and is_instance_valid(player):
			var pi_v: Variant = player.get("_pending_interact")
			if pi_v is Dictionary and str((pi_v as Dictionary).get("kind", "")) == "npc":
				pend_npc_id = str((pi_v as Dictionary).get("id", ""))

		if (str(ag["id"]) == _talking_npc_id or (not pend_npc_id.is_empty() and str(ag["id"]) == pend_npc_id)) and player != null:
			# Pause the NPC immediately when clicked or talking so they NEVER walk away behind obstacles while you approach!
			var rig_t: Dictionary = ag.get("angler_rig", {})
			if str(ag.get("routine", "")) == "pond_angler" and not rig_t.is_empty():
				rig_t["active"] = false
			var dx_t := player.global_position.x - node.position.x
			var dz_t := player.global_position.z - node.position.z
			_set_npc_idle_facing(ag, dx_t, dz_t)
			if str(ag["id"]) == _talking_npc_id:
				player.face_toward_xz(Vector2(node.position.x, node.position.z))
			sp.position.y = lerpf(sp.position.y, -0.04, clampf(delta * 10.0, 0.0, 1.0))
			sp.rotation_degrees.z = 0.0
			continue

		# Scripted Main-Story Movement (runs smoothly EVEN while player.input_locked is true!)
		if str(ag.get("routine", "")) == "scripted_walk":
			var spath: Array = ag.get("scripted_path", [])
			var sidx := int(ag.get("scripted_wp_idx", 0))
			if sidx >= spath.size():
				ag["routine"] = str(ag.get("scripted_restore_routine", ""))
				sp.position.y = -0.04
				sp.rotation_degrees.z = 0.0
				_set_npc_walk_frame(ag, str(ag.get("dir4", "down")), 1)
				var done_cb: Callable = ag.get("scripted_on_done", Callable())
				ag["scripted_on_done"] = Callable()
				if done_cb.is_valid():
					done_cb.call()
				continue
			var stgt: Vector2 = spath[sidx]
			var scur := Vector2(node.position.x, node.position.z)
			var sdiff := stgt - scur
			while sdiff.length() < 0.25 and sidx + 1 < spath.size():
				sidx += 1
				ag["scripted_wp_idx"] = sidx
				stgt = spath[sidx]
				sdiff = stgt - scur
			if sdiff.length() < 0.25:
				ag["scripted_wp_idx"] = spath.size()
				continue
			var sdir := sdiff.normalized()
			var sspd := float(ag.get("scripted_speed", 2.10))
			var smove := minf(sspd * delta, sdiff.length())
			node.position.x += sdir.x * smove
			node.position.z += sdir.y * smove
			node.position.y = _sample_ground_y(node.position.x, node.position.z)
			ag["height"] = float(ag.get("base_height", 2.22))
			# Use crisp 4-way cardinal facing on dominant travel axis so 4-dir NPC sheets NEVER crab-walk sideways on diagonals!
			var sd4 := "down"
			if absf(sdir.y) >= absf(sdir.x) * 0.90:
				sd4 = "up" if sdir.y < 0.0 else "down"
			else:
				sd4 = "right" if sdir.x > 0.0 else "left"
			ag["dir4"] = sd4
			ag["dir8"] = sd4
			var swnorm := _advance_npc_walk_cycle(ag, sd4, smove, 1.54)
			sp.position.y = -0.04 + absf(sin(swnorm * TAU)) * 0.020
			sp.rotation_degrees.z = 0.0
			var slive := Vector2(node.position.x, node.position.z)
			inter["pos_xz"] = slive
			inter["pos_y"] = node.position.y
			inter["ring_xz"] = slive
			inter["walk_xz"] = slive + Vector2(0.0, 1.35)
			continue

		# Dedicated Living Daily Routine (Pond Angler Silas: Fish -> Stow Rod -> Walk to Rack -> Tend Fish -> Walk Back!)
		if str(ag.get("routine", "")) == "pond_angler":
			if not player.input_locked:
				_update_pond_angler_routine(ag, delta, t)
			continue

		# Dedicated Multi-Stage Living Routines (Rowan Chopping, Talia Sweeping, Milo Feeding/Kneeling, Hunter Camp Trio!)
		if str(ag.get("routine", "")) == "stages":
			if not player.input_locked:
				_update_stage_routine(ag, i, delta, t)
			continue

		if bool(ag["stationary"]) or player.input_locked:
			if str(ag["id"]) in ["angler_barnaby", "river_angler_hal"]:
				if ag.get("fish_tex", null) != null and sp.texture != ag["fish_tex"]:
					_set_npc_fishing_sprite(ag)
			else:
				sp.rotation_degrees.y = lerpf(sp.rotation_degrees.y, 0.0, clampf(delta * 6.0, 0.0, 1.0))
				sp.position.y = lerpf(sp.position.y, -0.04, clampf(delta * 10.0, 0.0, 1.0))
				sp.rotation_degrees.z = 0.0
				# Gently face forward again once the player walks away from a stationary shopkeeper!
				if bool(ag["stationary"]) and not player.input_locked and not bool(ag.get("lock_facing", false)) and ag.get("walk_tex", null) != null and str(ag.get("dir4", "down")) != "down" and player != null:
					var dist_away := Vector2(player.global_position.x - node.position.x, player.global_position.z - node.position.z).length()
					if dist_away > 4.5:
						ag["dir4"] = "down"
						ag["dir8"] = "down"
						_set_npc_walk_frame(ag, "down", 1)
			continue

		var wps: Array = ag["waypoints"]
		if wps.size() < 2:
			continue

		if float(ag["wait_timer"]) > 0.0:
			ag["wait_timer"] = float(ag["wait_timer"]) - delta
			# Calm natural pause: occasionally glance left/right/down without erratic 8-direction spinning!
			if ag["walk_tex"] != null:
				var lt_v := float(ag.get("look_timer", 3.6)) - delta
				if lt_v <= 0.0:
					lt_v = randf_range(3.2, 5.5)
					var look_dirs: Array[String] = ["down", "left", "right"]
					var next_d: String = look_dirs[randi() % look_dirs.size()]
					ag["dir4"] = next_d
					ag["dir8"] = next_d
				ag["look_timer"] = lt_v
				_set_npc_walk_frame(ag, str(ag.get("dir8", ag.get("dir4", "down"))), 1)
			sp.position.y = lerpf(sp.position.y, -0.04, clampf(delta * 10.0, 0.0, 1.0))
			sp.rotation_degrees.z = lerpf(sp.rotation_degrees.z, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			continue

		var wp_idx: int = clampi(int(ag["wp_idx"]), 0, wps.size() - 1)
		var tgt: Vector2 = wps[wp_idx]
		var cur := Vector2(node.position.x, node.position.z)
		var diff := tgt - cur
		if diff.length() < 0.35:
			if bool(ag.get("ping_pong", false)):
				var step_dir: int = int(ag.get("wp_step", 1))
				var nxt := wp_idx + step_dir
				if nxt >= wps.size() or nxt < 0:
					step_dir = -step_dir
					ag["wp_step"] = step_dir
					nxt = clampi(wp_idx + step_dir, 0, wps.size() - 1)
					# Longer scenic look-around pause at route endpoints before strolling back!
					ag["wait_timer"] = randf_range(4.5, 8.5)
				else:
					# Short natural pause (or keep strolling smoothly along mid-trail bends!)
					ag["wait_timer"] = randf_range(2.2, 5.2) if (randf() < 0.45) else 0.0
				ag["wp_idx"] = nxt
			else:
				ag["wp_idx"] = (wp_idx + 1) % wps.size()
				ag["wait_timer"] = randf_range(2.8, 6.0)
			ag["look_timer"] = randf_range(1.2, 2.4)
			# Naturally keep facing the exact direction the NPC walked instead of snapping south!
			if ag["walk_tex"] != null:
				_set_npc_walk_frame(ag, str(ag.get("dir8", ag.get("dir4", "down"))), 1)
			sp.rotation_degrees.z = 0.0
		else:
			var steer := diff.normalized()
			# Obstacle repulsion (Sunmeadow plaza props only in village + active campfires on all routes) + NPC & Player separation!
			if _is_sunmeadow_village():
				for obs in NPC_OBSTACLES:
					var op := Vector2(obs.x, obs.y)
					var dv := cur - op
					var dl := dv.length()
					if dl < obs.z and dl > 0.001:
						steer += (dv / dl) * ((obs.z - dl) / obs.z) * 2.4
			for cf_key in _campfires.keys():
				var cf: Dictionary = _campfires[cf_key]
				var cf_pos: Vector2 = cf.get("pos_xz", Vector2.ZERO)
				var dvf := cur - cf_pos
				var dlf := dvf.length()
				if dlf < 1.65 and dlf > 0.001:
					steer += (dvf / dlf) * ((1.65 - dlf) / 1.65) * 2.6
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
			var prev_x := node.position.x
			var prev_z := node.position.z
			var step_dist := float(ag["move_speed"]) * delta
			node.position.x += steer.x * step_dist
			node.position.z += steer.y * step_dist
			node.position.y = _sample_ground_y(node.position.x, node.position.z)
			var actual_moved := Vector2(node.position.x - prev_x, node.position.z - prev_z).length()

			# Choose exact 8-directional octant facing (with hysteresis!) & foot-locked 4-frame stride cycle (ZERO ice-skating!)
			var prev_d8 := str(ag.get("dir8", ag.get("dir4", "down")))
			var d8 := _vec_to_dir8(steer.x, steer.y, prev_d8, ag.get("walk_diag_tex", null) != null)
			ag["dir4"] = d8
			ag["dir8"] = d8
			var wnorm_w := _advance_npc_walk_cycle(ag, d8, actual_moved, 1.48)
			sp.position.y = -0.04 + absf(sin(wnorm_w * TAU)) * 0.030
			sp.rotation_degrees.z = clampf(-steer.x * 1.5, -1.8, 1.8)

			var live_xz := Vector2(node.position.x, node.position.z)
			inter["pos_xz"] = live_xz
			inter["pos_y"] = node.position.y
			inter["ring_xz"] = live_xz
			inter["walk_xz"] = live_xz + Vector2(0.0, 1.35)

func _update_occlusion_fade(delta: float) -> void:
	if player == null:
		return
	var px := player.global_position.x
	var pz := player.global_position.z
	var allow_all := bool(GameState.flags.get("fade_all_occluders", false))
	for occ in _occluders:
		if not is_instance_valid(occ["node"]) or not is_instance_valid(occ["sprite"]):
			continue
		var node: Node3D = occ["node"]
		var sp: Sprite3D = occ["sprite"]
		if not sp.visible:
			continue
		var is_core_occ := bool(occ.get("is_core", true))
		var target_tr := 0.0
		if is_core_occ or allow_all:
			var bx := node.global_position.x
			var bz := node.global_position.z
			var min_b := float(occ.get("min_behind", 2.20))
			var fade_amt := float(occ.get("fade_amt", 0.58))
			var behind := absf(px - bx) < float(occ["half_w"]) and pz < (bz - min_b) and pz > (bz - float(occ["depth_z"]))
			target_tr = fade_amt if behind else 0.0
		var cur_tr := lerpf(float(occ["cur_tr"]), target_tr, clampf(delta * 9.0, 0.0, 1.0))
		occ["cur_tr"] = cur_tr
		if cur_tr > 0.02:
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			sp.modulate.a = 1.0 - cur_tr
		else:
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.modulate.a = 1.0
		sp.transparency = 0.0

# ==============================================================================
# WOODCUTTING SYSTEM: CHOPPABLE TREES, NEW GROVES, STUMPS & REGROWTH TIMERS
# ==============================================================================
func _init_woodcutting_trees() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	var stump_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")
	var fruit_positions: Array[Vector2] = [Vector2(20.6, -13.0), Vector2(-20.4, -12.6)]

	# 1. Convert ALL existing non-harvestable village trees with 100% accurate sprite-to-species matching (using orig_tex_path!):
	#    Dense Lv.1 Meadow Birches everywhere, with just 2 Lv.15 Sunmeadow Oaks & 2 Lv.30 Highland Pines (properly labeled Pine, NEVER Oak!)
	#    and 2 Lv.45 Silver Willows along the riverbanks — while strictly keeping Sunapple & Blossom Peach trees untouched!
	#    Also validate EVERY tree against sunmeadow_splat.png so ZERO trees EVER stand inside a dirt or cobblestone road!
	var sm_sp_path := ProjectSettings.globalize_path("res://assets/textures/sunmeadow_splat.png")
	var sm_sp_img: Image = Image.load_from_file(sm_sp_path) if FileAccess.file_exists(sm_sp_path) else null
	var sm_sp_w := sm_sp_img.get_width() if sm_sp_img != null else 1
	var sm_sp_h := sm_sp_img.get_height() if sm_sp_img != null else 1
	var is_clear_of_sm_road := func(wx: float, wz: float, rad: float) -> bool:
		if sm_sp_img == null:
			return true
		var check_pts: Array[Vector2] = [Vector2(wx, wz)]
		if rad > 0.1:
			for ai in range(8):
				var ang := float(ai) * (TAU / 8.0)
				check_pts.append(Vector2(wx + cos(ang) * rad, wz + sin(ang) * rad))
		for pt in check_pts:
			var sx := clampi(int((pt.x + 48.0) / 96.0 * float(sm_sp_w)), 0, sm_sp_w - 1)
			var sy := clampi(int((pt.y + 42.0) / 80.0 * float(sm_sp_h)), 0, sm_sp_h - 1)
			var c := sm_sp_img.get_pixel(sx, sy)
			if c.r > 0.14 or c.g > 0.14:
				return false
		return true

	var oak_tex := GameState.load_crisp_tex("res://assets/sprites/prop-oak-25d.png")
	var birch_tex := GameState.load_crisp_tex("res://assets/sprites/prop-tree-birch-25d.png")
	var pine_tex := GameState.load_crisp_tex("res://assets/sprites/prop-pine-25d.png")
	var oaks_kept := 0
	var pines_kept := 0
	var idx := 0
	for child in props_root.get_children():
		if not (child is Node3D) or not child.name.begins_with("Tree"):
			continue
		var sp := child.get_node_or_null("Sprite") as Sprite3D
		if sp == null or sp.texture == null:
			continue
		var tpath := str(sp.get_meta("orig_tex_path", sp.texture.resource_path)).to_lower()
		if "sunapple" in tpath or "blossom" in tpath:
			continue
		var cxz := Vector2((child as Node3D).position.x, (child as Node3D).position.z)
		var is_fruit := false
		for fp in fruit_positions:
			if cxz.distance_to(fp) < 2.2:
				is_fruit = true
				break
		if is_fruit:
			continue
		var old_world_h := float(sp.texture.get_height()) * sp.pixel_size
		# Remove any legacy scene non-fruit tree whose trunk sits directly inside a village dirt/cobble road!
		if not is_clear_of_sm_road.call(cxz.x, cxz.y, 1.15):
			props_root.remove_child(child)
			child.queue_free()
			continue
		# Remove non-choppable legacy perimeter backdrop trees beyond the playable rim so ZERO unchoppable fake-wall trees remain!
		if cxz.x < -41.5 or cxz.x > 41.5 or cxz.y < -35.8 or cxz.y > 34.5:
			props_root.remove_child(child)
			child.queue_free()
			continue
		var species_id := "meadow_birch"
		if "pine" in tpath and pines_kept < 2:
			species_id = "highland_pine"
			pines_kept += 1
			if pine_tex != null:
				sp.texture = pine_tex
				sp.pixel_size = clampf(old_world_h, 7.2, 8.6) / maxf(1.0, float(pine_tex.get_height()))
				sp.offset = Vector2(-float(pine_tex.get_width()) * 0.5, 0.0)
		elif "oak" in tpath and oaks_kept < 2:
			species_id = "sunmeadow_oak"
			oaks_kept += 1
			if oak_tex != null:
				sp.texture = oak_tex
				sp.pixel_size = clampf(old_world_h, 7.2, 8.4) / maxf(1.0, float(oak_tex.get_height()))
				sp.offset = Vector2(-float(oak_tex.get_width()) * 0.5, 0.0)
		else:
			# Convert all other starter-area trees into dense Lv.1 Meadow Birches (matching sprite AND species 100%!)
			species_id = "meadow_birch"
			if birch_tex != null:
				sp.texture = birch_tex
				sp.pixel_size = clampf(old_world_h * 0.90, 6.4, 7.8) / maxf(1.0, float(birch_tex.get_height()))
				sp.offset = Vector2(-float(birch_tex.get_width()) * 0.5, 0.0)
		_register_timber_tree_node("timber_%03d" % idx, child as Node3D, sp, species_id, stump_tex)
		idx += 1

	# 2. Spawn dense Lv.1 Meadow Birch groves around Sunmeadow + 2 iconic riverbank Silver Willows (Lv.45)!
	#    Every single tree strictly validated clear of river water AND sunmeadow_splat.png dirt/cobble roads!
	var new_groves := [
		["meadow_birch",  Vector2(-6.8, 19.6),  6.9, false],
		["meadow_birch",  Vector2(23.5, 5.2),   7.1, false],
		["silver_willow", Vector2(-28.2, 18.2), 7.6, true],   # Iconic West Riverbank Willow (Lv.45)
		["silver_willow", Vector2(27.4, 7.6),   7.8, false],  # Iconic East Riverbank Willow (Lv.45)
		["meadow_birch",  Vector2(-37.8, 10.6), 7.1, false],
		["meadow_birch",  Vector2(30.2, 17.5),  7.0, true],   # Safely east of Timber Shed on open grass!
		["meadow_birch",  Vector2(-26.8, -30.5), 7.2, false],
		["meadow_birch",  Vector2(-6.8, -33.6),  7.1, true],
		["meadow_birch",  Vector2(6.8, -33.4),   7.0, false],
		["meadow_birch",  Vector2(28.0, -30.8),  7.2, true],
		["meadow_birch",  Vector2(-35.2, -16.8), 7.1, false],
		["meadow_birch",  Vector2(36.2, -16.4),  7.1, true],
		["meadow_birch",  Vector2(34.0, 24.8),   7.0, false],
		["meadow_birch",  Vector2(-16.2, -34.2), 7.3, false],
		["meadow_birch",  Vector2(16.6, -34.0),  7.2, true],
	]
	for g in new_groves:
		var sp_id: String = str(g[0])
		var pos_xz: Vector2 = g[1]
		var world_h: float = float(g[2])
		var flip_h: bool = bool(g[3])
		if pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(pos_xz.x, pos_xz.y):
			continue
		if not is_clear_of_sm_road.call(pos_xz.x, pos_xz.y, 1.45):
			continue
		# Prefix "Tree" ensures tall grass generator automatically keeps a clean 2.3m root clearing around every trunk!
		var holder := _spawn_extra_timber_tree(props_root, "TreeTimber_%03d" % idx, sp_id, pos_xz, world_h, flip_h)
		if holder != null:
			var sp := holder.get_node_or_null("Sprite") as Sprite3D
			_register_timber_tree_node("timber_%03d" % idx, holder, sp, sp_id, stump_tex)
			idx += 1

func _spawn_extra_timber_tree(parent: Node3D, node_name: String, species_id: String, pos_xz: Vector2, world_h: float, flip_h: bool) -> Node3D:
	var def: Dictionary = GameState.TIMBER_TREE_DB.get(species_id, {})
	if def.is_empty():
		return null
	var tex := GameState.load_crisp_tex(str(def["sprite"]))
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
	sp.position = Vector3(0.0, -0.22, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.42
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	# Grounded trunk collider so player walks cleanly around the trunk!
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.68
	cyl.height = 3.0
	cs.shape = cyl
	cs.position = Vector3(0.0, 1.4, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)

	# Soft feathered radial-oval canopy shade pool (ZERO square rectangle edges!)
	var sh_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for sy in range(64):
		for sx in range(64):
			var nx := (float(sx) - 31.5) / 30.0
			var ny := (float(sy) - 31.5) / 30.0
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * 0.44
			sh_img.set_pixel(sx, sy, Color(0.06, 0.12, 0.05, a))
	var sh_tex := ImageTexture.create_from_image(sh_img)
	var sh := MeshInstance3D.new()
	sh.name = "TreeCanopyShadow"
	var quad := QuadMesh.new()
	quad.size = Vector2(world_h * 0.66, world_h * 0.42)
	sh.mesh = quad
	sh.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	sh.position = Vector3(0.0, 0.04, 0.12)
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = sh_tex
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh.material_override = smat
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sh)

	# Register tree canopy as an optional non-core occluder (stays solid by default; fades only if "See-Through Objects: All Props & Trees" is ON!)
	var w_world := float(tex.get_width()) * sp.pixel_size
	var h_world := float(tex.get_height()) * sp.pixel_size
	_register_occluder(holder, sp, w_world * 0.34, h_world * 0.72, 0.65, 0.58, false)
	return holder

func _register_timber_tree_node(tree_id: String, holder: Node3D, sp: Sprite3D, species_id: String, stump_tex: Texture2D) -> void:
	var def: Dictionary = GameState.TIMBER_TREE_DB.get(species_id, GameState.TIMBER_TREE_DB["meadow_birch"])
	var pos_xz := Vector2(holder.position.x, holder.position.z)

	# Attach grounded mossy stump sprite (hidden until the tree is felled!)
	var stump_sp := Sprite3D.new()
	stump_sp.name = "FelledStump"
	stump_sp.texture = stump_tex
	stump_sp.centered = false
	if stump_tex != null:
		stump_sp.pixel_size = 1.48 / maxf(1.0, float(stump_tex.get_height()))
		stump_sp.offset = Vector2(-float(stump_tex.get_width()) * 0.5, 0.0)
	stump_sp.position = Vector3(0.0, -0.06, 0.02)
	stump_sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	stump_sp.shaded = true
	stump_sp.double_sided = true
	stump_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	stump_sp.alpha_scissor_threshold = 0.42
	stump_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	stump_sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	stump_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	stump_sp.visible = false
	holder.add_child(stump_sp)

	var shadow_node := holder.get_node_or_null("TreeCanopyShadow") as Node3D
	var inter_dict: Dictionary = {
		"kind": "timber_tree",
		"id": tree_id,
		"species_id": species_id,
		"is_felled": false,
		"label": "Chop %s (Lv.%d)" % [str(def["name"]), int(def["min_level"])],
		"pos_xz": pos_xz,
		"pos_y": holder.position.y,
		"walk_xz": pos_xz + Vector2(0.0, 1.65),
		"ring_xz": pos_xz,
		"click_radius": 2.35,
	}
	player.interactables.append(inter_dict)

	var magic_fx_root: Node3D = null
	if species_id == "ancient_aetherwood" or species_id == "golden_yew":
		magic_fx_root = _attach_magical_tree_fx(holder, sp, species_id)

	_timber_trees[tree_id] = {
		"id": tree_id,
		"species_id": species_id,
		"def": def,
		"holder": holder,
		"sprite": sp,
		"base_scale": sp.scale,
		"base_rot": sp.rotation_degrees,
		"stump": stump_sp,
		"shadow": shadow_node,
		"magic_fx": magic_fx_root,
		"pos_xz": pos_xz,
		"logs_left": randi_range(int(def["min_logs"]), int(def["max_logs"])),
		"felled": false,
		"respawn_at": 0.0,
		"interactable": inter_dict,
	}

func _get_firefly_glow_tex() -> ImageTexture:
	if _firefly_glow_tex != null:
		return _firefly_glow_tex
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(float(x) - half, float(y) - half).length() / half
			if d >= 1.0:
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.0))
			else:
				# Crisp bright starlight core + soft warm radial firefly halo!
				var core := pow(clampf(1.0 - d * 2.2, 0.0, 1.0), 1.6)
				var halo := pow(clampf(1.0 - d, 0.0, 1.0), 2.4) * 0.72
				var a := clampf(core + halo, 0.0, 1.0)
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_firefly_glow_tex = ImageTexture.create_from_image(img)
	return _firefly_glow_tex

func _attach_magical_tree_fx(holder: Node3D, sp: Sprite3D, species_id: String) -> Node3D:
	var fx_root := Node3D.new()
	fx_root.name = "MagicalCanopyFX"
	holder.add_child(fx_root)

	var is_aether := (species_id == "ancient_aetherwood")
	var tree_h := 7.6
	if sp != null and sp.texture != null:
		tree_h = clampf(float(sp.texture.get_height()) * sp.pixel_size * sp.scale.y, 5.8, 9.6)

	var glow_tex := _get_firefly_glow_tex()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(holder.position.x * 131.0 + holder.position.z * 257.0)) + (911 if is_aether else 407)

	# 1. Soft breathing OmniLight3D illuminating canopy, bark veins & surrounding grass!
	var lt := OmniLight3D.new()
	lt.light_color = Color(0.28, 0.96, 0.94) if is_aether else Color(1.0, 0.84, 0.34)
	lt.light_energy = 1.15 if is_aether else 0.55
	lt.omni_range = 7.4 if is_aether else 5.2
	lt.position = Vector3(0.0, tree_h * 0.44, 1.05)
	lt.shadow_enabled = false
	fx_root.add_child(lt)

	# 2. Living Firefly-like Aether/Golden Motes drifting & pulsing in and out across leaves & branches!
	var fireflies: Array[Dictionary] = []
	var count := 18 if is_aether else 10
	for i in range(count):
		var in_canopy := (i < int(float(count) * 0.68))
		var base_x := 0.0
		var base_y := 0.0
		var base_z := 0.0
		if in_canopy:
			# Spread naturally through the lush leafy crown & branch forks
			var ang := rng.randf_range(0.0, TAU)
			var rad := sqrt(rng.randf())
			base_x = cos(ang) * (tree_h * 0.36) * rad
			base_y = tree_h * (0.64 + sin(ang) * 0.21 * rad)
			base_z = 0.22 + rng.randf_range(-0.18, 0.42)
		else:
			# Hovering along the gnarled trunk veins & lower boughs
			base_x = rng.randf_range(-tree_h * 0.14, tree_h * 0.14)
			base_y = tree_h * rng.randf_range(0.16, 0.52)
			base_z = 0.28 + rng.randf_range(0.0, 0.32)

		var fsp := Sprite3D.new()
		fsp.name = "TreeFirefly_%02d" % i
		fsp.texture = glow_tex
		fsp.centered = true
		var fsize := rng.randf_range(0.26, 0.44) if is_aether else rng.randf_range(0.20, 0.34)
		fsp.pixel_size = fsize / 32.0
		fsp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		fsp.shaded = false
		fsp.no_depth_test = false
		fsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		fsp.render_priority = 3
		fsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fmat := StandardMaterial3D.new()
		fmat.albedo_texture = glow_tex
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fmat.vertex_color_use_as_albedo = false
		var col := Color(0.42, 1.0, 0.96, 1.0)
		if is_aether:
			col = Color(0.40, 1.0, 0.96, 1.0) if (i % 3 != 0) else Color(0.90, 1.0, 0.72, 1.0)
		else:
			col = Color(1.0, 0.90, 0.42, 1.0) if (i % 2 == 0) else Color(1.0, 0.76, 0.26, 1.0)
		fmat.albedo_color = col
		fsp.material_override = fmat
		fsp.position = Vector3(base_x, base_y, base_z)
		fx_root.add_child(fsp)

		fireflies.append({
			"sprite": fsp,
			"mat": fmat,
			"base_col": col,
			"base_pos": Vector3(base_x, base_y, base_z),
			"drift_x": rng.randf_range(0.18, 0.46),
			"drift_y": rng.randf_range(0.14, 0.34),
			"drift_spd": rng.randf_range(0.55, 1.15),
			"pulse_spd": rng.randf_range(1.15, 2.35),
			"phase": rng.randf_range(0.0, TAU),
			"pulse_phase": rng.randf_range(0.0, TAU),
		})

	_tree_magic_fx.append({
		"root": fx_root,
		"light": lt,
		"is_aether": is_aether,
		"fireflies": fireflies,
		"phase": rng.randf_range(0.0, TAU),
	})
	return fx_root

func _update_magical_tree_fx(t: float) -> void:
	if _tree_magic_fx.is_empty():
		return
	var night_mult := 1.85 if GameState.time_of_day == "night" else (1.35 if GameState.time_of_day == "dusk" else 1.0)
	for entry in _tree_magic_fx:
		var fx_root: Node3D = entry["root"]
		if fx_root == null or not is_instance_valid(fx_root) or not fx_root.visible:
			continue
		var is_aether := bool(entry["is_aether"])
		var lt: OmniLight3D = entry["light"]
		if lt != null:
			var base_e := (1.15 if is_aether else 0.48) * night_mult
			var breathe := 1.0 + sin(t * 1.85 + float(entry["phase"])) * 0.22
			lt.light_energy = base_e * breathe
		for ff in entry["fireflies"]:
			var fsp: Sprite3D = ff["sprite"]
			var fmat: StandardMaterial3D = ff["mat"]
			if fsp == null or fmat == null:
				continue
			var ph := float(ff["phase"])
			var dsp := float(ff["drift_spd"])
			var bp: Vector3 = ff["base_pos"]
			fsp.position = Vector3(
				bp.x + sin(t * dsp + ph) * float(ff["drift_x"]),
				bp.y + cos(t * dsp * 0.82 + ph * 1.3) * float(ff["drift_y"]),
				bp.z + sin(t * dsp * 0.65 - ph) * 0.14
			)
			# Smooth organic firefly glow-in / glow-out pulse!
			var wave := 0.5 + 0.5 * sin(t * float(ff["pulse_spd"]) + float(ff["pulse_phase"]))
			var pulse := pow(wave, 2.3) # Lingers softly dark, then blooms cleanly into a crisp glowing firefly!
			var s := 0.45 + pulse * 0.92
			fsp.scale = Vector3(s, s, 1.0)
			var bc: Color = ff["base_col"]
			var alpha_scale := clampf(pulse * (1.0 if is_aether else 0.85) * (1.15 if GameState.time_of_day != "day" else 0.95), 0.0, 1.0)
			fmat.albedo_color = Color(bc.r, bc.g, bc.b, alpha_scale)

func _fmt_respawn_duration(secs: int) -> String:
	var s := maxi(1, secs)
	if s < 60:
		return "%ds" % s
	var m := s / 60
	var r := s % 60
	return ("%dm" % m) if r == 0 else ("%dm %ds" % [m, r])

func _start_woodcutting_tree(tree_id: String) -> void:
	if not _timber_trees.has(tree_id):
		return
	var tr: Dictionary = _timber_trees[tree_id]
	var def: Dictionary = tr["def"]
	var now_s := Time.get_ticks_msec() / 1000.0

	if bool(tr["felled"]):
		var rem := maxi(1, int(ceil(float(tr["respawn_at"]) - now_s)))
		if hud != null and hud.has_method("show_overhead_note"):
			hud.show_overhead_note("Regrowing (%s)" % _fmt_respawn_duration(rem), Color(0.86, 0.82, 0.68))
		return

	if not GameState.has_any_woodcutting_axe():
		hud.show_toast("You don't have a Woodcutting Axe yet! Visit Old Garrick in his timber cabin up the north trail of Willowmist Riverway (Route 2) to learn Woodcutting.")
		return

	var wc_lvl := int(GameState.skills["woodcutting"]["level"])
	var req_lvl := int(def["min_level"])
	if wc_lvl < req_lvl:
		hud.show_toast("%s requires Woodcutting Lv.%d (currently Lv.%d) — chop lower-tier trees first!" % [str(def["name"]), req_lvl, wc_lvl])
		return

	if not GameState.is_woodcutting_axe_equipped():
		if GameState.auto_equip_belt_tool_for_kind("woodcutting_axe").is_empty():
			var belt_tip := " (or buy a Tool Belt from Outfitter Galen for quick-switching!)" if GameState.tool_belt_capacity <= 0 else " or pin it to your Tool Belt!"
			hud.show_toast("Equip a Woodcutting Axe from Bag -> Tools first%s" % belt_tip)
			return
	if _mill_active:
		_stop_windmill_milling()

	if _player_fish_active:
		hud.stop_fishing()
	if not _active_harvest_node_id.is_empty():
		_stop_harvesting()
	if not _active_mining_spot_id.is_empty():
		_stop_mining()
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	if _mill_active:
		_stop_windmill_milling()

	_active_chop_tree_id = tree_id
	_chop_swing_accum = 0.0
	_chop_swing_hit_done = false
	_chop_swing_count = 0
	_chop_log_progress = 0.0
	_chop_session_logs = 0
	_chop_dry_swings = 0

	var pos_xz: Vector2 = tr["pos_xz"]
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	_startle_birds_in_tree(tree_id)
	player.set_chopping_stance(true, Vector3(pos_xz.x, gy + 1.05, pos_xz.y))

	var axe := GameState.get_equipped_woodcutting_axe()
	if hud.has_method("set_woodcutting_dock"):
		hud.set_woodcutting_dock(true, str(def["name"]), str(axe.get("name", "Woodcutting Axe")), 0.0, int(tr["logs_left"]), _chop_session_logs, str(def["id"]))

func _stop_woodcutting(toast_msg: String = "") -> void:
	_active_chop_tree_id = ""
	_chop_swing_accum = 0.0
	_chop_swing_hit_done = false
	_chop_log_progress = 0.0
	_chop_dry_swings = 0
	if player != null and is_instance_valid(player) and player.is_chopping:
		player.set_chopping_stance(false)
	if hud != null and hud.has_method("set_woodcutting_dock"):
		hud.set_woodcutting_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)

func _process_woodcutting(delta: float) -> void:
	var now_s := Time.get_ticks_msec() / 1000.0

	# 1. Global Regrowth Check for all felled stumps
	for tid in _timber_trees.keys():
		var tr: Dictionary = _timber_trees[tid]
		if bool(tr["felled"]) and now_s >= float(tr["respawn_at"]):
			_regrow_timber_tree(tr)

	# 2. Active Continuous Chopping Cycle (RuneScape-style per-swing success roll!)
	if _active_chop_tree_id.is_empty():
		return
	if not _timber_trees.has(_active_chop_tree_id):
		_stop_woodcutting()
		return
	var tr: Dictionary = _timber_trees[_active_chop_tree_id]
	if bool(tr["felled"]) or not player.is_chopping or not GameState.is_woodcutting_axe_equipped():
		_stop_woodcutting()
		return

	var def: Dictionary = tr["def"]
	var axe := GameState.get_equipped_woodcutting_axe()
	var wc_lvl := int(GameState.skills["woodcutting"]["level"])

	# Rhythmic OSRS-style swing roll cadence (1.04s .. 1.56s per swing roll, 1:1 synced with axe swing + Culinary Buffs!)
	var wc_food_b := GameState.get_food_buff_bonus("woodcutting")
	var swing_dur := maxf(0.75, GameState.get_woodcutting_swing_duration(axe) / (1.0 + wc_food_b))
	_chop_swing_accum += delta
	var swing_t := clampf(_chop_swing_accum / swing_dur, 0.0, 1.0)
	_chop_log_progress = swing_t
	player.set_chop_swing_phase(swing_t)

	# Fire crisp impact right as Frame 2 snaps in and the sideways axe blade bites into the trunk bark (t >= 0.46)!
	if not _chop_swing_hit_done and swing_t >= 0.46:
		_chop_swing_hit_done = true
		_chop_swing_count += 1
		AudioManager.wood_chop(_chop_swing_count)
		_play_wood_chop_fx(tr)

	if _chop_swing_accum >= swing_dur:
		_chop_swing_accum -= swing_dur
		_chop_swing_hit_done = false
		var success_chance := clampf(GameState.get_woodcutting_success_chance(wc_lvl, axe, def) + wc_food_b * 0.5, 0.05, 0.99)
		var landed := (randf() < success_chance) or (_chop_dry_swings >= 6)
		if landed:
			_chop_dry_swings = 0
			var log_id: String = str(def["log_id"])
			if not GameState.can_add_item(log_id, 1):
				_stop_woodcutting()
				hud.show_toast("Your bag is full (%d/%d slots)! Stash items in your Bedroom Chest or upgrade your pack at Outfitter Galen's stall." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
				return
			var xp_gain: int = int(def["xp"])
			var qty := 1
			var wc_req_l: int = int(def.get("min_level", 1))
			var wc_dbl_cap := lerpf(0.12, 0.05, clampf(float(maxi(1, wc_req_l) - 1) / 75.0, 0.0, 1.0))
			if randf() < clampf(GameState.get_woodcutting_double_chance(wc_lvl, axe, wc_req_l) + wc_food_b * 0.15, 0.0, wc_dbl_cap):
				qty = 2
			if qty > 1 and not GameState.can_add_item(log_id, qty):
				qty = 1
			GameState.add_item(log_id, qty)
			GameState.add_skill_xp("woodcutting", xp_gain * qty, log_id, qty)
			_chop_session_logs += qty
			if hud != null and hud.has_method("refresh_open_idle_modal"):
				hud.refresh_open_idle_modal()

			# Forest Cache drop chance (Base 3.5% + Axe Bonus + Level Mastery, up to 18.0% at Lv.99 T20!)
			var cache_odds := GameState.get_woodcutting_cache_chance(wc_lvl, axe)
			var cache_item_name := ""
			if randf() < cache_odds:
				var roll_c := randf()
				var bonus_id := "crisp_sunapple" if roll_c < 0.50 else ("blossom_peach" if roll_c < 0.80 else "aether_prism")
				if GameState.can_add_item(bonus_id, 1):
					GameState.add_item(bonus_id, 1)
					AudioManager.pickup()
					cache_item_name = str(GameState.ITEMS_DB[bonus_id]["name"])
					if hud != null and hud.has_method("show_overhead_loot"):
						hud.show_overhead_loot(bonus_id, 1, "Bonus: ")

			# Ultra-rare Tree Canopy Book Find (1 in 300 per log chopped!)
			var wc_book := GameState.roll_world_book_drop("woodcutting")
			if not wc_book.is_empty():
				var wb_title := str(GameState.BOOKS_DB.get(wc_book, {}).get("title", "Ancient Tome"))
				var p_xz_wb := Vector2(player.global_position.x, player.global_position.z)
				if GameState.can_add_item(wc_book, 1):
					GameState.add_item(wc_book, 1)
					GameState.unlock_book(wc_book)
					AudioManager.capture_success()
					_stop_woodcutting()
					hud.open_dialogue(
						"Something Fell From the Canopy!",
						[
							"Wait — what in the world?! A weathered leather-bound book just tumbled straight out of the branches and landed at your boots!",
							"How on earth did \"%s\" get stuck all the way up in a tree?! You brush off the twigs and tuck it safely into your Bag." % wb_title,
						],
						"",
						[
							{"label": "Read \"%s\"" % wb_title, "color": Color(0.24, 0.38, 0.56), "callback": func(): hud.open_book_reader(wc_book)},
						]
					)
				else:
					GameState.add_ground_book_drop(wc_book, _get_zone_id(), p_xz_wb + Vector2(0.7, 0.5))
					_sync_ground_book_drops()
					AudioManager.capture_success()
					_stop_woodcutting()
					hud.open_dialogue(
						"Something Fell From the Canopy!",
						[
							"Wait — what in the world?! A weathered copy of \"%s\" just tumbled straight out of the tree branches!" % wb_title,
							"Your Bag is full right now, so the book is resting safely on the ground beside the trunk — clear 1 Bag slot and come pick it up within 30 minutes before it's gone!",
						]
					)

			var rem_logs := int(tr["logs_left"]) - 1
			tr["logs_left"] = rem_logs
			if rem_logs <= 0:
				_fell_timber_tree(tr, cache_item_name)
				return
		else:
			# Authentic OSRS rhythm: swing keeps going smoothly with zero nagging miss-toast!
			_chop_dry_swings += 1

	if hud.has_method("set_woodcutting_dock"):
		hud.set_woodcutting_dock(true, str(def["name"]), str(axe.get("name", "Woodcutting Axe")), clampf(_chop_log_progress, 0.0, 1.0), int(tr["logs_left"]), _chop_session_logs, str(def["id"]))

func _play_wood_chop_fx(tr: Dictionary) -> void:
	var sp: Sprite3D = tr["sprite"]
	var def: Dictionary = tr["def"]
	var pos_xz: Vector2 = tr["pos_xz"]
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)

	# 1. Tactile tree trunk impact shudder!
	if sp != null and is_instance_valid(sp) and sp.visible:
		var brot: Vector3 = tr["base_rot"]
		var hit_dir := 1.0 if (player.global_position.x < pos_xz.x) else -1.0
		var tw := create_tween()
		tw.tween_property(sp, "rotation_degrees", Vector3(brot.x, brot.y, hit_dir * 3.4), 0.05).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation_degrees", Vector3(brot.x, brot.y, -hit_dir * 2.1), 0.06).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation_degrees", brot, 0.07).set_trans(Tween.TRANS_SINE)

	# 2. Crisp Hand-Painted Storybook Woodchips, Bark Shavings & Splinters arcing out from the axe bite!
	var chip_texs := _get_woodchip_textures()
	var chip_col: Color = def.get("chip_col", Color(0.76, 0.56, 0.32))
	var is_aether := (str(def.get("id", "")) == "ancient_aetherwood")
	var chip_tint := chip_col.lightened(0.20) if is_aether else Color(1.0, 1.0, 1.0, 1.0).lerp(chip_col.lightened(0.18), 0.34)
	var dir_to_p := (Vector3(player.global_position.x - pos_xz.x, 0.0, player.global_position.z - pos_xz.y))
	if dir_to_p.length_squared() < 0.01:
		dir_to_p = Vector3(-1.0, 0.0, 0.4)
	dir_to_p = dir_to_p.normalized()
	var origin := Vector3(pos_xz.x, gy + 1.06, pos_xz.y) + dir_to_p * 0.38
	if not chip_texs.is_empty():
		var chip_cnt := 6
		for ci in range(chip_cnt):
			var csp := Sprite3D.new()
			csp.texture = chip_texs[randi() % chip_texs.size()]
			csp.centered = true
			var sz_m := randf_range(0.18, 0.28)
			csp.pixel_size = sz_m / 128.0
			csp.shaded = not is_aether
			csp.double_sided = true
			csp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			csp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			csp.modulate = chip_tint
			csp.position = origin + Vector3(randf_range(-0.10, 0.10), randf_range(-0.08, 0.12), randf_range(0.04, 0.14))
			var start_p := csp.position
			var start_ang := randf_range(-180.0, 180.0)
			var spin_vel := randf_range(260.0, 520.0) * (1.0 if randf() < 0.5 else -1.0)
			csp.rotation_degrees = Vector3(-18.0, 0.0, start_ang)
			add_child(csp)
			# Fan outward away from the trunk cut in a snappy parabolic arc!
			var fan_ang := randf_range(-0.95, 0.95)
			var vx_dir := dir_to_p.rotated(Vector3.UP, fan_ang)
			var h_spd := randf_range(1.15, 2.35)
			var vel := Vector3(vx_dir.x * h_spd, randf_range(1.85, 3.15), vx_dir.z * h_spd + 0.35)
			var dur := randf_range(0.46, 0.62)
			var ctw := create_tween()
			ctw.tween_method(func(t_s: float):
				if not is_instance_valid(csp):
					return
				var np := start_p + vel * t_s + Vector3(0.0, -5.4 * t_s * t_s, 0.0)
				np.y = maxf(gy + 0.08, np.y)
				csp.position = np
				csp.rotation_degrees = Vector3(-18.0, 0.0, start_ang + spin_vel * t_s)
				var u := t_s / dur
				if u > 0.68:
					csp.modulate.a = clampf(1.0 - (u - 0.68) / 0.32, 0.0, 1.0)
			, 0.0, dur, dur)
			ctw.tween_callback(func():
				if is_instance_valid(csp):
					csp.queue_free()
			)
	# 3. A couple of gentle hand-painted leaves shaken loose from the canopy on each chop!
	_spawn_fluttering_leaves(pos_xz, def.get("leaf_col", Color(0.44, 0.74, 0.30)), 2, 3.3, 1.25)

func _fell_timber_tree(tr: Dictionary, cache_item_name: String = "") -> void:
	var def: Dictionary = tr["def"]
	var sp: Sprite3D = tr["sprite"]
	var stump_sp: Sprite3D = tr["stump"]
	var shadow_node: Node3D = tr["shadow"]
	var pos_xz: Vector2 = tr["pos_xz"]
	var inter: Dictionary = tr["interactable"]

	tr["felled"] = true
	tr["respawn_at"] = (Time.get_ticks_msec() / 1000.0) + float(def["respawn_s"])
	inter["is_felled"] = true
	inter["label"] = "%s Stump (Regrowing...)" % str(def["name"])

	AudioManager.tree_fall()
	_play_tree_shake_fx(str(tr["id"]), pos_xz, def.get("leaf_col", Color(0.38, 0.76, 0.26)))
	_stop_woodcutting()

	# Old Garrick Woodcutting Unlock Quest Stage 3 -> 4: Fell 1 Meadow Birch to prove your swing!
	if int(GameState.flags.get("garrick_wc_stage", 0)) == 3 and str(def.get("id", "")) == "meadow_birch":
		GameState.flags["garrick_wc_stage"] = 4
		GameState.save_game()
		GameState.state_changed.emit()
		if hud != null:
			hud.show_toast("Clean fell! Head back inside Old Garrick's cabin to claim your hatchet & unlock Woodcutting!")

	if stump_sp != null and is_instance_valid(stump_sp):
		stump_sp.visible = true
	if shadow_node != null and is_instance_valid(shadow_node):
		shadow_node.visible = false
	var mfx: Node3D = tr.get("magic_fx", null)
	if mfx != null and is_instance_valid(mfx):
		mfx.visible = false

	if sp != null and is_instance_valid(sp):
		var brot: Vector3 = tr["base_rot"]
		var fall_dir := 1.0 if (player.global_position.x < pos_xz.x) else -1.0
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		var tw := create_tween().set_parallel(true)
		tw.tween_property(sp, "rotation_degrees", Vector3(brot.x, brot.y, fall_dir * 72.0), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(sp, "modulate:a", 0.0, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func():
			if is_instance_valid(sp):
				sp.visible = false
				sp.rotation_degrees = brot
				sp.modulate.a = 1.0
				sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		)

func _regrow_timber_tree(tr: Dictionary) -> void:
	var def: Dictionary = tr["def"]
	var sp: Sprite3D = tr["sprite"]
	var stump_sp: Sprite3D = tr["stump"]
	var shadow_node: Node3D = tr["shadow"]
	var inter: Dictionary = tr["interactable"]

	tr["felled"] = false
	tr["logs_left"] = randi_range(int(def["min_logs"]), int(def["max_logs"]))
	inter["is_felled"] = false
	inter["label"] = "Chop %s (Lv.%d)" % [str(def["name"]), int(def["min_level"])]

	if stump_sp != null and is_instance_valid(stump_sp):
		stump_sp.visible = false
	if shadow_node != null and is_instance_valid(shadow_node):
		shadow_node.visible = true
	var mfx: Node3D = tr.get("magic_fx", null)
	if mfx != null and is_instance_valid(mfx):
		mfx.visible = true
	if sp != null and is_instance_valid(sp):
		var bscale: Vector3 = tr["base_scale"]
		sp.visible = true
		sp.modulate.a = 1.0
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.scale = bscale * Vector3(0.25, 0.12, 1.0)
		var tw := create_tween()
		tw.tween_property(sp, "scale", bscale * Vector3(1.06, 1.08, 1.0), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "scale", bscale, 0.16).set_trans(Tween.TRANS_SINE)
	if player != null and player.global_position.distance_to(Vector3(tr["pos_xz"].x, player.global_position.y, tr["pos_xz"].y)) < 18.0:
		AudioManager.tree_sprout()

# ==============================================================================
# HARVESTING SYSTEM: 8 PROGRESSIVE FLORA/FUNGI TIERS, CONTINUOUS IDLE & REGROWTH
# ==============================================================================
func _is_visually_occluded_by_tall_prop(pos_xz: Vector2, is_tree_node: bool = false) -> bool:
	# Checks our 2.5D orthographic camera sightline (looking from +Z/+Y toward -Z):
	# A tall tree, house, or boulder visually blocks a footprint extending NORTH (-Z) behind its base!
	# Rejecting any harvest plant or ore vein inside that footprint guarantees the player ALWAYS sees every node!
	var check_groups := ["Buildings", "MarketSquare", "Farmlands", "VillageProps", "PerimeterTreeline"]
	for gname in check_groups:
		var grp := get_node_or_null(gname)
		if grp == null:
			continue
		for ch in grp.get_children():
			if not (ch is Node3D):
				continue
			var n3 := ch as Node3D
			var cn := n3.name
			if cn.begins_with("HarvestNode") or cn.begins_with("R1_Harvest") or cn.begins_with("R2_Harvest") or cn.begins_with("R3_Harvest") or cn.begins_with("OreVein") or cn.begins_with("TallGrass") or cn.begins_with("R1_Floor") or cn.begins_with("R2_Floor") or cn.begins_with("R3_Floor"):
				continue
			var sp := n3.get_node_or_null("Sprite") as Sprite3D
			if sp == null or sp.texture == null or not sp.visible:
				continue
			var w_m := float(sp.texture.get_width()) * sp.pixel_size
			var h_m := float(sp.texture.get_height()) * sp.pixel_size
			if h_m < 1.35:
				continue
			var px := n3.position.x
			var pz := n3.position.z
			var dx := absf(pos_xz.x - px)
			var dz := pos_xz.y - pz # Negative = NORTH (behind the tall prop from camera view!)
			if gname == "Buildings" or cn in ["CarpenterTimberShed", "ChickenCoop", "R2NorthWoodlandShack", "R2SouthWoodlandShack", "R1_CampTent", "R2LenaCampTent", "MossyShrine"]:
				if dx < (w_m * 0.48 + 0.85) and dz < 1.35 and dz > -(h_m * 0.88 + 0.6):
					return true
			elif cn.begins_with("Tree") or cn.begins_with("R1_Timber") or cn.begins_with("R2_Timber") or cn.begins_with("R3_Timber") or cn.begins_with("RimTree") or cn.begins_with("VistaTree"):
				var half_w := maxf(2.4, w_m * 0.42)
				var behind_d := minf(6.2, h_m * 0.78) if not is_tree_node else 3.2
				if dx < half_w and dz < 1.45 and dz > -behind_d:
					return true
			elif cn.begins_with("WildOutcrop") or cn.begins_with("R1_QuarryRock") or cn.begins_with("R3_QuarryRock") or cn.begins_with("R1_Landmark") or cn.begins_with("R2_Landmark") or cn.begins_with("R3_Landmark") or cn.begins_with("Stall") or cn.begins_with("TrailLamp") or cn.begins_with("R2Lamp") or cn.begins_with("R3Lamp") or cn.begins_with("Lamp"):
				var half_w2 := maxf(1.45, w_m * 0.44)
				var behind_d2 := minf(3.4, h_m * 0.82)
				if dx < half_w2 and dz < 1.15 and dz > -behind_d2:
					return true
	# Also ensure low ground plants never hide behind the village's two tall Fruit Trees!
	if not is_tree_node:
		for hn in _harvest_nodes.values():
			if bool(hn.get("def", {}).get("is_tree", false)):
				var tpos: Vector2 = hn["pos_xz"]
				var dx := absf(pos_xz.x - tpos.x)
				var dz := pos_xz.y - tpos.y
				if dx < 2.5 and dz < 1.4 and dz > -5.2:
					return true
	return false

func _init_harvesting_nodes() -> void:
	_harvest_nodes.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# 1. Upgrade the 2 existing village Fruit Trees (Crisp Sunapple Lv.1 & Blossom Peach Lv.25) into continuous harvest nodes!
	var existing_trees: Array[Dictionary] = [
		{"id": "harvest_sunapple_0", "species": "sunapple_tree", "pos_xz": Vector2(20.6, -13.0)},
		{"id": "harvest_peach_0",    "species": "blossom_peach_tree", "pos_xz": Vector2(-20.4, -12.6)},
	]
	for et in existing_trees:
		var hid: String = str(et["id"])
		var sp_id: String = str(et["species"])
		var def: Dictionary = GameState.HARVEST_NODE_DB[sp_id]
		var target_xz: Vector2 = et["pos_xz"]
		var best_holder: Node3D = null
		var best_sp: Sprite3D = null
		var best_d := 2.6
		for child in props_root.get_children():
			if child is Node3D:
				var d := Vector2(child.position.x, child.position.z).distance_to(target_xz)
				if d < best_d:
					var sp := child.get_node_or_null("Sprite") as Sprite3D
					if sp != null:
						best_d = d
						best_holder = child as Node3D
						best_sp = sp
		if best_holder != null and best_sp != null:
			_tree_sprites[hid] = best_sp
			_register_harvest_node(hid, best_holder, best_sp, null, sp_id, null)

	# 2. Spawn 21 hand-painted harvestable flora & fungi patches across all 7 remaining tiers (100% walkable grass, clear of roads/water/doors!)
	var patch_specs := [
		# Lv.1 Wild Berry Bushes (accessible village yards & meadow borders)
		["wild_berry_bush",     Vector2(-10.8, 3.2),   false],
		["wild_berry_bush",     Vector2(9.3, 5.3),     true], # Moved out from behind the East Crossroads Signpost so it's clearly visible!
		["wild_berry_bush",     Vector2(-21.2, 4.4),   false],
		["wild_berry_bush",     Vector2(21.4, -4.6),   true],
		# Lv.12 Meadow Mushroom Patches (shady tree edges & meadow verges)
		["meadow_mushroom",     Vector2(-15.4, -17.2), false],
		["meadow_mushroom",     Vector2(14.8, -18.4),  true],
		["meadow_mushroom",     Vector2(-9.6, 22.8),   false],
		["meadow_mushroom",     Vector2(19.2, 16.4),   true],
		# Lv.25 Silvermint Herb Patches (fresh riverside verges & garden edges — strictly on dry walkable grass!)
		["silvermint_herb",     Vector2(-26.8, 13.8),  false], # Moved cleanly clear of ClotheslineSW (-24.2, 7.6)!
		["silvermint_herb",     Vector2(22.8, 7.2),    true],
		["silvermint_herb",     Vector2(26.6, -5.2),   false],
		# Lv.40 Golden Lavender Bushes (sunny outer village meadows)
		["golden_lavender",     Vector2(-31.0, -10.8), false],
		["golden_lavender",     Vector2(29.8, -11.4),  true],
		["golden_lavender",     Vector2(6.8, 22.6),    false],
		# Lv.55 Twilight Glowcap Mushrooms (northern pine & ironbark woods!)
		["glowcap_mushroom",    Vector2(-22.2, -26.4), false],
		["glowcap_mushroom",    Vector2(1.8, -28.6),   true],
		["glowcap_mushroom",    Vector2(22.4, -26.2),  false],
		# Starter-friendly village botanicals on the northern hills (high-tier Starberry & Aetherbloom reserved for deeper zones!)
		["wild_berry_bush",     Vector2(-33.4, -20.2), false],
		["meadow_mushroom",     Vector2(33.2, -20.4),  true],
		["silvermint_herb",     Vector2(-11.4, -33.2), false],
		["wild_berry_bush",     Vector2(11.8, -33.0),  true],
	]

	var splat_path := ProjectSettings.globalize_path("res://assets/textures/sunmeadow_splat.png")
	var splat_img: Image = Image.load_from_file(splat_path) if FileAccess.file_exists(splat_path) else null
	var sw := splat_img.get_width() if splat_img != null else 1
	var sh := splat_img.get_height() if splat_img != null else 1

	var h_idx := 0
	for ps in patch_specs:
		var sp_id: String = str(ps[0])
		var pos_xz: Vector2 = ps[1]
		var flip_h: bool = bool(ps[2])
		var is_valid_spot := func(pt: Vector2) -> bool:
			if pt.x < -40.5 or pt.x > 40.5 or pt.y < -35.5 or pt.y > 33.5:
				return false
			if pathfinder != null and pathfinder.has_method("is_walkable_xz") and not pathfinder.is_walkable_xz(pt.x, pt.y):
				return false
			if splat_img != null:
				var sx := clampi(int((pt.x + 48.0) / 96.0 * float(sw)), 0, sw - 1)
				var sy := clampi(int((pt.y + 42.0) / 80.0 * float(sh)), 0, sh - 1)
				var px := splat_img.get_pixel(sx, sy)
				if px.r > 0.14 or px.g > 0.14:
					return false
			if _is_visually_occluded_by_tall_prop(pt, false):
				return false
			# Keep neat spacing between harvest nodes themselves!
			for existing in _harvest_nodes.values():
				if pt.distance_to(existing["pos_xz"]) < 1.9:
					return false
			return true

		# Validate walkability, off-road & 100% unobstructed camera visibility (never hidden behind trees/houses/rocks!)
		var chosen_xz := pos_xz
		var ok_final: bool = is_valid_spot.call(chosen_xz)
		if not ok_final:
			var radii: Array[float] = [1.0, 1.8, 2.6, 3.6, 4.8, 6.0]
			var angles: Array[float] = [90.0, 60.0, 120.0, 30.0, 150.0, 0.0, 180.0, -45.0, -135.0, -90.0] # Prefer nudging SOUTH (in front of trees!) first!
			for r_step in radii:
				for deg in angles:
					var cand: Vector2 = pos_xz + Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r_step
					if is_valid_spot.call(cand):
						chosen_xz = cand
						ok_final = true
						break
				if ok_final:
					break
		if not ok_final:
			continue
		var spawned := _spawn_harvest_patch(props_root, "HarvestNode_%02d" % h_idx, sp_id, chosen_xz, flip_h)
		if not spawned.is_empty():
			_register_harvest_node("harvest_%02d" % h_idx, spawned["holder"], spawned["sprite"], spawned["depleted"], sp_id, spawned["glow"])
			h_idx += 1

func _spawn_harvest_patch(parent: Node3D, node_name: String, species_id: String, pos_xz: Vector2, flip_h: bool) -> Dictionary:
	var def: Dictionary = GameState.HARVEST_NODE_DB.get(species_id, {})
	if def.is_empty():
		return {}
	var tex := GameState.load_crisp_tex(str(def["sprite"]))
	if tex == null:
		return {}
	var world_h: float = float(def.get("world_h", 1.2))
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
	sp.position = Vector3(0.0, -0.05, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.38
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var dep_sp: Sprite3D = null
	var dep_path: String = str(def.get("depleted_sprite", ""))
	if not dep_path.is_empty():
		var dtex := GameState.load_crisp_tex(dep_path)
		if dtex != null:
			dep_sp = Sprite3D.new()
			dep_sp.name = "DepletedSprite"
			dep_sp.texture = dtex
			dep_sp.centered = false
			var dep_h := world_h * (0.86 if "bush" in dep_path else 0.52)
			dep_sp.pixel_size = dep_h / maxf(1.0, float(dtex.get_height()))
			dep_sp.offset = Vector2(-float(dtex.get_width()) * 0.5, 0.0)
			dep_sp.flip_h = flip_h
			dep_sp.position = Vector3(0.0, -0.04, 0.0)
			dep_sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			dep_sp.shaded = true
			dep_sp.double_sided = true
			dep_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			dep_sp.alpha_scissor_threshold = 0.38
			dep_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			dep_sp.modulate = Color(0.95, 0.92, 0.85, 1.0)
			dep_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dep_sp.visible = false
			holder.add_child(dep_sp)

	var glow_light: OmniLight3D = null
	if def.has("glow_col"):
		glow_light = OmniLight3D.new()
		glow_light.light_color = def["glow_col"]
		glow_light.light_energy = 0.85
		glow_light.omni_range = 3.6
		glow_light.position = Vector3(0.0, world_h * 0.65, 0.25)
		glow_light.shadow_enabled = false
		holder.add_child(glow_light)

	return {"holder": holder, "sprite": sp, "depleted": dep_sp, "glow": glow_light}

func _spawn_rare_world_book() -> void:
	# Rare antique book ground spawn (~32% chance per zone visit — never cluttered, feels genuinely rare & exciting!)
	if randf() > 0.32:
		return
	var spots: Array[Vector2] = [
		Vector2(-5.5, -24.5), Vector2(5.5, -24.5), Vector2(0.5, -28.5),
		Vector2(-11.0, -28.5), Vector2(21.5, -26.5), Vector2(-3.5, 22.0),
		Vector2(12.0, 23.0), Vector2(23.5, 22.0), Vector2(3.5, 27.5),
		Vector2(-24.0, 3.0), Vector2(24.5, 1.5),
	]
	if _is_underground_zone():
		spots = [
			Vector2(-4.5, 13.5), Vector2(4.5, 13.2), Vector2(-19.5, 1.5),
			Vector2(19.5, 0.5), Vector2(-3.5, -21.5), Vector2(3.5, -21.5),
		]
	elif GameState.current_zone_id != "sunmeadow":
		spots = [
			Vector2(-24.0, -18.0), Vector2(26.0, 14.0), Vector2(-18.0, 22.0),
			Vector2(18.0, -24.0), Vector2(-28.0, 4.0), Vector2(24.0, -4.0),
		]
	# Collect building footprints so a book can NEVER spawn under a roof overhang or cottage foundation!
	var bld_centers: Array[Vector2] = []
	if GameState.current_zone_id == "sunmeadow":
		for bd in GameState.BUILDING_DOORS:
			var dxz: Vector2 = bd.get("door_xz", Vector2.ZERO)
			bld_centers.append(dxz)
			bld_centers.append(dxz + Vector2(0.0, -3.2)) # Visual building body sits north of its doorway
	var bld_grp := get_node_or_null("Buildings")
	if bld_grp != null:
		for ch in bld_grp.get_children():
			if ch is Node3D:
				var gp := (ch as Node3D).global_position
				bld_centers.append(Vector2(gp.x, gp.z))
	spots.shuffle()
	var chosen := Vector2.ZERO
	var ok_spot := false
	for cand in spots:
		var near_bld := false
		for bc in bld_centers:
			if cand.distance_to(bc) < 6.2:
				near_bld = true
				break
		if near_bld:
			continue
		if pathfinder != null and pathfinder.has_method("is_walkable_xz"):
			if not bool(pathfinder.is_walkable_xz(cand.x, cand.y)):
				continue
			if pathfinder.has_method("is_water_xz") and bool(pathfinder.is_water_xz(cand.x, cand.y)):
				continue
			var clear_ring := true
			for k in range(8):
				var ang := float(k) * (TAU / 8.0)
				var rx := cand.x + cos(ang) * 1.45
				var rz := cand.y + sin(ang) * 1.45
				if not bool(pathfinder.is_walkable_xz(rx, rz)):
					clear_ring = false
					break
			if not clear_ring:
				continue
		chosen = cand
		ok_spot = true
		break
	if not ok_spot:
		return
	var bid := GameState.roll_random_rare_book_id()
	var bdef: Dictionary = GameState.BOOKS_DB.get(bid, {})
	if bdef.is_empty():
		return
	var by := _sample_ground_y(chosen.x, chosen.y)
	var holder := Node3D.new()
	holder.name = "RareWorldBook_" + bid
	holder.position = Vector3(chosen.x, by, chosen.y)
	add_child(holder)

	var ao := MeshInstance3D.new()
	var aom := PlaneMesh.new(); aom.size = Vector2(0.48, 0.30)
	ao.mesh = aom
	var aomat := StandardMaterial3D.new()
	aomat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	aomat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aomat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aomat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	aomat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ao.material_override = aomat
	ao.position = Vector3(0.0, 0.02, 0.0)
	ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ao)

	var sp := Sprite3D.new()
	var btex := GameState.get_item_icon(bid)
	if btex != null:
		sp.texture = btex
		sp.pixel_size = 0.36 / maxf(1.0, float(btex.get_height()))
		sp.offset = Vector2(-float(btex.get_width()) * 0.5, 0.0)
	sp.centered = false
	sp.rotation_degrees = Vector3(-24.0, 0.0, 0.0)
	sp.position = Vector3(0.0, 0.03, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.40
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	holder.add_child(sp)

	# Soft radiating warm golden aura around the rare tome (NO weird floating sphere bubbles!)
	_attach_radiating_book_aura(holder, 1.0)

	player.interactables.append({
		"kind": "rare_world_book",
		"id": "rare_world_book_" + bid,
		"book_id": bid,
		"node_ref": holder,
		"label": "Pick up Rare Book: %s" % str(bdef["title"]),
		"pos_xz": chosen,
		"walk_xz": chosen + Vector2(0.0, 1.1),
		"ring_xz": chosen,
		"click_radius": 1.8,
	})

var _book_aura_tex_cache: ImageTexture = null
var _book_wave_tex_cache: ImageTexture = null

func _get_book_aura_tex() -> ImageTexture:
	if _book_aura_tex_cache != null:
		return _book_aura_tex_cache
	const SZ := 128
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	var half := float(SZ) * 0.5
	for y in range(SZ):
		for x in range(SZ):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var core := pow(clampf(1.0 - r, 0.0, 1.0), 2.1)
			img.set_pixel(x, y, Color(1.0, 0.88, 0.44, core))
	_book_aura_tex_cache = ImageTexture.create_from_image(img)
	return _book_aura_tex_cache

func _get_book_wave_tex() -> ImageTexture:
	if _book_wave_tex_cache != null:
		return _book_wave_tex_cache
	const SZ := 128
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	var half := float(SZ) * 0.5
	for y in range(SZ):
		for x in range(SZ):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			# Soft diffused radiating ring glow (ZERO sharp edges or dots!)
			var ring := exp(-pow((r - 0.62) / 0.16, 2.0)) * smoothstep(1.0, 0.82, r)
			var fill := pow(clampf(1.0 - r, 0.0, 1.0), 3.0) * 0.35
			img.set_pixel(x, y, Color(1.0, 0.86, 0.42, clampf(ring * 0.65 + fill, 0.0, 1.0)))
	_book_wave_tex_cache = ImageTexture.create_from_image(img)
	return _book_wave_tex_cache

func _attach_radiating_book_aura(holder: Node3D, aura_scale: float = 1.0) -> void:
	# 1. Soft warm golden radiating base glow lying gently on the ground beneath the book
	var base_aura := MeshInstance3D.new()
	base_aura.name = "BookGroundAura"
	var bpm := PlaneMesh.new()
	bpm.size = Vector2(1.05 * aura_scale, 1.05 * aura_scale)
	base_aura.mesh = bpm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_texture = _get_book_aura_tex()
	bmat.albedo_color = Color(1.0, 0.86, 0.38, 0.52)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	base_aura.material_override = bmat
	base_aura.position = Vector3(0.0, 0.025, 0.0)
	base_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(base_aura)

	# 2. Gentle expanding radiating golden shimmer wave pulsing smoothly outward from the tome
	var wave := MeshInstance3D.new()
	wave.name = "BookRadiateWave"
	var wpm := PlaneMesh.new()
	wpm.size = Vector2(1.18 * aura_scale, 1.18 * aura_scale)
	wave.mesh = wpm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_texture = _get_book_wave_tex()
	wmat.albedo_color = Color(1.0, 0.88, 0.44, 0.42)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wave.material_override = wmat
	wave.position = Vector3(0.0, 0.032, 0.0)
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(wave)

	# 3. Soft vertical warm aura halo enveloping the book silhouette
	var halo := MeshInstance3D.new()
	halo.name = "BookSoftHalo"
	var hqm := QuadMesh.new()
	hqm.size = Vector2(0.76 * aura_scale, 0.76 * aura_scale)
	halo.mesh = hqm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_texture = _get_book_aura_tex()
	hmat.albedo_color = Color(1.0, 0.90, 0.48, 0.34)
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	hmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.material_override = hmat
	halo.position = Vector3(0.0, 0.22, -0.02)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(halo)

	# 4. Gentle warm local OmniLight so the book softly illuminates surrounding stone/grass
	var blt := OmniLight3D.new()
	blt.name = "BookGlowLight"
	blt.light_color = Color(1.0, 0.86, 0.44)
	blt.light_energy = 0.75
	blt.omni_range = 2.6
	blt.shadow_enabled = false
	blt.position = Vector3(0.0, 0.35, 0.0)
	holder.add_child(blt)

	_book_aura_entries.append({
		"holder": holder,
		"base": base_aura, "bmat": bmat,
		"wave": wave, "wmat": wmat,
		"halo": halo, "hmat": hmat,
		"light": blt,
		"phase": randf_range(0.0, TAU),
	})

func _update_book_auras(t: float) -> void:
	if _book_aura_entries.is_empty():
		return
	var keep: Array[Dictionary] = []
	for e in _book_aura_entries:
		var h: Node3D = e.get("holder", null)
		if h == null or not is_instance_valid(h):
			continue
		keep.append(e)
		var ph: float = float(e["phase"])
		var breath := 0.5 + 0.5 * sin(t * 2.2 + ph)
		var base_n: MeshInstance3D = e["base"]
		var bmat: StandardMaterial3D = e["bmat"]
		var bsc := 0.94 + breath * 0.14
		base_n.scale = Vector3(bsc, 1.0, bsc)
		bmat.albedo_color.a = 0.36 + breath * 0.22

		# Continuous gentle radiating golden wave expanding outward and dissolving smoothly
		var cycle := fposmod(t * 0.42 + ph * 0.15, 1.0)
		var wsc := 0.55 + cycle * 0.95
		var wave_n: MeshInstance3D = e["wave"]
		var wmat: StandardMaterial3D = e["wmat"]
		wave_n.scale = Vector3(wsc, 1.0, wsc)
		wmat.albedo_color.a = sin(cycle * PI) * (1.0 - cycle * 0.55) * 0.46

		var halo_n: MeshInstance3D = e["halo"]
		var hmat: StandardMaterial3D = e["hmat"]
		var hsc := 0.92 + breath * 0.16
		halo_n.scale = Vector3(hsc, hsc, 1.0)
		hmat.albedo_color.a = 0.24 + breath * 0.16

		var blt: OmniLight3D = e["light"]
		if blt != null and is_instance_valid(blt):
			blt.light_energy = 0.55 + breath * 0.35
	_book_aura_entries = keep

func _register_existing_hollow_logs() -> void:
	# Turns every walkable hand-placed Mossy Hollow Log (prop-wild-hollow-log.png) across Sunmeadow & Routes 1-3
	# into an interactive Harvesting Lv.5 bug-foraging node (River Worms, Meadow Crickets & Honeyed Grubs)!
	var props_root := get_node_or_null("VillageProps")
	if props_root == null or player == null:
		return
	var log_idx := 0
	for child in props_root.get_children():
		if not (child is Node3D):
			continue
		var holder := child as Node3D
		var sp: Sprite3D = holder.get_node_or_null("Sprite") as Sprite3D
		if sp == null:
			for sub in holder.get_children():
				if sub is Sprite3D:
					sp = sub as Sprite3D
					break
		if sp == null or sp.texture == null:
			continue
		var tpath := str(holder.get_meta("prop_tex_path", ""))
		if tpath.is_empty():
			tpath = str(sp.texture.resource_path)
		if "prop-wild-hollow-log" not in tpath:
			continue
		var pos_xz := Vector2(holder.position.x, holder.position.z)
		# Skip decorative outer-rim logs outside the playable walk area
		if absf(pos_xz.x) > 39.5 or absf(pos_xz.y) > 38.5:
			continue
		# Avoid double-registering if already registered nearby
		var already := false
		for ex in _harvest_nodes.values():
			if pos_xz.distance_to(ex["pos_xz"]) < 1.2:
				already = true
				break
		if already:
			continue
		# Find a verified walkable stand-spot right up against the edge of the log (preferring close side/front so kneeling hands reach underneath!)
		var stand_xz := pos_xz + Vector2(-1.02, 0.28)
		var found_stand := false
		var offsets: Array[Vector2] = [
			Vector2(-1.02, 0.28), Vector2(1.02, 0.28), Vector2(0.0, 0.98), Vector2(-1.18, 0.55), Vector2(1.18, 0.55),
			Vector2(0.0, 1.32), Vector2(1.38, 0.0), Vector2(-1.38, 0.0), Vector2(0.0, -1.15),
		]
		for off in offsets:
			var cand := pos_xz + off
			var ok_w := true
			if pathfinder != null:
				if pathfinder.has_method("is_river_water") and bool(pathfinder.is_river_water(cand.x, cand.y)):
					ok_w = false
				elif pathfinder.has_method("is_walkable_xz") and not bool(pathfinder.is_walkable_xz(cand.x, cand.y)):
					ok_w = false
			if ok_w:
				stand_xz = cand
				found_stand = true
				break
		if not found_stand:
			continue
		_register_harvest_node("hollow_log_%02d" % log_idx, holder, sp, null, "fallen_hollow_log", null, stand_xz)
		log_idx += 1

func _is_hollow_log_unlocked() -> bool:
	var h_skill: Dictionary = GameState.skills.get("harvesting", {})
	var req_lvl := int((GameState.HARVEST_NODE_DB.get("fallen_hollow_log", {}) as Dictionary).get("min_level", 5))
	return bool(h_skill.get("unlocked", false)) and int(h_skill.get("level", 1)) >= req_lvl

func _sync_hollow_log_interactables() -> void:
	var unlocked := _is_hollow_log_unlocked()
	for hn in _harvest_nodes.values():
		var def: Dictionary = hn.get("def", {})
		if bool(def.get("is_bug_log", false)):
			var inter: Dictionary = hn.get("interactable", {})
			inter["active"] = unlocked

func _register_harvest_node(node_id: String, holder: Node3D, sp: Sprite3D, dep_sp: Sprite3D, species_id: String, glow_light: OmniLight3D, custom_walk_xz: Vector2 = Vector2(99999.0, 99999.0)) -> void:
	var def: Dictionary = GameState.HARVEST_NODE_DB[species_id]
	var pos_xz := Vector2(holder.position.x, holder.position.z)
	var is_tree := bool(def.get("is_tree", false))
	var is_bug_log := bool(def.get("is_bug_log", false))
	var walk_target := custom_walk_xz if custom_walk_xz.x < 90000.0 else (pos_xz + Vector2(0.0, 1.45 if is_tree else 1.15))
	var verb := "Search" if is_bug_log else "Harvest"
	var inter_dict: Dictionary = {
		"kind": "harvest_node",
		"id": node_id,
		"species_id": species_id,
		"is_tree": is_tree,
		"is_bug_log": is_bug_log,
		"active": _is_hollow_log_unlocked() if is_bug_log else true,
		"world_h": float(def.get("world_h", 1.25)),
		"is_depleted": false,
		"label": "%s %s (Lv.%d)" % [verb, str(def["name"]), int(def["min_level"])],
		"pos_xz": pos_xz,
		"pos_y": holder.position.y,
		"walk_xz": walk_target,
		"ring_xz": pos_xz,
		"click_radius": 2.20 if is_tree else (1.75 if is_bug_log else 1.55),
	}
	player.interactables.append(inter_dict)
	_harvest_nodes[node_id] = {
		"id": node_id,
		"species_id": species_id,
		"def": def,
		"holder": holder,
		"sprite": sp,
		"base_pos": sp.position,
		"base_scale": sp.scale,
		"base_rot": sp.rotation_degrees,
		"base_mod": sp.modulate,
		"depleted_sp": dep_sp,
		"glow": glow_light,
		"pos_xz": pos_xz,
		"yields_left": randi_range(int(def["min_yield"]), int(def["max_yield"])),
		"depleted": false,
		"respawn_at": 0.0,
		"interactable": inter_dict,
	}

func _start_harvesting_node(node_id: String) -> void:
	if not _harvest_nodes.has(node_id):
		return
	var hn: Dictionary = _harvest_nodes[node_id]
	var def: Dictionary = hn["def"]
	var now_s := Time.get_ticks_msec() / 1000.0

	if bool(hn["depleted"]):
		var rem := maxi(1, int(ceil(float(hn["respawn_at"]) - now_s)))
		if hud != null and hud.has_method("show_overhead_note"):
			var wait_lbl := "Restocking Bugs" if bool(def.get("is_bug_log", false)) else "Regrowing"
			hud.show_overhead_note("%s (%s)" % [wait_lbl, _fmt_respawn_duration(rem)], Color(0.86, 0.92, 0.72))
		return

	var is_bug_log := bool(def.get("is_bug_log", false))
	if is_bug_log:
		# Fallen logs are purely inert scenery until Harvesting Lv.5 unlocks bare-handed bug foraging (no sickle needed!).
		if not _is_hollow_log_unlocked():
			return
	else:
		if not GameState.has_any_harvesting_sickle():
			hud.show_toast("You don't have a Harvesting Sickle yet! Visit Herbalist Fern inside Herbalist Fern's Cottage in Sunmeadow Village to learn Harvesting.")
			return

		var h_lvl := int(GameState.skills["harvesting"]["level"])
		var req_lvl := int(def["min_level"])
		if h_lvl < req_lvl:
			hud.show_toast("%s requires Harvesting Lv.%d (currently Lv.%d) — gather lower-tier plants first!" % [str(def["name"]), req_lvl, h_lvl])
			return

		if not GameState.is_harvesting_sickle_equipped():
			if GameState.auto_equip_belt_tool_for_kind("harvesting_sickle").is_empty():
				var belt_tip := " (or buy a Tool Belt from Outfitter Galen for quick-switching!)" if GameState.tool_belt_capacity <= 0 else " or pin it to your Tool Belt!"
				hud.show_toast("Equip a Forager's Sickle from Bag -> Tools first%s" % belt_tip)
				return
	if _mill_active:
		_stop_windmill_milling()

	if _player_fish_active:
		hud.stop_fishing()
	if not _active_chop_tree_id.is_empty():
		_stop_woodcutting()
	if not _active_mining_spot_id.is_empty():
		_stop_mining()
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	if _mill_active:
		_stop_windmill_milling()

	_active_harvest_node_id = node_id
	_harvest_swing_accum = 0.0
	_harvest_swing_hit_done = false
	_harvest_swing_count = 0
	_harvest_progress = 0.0
	_harvest_session_items = 0
	_harvest_dry_swings = 0

	var pos_xz: Vector2 = hn["pos_xz"]
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var is_tree_node := bool(def.get("is_tree", false))
	player.set_harvesting_stance(true, Vector3(pos_xz.x, gy + (1.05 if is_tree_node else 0.85), pos_xz.y), is_tree_node, is_bug_log)

	var tool_lbl := "Bare Hands" if is_bug_log else str(GameState.get_equipped_harvesting_sickle().get("name", "Forager's Sickle"))
	if hud.has_method("set_harvesting_dock"):
		hud.set_harvesting_dock(true, str(def["name"]), tool_lbl, 0.0, int(hn["yields_left"]), _harvest_session_items, str(def["id"]))

func _stop_harvesting(toast_msg: String = "") -> void:
	_active_harvest_node_id = ""
	_harvest_swing_accum = 0.0
	_harvest_swing_hit_done = false
	_harvest_progress = 0.0
	_harvest_dry_swings = 0
	if player != null and is_instance_valid(player) and player.is_harvesting:
		player.set_harvesting_stance(false)
	if hud != null and hud.has_method("set_harvesting_dock"):
		hud.set_harvesting_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)

func _process_harvesting(delta: float) -> void:
	var now_s := Time.get_ticks_msec() / 1000.0

	# 1. Global Regrowth Check for all depleted harvest nodes
	for nid in _harvest_nodes.keys():
		var hn: Dictionary = _harvest_nodes[nid]
		if bool(hn["depleted"]) and now_s >= float(hn["respawn_at"]):
			_regrow_harvest_node(hn)

	# 2. Active Continuous Harvesting Cycle (RuneScape-style per-sweep success roll!)
	if _active_harvest_node_id.is_empty():
		return
	if not _harvest_nodes.has(_active_harvest_node_id):
		_stop_harvesting()
		return
	var hn: Dictionary = _harvest_nodes[_active_harvest_node_id]
	var def: Dictionary = hn["def"]
	var is_bug_log_active := bool(def.get("is_bug_log", false))
	if bool(hn["depleted"]) or not player.is_harvesting or (not is_bug_log_active and not GameState.is_harvesting_sickle_equipped()):
		_stop_harvesting()
		return

	var sickle: Dictionary = {} if is_bug_log_active else GameState.get_equipped_harvesting_sickle()
	var h_lvl := int(GameState.skills["harvesting"]["level"])

	# Rhythmic OSRS-style sickle sweep roll cadence (1.00s .. 1.52s per sweep roll + Culinary Buffs!)
	var harv_food_b := GameState.get_food_buff_bonus("harvesting")
	var swing_dur := maxf(0.75, GameState.get_harvesting_swing_duration(sickle) / (1.0 + harv_food_b))
	_harvest_swing_accum += delta
	var swing_t := clampf(_harvest_swing_accum / swing_dur, 0.0, 1.0)
	_harvest_progress = swing_t
	player.set_harvest_swing_phase(swing_t)

	if not _harvest_swing_hit_done and swing_t >= 0.46:
		_harvest_swing_hit_done = true
		_harvest_swing_count += 1
		AudioManager.pickup()
		_play_harvest_fx(hn)

	if _harvest_swing_accum >= swing_dur:
		_harvest_swing_accum -= swing_dur
		_harvest_swing_hit_done = false
		var success_chance := clampf(GameState.get_harvesting_success_chance(h_lvl, sickle, def) + harv_food_b * 0.5, 0.05, 0.99)
		var landed := (randf() < success_chance) or (_harvest_dry_swings >= 6)
		if landed:
			_harvest_dry_swings = 0
			var is_bug_log := bool(def.get("is_bug_log", false))
			var item_id: String = GameState.roll_hollow_log_bug_drop(h_lvl, sickle) if is_bug_log else str(def["item_id"])
			if not GameState.can_add_item(item_id, 1):
				_stop_harvesting()
				hud.show_toast("Your bag is full (%d/%d slots)! Stash items in your Bedroom Chest or upgrade your pack at Outfitter Galen's stall." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
				return
			var xp_gain: int = int(def["xp"])
			var qty := 1
			var harv_req_l: int = int(def.get("min_level", 1))
			var harv_dbl_cap := lerpf(0.12, 0.05, clampf(float(maxi(1, harv_req_l) - 1) / 75.0, 0.0, 1.0))
			if randf() < clampf(GameState.get_harvesting_double_chance(h_lvl, sickle, harv_req_l) + harv_food_b * 0.15, 0.0, harv_dbl_cap):
				qty = 2
			if qty > 1 and not GameState.can_add_item(item_id, qty):
				qty = 1
			GameState.add_item(item_id, qty)
			GameState.flags["harvested_first_fruit"] = true
			if item_id == "sunberries" and int(GameState.flags.get("fern_harv_stage", 0)) == 1 and GameState.get_item_qty("sunberries") >= 3:
				GameState.flags["fern_harv_stage"] = 2
				GameState.save_game()
				GameState.state_changed.emit()
				if hud != null:
					hud.show_toast("Gathered 3 Sunberries! Return to Herbalist Fern inside Herbalist Fern's Cottage to unlock Harvesting!")
			GameState.add_skill_xp("harvesting", xp_gain * qty, item_id, qty)
			_harvest_session_items += qty
			if hud != null and hud.has_method("refresh_open_idle_modal"):
				hud.refresh_open_idle_modal()

			# Rare Find bonus (Base 3.5% + Sickle Bonus + Level Mastery + Culinary Buff!)
			var rare_odds := clampf(GameState.get_harvesting_rare_chance(h_lvl, sickle) + harv_food_b * 0.40, 0.0, 0.35)
			var rare_item_name := ""
			if randf() < rare_odds:
				var r_roll := randf()
				var bonus_id := ""
				if is_bug_log:
					bonus_id = "woodland_chanterelle" if r_roll < 0.55 else ("sunberries" if r_roll < 0.85 else "herb_tonic")
				else:
					bonus_id = "herb_tonic" if r_roll < 0.45 else ("blossom_peach" if r_roll < 0.80 else "aether_prism")
				if GameState.can_add_item(bonus_id, 1):
					GameState.add_item(bonus_id, 1)
					AudioManager.pickup()
					rare_item_name = str(GameState.ITEMS_DB[bonus_id]["name"])
					if hud != null and hud.has_method("show_overhead_loot"):
						hud.show_overhead_loot(bonus_id, 1, "Bonus: ")

			var rem_y := int(hn["yields_left"]) - 1
			hn["yields_left"] = rem_y
			if rem_y <= 0:
				_deplete_harvest_node(hn, rare_item_name)
				return
		else:
			# Authentic OSRS rhythm: keep foraging smoothly with zero nagging miss-toast!
			_harvest_dry_swings += 1

	if hud.has_method("set_harvesting_dock"):
		var cur_tool_lbl := "Bare Hands" if is_bug_log_active else str(sickle.get("name", "Forager's Sickle"))
		hud.set_harvesting_dock(true, str(def["name"]), cur_tool_lbl, clampf(_harvest_progress, 0.0, 1.0), int(hn["yields_left"]), _harvest_session_items, str(def["id"]))

func _play_harvest_fx(hn: Dictionary) -> void:
	var sp: Sprite3D = hn["sprite"]
	var def: Dictionary = hn["def"]
	var pos_xz: Vector2 = hn["pos_xz"]
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)

	if sp != null and is_instance_valid(sp) and sp.visible:
		var brot: Vector3 = hn["base_rot"]
		var bpos: Vector3 = hn.get("base_pos", sp.position)
		var dir_s := 1.0 if (player.global_position.x < pos_xz.x) else -1.0
		var is_bug_log_fx := bool(def.get("is_bug_log", false))
		var tw := create_tween()
		if is_bug_log_fx:
			# Bare-handed heave underneath the fallen log: lifts & tilts visibly upward before settling!
			tw.set_parallel(true)
			tw.tween_property(sp, "position", bpos + Vector3(dir_s * 0.06, 0.14, 0.0), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(sp, "rotation_degrees", Vector3(brot.x, brot.y, brot.z - dir_s * 14.0), 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.chain().set_parallel(true)
			tw.tween_property(sp, "position", bpos, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.tween_property(sp, "rotation_degrees", brot, 0.16).set_trans(Tween.TRANS_SINE)
		else:
			tw.tween_property(sp, "rotation_degrees", Vector3(brot.x, brot.y, dir_s * 5.2), 0.06).set_trans(Tween.TRANS_SINE)
			tw.tween_property(sp, "rotation_degrees", Vector3(brot.x, brot.y, -dir_s * 3.2), 0.07).set_trans(Tween.TRANS_SINE)
			tw.tween_property(sp, "rotation_degrees", brot, 0.08).set_trans(Tween.TRANS_SINE)

	# Burst of petals / spores / berry leaves matching the plant tier!
	var p_col: Color = def.get("particle_col", Color(0.42, 0.86, 0.36))
	var burst := CPUParticles3D.new()
	var is_tree := bool(def.get("is_tree", false))
	burst.position = Vector3(pos_xz.x, gy + (2.6 if is_tree else 0.72), pos_xz.y + 0.15)
	burst.amount = 10
	burst.lifetime = 0.68
	burst.one_shot = true
	burst.explosiveness = 0.86
	burst.direction = Vector3(0.0, 0.9, 0.15).normalized()
	burst.spread = 68.0
	burst.initial_velocity_min = 0.9
	burst.initial_velocity_max = 2.1
	burst.gravity = Vector3(0.0, -4.4, 0.0)
	var sm := SphereMesh.new()
	sm.radius = 0.055; sm.height = 0.09
	var smat := StandardMaterial3D.new()
	smat.albedo_color = p_col
	if def.has("glow_col"):
		smat.emission_enabled = true
		smat.emission = def["glow_col"]
		smat.emission_energy_multiplier = 1.4
	sm.material = smat
	burst.mesh = sm
	add_child(burst)
	burst.emitting = true
	get_tree().create_timer(0.95).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)

func _deplete_harvest_node(hn: Dictionary, rare_item_name: String = "") -> void:
	var def: Dictionary = hn["def"]
	var sp: Sprite3D = hn["sprite"]
	var dep_sp: Sprite3D = hn["depleted_sp"]
	var glow_l: OmniLight3D = hn["glow"]
	var inter: Dictionary = hn["interactable"]

	var is_bug_log_dep := bool(def.get("is_bug_log", false))
	hn["depleted"] = true
	hn["respawn_at"] = (Time.get_ticks_msec() / 1000.0) + float(def["respawn_s"])
	inter["is_depleted"] = true
	inter["label"] = "%s (%s)" % [str(def["name"]), "Searched..." if is_bug_log_dep else "Regrowing..."]
	if is_bug_log_dep:
		inter["active"] = false

	_stop_harvesting()

	if glow_l != null and is_instance_valid(glow_l):
		glow_l.visible = false
	if is_bug_log_dep and sp != null and is_instance_valid(sp):
		# Tip & roll the fallen log over away from the hero, then smoothly fade away until it respawns!
		var brot_l: Vector3 = hn["base_rot"]
		var bpos_l: Vector3 = hn.get("base_pos", sp.position)
		var bmod_l: Color = hn["base_mod"]
		var roll_dir := 1.0 if (player != null and player.global_position.x < float((hn["pos_xz"] as Vector2).x)) else -1.0
		var tw_flip := create_tween()
		tw_flip.set_parallel(true)
		tw_flip.tween_property(sp, "position", bpos_l + Vector3(roll_dir * 0.24, 0.34, -0.06), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_flip.tween_property(sp, "rotation_degrees", Vector3(brot_l.x, brot_l.y, brot_l.z - roll_dir * 72.0), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_flip.chain().set_parallel(true)
		tw_flip.tween_property(sp, "position", bpos_l + Vector3(roll_dir * 0.44, 0.04, -0.10), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw_flip.tween_property(sp, "rotation_degrees", Vector3(brot_l.x, brot_l.y, brot_l.z - roll_dir * 145.0), 0.22).set_trans(Tween.TRANS_SINE)
		tw_flip.chain().tween_interval(0.18)
		tw_flip.chain().tween_property(sp, "modulate", Color(bmod_l.r, bmod_l.g, bmod_l.b, 0.0), 0.65).set_trans(Tween.TRANS_SINE)
		tw_flip.chain().tween_callback(func():
			if is_instance_valid(sp) and bool(hn.get("depleted", false)):
				sp.visible = false
		)
	elif dep_sp != null and is_instance_valid(dep_sp):
		if sp != null and is_instance_valid(sp):
			sp.visible = false
		dep_sp.visible = true
	elif sp != null and is_instance_valid(sp):
		# Fruit trees stay standing cleanly while resting (dimmed slightly until ripe fruit regrows!)
		sp.modulate = Color(0.76, 0.78, 0.72, 1.0)

func _regrow_harvest_node(hn: Dictionary) -> void:
	var def: Dictionary = hn["def"]
	var sp: Sprite3D = hn["sprite"]
	var dep_sp: Sprite3D = hn["depleted_sp"]
	var glow_l: OmniLight3D = hn["glow"]
	var inter: Dictionary = hn["interactable"]

	var is_bug_log_reg := bool(def.get("is_bug_log", false))
	hn["depleted"] = false
	hn["yields_left"] = randi_range(int(def["min_yield"]), int(def["max_yield"]))
	inter["is_depleted"] = false
	if is_bug_log_reg:
		inter["active"] = _is_hollow_log_unlocked()
	var verb_r := "Search" if is_bug_log_reg else "Harvest"
	inter["label"] = "%s %s (Lv.%d)" % [verb_r, str(def["name"]), int(def["min_level"])]

	if dep_sp != null and is_instance_valid(dep_sp):
		dep_sp.visible = false
	if glow_l != null and is_instance_valid(glow_l):
		glow_l.visible = true
	if sp != null and is_instance_valid(sp):
		var bscale: Vector3 = hn["base_scale"]
		var bmod: Color = hn["base_mod"]
		sp.visible = true
		sp.position = hn.get("base_pos", sp.position)
		sp.rotation_degrees = hn["base_rot"]
		sp.scale = bscale
		if is_bug_log_reg:
			sp.modulate = Color(bmod.r, bmod.g, bmod.b, 0.0)
			var tw_in := create_tween()
			tw_in.tween_property(sp, "modulate", bmod, 0.60).set_trans(Tween.TRANS_SINE)
		elif dep_sp != null:
			sp.modulate = bmod
			sp.scale = bscale * Vector3(0.35, 0.25, 1.0)
			var tw := create_tween()
			tw.tween_property(sp, "scale", bscale * Vector3(1.08, 1.10, 1.0), 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(sp, "scale", bscale, 0.14).set_trans(Tween.TRANS_SINE)
		else:
			sp.modulate = bmod
	if player != null and player.global_position.distance_to(Vector3(hn["pos_xz"].x, player.global_position.y, hn["pos_xz"].y)) < 16.0:
		AudioManager.tree_sprout()

# ==============================================================================
# MINING SKILL: WEIGHTED ORE VEIN SPAWN SPOTS (1 TEST COPPER VEIN IN WOODS;
# FULL 8-TIER ORE SYSTEM READY FOR FUTURE CAVES & ROUTES!)
# ==============================================================================
func _init_mining_spots() -> void:
	_mining_spots.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# Starting Zone Rule (EJ): Place JUST ONE (1) lowest-level Copper Ore Vein (Lv. 1)
	# tucked naturally off in the northeast woods away from the houses so pickaxes can be tested cleanly,
	# while rarer & higher-tier veins are reserved for future caves and rocky wild routes!
	var start_spots: Array[Dictionary] = [
		{
			"id": "sunmeadow_woods_copper_0",
			"pos_xz": Vector2(26.5, -27.5),
			"ores": [{"species": "copper_vein", "weight": 100}],
		},
	]
	for sp_cfg in start_spots:
		var chosen_xz: Vector2 = sp_cfg["pos_xz"]
		if pathfinder != null and pathfinder.has_method("is_walkable_xz") and not pathfinder.is_walkable_xz(chosen_xz.x, chosen_xz.y):
			var radii: Array[float] = [1.0, 1.8, 2.8]
			var angles: Array[float] = [0.0, 45.0, 90.0, 135.0, 180.0, -135.0, -90.0, -45.0]
			for r_step in radii:
				var found := false
				for deg in angles:
					var cand: Vector2 = chosen_xz + Vector2(cos(deg_to_rad(deg)), sin(deg_to_rad(deg))) * r_step
					if pathfinder.is_walkable_xz(cand.x, cand.y):
						chosen_xz = cand
						found = true
						break
				if found:
					break
		_register_mining_spot(props_root, str(sp_cfg["id"]), chosen_xz, sp_cfg["ores"])

func _pick_weighted_ore_species(weighted_ores: Array) -> String:
	var total_w := 0
	for entry in weighted_ores:
		total_w += maxi(1, int(entry.get("weight", 1)))
	if total_w <= 0:
		return "copper_vein"
	var r := randi() % total_w
	var acc := 0
	for entry in weighted_ores:
		acc += maxi(1, int(entry.get("weight", 1)))
		if r < acc:
			return str(entry.get("species", "copper_vein"))
	return str(weighted_ores[0].get("species", "copper_vein"))

func _register_mining_spot(parent: Node, spot_id: String, pos_xz: Vector2, weighted_ores: Array) -> void:
	var species_id := _pick_weighted_ore_species(weighted_ores)
	var def: Dictionary = GameState.MINING_ORE_DB.get(species_id, GameState.MINING_ORE_DB["copper_vein"])
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)

	var holder := Node3D.new()
	holder.name = "MiningSpot_%s" % spot_id
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "OreSprite"
	sp.centered = false
	sp.position = Vector3(0.0, -0.05, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.38
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	# Soft feathered organic oval contact shadow (NEVER a harsh flat rectangle!)
	var ao := MeshInstance3D.new()
	ao.name = "OreContactAO"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.05, 1.32)
	var sh_img := Image.create(96, 64, false, Image.FORMAT_RGBA8)
	for sy in range(64):
		for sx in range(96):
			var nx := (float(sx) + 0.5 - 48.0) / 44.0
			var ny := (float(sy) + 0.5 - 32.0) / 28.0
			var r2 := nx * nx + ny * ny
			var a := clampf(exp(-r2 * 2.65) - 0.075, 0.0, 1.0) * 0.42 if r2 < 1.0 else 0.0
			sh_img.set_pixel(sx, sy, Color(0.05, 0.06, 0.04, a))
	var sh_tex := ImageTexture.create_from_image(sh_img)
	var amat := StandardMaterial3D.new()
	amat.albedo_texture = sh_tex
	amat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	amat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = amat
	ao.mesh = quad
	ao.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	ao.position = Vector3(0.0, 0.028, 0.04)
	ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ao)

	var glow_l := OmniLight3D.new()
	glow_l.omni_range = 3.8
	glow_l.light_energy = 0.85
	glow_l.position = Vector3(0.0, 0.85, 0.25)
	glow_l.shadow_enabled = false
	glow_l.visible = false
	holder.add_child(glow_l)

	# Solid physical boulder collider on Layer 2 ONLY (blocks player walking through ore rocks just like trees,
	# while NEVER hijacking Layer-1 ground clicks, and stays solid even when depleted since the stone rock stays put!)
	var ore_sb := StaticBody3D.new()
	ore_sb.name = "OreBoulderCollider"
	ore_sb.collision_layer = 2
	ore_sb.collision_mask = 0
	var ore_cs := CollisionShape3D.new()
	var ore_cyl := CylinderShape3D.new()
	ore_cyl.radius = 0.56
	ore_cyl.height = 1.65
	ore_cs.shape = ore_cyl
	ore_cs.position = Vector3(0.0, 0.82, 0.0)
	ore_sb.add_child(ore_cs)
	holder.add_child(ore_sb)

	var inter_dict: Dictionary = {
		"kind": "mining_vein",
		"id": spot_id,
		"species_id": species_id,
		"world_h": float(def.get("world_h", 1.38)),
		"active": true,
		"label": "Mine %s (Lv.%d)" % [str(def["name"]), int(def["min_level"])],
		"pos_xz": pos_xz,
		"pos_y": gy,
		"walk_xz": pos_xz + Vector2(-1.12, 0.18),
		"ring_xz": pos_xz,
		"click_radius": 1.65,
	}
	player.interactables.append(inter_dict)

	var spot_state: Dictionary = {
		"id": spot_id,
		"weighted_ores": weighted_ores,
		"species_id": species_id,
		"def": def,
		"holder": holder,
		"sprite": sp,
		"shadow": ao,
		"glow": glow_l,
		"base_scale": Vector3.ONE,
		"base_rot": sp.rotation_degrees,
		"pos_xz": pos_xz,
		"ores_left": randi_range(int(def["min_ore"]), int(def["max_ore"])),
		"depleted": false,
		"respawn_at": 0.0,
		"interactable": inter_dict,
	}
	_mining_spots[spot_id] = spot_state
	_apply_ore_vein_visual(spot_state, species_id, false)

func _apply_ore_vein_visual(ms: Dictionary, species_id: String, animate_pop: bool = false) -> void:
	var def: Dictionary = GameState.MINING_ORE_DB.get(species_id, GameState.MINING_ORE_DB["copper_vein"])
	var sp: Sprite3D = ms["sprite"]
	var ao: MeshInstance3D = ms["shadow"]
	var glow_l: OmniLight3D = ms["glow"]
	var inter: Dictionary = ms["interactable"]

	ms["species_id"] = species_id
	ms["def"] = def
	ms["depleted"] = false
	ms["ores_left"] = randi_range(int(def["min_ore"]), int(def["max_ore"]))

	var tex := GameState.load_crisp_tex(str(def["sprite"]))
	var world_h: float = float(def.get("world_h", 1.38))
	if sp != null and is_instance_valid(sp):
		if tex != null:
			sp.texture = tex
			sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
			sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
		sp.visible = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
		sp.rotation_degrees = ms["base_rot"]
		sp.scale = Vector3.ONE
		if animate_pop:
			# Subtle glint pulse as gleaming ore veins reform right inside the persistent boulder!
			sp.scale = Vector3(1.05, 1.06, 1.0)
			var tw := create_tween()
			tw.tween_property(sp, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			var pxz: Vector2 = ms["pos_xz"]
			var py := _sample_ground_y(pxz.x, pxz.y)
			var gcol: Color = def.get("spark_col", Color(1.0, 0.88, 0.42))
			for _k in range(7):
				_spawn_micro_particle(
					Vector3(pxz.x + randf_range(-0.45, 0.45), py + randf_range(0.35, 1.05), pxz.y + randf_range(-0.35, 0.35)),
					Vector3(randf_range(-0.4, 0.4), randf_range(0.7, 1.5), randf_range(-0.4, 0.4)),
					gcol, randf_range(0.09, 0.16), 0.55, -0.4
				)
	if ao != null and is_instance_valid(ao):
		ao.visible = true
	if glow_l != null and is_instance_valid(glow_l):
		if def.has("glow_col"):
			glow_l.light_color = def["glow_col"]
			glow_l.visible = true
		else:
			glow_l.visible = false
	inter["species_id"] = species_id
	inter["world_h"] = world_h
	inter["active"] = true
	inter["label"] = "Mine %s (Lv.%d)" % [str(def["name"]), int(def["min_level"])]

func _start_mining_spot(spot_id: String) -> void:
	if not _mining_spots.has(spot_id):
		return
	var ms: Dictionary = _mining_spots[spot_id]
	if bool(ms["depleted"]):
		return
	var def: Dictionary = ms["def"]

	if not GameState.has_any_mining_pickaxe():
		hud.show_toast("You don't have a Mining Pickaxe yet! Visit Carpenter Rowan at the Sunmeadow Forge & Workshop to learn Mining.")
		return

	var m_lvl := int(GameState.skills["mining"]["level"])
	var req_lvl := int(def["min_level"])
	if m_lvl < req_lvl:
		hud.show_toast("%s requires Mining Lv.%d (currently Lv.%d) — mine lower-tier veins first!" % [str(def["name"]), req_lvl, m_lvl])
		return
	if not GameState.is_mining_pickaxe_equipped():
		if GameState.auto_equip_belt_tool_for_kind("mining_pickaxe").is_empty():
			var belt_tip := " (or buy a Tool Belt from Outfitter Galen for quick-switching!)" if GameState.tool_belt_capacity <= 0 else " or pin it to your Tool Belt!"
			hud.show_toast("Equip a Mining Pickaxe from Bag -> Tools first%s" % belt_tip)
			return
	if _mill_active:
		_stop_windmill_milling()

	if _player_fish_active:
		hud.stop_fishing()
	if not _active_chop_tree_id.is_empty():
		_stop_woodcutting()
	if not _active_harvest_node_id.is_empty():
		_stop_harvesting()
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	if _mill_active:
		_stop_windmill_milling()

	_active_mining_spot_id = spot_id
	_mine_swing_accum = 0.0
	_mine_swing_hit_done = false
	_mine_swing_count = 0
	_mine_progress = 0.0
	_mine_session_ores = 0
	_mine_dry_swings = 0

	var pos_xz: Vector2 = ms["pos_xz"]
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	player.set_mining_stance(true, Vector3(pos_xz.x, gy + 0.72, pos_xz.y))

	var pick := GameState.get_equipped_mining_pickaxe()
	if hud.has_method("set_mining_dock"):
		hud.set_mining_dock(true, str(def["name"]), str(pick.get("name", "Mining Pickaxe")), 0.0, int(ms["ores_left"]), _mine_session_ores, str(def["id"]))

func _stop_mining(toast_msg: String = "") -> void:
	_active_mining_spot_id = ""
	_mine_swing_accum = 0.0
	_mine_swing_hit_done = false
	_mine_progress = 0.0
	_mine_dry_swings = 0
	if player != null and is_instance_valid(player) and player.is_mining:
		player.set_mining_stance(false)
	if hud != null and hud.has_method("set_mining_dock"):
		hud.set_mining_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)

func _process_mining(delta: float) -> void:
	var now_s := Time.get_ticks_msec() / 1000.0

	# 1. Global Respawn Check for all depleted/disappeared ore veins
	for sid in _mining_spots.keys():
		var ms: Dictionary = _mining_spots[sid]
		if bool(ms["depleted"]) and now_s >= float(ms["respawn_at"]):
			var next_sp := _pick_weighted_ore_species(ms["weighted_ores"])
			_apply_ore_vein_visual(ms, next_sp, true)
			if player != null and player.global_position.distance_to(Vector3(ms["pos_xz"].x, player.global_position.y, ms["pos_xz"].y)) < 16.0:
				AudioManager.tree_sprout()

	# 2. Active Continuous Mining Cycle (RuneScape-style per-swing success roll!)
	if _active_mining_spot_id.is_empty():
		return
	if not _mining_spots.has(_active_mining_spot_id):
		_stop_mining()
		return
	var ms: Dictionary = _mining_spots[_active_mining_spot_id]
	if bool(ms["depleted"]) or not player.is_mining or not GameState.is_mining_pickaxe_equipped():
		_stop_mining()
		return

	var def: Dictionary = ms["def"]
	var pick := GameState.get_equipped_mining_pickaxe()
	var m_lvl := int(GameState.skills["mining"]["level"])

	# Rhythmic OSRS-style pickaxe swing roll cadence (1.04s .. 1.56s per swing roll + Culinary Buffs!)
	var mine_food_b := GameState.get_food_buff_bonus("mining")
	var swing_dur := maxf(0.75, GameState.get_mining_swing_duration(pick) / (1.0 + mine_food_b))
	_mine_swing_accum += delta
	var swing_t := clampf(_mine_swing_accum / swing_dur, 0.0, 1.0)
	_mine_progress = swing_t
	player.set_mining_swing_phase(swing_t)

	if not _mine_swing_hit_done and swing_t >= 0.46:
		_mine_swing_hit_done = true
		_mine_swing_count += 1
		AudioManager.mine_clink(_mine_swing_count)
		_play_mining_fx(ms)

	if _mine_swing_accum >= swing_dur:
		_mine_swing_accum -= swing_dur
		_mine_swing_hit_done = false
		var success_chance := clampf(GameState.get_mining_success_chance(m_lvl, pick, def) + mine_food_b * 0.5, 0.05, 0.99)
		var landed := (randf() < success_chance) or (_mine_dry_swings >= 6)
		if landed:
			_mine_dry_swings = 0
			var item_id: String = str(def["item_id"])
			if not GameState.can_add_item(item_id, 1):
				_stop_mining()
				hud.show_toast("Your bag is full (%d/%d slots)! Stash items in your Bedroom Chest or upgrade your pack at Outfitter Galen's stall." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
				return
			var xp_gain: int = int(def["xp"])
			var qty := 1
			var mine_req_l: int = int(def.get("min_level", 1))
			var mine_dbl_cap := lerpf(0.12, 0.05, clampf(float(maxi(1, mine_req_l) - 1) / 75.0, 0.0, 1.0))
			if randf() < clampf(GameState.get_mining_double_chance(m_lvl, pick, mine_req_l) + mine_food_b * 0.15, 0.0, mine_dbl_cap):
				qty = 2
			if qty > 1 and not GameState.can_add_item(item_id, qty):
				qty = 1
			GameState.add_item(item_id, qty)
			GameState.add_skill_xp("mining", xp_gain * qty, item_id, qty)
			_mine_session_ores += qty
			if hud != null and hud.has_method("refresh_open_idle_modal"):
				hud.refresh_open_idle_modal()

			# Rare Uncut Gem Geode Find (Base 3.5% + Pickaxe Bonus + Level Mastery + Culinary Buff!)
			var gem_odds := clampf(GameState.get_mining_gem_chance(m_lvl, pick) + mine_food_b * 0.40, 0.0, 0.35)
			var gem_name := ""
			if randf() < gem_odds:
				var g_roll := randf()
				var bonus_id := "uncut_sunquartz" if g_roll < 0.55 else ("uncut_sapphire" if g_roll < 0.85 else "uncut_amethyst")
				if GameState.can_add_item(bonus_id, 1):
					GameState.add_item(bonus_id, 1)
					AudioManager.pickup()
					gem_name = str(GameState.ITEMS_DB[bonus_id]["name"])
					if hud != null and hud.has_method("show_overhead_loot"):
						hud.show_overhead_loot(bonus_id, 1, "Gem: ")

			var rem_o := int(ms["ores_left"]) - 1
			ms["ores_left"] = rem_o
			if rem_o <= 0:
				_deplete_mining_spot(ms, gem_name)
				return
		else:
			_mine_dry_swings += 1

	if hud.has_method("set_mining_dock"):
		hud.set_mining_dock(true, str(def["name"]), str(pick.get("name", "Mining Pickaxe")), clampf(_mine_progress, 0.0, 1.0), int(ms["ores_left"]), _mine_session_ores, str(def["id"]))

func _play_mining_fx(ms: Dictionary) -> void:
	var sp: Sprite3D = ms["sprite"]
	var def: Dictionary = ms["def"]
	var pos_xz: Vector2 = ms["pos_xz"]
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)

	# Tactile rock impact jolt
	if sp != null and is_instance_valid(sp) and sp.visible:
		var brot: Vector3 = ms["base_rot"]
		var hit_dir := 1.0 if (player.global_position.x < pos_xz.x) else -1.0
		var tw := create_tween()
		tw.tween_property(sp, "rotation_degrees", Vector3(brot.x, brot.y, hit_dir * 3.6), 0.045).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation_degrees", Vector3(brot.x, brot.y, -hit_dir * 2.2), 0.055).set_trans(Tween.TRANS_SINE)
		tw.tween_property(sp, "rotation_degrees", brot, 0.065).set_trans(Tween.TRANS_SINE)

	# Crisp warm metallic mineral sparks & tiny stone chips (never chunky white cubes!)
	var raw_spark: Color = def.get("spark_col", Color(1.0, 0.78, 0.34))
	var spark_col := raw_spark.lerp(Color(1.0, 0.76, 0.30), 0.45)
	var burst := CPUParticles3D.new()
	var dir_to_p := (Vector3(player.global_position.x - pos_xz.x, 0.0, player.global_position.z - pos_xz.y)).normalized()
	burst.position = Vector3(pos_xz.x, gy + 0.58, pos_xz.y) + dir_to_p * 0.34
	burst.amount = 9
	burst.lifetime = 0.40
	burst.one_shot = true
	burst.explosiveness = 0.94
	burst.direction = Vector3(dir_to_p.x * 0.55, 0.95, dir_to_p.z * 0.55).normalized()
	burst.spread = 58.0
	burst.initial_velocity_min = 1.4
	burst.initial_velocity_max = 2.8
	burst.gravity = Vector3(0.0, -9.8, 0.0)
	var sm_sp := SphereMesh.new()
	sm_sp.radius = 0.028
	sm_sp.height = 0.056
	sm_sp.radial_segments = 6
	sm_sp.rings = 4
	var smat := StandardMaterial3D.new()
	smat.albedo_color = spark_col
	smat.emission_enabled = true
	smat.emission = spark_col
	smat.emission_energy_multiplier = 1.25
	sm_sp.material = smat
	burst.mesh = sm_sp
	add_child(burst)
	burst.emitting = true
	get_tree().create_timer(0.82).timeout.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)

func _deplete_mining_spot(ms: Dictionary, gem_name: String = "") -> void:
	var def: Dictionary = ms["def"]
	var sp: Sprite3D = ms["sprite"]
	var ao: MeshInstance3D = ms["shadow"]
	var glow_l: OmniLight3D = ms["glow"]
	var inter: Dictionary = ms["interactable"]

	ms["depleted"] = true
	ms["respawn_at"] = (Time.get_ticks_msec() / 1000.0) + float(def["respawn_s"])
	inter["active"] = false

	AudioManager.rock_shatter()
	_play_mining_fx(ms)
	_stop_mining()

	if glow_l != null and is_instance_valid(glow_l):
		glow_l.visible = false
	# RuneScape-style persistent rock: the stone boulder STAYS in place — ONLY the metallic/crystal ore disappears until respawn!
	if ao != null and is_instance_valid(ao):
		ao.visible = true
	if sp != null and is_instance_valid(sp):
		var sp_id := str(ms.get("species_id", "copper_vein"))
		var dep_path := "res://assets/sprites/prop-ore-depleted-%s.png" % sp_id
		var dtex := GameState.load_crisp_tex(dep_path)
		var world_h: float = float(def.get("world_h", 1.38))
		if dtex != null:
			sp.texture = dtex
			sp.pixel_size = world_h / maxf(1.0, float(dtex.get_height()))
			sp.offset = Vector2(-float(dtex.get_width()) * 0.5, 0.0)
		sp.visible = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.modulate = Color(0.92, 0.89, 0.85, 1.0)
		sp.scale = Vector3(1.06, 0.93, 1.0)
		var tw := create_tween()
		tw.tween_property(sp, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# ==============================================================================
# VILLAGE YARD SCENERY (HAND-PAINTED FLOWERS & MOSSY IN-TOWN ROCKS)
# + AMBIENT WILDLIFE (BUTTERFLIES LANDING ON FLOWERS & TREE-ROOSTING SONGBIRDS!)
# ==============================================================================
func _populate_town_yard_scenery() -> void:
	var flower_texs: Array[Texture2D] = []
	for fp in [
		"res://assets/sprites/prop-flower-buttercup.png",
		"res://assets/sprites/prop-flower-forgetmenot.png",
		"res://assets/sprites/prop-flower-clover.png",
		"res://assets/sprites/prop-wildflowers.png",
	]:
		var tx := GameState.load_crisp_tex(fp)
		if tx != null:
			flower_texs.append(tx)

	var rock_texs: Array[Texture2D] = []
	for rp in [
		"res://assets/sprites/prop-town-rock-a.png",
		"res://assets/sprites/prop-town-rock-b.png",
		"res://assets/sprites/prop-town-rock-c.png",
	]:
		var rtx := GameState.load_crisp_tex(rp)
		if rtx != null:
			rock_texs.append(rtx)

	if flower_texs.is_empty() and rock_texs.is_empty():
		return

	# Load splat map so every single village flower & garden stone lands strictly on pure green meadow grass!
	var splat_path := ProjectSettings.globalize_path("res://assets/textures/sunmeadow_splat.png")
	var splat_img: Image = Image.load_from_file(splat_path) if FileAccess.file_exists(splat_path) else null
	var sw := splat_img.get_width() if splat_img != null else 1
	var sh := splat_img.get_height() if splat_img != null else 1

	# Collect strict keep-clear anchors (doors, exits, NPCs, obstacles, trees & existing props)
	var keep_clear: Array[Vector3] = []
	for d in GameState.BUILDING_DOORS:
		var dxz: Vector2 = d["door_xz"]
		var exz: Vector2 = d["exit_xz"]
		keep_clear.append(Vector3(dxz.x, dxz.y, 2.7))
		keep_clear.append(Vector3(exz.x, exz.y, 2.3))
	for obs in NPC_OBSTACLES:
		keep_clear.append(Vector3(obs.x, obs.y, obs.z + 1.0))
	for npc in _npc_agents:
		var np_v: Variant = npc.get("home_xz", npc.get("pos_xz", Vector2.ZERO))
		if np_v is Vector2:
			keep_clear.append(Vector3(np_v.x, np_v.y, 2.1))
	var vp := get_node_or_null("VillageProps")
	if vp != null:
		for ch in vp.get_children():
			if ch is Node3D:
				var p3 := (ch as Node3D).position
				var rad := 2.0 if ch.name.begins_with("Tree") else 1.45
				keep_clear.append(Vector3(p3.x, p3.z, rad))

	# Helper closure to validate pure town lawn grass (never dirt road, cobble, water, building, or cluttered prop!)
	var placed_pts: Array[Vector2] = []
	var is_valid_lawn := func(wx: float, wz: float, min_spacing: float) -> bool:
		if wx < -39.0 or wx > 39.0 or wz < -23.0 or wz > 25.0:
			return false
		if pathfinder != null:
			if pathfinder.is_river_water(wx, wz):
				return false
			if pathfinder.has_method("_river_dist_at") and float(pathfinder._river_dist_at(wx, wz)) < 3.45:
				return false
			var cell := Vector2i(
				clampi(int(floor((wx - pathfinder.world_min_x) / pathfinder.CELL_SIZE)), 0, pathfinder.grid_w - 1),
				clampi(int(floor((wz - pathfinder.world_min_z) / pathfinder.CELL_SIZE)), 0, pathfinder.grid_h - 1)
			)
			if pathfinder._astar.is_point_solid(cell):
				return false
			# Check immediate 0.65m neighborhood against solid buildings/fences
			for off_c in [Vector2(-0.65, 0.0), Vector2(0.65, 0.0), Vector2(0.0, -0.65), Vector2(0.0, 0.65)]:
				var cc := Vector2i(
					clampi(int(floor((wx + off_c.x - pathfinder.world_min_x) / pathfinder.CELL_SIZE)), 0, pathfinder.grid_w - 1),
					clampi(int(floor((wz + off_c.y - pathfinder.world_min_z) / pathfinder.CELL_SIZE)), 0, pathfinder.grid_h - 1)
				)
				if pathfinder._astar.is_point_solid(cc):
					return false
		if splat_img != null:
			for sp_off in [Vector2.ZERO, Vector2(0.65, 0.0), Vector2(-0.65, 0.0), Vector2(0.0, 0.65), Vector2(0.0, -0.65)]:
				var sx := clampi(int((wx + sp_off.x + 48.0) / 96.0 * float(sw)), 0, sw - 1)
				var sy := clampi(int((wz + sp_off.y + 42.0) / 80.0 * float(sh)), 0, sh - 1)
				var px := splat_img.get_pixel(sx, sy)
				if px.r > 0.06 or px.g > 0.06:
					return false
		var p2 := Vector2(wx, wz)
		for kc in keep_clear:
			if p2.distance_to(Vector2(kc.x, kc.y)) < kc.z:
				return false
		for pp in placed_pts:
			if p2.distance_to(pp) < min_spacing:
				return false
		return true

	var yard_root := Node3D.new()
	yard_root.name = "VillageYardScenery"
	add_child(yard_root)

	# Lived-In Sunmeadow Village Landmarks: Old Stone Well, Farm Scarecrow, Orchard Beehive Boxes & Riverside Fish Rack!
	var sm_landmarks: Array[Dictionary] = [
		{
			"name": "VillageStoneWell", "tex": "res://assets/sprites/prop-stone-well.png",
			"pos": Vector2(10.8, -6.4), "h": 2.65, "flip": false, "col": 0.92, "y_off": -0.08,
			"id": "sm_stone_well", "title": "Old Village Stone Well",
			"lines": [
				"A mossy cobblestone well fed by the cool underground springs of Sunmeadow Valley.",
				"The wooden bucket still glistens with fresh water drawn by the townsfolk this morning.",
			],
		},
		{
			"name": "FarmlandScarecrow", "tex": "res://assets/sprites/prop-scarecrow.png",
			"pos": Vector2(16.4, 26.8), "h": 2.28, "flip": false, "col": 0.55, "y_off": -0.06,
			"id": "sm_scarecrow", "title": "Meadow Crop Scarecrow",
			"lines": [
				"A cheerful straw scarecrow stitched together by Farmhand Milo to keep hungry crows out of the cabbage and pumpkin rows.",
				"Its straw sun hat tilts slightly in the valley breeze.",
			],
		},
		{
			"name": "OrchardBeehives", "tex": "res://assets/sprites/prop-beehive-boxes.png",
			"pos": Vector2(28.0, -12.4), "h": 1.68, "flip": false, "col": 0.88, "y_off": -0.06,
			"id": "sm_beehive_boxes", "title": "Sunapple Orchard Beehives",
			"lines": [
				"Two rustic wooden apiary boxes humming softly beside the Sunapple Orchard — Baker Talia uses their golden clover honey in her morning pastries.",
			],
		},
		{
			"name": "BarnabyFishRack", "tex": "res://assets/sprites/prop-fish-rack.png",
			"pos": Vector2(-19.2, 4.7), "h": 1.92, "flip": false, "col": 0.90, "y_off": -0.06,
			"id": "sm_fish_rack", "title": "Angler's Fish Drying Rack",
			"lines": [
				"Angler Barnaby's timber drying rack lined with fresh silver trout and golden carp caught right out of Sunmeadow River.",
			],
		},
	]
	for lm in sm_landmarks:
		var lm_pos: Vector2 = lm["pos"]
		_spawn_scenery_landmark(
			yard_root, str(lm["name"]), str(lm["tex"]), lm_pos, float(lm["h"]), bool(lm["flip"]),
			float(lm["col"]), float(lm["y_off"]), str(lm["id"]), str(lm["title"]), lm["lines"]
		)
		if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
			pathfinder.mark_dynamic_circle(lm_pos, float(lm["col"]) + 0.25)
		keep_clear.append(Vector3(lm_pos.x, lm_pos.y, float(lm["col"]) + 1.45))

	# Iconic Animated Sunmeadow Windmill overlooking the Southeast Farmlands (balances Sunmeadow Red Barn on the west!)
	_spawn_sunmeadow_windmill(keep_clear)

	# East Crossroads Signpost (Market Square -> East Bridge): clickable village directions so travelers always know the way!
	var sign_e := get_node_or_null("MarketSquare/SignpostE") as Node3D
	if sign_e != null and player != null:
		var sp_xz := Vector2(sign_e.global_position.x, sign_e.global_position.z)
		player.interactables.append({
			"kind": "route_sign",
			"id": "sm_east_crossroads_sign",
			"label": "Read the East Crossroads Signpost",
			"pos_xz": sp_xz,
			"walk_xz": sp_xz + Vector2(-0.9, 1.0),
			"ring_xz": sp_xz,
			"click_radius": 1.45,
			"sign_title": "Sunmeadow East Crossroads",
			"sign_lines": [
				"↘ EAST BRIDGE — Southern Farmlands, the Sunmeadow Windmill & Carpenter Rowan's Timber Shed.\n→ EAST LANE — Baker Talia's Hearth Bakery, Herbalist Fern & Miller Pip's Mill & Pantry.",
				"↑ NORTH — Warden's Guildhall, Sanctuary Lodge & Keeper Orin's Library, then the trail to Whispering Timberland.\n← WEST — Market Square, the Waystone & the West Bridge to Sunmeadow Red Barn.",
			],
		})

	# Curated house yards & cozy in-town grassy zones around ALL 10 cottages/halls + riverbank verges!
	var house_yards: Array[Dictionary] = [
		{"name": "HookLineTackle", "center": Vector2(-17.4, -1.8), "r_min": 4.2, "r_max": 9.8,  "flowers": 4, "rocks": 2},
		{"name": "TaliaBakery",    "center": Vector2(17.4, -1.8),  "r_min": 4.2, "r_max": 9.8,  "flowers": 4, "rocks": 2},
		{"name": "Guildhall",      "center": Vector2(-12.6, -14.2),"r_min": 5.0, "r_max": 10.6, "flowers": 4, "rocks": 2},
		{"name": "SanctuaryLodge", "center": Vector2(12.6, -14.2), "r_min": 5.0, "r_max": 10.6, "flowers": 4, "rocks": 2},
		{"name": "YourHome",       "center": Vector2(-26.8, -13.2),"r_min": 4.2, "r_max": 9.5,  "flowers": 3, "rocks": 1},
		{"name": "RowanCottage",   "center": Vector2(-34.6, -4.2), "r_min": 4.2, "r_max": 9.2,  "flowers": 3, "rocks": 1},
		{"name": "KaelCottage",    "center": Vector2(-31.2, 6.2),  "r_min": 4.0, "r_max": 9.5,  "flowers": 3, "rocks": 2},
		{"name": "OrinCottage",    "center": Vector2(26.6, -15.4), "r_min": 4.2, "r_max": 9.5,  "flowers": 3, "rocks": 1},
		{"name": "FernCottage",    "center": Vector2(35.0, -6.8),  "r_min": 4.2, "r_max": 9.2,  "flowers": 3, "rocks": 1},
		{"name": "PipCottage",     "center": Vector2(34.0, 5.2),   "r_min": 4.0, "r_max": 9.2,  "flowers": 3, "rocks": 1},
		{"name": "RiverVerges",    "center": Vector2(0.0, 5.8),    "r_min": 4.5, "r_max": 16.5, "flowers": 4, "rocks": 2},
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = 42719
	var f_idx := 0
	var r_idx := 0

	for yd in house_yards:
		var ctr: Vector2 = yd["center"]
		var rmin: float = float(yd["r_min"])
		var rmax: float = float(yd["r_max"])
		var want_f: int = int(yd["flowers"])
		var want_r: int = int(yd["rocks"])

		# 1. Place tasteful hand-drawn mossy village rocks around the yard
		var got_r := 0
		for attempt in range(42):
			if got_r >= want_r or rock_texs.is_empty():
				break
			var ang := rng.randf() * TAU
			var dist := rng.randf_range(rmin, rmax)
			var wx := ctr.x + cos(ang) * dist
			var wz := ctr.y + sin(ang) * dist
			if not is_valid_lawn.call(wx, wz, 3.2):
				continue
			var rtex: Texture2D = rock_texs[r_idx % rock_texs.size()]
			var gy := _sample_ground_y(wx, wz)
			var sp := Sprite3D.new()
			sp.name = "TownYardRock_%02d" % r_idx
			sp.texture = rtex
			var rock_h := rng.randf_range(0.56, 0.80)
			sp.pixel_size = rock_h / maxf(1.0, float(rtex.get_height()))
			sp.centered = false
			sp.offset = Vector2(-float(rtex.get_width()) * 0.5, 0.0)
			sp.flip_h = (rng.randf() < 0.5)
			sp.position = Vector3(wx, gy - 0.03, wz)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.alpha_scissor_threshold = 0.42
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			sp.modulate = Color(1.0, 0.96, 0.90, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			yard_root.add_child(sp)
			placed_pts.append(Vector2(wx, wz))
			r_idx += 1
			got_r += 1

		# 2. Place delicate hand-painted wildflower clusters around the yard (butterflies can land right on these!)
		var got_f := 0
		for attempt in range(56):
			if got_f >= want_f or flower_texs.is_empty():
				break
			var ang := rng.randf() * TAU
			var dist := rng.randf_range(rmin * 0.92, rmax)
			var wx := ctr.x + cos(ang) * dist
			var wz := ctr.y + sin(ang) * dist
			if not is_valid_lawn.call(wx, wz, 2.45):
				continue
			var ftex: Texture2D = flower_texs[f_idx % flower_texs.size()]
			var gy := _sample_ground_y(wx, wz)
			var sp := Sprite3D.new()
			sp.name = "TownYardFlower_%02d" % f_idx
			sp.texture = ftex
			var fl_h := rng.randf_range(0.54, 0.76)
			sp.pixel_size = fl_h / maxf(1.0, float(ftex.get_height()))
			sp.centered = false
			sp.offset = Vector2(-float(ftex.get_width()) * 0.5, 0.0)
			sp.flip_h = (rng.randf() < 0.5)
			sp.position = Vector3(wx, gy - 0.02, wz)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.alpha_scissor_threshold = 0.40
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			sp.modulate = Color(1.0, 0.98, 0.92, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			yard_root.add_child(sp)
			placed_pts.append(Vector2(wx, wz))
			_village_flower_spots.append(Vector3(wx, gy + fl_h * 0.68, wz))
			_yard_flower_sprites.append({"sprite": sp, "phase": rng.randf() * TAU})
			f_idx += 1
			got_f += 1

func _init_ambient_wildlife() -> void:
	var wildlife_root := Node3D.new()
	wildlife_root.name = "AmbientWildlife"
	add_child(wildlife_root)
	_wildlife_root = wildlife_root

	var bfly_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-butterfly-gold-sheet.png")
	var bird_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-songbird-robin-sheet.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = 81307

	# 1. Subtle Village Butterflies (only 5 spread across the whole town so it feels peaceful & natural!)
	if bfly_tex != null:
		var bfly_homes: Array[Vector2] = [
			Vector2(-15.5, 1.5),  # Hook & Line Tackle / West cottage lawn
			Vector2(-8.0, -9.5),  # Wildbound Guildhall / North plaza lawn
			Vector2(14.5, 1.5),   # Baker Talia's Hearth Bakery lawn
			Vector2(8.5, 20.5),   # South meadow & Rowan's timber verge
			Vector2(-24.0, 6.5),  # Kael's cottage & riverside garden
		]
		var bfly_tints: Array[Color] = [
			Color(1.0, 0.98, 0.92, 1.0),  # Golden Sunmeadow Swallowtail
			Color(1.06, 0.94, 0.84, 1.0), # Warm Honey Monarch
			Color(0.96, 1.02, 0.98, 1.0), # Soft Sunlit Cream-Gold
			Color(1.0, 0.96, 0.88, 1.0),
			Color(1.04, 0.98, 0.90, 1.0),
		]
		for i in range(bfly_homes.size()):
			var home: Vector2 = bfly_homes[i]
			var gy := _sample_ground_y(home.x, home.y)
			var sp := Sprite3D.new()
			sp.name = "VillageButterfly_%d" % i
			sp.texture = bfly_tex
			sp.region_enabled = true
			sp.region_rect = Rect2(0.0, 0.0, 128.0, 128.0)
			sp.pixel_size = rng.randf_range(0.44, 0.52) / 128.0
			sp.centered = true
			sp.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = false
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			sp.modulate = bfly_tints[i % bfly_tints.size()]
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sp.position = Vector3(home.x, gy + 0.95, home.y)
			wildlife_root.add_child(sp)

			var tgt := home + Vector2(rng.randf_range(-4.5, 4.5), rng.randf_range(-3.5, 3.5))
			_ambient_butterflies.append({
				"sprite": sp,
				"home": home,
				"pos": Vector3(home.x, gy + 0.95, home.y),
				"target": Vector3(tgt.x, _sample_ground_y(tgt.x, tgt.y) + 0.95, tgt.y),
				"state": "flutter", # "flutter" | "approach" | "perched"
				"timer": rng.randf_range(3.5, 9.0),
				"flap_phase": rng.randf() * 10.0,
				"wobble_seed": rng.randf() * TAU,
				"base_tint": bfly_tints[i % bfly_tints.size()],
			})

	# 2. Living Meadow & Woodland Songbirds (5 birds total: naturally alternate between tree-to-tree flights
	#    and landing on open grass/dirt to hop & peck — startling swiftly into the air when you walk close!)
	if bird_tex != null and not _timber_trees.is_empty():
		var tree_ids: Array = _timber_trees.keys()
		for i in range(5):
			var sp := Sprite3D.new()
			sp.name = "VillageSongbird_%d" % i
			sp.texture = bird_tex
			sp.region_enabled = true
			sp.region_rect = Rect2(0.0, 0.0, 128.0, 128.0)
			sp.pixel_size = rng.randf_range(0.56, 0.64) / 128.0
			sp.centered = true
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = false
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			sp.modulate = Color(1.0, 0.98, 0.94, 0.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sp.visible = false
			wildlife_root.add_child(sp)

			var roost_tid: String = str(tree_ids[(i * 11 + 3) % tree_ids.size()])
			var bdata: Dictionary = {
				"sprite": sp,
				"state": "hidden_in_tree", # "hidden_in_tree" | "flying" | "ground_forage"
				"roost_tree_id": roost_tid,
				"target_tree_id": "",
				"landing_mode": "tree", # "tree" | "ground"
				"ground_pos": Vector3.ZERO,
				"hop_phase": rng.randf() * TAU,
				"timer": 1.4 if i == 0 else (4.2 if i == 1 else rng.randf_range(6.5 + float(i) * 3.0, 12.0 + float(i) * 3.5)),
				"start_pos": Vector3.ZERO,
				"end_pos": Vector3.ZERO,
				"flight_t": 0.0,
				"flight_dur": 5.5,
				"arc_h": 2.4,
				"flap_phase": rng.randf() * 10.0,
			}
			_ambient_songbirds.append(bdata)

	# 3. Cozy Startled Riverbank Frogs along the Solara River shorelines!
	# Sitting quietly along grassy water edges -> hop & splash-dive cleanly into the river when you walk by!
	var frog_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-river-frog-sheet.png")
	if frog_tex != null and pathfinder != null and pathfinder.has_method("_river_z_at"):
		# Curated grassy shoreline spots (north & south banks, strictly clear of cobblestone plaza & bridge railings!)
		var frog_specs: Array[Dictionary] = [
			{"x": -22.5, "side": -1.0}, # North bank far-west grassy bend
			{"x": -16.8, "side": -1.0}, # North bank near Barnaby's reeds
			{"x": 16.4,  "side": -1.0}, # North bank east grassy shore
			{"x": 24.2,  "side": -1.0}, # North bank east creek curve
			{"x": -20.5, "side": 1.0},  # South bank by Red Barn willow
			{"x": -4.6,  "side": 1.0},  # South bank central grassy verge
			{"x": 6.4,   "side": 1.0},  # South bank east meadow edge
		]
		for fi in range(frog_specs.size()):
			var fx: float = float(frog_specs[fi]["x"])
			var side: float = float(frog_specs[fi]["side"])
			var rz: float = pathfinder._river_z_at(fx)
			# Walk cleanly outward from river centerline until solidly on dry shoreline grass/dirt (NEVER floating over water!)
			var bank_z: float = rz + side * 3.35
			for _step in range(32):
				var rd: float = pathfinder._river_dist_at(fx, bank_z)
				var gy_chk: float = _sample_ground_y(fx, bank_z)
				if rd >= 4.05 and gy_chk >= -0.02 and not pathfinder.is_river_water(fx, bank_z):
					break
				bank_z += side * 0.16
			bank_z += side * 0.42
			var bank_y: float = _sample_ground_y(fx, bank_z)
			# Dive target right inside the turquoise river channel!
			var dive_dx: float = rng.randf_range(-0.95, 0.95)
			if absf(dive_dx) < 0.35:
				dive_dx = 0.55 if (fi % 2 == 0) else -0.55
			var water_x: float = fx + dive_dx
			var water_z: float = pathfinder._river_z_at(water_x) + side * 0.85
			var bank_pos := Vector3(fx, bank_y, bank_z)
			var water_pos := Vector3(water_x, -0.54, water_z)

			var fsp := Sprite3D.new()
			fsp.name = "RiverFrog_%d" % fi
			fsp.texture = frog_tex
			fsp.region_enabled = true
			fsp.region_rect = Rect2(0.0, 0.0, 256.0, 256.0)
			fsp.centered = false
			fsp.pixel_size = 0.44 / 256.0 # Cute natural ~0.44m riverbank frog!
			fsp.offset = Vector2(-128.0, 0.0)
			fsp.position = bank_pos + Vector3(0.0, -0.02, 0.0)
			fsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			fsp.flip_h = (water_x < fx)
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
				"state": "sitting", # "sitting" | "jumping" | "submerged"
				"jump_t": 0.0,
				"jump_dur": 0.52,
				"timer": rng.randf_range(3.0, 9.0),
				"phase": rng.randf_range(0.0, TAU),
				"hop_t": -1.0,
				"facing_left": (water_x < fx),
			})

	# 4. Habitat-Specific Ambient Leaping Fish (River pool in Sunmeadow — ready for Pond/Lake/Ocean in future zones!)
	_fish_jump_timer = 2.4

const HABITAT_JUMP_FISH := {
	"river": [
		{"id": "sunmeadow_minnow", "weight": 34, "size": 0.64, "arc_h": 1.12, "big": false},
		{"id": "silver_trout",     "weight": 28, "size": 0.84, "arc_h": 1.38, "big": false},
		{"id": "brook_perch",      "weight": 18, "size": 0.78, "arc_h": 1.25, "big": false},
		{"id": "largemouth_bass",  "weight": 10, "size": 0.92, "arc_h": 1.46, "big": true},
		{"id": "crimson_salmon",   "weight": 6,  "size": 1.02, "arc_h": 1.62, "big": true},
		{"id": "golden_carp",      "weight": 4,  "size": 0.96, "arc_h": 1.50, "big": true},
	],
	"pond": [
		{"id": "sunmeadow_minnow", "weight": 30, "size": 0.64, "arc_h": 1.08, "big": false},
		{"id": "brook_perch",      "weight": 26, "size": 0.78, "arc_h": 1.24, "big": false},
		{"id": "largemouth_bass",  "weight": 22, "size": 0.94, "arc_h": 1.48, "big": true},
		{"id": "golden_carp",      "weight": 14, "size": 0.98, "arc_h": 1.52, "big": true},
		{"id": "channel_catfish",  "weight": 8,  "size": 1.04, "arc_h": 1.42, "big": true},
	],
}

func _pick_jump_fish_for_habitat(habitat: String) -> Dictionary:
	var pool: Array = HABITAT_JUMP_FISH.get(habitat, HABITAT_JUMP_FISH["river"])
	var total_w := 0
	for e in pool:
		total_w += int(e["weight"])
	var roll: int = randi() % maxi(1, total_w)
	var acc := 0
	for e in pool:
		acc += int(e["weight"])
		if roll < acc:
			return e
	return pool[0]

func _spawn_water_splash_ripple(pos_xz: Vector2, is_big: bool = false, play_sound: bool = true) -> void:
	if _wildlife_root == null:
		return
	var r_mesh := TorusMesh.new()
	r_mesh.inner_radius = 0.24
	r_mesh.outer_radius = 0.30
	r_mesh.rings = 20
	r_mesh.ring_segments = 6
	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.92, 0.98, 1.0, 0.88)
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mat.no_depth_test = false
	r_mesh.material = r_mat

	var ring := MeshInstance3D.new()
	ring.mesh = r_mesh
	ring.position = Vector3(pos_xz.x, -0.495, pos_xz.y)
	ring.scale = Vector3(0.45, 0.25, 0.45)
	_wildlife_root.add_child(ring)

	# Crisp burst of bright sunlit water droplets!
	var drops := CPUParticles3D.new()
	drops.position = Vector3(pos_xz.x, -0.48, pos_xz.y)
	drops.one_shot = true
	drops.explosiveness = 0.92
	drops.amount = 10 if is_big else 6
	drops.lifetime = 0.48 if is_big else 0.38
	drops.direction = Vector3(0.0, 1.0, 0.0)
	drops.spread = 42.0
	drops.initial_velocity_min = 1.6 if is_big else 1.15
	drops.initial_velocity_max = 2.9 if is_big else 2.15
	drops.gravity = Vector3(0.0, -7.8, 0.0)
	var dm := SphereMesh.new()
	dm.radius = 0.055 if is_big else 0.042
	dm.height = dm.radius * 2.0
	dm.radial_segments = 6
	dm.rings = 4
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.92, 0.98, 1.0, 0.92)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.material = dmat
	drops.mesh = dm
	drops.emitting = true
	_wildlife_root.add_child(drops)

	_ambient_water_ripples.append({
		"ring": ring,
		"mat": r_mat,
		"drops": drops,
		"age": 0.0,
		"dur": 1.05 if is_big else 0.85,
		"max_s": 3.4 if is_big else 2.4,
	})

	if play_sound and player != null:
		var dist := Vector2(player.global_position.x, player.global_position.z).distance_to(pos_xz)
		if dist <= 22.0:
			AudioManager.water_plop(is_big)

func _spawn_leaping_river_fish(forced_x: float = 9999.0, forced_species: String = "") -> void:
	if _wildlife_root == null or pathfinder == null:
		return
	var wkind := str(pathfinder.get("water_kind"))
	if wkind == "none":
		return
	var is_pond := (wkind == "pond")
	var habitat := "pond" if is_pond else "river"
	var x0 := 0.0
	var z0 := 0.0
	var x1 := 0.0
	var z1 := 0.0

	if is_pond:
		var pc: Vector2 = pathfinder.pond_center
		var ang0 := randf_range(0.0, TAU)
		var r0 := randf_range(0.15, 0.56)
		x0 = pc.x + cos(ang0) * pathfinder.pond_rx * r0
		z0 = pc.y + sin(ang0) * pathfinder.pond_rz * r0
		var jump_dir := 1.0 if (randf() < 0.5) else -1.0
		x1 = clampf(x0 + randf_range(1.5, 2.2) * jump_dir, pc.x - pathfinder.pond_rx * 0.68, pc.x + pathfinder.pond_rx * 0.60)
		z1 = clampf(z0 + randf_range(-0.85, 0.85), pc.y - pathfinder.pond_rz * 0.62, pc.y + pathfinder.pond_rz * 0.62)
		if pathfinder.is_on_pier_xz(x0, z0) or pathfinder.is_on_pier_xz(x1, z1):
			x0 = pc.x - 2.6
			x1 = pc.x - 0.6
			z0 = pc.y - 1.2
			z1 = pc.y - 0.5
	else:
		if not pathfinder.has_method("_river_z_at"):
			return
		var rx := forced_x
		if rx > 9000.0:
			var picked := false
			for _attempt in range(12):
				var cand_x: float
				if player != null and absf(player.global_position.z - 12.0) < 16.0:
					cand_x = clampf(player.global_position.x + randf_range(-12.5, 12.5), -32.0, 32.0)
				else:
					cand_x = randf_range(-28.0, 28.0)
				if _is_sunmeadow_village() and (absf(cand_x + 11.2) < 4.6 or absf(cand_x - 11.2) < 4.6):
					continue
				var cand_z: float = pathfinder._river_z_at(cand_x)
				if pathfinder.has_method("_is_on_bridge_xz") and (pathfinder._is_on_bridge_xz(cand_x, cand_z) or pathfinder._is_on_bridge_xz(cand_x - 2.2, cand_z) or pathfinder._is_on_bridge_xz(cand_x + 2.2, cand_z)):
					continue
				rx = cand_x
				picked = true
				break
			if not picked:
				rx = -18.0 if not _is_sunmeadow_village() else randf_range(-4.5, 4.5)
		var jump_dir := 1.0 if (randf() < 0.5) else -1.0
		var span_x := randf_range(1.65, 2.45) * jump_dir
		if _is_sunmeadow_village() and (absf((rx + span_x) + 11.2) < 3.6 or absf((rx + span_x) - 11.2) < 3.6):
			span_x = -span_x
		var end_z_chk: float = pathfinder._river_z_at(rx + span_x)
		if pathfinder.has_method("_is_on_bridge_xz") and pathfinder._is_on_bridge_xz(rx + span_x, end_z_chk):
			span_x = -span_x
		x0 = rx
		x1 = clampf(rx + span_x, -35.0, 35.0)
		z0 = pathfinder._river_z_at(x0) + randf_range(-0.9, 0.9)
		z1 = pathfinder._river_z_at(x1) + randf_range(-0.9, 0.9)

	var spec: Dictionary = _pick_jump_fish_for_habitat(habitat)
	if not forced_species.is_empty():
		for e in HABITAT_JUMP_FISH.get(habitat, HABITAT_JUMP_FISH["river"]):
			if str(e["id"]) == forced_species:
				spec = e
				break

	var fid := str(spec["id"])
	var ftex := GameState.load_crisp_tex("res://assets/sprites/fish-%s.png" % fid)
	if ftex == null:
		return

	var sp := Sprite3D.new()
	sp.name = "LeapingFish_%s" % fid
	sp.texture = ftex
	sp.centered = true
	var fsize: float = float(spec["size"])
	sp.pixel_size = fsize / maxf(1.0, float(ftex.get_width()))
	sp.position = Vector3(x0, -0.44, z0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.flip_h = (x1 < x0) # Fish textures face RIGHT -> flip when leaping LEFT so it ALWAYS jumps head-first!
	sp.shaded = false
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.35
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_wildlife_root.add_child(sp)

	var is_big := bool(spec["big"])
	_spawn_water_splash_ripple(Vector2(x0, z0), false, false)

	_ambient_jump_fish.append({
		"sprite": sp,
		"start_pos": Vector3(x0, -0.44, z0),
		"end_pos": Vector3(x1, -0.44, z1),
		"arc_h": float(spec["arc_h"]) * randf_range(0.94, 1.12),
		"t": 0.0,
		"dur": randf_range(0.82, 1.02),
		"dir_sign": 1.0 if (x1 >= x0) else -1.0,
		"big": is_big,
	})

func _get_tree_canopy_pos(tree_id: String) -> Vector3:
	if not _timber_trees.has(tree_id):
		return Vector3(0.0, 3.8, 0.0)
	var tr: Dictionary = _timber_trees[tree_id]
	var pxz: Vector2 = tr["pos_xz"]
	var gy := _sample_ground_y(pxz.x, pxz.y)
	var canopy_h := 3.6
	var sp: Sprite3D = tr.get("sprite", null)
	if sp != null and sp.texture != null:
		canopy_h = clampf(float(sp.texture.get_height()) * sp.pixel_size * 0.62, 2.6, 5.4)
	return Vector3(pxz.x, gy + canopy_h, pxz.y)

func _pick_bird_ground_spot(origin_xz: Vector2) -> Vector3:
	# Pick a natural sunlit walkable grass/dirt spot away from water & player where a robin can hop and peck!
	var p_xz := Vector2(player.global_position.x, player.global_position.z) if player != null else Vector2(999.0, 999.0)
	for _try in range(14):
		var ang := randf() * TAU
		var dist := randf_range(6.5, 16.5)
		var cand := origin_xz + Vector2(cos(ang), sin(ang)) * dist
		if absf(cand.x) > 35.0 or absf(cand.y) > 33.0:
			continue
		if cand.distance_to(p_xz) < 6.5:
			continue
		if pathfinder != null and pathfinder.has_method("is_walkable_xz") and not pathfinder.is_walkable_xz(cand.x, cand.y):
			continue
		if pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(cand.x, cand.y):
			continue
		var gy := _sample_ground_y(cand.x, cand.y)
		if gy < -0.15:
			continue
		return Vector3(cand.x, gy + 0.24, cand.y)
	return Vector3.ZERO

func _launch_songbird_flight(b: Dictionary, force_to_tree: bool = false, start_override: Vector3 = Vector3.ZERO) -> void:
	var origin_id: String = str(b.get("roost_tree_id", ""))
	var from_ground := (start_override != Vector3.ZERO)
	var origin_pos := start_override if from_ground else _get_tree_canopy_pos(origin_id)
	var sp: Sprite3D = b["sprite"]

	# ~42% of tree departures swoop gently down onto open grass/dirt to forage & hop (unless forced back to a tree!)
	if not force_to_tree and not from_ground and randf() < 0.42:
		var gspot := _pick_bird_ground_spot(Vector2(origin_pos.x, origin_pos.z))
		if gspot != Vector3.ZERO:
			var dist_g := origin_pos.distance_to(gspot)
			b["state"] = "flying"
			b["landing_mode"] = "ground"
			b["from_ground"] = false
			b["ground_pos"] = gspot
			b["target_tree_id"] = origin_id
			b["start_pos"] = origin_pos
			b["end_pos"] = gspot
			b["flight_t"] = 0.0
			b["flight_dur"] = clampf(dist_g / randf_range(4.4, 5.6), 2.2, 6.2)
			b["arc_h"] = randf_range(1.1, 2.2)
			sp.position = origin_pos
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.flip_h = (gspot.x < origin_pos.x)
			sp.modulate.a = 0.0
			sp.visible = true
			return

	var candidates: Array[String] = []
	for tid in _timber_trees.keys():
		var t_str := str(tid)
		if (not from_ground and t_str == origin_id) or bool(_timber_trees[tid]["felled"]):
			continue
		var dist := (_timber_trees[tid]["pos_xz"] as Vector2).distance_to(Vector2(origin_pos.x, origin_pos.z))
		if dist >= (8.0 if from_ground else 11.0) and dist <= 38.0:
			candidates.append(t_str)
	if candidates.is_empty():
		b["timer"] = randf_range(6.0, 12.0)
		return
	var dest_id: String = candidates[randi() % candidates.size()]
	var dest_pos := _get_tree_canopy_pos(dest_id)
	var dist_m := origin_pos.distance_to(dest_pos)
	b["state"] = "flying"
	b["landing_mode"] = "tree"
	b["from_ground"] = from_ground
	b["target_tree_id"] = dest_id
	b["start_pos"] = origin_pos
	b["end_pos"] = dest_pos
	b["flight_t"] = 0.0
	b["flight_dur"] = clampf(dist_m / randf_range(5.4 if from_ground else 4.4, 6.8 if from_ground else 5.6), 2.4, 8.5)
	b["arc_h"] = randf_range(2.2, 3.6) if from_ground else randf_range(1.6, 3.0)
	sp.position = origin_pos
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.flip_h = (dest_pos.x < origin_pos.x)
	sp.modulate.a = 1.0 if from_ground else 0.0
	sp.visible = true

func _startle_birds_in_tree(tree_id: String) -> void:
	if GameState.time_of_day == "night":
		return
	for b in _ambient_songbirds:
		if str(b["state"]) == "hidden_in_tree" and str(b["roost_tree_id"]) == tree_id:
			_launch_songbird_flight(b)

func _update_ambient_wildlife(delta: float, t: float) -> void:
	var is_night := (GameState.time_of_day == "night")
	var dusk_dim := 0.86 if GameState.time_of_day == "dusk" else 1.0

	# 1. Gentle breeze sway on newly placed house-yard flowers
	for yf in _yard_flower_sprites:
		var fsp: Sprite3D = yf["sprite"]
		if fsp != null and is_instance_valid(fsp):
			var ph: float = float(yf["phase"])
			fsp.rotation_degrees.z = sin(t * 1.85 + ph) * 2.2

	# 2. Animated Butterflies (fluttering smoothly over village yards & landing gently on flowers!)
	const BFLY_FLAP_SEQ := [0, 1, 2, 1]
	for bf in _ambient_butterflies:
		var sp: Sprite3D = bf["sprite"]
		if sp == null or not is_instance_valid(sp):
			continue
		if is_night:
			sp.visible = false
			continue
		sp.visible = true
		var bt: Color = bf["base_tint"]
		sp.modulate = Color(bt.r * dusk_dim, bt.g * dusk_dim, bt.b * dusk_dim, 1.0)

		var st: String = str(bf["state"])
		var pos: Vector3 = bf["pos"]
		var tgt: Vector3 = bf["target"]
		var wseed: float = float(bf["wobble_seed"])
		bf["timer"] = float(bf["timer"]) - delta

		if st == "perched":
			# Resting delicately on a flower blossom with wings folded upright (Frame 3) + occasional gentle wing breath!
			var breath := sin(t * 1.4 + wseed)
			var f_idx := 0 if breath > 0.92 else 3
			sp.region_rect = Rect2(float(f_idx) * 128.0, 0.0, 128.0, 128.0)
			sp.position = pos + Vector3(0.0, sin(t * 2.1 + wseed) * 0.012, 0.0)
			if float(bf["timer"]) <= 0.0:
				var hm: Vector2 = bf["home"]
				var nx := hm.x + randf_range(-6.5, 6.5)
				var nz := hm.y + randf_range(-5.5, 5.5)
				bf["target"] = Vector3(nx, _sample_ground_y(nx, nz) + randf_range(0.78, 1.35), nz)
				bf["state"] = "flutter"
				bf["timer"] = randf_range(5.5, 11.5)
		else:
			var to_t := tgt - pos
			var dist := to_t.length()
			var spd := 1.15 if st == "approach" else 1.45
			if dist > 0.06:
				var dir := to_t / dist
				var drift := Vector3(
					sin(t * 2.4 + wseed) * (0.14 if st == "approach" else 0.42),
					sin(t * 3.8 + wseed * 1.7) * (0.08 if st == "approach" else 0.24),
					cos(t * 2.1 + wseed * 1.3) * (0.12 if st == "approach" else 0.36)
				)
				pos += (dir * spd + drift) * delta
				# Keep butterfly gracefully above ground
				var min_y := _sample_ground_y(pos.x, pos.z) + (0.18 if st == "approach" else 0.55)
				pos.y = maxf(pos.y, min_y)
				if absf(dir.x) > 0.08:
					sp.flip_h = (dir.x < 0.0)
			bf["pos"] = pos
			sp.position = pos
			bf["flap_phase"] = float(bf["flap_phase"]) + delta * (11.5 if st == "flutter" else 9.0)
			var f_idx: int = BFLY_FLAP_SEQ[int(floor(float(bf["flap_phase"]))) % 4]
			sp.region_rect = Rect2(float(f_idx) * 128.0, 0.0, 128.0, 128.0)

			if st == "approach" and dist <= 0.22:
				bf["pos"] = tgt
				sp.position = tgt
				bf["state"] = "perched"
				bf["timer"] = randf_range(4.5, 9.5)
			elif st == "flutter" and (dist <= 0.65 or float(bf["timer"]) <= 0.0):
				# ~55% chance to pick a nearby town flower and land on it; otherwise drift to another sunlit yard spot!
				var picked_flower := Vector3.ZERO
				if not _village_flower_spots.is_empty() and randf() < 0.58:
					var hm2: Vector2 = bf["home"]
					var near_fl: Array[Vector3] = []
					for flp in _village_flower_spots:
						if Vector2(flp.x, flp.z).distance_to(hm2) <= 13.5:
							near_fl.append(flp)
					if not near_fl.is_empty():
						picked_flower = near_fl[randi() % near_fl.size()]
				if picked_flower != Vector3.ZERO:
					bf["target"] = picked_flower + Vector3(0.0, 0.14, 0.06)
					bf["state"] = "approach"
					bf["timer"] = 10.0
				else:
					var hm3: Vector2 = bf["home"]
					var nx2 := hm3.x + randf_range(-6.8, 6.8)
					var nz2 := hm3.y + randf_range(-5.8, 5.8)
					bf["target"] = Vector3(nx2, _sample_ground_y(nx2, nz2) + randf_range(0.75, 1.38), nz2)
					bf["timer"] = randf_range(5.0, 10.5)

	# 3. Animated Songbirds (tree-to-tree flights + landing on grass/dirt to hop & peck, flushing skyward when you approach!)
	const BIRD_FLAP_SEQ := [0, 1, 2, 1]
	var bird_p_xz := Vector2(player.global_position.x, player.global_position.z) if player != null else Vector2(999.0, 999.0)
	var bird_sneak := (player != null and bool(player.get("is_sneaking")))
	var flush_r := 2.8 if bird_sneak else 5.4
	for b in _ambient_songbirds:
		var sp: Sprite3D = b["sprite"]
		if sp == null or not is_instance_valid(sp):
			continue
		if is_night:
			sp.visible = false
			b["state"] = "hidden_in_tree"
			b["timer"] = randf_range(5.0, 12.0)
			continue
		var st: String = str(b["state"])
		if st == "hidden_in_tree":
			sp.visible = false
			b["timer"] = float(b["timer"]) - delta
			if float(b["timer"]) <= 0.0:
				_launch_songbird_flight(b)
		elif st == "ground_forage":
			# Resting & foraging on the ground with tucked wings (Frame 3): tiny hops + beak-pecks -> flushes upward if player walks near!
			var gpos: Vector3 = b.get("ground_pos", sp.position)
			var dist_to_p := minf(bird_p_xz.distance_to(Vector2(gpos.x, gpos.z)), _nearest_npc_dist(Vector2(gpos.x, gpos.z)) + 0.6)
			b["timer"] = float(b["timer"]) - delta
			if dist_to_p < flush_r or float(b["timer"]) <= 0.0:
				_launch_songbird_flight(b, true, sp.position)
				continue
			var hp := float(b.get("hop_phase", 0.0)) + delta * 3.2
			b["hop_phase"] = hp
			var cyc := fmod(hp, 8.5)
			var hop_y := 0.0
			var peck_rot := 0.0
			if cyc < 1.0:
				# Cute quick robin double-hop
				hop_y = absf(sin(cyc * PI * 2.0)) * 0.11
			elif cyc > 2.4 and cyc < 3.6:
				# Gentle forward beak-peck toward grass seeds
				var p_k := sin((cyc - 2.4) / 1.2 * PI)
				peck_rot = (-16.0 if not sp.flip_h else 16.0) * p_k
			elif cyc > 5.8 and cyc < 6.4:
				# Curious little head turn
				sp.flip_h = (int(floor(hp)) % 2 == 0)
			sp.position = gpos + Vector3(0.0, hop_y, 0.0)
			sp.rotation_degrees = Vector3(-18.0, 0.0, peck_rot)
			sp.region_rect = Rect2(3.0 * 128.0, 0.0, 128.0, 128.0) # Folded tucked wings!
			sp.modulate = Color(1.0 * dusk_dim, 0.98 * dusk_dim, 0.94 * dusk_dim, 1.0)
			sp.visible = true
		else:
			var fdur: float = maxf(1.0, float(b["flight_dur"]))
			var ft: float = float(b["flight_t"]) + delta / fdur
			b["flight_t"] = ft
			var lmode := str(b.get("landing_mode", "tree"))
			var from_g := bool(b.get("from_ground", false))
			if ft >= 1.0:
				if lmode == "ground":
					# Touch down cleanly on the grass/dirt and begin foraging!
					var gpos_end: Vector3 = b.get("ground_pos", b["end_pos"])
					sp.position = gpos_end
					sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
					sp.region_rect = Rect2(3.0 * 128.0, 0.0, 128.0, 128.0)
					sp.modulate = Color(1.0 * dusk_dim, 0.98 * dusk_dim, 0.94 * dusk_dim, 1.0)
					sp.visible = true
					b["state"] = "ground_forage"
					b["timer"] = randf_range(6.5, 13.0)
					b["hop_phase"] = randf() * 4.0
				else:
					# Landed cleanly inside destination tree canopy — disappear into the leaves!
					sp.visible = false
					b["state"] = "hidden_in_tree"
					b["roost_tree_id"] = str(b["target_tree_id"])
					b["timer"] = randf_range(6.0, 14.5)
				continue

			var p0: Vector3 = b["start_pos"]
			var p1: Vector3 = b["end_pos"]
			var pos := p0.lerp(p1, ft)
			var arc := sin(ft * PI) * float(b["arc_h"])
			var lateral := sin(ft * PI * 2.0) * 0.55
			var fwd := (p1 - p0).normalized()
			var side := Vector3(-fwd.z, 0.0, fwd.x)
			pos += Vector3(0.0, arc, 0.0) + side * lateral
			sp.position = pos
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.flip_h = (p1.x < p0.x)

			# Emerge cleanly from canopy (instant 1.0 alpha when flushing from ground!), fade into destination canopy (solid 1.0 when landing on ground!)
			var alpha := 1.0
			if not from_g and ft < 0.09:
				alpha = clampf(ft / 0.09, 0.0, 1.0)
			elif lmode == "tree" and ft > 0.90:
				alpha = clampf((1.0 - ft) / 0.10, 0.0, 1.0)
			sp.modulate = Color(1.0 * dusk_dim, 0.98 * dusk_dim, 0.94 * dusk_dim, alpha)
			sp.visible = true

			# Natural songbird wingbeat: brisk flap bursts (faster when flushing up from ground!) alternating with tucked glides!
			b["flap_phase"] = float(b["flap_phase"]) + delta * (16.5 if (from_g and ft < 0.35) else 13.5)
			var cycle_pos := fmod(float(b["flap_phase"]), 14.0)
			var f_idx: int = 3 if (cycle_pos >= 9.5 and ft > 0.18 and ft < 0.85 and not (from_g and ft < 0.35)) else int(BIRD_FLAP_SEQ[int(floor(cycle_pos)) % 4])
			sp.region_rect = Rect2(float(f_idx) * 128.0, 0.0, 128.0, 128.0)

	# 4. Cozy Riverbank Frogs (sit along water edge -> jump into the river with splash ripples when you walk by!)
	_frog_ribbit_cd = maxf(0.0, _frog_ribbit_cd - delta)
	var p_xz := Vector2(player.global_position.x, player.global_position.z) if player != null else Vector2(999.0, 999.0)
	var frog_dim := 0.72 if is_night else dusk_dim
	for fr in _ambient_frogs:
		var fsp: Sprite3D = fr["sprite"]
		if fsp == null or not is_instance_valid(fsp):
			continue
		var fst: String = str(fr["state"])
		var bpos: Vector3 = fr["bank_pos"]
		var wpos: Vector3 = fr["water_pos"]
		var b_xz := Vector2(bpos.x, bpos.z)
		var dist_p := minf(p_xz.distance_to(b_xz), _nearest_npc_dist(b_xz) + 0.4)

		if fst == "sitting":
			fsp.visible = true
			fsp.modulate = Color(frog_dim, frog_dim, frog_dim, 1.0)
			fsp.region_rect = Rect2(0.0, 0.0, 256.0, 256.0)
			fsp.flip_h = bool(fr["facing_left"])
			# Subtle living breathing throat pulse & occasional cute tiny hop in place
			var ph: float = float(fr["phase"])
			var hop_y := 0.0
			var ht: float = float(fr["hop_t"])
			if ht >= 0.0:
				ht += delta / 0.28
				if ht >= 1.0:
					fr["hop_t"] = -1.0
				else:
					fr["hop_t"] = ht
					hop_y = sin(ht * PI) * 0.16
			else:
				fr["timer"] = float(fr["timer"]) - delta
				if float(fr["timer"]) <= 0.0:
					fr["hop_t"] = 0.0
					fr["timer"] = randf_range(4.5, 11.0)
			var breath := 1.0 + sin(t * 3.6 + ph) * 0.032
			fsp.scale = Vector3(1.0, breath, 1.0)
			fsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			fsp.position = bpos + Vector3(0.0, -0.02 + hop_y, 0.0)

			# Startle & leap into the river whenever the player walks by!
			if dist_p < 3.65:
				fr["state"] = "jumping"
				fr["jump_t"] = 0.0
				fr["hop_t"] = -1.0
				fsp.scale = Vector3.ONE
				fsp.region_rect = Rect2(256.0, 0.0, 256.0, 256.0) # Mid-leap stretched dive frame!
				fsp.flip_h = (wpos.x < bpos.x)
				if _frog_ribbit_cd <= 0.0:
					AudioManager.frog_ribbit()
					_frog_ribbit_cd = 1.6

		elif fst == "jumping":
			var jt: float = float(fr["jump_t"]) + delta / float(fr["jump_dur"])
			fr["jump_t"] = jt
			if jt >= 1.0:
				# Plunged cleanly into the water -> disappear & spawn splash ripple!
				fsp.visible = false
				fr["state"] = "submerged"
				fr["timer"] = randf_range(22.0, 38.0)
				_spawn_water_splash_ripple(Vector2(wpos.x, wpos.z), false, true)
				continue
			var pos := bpos.lerp(wpos, jt)
			pos.y += sin(jt * PI) * 0.78
			fsp.position = pos
			var dsign := -1.0 if (wpos.x < bpos.x) else 1.0
			var pitch_z := lerpf(24.0, -34.0, jt) * dsign
			fsp.rotation_degrees = Vector3(-18.0, 0.0, pitch_z)
			var alpha := 1.0 if jt < 0.82 else clampf((1.0 - jt) / 0.18, 0.0, 1.0)
			fsp.modulate = Color(frog_dim, frog_dim, frog_dim, alpha)
			fsp.visible = true

		else: # "submerged" — quietly reappear on the bank later once player has walked away
			fsp.visible = false
			fr["timer"] = float(fr["timer"]) - delta
			if float(fr["timer"]) <= 0.0 and dist_p > 7.5:
				fr["state"] = "sitting"
				fr["timer"] = randf_range(4.0, 10.0)
				fr["hop_t"] = 0.0
				fsp.position = bpos + Vector3(0.0, -0.02, 0.0)
				fsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
				fsp.visible = true

	# 5. Ambient Leaping River Fish (graceful species-authentic arcs + splash ripples!)
	_fish_jump_timer -= delta
	if _fish_jump_timer <= 0.0:
		if _ambient_jump_fish.size() < 2:
			_spawn_leaping_river_fish()
		_fish_jump_timer = randf_range(4.5, 9.2)

	var fish_dim := 0.76 if is_night else dusk_dim
	for i in range(_ambient_jump_fish.size() - 1, -1, -1):
		var jf: Dictionary = _ambient_jump_fish[i]
		var jsp: Sprite3D = jf["sprite"]
		var jt: float = float(jf["t"]) + delta / float(jf["dur"])
		jf["t"] = jt
		if jt >= 1.0 or jsp == null or not is_instance_valid(jsp):
			var epos: Vector3 = jf["end_pos"]
			_spawn_water_splash_ripple(Vector2(epos.x, epos.z), bool(jf["big"]), true)
			if jsp != null and is_instance_valid(jsp):
				jsp.queue_free()
			_ambient_jump_fish.remove_at(i)
			continue
		var p0: Vector3 = jf["start_pos"]
		var p1: Vector3 = jf["end_pos"]
		var pos := p0.lerp(p1, jt)
		pos.y += sin(jt * PI) * float(jf["arc_h"])
		jsp.position = pos
		# Pitch head-up on emergence -> level with subtle playful wiggle at apex -> nose-down dive!
		var dsign: float = float(jf["dir_sign"])
		var slope_pitch := lerpf(44.0, -48.0, jt) * dsign
		var wiggle := sin(jt * TAU * 2.5) * 5.0
		jsp.rotation_degrees = Vector3(-18.0, 0.0, slope_pitch + wiggle)
		var pop := 1.0
		if jt < 0.08:
			pop = clampf(jt / 0.08, 0.25, 1.0)
		elif jt > 0.90:
			pop = clampf((1.0 - jt) / 0.10, 0.25, 1.0)
		jsp.scale = Vector3.ONE * pop
		jsp.modulate = Color(fish_dim, fish_dim, fish_dim, 1.0)

	# 6. Expanding Water Splash Ripples & Cleanup
	for i in range(_ambient_water_ripples.size() - 1, -1, -1):
		var wr: Dictionary = _ambient_water_ripples[i]
		var age: float = float(wr["age"]) + delta
		wr["age"] = age
		var dur: float = float(wr["dur"])
		var ring: MeshInstance3D = wr["ring"]
		var rmat: StandardMaterial3D = wr["mat"]
		var drops: CPUParticles3D = wr["drops"]
		if age >= dur:
			if ring != null and is_instance_valid(ring): ring.queue_free()
			if drops != null and is_instance_valid(drops): drops.queue_free()
			_ambient_water_ripples.remove_at(i)
			continue
		var u := clampf(age / dur, 0.0, 1.0)
		if ring != null and is_instance_valid(ring):
			var sc := lerpf(0.45, float(wr["max_s"]), ease(u, 0.55))
			ring.scale = Vector3(sc, 0.22, sc)
		if rmat != null:
			rmat.albedo_color.a = (1.0 - u) * 0.82

# ==============================================================================
# COOKING SYSTEM: OSRS-STYLE PLAYER-LIT LOG CAMPFIRES & LIVE BATCH COOKING!
# ==============================================================================
func _init_village_cooking_campfire() -> void:
	# Player-made campfires only! Light any chopped timber log from Bag -> Timber to build a fire anywhere on dry ground.
	pass

func _spawn_campfire_instance(fire_id: String, pos_xz: Vector2, log_id: String, is_permanent: bool) -> Dictionary:
	var fuel: Dictionary = GameState.CAMPFIRE_FUEL_DB.get(log_id, GameState.CAMPFIRE_FUEL_DB["birch_logs"])
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = "Campfire_%s" % fire_id
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	add_child(holder)

	var tex_path := "res://assets/sprites/prop-cooking-campfire-25d.png" if is_permanent else "res://assets/sprites/prop-player-campfire-25d.png"
	var tex := GameState.load_crisp_tex(tex_path)
	var world_h := 1.88 if is_permanent else 1.15
	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = tex
	sp.centered = false
	if tex != null:
		sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
		sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.position = Vector3(0.0, -0.08, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.42
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.89, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	# Soft grounded contact shadow underneath the stone ring / ash base
	var sh_img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for sy in range(48):
		for sx in range(48):
			var nx := (float(sx) - 23.5) / 22.0
			var ny := (float(sy) - 23.5) / 22.0
			var a := clampf(1.0 - sqrt(nx * nx + ny * ny), 0.0, 1.0)
			sh_img.set_pixel(sx, sy, Color(0.08, 0.06, 0.04, a * a * 0.40))
	var sh := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.15 if is_permanent else 1.45, 1.35 if is_permanent else 0.95)
	sh.mesh = qm
	sh.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	sh.position = Vector3(0.0, 0.03, 0.06)
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = ImageTexture.create_from_image(sh_img)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sh.material_override = smat
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sh)

	# Roaring animated StorybookFire centered dead-on the firewood coals inside the stone ring (directly beneath the kettle!)
	# Sprite is tilted -18 deg around X, so coals at 28% height sit at (0, 0.42, -0.16); offset strictly along ortho cam_ray to avoid Z-clip!
	var play_cam := get_node_or_null("GameplayCamera") as Camera3D
	var cam_ray_cf := (PlayerScript.ORTHO_CAM_OFFSET - Vector3(0.0, 0.95, -0.4)).normalized()
	var fire_scale := 0.62 if is_permanent else 0.76
	var fire_fx := StorybookFireScript.create("fireplace", fire_scale, 0.0, play_cam)
	var coal_anchor := Vector3(0.0, 0.61, -0.22) if is_permanent else Vector3(0.0, 0.46, -0.16)
	fire_fx.position = coal_anchor + cam_ray_cf * 0.08
	holder.add_child(fire_fx)

	# Warm crackling campfire light pool (shimmers brightly at Dusk & Night, mystical cyan-gold for Aetherwood!)
	var flt := OmniLight3D.new()
	flt.light_color = fuel.get("flame_col", Color(1.0, 0.60, 0.20))
	flt.light_energy = 1.65 if is_permanent else 1.85
	flt.omni_range = 6.5
	flt.position = Vector3(0.0, 0.90, 0.30)
	flt.shadow_enabled = false
	holder.add_child(flt)

	# Compact solid collider on Layer 2 so player doesn't walk into flames while ground click raycasts (Layer 1) pass cleanly!
	var sb := StaticBody3D.new()
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.68 if is_permanent else 0.46
	cyl.height = 1.6
	cs.shape = cyl
	cs.position = Vector3(0.0, 0.8, 0.0)
	sb.add_child(cs)
	holder.add_child(sb)
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		pathfinder.mark_dynamic_circle(pos_xz, 0.92)

	var station_title := ("Sunmeadow Village Campfire & Kettle" if _is_sunmeadow_village() else "Woodland Trail Campfire & Kettle") if is_permanent else str(fuel["name"])
	var now_s := Time.get_ticks_msec() / 1000.0
	var inter_dict: Dictionary = {
		"kind": "cooking_fire",
		"id": fire_id,
		"label": "Cook at %s" % station_title,
		"pos_xz": pos_xz,
		"pos_y": gy,
		"walk_xz": pos_xz,
		"ring_xz": pos_xz,
		"click_radius": 1.85 if is_permanent else 1.60,
	}
	player.interactables.append(inter_dict)

	var cf_data := {
		"id": fire_id,
		"title": station_title,
		"is_permanent": is_permanent,
		"fuel_id": log_id,
		"fuel_bonus": float(fuel.get("cook_bonus", 0.0)),
		"speed_mult": float(fuel.get("speed_mult", 1.0)),
		"station_bonus": 0.02 if is_permanent else 0.00,
		"expires_at": 0.0 if is_permanent else (now_s + float(fuel.get("burn_s", 90.0))),
		"stoked_until": 0.0,
		"holder": holder,
		"sprite": sp,
		"fire_fx": fire_fx,
		"light": flt,
		"pos_xz": pos_xz,
		"interactable": inter_dict,
	}
	_campfires[fire_id] = cf_data
	return cf_data

func _is_on_wooden_bridge(pxz: Vector2) -> bool:
	if pathfinder != null and pathfinder.has_method("is_on_pier_xz") and pathfinder.is_on_pier_xz(pxz.x, pxz.y):
		return true
	if pathfinder != null and pathfinder.has_method("_is_on_bridge_xz") and pathfinder._is_on_bridge_xz(pxz.x, pxz.y):
		return true
	if not _is_sunmeadow_village():
		return false
	# Exact oriented deck bounds matching both +-42 deg wooden bridges in VillagePathfinder!
	for bspec in [[Vector2(-11.2, 10.4), deg_to_rad(42.0)], [Vector2(11.2, 10.4), deg_to_rad(-42.0)]]:
		var c: Vector2 = bspec[0]
		var r: float = float(bspec[1])
		var dx := Vector2(cos(r), -sin(r))
		var dz := Vector2(sin(r), cos(r))
		var rel := pxz - c
		if absf(rel.dot(dx)) <= 5.5 and absf(rel.dot(dz)) <= 1.85:
			return true
	return false

func _on_light_fire_requested(log_id: String) -> void:
	if player == null or not is_instance_valid(player):
		return
	if not GameState.CAMPFIRE_FUEL_DB.has(log_id):
		hud.show_toast("You need chopped timber logs to light a campfire!")
		return
	if int(GameState.inventory.get(log_id, 0)) <= 0:
		hud.show_toast("You don't have any %s left!" % str(GameState.ITEMS_DB.get(log_id, {}).get("name", "Logs")))
		return
	var fuel: Dictionary = GameState.CAMPFIRE_FUEL_DB[log_id]
	var kindling_lvl := int(GameState.skills.get("kindling", {}).get("level", 1))
	var req_lvl := int(fuel.get("min_level", 1))
	if kindling_lvl < req_lvl:
		hud.show_toast("Lighting %s requires Kindling Lv.%d (currently Lv.%d)!" % [str(GameState.ITEMS_DB[log_id]["name"]), req_lvl, kindling_lvl])
		return

	var pxz := Vector2(player.global_position.x, player.global_position.z)
	# If standing right beside an existing campfire, stoke that fire with the log instead!
	for fid in _campfires.keys():
		var cf: Dictionary = _campfires[fid]
		if pxz.distance_to(cf["pos_xz"]) <= 2.35:
			_on_stoke_batch_requested(fid, log_id, 1)
			return

	# Prevent lighting inside water, on wooden bridge/pier planks, or directly blocking a building doorway!
	if pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(pxz.x, pxz.y):
		hud.show_toast("You can't light a campfire in the water! Step onto dry ground first.")
		return
	if _is_on_wooden_bridge(pxz):
		hud.show_toast("You can't light a campfire on wooden planks! Step onto the grassy bank first.")
		return
	if _is_sunmeadow_village():
		for d in GameState.BUILDING_DOORS:
			var dxz: Vector2 = d["door_xz"]
			if pxz.distance_to(dxz) <= 2.35:
				hud.show_toast("Don't block the doorway! Step a couple paces away before lighting a fire.")
				return

	# Require owning a Firestriker (from Emberkeeper Torin on Route 3 or in Bag!)
	var active_fs := GameState.get_active_firestriker_id()
	var is_torin_trial := (int(GameState.flags.get("torin_kindling_stage", 0)) == 1)
	if active_fs.is_empty():
		hud.show_toast("Visit Emberkeeper Torin by his campfire on East Route (Amberleaf Foothills) for your starter Flint & Dry Moss!")
		return
	if not GameState.is_skill_unlocked("kindling") and not is_torin_trial and GameState.get_item_qty("iron_strike_steel") <= 0 and GameState.get_item_qty("brass_tinderbox") <= 0:
		hud.show_toast("Speak with Emberkeeper Torin in Amberleaf Foothills to learn Kindling first!")
		return
	# Cancel any active gathering stances cleanly before lighting!
	if _player_fish_active:
		hud.stop_fishing()
	if not _active_chop_tree_id.is_empty():
		_stop_woodcutting()
	if not _active_harvest_node_id.is_empty():
		_stop_harvesting()
	if not _active_mining_spot_id.is_empty():
		_stop_mining()
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	if _ignite_active:
		_stop_fire_ignition()
	if _mill_active:
		_stop_windmill_milling()

	# Place an unlit timber stack on the ground right in front of you & kneel close beside it!
	var step_offsets: Array[Vector2] = [Vector2(-0.84, 0.10), Vector2(0.84, 0.10), Vector2(0.0, 0.88), Vector2(0.0, -0.88)]
	var step_xz := pxz + Vector2(-0.84, 0.10)
	for off in step_offsets:
		var cand := pxz + off
		var ok_cand := true
		if pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(cand.x, cand.y):
			ok_cand = false
		if ok_cand and pathfinder != null and pathfinder.has_method("is_walkable_xz") and not pathfinder.is_walkable_xz(cand.x, cand.y):
			ok_cand = false
		if ok_cand:
			step_xz = cand
			break
	player.global_position = Vector3(step_xz.x, _sample_ground_y(step_xz.x, step_xz.y) + 0.12, step_xz.y)
	player.face_toward_xz(pxz)

	_ignite_active = true
	_ignite_log_id = log_id
	_ignite_fs_id = active_fs
	_ignite_pos_xz = pxz
	_ignite_elapsed = 0.0
	_ignite_dur = GameState.get_kindling_ignite_time_s(active_fs) * GameState.get_weather_ignite_mult()
	_ignite_spark_cd = 0.0
	_spawn_unlit_log_pile(pxz)

	var fs_name := str(GameState.FIRESTRIKER_DB.get(active_fs, {}).get("name", "Flint & Dry Moss"))
	var log_name := str(GameState.ITEMS_DB.get(log_id, {}).get("name", "Logs"))
	player.set_cooking_stance(true, Vector3(pxz.x, _sample_ground_y(pxz.x, pxz.y) + 0.45, pxz.y), "ignite:" + active_fs)
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, "Lighting %s" % log_name, "%s (%.1fs)" % [fs_name, _ignite_dur], 0.0, 1, 0, 0, true)
	AudioManager.blip()

func _spawn_unlit_log_pile(pos_xz: Vector2) -> void:
	if _ignite_pile_root != null and is_instance_valid(_ignite_pile_root):
		_ignite_pile_root.queue_free()
	_ignite_pile_root = Node3D.new()
	_ignite_pile_root.name = "UnlitTimberPile"
	_ignite_pile_root.position = Vector3(pos_xz.x, _sample_ground_y(pos_xz.x, pos_xz.y), pos_xz.y)
	add_child(_ignite_pile_root)
	# Small dark charred soil ring + natural firewood logs + growing starter flame tongue!
	var ash_m := MeshInstance3D.new()
	var ash_c := CylinderMesh.new()
	ash_c.top_radius = 0.52; ash_c.bottom_radius = 0.56; ash_c.height = 0.03
	ash_m.mesh = ash_c
	var ash_mat := StandardMaterial3D.new()
	ash_mat.albedo_color = Color(0.16, 0.13, 0.10, 0.86)
	ash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ash_mat.roughness = 1.0
	ash_m.material_override = ash_mat
	ash_m.position = Vector3(0.0, 0.02, 0.0)
	_ignite_pile_root.add_child(ash_m)
	var log_mat := StandardMaterial3D.new()
	log_mat.albedo_color = Color(0.36, 0.23, 0.13)
	log_mat.roughness = 0.94
	for i in range(4):
		var lm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.075; cyl.bottom_radius = 0.088; cyl.height = 0.74
		lm.mesh = cyl
		lm.material_override = log_mat
		lm.position = Vector3(0.0, 0.10 + float(i / 2) * 0.08, 0.0)
		lm.rotation_degrees = Vector3(84.0, float(i) * 45.0 + 18.0, 0.0)
		_ignite_pile_root.add_child(lm)
	# Starter flame catching inside the logs as ignition progresses!
	var sf := StorybookFire.create("campfire", 0.55, 0.85)
	sf.name = "CatchingFlame"
	sf.position = Vector3(0.0, 0.12, 0.0)
	sf.scale = Vector3(0.001, 0.001, 0.001)
	sf.visible = false
	_ignite_pile_root.add_child(sf)

func _spawn_ignition_ember_fx(pos_xz: Vector2, spark_col: Color, frac: float) -> void:
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y) + 0.16
	# Crisp tiny bright flint sparks + subtle wisp of gray-warm smoke (NO chunky yellow balls!)
	var n_sparks := 3 if frac < 0.6 else 5
	for _i in range(n_sparks):
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := randf_range(0.018, 0.036)
		sm.radius = r; sm.height = r * 2.0
		m.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = spark_col.lerp(Color(1.0, 0.94, 0.65), randf() * 0.55)
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 2.4
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		m.position = Vector3(pos_xz.x + randf_range(-0.18, 0.18), gy + randf_range(0.0, 0.08), pos_xz.y + randf_range(-0.14, 0.14))
		add_child(m)
		var vel := Vector3(randf_range(-0.42, 0.42), randf_range(0.65, 1.35), randf_range(-0.32, 0.32))
		var tw := create_tween().set_parallel(true)
		tw.tween_property(m, "position", m.position + vel * 0.42, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.42)
		tw.chain().tween_callback(m.queue_free)
	if randf() < 0.55:
		var smk := MeshInstance3D.new()
		var qm := SphereMesh.new()
		qm.radius = randf_range(0.06, 0.10); qm.height = qm.radius * 2.0
		smk.mesh = qm
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.68, 0.66, 0.64, 0.28)
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smk.material_override = smat
		smk.position = Vector3(pos_xz.x + randf_range(-0.12, 0.12), gy + 0.10, pos_xz.y + randf_range(-0.10, 0.10))
		add_child(smk)
		var tw2 := create_tween().set_parallel(true)
		tw2.tween_property(smk, "position", smk.position + Vector3(randf_range(-0.18, 0.24), randf_range(0.75, 1.15), randf_range(-0.12, 0.12)), 0.90)
		tw2.tween_property(smk, "scale", Vector3.ONE * 2.1, 0.90)
		tw2.tween_property(smat, "albedo_color:a", 0.0, 0.90)
		tw2.chain().tween_callback(smk.queue_free)

func _stop_fire_ignition(toast_msg: String = "") -> void:
	_ignite_active = false
	_ignite_log_id = ""
	_ignite_fs_id = ""
	_ignite_elapsed = 0.0
	if _ignite_pile_root != null and is_instance_valid(_ignite_pile_root):
		_ignite_pile_root.queue_free()
		_ignite_pile_root = null
	if player != null and is_instance_valid(player) and player.is_cooking and not _cook_active and not _stoke_active:
		player.set_cooking_stance(false)
	if hud != null and hud.has_method("set_cooking_dock") and not _cook_active and not _stoke_active:
		hud.set_cooking_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)

func _process_fire_ignition(delta: float, _t: float) -> void:
	if not _ignite_active:
		return
	if player == null or not is_instance_valid(player) or not player.is_cooking:
		_stop_fire_ignition()
		return
	if int(GameState.inventory.get(_ignite_log_id, 0)) <= 0:
		_stop_fire_ignition("No logs left to ignite!")
		return
	_ignite_elapsed += delta
	_ignite_spark_cd -= delta
	if player.has_method("update_cooking_anim"):
		player.update_cooking_anim(_ignite_elapsed, "ignite:" + _ignite_fs_id)
	var frac := clampf(_ignite_elapsed / maxf(0.5, _ignite_dur), 0.0, 1.0)
	if _ignite_pile_root != null and is_instance_valid(_ignite_pile_root):
		var cf_node := _ignite_pile_root.get_node_or_null("CatchingFlame") as Node3D
		if cf_node != null:
			if frac >= 0.45:
				var g_t := clampf((frac - 0.45) / 0.55, 0.0, 1.0)
				cf_node.visible = true
				cf_node.scale = Vector3.ONE * lerpf(0.18, 0.78, g_t)
			else:
				cf_node.visible = false
	var fs_meta: Dictionary = GameState.FIRESTRIKER_DB.get(_ignite_fs_id, GameState.FIRESTRIKER_DB["flint_dry_moss"])
	var spark_col: Color = fs_meta.get("spark_col", Color(1.0, 0.74, 0.25))
	var spark_interval := 0.34 if _ignite_fs_id in ["flint_dry_moss", "brass_tinderbox"] else (0.16 if _ignite_fs_id in ["spark_wheel_striker", "stormflint_igniter", "solara_hearthstone"] else 0.24)
	if _ignite_spark_cd <= 0.0:
		_ignite_spark_cd = spark_interval
		_spawn_ignition_ember_fx(_ignite_pos_xz, spark_col, frac)
	var rem_s := maxf(0.0, _ignite_dur - _ignite_elapsed)
	if hud != null and hud.has_method("set_cooking_dock"):
		var log_nm := str(GameState.ITEMS_DB.get(_ignite_log_id, {}).get("name", "Logs"))
		hud.set_cooking_dock(true, "Igniting %s" % log_nm, "%s • %.1fs left" % [str(fs_meta["name"]), rem_s], frac, 1, 0, 0, true)
	if frac < 1.0:
		return
	# Fire catches cleanly!
	var fin_log := _ignite_log_id
	var fin_pos := _ignite_pos_xz
	var fin_fs := _ignite_fs_id
	_stop_fire_ignition()
	var fuel: Dictionary = GameState.CAMPFIRE_FUEL_DB.get(fin_log, GameState.CAMPFIRE_FUEL_DB["birch_logs"])
	GameState.consume_item(fin_log, 1)
	var light_xp := int(fuel.get("light_xp", 22))
	if GameState.is_skill_unlocked("kindling"):
		GameState.add_skill_xp("kindling", light_xp, "")
	if int(GameState.flags.get("torin_kindling_stage", 0)) == 1:
		GameState.flags["torin_kindling_stage"] = 2
		GameState.save_game()
		GameState.state_changed.emit()
		if hud != null:
			hud.show_toast("Your campfire caught flame! Speak with Emberkeeper Torin to complete your Kindling Trial!")
	AudioManager.fire_stoke()
	var fid := "player_fire_%d" % _campfire_seq
	_campfire_seq += 1
	var new_cf := _spawn_campfire_instance(fid, fin_pos, fin_log, false)
	var now_l := Time.get_ticks_msec() / 1000.0
	new_cf["expires_at"] = now_l + float(fuel.get("burn_s", 90.0)) * GameState.get_kindling_burn_mult()
	if fin_log != "birch_logs":
		var ch_odds := clampf(0.25 + GameState.get_firestriker_charcoal_bonus(), 0.25, 0.70)
		if randf() < ch_odds:
			GameState.add_item("seasoned_charcoal", 1)
	_spawn_cooking_burst_fx(fin_pos, fuel.get("flame_col", Color(1.0, 0.65, 0.22)), false)
	if hud != null and int(GameState.flags.get("torin_kindling_stage", 0)) != 2:
		hud.show_toast("Lit a %s using %s!" % [str(fuel["name"]), str(GameState.FIRESTRIKER_DB.get(fin_fs, {}).get("name", "Firestriker"))])

func _open_challenger_npc_dialogue(cid: String, nd: Dictionary, portrait_path: String) -> bool:
	var cfg: Dictionary = GameState.TRAINER_CHALLENGER_DB.get(cid, {})
	if cfg.is_empty():
		return false
	var rec := GameState.get_challenger_record(cid)
	var fst := str(rec.get("favor_state", "none"))
	var fav := GameState.get_challenger_active_favor(cid)
	var npc_nm := str(nd.get("name", cfg["name"]))
	var btns: Array[Dictionary] = []
	var lines_arr: Array[String] = []
	if fst == "offer" and not fav.is_empty():
		lines_arr = [str(fav.get("prompt", "Could you lend me a hand?")) % GameState.player_name if "%s" in str(fav.get("prompt", "")) else str(fav.get("prompt", "Could you lend me a hand?"))]
		btns.append({
			"label": "Accept Favor: %s" % str(fav.get("title", "Favor")),
			"color": Color(0.22, 0.48, 0.24),
			"callback": func():
				GameState.accept_challenger_favor(cid)
				AudioManager.confirm()
				_sync_challenger_and_master_markers()
				hud.show_toast("Favor Accepted: %s! Check your Quest Journal anytime." % str(fav.get("title", "Favor")))
		})
	elif fst == "active" and not fav.is_empty():
		if GameState.is_challenger_favor_ready_to_turn_in(cid):
			lines_arr = ["You've got what I was hoping for, %s! Ready to trade it for your Gold and Wildkin Bond Shard?" % GameState.player_name]
			btns.append({
				"label": "Complete Favor (+Gold & Bond Shard!)",
				"color": Color(0.56, 0.34, 0.10),
				"callback": func():
					var cres := GameState.complete_challenger_favor(cid)
					if bool(cres.get("ok", false)):
						AudioManager.level_up()
						_sync_challenger_and_master_markers()
						var t_line := str(cres.get("turnin", "Thank you!"))
						if "%s" in t_line: t_line = t_line % GameState.player_name
						hud.open_dialogue(npc_nm, [t_line], portrait_path, [])
						hud.show_toast("Favor Complete! +%d G & 1x %s!" % [int(cres["gold"]), str(cres["shard_name"])])
					else:
						AudioManager.blip()
						hud.show_toast(str(cres.get("msg", "Not ready yet.")))
			})
		else:
			var p_str := str(fav.get("prompt", "Still working on that favor?"))
			lines_arr = [p_str % GameState.player_name if "%s" in p_str else p_str]
	else:
		var cd := GameState.get_challenger_cooldown_remaining_s(cid)
		var team := GameState.get_challenger_team(cid)
		var lv := GameState.get_challenger_team_level(cid)
		var bgold := GameState.get_challenger_battle_gold(cid)
		if cd <= 0.0:
			var clist: Array = cfg.get("challenge_lines", ["Up for a friendly Wildkin battle, %s?"])
			var c0 := str(clist[0])
			lines_arr = [c0 % GameState.player_name if "%s" in c0 else c0]
			var wins := int(rec.get("wins", 0))
			if wins > 0:
				lines_arr.append("My Wildkin have been training hard since our last match — we're stronger than ever!")
			btns.append({
				"label": "Challenge to Battle",
				"color": Color(0.62, 0.20, 0.18),
				"callback": func():
					hud.start_trainer_team_battle(npc_nm, team, bgold, func(won: bool):
						if won:
							var wres := GameState.record_challenger_battle_win(cid)
							_sync_challenger_and_master_markers()
							if bool(wres.get("offer_favor", false)):
								_open_challenger_npc_dialogue(cid, nd, portrait_path)
							else:
								hud.show_toast("Beat %s! They'll be ready for a stronger rematch in 24 hours." % npc_nm)
					)
			})
		else:
			var rem_txt := GameState.format_cooldown_hm(int(cd))
			lines_arr = [
				"Still catching my breath and training my Wildkin after our last battle, %s!" % GameState.player_name,
				"Check back in %s — my team will be even stronger and ready for a rematch!" % rem_txt,
			]
			_prepend_rain_dialogue(cid, lines_arr)
	hud.open_dialogue(npc_nm, lines_arr, portrait_path, btns)
	return true

func _open_dain_hunting_menu(nd: Dictionary, portrait_path: String, dain_mina_note: String = "") -> void:
	var d_stg := int(GameState.flags.get("dain_hunt_stage", 0))
	var lines_arr: Array[String] = []
	var btns: Array[Dictionary] = []
	if d_stg == 0:
		hud.play_cutscene("dain_hunt_intro", func():
			if GameState.get_item_qty("ashwood_shortbow") <= 0:
				GameState.add_item("ashwood_shortbow", 1)
			if GameState.get_item_qty("flint_arrows") < 25:
				GameState.add_item("flint_arrows", 25 - GameState.get_item_qty("flint_arrows"))
			if GameState.tool_belt.size() > 4:
				GameState.tool_belt[4] = "ashwood_shortbow"
			GameState.active_tool_id = "ashwood_shortbow"
			GameState.active_arrow_id = "flint_arrows"
			GameState.flags["dain_hunt_stage"] = 1
			GameState.save_game()
			GameState.state_changed.emit()
			hud.show_toast("Borrowed Dain's Ashwood Shortbow & 25 Flint Arrows! Hunt 1 Meadow Rabbit and bring back its Rabbit Pelt!")
		)
		return
	elif d_stg == 2:
		hud.play_cutscene("dain_hunt_complete", func():
			if GameState.get_item_qty("rabbit_pelt") > 0:
				GameState.consume_item("rabbit_pelt", 1)
			if GameState.get_item_qty("ashwood_shortbow") <= 0:
				GameState.add_item("ashwood_shortbow", 1)
			GameState.add_item("flint_arrows", 15)
			if GameState.tool_belt.size() > 4 and GameState.tool_belt[4].is_empty():
				GameState.tool_belt[4] = "ashwood_shortbow"
			if GameState.active_tool_id.is_empty():
				GameState.active_tool_id = "ashwood_shortbow"
			if GameState.active_arrow_id.is_empty():
				GameState.active_arrow_id = "flint_arrows"
			GameState.flags["dain_hunt_stage"] = 3
			GameState.flags["hunting_unlocked"] = true
			if GameState.skills.has("hunting"):
				GameState.skills["hunting"]["unlocked"] = true
				GameState.skills["hunting"]["level"] = maxi(1, int(GameState.skills["hunting"].get("level", 1)))
			GameState.save_game()
			GameState.state_changed.emit()
			hud.show_toast("HUNTING UNLOCKED! Huntsman Dain gifted you the Ashwood Shortbow (+15 Flint Arrows) — Hunting starts at Lv. 1!")
		)
		return
	elif d_stg == 1:
		var refill_note := ""
		if GameState.get_item_qty("flint_arrows") <= 0:
			GameState.add_item("flint_arrows", 15)
			GameState.active_arrow_id = "flint_arrows"
			GameState.save_game()
			GameState.state_changed.emit()
			refill_note = " Here — take 15 fresh Flint Arrows so you're not caught empty-handed!"
		lines_arr = [
			"Take my loaned Ashwood Shortbow out along the sunny glades, %s, and stalk down one Meadow Rabbit!%s" % [GameState.player_name, refill_note],
			"Hold Ctrl or C to crouch and slip closer without spooking them — click the rabbit to draw and loose, then click the glowing Loot Bag on the ground to gather the Rabbit Pelt and bring it right back to me!",
		]
		if not dain_mina_note.is_empty():
			lines_arr.insert(0, dain_mina_note)
		hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
		return

	# Huntsman Dain's Daily Hunting Commissions + Camp Hunter's Outfitter Shop (Bows, Arrows, Traps)!
	var hunt_stock: Array[String] = []
	for bt in GameState.HUNTING_BOW_TIERS:
		if int(bt["price"]) > 0:
			hunt_stock.append(str(bt["id"]))
	for ar in GameState.HUNTING_ARROW_TIERS:
		hunt_stock.append(str(ar["id"]))
	for trp in GameState.HUNTING_TRAP_TIERS:
		hunt_stock.append(str(trp["id"]))
	var dain_shop_btn := {
		"label": "Browse Hunter's Outfitter (Bows, Arrows & Traps)",
		"color": Color(0.24, 0.34, 0.46),
		"callback": func(): hud.open_shop_modal("Huntsman Dain's Camp Outfitter", hunt_stock),
	}
	var dds := GameState.get_dain_daily_status()
	var dst := str(dds.get("state", "cooldown"))
	var dspec: Dictionary = dds["next_spec"]
	var d_iid := str(dspec.get("item_id", "rabbit_pelt"))
	var d_inm := str(GameState.ITEMS_DB.get(d_iid, {}).get("name", d_iid))
	var d_qty := int(dspec.get("qty", 4))
	var d_req_lvl := int(dspec.get("req_lvl", 1))
	var d_xp := int(dspec.get("xp", 125))
	var d_gold := int(dspec.get("gold", 85))
	var d_have := int(dds.get("have_qty", 0))
	var hu_lvl_now := int(GameState.skills.get("hunting", {}).get("level", 1))
	match dst:
		"available":
			lines_arr = [
				"Good to see you back at camp, %s! Our drying racks could use a fresh hunting haul if your bowstring's taut." % GameState.player_name,
				"Bring me %d %s and I'll pay you %d Gold (plus +%d Hunting XP) for the haul — and I'll pay extra Gold and Hunting XP for every Perfected pelt you include!" % [d_qty, d_inm, d_gold, d_xp],
			]
			if hu_lvl_now < d_req_lvl:
				lines_arr.append("Heads up — that game takes Hunting Lv.%d to hunt cleanly. Keep practicing on smaller game and bring the pelts by whenever you're ready!" % d_req_lvl)
			if not dain_mina_note.is_empty():
				lines_arr.insert(0, dain_mina_note)
			var accept_dain_cb := func():
				var ares := GameState.accept_dain_daily()
				if bool(ares.get("ok", false)):
					AudioManager.confirm()
					hud.show_toast("Accepted Hunting Order: Gather %d %s for Huntsman Dain!" % [d_qty, d_inm])
			btns.append({
				"label": "Accept Hunting Order (%d %s)" % [d_qty, d_inm],
				"color": Color(0.20, 0.46, 0.24),
				"callback": accept_dain_cb,
			})
			btns.append(dain_shop_btn)
			_maybe_inject_lv99_mastery_cape("hunting", lines_arr, btns)
			hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
			return
		"ready_turn_in":
			var d_perf_id := GameState.get_perfected_pelt_id(d_iid)
			var d_std_have := int(GameState.inventory.get(d_iid, 0))
			var d_perf_have := int(GameState.inventory.get(d_perf_id, 0)) if d_perf_id != d_iid else 0
			var has_perf_choice := (d_perf_have > 0 and d_std_have >= d_qty)
			var forced_perf_cnt := maxi(0, d_qty - d_std_have)
			lines_arr = [
				"Fine work out on the trails, %s! Looks like you've got all %d %s ready in your pack." % [GameState.player_name, d_qty, d_inm],
				"Hand 'em over for the drying racks and I'll pay you fair — plus extra Gold and Hunting XP for any Perfected pelts in the haul!" if d_perf_have > 0 else "Hand 'em over for the drying racks and I'll pay you fair for the haul!",
			]
			if not dain_mina_note.is_empty():
				lines_arr.insert(0, dain_mina_note)
			var make_deliver_cb := func(pref_perf: bool) -> Callable:
				return func():
					var cres := GameState.complete_dain_daily(pref_perf)
					if bool(cres.get("ok", false)):
						AudioManager.item_received()
						var p_used := int(cres.get("perf_used", 0))
						var tot_xp := int(cres.get("xp", d_xp))
						var tot_g := int(cres.get("gold", d_gold))
						var p_note := (" (incl. %d Perfected bonus!)" % p_used) if p_used > 0 else ""
						hud.show_toast("Hunting Order Complete! Delivered %d %s%s (+%d Hunting XP, +%d Gold)!" % [d_qty, d_inm, p_note, tot_xp, tot_g])
			if has_perf_choice:
				var max_p_use := mini(d_perf_have, d_qty)
				var p_bon := GameState.calc_dain_perfected_bonus(d_iid, d_qty, d_xp, max_p_use)
				btns.append({
					"label": "Deliver w/ %d Perfected (+%d XP, +%dg)" % [max_p_use, d_xp + int(p_bon["bonus_xp"]), d_gold + int(p_bon["bonus_gold"])],
					"color": Color(0.64, 0.40, 0.08),
					"callback": make_deliver_cb.call(true),
				})
				btns.append({
					"label": "Deliver %d Standard (+%d XP, +%dg)" % [d_qty, d_xp, d_gold],
					"color": Color(0.32, 0.44, 0.24),
					"callback": make_deliver_cb.call(false),
				})
			else:
				var p_bon := GameState.calc_dain_perfected_bonus(d_iid, d_qty, d_xp, forced_perf_cnt)
				var lbl_p := (" (%d Perfected)" % forced_perf_cnt) if forced_perf_cnt > 0 else ""
				btns.append({
					"label": "Deliver %d %s%s (+%d XP, +%dg)" % [d_qty, d_inm, lbl_p, d_xp + int(p_bon["bonus_xp"]), d_gold + int(p_bon["bonus_gold"])],
					"color": Color(0.58, 0.36, 0.10),
					"callback": make_deliver_cb.call(false),
				})
			btns.append(dain_shop_btn)
			_maybe_inject_lv99_mastery_cape("hunting", lines_arr, btns)
			hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
			return
		"in_progress":
			var noct_hint := " Remember — Wild Boars and Gray Wolves only prowl after nightfall!" if d_iid in ["coarse_boar_hide", "sturdy_wolf_pelt"] else ""
			lines_arr = [
				"How's that hunting order coming along, %s? You've got %d of the %d %s I asked for.%s" % [GameState.player_name, mini(d_have, d_qty), d_qty, d_inm, noct_hint],
				"Crouch with Ctrl or C to slip closer to shy game, and bring the pelts right back here once you've bagged the rest!",
			]
			if not dain_mina_note.is_empty():
				lines_arr.insert(0, dain_mina_note)
			btns.append(dain_shop_btn)
			_maybe_inject_lv99_mastery_cape("hunting", lines_arr, btns)
			hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
			return
		"cooldown":
			var rem_txt := GameState.format_cooldown_hm(int(dds.get("cooldown_s", 0)))
			lines_arr = [
				"Our drying racks are packed full for now thanks to you, %s! Check back in %s for my next Hunting Order (%d %s)." % [GameState.player_name, rem_txt, d_qty, d_inm],
				"Need fresh arrows, a stronger bow, or baited snares? Browse our camp outfitter gear anytime!",
			]
			if not dain_mina_note.is_empty():
				lines_arr.insert(0, dain_mina_note)
			btns.append(dain_shop_btn)
			_maybe_inject_lv99_mastery_cape("hunting", lines_arr, btns)
			if dain_mina_note.is_empty():
				_prepend_rain_dialogue("camp_prospector_dain", lines_arr)
			hud.open_dialogue(str(nd["name"]), lines_arr, portrait_path, btns)
			return

func _trigger_mina_pass_dispatch() -> void:
	pass

func _trigger_northern_pass_ambush() -> void:
	pass

func _position_player_beside_campfire(fire_xz: Vector2) -> void:
	if player == null or not is_instance_valid(player):
		return
	var p_xz := Vector2(player.global_position.x, player.global_position.z)
	var dist := p_xz.distance_to(fire_xz)
	# Prefer a cozy side-profile kneeling flank ~1.04m from the flames so his cast-iron skillet sits right over the fire!
	if dist >= 0.88 and dist <= 1.20 and absf(p_xz.x - fire_xz.x) >= 0.72:
		player.face_toward_xz(fire_xz)
		return
	var side_sign := -1.0 if p_xz.x <= fire_xz.x else 1.0
	var candidates: Array[Vector2] = [
		fire_xz + Vector2(side_sign * 1.04, 0.12),
		fire_xz + Vector2(-side_sign * 1.04, 0.12),
		fire_xz + Vector2(side_sign * 0.98, 0.48),
		fire_xz + Vector2(0.0, 1.10),
	]
	for cand in candidates:
		var ok := true
		if pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(cand.x, cand.y):
			ok = false
		if ok and pathfinder != null and pathfinder.has_method("is_walkable_xz") and not pathfinder.is_walkable_xz(cand.x, cand.y):
			ok = false
		if ok:
			player.global_position = Vector3(cand.x, _sample_ground_y(cand.x, cand.y) + 0.12, cand.y)
			break
	player.face_toward_xz(fire_xz)

func _on_stoke_fire_requested(fire_id: String, log_id: String) -> void:
	_on_stoke_batch_requested(fire_id, log_id, 1)

func _on_stoke_batch_requested(fire_id: String, log_id: String, count: int) -> void:
	if not _campfires.has(fire_id):
		if hud != null:
			if hud.has_method("is_cooking_modal_open_for") and hud.is_cooking_modal_open_for(fire_id):
				hud.close_all_modals(true)
			hud.show_toast("That campfire has already burned out!")
		return
	if not GameState.CAMPFIRE_FUEL_DB.has(log_id):
		return
	var have_qty := int(GameState.inventory.get(log_id, 0))
	var actual := mini(maxi(1, count), have_qty)
	if actual <= 0:
		hud.show_toast("No %s left to stoke the fire!" % str(GameState.ITEMS_DB.get(log_id, {}).get("name", "Logs")))
		return
	var fuel: Dictionary = GameState.CAMPFIRE_FUEL_DB[log_id]
	var kindling_lvl := int(GameState.skills.get("kindling", {}).get("level", 1))
	if kindling_lvl < int(fuel.get("min_level", 1)):
		hud.show_toast("Stoking with %s requires Kindling Lv.%d!" % [str(GameState.ITEMS_DB[log_id]["name"]), int(fuel["min_level"])])
		return

	var cf: Dictionary = _campfires[fire_id]
	var now_s := Time.get_ticks_msec() / 1000.0
	var is_perm := bool(cf["is_permanent"])
	var cur_fuel_id := str(cf.get("fuel_id", "birch_logs"))
	var require_same_wood := (not is_perm) or (float(cf.get("stoked_until", 0.0)) > now_s)
	if require_same_wood and log_id != cur_fuel_id:
		var need_nm := str(GameState.ITEMS_DB.get(cur_fuel_id, {}).get("name", cur_fuel_id))
		hud.show_toast("Stoke this %s with %s! (Step aside to light a new fire with different wood.)" % [str(cf["title"]), need_nm])
		return

	if _player_fish_active:
		hud.stop_fishing()
	if not _active_chop_tree_id.is_empty():
		_stop_woodcutting()
	if not _active_harvest_node_id.is_empty():
		_stop_harvesting()
	if not _active_mining_spot_id.is_empty():
		_stop_mining()
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	if _mill_active:
		_stop_windmill_milling()

	_stoke_active = true
	_stoke_fire_id = fire_id
	_stoke_log_id = log_id
	_stoke_remaining = actual
	_stoke_progress = 0.0
	_stoke_session_done = 0

	var pxz: Vector2 = cf["pos_xz"]
	_position_player_beside_campfire(pxz)
	player.set_cooking_stance(true, Vector3(pxz.x, _sample_ground_y(pxz.x, pxz.y) + 0.6, pxz.y), "stoke")
	var log_nm := str(GameState.ITEMS_DB.get(log_id, {}).get("name", "Logs"))
	hud.set_cooking_dock(true, log_nm, str(cf["title"]), 0.0, _stoke_remaining, _stoke_session_done, 0, true)

func _stop_stoking(toast_msg: String = "") -> void:
	_stoke_active = false
	_stoke_fire_id = ""
	_stoke_log_id = ""
	_stoke_remaining = 0
	_stoke_progress = 0.0
	if player != null and is_instance_valid(player) and player.is_cooking and not _cook_active:
		player.set_cooking_stance(false)
	if hud != null and hud.has_method("set_cooking_dock") and not _cook_active:
		hud.set_cooking_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)

func _apply_single_stoke_log(fire_id: String, log_id: String) -> bool:
	if not _campfires.has(fire_id) or int(GameState.inventory.get(log_id, 0)) <= 0:
		return false
	var fuel: Dictionary = GameState.CAMPFIRE_FUEL_DB[log_id]
	var cf: Dictionary = _campfires[fire_id]
	var now_s := Time.get_ticks_msec() / 1000.0
	var is_perm := bool(cf["is_permanent"])

	GameState.consume_item(log_id, 1)
	var xp_g := int(fuel.get("stoke_xp", maxi(10, int(round(float(fuel.get("light_xp", 22)) * 0.75)))))
	GameState.add_skill_xp("kindling", xp_g, "")
	GameState.activate_hearth_warmth(log_id, false)
	if log_id != "birch_logs":
		var k_lvl_c := int(GameState.skills.get("kindling", {}).get("level", 1))
		if randf() < clampf(0.35 + float(k_lvl_c) * 0.005 + GameState.get_firestriker_charcoal_bonus(), 0.35, 0.85):
			GameState.add_item("seasoned_charcoal", 1)
	AudioManager.fire_stoke()

	var new_bonus := float(fuel.get("cook_bonus", 0.0))
	var new_speed := float(fuel.get("speed_mult", 1.0))
	var upgraded := new_bonus >= float(cf.get("fuel_bonus", 0.0))
	if upgraded:
		cf["fuel_id"] = log_id
		cf["fuel_bonus"] = new_bonus
		cf["speed_mult"] = maxf(float(cf.get("speed_mult", 1.0)), new_speed)
		if not is_perm:
			cf["title"] = str(fuel["name"])
			var inter_d: Dictionary = cf.get("interactable", {})
			if not inter_d.is_empty():
				inter_d["label"] = "Cook / Stoke %s" % str(cf["title"])
	var add_burn := float(fuel.get("burn_s", 90.0)) * GameState.get_kindling_burn_mult()
	if is_perm:
		cf["stoked_until"] = minf(now_s + 900.0, maxf(float(cf.get("stoked_until", now_s)), now_s) + add_burn)
	else:
		cf["expires_at"] = minf(now_s + 900.0, maxf(float(cf["expires_at"]), now_s) + add_burn)
	var flt: OmniLight3D = cf.get("light", null)
	if flt != null and is_instance_valid(flt):
		if upgraded:
			flt.light_color = fuel.get("flame_col", Color(1.0, 0.62, 0.20))
		flt.light_energy = 2.45
	_spawn_cooking_burst_fx(cf["pos_xz"], fuel.get("flame_col", Color(1.0, 0.65, 0.22)), false)
	return true

func _open_campfire_cooking(fire_id: String) -> void:
	if not _campfires.has(fire_id):
		if hud != null:
			hud.show_toast("That campfire has already burned out!")
		return
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	if _mill_active:
		_stop_windmill_milling()
	var cf: Dictionary = _campfires[fire_id]
	player.face_toward_xz(cf["pos_xz"])
	var now_s := Time.get_ticks_msec() / 1000.0
	var rem_s := -1.0
	var burn_end_s := -1.0
	if not bool(cf["is_permanent"]):
		burn_end_s = float(cf["expires_at"])
		rem_s = maxf(0.0, burn_end_s - now_s)
	elif float(cf.get("stoked_until", 0.0)) > now_s:
		burn_end_s = float(cf["stoked_until"])
		rem_s = burn_end_s - now_s
	hud.open_cooking_modal({
		"fire_id": fire_id,
		"title": str(cf["title"]),
		"is_permanent": bool(cf["is_permanent"]),
		"station_bonus": float(cf["station_bonus"]),
		"fuel_bonus": float(cf["fuel_bonus"]),
		"speed_mult": float(cf["speed_mult"]),
		"fuel_id": str(cf["fuel_id"]),
		"can_stoke": true,
		"burn_left_s": rem_s,
		"burn_end_s": burn_end_s,
	})

func _on_cook_batch_requested(station_info: Dictionary, recipe_id: String, count: int) -> void:
	var fire_id := str(station_info.get("fire_id", ""))
	if not _campfires.has(fire_id):
		if hud != null:
			if hud.has_method("is_cooking_modal_open_for") and hud.is_cooking_modal_open_for(fire_id):
				hud.close_all_modals(true)
			hud.show_toast("Your campfire burned out!")
		return
	var max_c := GameState.get_max_cookable_count(recipe_id)
	var actual := mini(maxi(1, count), max_c)
	if actual <= 0:
		hud.show_toast("Not enough ingredients to cook that dish!")
		return
	var cf: Dictionary = _campfires[fire_id]
	if _player_fish_active:
		hud.stop_fishing()
	if not _active_chop_tree_id.is_empty():
		_stop_woodcutting()
	if not _active_harvest_node_id.is_empty():
		_stop_harvesting()
	if _cook_active:
		_stop_cooking()
	if _stoke_active:
		_stop_stoking()
	if _mill_active:
		_stop_windmill_milling()
	if not _active_mining_spot_id.is_empty():
		_stop_mining()

	_cook_active = true
	_cook_fire_id = fire_id
	_cook_recipe_id = recipe_id
	_cook_remaining = actual
	_cook_progress = 0.0
	_cook_sizzle_done = false
	_cook_session_ok = 0
	_cook_session_burnt = 0
	_cook_anim_t = 0.0

	var pxz: Vector2 = cf["pos_xz"]
	_position_player_beside_campfire(pxz)
	player.set_cooking_stance(true, Vector3(pxz.x, _sample_ground_y(pxz.x, pxz.y) + 0.6, pxz.y), "cook")
	var rec := GameState.get_cooking_recipe(recipe_id)
	hud.set_cooking_dock(true, str(rec.get("name", "Dish")), str(cf["title"]), 0.0, _cook_remaining, _cook_session_ok, _cook_session_burnt, false)

func _stop_cooking(toast_msg: String = "") -> void:
	_cook_active = false
	_cook_fire_id = ""
	_cook_recipe_id = ""
	_cook_remaining = 0
	_cook_progress = 0.0
	if player != null and is_instance_valid(player) and player.is_cooking:
		player.set_cooking_stance(false)
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)

func _process_cooking(delta: float, t: float) -> void:
	var now_s := Time.get_ticks_msec() / 1000.0
	var expired_ids: Array[String] = []

	for fid in _campfires.keys():
		var cf: Dictionary = _campfires[fid]
		var flt: OmniLight3D = cf.get("light", null)
		if flt != null and is_instance_valid(flt):
			var base_e := 1.65 if GameState.time_of_day == "day" else 2.65
			flt.light_energy = base_e + sin(t * 7.8 + float(fid.hash() % 13)) * 0.25
		if bool(cf["is_permanent"]):
			if float(cf.get("stoked_until", 0.0)) > 0.0 and now_s >= float(cf["stoked_until"]):
				cf["stoked_until"] = 0.0
				cf["fuel_id"] = "birch_logs"
				cf["fuel_bonus"] = 0.0
				cf["speed_mult"] = 1.0
				if flt != null and is_instance_valid(flt):
					flt.light_color = Color(1.0, 0.62, 0.20)
		else:
			if now_s >= float(cf["expires_at"]):
				expired_ids.append(fid)

	for eid in expired_ids:
		var cf: Dictionary = _campfires[eid]
		if _cook_active and _cook_fire_id == eid:
			_stop_cooking()
			if hud != null and hud.has_method("show_overhead_note"):
				hud.show_overhead_note("Fire burned out", Color(1.0, 0.72, 0.42))
		if _stoke_active and _stoke_fire_id == eid:
			_stop_stoking()
			if hud != null and hud.has_method("show_overhead_note"):
				hud.show_overhead_note("Fire burned out", Color(1.0, 0.72, 0.42))
		if hud != null and hud.has_method("is_cooking_modal_open_for") and hud.is_cooking_modal_open_for(eid):
			hud.close_all_modals(true)
			hud.show_toast("Your campfire burned out!")
		var holder: Node3D = cf.get("holder", null)
		if holder != null and is_instance_valid(holder):
			holder.queue_free()
		var inter_ref: Dictionary = cf.get("interactable", {})
		player.interactables.erase(inter_ref)
		if pathfinder != null and pathfinder.has_method("unmark_dynamic_circle"):
			pathfinder.unmark_dynamic_circle(cf.get("pos_xz", Vector2.ZERO), 0.92)
		_campfires.erase(eid)

	if _stoke_active:
		if not _campfires.has(_stoke_fire_id) or not player.is_cooking:
			_stop_stoking()
			return
		var scf: Dictionary = _campfires[_stoke_fire_id]
		var sfuel: Dictionary = GameState.CAMPFIRE_FUEL_DB.get(_stoke_log_id, {})
		if sfuel.is_empty() or _stoke_remaining <= 0 or int(GameState.inventory.get(_stoke_log_id, 0)) <= 0:
			_stop_stoking()
			return
		var stoke_dur := maxf(0.95, float(sfuel.get("stoke_s", 1.75)))
		_stoke_progress += delta / stoke_dur
		if player.has_method("update_cooking_anim"):
			player.update_cooking_anim(_stoke_progress, "stoke")
		if _stoke_progress >= 1.0:
			_stoke_progress = 0.0
			if not _apply_single_stoke_log(_stoke_fire_id, _stoke_log_id):
				_stop_stoking()
				return
			_stoke_remaining -= 1
			_stoke_session_done += 1
			if hud != null and hud.has_method("refresh_open_idle_modal"):
				hud.refresh_open_idle_modal()
			if _stoke_remaining <= 0 or int(GameState.inventory.get(_stoke_log_id, 0)) <= 0:
				_stop_stoking()
				return
		var slog_nm := str(GameState.ITEMS_DB.get(_stoke_log_id, {}).get("name", "Logs"))
		hud.set_cooking_dock(true, slog_nm, str(scf["title"]), clampf(_stoke_progress, 0.0, 1.0), _stoke_remaining, _stoke_session_done, 0, true)
		return

	if not _cook_active:
		return
	if not _campfires.has(_cook_fire_id) or not player.is_cooking:
		_stop_cooking()
		return
	var cf: Dictionary = _campfires[_cook_fire_id]
	var rec := GameState.get_cooking_recipe(_cook_recipe_id)
	if rec.is_empty() or _cook_remaining <= 0 or GameState.get_max_cookable_count(_cook_recipe_id) <= 0:
		_stop_cooking()
		return

	_cook_anim_t += delta
	if player.has_method("update_cooking_anim"):
		player.update_cooking_anim(_cook_anim_t, "cook")
	var cook_dur := maxf(0.85, float(rec.get("cook_s", 1.85)) / maxf(1.0, float(cf.get("speed_mult", 1.0))))
	_cook_progress += delta / cook_dur
	if not _cook_sizzle_done and _cook_progress >= 0.35:
		_cook_sizzle_done = true
		AudioManager.cook_sizzle(_cook_session_ok + _cook_session_burnt)
		_spawn_cooking_burst_fx(cf["pos_xz"], Color(0.96, 0.94, 0.88), false)

	if _cook_progress >= 1.0:
		_cook_progress = 0.0
		_cook_sizzle_done = false
		var res := GameState.execute_cook_attempt(_cook_recipe_id, float(cf["station_bonus"]), float(cf["fuel_bonus"]) + GameState.get_kindling_cook_bonus())
		if not bool(res.get("ok", false)):
			_stop_cooking(str(res.get("reason", "")))
			return
		_cook_remaining -= 1
		if bool(res.get("burned", false)):
			_cook_session_burnt += 1
			AudioManager.cook_burn()
			_spawn_cooking_burst_fx(cf["pos_xz"], Color(0.24, 0.24, 0.26), true)
			if hud != null and hud.has_method("show_overhead_note"):
				hud.show_overhead_note("Scorched %s" % str(res["name"]), Color(1.0, 0.56, 0.36))
		else:
			_cook_session_ok += int(res.get("qty", 1))
			AudioManager.cook_success()
			_spawn_cooking_burst_fx(cf["pos_xz"], Color(1.0, 0.88, 0.42), false)
		if hud != null and hud.has_method("refresh_open_idle_modal"):
			hud.refresh_open_idle_modal()
		if _cook_remaining <= 0 or GameState.get_max_cookable_count(_cook_recipe_id) <= 0:
			_stop_cooking()
			return

	hud.set_cooking_dock(true, str(rec.get("name", "Dish")), str(cf["title"]), clampf(_cook_progress, 0.0, 1.0), _cook_remaining, _cook_session_ok, _cook_session_burnt)

var _cook_wisp_tex_cache: ImageTexture = null

func _get_soft_cooking_wisp_tex() -> ImageTexture:
	if _cook_wisp_tex_cache != null:
		return _cook_wisp_tex_cache
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var d := Vector2((float(x) + 0.5) / 16.0 - 1.0, (float(y) + 0.5) / 16.0 - 1.0).length()
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.1)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_cook_wisp_tex_cache = ImageTexture.create_from_image(img)
	return _cook_wisp_tex_cache

func _maybe_inject_lv99_mastery_cape(skill_id: String, lines_arr: Array[String], btns: Array[Dictionary]) -> void:
	if int(GameState.skills.get(skill_id, {}).get("level", 1)) < 99:
		return
	var def := GameState.get_skill_cape_def(skill_id)
	if def.is_empty():
		return
	if GameState.owns_skill_cape(skill_id):
		lines_arr.insert(0, str(def["owned_line"]) % GameState.player_name)
		return
	lines_arr.insert(0, str(def["offer_line"]))
	lines_arr.insert(0, str(def["shock_line"]) % GameState.player_name)
	var sid_cap := skill_id
	var cname := str(def["name"])
	var cprice := int(def.get("price", 50000))
	btns.insert(0, {
		"label": "★ Claim %s (%d G)" % [cname, cprice],
		"color": Color(0.62, 0.42, 0.08),
		"callback": func():
			var bres := GameState.buy_skill_cape(sid_cap)
			if bool(bres.get("ok", false)):
				AudioManager.level_up()
				hud.show_toast(str(bres["msg"]))
			else:
				AudioManager.blip()
				hud.show_toast(str(bres["msg"]))
	})

func _spawn_cooking_burst_fx(pos_xz: Vector2, tint_col: Color, is_smoke: bool) -> void:
	# Soft feathered steam/aroma wisps (never chunky unshaded yellow spheres!)
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var p := CPUParticles3D.new()
	p.position = Vector3(pos_xz.x, gy + 0.68, pos_xz.y + 0.10)
	p.amount = 7 if is_smoke else 6
	p.lifetime = 0.85
	p.one_shot = true
	p.explosiveness = 0.65
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 22.0
	p.initial_velocity_min = 0.42
	p.initial_velocity_max = 0.88
	p.gravity = Vector3(0.0, 0.18, 0.0)
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.25
	var ramp := Gradient.new()
	var base_a := 0.52 if is_smoke else 0.42
	ramp.set_color(0, Color(tint_col.r, tint_col.g, tint_col.b, 0.0))
	ramp.add_point(0.22, Color(tint_col.r, tint_col.g, tint_col.b, base_a))
	ramp.set_color(1, Color(tint_col.r, tint_col.g, tint_col.b, 0.0))
	p.color_ramp = ramp
	var qm := QuadMesh.new()
	qm.size = Vector2(0.32, 0.32) if is_smoke else Vector2(0.22, 0.22)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_soft_cooking_wisp_tex()
	mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	qm.material = mat
	p.mesh = qm
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.15).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)

# ==============================================================================
# NATURAL WOODLAND WILDLIFE (Wandering Rabbits & Deer on Routes — Hunting-Ready!)
func _is_sunmeadow_wooded_xz(pt: Vector2) -> bool:
	# Strictly defines the wooded outer groves of Sunmeadow Village so wild rabbits, rare deer,
	# and forest squirrels stay in the woods and NEVER wander or flee directly into town, market square,
	# cottage yards, or the central farm!
	if absf(pt.x) > 42.5 or pt.y < -37.5 or pt.y > 34.5:
		return false
	var in_north_woods := (pt.y <= -22.5 and absf(pt.x) >= 4.2)
	var in_south_woods := (pt.y >= 30.5)
	var in_west_woods := (pt.x <= -34.5 or (pt.x <= -25.0 and pt.y >= 16.5))
	var in_east_woods := (pt.x >= 34.5 or (pt.x >= 25.0 and pt.y >= 16.5))
	if not (in_north_woods or in_south_woods or in_west_woods or in_east_woods):
		return false
	# Keep a clean buffer away from every village building doorway & front yard!
	for d in GameState.BUILDING_DOORS:
		var dxz: Vector2 = d["door_xz"]
		if pt.distance_to(dxz) < 6.2:
			return false
	return true

func _init_sunmeadow_wooded_wildlife() -> void:
	# 1. Huntable Woodland Rabbits (4) & 1 Rare Woodland Deer strictly confined to Sunmeadow's outer woods!
	var sm_rabbits: Array[Vector2] = [
		Vector2(-28.0, -29.0), # NW birch grove
		Vector2(28.0, -29.0),  # NE birch grove
		Vector2(-30.0, 22.0),  # SW willow & riverside woods
		Vector2(31.5, 19.0),   # SE timberland fringe
	]
	var sm_rare_deer: Array[Vector2] = [
		Vector2(-18.0, -32.0), # Deep north/outer woodland glades (strictly rare!)
	]
	_init_route_woodland_fauna(sm_rabbits, sm_rare_deer, [], [], [], true)

	# Make deer noticeably rarer in Sunmeadow Village's woods than on wilderness routes:
	# Only ~28% chance a lone deer is already grazing in the outer woods upon entering town;
	# otherwise it arrives quietly after a long rare cooldown (85-145s) and respawns rarely (120-185s)!
	var rare_rng := RandomNumberGenerator.new()
	rare_rng.randomize()
	for f in _woodland_fauna:
		if str(f.get("species", "")) == "deer":
			f["village_rare_deer"] = true
			if rare_rng.randf() > 0.28:
				f["state"] = "hunted"
				f["respawn_t"] = rare_rng.randf_range(85.0, 145.0)
				var h_node: Node3D = f.get("node", null)
				if h_node != null and is_instance_valid(h_node):
					h_node.visible = false

	# 2. Lively Forest Squirrels (5) strictly on wooded perimeter trees in Sunmeadow Village!
	var sq_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-squirrel-sheet.png")
	if sq_tex != null and not _timber_trees.is_empty():
		var sq_parent: Node3D = _wildlife_root if (_wildlife_root != null and is_instance_valid(_wildlife_root)) else self
		var squirrel_trees: Array = []
		for t_val in _timber_trees.values():
			var txz_c: Vector2 = t_val.get("pos_xz", Vector2.ZERO)
			if not _is_sunmeadow_wooded_xz(txz_c):
				continue
			var far_enough := true
			for prev_st in squirrel_trees:
				if txz_c.distance_to(prev_st[0]) < 13.5:
					far_enough = false
					break
			if far_enough:
				squirrel_trees.append([txz_c, txz_c + Vector2(1.15, 0.65)])
				if squirrel_trees.size() >= 5:
					break
		for si in range(squirrel_trees.size()):
			var st_pair: Array = squirrel_trees[si]
			var tree_xz: Vector2 = st_pair[0]
			var forage_xz: Vector2 = st_pair[1]
			var fy := _sample_ground_y(forage_xz.x, forage_xz.y)
			var ssp := Sprite3D.new()
			ssp.name = "VillageWoodSquirrel_%d" % si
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
			sq_parent.add_child(ssp)
			_ambient_squirrels.append({
				"sprite": ssp,
				"tree_xz": tree_xz,
				"forage_xz": forage_xz,
				"state": "nibble",
				"timer": randf_range(0.5, 3.2),
				"climb_h": 0.0,
				"phase": float(si) * 2.1,
			})

# ==============================================================================
func _init_route_woodland_fauna(rabbit_homes: Array[Vector2], deer_homes: Array[Vector2], bear_homes: Array[Vector2] = [], wolf_homes: Array[Vector2] = [], boar_homes: Array[Vector2] = [], allow_sunmeadow_woods: bool = false) -> void:
	_woodland_fauna.clear()
	if _is_sunmeadow_village() and not allow_sunmeadow_woods:
		return
	var fauna_root := Node3D.new()
	fauna_root.name = "WoodlandFauna"
	add_child(fauna_root)

	_tex_rabbit_8dir = GameState.load_crisp_tex("res://assets/sprites/wildlife-rabbit-8dir-sheet.png")
	_tex_deer_8dir = GameState.load_crisp_tex("res://assets/sprites/wildlife-deer-8dir-sheet.png")
	_tex_doe_8dir = GameState.load_crisp_tex("res://assets/sprites/wildlife-doe-8dir-sheet.png")
	_tex_ghost_stag_8dir = GameState.load_crisp_tex("res://assets/sprites/wildlife-ghost-stag-8dir-sheet.png")
	_tex_bear_8dir = GameState.load_crisp_tex("res://assets/sprites/wildlife-bear-8dir-sheet.png")
	_tex_wolf_8dir = GameState.load_crisp_tex("res://assets/sprites/wildlife-wolf-8dir-sheet.png")
	_tex_boar_8dir = GameState.load_crisp_tex("res://assets/sprites/wildlife-boar-8dir-sheet.png")
	_tex_rabbit_idle = GameState.load_crisp_tex("res://assets/sprites/wildlife-rabbit-idle.png")
	_tex_rabbit_hop = GameState.load_crisp_tex("res://assets/sprites/wildlife-rabbit-hop-sheet.png")
	_tex_deer_stand = GameState.load_crisp_tex("res://assets/sprites/wildlife-deer-stand.png")
	_tex_deer_graze = GameState.load_crisp_tex("res://assets/sprites/wildlife-deer-graze.png")
	_tex_doe_graze = GameState.load_crisp_tex("res://assets/sprites/wildlife-doe-graze.png")
	_tex_ghost_stag_graze = GameState.load_crisp_tex("res://assets/sprites/wildlife-ghost-stag-graze.png")
	_tex_deer_walk = GameState.load_crisp_tex("res://assets/sprites/wildlife-deer-walk-sheet.png")

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	var rng := RandomNumberGenerator.new()
	rng.seed = 94107 + _get_zone_id().hash()

	# 1. Spawn Wild Cottontail Rabbits (8-directional skittish woodland warrens!)
	if _tex_rabbit_8dir != null or _tex_rabbit_idle != null:
		for ri in range(rabbit_homes.size()):
			var home: Vector2 = rabbit_homes[ri]
			var gy := _sample_ground_y(home.x, home.y)
			var holder := Node3D.new()
			holder.name = "WoodlandRabbit_%02d" % ri
			holder.position = Vector3(home.x, gy, home.y)
			fauna_root.add_child(holder)

			var sp := Sprite3D.new()
			sp.name = "Sprite"
			sp.texture = _tex_rabbit_8dir if _tex_rabbit_8dir != null else _tex_rabbit_idle
			sp.centered = false
			sp.pixel_size = 0.86 / 256.0
			sp.offset = Vector2(-128.0, 0.0)
			sp.position = Vector3(0.0, -0.02, 0.0)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.alpha_scissor_threshold = 0.38
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			sp.modulate = Color(1.0, 0.97, 0.92, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			holder.add_child(sp)

			if ao_tex != null:
				var ao := MeshInstance3D.new()
				var pm := PlaneMesh.new(); pm.size = Vector2(0.58, 0.34)
				ao.mesh = pm
				var smat := StandardMaterial3D.new()
				smat.albedo_texture = ao_tex
				smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				smat.cull_mode = BaseMaterial3D.CULL_DISABLED
				ao.material_override = smat
				ao.position = Vector3(0.0, 0.02, 0.0)
				ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(ao)

			var init_r_row: int = rng.randi_range(0, 4)
			var init_r_flip: bool = (rng.randf() < 0.5) if (init_r_row >= 1 and init_r_row <= 3) else false
			var r_entry := {
				"id": "%s_rabbit_%02d" % [_get_zone_id(), ri],
				"species": "rabbit",
				"node": holder,
				"sprite": sp,
				"home": home,
				"pos": home,
				"target": home,
				"path": [] as Array[Vector2],
				"roam_r": 8.5,
				"state": "idle",
				"timer": rng.randf_range(1.6, 5.0),
				"walk_phase": rng.randf_range(0.0, 4.0),
				"dir_row": init_r_row,
				"facing_left": init_r_flip,
				"flee_cd": 0.0,
				"base_h": 0.86,
			}
			_fauna_apply_pose(r_entry, "idle", 0)
			_woodland_fauna.append(r_entry)

	# 2. Spawn 3-Tier Woodland White-Tailed Deer Hierarchy (8-Dir Alert Grazers & Fast Bolters!):
	#    - Female Woodland Doe (Common ~65%, slender antlerless fawn coat, 2.02m)
	#    - Woodland Buck (Uncommon ~30%, classic antlered russet buck, 2.28m)
	#    - Ghost-White Crown Stag (Ultra-Rare ~5%, slightly taller alabaster coat + 10-pt royal antlers, 2.44m!)
	if _tex_deer_8dir != null or _tex_doe_8dir != null or _tex_deer_stand != null:
		var rarity_rng := RandomNumberGenerator.new()
		rarity_rng.randomize()
		var z_id := _get_zone_id()
		var spawned_ghost_stag := false
		for di in range(deer_homes.size()):
			var home: Vector2 = _pick_random_route_fauna_spot(deer_homes[di], Vector2(9999.0, 9999.0))
			var gy := _sample_ground_y(home.x, home.y)

			# Equal Doe & Buck rarity (~49% Doe, ~49% Buck), with Ultra-Rare Ghost-White Crown Stag (1.5%) STRICTLY on wilderness routes (never Sunmeadow Village!)
			var variant := "doe"
			var r_tier := rarity_rng.randf()
			if not _is_sunmeadow_village() and not spawned_ghost_stag and r_tier < 0.015:
				variant = "ghost_stag"
				spawned_ghost_stag = true
			elif r_tier < 0.50:
				variant = "buck"
			else:
				variant = "doe"

			var d_base_h := 2.02 if variant == "doe" else (2.44 if variant == "ghost_stag" else 2.28)
			var d_ao_sz := Vector2(1.28, 0.64) if variant == "doe" else (Vector2(1.62, 0.80) if variant == "ghost_stag" else Vector2(1.45, 0.72))
			var d_sheet: Texture2D = _tex_doe_8dir if (variant == "doe" and _tex_doe_8dir != null) else (_tex_ghost_stag_8dir if (variant == "ghost_stag" and _tex_ghost_stag_8dir != null) else _tex_deer_8dir)
			var d_graze: Texture2D = _tex_doe_graze if (variant == "doe" and _tex_doe_graze != null) else (_tex_ghost_stag_graze if (variant == "ghost_stag" and _tex_ghost_stag_graze != null) else _tex_deer_graze)

			var holder := Node3D.new()
			holder.name = "WoodlandDeer_%s_%02d" % [variant, di]
			holder.position = Vector3(home.x, gy, home.y)
			fauna_root.add_child(holder)

			var sp := Sprite3D.new()
			sp.name = "Sprite"
			sp.texture = d_sheet if d_sheet != null else _tex_deer_stand
			sp.centered = false
			sp.pixel_size = d_base_h / 384.0
			sp.offset = Vector2(-192.0, 0.0)
			sp.position = Vector3(0.0, -0.04, 0.0)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.alpha_scissor_threshold = 0.38
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			sp.modulate = Color(1.0, 0.99, 0.96, 1.0) if variant == "ghost_stag" else Color(1.0, 0.97, 0.92, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			holder.add_child(sp)

			if ao_tex != null:
				var ao := MeshInstance3D.new()
				var pm := PlaneMesh.new(); pm.size = d_ao_sz
				ao.mesh = pm
				var smat := StandardMaterial3D.new()
				smat.albedo_texture = ao_tex
				smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				smat.cull_mode = BaseMaterial3D.CULL_DISABLED
				ao.material_override = smat
				ao.position = Vector3(0.0, 0.025, 0.0)
				ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(ao)

			var init_d_row: int = rng.randi_range(0, 4)
			var init_d_flip: bool = (rng.randf() < 0.5) if (init_d_row >= 1 and init_d_row <= 3) else false
			var init_st := "graze" if (di % 2 == 1 and init_d_row == 2 and d_graze != null) else "stand"
			var entry := {
				"id": "%s_deer_%s_%02d" % [z_id, variant, di],
				"species": "deer",
				"variant": variant,
				"sheet_8dir": d_sheet,
				"tex_graze": d_graze,
				"node": holder,
				"sprite": sp,
				"home": home,
				"pos": home,
				"target": home,
				"path": [] as Array[Vector2],
				"roam_r": 14.0 if variant == "ghost_stag" else 12.0,
				"state": init_st,
				"timer": rng.randf_range(3.0, 7.0),
				"walk_phase": rng.randf_range(0.0, 4.0),
				"dir_row": init_d_row,
				"facing_left": init_d_flip,
				"flee_cd": 0.0,
				"base_h": d_base_h,
			}
			_fauna_apply_pose(entry, init_st, 1)
			_woodland_fauna.append(entry)

	# 3. Spawn Rare Wild Brown Bears (8-directional lumbering forest giants — rare in starter zones, more common deeper inland!)
	if _tex_bear_8dir != null:
		for bi in range(bear_homes.size()):
			var bhome: Vector2 = bear_homes[bi]
			var bgy := _sample_ground_y(bhome.x, bhome.y)
			var bholder := Node3D.new()
			bholder.name = "WoodlandBear_%02d" % bi
			bholder.position = Vector3(bhome.x, bgy, bhome.y)
			fauna_root.add_child(bholder)

			var bsp := Sprite3D.new()
			bsp.name = "Sprite"
			bsp.texture = _tex_bear_8dir
			bsp.centered = false
			bsp.pixel_size = 2.45 / 384.0
			bsp.offset = Vector2(-192.0, 0.0)
			bsp.position = Vector3(0.0, -0.05, 0.0)
			bsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			bsp.shaded = true
			bsp.double_sided = true
			bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			bsp.alpha_scissor_threshold = 0.38
			bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			bsp.modulate = Color(1.0, 0.97, 0.92, 1.0)
			bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			bholder.add_child(bsp)

			if ao_tex != null:
				var bao := MeshInstance3D.new()
				var bpm := PlaneMesh.new(); bpm.size = Vector2(1.90, 0.98)
				bao.mesh = bpm
				var bsmat := StandardMaterial3D.new()
				bsmat.albedo_texture = ao_tex
				bsmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bsmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				bsmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				bsmat.cull_mode = BaseMaterial3D.CULL_DISABLED
				bao.material_override = bsmat
				bao.position = Vector3(0.0, 0.025, 0.0)
				bao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bholder.add_child(bao)

			var b_entry := {
				"id": "%s_bear_%02d" % [_get_zone_id(), bi],
				"species": "bear",
				"node": bholder,
				"sprite": bsp,
				"home": bhome,
				"pos": bhome,
				"target": bhome,
				"path": [] as Array[Vector2],
				"roam_r": 11.5,
				"state": "stand",
				"timer": rng.randf_range(2.2, 5.0),
				"walk_phase": 0.0,
				"dir_row": 1,
				"facing_left": false,
				"flee_cd": 0.0,
				"base_h": 2.45,
			}
			_fauna_apply_pose(b_entry, "stand", 0)
			_woodland_fauna.append(b_entry)

	# 4. Spawn Rare Wild Gray Wolves (8-directional swift timber wolves — rare in starter zones, more common deeper inland!)
	if _tex_wolf_8dir != null:
		for wi in range(wolf_homes.size()):
			var whome: Vector2 = wolf_homes[wi]
			var wgy := _sample_ground_y(whome.x, whome.y)
			var wholder := Node3D.new()
			wholder.name = "WoodlandWolf_%02d" % wi
			wholder.position = Vector3(whome.x, wgy, whome.y)
			fauna_root.add_child(wholder)

			var wsp := Sprite3D.new()
			wsp.name = "Sprite"
			wsp.texture = _tex_wolf_8dir
			wsp.centered = false
			wsp.pixel_size = 1.88 / 384.0
			wsp.offset = Vector2(-192.0, 0.0)
			wsp.position = Vector3(0.0, -0.04, 0.0)
			wsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			wsp.shaded = true
			wsp.double_sided = true
			wsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			wsp.alpha_scissor_threshold = 0.38
			wsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			wsp.modulate = Color(1.0, 0.97, 0.92, 1.0)
			wsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			wholder.add_child(wsp)

			if ao_tex != null:
				var wao := MeshInstance3D.new()
				var wpm := PlaneMesh.new(); wpm.size = Vector2(1.30, 0.64)
				wao.mesh = wpm
				var wsmat := StandardMaterial3D.new()
				wsmat.albedo_texture = ao_tex
				wsmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				wsmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				wsmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				wsmat.cull_mode = BaseMaterial3D.CULL_DISABLED
				wao.material_override = wsmat
				wao.position = Vector3(0.0, 0.025, 0.0)
				wao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				wholder.add_child(wao)

			var w_entry := {
				"id": "%s_wolf_%02d" % [_get_zone_id(), wi],
				"species": "wolf",
				"node": wholder,
				"sprite": wsp,
				"home": whome,
				"pos": whome,
				"target": whome,
				"path": [] as Array[Vector2],
				"roam_r": 13.5,
				"state": "stand",
				"timer": rng.randf_range(1.8, 4.2),
				"walk_phase": 0.0,
				"dir_row": 1,
				"facing_left": false,
				"flee_cd": 0.0,
				"base_h": 1.88,
				"nocturnal": true,
			}
			_fauna_apply_pose(w_entry, "stand", 0)
			_woodland_fauna.append(w_entry)

	# 5. Nocturnal Wild Boars (Emerge under night skies across the woodland routes!)
	if _tex_boar_8dir != null and not boar_homes.is_empty():
		for bi in range(boar_homes.size()):
			var bhome: Vector2 = boar_homes[bi]
			var bgy := _sample_ground_y(bhome.x, bhome.y)
			var bholder := Node3D.new()
			bholder.name = "WoodlandBoar_%02d" % bi
			bholder.position = Vector3(bhome.x, bgy, bhome.y)
			fauna_root.add_child(bholder)

			var bsp := Sprite3D.new()
			bsp.name = "Sprite"
			bsp.texture = _tex_boar_8dir
			bsp.centered = false
			bsp.pixel_size = 1.56 / 384.0
			bsp.offset = Vector2(-192.0, 0.0)
			bsp.position = Vector3(0.0, -0.04, 0.0)
			bsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			bsp.shaded = true
			bsp.double_sided = true
			bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			bsp.alpha_scissor_threshold = 0.38
			bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			bsp.modulate = Color(1.0, 0.96, 0.90, 1.0)
			bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			bholder.add_child(bsp)

			if ao_tex != null:
				var bao := MeshInstance3D.new()
				var bpm := PlaneMesh.new(); bpm.size = Vector2(1.18, 0.60)
				bao.mesh = bpm
				var bsmat := StandardMaterial3D.new()
				bsmat.albedo_texture = ao_tex
				bsmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				bsmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				bsmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				bsmat.cull_mode = BaseMaterial3D.CULL_DISABLED
				bao.material_override = bsmat
				bao.position = Vector3(0.0, 0.025, 0.0)
				bao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				bholder.add_child(bao)

			var boar_entry := {
				"id": "%s_boar_%02d" % [_get_zone_id(), bi],
				"species": "boar",
				"node": bholder,
				"sprite": bsp,
				"home": bhome,
				"pos": bhome,
				"target": bhome,
				"path": [] as Array[Vector2],
				"roam_r": 12.0,
				"state": "stand",
				"timer": rng.randf_range(1.8, 4.4),
				"walk_phase": 0.0,
				"dir_row": 2,
				"facing_left": false,
				"flee_cd": 0.0,
				"base_h": 1.56,
				"nocturnal": true,
			}
			_fauna_apply_pose(boar_entry, "stand", 0)
			_woodland_fauna.append(boar_entry)

func _fauna_dir8_from_vec(v: Vector2) -> Dictionary:
	# Maps XZ heading (x = +East/-West, y = +South/-North) to our 4x5 8-dir wildlife sheets:
	# Row 0 = S, Row 1 = SE (flip->SW), Row 2 = E (flip->W), Row 3 = NE (flip->NW), Row 4 = N
	if v.length_squared() < 0.0001:
		return {"row": 2, "flip": false}
	var oct: int = posmod(int(round(atan2(v.y, v.x) / (PI * 0.25))), 8)
	match oct:
		0: return {"row": 2, "flip": false} # East
		1: return {"row": 1, "flip": false} # Southeast
		2: return {"row": 0, "flip": false} # South
		3: return {"row": 1, "flip": true}  # Southwest
		4: return {"row": 2, "flip": true}  # West
		5: return {"row": 3, "flip": true}  # Northwest
		6: return {"row": 4, "flip": false} # North
		7: return {"row": 3, "flip": false} # Northeast
		_: return {"row": 2, "flip": false}

func _fauna_apply_pose(f: Dictionary, pose: String, frame_idx: int) -> void:
	var sp: Sprite3D = f["sprite"]
	if sp == null or not is_instance_valid(sp):
		return
	var sp_id: String = str(f["species"])
	var is_rabbit: bool = (sp_id == "rabbit")
	var cell: float = 256.0 if is_rabbit else 384.0
	var base_h: float = float(f["base_h"])
	var dir_row: int = clampi(int(f.get("dir_row", 2)), 0, 4)
	sp.flip_h = bool(f["facing_left"])

	if sp_id == "bear" or sp_id == "wolf" or sp_id == "boar":
		var sheet: Texture2D = _tex_bear_8dir if sp_id == "bear" else (_tex_wolf_8dir if sp_id == "wolf" else _tex_boar_8dir)
		if sheet != null:
			if sp.texture != sheet:
				sp.texture = sheet
			sp.region_enabled = true
			var col: int = (frame_idx % 4) if (pose == "walk" or pose == "flee") else 0
			sp.region_rect = Rect2(float(col) * cell, float(dir_row) * cell, cell, cell)
			sp.pixel_size = base_h / cell
			sp.offset = Vector2(-cell * 0.5, 0.0)
			var lift := (0.04 if sp_id == "bear" else (0.09 if sp_id == "wolf" else 0.06)) if (pose == "flee" and (col == 1 or col == 2)) else 0.0
			sp.position.y = (-0.05 if sp_id == "bear" else -0.04) + lift
		return

	if is_rabbit:
		if _tex_rabbit_8dir != null:
			if sp.texture != _tex_rabbit_8dir:
				sp.texture = _tex_rabbit_8dir
			sp.region_enabled = true
			var col: int = (frame_idx % 4) if (pose == "hop" or pose == "flee") else 0
			sp.region_rect = Rect2(float(col) * cell, float(dir_row) * cell, cell, cell)
			sp.pixel_size = base_h / cell
			sp.offset = Vector2(-cell * 0.5, 0.0)
			# Springy vertical arc during mid-hop frames (col 1 & 2) so scurrying looks lively & organic!
			var hop_lift := (0.11 if pose == "flee" else 0.05) if (pose in ["hop", "flee"] and (col == 1 or col == 2)) else 0.0
			sp.position.y = -0.02 + hop_lift
		elif (pose == "hop" or pose == "flee") and _tex_rabbit_hop != null:
			if sp.texture != _tex_rabbit_hop:
				sp.texture = _tex_rabbit_hop
			sp.region_enabled = true
			sp.region_rect = Rect2(float(frame_idx % 4) * cell, 0.0, cell, cell)
			sp.pixel_size = base_h / cell
			sp.offset = Vector2(-cell * 0.5, 0.0)
		else:
			if sp.texture != _tex_rabbit_idle and _tex_rabbit_idle != null:
				sp.texture = _tex_rabbit_idle
			sp.region_enabled = false
			sp.pixel_size = base_h / cell
			sp.offset = Vector2(-cell * 0.5, 0.0)
	else:
		# Deer (Female Doe, Woodland Buck, or Ultra-Rare Ghost-White Crown Stag):
		# Use per-variant dedicated grazing pose when resting horizontally, otherwise full 8-direction sheet for ALL angles!
		var d_graze_tex: Texture2D = f.get("tex_graze", _tex_deer_graze)
		var d_sheet_tex: Texture2D = f.get("sheet_8dir", _tex_deer_8dir)
		if pose == "graze" and dir_row == 2 and d_graze_tex != null:
			if sp.texture != d_graze_tex:
				sp.texture = d_graze_tex
			sp.region_enabled = false
			sp.pixel_size = base_h / cell
			sp.offset = Vector2(-cell * 0.5, 0.0)
			sp.position.y = -0.04
		elif d_sheet_tex != null:
			if sp.texture != d_sheet_tex:
				sp.texture = d_sheet_tex
			sp.region_enabled = true
			var col: int = (frame_idx % 4) if (pose == "walk" or pose == "flee") else 1
			sp.region_rect = Rect2(float(col) * cell, float(dir_row) * cell, cell, cell)
			sp.pixel_size = base_h / cell
			sp.offset = Vector2(-cell * 0.5, 0.0)
			var bound_lift := 0.10 if (pose == "flee" and (col == 1 or col == 2)) else 0.0
			sp.position.y = -0.04 + bound_lift
		elif (pose == "walk" or pose == "flee") and _tex_deer_walk != null:
			if sp.texture != _tex_deer_walk:
				sp.texture = _tex_deer_walk
			sp.region_enabled = true
			sp.region_rect = Rect2(float(frame_idx % 4) * cell, 0.0, cell, cell)
			sp.pixel_size = base_h / cell
			sp.offset = Vector2(-cell * 0.5, 0.0)
		else:
			if sp.texture != _tex_deer_stand and _tex_deer_stand != null:
				sp.texture = _tex_deer_stand
			sp.region_enabled = false
			sp.pixel_size = base_h / cell
			sp.offset = Vector2(-cell * 0.5, 0.0)

func _pick_safe_fauna_target(origin: Vector2, home: Vector2, roam_r: float, flee_from: Vector2 = Vector2(9999.0, 9999.0)) -> Vector2:
	var best := origin
	var best_score := -1e9
	var is_fleeing := flee_from.x < 9000.0
	var away_dir := (origin - flee_from).normalized() if (is_fleeing and origin.distance_to(flee_from) > 0.1) else Vector2(1.0, 0.0)
	var base_ang := atan2(away_dir.y, away_dir.x)
	var tries := 26 if is_fleeing else 16
	for t_i in range(tries):
		var ang: float
		var dist: float
		if is_fleeing:
			# Fan cleanly across a wide escape cone away from the player (falling back to 360 if cornered by cliffs/water!)
			var spread := 1.15 if t_i < 16 else PI
			ang = base_ang + randf_range(-spread, spread)
			dist = randf_range(roam_r * 0.72, roam_r)
		else:
			ang = randf_range(0.0, TAU)
			dist = randf_range(3.5, roam_r)
		var cand := (origin if is_fleeing else home) + Vector2(cos(ang) * dist, sin(ang) * dist)
		cand.x = clampf(cand.x, -41.5 if _is_sunmeadow_village() else -38.5, 41.5 if _is_sunmeadow_village() else 38.5)
		cand.y = clampf(cand.y, -36.5 if _is_sunmeadow_village() else -38.5, 34.0 if _is_sunmeadow_village() else 38.5)
		if _is_sunmeadow_village() and not _is_sunmeadow_wooded_xz(cand):
			continue
		if pathfinder != null and pathfinder.has_method("is_walkable_xz"):
			if not pathfinder.is_walkable_xz(cand.x, cand.y):
				continue
			# Also verify midpoint isn't across a pond/river/cliff (or Sunmeadow town core!) so wildlife stays strictly in the woods!
			var mid := origin.lerp(cand, 0.5)
			if _is_sunmeadow_village() and not _is_sunmeadow_wooded_xz(mid):
				continue
			if pathfinder.has_method("is_water_xz") and pathfinder.is_water_xz(mid.x, mid.y):
				continue
		var score := 0.0
		if is_fleeing:
			var d_from_p := cand.distance_to(flee_from)
			var d_travel := origin.distance_to(cand)
			score = d_from_p * 2.8 + d_travel * 1.1 - cand.distance_to(home) * 0.08
		else:
			score = -cand.distance_to(home) * 0.30 + origin.distance_to(cand) * 0.25
		if score > best_score:
			best_score = score
			best = cand
	return best

func _fauna_set_path(f: Dictionary, goal_xz: Vector2, avoid_xz: Vector2 = Vector2(9999.0, 9999.0)) -> void:
	var pos: Vector2 = f["pos"]
	var pts: Array[Vector2] = []
	if pathfinder != null and pathfinder.has_method("find_path"):
		var raw: Array[Vector3]
		if avoid_xz.x < 9000.0 and pathfinder.has_method("find_path_avoiding"):
			raw = pathfinder.find_path_avoiding(Vector3(pos.x, 0.0, pos.y), Vector3(goal_xz.x, 0.0, goal_xz.y), avoid_xz, 2.0)
		else:
			raw = pathfinder.find_path(Vector3(pos.x, 0.0, pos.y), Vector3(goal_xz.x, 0.0, goal_xz.y))
		for wp3 in raw:
			var wp2 := Vector2(wp3.x, wp3.z)
			if pts.is_empty() and wp2.distance_to(pos) < 0.35:
				continue
			if _is_sunmeadow_village() and not _is_sunmeadow_wooded_xz(wp2):
				break
			pts.append(wp2)
	if pts.is_empty():
		if not _is_sunmeadow_village() or _is_sunmeadow_wooded_xz(goal_xz):
			pts.append(goal_xz)
		else:
			pts.append(pos)
	f["path"] = pts
	f["target"] = pts[0]

func _collect_npc_xz() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for ag in _npc_agents:
		var n = ag.get("node", null)
		if n != null and is_instance_valid(n) and (n as Node3D).visible:
			var gp := (n as Node3D).global_position
			pts.append(Vector2(gp.x, gp.z))
	# Also include any stationary route/camp NPCs registered on player.interactables!
	if player != null and is_instance_valid(player):
		for it in player.interactables:
			if str(it.get("kind", "")) == "npc" and it.has("pos_xz"):
				var nxz: Vector2 = it["pos_xz"]
				var dup := false
				for ep in pts:
					if ep.distance_squared_to(nxz) < 0.25:
						dup = true
						break
				if not dup:
					pts.append(nxz)
	return pts

func _nearest_npc_dist(xz: Vector2) -> float:
	var best := 9999.0
	for pt in _collect_npc_xz():
		best = minf(best, xz.distance_to(pt))
	return best

func _update_woodland_fauna(delta: float, _t: float) -> void:
	if _woodland_fauna.is_empty():
		return
	var p_xz := Vector2(9999.0, 9999.0)
	var p_sneaking := false
	var p_sprinting := false
	if player != null and is_instance_valid(player):
		p_xz = Vector2(player.global_position.x, player.global_position.z)
		p_sneaking = bool(player.get("is_sneaking"))
		p_sprinting = bool(player.get("is_sprinting_now"))

	var is_night_now: bool = (GameState.time_of_day == "night")
	var npc_pts: Array[Vector2] = _collect_npc_xz()
	# Collect active predator positions (Bears, active Nocturnal Wolves & Boars) so Deer & Rabbits naturally bolt away!
	var predator_positions: Array[Dictionary] = []
	for pf in _woodland_fauna:
		if str(pf.get("state", "")) in ["hunted", "dying"]:
			continue
		var psp := str(pf.get("species", ""))
		if bool(pf.get("nocturnal", false)) and not is_night_now:
			continue
		if psp in ["bear", "wolf", "boar"]:
			predator_positions.append({"pos": pf["pos"], "r": 9.8 if psp in ["bear", "wolf"] else 6.4})

	for f in _woodland_fauna:
		var holder: Node3D = f["node"]
		if holder == null or not is_instance_valid(holder):
			continue
		# Nocturnal species (Wild Boars & Gray Wolves) only come out at NIGHT!
		if bool(f.get("nocturnal", false)) and not is_night_now:
			holder.visible = false
			if f.has("interactable"):
				var inter_hid: Dictionary = f["interactable"]
				inter_hid["pos_xz"] = Vector2(9999.0, 9999.0)
				inter_hid["walk_xz"] = Vector2(9999.0, 9999.0)
			continue
		# While an animal is playing its post-impact fall-over & fade animation, keep it visible & non-clickable!
		if str(f.get("state", "")) == "dying":
			if f.has("interactable"):
				var inter_d: Dictionary = f["interactable"]
				inter_d["pos_xz"] = Vector2(9999.0, 9999.0)
				inter_d["walk_xz"] = Vector2(9999.0, 9999.0)
			continue
		# Handle hunted wildlife respawn cooldown cleanly — ALWAYS respawn at a FRESH random spot across the route!
		if str(f.get("state", "")) == "hunted":
			var rt := float(f.get("respawn_t", 0.0)) - delta
			f["respawn_t"] = rt
			holder.visible = false
			if f.has("interactable"):
				var inter_h: Dictionary = f["interactable"]
				inter_h["pos_xz"] = Vector2(9999.0, 9999.0)
				inter_h["walk_xz"] = Vector2(9999.0, 9999.0)
			if rt <= 0.0:
				# For deer, re-roll variant on respawn (at most 1 Ghost-White Crown Stag alive in a zone — NEVER back-to-back!)
				if str(f.get("species", "")) == "deer":
					var any_ghost := false
					for other_f in _woodland_fauna:
						if other_f != f and str(other_f.get("variant", "")) == "ghost_stag" and not (str(other_f.get("state", "")) in ["hunted", "dying"]):
							any_ghost = true
							break
					var was_ghost := (str(f.get("variant", "")) == "ghost_stag")
					var roll_v := randf()
					var new_var := "doe"
					if not _is_sunmeadow_village() and not any_ghost and not was_ghost and roll_v < 0.015:
						new_var = "ghost_stag"
					elif roll_v < 0.50:
						new_var = "buck"
					if new_var != str(f.get("variant", "")):
						f["variant"] = new_var
						var n_h := 2.02 if new_var == "doe" else (2.44 if new_var == "ghost_stag" else 2.28)
						var n_sh: Texture2D = _tex_doe_8dir if (new_var == "doe" and _tex_doe_8dir != null) else (_tex_ghost_stag_8dir if (new_var == "ghost_stag" and _tex_ghost_stag_8dir != null) else _tex_deer_8dir)
						var n_gr: Texture2D = _tex_doe_graze if (new_var == "doe" and _tex_doe_graze != null) else (_tex_ghost_stag_graze if (new_var == "ghost_stag" and _tex_ghost_stag_graze != null) else _tex_deer_graze)
						f["sheet_8dir"] = n_sh
						f["tex_graze"] = n_gr
						f["base_h"] = n_h
						var sp_r: Sprite3D = f.get("sprite", null)
						if sp_r != null and is_instance_valid(sp_r):
							sp_r.pixel_size = n_h / 384.0
							sp_r.modulate = Color(1.0, 0.99, 0.96, 1.0) if new_var == "ghost_stag" else Color(1.0, 0.97, 0.92, 1.0)
						if f.has("interactable"):
							var pm_n: Dictionary = GameState.HUNTING_PREY_DB.get(_get_fauna_prey_id(f), {})
							f["interactable"]["label"] = "Hunt %s (Bow)" % str(pm_n.get("name", "Woodland Deer"))
						_fauna_apply_pose(f, "stand", 0)
				var pkey_r := _get_fauna_prey_id(f)
				var max_h_r := int(GameState.HUNTING_PREY_DB.get(pkey_r, {}).get("hp", 20))
				f["hunt_hp"] = max_h_r
				f["max_hp"] = max_h_r
				f["track_dist"] = 0.0
				f["state"] = "idle" if str(f["species"]) == "rabbit" else "stand"
				var fresh_xz := _pick_random_route_fauna_spot(f["home"], p_xz)
				f["home"] = fresh_xz
				f["pos"] = fresh_xz
				holder.position = Vector3(fresh_xz.x, _sample_ground_y(fresh_xz.x, fresh_xz.y), fresh_xz.y)
				holder.visible = true
				_update_fauna_hp_bar(f)
			continue
		holder.visible = true
		# Lazy-register each live animal as a clickable wild_prey target & keep its live XZ synced!
		if not f.has("interactable") and player != null and is_instance_valid(player):
			var pkey_i := _get_fauna_prey_id(f)
			var pmeta_i: Dictionary = GameState.HUNTING_PREY_DB.get(pkey_i, {})
			var max_h_i := int(pmeta_i.get("hp", 20))
			f["hunt_hp"] = max_h_i
			f["max_hp"] = max_h_i
			f["track_dist"] = 0.0
			var inter_f := {
				"kind": "wild_prey",
				"id": str(f["id"]),
				"species": str(f["species"]),
				"label": "Hunt %s (Bow)" % str(pmeta_i.get("name", "Wild Game")),
				"pos_xz": f["pos"],
				"pos_y": holder.position.y,
				"walk_xz": f["pos"],
				"ring_xz": f["pos"],
				"click_radius": 1.35 if str(f["species"]) == "rabbit" else 1.85,
				"interact_range": 14.5,
			}
			f["interactable"] = inter_f
			player.interactables.append(inter_f)
		elif f.has("interactable"):
			var inter_u: Dictionary = f["interactable"]
			inter_u["pos_xz"] = f["pos"]
			inter_u["pos_y"] = holder.position.y
			inter_u["walk_xz"] = f["pos"]
			inter_u["ring_xz"] = f["pos"]
		var sp_id: String = str(f["species"])
		var is_rabbit: bool = (sp_id == "rabbit")
		var is_bear: bool = (sp_id == "bear")
		var is_wolf: bool = (sp_id == "wolf")
		var is_boar: bool = (sp_id == "boar")
		var pos: Vector2 = f["pos"]
		var home: Vector2 = f["home"]
		var st: String = str(f["state"])
		var flee_cd: float = maxf(0.0, float(f["flee_cd"]) - delta)
		f["flee_cd"] = flee_cd

		# True hunting-ready skittishness across all wild species & deer tiers!
		var d_var: String = str(f.get("variant", "buck"))
		var spook_r: float
		if is_rabbit:
			spook_r = 2.6 if p_sneaking else (7.0 if p_sprinting else 4.9)
		elif is_bear:
			spook_r = 3.2 if p_sneaking else (8.4 if p_sprinting else 5.8)
		elif is_wolf:
			spook_r = 3.8 if p_sneaking else (9.6 if p_sprinting else 6.8)
		elif is_boar:
			spook_r = 3.4 if p_sneaking else (8.6 if p_sprinting else 6.0)
		elif d_var == "ghost_stag":
			# Ultra-Rare Ghost-White Crown Stag has the sharpest woodland senses — you really have to sneak up!
			spook_r = 4.2 if p_sneaking else (10.6 if p_sprinting else 7.6)
		elif d_var == "doe":
			spook_r = 3.3 if p_sneaking else (8.6 if p_sprinting else 6.1)
		else:
			spook_r = 3.6 if p_sneaking else (9.2 if p_sprinting else 6.5)

		# Natural Ecosystem AI: Deer & Rabbits immediately bolt away from nearby Bears, Wolves, or Boars!
		var threat_xz := p_xz
		var triggered_predator := false
		if (sp_id == "deer" or is_rabbit) and not predator_positions.is_empty():
			for pd in predator_positions:
				var ppos: Vector2 = pd["pos"]
				var pr: float = float(pd["r"])
				if pos.distance_to(ppos) < pr and (st != "flee" or (flee_cd <= 0.0 and pos.distance_to(ppos) < pr * 0.72)):
					threat_xz = ppos
					triggered_predator = true
					break

		var dist_to_p := pos.distance_to(p_xz)
		# Villagers & NPCs spook wildlife exactly like the player does (walking-pace radius)!
		if not triggered_predator and not npc_pts.is_empty():
			var npc_r: float = 4.9 if is_rabbit else (5.8 if is_bear else (6.8 if is_wolf else (6.0 if is_boar else (7.6 if d_var == "ghost_stag" else (6.1 if d_var == "doe" else 6.5)))))
			for nxz in npc_pts:
				var dn := pos.distance_to(nxz)
				if dn < npc_r and dn < dist_to_p and (st != "flee" or (flee_cd <= 0.0 and dn < npc_r * 0.72)):
					threat_xz = nxz
					triggered_predator = true
					break
		var is_charging_pred: bool = (st == "charge")
		if not is_charging_pred and (triggered_predator or (dist_to_p < spook_r and (st != "flee" or (flee_cd <= 0.0 and dist_to_p < spook_r * 0.72)))):
			var escape_dist := 18.0 if is_rabbit else (22.0 if (is_bear or is_boar) else (28.0 if is_wolf else (30.0 if d_var == "ghost_stag" else 26.0)))
			var esc_tgt := _pick_safe_fauna_target(pos, home, escape_dist, threat_xz)
			f["state"] = "flee"
			_fauna_set_path(f, esc_tgt, threat_xz)
			f["home"] = esc_tgt # Settle in the new woodland clearing far away so you must stalk back up!
			f["timer"] = 4.0 if is_rabbit else (5.2 if d_var == "ghost_stag" else 4.8)
			f["flee_cd"] = 0.85
			st = "flee"

		if st == "charge":
			# Aggressive wounded predator (Boar, Wolf, Bear) charging directly at the hunter!
			var c_timer := float(f.get("charge_timer", 0.0)) - delta
			f["charge_timer"] = c_timer
			var atk_cd := maxf(0.0, float(f.get("attack_cd", 0.0)) - delta)
			f["attack_cd"] = atk_cd
			if _hunter_knockout_active or player == null or not is_instance_valid(player) or c_timer <= 0.0 or dist_to_p > 22.5:
				# Hunter outran/kited the charge — predator breaks off into the woods!
				var esc_c := _pick_safe_fauna_target(pos, home, 22.0, p_xz)
				f["state"] = "flee"
				_fauna_set_path(f, esc_c, p_xz)
				f["home"] = esc_c
				f["timer"] = 4.2
				_update_fauna_hp_bar(f)
			else:
				var to_p := p_xz - pos
				var d_p := to_p.length()
				var dir_p := to_p / maxf(0.001, d_p)
				var c_spd := 6.5 if is_bear else (6.9 if is_boar else 7.7)
				if atk_cd > 1.15:
					# Brief recoil pause right after landing a hit so hunter has room to kite
					c_spd *= 0.25
				var step_c := minf(maxf(0.0, d_p - 1.15), c_spd * delta)
				pos += dir_p * step_c
				f["pos"] = pos
				var d8c := _fauna_dir8_from_vec(dir_p)
				f["dir_row"] = int(d8c["row"])
				f["facing_left"] = bool(d8c["flip"])
				var wph_c := float(f["walk_phase"]) + delta * (11.5 if is_bear else 13.5)
				f["walk_phase"] = wph_c
				_fauna_apply_pose(f, "flee", int(wph_c) % 4)
				# Leave clean ground hoof/paw tracking prints while charging
				var td_c := float(f.get("track_dist", 0.0)) + step_c
				if td_c >= 1.75:
					td_c = 0.0
					_spawn_hunting_track_print(pos, dir_p, sp_id)
				f["track_dist"] = td_c
				if d_p <= 1.72 and atk_cd <= 0.0 and _hunter_invuln_t <= 0.0:
					_on_predator_strike_player(f)
		elif st == "hop" or st == "walk" or st == "flee":
			var wpath: Array = f.get("path", [])
			while not wpath.is_empty() and pos.distance_to(wpath[0]) < 0.35:
				wpath.remove_at(0)
			var spd: float
			if is_rabbit:
				spd = 7.2 if st == "flee" else 2.40
			elif is_bear:
				spd = 6.4 if st == "flee" else 1.38
			elif is_boar:
				spd = 7.6 if st == "flee" else 1.72
			elif is_wolf:
				spd = 9.2 if st == "flee" else 1.92
			elif d_var == "ghost_stag":
				spd = 9.2 if st == "flee" else 1.68
			else:
				spd = 8.5 if st == "flee" else 1.55
			if wpath.is_empty() or float(f["timer"]) <= 0.0:
				if st == "flee":
					var next_st := "idle" if is_rabbit else "stand"
					f["state"] = next_st
					f["timer"] = randf_range(2.2, 4.2) if is_rabbit else randf_range(2.8, 5.2)
					_fauna_apply_pose(f, next_st, 0 if (is_rabbit or is_bear or is_wolf or is_boar) else 1)
				else:
					var next_st := "idle" if is_rabbit else ("graze" if ((not is_bear and not is_wolf and not is_boar) and int(f.get("dir_row", 2)) == 2 and randf() < 0.55) else "stand")
					f["state"] = next_st
					f["timer"] = randf_range(2.4, 5.8) if is_rabbit else randf_range(3.8, 8.2)
					_fauna_apply_pose(f, next_st, 0 if (is_rabbit or is_bear or is_wolf or is_boar) else 1)
			else:
				var tgt: Vector2 = wpath[0]
				var to_t := tgt - pos
				var dist := to_t.length()
				var dir := to_t / maxf(0.001, dist)
				var step := minf(dist, spd * delta)
				var next_pos := pos + dir * step
				if _is_sunmeadow_village() and not _is_sunmeadow_wooded_xz(next_pos):
					wpath.clear()
					f["timer"] = 0.0
				else:
					pos = next_pos
					f["pos"] = pos
				var d8 := _fauna_dir8_from_vec(dir)
				f["dir_row"] = int(d8["row"])
				f["facing_left"] = bool(d8["flip"])
				var anim_fps: float
				if is_rabbit:
					anim_fps = 13.5 if st == "flee" else 8.0
				elif is_bear:
					anim_fps = 10.5 if st == "flee" else 5.2
				elif is_wolf:
					anim_fps = 13.2 if st == "flee" else 7.2
				else:
					anim_fps = 12.0 if st == "flee" else 5.8
				var wph := float(f["walk_phase"]) + delta * anim_fps
				f["walk_phase"] = wph
				f["timer"] = float(f["timer"]) - delta
				_fauna_apply_pose(f, st, int(wph) % 4)
				# Leave clean dark-earth hoof/paw tracking prints behind wounded wildlife as they flee!
				if int(f.get("hunt_hp", 999)) < int(f.get("max_hp", 999)):
					var td := float(f.get("track_dist", 0.0)) + step
					if td >= 1.75:
						td = 0.0
						_spawn_hunting_track_print(pos, dir, sp_id)
					f["track_dist"] = td
		else:
			f["timer"] = float(f["timer"]) - delta
			if float(f["timer"]) <= 0.0:
				var roll := randf()
				if is_rabbit:
					if roll < 0.68:
						f["state"] = "hop"
						var rtgt := _pick_safe_fauna_target(pos, home, float(f["roam_r"]))
						_fauna_set_path(f, rtgt)
						f["timer"] = 4.8
					else:
						var nr := randi_range(0, 4)
						f["dir_row"] = nr
						f["facing_left"] = (randf() < 0.5) if (nr >= 1 and nr <= 3) else false
						f["timer"] = randf_range(2.0, 4.5)
						_fauna_apply_pose(f, "idle", 0)
				elif is_bear or is_wolf or is_boar:
					if roll < 0.62:
						f["state"] = "walk"
						var btgt := _pick_safe_fauna_target(pos, home, float(f["roam_r"]))
						_fauna_set_path(f, btgt)
						f["timer"] = 7.4 if is_bear else 6.2
					else:
						var nr := randi_range(0, 4)
						f["dir_row"] = nr
						f["facing_left"] = (randf() < 0.5) if (nr >= 1 and nr <= 3) else false
						f["timer"] = randf_range(2.8, 6.2)
						_fauna_apply_pose(f, "stand", 0)
				else:
					if roll < 0.45:
						f["state"] = "walk"
						var dtgt := _pick_safe_fauna_target(pos, home, float(f["roam_r"]))
						_fauna_set_path(f, dtgt)
						f["timer"] = 7.0
					elif roll < 0.76 and _tex_deer_graze != null:
						f["state"] = "graze"
						f["dir_row"] = 2
						f["facing_left"] = (randf() < 0.5)
						f["timer"] = randf_range(4.5, 8.8)
						_fauna_apply_pose(f, "graze", 1)
					else:
						f["state"] = "stand"
						var nr := randi_range(0, 4)
						f["dir_row"] = nr
						f["facing_left"] = (randf() < 0.5) if (nr >= 1 and nr <= 3) else false
						f["timer"] = randf_range(2.8, 5.6)
						_fauna_apply_pose(f, "stand", 1)

		var gy := _sample_ground_y(pos.x, pos.y)
		holder.position = Vector3(pos.x, gy, pos.y)

# ==============================================================================
# LIVED-IN WORLD ATMOSPHERE: FIREFLIES, MOTHS, PETALS/LEAVES/POLLEN, STORM PUDDLES,
# RAINDROP RINGS, DRAGONFLIES, VILLAGE PETS, ROWBOAT, SQUIRRELS & RIVER TURTLES!
# ==============================================================================
func _init_world_life_atmosphere() -> void:
	if _world_life_root != null and is_instance_valid(_world_life_root):
		_world_life_root.queue_free()
	_world_life_root = Node3D.new()
	_world_life_root.name = "WorldLifeAtmosphere"
	add_child(_world_life_root)

	_ambient_fireflies.clear()
	_ambient_lamp_moths.clear()
	_ambient_drifters.clear()
	_storm_puddles.clear()
	_mud_track_decals.clear()
	_ambient_dragonflies.clear()
	_village_pets.clear()
	# Keep any cart/wagon sparkles already attached to prop holders, prune stale ones
	var kept_sp: Array[Dictionary] = []
	for sp_e in _world_interactable_sparkles:
		var h_sp: Node3D = sp_e.get("holder", null)
		if h_sp != null and is_instance_valid(h_sp) and h_sp.get_parent() != _world_life_root:
			kept_sp.append(sp_e)
	_world_interactable_sparkles = kept_sp
	call_deferred("_populate_world_interactable_sparkles")
	if _is_underground_zone():
		_puddle_wetness = 0.0
		return
	var start_rain := (GameState.weather == "light_rain" or GameState.weather == "heavy_rain")
	_puddle_wetness = maxf(GameState.world_ground_wetness, 0.85 if GameState.weather == "heavy_rain" else (0.58 if start_rain else 0.0))

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_get_zone_id()) ^ 0x51A9F3
	var zid := _get_zone_id()

	# 1. Softly Pulsing Dusk & Night Fireflies over tall grass glades, riverbanks, pond & mushroom groves!
	var ff_tex := _get_firefly_glow_tex()
	var ff_spots: Array[Vector2] = []
	if zid == "sunmeadow_village":
		ff_spots = [
			Vector2(-20.4, -12.2), Vector2(-14.5, 6.8), Vector2(-6.5, 11.4),
			Vector2(11.5, 11.8), Vector2(21.5, 10.6), Vector2(-24.2, -4.5),
			Vector2(22.4, -11.6), Vector2(-10.2, 23.8), Vector2(12.6, 26.2),
			Vector2(28.0, 14.5), Vector2(-28.5, 15.2), Vector2(4.2, -16.8),
			Vector2(-18.2, 14.6), Vector2(16.8, -6.2),
		]
	elif zid.begins_with("route1"):
		ff_spots = [
			Vector2(-14.5, 11.2), Vector2(-21.2, 16.5), Vector2(-17.8, 7.5),
			Vector2(17.5, -13.2), Vector2(11.2, -6.4), Vector2(-8.5, 28.5),
			Vector2(14.5, 22.0), Vector2(-22.5, -12.0), Vector2(12.4, -24.5),
			Vector2(-6.2, -22.5), Vector2(24.5, 14.2), Vector2(-25.0, 24.0),
		]
	elif zid.begins_with("route2"):
		ff_spots = [
			Vector2(-15.5, -6.2), Vector2(-6.5, 6.2), Vector2(8.5, 4.8),
			Vector2(18.5, -3.5), Vector2(-22.0, 16.5), Vector2(14.5, 18.2),
			Vector2(-11.5, -18.5), Vector2(12.2, -16.5), Vector2(26.5, -8.5),
			Vector2(-24.5, -15.5), Vector2(22.0, 21.5), Vector2(-14.5, 22.0),
		]
	else:
		ff_spots = [
			Vector2(-24.5, -12.0), Vector2(-14.5, 12.5), Vector2(2.5, 11.5),
			Vector2(14.5, -15.5), Vector2(22.5, 14.5), Vector2(-12.5, -22.5),
			Vector2(16.5, 24.5), Vector2(-22.0, 24.5), Vector2(26.5, -12.5),
			Vector2(-6.5, 25.5), Vector2(8.5, -12.5), Vector2(-26.5, 8.5),
		]
	for fi in range(ff_spots.size()):
		var fxz: Vector2 = ff_spots[fi]
		var fsp := Sprite3D.new()
		fsp.name = "Firefly_%d" % fi
		fsp.texture = ff_tex
		fsp.pixel_size = 0.24 / maxf(1.0, float(ff_tex.get_height()))
		fsp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		fsp.shaded = false
		fsp.no_depth_test = false
		var fmat := StandardMaterial3D.new()
		fmat.albedo_texture = ff_tex
		fmat.albedo_color = Color(0.95, 1.0, 0.56, 0.92)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fmat.billboard_keep_scale = true
		fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		fsp.material_override = fmat
		fsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fsp.visible = false
		var fy := _sample_ground_y(fxz.x, fxz.y) + rng.randf_range(0.55, 1.45)
		fsp.position = Vector3(fxz.x, fy, fxz.y)
		_world_life_root.add_child(fsp)
		_ambient_fireflies.append({
			"sprite": fsp,
			"mat": fmat,
			"home": Vector3(fxz.x, fy, fxz.y),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.55, 1.05),
			"pulse_spd": rng.randf_range(1.7, 3.1),
		})

	# 2. Tiny Fluttering Moths orbiting lit streetlamps & camp lanterns at Dusk/Night!
	var moth_qm := QuadMesh.new()
	moth_qm.size = Vector2(0.085, 0.065)
	var max_moth_lamps := mini(14, _street_lamps.size())
	for li in range(max_moth_lamps):
		var ldata: Dictionary = _street_lamps[li]
		var lnode: Node3D = ldata.get("halo", ldata.get("light", null))
		if lnode == null or not is_instance_valid(lnode):
			continue
		for mi_k in range(2):
			var mm := MeshInstance3D.new()
			mm.name = "LampMoth_%d_%d" % [li, mi_k]
			mm.mesh = moth_qm
			var mmat := StandardMaterial3D.new()
			mmat.albedo_texture = _get_soft_dot_tex()
			mmat.albedo_color = Color(0.98, 0.94, 0.80, 0.85)
			mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mmat.billboard_keep_scale = true
			mmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mm.material_override = mmat
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mm.visible = false
			_world_life_root.add_child(mm)
			_ambient_lamp_moths.append({
				"node": mm,
				"anchor": lnode,
				"lamp": ldata,
				"radius": rng.randf_range(0.24, 0.44),
				"speed": rng.randf_range(2.6, 4.2) * (1.0 if mi_k == 0 else -1.0),
				"phase": rng.randf_range(0.0, TAU),
				"y_off": rng.randf_range(-0.10, 0.14),
			})

	# 3. Drifting Blossom Petals (Sunmeadow Peach Tree), Golden Autumn Leaves (Route 3) & Clear-Day Sunlit Pollen!
	var drift_qm := QuadMesh.new()
	drift_qm.size = Vector2(1.0, 0.72)
	if zid == "sunmeadow_village":
		for pi in range(10):
			_add_drifter(drift_qm, "petal", Vector2(-20.4, -12.6), 4.6, Color(1.0, 0.78, 0.88, 0.86), rng.randf_range(0.085, 0.125), rng)
	if zid.begins_with("route3"):
		for li in range(14):
			var leaf_col := Color(0.92, 0.62, 0.24, 1.0) if (li % 3 != 0) else Color(0.84, 0.44, 0.20, 1.0)
			_add_drifter(drift_qm, "leaf", Vector2(0.0, 0.0), 16.0, leaf_col, rng.randf_range(0.22, 0.30), rng)
	for di in range(10):
		_add_drifter(drift_qm, "pollen", Vector2(0.0, 0.0), 13.5, Color(1.0, 0.96, 0.76, 0.52), rng.randf_range(0.055, 0.082), rng)

	# 4. Shimmering Storm Rain Puddles on flat dirt paths & plaza (fade softly in during rain, evaporate cleanly afterward!)
	var puddle_spots: Array = []
	if zid == "sunmeadow_village":
		puddle_spots = [
			[Vector2(-3.2, 1.8), Vector2(1.8, 1.15), 14.0],
			[Vector2(3.6, 4.4), Vector2(1.6, 1.05), -22.0],
			[Vector2(-1.4, -8.6), Vector2(1.9, 1.10), 8.0],
			[Vector2(10.8, 0.6), Vector2(1.5, 0.95), 30.0],
			[Vector2(-10.8, 1.2), Vector2(1.6, 1.00), -16.0],
			[Vector2(0.4, 18.8), Vector2(1.7, 1.10), 18.0],
			[Vector2(-11.4, 21.8), Vector2(1.5, 0.95), -10.0],
		]
	elif zid.begins_with("route1"):
		puddle_spots = [
			[Vector2(-0.6, 28.5), Vector2(1.7, 1.10), 18.0],
			[Vector2(2.4, 12.2), Vector2(1.6, 1.00), -12.0],
			[Vector2(5.8, -1.8), Vector2(1.8, 1.15), 24.0],
			[Vector2(-1.2, -16.5), Vector2(1.6, 1.00), -18.0],
			[Vector2(-7.8, 15.2), Vector2(1.5, 0.95), 8.0],
		]
	elif zid.begins_with("route2"):
		puddle_spots = [
			[Vector2(22.5, 1.6), Vector2(1.7, 1.05), 12.0],
			[Vector2(11.4, 2.2), Vector2(1.6, 1.00), -20.0],
			[Vector2(-11.2, 2.4), Vector2(1.7, 1.05), 16.0],
			[Vector2(-23.5, 1.8), Vector2(1.6, 0.98), -14.0],
		]
	else:
		puddle_spots = [
			[Vector2(-21.5, 1.2), Vector2(1.7, 1.05), 14.0],
			[Vector2(-8.2, 1.8), Vector2(1.6, 1.00), -18.0],
			[Vector2(6.5, -4.2), Vector2(1.7, 1.08), 22.0],
			[Vector2(18.5, 2.4), Vector2(1.5, 0.95), -12.0],
		]
	var puddle_sh := load("res://shaders/rain_puddle_3d.gdshader") as Shader
	for pi in range(puddle_spots.size()):
		var ps: Array = puddle_spots[pi]
		var pxz: Vector2 = ps[0]
		var psz: Vector2 = ps[1] * 1.35
		var pm := PlaneMesh.new()
		pm.size = psz
		var pmi := MeshInstance3D.new()
		pmi.name = "StormPuddle_%d" % pi
		pmi.mesh = pm
		var pmat := ShaderMaterial.new()
		pmat.shader = puddle_sh
		pmat.set_shader_parameter("wetness", 0.0)
		pmat.set_shader_parameter("rain_active", 0.0)
		pmat.set_shader_parameter("puddle_seed", 1.7 + float(pi) * 2.37)
		pmat.set_shader_parameter("sky_reflect_col", Vector3(0.32, 0.39, 0.45))
		pmat.set_shader_parameter("mud_rim_col", Vector3(0.11, 0.08, 0.05))
		pmi.material_override = pmat
		pmi.position = Vector3(pxz.x, _sample_ground_y(pxz.x, pxz.y) + 0.030, pxz.y)
		pmi.rotation_degrees.y = float(ps[2])
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pmi.visible = false
		_world_life_root.add_child(pmi)
		_storm_puddles.append({
			"node": pmi,
			"mat": pmat,
			"pos_xz": pxz,
			"radius": maxf(psz.x, psz.y) * 0.42,
			"phase": float(pi) * 1.3,
		})

	# 4b. Faint Damp Mud Tracks & Deer Hoofprints pressed along dirt road edges where wildlife crosses between glades!
	# Appear naturally during rain and linger subtly on damp earth after rain stops, fading out as the trail dries.
	var track_spots: Array = []
	if zid.begins_with("route1"):
		track_spots = [
			[Vector2(0.8, 22.0),   28.0],
			[Vector2(2.4, 6.2),   -22.0],
			[Vector2(-5.4, 11.4),  52.0],
			[Vector2(2.6, -13.2), -34.0],
			[Vector2(-0.6, -26.4), 18.0],
			[Vector2(12.2, -7.8), -48.0],
		]
	elif zid.begins_with("route2"):
		track_spots = [
			[Vector2(17.5, 2.0),   24.0],
			[Vector2(-15.8, 2.1), -28.0],
			[Vector2(5.2, -5.8),   40.0],
		]
	elif zid.begins_with("route3"):
		track_spots = [
			[Vector2(-14.5, 1.8),  32.0],
			[Vector2(10.8, -3.5), -26.0],
			[Vector2(22.4, 2.2),   16.0],
		]
	if not track_spots.is_empty():
		var track_tex := _get_deer_hoofprint_tex()
		for ti in range(track_spots.size()):
			var ts: Array = track_spots[ti]
			var txz: Vector2 = ts[0]
			var tpm := PlaneMesh.new()
			tpm.size = Vector2(2.05, 1.15)
			var tmi := MeshInstance3D.new()
			tmi.name = "DampMudTracks_%d" % ti
			tmi.mesh = tpm
			var tmat := StandardMaterial3D.new()
			tmat.albedo_texture = track_tex
			tmat.albedo_color = Color(0.17, 0.10, 0.05, 0.0)
			tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			tmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			tmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			tmi.material_override = tmat
			tmi.position = Vector3(txz.x, _sample_ground_y(txz.x, txz.y) + 0.024, txz.y)
			tmi.rotation_degrees.y = float(ts[1])
			tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tmi.visible = false
			_world_life_root.add_child(tmi)
			_mud_track_decals.append({"node": tmi, "mat": tmat})

	# 5. Skimming Turquoise-Amber Dragonflies darting low over rivers & Woodland Pond on sunny days!
	var df_tex := GameState.load_crisp_tex("res://assets/sprites/wildlife-dragonfly-sheet.png")
	if df_tex != null and (zid == "sunmeadow_village" or zid.begins_with("route1") or zid.begins_with("route2")):
		var df_homes: Array[Vector2] = []
		if zid == "sunmeadow_village":
			df_homes = [Vector2(-15.5, 11.2), Vector2(11.5, 12.0)]
		elif zid.begins_with("route1"):
			df_homes = [Vector2(-17.8, 12.2), Vector2(-21.2, 15.2), Vector2(-15.5, 16.0)]
		else:
			df_homes = [Vector2(-12.5, 2.2), Vector2(12.0, -0.8)]
		for di in range(df_homes.size()):
			var dh: Vector2 = df_homes[di]
			var dsp := Sprite3D.new()
			dsp.name = "Dragonfly_%d" % di
			dsp.texture = df_tex
			dsp.region_enabled = true
			dsp.region_rect = Rect2(0.0, 0.0, 128.0, 128.0)
			dsp.centered = true
			dsp.pixel_size = 0.34 / 128.0
			dsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			dsp.shaded = false
			dsp.double_sided = true
			dsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			dsp.alpha_scissor_threshold = 0.35
			dsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			dsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var dpos := Vector3(dh.x, -0.05, dh.y)
			dsp.position = dpos
			_world_life_root.add_child(dsp)
			_ambient_dragonflies.append({
				"sprite": dsp,
				"home": dh,
				"pos": dpos,
				"target": dpos + Vector3(1.2, 0.08, 0.5),
				"state": "hover", # "hover" | "dart"
				"timer": rng.randf_range(0.8, 2.2),
				"flap": rng.randf_range(0.0, 4.0),
				"phase": rng.randf_range(0.0, TAU),
			})

	# 6. Sleepy Interactive Village Pets in Sunmeadow (Bakery Porch Cat "Cinnamon" & Red Barn Dog "Barley"!)
	if zid == "sunmeadow_village":
		var cat_tex := GameState.load_crisp_tex("res://assets/sprites/npc-village-cat-sheet.png")
		if cat_tex != null:
			var cat_xz := Vector2(18.55, 0.08)
			var cy := _sample_ground_y(cat_xz.x, cat_xz.y)
			var csp := Sprite3D.new()
			csp.name = "VillagePorchCat"
			csp.texture = cat_tex
			csp.region_enabled = true
			csp.region_rect = Rect2(0.0, 0.0, 192.0, 192.0)
			csp.centered = false
			csp.pixel_size = 0.64 / 192.0
			csp.offset = Vector2(-96.0, 0.0)
			csp.position = Vector3(cat_xz.x, cy - 0.02, cat_xz.y)
			csp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			csp.shaded = true
			csp.double_sided = true
			csp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			csp.alpha_scissor_threshold = 0.40
			csp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			csp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_world_life_root.add_child(csp)
			_village_pets.append({
				"id": "village_porch_cat",
				"sprite": csp,
				"cell_w": 192.0,
				"cell_h": 192.0,
				"pos_xz": cat_xz,
				"state": "nap",
				"petted_timer": 0.0,
				"phase": 0.6,
			})
			player.interactables.append({
				"kind": "village_pet",
				"id": "village_porch_cat",
				"label": "Pet Cinnamon the Bakery Cat",
				"pos_xz": cat_xz,
				"walk_xz": cat_xz + Vector2(-0.56, 0.08),
				"ring_xz": cat_xz,
				"click_radius": 1.25,
			})

		var dog_tex := GameState.load_crisp_tex("res://assets/sprites/npc-farm-dog-sheet.png")
		if dog_tex != null:
			# Placed cleanly on the cozy open grass verge where Haystack3 sat (3.8m clear of Red Barn door & clear of Milo's x=-12.75 turn!)
			var dog_xz := Vector2(-13.85, 24.30)
			var dy := _sample_ground_y(dog_xz.x, dog_xz.y)
			var dsp2 := Sprite3D.new()
			dsp2.name = "VillageBarnDog"
			dsp2.texture = dog_tex
			dsp2.region_enabled = true
			dsp2.region_rect = Rect2(0.0, 0.0, 224.0, 224.0)
			dsp2.centered = false
			dsp2.pixel_size = 1.00 / 224.0
			dsp2.offset = Vector2(-112.0, 0.0)
			dsp2.position = Vector3(dog_xz.x, dy - 0.03, dog_xz.y)
			dsp2.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			dsp2.shaded = true
			dsp2.double_sided = true
			dsp2.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			dsp2.alpha_scissor_threshold = 0.40
			dsp2.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			dsp2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_world_life_root.add_child(dsp2)
			var dog_inter := {
				"kind": "village_pet",
				"id": "village_barn_dog",
				"label": "Pat Barley's Head",
				"pos_xz": dog_xz,
				"walk_xz": dog_xz + Vector2(0.60, 0.04),
				"ring_xz": dog_xz,
				"click_radius": 1.35,
			}
			_village_pets.append({
				"id": "village_barn_dog",
				"sprite": dsp2,
				"interactable": dog_inter,
				"cell_w": 224.0,
				"cell_h": 224.0,
				"pos_xz": dog_xz,
				"state": "nap", # "nap" | "sit_calm" | "sit_happy" | "sit_tilt" | "belly_up" | "head_pat" | "belly_rub"
				"petted_timer": 0.0,
				"mood_timer": 4.2,
				"next_state": "belly_up",
				"phase": 2.1,
			})
			player.interactables.append(dog_inter)

func _get_deer_hoofprint_tex() -> ImageTexture:
	# Soft hand-painted-style damp mud trail of 4 cloven deer hoofprints + subtle damp soil scuffing!
	var w := 128
	var h := 76
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.32, 0.22, 0.12, 0.0))
	var prints: Array[Vector2] = [
		Vector2(22.0, 26.0),
		Vector2(50.0, 48.0),
		Vector2(78.0, 24.0),
		Vector2(104.0, 46.0),
	]
	for py in range(h):
		for px in range(w):
			var a := 0.0
			for c: Vector2 in prints:
				# Two crisp angled crescent-oval cloven deer hoof halves side by side
				for side: float in [-1.0, 1.0]:
					var dx := (float(px) - (c.x + side * 0.7)) / 7.2
					var dy := (float(py) - (c.y + side * 3.8)) / 3.1
					var d := sqrt(dx * dx + dy * dy)
					if d < 1.0:
						a = maxf(a, (1.0 - smoothstep(0.48, 1.0, d)) * 0.96)
				# Subtle damp mud rim pressed around each hoof impression
				var rx := (float(px) - c.x) / 11.5
				var ry := (float(py) - c.y) / 9.5
				var rd := sqrt(rx * rx + ry * ry)
				if rd < 1.0:
					a = maxf(a, (1.0 - smoothstep(0.30, 1.0, rd)) * 0.28)
			if a > 0.01:
				img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _get_soft_puddle_tex() -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) + 0.5) / float(sz) * 2.0 - 1.0
			var ny := (float(y) + 0.5) / float(sz) * 2.0 - 1.0
			var ang := atan2(ny, nx)
			var wob := 1.0 + 0.12 * sin(ang * 3.0 + 0.7) + 0.07 * cos(ang * 5.0 - 0.4)
			var d := sqrt(nx * nx + ny * ny) / wob
			var a := clampf(1.0 - smoothstep(0.56, 0.96, d), 0.0, 1.0)
			# Subtle rim sheen so puddle reads as gentle glistening water on wet dirt/cobble!
			var sheen := clampf(1.0 - absf(d - 0.65) * 3.2, 0.0, 1.0) * 0.22
			img.set_pixel(x, y, Color(0.86 + sheen, 0.93 + sheen * 0.6, 1.0, a))
	return ImageTexture.create_from_image(img)

func _add_drifter(qm: QuadMesh, kind: String, home: Vector2, spread: float, col: Color, sz: float, rng: RandomNumberGenerator) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	if kind == "leaf" or kind == "petal":
		# Use REAL hand-painted leaf sprites with proper 3D day/night lighting (NEVER glowing unshaded circles at night!)
		var ltexs := _get_leaf_vfx_textures()
		mat.albedo_texture = ltexs[rng.randi() % ltexs.size()] if not ltexs.is_empty() else _get_soft_dot_tex()
		mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0).lerp(col, 0.65)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.35
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		mat.roughness = 0.85
	else:
		mat.albedo_texture = _get_soft_dot_tex()
		mat.albedo_color = col
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(sz, sz, sz)
	var sx := home.x + rng.randf_range(-spread, spread)
	var szp := home.y + rng.randf_range(-spread, spread)
	var sy := _sample_ground_y(sx, szp) + rng.randf_range(0.6, 4.2)
	mi.position = Vector3(sx, sy, szp)
	_world_life_root.add_child(mi)
	_ambient_drifters.append({
		"node": mi,
		"kind": kind,
		"home": home,
		"spread": spread,
		"pos": Vector3(sx, sy, szp),
		"fall_spd": rng.randf_range(0.35, 0.62) if kind != "pollen" else rng.randf_range(-0.08, 0.08),
		"drift_x": rng.randf_range(0.32, 0.68),
		"phase": rng.randf_range(0.0, TAU),
	})

func is_pos_in_storm_puddle(pos_xz: Vector2) -> bool:
	if _puddle_wetness < 0.14:
		return false
	for pd in _storm_puddles:
		if pos_xz.distance_to(pd["pos_xz"]) <= float(pd["radius"]):
			return true
	return false

func _on_player_footstep_planted(world_pos: Vector3) -> void:
	var pxz := Vector2(world_pos.x, world_pos.z)
	var in_puddle := is_pos_in_storm_puddle(pxz)
	var is_raining := (GameState.weather == "light_rain" or GameState.weather == "heavy_rain")
	var is_sprinting := (player != null and bool(player.get("is_sprinting_now")))
	var is_sneaking := (player != null and bool(player.get("is_sneaking")))
	if in_puddle or is_raining:
		var count := 5 if (in_puddle or GameState.weather == "heavy_rain") else 3
		for _i in range(count):
			_spawn_micro_particle(
				Vector3(world_pos.x + randf_range(-0.18, 0.18), world_pos.y + 0.06, world_pos.z + randf_range(-0.14, 0.14)),
				Vector3(randf_range(-0.85, 0.85), randf_range(0.75, 1.55), randf_range(-0.75, 0.75)),
				Color(0.86, 0.94, 1.0, 0.85), randf_range(0.042, 0.065), randf_range(0.24, 0.42), 5.6
			)
	elif is_sprinting:
		for _i in range(3):
			_spawn_micro_particle(
				Vector3(world_pos.x + randf_range(-0.16, 0.16), world_pos.y + 0.05, world_pos.z + randf_range(-0.14, 0.14)),
				Vector3(randf_range(-0.45, 0.45), randf_range(0.25, 0.65), randf_range(-0.45, 0.45)),
				Color(0.74, 0.62, 0.46, 0.48), randf_range(0.065, 0.105), randf_range(0.35, 0.55), 0.5
			)
	if not is_sneaking:
		var surf := "grass"
		if in_puddle or GameState.weather == "heavy_rain":
			surf = "wet"
		elif player != null and player.pathfinder != null and player.pathfinder.has_method("is_on_bridge_xz") and bool(player.pathfinder.is_on_bridge_xz(pxz.x, pxz.y)):
			surf = "wood"
		elif pxz.length() <= 11.5:
			surf = "cobble"
		elif absf(pxz.x) <= 2.8 or absf(pxz.y - 16.0) <= 2.4:
			surf = "dirt"
		AudioManager.footstep(surf, is_sprinting)

func _update_world_life_atmosphere(delta: float, t: float) -> void:
	if _is_underground_zone():
		return
	var is_dusk_or_night := (GameState.time_of_day == "dusk" or GameState.time_of_day == "night")
	var is_raining := (GameState.weather == "light_rain" or GameState.weather == "heavy_rain")
	var is_clear_day := (GameState.time_of_day == "day" and not is_raining)
	var p_xz := Vector2(player.global_position.x, player.global_position.z) if player != null else Vector2.ZERO
	var p_sneak := (player != null and bool(player.get("is_sneaking")))

	# 1. Dusk & Night Fireflies
	var ff_vis := is_dusk_or_night and (GameState.weather != "heavy_rain")
	for ff in _ambient_fireflies:
		var sp: Sprite3D = ff["sprite"]
		if sp == null or not is_instance_valid(sp):
			continue
		sp.visible = ff_vis
		if not ff_vis:
			continue
		var ph := float(ff["phase"])
		var spd := float(ff["speed"])
		var hm: Vector3 = ff["home"]
		sp.position = hm + Vector3(sin(t * spd + ph) * 1.15, sin(t * spd * 1.3 + ph * 1.7) * 0.34, cos(t * spd * 0.85 + ph * 0.9) * 0.95)
		var pulse := 0.30 + 0.70 * pow(0.5 + 0.5 * sin(t * float(ff["pulse_spd"]) + ph), 1.6)
		if GameState.time_of_day == "dusk":
			pulse *= 0.72
		var fmat: StandardMaterial3D = ff["mat"]
		fmat.albedo_color.a = clampf(pulse, 0.12, 0.95)
		var sc := 0.75 + 0.45 * pulse
		sp.scale = Vector3(sc, sc, sc)

	# 2. Orbiting Lamp Moths (only around currently lit lamps at Dusk/Night!)
	for mt in _ambient_lamp_moths:
		var mn: MeshInstance3D = mt["node"]
		var anch: Node3D = mt["anchor"]
		if mn == null or not is_instance_valid(mn) or anch == null or not is_instance_valid(anch):
			continue
		var show_m := is_dusk_or_night and anch.visible and (GameState.weather != "heavy_rain")
		mn.visible = show_m
		if not show_m:
			continue
		var ph := float(mt["phase"])
		var ang := t * float(mt["speed"]) + ph
		var rad := float(mt["radius"]) * (0.85 + 0.18 * sin(t * 2.3 + ph))
		var base_p := anch.global_position
		mn.global_position = base_p + Vector3(cos(ang) * rad, float(mt["y_off"]) + sin(t * 5.8 + ph) * 0.08, sin(ang) * rad)

	# 3. Drifting Petals, Autumn Leaves & Sunlit Pollen
	for dr in _ambient_drifters:
		var dn: MeshInstance3D = dr["node"]
		if dn == null or not is_instance_valid(dn):
			continue
		var kind := str(dr["kind"])
		# Drifting pollen, blossom petals, and autumn leaves only appear in daytime breeze — NEVER glowing/floating in dark night rain!
		var show_d := is_clear_day
		dn.visible = show_d
		if not show_d:
			continue
		var pos: Vector3 = dr["pos"]
		var ph := float(dr["phase"])
		if kind == "pollen":
			pos.x += (float(dr["drift_x"]) * 0.45 + sin(t * 0.9 + ph) * 0.25) * delta
			pos.y += sin(t * 1.4 + ph) * 0.14 * delta
			pos.z += cos(t * 0.7 + ph) * 0.22 * delta
			if Vector2(pos.x, pos.z).distance_to(p_xz) > float(dr["spread"]) + 2.0:
				var ang := randf_range(0.0, TAU)
				var rr := randf_range(3.0, float(dr["spread"]))
				pos = Vector3(p_xz.x + cos(ang) * rr, _sample_ground_y(p_xz.x, p_xz.y) + randf_range(0.7, 2.8), p_xz.y + sin(ang) * rr)
		else:
			pos.x += (float(dr["drift_x"]) + sin(t * 1.8 + ph) * 0.36) * delta
			pos.y -= float(dr["fall_spd"]) * delta
			pos.z += cos(t * 1.4 + ph * 1.3) * 0.22 * delta
			# Gentle organic leaf flutter sway (no erratic coin-tumble spin!)
			dn.rotation_degrees = Vector3(-18.0 + sin(t * 2.2 + ph) * 24.0, sin(t * 1.3 + ph) * 32.0, cos(t * 1.9 + ph) * 28.0)
			var gy := _sample_ground_y(pos.x, pos.z)
			if pos.y <= gy + 0.08:
				var hm: Vector2 = dr["home"] if kind == "petal" else p_xz
				var sp_r := float(dr["spread"])
				var nx := hm.x + randf_range(-sp_r, sp_r)
				var nz := hm.y + randf_range(-sp_r, sp_r)
				pos = Vector3(nx, _sample_ground_y(nx, nz) + randf_range(3.2, 5.2), nz)
		dr["pos"] = pos
		dn.position = pos

	# 3B. Subtle bedroom-chest-style animated twinkle over special outdoor interactable objects!
	for sk_w in _world_interactable_sparkles:
		var main_w: Sprite3D = sk_w.get("main", null)
		var ph_w: float = float(sk_w.get("phase", 0.0))
		var tint_w: Color = sk_w.get("tint", Color(1.0, 0.90, 0.56))
		if main_w != null and is_instance_valid(main_w):
			var pulse_w := sin(t * 2.3 + ph_w) * 0.5 + 0.5
			var sc_w := 0.78 + pulse_w * 0.34
			main_w.position.y = sin(t * 1.9 + ph_w) * 0.045
			main_w.scale = Vector3(sc_w, sc_w, 1.0)
			main_w.modulate = Color(tint_w.r, tint_w.g, tint_w.b, 0.26 + pulse_w * 0.44)
		var motes_w: Array = sk_w.get("motes", [])
		for mi_w in range(motes_w.size()):
			var m_w: Sprite3D = motes_w[mi_w]
			if m_w == null or not is_instance_valid(m_w):
				continue
			var u_w := fposmod(t * 0.42 + ph_w * 0.37 + float(mi_w) * 0.5, 1.0)
			var a_w := sin(u_w * PI) * 0.44
			var s_w := 0.34 + sin(u_w * PI) * 0.24
			m_w.position = Vector3(sin(t * 1.4 + ph_w + float(mi_w) * 2.6) * 0.20, -0.06 + u_w * 0.42, 0.12 + cos(t * 1.2 + ph_w + float(mi_w) * 2.1) * 0.08)
			m_w.scale = Vector3(s_w, s_w, 1.0)
			m_w.modulate = Color(tint_w.r, tint_w.g, tint_w.b, a_w)

	# 4. Organic Animated Storm Puddles & Post-Rain Damp Mud Tracks!
	# Rain builds dampness smoothly over ~4.5s; after rain stops, puddles and damp hoofprints linger
	# naturally for ~80 seconds (~1m20s) before drying cleanly back to sun-warmed dirt (persists across zones!).
	var target_wet := 1.0 if GameState.weather == "heavy_rain" else (0.68 if GameState.weather == "light_rain" else 0.0)
	var wet_rate := 0.22 if target_wet > _puddle_wetness else 0.012
	_puddle_wetness = move_toward(_puddle_wetness, target_wet, delta * wet_rate)
	GameState.world_ground_wetness = _puddle_wetness
	var rain_act := 1.0 if GameState.weather == "heavy_rain" else (0.55 if GameState.weather == "light_rain" else 0.0)
	var sky_ref := Vector3(0.11, 0.15, 0.22) if GameState.time_of_day == "night" else (Vector3(0.38, 0.30, 0.28) if GameState.time_of_day == "dusk" else Vector3(0.34, 0.42, 0.48))
	# Puddles evaporate first (visible down to wetness ~0.18), while damp mud tracks linger slightly longer (down to ~0.04)!
	var puddle_vis_w := clampf((_puddle_wetness - 0.14) / 0.86, 0.0, 1.0)
	for pd in _storm_puddles:
		var pmi: MeshInstance3D = pd["node"]
		var pmat: ShaderMaterial = pd["mat"] as ShaderMaterial
		if pmi == null or not is_instance_valid(pmi):
			continue
		pmi.visible = (puddle_vis_w > 0.015)
		if pmi.visible and pmat != null:
			pmat.set_shader_parameter("wetness", puddle_vis_w)
			pmat.set_shader_parameter("rain_active", rain_act)
			pmat.set_shader_parameter("sky_reflect_col", sky_ref)
	var track_alpha := clampf((_puddle_wetness - 0.03) / 0.55, 0.0, 1.0) * 0.78
	for td in _mud_track_decals:
		var tmi: MeshInstance3D = td["node"]
		var tmat: StandardMaterial3D = td["mat"]
		if tmi == null or not is_instance_valid(tmi):
			continue
		tmi.visible = (track_alpha > 0.015)
		if tmi.visible and tmat != null:
			tmat.albedo_color.a = track_alpha

	# 5. Raindrop Rings speckling Rivers & Woodland Pond during Light/Heavy Rain!
	if is_raining and pathfinder != null and _wildlife_root != null:
		var wkind := str(pathfinder.get("water_kind"))
		if wkind != "none":
			_rain_ripple_timer -= delta
			if _rain_ripple_timer <= 0.0:
				_rain_ripple_timer = randf_range(0.14, 0.30) if GameState.weather == "heavy_rain" else randf_range(0.32, 0.65)
				var rx := p_xz.x + randf_range(-16.0, 16.0)
				var rz := p_xz.y + randf_range(-12.0, 12.0)
				if wkind == "pond":
					var pc: Vector2 = pathfinder.get("pond_center")
					var ang := randf_range(0.0, TAU)
					var rr := randf_range(0.12, 0.85)
					rx = pc.x + cos(ang) * float(pathfinder.get("pond_rx")) * rr
					rz = pc.y + sin(ang) * float(pathfinder.get("pond_rz")) * rr
				elif pathfinder.has_method("_river_z_at"):
					rx = clampf(p_xz.x + randf_range(-16.0, 16.0), -34.0, 34.0)
					rz = float(pathfinder._river_z_at(rx)) + randf_range(-2.3, 2.3)
				if Vector2(rx, rz).distance_to(p_xz) < 26.0:
					_spawn_raindrop_ring(Vector2(rx, rz))

	# 6. Skimming Dragonflies over sunny water!
	for df in _ambient_dragonflies:
		var dsp: Sprite3D = df["sprite"]
		if dsp == null or not is_instance_valid(dsp):
			continue
		dsp.visible = is_clear_day
		if not is_clear_day:
			continue
		df["flap"] = float(df["flap"]) + delta * 26.0
		var fi := int(floor(float(df["flap"]))) % 4
		dsp.region_rect = Rect2(float(fi) * 128.0, 0.0, 128.0, 128.0)
		df["timer"] = float(df["timer"]) - delta
		var pos: Vector3 = df["pos"]
		var st := str(df["state"])
		var ph := float(df["phase"])
		if st == "hover":
			dsp.position = pos + Vector3(0.0, sin(t * 7.5 + ph) * 0.045, 0.0)
			if float(df["timer"]) <= 0.0:
				var hm: Vector2 = df["home"]
				df["target"] = Vector3(hm.x + randf_range(-3.6, 3.6), randf_range(-0.18, 0.25), hm.y + randf_range(-2.2, 2.2))
				df["state"] = "dart"
				df["timer"] = randf_range(0.65, 1.35)
		else:
			var tgt: Vector3 = df["target"]
			var to_t := tgt - pos
			var d := to_t.length()
			if d <= 0.14 or float(df["timer"]) <= 0.0:
				df["state"] = "hover"
				df["timer"] = randf_range(1.2, 2.8)
			else:
				var dir := to_t / d
				pos += dir * 4.8 * delta
				df["pos"] = pos
				dsp.position = pos
				if absf(dir.x) > 0.08:
					dsp.flip_h = (dir.x < 0.0)

	# 7. Gentle Wave Bob on Lily Pads & Moored Pond Rowboat!
	for lp in _lily_pad_nodes:
		var ln: Sprite3D = lp["node"]
		if ln != null and is_instance_valid(ln):
			ln.position.y = float(lp["base_y"]) + sin(t * 1.45 + float(lp["phase"])) * 0.014
	if not _pond_rowboat.is_empty():
		var bn: Node3D = _pond_rowboat.get("node", null)
		var bsp: Sprite3D = _pond_rowboat.get("sprite", null)
		if bn != null and is_instance_valid(bn) and bsp != null:
			var bp: Vector3 = _pond_rowboat["base_pos"]
			var is_beached := bool(_pond_rowboat.get("beached", false))
			var base_rz := float(_pond_rowboat.get("base_rot_z", 0.0))
			if is_beached:
				# Half-beached boat rests firmly on the grassy shore with only a tiny subtle water-lap rock at the stern (zero grass sliding!)
				bn.position = bp + Vector3(0.0, sin(t * 1.20) * 0.006, 0.0)
				bsp.rotation_degrees.z = base_rz + sin(t * 1.15 + 0.5) * 0.45
			else:
				bn.position = bp + Vector3(sin(t * 0.75) * 0.06, sin(t * 1.35) * 0.032, cos(t * 0.65) * 0.05)
				bsp.rotation_degrees.z = base_rz + sin(t * 1.15 + 0.5) * 2.2
			var rm: ImmediateMesh = _pond_rowboat.get("rope_mesh", null)
			if rm != null:
				rm.clear_surfaces()
				var p0: Vector3 = _pond_rowboat["post_pos"]
				var p1: Vector3 = bn.position + (Vector3(0.68, 0.22, -0.06) if is_beached else Vector3(0.55, 0.24, -0.18))
				rm.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				var up_w := Vector3(0.0, 0.022, 0.0)
				for seg in range(6):
					var f0 := float(seg) / 6.0
					var f1 := float(seg + 1) / 6.0
					var a := p0.lerp(p1, f0) - Vector3(0, sin(f0 * PI) * 0.09, 0)
					var b := p0.lerp(p1, f1) - Vector3(0, sin(f1 * PI) * 0.09, 0)
					rm.surface_add_vertex(a - up_w); rm.surface_add_vertex(b - up_w); rm.surface_add_vertex(b + up_w)
					rm.surface_add_vertex(a - up_w); rm.surface_add_vertex(b + up_w); rm.surface_add_vertex(a + up_w)
				rm.surface_end()

	# 7b. Update Rowan's Tumbling Hand-Painted Split Firewood Halves!
	var sl_idx := _split_log_pieces.size() - 1
	while sl_idx >= 0:
		var spc: Dictionary = _split_log_pieces[sl_idx]
		var hnode: Node3D = spc["node"]
		var hmat: StandardMaterial3D = spc.get("mat", null)
		var lf := float(spc["life"]) - delta
		spc["life"] = lf
		if lf <= 0.0 or hnode == null or not is_instance_valid(hnode):
			if hnode != null and is_instance_valid(hnode):
				hnode.queue_free()
			_split_log_pieces.remove_at(sl_idx)
		else:
			var vel: Vector3 = spc["vel"]
			var rv: Vector3 = spc["rot_v"]
			var fy := float(spc["floor_y"])
			vel.y -= 9.8 * delta
			hnode.position += vel * delta
			if hnode.position.y <= fy:
				hnode.position.y = fy
				vel.x *= 0.65
				vel.z *= 0.65
				vel.y = -vel.y * 0.25 if absf(vel.y) > 0.65 else 0.0
				rv *= 0.72
			spc["vel"] = vel
			spc["rot_v"] = rv
			hnode.rotation += rv * delta
			if lf < 0.45:
				var alpha_f := clampf(lf / 0.45, 0.0, 1.0)
				if hmat != null:
					hmat.albedo_color.a = alpha_f
				elif hnode is Sprite3D:
					(hnode as Sprite3D).modulate.a = alpha_f
		sl_idx -= 1

	# 7c. Active Hero Petting / Belly-Rub Bending Animation + Floating Warm Hearts!
	if not _active_pet_anim.is_empty():
		var rem_p := float(_active_pet_anim["timer"]) - delta
		var el_p := float(_active_pet_anim["elapsed"]) + delta
		_active_pet_anim["timer"] = rem_p
		_active_pet_anim["elapsed"] = el_p
		var ht_p := float(_active_pet_anim["heart_t"]) - delta
		if ht_p <= 0.0:
			ht_p = 0.42
			var tpos: Vector3 = _active_pet_anim["target_pos"]
			_spawn_micro_particle(
				tpos + Vector3(randf_range(-0.22, 0.22), 0.75, randf_range(-0.12, 0.12)),
				Vector3(randf_range(-0.22, 0.22), randf_range(0.65, 1.05), 0.0),
				Color(1.0, 0.48, 0.64, 0.96), randf_range(0.08, 0.115), 0.95, -0.35
			)
		_active_pet_anim["heart_t"] = ht_p
		if player != null and player.has_method("set_petting_stance"):
			if rem_p <= 0.0 or not bool(player.get("is_petting")):
				player.set_petting_stance(false)
				_active_pet_anim.clear()
			else:
				player.set_petting_stance(true, _active_pet_anim["target_pos"], el_p)

	# 8. Sleepy Interactive Village Pets (Bakery Porch Cat "Cinnamon" & 6-Frame Barley the Barn Dog with Head-Pat & Belly-Rub!)
	for pet in _village_pets:
		var psp: Sprite3D = pet["sprite"]
		if psp == null or not is_instance_valid(psp):
			continue
		var cw := float(pet["cell_w"]); var ch := float(pet["cell_h"])
		var pt := float(pet["petted_timer"])
		var near_p := (p_xz.distance_to(pet["pos_xz"]) < 3.8)
		var ph := float(pet["phase"])
		if str(pet["id"]) == "village_porch_cat":
			if pt > 0.0:
				pt = maxf(0.0, pt - delta)
				pet["petted_timer"] = pt
				var cf := 1 if pt > 5.5 else 2
				psp.region_rect = Rect2(float(cf) * cw, 0.0, cw, ch)
				psp.scale.y = 1.0 + sin(t * 4.5 + ph) * 0.016
			elif near_p and GameState.time_of_day != "night":
				psp.region_rect = Rect2(2.0 * cw, 0.0, cw, ch)
				psp.scale.y = 1.0 + sin(t * 2.0 + ph) * 0.010
			else:
				psp.region_rect = Rect2(0.0, 0.0, cw, ch)
				psp.scale.y = 1.0 + sin(t * 1.4 + ph) * 0.014
		else:
			# Barley 6-Frame Natural Dog State Machine: 0=Sleep, 1=Sit Calm, 2=Sit Tail-Wag, 3=Curious Head-Tilt, 4=Belly-Up, 5=Belly-Rub Bliss!
			var dst := str(pet.get("state", "nap"))
			var d_inter: Dictionary = pet.get("interactable", {})
			if pt > 0.0:
				pt = maxf(0.0, pt - delta)
				pet["petted_timer"] = pt
				if pt <= 0.0:
					dst = str(pet.get("next_state", "belly_up"))
					pet["state"] = dst
					pet["mood_timer"] = 12.0 if dst == "belly_up" else randf_range(3.5, 6.5)
			elif not near_p or GameState.time_of_day == "night":
				if dst != "nap" and dst != "belly_up":
					dst = "nap"
					pet["state"] = "nap"
				elif dst == "belly_up" and not near_p:
					var mt_away := float(pet.get("mood_timer", 5.0)) - delta
					pet["mood_timer"] = mt_away
					if mt_away <= 0.0:
						dst = "nap"
						pet["state"] = "nap"
			else:
				# Player is nearby — cycle calmly & naturally through dog expressions (ZERO constant frantic bouncing!)
				if dst == "nap":
					dst = "sit_calm"
					pet["state"] = "sit_calm"
					pet["mood_timer"] = randf_range(3.2, 5.4)
				else:
					var mt := float(pet.get("mood_timer", 4.0)) - delta
					pet["mood_timer"] = mt
					if mt <= 0.0:
						var roll := randf()
						if dst == "belly_up":
							dst = "sit_calm"
							pet["mood_timer"] = randf_range(4.0, 6.5)
						elif roll < 0.34:
							dst = "sit_calm"
							pet["mood_timer"] = randf_range(3.2, 5.5)
						elif roll < 0.62:
							dst = "sit_happy"
							pet["mood_timer"] = randf_range(2.6, 4.4)
						elif roll < 0.84:
							dst = "sit_tilt"
							pet["mood_timer"] = randf_range(2.4, 3.8)
						else:
							dst = "belly_up"
							pet["mood_timer"] = randf_range(8.5, 13.0)
						pet["state"] = dst

			# Update dynamic prompt label ("Rub Barley's Belly" when rolled over, "Pat Barley's Head" when sitting/sleeping!)
			if not d_inter.is_empty():
				d_inter["label"] = "Rub Barley's Belly" if (dst == "belly_up" or dst == "belly_rub") else "Pat Barley's Head"

			# Face toward player smoothly when sitting upright!
			if dst in ["sit_calm", "sit_happy", "sit_tilt", "head_pat"]:
				psp.flip_h = (p_xz.x < float(pet["pos_xz"].x) - 0.15)
			else:
				psp.flip_h = false

			var frame_i := 0
			psp.scale = Vector3.ONE
			match dst:
				"nap":
					frame_i = 0
					psp.scale.y = 1.0 + sin(t * 1.4 + ph) * 0.015
				"sit_calm":
					frame_i = 1
					psp.scale.y = 1.0 + sin(t * 1.8 + ph) * 0.008
				"sit_happy":
					frame_i = 2 if (int(floor(t * 2.4)) % 2 == 0) else 1
					psp.scale.y = 1.0 + sin(t * 2.2 + ph) * 0.008
				"sit_tilt":
					frame_i = 3
				"head_pat":
					frame_i = 2 if (int(floor(t * 4.0)) % 2 == 0) else 3
				"belly_up":
					frame_i = 4
					psp.scale.y = 1.0 + sin(t * 2.0 + ph) * 0.010
				"belly_rub":
					frame_i = 5 if (int(floor(t * 5.2)) % 2 == 0) else 4
					psp.rotation_degrees.z = sin(t * 8.5) * 1.8
			if dst != "belly_rub":
				psp.rotation_degrees.z = 0.0
			psp.region_rect = Rect2(float(frame_i) * cw, 0.0, cw, ch)

	# 9. Lively Forest Squirrels: nibble around roots -> scurry around trunks -> dash tree-to-tree -> climb up & back down!
	for sq in _ambient_squirrels:
		var ssp: Sprite3D = sq["sprite"]
		if ssp == null or not is_instance_valid(ssp):
			continue
		var st := str(sq["state"])
		var txz: Vector2 = sq["tree_xz"]
		var fxz: Vector2 = sq["forage_xz"]
		var ph := float(sq["phase"])
		var cur2 := Vector2(ssp.position.x, ssp.position.z)
		var pdist := p_xz.distance_to(cur2)
		var ndist := _nearest_npc_dist(cur2)
		if st == "nibble":
			ssp.visible = true
			ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			ssp.region_rect = Rect2(0.0, 0.0, 192.0, 160.0)
			ssp.scale.y = 1.0 + sin(t * 7.2 + ph) * 0.025
			if (pdist < 5.0 and not p_sneak) or ndist < 5.0:
				sq["state"] = "alert"
				sq["timer"] = 0.36
				sq["spooked"] = true
			else:
				sq["timer"] = float(sq.get("timer", 3.0)) - delta
				if float(sq["timer"]) <= 0.0:
					sq["spooked"] = false
					var roll_act := randf()
					if roll_act < 0.36:
						# Scurry around the roots of the current tree to a fresh acorn patch!
						var ang_r := randf_range(0.0, TAU)
						var rad_r := randf_range(0.95, 2.15)
						sq["goal_xz"] = txz + Vector2(cos(ang_r) * rad_r, sin(ang_r) * rad_r)
						sq["state"] = "scurry_around"
					elif roll_act < 0.72:
						# Pick a nearby neighboring standing timber tree (5m-18m away) & scamper tree-to-tree!
						var cand_trees: Array[Vector2] = []
						for tv in _timber_trees.values():
							if bool(tv.get("felled", false)):
								continue
							var c_xz: Vector2 = tv.get("pos_xz", Vector2.ZERO)
							if _is_sunmeadow_village() and not _is_sunmeadow_wooded_xz(c_xz):
								continue
							if _is_sunmeadow_village() and not _is_sunmeadow_wooded_xz(txz.lerp(c_xz, 0.5)):
								continue
							var d_tr := c_xz.distance_to(txz)
							if d_tr >= 4.5 and d_tr <= 18.0:
								cand_trees.append(c_xz)
						if not cand_trees.is_empty():
							var next_tr: Vector2 = cand_trees[randi() % cand_trees.size()]
							sq["next_tree_xz"] = next_tr
							var side_ang := randf_range(-1.1, 1.1) + PI * 0.5
							sq["goal_xz"] = next_tr + Vector2(cos(side_ang) * 1.15, sin(side_ang) * 0.85)
							sq["state"] = "dash_tree"
						else:
							sq["state"] = "scamper"
					else:
						# Spontaneously dart up the tree trunk into the branches for a bit!
						sq["state"] = "scamper"
		elif st == "scurry_around" or st == "dash_tree":
			ssp.visible = true
			var goal2: Vector2 = sq.get("goal_xz", fxz)
			if pdist < 4.6 and not p_sneak:
				sq["state"] = "alert"
				sq["timer"] = 0.25
				sq["spooked"] = true
			else:
				var to_g := goal2 - cur2
				var spd := 3.6 if st == "dash_tree" else 2.25
				var f_run := 2 if (int(floor(t * (12.0 if st == "dash_tree" else 9.0) + ph)) % 2 == 0) else 3
				ssp.region_rect = Rect2(float(f_run) * 192.0, 0.0, 192.0, 160.0)
				ssp.flip_h = (to_g.x < 0.0)
				ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
				var hop_y := absf(sin(t * 14.0 + ph)) * (0.14 if st == "dash_tree" else 0.08)
				if to_g.length() <= 0.24:
					if st == "dash_tree":
						var ntxz: Vector2 = sq.get("next_tree_xz", txz)
						sq["tree_xz"] = ntxz
						sq["forage_xz"] = goal2
						# Half the time after reaching a new tree, dash straight up its trunk!
						if randf() < 0.50:
							sq["state"] = "scamper"
						else:
							sq["state"] = "nibble"
							sq["timer"] = randf_range(3.2, 6.8)
					else:
						sq["forage_xz"] = goal2
						sq["state"] = "nibble"
						sq["timer"] = randf_range(2.8, 6.0)
					ssp.position = Vector3(goal2.x, _sample_ground_y(goal2.x, goal2.y) - 0.02, goal2.y)
				else:
					var step := to_g.normalized() * minf(to_g.length(), spd * delta)
					var nx := cur2.x + step.x; var nz := cur2.y + step.y
					ssp.position = Vector3(nx, _sample_ground_y(nx, nz) - 0.02 + hop_y, nz)
		elif st == "alert":
			ssp.region_rect = Rect2(192.0, 0.0, 192.0, 160.0)
			sq["timer"] = float(sq["timer"]) - delta
			if float(sq["timer"]) <= 0.0:
				sq["state"] = "scamper"
		elif st == "scamper":
			var to_t := txz - cur2
			var f_run := 2 if (int(floor(t * 13.0)) % 2 == 0) else 3
			ssp.region_rect = Rect2(float(f_run) * 192.0, 0.0, 192.0, 160.0)
			ssp.flip_h = (to_t.x < 0.0)
			if to_t.length() <= 0.22:
				sq["state"] = "climb"
				sq["climb_h"] = 0.0
			else:
				var step := to_t.normalized() * minf(to_t.length(), 4.2 * delta)
				var nx := cur2.x + step.x; var nz := cur2.y + step.y
				ssp.position = Vector3(nx, _sample_ground_y(nx, nz) - 0.02, nz)
		elif st == "climb":
			var ch_v := float(sq["climb_h"]) + 3.6 * delta
			sq["climb_h"] = ch_v
			var f_run := 2 if (int(floor(t * 14.0)) % 2 == 0) else 3
			ssp.region_rect = Rect2(float(f_run) * 192.0, 0.0, 192.0, 160.0)
			ssp.rotation_degrees = Vector3(-18.0, 0.0, 72.0 if not ssp.flip_h else -72.0)
			ssp.position = Vector3(txz.x, _sample_ground_y(txz.x, txz.y) + ch_v, txz.y + 0.18)
			if ch_v >= 2.85:
				ssp.visible = false
				sq["state"] = "hidden"
				sq["timer"] = randf_range(9.0, 15.0) if bool(sq.get("spooked", false)) else randf_range(3.5, 7.5)
		elif st == "hidden":
			ssp.visible = false
			sq["timer"] = float(sq["timer"]) - delta
			if float(sq["timer"]) <= 0.0 and (not bool(sq.get("spooked", false)) or p_xz.distance_to(txz) > 7.5):
				ssp.visible = true
				sq["climb_h"] = 2.75
				sq["state"] = "climb_down"
		elif st == "climb_down":
			ssp.visible = true
			var ch_d := float(sq["climb_h"]) - 3.0 * delta
			sq["climb_h"] = ch_d
			var f_run := 2 if (int(floor(t * 13.0)) % 2 == 0) else 3
			ssp.region_rect = Rect2(float(f_run) * 192.0, 0.0, 192.0, 160.0)
			ssp.rotation_degrees = Vector3(-18.0, 0.0, -72.0 if not ssp.flip_h else 72.0)
			ssp.position = Vector3(txz.x, _sample_ground_y(txz.x, txz.y) + maxf(0.0, ch_d), txz.y + 0.18)
			if ch_d <= 0.05:
				var ang_out := randf_range(0.0, TAU)
				sq["goal_xz"] = txz + Vector2(cos(ang_out) * 1.25, sin(ang_out) * 0.95)
				ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
				sq["state"] = "scurry_around"

	# 10. Sunning River Turtles (Route 2): bask peacefully (calm when sneaking!), dive plop with splash when approached fast!
	for tur in _ambient_turtles:
		var tsp: Sprite3D = tur["sprite"]
		if tsp == null or not is_instance_valid(tsp):
			continue
		var st := str(tur["state"])
		var bp: Vector3 = tur["bank_pos"]
		var wp: Vector3 = tur["water_pos"]
		var pdist := p_xz.distance_to(Vector2(bp.x, bp.z))
		if st == "sunning":
			tsp.visible = (GameState.time_of_day != "night")
			tsp.position = bp + Vector3(0.0, -0.02, 0.0)
			tsp.region_rect = Rect2(0.0, 0.0, 192.0, 160.0)
			if tsp.visible and pdist < 4.9 and not p_sneak:
				tur["state"] = "alert"
				tur["timer"] = 0.45
		elif st == "alert":
			tsp.region_rect = Rect2(192.0, 0.0, 192.0, 160.0)
			tur["timer"] = float(tur["timer"]) - delta
			if float(tur["timer"]) <= 0.0:
				tur["state"] = "diving"
				tur["dive_t"] = 0.0
		elif st == "diving":
			var dt_v := float(tur["dive_t"]) + delta / 0.48
			tur["dive_t"] = dt_v
			tsp.region_rect = Rect2(384.0, 0.0, 192.0, 160.0)
			var u := clampf(dt_v, 0.0, 1.0)
			var pos := bp.lerp(wp, u)
			pos.y += sin(u * PI) * 0.42
			tsp.position = pos
			if dt_v >= 1.0:
				tsp.visible = false
				_spawn_water_splash_ripple(Vector2(wp.x, wp.z), false, true)
				tur["state"] = "submerged"
				tur["timer"] = randf_range(12.0, 20.0)
		elif st == "submerged":
			tsp.visible = false
			tur["timer"] = float(tur["timer"]) - delta
			if float(tur["timer"]) <= 0.0 and pdist > 7.8:
				tur["state"] = "sunning"

func _spawn_raindrop_ring(pos_xz: Vector2) -> void:
	if _wildlife_root == null or _ambient_water_ripples.size() >= 18:
		return
	var r_mesh := TorusMesh.new()
	r_mesh.inner_radius = 0.14
	r_mesh.outer_radius = 0.175
	r_mesh.rings = 14
	r_mesh.ring_segments = 4
	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.90, 0.96, 1.0, 0.56)
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_mesh.material = r_mat
	var ring := MeshInstance3D.new()
	ring.mesh = r_mesh
	ring.position = Vector3(pos_xz.x, -0.495, pos_xz.y)
	ring.scale = Vector3(0.32, 0.20, 0.32)
	_wildlife_root.add_child(ring)
	_ambient_water_ripples.append({
		"ring": ring,
		"mat": r_mat,
		"drops": null,
		"age": 0.0,
		"dur": 0.62,
		"max_s": 1.65,
	})

# ==============================================================================
# LIVE HUNTING ENGINE: BOW AIMING, 3D ARROW STREAK & DEPLOYABLE BAITED TRAPS
# ==============================================================================
func _get_fauna_prey_id(f: Dictionary) -> String:
	var sp := str(f.get("species", "rabbit"))
	if sp == "deer":
		var v := str(f.get("variant", "buck"))
		if v == "ghost_stag": return "ghost_stag"
		if v == "doe": return "doe"
		return "buck"
	return sp

func _find_fauna_by_id(fid: String) -> Dictionary:
	for f in _woodland_fauna:
		if str(f.get("id", "")) == fid:
			return f
	return {}

func _try_hunt_woodland_fauna(fauna_id: String) -> void:
	if player == null or not is_instance_valid(player):
		return
	var f := _find_fauna_by_id(fauna_id)
	if f.is_empty() or str(f.get("state", "")) in ["hunted", "dying"] or bool(f.get("arrow_in_flight", false)):
		return
	var prey_id := _get_fauna_prey_id(f)
	var pmeta: Dictionary = GameState.HUNTING_PREY_DB.get(prey_id, {})
	var prey_nm := str(pmeta.get("name", "Wild Game"))
	var bow := GameState.get_equipped_hunting_bow()
	if bow.is_empty():
		var auto_b := GameState.auto_equip_belt_tool_for_kind("hunting_bow")
		if not auto_b.is_empty():
			bow = GameState.get_equipped_hunting_bow()
	if bow.is_empty():
		if GameState.get_best_hunting_bow().is_empty():
			hud.show_toast("You need a Hunting Bow & Arrows to hunt %s! (Sneak with Ctrl/C to approach closely.)" % prey_nm)
		else:
			var belt_tip := " (or buy a Tool Belt from Outfitter Galen for quick-switching!)" if GameState.tool_belt_capacity <= 0 else " or pin it to your Tool Belt!"
			hud.show_toast("Equip your Hunting Bow from Bag -> Tools first%s" % belt_tip)
		return
	if _mill_active:
		_stop_windmill_milling()
	var bow_id_eq := str(bow["id"])
	var need_sync := (GameState.active_tool_id != bow_id_eq)
	if GameState.tool_belt_capacity > 0:
		var belt_idx := GameState.get_tool_belt_slot_for_item(bow_id_eq)
		if belt_idx >= 0 and belt_idx < GameState.tool_belt_capacity and GameState.tool_belt[belt_idx] != bow_id_eq:
			GameState.tool_belt[belt_idx] = bow_id_eq
			need_sync = true
	if need_sync:
		GameState.active_tool_id = bow_id_eq
		GameState.save_game()
		GameState.state_changed.emit()
	var arrow := GameState.get_active_arrow()
	if arrow.is_empty():
		hud.show_toast("Out of usable Hunting Arrows! Load arrows into your quiver from your Bag.")
		return
	var hu_unlocked := bool(GameState.skills.get("hunting", {}).get("unlocked", false))
	var dain_stg := int(GameState.flags.get("dain_hunt_stage", 0))
	if not hu_unlocked:
		if dain_stg == 1:
			if prey_id != "rabbit":
				hud.show_toast("Hunt 1 Meadow Rabbit first and bring its Rabbit Pelt back to Huntsman Dain to unlock full Hunting!")
				return
		elif dain_stg == 2:
			hud.show_toast("You already have the Rabbit Pelt — return to Huntsman Dain at the NE Hunters' Camp to unlock Hunting!")
			return
		else:
			hud.show_toast("Visit Huntsman Dain at the NE Hunters' Camp in Whispering Timberland to unlock Hunting!")
			return
	var hu_lvl := int(GameState.skills.get("hunting", {}).get("level", 1))
	var req_l := int(pmeta.get("min_level", 1))
	if hu_lvl < req_l:
		hud.show_toast("Hunting %s requires Hunting Level %d (currently Lv.%d)!" % [prey_nm, req_l, hu_lvl])
		return
	var p_xz := Vector2(player.global_position.x, player.global_position.z)
	var f_xz: Vector2 = f["pos"]
	var max_r := GameState.get_effective_bow_range(str(f.get("species", "")))
	if p_xz.distance_to(f_xz) > max_r + 1.0:
		hud.show_toast("%s is out of %s range (%.0fm) — move closer!" % [prey_nm, str(bow["name"]), max_r])
		return
	if player.has_method("has_clear_shot_los") and not player.has_clear_shot_los(p_xz, f_xz):
		hud.show_toast("An obstacle blocks your shot — move around to a clear line of sight!")
		return
	var target_3d := Vector3(f_xz.x, _sample_ground_y(f_xz.x, f_xz.y) + 0.60, f_xz.y)
	player.set_bow_aim_stance(true, target_3d)
	_hunting_target_fauna = f
	_hunting_aim_origin_xz = p_xz
	if GameState.HUNTING_USE_TIMING_BAR:
		var aim_prof := GameState.get_hunting_aim_profile(bool(player.get("is_sneaking")))
		hud.open_hunting_aim_bar(fauna_id, prey_nm, str(bow["name"]), str(arrow["name"]), float(aim_prof["speed"]), float(aim_prof["hit_half"]), float(aim_prof["crit_half"]))
		_position_hunting_aim_bar_under_player()
	else:
		# Auto-Draw Percentage Mode: brief smooth 0.50s bow draw tracking the animal, then loose automatically!
		_hunting_auto_draw_uid = fauna_id
		_hunting_auto_draw_t = 0.50

func _pick_random_route_fauna_spot(fallback_xz: Vector2, avoid_player_xz: Vector2) -> Vector2:
	var bmin := Vector2(-42.0, -40.0)
	var bmax := Vector2(42.0, 40.0)
	if player != null and is_instance_valid(player):
		bmin = player.world_bounds_min + Vector2(5.5, 5.5)
		bmax = player.world_bounds_max - Vector2(5.5, 5.5)
	for _try in range(60):
		var cand := Vector2(randf_range(bmin.x, bmax.x), randf_range(bmin.y, bmax.y))
		if _is_sunmeadow_village() and not _is_sunmeadow_wooded_xz(cand):
			continue
		if avoid_player_xz.x < 9000.0 and cand.distance_to(avoid_player_xz) < 11.5:
			continue
		if pathfinder != null:
			if pathfinder.has_method("is_river_water") and bool(pathfinder.is_river_water(cand.x, cand.y)):
				continue
			if pathfinder.has_method("is_blocked_xz") and bool(pathfinder.is_blocked_xz(cand.x, cand.y)):
				continue
		# Avoid overlapping another animal's current spot or cabin doors
		var too_close := false
		for other_f in _woodland_fauna:
			if not (str(other_f.get("state", "")) in ["hunted", "dying"]):
				var oxz: Vector2 = other_f.get("pos", Vector2.ZERO)
				if cand.distance_to(oxz) < 5.0:
					too_close = true
					break
		if too_close:
			continue
		return cand
	return fallback_xz

func _position_hunting_aim_bar_under_player() -> void:
	if hud == null or player == null or not is_instance_valid(player):
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and hud.has_method("update_hunting_aim_screen_pos"):
		var sp := cam.unproject_position(player.global_position)
		hud.update_hunting_aim_screen_pos(sp)

func _on_hunting_aim_cancelled() -> void:
	_hunting_target_fauna = {}
	_hunting_auto_draw_t = 0.0
	_hunting_auto_draw_uid = ""
	if player != null and is_instance_valid(player) and player.has_method("set_bow_aim_stance"):
		player.set_bow_aim_stance(false)

func _update_hunting_aim_watch(delta: float) -> void:
	# 1. Handle Auto-Draw Percentage Mode (0.50s crisp bow draw -> automatic loose!)
	if _hunting_auto_draw_t > 0.0:
		if player == null or not is_instance_valid(player) or hud == null or hud._battle_active:
			_on_hunting_aim_cancelled()
			return
		var p_xz_a := Vector2(player.global_position.x, player.global_position.z)
		if p_xz_a.distance_to(_hunting_aim_origin_xz) > 0.95 or _hunting_target_fauna.is_empty() or str(_hunting_target_fauna.get("state", "")) in ["hunted", "dying"]:
			_on_hunting_aim_cancelled()
			return
		var f_xz_a: Vector2 = _hunting_target_fauna.get("pos", Vector2.ZERO)
		player.face_toward_xz(f_xz_a)
		if player._hero_model != null and player._hero_model.has_method("set_bow_aim_pose"):
			player._hero_model._bow_aim_target = Vector3(f_xz_a.x, _sample_ground_y(f_xz_a.x, f_xz_a.y) + 0.60, f_xz_a.y)
		_hunting_auto_draw_t -= delta
		if _hunting_auto_draw_t <= 0.0:
			var uid_fire := _hunting_auto_draw_uid
			_hunting_auto_draw_uid = ""
			_hunting_auto_draw_t = 0.0
			_on_hunting_shot_released(uid_fire, -1.0)
		return
	if hud == null or not hud._hunt_aim_active:
		return
	if player == null or not is_instance_valid(player):
		hud.close_hunting_aim_bar(true)
		return
	# Auto-close Aim Bar immediately if player walks away, enters battle, or target escapes out of range!
	var p_xz := Vector2(player.global_position.x, player.global_position.z)
	if hud._battle_active or p_xz.distance_to(_hunting_aim_origin_xz) > 1.15:
		hud.close_hunting_aim_bar(true)
		return
	if _hunting_target_fauna.is_empty() or str(_hunting_target_fauna.get("state", "")) in ["hunted", "dying"]:
		hud.close_hunting_aim_bar(true)
		return
	var max_r := GameState.get_effective_bow_range(str(_hunting_target_fauna.get("species", ""))) + 2.5
	var f_xz: Vector2 = _hunting_target_fauna.get("pos", Vector2.ZERO)
	if p_xz.distance_to(f_xz) > max_r:
		hud.close_hunting_aim_bar(true)
		hud.show_toast("Your target slipped out of bow range!")
		return
	if player.has_method("has_clear_shot_los") and not player.has_clear_shot_los(p_xz, f_xz):
		hud.close_hunting_aim_bar(true)
		hud.show_toast("Your target moved behind cover — clear line of sight lost!")
		return
	# Keep hero facing & aiming cleanly at the target while tracking it, and keep the sleek bar anchored under the hero!
	player.face_toward_xz(f_xz)
	if player._hero_model != null and player._hero_model.has_method("set_bow_aim_pose"):
		player._hero_model._bow_aim_target = Vector3(f_xz.x, _sample_ground_y(f_xz.x, f_xz.y) + 0.60, f_xz.y)
	_position_hunting_aim_bar_under_player()

func _get_fauna_hit_height(f: Dictionary) -> float:
	var sp := str(f.get("species", "deer"))
	if sp == "rabbit":
		return 0.28
	elif sp == "boar":
		return 0.46
	elif sp == "wolf":
		return 0.54
	elif sp == "bear":
		return 0.84
	elif str(f.get("variant", "")) == "ghost_stag":
		return 0.82
	return 0.68

func _spawn_arrow_impact_burst(pos: Vector3, is_crit: bool) -> void:
	var burst := Node3D.new()
	burst.position = pos
	add_child(burst)
	var col := Color(1.0, 0.88, 0.36, 0.96) if is_crit else Color(1.0, 0.96, 0.84, 0.90)
	var count := 7 if is_crit else 4
	var tw := create_tween()
	for i in range(count):
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.065 if is_crit else 0.048
		sm.height = sm.radius * 2.0
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 1.6 if is_crit else 0.9
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.mesh = sm
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		burst.add_child(m)
		var ang := (TAU / float(count)) * float(i) + randf_range(-0.25, 0.25)
		var dist := randf_range(0.32, 0.62) if is_crit else randf_range(0.22, 0.42)
		var tgt := Vector3(cos(ang) * dist, randf_range(0.10, 0.36), sin(ang) * dist)
		tw.parallel().tween_property(m, "position", tgt, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "scale", Vector3.ONE * 0.1, 0.22)
		tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.tween_callback(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)

func _spawn_hunting_arrow_fx(from_pos: Vector3, to_pos: Vector3, is_crit: bool, did_hit: bool = true, arrow_id: String = "", track_holder: Node3D = null, hit_h: float = 0.58, on_impact: Callable = Callable()) -> void:
	var aid := arrow_id
	if aid.is_empty():
		var cur_a := GameState.get_active_arrow()
		aid = str(cur_a.get("id", "flint_arrows"))
	var arrow_root := Node3D.new()
	var atex := GameState.load_crisp_tex("res://assets/sprites/bow_arrows/arrow-%s.png" % aid)
	if atex == null:
		atex = GameState.load_crisp_tex("res://assets/sprites/bow_arrows/arrow-flint_arrows.png")
	if atex != null:
		# Twin co-axial hand-painted arrow planes rolled around the shaft (X before Y=90) so ONE single arrow
		# looks crisp & solid from every top-down/isometric angle (never crossed!).
		for rot_x_deg: float in [0.0, 90.0]:
			var sp := Sprite3D.new()
			sp.texture = atex
			sp.centered = true
			sp.pixel_size = 0.96 / 368.0
			sp.shaded = false
			sp.double_sided = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.alpha_scissor_threshold = 0.25
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			sp.modulate = Color(1.18, 1.12, 0.85, 1.0) if is_crit else Color(1.0, 1.0, 1.0, 1.0)
			# arrow-*.png points +X right; roll around X first (stays co-axial along +X), then Y +90 points +X along -Z!
			sp.rotation_degrees = Vector3(rot_x_deg, 90.0, 0.0)
			arrow_root.add_child(sp)
	add_child(arrow_root)
	var dest := to_pos
	if not did_hit:
		# On a MISS, arrow sails wide past the animal & sticks quivering into the ground!
		var miss_dir := (to_pos - from_pos)
		miss_dir.y = 0.0
		if miss_dir.length_squared() < 0.01:
			miss_dir = Vector3(1.0, 0.0, 0.0)
		miss_dir = miss_dir.normalized()
		var side := Vector3(-miss_dir.z, 0.0, miss_dir.x) * (1.8 if randf() < 0.5 else -1.8)
		var miss_p := to_pos + miss_dir * 2.4 + side
		dest = Vector3(miss_p.x, _sample_ground_y(miss_p.x, miss_p.z) + 0.18, miss_p.z)
	arrow_root.global_position = from_pos
	arrow_root.look_at(dest, Vector3.UP)
	var flight_s := clampf(from_pos.distance_to(dest) / 26.0, 0.16, 0.36)
	var arc_h := clampf(from_pos.distance_to(dest) * 0.055, 0.22, 0.78)
	var tw := create_tween()
	tw.tween_method(func(u: float):
		if not is_instance_valid(arrow_root):
			return
		var live_dest := dest
		if did_hit and track_holder != null and is_instance_valid(track_holder):
			live_dest = track_holder.global_position + Vector3(0.0, hit_h, 0.0)
		var live_mid := from_pos.lerp(live_dest, 0.5) + Vector3(0.0, arc_h, 0.0)
		var p1 := from_pos.lerp(live_mid, u)
		var p2 := live_mid.lerp(live_dest, u)
		var cur := p1.lerp(p2, u)
		var next_u := minf(1.0, u + 0.04)
		var np := from_pos.lerp(live_mid, next_u).lerp(live_mid.lerp(live_dest, next_u), next_u)
		arrow_root.global_position = cur
		if cur.distance_squared_to(np) > 0.0001:
			arrow_root.look_at(np, Vector3.UP)
	, 0.0, 1.0, flight_s)
	if did_hit:
		tw.tween_callback(func():
			if on_impact.is_valid():
				on_impact.call(arrow_root)
			else:
				if is_instance_valid(arrow_root):
					arrow_root.queue_free()
		)
	else:
		# Trigger miss reaction right as the arrow lands past the animal, then leave arrow quivering briefly in grass!
		tw.tween_callback(func():
			if on_impact.is_valid():
				on_impact.call(arrow_root)
		)
		tw.tween_interval(2.4)
		tw.tween_callback(func():
			if is_instance_valid(arrow_root):
				arrow_root.queue_free()
		)

func _on_hunting_shot_released(prey_uid: String, aim_quality: float) -> void:
	_hunting_target_fauna = {}
	var f := _find_fauna_by_id(prey_uid)
	if f.is_empty() or str(f.get("state", "")) in ["hunted", "dying"] or bool(f.get("arrow_in_flight", false)):
		if player != null and is_instance_valid(player) and player.has_method("set_bow_aim_stance"):
			player.set_bow_aim_stance(false)
		return
	var prey_id := _get_fauna_prey_id(f)
	var is_sneak := (player != null and is_instance_valid(player) and bool(player.get("is_sneaking")))
	var res := GameState.resolve_hunting_bow_shot(prey_id, aim_quality, is_sneak)
	if not bool(res.get("ok", false)):
		if player != null and is_instance_valid(player) and player.has_method("set_bow_aim_stance"):
			player.set_bow_aim_stance(false)
		hud.show_toast(str(res.get("msg", "Shot failed.")))
		return
	var p_pos: Vector3 = player.get_bow_release_world_pos() if (player != null and is_instance_valid(player) and player.has_method("get_bow_release_world_pos")) else (player.global_position + Vector3(0.0, 1.48, 0.0))
	var f_xz: Vector2 = f["pos"]
	var hit_h := _get_fauna_hit_height(f)
	var t_pos := Vector3(f_xz.x, _sample_ground_y(f_xz.x, f_xz.y) + hit_h, f_xz.y)
	var did_hit := bool(res.get("hit", false))
	var is_crit := bool(res.get("crit", false))
	var holder: Node3D = f.get("node", null)
	if player != null and is_instance_valid(player) and player.has_method("trigger_bow_release_anim"):
		player.trigger_bow_release_anim()
	AudioManager.bow_release(is_crit)
	f["arrow_in_flight"] = true

	var on_impact := func(arrow_node: Node3D):
		f["arrow_in_flight"] = false
		if str(f.get("state", "")) in ["hunted", "dying"]:
			if did_hit and is_instance_valid(arrow_node):
				arrow_node.queue_free()
			return
		var live_xz: Vector2 = f.get("pos", f_xz)
		var p_xz_now := Vector2(player.global_position.x, player.global_position.z) if (player != null and is_instance_valid(player)) else Vector2(p_pos.x, p_pos.z)
		if not did_hit:
			var pct_n := int(res.get("hit_chance_pct", 66))
			if GameState.HUNTING_USE_TIMING_BAR:
				hud.show_toast("Missed! Arrow flew wide — %s bolted! (Release in the green or gold zone!)" % str(res["prey_name"]))
			else:
				hud.show_toast("Missed %s (%d%% accuracy) — arrow flew wide! Chase it down & shoot again!" % [str(res["prey_name"]), pct_n])
			f["flee_cd"] = 0.0
			var esc := _pick_safe_fauna_target(live_xz, f["home"], 22.0, p_xz_now)
			f["state"] = "flee"
			_fauna_set_path(f, esc, p_xz_now)
			f["home"] = esc
			f["timer"] = 4.6
			return

		# EXACT ARROW IMPACT MOMENT: play strike SFX, spark burst, hit-flash, THEN fall/flee!
		AudioManager.arrow_hit(is_crit)
		var impact_pt := (holder.global_position + Vector3(0.0, hit_h, 0.0)) if (holder != null and is_instance_valid(holder)) else Vector3(live_xz.x, _sample_ground_y(live_xz.x, live_xz.y) + hit_h, live_xz.y)
		_spawn_arrow_impact_burst(impact_pt, is_crit)
		var sp_node: Sprite3D = f.get("sprite", null)
		var orig_mod := sp_node.modulate if (sp_node != null and is_instance_valid(sp_node)) else Color.WHITE
		if sp_node != null and is_instance_valid(sp_node):
			sp_node.modulate = Color(1.65, 1.45, 1.15, 1.0) if is_crit else Color(1.42, 1.32, 1.20, 1.0)

		var dmg := int(res["damage"])
		var rem_hp := int(f.get("hunt_hp", 20)) - dmg
		f["hunt_hp"] = rem_hp
		_update_fauna_hp_bar(f)
		if rem_hp <= 0:
			# Keep animal VISIBLE in "dying" state while arrow sticks briefly, animal tips over & fades, THEN drop loot!
			f["state"] = "dying"
			_update_fauna_hp_bar(f)
			var drop_xz := _find_safe_loot_drop_xz(live_xz)
			var rolled_loot := GameState.roll_hunting_prey_loot(prey_id, is_crit, str(res.get("arrow_id", "")))
			# Rare World Book Drop inside Hunting Loot Bags (1 in 150 for Orin's quest tome / 1 in 100 rare book!)
			var hunt_book := GameState.roll_world_book_drop("hunting")
			if not hunt_book.is_empty():
				var h_items: Array = rolled_loot.get("items", [])
				h_items.append({"id": hunt_book, "qty": 1, "label": str(GameState.BOOKS_DB.get(hunt_book, {}).get("title", "Rare Tome"))})
				rolled_loot["items"] = h_items
			var crit_tag := "★ BULLSEYE! " if is_crit else ""
			var kill_xp := GameState.claim_hunting_kill_xp(rolled_loot)
			if kill_xp > 0:
				hud.show_toast("%s%s downed! (+%d Hunting XP) — Click the Loot Bag on the ground to harvest!" % [crit_tag, str(rolled_loot["prey_name"]), kill_xp])
			else:
				hud.show_toast("%s%s went down! Walk over and click the Loot Bag on the ground to harvest!" % [crit_tag, str(rolled_loot["prey_name"])])
			if holder != null and is_instance_valid(holder):
				var orig_rot := holder.rotation_degrees
				var ftw := create_tween()
				# Brief 0.08s hit-stop flash so the player clearly sees the arrow stuck in the animal!
				ftw.tween_interval(0.08)
				if sp_node != null and is_instance_valid(sp_node):
					ftw.tween_property(sp_node, "modulate", orig_mod, 0.08)
				ftw.tween_property(holder, "rotation_degrees:z", 78.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				if sp_node != null and is_instance_valid(sp_node):
					ftw.parallel().tween_property(sp_node, "modulate:a", 0.0, 0.36)
				if is_instance_valid(arrow_node):
					for ch in arrow_node.get_children():
						if ch is Sprite3D:
							ftw.parallel().tween_property(ch, "modulate:a", 0.0, 0.32)
				ftw.tween_callback(func():
					if is_instance_valid(arrow_node):
						arrow_node.queue_free()
					if is_instance_valid(holder):
						holder.visible = false
						holder.rotation_degrees = orig_rot
					if sp_node != null and is_instance_valid(sp_node):
						sp_node.modulate = Color(orig_mod.r, orig_mod.g, orig_mod.b, 1.0)
					f["state"] = "hunted"
					f["respawn_t"] = (randf_range(120.0, 185.0) if bool(f.get("village_rare_deer", false)) else (150.0 if str(f.get("variant", "")) == "ghost_stag" else 55.0))
					_spawn_hunting_loot_bag(drop_xz, rolled_loot)
				)
			else:
				if is_instance_valid(arrow_node):
					arrow_node.queue_free()
				f["state"] = "hunted"
				f["respawn_t"] = (randf_range(120.0, 185.0) if bool(f.get("village_rare_deer", false)) else (150.0 if str(f.get("variant", "")) == "ghost_stag" else 55.0))
				_spawn_hunting_loot_bag(drop_xz, rolled_loot)
		else:
			if sp_node != null and is_instance_valid(sp_node):
				var htw := create_tween()
				htw.tween_interval(0.09)
				htw.tween_property(sp_node, "modulate", orig_mod, 0.12)
			if is_instance_valid(arrow_node):
				var atw := create_tween()
				atw.tween_interval(0.14)
				atw.tween_callback(func():
					if is_instance_valid(arrow_node):
						arrow_node.queue_free()
				)
			var defl_note := " (Need higher-tier arrows to pierce hide!)" if bool(res.get("deflected", false)) else ""
			var sp_now := str(f.get("species", ""))
			var shot_dist := p_xz_now.distance_to(live_xz)
			# Predators (Boar, Wolf, Bear) can turn & CHARGE when wounded — closer shots trigger charges much more often!
			var is_pred := sp_now in ["boar", "wolf", "bear"]
			var charge_odds := 0.0
			if is_pred:
				if shot_dist <= 11.5:
					charge_odds = 0.92
				elif shot_dist <= 16.5:
					charge_odds = 0.55 if (sp_now == "bear" or sp_now == "boar") else 0.45
				else:
					charge_odds = 0.18
			if is_pred and (str(f.get("state", "")) == "charge" or randf() < charge_odds):
				f["state"] = "charge"
				f["charge_timer"] = 8.0
				f["attack_cd"] = maxf(0.22, float(f.get("attack_cd", 0.0)))
				f["track_dist"] = 0.0
				_spawn_hunting_track_print(live_xz, (p_xz_now - live_xz).normalized(), sp_now)
				_update_fauna_hp_bar(f)
				AudioManager.encounter()
				hud.show_toast("Hit %s for %d dmg (%d HP left)%s — IT'S CHARGING! Run back or shoot!" % [str(res["prey_name"]), dmg, rem_hp, defl_note])
			else:
				hud.show_toast("Hit %s for %d dmg (%d HP left)%s — follow its tracks!" % [str(res["prey_name"]), dmg, rem_hp, defl_note])
				var esc2 := _pick_safe_fauna_target(live_xz, f["home"], 20.0, p_xz_now)
				f["state"] = "flee"
				f["track_dist"] = 0.0
				_spawn_hunting_track_print(live_xz, (esc2 - live_xz).normalized(), sp_now)
				_fauna_set_path(f, esc2, p_xz_now)
				f["home"] = esc2
				f["timer"] = 4.5
				_update_fauna_hp_bar(f)

	_spawn_hunting_arrow_fx(p_pos, t_pos, is_crit, did_hit, str(res.get("arrow_id", "")), holder, hit_h, on_impact)

func _get_fauna_bar_height(f: Dictionary) -> float:
	var sp := str(f.get("species", "deer"))
	if sp == "rabbit":
		return 0.78
	elif sp == "boar":
		return 1.12
	elif sp == "wolf":
		return 1.24
	elif sp == "bear":
		return 1.76
	elif str(f.get("variant", "")) == "ghost_stag":
		return 1.96
	return 1.68

func _ensure_fauna_hp_bar(f: Dictionary) -> void:
	if f.has("hp_bar_root") and is_instance_valid(f["hp_bar_root"]):
		return
	var holder: Node3D = f.get("node", null)
	if holder == null or not is_instance_valid(holder):
		return
	var bar_root := Node3D.new()
	bar_root.name = "HuntingHPBar"
	bar_root.position = Vector3(0.0, _get_fauna_bar_height(f), 0.0)
	bar_root.visible = false
	holder.add_child(bar_root)

	var bg_m := MeshInstance3D.new()
	var bg_q := QuadMesh.new()
	bg_q.size = Vector2(1.06, 0.16)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.10, 0.07, 0.06, 0.90)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.no_depth_test = true
	bg_m.mesh = bg_q
	bg_m.material_override = bg_mat
	bg_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_root.add_child(bg_m)

	var fill_m := MeshInstance3D.new()
	var fill_q := QuadMesh.new()
	fill_q.size = Vector2(0.98, 0.10)
	var fill_mat := StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.32, 0.86, 0.34, 0.98)
	fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_mat.no_depth_test = true
	fill_m.mesh = fill_q
	fill_m.material_override = fill_mat
	fill_m.position = Vector3(0.0, 0.0, 0.01)
	fill_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_root.add_child(fill_m)

	var alert_lbl := Label3D.new()
	alert_lbl.text = "!"
	alert_lbl.font_size = 56
	alert_lbl.pixel_size = 0.0082
	alert_lbl.modulate = Color(1.0, 0.24, 0.18, 1.0)
	alert_lbl.outline_modulate = Color(0.16, 0.03, 0.03, 1.0)
	alert_lbl.outline_size = 10
	alert_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alert_lbl.no_depth_test = true
	alert_lbl.position = Vector3(0.0, 0.32, 0.0)
	alert_lbl.visible = false
	bar_root.add_child(alert_lbl)

	f["hp_bar_root"] = bar_root
	f["hp_fill_mesh"] = fill_m
	f["hp_fill_mat"] = fill_mat
	f["hp_alert_lbl"] = alert_lbl

func _update_fauna_hp_bar(f: Dictionary) -> void:
	var max_hp := maxi(1, int(f.get("max_hp", 20)))
	var cur_hp := int(f.get("hunt_hp", max_hp))
	var st := str(f.get("state", ""))
	var should_show := not (st in ["hunted", "dying"]) and (cur_hp > 0) and (cur_hp < max_hp or st == "charge")
	if not should_show:
		if f.has("hp_bar_root") and is_instance_valid(f["hp_bar_root"]):
			(f["hp_bar_root"] as Node3D).visible = false
		return
	_ensure_fauna_hp_bar(f)
	var bar_root: Node3D = f.get("hp_bar_root", null)
	if bar_root == null or not is_instance_valid(bar_root):
		return
	bar_root.visible = true
	var ratio := clampf(float(cur_hp) / float(max_hp), 0.04, 1.0)
	var fill_m: MeshInstance3D = f.get("hp_fill_mesh", null)
	var fill_mat: StandardMaterial3D = f.get("hp_fill_mat", null)
	if fill_m != null and is_instance_valid(fill_m):
		fill_m.scale.x = ratio
		fill_m.position.x = -(1.0 - ratio) * 0.49
	if fill_mat != null:
		if ratio > 0.55:
			fill_mat.albedo_color = Color(0.32, 0.86, 0.36, 0.98)
		elif ratio > 0.28:
			fill_mat.albedo_color = Color(0.96, 0.74, 0.20, 0.98)
		else:
			fill_mat.albedo_color = Color(0.94, 0.24, 0.20, 0.98)
	var alert_lbl: Label3D = f.get("hp_alert_lbl", null)
	if alert_lbl != null and is_instance_valid(alert_lbl):
		alert_lbl.visible = (st == "charge")

func _get_pawprint_tex() -> ImageTexture:
	if _hunt_paw_tex != null:
		return _hunt_paw_tex
	var w := 128
	var h := 76
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.28, 0.18, 0.10, 0.0))
	var paws: Array[Vector2] = [
		Vector2(22.0, 26.0),
		Vector2(52.0, 48.0),
		Vector2(82.0, 25.0),
		Vector2(108.0, 46.0),
	]
	for py in range(h):
		for px in range(w):
			var a := 0.0
			for c: Vector2 in paws:
				# Central heel pad
				var mx := (float(px) - (c.x - 2.5)) / 5.4
				var my := (float(py) - c.y) / 4.8
				var md := sqrt(mx * mx + my * my)
				if md < 1.0:
					a = maxf(a, (1.0 - smoothstep(0.45, 1.0, md)) * 0.94)
				# 4 distinct forward toe pads
				for toff: Vector2 in [Vector2(4.5, -5.0), Vector2(6.8, -1.8), Vector2(6.8, 1.8), Vector2(4.5, 5.0)]:
					var tx := (float(px) - (c.x + toff.x)) / 2.6
					var ty := (float(py) - (c.y + toff.y)) / 2.2
					var td := sqrt(tx * tx + ty * ty)
					if td < 1.0:
						a = maxf(a, (1.0 - smoothstep(0.42, 1.0, td)) * 0.92)
				# Subtle pressed soil scuff around paw
				var rx := (float(px) - c.x) / 11.0
				var ry := (float(py) - c.y) / 9.2
				var rd := sqrt(rx * rx + ry * ry)
				if rd < 1.0:
					a = maxf(a, (1.0 - smoothstep(0.32, 1.0, rd)) * 0.24)
			if a > 0.01:
				img.set_pixel(px, py, Color(1.0, 1.0, 1.0, clampf(a, 0.0, 1.0)))
	_hunt_paw_tex = ImageTexture.create_from_image(img)
	return _hunt_paw_tex

func _spawn_hunting_track_print(pos_xz: Vector2, move_dir: Vector2, species: String) -> void:
	if _hunting_track_prints.size() >= 64:
		var old_d: Dictionary = _hunting_track_prints.pop_front()
		var old_n: Node3D = old_d.get("node", null)
		if old_n != null and is_instance_valid(old_n):
			old_n.queue_free()
	var is_hoof := (species == "deer" or species == "boar")
	if is_hoof and _hunt_hoof_tex == null:
		_hunt_hoof_tex = _get_deer_hoofprint_tex()
	var tex: ImageTexture = _hunt_hoof_tex if is_hoof else _get_pawprint_tex()
	var pm := PlaneMesh.new()
	if species == "rabbit":
		pm.size = Vector2(1.05, 0.62)
	elif species == "bear":
		pm.size = Vector2(2.20, 1.32)
	elif species == "boar":
		pm.size = Vector2(1.55, 0.92)
	else:
		pm.size = Vector2(1.85, 1.05)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = Color(0.16, 0.10, 0.05, 0.62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = mat
	mi.position = Vector3(pos_xz.x, _sample_ground_y(pos_xz.x, pos_xz.y) + 0.032, pos_xz.y)
	var yaw := atan2(-move_dir.y, move_dir.x)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_hunting_track_prints.append({"node": mi, "mat": mat, "age": 0.0, "max_age": 28.0})

func _update_hunting_track_prints(delta: float) -> void:
	if _hunting_track_prints.is_empty():
		return
	for i in range(_hunting_track_prints.size() - 1, -1, -1):
		var tr: Dictionary = _hunting_track_prints[i]
		var age := float(tr.get("age", 0.0)) + delta
		var max_a := float(tr.get("max_age", 28.0))
		tr["age"] = age
		var nd: Node3D = tr.get("node", null)
		var mat: StandardMaterial3D = tr.get("mat", null)
		if age >= max_a or nd == null or not is_instance_valid(nd):
			if nd != null and is_instance_valid(nd):
				nd.queue_free()
			_hunting_track_prints.remove_at(i)
		elif mat != null and age > max_a - 8.0:
			var frac := clampf((max_a - age) / 8.0, 0.0, 1.0)
			mat.albedo_color.a = 0.62 * frac

func _on_predator_strike_player(f: Dictionary) -> void:
	if _hunter_knockout_active or player == null or not is_instance_valid(player):
		return
	var sp := str(f.get("species", "boar"))
	var prey_id := _get_fauna_prey_id(f)
	var pred_name := str(GameState.HUNTING_PREY_DB.get(prey_id, {}).get("name", "Wild Predator"))
	var heart_dmg := 2 if sp == "bear" else 1
	GameState.hunter_vitality = maxi(0, GameState.hunter_vitality - heart_dmg)
	_hunter_invuln_t = 1.85
	_hunter_regen_t = 14.0
	f["attack_cd"] = 1.95
	AudioManager.hit(true, "impact")
	if hud != null:
		hud.flash_hunter_damage()
	# Gentle knockback away from predator so you never get stuck overlapping
	var f_xz: Vector2 = f["pos"]
	var p_xz := Vector2(player.global_position.x, player.global_position.z)
	var push_dir := (p_xz - f_xz).normalized()
	if push_dir.length_squared() < 0.01:
		push_dir = Vector2(0.0, 1.0)
	var dest_xz := p_xz + push_dir * 1.45
	if pathfinder == null or not pathfinder.has_method("is_river_water") or not pathfinder.is_river_water(dest_xz.x, dest_xz.y):
		player.global_position.x = dest_xz.x
		player.global_position.z = dest_xz.y
	if GameState.hunter_vitality <= 0:
		_trigger_hunter_knockout(pred_name)
	else:
		if hud != null:
			hud.show_toast("%s struck you! (-%d Heart • %d/%d Vitality left — run back or eat cooked food!)" % [pred_name, heart_dmg, GameState.hunter_vitality, GameState.HUNTER_MAX_VITALITY])

func _trigger_hunter_knockout(pred_name: String) -> void:
	if _hunter_knockout_active:
		return
	_hunter_knockout_active = true
	AudioManager.faint()
	# Calm all charging predators cleanly
	for f in _woodland_fauna:
		if str(f.get("state", "")) == "charge":
			f["state"] = "stand"
			f["timer"] = 3.5
			_update_fauna_hp_bar(f)
	if player != null and is_instance_valid(player):
		player.reset_navigation()
		player.input_locked = true
	var recover_cb := func():
		GameState.hunter_vitality = GameState.HUNTER_MAX_VITALITY
		_hunter_invuln_t = 2.0
		_hunter_regen_t = 0.0
		_hunter_knockout_active = false
		if _is_sunmeadow_village():
			if player != null and is_instance_valid(player):
				player.global_position = Vector3(10.0, _sample_ground_y(10.0, -12.2), -12.2)
				player.input_locked = false
			AudioManager.heal()
			if hud != null:
				hud.show_toast("Recovered safely at Sunmeadow Sanctuary! All your gear & loot are intact.")
		else:
			_zone_transitioning = false
			_transition_to_zone("sunmeadow_village", Vector3(10.0, 0.0, -12.2), "south")
	if hud != null:
		hud.play_hunter_knockout_fade(pred_name, recover_cb)
	else:
		recover_cb.call()

func _update_hunter_vitality(delta: float) -> void:
	if _hunter_invuln_t > 0.0:
		_hunter_invuln_t = maxf(0.0, _hunter_invuln_t - delta)
	var any_charging := false
	for f in _woodland_fauna:
		if str(f.get("state", "")) == "charge":
			any_charging = true
			break
	if any_charging:
		_hunter_regen_t = 14.0
	elif GameState.hunter_vitality < GameState.HUNTER_MAX_VITALITY and not _hunter_knockout_active:
		if _hunter_regen_t <= 0.0:
			_hunter_regen_t = 14.0
		_hunter_regen_t -= delta
		if _hunter_regen_t <= 0.0:
			GameState.restore_hunter_vitality(1)
			AudioManager.heal()
			_hunter_regen_t = 14.0 if GameState.hunter_vitality < GameState.HUNTER_MAX_VITALITY else 0.0
	if hud != null and hud.has_method("update_hunter_vitality_ui"):
		hud.update_hunter_vitality_ui(GameState.hunter_vitality, GameState.HUNTER_MAX_VITALITY, any_charging, _hunter_regen_t)

func _is_loot_drop_spot_clear(pt: Vector2) -> bool:
	if pathfinder != null:
		if pathfinder.has_method("is_river_water") and bool(pathfinder.is_river_water(pt.x, pt.y)):
			return false
		if pathfinder.has_method("is_blocked_xz") and bool(pathfinder.is_blocked_xz(pt.x, pt.y)):
			return false
	# Keep clear of every tree, harvestable mushroom/herb, mining rock, door, or another loot bag!
	if player != null and is_instance_valid(player):
		for obj in player.interactables:
			var k := str(obj.get("kind", ""))
			if k in ["timber_tree", "harvest_node", "mining_vein", "door", "cooking_fire", "hunting_loot_bag", "garrick_woodpile"]:
				var oxz: Vector2 = obj.get("pos_xz", Vector2(9999.0, 9999.0))
				var min_sep := 2.4 if k == "door" else 1.55
				if pt.distance_to(oxz) < min_sep:
					return false
	# Also ensure we do not drop inside or directly behind a cabin/building/tree collider (check both inside & south occlusion cone!)
	var w3d := get_world_3d()
	if w3d != null and w3d.direct_space_state != null:
		var gy := _sample_ground_y(pt.x, pt.y)
		for sx_off: float in [0.0, -0.8, 0.8]:
			var q_south := PhysicsRayQueryParameters3D.create(
				Vector3(pt.x + sx_off, gy + 1.2, pt.y - 0.1),
				Vector3(pt.x + sx_off, gy + 1.2, pt.y + 5.6)
			)
			q_south.collision_mask = 2
			q_south.hit_from_inside = true
			if not w3d.direct_space_state.intersect_ray(q_south).is_empty():
				return false
	return true

func _find_safe_loot_drop_xz(raw_xz: Vector2) -> Vector2:
	if _is_loot_drop_spot_clear(raw_xz):
		return raw_xz
	for rad: float in [1.4, 2.4, 3.6, 5.0]:
		for k in range(12):
			var ang := float(k) * (TAU / 12.0)
			var cand := raw_xz + Vector2(cos(ang), sin(ang)) * rad
			if _is_loot_drop_spot_clear(cand):
				return cand
	return raw_xz

func _get_loot_ring_tex() -> ImageTexture:
	if _loot_ring_tex != null:
		return _loot_ring_tex
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var r := Vector2(float(x) - c, float(y) - c).length() / c
			# Crisp bright golden highlight ring with soft outer glow halo!
			var core := exp(-pow((r - 0.72) / 0.075, 2.0))
			var halo := exp(-pow((r - 0.72) / 0.22, 2.0)) * 0.45
			var fill_in := maxf(0.0, 1.0 - r * 1.25) * 0.22
			var a := clampf(core + halo + fill_in, 0.0, 0.96)
			if a > 0.01:
				var col := Color(1.0, 0.96, 0.70, a) if core > 0.45 else Color(1.0, 0.80, 0.24, a)
				img.set_pixel(x, y, col)
	_loot_ring_tex = ImageTexture.create_from_image(img)
	return _loot_ring_tex

func _get_loot_beam_tex() -> ImageTexture:
	if _loot_beam_tex != null:
		return _loot_beam_tex
	var w := 48; var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(h):
		var v := float(y) / float(h - 1) # 0=top (fades to 0), 1=bottom (bright golden base!)
		var vert := pow(v, 1.45) * clampf((1.0 - v) * 9.0, 0.0, 1.0)
		for x in range(w):
			var u := absf((float(x) / float(w - 1)) * 2.0 - 1.0)
			var horiz := exp(-pow(u / 0.34, 2.0))
			var a := clampf(vert * horiz * 0.62, 0.0, 0.68)
			if a > 0.008:
				img.set_pixel(x, y, Color(1.0, 0.90, 0.42, a))
	_loot_beam_tex = ImageTexture.create_from_image(img)
	return _loot_beam_tex

func _spawn_hunting_loot_bag(pos_xz: Vector2, loot_data: Dictionary) -> void:
	var bag_id := "hunt_bag_%d" % _hunting_loot_seq
	_hunting_loot_seq += 1
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var root_n := Node3D.new()
	root_n.name = "HuntingLootBag_%s" % bag_id
	root_n.position = Vector3(pos_xz.x, gy, pos_xz.y)
	add_child(root_n)

	# Soft grounded contact shadow underneath the hand-drawn leather satchel
	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(0.96, 0.64)
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex
		smat.albedo_color = Color(0.06, 0.08, 0.04, 0.72)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.022, 0.0)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_n.add_child(ao)

	# High-Visibility Pulsing Golden Ground Highlight Ring (impossible to lose in tall grass or woods!)
	var ring_m := MeshInstance3D.new()
	ring_m.name = "LootHighlightRing"
	var rpm := PlaneMesh.new(); rpm.size = Vector2(1.26, 1.26)
	ring_m.mesh = rpm
	var rmat := StandardMaterial3D.new()
	rmat.albedo_texture = _get_loot_ring_tex()
	rmat.albedo_color = Color(1.0, 0.90, 0.36, 0.92)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	rmat.no_depth_test = true
	rmat.render_priority = 8
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_m.material_override = rmat
	ring_m.position = Vector3(0.0, 0.045, 0.0)
	ring_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(ring_m)

	# Delicate Rising Golden RPG Loot Shimmer Pillar (guides your eye straight to every drop across the meadow!)
	var beam_sp := Sprite3D.new()
	beam_sp.name = "LootShimmerBeam"
	beam_sp.texture = _get_loot_beam_tex()
	beam_sp.centered = false
	beam_sp.pixel_size = 1.48 / 128.0
	beam_sp.offset = Vector2(-24.0, 0.0)
	beam_sp.position = Vector3(0.0, 0.05, 0.02)
	beam_sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	beam_sp.shaded = false
	beam_sp.no_depth_test = true
	beam_sp.render_priority = 9
	beam_sp.modulate = Color(1.0, 0.92, 0.48, 0.72)
	beam_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(beam_sp)

	# Hand-Painted Storybook Leather Hunter's Satchel Sprite matching Wildbound's exact art style!
	var sack_holder := Node3D.new()
	sack_holder.position.y = 0.0
	root_n.add_child(sack_holder)
	var bag_sp: Sprite3D = null
	var bag_tex := GameState.load_crisp_tex("res://assets/sprites/prop-hunting-loot-bag.png")
	if bag_tex != null:
		bag_sp = Sprite3D.new()
		bag_sp.name = "LootSatchelSprite"
		bag_sp.texture = bag_tex
		bag_sp.centered = false
		bag_sp.pixel_size = 0.78 / maxf(1.0, float(bag_tex.get_height()))
		bag_sp.offset = Vector2(-float(bag_tex.get_width()) * 0.5, 0.0)
		bag_sp.position = Vector3(0.0, -0.02, 0.0)
		bag_sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		bag_sp.shaded = false
		bag_sp.double_sided = true
		bag_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		bag_sp.alpha_scissor_threshold = 0.35
		bag_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		bag_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		sack_holder.add_child(bag_sp)

	# Pulsing warm golden sparkle beacon (always visible through tall grass/eaves so you never lose a loot satchel!)
	var glint := Sprite3D.new()
	glint.texture = _get_lantern_glow_tex()
	glint.pixel_size = 0.86 / 64.0
	glint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glint.shaded = false
	glint.no_depth_test = true
	glint.render_priority = 10
	glint.modulate = Color(1.0, 0.90, 0.42, 0.85)
	glint.position = Vector3(0.0, 0.52, 0.05)
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_n.add_child(glint)

	var lbl := Label3D.new()
	lbl.text = "✦ Loot: %s" % str(loot_data.get("prey_name", "Wild Game"))
	lbl.font_size = 26
	lbl.pixel_size = 0.0060
	lbl.modulate = Color(1.0, 0.96, 0.64)
	lbl.outline_modulate = Color(0.10, 0.06, 0.02)
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.render_priority = 12
	lbl.position = Vector3(0.0, 1.12, 0.0)
	root_n.add_child(lbl)

	# Pop-in bounce as the satchel lands on the grass!
	sack_holder.scale = Vector3(0.25, 0.25, 0.25)
	var btw := create_tween()
	btw.tween_property(sack_holder, "scale", Vector3.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var inter_b := {
		"kind": "hunting_loot_bag",
		"id": bag_id,
		"label": "Inspect %s Loot Satchel" % str(loot_data.get("prey_name", "Hunting")),
		"pos_xz": pos_xz,
		"pos_y": gy,
		"walk_xz": pos_xz + Vector2(0.0, 0.85),
		"ring_xz": pos_xz,
		"click_radius": 1.45,
	}
	if player != null and is_instance_valid(player):
		player.interactables.append(inter_b)
	_hunting_loot_bags.append({
		"id": bag_id,
		"root": root_n,
		"ring": ring_m,
		"ring_mat": rmat,
		"beam": beam_sp,
		"glint": glint,
		"sprite": bag_sp,
		"lbl": lbl,
		"sack": sack_holder,
		"loot": loot_data,
		"interactable": inter_b,
		"age": 0.0,
	})

func _update_hunting_loot_bags(delta: float, t: float) -> void:
	if _hunting_loot_bags.is_empty():
		return
	for i in range(_hunting_loot_bags.size() - 1, -1, -1):
		var bd: Dictionary = _hunting_loot_bags[i]
		# Auto-close the compact RPG Loot Popup cleanly if the player walks away from that satchel!
		if hud != null and hud.is_hunting_loot_open() and hud._hunt_loot_bag_id == str(bd.get("id", "")):
			var rn_chk: Node3D = bd.get("root", null)
			if rn_chk != null and is_instance_valid(rn_chk) and player != null and is_instance_valid(player):
				var b2 := Vector2(rn_chk.global_position.x, rn_chk.global_position.z)
				if Vector2(player.global_position.x, player.global_position.z).distance_to(b2) > 4.2:
					hud.close_hunting_loot_modal()
		bd["age"] = float(bd.get("age", 0.0)) + delta
		var rn: Node3D = bd.get("root", null)
		if float(bd["age"]) > 180.0 or rn == null or not is_instance_valid(rn):
			if rn != null and is_instance_valid(rn):
				rn.queue_free()
			var inter_rm: Dictionary = bd.get("interactable", {})
			if player != null and is_instance_valid(player) and not inter_rm.is_empty():
				player.interactables.erase(inter_rm)
			_hunting_loot_bags.remove_at(i)
			continue
		var pulse := 0.5 + 0.5 * sin(t * 4.4 + float(i) * 1.7)
		var ring_m: MeshInstance3D = bd.get("ring", null)
		if ring_m != null and is_instance_valid(ring_m):
			ring_m.scale = Vector3.ONE * (0.94 + 0.14 * pulse)
			ring_m.rotation.y = t * 0.65
		var rmat_l: StandardMaterial3D = bd.get("ring_mat", null)
		if rmat_l != null:
			rmat_l.albedo_color = Color(1.0, 0.90 + 0.08 * pulse, 0.32 + 0.24 * pulse, 0.68 + 0.30 * pulse)
		var b_sp: Sprite3D = bd.get("beam", null)
		if b_sp != null and is_instance_valid(b_sp):
			b_sp.scale = Vector3(0.92 + 0.12 * pulse, 0.92 + 0.16 * pulse, 1.0)
			b_sp.modulate.a = 0.44 + 0.34 * pulse
		var gl: Sprite3D = bd.get("glint", null)
		if gl != null and is_instance_valid(gl):
			gl.position.y = 0.48 + 0.10 * pulse
			gl.scale = Vector3.ONE * (0.95 + 0.35 * pulse)
			gl.modulate.a = 0.45 + 0.48 * pulse
		var bsp: Sprite3D = bd.get("sprite", null)
		if bsp != null and is_instance_valid(bsp):
			bsp.modulate = Color(1.08 + 0.20 * pulse, 1.04 + 0.16 * pulse, 0.94 + 0.06 * pulse, 1.0)
		var blbl: Label3D = bd.get("lbl", null)
		if blbl != null and is_instance_valid(blbl):
			blbl.modulate = Color(1.0, 0.92 + 0.08 * pulse, 0.48 + 0.35 * pulse, 1.0)

func _find_hunting_loot_bag_idx(bag_id: String) -> int:
	for i in range(_hunting_loot_bags.size()):
		if str(_hunting_loot_bags[i].get("id", "")) == bag_id:
			return i
	return -1

func _remove_hunting_loot_bag_at(idx: int) -> void:
	if idx < 0 or idx >= _hunting_loot_bags.size():
		return
	var bd: Dictionary = _hunting_loot_bags[idx]
	var rn: Node3D = bd.get("root", null)
	if rn != null and is_instance_valid(rn):
		rn.queue_free()
	var inter_rm: Dictionary = bd.get("interactable", {})
	if player != null and is_instance_valid(player) and not inter_rm.is_empty():
		player.interactables.erase(inter_rm)
	_hunting_loot_bags.remove_at(idx)

func _on_open_hunting_loot_bag(bag_id: String) -> void:
	var idx := _find_hunting_loot_bag_idx(bag_id)
	if idx < 0:
		return
	if bool(GameState.flags.get("auto_loot_all", false)):
		_on_collect_hunting_loot_bag(bag_id)
		return
	AudioManager.confirm()
	var anchor_sp := Vector2.ZERO
	var rn: Node3D = _hunting_loot_bags[idx].get("root", null)
	var cam := get_viewport().get_camera_3d()
	if rn != null and is_instance_valid(rn) and cam != null and not cam.is_position_behind(rn.global_position):
		anchor_sp = cam.unproject_position(rn.global_position + Vector3(0.0, 0.45, 0.0))
	hud.open_hunting_loot_modal(bag_id, _hunting_loot_bags[idx]["loot"], anchor_sp)

func _on_take_one_hunting_loot(bag_id: String, item_idx: int) -> void:
	var idx := _find_hunting_loot_bag_idx(bag_id)
	if idx < 0:
		hud.close_hunting_loot_modal()
		return
	var loot_d: Dictionary = _hunting_loot_bags[idx]["loot"]
	var res := GameState.take_hunting_loot_item(loot_d, item_idx)
	if not bool(res.get("ok", false)):
		if bool(res.get("full", false)):
			AudioManager.blip()
			hud.show_toast(str(res.get("msg", "Your bag is full!")))
		return
	AudioManager.pickup()
	if bool(res.get("dain_advanced", false)):
		hud.show_toast("Got the Rabbit Pelt! Bring it back to Huntsman Dain at the NE Hunters' Camp in Whispering Timberland!")
	else:
		var xp_str := " (+%d Hunting XP)" % int(res["xp"]) if int(res["xp"]) > 0 else ""
		hud.show_toast("Took %s ×%d%s" % [str(res["item_name"]), int(res["qty"]), xp_str])
	if bool(res.get("empty", false)):
		_remove_hunting_loot_bag_at(idx)
		hud.close_hunting_loot_modal()
	else:
		var anchor_sp := Vector2.ZERO
		var rn: Node3D = _hunting_loot_bags[idx].get("root", null)
		var cam := get_viewport().get_camera_3d()
		if rn != null and is_instance_valid(rn) and cam != null and not cam.is_position_behind(rn.global_position):
			anchor_sp = cam.unproject_position(rn.global_position + Vector3(0.0, 0.45, 0.0))
		hud.open_hunting_loot_modal(bag_id, loot_d, anchor_sp)

func _on_collect_hunting_loot_bag(bag_id: String) -> void:
	var idx := _find_hunting_loot_bag_idx(bag_id)
	if idx < 0:
		return
	var bd: Dictionary = _hunting_loot_bags[idx]
	var aw := GameState.collect_hunting_loot_bag(bd["loot"])
	var leftover_cnt := int(aw.get("leftover", 0))
	var loot_txt_s := str(aw.get("loot_txt", ""))
	if loot_txt_s.is_empty() and leftover_cnt > 0:
		AudioManager.blip()
		hud.show_toast("Your bag is full (%d/%d slots)! Free space or upgrade your pack at Outfitter Galen's stall." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
		return
	AudioManager.pickup()
	if leftover_cnt <= 0:
		_remove_hunting_loot_bag_at(idx)
		hud.close_hunting_loot_modal()
	else:
		var anchor_sp := Vector2.ZERO
		var rn: Node3D = _hunting_loot_bags[idx].get("root", null)
		var cam := get_viewport().get_camera_3d()
		if rn != null and is_instance_valid(rn) and cam != null and not cam.is_position_behind(rn.global_position):
			anchor_sp = cam.unproject_position(rn.global_position + Vector3(0.0, 0.45, 0.0))
		hud.open_hunting_loot_modal(bag_id, bd["loot"], anchor_sp)
	if bool(aw.get("dain_advanced", false)):
		hud.show_toast("Got the Rabbit Pelt! Bring it back to Huntsman Dain at the NE Hunters' Camp in Whispering Timberland!")
	else:
		var crit_tag := "★ CLEAN CRITICAL LOOT! " if bool(bd["loot"].get("clean_crit", false)) else "Harvested "
		var xp_note := "+%d Hunting XP • " % int(aw["xp"]) if int(aw["xp"]) > 0 else ""
		var left_note := " (%d item%s left — bag full!)" % [leftover_cnt, "" if leftover_cnt == 1 else "s"] if leftover_cnt > 0 else ""
		hud.show_toast("%s%s (%s%s)%s" % [crit_tag, str(aw["prey_name"]), xp_note, loot_txt_s, left_note])

func _is_near_water_xz(pos_xz: Vector2, max_dist: float = 5.5) -> bool:
	if pathfinder == null or not pathfinder.has_method("is_river_water"):
		return false
	for r_step in [1.2, 2.4, 3.8, max_dist]:
		var samples := 12
		for si in range(samples):
			var ang := (TAU * float(si)) / float(samples)
			var cx := pos_xz.x + cos(ang) * float(r_step)
			var cz := pos_xz.y + sin(ang) * float(r_step)
			if bool(pathfinder.is_river_water(cx, cz)):
				return true
	return false

func _on_place_trap_requested(trap_id: String, bait_id: String) -> void:
	if player == null or not is_instance_valid(player):
		return
	var tmeta := GameState.get_hunting_trap_tier(trap_id)
	var needs_water := bool(tmeta.get("requires_water_edge", false))
	if not needs_water and _is_sunmeadow_village():
		hud.show_toast("Set woodland hunting traps out on the wilderness routes (Routes 1, 2, or 3) where wild game roams!")
		return
	var p_xz := Vector2(player.global_position.x, player.global_position.z) + Vector2(0.0, 0.9)
	if pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(p_xz.x, p_xz.y):
		# Try stepping slightly back to player's exact dry-bank footing for water-edge traps
		var p_alt := Vector2(player.global_position.x, player.global_position.z)
		if needs_water and not pathfinder.is_river_water(p_alt.x, p_alt.y):
			p_xz = p_alt
		else:
			hud.show_toast("Step onto dry bank grass right beside the water to set a trap!")
			return
	if needs_water and pathfinder != null and pathfinder.has_method("_is_on_bridge_xz") and bool(pathfinder._is_on_bridge_xz(p_xz.x, p_xz.y)):
		hud.show_toast("Step off the bridge onto the grassy riverbank to set a Reed Frog Trap!")
		return
	if needs_water and not _is_near_water_xz(p_xz, 5.5):
		hud.show_toast("Reed Frog Traps must be set near a river or pond bank (within 5.5m of water)!")
		return
	var res := GameState.place_hunting_trap(trap_id, bait_id, _get_zone_id(), p_xz)
	if not bool(res.get("ok", false)):
		hud.show_toast(str(res.get("msg", "Could not set trap.")))
		return
	AudioManager.confirm()
	hud.show_toast(str(res["msg"]))
	_sync_zone_hunting_traps()

func _on_collect_hunting_trap(trap_uid: String) -> void:
	var res := GameState.collect_hunting_trap(trap_uid)
	if bool(res.get("ok", false)):
		AudioManager.confirm()
		hud.show_toast(str(res.get("msg", "Trap retrieved.")))
		_sync_zone_hunting_traps()

func _sync_zone_hunting_traps() -> void:
	var z_id := _get_zone_id()
	# Remove visuals for traps no longer active in this zone
	var valid_uids: Dictionary = {}
	for tr in GameState.active_traps:
		if str(tr.get("zone_id", "")) == z_id:
			valid_uids[str(tr["uid"])] = tr
	for uid in _hunting_trap_nodes.keys():
		if not valid_uids.has(uid):
			var td: Dictionary = _hunting_trap_nodes[uid]
			var rn: Node3D = td.get("root", null)
			if rn != null and is_instance_valid(rn):
				rn.queue_free()
			var inter_rm: Dictionary = td.get("interactable", {})
			if player != null and is_instance_valid(player) and not inter_rm.is_empty():
				player.interactables.erase(inter_rm)
			_hunting_trap_nodes.erase(uid)
	# Spawn 3D rustic trap/cage markers for every active trap in this zone
	for uid in valid_uids.keys():
		if _hunting_trap_nodes.has(uid):
			continue
		var tr: Dictionary = valid_uids[uid]
		var px := float(tr.get("pos_x", 0.0))
		var pz := float(tr.get("pos_z", 0.0))
		var gy := _sample_ground_y(px, pz)
		var root_n := Node3D.new()
		root_n.name = "HuntingTrap_%s" % uid
		root_n.position = Vector3(px, gy, pz)
		add_child(root_n)

		var tid_s := str(tr.get("trap_id", ""))
		var lbl_y := 0.92
		if tid_s == "reed_frog_trap":
			var ftex := GameState.load_crisp_tex("res://assets/sprites/prop-reed-frog-trap.png")
			if ftex != null:
				var fsp := Sprite3D.new()
				fsp.name = "FrogTrapSprite"
				fsp.texture = ftex
				fsp.centered = false
				fsp.pixel_size = 0.78 / maxf(1.0, float(ftex.get_height()))
				fsp.offset = Vector2(-float(ftex.get_width()) * 0.5, 0.0)
				fsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
				fsp.position = Vector3(0.0, -0.02, 0.0)
				fsp.shaded = true
				fsp.double_sided = true
				fsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				fsp.alpha_scissor_threshold = 0.38
				fsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				fsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				root_n.add_child(fsp)
				var ao_f := MeshInstance3D.new()
				var pm_f := PlaneMesh.new()
				pm_f.size = Vector2(0.92, 0.54)
				ao_f.mesh = pm_f
				var smat_f := StandardMaterial3D.new()
				smat_f.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
				smat_f.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				smat_f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				smat_f.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				smat_f.cull_mode = BaseMaterial3D.CULL_DISABLED
				ao_f.material_override = smat_f
				ao_f.position = Vector3(0.0, 0.025, 0.0)
				ao_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root_n.add_child(ao_f)
				lbl_y = 1.15
		else:
			var is_cage := ("cage" in tid_s or "box" in tid_s)
			var mesh_n := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.72, 0.44, 0.56) if is_cage else Vector3(0.56, 0.14, 0.56)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.46, 0.34, 0.22) if not is_cage else Color(0.52, 0.40, 0.26)
			mesh_n.mesh = bm
			mesh_n.material_override = mat
			mesh_n.position.y = bm.size.y * 0.5
			root_n.add_child(mesh_n)
			lbl_y = bm.size.y + 0.48

		var lbl := Label3D.new()
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.pixel_size = 0.0085
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.position = Vector3(0.0, lbl_y, 0.0)
		root_n.add_child(lbl)

		var inter_t := {
			"kind": "hunting_trap",
			"id": uid,
			"label": "Check / Collect %s" % str(GameState.ITEMS_DB.get(str(tr["trap_id"]), {}).get("name", "Trap")),
			"pos_xz": Vector2(px, pz),
			"walk_xz": Vector2(px, pz + 0.9),
			"ring_xz": Vector2(px, pz),
			"click_radius": 1.35,
		}
		if player != null and is_instance_valid(player):
			player.interactables.append(inter_t)
		_hunting_trap_nodes[uid] = {"root": root_n, "lbl": lbl, "interactable": inter_t}

func _update_zone_hunting_trap_visuals(_t: float) -> void:
	if _hunting_trap_nodes.is_empty():
		return
	var by_uid: Dictionary = {}
	for tr in GameState.active_traps:
		by_uid[str(tr.get("uid", ""))] = tr
	for uid in _hunting_trap_nodes.keys():
		if not by_uid.has(uid):
			continue
		var tr: Dictionary = by_uid[uid]
		var lbl: Label3D = _hunting_trap_nodes[uid].get("lbl", null)
		if lbl == null or not is_instance_valid(lbl):
			continue
		var st := str(tr.get("state", "armed"))
		var tr_nm := str(GameState.ITEMS_DB.get(str(tr["trap_id"]), {}).get("name", "Trap"))
		if st == "caught":
			lbl.text = "★ CATCH READY!\nClick %s" % tr_nm
			lbl.modulate = Color(1.0, 0.88, 0.30)
		elif st == "sprung_empty":
			lbl.text = "Sprung Empty\nRetrieve %s" % tr_nm
			lbl.modulate = Color(0.95, 0.62, 0.36)
		else:
			var rs := maxi(0, int(ceil(float(tr.get("remaining_s", 0.0)))))
			lbl.text = "%s\nArmed • %d:%02d" % [tr_nm, rs / 60, rs % 60]
			lbl.modulate = Color(0.92, 0.96, 0.88)

func _sync_ground_book_drops() -> void:
	GameState.prune_expired_ground_book_drops()
	var z_id := _get_zone_id()
	var want_ids: Dictionary = {}
	for gd in GameState.ground_book_drops:
		if str(gd.get("zone", "")) == z_id:
			want_ids[str(gd.get("id", ""))] = gd
	# Remove any collected or expired ground books from scene & interactables
	for old_id in _ground_book_nodes.keys().duplicate():
		if not want_ids.has(old_id):
			var ent: Dictionary = _ground_book_nodes[old_id]
			var rn: Node3D = ent.get("root", null)
			if rn != null and is_instance_valid(rn):
				rn.queue_free()
			var it: Dictionary = ent.get("interactable", {})
			if player != null and is_instance_valid(player) and not it.is_empty():
				player.interactables.erase(it)
			_ground_book_nodes.erase(old_id)
	# Spawn any newly dropped books in this zone
	var now_u := int(Time.get_unix_time_from_system())
	for uid in want_ids.keys():
		if _ground_book_nodes.has(uid):
			continue
		var gd: Dictionary = want_ids[uid]
		var bid := str(gd.get("book_id", ""))
		var btitle := str(gd.get("title", "Rare Tome"))
		var px := float(gd.get("x", 0.0))
		var pz := float(gd.get("z", 0.0))
		var gy := _sample_ground_y(px, pz)
		var root_n := Node3D.new()
		root_n.name = "GroundBookDrop_%s" % uid
		root_n.position = Vector3(px, gy, pz)
		add_child(root_n)

		var sp := Sprite3D.new()
		var btex := GameState.get_item_icon(bid)
		if btex != null:
			sp.texture = btex
			sp.pixel_size = 0.40 / maxf(1.0, float(btex.get_height()))
		sp.centered = true
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.shaded = false
		sp.position = Vector3(0.0, 0.26, 0.0)
		sp.render_priority = 4
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root_n.add_child(sp)

		_attach_radiating_book_aura(root_n, 1.15)

		var rem_m := maxi(1, int(ceil(float(int(gd.get("expires_at_unix", now_u)) - now_u) / 60.0)))
		var lbl := Label3D.new()
		lbl.text = "★ %s\nClick to Pick Up (%dm left)" % [btitle, rem_m]
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.pixel_size = 0.0055
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color(1.0, 0.92, 0.48)
		lbl.position = Vector3(0.0, 0.72, 0.0)
		root_n.add_child(lbl)

		var inter_b := {
			"kind": "ground_book_drop",
			"drop_id": uid,
			"label": "Pick Up \"%s\"" % btitle,
			"pos_xz": Vector2(px, pz),
			"walk_xz": Vector2(px, pz + 0.75),
			"ring_xz": Vector2(px, pz),
			"click_radius": 1.45,
		}
		if player != null and is_instance_valid(player):
			player.interactables.append(inter_b)
		_ground_book_nodes[uid] = {"root": root_n, "interactable": inter_b}
