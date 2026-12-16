extends Node3D

# Cozy Multi-Room & Two-Story Furnished HD-2D Building Interior Controller!
# Features:
# - Spacious 18x13 oak-plank interiors with timber wainscoting, sunlit windows, and woven rugs
# - Animated crackling fireplaces (rising flame/ember particles + live flickering warm firelight!)
# - Full home zones: Kitchen (hutch + steaming hearth stove), Dining Table & Chairs, Living Parlor, Bedroom
# - Walkable 2nd Floor (Upstairs Loft / Bedroom / Guild Archives!) via wooden staircase on two-story buildings
# - 100% Unified ~6.5-head Storybook HD-2D Interior NPCs matching Wayfarer M1 with mutual face-to-face greeting

const PlayerScript := preload("res://scripts/player_controller.gd")
const HudScript := preload("res://scripts/hud_controller.gd")

const TWO_STORY_IDS := ["wayfarer_lab", "sanctuary_lodge", "sunmeadow_home", "kael_home", "orin_cottage"]

var player: CharacterBody3D
var hud: CanvasLayer
var _int_id: String = "wayfarer_lab"
var _floor_idx: int = 1 # 1 = Ground Floor, 2 = Upstairs 2nd Floor
var _room_root: Node3D = null
var _pedestal_nodes: Dictionary = {}
var _fire_lights: Array[Dictionary] = []
var _interior_npcs: Dictionary = {}

func _ready() -> void:
	_int_id = GameState.current_interior_id
	if _int_id.is_empty():
		_int_id = "wayfarer_lab"

	_setup_lighting()

	hud = HudScript.new()
	add_child(hud)

	player = PlayerScript.new()
	player.is_interior_mode = true
	player.position = Vector3(0.0, 0.15, 4.2)
	add_child(player)

	var cam := Camera3D.new()
	cam.name = "InteriorCamera"
	cam.fov = 38.0
	add_child(cam)
	player.attach_camera(cam)

	hud.modal_state_changed.connect(func(is_open: bool): player.input_locked = is_open)
	hud.mobile_vector_changed.connect(func(v: Vector2): player.mobile_move_vec = v)
	hud.mobile_interact_pressed.connect(func():
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		Input.parse_input_event(ev)
	)
	player.nearest_prompt_changed.connect(hud.set_prompt_text)
	player.interact_triggered.connect(_on_interact)

	_load_floor(1, Vector3(0.0, 0.15, 4.2))

func _get_interior_title(int_id: String) -> String:
	for d in GameState.BUILDING_DOORS:
		if str(d["id"]) == int_id:
			return str(d["name"])
	return "Sunmeadow Cottage"

func _setup_lighting() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.06, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.85, 0.70)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.94
	we.environment = env
	add_child(we)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48.0, 22.0, 0.0)
	light.light_color = Color(1.0, 0.91, 0.76)
	light.light_energy = 0.78
	light.shadow_enabled = true
	add_child(light)

func _load_floor(floor_num: int, spawn_pos: Vector3) -> void:
	_floor_idx = floor_num
	if _room_root != null:
		_room_root.queue_free()
	_room_root = Node3D.new()
	_room_root.name = "FloorRoot_%d" % floor_num
	add_child(_room_root)

	_pedestal_nodes.clear()
	_fire_lights.clear()
	_interior_npcs.clear()
	player.interactables.clear()

	_build_room_shell(_int_id, floor_num)
	if floor_num == 1:
		_furnish_ground_floor(_int_id)
		_register_exit_mat()
	else:
		_furnish_second_floor(_int_id)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	player._snap_camera_immediate()

	var title := _get_interior_title(_int_id)
	if floor_num == 2:
		title += " — 2nd Floor"
	hud.set_location_name(title)

