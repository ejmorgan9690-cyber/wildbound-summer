extends CharacterBody3D
class_name PlayerController

# Rigged 3D Cel-Shaded Playable Hero + Wildkin Follower + Smooth 3/4 Follow Camera
# Supports WASD / Arrows, Shift Sprint, Mouse Click-to-Move & Click-to-Interact, Mobile Touch D-Pad,
# walking over angled 3D bridges, riverbank safety, and side-by-side bench sitting.

signal interact_triggered(target: Dictionary)
signal interactable_clicked(target: Dictionary)
signal water_clicked(hit_pos: Vector3)
signal nearest_prompt_changed(prompt_text: String)
signal wild_grass_step
signal fishing_cancelled
signal chopping_cancelled
signal harvesting_cancelled
signal mining_cancelled
signal cooking_cancelled
signal footstep_planted(world_pos: Vector3)

const HeroModelScript := preload("res://scripts/hero_hd2d.gd")

const MOVE_SPEED := 4.65
const RUN_SPEED := 6.15
const SNEAK_SPEED := 2.45
var is_sneaking: bool = false
var is_sprinting_now: bool = false
const HERO_WORLD_SCALE := 1.00
const INTERIOR_HERO_SCALE := 1.45
const INTERIOR_FOLLOWER_SCALE := 1.36
const GRAVITY := 24.0
const WATER_GUARD_Y := -0.60
const STRIDE_DIST := 0.56 # Distance-driven footstep dust cadence (zero ice skating!)

var is_interior_mode: bool = false
var input_locked: bool = false
var scripted_walk_active: bool = false
var mobile_move_vec: Vector2 = Vector2.ZERO
var interactables: Array[Dictionary] = []
var tall_grass_zones: Array[Rect2] = []
var in_tall_grass: bool = false
var pathfinder: RefCounted = null

var facing_dir: String = "down"
var is_sitting: bool = false
var is_fishing: bool = false
var is_chopping: bool = false
var is_harvesting: bool = false
var is_mining: bool = false
var is_cooking: bool = false
# Optional fixed spot for the Wildkin companion (e.g. sitting beside the hero while he cooks at an indoor stove)
var follower_hold_active: bool = false
var follower_hold_pos: Vector3 = Vector3.ZERO
var _cook_fire_target: Vector3 = Vector3.ZERO
var _cook_mode: String = "cook"
var _cook_anim_phase: float = 0.0
var is_petting: bool = false
var current_bench: Dictionary = {}
var world_bounds_min: Vector2 = Vector2(-47.0, -41.5)
var world_bounds_max: Vector2 = Vector2(47.0, 37.5)
var _dist_accum: float = 0.0
var _walk_frame_idx: int = 0 # 0=idle/pass, 1=walk1/contact, 2=idle/pass, 3=walk2/contact
var _is_walking: bool = false
var _stuck_timer: float = 0.0
var _grass_step_accum: float = 0.0
var _cave_step_accum: float = 0.0
var _encounter_grace_timer: float = 2.0

var _path_waypoints: Array[Vector3] = []
var _has_click_target: bool = false
var _pending_interact: Dictionary = {}
var _click_dest_world: Vector3 = Vector3.ZERO
var _reroute_attempts: int = 0
# Client-Side Local Quest Tracker 3D Compass Arrow (local player only — never visible to other players in multiplayer!)
var _quest_arrow_root: Node3D = null
var _quest_arrow_body: Node3D = null
var tracked_quest_has_target: bool = false
var tracked_quest_world_xz: Vector2 = Vector2.ZERO
var tracked_quest_dist_m: float = 0.0
var tracked_quest_nav_hint: String = ""
var _tracked_quest_refresh_cd: float = 0.0
var _wall_slide_timer: float = 0.0
var _wall_slide_dir: Vector2 = Vector2.ZERO
var _lmb_held: bool = false
var _lmb_hold_time: float = 0.0
var _lmb_drag_steering: bool = false
var _lmb_sprint_drag: bool = false
var _lmb_down_screen_pos: Vector2 = Vector2.ZERO
var _lmb_drag_ground_xz: Vector2 = Vector2(99999.0, 99999.0)

var _cam_zoom: float = 1.72
var _cam_focus: Vector3 = Vector3.ZERO
var _camera: Camera3D = null
const ORTHO_CAM_OFFSET := Vector3(0.0, 26.0, 33.6)
const ORTHO_BASE_SIZE := 11.2
const INT_ORTHO_CAM_OFFSET := Vector3(0.0, 20.0, 25.6)
const INT_ORTHO_SIZE := 11.6
var _hero_model: Node3D = null
var _facing_yaw: float = 0.0
var _target_ring: MeshInstance3D = null
var _door_ring: MeshInstance3D = null
var _door_walk_cooldown: float = 0.0
var _click_ignore_timer: float = 0.0
var _step_dust: CPUParticles3D = null

# Wildkin Follower
var _follower_root: Node3D = null
var _follower_sprite: Sprite3D = null
var _follower_ember_halo: Sprite3D = null
var _follower_ember_light: OmniLight3D = null
var _follower_phase: float = 0.0
var _follower_walk_phase: float = 0.0
var _follower_tail_phase: float = 0.0
var _follower_tail_amp: float = 0.35
var _follower_dir: String = "down"
var _follower_species_loaded: String = ""
var _follower_walk_tex: Texture2D = null
var _wk_bench_home: Vector3 = Vector3.ZERO
var _wk_bench_target: Vector3 = Vector3.ZERO
var _wk_bench_state: String = "idle_look" # "approach" | "idle_look" | "tail_wag" | "happy_hop"
var _wk_bench_timer: float = 0.0
var _wk_wag_phase: float = 0.0
var _wk_stand_idle_time: float = 0.0
var _wk_idle_state: String = "calm" # "calm" | "idle_look" | "tail_wag" | "happy_hop" | "curious_sniff" | "local_wander"
var _wk_idle_timer: float = 0.0
var _wk_idle_anim_t: float = 0.0
var _wk_idle_target: Vector3 = Vector3.ZERO
var _wk_last_player_pos: Vector3 = Vector3.ZERO

var _last_prompt: String = ""
var _visual_click_xz: Vector2 = Vector2.ZERO
var _has_visual_click_xz: bool = false
var _touch_points: Dictionary = {}
var _last_pinch_dist: float = 0.0

func _ready() -> void:
	name = "Player"
	collision_layer = 1
	collision_mask = 3
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.50
	wall_min_slide_angle = deg_to_rad(10.0)

	# Collision Capsule sized for clean doorways, tight bridge rails & solid fountain/fences
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30 if is_interior_mode else 0.38
	cap.height = 1.45
	col.shape = cap
	col.position = Vector3(0.0, 0.725, 0.0)
	add_child(col)

	# Real Rigged 3D Cel-Shaded Hero (Skeleton3D + 60 FPS AnimationTree: Idle / Walk / Run / Sit!)
	_hero_model = HeroModelScript.new()
	_hero_model.name = "HeroModel3D"
	_hero_model.scale = Vector3.ONE * (INTERIOR_HERO_SCALE if is_interior_mode else HERO_WORLD_SCALE)
	add_child(_hero_model)
	_hero_model.set_outline_width(0.0060)
	_refresh_hero_visuals()

	# Crisp Glowing Gold Click-to-Move / Interaction Ground Ring
	_target_ring = MeshInstance3D.new()
	_target_ring.name = "ClickRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.50
	torus.rings = 16
	torus.ring_segments = 8
	_target_ring.mesh = torus
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.86, 0.30, 0.90)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.78, 0.22)
	rmat.emission_energy_multiplier = 1.6
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.render_priority = 4
	_target_ring.material_override = rmat
	_target_ring.visible = false
	_target_ring.top_level = true
	add_child(_target_ring)

	# Dedicated Centered Upright Gold Door Circle (locks right in the middle of a clicked building door!)
	_door_ring = MeshInstance3D.new()
	_door_ring.name = "DoorClickRing"
	var dtorus := TorusMesh.new()
	dtorus.inner_radius = 0.34
	dtorus.outer_radius = 0.44
	dtorus.rings = 24
	dtorus.ring_segments = 8
	_door_ring.mesh = dtorus
	var drmat := StandardMaterial3D.new()
	drmat.albedo_color = Color(1.0, 0.90, 0.36, 0.95)
	drmat.emission_enabled = true
	drmat.emission = Color(1.0, 0.82, 0.24)
	drmat.emission_energy_multiplier = 2.0
	drmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drmat.no_depth_test = true
	_door_ring.material_override = drmat
	_door_ring.rotation_degrees = Vector3(72.0, 0.0, 0.0) # Upright facing camera parallel to painted door!
	_door_ring.visible = false
	_door_ring.top_level = true
	add_child(_door_ring)

	# Grounded Footstep Dust Puffs (triggers on boot strike frames — eliminates floating/skating feel!)
	_step_dust = CPUParticles3D.new()
	_step_dust.name = "StepDust"
	_step_dust.emitting = false
	_step_dust.one_shot = true
	_step_dust.explosiveness = 0.92
	_step_dust.amount = 5
	_step_dust.lifetime = 0.32
	_step_dust.direction = Vector3(0.0, 0.7, 0.0)
	_step_dust.spread = 55.0
	_step_dust.initial_velocity_min = 0.45
	_step_dust.initial_velocity_max = 1.15
	_step_dust.gravity = Vector3(0.0, -2.5, 0.0)
	var dm := SphereMesh.new()
	dm.radius = 0.09
	dm.height = 0.14
	dm.radial_segments = 6
	dm.rings = 4
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.86, 0.80, 0.66, 0.55)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.roughness = 0.95
	dm.material = dmat
	_step_dust.mesh = dm
	_step_dust.position = Vector3(0.0, 0.06, 0.0)
	add_child(_step_dust)

	# Wildkin Follower Node (top-level so it trails smoothly behind the hero)
	_follower_root = Node3D.new()
	_follower_root.name = "WildkinFollower"
	_follower_root.top_level = true
	_follower_root.scale = Vector3.ONE * (INTERIOR_FOLLOWER_SCALE if is_interior_mode else 1.0)
	add_child(_follower_root)

	_follower_sprite = Sprite3D.new()
	_follower_sprite.name = "WildkinSprite"
	_follower_sprite.centered = false
	_follower_sprite.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	_follower_sprite.shaded = false
	_follower_sprite.double_sided = true
	_follower_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_follower_sprite.alpha_scissor_threshold = 0.45
	_follower_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_follower_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_follower_root.add_child(_follower_sprite)
	_build_follower_ember_fx()
	_build_quest_tracking_arrow()
	_follower_root.global_position = global_position + Vector3(-1.3, 0.0, 0.9)

	if not is_interior_mode:
		_cam_zoom = clampf(GameState.saved_cam_zoom, 0.72, 2.85)
	GameState.state_changed.connect(_on_game_state_changed)
	_refresh_follower_visuals()

func attach_camera(cam: Camera3D) -> void:
	_camera = cam
	_camera.current = true
	_snap_camera_immediate()

func _snap_camera_immediate() -> void:
	if _camera == null:
		return
	_cam_focus = global_position
	if is_interior_mode:
		# Exact 1:1 Orthographic 2.5D Hand-Painted Diorama Camera (zero perspective drift!)
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.near = 0.2
		_camera.far = 120.0
		_camera.size = INT_ORTHO_SIZE
		_camera.look_at_from_position(INT_ORTHO_CAM_OFFSET, Vector3.ZERO, Vector3.UP)
	else:
		# True Orthographic 2.5D RPG camera: parallel rays completely eliminate flat-Sprite3D parallax hovering
		# while preserving full 3D hills, river valley, arched bridges, and real-time sun/night lighting!
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.near = 0.2
		_camera.far = 160.0
		_camera.size = ORTHO_BASE_SIZE * _cam_zoom
		var look_at_pt := _cam_focus + Vector3(0.0, 0.95, -0.4)
		_camera.look_at_from_position(_cam_focus + ORTHO_CAM_OFFSET, look_at_pt, Vector3.UP)

func _on_game_state_changed() -> void:
	_refresh_hero_visuals()
	_refresh_follower_visuals()

func adjust_zoom(delta_zoom: float) -> void:
	_cam_zoom = clampf(_cam_zoom + delta_zoom, 0.72, 2.85)
	if not is_interior_mode:
		GameState.saved_cam_zoom = _cam_zoom

func _refresh_hero_visuals() -> void:
	if _hero_model == null:
		return
	_hero_model.apply_customization(GameState.hero_preset, GameState.outfit_top_name, GameState.outfit_bottom_name)
	if _hero_model.has_method("set_active_tool_kind"):
		_hero_model.set_active_tool_kind(GameState.get_active_tool_kind())
	if _hero_model.has_method("set_active_rod_id"):
		_hero_model.set_active_rod_id(GameState.active_tool_id)
	if _hero_model.has_method("set_active_axe_id"):
		_hero_model.set_active_axe_id(GameState.active_tool_id)
	if _hero_model.has_method("set_active_sickle_id"):
		_hero_model.set_active_sickle_id(GameState.active_tool_id)
	if _hero_model.has_method("set_active_pickaxe_id"):
		_hero_model.set_active_pickaxe_id(GameState.active_tool_id)
	if _hero_model.has_method("set_active_bow_id"):
		_hero_model.set_active_bow_id(GameState.active_tool_id)
	if _hero_model.has_method("set_equipped_cape"):
		_hero_model.set_equipped_cape(GameState.equipped_cape_id, GameState.are_skill_capes_trimmed())
	# Only clear inactive gathering poses here so GameState.state_changed during active
	# chopping/harvesting/mining/fishing NEVER resets swing phase, target, or _harvest_is_tree!
	if not is_fishing and _hero_model.has_method("set_fishing_pose"):
		_hero_model.set_fishing_pose(false)
	if not is_chopping and _hero_model.has_method("set_chopping_pose"):
		_hero_model.set_chopping_pose(false)
	if not is_harvesting and _hero_model.has_method("set_harvesting_pose"):
		_hero_model.set_harvesting_pose(false)
	if not is_mining and _hero_model.has_method("set_mining_pose"):
		_hero_model.set_mining_pose(false)
	if not is_petting and _hero_model.has_method("set_petting_pose"):
		_hero_model.set_petting_pose(false)
	if not is_cooking and _hero_model.has_method("set_cooking_pose"):
		_hero_model.set_cooking_pose(false)
	_hero_model.set_locomotion(1.0 if _is_walking else 0.0, false, is_sitting)

func set_chopping_stance(active: bool, face_tree_pos: Vector3 = Vector3.ZERO) -> void:
	is_chopping = active
	if active:
		is_cooking = false
		is_petting = false
		is_fishing = false
		is_harvesting = false
		is_mining = false
		_has_click_target = false
		_pending_interact = {}
		_target_ring.visible = false
		velocity = Vector3.ZERO
		var delta_xz := Vector2(face_tree_pos.x - global_position.x, face_tree_pos.z - global_position.z)
		if delta_xz.length() > 0.05:
			_facing_yaw = atan2(delta_xz.x, delta_xz.y)
			if _hero_model != null and _hero_model.has_method("set_facing_yaw"):
				_hero_model.set_facing_yaw(_facing_yaw, 0.0, true)
	if _hero_model != null:
		if _hero_model.has_method("set_active_tool_kind"):
			_hero_model.set_active_tool_kind(GameState.get_active_tool_kind())
		if _hero_model.has_method("set_active_axe_id"):
			_hero_model.set_active_axe_id(GameState.active_tool_id)
		if _hero_model.has_method("set_chopping_pose"):
			_hero_model.set_chopping_pose(is_chopping, face_tree_pos, 0.0)
		_hero_model.set_locomotion(0.0, false, false)

func set_chop_swing_phase(swing_t: float) -> void:
	if _hero_model != null and _hero_model.has_method("set_chop_swing_phase"):
		_hero_model.set_chop_swing_phase(swing_t)

func set_harvesting_stance(active: bool, face_node_pos: Vector3 = Vector3.ZERO, is_tree: bool = false, bare_handed: bool = false) -> void:
	is_harvesting = active
	if active:
		is_cooking = false
		is_petting = false
		is_fishing = false
		is_chopping = false
		is_mining = false
		_has_click_target = false
		_pending_interact = {}
		_target_ring.visible = false
		velocity = Vector3.ZERO
		var delta_xz := Vector2(face_node_pos.x - global_position.x, face_node_pos.z - global_position.z)
		if delta_xz.length() > 0.05:
			_facing_yaw = atan2(delta_xz.x, delta_xz.y)
			if _hero_model != null and _hero_model.has_method("set_facing_yaw"):
				_hero_model.set_facing_yaw(_facing_yaw, 0.0, true)
	if _hero_model != null:
		if _hero_model.has_method("set_active_tool_kind"):
			_hero_model.set_active_tool_kind("" if (active and bare_handed) else GameState.get_active_tool_kind())
		if _hero_model.has_method("set_active_sickle_id"):
			_hero_model.set_active_sickle_id("" if (active and bare_handed) else GameState.active_tool_id)
		if _hero_model.has_method("set_harvesting_pose"):
			_hero_model.set_harvesting_pose(is_harvesting, face_node_pos, 0.0, is_tree, bare_handed)
		_hero_model.set_locomotion(0.0, false, false)

func set_harvest_swing_phase(swing_t: float) -> void:
	if _hero_model != null and _hero_model.has_method("set_harvest_swing_phase"):
		_hero_model.set_harvest_swing_phase(swing_t)

func set_mining_stance(active: bool, face_vein_pos: Vector3 = Vector3.ZERO) -> void:
	is_mining = active
	if active:
		is_cooking = false
		is_fishing = false
		is_chopping = false
		is_harvesting = false
		_has_click_target = false
		_pending_interact = {}
		_target_ring.visible = false
		velocity = Vector3.ZERO
		var delta_xz := Vector2(face_vein_pos.x - global_position.x, face_vein_pos.z - global_position.z)
		if delta_xz.length() > 0.05:
			_facing_yaw = atan2(delta_xz.x, delta_xz.y)
			if _hero_model != null and _hero_model.has_method("set_facing_yaw"):
				_hero_model.set_facing_yaw(_facing_yaw, 0.0, true)
	if _hero_model != null:
		if _hero_model.has_method("set_active_tool_kind"):
			_hero_model.set_active_tool_kind(GameState.get_active_tool_kind())
		if _hero_model.has_method("set_active_pickaxe_id"):
			_hero_model.set_active_pickaxe_id(GameState.active_tool_id)
		if _hero_model.has_method("set_mining_pose"):
			_hero_model.set_mining_pose(is_mining, face_vein_pos, 0.0)
		_hero_model.set_locomotion(0.0, false, false)

func set_mining_swing_phase(swing_t: float) -> void:
	if _hero_model != null and _hero_model.has_method("set_mining_swing_phase"):
		_hero_model.set_mining_swing_phase(swing_t)

func set_petting_stance(active: bool, face_pet_pos: Vector3 = Vector3.ZERO, phase: float = 0.0) -> void:
	is_petting = active
	if active:
		is_cooking = false
		is_fishing = false
		is_chopping = false
		is_harvesting = false
		is_mining = false
		is_sitting = false
		_has_click_target = false
		_pending_interact = {}
		_target_ring.visible = false
		velocity = Vector3.ZERO
		var delta_xz := Vector2(face_pet_pos.x - global_position.x, face_pet_pos.z - global_position.z)
		if delta_xz.length() > 0.04:
			_facing_yaw = atan2(delta_xz.x, delta_xz.y)
			if _hero_model != null and _hero_model.has_method("set_facing_yaw"):
				_hero_model.set_facing_yaw(_facing_yaw, 0.0, true)
	if _hero_model != null:
		if _hero_model.has_method("set_petting_pose"):
			_hero_model.set_petting_pose(is_petting, face_pet_pos, phase)
		_hero_model.set_locomotion(0.0, false, false)

