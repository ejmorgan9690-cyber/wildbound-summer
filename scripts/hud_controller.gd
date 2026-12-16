extends CanvasLayer
class_name HudController

# Complete Storybook HUD & Gameplay Modals for Wildbound (Steam PC & Android Mobile)
# Top Bar, Parchment Toasts, Dialogue, Party, Pack (with item icons & gold values),
# OSRS 1-99 Skills + Level-Up Celebration, Shop, Fishing Reel-In Minigame,
# Turn-Based Wildkin Battle, and Optional Touch D-Pad (OFF by default).

signal modal_state_changed(is_open: bool)
signal time_cycle_requested
signal zoom_delta_requested(delta_zoom: float)
signal mobile_vector_changed(vec: Vector2)
signal mobile_interact_pressed

const OutfitShader2D := preload("res://shaders/outfit_recolor_2d.gdshader")
const CutsceneOverlayScript := preload("res://scripts/cutscene_overlay.gd")

var _location_name: String = "Sunmeadow Village"
var _top_loc_label: Label
var _top_quest_label: Label
var _top_gold_label: Label
var _top_name_label: Label
var _top_sky_btn: Button
var _top_sky_icon: TextureRect
var _top_sky_lbl: Label
var _top_portrait: TextureRect
var _top_portrait_mat: ShaderMaterial
var _hud_icon_cache: Dictionary = {}

var _prompt_panel: PanelContainer
var _prompt_label: Label

var _toast_panel: Control
var _toast_label: Label
var _toast_timer: float = 0.0

# Client-Local-Only Floating Overhead XP Pops + Auto-Hiding OSRS Skill XP Tracker + Procedural Chimes
var _local_player: Node3D = null
var _xp_float_layer: Control = null
var _xp_stagger_count: int = 0
var _xp_combo_timer: float = 0.0
var _xp_combo_steps: int = 0
var _xp_tracker_panel: PanelContainer = null
var _xp_tracker_icon: TextureRect = null
var _xp_tracker_title: Label = null
var _xp_tracker_sub: Label = null
var _xp_tracker_bar: ProgressBar = null
var _xp_tracker_timer: float = 0.0
var _sfx_player: AudioStreamPlayer = null
var _skill_icon_cache: Dictionary = {}

# Modals
var _modal_dim: ColorRect
var _dialogue_box: PanelContainer
var _dlg_portrait: TextureRect
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_actions: HBoxContainer
var _dlg_pages: Array[String] = []
var _dlg_page_idx: int = 0
var _dlg_buttons: Array[Dictionary] = []
var _dlg_opened_msec: int = 0

var _window_panel: PanelContainer
var _window_title: Label
var _window_body: VBoxContainer
var _shop_active_tab: String = "buy"
var _cutscene_overlay: CanvasLayer = null

var _levelup_panel: PanelContainer
var _levelup_icon: TextureRect
var _levelup_title: Label
var _levelup_desc: Label

# Fishing Minigame (Authentic Rod Tier + Bait Selector + Hold-to-Reel Physics!)
var _fish_panel: PanelContainer
var _fish_title_lbl: Label
var _fish_rod_lbl: Label
var _fish_bait_row: HBoxContainer
var _fish_bait_tag_lbl: Label
var _fish_bar: Control
var _fish_marker: ColorRect
var _fish_zone: ColorRect
var _fish_progress_bar: ProgressBar
var _fish_status: Label
var _fish_reel_btn: Button
var _fish_active: bool = false
var _fish_phase: String = "waiting" # "waiting" | "reeling" | "caught"
var _fish_wait_timer: float = 0.0
var _fish_holding: bool = false
var _fish_pos: float = 50.0 # 0..100
var _fish_vel: float = 0.0
var _fish_zone_center: float = 50.0 # 0..100
var _fish_zone_target: float = 62.0
var _fish_zone_width: float = 34.0
var _fish_progress: float = 24.0 # 0..100
var _fish_rod_data: Dictionary = {}

# Turn-Based Wildkin Battle
var _battle_panel: PanelContainer
var _battle_enemy: Dictionary = {}
var _battle_enemy_sprite: TextureRect
var _battle_enemy_name: Label
var _battle_enemy_hp: ProgressBar
var _battle_player_sprite: TextureRect
var _battle_player_name: Label
var _battle_player_hp: ProgressBar
var _battle_log: Label
var _battle_moves_box: HBoxContainer
var _battle_active: bool = false

# Mobile Touch Controls (OFF by default!)
var _touch_root: Control
var _touch_vec: Vector2 = Vector2.ZERO

var _any_modal_open: bool = false

func _ready() -> void:
	layer = 10
	_xp_float_layer = Control.new()
	_xp_float_layer.name = "LocalFloatingXPLayer"
	_xp_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xp_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_xp_float_layer)

	_build_top_bar()
	_build_xp_tracker()
	_build_prompt_and_toast()
	_build_modal_backdrop()
	_build_dialogue_box()
	_build_generic_window()
	_build_levelup_banner()
	_build_fishing_overlay()
	_build_battle_overlay()
	_build_touch_controls()
	_setup_sfx_synth()

	_cutscene_overlay = CutsceneOverlayScript.new()
	add_child(_cutscene_overlay)
	_cutscene_overlay.cutscene_finished.connect(func(_cid: String):
		_set_modal_open(false)
	)

	GameState.state_changed.connect(_refresh_top_bar)
	GameState.skill_xp_gained.connect(_on_local_skill_xp_gained)
	GameState.skill_leveled_up.connect(_on_skill_leveled_up)
	GameState.toast_requested.connect(show_toast)
	_refresh_top_bar()

func set_local_player_ref(p: Node3D) -> void:
	_local_player = p

func play_cutscene(cutscene_id: String, on_complete: Callable = Callable()) -> void:
	if _cutscene_overlay == null:
		if on_complete.is_valid():
			on_complete.call()
		return
	close_all_modals()
	_set_modal_open(true)
	_cutscene_overlay.play_cutscene(cutscene_id, on_complete)

func set_location_name(loc: String) -> void:
	_location_name = loc
	if _top_loc_label:
		_top_loc_label.text = loc

func set_prompt_text(txt: String) -> void:
	if _prompt_panel == null:
		return
	if txt.is_empty() or _any_modal_open:
		_prompt_panel.visible = false
	else:
		_prompt_label.text = txt
		_prompt_panel.visible = true

func show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	_toast_panel.scale = Vector2(0.90, 0.96)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_toast_panel, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_toast_panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_timer = 4.2

func _make_panel_style(bg: Color, border: Color, radius: int = 10, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 6
	return sb

func _style_bar(bar: ProgressBar, fill_col: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.09, 0.07)
	bg.border_color = Color(0.55, 0.45, 0.26)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)
	var fl := StyleBoxFlat.new()
	fl.bg_color = fill_col
	fl.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fl)

func _make_btn(text: String, accent := Color(0.27, 0.20, 0.14), border := Color(0.82, 0.66, 0.34)) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	var st := _make_panel_style(accent, border, 7, 2)
	st.content_margin_left = 10; st.content_margin_right = 10; st.content_margin_top = 6; st.content_margin_bottom = 6
	var st_h := _make_panel_style(accent.lightened(0.14), Color(1.0, 0.86, 0.45), 7, 2)
	st_h.content_margin_left = 10; st_h.content_margin_right = 10; st_h.content_margin_top = 6; st_h.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st_h)
	b.add_theme_stylebox_override("pressed", st_h)
	return b

# ==============================================================================
# CRISP CUSTOM RPG HUD ICONS (24x24 Hand-Crafted Pixel/Emblem Icons — Zero Broken Fonts!)
# ==============================================================================
func _get_hud_icon(icon_id: String) -> ImageTexture:
	if _hud_icon_cache.has(icon_id):
		return _hud_icon_cache[icon_id]
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match icon_id:
		"wildkin":
			# Vibrant emerald spirit leaf / paw emblem
			for y in range(4, 20):
				for x in range(4, 20):
					var dx := (x - 12.0) / 7.5
					var dy := (y - 12.0) / 7.5
					if dx * dx + dy * dy <= 1.0 and (x + y >= 15) and (x + y <= 33):
						var hi := Color(0.56, 0.96, 0.54) if (x < 12 and y < 12) else Color(0.24, 0.74, 0.34)
						img.set_pixel(x, y, hi)
			for i in range(6, 19):
				img.set_pixel(i, 24 - i, Color(0.92, 1.0, 0.78))
		"bag":
			# Warm leather adventurer satchel with golden clasp
			for y in range(9, 21):
				for x in range(4, 20):
					var c := Color(0.76, 0.48, 0.22) if y < 14 else Color(0.60, 0.36, 0.16)
					if x == 4 or x == 19 or y == 20: c = Color(0.32, 0.18, 0.08)
					img.set_pixel(x, y, c)
			for x in range(8, 16):
				img.set_pixel(x, 6, Color(0.84, 0.62, 0.32))
				img.set_pixel(x, 7, Color(0.68, 0.44, 0.20))
			for y in range(7, 10):
				img.set_pixel(8, y, Color(0.76, 0.52, 0.24))
				img.set_pixel(15, y, Color(0.76, 0.52, 0.24))
			for y in range(13, 17):
				for x in range(10, 14):
					img.set_pixel(x, y, Color(1.0, 0.84, 0.32))
		"skills":
			# Bright golden 4-point skill mastery star + sapphire gem center
			for y in range(3, 21):
				for x in range(3, 21):
					var ax := absf(x - 11.5)
					var ay := absf(y - 11.5)
					if (ax + ay <= 7.2) or (ax <= 1.8 and ay <= 8.5) or (ay <= 1.8 and ax <= 8.5):
						var c := Color(0.45, 0.82, 1.0) if (ax + ay < 3.2) else Color(0.98, 0.82, 0.34)
						img.set_pixel(x, y, c)
		"day":
			# Radiant golden sun
			for y in range(6, 18):
				for x in range(6, 18):
					if (x - 11.5) * (x - 11.5) + (y - 11.5) * (y - 11.5) <= 22.0:
						img.set_pixel(x, y, Color(1.0, 0.86, 0.28))
			for r in [Vector2i(12, 2), Vector2i(12, 3), Vector2i(12, 20), Vector2i(12, 21), Vector2i(2, 12), Vector2i(3, 12), Vector2i(20, 12), Vector2i(21, 12), Vector2i(5, 5), Vector2i(18, 5), Vector2i(5, 18), Vector2i(18, 18)]:
				img.set_pixel(r.x, r.y, Color(1.0, 0.92, 0.50))
		"dusk":
			# Warm sunset half-sun over horizon
			for y in range(8, 17):
				for x in range(5, 19):
					if (x - 11.5) * (x - 11.5) + (y - 16.0) * (y - 16.0) <= 34.0:
						img.set_pixel(x, y, Color(1.0, 0.56, 0.26))
			for x in range(3, 21):
				img.set_pixel(x, 17, Color(0.96, 0.78, 0.42))
				img.set_pixel(x, 18, Color(0.68, 0.42, 0.56))
		"night":
			# Luminous silver-gold crescent moon + tiny stars
			for y in range(4, 20):
				for x in range(4, 20):
					var d1 := (x - 11.0) * (x - 11.0) + (y - 12.0) * (y - 12.0)
					var d2 := (x - 14.2) * (x - 14.2) + (y - 10.5) * (y - 10.5)
					if d1 <= 46.0 and d2 >= 32.0:
						img.set_pixel(x, y, Color(0.84, 0.90, 1.0))
			img.set_pixel(17, 6, Color(1.0, 0.94, 0.60)); img.set_pixel(18, 15, Color(1.0, 0.94, 0.60))
		"pad":
			# Classic golden-bronze RPG D-pad cross
			for y in range(5, 19):
				for x in range(9, 15): img.set_pixel(x, y, Color(0.86, 0.76, 0.56))
			for y in range(9, 15):
				for x in range(5, 19): img.set_pixel(x, y, Color(0.86, 0.76, 0.56))
			for y in range(10, 14):
				for x in range(10, 14): img.set_pixel(x, y, Color(0.54, 0.44, 0.30))
		"save":
			# Bound adventure journal / quill seal
			for y in range(4, 20):
				for x in range(6, 19):
					var c := Color(0.32, 0.76, 0.46) if x > 7 else Color(0.18, 0.46, 0.28)
					img.set_pixel(x, y, c)
			for y in range(7, 13):
				for x in range(9, 16): img.set_pixel(x, y, Color(0.98, 0.92, 0.74))
			for x in range(9, 16): img.set_pixel(x, 16, Color(0.98, 0.82, 0.34))
		"menu":
			# Crisp gilded heraldic menu bars
			for row_y in [6, 11, 16]:
				for dy in range(2):
					for x in range(5, 19):
						img.set_pixel(x, row_y + dy, Color(0.98, 0.84, 0.52))
		"coin":
			# Gleaming Solara gold coin
			for y in range(4, 20):
				for x in range(4, 20):
					var d := (x - 11.5) * (x - 11.5) + (y - 11.5) * (y - 11.5)
					if d <= 56.0:
						var c := Color(1.0, 0.88, 0.30) if d < 36.0 else Color(0.82, 0.58, 0.14)
						img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_hud_icon_cache[icon_id] = tex
	return tex