func _build_room_shell(int_id: String, floor_num: int) -> void:
	# Hand-Painted Oak Plank Floorboards (or Stone Flagstones on Guildhall / Sanctuary ground floor)
	var floor_tex_path := "res://assets/textures/tex-bridge-planks.jpg"
	var floor_tint := Color(0.88, 0.76, 0.60)
	var uv_sc := Vector3(5.2, 4.2, 1.0)
	if floor_num == 1 and int_id in ["wayfarer_lab", "sanctuary_lodge"]:
		floor_tex_path = "res://assets/textures/tex-cobble.jpg"
		floor_tint = Color(0.82, 0.76, 0.66)
		uv_sc = Vector3(5.0, 4.0, 1.0)
	elif int_id == "sunmeadow_barn":
		floor_tex_path = "res://assets/textures/tex-bridge-planks.jpg"
		floor_tint = Color(0.70, 0.56, 0.40)

	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = floor_tint
	fmat.albedo_texture = GameState.load_tex(floor_tex_path)
	fmat.uv1_scale = uv_sc
	fmat.roughness = 0.86

	var floor_mi := MeshInstance3D.new()
	var fmesh := BoxMesh.new()
	fmesh.size = Vector3(18.0, 0.4, 12.6)
	floor_mi.mesh = fmesh
	floor_mi.material_override = fmat
	floor_mi.position = Vector3(0.0, -0.2, 0.2)
	_room_root.add_child(floor_mi)

	var fsb := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var fbs := BoxShape3D.new()
	fbs.size = Vector3(18.0, 0.4, 12.6)
	fcs.shape = fbs
	fsb.add_child(fcs)
	floor_mi.add_child(fsb)

	# Warm Half-Timber Cottage Walls + Dark Timber Baseboard Molding
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.94, 0.88, 0.78)
	wmat.albedo_texture = GameState.load_tex("res://assets/textures/tex-wall-timber.jpg")
	wmat.uv1_triplanar = true
	wmat.uv1_world_triplanar = true
	wmat.uv1_scale = Vector3(0.30, 0.30, 0.30)
	wmat.roughness = 0.88

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.56, 0.42, 0.28)
	trim_mat.albedo_texture = GameState.load_tex("res://assets/textures/tex-wood-timber.jpg")
	trim_mat.uv1_triplanar = true
	trim_mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	trim_mat.roughness = 0.86

	var back_wall := MeshInstance3D.new()
	var bw := BoxMesh.new(); bw.size = Vector3(18.0, 4.8, 0.45)
	back_wall.mesh = bw; back_wall.material_override = wmat
	back_wall.position = Vector3(0.0, 2.4, -6.0)
	_room_root.add_child(back_wall)

	var base_trim := MeshInstance3D.new()
	var bt := BoxMesh.new(); bt.size = Vector3(17.8, 0.42, 0.54)
	base_trim.mesh = bt; base_trim.material_override = trim_mat
	base_trim.position = Vector3(0.0, 0.21, -5.94)
	_room_root.add_child(base_trim)

	for sx in [-1.0, 1.0]:
		var sw := MeshInstance3D.new()
		var sm := BoxMesh.new(); sm.size = Vector3(0.45, 4.8, 12.6)
		sw.mesh = sm; sw.material_override = wmat
		sw.position = Vector3(sx * 9.0, 2.4, 0.2)
		_room_root.add_child(sw)

		var sbt := MeshInstance3D.new()
		var sbm := BoxMesh.new(); sbm.size = Vector3(0.54, 0.42, 12.4)
		sbt.mesh = sbm; sbt.material_override = trim_mat
		sbt.position = Vector3(sx * 8.94, 0.21, 0.2)
		_room_root.add_child(sbt)

	# Two Cozy Sunlit Cottage Windows on the Back Wall (casting warm daylight!)
	if int_id != "sunmeadow_barn":
		for wx in [-4.2, 4.2]:
			_add_cottage_window(Vector3(wx, 2.45, -5.74), trim_mat)

	# Cozy Woven Welcome Mat at the Ground Floor Exit (warm burgundy & antique gold — subtle, not neon!)
	if floor_num == 1:
		_add_woven_rug(Vector2(0.0, 5.2), Vector2(3.0, 1.45), Color(0.52, 0.24, 0.18), Color(0.76, 0.62, 0.34))

func _add_cottage_window(pos: Vector3, frame_mat: Material) -> void:
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new(); fm.size = Vector3(2.1, 1.65, 0.14)
	frame.mesh = fm; frame.material_override = frame_mat
	frame.position = pos
	_room_root.add_child(frame)

	var pane := MeshInstance3D.new()
	var pm := BoxMesh.new(); pm.size = Vector3(1.78, 1.32, 0.16)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.98, 0.92, 0.72)
	gmat.emission_enabled = true
	gmat.emission = Color(1.0, 0.90, 0.66)
	gmat.emission_energy_multiplier = 0.85
	pane.mesh = pm; pane.material_override = gmat
	pane.position = pos + Vector3(0.0, 0.0, 0.02)
	_room_root.add_child(pane)

	# Wooden window crossbars
	var bar_v := MeshInstance3D.new()
	var bv := BoxMesh.new(); bv.size = Vector3(0.10, 1.42, 0.20)
	bar_v.mesh = bv; bar_v.material_override = frame_mat
	bar_v.position = pos + Vector3(0.0, 0.0, 0.04)
	_room_root.add_child(bar_v)

	var bar_h := MeshInstance3D.new()
	var bh := BoxMesh.new(); bh.size = Vector3(1.86, 0.10, 0.20)
	bar_h.mesh = bh; bar_h.material_override = frame_mat
	bar_h.position = pos + Vector3(0.0, 0.0, 0.04)
	_room_root.add_child(bar_h)

func _add_woven_rug(xz: Vector2, sz: Vector2, inner_col: Color, border_col: Color) -> void:
	var weave_tex := GameState.load_tex("res://assets/textures/tex-roof-thatch.jpg")
	var outer := MeshInstance3D.new()
	var om := BoxMesh.new(); om.size = Vector3(sz.x, 0.026, sz.y)
	var omat := StandardMaterial3D.new()
	omat.albedo_color = border_col
	omat.albedo_texture = weave_tex
	omat.uv1_scale = Vector3(3.5, 2.5, 1.0)
	omat.roughness = 0.94
	outer.mesh = om; outer.material_override = omat
	outer.position = Vector3(xz.x, 0.013, xz.y)
	_room_root.add_child(outer)

	var inner := MeshInstance3D.new()
	var im := BoxMesh.new(); im.size = Vector3(sz.x - 0.36, 0.034, sz.y - 0.32)
	var imat := StandardMaterial3D.new()
	imat.albedo_color = inner_col
	imat.albedo_texture = weave_tex
	imat.uv1_scale = Vector3(4.5, 3.5, 1.0)
	imat.roughness = 0.95
	inner.mesh = im; inner.material_override = imat
	inner.position = Vector3(xz.x, 0.017, xz.y)
	_room_root.add_child(inner)

	if sz.x > 4.0:
		var trim := MeshInstance3D.new()
		var tm := BoxMesh.new(); tm.size = Vector3(sz.x - 1.15, 0.038, sz.y - 1.05)
		var tmat := StandardMaterial3D.new()
		tmat.albedo_color = border_col.darkened(0.18)
		tmat.albedo_texture = weave_tex
		tmat.uv1_scale = Vector3(3.0, 2.0, 1.0)
		tmat.roughness = 0.95
		trim.mesh = tm; trim.material_override = tmat
		trim.position = Vector3(xz.x, 0.019, xz.y)
		_room_root.add_child(trim)

		var center := MeshInstance3D.new()
		var cm := BoxMesh.new(); cm.size = Vector3(sz.x - 1.42, 0.042, sz.y - 1.32)
		center.mesh = cm; center.material_override = imat
		center.position = Vector3(xz.x, 0.021, xz.y)
		_room_root.add_child(center)