func set_fishing_stance(active: bool, face_water_pos: Vector3 = Vector3.ZERO) -> void:
	is_fishing = active
	if active:
		is_cooking = false
		is_petting = false
		is_chopping = false
		is_harvesting = false
		is_mining = false
		_has_click_target = false
		_pending_interact = {}
		_target_ring.visible = false
		velocity = Vector3.ZERO
		var delta_xz := Vector2(face_water_pos.x - global_position.x, face_water_pos.z - global_position.z)
		if delta_xz.length() > 0.05:
			_facing_yaw = atan2(delta_xz.x, delta_xz.y)
			if _hero_model != null and _hero_model.has_method("set_facing_yaw"):
				_hero_model.set_facing_yaw(_facing_yaw, 0.0, true)
	if _hero_model != null:
		if _hero_model.has_method("set_active_tool_kind"):
			_hero_model.set_active_tool_kind(GameState.get_active_tool_kind())
		if _hero_model.has_method("set_fishing_pose"):
			_hero_model.set_fishing_pose(is_fishing, face_water_pos)
		_hero_model.set_locomotion(0.0, false, false)

func get_rod_tip_world_pos() -> Vector3:
	if _hero_model != null and _hero_model.has_method("get_rod_tip_world_pos"):
		return _hero_model.get_rod_tip_world_pos()
	return global_position + Vector3(0.7, 1.5, 0.0)

func _find_screen_clicked_loot_bag(screen_pos: Vector2) -> Dictionary:
	if _camera == null:
		return {}
	var best: Dictionary = {}
	var best_d := 64.0
	for obj in interactables:
		if str(obj.get("kind", "")) != "hunting_loot_bag":
			continue
		var bx: Vector2 = obj.get("pos_xz", Vector2.ZERO)
		var by := float(obj.get("pos_y", global_position.y))
		for h_off: float in [0.24, 0.62, 1.00]:
			var wp := Vector3(bx.x, by + h_off, bx.y)
			if _camera.is_position_behind(wp):
				continue
			var sp := _camera.unproject_position(wp)
			var d := sp.distance_to(screen_pos)
			if d < best_d:
				best_d = d
				best = obj
	return best

func has_clear_shot_los(from_xz: Vector2, to_xz: Vector2) -> bool:
	var dist := from_xz.distance_to(to_xz)
	if dist < 1.2:
		return true
	var dir := (to_xz - from_xz) / dist
	var start_xz := from_xz + dir * 0.45
	var end_xz := to_xz - dir * 0.55
	if start_xz.distance_to(end_xz) < 0.4:
		return true
	# 1. True 3D Physics Raycast across collision layer 2 (all houses, cabins, rocks, wagons & tree trunks!)
	var w3d := get_world_3d()
	if w3d != null:
		var space := w3d.direct_space_state
		if space != null:
			for h_test: float in [0.95, 1.55]:
				var q := PhysicsRayQueryParameters3D.create(
					Vector3(start_xz.x, global_position.y + h_test, start_xz.y),
					Vector3(end_xz.x, global_position.y + h_test, end_xz.y)
				)
				q.collision_mask = 2
				q.exclude = [get_rid()]
				var hit := space.intersect_ray(q)
				if not hit.is_empty():
					return false
	# 2. Also sample pathfinder obstacle grid along the shot line (catches wide building footprints & cliffs!)
	if pathfinder != null and pathfinder.has_method("is_blocked_xz"):
		var steps := maxi(3, int(ceil(dist / 0.85)))
		for i in range(1, steps):
			var u := float(i) / float(steps)
			var pt := start_xz.lerp(end_xz, u)
			if bool(pathfinder.is_blocked_xz(pt.x, pt.y)):
				# Allow shooting across river water (arrows fly over rivers!), only block on solid obstacles!
				var is_water := pathfinder.has_method("is_river_water") and bool(pathfinder.is_river_water(pt.x, pt.y))
				if not is_water:
					return false
	return true

func _find_clear_shot_vantage(from_xz: Vector2, prey_xz: Vector2, max_bow_r: float) -> Vector2:
	var ideal_r := clampf(max_bow_r - 1.35, 4.8, max_bow_r - 0.8)
	var base_ang := atan2(from_xz.y - prey_xz.y, from_xz.x - prey_xz.x)
	var best_pt := Vector2.ZERO
	var best_cost := 1e18
	for r_try: float in [ideal_r, maxf(4.6, ideal_r * 0.78), maxf(4.4, ideal_r * 0.60)]:
		for k in range(18):
			var off_deg := float(k / 2) * 20.0 * (1.0 if (k % 2 == 0) else -1.0)
			var ang := base_ang + deg_to_rad(off_deg)
			var cand := prey_xz + Vector2(cos(ang), sin(ang)) * r_try
			if cand.x < world_bounds_min.x + 1.2 or cand.x > world_bounds_max.x - 1.2 or cand.y < world_bounds_min.y + 1.2 or cand.y > world_bounds_max.y - 1.2:
				continue
			if pathfinder != null:
				if pathfinder.has_method("is_river_water") and bool(pathfinder.is_river_water(cand.x, cand.y)):
					continue
				if pathfinder.has_method("is_blocked_xz") and bool(pathfinder.is_blocked_xz(cand.x, cand.y)):
					continue
			if not has_clear_shot_los(cand, prey_xz):
				continue
			var cost := from_xz.distance_to(cand)
			if cost < best_cost:
				best_cost = cost
				best_pt = cand
		if best_cost < 1e17:
			return best_pt
	var dir_fb := (from_xz - prey_xz).normalized()
	return prey_xz + dir_fb * ideal_r

func set_bow_aim_stance(active: bool, target_pos: Vector3 = Vector3.ZERO) -> void:
	if active:
		is_fishing = false
		is_chopping = false
		is_harvesting = false
		is_mining = false
		is_cooking = false
		is_petting = false
		_has_click_target = false
		_pending_interact = {}
		_target_ring.visible = false
		velocity = Vector3.ZERO
		if target_pos != Vector3.ZERO:
			face_toward_xz(Vector2(target_pos.x, target_pos.z))
	if _hero_model != null and _hero_model.has_method("set_bow_aim_pose"):
		_hero_model.set_bow_aim_pose(active, target_pos)

func trigger_bow_release_anim() -> void:
	if _hero_model != null and _hero_model.has_method("trigger_bow_release_anim"):
		_hero_model.trigger_bow_release_anim()

func get_bow_release_world_pos() -> Vector3:
	if _hero_model != null and _hero_model.has_method("get_bow_release_world_pos"):
		return _hero_model.get_bow_release_world_pos()
	return global_position + Vector3(0.0, 1.48, 0.0)

func set_cooking_stance(active: bool, face_fire_pos: Vector3 = Vector3.ZERO, mode: String = "cook") -> void:
	is_cooking = active
	if active:
		is_fishing = false
		is_chopping = false
		is_harvesting = false
		is_mining = false
		is_petting = false
		_has_click_target = false
		_pending_interact = {}
		_target_ring.visible = false
		velocity = Vector3.ZERO
		_cook_fire_target = face_fire_pos
		_cook_mode = mode
		_cook_anim_phase = 0.0
		if face_fire_pos != Vector3.ZERO:
			face_toward_xz(Vector2(face_fire_pos.x, face_fire_pos.z))
	else:
		_cook_fire_target = Vector3.ZERO
		_cook_mode = "cook"
		_cook_anim_phase = 0.0
	if _hero_model != null:
		if _hero_model.has_method("set_cooking_pose"):
			_hero_model.set_cooking_pose(active, face_fire_pos, 0.0, mode)
		if not active:
			_hero_model.set_locomotion(0.0, false, false)

func update_cooking_anim(phase: float, mode: String = "cook") -> void:
	if not is_cooking:
		return
	_cook_mode = mode
	_cook_anim_phase = phase
	if _hero_model != null and _hero_model.has_method("set_cooking_pose"):
		_hero_model.set_cooking_pose(true, _cook_fire_target, phase, mode)

func _refresh_hero_sprite() -> void:
	_refresh_hero_visuals()

func _dir_to_yaw(dir: String) -> float:
	match dir:
		"up": return PI
		"up_right": return PI * 0.75
		"right": return PI * 0.5
		"down_right": return PI * 0.25
		"down_left": return -PI * 0.25
		"left": return -PI * 0.5
		"up_left": return -PI * 0.75
		_: return 0.0

func _refresh_follower_visuals() -> void:
	if _follower_root == null or _follower_sprite == null:
		return
	if GameState.party.is_empty():
		_follower_root.visible = false
		_follower_species_loaded = ""
		return
	_follower_root.visible = true
	var sp_id: String = str(GameState.party[0].get("species_id", "bramblet"))
	if _follower_species_loaded != sp_id:
		_follower_species_loaded = sp_id
		_follower_walk_tex = GameState.load_crisp_tex("res://assets/sprites/%s-walk.png" % sp_id)
	_apply_follower_sprite(facing_dir, is_sitting)

func _ensure_follower_shader(tex: Texture2D, is_sheet: bool = true, walk_row: int = 0) -> void:
	var cmat := _follower_sprite.material_override as ShaderMaterial
	if cmat == null:
		cmat = ShaderMaterial.new()
		cmat.shader = load("res://shaders/wildkin_walk_3d.gdshader")
		_follower_sprite.material_override = cmat
	cmat.set_shader_parameter("sprite_tex", tex)
	cmat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0))
	cmat.set_shader_parameter("mip_bias", 0.0)
	cmat.set_shader_parameter("sharpen_strength", 0.40)
	cmat.set_shader_parameter("is_sheet", 1 if is_sheet else 0)
	cmat.set_shader_parameter("walk_row", walk_row)
	cmat.set_shader_parameter("tail_phase", _follower_tail_phase)
	cmat.set_shader_parameter("tail_amp", _follower_tail_amp)
	var is_night_ember := (_follower_species_loaded == "blazeling" and GameState.time_of_day != "day" and not is_interior_mode)
	cmat.set_shader_parameter("ember_glow", 0.62 if (is_night_ember and GameState.time_of_day == "night") else (0.48 if is_night_ember else 0.0))
	_update_follower_ember_fx(walk_row)

func _build_follower_ember_fx() -> void:
	# Soft radial crimson-amber halo sprite & gentle ground glint strictly for Blazeling's tail diamond at Dusk/Night!
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var dx := (float(x) - 31.5) / 31.5
			var dy := (float(y) - 31.5) / 31.5
			var d := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.35)
			var col := Color(1.0, lerpf(0.72, 0.24, clampf(d * 1.15, 0.0, 1.0)), lerpf(0.24, 0.04, clampf(d * 1.3, 0.0, 1.0)), a)
			img.set_pixel(x, y, col)
	var htex := ImageTexture.create_from_image(img)
	_follower_ember_halo = Sprite3D.new()
	_follower_ember_halo.name = "BlazelingTailHalo"
	_follower_ember_halo.texture = htex
	_follower_ember_halo.pixel_size = 0.0085
	_follower_ember_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_follower_ember_halo.no_depth_test = false
	_follower_ember_halo.shaded = false
	_follower_ember_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hmat := StandardMaterial3D.new()
	hmat.albedo_texture = htex
	hmat.albedo_color = Color(1.0, 0.48, 0.14, 0.45)
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_follower_ember_halo.material_override = hmat
	_follower_ember_halo.visible = false
	_follower_sprite.add_child(_follower_ember_halo)

	_follower_ember_light = OmniLight3D.new()
	_follower_ember_light.name = "BlazelingTailLight"
	_follower_ember_light.light_color = Color(1.0, 0.42, 0.12)
	_follower_ember_light.light_energy = 0.0
	_follower_ember_light.omni_range = 1.65
	_follower_ember_light.omni_attenuation = 1.65
	_follower_ember_light.shadow_enabled = false
	_follower_ember_light.visible = false
	_follower_sprite.add_child(_follower_ember_light)

func _update_follower_ember_fx(walk_row: int = 0) -> void:
	if _follower_ember_halo == null or _follower_ember_light == null:
		return
	var active := (_follower_species_loaded == "blazeling" and GameState.time_of_day != "day" and not is_interior_mode and _follower_root != null and _follower_root.visible)
	_follower_ember_halo.visible = active
	_follower_ember_light.visible = active
	if not active:
		return
	var t := float(Time.get_ticks_msec()) * 0.001
	var pulse := 0.78 + 0.22 * sin(t * 3.4) + 0.08 * sin(t * 7.8)
	var is_night := (GameState.time_of_day == "night")
	var base_a := 0.26 if is_night else 0.20
	var base_e := 0.28 if is_night else 0.18
	var flip_sign := 1.0 if _follower_sprite.flip_h else -1.0
	var base_x := 0.45 * flip_sign
	var base_y := 0.46 if walk_row == 2 else (0.52 if walk_row == 1 else 0.56)
	var wag_s := sin(_follower_tail_phase) * clampf(_follower_tail_amp, 0.0, 1.3)
	var dx := wag_s * (0.012 if walk_row == 1 else 0.032) * flip_sign
	var dy := wag_s * (0.038 if walk_row == 1 else 0.020)
	_follower_ember_halo.position = Vector3(base_x + dx, base_y + dy, 0.08)
	_follower_ember_halo.scale = Vector3.ONE * ((0.68 if is_night else 0.60) * (0.92 + 0.10 * pulse))
	var hmat := _follower_ember_halo.material_override as StandardMaterial3D
	if hmat != null:
		hmat.albedo_color = Color(1.0, 0.38, 0.10, clampf(base_a * pulse, 0.0, 0.36))
	_follower_ember_light.position = Vector3(base_x + dx, base_y + dy, 0.24)
	_follower_ember_light.light_energy = base_e * pulse

func _set_follower_walk_frame(dir: String, frame_idx: int) -> bool:
	if _follower_walk_tex == null:
		return false
	var cw := float(_follower_walk_tex.get_width()) / 4.0
	var ch := float(_follower_walk_tex.get_height()) / 3.0
	if cw < 32.0 or ch < 32.0:
		return false
	var row := 0
	var flip_h := false
	if dir in ["right", "down_right", "up_right"]:
		row = 1; flip_h = false
	elif dir in ["left", "down_left", "up_left"]:
		row = 1; flip_h = true
	elif dir == "up":
		row = 2; flip_h = false
	else:
		row = 0; flip_h = false
	var world_h := 1.24
	_follower_sprite.texture = _follower_walk_tex
	_follower_sprite.region_enabled = true
	_follower_sprite.region_rect = Rect2(float(frame_idx % 4) * cw, float(row) * ch, cw, ch)
	_follower_sprite.pixel_size = world_h / ch
	_follower_sprite.offset = Vector2(-cw * 0.5, 0.0)
	_follower_sprite.flip_h = flip_h
	_follower_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_ensure_follower_shader(_follower_walk_tex, true, row)
	return true

func _apply_follower_sprite(dir: String, sitting: bool) -> void:
	if _follower_species_loaded.is_empty():
		return
	var sp_id := _follower_species_loaded
	_follower_dir = dir

	# When standing or walking (not seated), use the razor-sharp HD 4x3 directional walk sheet!
	if not sitting and _set_follower_walk_frame(dir, 1):
		return

	var tex_path := "res://assets/sprites/%s.png" % sp_id
	var flip_h := false
	var world_h := 1.18

	if sitting:
		world_h = 1.08
		if dir == "down":
			var cand := "res://assets/sprites/%s-sit-down.png" % sp_id
			if GameState.load_tex(cand) != null:
				tex_path = cand
		elif dir in ["right", "down_right", "up_right"]:
			var cand_r := "res://assets/sprites/%s-sit-right.png" % sp_id
			if GameState.load_tex(cand_r) != null:
				tex_path = cand_r
		elif dir in ["left", "down_left", "up_left"]:
			var cand_l := "res://assets/sprites/%s-sit-right.png" % sp_id
			if GameState.load_tex(cand_l) != null:
				tex_path = cand_l
				flip_h = true
			else:
				flip_h = true
		elif dir == "up":
			var cand_u := "res://assets/sprites/%s-ow-up.png" % sp_id
			if GameState.load_tex(cand_u) != null:
				tex_path = cand_u
	else:
		if dir == "up":
			var cand_u := "res://assets/sprites/%s-ow-up.png" % sp_id
			if GameState.load_tex(cand_u) != null:
				tex_path = cand_u
		elif dir in ["right", "down_right", "up_right"]:
			flip_h = GameState.should_flip_battle_sprite(sp_id, true)
		elif dir in ["left", "down_left", "up_left"]:
			flip_h = GameState.should_flip_battle_sprite(sp_id, false)

	var tex := GameState.load_crisp_tex(tex_path)
	if tex != null:
		_follower_sprite.region_enabled = false
		_follower_sprite.texture = tex
		_follower_sprite.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
		_follower_sprite.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
		_follower_sprite.flip_h = flip_h
		_follower_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_ensure_follower_shader(tex, false, 0)

func snap_follower_beside(offset := Vector3(0.85, 0.0, 0.15)) -> void:
	if _follower_root != null:
		_follower_root.global_position = global_position + offset

func set_interior_visual_scale(hero_scale: float, follower_scale: float) -> void:
	if _hero_model != null:
		_hero_model.scale = Vector3.ONE * hero_scale
	if _follower_root != null:
		_follower_root.scale = Vector3.ONE * follower_scale

func start_encounter_grace(seconds: float = 3.2) -> void:
	_encounter_grace_timer = maxf(_encounter_grace_timer, seconds)
	_grass_step_accum = 0.0

func suppress_world_clicks(duration: float = 0.25) -> void:
	_click_ignore_timer = maxf(_click_ignore_timer, duration)
	_lmb_held = false
	_lmb_hold_time = 0.0
	_lmb_drag_steering = false
	_lmb_sprint_drag = false

func reset_navigation() -> void:
	_has_click_target = false
	_path_waypoints.clear()
	_pending_interact = {}
	_lmb_held = false
	_lmb_hold_time = 0.0
	_lmb_drag_steering = false
	_lmb_sprint_drag = false
	velocity = Vector3.ZERO
	is_sitting = false
	is_fishing = false
	is_chopping = false
	is_harvesting = false
	is_mining = false
	is_cooking = false
	is_petting = false
	_cook_fire_target = Vector3.ZERO
	_cook_mode = "cook"
	_cook_anim_phase = 0.0
	current_bench = {}
	_door_walk_cooldown = 1.15
	if _target_ring != null:
		_target_ring.visible = false
	if _door_ring != null:
		_door_ring.visible = false
	if _hero_model != null:
		if _hero_model.has_method("set_cooking_pose"):
			_hero_model.set_cooking_pose(false)
		if _hero_model.has_method("set_petting_pose"):
			_hero_model.set_petting_pose(false)
		if _hero_model.has_method("set_fishing_pose"):
			_hero_model.set_fishing_pose(false)
		if _hero_model.has_method("set_chopping_pose"):
			_hero_model.set_chopping_pose(false)
		if _hero_model.has_method("set_harvesting_pose"):
			_hero_model.set_harvesting_pose(false)
		if _hero_model.has_method("set_mining_pose"):
			_hero_model.set_mining_pose(false)
		_hero_model.set_locomotion(0.0, false, false)

func face_toward_xz(target_xz: Vector2) -> void:
	var dx := target_xz.x - global_position.x
	var dz := target_xz.y - global_position.z
	if dx * dx + dz * dz < 0.0004:
		return
	_facing_yaw = atan2(dx, dz)
	if absf(dx) > absf(dz):
		facing_dir = "right" if dx > 0.0 else "left"
	else:
		facing_dir = "down" if dz > 0.0 else "up"
	if _hero_model != null:
		_hero_model.set_facing_yaw(_facing_yaw, 0.0, true)
		_hero_model.set_locomotion(0.0, false, false)

