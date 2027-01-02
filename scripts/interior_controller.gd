extends Node3D

# Hand-Painted 2.5D Illustrated Diorama Interior Controller!
# Renders every building interior as a bespoke sunlit hand-inked & watercolor cutaway diorama
# with exact 1:1 orthographic UV <-> 3D floor mapping, real walkable rooms & doorways,
# depth-sorted foreground cutouts (counters, fountains, partition archways), subtle living hearth firelight,
# animated healing fountain shimmer, working 2nd-floor staircases, and unified ~6.5-head Storybook NPCs!

const PlayerScript := preload("res://scripts/player_controller.gd")
const HudScript := preload("res://scripts/hud_controller.gd")
const InteriorPathfinderScript := preload("res://scripts/interior_pathfinder.gd")
const CrispCharShader := preload("res://shaders/crisp_character_3d.gdshader")
const StorybookFireScript := preload("res://scripts/storybook_fire.gd")

const INT_ORTHO_SIZE := 11.6
const INT_ASPECT := 16.0 / 9.0
const INT_CAM_OFFSET := Vector3(0.0, 20.0, 25.6)
const INT_SIN_PITCH := 20.0 / 32.4863048 # Exact sin(pitch) for (0, 20, 25.6) -> (0, 0, 0)
const INTERIOR_NPC_SCALE := 1.45
const INTERIOR_ANIMAL_SCALE := 1.32
const INTERIOR_PEDESTAL_SCALE := 1.25
# Temporarily disabled in gameplay while preserving all chair data, cutouts & seated pose assets for future rework.
const INTERIOR_CHAIRS_ENABLED := false

var player: CharacterBody3D
var hud: CanvasLayer
var _camera: Camera3D = null
var _backdrop_mesh: MeshInstance3D = null
var _int_id: String = "wayfarer_lab"
var _floor_idx: int = 1
var _room_root: Node3D = null
var _pedestal_nodes: Dictionary = {}
var _hearth_effects: Array[Dictionary] = []
var _fountain_rings: Array[MeshInstance3D] = []
var _home_desk_ring: Node3D = null
var _home_desk_marker_base_y: float = 0.0
var _interactable_sparkles: Array[Dictionary] = []
var _sparkle_tex: ImageTexture = null
var _interior_npcs: Dictionary = {}
var _living_interior_npcs: Array[Dictionary] = []
var _heal_aura_active: bool = false
var _heal_aura_t: float = 0.0
var _heal_aura_dur: float = 1.65
var _heal_aura_root: Node3D = null
var _heal_aura_center: Vector3 = Vector3.ZERO
var _heal_aura_orbs: Array[Dictionary] = []
var _heal_aura_rings: Array[Dictionary] = []
var _heal_aura_lights: Array[OmniLight3D] = []
var _heal_aura_floor_mat: StandardMaterial3D = null
var _heal_aura_healed_mid: bool = false
var _talking_interior_npc_key: String = ""
var _interior_animals: Array[Dictionary] = []
var _garrick_marker_sprite: Sprite3D = null
var _garrick_marker_base_y: float = 0.0
var _fern_marker_sprite: Sprite3D = null
var _fern_marker_base_y: float = 0.0
var _maren_marker_sprite: Sprite3D = null
var _maren_marker_base_y: float = 0.0
var _orin_marker_sprite: Sprite3D = null
var _orin_marker_base_y: float = 0.0
var _pip_marker_sprite: Sprite3D = null
var _pip_marker_base_y: float = 0.0
var _vespera_marker_sprite: Sprite3D = null
var _vespera_marker_base_y: float = 0.0
var _aldric_marker_sprite: Sprite3D = null
var _aldric_marker_base_y: float = 0.0
var _indoor_cook_active: bool = false
# Sunmeadow Windmill Indoor Stone Gristmill Milling & Quest Repair Highlight!
var _indoor_mill_active: bool = false
var _indoor_mill_remaining: int = 0
var _indoor_mill_done: int = 0
var _indoor_mill_progress: float = 0.0
var _indoor_mill_dur: float = 2.8
var _indoor_mill_anim_t: float = 0.0
var _indoor_mill_pos_xz: Vector2 = Vector2.ZERO
var _mill_quest_fx_node: Node3D = null
var _mill_quest_ring: MeshInstance3D = null
var _mill_quest_marker: Sprite3D = null
var _mill_quest_marker_base_y: float = 0.0
var _mill_click_pulse: float = 0.0
var _mill_flour_particles: Array[Dictionary] = []
var _mill_dust_cd: float = 0.0
# Apothecary Vespera's Brass Alembic Animated Brewing & Quest Objective Highlight!
var _indoor_brew_active: bool = false
var _indoor_brew_recipe_id: String = ""
var _indoor_brew_recipe_name: String = ""
var _indoor_brew_remaining: int = 0
var _indoor_brew_done: int = 0
var _indoor_brew_xp_total: int = 0
var _indoor_brew_progress: float = 0.0
var _indoor_brew_dur: float = 2.0
var _indoor_brew_anim_t: float = 0.0
var _indoor_alembic_pos_xz: Vector2 = Vector2.ZERO
var _indoor_alembic_walk_xz: Vector2 = Vector2.ZERO
var _alembic_quest_fx_node: Node3D = null
var _alembic_quest_ring: MeshInstance3D = null
var _alembic_quest_marker: Sprite3D = null
var _alembic_quest_marker_base_y: float = 0.0
var _alembic_click_pulse: float = 0.0
var _alembic_vapor_particles: Array[Dictionary] = []
var _alembic_vapor_cd: float = 0.0
# Grandma Maren's Hearth Stove Quest Objective Highlight!
var _maren_stove_quest_fx_node: Node3D = null
var _maren_stove_quest_ring: MeshInstance3D = null
var _maren_stove_quest_marker: Sprite3D = null
var _maren_stove_quest_marker_base_y: float = 0.0
var _maren_stove_click_pulse: float = 0.0
var _indoor_cook_recipe_id: String = ""
var _indoor_cook_station: Dictionary = {}
var _indoor_cook_remaining: int = 0
var _indoor_cook_done: int = 0
var _indoor_cook_burned: int = 0
var _indoor_cook_progress: float = 0.0
var _indoor_cook_dur: float = 1.65
var _indoor_cook_anim_t: float = 0.0
var _stove_approach_tries: int = 0

# Exact kneeling spot right beside Grandma Maren's oven door (hero kneels facing the firebox, skillet held to the door!)
func _maren_stove_kneel_xz() -> Vector2:
	return _uv_to_xz(0.624, 0.512)

func _maren_stove_door_xz() -> Vector2:
	return _uv_to_xz(0.651, 0.470)
var _npc_flash_timers: Dictionary = {}
var _soft_glow_tex: Texture2D = null
var _room_char_scale: float = INTERIOR_NPC_SCALE
var _wall_rects_xz: Array[Rect2] = []
var _int_pathfinder: RefCounted = null

func _ready() -> void:
	_int_id = GameState.current_interior_id
	if _int_id.is_empty():
		_int_id = "wayfarer_lab"

	_soft_glow_tex = _make_soft_radial_glow_tex()
	_setup_lighting_and_camera()

	hud = HudScript.new()
	add_child(hud)

	player = PlayerScript.new()
	player.is_interior_mode = true
	player.position = Vector3(0.0, 0.05, 4.0)
	add_child(player)
	player.attach_camera(_camera)
	hud.set_local_player_ref(player)

	hud.modal_state_changed.connect(func(is_open: bool):
		player.input_locked = is_open
		if not is_open:
			_talking_interior_npc_key = ""
	)
	hud.mobile_vector_changed.connect(func(v: Vector2): player.mobile_move_vec = v)
	hud.mobile_interact_pressed.connect(func():
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
	)
	player.nearest_prompt_changed.connect(hud.set_prompt_text)
	player.interact_triggered.connect(_on_interact)
	player.interactable_clicked.connect(_on_interactable_clicked)
	hud.light_fire_requested.connect(func(_log_id: String):
		hud.show_toast("Step outside to light a campfire on the ground with your wood!")
	)
	hud.cook_batch_requested.connect(_start_indoor_cooking)
	hud.alchemy_brew_requested.connect(_start_indoor_brewing)
	hud.cooking_dock_stop_requested.connect(func():
		if _indoor_cook_active: _stop_indoor_cooking()
		if _indoor_mill_active: _stop_indoor_milling()
		if _indoor_brew_active: _stop_indoor_brewing()
	)
	GameState.state_changed.connect(_sync_all_interior_markers)

	var init_floor := GameState.saved_interior_floor if GameState.has_saved_interior_pos else 1
	_load_floor(init_floor, Vector2(-1.0, -1.0))
	if GameState.has_saved_interior_pos:
		player.position = GameState.saved_interior_pos
		if player.has_method("set_facing_yaw_direct"):
			player.set_facing_yaw_direct(GameState.saved_facing_yaw)
	GameState.register_active_player(player, true, func(): return _floor_idx)

	# Keep dramatic Rift Omen music active until the Guildhall Ambush cutscene resolves!
	var rift_crisis := bool(GameState.flags.get("seen_prologue_cutscene", false)) and not bool(GameState.flags.get("seen_guildhall_cutscene", false))
	if rift_crisis:
		AudioManager.set_overworld_music_memory("rift_omen")
		AudioManager.play_music("rift_omen", 0.0)
	elif _int_id in ["wayfarer_lab", "sanctuary_lodge"]:
		AudioManager.play_music("mystic")
	else:
		AudioManager.play_music("village")
	AudioManager.set_weather_audio(GameState.weather, true)

	# Trigger Chapter 1 Guildhall Ambush Cutscene (Commander Vex Rift Ambush + Sheltered Wildkin + Mystery Stone!) on first visit!
	if _int_id == "wayfarer_lab" and not bool(GameState.flags.get("seen_guildhall_cutscene", false)):
		call_deferred("_trigger_guildhall_cutscene")

func _trigger_guildhall_cutscene() -> void:
	hud.play_cutscene("chapter1_lab_bonding", func():
		GameState.flags["seen_guildhall_cutscene"] = true
		GameState.flags["met_aldric"] = true
		GameState.save_game()
		GameState.state_changed.emit()
		hud.show_toast("Bramblet, Blazeling, and Finspark are drawn to your stone! Reach out to one or speak with Aldric.")
	)

func _uv_to_world(u: float, v: float) -> Vector3:
	var world_w := INT_ORTHO_SIZE * INT_ASPECT
	var wx := (u - 0.5) * world_w
	var wz := (v - 0.5) * (INT_ORTHO_SIZE / INT_SIN_PITCH)
	return Vector3(wx, 0.0, wz)

func _uv_to_xz(u: float, v: float) -> Vector2:
	var p := _uv_to_world(u, v)
	return Vector2(p.x, p.z)

func _get_interior_title(int_id: String) -> String:
	if int_id == "garrick_cabin":
		return "Old Garrick's Timber Cabin"
	if int_id == "alchemist_cabin":
		return "Apothecary Vespera's Cabin"
	if int_id == "sunmeadow_windmill":
		return "Sunmeadow Windmill"
	for d in GameState.BUILDING_DOORS:
		if str(d["id"]) == int_id:
			return str(d["name"])
	return "Sunmeadow Cottage"

func _make_soft_radial_glow_tex() -> ImageTexture:
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - smoothstep(0.0, 1.0, r), 0.0, 1.0)
			a = pow(a, 2.1)
			img.set_pixel(x, y, Color(1.0, 0.78, 0.36, a))
	return ImageTexture.create_from_image(img)

func _make_subtle_sparkle_tex() -> ImageTexture:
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
	return ImageTexture.create_from_image(img)

func _add_subtle_interactable_sparkle(pos_xz: Vector2, height_y: float = 0.82, tint: Color = Color(1.0, 0.90, 0.56)) -> void:
	if _room_root == null:
		return
	if _sparkle_tex == null:
		_sparkle_tex = _make_subtle_sparkle_tex()
	var holder := Node3D.new()
	holder.name = "SubtleInteractableSparkle"
	holder.position = Vector3(pos_xz.x, 0.0, pos_xz.y)
	_room_root.add_child(holder)

	var main_sp := Sprite3D.new()
	main_sp.texture = _sparkle_tex
	main_sp.centered = true
	main_sp.pixel_size = 0.0114
	main_sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	main_sp.shaded = false
	main_sp.no_depth_test = false
	main_sp.render_priority = 5
	main_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main_sp.position = Vector3(0.0, height_y, 0.16)
	main_sp.modulate = Color(tint.r, tint.g, tint.b, 0.55)
	holder.add_child(main_sp)

	var motes: Array = []
	for _mi in range(2):
		var m_sp := Sprite3D.new()
		m_sp.texture = _sparkle_tex
		m_sp.centered = true
		m_sp.pixel_size = 0.0080
		m_sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		m_sp.shaded = false
		m_sp.no_depth_test = false
		m_sp.render_priority = 5
		m_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m_sp.position = Vector3(0.0, height_y, 0.14)
		m_sp.modulate = Color(tint.r, tint.g, tint.b, 0.35)
		holder.add_child(m_sp)
		motes.append(m_sp)

	_interactable_sparkles.append({
		"holder": holder,
		"main": main_sp,
		"motes": motes,
		"base_y": height_y,
		"phase": float(_interactable_sparkles.size()) * 1.85,
		"tint": tint,
	})

func _populate_all_interior_interactable_sparkles() -> void:
	# Add the same subtle warm twinkle over EVERY special clickable interior object (beds, desks, bookcases,
	# stoves, gristmills, alchemy stations, chests) — skipping NPCs, doors, stairs, benches, and existing sparkles!
	if player == null:
		return
	var special_kinds := {
		"storage_chest":      [0.84, Color(1.0, 0.90, 0.56)],
		"home_desk":          [1.12, Color(1.0, 0.92, 0.62)],
		"kael_desk":          [1.06, Color(1.0, 0.92, 0.62)],
		"home_bed":           [0.92, Color(0.96, 0.90, 0.72)],
		"parents_bed":        [0.96, Color(0.96, 0.90, 0.72)],
		"kael_bed":           [0.92, Color(0.96, 0.90, 0.72)],
		"orin_bookcase":      [1.36, Color(0.98, 0.88, 0.54)],
		"orin_library_shelf": [1.36, Color(0.98, 0.88, 0.54)],
		"maren_stove":        [1.18, Color(1.0, 0.78, 0.42)],
		"windmill_gristmill": [1.26, Color(1.0, 0.88, 0.52)],
		"alembic_station":    [1.16, Color(0.68, 0.94, 1.0)],
		"starter_pedestal":   [1.22, Color(0.76, 0.96, 1.0)],
	}
	for it in player.interactables:
		var k := str(it.get("kind", ""))
		if not special_kinds.has(k):
			continue
		var pxz: Vector2 = it.get("pos_xz", Vector2.ZERO)
		var already := false
		for ex in _interactable_sparkles:
			var eh: Node3D = ex.get("holder", null)
			if eh != null and is_instance_valid(eh) and Vector2(eh.position.x, eh.position.z).distance_to(pxz) < 0.75:
				already = true
				break
		if already:
			continue
		var spec: Array = special_kinds[k]
		_add_subtle_interactable_sparkle(pxz, float(spec[0]), spec[1])

func _setup_lighting_and_camera() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	# Exact #362F27 dark warm charcoal-brown matching every hand-painted diorama surround seamlessly!
	env.background_color = Color(0.212, 0.184, 0.153)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.96, 0.90, 0.80)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.96
	we.environment = env
	add_child(we)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48.0, 26.0, 0.0)
	light.light_color = Color(1.0, 0.93, 0.80)
	light.light_energy = 0.72
	light.shadow_enabled = false
	add_child(light)

	_camera = Camera3D.new()
	_camera.name = "InteriorCamera"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = INT_ORTHO_SIZE
	_camera.near = 0.2
	_camera.far = 120.0
	add_child(_camera)
	_camera.look_at_from_position(INT_CAM_OFFSET, Vector3.ZERO, Vector3.UP)

	# Full-viewport crisp unshaded hand-painted diorama canvas sitting cleanly behind the 3D floor & characters!
	_backdrop_mesh = MeshInstance3D.new()
	_backdrop_mesh.name = "DioramaBackdrop"
	var qm := QuadMesh.new()
	qm.size = Vector2(INT_ORTHO_SIZE * INT_ASPECT, INT_ORTHO_SIZE)
	_backdrop_mesh.mesh = qm
	_backdrop_mesh.position = Vector3(0.0, 0.0, -70.0)
	_backdrop_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_camera.add_child(_backdrop_mesh)

func _set_backdrop_image(tex_path: String) -> Image:
	var tex := GameState.load_crisp_tex(tex_path)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_backdrop_mesh.material_override = mat
	return tex.get_image() if tex != null else null

# Creates a depth-sorted foreground cutout from the room's own hand-painted diorama (for counters, fountains, archways!)
# Characters walking BEHIND v_bot naturally disappear behind the counter/fountain; walking IN FRONT renders in front!
func _add_foreground_cutout(src_img: Image, u0: float, v0: float, u1: float, v1: float, v_depth_base: float, feather_top_px: int = 8) -> void:
	if src_img == null:
		return
	var iw := src_img.get_width()
	var ih := src_img.get_height()
	var x0 := clampi(int(floor(u0 * float(iw))), 0, iw - 1)
	var y0 := clampi(int(floor(v0 * float(ih))), 0, ih - 1)
	var x1 := clampi(int(ceil(u1 * float(iw))), x0 + 1, iw)
	var y1 := clampi(int(ceil(v1 * float(ih))), y0 + 1, ih)
	var cw := x1 - x0
	var ch := y1 - y0
	if cw < 4 or ch < 4:
		return

	var sub := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	var rgba_src := src_img.duplicate() as Image
	rgba_src.convert(Image.FORMAT_RGBA8)
	sub.blit_rect(rgba_src, Rect2i(x0, y0, cw, ch), Vector2i.ZERO)
	# Subtle feathered top & side edges so there's zero hard rectangular seam against the painted room!
	for py in range(ch):
		var a_y := 1.0
		if feather_top_px > 0 and py < feather_top_px:
			a_y = float(py + 1) / float(feather_top_px + 1)
		for px in range(cw):
			var a_x := 1.0
			if px < 3:
				a_x = float(px + 1) / 4.0
			elif px >= cw - 3:
				a_x = float(cw - px) / 4.0
			var a := a_y * a_x
			if a < 0.99:
				var c := sub.get_pixel(px, py)
				sub.set_pixel(px, py, Color(c.r, c.g, c.b, a))
	var cut_tex := ImageTexture.create_from_image(sub)

	var u_mid := (float(x0) + float(x1)) * 0.5 / float(iw)
	var v_mid := (float(y0) + float(y1)) * 0.5 / float(ih)
	var quad_w := (float(cw) / float(iw)) * (INT_ORTHO_SIZE * INT_ASPECT)
	var quad_h := (float(ch) / float(ih)) * INT_ORTHO_SIZE

	# Compute exact depth along the camera's forward axis matching a floor point at v_depth_base!
	var base_w := _uv_to_world(u_mid, v_depth_base)
	var cam_pos := _camera.global_position
	var cam_right := _camera.global_basis.x
	var cam_up := _camera.global_basis.y
	var cam_fwd := -_camera.global_basis.z
	var depth_along := (base_w - cam_pos).dot(cam_fwd) - 0.10

	var screen_off_x := (u_mid - 0.5) * (INT_ORTHO_SIZE * INT_ASPECT)
	var screen_off_y := (0.5 - v_mid) * INT_ORTHO_SIZE
	var quad_pos := cam_pos + cam_fwd * depth_along + cam_right * screen_off_x + cam_up * screen_off_y

	var mi := MeshInstance3D.new()
	mi.name = "ForegroundCutout"
	var qm := QuadMesh.new()
	qm.size = Vector2(quad_w, quad_h)
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = cut_tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mi)
	mi.global_position = quad_pos
	mi.global_basis = _camera.global_basis

# Creates a depth-sorted HOLLOW-ARCHWAY partition wall cutout from the room's own hand-painted diorama!
# The solid wall, top wooden beam, curved arch lintel, and vertical doorposts render IN FRONT OF characters
# walking behind/through the doorway (v < v_depth_base), while the arched doorway opening itself is punched
# cleanly transparent so you literally walk UNDERNEATH the arch and BETWEEN the doorposts with zero clipping!
func _add_archway_wall_cutout(
	src_img: Image,
	u0: float, v0: float, u1: float, v1: float,
	v_depth_base: float,
	hole_u0: float, hole_u1: float,
	hole_v_peak: float, hole_v_spring: float,
	feather_px: float = 2.0
) -> void:
	if src_img == null:
		return
	var iw := src_img.get_width()
	var ih := src_img.get_height()
	var x0 := clampi(int(floor(u0 * float(iw))), 0, iw - 1)
	var y0 := clampi(int(floor(v0 * float(ih))), 0, ih - 1)
	var x1 := clampi(int(ceil(u1 * float(iw))), x0 + 1, iw)
	var y1 := clampi(int(ceil(v1 * float(ih))), y0 + 1, ih)
	var cw := x1 - x0
	var ch := y1 - y0
	if cw < 4 or ch < 4:
		return

	var sub := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	var rgba_src := src_img.duplicate() as Image
	rgba_src.convert(Image.FORMAT_RGBA8)
	sub.blit_rect(rgba_src, Rect2i(x0, y0, cw, ch), Vector2i.ZERO)

	var h_mid_u := (hole_u0 + hole_u1) * 0.5
	var h_half_u := maxf(0.001, (hole_u1 - hole_u0) * 0.5)
	var arch_rise := maxf(0.001, hole_v_spring - hole_v_peak)
	var feath_u := feather_px / float(iw)
	var feath_v := feather_px / float(ih)

	for py in range(ch):
		var v := (float(y0 + py) + 0.5) / float(ih)
		var a_edge := 1.0
		if py < 3:
			a_edge = minf(a_edge, float(py + 1) / 4.0)
		elif py >= ch - 3:
			a_edge = minf(a_edge, float(ch - py) / 4.0)
		for px in range(cw):
			var u := (float(x0 + px) + 0.5) / float(iw)
			var a := a_edge
			if px < 3:
				a = minf(a, float(px + 1) / 4.0)
			elif px >= cw - 3:
				a = minf(a, float(cw - px) / 4.0)

			# Punch transparent arched doorway opening (smooth anti-aliased along arch curve & doorposts!)
			if u >= hole_u0 - feath_u and u <= hole_u1 + feath_u:
				var nx := clampf((u - h_mid_u) / h_half_u, -1.0, 1.0)
				var arch_v := hole_v_spring - arch_rise * sqrt(maxf(0.0, 1.0 - nx * nx))
				# Signed distance inside the doorway opening (positive = inside open hole)
				var d_side := minf((u - hole_u0) / maxf(feath_u, 0.0001), (hole_u1 - u) / maxf(feath_u, 0.0001))
				var d_top := (v - arch_v) / maxf(feath_v, 0.0001)
				var inside := clampf(minf(d_side, d_top), 0.0, 1.0)
				a *= (1.0 - inside)

			if a < 0.995:
				var c := sub.get_pixel(px, py)
				sub.set_pixel(px, py, Color(c.r, c.g, c.b, a))

	var cut_tex := ImageTexture.create_from_image(sub)
	var u_mid := (float(x0) + float(x1)) * 0.5 / float(iw)
	var v_mid := (float(y0) + float(y1)) * 0.5 / float(ih)
	var quad_w := (float(cw) / float(iw)) * (INT_ORTHO_SIZE * INT_ASPECT)
	var quad_h := (float(ch) / float(ih)) * INT_ORTHO_SIZE

	var base_w := _uv_to_world(u_mid, v_depth_base)
	var cam_pos := _camera.global_position
	var cam_right := _camera.global_basis.x
	var cam_up := _camera.global_basis.y
	var cam_fwd := -_camera.global_basis.z
	var depth_along := (base_w - cam_pos).dot(cam_fwd) - 0.12

	var screen_off_x := (u_mid - 0.5) * (INT_ORTHO_SIZE * INT_ASPECT)
	var screen_off_y := (0.5 - v_mid) * INT_ORTHO_SIZE
	var quad_pos := cam_pos + cam_fwd * depth_along + cam_right * screen_off_x + cam_up * screen_off_y

	var mi := MeshInstance3D.new()
	mi.name = "ArchwayWallCutout"
	var qm := QuadMesh.new()
	qm.size = Vector2(quad_w, quad_h)
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = cut_tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mi)
	mi.global_position = quad_pos
	mi.global_basis = _camera.global_basis

# Elliptical feathered foreground cutout for chair armrests & round tabletops so seated characters
# genuinely tuck BEHIND the near armrest or tabletop edge without rectangular seams or covering boots!
func _add_soft_ellipse_cutout(src_img: Image, u0: float, v0: float, u1: float, v1: float, v_depth_base: float) -> void:
	if src_img == null:
		return
	var iw := src_img.get_width()
	var ih := src_img.get_height()
	var x0 := clampi(int(floor(u0 * float(iw))), 0, iw - 1)
	var y0 := clampi(int(floor(v0 * float(ih))), 0, ih - 1)
	var x1 := clampi(int(ceil(u1 * float(iw))), x0 + 1, iw)
	var y1 := clampi(int(ceil(v1 * float(ih))), y0 + 1, ih)
	var cw := x1 - x0
	var ch := y1 - y0
	if cw < 4 or ch < 4:
		return

	var sub := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	var rgba_src := src_img.duplicate() as Image
	rgba_src.convert(Image.FORMAT_RGBA8)
	sub.blit_rect(rgba_src, Rect2i(x0, y0, cw, ch), Vector2i.ZERO)
	var rx := float(cw) * 0.5
	var ry := float(ch) * 0.5
	for py in range(ch):
		var ny := (float(py) + 0.5 - ry) / maxf(1.0, ry)
		for px in range(cw):
			var nx := (float(px) + 0.5 - rx) / maxf(1.0, rx)
			var r := sqrt(nx * nx + ny * ny)
			var a := clampf(1.0 - smoothstep(0.68, 1.0, r), 0.0, 1.0)
			if a < 0.995:
				var c := sub.get_pixel(px, py)
				sub.set_pixel(px, py, Color(c.r, c.g, c.b, a))

	var cut_tex := ImageTexture.create_from_image(sub)
	var u_mid := (float(x0) + float(x1)) * 0.5 / float(iw)
	var v_mid := (float(y0) + float(y1)) * 0.5 / float(ih)
	var quad_w := (float(cw) / float(iw)) * (INT_ORTHO_SIZE * INT_ASPECT)
	var quad_h := (float(ch) / float(ih)) * INT_ORTHO_SIZE
	var base_w := _uv_to_world(u_mid, v_depth_base)
	var cam_pos := _camera.global_position
	var cam_right := _camera.global_basis.x
	var cam_up := _camera.global_basis.y
	var cam_fwd := -_camera.global_basis.z
	var depth_along := (base_w - cam_pos).dot(cam_fwd) - 0.12
	var quad_pos := cam_pos + cam_fwd * depth_along + cam_right * ((u_mid - 0.5) * (INT_ORTHO_SIZE * INT_ASPECT)) + cam_up * ((0.5 - v_mid) * INT_ORTHO_SIZE)

	var mi := MeshInstance3D.new()
	mi.name = "SoftEllipseCutout"
	var qm := QuadMesh.new()
	qm.size = Vector2(quad_w, quad_h)
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = cut_tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mi)
	mi.global_position = quad_pos
	mi.global_basis = _camera.global_basis

# Pixel-accurate foreground cutout for plush back-angled armchairs (green / burgundy upholstery)
# so when seated, the chair's upholstered backrest & near armrest wrap naturally IN FRONT of your hips & legs!
func _add_armchair_silhouette_cutout(src_img: Image, u0: float, v0: float, u1: float, v1: float, v_depth_base: float, mask_mode: String) -> void:
	if src_img == null:
		return
	var iw := src_img.get_width()
	var ih := src_img.get_height()
	var x0 := clampi(int(floor(u0 * float(iw))), 0, iw - 1)
	var y0 := clampi(int(floor(v0 * float(ih))), 0, ih - 1)
	var x1 := clampi(int(ceil(u1 * float(iw))), x0 + 1, iw)
	var y1 := clampi(int(ceil(v1 * float(ih))), y0 + 1, ih)
	var cw := x1 - x0
	var ch := y1 - y0
	if cw < 4 or ch < 4:
		return

	var sub := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	var rgba_src := src_img.duplicate() as Image
	rgba_src.convert(Image.FORMAT_RGBA8)
	sub.blit_rect(rgba_src, Rect2i(x0, y0, cw, ch), Vector2i.ZERO)
	for py in range(ch):
		for px in range(cw):
			var c := sub.get_pixel(px, py)
			var keep := false
			if mask_mode == "burgundy":
				# Rich burgundy upholstery & dark ink outlines (excludes warm tan wood floorboards & beige rug!)
				keep = (c.r > c.g + 0.10 and c.r > c.b + 0.08 and c.r < 0.72) or (c.r < 0.28 and c.g < 0.22 and c.b < 0.22)
			elif mask_mode == "green":
				# Sage/forest green velvet armchair & dark ink outlines (excludes golden-tan wood floorboards!)
				keep = (c.g > c.r * 0.96 and c.g > c.b + 0.07 and c.r < 0.62) or (c.r < 0.26 and c.g < 0.26 and c.b < 0.22)
			else:
				keep = true
			if not keep:
				sub.set_pixel(px, py, Color(c.r, c.g, c.b, 0.0))

	var cut_tex := ImageTexture.create_from_image(sub)
	var u_mid := (float(x0) + float(x1)) * 0.5 / float(iw)
	var v_mid := (float(y0) + float(y1)) * 0.5 / float(ih)
	var quad_w := (float(cw) / float(iw)) * (INT_ORTHO_SIZE * INT_ASPECT)
	var quad_h := (float(ch) / float(ih)) * INT_ORTHO_SIZE
	var base_w := _uv_to_world(u_mid, v_depth_base)
	var cam_pos := _camera.global_position
	var cam_right := _camera.global_basis.x
	var cam_up := _camera.global_basis.y
	var cam_fwd := -_camera.global_basis.z
	var depth_along := (base_w - cam_pos).dot(cam_fwd) - 0.12
	var quad_pos := cam_pos + cam_fwd * depth_along + cam_right * ((u_mid - 0.5) * (INT_ORTHO_SIZE * INT_ASPECT)) + cam_up * ((0.5 - v_mid) * INT_ORTHO_SIZE)

	var mi := MeshInstance3D.new()
	mi.name = "ArmchairSilhouetteCutout"
	var qm := QuadMesh.new()
	qm.size = Vector2(quad_w, quad_h)
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = cut_tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mi)
	mi.global_position = quad_pos
	mi.global_basis = _camera.global_basis

# Pixel-accurate polygon foreground cutout (traces exact painted chair armrests, rocking rails & desk rims!)
# depth_bias=0.85 cleanly compensates for the hero's -18 deg billboard lean so near armrests & desks ALWAYS sit in front of seated hips/legs!
func _add_polygon_foreground_cutout(src_img: Image, poly_uv: Array, v_depth_base: float, depth_bias: float = 0.85) -> void:
	if src_img == null or poly_uv.size() < 3:
		return
	var iw := src_img.get_width()
	var ih := src_img.get_height()
	var poly_px := PackedVector2Array()
	var min_x := iw
	var min_y := ih
	var max_x := 0
	var max_y := 0
	for pt in poly_uv:
		var uv: Vector2 = pt
		var px := uv.x * float(iw)
		var py := uv.y * float(ih)
		poly_px.append(Vector2(px, py))
		min_x = mini(min_x, int(floor(px)) - 2)
		min_y = mini(min_y, int(floor(py)) - 2)
		max_x = maxi(max_x, int(ceil(px)) + 2)
		max_y = maxi(max_y, int(ceil(py)) + 2)
	var x0 := clampi(min_x, 0, iw - 1)
	var y0 := clampi(min_y, 0, ih - 1)
	var x1 := clampi(max_x, x0 + 1, iw)
	var y1 := clampi(max_y, y0 + 1, ih)
	var cw := x1 - x0
	var ch := y1 - y0
	if cw < 3 or ch < 3:
		return

	var local_poly := PackedVector2Array()
	for p in poly_px:
		local_poly.append(Vector2(p.x - float(x0), p.y - float(y0)))

	var sub := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	var rgba_src := src_img.duplicate() as Image
	rgba_src.convert(Image.FORMAT_RGBA8)
	sub.blit_rect(rgba_src, Rect2i(x0, y0, cw, ch), Vector2i.ZERO)
	for py in range(ch):
		for px in range(cw):
			var p := Vector2(float(px) + 0.5, float(py) + 0.5)
			if not Geometry2D.is_point_in_polygon(p, local_poly):
				var c := sub.get_pixel(px, py)
				sub.set_pixel(px, py, Color(c.r, c.g, c.b, 0.0))

	var cut_tex := ImageTexture.create_from_image(sub)
	var u_mid := (float(x0) + float(x1)) * 0.5 / float(iw)
	var v_mid := (float(y0) + float(y1)) * 0.5 / float(ih)
	var quad_w := (float(cw) / float(iw)) * (INT_ORTHO_SIZE * INT_ASPECT)
	var quad_h := (float(ch) / float(ih)) * INT_ORTHO_SIZE
	var base_w := _uv_to_world(u_mid, v_depth_base)
	var cam_pos := _camera.global_position
	var cam_right := _camera.global_basis.x
	var cam_up := _camera.global_basis.y
	var cam_fwd := -_camera.global_basis.z
	var depth_along := (base_w - cam_pos).dot(cam_fwd) - depth_bias
	var quad_pos := cam_pos + cam_fwd * depth_along + cam_right * ((u_mid - 0.5) * (INT_ORTHO_SIZE * INT_ASPECT)) + cam_up * ((0.5 - v_mid) * INT_ORTHO_SIZE)

	var mi := MeshInstance3D.new()
	mi.name = "PolyForegroundCutout"
	var qm := QuadMesh.new()
	qm.size = Vector2(quad_w, quad_h)
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = cut_tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mi)
	mi.global_position = quad_pos
	mi.global_basis = _camera.global_basis

# Invisible solid collision floor (Layer 1 = click-raycast + walking) & wall boxes (Layer 2 = walking ONLY, never steals rug clicks!)
func _add_invisible_floor() -> void:
	var sb := StaticBody3D.new()
	sb.name = "DioramaFloorCollider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(26.0, 0.4, 24.0)
	cs.shape = bs
	sb.position = Vector3(0.0, -0.2, 0.0)
	sb.add_child(cs)
	_room_root.add_child(sb)

