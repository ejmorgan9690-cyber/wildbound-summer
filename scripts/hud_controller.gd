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

var _location_name: String = "Sunmeadow Village"
var _top_loc_label: Label
var _top_quest_label: Label
var _top_gold_label: Label
var _top_name_label: Label
var _top_sky_btn: Button
var _top_portrait: TextureRect
var _top_portrait_mat: ShaderMaterial

var _prompt_panel: PanelContainer
var _prompt_label: Label

var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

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

var _levelup_panel: PanelContainer
var _levelup_title: Label
var _levelup_desc: Label

# Fishing Minigame
var _fish_panel: PanelContainer
var _fish_bar: Control
var _fish_marker: ColorRect
var _fish_zone: ColorRect
var _fish_status: Label
var _fish_active: bool = false
var _fish_pos: float = 0.0
var _fish_dir: float = 1.0
var _fish_zone_start: float = 0.36
var _fish_zone_end: float = 0.64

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
	_build_top_bar()
	_build_prompt_and_toast()
	_build_modal_backdrop()
	_build_dialogue_box()
	_build_generic_window()
	_build_levelup_banner()
	_build_fishing_overlay()
	_build_battle_overlay()
	_build_touch_controls()

	GameState.state_changed.connect(_refresh_top_bar)
	GameState.skill_leveled_up.connect(_on_skill_leveled_up)
	GameState.toast_requested.connect(show_toast)
	_refresh_top_bar()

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
# TOP STORYBOOK RPG HUD BAR (Clean Gilded Parchment-Wood Tabs — Zero Z-/Z+ Clutter!)
# ==============================================================================
func _build_top_bar() -> void:
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 12
	bar.offset_right = -12
	bar.offset_top = 8
	bar.offset_bottom = 72
	var bar_style := _make_panel_style(Color(0.11, 0.08, 0.06, 0.93), Color(0.86, 0.68, 0.32), 14, 2)
	bar_style.content_margin_left = 12; bar_style.content_margin_right = 12
	bar_style.content_margin_top = 7; bar_style.content_margin_bottom = 7
	bar.add_theme_stylebox_override("panel", bar_style)
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	bar.add_child(hbox)

	# Gilded Portrait Medallion Frame
	var pframe := PanelContainer.new()
	var pstyle := _make_panel_style(Color(0.22, 0.16, 0.10, 0.96), Color(0.92, 0.76, 0.36), 10, 2)
	pstyle.content_margin_left = 3; pstyle.content_margin_right = 3; pstyle.content_margin_top = 2; pstyle.content_margin_bottom = 2
	pframe.add_theme_stylebox_override("panel", pstyle)
	hbox.add_child(pframe)

	_top_portrait = TextureRect.new()
	_top_portrait.custom_minimum_size = Vector2(44, 44)
	_top_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_top_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_top_portrait_mat = ShaderMaterial.new()
	_top_portrait_mat.shader = OutfitShader2D
	_top_portrait.material = _top_portrait_mat
	pframe.add_child(_top_portrait)

	var id_col := VBoxContainer.new()
	id_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	id_col.add_theme_constant_override("separation", 2)
	hbox.add_child(id_col)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	id_col.add_child(row1)

	_top_name_label = Label.new()
	_top_name_label.add_theme_font_size_override("font_size", 15)
	_top_name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
	row1.add_child(_top_name_label)

	# Location Crest Pill
	var loc_pill := PanelContainer.new()
	var lp_st := _make_panel_style(Color(0.14, 0.28, 0.18, 0.90), Color(0.46, 0.72, 0.44), 8, 1)
	lp_st.content_margin_left = 8; lp_st.content_margin_right = 8; lp_st.content_margin_top = 1; lp_st.content_margin_bottom = 1
	loc_pill.add_theme_stylebox_override("panel", lp_st)
	row1.add_child(loc_pill)

	_top_loc_label = Label.new()
	_top_loc_label.text = _location_name
	_top_loc_label.add_theme_font_size_override("font_size", 13)
	_top_loc_label.add_theme_color_override("font_color", Color(0.86, 0.97, 0.84))
	loc_pill.add_child(_top_loc_label)

	_top_quest_label = Label.new()
	_top_quest_label.add_theme_font_size_override("font_size", 12)
	_top_quest_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	id_col.add_child(_top_quest_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	# Styled Gold Coin Pouch Pill
	var gold_pill := PanelContainer.new()
	var gp_st := _make_panel_style(Color(0.24, 0.17, 0.08, 0.95), Color(0.96, 0.78, 0.28), 10, 2)
	gp_st.content_margin_left = 10; gp_st.content_margin_right = 10; gp_st.content_margin_top = 4; gp_st.content_margin_bottom = 4
	gold_pill.add_theme_stylebox_override("panel", gp_st)
	hbox.add_child(gold_pill)

	_top_gold_label = Label.new()
	_top_gold_label.add_theme_font_size_override("font_size", 15)
	_top_gold_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	gold_pill.add_child(_top_gold_label)

	# Rich Color-Coded RPG Navigation Tabs (Mouse wheel / pinch handles zoom — zero Z-/Z+ buttons!)
	var b_party := _make_btn("Wildkin", Color(0.22, 0.34, 0.20), Color(0.68, 0.86, 0.50))
	b_party.pressed.connect(open_party_modal)
	hbox.add_child(b_party)

	var b_pack := _make_btn("Bag", Color(0.32, 0.22, 0.12), Color(0.88, 0.70, 0.36))
	b_pack.pressed.connect(open_pack_modal)
	hbox.add_child(b_pack)

	var b_skills := _make_btn("Skills", Color(0.18, 0.26, 0.38), Color(0.56, 0.78, 0.96))
	b_skills.pressed.connect(open_skills_modal)
	hbox.add_child(b_skills)

	_top_sky_btn = _make_btn("Day", Color(0.26, 0.22, 0.34), Color(0.76, 0.72, 0.92))
	_top_sky_btn.tooltip_text = "Cycle Time of Day (Day / Dusk / Night)"
	_top_sky_btn.pressed.connect(func(): time_cycle_requested.emit())
	hbox.add_child(_top_sky_btn)

	var b_pad := _make_btn("Pad", Color(0.22, 0.19, 0.16), Color(0.66, 0.58, 0.44))
	b_pad.tooltip_text = "Toggle Touch Controls (Android / Mobile)"
	b_pad.pressed.connect(_toggle_touch_pad)
	hbox.add_child(b_pad)

	var b_save := _make_btn("Save", Color(0.16, 0.36, 0.24), Color(0.54, 0.86, 0.62))
	b_save.pressed.connect(func():
		GameState.save_game()
		show_toast("Adventure saved to journal!")
	)
	hbox.add_child(b_save)

	var b_title := _make_btn("Menu", Color(0.36, 0.16, 0.14), Color(0.88, 0.54, 0.46))
	b_title.pressed.connect(func():
		GameState.save_game()
		get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
	)
	hbox.add_child(b_title)

func _refresh_top_bar() -> void:
	if _top_name_label == null:
		return
	_top_name_label.text = "%s (%s)" % [GameState.player_name, GameState.rank]
	_top_gold_label.text = "%d G" % GameState.gold
	_top_quest_label.text = "Guide: %s" % GameState.get_active_quest_text()
	if _top_sky_btn != null:
		_top_sky_btn.text = GameState.time_of_day.capitalize()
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
	_prompt_panel.offset_left = -220
	_prompt_panel.offset_right = 220
	_prompt_panel.offset_top = -66
	_prompt_panel.offset_bottom = -20
	_prompt_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.10, 0.07, 0.92), Color(0.92, 0.76, 0.38), 16, 2))
	_prompt_panel.visible = false
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 15)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	_prompt_panel.add_child(_prompt_label)

	# Parchment Scroll Banner Toast (requested by user instead of green pill!)
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -310
	_toast_panel.offset_right = 310
	_toast_panel.offset_top = 86
	_toast_panel.offset_bottom = 140
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.94, 0.88, 0.74, 0.97), Color(0.56, 0.38, 0.18), 14, 3))
	_toast_panel.visible = false
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_toast_label.add_theme_font_size_override("font_size", 15)
	_toast_label.add_theme_color_override("font_color", Color(0.22, 0.14, 0.07))
	_toast_panel.add_child(_toast_label)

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
	_dialogue_box.offset_left = -430
	_dialogue_box.offset_right = 430
	_dialogue_box.offset_top = -225
	_dialogue_box.offset_bottom = -22
	_dialogue_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.95, 0.90, 0.78, 0.98), Color(0.54, 0.36, 0.16), 14, 3))
	_dialogue_box.visible = false
	add_child(_dialogue_box)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	_dialogue_box.add_child(h)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.custom_minimum_size = Vector2(120, 150)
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