func _make_icon_tab(label_txt: String, icon_id: String, accent: Color, border: Color, cb: Callable) -> Dictionary:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(62, 54)
	var st := _make_panel_style(accent, border, 10, 2)
	st.content_margin_left = 4; st.content_margin_right = 4; st.content_margin_top = 4; st.content_margin_bottom = 3
	st.border_width_top = 3
	var st_h := _make_panel_style(accent.lightened(0.16), Color(1.0, 0.90, 0.48), 10, 2)
	st_h.content_margin_left = 4; st_h.content_margin_right = 4; st_h.content_margin_top = 4; st_h.content_margin_bottom = 3
	st_h.border_width_top = 3
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st_h)
	btn.add_theme_stylebox_override("pressed", st_h)
	btn.pressed.connect(cb)

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(v)

	var ic := TextureRect.new()
	ic.texture = _get_hud_icon(icon_id)
	ic.custom_minimum_size = Vector2(24, 24)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)

	var lbl := Label.new()
	lbl.text = label_txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(lbl)

	return {"btn": btn, "icon": ic, "label": lbl}

# ==============================================================================
# SCULPTED FLOATING RPG TOP HUD (Adventurer Crest Left + Ornate Icon-Tab Dock Right!)
# ==============================================================================
func _build_top_bar() -> void:
	# 1. TOP-LEFT FLOATING ADVENTURER CREST CARD + PARCHMENT QUEST RIBBON
	var left_stack := VBoxContainer.new()
	left_stack.set_anchors_preset(Control.PRESET_TOP_LEFT)
	left_stack.offset_left = 14
	left_stack.offset_top = 10
	left_stack.offset_right = 470
	left_stack.offset_bottom = 114
	left_stack.add_theme_constant_override("separation", 5)
	left_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(left_stack)

	var crest := PanelContainer.new()
	var c_st := _make_panel_style(Color(0.14, 0.10, 0.07, 0.94), Color(0.88, 0.70, 0.34), 14, 2)
	c_st.content_margin_left = 10; c_st.content_margin_right = 14; c_st.content_margin_top = 6; c_st.content_margin_bottom = 6
	crest.add_theme_stylebox_override("panel", c_st)
	left_stack.add_child(crest)

	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 10)
	crest.add_child(ch)

	var pframe := PanelContainer.new()
	var pstyle := _make_panel_style(Color(0.24, 0.17, 0.10, 0.98), Color(0.96, 0.80, 0.38), 11, 2)
	pstyle.content_margin_left = 3; pstyle.content_margin_right = 3; pstyle.content_margin_top = 2; pstyle.content_margin_bottom = 2
	pframe.add_theme_stylebox_override("panel", pstyle)
	ch.add_child(pframe)

	_top_portrait = TextureRect.new()
	_top_portrait.custom_minimum_size = Vector2(46, 46)
	_top_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_top_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_top_portrait_mat = ShaderMaterial.new()
	_top_portrait_mat.shader = OutfitShader2D
	_top_portrait.material = _top_portrait_mat
	pframe.add_child(_top_portrait)

	var info_col := VBoxContainer.new()
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override("separation", 4)
	ch.add_child(info_col)

	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 8)
	info_col.add_child(r1)

	_top_name_label = Label.new()
	_top_name_label.add_theme_font_size_override("font_size", 16)
	_top_name_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.62))
	r1.add_child(_top_name_label)

	var loc_pill := PanelContainer.new()
	var lp_st := _make_panel_style(Color(0.14, 0.30, 0.19, 0.94), Color(0.50, 0.78, 0.46), 8, 1)
	lp_st.content_margin_left = 8; lp_st.content_margin_right = 8; lp_st.content_margin_top = 1; lp_st.content_margin_bottom = 1
	loc_pill.add_theme_stylebox_override("panel", lp_st)
	r1.add_child(loc_pill)

	_top_loc_label = Label.new()
	_top_loc_label.text = _location_name
	_top_loc_label.add_theme_font_size_override("font_size", 12)
	_top_loc_label.add_theme_color_override("font_color", Color(0.88, 0.98, 0.86))
	loc_pill.add_child(_top_loc_label)

	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 6)
	info_col.add_child(r2)

	var coin_ic := TextureRect.new()
	coin_ic.texture = _get_hud_icon("coin")
	coin_ic.custom_minimum_size = Vector2(18, 18)
	coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r2.add_child(coin_ic)

	_top_gold_label = Label.new()
	_top_gold_label.add_theme_font_size_override("font_size", 14)
	_top_gold_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	r2.add_child(_top_gold_label)

	# Warm Parchment Quest Scroll Ribbon tucked cleanly below the crest!
	var q_panel := PanelContainer.new()
	var q_st := _make_panel_style(Color(0.93, 0.87, 0.72, 0.92), Color(0.56, 0.38, 0.18), 9, 2)
	q_st.content_margin_left = 10; q_st.content_margin_right = 10; q_st.content_margin_top = 3; q_st.content_margin_bottom = 3
	q_panel.add_theme_stylebox_override("panel", q_st)
	left_stack.add_child(q_panel)

	_top_quest_label = Label.new()
	_top_quest_label.add_theme_font_size_override("font_size", 12)
	_top_quest_label.add_theme_color_override("font_color", Color(0.24, 0.15, 0.08))
	q_panel.add_child(_top_quest_label)

	# 2. TOP-RIGHT FLOATING ORNATE RPG ICON-TAB DOCK (7 Sculpted Icon Medallions!)
	var dock := PanelContainer.new()
	dock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dock.offset_left = -498
	dock.offset_right = -14
	dock.offset_top = 10
	dock.offset_bottom = 78
	var d_st := _make_panel_style(Color(0.12, 0.09, 0.06, 0.92), Color(0.86, 0.68, 0.34), 14, 2)
	d_st.content_margin_left = 8; d_st.content_margin_right = 8; d_st.content_margin_top = 6; d_st.content_margin_bottom = 6
	dock.add_theme_stylebox_override("panel", d_st)
	add_child(dock)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	dock.add_child(tab_row)

	tab_row.add_child(_make_icon_tab("Wildkin", "wildkin", Color(0.18, 0.30, 0.18), Color(0.62, 0.84, 0.46), open_party_modal)["btn"])
	tab_row.add_child(_make_icon_tab("Bag", "bag", Color(0.30, 0.20, 0.11), Color(0.88, 0.70, 0.36), open_pack_modal)["btn"])
	tab_row.add_child(_make_icon_tab("Skills", "skills", Color(0.16, 0.24, 0.36), Color(0.54, 0.78, 0.96), open_skills_modal)["btn"])

	var sky_t := _make_icon_tab("Day", "day", Color(0.24, 0.20, 0.34), Color(0.76, 0.72, 0.94), func(): time_cycle_requested.emit())
	_top_sky_btn = sky_t["btn"]
	_top_sky_icon = sky_t["icon"]
	_top_sky_lbl = sky_t["label"]
	_top_sky_btn.tooltip_text = "Cycle Time of Day (Day / Dusk / Night)"
	tab_row.add_child(_top_sky_btn)

	var pad_t := _make_icon_tab("Pad", "pad", Color(0.22, 0.18, 0.14), Color(0.68, 0.58, 0.44), _toggle_touch_pad)
	(pad_t["btn"] as Button).tooltip_text = "Toggle Touch Controls (Android / Mobile)"
	tab_row.add_child(pad_t["btn"])

	tab_row.add_child(_make_icon_tab("Save", "save", Color(0.14, 0.32, 0.22), Color(0.52, 0.86, 0.62), func():
		GameState.save_game()
		show_toast("Adventure saved to journal!")
	)["btn"])

	tab_row.add_child(_make_icon_tab("Menu", "menu", Color(0.34, 0.15, 0.13), Color(0.88, 0.54, 0.46), func():
		GameState.save_game()
		GameState.clear_cached_overworld()
		get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
	)["btn"])

func _refresh_top_bar() -> void:
	if _top_name_label == null:
		return
	_top_name_label.text = "%s  •  %s" % [GameState.player_name, GameState.rank]
	_top_gold_label.text = "%d Gold" % GameState.gold
	_top_quest_label.text = "Quest: %s" % GameState.get_active_quest_text()
	if _top_sky_lbl != null:
		_top_sky_lbl.text = GameState.time_of_day.capitalize()
	if _top_sky_icon != null:
		_top_sky_icon.texture = _get_hud_icon(GameState.time_of_day)
	var ptex := GameState.load_tex("res://assets/sprites/portrait-%s.png" % GameState.hero_preset)
	if ptex == null:
		ptex = GameState.load_tex("res://assets/sprites/portrait-hero-male-1.png")
	if ptex != null:
		_top_portrait.texture = ptex
	GameState.apply_outfit_dye_to_material(_top_portrait_mat, GameState.hero_preset, GameState.outfit_top_name, GameState.outfit_bottom_name, true)

