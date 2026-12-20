extends Control

# Wildbound: Chronicles of Solara — Official Storybook RPG Title Screen & Hero Forge Character Creator
# Stage 1: Full-Bleed Official Key Art + Sculpted Fantasy Logo Crest + Floating Aether Motes + Continue / New Adventure / Quit
# Stage 2: Ornate Gilded Storybook Character Creator with live Portrait + 360-degree HD-2D Turntable + 6 Presets + Top/Bottom Dye Swatches!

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

# Screens & Ambient Motion
var _title_stage: Control
var _creator_stage: Control
var _creator_dim: ColorRect
var _hero_logo_rect: TextureRect
var _aether_motes: Array[Dictionary] = []

# Character Creator Controls
var _name_input: LineEdit
var _nameplate_lbl: Label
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
	_build_backdrop_and_motes()
	_build_title_stage()
	_build_creator_stage()
	_build_loading_overlay()
	_show_title_stage()
	_refresh_preview()

func _show_title_stage() -> void:
	_title_stage.visible = true
	_creator_stage.visible = false
	_creator_dim.color = Color(0.04, 0.03, 0.06, 0.06)

func _show_creator_stage() -> void:
	_title_stage.visible = false
	_creator_stage.visible = true
	_creator_dim.color = Color(0.06, 0.05, 0.04, 0.64)
	_refresh_preview()

func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001

	# Gently drifting golden & azure Aether light motes across the sky!
	var vp_sz := get_viewport_rect().size
	for m in _aether_motes:
		var node: TextureRect = m["node"]
		if node == null:
			continue
		var ph: float = float(m["phase"])
		var py: float = node.position.y - float(m["speed"]) * delta
		if py < -24.0:
			py = vp_sz.y + 18.0
		var px: float = float(m["base_x"]) * vp_sz.x + sin(t * 0.9 + ph) * 22.0
		node.position = Vector2(px, py)
		node.modulate.a = float(m["alpha"]) * (0.55 + 0.45 * sin(t * 2.4 + ph))

	# Subtle noble breathing float on the sculpted Title Logo
	if _hero_logo_rect != null and _title_stage.visible:
		_hero_logo_rect.position.y = float(_hero_logo_rect.get_meta("base_y", 28.0)) + sin(t * 1.45) * 4.5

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
			var is_r1 := (GameState.current_zone_id == "route1_timberland")
			if shown_p < 0.45:
				_loading_status.text = "Entering Whispering Timberland..." if is_r1 else "Awakening Sunmeadow Village..."
			elif shown_p < 0.82:
				_loading_status.text = "Preparing forest trails, woodland pond & Wildkin glades..." if is_r1 else "Preparing cottages, river & Wildkin trails..."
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

	if _hero_preview_3d != null and _creator_stage.visible:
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
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	sb.shadow_size = 8
	return sb

func _make_btn(txt: String, bg := Color(0.22, 0.17, 0.12), border := Color(0.78, 0.62, 0.32), font_sz := 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(0.99, 0.96, 0.88))
	var n := _make_style(bg, border, 9, 2, 12, 7)
	n.border_width_top = 3
	n.shadow_size = 3
	var h := _make_style(bg.lightened(0.16), Color(1.0, 0.90, 0.50), 9, 2, 12, 7)
	h.border_width_top = 3
	h.shadow_size = 5
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

func _make_swatch_btn(label_txt: String, swatch_color: Color) -> Button:
	var b := _make_btn(label_txt, Color(0.18, 0.14, 0.11), Color(0.56, 0.44, 0.26), 13)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 32)
	var h_st := _make_style(Color(0.28, 0.22, 0.15), Color(1.0, 0.88, 0.48), 9, 2, 10, 6)
	h_st.content_margin_left = 34
	h_st.shadow_size = 2
	b.add_theme_stylebox_override("hover", h_st)
	b.add_theme_stylebox_override("pressed", h_st)

	var chip_border := Panel.new()
	chip_border.position = Vector2(9, 7)
	chip_border.size = Vector2(18, 18)
	var cbs := StyleBoxFlat.new()
	cbs.bg_color = swatch_color
	cbs.border_color = Color(0.98, 0.88, 0.58)
	cbs.set_border_width_all(2)
	cbs.set_corner_radius_all(5)
	chip_border.add_theme_stylebox_override("panel", cbs)
	chip_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(chip_border)
	return b