func _add_wall_uv(u0: float, v0: float, u1: float, v1: float) -> void:
	var p0 := _uv_to_world(minf(u0, u1), minf(v0, v1))
	var p1 := _uv_to_world(maxf(u0, u1), maxf(v0, v1))
	var sz_x := maxf(0.25, absf(p1.x - p0.x))
	var sz_z := maxf(0.25, absf(p1.z - p0.z))
	var cx := (p0.x + p1.x) * 0.5
	var cz := (p0.z + p1.z) * 0.5
	_wall_rects_xz.append(Rect2(cx - sz_x * 0.5, cz - sz_z * 0.5, sz_x, sz_z))
	var sb := StaticBody3D.new()
	sb.collision_layer = 2
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(sz_x, 3.2, sz_z)
	cs.shape = bs
	sb.position = Vector3(cx, 1.6, cz)
	sb.add_child(cs)
	_room_root.add_child(sb)

func _add_room_perimeter_uv(u_min: float, v_min: float, u_max: float, v_max: float, door_u0: float = -1.0, door_u1: float = -1.0, door_v_ext: float = 0.08) -> void:
	# Back wall, left wall, right wall
	_add_wall_uv(0.0, 0.0, 1.0, v_min)
	_add_wall_uv(0.0, v_min, u_min, 1.0)
	_add_wall_uv(u_max, v_min, 1.0, 1.0)
	# Front wall (with clean open doorway recess if door_u0..door_u1 specified!)
	if door_u0 >= 0.0 and door_u1 > door_u0:
		_add_wall_uv(u_min, v_max, door_u0, 1.0)
		_add_wall_uv(door_u1, v_max, u_max, 1.0)
		_add_wall_uv(door_u0, minf(0.98, v_max + door_v_ext), door_u1, 1.0)
	else:
		_add_wall_uv(u_min, v_max, u_max, 1.0)

# True Hand-Painted Animated Storybook Fire tucked strictly inside a fireplace, stove, oven, or lantern!
# Uses multi-tongue scrolling FBM flames + GPUParticles3D rising flame wisps + glowing embers + flickering hearth light!
func _add_hearth_fire_uv(u: float, v: float, glow_size: float = 0.95, light_energy: float = 1.6, preset: String = "fireplace") -> void:
	var wpos := _uv_to_world(u, v)
	var cam_pos := _camera.global_position
	var cam_fwd := -_camera.global_basis.z
	var cam_right := _camera.global_basis.x
	var cam_up := _camera.global_basis.y
	# Place right on the firebox plane (clearly in front of backdrop at z=-70, cleanly behind floor characters!)
	var screen_x := (u - 0.5) * (INT_ORTHO_SIZE * INT_ASPECT)
	var screen_y := (0.5 - v) * INT_ORTHO_SIZE
	var fire_pos := cam_pos + cam_fwd * 58.0 + cam_right * screen_x + cam_up * screen_y
	var light_pos := Vector3(wpos.x, 1.25, wpos.z + 1.15)
	var fire := StorybookFireScript.create(preset, glow_size, light_energy, _camera, light_pos)
	_room_root.add_child(fire)
	fire.global_position = fire_pos

func _register_chair_uv(chair_name: String, click_uv: Vector2, seat_uv: Vector2, front_uv: Vector2, face_dir: String, seat_y: float = 0.04, click_r: float = 0.92) -> void:
	if not INTERIOR_CHAIRS_ENABLED:
		return
	var click_xz := _uv_to_xz(click_uv.x, click_uv.y)
	var seat_xz := _uv_to_xz(seat_uv.x, seat_uv.y)
	var front_xz := _uv_to_xz(front_uv.x, front_uv.y)
	# Place Wildkin follower gently beside the chair on the floor/rug if one is bonded!
	var wk_offset := Vector3(0.0, 0.0, 0.0)
	match face_dir:
		"right": wk_offset = Vector3(0.75, 0.0, 0.85)
		"left":  wk_offset = Vector3(-0.75, 0.0, 0.85)
		"up":    wk_offset = Vector3(-0.90, 0.0, 0.55)
		_:       wk_offset = Vector3(0.85, 0.0, 0.55)
	var seat_data := {
		"id": chair_name.to_lower().replace(" ", "_"),
		"seat_label": chair_name,
		"pos_xz": click_xz,
		"front_xz": front_xz,
		"face_dir": face_dir,
		"seat_player": Vector3(seat_xz.x, seat_y, seat_xz.y),
		"seat_wk": Vector3(front_xz.x + wk_offset.x * 0.45, 0.06, front_xz.y + wk_offset.z * 0.35),
	}
	player.interactables.append({
		"kind": "bench",
		"label": "Sit in %s" % chair_name,
		"pos_xz": click_xz,
		"walk_xz": front_xz,
		"ring_xz": click_xz,
		"click_radius": click_r,
		"bench_data": seat_data,
	})

func _add_fountain_shimmer_uv(u: float, v: float) -> void:
	var wpos := _uv_to_world(u, v)
	for ri in range(2):
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.22; tm.outer_radius = 0.26; tm.rings = 24; tm.ring_segments = 6
		ring.mesh = tm
		ring.scale = Vector3(1.0, 0.15, 1.0)
		ring.position = Vector3(wpos.x, 0.55, wpos.z)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.86, 0.99, 1.0, 0.50)
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = rmat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.set_meta("phase", float(ri) * 0.5)
		_room_root.add_child(ring)
		_fountain_rings.append(ring)

	var glow := OmniLight3D.new()
	glow.position = Vector3(wpos.x, 1.4, wpos.z)
	glow.light_color = Color(0.54, 0.94, 0.98)
	glow.light_energy = 1.1
	glow.omni_range = 6.5
	_room_root.add_child(glow)

func _place_npc_uv(npc_key: String, sprite_path: String, u: float, v: float, height: float = 2.10, flip_h := false) -> Node3D:
	var scaled_h := height * _room_char_scale
	var holder := Node3D.new()
	holder.position = _uv_to_world(u, v)
	_room_root.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	var tex := GameState.load_crisp_tex(sprite_path)
	if tex != null:
		sp.texture = tex
		sp.pixel_size = scaled_h / maxf(1.0, float(tex.get_height()))
		sp.centered = false
		sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.position = Vector3(0.0, -0.02, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.45
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.96, 0.90, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cmat := ShaderMaterial.new()
	cmat.shader = CrispCharShader
	cmat.set_shader_parameter("sprite_tex", tex)
	cmat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.90))
	sp.material_override = cmat
	holder.add_child(sp)

	var ao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.28, 0.72)
	ao.mesh = pm
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ao.material_override = smat
	ao.position = Vector3(0.0, 0.02, 0.0)
	ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ao)

	holder.set_meta("scaled_h", scaled_h)
	holder.set_meta("dir_tex_down", tex)
	var base_p := sprite_path.get_basename()
	var ext_p := "." + sprite_path.get_extension()
	var right_p := base_p + "-right" + ext_p
	var up_p := base_p + "-up" + ext_p
	if ResourceLoader.exists(right_p) or FileAccess.file_exists(right_p):
		holder.set_meta("dir_tex_right", GameState.load_crisp_tex(right_p))
	if ResourceLoader.exists(up_p) or FileAccess.file_exists(up_p):
		holder.set_meta("dir_tex_up", GameState.load_crisp_tex(up_p))
	# Auto-load matched 4-dir & 8-dir walk/turn sheets for EVERY indoor NPC so anyone turns naturally to face you!
	var fname := sprite_path.get_file().get_basename()
	if fname.begins_with("npc-"):
		var stem := fname.substr(4)
		var dir_p := sprite_path.get_base_dir()
		var wp := "%s/walk-%s.png" % [dir_p, stem]
		var dp := "%s/walk_diag-%s.png" % [dir_p, stem]
		if ResourceLoader.exists(wp) or FileAccess.file_exists(wp):
			var wtx := GameState.load_crisp_tex(wp)
			if wtx != null:
				holder.set_meta("walk_tex", wtx)
		if ResourceLoader.exists(dp) or FileAccess.file_exists(dp):
			var dtx := GameState.load_crisp_tex(dp)
			if dtx != null:
				holder.set_meta("walk_diag_tex", dtx)
	_interior_npcs[npc_key] = holder
	return holder