# ==============================================================================
# BOTTOM INTERACTION PROMPT & PARCHMENT SCROLL TOAST
# ==============================================================================
func _build_prompt_and_toast() -> void:
	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.offset_left = -230
	_prompt_panel.offset_right = 230
	_prompt_panel.offset_top = -84
	_prompt_panel.offset_bottom = -40
	_prompt_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.10, 0.07, 0.92), Color(0.92, 0.76, 0.38), 16, 2))
	_prompt_panel.visible = false
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 15)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	_prompt_panel.add_child(_prompt_label)

	# Hand-Drawn Watercolor Parchment Scroll Banner (neatly positioned at top-center, clear of quest bar!)
	_toast_panel = Control.new()
	_toast_panel.name = "ParchmentScrollBanner"
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -265
	_toast_panel.offset_right = 265
	_toast_panel.offset_top = 98
	_toast_panel.offset_bottom = 172
	_toast_panel.pivot_offset = Vector2(265, 37)
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.visible = false
	add_child(_toast_panel)

	var scroll_bg := TextureRect.new()
	scroll_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scroll_bg.stretch_mode = TextureRect.STRETCH_SCALE
	scroll_bg.texture = GameState.load_tex("res://assets/ui/scroll_banner.png")
	scroll_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(scroll_bg)

	var scroll_pad := MarginContainer.new()
	scroll_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll_pad.add_theme_constant_override("margin_left", 68)
	scroll_pad.add_theme_constant_override("margin_right", 68)
	scroll_pad.add_theme_constant_override("margin_top", 14)
	scroll_pad.add_theme_constant_override("margin_bottom", 14)
	scroll_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(scroll_pad)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_toast_label.add_theme_font_size_override("font_size", 14)
	_toast_label.add_theme_color_override("font_color", Color(0.24, 0.14, 0.06))
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll_pad.add_child(_toast_label)

# ==============================================================================
# AUTO-HIDING OSRS MINI SKILL XP TRACKER + CLIENT-LOCAL OVERHEAD FLOATING XP
# ==============================================================================
func _get_skill_icon(skill_id: String) -> ImageTexture:
	if _skill_icon_cache.has(skill_id):
		return _skill_icon_cache[skill_id]
	var sz := 28
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match skill_id:
		"harvesting":
			# Crisp sunlit emerald leaf with golden midrib
			var leaf_hi := Color(0.42, 0.88, 0.34)
			var leaf_lo := Color(0.18, 0.56, 0.18)
			var vein := Color(0.92, 0.98, 0.62)
			for y in range(4, 24):
				for x in range(4, 24):
					var dx := (float(x) - 14.0) / 9.0
					var dy := (float(y) - 13.0) / 9.5
					var u := (dx + dy) * 0.72
					var v := (dx - dy) * 0.72
					if u * u * 0.75 + v * v * 2.1 <= 0.85:
						img.set_pixel(x, y, leaf_hi if (x + y < 27) else leaf_lo)
					if absf(v) < 0.09 and u > -0.70 and u < 0.82:
						img.set_pixel(x, y, vein)
		"fishing":
			# Crisp bright azure river fish & sparkle
			var body := Color(0.32, 0.78, 0.98)
			var fin := Color(0.16, 0.48, 0.78)
			for y in range(8, 21):
				for x in range(8, 24):
					var dx := (float(x) - 16.0) / 7.5
					var dy := (float(y) - 14.0) / 4.8
					if dx * dx + dy * dy <= 1.0:
						img.set_pixel(x, y, body if y < 15 else fin)
			for y in range(9, 20):
				for x in range(4, 9):
					if absf(float(y) - 14.0) <= float(9 - x):
						img.set_pixel(x, y, fin)
			img.set_pixel(20, 12, Color(0.08, 0.12, 0.18))
		_:
			# Crisp golden-steel mining pickaxe
			var wood := Color(0.62, 0.40, 0.20)
			var steel := Color(0.76, 0.82, 0.90)
			for i in range(6, 23):
				img.set_pixel(i, 27 - i, wood)
				img.set_pixel(mini(27, i + 1), 27 - i, wood)
			for x in range(6, 22):
				var y := int(round(6.0 + absf(float(x) - 14.0) * 0.48))
				if y >= 0 and y < sz:
					img.set_pixel(x, y, steel)
					if y + 1 < sz:
						img.set_pixel(x, y + 1, steel)
	var tex := ImageTexture.create_from_image(img)
	_skill_icon_cache[skill_id] = tex
	return tex

func _build_xp_tracker() -> void:
	_xp_tracker_panel = PanelContainer.new()
	_xp_tracker_panel.name = "MiniXPTracker"
	_xp_tracker_panel.position = Vector2(16, 108)
	_xp_tracker_panel.custom_minimum_size = Vector2(292, 58)
	_xp_tracker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_tracker_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.09, 0.07, 0.92), Color(0.92, 0.76, 0.34), 11, 2))
	_xp_tracker_panel.visible = false
	add_child(_xp_tracker_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_tracker_panel.add_child(h)

	_xp_tracker_icon = TextureRect.new()
	_xp_tracker_icon.custom_minimum_size = Vector2(30, 30)
	_xp_tracker_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_xp_tracker_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_xp_tracker_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_xp_tracker_icon)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)

	var top_r := HBoxContainer.new()
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top_r)

	_xp_tracker_title = Label.new()
	_xp_tracker_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_tracker_title.add_theme_font_size_override("font_size", 13)
	_xp_tracker_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
	_xp_tracker_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(_xp_tracker_title)

	_xp_tracker_sub = Label.new()
	_xp_tracker_sub.add_theme_font_size_override("font_size", 11)
	_xp_tracker_sub.add_theme_color_override("font_color", Color(0.86, 0.88, 0.78))
	_xp_tracker_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(_xp_tracker_sub)

	_xp_tracker_bar = ProgressBar.new()
	_xp_tracker_bar.custom_minimum_size = Vector2(0, 10)
	_xp_tracker_bar.min_value = 0.0
	_xp_tracker_bar.max_value = 100.0
	_xp_tracker_bar.show_percentage = false
	_xp_tracker_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_bar(_xp_tracker_bar, Color(0.32, 0.84, 0.36))
	v.add_child(_xp_tracker_bar)

func _setup_sfx_synth() -> void:
	_sfx_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.35
	_sfx_player.stream = gen
	_sfx_player.volume_db = -9.0
	add_child(_sfx_player)

func _play_synth_notes(notes: Array) -> void:
	if _sfx_player == null:
		return
	if not _sfx_player.playing:
		_sfx_player.play()
	var pb := _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var sr := 22050.0
	var phase := 0.0
	for n in notes:
		var freq: float = float(n[0])
		var dur: float = float(n[1])
		var vol: float = float(n[2])
		var frames := mini(pb.get_frames_available(), int(sr * dur))
		for i in range(frames):
			var t := float(i) / maxf(1.0, float(frames))
			var env := sin(minf(1.0, t * 14.0) * PI * 0.5) * pow(1.0 - t, 1.55)
			var sample := (sin(phase * TAU) * 0.78 + sin(phase * TAU * 2.0) * 0.22) * env * vol
			pb.push_frame(Vector2(sample, sample))
			phase = fposmod(phase + freq / sr, 1.0)

func _play_xp_chime(is_item_drop: bool) -> void:
	var pitch_mul := pow(1.05946, float(mini(_xp_combo_steps, 6)))
	if is_item_drop:
		_play_synth_notes([[523.25 * pitch_mul, 0.065, 0.36], [659.25 * pitch_mul, 0.11, 0.40]])
	else:
		_play_synth_notes([[440.0 * pitch_mul, 0.09, 0.26]])

func _play_levelup_fanfare() -> void:
	_play_synth_notes([[523.25, 0.08, 0.42], [659.25, 0.08, 0.44], [783.99, 0.09, 0.48], [1046.5, 0.18, 0.55]])

func _get_local_head_screen_pos() -> Vector2:
	var vp := get_viewport()
	if vp == null:
		return Vector2(640, 300)
	var vp_sz := vp.get_visible_rect().size
	if _local_player != null and is_instance_valid(_local_player):
		var cam := vp.get_camera_3d()
		if cam != null:
			var head_w := _local_player.global_position + Vector3(0.0, 2.52, 0.0)
			if not cam.is_position_behind(head_w):
				return cam.unproject_position(head_w)
	return Vector2(vp_sz.x * 0.5, vp_sz.y * 0.42)

# Strictly CLIENT-LOCAL overhead floating XP & item pop (NEVER visible to other players in multiplayer!)
func _on_local_skill_xp_gained(skill_id: String, amount: int, item_id: String) -> void:
	if amount <= 0 or _xp_float_layer == null:
		return
	_xp_combo_timer = 3.2
	_xp_combo_steps += 1
	_play_xp_chime(not item_id.is_empty())

	var head_s := _get_local_head_screen_pos()
	var stagger_y := float(_xp_stagger_count % 3) * 28.0
	_xp_stagger_count += 1

	# 1. Floating Overhead "[Skill Icon] +28 XP" badge right over the local player's head!
	var xp_color := Color(0.54, 1.0, 0.46) if skill_id == "harvesting" else (Color(0.52, 0.90, 1.0) if skill_id == "fishing" else Color(1.0, 0.86, 0.40))
	_spawn_local_overhead_pop(
		head_s + Vector2(0.0, -14.0 - stagger_y),
		_get_skill_icon(skill_id),
		"+%d XP" % amount,
		xp_color,
		19
	)

	# 2. Paired Item Loot Pop ("[Apple/Fish Icon] +1 Crisp Sunapple") slightly offset!
	if not item_id.is_empty() and GameState.ITEMS_DB.has(item_id):
		var item_name: String = str(GameState.ITEMS_DB[item_id]["name"])
		_spawn_local_overhead_pop(
			head_s + Vector2(18.0, 14.0 - stagger_y),
			GameState.get_item_icon(item_id),
			"+1 %s" % item_name,
			Color(1.0, 0.94, 0.62),
			15
		)

	# 3. Update & show Auto-Hiding OSRS-style Mini Skill XP Tracker!
	_show_mini_xp_tracker(skill_id)

func _spawn_local_overhead_pop(screen_center: Vector2, icon_tex: Texture2D, text_str: String, text_col: Color, font_sz: int) -> void:
	var holder := HBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_theme_constant_override("separation", 6)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if icon_tex != null:
		var ic := TextureRect.new()
		ic.texture = icon_tex
		ic.custom_minimum_size = Vector2(24, 24)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(ic)

	var lbl := Label.new()
	lbl.text = text_str
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.06, 0.02, 0.98))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(lbl)

	_xp_float_layer.add_child(holder)
	var est_w := float(text_str.length()) * (float(font_sz) * 0.62) + 34.0
	holder.position = Vector2(screen_center.x - est_w * 0.5, screen_center.y)
	holder.pivot_offset = Vector2(est_w * 0.5, 14.0)
	holder.scale = Vector2(0.62, 0.62)
	holder.modulate.a = 0.0

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(holder, "modulate:a", 1.0, 0.14)
	tw.tween_property(holder, "scale", Vector2(1.16, 1.16), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "position:y", holder.position.y - 68.0, 1.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "scale", Vector2.ONE, 0.18).set_delay(0.16)
	tw.tween_property(holder, "modulate:a", 0.0, 0.42).set_delay(1.02)
	tw.chain().tween_callback(holder.queue_free)