func _make_section_header(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var diamond := Label.new()
	diamond.text = "◆"
	diamond.add_theme_font_size_override("font_size", 10)
	diamond.add_theme_color_override("font_color", Color(0.96, 0.78, 0.34))
	row.add_child(diamond)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50))
	row.add_child(lbl)
	var line := ColorRect.new()
	line.color = Color(0.82, 0.66, 0.34, 0.38)
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	return row

func _make_mote_tex(col: Color) -> ImageTexture:
	var sz := 24
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - r, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)

func _build_backdrop_and_motes() -> void:
	# Full-Bleed Official Key Art Backdrop (Hero raising Solara Heartshard + Blazeling, Finspark, Bramblet & Sunmeadow Village!)
	var bg_tex := TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.texture = GameState.load_tex("res://assets/textures/title-keyart.jpg")
	add_child(bg_tex)

	_creator_dim = ColorRect.new()
	_creator_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_creator_dim.color = Color(0.05, 0.04, 0.05, 0.22)
	_creator_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_creator_dim)

	# Drifting golden sunlit & azure Heartshard light motes
	var gold_tex := _make_mote_tex(Color(1.0, 0.90, 0.52))
	var cyan_tex := _make_mote_tex(Color(0.45, 0.92, 1.0))
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var mote_layer := Control.new()
	mote_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	mote_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mote_layer)
	for i in range(18):
		var tr := TextureRect.new()
		var is_cyan := (i % 3 == 0)
		tr.texture = cyan_tex if is_cyan else gold_tex
		tr.material = add_m
		var sz := randf_range(8.0, 18.0)
		tr.size = Vector2(sz, sz)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bx := randf_range(0.04, 0.96)
		tr.position = Vector2(bx * 1280.0, randf_range(0.0, 720.0))
		mote_layer.add_child(tr)
		_aether_motes.append({
			"node": tr, "base_x": bx, "speed": randf_range(12.0, 28.0),
			"phase": randf_range(0.0, 12.0), "alpha": randf_range(0.35, 0.78),
		})

func _make_glass_title_btn(txt: String, bg: Color, hover_bg: Color, border: Color, font_sz := 14, min_w := 170) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(min_w, 38)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Color(0.99, 0.96, 0.86))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.72))
	b.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05, 0.92))
	b.add_theme_constant_override("outline_size", 3)

	var n := StyleBoxFlat.new()
	n.bg_color = bg
	n.border_color = border
	n.border_width_left = 1
	n.border_width_right = 1
	n.border_width_top = 2
	n.border_width_bottom = 2
	n.set_corner_radius_all(19)
	n.content_margin_left = 20
	n.content_margin_right = 20
	n.content_margin_top = 6
	n.content_margin_bottom = 6
	n.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	n.shadow_size = 6

	var h := StyleBoxFlat.new()
	h.bg_color = hover_bg
	h.border_color = Color(1.0, 0.90, 0.50, 0.96)
	h.border_width_left = 2
	h.border_width_right = 2
	h.border_width_top = 2
	h.border_width_bottom = 2
	h.set_corner_radius_all(19)
	h.content_margin_left = 20
	h.content_margin_right = 20
	h.content_margin_top = 6
	h.content_margin_bottom = 6
	h.shadow_color = Color(0.96, 0.78, 0.30, 0.35)
	h.shadow_size = 10

	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