func _place_animal_uv(sprite_path: String, u: float, v: float, height: float, flip_h := false, alt_sprite_path: String = "", animal_kind: String = "stall") -> void:
	var scaled_h := height * INTERIOR_ANIMAL_SCALE
	var holder := Node3D.new()
	holder.position = _uv_to_world(u, v)
	_room_root.add_child(holder)

	var sp := Sprite3D.new()
	var tex := GameState.load_crisp_tex(sprite_path)
	if tex != null:
		sp.texture = tex
		sp.pixel_size = scaled_h / maxf(1.0, float(tex.get_height()))
		sp.centered = false
		sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.position = Vector3(0.0, -0.02, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.45
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	# Warm cozy barn lighting tint so stall animals blend seamlessly into the sunlit straw instead of looking cut-out!
	sp.modulate = Color(0.94, 0.88, 0.78, 1.0)
	holder.add_child(sp)

	var ao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(clampf(scaled_h * 0.92, 0.72, 2.05), clampf(scaled_h * 0.44, 0.38, 1.02))
	ao.mesh = pm
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	smat.albedo_color = Color(0.28, 0.19, 0.10, 0.76)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ao.material_override = smat
	ao.position = Vector3(0.0, 0.02, 0.04)
	holder.add_child(ao)

	var alt_tex: Texture2D = GameState.load_crisp_tex(alt_sprite_path) if not alt_sprite_path.is_empty() else null
	_interior_animals.append({
		"holder": holder,
		"sprite": sp,
		"base_tex": tex,
		"alt_tex": alt_tex,
		"scaled_h": scaled_h,
		"base_pos": holder.position,
		"kind": animal_kind,
		"phase": float(_interior_animals.size()) * 2.15,
	})

func _register_exit_uv(u: float, v: float, walk_u: float, walk_v: float) -> void:
	var pos_xz := _uv_to_xz(u, v)
	var exit_lbl := "Step Outside to Willowmist Riverway" if _int_id == "garrick_cabin" else ("Step Outside to Amberleaf Foothills" if _int_id == "alchemist_cabin" else "Step Outside to Sunmeadow Village")
	player.interactables.append({
		"kind": "exit_door",
		"label": exit_lbl,
		"pos_xz": pos_xz,
		"walk_xz": _uv_to_xz(walk_u, walk_v),
		"ring_xz": pos_xz,
		"click_radius": 2.6,
	})

func _register_stairs_uv(u: float, v: float, walk_u: float, walk_v: float, going_up: bool) -> void:
	var pos_xz := _uv_to_xz(u, v)
	player.interactables.append({
		"kind": "stairs_up" if going_up else "stairs_down",
		"label": "Climb Upstairs (2nd Floor)" if going_up else "Walk Downstairs (1st Floor)",
		"pos_xz": pos_xz,
		"walk_xz": _uv_to_xz(walk_u, walk_v),
		"ring_xz": pos_xz,
		"click_radius": 2.2,
	})

# ==============================================================================
# LOAD BESPOKE HAND-PAINTED DIORAMA ROOM BY BUILDING & FLOOR
# ==============================================================================
func _load_floor(floor_num: int, custom_spawn_uv: Vector2) -> void:
	_floor_idx = floor_num
	if _room_root != null:
		_room_root.queue_free()
	_room_root = Node3D.new()
	_room_root.name = "DioramaFloor_%d" % floor_num
	add_child(_room_root)

	_pedestal_nodes.clear()
	_hearth_effects.clear()
	_fountain_rings.clear()
	_home_desk_ring = null
	_interactable_sparkles.clear()
	_interior_npcs.clear()
	_living_interior_npcs.clear()
	_talking_interior_npc_key = ""
	_interior_animals.clear()
	_npc_flash_timers.clear()
	_wall_rects_xz.clear()
	player.interactables.clear()

	_add_invisible_floor()

	# Scale characters to true 1:1 architectural proportions per room diorama zoom!
	var is_multi_room := (floor_num == 1 and _int_id in ["sunmeadow_home", "fern_cottage"])
	var is_single_cottage := (floor_num == 1 and _int_id in ["rowan_cottage", "orin_cottage", "kael_home", "pip_cottage"])
	_room_char_scale = 1.04 if is_multi_room else (1.32 if is_single_cottage else INTERIOR_NPC_SCALE)
	player.set_interior_visual_scale(_room_char_scale, 0.98 if is_multi_room else (1.22 if is_single_cottage else 1.36))

	var default_spawn_uv := Vector2(0.50, 0.74)
	if floor_num == 1:
		default_spawn_uv = _build_ground_floor_diorama(_int_id)
	else:
		default_spawn_uv = _build_second_floor_diorama(_int_id)
	_populate_all_interior_interactable_sparkles()

	# Build fast obstacle-aware 2D A* pathfinder for this floor so click-to-walk & click-to-talk
	# glide smoothly around fountains, beds, tables, counters & interior partition walls!
	_int_pathfinder = InteriorPathfinderScript.new()
	_int_pathfinder.build_from_wall_rects(_wall_rects_xz, 0.34)
	player.pathfinder = _int_pathfinder

	var sp_uv := custom_spawn_uv if custom_spawn_uv.x >= 0.0 else default_spawn_uv
	var sp_w := _uv_to_world(sp_uv.x, sp_uv.y)
	player.global_position = Vector3(sp_w.x, 0.08, sp_w.z)
	player.velocity = Vector3.ZERO
	player.face_toward_xz(Vector2(sp_w.x, sp_w.z - 2.0))
	player.snap_follower_beside(Vector3(0.82, 0.0, 0.08))
	player._snap_camera_immediate()

	var title := _get_interior_title(_int_id)
	if floor_num == 2:
		title += " — 2nd Floor"
	hud.set_location_name(title)

func _build_ground_floor_diorama(int_id: String) -> Vector2:
	match int_id:
		"wayfarer_lab":
			var img := _set_backdrop_image("res://assets/interiors/int-guildhall-1f.jpg")
			_add_room_perimeter_uv(0.16, 0.41, 0.89, 0.79, 0.44, 0.56, 0.12)
			_add_wall_uv(0.06, 0.32, 0.28, 0.80) # Carved oak left staircase
			_add_wall_uv(0.77, 0.52, 0.90, 0.74) # Right scholar lore desk
			_add_archway_wall_cutout(img, 0.41, 0.69, 0.59, 0.95, 0.92, 0.448, 0.552, 0.735, 0.790) # Carved stone front entrance archway!
			_add_hearth_fire_uv(0.50, 0.352, 1.24, 0.82, "fireplace")
			_add_hearth_fire_uv(0.436, 0.255, 0.72, 0.35, "lantern")
			_add_hearth_fire_uv(0.564, 0.255, 0.72, 0.35, "lantern")
			_register_chair_uv("Guild Scribe's Chair", Vector2(0.796, 0.620), Vector2(0.794, 0.696), Vector2(0.745, 0.640), "right", 0.04, 0.95)

			_register_exit_uv(0.50, 0.85, 0.50, 0.79)
			_register_stairs_uv(0.22, 0.62, 0.33, 0.72, true)

			var aldric_uv := Vector2(0.38, 0.49)
			var aldric_holder := _place_npc_uv("aldric", "res://assets/sprites/npc_hd2d/npc-guildmaster-aldric.png", aldric_uv.x, aldric_uv.y, 2.15)
			_attach_interior_role_tag(aldric_holder, "Guildmaster Aldric", "Bond Crystals", 2.15 * _room_char_scale + 0.36)
			_setup_aldric_head_marker(aldric_holder, 2.15 * _room_char_scale)
			player.interactables.append({
				"kind": "aldric", "is_npc": true, "npc_key": "aldric",
				"label": "Speak with Guildmaster Aldric",
				"pos_xz": _uv_to_xz(aldric_uv.x, aldric_uv.y),
				"walk_xz": _uv_to_xz(0.42, 0.54),
				"ring_xz": _uv_to_xz(aldric_uv.x, aldric_uv.y),
				"click_radius": 1.6,
			})
			# Childhood friend Kael stays beside you in the Guildhall after Vex's ambush until you bond with your partner, then heads outside to train!
			if not GameState.starter_chosen:
				var kael_uv := Vector2(0.69, 0.67)
				_place_npc_uv("kael", "res://assets/sprites/npc_hd2d/npc-rival-kael.png", kael_uv.x, kael_uv.y, 2.08)
				player.interactables.append({
					"kind": "rival_kael", "is_npc": true, "npc_key": "kael",
					"label": "Talk with Kael",
					"pos_xz": _uv_to_xz(kael_uv.x, kael_uv.y),
					"walk_xz": _uv_to_xz(0.61, 0.67),
					"ring_xz": _uv_to_xz(kael_uv.x, kael_uv.y),
					"click_radius": 1.65,
				})
			_build_starter_pedestals_uv()
			return Vector2(0.50, 0.74)

		"sanctuary_lodge":
			var img := _set_backdrop_image("res://assets/interiors/int-sanctuary-1f.jpg")
			_add_room_perimeter_uv(0.17, 0.40, 0.89, 0.78, 0.44, 0.56, 0.11)
			_add_wall_uv(0.06, 0.30, 0.27, 0.80) # Left oak staircase
			_add_wall_uv(0.43, 0.465, 0.57, 0.60) # Central octagonal healing fountain
			_add_wall_uv(0.69, 0.41, 0.85, 0.55) # Back recovery bed
			_add_wall_uv(0.72, 0.56, 0.89, 0.72) # Front recovery bed
			# Depth-sorted front half of the carved stone healing basin + entrance stone arch!
			_add_foreground_cutout(img, 0.41, 0.51, 0.59, 0.64, 0.61, 8)
			_add_archway_wall_cutout(img, 0.41, 0.69, 0.59, 0.95, 0.91, 0.448, 0.552, 0.735, 0.790)
			_add_fountain_shimmer_uv(0.50, 0.50)

			_register_exit_uv(0.50, 0.84, 0.50, 0.78)
			_register_stairs_uv(0.21, 0.60, 0.33, 0.71, true)

			var mira_uv := Vector2(0.37, 0.51)
			_place_npc_uv("mira", "res://assets/sprites/npc_hd2d/npc-healer-mira.png", mira_uv.x, mira_uv.y, 2.08)
			player.interactables.append({
				"kind": "healer", "is_npc": true, "fixed_walk": true, "npc_key": "mira",
				"label": "Speak with Healer Mira" if GameState.party.is_empty() else "Speak with Healer Mira (Free Full Heal)",
				"pos_xz": _uv_to_xz(mira_uv.x, mira_uv.y),
				"walk_xz": _uv_to_xz(0.37, 0.60),
				"ring_xz": _uv_to_xz(mira_uv.x, mira_uv.y),
				"click_radius": 1.8,
			})
			return Vector2(0.50, 0.73)

		"talia_cottage":
			var img := _set_backdrop_image("res://assets/interiors/int-bakery-1f.jpg")
			_add_room_perimeter_uv(0.18, 0.49, 0.83, 0.82, 0.44, 0.56, 0.06)
			_add_wall_uv(0.21, 0.38, 0.40, 0.58) # Back-left brick bread oven
			_add_wall_uv(0.22, 0.59, 0.41, 0.76) # Left café tea table & chairs
			_add_wall_uv(0.48, 0.50, 0.82, 0.67) # Long oak pastry display counter
			# Depth-sorted pastry counter cutout (top edge right at counter rim v=0.505) so Talia stands waist-up behind the counter!
			_add_foreground_cutout(img, 0.48, 0.505, 0.82, 0.68, 0.665, 6)
			_add_hearth_fire_uv(0.318, 0.398, 1.16, 1.75, "oven")
			# Exact polygon cutout of the Round Café Tabletop so seated knees tuck cleanly UNDER the table!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.268, 0.634), Vector2(0.282, 0.604), Vector2(0.316, 0.592),
				Vector2(0.350, 0.604), Vector2(0.364, 0.636), Vector2(0.352, 0.668),
				Vector2(0.316, 0.682), Vector2(0.280, 0.668),
			], 0.752, 0.95)
			_register_chair_uv("Left Café Chair", Vector2(0.256, 0.668), Vector2(0.266, 0.736), Vector2(0.280, 0.768), "right", 0.04, 0.95)
			_register_chair_uv("Right Café Chair", Vector2(0.376, 0.680), Vector2(0.372, 0.748), Vector2(0.428, 0.725), "left", 0.04, 0.95)

			_register_exit_uv(0.50, 0.83, 0.50, 0.78)

			var talia_uv := Vector2(0.65, 0.625)
			var talia_h := _place_npc_uv("talia", "res://assets/sprites/npc_hd2d/npc-baker-talia.png", talia_uv.x, talia_uv.y, 2.12)
			_attach_interior_role_tag(talia_h, "Baker Talia", "Hearth Bakery", 2.12 * _room_char_scale + 0.36)
			var talia_inter := {
				"kind": "shop", "is_npc": true, "fixed_walk": true, "npc_key": "talia",
				"label": "Buy Fresh Pastries from Baker Talia",
				"pos_xz": _uv_to_xz(talia_uv.x, talia_uv.y),
				"walk_xz": _uv_to_xz(0.64, 0.73),
				"ring_xz": _uv_to_xz(0.64, 0.66),
				"click_radius": 2.2,
				"shop_title": "Talia's Hearth Bakery",
				"stock": ["sunberry_tart", "cooked_sunapple_pie", "cooked_sunberry_jam"],
			}
			player.interactables.append(talia_inter)
			_register_living_interior_npc("talia", "res://assets/sprites/npc_hd2d/walk-baker-talia.png", [
				{"uv": Vector2(0.650, 0.625), "face": "down", "wait_min": 3.4, "wait_max": 5.8},
				{"uv": Vector2(0.555, 0.625), "face": "down", "wait_min": 3.2, "wait_max": 5.4},
				{"uv": Vector2(0.745, 0.625), "face": "down", "wait_min": 3.4, "wait_max": 5.6},
			], talia_inter, 1.32, true, 2.2)
			return Vector2(0.50, 0.76)

		"outfitter_shop":
			var img := _set_backdrop_image("res://assets/interiors/int-outfitter-1f.jpg")
			_add_room_perimeter_uv(0.20, 0.44, 0.80, 0.81, 0.44, 0.56, 0.07)
			_add_wall_uv(0.14, 0.36, 0.29, 0.74) # Left corner stone hearth, barrels & satchel shelf
			_add_wall_uv(0.38, 0.47, 0.62, 0.60) # Central carved merchant counter
			_add_wall_uv(0.73, 0.38, 0.86, 0.75) # Right cloaks & boots shelving
			# Depth-sorted central merchant counter so Corin stands cleanly BEHIND the ledger & scales!
			_add_foreground_cutout(img, 0.37, 0.44, 0.63, 0.61, 0.598, 6)
			_add_hearth_fire_uv(0.274, 0.432, 0.88, 1.55, "fireplace")
			_add_hearth_fire_uv(0.591, 0.452, 0.78, 0.35, "lantern")

			_register_exit_uv(0.50, 0.83, 0.50, 0.77)

			var corin_uv := Vector2(0.50, 0.562)
			var corin_h := _place_npc_uv("corin", "res://assets/sprites/npc_hd2d/npc-merchant-corin.png", corin_uv.x, corin_uv.y, 2.12)
			_attach_interior_role_tag(corin_h, "Merchant Corin", "Rods, Bait & Fish", 2.12 * _room_char_scale + 0.36)
			player.interactables.append({
				"kind": "shop", "is_npc": true, "fixed_walk": true, "npc_key": "corin",
				"label": "Trade at Hook & Line Tackle (Corin)",
				"pos_xz": _uv_to_xz(corin_uv.x, corin_uv.y),
				"walk_xz": _uv_to_xz(0.50, 0.67),
				"ring_xz": _uv_to_xz(0.50, 0.59),
				"click_radius": 2.2,
				"shop_title": "Hook & Line Tackle",
				"stock": [
					"bread_crumb", "river_worm", "cricket_hopper", "honey_grub", "minnow_jig",
					"shimmer_lure", "deep_stinkbait", "solara_spoon", "aether_bait",
					"bamboo_rod", "ashwood_rod", "willow_rod", "cedar_rod", "riverbone_rod",
					"coppertip_rod", "silverstream_rod", "ironwood_rod", "amberfin_rod", "brassweave_rod",
					"coralspine_rod", "tidecaller_rod", "mythril_rod", "stormglass_rod", "sunforged_rod",
					"grandmaster_rod", "leviathan_rod", "celestial_rod", "solara_apex_rod",
				],
			})
			return Vector2(0.50, 0.75)

		"sunmeadow_home":
			var img := _set_backdrop_image("res://assets/interiors/int-home-1f.jpg")
			# Multi-room partitioned cottage: Living Room (left), Kitchen/Dining (top-right), Bedroom (bottom-right) + Oak Stairs!
			_add_wall_uv(0.0, 0.0, 0.50, 0.41)  # Living room back wall (leaves wide 2.0m open passage into Kitchen at v=0.41..0.51!)
			_add_wall_uv(0.50, 0.0, 1.0, 0.35)  # Kitchen back wall
			_add_wall_uv(0.0, 0.0, 0.17, 1.0)   # Far-left outer wall
			_add_wall_uv(0.82, 0.0, 1.0, 1.0)   # Far-right outer wall
			# Living room front stone wall (leaving doorway mat open at u=0.28..0.37!)
			_add_wall_uv(0.16, 0.69, 0.28, 1.0)
			_add_wall_uv(0.37, 0.69, 0.50, 1.0)
			_add_wall_uv(0.27, 0.74, 0.38, 1.0)
			# Bedroom front stone wall
			_add_wall_uv(0.49, 0.86, 1.0, 1.0)
			# Interior living-to-bedroom divider wall (wide open passage between living & kitchen at v=0.41..0.52!)
			_add_wall_uv(0.485, 0.52, 0.515, 0.88)
			# Interior kitchen-to-bedroom partition wall (wide open arched doorway at u=0.614..0.690 & wide hallway at v=0.456..0.522!)
			_add_wall_uv(0.50, 0.522, 0.614, 0.688)
			_add_wall_uv(0.690, 0.522, 0.768, 0.718) # Includes bedroom oak wardrobe
			# Furniture colliders (every hearth, bookshelf, window box, barrel, table & chair blocked so nobody walks on objects!)
			_add_wall_uv(0.215, 0.41, 0.290, 0.468)  # Living room bookshelf
			_add_wall_uv(0.170, 0.472, 0.244, 0.528) # Wooden crate/box tucked under the west window!
			_add_wall_uv(0.285, 0.39, 0.402, 0.468)  # Living room raised stone fireplace hearth slab
			_add_wall_uv(0.398, 0.40, 0.492, 0.462)  # Fireplace tools, stacked firewood & corner barrel
			_add_wall_uv(0.418, 0.615, 0.495, 0.695) # Front-right oak barrels by living divider
			_add_wall_uv(0.26, 0.50, 0.37, 0.59)     # Living coffee table
			_add_wall_uv(0.22, 0.56, 0.29, 0.65)     # Living green armchair
			_add_wall_uv(0.500, 0.35, 0.548, 0.472)  # Kitchen sink counter & wooden floor bucket
			_add_wall_uv(0.618, 0.378, 0.722, 0.458) # Kitchen dining table (leaves 1.1m-wide open corridor above bedroom arch!)
			_add_wall_uv(0.51, 0.62, 0.61, 0.85)     # Downstairs patchwork bed & nightstand
			_add_wall_uv(0.738, 0.34, 0.89, 0.755)   # Ascending right oak staircase & upper railing (foot of stairs in bedroom WIDE OPEN!)
			# True hollow-arch partition wall cutout at floor base v=0.690 so hero walks UNDER the wooden arch & between doorposts!
			_add_archway_wall_cutout(img, 0.495, 0.490, 0.760, 0.692, 0.690, 0.625, 0.680, 0.534, 0.584)
			_add_hearth_fire_uv(0.343, 0.402, 1.04, 1.60, "fireplace") # Living room hearth
			_add_hearth_fire_uv(0.710, 0.320, 0.86, 0.95, "stove") # Kitchen stove hearth
			_add_hearth_fire_uv(0.600, 0.642, 0.70, 0.30, "lantern") # Bedside lantern
			# Exact polygon cutout of the green velvet armchair's near backrest wing & rolled armrest!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.224, 0.556), Vector2(0.252, 0.576), Vector2(0.268, 0.580),
				Vector2(0.270, 0.608), Vector2(0.292, 0.586), Vector2(0.300, 0.596),
				Vector2(0.298, 0.638), Vector2(0.268, 0.660), Vector2(0.236, 0.638),
			], 0.676, 0.95)
			# Kitchen Tabletop left-side cutout (tucks Kitchen Side Chair knees UNDER table without covering front Kitchen Dining Chair!)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.629, 0.365), Vector2(0.656, 0.365), Vector2(0.656, 0.425),
				Vector2(0.638, 0.425), Vector2(0.636, 0.414),
			], 0.468, 0.95)
			# Front Kitchen Dining Chair wooden backrest & rear legs cutout (sits IN FRONT of hero seated on front chair!)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.658, 0.404), Vector2(0.684, 0.404), Vector2(0.680, 0.486), Vector2(0.656, 0.486),
			], 0.488, 0.95)
			_register_chair_uv("Cozy Green Armchair", Vector2(0.262, 0.606), Vector2(0.264, 0.662), Vector2(0.316, 0.625), "up_right", 0.02, 0.95)
			_register_chair_uv("Kitchen Side Chair", Vector2(0.618, 0.415), Vector2(0.628, 0.464), Vector2(0.585, 0.445), "right", 0.02, 0.80)
			_register_chair_uv("Kitchen Dining Chair", Vector2(0.670, 0.445), Vector2(0.671, 0.478), Vector2(0.668, 0.515), "up", 0.02, 0.80)

			_register_exit_uv(0.325, 0.68, 0.325, 0.65)
			_register_stairs_uv(0.81, 0.77, 0.755, 0.805, true)
			# Adopted Mom Clara & Adopted Dad Harlan (gentle natural living-room & kitchen strolls strictly on wide-open floorboards!)
			var clara_uv := Vector2(0.568, 0.428)
			var clara_h := _place_npc_uv("clara", "res://assets/sprites/npc_hd2d/npc-mom-clara.png", clara_uv.x, clara_uv.y, 2.04)
			if not bool(GameState.flags.get("home_desk_claimed", false)) and clara_h != null:
				var qtex_c := GameState.get_quest_marker_texture("gold_exclaim")
				if qtex_c != null:
					var mk_c := Sprite3D.new()
					mk_c.name = "ClaraLetterMarker"
					mk_c.texture = qtex_c
					mk_c.centered = true
					mk_c.pixel_size = 0.0096
					mk_c.billboard = BaseMaterial3D.BILLBOARD_ENABLED
					mk_c.shaded = false
					mk_c.no_depth_test = false
					mk_c.render_priority = 6
					mk_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					_home_desk_marker_base_y = 2.04 * _room_char_scale + 0.46
					mk_c.position = Vector3(0.0, _home_desk_marker_base_y, 0.12)
					clara_h.add_child(mk_c)
					_home_desk_ring = mk_c
			var clara_inter := {
				"kind": "mom_clara", "is_npc": true, "npc_key": "clara",
				"label": "Talk with Mom (Clara)",
				"pos_xz": _uv_to_xz(clara_uv.x, clara_uv.y),
				"walk_xz": _uv_to_xz(0.568, 0.485),
				"ring_xz": _uv_to_xz(clara_uv.x, clara_uv.y),
				"click_radius": 1.65,
			}
			player.interactables.append(clara_inter)
			_register_living_interior_npc("clara", "res://assets/sprites/npc_hd2d/walk-mom-clara.png", [
				{"uv": Vector2(0.568, 0.428), "face": "left",  "alt_face": "up",    "wait_min": 4.2, "wait_max": 7.0}, # By kitchen sink & braided rug
				{"uv": Vector2(0.588, 0.392), "face": "up",    "alt_face": "right", "wait_min": 4.5, "wait_max": 7.2}, # Tending breadboard counter & glancing toward stove
				{"uv": Vector2(0.578, 0.468), "face": "right", "alt_face": "down",  "wait_min": 3.8, "wait_max": 6.4}, # Open floor beside dining table
				{"uv": Vector2(0.512, 0.480), "face": "left",  "alt_face": "down",  "wait_min": 3.6, "wait_max": 6.0}, # Glancing into living room toward Harlan
			], clara_inter, 1.24, false, 2.2)

			var harlan_uv := Vector2(0.412, 0.496)
			_place_npc_uv("harlan", "res://assets/sprites/npc_hd2d/npc-dad-harlan.png", harlan_uv.x, harlan_uv.y, 2.08)
			var harlan_inter := {
				"kind": "dad_harlan", "is_npc": true, "npc_key": "harlan",
				"label": "Talk with Dad (Harlan)",
				"pos_xz": _uv_to_xz(harlan_uv.x, harlan_uv.y),
				"walk_xz": _uv_to_xz(0.412, 0.560),
				"ring_xz": _uv_to_xz(harlan_uv.x, harlan_uv.y),
				"click_radius": 1.65,
			}
			player.interactables.append(harlan_inter)
			_register_living_interior_npc("harlan", "res://assets/sprites/npc_hd2d/walk-dad-harlan.png", [
				{"uv": Vector2(0.412, 0.496), "face": "left",  "alt_face": "up",    "wait_min": 4.4, "wait_max": 7.2}, # Open floorboards beside the warm fireplace
				{"uv": Vector2(0.456, 0.494), "face": "right", "alt_face": "down",  "wait_min": 3.8, "wait_max": 6.2}, # Chatting across the kitchen doorway
				{"uv": Vector2(0.415, 0.556), "face": "left",  "alt_face": "down",  "wait_min": 4.0, "wait_max": 6.6}, # Relaxing by the living room rug
				{"uv": Vector2(0.392, 0.600), "face": "down",  "alt_face": "left",  "wait_min": 3.6, "wait_max": 6.0}, # Looking toward the front door & armchair
			], harlan_inter, 1.22, false, 3.0)
			player.interactables.append({
				"kind": "parents_bed",
				"label": "Clara & Harlan's Bed",
				"pos_xz": _uv_to_xz(0.55, 0.73),
				"walk_xz": _uv_to_xz(0.64, 0.74),
				"ring_xz": _uv_to_xz(0.55, 0.73),
				"click_radius": 1.5,
			})
			return Vector2(0.39, 0.64)

		"sunmeadow_barn":
			var img := _set_backdrop_image("res://assets/interiors/int-barn-1f.jpg")
			_add_room_perimeter_uv(0.38, 0.41, 0.62, 0.85, 0.42, 0.58, 0.06)
			# Depth-sorted open red double barn doors (beam + left/right door leaves ONLY — doorway center stays 100% open!) + stall walls/posts!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.404, 0.634), Vector2(0.596, 0.634),
				Vector2(0.596, 0.678), Vector2(0.404, 0.678),
			], 0.88, 0.95)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.428, 0.675), Vector2(0.360, 0.728),
				Vector2(0.352, 0.910), Vector2(0.432, 0.880),
			], 0.88, 0.95)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.572, 0.675), Vector2(0.640, 0.728),
				Vector2(0.648, 0.910), Vector2(0.568, 0.880),
			], 0.88, 0.95)
			_add_foreground_cutout(img, 0.12, 0.675, 0.365, 0.89, 0.78, 6)
			_add_foreground_cutout(img, 0.635, 0.675, 0.88, 0.89, 0.78, 6)
			_add_foreground_cutout(img, 0.312, 0.505, 0.365, 0.725, 0.78, 4) # Front-left stall inner timber post
			_add_foreground_cutout(img, 0.635, 0.505, 0.688, 0.725, 0.78, 4) # Front-right stall inner timber post
			_add_foreground_cutout(img, 0.155, 0.488, 0.368, 0.562, 0.565, 4) # Middle-left stall front wooden partition & beam
			_add_foreground_cutout(img, 0.632, 0.488, 0.845, 0.562, 0.565, 4) # Middle-right stall front wooden partition & beam

			_register_exit_uv(0.50, 0.84, 0.50, 0.75)
			# Naturally proportioned dairy cows resting & grazing on golden straw inside ALL FOUR barn stalls!
			_place_animal_uv("res://assets/sprites/prop-cow-stand-25d.png", 0.258, 0.686, 1.32, false, "res://assets/sprites/prop-cow-graze-25d.png", "cow")
			_place_animal_uv("res://assets/sprites/prop-cow-stand-25d.png", 0.742, 0.686, 1.32, true, "res://assets/sprites/prop-cow-graze-25d.png", "cow")
			_place_animal_uv("res://assets/sprites/prop-cow-stand-25d.png", 0.286, 0.522, 1.12, false, "res://assets/sprites/prop-cow-graze-25d.png", "cow")
			_place_animal_uv("res://assets/sprites/prop-cow-stand-25d.png", 0.714, 0.522, 1.12, true, "res://assets/sprites/prop-cow-graze-25d.png", "cow")

			var martha_uv := Vector2(0.50, 0.51)
			var martha_h := _place_npc_uv("martha", "res://assets/sprites/npc_hd2d/npc-barn-martha.png", martha_uv.x, martha_uv.y, 2.08)
			_attach_interior_role_tag(martha_h, "Barn Keeper Martha", "Dairy & Eggs", 2.08 * _room_char_scale + 0.36)
			var martha_inter := {
				"kind": "barn_martha", "is_npc": true, "npc_key": "martha",
				"label": "Talk & Trade with Barn Keeper Martha (Dairy & Eggs)",
				"pos_xz": _uv_to_xz(martha_uv.x, martha_uv.y),
				"walk_xz": _uv_to_xz(0.50, 0.61),
				"ring_xz": _uv_to_xz(martha_uv.x, martha_uv.y),
				"click_radius": 1.65,
			}
			player.interactables.append(martha_inter)
			_register_living_interior_npc("martha", "res://assets/sprites/npc_hd2d/walk-barn-martha.png", [
				{"uv": Vector2(0.455, 0.495), "face": "left",  "wait_min": 3.4, "wait_max": 5.8}, # Checking Daisy's stall
				{"uv": Vector2(0.545, 0.515), "face": "right", "wait_min": 3.4, "wait_max": 5.8}, # Checking Clover's stall
				{"uv": Vector2(0.455, 0.615), "face": "left",  "wait_min": 3.2, "wait_max": 5.4}, # Checking Buttercup's stall
				{"uv": Vector2(0.545, 0.625), "face": "right", "wait_min": 3.2, "wait_max": 5.4}, # Checking Maple's stall
				{"uv": Vector2(0.500, 0.455), "face": "up",    "wait_min": 3.0, "wait_max": 5.0}, # Inspecting milk barrels
			], martha_inter, 1.38, false, 1.9)
			return Vector2(0.50, 0.66)

		"rowan_cottage":
			var img := _set_backdrop_image("res://assets/interiors/int-cottage-craft-1f.jpg")
			_add_room_perimeter_uv(0.16, 0.485, 0.86, 0.705, 0.44, 0.56, 0.08)
			_add_wall_uv(0.19, 0.42, 0.365, 0.565)  # Back-left forest-green bed & nightstand
			_add_wall_uv(0.13, 0.56, 0.295, 0.705)  # Left bookshelf & armchair
			_add_wall_uv(0.585, 0.42, 0.722, 0.540) # Kitchen counter, sink & cast-iron woodstove (zero standing on stove!)
			_add_wall_uv(0.588, 0.618, 0.716, 0.705) # Right-front craftsman desk (wide clear corridor to bottom of stairs!)
			_add_wall_uv(0.762, 0.30, 0.87, 0.575)  # Far-right oak staircase upper steps (foot of stairs wide open!)
			# Exact polygon cutout of Rowan's Craftsman Desk (top edge strictly at v=0.592 so seated torso sits naturally behind desk!)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.587, 0.592), Vector2(0.712, 0.592), Vector2(0.728, 0.654),
				Vector2(0.724, 0.702), Vector2(0.596, 0.702), Vector2(0.595, 0.654),
			], 0.706, 0.95)
			# Exact polygon cutout of Rowan's Tan Plush Armchair near wing & rolled armrest so EJ sits DEEP INSIDE the chair!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.200, 0.585), Vector2(0.238, 0.592), Vector2(0.256, 0.602),
				Vector2(0.256, 0.654), Vector2(0.282, 0.630), Vector2(0.294, 0.632),
				Vector2(0.296, 0.648), Vector2(0.292, 0.700), Vector2(0.218, 0.700),
			], 0.715, 0.95)
			_add_hearth_fire_uv(0.50, 0.444, 1.06, 1.65, "fireplace")
			_add_hearth_fire_uv(0.692, 0.504, 0.44, 0.70, "stove")
			_add_hearth_fire_uv(0.342, 0.402, 0.68, 0.30, "lantern")
			_register_chair_uv("Fireside Armchair", Vector2(0.246, 0.642), Vector2(0.258, 0.704), Vector2(0.325, 0.655), "up_right", 0.04, 1.00)
			_register_chair_uv("Craftsman Desk Chair", Vector2(0.642, 0.578), Vector2(0.642, 0.696), Vector2(0.562, 0.600), "down", 0.04, 0.86)

			_register_exit_uv(0.50, 0.75, 0.50, 0.69)
			_register_stairs_uv(0.795, 0.56, 0.765, 0.635, true)

			# Apprentice Leo — friendly village acquaintance hanging out at home (no shop yet; reserved for future quest!)
			var leo_uv := Vector2(0.44, 0.56)
			_place_npc_uv("host", "res://assets/sprites/npc_hd2d/npc-apprentice-leo.png", leo_uv.x, leo_uv.y, 2.02)
			var leo_inter := {
				"kind": "resident", "is_npc": true, "npc_key": "host",
				"label": "Talk with Leo",
				"pos_xz": _uv_to_xz(leo_uv.x, leo_uv.y),
				"walk_xz": _uv_to_xz(0.44, 0.65),
				"ring_xz": _uv_to_xz(leo_uv.x, leo_uv.y),
				"click_radius": 1.8,
				"speaker": "Leo", "portrait": "res://assets/sprites/npc_hd2d/npc-apprentice-leo.png",
				"lines": [
					"Hey, %s! Good to see you drop by — I'm just tinkering with a few sketches at the workbench today." % GameState.player_name,
					"Whenever you're out exploring Sunmeadow or the northern trails, swing back in and tell me what you find!",
				],
			}
			player.interactables.append(leo_inter)
			_register_living_interior_npc("host", "res://assets/sprites/npc_hd2d/walk-apprentice-leo.png", [
				{"uv": Vector2(0.485, 0.535), "face": "up",    "wait_min": 3.4, "wait_max": 5.8}, # Fireplace hearth
				{"uv": Vector2(0.555, 0.628), "face": "right", "wait_min": 3.8, "wait_max": 6.4}, # Craftsman desk sketches
				{"uv": Vector2(0.355, 0.605), "face": "left",  "wait_min": 3.0, "wait_max": 5.2}, # Bookshelf & armchair
				{"uv": Vector2(0.455, 0.610), "face": "down",  "wait_min": 2.8, "wait_max": 4.8}, # Center floorboards
			], leo_inter, 1.44, false, 1.8)
			return Vector2(0.50, 0.67)

		"orin_cottage":
			var img := _set_backdrop_image("res://assets/interiors/int-orin-lore-1f.jpg")
			_add_room_perimeter_uv(0.16, 0.485, 0.86, 0.705, 0.44, 0.56, 0.08)
			_add_wall_uv(0.195, 0.42, 0.345, 0.552) # Back-left star-quilt bed & nightstand
			_add_wall_uv(0.12, 0.49, 0.195, 0.705)  # Tall library bookcase along left wall (leaves walkable floor right in front of shelves!)
			_add_wall_uv(0.195, 0.615, 0.282, 0.705) # Burgundy reading armchair (clear gap between armchair & bookcase!)
			_add_wall_uv(0.585, 0.41, 0.695, 0.515) # Scholar's celestial globe study desk & chair
			_add_wall_uv(0.738, 0.30, 0.87, 0.615)  # Far-right oak staircase upper steps (wide-open walkable bottom landing!)
			# Exact polygon cutout of Orin's Burgundy Armchair near wing & rolled armrest + Study Chair Backrest!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.196, 0.570), Vector2(0.232, 0.585), Vector2(0.254, 0.596),
				Vector2(0.256, 0.650), Vector2(0.285, 0.628), Vector2(0.297, 0.640),
				Vector2(0.296, 0.695), Vector2(0.214, 0.695),
			], 0.715, 0.95)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.634, 0.432), Vector2(0.660, 0.432), Vector2(0.657, 0.525), Vector2(0.633, 0.525),
			], 0.530, 0.95)
			_add_hearth_fire_uv(0.50, 0.444, 1.06, 1.65, "fireplace")
			_add_hearth_fire_uv(0.172, 0.452, 0.65, 0.30, "lantern")
			_add_hearth_fire_uv(0.342, 0.405, 0.68, 0.30, "lantern")
			_register_chair_uv("Burgundy Reading Armchair", Vector2(0.242, 0.635), Vector2(0.258, 0.704), Vector2(0.320, 0.648), "up_right", 0.04, 1.00)
			_register_chair_uv("Scholar's Study Chair", Vector2(0.645, 0.470), Vector2(0.647, 0.520), Vector2(0.645, 0.565), "up", 0.04, 0.85)

			_register_exit_uv(0.50, 0.75, 0.50, 0.69)
			_register_stairs_uv(0.795, 0.56, 0.790, 0.665, true)

			var orin_uv := Vector2(0.45, 0.57)
			var orin_holder := _place_npc_uv("host", "res://assets/sprites/npc_hd2d/npc-keeper-orin.png", orin_uv.x, orin_uv.y, 2.02)
			_setup_orin_head_marker(orin_holder, 2.02 * _room_char_scale)
			var orin_inter := {
				"kind": "keeper_orin", "is_npc": true, "npc_key": "host",
				"label": "Talk with Keeper Orin (Book Collector)",
				"pos_xz": _uv_to_xz(orin_uv.x, orin_uv.y),
				"walk_xz": _uv_to_xz(0.45, 0.66),
				"ring_xz": _uv_to_xz(orin_uv.x, orin_uv.y),
				"click_radius": 1.6,
			}
			player.interactables.append(orin_inter)
			_register_living_interior_npc("host", "res://assets/sprites/npc_hd2d/walk-keeper-orin.png", [
				{"uv": Vector2(0.232, 0.585), "face": "left", "wait_min": 4.5, "wait_max": 7.5}, # Standing cleanly on open floorboards in front of tall library bookcase!
				{"uv": Vector2(0.485, 0.535), "face": "up",   "wait_min": 3.5, "wait_max": 5.8}, # Warming by hearth
				{"uv": Vector2(0.618, 0.555), "face": "up",   "wait_min": 4.0, "wait_max": 6.6}, # Celestial globe study desk
				{"uv": Vector2(0.445, 0.615), "face": "down", "wait_min": 2.8, "wait_max": 4.8}, # Center study rug
			], orin_inter, 1.32, false, 1.9)
			player.interactables.append({
				"kind": "orin_bookcase",
				"label": "Browse Keeper Orin's Bookcase (2 Books)",
				"pos_xz": _uv_to_xz(0.155, 0.592),
				"walk_xz": _uv_to_xz(0.208, 0.592),
				"ring_xz": _uv_to_xz(0.165, 0.592),
				"click_radius": 2.2,
			})
			return Vector2(0.50, 0.67)

		"kael_home":
			var img := _set_backdrop_image("res://assets/interiors/int-kael-home-1f.jpg")
			_add_room_perimeter_uv(0.16, 0.485, 0.855, 0.705, 0.44, 0.56, 0.08)
			_add_wall_uv(0.13, 0.42, 0.328, 0.575)  # Warden gear rack, nightstand & indigo plaid bed
			_add_wall_uv(0.13, 0.56, 0.23, 0.705)   # Lower gear rack & boots bench
			_add_wall_uv(0.428, 0.42, 0.488, 0.515) # Fireside wooden armchair
			_add_wall_uv(0.505, 0.42, 0.705, 0.495) # Kitchen counter & hearth cooking stove
			_add_wall_uv(0.735, 0.42, 0.86, 0.705)  # Bookshelf, storage trunk & potted fern
			_add_wall_uv(0.585, 0.542, 0.728, 0.645) # Oak dining table & chairs (leaves clean aisle right in front of the cast-iron stove!)
			# Exact polygon cutouts of Kael's Fireside Wooden Chair armrest + BOTH Kitchen Chair Backrests & Rear Legs!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.453, 0.436), Vector2(0.478, 0.422), Vector2(0.481, 0.432),
				Vector2(0.460, 0.450), Vector2(0.460, 0.502), Vector2(0.452, 0.502),
			], 0.518, 0.95)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.616, 0.553), Vector2(0.646, 0.553), Vector2(0.644, 0.666), Vector2(0.613, 0.666),
			], 0.668, 0.95)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.675, 0.553), Vector2(0.705, 0.553), Vector2(0.703, 0.666), Vector2(0.672, 0.666),
			], 0.668, 0.95)
			_add_hearth_fire_uv(0.391, 0.426, 1.02, 1.60, "fireplace")
			_add_hearth_fire_uv(0.651, 0.464, 0.72, 0.90, "stove")
			_add_hearth_fire_uv(0.208, 0.502, 0.66, 0.30, "lantern")
			_register_chair_uv("Fireside Wooden Chair", Vector2(0.458, 0.455), Vector2(0.454, 0.512), Vector2(0.435, 0.558), "down_left", 0.04, 0.92)
			_register_chair_uv("Left Kitchen Chair", Vector2(0.630, 0.600), Vector2(0.630, 0.650), Vector2(0.625, 0.684), "up", 0.04, 0.78)
			_register_chair_uv("Right Kitchen Chair", Vector2(0.688, 0.600), Vector2(0.688, 0.650), Vector2(0.692, 0.684), "up", 0.04, 0.78)

			_register_exit_uv(0.50, 0.75, 0.50, 0.69)

			var maren_uv := Vector2(0.545, 0.55)
			var maren_holder := _place_npc_uv("host", "res://assets/sprites/npc_hd2d/npc-grandma-maren.png", maren_uv.x, maren_uv.y, 2.04)
			_setup_maren_head_marker(maren_holder, 2.04 * _room_char_scale)
			var maren_inter := {
				"kind": "grandma_maren", "is_npc": true, "npc_key": "host",
				"label": "Talk with Grandma Maren (Cooking Mentor)",
				"pos_xz": _uv_to_xz(maren_uv.x, maren_uv.y),
				"walk_xz": _uv_to_xz(0.545, 0.64),
				"ring_xz": _uv_to_xz(maren_uv.x, maren_uv.y),
				"click_radius": 1.7,
			}
			player.interactables.append(maren_inter)
			_register_living_interior_npc("host", "res://assets/sprites/npc_hd2d/walk-grandma-maren.png", [
				{"uv": Vector2(0.575, 0.515), "face": "up",    "wait_min": 4.0, "wait_max": 6.6}, # Tending hearth cookstove
				{"uv": Vector2(0.455, 0.575), "face": "up",    "wait_min": 3.4, "wait_max": 5.8}, # Cozy cottage fireplace
				{"uv": Vector2(0.525, 0.525), "face": "up",    "wait_min": 3.2, "wait_max": 5.4}, # Kitchen prep counter
				{"uv": Vector2(0.545, 0.618), "face": "right", "wait_min": 3.0, "wait_max": 5.0}, # Setting dining table
			], maren_inter, 1.24, false, 2.0)
			# Grandma Maren's Glowing Hearth Cookstove (interactable indoor cooking station with +12% burn protection!)
			var is_maren_trial_obj := (int(GameState.flags.get("maren_cook_stage", 0)) == 2)
			player.interactables.append({
				"kind": "maren_stove",
				"label": "Cook Minnow Skewer at Maren's Hearth Stove" if is_maren_trial_obj else "Cook at Grandma Maren's Hearth Stove (+12% Safe)",
				"pos_xz": _uv_to_xz(0.642, 0.462),
				"walk_xz": _uv_to_xz(0.640, 0.514),
				"ring_xz": _uv_to_xz(0.642, 0.474),
				"click_radius": 1.85,
				"is_quest_objective": is_maren_trial_obj,
			})
			_sync_indoor_maren_stove_quest_highlight()
			return Vector2(0.50, 0.67)

		"pip_cottage":
			var img := _set_backdrop_image("res://assets/interiors/int-pip-mill-1f.jpg")
			_add_room_perimeter_uv(0.16, 0.485, 0.855, 0.705, 0.44, 0.56, 0.08)
			_add_wall_uv(0.20, 0.42, 0.425, 0.515)  # Stacked flour sacks, grain bins & kneading table
			_add_wall_uv(0.13, 0.51, 0.348, 0.695)  # Sunflower patchwork bed & barrel nightstand
			_add_wall_uv(0.610, 0.470, 0.812, 0.672) # Checkered round dining table & chairs (full leg & cloth footprint so hero NEVER clips inside table!)
			# Exact polygon cutout of Pip's Round Checkered Tabletop & hanging cloth runner so knees tuck cleanly UNDER the table!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.652, 0.490), Vector2(0.674, 0.465), Vector2(0.712, 0.460),
				Vector2(0.750, 0.476), Vector2(0.768, 0.506), Vector2(0.765, 0.538),
				Vector2(0.736, 0.560), Vector2(0.700, 0.542), Vector2(0.662, 0.530), Vector2(0.648, 0.508),
			], 0.642, 0.95)
			_add_hearth_fire_uv(0.500, 0.452, 0.96, 1.55, "fireplace")
			_add_hearth_fire_uv(0.151, 0.596, 0.68, 0.30, "lantern")
			_register_chair_uv("Left Dining Chair", Vector2(0.642, 0.562), Vector2(0.660, 0.624), Vector2(0.578, 0.610), "right", 0.04, 0.90)
			_register_chair_uv("Right Dining Chair", Vector2(0.774, 0.568), Vector2(0.756, 0.630), Vector2(0.815, 0.668), "left", 0.04, 0.90)

			_register_exit_uv(0.50, 0.75, 0.50, 0.69)

			var pip_uv := Vector2(0.46, 0.57)
			var pip_h := _place_npc_uv("host", "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png", pip_uv.x, pip_uv.y, 2.08)
			_attach_interior_role_tag(pip_h, "Miller Pip", "Flour & Grains", 2.08 * _room_char_scale + 0.36)
			_setup_pip_head_marker(pip_h, 2.08 * _room_char_scale)
			var pip_inter := {
				"kind": "miller_pip", "is_npc": true, "npc_key": "host",
				"label": "Talk & Trade with Miller Pip",
				"pos_xz": _uv_to_xz(pip_uv.x, pip_uv.y),
				"walk_xz": _uv_to_xz(0.46, 0.65),
				"ring_xz": _uv_to_xz(pip_uv.x, pip_uv.y),
				"click_radius": 1.8,
				"shop_title": "Miller Pip's Mill & Pantry",
				"stock": ["golden_wheat", "wheat_flour", "wild_oats", "fresh_butter", "wildflower_honey", "hearth_spices"],
			}
			player.interactables.append(pip_inter)
			_register_living_interior_npc("host", "res://assets/sprites/npc_hd2d/walk-herbalist-bram.png", [
				{"uv": Vector2(0.405, 0.545), "face": "up",    "wait_min": 3.8, "wait_max": 6.2}, # Flour sacks & kneading table
				{"uv": Vector2(0.515, 0.535), "face": "up",    "wait_min": 3.4, "wait_max": 5.6}, # Fireplace hearth
				{"uv": Vector2(0.575, 0.595), "face": "right", "wait_min": 3.0, "wait_max": 5.2}, # Checkered dining table
				{"uv": Vector2(0.465, 0.625), "face": "down",  "wait_min": 2.8, "wait_max": 4.8}, # Center floorboards
			], pip_inter, 1.38, false, 1.9)
			return Vector2(0.50, 0.67)

		"sunmeadow_windmill":
			# Sunmeadow Windmill Interior — Towering Stone Gristmill, Toothed Gears & Wheat Hopper!
			var img := _set_backdrop_image("res://assets/interiors/int-windmill-1f.jpg")
			_add_room_perimeter_uv(0.165, 0.505, 0.845, 0.705, 0.445, 0.555, 0.085)
			_add_wall_uv(0.13, 0.44, 0.345, 0.685) # Left wheat sheaves, flour sacks & grain barrels
			_add_wall_uv(0.395, 0.42, 0.610, 0.605) # Centerpiece Stone Gristmill & flour chute sack
			_add_wall_uv(0.695, 0.45, 0.875, 0.685) # Right flour-sifting workbench & wooden loft ladder
			_add_hearth_fire_uv(0.222, 0.345, 0.72, 0.48, "lantern")
			_register_exit_uv(0.50, 0.84, 0.50, 0.76)

			var mill_uv := Vector2(0.50, 0.51)
			var mill_xz := _uv_to_xz(mill_uv.x, mill_uv.y)
			_indoor_mill_pos_xz = mill_xz
			var is_repair_obj := (int(GameState.flags.get("pip_mill_stage", 0)) == 2 and GameState.get_item_qty("oak_mill_pin") >= 1)
			player.interactables.append({
				"kind": "windmill_gristmill",
				"id": "indoor_gristmill",
				"label": "Fit Seasoned Oak Mill Pin into Stone Gristmill" if is_repair_obj else "Use Stone Gristmill (Mill Golden Wheat)",
				"pos_xz": mill_xz,
				"walk_xz": _uv_to_xz(0.435, 0.635),
				"ring_xz": mill_xz,
				"click_radius": 2.45,
				"is_quest_objective": is_repair_obj,
			})
			_sync_indoor_windmill_quest_highlight()
			return Vector2(0.50, 0.72)

		"alchemist_cabin":
			# Apothecary Vespera's Cozy Woodland Alchemy Cabin (Amberleaf Foothills NE Clearing!)
			var img := _set_backdrop_image("res://assets/interiors/int-alchemist-cabin-1f.jpg")
			_add_room_perimeter_uv(0.165, 0.505, 0.845, 0.705, 0.445, 0.555, 0.085)
			_add_wall_uv(0.14, 0.45, 0.255, 0.685)  # Left apothecary potion & herb shelves
			_add_wall_uv(0.435, 0.44, 0.565, 0.525) # Central stone fireplace & cauldron hearth
			_add_wall_uv(0.588, 0.44, 0.735, 0.532) # Back-right brass Alembic distillation table
			_add_wall_uv(0.708, 0.525, 0.860, 0.675) # Right-wall apothecary parchment workbench
			_add_hearth_fire_uv(0.50, 0.460, 0.95, 1.45, "fireplace")
			_add_hearth_fire_uv(0.435, 0.275, 0.60, 0.40, "lantern")
			_register_exit_uv(0.50, 0.84, 0.50, 0.76)

			# Clickable Brass Alembic Distillation Station (back-right workbench!)
			var alembic_uv := Vector2(0.652, 0.502)
			_indoor_alembic_pos_xz = _uv_to_xz(alembic_uv.x, alembic_uv.y)
			_indoor_alembic_walk_xz = _uv_to_xz(0.648, 0.562)
			var is_alembic_obj := (int(GameState.flags.get("vespera_alchemy_stage", 0)) == 1)
			player.interactables.append({
				"kind": "alembic_station",
				"label": "Brew Antidote Vial at Vespera's Brass Alembic" if is_alembic_obj else "Brew Potions at Vespera's Brass Alembic (+10% Alchemy XP)",
				"pos_xz": _indoor_alembic_pos_xz,
				"walk_xz": _indoor_alembic_walk_xz,
				"ring_xz": _indoor_alembic_pos_xz,
				"click_radius": 2.25,
				"is_quest_objective": is_alembic_obj,
			})
			_sync_indoor_alembic_quest_highlight()

			var vesp_uv := Vector2(0.42, 0.57)
			var vesp_holder := _place_npc_uv("host", "res://assets/sprites/npc_hd2d/npc-alchemist-vespera.png", vesp_uv.x, vesp_uv.y, 2.14)
			_setup_vespera_head_marker(vesp_holder, 2.14 * _room_char_scale)
			var vesp_inter := {
				"kind": "vespera_host",
				"is_npc": true, "has_4dir": false, "npc_key": "host",
				"label": "Talk with Apothecary Vespera (Alchemy Master)",
				"pos_xz": _uv_to_xz(vesp_uv.x, vesp_uv.y),
				"walk_xz": _uv_to_xz(0.44, 0.64),
				"ring_xz": _uv_to_xz(vesp_uv.x, vesp_uv.y),
				"click_radius": 1.75,
				"speaker": "Apothecary Vespera",
				"portrait": "res://assets/sprites/npc_hd2d/npc-alchemist-vespera.png",
				"lines": [],
			}
			player.interactables.append(vesp_inter)
			return Vector2(0.50, 0.72)

		"garrick_cabin":
			# Old Garrick's Cozy Rustic Timber Cabin (Willowmist Riverway Woodcutting Master!)
			var img := _set_backdrop_image("res://assets/interiors/int-lumberjack-1f.jpg")
			# Tightened strictly to the wooden floorboards (never letting boots climb onto the back log wall or side walls!)
			_add_room_perimeter_uv(0.165, 0.505, 0.845, 0.705, 0.445, 0.555, 0.085)
			_add_wall_uv(0.15, 0.45, 0.365, 0.595)  # Left wooden bunk & bedside nightstand
			_add_wall_uv(0.15, 0.595, 0.205, 0.655) # Left slanted log wall bevel
			_add_wall_uv(0.368, 0.46, 0.448, 0.565) # Fireside wooden rocking chair
			_add_wall_uv(0.445, 0.45, 0.592, 0.525) # Central cobblestone fireplace hearth & firewood basket
			_add_wall_uv(0.710, 0.45, 0.875, 0.685) # Right timber carpenter's workbench & planks
			var wc_stage := int(GameState.flags.get("garrick_wc_stage", 0))
			if wc_stage >= 3:
				_add_hearth_fire_uv(0.50, 0.448, 1.15, 1.65, "fireplace")
			else:
				_add_hearth_fire_uv(0.50, 0.458, 0.62, 0.55, "fireplace")
			_add_hearth_fire_uv(0.346, 0.410, 0.68, 0.35, "lantern")
			_register_exit_uv(0.50, 0.84, 0.50, 0.76)

			var garrick_uv := Vector2(0.565, 0.56)
			var garrick_holder := _place_npc_uv("host", "res://assets/sprites/npc_hd2d/npc-old-garrick.png", garrick_uv.x, garrick_uv.y, 2.18)
			_setup_garrick_head_marker(garrick_holder, 2.18 * _room_char_scale)
			var garrick_inter := {
				"kind": "garrick_host",
				"is_npc": true, "has_4dir": true, "npc_key": "host",
				"label": "Talk with Old Garrick",
				"pos_xz": _uv_to_xz(garrick_uv.x, garrick_uv.y),
				"walk_xz": _uv_to_xz(0.56, 0.63),
				"ring_xz": _uv_to_xz(garrick_uv.x, garrick_uv.y),
				"click_radius": 1.65,
			}
			player.interactables.append(garrick_inter)
			_register_living_interior_npc("host", "res://assets/sprites/npc_hd2d/walk-old-garrick.png", [
				{"uv": Vector2(0.436, 0.588), "face": "down", "wait_min": 11.0, "wait_max": 16.0, "action_tex": "res://assets/sprites/npc_hd2d/npc-old-garrick-sit.png", "action_uv": Vector2(0.398, 0.532), "action_h_mult": 0.86, "action_anim": "sit"}, # Seated snugly inside wooden rocking chair!
				{"uv": Vector2(0.515, 0.552), "face": "up",   "wait_min": 5.2, "wait_max": 8.4}, # Warming by crackling cobblestone hearth
				{"uv": Vector2(0.688, 0.582), "face": "right", "wait_min": 9.5, "wait_max": 14.5, "action_tex": "res://assets/sprites/npc_hd2d/npc-old-garrick-work.png", "action_uv": Vector2(0.716, 0.580), "action_h_mult": 1.0, "action_anim": "work"}, # Hands reaching right over the blueprints on his workbench!
				{"uv": Vector2(0.555, 0.628), "face": "down", "wait_min": 3.2, "wait_max": 5.4}, # Center cabin floorboards
			], garrick_inter, 1.24, false, 2.2)
			return Vector2(0.50, 0.72)

		_:
			# Herbalist Fern's Multi-Room Apothecary & Cottage!
			var img := _set_backdrop_image("res://assets/interiors/int-cottage-herb-1f.jpg")
			_add_wall_uv(0.0, 0.0, 0.50, 0.43)  # Parlor back wall
			_add_wall_uv(0.50, 0.0, 1.0, 0.36)  # Kitchen back wall
			_add_wall_uv(0.0, 0.0, 0.17, 1.0)   # Left outer wall
			_add_wall_uv(0.84, 0.0, 1.0, 1.0)   # Right outer wall
			# Front stone wall (open front doorway mat at u=0.57..0.66!)
			_add_wall_uv(0.14, 0.85, 0.57, 1.0)
			_add_wall_uv(0.66, 0.85, 0.88, 1.0)
			_add_wall_uv(0.56, 0.90, 0.67, 1.0)
			# Partition wall separating parlor & bedroom (true floor footprint leaving arched wooden doorway OPEN at u=0.345..0.415!)
			_add_wall_uv(0.145, 0.520, 0.345, 0.716)
			_add_wall_uv(0.415, 0.520, 0.512, 0.745) # Includes bedroom oak wardrobe
			_add_wall_uv(0.490, 0.510, 0.518, 0.860) # Center vertical divider wall between bedroom & foyer
			# Furniture colliders
			_add_wall_uv(0.22, 0.38, 0.30, 0.49)  # Rocking chair
			_add_wall_uv(0.12, 0.66, 0.33, 0.86)  # Floral quilt bed & nightstand
			_add_wall_uv(0.68, 0.35, 0.80, 0.49)  # Dining table & chairs
			# True hollow-arch partition wall cutout at floor base v=0.716 so hero passes UNDER the wooden arch & between doorposts!
			_add_archway_wall_cutout(img, 0.145, 0.504, 0.496, 0.718, 0.716, 0.349, 0.410, 0.556, 0.606)
			# Exact polygon cutout of Fern's Rocking Chair near armrest + BOTH Kitchen Dining Chair Backrests!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.232, 0.427), Vector2(0.257, 0.440), Vector2(0.256, 0.450), Vector2(0.232, 0.436),
			], 0.514, 0.95)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.248, 0.444), Vector2(0.255, 0.444), Vector2(0.258, 0.495), Vector2(0.251, 0.495),
			], 0.514, 0.95)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.713, 0.403), Vector2(0.740, 0.403), Vector2(0.735, 0.486), Vector2(0.710, 0.486),
			], 0.486, 0.95)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.755, 0.403), Vector2(0.783, 0.403), Vector2(0.775, 0.486), Vector2(0.750, 0.486),
			], 0.486, 0.95)
			_add_hearth_fire_uv(0.343, 0.405, 1.04, 1.60, "fireplace")
			_add_hearth_fire_uv(0.710, 0.320, 0.86, 0.95, "stove")
			_add_hearth_fire_uv(0.313, 0.676, 0.68, 0.30, "lantern")
			_register_chair_uv("Fireside Rocking Chair", Vector2(0.254, 0.432), Vector2(0.254, 0.514), Vector2(0.316, 0.472), "right", 0.02, 0.95)
			_register_chair_uv("Left Dining Chair", Vector2(0.725, 0.446), Vector2(0.725, 0.474), Vector2(0.715, 0.525), "up", 0.02, 0.72)
			_register_chair_uv("Right Dining Chair", Vector2(0.766, 0.446), Vector2(0.766, 0.474), Vector2(0.774, 0.525), "up", 0.02, 0.72)

			_register_exit_uv(0.615, 0.86, 0.615, 0.80)

			var fern_uv := Vector2(0.60, 0.58)
			var fern_holder := _place_npc_uv("host", "res://assets/sprites/npc_hd2d/npc-grocer-claire.png", fern_uv.x, fern_uv.y, 2.08)
			_setup_fern_head_marker(fern_holder, 2.08 * _room_char_scale)
			var fern_inter := {
				"kind": "herbalist_fern", "is_npc": true, "npc_key": "host",
				"label": "Talk with Herbalist Fern (Harvesting Mentor)",
				"pos_xz": _uv_to_xz(fern_uv.x, fern_uv.y),
				"walk_xz": _uv_to_xz(0.60, 0.67),
				"ring_xz": _uv_to_xz(fern_uv.x, fern_uv.y),
				"click_radius": 1.65,
			}
			player.interactables.append(fern_inter)
			_register_living_interior_npc("host", "res://assets/sprites/npc_hd2d/walk-herbalist-fern.png", [
				{"uv": Vector2(0.615, 0.468), "face": "up",   "wait_min": 3.8, "wait_max": 6.2}, # Herbalist stove & drying herbs
				{"uv": Vector2(0.395, 0.468), "face": "up",   "wait_min": 3.6, "wait_max": 6.0}, # Parlor fireplace
				{"uv": Vector2(0.615, 0.605), "face": "down", "wait_min": 3.0, "wait_max": 5.2}, # Cottage foyer
				{"uv": Vector2(0.672, 0.542), "face": "up",   "wait_min": 3.0, "wait_max": 5.0}, # Beside dining table
			], fern_inter, 1.38, false, 1.8)
			return Vector2(0.615, 0.76)