func _show_mini_xp_tracker(skill_id: String) -> void:
	if _xp_tracker_panel == null or not GameState.skills.has(skill_id):
		return
	var sk: Dictionary = GameState.skills[skill_id]
	var lvl: int = int(sk["level"])
	var xp: int = int(sk["xp"])
	var cur_base := GameState.xp_for_level(lvl)
	var next_req := GameState.xp_for_level(mini(99, lvl + 1))
	var span := maxf(1.0, float(next_req - cur_base))
	var pct := clampf(float(xp - cur_base) / span * 100.0, 0.0, 100.0)
	var rem := maxi(0, next_req - xp)

	var bar_col := Color(0.32, 0.84, 0.36) if skill_id == "harvesting" else (Color(0.32, 0.76, 0.96) if skill_id == "fishing" else Color(0.94, 0.72, 0.28))
	_style_bar(_xp_tracker_bar, bar_col)
	_xp_tracker_icon.texture = _get_skill_icon(skill_id)
	_xp_tracker_title.text = "%s  Lv. %d" % [sk["name"], lvl]
	_xp_tracker_sub.text = "%d XP to Lv. %d" % [rem, mini(99, lvl + 1)] if lvl < 99 else "MAX LEVEL!"

	if not _xp_tracker_panel.visible:
		_xp_tracker_panel.visible = true
		_xp_tracker_panel.modulate.a = 0.0
		_xp_tracker_bar.value = maxf(0.0, pct - 10.0)
		var fade_in := create_tween()
		fade_in.tween_property(_xp_tracker_panel, "modulate:a", 1.0, 0.18)
	else:
		_xp_tracker_panel.modulate.a = 1.0

	var bar_tw := create_tween()
	bar_tw.tween_property(_xp_tracker_bar, "value", pct, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_xp_tracker_timer = 4.6

# ==============================================================================
# MODAL BACKDROP & STATE MANAGEMENT
# ==============================================================================
func _build_modal_backdrop() -> void:
	_modal_dim = ColorRect.new()
	_modal_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_dim.color = Color(0.04, 0.03, 0.02, 0.52)
	_modal_dim.visible = false
	add_child(_modal_dim)

func _set_modal_open(open: bool) -> void:
	_any_modal_open = open
	_modal_dim.visible = open
	if open:
		_prompt_panel.visible = false
	modal_state_changed.emit(open)

func close_all_modals() -> void:
	_dialogue_box.visible = false
	_window_panel.visible = false
	_levelup_panel.visible = false
	_fish_panel.visible = false
	_fish_active = false
	_battle_panel.visible = false
	_battle_active = false
	_set_modal_open(false)

# ==============================================================================
# DIALOGUE MODAL
# ==============================================================================
func _build_dialogue_box() -> void:
	_dialogue_box = PanelContainer.new()
	_dialogue_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue_box.offset_left = -395
	_dialogue_box.offset_right = 395
	_dialogue_box.offset_top = -236
	_dialogue_box.offset_bottom = -58
	_dialogue_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.95, 0.90, 0.78, 0.98), Color(0.54, 0.36, 0.16), 14, 3))
	_dialogue_box.visible = false
	add_child(_dialogue_box)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	_dialogue_box.add_child(h)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.custom_minimum_size = Vector2(104, 126)
	_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(_dlg_portrait)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	h.add_child(v)

	_dlg_speaker = Label.new()
	_dlg_speaker.add_theme_font_size_override("font_size", 20)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.38, 0.20, 0.07))
	v.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_text.add_theme_font_size_override("font_size", 16)
	_dlg_text.add_theme_color_override("font_color", Color(0.18, 0.13, 0.08))
	v.add_child(_dlg_text)

	_dlg_actions = HBoxContainer.new()
	_dlg_actions.alignment = BoxContainer.ALIGNMENT_END
	_dlg_actions.add_theme_constant_override("separation", 10)
	v.add_child(_dlg_actions)

func open_dialogue(speaker: String, pages: Array, portrait_path: String = "", buttons: Array = []) -> void:
	close_all_modals()
	_dlg_speaker.text = speaker
	_dlg_pages.clear()
	for pg in pages:
		_dlg_pages.append(str(pg))
	_dlg_page_idx = 0
	_dlg_buttons.clear()
	for b in buttons:
		if b is Dictionary:
			_dlg_buttons.append(b)
	_dlg_opened_msec = Time.get_ticks_msec()
	var ptex := GameState.load_tex(portrait_path) if not portrait_path.is_empty() else null
	_dlg_portrait.visible = (ptex != null)
	if ptex != null:
		_dlg_portrait.texture = ptex
	_dialogue_box.visible = true
	_set_modal_open(true)
	_render_dialogue_page()

func _input(event: InputEvent) -> void:
	if _dialogue_box == null or not _dialogue_box.visible:
		return
	# Small debounce so the initial click that opened the NPC dialogue never immediately skips page 1
	if Time.get_ticks_msec() - _dlg_opened_msec < 180:
		return
	var advance := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			# Let dedicated action buttons (Shop / Bond / etc.) receive their own clicks cleanly
			for child in _dlg_actions.get_children():
				if child is Button and (child as Button).get_global_rect().has_point(mb.position):
					return
			advance = true
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			advance = true

	if advance:
		get_viewport().set_input_as_handled()
		if _dlg_page_idx < _dlg_pages.size() - 1:
			_dlg_page_idx += 1
			_render_dialogue_page()
		else:
			close_all_modals()

func _render_dialogue_page() -> void:
	if _dlg_page_idx < _dlg_pages.size():
		_dlg_text.text = _dlg_pages[_dlg_page_idx]
	for c in _dlg_actions.get_children():
		c.queue_free()

	var hint := Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.46, 0.34, 0.20, 0.85))
	if _dlg_page_idx < _dlg_pages.size() - 1:
		hint.text = "Click anywhere to continue... (%d/%d)" % [_dlg_page_idx + 1, _dlg_pages.size()]
		_dlg_actions.add_child(hint)
		var nxt := _make_btn("Continue ->", Color(0.24, 0.42, 0.24))
		nxt.pressed.connect(func():
			_dlg_page_idx += 1
			_render_dialogue_page()
		)
		_dlg_actions.add_child(nxt)
	else:
		hint.text = "Click anywhere to close"
		_dlg_actions.add_child(hint)
		for bdef in _dlg_buttons:
			var cb: Callable = bdef["callback"]
			var btn := _make_btn(str(bdef["label"]), bdef.get("color", Color(0.24, 0.42, 0.24)))
			btn.pressed.connect(func():
				close_all_modals()
				cb.call()
			)
			_dlg_actions.add_child(btn)
		var done_btn := _make_btn("Close", Color(0.36, 0.22, 0.16))
		done_btn.pressed.connect(close_all_modals)
		_dlg_actions.add_child(done_btn)

# ==============================================================================
# GENERIC WINDOW (PARTY, PACK, SKILLS, SHOP)
# ==============================================================================
func _build_generic_window() -> void:
	_window_panel = PanelContainer.new()
	_window_panel.set_anchors_preset(Control.PRESET_CENTER)
	_window_panel.offset_left = -420
	_window_panel.offset_right = 420
	_window_panel.offset_top = -268
	_window_panel.offset_bottom = 268
	_window_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.13, 0.10, 0.08, 0.98), Color(0.88, 0.72, 0.36), 16, 3))
	_window_panel.visible = false
	add_child(_window_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	_window_panel.add_child(root_v)

	var header := HBoxContainer.new()
	root_v.add_child(header)

	_window_title = Label.new()
	_window_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_window_title.add_theme_font_size_override("font_size", 22)
	_window_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55))
	header.add_child(_window_title)

	var close_b := _make_btn("X Close", Color(0.45, 0.18, 0.16))
	close_b.pressed.connect(close_all_modals)
	header.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(scroll)

	_window_body = VBoxContainer.new()
	_window_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_window_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_window_body)

func _open_window(title: String) -> void:
	close_all_modals()
	_window_title.text = title
	for c in _window_body.get_children():
		c.queue_free()
	_window_panel.visible = true
	_set_modal_open(true)

func open_party_modal() -> void:
	_open_window("Wildkin Party (%d / 6)" % GameState.party.size())
	if GameState.party.is_empty():
		var l := Label.new()
		l.text = "You have not bonded with a Wildkin yet! Visit Guildmaster Aldric inside the NW Wildbound Guildhall."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.add_theme_font_size_override("font_size", 16)
		_window_body.add_child(l)
		return
	for i in range(GameState.party.size()):
		var wk: Dictionary = GameState.party[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.18, 0.14), Color(0.65, 0.52, 0.30), 8, 1))
		_window_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var sp_id: String = str(wk.get("species_id", "bramblet"))
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(56, 56)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = GameState.load_tex(str(GameState.SPECIES_DB[sp_id]["sprite"]))
		row.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var lead_tag := "  [LEAD FOLLOWER]" if i == 0 else ""
		var t1 := Label.new()
		t1.text = "%s  Lv.%d  (%s)%s" % [wk["name"], int(wk["level"]), wk["type"], lead_tag]
		t1.add_theme_font_size_override("font_size", 16)
		t1.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
		info.add_child(t1)

		var held_str := "None"
		var held_id: String = str(wk.get("held_item", ""))
		if not held_id.is_empty() and GameState.ITEMS_DB.has(held_id):
			held_str = str(GameState.ITEMS_DB[held_id]["name"])
		var t2 := Label.new()
		t2.text = "HP: %d/%d  |  ATK %d  DEF %d  SPD %d  |  Held: %s" % [int(wk["hp"]), int(wk["max_hp"]), int(wk["atk"]), int(wk["def"]), int(wk["spd"]), held_str]
		t2.add_theme_font_size_override("font_size", 13)
		info.add_child(t2)

		if i > 0:
			var idx := i
			var lead_btn := _make_btn("Set Lead", Color(0.22, 0.40, 0.24))
			lead_btn.pressed.connect(func():
				var chosen: Dictionary = GameState.party[idx]
				GameState.party.remove_at(idx)
				GameState.party.push_front(chosen)
				GameState.save_game()
				GameState.state_changed.emit()
				open_party_modal()
			)
			row.add_child(lead_btn)

func open_pack_modal() -> void:
	_open_window("Explorer's Pack  —  %d Gold" % GameState.gold)
	if GameState.inventory.is_empty():
		var l := Label.new()
		l.text = "Your pack is empty."
		_window_body.add_child(l)
		return
	for item_id in GameState.inventory.keys():
		var qty: int = int(GameState.inventory[item_id])
		if qty <= 0 or not GameState.ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = GameState.ITEMS_DB[item_id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.18, 0.14), Color(0.65, 0.52, 0.30), 8, 1))
		_window_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = GameState.get_item_icon(item_id)
		row.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var l1 := Label.new()
		l1.text = "%s  x%d   (Value: %d G)" % [meta["name"], qty, int(meta["sell"])]
		l1.add_theme_font_size_override("font_size", 15)
		l1.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
		info.add_child(l1)

		var l2 := Label.new()
		l2.text = str(meta["desc"])
		l2.add_theme_font_size_override("font_size", 12)
		l2.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
		info.add_child(l2)

		var kind: String = str(meta["kind"])
		if (kind == "heal" or kind == "berry") and not GameState.party.is_empty():
			var id_cap: String = item_id
			var use_b := _make_btn("Heal Lead", Color(0.20, 0.42, 0.24))
			use_b.pressed.connect(func():
				var wk: Dictionary = GameState.party[0]
				if int(wk["hp"]) >= int(wk["max_hp"]):
					show_toast("%s is already at full HP!" % wk["name"])
					return
				if GameState.consume_item(id_cap, 1):
					wk["hp"] = mini(int(wk["max_hp"]), int(wk["hp"]) + int(meta.get("heal", 20)))
					GameState.save_game()
					GameState.state_changed.emit()
					show_toast("Healed %s with %s!" % [wk["name"], meta["name"]])
					open_pack_modal()
			)
			row.add_child(use_b)
		if kind == "berry" and not GameState.party.is_empty():
			var id_cap2: String = item_id
			var eq_b := _make_btn("Equip", Color(0.28, 0.34, 0.50))
			eq_b.pressed.connect(func():
				if GameState.consume_item(id_cap2, 1):
					var old_held: String = str(GameState.party[0].get("held_item", ""))
					if not old_held.is_empty():
						GameState.add_item(old_held, 1)
					GameState.party[0]["held_item"] = id_cap2
					GameState.save_game()
					GameState.state_changed.emit()
					show_toast("%s is now holding %s!" % [GameState.party[0]["name"], meta["name"]])
					open_pack_modal()
			)
			row.add_child(eq_b)