func animate_scripted_walk(dir_xz: Vector2, delta: float, step_dist: float = 0.06) -> void:
	scripted_walk_active = true
	if dir_xz.length_squared() > 0.0004:
		_facing_yaw = atan2(dir_xz.x, dir_xz.y)
		if absf(dir_xz.x) > absf(dir_xz.y):
			facing_dir = "right" if dir_xz.x > 0.0 else "left"
		else:
			facing_dir = "down" if dir_xz.y > 0.0 else "up"
		if _hero_model != null:
			_hero_model.set_facing_yaw(_facing_yaw, delta, false)
			_hero_model.set_locomotion(1.0, false, false)
			if _hero_model.has_method("advance_stride"):
				_hero_model.advance_stride(step_dist, dir_xz.x, delta)

func stop_scripted_walk() -> void:
	scripted_walk_active = false
	if _hero_model != null:
		_hero_model.set_locomotion(0.0, false, false)

func play_harvest_bounce() -> void:
	if _hero_model == null:
		return
	var base_s := _hero_model.scale
	var tw := create_tween()
	tw.tween_property(_hero_model, "scale", Vector3(base_s.x * 1.07, base_s.y * 0.91, base_s.z), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_hero_model, "scale", Vector3(base_s.x * 0.96, base_s.y * 1.06, base_s.z), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_hero_model, "scale", base_s, 0.12)

# PUBLIC 3D WORLD LEVEL-UP CELEBRATION (Visible to EVERYONE in the world / multiplayer!)
# Spawns rising golden/emerald magical sparkles, expanding ground ring, warm beacon light, and public 3D "LEVEL UP!" crest!
func play_world_levelup_celebration(skill_id: String, new_level: int) -> void:
	var fx_root := Node3D.new()
	fx_root.name = "WorldLevelUpCelebration"
	add_child(fx_root)

	var accent := Color(1.0, 0.84, 0.24)
	if skill_id == "harvesting":
		accent = Color(0.46, 0.96, 0.42)
	elif skill_id == "fishing":
		accent = Color(0.38, 0.86, 1.0)
	elif skill_id == "mining":
		accent = Color(1.0, 0.72, 0.34)

	# 1. Warm Golden Magical Pillar Light
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.4, 0.4)
	light.light_color = Color(1.0, 0.88, 0.42)
	light.light_energy = 3.2
	light.omni_range = 7.5
	fx_root.add_child(light)

	# 2. Swirling Rising Golden & Skill-Tinted Magic Sparkles (OSRS fireworks/aura feel!)
	var sp_mesh := SphereMesh.new()
	sp_mesh.radius = 0.07; sp_mesh.height = 0.14; sp_mesh.radial_segments = 6; sp_mesh.rings = 4
	var sp_mat := StandardMaterial3D.new()
	sp_mat.albedo_color = Color(1.0, 0.94, 0.56, 0.95)
	sp_mat.emission_enabled = true
	sp_mat.emission = accent.lerp(Color(1.0, 0.86, 0.28), 0.55)
	sp_mat.emission_energy_multiplier = 2.6
	sp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sp_mesh.material = sp_mat

	var burst := CPUParticles3D.new()
	burst.position = Vector3(0.0, 0.25, 0.0)
	burst.amount = 44
	burst.lifetime = 1.65
	burst.one_shot = true
	burst.explosiveness = 0.42
	burst.mesh = sp_mesh
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	burst.emission_ring_radius = 0.92
	burst.emission_ring_inner_radius = 0.35
	burst.emission_ring_height = 0.20
	burst.direction = Vector3(0.0, 1.0, 0.0)
	burst.spread = 28.0
	burst.initial_velocity_min = 1.85
	burst.initial_velocity_max = 3.35
	burst.gravity = Vector3(0.0, -0.65, 0.0)
	burst.scale_amount_min = 0.65
	burst.scale_amount_max = 1.35
	fx_root.add_child(burst)
	burst.emitting = true

	# 3. Expanding Glowing Golden Aura Ring around hero's boots
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62; tm.outer_radius = 0.78; tm.rings = 28; tm.ring_segments = 8
	ring.mesh = tm
	ring.scale = Vector3(0.45, 0.16, 0.45)
	ring.position = Vector3(0.0, 0.08, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.88, 0.32, 0.90)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.82, 0.22)
	rmat.emission_energy_multiplier = 2.2
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx_root.add_child(ring)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(2.35, 0.10, 2.35), 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 1.25).set_delay(0.25)
	tw.tween_property(light, "light_energy", 0.0, 1.80).set_delay(0.60)
	tw.chain().tween_callback(fx_root.queue_free)

func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		return

	# Trackpad / Mobile Pinch-to-Zoom!
	if event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		adjust_zoom((1.0 - mg.factor) * 1.6)
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touch_points[st.index] = st.position
		else:
			_touch_points.erase(st.index)
			_last_pinch_dist = 0.0
		if _touch_points.size() == 2:
			var pts := _touch_points.values()
			_last_pinch_dist = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
			return
	elif event is InputEventScreenDrag and _touch_points.size() == 2:
		var sd := event as InputEventScreenDrag
		_touch_points[sd.index] = sd.position
		var pts := _touch_points.values()
		var cur_dist := (pts[0] as Vector2).distance_to(pts[1] as Vector2)
		if _last_pinch_dist > 10.0:
			var delta_p := (_last_pinch_dist - cur_dist) * 0.0045
			adjust_zoom(delta_p)
		_last_pinch_dist = cur_dist
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				if get_viewport().gui_get_hovered_control() == null:
					adjust_zoom(-0.16)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				if get_viewport().gui_get_hovered_control() == null:
					adjust_zoom(0.16)
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				if _click_ignore_timer > 0.0:
					return
				_lmb_held = true
				_lmb_hold_time = 0.0
				_lmb_drag_steering = false
				_lmb_sprint_drag = false
				_lmb_down_screen_pos = mb.position
				_handle_world_click(mb.position)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_lmb_held = false
			_lmb_hold_time = 0.0
			if _lmb_drag_steering:
				_lmb_drag_steering = false
				_lmb_sprint_drag = false
				_has_click_target = false
				_path_waypoints.clear()
				if _target_ring != null:
					_target_ring.visible = false

	if event.is_action_pressed("interact"):
		if is_sitting:
			stand_up_from_bench()
			return
		if is_fishing or is_chopping or is_harvesting or is_mining or is_cooking:
			return
		var near := _find_nearest_interactable(global_position, 2.85)
		if not near.is_empty():
			if str(near.get("kind", "")) == "village_pet":
				var pw_xz: Vector2 = near.get("walk_xz", near["pos_xz"])
				if Vector2(global_position.x, global_position.z).distance_to(pw_xz) > 0.26:
					_set_click_destination(Vector3(pw_xz.x, global_position.y, pw_xz.y))
					_pending_interact = near
					return
			if str(near.get("kind", "")) == "timber_tree" and not bool(near.get("is_felled", false)) and GameState.has_equipped_or_belt_tool("woodcutting_axe"):
				var tr_xz_e: Vector2 = near["pos_xz"]
				var p_xz_e := Vector2(global_position.x, global_position.z)
				if p_xz_e.distance_to(tr_xz_e) > 1.95:
					var side_spot := _compute_tree_chop_spot(tr_xz_e)
					near["walk_xz"] = side_spot
					_set_click_destination(Vector3(side_spot.x, global_position.y, side_spot.y))
					_pending_interact = near
					return
			_execute_interaction(near)

func _handle_world_click(screen_pos: Vector2) -> void:
	if _camera == null:
		return
	if is_sitting:
		stand_up_from_bench()
	if is_fishing:
		set_fishing_stance(false)
		fishing_cancelled.emit()
	if is_chopping:
		set_chopping_stance(false)
		chopping_cancelled.emit()
	if is_harvesting:
		set_harvesting_stance(false)
		harvesting_cancelled.emit()
	if is_mining:
		set_mining_stance(false)
		mining_cancelled.emit()
	if is_petting:
		set_petting_stance(false)
	if is_cooking:
		set_cooking_stance(false)
		cooking_cancelled.emit()

	# 1. Screen-Space Direct Click Checks: Hunting Loot Satchels FIRST (never blocked by cabins/mushrooms/trees!), then NPC, Door, Chair, Portal, Campfire, Mining, Harvest, Tree!
	var clicked_obj := _find_screen_clicked_loot_bag(screen_pos) if not is_interior_mode else {}
	if clicked_obj.is_empty():
		clicked_obj = _find_screen_clicked_npc(screen_pos)
	if clicked_obj.is_empty():
		clicked_obj = _find_screen_clicked_door(screen_pos)
	if clicked_obj.is_empty():
		clicked_obj = _find_screen_clicked_chair(screen_pos)
	if clicked_obj.is_empty():
		clicked_obj = _find_screen_clicked_portal(screen_pos)
	if clicked_obj.is_empty() and not is_interior_mode:
		clicked_obj = _find_screen_clicked_campfire(screen_pos)
	if clicked_obj.is_empty() and not is_interior_mode:
		clicked_obj = _find_screen_clicked_mining_vein(screen_pos)
	if clicked_obj.is_empty() and not is_interior_mode:
		clicked_obj = _find_screen_clicked_harvest_node(screen_pos)
	if clicked_obj.is_empty() and not is_interior_mode:
		clicked_obj = _find_screen_clicked_timber_tree(screen_pos)
	if clicked_obj.is_empty() and not is_interior_mode:
		clicked_obj = _find_screen_clicked_fishing_spot(screen_pos)
	var hit_pos := Vector3.ZERO
	if not clicked_obj.is_empty():
		var live_xz: Vector2 = clicked_obj["pos_xz"]
		var npc_y: float = float(clicked_obj.get("pos_y", global_position.y))
		hit_pos = Vector3(live_xz.x, npc_y, live_xz.y)
	else:
		var ray_from := _camera.project_ray_origin(screen_pos)
		var ray_dir := _camera.project_ray_normal(screen_pos)
		var ray_to := ray_from + ray_dir * 160.0
		var space := get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
		query.collision_mask = 1
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			if is_interior_mode or absf(ray_dir.y) < 0.001:
				return
			var plane_t := (global_position.y - ray_from.y) / ray_dir.y
			if plane_t <= 0.0 or plane_t > 260.0:
				return
			hit_pos = ray_from + ray_dir * plane_t
		else:
			hit_pos = hit["position"]
		clicked_obj = _find_clicked_interactable(hit_pos)
		if clicked_obj.is_empty() and not is_interior_mode:
			clicked_obj = _find_beyond_border_zone_gate(hit_pos)

	if not clicked_obj.is_empty():
		interactable_clicked.emit(clicked_obj)
		var walk_xz: Vector2 = clicked_obj.get("walk_xz", clicked_obj["pos_xz"])
		var ring_xz: Vector2 = clicked_obj.get("ring_xz", clicked_obj["pos_xz"])
		var ring_y: float = float(clicked_obj.get("pos_y", maxf(hit_pos.y, 0.0)))
		var clicked_kind := str(clicked_obj.get("kind", ""))

		# For Building Doors: lock the glowing upright gold circle DEAD-CENTER on the painted door!
		if clicked_kind == "door":
			var d_data: Dictionary = clicked_obj.get("door_data", {})
			var door_cy: float = float(d_data.get("door_y", 1.48)) + 0.55
			if _target_ring != null:
				_target_ring.visible = false
			if _door_ring != null:
				_door_ring.global_position = Vector3(ring_xz.x, ring_y + door_cy, ring_xz.y + 0.16)
				_door_ring.visible = true
			var p_xz_d := Vector2(global_position.x, global_position.z)
			if p_xz_d.distance_to(walk_xz) <= 0.95 or p_xz_d.distance_to(ring_xz) <= 1.25:
				_has_click_target = false
				_path_waypoints.clear()
				_pending_interact = {}
				velocity = Vector3.ZERO
				face_toward_xz(ring_xz)
				var door_cap := clicked_obj
				get_tree().create_timer(0.16).timeout.connect(func():
					if is_instance_valid(self) and not input_locked:
						_execute_interaction(door_cap)
				)
				return
			_set_click_destination(Vector3(walk_xz.x, ring_y, walk_xz.y))
			_pending_interact = clicked_obj
			return

		if _door_ring != null:
			_door_ring.visible = false

		# For Ground Hunting Loot Satchels: open IMMEDIATELY if within 2.65m, otherwise route cleanly to the nearest clear side and open the instant we arrive within 2.35m!
		if clicked_kind == "hunting_loot_bag":
			var bag_xz: Vector2 = clicked_obj["pos_xz"]
			var p_xz_b := Vector2(global_position.x, global_position.z)
			if p_xz_b.distance_to(bag_xz) <= 2.65:
				reset_navigation()
				face_toward_xz(bag_xz)
				_execute_interaction(clicked_obj)
				return
			var approach_xz := bag_xz
			if pathfinder != null and pathfinder.has_method("is_walkable_xz") and not pathfinder.is_walkable_xz(approach_xz.x, approach_xz.y):
				var best_a := approach_xz
				var best_ad := 99999.0
				for r_a: float in [1.15, 1.75]:
					for ang_a: float in [0.0, 45.0, 90.0, 135.0, 180.0, -135.0, -90.0, -45.0]:
						var rad_a := deg_to_rad(ang_a)
						var ca := bag_xz + Vector2(cos(rad_a) * r_a, sin(rad_a) * r_a)
						if pathfinder.is_walkable_xz(ca.x, ca.y):
							var da := p_xz_b.distance_to(ca)
							if da < best_ad:
								best_ad = da
								best_a = ca
				approach_xz = best_a
			clicked_obj["walk_xz"] = approach_xz
			_set_click_destination(Vector3(approach_xz.x, ring_y, approach_xz.y))
			_pending_interact = clicked_obj
			_place_target_ring(bag_xz, ring_y, 0.10)
			return

		# For World Quest Objectives (Old Garrick's woodpile, Barnaby's Brass Reel, future quest props):
		# Hide the duplicate ground circle & let the universal golden ripple/flare on the objective confirm the click!
		if clicked_kind == "garrick_woodpile" or bool(clicked_obj.get("is_quest_objective", false)):
			if _target_ring != null:
				_target_ring.visible = false
			var p_xz_wp := Vector2(global_position.x, global_position.z)
			if p_xz_wp.distance_to(walk_xz) <= 1.25 or p_xz_wp.distance_to(clicked_obj["pos_xz"]) <= 2.25:
				_execute_interaction(clicked_obj)
				return
			_set_click_destination(Vector3(walk_xz.x, ring_y, walk_xz.y))
			_pending_interact = clicked_obj
			return

		# For Interior Exit Rugs & Staircases: if already standing on/near the rug or steps, trigger immediately!
		if clicked_kind in ["exit_door", "stairs_up", "stairs_down"]:
			var p_xz0 := Vector2(global_position.x, global_position.z)
			if p_xz0.distance_to(walk_xz) <= 1.35 or p_xz0.distance_to(clicked_obj["pos_xz"]) <= 1.65:
				_target_ring.global_position = Vector3(ring_xz.x, ring_y + 0.06, ring_xz.y)
				_target_ring.visible = true
				_execute_interaction(clicked_obj)
				return

		# For Active Fishing Spots: dynamically pick the nearest safe bank point on the player's CURRENT side of the river!
		if clicked_kind == "fishing":
			if not GameState.has_equipped_or_belt_tool("fishing_rod"):
				_execute_interaction(clicked_obj)
				return
			var p_xz_f := Vector2(global_position.x, global_position.z)
			if bool(clicked_obj.get("fixed_bank", false)):
				# High canyon-rim fishing spots supply verified safe grassy rim stand points (never route down vertical cliffs!)
				var candidates: Array[Vector2] = []
				if clicked_obj.has("bank_west"):
					candidates.append(clicked_obj["bank_west"])
				if clicked_obj.has("bank_east"):
					candidates.append(clicked_obj["bank_east"])
				if not candidates.is_empty():
					var best_b: Vector2 = candidates[0]
					var best_bd := p_xz_f.distance_to(best_b)
					for cb in candidates:
						var d := p_xz_f.distance_to(cb)
						if d < best_bd:
							best_bd = d
							best_b = cb
					walk_xz = best_b
					clicked_obj["walk_xz"] = walk_xz
			elif pathfinder != null and pathfinder.has_method("find_nearest_bank_point"):
				var sp_xz: Vector2 = clicked_obj["pos_xz"]
				var dyn_bank: Vector3 = pathfinder.find_nearest_bank_point(global_position, Vector3(sp_xz.x, float(clicked_obj.get("water_y", -0.54)), sp_xz.y))
				walk_xz = Vector2(dyn_bank.x, dyn_bank.z)
				clicked_obj["walk_xz"] = walk_xz
			var fish_water_y: float = float(clicked_obj.get("water_y", -0.26))
			if p_xz_f.distance_to(walk_xz) <= 1.85:
				_target_ring.global_position = Vector3(ring_xz.x, fish_water_y, ring_xz.y)
				_target_ring.visible = true
				_execute_interaction(clicked_obj)
				return
			var dest_f := Vector3(walk_xz.x, float(clicked_obj.get("bank_y", global_position.y)), walk_xz.y)
			_set_click_destination(dest_f)
			_pending_interact = clicked_obj
			_target_ring.global_position = Vector3(ring_xz.x, fish_water_y, ring_xz.y)
			_target_ring.visible = true
			return

		# For Player-Made Campfires: open immediately if already standing beside the fire on ANY side, else route to closest clear side!
		if clicked_kind == "cooking_fire":
			var cf_xz: Vector2 = clicked_obj["pos_xz"]
			var p_xz_cf := Vector2(global_position.x, global_position.z)
			if p_xz_cf.distance_to(cf_xz) <= 2.25:
				_place_target_ring(ring_xz, ring_y, 0.10)
				_execute_interaction(clicked_obj)
				return
			walk_xz = _compute_harvest_stand_spot(cf_xz, false)
			clicked_obj["walk_xz"] = walk_xz
			_set_click_destination(Vector3(walk_xz.x, ring_y, walk_xz.y))
			_pending_interact = clicked_obj
			_place_target_ring(ring_xz, ring_y, 0.10)
			return

		# For Minable Ore Vein Boulders: step cleanly to East/West profile flank so pickaxe swings clearly into the rock!
		if clicked_kind == "mining_vein":
			if not bool(clicked_obj.get("active", true)):
				return
			if not GameState.has_equipped_or_belt_tool("mining_pickaxe"):
				_execute_interaction(clicked_obj)
				return
			var mv_xz: Vector2 = clicked_obj["pos_xz"]
			var p_xz_m := Vector2(global_position.x, global_position.z)
			walk_xz = _compute_mining_stand_spot(mv_xz)
			clicked_obj["walk_xz"] = walk_xz
			if p_xz_m.distance_to(walk_xz) <= 0.38:
				_place_target_ring(ring_xz, ring_y, 0.10)
				_execute_interaction(clicked_obj)
				return
			_set_click_destination(Vector3(walk_xz.x, ring_y, walk_xz.y))
			_pending_interact = clicked_obj
			_place_target_ring(ring_xz, ring_y, 0.10)
			return

		# For Harvestable Fruit Trees, Berry Bushes, Mushrooms & Herbs: stand cleanly beside the node!
		if clicked_kind == "harvest_node":
			if not bool(clicked_obj.get("is_depleted", false)) and not GameState.has_equipped_or_belt_tool("harvesting_sickle"):
				_execute_interaction(clicked_obj)
				return
			var hn_xz: Vector2 = clicked_obj["pos_xz"]
			var p_xz_h := Vector2(global_position.x, global_position.z)
			walk_xz = _compute_harvest_stand_spot(hn_xz, bool(clicked_obj.get("is_tree", false)))
			clicked_obj["walk_xz"] = walk_xz
			if p_xz_h.distance_to(walk_xz) <= 0.24:
				_place_target_ring(ring_xz, ring_y, 0.10)
				_execute_interaction(clicked_obj)
				return
			_set_click_destination(Vector3(walk_xz.x, ring_y, walk_xz.y))
			_pending_interact = clicked_obj
			_place_target_ring(ring_xz, ring_y, 0.10)
			return

		# For Choppable Timber Trees: dynamically pick the closest clear standing spot right beside the trunk!
		if clicked_kind == "timber_tree":
			if not bool(clicked_obj.get("is_felled", false)) and not GameState.has_equipped_or_belt_tool("woodcutting_axe"):
				_execute_interaction(clicked_obj)
				return
			var tr_xz: Vector2 = clicked_obj["pos_xz"]
			var p_xz_t := Vector2(global_position.x, global_position.z)
			walk_xz = _compute_tree_chop_spot(tr_xz)
			clicked_obj["walk_xz"] = walk_xz
			if p_xz_t.distance_to(walk_xz) <= 0.40:
				_place_target_ring(ring_xz + Vector2(0.0, 0.16), ring_y, 0.16)
				_execute_interaction(clicked_obj)
				return
			_set_click_destination(Vector3(walk_xz.x, ring_y, walk_xz.y))
			_pending_interact = clicked_obj
			_place_target_ring(ring_xz + Vector2(0.0, 0.16), ring_y, 0.16)
			return

		# For Benches & Interior Chairs: if already standing right in front of the seat, sit down immediately!
		if clicked_kind == "bench":
			var p_xz_s := Vector2(global_position.x, global_position.z)
			if p_xz_s.distance_to(walk_xz) <= 1.05:
				_execute_interaction(clicked_obj)
				return

		# For Village Pets (Cinnamon the Cat & Barley the Barn Dog): walk ALL the way up right beside the pet before kneeling!
		if clicked_kind == "wild_prey":
			var prey_sp := str(clicked_obj.get("species", ""))
			var max_bow_r := GameState.get_effective_bow_range(prey_sp)
			var p_xz_h := Vector2(global_position.x, global_position.z)
			var prey_xz: Vector2 = clicked_obj["pos_xz"]
			if p_xz_h.distance_to(prey_xz) <= max_bow_r and has_clear_shot_los(p_xz_h, prey_xz):
				# Already in bow range WITH an unobstructed line of sight — STOP IMMEDIATELY & aim!
				reset_navigation()
				face_toward_xz(prey_xz)
				_execute_interaction(clicked_obj)
				return
			# Otherwise walk smoothly around houses/trees/obstacles to the nearest clear-shot vantage within bow range!
			var stop_xz := _find_clear_shot_vantage(p_xz_h, prey_xz, max_bow_r)
			_set_click_destination(Vector3(stop_xz.x, ring_y, stop_xz.y))
			_pending_interact = clicked_obj
			_target_ring.global_position = Vector3(prey_xz.x, ring_y + 0.06, prey_xz.y)
			_target_ring.visible = true
			return

		if clicked_kind == "village_pet":
			var p_xz_pet := Vector2(global_position.x, global_position.z)
			if p_xz_pet.distance_to(walk_xz) <= 0.24:
				_execute_interaction(clicked_obj)
				return
			_set_click_destination(Vector3(walk_xz.x, ring_y, walk_xz.y))
			_pending_interact = clicked_obj
			_target_ring.global_position = Vector3(ring_xz.x, ring_y + 0.06, ring_xz.y)
			_target_ring.visible = true
			return

		# For NPCs: ALWAYS approach cleanly to a true face-to-face spot (directly in front for front-facing NPCs, or side/front for 4-dir NPCs!)
		var is_npc_click := (clicked_kind == "npc" or bool(clicked_obj.get("is_npc", false)))
		if is_npc_click and not bool(clicked_obj.get("fixed_walk", false)):
			var live_pos: Vector2 = clicked_obj["pos_xz"]
			ring_xz = live_pos
			walk_xz = _compute_npc_face_to_face_spot(clicked_obj, live_pos)
			# If already standing right at the face-to-face spot, lock gaze & talk immediately!
			var p_xz := Vector2(global_position.x, global_position.z)
			if p_xz.distance_to(walk_xz) <= 0.72:
				_target_ring.global_position = Vector3(ring_xz.x, ring_y + 0.06, ring_xz.y)
				_target_ring.visible = true
				_execute_interaction(clicked_obj)
				return

		var dest := Vector3(walk_xz.x, ring_y, walk_xz.y)
		_set_click_destination(dest)
		_pending_interact = clicked_obj
		# For route exit zone gates (including clicks past the border onto the continuing road!), show the gold
		# click circle RIGHT WHERE THE PLAYER CLICKED so it feels completely open & seamless until the load screen triggers!
		if clicked_kind == "zone_gate" and not str(clicked_obj.get("id", "")).ends_with("_sign"):
			var vis_ring_x := clampf(hit_pos.x, world_bounds_min.x - 42.0, world_bounds_max.x + 42.0)
			var vis_ring_z := clampf(hit_pos.z, world_bounds_min.y - 42.0, world_bounds_max.y + 42.0)
			_visual_click_xz = Vector2(vis_ring_x, vis_ring_z)
			_has_visual_click_xz = true
			_target_ring.global_position = Vector3(vis_ring_x, maxf(hit_pos.y, 0.0) + 0.12, vis_ring_z)
		else:
			_has_visual_click_xz = false
			# Place glowing gold click ring directly on the NPC's feet / target spot!
			_target_ring.global_position = Vector3(ring_xz.x, ring_y + 0.06, ring_xz.y)
		_target_ring.visible = true
		return

	# Check if clicking plain river/pond water (never intercept wooden piers or bridges!)
	if not is_interior_mode and pathfinder != null and pathfinder.has_method("is_river_water"):
		var on_pier: bool = pathfinder.has_method("is_on_pier_xz") and bool(pathfinder.is_on_pier_xz(hit_pos.x, hit_pos.z))
		if not on_pier and hit_pos.y < 0.08 and pathfinder.is_river_water(hit_pos.x, hit_pos.z):
			_pending_interact = {}
			if _door_ring != null:
				_door_ring.visible = false
			water_clicked.emit(hit_pos)
			return

	# Normal ground click-to-move with road-aware A* pathfinding!
	# Preserve the exact clicked ground point for the visual gold ring if clicking slightly past an open border road,
	# while clamping the actual walkable A* destination cleanly to the playable border.
	var raw_click_pos := hit_pos
	if not is_interior_mode:
		hit_pos.x = clampf(hit_pos.x, world_bounds_min.x + 0.4, world_bounds_max.x - 0.4)
		hit_pos.z = clampf(hit_pos.z, world_bounds_min.y + 0.4, world_bounds_max.y - 0.4)
	_pending_interact = {}
	if _door_ring != null:
		_door_ring.visible = false
	_set_click_destination(hit_pos)
	var par_ug := get_parent()
	var is_ug: bool = (not is_interior_mode and par_ug != null and par_ug.has_method("_is_underground_zone") and bool(par_ug.call("_is_underground_zone")))
	var ring_pos := hit_pos
	if is_ug and not _path_waypoints.is_empty():
		var fwp: Vector3 = _path_waypoints[_path_waypoints.size() - 1]
		ring_pos = Vector3(fwp.x, global_position.y, fwp.z)
		_has_visual_click_xz = false
	elif not is_interior_mode and raw_click_pos.distance_to(hit_pos) > 0.15:
		ring_pos = Vector3(
			clampf(raw_click_pos.x, world_bounds_min.x - 42.0, world_bounds_max.x + 42.0),
			maxf(raw_click_pos.y, 0.0),
			clampf(raw_click_pos.z, world_bounds_min.y - 42.0, world_bounds_max.y + 42.0)
		)
		_visual_click_xz = Vector2(ring_pos.x, ring_pos.z)
		_has_visual_click_xz = true
	else:
		_has_visual_click_xz = false
	_place_target_ring(Vector2(ring_pos.x, ring_pos.z), ring_pos.y, 0.12)