func _build_second_floor_diorama(int_id: String) -> Vector2:
	match int_id:
		"wayfarer_lab":
			var img := _set_backdrop_image("res://assets/interiors/int-guildhall-2f.jpg")
			_add_room_perimeter_uv(0.18, 0.44, 0.82, 0.75)
			_add_wall_uv(0.16, 0.42, 0.33, 0.71) # Recessed left stairwell & balusters
			_add_wall_uv(0.50, 0.50, 0.77, 0.68) # Scholar's research table + astrolabe + armchairs
			_add_wall_uv(0.69, 0.39, 0.79, 0.49) # Iron-bound Guild Archive chest
			# Exact polygon cutout of ONLY the solid wooden Research Table top & front apron (ZERO chair cushion slicing, ZERO blue rug over boots!)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.568, 0.522), Vector2(0.695, 0.522), Vector2(0.710, 0.608),
				Vector2(0.708, 0.622), Vector2(0.572, 0.622), Vector2(0.571, 0.608),
			], 0.658, 0.85)
			_register_stairs_uv(0.26, 0.71, 0.34, 0.70, false)
			_register_chair_uv("Green Study Armchair", Vector2(0.538, 0.580), Vector2(0.534, 0.642), Vector2(0.478, 0.610), "down_right", 0.04, 0.95)
			_register_chair_uv("Amber Study Armchair", Vector2(0.736, 0.578), Vector2(0.742, 0.642), Vector2(0.742, 0.665), "down_left", 0.04, 0.95)
			return Vector2(0.37, 0.69)

		"sanctuary_lodge":
			var img := _set_backdrop_image("res://assets/interiors/int-sanctuary-2f.jpg")
			_add_room_perimeter_uv(0.18, 0.47, 0.82, 0.74)
			_add_wall_uv(0.16, 0.40, 0.30, 0.68) # Left stairwell opening
			_add_wall_uv(0.32, 0.42, 0.68, 0.59) # 3 curtained recovery beds along back wall
			_add_wall_uv(0.72, 0.46, 0.84, 0.66) # Reading armchair & tea table
			# Round tea table foreground cutout only (keeps front-facing armchair seat 100% open for legs!)
			_add_polygon_foreground_cutout(img, [
				Vector2(0.772, 0.542), Vector2(0.818, 0.542), Vector2(0.822, 0.578),
				Vector2(0.798, 0.592), Vector2(0.772, 0.578),
			], 0.626, 0.95)
			_register_stairs_uv(0.25, 0.70, 0.33, 0.69, false)
			_register_chair_uv("Reading Armchair", Vector2(0.758, 0.528), Vector2(0.764, 0.618), Vector2(0.706, 0.595), "down_left", 0.04, 0.95)
			return Vector2(0.35, 0.69)

		"sunmeadow_home":
			# Dedicated Two-Bedroom Upstairs Floor (Your Single-Bed Room Left, Kael's Furnished Single-Bed Room Right, Open Center Walkway!)
			var img := _set_backdrop_image("res://assets/interiors/int-home-2f-tworoom.jpg")
			_add_room_perimeter_uv(0.175, 0.415, 0.745, 0.715)
			# Center wooden-framed open archway pillars (wide open wooden walkway across v=0.558..0.642!)
			_add_wall_uv(0.486, 0.34, 0.514, 0.558)
			_add_wall_uv(0.486, 0.642, 0.514, 0.74)
			# Left Room (Your Bedroom) furniture colliders
			_add_wall_uv(0.135, 0.525, 0.205, 0.720) # Left bookcase under sunlit window
			_add_wall_uv(0.242, 0.38, 0.296, 0.460)  # Iron-banded 50-slot Storage Chest
			_add_wall_uv(0.280, 0.36, 0.376, 0.545)  # Your Single Patchwork Quilt Bed
			_add_wall_uv(0.376, 0.37, 0.414, 0.462)  # Bedside Lantern Nightstand
			_add_wall_uv(0.262, 0.605, 0.390, 0.725) # Your Study Desk (with Parents' Sealed Letter & 100G Pouch!)
			# Right Room (Kael's Bedroom) furniture colliders
			_add_wall_uv(0.518, 0.35, 0.578, 0.462)  # Kael's Oak Wardrobe
			_add_wall_uv(0.655, 0.36, 0.785, 0.495)  # Kael's Single Blue Plaid Bed & Backpack
			_add_wall_uv(0.572, 0.605, 0.692, 0.725) # Kael's Study Desk & Candle Lantern
			_add_wall_uv(0.695, 0.495, 0.84, 0.78)   # Recessed far-right oak staircase
			_add_hearth_fire_uv(0.394, 0.368, 0.70, 0.30, "lantern")
			_add_hearth_fire_uv(0.668, 0.645, 0.56, 0.24, "lantern")
			_register_stairs_uv(0.735, 0.50, 0.655, 0.535, false)

			# Your Single Bed (Walk right up beside it to rest & heal!)
			player.interactables.append({
				"kind": "home_bed",
				"label": "Rest in Your Bed (Full Heal & Save)",
				"pos_xz": _uv_to_xz(0.330, 0.455),
				"walk_xz": _uv_to_xz(0.408, 0.505),
				"ring_xz": _uv_to_xz(0.330, 0.455),
				"click_radius": 1.65,
			})
			# Your 50-Slot Storage Chest (with crisp overhead ribbon tag so players immediately spot it's clickable!)
			var chest_xz := _uv_to_xz(0.270, 0.430)
			var chest_anchor := Node3D.new()
			chest_anchor.name = "BedroomStorageChestAnchor"
			chest_anchor.position = Vector3(chest_xz.x, 0.0, chest_xz.y)
			_room_root.add_child(chest_anchor)
			_attach_interior_role_tag(chest_anchor, "Storage Chest", "Store Your Gear", 1.38)
			_add_subtle_interactable_sparkle(chest_xz, 0.84, Color(1.0, 0.90, 0.56))
			player.interactables.append({
				"kind": "storage_chest",
				"label": "Open Your Bedroom Storage Chest",
				"pos_xz": chest_xz,
				"walk_xz": _uv_to_xz(0.255, 0.510),
				"ring_xz": chest_xz,
				"click_radius": 1.65,
			})
			# Your Study Desk (neat travel map & quill; once Clara hands you Mom & Dad's letter, you can also re-read it here!)
			var desk_xz := _uv_to_xz(0.326, 0.658)
			_add_subtle_interactable_sparkle(desk_xz, 1.12, Color(1.0, 0.92, 0.62))
			player.interactables.append({
				"kind": "home_desk",
				"label": "Your Study Desk",
				"pos_xz": desk_xz,
				"walk_xz": _uv_to_xz(0.418, 0.630),
				"ring_xz": desk_xz,
				"click_radius": 1.75,
			})
			# Kael's Bed & Study Desk (right room)
			player.interactables.append({
				"kind": "kael_bed",
				"label": "Kael's Bed",
				"pos_xz": _uv_to_xz(0.715, 0.430),
				"walk_xz": _uv_to_xz(0.635, 0.485),
				"ring_xz": _uv_to_xz(0.715, 0.430),
				"click_radius": 1.5,
			})
			player.interactables.append({
				"kind": "kael_desk",
				"label": "Inspect Kael's Study Desk",
				"pos_xz": _uv_to_xz(0.632, 0.658),
				"walk_xz": _uv_to_xz(0.632, 0.565),
				"ring_xz": _uv_to_xz(0.632, 0.658),
				"click_radius": 1.5,
			})
			return Vector2(0.645, 0.535)

		"orin_cottage":
			# Keeper Orin's Upstairs Grand Skill Library (8 Rare Skill Tomes across 4 Tall Oak Bookcase Sections!)
			var _lib_img := _set_backdrop_image("res://assets/interiors/int-orin-library-2f.jpg")
			_add_room_perimeter_uv(0.18, 0.44, 0.74, 0.71)
			_add_wall_uv(0.14, 0.36, 0.255, 0.71) # Left tall oak bookcases & stacked-book stool
			_add_wall_uv(0.24, 0.35, 0.435, 0.465) # Back-left twin bookcases
			_add_wall_uv(0.565, 0.35, 0.680, 0.465) # Back-right tall oak bookcase
			_add_wall_uv(0.260, 0.618, 0.392, 0.720) # Antique manuscript reading table
			_add_wall_uv(0.70, 0.47, 0.85, 0.78) # Recessed far-right descending stairwell
			_add_hearth_fire_uv(0.289, 0.616, 0.58, 0.34, "lantern")
			_add_hearth_fire_uv(0.350, 0.350, 0.46, 0.24, "lantern")
			_add_hearth_fire_uv(0.646, 0.386, 0.46, 0.24, "lantern")
			_register_stairs_uv(0.785, 0.56, 0.725, 0.635, false)
			var shelf_defs: Array[Dictionary] = [
				{
					"title": "Woodland & Foraging Shelf",
					"pos_uv": Vector2(0.195, 0.535), "walk_uv": Vector2(0.268, 0.545),
					"books": ["tome_skill_woodcutting", "tome_skill_harvesting"],
				},
				{
					"title": "Waters & Tracking Shelf",
					"pos_uv": Vector2(0.280, 0.415), "walk_uv": Vector2(0.295, 0.495),
					"books": ["tome_skill_fishing", "tome_skill_hunting"],
				},
				{
					"title": "Hearth & Embers Shelf",
					"pos_uv": Vector2(0.382, 0.415), "walk_uv": Vector2(0.382, 0.495),
					"books": ["tome_skill_cooking", "tome_skill_kindling"],
				},
				{
					"title": "Stone & Alchemy Shelf",
					"pos_uv": Vector2(0.620, 0.415), "walk_uv": Vector2(0.618, 0.495),
					"books": ["tome_skill_mining", "tome_skill_alchemy"],
				},
			]
			for sdef in shelf_defs:
				var suv: Vector2 = sdef["pos_uv"]
				var wuv: Vector2 = sdef["walk_uv"]
				player.interactables.append({
					"kind": "orin_library_shelf",
					"label": "Browse %s (2 Skill Tomes)" % str(sdef["title"]),
					"shelf_title": str(sdef["title"]),
					"books": sdef["books"],
					"pos_xz": _uv_to_xz(suv.x, suv.y),
					"walk_xz": _uv_to_xz(wuv.x, wuv.y),
					"ring_xz": _uv_to_xz(suv.x, suv.y),
					"click_radius": 2.0,
				})
			return Vector2(0.675, 0.625)

		_:
			# Cozy Upstairs Loft (Rowan's Workshop & guest lofts!)
			var img := _set_backdrop_image("res://assets/interiors/int-bedroom-2f.jpg")
			_add_room_perimeter_uv(0.17, 0.43, 0.74, 0.72)
			_add_wall_uv(0.262, 0.38, 0.372, 0.538) # Patchwork bed (leaves WIDE OPEN walkable corridor to green loft armchair!)
			_add_wall_uv(0.375, 0.38, 0.415, 0.485) # Glowing lamp nightstand
			_add_wall_uv(0.51, 0.38, 0.58, 0.48)    # Cast-iron woodstove
			_add_wall_uv(0.190, 0.550, 0.258, 0.665) # Compact green loft armchair collider
			_add_wall_uv(0.275, 0.626, 0.386, 0.722) # Compact adventurer map desk collider (separated from armchair!)
			_add_wall_uv(0.52, 0.65, 0.67, 0.73)    # Front chest & book table
			_add_wall_uv(0.70, 0.49, 0.84, 0.78)    # Recessed far-right stairwell
			# Exact polygon cutout of Map Desk strictly starting at wooden tabletop rim v=0.625 (zero floating floor leg-slice!)
			# Note: Front-facing Loft Green Armchair needs NO cushion cutout so BOTH seated legs & boots render cleanly on the seat!
			_add_polygon_foreground_cutout(img, [
				Vector2(0.278, 0.625), Vector2(0.386, 0.625), Vector2(0.386, 0.706),
				Vector2(0.378, 0.725), Vector2(0.268, 0.725), Vector2(0.265, 0.692),
			], 0.726, 0.95)
			_add_hearth_fire_uv(0.548, 0.416, 0.62, 1.15, "stove")
			_add_hearth_fire_uv(0.396, 0.365, 0.70, 0.30, "lantern")
			_register_chair_uv("Loft Reading Armchair", Vector2(0.232, 0.608), Vector2(0.234, 0.678), Vector2(0.292, 0.586), "down_right", 0.04, 0.95)
			_register_chair_uv("Map Desk Chair", Vector2(0.332, 0.602), Vector2(0.332, 0.716), Vector2(0.402, 0.602), "down", 0.04, 0.90)

			_register_stairs_uv(0.74, 0.50, 0.67, 0.50, false)
			if int_id == "sunmeadow_home":
				player.interactables.append({
					"kind": "home_bed",
					"label": "Rest in Your Upstairs Bed (Full Heal & Save)",
					"pos_xz": _uv_to_xz(0.34, 0.48),
					"walk_xz": _uv_to_xz(0.43, 0.52),
					"ring_xz": _uv_to_xz(0.34, 0.48),
					"click_radius": 1.8,
				})
			return Vector2(0.66, 0.52)

func _build_starter_pedestals_uv() -> void:
	# Sheltered young Wildkin standing naturally right on the Guildhall rug/floor (ZERO stone pillars!)
	if GameState.starter_chosen:
		return
	var starters := [
		{"id": "bramblet", "name": "Bramblet", "type": "Grass", "uv": Vector2(0.425, 0.565), "color": Color(0.32, 0.84, 0.36)},
		{"id": "blazeling", "name": "Blazeling", "type": "Fire", "uv": Vector2(0.500, 0.565), "color": Color(1.0, 0.45, 0.20)},
		{"id": "finspark", "name": "Finspark", "type": "Water", "uv": Vector2(0.575, 0.565), "color": Color(0.24, 0.78, 1.0)},
	]
	for st in starters:
		var uv: Vector2 = st["uv"]
		var wpos := _uv_to_world(uv.x, uv.y)
		var xz := Vector2(wpos.x, wpos.z)
		var pnode := Node3D.new()
		pnode.position = wpos
		pnode.scale = Vector3.ONE * INTERIOR_PEDESTAL_SCALE
		_room_root.add_child(pnode)

		# Soft grounded contact shadow right under each Wildkin's feet on the Guildhall rug!
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(0.86, 0.44)
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		smat.albedo_color = Color(0.18, 0.14, 0.10, 0.72)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.02, 0.0)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pnode.add_child(ao)

		var wk_sp := Sprite3D.new()
		var wtex := GameState.load_crisp_tex(str(GameState.SPECIES_DB[st["id"]]["sprite"]))
		if wtex != null:
			wk_sp.texture = wtex
			wk_sp.pixel_size = 1.22 / maxf(1.0, float(wtex.get_height()))
			wk_sp.centered = false
			wk_sp.offset = Vector2(-float(wtex.get_width()) * 0.5, 0.0)
		wk_sp.position = Vector3(0.0, -0.02, 0.0)
		wk_sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		wk_sp.shaded = false
		wk_sp.double_sided = true
		wk_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		wk_sp.alpha_scissor_threshold = 0.45
		wk_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var wk_mat := ShaderMaterial.new()
		wk_mat.shader = CrispCharShader
		wk_mat.set_shader_parameter("sprite_tex", wtex)
		wk_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0))
		wk_mat.set_shader_parameter("mip_bias", 0.0)
		wk_mat.set_shader_parameter("sharpen_strength", 0.40)
		wk_sp.material_override = wk_mat
		pnode.add_child(wk_sp)
		_pedestal_nodes[st["id"]] = pnode

		player.interactables.append({
			"kind": "starter_pedestal",
			"label": "Reach out to %s (%s)" % [st["name"], st["type"]],
			"pos_xz": xz, "walk_xz": xz + Vector2(0.0, 1.15), "ring_xz": xz, "click_radius": 1.25,
			"starter_data": st,
		})

func _on_interactable_clicked(target: Dictionary) -> void:
	var tk := str(target.get("kind", ""))
	if tk == "windmill_gristmill" and bool(target.get("is_quest_objective", false)):
		_mill_click_pulse = 1.0
		AudioManager.quest_objective_click()
	elif tk == "alembic_station" and bool(target.get("is_quest_objective", false)):
		_alembic_click_pulse = 1.0
		AudioManager.quest_objective_click()
	elif tk == "maren_stove" and bool(target.get("is_quest_objective", false)):
		_maren_stove_click_pulse = 1.0
		AudioManager.quest_objective_click()
	var nkey := str(target.get("npc_key", ""))
	if not nkey.is_empty() and _interior_npcs.has(nkey):
		_npc_flash_timers[nkey] = 0.50

func _face_interior_npc(npc_key: String) -> void:
	if npc_key.is_empty() or not _interior_npcs.has(npc_key):
		return
	var n: Node3D = _interior_npcs[npc_key]
	var sp := n.get_node_or_null("Sprite") as Sprite3D
	if n and sp:
		var dx := player.global_position.x - n.position.x
		var dz := player.global_position.z - n.position.z
		sp.flip_h = false
		sp.rotation_degrees.y = clampf(rad_to_deg(atan2(dx, maxf(dz, 0.35))) * 0.42, -22.0, 22.0)
		player.face_toward_xz(Vector2(n.position.x, n.position.z))

func _on_interact(target: Dictionary) -> void:
	var kind: String = str(target.get("kind", ""))
	_face_interior_npc(str(target.get("npc_key", "")))

	match kind:
		"exit_door":
			_save_living_interior_npc_states()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
			AudioManager.door_creak()
			GameState.clear_active_player()
			GameState.current_interior_id = ""
			GameState.has_saved_interior_pos = false
			GameState.saved_interior_floor = 1
			GameState.saved_facing_yaw = 0.0
			GameState.save_game()
			if is_instance_valid(GameState.cached_overworld):
				GameState.play_quick_door_fade(0.20)
				var ow := GameState.cached_overworld
				GameState.cached_overworld = null
				ow.resume_from_interior()
				queue_free()
			else:
				get_tree().change_scene_to_file(GameState.get_zone_scene_path(GameState.current_zone_id))

		"stairs_up":
			_save_living_interior_npc_states()
			AudioManager.blip()
			_load_floor(2, Vector2(-1.0, -1.0))
			hud.show_toast("Climbed up to Keeper Orin's Grand Library!" if _int_id == "orin_cottage" else "Climbed up to the 2nd floor!")

		"stairs_down":
			_save_living_interior_npc_states()
			AudioManager.blip()
			var down_uv := Vector2(0.33, 0.71)
			if _int_id == "sunmeadow_home":
				down_uv = Vector2(0.755, 0.805)
			elif _int_id in ["orin_cottage", "rowan_cottage"]:
				down_uv = Vector2(0.765, 0.635)
			_load_floor(1, down_uv)
			hud.show_toast("Walked back downstairs.")

		"rival_kael":
			_face_interior_npc_toward_player("kael")
			hud.open_dialogue(
				"Kael",
				[
					"Still can't believe Commander Vex just stepped straight out of a rift like that... and those three little Wildkin actually stood right up to him!",
					"Go ahead and reach out to whichever one calls to you, %s — all three of them walked straight over to your stone!" % GameState.player_name,
				],
				"res://assets/cutscenes/portrait-kael.png"
			)

		"aldric":
			_face_interior_npc_toward_player("aldric")
			if not GameState.starter_chosen:
				var choices: Array[Dictionary] = [
					{"label": "Bond with Bramblet (Grass)", "color": Color(0.18, 0.44, 0.22), "callback": func(): _complete_bonding("bramblet")},
					{"label": "Bond with Blazeling (Fire)", "color": Color(0.56, 0.22, 0.14), "callback": func(): _complete_bonding("blazeling")},
					{"label": "Bond with Finspark (Water)", "color": Color(0.16, 0.38, 0.62), "callback": func(): _complete_bonding("finspark")},
				]
				var aldric_lines: Array[String] = [
					"I still can't make sense of the markings on that stone, %s — it isn't in any Guild scroll I've ever seen, yet it blew Vex's Rift-Anchor clean apart." % GameState.player_name,
					"Look at Bramblet (Grass), Blazeling (Fire), and Finspark (Water) — they're completely drawn to its warmth. Step up to one of them on the rug, or choose right here which Companion you'd like to bond with!",
				]
				hud.open_dialogue(
					"Guildmaster Aldric",
					aldric_lines,
					"res://assets/sprites/portrait-aldric.png",
					choices
				)
			else:
				var aldric_post: Array[String] = []
				var hs_a := GameState.get_highland_shrine_stage()
				if hs_a >= 3:
					aldric_post = [
						"You passed the Ancient Shrine Guardian Runestag's trial and awakened the Verdant Highlands Solara Waystone?! That changes everything, %s!" % GameState.player_name,
						"Now that the Waystone is linked back to Sunmeadow, you can heal your team and travel straight between awakened Solara Waystones anytime. Next we'll push West into Mossveil Hollow and East toward Sunstone Ridge before Commander Vex rallies at the Deep Highlands Pass!",
					]
				elif hs_a == 2:
					aldric_post = [
						"Head back north into the Verdant Highlands and inspect the Ancient Solara Waystone Shrine on the western bluff, %s." % GameState.player_name,
						"Two Rune Keystones originally locked its full power — one trail runs West into Mossveil Hollow, the other East toward Sunstone Ridge. Check the Waystone pedestal with your family's crystal and see how it responds!",
					]
				elif hs_a == 1:
					hud.open_dialogue(
						"Guildmaster Aldric",
						[
							"Hold everything — you drove Vex's scouts out of their camp in the Verdant Highlands AND recovered their Field Ledger?! Let me see those notes, %s!" % GameState.player_name,
							"By Solara... \"the ancient shrine across the steaming turquoise springs hums at the exact harmonic frequency recorded near Sunmeadow.\" That explains why Vex's scouts are combing the whole northern road looking for a crystal!",
							"That stone structure across the springs isn't just a ruin — it's an Ancient Solara Waystone Shrine! Generations ago, its two Rune Keystones were split up and hidden down the West and East trails branching off the Verdant Highlands so nobody could abuse its elemental power.",
							"That's why Vex's siphon pylons bounced right off its ward — and why his scouts are fanning out West toward Mossveil Hollow and East toward Sunstone Ridge! Head back to the Verdant Highlands and inspect the Waystone Pedestal on that shrine table with your family's crystal before Vex beats us to it!"
						],
						"res://assets/sprites/portrait-aldric.png",
						[],
						func():
							GameState.flags["highland_shrine_stage"] = 2
							GameState.save_game()
							GameState.state_changed.emit()
							hud.show_toast("New Quest: The Solara Waystone Shrine! Inspect the Waystone Pedestal in the Verdant Highlands!")
					)
					return
				elif GameState.get_mina_pass_stage() >= 3:
					aldric_post = [
						"You backed up Ranger Mina and drove Vex's cloaked scouts out of the Verdant Highlands?! Outstanding work, %s!" % GameState.player_name,
						"Mina sent word that they left an open Field Ledger on their research table at the East Cliff camp — go take a close look at it and bring back whatever you find!",
					]
				elif GameState.get_mina_pass_stage() == 2:
					aldric_post = [
						"Huntsman Dain already sent Ranger Mina north through the archway into the Verdant Highlands? Hurry up Whispering Timberland and back her up, %s — Syndicate scouts never travel unarmed!" % GameState.player_name,
					]
				elif bool(GameState.flags.get("checked_hunters_camp_r1", false)):
					aldric_post = [
						"A charred Syndicate prism casing — and a tall silver-bearded traveler asking about an old stone near Whispering Pond? Hmm...",
						"Train up %s and your team of Wildkin, %s, then let Huntsman Dain know when you're ready to send Ranger Mina ahead toward the Northern Pass." % [GameState.SPECIES_DB[GameState.starter_species]["name"], GameState.player_name],
					]
				elif bool(GameState.flags.get("warned_bram_r1", false)):
					aldric_post = [
						"Glad you reached Trailwarden Bram in Whispering Timberland! Follow his lead up to the northeast Hunters' Camp and see what Huntsman Dain and Scout Kestrel spotted.",
						"And keep that stone tucked safely out of sight — the less Vex's scouts suspect, the better.",
					]
				else:
					aldric_post = [
						"You and %s already share a remarkable bond, %s! Take your time training in the meadow tall grass and gearing up around Sunmeadow first." % [GameState.SPECIES_DB[GameState.starter_species]["name"], GameState.player_name],
						"Once you feel ready, head north into Whispering Timberland and warn Trailwarden Bram that Commander Vex's scouts are watching the valley roads.",
					]
				var aldric_btns: Array[Dictionary] = [
					{
						"label": "Guild Bond Crystal Supply",
						"color": Color(0.16, 0.38, 0.58),
						"callback": func(): hud.open_shop_modal("Warden's Guild Bond Crystals", ["aether_prism", "fine_bond_crystal", "radiant_bond_crystal", "sovereign_bond_crystal"]),
					},
				]
				hud.open_dialogue(
					"Guildmaster Aldric",
					aldric_post,
					"res://assets/sprites/portrait-aldric.png",
					aldric_btns
				)

		"starter_pedestal":
			if GameState.starter_chosen:
				hud.show_toast("You have already bonded with your Wildkin Companion!")
				return
			var st: Dictionary = target["starter_data"]
			var sp_id: String = str(st["id"])
			hud.open_dialogue(
				"Sheltered Wildkin — %s (%s)" % [st["name"], st["type"]],
				["%s looks up at you with bright, fearless eyes — drawn to the gentle warmth of the stone in your pocket. Reach out and bond with %s?" % [st["name"], st["name"]]],
				str(GameState.SPECIES_DB[sp_id]["sprite"]),
				[{"label": "Reach out to %s" % st["name"], "color": Color(0.20, 0.46, 0.24), "callback": func(): _complete_bonding(sp_id)}]
			)

		"healer":
			_face_interior_npc_toward_player("mira")
			if GameState.party.is_empty():
				hud.open_dialogue(
					"Healer Mira",
					[
						"Welcome to Sanctuary Lodge, %s! Did you hear that commotion over at the Warden's Guildhall?" % GameState.player_name,
						"You should check on Guildmaster Aldric across the square right away! Once you have a Wildkin Companion traveling with you, bring them back here anytime and I'll heal your party for free.",
					],
					"res://assets/sprites/npc_hd2d/npc-healer-mira.png"
				)
			else:
				_play_healer_mira_heal_sequence()

		"shop":
			var skey := str(target.get("npc_key", ""))
			if not skey.is_empty():
				_face_interior_npc_toward_player(skey)
			var stock_arr: Array[String] = []
			for s in target["stock"]:
				stock_arr.append(str(s))
			hud.open_shop_modal(str(target["shop_title"]), stock_arr)

		"barn_martha":
			_face_interior_npc_toward_player("martha")
			hud.open_dialogue(
				"Barn Keeper Martha",
				[
					"Morning, %s! Daisy, Buttercup, Clover, and Maple gave us a rich milking at dawn, and Milo just brought in fresh speckled eggs from the yard hens." % GameState.player_name,
					"Need Fresh Farm Milk, Sunmeadow Farm Eggs, Thick Barn Cream, or Aged Cheddar for Grandma Maren's hearth recipes? I keep a cool crate right here in the barn!",
					"Oh, and if you spot Barley loafing out by the barn yard, go give the old boy a pat — he'll roll right over for a belly rub!",
				],
				"res://assets/sprites/npc_hd2d/npc-barn-martha.png",
				[
					{
						"label": "Browse Martha's Dairy & Eggs",
						"color": Color(0.20, 0.48, 0.26),
						"callback": func(): hud.open_shop_modal("Barn Keeper Martha's Dairy & Eggs", ["fresh_milk", "farm_eggs", "farmstead_cream", "aged_cheddar"]),
					},
				]
			)

		"keeper_orin":
			_face_interior_npc_toward_player("host")
			_open_keeper_orin_dialogue()

		"miller_pip":
			_face_interior_npc_toward_player("host")
			_open_miller_pip_dialogue()

		"orin_bookcase":
			if player != null and player.has_method("face_toward_xz"):
				player.face_toward_xz(_uv_to_xz(0.060, 0.592))
			AudioManager.confirm()
			hud.open_bookcase_modal("Keeper Orin's Lore Bookcase", ["chronicles_of_solara", "wildkin_field_compendium"])

		"orin_library_shelf":
			if not bool(GameState.flags.get("orin_library_unlocked", false)):
				AudioManager.blip()
				hud.open_dialogue(
					str(target.get("shelf_title", "Orin's Grand Library")),
					[
						"These antique volumes belong to Keeper Orin's private upstairs skill archive.",
						"Complete a Rare Book Bounty for Keeper Orin downstairs first — once he trusts you as a fellow collector, he'll grant you full access to read every skill tome up here (+1,000 XP each)!",
					]
				)
			else:
				AudioManager.confirm()
				var s_books: Array[String] = []
				for b_raw in target.get("books", []):
					s_books.append(str(b_raw))
				hud.open_bookcase_modal(str(target.get("shelf_title", "Orin's Grand Library")), s_books)

		"storage_chest":
			AudioManager.confirm()
			hud.open_storage_chest_modal(false)

		"parents_bed":
			AudioManager.blip()
			hud.show_toast("That's Clara and Harlan's bed! Head upstairs to your own bedroom to rest.")

		"kael_bed":
			AudioManager.blip()
			hud.show_toast("That's Kael's bed — your own room is right through the walkway to the left!")

		"kael_desk":
			hud.open_dialogue(
				"Kael's Study Desk",
				[
					"Kael's leather-bound travel journal sits open beside a flickering brass candle, packed with hand-drawn maps of Whispering Timberland and notes about Wildkin types.",
					"On the corner lies a scribbled note: \"Race you to the northern Waystones once we're both ready! — Kael\"",
				]
			)

		"mom_clara":
			_face_interior_npc_toward_player("clara")
			var claimed := bool(GameState.flags.get("home_desk_claimed", false))
			if not claimed:
				GameState.flags["mom_desk_hint"] = true
				GameState.flags["home_desk_claimed"] = true
				GameState.add_item("parents_letter", 1)
				GameState.gold += 100
				GameState.add_item("herb_tonic", 3)
				GameState.add_item("crisp_sunapple", 2)
				GameState.unlock_book("parents_letter")
				GameState.save_game()
				GameState.state_changed.emit()
				if _home_desk_ring != null and is_instance_valid(_home_desk_ring):
					_home_desk_ring.queue_free()
					_home_desk_ring = null
				AudioManager.capture_success()
				hud.open_dialogue(
					"Clara (Mom)",
					[
						"Oh, %s... look at you and Kael, both eighteen and finally earning your Bonding Rite. I'd be lying if I said I wasn't a little misty-eyed seeing my two boys ready to walk Solara's roads on your own." % GameState.player_name,
						"When your parents left on that journey all those years ago and trusted Harlan and me to raise you alongside Kael, they made us promise one very special thing: not to give you this until the day you earned your Bonding Rite and were ready to set out.",
						"We kept it locked away safe for you all these years, just like they asked. Here — it's finally yours:\n• Mom & Dad's Sealed Letter\n• +100 Gold travel pouch from Mom & Dad\n• 3× Herb Tonic & 2× Crisp Sunapple for the road!",
						"And remember — you're always welcome home whenever you need! Your bed and storage chest are right upstairs anytime you want a rest or a place to stash extra gear.",
					],
					"res://assets/sprites/npc_hd2d/npc-mom-clara.png",
					[
						{"label": "Open Mom & Dad's Sealed Letter", "color": Color(0.46, 0.30, 0.12), "callback": func(): hud.open_book_reader("parents_letter")},
					]
				)
			else:
				hud.open_dialogue(
					"Clara (Mom)",
					[
						"Your parents made Harlan and me promise not to give you that sealed letter or their keepsake pouch until the day you earned your Bonding Rite, %s — and we kept our word. Seeing you hold it today alongside that heirloom crystal makes my heart so full." % GameState.player_name,
						"Your bed and your storage chest are always waiting upstairs whenever you need a warm rest or a safe place to keep your things!",
					],
					"res://assets/sprites/npc_hd2d/npc-mom-clara.png",
					[
						{"label": "Re-Read Mom & Dad's Letter", "color": Color(0.46, 0.30, 0.12), "callback": func(): hud.open_book_reader("parents_letter")},
					]
				)

		"dad_harlan":
			_face_interior_npc_toward_player("harlan")
			var h_claimed := bool(GameState.flags.get("home_desk_claimed", false))
			var h_mid := "Your parents made us promise not to hand over their sealed letter and travel pouch until the day you earned your Bonding Rite and set out on your own — so we kept them locked away safe all these years until today." if h_claimed else "Your parents asked Clara and me to keep a sealed letter and a pouch of travel supplies safe until the day you earned your Bonding Rite — go talk to Clara, she's been holding onto it for your send-off today!"
			hud.open_dialogue(
				"Harlan (Dad)",
				[
					"Hard to believe both you and Kael are eighteen already, %s. Feels like only yesterday your parents asked Clara and me to watch over you while they chased that trail past the northern Waystones." % GameState.player_name,
					h_mid,
					"You've been a son to us every single day since — and Kael's got the best brother a guy could ask for. Your bed and storage chest upstairs are always here whenever you need a warm rest or a safe place to stash extra gear!",
				],
				"res://assets/sprites/npc_hd2d/npc-dad-harlan.png"
			)

		"home_desk":
			if bool(GameState.flags.get("home_desk_claimed", false)):
				hud.open_dialogue(
					"Your Bedroom Study Desk",
					["Your travel map and quill sit neatly on your desk. Would you like to re-read Mom & Dad's Sealed Letter?"],
					"",
					[
						{"label": "Read Mom & Dad's Letter", "color": Color(0.46, 0.30, 0.12), "callback": func(): hud.open_book_reader("parents_letter")},
					]
				)
			else:
				hud.open_dialogue(
					"Your Bedroom Study Desk",
					["Your travel map, inkwell, and Warden sketches sit neatly arranged on your desk. Clara and Harlan are waiting downstairs to see you off for your Bonding Rite!"]
				)

		"maren_stove":
			var m_stg := int(GameState.flags.get("maren_cook_stage", 0))
			if m_stg <= 0 and not GameState.is_skill_unlocked("cooking"):
				hud.show_toast("Talk to Grandma Maren right beside the stove first to begin her Cooking lesson!")
			else:
				# Always step ALL the way up to the oven door before cooking (grid padding & arrival radius used to stop us ~2m back!)
				var kneel_xz := _maren_stove_kneel_xz()
				var p_now := Vector2(player.global_position.x, player.global_position.z)
				if p_now.distance_to(kneel_xz) > 0.30 and _stove_approach_tries < 2:
					_stove_approach_tries += 1
					player.set("_path_waypoints", [Vector3(kneel_xz.x, 0.08, kneel_xz.y)] as Array[Vector3])
					player.set("_has_click_target", true)
					player.set("_pending_interact", target)
					return
				_stove_approach_tries = 0
				player.global_position = Vector3(kneel_xz.x, player.global_position.y, kneel_xz.y)
				player.velocity = Vector3.ZERO
				var stove_xz := _maren_stove_door_xz()
				if player.has_method("face_toward_xz"):
					player.face_toward_xz(stove_xz)
				hud.open_cooking_modal({
					"fire_id": "maren_hearth_stove",
					"title": "Grandma Maren's Hearth Cookstove",
					"station_bonus": 0.12,
					"fuel_bonus": 0.0,
					"speed_mult": 1.10,
					"can_stoke": false,
					"is_permanent": true,
					"burn_left_s": -1.0,
					"pos_xz": stove_xz,
				})

		"grandma_maren":
			_face_interior_npc_toward_player("host")
			_open_grandma_maren_dialogue()

		"herbalist_fern":
			_face_interior_npc_toward_player("host")
			_open_herbalist_fern_dialogue()

		"home_bed":
			AudioManager.heal()
			if GameState.party.is_empty():
				GameState.save_game()
				hud.show_toast("Rested warmly in your cozy bed — your adventure has been saved!")
			else:
				AudioManager.heal()
				GameState.heal_party_full()
				GameState.save_game()
				hud.show_toast("Rested warmly in your cozy bed — your Wildkin are fully healed and your adventure is saved!")

		"windmill_gristmill":
			var pip_stg := int(GameState.flags.get("pip_mill_stage", 0))
			var mill_ready := pip_stg >= 4
			var w_lines: Array[String] = []
			var w_btns: Array[Dictionary] = []
			if not mill_ready:
				if pip_stg == 3:
					w_lines = [
						"The Stone Gristmill's drive pin sits snug and solid in the oak shaft, ready to grind fresh flour as soon as Miller Pip gives the word.",
						"Head back to Miller Pip inside Miller Pip's Cottage across the river to finish the quest and unlock free milling!",
					]
				elif pip_stg == 2 and GameState.get_item_qty("oak_mill_pin") >= 1:
					w_lines = [
						"The heavy stone gristmill sits uncoupled beneath the wooden crown gears — the old drive pin sheared clean out of the main oak shaft.",
						"Carpenter Rowan's hand-turned Seasoned Oak Mill Pin is an exact match!",
					]
					w_btns.append({
						"label": "Fit Seasoned Oak Mill Pin & Repair Gristmill",
						"color": Color(0.20, 0.50, 0.24),
						"callback": func():
							if not GameState.consume_item("oak_mill_pin", 1):
								return
							GameState.flags["pip_mill_stage"] = 3
							GameState.save_game()
							GameState.state_changed.emit()
							AudioManager.capture_success()
							_sync_indoor_windmill_quest_highlight()
							_spawn_indoor_flour_puff()
							hud.show_toast("Stone Gristmill Repaired! Return to Miller Pip across the river to complete the quest and unlock free milling!")
					})
				elif pip_stg == 1:
					w_lines = [
						"The Stone Gristmill's wooden axle is jammed — its drive pin sheared clean off!",
						"Speak with Carpenter Rowan right outside his Timber Shed just west of the Windmill to get a Seasoned Oak Mill Pin.",
					]
				else:
					w_lines = [
						"The towering Stone Gristmill inside Sunmeadow Windmill is jammed and won't grind wheat.",
						"Talk to Miller Pip inside Miller Pip's Cottage across the river — he owns the mill and needs a hand repairing it!",
					]
				hud.open_dialogue("Stone Gristmill", w_lines, "", w_btns)
			else:
				var wheat_qty := GameState.get_item_qty("golden_wheat")
				w_lines = [
					"The massive twin millstones hum smoothly beneath the spinning crown gears, grinding Golden Wheat into fresh Milled Wheat Flour (~2.8s per sheaf).",
				]
				if wheat_qty > 0:
					w_lines.append("You have %d× Golden Wheat in your pack! Pour it into the wooden grain hopper to mill fresh flour for free." % wheat_qty)
					w_btns.append({"label": "Mill 1× Golden Wheat", "color": Color(0.24, 0.50, 0.24), "callback": func(): _start_indoor_milling(1)})
					if wheat_qty > 5:
						w_btns.append({"label": "Mill 5× Golden Wheat", "color": Color(0.28, 0.44, 0.56), "callback": func(): _start_indoor_milling(5)})
					if wheat_qty >= 2:
						w_btns.append({"label": "Mill All (%d×) Wheat" % wheat_qty, "color": Color(0.56, 0.38, 0.14), "callback": func(): _start_indoor_milling(wheat_qty)})
				else:
					w_lines.append("Bring Golden Wheat from Miller Pip's Cottage across the river to grind fresh Milled Wheat Flour here anytime!")
				hud.open_dialogue("Stone Gristmill", w_lines, "", w_btns)

		"alembic_station":
			if player != null and is_instance_valid(player):
				player.face_toward_xz(_indoor_alembic_pos_xz)
			AudioManager.confirm()
			hud.open_alchemy_modal(true)

		"vespera_host":
			_face_interior_npc_toward_player("host")
			var vst := int(GameState.flags.get("vespera_alchemy_stage", 0))
			var v_port := "res://assets/sprites/npc_hd2d/npc-alchemist-vespera.png"
			var v_shop_btn := {
				"label": "Browse Vespera's Apothecary & Sell Potions",
				"color": Color(0.42, 0.22, 0.58),
				"callback": func(): hud.open_shop_modal("Apothecary Vespera's Alchemy Market", [
					"alchemy_antidote_vial", "alchemy_cooling_salve", "alchemy_brawler_tonic",
					"alchemy_calm_scent", "wooden_bucket"
				]),
			}
			var v_brew_btn := {
				"label": "Walk to Brass Alembic (+10% XP)",
				"color": Color(0.24, 0.46, 0.38),
				"callback": func(): _walk_to_alembic_station(),
			}
			if vst == 0:
				hud.play_cutscene("vespera_alchemy_intro", func():
					GameState.flags["vespera_alchemy_stage"] = 1
					if GameState.get_item_qty("silvermint_leaf") < 1:
						GameState.add_item("silvermint_leaf", 2)
					if GameState.get_item_qty("water_bucket") < 1:
						GameState.add_item("water_bucket", 1)
					GameState.save_game()
					GameState.state_changed.emit()
					_sync_vespera_head_marker()
					_sync_indoor_alembic_quest_highlight()
					AudioManager.item_received()
					hud.show_toast("Alchemy Trial Started! Click the glowing Brass Alembic Workbench on the right to brew 1 Antidote Vial!")
				)
			elif vst == 1:
				var topped := false
				if GameState.get_item_qty("silvermint_leaf") < 1:
					GameState.add_item("silvermint_leaf", 1)
					topped = true
				if GameState.get_item_qty("water_bucket") < 1:
					GameState.add_item("water_bucket", 1)
					topped = true
				if topped:
					GameState.save_game()
					GameState.state_changed.emit()
				var vlines1: Array[String] = [
					"My Brass Alembic is warm and bubbling on the right-hand workbench, %s!" % GameState.player_name,
					"Combine 1 Silvermint Leaf and 1 Bucket of Fresh Water to distill your first Antidote Vial, then bring it right back to me." + (" (I slipped a fresh sample into your pack in case you ran short!)" if topped else ""),
				]
				hud.open_dialogue("Apothecary Vespera", vlines1, v_port, [v_brew_btn])
			elif vst == 2:
				hud.play_cutscene("vespera_alchemy_complete", func():
					GameState.flags["vespera_alchemy_stage"] = 3
					GameState.flags["alchemy_unlocked"] = true
					if GameState.skills.has("alchemy"):
						GameState.skills["alchemy"]["unlocked"] = true
						GameState.skills["alchemy"]["level"] = maxi(1, int(GameState.skills["alchemy"].get("level", 1)))
					if GameState.get_item_qty("field_alembic_kit") <= 0:
						GameState.add_item("field_alembic_kit", 1)
					GameState.skill_unlocked.emit("alchemy")
					GameState.save_game()
					GameState.state_changed.emit()
					_sync_vespera_head_marker()
					AudioManager.level_up()
					hud.show_toast("ALCHEMY UNLOCKED! Starts at Lv. 1 • Received portable Field Alembic Kit!")
				)
			else:
				var alv := int(GameState.skills.get("alchemy", {}).get("level", 1))
				var vlines3: Array[String] = [
					"Welcome back to the apothecary, %s! Your Alchemy craft is at Lv.%d." % [GameState.player_name, alv],
					"Save your rare herbs, Seasoned Charcoal, Mining Gems, and Hunting Trophies — my highest elixirs turn them into battle-saving tonics and Revival Draughts!",
				]
				var vbtns3: Array[Dictionary] = [v_brew_btn, v_shop_btn]
				_maybe_inject_lv99_mastery_cape("alchemy", vlines3, vbtns3)
				hud.open_dialogue("Apothecary Vespera", vlines3, v_port, vbtns3)

		"garrick_host":
			_face_interior_npc_toward_player(str(target.get("npc_key", "host")))
			_open_garrick_daily_dialogue()

		"resident":
			_face_interior_npc_toward_player(str(target.get("npc_key", target.get("id", ""))))
			var lns: Array[String] = []
			for ln in target["lines"]:
				lns.append(str(ln))
			hud.open_dialogue(str(target["speaker"]), lns, str(target.get("portrait", "")))