func open_skills_modal() -> void:
	_open_window("Wildbound Skills (RuneScape 1-99 Mastery)")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	_window_body.add_child(grid)

	var skill_order := ["harvesting", "fishing", "mining"]
	for sk_id in skill_order:
		var sk: Dictionary = GameState.skills[sk_id]
		var lvl: int = int(sk["level"])
		var xp: int = int(sk["xp"])
		var cur_base := GameState.xp_for_level(lvl)
		var next_xp := GameState.xp_for_level(mini(99, lvl + 1))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.18, 0.13), Color(0.84, 0.68, 0.34), 10, 2))
		grid.add_child(card)
		var v := VBoxContainer.new()
		card.add_child(v)

		var l1 := Label.new()
		l1.text = "%s   Lv. %d / 99" % [sk["name"], lvl]
		l1.add_theme_font_size_override("font_size", 17)
		l1.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
		v.add_child(l1)

		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = maxf(1.0, float(next_xp - cur_base))
		bar.value = float(xp - cur_base)
		bar.custom_minimum_size = Vector2(0, 16)
		_style_bar(bar, Color(0.90, 0.68, 0.18))
		v.add_child(bar)

		var l2 := Label.new()
		l2.text = "XP: %d  (Next Lv: %d XP)" % [xp, maxi(0, next_xp - xp)]
		l2.add_theme_font_size_override("font_size", 12)
		v.add_child(l2)

	# Show upcoming locked skills (7 remaining out of the 10-skill launch roadmap)
	var upcoming := ["Foraging", "Cooking", "Crafting", "Alchemy", "Taming", "Woodcutting", "Exploration"]
	for uname in upcoming:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.12, 0.10, 0.7), Color(0.38, 0.32, 0.24), 10, 1))
		grid.add_child(card)
		var l := Label.new()
		l.text = "%s   (Coming Soon)" % uname
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color(0.60, 0.56, 0.48))
		card.add_child(l)

func _resolve_shop_keeper_meta(shop_title: String) -> Dictionary:
	var low := shop_title.to_lower()
	if "bakery" in low or "talia" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-baker-talia.png", "sub": "Freshly baked hearth pastries & travel treats"}
	if "herb" in low or "bram" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png", "sub": "Hand-brewed Wildkin tonics & natural remedies"}
	if "grocer" in low or "claire" in low or "market" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-grocer-claire.png", "sub": "Sunmeadow fresh produce, supplies & fair trade"}
	if "outfitter" in low or "corin" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-merchant-corin.png", "sub": "Aether Prisms, fishing gear & Wayfarer essentials"}
	return {"portrait": "", "sub": "Quality goods & fair coin for every Wayfarer"}

func open_shop_modal(shop_title: String, stock_ids: Array, active_tab: String = "") -> void:
	if not active_tab.is_empty():
		_shop_active_tab = active_tab
	_open_window(shop_title)

	var keeper := _resolve_shop_keeper_meta(shop_title)

	# 1. Official Storybook Merchant Header Card (Merchant Portrait + Flavor Sub + Gilded Gold Purse + Buy/Sell Tabs!)
	var top_card := PanelContainer.new()
	top_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.19, 0.15, 0.11, 0.96), Color(0.76, 0.60, 0.30), 12, 2))
	_window_body.add_child(top_card)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	top_card.add_child(th)

	var p_path: String = str(keeper["portrait"])
	if not p_path.is_empty():
		var p_frame := PanelContainer.new()
		var p_sb := _make_panel_style(Color(0.12, 0.10, 0.08), Color(0.86, 0.68, 0.34), 10, 2)
		p_sb.content_margin_left = 4; p_sb.content_margin_right = 4; p_sb.content_margin_top = 4; p_sb.content_margin_bottom = 4
		p_sb.shadow_size = 0
		p_frame.add_theme_stylebox_override("panel", p_sb)
		th.add_child(p_frame)
		var pt := TextureRect.new()
		pt.custom_minimum_size = Vector2(54, 54)
		pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pt.texture = GameState.load_tex(p_path)
		p_frame.add_child(pt)

	var info_v := VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.alignment = BoxContainer.ALIGNMENT_CENTER
	info_v.add_theme_constant_override("separation", 4)
	th.add_child(info_v)

	var sub_l := Label.new()
	sub_l.text = str(keeper["sub"])
	sub_l.add_theme_font_size_override("font_size", 14)
	sub_l.add_theme_color_override("font_color", Color(0.90, 0.85, 0.74))
	info_v.add_child(sub_l)

	# Buy / Sell Tab Strip
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	info_v.add_child(tab_row)

	var is_buy := (_shop_active_tab != "sell")
	var buy_tab := _make_btn("Buy Supplies", Color(0.20, 0.46, 0.24) if is_buy else Color(0.22, 0.18, 0.14))
	buy_tab.custom_minimum_size = Vector2(132, 32)
	buy_tab.pressed.connect(func(): open_shop_modal(shop_title, stock_ids, "buy"))
	tab_row.add_child(buy_tab)

	var sell_tab := _make_btn("Sell Goods", Color(0.52, 0.36, 0.14) if not is_buy else Color(0.22, 0.18, 0.14))
	sell_tab.custom_minimum_size = Vector2(132, 32)
	sell_tab.pressed.connect(func(): open_shop_modal(shop_title, stock_ids, "sell"))
	tab_row.add_child(sell_tab)

	# Gilded Gold Purse Badge
	var purse := PanelContainer.new()
	var purse_sb := _make_panel_style(Color(0.24, 0.18, 0.08, 0.96), Color(0.98, 0.82, 0.34), 10, 2)
	purse_sb.content_margin_left = 14; purse_sb.content_margin_right = 14; purse_sb.content_margin_top = 8; purse_sb.content_margin_bottom = 8
	purse_sb.shadow_size = 0
	purse.add_theme_stylebox_override("panel", purse_sb)
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(purse)

	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	purse.add_child(pv)
	var pl_hdr := Label.new()
	pl_hdr.text = "YOUR GOLD"
	pl_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl_hdr.add_theme_font_size_override("font_size", 10)
	pl_hdr.add_theme_color_override("font_color", Color(0.86, 0.78, 0.56))
	pv.add_child(pl_hdr)
	var pl_val := Label.new()
	pl_val.text = "%d G" % GameState.gold
	pl_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl_val.add_theme_font_size_override("font_size", 20)
	pl_val.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
	pv.add_child(pl_val)

	# 2. Organized 2-Column Grid of Individual Framed Storybook Item Cards!
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_window_body.add_child(grid)

	if is_buy:
		for item_id in stock_ids:
			if not GameState.ITEMS_DB.has(item_id): continue
			var meta: Dictionary = GameState.ITEMS_DB[item_id]
			var price: int = int(meta["price"])
			var owned: int = int(GameState.inventory.get(item_id, 0))
			var can_afford := (GameState.gold >= price)

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var card_sb := _make_panel_style(Color(0.18, 0.14, 0.10, 0.96), Color(0.68, 0.54, 0.28), 11, 2)
			card_sb.content_margin_left = 12; card_sb.content_margin_right = 12; card_sb.content_margin_top = 10; card_sb.content_margin_bottom = 10
			card_sb.shadow_size = 3
			card.add_theme_stylebox_override("panel", card_sb)
			grid.add_child(card)

			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 8)
			card.add_child(cv)

			var top_row := HBoxContainer.new()
			top_row.add_theme_constant_override("separation", 10)
			cv.add_child(top_row)

			# Framed Inset Icon Slot
			var icon_box := PanelContainer.new()
			var ic_sb := _make_panel_style(Color(0.11, 0.09, 0.07), Color(0.56, 0.44, 0.24), 8, 1)
			ic_sb.content_margin_left = 6; ic_sb.content_margin_right = 6; ic_sb.content_margin_top = 6; ic_sb.content_margin_bottom = 6
			ic_sb.shadow_size = 0
			icon_box.add_theme_stylebox_override("panel", ic_sb)
			icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			top_row.add_child(icon_box)

			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(40, 40)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = GameState.get_item_icon(item_id)
			icon_box.add_child(ic)

			var txt_v := VBoxContainer.new()
			txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			txt_v.add_theme_constant_override("separation", 2)
			top_row.add_child(txt_v)

			var name_row := HBoxContainer.new()
			txt_v.add_child(name_row)

			var nl := Label.new()
			nl.text = str(meta["name"])
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.add_theme_font_size_override("font_size", 15)
			nl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
			name_row.add_child(nl)

			if owned > 0:
				var own_l := Label.new()
				own_l.text = "Owned: %d" % owned
				own_l.add_theme_font_size_override("font_size", 11)
				own_l.add_theme_color_override("font_color", Color(0.68, 0.86, 0.64))
				name_row.add_child(own_l)

			var dl := Label.new()
			dl.text = str(meta["desc"])
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD
			dl.add_theme_font_size_override("font_size", 12)
			dl.add_theme_color_override("font_color", Color(0.80, 0.76, 0.66))
			txt_v.add_child(dl)

			# Bottom Price & Buy Action Footer inside the Card!
			var foot := HBoxContainer.new()
			foot.add_theme_constant_override("separation", 8)
			cv.add_child(foot)

			var pr_l := Label.new()
			pr_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pr_l.text = "Price: %d G" % price
			pr_l.add_theme_font_size_override("font_size", 14)
			pr_l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36) if can_afford else Color(0.88, 0.42, 0.38))
			foot.add_child(pr_l)

			var id_c: String = item_id
			var m_name: String = str(meta["name"])
			var req_fish_lvl: int = int(meta.get("min_fishing_level", 0))
			var cur_fish_lvl: int = int(GameState.skills.get("fishing", {}).get("level", 1))
			var is_unique_owned: bool = bool(meta.get("unique_tool", false)) and owned > 0
			var level_locked: bool = req_fish_lvl > 0 and cur_fish_lvl < req_fish_lvl
			var can_buy: bool = can_afford and not is_unique_owned and not level_locked
			var btn_txt := "Buy"
			var btn_col := Color(0.20, 0.48, 0.25)
			if is_unique_owned:
				btn_txt = "Owned"
				btn_col = Color(0.24, 0.36, 0.26)
			elif level_locked:
				btn_txt = "Fish Lv.%d" % req_fish_lvl
				btn_col = Color(0.32, 0.22, 0.20)
			elif not can_afford:
				btn_txt = "Need %dG" % price
				btn_col = Color(0.28, 0.22, 0.18)
			var btn := _make_btn(btn_txt, btn_col)
			btn.custom_minimum_size = Vector2(104, 32)
			btn.disabled = not can_buy
			btn.pressed.connect(func():
				if is_unique_owned:
					show_toast("You already own the %s!" % m_name)
					return
				if level_locked:
					show_toast("Requires Fishing Level %d to wield %s!" % [req_fish_lvl, m_name])
					return
				if GameState.gold < price:
					show_toast("Not enough Gold!")
					return
				GameState.gold -= price
				GameState.add_item(id_c, 1)
				GameState.save_game()
				_play_xp_chime(true)
				show_toast("Purchased %s for %d G!" % [m_name, price])
				open_shop_modal(shop_title, stock_ids, "buy")
			)
			foot.add_child(btn)
	else:
		var any_sell := false
		for item_id in GameState.inventory.keys():
			var qty: int = int(GameState.inventory[item_id])
			if qty <= 0 or not GameState.ITEMS_DB.has(item_id): continue
			var meta: Dictionary = GameState.ITEMS_DB[item_id]
			var sv: int = int(meta.get("sell", 0))
			if sv <= 0: continue
			any_sell = true

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var card_sb := _make_panel_style(Color(0.18, 0.14, 0.10, 0.96), Color(0.72, 0.56, 0.26), 11, 2)
			card_sb.content_margin_left = 12; card_sb.content_margin_right = 12; card_sb.content_margin_top = 10; card_sb.content_margin_bottom = 10
			card_sb.shadow_size = 3
			card.add_theme_stylebox_override("panel", card_sb)
			grid.add_child(card)

			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 8)
			card.add_child(cv)

			var top_row := HBoxContainer.new()
			top_row.add_theme_constant_override("separation", 10)
			cv.add_child(top_row)

			var icon_box := PanelContainer.new()
			var ic_sb := _make_panel_style(Color(0.11, 0.09, 0.07), Color(0.56, 0.44, 0.24), 8, 1)
			ic_sb.content_margin_left = 6; ic_sb.content_margin_right = 6; ic_sb.content_margin_top = 6; ic_sb.content_margin_bottom = 6
			ic_sb.shadow_size = 0
			icon_box.add_theme_stylebox_override("panel", ic_sb)
			top_row.add_child(icon_box)

			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(40, 40)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = GameState.get_item_icon(item_id)
			icon_box.add_child(ic)

			var txt_v := VBoxContainer.new()
			txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_row.add_child(txt_v)

			var nl := Label.new()
			nl.text = "%s  x%d" % [meta["name"], qty]
			nl.add_theme_font_size_override("font_size", 15)
			nl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
			txt_v.add_child(nl)

			var vl := Label.new()
			vl.text = "Sells for %d G each  (Total: %d G)" % [sv, sv * qty]
			vl.add_theme_font_size_override("font_size", 12)
			vl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
			txt_v.add_child(vl)

			var foot := HBoxContainer.new()
			foot.alignment = BoxContainer.ALIGNMENT_END
			foot.add_theme_constant_override("separation", 8)
			cv.add_child(foot)

			var id_s: String = item_id
			var m_name: String = str(meta["name"])
			var s1 := _make_btn("Sell 1 (+%dG)" % sv, Color(0.46, 0.34, 0.14))
			s1.custom_minimum_size = Vector2(108, 30)
			s1.pressed.connect(func():
				if GameState.consume_item(id_s, 1):
					GameState.gold += sv
					GameState.save_game()
					GameState.state_changed.emit()
					_play_xp_chime(true)
					open_shop_modal(shop_title, stock_ids, "sell")
			)
			foot.add_child(s1)

			if qty > 1:
				var sa := _make_btn("Sell All (+%dG)" % (sv * qty), Color(0.56, 0.36, 0.12))
				sa.custom_minimum_size = Vector2(124, 30)
				sa.pressed.connect(func():
					if GameState.consume_item(id_s, qty):
						GameState.gold += sv * qty
						GameState.save_game()
						GameState.state_changed.emit()
						_play_xp_chime(true)
						show_toast("Sold %d %s for %d G!" % [qty, m_name, sv * qty])
						open_shop_modal(shop_title, stock_ids, "sell")
				)
				foot.add_child(sa)

		if not any_sell:
			var empty_card := PanelContainer.new()
			empty_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.17, 0.13, 0.09, 0.90), Color(0.52, 0.42, 0.24), 10, 1))
			_window_body.add_child(empty_card)
			var none_l := Label.new()
			none_l.text = "No goods to sell right now — shake fruit trees or fish in Sunmeadow River to earn Gold!"
			none_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			none_l.autowrap_mode = TextServer.AUTOWRAP_WORD
			none_l.add_theme_color_override("font_color", Color(0.80, 0.76, 0.66))
			empty_card.add_child(none_l)