func _place_prop(tex_path: String, xz: Vector2, height: float, flip_h := false, col_size := Vector3.ZERO) -> Node3D:
	var holder := Node3D.new()
	holder.position = Vector3(xz.x, 0.0, xz.y)
	_room_root.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	var tex := GameState.load_tex(tex_path)
	if tex != null:
		sp.texture = tex
		sp.pixel_size = height / maxf(1.0, float(tex.get_height()))
		sp.centered = false
		sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	sp.position = Vector3(0.0, -0.02, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.45
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = Color(1.0, 0.97, 0.92, 1.0)
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	# Grounded Contact AO oval right under furniture & NPCs!
	var ao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var ao_w := clampf(height * 0.72, 0.95, 3.2)
	pm.size = Vector2(ao_w, ao_w * 0.52)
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

	if col_size != Vector3.ZERO:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = col_size
		cs.shape = bs
		sb.position = Vector3(0.0, col_size.y * 0.5, -col_size.z * 0.15)
		sb.add_child(cs)
		holder.add_child(sb)

	return holder

func _place_animated_fireplace(xz: Vector2, height: float = 3.2) -> Node3D:
	var fp := _place_prop("res://assets/sprites/prop-int-fireplace.png", xz, height, false, Vector3(2.4, 2.6, 0.9))

	# Animated Rising Fire Flames & Glowing Embers right inside the hearth!
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.58, 0.14, 0.90)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.48, 0.10)
	flame_mat.emission_energy_multiplier = 2.6
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fm := SphereMesh.new()
	fm.radius = 0.11; fm.height = 0.20; fm.radial_segments = 6; fm.rings = 4
	fm.material = flame_mat

	var flames := CPUParticles3D.new()
	flames.name = "HearthFlames"
	flames.position = Vector3(0.0, 0.52, 0.36)
	flames.amount = 22
	flames.lifetime = 0.72
	flames.mesh = fm
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flames.emission_box_extents = Vector3(0.36, 0.08, 0.12)
	flames.direction = Vector3(0.0, 1.0, 0.0)
	flames.spread = 18.0
	flames.initial_velocity_min = 0.55
	flames.initial_velocity_max = 1.20
	flames.gravity = Vector3(0.0, 0.35, 0.0)
	flames.scale_amount_min = 0.45
	flames.scale_amount_max = 1.10
	fp.add_child(flames)

	# Flickering Warm Orange Firelight casting cozy hearth glow across the room!
	var fl := OmniLight3D.new()
	fl.position = Vector3(0.0, 1.05, 0.85)
	fl.light_color = Color(1.0, 0.66, 0.28)
	fl.light_energy = 2.4
	fl.omni_range = 11.5
	fp.add_child(fl)
	_fire_lights.append({"light": fl, "base": 2.4, "phase": xz.x * 1.3})
	return fp

func _place_kitchen_stove(xz: Vector2) -> Node3D:
	var st := _place_prop("res://assets/sprites/prop-int-stove.png", xz, 1.95, false, Vector3(2.0, 1.6, 1.2))
	# Gentle rising steam wisps from the simmering copper pot!
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.96, 0.95, 0.92, 0.42)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sm := SphereMesh.new()
	sm.radius = 0.09; sm.height = 0.18; sm.radial_segments = 6; sm.rings = 4
	sm.material = smat
	var steam := CPUParticles3D.new()
	steam.position = Vector3(-0.28, 1.48, 0.18)
	steam.amount = 10
	steam.lifetime = 1.35
	steam.mesh = sm
	steam.direction = Vector3(0.0, 1.0, 0.0)
	steam.spread = 14.0
	steam.initial_velocity_min = 0.35
	steam.initial_velocity_max = 0.65
	steam.gravity = Vector3(0.0, 0.12, 0.0)
	st.add_child(steam)

	var glow := OmniLight3D.new()
	glow.position = Vector3(-0.25, 0.55, 0.6)
	glow.light_color = Color(1.0, 0.58, 0.20)
	glow.light_energy = 1.05
	glow.omni_range = 4.5
	st.add_child(glow)
	_fire_lights.append({"light": glow, "base": 1.05, "phase": 2.4})
	return st

func _place_stairs(xz: Vector2, going_up: bool) -> void:
	_place_prop("res://assets/sprites/prop-int-stairs-up.png", xz, 3.15, not going_up, Vector3(2.2, 2.4, 1.6))
	player.interactables.append({
		"kind": "stairs_up" if going_up else "stairs_down",
		"label": "Climb Upstairs (2nd Floor)" if going_up else "Walk Downstairs (1st Floor)",
		"pos_xz": xz,
		"walk_xz": xz + Vector2(0.0, 1.7),
		"ring_xz": xz,
		"click_radius": 2.0,
	})

func _place_npc(npc_key: String, sprite_path: String, xz: Vector2, height: float = 2.22, flip_h := false) -> Node3D:
	var n := _place_prop(sprite_path, xz, height, flip_h)
	_interior_npcs[npc_key] = n
	return n