# ==============================================================================
# STAGE 1: OFFICIAL FULL-KEY-ART TITLE SCREEN (Top Crest + Sleek Glass Ribbon!)
# ==============================================================================
func _build_title_stage() -> void:
	_title_stage = Control.new()
	_title_stage.name = "OfficialTitleStage"
	_title_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_stage)

	# Whisper-soft bottom gradient feather strictly at the very bottom edge (never dims the town or characters!)
	var bot_grad := Gradient.new()
	bot_grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	bot_grad.colors = PackedColorArray([
		Color(0.03, 0.03, 0.05, 0.0),
		Color(0.03, 0.03, 0.05, 0.22),
		Color(0.03, 0.03, 0.05, 0.58),
	])
	var bot_gtex := GradientTexture2D.new()
	bot_gtex.gradient = bot_grad
	bot_gtex.fill_from = Vector2(0.5, 0.0)
	bot_gtex.fill_to = Vector2(0.5, 1.0)
	bot_gtex.width = 16
	bot_gtex.height = 96
	var bot_fade := TextureRect.new()
	bot_fade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_fade.offset_top = -125
	bot_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bot_fade.stretch_mode = TextureRect.STRETCH_SCALE
	bot_fade.texture = bot_gtex
	bot_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_stage.add_child(bot_fade)

	# Official Sculpted Fantasy Logo Crest centered cleanly at the TOP of the image (clean sky gap above Hero & Heartshard!)
	_hero_logo_rect = TextureRect.new()
	_hero_logo_rect.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_hero_logo_rect.offset_left = -192
	_hero_logo_rect.offset_right = 218
	_hero_logo_rect.offset_top = 6
	_hero_logo_rect.offset_bottom = 184
	_hero_logo_rect.set_meta("base_y", 6.0)
	_hero_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_logo_rect.texture = GameState.load_crisp_tex("res://assets/ui/wildbound_logo.png")
	_hero_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_stage.add_child(_hero_logo_rect)

	# Sleek, Translucent Floating RPG Action Ribbon along the bottom edge (100% open view of Sunmeadow Village, waterfall & windmill!)
	var btn_center := CenterContainer.new()
	btn_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	btn_center.offset_top = -76
	btn_center.offset_bottom = -26
	btn_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_stage.add_child(btn_center)

	var mh := HBoxContainer.new()
	mh.alignment = BoxContainer.ALIGNMENT_CENTER
	mh.add_theme_constant_override("separation", 14)
	btn_center.add_child(mh)

	if GameState.has_save():
		var cont_btn := _make_glass_title_btn(
			"✦  Continue Adventure  ✦",
			Color(0.08, 0.30, 0.18, 0.56),
			Color(0.14, 0.44, 0.24, 0.78),
			Color(0.96, 0.84, 0.44, 0.86),
			15, 224
		)
		cont_btn.pressed.connect(func():
			GameState.load_game()
			_start_loading_world()
		)
		mh.add_child(cont_btn)

	var has_sv := GameState.has_save()
	var new_btn := _make_glass_title_btn(
		"✦  New Adventure  ✦",
		Color(0.06, 0.08, 0.12, 0.44) if has_sv else Color(0.08, 0.30, 0.18, 0.56),
		Color(0.16, 0.18, 0.22, 0.72) if has_sv else Color(0.14, 0.44, 0.24, 0.78),
		Color(0.90, 0.76, 0.42, 0.78),
		14 if has_sv else 15, 196
	)
	new_btn.pressed.connect(_show_creator_stage)
	mh.add_child(new_btn)

	var quit_btn := _make_glass_title_btn(
		"Exit",
		Color(0.10, 0.06, 0.08, 0.38),
		Color(0.28, 0.12, 0.14, 0.70),
		Color(0.76, 0.58, 0.42, 0.65),
		13, 96
	)
	quit_btn.pressed.connect(func(): get_tree().quit())
	mh.add_child(quit_btn)

	# Subtle whisper-light edition label in top-left corner so bottom stays spotless
	var ver_lbl := Label.new()
	ver_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	ver_lbl.offset_left = 22
	ver_lbl.offset_top = 16
	ver_lbl.text = "Sunmeadow Village • HD-2D"
	ver_lbl.add_theme_font_size_override("font_size", 11)
	ver_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78, 0.55))
	ver_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05, 0.80))
	ver_lbl.add_theme_constant_override("outline_size", 2)
	_title_stage.add_child(ver_lbl)