# ==============================================================================
# OSRS SKILL LEVEL-UP CELEBRATION BANNER (Stays until clicked!)
# ==============================================================================
func _build_levelup_banner() -> void:
	_levelup_panel = PanelContainer.new()
	_levelup_panel.set_anchors_preset(Control.PRESET_CENTER)
	_levelup_panel.offset_left = -260
	_levelup_panel.offset_right = 260
	_levelup_panel.offset_top = -130
	_levelup_panel.offset_bottom = 130
	_levelup_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.96, 0.90, 0.72, 0.99), Color(0.88, 0.64, 0.16), 16, 4))
	_levelup_panel.visible = false
	add_child(_levelup_panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	_levelup_panel.add_child(v)

	var hdr_row := HBoxContainer.new()
	hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_row.add_theme_constant_override("separation", 12)
	v.add_child(hdr_row)

	_levelup_icon = TextureRect.new()
	_levelup_icon.custom_minimum_size = Vector2(40, 40)
	_levelup_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_levelup_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hdr_row.add_child(_levelup_icon)

	_levelup_title = Label.new()
	_levelup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levelup_title.add_theme_font_size_override("font_size", 26)
	_levelup_title.add_theme_color_override("font_color", Color(0.55, 0.28, 0.04))
	hdr_row.add_child(_levelup_title)

	_levelup_desc = Label.new()
	_levelup_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levelup_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	_levelup_desc.add_theme_font_size_override("font_size", 17)
	_levelup_desc.add_theme_color_override("font_color", Color(0.20, 0.14, 0.08))
	v.add_child(_levelup_desc)

	var ok := _make_btn("Celebrate & Continue!", Color(0.24, 0.48, 0.22))
	ok.pressed.connect(func():
		_levelup_panel.visible = false
		if not _battle_active and not _dialogue_box.visible and not _window_panel.visible:
			_set_modal_open(false)
	)
	v.add_child(ok)

func _on_skill_leveled_up(skill_id: String, new_level: int) -> void:
	var sk_name: String = str(GameState.skills[skill_id]["name"])
	_play_levelup_fanfare()
	# Public 3D world celebration aura around the hero (visible to everyone in the world!)
	if _local_player != null and is_instance_valid(_local_player) and _local_player.has_method("play_world_levelup_celebration"):
		_local_player.play_world_levelup_celebration(skill_id, new_level)
	if _levelup_icon != null:
		_levelup_icon.texture = _get_skill_icon(skill_id)
	_levelup_title.text = "%s LEVEL %d!" % [sk_name.to_upper(), new_level]
	_levelup_desc.text = "Congratulations! Your %s skill has reached Level %d!" % [sk_name, new_level]
	# Brief 0.45s beat so the player watches the magical golden sparkle swirl burst around their hero first!
	var tw := create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func():
		_levelup_panel.visible = true
		_set_modal_open(true)
	)

# ==============================================================================
# AUTHENTIC ROD + BAIT + HOLD-TO-REEL FISHING MINIGAME (Matches Wildbound Spec!)
# ==============================================================================
func _build_fishing_overlay() -> void:
	_fish_panel = PanelContainer.new()
	_fish_panel.set_anchors_preset(Control.PRESET_CENTER)
	_fish_panel.offset_left = -295
	_fish_panel.offset_right = 295
	_fish_panel.offset_top = -175
	_fish_panel.offset_bottom = 175
	_fish_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.14, 0.22, 0.97), Color(0.42, 0.80, 0.98), 16, 3))
	_fish_panel.visible = false
	add_child(_fish_panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	_fish_panel.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var hdr_l := VBoxContainer.new()
	hdr_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hdr_l)

	_fish_title_lbl = Label.new()
	_fish_title_lbl.text = "SUNMEADOW RIVER • FISHING LV. 1"
	_fish_title_lbl.add_theme_font_size_override("font_size", 17)
	_fish_title_lbl.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	hdr_l.add_child(_fish_title_lbl)

	_fish_rod_lbl = Label.new()
	_fish_rod_lbl.text = "Reed Fishing Rod (Tier 1)"
	_fish_rod_lbl.add_theme_font_size_override("font_size", 13)
	_fish_rod_lbl.add_theme_color_override("font_color", Color(0.44, 0.84, 1.0))
	hdr_l.add_child(_fish_rod_lbl)

	var close_x := _make_btn("Release", Color(0.36, 0.18, 0.18))
	close_x.custom_minimum_size = Vector2(82, 32)
	close_x.pressed.connect(func():
		_fish_holding = false
		close_all_modals()
	)
	hdr.add_child(close_x)

	# Bait Selector Row + Exact Fish vs Wildkin Odds Readout
	var bait_hdr := HBoxContainer.new()
	v.add_child(bait_hdr)
	var b_lbl := Label.new()
	b_lbl.text = "ACTIVE BAIT"
	b_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_lbl.add_theme_font_size_override("font_size", 11)
	b_lbl.add_theme_color_override("font_color", Color(0.68, 0.78, 0.88))
	bait_hdr.add_child(b_lbl)

	_fish_bait_tag_lbl = Label.new()
	_fish_bait_tag_lbl.text = "60% Fish • 40% Wildkin"
	_fish_bait_tag_lbl.add_theme_font_size_override("font_size", 11)
	_fish_bait_tag_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	bait_hdr.add_child(_fish_bait_tag_lbl)

	_fish_bait_row = HBoxContainer.new()
	_fish_bait_row.add_theme_constant_override("separation", 6)
	v.add_child(_fish_bait_row)

	_fish_status = Label.new()
	_fish_status.text = "Line cast... waiting for a bite!"
	_fish_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fish_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	_fish_status.add_theme_font_size_override("font_size", 14)
	_fish_status.add_theme_color_override("font_color", Color(0.96, 0.92, 0.76))
	v.add_child(_fish_status)

	_fish_bar = Control.new()
	_fish_bar.custom_minimum_size = Vector2(530, 42)
	v.add_child(_fish_bar)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.11, 0.19)
	_fish_bar.add_child(bg)

	_fish_zone = ColorRect.new()
	_fish_zone.color = Color(0.22, 0.78, 0.44, 0.72)
	_fish_bar.add_child(_fish_zone)

	_fish_marker = ColorRect.new()
	_fish_marker.color = Color(1.0, 0.34, 0.28)
	_fish_bar.add_child(_fish_marker)

	_fish_progress_bar = ProgressBar.new()
	_fish_progress_bar.custom_minimum_size = Vector2(0, 14)
	_fish_progress_bar.min_value = 0.0
	_fish_progress_bar.max_value = 100.0
	_fish_progress_bar.value = 24.0
	_fish_progress_bar.show_percentage = false
	_style_bar(_fish_progress_bar, Color(0.28, 0.82, 0.56))
	v.add_child(_fish_progress_bar)

	_fish_reel_btn = _make_btn("HOLD TO REEL IN (OR HOLD SPACE)", Color(0.16, 0.50, 0.76), Color(0.68, 0.92, 1.0))
	_fish_reel_btn.custom_minimum_size = Vector2(0, 44)
	_fish_reel_btn.button_down.connect(func(): _fish_holding = true)
	_fish_reel_btn.button_up.connect(func(): _fish_holding = false)
	v.add_child(_fish_reel_btn)