func _place_target_ring(xz: Vector2, fallback_y: float, lift: float = 0.10) -> void:
	if _target_ring == null:
		return
	var y_use := fallback_y
	var surf_n := Vector3.UP
	if not is_interior_mode:
		var par := get_parent()
		var is_ug_ring: bool = (par != null and par.has_method("_is_underground_zone") and bool(par.call("_is_underground_zone")))
		if is_ug_ring:
			# Underground caves have a flat floor surrounded by steep 5m walls — keep the ring flush on the floor (NEVER climbing walls!)
			_target_ring.global_position = Vector3(xz.x, maxf(global_position.y, 0.0) + 0.08, xz.y)
			_target_ring.basis = Basis.IDENTITY
			_target_ring.visible = true
			return
		if par != null and (par.has_method("_sample_walkable_y") or par.has_method("_sample_ground_y")):
			var fn := "_sample_walkable_y" if par.has_method("_sample_walkable_y") else "_sample_ground_y"
			var d := 0.48
			var hc := float(par.call(fn, xz.x, xz.y))
			var h_l := float(par.call(fn, xz.x - d, xz.y))
			var h_r := float(par.call(fn, xz.x + d, xz.y))
			var h_b := float(par.call(fn, xz.x, xz.y - d))
			var h_f := float(par.call(fn, xz.x, xz.y + d))
			var max_p := maxf(maxf(h_l, h_r), maxf(h_b, h_f))
			# Sit cleanly above the highest edge of any hillside slope so the gold circle NEVER clips underground!
			y_use = maxf(hc, max_p - 0.02)
			surf_n = Vector3(h_l - h_r, 2.0 * d, h_b - h_f).normalized()
	_target_ring.global_position = Vector3(xz.x, y_use + lift, xz.y)
	if surf_n.dot(Vector3.UP) < 0.9995:
		var x_ax := Vector3.RIGHT.slide(surf_n).normalized()
		var z_ax := x_ax.cross(surf_n).normalized()
		_target_ring.basis = Basis(x_ax, surf_n, z_ax)
	else:
		_target_ring.basis = Basis.IDENTITY
	_target_ring.visible = true

func _compute_tree_chop_spot(tree_xz: Vector2) -> Vector2:
	# True 4-Directional tree chopping (South head-on showing back, West, East, and North).
	# Tree trunk collider is r=0.68 + pathfinder pad=0.56 -> 1.24m blocked radius (+ up to 0.25m grid snap),
	# so primary cardinal spots sit at 1.46m with a 1.68m cardinal backup ring so South NEVER falls back to West!
	var p_xz := Vector2(global_position.x, global_position.z)
	var candidates: Array[Dictionary] = [
		{"pos": tree_xz + Vector2(0.0, 1.48),   "bias": 0.0},  # South head-on snug (faces North — back view!)
		{"pos": tree_xz + Vector2(-1.44, 0.08), "bias": 0.0},  # West flank snug (faces East)
		{"pos": tree_xz + Vector2(1.44, 0.08),  "bias": 0.0},  # East flank snug (faces West)
		{"pos": tree_xz + Vector2(0.0, -1.44),  "bias": 0.12}, # North flank snug (faces South)
		{"pos": tree_xz + Vector2(0.0, 1.72),   "bias": 0.10}, # South head-on grid-safe fallback
		{"pos": tree_xz + Vector2(-1.68, 0.08), "bias": 0.10}, # West grid-safe fallback
		{"pos": tree_xz + Vector2(1.68, 0.08),  "bias": 0.10}, # East grid-safe fallback
		{"pos": tree_xz + Vector2(0.0, -1.68),  "bias": 0.22}, # North grid-safe fallback
		{"pos": tree_xz + Vector2(-1.28, 0.88), "bias": 0.35},
		{"pos": tree_xz + Vector2(1.28, 0.88),  "bias": 0.35},
		{"pos": tree_xz + Vector2(-1.32, -0.78),"bias": 0.55},
		{"pos": tree_xz + Vector2(1.32, -0.78), "bias": 0.55},
	]
	var best: Vector2 = candidates[0]["pos"]
	var best_score := 99999.0
	for entry in candidates:
		var c: Vector2 = entry["pos"]
		var blocked := false
		if pathfinder != null and pathfinder.has_method("is_walkable_xz"):
			if not pathfinder.is_walkable_xz(c.x, c.y):
				blocked = true
		elif pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(c.x, c.y):
			blocked = true
		if not blocked:
			var sc := p_xz.distance_to(c) + float(entry["bias"])
			if sc < best_score:
				best_score = sc
				best = c
	if best_score >= 99998.0:
		for ang_deg in [90.0, 0.0, 180.0, -90.0, 45.0, 135.0, -45.0, -135.0]:
			var rad := deg_to_rad(ang_deg)
			var c2 := tree_xz + Vector2(cos(rad) * 1.92, sin(rad) * 1.92)
			if pathfinder == null or not pathfinder.has_method("is_walkable_xz") or pathfinder.is_walkable_xz(c2.x, c2.y):
				var sc2 := p_xz.distance_to(c2)
				if sc2 < best_score:
					best_score = sc2
					best = c2
	return best

func _compute_mining_stand_spot(node_xz: Vector2) -> Vector2:
	# True 4-Directional mining spots (South head-on, West, East, and North) with grid-safe fallback ring!
	var p_xz := Vector2(global_position.x, global_position.z)
	var candidates: Array[Dictionary] = [
		{"pos": node_xz + Vector2(0.0, 1.24),   "bias": 0.0},  # South head-on (faces North — back view!)
		{"pos": node_xz + Vector2(-1.20, 0.08), "bias": 0.0},  # West flank (faces East)
		{"pos": node_xz + Vector2(1.20, 0.08),  "bias": 0.0},  # East flank (faces West)
		{"pos": node_xz + Vector2(0.0, -1.20),  "bias": 0.12}, # North flank (faces South)
		{"pos": node_xz + Vector2(0.0, 1.50),   "bias": 0.10}, # South grid-safe fallback
		{"pos": node_xz + Vector2(-1.48, 0.08), "bias": 0.10}, # West grid-safe fallback
		{"pos": node_xz + Vector2(1.48, 0.08),  "bias": 0.10}, # East grid-safe fallback
		{"pos": node_xz + Vector2(0.0, -1.48),  "bias": 0.22}, # North grid-safe fallback
		{"pos": node_xz + Vector2(-1.08, 0.62), "bias": 0.45},
		{"pos": node_xz + Vector2(1.08, 0.62),  "bias": 0.45},
	]
	var best: Vector2 = candidates[0]["pos"]
	var best_score := 99999.0
	for entry in candidates:
		var c: Vector2 = entry["pos"]
		var ok := true
		if pathfinder != null and pathfinder.has_method("is_walkable_xz"):
			ok = pathfinder.is_walkable_xz(c.x, c.y)
		elif pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(c.x, c.y):
			ok = false
		if ok:
			var sc := p_xz.distance_to(c) + float(entry["bias"])
			if sc < best_score:
				best_score = sc
				best = c
	if best_score >= 99998.0:
		for ang_deg in [0.0, 180.0, 45.0, 135.0, -45.0, -135.0, 90.0, -90.0]:
			var rad := deg_to_rad(ang_deg)
			var c2 := node_xz + Vector2(cos(rad) * 1.48, sin(rad) * 1.48)
			if pathfinder == null or not pathfinder.has_method("is_walkable_xz") or pathfinder.is_walkable_xz(c2.x, c2.y):
				var sc2 := p_xz.distance_to(c2)
				if sc2 < best_score:
					best_score = sc2
					best = c2
	return best

func _compute_harvest_stand_spot(node_xz: Vector2, is_tree: bool) -> Vector2:
	if is_tree:
		return _compute_tree_chop_spot(node_xz)
	# True 4-Directional tight cardinal stand spots right beside mushrooms, herbs, bushes & ore veins!
	var p_xz := Vector2(global_position.x, global_position.z)
	var candidates: Array[Dictionary] = [
		{"pos": node_xz + Vector2(-0.92, 0.06), "bias": 0.0},  # West (faces East — crisp side-profile harvest!)
		{"pos": node_xz + Vector2(0.92, 0.06),  "bias": 0.0},  # East (faces West — crisp side-profile harvest!)
		{"pos": node_xz + Vector2(0.0, -0.88),  "bias": 0.22}, # North (faces South — front kneeling view!)
		{"pos": node_xz + Vector2(0.0, 0.88),   "bias": 0.34}, # South (faces North — tight straight-North kneeling!)
		{"pos": node_xz + Vector2(-0.82, 0.56), "bias": 0.45},
		{"pos": node_xz + Vector2(0.82, 0.56),  "bias": 0.45},
	]
	var best: Vector2 = candidates[0]["pos"]
	var best_score := 99999.0
	for entry in candidates:
		var c: Vector2 = entry["pos"]
		var ok := true
		if pathfinder != null and pathfinder.has_method("is_walkable_xz"):
			ok = pathfinder.is_walkable_xz(c.x, c.y)
		elif pathfinder != null and pathfinder.has_method("is_river_water") and pathfinder.is_river_water(c.x, c.y):
			ok = false
		if ok:
			var sc := p_xz.distance_to(c) + float(entry["bias"])
			if sc < best_score:
				best_score = sc
				best = c
	if best_score >= 99998.0:
		for ang_deg in [0.0, 180.0, 45.0, 135.0, -45.0, -135.0, 90.0, -90.0]:
			var rad := deg_to_rad(ang_deg)
			var c2 := node_xz + Vector2(cos(rad) * 1.48, sin(rad) * 1.48)
			if pathfinder == null or not pathfinder.has_method("is_walkable_xz") or pathfinder.is_walkable_xz(c2.x, c2.y):
				var sc2 := p_xz.distance_to(c2)
				if sc2 < best_score:
					best_score = sc2
					best = c2
	return best

func _find_screen_clicked_fishing_spot(screen_pos: Vector2) -> Dictionary:
	# Pinpoint 3D-to-screen click test directly on each active fishing spot's EXACT water surface height
	# (eliminates deep-gorge orthographic parallax error where ground raycasts hit the riverbed far below!).
	if _camera == null:
		return {}
	var best: Dictionary = {}
	var best_dist := 54.0
	for item in interactables:
		if str(item.get("kind", "")) != "fishing":
			continue
		if not bool(item.get("active", true)):
			continue
		var wxz: Vector2 = item["pos_xz"]
		var wy: float = float(item.get("water_y", -0.50))
		var wp := Vector3(wxz.x, wy, wxz.y)
		if _camera.is_position_behind(wp):
			continue
		var sp := _camera.unproject_position(wp)
		var d := screen_pos.distance_to(sp)
		if d < best_dist:
			best_dist = d
			best = item
	return best

func _find_screen_clicked_campfire(screen_pos: Vector2) -> Dictionary:
	if _camera == null:
		return {}
	var best: Dictionary = {}
	var best_score := 99999.0
	for item in interactables:
		var ikind := str(item.get("kind", ""))
		if ikind != "cooking_fire" and ikind != "garrick_woodpile":
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var py: float = float(item.get("pos_y", 0.0))
		var base_w := Vector3(pos_xz.x, py, pos_xz.y)
		var top_w := Vector3(pos_xz.x, py + 1.45, pos_xz.y)
		if _camera.is_position_behind(base_w):
			continue
		var base_s := _camera.unproject_position(base_w)
		var top_s := _camera.unproject_position(top_w)
		var span_h := maxf(44.0, absf(base_s.y - top_s.y))
		var half_w := clampf(span_h * 0.65, 32.0, 82.0)
		var min_x := minf(base_s.x, top_s.x) - half_w
		var max_x := maxf(base_s.x, top_s.x) + half_w
		var min_y := minf(top_s.y, base_s.y) - 12.0
		var max_y := maxf(top_s.y, base_s.y) + 16.0
		if screen_pos.x >= min_x and screen_pos.x <= max_x and screen_pos.y >= min_y and screen_pos.y <= max_y:
			var center := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
			var score := screen_pos.distance_to(center)
			if score < best_score:
				best_score = score
				best = item
	return best

