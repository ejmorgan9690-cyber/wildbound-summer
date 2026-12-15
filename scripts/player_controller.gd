extends CharacterBody3D
class_name PlayerController

# HD-2D Playable Hero + Wildkin Follower + Smooth 3/4 Follow Camera
# Supports WASD / Arrows, Mouse Click-to-Move & Click-to-Interact, Mobile Touch D-Pad,
# walking over angled 3D bridges, riverbank safety, and side-by-side bench sitting.

signal interact_triggered(target: Dictionary)
signal nearest_prompt_changed(prompt_text: String)
signal wild_grass_step

const OutfitShader3D := preload("res://shaders/outfit_recolor_3d.gdshader")

const MOVE_SPEED := 4.65
const GRAVITY := 24.0
const WATER_GUARD_Y := -0.60
const STRIDE_DIST := 0.56 # Distance-driven stride cadence (zero ice skating!)

var is_interior_mode: bool = false
var input_locked: bool = false
var mobile_move_vec: Vector2 = Vector2.ZERO
var interactables: Array[Dictionary] = []
var pathfinder: RefCounted = null

var facing_dir: String = "down"
var is_sitting: bool = false
var current_bench: Dictionary = {}
var _dist_accum: float = 0.0
var _walk_frame_idx: int = 0 # 0=idle/pass, 1=walk1/contact, 2=idle/pass, 3=walk2/contact
var _is_walking: bool = false
var _stuck_timer: float = 0.0
var _grass_step_accum: float = 0.0

var _path_waypoints: Array[Vector3] = []
var _has_click_target: bool = false
var _pending_interact: Dictionary = {}

var _cam_zoom: float = 1.72
var _camera: Camera3D = null
var _sprite: Sprite3D = null
var _hero_mat: ShaderMaterial = null
var _target_ring: MeshInstance3D = null
var _step_dust: CPUParticles3D = null

# Wildkin Follower
var _follower_root: Node3D = null
var _follower_sprite: Sprite3D = null
var _follower_phase: float = 0.0
var _follower_species_loaded: String = ""

var _last_prompt: String = ""

func _ready() -> void:
	name = "Player"
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.50
	wall_min_slide_angle = deg_to_rad(10.0)

	# Collision Capsule sized for clean doorways, tight bridge rails & solid fountain/fences
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.45
	col.shape = cap
	col.position = Vector3(0.0, 0.725, 0.0)
	add_child(col)

	# HD-2D Hero Sprite3D (grounded cleanly, tilted -18 deg to match Concept 1 village art, garment-only dye shader!)
	_sprite = Sprite3D.new()
	_sprite.name = "HeroSprite"
	_sprite.centered = false
	_sprite.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	_sprite.position = Vector3(0.0, -0.02, 0.0)
	_sprite.shaded = true
	_sprite.double_sided = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_hero_mat = ShaderMaterial.new()
	_hero_mat.shader = OutfitShader3D
	_sprite.material_override = _hero_mat
	add_child(_sprite)
	_refresh_hero_sprite()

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
	_target_ring.material_override = rmat
	_target_ring.visible = false
	_target_ring.top_level = true
	add_child(_target_ring)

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
	add_child(_follower_root)

	_follower_sprite = Sprite3D.new()
	_follower_sprite.name = "WildkinSprite"
	_follower_sprite.centered = false
	_follower_sprite.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	_follower_sprite.shaded = true
	_follower_sprite.double_sided = true
	_follower_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_follower_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_follower_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_follower_root.add_child(_follower_sprite)
	_follower_root.global_position = global_position + Vector3(-1.3, 0.0, 0.9)

	GameState.state_changed.connect(_on_game_state_changed)
	_refresh_follower_visuals()

func attach_camera(cam: Camera3D) -> void:
	_camera = cam
	_camera.current = true
	_snap_camera_immediate()

func _snap_camera_immediate() -> void:
	if _camera == null:
		return
	var offset := Vector3(0.0, 11.2, 14.5) * _cam_zoom if not is_interior_mode else Vector3(0.0, 7.2, 9.6)
	var look_at_pt := global_position + Vector3(0.0, 1.0, -0.4)
	_camera.look_at_from_position(global_position + offset, look_at_pt, Vector3.UP)

func _on_game_state_changed() -> void:
	_refresh_hero_sprite()
	_refresh_follower_visuals()

func adjust_zoom(delta_zoom: float) -> void:
	_cam_zoom = clampf(_cam_zoom + delta_zoom, 0.65, 3.80)