# ==============================================================================
# GROUND FLOOR FURNISHING (Rich Multi-Zone Storybook Homes & Halls!)
# ==============================================================================
func _furnish_ground_floor(int_id: String) -> void:
	match int_id:
		"wayfarer_lab":
			# Wildbound Guildhall — Grand Hall + Animated Hearth + Unified Aldric + 3 Starter Pedestals + Stairs to Archives!
			_add_woven_rug(Vector2(0.0, -0.4), Vector2(8.8, 4.6), Color(0.18, 0.34, 0.38), Color(0.84, 0.68, 0.30))
			_place_animated_fireplace(Vector2(0.0, -5.2), 3.35)
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(-3.2, -5.2), 3.1, false, Vector3(1.8, 2.4, 0.8))
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(3.2, -5.2), 3.1, false, Vector3(1.8, 2.4, 0.8))
			_place_prop("res://assets/sprites/prop-int-armchair.png", Vector2(-6.8, 1.8), 2.0, false, Vector3(1.6, 1.5, 1.3))
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(7.2, 3.6), 2.1)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(-7.2, 3.8), 2.1)
			_place_stairs(Vector2(-7.0, -4.4), true)

			_place_npc("aldric", "res://assets/sprites/npc_hd2d/npc-guildmaster-aldric.png", Vector2(-4.4, -1.6), 2.28)
			player.interactables.append({
				"kind": "aldric", "npc_key": "aldric",
				"label": "Speak with Guildmaster Aldric",
				"pos_xz": Vector2(-4.4, -1.6), "walk_xz": Vector2(-3.2, -0.3), "ring_xz": Vector2(-4.4, -1.6), "click_radius": 1.6,
			})
			_build_starter_pedestals()

		"sanctuary_lodge":
			# Sanctuary Lodge — Healing Fountain + Unified Healer Mira + Recovery Beds + Apothecary + 2nd Floor Loft!
			_add_woven_rug(Vector2(0.0, 0.4), Vector2(6.8, 4.4), Color(0.24, 0.42, 0.34), Color(0.84, 0.76, 0.50))
			_place_prop("res://assets/sprites/prop-int-fountain.png", Vector2(0.0, -4.4), 3.2, false, Vector3(2.2, 2.2, 1.6))
			_place_prop("res://assets/sprites/prop-int-healer-bed.png", Vector2(-5.4, -1.0), 2.35, false, Vector3(2.0, 1.4, 2.4))
			_place_prop("res://assets/sprites/prop-int-healer-bed.png", Vector2(5.4, -1.0), 2.35, true, Vector3(2.0, 1.4, 2.4))
			_place_prop("res://assets/sprites/prop-int-apothecary.png", Vector2(5.8, -5.0), 3.0, false, Vector3(2.2, 2.4, 0.9))
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(-7.2, 3.6), 2.0)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(7.2, 3.6), 2.0)
			_place_stairs(Vector2(-7.0, -4.4), true)

			_place_npc("mira", "res://assets/sprites/npc_hd2d/npc-healer-mira.png", Vector2(0.0, -1.5), 2.20)
			player.interactables.append({
				"kind": "healer", "npc_key": "mira",
				"label": "Speak with Healer Mira (Free Full Heal)",
				"pos_xz": Vector2(0.0, -1.5), "walk_xz": Vector2(0.0, 0.0), "ring_xz": Vector2(0.0, -1.5), "click_radius": 1.8,
			})

		"outfitter_shop":
			# Outfitter Supply Shop — Centered Counter + Unified Merchant Corin + Display Cases + Warm Hearth!
			_add_woven_rug(Vector2(0.0, 1.2), Vector2(6.4, 3.6), Color(0.46, 0.28, 0.16), Color(0.84, 0.68, 0.34))
			_place_prop("res://assets/sprites/prop-int-apothecary.png", Vector2(-4.6, -5.2), 3.1, false, Vector3(2.2, 2.4, 0.9))
			_place_animated_fireplace(Vector2(4.8, -5.2), 3.0)
			_place_prop("res://assets/sprites/prop-int-counter.png", Vector2(0.0, -2.4), 2.35, false, Vector3(3.4, 1.4, 1.2))
			_place_prop("res://assets/sprites/prop-int-display-case.png", Vector2(-5.8, 0.4), 2.4, false, Vector3(2.2, 1.8, 1.2))
			_place_prop("res://assets/sprites/prop-int-display-case.png", Vector2(5.8, 0.4), 2.4, true, Vector3(2.2, 1.8, 1.2))
			_place_prop("res://assets/sprites/prop-bakery-barrels.png", Vector2(-6.8, 3.4), 1.45)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(7.0, 3.6), 2.0)

			_place_npc("corin", "res://assets/sprites/npc_hd2d/npc-merchant-corin.png", Vector2(0.0, -3.5), 2.26)
			player.interactables.append({
				"kind": "shop", "npc_key": "corin",
				"label": "Trade with Merchant Corin",
				"pos_xz": Vector2(0.0, -2.4), "walk_xz": Vector2(0.0, -0.7), "ring_xz": Vector2(0.0, -2.4), "click_radius": 2.2,
				"shop_title": "Outfitter Supply Shop",
				"stock": ["aether_prism", "herb_tonic", "super_tonic", "earthworm_bait", "wooden_rod"],
			})

		"talia_cottage":
			# Baker Talia's Hearth Bakery — Crackling Hearth + Stove + Kitchen Hutch + Pastry Counter + Cozy Cafe Tables!
			_add_woven_rug(Vector2(-3.4, 1.0), Vector2(4.8, 3.4), Color(0.56, 0.28, 0.20), Color(0.88, 0.74, 0.40))
			_place_animated_fireplace(Vector2(-5.0, -5.2), 3.1)
			_place_kitchen_stove(Vector2(-1.4, -4.8))
			_place_prop("res://assets/sprites/prop-int-kitchen-hutch.png", Vector2(5.6, -5.0), 2.75, false, Vector3(2.4, 2.2, 1.0))
			_place_prop("res://assets/sprites/prop-int-counter.png", Vector2(2.4, -2.4), 2.25, false, Vector3(3.2, 1.4, 1.2))
			_place_prop("res://assets/sprites/prop-int-dining-table.png", Vector2(-4.2, 1.2), 2.15, false, Vector3(2.6, 1.2, 1.6))
			_place_prop("res://assets/sprites/prop-int-dining-table.png", Vector2(4.8, 1.8), 2.15, true, Vector3(2.6, 1.2, 1.6))
			_place_prop("res://assets/sprites/prop-bakery-barrels.png", Vector2(-7.0, 3.6), 1.4)

			_place_npc("talia", "res://assets/sprites/npc_hd2d/npc-baker-talia.png", Vector2(2.4, -3.5), 2.18)
			player.interactables.append({
				"kind": "shop", "npc_key": "talia",
				"label": "Buy Fresh Pastries from Baker Talia",
				"pos_xz": Vector2(2.4, -2.4), "walk_xz": Vector2(2.4, -0.7), "ring_xz": Vector2(2.4, -2.4), "click_radius": 2.2,
				"shop_title": "Talia's Hearth Bakery",
				"stock": ["sunberry_tart", "crisp_sunapple", "blossom_peach"],
			})

		"sunmeadow_home":
			# Your Home Cottage — 1st Floor: Living Parlor + Animated Fireplace + Full Kitchen + Dining Room + Stairs Up!
			_add_woven_rug(Vector2(-3.2, 0.6), Vector2(5.4, 3.8), Color(0.24, 0.40, 0.30), Color(0.84, 0.70, 0.36))
			_add_woven_rug(Vector2(4.2, 1.2), Vector2(4.6, 3.4), Color(0.50, 0.30, 0.18), Color(0.82, 0.68, 0.38))
			_place_stairs(Vector2(-7.0, -4.4), true)
			_place_animated_fireplace(Vector2(-1.4, -5.2), 3.15)
			_place_kitchen_stove(Vector2(2.8, -4.9))
			_place_prop("res://assets/sprites/prop-int-kitchen-hutch.png", Vector2(6.2, -5.0), 2.75, false, Vector3(2.4, 2.2, 1.0))
			_place_prop("res://assets/sprites/prop-int-dining-table.png", Vector2(4.2, 1.2), 2.20, false, Vector3(2.6, 1.2, 1.6))
			_place_prop("res://assets/sprites/prop-int-armchair.png", Vector2(-4.4, 0.4), 2.05, false, Vector3(1.6, 1.5, 1.3))
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(-4.6, -5.1), 2.95, false, Vector3(1.8, 2.4, 0.8))
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(-7.2, 3.6), 1.95)
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(7.2, 3.6), 1.95)

		"kael_home":
			# Kael's Family Cottage — 1st Floor: Living/Kitchen/Dining + Unified Rival Kael + Stairs to 2nd Floor!
			_add_woven_rug(Vector2(0.0, 0.8), Vector2(6.6, 4.0), Color(0.24, 0.32, 0.46), Color(0.86, 0.72, 0.38))
			_place_stairs(Vector2(-7.0, -4.4), true)
			_place_animated_fireplace(Vector2(-1.0, -5.2), 3.1)
			_place_kitchen_stove(Vector2(3.0, -4.9))
			_place_prop("res://assets/sprites/prop-int-kitchen-hutch.png", Vector2(6.2, -5.0), 2.75, false, Vector3(2.4, 2.2, 1.0))
			_place_prop("res://assets/sprites/prop-int-dining-table.png", Vector2(4.4, 1.2), 2.20, false, Vector3(2.6, 1.2, 1.6))
			_place_prop("res://assets/sprites/prop-int-armchair.png", Vector2(-5.2, 1.2), 2.05, false, Vector3(1.6, 1.5, 1.3))
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(-4.4, -5.1), 2.95, false, Vector3(1.8, 2.4, 0.8))

			_place_npc("kael", "res://assets/sprites/npc_hd2d/npc-rival-kael.png", Vector2(-0.6, -0.8), 2.22)
			player.interactables.append({
				"kind": "resident", "npc_key": "kael",
				"label": "Talk to Kael",
				"pos_xz": Vector2(-0.6, -0.8), "walk_xz": Vector2(-0.6, 0.7), "ring_xz": Vector2(-0.6, -0.8), "click_radius": 1.6,
				"speaker": "Kael", "portrait": "res://assets/sprites/npc_hd2d/npc-rival-kael.png",
				"lines": [
					"Hey %s! Did you just check out our upstairs loft too? I've been packing my gear all morning for the Bonding Rite!" % GameState.player_name,
					"Once you've trained your starter Wildkin a bit in the meadow, let's have a real friendly battle!",
				],
			})

		"sunmeadow_barn":
			# Sunmeadow Red Barn — Cozy Hay-Lined Stables + Horse + Grazing Cow + Hens + Unified Farmhand Milo!
			_place_prop("res://assets/sprites/prop-haystack-25d.png", Vector2(-6.2, -4.2), 2.1, false, Vector3(2.2, 1.4, 1.4))
			_place_prop("res://assets/sprites/prop-haystack-25d.png", Vector2(6.0, -4.0), 2.0, true, Vector3(2.2, 1.4, 1.4))
			_place_prop("res://assets/sprites/prop-horse-25d.png", Vector2(-4.4, -0.8), 2.45)
			_place_prop("res://assets/sprites/prop-cow-stand-25d.png", Vector2(4.4, -0.8), 2.15, true)
			_place_prop("res://assets/sprites/prop-chicken-25d.png", Vector2(2.8, 2.2), 0.65)
			_place_prop("res://assets/sprites/prop-chicken-peck-25d.png", Vector2(4.2, 2.6), 0.63, true)
			_place_prop("res://assets/sprites/prop-woodpile.png", Vector2(0.0, -4.6), 1.25)
			_place_prop("res://assets/sprites/prop-bakery-barrels.png", Vector2(-6.8, 2.6), 1.45)

			_place_npc("milo", "res://assets/sprites/npc_hd2d/npc-farmhand-milo.png", Vector2(-0.6, -1.2), 2.26)
			player.interactables.append({
				"kind": "resident", "npc_key": "milo",
				"label": "Talk with Farmhand Milo",
				"pos_xz": Vector2(-0.6, -1.2), "walk_xz": Vector2(-0.6, 0.3), "ring_xz": Vector2(-0.6, -1.2), "click_radius": 1.6,
				"speaker": "Farmhand Milo", "portrait": "res://assets/sprites/npc_hd2d/npc-farmhand-milo.png",
				"lines": ["The barn loft is stacked high with sweet golden hay! Our horse and dairy cows love how warm it stays in here at night."],
			})

		_:
			# Furnished Village Cottages (Rowan, Orin, Fern, Pip) — Real Home with Kitchen, Dining, Bedroom & Hearth!
			_add_woven_rug(Vector2(-3.2, 1.0), Vector2(4.8, 3.6), Color(0.46, 0.30, 0.20), Color(0.82, 0.68, 0.38))
			_place_animated_fireplace(Vector2(0.0, -5.2), 3.1)
			_place_kitchen_stove(Vector2(3.4, -4.9))
			_place_prop("res://assets/sprites/prop-int-kitchen-hutch.png", Vector2(6.5, -5.0), 2.7, false, Vector3(2.4, 2.2, 1.0))
			_place_prop("res://assets/sprites/prop-int-dining-table.png", Vector2(4.4, 1.2), 2.20, false, Vector3(2.6, 1.2, 1.6))
			_place_prop("res://assets/sprites/prop-int-bed.png", Vector2(-6.2, -3.4), 2.35, false, Vector3(2.0, 1.4, 2.5))
			_place_prop("res://assets/sprites/prop-int-wardrobe.png", Vector2(-3.2, -5.0), 2.55, false, Vector3(1.8, 2.2, 1.0))
			_place_prop("res://assets/sprites/prop-int-armchair.png", Vector2(-5.2, 1.4), 2.0, false, Vector3(1.6, 1.5, 1.3))
			if int_id in TWO_STORY_IDS:
				_place_stairs(Vector2(-7.0, 3.2), true)

			var host_name := "Keeper Orin" if int_id == "orin_cottage" else ("Carpenter Rowan" if int_id == "rowan_cottage" else ("Herbalist Fern" if int_id == "fern_cottage" else "Miller Pip"))
			var host_sprite := "res://assets/sprites/npc_hd2d/npc-keeper-orin.png" if int_id == "orin_cottage" else ("res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png" if int_id == "rowan_cottage" else ("res://assets/sprites/npc_hd2d/npc-grocer-claire.png" if int_id == "fern_cottage" else "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png"))
			_place_npc("host", host_sprite, Vector2(-0.6, -1.2), 2.24)
			player.interactables.append({
				"kind": "resident", "npc_key": "host",
				"label": "Talk with %s" % host_name,
				"pos_xz": Vector2(-0.6, -1.2), "walk_xz": Vector2(-0.6, 0.3), "ring_xz": Vector2(-0.6, -1.2), "click_radius": 1.6,
				"speaker": host_name, "portrait": host_sprite,
				"lines": ["Make yourself right at home, %s! Pull up a chair by the fire anytime you need a breather from the trails." % GameState.player_name],
			})

