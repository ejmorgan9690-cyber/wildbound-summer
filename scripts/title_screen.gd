extends Control

# Wildbound: Chronicles of Solara — Polished Storybook Title Screen & 3D Character Creator
# Features independent Top (Jacket/Vest) & Bottom (Pants/Trousers) color customization (6 choices each with color swatches),
# 6 Hero Presets, live Dialogue Portrait + real-time 360-degree 3D Cel-Shaded Hero SubViewport Turntable, and Randomize button!

const OutfitShader2D := preload("res://shaders/outfit_recolor_2d.gdshader")
const HeroModelScript := preload("res://scripts/hero_hd2d.gd")

const HERO_PRESETS: Array[Dictionary] = [
	{"id": "hero-male-1", "label": "Wayfarer M1"},
	{"id": "hero-male-2", "label": "Scout M2"},
	{"id": "hero-male-3", "label": "Scholar M3"},
	{"id": "hero-female-1", "label": "Wayfarer F1"},
	{"id": "hero-female-2", "label": "Scout F2"},
	{"id": "hero-female-3", "label": "Scholar F3"},
]

var _selected_preset: String = "hero-male-1"
var _selected_top_name: String = "Classic"
var _selected_bottom_name: String = "Classic"
var _turntable_yaw: float = 0.0
var _target_yaw: float = 0.0
var _dragging_3d: bool = false
var _preview_walking: bool = false

var _name_input: LineEdit
var _portrait_rect: TextureRect
var _portrait_mat: ShaderMaterial
var _turntable_container: SubViewportContainer
var _hero_preview_3d: Node3D
var _dir_label: Label
var _walk_btn: Button
var _summary_label: Label
var _preset_buttons: Dictionary = {}
var _top_buttons: Dictionary = {}
var _bottom_buttons: Dictionary = {}

# Full-Screen Main Key-Art Loading Screen state
var _loading_overlay: Control = null
var _loading_bar: ProgressBar = null
var _loading_status: Label = null
var _is_loading_world: bool = false
var _load_elapsed: float = 0.0
var _load_scene_path: String = "res://scenes/sunmeadow_playable.tscn"

func _ready() -> void:
	GameState.clear_cached_overworld()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_build_loading_overlay()
	_refresh_preview()

func _process(delta: float) -> void:
	if _is_loading_world:
		_load_elapsed += delta
		var progress_arr: Array = []
		var st := ResourceLoader.load_threaded_get_status(_load_scene_path, progress_arr)
		var raw_p := float(progress_arr[0]) if not progress_arr.is_empty() else 0.0
		var time_p := clampf(_load_elapsed / 1.55, 0.0, 1.0)
		var shown_p := minf(raw_p, time_p) if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS else time_p
		if _loading_bar != null:
			_loading_bar.value = lerpf(_loading_bar.value, shown_p * 100.0, clampf(delta * 10.0, 0.0, 1.0))
		if _loading_status != null:
			if shown_p < 0.45:
				_loading_status.text = "Awakening Sunmeadow Village..."
			elif shown_p < 0.82:
				_loading_status.text = "Preparing cottages, river & Wildkin trails..."
			else:
				_loading_status.text = "Stepping into the world of Solara..."
		if st == ResourceLoader.THREAD_LOAD_LOADED and _load_elapsed >= 1.55:
			_is_loading_world = false
			var packed := ResourceLoader.load_threaded_get(_load_scene_path) as PackedScene
			if packed != null:
				get_tree().change_scene_to_packed(packed)
			else:
				get_tree().change_scene_to_file(_load_scene_path)
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_is_loading_world = false
			get_tree().change_scene_to_file(_load_scene_path)
		return

	if _hero_preview_3d != null:
		_turntable_yaw = lerp_angle(_turntable_yaw, _target_yaw, clampf(delta * 10.0, 0.0, 1.0))
		_hero_preview_3d.set_facing_yaw(_turntable_yaw, delta, true)
		if _hero_preview_3d.has_method("advance_stride"):
			_hero_preview_3d.advance_stride(4.6 * delta if _preview_walking else 0.0, 0.0, delta)