func _refresh_hero_sprite() -> void:
	if _sprite == null:
		return
	var suffix := ""
	if _is_walking and not is_sitting:
		var beat := _walk_frame_idx % 4
		if beat == 1:
			suffix = "-walk1"
		elif beat == 3:
			suffix = "-walk2"

	var tex_path: String = "res://assets/sprites/%s-%s%s.png" % [GameState.hero_preset, facing_dir, suffix]
	var tex := GameState.load_tex(tex_path)
	if tex == null:
		tex = GameState.load_tex("res://assets/sprites/%s-%s.png" % [GameState.hero_preset, facing_dir])
	if tex == null:
		tex = GameState.load_tex("res://assets/sprites/hero-male-1-down.png")

	var world_h := 2.08 if is_sitting else 2.48
	if tex != null:
		_sprite.texture = tex
		_sprite.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
		_sprite.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
		_sprite.flip_h = false
		_sprite.modulate = Color.WHITE
		if _hero_mat != null:
			_hero_mat.set_shader_parameter("sprite_tex", tex)
			_hero_mat.set_shader_parameter("flip_x", false)
			GameState.apply_outfit_dye_to_material(_hero_mat, GameState.hero_preset, GameState.outfit_top_name, GameState.outfit_bottom_name, false)

func _refresh_follower_visuals() -> void:
	if _follower_root == null or _follower_sprite == null:
		return
	if GameState.party.is_empty():
		_follower_root.visible = false
		_follower_species_loaded = ""
		return
	_follower_root.visible = true
	var sp_id: String = str(GameState.party[0].get("species_id", "bramblet"))
	_follower_species_loaded = sp_id
	_apply_follower_sprite(facing_dir, is_sitting)

func _apply_follower_sprite(dir: String, sitting: bool) -> void:
	if _follower_species_loaded.is_empty():
		return
	var sp_id := _follower_species_loaded
	var tex_path := "res://assets/sprites/%s.png" % sp_id
	var flip_h := false
	var world_h := 1.18

	if sitting:
		world_h = 1.05
		if dir == "down":
			var cand := "res://assets/sprites/%s-sit-down.png" % sp_id
			if GameState.load_tex(cand) != null:
				tex_path = cand
		elif dir == "right":
			var cand_r := "res://assets/sprites/%s-sit-right.png" % sp_id
			if GameState.load_tex(cand_r) != null:
				tex_path = cand_r
		elif dir == "left":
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
		elif dir == "left":
			flip_h = true

	var tex := GameState.load_tex(tex_path)
	if tex != null:
		_follower_sprite.texture = tex
		_follower_sprite.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
		_follower_sprite.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
		_follower_sprite.flip_h = flip_h

func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				adjust_zoom(-0.16)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				adjust_zoom(0.16)
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				_handle_world_click(mb.position)

	if event.is_action_pressed("interact"):
		if is_sitting:
			stand_up_from_bench()
			return
		var near := _find_nearest_interactable(global_position, 2.85)
		if not near.is_empty():
			_execute_interaction(near)

func _handle_world_click(screen_pos: Vector2) -> void:
	if _camera == null:
		return
	var ray_from := _camera.project_ray_origin(screen_pos)
	var ray_dir := _camera.project_ray_normal(screen_pos)
	var ray_to := ray_from + ray_dir * 160.0

	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return

	var hit_pos: Vector3 = hit["position"]
	if is_sitting:
		stand_up_from_bench()

	# Check if user clicked near a specific door, bench, NPC, tree, waystone, or fishing spot
	var clicked_obj := _find_clicked_interactable(hit_pos)
	if not clicked_obj.is_empty():
		var walk_xz: Vector2 = clicked_obj.get("walk_xz", clicked_obj["pos_xz"])
		var dest := Vector3(walk_xz.x, hit_pos.y, walk_xz.y)
		_set_click_destination(dest)
		_pending_interact = clicked_obj
		# Place glowing gold click ring precisely on the target's base/doorstep!
		var ring_xz: Vector2 = clicked_obj.get("ring_xz", clicked_obj["pos_xz"])
		_target_ring.global_position = Vector3(ring_xz.x, maxf(hit_pos.y, 0.0) + 0.06, ring_xz.y)
		_target_ring.visible = true
		return

	# Normal ground click-to-move with road-aware A* pathfinding!
	_pending_interact = {}
	_set_click_destination(hit_pos)
	_target_ring.global_position = hit_pos + Vector3(0.0, 0.06, 0.0)
	_target_ring.visible = true

func _set_click_destination(dest: Vector3) -> void:
	if pathfinder != null and not is_interior_mode:
		_path_waypoints = pathfinder.find_path(global_position, dest)
	else:
		_path_waypoints = [dest]
	_has_click_target = not _path_waypoints.is_empty()