func _refresh_fishing_bait_buttons() -> void:
	for c in _fish_bait_row.get_children():
		c.queue_free()
	var active_id: String = GameState.active_bait_id
	if active_id != "none" and int(GameState.inventory.get(active_id, 0)) <= 0:
		active_id = "none"
		GameState.active_bait_id = "none"

	var b_def: Dictionary = GameState.FISHING_BAIT_DEFS.get(active_id, GameState.FISHING_BAIT_DEFS["none"])
	_fish_bait_tag_lbl.text = str(b_def["tagline"])
	_fish_bait_tag_lbl.add_theme_color_override("font_color", b_def["accent"])

	for b_id in ["none", "river_worm", "honey_grub", "shimmer_lure", "aether_bait"]:
		var def: Dictionary = GameState.FISHING_BAIT_DEFS[b_id]
		var qty: int = 99 if b_id == "none" else int(GameState.inventory.get(b_id, 0))
		var is_sel: bool = (active_id == b_id)
		var short_lbl: String = "Bare Hook" if b_id == "none" else "%s (%d)" % [str(def["name"]).split(" ")[0], qty]
		var btn := _make_btn(short_lbl, Color(0.18, 0.44, 0.64) if is_sel else Color(0.13, 0.18, 0.25), Color(0.64, 0.92, 1.0) if is_sel else Color(0.36, 0.44, 0.54))
		btn.add_theme_font_size_override("font_size", 11)
		btn.custom_minimum_size = Vector2(0, 28)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = (b_id != "none" and qty <= 0)
		var captured_id: String = b_id
		btn.pressed.connect(func():
			GameState.active_bait_id = captured_id
			_refresh_fishing_bait_buttons()
		)
		_fish_bait_row.add_child(btn)

func start_fishing_minigame() -> void:
	if not GameState.has_any_fishing_rod():
		show_toast("You need a Fishing Rod first! Speak with Angler Barnaby at the West Riverbank.")
		return
	close_all_modals()
	_fish_rod_data = GameState.get_best_fishing_rod()
	var lvl: int = int(GameState.skills["fishing"]["level"])
	var tier: int = int(_fish_rod_data.get("tier", 1))
	var z_bonus: float = float(_fish_rod_data.get("zone_bonus", 0.0))
	var spd_mult: float = float(_fish_rod_data.get("reel_speed", 1.0))
	var rar_b: float = float(_fish_rod_data.get("rarity_boost", 0.0))

	_fish_title_lbl.text = "SUNMEADOW RIVER • FISHING LV. %d" % lvl
	if tier > 1:
		_fish_rod_lbl.text = "%s (Tier %d • +%d%% Zone • %.2fx Reel • +%d%% Rare)" % [str(_fish_rod_data["name"]), tier, int(round(z_bonus * 100.0)), spd_mult, int(round(rar_b * 100.0))]
	else:
		_fish_rod_lbl.text = "%s (Tier 1 • Base Catch Zone)" % str(_fish_rod_data["name"])
	_fish_rod_lbl.add_theme_color_override("font_color", _fish_rod_data.get("accent", Color(0.44, 0.84, 1.0)))
	_refresh_fishing_bait_buttons()

	_fish_active = true
	_fish_phase = "waiting"
	_fish_wait_timer = randf_range(0.85, 1.40)
	_fish_holding = false
	_fish_pos = 50.0
	_fish_vel = 0.0
	_fish_zone_width = minf(54.0, round(34.0 * (1.0 + z_bonus)))
	_fish_zone_center = 50.0
	_fish_zone_target = randf_range(34.0, 66.0)
	_fish_progress = 24.0
	_fish_progress_bar.value = 24.0
	_fish_status.text = "Line cast... waiting for a bite!"
	_fish_reel_btn.text = "WAITING FOR A BITE..."
	_fish_reel_btn.disabled = true
	_fish_panel.visible = true
	_set_modal_open(true)

func _resolve_fishing_catch() -> void:
	_fish_active = false
	_fish_holding = false
	var lvl: int = int(GameState.skills["fishing"]["level"])
	var bait_id: String = GameState.active_bait_id
	if bait_id != "none" and int(GameState.inventory.get(bait_id, 0)) <= 0:
		bait_id = "none"
	if bait_id != "none":
		GameState.consume_item(bait_id, 1)
	var bait: Dictionary = GameState.FISHING_BAIT_DEFS.get(bait_id, GameState.FISHING_BAIT_DEFS["none"])
	var total_rarity: float = float(_fish_rod_data.get("rarity_boost", 0.0)) + float(bait.get("rarity_boost", 0.0))

	close_all_modals()
	GameState.flags["caught_first_fish"] = true

	var can_hook_wildkin := GameState.starter_chosen
	var catch_real_fish := (not can_hook_wildkin) or (randf() < float(bait["fish_chance"]))

	if catch_real_fish:
		var catch_res := GameState.roll_caught_fish("sunmeadow_village", lvl, total_rarity)
		var sp_id: String = str(catch_res["species_id"])
		var wt_lb: float = float(catch_res["weight_lb"])
		var len_in: float = float(catch_res["length_in"])
		var is_trophy: bool = bool(catch_res["is_trophy"])
		var sell_g: int = int(catch_res["sell_gold"])
		var xp_gain: int = 22 + mini(24, lvl * 2) + (18 if is_trophy else 0)
		GameState.add_item(sp_id, 1)
		GameState.add_skill_xp("fishing", xp_gain, sp_id)
		var wt_str := ("%.2f lb" % wt_lb) if wt_lb < 1.0 else ("%.1f lb" % wt_lb)
		var trophy_tag := " ★ TROPHY!" if is_trophy else ""
		show_toast("Reeled in a %s (%.1f\") %s%s (~%dG • +%d XP)" % [wt_str, len_in, str(catch_res["name"]), trophy_tag, sell_g, xp_gain])
	else:
		var xp_gain: int = 28 + mini(24, lvl * 3)
		var bonus_gold := 0
		if randf() < minf(0.26, 0.08 + float(lvl) * 0.025):
			bonus_gold = 35 + lvl * 18
			GameState.gold += bonus_gold
		GameState.add_skill_xp("fishing", xp_gain)
		var aqua := ["puddletad", "dewsnail", "nibblefin"]
		var sp_id: String = aqua[randi() % aqua.size()]
		var extra_g := (" (+%dG sunken pouch!)" % bonus_gold) if bonus_gold > 0 else ""
		show_toast("Hooked a wild %s%s!" % [GameState.SPECIES_DB[sp_id]["name"], extra_g])
		start_wild_battle(sp_id, randi_range(3, maxi(4, lvl + 2)))