func _make_style(bg: Color, border: Color, radius := 12, bw := 2, pad_x := 16, pad_y := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	sb.shadow_size = 6
	return sb

func _make_btn(txt: String, bg := Color(0.24, 0.19, 0.14), border := Color(0.76, 0.60, 0.32), font_sz := 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.85))
	var n := _make_style(bg, border, 8, 2, 10, 7)
	n.shadow_size = 0
	var h := _make_style(bg.lightened(0.15), Color(1.0, 0.88, 0.48), 8, 2, 10, 7)
	h.shadow_size = 0
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	return b

func _make_swatch_btn(label_txt: String, swatch_color: Color) -> Button:
	var b := _make_btn(label_txt, Color(0.20, 0.16, 0.12), Color(0.58, 0.46, 0.28), 13)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 34)
	var h_st := _make_style(Color(0.30, 0.24, 0.17), Color(1.0, 0.88, 0.48), 8, 2, 10, 7)
	h_st.content_margin_left = 34
	h_st.shadow_size = 0
	b.add_theme_stylebox_override("hover", h_st)
	b.add_theme_stylebox_override("pressed", h_st)
	# Crisp rounded color swatch chip pinned to the left side of the button
	var chip_border := ColorRect.new()
	chip_border.color = Color(0.96, 0.88, 0.64, 0.85)
	chip_border.position = Vector2(9, 8)
	chip_border.size = Vector2(18, 18)
	chip_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(chip_border)

	var chip := ColorRect.new()
	chip.color = swatch_color
	chip.position = Vector2(11, 10)
	chip.size = Vector2(14, 14)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(chip)
	return b