func _find_screen_clicked_mining_vein(screen_pos: Vector2) -> Dictionary:
	if _camera == null:
		return {}
	var best: Dictionary = {}
	var best_score := 99999.0
	for item in interactables:
		if str(item.get("kind", "")) != "mining_vein":
			continue
		if not bool(item.get("active", true)):
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var py: float = float(item.get("pos_y", 0.0))
		var hit_h := float(item.get("world_h", 1.40))
		var base_w := Vector3(pos_xz.x, py, pos_xz.y)
		var top_w := Vector3(pos_xz.x, py + hit_h, pos_xz.y)
		if _camera.is_position_behind(base_w):
			continue
		var base_s := _camera.unproject_position(base_w)
		var top_s := _camera.unproject_position(top_w)
		var span_h := maxf(40.0, absf(base_s.y - top_s.y))
		var half_w := clampf(span_h * 0.62, 28.0, 78.0)
		var min_x := minf(base_s.x, top_s.x) - half_w
		var max_x := maxf(base_s.x, top_s.x) + half_w
		var min_y := minf(top_s.y, base_s.y) - 10.0
		var max_y := maxf(top_s.y, base_s.y) + 16.0
		if screen_pos.x >= min_x and screen_pos.x <= max_x and screen_pos.y >= min_y and screen_pos.y <= max_y:
			var center := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
			var score := screen_pos.distance_to(center)
			if score < best_score:
				best_score = score
				best = item
	return best

func _find_screen_clicked_harvest_node(screen_pos: Vector2) -> Dictionary:
	if _camera == null:
		return {}
	var best: Dictionary = {}
	var best_score := 99999.0
	for item in interactables:
		if str(item.get("kind", "")) != "harvest_node":
			continue
		if not bool(item.get("active", true)):
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var py: float = float(item.get("pos_y", 0.0))
		var is_tree := bool(item.get("is_tree", false))
		var hit_h := 4.0 if is_tree else float(item.get("world_h", 1.25))
		var base_w := Vector3(pos_xz.x, py, pos_xz.y)
		var top_w := Vector3(pos_xz.x, py + hit_h, pos_xz.y)
		if _camera.is_position_behind(base_w):
			continue
		var base_s := _camera.unproject_position(base_w)
		var top_s := _camera.unproject_position(top_w)
		var span_h := maxf(38.0, absf(base_s.y - top_s.y))
		var half_w := clampf(span_h * (0.38 if is_tree else 0.56), 24.0, 74.0)
		var min_x := minf(base_s.x, top_s.x) - half_w
		var max_x := maxf(base_s.x, top_s.x) + half_w
		var min_y := minf(top_s.y, base_s.y) - 10.0
		var max_y := maxf(top_s.y, base_s.y) + 16.0
		if screen_pos.x >= min_x and screen_pos.x <= max_x and screen_pos.y >= min_y and screen_pos.y <= max_y:
			var center := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
			var score := screen_pos.distance_to(center)
			if score < best_score:
				best_score = score
				best = item
	return best

func _find_screen_clicked_timber_tree(screen_pos: Vector2) -> Dictionary:
	if _camera == null:
		return {}
	var best: Dictionary = {}
	var best_score := 99999.0
	for item in interactables:
		if str(item.get("kind", "")) != "timber_tree":
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var py: float = float(item.get("pos_y", 0.0))
		var is_felled := bool(item.get("is_felled", false))
		var hit_h := 1.25 if is_felled else 4.2
		var base_w := Vector3(pos_xz.x, py, pos_xz.y)
		var top_w := Vector3(pos_xz.x, py + hit_h, pos_xz.y)
		if _camera.is_position_behind(base_w):
			continue
		var base_s := _camera.unproject_position(base_w)
		var top_s := _camera.unproject_position(top_w)
		var span_h := maxf(46.0, absf(base_s.y - top_s.y))
		var half_w := clampf(span_h * (0.48 if is_felled else 0.36), 28.0, 78.0)
		var min_x := minf(base_s.x, top_s.x) - half_w
		var max_x := maxf(base_s.x, top_s.x) + half_w
		var min_y := minf(top_s.y, base_s.y) - 10.0
		var max_y := maxf(top_s.y, base_s.y) + 18.0
		if screen_pos.x >= min_x and screen_pos.x <= max_x and screen_pos.y >= min_y and screen_pos.y <= max_y:
			var center := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
			var score := screen_pos.distance_to(center)
			if score < best_score:
				best_score = score
				best = item
	return best

func _compute_npc_face_to_face_spot(npc_item: Dictionary, live_pos: Vector2) -> Vector2:
	# Angler Barnaby holds a long fishing rod extending east over the river -> stand cleanly to his NW/left side!
	if str(npc_item.get("id", "")) == "angler_barnaby":
		return live_pos + Vector2(-1.40, -0.25)
	# Stationary front-facing NPCs (Bram, Claire, Talia, Rowan, interior NPCs) -> walk directly IN FRONT (+Z) so you look right into each other's eyes!
	if not bool(npc_item.get("has_4dir", false)):
		return live_pos + Vector2(0.0, 1.42)
	# 4-directional NPCs -> pick the closest unobstructed cardinal axis (East<->West or North<->South) so both turn cleanly face-to-face!
	var p_xz := Vector2(global_position.x, global_position.z)
	var card_spots: Array[Vector2] = [
		live_pos + Vector2(-1.42, 0.0),
		live_pos + Vector2(1.42, 0.0),
		live_pos + Vector2(0.0, 1.42),
		live_pos + Vector2(0.0, -1.42),
	]
	var best_spot := live_pos + Vector2(0.0, 1.42)
	var best_d := 99999.0
	for cs in card_spots:
		var ok := true
		if pathfinder != null and pathfinder.has_method("is_walkable_xz") and not pathfinder.is_walkable_xz(cs.x, cs.y):
			ok = false
		if ok:
			var d := p_xz.distance_to(cs)
			if d < best_d:
				best_d = d
				best_spot = cs
	return best_spot

func _find_screen_clicked_npc(screen_pos: Vector2) -> Dictionary:
	if _camera == null:
		return {}
	var best: Dictionary = {}
	var best_score := 99999.0
	var npc_h := 2.30 * (INTERIOR_HERO_SCALE if is_interior_mode else 1.0)
	for item in interactables:
		var ikind := str(item.get("kind", ""))
		var is_pet := (ikind == "village_pet")
		if ikind != "npc" and not bool(item.get("is_npc", false)) and not is_pet:
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var py: float = float(item.get("pos_y", 0.0))
		var base_w := Vector3(pos_xz.x, py, pos_xz.y)
		var head_w := Vector3(pos_xz.x, py + (1.05 if is_pet else npc_h), pos_xz.y)
		if _camera.is_position_behind(base_w):
			continue
		var base_s := _camera.unproject_position(base_w)
		var head_s := _camera.unproject_position(head_w)
		var body_h := maxf(48.0, absf(base_s.y - head_s.y))
		var half_w := clampf(body_h * 0.42, 28.0, 88.0)
		var min_x := minf(base_s.x, head_s.x) - half_w
		var max_x := maxf(base_s.x, head_s.x) + half_w
		var min_y := minf(head_s.y, base_s.y) - 14.0
		var max_y := maxf(head_s.y, base_s.y) + 16.0
		if screen_pos.x >= min_x and screen_pos.x <= max_x and screen_pos.y >= min_y and screen_pos.y <= max_y:
			var center_s := Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)
			var score := screen_pos.distance_to(center_s)
			if score < best_score:
				best_score = score
				best = item
	return best

# Generous painted-doorway hit test: clicking ANY part of a building door (top, bottom, sides, or frame)
# snaps the gold circle DEAD-CENTER on the door and smoothly walks the hero right inside!
func _find_screen_clicked_door(screen_pos: Vector2) -> Dictionary:
	if _camera == null or is_interior_mode:
		return {}
	var best: Dictionary = {}
	var best_score := 99999.0
	for item in interactables:
		if str(item.get("kind", "")) != "door":
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var py: float = float(item.get("pos_y", 0.0))
		var d_data: Dictionary = item.get("door_data", {})
		var dw: float = float(d_data.get("door_w", 1.25))
		var dh: float = float(d_data.get("door_h", 2.05))
		var door_cy: float = float(d_data.get("door_y", 1.48)) + 0.55
		var top_y: float = maxf(dh + 0.65, door_cy + dh * 0.58 + 0.35)
		var bot_w := Vector3(pos_xz.x, py - 0.18, pos_xz.y)
		var mid_w := Vector3(pos_xz.x, py + door_cy, pos_xz.y)
		var top_w := Vector3(pos_xz.x, py + top_y, pos_xz.y)
		var right_w := Vector3(pos_xz.x + dw * 0.5 + 0.25, py + door_cy, pos_xz.y)
		if _camera.is_position_behind(mid_w):
			continue
		var bot_s := _camera.unproject_position(bot_w)
		var mid_s := _camera.unproject_position(mid_w)
		var top_s := _camera.unproject_position(top_w)
		var right_s := _camera.unproject_position(right_w)
		var cx := mid_s.x
		var half_w := clampf(absf(right_s.x - cx) + 12.0, 32.0, 110.0)
		var min_y := minf(top_s.y, bot_s.y) - 12.0
		var max_y := maxf(top_s.y, bot_s.y) + 14.0
		if absf(screen_pos.x - cx) <= half_w and screen_pos.y >= min_y and screen_pos.y <= max_y:
			var score := screen_pos.distance_to(mid_s)
			if score < best_score:
				best_score = score
				best = item
	return best

func _find_screen_clicked_portal(screen_pos: Vector2) -> Dictionary:
	if _camera == null or not is_interior_mode:
		return {}
	var best: Dictionary = {}
	var best_score := 99999.0
	for item in interactables:
		var k := str(item.get("kind", ""))
		if k != "exit_door" and k != "stairs_up" and k != "stairs_down":
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var center_w := Vector3(pos_xz.x, 0.0, pos_xz.y)
		if _camera.is_position_behind(center_w):
			continue
		var center_s := _camera.unproject_position(center_w)
		var is_stairs := (k == "stairs_up" or k == "stairs_down")
		var edge_s := _camera.unproject_position(center_w + Vector3(1.65 if is_stairs else 1.45, 0.0, 0.0))
		var half_w := clampf(absf(edge_s.x - center_s.x), 56.0, 130.0)
		var half_h := clampf(half_w * (1.55 if is_stairs else 0.72), 42.0, 145.0 if is_stairs else 92.0)
		if absf(screen_pos.x - center_s.x) <= half_w and absf(screen_pos.y - center_s.y) <= half_h:
			var score := screen_pos.distance_to(center_s)
			if score < best_score:
				best_score = score
				best = item
	return best

func _find_screen_clicked_chair(screen_pos: Vector2) -> Dictionary:
	if _camera == null or not is_interior_mode:
		return {}
	var best: Dictionary = {}
	var best_score := 99999.0
	for item in interactables:
		if str(item.get("kind", "")) != "bench":
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var center_w := Vector3(pos_xz.x, 0.0, pos_xz.y)
		if _camera.is_position_behind(center_w):
			continue
		var center_s := _camera.unproject_position(center_w)
		var cr: float = float(item.get("click_radius", 0.90))
		var edge_s := _camera.unproject_position(center_w + Vector3(cr, 0.0, 0.0))
		var half_w := clampf(absf(edge_s.x - center_s.x), 24.0, 62.0)
		var half_h := clampf(half_w * 1.15, 28.0, 68.0)
		if absf(screen_pos.x - center_s.x) <= half_w and absf(screen_pos.y - center_s.y) <= half_h:
			var score := screen_pos.distance_to(center_s)
			if score < best_score:
				best_score = score
				best = item
	return best

func _raycast_ground_at_screen(screen_pos: Vector2) -> Dictionary:
	if _camera == null:
		return {"ok": false, "pos": Vector3.ZERO}
	var ray_from := _camera.project_ray_origin(screen_pos)
	var ray_dir := _camera.project_ray_normal(screen_pos)
	# Inside underground caves (flat floor surrounded by tall 5.3m cutaway rock walls),
	# project mouse clicks & hold-to-walk drags directly onto the exact cave floor plane y=0!
	# Prevents tall cavern rock walls from hijacking clicks and offsetting walk paths by 6-7m!
	var par := get_parent()
	if not is_interior_mode and par != null and par.has_method("_is_underground_zone") and bool(par.call("_is_underground_zone")):
		if absf(ray_dir.y) > 0.001:
			var pt := (global_position.y - ray_from.y) / ray_dir.y
			if pt > 0.0 and pt < 260.0:
				return {"ok": true, "pos": ray_from + ray_dir * pt}
	var ray_to := ray_from + ray_dir * 160.0
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		return {"ok": true, "pos": hit["position"]}
	if absf(ray_dir.y) < 0.001:
		return {"ok": false, "pos": Vector3.ZERO}
	var plane_t := (global_position.y - ray_from.y) / ray_dir.y
	if plane_t <= 0.0 or plane_t > 260.0:
		return {"ok": false, "pos": Vector3.ZERO}
	return {"ok": true, "pos": ray_from + ray_dir * plane_t}

func _set_click_destination(dest: Vector3) -> void:
	_click_dest_world = dest
	_reroute_attempts = 0
	_wall_slide_timer = 0.0
	_wall_slide_dir = Vector2.ZERO
	_stuck_timer = 0.0
	if pathfinder != null:
		_path_waypoints = pathfinder.find_path(global_position, dest)
	else:
		_path_waypoints = [dest]
	_has_click_target = not _path_waypoints.is_empty()