func _setup_garrick_head_marker(holder: Node3D, npc_h: float) -> void:
	if holder == null:
		return
	var sp := Sprite3D.new()
	sp.name = "GarrickHeadQuestMarker"
	sp.centered = true
	sp.pixel_size = 0.0096
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.render_priority = 6
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_garrick_marker_base_y = npc_h + 1.12
	sp.position = Vector3(0.0, _garrick_marker_base_y, -0.96)
	holder.add_child(sp)
	_garrick_marker_sprite = sp
	_sync_garrick_head_marker()

func _sync_garrick_head_marker() -> void:
	if _garrick_marker_sprite == null or not is_instance_valid(_garrick_marker_sprite):
		return
	var mk := GameState.get_garrick_quest_marker()
	if mk.is_empty():
		_garrick_marker_sprite.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		_garrick_marker_sprite.visible = false
		return
	_garrick_marker_sprite.texture = tex
	_garrick_marker_sprite.visible = true

func _setup_fern_head_marker(holder: Node3D, npc_h: float) -> void:
	if holder == null:
		return
	var sp := Sprite3D.new()
	sp.name = "FernHeadQuestMarker"
	sp.centered = true
	sp.pixel_size = 0.0096
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.render_priority = 6
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fern_marker_base_y = npc_h + 1.12
	sp.position = Vector3(0.0, _fern_marker_base_y, -0.96)
	holder.add_child(sp)
	_fern_marker_sprite = sp
	_sync_fern_head_marker()

func _sync_fern_head_marker() -> void:
	if _fern_marker_sprite == null or not is_instance_valid(_fern_marker_sprite):
		return
	var mk := GameState.get_fern_quest_marker()
	if mk.is_empty():
		_fern_marker_sprite.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		_fern_marker_sprite.visible = false
		return
	_fern_marker_sprite.texture = tex
	_fern_marker_sprite.visible = true

func _setup_maren_head_marker(holder: Node3D, npc_h: float) -> void:
	if holder == null:
		return
	var sp := Sprite3D.new()
	sp.name = "MarenHeadQuestMarker"
	sp.centered = true
	sp.pixel_size = 0.0096
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.render_priority = 6
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_maren_marker_base_y = npc_h + 1.12
	sp.position = Vector3(0.0, _maren_marker_base_y, -0.96)
	holder.add_child(sp)
	_maren_marker_sprite = sp
	_sync_maren_head_marker()

func _sync_maren_head_marker() -> void:
	if _maren_marker_sprite == null or not is_instance_valid(_maren_marker_sprite):
		return
	var mk := GameState.get_maren_quest_marker()
	if mk.is_empty():
		_maren_marker_sprite.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		_maren_marker_sprite.visible = false
		return
	_maren_marker_sprite.texture = tex
	_maren_marker_sprite.visible = true

static var _interior_ribbon_tex: ImageTexture = null

static func _get_interior_ribbon_tex() -> ImageTexture:
	if _interior_ribbon_tex != null:
		return _interior_ribbon_tex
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
	# Subtle gold diamond studs flanking the ribbon
	for cx in [34, w - 35]:
		var cy := h / 2
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				if abs(dx) + abs(dy) <= 5:
					img.set_pixel(cx + dx, cy + dy, Color(0.98, 0.84, 0.44, 0.96))
	_interior_ribbon_tex = ImageTexture.create_from_image(img)
	return _interior_ribbon_tex

func _attach_interior_role_tag(holder: Node3D, npc_name: String, role_sub: String, y_height: float) -> void:
	if holder == null:
		return
	var root_t := Node3D.new()
	root_t.name = "InteriorRoleTag"
	root_t.position = Vector3(0.0, y_height + 0.56, -0.45)
	holder.add_child(root_t)

	var max_chars := maxi(npc_name.length(), role_sub.length() + 4)
	var world_w := clampf(float(max_chars) * 0.105 + 0.76, 2.05, 3.25)
	var world_h := 0.62

	var bg := Sprite3D.new()
	bg.name = "TagRibbonBg"
	bg.texture = _get_interior_ribbon_tex()
	bg.centered = true
	bg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bg.shaded = false
	bg.no_depth_test = true
	bg.render_priority = 10
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.pixel_size = 1.0
	bg.scale = Vector3(world_w / 384.0, world_h / 96.0, 1.0)
	root_t.add_child(bg)

	var l_name := Label3D.new()
	l_name.text = npc_name
	l_name.font_size = 34
	l_name.outline_size = 7
	l_name.pixel_size = 0.0056
	l_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l_name.no_depth_test = true
	l_name.render_priority = 11
	l_name.modulate = Color(1.0, 0.97, 0.88, 0.98)
	l_name.outline_modulate = Color(0.08, 0.05, 0.02, 0.96)
	l_name.position = Vector3.ZERO
	l_name.offset = Vector2(0.0, 20.0)
	root_t.add_child(l_name)

	var l_sub := Label3D.new()
	l_sub.text = "✦ %s ✦" % role_sub
	l_sub.font_size = 24
	l_sub.outline_size = 5
	l_sub.pixel_size = 0.0052
	l_sub.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l_sub.no_depth_test = true
	l_sub.render_priority = 11
	l_sub.modulate = Color(0.98, 0.80, 0.36, 0.98)
	l_sub.outline_modulate = Color(0.08, 0.05, 0.02, 0.96)
	l_sub.position = Vector3.ZERO
	l_sub.offset = Vector2(0.0, -21.0)
	root_t.add_child(l_sub)

func _setup_orin_head_marker(holder: Node3D, npc_h: float) -> void:
	if holder == null:
		return
	var sp := Sprite3D.new()
	sp.name = "OrinHeadQuestMarker"
	sp.centered = true
	sp.pixel_size = 0.0096
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.render_priority = 6
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orin_marker_base_y = npc_h + 1.12
	sp.position = Vector3(0.0, _orin_marker_base_y, -0.96)
	holder.add_child(sp)
	_orin_marker_sprite = sp
	_sync_orin_head_marker()

func _sync_orin_head_marker() -> void:
	if _orin_marker_sprite == null or not is_instance_valid(_orin_marker_sprite):
		return
	var mk := GameState.get_orin_quest_marker()
	if mk.is_empty():
		_orin_marker_sprite.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		_orin_marker_sprite.visible = false
		return
	_orin_marker_sprite.texture = tex
	_orin_marker_sprite.visible = true

func _open_keeper_orin_dialogue() -> void:
	var portrait := "res://assets/sprites/npc_hd2d/npc-keeper-orin.png"
	var ds := GameState.get_orin_daily_book_status()
	var st := str(ds.get("state", "cooldown"))
	var lines: Array[String] = []
	var btns: Array[Dictionary] = []

	# Count any rare collectible books the player currently carries in their Bag!
	var owned_books: Array[String] = []
	for bid in GameState.RARE_COLLECTIBLE_BOOK_IDS:
		if GameState.get_item_qty(bid) > 0:
			owned_books.append(bid)

	match st:
		"available":
			var req_title := str(ds["title"])
			var bounty := int(ds["bounty"])
			var lib_open := bool(GameState.flags.get("orin_library_unlocked", false))
			lines = [
				"Welcome to my library, %s! I keep a couple of introductory volumes on my downstairs shelf here — though the true heart of my rare collection fills the Grand Library upstairs." % GameState.player_name,
				("Today I'm searching for a rare copy of \"%s\"! They're not easy to come by — travelers sometimes uncover one after beating a wild Wildkin, hunting in the woods, or even shaking one loose while felling a tree. Bring it to me for a %d Gold Bounty" % [req_title, bounty]) + (" — and I'll also open my upstairs Skill Library to you (+1,000 XP per skill tome)!" if not lib_open else "!"),
			]
			btns.append({
				"label": "Accept Book Bounty: %s (+%d G)" % [req_title, bounty],
				"color": Color(0.24, 0.36, 0.56),
				"callback": func():
					var res := GameState.accept_orin_daily_book()
					if bool(res.get("ok", false)):
						AudioManager.confirm()
						hud.show_toast("Book Bounty Accepted: Find \"%s\" for Keeper Orin (+%d G)!" % [str(res["title"]), int(res["bounty"])])
			})
		"ready_turn_in":
			var req_title := str(ds["title"])
			var bounty := int(ds["bounty"])
			var will_unlock_lib := not bool(GameState.flags.get("orin_library_unlocked", false))
			lines = [
				"By the Waystones — you actually tracked down a genuine copy of \"%s\", %s!" % [req_title, GameState.player_name],
				("Deliver this volume for %d Gold, and you'll have my full blessing to climb the stairs and read every Skill Tome in my upstairs Grand Library (+1,000 XP in every skill)!" % bounty) if will_unlock_lib else ("Deliver this volume for today's %d Gold Collector's Bounty — and remember my upstairs Skill Library is always open to you!" % bounty),
			]
			btns.append({
				"label": "Deliver \"%s\" (+%d G%s)" % [req_title, bounty, " & Unlock Upstairs Library!" if will_unlock_lib else " Bounty"],
				"color": Color(0.20, 0.48, 0.24),
				"callback": func():
					var res := GameState.complete_orin_daily_book()
					if bool(res.get("ok", false)):
						AudioManager.capture_success()
						if bool(res.get("first_library_unlock", false)):
							hud.show_toast("Collector's Bounty Complete! +%d Gold & Keeper Orin's Upstairs Skill Library UNLOCKED!" % int(res["gold"]))
						else:
							hud.show_toast("Collector's Bounty Complete! Delivered \"%s\" for +%d Gold!" % [str(res["title"]), int(res["gold"])])
			})
		"in_progress":
			var req_title := str(ds["title"])
			var bounty := int(ds["bounty"])
			lines = [
				"Still searching for \"%s\" (%d Gold Bounty), %s? Rare old books occasionally drop after defeating wild Wildkin, inside hunting loot bags, or even tumble right out of a tree while woodcutting!" % [req_title, bounty, GameState.player_name],
				"Once you bring me that volume, I'll gladly pay your bounty and open my upstairs Grand Library shelves for you to study!" if not bool(GameState.flags.get("orin_library_unlocked", false)) else "Remember, my upstairs Grand Library is always open whenever you'd like to study any unread skill tomes!",
			]
		_:
			var rem_txt := GameState.format_cooldown_hm(int(ds.get("cooldown_s", 0)))
			lines = [
				"My shelves are richer thanks to you, %s! Check back in %s and I'll have a new Rare Book Bounty ready." % [GameState.player_name, rem_txt],
				"In the meantime, feel free to climb upstairs and read any of the Skill Tomes in my Grand Library, or sell me any spare rare volumes you uncover!",
			]

	if not owned_books.is_empty():
		btns.append({
			"label": "Sell Rare Books to Keeper Orin (%d in Bag)" % owned_books.size(),
			"color": Color(0.52, 0.36, 0.14),
			"callback": func(): hud.open_shop_modal("Keeper Orin's Rare Book Archive", [], "sell"),
		})

	hud.open_dialogue("Keeper Orin", lines, portrait, btns)

func _setup_pip_head_marker(holder: Node3D, npc_h: float) -> void:
	if holder == null:
		return
	var sp := Sprite3D.new()
	sp.name = "PipHeadQuestMarker"
	sp.centered = true
	sp.pixel_size = 0.0096
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.render_priority = 6
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pip_marker_base_y = npc_h + 1.48
	sp.position = Vector3(0.0, _pip_marker_base_y, -0.96)
	holder.add_child(sp)
	_pip_marker_sprite = sp
	_sync_pip_head_marker()

func _sync_pip_head_marker() -> void:
	if _pip_marker_sprite == null or not is_instance_valid(_pip_marker_sprite):
		return
	var mk := GameState.get_pip_quest_marker()
	if mk.is_empty():
		_pip_marker_sprite.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		_pip_marker_sprite.visible = false
		return
	_pip_marker_sprite.texture = tex
	_pip_marker_sprite.visible = true

func _open_miller_pip_dialogue() -> void:
	var portrait := "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png"
	var stg := int(GameState.flags.get("pip_mill_stage", 0))
	var shop_btn := {
		"label": "Browse Pip's Mill & Pantry",
		"color": Color(0.20, 0.48, 0.26),
		"callback": func(): hud.open_shop_modal("Miller Pip's Mill & Pantry", ["golden_wheat", "wheat_flour", "wild_oats", "fresh_butter", "wildflower_honey", "hearth_spices"]),
	}
	var lines: Array[String] = []
	var btns: Array[Dictionary] = []
	match stg:
		0:
			lines = [
				"Morning, %s! Smell that fresh grain? I've got valley oats, churned butter, honey, and Golden Wheat ready on the shelves." % GameState.player_name,
				"Though I'm in a bit of a bind — the main oak drive pin on the Sunmeadow Windmill across the river sheared clean off yesterday! The sails still turn in the breeze, but the stone hopper's jammed until it's replaced.",
				"If you'd fetch a fresh Seasoned Oak Mill Pin from Carpenter Rowan down by his Timber Shed and fit it into the Windmill hopper for me, you can use my Windmill to grind your own wheat into flour for free anytime!",
			]
			btns.append({
				"label": "Accept Quest: The Jammed Millstone",
				"color": Color(0.54, 0.36, 0.14),
				"callback": func():
					GameState.flags["pip_mill_stage"] = 1
					GameState.save_game()
					GameState.state_changed.emit()
					AudioManager.confirm()
					hud.show_toast("Quest Started: The Jammed Millstone — Ask Carpenter Rowan by the Timber Shed for a Seasoned Oak Mill Pin!")
			})
		1:
			lines = [
				"Carpenter Rowan works right outside his Timber Shed across the southeast river bridge, %s — just west of the Windmill." % GameState.player_name,
				"Ask him for a Seasoned Oak Mill Pin, then slot it straight into the Sunmeadow Windmill hopper to unjam the millstone!",
			]
		2:
			lines = [
				"Oh, beauty! That Seasoned Oak Mill Pin from Rowan looks sturdy enough to last twenty winters!",
				"Head right back to the Sunmeadow Windmill on the southeast bluff and click the hopper door to fit that pin in place — then swing back here to let me know she's humming again!",
			]
		3:
			lines = [
				"I heard the old millstone hum all the way across the river, %s! Smooth as butter again — you're a lifesaver!" % GameState.player_name,
				"A deal's a deal: you've got free run of the Sunmeadow Windmill anytime you want to grind Golden Wheat into fresh Milled Wheat Flour. Take these 5 sheaves of Golden Wheat on the house to try it out!",
			]
			btns.append({
				"label": "Complete Quest (+5× Golden Wheat & Free Milling!)",
				"color": Color(0.20, 0.50, 0.24),
				"callback": func():
					if not GameState.can_add_item("golden_wheat", 5):
						hud.show_toast("Make room for 1 bag slot first to receive Miller Pip's 5× Golden Wheat reward!")
						return
					GameState.flags["pip_mill_stage"] = 4
					GameState.flags["windmill_unlocked"] = true
					GameState.add_item("golden_wheat", 5)
					GameState.save_game()
					GameState.state_changed.emit()
					AudioManager.capture_success()
					hud.show_toast("Quest Complete: The Jammed Millstone! +5× Golden Wheat & Free Windmill Milling Unlocked!")
			})
		_:
			lines = [
				"Thanks again for fixing up the Windmill, %s! Every sack of flour's been silky smooth since you slotted Rowan's oak pin in." % GameState.player_name,
				"Need Golden Wheat, Wild Oats, Hearth Spices, or Fresh Butter? Browse my Pantry anytime — and feel free to grind your own wheat at the Windmill whenever you like!",
			]
	btns.append(shop_btn)
	hud.open_dialogue("Miller Pip", lines, portrait, btns)

func _setup_vespera_head_marker(holder: Node3D, npc_h: float) -> void:
	if holder == null:
		return
	var sp := Sprite3D.new()
	sp.name = "VesperaHeadMarker"
	sp.centered = true
	sp.pixel_size = 0.0096
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = false
	sp.render_priority = 6
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vespera_marker_base_y = npc_h + 1.05
	sp.position = Vector3(0.0, _vespera_marker_base_y, -0.12)
	holder.add_child(sp)
	_vespera_marker_sprite = sp
	_sync_vespera_head_marker()

func _sync_vespera_head_marker() -> void:
	if _vespera_marker_sprite == null or not is_instance_valid(_vespera_marker_sprite):
		return
	var vst := int(GameState.flags.get("vespera_alchemy_stage", 0))
	var mk := ""
	if not GameState.is_skill_unlocked("alchemy"):
		if vst == 0:
			mk = "gold_exclaim"
		elif vst == 1:
			mk = "silver_question"
		elif vst == 2:
			mk = "gold_question"
	if mk.is_empty():
		_vespera_marker_sprite.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		_vespera_marker_sprite.visible = false
		return
	_vespera_marker_sprite.texture = tex
	_vespera_marker_sprite.visible = true

func _setup_aldric_head_marker(holder: Node3D, npc_h: float) -> void:
	if holder == null:
		return
	var sp := Sprite3D.new()
	sp.name = "AldricHeadMarker"
	sp.centered = true
	sp.pixel_size = 0.0086
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = true
	sp.render_priority = 12
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Sit cleanly between Aldric's nameplate and the top HUD bar with zero overlap!
	_aldric_marker_base_y = npc_h + 1.54
	sp.position = Vector3(0.0, _aldric_marker_base_y, -0.45)
	holder.add_child(sp)
	_aldric_marker_sprite = sp
	_sync_aldric_head_marker()

func _sync_aldric_head_marker() -> void:
	if _aldric_marker_sprite == null or not is_instance_valid(_aldric_marker_sprite):
		return
	var mk := ""
	if not GameState.starter_chosen:
		mk = "gold_exclaim"
	elif GameState.get_highland_shrine_stage() == 1:
		mk = "gold_question"
	else:
		# Future-proof: if any active/tracked quest targets Guildmaster Aldric, always display a gold '?'!
		var tq: Dictionary = GameState.get_tracked_quest() if GameState.has_method("get_tracked_quest") else {}
		var tt: Dictionary = tq.get("track_target", {}) if tq is Dictionary else {}
		if str(tt.get("interior", "")) == "wayfarer_lab" and str(tt.get("interact_kind", "")) == "aldric":
			mk = "gold_question"
	if mk.is_empty():
		_aldric_marker_sprite.visible = false
		return
	var tex := GameState.get_quest_marker_texture(mk)
	if tex == null:
		_aldric_marker_sprite.visible = false
		return
	_aldric_marker_sprite.texture = tex
	_aldric_marker_sprite.visible = true

func _sync_all_interior_markers() -> void:
	_sync_garrick_head_marker()
	_sync_fern_head_marker()
	_sync_maren_head_marker()
	_sync_orin_head_marker()
	_sync_pip_head_marker()
	_sync_vespera_head_marker()
	_sync_aldric_head_marker()
	_sync_indoor_alembic_quest_highlight()
	_sync_indoor_maren_stove_quest_highlight()

func _exit_tree() -> void:
	_save_living_interior_npc_states()
	if GameState.state_changed.is_connected(_sync_all_interior_markers):
		GameState.state_changed.disconnect(_sync_all_interior_markers)

func _open_herbalist_fern_dialogue() -> void:
	var portrait := "res://assets/sprites/npc_hd2d/npc-grocer-claire.png"
	var f_stage := int(GameState.flags.get("fern_harv_stage", 0))
	if f_stage == 0:
		hud.play_cutscene("fern_harv_intro", func():
			GameState.flags["fern_harv_stage"] = 1
			if not GameState.has_any_harvesting_sickle():
				GameState.add_item("flint_sickle", 1)
			if not GameState.is_tool_on_belt("flint_sickle"):
				GameState.assign_tool_to_belt("flint_sickle")
			GameState.active_tool_id = "flint_sickle"
			if GameState.get_item_qty("sunberries") >= 3:
				GameState.flags["fern_harv_stage"] = 2
			GameState.save_game()
			GameState.state_changed.emit()
			hud.show_toast("Borrowed Fern's Flint Sickle! Step outside and forage 3 Sunberries from Wild Berry Bushes, then return to Herbalist Fern!")
		)
		return
	if f_stage == 1 or f_stage == 2:
		if GameState.get_item_qty("sunberries") >= 3:
			GameState.consume_item("sunberries", 3)
			hud.play_cutscene("fern_harv_complete", func():
				GameState.flags["fern_harv_stage"] = 3
				GameState.flags["harvesting_unlocked"] = true
				GameState.skills["harvesting"]["unlocked"] = true
				GameState.skills["harvesting"]["level"] = maxi(1, int(GameState.skills["harvesting"].get("level", 1)))
				if not GameState.has_any_harvesting_sickle():
					GameState.add_item("flint_sickle", 1)
				GameState.gold += 45
				GameState.save_game()
				GameState.state_changed.emit()
				AudioManager.capture_success()
				hud.show_toast("HARVESTING UNLOCKED! Kept your Flint Sickle & earned +45 Gold — Harvesting starts at Lv. 1 and Daily Foraging Orders are open!")
			)
		else:
			var refill_note := ""
			if not GameState.has_any_harvesting_sickle():
				GameState.add_item("flint_sickle", 1)
				if not GameState.is_tool_on_belt("flint_sickle"):
					GameState.assign_tool_to_belt("flint_sickle")
				GameState.save_game()
				GameState.state_changed.emit()
				refill_note = " I tucked a spare Flint Sickle right into your bag!"
			var have_b := GameState.get_item_qty("sunberries")
			hud.open_dialogue("Herbalist Fern", [
				"Step outside to any Wild Berry Bush around Sunmeadow and forage 3 Sunberries with that Flint Sickle (%d / 3 gathered).%s" % [mini(3, have_b), refill_note],
				"Bring them right back inside and I'll sign off on your Harvesting craft — and let you keep the sickle for good!",
			], portrait)
		return

	# Stage >= 3: Herbalist Fern's Daily Foraging Order!
	var ds := GameState.get_fern_daily_status()
	var st := str(ds.get("state", "cooldown"))
	var spec: Dictionary = ds["next_spec"]
	var iid := str(spec.get("item_id", "sunberries"))
	var inm := str(GameState.ITEMS_DB.get(iid, {}).get("name", iid))
	var qty := int(spec.get("qty", 6))
	var req_lvl := int(spec.get("req_lvl", 1))
	var xp_r := int(spec.get("xp", 115))
	var gold_r := int(spec.get("gold", 80))
	var have_q := int(ds.get("have_qty", 0))
	var h_lvl := int(GameState.skills.get("harvesting", {}).get("level", 1))

	match st:
		"available":
			var lines: Array[String] = [
				"Lovely to see you, %s! My drying racks are running low on fresh meadow produce today." % GameState.player_name,
				"Bring me %d %s and I'll pay you %d Gold plus +%d Harvesting XP!" % [qty, inm, gold_r, xp_r],
			]
			if h_lvl < req_lvl:
				lines.append("Heads up — those wild plants require Harvesting Lv.%d. Keep foraging easier bushes and trees first, then bring the harvest by whenever you're ready!" % req_lvl)
			var accept_cb := func():
				var res := GameState.accept_fern_daily()
				if bool(res.get("ok", false)):
					AudioManager.confirm()
					hud.show_toast("Daily Foraging Order Accepted: Gather %d %s for Herbalist Fern!" % [qty, inm])
			var f_btns: Array[Dictionary] = [
				{"label": "Accept Daily Foraging Order (%d %s)" % [qty, inm], "color": Color(0.18, 0.46, 0.24), "callback": accept_cb},
				{"label": "Maybe Later", "color": Color(0.32, 0.26, 0.20), "callback": func(): pass},
			]
			_maybe_inject_lv99_mastery_cape("harvesting", lines, f_btns)
			hud.open_dialogue("Herbalist Fern", lines, portrait, f_btns)
		"ready_turn_in":
			var turn_in_cb := func():
				var res := GameState.complete_fern_daily()
				if bool(res.get("ok", false)):
					AudioManager.capture_success()
					hud.show_toast("Daily Foraging Order Complete! Earned +%d Harvesting XP & +%d Gold!" % [int(res["xp"]), int(res["gold"])])
			var f_lines_r: Array[String] = [
				"Oh, wonderful — you brought all %d %s! Every stem is crisp and fresh." % [qty, inm],
				"Here's your %d Gold and a hearty boost to your Harvesting skill!" % gold_r,
			]
			var f_btns_r: Array[Dictionary] = [
				{"label": "Deliver %d %s (+%d XP, +%d G)" % [qty, inm, xp_r, gold_r], "color": Color(0.20, 0.48, 0.24), "callback": turn_in_cb},
				{"label": "Hold Onto Them For Now", "color": Color(0.32, 0.26, 0.20), "callback": func(): pass},
			]
			_maybe_inject_lv99_mastery_cape("harvesting", f_lines_r, f_btns_r)
			hud.open_dialogue("Herbalist Fern", f_lines_r, portrait, f_btns_r)
		"in_progress":
			var lines: Array[String] = [
				"How's the foraging coming along, %s? You've got %d of the %d %s I asked for." % [GameState.player_name, have_q, qty, inm],
			]
			if h_lvl < req_lvl:
				lines.append("Remember, those require Harvesting Lv.%d — gather lower-tier berries and apples to level up first!" % req_lvl)
			else:
				lines.append("Bring the rest back whenever your basket's full and I'll settle up with you!")
			var f_btns_p: Array[Dictionary] = []
			_maybe_inject_lv99_mastery_cape("harvesting", lines, f_btns_p)
			hud.open_dialogue("Herbalist Fern", lines, portrait, f_btns_p)
		_:
			var rem_txt := GameState.format_cooldown_hm(int(ds.get("cooldown_s", 0)))
			var f_lines_c: Array[String] = [
				"My herb baskets are brimming thanks to you, %s! Click Harvesting in your Skills tab anytime to see every plant and sickle upgrade." % GameState.player_name,
				"Stop back by in %s and I'll have a fresh Daily Foraging Order ready for you!" % rem_txt,
			]
			var f_btns_c: Array[Dictionary] = []
			_maybe_inject_lv99_mastery_cape("harvesting", f_lines_c, f_btns_c)
			hud.open_dialogue("Herbalist Fern", f_lines_c, portrait, f_btns_c)