func open_dialogue(speaker: String, pages: Array[String], portrait_path: String = "", buttons: Array[Dictionary] = []) -> void:
	close_all_modals()
	_dlg_speaker.text = speaker
	_dlg_pages = pages
	_dlg_page_idx = 0
	_dlg_buttons = buttons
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
	_window_panel.offset_left = -360
	_window_panel.offset_right = 360
	_window_panel.offset_top = -250
	_window_panel.offset_bottom = 250
	_window_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.15, 0.12, 0.09, 0.97), Color(0.86, 0.70, 0.36), 14, 3))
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

func open_shop_modal(shop_title: String, stock_ids: Array[String]) -> void:
	_open_window("%s  —  Your Gold: %d G" % [shop_title, GameState.gold])
	var buy_lbl := Label.new()
	buy_lbl.text = "BUY SUPPLIES"
	buy_lbl.add_theme_font_size_override("font_size", 15)
	buy_lbl.add_theme_color_override("font_color", Color(0.86, 0.94, 0.76))
	_window_body.add_child(buy_lbl)

	for item_id in stock_ids:
		if not GameState.ITEMS_DB.has(item_id): continue
		var meta: Dictionary = GameState.ITEMS_DB[item_id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_window_body.add_child(row)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.texture = GameState.get_item_icon(item_id)
		row.add_child(ic)

		var l := Label.new()
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text = "%s — %d G  (%s)" % [meta["name"], int(meta["price"]), meta["desc"]]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		row.add_child(l)

		var id_c: String = item_id
		var price: int = int(meta["price"])
		var btn := _make_btn("Buy (%dG)" % price, Color(0.20, 0.42, 0.24))
		btn.pressed.connect(func():
			if GameState.gold < price:
				show_toast("Not enough Gold!")
				return
			GameState.gold -= price
			GameState.add_item(id_c, 1)
			GameState.save_game()
			show_toast("Bought %s!" % meta["name"])
			open_shop_modal(shop_title, stock_ids)
		)
		row.add_child(btn)

	# Sell section for Fish & Harvested Fruits
	var sell_lbl := Label.new()
	sell_lbl.text = "\nSELL CATCHES & HARVEST"
	sell_lbl.add_theme_font_size_override("font_size", 15)
	sell_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.46))
	_window_body.add_child(sell_lbl)

	var any_sell := false
	for item_id in GameState.inventory.keys():
		var qty: int = int(GameState.inventory[item_id])
		if qty <= 0 or not GameState.ITEMS_DB.has(item_id): continue
		var meta: Dictionary = GameState.ITEMS_DB[item_id]
		if meta["kind"] in ["fish", "berry"]:
			any_sell = true
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			_window_body.add_child(row)
			var l := Label.new()
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.text = "%s x%d  (Sell for %d G each)" % [meta["name"], qty, int(meta["sell"])]
			row.add_child(l)
			var id_s: String = item_id
			var sv: int = int(meta["sell"])
			var sb := _make_btn("Sell 1 (+%dG)" % sv, Color(0.45, 0.34, 0.14))
			sb.pressed.connect(func():
				if GameState.consume_item(id_s, 1):
					GameState.gold += sv
					GameState.save_game()
					GameState.state_changed.emit()
					open_shop_modal(shop_title, stock_ids)
			)
			row.add_child(sb)
	if not any_sell:
		var none_l := Label.new()
		none_l.text = "Harvest fruit trees or fish in Sunmeadow River to sell goods here!"
		none_l.add_theme_color_override("font_color", Color(0.72, 0.68, 0.60))
		_window_body.add_child(none_l)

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

	_levelup_title = Label.new()
	_levelup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levelup_title.add_theme_font_size_override("font_size", 26)
	_levelup_title.add_theme_color_override("font_color", Color(0.55, 0.28, 0.04))
	v.add_child(_levelup_title)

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
	_levelup_title.text = "SKILL LEVEL UP!"
	_levelup_desc.text = "Congratulations! Your %s skill has reached Level %d!" % [sk_name, new_level]
	_levelup_panel.visible = true
	_set_modal_open(true)