func _find_clicked_interactable(hit_pos: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 999.0
	var hp_xz := Vector2(hit_pos.x, hit_pos.z)
	for item in interactables:
		var pos_xz: Vector2 = item["pos_xz"]
		var click_r: float = float(item.get("click_radius", 2.0))
		var d := hp_xz.distance_to(pos_xz)
		if d <= click_r and d < best_d:
			best_d = d
			best = item
	return best

func _find_nearest_interactable(world_pos: Vector3, max_dist: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	var p_xz := Vector2(world_pos.x, world_pos.z)
	for item in interactables:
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

	var seat_p: Vector3 = bench_data["seat_player"]
	global_position = seat_p
	_refresh_hero_sprite()

	# Hop Wildkin right beside the player facing the exact same direction!
	if not GameState.party.is_empty():
		var seat_wk: Vector3 = bench_data["seat_wk"]
		_follower_root.global_position = seat_wk
		_apply_follower_sprite(facing_dir, true)

func stand_up_from_bench() -> void:
	if not is_sitting:
		return
	var front_xz: Vector2 = current_bench.get("front_xz", Vector2(global_position.x, global_position.z + 1.0))
	is_sitting = false
	current_bench = {}
	global_position = Vector3(front_xz.x, 0.12, front_xz.y)
	_refresh_hero_sprite()
	_apply_follower_sprite(facing_dir, false)

func _execute_interaction(target: Dictionary) -> void:
	_has_click_target = false
	_pending_interact = {}
	_target_ring.visible = false
	if str(target.get("kind", "")) == "bench":
		sit_on_bench(target["bench_data"])
		return
	interact_triggered.emit(target)

func _physics_process(delta: float) -> void:
	var move_dir := Vector2.ZERO

	if not input_locked:
		var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if kb.length() > 0.08:
			move_dir = kb
			_has_click_target = false
			_path_waypoints.clear()
			_pending_interact = {}
			_target_ring.visible = false
			if is_sitting:
				stand_up_from_bench()
		elif mobile_move_vec.length() > 0.08:
			move_dir = mobile_move_vec
			_has_click_target = false
			_path_waypoints.clear()
			_pending_interact = {}
			_target_ring.visible = false
			if is_sitting:
				stand_up_from_bench()
		elif _has_click_target and not is_sitting:
			while not _path_waypoints.is_empty():
				var wp: Vector3 = _path_waypoints[0]
				var to_wp := Vector2(wp.x - global_position.x, wp.z - global_position.z)
				var is_last := (_path_waypoints.size() == 1)
				var arrive_r := (0.92 if not _pending_interact.is_empty() else 0.36) if is_last else 0.48
				if to_wp.length() <= arrive_r:
					_path_waypoints.pop_front()
				else:
					move_dir = to_wp.normalized()
					break
			if _path_waypoints.is_empty():
				_has_click_target = false
				_target_ring.visible = false
				if not _pending_interact.is_empty():
					var p := _pending_interact
					_pending_interact = {}
					_execute_interaction(p)

	if is_sitting:
		_update_camera(delta)
		_emit_prompt("Seated on Bench — Press E or Move to stand up")
		return

	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var prev_pos := global_position
	velocity.x = move_dir.x * MOVE_SPEED
	velocity.z = move_dir.y * MOVE_SPEED
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.25

	move_and_slide()

	# World boundary & Riverbank Water Safety Guard (bridges sit at y >= 0.05 so crossing bridges works seamlessly!)
	if not is_interior_mode:
		global_position.x = clampf(global_position.x, -44.0, 44.0)
		global_position.z = clampf(global_position.z, -38.0, 36.0)
		if global_position.y < WATER_GUARD_Y:
			global_position = prev_pos
			velocity = Vector3.ZERO
			_has_click_target = false
			_target_ring.visible = false
	else:
		global_position.x = clampf(global_position.x, -6.2, 6.2)
		global_position.z = clampf(global_position.z, -4.6, 4.6)

	# Distance-Driven Natural 4-Beat Walk Cycle (ZERO ice skating, feet match actual ground moved!)
	var actual_moved := Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length()
	var moving := move_dir.length() > 0.08 and actual_moved > 0.004

	if _has_click_target and move_dir.length() > 0.08:
		if actual_moved < 0.01:
			_stuck_timer += delta
			if _stuck_timer > 0.55:
				_stuck_timer = 0.0
				_has_click_target = false
				_path_waypoints.clear()
				_pending_interact = {}
				_target_ring.visible = false
		else:
			_stuck_timer = 0.0
	else:
		_stuck_timer = 0.0

	if moving:
		var new_dir := facing_dir
		if absf(move_dir.x) > absf(move_dir.y):
			new_dir = "right" if move_dir.x > 0.0 else "left"
		else:
			new_dir = "down" if move_dir.y > 0.0 else "up"
		var need_refresh := false
		if new_dir != facing_dir:
			facing_dir = new_dir
			need_refresh = true
		if not _is_walking:
			_is_walking = true
			_walk_frame_idx = 1
			_dist_accum = 0.0
			need_refresh = true
		else:
			_dist_accum += actual_moved
			if _dist_accum >= STRIDE_DIST:
				_dist_accum -= STRIDE_DIST
				_walk_frame_idx = (_walk_frame_idx + 1) % 4
				need_refresh = true
				# Emit tiny dust puff right when boot plants on contact frames (1 & 3)!
				if (_walk_frame_idx == 1 or _walk_frame_idx == 3) and _step_dust != null:
					_step_dust.restart()
					_step_dust.emitting = true
		if need_refresh:
			_refresh_hero_sprite()
		# Natural gait head bob: rises slightly (+5cm) on passing frame (0, 2), plants solidly (0cm) on foot contact (1, 3)!
		var gait_lift := 0.055 if (_walk_frame_idx % 2 == 0) else 0.0
		_sprite.position.y = lerpf(_sprite.position.y, -0.02 + gait_lift, delta * 22.0)

		# Wild tall grass encounter check on outer village edges
		if not is_interior_mode and GameState.starter_chosen:
			var out_of_town := absf(global_position.x) > 33.5 or global_position.z < -22.0 or global_position.z > 32.5
			if out_of_town:
				_grass_step_accum += actual_moved
				if _grass_step_accum > 7.5:
					_grass_step_accum = 0.0
					if randf() < 0.36:
						wild_grass_step.emit()
	else:
		if _is_walking:
			_is_walking = false
			_walk_frame_idx = 0
			_dist_accum = 0.0
			_refresh_hero_sprite()
		_sprite.position.y = lerpf(_sprite.position.y, -0.02, delta * 18.0)

	# Pulse Click Ring
	if _target_ring.visible:
		var s := 1.0 + sin(Time.get_ticks_msec() * 0.009) * 0.12
		_target_ring.scale = Vector3(s, 1.0, s)

	# Update Wildkin Follower smooth trailing (subtle natural hop, never glitching!)
	_update_follower(delta)

	# Update Camera
	_update_camera(delta)

	# Update Context Interaction Prompt
	var near := _find_nearest_interactable(global_position, 2.75)
	if not near.is_empty():
		_emit_prompt("Press E or Click: %s" % str(near.get("label", "Interact")))
	else:
		_emit_prompt("")

func _update_follower(delta: float) -> void:
	if _follower_root == null or not _follower_root.visible:
		return
	var back_offset := Vector3(0.0, 0.0, 1.35)
	if facing_dir == "down": back_offset = Vector3(0.0, 0.0, -1.35)
	elif facing_dir == "up": back_offset = Vector3(0.0, 0.0, 1.35)
	elif facing_dir == "left": back_offset = Vector3(1.35, 0.0, 0.15)
	elif facing_dir == "right": back_offset = Vector3(-1.35, 0.0, 0.15)

	var desired := global_position + back_offset
	var diff := desired - _follower_root.global_position
	var flat_dist := Vector2(diff.x, diff.z).length()
	if flat_dist > 7.0:
		_follower_root.global_position = desired
	elif flat_dist > 0.25:
		_follower_root.global_position = _follower_root.global_position.lerp(desired, clampf(delta * 5.2, 0.0, 1.0))
		_follower_phase += delta * 6.5
		_follower_sprite.position.y = absf(sin(_follower_phase)) * 0.06
		var fdir := "down"
		if absf(diff.x) > absf(diff.z):
			fdir = "right" if diff.x > 0.0 else "left"
		else:
			fdir = "down" if diff.z > 0.0 else "up"
		_apply_follower_sprite(fdir, false)
	else:
		_follower_sprite.position.y = lerpf(_follower_sprite.position.y, 0.0, delta * 10.0)

func _update_camera(delta: float) -> void:
	if _camera == null:
		return
	var offset := Vector3(0.0, 11.2, 14.5) * _cam_zoom if not is_interior_mode else Vector3(0.0, 7.2, 9.6)
	var desired_pos := global_position + offset
	_camera.global_position = _camera.global_position.lerp(desired_pos, clampf(delta * 6.5, 0.0, 1.0))
	_camera.look_at(global_position + Vector3(0.0, 0.95, -0.4), Vector3.UP)

func _emit_prompt(txt: String) -> void:
	if txt != _last_prompt:
		_last_prompt = txt
		nearest_prompt_changed.emit(txt)