func _open_grandma_maren_dialogue() -> void:
	var portrait := "res://assets/sprites/npc_hd2d/npc-grandma-maren.png"
	var m_stage := int(GameState.flags.get("maren_cook_stage", 0))
	if m_stage == 0:
		hud.play_cutscene("maren_cook_intro", func():
			GameState.flags["maren_cook_stage"] = 1
			for _mi in range(2):
				GameState.add_caught_fish({"species_id": "sunmeadow_minnow", "weight_lb": 0.25, "length_in": 4.2, "is_trophy": false}, false)
			if GameState.get_item_qty("cooked_minnow_skewer") >= 1:
				GameState.flags["maren_cook_stage"] = 2
			GameState.save_game()
			GameState.state_changed.emit()
			hud.show_toast("Grandma Maren gave you 2 Sunmeadow Minnows! Click her glowing Hearth Stove right behind her to cook 1 Pan-Seared Minnow Skewer!")
		)
		return
	if m_stage == 1 or m_stage == 2:
		if GameState.get_item_qty("cooked_minnow_skewer") >= 1:
			GameState.consume_item("cooked_minnow_skewer", 1)
			hud.play_cutscene("maren_cook_complete", func():
				GameState.flags["maren_cook_stage"] = 3
				GameState.flags["cooking_unlocked"] = true
				GameState.skills["cooking"]["unlocked"] = true
				GameState.skills["cooking"]["level"] = maxi(1, int(GameState.skills["cooking"].get("level", 1)))
				GameState.gold += 45
				GameState.save_game()
				GameState.state_changed.emit()
				AudioManager.capture_success()
				hud.show_toast("COOKING UNLOCKED! Earned +45 Gold — Cooking starts at Lv. 1; cook at Maren's Stove or any campfire, and take Daily Hearth Orders!")
			)
		else:
			var refill_note := ""
			if GameState.get_available_ingredient_count("sunmeadow_minnow") <= 0:
				for _mi in range(2):
					GameState.add_caught_fish({"species_id": "sunmeadow_minnow", "weight_lb": 0.25, "length_in": 4.2, "is_trophy": false}, false)
				GameState.save_game()
				GameState.state_changed.emit()
				refill_note = " Here, take two fresh Sunmeadow Minnows on the house!"
			hud.open_dialogue("Grandma Maren", [
				"Step right over to my glowing Hearth Cookstove behind me (or any lit campfire outside) and sear up 1 Pan-Seared Minnow Skewer, %s!%s" % [GameState.player_name, refill_note],
				"Bring it straight back over once it's golden brown and I'll officially sign off on your Cooking craft!",
			], portrait)
		return

	# Stage >= 3: Grandma Maren's Daily Hearth Order!
	var ds := GameState.get_maren_daily_status()
	var st := str(ds.get("state", "cooldown"))
	var spec: Dictionary = ds["next_spec"]
	var iid := str(spec.get("item_id", "cooked_minnow_skewer"))
	var inm := str(GameState.ITEMS_DB.get(iid, {}).get("name", iid))
	var qty := int(spec.get("qty", 3))
	var req_lvl := int(spec.get("req_lvl", 1))
	var xp_r := int(spec.get("xp", 120))
	var gold_r := int(spec.get("gold", 85))
	var have_q := int(ds.get("have_qty", 0))
	var c_lvl := int(GameState.skills.get("cooking", {}).get("level", 1))

	match st:
		"available":
			var lines: Array[String] = [
				"Come warm up by the oven, %s! The village folk are asking for hot trail suppers again today." % GameState.player_name,
				"Cook up %d %s on my Hearth Stove or a campfire, and I'll pay you %d Gold plus +%d Cooking XP!" % [qty, inm, gold_r, xp_r],
			]
			if c_lvl < req_lvl:
				lines.append("That recipe unlocks at Cooking Lv.%d — practice on simpler skewers and jams first until you're ready!" % req_lvl)
			var accept_cb := func():
				var res := GameState.accept_maren_daily()
				if bool(res.get("ok", false)):
					AudioManager.confirm()
					hud.show_toast("Daily Hearth Order Accepted: Cook %d %s for Grandma Maren!" % [qty, inm])
			var m_btns: Array[Dictionary] = [
				{"label": "Accept Daily Hearth Order (%d %s)" % [qty, inm], "color": Color(0.56, 0.30, 0.12), "callback": accept_cb},
				{"label": "Maybe Later", "color": Color(0.32, 0.26, 0.20), "callback": func(): pass},
			]
			_maybe_inject_lv99_mastery_cape("cooking", lines, m_btns)
			hud.open_dialogue("Grandma Maren", lines, portrait, m_btns)
		"ready_turn_in":
			var turn_in_cb := func():
				var res := GameState.complete_maren_daily()
				if bool(res.get("ok", false)):
					AudioManager.capture_success()
					hud.show_toast("Daily Hearth Order Complete! Earned +%d Cooking XP & +%d Gold!" % [int(res["xp"]), int(res["gold"])])
			var m_lines_r: Array[String] = [
				"Oh, heaven bless — %d %s, piping hot and smelling like a feast!" % [qty, inm],
				"Here's your %d Gold and a fine boost to your Cooking craft, sweetheart!" % gold_r,
			]
			var m_btns_r: Array[Dictionary] = [
				{"label": "Deliver %d %s (+%d XP, +%d G)" % [qty, inm, xp_r, gold_r], "color": Color(0.20, 0.48, 0.24), "callback": turn_in_cb},
				{"label": "Hold Onto Them For Now", "color": Color(0.32, 0.26, 0.20), "callback": func(): pass},
			]
			_maybe_inject_lv99_mastery_cape("cooking", m_lines_r, m_btns_r)
			hud.open_dialogue("Grandma Maren", m_lines_r, portrait, m_btns_r)
		"in_progress":
			var lines: Array[String] = [
				"How's that hearth order coming along, %s? You've got %d of the %d %s ready." % [GameState.player_name, have_q, qty, inm],
			]
			if c_lvl < req_lvl:
				lines.append("Remember, that dish unlocks at Cooking Lv.%d — sear simpler dishes on my stove to level up first!" % req_lvl)
			else:
				lines.append("Feel free to use my Hearth Cookstove right behind me anytime — it's got +12% burn protection!")
			var m_btns_p: Array[Dictionary] = []
			_maybe_inject_lv99_mastery_cape("cooking", lines, m_btns_p)
			hud.open_dialogue("Grandma Maren", lines, portrait, m_btns_p)
		_:
			var rem_txt := GameState.format_cooldown_hm(int(ds.get("cooldown_s", 0)))
			var m_lines_c: Array[String] = [
				"My pantry's stacked warm and fragrant thanks to you, %s! You're always welcome to cook on my cast-iron stove anytime." % GameState.player_name,
				"Stop back by in %s and I'll have a fresh Daily Hearth Order waiting for you!" % rem_txt,
			]
			var m_btns_c: Array[Dictionary] = []
			_maybe_inject_lv99_mastery_cape("cooking", m_lines_c, m_btns_c)
			hud.open_dialogue("Grandma Maren", m_lines_c, portrait, m_btns_c)

func _start_indoor_cooking(station_info: Dictionary, recipe_id: String, batch_count: int) -> void:
	var rec := GameState.get_cooking_recipe(recipe_id)
	if rec.is_empty():
		return
	var max_c := GameState.get_max_cookable_count(recipe_id)
	var cnt := mini(maxi(1, batch_count), max_c)
	if cnt <= 0:
		hud.show_toast("You're out of ingredients for %s!" % str(rec.get("name", recipe_id)))
		return
	_indoor_cook_active = true
	_indoor_cook_recipe_id = recipe_id
	_indoor_cook_station = station_info.duplicate(true)
	_indoor_cook_remaining = cnt
	_indoor_cook_done = 0
	_indoor_cook_burned = 0
	_indoor_cook_progress = 0.0
	var spd := maxf(0.5, float(station_info.get("speed_mult", 1.10)))
	_indoor_cook_dur = maxf(0.65, float(rec.get("cook_s", 1.65)) / spd)
	_indoor_cook_anim_t = 0.0
	if player != null and is_instance_valid(player) and player.has_method("set_cooking_stance"):
		# Kneel right at the oven door facing the firebox (same natural kneel pose as campfire cooking!)
		if str(station_info.get("fire_id", "")) == "maren_hearth_stove" and _int_id == "kael_home":
			var kxz := _maren_stove_kneel_xz()
			player.global_position = Vector3(kxz.x, player.global_position.y, kxz.y)
			player.velocity = Vector3.ZERO
		var sxz: Vector2 = station_info.get("pos_xz", _maren_stove_door_xz())
		player.set_cooking_stance(true, Vector3(sxz.x, 0.35, sxz.y), "cook")
		if str(station_info.get("fire_id", "")) == "maren_hearth_stove" and _int_id == "kael_home":
			# Wildkin settles just to the hero's left (between him & Maren), turned to watch the skillet — never on his legs or the pan!
			player.set("facing_dir", "right")
			player.set("_follower_dir", "right")
			var fr = player.get("_follower_root")
			if fr != null and is_instance_valid(fr):
				var kx := _maren_stove_kneel_xz()
				var hold := Vector3(kx.x - 0.95, (fr as Node3D).global_position.y, kx.y + 0.55)
				(fr as Node3D).global_position = hold
				player.set("follower_hold_pos", hold)
				player.set("follower_hold_active", true)
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, str(rec["name"]), str(station_info.get("title", "Hearth Stove")), 0.0, _indoor_cook_remaining, _indoor_cook_done, _indoor_cook_burned, false)

func _stop_indoor_cooking(toast_msg: String = "") -> void:
	_indoor_cook_active = false
	_indoor_cook_remaining = 0
	_indoor_cook_progress = 0.0
	if player != null and is_instance_valid(player):
		player.set("follower_hold_active", false)
	if player != null and is_instance_valid(player) and player.has_method("set_cooking_stance"):
		player.set_cooking_stance(false)
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)

func _update_indoor_cooking(delta: float) -> void:
	if not _indoor_cook_active:
		return
	if player != null and is_instance_valid(player) and player.velocity.length() > 0.35:
		_stop_indoor_cooking("Stepped away from the hearth stove.")
		return
	var rec := GameState.get_cooking_recipe(_indoor_cook_recipe_id)
	if rec.is_empty() or _indoor_cook_remaining <= 0 or GameState.get_max_cookable_count(_indoor_cook_recipe_id) <= 0:
		_stop_indoor_cooking()
		return
	_indoor_cook_progress += delta / maxf(0.4, _indoor_cook_dur)
	_indoor_cook_anim_t += delta
	if player != null and is_instance_valid(player) and player.has_method("update_cooking_anim"):
		player.update_cooking_anim(_indoor_cook_anim_t, "cook")
	if _indoor_cook_progress >= 1.0:
		_indoor_cook_progress = 0.0
		var st_b := float(_indoor_cook_station.get("station_bonus", 0.12))
		var fu_b := float(_indoor_cook_station.get("fuel_bonus", 0.0)) + GameState.get_kindling_cook_bonus()
		var res := GameState.execute_cook_attempt(_indoor_cook_recipe_id, st_b, fu_b)
		if bool(res.get("ok", false)):
			_indoor_cook_remaining -= 1
			if bool(res.get("burned", false)):
				_indoor_cook_burned += 1
				AudioManager.blip()
			else:
				_indoor_cook_done += int(res.get("qty", 1))
				AudioManager.pickup()
				if int(GameState.flags.get("maren_cook_stage", 0)) == 2 and _indoor_cook_recipe_id == "cooked_minnow_skewer":
					hud.show_toast("Seared a golden Pan-Seared Minnow Skewer! Talk to Grandma Maren to let her taste it and unlock Cooking!")
		else:
			_stop_indoor_cooking(str(res.get("reason", "")))
			return
		if _indoor_cook_remaining <= 0 or GameState.get_max_cookable_count(_indoor_cook_recipe_id) <= 0:
			var summary := "Cooked %d× %s on Grandma Maren's Hearth Stove!" % [_indoor_cook_done, str(rec["name"])] if _indoor_cook_done > 0 else "Finished cooking at the stove."
			_stop_indoor_cooking(summary)
			return
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, str(rec["name"]), str(_indoor_cook_station.get("title", "Hearth Stove")), clampf(_indoor_cook_progress, 0.0, 1.0), _indoor_cook_remaining, _indoor_cook_done, _indoor_cook_burned, false)

func _open_garrick_daily_dialogue() -> void:
	var portrait := "res://assets/sprites/npc_hd2d/npc-old-garrick.png"
	var stg := int(GameState.flags.get("garrick_wc_stage", 0))
	if stg == 0:
		hud.play_cutscene("garrick_wc_intro", func():
			GameState.flags["garrick_wc_stage"] = 1
			GameState.save_game()
			GameState.state_changed.emit()
			_sync_garrick_head_marker()
			hud.show_toast("Quest Started: Gather seasoned birch logs from the glowing woodpile on the east side of Garrick's cabin!")
		)
		return
	elif stg == 1:
		hud.open_dialogue("Old Garrick", [
			"The firewood stack is tucked right under the east eaves outside my cabin, %s — you can't miss it!" % GameState.player_name,
			"Grab an armload of seasoned birch and bring it on back inside so we can get this hearth roaring.",
		], portrait)
		return
	elif stg == 2:
		hud.play_cutscene("garrick_wc_loan", func():
			GameState.consume_item("garrick_birch_bundle", 1)
			if not GameState.has_any_woodcutting_axe():
				GameState.add_item("flintstone_axe", 1)
				GameState.assign_tool_to_belt("flintstone_axe", 1)
				if GameState.active_tool_id.is_empty():
					GameState.active_tool_id = "flintstone_axe"
			GameState.flags["garrick_wc_stage"] = 3
			GameState.save_game()
			GameState.state_changed.emit()
			_load_floor(1, Vector2(0.56, 0.63))
			hud.show_toast("Borrowed Garrick's Flintstone Hatchet! Step outside and chop 1 Meadow Birch to prove your swing!")
		)
		return
	elif stg == 3:
		hud.open_dialogue("Old Garrick", [
			"Take my Flintstone Hatchet outside and fell a Meadow Birch to prove your swing, %s!" % GameState.player_name,
			"Come right back inside once it drops, and the axe is yours for good!",
		], portrait)
		return
	elif stg == 4:
		hud.play_cutscene("garrick_wc_complete", func():
			if not GameState.has_any_woodcutting_axe():
				GameState.add_item("flintstone_axe", 1)
				GameState.assign_tool_to_belt("flintstone_axe", 1)
				if GameState.active_tool_id.is_empty():
					GameState.active_tool_id = "flintstone_axe"
			GameState.flags["woodcutting_unlocked"] = true
			GameState.flags["garrick_wc_stage"] = 5
			if GameState.skills.has("woodcutting"):
				GameState.skills["woodcutting"]["unlocked"] = true
			GameState.skill_unlocked.emit("woodcutting")
			GameState.save_game()
			GameState.state_changed.emit()
			_sync_garrick_head_marker()
			hud.show_toast("WOODCUTTING UNLOCKED! Old Garrick gifted you the Flintstone Hatchet — Woodcutting starts at Lv. 1!")
		)
		return

	var ds := GameState.get_garrick_daily_status()
	var st := str(ds.get("state", "cooldown"))
	var spec: Dictionary = ds["next_spec"]
	var lid := str(spec.get("log_id", "birch_logs"))
	var log_nm := str(GameState.ITEMS_DB.get(lid, {}).get("name", lid))
	var qty := int(spec.get("qty", 10))
	var req_lvl := int(spec.get("req_lvl", 1))
	var xp_r := int(spec.get("xp", 120))
	var gold_r := int(spec.get("gold", 85))
	var have_q := int(ds.get("have_qty", 0))
	var wc_lvl := int(GameState.skills.get("woodcutting", {}).get("level", 1))

	match st:
		"available":
			var lines: Array[String] = [
				"Good to see you back by the fire, %s! My woodshed could use a fresh stack of timber if your axe is sharp." % GameState.player_name,
				"Bring me %d %s and I'll pay you %d Gold for the haul." % [qty, log_nm, gold_r],
			]
			if wc_lvl < req_lvl:
				lines.append("Fair warning — those trees are tougher than Birch. Keep sharpening your swing till you're strong enough to fell 'em, and bring the logs by whenever you're ready!")
			var accept_cb := func():
				var res := GameState.accept_garrick_daily()
				if bool(res.get("ok", false)):
					AudioManager.confirm()
					_sync_garrick_head_marker()
					hud.show_toast("Accepted Timber Order: Gather %d %s for Old Garrick!" % [qty, log_nm])
			var btns: Array[Dictionary] = [
				{
					"label": "Accept Timber Order (%d %s)" % [qty, log_nm],
					"color": Color(0.20, 0.46, 0.24),
					"callback": accept_cb,
				},
			]
			_maybe_inject_lv99_mastery_cape("woodcutting", lines, btns)
			hud.open_dialogue("Old Garrick", lines, portrait, btns)
		"ready_turn_in":
			var lines: Array[String] = [
				"Well look at that fine stack of timber! You've got all %d %s right there in your pack, %s." % [qty, log_nm, GameState.player_name],
				"Drop 'em by the woodshed and I'll pay you fair for the haul!",
			]
			var deliver_cb := func():
				var res := GameState.complete_garrick_daily()
				if bool(res.get("ok", false)):
					AudioManager.item_received()
					_sync_garrick_head_marker()
					hud.show_toast("Timber Order Complete! Delivered %d %s (+%d Woodcutting XP, +%d Gold)!" % [qty, log_nm, xp_r, gold_r])
			var btns: Array[Dictionary] = [
				{
					"label": "Deliver %d %s (+%d XP, +%dg)" % [qty, log_nm, xp_r, gold_r],
					"color": Color(0.58, 0.36, 0.10),
					"callback": deliver_cb,
				},
			]
			_maybe_inject_lv99_mastery_cape("woodcutting", lines, btns)
			hud.open_dialogue("Old Garrick", lines, portrait, btns)
		"in_progress":
			var lines: Array[String] = [
				"How's that timber haul coming along, %s? Looks like you've got %d of the %d %s I asked for." % [GameState.player_name, have_q, qty, log_nm],
			]
			if wc_lvl < req_lvl:
				lines.append("Take your time building your strength on easier trees first — those trunks won't go down easy until your swing is ready!")
			else:
				lines.append("Bring the rest on back whenever your pack's full and I'll settle up with you!")
			var g_btns_p: Array[Dictionary] = []
			_maybe_inject_lv99_mastery_cape("woodcutting", lines, g_btns_p)
			hud.open_dialogue("Old Garrick", lines, portrait, g_btns_p)
		_:
			var rem_txt := GameState.format_cooldown_hm(int(ds.get("cooldown_s", 0)))
			var g_lines_c: Array[String] = [
				"Good to see you back by the fire, %s! That hearth's been roaring warm ever since you brought in that birch." % GameState.player_name,
				"My woodshed's stacked full for today. Swing back by in %s and I'll have another job waiting for you!" % rem_txt,
			]
			var g_btns_c: Array[Dictionary] = []
			_maybe_inject_lv99_mastery_cape("woodcutting", g_lines_c, g_btns_c)
			hud.open_dialogue("Old Garrick", g_lines_c, portrait, g_btns_c)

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

func _face_interior_npc_toward_player(npc_id: String) -> void:
	if player == null or npc_id.is_empty():
		return
	var raw: Variant = _interior_npcs.get(npc_id, null)
	if raw == null:
		var needle := npc_id.to_lower()
		for k in _interior_npcs.keys():
			var ks := str(k).to_lower()
			if ks.contains(needle) or needle.contains(ks):
				raw = _interior_npcs[k]
				break
	if raw == null:
		return
	var n_node: Node3D = null
	var sp: Sprite3D = null
	if raw is Node3D:
		n_node = raw as Node3D
		sp = n_node.get_node_or_null("Sprite") as Sprite3D
	elif raw is Dictionary:
		var entry: Dictionary = raw
		n_node = entry.get("node", null) as Node3D
		sp = entry.get("sprite", null) as Sprite3D
	if n_node == null or not is_instance_valid(n_node) or sp == null or not is_instance_valid(sp):
		return
	var dx := player.global_position.x - n_node.position.x
	var dz := player.global_position.z - n_node.position.z
	var scaled_h: float = float(n_node.get_meta("scaled_h", 2.10 * _room_char_scale)) if n_node.has_meta("scaled_h") else 2.10 * _room_char_scale
	var tex_down: Texture2D = n_node.get_meta("dir_tex_down") if n_node.has_meta("dir_tex_down") else null
	var tex_right: Texture2D = n_node.get_meta("dir_tex_right") if n_node.has_meta("dir_tex_right") else null
	var tex_up: Texture2D = n_node.get_meta("dir_tex_up") if n_node.has_meta("dir_tex_up") else null
	var walk_tex: Texture2D = n_node.get_meta("walk_tex") if n_node.has_meta("walk_tex") else null
	var walk_diag: Texture2D = n_node.get_meta("walk_diag_tex") if n_node.has_meta("walk_diag_tex") else null
	_talking_interior_npc_key = npc_id

	# Pause any active living indoor stroll for this NPC so they stay put & listen attentively!
	for ag in _living_interior_npcs:
		if ag.get("node", null) == n_node:
			# If seated in a chair or tucked against a workbench, step cleanly onto the standing floor spot first!
			var st_list: Array = ag.get("stops", [])
			var s_idx := clampi(int(ag.get("stop_idx", 0)), 0, maxi(0, st_list.size() - 1))
			if not st_list.is_empty() and bool(st_list[s_idx].get("has_action_pos", false)):
				var sw: Vector3 = st_list[s_idx]["world"]
				n_node.position = Vector3(sw.x, 0.0, sw.z)
				dx = player.global_position.x - n_node.position.x
				dz = player.global_position.z - n_node.position.z
			sp.rotation_degrees.z = 0.0
			ag["pause_timer"] = maxf(float(ag.get("pause_timer", 0.0)), 4.5)
			ag["state"] = "idle"
			ag["path"] = [] as Array[Vector3]

	# True 8-directional (or 4-directional) face-to-face turning using walk/diag sheets OR directional portraits!
	if walk_tex != null:
		var want_dir := _vec_to_interior_dir(dx, dz, walk_diag != null)
		_apply_interior_npc_idle_dir(n_node, sp, want_dir)
		for ag2 in _living_interior_npcs:
			if ag2.get("node", null) == n_node:
				ag2["dir4"] = want_dir
		player.face_toward_xz(Vector2(n_node.position.x, n_node.position.z))
		return

	# True 4-directional mutual face-to-face turning whenever directional sprites exist!
	var chosen_tex: Texture2D = tex_down
	var flip_x := false
	var use_yaw := true
	if tex_right != null and absf(dx) > absf(dz) * 0.72:
		chosen_tex = tex_right
		flip_x = (dx < 0.0)
		use_yaw = false
	elif tex_up != null and dz < -0.25 and absf(dz) >= absf(dx) * 0.72:
		chosen_tex = tex_up
		flip_x = false
		use_yaw = false
	elif tex_down != null:
		chosen_tex = tex_down
		flip_x = false

	if chosen_tex != null:
		sp.region_enabled = false
		sp.texture = chosen_tex
		sp.pixel_size = scaled_h / maxf(1.0, float(chosen_tex.get_height()))
		sp.offset = Vector2(-float(chosen_tex.get_width()) * 0.5, 0.0)
		var cmat := sp.material_override as ShaderMaterial
		if cmat != null:
			cmat.set_shader_parameter("sprite_tex", chosen_tex)
	sp.flip_h = flip_x
	sp.rotation_degrees.y = clampf(rad_to_deg(atan2(dx, maxf(dz, 0.35))) * 0.45, -24.0, 24.0) if use_yaw else 0.0
	# Always turn the player cleanly face-to-face toward the NPC from ANY approach angle!
	player.face_toward_xz(Vector2(n_node.position.x, n_node.position.z))

func _complete_bonding(sp_id: String) -> void:
	AudioManager.capture_success()
	GameState.choose_starter(sp_id)
	# Hide ALL 3 floor Wildkin & their contact shadows right away once bonded!
	for key_sp in _pedestal_nodes.keys():
		var pn: Node3D = _pedestal_nodes[key_sp]
		if pn != null and is_instance_valid(pn):
			pn.visible = false
	var kept: Array[Dictionary] = []
	for it in player.interactables:
		if str(it.get("kind", "")) != "starter_pedestal" and str(it.get("kind", "")) != "rival_kael":
			kept.append(it)
	player.interactables = kept
	GameState.flags["guildhall_ambush_done"] = true
	GameState.flags["defeated_kael_lab"] = true
	if not bool(GameState.flags.get("seen_bond_cutscene", false)):
		GameState.flags["seen_bond_cutscene"] = true
		GameState.save_game()
		GameState.state_changed.emit()
		hud.play_cutscene("chapter1_after_starter", func():
			_animate_kael_exit_guildhall()
		)
	else:
		GameState.save_game()
		GameState.state_changed.emit()
		_animate_kael_exit_guildhall()

func _trigger_kael_lab_challenge(stopped_at_door: bool) -> void:
	var kael_sp_id := GameState.get_kael_starter_species()
	var kael_sp_name: String = str(GameState.SPECIES_DB.get(kael_sp_id, {}).get("name", "Finspark"))
	var lines: Array[String] = []
	if stopped_at_door:
		lines = [
			"Hey, hold up %s! You didn't think you were walking out of the Guildhall without our first real spar, did you?!" % GameState.player_name,
			"We've been waiting for this day since we were kids! Let's see how your partner handles my %s — don't hold back!" % kael_sp_name,
		]
	else:
		lines = [
			"We've been waiting for this day since we were kids! Now that we both finally have our own Wildkin, let's have our first real spar!",
			"Don't hold back, %s — let's see how your partner handles my %s!" % [GameState.player_name, kael_sp_name],
		]
	var launch_duel := func():
		hud.start_trainer_battle("Rival Kael", kael_sp_id, 1, 280, _on_kael_lab_battle_finished)
	hud.open_dialogue(
		"Kael",
		lines,
		"res://assets/cutscenes/portrait-kael.png",
		[{"label": "Battle Rival Kael!", "color": Color(0.54, 0.22, 0.16), "callback": launch_duel}],
		launch_duel
	)

func _on_kael_lab_battle_finished(won: bool) -> void:
	# Exact 2D behavior: whether you win OR lose your first Guildhall spar, Kael heads north out of the Guildhall!
	GameState.flags["defeated_kael_lab"] = true
	if not won:
		GameState.heal_party_full()
	GameState.save_game()
	GameState.state_changed.emit()
	var p_sp_name: String = str(GameState.SPECIES_DB.get(GameState.starter_species, {}).get("name", "your Wildkin"))
	var k_sp_name: String = str(GameState.SPECIES_DB.get(GameState.get_kael_starter_species(), {}).get("name", "Finspark"))
	var remark_lines: Array[String] = []
	if won:
		remark_lines = [
			"Haha, alright, you got me this time, %s! Your bond with %s is already legit!" % [GameState.player_name, p_sp_name],
			"I'm heading north to train in Sunlit Clearing — catch up if you can!",
		]
	else:
		remark_lines = [
			"Hah! Looks like %s and I edged you out in our first spar, %s — don't sweat it, you're gonna catch up fast!" % [k_sp_name, GameState.player_name],
			"Guildmaster Aldric healed your partner right back up. I'm heading north to train in Sunlit Clearing — catch up for a rematch!",
		]
	hud.open_dialogue(
		"Kael",
		remark_lines,
		"res://assets/cutscenes/portrait-kael.png",
		[],
		_animate_kael_exit_guildhall
	)

func _load_interior_6f_walk_tex(walk_path: String, suffix: String) -> Texture2D:
	if walk_path.is_empty() or not walk_path.ends_with(".png"):
		return null
	var p := walk_path.substr(0, walk_path.length() - 4) + "-" + suffix + "-6f.png"
	var abs_p := ProjectSettings.globalize_path(p)
	if not (FileAccess.file_exists(abs_p) or ResourceLoader.exists(p)):
		return null
	return GameState.load_crisp_tex(p)

func _set_npc_strip_frame_6f(sp: Sprite3D, stex: Texture2D, frame_idx: int, world_h: float, flip: bool) -> void:
	if sp == null or stex == null:
		return
	var cw := float(stex.get_width()) / 6.0
	var ch := float(stex.get_height())
	sp.texture = stex
	sp.region_enabled = true
	sp.region_rect = Rect2(float(posmod(frame_idx, 6)) * cw, 0.0, cw, ch)
	sp.pixel_size = world_h / maxf(1.0, ch)
	sp.offset = Vector2(-cw * 0.5, 0.0)
	sp.flip_h = flip
	var cmat := sp.material_override as ShaderMaterial
	if cmat != null:
		cmat.set_shader_parameter("sprite_tex", stex)

func _set_npc_sheet_frame(sp: Sprite3D, wtex: Texture2D, dir4: String, frame_idx: int, world_h: float) -> void:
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
	sp.pixel_size = world_h / maxf(1.0, ch)
	sp.offset = Vector2(-cw * 0.5, 0.0)
	sp.flip_h = flip
	var cmat := sp.material_override as ShaderMaterial
	if cmat != null:
		cmat.set_shader_parameter("sprite_tex", wtex)

func _animate_kael_exit_guildhall() -> void:
	var kael_node: Node3D = _interior_npcs.get("kael", null)
	# Remove Kael from interactables immediately so he cannot be clicked/re-battled!
	var kept: Array[Dictionary] = []
	for it in player.interactables:
		if str(it.get("kind", "")) != "rival_kael":
			kept.append(it)
	player.interactables = kept
	if kael_node == null or not is_instance_valid(kael_node):
		return

	# Lock player movement on screen until Kael finishes walking cleanly out the Guildhall doorway!
	player.reset_navigation()
	player.input_locked = true
	var k_sp := kael_node.get_node_or_null("Sprite") as Sprite3D
	var kael_walk_tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-rival-kael.png")
	var k_world_h := 2.08 * _room_char_scale
	var start_pos := kael_node.position
	var wp1 := _uv_to_world(0.69, 0.77) # Step SOUTH cleanly below the pedestals & player!
	var wp2 := _uv_to_world(0.50, 0.77) # Walk WEST cleanly across the open stone floor to the archway carpet!
	var wp3 := _uv_to_world(0.50, 0.91) # Turn SOUTH and walk straight out under the carved stone doorway!
	var dist1 := maxf(0.1, start_pos.distance_to(wp1))
	var dist2 := maxf(0.1, wp1.distance_to(wp2))
	var dist3 := maxf(0.1, wp2.distance_to(wp3))
	var walk_speed := 3.8 # Brisk energetic RPG walk/jog!
	var dur1 := dist1 / walk_speed
	var dur2 := dist2 / walk_speed
	var dur3 := dist3 / walk_speed
	player.face_toward_xz(Vector2(wp2.x, wp2.z))

	var tw := create_tween()
	# Leg 1: Step SOUTH cleanly onto the open stone floor below the pedestals
	tw.tween_method(func(u: float):
		if not is_instance_valid(kael_node): return
		var p := start_pos.lerp(wp1, u)
		kael_node.position = Vector3(p.x, 0.0, p.z)
		if k_sp != null:
			k_sp.rotation_degrees.y = 0.0
			k_sp.rotation_degrees.z = 0.0
			var step_phase := (u * dist1) / 1.25 * 4.0
			if kael_walk_tex != null:
				_set_npc_sheet_frame(k_sp, kael_walk_tex, "down", int(floor(step_phase)) % 4, k_world_h)
			k_sp.position.y = -0.02 + absf(sin(step_phase * PI * 0.5)) * 0.030
	, 0.0, 1.0, dur1)
	# Leg 2: Walk WEST toward the center archway carpet using real 4-frame side-profile stride!
	tw.tween_method(func(u: float):
		if not is_instance_valid(kael_node): return
		var p := wp1.lerp(wp2, u)
		kael_node.position = Vector3(p.x, 0.0, p.z)
		if k_sp != null:
			k_sp.rotation_degrees.y = 0.0
			k_sp.rotation_degrees.z = 0.0
			var step_phase := (u * dist2) / 1.25 * 4.0
			if kael_walk_tex != null:
				_set_npc_sheet_frame(k_sp, kael_walk_tex, "left", int(floor(step_phase)) % 4, k_world_h)
			k_sp.position.y = -0.02 + absf(sin(step_phase * PI * 0.5)) * 0.030
	, 0.0, 1.0, dur2)
	# Leg 3: Turn SOUTH and walk straight out under the carved stone Guildhall doorway!
	tw.tween_method(func(u: float):
		if not is_instance_valid(kael_node): return
		var p := wp2.lerp(wp3, u)
		kael_node.position = Vector3(p.x, 0.0, p.z)
		if k_sp != null:
			k_sp.rotation_degrees.y = 0.0
			k_sp.rotation_degrees.z = 0.0
			var step_phase := (u * dist3) / 1.25 * 4.0
			if kael_walk_tex != null:
				_set_npc_sheet_frame(k_sp, kael_walk_tex, "down", int(floor(step_phase)) % 4, k_world_h)
			k_sp.position.y = -0.02 + absf(sin(step_phase * PI * 0.5)) * 0.030
			if u > 0.68:
				k_sp.modulate.a = clampf(1.0 - (u - 0.68) / 0.32, 0.0, 1.0)
	, 0.0, 1.0, dur3)
	tw.tween_callback(func():
		AudioManager.door_creak()
		_interior_npcs.erase("kael")
		if is_instance_valid(kael_node):
			kael_node.queue_free()
		player.input_locked = false
		hud.show_toast("Kael headed outside to train his new Wildkin! Train in the tall grass, then head north to Whispering Timberland to warn Trailwarden Bram.")
	)