# ==============================================================================
# SECOND FLOOR (UPSTAIRS BEDROOMS, LOFT & GUILD ARCHIVES!)
# ==============================================================================
func _furnish_second_floor(int_id: String) -> void:
	_place_stairs(Vector2(-7.0, -4.4), false)

	match int_id:
		"wayfarer_lab":
			# Guildhall 2nd Floor — Ancient Solara Chronicle Library & Research Archives!
			_add_woven_rug(Vector2(0.4, 0.2), Vector2(8.4, 5.2), Color(0.20, 0.28, 0.42), Color(0.86, 0.72, 0.34))
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(-2.6, -5.1), 3.1, false, Vector3(1.8, 2.4, 0.8))
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(0.4, -5.1), 3.1, false, Vector3(1.8, 2.4, 0.8))
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(3.4, -5.1), 3.1, false, Vector3(1.8, 2.4, 0.8))
			_place_prop("res://assets/sprites/prop-int-vault.png", Vector2(6.6, -4.8), 2.8, false, Vector3(2.0, 2.2, 1.2))
			_place_prop("res://assets/sprites/prop-int-dining-table.png", Vector2(0.6, 0.2), 2.25, false, Vector3(2.6, 1.2, 1.6))
			_place_prop("res://assets/sprites/prop-int-armchair.png", Vector2(-4.4, 1.4), 2.05, false, Vector3(1.6, 1.5, 1.3))
			_place_prop("res://assets/sprites/prop-int-armchair.png", Vector2(5.4, 1.4), 2.05, true, Vector3(1.6, 1.5, 1.3))
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(7.0, 3.8), 2.0)

		"sanctuary_lodge":
			# Sanctuary 2nd Floor — Quiet Recovery Ward & Herbalist Study
			_add_woven_rug(Vector2(0.0, 0.4), Vector2(7.6, 4.6), Color(0.26, 0.44, 0.36), Color(0.86, 0.78, 0.52))
			_place_prop("res://assets/sprites/prop-int-healer-bed.png", Vector2(-2.2, -3.4), 2.35, false, Vector3(2.0, 1.4, 2.4))
			_place_prop("res://assets/sprites/prop-int-healer-bed.png", Vector2(2.2, -3.4), 2.35, true, Vector3(2.0, 1.4, 2.4))
			_place_prop("res://assets/sprites/prop-int-healer-bed.png", Vector2(6.0, -3.4), 2.35, true, Vector3(2.0, 1.4, 2.4))
			_place_prop("res://assets/sprites/prop-int-wardrobe.png", Vector2(6.6, 1.6), 2.6, false, Vector3(1.8, 2.2, 1.0))
			_place_prop("res://assets/sprites/prop-int-armchair.png", Vector2(-4.6, 1.8), 2.05, false, Vector3(1.6, 1.5, 1.3))
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(-7.0, 3.8), 2.0)

		_:
			# Cozy 2nd Floor Upstairs Bedroom & Study Loft (Your Home, Kael's Home, Orin's Cottage!)
			_add_woven_rug(Vector2(0.8, 0.4), Vector2(7.2, 4.8), Color(0.42, 0.28, 0.22), Color(0.86, 0.72, 0.40))
			_place_prop("res://assets/sprites/prop-int-bed.png", Vector2(5.4, -3.2), 2.45, false, Vector3(2.1, 1.4, 2.6))
			_place_prop("res://assets/sprites/prop-int-wardrobe.png", Vector2(1.4, -5.0), 2.7, false, Vector3(1.8, 2.2, 1.0))
			_place_prop("res://assets/sprites/prop-int-bookshelf.png", Vector2(-2.4, -5.1), 2.95, false, Vector3(1.8, 2.4, 0.8))
			_place_prop("res://assets/sprites/prop-int-armchair.png", Vector2(-3.8, 1.4), 2.05, false, Vector3(1.6, 1.5, 1.3))
			_place_prop("res://assets/sprites/prop-int-dining-table.png", Vector2(2.2, 1.6), 2.15, false, Vector3(2.6, 1.2, 1.6))
			_place_prop("res://assets/sprites/prop-int-plant.png", Vector2(7.0, 3.6), 1.95)

			if int_id == "sunmeadow_home":
				player.interactables.append({
					"kind": "home_bed",
					"label": "Rest in Your Bed (Full Heal & Save)",
					"pos_xz": Vector2(5.4, -3.2), "walk_xz": Vector2(3.8, -2.0), "ring_xz": Vector2(5.4, -3.2), "click_radius": 2.2,
				})