# ==============================================================================
# INTERACTIVE FISHING REEL-IN MINIGAME
# ==============================================================================
func _build_fishing_overlay() -> void:
	_fish_panel = PanelContainer.new()
	_fish_panel.set_anchors_preset(Control.PRESET_CENTER)
	_fish_panel.offset_left = -260
	_fish_panel.offset_right = 260
	_fish_panel.offset_top = -120
	_fish_panel.offset_bottom = 120
	_fish_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.20, 0.28, 0.96), Color(0.52, 0.84, 0.96), 14, 3))
	_fish_panel.visible = false
	add_child(_fish_panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	_fish_panel.add_child(v)

	var title := Label.new()
	title.text = "SUNMEADOW RIVER FISHING"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))
	v.add_child(title)

	_fish_status = Label.new()
	_fish_status.text = "Press REEL IN (or Space) when the gold bobber enters the green zone!"
	_fish_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fish_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_fish_status)

	_fish_bar = Control.new()
	_fish_bar.custom_minimum_size = Vector2(440, 34)
	v.add_child(_fish_bar)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.12, 0.18)
	_fish_bar.add_child(bg)

	_fish_zone = ColorRect.new()
	_fish_zone.color = Color(0.26, 0.78, 0.36, 0.85)
	_fish_bar.add_child(_fish_zone)

	_fish_marker = ColorRect.new()
	_fish_marker.color = Color(1.0, 0.86, 0.22)
	_fish_bar.add_child(_fish_marker)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	v.add_child(btns)

	var reel := _make_btn("REEL IN!", Color(0.18, 0.50, 0.34))
	reel.pressed.connect(_attempt_fish_reel)
	btns.add_child(reel)

	var cancel := _make_btn("Cancel", Color(0.38, 0.20, 0.18))
	cancel.pressed.connect(close_all_modals)
	btns.add_child(cancel)