func walk_to_minimap_xz(world_xz: Vector2) -> Dictionary:
	if is_interior_mode or input_locked:
		return {"ok": false}
	if is_sitting:
		stand_up_from_bench()
	if is_fishing:
		set_fishing_stance(false)
		fishing_cancelled.emit()
	if is_chopping:
		set_chopping_stance(false)
		chopping_cancelled.emit()
	if is_harvesting:
		set_harvesting_stance(false)
		harvesting_cancelled.emit()
	if is_mining:
		set_mining_stance(false)
		mining_cancelled.emit()
	if is_petting:
		set_petting_stance(false)
	if is_cooking:
		set_cooking_stance(false)
		cooking_cancelled.emit()

	# Allow clicking into the next zone right on the minimap: pin the flag & 3D ground ring where clicked
	# while routing cleanly through any matching zone exit gate (or toward the playable border)!
	var beyond_gate := _find_beyond_border_zone_gate(Vector3(world_xz.x, global_position.y, world_xz.y))
	var is_outside := (
		world_xz.x < world_bounds_min.x + 0.4 or world_xz.x > world_bounds_max.x - 0.4 or
		world_xz.y < world_bounds_min.y + 0.4 or world_xz.y > world_bounds_max.y - 0.4
	)
	var dest: Vector3
	if not beyond_gate.is_empty():
		var g_walk: Vector2 = beyond_gate.get("walk_xz", beyond_gate["pos_xz"])
		dest = Vector3(g_walk.x, global_position.y, g_walk.y)
		_pending_interact = beyond_gate
	else:
		var tx := clampf(world_xz.x, world_bounds_min.x + 0.5, world_bounds_max.x - 0.5)
		var tz := clampf(world_xz.y, world_bounds_min.y + 0.5, world_bounds_max.y - 0.5)
		dest = Vector3(tx, global_position.y, tz)
		_pending_interact = {}
	if _door_ring != null:
		_door_ring.visible = false
	_set_click_destination(dest)
	if not _has_click_target or _path_waypoints.is_empty():
		_has_visual_click_xz = false
		return {"ok": false}
	var final_wp: Vector3 = _path_waypoints[_path_waypoints.size() - 1]
	var ring_xz := world_xz if (is_outside or not beyond_gate.is_empty()) else Vector2(final_wp.x, final_wp.z)
	if is_outside or not beyond_gate.is_empty():
		_visual_click_xz = world_xz
		_has_visual_click_xz = true
	else:
		_has_visual_click_xz = false
	# Raycast down onto ground at snapped destination so the golden ground ring sits flush on terrain/bridges!
	var gy := global_position.y
	var space := get_world_3d().direct_space_state
	if space != null:
		var q := PhysicsRayQueryParameters3D.create(Vector3(ring_xz.x, 18.0, ring_xz.y), Vector3(ring_xz.x, -8.0, ring_xz.y))
		q.collision_mask = 1
		q.exclude = [get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			gy = float(hit["position"].y)
		else:
			gy = maxf(global_position.y, 0.0)
	if _target_ring != null:
		var vis_x := clampf(ring_xz.x, world_bounds_min.x - 42.0, world_bounds_max.x + 42.0)
		var vis_z := clampf(ring_xz.y, world_bounds_min.y - 42.0, world_bounds_max.y + 42.0)
		_target_ring.global_position = Vector3(vis_x, gy + 0.12, vis_z)
		_target_ring.visible = true
	return {"ok": true, "dest_xz": world_xz if _has_visual_click_xz else Vector2(final_wp.x, final_wp.z)}

func get_click_target_info() -> Dictionary:
	if _has_click_target and not _path_waypoints.is_empty():
		if _has_visual_click_xz:
			return {"active": true, "dest_xz": _visual_click_xz}
		var last_wp: Vector3 = _path_waypoints[_path_waypoints.size() - 1]
		return {"active": true, "dest_xz": Vector2(last_wp.x, last_wp.z)}
	return {"active": false, "dest_xz": Vector2.ZERO}

func get_facing_yaw() -> float:
	return _facing_yaw

func set_facing_yaw_direct(yaw: float) -> void:
	_facing_yaw = yaw
	var dx := sin(yaw)
	var dz := cos(yaw)
	if absf(dx) > absf(dz):
		facing_dir = "right" if dx > 0.0 else "left"
	else:
		facing_dir = "down" if dz >= 0.0 else "up"
	if _hero_model != null and _hero_model.has_method("set_facing_yaw"):
		_hero_model.set_facing_yaw(_facing_yaw, 0.0, true)

func _find_clicked_interactable(hit_pos: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 999.0
	var hp_xz := Vector2(hit_pos.x, hit_pos.z)
	for item in interactables:
		if not bool(item.get("active", true)):
			continue
		# Building doors require clicking directly on the painted door (never accidental clicks on the front yard!)
		if str(item.get("kind", "")) == "door":
			continue
		var pos_xz: Vector2 = item["pos_xz"]
		var click_r: float = float(item.get("click_radius", 2.0))
		var d := hp_xz.distance_to(pos_xz)
		if d <= click_r and d < best_d:
			best_d = d
			best = item
	return best

func _find_beyond_border_zone_gate(hit_pos: Vector3) -> Dictionary:
	# Lets the player click ANYWHERE out along the far West/East/North/South side of the screen (even on the
	# continuing road/hills past the border!) and smoothly walk straight down the trail into the zone load screen!
	var best: Dictionary = {}
	var best_score := 99999.0
	for item in interactables:
		if not bool(item.get("active", true)):
			continue
		if str(item.get("kind", "")) != "zone_gate":
			continue
		if bool(item.get("preview_only", false)):
			continue
		var iid := str(item.get("id", ""))
		# Prefer the main trailhead pass over the roadside signpost duplicate!
		if iid.ends_with("_sign"):
			continue
		var gpos: Vector2 = item["pos_xz"]
		var matched := false
		var lateral_err := 999.0
		if absf(gpos.x) >= absf(gpos.y):
			if gpos.x <= -34.0 and hit_pos.x <= gpos.x + 5.5 and absf(hit_pos.z - gpos.y) <= 22.0:
				matched = true
				lateral_err = absf(hit_pos.z - gpos.y)
			elif gpos.x >= 34.0 and hit_pos.x >= gpos.x - 5.5 and absf(hit_pos.z - gpos.y) <= 22.0:
				matched = true
				lateral_err = absf(hit_pos.z - gpos.y)
		else:
			if gpos.y <= -34.0 and hit_pos.z <= gpos.y + 5.5 and absf(hit_pos.x - gpos.x) <= 18.0:
				matched = true
				lateral_err = absf(hit_pos.x - gpos.x)
			elif gpos.y >= 34.0 and hit_pos.z >= gpos.y - 5.5 and absf(hit_pos.x - gpos.x) <= 18.0:
				matched = true
				lateral_err = absf(hit_pos.x - gpos.x)
		if matched and lateral_err < best_score:
			best_score = lateral_err
			best = item
	return best

func _find_nearest_interactable(world_pos: Vector3, max_dist: float, skip_zone_gates: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	var p_xz := Vector2(world_pos.x, world_pos.z)
	for item in interactables:
		if not bool(item.get("active", true)):
			continue
		if skip_zone_gates and str(item.get("kind", "")) in ["zone_gate", "route_sign"]:
			continue
		var pos_xz: Vector2 = item.get("walk_xz", item["pos_xz"])
		var d := p_xz.distance_to(pos_xz)
		if d < best_d:
			best_d = d
			best = item
	return best

func sit_on_bench(bench_data: Dictionary) -> void:
	is_sitting = true
	current_bench = bench_data
	_has_click_target = false
	_pending_interact = {}
	_target_ring.visible = false
	velocity = Vector3.ZERO
	facing_dir = str(bench_data.get("face_dir", "down"))
	_facing_yaw = _dir_to_yaw(facing_dir)

	var seat_p: Vector3 = bench_data["seat_player"]
	# Grounded 2.5D seated pose: hips sit squarely ON the wooden bench plank!
	global_position = seat_p
	if _hero_model != null:
		_hero_model.set_facing_yaw(_facing_yaw, 0.0, true)
		_hero_model.set_locomotion(0.0, false, true)

	# Keep Wildkin standing naturally beside the bench — looking around, swinging tail, and doing occasional cute hops (NEVER walking in place!)
	if not GameState.party.is_empty():
		var wk_spot: Vector3 = bench_data.get("wk_stand", bench_data.get("seat_wk", seat_p + Vector3(1.6, 0.0, 0.4)))
		_wk_bench_home = wk_spot
		_wk_bench_target = wk_spot
		_wk_bench_state = "approach"
		_wk_bench_timer = 1.8
		_wk_wag_phase = 0.0
		_follower_sprite.rotation_degrees.z = 0.0
		_follower_sprite.scale = Vector3.ONE
		if _follower_root.global_position.distance_to(wk_spot) > 4.5 or _follower_root.global_position.distance_to(wk_spot) < 0.25:
			_follower_root.global_position = wk_spot
			_wk_bench_state = "idle_look"
			_wk_bench_timer = randf_range(1.4, 2.4)
			_follower_dir = facing_dir
			_set_follower_walk_frame(facing_dir, 1)

func stand_up_from_bench() -> void:
	if not is_sitting:
		return
	var front_xz: Vector2 = current_bench.get("front_xz", Vector2(global_position.x, global_position.z + 1.0))
	is_sitting = false
	current_bench = {}
	global_position = Vector3(front_xz.x, 0.12, front_xz.y)
	if _follower_sprite != null:
		_follower_sprite.rotation_degrees.z = 0.0
		_follower_sprite.scale = Vector3.ONE
		_follower_sprite.position.y = 0.0
	if _hero_model != null:
		_hero_model.set_locomotion(0.0, false, false)
	_apply_follower_sprite(facing_dir, false)

func _execute_interaction(target: Dictionary) -> void:
	_has_click_target = false
	_pending_interact = {}
	_target_ring.visible = false
	if _door_ring != null:
		_door_ring.visible = false
	if str(target.get("kind", "")) == "bench":
		sit_on_bench(target["bench_data"])
		return
	if target.has("pos_xz"):
		face_toward_xz(target["pos_xz"])
	interact_triggered.emit(target)

func _physics_process(delta: float) -> void:
	var move_dir := Vector2.ZERO
	var manual_move := false
	if _door_walk_cooldown > 0.0:
		_door_walk_cooldown = maxf(0.0, _door_walk_cooldown - delta)
	if _click_ignore_timer > 0.0:
		_click_ignore_timer = maxf(0.0, _click_ignore_timer - delta)
	if _encounter_grace_timer > 0.0:
		_encounter_grace_timer = maxf(0.0, _encounter_grace_timer - delta)

	if _lmb_held and (input_locked or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		_lmb_held = false
		_lmb_hold_time = 0.0
		if _lmb_drag_steering:
			_lmb_drag_steering = false
			_lmb_sprint_drag = false
			_has_click_target = false
			_path_waypoints.clear()
			if _target_ring != null:
				_target_ring.visible = false

	if not input_locked:
		var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if kb.length() > 0.08:
			move_dir = kb
			manual_move = true
			_lmb_drag_steering = false
			_lmb_sprint_drag = false
			_has_click_target = false
			_path_waypoints.clear()
			_pending_interact = {}
			_target_ring.visible = false
			if _door_ring != null:
				_door_ring.visible = false
			if is_sitting:
				stand_up_from_bench()
			if is_fishing:
				set_fishing_stance(false)
				fishing_cancelled.emit()
			if is_chopping:
				set_chopping_stance(false)
				chopping_cancelled.emit()
			if is_harvesting:
				set_harvesting_stance(false)
				harvesting_cancelled.emit()
			if is_mining:
				set_mining_stance(false)
				mining_cancelled.emit()
			if is_cooking:
				set_cooking_stance(false)
				cooking_cancelled.emit()
		elif mobile_move_vec.length() > 0.08:
			move_dir = mobile_move_vec
			manual_move = true
			_lmb_drag_steering = false
			_lmb_sprint_drag = false
			_has_click_target = false
			_path_waypoints.clear()
			_pending_interact = {}
			_target_ring.visible = false
			if _door_ring != null:
				_door_ring.visible = false
			if is_sitting:
				stand_up_from_bench()
			if is_fishing:
				set_fishing_stance(false)
				fishing_cancelled.emit()
			if is_chopping:
				set_chopping_stance(false)
				chopping_cancelled.emit()
			if is_harvesting:
				set_harvesting_stance(false)
				harvesting_cancelled.emit()
			if is_mining:
				set_mining_stance(false)
				mining_cancelled.emit()
			if is_cooking:
				set_cooking_stance(false)
				cooking_cancelled.emit()
		elif _lmb_held and not (is_fishing or is_chopping or is_harvesting or is_mining or is_cooking):
			_lmb_hold_time += delta
			var mpos := get_viewport().get_mouse_position()
			if not _lmb_drag_steering and (_lmb_hold_time >= 0.16 or mpos.distance_to(_lmb_down_screen_pos) >= 18.0):
				_lmb_drag_steering = true
				_pending_interact = {}
				_has_click_target = false
				_path_waypoints.clear()
				_has_visual_click_xz = false
				if _door_ring != null:
					_door_ring.visible = false
				if is_sitting:
					stand_up_from_bench()
			if _lmb_drag_steering:
				var gres := _raycast_ground_at_screen(mpos)
				if bool(gres["ok"]):
					var gp: Vector3 = gres["pos"]
					_lmb_drag_ground_xz = Vector2(gp.x, gp.z)
					var to_cur := Vector2(gp.x - global_position.x, gp.z - global_position.z)
					var dist_cur := to_cur.length()
					if dist_cur > 0.34:
						move_dir = to_cur / dist_cur
						manual_move = true
						_lmb_sprint_drag = (dist_cur > 5.5 and not is_interior_mode)
					else:
						_lmb_sprint_drag = false
					if _target_ring != null:
						var ring_y := (gp.y + 0.06) if is_interior_mode else (maxf(gp.y, 0.0) + 0.08)
						var par_dr := get_parent()
						if not is_interior_mode and par_dr != null and par_dr.has_method("_is_underground_zone") and bool(par_dr.call("_is_underground_zone")):
							ring_y = maxf(global_position.y, 0.0) + 0.08
							_target_ring.basis = Basis.IDENTITY
						_target_ring.global_position = Vector3(gp.x, ring_y, gp.z)
						_target_ring.visible = true
			elif _has_click_target and not is_sitting:
				while not _path_waypoints.is_empty():
					var wp0: Vector3 = _path_waypoints[0]
					var to_wp0 := Vector2(wp0.x - global_position.x, wp0.z - global_position.z)
					if to_wp0.length() <= 0.42:
						_path_waypoints.pop_front()
					else:
						move_dir = to_wp0.normalized()
						break
		elif _has_click_target and not is_sitting:
			# If walking to inspect a Ground Hunting Loot Satchel, open the Loot Window the INSTANT we step within 2.35m from any direction!
			if not _pending_interact.is_empty() and str(_pending_interact.get("kind", "")) == "hunting_loot_bag":
				var live_bag_xz: Vector2 = _pending_interact.get("pos_xz", Vector2.ZERO)
				if Vector2(global_position.x, global_position.z).distance_to(live_bag_xz) <= 2.35:
					var bag_t := _pending_interact
					reset_navigation()
					face_toward_xz(live_bag_xz)
					_execute_interaction(bag_t)
			# If walking to get into Hunting Bow range of a wild animal, stop the INSTANT we have BOTH range & clear Line-of-Sight!
			if not _pending_interact.is_empty() and str(_pending_interact.get("kind", "")) == "wild_prey":
				var live_bow_r := GameState.get_effective_bow_range(str(_pending_interact.get("species", "")))
				var live_prey_xz: Vector2 = _pending_interact.get("pos_xz", Vector2.ZERO)
				if live_prey_xz.x > 9000.0:
					reset_navigation()
				else:
					var cur_p_xz := Vector2(global_position.x, global_position.z)
					if cur_p_xz.distance_to(live_prey_xz) <= maxf(4.6, live_bow_r - 0.7) and has_clear_shot_los(cur_p_xz, live_prey_xz):
						var prey_t := _pending_interact
						reset_navigation()
						face_toward_xz(live_prey_xz)
						_execute_interaction(prey_t)
					elif not _path_waypoints.is_empty():
						# If the animal hopped/moved significantly while we're walking in, smoothly steer toward its updated firing stance!
						var end_wp: Vector3 = _path_waypoints[_path_waypoints.size() - 1]
						var end_xz := Vector2(end_wp.x, end_wp.z)
						var desired_dist := maxf(5.0, live_bow_r - 1.4)
						if end_xz.distance_to(live_prey_xz) > desired_dist + 1.8:
							var dir_to_p := (cur_p_xz - live_prey_xz).normalized()
							if dir_to_p.length_squared() < 0.01:
								dir_to_p = Vector2(0.0, 1.0)
							var new_goal := live_prey_xz + dir_to_p * desired_dist
							_path_waypoints[_path_waypoints.size() - 1] = Vector3(new_goal.x, global_position.y, new_goal.y)
			while not _path_waypoints.is_empty():
				var wp: Vector3 = _path_waypoints[0]
				var to_wp := Vector2(wp.x - global_position.x, wp.z - global_position.z)
				var is_last := (_path_waypoints.size() == 1)
				var pend_kind := str(_pending_interact.get("kind", ""))
				var is_npc_pend := (not _pending_interact.is_empty() and (pend_kind == "npc" or bool(_pending_interact.get("is_npc", false))))
				var is_portal_pend := (pend_kind in ["exit_door", "stairs_up", "stairs_down"])
				var is_door_pend := (pend_kind == "door")
				var is_pet_pend := (pend_kind == "village_pet")
				var is_close_int_pend := pend_kind in ["home_bed", "parents_bed", "kael_bed", "storage_chest", "home_desk", "orin_bookcase", "maren_stove"]
				var is_gather_pend := not _pending_interact.is_empty() and str(_pending_interact.get("kind", "")) in ["timber_tree", "harvest_node", "mining_vein"]
				var arrive_r := (0.16 if is_pet_pend else (0.24 if is_close_int_pend else (0.28 if is_gather_pend else (0.45 if is_npc_pend else (1.18 if (is_portal_pend or is_door_pend) else (0.72 if not _pending_interact.is_empty() else 0.36)))))) if is_last else 0.42
				if to_wp.length() <= arrive_r:
					_path_waypoints.pop_front()
				else:
					move_dir = to_wp.normalized()
					break
			if _path_waypoints.is_empty():
				var did_reroute_npc := false
				if not _pending_interact.is_empty():
					var p_chk_kind := str(_pending_interact.get("kind", ""))
					var is_npc_chk := (p_chk_kind == "npc" or bool(_pending_interact.get("is_npc", false)))
					if is_npc_chk and not bool(_pending_interact.get("fixed_walk", false)):
						var live_npc_xz: Vector2 = _pending_interact.get("pos_xz", Vector2.ZERO)
						var dist_npc := Vector2(global_position.x, global_position.z).distance_to(live_npc_xz)
						if dist_npc > 2.35 and _reroute_attempts < 3:
							_reroute_attempts += 1
							var fresh_spot := _compute_npc_face_to_face_spot(_pending_interact, live_npc_xz)
							_set_click_destination(Vector3(fresh_spot.x, global_position.y, fresh_spot.y))
							did_reroute_npc = true
				if not did_reroute_npc:
					_has_click_target = false
					_has_visual_click_xz = false
					_reroute_attempts = 0
					_wall_slide_timer = 0.0
					_target_ring.visible = false
					if not _pending_interact.is_empty():
						var p := _pending_interact
						_pending_interact = {}
						_execute_interaction(p)
			elif _wall_slide_timer > 0.0 and _wall_slide_dir.length_squared() > 0.01:
				_wall_slide_timer = maxf(0.0, _wall_slide_timer - delta)
				move_dir = (move_dir * 0.25 + _wall_slide_dir * 0.75).normalized()

	if is_sitting:
		if _hero_model != null and _hero_model.has_method("advance_stride"):
			_hero_model.advance_stride(0.0, 0.0, delta)
		_update_follower_at_bench(delta)
		_update_camera(delta)
		var s_lbl: String = str(current_bench.get("seat_label", "Bench"))
		_emit_prompt("Seated in %s — Press E or Move to stand up" % s_lbl)
		return

	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var sneaking := (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)) and not is_interior_mode
	var is_sprinting := Input.is_key_pressed(KEY_SHIFT) and not sneaking
	if not is_sprinting and not sneaking and _lmb_drag_steering and _lmb_sprint_drag:
		is_sprinting = true
	if not is_sprinting and not sneaking and _has_click_target and not _path_waypoints.is_empty():
		var final_wp: Vector3 = _path_waypoints[_path_waypoints.size() - 1]
		var rem_dist := Vector2(final_wp.x - global_position.x, final_wp.z - global_position.z).length()
		if rem_dist > 5.5 and not is_interior_mode:
			is_sprinting = true

	is_sneaking = sneaking
	is_sprinting_now = is_sprinting and move_dir.length() > 0.1
	var active_speed := SNEAK_SPEED if sneaking else (RUN_SPEED if is_sprinting else MOVE_SPEED)
	var prev_pos := global_position
	velocity.x = move_dir.x * active_speed
	velocity.z = move_dir.y * active_speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.25

	move_and_slide()

	# Keyboard / Arrow / Touch D-Pad walk-straight-into-door entry (strictly right up against the painted door!)
	if manual_move and not is_interior_mode and not input_locked and _door_walk_cooldown <= 0.0 and move_dir.length() > 0.25:
		var p_xz_k := Vector2(global_position.x, global_position.z)
		var m_n := move_dir.normalized()
		var drag_door_id := ""
		if _lmb_drag_steering:
			var hover_door := _find_screen_clicked_door(get_viewport().get_mouse_position())
			if not hover_door.is_empty():
				drag_door_id = str(hover_door.get("interior_id", hover_door.get("id", "")))
		for item in interactables:
			if str(item.get("kind", "")) != "door":
				continue
			var d_xz: Vector2 = item["pos_xz"]
			# Hold-to-steer ONLY enters a house if the mouse cursor is held directly ON that door (never when dragging past!)
			if _lmb_drag_steering:
				var this_did := str(item.get("interior_id", item.get("id", "")))
				var cursor_on_door := (not drag_door_id.is_empty() and drag_door_id == this_did) or (_lmb_drag_ground_xz.distance_to(d_xz) <= 0.65)
				if not cursor_on_door:
					continue
			var to_door := d_xz - p_xz_k
			var dist := to_door.length()
			if dist <= 1.45 and dist > 0.01 and m_n.dot(to_door / dist) > 0.52:
				_door_walk_cooldown = 1.25
				_execute_interaction(item)
				return

	# World boundary & Riverbank Water Safety Guard (bridges sit at y >= 0.05 so crossing bridges works seamlessly!)
	if not is_interior_mode:
		global_position.x = clampf(global_position.x, world_bounds_min.x, world_bounds_max.x)
		global_position.z = clampf(global_position.z, world_bounds_min.y, world_bounds_max.y)
		var stepped_in_water := (global_position.y < WATER_GUARD_Y)
		if not stepped_in_water and pathfinder != null and pathfinder.has_method("is_water_xz"):
			if pathfinder.is_water_xz(global_position.x, global_position.z) and not pathfinder.is_water_xz(prev_pos.x, prev_pos.z):
				stepped_in_water = true
		if not stepped_in_water:
			var par_cl := get_parent()
			if par_cl != null and par_cl.has_method("_is_pos_unsafe_cliff"):
				if bool(par_cl.call("_is_pos_unsafe_cliff", global_position)) and not bool(par_cl.call("_is_pos_unsafe_cliff", prev_pos)):
					stepped_in_water = true
		if stepped_in_water:
			global_position = prev_pos
			velocity = Vector3.ZERO
			_has_click_target = false
			_target_ring.visible = false
	else:
		global_position.x = clampf(global_position.x, -9.8, 9.8)
		global_position.z = clampf(global_position.z, -8.8, 8.8)

	# Distance-Driven Natural 4-Beat Walk Cycle (ZERO ice skating, feet match actual ground moved!)
	var actual_moved := Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length()
	var moving := move_dir.length() > 0.08 and actual_moved > 0.004

	if _has_click_target and move_dir.length() > 0.08:
		# Live Wall-Slide Steering: glide forward along the CURRENT A* waypoint tangent (never reverse backward toward _click_dest_world across bridge rails or fences!)
		if is_on_wall() and actual_moved < active_speed * delta * 0.45 and _wall_slide_timer <= 0.0:
			var wn := get_wall_normal()
			var n_xz := Vector2(wn.x, wn.z)
			if n_xz.length() > 0.05:
				n_xz = n_xz.normalized()
				var t1 := Vector2(-n_xz.y, n_xz.x)
				var t2 := -t1
				# Follow current A* waypoint direction so concave obstacles (bridges, river bends, fences) NEVER ping-pong!
				var steer_ref := move_dir.normalized() if move_dir.length() > 0.05 else Vector2(_click_dest_world.x - global_position.x, _click_dest_world.z - global_position.z).normalized()
				var chosen_t := (t1 if t1.dot(steer_ref) >= t2.dot(steer_ref) else t2)
				# Only wall-slide if the tangent actually makes forward progress along the A* path!
				if chosen_t.dot(steer_ref) > 0.12:
					_wall_slide_dir = chosen_t
					_wall_slide_timer = 0.22

		if actual_moved < 0.014:
			_stuck_timer += delta
			# Smart Auto-Reroute: if still blocked after 0.24s, compute a fresh A* detour around the blocking spot!
			if _stuck_timer > 0.24 and _reroute_attempts < 3 and pathfinder != null and not is_interior_mode:
				_stuck_timer = 0.0
				_reroute_attempts += 1
				var block_xz := Vector2(global_position.x, global_position.z) + move_dir.normalized() * 0.65
				var new_wps: Array[Vector3]
				if pathfinder.has_method("find_path_avoiding"):
					new_wps = pathfinder.find_path_avoiding(global_position, _click_dest_world, block_xz, 0.95)
				else:
					new_wps = pathfinder.find_path(global_position, _click_dest_world)
				if not new_wps.is_empty():
					_path_waypoints = new_wps
					_wall_slide_timer = 0.0
					return
			if _stuck_timer > 0.55:
				_stuck_timer = 0.0
				# If heading into a clicked building door and already right by the porch/steps, enter cleanly instead of cancelling!
				if not _pending_interact.is_empty() and str(_pending_interact.get("kind", "")) == "door":
					var p_xz_st := Vector2(global_position.x, global_position.z)
					var dw_xz: Vector2 = _pending_interact.get("walk_xz", _pending_interact["pos_xz"])
					var dd_xz: Vector2 = _pending_interact["pos_xz"]
					if p_xz_st.distance_to(dw_xz) <= 2.35 or p_xz_st.distance_to(dd_xz) <= 2.60:
						var door_target := _pending_interact
						_pending_interact = {}
						_execute_interaction(door_target)
						return
				if not _pending_interact.is_empty() and str(_pending_interact.get("kind", "")) in ["timber_tree", "harvest_node", "mining_vein", "garrick_woodpile"]:
					var p_xz_tr := Vector2(global_position.x, global_position.z)
					var tr_pos_xz: Vector2 = _pending_interact["pos_xz"]
					var tr_walk_xz: Vector2 = _pending_interact.get("walk_xz", tr_pos_xz)
					var is_tr := str(_pending_interact.get("kind", "")) == "timber_tree"
					var close_enough := (p_xz_tr.distance_to(tr_walk_xz) <= 0.78) if is_tr else (p_xz_tr.distance_to(tr_pos_xz) <= 2.45)
					if close_enough:
						var tree_target := _pending_interact
						_pending_interact = {}
						_execute_interaction(tree_target)
						return
				_has_click_target = false
				_path_waypoints.clear()
				_pending_interact = {}
				_reroute_attempts = 0
				_wall_slide_timer = 0.0
				_target_ring.visible = false
				if _door_ring != null:
					_door_ring.visible = false
		else:
			_stuck_timer = 0.0
	else:
		_stuck_timer = 0.0

	if moving:
		# Smooth 8-directional facing rotation following WASD or A* bridge waypoints!
		_facing_yaw = atan2(move_dir.x, move_dir.y)
		if _hero_model != null:
			_hero_model.set_facing_yaw(_facing_yaw, delta, false)
			_hero_model.set_locomotion(1.0, is_sprinting, false)
			if _hero_model.has_method("advance_stride"):
				_hero_model.advance_stride(actual_moved, move_dir.x, delta)

		if absf(move_dir.x) > absf(move_dir.y):
			facing_dir = "right" if move_dir.x > 0.0 else "left"
		else:
			facing_dir = "down" if move_dir.y > 0.0 else "up"

		if not _is_walking:
			_is_walking = true
			_walk_frame_idx = 1
			_dist_accum = 0.0
		else:
			_dist_accum += actual_moved
			if _dist_accum >= STRIDE_DIST:
				_dist_accum -= STRIDE_DIST
				_walk_frame_idx = (_walk_frame_idx + 1) % 4
				# Emit tiny dust puff right when boot plants on contact beats (1 & 3)!
				if (_walk_frame_idx == 1 or _walk_frame_idx == 3):
					if _step_dust != null:
						_step_dust.restart()
						_step_dust.emitting = true
					if not is_interior_mode:
						footstep_planted.emit(global_position)

		# Pokémon-style Tall Wild Grass Encounter check (balanced Goldilocks RPG pacing + brief post-battle grace!)
		if not is_interior_mode and in_tall_grass and _encounter_grace_timer <= 0.0:
			_grass_step_accum += actual_moved
			if _grass_step_accum >= 5.6:
				_grass_step_accum = 0.0
				if randf() < 0.34:
					_encounter_grace_timer = 3.2
					wild_grass_step.emit()
		# Pokémon-style Subterranean Cave Wildkin Encounter check (low exploration-friendly base rate,
		# smoothly scaled by Cave Repel / Cave Lure Alchemy potions — 0% when Silent Depths Elixir is active!)
		elif not is_interior_mode and not in_tall_grass and _encounter_grace_timer <= 0.0:
			var par_cv := get_parent()
			var is_ug_cv: bool = (par_cv != null and par_cv.has_method("_is_underground_zone") and bool(par_cv.call("_is_underground_zone")))
			if is_ug_cv and global_position.z < 22.0:
				var c_mult := GameState.get_cave_encounter_rate_mult()
				if c_mult > 0.001:
					_cave_step_accum += actual_moved
					if _cave_step_accum >= 13.5:
						_cave_step_accum = 0.0
						var roll_p := clampf(0.24 * c_mult, 0.0, 0.88)
						if randf() < roll_p:
							_encounter_grace_timer = 6.0 if c_mult <= 1.0 else 3.8
							wild_grass_step.emit()
	elif not scripted_walk_active:
		if _is_walking:
			_is_walking = false
			_walk_frame_idx = 0
			_dist_accum = 0.0
		if _hero_model != null:
			_hero_model.set_locomotion(0.0, false, false)
			if _hero_model.has_method("advance_stride"):
				_hero_model.advance_stride(0.0, 0.0, delta)

	# Keep glowing gold Click Ring locked directly onto a clicked NPC's or moving wild animal's feet while walking up!
	if _target_ring.visible:
		if not _pending_interact.is_empty() and str(_pending_interact.get("kind", "")) in ["npc", "wild_prey"]:
			var rxz: Vector2 = _pending_interact.get("ring_xz", _pending_interact["pos_xz"])
			if rxz.x > 9000.0:
				_target_ring.visible = false
			else:
				var ry: float = float(_pending_interact.get("pos_y", global_position.y))
				_target_ring.global_position = Vector3(rxz.x, ry + 0.06, rxz.y)
		var s := 1.0 + sin(Time.get_ticks_msec() * 0.009) * 0.12
		var b_rot := _target_ring.basis.orthonormalized()
		_target_ring.basis = b_rot.scaled(Vector3(s, 1.0, s))

	if _door_ring != null and _door_ring.visible:
		var ds := 1.0 + sin(Time.get_ticks_msec() * 0.010) * 0.10
		_door_ring.scale = Vector3(ds, ds, ds)

	# Update Wildkin Follower smooth trailing (subtle natural hop, never glitching!)
	_update_follower(delta)

	# Update Camera
	_update_camera(delta)

	# Update Context Interaction Prompt (never clutter the screen with "Press E or Click: Travel..." prompts near zone borders!)
	var near := _find_nearest_interactable(global_position, 2.75, true)
	if not near.is_empty():
		_emit_prompt("Press E or Click: %s" % str(near.get("label", "Interact")))
	else:
		_emit_prompt("")

func _update_follower_at_bench(delta: float) -> void:
	if _follower_root == null or not _follower_root.visible:
		return
	_wk_bench_timer -= delta
	# One-time gentle walk over to stand beside the bench when first sitting down (never random strolling!)
	if _wk_bench_state == "approach":
		var diff := _wk_bench_target - _follower_root.global_position
		var flat := Vector2(diff.x, diff.z)
		if flat.length() > 0.14:
			var move_step := minf(flat.length(), 2.4 * delta)
			var dir2 := flat.normalized()
			_follower_root.global_position.x += dir2.x * move_step
			_follower_root.global_position.z += dir2.y * move_step
			_follower_root.global_position.y = lerpf(_follower_root.global_position.y, _wk_bench_home.y, clampf(delta * 8.0, 0.0, 1.0))
			_follower_walk_phase = fposmod(_follower_walk_phase + (move_step / 1.25) * 4.0, 4.0)
			var fdir := "down"
			if absf(dir2.x) > absf(dir2.y):
				fdir = "right" if dir2.x > 0.0 else "left"
			else:
				fdir = "down" if dir2.y > 0.0 else "up"
			_follower_dir = fdir
			_set_follower_walk_frame(fdir, int(floor(_follower_walk_phase)) % 4)
			_follower_sprite.position.y = absf(sin(_follower_walk_phase * PI * 0.5)) * 0.025
			return
		# Arrived beside the bench — plant feet calmly on stationary frame 1!
		_wk_bench_state = "idle_look"
		_wk_bench_timer = randf_range(1.6, 2.8)
		_wk_wag_phase = 0.0
		_follower_sprite.position.y = 0.0
		_follower_sprite.rotation_degrees.z = 0.0
		_follower_sprite.scale = Vector3.ONE
		_set_follower_walk_frame(_follower_dir, 1)
		return

	# Always stay firmly planted on stationary standing frame 1 while resting beside the bench (ZERO walking in place!)
	_set_follower_walk_frame(_follower_dir, 1)

	if _wk_bench_state == "tail_wag":
		# Genuine live shader tail-wagging while feet stay firmly planted on standing frame 1!
		_wk_wag_phase += delta
		_follower_tail_phase += delta * 10.5
		_follower_tail_amp = lerpf(_follower_tail_amp, 1.45, clampf(delta * 10.0, 0.0, 1.0))
		var sway := sin(_wk_wag_phase * 9.5)
		_follower_sprite.rotation_degrees.z = sway * 1.8
		_follower_sprite.scale = Vector3(1.0 + absf(sway) * 0.018, 1.0 - absf(sway) * 0.015, 1.0)
		_follower_sprite.position.y = lerpf(_follower_sprite.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
		_set_follower_walk_frame(_follower_dir, 1)
		if _wk_bench_timer <= 0.0:
			_wk_bench_state = "idle_look"
			_wk_bench_timer = randf_range(2.0, 3.6)
		return

	if _wk_bench_state == "happy_hop":
		# Cute occasional excited double-hop in place (feet stay in standing pose, never cycling walk legs!)
		_wk_wag_phase += delta
		_follower_tail_phase += delta * 11.0
		_follower_tail_amp = lerpf(_follower_tail_amp, 1.25, clampf(delta * 10.0, 0.0, 1.0))
		var dur := 0.72
		var u := clampf(_wk_wag_phase / dur, 0.0, 1.0)
		var hop := absf(sin(u * PI * 2.0))
		_follower_sprite.position.y = hop * 0.16
		_follower_sprite.rotation_degrees.z = sin(u * PI * 2.0) * 2.4
		_follower_sprite.scale = Vector3(1.0 - hop * 0.03, 1.0 + hop * 0.05, 1.0)
		_set_follower_walk_frame(_follower_dir, 1)
		if u >= 1.0:
			_wk_bench_state = "idle_look"
			_wk_bench_timer = randf_range(2.0, 3.8)
			_follower_sprite.position.y = 0.0
			_follower_sprite.rotation_degrees.z = 0.0
			_follower_sprite.scale = Vector3.ONE
		return

	# "idle_look": calm breathing & gentle subtle tail sway while standing beside the bench!
	_follower_tail_phase += delta * 2.6
	_follower_tail_amp = lerpf(_follower_tail_amp, 0.42, clampf(delta * 6.0, 0.0, 1.0))
	var breath := sin(Time.get_ticks_msec() * 0.0032)
	_follower_sprite.position.y = lerpf(_follower_sprite.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	_follower_sprite.rotation_degrees.z = lerpf(_follower_sprite.rotation_degrees.z, breath * 0.6, clampf(delta * 6.0, 0.0, 1.0))
	_follower_sprite.scale = _follower_sprite.scale.lerp(Vector3(1.0 - breath * 0.010, 1.0 + breath * 0.014, 1.0), clampf(delta * 8.0, 0.0, 1.0))
	_set_follower_walk_frame(_follower_dir, 1)
	if _wk_bench_timer <= 0.0:
		var roll := randf()
		if roll < 0.44:
			# Naturally glance in a new direction (fountain, player, or market square!)
			var dirs := ["down", "left", "right", "up"]
			var pick: String = dirs[randi() % dirs.size()]
			_follower_dir = pick
			_set_follower_walk_frame(pick, 1)
			_wk_bench_timer = randf_range(1.8, 3.2)
		elif roll < 0.78:
			# Playful tail-swing / gentle body wag!
			_wk_bench_state = "tail_wag"
			_wk_wag_phase = 0.0
			_wk_bench_timer = randf_range(1.2, 2.1)
		else:
			# Cute happy little double-hop!
			_wk_bench_state = "happy_hop"
			_wk_wag_phase = 0.0
			_wk_bench_timer = 0.90

func _is_follower_dry_xz(wx: float, wz: float) -> bool:
	if is_interior_mode or pathfinder == null:
		return true
	if pathfinder.has_method("is_water_xz") and bool(pathfinder.is_water_xz(wx, wz)):
		return false
	var wkind := str(pathfinder.get("water_kind"))
	if wkind == "river" and pathfinder.has_method("_is_on_bridge_xz") and pathfinder.has_method("_river_dist_at"):
		if not bool(pathfinder.call("_is_on_bridge_xz", wx, wz)) and float(pathfinder.call("_river_dist_at", wx, wz)) < 3.55:
			return false
	elif wkind == "pond" and pathfinder.has_method("is_on_pier_xz") and pathfinder.has_method("pond_norm_dist"):
		if not bool(pathfinder.call("is_on_pier_xz", wx, wz)) and float(pathfinder.call("pond_norm_dist", wx, wz)) < 1.15:
			return false
	return true

func _clamp_follower_to_dry_land(cand: Vector3) -> Vector3:
	if _is_follower_dry_xz(cand.x, cand.z):
		return cand
	# Try radial dry spots around the player (preferring the direction away from water & behind the hero!)
	var base_ang := atan2(cand.z - global_position.z, cand.x - global_position.x)
	for rad_v in [1.25, 1.05, 1.55, 0.75]:
		var rad := float(rad_v)
		for step_i in range(12):
			var off := float(step_i / 2 + 1) * (PI / 6.0) * (1.0 if step_i % 2 == 0 else -1.0)
			var ang := base_ang + off
			var tx: float = global_position.x + cos(ang) * rad
			var tz: float = global_position.z + sin(ang) * rad
			if _is_follower_dry_xz(tx, tz):
				if pathfinder == null or not pathfinder.has_method("is_walkable_xz") or bool(pathfinder.is_walkable_xz(tx, tz)):
					return Vector3(tx, global_position.y, tz)
	return global_position

func _update_follower(delta: float) -> void:
	if _follower_root == null or not _follower_root.visible:
		return
	var back_offset := Vector3(0.0, 0.0, 1.35)
	if facing_dir == "down": back_offset = Vector3(0.0, 0.0, -1.35)
	elif facing_dir == "up": back_offset = Vector3(0.0, 0.0, 1.35)
	elif facing_dir == "left": back_offset = Vector3(1.35, 0.0, 0.15)
	elif facing_dir == "right": back_offset = Vector3(-1.35, 0.0, 0.15)

	var player_moved := _is_walking or Vector2(global_position.x - _wk_last_player_pos.x, global_position.z - _wk_last_player_pos.z).length() > 0.03
	_wk_last_player_pos = global_position
	if player_moved:
		_wk_stand_idle_time = 0.0
		_wk_idle_state = "calm"
		_wk_idle_timer = 0.0
		_wk_idle_anim_t = 0.0

	var desired := _clamp_follower_to_dry_land(global_position + back_offset)
	if follower_hold_active:
		desired = follower_hold_pos
	if not _is_follower_dry_xz(_follower_root.global_position.x, _follower_root.global_position.z):
		_follower_root.global_position = desired
	var diff := desired - _follower_root.global_position
	var flat_dist := Vector2(diff.x, diff.z).length()
	var in_autonomous_wander := (not player_moved and _wk_stand_idle_time >= 30.0 and _wk_idle_state == "local_wander")
	var allow_idle_offset := (not player_moved and _wk_stand_idle_time >= 30.0 and flat_dist <= 2.4)

	if flat_dist > 7.0:
		_follower_root.global_position = desired
		_wk_stand_idle_time = 0.0
		_wk_idle_state = "calm"
	elif (flat_dist > 0.25 and not allow_idle_offset and not in_autonomous_wander):
		_wk_stand_idle_time = 0.0
		_wk_idle_state = "calm"
		var prev_pos := _follower_root.global_position
		var next_fpos := _follower_root.global_position.lerp(desired, clampf(delta * 5.2, 0.0, 1.0))
		if _is_follower_dry_xz(next_fpos.x, next_fpos.z):
			_follower_root.global_position = next_fpos
		else:
			_follower_root.global_position = _clamp_follower_to_dry_land(next_fpos)
		var step_dist := Vector2(_follower_root.global_position.x - prev_pos.x, _follower_root.global_position.z - prev_pos.z).length()
		var fdir := "down"
		if absf(diff.x) > absf(diff.z):
			fdir = "right" if diff.x > 0.0 else "left"
		else:
			fdir = "down" if diff.z > 0.0 else "up"
		_follower_dir = fdir
		# Slightly calmer North/South stride & gentle tail wag matching East/West restraint!
		var stride_len := 1.42 if (fdir == "up" or fdir == "down") else 1.38
		_follower_walk_phase = fposmod(_follower_walk_phase + (step_dist / stride_len) * 4.0, 4.0)
		_follower_tail_phase = fposmod(_follower_tail_phase + delta * 7.6 + step_dist * 3.0, TAU * 10.0)
		var target_amp := 1.08
		_follower_tail_amp = lerpf(_follower_tail_amp, target_amp, clampf(delta * 10.0, 0.0, 1.0))
		_follower_sprite.rotation_degrees.z = lerpf(_follower_sprite.rotation_degrees.z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		_follower_sprite.scale = _follower_sprite.scale.lerp(Vector3.ONE, clampf(delta * 12.0, 0.0, 1.0))
		if _set_follower_walk_frame(fdir, int(floor(_follower_walk_phase)) % 4):
			_follower_sprite.position.y = absf(sin(_follower_walk_phase * PI * 0.5)) * 0.026
		else:
			_follower_phase += delta * 6.5
			_follower_sprite.position.y = absf(sin(_follower_phase)) * 0.05
			_apply_follower_sprite(fdir, false)
	else:
		# Player is standing still!
		# 0–5s: calm breathing + subtle tail wag (alive, never frozen like a statue!)
		# >5s: same lively bench idle behaviors (looking around, playful tail wag, cute double-hop!)
		# >30s: unlocks curious ground-sniffing & tiny safe nearby autonomous strolls around the player!
		if not player_moved:
			_wk_stand_idle_time += delta
		if _wk_stand_idle_time < 5.0:
			_wk_idle_state = "calm"
			_follower_tail_phase = fposmod(_follower_tail_phase + delta * 3.2, TAU * 10.0)
			_follower_tail_amp = lerpf(_follower_tail_amp, 0.56, clampf(delta * 6.0, 0.0, 1.0))
			var breath := sin(Time.get_ticks_msec() * 0.0032)
			_follower_sprite.position.y = lerpf(_follower_sprite.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			_follower_sprite.rotation_degrees.z = lerpf(_follower_sprite.rotation_degrees.z, breath * 0.65, clampf(delta * 6.0, 0.0, 1.0))
			_follower_sprite.scale = _follower_sprite.scale.lerp(Vector3(1.0 - breath * 0.011, 1.0 + breath * 0.015, 1.0), clampf(delta * 8.0, 0.0, 1.0))
			if not is_sitting:
				_set_follower_walk_frame(_follower_dir, 1)
			return

		if _wk_idle_state == "calm":
			_wk_idle_state = "idle_look"
			_wk_idle_timer = randf_range(0.6, 1.4)
			_wk_idle_anim_t = 0.0

		_update_follower_standing_idle(delta)

func _update_follower_standing_idle(delta: float) -> void:
	_wk_idle_timer -= delta

	# 1. Autonomous tiny nearby stroll (unlocked after 30s idle outdoors!)
	if _wk_idle_state == "local_wander":
		var wdiff := _wk_idle_target - _follower_root.global_position
		var wflat := Vector2(wdiff.x, wdiff.z)
		if wflat.length() > 0.14 and _wk_idle_timer > 0.0:
			var step := minf(wflat.length(), 1.65 * delta)
			var dir2 := wflat.normalized()
			var cand_x := _follower_root.global_position.x + dir2.x * step
			var cand_z := _follower_root.global_position.z + dir2.y * step
			if not _is_follower_dry_xz(cand_x, cand_z):
				_wk_idle_state = "idle_look"
				_wk_idle_timer = randf_range(1.5, 2.5)
				_set_follower_walk_frame(_follower_dir, 1)
				return
			_follower_root.global_position.x = cand_x
			_follower_root.global_position.z = cand_z
			var target_y := global_position.y
			var par := get_parent()
			if par != null and par.has_method("_sample_walkable_y"):
				target_y = float(par.call("_sample_walkable_y", _follower_root.global_position.x, _follower_root.global_position.z))
			elif par != null and par.has_method("_sample_ground_y"):
				target_y = float(par.call("_sample_ground_y", _follower_root.global_position.x, _follower_root.global_position.z))
			_follower_root.global_position.y = lerpf(_follower_root.global_position.y, target_y, clampf(delta * 10.0, 0.0, 1.0))
			var fdir := "down"
			if absf(dir2.x) > absf(dir2.y):
				fdir = "right" if dir2.x > 0.0 else "left"
			else:
				fdir = "down" if dir2.y > 0.0 else "up"
			_follower_dir = fdir
			_follower_walk_phase = fposmod(_follower_walk_phase + (step / 1.42) * 4.0, 4.0)
			_follower_tail_phase = fposmod(_follower_tail_phase + delta * 6.4, TAU * 10.0)
			var w_amp := 0.95 if (fdir == "left" or fdir == "right") else (0.50 if fdir == "down" else 0.35)
			_follower_tail_amp = lerpf(_follower_tail_amp, w_amp, clampf(delta * 8.0, 0.0, 1.0))
			_follower_sprite.rotation_degrees.z = lerpf(_follower_sprite.rotation_degrees.z, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			_follower_sprite.scale = _follower_sprite.scale.lerp(Vector3.ONE, clampf(delta * 10.0, 0.0, 1.0))
			_set_follower_walk_frame(fdir, int(floor(_follower_walk_phase)) % 4)
			_follower_sprite.position.y = absf(sin(_follower_walk_phase * PI * 0.5)) * 0.022
			return
		# Arrived at curious spot — sniff the ground gently!
		_wk_idle_state = "curious_sniff"
		_wk_idle_anim_t = 0.0
		_wk_idle_timer = randf_range(1.4, 2.0)
		_follower_sprite.position.y = 0.0
		_set_follower_walk_frame(_follower_dir, 1)
		return

	# Always stay firmly planted on standing frame 1 for stationary idle behaviors!
	_set_follower_walk_frame(_follower_dir, 1)

	# 2. Curious ground-sniffing micro-behavior (unlocked at 30s+ idle!)
	if _wk_idle_state == "curious_sniff":
		_wk_idle_anim_t += delta
		_follower_tail_phase = fposmod(_follower_tail_phase + delta * 6.5, TAU * 10.0)
		_follower_tail_amp = lerpf(_follower_tail_amp, 0.72, clampf(delta * 8.0, 0.0, 1.0))
		var dip := absf(sin(_wk_idle_anim_t * 5.2))
		var tilt_sign := -1.0 if _follower_dir == "right" else 1.0
		_follower_sprite.position.y = -dip * 0.032
		_follower_sprite.rotation_degrees.z = tilt_sign * (2.6 + dip * 3.2)
		_follower_sprite.scale = Vector3(1.0 + dip * 0.03, 1.0 - dip * 0.045, 1.0)
		_set_follower_walk_frame(_follower_dir, 1)
		if _wk_idle_timer <= 0.0:
			_wk_idle_state = "idle_look"
			_wk_idle_timer = randf_range(2.2, 3.8)
			_follower_sprite.position.y = 0.0
			_follower_sprite.rotation_degrees.z = 0.0
			_follower_sprite.scale = Vector3.ONE
		return

	# 3. Playful tail-wag (matches bench tail_wag!)
	if _wk_idle_state == "tail_wag":
		_wk_idle_anim_t += delta
		_follower_tail_phase = fposmod(_follower_tail_phase + delta * 9.8, TAU * 10.0)
		var wag_amp := 1.25 if (_follower_dir == "left" or _follower_dir == "right") else 0.78
		_follower_tail_amp = lerpf(_follower_tail_amp, wag_amp, clampf(delta * 10.0, 0.0, 1.0))
		var sway := sin(_wk_idle_anim_t * 9.0)
		_follower_sprite.rotation_degrees.z = sway * 1.6
		_follower_sprite.scale = Vector3(1.0 + absf(sway) * 0.016, 1.0 - absf(sway) * 0.014, 1.0)
		_follower_sprite.position.y = lerpf(_follower_sprite.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
		_set_follower_walk_frame(_follower_dir, 1)
		if _wk_idle_timer <= 0.0:
			_wk_idle_state = "idle_look"
			_wk_idle_timer = randf_range(2.0, 3.6)
		return

	# 4. Cute happy double-hop in place (matches bench happy_hop!)
	if _wk_idle_state == "happy_hop":
		_wk_idle_anim_t += delta
		_follower_tail_phase = fposmod(_follower_tail_phase + delta * 10.5, TAU * 10.0)
		_follower_tail_amp = lerpf(_follower_tail_amp, 1.05, clampf(delta * 10.0, 0.0, 1.0))
		var dur := 0.72
		var u := clampf(_wk_idle_anim_t / dur, 0.0, 1.0)
		var hop := absf(sin(u * PI * 2.0))
		_follower_sprite.position.y = hop * 0.15
		_follower_sprite.rotation_degrees.z = sin(u * PI * 2.0) * 2.2
		_follower_sprite.scale = Vector3(1.0 - hop * 0.03, 1.0 + hop * 0.05, 1.0)
		_set_follower_walk_frame(_follower_dir, 1)
		if u >= 1.0:
			_wk_idle_state = "idle_look"
			_wk_idle_timer = randf_range(2.2, 3.8)
			_follower_sprite.position.y = 0.0
			_follower_sprite.rotation_degrees.z = 0.0
			_follower_sprite.scale = Vector3.ONE
		return

	# 5. "idle_look": calm breathing + gentle tail sway, then rolls next cozy action!
	_follower_tail_phase = fposmod(_follower_tail_phase + delta * 2.6, TAU * 10.0)
	_follower_tail_amp = lerpf(_follower_tail_amp, 0.42, clampf(delta * 6.0, 0.0, 1.0))
	var breath := sin(Time.get_ticks_msec() * 0.0032)
	_follower_sprite.position.y = lerpf(_follower_sprite.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	_follower_sprite.rotation_degrees.z = lerpf(_follower_sprite.rotation_degrees.z, breath * 0.6, clampf(delta * 6.0, 0.0, 1.0))
	_follower_sprite.scale = _follower_sprite.scale.lerp(Vector3(1.0 - breath * 0.010, 1.0 + breath * 0.014, 1.0), clampf(delta * 8.0, 0.0, 1.0))
	_set_follower_walk_frame(_follower_dir, 1)
	if _wk_idle_timer <= 0.0:
		var deep_idle := (_wk_stand_idle_time >= 30.0)
		var roll := randf()
		if deep_idle and not is_interior_mode and roll < 0.28:
			# Pick a safe walkable spot within 0.9–1.5m of the player (or trot back closer if already wandered out!)
			var dist_from_p := Vector2(_follower_root.global_position.x - global_position.x, _follower_root.global_position.z - global_position.z).length()
			var chosen := Vector3.ZERO
			var found := false
			if dist_from_p > 1.75:
				var back_dir := Vector2(_follower_root.global_position.x - global_position.x, _follower_root.global_position.z - global_position.z).normalized()
				chosen = Vector3(global_position.x + back_dir.x * 1.15, global_position.y, global_position.z + back_dir.y * 1.15)
				found = true
			else:
				for _try in range(8):
					var ang := randf() * TAU
					var rad := randf_range(0.95, 1.55)
					var cx := global_position.x + cos(ang) * rad
					var cz := global_position.z + sin(ang) * rad
					if pathfinder != null and pathfinder.has_method("is_walkable_xz"):
						if not pathfinder.is_walkable_xz(cx, cz):
							continue
					if not _is_follower_dry_xz(cx, cz):
						continue
					chosen = Vector3(cx, global_position.y, cz)
					found = true
					break
			if found:
				_wk_idle_target = chosen
				_wk_idle_state = "local_wander"
				_wk_idle_timer = 2.6
				return
		if deep_idle and roll < 0.48:
			_wk_idle_state = "curious_sniff"
			_wk_idle_anim_t = 0.0
			_wk_idle_timer = randf_range(1.4, 2.1)
		elif roll < 0.66:
			var dirs := ["down", "left", "right", "up"]
			var pick: String = dirs[randi() % dirs.size()]
			_follower_dir = pick
			_set_follower_walk_frame(pick, 1)
			_wk_idle_timer = randf_range(1.8, 3.2)
		elif roll < 0.86:
			_wk_idle_state = "tail_wag"
			_wk_idle_anim_t = 0.0
			_wk_idle_timer = randf_range(1.2, 2.0)
		else:
			_wk_idle_state = "happy_hop"
			_wk_idle_anim_t = 0.0
			_wk_idle_timer = 0.90

func _update_camera(delta: float) -> void:
	_update_quest_tracking_arrow(delta)
	if _camera == null:
		return
	_cam_focus = _cam_focus.lerp(global_position, clampf(delta * 7.5, 0.0, 1.0))
	if is_interior_mode:
		_camera.size = INT_ORTHO_SIZE
		_camera.global_position = INT_ORTHO_CAM_OFFSET
		_camera.look_at(Vector3.ZERO, Vector3.UP)
	else:
		_camera.size = lerpf(_camera.size, ORTHO_BASE_SIZE * _cam_zoom, clampf(delta * 10.0, 0.0, 1.0))
		_camera.global_position = _cam_focus + ORTHO_CAM_OFFSET
		_camera.look_at(_cam_focus + Vector3(0.0, 0.95, -0.4), Vector3.UP)

func _emit_prompt(txt: String) -> void:
	if txt != _last_prompt:
		_last_prompt = txt
		nearest_prompt_changed.emit(txt)

# ==============================================================================
# CLIENT-ONLY 3D QUEST TRACKING COMPASS ARROW & CROSS-ZONE ROUTE RESOLVER
# ==============================================================================
func _build_quest_tracking_arrow() -> void:
	_quest_arrow_root = Node3D.new()
	_quest_arrow_root.name = "LocalQuestCompassArrow"
	_quest_arrow_root.visible = false
	add_child(_quest_arrow_root)

	_quest_arrow_body = Node3D.new()
	_quest_arrow_root.add_child(_quest_arrow_body)

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(1.0, 0.90, 0.26, 1.0)
	gold_mat.emission_enabled = true
	gold_mat.emission = Color(1.0, 0.82, 0.16)
	gold_mat.emission_energy_multiplier = 2.4
	gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gold_mat.render_priority = 3

	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.24, 0.13, 0.03, 1.0)
	rim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rim_mat.render_priority = 2

	var mk_chev := func(scale_v: float, mat_v: Material, y_off: float) -> MeshInstance3D:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tip := Vector3(0.0, 0.0, 0.48) * scale_v
		var l_out := Vector3(-0.34, 0.0, -0.22) * scale_v
		var r_out := Vector3(0.34, 0.0, -0.22) * scale_v
		var notch := Vector3(0.0, 0.0, -0.02) * scale_v
		st.add_vertex(tip); st.add_vertex(r_out); st.add_vertex(notch)
		st.add_vertex(tip); st.add_vertex(notch); st.add_vertex(l_out)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat_v
		mi.position = Vector3(0.0, y_off, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return mi

	_quest_arrow_body.add_child(mk_chev.call(1.22, rim_mat, 0.0))
	_quest_arrow_body.add_child(mk_chev.call(0.98, gold_mat, 0.05))

	var pip := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.075; pm.height = 0.055
	pip.mesh = pm
	pip.material_override = gold_mat
	pip.position = Vector3(0.0, 0.05, -0.36)
	pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quest_arrow_body.add_child(pip)

func _norm_quest_zone_id(z: String) -> String:
	match z:
		"sunmeadow", "sunmeadow_village":
			return "sunmeadow_village"
		"route1", "route1_timberland", "route1_whispering_timberland":
			return "route1_timberland"
		"route2", "route2_willowmist", "route2_willowmist_riverway":
			return "route2_willowmist_riverway"
		"route3", "route3_amberleaf", "route3_amberleaf_foothills":
			return "route3_amberleaf_foothills"
		"route4", "route4_highlands", "route4_verdant_highlands":
			return "route4_verdant_highlands"
	return z

func _resolve_tracked_quest_target() -> Dictionary:
	var tq := GameState.get_tracked_quest_entry()
	if tq.is_empty():
		return {}
	var tt: Dictionary = tq.get("track_target", {})
	if tt.is_empty():
		return {}
	var t_zone: String = _norm_quest_zone_id(str(tt.get("zone", "sunmeadow_village")))
	var t_int: String = str(tt.get("interior", ""))
	var t_kind: String = str(tt.get("interact_kind", ""))
	var t_id: String = str(tt.get("interact_id", ""))
	var t_hint: String = str(tt.get("hint", str(tq.get("title", ""))))
	var p_xz := Vector2(global_position.x, global_position.z)

	if is_interior_mode:
		if not t_int.is_empty() and t_int == GameState.current_interior_id:
			for it in interactables:
				var k := str(it.get("kind", ""))
				var iid := str(it.get("id", ""))
				if (not t_id.is_empty() and (iid == t_id or k == t_id)) or (not t_kind.is_empty() and k == t_kind):
					return {"xz": it.get("pos_xz", Vector2.ZERO), "hint": t_hint, "in_scene": true}
		for it in interactables:
			if str(it.get("kind", "")) == "exit_door":
				return {"xz": it.get("pos_xz", Vector2.ZERO), "hint": "Step Outside → " + t_hint, "in_scene": false}
		return {}

	var cur_zone := _norm_quest_zone_id(GameState.current_zone_id)
	if t_zone == cur_zone:
		if not t_int.is_empty():
			for it in interactables:
				if str(it.get("kind", "")) == "door":
					var dd: Dictionary = it.get("door_data", {})
					if str(it.get("id", "")) == t_int or str(dd.get("id", "")) == t_int:
						return {"xz": it.get("pos_xz", Vector2.ZERO), "hint": t_hint, "in_scene": true}
		var best_xz := Vector2.ZERO
		var best_d := 999999.0
		var found := false
		for it in interactables:
			var k := str(it.get("kind", ""))
			var iid := str(it.get("id", ""))
			var npc_id := str((it.get("npc_data", {}) as Dictionary).get("id", ""))
			var matched := false
			if not t_id.is_empty() and (iid == t_id or npc_id == t_id):
				matched = true
			elif t_id.is_empty() and not t_kind.is_empty() and k == t_kind:
				matched = true
			if matched:
				var xz: Vector2 = it.get("pos_xz", Vector2.ZERO)
				var d := p_xz.distance_to(xz)
				if d < best_d:
					best_d = d
					best_xz = xz
					found = true
		if found:
			return {"xz": best_xz, "hint": t_hint, "in_scene": true}
		return {}

	if cur_zone == "sunmeadow_village":
		match t_zone:
			"route1_timberland", "route4_verdant_highlands":
				return {"xz": Vector2(-0.2, -38.4), "hint": "Head North → Whispering Timberland", "in_scene": false}
			"route2_willowmist_riverway":
				return {"xz": Vector2(-46.0, -0.75), "hint": "Head West → Willowmist Riverway", "in_scene": false}
			"route3_amberleaf_foothills":
				return {"xz": Vector2(46.2, -0.90), "hint": "Head East → Amberleaf Foothills", "in_scene": false}
	elif cur_zone == "route1_timberland":
		if t_zone == "route4_verdant_highlands":
			return {"xz": Vector2(0.0, -40.8), "hint": "Head North → Verdant Highlands", "in_scene": false}
		return {"xz": Vector2(0.0, 42.5), "hint": "Head South → Sunmeadow Village", "in_scene": false}
	elif cur_zone == "route4_verdant_highlands":
		return {"xz": Vector2(0.0, 41.4), "hint": "Head South → Whispering Timberland", "in_scene": false}
	elif cur_zone == "route2_willowmist_riverway":
		return {"xz": Vector2(41.2, 1.8), "hint": "Head East → Sunmeadow Village", "in_scene": false}
	elif cur_zone == "route3_amberleaf_foothills":
		return {"xz": Vector2(-41.2, 1.8), "hint": "Head West → Sunmeadow Village", "in_scene": false}
	return {}

func _update_quest_tracking_arrow(delta: float) -> void:
	if _quest_arrow_root == null:
		return
	if GameState.tracked_quest_id.is_empty() or AudioManager.cutscene_active:
		tracked_quest_has_target = false
		tracked_quest_nav_hint = ""
		_quest_arrow_root.visible = false
		return
	_tracked_quest_refresh_cd -= delta
	if _tracked_quest_refresh_cd <= 0.0:
		_tracked_quest_refresh_cd = 0.12
		var res := _resolve_tracked_quest_target()
		if res.is_empty():
			tracked_quest_has_target = false
			tracked_quest_nav_hint = ""
			_quest_arrow_root.visible = false
			return
		tracked_quest_has_target = true
		tracked_quest_world_xz = res["xz"]
		tracked_quest_nav_hint = str(res["hint"])
	if not tracked_quest_has_target:
		_quest_arrow_root.visible = false
		return
	var p_xz := Vector2(global_position.x, global_position.z)
	var diff := tracked_quest_world_xz - p_xz
	var dist := diff.length()
	tracked_quest_dist_m = dist
	if dist < 2.25:
		_quest_arrow_root.visible = false
		return
	_quest_arrow_root.visible = true
	var dir_xz := diff / maxf(0.001, dist)
	var t := Time.get_ticks_msec() * 0.001
	var orbit_r := (1.15 if is_interior_mode else 1.52) + sin(t * 4.8) * 0.10
	var bob_y := 0.34 + sin(t * 4.2) * 0.04
	_quest_arrow_root.position = Vector3(dir_xz.x * orbit_r, bob_y, dir_xz.y * orbit_r)
	var yaw := atan2(dir_xz.x, dir_xz.y)
	_quest_arrow_body.rotation = Vector3(0.0, yaw, 0.0)
	var sc := (0.90 if is_interior_mode else 1.12) * (0.96 + 0.07 * sin(t * 5.2))
	_quest_arrow_body.scale = Vector3.ONE * sc