func _build_starter_pedestals() -> void:
	var ped_stone := StandardMaterial3D.new()
	ped_stone.albedo_color = Color(0.84, 0.80, 0.72)
	ped_stone.albedo_texture = GameState.load_tex("res://assets/textures/tex-fieldstone.jpg")
	ped_stone.uv1_triplanar = true
	ped_stone.uv1_world_triplanar = true
	ped_stone.uv1_scale = Vector3(0.65, 0.65, 0.65)
	ped_stone.roughness = 0.86

	var starters := [
		{"id": "bramblet", "name": "Bramblet", "type": "Verdant", "xz": Vector2(-1.2, -1.0), "color": Color(0.32, 0.84, 0.36)},
		{"id": "blazeling", "name": "Blazeling", "type": "Ember", "xz": Vector2(1.8, -0.5), "color": Color(1.0, 0.45, 0.20)},
		{"id": "morphkin", "name": "Morphkin", "type": "Tide", "xz": Vector2(4.8, -1.0), "color": Color(0.28, 0.72, 1.0)},
	]
	for st in starters:
		var pnode := Node3D.new()
		var xz: Vector2 = st["xz"]
		pnode.position = Vector3(xz.x, 0.0, xz.y)
		_room_root.add_child(pnode)

		var base := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.62; cm.bottom_radius = 0.76; cm.height = 0.72
		base.mesh = cm; base.material_override = ped_stone
		base.position = Vector3(0.0, 0.36, 0.0)
		pnode.add_child(base)

		var cap := MeshInstance3D.new()
		var capm := CylinderMesh.new(); capm.top_radius = 0.68; capm.bottom_radius = 0.66; capm.height = 0.12
		var capmat := StandardMaterial3D.new(); capmat.albedo_color = Color(0.86, 0.70, 0.34); capmat.roughness = 0.55
		cap.mesh = capm; cap.material_override = capmat
		cap.position = Vector3(0.0, 0.74, 0.0)
		pnode.add_child(cap)

		var gl := OmniLight3D.new()
		gl.position = Vector3(0.0, 1.4, 0.3)
		gl.light_color = st["color"]
		gl.light_energy = 1.15
		gl.omni_range = 4.0
		pnode.add_child(gl)

		var wk_sp := Sprite3D.new()
		var wtex := GameState.load_tex(str(GameState.SPECIES_DB[st["id"]]["sprite"]))
		if wtex != null:
			wk_sp.texture = wtex
			wk_sp.pixel_size = 1.35 / maxf(1.0, float(wtex.get_height()))
			wk_sp.centered = false
			wk_sp.offset = Vector2(-float(wtex.get_width()) * 0.5, 0.0)
		wk_sp.position = Vector3(0.0, 0.75, 0.0)
		wk_sp.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
		wk_sp.double_sided = true
		wk_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		pnode.add_child(wk_sp)
		_pedestal_nodes[st["id"]] = pnode

		if not GameState.starter_chosen:
			player.interactables.append({
				"kind": "starter_pedestal",
				"label": "Bond with %s (%s)" % [st["name"], st["type"]],
				"pos_xz": xz, "walk_xz": xz + Vector2(0.0, 1.35), "ring_xz": xz, "click_radius": 1.35,
				"starter_data": st,
			})
		elif GameState.starter_species == str(st["id"]):
			wk_sp.visible = false