# ==============================================================================
# STAGE 2: REDESIGNED ORNATE STORYBOOK CHARACTER CREATOR
# ==============================================================================
func _build_creator_stage() -> void:
	_creator_stage = Control.new()
	_creator_stage.name = "HeroCreatorStage"
	_creator_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_creator_stage)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 4
	center.offset_bottom = -18 # Generous margin above Windows taskbar!
	_creator_stage.add_child(center)

	var main_v := VBoxContainer.new()
	main_v.custom_minimum_size = Vector2(1050, 646)
	main_v.add_theme_constant_override("separation", 8)
	center.add_child(main_v)

	# Top Header Bar: Back to Title Button + Official Sculpted Wildbound Logo Crest (ZERO basic text!)
	var top_bar := HBoxContainer.new()
	top_bar.custom_minimum_size = Vector2(0, 122)
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	main_v.add_child(top_bar)

	var back_wrap := VBoxContainer.new()
	back_wrap.custom_minimum_size = Vector2(210, 0)
	back_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(back_wrap)
	var back_btn := _make_btn("<- Back to Title", Color(0.20, 0.16, 0.12, 0.92), Color(0.84, 0.68, 0.34), 14)
	back_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_btn.pressed.connect(_show_title_stage)
	back_wrap.add_child(back_btn)

	var small_logo := TextureRect.new()
	small_logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	small_logo.custom_minimum_size = Vector2(320, 122)
	small_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	small_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	small_logo.texture = GameState.load_crisp_tex("res://assets/ui/wildbound_logo.png")
	top_bar.add_child(small_logo)

	var right_spacer := VBoxContainer.new()
	right_spacer.custom_minimum_size = Vector2(210, 0)
	right_spacer.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(right_spacer)
	if GameState.has_save():
		var q_cont := _make_btn("Continue Save ->", Color(0.18, 0.42, 0.22, 0.94), Color(0.94, 0.80, 0.40), 13)
		q_cont.size_flags_horizontal = Control.SIZE_SHRINK_END
		q_cont.pressed.connect(func():
			GameState.load_game()
			_start_loading_world()
		)
		right_spacer.add_child(q_cont)

	# Outer Double-Trimmed Storybook Walnut & Antique Gold Creator Frame
	var outer_gold := PanelContainer.new()
	outer_gold.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var og_st := _make_style(Color(0.11, 0.08, 0.06, 0.95), Color(0.92, 0.76, 0.38), 18, 3, 6, 6)
	og_st.border_width_top = 4
	outer_gold.add_theme_stylebox_override("panel", og_st)
	main_v.add_child(outer_gold)

	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var card_st := _make_style(Color(0.14, 0.11, 0.08, 0.96), Color(0.56, 0.44, 0.24, 0.72), 13, 1, 20, 16)
	card_st.shadow_size = 0
	card.add_theme_stylebox_override("panel", card_st)
	outer_gold.add_child(card)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 22)
	card.add_child(split)

	# ==========================================================================
	# LEFT STAGE: GILDED HERO SHOWCASE (PORTRAIT + 360-DEGREE 3D TURNTABLE!)
	# ==========================================================================
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(416, 0)
	var lp_st := _make_style(Color(0.17, 0.13, 0.09, 0.96), Color(0.76, 0.60, 0.30), 13, 2, 14, 12)
	lp_st.shadow_size = 0
	left_panel.add_theme_stylebox_override("panel", lp_st)
	split.add_child(left_panel)

	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 9)
	left_panel.add_child(left)

	# Ornate Hero Nameplate Banner above previews
	var np_pill := PanelContainer.new()
	np_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var np_st := _make_style(Color(0.12, 0.24, 0.16, 0.95), Color(0.94, 0.78, 0.38), 10, 2, 22, 4)
	np_st.shadow_size = 0
	np_pill.add_theme_stylebox_override("panel", np_st)
	left.add_child(np_pill)
	_nameplate_lbl = Label.new()
	_nameplate_lbl.text = "EJ  •  Wayfarer"
	_nameplate_lbl.add_theme_font_size_override("font_size", 15)
	_nameplate_lbl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.64))
	np_pill.add_child(_nameplate_lbl)

	var prev_row := HBoxContainer.new()
	prev_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prev_row.add_theme_constant_override("separation", 12)
	left.add_child(prev_row)

	# Portrait Card
	var p_col := VBoxContainer.new()
	p_col.add_theme_constant_override("separation", 4)
	prev_row.add_child(p_col)
	var port_frame := PanelContainer.new()
	var pf_st := _make_style(Color(0.22, 0.17, 0.13), Color(0.88, 0.72, 0.36), 12, 2, 6, 6)
	pf_st.shadow_size = 3
	port_frame.add_theme_stylebox_override("panel", pf_st)
	p_col.add_child(port_frame)
	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(168, 252)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_mat = ShaderMaterial.new()
	_portrait_mat.shader = OutfitShader2D
	_portrait_rect.material = _portrait_mat
	port_frame.add_child(_portrait_rect)
	var p_cap := Label.new()
	p_cap.text = "Story Portrait"
	p_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_cap.add_theme_font_size_override("font_size", 12)
	p_cap.add_theme_color_override("font_color", Color(0.86, 0.80, 0.68))
	p_col.add_child(p_cap)

	# Full-Body Live 3D Cel-Shaded Turntable Card
	var s_col := VBoxContainer.new()
	s_col.add_theme_constant_override("separation", 4)
	prev_row.add_child(s_col)
	var sp_frame := PanelContainer.new()
	var sf_st := _make_style(Color(0.15, 0.24, 0.16), Color(0.88, 0.72, 0.36), 12, 2, 5, 5)
	sf_st.shadow_size = 3
	sp_frame.add_theme_stylebox_override("panel", sf_st)
	s_col.add_child(sp_frame)

	_turntable_container = SubViewportContainer.new()
	_turntable_container.custom_minimum_size = Vector2(182, 252)
	_turntable_container.stretch = true
	_turntable_container.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_turntable_container.gui_input.connect(_on_turntable_gui_input)
	sp_frame.add_child(_turntable_container)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(364, 504)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_turntable_container.add_child(vp)

	var stage := Node3D.new()
	stage.name = "HeroTurntableStage"
	vp.add_child(stage)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.20, 0.32, 0.24)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.82, 0.74)
	env.ambient_light_energy = 0.58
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
	rim_light.light_color = Color(0.72, 0.90, 1.0)
	rim_light.light_energy = 0.36
	stage.add_child(rim_light)

	# Storybook Stone & Moss Meadow Pedestal under Hero Boots
	var ped := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.72; cyl.bottom_radius = 0.78; cyl.height = 0.14; cyl.radial_segments = 24
	ped.mesh = cyl
	var ped_mat := StandardMaterial3D.new()
	ped_mat.albedo_color = Color(0.42, 0.56, 0.32)
	ped_mat.roughness = 0.88
	ped.material_override = ped_mat
	ped.position = Vector3(0.0, -0.07, 0.0)
	stage.add_child(ped)

	var ped_rim := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 0.80; rcyl.bottom_radius = 0.85; rcyl.height = 0.09; rcyl.radial_segments = 24
	ped_rim.mesh = rcyl
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.60, 0.52, 0.40)
	rim_mat.roughness = 0.90
	ped_rim.material_override = rim_mat
	ped_rim.position = Vector3(0.0, -0.11, 0.0)
	stage.add_child(ped_rim)

	_hero_preview_3d = HeroModelScript.new()
	_hero_preview_3d.name = "PreviewHero3D"
	_hero_preview_3d.set_preview_flat(true)
	stage.add_child(_hero_preview_3d)
	_hero_preview_3d.set_outline_width(0.0046)

	var cam := Camera3D.new()
	cam.fov = 27.0
	cam.position = Vector3(0.0, 1.24, 5.15)
	stage.add_child(cam)
	cam.look_at(Vector3(0.0, 1.06, 0.0), Vector3.UP)
	cam.current = true

	var s_cap := Label.new()
	s_cap.text = "Live 8-Dir Hero Preview"
	s_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_cap.add_theme_font_size_override("font_size", 12)
	s_cap.add_theme_color_override("font_color", Color(0.86, 0.80, 0.68))
	s_col.add_child(s_cap)

	# Turntable Controls + Walk Toggle + Randomize
	var rot_row := HBoxContainer.new()
	rot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rot_row.add_theme_constant_override("separation", 7)
	left.add_child(rot_row)

	var rl := _make_btn("< Turn", Color(0.24, 0.19, 0.14), Color(0.76, 0.60, 0.32), 12)
	rl.pressed.connect(func():
		var step := PI * 0.25 if _selected_preset == "hero-male-1" else PI * 0.5
		_target_yaw -= step
		_update_dir_label()
	)
	rot_row.add_child(rl)

	_dir_label = Label.new()
	_dir_label.custom_minimum_size = Vector2(58, 0)
	_dir_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dir_label.add_theme_font_size_override("font_size", 12)
	_dir_label.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
	rot_row.add_child(_dir_label)

	var rr := _make_btn("Turn >", Color(0.24, 0.19, 0.14), Color(0.76, 0.60, 0.32), 12)
	rr.pressed.connect(func():
		var step := PI * 0.25 if _selected_preset == "hero-male-1" else PI * 0.5
		_target_yaw += step
		_update_dir_label()
	)
	rot_row.add_child(rr)

	_walk_btn = _make_btn("Walk", Color(0.20, 0.34, 0.24), Color(0.68, 0.84, 0.56), 12)
	_walk_btn.pressed.connect(func():
		_preview_walking = not _preview_walking
		_walk_btn.text = "Idle" if _preview_walking else "Walk"
		if _hero_preview_3d != null:
			_hero_preview_3d.set_locomotion(1.0 if _preview_walking else 0.0, false, false)
	)
	rot_row.add_child(_walk_btn)

	var rand_btn := _make_btn("Random", Color(0.26, 0.22, 0.38), Color(0.78, 0.66, 0.94), 12)
	rand_btn.pressed.connect(_on_randomize)
	rot_row.add_child(rand_btn)

	_summary_label = Label.new()
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_label.add_theme_font_size_override("font_size", 12)
	_summary_label.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
	left.add_child(_summary_label)

	# ==========================================================================
	# RIGHT PANEL: NAME + APPEARANCE + INDEPENDENT TOP & BOTTOM DYE SWATCHES
	# ==========================================================================
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	split.add_child(right)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 12)
	right.add_child(hdr_row)
	var sec1 := Label.new()
	sec1.text = "FORGE YOUR WAYFARER"
	sec1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec1.add_theme_font_size_override("font_size", 20)
	sec1.add_theme_color_override("font_color", Color(1.0, 0.91, 0.56))
	hdr_row.add_child(sec1)
	var sub_tag := Label.new()
	sub_tag.text = "Sunmeadow Initiate"
	sub_tag.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	sub_tag.add_theme_font_size_override("font_size", 12)
	sub_tag.add_theme_color_override("font_color", Color(0.78, 0.84, 0.72))
	hdr_row.add_child(sub_tag)

	# Hero Name Input
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	right.add_child(name_row)
	var nl := Label.new()
	nl.text = "Hero Name:"
	nl.add_theme_font_size_override("font_size", 14)
	nl.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78))
	name_row.add_child(nl)
	_name_input = LineEdit.new()
	_name_input.text = "EJ"
	_name_input.placeholder_text = "Enter your hero name..."
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.add_theme_font_size_override("font_size", 15)
	_name_input.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	var le_st := _make_style(Color(0.20, 0.16, 0.12), Color(0.84, 0.68, 0.34), 9, 2, 12, 6)
	le_st.shadow_size = 0
	_name_input.add_theme_stylebox_override("normal", le_st)
	_name_input.text_changed.connect(func(_nt): _update_nameplate())
	name_row.add_child(_name_input)

	# 1. Appearance Style (6 Hero Presets)
	right.add_child(_make_section_header("APPEARANCE STYLE"))
	var pgrid := GridContainer.new()
	pgrid.columns = 3
	pgrid.add_theme_constant_override("h_separation", 8)
	pgrid.add_theme_constant_override("v_separation", 7)
	right.add_child(pgrid)
	for pr in HERO_PRESETS:
		var pid: String = str(pr["id"])
		var b := _make_btn(str(pr["label"]), Color(0.20, 0.16, 0.12), Color(0.58, 0.46, 0.28), 13)
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_selected_preset = pid
			_refresh_preview()
		)
		pgrid.add_child(b)
		_preset_buttons[pid] = b

	# 2. Top / Jacket Color
	right.add_child(_make_section_header("TOP / JACKET DYE"))
	var top_grid := GridContainer.new()
	top_grid.columns = 3
	top_grid.add_theme_constant_override("h_separation", 8)
	top_grid.add_theme_constant_override("v_separation", 7)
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

	# 3. Bottom / Pants Color
	right.add_child(_make_section_header("BOTTOM / PANTS DYE"))
	var bot_grid := GridContainer.new()
	bot_grid.columns = 3
	bot_grid.add_theme_constant_override("h_separation", 8)
	bot_grid.add_theme_constant_override("v_separation", 7)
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

	# Gleaming Primary Begin Adventure Button
	var start_btn := _make_btn("BEGIN YOUR JOURNEY IN SUNMEADOW  ->", Color(0.16, 0.46, 0.24), Color(1.0, 0.88, 0.44), 16)
	start_btn.custom_minimum_size = Vector2(0, 44)
	start_btn.pressed.connect(_on_begin_adventure)
	right.add_child(start_btn)