func _register_living_interior_npc(npc_key: String, walk_sheet_path: String, stops: Array[Dictionary], interactable_ref: Dictionary, speed: float = 1.38, direct_move: bool = false, initial_wait: float = 1.8) -> void:
	var holder: Node3D = _interior_npcs.get(npc_key, null)
	if holder == null or stops.size() < 2:
		return
	var sp := holder.get_node_or_null("Sprite") as Sprite3D
	if sp == null:
		return
	var wtex: Texture2D = null
	if not walk_sheet_path.is_empty():
		wtex = GameState.load_crisp_tex(walk_sheet_path)
		if wtex != null:
			holder.set_meta("walk_tex", wtex)
		var dp := walk_sheet_path.replace("walk-", "walk_diag-")
		if "walk-" in walk_sheet_path and (ResourceLoader.exists(dp) or FileAccess.file_exists(dp)):
			var dtx := GameState.load_crisp_tex(dp)
			if dtx != null:
				holder.set_meta("walk_diag_tex", dtx)
		elif holder.has_meta("walk_diag_tex"):
			holder.remove_meta("walk_diag_tex")
	var stop_world: Array[Dictionary] = []
	for st in stops:
		var uv: Vector2 = st["uv"]
		var act_tex_p := str(st.get("action_tex", ""))
		var act_tex: Texture2D = GameState.load_crisp_tex(act_tex_p) if not act_tex_p.is_empty() else null
		var act_w: Vector3 = _uv_to_world(st["action_uv"].x, st["action_uv"].y) if st.has("action_uv") else _uv_to_world(uv.x, uv.y)
		stop_world.append({
			"world": _uv_to_world(uv.x, uv.y),
			"action_world": act_w,
			"has_action_pos": st.has("action_uv"),
			"action_tex": act_tex,
			"action_h_mult": float(st.get("action_h_mult", 1.0)),
			"action_anim": str(st.get("action_anim", "")),
			"face": str(st.get("face", "down")),
			"alt_face": str(st.get("alt_face", "")),
			"wait_min": float(st.get("wait_min", 3.4)),
			"wait_max": float(st.get("wait_max", 5.8)),
		})
	var state_key := "%s:F%d:%s" % [_int_id, _floor_idx, npc_key]
	var saved_st: Dictionary = GameState.interior_npc_states.get(state_key, {})
	var start_idx := 0
	var start_timer := initial_wait
	var start_dir := str(stop_world[0]["face"]) if not stop_world.is_empty() else "down"
	var start_pos := holder.position
	if not saved_st.is_empty() and not stop_world.is_empty():
		var elapsed_s := clampf((Time.get_ticks_msec() - int(saved_st.get("saved_at_msec", Time.get_ticks_msec()))) * 0.001, 0.0, 180.0)
		start_idx = clampi(int(saved_st.get("stop_idx", 0)), 0, stop_world.size() - 1)
		start_timer = float(saved_st.get("timer", initial_wait)) - elapsed_s
		start_dir = str(saved_st.get("dir4", stop_world[start_idx]["face"]))
		var sp_v: Variant = saved_st.get("pos", holder.position)
		if sp_v is Vector3:
			start_pos = sp_v
		# Advance naturally along routine stops while the player was outside so the village feels genuinely lived-in!
		var safety := 0
		while start_timer <= 0.0 and safety < 8 and stop_world.size() > 1:
			safety += 1
			start_idx = (start_idx + 1) % stop_world.size()
			var nxt_st: Dictionary = stop_world[start_idx]
			start_pos = nxt_st["world"]
			start_dir = str(nxt_st["face"])
			start_timer += randf_range(float(nxt_st["wait_min"]), float(nxt_st["wait_max"])) + 2.5
		holder.position = start_pos
		if not interactable_ref.is_empty():
			var live_xz := Vector2(start_pos.x, start_pos.z)
			interactable_ref["pos_xz"] = live_xz
			interactable_ref["ring_xz"] = live_xz
			interactable_ref["walk_xz"] = _pick_interior_npc_walk_xz(live_xz)
	var ag_entry := {
		"key": npc_key,
		"state_key": state_key,
		"node": holder,
		"sprite": sp,
		"walk_tex": wtex,
		"walk_side_6f": _load_interior_6f_walk_tex(walk_sheet_path, "side"),
		"walk_up_6f": _load_interior_6f_walk_tex(walk_sheet_path, "up"),
		"walk_down_6f": _load_interior_6f_walk_tex(walk_sheet_path, "down"),
		"scaled_h": float(holder.get_meta("scaled_h")) if holder.has_meta("scaled_h") else 2.05 * _room_char_scale,
		"stops": stop_world,
		"stop_idx": start_idx,
		"state": "idle",
		"timer": maxf(0.6, start_timer),
		"glance_timer": randf_range(1.8, 3.2),
		"pause_timer": 0.0,
		"path": [] as Array[Vector3],
		"walk_phase": 0.0,
		"dir4": start_dir,
		"speed": speed,
		"direct_move": direct_move,
		"interactable": interactable_ref,
		"phase": randf() * TAU,
	}
	_living_interior_npcs.append(ag_entry)
	if not stop_world.is_empty():
		var cur_stop: Dictionary = stop_world[start_idx]
		if saved_st.is_empty() and cur_stop.get("action_tex", null) != null:
			holder.position = cur_stop["world"]
		if holder.position.distance_to(cur_stop["world"]) < 0.45 or not saved_st.is_empty():
			_apply_interior_npc_stop_pose(ag_entry, cur_stop)

func _save_living_interior_npc_states() -> void:
	var now_ms := Time.get_ticks_msec()
	for ag in _living_interior_npcs:
		var sk := str(ag.get("state_key", ""))
		var holder: Node3D = ag.get("node", null)
		if sk.is_empty() or holder == null or not is_instance_valid(holder):
			continue
		var stops: Array = ag.get("stops", [])
		var sidx := clampi(int(ag.get("stop_idx", 0)), 0, maxi(0, stops.size() - 1))
		var save_pos := holder.position
		if not stops.is_empty() and bool(stops[sidx].get("has_action_pos", false)) and str(ag.get("state", "")) == "idle":
			save_pos = stops[sidx]["world"]
		GameState.interior_npc_states[sk] = {
			"stop_idx": sidx,
			"pos": save_pos,
			"dir4": str(ag.get("dir4", "down")),
			"timer": float(ag.get("timer", 2.0)),
			"saved_at_msec": now_ms,
		}

func _apply_interior_npc_stop_pose(ag: Dictionary, stop_d: Dictionary) -> void:
	var holder: Node3D = ag.get("node", null)
	var sp: Sprite3D = ag.get("sprite", null)
	if holder == null or sp == null:
		return
	var act_tex: Texture2D = stop_d.get("action_tex", null)
	if act_tex != null:
		if bool(stop_d.get("has_action_pos", false)):
			var aw: Vector3 = stop_d["action_world"]
			holder.position = Vector3(aw.x, 0.0, aw.z)
		var scaled_h: float = float(ag.get("scaled_h", 2.05 * _room_char_scale)) * float(stop_d.get("action_h_mult", 1.0))
		sp.region_enabled = false
		sp.texture = act_tex
		sp.pixel_size = scaled_h / maxf(1.0, float(act_tex.get_height()))
		sp.offset = Vector2(-float(act_tex.get_width()) * 0.5, 0.0)
		sp.flip_h = false
		sp.position.y = -0.02
		var cm := sp.material_override as ShaderMaterial
		if cm != null:
			cm.set_shader_parameter("sprite_tex", act_tex)
		var inter: Dictionary = ag.get("interactable", {})
		if not inter.is_empty():
			var wpos: Vector3 = stop_d["world"]
			inter["pos_xz"] = Vector2(holder.position.x, holder.position.z)
			inter["ring_xz"] = Vector2(holder.position.x, holder.position.z)
			inter["walk_xz"] = _pick_interior_npc_walk_xz(Vector2(wpos.x, wpos.z))
	else:
		_apply_interior_npc_idle_dir(holder, sp, str(stop_d.get("face", "down")))

func _is_interior_path_clear_of_objects(start_pos: Vector3, pts: Array[Vector3], pad: float = 0.08) -> bool:
	if pts.is_empty():
		return false
	var prev := Vector2(start_pos.x, start_pos.z)
	for p3 in pts:
		var nxt := Vector2(p3.x, p3.z)
		var dist := prev.distance_to(nxt)
		var steps := maxi(2, int(ceil(dist / 0.14)))
		for si in range(1, steps + 1):
			var sample := prev.lerp(nxt, float(si) / float(steps))
			for wr in _wall_rects_xz:
				if (wr as Rect2).grow(pad).has_point(sample):
					return false
		prev = nxt
	return true

func _vec_to_interior_dir(dx: float, dz: float, allow_diag: bool) -> String:
	var ang := rad_to_deg(atan2(dz, dx)) # 0=right, 90=down, -90=up, +/-180=left
	if allow_diag:
		if ang >= -22.5 and ang < 22.5: return "right"
		if ang >= 22.5 and ang < 67.5: return "down_right"
		if ang >= 67.5 and ang < 112.5: return "down"
		if ang >= 112.5 and ang < 157.5: return "down_left"
		if ang >= -67.5 and ang < -22.5: return "up_right"
		if ang >= -112.5 and ang < -67.5: return "up"
		if ang >= -157.5 and ang < -112.5: return "up_left"
		return "left"
	if ang >= -45.0 and ang < 45.0: return "right"
	if ang >= 45.0 and ang < 135.0: return "down"
	if ang >= -135.0 and ang < -45.0: return "up"
	return "left"

func _set_npc_diag_frame(sp: Sprite3D, dtex: Texture2D, dir_s: String, frame_idx: int, world_h: float) -> void:
	if sp == null or dtex == null:
		return
	var cw := float(dtex.get_width()) / 4.0
	var ch := float(dtex.get_height()) / 2.0
	var row := 0 if (dir_s == "down_right" or dir_s == "down_left") else 1
	var flip := (dir_s == "down_left" or dir_s == "up_left")
	sp.texture = dtex
	sp.region_enabled = true
	sp.region_rect = Rect2(float(frame_idx % 4) * cw, float(row) * ch, cw, ch)
	sp.pixel_size = world_h / maxf(1.0, ch)
	sp.offset = Vector2(-cw * 0.5, 0.0)
	sp.flip_h = flip
	var cmat := sp.material_override as ShaderMaterial
	if cmat != null:
		cmat.set_shader_parameter("sprite_tex", dtex)

func _apply_interior_npc_idle_dir(holder: Node3D, sp: Sprite3D, dir4: String) -> void:
	if holder == null or sp == null:
		return
	var scaled_h: float = float(holder.get_meta("scaled_h")) if holder.has_meta("scaled_h") else 2.05 * _room_char_scale
	var wtex: Texture2D = holder.get_meta("walk_tex") if holder.has_meta("walk_tex") else null
	var dtex: Texture2D = holder.get_meta("walk_diag_tex") if holder.has_meta("walk_diag_tex") else null
	var tex_down: Texture2D = holder.get_meta("dir_tex_down") if holder.has_meta("dir_tex_down") else null
	sp.position.y = -0.02
	sp.rotation_degrees.y = 0.0
	sp.rotation_degrees.z = 0.0
	if dir4 in ["down_right", "down_left", "up_right", "up_left"] and dtex != null:
		_set_npc_diag_frame(sp, dtex, dir4, 1, scaled_h)
		return
	if dir4 == "down" and tex_down != null:
		sp.region_enabled = false
		sp.texture = tex_down
		sp.pixel_size = scaled_h / maxf(1.0, float(tex_down.get_height()))
		sp.offset = Vector2(-float(tex_down.get_width()) * 0.5, 0.0)
		sp.flip_h = false
		var cm0 := sp.material_override as ShaderMaterial
		if cm0 != null:
			cm0.set_shader_parameter("sprite_tex", tex_down)
		return
	if wtex != null:
		var card := "right" if dir4 in ["down_right", "up_right"] else ("left" if dir4 in ["down_left", "up_left"] else dir4)
		_set_npc_sheet_frame(sp, wtex, card, 1, scaled_h)
		return
	var tex_right: Texture2D = holder.get_meta("dir_tex_right") if holder.has_meta("dir_tex_right") else null
	var tex_up: Texture2D = holder.get_meta("dir_tex_up") if holder.has_meta("dir_tex_up") else null
	var chosen: Texture2D = tex_down
	var fl := false
	if dir4 == "right" and tex_right != null:
		chosen = tex_right; fl = false
	elif dir4 == "left" and tex_right != null:
		chosen = tex_right; fl = true
	elif dir4 == "up" and tex_up != null:
		chosen = tex_up; fl = false
	if chosen != null:
		sp.region_enabled = false
		sp.texture = chosen
		sp.pixel_size = scaled_h / maxf(1.0, float(chosen.get_height()))
		sp.offset = Vector2(-float(chosen.get_width()) * 0.5, 0.0)
		sp.flip_h = fl
		var cm1 := sp.material_override as ShaderMaterial
		if cm1 != null:
			cm1.set_shader_parameter("sprite_tex", chosen)

func _pick_interior_npc_walk_xz(npc_xz: Vector2) -> Vector2:
	var p_xz := Vector2(player.global_position.x, player.global_position.z) if player != null else npc_xz + Vector2(0.0, 1.2)
	var offsets: Array[Vector2] = [Vector2(0.0, 1.22), Vector2(-1.22, 0.0), Vector2(1.22, 0.0), Vector2(0.0, -1.22)]
	var best_pt := npc_xz + Vector2(0.0, 1.15)
	var best_score := 99999.0
	for off in offsets:
		var cand: Vector2 = npc_xz + off
		var blocked := false
		for wr in _wall_rects_xz:
			if wr.grow(0.32).has_point(cand):
				blocked = true
				break
		if not blocked:
			var d: float = cand.distance_to(p_xz)
			if d < best_score:
				best_score = d
				best_pt = cand
	return best_pt

func _update_living_interior_npcs(delta: float, t: float) -> void:
	if _living_interior_npcs.is_empty():
		return
	var ui_busy: bool = (hud != null and (bool(hud._any_modal_open) or (hud._dialogue_box != null and bool(hud._dialogue_box.visible)))) or AudioManager.cutscene_active
	var pend_key := ""
	if player != null and is_instance_valid(player):
		var pi_v: Variant = player.get("_pending_interact")
		if pi_v is Dictionary:
			pend_key = str((pi_v as Dictionary).get("npc_key", ""))

	for ag in _living_interior_npcs:
		var holder: Node3D = ag.get("node", null)
		var sp: Sprite3D = ag.get("sprite", null)
		if holder == null or sp == null or not is_instance_valid(holder) or not is_instance_valid(sp):
			continue
		var nkey := str(ag["key"])
		var ph := float(ag["phase"])
		var wtex: Texture2D = ag.get("walk_tex", null)
		var scaled_h: float = float(ag["scaled_h"])
		var inter: Dictionary = ag.get("interactable", {})

		# Subtle organic breathing whether standing or pausing!
		var breath := sin(t * 2.0 + ph) * 0.008
		sp.scale = Vector3(1.0 - breath * 0.3, 1.0 + breath, 1.0)

		var p_pause := float(ag["pause_timer"])
		if p_pause > 0.0:
			ag["pause_timer"] = maxf(0.0, p_pause - delta)

		var p_dist := 99.0
		if player != null and is_instance_valid(player):
			p_dist = Vector2(holder.position.x, holder.position.z).distance_to(Vector2(player.global_position.x, player.global_position.z))
		var should_hold: bool = ui_busy or (float(ag["pause_timer"]) > 0.0) or (not pend_key.is_empty() and pend_key == nkey)
		if not should_hold and p_dist < 1.25 and not bool(ag["direct_move"]):
			should_hold = true

		if should_hold:
			if str(ag["state"]) == "walk":
				ag["state"] = "idle"
				ag["path"] = [] as Array[Vector3]
				ag["timer"] = maxf(float(ag["timer"]), 1.4)
				_apply_interior_npc_idle_dir(holder, sp, str(ag["dir4"]))
			continue

		if str(ag["state"]) == "idle":
			ag["timer"] = float(ag["timer"]) - delta
			var st_now: Dictionary = ag["stops"][int(ag["stop_idx"])]
			var act_anim := str(st_now.get("action_anim", ""))
			if act_anim == "sit":
				# Subtle cozy rocking-chair sway!
				sp.rotation_degrees.z = sin(t * 1.45 + ph) * 1.35
				sp.position.y = -0.02 + sin(t * 1.45 + ph) * 0.012
			elif act_anim == "work":
				# Subtle tinkering rhythm with hands out at the workbench!
				sp.position.y = -0.02 + sin(t * 4.2 + ph) * 0.016
				sp.rotation_degrees.z = sin(t * 2.1 + ph) * 0.85
			else:
				# Gentle natural glance/look-around while standing relaxed at a spot!
				var gt := float(ag.get("glance_timer", 2.5)) - delta
				if gt <= 0.0:
					ag["glance_timer"] = randf_range(2.2, 3.8)
					var primary_f := str(st_now.get("face", "down"))
					var alt_f := str(st_now.get("alt_face", ""))
					if not alt_f.is_empty():
						var next_f := alt_f if str(ag["dir4"]) == primary_f else primary_f
						ag["dir4"] = next_f
						_apply_interior_npc_idle_dir(holder, sp, next_f)
				else:
					ag["glance_timer"] = gt
			if float(ag["timer"]) <= 0.0:
				var stops: Array = ag["stops"]
				var cur_i := int(ag["stop_idx"])
				# Step cleanly out of a seated chair onto the floor threshold before walking away!
				if bool(stops[cur_i].get("has_action_pos", false)):
					var stand_w: Vector3 = stops[cur_i]["world"]
					holder.position = Vector3(stand_w.x, 0.0, stand_w.z)
				var nxt_i := (cur_i + 1) % stops.size()
				if stops.size() > 2 and str(stops[cur_i].get("action_anim", "")).is_empty():
					nxt_i = (cur_i + 1 + (randi() % maxi(1, stops.size() - 1))) % stops.size()
					if nxt_i == cur_i:
						nxt_i = (cur_i + 1) % stops.size()
				var dst_w: Vector3 = stops[nxt_i]["world"]
				var path_pts: Array[Vector3] = []
				if bool(ag["direct_move"]) or _int_pathfinder == null:
					path_pts = [dst_w]
				else:
					path_pts = _int_pathfinder.find_path(holder.position, dst_w)
					# STRICT GUARD: NEVER walk along any fallback segment that cuts through a table, box, bed, or hearth!
					if not _is_interior_path_clear_of_objects(holder.position, path_pts, 0.06):
						path_pts.clear()
				if path_pts.is_empty():
					ag["timer"] = 2.2
				else:
					ag["stop_idx"] = nxt_i
					ag["path"] = path_pts
					ag["state"] = "walk"
					ag["walk_phase"] = 0.0
					sp.rotation_degrees.z = 0.0
		else:
			var path_pts: Array = ag["path"]
			if path_pts.is_empty():
				var st_done: Dictionary = ag["stops"][int(ag["stop_idx"])]
				ag["state"] = "idle"
				ag["dir4"] = str(st_done.get("face", "down"))
				ag["timer"] = randf_range(float(st_done["wait_min"]), float(st_done["wait_max"]))
				_apply_interior_npc_stop_pose(ag, st_done)
				continue

			var wp: Vector3 = path_pts[0]
			var to_wp := Vector2(wp.x - holder.position.x, wp.z - holder.position.z)
			var dist := to_wp.length()
			var spd := float(ag["speed"])
			var step := spd * delta

			# Polite yield if another roaming indoor NPC (e.g. Harlan & Clara at kitchen archway) is directly ahead!
			var blocked_by_peer := false
			if dist > 0.05 and not bool(ag["direct_move"]):
				var fwd := to_wp / dist
				for other in _living_interior_npcs:
					if other == ag:
						continue
					var onode: Node3D = other.get("node", null)
					if onode == null or not is_instance_valid(onode):
						continue
					var rel := Vector2(onode.position.x - holder.position.x, onode.position.z - holder.position.z)
					if rel.length() < 1.15 and rel.normalized().dot(fwd) > 0.45:
						blocked_by_peer = true
						break
			if blocked_by_peer:
				_apply_interior_npc_idle_dir(holder, sp, str(ag["dir4"]))
				continue

			if dist <= maxf(0.08, step):
				holder.position = Vector3(wp.x, 0.0, wp.z)
				path_pts.remove_at(0)
				ag["path"] = path_pts
				if path_pts.is_empty():
					var st_arr: Dictionary = ag["stops"][int(ag["stop_idx"])]
					ag["state"] = "idle"
					ag["dir4"] = str(st_arr.get("face", "down"))
					ag["timer"] = randf_range(float(st_arr["wait_min"]), float(st_arr["wait_max"]))
					_apply_interior_npc_stop_pose(ag, st_arr)
			else:
				var mv := (to_wp / dist) * step
				holder.position = Vector3(holder.position.x + mv.x, 0.0, holder.position.z + mv.y)
				var d4 := str(ag["dir4"])
				if absf(mv.x) > absf(mv.y) * 1.15:
					d4 = "right" if mv.x >= 0.0 else "left"
				else:
					d4 = "down" if mv.y >= 0.0 else "up"
				ag["dir4"] = d4
				var strip6: Texture2D = null
				var strip6_flip := false
				if d4 == "right":
					strip6 = ag.get("walk_side_6f", null)
					strip6_flip = false
				elif d4 == "left":
					strip6 = ag.get("walk_side_6f", null)
					strip6_flip = true
				elif d4 == "up":
					strip6 = ag.get("walk_up_6f", null)
				elif d4 == "down":
					strip6 = ag.get("walk_down_6f", null)
				if strip6 != null:
					var prev_nf := int(ag.get("_walk_nf", 6))
					var cwp := float(ag["walk_phase"])
					if prev_nf != 6 and prev_nf > 0:
						cwp = fposmod(cwp / float(prev_nf), 1.0) * 6.0
					ag["_walk_nf"] = 6
					var nwp := fposmod(cwp + (step / 1.48) * 6.0, 6.0)
					ag["walk_phase"] = nwp
					_set_npc_strip_frame_6f(sp, strip6, int(floor(nwp)) % 6, scaled_h, strip6_flip)
					sp.position.y = -0.02 + absf(sin((nwp / 6.0) * TAU)) * 0.020
				elif wtex != null:
					var prev_nf4 := int(ag.get("_walk_nf", 4))
					var cwp4 := float(ag["walk_phase"])
					if prev_nf4 != 4 and prev_nf4 > 0:
						cwp4 = fposmod(cwp4 / float(prev_nf4), 1.0) * 4.0
					ag["_walk_nf"] = 4
					var nwp4 := fposmod(cwp4 + (step / 0.68) * 2.0, 4.0)
					ag["walk_phase"] = nwp4
					_set_npc_sheet_frame(sp, wtex, d4, int(floor(nwp4)) % 4, scaled_h)
					sp.position.y = -0.02 + absf(sin(nwp4 * PI * 0.5)) * 0.022
				else:
					ag["walk_phase"] = float(ag["walk_phase"]) + (step / 0.68) * 2.0
					_apply_interior_npc_idle_dir(holder, sp, d4)
					sp.position.y = -0.02 + absf(sin(float(ag["walk_phase"]) * PI * 0.5)) * 0.032

			# Keep click hitbox & approach spot synced smoothly to the NPC's live position!
			if not inter.is_empty():
				var live_xz := Vector2(holder.position.x, holder.position.z)
				inter["pos_xz"] = live_xz
				if not bool(inter.get("fixed_walk", false)):
					inter["ring_xz"] = live_xz
					inter["walk_xz"] = _pick_interior_npc_walk_xz(live_xz)

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_update_living_interior_npcs(delta, t)

	# Gently bob floating RPG quest markers (! / ?) overhead for Old Garrick, Herbalist Fern & Grandma Maren!
	if _garrick_marker_sprite != null and is_instance_valid(_garrick_marker_sprite) and _garrick_marker_sprite.visible:
		_garrick_marker_sprite.position.y = _garrick_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _fern_marker_sprite != null and is_instance_valid(_fern_marker_sprite) and _fern_marker_sprite.visible:
		_fern_marker_sprite.position.y = _fern_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _maren_marker_sprite != null and is_instance_valid(_maren_marker_sprite) and _maren_marker_sprite.visible:
		_maren_marker_sprite.position.y = _maren_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _orin_marker_sprite != null and is_instance_valid(_orin_marker_sprite) and _orin_marker_sprite.visible:
		_orin_marker_sprite.position.y = _orin_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _pip_marker_sprite != null and is_instance_valid(_pip_marker_sprite) and _pip_marker_sprite.visible:
		_pip_marker_sprite.position.y = _pip_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _vespera_marker_sprite != null and is_instance_valid(_vespera_marker_sprite) and _vespera_marker_sprite.visible:
		_vespera_marker_sprite.position.y = _vespera_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16
	if _aldric_marker_sprite != null and is_instance_valid(_aldric_marker_sprite) and _aldric_marker_sprite.visible:
		_aldric_marker_sprite.position.y = _aldric_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.09
	if _indoor_cook_active:
		_update_indoor_cooking(delta)
	if _heal_aura_active:
		_update_healer_mira_aura(delta)
	if _indoor_mill_active:
		_update_indoor_milling(delta)
	if _indoor_brew_active:
		_update_indoor_brewing(delta)
	_update_indoor_windmill_fx(delta, t)
	_update_indoor_alembic_fx(delta, t)
	_update_indoor_maren_stove_fx(delta, t)

	# Organic warm fireplace hearth flicker (soft glow pulse + warm room light!)
	for hf in _hearth_effects:
		var ph: float = float(hf["phase"])
		var flick := sin(t * 7.8 + ph) * 0.14 + cos(t * 13.4 + ph * 1.7) * 0.08
		var lt: OmniLight3D = hf["light"]
		if lt != null:
			lt.light_energy = float(hf["base_e"]) + flick * 0.85
		var gm: MeshInstance3D = hf["glow"]
		var gmat: StandardMaterial3D = hf["mat"]
		if gm != null and gmat != null:
			var sc := 1.0 + flick * 0.35
			gm.scale = Vector3(sc, sc * (1.0 + sin(t * 10.2 + ph) * 0.06), 1.0)
			gmat.albedo_color.a = clampf(0.38 + flick * 0.32, 0.22, 0.56)

	# Clean, razor-sharp gentle idle hop for sheltered Wildkin standing on the Guildhall rug (ZERO Z-tilt or squash smear!)
	var ped_i := 0
	for sp_id in _pedestal_nodes.keys():
		var pn: Node3D = _pedestal_nodes[sp_id]
		if pn != null and is_instance_valid(pn) and pn.visible:
			for c in pn.get_children():
				if c is Sprite3D and c.visible:
					var ph_p := float(ped_i) * 1.9
					var hop_c := fposmod(t + ph_p, 4.4)
					var hop_y := 0.0
					if hop_c < 0.34:
						var u_h := hop_c / 0.34
						hop_y = sin(u_h * PI) * 0.11
					c.position.y = -0.02 + hop_y
					c.scale = Vector3.ONE
					c.rotation_degrees.z = 0.0
		ped_i += 1

	if _home_desk_ring != null and is_instance_valid(_home_desk_ring):
		_home_desk_ring.position.y = _home_desk_marker_base_y + (sin(t * 3.4) * 0.5 + 0.5) * 0.16

	# Subtle gentle twinkle & soft bob for interactable sparkle glints (Storage Chest, Study Desk, etc.)
	for sk in _interactable_sparkles:
		var main_sp: Sprite3D = sk.get("main", null)
		var base_y: float = float(sk.get("base_y", 0.8))
		var ph_s: float = float(sk.get("phase", 0.0))
		var base_tint: Color = sk.get("tint", Color(1.0, 0.90, 0.58))
		if main_sp != null and is_instance_valid(main_sp):
			var pulse := sin(t * 2.3 + ph_s) * 0.5 + 0.5
			var glint_sc := 0.78 + pulse * 0.34
			main_sp.position.y = base_y + sin(t * 1.9 + ph_s) * 0.045
			main_sp.scale = Vector3(glint_sc, glint_sc, 1.0)
			main_sp.modulate = Color(base_tint.r, base_tint.g, base_tint.b, 0.28 + pulse * 0.44)
		var motes: Array = sk.get("motes", [])
		for m_i in range(motes.size()):
			var m_sp: Sprite3D = motes[m_i]
			if m_sp == null or not is_instance_valid(m_sp):
				continue
			var u_m := fposmod(t * 0.42 + ph_s * 0.37 + float(m_i) * 0.5, 1.0)
			var m_alpha := sin(u_m * PI) * 0.46
			var m_sc := 0.34 + sin(u_m * PI) * 0.24
			var mx := sin(t * 1.4 + ph_s + float(m_i) * 2.6) * 0.22
			var mz := cos(t * 1.2 + ph_s + float(m_i) * 2.1) * 0.10
			m_sp.position = Vector3(mx, base_y - 0.08 + u_m * 0.44, 0.14 + mz)
			m_sp.scale = Vector3(m_sc, m_sc, 1.0)
			m_sp.modulate = Color(base_tint.r, base_tint.g, base_tint.b, m_alpha)

	# Gentle healing fountain water ripples in Sanctuary Lodge!
	for ring in _fountain_rings:
		if ring == null: continue
		var ph: float = float(ring.get_meta("phase", 0.0))
		var u := fposmod(t * 0.48 + ph, 1.0)
		var rs := 0.55 + u * 2.2
		ring.scale = Vector3(rs, 0.14, rs)
		var rmat := ring.material_override as StandardMaterial3D
		if rmat != null:
			rmat.albedo_color.a = (1.0 - u) * 0.48

	# Gentle living barn-stall animal animations (breathing, subtle weight shifts & cow hay-grazing!)
	for ani in _interior_animals:
		var sp: Sprite3D = ani.get("sprite", null)
		var holder: Node3D = ani.get("holder", null)
		if sp == null or holder == null or not is_instance_valid(sp):
			continue
		var ph_a: float = float(ani.get("phase", 0.0))
		var kind_a: String = str(ani.get("kind", "stall"))
		var breath := sin(t * 1.65 + ph_a) * 0.014
		sp.scale = Vector3(1.0 - breath * 0.35, 1.0 + breath, 1.0)
		var base_p: Vector3 = ani.get("base_pos", holder.position)
		if kind_a == "horse":
			# Subtle calm head-nod / weight shift in the stall
			var shift := sin(t * 0.55 + ph_a) * 0.045
			var nod := maxf(0.0, sin(t * 1.15 + ph_a * 0.7) - 0.72) * 3.8
			holder.position = base_p + Vector3(shift, 0.0, 0.0)
			sp.rotation_degrees.z = nod
		elif kind_a == "cow":
			# Cow alternates peacefully between standing upright & lowering her head to munch straw!
			var alt_t: Texture2D = ani.get("alt_tex", null)
			var base_t: Texture2D = ani.get("base_tex", null)
			var cyc := fposmod(t + ph_a, 9.6)
			var want_graze := (alt_t != null and cyc >= 5.2)
			var want_tex: Texture2D = alt_t if want_graze else base_t
			if want_tex != null and sp.texture != want_tex:
				sp.texture = want_tex
				var sc_h: float = float(ani.get("scaled_h", 1.75)) * (0.86 if want_graze else 1.0)
				sp.pixel_size = sc_h / maxf(1.0, float(want_tex.get_height()))
				sp.offset = Vector2(-float(want_tex.get_width()) * 0.5, 0.0)
			var munch := sin(t * 5.6 + ph_a) * 0.012 if want_graze else 0.0
			sp.position.y = -0.02 + munch
			sp.rotation_degrees.z = sin(t * 0.7 + ph_a) * 0.6

	# Interior NPC click highlight flash!
	var base_mod := Color(1.0, 0.96, 0.90, 1.0)
	var flash_mod := Color(1.75, 1.62, 1.25, 1.0)
	for nkey in _npc_flash_timers.keys():
		var rem: float = float(_npc_flash_timers[nkey]) - delta
		var nnode: Node3D = _interior_npcs.get(nkey, null)
		var sp := nnode.get_node_or_null("Sprite") as Sprite3D if nnode else null
		if rem <= 0.0:
			_npc_flash_timers.erase(nkey)
			if sp:
				sp.modulate = base_mod
				var cm0 := sp.material_override as ShaderMaterial
				if cm0 != null: cm0.set_shader_parameter("sprite_tint", base_mod)
		else:
			_npc_flash_timers[nkey] = rem
			if sp:
				var k := sin(clampf(rem / 0.50, 0.0, 1.0) * PI)
				var tint := base_mod.lerp(flash_mod, k)
				sp.modulate = tint
				var cm1 := sp.material_override as ShaderMaterial
				if cm1 != null: cm1.set_shader_parameter("sprite_tint", tint)

func _sync_indoor_windmill_quest_highlight() -> void:
	if _int_id != "sunmeadow_windmill":
		return
	var show_q := (int(GameState.flags.get("pip_mill_stage", 0)) == 2 and GameState.get_item_qty("oak_mill_pin") >= 1)
	if player != null and is_instance_valid(player):
		for it in player.interactables:
			if str(it.get("kind", "")) == "windmill_gristmill":
				it["is_quest_objective"] = show_q
				it["label"] = "Fit Seasoned Oak Mill Pin into Stone Gristmill" if show_q else "Use Stone Gristmill (Mill Golden Wheat)"
				break
	if not show_q:
		if _mill_quest_fx_node != null and is_instance_valid(_mill_quest_fx_node):
			_mill_quest_fx_node.visible = false
		return
	if _mill_quest_fx_node == null or not is_instance_valid(_mill_quest_fx_node):
		_mill_quest_fx_node = Node3D.new()
		_mill_quest_fx_node.name = "IndoorGristmillQuestHighlight"
		_mill_quest_fx_node.position = Vector3(_indoor_mill_pos_xz.x, 0.0, _indoor_mill_pos_xz.y + 0.35)
		add_child(_mill_quest_fx_node)

		_mill_quest_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.62; torus.outer_radius = 0.78
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.90, 0.28, 0.95)
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.84, 0.22)
		rmat.emission_energy_multiplier = 2.4
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		torus.material = rmat
		_mill_quest_ring.mesh = torus
		_mill_quest_ring.rotation_degrees = Vector3(68.0, 0.0, 0.0)
		_mill_quest_ring.position = Vector3(0.0, 1.35, 0.25)
		_mill_quest_fx_node.add_child(_mill_quest_ring)

		_mill_quest_marker = Sprite3D.new()
		_mill_quest_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_mill_quest_marker.centered = true
		_mill_quest_marker.pixel_size = 0.0110
		_mill_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mill_quest_marker.shaded = false
		_mill_quest_marker.render_priority = 8
		_mill_quest_marker_base_y = 2.55
		_mill_quest_marker.position = Vector3(0.0, _mill_quest_marker_base_y, 0.32)
		_mill_quest_fx_node.add_child(_mill_quest_marker)
	_mill_quest_fx_node.visible = true