# ==============================================================================
# TURN-BASED WILDKIN BATTLE OVERLAY
# ==============================================================================
func _build_battle_overlay() -> void:
	_battle_panel = PanelContainer.new()
	_battle_panel.set_anchors_preset(Control.PRESET_CENTER)
	_battle_panel.offset_left = -410
	_battle_panel.offset_right = 410
	_battle_panel.offset_top = -260
	_battle_panel.offset_bottom = 260
	_battle_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.14, 0.11, 0.98), Color(0.88, 0.72, 0.36), 16, 3))
	_battle_panel.visible = false
	add_child(_battle_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	_battle_panel.add_child(v)

	var title := Label.new()
	title.text = "WILD WILDKIN ENCOUNTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	v.add_child(title)

	var arena := HBoxContainer.new()
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.add_theme_constant_override("separation", 24)
	v.add_child(arena)

	# Player side
	var p_col := VBoxContainer.new()
	p_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_col.alignment = BoxContainer.ALIGNMENT_CENTER
	arena.add_child(p_col)
	_battle_player_name = Label.new()
	_battle_player_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_player_name.add_theme_font_size_override("font_size", 16)
	p_col.add_child(_battle_player_name)
	_battle_player_hp = ProgressBar.new()
	_battle_player_hp.custom_minimum_size = Vector2(240, 20)
	_style_bar(_battle_player_hp, Color(0.24, 0.78, 0.34))
	p_col.add_child(_battle_player_hp)
	_battle_player_sprite = TextureRect.new()
	_battle_player_sprite.custom_minimum_size = Vector2(150, 150)
	_battle_player_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_player_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_col.add_child(_battle_player_sprite)

	# Enemy side
	var e_col := VBoxContainer.new()
	e_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e_col.alignment = BoxContainer.ALIGNMENT_CENTER
	arena.add_child(e_col)
	_battle_enemy_name = Label.new()
	_battle_enemy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_enemy_name.add_theme_font_size_override("font_size", 16)
	e_col.add_child(_battle_enemy_name)
	_battle_enemy_hp = ProgressBar.new()
	_battle_enemy_hp.custom_minimum_size = Vector2(240, 20)
	_style_bar(_battle_enemy_hp, Color(0.84, 0.30, 0.24))
	e_col.add_child(_battle_enemy_hp)
	_battle_enemy_sprite = TextureRect.new()
	_battle_enemy_sprite.custom_minimum_size = Vector2(150, 150)
	_battle_enemy_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_enemy_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	e_col.add_child(_battle_enemy_sprite)

	_battle_log = Label.new()
	_battle_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_log.autowrap_mode = TextServer.AUTOWRAP_WORD
	_battle_log.add_theme_font_size_override("font_size", 15)
	_battle_log.add_theme_color_override("font_color", Color(0.98, 0.94, 0.80))
	v.add_child(_battle_log)

	_battle_moves_box = HBoxContainer.new()
	_battle_moves_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_battle_moves_box.add_theme_constant_override("separation", 10)
	v.add_child(_battle_moves_box)

	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_CENTER
	util_row.add_theme_constant_override("separation", 12)
	v.add_child(util_row)

	var catch_b := _make_btn("Throw Aether Prism", Color(0.20, 0.36, 0.56))
	catch_b.pressed.connect(_battle_throw_prism)
	util_row.add_child(catch_b)

	var heal_b := _make_btn("Use Herb Tonic", Color(0.20, 0.44, 0.24))
	heal_b.pressed.connect(_battle_use_tonic)
	util_row.add_child(heal_b)

	var run_b := _make_btn("Run Away", Color(0.42, 0.20, 0.18))
	run_b.pressed.connect(func():
		close_all_modals()
		show_toast("Safely retreated from battle.")
	)
	util_row.add_child(run_b)

func start_wild_battle(species_id: String, level: int = 3) -> void:
	if GameState.party.is_empty():
		show_toast("Bond with a starter Wildkin in the NW Guildhall first!")
		return
	if int(GameState.party[0]["hp"]) <= 0:
		GameState.heal_party_full()
	close_all_modals()
	_battle_enemy = GameState.create_wildkin(species_id, level)
	_battle_active = true
	_battle_panel.visible = true
	_set_modal_open(true)
	_battle_log.text = "A wild Lv.%d %s appeared!" % [level, _battle_enemy["name"]]
	_refresh_battle_ui()

func _refresh_battle_ui() -> void:
	var pwk: Dictionary = GameState.party[0]
	_battle_player_name.text = "%s  Lv.%d (%s)" % [pwk["name"], int(pwk["level"]), pwk["type"]]
	_battle_player_hp.max_value = float(pwk["max_hp"])
	_battle_player_hp.value = float(pwk["hp"])
	_battle_player_sprite.texture = GameState.load_tex(str(GameState.SPECIES_DB[pwk["species_id"]]["sprite"]))

	_battle_enemy_name.text = "Wild %s  Lv.%d (%s)" % [_battle_enemy["name"], int(_battle_enemy["level"]), _battle_enemy["type"]]
	_battle_enemy_hp.max_value = float(_battle_enemy["max_hp"])
	_battle_enemy_hp.value = float(_battle_enemy["hp"])
	_battle_enemy_sprite.texture = GameState.load_tex(str(GameState.SPECIES_DB[_battle_enemy["species_id"]]["sprite"]))

	for c in _battle_moves_box.get_children():
		c.queue_free()
	var moves: Array = GameState.SPECIES_DB[pwk["species_id"]]["moves"]
	for mv in moves:
		var m_dict: Dictionary = mv
		var b := _make_btn("%s (%s)" % [m_dict["name"], m_dict["type"]], Color(0.32, 0.24, 0.16))
		b.pressed.connect(func(): _battle_player_attack(m_dict))
		_battle_moves_box.add_child(b)

func _battle_player_attack(mv: Dictionary) -> void:
	if not _battle_active: return
	var pwk: Dictionary = GameState.party[0]
	var mult := GameState.type_multiplier(str(mv["type"]), str(_battle_enemy["type"]))
	var dmg := maxi(3, int(round((float(mv["power"]) + float(pwk["atk"]) - float(_battle_enemy["def"]) * 0.45) * mult)))
	_battle_enemy["hp"] = maxi(0, int(_battle_enemy["hp"]) - dmg)
	var eff := " Super effective!" if mult > 1.1 else (" Not very effective..." if mult < 0.9 else "")
	_battle_log.text = "%s used %s for %d damage!%s" % [pwk["name"], mv["name"], dmg, eff]
	if int(_battle_enemy["hp"]) <= 0:
		var xp_gain := 24 + int(_battle_enemy["level"]) * 10
		var gold_gain := 12 + int(_battle_enemy["level"]) * 4
		GameState.gold += gold_gain
		var lvled := GameState.gain_wildkin_xp(pwk, xp_gain)
		GameState.save_game()
		close_all_modals()
		var extra := " %s grew to Lv.%d!" % [pwk["name"], int(pwk["level"])] if lvled else ""
		show_toast("Victory! +%d XP, +%d Gold!%s" % [xp_gain, gold_gain, extra])
		return
	_battle_enemy_turn()

func _battle_throw_prism() -> void:
	if not _battle_active: return
	if not GameState.consume_item("aether_prism", 1):
		_battle_log.text = "No Aether Prisms left! Buy more at the Outfitter Shop."
		return
	var hp_ratio := float(_battle_enemy["hp"]) / maxf(1.0, float(_battle_enemy["max_hp"]))
	var chance := clampf(0.32 + (1.0 - hp_ratio) * 0.62, 0.25, 0.94)
	if randf() <= chance:
		if GameState.party.size() < 6:
			GameState.party.append(_battle_enemy.duplicate(true))
		GameState.save_game()
		GameState.state_changed.emit()
		close_all_modals()
		show_toast("Bound wild %s in an Aether Prism! Added to your Party!" % _battle_enemy["name"])
		return
	_battle_log.text = "Wild %s broke free of the Aether Prism!" % _battle_enemy["name"]
	_battle_enemy_turn()

func _battle_use_tonic() -> void:
	if not _battle_active: return
	if not GameState.consume_item("herb_tonic", 1):
		_battle_log.text = "No Herb Tonics left!"
		return
	var pwk: Dictionary = GameState.party[0]
	pwk["hp"] = mini(int(pwk["max_hp"]), int(pwk["hp"]) + 35)
	_battle_log.text = "Used Herb Tonic! %s recovered HP." % pwk["name"]
	_battle_enemy_turn()

func _battle_enemy_turn() -> void:
	var pwk: Dictionary = GameState.party[0]
	var emoves: Array = GameState.SPECIES_DB[_battle_enemy["species_id"]]["moves"]
	var emv: Dictionary = emoves[randi() % emoves.size()]
	var mult := GameState.type_multiplier(str(emv["type"]), str(pwk["type"]))
	var dmg := maxi(2, int(round((float(emv["power"]) + float(_battle_enemy["atk"]) - float(pwk["def"]) * 0.5) * mult * 0.85)))
	pwk["hp"] = maxi(0, int(pwk["hp"]) - dmg)
	_battle_log.text += "\nWild %s used %s for %d damage!" % [_battle_enemy["name"], emv["name"], dmg]

	# Auto-eat held berry if HP drops below 50%!
	var held: String = str(pwk.get("held_item", ""))
	if int(pwk["hp"]) > 0 and float(pwk["hp"]) <= float(pwk["max_hp"]) * 0.5 and not held.is_empty() and GameState.ITEMS_DB.has(held):
		var heal_amt := int(GameState.ITEMS_DB[held].get("heal", 18))
		pwk["hp"] = mini(int(pwk["max_hp"]), int(pwk["hp"]) + heal_amt)
		pwk["held_item"] = ""
		_battle_log.text += " %s ate its %s (+%d HP)!" % [pwk["name"], GameState.ITEMS_DB[held]["name"], heal_amt]

	if int(pwk["hp"]) <= 0:
		GameState.heal_party_full()
		close_all_modals()
		show_toast("%s fainted! Returned safely to Sanctuary Lodge and restored to full health." % pwk["name"])
		return
	_refresh_battle_ui()

# ==============================================================================
# OPTIONAL MOBILE TOUCH CONTROLS (OFF BY DEFAULT!)
# ==============================================================================
func _build_touch_controls() -> void:
	_touch_root = Control.new()
	_touch_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_root.visible = GameState.show_touch_pad
	add_child(_touch_root)

	var pad_dirs := [
		["▲", Vector2(72, -168), Vector2(0, -1)],
		["▼", Vector2(72, -68), Vector2(0, 1)],
		["◀", Vector2(20, -118), Vector2(-1, 0)],
		["▶", Vector2(124, -118), Vector2(1, 0)],
	]
	for pd in pad_dirs:
		var b := _make_btn(str(pd[0]), Color(0.14, 0.11, 0.08, 0.78))
		b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		var off: Vector2 = pd[1]
		b.offset_left = off.x; b.offset_top = off.y
		b.offset_right = off.x + 50; b.offset_bottom = off.y + 46
		var dv: Vector2 = pd[2]
		b.button_down.connect(func():
			_touch_vec = dv
			mobile_vector_changed.emit(_touch_vec)
		)
		b.button_up.connect(func():
			_touch_vec = Vector2.ZERO
			mobile_vector_changed.emit(_touch_vec)
		)
		_touch_root.add_child(b)

	var act := _make_btn("ACT", Color(0.22, 0.44, 0.24, 0.85))
	act.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act.offset_left = -108; act.offset_top = -120
	act.offset_right = -24; act.offset_bottom = -46
	act.pressed.connect(func(): mobile_interact_pressed.emit())
	_touch_root.add_child(act)

func _toggle_touch_pad() -> void:
	GameState.show_touch_pad = not GameState.show_touch_pad
	_touch_root.visible = GameState.show_touch_pad

# ==============================================================================
# FRAME UPDATE (TOAST TIMER + FISHING BOBBER MOTION)
# ==============================================================================
func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.35 and _toast_panel.visible:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.35, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _xp_combo_timer > 0.0:
		_xp_combo_timer -= delta
		if _xp_combo_timer <= 0.0:
			_xp_combo_steps = 0
			_xp_stagger_count = 0

	if _xp_tracker_timer > 0.0 and _xp_tracker_panel != null:
		_xp_tracker_timer -= delta
		if _xp_tracker_timer <= 0.50:
			_xp_tracker_panel.modulate.a = clampf(_xp_tracker_timer / 0.50, 0.0, 1.0)
		if _xp_tracker_timer <= 0.0:
			_xp_tracker_panel.visible = false

	if _fish_active:
		if _fish_phase == "waiting":
			_fish_wait_timer -= delta
			if _fish_wait_timer <= 0.0:
				_fish_phase = "reeling"
				_play_xp_chime(true)
				_fish_reel_btn.disabled = false
				_fish_reel_btn.text = "HOLD TO REEL IN (OR HOLD SPACE)"
				_fish_status.text = "BITE! Keep the bobber inside the green zone!"
		elif _fish_phase == "reeling":
			var dt := minf(0.05, delta)
			var is_hold := _fish_holding or Input.is_action_pressed("interact") or Input.is_key_pressed(KEY_SPACE)
			var accel := 155.0 if is_hold else -135.0
			_fish_vel = clampf(_fish_vel + accel * dt, -52.0, 52.0) * 0.92
			_fish_pos = clampf(_fish_pos + _fish_vel * dt, 4.0, 96.0)
			if _fish_pos <= 4.0 or _fish_pos >= 96.0:
				_fish_vel *= 0.3

			var half_w := _fish_zone_width * 0.5
			var min_c := half_w + 4.0
			var max_c := 96.0 - half_w
			var diff := _fish_zone_target - _fish_zone_center
			var lvl: int = int(GameState.skills["fishing"]["level"])
			if absf(diff) < 2.2:
				_fish_zone_target = randf_range(min_c, maxf(min_c + 2.0, max_c))
			else:
				var drift := 16.0 + minf(8.0, float(lvl) * 0.9)
				_fish_zone_center += signf(diff) * minf(absf(diff), drift * dt)

			var inside := absf(_fish_pos - _fish_zone_center) <= half_w
			var spd_mult: float = float(_fish_rod_data.get("reel_speed", 1.0))
			if inside:
				_fish_progress = minf(100.0, _fish_progress + 33.0 * spd_mult * dt)
				_fish_status.text = "Smooth reeling — keep the bobber in the green! (%d%%)" % int(round(_fish_progress))
				_fish_zone.color = Color(0.24, 0.86, 0.48, 0.82)
			else:
				_fish_progress = maxf(8.0, _fish_progress - 8.5 * dt)
				_fish_status.text = "Hold SPACE / REEL to pull right • Release to drift left (%d%%)" % int(round(_fish_progress))
				_fish_zone.color = Color(0.20, 0.62, 0.36, 0.55)
			_fish_progress_bar.value = _fish_progress
			if _fish_progress >= 100.0:
				_fish_phase = "caught"
				_play_xp_chime(true)
				_resolve_fishing_catch()
				return

		var bw := _fish_bar.size.x
		var bh := _fish_bar.size.y
		var z_left := clampf((_fish_zone_center - _fish_zone_width * 0.5) / 100.0, 0.0, 1.0)
		var z_w := clampf(_fish_zone_width / 100.0, 0.1, 0.8)
		_fish_zone.position = Vector2(z_left * bw, 3.0)
		_fish_zone.size = Vector2(z_w * bw, bh - 6.0)
		_fish_marker.position = Vector2((_fish_pos / 100.0) * bw - 7.0, 4.0)
		_fish_marker.size = Vector2(14.0, bh - 8.0)

func _unhandled_input(event: InputEvent) -> void:
	if _fish_active and event.is_action_pressed("cancel"):
		_fish_holding = false
		close_all_modals()
		get_viewport().set_input_as_handled()
	elif _any_modal_open and not _battle_active and event.is_action_pressed("cancel"):
		close_all_modals()
		get_viewport().set_input_as_handled()