func _update_nameplate() -> void:
	if _nameplate_lbl == null:
		return
	var nm := _name_input.text.strip_edges() if _name_input != null else "EJ"
	if nm.is_empty():
		nm = "Wayfarer"
	var role := "Wayfarer"
	for pr in HERO_PRESETS:
		if str(pr["id"]) == _selected_preset:
			role = str(pr["label"])
			break
	_nameplate_lbl.text = "%s  •  %s" % [nm, role]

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
		if deg >= 337.5 or deg < 22.5: _dir_label.text = "Front"
		elif deg < 67.5: _dir_label.text = "Front-R"
		elif deg < 112.5: _dir_label.text = "Right"
		elif deg < 157.5: _dir_label.text = "Back-R"
		elif deg < 202.5: _dir_label.text = "Back"
		elif deg < 247.5: _dir_label.text = "Back-L"
		elif deg < 292.5: _dir_label.text = "Left"
		else: _dir_label.text = "Front-L"
	else:
		if deg >= 315.0 or deg < 45.0: _dir_label.text = "Front"
		elif deg < 135.0: _dir_label.text = "Right"
		elif deg < 225.0: _dir_label.text = "Back"
		else: _dir_label.text = "Left"

func _on_randomize() -> void:
	_selected_preset = str(HERO_PRESETS[randi() % HERO_PRESETS.size()]["id"])
	_selected_top_name = str(GameState.OUTFIT_TOP_DYES[randi() % GameState.OUTFIT_TOP_DYES.size()]["name"])
	_selected_bottom_name = str(GameState.OUTFIT_BOTTOM_DYES[randi() % GameState.OUTFIT_BOTTOM_DYES.size()]["name"])
	_refresh_preview()