func start_fishing_minigame() -> void:
	close_all_modals()
	_fish_active = true
	_fish_pos = 0.08
	_fish_dir = 1.0
	var lvl: int = int(GameState.skills["fishing"]["level"])
	var half_w := clampf(0.16 + lvl * 0.004, 0.16, 0.26)
	var center := randf_range(0.32, 0.68)
	_fish_zone_start = center - half_w
	_fish_zone_end = center + half_w
	_fish_panel.visible = true
	_set_modal_open(true)

func _attempt_fish_reel() -> void:
	if not _fish_active:
		return
	var caught := (_fish_pos >= _fish_zone_start and _fish_pos <= _fish_zone_end)
	close_all_modals()
	if not caught:
		show_toast("The fish slipped off the hook! Try reeling in inside the green bar.")
		return

	GameState.flags["caught_first_fish"] = true
	GameState.add_skill_xp("fishing", 34)
	var roll := randf()
	if roll < 0.28 and GameState.starter_chosen:
		var aqua := ["puddletad", "dewsnail", "nibblefin"]
		var sp_id: String = aqua[randi() % aqua.size()]
		show_toast("A wild %s jumped onto the riverbank!" % GameState.SPECIES_DB[sp_id]["name"])
		start_wild_battle(sp_id, randi_range(3, 5))
	elif roll < 0.45:
		GameState.add_item("golden_carp", 1)
		GameState.save_game()
		show_toast("Reeled in a glittering Golden River Carp! (+34 Fishing XP)")
	else:
		GameState.add_item("river_trout", 1)
		GameState.save_game()
		show_toast("Reeled in a fresh Sunmeadow Trout! (+34 Fishing XP)")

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
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _fish_active:
		_fish_pos += _fish_dir * delta * 0.92
		if _fish_pos >= 0.96:
			_fish_pos = 0.96
			_fish_dir = -1.0
		elif _fish_pos <= 0.04:
			_fish_pos = 0.04
			_fish_dir = 1.0
		var bw := _fish_bar.size.x
		var bh := _fish_bar.size.y
		_fish_zone.position = Vector2(_fish_zone_start * bw, 2.0)
		_fish_zone.size = Vector2((_fish_zone_end - _fish_zone_start) * bw, bh - 4.0)
		_fish_marker.position = Vector2(_fish_pos * bw - 5.0, 0.0)
		_fish_marker.size = Vector2(10.0, bh)

func _unhandled_input(event: InputEvent) -> void:
	if _fish_active and event.is_action_pressed("interact"):
		_attempt_fish_reel()
		get_viewport().set_input_as_handled()
	elif _any_modal_open and not _battle_active and event.is_action_pressed("cancel"):
		close_all_modals()
		get_viewport().set_input_as_handled()