func _register_exit_mat() -> void:
	player.interactables.append({
		"kind": "exit_door",
		"label": "Step Outside to Sunmeadow Village",
		"pos_xz": Vector2(0.0, 5.2),
		"walk_xz": Vector2(0.0, 4.4),
		"ring_xz": Vector2(0.0, 5.2),
		"click_radius": 2.2,
	})

func _face_interior_npc(npc_key: String) -> void:
	if npc_key.is_empty() or not _interior_npcs.has(npc_key):
		return
	var n: Node3D = _interior_npcs[npc_key]
	var sp := n.get_node_or_null("Sprite") as Sprite3D
	if n and sp:
		var dx := player.global_position.x - n.position.x
		if absf(dx) > 0.15:
			sp.flip_h = (dx < 0.0)
		player.face_toward_xz(Vector2(n.position.x, n.position.z))

func _on_interact(target: Dictionary) -> void:
	var kind: String = str(target.get("kind", ""))
	_face_interior_npc(str(target.get("npc_key", "")))

	match kind:
		"exit_door":
			GameState.current_interior_id = ""
			GameState.save_game()
			get_tree().change_scene_to_file("res://scenes/sunmeadow_playable.tscn")

		"stairs_up":
			_load_floor(2, Vector3(-5.6, 0.15, -2.2))
			hud.show_toast("Climbed up to the 2nd floor!")

		"stairs_down":
			_load_floor(1, Vector3(-5.6, 0.15, -2.2))
			hud.show_toast("Walked back downstairs.")

		"aldric":
			if not GameState.starter_chosen:
				var choices: Array[Dictionary] = [
					{"label": "Bond with Bramblet (Verdant)", "color": Color(0.18, 0.44, 0.22), "callback": func(): _complete_bonding("bramblet")},
					{"label": "Bond with Blazeling (Ember)", "color": Color(0.56, 0.22, 0.14), "callback": func(): _complete_bonding("blazeling")},
					{"label": "Bond with Morphkin (Tide)", "color": Color(0.16, 0.34, 0.56), "callback": func(): _complete_bonding("morphkin")},
				]
				hud.open_dialogue(
					"Guildmaster Aldric",
					[
						"Ah, %s! Welcome to the Wildbound Guildhall. Today marks your Bonding Rite as an Initiate of Solara." % GameState.player_name,
						"Before you stand three rare starter Wildkin: sturdy Bramblet (Verdant), swift Blazeling (Ember), and resilient Morphkin (Tide). Which partner calls to you?",
					],
					"res://assets/sprites/portrait-aldric.png",
					choices
				)
			else:
				hud.open_dialogue(
					"Guildmaster Aldric",
					[
						"You and %s already share a remarkable bond, %s!" % [GameState.SPECIES_DB[GameState.starter_species]["name"], GameState.player_name],
						"Feel free to explore the Guild Archives upstairs, shake fruit trees to train Harvesting, or cast a line in Sunmeadow River!",
					],
					"res://assets/sprites/portrait-aldric.png"
				)

		"starter_pedestal":
			if GameState.starter_chosen:
				hud.show_toast("You have already completed your Bonding Rite!")
				return
			var st: Dictionary = target["starter_data"]
			var sp_id: String = str(st["id"])
			hud.open_dialogue(
				"Starter Pedestal — %s (%s)" % [st["name"], st["type"]],
				["%s looks up at you eagerly with bright eyes. Would you like to choose %s as your first Wildkin partner?" % [st["name"], st["name"]]],
				str(GameState.SPECIES_DB[sp_id]["sprite"]),
				[{"label": "Yes! Bond with %s" % st["name"], "color": Color(0.20, 0.46, 0.24), "callback": func(): _complete_bonding(sp_id)}]
			)

		"healer":
			GameState.heal_party_full()
			GameState.save_game()
			hud.open_dialogue(
				"Healer Mira",
				["Welcome to Sanctuary Lodge! I have restored your Wildkin party to full health — completely free of charge. Travel safely!"],
				"res://assets/sprites/npc_hd2d/npc-healer-mira.png"
			)

		"shop":
			var stock_arr: Array[String] = []
			for s in target["stock"]:
				stock_arr.append(str(s))
			hud.open_shop_modal(str(target["shop_title"]), stock_arr)

		"home_bed":
			GameState.heal_party_full()
			GameState.save_game()
			hud.show_toast("Rested warmly upstairs at home — your Wildkin are fully healed and your adventure is saved!")

		"resident":
			var lns: Array[String] = []
			for ln in target["lines"]:
				lns.append(str(ln))
			hud.open_dialogue(str(target["speaker"]), lns, str(target.get("portrait", "")))

func _complete_bonding(sp_id: String) -> void:
	GameState.choose_starter(sp_id)
	if _pedestal_nodes.has(sp_id):
		var pn: Node3D = _pedestal_nodes[sp_id]
		for c in pn.get_children():
			if c is Sprite3D:
				c.visible = false
	var kept: Array[Dictionary] = []
	for it in player.interactables:
		if str(it.get("kind", "")) != "starter_pedestal":
			kept.append(it)
	player.interactables = kept

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	# Warm cozy hearth & cooking stove flickering glow!
	for fd in _fire_lights:
		var fl: OmniLight3D = fd["light"]
		if fl:
			fl.light_energy = float(fd["base"]) + sin(t * 9.5 + float(fd["phase"])) * 0.26 + cos(t * 14.3 + float(fd["phase"])) * 0.12
	# Subtle living breathing for interior NPCs
	for k in _interior_npcs.keys():
		var n: Node3D = _interior_npcs[k]
		if n:
			n.scale.y = 1.0 + sin(t * 2.2) * 0.012