func _refresh_preview() -> void:
	_update_dir_label()
	_update_nameplate()
	_portrait_rect.texture = GameState.load_crisp_tex("res://assets/sprites/portrait-%s.png" % _selected_preset)
	_portrait_rect.modulate = Color.WHITE
	GameState.apply_outfit_dye_to_material(_portrait_mat, _selected_preset, _selected_top_name, _selected_bottom_name, true)

	if _hero_preview_3d != null:
		_hero_preview_3d.apply_customization(_selected_preset, _selected_top_name, _selected_bottom_name)
		_hero_preview_3d.set_locomotion(1.0 if _preview_walking else 0.0, false, false)

	_summary_label.text = "Jacket: %s   •   Pants: %s" % [_selected_top_name, _selected_bottom_name]

	for pid in _preset_buttons.keys():
		var b: Button = _preset_buttons[pid]
		var active: bool = (pid == _selected_preset)
		var st := _make_style(Color(0.18, 0.42, 0.24) if active else Color(0.20, 0.16, 0.12), Color(1.0, 0.88, 0.46) if active else Color(0.56, 0.44, 0.26), 9, 2, 10, 6)
		st.border_width_top = 3 if active else 2
		st.shadow_size = 2 if active else 0
		b.add_theme_stylebox_override("normal", st)

	for td in GameState.OUTFIT_TOP_DYES:
		var tn: String = str(td["name"])
		if not _top_buttons.has(tn): continue
		var b: Button = _top_buttons[tn]
		var active: bool = (tn == _selected_top_name)
		var st := _make_style(Color(0.30, 0.24, 0.14) if active else Color(0.18, 0.14, 0.11), Color(1.0, 0.88, 0.46) if active else Color(0.52, 0.42, 0.26), 9, 3 if active else 2, 10, 6)
		st.content_margin_left = 34
		st.shadow_size = 2 if active else 0
		b.add_theme_stylebox_override("normal", st)

	for bd in GameState.OUTFIT_BOTTOM_DYES:
		var bn: String = str(bd["name"])
		if not _bottom_buttons.has(bn): continue
		var b: Button = _bottom_buttons[bn]
		var active: bool = (bn == _selected_bottom_name)
		var st := _make_style(Color(0.30, 0.24, 0.14) if active else Color(0.18, 0.14, 0.11), Color(1.0, 0.88, 0.46) if active else Color(0.52, 0.42, 0.26), 9, 3 if active else 2, 10, 6)
		st.content_margin_left = 34
		st.shadow_size = 2 if active else 0
		b.add_theme_stylebox_override("normal", st)