func _make_section_header(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.48))
	row.add_child(lbl)
	var line := ColorRect.new()
	line.color = Color(0.76, 0.60, 0.30, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	return row

func _build_ui() -> void:
	# 1. Storybook HD-2D Sunmeadow Village Backdrop
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.texture = GameState.load_tex("res://assets/textures/title_backdrop.png")
	add_child(bg_tex)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.07, 0.05, 0.03, 0.58)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var main_v := VBoxContainer.new()
	main_v.custom_minimum_size = Vector2(1060, 650)
	main_v.add_theme_constant_override("separation", 12)
	center.add_child(main_v)

	# Title Crest Header
	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 2)
	main_v.add_child(title_box)

	var title := Label.new()
	title.text = "WILDBOUND: CHRONICLES OF SOLARA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	title.add_theme_color_override("font_outline_color", Color(0.14, 0.08, 0.03))
	title.add_theme_constant_override("outline_size", 6)
	title_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Sunmeadow Village  —  3D Storybook RPG Edition"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.92, 0.95, 0.84))
	title_box.add_child(subtitle)

	# Optional Continue Adventure Bar if save exists
	if GameState.has_save():
		var cont_panel := PanelContainer.new()
		cont_panel.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.25, 0.16, 0.94), Color(0.90, 0.74, 0.34), 12, 2, 16, 8))
		main_v.add_child(cont_panel)
		var ch := HBoxContainer.new()
		ch.add_theme_constant_override("separation", 14)
		cont_panel.add_child(ch)
		var cl := Label.new()
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.text = "Saved Adventure Found — Continue your journey in Sunmeadow Village"
		cl.add_theme_font_size_override("font_size", 15)
		cl.add_theme_color_override("font_color", Color(0.96, 0.96, 0.86))
		ch.add_child(cl)
		var cbtn := _make_btn("Continue Adventure ->", Color(0.20, 0.50, 0.26), Color(1.0, 0.88, 0.44), 15)
		cbtn.pressed.connect(func():
			GameState.load_game()
			_start_loading_world()
		)
		ch.add_child(cbtn)

	# Outer Storybook Frame
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.10, 0.07, 0.95), Color(0.88, 0.70, 0.34), 16, 3, 22, 18))
	main_v.add_child(card)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 24)
	card.add_child(split)

	# ==========================================================================
	# LEFT STAGE: LIVE DIALOGUE PORTRAIT + PLAYABLE HERO SHOWCASE
	# ==========================================================================
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(410, 0)
	left_panel.add_theme_stylebox_override("panel", _make_style(Color(0.18, 0.14, 0.10, 0.96), Color(0.62, 0.48, 0.26), 12, 2, 14, 14))
	split.add_child(left_panel)

	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 10)
	left_panel.add_child(left)

	var stage_hdr := Label.new()
	stage_hdr.text = "CHARACTER PREVIEW"
	stage_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_hdr.add_theme_font_size_override("font_size", 16)
	stage_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	left.add_child(stage_hdr)

	var prev_row := HBoxContainer.new()
	prev_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_row.add_theme_constant_override("separation", 12)
	left.add_child(prev_row)

	# Portrait Card
	var p_col := VBoxContainer.new()
	p_col.add_theme_constant_override("separation", 5)
	prev_row.add_child(p_col)
	var port_frame := PanelContainer.new()
	port_frame.add_theme_stylebox_override("panel", _make_style(Color(0.24, 0.19, 0.14), Color(0.84, 0.68, 0.34), 12, 2, 8, 8))
	p_col.add_child(port_frame)
	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(166, 250)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_mat = ShaderMaterial.new()
	_portrait_mat.shader = OutfitShader2D
	_portrait_rect.material = _portrait_mat
	port_frame.add_child(_portrait_rect)
	var p_cap := Label.new()
	p_cap.text = "Dialogue Portrait"
	p_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_cap.add_theme_font_size_override("font_size", 12)
	p_cap.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
	p_col.add_child(p_cap)

	# Full-Body Live 3D Cel-Shaded Turntable Card (Drag or Click to Rotate 360!)
	var s_col := VBoxContainer.new()
	s_col.add_theme_constant_override("separation", 5)
	prev_row.add_child(s_col)
	var sp_frame := PanelContainer.new()
	sp_frame.add_theme_stylebox_override("panel", _make_style(Color(0.18, 0.27, 0.16), Color(0.84, 0.68, 0.34), 12, 2, 6, 6))
	s_col.add_child(sp_frame)

	_turntable_container = SubViewportContainer.new()
	_turntable_container.custom_minimum_size = Vector2(180, 250)
	_turntable_container.stretch = true
	_turntable_container.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_turntable_container.gui_input.connect(_on_turntable_gui_input)
	sp_frame.add_child(_turntable_container)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(360, 500)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_turntable_container.add_child(vp)

	var stage := Node3D.new()
	stage.name = "HeroTurntableStage"
	vp.add_child(stage)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.24, 0.36, 0.26)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.80, 0.72)
	env.ambient_light_energy = 0.56
	we.environment = env
	stage.add_child(we)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
	key_light.light_color = Color(1.0, 0.94, 0.84)
	key_light.light_energy = 0.96
	key_light.shadow_enabled = true
	stage.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.rotation_degrees = Vector3(-22.0, -145.0, 0.0)
	rim_light.light_color = Color(0.78, 0.90, 1.0)
	rim_light.light_energy = 0.32
	stage.add_child(rim_light)

	# Storybook Meadow Pedestal under Hero Boots
	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.78
	cyl.height = 0.14
	cyl.radial_segments = 24
	ped.mesh = cyl
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color(0.45, 0.58, 0.34)
	ped_mat.roughness = 0.88
	ped.material_override = ped_mat
	ped.position = Vector3(0.0, -0.07, 0.0)
	stage.add_child(ped)

	var ped_rim := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 0.80
	rcyl.bottom_radius = 0.84
	rcyl.height = 0.09
	rcyl.radial_segments = 24
	ped_rim.mesh = rcyl
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.56, 0.50, 0.41)
	rim_mat.roughness = 0.92
	ped_rim.material_override = rim_mat
	ped_rim.position = Vector3(0.0, -0.11, 0.0)
	stage.add_child(ped_rim)

	_hero_preview_3d = HeroModelScript.new()
	_hero_preview_3d.name = "PreviewHero3D"
	_hero_preview_3d.set_preview_flat(true)
	stage.add_child(_hero_preview_3d)
	_hero_preview_3d.set_outline_width(0.0046)
	_hero_preview_3d.position = Vector3.ZERO
	_hero_preview_3d.rotation = Vector3.ZERO

	var cam := Camera3D.new()
	cam.fov = 27.0
	cam.position = Vector3(0.0, 1.24, 5.15)
	stage.add_child(cam)
	cam.look_at(Vector3(0.0, 1.06, 0.0), Vector3.UP)
	cam.current = true

	var s_cap := Label.new()
	s_cap.text = "HD-2D Hero (8-Dir Preview)"
	s_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_cap.add_theme_font_size_override("font_size", 12)
	s_cap.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
	s_col.add_child(s_cap)

	# Turntable Controls + Walk Toggle + Randomize
	var rot_row := HBoxContainer.new()
	rot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rot_row.add_theme_constant_override("separation", 8)
	left.add_child(rot_row)

	var rl := _make_btn("< Turn", Color(0.26, 0.21, 0.15), Color(0.76, 0.60, 0.32), 13)
	rl.pressed.connect(func():
		var step := PI * 0.25 if _selected_preset == "hero-male-1" else PI * 0.5
		_target_yaw -= step
		_update_dir_label()
	)
	rot_row.add_child(rl)

	_dir_label = Label.new()
	_dir_label.custom_minimum_size = Vector2(64, 0)
	_dir_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dir_label.add_theme_font_size_override("font_size", 13)
	_dir_label.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
	rot_row.add_child(_dir_label)

	var rr := _make_btn("Turn >", Color(0.26, 0.21, 0.15), Color(0.76, 0.60, 0.32), 13)
	rr.pressed.connect(func():
		var step := PI * 0.25 if _selected_preset == "hero-male-1" else PI * 0.5
		_target_yaw += step
		_update_dir_label()
	)
	rot_row.add_child(rr)

	_walk_btn = _make_btn("Walk", Color(0.22, 0.32, 0.24), Color(0.68, 0.82, 0.56), 13)
	_walk_btn.pressed.connect(func():
		_preview_walking = not _preview_walking
		_walk_btn.text = "Idle" if _preview_walking else "Walk"
		if _hero_preview_3d != null:
			_hero_preview_3d.set_locomotion(1.0 if _preview_walking else 0.0, false, false)
	)
	rot_row.add_child(_walk_btn)

	var rand_btn := _make_btn("Random", Color(0.28, 0.24, 0.38), Color(0.78, 0.66, 0.94), 13)
	rand_btn.pressed.connect(_on_randomize)
	rot_row.add_child(rand_btn)

	_summary_label = Label.new()
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_label.add_theme_font_size_override("font_size", 12)
	_summary_label.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68))
	left.add_child(_summary_label)

	# ==========================================================================
	# RIGHT PANEL: NAME + APPEARANCE + INDEPENDENT TOP & BOTTOM COLOR PICKERS
	# ==========================================================================
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 11)
	split.add_child(right)

	var sec1 := Label.new()
	sec1.text = "CREATE YOUR HERO"
	sec1.add_theme_font_size_override("font_size", 22)
	sec1.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	right.add_child(sec1)

	# Hero Name Input
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	right.add_child(name_row)
	var nl := Label.new()
	nl.text = "Hero Name:"
	nl.add_theme_font_size_override("font_size", 15)
	nl.add_theme_color_override("font_color", Color(0.94, 0.89, 0.78))
	name_row.add_child(nl)
	_name_input = LineEdit.new()
	_name_input.text = "EJ"
	_name_input.placeholder_text = "Enter your name..."
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.add_theme_font_size_override("font_size", 16)
	var le_st := _make_style(Color(0.20, 0.16, 0.12), Color(0.76, 0.60, 0.32), 8, 2, 12, 6)
	le_st.shadow_size = 0
	_name_input.add_theme_stylebox_override("normal", le_st)
	name_row.add_child(_name_input)

	# 1. Appearance Style (6 Hero Presets)
	right.add_child(_make_section_header("APPEARANCE STYLE"))
	var pgrid := GridContainer.new()
	pgrid.columns = 3
	pgrid.add_theme_constant_override("h_separation", 8)
	pgrid.add_theme_constant_override("v_separation", 8)
	right.add_child(pgrid)
	for pr in HERO_PRESETS:
		var pid: String = str(pr["id"])
		var b := _make_btn(str(pr["label"]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_selected_preset = pid
			_refresh_preview()
		)
		pgrid.add_child(b)
		_preset_buttons[pid] = b

	# 2. Top / Jacket Color (6 Independent Options with Color Swatches!)
	right.add_child(_make_section_header("TOP / JACKET COLOR  (6 OPTIONS)"))
	var top_grid := GridContainer.new()
	top_grid.columns = 3
	top_grid.add_theme_constant_override("h_separation", 8)
	top_grid.add_theme_constant_override("v_separation", 8)
	right.add_child(top_grid)
	for td in GameState.OUTFIT_TOP_DYES:
		var tname: String = str(td["name"])
		var b := _make_swatch_btn(tname, td["swatch"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_selected_top_name = tname
			_refresh_preview()
		)
		top_grid.add_child(b)
		_top_buttons[tname] = b

	# 3. Bottom / Pants Color (6 Independent Options with Color Swatches!)
	right.add_child(_make_section_header("BOTTOM / PANTS COLOR  (6 OPTIONS)"))
	var bot_grid := GridContainer.new()
	bot_grid.columns = 3
	bot_grid.add_theme_constant_override("h_separation", 8)
	bot_grid.add_theme_constant_override("v_separation", 8)
	right.add_child(bot_grid)
	for bd in GameState.OUTFIT_BOTTOM_DYES:
		var bname: String = str(bd["name"])
		var b := _make_swatch_btn(bname, bd["swatch"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_selected_bottom_name = bname
			_refresh_preview()
		)
		bot_grid.add_child(b)
		_bottom_buttons[bname] = b

	var sp_v := Control.new()
	sp_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(sp_v)

	# Begin Adventure Button
	var start_btn := _make_btn("BEGIN ADVENTURE IN SUNMEADOW VILLAGE ->", Color(0.19, 0.48, 0.24), Color(1.0, 0.88, 0.44), 17)
	start_btn.custom_minimum_size = Vector2(0, 48)
	start_btn.pressed.connect(_on_begin_adventure)
	right.add_child(start_btn)

func _on_turntable_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_3d = mb.pressed
	elif event is InputEventMouseMotion and _dragging_3d:
		var mm := event as InputEventMouseMotion
		_target_yaw += mm.relative.x * 0.015
		_turntable_yaw = _target_yaw
		if _hero_preview_3d != null:
			_hero_preview_3d.set_facing_yaw(_turntable_yaw, 0.0, true)
		_update_dir_label()

func _update_dir_label() -> void:
	if _dir_label == null:
		return
	var deg := fposmod(rad_to_deg(_target_yaw) + 360.0, 360.0)
	if _selected_preset == "hero-male-1":
		if deg >= 337.5 or deg < 22.5:
			_dir_label.text = "Front"
		elif deg < 67.5:
			_dir_label.text = "Front-R"
		elif deg < 112.5:
			_dir_label.text = "Right"
		elif deg < 157.5:
			_dir_label.text = "Back-R"
		elif deg < 202.5:
			_dir_label.text = "Back"
		elif deg < 247.5:
			_dir_label.text = "Back-L"
		elif deg < 292.5:
			_dir_label.text = "Left"
		else:
			_dir_label.text = "Front-L"
	else:
		if deg >= 315.0 or deg < 45.0:
			_dir_label.text = "Front"
		elif deg < 135.0:
			_dir_label.text = "Right"
		elif deg < 225.0:
			_dir_label.text = "Back"
		else:
			_dir_label.text = "Left"

func _on_randomize() -> void:
	_selected_preset = str(HERO_PRESETS[randi() % HERO_PRESETS.size()]["id"])
	_selected_top_name = str(GameState.OUTFIT_TOP_DYES[randi() % GameState.OUTFIT_TOP_DYES.size()]["name"])
	_selected_bottom_name = str(GameState.OUTFIT_BOTTOM_DYES[randi() % GameState.OUTFIT_BOTTOM_DYES.size()]["name"])
	_refresh_preview()

func _refresh_preview() -> void:
	_update_dir_label()
	_portrait_rect.texture = GameState.load_tex("res://assets/sprites/portrait-%s.png" % _selected_preset)
	_portrait_rect.modulate = Color.WHITE
	GameState.apply_outfit_dye_to_material(_portrait_mat, _selected_preset, _selected_top_name, _selected_bottom_name, true)

	if _hero_preview_3d != null:
		_hero_preview_3d.apply_customization(_selected_preset, _selected_top_name, _selected_bottom_name)
		_hero_preview_3d.set_locomotion(1.0 if _preview_walking else 0.0, false, false)

	_summary_label.text = "Top: %s   •   Pants: %s" % [_selected_top_name, _selected_bottom_name]

	for pid in _preset_buttons.keys():
		var b: Button = _preset_buttons[pid]
		var active: bool = (pid == _selected_preset)
		var st := _make_style(Color(0.20, 0.44, 0.24) if active else Color(0.22, 0.17, 0.13), Color(1.0, 0.88, 0.44) if active else Color(0.56, 0.44, 0.26), 8, 2, 10, 7)
		st.shadow_size = 0
		b.add_theme_stylebox_override("normal", st)

	for td in GameState.OUTFIT_TOP_DYES:
		var tn: String = str(td["name"])
		if not _top_buttons.has(tn): continue
		var b: Button = _top_buttons[tn]
		var active: bool = (tn == _selected_top_name)
		var st := _make_style(Color(0.30, 0.24, 0.14) if active else Color(0.19, 0.15, 0.11), Color(1.0, 0.88, 0.44) if active else Color(0.52, 0.42, 0.26), 8, 3 if active else 2, 10, 7)
		st.content_margin_left = 34
		st.shadow_size = 0
		b.add_theme_stylebox_override("normal", st)

	for bd in GameState.OUTFIT_BOTTOM_DYES:
		var bn: String = str(bd["name"])
		if not _bottom_buttons.has(bn): continue
		var b: Button = _bottom_buttons[bn]
		var active: bool = (bn == _selected_bottom_name)
		var st := _make_style(Color(0.30, 0.24, 0.14) if active else Color(0.19, 0.15, 0.11), Color(1.0, 0.88, 0.44) if active else Color(0.52, 0.42, 0.26), 8, 3 if active else 2, 10, 7)
		st.content_margin_left = 34
		st.shadow_size = 0
		b.add_theme_stylebox_override("normal", st)

func _on_begin_adventure() -> void:
	GameState.reset_new_game(_name_input.text, _selected_preset, _selected_top_name, _selected_bottom_name)
	_start_loading_world()

func _build_loading_overlay() -> void:
	_loading_overlay = Control.new()
	_loading_overlay.name = "KeyArtLoadingScreen"
	_loading_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_overlay.visible = false
	_loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_loading_overlay)

	var key_art := TextureRect.new()
	key_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	key_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	key_art.texture = GameState.load_tex("res://assets/textures/title-keyart.jpg")
	_loading_overlay.add_child(key_art)

	# Warm storybook bottom banner anchored cleanly at the lower edge so the hero, Waystone & 3 Wildkin shine unobstructed!
	var banner := PanelContainer.new()
	banner.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	banner.offset_left = 48
	banner.offset_right = -48
	banner.offset_top = -126
	banner.offset_bottom = -24
	banner.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.07, 0.05, 0.84), Color(0.92, 0.76, 0.38, 0.90), 14, 2, 24, 14))
	_loading_overlay.add_child(banner)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 8)
	banner.add_child(bv)

	var top_row := HBoxContainer.new()
	bv.add_child(top_row)

	var game_title := Label.new()
	game_title.text = "WILDBOUND: CHRONICLES OF SOLARA"
	game_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_title.add_theme_font_size_override("font_size", 20)
	game_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	game_title.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
	game_title.add_theme_constant_override("outline_size", 4)
	top_row.add_child(game_title)

	_loading_status = Label.new()
	_loading_status.text = "Awakening Sunmeadow Village..."
	_loading_status.add_theme_font_size_override("font_size", 15)
	_loading_status.add_theme_color_override("font_color", Color(0.96, 0.93, 0.84))
	top_row.add_child(_loading_status)

	_loading_bar = ProgressBar.new()
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 100.0
	_loading_bar.value = 6.0
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size = Vector2(0, 14)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.18, 0.14, 0.10, 0.95)
	bg_sb.border_color = Color(0.72, 0.58, 0.30, 0.85)
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(7)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.95, 0.78, 0.30, 1.0)
	fill_sb.set_corner_radius_all(6)
	_loading_bar.add_theme_stylebox_override("background", bg_sb)
	_loading_bar.add_theme_stylebox_override("fill", fill_sb)
	bv.add_child(_loading_bar)

func _start_loading_world() -> void:
	if _is_loading_world:
		return
	_is_loading_world = true
	_load_elapsed = 0.0
	if _loading_overlay != null:
		_loading_overlay.visible = true
		_loading_overlay.move_to_front()
	if _loading_bar != null:
		_loading_bar.value = 8.0
	ResourceLoader.load_threaded_request(_load_scene_path)