func _start_indoor_milling(qty: int) -> void:
	var avail := GameState.get_item_qty("golden_wheat")
	var cnt := mini(avail, maxi(1, qty))
	if cnt <= 0:
		hud.show_toast("You don't have any Golden Wheat to mill! Pick some up from Miller Pip across the river.")
		return
	if not GameState.can_add_item("wheat_flour", 1) and avail > 1:
		hud.show_toast("Your bag is full (%d/%d slots)! Free 1 slot before milling Golden Wheat." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
		return
	_indoor_mill_active = true
	_indoor_mill_remaining = cnt
	_indoor_mill_done = 0
	_indoor_mill_progress = 0.0
	_indoor_mill_anim_t = 0.0
	_mill_dust_cd = 0.16
	if player != null and is_instance_valid(player):
		player.reset_navigation()
		if player.has_method("face_toward_xz"):
			player.face_toward_xz(_indoor_mill_pos_xz)
		if player.has_method("set_cooking_stance"):
			player.set_cooking_stance(true, Vector3(_indoor_mill_pos_xz.x, 0.90, _indoor_mill_pos_xz.y), "mill")
	AudioManager.confirm()
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, "Milled Wheat Flour", "Sunmeadow Windmill", 0.0, _indoor_mill_remaining, _indoor_mill_done, 0, false)

func _stop_indoor_milling(toast_msg: String = "") -> void:
	var was_act := _indoor_mill_active
	var done_cnt := _indoor_mill_done
	_indoor_mill_active = false
	_indoor_mill_remaining = 0
	_indoor_mill_done = 0
	_indoor_mill_progress = 0.0
	if player != null and is_instance_valid(player):
		if player.has_method("set_cooking_stance") and player.is_cooking and not _indoor_cook_active:
			player.set_cooking_stance(false)
	if hud != null and hud.has_method("set_cooking_dock") and not _indoor_cook_active:
		hud.set_cooking_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)
	elif was_act and done_cnt > 0 and hud != null:
		hud.show_toast("Finished milling %d× Milled Wheat Flour at the Stone Gristmill." % done_cnt)

func _spawn_indoor_flour_puff() -> void:
	var base := Vector3(_indoor_mill_pos_xz.x, 0.95, _indoor_mill_pos_xz.y + 0.55)
	for _i in range(4):
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = randf_range(0.08, 0.15); sm.height = sm.radius * 2.0
		m.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.98, 0.94, 0.82, 0.78)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		m.position = base + Vector3(randf_range(-0.32, 0.32), randf_range(-0.10, 0.25), randf_range(-0.14, 0.24))
		add_child(m)
		_mill_flour_particles.append({
			"node": m, "mat": mat,
			"vel": Vector3(randf_range(-0.26, 0.26), randf_range(0.42, 0.86), randf_range(0.14, 0.36)),
			"age": 0.0, "life": randf_range(0.55, 0.90),
		})

func _update_indoor_milling(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		_stop_indoor_milling()
		return
	if player.has_method("set_cooking_stance") and not player.is_cooking:
		_stop_indoor_milling()
		return
	var p_xz := Vector2(player.global_position.x, player.global_position.z)
	if p_xz.distance_to(_indoor_mill_pos_xz) > 4.2 or player.velocity.length() > 0.25:
		_stop_indoor_milling()
		return
	if GameState.get_item_qty("golden_wheat") <= 0:
		_stop_indoor_milling("Out of Golden Wheat! Milled %d× Milled Wheat Flour." % _indoor_mill_done)
		return
	if not GameState.can_add_item("wheat_flour", 1) and GameState.get_item_qty("golden_wheat") > 1:
		_stop_indoor_milling("Bag full (%d/%d slots)! Free a slot to mill more flour." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
		return
	_indoor_mill_anim_t += delta
	_indoor_mill_progress += delta
	_mill_dust_cd -= delta
	if _mill_dust_cd <= 0.0:
		_mill_dust_cd = 0.42
		_spawn_indoor_flour_puff()
	if player.has_method("update_cooking_anim"):
		player.update_cooking_anim(_indoor_mill_anim_t * 0.65, "mill")
	var frac := clampf(_indoor_mill_progress / maxf(0.1, _indoor_mill_dur), 0.0, 1.0)
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, "Milled Wheat Flour", "Sunmeadow Windmill", frac, _indoor_mill_remaining, _indoor_mill_done, 0, false)
	if _indoor_mill_progress >= _indoor_mill_dur:
		_mill_progress_finish_indoor_sheaf()

func _mill_progress_finish_indoor_sheaf() -> void:
	_indoor_mill_progress -= _indoor_mill_dur
	if not GameState.consume_item("golden_wheat", 1):
		_stop_indoor_milling()
		return
	GameState.add_item("wheat_flour", 1)
	_indoor_mill_done += 1
	_indoor_mill_remaining -= 1
	if GameState.is_skill_unlocked("cooking"):
		GameState.add_skill_xp("cooking", 5, "wheat_flour", 1)
	_spawn_indoor_flour_puff()
	AudioManager.pickup()
	if hud != null and hud.has_method("show_overhead_note"):
		hud.show_overhead_note("1 Golden Wheat → 1 Milled Flour", Color(1.0, 0.94, 0.66))
	elif hud != null and hud.has_method("show_overhead_loot"):
		hud.show_overhead_loot("wheat_flour", 1, "1 Wheat → ")
	GameState.save_game()
	GameState.state_changed.emit()
	if _indoor_mill_remaining <= 0 or GameState.get_item_qty("golden_wheat") <= 0:
		var xp_note := " (+%d Cooking XP)" % (_indoor_mill_done * 5) if GameState.is_skill_unlocked("cooking") else ""
		_stop_indoor_milling("Milled %d× Golden Wheat into Milled Wheat Flour!%s" % [_indoor_mill_done, xp_note])

func _update_indoor_windmill_fx(delta: float, t: float) -> void:
	if _mill_quest_fx_node != null and is_instance_valid(_mill_quest_fx_node) and _mill_quest_fx_node.visible:
		if _mill_click_pulse > 0.0:
			_mill_click_pulse = maxf(0.0, _mill_click_pulse - delta * 2.4)
		var locked_on := (player != null and is_instance_valid(player) and str(player._pending_interact.get("kind", "")) == "windmill_gristmill")
		if _mill_quest_ring != null and is_instance_valid(_mill_quest_ring):
			var pop_b := sin(_mill_click_pulse * PI) * 0.42
			var sc := (1.06 if locked_on else 0.96) + 0.08 * sin(t * (7.0 if locked_on else 3.8)) + pop_b
			_mill_quest_ring.scale = Vector3(sc, 1.0, sc)
			var tm := _mill_quest_ring.mesh as TorusMesh
			if tm != null and tm.material is StandardMaterial3D:
				var rm := tm.material as StandardMaterial3D
				rm.emission_energy_multiplier = 5.2 if _mill_click_pulse > 0.05 else (3.6 if locked_on else 2.4)
				rm.albedo_color = Color(1.0, 0.98, 0.72, 1.0) if (_mill_click_pulse > 0.05 or locked_on) else Color(1.0, 0.90, 0.28, 0.95)
		if _mill_quest_marker != null and is_instance_valid(_mill_quest_marker):
			_mill_quest_marker.position.y = _mill_quest_marker_base_y + (sin(t * 3.6) * 0.5 + 0.5) * 0.20
	for i in range(_mill_flour_particles.size() - 1, -1, -1):
		var fp: Dictionary = _mill_flour_particles[i]
		fp["age"] = float(fp["age"]) + delta
		var nd: MeshInstance3D = fp["node"]
		if float(fp["age"]) >= float(fp["life"]) or nd == null or not is_instance_valid(nd):
			if nd != null and is_instance_valid(nd): nd.queue_free()
			_mill_flour_particles.remove_at(i)
			continue
		nd.position += (fp["vel"] as Vector3) * delta
		var u := float(fp["age"]) / maxf(0.01, float(fp["life"]))
		(fp["mat"] as StandardMaterial3D).albedo_color.a = (1.0 - u) * 0.78
		nd.scale = Vector3.ONE * (1.0 + u * 0.75)

# ==============================================================================
# APOTHECARY VESPERA'S BRASS ALEMBIC — QUEST OBJECTIVE BEACON & ANIMATED BREWING
# ==============================================================================
func _walk_to_alembic_station() -> void:
	if player == null or not is_instance_valid(player):
		hud.open_alchemy_modal(true)
		return
	var target_it: Dictionary = {}
	for it in player.interactables:
		if str(it.get("kind", "")) == "alembic_station":
			target_it = it
			break
	if target_it.is_empty():
		hud.open_alchemy_modal(true)
		return
	var p_xz := Vector2(player.global_position.x, player.global_position.z)
	if p_xz.distance_to(_indoor_alembic_walk_xz) <= 1.15:
		player.face_toward_xz(_indoor_alembic_pos_xz)
		hud.open_alchemy_modal(true)
		return
	if bool(target_it.get("is_quest_objective", false)):
		_alembic_click_pulse = 1.0
		AudioManager.quest_objective_click()
	player._set_click_destination(Vector3(_indoor_alembic_walk_xz.x, 0.0, _indoor_alembic_walk_xz.y))
	player._pending_interact = target_it

func _sync_indoor_alembic_quest_highlight() -> void:
	if _int_id != "alchemist_cabin":
		return
	var show_q := (int(GameState.flags.get("vespera_alchemy_stage", 0)) == 1) and not _indoor_brew_active
	if player != null and is_instance_valid(player):
		for it in player.interactables:
			if str(it.get("kind", "")) == "alembic_station":
				it["is_quest_objective"] = show_q
				it["label"] = "Brew Antidote Vial at Vespera's Brass Alembic" if show_q else "Brew Potions at Vespera's Brass Alembic (+10% Alchemy XP)"
				break
	if not show_q:
		if _alembic_quest_fx_node != null and is_instance_valid(_alembic_quest_fx_node):
			_alembic_quest_fx_node.visible = false
		return
	if _alembic_quest_fx_node == null or not is_instance_valid(_alembic_quest_fx_node):
		_alembic_quest_fx_node = Node3D.new()
		_alembic_quest_fx_node.name = "IndoorAlembicQuestHighlight"
		_alembic_quest_fx_node.position = Vector3(_indoor_alembic_pos_xz.x, 0.0, _indoor_alembic_pos_xz.y + 0.28)
		add_child(_alembic_quest_fx_node)

		_alembic_quest_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.56; torus.outer_radius = 0.72
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.90, 0.28, 0.95)
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.84, 0.22)
		rmat.emission_energy_multiplier = 2.4
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		torus.material = rmat
		_alembic_quest_ring.mesh = torus
		_alembic_quest_ring.rotation_degrees = Vector3(68.0, 0.0, 0.0)
		_alembic_quest_ring.position = Vector3(0.0, 2.05, 0.16)
		_alembic_quest_fx_node.add_child(_alembic_quest_ring)

		_alembic_quest_marker = Sprite3D.new()
		_alembic_quest_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_alembic_quest_marker.centered = true
		_alembic_quest_marker.pixel_size = 0.0110
		_alembic_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_alembic_quest_marker.shaded = false
		_alembic_quest_marker.render_priority = 8
		_alembic_quest_marker_base_y = 3.10
		_alembic_quest_marker.position = Vector3(0.0, _alembic_quest_marker_base_y, 0.22)
		_alembic_quest_fx_node.add_child(_alembic_quest_marker)
	_alembic_quest_fx_node.visible = true

func _start_indoor_brewing(recipe_id: String, qty: int, _at_cabin_table: bool = true) -> void:
	if _int_id != "alchemist_cabin":
		return
	var rec: Dictionary = {}
	for r_item: Dictionary in GameState.ALCHEMY_RECIPES:
		if str(r_item.get("id", "")) == recipe_id:
			rec = r_item
			break
	if rec.is_empty():
		return
	_indoor_brew_active = true
	_indoor_brew_recipe_id = recipe_id
	_indoor_brew_recipe_name = str(rec.get("name", recipe_id))
	_indoor_brew_remaining = maxi(1, qty)
	_indoor_brew_done = 0
	_indoor_brew_xp_total = 0
	_indoor_brew_progress = 0.0
	_indoor_brew_anim_t = 0.0
	_alembic_vapor_cd = 0.18
	_sync_indoor_alembic_quest_highlight()
	if player != null and is_instance_valid(player):
		player.reset_navigation()
		if player.has_method("face_toward_xz"):
			player.face_toward_xz(_indoor_alembic_pos_xz)
		if player.has_method("set_cooking_stance"):
			player.set_cooking_stance(true, Vector3(_indoor_alembic_pos_xz.x, 1.05, _indoor_alembic_pos_xz.y), "mill")
	AudioManager.confirm()
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, _indoor_brew_recipe_name, "Vespera's Brass Alembic", 0.0, _indoor_brew_remaining, _indoor_brew_done, 0, false)

func _stop_indoor_brewing(toast_msg: String = "") -> void:
	var was_act := _indoor_brew_active
	var done_cnt := _indoor_brew_done
	var rname := _indoor_brew_recipe_name
	_indoor_brew_active = false
	_indoor_brew_remaining = 0
	_indoor_brew_done = 0
	_indoor_brew_xp_total = 0
	_indoor_brew_progress = 0.0
	_sync_indoor_alembic_quest_highlight()
	if player != null and is_instance_valid(player):
		if player.has_method("set_cooking_stance") and player.is_cooking and not _indoor_cook_active and not _indoor_mill_active:
			player.set_cooking_stance(false)
	if hud != null and hud.has_method("set_cooking_dock") and not _indoor_cook_active and not _indoor_mill_active:
		hud.set_cooking_dock(false)
	if not toast_msg.is_empty() and hud != null:
		hud.show_toast(toast_msg)
	elif was_act and done_cnt > 0 and hud != null:
		hud.show_toast("Finished brewing %d× %s at Vespera's Brass Alembic." % [done_cnt, rname])

func _spawn_indoor_alembic_vapor(burst: bool = false) -> void:
	var base := Vector3(_indoor_alembic_pos_xz.x, 2.08, _indoor_alembic_pos_xz.y + 0.18)
	var cnt := 7 if burst else 3
	for _i in range(cnt):
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = randf_range(0.06, 0.12); sm.height = sm.radius * 2.0
		m.mesh = sm
		var mat := StandardMaterial3D.new()
		var tint_roll := randf()
		if tint_roll < 0.45:
			mat.albedo_color = Color(0.45, 0.96, 0.84, 0.82)
			mat.emission = Color(0.35, 0.95, 0.78)
		elif tint_roll < 0.80:
			mat.albedo_color = Color(0.58, 0.98, 0.56, 0.82)
			mat.emission = Color(0.45, 0.95, 0.48)
		else:
			mat.albedo_color = Color(1.0, 0.92, 0.48, 0.86)
			mat.emission = Color(1.0, 0.86, 0.35)
		mat.emission_enabled = true
		mat.emission_energy_multiplier = 1.8 if burst else 1.2
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		m.position = base + Vector3(randf_range(-0.34, 0.34), randf_range(-0.08, 0.24), randf_range(-0.14, 0.18))
		add_child(m)
		_alembic_vapor_particles.append({
			"node": m, "mat": mat,
			"vel": Vector3(randf_range(-0.22, 0.22), randf_range(0.55, 1.05), randf_range(0.08, 0.24)),
			"age": 0.0, "life": randf_range(0.55, 0.95),
		})

func _update_indoor_brewing(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		_stop_indoor_brewing()
		return
	if player.has_method("set_cooking_stance") and not player.is_cooking:
		_stop_indoor_brewing()
		return
	var p_xz := Vector2(player.global_position.x, player.global_position.z)
	if p_xz.distance_to(_indoor_alembic_pos_xz) > 4.2 or player.velocity.length() > 0.25:
		_stop_indoor_brewing()
		return
	_indoor_brew_anim_t += delta
	_indoor_brew_progress += delta
	_alembic_vapor_cd -= delta
	if _alembic_vapor_cd <= 0.0:
		_alembic_vapor_cd = 0.34
		_spawn_indoor_alembic_vapor(false)
	if player.has_method("update_cooking_anim"):
		player.update_cooking_anim(_indoor_brew_anim_t * 0.72, "mill")
	var frac := clampf(_indoor_brew_progress / maxf(0.1, _indoor_brew_dur), 0.0, 1.0)
	if hud != null and hud.has_method("set_cooking_dock"):
		hud.set_cooking_dock(true, _indoor_brew_recipe_name, "Vespera's Brass Alembic", frac, _indoor_brew_remaining, _indoor_brew_done, 0, false)
	if _indoor_brew_progress >= _indoor_brew_dur:
		_brew_progress_finish_indoor_potion()

func _brew_progress_finish_indoor_potion() -> void:
	_indoor_brew_progress -= _indoor_brew_dur
	var was_trial := (int(GameState.flags.get("vespera_alchemy_stage", 0)) == 1)
	var bres := GameState.execute_alchemy_brew(_indoor_brew_recipe_id, true)
	if not bool(bres.get("ok", false)):
		_stop_indoor_brewing(str(bres.get("msg", "Stopped brewing.")))
		return
	var qn := int(bres.get("qty", 1))
	var xp_g := int(bres.get("xp", 0))
	var nm_s := str(bres.get("name", _indoor_brew_recipe_name))
	_indoor_brew_done += qn
	_indoor_brew_xp_total += xp_g
	_indoor_brew_remaining -= 1
	_spawn_indoor_alembic_vapor(true)
	AudioManager.heal()
	if hud != null and hud.has_method("show_overhead_note"):
		var note := "+%d %s%s" % [qn, nm_s, (" (+%d XP)" % xp_g) if xp_g > 0 else ""]
		hud.show_overhead_note(note, Color(0.68, 1.0, 0.78))
	_sync_all_interior_markers()
	if _indoor_brew_remaining <= 0:
		if was_trial and int(GameState.flags.get("vespera_alchemy_stage", 0)) == 2:
			_stop_indoor_brewing("Brewed %d× %s! Bring it back to Apothecary Vespera to complete your Alchemy trial!" % [_indoor_brew_done, nm_s])
		else:
			var xp_note := " (+%d Alchemy XP)" % _indoor_brew_xp_total if _indoor_brew_xp_total > 0 else ""
			_stop_indoor_brewing("Brewed %d× %s at Vespera's Brass Alembic!%s" % [_indoor_brew_done, nm_s, xp_note])

func _update_indoor_alembic_fx(delta: float, t: float) -> void:
	if _alembic_quest_fx_node != null and is_instance_valid(_alembic_quest_fx_node) and _alembic_quest_fx_node.visible:
		if _alembic_click_pulse > 0.0:
			_alembic_click_pulse = maxf(0.0, _alembic_click_pulse - delta * 2.4)
		var locked_on := (player != null and is_instance_valid(player) and str(player._pending_interact.get("kind", "")) == "alembic_station")
		if _alembic_quest_ring != null and is_instance_valid(_alembic_quest_ring):
			var pop_b := sin(_alembic_click_pulse * PI) * 0.42
			var sc := (1.06 if locked_on else 0.96) + 0.08 * sin(t * (7.0 if locked_on else 3.8)) + pop_b
			_alembic_quest_ring.scale = Vector3(sc, 1.0, sc)
			var tm := _alembic_quest_ring.mesh as TorusMesh
			if tm != null and tm.material is StandardMaterial3D:
				var rm := tm.material as StandardMaterial3D
				rm.emission_energy_multiplier = 5.2 if _alembic_click_pulse > 0.05 else (3.6 if locked_on else 2.4)
				rm.albedo_color = Color(1.0, 0.98, 0.72, 1.0) if (_alembic_click_pulse > 0.05 or locked_on) else Color(1.0, 0.90, 0.28, 0.95)
		if _alembic_quest_marker != null and is_instance_valid(_alembic_quest_marker):
			_alembic_quest_marker.position.y = _alembic_quest_marker_base_y + (sin(t * 3.6) * 0.5 + 0.5) * 0.20
	for i in range(_alembic_vapor_particles.size() - 1, -1, -1):
		var vp: Dictionary = _alembic_vapor_particles[i]
		vp["age"] = float(vp["age"]) + delta
		var nd: MeshInstance3D = vp["node"]
		if float(vp["age"]) >= float(vp["life"]) or nd == null or not is_instance_valid(nd):
			if nd != null and is_instance_valid(nd): nd.queue_free()
			_alembic_vapor_particles.remove_at(i)
			continue
		nd.position += (vp["vel"] as Vector3) * delta
		var u := float(vp["age"]) / maxf(0.01, float(vp["life"]))
		(vp["mat"] as StandardMaterial3D).albedo_color.a = (1.0 - u) * 0.82
		nd.scale = Vector3.ONE * (1.0 + u * 0.85)

func _sync_indoor_maren_stove_quest_highlight() -> void:
	if _int_id != "kael_home":
		return
	var show_q := (_floor_idx == 1 and int(GameState.flags.get("maren_cook_stage", 0)) == 2)
	if player != null and is_instance_valid(player):
		for it in player.interactables:
			if str(it.get("kind", "")) == "maren_stove":
				it["is_quest_objective"] = show_q
				it["label"] = "Cook Minnow Skewer at Maren's Hearth Stove" if show_q else "Cook at Grandma Maren's Hearth Stove (+12% Safe)"
				break
	if not show_q:
		if _maren_stove_quest_fx_node != null and is_instance_valid(_maren_stove_quest_fx_node):
			_maren_stove_quest_fx_node.visible = false
		return
	if _maren_stove_quest_fx_node == null or not is_instance_valid(_maren_stove_quest_fx_node):
		var sxz := _maren_stove_door_xz()
		_maren_stove_quest_fx_node = Node3D.new()
		_maren_stove_quest_fx_node.name = "IndoorMarenStoveQuestHighlight"
		_maren_stove_quest_fx_node.position = Vector3(sxz.x, 0.0, sxz.y + 0.20)
		add_child(_maren_stove_quest_fx_node)

		_maren_stove_quest_ring = MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.52; torus.outer_radius = 0.68
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(1.0, 0.90, 0.28, 0.95)
		rmat.emission_enabled = true
		rmat.emission = Color(1.0, 0.84, 0.22)
		rmat.emission_energy_multiplier = 2.4
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		torus.material = rmat
		_maren_stove_quest_ring.mesh = torus
		_maren_stove_quest_ring.rotation_degrees = Vector3(68.0, 0.0, 0.0)
		_maren_stove_quest_ring.position = Vector3(0.0, 1.05, 0.16)
		_maren_stove_quest_fx_node.add_child(_maren_stove_quest_ring)

		_maren_stove_quest_marker = Sprite3D.new()
		_maren_stove_quest_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_maren_stove_quest_marker.centered = true
		_maren_stove_quest_marker.pixel_size = 0.0110
		_maren_stove_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_maren_stove_quest_marker.shaded = false
		_maren_stove_quest_marker.render_priority = 8
		_maren_stove_quest_marker_base_y = 2.25
		_maren_stove_quest_marker.position = Vector3(0.0, _maren_stove_quest_marker_base_y, 0.22)
		_maren_stove_quest_fx_node.add_child(_maren_stove_quest_marker)
	_maren_stove_quest_fx_node.visible = true

func _update_indoor_maren_stove_fx(delta: float, t: float) -> void:
	if _maren_stove_quest_fx_node != null and is_instance_valid(_maren_stove_quest_fx_node) and _maren_stove_quest_fx_node.visible:
		if _maren_stove_click_pulse > 0.0:
			_maren_stove_click_pulse = maxf(0.0, _maren_stove_click_pulse - delta * 2.4)
		var locked_on := (player != null and is_instance_valid(player) and str(player._pending_interact.get("kind", "")) == "maren_stove")
		if _maren_stove_quest_ring != null and is_instance_valid(_maren_stove_quest_ring):
			var pop_b := sin(_maren_stove_click_pulse * PI) * 0.42
			var sc := (1.06 if locked_on else 0.96) + 0.08 * sin(t * (7.0 if locked_on else 3.8)) + pop_b
			_maren_stove_quest_ring.scale = Vector3(sc, 1.0, sc)
			var tm := _maren_stove_quest_ring.mesh as TorusMesh
			if tm != null and tm.material is StandardMaterial3D:
				var rm := tm.material as StandardMaterial3D
				rm.emission_energy_multiplier = 5.2 if _maren_stove_click_pulse > 0.05 else (3.6 if locked_on else 2.4)
				rm.albedo_color = Color(1.0, 0.98, 0.72, 1.0) if (_maren_stove_click_pulse > 0.05 or locked_on) else Color(1.0, 0.90, 0.28, 0.95)
		if _maren_stove_quest_marker != null and is_instance_valid(_maren_stove_quest_marker):
			_maren_stove_quest_marker.position.y = _maren_stove_quest_marker_base_y + (sin(t * 3.6) * 0.5 + 0.5) * 0.20

func _make_heal_glow_tex() -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) + 0.5) / float(sz) * 2.0 - 1.0
			var ny := (float(y) + 0.5) / float(sz) * 2.0 - 1.0
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf(pow(maxf(0.0, 1.0 - d), 2.1), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)

func _play_healer_mira_heal_sequence() -> void:
	if _heal_aura_active:
		return
	_heal_aura_active = true
	_heal_aura_t = 0.0
	_heal_aura_healed_mid = false
	_heal_aura_orbs.clear()
	_heal_aura_rings.clear()
	_heal_aura_lights.clear()
	_heal_aura_floor_mat = null
	if _heal_aura_root != null and is_instance_valid(_heal_aura_root):
		_heal_aura_root.queue_free()

	if player != null and is_instance_valid(player):
		player.input_locked = true
	AudioManager.heal()

	# Safely gather exact world positions of Player, following Wildkin, and Healer Mira!
	var pts: Array[Vector3] = []
	var player_p := Vector3.ZERO
	if player != null and is_instance_valid(player):
		player_p = player.global_position
		pts.append(player_p)
	var follower_v: Variant = player.get("_follower_root") if (player != null and is_instance_valid(player)) else null
	var follower_p := Vector3.ZERO
	var has_follower := false
	if follower_v is Node3D and is_instance_valid(follower_v as Node3D) and (follower_v as Node3D).visible:
		follower_p = (follower_v as Node3D).global_position
		has_follower = true
		pts.append(follower_p)
	var mira_v: Variant = _interior_npcs.get("mira", null)
	var mira_p := player_p
	if mira_v is Node3D and is_instance_valid(mira_v as Node3D):
		mira_p = (mira_v as Node3D).global_position
		pts.append(mira_p)
	if pts.is_empty():
		pts.append(Vector3.ZERO)

	var center := Vector3.ZERO
	for p in pts:
		center += p
	center /= float(pts.size())
	center.y = 0.0
	_heal_aura_center = center

	var max_r := 1.15
	for p in pts:
		max_r = maxf(max_r, Vector2(p.x - center.x, p.z - center.z).length() + 0.55)
	max_r = clampf(max_r, 1.35, 2.35)

	_heal_aura_root = Node3D.new()
	_heal_aura_root.name = "HealerMiraAuraFX"
	add_child(_heal_aura_root)

	var glow_tex := _make_heal_glow_tex()

	# 1. Soft Luminous Golden-Emerald Floor Aura Halo encompassing Mira, You & Your Wildkin!
	var f_disc := MeshInstance3D.new()
	var fpm := PlaneMesh.new()
	fpm.size = Vector2(max_r * 2.4, max_r * 2.4)
	f_disc.mesh = fpm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_texture = glow_tex
	fmat.albedo_color = Color(0.56, 1.0, 0.78, 0.0)
	fmat.emission_enabled = true
	fmat.emission = Color(0.45, 0.98, 0.72)
	fmat.emission_energy_multiplier = 1.65
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	f_disc.material_override = fmat
	f_disc.position = Vector3(center.x, 0.05, center.z)
	f_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_heal_aura_root.add_child(f_disc)
	_heal_aura_floor_mat = fmat

	# 2. Warm Sanctuary Light gently illuminating the trio right on the floor!
	var lt := OmniLight3D.new()
	lt.light_color = Color(0.62, 1.0, 0.78)
	lt.light_energy = 0.0
	lt.omni_range = max_r * 2.8
	lt.omni_attenuation = 1.35
	lt.position = Vector3(center.x, 1.25, center.z + 0.25)
	_heal_aura_root.add_child(lt)
	_heal_aura_lights.append(lt)

	# 3. Circling Outer Floor Ring + Ascending Delicate Light Rings around Player & Wildkin!
	var ring_specs: Array = [
		{"pos": center, "r": max_r * 0.92, "y0": 0.08, "y1": 0.24, "s0": 0.72, "s1": 1.12, "col": Color(0.50, 1.0, 0.76, 1.0), "delay": 0.0},
		{"pos": player_p, "r": 0.68, "y0": 0.10, "y1": 2.05, "s0": 0.80, "s1": 1.22, "col": Color(1.0, 0.94, 0.56, 1.0), "delay": 0.08},
	]
	if has_follower:
		ring_specs.append({"pos": follower_p, "r": 0.58, "y0": 0.08, "y1": 1.45, "s0": 0.75, "s1": 1.20, "col": Color(0.46, 1.0, 0.74, 1.0), "delay": 0.14})
	for rs in ring_specs:
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		var rr := float(rs["r"])
		tor.inner_radius = rr * 0.90
		tor.outer_radius = rr
		tor.rings = 32
		tor.ring_segments = 8
		ring.mesh = tor
		var rmat := StandardMaterial3D.new()
		var rc: Color = rs["col"]
		rmat.albedo_color = Color(rc.r, rc.g, rc.b, 0.0)
		rmat.emission_enabled = true
		rmat.emission = Color(rc.r, rc.g, rc.b)
		rmat.emission_energy_multiplier = 2.6
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ring.material_override = rmat
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bp: Vector3 = rs["pos"]
		ring.position = Vector3(bp.x, float(rs["y0"]), bp.z)
		ring.scale = Vector3(float(rs["s0"]), 0.22, float(rs["s0"]))
		_heal_aura_root.add_child(ring)
		_heal_aura_rings.append({
			"node": ring, "mat": rmat, "base": bp,
			"y0": float(rs["y0"]), "y1": float(rs["y1"]),
			"s0": float(rs["s0"]), "s1": float(rs["s1"]),
			"delay": float(rs["delay"]),
		})

	# 4. 8 Orbiting Luminous Light Orbs (crisp glowing emerald/gold cores + soft additive halos!) spiraling smoothly around Mira, You & Your Wildkin!
	for oi in range(8):
		var is_gold := (oi % 2 == 1)
		var orb_root := Node3D.new()
		_heal_aura_root.add_child(orb_root)

		var dot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var dr := 0.085 if oi < 4 else 0.062
		sm.radius = dr
		sm.height = dr * 2.0
		dot.mesh = sm
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color(1.0, 0.88, 0.26, 0.0) if is_gold else Color(0.24, 0.98, 0.58, 0.0)
		dmat.emission_enabled = true
		dmat.emission = Color(1.0, 0.84, 0.22) if is_gold else Color(0.18, 0.96, 0.52)
		dmat.emission_energy_multiplier = 3.8
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dot.material_override = dmat
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		orb_root.add_child(dot)

		var core := Sprite3D.new()
		core.texture = glow_tex
		core.centered = true
		core.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		core.shaded = false
		core.pixel_size = (0.72 if oi < 4 else 0.48) / 64.0
		core.render_priority = 8
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cmat := StandardMaterial3D.new()
		cmat.albedo_texture = glow_tex
		cmat.albedo_color = Color(1.0, 0.90, 0.36, 0.0) if is_gold else Color(0.28, 1.0, 0.62, 0.0)
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		cmat.billboard_keep_scale = true
		cmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		core.material_override = cmat
		orb_root.add_child(core)

		_heal_aura_orbs.append({
			"node": orb_root,
			"mat": cmat,
			"dot_mat": dmat,
			"ang0": float(oi) * (TAU / 8.0),
			"radius": max_r * (0.94 if oi < 4 else 0.62),
			"speed": 6.2 if oi < 4 else -4.8,
			"y0": 0.22 + float(oi % 4) * 0.14,
			"y1": 2.05 + float(oi % 3) * 0.22,
		})

func _update_healer_mira_aura(delta: float) -> void:
	_heal_aura_t += delta
	var frac := clampf(_heal_aura_t / maxf(0.1, _heal_aura_dur), 0.0, 1.0)
	var env := sin(frac * PI)

	if _heal_aura_floor_mat != null:
		_heal_aura_floor_mat.albedo_color.a = env * 0.42

	for lt in _heal_aura_lights:
		if lt != null and is_instance_valid(lt):
			lt.light_energy = env * 3.2

	for r in _heal_aura_rings:
		var rn: Node3D = r["node"]
		var rm: StandardMaterial3D = r["mat"]
		if rn == null or not is_instance_valid(rn):
			continue
		var rf := clampf((_heal_aura_t - float(r["delay"])) / maxf(0.1, _heal_aura_dur - float(r["delay"])), 0.0, 1.0)
		var renv := sin(rf * PI)
		var bp: Vector3 = r["base"]
		rn.position = Vector3(bp.x, lerpf(float(r["y0"]), float(r["y1"]), rf), bp.z)
		var sc := lerpf(float(r["s0"]), float(r["s1"]), rf)
		rn.scale = Vector3(sc, 0.22, sc)
		rm.albedo_color.a = renv * 0.85

	for o in _heal_aura_orbs:
		var on: Node3D = o["node"]
		var om: StandardMaterial3D = o["mat"]
		if on == null or not is_instance_valid(on):
			continue
		var ang := float(o["ang0"]) + _heal_aura_t * float(o["speed"])
		var rad := float(o["radius"]) * (0.95 + 0.10 * sin(_heal_aura_t * 4.5 + float(o["ang0"])))
		var oy := lerpf(float(o["y0"]), float(o["y1"]), frac) + sin(_heal_aura_t * 5.0 + float(o["ang0"])) * 0.10
		on.position = Vector3(_heal_aura_center.x + cos(ang) * rad, oy, _heal_aura_center.z + sin(ang) * rad)
		om.albedo_color.a = env * 0.96
		var dm: StandardMaterial3D = o.get("dot_mat", null)
		if dm != null:
			dm.albedo_color.a = env * 0.98

	if not _heal_aura_healed_mid and _heal_aura_t >= 0.72:
		_heal_aura_healed_mid = true
		GameState.heal_party_full()
		GameState.save_game()
		GameState.state_changed.emit()
		if hud != null:
			hud.show_toast("✨ Healer Mira restored your Wildkin team to full HP!")

	if _heal_aura_t >= _heal_aura_dur:
		_heal_aura_active = false
		if _heal_aura_root != null and is_instance_valid(_heal_aura_root):
			_heal_aura_root.queue_free()
		_heal_aura_root = null
		_heal_aura_orbs.clear()
		_heal_aura_rings.clear()
		_heal_aura_lights.clear()
		_heal_aura_floor_mat = null
		if player != null and is_instance_valid(player):
			player.input_locked = false
		if hud != null:
			hud.open_dialogue(
				"Healer Mira",
				["There — all better! Your Wildkin team is back at full health and ready for the trail. Travel safely, %s!" % GameState.player_name],
				"res://assets/sprites/npc_hd2d/npc-healer-mira.png",
				[],
				func():
					if player != null and is_instance_valid(player):
						player.input_locked = false
			)