func _on_begin_adventure() -> void:
	GameState.reset_new_game(_name_input.text, _selected_preset, _selected_top_name, _selected_bottom_name)
	_start_loading_world()

# ==============================================================================
# STAGE 3: OFFICIAL KEY-ART LOADING SCREEN (With Sculpted Logo!)
# ==============================================================================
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

	# Sculpted logo centered cleanly at the TOP of the image during loading (matching Title Screen!)
	var load_logo := TextureRect.new()
	load_logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	load_logo.offset_left = -192
	load_logo.offset_right = 218
	load_logo.offset_top = 6
	load_logo.offset_bottom = 184
	load_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	load_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	load_logo.texture = GameState.load_crisp_tex("res://assets/ui/wildbound_logo.png")
	_loading_overlay.add_child(load_logo)

	var banner := PanelContainer.new()
	banner.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	banner.offset_left = 190
	banner.offset_right = -190
	banner.offset_top = -78
	banner.offset_bottom = -22
	var b_sb := _make_style(Color(0.06, 0.06, 0.09, 0.50), Color(0.92, 0.78, 0.42, 0.76), 16, 1, 20, 8)
	b_sb.border_width_top = 2
	b_sb.border_width_bottom = 2
	banner.add_theme_stylebox_override("panel", b_sb)
	_loading_overlay.add_child(banner)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	banner.add_child(bv)

	_loading_status = Label.new()
	_loading_status.text = "Awakening Sunmeadow Village..."
	_loading_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_status.add_theme_font_size_override("font_size", 13)
	_loading_status.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	_loading_status.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05, 0.90))
	_loading_status.add_theme_constant_override("outline_size", 2)
	bv.add_child(_loading_status)

	_loading_bar = ProgressBar.new()
	_loading_bar.min_value = 0.0
	_loading_bar.max_value = 100.0
	_loading_bar.value = 6.0
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size = Vector2(0, 8)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.10, 0.09, 0.12, 0.65)
	bg_sb.border_color = Color(0.76, 0.60, 0.30, 0.88)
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
	if not GameState.current_interior_id.is_empty() and GameState.has_saved_interior_pos:
		_load_scene_path = "res://scenes/interior_room.tscn"
	else:
		_load_scene_path = GameState.get_zone_scene_path(GameState.current_zone_id)
	_is_loading_world = true
	_load_elapsed = 0.0
	if _loading_overlay != null:
		_loading_overlay.visible = true
		_loading_overlay.move_to_front()
	if _loading_bar != null:
		_loading_bar.value = 8.0
	ResourceLoader.load_threaded_request(_load_scene_path)
