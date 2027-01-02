extends CanvasLayer
class_name HudController

# Complete Storybook HUD & Gameplay Modals for Wildbound (Steam PC & Android Mobile)
# Top Bar, Parchment Toasts, Dialogue, Party, Tabbed MMORPG Pack (with item icons & gold values),
# Wildbound 1-99 Skills + Level-Up Celebration, Shop, Fishing Reel-In Minigame,
# Turn-Based Wildkin Battle, and Optional Touch D-Pad (OFF by default).

signal modal_state_changed(is_open: bool)
signal fishing_state_changed(is_active: bool, phase: String, on_target: bool)
signal fishing_catch_visual(item_or_species_id: String, is_wildkin: bool, is_trophy: bool)
signal time_cycle_requested
signal weather_cycle_requested
signal zoom_delta_requested(delta_zoom: float)
signal mobile_vector_changed(vec: Vector2)
signal mobile_interact_pressed
signal light_fire_requested(log_id: String)
signal stoke_fire_requested(fire_id: String, log_id: String)
signal stoke_batch_requested(fire_id: String, log_id: String, count: int)
signal cook_batch_requested(station_info: Dictionary, recipe_id: String, count: int)
signal alchemy_brew_requested(recipe_id: String, count: int, at_cabin_table: bool)
signal place_trap_requested(trap_id: String, bait_id: String)
signal hunting_shot_released(prey_uid: String, aim_quality: float)
signal hunting_aim_cancelled
signal hunting_loot_take_one_requested(bag_id: String, item_idx: int)
signal hunting_loot_take_all_requested(bag_id: String)
signal cooking_dock_stop_requested

const OutfitShader2D := preload("res://shaders/outfit_recolor_2d.gdshader")
const CutsceneOverlayScript := preload("res://scripts/cutscene_overlay.gd")
const BattleVfxScript := preload("res://scripts/battle_vfx_overlay.gd")
const MinimapWidgetScript := preload("res://scripts/minimap_widget.gd")
const ToolPreviewStageScript := preload("res://scripts/tool_preview_stage.gd")

var _location_name: String = "Sunmeadow Village"
var _minimap_widget: Control = null
var _top_loc_label: Label
var _top_quest_label: Label
var _top_gold_label: Label
var _top_name_label: Label
var _top_sky_btn: Button
var _top_sky_icon: TextureRect
var _top_sky_lbl: Label
var _top_weather_btn: Button
var _top_weather_icon: TextureRect
var _top_weather_lbl: Label
var _top_tool_btn: Button = null
var _top_tool_icon: TextureRect = null
var _top_tool_lbl: Label = null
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
var _top_tab_dock: PanelContainer = null
var _modal_dim: ColorRect
var _dialogue_box: PanelContainer
var _dlg_portrait: TextureRect
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_hint: Label
var _dlg_actions: VBoxContainer
var _dlg_pages: Array[String] = []
var _dlg_page_idx: int = 0
var _dlg_buttons: Array[Dictionary] = []
var _dlg_opened_msec: int = 0
var _dlg_on_close: Callable = Callable()

var _window_panel: PanelContainer
var _window_title: Label
var _window_body: VBoxContainer
var _window_scroll: ScrollContainer
var _active_window_kind: String = ""
var _wildkin_picker_layer: Control # "party" | "bag" | "skills" | "menu" | "shop" | ""
var _shop_active_tab: String = "buy"
var _pack_active_tab: String = "all"
var _pack_tool_subtab: String = "all_tools"
var _expanded_fish_species: Dictionary = {}
var _cutscene_overlay: CanvasLayer = null

# Main-Screen Progressive Quick Tool Belt (Bottom-Right Corner — Unlocked via Outfitter Galen: 2/3/4/5 slots!)
var _tool_belt_panel: PanelContainer = null
var _tool_belt_hint_lbl: Label = null
var _tool_belt_slots: Array[Dictionary] = []

var _levelup_panel: PanelContainer
var _levelup_icon: TextureRect
var _levelup_title: Label
var _levelup_desc: Label

# Compact Centered Fishing Widget (Bottom-Center — Meter + Last Catch + 1-Click Bait Cycle!)
var _fish_panel: PanelContainer
var _fish_title_lbl: Label
var _fish_rod_lbl: Label
var _fish_bait_row: GridContainer
var _fish_bait_tag_lbl: Label
var _fish_bait_cycle_btn: Button
var _fish_progress_bar: ProgressBar
var _fish_status: Label
var _fish_catch_card: PanelContainer
var _fish_catch_icon: TextureRect
var _fish_catch_name: Label
var _fish_catch_meta: Label
var _fish_active: bool = false
var _fish_phase: String = "waiting" # "waiting" | "reeling" | "cooldown" | "wildkin_leap"
var _fish_wait_timer: float = 0.0
var _fish_cycle_dur: float = 4.4
var _fish_reel_timer: float = 0.0
var _fish_pending_wildkin: Dictionary = {}
var _fish_spot_id: String = ""
var _fish_spot_label: String = "Sunmeadow River"
var _fish_habitat: String = "river"
var _fish_session_caught: int = 0
var _fish_rod_data: Dictionary = {}

# Continuous MMO Woodcutting Dock (Upper-Right — Matches Fishing Dock!)
var _wc_panel: PanelContainer
var _wc_title_lbl: Label
var _wc_axe_lbl: Label
var _wc_progress_bar: ProgressBar
var _wc_status_lbl: Label

# Continuous MMO Harvesting Dock (Upper-Right — Matches Woodcutting & Fishing Docks!)
var _harv_panel: PanelContainer
var _harv_title_lbl: Label
var _harv_sickle_lbl: Label
var _harv_progress_bar: ProgressBar
var _harv_status_lbl: Label

# Continuous MMO Mining Dock (Upper-Right — Slate, Copper & Gold!)
var _mine_panel: PanelContainer
var _mine_title_lbl: Label
var _mine_pick_lbl: Label
var _mine_progress_bar: ProgressBar
var _mine_status_lbl: Label

# Continuous MMO Cooking Dock (Upper-Right — Warm Ember Hearth & Gold!)
var _cook_panel: PanelContainer
var _cook_title_lbl: Label
var _cook_sub_lbl: Label
var _cook_progress_bar: ProgressBar
var _cook_status_lbl: Label
var _cook_filter_tab: String = "all"
var _cook_mode_tab: String = "cook" # "cook" | "stoke"
var _alchemy_filter_tab: String = "all"
var _battle_trainer_team: Array = []
var _battle_trainer_team_idx: int = 0
var _battle_mid_trainer_resume: bool = false
var _battle_bond_potion_bonus: float = 0.0
var _battle_used_stat_potions: Dictionary = {}
var _quest_journal_tab: String = "active" # "active" | "dailies" | "completed"
var _skill_guide_skill: String = ""
var _skill_guide_tab: String = ""
var _book_overlay: Control = null
var _book_id: String = ""
var _book_spread_idx: int = 0
var _book_flipping: bool = false
var _book_is_open: bool = false
var _book_cover_root: Control = null
var _book_cover_img: TextureRect = null
var _book_cover_title: Label = null
var _book_cover_author: Label = null
var _book_cover_cat: Label = null
var _book_cover_hint: Label = null
var _book_open_root: Control = null
var _book_title_lbl: Label = null
var _book_author_lbl: Label = null
var _book_left_lbl: Label = null
var _book_right_lbl: Label = null
var _book_left_pg: Label = null
var _book_right_pg: Label = null
var _book_flip_leaf: Panel = null
var _book_frame: Control = null
var _book_is_letter: bool = false
var _book_on_close: Callable = Callable()
var _letter_open_root: Control = null
var _letter_title_lbl: Label = null
var _letter_body_lbl: Label = null
var _letter_prev_lbl: Label = null
var _letter_pg_lbl: Label = null
var _letter_next_lbl: Label = null
var _letter_sheet_box: Control = null
var _font_handwritten: Font = null
var _font_handwritten_bold: Font = null
var _font_antique_title: Font = null

# Live Active Food Buff Pill (Top-Left below Tool Pill!)
var _food_buff_panel: PanelContainer = null
var _food_buff_icon: TextureRect = null
var _food_buff_lbl: Label = null
var _food_buff_tick: float = 0.0

# Turn-Based Wildkin Battle (Faithful 2D BattleView.tsx Port!)
var _battle_panel: Control
var _battle_enemy: Dictionary = {}
var _battle_active_party_idx: int = 0
var _battle_menu_tab: String = "skills" # "skills" | "bag" | "party"
var _battle_busy: bool = false
var _battle_bonus_gold: int = 0
var _battle_encounter_source: String = "grass"
var _battle_p_stages: Dictionary = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
var _battle_e_stages: Dictionary = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
var _battle_turn_num: int = 0
var _battle_p_hazard: Dictionary = {} # {"id": "shard_spikes", "name": "Shard Spikes", "turns": 4, "tick_pct": 0.09}
var _battle_e_hazard: Dictionary = {}
var _battle_p_thorns_turns: int = 0
var _battle_e_thorns_turns: int = 0
var _battle_p_status_turns: int = 0
var _battle_e_status_turns: int = 0
var _battle_pending_moves: Array[String] = []
var _battle_prism_state: String = "none" # "none" | "shaking" | "caught"
var _battle_anim_t: float = 0.0
var _battle_p_lunge: float = 0.0
var _battle_e_lunge: float = 0.0
var _battle_p_charge_t: float = 0.0
var _battle_e_charge_t: float = 0.0
var _battle_p_charge_dur: float = 0.72
var _battle_e_charge_dur: float = 0.72
var _battle_p_charge_style: String = "tackle"
var _battle_e_charge_style: String = "tackle"
var _battle_p_base_sc: float = 0.96
var _battle_e_base_sc: float = 0.96
var _battle_p_cast_col: Color = Color(1.0, 1.0, 1.0)
var _battle_e_cast_col: Color = Color(1.0, 1.0, 1.0)
var _battle_p_hit: float = 0.0
var _battle_e_hit: float = 0.0
var _battle_shake_t: float = 0.0
var _battle_shake_amp: float = 7.0
var _battle_arena_stage: Control
var _battle_arena_bg: TextureRect = null
var _battle_vs_label: Label
var _battle_player_portrait: TextureRect
var _battle_player_name: Label
var _battle_player_lvl: Label
var _battle_player_elem: Label
var _battle_player_hp: ProgressBar
var _battle_player_hp_lbl: Label
var _battle_player_xp: ProgressBar
var _battle_party_orbs: HBoxContainer
var _battle_enemy_portrait: TextureRect
var _battle_enemy_name: Label
var _battle_enemy_lvl: Label
var _battle_enemy_elem: Label
var _battle_enemy_elem_sub: Label
var _battle_enemy_hp: ProgressBar
var _battle_enemy_hp_lbl: Label
var _battle_player_stage: Control
var _battle_player_sprite: TextureRect
var _battle_player_vfx: Label
var _battle_wayfarer_box: Control = null
var _battle_wayfarer_sprite: TextureRect = null
var _battle_wayfarer_crystal: TextureRect = null
var _battle_wayfarer_halo: Panel = null
var _tool_preview_overlay: Control = null
var _battle_enemy_stage: Control
var _battle_enemy_sprite: TextureRect
var _battle_enemy_prism_box: Control
var _battle_enemy_prism_icon: TextureRect
var _battle_enemy_vfx: Label
var _battle_vfx_overlay: Control = null
var _battle_log: Label
var _battle_status_tag: Label
var _battle_center_box: Control
var _battle_moves_box: HBoxContainer
var _battle_prism_btn: Button
var _battle_satchel_btn: Button
var _battle_team_btn: Button
var _battle_run_btn: Button
var _battle_lvl_popup: PanelContainer
var _battle_lvl_body: VBoxContainer
var _battle_active: bool = false
var _battle_is_trainer: bool = false
var _battle_trainer_name: String = ""
var _battle_reward_gold: int = 0
var _battle_on_complete: Callable = Callable()
var _battle_is_double: bool = false
var _battle_enemies: Array[Dictionary] = []
var _battle_target_idx: int = 0
var _battle_active_e_slot: int = 0
var _battle_e2_lunge: float = 0.0
var _battle_e2_charge_t: float = 0.0
var _battle_e2_charge_dur: float = 0.72
var _battle_e2_charge_style: String = "tackle"
var _battle_e2_base_sc: float = 0.96
var _battle_e2_cast_col: Color = Color(1.0, 1.0, 1.0)
var _battle_e2_hit: float = 0.0
var _battle_e_crest_box: HBoxContainer = null
var _battle_e_plate: PanelContainer = null
var _battle_e_target_tag: Label = null
var _battle_e2_crest_box: HBoxContainer = null
var _battle_e2_plate: PanelContainer = null
var _battle_e2_portrait: TextureRect = null
var _battle_e2_name: Label = null
var _battle_e2_lvl: Label = null
var _battle_e2_elem: Label = null
var _battle_e2_elem_sub: Label = null
var _battle_e2_hp: ProgressBar = null
var _battle_e2_hp_lbl: Label = null
var _battle_e2_target_tag: Label = null
var _battle_e_style_normal: StyleBoxFlat = null
var _battle_e_style_target: StyleBoxFlat = null
var _battle_e_style_fainted: StyleBoxFlat = null
var _battle_enemy_target_ring: TextureRect = null
var _battle_enemy_target_arrow: Label = null
var _battle_enemy2_stage: Control = null
var _battle_enemy2_sprite: TextureRect = null
var _battle_enemy2_vfx: Label = null
var _battle_enemy2_target_ring: TextureRect = null
var _battle_enemy2_target_arrow: Label = null
var _battle_double_badge: PanelContainer = null
var _battle_double_badge_lbl: Label = null
var _battle_p_slots: Array[int] = []
var _battle_p_acting_slot: int = 0
var _battle_p_queued_actions: Array[Dictionary] = []
var _battle_p2_stages: Dictionary = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
var _battle_p2_status_turns: int = 0
var _battle_p2_thorns_turns: int = 0
var _battle_p2_lunge: float = 0.0
var _battle_p2_charge_t: float = 0.0
var _battle_p2_charge_dur: float = 0.72
var _battle_p2_charge_style: String = "tackle"
var _battle_p2_base_sc: float = 0.96
var _battle_p2_cast_col: Color = Color(1.0, 1.0, 1.0)
var _battle_p2_hit: float = 0.0
var _battle_p_plate: PanelContainer = null
var _battle_p_active_tag: Label = null
var _battle_p2_crest_box: HBoxContainer = null
var _battle_p2_plate: PanelContainer = null
var _battle_p2_portrait: TextureRect = null
var _battle_p2_name: Label = null
var _battle_p2_lvl: Label = null
var _battle_p2_elem: Label = null
var _battle_p2_hp: ProgressBar = null
var _battle_p2_hp_lbl: Label = null
var _battle_p2_xp: ProgressBar = null
var _battle_p2_active_tag: Label = null
var _battle_p_style_normal: StyleBoxFlat = null
var _battle_p_style_acting: StyleBoxFlat = null
var _battle_p_style_fainted: StyleBoxFlat = null
var _battle_player_active_ring: TextureRect = null
var _battle_player2_stage: Control = null
var _battle_player2_sprite: TextureRect = null
var _battle_player2_vfx: Label = null
var _battle_player2_active_ring: TextureRect = null

# Mobile Touch Controls (OFF by default!)
var _touch_root: Control
var _touch_vec: Vector2 = Vector2.ZERO

var _any_modal_open: bool = false

# Interactive Solara Parchment World Map Overlay ([M] or Top Bar "Map")
var _world_map_overlay: Control = null
var _world_map_stage: Control = null
var _world_map_info_title: Label = null
var _world_map_info_meta: Label = null
var _world_map_info_desc: Label = null
var _world_map_warp_btn: Button = null
var _world_map_selected_id: String = "sunmeadow_village"
var _world_map_pin_btns: Dictionary = {}

func _ready() -> void:
	layer = 10
	_xp_float_layer = Control.new()
	_xp_float_layer.name = "LocalFloatingXPLayer"
	_xp_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xp_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_xp_float_layer)

	_build_top_bar()
	_build_food_buff_pill()
	_build_tool_belt()
	_build_skills_dock()
	_build_backpack_dock()
	_build_quest_tracker_hud()
	_build_xp_tracker()
	_build_prompt_and_toast()
	_build_fishing_overlay()
	_build_woodcutting_overlay()
	_build_harvesting_overlay()
	_build_mining_overlay()
	_build_cooking_overlay()
	_build_modal_backdrop()
	_build_dialogue_box()
	_build_world_map_overlay()
	_build_generic_window()
	_build_book_reader_overlay()
	_build_levelup_banner()
	_build_battle_overlay()
	_build_touch_controls()
	_setup_sfx_synth()

	_cutscene_overlay = CutsceneOverlayScript.new()
	add_child(_cutscene_overlay)
	_cutscene_overlay.cutscene_finished.connect(func(_cid: String):
		_set_modal_open(false)
		_refresh_skills_dock()
		_refresh_backpack_dock()
		_refresh_quest_tracker_hud()
	)

	GameState.state_changed.connect(_refresh_top_bar)
	GameState.skill_xp_gained.connect(_on_local_skill_xp_gained)
	GameState.skill_leveled_up.connect(_on_skill_leveled_up)
	GameState.toast_requested.connect(show_toast)
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_fit_hud_to_viewport):
		vp.size_changed.connect(_fit_hud_to_viewport)
	_refresh_top_bar()
	call_deferred("_fit_hud_to_viewport")

func set_local_player_ref(p: Node3D) -> void:
	_local_player = p
	if _minimap_widget != null and _minimap_widget.has_method("set_player_ref"):
		_minimap_widget.call("set_player_ref", p)

func init_minimap(village_root: Node3D, pathfinder: RefCounted, map_cfg: Dictionary = {}) -> void:
	if _minimap_widget != null:
		if _local_player != null and _minimap_widget.has_method("set_player_ref"):
			_minimap_widget.call("set_player_ref", _local_player)
		if _minimap_widget.has_method("bake_world_map"):
			_minimap_widget.call("bake_world_map", village_root, pathfinder, map_cfg)

func play_cutscene(cutscene_id: String, on_complete: Callable = Callable()) -> void:
	if _cutscene_overlay == null:
		if on_complete.is_valid():
			on_complete.call()
		return
	close_all_modals(false)
	_set_modal_open(true)
	if _skills_dock_panel != null:
		_skills_dock_panel.visible = false
	if _backpack_dock_panel != null:
		_backpack_dock_panel.visible = false
	if _quest_tracker_panel != null:
		_quest_tracker_panel.visible = false
	_cutscene_overlay.play_cutscene(cutscene_id, on_complete)

func set_location_name(loc: String) -> void:
	_location_name = loc
	if _top_loc_label:
		_top_loc_label.text = loc
	if _minimap_widget != null and _minimap_widget.has_method("set_location_name"):
		_minimap_widget.call("set_location_name", loc)

func set_prompt_text(txt: String) -> void:
	if _prompt_panel == null:
		return
	if txt.is_empty() or _any_modal_open or _fish_active:
		_prompt_panel.visible = false
	else:
		_prompt_label.text = txt
		_prompt_panel.visible = true

func show_toast(msg: String) -> void:
	_toast_label.text = msg
	var any_right_dock := (_fish_active) or (_wc_panel != null and _wc_panel.visible) or (_harv_panel != null and _harv_panel.visible) or (_mine_panel != null and _mine_panel.visible)
	if any_right_dock:
		_toast_panel.offset_left = -450
		_toast_panel.offset_right = 210
		_toast_panel.pivot_offset = Vector2(330, 53)
	else:
		_toast_panel.offset_left = -360
		_toast_panel.offset_right = 360
		_toast_panel.pivot_offset = Vector2(360, 53)
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	_toast_panel.scale = Vector2(0.92, 0.96)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_toast_panel, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_toast_panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_toast_timer = 5.2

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
		"quests":
			# Warm rolled parchment quest scroll with golden wax seal & exclamation ribbon!
			for y in range(4, 20):
				for x in range(6, 18):
					var is_edge := (x == 6 or x == 17 or y == 4 or y == 19)
					var col := Color(0.76, 0.58, 0.28) if is_edge else Color(0.97, 0.91, 0.74)
					img.set_pixel(x, y, col)
			for x in range(5, 19):
				img.set_pixel(x, 4, Color(0.84, 0.64, 0.28))
				img.set_pixel(x, 5, Color(0.68, 0.46, 0.20))
				img.set_pixel(x, 18, Color(0.68, 0.46, 0.20))
				img.set_pixel(x, 19, Color(0.84, 0.64, 0.28))
			for y in range(8, 13):
				img.set_pixel(11, y, Color(0.86, 0.24, 0.14))
				img.set_pixel(12, y, Color(0.86, 0.24, 0.14))
			img.set_pixel(11, 15, Color(0.86, 0.24, 0.14))
			img.set_pixel(12, 15, Color(0.86, 0.24, 0.14))
		"world_map":
			# Classic folded antique parchment world map with emerald land, sapphire river & red pin!
			for y in range(5, 19):
				for x in range(3, 21):
					var fold_off := 1 if (x >= 9 and x <= 14) else 0
					var py := clampi(y + fold_off, 4, 20)
					var is_b := (x == 3 or x == 20 or y == 5 or y == 18 or x == 9 or x == 15)
					var c := Color(0.56, 0.38, 0.18) if is_b else Color(0.94, 0.86, 0.66)
					if not is_b:
						if x >= 10 and x <= 14 and y >= 7 and y <= 16:
							c = Color(0.32, 0.62, 0.34)
						if y == 12 or (y == 13 and x >= 6 and x <= 17):
							c = Color(0.28, 0.68, 0.88)
					img.set_pixel(x, py, c)
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					img.set_pixel(12 + dx, 10 + dy, Color(0.94, 0.26, 0.20))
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
		"weather_clear":
			# Bright golden sun with soft sky cloud
			for y in range(4, 16):
				for x in range(4, 16):
					var d := (x - 9.5) * (x - 9.5) + (y - 9.5) * (y - 9.5)
					if d <= 20.0:
						img.set_pixel(x, y, Color(1.0, 0.88, 0.34))
			for y in range(13, 19):
				for x in range(9, 20):
					if ((x - 14.5) * (x - 14.5)) / 30.0 + ((y - 16.0) * (y - 16.0)) / 9.0 <= 1.0:
						img.set_pixel(x, y, Color(0.92, 0.96, 1.0))
		"weather_light_rain":
			# Soft blue-grey rain cloud with gentle diagonal drizzle drops
			for y in range(5, 13):
				for x in range(4, 20):
					if ((x - 12.0) * (x - 12.0)) / 56.0 + ((y - 9.5) * (y - 9.5)) / 14.0 <= 1.0:
						img.set_pixel(x, y, Color(0.76, 0.84, 0.94))
			for drop_x in [7, 12, 17]:
				img.set_pixel(drop_x, 15, Color(0.54, 0.82, 1.0))
				img.set_pixel(drop_x - 1, 16, Color(0.54, 0.82, 1.0))
				img.set_pixel(drop_x - 1, 18, Color(0.54, 0.82, 1.0))
		"weather_heavy_rain":
			# Deep slate storm cloud with steady rain streaks & tiny golden lightning glint
			for y in range(4, 12):
				for x in range(4, 20):
					if ((x - 12.0) * (x - 12.0)) / 58.0 + ((y - 8.5) * (y - 8.5)) / 15.0 <= 1.0:
						img.set_pixel(x, y, Color(0.46, 0.54, 0.68))
			for drop_x in [6, 10, 15, 19]:
				for dy in range(4):
					var px := clampi(drop_x - dy / 2, 0, 23)
					img.set_pixel(px, 13 + dy, Color(0.48, 0.78, 1.0))
			img.set_pixel(12, 13, Color(1.0, 0.90, 0.36)); img.set_pixel(11, 14, Color(1.0, 0.90, 0.36)); img.set_pixel(12, 15, Color(1.0, 0.90, 0.36)); img.set_pixel(11, 16, Color(1.0, 0.90, 0.36))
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
	# 1. TOP-LEFT FLOATING ORNATE RPG ICON-TAB DOCK (7 Sculpted Icon Medallions!)
	var dock := PanelContainer.new()
	_top_tab_dock = dock
	dock.set_anchors_preset(Control.PRESET_TOP_LEFT)
	dock.offset_left = 14
	dock.offset_right = 560
	dock.offset_top = 10
	dock.offset_bottom = 78
	var d_st := _make_panel_style(Color(0.12, 0.09, 0.06, 0.92), Color(0.86, 0.68, 0.34), 14, 2)
	d_st.content_margin_left = 8; d_st.content_margin_right = 8; d_st.content_margin_top = 6; d_st.content_margin_bottom = 6
	dock.add_theme_stylebox_override("panel", d_st)
	add_child(dock)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	dock.add_child(tab_row)

	tab_row.add_child(_make_icon_tab("Wildkin", "wildkin", Color(0.18, 0.30, 0.18), Color(0.62, 0.84, 0.46), func():
		if _window_panel.visible and _active_window_kind == "party":
			close_all_modals(true)
		else:
			open_party_modal()
	)["btn"])
	tab_row.add_child(_make_icon_tab("Bag", "bag", Color(0.30, 0.20, 0.11), Color(0.88, 0.70, 0.36), func():
		if _window_panel.visible and _active_window_kind == "bag":
			close_all_modals(true)
		else:
			open_pack_modal()
	)["btn"])
	tab_row.add_child(_make_icon_tab("Skills", "skills", Color(0.16, 0.24, 0.36), Color(0.54, 0.78, 0.96), func():
		if _window_panel.visible and _active_window_kind == "skills":
			close_all_modals(true)
		else:
			open_skills_modal()
	)["btn"])
	tab_row.add_child(_make_icon_tab("Quests", "quests", Color(0.32, 0.24, 0.10), Color(0.98, 0.82, 0.36), func():
		if _window_panel.visible and _active_window_kind == "quests":
			close_all_modals(true)
		else:
			open_quests_modal()
	)["btn"])
	var map_t := _make_icon_tab("Map", "world_map", Color(0.18, 0.28, 0.22), Color(0.78, 0.92, 0.62), func():
		if _world_map_overlay != null and _world_map_overlay.visible:
			close_all_modals(true)
		else:
			open_world_map()
	)
	(map_t["btn"] as Button).tooltip_text = "Solara World Map [M]"
	tab_row.add_child(map_t["btn"])

	var sky_t := _make_icon_tab("Day", "day", Color(0.24, 0.20, 0.34), Color(0.76, 0.72, 0.94), func(): time_cycle_requested.emit())
	_top_sky_btn = sky_t["btn"]
	_top_sky_icon = sky_t["icon"]
	_top_sky_lbl = sky_t["label"]
	_top_sky_btn.tooltip_text = "Time of Day (60m Day / 5m Dusk / 20m Night — Click to cycle)"
	tab_row.add_child(_top_sky_btn)

	var wx_t := _make_icon_tab("Clear", "weather_clear", Color(0.16, 0.25, 0.32), Color(0.56, 0.82, 0.96), func(): weather_cycle_requested.emit())
	_top_weather_btn = wx_t["btn"]
	_top_weather_icon = wx_t["icon"]
	_top_weather_lbl = wx_t["label"]
	_top_weather_btn.tooltip_text = "Weather (Clear / Light Rain / Heavy Rain — Click to cycle)"
	tab_row.add_child(_top_weather_btn)

	var pad_t := _make_icon_tab("Pad", "pad", Color(0.22, 0.18, 0.14), Color(0.68, 0.58, 0.44), _toggle_touch_pad)
	(pad_t["btn"] as Button).tooltip_text = "Toggle Touch Controls (Android / Mobile)"
	tab_row.add_child(pad_t["btn"])

	tab_row.add_child(_make_icon_tab("Save", "save", Color(0.14, 0.32, 0.22), Color(0.52, 0.86, 0.62), func():
		GameState.save_game()
		AudioManager.confirm()
		show_toast("Adventure saved to journal!")
	)["btn"])

	tab_row.add_child(_make_icon_tab("Menu", "menu", Color(0.34, 0.15, 0.13), Color(0.88, 0.54, 0.46), func():
		if _window_panel.visible and _active_window_kind == "menu":
			close_all_modals(true)
		else:
			open_game_menu_modal()
	)["btn"])

	# 2. TOP-RIGHT INTERACTIVE SOLARA COMPASS MINIMAP (Click anywhere on map to walk there!)
	_minimap_widget = MinimapWidgetScript.new()
	_minimap_widget.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap_widget.offset_left = -228
	_minimap_widget.offset_right = -14
	_minimap_widget.offset_top = 10
	_minimap_widget.offset_bottom = 248
	_minimap_widget.set_location_name(_location_name)
	add_child(_minimap_widget)

func _refresh_top_bar() -> void:
	if _top_sky_lbl != null:
		_top_sky_lbl.text = GameState.time_of_day.capitalize()
	if _top_sky_icon != null:
		_top_sky_icon.texture = _get_hud_icon(GameState.time_of_day)
	if _top_weather_lbl != null:
		_top_weather_lbl.text = "Clear" if GameState.weather == "clear" else ("Rain" if GameState.weather == "light_rain" else "Storm")
	if _top_weather_icon != null:
		_top_weather_icon.texture = _get_hud_icon("weather_" + GameState.weather)
	_refresh_food_buff_pill()
	if _xp_tracker_panel != null:
		var xp_y := 86.0
		if _food_buff_panel != null and _food_buff_panel.visible:
			xp_y += 40.0
		_xp_tracker_panel.position.y = xp_y
	_refresh_tool_belt()
	_refresh_skills_dock()
	_refresh_backpack_dock()
	_refresh_quest_tracker_hud()
	# Live-sync Fishing Rod & Bait stats if the player swaps rods/baits in Bag while idle-fishing!
	if _fish_active:
		var eq_rod := GameState.get_equipped_fishing_rod()
		if not eq_rod.is_empty():
			_fish_rod_data = eq_rod
		_refresh_fishing_bait_buttons()
		_refresh_fishing_header()

# ==============================================================================
# MAIN-SCREEN 4-SLOT QUICK TOOL BELT (BOTTOM-RIGHT CORNER — CLICK OR [1]-[4])
# ==============================================================================
const _BELT_SLOT_META: Array[Dictionary] = [
	{"idx": 0, "tag": "ROD",    "subtab": "fishing_rod",       "skill": "fishing",     "empty_hint": "Fishing Rod Slot"},
	{"idx": 1, "tag": "AXE",    "subtab": "woodcutting_axe",   "skill": "woodcutting", "empty_hint": "Woodcutting Axe Slot"},
	{"idx": 2, "tag": "SICKLE", "subtab": "harvesting_sickle", "skill": "harvesting",  "empty_hint": "Harvesting Sickle Slot"},
	{"idx": 3, "tag": "PICK",   "subtab": "mining_pickaxe",    "skill": "mining",      "empty_hint": "Mining Pickaxe Slot"},
	{"idx": 4, "tag": "BOW",    "subtab": "hunting_bow",       "skill": "hunting",     "empty_hint": "Hunting Bow Slot"},
]

# Interactive Hunting Bow Steady-Aim Overlay State
var _hunt_aim_active: bool = false
var _hunt_aim_prey_uid: String = ""
var _hunt_aim_pos: float = 0.0
var _hunt_aim_dir: float = 1.0
var _hunt_aim_speed: float = 1.45
var _hunt_aim_panel: PanelContainer = null
var _hunt_aim_title: Label = null
var _hunt_aim_sub: Label = null
var _hunt_aim_cursor: ColorRect = null
var _hunt_aim_track: Control = null
var _hunt_aim_good_z: ColorRect = null
var _hunt_aim_bull_z: ColorRect = null

# Compact Classic RPG Ground Loot Popup (auto-sized floating box, click item directly to loot, single Loot All button!)
var _hunt_loot_panel: PanelContainer = null
var _hunt_loot_title: Label = null
var _hunt_loot_badge: Label = null
var _hunt_loot_list: VBoxContainer = null
var _hunt_loot_all_btn: Button = null
var _hunt_loot_bag_id: String = ""

# Hunter Vitality 3-Heart Bar (Option B — Hidden unless a predator aggros or vitality < 3!)
var _hunter_vit_panel: PanelContainer = null
var _hunter_vit_hearts: Array[TextureRect] = []
var _hunter_vit_status: Label = null
var _hunter_vit_heart_full_tex: ImageTexture = null
var _hunter_vit_heart_empty_tex: ImageTexture = null
var _hunter_hit_flash: ColorRect = null
var _hunter_ko_overlay: ColorRect = null
var _hunter_ko_label: Label = null

# Drag-and-Drop Wildkin Bond Team Reordering State
var _party_cards: Array[Dictionary] = []
var _party_drag_idx: int = -1
var _party_drag_hover_idx: int = -1
var _party_drag_start_pos: Vector2 = Vector2.ZERO
var _party_drag_moved: bool = false
var _party_drag_ghost: PanelContainer = null

var _belt_drag_idx: int = -1
var _belt_drag_hover_idx: int = -1
var _belt_drag_start_pos: Vector2 = Vector2.ZERO
var _belt_drag_moved: bool = false
var _belt_drag_ghost: PanelContainer = null
var _belt_suppress_click_until_msec: int = 0
var _skills_dock_panel: PanelContainer = null
var _skills_dock_grid: GridContainer = null
var _skills_dock_total_lbl: Label = null
# Draggable Corner Backpack Dock + Compact Grid Explorer's Pack State
var _backpack_dock_panel: PanelContainer = null
var _backpack_dock_grid: GridContainer = null
var _backpack_dock_search_edit: LineEdit = null
var _backpack_dock_search_text: String = ""
var _backpack_dock_filter: String = "all"
var _backpack_dock_filter_btns: Dictionary = {}
var _backpack_dock_selected_id: String = ""
var _backpack_dock_action_bar: PanelContainer = null
var _backpack_dock_action_row: HBoxContainer = null
var _backpack_dock_slots_lbl: Label = null
var _backpack_dock_gold_lbl: Label = null
var _pack_search_text: String = ""
var _pack_selected_key: String = ""
var _pack_inspector_box: VBoxContainer = null
var _pack_tile_styles: Dictionary = {}
var _dock_drag_panel: Control = null
var _dock_drag_key: String = ""
var _dock_drag_offset: Vector2 = Vector2.ZERO
var _dock_drag_active: bool = false
# Compact Client-Only Tracked Quest HUD Card (tucked cleanly beneath the Minimap!)
var _quest_tracker_panel: PanelContainer = null
var _quest_tracker_title_lbl: Label = null
var _quest_tracker_obj_lbl: Label = null
var _quest_tracker_dir_lbl: Label = null
var _quest_tracker_tick: float = 0.0
var _quest_tracker_box_hidden: bool = false

func _build_food_buff_pill() -> void:
	_food_buff_panel = PanelContainer.new()
	_food_buff_panel.name = "ActiveFoodBuffPill"
	_food_buff_panel.position = Vector2(16, 86)
	_food_buff_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _make_panel_style(Color(0.24, 0.13, 0.06, 0.94), Color(1.0, 0.72, 0.28), 9, 2)
	sb.content_margin_left = 10; sb.content_margin_right = 12; sb.content_margin_top = 4; sb.content_margin_bottom = 4
	_food_buff_panel.add_theme_stylebox_override("panel", sb)
	_food_buff_panel.visible = false
	add_child(_food_buff_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_food_buff_panel.add_child(h)

	_food_buff_icon = TextureRect.new()
	_food_buff_icon.custom_minimum_size = Vector2(22, 22)
	_food_buff_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_food_buff_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_food_buff_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_food_buff_icon)

	_food_buff_lbl = Label.new()
	_food_buff_lbl.add_theme_font_size_override("font_size", 12)
	_food_buff_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74))
	_food_buff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_food_buff_lbl)

func _refresh_food_buff_pill() -> void:
	if _food_buff_panel == null:
		return
	if _battle_active:
		_food_buff_panel.visible = false
		return
	var segs: Array[String] = []
	var first_icon_id := ""
	var f_rem := GameState.get_active_food_buff_remaining_s()
	if f_rem > 0.0 and not GameState.active_food_buff.is_empty():
		first_icon_id = str(GameState.active_food_buff.get("id", ""))
		segs.append("Meal: %s (%d:%02d)" % [str(GameState.active_food_buff.get("buff_label", "Buff")), int(f_rem) / 60, int(f_rem) % 60])
	var d_rem := GameState.get_active_drink_buff_remaining_s()
	if d_rem > 0.0 and not GameState.active_drink_buff.is_empty():
		if first_icon_id.is_empty(): first_icon_id = str(GameState.active_drink_buff.get("id", ""))
		segs.append("Drink: %s (%d:%02d)" % [str(GameState.active_drink_buff.get("buff_label", "Drink")), int(d_rem) / 60, int(d_rem) % 60])
	var a_rem := GameState.get_active_alchemy_buff_remaining_s()
	if a_rem > 0.0 and not GameState.active_alchemy_buff.is_empty():
		if first_icon_id.is_empty(): first_icon_id = str(GameState.active_alchemy_buff.get("id", ""))
		segs.append("Potion: %s (%d:%02d)" % [str(GameState.active_alchemy_buff.get("buff_label", "Potion")), int(a_rem) / 60, int(a_rem) % 60])
	var h_rem := float(GameState.active_hearth_buff.get("remaining_s", 0.0))
	if h_rem > 0.0 and not GameState.active_hearth_buff.is_empty():
		if first_icon_id.is_empty(): first_icon_id = str(GameState.active_hearth_buff.get("id", ""))
		segs.append("Hearth: %s (%d:%02d)" % [str(GameState.active_hearth_buff.get("name", "Warmth")), int(h_rem) / 60, int(h_rem) % 60])
	if segs.is_empty():
		_food_buff_panel.visible = false
		return
	_food_buff_panel.visible = true
	_food_buff_panel.position.y = 86.0
	if not first_icon_id.is_empty():
		_food_buff_icon.texture = GameState.get_item_icon(first_icon_id)
	_food_buff_lbl.text = "  |  ".join(segs)

func _build_tool_belt() -> void:
	_tool_belt_panel = PanelContainer.new()
	_tool_belt_panel.name = "QuickToolBelt"
	_tool_belt_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_tool_belt_panel.offset_left = -356
	_tool_belt_panel.offset_right = -14
	_tool_belt_panel.offset_top = -104
	_tool_belt_panel.offset_bottom = -14
	var bp_st := _make_panel_style(Color(0.12, 0.09, 0.06, 0.92), Color(0.86, 0.68, 0.34), 13, 2)
	bp_st.content_margin_left = 10; bp_st.content_margin_right = 10; bp_st.content_margin_top = 6; bp_st.content_margin_bottom = 7
	_tool_belt_panel.add_theme_stylebox_override("panel", bp_st)
	add_child(_tool_belt_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_tool_belt_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	v.add_child(hdr)

	var ttl := Label.new()
	ttl.text = "TOOL BELT"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.add_theme_font_size_override("font_size", 11)
	ttl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.44))
	hdr.add_child(ttl)

	var hint := Label.new()
	hint.text = "[1–5] Equip • Drag Move • R-Click"
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.80, 0.74, 0.62))
	hdr.add_child(hint)
	_tool_belt_hint_lbl = hint

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)

	_tool_belt_slots.clear()
	for i in range(GameState.TOOL_BELT_SIZE):
		var meta: Dictionary = _BELT_SLOT_META[i]
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(58, 56)
		slot_btn.focus_mode = Control.FOCUS_NONE
		slot_btn.clip_contents = true
		var idx_cap := i
		slot_btn.pressed.connect(func(): _on_tool_belt_slot_activated(idx_cap))
		slot_btn.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
					get_viewport().set_input_as_handled()
					_clear_belt_drag_state()
					_on_tool_belt_slot_right_clicked(idx_cap)
				elif mb.button_index == MOUSE_BUTTON_LEFT:
					if mb.pressed:
						var cur_tid := str(GameState.tool_belt[idx_cap]) if idx_cap < GameState.tool_belt.size() else ""
						if not cur_tid.is_empty() and int(GameState.inventory.get(cur_tid, 0)) > 0:
							_belt_drag_idx = idx_cap
							_belt_drag_hover_idx = idx_cap
							_belt_drag_start_pos = get_viewport().get_mouse_position()
							_belt_drag_moved = false
					else:
						if _belt_drag_idx == idx_cap:
							var was_drag := _belt_drag_moved
							var dst_i := _belt_drag_hover_idx
							_clear_belt_drag_state()
							if was_drag:
								_belt_suppress_click_until_msec = Time.get_ticks_msec() + 180
								get_viewport().set_input_as_handled()
								if dst_i >= 0 and dst_i < GameState.tool_belt_capacity and dst_i != idx_cap:
									GameState.swap_tool_belt_slots(idx_cap, dst_i)
									AudioManager.confirm()
								else:
									_refresh_tool_belt()
			elif ev is InputEventMouseMotion and _belt_drag_idx == idx_cap:
				var mpos := get_viewport().get_mouse_position()
				if not _belt_drag_moved and mpos.distance_to(_belt_drag_start_pos) >= 7.0:
					_belt_drag_moved = true
					_spawn_belt_drag_ghost(idx_cap)
				if _belt_drag_moved:
					if _belt_drag_ghost != null and is_instance_valid(_belt_drag_ghost):
						_belt_drag_ghost.position = mpos - Vector2(28.0, 28.0)
					var prev_h := _belt_drag_hover_idx
					var best_i := idx_cap
					var best_d := 99999.0
					for si in range(mini(GameState.tool_belt_capacity, _tool_belt_slots.size())):
						var sb_btn: Button = _tool_belt_slots[si]["btn"]
						if not sb_btn.visible:
							continue
						var r := sb_btn.get_global_rect()
						if r.has_point(mpos):
							best_i = si
							best_d = 0.0
							break
						var ctr := r.get_center()
						var d := mpos.distance_to(ctr)
						if d < best_d and d < 120.0:
							best_d = d
							best_i = si
					_belt_drag_hover_idx = best_i
					if _belt_drag_hover_idx != prev_h:
						_refresh_tool_belt()
		)
		row.add_child(slot_btn)

		var ov := Control.new()
		ov.set_anchors_preset(Control.PRESET_FULL_RECT)
		ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_btn.add_child(ov)

		var ic := TextureRect.new()
		ic.set_anchors_preset(Control.PRESET_CENTER)
		ic.offset_left = -20; ic.offset_right = 20
		ic.offset_top = -23; ic.offset_bottom = 13
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(ic)

		var plus_lbl := Label.new()
		plus_lbl.text = "+"
		plus_lbl.set_anchors_preset(Control.PRESET_CENTER)
		plus_lbl.offset_left = -14; plus_lbl.offset_right = 14
		plus_lbl.offset_top = -20; plus_lbl.offset_bottom = 8
		plus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		plus_lbl.add_theme_font_size_override("font_size", 20)
		plus_lbl.add_theme_color_override("font_color", Color(0.68, 0.62, 0.50, 0.72))
		plus_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(plus_lbl)

		var key_lbl := Label.new()
		key_lbl.text = str(i + 1)
		key_lbl.position = Vector2(5, 2)
		key_lbl.add_theme_font_size_override("font_size", 10)
		key_lbl.add_theme_color_override("font_color", Color(0.92, 0.84, 0.60))
		key_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.92))
		key_lbl.add_theme_constant_override("outline_size", 2)
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(key_lbl)

		var on_lbl := Label.new()
		on_lbl.text = "ON"
		on_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		on_lbl.offset_left = -26; on_lbl.offset_right = -4
		on_lbl.offset_top = 2; on_lbl.offset_bottom = 15
		on_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		on_lbl.add_theme_font_size_override("font_size", 9)
		on_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.64))
		on_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.14, 0.06, 0.96))
		on_lbl.add_theme_constant_override("outline_size", 2)
		on_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		on_lbl.visible = false
		ov.add_child(on_lbl)

		var tag_lbl := Label.new()
		tag_lbl.text = str(meta["tag"])
		tag_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		tag_lbl.offset_top = -15; tag_lbl.offset_bottom = -2
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_lbl.add_theme_font_size_override("font_size", 9)
		tag_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
		tag_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.92))
		tag_lbl.add_theme_constant_override("outline_size", 2)
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.add_child(tag_lbl)

		_tool_belt_slots.append({
			"btn": slot_btn,
			"icon": ic,
			"plus": plus_lbl,
			"on": on_lbl,
			"tag": tag_lbl,
			"meta": meta,
		})
	_refresh_tool_belt()

func _clear_belt_drag_state() -> void:
	_belt_drag_idx = -1
	_belt_drag_hover_idx = -1
	_belt_drag_moved = false
	if _belt_drag_ghost != null and is_instance_valid(_belt_drag_ghost):
		_belt_drag_ghost.queue_free()
	_belt_drag_ghost = null

func _get_tool_kind_tag(item_id: String) -> String:
	match GameState.get_tool_kind_for_item(item_id):
		"fishing_rod": return "ROD"
		"woodcutting_axe": return "AXE"
		"harvesting_sickle": return "SICKLE"
		"mining_pickaxe": return "PICK"
		"hunting_bow": return "BOW"
		_: return "TOOL"

func _get_tool_kind_subtab(item_id: String) -> String:
	var k := GameState.get_tool_kind_for_item(item_id)
	if k in ["fishing_rod", "woodcutting_axe", "harvesting_sickle", "mining_pickaxe", "hunting_bow"]:
		return k
	return "all"

func _spawn_belt_drag_ghost(slot_idx: int) -> void:
	if _belt_drag_ghost != null and is_instance_valid(_belt_drag_ghost):
		_belt_drag_ghost.queue_free()
	var item_id := str(GameState.tool_belt[slot_idx]) if slot_idx < GameState.tool_belt.size() else ""
	if item_id.is_empty():
		return
	_belt_drag_ghost = PanelContainer.new()
	_belt_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_belt_drag_ghost.z_index = 95
	_belt_drag_ghost.custom_minimum_size = Vector2(56, 54)
	var gsb := _make_panel_style(Color(0.24, 0.20, 0.13, 0.94), Color(1.0, 0.88, 0.40), 9, 2)
	gsb.content_margin_left = 4; gsb.content_margin_right = 4; gsb.content_margin_top = 4; gsb.content_margin_bottom = 4
	_belt_drag_ghost.add_theme_stylebox_override("panel", gsb)
	var gv := VBoxContainer.new()
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gv.add_theme_constant_override("separation", 1)
	gv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_belt_drag_ghost.add_child(gv)
	var gic := TextureRect.new()
	gic.texture = GameState.get_item_icon(item_id)
	gic.custom_minimum_size = Vector2(34, 32)
	gic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gv.add_child(gic)
	var gl := Label.new()
	gl.text = _get_tool_kind_tag(item_id)
	gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gl.add_theme_font_size_override("font_size", 9)
	gl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72))
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gv.add_child(gl)
	add_child(_belt_drag_ghost)
	_belt_drag_ghost.position = get_viewport().get_mouse_position() - Vector2(28.0, 28.0)
	_refresh_tool_belt()

func _refresh_tool_belt() -> void:
	if _tool_belt_panel == null or _tool_belt_slots.is_empty():
		return
	var belt_cap := clampi(GameState.tool_belt_capacity, 0, GameState.TOOL_BELT_SIZE)
	_tool_belt_panel.visible = (not _battle_active) and (belt_cap > 0)
	if belt_cap <= 0:
		return
	var panel_w := maxi(198, belt_cap * 64 + 22)
	_tool_belt_panel.offset_left = -14 - panel_w
	_tool_belt_panel.offset_right = -14
	if _tool_belt_hint_lbl != null and is_instance_valid(_tool_belt_hint_lbl):
		_tool_belt_hint_lbl.text = ("[1–%d] Equip • Drag • R-Click" % belt_cap) if belt_cap >= 4 else ("[1–%d] Equip • Drag" % belt_cap)
	if GameState.show_touch_pad:
		_tool_belt_panel.offset_top = -224
		_tool_belt_panel.offset_bottom = -134
	else:
		_tool_belt_panel.offset_top = -104
		_tool_belt_panel.offset_bottom = -14
	GameState._sanitize_tool_belt(false)
	var kinds_on_belt: Dictionary = {}
	for bi_k in range(mini(belt_cap, GameState.tool_belt.size())):
		var ks := str(GameState.tool_belt[bi_k])
		if not ks.is_empty() and int(GameState.inventory.get(ks, 0)) > 0:
			kinds_on_belt[GameState.get_tool_kind_for_item(ks)] = true
	for i in range(mini(GameState.TOOL_BELT_SIZE, _tool_belt_slots.size())):
		var sd: Dictionary = _tool_belt_slots[i]
		var btn: Button = sd["btn"]
		btn.visible = (i < belt_cap)
		if i >= belt_cap:
			continue
		var ic: TextureRect = sd["icon"]
		var plus: Label = sd["plus"]
		var on_lbl: Label = sd["on"]
		var tag_lbl: Label = sd["tag"]
		var meta: Dictionary = sd["meta"]
		var item_id := str(GameState.tool_belt[i]) if i < GameState.tool_belt.size() else ""
		var has_tool := (not item_id.is_empty()) and int(GameState.inventory.get(item_id, 0)) > 0
		var is_active := has_tool and (GameState.active_tool_id == item_id)
		var is_drag_src := (_belt_drag_moved and _belt_drag_idx == i)
		var is_drop_tgt := (_belt_drag_moved and _belt_drag_hover_idx == i and _belt_drag_idx != i)
		btn.modulate = Color(1.0, 1.0, 1.0, 0.52) if is_drag_src else Color.WHITE

		if has_tool:
			ic.texture = GameState.get_item_icon(item_id)
			ic.visible = true
			plus.visible = false
			on_lbl.visible = is_active
			var imeta: Dictionary = GameState.ITEMS_DB.get(item_id, {})
			var tname := str(imeta.get("name", item_id))
			tag_lbl.text = _get_tool_kind_tag(item_id)
			tag_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_active else Color(0.88, 0.84, 0.72))
			btn.tooltip_text = "%s\nLeft-Click [%d]: %s\nDrag: Move to any slot\nRight-Click: Swap Tool in Bag" % [tname, i + 1, "Stow Tool" if is_active else "Equip Tool"]
			var bg := Color(0.20, 0.42, 0.24, 0.96) if is_active else Color(0.20, 0.16, 0.12, 0.94)
			var brd := Color(0.62, 0.96, 1.0) if is_drop_tgt else (Color(1.0, 0.86, 0.36) if is_active else Color(0.66, 0.54, 0.32))
			var bw := 3 if is_drop_tgt else (2 if is_active else 1)
			var st_n := _make_panel_style(bg.lightened(0.14) if is_drop_tgt else bg, brd, 9, bw)
			st_n.content_margin_left = 0; st_n.content_margin_right = 0; st_n.content_margin_top = 0; st_n.content_margin_bottom = 0
			var st_h := _make_panel_style(bg.lightened(0.12), Color(1.0, 0.90, 0.48), 9, 2)
			st_h.content_margin_left = 0; st_h.content_margin_right = 0; st_h.content_margin_top = 0; st_h.content_margin_bottom = 0
			btn.add_theme_stylebox_override("normal", st_n)
			btn.add_theme_stylebox_override("hover", st_h)
			btn.add_theme_stylebox_override("pressed", st_h)
		else:
			ic.texture = null
			ic.visible = false
			plus.visible = true
			on_lbl.visible = false
			var def_kind := str(meta.get("subtab", ""))
			tag_lbl.text = "OPEN" if kinds_on_belt.has(def_kind) else str(meta["tag"])
			tag_lbl.add_theme_color_override("font_color", Color(0.74, 0.96, 1.0) if is_drop_tgt else Color(0.62, 0.56, 0.46))
			btn.tooltip_text = "Slot %d (Empty)\nDrag any tool here, or click to assign from Bag -> Tools!" % (i + 1)
			var st_e := _make_panel_style(Color(0.22, 0.28, 0.32, 0.92) if is_drop_tgt else Color(0.13, 0.10, 0.08, 0.85), Color(0.62, 0.96, 1.0) if is_drop_tgt else Color(0.42, 0.34, 0.24, 0.80), 9, 3 if is_drop_tgt else 1)
			st_e.content_margin_left = 0; st_e.content_margin_right = 0; st_e.content_margin_top = 0; st_e.content_margin_bottom = 0
			var st_eh := _make_panel_style(Color(0.20, 0.16, 0.11, 0.92), Color(0.84, 0.68, 0.34), 9, 1)
			st_eh.content_margin_left = 0; st_eh.content_margin_right = 0; st_eh.content_margin_top = 0; st_eh.content_margin_bottom = 0
			btn.add_theme_stylebox_override("normal", st_e)
			btn.add_theme_stylebox_override("hover", st_eh)
			btn.add_theme_stylebox_override("pressed", st_eh)

func _on_tool_belt_slot_activated(slot_idx: int) -> void:
	if Time.get_ticks_msec() <= _belt_suppress_click_until_msec:
		return
	if _battle_active:
		return
	if GameState.tool_belt_capacity <= 0 or slot_idx < 0 or slot_idx >= GameState.tool_belt_capacity:
		return
	var meta: Dictionary = _BELT_SLOT_META[clampi(slot_idx, 0, _BELT_SLOT_META.size() - 1)]
	var cur_id := str(GameState.tool_belt[slot_idx]) if slot_idx < GameState.tool_belt.size() else ""
	if cur_id.is_empty() or int(GameState.inventory.get(cur_id, 0)) <= 0:
		AudioManager.confirm()
		open_pack_modal("tools", false, str(meta["subtab"]))
		show_toast("Pick a tool from your Bag and click '+ Tool Belt' to pin it to Slot %d!" % (slot_idx + 1))
		return
	# Cleanly stop any active skill if swapping away from or stowing its tool
	if _fish_active and GameState.get_tool_kind_for_item(cur_id) != "fishing_rod":
		stop_fishing()
	var res := GameState.activate_tool_belt_slot(slot_idx)
	if _fish_active and not GameState.is_fishing_rod_equipped():
		stop_fishing()
	AudioManager.confirm()
	if not bool(res.get("ok", false)):
		return

func _on_tool_belt_slot_right_clicked(slot_idx: int) -> void:
	if _battle_active:
		return
	var cur_id := str(GameState.tool_belt[slot_idx]) if slot_idx < GameState.tool_belt.size() else ""
	var subtab := _get_tool_kind_subtab(cur_id) if not cur_id.is_empty() else str(_BELT_SLOT_META[clampi(slot_idx, 0, _BELT_SLOT_META.size() - 1)]["subtab"])
	AudioManager.confirm()
	open_pack_modal("tools", false, subtab)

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
	_toast_panel.offset_left = -360
	_toast_panel.offset_right = 360
	_toast_panel.offset_top = 92
	_toast_panel.offset_bottom = 198
	_toast_panel.pivot_offset = Vector2(360, 53)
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
	scroll_pad.add_theme_constant_override("margin_left", 86)
	scroll_pad.add_theme_constant_override("margin_right", 86)
	scroll_pad.add_theme_constant_override("margin_top", 18)
	scroll_pad.add_theme_constant_override("margin_bottom", 18)
	scroll_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(scroll_pad)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_toast_label.add_theme_font_size_override("font_size", 19)
	_toast_label.add_theme_color_override("font_color", Color(0.22, 0.12, 0.04))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.98, 0.93, 0.80, 0.72))
	_toast_label.add_theme_constant_override("outline_size", 2)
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
		"woodcutting":
			# Crisp oak-handled steel Woodcutting Axe icon!
			var haft := Color(0.64, 0.40, 0.20)
			var haft_hi := Color(0.80, 0.56, 0.30)
			var head_dk := Color(0.46, 0.52, 0.60)
			var head_lt := Color(0.84, 0.90, 0.96)
			for i in range(5, 22):
				var hx := i
				var hy := 27 - i
				img.set_pixel(hx, hy, haft)
				if hx + 1 < sz:
					img.set_pixel(hx + 1, hy, haft_hi)
				if hy - 1 >= 0:
					img.set_pixel(hx, hy - 1, haft)
			# Bevelled axe head on upper-right of haft
			for y in range(6, 17):
				for x in range(15, 25):
					var dx := float(x - 16)
					var dy := float(y - 10)
					if dx >= -1.0 and dx <= 8.0 and absf(dy - dx * 0.38) <= 2.4 + dx * 0.36:
						var is_edge := (dx >= 5.2 or dy >= 2.2 + dx * 0.28)
						img.set_pixel(x, y, head_lt if is_edge else head_dk)
		"cooking":
			# Warm glowing hearth flame emblem for Cooking!
			var outer_f := Color(0.95, 0.36, 0.10)
			var mid_f := Color(1.0, 0.66, 0.18)
			var core_f := Color(1.0, 0.94, 0.56)
			for y in range(4, 24):
				for x in range(6, 22):
					var ny := (float(y) - 4.0) / 20.0
					var half_w := sin(ny * PI) * 6.8 * (0.42 + ny * 0.68)
					var dx := absf(float(x) - 14.0)
					if dx <= half_w:
						if ny > 0.48 and dx <= half_w * 0.45:
							img.set_pixel(x, y, core_f)
						elif ny > 0.25 and dx <= half_w * 0.72:
							img.set_pixel(x, y, mid_f)
						else:
							img.set_pixel(x, y, outer_f)
		"kindling":
			# Crossed firewood logs with blazing orange-gold campfire flame!
			var bark := Color(0.52, 0.32, 0.16)
			for i in range(6, 23):
				img.set_pixel(i, 24, bark)
				img.set_pixel(i, 25, bark)
				if i >= 9 and i <= 20:
					img.set_pixel(i, 22, Color(0.68, 0.44, 0.22))
			for y in range(6, 23):
				for x in range(8, 21):
					var dx := (float(x) - 14.0) / maxf(1.2, 5.5 * (1.0 - float(22 - y) / 18.0))
					var dy := (float(y) - 15.0) / 8.5
					var d := dx * dx + dy * dy * 0.7
					if d <= 1.0:
						var fcol := Color(1.0, 0.94, 0.46) if (d < 0.35 and y > 13) else (Color(1.0, 0.62, 0.16) if d < 0.72 else Color(0.92, 0.28, 0.10))
						img.set_pixel(x, y, fcol)
		"alchemy":
			# Bubbling emerald-violet round alchemy flask!
			var glass := Color(0.84, 0.94, 1.0)
			var cork := Color(0.68, 0.46, 0.24)
			var liq := Color(0.56, 0.28, 0.96)
			var bub := Color(0.42, 0.96, 0.78)
			for y in range(4, 8):
				for x in range(12, 16): img.set_pixel(x, y, cork)
			for y in range(8, 13):
				for x in range(11, 17): img.set_pixel(x, y, glass)
			for y in range(13, 25):
				for x in range(6, 22):
					var dx := (float(x) - 13.5) / 7.5
					var dy := (float(y) - 19.0) / 5.8
					if dx * dx + dy * dy <= 1.0:
						img.set_pixel(x, y, bub if (y == 16 and (x == 11 or x == 16)) else (liq if y >= 15 else glass))
		"hunting":
			# Curved wooden hunter's bow + notched steel-tipped arrow!
			var bow_w := Color(0.76, 0.54, 0.28)
			var str_c := Color(0.92, 0.90, 0.84)
			var tip_c := Color(0.84, 0.90, 0.98)
			for y in range(5, 23):
				var t := (float(y) - 14.0) / 9.0
				var bx := int(round(10.0 + (1.0 - t * t) * 7.5))
				img.set_pixel(bx, y, bow_w)
				if bx + 1 < sz: img.set_pixel(bx + 1, y, bow_w)
				img.set_pixel(10, y, str_c)
			for x in range(6, 23):
				img.set_pixel(x, 14, Color(0.86, 0.72, 0.46))
			img.set_pixel(22, 13, tip_c); img.set_pixel(23, 14, tip_c); img.set_pixel(22, 15, tip_c)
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
	_xp_tracker_panel.position = Vector2(16, 86)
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
	if is_item_drop:
		AudioManager.pickup()
	else:
		AudioManager.blip()

func _play_levelup_fanfare() -> void:
	AudioManager.skill_level_up()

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
func _on_local_skill_xp_gained(skill_id: String, amount: int, item_id: String, item_qty: int = 1) -> void:
	if amount <= 0 or _xp_float_layer == null:
		return
	_xp_combo_timer = 3.2
	_xp_combo_steps += 1
	_play_xp_chime(not item_id.is_empty())

	var head_s := _get_local_head_screen_pos()
	var stagger_y := float(_xp_stagger_count % 3) * 28.0
	_xp_stagger_count += 1

	# 1. Floating Overhead "[Skill Icon] +28 XP" badge right over the local player's head!
	var xp_color := Color(0.54, 1.0, 0.46) if skill_id == "harvesting" else (Color(0.52, 0.90, 1.0) if skill_id == "fishing" else (Color(0.72, 0.98, 0.44) if skill_id == "woodcutting" else (Color(1.0, 0.56, 0.20) if skill_id == "kindling" else (Color(0.74, 0.46, 1.0) if skill_id == "alchemy" else (Color(0.86, 0.66, 0.34) if skill_id == "hunting" else (Color(1.0, 0.68, 0.28) if skill_id == "cooking" else Color(1.0, 0.86, 0.40)))))))
	_spawn_local_overhead_pop(
		head_s + Vector2(0.0, -14.0 - stagger_y),
		_get_skill_icon(skill_id),
		"+%d XP" % amount,
		xp_color,
		19
	)

	# 2. Paired Item Loot Pop ("[Apple/Fish/Log Icon] +1/+2 Item") slightly offset!
	if not item_id.is_empty() and GameState.ITEMS_DB.has(item_id):
		var item_name: String = str(GameState.ITEMS_DB[item_id]["name"])
		_spawn_local_overhead_pop(
			head_s + Vector2(18.0, 14.0 - stagger_y),
			GameState.get_item_icon(item_id),
			"+%d %s" % [maxi(1, item_qty), item_name],
			Color(1.0, 0.94, 0.62),
			15
		)

	# 3. Update & show Auto-Hiding OSRS-style Mini Skill XP Tracker!
	_show_mini_xp_tracker(skill_id)

func show_item_received(item_id: String, qty: int = 1, toast_msg: String = "") -> void:
	if not item_id.is_empty() and GameState.ITEMS_DB.has(item_id):
		AudioManager.item_received()
		var item_name: String = str(GameState.ITEMS_DB[item_id]["name"])
		if _xp_float_layer != null:
			var head_s := _get_local_head_screen_pos()
			_spawn_local_overhead_pop(
				head_s + Vector2(0.0, -16.0),
				GameState.get_item_icon(item_id),
				"Received %d× %s" % [maxi(1, qty), item_name],
				Color(1.0, 0.94, 0.62),
				17
			)
		show_toast(toast_msg if not toast_msg.is_empty() else "Received %d× %s!" % [maxi(1, qty), item_name])
	elif not toast_msg.is_empty():
		show_toast(toast_msg)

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

func show_overhead_loot(item_id: String, qty: int = 1, prefix: String = "") -> void:
	if _xp_float_layer == null or item_id.is_empty() or not GameState.ITEMS_DB.has(item_id):
		return
	var head_s := _get_local_head_screen_pos()
	var item_name: String = str(GameState.ITEMS_DB[item_id]["name"])
	var txt := "%s+%d %s" % [prefix, maxi(1, qty), item_name]
	_spawn_local_overhead_pop(head_s + Vector2(0.0, -42.0), GameState.get_item_icon(item_id), txt, Color(1.0, 0.90, 0.42), 15)

func show_overhead_note(text_str: String, text_col: Color = Color(0.95, 0.90, 0.78)) -> void:
	if _xp_float_layer == null or text_str.is_empty():
		return
	var head_s := _get_local_head_screen_pos()
	_spawn_local_overhead_pop(head_s + Vector2(0.0, -30.0), null, text_str, text_col, 15)

func _spawn_levelup_overhead_banner(screen_center: Vector2, icon_tex: Texture2D, skill_name: String, new_level: int) -> void:
	if _xp_float_layer == null:
		return
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.05, 0.88)
	sb.border_color = Color(1.0, 0.86, 0.34, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.95, 0.72, 0.16, 0.45)
	sb.shadow_size = 10
	banner.add_theme_stylebox_override("panel", sb)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(row)

	if icon_tex != null:
		var ic := TextureRect.new()
		ic.texture = icon_tex
		ic.custom_minimum_size = Vector2(28, 28)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ic)

	var text_str := "★  %s LV. %d!  ★" % [skill_name.to_upper(), new_level]
	var lbl := Label.new()
	lbl.text = text_str
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56))
	lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.01, 0.98))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)

	_xp_float_layer.add_child(banner)
	var min_sz := banner.get_combined_minimum_size()
	var est_w := maxf(min_sz.x, float(text_str.length()) * 13.0 + 58.0)
	var est_h := maxf(min_sz.y, 40.0)
	banner.position = Vector2(screen_center.x - est_w * 0.5, screen_center.y - est_h * 0.5)
	banner.pivot_offset = Vector2(est_w * 0.5, est_h * 0.5)
	banner.scale = Vector2(0.55, 0.55)
	banner.modulate.a = 0.0

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(banner, "modulate:a", 1.0, 0.18)
	tw.tween_property(banner, "scale", Vector2(1.14, 1.14), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.22).set_delay(0.22)
	tw.tween_property(banner, "position:y", banner.position.y - 68.0, 2.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "modulate:a", 0.0, 0.65).set_delay(2.05)
	tw.chain().tween_callback(banner.queue_free)

func _show_mini_xp_tracker(skill_id: String) -> void:
	if _xp_tracker_panel == null or not GameState.skills.has(skill_id):
		return
	var sk: Dictionary = GameState.skills[skill_id]
	var lvl: int = int(sk["level"])
	var xp: int = int(sk["xp"])
	var cur_base := GameState.xp_for_level(lvl)
	var next_req := GameState.xp_for_level(mini(99, lvl + 1))
	var span := maxf(1.0, float(next_req - cur_base))
	var pct := 100.0 if lvl >= 99 else clampf(float(xp - cur_base) / span * 100.0, 0.0, 100.0)
	var rem := 0 if lvl >= 99 else maxi(0, next_req - xp)

	var bar_col := Color(0.32, 0.84, 0.36) if skill_id == "harvesting" else (Color(0.32, 0.76, 0.96) if skill_id == "fishing" else (Color(0.42, 0.84, 0.38) if skill_id == "woodcutting" else (Color(0.98, 0.42, 0.14) if skill_id == "kindling" else (Color(0.68, 0.34, 0.94) if skill_id == "alchemy" else (Color(0.78, 0.54, 0.24) if skill_id == "hunting" else (Color(0.96, 0.58, 0.18) if skill_id == "cooking" else Color(0.94, 0.72, 0.28)))))))
	var base_y := 86.0
	if _food_buff_panel != null and _food_buff_panel.visible:
		base_y += 40.0
	_xp_tracker_panel.position.y = base_y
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
	_modal_dim.offset_top = 0
	_modal_dim.color = Color(0.04, 0.03, 0.02, 0.44)
	_modal_dim.visible = false
	_modal_dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _window_panel.visible and not _battle_active:
				close_all_modals(true)
	)
	add_child(_modal_dim)

func _set_modal_open(open: bool) -> void:
	_any_modal_open = open
	_modal_dim.visible = open
	if _top_tab_dock != null and is_instance_valid(_top_tab_dock) and _modal_dim != null and is_instance_valid(_modal_dim):
		var keep_tabs_clickable := open and _window_panel != null and _window_panel.visible and not (_dialogue_box != null and _dialogue_box.visible)
		if keep_tabs_clickable:
			move_child(_top_tab_dock, _modal_dim.get_index() + 1)
		else:
			move_child(_top_tab_dock, 0)
	if open:
		_prompt_panel.visible = false
	modal_state_changed.emit(open)

func close_all_modals(keep_fishing: bool = true) -> void:
	_clear_party_drag_state()
	_clear_belt_drag_state()
	_close_wildkin_picker()
	if _hunt_aim_active:
		close_hunting_aim_bar(true)
	var was_battle := _battle_active
	var was_fishing := _fish_active
	var was_book := (_book_overlay != null and _book_overlay.visible)
	_dialogue_box.visible = false
	_window_panel.visible = false
	_active_window_kind = ""
	if _hunt_loot_panel != null:
		_hunt_loot_panel.visible = false
	if _book_overlay != null:
		_book_overlay.visible = false
	if _world_map_overlay != null:
		_world_map_overlay.visible = false
	_book_flipping = false
	close_tool_preview_modal()
	if _battle_wayfarer_box != null:
		_battle_wayfarer_box.visible = false
	_hunt_loot_bag_id = ""
	_open_cooking_fire_id = ""
	_levelup_panel.visible = false
	if not keep_fishing:
		_fish_panel.visible = false
		_fish_active = false
		_fish_spot_id = ""
		_fish_pending_wildkin = {}
		if _fish_catch_card != null:
			_fish_catch_card.visible = false
		if _toast_panel != null:
			_toast_panel.offset_top = 92
			_toast_panel.offset_bottom = 198
	_battle_panel.visible = false
	_battle_active = false
	if _battle_vfx_overlay != null:
		_battle_vfx_overlay.clear_all()
	if was_fishing and not keep_fishing:
		fishing_state_changed.emit(false, "idle", false)
	if was_battle:
		AudioManager.resume_overworld_music()
		if _local_player != null and is_instance_valid(_local_player) and _local_player.has_method("start_encounter_grace"):
			_local_player.start_encounter_grace(3.2)
		_refresh_tool_belt()
		_refresh_skills_dock()
		_refresh_backpack_dock()
		_refresh_quest_tracker_hud()
		_refresh_food_buff_pill()
	_set_modal_open(false)
	if _dlg_on_close.is_valid():
		var cb_close := _dlg_on_close
		_dlg_on_close = Callable()
		cb_close.call()
	if was_book and _book_on_close.is_valid():
		var b_close := _book_on_close
		_book_on_close = Callable()
		b_close.call()

# ==============================================================================
# DIALOGUE MODAL
# ==============================================================================
func _build_dialogue_box() -> void:
	_dialogue_box = PanelContainer.new()
	_dialogue_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dialogue_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_dialogue_box.offset_left = -410
	_dialogue_box.offset_right = 410
	_dialogue_box.offset_top = -232
	_dialogue_box.offset_bottom = -42
	_dialogue_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.95, 0.90, 0.78, 0.98), Color(0.54, 0.36, 0.16), 14, 3))
	_dialogue_box.visible = false
	add_child(_dialogue_box)

	var h := HBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 14)
	_dialogue_box.add_child(h)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.custom_minimum_size = Vector2(96, 120)
	_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_dlg_portrait)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	h.add_child(v)

	_dlg_speaker = Label.new()
	_dlg_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_speaker.add_theme_font_size_override("font_size", 20)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.38, 0.20, 0.07))
	v.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.custom_minimum_size = Vector2(220.0, 44.0)
	_dlg_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_text.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_dlg_text.add_theme_font_size_override("font_size", 16)
	_dlg_text.add_theme_color_override("font_color", Color(0.18, 0.13, 0.08))
	v.add_child(_dlg_text)

	_dlg_hint = Label.new()
	_dlg_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_hint.add_theme_font_size_override("font_size", 12)
	_dlg_hint.add_theme_color_override("font_color", Color(0.46, 0.34, 0.20, 0.85))
	v.add_child(_dlg_hint)

	_dlg_actions = VBoxContainer.new()
	_dlg_actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dlg_actions.add_theme_constant_override("separation", 6)
	v.add_child(_dlg_actions)

func open_dialogue(speaker: String, pages: Array, portrait_path: String = "", buttons: Array = [], on_close: Callable = Callable()) -> void:
	_dlg_on_close = Callable()
	close_all_modals(false)
	_dlg_speaker.text = speaker
	_dlg_pages.clear()
	for pg in pages:
		_dlg_pages.append(str(pg))
	_dlg_page_idx = 0
	_dlg_buttons.clear()
	for b in buttons:
		if b is Dictionary:
			_dlg_buttons.append(b)
	_dlg_on_close = on_close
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
			for row_c in _dlg_actions.get_children():
				if row_c is Button and (row_c as Button).get_global_rect().has_point(mb.position):
					return
				for child in row_c.get_children():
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
		_dlg_actions.remove_child(c)
		c.queue_free()

	var vp_w := get_viewport().get_visible_rect().size.x if get_viewport() != null else 1280.0
	var dlg_w := clampf(vp_w - 48.0, 320.0, 860.0)
	var avail_btn_w := dlg_w - (142.0 if _dlg_portrait.visible else 40.0)
	_dlg_text.custom_minimum_size = Vector2(avail_btn_w, 44.0)
	_dlg_text.size.x = avail_btn_w

	var all_btns: Array[Button] = []
	if _dlg_page_idx < _dlg_pages.size() - 1:
		_dlg_hint.text = "Click anywhere to continue... (%d/%d)" % [_dlg_page_idx + 1, _dlg_pages.size()]
		var nxt := _make_btn("Continue ->", Color(0.24, 0.42, 0.24))
		nxt.pressed.connect(func():
			_dlg_page_idx += 1
			_render_dialogue_page()
		)
		all_btns.append(nxt)
	else:
		_dlg_hint.text = "Click anywhere to close"
		for bdef in _dlg_buttons:
			var cb: Callable = bdef["callback"]
			var btn := _make_btn(str(bdef["label"]), bdef.get("color", Color(0.24, 0.42, 0.24)))
			btn.pressed.connect(func():
				_dlg_on_close = Callable()
				close_all_modals()
				cb.call()
			)
			all_btns.append(btn)
		var done_btn := _make_btn("Close", Color(0.36, 0.22, 0.16))
		done_btn.pressed.connect(func(): close_all_modals(true))
		all_btns.append(done_btn)

	# Wrap buttons cleanly into horizontal rows that NEVER exceed the dialogue box width!
	var cur_row := HBoxContainer.new()
	cur_row.alignment = BoxContainer.ALIGNMENT_END
	cur_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cur_row.add_theme_constant_override("separation", 8)
	_dlg_actions.add_child(cur_row)
	var cur_row_w := 0.0
	for b in all_btns:
		var est_w := maxf(76.0, float(b.text.length()) * 7.6 + 26.0)
		if cur_row.get_child_count() > 0 and (cur_row_w + est_w + 8.0) > avail_btn_w:
			cur_row = HBoxContainer.new()
			cur_row.alignment = BoxContainer.ALIGNMENT_END
			cur_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cur_row.add_theme_constant_override("separation", 8)
			_dlg_actions.add_child(cur_row)
			cur_row_w = 0.0
		cur_row.add_child(b)
		cur_row_w += est_w + 8.0
	_fit_hud_to_viewport()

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
	close_b.pressed.connect(func(): close_all_modals(true))
	header.add_child(close_b)

	_window_scroll = ScrollContainer.new()
	_window_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(_window_scroll)

	_window_body = VBoxContainer.new()
	_window_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_window_body.add_theme_constant_override("separation", 8)
	_window_scroll.add_child(_window_body)

func _open_window(title: String, kind: String = "", silent: bool = false, keep_fishing: bool = true) -> void:
	close_all_modals(keep_fishing)
	if not silent:
		AudioManager.blip()
	_active_window_kind = kind
	_window_title.text = ("%s   •   [Fishing Active]" % title) if (_fish_active and keep_fishing) else title
	for c in _window_body.get_children():
		c.queue_free()
	_window_panel.visible = true
	_set_modal_open(true)

func _load_book_font(res_path: String) -> Font:
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var ff := FontFile.new()
		if ff.load_dynamic_font(abs_p) == OK:
			return ff
	if ResourceLoader.exists(res_path):
		var rf := load(res_path) as Font
		if rf != null:
			return rf
	return null

func _build_book_reader_overlay() -> void:
	_font_antique_title = _load_book_font("res://assets/fonts/antique_serif.ttf")
	_font_handwritten = _load_book_font("res://assets/fonts/handwritten_ink.ttf")
	_font_handwritten_bold = _load_book_font("res://assets/fonts/handwritten_ink_bold.ttf")

	_book_overlay = Control.new()
	_book_overlay.name = "AnimatedBookReader"
	_book_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_book_overlay.visible = false
	_book_overlay.z_index = 45
	add_child(_book_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.01, 0.72)
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_all_modals(true)
	)
	_book_overlay.add_child(dim)

	# =========================================================================
	# STAGE 1: CLOSED HAND-PAINTED ANTIQUE LEATHER COVER (CLICK TO OPEN!)
	# =========================================================================
	_book_cover_root = Control.new()
	_book_cover_root.set_anchors_preset(Control.PRESET_CENTER)
	_book_cover_root.offset_left = -224; _book_cover_root.offset_right = 224
	_book_cover_root.offset_top = -298; _book_cover_root.offset_bottom = 298
	_book_cover_root.pivot_offset = Vector2(224.0, 298.0)
	_book_cover_root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_book_cover_root.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_open_book_from_cover()
	)
	_book_overlay.add_child(_book_cover_root)

	_book_cover_img = TextureRect.new()
	_book_cover_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	_book_cover_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_book_cover_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_book_cover_img.texture = GameState.load_crisp_tex("res://assets/ui/book-cover-antique.png")
	_book_cover_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_cover_root.add_child(_book_cover_img)

	# Embossed gold-leaf title dead-centered inside the cover's recessed upper cartouche!
	_book_cover_title = Label.new()
	_book_cover_title.position = Vector2(122, 148)
	_book_cover_title.size = Vector2(204, 100)
	_book_cover_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_book_cover_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_book_cover_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	if _font_antique_title != null:
		_book_cover_title.add_theme_font_override("font", _font_antique_title)
		_book_cover_title.add_theme_font_size_override("font_size", 25)
	else:
		_book_cover_title.add_theme_font_size_override("font_size", 19)
	_book_cover_title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50))
	_book_cover_title.add_theme_color_override("font_shadow_color", Color(0.14, 0.07, 0.02, 0.85))
	_book_cover_title.add_theme_constant_override("shadow_offset_x", 1)
	_book_cover_title.add_theme_constant_override("shadow_offset_y", 2)
	_book_cover_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_cover_root.add_child(_book_cover_title)

	_book_cover_cat = Label.new()
	_book_cover_cat.position = Vector2(106, 286)
	_book_cover_cat.size = Vector2(236, 36)
	_book_cover_cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_handwritten != null:
		_book_cover_cat.add_theme_font_override("font", _font_handwritten)
	_book_cover_cat.add_theme_font_size_override("font_size", 14)
	_book_cover_cat.add_theme_color_override("font_color", Color(0.94, 0.82, 0.56, 0.90))
	_book_cover_cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_cover_root.add_child(_book_cover_cat)

	_book_cover_author = Label.new()
	_book_cover_author.position = Vector2(100, 336)
	_book_cover_author.size = Vector2(248, 56)
	_book_cover_author.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_book_cover_author.autowrap_mode = TextServer.AUTOWRAP_WORD
	if _font_handwritten_bold != null:
		_book_cover_author.add_theme_font_override("font", _font_handwritten_bold)
	_book_cover_author.add_theme_font_size_override("font_size", 15)
	_book_cover_author.add_theme_color_override("font_color", Color(0.96, 0.85, 0.60))
	_book_cover_author.add_theme_color_override("font_shadow_color", Color(0.12, 0.06, 0.02, 0.80))
	_book_cover_author.add_theme_constant_override("shadow_offset_y", 1)
	_book_cover_author.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_cover_root.add_child(_book_cover_author)

	_book_cover_hint = Label.new()
	_book_cover_hint.position = Vector2(76, 468)
	_book_cover_hint.size = Vector2(296, 34)
	_book_cover_hint.text = "✦ Click Book Cover to Open ✦"
	_book_cover_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_handwritten_bold != null:
		_book_cover_hint.add_theme_font_override("font", _font_handwritten_bold)
	_book_cover_hint.add_theme_font_size_override("font_size", 14)
	_book_cover_hint.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	_book_cover_hint.add_theme_color_override("font_shadow_color", Color(0.10, 0.05, 0.01, 0.90))
	_book_cover_hint.add_theme_constant_override("shadow_offset_y", 1)
	_book_cover_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_cover_root.add_child(_book_cover_hint)

	# =========================================================================
	# STAGE 2: OPEN HAND-PAINTED AGED PARCHMENT BOOK (HANDWRITTEN QUILL INK!)
	# =========================================================================
	_book_open_root = Control.new()
	_book_open_root.set_anchors_preset(Control.PRESET_CENTER)
	_book_open_root.offset_left = -480; _book_open_root.offset_right = 480
	_book_open_root.offset_top = -270; _book_open_root.offset_bottom = 322
	_book_open_root.pivot_offset = Vector2(480.0, 296.0)
	_book_open_root.visible = false
	_book_overlay.add_child(_book_open_root)
	_book_frame = _book_open_root

	var open_img := TextureRect.new()
	open_img.position = Vector2(0, 14)
	open_img.size = Vector2(960, 567)
	open_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	open_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	open_img.texture = GameState.load_crisp_tex("res://assets/ui/book-open-parchment.png")
	open_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_open_root.add_child(open_img)

	# Discreet floating book title cleanly centered above the open book (zero overlap with top HUD bar!)
	_book_title_lbl = Label.new()
	_book_title_lbl.position = Vector2(180, -24)
	_book_title_lbl.size = Vector2(600, 34)
	_book_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_antique_title != null:
		_book_title_lbl.add_theme_font_override("font", _font_antique_title)
		_book_title_lbl.add_theme_font_size_override("font_size", 26)
	else:
		_book_title_lbl.add_theme_font_size_override("font_size", 19)
	_book_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.91, 0.62))
	_book_title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	_book_title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_book_open_root.add_child(_book_title_lbl)

	_book_author_lbl = Label.new()
	_book_author_lbl.visible = false
	_book_open_root.add_child(_book_author_lbl)

	var close_b := _make_btn("Close Book [Esc]", Color(0.36, 0.16, 0.10, 0.94), Color(0.92, 0.76, 0.42))
	close_b.position = Vector2(798, -22)
	close_b.size = Vector2(142, 32)
	close_b.add_theme_font_size_override("font_size", 12)
	close_b.pressed.connect(func():
		AudioManager.confirm()
		close_all_modals(true)
	)
	_book_open_root.add_child(close_b)

	# Clickable Left & Right Parchment Page Areas (placed cleanly inside the painted corner flourishes!)
	var spread_host := Control.new()
	spread_host.position = Vector2(96, 62)
	spread_host.size = Vector2(768, 444)
	spread_host.clip_contents = true
	_book_open_root.add_child(spread_host)

	var page_rects: Array[Rect2] = [
		Rect2(16, 18, 336, 412),  # Left Parchment Page (clear of corner flourishes!)
		Rect2(416, 18, 336, 412), # Right Parchment Page (clear of corner flourishes!)
	]
	for side_i: int in range(2):
		var pr: Rect2 = page_rects[side_i]
		var pg_hit := Control.new()
		pg_hit.position = pr.position
		pg_hit.size = pr.size
		pg_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var dir_step: int = -1 if side_i == 0 else 1
		pg_hit.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					_turn_book_page(dir_step)
		)
		spread_host.add_child(pg_hit)

		var pv := VBoxContainer.new()
		pv.set_anchors_preset(Control.PRESET_FULL_RECT)
		pv.add_theme_constant_override("separation", 8)
		pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pg_hit.add_child(pv)

		var body_l := Label.new()
		body_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		body_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if _font_handwritten != null:
			body_l.add_theme_font_override("font", _font_handwritten)
			body_l.add_theme_font_size_override("font_size", 16)
		else:
			body_l.add_theme_font_size_override("font_size", 15)
		body_l.add_theme_constant_override("line_spacing", 4)
		body_l.add_theme_color_override("font_color", Color(0.22, 0.14, 0.08, 0.94))
		body_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pv.add_child(body_l)

		var foot_l := Label.new()
		foot_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if _font_handwritten != null:
			foot_l.add_theme_font_override("font", _font_handwritten)
		foot_l.add_theme_font_size_override("font_size", 12)
		foot_l.add_theme_color_override("font_color", Color(0.42, 0.28, 0.16, 0.90))
		foot_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pv.add_child(foot_l)

		if side_i == 0:
			_book_left_lbl = body_l
			_book_left_pg = foot_l
		else:
			_book_right_lbl = body_l
			_book_right_pg = foot_l

	# Animated Aged-Parchment Turning Page Leaf!
	_book_flip_leaf = Panel.new()
	_book_flip_leaf.visible = false
	_book_flip_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var leaf_sb := StyleBoxFlat.new()
	leaf_sb.bg_color = Color(0.93, 0.86, 0.70, 0.96)
	leaf_sb.border_color = Color(0.52, 0.36, 0.18, 0.80)
	leaf_sb.border_width_left = 2; leaf_sb.border_width_right = 2
	leaf_sb.border_width_top = 1; leaf_sb.border_width_bottom = 1
	leaf_sb.shadow_color = Color(0.10, 0.06, 0.02, 0.42)
	leaf_sb.shadow_size = 14
	_book_flip_leaf.add_theme_stylebox_override("panel", leaf_sb)
	spread_host.add_child(_book_flip_leaf)

	var hint_row := Label.new()
	hint_row.position = Vector2(120, 580)
	hint_row.size = Vector2(720, 26)
	hint_row.text = "◀ Click Left Page to Turn Back (or Close to Cover)     •     Click Right Page to Turn Forward ▶"
	hint_row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_handwritten != null:
		hint_row.add_theme_font_override("font", _font_handwritten)
	hint_row.add_theme_font_size_override("font_size", 13)
	hint_row.add_theme_color_override("font_color", Color(0.92, 0.84, 0.64))
	hint_row.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	hint_row.add_theme_constant_override("shadow_offset_y", 1)
	_book_open_root.add_child(hint_row)

	# =========================================================================
	# STAGE 2B: OPEN SINGLE-SHEET HANDWRITTEN LETTER ON AGED PARCHMENT!
	# =========================================================================
	_letter_open_root = Control.new()
	_letter_open_root.set_anchors_preset(Control.PRESET_CENTER)
	_letter_open_root.offset_left = -255; _letter_open_root.offset_right = 255
	_letter_open_root.offset_top = -258; _letter_open_root.offset_bottom = 342
	_letter_open_root.pivot_offset = Vector2(255.0, 300.0)
	_letter_open_root.visible = false
	_book_overlay.add_child(_letter_open_root)

	_letter_title_lbl = Label.new()
	_letter_title_lbl.position = Vector2(30, -14)
	_letter_title_lbl.size = Vector2(316, 30)
	_letter_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if _font_antique_title != null:
		_letter_title_lbl.add_theme_font_override("font", _font_antique_title)
		_letter_title_lbl.add_theme_font_size_override("font_size", 21)
	else:
		_letter_title_lbl.add_theme_font_size_override("font_size", 18)
	_letter_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.91, 0.62))
	_letter_title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	_letter_title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_letter_open_root.add_child(_letter_title_lbl)

	var l_close := _make_btn("Close Letter [Esc]", Color(0.36, 0.16, 0.10, 0.94), Color(0.92, 0.76, 0.42))
	l_close.position = Vector2(342, -16)
	l_close.size = Vector2(142, 30)
	l_close.add_theme_font_size_override("font_size", 12)
	l_close.pressed.connect(func():
		AudioManager.confirm()
		close_all_modals(true)
	)
	_letter_open_root.add_child(l_close)

	_letter_sheet_box = Control.new()
	_letter_sheet_box.position = Vector2(32, 20)
	_letter_sheet_box.size = Vector2(446, 560)
	_letter_sheet_box.pivot_offset = Vector2(223.0, 280.0)
	_letter_open_root.add_child(_letter_sheet_box)

	var l_img := TextureRect.new()
	l_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	l_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	l_img.texture = GameState.load_crisp_tex("res://assets/ui/letter-parchment-sheet.png")
	l_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter_sheet_box.add_child(l_img)

	# Clickable Left/Right halves of the letter sheet to flip smoothly through separate handwritten pages!
	for side_l: int in range(2):
		var hit_l := Control.new()
		hit_l.position = Vector2(0.0 if side_l == 0 else 223.0, 0.0)
		hit_l.size = Vector2(223.0, 560.0)
		hit_l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var step_l: int = -1 if side_l == 0 else 1
		hit_l.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					_turn_book_page(step_l)
		)
		_letter_sheet_box.add_child(hit_l)

	_letter_body_lbl = Label.new()
	_letter_body_lbl.position = Vector2(54, 66)
	_letter_body_lbl.size = Vector2(338, 424)
	_letter_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	if _font_handwritten != null:
		_letter_body_lbl.add_theme_font_override("font", _font_handwritten)
		_letter_body_lbl.add_theme_font_size_override("font_size", 14)
	else:
		_letter_body_lbl.add_theme_font_size_override("font_size", 13)
	_letter_body_lbl.add_theme_constant_override("line_spacing", 3)
	_letter_body_lbl.add_theme_color_override("font_color", Color(0.22, 0.13, 0.06, 0.96))
	_letter_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter_sheet_box.add_child(_letter_body_lbl)

	var l_foot := HBoxContainer.new()
	l_foot.position = Vector2(52, 508)
	l_foot.size = Vector2(292, 26)
	l_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter_sheet_box.add_child(l_foot)

	_letter_prev_lbl = Label.new()
	_letter_prev_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_letter_prev_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if _font_handwritten_bold != null:
		_letter_prev_lbl.add_theme_font_override("font", _font_handwritten_bold)
	_letter_prev_lbl.add_theme_font_size_override("font_size", 12)
	_letter_prev_lbl.add_theme_color_override("font_color", Color(0.42, 0.26, 0.12, 0.92))
	_letter_prev_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l_foot.add_child(_letter_prev_lbl)

	_letter_pg_lbl = Label.new()
	_letter_pg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_letter_pg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_handwritten != null:
		_letter_pg_lbl.add_theme_font_override("font", _font_handwritten)
	_letter_pg_lbl.add_theme_font_size_override("font_size", 12)
	_letter_pg_lbl.add_theme_color_override("font_color", Color(0.38, 0.24, 0.12, 0.90))
	_letter_pg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l_foot.add_child(_letter_pg_lbl)

	_letter_next_lbl = Label.new()
	_letter_next_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_letter_next_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _font_handwritten_bold != null:
		_letter_next_lbl.add_theme_font_override("font", _font_handwritten_bold)
	_letter_next_lbl.add_theme_font_size_override("font_size", 12)
	_letter_next_lbl.add_theme_color_override("font_color", Color(0.42, 0.26, 0.12, 0.92))
	_letter_next_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l_foot.add_child(_letter_next_lbl)

	var l_hint := Label.new()
	l_hint.position = Vector2(0, 584)
	l_hint.size = Vector2(510, 24)
	l_hint.text = "◀ Click Left Side for Previous Page   •   Click Right Side for Next Page ▶"
	l_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_handwritten != null:
		l_hint.add_theme_font_override("font", _font_handwritten)
	l_hint.add_theme_font_size_override("font_size", 13)
	l_hint.add_theme_color_override("font_color", Color(0.94, 0.86, 0.66))
	l_hint.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	l_hint.add_theme_constant_override("shadow_offset_y", 1)
	l_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_letter_open_root.add_child(l_hint)

func open_book_reader(book_id: String, start_spread: int = 0, open_immediately: bool = false, on_close: Callable = Callable()) -> void:
	var bdef: Dictionary = GameState.BOOKS_DB.get(book_id, {})
	if bdef.is_empty() or _book_overlay == null:
		return
	GameState.unlock_book(book_id)
	_book_on_close = Callable()
	close_all_modals(true)
	_book_on_close = on_close
	_book_id = book_id
	_book_spread_idx = maxi(0, start_spread)
	_book_flipping = false
	var title_s := str(bdef.get("title", "Solara Tome"))
	var author_s := str(bdef.get("author", "Unknown"))
	var cat_s := str(bdef.get("category", "Solara Lore"))
	_book_title_lbl.text = "%s   —   by %s" % [title_s, author_s]
	_book_author_lbl.text = "%s  —  By %s" % [cat_s, author_s]
	_book_cover_title.text = title_s
	_book_cover_cat.text = "— %s —" % cat_s
	_book_cover_author.text = "Written by\n%s" % author_s
	# Match each book's distinct antique cover binding OR folded wax-sealed handwritten letter!
	var cstyle := str(bdef.get("cover_style", "red"))
	_book_is_letter = (cstyle == "letter")
	var cov_path := "res://assets/ui/book-cover-antique.png"
	if _book_is_letter:
		cov_path = "res://assets/ui/letter-envelope-sealed.png"
	elif cstyle == "emerald":
		cov_path = "res://assets/ui/book-cover-emerald.png"
	elif cstyle == "sapphire":
		cov_path = "res://assets/ui/book-cover-sapphire.png"
	elif cstyle == "vellum":
		cov_path = "res://assets/ui/book-cover-vellum.png"
	if _book_cover_img != null:
		var ctex := GameState.load_crisp_tex(cov_path)
		if ctex != null:
			_book_cover_img.texture = ctex
	if _letter_title_lbl != null:
		_letter_title_lbl.text = title_s
	if _book_is_letter:
		_book_cover_root.offset_left = -320; _book_cover_root.offset_right = 320
		_book_cover_root.offset_top = -208; _book_cover_root.offset_bottom = 208
		_book_cover_root.pivot_offset = Vector2(320.0, 208.0)
		_book_cover_title.position = Vector2(140, 44)
		_book_cover_title.size = Vector2(360, 74)
		_book_cover_cat.visible = false
		_book_cover_author.position = Vector2(170, 314)
		_book_cover_author.size = Vector2(300, 44)
		_book_cover_author.text = "— From %s —" % author_s
		if _book_cover_hint != null:
			_book_cover_hint.position = Vector2(140, 428)
			_book_cover_hint.size = Vector2(360, 32)
			_book_cover_hint.text = "✦ Click Wax Seal to Open Letter ✦"
	else:
		_book_cover_root.offset_left = -224; _book_cover_root.offset_right = 224
		_book_cover_root.offset_top = -298; _book_cover_root.offset_bottom = 298
		_book_cover_root.pivot_offset = Vector2(224.0, 298.0)
		_book_cover_title.position = Vector2(122, 148)
		_book_cover_title.size = Vector2(204, 100)
		_book_cover_cat.visible = true
		_book_cover_cat.position = Vector2(106, 286)
		_book_cover_cat.size = Vector2(236, 36)
		_book_cover_author.position = Vector2(100, 336)
		_book_cover_author.size = Vector2(248, 56)
		if _book_cover_hint != null:
			_book_cover_hint.position = Vector2(76, 468)
			_book_cover_hint.size = Vector2(296, 34)
			_book_cover_hint.text = "✦ Click Book Cover to Open ✦"
	var is_light_cov := (cstyle == "vellum" or _book_is_letter)
	_book_cover_title.add_theme_color_override("font_color", Color(0.24, 0.14, 0.06) if is_light_cov else Color(0.98, 0.88, 0.54))
	_book_cover_title.add_theme_color_override("font_shadow_color", Color(0.96, 0.90, 0.78, 0.55) if is_light_cov else Color(0.10, 0.05, 0.01, 0.90))
	_book_cover_cat.add_theme_color_override("font_color", Color(0.36, 0.22, 0.10, 0.95) if is_light_cov else Color(0.94, 0.82, 0.56, 0.92))
	_book_cover_author.add_theme_color_override("font_color", Color(0.28, 0.17, 0.08) if is_light_cov else Color(0.96, 0.85, 0.60))
	_book_cover_author.add_theme_color_override("font_shadow_color", Color(0.96, 0.90, 0.78, 0.45) if is_light_cov else Color(0.10, 0.05, 0.01, 0.85))
	if _book_cover_hint != null:
		var gold_hint := _book_is_letter or not is_light_cov
		_book_cover_hint.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56) if gold_hint else Color(0.32, 0.18, 0.06))
		_book_cover_hint.add_theme_color_override("font_shadow_color", Color(0.10, 0.05, 0.01, 0.92) if gold_hint else Color(0.96, 0.90, 0.78, 0.55))
	_render_book_spread()
	if open_immediately:
		_book_is_open = true
		_book_cover_root.visible = false
		var target_open: Control = _letter_open_root if (_book_is_letter and _letter_open_root != null) else _book_open_root
		if _book_open_root != null:
			_book_open_root.visible = (target_open == _book_open_root)
		if _letter_open_root != null:
			_letter_open_root.visible = (target_open == _letter_open_root)
		target_open.scale = Vector2(0.92, 0.92)
		target_open.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_book_overlay.visible = true
		_set_modal_open(true)
		var tw_im := create_tween()
		tw_im.tween_property(target_open, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_im.parallel().tween_property(target_open, "modulate:a", 1.0, 0.18)
		return
	# Always present the Closed Envelope / Book Cover first so the player clicks to open it!
	_book_is_open = false
	_book_cover_root.visible = true
	_book_cover_root.scale = Vector2(0.92, 0.92)
	_book_cover_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_book_open_root.visible = false
	if _letter_open_root != null:
		_letter_open_root.visible = false
	_book_overlay.visible = true
	_set_modal_open(true)
	var tw := create_tween()
	tw.tween_property(_book_cover_root, "scale", Vector2(1.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_book_cover_root, "modulate:a", 1.0, 0.18)

func _open_book_from_cover() -> void:
	if _book_flipping or _book_is_open:
		return
	_book_flipping = true
	AudioManager.confirm()
	if _book_is_letter and _letter_open_root != null:
		# Crisp wax-seal pop -> envelope glides downward as the handwritten parchment letter slides smoothly UP & OUT!
		var tw_l := create_tween()
		tw_l.tween_property(_book_cover_root, "scale", Vector2(1.04, 1.04), 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw_l.tween_callback(func():
			_book_is_open = true
			_letter_open_root.visible = true
			_letter_open_root.offset_top = -182; _letter_open_root.offset_bottom = 418
			_letter_open_root.scale = Vector2(0.84, 0.84)
			_letter_open_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
		)
		tw_l.tween_property(_book_cover_root, "offset_top", -148.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_l.parallel().tween_property(_book_cover_root, "offset_bottom", 268.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_l.parallel().tween_property(_book_cover_root, "modulate:a", 0.0, 0.20)
		tw_l.parallel().tween_property(_letter_open_root, "offset_top", -258.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_l.parallel().tween_property(_letter_open_root, "offset_bottom", 342.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_l.parallel().tween_property(_letter_open_root, "scale", Vector2(1.0, 1.0), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_l.parallel().tween_property(_letter_open_root, "modulate:a", 1.0, 0.22)
		tw_l.tween_callback(func():
			_book_cover_root.visible = false
			_book_cover_root.offset_top = -208; _book_cover_root.offset_bottom = 208
			_book_cover_root.scale = Vector2.ONE
			_book_cover_root.modulate = Color.WHITE
			_book_flipping = false
		)
		return
	var target_open: Control = _book_open_root
	var tw := create_tween()
	tw.tween_property(_book_cover_root, "scale", Vector2(0.06, 1.0), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_book_cover_root, "modulate", Color(0.75, 0.68, 0.58, 0.9), 0.18)
	tw.tween_callback(func():
		_book_cover_root.visible = false
		_book_is_open = true
		target_open.visible = true
		target_open.scale = Vector2(0.14, 0.96)
		target_open.modulate = Color(1.0, 1.0, 1.0, 0.75)
	)
	tw.tween_property(target_open, "scale", Vector2(1.0, 1.0), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(target_open, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.22)
	tw.tween_callback(func():
		_book_flipping = false
	)

func _close_book_to_cover() -> void:
	if _book_flipping or not _book_is_open:
		return
	_book_flipping = true
	AudioManager.confirm()
	if _book_is_letter and _letter_open_root != null:
		# Smoothly tuck the handwritten letter back down into the sealed envelope!
		var tw_c := create_tween()
		tw_c.tween_property(_letter_open_root, "offset_top", -186.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_c.parallel().tween_property(_letter_open_root, "offset_bottom", 414.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw_c.parallel().tween_property(_letter_open_root, "scale", Vector2(0.84, 0.84), 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw_c.parallel().tween_property(_letter_open_root, "modulate:a", 0.0, 0.18)
		tw_c.tween_callback(func():
			_letter_open_root.visible = false
			_letter_open_root.offset_top = -258; _letter_open_root.offset_bottom = 342
			_letter_open_root.scale = Vector2.ONE
			_letter_open_root.modulate = Color.WHITE
			_book_is_open = false
			_book_cover_root.visible = true
			_book_cover_root.offset_top = -172; _book_cover_root.offset_bottom = 244
			_book_cover_root.scale = Vector2(0.94, 0.94)
			_book_cover_root.modulate = Color(1.0, 1.0, 1.0, 0.0)
		)
		tw_c.tween_property(_book_cover_root, "offset_top", -208.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_c.parallel().tween_property(_book_cover_root, "offset_bottom", 208.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_c.parallel().tween_property(_book_cover_root, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_c.parallel().tween_property(_book_cover_root, "modulate:a", 1.0, 0.20)
		tw_c.tween_callback(func():
			_book_flipping = false
		)
		return
	var target_open: Control = _book_open_root
	var tw := create_tween()
	tw.tween_property(target_open, "scale", Vector2(0.12, 1.0), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		target_open.visible = false
		_book_is_open = false
		_book_cover_root.visible = true
		_book_cover_root.scale = Vector2(0.08, 1.0)
		_book_cover_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
	)
	tw.tween_property(_book_cover_root, "scale", Vector2(1.0, 1.0), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_book_flipping = false
	)

func _render_book_spread() -> void:
	var bdef: Dictionary = GameState.BOOKS_DB.get(_book_id, {})
	var pages: Array = bdef.get("pages", [])
	var total_pgs: int = pages.size()
	if _book_is_letter and _letter_body_lbl != null:
		var pi := clampi(_book_spread_idx, 0, maxi(0, total_pgs - 1))
		_letter_body_lbl.text = str(pages[pi]) if pi < total_pgs else ""
		_letter_prev_lbl.text = "◀ Page %d" % pi if pi > 0 else "◀ Refold"
		_letter_pg_lbl.text = "Page %d of %d" % [pi + 1, maxi(1, total_pgs)]
		_letter_next_lbl.text = "Page %d ▶" % (pi + 2) if (pi + 1 < total_pgs) else "— Fin —"
		return
	var li: int = _book_spread_idx * 2
	var ri: int = li + 1
	_book_left_lbl.text = str(pages[li]) if li < total_pgs else ""
	_book_right_lbl.text = str(pages[ri]) if ri < total_pgs else ""
	_book_left_pg.text = ("◀ Page %d / %d" % [li + 1, total_pgs]) if _book_spread_idx > 0 else ("◀ Cover  •  Page %d / %d" % [li + 1, total_pgs])
	var has_next := ((_book_spread_idx + 1) * 2 < total_pgs)
	_book_right_pg.text = ("Page %d / %d ▶" % [ri + 1, total_pgs]) if (ri < total_pgs and has_next) else (("Page %d / %d  —  Fin" % [ri + 1, total_pgs]) if ri < total_pgs else "— Fin —")
	if not has_next and not _book_id.is_empty():
		var xres: Dictionary = GameState.claim_book_read_xp(_book_id)
		if bool(xres.get("ok", false)):
			if bool(xres.get("leveled_up", false)):
				AudioManager.level_up()
				show_toast("★ Knowledge Absorbed! +%d %s XP (Reached Lv.%d!) from \"%s\"!" % [int(xres["xp"]), str(xres["skill_name"]), int(xres["new_level"]), str(xres["title"])])
			else:
				AudioManager.capture_success()
				show_toast("★ Knowledge Absorbed! +%d %s XP from \"%s\"!" % [int(xres["xp"]), str(xres["skill_name"]), str(xres["title"])])
		elif bool(xres.get("locked", false)):
			show_toast("Unlock %s first, then re-read this tome to claim +%d %s XP!" % [str(xres["skill_name"]), int(xres["xp"]), str(xres["skill_name"])])

func _turn_book_page(dir_step: int) -> void:
	if _book_flipping or _book_overlay == null or not _book_overlay.visible or not _book_is_open:
		return
	var bdef: Dictionary = GameState.BOOKS_DB.get(_book_id, {})
	var pages: Array = bdef.get("pages", [])
	var max_spread: int = maxi(0, pages.size() - 1) if _book_is_letter else maxi(0, (pages.size() - 1) / 2)
	var next_sp: int = _book_spread_idx + dir_step
	if next_sp < 0:
		_close_book_to_cover()
		return
	if next_sp > max_spread:
		return
	_book_flipping = true
	AudioManager.confirm()
	if _book_is_letter and _letter_sheet_box != null:
		var slide_px: float = -24.0 if dir_step > 0 else 24.0
		var orig_x: float = 22.0
		var ltw := create_tween()
		ltw.tween_property(_letter_sheet_box, "position:x", orig_x + slide_px, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		ltw.parallel().tween_property(_letter_sheet_box, "modulate:a", 0.18, 0.12)
		ltw.tween_callback(func():
			_book_spread_idx = next_sp
			_render_book_spread()
			_letter_sheet_box.position.x = orig_x - slide_px
		)
		ltw.tween_property(_letter_sheet_box, "position:x", orig_x, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		ltw.parallel().tween_property(_letter_sheet_box, "modulate:a", 1.0, 0.15)
		ltw.tween_callback(func():
			_book_flipping = false
		)
		return
	var host := _book_flip_leaf.get_parent() as Control
	var hw: float = host.size.x * 0.5
	var hh: float = host.size.y
	if hw < 10.0:
		hw = 390.0; hh = 390.0
	_book_flip_leaf.size = Vector2(hw, hh)
	_book_flip_leaf.visible = true
	_book_flip_leaf.modulate = Color(1.0, 1.0, 1.0, 0.96)
	if dir_step > 0:
		_book_flip_leaf.position = Vector2(hw, 0.0)
		_book_flip_leaf.pivot_offset = Vector2(0.0, hh * 0.5)
		_book_flip_leaf.scale = Vector2(1.0, 1.0)
	else:
		_book_flip_leaf.position = Vector2(0.0, 0.0)
		_book_flip_leaf.pivot_offset = Vector2(hw, hh * 0.5)
		_book_flip_leaf.scale = Vector2(1.0, 1.0)
	var tw := create_tween()
	tw.tween_property(_book_flip_leaf, "scale:x", 0.02, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_book_flip_leaf, "modulate", Color(0.82, 0.76, 0.66, 0.98), 0.14)
	tw.tween_callback(func():
		_book_spread_idx = next_sp
		_render_book_spread()
		if dir_step > 0:
			_book_flip_leaf.position = Vector2(0.0, 0.0)
			_book_flip_leaf.pivot_offset = Vector2(hw, hh * 0.5)
		else:
			_book_flip_leaf.position = Vector2(hw, 0.0)
			_book_flip_leaf.pivot_offset = Vector2(0.0, hh * 0.5)
		_book_flip_leaf.scale = Vector2(0.02, 1.0)
	)
	tw.tween_property(_book_flip_leaf, "scale:x", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_book_flip_leaf, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.16)
	tw.tween_callback(func():
		_book_flip_leaf.visible = false
		_book_flipping = false
	)

func open_bookcase_modal(shelf_title: String, book_ids: Array) -> void:
	_open_window(shelf_title, "bookcase", false)
	var sub := Label.new()
	sub.text = "Select a volume from the shelf to open and read. Any book you read is also saved to your Bag -> Books tab!"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.86, 0.80, 0.66))
	_window_body.add_child(sub)
	for bid_v in book_ids:
		var bid: String = str(bid_v)
		var bdef: Dictionary = GameState.BOOKS_DB.get(bid, {})
		if bdef.is_empty():
			continue
		var bcard := PanelContainer.new()
		var bcol: Color = bdef.get("cover_col", Color(0.32, 0.24, 0.16))
		var bsb := _make_panel_style(Color(0.20, 0.16, 0.12, 0.96), bcol.lightened(0.36), 10, 2)
		bsb.content_margin_left = 12; bsb.content_margin_right = 12; bsb.content_margin_top = 10; bsb.content_margin_bottom = 10
		bcard.add_theme_stylebox_override("panel", bsb)
		_window_body.add_child(bcard)
		var bh := HBoxContainer.new()
		bh.add_theme_constant_override("separation", 12)
		bcard.add_child(bh)
		var bv := VBoxContainer.new()
		bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bh.add_child(bv)
		var bt := Label.new()
		bt.text = "📖  %s" % str(bdef["title"])
		bt.add_theme_font_size_override("font_size", 16)
		bt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
		bv.add_child(bt)
		var bs := Label.new()
		bs.text = "%s  •  By %s  •  %d Pages" % [str(bdef.get("category", "Lore")), str(bdef.get("author", "Unknown")), (bdef.get("pages", []) as Array).size()]
		bs.add_theme_font_size_override("font_size", 12)
		bs.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68))
		bv.add_child(bs)
		var rbtn := _make_btn("Open & Read", Color(0.36, 0.26, 0.12), Color(0.98, 0.82, 0.38))
		rbtn.custom_minimum_size = Vector2(124, 38)
		var bid_cap: String = bid
		rbtn.pressed.connect(func():
			AudioManager.confirm()
			open_book_reader(bid_cap)
		)
		bh.add_child(rbtn)

func open_storage_chest_modal(silent: bool = false) -> void:
	var used_slots: int = GameState.get_chest_slot_count()
	_open_window("Bedroom Storage Chest  (%d / %d Slots)" % [used_slots, GameState.STORAGE_CHEST_MAX_SLOTS], "storage_chest", silent)
	var intro := Label.new()
	intro.text = "Store extra gear, logs, pelts, fish, and supplies safely in your bedroom chest. Stackable items take only 1 slot each!"
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD
	intro.add_theme_font_size_override("font_size", 12)
	intro.add_theme_color_override("font_color", Color(0.86, 0.80, 0.66))
	_window_body.add_child(intro)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	_window_body.add_child(cols)

	var chest_col := VBoxContainer.new()
	chest_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chest_col.add_theme_constant_override("separation", 6)
	cols.add_child(chest_col)
	var ch_hdr := Label.new()
	ch_hdr.text = "IN CHEST  (%d / %d Slots)" % [used_slots, GameState.STORAGE_CHEST_MAX_SLOTS]
	ch_hdr.add_theme_font_size_override("font_size", 14)
	ch_hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.46))
	chest_col.add_child(ch_hdr)

	var chest_keys: Array[String] = []
	for ck in GameState.storage_chest.keys():
		if int(GameState.storage_chest[ck]) > 0:
			chest_keys.append(str(ck))
	chest_keys.sort()
	if chest_keys.is_empty():
		var ce := Label.new()
		ce.text = "Chest is empty — store items from your Bag on the right."
		ce.autowrap_mode = TextServer.AUTOWRAP_WORD
		ce.add_theme_font_size_override("font_size", 12)
		ce.add_theme_color_override("font_color", Color(0.68, 0.64, 0.56))
		chest_col.add_child(ce)
	else:
		for iid: String in chest_keys:
			var q: int = int(GameState.storage_chest[iid])
			var nm: String = str(GameState.ITEMS_DB.get(iid, {}).get("name", iid))
			var rp := PanelContainer.new()
			var rsb := _make_panel_style(Color(0.18, 0.15, 0.11, 0.95), Color(0.58, 0.48, 0.30), 8, 1)
			rsb.content_margin_left = 8; rsb.content_margin_right = 8; rsb.content_margin_top = 5; rsb.content_margin_bottom = 5
			rp.add_theme_stylebox_override("panel", rsb)
			chest_col.add_child(rp)
			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 6)
			rp.add_child(rh)
			var ic := TextureRect.new()
			ic.texture = GameState.get_item_icon(iid)
			ic.custom_minimum_size = Vector2(26, 26)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rh.add_child(ic)
			var rl := Label.new()
			rl.text = "%s ×%d" % [nm, q]
			rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rl.add_theme_font_size_override("font_size", 12)
			rh.add_child(rl)
			var iid_c: String = iid
			var q_c: int = q
			var b1 := _make_btn("Take 1", Color(0.20, 0.36, 0.24), Color(0.56, 0.90, 0.56))
			b1.custom_minimum_size = Vector2(56, 26)
			b1.add_theme_font_size_override("font_size", 11)
			b1.pressed.connect(func():
				var wres := GameState.withdraw_from_chest(iid_c, 1)
				if not bool(wres.get("ok", false)):
					AudioManager.blip()
					show_toast(str(wres.get("msg", "Your bag is full!")))
					return
				AudioManager.confirm()
				open_storage_chest_modal(true)
			)
			rh.add_child(b1)
			if q_c > 1:
				var ba := _make_btn("All", Color(0.24, 0.42, 0.28), Color(0.66, 0.96, 0.62))
				ba.custom_minimum_size = Vector2(40, 26)
				ba.add_theme_font_size_override("font_size", 11)
				ba.pressed.connect(func():
					var wres_a := GameState.withdraw_from_chest(iid_c, q_c)
					if not bool(wres_a.get("ok", false)):
						AudioManager.blip()
						show_toast(str(wres_a.get("msg", "Your bag is full!")))
						return
					AudioManager.confirm()
					open_storage_chest_modal(true)
				)
				rh.add_child(ba)

	var bag_col := VBoxContainer.new()
	bag_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_col.add_theme_constant_override("separation", 6)
	cols.add_child(bag_col)
	var bg_hdr := Label.new()
	bg_hdr.text = "IN YOUR BAG (%d / %d SLOTS)" % [GameState.get_bag_used_slots(), GameState.bag_capacity]
	bg_hdr.add_theme_font_size_override("font_size", 14)
	bg_hdr.add_theme_color_override("font_color", Color(0.74, 0.94, 1.0))
	bag_col.add_child(bg_hdr)

	var bag_keys: Array[String] = []
	for bk in GameState.inventory.keys():
		var bks := str(bk)
		if int(GameState.inventory[bks]) > 0 and str(GameState.ITEMS_DB.get(bks, {}).get("kind", "")) != "quest":
			bag_keys.append(bks)
	bag_keys.sort()
	if bag_keys.is_empty():
		var be := Label.new()
		be.text = "No storable items in your Bag right now."
		be.autowrap_mode = TextServer.AUTOWRAP_WORD
		be.add_theme_font_size_override("font_size", 12)
		be.add_theme_color_override("font_color", Color(0.68, 0.64, 0.56))
		bag_col.add_child(be)
	else:
		for iid: String in bag_keys:
			var q: int = int(GameState.inventory[iid])
			var nm: String = str(GameState.ITEMS_DB.get(iid, {}).get("name", iid))
			var rp := PanelContainer.new()
			var rsb := _make_panel_style(Color(0.16, 0.14, 0.11, 0.95), Color(0.46, 0.42, 0.34), 8, 1)
			rsb.content_margin_left = 8; rsb.content_margin_right = 8; rsb.content_margin_top = 5; rsb.content_margin_bottom = 5
			rp.add_theme_stylebox_override("panel", rsb)
			bag_col.add_child(rp)
			var rh := HBoxContainer.new()
			rh.add_theme_constant_override("separation", 6)
			rp.add_child(rh)
			var ic := TextureRect.new()
			ic.texture = GameState.get_item_icon(iid)
			ic.custom_minimum_size = Vector2(26, 26)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rh.add_child(ic)
			var rl := Label.new()
			rl.text = "%s ×%d" % [nm, q]
			rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rl.add_theme_font_size_override("font_size", 12)
			rh.add_child(rl)
			var iid_c: String = iid
			var q_c: int = q
			var b1 := _make_btn("Store 1", Color(0.28, 0.24, 0.16), Color(0.92, 0.76, 0.38))
			b1.custom_minimum_size = Vector2(60, 26)
			b1.add_theme_font_size_override("font_size", 11)
			b1.pressed.connect(func():
				AudioManager.confirm()
				var dr := GameState.deposit_to_chest(iid_c, 1)
				if not bool(dr.get("ok", false)):
					show_toast(str(dr.get("msg", "Could not store item.")))
				open_storage_chest_modal(true)
			)
			rh.add_child(b1)
			if q_c > 1:
				var ba := _make_btn("All", Color(0.38, 0.28, 0.14), Color(0.98, 0.82, 0.40))
				ba.custom_minimum_size = Vector2(40, 26)
				ba.add_theme_font_size_override("font_size", 11)
				ba.pressed.connect(func():
					AudioManager.confirm()
					var dr := GameState.deposit_to_chest(iid_c, q_c)
					if not bool(dr.get("ok", false)):
						show_toast(str(dr.get("msg", "Could not store item.")))
					open_storage_chest_modal(true)
				)
				rh.add_child(ba)

func open_game_menu_modal() -> void:
	_open_window("Game Menu & Audio Settings", "menu")
	var info := Label.new()
	info.text = "Adjust music and sound effects, save your adventure, or return to the title screen."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.add_theme_font_size_override("font_size", 14)
	info.add_theme_color_override("font_color", Color(0.88, 0.84, 0.74))
	_window_body.add_child(info)

	var mus_btn := _make_btn("Music: %s" % ("ON" if AudioManager.music_enabled else "OFF"), Color(0.18, 0.36, 0.24) if AudioManager.music_enabled else Color(0.32, 0.18, 0.16))
	mus_btn.custom_minimum_size = Vector2(0, 42)
	mus_btn.pressed.connect(func():
		AudioManager.toggle_music()
		open_game_menu_modal()
	)
	_window_body.add_child(mus_btn)

	# Music Player Jukebox Launcher + Quick Prev/Next Controls!
	var track_row := HBoxContainer.new()
	track_row.add_theme_constant_override("separation", 6)
	var prev_trk := _make_btn("◀", Color(0.22, 0.24, 0.34))
	prev_trk.custom_minimum_size = Vector2(44, 42)
	prev_trk.pressed.connect(func():
		AudioManager.switch_village_track(-1)
		open_game_menu_modal()
	)
	track_row.add_child(prev_trk)
	var en_cnt := AudioManager.get_enabled_village_track_count()
	var tot_cnt := AudioManager.get_village_track_count()
	var trk_lbl := _make_btn("♫ Music Player (%d/%d) — %s" % [en_cnt, tot_cnt, AudioManager.get_village_track_label()], Color(0.20, 0.28, 0.36))
	trk_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trk_lbl.custom_minimum_size = Vector2(0, 42)
	trk_lbl.pressed.connect(func():
		AudioManager.confirm()
		open_music_player_modal()
	)
	track_row.add_child(trk_lbl)
	var next_trk := _make_btn("▶", Color(0.22, 0.24, 0.34))
	next_trk.custom_minimum_size = Vector2(44, 42)
	next_trk.pressed.connect(func():
		AudioManager.switch_village_track(1)
		open_game_menu_modal()
	)
	track_row.add_child(next_trk)
	_window_body.add_child(track_row)

	var sfx_btn := _make_btn("Sound Effects: %s" % ("ON" if AudioManager.sfx_enabled else "OFF"), Color(0.18, 0.36, 0.24) if AudioManager.sfx_enabled else Color(0.32, 0.18, 0.16))
	sfx_btn.custom_minimum_size = Vector2(0, 42)
	sfx_btn.pressed.connect(func():
		AudioManager.toggle_sfx()
		open_game_menu_modal()
	)
	_window_body.add_child(sfx_btn)

	var auto_loot_on := bool(GameState.flags.get("auto_loot_all", false))
	var al_btn := _make_btn("Auto-Loot All Bags: %s" % ("ON" if auto_loot_on else "OFF"), Color(0.18, 0.36, 0.24) if auto_loot_on else Color(0.26, 0.24, 0.22))
	al_btn.custom_minimum_size = Vector2(0, 42)
	al_btn.pressed.connect(func():
		GameState.flags["auto_loot_all"] = not bool(GameState.flags.get("auto_loot_all", false))
		GameState.save_game()
		AudioManager.confirm()
		open_game_menu_modal()
	)
	_window_body.add_child(al_btn)

	var fade_all_on := bool(GameState.flags.get("fade_all_occluders", false))
	var fade_btn := _make_btn("See-Through Objects: %s" % ("All Props & Trees" if fade_all_on else "Houses & Hillsides Only"), Color(0.18, 0.36, 0.24) if fade_all_on else Color(0.26, 0.24, 0.22))
	fade_btn.custom_minimum_size = Vector2(0, 42)
	fade_btn.pressed.connect(func():
		GameState.flags["fade_all_occluders"] = not bool(GameState.flags.get("fade_all_occluders", false))
		GameState.save_game()
		AudioManager.confirm()
		open_game_menu_modal()
	)
	_window_body.add_child(fade_btn)

	var is_fs := (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	var disp_btn := _make_btn("Display: %s  (F11 / Alt+Enter)" % ("Fullscreen" if is_fs else "Windowed"), Color(0.18, 0.30, 0.44))
	disp_btn.custom_minimum_size = Vector2(0, 42)
	disp_btn.pressed.connect(func():
		_toggle_fullscreen_mode()
		open_game_menu_modal()
	)
	_window_body.add_child(disp_btn)

	var save_btn := _make_btn("Save Adventure Now", Color(0.16, 0.38, 0.26))
	save_btn.custom_minimum_size = Vector2(0, 42)
	save_btn.pressed.connect(func():
		GameState.save_game()
		AudioManager.confirm()
		close_all_modals()
		show_toast("Adventure saved to journal!")
	)
	_window_body.add_child(save_btn)

	var title_btn := _make_btn("Save & Return to Title Screen", Color(0.42, 0.18, 0.16))
	title_btn.custom_minimum_size = Vector2(0, 42)
	title_btn.pressed.connect(func():
		GameState.save_game()
		GameState.clear_active_player()
		AudioManager.stop_music()
		GameState.clear_cached_overworld()
		get_tree().change_scene_to_file("res://scenes/title_screen.tscn")
	)
	_window_body.add_child(title_btn)

	var unstuck_btn := _make_btn("Get Unstuck  (Teleport to Nearest Waystone)", Color(0.22, 0.30, 0.44), Color(0.62, 0.86, 1.0))
	unstuck_btn.custom_minimum_size = Vector2(0, 42)
	unstuck_btn.pressed.connect(func():
		AudioManager.confirm()
		close_all_modals(false)
		var res := GameState.teleport_to_nearest_waystone()
		if bool(res.get("same_zone", false)):
			show_toast("Teleported safely to the %s!" % str(res.get("waystone_name", "Waystone")))
	)
	_window_body.add_child(unstuck_btn)

func open_music_player_modal() -> void:
	_open_window("♫ Meadowborn Music Player — Sunmeadow Village", "music")
	var total := AudioManager.get_village_track_count()
	var enabled_cnt := AudioManager.get_enabled_village_track_count()
	var cur_idx := AudioManager.get_current_village_track_idx()

	# Warm Now-Playing Header Banner
	var np_panel := PanelContainer.new()
	var np_sb := StyleBoxFlat.new()
	np_sb.bg_color = Color(0.11, 0.14, 0.20, 0.96)
	np_sb.border_color = Color(0.86, 0.68, 0.30, 0.85)
	np_sb.set_border_width_all(2)
	np_sb.set_corner_radius_all(8)
	np_sb.content_margin_left = 12; np_sb.content_margin_right = 12
	np_sb.content_margin_top = 8; np_sb.content_margin_bottom = 8
	np_panel.add_theme_stylebox_override("panel", np_sb)
	var np_vb := VBoxContainer.new()
	np_vb.add_theme_constant_override("separation", 6)
	np_panel.add_child(np_vb)

	var np_lbl := Label.new()
	var status_tag := "Now Playing" if (AudioManager.music_enabled and enabled_cnt > 0) else ("Music Paused" if not AudioManager.music_enabled else "All Tracks Muted")
	np_lbl.text = "♪ %s:  %s   (%d/%d enabled in playlist)" % [status_tag, AudioManager.get_village_track_label(), enabled_cnt, total]
	np_lbl.add_theme_font_size_override("font_size", 15)
	np_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	np_vb.add_child(np_lbl)

	var hint := Label.new()
	hint.text = "Click any song title to play it immediately. Click 'On / Muted' to toggle tracks in or out of your playlist (muted tracks gray out and are skipped)."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.76, 0.78, 0.82))
	np_vb.add_child(hint)

	# Transport & Quick Filter Controls
	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 6)
	var btn_prev := _make_btn("◀ Prev", Color(0.20, 0.25, 0.34))
	btn_prev.custom_minimum_size = Vector2(76, 34)
	btn_prev.pressed.connect(func():
		AudioManager.switch_village_track(-1)
		open_music_player_modal()
	)
	ctrl_row.add_child(btn_prev)

	var btn_next := _make_btn("Next ▶", Color(0.20, 0.25, 0.34))
	btn_next.custom_minimum_size = Vector2(76, 34)
	btn_next.pressed.connect(func():
		AudioManager.switch_village_track(1)
		open_music_player_modal()
	)
	ctrl_row.add_child(btn_next)

	var shuf_on := AudioManager.village_music_shuffle
	var btn_shuf := _make_btn("Order: %s" % ("Shuffle" if shuf_on else "Sequential"), Color(0.22, 0.34, 0.26) if shuf_on else Color(0.22, 0.24, 0.30))
	btn_shuf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_shuf.custom_minimum_size = Vector2(0, 34)
	btn_shuf.pressed.connect(func():
		AudioManager.toggle_village_shuffle()
		AudioManager.blip()
		open_music_player_modal()
	)
	ctrl_row.add_child(btn_shuf)

	var btn_all := _make_btn("Enable All", Color(0.18, 0.34, 0.24))
	btn_all.custom_minimum_size = Vector2(96, 34)
	btn_all.pressed.connect(func():
		AudioManager.set_all_village_tracks_enabled(true, false)
		AudioManager.confirm()
		open_music_player_modal()
	)
	ctrl_row.add_child(btn_all)

	var btn_only := _make_btn("Mute All Others", Color(0.34, 0.22, 0.18))
	btn_only.custom_minimum_size = Vector2(126, 34)
	btn_only.pressed.connect(func():
		AudioManager.set_all_village_tracks_enabled(false, true)
		AudioManager.blip()
		open_music_player_modal()
	)
	ctrl_row.add_child(btn_only)
	np_vb.add_child(ctrl_row)
	_window_body.add_child(np_panel)

	# Scrollable 20-Track Playlist (RuneScape-inspired jukebox with individual Play & On/Muted gray-out!)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 360)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 5)
	sc.add_child(list_vb)

	for i in range(total):
		var t_idx := i
		var is_en := AudioManager.is_village_track_enabled(t_idx)
		var is_cur := (t_idx == cur_idx and AudioManager.music_enabled)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var prefix := "♪  " if is_cur else ("▶  " if is_en else "✕  ")
		var play_bg := Color(0.34, 0.26, 0.12) if is_cur else (Color(0.16, 0.21, 0.26) if is_en else Color(0.12, 0.12, 0.14))
		var play_bdr := Color(0.96, 0.78, 0.34) if is_cur else (Color(0.42, 0.48, 0.54) if is_en else Color(0.24, 0.24, 0.27))
		var play_btn := _make_btn("%s%02d. %s" % [prefix, t_idx + 1, AudioManager.get_village_track_title(t_idx)], play_bg, play_bdr)
		play_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play_btn.custom_minimum_size = Vector2(0, 36)
		if is_cur:
			play_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.64))
		elif not is_en:
			play_btn.add_theme_color_override("font_color", Color(0.46, 0.47, 0.50))
			play_btn.add_theme_color_override("font_hover_color", Color(0.68, 0.70, 0.74))
		play_btn.pressed.connect(func():
			AudioManager.play_village_track_by_index(t_idx)
			open_music_player_modal()
		)
		row.add_child(play_btn)

		var tog_btn := _make_btn("✓ On" if is_en else "Muted", Color(0.16, 0.34, 0.22) if is_en else Color(0.18, 0.18, 0.20), Color(0.42, 0.76, 0.50) if is_en else Color(0.32, 0.32, 0.36))
		tog_btn.custom_minimum_size = Vector2(82, 36)
		if not is_en:
			tog_btn.add_theme_color_override("font_color", Color(0.54, 0.55, 0.58))
		tog_btn.pressed.connect(func():
			AudioManager.toggle_village_track_enabled(t_idx)
			AudioManager.blip()
			open_music_player_modal()
		)
		row.add_child(tog_btn)
		list_vb.add_child(row)

	_window_body.add_child(sc)

	var back_btn := _make_btn("← Back to Menu", Color(0.22, 0.20, 0.18))
	back_btn.custom_minimum_size = Vector2(0, 38)
	back_btn.pressed.connect(func():
		AudioManager.blip()
		open_game_menu_modal()
	)
	_window_body.add_child(back_btn)

func _close_wildkin_picker() -> void:
	if _wildkin_picker_layer != null and is_instance_valid(_wildkin_picker_layer):
		_wildkin_picker_layer.queue_free()
	_wildkin_picker_layer = null

func _open_wildkin_target_picker(title: String, action_verb: String, on_pick: Callable, only_injured: bool = false, allow_fainted: bool = false) -> void:
	_close_wildkin_picker()
	if GameState.party.is_empty():
		show_toast("Bond with a Wildkin first!")
		return
	var backdrop := ColorRect.new()
	backdrop.name = "WildkinTargetPickerLayer"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.05, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	backdrop.move_to_front()
	_wildkin_picker_layer = backdrop

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -250
	card.offset_right = 250
	card.offset_top = -210
	card.offset_bottom = 210
	var sb := _make_panel_style(Color(0.16, 0.13, 0.10, 0.98), Color(0.95, 0.78, 0.36), 14, 2)
	sb.content_margin_left = 14; sb.content_margin_right = 14; sb.content_margin_top = 12; sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	backdrop.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var tl := Label.new()
	tl.text = title
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.add_theme_font_size_override("font_size", 16)
	tl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	hdr.add_child(tl)
	var cancel_x := _make_btn("Cancel", Color(0.36, 0.16, 0.16))
	cancel_x.custom_minimum_size = Vector2(76, 28)
	cancel_x.pressed.connect(func(): _close_wildkin_picker())
	hdr.add_child(cancel_x)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var list_v := VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 6)
	sc.add_child(list_v)

	for i in range(GameState.party.size()):
		var wk: Dictionary = GameState.party[i]
		var hp_cur := int(wk.get("hp", 0))
		var hp_max := maxi(1, int(wk.get("max_hp", 1)))
		var is_full := hp_cur >= hp_max
		var is_fainted := hp_cur <= 0
		var held_id := str(wk.get("held_item", ""))
		var held_nm := str(GameState.ITEMS_DB.get(held_id, {}).get("name", "None")) if not held_id.is_empty() else "None"

		var pcard := PanelContainer.new()
		pcard.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.18, 0.14), Color(0.62, 0.50, 0.30), 8, 1))
		list_v.add_child(pcard)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		pcard.add_child(r)

		var sp_id := str(wk.get("species_id", "bramblet"))
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(40, 40)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.load_crisp_tex(str(GameState.SPECIES_DB[sp_id]["sprite"]))
		r.add_child(ic)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		iv.add_theme_constant_override("separation", 1)
		r.add_child(iv)
		var n1 := Label.new()
		var lead_s := " [LEAD]" if i == 0 else ""
		n1.text = "%s  Lv.%d%s" % [str(wk["name"]), int(wk["level"]), lead_s]
		n1.add_theme_font_size_override("font_size", 14)
		n1.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
		iv.add_child(n1)
		var n2 := Label.new()
		n2.text = "HP: %d/%d  •  Held: %s" % [hp_cur, hp_max, held_nm]
		n2.add_theme_font_size_override("font_size", 11)
		n2.add_theme_color_override("font_color", Color(0.95, 0.45, 0.40) if is_fainted else (Color(0.62, 0.94, 0.68) if is_full else Color(1.0, 0.86, 0.48)))
		iv.add_child(n2)

		var idx_cap := i
		var can_pick := (not only_injured or not is_full) and (allow_fainted or not is_fainted)
		var pbtn := _make_btn(action_verb if can_pick else ("Fainted" if is_fainted else "Full HP"), Color(0.20, 0.46, 0.28) if can_pick else Color(0.22, 0.20, 0.18))
		pbtn.custom_minimum_size = Vector2(96, 30)
		pbtn.disabled = not can_pick
		pbtn.pressed.connect(func():
			_close_wildkin_picker()
			on_pick.call(idx_cap)
		)
		r.add_child(pbtn)

func _open_holdable_snack_picker(party_idx: int) -> void:
	_close_wildkin_picker()
	if party_idx < 0 or party_idx >= GameState.party.size():
		return
	var wk: Dictionary = GameState.party[party_idx]
	var owned_snacks: Array[String] = []
	for item_id in GameState.inventory.keys():
		var id_s := str(item_id)
		if int(GameState.inventory.get(id_s, 0)) > 0 and GameState.is_item_holdable(id_s):
			owned_snacks.append(id_s)
	if owned_snacks.is_empty():
		show_toast("No holdable snacks or berries in your bag! Cook Skewers/Jam/Pie/Trout or harvest fruit.")
		return
	owned_snacks.sort_custom(func(a: String, b: String) -> bool:
		return int(GameState.ITEMS_DB.get(a, {}).get("heal", 0)) > int(GameState.ITEMS_DB.get(b, {}).get("heal", 0))
	)
	var backdrop := ColorRect.new()
	backdrop.name = "WildkinSnackPickerLayer"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.05, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	backdrop.move_to_front()
	_wildkin_picker_layer = backdrop

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -260
	card.offset_right = 260
	card.offset_top = -210
	card.offset_bottom = 210
	var sb := _make_panel_style(Color(0.16, 0.13, 0.10, 0.98), Color(0.46, 0.84, 0.98), 14, 2)
	sb.content_margin_left = 14; sb.content_margin_right = 14; sb.content_margin_top = 12; sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	backdrop.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var tl := Label.new()
	tl.text = "Give Battle Snack to %s" % str(wk["name"])
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.add_theme_font_size_override("font_size", 16)
	tl.add_theme_color_override("font_color", Color(0.76, 0.95, 1.0))
	hdr.add_child(tl)
	var cancel_x := _make_btn("Cancel", Color(0.36, 0.16, 0.16))
	cancel_x.custom_minimum_size = Vector2(76, 28)
	cancel_x.pressed.connect(func(): _close_wildkin_picker())
	hdr.add_child(cancel_x)

	var sub_l := Label.new()
	sub_l.text = "Held snacks auto-heal your Wildkin in battle when HP drops to ≤50% — without using your turn!"
	sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	sub_l.add_theme_font_size_override("font_size", 11)
	sub_l.add_theme_color_override("font_color", Color(0.84, 0.90, 0.94))
	v.add_child(sub_l)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var list_v := VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 6)
	sc.add_child(list_v)

	for sid in owned_snacks:
		var smeta: Dictionary = GameState.ITEMS_DB.get(sid, {})
		var qty := int(GameState.inventory.get(sid, 0))
		var pcard := PanelContainer.new()
		pcard.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.18, 0.14), Color(0.54, 0.72, 0.86), 8, 1))
		list_v.add_child(pcard)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		pcard.add_child(r)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.get_item_icon(sid)
		r.add_child(ic)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(iv)
		var l1 := Label.new()
		l1.text = "%s (×%d)" % [str(smeta.get("name", sid)), qty]
		l1.add_theme_font_size_override("font_size", 13)
		l1.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74))
		iv.add_child(l1)
		var l2 := Label.new()
		l2.text = "Auto-heals +%d HP at ≤50%% HP in battle" % int(smeta.get("heal", 18))
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", Color(0.66, 0.94, 0.76))
		iv.add_child(l2)

		var cap_sid := sid
		var gbtn := _make_btn("Give", Color(0.20, 0.42, 0.58))
		gbtn.custom_minimum_size = Vector2(76, 28)
		gbtn.pressed.connect(func():
			_close_wildkin_picker()
			var res := GameState.equip_held_item_on_wildkin(cap_sid, party_idx)
			AudioManager.confirm()
			show_toast(str(res["msg"]))
			open_wildkin_profile_modal(party_idx)
		)
		r.add_child(gbtn)

func _open_care_item_picker_for_wildkin(party_idx: int) -> void:
	if party_idx < 0 or party_idx >= GameState.party.size():
		return
	var wk: Dictionary = GameState.party[party_idx]
	var usable_ids: Array[String] = []
	for item_id in GameState.inventory.keys():
		var iid := str(item_id)
		if int(GameState.inventory.get(iid, 0)) <= 0:
			continue
		var meta: Dictionary = GameState.ITEMS_DB.get(iid, {})
		var kind := str(meta.get("kind", ""))
		if iid == "burnt_dish":
			continue
		if kind in ["heal", "berry", "food"] or bool(meta.get("cooked_food", false)):
			if int(meta.get("heal", 0)) > 0 or int(meta.get("pp_restore", 0)) > 0 or not str(meta.get("buff_type", "")).is_empty():
				usable_ids.append(iid)
	if usable_ids.is_empty():
		show_toast("No potions, berries, or cooked meals in your Bag right now!")
		return
	_close_wildkin_picker()
	_wildkin_picker_layer = Control.new()
	_wildkin_picker_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wildkin_picker_layer.z_index = 90
	add_child(_wildkin_picker_layer)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.06, 0.72)
	_wildkin_picker_layer.add_child(dim)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -265; card.offset_right = 265; card.offset_top = -225; card.offset_bottom = 225
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.12, 0.09, 0.98), Color(0.95, 0.76, 0.34), 14, 2))
	_wildkin_picker_layer.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var tl := Label.new()
	tl.text = "Use Potion / Food / Buff on %s" % str(wk["name"])
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.add_theme_font_size_override("font_size", 16)
	tl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	hdr.add_child(tl)
	var cancel_x := _make_btn("Close", Color(0.36, 0.16, 0.16))
	cancel_x.custom_minimum_size = Vector2(76, 28)
	cancel_x.pressed.connect(func(): _close_wildkin_picker())
	hdr.add_child(cancel_x)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var list_v := VBoxContainer.new()
	list_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_v.add_theme_constant_override("separation", 6)
	sc.add_child(list_v)

	for iid in usable_ids:
		var imeta: Dictionary = GameState.ITEMS_DB.get(iid, {})
		var qty := int(GameState.inventory.get(iid, 0))
		var pcard := PanelContainer.new()
		pcard.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.18, 0.14), Color(0.70, 0.58, 0.34), 8, 1))
		list_v.add_child(pcard)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		pcard.add_child(r)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.get_item_icon(iid)
		r.add_child(ic)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(iv)
		var l1 := Label.new()
		l1.text = "%s (×%d)" % [str(imeta.get("name", iid)), qty]
		l1.add_theme_font_size_override("font_size", 13)
		l1.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74))
		iv.add_child(l1)
		var l2 := Label.new()
		l2.text = str(imeta.get("desc", ""))
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD
		l2.add_theme_font_size_override("font_size", 11)
		l2.add_theme_color_override("font_color", Color(0.76, 0.90, 0.80))
		iv.add_child(l2)

		var cap_iid := iid
		var ubtn := _make_btn("Use", Color(0.22, 0.48, 0.26))
		ubtn.custom_minimum_size = Vector2(72, 28)
		ubtn.pressed.connect(func():
			_close_wildkin_picker()
			var res := GameState.use_supply_item_on_wildkin(cap_iid, party_idx)
			if bool(res.get("ok", false)):
				AudioManager.heal()
				_refresh_food_buff_pill()
			else:
				AudioManager.blip()
			show_toast(str(res.get("msg", "")))
			open_wildkin_profile_modal(party_idx)
		)
		r.add_child(ubtn)

func open_wildkin_profile_modal(party_idx: int) -> void:
	if party_idx < 0 or party_idx >= GameState.party.size():
		open_party_modal()
		return
	var wk: Dictionary = GameState.party[party_idx]
	GameState.normalize_wildkin(wk)
	var sp_id := str(wk["species_id"])
	var sp_meta: Dictionary = GameState.SPECIES_DB.get(sp_id, {})
	var is_elite := bool(wk.get("is_elite", false))
	var lean: Dictionary = GameState.get_wildkin_lean(wk)
	var inst: Dictionary = GameState.get_wildkin_instinct(wk)
	var pot_lbl := GameState.get_wildkin_potential_label(wk)
	var bond_val := int(wk.get("bond", 10))
	var elite_prefix := "★ ELITE " if is_elite else ""

	_open_window("%s%s  —  Lv.%d Companion Profile" % [elite_prefix, str(wk["name"]), int(wk["level"])], "party", false, false)

	# Top Nav Row: Back to Bond Team + Set Lead
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	_window_body.add_child(nav)
	var back_b := _make_btn("← Back to Bond Team", Color(0.22, 0.20, 0.16), Color(0.84, 0.68, 0.34))
	back_b.custom_minimum_size = Vector2(165, 30)
	back_b.add_theme_font_size_override("font_size", 12)
	back_b.pressed.connect(func(): open_party_modal())
	nav.add_child(back_b)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(spacer)

	if party_idx > 0:
		var lead_b := _make_btn("★ Set as Lead Follower", Color(0.22, 0.44, 0.24), Color(0.72, 0.96, 0.62))
		lead_b.custom_minimum_size = Vector2(165, 30)
		lead_b.add_theme_font_size_override("font_size", 12)
		lead_b.pressed.connect(func():
			var chosen: Dictionary = GameState.party[party_idx]
			GameState.party.remove_at(party_idx)
			GameState.party.push_front(chosen)
			GameState.save_game()
			GameState.state_changed.emit()
			AudioManager.confirm()
			open_wildkin_profile_modal(0)
		)
		nav.add_child(lead_b)

	# 1. Heroic Header Card (Portrait + Identity + HP/XP/Bond + Natural Lean & Bond Instinct!)
	var hero_card := PanelContainer.new()
	var h_brd := Color(1.0, 0.84, 0.26) if is_elite else Color(0.76, 0.60, 0.30)
	hero_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.16, 0.12, 0.96), h_brd, 12, 2))
	_window_body.add_child(hero_card)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 14)
	hero_card.add_child(hrow)

	var port_frame := PanelContainer.new()
	port_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.11, 0.08), h_brd, 10, 2))
	port_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hrow.add_child(port_frame)
	var port_ic := TextureRect.new()
	port_ic.custom_minimum_size = Vector2(116, 116)
	port_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port_ic.texture = GameState.load_crisp_tex(GameState.get_wildkin_battle_sprite_path(wk))
	port_frame.add_child(port_ic)

	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 4)
	hrow.add_child(hv)

	var evo_next_id := str(sp_meta.get("evolves_to", ""))
	var evo_lv := int(sp_meta.get("evolve_level", 0))
	var evo_str := ("Evolves Lv.%d" % evo_lv) if (not evo_next_id.is_empty() and evo_lv > 0) else "Final Stage ★"
	var name_l := Label.new()
	name_l.text = "%s%s   Lv.%d   [%s]   •   %s" % [elite_prefix, str(wk["name"]), int(wk["level"]), str(wk["type"]), evo_str]
	name_l.add_theme_font_size_override("font_size", 17)
	name_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36) if is_elite else Color(1.0, 0.94, 0.72))
	hv.add_child(name_l)

	var meta_l := Label.new()
	meta_l.text = "HP: %d / %d   •   XP: %d / %d   •   Potential: %s   •   Bond: %d / 100%s" % [
		int(wk["hp"]), int(wk["max_hp"]), int(wk.get("xp", 0)), int(wk.get("next_xp", 64)),
		pot_lbl, bond_val, " (AWAKENED ★)" if bond_val >= 50 else " (Awakens at 50)"
	]
	meta_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	meta_l.add_theme_font_size_override("font_size", 12)
	meta_l.add_theme_color_override("font_color", Color(0.88, 0.92, 0.84))
	hv.add_child(meta_l)

	var lean_l := Label.new()
	lean_l.text = "Natural Lean: %s (%s)" % [str(lean["name"]), str(lean["summary"])]
	lean_l.add_theme_font_size_override("font_size", 13)
	lean_l.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	hv.add_child(lean_l)

	var inst_l := Label.new()
	var inst_desc := str(inst["awakened_desc"]) if bool(inst["awakened"]) else str(inst["base_desc"])
	inst_l.text = "Bond Instinct — %s: %s" % [str(inst["name"]), inst_desc]
	inst_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	inst_l.add_theme_font_size_override("font_size", 12)
	inst_l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44) if bool(inst["awakened"]) else Color(0.92, 0.84, 0.68))
	hv.add_child(inst_l)

	if is_elite and not str(inst.get("elite_desc", "")).is_empty():
		var el_l := Label.new()
		el_l.text = "★ " + str(inst["elite_desc"])
		el_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		el_l.add_theme_font_size_override("font_size", 12)
		el_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36))
		hv.add_child(el_l)

	# 2. Direct Care & Held Item Action Bar
	var care_card := PanelContainer.new()
	care_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.15, 0.12), Color(0.56, 0.46, 0.28), 10, 1))
	_window_body.add_child(care_card)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 8)
	care_card.add_child(crow)

	var held_id := str(wk.get("held_item", ""))
	var held_lbl := Label.new()
	if not held_id.is_empty() and GameState.ITEMS_DB.has(held_id):
		held_lbl.text = "Held Item: %s (+%d HP auto at ≤50%% HP)" % [str(GameState.ITEMS_DB[held_id]["name"]), int(GameState.ITEMS_DB[held_id].get("heal", 18))]
		held_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.80))
	else:
		held_lbl.text = "Held Item: None"
		held_lbl.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66))
	held_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	held_lbl.add_theme_font_size_override("font_size", 13)
	crow.add_child(held_lbl)

	var care_btn := _make_btn("Use Potion / Food / Buff", Color(0.22, 0.48, 0.28), Color(0.76, 0.96, 0.62))
	care_btn.custom_minimum_size = Vector2(168, 30)
	care_btn.add_theme_font_size_override("font_size", 12)
	care_btn.pressed.connect(func(): _open_care_item_picker_for_wildkin(party_idx))
	crow.add_child(care_btn)

	var hold_btn := _make_btn("Swap Held Item" if not held_id.is_empty() else "Give Held Item", Color(0.22, 0.36, 0.54), Color(0.62, 0.88, 1.0))
	hold_btn.custom_minimum_size = Vector2(126, 30)
	hold_btn.add_theme_font_size_override("font_size", 12)
	hold_btn.pressed.connect(func(): _open_holdable_snack_picker(party_idx))
	crow.add_child(hold_btn)

	if not held_id.is_empty():
		var take_b := _make_btn("Take", Color(0.42, 0.22, 0.18))
		take_b.custom_minimum_size = Vector2(60, 30)
		take_b.add_theme_font_size_override("font_size", 12)
		take_b.pressed.connect(func():
			var ures := GameState.unequip_held_item_from_wildkin(party_idx)
			AudioManager.blip()
			show_toast(str(ures["msg"]))
			open_wildkin_profile_modal(party_idx)
		)
		crow.add_child(take_b)

	# 3. Full Stat Breakdown Grid (Highlights Natural Lean boosted stats in gold!)
	var stat_card := PanelContainer.new()
	stat_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.15, 0.12), Color(0.56, 0.46, 0.28), 10, 1))
	_window_body.add_child(stat_card)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stat_card.add_child(sv)
	var st_hdr := Label.new()
	st_hdr.text = "Attributes Breakdown (Gold = Boosted by %s Natural Lean)" % str(lean["name"])
	st_hdr.add_theme_font_size_override("font_size", 13)
	st_hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	sv.add_child(st_hdr)

	var sgrid := GridContainer.new()
	sgrid.columns = 2
	sgrid.add_theme_constant_override("h_separation", 18)
	sgrid.add_theme_constant_override("v_separation", 6)
	sv.add_child(sgrid)
	var lean_bonuses: Dictionary = lean.get("bonuses", {})
	var stat_defs := [
		["hp", "HP", int(wk["max_hp"]), Color(0.32, 0.86, 0.48)],
		["atk", "Attack (PHY)", int(wk["atk"]), Color(0.96, 0.46, 0.30)],
		["def", "Defense", int(wk["def"]), Color(0.94, 0.74, 0.28)],
		["spi", "Spirit (SPI)", int(wk["spi"]), Color(0.46, 0.78, 1.0)],
		["res", "Resistance", int(wk["res"]), Color(0.76, 0.56, 1.0)],
		["spd", "Speed", int(wk["spd"]), Color(0.38, 0.92, 0.76)],
	]
	var max_stat_scale := maxf(30.0, float(int(wk["level"]) * 3 + 35))
	for sd in stat_defs:
		var skey: String = str(sd[0])
		var sname: String = str(sd[1])
		var sval: int = int(sd[2])
		var scol: Color = sd[3]
		var boosted := lean_bonuses.has(skey)
		var sr := HBoxContainer.new()
		sr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sr.add_theme_constant_override("separation", 8)
		sgrid.add_child(sr)
		var sl := Label.new()
		sl.text = ("%s ★" % sname) if boosted else sname
		sl.custom_minimum_size = Vector2(112, 0)
		sl.add_theme_font_size_override("font_size", 12)
		sl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.38) if boosted else Color(0.90, 0.86, 0.78))
		sr.add_child(sl)
		var sbar := ProgressBar.new()
		sbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbar.custom_minimum_size = Vector2(0, 14)
		sbar.min_value = 0.0
		sbar.max_value = max_stat_scale
		sbar.value = minf(max_stat_scale, float(sval))
		sbar.show_percentage = false
		_style_bar(sbar, Color(1.0, 0.84, 0.28) if boosted else scol)
		sr.add_child(sbar)
		var svl := Label.new()
		svl.text = str(sval)
		svl.custom_minimum_size = Vector2(36, 0)
		svl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		svl.add_theme_font_size_override("font_size", 12)
		svl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44) if boosted else Color(0.96, 0.94, 0.88))
		sr.add_child(svl)

	# 4. Battle Moveset with Live Reordering (▲ / ▼)
	var mv_hdr := Label.new()
	mv_hdr.text = "Battle Moveset (Use ▲ / ▼ to reorder how moves appear in combat)"
	mv_hdr.add_theme_font_size_override("font_size", 14)
	mv_hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	_window_body.add_child(mv_hdr)

	var moves_arr: Array = wk.get("moves", [])
	for mi in range(moves_arr.size()):
		var ms: Dictionary = moves_arr[mi]
		var mid := str(ms.get("move_id", "tackle"))
		var md := GameState.get_move_def(mid)
		var ec := _elem_colors(str(md.get("type", "Normal")))
		var mcard := PanelContainer.new()
		mcard.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.17, 0.13), ec["border"], 8, 1))
		_window_body.add_child(mcard)
		var mr := HBoxContainer.new()
		mr.add_theme_constant_override("separation", 8)
		mcard.add_child(mr)

		var mv_v := VBoxContainer.new()
		mv_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mv_v.add_theme_constant_override("separation", 2)
		mr.add_child(mv_v)
		var cat_short := "PHY" if str(md.get("category", "")) == "Physical" else ("SPI" if str(md.get("category", "")) == "Spirit" else "SUP")
		var pwr_txt := (" • %d PWR" % int(md.get("power", 0))) if int(md.get("power", 0)) > 0 else ""
		var m1 := Label.new()
		m1.text = "%d. %s   [%s • %s%s]   Uses: %d/%d" % [mi + 1, str(md["name"]), str(md["type"]), cat_short, pwr_txt, int(ms.get("uses", 0)), int(ms.get("max_uses", 30))]
		m1.add_theme_font_size_override("font_size", 13)
		m1.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
		mv_v.add_child(m1)
		var m2 := Label.new()
		m2.text = str(md.get("desc", ""))
		m2.autowrap_mode = TextServer.AUTOWRAP_WORD
		m2.add_theme_font_size_override("font_size", 11)
		m2.add_theme_color_override("font_color", Color(0.84, 0.82, 0.74))
		mv_v.add_child(m2)

		var cap_mi := mi
		var up_b := _make_btn("▲", Color(0.24, 0.28, 0.36))
		up_b.custom_minimum_size = Vector2(34, 28)
		up_b.disabled = (mi == 0)
		up_b.pressed.connect(func():
			if GameState.reorder_wildkin_move(party_idx, cap_mi, cap_mi - 1):
				AudioManager.blip()
				open_wildkin_profile_modal(party_idx)
		)
		mr.add_child(up_b)
		var dn_b := _make_btn("▼", Color(0.24, 0.28, 0.36))
		dn_b.custom_minimum_size = Vector2(34, 28)
		dn_b.disabled = (mi >= moves_arr.size() - 1)
		dn_b.pressed.connect(func():
			if GameState.reorder_wildkin_move(party_idx, cap_mi, cap_mi + 1):
				AudioManager.blip()
				open_wildkin_profile_modal(party_idx)
		)
		mr.add_child(dn_b)

func _clear_party_drag_state() -> void:
	_party_drag_idx = -1
	_party_drag_hover_idx = -1
	_party_drag_moved = false
	if _party_drag_ghost != null and is_instance_valid(_party_drag_ghost):
		_party_drag_ghost.queue_free()
	_party_drag_ghost = null

func _refresh_party_card_styles() -> void:
	for entry in _party_cards:
		var card: PanelContainer = entry["card"]
		if card == null or not is_instance_valid(card):
			continue
		var cidx: int = int(entry["idx"])
		var is_el: bool = bool(entry["is_elite"])
		var hovered: bool = bool(entry["hovered"])
		if _party_drag_moved and _party_drag_idx == cidx:
			card.modulate = Color(1.0, 1.0, 1.0, 0.42)
			card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.20, 0.14), Color(0.96, 0.78, 0.34), 10, 2))
		elif _party_drag_moved and _party_drag_hover_idx == cidx:
			card.modulate = Color.WHITE
			card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.30, 0.18), Color(0.56, 0.96, 0.62), 10, 3))
		elif hovered:
			card.modulate = Color.WHITE
			card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.30, 0.24, 0.16), Color(1.0, 0.88, 0.42), 10, 2))
		else:
			card.modulate = Color.WHITE
			card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.18, 0.14), Color(1.0, 0.84, 0.28) if is_el else Color(0.65, 0.52, 0.30), 10, 2 if is_el else 1))

func open_party_modal() -> void:
	_clear_party_drag_state()
	_party_cards.clear()
	_open_window("Wildkin Bond Team (%d / 6) — Click Card to Inspect • Drag to Reorder" % GameState.party.size(), "party")
	if GameState.party.is_empty():
		var l := Label.new()
		l.text = "You have not bonded with a Wildkin yet! Visit Guildmaster Aldric inside the NW Warden's Guildhall."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.add_theme_font_size_override("font_size", 16)
		_window_body.add_child(l)
		return
	for i in range(GameState.party.size()):
		var wk: Dictionary = GameState.party[i]
		GameState.normalize_wildkin(wk)
		var is_elite := bool(wk.get("is_elite", false))
		var lean: Dictionary = GameState.get_wildkin_lean(wk)
		var inst: Dictionary = GameState.get_wildkin_instinct(wk)
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.tooltip_text = "Click to Inspect Stats, Traits & Moves • Drag up/down to reorder (Top slot = Lead!)"
		_window_body.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		# Subtle drag grip handle on left
		var grip := Label.new()
		grip.text = "⋮⋮"
		grip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grip.custom_minimum_size = Vector2(18, 56)
		grip.add_theme_font_size_override("font_size", 18)
		grip.add_theme_color_override("font_color", Color(0.76, 0.66, 0.46, 0.80))
		grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(grip)

		var sp_id: String = str(wk.get("species_id", "bramblet"))
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(58, 58)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = GameState.load_crisp_tex(GameState.get_wildkin_battle_sprite_path(wk))
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(info)
		var lead_tag := "  ★ LEAD" if i == 0 else ""
		var elite_tag := "★ ELITE " if is_elite else ""
		var sp_meta: Dictionary = GameState.SPECIES_DB.get(sp_id, {})
		var evo_next_id := str(sp_meta.get("evolves_to", ""))
		var evo_lv := int(sp_meta.get("evolve_level", 0))
		var evo_tag := ("  •  Evolves Lv.%d" % evo_lv) if (not evo_next_id.is_empty() and evo_lv > 0) else "  •  Final Form ★"
		var t1 := Label.new()
		t1.text = "%s%s  Lv.%d  (%s)  •  %s  •  %s%s%s" % [elite_tag, wk["name"], int(wk["level"]), wk["type"], str(lean["name"]), str(inst["name"]), evo_tag, lead_tag]
		t1.add_theme_font_size_override("font_size", 14)
		t1.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36) if (is_elite or i == 0) else Color(1.0, 0.92, 0.64))
		t1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(t1)

		var held_str := "None"
		var held_id: String = str(wk.get("held_item", ""))
		if not held_id.is_empty() and GameState.ITEMS_DB.has(held_id):
			held_str = "%s (+%d HP auto)" % [str(GameState.ITEMS_DB[held_id]["name"]), int(GameState.ITEMS_DB[held_id].get("heal", 18))]
		var t2 := Label.new()
		t2.text = "HP %d/%d | ATK %d DEF %d SPI %d RES %d SPD %d | Held: %s" % [
			int(wk["hp"]), int(wk["max_hp"]), int(wk["atk"]), int(wk["def"]),
			int(wk.get("spi", wk["atk"])), int(wk.get("res", wk["def"])), int(wk["spd"]), held_str
		]
		t2.add_theme_font_size_override("font_size", 12)
		t2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(t2)

		var mv_names: Array[String] = []
		for ms in wk.get("moves", []):
			var md: Dictionary = GameState.get_move_def(str(ms.get("move_id", "tackle")))
			mv_names.append("%s (%d/%d)" % [str(md["name"]), int(ms.get("uses", 0)), int(ms.get("max_uses", 30))])
		var t3 := Label.new()
		t3.text = "Moves: %s" % (", ".join(mv_names) if not mv_names.is_empty() else "None")
		t3.add_theme_font_size_override("font_size", 11)
		t3.add_theme_color_override("font_color", Color(0.76, 0.88, 0.98))
		t3.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.add_child(t3)

		var slot_badge := Label.new()
		slot_badge.text = "LEAD" if i == 0 else ("#%d" % (i + 1))
		slot_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		slot_badge.custom_minimum_size = Vector2(46, 56)
		slot_badge.add_theme_font_size_override("font_size", 12 if i == 0 else 13)
		slot_badge.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34) if i == 0 else Color(0.70, 0.64, 0.52))
		slot_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(slot_badge)

		var card_entry := {"idx": i, "card": card, "is_elite": is_elite, "hovered": false, "name": str(wk["name"]), "tex": icon.texture}
		_party_cards.append(card_entry)

		var idx_cap := i
		card.mouse_entered.connect(func():
			card_entry["hovered"] = true
			_refresh_party_card_styles()
		)
		card.mouse_exited.connect(func():
			card_entry["hovered"] = false
			_refresh_party_card_styles()
		)
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.button_index == MOUSE_BUTTON_LEFT:
					if mb.pressed:
						_party_drag_idx = idx_cap
						_party_drag_hover_idx = idx_cap
						_party_drag_start_pos = get_viewport().get_mouse_position()
						_party_drag_moved = false
					else:
						if _party_drag_idx == idx_cap:
							var was_drag := _party_drag_moved
							var dst_i := _party_drag_hover_idx
							_clear_party_drag_state()
							if was_drag and dst_i >= 0 and dst_i < GameState.party.size() and dst_i != idx_cap:
								var moved_wk: Dictionary = GameState.party[idx_cap]
								GameState.party.remove_at(idx_cap)
								GameState.party.insert(dst_i, moved_wk)
								GameState.save_game()
								GameState.state_changed.emit()
								AudioManager.confirm()
								open_party_modal()
							elif not was_drag:
								AudioManager.confirm()
								open_wildkin_profile_modal(idx_cap)
							else:
								_refresh_party_card_styles()
			elif ev is InputEventMouseMotion and _party_drag_idx == idx_cap:
				var mpos := get_viewport().get_mouse_position()
				if not _party_drag_moved and mpos.distance_to(_party_drag_start_pos) >= 8.0:
					_party_drag_moved = true
					_party_drag_ghost = PanelContainer.new()
					_party_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
					_party_drag_ghost.z_index = 90
					_party_drag_ghost.add_theme_stylebox_override("panel", _make_panel_style(Color(0.28, 0.22, 0.14, 0.92), Color(1.0, 0.88, 0.40), 10, 2))
					var gh := HBoxContainer.new()
					gh.add_theme_constant_override("separation", 8)
					gh.mouse_filter = Control.MOUSE_FILTER_IGNORE
					_party_drag_ghost.add_child(gh)
					var gic := TextureRect.new()
					gic.custom_minimum_size = Vector2(40, 40)
					gic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					gic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					gic.texture = card_entry["tex"]
					gic.mouse_filter = Control.MOUSE_FILTER_IGNORE
					gh.add_child(gic)
					var gl := Label.new()
					gl.text = "Moving %s..." % str(card_entry["name"])
					gl.add_theme_font_size_override("font_size", 14)
					gl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
					gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
					gh.add_child(gl)
					add_child(_party_drag_ghost)
				if _party_drag_moved:
					if _party_drag_ghost != null and is_instance_valid(_party_drag_ghost):
						_party_drag_ghost.position = mpos + Vector2(14.0, -24.0)
					var best_i := _party_drag_idx
					var best_d := 99999.0
					for pe in _party_cards:
						var pc: PanelContainer = pe["card"]
						if pc != null and is_instance_valid(pc):
							var cy := pc.get_global_rect().get_center().y
							var dd := absf(mpos.y - cy)
							if dd < best_d:
								best_d = dd
								best_i = int(pe["idx"])
					if best_i != _party_drag_hover_idx:
						_party_drag_hover_idx = best_i
					_refresh_party_card_styles()
		)
	_refresh_party_card_styles()

func _pack_category_for_item(meta: Dictionary) -> String:
	var kind := str(meta.get("kind", ""))
	if kind == "food" or bool(meta.get("cooked_food", false)):
		return "cooked"
	if kind == "harvest" or bool(meta.get("harvest_produce", false)):
		return "harvest"
	if kind == "ore" or kind == "gem" or bool(meta.get("mining_loot", false)):
		return "ores"
	return _pack_category_for_kind(kind)

func _pack_category_for_kind(kind: String) -> String:
	match kind:
		"tool", "ammo", "trap":
			return "tools"
		"ore", "gem":
			return "ores"
		"harvest":
			return "harvest"
		"log":
			return "timber"
		"food":
			return "cooked"
		"prism", "heal", "berry":
			return "supplies"
		"bait":
			return "bait"
		"fish", "material", "meat", "pelt", "trophy":
			return "loot"
		"quest":
			return "key"
		_:
			return "supplies"

func _pack_category_meta(cat: String) -> Dictionary:
	match cat:
		"tools":
			return {"label": "TOOL", "order": 0, "bg": Color(0.42, 0.30, 0.12), "border": Color(0.95, 0.78, 0.36), "text": Color(1.0, 0.94, 0.72)}
		"ores":
			return {"label": "ORE / GEM", "order": 1, "bg": Color(0.24, 0.28, 0.36), "border": Color(0.74, 0.80, 0.90), "text": Color(0.94, 0.96, 1.0)}
		"harvest":
			return {"label": "HARVEST", "order": 2, "bg": Color(0.16, 0.38, 0.24), "border": Color(0.46, 0.90, 0.56), "text": Color(0.88, 1.0, 0.90)}
		"timber":
			return {"label": "TIMBER", "order": 3, "bg": Color(0.24, 0.36, 0.16), "border": Color(0.62, 0.88, 0.42), "text": Color(0.92, 1.0, 0.84)}
		"cooked":
			return {"label": "COOKED", "order": 4, "bg": Color(0.46, 0.24, 0.10), "border": Color(1.0, 0.72, 0.32), "text": Color(1.0, 0.94, 0.78)}
		"supplies":
			return {"label": "SUPPLIES", "order": 5, "bg": Color(0.16, 0.36, 0.22), "border": Color(0.44, 0.84, 0.54), "text": Color(0.86, 1.0, 0.90)}
		"bait":
			return {"label": "BAIT", "order": 6, "bg": Color(0.14, 0.32, 0.46), "border": Color(0.42, 0.78, 0.96), "text": Color(0.86, 0.96, 1.0)}
		"loot":
			return {"label": "FISH & LOOT", "order": 7, "bg": Color(0.18, 0.34, 0.38), "border": Color(0.48, 0.84, 0.84), "text": Color(0.88, 1.0, 0.98)}
		"key":
			return {"label": "QUEST ITEM", "order": 8, "bg": Color(0.36, 0.20, 0.46), "border": Color(0.82, 0.56, 0.98), "text": Color(0.96, 0.90, 1.0)}
		_:
			return {"label": "ITEM", "order": 9, "bg": Color(0.26, 0.22, 0.18), "border": Color(0.68, 0.56, 0.36), "text": Color(0.95, 0.90, 0.80)}

func _fit_hud_to_viewport() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var vp_sz := vp.get_visible_rect().size
	if vp_sz.x < 320.0 or vp_sz.y < 240.0:
		return
	if _window_panel != null and is_instance_valid(_window_panel):
		var win_w := clampf(vp_sz.x - 44.0, 560.0, 920.0)
		var win_h := clampf(vp_sz.y - 112.0, 420.0, 564.0)
		_window_panel.set_anchors_preset(Control.PRESET_CENTER)
		_window_panel.offset_left = -win_w * 0.5
		_window_panel.offset_right = win_w * 0.5
		_window_panel.offset_top = -win_h * 0.5 + 16.0
		_window_panel.offset_bottom = win_h * 0.5 + 16.0
	if _dialogue_box != null and is_instance_valid(_dialogue_box):
		var dlg_w := clampf(vp_sz.x - 48.0, 320.0, 860.0)
		var avail_w := dlg_w - (142.0 if (_dlg_portrait != null and _dlg_portrait.visible) else 40.0)
		var row_cnt := maxi(1, _dlg_actions.get_child_count()) if _dlg_actions != null else 1
		# Compute exact compact wrapped text height directly so Page 1 NEVER opens oversized before Godot finishes layout!
		var chars_per_line := maxf(28.0, floor(avail_w / 8.8))
		var txt_s := _dlg_text.text if _dlg_text != null else ""
		var est_lines := 0
		for para in txt_s.split("\n"):
			est_lines += maxi(1, int(ceil(float(para.length()) / chars_per_line)))
		est_lines = maxi(2, est_lines)
		var text_h := float(est_lines) * 23.0 + 6.0
		var content_h := 28.0 + text_h + 22.0 + float(row_cnt) * 38.0 + 38.0
		var dlg_h := maxf(162.0, content_h)
		if _dlg_text != null:
			_dlg_text.custom_minimum_size = Vector2(avail_w, minf(text_h, 160.0))
			_dlg_text.size.x = avail_w
		_dialogue_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_dialogue_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_dialogue_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_dialogue_box.custom_minimum_size = Vector2(dlg_w, dlg_h)
		_dialogue_box.size = Vector2(dlg_w, dlg_h)
		_dialogue_box.offset_left = -dlg_w * 0.5
		_dialogue_box.offset_right = dlg_w * 0.5
		_dialogue_box.offset_bottom = -36.0
		_dialogue_box.offset_top = -36.0 - dlg_h
	_reposition_floating_docks()

func _reposition_floating_docks() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var vp_sz := vp.get_visible_rect().size
	if vp_sz.x < 320.0 or vp_sz.y < 240.0:
		return
	var belt_up := (_tool_belt_panel != null and _tool_belt_panel.visible)
	var bottom_pad := 116.0 if belt_up else 16.0
	var skills_at_top_left := false
	if _skills_dock_panel != null and is_instance_valid(_skills_dock_panel) and _skills_dock_panel.visible:
		_skills_dock_panel.reset_size()
		var s_sz := _skills_dock_panel.get_combined_minimum_size()
		s_sz.x = maxf(s_sz.x, 236.0)
		_skills_dock_panel.size = s_sz
		var def_s := Vector2(14.0, 86.0)
		_place_dock_panel(_skills_dock_panel, GameState.skills_dock_norm_pos, def_s, vp_sz)
		skills_at_top_left = (_skills_dock_panel.position.x < 240.0 and _skills_dock_panel.position.y < 180.0)
	if _backpack_dock_panel != null and is_instance_valid(_backpack_dock_panel) and _backpack_dock_panel.visible:
		_backpack_dock_panel.reset_size()
		var b_sz := _backpack_dock_panel.get_combined_minimum_size()
		b_sz.x = maxf(b_sz.x, 248.0)
		_backpack_dock_panel.size = b_sz
		var def_b := Vector2(vp_sz.x - b_sz.x - 14.0, vp_sz.y - b_sz.y - bottom_pad)
		_place_dock_panel(_backpack_dock_panel, GameState.backpack_dock_norm_pos, def_b, vp_sz)
	var left_pill_x := 262.0 if skills_at_top_left else 16.0
	if _food_buff_panel != null and is_instance_valid(_food_buff_panel):
		_food_buff_panel.position.x = left_pill_x
	if _xp_tracker_panel != null and is_instance_valid(_xp_tracker_panel):
		_xp_tracker_panel.position.x = left_pill_x

func _place_dock_panel(panel: Control, norm_pos: Vector2, default_pos: Vector2, vp_sz: Vector2) -> void:
	var p_sz := panel.size
	var avail_x := maxf(1.0, vp_sz.x - p_sz.x - 16.0)
	var avail_y := maxf(1.0, vp_sz.y - p_sz.y - 98.0)
	var target := default_pos
	if norm_pos.x >= 0.0 and norm_pos.y >= 0.0:
		target = Vector2(8.0 + clampf(norm_pos.x, 0.0, 1.0) * avail_x, 86.0 + clampf(norm_pos.y, 0.0, 1.0) * avail_y)
	panel.position = _clamp_dock_pos(target, p_sz, vp_sz)

func _clamp_dock_pos(pos: Vector2, p_sz: Vector2, vp_sz: Vector2) -> Vector2:
	var max_x := maxf(8.0, vp_sz.x - p_sz.x - 8.0)
	var max_y := maxf(86.0, vp_sz.y - p_sz.y - 12.0)
	return Vector2(clampf(pos.x, 8.0, max_x), clampf(pos.y, 86.0, max_y))

func _save_dock_norm_pos(panel: Control, dock_key: String) -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var p_sz := panel.size
	var avail_x := maxf(1.0, vp_sz.x - p_sz.x - 16.0)
	var avail_y := maxf(1.0, vp_sz.y - p_sz.y - 98.0)
	var norm := Vector2(
		clampf((panel.position.x - 8.0) / avail_x, 0.0, 1.0),
		clampf((panel.position.y - 86.0) / avail_y, 0.0, 1.0)
	)
	if dock_key == "skills":
		GameState.skills_dock_norm_pos = norm
	elif dock_key == "backpack":
		GameState.backpack_dock_norm_pos = norm
	GameState.save_game()

func _raise_dock_safely(panel: Control) -> void:
	if panel == null or panel.get_parent() != self:
		return
	var cap_idx := _modal_dim.get_index() - 1 if (_modal_dim != null and _modal_dim.get_parent() == self) else get_child_count() - 1
	move_child(panel, maxi(0, cap_idx))

func _wire_dock_drag(handle: Control, panel: Control, dock_key: String) -> void:
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	handle.mouse_default_cursor_shape = Control.CURSOR_MOVE
	handle.tooltip_text = "Drag to move anywhere on screen • Double-click to reset corner"
	handle.gui_input.connect(func(ev: InputEvent):
		var vp := get_viewport()
		if vp == null:
			return
		var vp_sz := vp.get_visible_rect().size
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if mb.double_click:
						if dock_key == "skills":
							GameState.skills_dock_norm_pos = Vector2(-1.0, -1.0)
						else:
							GameState.backpack_dock_norm_pos = Vector2(-1.0, -1.0)
						GameState.save_game()
						_reposition_floating_docks()
						AudioManager.blip()
						handle.accept_event()
						return
					_dock_drag_active = true
					_dock_drag_panel = panel
					_dock_drag_key = dock_key
					_dock_drag_offset = mb.global_position - panel.position
					_raise_dock_safely(panel)
					handle.accept_event()
				elif _dock_drag_active and _dock_drag_panel == panel:
					_dock_drag_active = false
					_dock_drag_panel = null
					_save_dock_norm_pos(panel, dock_key)
					handle.accept_event()
		elif ev is InputEventMouseMotion:
			if _dock_drag_active and _dock_drag_panel == panel:
				var mm := ev as InputEventMouseMotion
				panel.position = _clamp_dock_pos(mm.global_position - _dock_drag_offset, panel.size, vp_sz)
				handle.accept_event()
		elif ev is InputEventScreenTouch:
			var st := ev as InputEventScreenTouch
			if st.pressed:
				_dock_drag_active = true
				_dock_drag_panel = panel
				_dock_drag_key = dock_key
				_dock_drag_offset = st.position - panel.position
				_raise_dock_safely(panel)
				handle.accept_event()
			elif _dock_drag_active and _dock_drag_panel == panel:
				_dock_drag_active = false
				_dock_drag_panel = null
				_save_dock_norm_pos(panel, dock_key)
				handle.accept_event()
		elif ev is InputEventScreenDrag:
			if _dock_drag_active and _dock_drag_panel == panel:
				var sd := ev as InputEventScreenDrag
				panel.position = _clamp_dock_pos(sd.position - _dock_drag_offset, panel.size, vp_sz)
				handle.accept_event()
	)

func _collect_sorted_pack_entries(sort_by_recent: bool) -> Dictionary:
	var all_entries: Array[Dictionary] = []
	var cat_counts := {"all": 0, "tools": 0, "ores": 0, "harvest": 0, "timber": 0, "cooked": 0, "supplies": 0, "bait": 0, "loot": 0, "key": 0}
	for item_id in GameState.inventory.keys():
		var qty: int = int(GameState.inventory[item_id])
		if qty <= 0 or not GameState.ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = GameState.ITEMS_DB[item_id]
		var cat := _pack_category_for_item(meta)
		all_entries.append({
			"id": str(item_id),
			"qty": qty,
			"meta": meta,
			"cat": cat,
			"order": int(_pack_category_meta(cat)["order"]),
			"recent": int(GameState.item_recent_seq.get(str(item_id), 0)),
		})
		var slots_for_cat := maxi(1, int(ceil(float(qty) / float(GameState.MAX_BAG_STACK_SIZE))))
		if str(meta.get("kind", "")) == "quest":
			slots_for_cat = 1
		cat_counts["all"] = int(cat_counts["all"]) + slots_for_cat
		cat_counts[cat] = int(cat_counts.get(cat, 0)) + slots_for_cat

	all_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if sort_by_recent:
			var ra := int(a["recent"])
			var rb := int(b["recent"])
			if ra != rb:
				return ra > rb
		if int(a["order"]) != int(b["order"]):
			return int(a["order"]) < int(b["order"])
		var tk_a := str(a["meta"].get("tool_kind", "fishing_rod" if int(a["meta"].get("min_fishing_level", 0)) > 0 else ""))
		var tk_b := str(b["meta"].get("tool_kind", "fishing_rod" if int(b["meta"].get("min_fishing_level", 0)) > 0 else ""))
		if tk_a != tk_b:
			return tk_a < tk_b
		var la := maxi(maxi(maxi(int(a["meta"].get("min_fishing_level", 0)), int(a["meta"].get("min_woodcutting_level", 0))), int(a["meta"].get("min_harvesting_level", 0))), int(a["meta"].get("min_mining_level", 0)))
		var lb := maxi(maxi(maxi(int(b["meta"].get("min_fishing_level", 0)), int(b["meta"].get("min_woodcutting_level", 0))), int(b["meta"].get("min_harvesting_level", 0))), int(b["meta"].get("min_mining_level", 0)))
		if la != lb:
			return la < lb
		return str(a["meta"]["name"]) < str(b["meta"]["name"])
	)
	return {"entries": all_entries, "counts": cat_counts}

func _get_pack_item_badge(item_id: String, meta: Dictionary, is_trophy: bool = false) -> Dictionary:
	if is_trophy:
		return {"text": "★", "bg": Color(0.56, 0.40, 0.06, 0.96), "fg": Color(1.0, 0.95, 0.65), "border": Color(1.0, 0.84, 0.28)}
	var kind := str(meta.get("kind", ""))
	if kind == "tool":
		if GameState.active_tool_id == item_id:
			return {"text": "EQ", "bg": Color(0.16, 0.50, 0.24, 0.96), "fg": Color(0.92, 1.0, 0.88), "border": Color(0.55, 0.96, 0.58)}
		if GameState.is_tool_on_belt(item_id):
			return {"text": "★", "bg": Color(0.20, 0.36, 0.48, 0.94), "fg": Color(0.96, 0.90, 0.54), "border": Color(0.86, 0.76, 0.38)}
	elif kind == "bait" and GameState.active_bait_id == item_id:
		return {"text": "EQ", "bg": Color(0.16, 0.46, 0.34, 0.96), "fg": Color(0.90, 1.0, 0.94), "border": Color(0.50, 0.94, 0.78)}
	elif kind == "ammo" and GameState.active_arrow_id == item_id:
		return {"text": "EQ", "bg": Color(0.20, 0.46, 0.22, 0.96), "fg": Color(0.94, 1.0, 0.88), "border": Color(0.64, 0.94, 0.54)}
	elif kind == "firestriker" and GameState.get_active_firestriker_id() == item_id:
		return {"text": "EQ", "bg": Color(0.58, 0.28, 0.08, 0.96), "fg": Color(1.0, 0.92, 0.68), "border": Color(1.0, 0.76, 0.30)}
	elif kind == "cape":
		if GameState.equipped_cape_id == item_id:
			return {"text": "EQ", "bg": Color(0.56, 0.38, 0.08, 0.96), "fg": Color(1.0, 0.94, 0.62), "border": Color(1.0, 0.86, 0.30)}
		elif GameState.are_skill_capes_trimmed():
			return {"text": "★", "bg": Color(0.46, 0.32, 0.08, 0.94), "fg": Color(1.0, 0.92, 0.50), "border": Color(0.98, 0.82, 0.30)}
	return {}

func _refresh_pack_views_after_action(from_modal: bool) -> void:
	_refresh_backpack_dock()
	_refresh_quest_tracker_hud()
	if from_modal and _window_panel != null and _window_panel.visible and _active_window_kind == "bag":
		open_pack_modal(_pack_active_tab, true)

func _trigger_pack_item_primary_action(item_id: String, meta: Dictionary, from_modal: bool) -> void:
	var kind := str(meta.get("kind", ""))
	if kind == "tool":
		var chk := GameState.can_use_tool(item_id)
		if not bool(chk.get("ok", true)):
			AudioManager.blip()
			show_toast("Requires %s Lv.%d to equip." % [str(chk.get("skill", "")), int(chk.get("req_lvl", 1))])
			return
		GameState.toggle_active_tool(item_id)
		AudioManager.confirm()
		_refresh_pack_views_after_action(from_modal)
	elif kind == "log":
		var fuel_meta: Dictionary = GameState.CAMPFIRE_FUEL_DB.get(item_id, {})
		var req_k := int(fuel_meta.get("min_level", 1))
		var klvl := int(GameState.skills.get("kindling", {}).get("level", 1))
		if fuel_meta.is_empty() or klvl < req_k:
			AudioManager.blip()
			show_toast("Requires Kindling Lv.%d to light this log." % req_k)
			return
		AudioManager.confirm()
		close_all_modals(true)
		light_fire_requested.emit(item_id)
	elif kind == "ammo":
		if GameState.set_active_arrow(item_id):
			AudioManager.confirm()
			show_toast("Loaded %s into your quiver!" % str(meta.get("name", item_id)))
			_refresh_pack_views_after_action(from_modal)
		else:
			AudioManager.blip()
	elif kind == "trap":
		var tr_chk := GameState.can_use_tool(item_id)
		if not bool(tr_chk.get("ok", true)):
			AudioManager.blip()
			show_toast("Requires Hunting Lv.%d." % int(tr_chk.get("req_lvl", 8)))
			return
		AudioManager.confirm()
		open_trap_bait_modal(item_id)
	elif kind == "firestriker":
		var fres := GameState.set_active_firestriker(item_id)
		AudioManager.confirm()
		show_toast(str(fres.get("msg", "")))
		_refresh_pack_views_after_action(from_modal)
	elif kind == "xp_crystal":
		var xp_cap := item_id
		var do_xp := func(target_idx: int):
			var xres := GameState.use_xp_crystal_on_wildkin(xp_cap, target_idx)
			if bool(xres.get("ok", false)):
				if bool((xres.get("xp_res", {}) as Dictionary).get("leveled", false)):
					AudioManager.level_up()
				else:
					AudioManager.pickup()
				show_toast(str(xres["msg"]))
				_refresh_pack_views_after_action(from_modal)
			else:
				AudioManager.blip()
				show_toast(str(xres["msg"]))
		if GameState.party.size() > 1:
			_open_wildkin_target_picker("Channel %s into which Wildkin?" % str(meta["name"]), "Channel", do_xp, false, true)
		else:
			do_xp.call(0)
	elif kind == "alembic_kit":
		AudioManager.confirm()
		open_alchemy_modal(false)
	elif kind == "potion" and bool(meta.get("alchemy_potion", false)):
		var pot_cap := item_id
		var is_ov_buff := not str(meta.get("alchemy_buff", "")).is_empty()
		var is_combat_p := meta.has("battle_stat_boost") or float(meta.get("battle_bond_bonus", 0.0)) > 0.0
		var do_pot := func(target_idx: int):
			var pres := GameState.use_alchemy_potion_overworld(pot_cap, target_idx)
			if bool(pres.get("ok", false)):
				AudioManager.heal()
				show_toast(str(pres["msg"]))
				_refresh_food_buff_pill()
				_refresh_pack_views_after_action(from_modal)
			else:
				AudioManager.blip()
				show_toast(str(pres["msg"]))
		if is_ov_buff or is_combat_p or GameState.party.size() <= 1:
			do_pot.call(0)
		else:
			_open_wildkin_target_picker("Use %s on which Wildkin?" % str(meta["name"]), "Use", do_pot, false, true)
	elif kind == "food" and item_id != "burnt_dish":
		var food_cap := item_id
		var has_buff := not str(meta.get("buff_type", "")).is_empty()
		var is_full_p := bool(meta.get("full_party_heal", false))
		var do_eat := func(target_idx: int):
			var eres := GameState.eat_cooked_food(food_cap, target_idx)
			if bool(eres.get("ok", false)):
				AudioManager.heal()
				show_toast(str(eres["msg"]))
				_refresh_food_buff_pill()
				_refresh_pack_views_after_action(from_modal)
			else:
				AudioManager.blip()
				show_toast(str(eres["msg"]))
		if not is_full_p and GameState.party.size() > 1:
			_open_wildkin_target_picker("Use %s on which Wildkin?" % str(meta["name"]), "Use", do_eat, not has_buff, true)
		else:
			do_eat.call(0)
	elif kind == "bait":
		GameState.active_bait_id = "none" if GameState.active_bait_id == item_id else item_id
		GameState.save_game()
		GameState.state_changed.emit()
		AudioManager.confirm()
		_refresh_pack_views_after_action(from_modal)
	elif kind == "cape":
		var cres := GameState.equip_skill_cape(item_id)
		if bool(cres.get("ok", false)):
			AudioManager.confirm()
		else:
			AudioManager.blip()
		show_toast(str(cres.get("msg", "")))
		_refresh_pack_views_after_action(from_modal)
	elif (kind == "quest" or kind == "key") and GameState.BOOKS_DB.has(item_id):
		AudioManager.confirm()
		open_book_reader(item_id)
	elif (kind == "heal" or kind == "berry") and not GameState.party.is_empty():
		var id_cap := item_id
		var do_heal := func(target_idx: int):
			var hres := GameState.heal_wildkin_with_item(id_cap, target_idx)
			if bool(hres.get("ok", false)):
				AudioManager.heal()
				show_toast(str(hres["msg"]))
				_refresh_pack_views_after_action(from_modal)
			else:
				AudioManager.blip()
				show_toast(str(hres["msg"]))
		if GameState.party.size() > 1:
			_open_wildkin_target_picker("Use %s on which Wildkin?" % str(meta["name"]), "Heal", do_heal, true, true)
		else:
			do_heal.call(0)

func _populate_pack_item_actions(container: Control, item_id: String, meta: Dictionary, from_modal: bool, compact: bool = false) -> void:
	var kind := str(meta.get("kind", ""))
	var btn_h := 24 if compact else 32
	var btn_fs := 11 if compact else 12
	var add_act := func(lbl: String, bg: Color, brd: Color, dis: bool, cb: Callable, tip: String = "") -> Button:
		var b := _make_btn(lbl, bg, brd)
		b.custom_minimum_size = Vector2(0, btn_h)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not compact else Control.SIZE_SHRINK_END
		b.add_theme_font_size_override("font_size", btn_fs)
		b.disabled = dis
		if not tip.is_empty():
			b.tooltip_text = tip
		b.pressed.connect(cb)
		container.add_child(b)
		return b

	if kind == "tool":
		var is_eq := (GameState.active_tool_id == item_id)
		var is_on_belt := GameState.is_tool_on_belt(item_id)
		var chk := GameState.can_use_tool(item_id)
		var locked := not bool(chk.get("ok", true))
		var eq_lbl := ("Stow" if compact else "Equipped (Stow)") if is_eq else (("%s Lv.%d" % [str(chk["skill"]), int(chk["req_lvl"])]) if locked else ("Equip" if compact else "Equip Tool"))
		add_act.call(eq_lbl, Color(0.20, 0.44, 0.24) if is_eq else (Color(0.32, 0.22, 0.20) if locked else Color(0.46, 0.34, 0.14)), Color(0.96, 0.80, 0.38), locked, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
		if not compact and GameState.tool_belt_capacity > 0:
			var belt_lbl := "★ Remove from Tool Belt" if is_on_belt else "+ Pin to Tool Belt"
			var belt_bg := Color(0.18, 0.38, 0.30) if is_on_belt else (Color(0.26, 0.20, 0.18) if locked else Color(0.22, 0.26, 0.36))
			var belt_brd := Color(0.98, 0.84, 0.38) if is_on_belt else Color(0.56, 0.68, 0.84)
			var t_cap := item_id
			add_act.call(belt_lbl, belt_bg, belt_brd, locked, func():
				AudioManager.confirm()
				if GameState.is_tool_on_belt(t_cap):
					GameState.unassign_tool_from_belt(t_cap)
				else:
					GameState.assign_tool_to_belt(t_cap)
				_refresh_pack_views_after_action(from_modal)
			)
	elif kind == "log":
		var fuel_meta: Dictionary = GameState.CAMPFIRE_FUEL_DB.get(item_id, {})
		var req_k := int(fuel_meta.get("min_level", 1))
		var klvl := int(GameState.skills.get("kindling", {}).get("level", 1))
		var can_light := (not fuel_meta.is_empty()) and klvl >= req_k
		var lbl := ("Light" if compact else "Light Campfire") if can_light else ("Kindling Lv.%d" % req_k)
		add_act.call(lbl, Color(0.62, 0.28, 0.10) if can_light else Color(0.28, 0.22, 0.18), Color(1.0, 0.72, 0.32) if can_light else Color(0.55, 0.45, 0.35), not can_light, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif kind == "ammo":
		var is_ld := (GameState.active_arrow_id == item_id)
		var ar_chk := GameState.can_use_tool(item_id)
		var ar_ok := bool(ar_chk.get("ok", true))
		var lbl := "★ In Quiver" if is_ld else (("Hunting Lv.%d" % int(ar_chk.get("req_lvl", 1))) if not ar_ok else ("Load" if compact else "Load into Quiver"))
		add_act.call(lbl, Color(0.22, 0.44, 0.24) if is_ld else (Color(0.30, 0.22, 0.18) if not ar_ok else Color(0.48, 0.32, 0.14)), Color(0.96, 0.80, 0.38), (not ar_ok) or is_ld, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif kind == "trap":
		var tr_chk := GameState.can_use_tool(item_id)
		var tr_ok := bool(tr_chk.get("ok", true))
		add_act.call(("Set Trap" if compact else "Set & Bait Trap") if tr_ok else ("Hunting Lv.%d" % int(tr_chk.get("req_lvl", 8))), Color(0.36, 0.44, 0.18) if tr_ok else Color(0.30, 0.22, 0.18), Color(0.96, 0.80, 0.38), not tr_ok, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif kind == "firestriker":
		var is_act := (GameState.get_active_firestriker_id() == item_id)
		add_act.call("Active Igniter" if is_act else ("Use" if compact else "Set Active Igniter"), Color(0.22, 0.48, 0.24) if is_act else Color(0.56, 0.30, 0.10), Color(1.0, 0.82, 0.36), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif kind == "xp_crystal":
		add_act.call("Channel XP", Color(0.18, 0.42, 0.58), Color(0.56, 0.94, 1.0), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif kind == "alembic_kit":
		add_act.call("Brew" if compact else "Brew Potions", Color(0.38, 0.20, 0.54), Color(0.86, 0.64, 1.0), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif kind == "potion" and bool(meta.get("alchemy_potion", false)):
		var is_ov_buff := not str(meta.get("alchemy_buff", "")).is_empty()
		var is_combat_p := meta.has("battle_stat_boost") or float(meta.get("battle_bond_bonus", 0.0)) > 0.0
		var lbl := "Battle Only" if is_combat_p else ("Drink" if is_ov_buff else ("Revive" if float(meta.get("revive_pct", 0.0)) > 0.0 else "Use Remedy"))
		add_act.call(lbl, Color(0.24, 0.20, 0.30) if is_combat_p else Color(0.38, 0.20, 0.54), Color(0.84, 0.64, 1.0), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif kind == "food" and item_id != "burnt_dish":
		var has_buff := not str(meta.get("buff_type", "")).is_empty()
		var is_full_p := bool(meta.get("full_party_heal", false))
		var is_drk := bool(meta.get("is_drink", false))
		var lbl := "Heal Party" if is_full_p else (("Drink" if is_drk else "Eat") if compact else ("Drink (+Buff)" if (is_drk and has_buff) else ("Eat (+Buff)" if has_buff else "Use / Heal")))
		add_act.call(lbl, Color(0.24, 0.48, 0.26) if not has_buff else Color(0.52, 0.32, 0.12), Color(1.0, 0.80, 0.36), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
		if not compact and GameState.is_item_holdable(item_id) and not GameState.party.is_empty():
			var f_cap := item_id
			add_act.call("Give to Wildkin to Hold", Color(0.24, 0.36, 0.54), Color(0.60, 0.88, 1.0), false, func():
				var do_h := func(target_idx: int):
					var hres := GameState.equip_held_item_on_wildkin(f_cap, target_idx)
					if bool(hres.get("ok", false)):
						AudioManager.confirm()
						show_toast(str(hres["msg"]))
						_refresh_pack_views_after_action(from_modal)
					else:
						AudioManager.blip()
						show_toast(str(hres["msg"]))
				if GameState.party.size() > 1:
					_open_wildkin_target_picker("Give %s to hold:" % str(meta["name"]), "Hold", do_h, false, true)
				else:
					do_h.call(0)
			, "Auto-heals at ≤50% HP in battle without using your turn!")
	elif kind == "bait":
		var is_b := (GameState.active_bait_id == item_id)
		add_act.call(("Unset" if compact else "Active Bait (Remove)") if is_b else ("Equip" if compact else "Equip Bait"), Color(0.18, 0.44, 0.24) if is_b else Color(0.18, 0.36, 0.54), Color(0.56, 0.90, 0.98), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif kind == "cape":
		var is_cp := (GameState.equipped_cape_id == item_id)
		var trim_s := " (Gold-Trimmed)" if GameState.are_skill_capes_trimmed() else ""
		add_act.call(("Unequip" if compact else "Wearing Cape%s (Remove)" % trim_s) if is_cp else ("Wear" if compact else "Equip Mastery Cape%s" % trim_s), Color(0.56, 0.38, 0.08) if is_cp else Color(0.24, 0.44, 0.28), Color(1.0, 0.88, 0.36), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif (kind == "quest" or kind == "key") and GameState.BOOKS_DB.has(item_id):
		add_act.call("Read", Color(0.28, 0.34, 0.50), Color(0.96, 0.84, 0.44), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
	elif (kind == "heal" or kind == "berry") and not GameState.party.is_empty():
		add_act.call("Heal" if compact else "Use / Heal Wildkin", Color(0.20, 0.42, 0.24), Color(0.68, 0.96, 0.64), false, func(): _trigger_pack_item_primary_action(item_id, meta, from_modal))
		if not compact and GameState.is_item_holdable(item_id):
			var h_cap := item_id
			add_act.call("Give to Wildkin to Hold", Color(0.24, 0.36, 0.54), Color(0.60, 0.88, 1.0), false, func():
				var do_eq := func(target_idx: int):
					var eres := GameState.equip_held_item_on_wildkin(h_cap, target_idx)
					if bool(eres.get("ok", false)):
						AudioManager.confirm()
						show_toast(str(eres["msg"]))
						_refresh_pack_views_after_action(from_modal)
					else:
						AudioManager.blip()
						show_toast(str(eres["msg"]))
				if GameState.party.size() > 1:
					_open_wildkin_target_picker("Give %s to hold:" % str(meta["name"]), "Hold", do_eq, false, true)
				else:
					do_eq.call(0)
			, "Auto-heals at ≤50% HP in battle without using your turn!")

	# Clean Drop Option (protects Quest/Key items, Mastery Capes, Unique Tools, and currently equipped tools!)
	var can_drop := not (kind in ["quest", "key", "cape"]) and not bool(meta.get("unique_tool", false))
	if kind == "tool" and GameState.active_tool_id == item_id and int(GameState.inventory.get(item_id, 0)) <= 1:
		can_drop = false
	if can_drop:
		var cur_qty := GameState.get_fish_by_species(item_id, false, true).size() if kind == "fish" else int(GameState.inventory.get(item_id, 0))
		if cur_qty > 0:
			var is_val := (kind == "book") or int(meta.get("sell", 0)) >= 50 or bool(meta.get("perfected", false))
			var drop_id := item_id
			var drop_nm := str(meta.get("name", item_id))
			if compact:
				add_act.call("Drop", Color(0.42, 0.16, 0.14), Color(0.92, 0.48, 0.42), false, func():
					var res := GameState.drop_inventory_item(drop_id, 1)
					if bool(res.get("ok", false)):
						AudioManager.blip()
						show_toast(str(res["msg"]))
						_refresh_pack_views_after_action(from_modal)
					else:
						show_toast(str(res["msg"]))
				, "Drop 1× %s from your bag" % drop_nm)
			else:
				var drop_row := HBoxContainer.new()
				drop_row.add_theme_constant_override("separation", 6)
				container.add_child(drop_row)
				var d1 := _make_btn("Drop 1" if cur_qty > 1 else "Drop Item", Color(0.40, 0.16, 0.14), Color(0.92, 0.48, 0.42))
				d1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				d1.custom_minimum_size = Vector2(0, 28)
				d1.add_theme_font_size_override("font_size", 11)
				d1.pressed.connect(func():
					if is_val and d1.text != "Confirm Drop?":
						d1.text = "Confirm Drop?"
						AudioManager.blip()
						return
					var res := GameState.drop_inventory_item(drop_id, 1)
					if bool(res.get("ok", false)):
						AudioManager.blip()
						show_toast(str(res["msg"]))
						_refresh_pack_views_after_action(from_modal)
					else:
						show_toast(str(res["msg"]))
				)
				drop_row.add_child(d1)
				if cur_qty > 1:
					var da := _make_btn("Drop All (%d)" % cur_qty, Color(0.48, 0.14, 0.12), Color(0.96, 0.46, 0.40))
					da.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					da.custom_minimum_size = Vector2(0, 28)
					da.add_theme_font_size_override("font_size", 11)
					da.pressed.connect(func():
						if da.text != "Confirm All?":
							da.text = "Confirm All?"
							AudioManager.blip()
							return
						var res := GameState.drop_inventory_item(drop_id, cur_qty)
						if bool(res.get("ok", false)):
							AudioManager.blip()
							show_toast(str(res["msg"]))
							_refresh_pack_views_after_action(from_modal)
						else:
							show_toast(str(res["msg"]))
					)
					drop_row.add_child(da)

func _make_pack_slot_tile(slot: Dictionary, tile_sz: int, is_selected: bool, on_select: Callable, on_dblclick: Callable) -> PanelContainer:
	var item_id: String = str(slot["id"])
	var meta: Dictionary = slot["meta"]
	var qty: int = int(slot["qty"])
	var is_trophy: bool = bool(slot.get("is_trophy", false))
	var cmeta: Dictionary = _pack_category_meta(str(slot["cat"]))
	var badge := _get_pack_item_badge(item_id, meta, is_trophy)

	var base_brd: Color = badge["border"] if not badge.is_empty() else (cmeta["border"] as Color).lerp(Color(0.58, 0.48, 0.32), 0.38)
	var bg_col := Color(0.28, 0.22, 0.12, 0.98) if is_selected else (Color(0.22, 0.18, 0.10, 0.96) if is_trophy else Color(0.15, 0.12, 0.09, 0.96))
	var brd_col := Color(1.0, 0.88, 0.36) if is_selected else base_brd
	var sb := _make_panel_style(bg_col, brd_col, 8, 2 if (is_selected or is_trophy or not badge.is_empty()) else 1)
	sb.content_margin_left = 2; sb.content_margin_right = 2; sb.content_margin_top = 2; sb.content_margin_bottom = 2

	var tile := PanelContainer.new()
	tile.custom_minimum_size = Vector2(tile_sz, tile_sz)
	tile.add_theme_stylebox_override("panel", sb)
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var sell_val: int = int(slot.get("trophy_gold", int(meta.get("sell", 0))))
	var t_name := ("★ Trophy " + str(meta["name"])) if is_trophy else str(meta["name"])
	var tip := "%s%s" % [t_name, ("  ×%d" % qty) if qty > 1 else ""]
	if sell_val > 0:
		tip += "  (%d G)" % sell_val
	tip += "\nClick to inspect • Double-click for quick action"
	tile.tooltip_text = tip

	var box := Control.new()
	box.custom_minimum_size = Vector2(tile_sz - 6, tile_sz - 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(box)

	var ic_pad := 6 if tile_sz >= 60 else 4
	var icon := TextureRect.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = ic_pad; icon.offset_right = -ic_pad
	icon.offset_top = ic_pad; icon.offset_bottom = -ic_pad
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = GameState.get_item_icon(item_id)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)

	if not badge.is_empty():
		var bp := PanelContainer.new()
		var bsb := _make_panel_style(badge["bg"], badge["border"], 4, 1)
		bsb.content_margin_left = 3; bsb.content_margin_right = 3; bsb.content_margin_top = 0; bsb.content_margin_bottom = 0
		bp.add_theme_stylebox_override("panel", bsb)
		bp.position = Vector2(1, 1)
		bp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bl := Label.new()
		bl.text = str(badge["text"])
		bl.add_theme_font_size_override("font_size", 9 if tile_sz >= 60 else 8)
		bl.add_theme_color_override("font_color", badge["fg"])
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bp.add_child(bl)
		box.add_child(bp)

	if qty > 1 and not bool(meta.get("unique_tool", false)):
		var qp := PanelContainer.new()
		var qsb := _make_panel_style(Color(0.08, 0.06, 0.04, 0.88), Color(0.56, 0.46, 0.26, 0.70), 4, 1)
		qsb.content_margin_left = 3; qsb.content_margin_right = 3; qsb.content_margin_top = 0; qsb.content_margin_bottom = 0
		qp.add_theme_stylebox_override("panel", qsb)
		qp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		qp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		qp.grow_vertical = Control.GROW_DIRECTION_BEGIN
		qp.offset_right = -1; qp.offset_bottom = -1
		qp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ql := Label.new()
		ql.text = str(qty)
		ql.add_theme_font_size_override("font_size", 11 if tile_sz >= 60 else 10)
		ql.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80))
		ql.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qp.add_child(ql)
		box.add_child(qp)

	tile.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				tile.accept_event()
				if mb.double_click:
					on_dblclick.call()
				else:
					on_select.call()
	)
	return tile

func _populate_pack_inspector(slot: Dictionary) -> void:
	if _pack_inspector_box == null or not is_instance_valid(_pack_inspector_box):
		return
	for c in _pack_inspector_box.get_children():
		c.queue_free()
	if slot.is_empty():
		var el := Label.new()
		el.text = "Select any item slot on the left to inspect stats, sell value, and quick actions."
		el.autowrap_mode = TextServer.AUTOWRAP_WORD
		el.add_theme_font_size_override("font_size", 12)
		el.add_theme_color_override("font_color", Color(0.76, 0.70, 0.58))
		_pack_inspector_box.add_child(el)
		return

	var item_id: String = str(slot["id"])
	var meta: Dictionary = slot["meta"]
	var qty: int = int(slot["qty"])
	var cat: String = str(slot["cat"])
	var cmeta: Dictionary = _pack_category_meta(cat)
	var is_trophy: bool = bool(slot.get("is_trophy", false))
	var kind: String = str(meta.get("kind", ""))

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	_pack_inspector_box.add_child(hdr)

	var icf := PanelContainer.new()
	icf.custom_minimum_size = Vector2(54, 54)
	icf.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.09, 0.06), Color(1.0, 0.84, 0.28) if is_trophy else cmeta["border"], 9, 2 if is_trophy else 1))
	hdr.add_child(icf)
	var ic := TextureRect.new()
	ic.custom_minimum_size = Vector2(40, 40)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = GameState.get_item_icon(item_id)
	icf.add_child(ic)

	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 3)
	hdr.add_child(hv)

	var nl := Label.new()
	nl.text = ("★ Trophy " + str(meta["name"])) if is_trophy else str(meta["name"])
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD
	nl.add_theme_font_size_override("font_size", 15)
	nl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62) if is_trophy else Color(1.0, 0.92, 0.66))
	hv.add_child(nl)

	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 6)
	hv.add_child(tag_row)

	var bp := PanelContainer.new()
	bp.add_theme_stylebox_override("panel", _make_panel_style(cmeta["bg"], cmeta["border"], 5, 1))
	var bl := Label.new()
	bl.text = " %s " % ("TROPHY" if is_trophy else str(cmeta["label"]))
	bl.add_theme_font_size_override("font_size", 9)
	bl.add_theme_color_override("font_color", cmeta["text"])
	bp.add_child(bl)
	tag_row.add_child(bp)

	var meta_lbl := Label.new()
	var sell_v := int(slot.get("trophy_gold", int(meta.get("sell", 0))))
	var total_pack_qty: int = int(slot.get("total_qty", qty))
	var stack_suffix := (" (%d total)" % total_pack_qty) if total_pack_qty > qty else ""
	if is_trophy:
		meta_lbl.text = "Value: %d G" % sell_v
	elif kind == "fish":
		meta_lbl.text = "×%d%s • Total: %d G" % [qty, stack_suffix, int(slot.get("fish_total_gold", sell_v * qty))]
	elif bool(meta.get("unique_tool", false)):
		meta_lbl.text = "Unique Tool"
	elif sell_v > 0:
		meta_lbl.text = "×%d%s • %d G ea" % [qty, stack_suffix, sell_v]
	else:
		meta_lbl.text = "×%d%s" % [qty, stack_suffix]
	meta_lbl.add_theme_font_size_override("font_size", 11)
	meta_lbl.add_theme_color_override("font_color", Color(0.92, 0.86, 0.68))
	tag_row.add_child(meta_lbl)

	var sep := HSeparator.new()
	_pack_inspector_box.add_child(sep)

	var desc_l := Label.new()
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_l.add_theme_font_size_override("font_size", 12)
	desc_l.add_theme_color_override("font_color", Color(0.88, 0.84, 0.76))
	if is_trophy:
		var tw := float(slot.get("trophy_lb", 0.0))
		var tw_s := ("%.2f lb" % tw) if tw < 1.0 else ("%.1f lb" % tw)
		desc_l.text = "Prized lunker catch: %s • %.1f\". Protected from 'Sell All Regular Fish' — sell individually at any merchant if desired." % [tw_s, float(slot.get("trophy_in", 0.0))]
	elif kind == "fish":
		var regs: Array = slot.get("fish_regs", [])
		var rec: Dictionary = GameState.fish_records.get(item_id, {})
		var max_w := float(regs[0]["weight_lb"]) if not regs.is_empty() else 0.0
		var min_w := float(regs[regs.size() - 1]["weight_lb"]) if not regs.is_empty() else 0.0
		var pb_lb := float(rec.get("max_lb", max_w))
		var pb_in := float(rec.get("max_in", float(regs[0]["length_in"]) if not regs.is_empty() else 0.0))
		var pb_s := ("%.2f lb" % pb_lb) if pb_lb < 1.0 else ("%.1f lb" % pb_lb)
		var rng_s := ("%.2f lb" % max_w if max_w < 1.0 else "%.1f lb" % max_w) if regs.size() <= 1 else ("%s – %s" % ["%.2f" % min_w if min_w < 1.0 else "%.1f" % min_w, "%.2f lb" % max_w if max_w < 1.0 else "%.1f lb" % max_w])
		desc_l.text = "Sizes: %s\nPersonal Best: %s (%.1f\")\n%s" % [rng_s, pb_s, pb_in, str(meta.get("desc", ""))]
	else:
		desc_l.text = str(meta.get("desc", ""))
	_pack_inspector_box.add_child(desc_l)

	if kind == "fish" and not is_trophy:
		var regs2: Array = slot.get("fish_regs", [])
		if regs2.size() > 0:
			var fsc := ScrollContainer.new()
			fsc.custom_minimum_size = Vector2(0, mini(92, 22 * regs2.size() + 8))
			var fv := VBoxContainer.new()
			fv.add_theme_constant_override("separation", 2)
			fsc.add_child(fv)
			var idx_f := 0
			for rf in regs2:
				idx_f += 1
				var rw := float(rf["weight_lb"])
				var rwl := Label.new()
				rwl.text = "#%d • %s • %.1f\" (%d G)" % [idx_f, ("%.2f lb" % rw) if rw < 1.0 else ("%.1f lb" % rw), float(rf["length_in"]), int(rf["sell_gold"])]
				rwl.add_theme_font_size_override("font_size", 11)
				rwl.add_theme_color_override("font_color", Color(0.76, 0.92, 0.92))
				fv.add_child(rwl)
			_pack_inspector_box.add_child(fsc)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pack_inspector_box.add_child(spacer)

	var act_v := VBoxContainer.new()
	act_v.add_theme_constant_override("separation", 6)
	_pack_inspector_box.add_child(act_v)
	if not is_trophy:
		_populate_pack_item_actions(act_v, item_id, meta, true, false)
	else:
		var t_uid := str(slot.get("trophy_uid", ""))
		var t_nm := str(meta.get("name", item_id))
		var td_btn := _make_btn("Drop Trophy Fish", Color(0.42, 0.16, 0.14), Color(0.94, 0.50, 0.42))
		td_btn.custom_minimum_size = Vector2(0, 28)
		td_btn.add_theme_font_size_override("font_size", 11)
		td_btn.pressed.connect(func():
			if td_btn.text != "Confirm Drop Trophy?":
				td_btn.text = "Confirm Drop Trophy?"
				AudioManager.blip()
				return
			var res := GameState.drop_inventory_item(item_id, 1, true, t_uid)
			if bool(res.get("ok", false)):
				AudioManager.blip()
				show_toast(str(res["msg"]))
				_refresh_pack_views_after_action(true)
			else:
				show_toast(str(res["msg"]))
		)
		act_v.add_child(td_btn)

func flash_heal_glow() -> void:
	var ov := ColorRect.new()
	ov.name = "HealGlowFlash"
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.color = Color(0.36, 0.96, 0.68, 0.0)
	add_child(ov)
	var tw := create_tween()
	tw.tween_property(ov, "color:a", 0.28, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(ov, "color:a", 0.0, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(ov.queue_free)

func open_pack_modal(tab_override: String = "", silent: bool = false, tool_subtab_override: String = "") -> void:
	if not tab_override.is_empty():
		_pack_active_tab = tab_override
	elif not _window_panel.visible or _active_window_kind != "bag":
		_pack_active_tab = "all"
		_pack_search_text = ""
	if not tool_subtab_override.is_empty():
		_pack_tool_subtab = tool_subtab_override
	_open_window("Explorer's Pack  —  %d Gold" % GameState.gold, "bag", silent)
	if _window_scroll != null:
		_window_scroll.scroll_vertical = 0

	var collected := _collect_sorted_pack_entries(_pack_active_tab == "all")
	var all_entries: Array = collected["entries"]
	var cat_counts: Dictionary = collected["counts"]

	# Top Strip: Bag Capacity + Live Search Bar + Pin Draggable Backpack Dock Button!
	var bag_used := GameState.get_bag_used_slots()
	var bag_max := GameState.bag_capacity
	var bag_ratio := float(bag_used) / maxf(1.0, float(bag_max))
	var cap_panel := PanelContainer.new()
	var cap_brd := Color(0.96, 0.38, 0.32) if bag_used >= bag_max else (Color(0.98, 0.78, 0.32) if bag_ratio >= 0.82 else Color(0.56, 0.46, 0.28))
	var cap_bg := Color(0.26, 0.12, 0.10, 0.94) if bag_used >= bag_max else Color(0.16, 0.13, 0.10, 0.94)
	var cap_sb := _make_panel_style(cap_bg, cap_brd, 8, 1)
	cap_sb.content_margin_left = 10; cap_sb.content_margin_right = 8; cap_sb.content_margin_top = 5; cap_sb.content_margin_bottom = 5
	cap_panel.add_theme_stylebox_override("panel", cap_sb)
	_window_body.add_child(cap_panel)

	var cap_h := HBoxContainer.new()
	cap_h.add_theme_constant_override("separation", 8)
	cap_panel.add_child(cap_h)

	var cap_l := Label.new()
	cap_l.text = ("%s: %d / %d Slots (Max %d/stack)  •  Belt: %d" % [GameState.get_bag_tier_name(), bag_used, bag_max, GameState.MAX_BAG_STACK_SIZE, GameState.tool_belt_capacity]) if GameState.tool_belt_capacity > 0 else ("%s: %d / %d Slots (Max %d/stack)" % [GameState.get_bag_tier_name(), bag_used, bag_max, GameState.MAX_BAG_STACK_SIZE])
	cap_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_l.add_theme_font_size_override("font_size", 12)
	cap_l.add_theme_color_override("font_color", Color(1.0, 0.62, 0.56) if bag_used >= bag_max else (Color(1.0, 0.88, 0.44) if bag_ratio >= 0.82 else Color(0.94, 0.88, 0.74)))
	cap_h.add_child(cap_l)

	var search_ed := LineEdit.new()
	search_ed.placeholder_text = "Search pack..."
	search_ed.text = _pack_search_text
	search_ed.custom_minimum_size = Vector2(170, 28)
	search_ed.clear_button_enabled = true
	search_ed.add_theme_font_size_override("font_size", 12)
	var s_sb := _make_panel_style(Color(0.10, 0.08, 0.06, 0.96), Color(0.56, 0.46, 0.28), 6, 1)
	s_sb.content_margin_left = 8; s_sb.content_margin_right = 6; s_sb.content_margin_top = 2; s_sb.content_margin_bottom = 2
	search_ed.add_theme_stylebox_override("normal", s_sb)
	search_ed.add_theme_stylebox_override("focus", _make_panel_style(Color(0.12, 0.09, 0.06, 0.98), Color(0.96, 0.80, 0.36), 6, 2))
	var rebuild_grid_cb := [Callable()]
	search_ed.text_changed.connect(func(nt: String):
		_pack_search_text = nt
		if (rebuild_grid_cb[0] as Callable).is_valid():
			(rebuild_grid_cb[0] as Callable).call()
	)
	cap_h.add_child(search_ed)

	var bp_on := GameState.backpack_dock_visible
	var bp_btn := _make_btn(
		"✓ Backpack Dock: ON" if bp_on else "Pin Backpack Dock",
		Color(0.18, 0.42, 0.22) if bp_on else Color(0.24, 0.30, 0.44),
		Color(0.68, 0.96, 0.64) if bp_on else Color(0.76, 0.84, 0.98)
	)
	bp_btn.custom_minimum_size = Vector2(158, 28)
	bp_btn.add_theme_font_size_override("font_size", 11)
	bp_btn.tooltip_text = "Show a compact draggable Backpack grid right on your main screen!"
	bp_btn.pressed.connect(func():
		AudioManager.confirm()
		GameState.backpack_dock_visible = not GameState.backpack_dock_visible
		GameState.save_game()
		_refresh_backpack_dock()
		_refresh_quest_tracker_hud()
		open_pack_modal(_pack_active_tab, true)
	)
	cap_h.add_child(bp_btn)

	# MMORPG Category Tab Bar
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 4)
	_window_body.add_child(tab_bar)

	var tabs: Array[Dictionary] = [
		{"id": "all", "label": "All"},
		{"id": "tools", "label": "Tools"},
		{"id": "ores", "label": "Ores"},
		{"id": "harvest", "label": "Harvest"},
		{"id": "timber", "label": "Timber"},
		{"id": "cooked", "label": "Cooked"},
		{"id": "supplies", "label": "Supplies"},
		{"id": "bait", "label": "Bait"},
		{"id": "loot", "label": "Fish"},
		{"id": "key", "label": "Quest"},
		{"id": "books", "label": "Books"},
	]
	cat_counts["books"] = GameState.obtained_books.size()
	for tdef in tabs:
		var tid: String = str(tdef["id"])
		var cnt: int = int(cat_counts.get(tid, 0))
		var is_sel := (_pack_active_tab == tid)
		var tbtn := Button.new()
		tbtn.text = "%s (%d)" % [str(tdef["label"]), cnt]
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size = Vector2(0, 30)
		tbtn.add_theme_font_size_override("font_size", 11)
		var bg := Color(0.50, 0.36, 0.14) if is_sel else Color(0.19, 0.15, 0.11)
		var brd := Color(0.98, 0.82, 0.38) if is_sel else Color(0.46, 0.38, 0.26)
		tbtn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80) if is_sel else Color(0.84, 0.78, 0.68))
		tbtn.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.86))
		var sb_n := _make_panel_style(bg, brd, 7, 2 if is_sel else 1)
		sb_n.content_margin_left = 3; sb_n.content_margin_right = 3; sb_n.content_margin_top = 3; sb_n.content_margin_bottom = 3
		tbtn.add_theme_stylebox_override("normal", sb_n)
		tbtn.add_theme_stylebox_override("hover", _make_panel_style(bg.lightened(0.10), Color(0.98, 0.84, 0.44), 7, 2))
		tbtn.add_theme_stylebox_override("pressed", _make_panel_style(bg.darkened(0.08), brd, 7, 2))
		tbtn.pressed.connect(func():
			_pack_active_tab = tid
			_pack_selected_key = ""
			open_pack_modal(tid)
		)
		tab_bar.add_child(tbtn)

	# Books Tab keeps clean wide readable book cards!
	if _pack_active_tab == "books":
		if GameState.obtained_books.is_empty():
			var eb := Label.new()
			eb.text = "No books or letters collected yet! Browse Keeper Orin's bookcase in his Lore Cottage, or check your upstairs bedroom desk at home."
			eb.autowrap_mode = TextServer.AUTOWRAP_WORD
			eb.add_theme_font_size_override("font_size", 14)
			eb.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
			_window_body.add_child(eb)
		else:
			for bid: String in GameState.obtained_books:
				var bdef: Dictionary = GameState.BOOKS_DB.get(bid, {})
				if bdef.is_empty():
					continue
				if not _pack_search_text.strip_edges().is_empty() and not (_pack_search_text.strip_edges().to_lower() in str(bdef["title"]).to_lower()):
					continue
				var bcard := PanelContainer.new()
				var bcol: Color = bdef.get("cover_col", Color(0.32, 0.24, 0.16))
				var bsb := _make_panel_style(Color(0.20, 0.16, 0.12, 0.96), bcol.lightened(0.32), 10, 2)
				bsb.content_margin_left = 12; bsb.content_margin_right = 12; bsb.content_margin_top = 8; bsb.content_margin_bottom = 8
				bcard.add_theme_stylebox_override("panel", bsb)
				_window_body.add_child(bcard)
				var bh := HBoxContainer.new()
				bh.add_theme_constant_override("separation", 12)
				bcard.add_child(bh)
				var bv := VBoxContainer.new()
				bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bh.add_child(bv)
				var bt := Label.new()
				bt.text = "📖  %s" % str(bdef["title"])
				bt.add_theme_font_size_override("font_size", 15)
				bt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
				bv.add_child(bt)
				var bs := Label.new()
				bs.text = "%s  •  By %s  •  %d Pages" % [str(bdef.get("category", "Lore")), str(bdef.get("author", "Unknown")), (bdef.get("pages", []) as Array).size()]
				bs.add_theme_font_size_override("font_size", 12)
				bs.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68))
				bv.add_child(bs)
				var rbtn := _make_btn("Read Book", Color(0.34, 0.24, 0.12), Color(0.96, 0.80, 0.38))
				rbtn.custom_minimum_size = Vector2(104, 34)
				var bid_cap: String = bid
				rbtn.pressed.connect(func():
					AudioManager.confirm()
					open_book_reader(bid_cap)
				)
				bh.add_child(rbtn)
		return

	# Tool Sub-Tabs right inside Tools
	if _pack_active_tab == "tools":
		var tool_sub_counts := {"all_tools": 0, "fishing_rod": 0, "woodcutting_axe": 0, "harvesting_sickle": 0, "mining_pickaxe": 0, "hunting_bow": 0}
		for e in all_entries:
			if str(e["cat"]) == "tools":
				tool_sub_counts["all_tools"] = int(tool_sub_counts["all_tools"]) + 1
				var tk := GameState.get_tool_kind_for_item(str(e["id"]))
				if tk.is_empty() and str(e["meta"].get("kind", "")) in ["ammo", "trap"]:
					tk = "hunting_bow"
				if tool_sub_counts.has(tk):
					tool_sub_counts[tk] = int(tool_sub_counts[tk]) + 1
		var sub_bar := HBoxContainer.new()
		sub_bar.add_theme_constant_override("separation", 4)
		_window_body.add_child(sub_bar)
		for stdef in [
			{"id": "all_tools",         "label": "All Tools", "bg": Color(0.42, 0.32, 0.14), "brd": Color(0.96, 0.80, 0.38)},
			{"id": "fishing_rod",       "label": "Rods",      "bg": Color(0.14, 0.34, 0.50), "brd": Color(0.46, 0.84, 0.98)},
			{"id": "woodcutting_axe",   "label": "Axes",      "bg": Color(0.38, 0.24, 0.12), "brd": Color(0.92, 0.66, 0.34)},
			{"id": "harvesting_sickle", "label": "Sickles",   "bg": Color(0.14, 0.36, 0.24), "brd": Color(0.46, 0.90, 0.56)},
			{"id": "mining_pickaxe",    "label": "Pickaxes",  "bg": Color(0.24, 0.28, 0.38), "brd": Color(0.76, 0.84, 0.96)},
			{"id": "hunting_bow",       "label": "Hunting",   "bg": Color(0.40, 0.28, 0.14), "brd": Color(0.96, 0.74, 0.38)},
		]:
			var stid: String = str(stdef["id"])
			var s_sel := (_pack_tool_subtab == stid)
			var sbtn := Button.new()
			sbtn.text = "%s (%d)" % [str(stdef["label"]), int(tool_sub_counts.get(stid, 0))]
			sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sbtn.custom_minimum_size = Vector2(0, 26)
			sbtn.add_theme_font_size_override("font_size", 11)
			var sbg: Color = stdef["bg"] if s_sel else Color(0.16, 0.13, 0.10)
			var sbrd: Color = stdef["brd"] if s_sel else Color(0.40, 0.34, 0.25)
			sbtn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.86) if s_sel else Color(0.80, 0.76, 0.68))
			sbtn.add_theme_stylebox_override("normal", _make_panel_style(sbg, sbrd, 6, 2 if s_sel else 1))
			sbtn.add_theme_stylebox_override("hover", _make_panel_style(sbg.lightened(0.12), sbrd, 6, 2))
			var stid_cap := stid
			sbtn.pressed.connect(func():
				_pack_tool_subtab = stid_cap
				_pack_selected_key = ""
				open_pack_modal("tools", false, stid_cap)
			)
			sub_bar.add_child(sbtn)

	# 2-Pane Split Layout: Compact Adaptive Icon Tile Grid (Left) + Pinned Live Inspector Card (Right)!
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_window_body.add_child(split)

	var grid_frame := PanelContainer.new()
	grid_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_frame.size_flags_stretch_ratio = 1.75
	var gfsb := _make_panel_style(Color(0.10, 0.08, 0.06, 0.94), Color(0.52, 0.42, 0.24), 10, 1)
	gfsb.content_margin_left = 8; gfsb.content_margin_right = 8; gfsb.content_margin_top = 8; gfsb.content_margin_bottom = 8
	grid_frame.add_theme_stylebox_override("panel", gfsb)
	split.add_child(grid_frame)

	var grid_scroll := ScrollContainer.new()
	grid_scroll.custom_minimum_size = Vector2(0, 326 if _pack_active_tab == "tools" else 356)
	grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grid_frame.add_child(grid_scroll)

	var win_w_now := _window_panel.offset_right - _window_panel.offset_left
	var grid := GridContainer.new()
	grid.columns = 7 if win_w_now >= 860.0 else (6 if win_w_now >= 740.0 else (5 if win_w_now >= 640.0 else 4))
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid_scroll.add_child(grid)

	var insp_frame := PanelContainer.new()
	insp_frame.custom_minimum_size = Vector2(268, 326 if _pack_active_tab == "tools" else 356)
	var isb := _make_panel_style(Color(0.16, 0.12, 0.09, 0.98), Color(0.78, 0.62, 0.30), 10, 2)
	isb.content_margin_left = 10; isb.content_margin_right = 10; isb.content_margin_top = 10; isb.content_margin_bottom = 10
	insp_frame.add_theme_stylebox_override("panel", isb)
	split.add_child(insp_frame)

	_pack_inspector_box = VBoxContainer.new()
	_pack_inspector_box.add_theme_constant_override("separation", 6)
	insp_frame.add_child(_pack_inspector_box)

	var do_populate_grid := func() -> void:
		for ch in grid.get_children():
			ch.queue_free()
		var q_filter := _pack_search_text.strip_edges().to_lower()
		var slots: Array[Dictionary] = []
		for e in all_entries:
			var item_id: String = str(e["id"])
			var meta: Dictionary = e["meta"]
			var cat: String = str(e["cat"])
			if _pack_active_tab != "all" and cat != _pack_active_tab:
				continue
			if _pack_active_tab == "tools" and _pack_tool_subtab != "all_tools":
				var ftk := GameState.get_tool_kind_for_item(item_id)
				if ftk.is_empty() and str(meta.get("kind", "")) in ["ammo", "trap"]:
					ftk = "hunting_bow"
				if ftk != _pack_tool_subtab:
					continue
			if not q_filter.is_empty() and not (q_filter in str(meta["name"]).to_lower() or q_filter in str(meta.get("desc", "")).to_lower()):
				continue
			if str(meta.get("kind", "")) == "fish":
				var sp_trophies := GameState.get_fish_by_species(item_id, true, false)
				var ti := 0
				for tf in sp_trophies:
					ti += 1
					slots.append({
						"key": "trophy_%s_%d" % [item_id, ti],
						"id": item_id, "qty": 1, "meta": meta, "cat": cat,
						"is_trophy": true,
						"trophy_lb": float(tf["weight_lb"]),
						"trophy_in": float(tf["length_in"]),
						"trophy_gold": int(tf["sell_gold"]),
					})
				var regs := GameState.get_fish_by_species(item_id, false, true)
				if not regs.is_empty():
					var tot_g := 0
					for rf in regs:
						tot_g += int(rf["sell_gold"])
					var rem_f: int = regs.size()
					var f_si := 0
					while rem_f > 0:
						var chunk_f := mini(rem_f, GameState.MAX_BAG_STACK_SIZE)
						slots.append({
							"key": "fish_%s__s%d" % [item_id, f_si],
							"id": item_id, "qty": chunk_f, "total_qty": regs.size(), "meta": meta, "cat": cat,
							"is_trophy": false, "fish_regs": regs, "fish_total_gold": tot_g,
						})
						rem_f -= chunk_f
						f_si += 1
			else:
				var tot_q: int = int(e["qty"])
				var max_st := GameState.MAX_BAG_STACK_SIZE if str(meta.get("kind", "")) != "quest" else 999999
				var rem_q := tot_q
				var s_idx := 0
				while rem_q > 0:
					var chunk := mini(rem_q, max_st)
					slots.append({
						"key": item_id if s_idx == 0 else ("%s__s%d" % [item_id, s_idx]),
						"id": item_id, "qty": chunk, "total_qty": tot_q, "meta": meta, "cat": cat, "is_trophy": false,
					})
					rem_q -= chunk
					s_idx += 1
		if slots.is_empty():
			_populate_pack_inspector({})
			var nl := Label.new()
			nl.text = ("No items match \"%s\"." % _pack_search_text.strip_edges()) if not q_filter.is_empty() else "No items in this category yet."
			nl.add_theme_font_size_override("font_size", 13)
			nl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.68))
			grid.add_child(nl)
			return
		var sel_slot: Dictionary = slots[0]
		var found_sel := false
		for s in slots:
			if str(s["key"]) == _pack_selected_key:
				sel_slot = s
				found_sel = true
				break
		if not found_sel:
			_pack_selected_key = str(sel_slot["key"])
		var tile_nodes: Dictionary = {}
		for s in slots:
			var skey: String = str(s["key"])
			var s_cap: Dictionary = s
			var tile := _make_pack_slot_tile(
				s, 64, skey == _pack_selected_key,
				func():
					_pack_selected_key = skey
					AudioManager.blip()
					for tk in tile_nodes.keys():
						var tn: PanelContainer = tile_nodes[tk]["node"]
						var td: Dictionary = tile_nodes[tk]["slot"]
						var is_sel_now := (str(tk) == _pack_selected_key)
						var cm_t := _pack_category_meta(str(td["cat"]))
						var bd_t := _get_pack_item_badge(str(td["id"]), td["meta"], bool(td.get("is_trophy", false)))
						var b_brd: Color = bd_t["border"] if not bd_t.is_empty() else (cm_t["border"] as Color).lerp(Color(0.58, 0.48, 0.32), 0.38)
						var nsb := _make_panel_style(
							Color(0.28, 0.22, 0.12, 0.98) if is_sel_now else (Color(0.22, 0.18, 0.10, 0.96) if bool(td.get("is_trophy", false)) else Color(0.15, 0.12, 0.09, 0.96)),
							Color(1.0, 0.88, 0.36) if is_sel_now else b_brd,
							8, 2 if (is_sel_now or bool(td.get("is_trophy", false)) or not bd_t.is_empty()) else 1
						)
						nsb.content_margin_left = 2; nsb.content_margin_right = 2; nsb.content_margin_top = 2; nsb.content_margin_bottom = 2
						tn.add_theme_stylebox_override("panel", nsb)
					_populate_pack_inspector(s_cap),
				func():
					_pack_selected_key = skey
					if not bool(s_cap.get("is_trophy", false)):
						_trigger_pack_item_primary_action(str(s_cap["id"]), s_cap["meta"], true)
			)
			tile_nodes[skey] = {"node": tile, "slot": s}
			grid.add_child(tile)
		var min_slots := grid.columns * 5
		var pad_grid := maxi(0, min_slots - slots.size())
		for _pg in range(pad_grid):
			var es := PanelContainer.new()
			es.custom_minimum_size = Vector2(64, 64)
			es.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.06, 0.05, 0.70), Color(0.30, 0.24, 0.16, 0.48), 8, 1))
			es.mouse_filter = Control.MOUSE_FILTER_IGNORE
			grid.add_child(es)
		_populate_pack_inspector(sel_slot)

	rebuild_grid_cb[0] = do_populate_grid
	do_populate_grid.call()

	var foot := Label.new()
	foot.text = "Click any slot to inspect  •  Double-click a slot for instant Equip / Eat / Heal / Light / Read  •  Gold: %d G" % GameState.gold
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 11)
	foot.add_theme_color_override("font_color", Color(0.84, 0.76, 0.56))
	_window_body.add_child(foot)

# ==============================================================================
# DRAGGABLE CORNER SKILLS DOCK (ZERO CLIPPING ON ANY SCREEN + MOUSE & TOUCH DRAG)
# ==============================================================================
func _build_skills_dock() -> void:
	_skills_dock_panel = PanelContainer.new()
	_skills_dock_panel.name = "RuneScapeSkillsDock"
	_skills_dock_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_skills_dock_panel.custom_minimum_size = Vector2(236, 0)
	_skills_dock_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := _make_panel_style(Color(0.11, 0.09, 0.06, 0.95), Color(0.86, 0.68, 0.34), 11, 2)
	st.content_margin_left = 8; st.content_margin_right = 8; st.content_margin_top = 6; st.content_margin_bottom = 6
	_skills_dock_panel.add_theme_stylebox_override("panel", st)
	_skills_dock_panel.visible = false
	_skills_dock_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ((ev as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP or (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN):
			_skills_dock_panel.accept_event()
	)
	add_child(_skills_dock_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	_skills_dock_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 4)
	v.add_child(hdr)

	var title_l := Label.new()
	title_l.text = "⋮⋮ SKILLS"
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.add_theme_font_size_override("font_size", 11)
	title_l.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	_wire_dock_drag(title_l, _skills_dock_panel, "skills")
	hdr.add_child(title_l)

	var exp_b := _make_btn("⤢", Color(0.20, 0.24, 0.34), Color(0.74, 0.84, 0.98))
	exp_b.custom_minimum_size = Vector2(22, 18)
	exp_b.add_theme_font_size_override("font_size", 11)
	exp_b.tooltip_text = "Open Full Skills Window"
	exp_b.pressed.connect(func(): open_skills_modal())
	hdr.add_child(exp_b)

	var hide_b := _make_btn("×", Color(0.32, 0.14, 0.12), Color(0.86, 0.50, 0.42))
	hide_b.custom_minimum_size = Vector2(22, 18)
	hide_b.add_theme_font_size_override("font_size", 11)
	hide_b.pressed.connect(func():
		GameState.skills_dock_visible = false
		GameState.save_game()
		_refresh_skills_dock()
		_reposition_floating_docks()
	)
	hdr.add_child(hide_b)

	_skills_dock_grid = GridContainer.new()
	_skills_dock_grid.columns = 2
	_skills_dock_grid.add_theme_constant_override("h_separation", 4)
	_skills_dock_grid.add_theme_constant_override("v_separation", 4)
	v.add_child(_skills_dock_grid)

	_skills_dock_total_lbl = Label.new()
	_skills_dock_total_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skills_dock_total_lbl.add_theme_font_size_override("font_size", 11)
	_skills_dock_total_lbl.add_theme_color_override("font_color", Color(0.92, 0.84, 0.62))
	v.add_child(_skills_dock_total_lbl)

func _refresh_skills_dock() -> void:
	if _skills_dock_panel == null or _skills_dock_grid == null:
		return
	var show_dock := GameState.skills_dock_visible and not _battle_active and not AudioManager.cutscene_active
	_skills_dock_panel.visible = show_dock
	if not show_dock:
		_reposition_floating_docks()
		return
	for c in _skills_dock_grid.get_children():
		_skills_dock_grid.remove_child(c)
		c.queue_free()
	var skill_order: Array[String] = ["woodcutting", "fishing", "harvesting", "mining", "hunting", "cooking", "kindling", "alchemy"]
	var total_lvl := 0
	for sk_id in skill_order:
		if not GameState.skills.has(sk_id):
			continue
		var sk: Dictionary = GameState.skills[sk_id]
		var unl := bool(sk.get("unlocked", false))
		var lvl := int(sk.get("level", 1))
		var xp := int(sk.get("xp", 0))
		var nxt := GameState.xp_for_level(mini(99, lvl + 1))
		if unl:
			total_lvl += lvl
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := _make_panel_style(Color(0.20, 0.16, 0.11, 0.96) if unl else Color(0.14, 0.12, 0.09, 0.78), Color(0.68, 0.54, 0.28) if unl else Color(0.36, 0.30, 0.22), 6, 1)
		csb.content_margin_left = 5; csb.content_margin_right = 6; csb.content_margin_top = 3; csb.content_margin_bottom = 3
		cell.add_theme_stylebox_override("panel", csb)
		cell.tooltip_text = ("%s — Lv.%d/99\nXP: %d (Next: %d XP)\nClick to open Skill Guide" % [str(sk["name"]), lvl, xp, maxi(0, nxt - xp)]) if unl else ("%s (Locked)" % str(sk["name"]))
		if unl:
			cell.mouse_filter = Control.MOUSE_FILTER_STOP
			cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var sk_cap := sk_id
			cell.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					cell.accept_event()
					AudioManager.confirm()
					open_skill_guide_modal(sk_cap)
			)
		_skills_dock_grid.add_child(cell)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 5)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(hb)
		var ict := _get_skill_icon(sk_id)
		if ict != null:
			var tr := TextureRect.new()
			tr.texture = ict
			tr.custom_minimum_size = Vector2(20, 20)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.modulate = Color.WHITE if unl else Color(0.55, 0.50, 0.45, 0.65)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(tr)
		var lv_l := Label.new()
		lv_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lv_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lv_l.text = ("%d/99" % lvl) if unl else "Locked"
		lv_l.add_theme_font_size_override("font_size", 12)
		lv_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42) if unl else Color(0.56, 0.52, 0.46))
		hb.add_child(lv_l)
	if _skills_dock_total_lbl != null:
		_skills_dock_total_lbl.text = "Total Level: %d" % total_lvl
	call_deferred("_reposition_floating_docks")

# ==============================================================================
# DRAGGABLE CORNER BACKPACK DOCK (COMPACT 4-COL GRID, SEARCH & QUICK-USE!)
# ==============================================================================
func _build_backpack_dock() -> void:
	_backpack_dock_panel = PanelContainer.new()
	_backpack_dock_panel.name = "DraggableBackpackDock"
	_backpack_dock_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_backpack_dock_panel.custom_minimum_size = Vector2(248, 0)
	_backpack_dock_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := _make_panel_style(Color(0.11, 0.09, 0.06, 0.95), Color(0.86, 0.68, 0.34), 11, 2)
	st.content_margin_left = 8; st.content_margin_right = 8; st.content_margin_top = 6; st.content_margin_bottom = 6
	_backpack_dock_panel.add_theme_stylebox_override("panel", st)
	_backpack_dock_panel.visible = false
	_backpack_dock_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ((ev as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP or (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN):
			_backpack_dock_panel.accept_event()
	)
	add_child(_backpack_dock_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	_backpack_dock_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 4)
	v.add_child(hdr)

	var title_l := Label.new()
	title_l.text = "⋮⋮ BACKPACK"
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.add_theme_font_size_override("font_size", 11)
	title_l.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	_wire_dock_drag(title_l, _backpack_dock_panel, "backpack")
	hdr.add_child(title_l)

	var exp_b := _make_btn("⤢", Color(0.20, 0.24, 0.34), Color(0.74, 0.84, 0.98))
	exp_b.custom_minimum_size = Vector2(22, 18)
	exp_b.add_theme_font_size_override("font_size", 11)
	exp_b.tooltip_text = "Open Full Explorer's Pack"
	exp_b.pressed.connect(func(): open_pack_modal())
	hdr.add_child(exp_b)

	var hide_b := _make_btn("×", Color(0.32, 0.14, 0.12), Color(0.86, 0.50, 0.42))
	hide_b.custom_minimum_size = Vector2(22, 18)
	hide_b.add_theme_font_size_override("font_size", 11)
	hide_b.pressed.connect(func():
		GameState.backpack_dock_visible = false
		GameState.save_game()
		_refresh_backpack_dock()
		_refresh_quest_tracker_hud()
	)
	hdr.add_child(hide_b)

	_backpack_dock_search_edit = LineEdit.new()
	_backpack_dock_search_edit.placeholder_text = "Search backpack..."
	_backpack_dock_search_edit.custom_minimum_size = Vector2(0, 24)
	_backpack_dock_search_edit.clear_button_enabled = true
	_backpack_dock_search_edit.add_theme_font_size_override("font_size", 11)
	var bssb := _make_panel_style(Color(0.08, 0.06, 0.05, 0.96), Color(0.50, 0.40, 0.24), 6, 1)
	bssb.content_margin_left = 7; bssb.content_margin_right = 5; bssb.content_margin_top = 1; bssb.content_margin_bottom = 1
	_backpack_dock_search_edit.add_theme_stylebox_override("normal", bssb)
	_backpack_dock_search_edit.add_theme_stylebox_override("focus", _make_panel_style(Color(0.11, 0.08, 0.05, 0.98), Color(0.96, 0.80, 0.36), 6, 1))
	_backpack_dock_search_edit.text_changed.connect(func(nt: String):
		_backpack_dock_search_text = nt
		_refresh_backpack_dock_grid_only()
	)
	v.add_child(_backpack_dock_search_edit)

	var fbar := HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 3)
	v.add_child(fbar)
	_backpack_dock_filter_btns.clear()
	for fd in [
		{"id": "all", "label": "All"},
		{"id": "tools", "label": "Tools"},
		{"id": "food", "label": "Food"},
		{"id": "loot", "label": "Loot"},
	]:
		var fid: String = str(fd["id"])
		var fb := Button.new()
		fb.text = str(fd["label"])
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 22)
		fb.add_theme_font_size_override("font_size", 10)
		var fid_cap := fid
		fb.pressed.connect(func():
			_backpack_dock_filter = fid_cap
			_refresh_backpack_dock()
			_refresh_quest_tracker_hud()
		)
		fbar.add_child(fb)
		_backpack_dock_filter_btns[fid] = fb

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(228, 222)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)

	_backpack_dock_grid = GridContainer.new()
	_backpack_dock_grid.columns = 4
	_backpack_dock_grid.add_theme_constant_override("h_separation", 4)
	_backpack_dock_grid.add_theme_constant_override("v_separation", 4)
	sc.add_child(_backpack_dock_grid)

	_backpack_dock_action_bar = PanelContainer.new()
	var asb := _make_panel_style(Color(0.16, 0.13, 0.09, 0.96), Color(0.74, 0.58, 0.28), 6, 1)
	asb.content_margin_left = 6; asb.content_margin_right = 5; asb.content_margin_top = 3; asb.content_margin_bottom = 3
	_backpack_dock_action_bar.add_theme_stylebox_override("panel", asb)
	_backpack_dock_action_bar.visible = false
	v.add_child(_backpack_dock_action_bar)

	_backpack_dock_action_row = HBoxContainer.new()
	_backpack_dock_action_row.add_theme_constant_override("separation", 5)
	_backpack_dock_action_bar.add_child(_backpack_dock_action_row)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	v.add_child(foot)

	_backpack_dock_slots_lbl = Label.new()
	_backpack_dock_slots_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_backpack_dock_slots_lbl.add_theme_font_size_override("font_size", 11)
	_backpack_dock_slots_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64))
	foot.add_child(_backpack_dock_slots_lbl)

	_backpack_dock_gold_lbl = Label.new()
	_backpack_dock_gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_backpack_dock_gold_lbl.add_theme_font_size_override("font_size", 11)
	_backpack_dock_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40))
	foot.add_child(_backpack_dock_gold_lbl)

func _refresh_backpack_dock() -> void:
	if _backpack_dock_panel == null or _backpack_dock_grid == null:
		return
	var show_dock := GameState.backpack_dock_visible and not _battle_active and not AudioManager.cutscene_active
	_backpack_dock_panel.visible = show_dock
	if not show_dock:
		return
	for fid in _backpack_dock_filter_btns.keys():
		var fb: Button = _backpack_dock_filter_btns[fid]
		var sel := (str(fid) == _backpack_dock_filter)
		fb.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80) if sel else Color(0.78, 0.72, 0.62))
		var sb := _make_panel_style(Color(0.46, 0.34, 0.14) if sel else Color(0.18, 0.14, 0.10), Color(0.96, 0.80, 0.36) if sel else Color(0.42, 0.34, 0.24), 5, 1)
		sb.content_margin_left = 2; sb.content_margin_right = 2; sb.content_margin_top = 1; sb.content_margin_bottom = 1
		fb.add_theme_stylebox_override("normal", sb)
		fb.add_theme_stylebox_override("hover", _make_panel_style(Color(0.54, 0.40, 0.18) if sel else Color(0.24, 0.19, 0.14), Color(0.98, 0.84, 0.42), 5, 1))
	_refresh_backpack_dock_grid_only()
	if _backpack_dock_slots_lbl != null:
		_backpack_dock_slots_lbl.text = "Slots: %d / %d" % [GameState.get_bag_used_slots(), GameState.bag_capacity]
	if _backpack_dock_gold_lbl != null:
		_backpack_dock_gold_lbl.text = "%d Gold" % GameState.gold
	call_deferred("_reposition_floating_docks")

func _refresh_backpack_dock_grid_only() -> void:
	if _backpack_dock_grid == null:
		return
	for c in _backpack_dock_grid.get_children():
		_backpack_dock_grid.remove_child(c)
		c.queue_free()
	var collected := _collect_sorted_pack_entries(true)
	var entries: Array = collected["entries"]
	var q_f := _backpack_dock_search_text.strip_edges().to_lower()
	var shown: Array[Dictionary] = []
	for e in entries:
		var cat: String = str(e["cat"])
		var meta: Dictionary = e["meta"]
		if _backpack_dock_filter == "tools" and cat != "tools":
			continue
		elif _backpack_dock_filter == "food" and not (cat in ["cooked", "harvest", "supplies"]):
			continue
		elif _backpack_dock_filter == "loot" and not (cat in ["loot", "ores", "timber", "key", "bait"]):
			continue
		if not q_f.is_empty() and not (q_f in str(meta["name"]).to_lower()):
			continue
		var tot_dq: int = int(e["qty"])
		var max_dst := GameState.MAX_BAG_STACK_SIZE if str(meta.get("kind", "")) != "quest" else 999999
		var rem_dq := tot_dq
		var d_si := 0
		while rem_dq > 0:
			var chunk_d := mini(rem_dq, max_dst)
			shown.append({
				"key": str(e["id"]) if d_si == 0 else ("%s__s%d" % [str(e["id"]), d_si]),
				"id": str(e["id"]), "qty": chunk_d, "total_qty": tot_dq, "meta": meta, "cat": cat, "is_trophy": false,
			})
			rem_dq -= chunk_d
			d_si += 1

	var sel_found: Dictionary = {}
	for s in shown:
		var sid: String = str(s["id"])
		var s_cap: Dictionary = s
		var is_s := (sid == _backpack_dock_selected_id)
		if is_s:
			sel_found = s
		var tile := _make_pack_slot_tile(
			s, 51, is_s,
			func():
				_backpack_dock_selected_id = sid
				AudioManager.blip()
				_refresh_backpack_dock_grid_only(),
			func():
				_backpack_dock_selected_id = sid
				_trigger_pack_item_primary_action(sid, s_cap["meta"], false)
		)
		_backpack_dock_grid.add_child(tile)

	# Pad with subtle empty leather slots up to 16 (4x4) so the backpack always feels crisp & grounded!
	var pad_n := maxi(0, 16 - shown.size())
	for _p in range(pad_n):
		var emp := PanelContainer.new()
		emp.custom_minimum_size = Vector2(51, 51)
		emp.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.07, 0.05, 0.72), Color(0.30, 0.24, 0.16, 0.55), 7, 1))
		emp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_backpack_dock_grid.add_child(emp)

	if _backpack_dock_action_bar != null and _backpack_dock_action_row != null:
		for c in _backpack_dock_action_row.get_children():
			_backpack_dock_action_row.remove_child(c)
			c.queue_free()
		if sel_found.is_empty():
			_backpack_dock_action_bar.visible = false
		else:
			_backpack_dock_action_bar.visible = true
			var sl := Label.new()
			sl.text = str(sel_found["meta"]["name"])
			sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			sl.add_theme_font_size_override("font_size", 11)
			sl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.64))
			_backpack_dock_action_row.add_child(sl)
			_populate_pack_item_actions(_backpack_dock_action_row, str(sel_found["id"]), sel_found["meta"], false, true)
	call_deferred("_reposition_floating_docks")


# ==============================================================================
# CLIENT-ONLY TRACKED QUEST HUD CARD (BENEATH MINIMAP — LIVE DISTANCE & DIRECTION)
# ==============================================================================
func _build_quest_tracker_hud() -> void:
	_quest_tracker_panel = PanelContainer.new()
	_quest_tracker_panel.name = "TrackedQuestHUD"
	_quest_tracker_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quest_tracker_panel.offset_left = -230
	_quest_tracker_panel.offset_right = -12
	_quest_tracker_panel.offset_top = 252
	_quest_tracker_panel.offset_bottom = 252
	_quest_tracker_panel.grow_vertical = Control.GROW_DIRECTION_END
	_quest_tracker_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := _make_panel_style(Color(0.11, 0.09, 0.06, 0.92), Color(0.92, 0.74, 0.30), 10, 2)
	st.content_margin_left = 9; st.content_margin_right = 8; st.content_margin_top = 6; st.content_margin_bottom = 6
	_quest_tracker_panel.add_theme_stylebox_override("panel", st)
	_quest_tracker_panel.visible = false
	_quest_tracker_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_quest_tracker_panel.accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_quest_tracker_panel.accept_event()
				open_quests_modal("active")
	)
	add_child(_quest_tracker_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	_quest_tracker_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 4)
	v.add_child(hdr)

	var tag := Label.new()
	tag.text = "★ TRACKED QUEST"
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.add_theme_font_size_override("font_size", 10)
	tag.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_child(tag)

	var xb := _make_btn("×", Color(0.32, 0.14, 0.12), Color(0.86, 0.50, 0.42))
	xb.custom_minimum_size = Vector2(20, 17)
	xb.add_theme_font_size_override("font_size", 10)
	xb.tooltip_text = "Hide quest box (keeps navigation arrow active)"
	xb.pressed.connect(func():
		AudioManager.blip()
		_quest_tracker_box_hidden = true
		_refresh_quest_tracker_hud()
		show_toast("Quest box hidden — navigation arrow stays active (manage in Quests).")
	)
	hdr.add_child(xb)

	_quest_tracker_title_lbl = Label.new()
	_quest_tracker_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_quest_tracker_title_lbl.add_theme_font_size_override("font_size", 12)
	_quest_tracker_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78))
	_quest_tracker_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_quest_tracker_title_lbl)

	_quest_tracker_obj_lbl = Label.new()
	_quest_tracker_obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_quest_tracker_obj_lbl.add_theme_font_size_override("font_size", 10)
	_quest_tracker_obj_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.72))
	_quest_tracker_obj_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_quest_tracker_obj_lbl)

	_quest_tracker_dir_lbl = Label.new()
	_quest_tracker_dir_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_quest_tracker_dir_lbl.add_theme_font_size_override("font_size", 11)
	_quest_tracker_dir_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.64))
	_quest_tracker_dir_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_quest_tracker_dir_lbl)

func _refresh_quest_tracker_hud() -> void:
	if _quest_tracker_panel == null:
		return
	var tq := GameState.get_tracked_quest_entry()
	if tq.is_empty():
		_quest_tracker_box_hidden = false
	var show_q := (not tq.is_empty()) and (not _quest_tracker_box_hidden) and (not _battle_active) and (not AudioManager.cutscene_active)
	_quest_tracker_panel.visible = show_q
	if not show_q:
		return
	if _quest_tracker_title_lbl != null:
		_quest_tracker_title_lbl.text = str(tq.get("title", "Quest"))
	if _quest_tracker_obj_lbl != null:
		_quest_tracker_obj_lbl.text = str(tq.get("objective", ""))
	_update_quest_tracker_live_dir()

func _update_quest_tracker_live_dir() -> void:
	if _quest_tracker_dir_lbl == null:
		return
	if _local_player != null and is_instance_valid(_local_player) and _local_player.get("tracked_quest_has_target") == true:
		var dist := int(round(float(_local_player.get("tracked_quest_dist_m"))))
		var hint := str(_local_player.get("tracked_quest_nav_hint"))
		if dist <= 3:
			_quest_tracker_dir_lbl.text = "➤ Arrived: %s" % hint
		else:
			_quest_tracker_dir_lbl.text = "➤ %s (%dm)" % [hint, dist]
	else:
		var tq := GameState.get_tracked_quest_entry()
		_quest_tracker_dir_lbl.text = "➤ %s" % str(tq.get("region", "Solara"))

func open_skills_modal(silent: bool = false) -> void:
	_open_window("Meadowborn Skills (Lv. 1–99 Mastery)", "skills", silent)
	if _window_scroll != null:
		_window_scroll.scroll_vertical = 0

	var skill_order: Array[String] = ["woodcutting", "fishing", "harvesting", "mining", "hunting", "cooking", "kindling", "alchemy"]
	var total_lvl := 0
	for sid_t in skill_order:
		if GameState.skills.has(sid_t) and bool(GameState.skills[sid_t].get("unlocked", false)):
			total_lvl += int(GameState.skills[sid_t].get("level", 1))

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	_window_body.add_child(top_bar)

	var hint_lbl := Label.new()
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.text = "Total Level: %d  •  Click any unlocked skill for its Level & Mastery Guide." % total_lvl
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.add_theme_color_override("font_color", Color(0.92, 0.85, 0.66))
	top_bar.add_child(hint_lbl)

	var dock_on := GameState.skills_dock_visible
	var dock_btn := _make_btn(
		"✓ Skills Dock: ON (Top-Left)" if dock_on else "Pin Skills Dock (Top-Left)",
		Color(0.18, 0.42, 0.22) if dock_on else Color(0.24, 0.30, 0.44),
		Color(0.68, 0.96, 0.64) if dock_on else Color(0.76, 0.84, 0.98)
	)
	dock_btn.custom_minimum_size = Vector2(215, 30)
	dock_btn.add_theme_font_size_override("font_size", 12)
	dock_btn.pressed.connect(func():
		AudioManager.confirm()
		GameState.skills_dock_visible = not GameState.skills_dock_visible
		GameState.save_game()
		_refresh_skills_dock()
		open_skills_modal(true)
	)
	top_bar.add_child(dock_btn)

	# Sleek Compact 3-Column Grid — ALL skills fit cleanly with ZERO vertical scrolling!
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_window_body.add_child(grid)

	var lock_hints: Dictionary = {
		"woodcutting": "Old Garrick (Willowmist Cabin)",
		"hunting": "Huntsman Dain (Timberland Camp)",
		"fishing": "Angler Barnaby (West Riverbank)",
		"harvesting": "Herbalist Fern (East Cottage)",
		"mining": "Foothills Quarry Mentor",
		"cooking": "Grandma Maren (Hearth Kitchen)",
		"kindling": "Emberkeeper Torin (East Route)",
		"alchemy": "Apothecary Vespera (East Cabin)",
	}

	for sk_id: String in skill_order:
		if not GameState.skills.has(sk_id):
			continue
		var sk: Dictionary = GameState.skills[sk_id]
		var is_unlocked := bool(sk.get("unlocked", false))
		var lvl: int = int(sk["level"])
		var xp: int = int(sk["xp"])
		var cur_base := GameState.xp_for_level(lvl)
		var next_xp := GameState.xp_for_level(mini(99, lvl + 1))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var normal_sb := _make_panel_style(Color(0.22, 0.18, 0.13), Color(0.84, 0.68, 0.34), 8, 2)
		var hover_sb := _make_panel_style(Color(0.29, 0.23, 0.15), Color(1.0, 0.88, 0.46), 8, 2)
		normal_sb.content_margin_left = 9; normal_sb.content_margin_right = 9; normal_sb.content_margin_top = 7; normal_sb.content_margin_bottom = 7
		hover_sb.content_margin_left = 9; hover_sb.content_margin_right = 9; hover_sb.content_margin_top = 7; hover_sb.content_margin_bottom = 7
		if is_unlocked:
			card.add_theme_stylebox_override("panel", normal_sb)
			card.mouse_filter = Control.MOUSE_FILTER_STOP
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var target_sk: String = sk_id
			card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", hover_sb))
			card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", normal_sb))
			card.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton:
					var mb := ev as InputEventMouseButton
					if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
						AudioManager.confirm()
						open_skill_guide_modal(target_sk)
			)
		else:
			var lock_sb := _make_panel_style(Color(0.15, 0.13, 0.11, 0.86), Color(0.42, 0.36, 0.26), 8, 1)
			lock_sb.content_margin_left = 9; lock_sb.content_margin_right = 9; lock_sb.content_margin_top = 7; lock_sb.content_margin_bottom = 7
			card.add_theme_stylebox_override("panel", lock_sb)
		grid.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(v)

		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 6)
		hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(hdr)

		var ic_tex := _get_skill_icon(sk_id)
		if ic_tex != null:
			var ic := TextureRect.new()
			ic.texture = ic_tex
			ic.custom_minimum_size = Vector2(22, 22)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.modulate = Color.WHITE if is_unlocked else Color(0.55, 0.52, 0.48, 0.72)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hdr.add_child(ic)

		var l1 := Label.new()
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_unlocked:
			l1.text = "%s  Lv.%d" % [str(sk["name"]), lvl]
			l1.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
		else:
			l1.text = "%s" % str(sk["name"])
			l1.add_theme_color_override("font_color", Color(0.66, 0.60, 0.50))
		l1.add_theme_font_size_override("font_size", 14)
		hdr.add_child(l1)

		if is_unlocked:
			var guide_cue := Label.new()
			guide_cue.text = "▸"
			guide_cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
			guide_cue.add_theme_font_size_override("font_size", 12)
			guide_cue.add_theme_color_override("font_color", Color(0.66, 0.94, 0.62))
			hdr.add_child(guide_cue)

			var bar := ProgressBar.new()
			bar.min_value = 0.0
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if lvl >= 99:
				bar.max_value = 100.0
				bar.value = 100.0
			else:
				bar.max_value = maxf(1.0, float(next_xp - cur_base))
				bar.value = float(xp - cur_base)
			bar.custom_minimum_size = Vector2(0, 10)
			_style_bar(bar, Color(0.96, 0.78, 0.22) if lvl >= 99 else Color(0.90, 0.68, 0.18))
			v.add_child(bar)

			var l2 := Label.new()
			l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
			l2.text = ("★ MAX (99) • %d XP" % xp) if lvl >= 99 else ("%d XP • Next: %d" % [xp, maxi(0, next_xp - xp)])
			l2.add_theme_font_size_override("font_size", 11)
			l2.add_theme_color_override("font_color", Color(0.88, 0.84, 0.74))
			v.add_child(l2)
		else:
			var lock_l := Label.new()
			lock_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock_l.text = "Locked • %s" % str(lock_hints.get(sk_id, "Unlock via mentor quest"))
			lock_l.autowrap_mode = TextServer.AUTOWRAP_WORD
			lock_l.add_theme_font_size_override("font_size", 11)
			lock_l.add_theme_color_override("font_color", Color(0.62, 0.56, 0.46))
			v.add_child(lock_l)

	# Show upcoming locked skills (2 remaining — Alchemy is already live above!)
	var upcoming: Array[String] = ["Crafting", "Taming"]
	for uname: String in upcoming:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var up_sb := _make_panel_style(Color(0.14, 0.12, 0.10, 0.72), Color(0.38, 0.32, 0.24), 8, 1)
		up_sb.content_margin_left = 9; up_sb.content_margin_right = 9; up_sb.content_margin_top = 7; up_sb.content_margin_bottom = 7
		card.add_theme_stylebox_override("panel", up_sb)
		grid.add_child(card)
		var l := Label.new()
		l.text = "%s\n(Coming Soon)" % uname
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Color(0.58, 0.54, 0.46))
		card.add_child(l)

func _add_skill_guide_row(parent: VBoxContainer, req_lvl: int, cur_lvl: int, icon_tex: Texture2D, title: String, subtitle: String, badge_text: String = "", badge_col: Color = Color(0.56, 0.94, 0.56)) -> void:
	var unlocked: bool = (cur_lvl >= req_lvl)
	var row_p := PanelContainer.new()
	row_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := _make_panel_style(
		Color(0.20, 0.17, 0.12, 0.96) if unlocked else Color(0.14, 0.12, 0.10, 0.78),
		Color(0.64, 0.54, 0.30) if unlocked else Color(0.36, 0.31, 0.24),
		8, 1
	)
	sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 7; sb.content_margin_bottom = 7
	row_p.add_theme_stylebox_override("panel", sb)
	parent.add_child(row_p)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	row_p.add_child(h)

	# Level Pill (OSRS-style)
	var lv_p := PanelContainer.new()
	lv_p.custom_minimum_size = Vector2(68, 30)
	var lv_sb := _make_panel_style(
		Color(0.16, 0.34, 0.18, 0.95) if unlocked else Color(0.24, 0.18, 0.14, 0.90),
		Color(0.48, 0.88, 0.46) if unlocked else Color(0.52, 0.42, 0.32),
		6, 1
	)
	lv_sb.content_margin_left = 4; lv_sb.content_margin_right = 4; lv_sb.content_margin_top = 2; lv_sb.content_margin_bottom = 2
	lv_p.add_theme_stylebox_override("panel", lv_sb)
	h.add_child(lv_p)

	var lv_l := Label.new()
	lv_l.text = ("✓ Lv.%d" % req_lvl) if unlocked else ("Lv.%d" % req_lvl)
	lv_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lv_l.add_theme_font_size_override("font_size", 12)
	lv_l.add_theme_color_override("font_color", Color(0.76, 1.0, 0.70) if unlocked else Color(0.76, 0.66, 0.54))
	lv_p.add_child(lv_l)

	# Item / Skill Icon
	if icon_tex != null:
		var ic := TextureRect.new()
		ic.texture = icon_tex
		ic.custom_minimum_size = Vector2(30, 30)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = Color.WHITE if unlocked else Color(0.65, 0.62, 0.58, 0.72)
		h.add_child(ic)

	# Title & Subtitle
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	h.add_child(tv)

	var tl := Label.new()
	tl.text = title
	tl.add_theme_font_size_override("font_size", 14)
	tl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.64) if unlocked else Color(0.70, 0.65, 0.58))
	tv.add_child(tl)

	var sl := Label.new()
	sl.text = subtitle
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD
	sl.add_theme_font_size_override("font_size", 11)
	sl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74) if unlocked else Color(0.56, 0.52, 0.46))
	tv.add_child(sl)

	if not badge_text.is_empty():
		var bl := Label.new()
		bl.text = badge_text
		bl.add_theme_font_size_override("font_size", 11)
		bl.add_theme_color_override("font_color", badge_col)
		h.add_child(bl)

func _add_stat_tile(grid: GridContainer, label_txt: String, value_txt: String, sub_txt: String, accent: Color) -> void:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := _make_panel_style(Color(0.18, 0.15, 0.11, 0.96), accent.darkened(0.35), 8, 1)
	sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 8; sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	grid.add_child(p)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)

	var l_top := Label.new()
	l_top.text = label_txt
	l_top.add_theme_font_size_override("font_size", 11)
	l_top.add_theme_color_override("font_color", Color(0.80, 0.75, 0.66))
	v.add_child(l_top)

	var l_val := Label.new()
	l_val.text = value_txt
	l_val.add_theme_font_size_override("font_size", 18)
	l_val.add_theme_color_override("font_color", accent)
	v.add_child(l_val)

	var l_sub := Label.new()
	l_sub.text = sub_txt
	l_sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	l_sub.add_theme_font_size_override("font_size", 10)
	l_sub.add_theme_color_override("font_color", Color(0.68, 0.64, 0.56))
	v.add_child(l_sub)

func open_skill_guide_modal(skill_id: String, tab_id: String = "", silent: bool = false) -> void:
	if not GameState.skills.has(skill_id):
		return
	var sk: Dictionary = GameState.skills[skill_id]
	var sk_name: String = str(sk.get("name", skill_id.capitalize()))
	var cur_lvl: int = int(sk.get("level", 1))
	var cur_xp: int = int(sk.get("xp", 0))
	var next_xp: int = GameState.xp_for_level(mini(99, cur_lvl + 1))

	# Define OSRS-style category tabs per skill
	var tab_defs: Array = []
	match skill_id:
		"hunting":
			tab_defs = [
				["stats", "My Stats"],
				["prey", "Wild Prey"],
				["bows", "Bows"],
				["arrows", "Arrows"],
				["traps", "Traps & Slots"],
			]
		"woodcutting":
			tab_defs = [
				["trees", "Timber Trees"],
				["axes", "Axes"],
			]
		"fishing":
			tab_defs = [
				["fish", "Fish Species"],
				["rods", "Rods"],
				["baits", "Baits & Lures"],
			]
		"harvesting":
			tab_defs = [
				["flora", "Wild Flora"],
				["sickles", "Sickles"],
			]
		"mining":
			tab_defs = [
				["ores", "Ores & Veins"],
				["pickaxes", "Pickaxes"],
			]
		"cooking":
			tab_defs = [
				["recipes", "Recipes"],
				["mastery", "Mastery & Rules"],
			]
		"kindling":
			tab_defs = [
				["fuels", "Campfire Fuels"],
				["strikers", "Firestrikers"],
				["buffs", "Hearth Buffs"],
				["smoke", "Herb Smoke"],
			]
		"alchemy":
			tab_defs = [
				["potions", "All Potions"],
				["remedies", "Remedies & Revives"],
				["combat", "Combat & Utility"],
			]
		_:
			tab_defs = [["overview", "Overview"]]

	var chosen_tab: String = tab_id
	if chosen_tab.is_empty():
		if _skill_guide_skill == skill_id and not _skill_guide_tab.is_empty():
			chosen_tab = _skill_guide_tab
		else:
			chosen_tab = str(tab_defs[0][0])
	_skill_guide_skill = skill_id
	_skill_guide_tab = chosen_tab

	_open_window("%s Skill Guide  —  Lv. %d / 99" % [sk_name, cur_lvl], "skill_guide", silent)

	# 1. Top Header Bar: Back to Skills + Skill Badge + Live XP Summary
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	_window_body.add_child(top_bar)

	var back_b := _make_btn("← All Skills", Color(0.24, 0.19, 0.13), Color(0.84, 0.68, 0.34))
	back_b.custom_minimum_size = Vector2(118, 34)
	back_b.add_theme_font_size_override("font_size", 13)
	back_b.pressed.connect(func():
		AudioManager.confirm()
		open_skills_modal(false)
	)
	top_bar.add_child(back_b)

	var sk_ic_tex := _get_skill_icon(skill_id)
	if sk_ic_tex != null:
		var sk_ic := TextureRect.new()
		sk_ic.texture = sk_ic_tex
		sk_ic.custom_minimum_size = Vector2(28, 28)
		sk_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sk_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_bar.add_child(sk_ic)

	var prog_lbl := Label.new()
	prog_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_lbl.text = ("%s Lv. %d  •  ★ MAX MASTERY (%d XP)" % [sk_name, cur_lvl, cur_xp]) if cur_lvl >= 99 else ("%s Lv. %d  •  %d XP  (%d XP to Lv. %d)" % [sk_name, cur_lvl, cur_xp, maxi(0, next_xp - cur_xp), cur_lvl + 1])
	prog_lbl.add_theme_font_size_override("font_size", 14)
	prog_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.54))
	top_bar.add_child(prog_lbl)

	# 2. OSRS Category Tab Row
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	_window_body.add_child(tab_row)
	for td in tab_defs:
		var tid: String = str(td[0])
		var tname: String = str(td[1])
		var is_sel: bool = (chosen_tab == tid)
		var tb := _make_btn(
			tname,
			Color(0.50, 0.34, 0.14) if is_sel else Color(0.18, 0.15, 0.11),
			Color(1.0, 0.86, 0.38) if is_sel else Color(0.46, 0.38, 0.28)
		)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 32)
		tb.add_theme_font_size_override("font_size", 13)
		var sk_cap: String = skill_id
		var t_cap: String = tid
		tb.pressed.connect(func():
			AudioManager.confirm()
			open_skill_guide_modal(sk_cap, t_cap, true)
		)
		tab_row.add_child(tb)

	# 3. Tab Body
	var list_box := VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 6)
	_window_body.add_child(list_box)

	if skill_id == "hunting":
		if chosen_tab == "stats":
			var st: Dictionary = GameState.get_hunting_stats_summary()
			# Top Active Loadout Row (Bow + Arrows side-by-side)
			var gear_row := HBoxContainer.new()
			gear_row.add_theme_constant_override("separation", 10)
			list_box.add_child(gear_row)

			for g_idx: int in range(2):
				var gp := PanelContainer.new()
				gp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var gsb := _make_panel_style(Color(0.22, 0.18, 0.12, 0.98), Color(0.88, 0.72, 0.36) if g_idx == 0 else Color(0.56, 0.82, 0.56), 10, 2)
				gsb.content_margin_left = 10; gsb.content_margin_right = 10; gsb.content_margin_top = 8; gsb.content_margin_bottom = 8
				gp.add_theme_stylebox_override("panel", gsb)
				gear_row.add_child(gp)
				var gh := HBoxContainer.new()
				gh.add_theme_constant_override("separation", 10)
				gp.add_child(gh)

				var item_id_g: String = str(st["bow_id"]) if g_idx == 0 else str(st["arrow_id"])
				if not item_id_g.is_empty():
					var g_ic := TextureRect.new()
					g_ic.texture = GameState.get_item_icon(item_id_g)
					g_ic.custom_minimum_size = Vector2(36, 36)
					g_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					g_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					gh.add_child(g_ic)
				var gv := VBoxContainer.new()
				gv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				gv.add_theme_constant_override("separation", 2)
				gh.add_child(gv)
				var gl1 := Label.new()
				gl1.text = ("EQUIPPED BOW (Tier %d)" % int(st["bow_tier"])) if g_idx == 0 else ("ACTIVE ARROWS (Tier %d  •  ×%d)" % [int(st["arrow_tier"]), int(st["arrow_qty"])])
				gl1.add_theme_font_size_override("font_size", 10)
				gl1.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64))
				gv.add_child(gl1)
				var gl2 := Label.new()
				gl2.text = str(st["bow_name"]) if g_idx == 0 else str(st["arrow_name"])
				gl2.add_theme_font_size_override("font_size", 15)
				gl2.add_theme_color_override("font_color", Color(1.0, 0.92, 0.54) if g_idx == 0 else Color(0.78, 0.98, 0.72))
				gv.add_child(gl2)
				var gl3 := Label.new()
				gl3.text = ("Range: %.1fm  •  Draw Power: %d" % [float(st["bow_range_m"]), int(st["bow_power"])]) if g_idx == 0 else ("Armor Pierce: %d  •  Arrow Perfected Base: %d%%" % [int(st["arrow_pierce"]), int(st["perf_arrow_pct"])])
				gl3.add_theme_font_size_override("font_size", 11)
				gl3.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
				gv.add_child(gl3)

			# Easy-to-Digest 2x4 Live Stat Tiles
			var sgrid := GridContainer.new()
			sgrid.columns = 4
			sgrid.add_theme_constant_override("h_separation", 8)
			sgrid.add_theme_constant_override("v_separation", 8)
			list_box.add_child(sgrid)

			_add_stat_tile(sgrid, "Standing Hit (Rabbit)", "%d%%" % int(st["hit_stand_pct"]), "Hard cap 96% • Scales w/ Lv+Bow+Arrow", Color(0.56, 0.96, 0.62))
			_add_stat_tile(sgrid, "Sneaking Hit [Ctrl/C]", "%d%%" % int(st["hit_sneak_pct"]), "+10% Stealth accuracy & quieter stalk", Color(0.46, 0.90, 0.96))
			_add_stat_tile(sgrid, "Clean Crit Shot", "%d%%" % int(st["crit_pct"]), "Cap 58% • +12% Perfected Pelt on crit", Color(1.00, 0.84, 0.34))
			_add_stat_tile(sgrid, "Perfected Pelt", "%d%%" % int(st["perf_total_pct"]), "Arrow %d%% + Lv +%d%% (%d%% on Crit)" % [int(st["perf_arrow_pct"]), int(st["perf_lvl_pct"]), int(st["perf_crit_pct"])], Color(1.00, 0.76, 0.24))
			_add_stat_tile(sgrid, "Bonus Skinning Yield", "%d%%" % int(st["bonus_yield_pct"]), "+1 extra meat & hide • 0→20% by Lv.99", Color(0.76, 0.96, 0.52))
			_add_stat_tile(sgrid, "Trophy Drop Rate", "%d%%" % int(st["trophy_pct"]), "Antlers, tusks & crowns • 55→80%", Color(0.96, 0.72, 0.42))
			_add_stat_tile(sgrid, "Arrow Salvage", "%d%%" % int(st["arrow_recovery_pct"]), "Recover intact arrow in loot bag • 15→50%", Color(0.70, 0.86, 1.00))
			_add_stat_tile(sgrid, "Rare Drops / Traps", "%.1f%%  |  %d/%d" % [float(st["rare_drop_pct"]), int(st["traps_active"]), int(st["traps_max"])], "Rare loot (2→7%) • Active Traps / Max", Color(0.92, 0.66, 1.00))

			# Clean 3-Pillar Progression Summary Card
			var pcard := PanelContainer.new()
			var psb := _make_panel_style(Color(0.16, 0.14, 0.10, 0.94), Color(0.56, 0.46, 0.28), 10, 1)
			psb.content_margin_left = 12; psb.content_margin_right = 12; psb.content_margin_top = 10; psb.content_margin_bottom = 10
			pcard.add_theme_stylebox_override("panel", psb)
			list_box.add_child(pcard)
			var pv := VBoxContainer.new()
			pv.add_theme_constant_override("separation", 4)
			pcard.add_child(pv)
			var pt := Label.new()
			pt.text = "How Hunting Scales — The 3 Pillars (Balanced & Fair)"
			pt.add_theme_font_size_override("font_size", 14)
			pt.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
			pv.add_child(pt)
			var pbody := Label.new()
			pbody.autowrap_mode = TextServer.AUTOWRAP_WORD
			pbody.add_theme_font_size_override("font_size", 12)
			pbody.add_theme_color_override("font_color", Color(0.88, 0.84, 0.74))
			pbody.text = "• Pillar 1 — Hunting Level: Always rewards skill even with starter gear! Improves aim steadiness, field-dressing Perfected Pelts (+0→20%), Bonus Yield (0→20%), Trophy odds (55→80%), Arrow Salvage (15→50%), Rare Finds (2→7%), and Trap slots.\n• Pillar 2 — Bow Tier: Upgrades your safe shooting range (8.8→14.5m), draw power, accuracy, and Clean Crit chance. Buy upgraded bows from Huntsman Dain.\n• Pillar 3 — Arrow Tier: Pierces heavier hides (Armor 1→7) and drives base Perfected Pelt odds (8→72%) without tearing the fur. Intact box/cage traps can also yield up to 75% Perfected Pelts!"
			pv.add_child(pbody)
		elif chosen_tab == "prey":
			var prey_arr: Array[Dictionary] = []
			for pid: String in GameState.HUNTING_PREY_DB.keys():
				prey_arr.append(GameState.HUNTING_PREY_DB[pid])
			prey_arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min_level"]) < int(b["min_level"]))
			for pm: Dictionary in prey_arr:
				var pid: String = str(pm["id"])
				if bool(pm.get("trap_only", false)):
					var sub_f: String = "Water-Edge Trap Only (Reed Frog Trap) • +%d XP  |  Drops: 2–3 Live River Frogs, Rare: Golden Bullfrog (Fishing Bait)" % int(pm["xp"])
					_add_skill_guide_row(list_box, int(pm["min_level"]), cur_lvl, GameState.get_item_icon(str(pm["pelt"])), str(pm["name"]), sub_f, "Near Water • Trap", Color(0.52, 0.90, 0.96))
					continue
				var odds_s: Dictionary = GameState.get_hunting_shot_odds(pid, false)
				var odds_k: Dictionary = GameState.get_hunting_shot_odds(pid, true)
				var drops: Array[String] = [str(GameState.ITEMS_DB.get(str(pm["meat"]), {}).get("name", pm["meat"])), str(GameState.ITEMS_DB.get(str(pm["pelt"]), {}).get("name", pm["pelt"]))]
				if not str(pm.get("trophy", "")).is_empty():
					drops.append("Trophy: %s" % str(GameState.ITEMS_DB.get(str(pm["trophy"]), {}).get("name", pm["trophy"])))
				if not str(pm.get("rare", "")).is_empty():
					drops.append("Rare: %s" % str(GameState.ITEMS_DB.get(str(pm["rare"]), {}).get("name", pm["rare"])))
				var sub: String = "HP %d • Hide Armor %d • +%d XP  |  Drops: %s" % [int(pm["hp"]), int(pm["armor"]), int(pm["xp"]), ", ".join(drops)]
				var badge: String = "Hit %d%% (%d%% Sneak)" % [int(round(float(odds_s["hit_chance"]) * 100.0)), int(round(float(odds_k["hit_chance"]) * 100.0))]
				_add_skill_guide_row(list_box, int(pm["min_level"]), cur_lvl, GameState.get_item_icon(str(pm["pelt"])), str(pm["name"]), sub, badge, Color(0.68, 0.94, 0.70))
		elif chosen_tab == "bows":
			var eq_bow_id: String = str(GameState.get_equipped_hunting_bow().get("id", ""))
			for bow: Dictionary in GameState.HUNTING_BOW_TIERS:
				var bid: String = str(bow["id"])
				var owned: bool = (GameState.get_item_qty(bid) > 0)
				var price_txt: String = "Starter Quest" if int(bow["price"]) <= 0 else ("%d G at Dain's Camp" % int(bow["price"]))
				var sub: String = "Tier %d • Power %d • Range %.1fm • Aim +%d%% • Crit %d%%  |  %s" % [int(bow["tier"]), int(bow["power"]), float(bow["range_m"]), int(round(float(bow["aim_bonus"]) * 100.0)), int(round(float(bow["crit"]) * 100.0)), price_txt]
				var badge: String = "★ EQUIPPED" if bid == eq_bow_id else ("Owned" if owned else "")
				var bcol: Color = Color(1.0, 0.88, 0.34) if bid == eq_bow_id else Color(0.64, 0.92, 0.64)
				_add_skill_guide_row(list_box, int(bow["min_level"]), cur_lvl, GameState.get_item_icon(bid), str(bow["name"]), sub, badge, bcol)
		elif chosen_tab == "arrows":
			var eq_ar_id: String = str(GameState.get_active_arrow().get("id", ""))
			for ar: Dictionary in GameState.HUNTING_ARROW_TIERS:
				var aid: String = str(ar["id"])
				var qty_a: int = GameState.get_item_qty(aid)
				var sub: String = "Tier %d • Power %d • Armor Pierce %d • Perfected Pelt Base %d%%  |  %d G each" % [int(ar["tier"]), int(ar["power"]), int(ar["pierce"]), int(round(float(ar["perfected_chance"]) * 100.0)), int(ar["price"])]
				var badge: String = ("★ ACTIVE (×%d)" % qty_a) if aid == eq_ar_id else (("In Bag ×%d" % qty_a) if qty_a > 0 else "")
				var bcol: Color = Color(1.0, 0.88, 0.34) if aid == eq_ar_id else Color(0.64, 0.92, 0.64)
				_add_skill_guide_row(list_box, int(ar["min_level"]), cur_lvl, GameState.get_item_icon(aid), str(ar["name"]), sub, badge, bcol)
		elif chosen_tab == "traps":
			_add_skill_guide_row(list_box, 1, cur_lvl, _get_skill_icon("hunting"), "Trap Capacity: 1 Active Trap", "Place 1 snare or box trap at a time across Solara's hunting routes.", "Milestone", Color(0.68, 0.88, 1.0))
			_add_skill_guide_row(list_box, 30, cur_lvl, _get_skill_icon("hunting"), "Trap Capacity: 2 Active Traps", "Set and monitor up to 2 baited traps simultaneously.", "Milestone", Color(0.68, 0.88, 1.0))
			_add_skill_guide_row(list_box, 55, cur_lvl, _get_skill_icon("hunting"), "Trap Capacity: 3 Active Traps", "Master Trapper — run 3 active traps at once for rapid intact Perfected Pelts!", "Milestone", Color(0.68, 0.88, 1.0))
			for tr: Dictionary in GameState.HUNTING_TRAP_TIERS:
				var tid: String = str(tr["id"])
				var targs: Array[String] = []
				for tg in tr.get("targets", []):
					targs.append(str(GameState.HUNTING_PREY_DB.get(str(tg), {}).get("name", str(tg))))
				var sub: String = ""
				if bool(tr.get("requires_water_edge", false)):
					sub = "Set Near Rivers/Ponds • Catches: 2–3 Live River Frogs + Rare Golden Bullfrog (Fishing Bait) • Base Rate %d%% • +%d XP  |  %d G" % [int(round(float(tr["base_rate"]) * 100.0)), int(tr["xp"]), int(tr["price"])]
				else:
					sub = "Catches: %s • Base Rate %d%% • Intact Perfected +%d%% • +%d XP  |  %d G" % [", ".join(targs), int(round(float(tr["base_rate"]) * 100.0)), int(round(float(tr["pristine_bonus"]) * 100.0)), int(tr["xp"]), int(tr["price"])]
				var qty_t: int = GameState.get_item_qty(tid)
				_add_skill_guide_row(list_box, int(tr["min_level"]), cur_lvl, GameState.get_item_icon(tid), str(tr["name"]), sub, ("In Bag ×%d" % qty_t) if qty_t > 0 else "", Color(0.64, 0.92, 0.64))

	elif skill_id == "woodcutting":
		if chosen_tab == "trees":
			var trees: Array[Dictionary] = []
			for k: String in GameState.TIMBER_TREE_DB.keys():
				trees.append(GameState.TIMBER_TREE_DB[k])
			trees.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min_level"]) < int(b["min_level"]))
			for td: Dictionary in trees:
				var sub: String = "+%d XP per log • Yields %d–%d logs • Respawn %ds" % [int(td["xp"]), int(td["min_logs"]), int(td["max_logs"]), int(round(float(td["respawn_s"])))]
				_add_skill_guide_row(list_box, int(td["min_level"]), cur_lvl, GameState.get_item_icon(str(td["log_id"])), str(td["name"]), sub)
		else:
			var eq_ax: String = str(GameState.get_equipped_woodcutting_axe().get("id", "")) if GameState.has_method("get_equipped_woodcutting_axe") else ""
			for ax: Dictionary in GameState.WOODCUTTING_AXE_TIERS:
				var aid: String = str(ax["id"])
				var price_txt: String = "Starter Quest" if int(ax["price"]) <= 0 else ("%d G" % int(ax["price"]))
				var sub: String = "Tier %d • Chop Speed %.2f× • Double Log +%d%% • Bird's Nest +%d%%  |  %s" % [int(ax["tier"]), float(ax["chop_speed"]), int(round(float(ax["double_log"]) * 100.0)), int(round(float(ax["cache_bonus"]) * 100.0)), price_txt]
				var badge: String = "★ EQUIPPED" if aid == eq_ax else ("Owned" if GameState.get_item_qty(aid) > 0 else "")
				_add_skill_guide_row(list_box, int(ax["min_level"]), cur_lvl, GameState.get_item_icon(aid), str(ax["name"]), sub, badge, Color(1.0, 0.88, 0.34) if aid == eq_ax else Color(0.64, 0.92, 0.64))

	elif skill_id == "fishing":
		if chosen_tab == "fish":
			var fish_arr: Array[Dictionary] = []
			for k: String in GameState.FISH_SPECIES_DB.keys():
				fish_arr.append(GameState.FISH_SPECIES_DB[k])
			fish_arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min_level"]) < int(b["min_level"]))
			for fd: Dictionary in fish_arr:
				var habs: Array[String] = []
				for hb in fd.get("habitats", []): habs.append(str(hb).capitalize())
				var sub: String = "%s • +%d XP • %.1f–%.1f lb • Base %d G  |  Waters: %s" % [str(fd["rarity"]), int(fd["xp"]), float(fd["min_lb"]), float(fd["max_lb"]), int(fd["base_gold"]), ", ".join(habs)]
				_add_skill_guide_row(list_box, int(fd["min_level"]), cur_lvl, GameState.get_item_icon(str(fd["id"])), str(fd["name"]), sub)
		elif chosen_tab == "rods":
			for rd: Dictionary in GameState.FISHING_ROD_TIERS:
				var rid: String = str(rd["id"])
				var price_txt: String = "Starter Quest" if int(rd["price"]) <= 0 else ("%d G" % int(rd["price"]))
				var sub: String = "Tier %d • Reel Speed %.2f× • Bite +%d%% • Trophy +%d%%  |  %s" % [int(rd["tier"]), float(rd["reel_speed"]), int(round(float(rd["bite_bonus"]) * 100.0)), int(round(float(rd["trophy_bonus"]) * 100.0)), price_txt]
				var badge: String = "Owned" if GameState.get_item_qty(rid) > 0 else ""
				_add_skill_guide_row(list_box, int(rd["min_level"]), cur_lvl, GameState.get_item_icon(rid), str(rd["name"]), sub, badge)
		else:
			for bk: String in GameState.FISHING_BAIT_DEFS.keys():
				if bk == "none":
					continue
				var bd: Dictionary = GameState.FISHING_BAIT_DEFS[bk]
				var sub: String = "Bite +%d%% • Trophy +%d%%  |  %s" % [int(round(float(bd["bite_bonus"]) * 100.0)), int(round(float(bd["trophy_bonus"]) * 100.0)), str(bd["tagline"])]
				var qty_b: int = GameState.get_item_qty(bk)
				var src_note: String = str(bd.get("source_note", ""))
				var badge_b: String = ("In Bag ×%d" % qty_b) if qty_b > 0 else src_note
				_add_skill_guide_row(list_box, 1, cur_lvl, GameState.get_item_icon(bk), str(bd["name"]), sub, badge_b)

	elif skill_id == "harvesting":
		if chosen_tab == "flora":
			var nodes: Array[Dictionary] = []
			for k: String in GameState.HARVEST_NODE_DB.keys():
				nodes.append(GameState.HARVEST_NODE_DB[k])
			nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min_level"]) < int(b["min_level"]))
			for nd: Dictionary in nodes:
				var icon_k: String = str(nd.get("icon_id", nd["item_id"]))
				var sub: String = "+%d XP • Bare-handed (no tool needed) — River Worms, Meadow Crickets & Honeyed Grubs (%d–%d pulls) • Respawn %ds" % [int(nd["xp"]), int(nd["min_yield"]), int(nd["max_yield"]), int(round(float(nd["respawn_s"])))] if bool(nd.get("is_bug_log", false)) else "+%d XP • Yields %d–%d • Respawn %ds" % [int(nd["xp"]), int(nd["min_yield"]), int(nd["max_yield"]), int(round(float(nd["respawn_s"])))]
				_add_skill_guide_row(list_box, int(nd["min_level"]), cur_lvl, GameState.get_item_icon(icon_k), str(nd["name"]), sub)
		else:
			for sc: Dictionary in GameState.HARVESTING_SICKLE_TIERS:
				var sid: String = str(sc["id"])
				var price_txt: String = "Starter Quest" if int(sc["price"]) <= 0 else ("%d G" % int(sc["price"]))
				var sub: String = "Tier %d • Speed %.2f× • Double Yield +%d%% • Rare Find +%d%%  |  %s" % [int(sc["tier"]), float(sc["harvest_speed"]), int(round(float(sc["double_yield"]) * 100.0)), int(round(float(sc["rare_bonus"]) * 100.0)), price_txt]
				_add_skill_guide_row(list_box, int(sc["min_level"]), cur_lvl, GameState.get_item_icon(sid), str(sc["name"]), sub, "Owned" if GameState.get_item_qty(sid) > 0 else "")

	elif skill_id == "mining":
		if chosen_tab == "ores":
			var ores: Array[Dictionary] = []
			for k: String in GameState.MINING_ORE_DB.keys():
				ores.append(GameState.MINING_ORE_DB[k])
			ores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min_level"]) < int(b["min_level"]))
			for od: Dictionary in ores:
				var sub: String = "+%d XP • Yields %d–%d ore • Respawn %ds • Zone: %s" % [int(od["xp"]), int(od["min_ore"]), int(od["max_ore"]), int(round(float(od["respawn_s"]))), str(od["zone"]).replace("_", " ").capitalize()]
				_add_skill_guide_row(list_box, int(od["min_level"]), cur_lvl, GameState.get_item_icon(str(od["item_id"])), str(od["name"]), sub)
		else:
			for pk: Dictionary in GameState.MINING_PICKAXE_TIERS:
				var pid: String = str(pk["id"])
				var price_txt: String = "Starter Quest" if int(pk["price"]) <= 0 else ("%d G" % int(pk["price"]))
				var sub: String = "Tier %d • Speed %.2f× • Double Ore +%d%% • Gem Find +%d%%  |  %s" % [int(pk["tier"]), float(pk["mine_speed"]), int(round(float(pk["double_ore"]) * 100.0)), int(round(float(pk["gem_bonus"]) * 100.0)), price_txt]
				_add_skill_guide_row(list_box, int(pk["min_level"]), cur_lvl, GameState.get_item_icon(pid), str(pk["name"]), sub, "Owned" if GameState.get_item_qty(pid) > 0 else "")

	elif skill_id == "cooking":
		if chosen_tab == "recipes":
			var recs: Array[Dictionary] = []
			for r: Dictionary in GameState.COOKING_RECIPES:
				recs.append(r)
			recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min_level"]) < int(b["min_level"]))
			for r: Dictionary in recs:
				var ings: Array[String] = []
				var ing_dict: Dictionary = r.get("ingredients", {})
				for ik: String in ing_dict.keys():
					ings.append("%d× %s" % [int(ing_dict[ik]), str(GameState.ITEMS_DB.get(ik, {}).get("name", ik))])
				var no_burn: int = int(r.get("no_burn_level", 99))
				var sub: String = "+%d XP • Ingredients: %s\n%s" % [int(r["xp"]), ", ".join(ings), str(r.get("summary", ""))]
				var badge: String = ("★ Zero Burn" if cur_lvl >= no_burn else "0-Burn Lv.%d" % no_burn)
				_add_skill_guide_row(list_box, int(r["min_level"]), cur_lvl, GameState.get_item_icon(str(r["id"])), str(r["name"]), sub, badge, Color(0.60, 0.98, 0.62) if cur_lvl >= no_burn else Color(0.95, 0.78, 0.44))
		else:
			var dbl_pct: int = int(round(GameState.get_cooking_double_chance() * 100.0))
			var sgrid := GridContainer.new()
			sgrid.columns = 2
			sgrid.add_theme_constant_override("h_separation", 10)
			sgrid.add_theme_constant_override("v_separation", 10)
			list_box.add_child(sgrid)
			_add_stat_tile(sgrid, "Bonus Double-Dish Chance", "%d%%" % dbl_pct, "Scales with Cooking Level for extra cooked meals!", Color(1.0, 0.84, 0.34))
			_add_stat_tile(sgrid, "Kindling Hearth Bonus", "+%d%%" % int(round(GameState.get_kindling_cook_bonus() * 100.0)), "Higher Kindling reduces burn risk on every campfire.", Color(1.0, 0.56, 0.24))

	elif skill_id == "kindling":
		if chosen_tab == "fuels":
			var fuels: Array[Dictionary] = []
			for k: String in GameState.CAMPFIRE_FUEL_DB.keys():
				fuels.append(GameState.CAMPFIRE_FUEL_DB[k])
			fuels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min_level"]) < int(b["min_level"]))
			for fl: Dictionary in fuels:
				var sub: String = "Light +%d XP • Stoke +%d XP • Burns %ds • Cook +%d%% • Speed %.2f×" % [int(fl["light_xp"]), int(fl["stoke_xp"]), int(round(float(fl["burn_s"]))), int(round(float(fl["cook_bonus"]) * 100.0)), float(fl["speed_mult"])]
				_add_skill_guide_row(list_box, int(fl["min_level"]), cur_lvl, GameState.get_item_icon(str(fl["id"])), str(fl["name"]), sub)
		elif chosen_tab == "strikers":
			for fs_id: String in GameState.FIRESTRIKER_ORDER:
				var fs: Dictionary = GameState.FIRESTRIKER_DB[fs_id]
				_add_skill_guide_row(list_box, int(fs["min_level"]), cur_lvl, GameState.get_item_icon(fs_id), str(fs["name"]), str(fs["desc"]))
		elif chosen_tab == "buffs":
			var fuels: Array[Dictionary] = []
			for k: String in GameState.CAMPFIRE_FUEL_DB.keys():
				fuels.append(GameState.CAMPFIRE_FUEL_DB[k])
			fuels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["min_level"]) < int(b["min_level"]))
			for fl: Dictionary in fuels:
				var fid: String = str(fl["id"])
				var hw: Dictionary = GameState.HEARTH_WARMTH_DB.get(fid, {})
				if hw.is_empty():
					continue
				var sub: String = "%s • %dm duration (rest or stoke a lit %s)" % [str(hw["desc"]), int(round(float(hw["dur_s"]) / 60.0)), str(fl["name"])]
				_add_skill_guide_row(list_box, int(fl["min_level"]), cur_lvl, GameState.get_item_icon(fid), str(hw["name"]), sub)
		else:
			var sgrid := GridContainer.new()
			sgrid.columns = 2
			sgrid.add_theme_constant_override("h_separation", 10)
			sgrid.add_theme_constant_override("v_separation", 10)
			list_box.add_child(sgrid)
			_add_stat_tile(sgrid, "Campfire Burn Duration", "%.2f×" % GameState.get_kindling_burn_mult(), "Higher Kindling keeps your campfires burning longer!", Color(1.0, 0.68, 0.26))
			_add_stat_tile(sgrid, "Cooking Success Bonus", "+%d%%" % int(round(GameState.get_kindling_cook_bonus() * 100.0)), "Bonus anti-burn mastery over campfires.", Color(0.68, 0.96, 0.62))
			for smk_k: String in GameState.KINDLING_SMOKE_DB.keys():
				var smk: Dictionary = GameState.KINDLING_SMOKE_DB[smk_k]
				var sub: String = "+%d XP • %dm duration • %s" % [int(smk["xp"]), int(round(float(smk["dur_s"]) / 60.0)), str(smk["desc"])]
				_add_skill_guide_row(list_box, int(smk["min_level"]), cur_lvl, _get_skill_icon("kindling"), str(smk["name"]), sub)

	elif skill_id == "alchemy":
		for rec: Dictionary in GameState.ALCHEMY_RECIPES:
			var rcat := str(rec.get("category", "remedy"))
			if chosen_tab == "remedies" and not (rcat in ["remedy", "revive"]):
				continue
			if chosen_tab == "combat" and not (rcat in ["combat", "utility"]):
				continue
			var rid := str(rec["id"])
			var sub := "+%d XP • %s" % [int(rec.get("xp", 32)), str(rec.get("summary", ""))]
			_add_skill_guide_row(list_box, int(rec["min_level"]), cur_lvl, GameState.get_item_icon(rid), str(rec["name"]), sub)

func open_quests_modal(tab_override: String = "", silent: bool = false) -> void:
	if not tab_override.is_empty():
		_quest_journal_tab = tab_override
	var qdata: Dictionary = GameState.get_quest_journal_data()
	var active_arr: Array = qdata.get("active", [])
	var daily_arr: Array = qdata.get("dailies", [])
	var done_arr: Array = qdata.get("completed", [])

	_open_window("Warden Quest Journal", "quests", false, silent)

	# 1. Clean 3-Tab Switcher: Active Quests | Dailies | Completed
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	_window_body.add_child(tab_row)

	var tabs := [
		["active",    "Active Quests (%d)" % active_arr.size(), Color(0.54, 0.36, 0.12), Color(1.0, 0.86, 0.40)],
		["dailies",   "Daily Commissions (%d)" % daily_arr.size(), Color(0.18, 0.42, 0.24), Color(0.62, 0.96, 0.56)],
		["completed", "Completed (%d)" % done_arr.size(), Color(0.22, 0.32, 0.44), Color(0.66, 0.86, 1.0)],
	]
	for tb in tabs:
		var tid: String = str(tb[0])
		var is_sel := (_quest_journal_tab == tid)
		var b := _make_btn(str(tb[1]), tb[2] if is_sel else Color(0.18, 0.14, 0.10), tb[3] if is_sel else Color(0.46, 0.38, 0.28))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(func():
			AudioManager.confirm()
			open_quests_modal(tid, true)
		)
		tab_row.add_child(b)

	# 2. Active Quests Tab
	if _quest_journal_tab == "active":
		if active_arr.is_empty():
			var empty_l := Label.new()
			empty_l.text = "All current regional quests are complete! Check the Daily Commissions tab or explore Solara's routes."
			empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD
			empty_l.add_theme_font_size_override("font_size", 14)
			empty_l.add_theme_color_override("font_color", Color(0.84, 0.78, 0.66))
			_window_body.add_child(empty_l)
			return
		for q in active_arr:
			var is_story := str(q.get("category", "")) == "Main Story"
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var c_sb := _make_panel_style(Color(0.22, 0.17, 0.11, 0.96), Color(0.96, 0.78, 0.32) if is_story else Color(0.56, 0.84, 0.48), 10, 2)
			c_sb.content_margin_left = 12; c_sb.content_margin_right = 12; c_sb.content_margin_top = 10; c_sb.content_margin_bottom = 10
			card.add_theme_stylebox_override("panel", c_sb)
			_window_body.add_child(card)
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 4)
			card.add_child(cv)

			var hdr := HBoxContainer.new()
			cv.add_child(hdr)
			var tl := Label.new()
			tl.text = str(q.get("title", "Quest"))
			tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tl.add_theme_font_size_override("font_size", 16)
			tl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56) if is_story else Color(0.76, 0.98, 0.64))
			hdr.add_child(tl)

			var reg := Label.new()
			reg.text = "[%s]  •  %s" % [str(q.get("category", "Quest")), str(q.get("region", "Solara"))]
			reg.add_theme_font_size_override("font_size", 12)
			reg.add_theme_color_override("font_color", Color(0.86, 0.78, 0.62))
			hdr.add_child(reg)

			var qid_s: String = str(q.get("id", ""))
			if not qid_s.is_empty():
				var is_tr := (GameState.tracked_quest_id == qid_s)
				var tr_btn := _make_btn(
					"★ Tracking" if is_tr else "Track Quest",
					Color(0.56, 0.38, 0.08) if is_tr else Color(0.20, 0.28, 0.40),
					Color(1.0, 0.88, 0.34) if is_tr else Color(0.72, 0.86, 1.0)
				)
				tr_btn.custom_minimum_size = Vector2(106, 26)
				tr_btn.add_theme_font_size_override("font_size", 11)
				var qid_cap := qid_s
				tr_btn.pressed.connect(func():
					AudioManager.confirm()
					if GameState.tracked_quest_id != qid_cap:
						_quest_tracker_box_hidden = false
					GameState.set_tracked_quest(qid_cap)
					_refresh_quest_tracker_hud()
					open_quests_modal("active", true)
				)
				hdr.add_child(tr_btn)
				if is_tr and _quest_tracker_box_hidden:
					var sh_btn := _make_btn("Show Box", Color(0.18, 0.34, 0.24), Color(0.66, 0.94, 0.68))
					sh_btn.custom_minimum_size = Vector2(76, 26)
					sh_btn.add_theme_font_size_override("font_size", 11)
					sh_btn.pressed.connect(func():
						AudioManager.blip()
						_quest_tracker_box_hidden = false
						_refresh_quest_tracker_hud()
						open_quests_modal("active", true)
					)
					hdr.add_child(sh_btn)

			var obj := Label.new()
			obj.text = "Objective: %s" % str(q.get("objective", ""))
			obj.autowrap_mode = TextServer.AUTOWRAP_WORD
			obj.add_theme_font_size_override("font_size", 13)
			obj.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
			cv.add_child(obj)

			if not str(q.get("giver", "")).is_empty():
				var gl := Label.new()
				gl.text = "Quest Giver: %s" % str(q["giver"])
				gl.add_theme_font_size_override("font_size", 11)
				gl.add_theme_color_override("font_color", Color(0.72, 0.66, 0.54))
				cv.add_child(gl)

	# 3. Daily Commissions Tab
	elif _quest_journal_tab == "dailies":
		var intro_l := Label.new()
		intro_l.text = "Daily Commissions reset 24 hours after completion. Rewards scale higher as you complete more orders until reaching Max Tier!"
		intro_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		intro_l.add_theme_font_size_override("font_size", 12)
		intro_l.add_theme_color_override("font_color", Color(0.86, 0.80, 0.66))
		_window_body.add_child(intro_l)

		for d in daily_arr:
			var dst := str(d.get("state", "locked"))
			var brd := Color(0.98, 0.84, 0.34) if dst in ["available", "ready_turn_in"] else (Color(0.46, 0.76, 0.96) if dst == "in_progress" else Color(0.44, 0.38, 0.30))
			var bg := Color(0.22, 0.17, 0.11, 0.96) if dst != "locked" else Color(0.15, 0.13, 0.11, 0.88)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var c_sb := _make_panel_style(bg, brd, 10, 2 if dst in ["available", "ready_turn_in", "in_progress"] else 1)
			c_sb.content_margin_left = 12; c_sb.content_margin_right = 12; c_sb.content_margin_top = 10; c_sb.content_margin_bottom = 10
			card.add_theme_stylebox_override("panel", c_sb)
			_window_body.add_child(card)
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 6)
			card.add_child(cv)

			var hdr := HBoxContainer.new()
			cv.add_child(hdr)
			var tl := Label.new()
			tl.text = str(d.get("title", "Daily Timber Commission"))
			tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tl.add_theme_font_size_override("font_size", 16)
			tl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56) if dst != "locked" else Color(0.68, 0.62, 0.52))
			hdr.add_child(tl)

			var badge := Label.new()
			match dst:
				"available":
					badge.text = "● AVAILABLE!"
					badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
				"ready_turn_in":
					badge.text = "★ READY TO TURN IN!"
					badge.add_theme_color_override("font_color", Color(0.56, 0.98, 0.54))
				"in_progress":
					badge.text = "◆ IN PROGRESS"
					badge.add_theme_color_override("font_color", Color(0.56, 0.84, 1.0))
				"cooldown":
					badge.text = "⏱ Resets in %s" % GameState.format_cooldown_hm(int(d.get("cooldown_s", 0)))
					badge.add_theme_color_override("font_color", Color(0.84, 0.72, 0.54))
				_:
					badge.text = "LOCKED"
					badge.add_theme_color_override("font_color", Color(0.60, 0.54, 0.46))
			badge.add_theme_font_size_override("font_size", 13)
			hdr.add_child(badge)

			var did_s: String = str(d.get("id", ""))
			if not did_s.is_empty() and dst in ["available", "in_progress", "ready_turn_in"]:
				var is_dtr := (GameState.tracked_quest_id == did_s)
				var dtr_btn := _make_btn(
					"★ Tracking" if is_dtr else "Track Quest",
					Color(0.56, 0.38, 0.08) if is_dtr else Color(0.20, 0.28, 0.40),
					Color(1.0, 0.88, 0.34) if is_dtr else Color(0.72, 0.86, 1.0)
				)
				dtr_btn.custom_minimum_size = Vector2(102, 24)
				dtr_btn.add_theme_font_size_override("font_size", 11)
				var did_cap := did_s
				dtr_btn.pressed.connect(func():
					AudioManager.confirm()
					if GameState.tracked_quest_id != did_cap:
						_quest_tracker_box_hidden = false
					GameState.set_tracked_quest(did_cap)
					_refresh_quest_tracker_hud()
					open_quests_modal("dailies", true)
				)
				hdr.add_child(dtr_btn)
				if is_dtr and _quest_tracker_box_hidden:
					var dsh_btn := _make_btn("Show Box", Color(0.18, 0.34, 0.24), Color(0.66, 0.94, 0.68))
					dsh_btn.custom_minimum_size = Vector2(76, 26)
					dsh_btn.add_theme_font_size_override("font_size", 11)
					dsh_btn.pressed.connect(func():
						AudioManager.blip()
						_quest_tracker_box_hidden = false
						_refresh_quest_tracker_hud()
						open_quests_modal("dailies", true)
					)
					hdr.add_child(dsh_btn)

			if dst == "locked":
				var ll := Label.new()
				ll.text = str(d.get("locked_hint", "Complete the skill unlock quest to unlock Daily Commissions."))
				ll.autowrap_mode = TextServer.AUTOWRAP_WORD
				ll.add_theme_font_size_override("font_size", 12)
				ll.add_theme_color_override("font_color", Color(0.66, 0.60, 0.50))
				cv.add_child(ll)
			else:
				var body_r := HBoxContainer.new()
				body_r.add_theme_constant_override("separation", 10)
				cv.add_child(body_r)

				var lid := str(d.get("log_id", "birch_logs"))
				var ic := TextureRect.new()
				ic.custom_minimum_size = Vector2(40, 40)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				ic.texture = GameState.get_item_icon(lid)
				body_r.add_child(ic)

				var bv := VBoxContainer.new()
				bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bv.add_theme_constant_override("separation", 3)
				body_r.add_child(bv)

				var qty := int(d.get("qty", 10))
				var have_q := int(d.get("have_qty", 0))
				var req_lvl := int(d.get("req_lvl", 1))
				var lnm := str(d.get("log_name", lid))
				var sk_nm := str(d.get("skill", "Woodcutting"))
				var desc_l := Label.new()
				if dst == "cooldown":
					desc_l.text = "Next Order: %d %s (Requires %s Lv.%d)  •  Visit %s (%s)" % [qty, lnm, sk_nm, req_lvl, str(d["giver"]), str(d["region"])]
				elif dst == "available":
					desc_l.text = "Visit %s in %s to accept: %d %s (%s Lv.%d)" % [str(d["giver"]), str(d["region"]), qty, lnm, sk_nm, req_lvl]
				else:
					desc_l.text = "Gather %d %s (%d / %d in Bag)  •  %s Lv.%d  •  Deliver to %s" % [qty, lnm, mini(have_q, qty), qty, sk_nm, req_lvl, str(d["giver"])]
				desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD
				desc_l.add_theme_font_size_override("font_size", 13)
				desc_l.add_theme_color_override("font_color", Color(0.96, 0.93, 0.86))
				bv.add_child(desc_l)

				if dst in ["in_progress", "ready_turn_in"]:
					var pbar := ProgressBar.new()
					pbar.min_value = 0.0
					pbar.max_value = float(maxi(1, qty))
					pbar.value = float(mini(have_q, qty))
					pbar.custom_minimum_size = Vector2(0, 14)
					_style_bar(pbar, Color(0.36, 0.88, 0.42) if dst == "ready_turn_in" else Color(0.42, 0.74, 0.96))
					bv.add_child(pbar)

				var rew_l := Label.new()
				rew_l.text = "Reward: +%d %s XP  •  +%d Gold  •  Lifetime Completed: %d" % [int(d.get("xp", 120)), sk_nm, int(d.get("gold", 85)), int(d.get("completed_count", 0))]
				rew_l.add_theme_font_size_override("font_size", 12)
				rew_l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
				bv.add_child(rew_l)

	# 4. Completed Quests Tab
	else:
		var total_wc_d := int(GameState.flags.get("garrick_daily_count", 0))
		var total_hu_d := int(GameState.flags.get("dain_daily_count", 0))
		if total_wc_d > 0 or total_hu_d > 0:
			var sum_p := PanelContainer.new()
			sum_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var s_sb := _make_panel_style(Color(0.18, 0.24, 0.16, 0.94), Color(0.62, 0.90, 0.52), 10, 1)
			s_sb.content_margin_left = 12; s_sb.content_margin_right = 12; s_sb.content_margin_top = 8; s_sb.content_margin_bottom = 8
			sum_p.add_theme_stylebox_override("panel", s_sb)
			_window_body.add_child(sum_p)
			var parts_d: Array[String] = []
			if total_wc_d > 0:
				parts_d.append("Timber Orders: %d" % total_wc_d)
			if total_hu_d > 0:
				parts_d.append("Hunting Orders: %d" % total_hu_d)
			var sl := Label.new()
			sl.text = "★ Lifetime Daily Commissions Completed — %s" % "  •  ".join(parts_d)
			sl.add_theme_font_size_override("font_size", 13)
			sl.add_theme_color_override("font_color", Color(0.84, 0.98, 0.72))
			sum_p.add_child(sl)

		if done_arr.is_empty():
			var empty_c := Label.new()
			empty_c.text = "No completed quests yet — your completed adventures and skill unlocks will be recorded here!"
			empty_c.autowrap_mode = TextServer.AUTOWRAP_WORD
			empty_c.add_theme_font_size_override("font_size", 14)
			empty_c.add_theme_color_override("font_color", Color(0.80, 0.74, 0.62))
			_window_body.add_child(empty_c)
			return
		for cq in done_arr:
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var c_sb := _make_panel_style(Color(0.17, 0.15, 0.12, 0.92), Color(0.64, 0.56, 0.36), 10, 1)
			c_sb.content_margin_left = 12; c_sb.content_margin_right = 12; c_sb.content_margin_top = 8; c_sb.content_margin_bottom = 8
			card.add_theme_stylebox_override("panel", c_sb)
			_window_body.add_child(card)
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 3)
			card.add_child(cv)

			var hdr := HBoxContainer.new()
			cv.add_child(hdr)
			var tl := Label.new()
			tl.text = "✓  %s" % str(cq.get("title", "Quest"))
			tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tl.add_theme_font_size_override("font_size", 15)
			tl.add_theme_color_override("font_color", Color(0.76, 0.96, 0.64))
			hdr.add_child(tl)

			var reg := Label.new()
			reg.text = "[%s]  •  %s" % [str(cq.get("category", "Quest")), str(cq.get("region", "Solara"))]
			reg.add_theme_font_size_override("font_size", 11)
			reg.add_theme_color_override("font_color", Color(0.74, 0.68, 0.56))
			hdr.add_child(reg)

			var sl2 := Label.new()
			sl2.text = str(cq.get("summary", ""))
			sl2.autowrap_mode = TextServer.AUTOWRAP_WORD
			sl2.add_theme_font_size_override("font_size", 12)
			sl2.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72))
			cv.add_child(sl2)

func _resolve_shop_keeper_meta(shop_title: String) -> Dictionary:
	var low := shop_title.to_lower()
	if "bakery" in low or "talia" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-baker-talia.png", "sub": "Freshly baked hearth pastries & travel treats"}
	if "herb" in low or "bram" in low or "sickle" in low or "harvest" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png", "sub": "Progressive Forager's Sickles (Lv.1–95), Wildkin tonics & fair gold for harvested flora"}
	if "grocer" in low or "claire" in low or "market" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-grocer-claire.png", "sub": "Sunmeadow orchard produce, fresh fruit & fair trade"}
	if "pip" in low or "mill" in low or "pantry" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png", "sub": "Stone-ground flour, golden wheat, farm butter, honey & hearth spices"}
	if "martha" in low or "dairy" in low or "red barn" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-barn-martha.png", "sub": "Fresh morning milk, free-range eggs, thick barn cream & aged farmstead cheddar"}
	if "orin" in low or "book" in low or "archive" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-keeper-orin.png", "sub": "Collector of rare antique books, Solara chronicles & lost journals"}
	if "guild" in low or "bond crystal" in low or "aldric" in low:
		return {"portrait": "res://assets/sprites/portrait-aldric.png", "sub": "Works on any Wildkin — higher tiers boost bond odds on stronger & rarer Wildkin"}
	if "dain" in low or "hunt" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-camp-dain.png", "sub": "Progressive Hunting Bows, Quiver Arrows, Woodland Traps & Fair Coin for Pelts"}
	if "torin" in low or "emberkeeper" in low or "firestriker" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-emberkeeper-torin-sit.png", "sub": "Progressive Kindling Firestrikers (Lv.1–85) & Campfire Mastery"}
	if "vespera" in low or "apothecary" in low or "alchemy" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-alchemist-vespera.png", "sub": "Herbal Elixirs, Status Remedies & Alchemical Supplies"}
	if "barnaby" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-angler-barnaby.png", "sub": "Riverbank baits, progressive rods & fair coin for your fresh catch"}
	if "hook & line" in low or "tackle" in low or "outfitter" in low or "corin" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-merchant-corin.png", "sub": "Daily fresh fish, river baits, progressive rods & fishmonger trade"}
	if "pickaxe" in low or "ore forge" in low or "mining" in low:
		var p_port := "res://assets/sprites/npc_hd2d/npc-apprentice-leo.png" if "leo" in low else "res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png"
		return {"portrait": p_port, "sub": "Progressive Mining Pickaxes (Lv.1–95) & fair gold for mined ores and uncut gems"}
	if "rowan" in low or "timber" in low or "axe" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png", "sub": "Progressive Woodcutting Axes (Lv.1–95) & fair gold for cut Solara timber"}
	if "galen" in low or "tool belt" in low or "bags" in low:
		return {"portrait": "res://assets/sprites/npc_hd2d/npc-wayfarer-galen.png", "sub": "Quick Tool Belts (2–5 slots) & Travel Packs (24–110 bag slots)"}
	return {"portrait": "", "sub": "Quality goods & fair coin for every Warden"}

func _is_previewable_tool(item_id: String) -> bool:
	return not _get_tool_preview_info(item_id).is_empty()

func _get_tool_preview_info(item_id: String) -> Dictionary:
	for pk in GameState.MINING_PICKAXE_TIERS:
		if str(pk["id"]) == item_id:
			var t := int(pk["tier"])
			var tex := GameState.load_crisp_tex("res://assets/sprites/pickaxe-%s.png" % item_id)
			return {
				"id": item_id, "name": str(pk["name"]), "category": "Mining Pickaxe", "skill_id": "mining", "skill_label": "Mining",
				"tier": t, "max_tier": 20, "min_level": int(pk["min_level"]), "price": int(pk["price"]),
				"accent": pk.get("accent", Color(0.86, 0.72, 0.36)),
				"tex": tex if tex != null else GameState.get_item_icon(item_id),
				"stats": [
					{"k": "Mining Pace", "v": "%.2f×" % float(pk["mine_speed"])},
					{"k": "Double Ore", "v": "+%d%%" % int(round(float(pk["double_ore"]) * 100.0))},
					{"k": "Uncut Gem Odds", "v": "+%.1f%%" % (float(pk["gem_bonus"]) * 100.0)},
				],
			}
	for ax in GameState.WOODCUTTING_AXE_TIERS:
		if str(ax["id"]) == item_id:
			var t := int(ax["tier"])
			var tex := GameState.load_crisp_tex("res://assets/sprites/axe-%s.png" % item_id)
			return {
				"id": item_id, "name": str(ax["name"]), "category": "Woodcutting Axe", "skill_id": "woodcutting", "skill_label": "Woodcutting",
				"tier": t, "max_tier": 20, "min_level": int(ax["min_level"]), "price": int(ax["price"]),
				"accent": ax.get("accent", Color(0.86, 0.72, 0.36)),
				"tex": tex if tex != null else GameState.get_item_icon(item_id),
				"stats": [
					{"k": "Chop Speed", "v": "%.2f×" % float(ax["chop_speed"])},
					{"k": "Double Logs", "v": "+%d%%" % int(round(float(ax["double_log"]) * 100.0))},
					{"k": "Bird's Nest Odds", "v": "+%.1f%%" % (float(ax["cache_bonus"]) * 100.0)},
				],
			}
	for sc in GameState.HARVESTING_SICKLE_TIERS:
		if str(sc["id"]) == item_id:
			var t := int(sc["tier"])
			var tex := GameState.load_crisp_tex("res://assets/sprites/sickle-%s.png" % item_id)
			return {
				"id": item_id, "name": str(sc["name"]), "category": "Harvesting Sickle", "skill_id": "harvesting", "skill_label": "Harvesting",
				"tier": t, "max_tier": 20, "min_level": int(sc["min_level"]), "price": int(sc["price"]),
				"accent": sc.get("accent", Color(0.56, 0.88, 0.44)),
				"tex": tex if tex != null else GameState.get_item_icon(item_id),
				"stats": [
					{"k": "Harvest Pace", "v": "%.2f×" % float(sc["harvest_speed"])},
					{"k": "Double Yield", "v": "+%d%%" % int(round(float(sc["double_yield"]) * 100.0))},
					{"k": "Rare Find Bonus", "v": "+%.1f%%" % (float(sc["rare_bonus"]) * 100.0)},
				],
			}
	for rd in GameState.FISHING_ROD_TIERS:
		if str(rd["id"]) == item_id:
			var t := int(rd["tier"])
			var tex := GameState.load_crisp_tex("res://assets/sprites/rods_hi/rod_hi-%s.png" % item_id)
			if tex == null:
				tex = GameState.load_crisp_tex("res://assets/sprites/rod-%s.png" % item_id)
			return {
				"id": item_id, "name": str(rd["name"]), "category": "Fishing Rod", "skill_id": "fishing", "skill_label": "Fishing",
				"tier": t, "max_tier": 20, "min_level": int(rd["min_level"]), "price": int(rd["price"]),
				"accent": rd.get("accent", Color(0.42, 0.84, 0.98)),
				"tex": tex if tex != null else GameState.get_item_icon(item_id),
				"stats": [
					{"k": "Cast Pace", "v": "%.2f×" % float(rd["reel_speed"])},
					{"k": "Higher-Tier Fish", "v": "+%d%%" % int(round(float(rd["high_tier_boost"]) * 100.0))},
					{"k": "Trophy Odds", "v": "+%.1f%%" % (float(rd["trophy_bonus"]) * 100.0)},
				],
			}
	for bw in GameState.HUNTING_BOW_TIERS:
		if str(bw["id"]) == item_id:
			var t := int(bw["tier"])
			var tex := GameState.load_crisp_tex("res://assets/sprites/hunt-%s.png" % item_id)
			return {
				"id": item_id, "name": str(bw["name"]), "category": "Hunting Bow", "skill_id": "hunting", "skill_label": "Hunting",
				"tier": t, "max_tier": 8, "min_level": int(bw["min_level"]), "price": int(bw["price"]),
				"accent": bw.get("accent", Color(0.90, 0.72, 0.34)),
				"tex": tex if tex != null else GameState.get_item_icon(item_id),
				"stats": [
					{"k": "Shot Damage", "v": "%d" % int(bw["power"])},
					{"k": "Shot Range", "v": "%.1fm" % float(bw["range_m"])},
					{"k": "Aim / Clean Crit", "v": "+%d%% / %d%%" % [int(round(float(bw["aim_bonus"]) * 100.0)), int(round(float(bw["crit"]) * 100.0))]},
				],
			}
	return {}

func close_tool_preview_modal() -> void:
	if _tool_preview_overlay != null and is_instance_valid(_tool_preview_overlay):
		_tool_preview_overlay.queue_free()
	_tool_preview_overlay = null

func open_tool_preview_modal(item_id: String, shop_title: String = "", stock_ids: Array = []) -> void:
	var info := _get_tool_preview_info(item_id)
	if info.is_empty():
		return
	close_tool_preview_modal()

	var meta: Dictionary = GameState.ITEMS_DB.get(item_id, {})
	var tier := int(info["tier"])
	var max_tier := int(info["max_tier"])
	var vis_tier := int(round(float(tier) / float(max_tier) * 20.0))
	var accent: Color = info["accent"]
	var req_lvl := int(info["min_level"])
	var skill_id := str(info["skill_id"])
	var cur_lvl := int(GameState.skills.get(skill_id, {}).get("level", 1))
	var price := int(info["price"])
	var owned := int(GameState.inventory.get(item_id, 0))
	var is_unique_owned := bool(meta.get("unique_tool", false)) and owned > 0
	var level_locked := (req_lvl > 0 and cur_lvl < req_lvl)
	var can_afford := (GameState.gold >= price)
	var can_buy := (price > 0) and can_afford and not is_unique_owned and not level_locked

	# Backdrop dimming overlay
	var overlay := ColorRect.new()
	overlay.name = "ToolPreviewOverlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.02, 0.03, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			AudioManager.blip()
			close_tool_preview_modal()
	)
	add_child(overlay)
	_tool_preview_overlay = overlay

	# Centered Showcase Window Frame
	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -355; frame.offset_right = 355
	frame.offset_top = -225; frame.offset_bottom = 225
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame_sb := _make_panel_style(Color(0.12, 0.095, 0.075, 0.99), accent.lerp(Color(0.96, 0.80, 0.36), 0.45), 16, 3)
	frame_sb.content_margin_left = 20; frame_sb.content_margin_right = 20
	frame_sb.content_margin_top = 18; frame_sb.content_margin_bottom = 18
	frame_sb.shadow_size = 18
	frame.add_theme_stylebox_override("panel", frame_sb)
	overlay.add_child(frame)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 14)
	frame.add_child(main_v)

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	main_v.add_child(hdr)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	hdr.add_child(title_v)

	var title_l := Label.new()
	title_l.text = str(info["name"])
	title_l.add_theme_font_size_override("font_size", 22)
	title_l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	title_v.add_child(title_l)

	var rarity_tag := "APEX LEGENDARY" if vis_tier >= 20 else ("CELESTIAL MASTERWORK" if vis_tier >= 19 else ("MYTHIC AURA" if vis_tier >= 16 else ("PRESTIGE AURA" if vis_tier >= 13 else ("REFINED CRAFT" if vis_tier >= 7 else "WORKSHOP GEAR"))))
	var sub_l := Label.new()
	sub_l.text = "%s  •  Tier %d / %d  •  %s" % [str(info["category"]), tier, max_tier, rarity_tag]
	sub_l.add_theme_font_size_override("font_size", 12)
	sub_l.add_theme_color_override("font_color", accent.lerp(Color(1.0, 0.94, 0.76), 0.35))
	title_v.add_child(sub_l)

	var close_b := _make_btn("X Close", Color(0.42, 0.16, 0.14), Color(0.96, 0.78, 0.42))
	close_b.custom_minimum_size = Vector2(88, 34)
	close_b.pressed.connect(func():
		AudioManager.blip()
		close_tool_preview_modal()
	)
	hdr.add_child(close_b)

	# Middle Split: Live Animated In-Game Tool Pedestal (Left) + Specs & Aura Breakdown (Right)
	var mid_h := HBoxContainer.new()
	mid_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_h.add_theme_constant_override("separation", 18)
	main_v.add_child(mid_h)

	var stage_panel := PanelContainer.new()
	stage_panel.custom_minimum_size = Vector2(276, 276)
	var stage_sb := _make_panel_style(Color(0.06, 0.055, 0.065, 0.98), accent.lerp(Color(0.76, 0.60, 0.30), 0.35), 14, 2)
	stage_sb.content_margin_left = 4; stage_sb.content_margin_right = 4; stage_sb.content_margin_top = 4; stage_sb.content_margin_bottom = 4
	stage_panel.add_theme_stylebox_override("panel", stage_sb)
	mid_h.add_child(stage_panel)

	var preview_stage := ToolPreviewStageScript.new()
	preview_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	preview_stage.custom_minimum_size = Vector2(268, 268)
	preview_stage.configure(info["tex"], vis_tier, accent, item_id)
	stage_panel.add_child(preview_stage)

	# Right Column: Description, Visual Aura Note, Stat Tiles, Requirement Pill
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 10)
	mid_h.add_child(right_v)

	var desc_l := Label.new()
	desc_l.text = str(meta.get("desc", ""))
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_l.add_theme_font_size_override("font_size", 13)
	desc_l.add_theme_color_override("font_color", Color(0.90, 0.86, 0.76))
	right_v.add_child(desc_l)

	# Visual Effect Tag Pill
	var aura_txt := "In-Game Look: Hand-crafted %s finish" % str(info["category"]).to_lower()
	if vis_tier >= 20:
		aura_txt = "★ In-Game VFX: Prismatic Solara Apex starburst & orbiting starlight!"
	elif vis_tier >= 19:
		aura_txt = "★ In-Game VFX: Orbiting golden starlight constellation aura!"
	elif vis_tier >= 16:
		aura_txt = "★ In-Game VFX: Radiant dual-ring glowing energy aura & rising wisps!"
	elif vis_tier >= 13:
		aura_txt = "✦ In-Game VFX: Glowing prestige aura ring & rising sparks!"
	elif vis_tier >= 7:
		aura_txt = "✦ In-Game VFX: Subtle tinted sheen & metallic rim gleam!"
	var aura_panel := PanelContainer.new()
	var aura_sb := _make_panel_style(Color(0.16, 0.13, 0.10, 0.96), accent.lerp(Color(0.84, 0.70, 0.36), 0.35), 9, 1)
	aura_sb.content_margin_left = 10; aura_sb.content_margin_right = 10; aura_sb.content_margin_top = 6; aura_sb.content_margin_bottom = 6
	aura_panel.add_theme_stylebox_override("panel", aura_sb)
	right_v.add_child(aura_panel)
	var aura_l := Label.new()
	aura_l.text = aura_txt
	aura_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	aura_l.add_theme_font_size_override("font_size", 12)
	aura_l.add_theme_color_override("font_color", accent.lerp(Color(1.0, 0.96, 0.82), 0.50))
	aura_panel.add_child(aura_l)

	# Stats List
	for st in info["stats"]:
		var srow := PanelContainer.new()
		var ssb := _make_panel_style(Color(0.16, 0.125, 0.095, 0.94), Color(0.46, 0.38, 0.24), 8, 1)
		ssb.content_margin_left = 12; ssb.content_margin_right = 12; ssb.content_margin_top = 6; ssb.content_margin_bottom = 6
		srow.add_theme_stylebox_override("panel", ssb)
		right_v.add_child(srow)
		var sh := HBoxContainer.new()
		srow.add_child(sh)
		var kl := Label.new()
		kl.text = str(st["k"])
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kl.add_theme_font_size_override("font_size", 13)
		kl.add_theme_color_override("font_color", Color(0.82, 0.78, 0.68))
		sh.add_child(kl)
		var vl := Label.new()
		vl.text = str(st["v"])
		vl.add_theme_font_size_override("font_size", 14)
		vl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
		sh.add_child(vl)

	var req_l := Label.new()
	req_l.text = "Requires %s Lv.%d  (Your Level: %d)" % [str(info["skill_label"]), req_lvl, cur_lvl]
	req_l.add_theme_font_size_override("font_size", 13)
	req_l.add_theme_color_override("font_color", Color(0.56, 0.92, 0.58) if not level_locked else Color(0.96, 0.58, 0.44))
	right_v.add_child(req_l)

	# Footer Action Row: Back to Shop + Direct Buy Button!
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	main_v.add_child(foot)

	var back_b := _make_btn("← Back to Shop", Color(0.24, 0.19, 0.14), Color(0.84, 0.68, 0.34))
	back_b.custom_minimum_size = Vector2(148, 38)
	back_b.pressed.connect(func():
		AudioManager.blip()
		close_tool_preview_modal()
	)
	foot.add_child(back_b)

	var price_lbl := Label.new()
	price_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price_lbl.text = ("Starter Tool" if price <= 0 else ("Price: %d G  •  Your Gold: %d G" % [price, GameState.gold]))
	price_lbl.add_theme_font_size_override("font_size", 14)
	price_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40) if can_afford else Color(0.92, 0.48, 0.42))
	foot.add_child(price_lbl)

	if price > 0:
		var buy_txt := "Buy for %d G" % price
		var buy_col := Color(0.20, 0.50, 0.25)
		if is_unique_owned:
			buy_txt = "Already Owned"
			buy_col = Color(0.24, 0.36, 0.26)
		elif level_locked:
			buy_txt = "Requires %s Lv.%d" % [str(info["skill_label"]), req_lvl]
			buy_col = Color(0.34, 0.22, 0.20)
		elif not can_afford:
			buy_txt = "Need %d G" % price
			buy_col = Color(0.28, 0.22, 0.18)
		var buy_b := _make_btn(buy_txt, buy_col)
		buy_b.custom_minimum_size = Vector2(170, 38)
		buy_b.disabled = not can_buy
		buy_b.pressed.connect(func():
			if not can_buy:
				return
			if not GameState.can_add_item(item_id, 1):
				AudioManager.blip()
				show_toast("Your bag is full (%d/%d slots)! Stash items in your Bedroom Chest or upgrade your pack at Outfitter Galen's stall." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
				return
			GameState.gold -= price
			GameState.add_item(item_id, 1)
			GameState.save_game()
			_play_xp_chime(true)
			show_toast("Purchased %s for %d G!" % [str(info["name"]), price])
			close_tool_preview_modal()
			if not shop_title.is_empty():
				open_shop_modal(shop_title, stock_ids, "buy")
		)
		foot.add_child(buy_b)

func open_shop_modal(shop_title: String, stock_ids: Array, active_tab: String = "") -> void:
	if not active_tab.is_empty():
		_shop_active_tab = active_tab
	_open_window(shop_title, "shop", false, false)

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

	var low_title := shop_title.to_lower()
	var is_tackle_shop := ("tackle" in low_title or "hook & line" in low_title or "barnaby" in low_title)
	var is_corin_tackle := is_tackle_shop and ("hook & line" in low_title or "tackle" in low_title or "corin" in low_title)
	var is_mining_shop := ("pickaxe" in low_title or "ore forge" in low_title or "mining" in low_title)
	var is_timber_shop := (not is_mining_shop) and ("rowan" in low_title or "timber" in low_title or "axe" in low_title)
	var is_harvest_shop := ("herb" in low_title or "bram" in low_title or "sickle" in low_title or "harvest" in low_title)
	var is_bakery_shop := ("bakery" in low_title or "talia" in low_title)
	var is_alchemy_shop := ("vespera" in low_title or "apothecary" in low_title or "alchemy" in low_title)
	var is_firestriker_shop := ("torin" in low_title or "emberkeeper" in low_title or "firestriker" in low_title)
	var is_book_shop := ("orin" in low_title or "book" in low_title or "archive" in low_title)
	var is_gear_shop := ("galen" in low_title or "tool belt" in low_title or "bags" in low_title)
	var is_hunt_shop := ("dain" in low_title or "hunt" in low_title)
	var is_guild_shop := ("guild" in low_title or "bond crystal" in low_title)
	var is_dairy_shop := ("martha" in low_title or "dairy" in low_title)
	var is_mill_shop := ("pip" in low_title or "mill" in low_title)
	var is_grocer_shop := ("claire" in low_title or "produce" in low_title)
	if is_corin_tackle:
		if not (_shop_active_tab in ["fresh_fish", "rods", "baits", "sell"]):
			_shop_active_tab = "rods"
	elif is_hunt_shop:
		if not (_shop_active_tab in ["bows", "arrows", "traps", "sell"]):
			_shop_active_tab = "bows"
	elif is_gear_shop:
		if not (_shop_active_tab in ["tool_belts", "bags", "sell"]):
			_shop_active_tab = "tool_belts"
	elif is_book_shop:
		_shop_active_tab = "sell"
	else:
		if _shop_active_tab != "sell":
			_shop_active_tab = "buy"
	var is_buy := (_shop_active_tab != "sell")

	if is_corin_tackle:
		for t_spec in [
			["fresh_fish", "Fresh Fish", Color(0.16, 0.42, 0.48), 108],
			["rods", "Fishing Rods", Color(0.20, 0.46, 0.24), 116],
			["baits", "Bait & Lures", Color(0.24, 0.36, 0.54), 114],
			["sell", "Sell Fish & Rods", Color(0.52, 0.36, 0.14), 134],
		]:
			var tk: String = str(t_spec[0])
			var is_act := (_shop_active_tab == tk)
			var tbtn := _make_btn(str(t_spec[1]), t_spec[2] if is_act else Color(0.22, 0.18, 0.14))
			tbtn.custom_minimum_size = Vector2(int(t_spec[3]), 32)
			tbtn.add_theme_font_size_override("font_size", 12)
			var tk_cap := tk
			tbtn.pressed.connect(func(): open_shop_modal(shop_title, stock_ids, tk_cap))
			tab_row.add_child(tbtn)
	elif is_hunt_shop:
		for h_spec in [
			["bows", "Bows", Color(0.20, 0.46, 0.24), 92],
			["arrows", "Arrows", Color(0.24, 0.36, 0.54), 98],
			["traps", "Traps", Color(0.46, 0.30, 0.16), 92],
			["sell", "Sell Pelts & Loot", Color(0.52, 0.36, 0.14), 138],
		]:
			var hk: String = str(h_spec[0])
			var is_act_h := (_shop_active_tab == hk)
			var hbtn := _make_btn(str(h_spec[1]), h_spec[2] if is_act_h else Color(0.22, 0.18, 0.14))
			hbtn.custom_minimum_size = Vector2(int(h_spec[3]), 32)
			hbtn.add_theme_font_size_override("font_size", 12)
			var hk_cap := hk
			hbtn.pressed.connect(func(): open_shop_modal(shop_title, stock_ids, hk_cap))
			tab_row.add_child(hbtn)
	elif is_gear_shop:
		for g_spec in [
			["tool_belts", "Tool Belts", Color(0.20, 0.46, 0.24), 118],
			["bags", "Bags & Packs", Color(0.24, 0.36, 0.54), 124],
			["sell", "Sell Goods", Color(0.52, 0.36, 0.14), 118],
		]:
			var gk: String = str(g_spec[0])
			var is_act_g := (_shop_active_tab == gk)
			var gbtn := _make_btn(str(g_spec[1]), g_spec[2] if is_act_g else Color(0.22, 0.18, 0.14))
			gbtn.custom_minimum_size = Vector2(int(g_spec[3]), 32)
			gbtn.add_theme_font_size_override("font_size", 12)
			var gk_cap := gk
			gbtn.pressed.connect(func(): open_shop_modal(shop_title, stock_ids, gk_cap))
			tab_row.add_child(gbtn)
	else:
		var buy_lbl := "Buy Tackle & Fish" if is_tackle_shop else ("Buy Pickaxes" if is_mining_shop else ("Buy Axes" if is_timber_shop else ("Buy Firestrikers" if is_firestriker_shop else ("Buy Potions & Herbs" if is_alchemy_shop else ("Buy Sickles & Tonics" if is_harvest_shop else ("Bags & Belts" if is_gear_shop else "Buy Supplies"))))))
		var buy_tab := _make_btn(buy_lbl, Color(0.20, 0.46, 0.24) if is_buy else Color(0.22, 0.18, 0.14))
		buy_tab.custom_minimum_size = Vector2(158 if (is_tackle_shop or is_harvest_shop or is_alchemy_shop or is_firestriker_shop) else 138, 32)
		buy_tab.pressed.connect(func(): open_shop_modal(shop_title, stock_ids, "buy"))
		tab_row.add_child(buy_tab)

		var sell_lbl := "Sell Fish & Rods" if is_tackle_shop else ("Sell Rare Books" if is_book_shop else ("Sell Ores & Gems" if is_mining_shop else ("Sell Timber" if is_timber_shop else ("Sell Harvest" if is_harvest_shop else ("Sell Potions" if is_alchemy_shop else ("Sell Dishes" if is_bakery_shop else "Sell Goods"))))))
		var sell_tab := _make_btn(sell_lbl, Color(0.52, 0.36, 0.14) if not is_buy else Color(0.22, 0.18, 0.14))
		sell_tab.custom_minimum_size = Vector2(146 if (is_mining_shop or is_tackle_shop) else 132, 32)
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
		# Dedicated Hook & Line Tackle Daily Fresh Fish Tab (strictly separated from Fishing Rods & Bait!)
		if is_corin_tackle and _shop_active_tab == "fresh_fish":
			var daily_hdr := Label.new()
			daily_hdr.text = "TODAY'S FRESH CATCH  (RANDOM DAILY STOCK)"
			daily_hdr.add_theme_font_size_override("font_size", 13)
			daily_hdr.add_theme_color_override("font_color", Color(0.54, 0.90, 0.98))
			_window_body.add_child(daily_hdr)
			_window_body.move_child(daily_hdr, grid.get_index())

			var fish_grid := GridContainer.new()
			fish_grid.columns = 2
			fish_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fish_grid.add_theme_constant_override("h_separation", 12)
			fish_grid.add_theme_constant_override("v_separation", 10)
			_window_body.add_child(fish_grid)
			_window_body.move_child(fish_grid, grid.get_index())

			for fslot in GameState.get_daily_tackle_fish_stock("sunmeadow_tackle"):
				var fprice := int(fslot["price"])
				var frem := int(fslot["remaining"])
				var fmax := int(fslot["max_stock"])
				var fw := float(fslot["weight_lb"])
				var fw_s := ("%.2f lb" % fw) if fw < 1.0 else ("%.1f lb" % fw)
				var fcan := (frem > 0 and GameState.gold >= fprice)

				var dcard := PanelContainer.new()
				dcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var dsb := _make_panel_style(Color(0.12, 0.19, 0.24, 0.96), Color(0.42, 0.78, 0.90), 11, 2)
				dsb.content_margin_left = 12; dsb.content_margin_right = 12; dsb.content_margin_top = 10; dsb.content_margin_bottom = 10
				dsb.shadow_size = 3
				dcard.add_theme_stylebox_override("panel", dsb)
				fish_grid.add_child(dcard)

				var dcv := VBoxContainer.new()
				dcv.add_theme_constant_override("separation", 6)
				dcard.add_child(dcv)
				var dtop := HBoxContainer.new()
				dtop.add_theme_constant_override("separation", 10)
				dcv.add_child(dtop)
				var dib := PanelContainer.new()
				var dib_sb := _make_panel_style(Color(0.07, 0.12, 0.16), Color(0.40, 0.74, 0.86), 8, 1)
				dib_sb.content_margin_left = 6; dib_sb.content_margin_right = 6; dib_sb.content_margin_top = 6; dib_sb.content_margin_bottom = 6
				dib_sb.shadow_size = 0
				dib.add_theme_stylebox_override("panel", dib_sb)
				dtop.add_child(dib)
				var dic := TextureRect.new()
				dic.custom_minimum_size = Vector2(40, 40)
				dic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				dic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				dic.texture = GameState.get_item_icon(str(fslot["species_id"]))
				dib.add_child(dic)

				var dtv := VBoxContainer.new()
				dtv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				dtop.add_child(dtv)
				var dnr := HBoxContainer.new()
				dtv.add_child(dnr)
				var dnl := Label.new()
				dnl.text = str(fslot["name"])
				dnl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				dnl.add_theme_font_size_override("font_size", 15)
				dnl.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
				dnr.add_child(dnl)
				var dstk := Label.new()
				dstk.text = ("Today: %d/%d" % [frem, fmax]) if frem > 0 else "Sold Out"
				dstk.add_theme_font_size_override("font_size", 11)
				dstk.add_theme_color_override("font_color", Color(0.58, 0.90, 0.72) if frem > 0 else Color(0.88, 0.46, 0.42))
				dnr.add_child(dstk)
				var ddl := Label.new()
				ddl.text = "Fresh %s (%.1f\") • %s daily catch" % [fw_s, float(fslot["length_in"]), str(fslot["rarity"])]
				ddl.add_theme_font_size_override("font_size", 12)
				ddl.add_theme_color_override("font_color", Color(0.76, 0.86, 0.92))
				dtv.add_child(ddl)

				var dfoot := HBoxContainer.new()
				dfoot.add_theme_constant_override("separation", 8)
				dcv.add_child(dfoot)
				var dpr := Label.new()
				dpr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				dpr.text = "Price: %d G" % fprice
				dpr.add_theme_font_size_override("font_size", 14)
				dpr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36) if GameState.gold >= fprice else Color(0.88, 0.42, 0.38))
				dfoot.add_child(dpr)
				var slot_cap: Dictionary = fslot
				var dbtn := _make_btn("Sold Out" if frem <= 0 else ("Buy" if fcan else "Need %dG" % fprice), Color(0.18, 0.46, 0.36) if fcan else Color(0.28, 0.22, 0.18))
				dbtn.custom_minimum_size = Vector2(96, 30)
				dbtn.disabled = not fcan
				dbtn.pressed.connect(func():
					var res := GameState.buy_daily_tackle_fish(slot_cap)
					if bool(res.get("ok", false)):
						_play_xp_chime(true)
						show_toast("Bought fresh %s (%s) for %d G!" % [str(slot_cap["name"]), fw_s, fprice])
						open_shop_modal(shop_title, stock_ids, "fresh_fish")
					else:
						show_toast(str(res.get("reason", "Cannot buy right now.")))
				)
				dfoot.add_child(dbtn)
			return

		for item_id in stock_ids:
			if not GameState.ITEMS_DB.has(item_id): continue
			var meta: Dictionary = GameState.ITEMS_DB[item_id]
			if is_corin_tackle:
				var k_f := str(meta.get("kind", ""))
				if _shop_active_tab == "rods" and k_f != "tool":
					continue
				if _shop_active_tab == "baits" and k_f != "bait":
					continue
			elif is_hunt_shop:
				var hk_f := str(meta.get("kind", ""))
				if _shop_active_tab == "bows" and hk_f != "tool":
					continue
				if _shop_active_tab == "arrows" and hk_f != "ammo":
					continue
				if _shop_active_tab == "traps" and hk_f != "trap":
					continue
			elif is_gear_shop:
				var ug_k := str(meta.get("upgrade_kind", ""))
				if _shop_active_tab == "tool_belts" and ug_k != "tool_belt":
					continue
				if _shop_active_tab == "bags" and ug_k != "bag":
					continue
			var price: int = int(meta["price"])
			var owned: int = int(GameState.inventory.get(item_id, 0))
			var can_afford := (GameState.gold >= price)

			var is_tool_item := _is_previewable_tool(item_id)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var card_sb := _make_panel_style(Color(0.18, 0.14, 0.10, 0.96), Color(0.68, 0.54, 0.28), 11, 2)
			card_sb.content_margin_left = 12; card_sb.content_margin_right = 12; card_sb.content_margin_top = 10; card_sb.content_margin_bottom = 10
			card_sb.shadow_size = 3
			card.add_theme_stylebox_override("panel", card_sb)
			if is_tool_item:
				var card_hover_sb := _make_panel_style(Color(0.23, 0.18, 0.12, 0.98), Color(1.0, 0.86, 0.40), 11, 2)
				card_hover_sb.content_margin_left = 12; card_hover_sb.content_margin_right = 12; card_hover_sb.content_margin_top = 10; card_hover_sb.content_margin_bottom = 10
				card_hover_sb.shadow_size = 5
				card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				var id_prev: String = item_id
				card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", card_hover_sb))
				card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", card_sb))
				card.gui_input.connect(func(ev: InputEvent):
					if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
						AudioManager.blip()
						open_tool_preview_modal(id_prev, shop_title, stock_ids)
				)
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

			var is_gear_upg := (str(meta.get("kind", "")) == "gear_upgrade")
			var upg_belt_slots := int(meta.get("belt_slots", 0))
			var upg_bag_slots := int(meta.get("bag_slots", 0))
			var gear_owned := false
			if is_gear_upg:
				if upg_belt_slots > 0:
					gear_owned = GameState.tool_belt_capacity >= upg_belt_slots
				elif upg_bag_slots > 0:
					gear_owned = GameState.bag_capacity >= upg_bag_slots

			if gear_owned:
				var own_l := Label.new()
				own_l.text = "✓ Equipped"
				own_l.add_theme_font_size_override("font_size", 11)
				own_l.add_theme_color_override("font_color", Color(0.56, 0.96, 0.60))
				name_row.add_child(own_l)
			elif owned > 0 and not is_gear_upg:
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
			var req_wc_lvl: int = int(meta.get("min_woodcutting_level", 0))
			var req_harv_lvl: int = int(meta.get("min_harvesting_level", 0))
			var req_mine_lvl: int = int(meta.get("min_mining_level", 0))
			var req_hunt_lvl: int = int(meta.get("min_hunting_level", 0))
			var cur_fish_lvl: int = int(GameState.skills.get("fishing", {}).get("level", 1))
			var cur_wc_lvl: int = int(GameState.skills.get("woodcutting", {}).get("level", 1))
			var cur_harv_lvl: int = int(GameState.skills.get("harvesting", {}).get("level", 1))
			var cur_mine_lvl: int = int(GameState.skills.get("mining", {}).get("level", 1))
			var cur_hunt_lvl: int = int(GameState.skills.get("hunting", {}).get("level", 1))
			var is_unique_owned: bool = (bool(meta.get("unique_tool", false)) and owned > 0) or gear_owned
			var level_locked: bool = (req_fish_lvl > 0 and cur_fish_lvl < req_fish_lvl) or (req_wc_lvl > 0 and cur_wc_lvl < req_wc_lvl) or (req_harv_lvl > 0 and cur_harv_lvl < req_harv_lvl) or (req_mine_lvl > 0 and cur_mine_lvl < req_mine_lvl) or (req_hunt_lvl > 0 and cur_hunt_lvl < req_hunt_lvl)
			var can_buy: bool = can_afford and not is_unique_owned and not level_locked
			var btn_txt := "Upgrade" if is_gear_upg else "Buy"
			var btn_col := Color(0.54, 0.38, 0.14) if is_gear_upg else Color(0.20, 0.48, 0.25)
			if is_unique_owned:
				btn_txt = "✓ Owned" if is_gear_upg else "Owned"
				btn_col = Color(0.24, 0.36, 0.26)
			elif level_locked:
				btn_txt = ("Mine Lv.%d" % req_mine_lvl) if req_mine_lvl > 0 else (("Harv Lv.%d" % req_harv_lvl) if req_harv_lvl > 0 else (("WC Lv.%d" % req_wc_lvl) if req_wc_lvl > 0 else (("Hunt Lv.%d" % req_hunt_lvl) if req_hunt_lvl > 0 else ("Fish Lv.%d" % req_fish_lvl))))
				btn_col = Color(0.32, 0.22, 0.20)
			elif not can_afford:
				btn_txt = "Need %dG" % price
				btn_col = Color(0.28, 0.22, 0.18)
			if is_tool_item:
				var prev_btn := _make_btn("View Tool", Color(0.18, 0.28, 0.42), Color(0.62, 0.86, 1.0))
				prev_btn.custom_minimum_size = Vector2(88, 32)
				prev_btn.add_theme_font_size_override("font_size", 12)
				prev_btn.pressed.connect(func():
					AudioManager.blip()
					open_tool_preview_modal(id_c, shop_title, stock_ids)
				)
				foot.add_child(prev_btn)
			var btn := _make_btn(btn_txt, btn_col)
			btn.custom_minimum_size = Vector2(96, 32)
			btn.disabled = not can_buy
			btn.pressed.connect(func():
				if is_gear_upg:
					var gres := GameState.purchase_gear_upgrade(id_c)
					if not bool(gres.get("ok", false)):
						AudioManager.blip()
						show_toast(str(gres.get("msg", "Unable to upgrade right now.")))
						return
					_play_xp_chime(true)
					show_toast(str(gres.get("msg", "Upgraded!")))
					open_shop_modal(shop_title, stock_ids, _shop_active_tab)
					return
				if is_unique_owned:
					show_toast("You already own the %s!" % m_name)
					return
				if level_locked:
					if req_mine_lvl > 0:
						show_toast("Requires Mining Level %d to wield %s!" % [req_mine_lvl, m_name])
					elif req_harv_lvl > 0:
						show_toast("Requires Harvesting Level %d to wield %s!" % [req_harv_lvl, m_name])
					elif req_wc_lvl > 0:
						show_toast("Requires Woodcutting Level %d to wield %s!" % [req_wc_lvl, m_name])
					elif req_hunt_lvl > 0:
						show_toast("Requires Hunting Level %d to wield %s!" % [req_hunt_lvl, m_name])
					else:
						show_toast("Requires Fishing Level %d to wield %s!" % [req_fish_lvl, m_name])
					return
				if GameState.gold < price:
					show_toast("Not enough Gold!")
					return
				if not GameState.can_add_item(id_c, 1):
					AudioManager.blip()
					show_toast("Your bag is full (%d/%d slots)! Stash items in your Bedroom Chest or upgrade your pack at Outfitter Galen's stall." % [GameState.get_bag_used_slots(), GameState.bag_capacity])
					return
				GameState.gold -= price
				GameState.add_item(id_c, 1)
				GameState.save_game()
				_play_xp_chime(true)
				show_toast("Purchased %s for %d G!" % [m_name, price])
				open_shop_modal(shop_title, stock_ids, _shop_active_tab)
			)
			foot.add_child(btn)
			if str(meta.get("kind", "")) == "bait" and not bool(meta.get("unique_tool", false)):
				var p5 := price * 5
				var can5 := GameState.gold >= p5
				var b5 := _make_btn("x5 (%dG)" % p5, Color(0.18, 0.38, 0.50) if can5 else Color(0.24, 0.20, 0.18))
				b5.custom_minimum_size = Vector2(82, 32)
				b5.add_theme_font_size_override("font_size", 11)
				b5.disabled = not can5
				b5.pressed.connect(func():
					if GameState.gold < p5:
						show_toast("Not enough Gold for 5x %s!" % m_name)
						return
					if not GameState.can_add_item(id_c, 5):
						AudioManager.blip()
						show_toast("Your bag is full (%d/%d slots)! Free a slot before buying %s." % [GameState.get_bag_used_slots(), GameState.bag_capacity, m_name])
						return
					GameState.gold -= p5
					GameState.add_item(id_c, 5)
					GameState.save_game()
					_play_xp_chime(true)
					show_toast("Purchased 5x %s for %d G!" % [m_name, p5])
					open_shop_modal(shop_title, stock_ids, _shop_active_tab)
				)
				foot.add_child(b5)
	else:
		var any_sell := false
		# Dedicated Fishmonger Selling: Caught Fish & ★ Trophies are sold at Hook & Line Tackle / Barnaby's Stand!
		if is_tackle_shop:
			var reg_sum := GameState.get_regular_fish_summary()
			if int(reg_sum["count"]) > 0:
				var bulk_bar := PanelContainer.new()
				bulk_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.12, 0.24, 0.28, 0.96), Color(0.46, 0.84, 0.90), 10, 2))
				_window_body.add_child(bulk_bar)
				_window_body.move_child(bulk_bar, grid.get_index())
				var bh := HBoxContainer.new()
				bh.add_theme_constant_override("separation", 12)
				bulk_bar.add_child(bh)
				var bl := Label.new()
				bl.text = "Quick Sell: %d Regular Fish (exact weight payout: %d G) • ★ Trophy fish stay protected!" % [int(reg_sum["count"]), int(reg_sum["gold"])]
				bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bl.autowrap_mode = TextServer.AUTOWRAP_WORD
				bl.add_theme_font_size_override("font_size", 13)
				bl.add_theme_color_override("font_color", Color(0.88, 0.98, 1.0))
				bh.add_child(bl)
				var bbtn := _make_btn("Sell All Regular (+%dG)" % int(reg_sum["gold"]), Color(0.18, 0.48, 0.34))
				bbtn.custom_minimum_size = Vector2(180, 34)
				bbtn.pressed.connect(func():
					var res := GameState.sell_all_regular_fish()
					if int(res["count"]) > 0:
						_play_xp_chime(true)
						show_toast("Sold %d regular fish for %d G! (All ★ Trophy catches kept safe)" % [int(res["count"]), int(res["gold"])])
						open_shop_modal(shop_title, stock_ids, "sell")
				)
				bh.add_child(bbtn)
		elif is_mining_shop:
			var mine_sum := GameState.get_mining_summary()
			if int(mine_sum["count"]) > 0:
				var mbulk_bar := PanelContainer.new()
				mbulk_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.17, 0.23, 0.96), Color(0.76, 0.84, 0.96), 10, 2))
				_window_body.add_child(mbulk_bar)
				_window_body.move_child(mbulk_bar, grid.get_index())
				var mbh := HBoxContainer.new()
				mbh.add_theme_constant_override("separation", 12)
				mbulk_bar.add_child(mbh)
				var mbl := Label.new()
				mbl.text = "Quick Sell Ores & Gems: %d Mined Ores & Uncut Gems (Total payout: %d G)" % [int(mine_sum["count"]), int(mine_sum["gold"])]
				mbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				mbl.autowrap_mode = TextServer.AUTOWRAP_WORD
				mbl.add_theme_font_size_override("font_size", 13)
				mbl.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
				mbh.add_child(mbl)
				var mbbtn := _make_btn("Sell All Ores (+%dG)" % int(mine_sum["gold"]), Color(0.24, 0.36, 0.52))
				mbbtn.custom_minimum_size = Vector2(180, 34)
				mbbtn.pressed.connect(func():
					var res := GameState.sell_all_mining()
					if int(res["count"]) > 0:
						_play_xp_chime(true)
						show_toast("Sold %d mined ores & gems at Rowan's Forge for %d G!" % [int(res["count"]), int(res["gold"])])
						open_shop_modal(shop_title, stock_ids, "sell")
				)
				mbh.add_child(mbbtn)
		elif is_timber_shop:
			var tim_sum := GameState.get_timber_summary()
			if int(tim_sum["count"]) > 0:
				var tbulk_bar := PanelContainer.new()
				tbulk_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.22, 0.12, 0.96), Color(0.56, 0.86, 0.42), 10, 2))
				_window_body.add_child(tbulk_bar)
				_window_body.move_child(tbulk_bar, grid.get_index())
				var tbh := HBoxContainer.new()
				tbh.add_theme_constant_override("separation", 12)
				tbulk_bar.add_child(tbh)
				var tbl := Label.new()
				tbl.text = "Quick Sell Timber: %d Cut Logs across all wood tiers (Total payout: %d G)" % [int(tim_sum["count"]), int(tim_sum["gold"])]
				tbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				tbl.autowrap_mode = TextServer.AUTOWRAP_WORD
				tbl.add_theme_font_size_override("font_size", 13)
				tbl.add_theme_color_override("font_color", Color(0.90, 0.98, 0.86))
				tbh.add_child(tbl)
				var tbbtn := _make_btn("Sell All Timber (+%dG)" % int(tim_sum["gold"]), Color(0.22, 0.48, 0.24))
				tbbtn.custom_minimum_size = Vector2(180, 34)
				tbbtn.pressed.connect(func():
					var res := GameState.sell_all_timber()
					if int(res["count"]) > 0:
						_play_xp_chime(true)
						show_toast("Sold %d logs to Carpenter Rowan for %d G!" % [int(res["count"]), int(res["gold"])])
						open_shop_modal(shop_title, stock_ids, "sell")
				)
				tbh.add_child(tbbtn)
		elif is_harvest_shop:
			var harv_sum := GameState.get_harvest_summary()
			if int(harv_sum["count"]) > 0:
				var hbulk_bar := PanelContainer.new()
				hbulk_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.23, 0.16, 0.96), Color(0.46, 0.90, 0.58), 10, 2))
				_window_body.add_child(hbulk_bar)
				_window_body.move_child(hbulk_bar, grid.get_index())
				var hbh := HBoxContainer.new()
				hbh.add_theme_constant_override("separation", 12)
				hbulk_bar.add_child(hbh)
				var hbl := Label.new()
				hbl.text = "Quick Sell Harvest: %d Fruits, Mushrooms & Botanicals (Total payout: %d G)" % [int(harv_sum["count"]), int(harv_sum["gold"])]
				hbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hbl.autowrap_mode = TextServer.AUTOWRAP_WORD
				hbl.add_theme_font_size_override("font_size", 13)
				hbl.add_theme_color_override("font_color", Color(0.88, 0.98, 0.90))
				hbh.add_child(hbl)
				var hbbtn := _make_btn("Sell All Harvest (+%dG)" % int(harv_sum["gold"]), Color(0.18, 0.48, 0.28))
				hbbtn.custom_minimum_size = Vector2(180, 34)
				hbbtn.pressed.connect(func():
					var res := GameState.sell_all_harvest()
					if int(res["count"]) > 0:
						_play_xp_chime(true)
						show_toast("Sold %d harvested items to Herbalist Bram for %d G!" % [int(res["count"]), int(res["gold"])])
						open_shop_modal(shop_title, stock_ids, "sell")
				)
				hbh.add_child(hbbtn)
		elif is_bakery_shop:
			var cook_sum := GameState.get_cooked_summary()
			if int(cook_sum["count"]) > 0:
				var cbulk_bar := PanelContainer.new()
				cbulk_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.14, 0.08, 0.96), Color(0.98, 0.72, 0.30), 10, 2))
				_window_body.add_child(cbulk_bar)
				_window_body.move_child(cbulk_bar, grid.get_index())
				var cbh := HBoxContainer.new()
				cbh.add_theme_constant_override("separation", 12)
				cbulk_bar.add_child(cbh)
				var cbl := Label.new()
				cbl.text = "Quick Sell Cooked Dishes: %d Campfire Meals & Potions (Total payout: %d G)" % [int(cook_sum["count"]), int(cook_sum["gold"])]
				cbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				cbl.autowrap_mode = TextServer.AUTOWRAP_WORD
				cbl.add_theme_font_size_override("font_size", 13)
				cbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
				cbh.add_child(cbl)
				var cbbtn := _make_btn("Sell All Dishes (+%dG)" % int(cook_sum["gold"]), Color(0.56, 0.28, 0.10))
				cbbtn.custom_minimum_size = Vector2(180, 34)
				cbbtn.pressed.connect(func():
					var res := GameState.sell_all_cooked()
					if int(res["count"]) > 0:
						_play_xp_chime(true)
						show_toast("Sold %d cooked dishes to Baker Talia for %d G!" % [int(res["count"]), int(res["gold"])])
						open_shop_modal(shop_title, stock_ids, "sell")
				)
				cbh.add_child(cbbtn)
		elif is_tackle_shop == false and GameState.caught_fish.size() > 0 and is_grocer_shop:
			var tip_bar := PanelContainer.new()
			tip_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.16, 0.14, 0.10, 0.92), Color(0.68, 0.56, 0.30), 10, 1))
			_window_body.add_child(tip_bar)
			_window_body.move_child(tip_bar, grid.get_index())
			var tl := Label.new()
			tl.text = "Fishmonger Tip: Bring your caught fish to Hook & Line Tackle (west of Market Square) or Angler Barnaby to sell them!"
			tl.autowrap_mode = TextServer.AUTOWRAP_WORD
			tl.add_theme_font_size_override("font_size", 12)
			tl.add_theme_color_override("font_color", Color(0.90, 0.84, 0.68))
			tip_bar.add_child(tl)

		for item_id in GameState.inventory.keys():
			var qty: int = int(GameState.inventory[item_id])
			if qty <= 0 or not GameState.ITEMS_DB.has(item_id): continue
			var meta: Dictionary = GameState.ITEMS_DB[item_id]
			var sv: int = int(meta.get("sell", 0))
			if sv <= 0: continue
			var kind_s := str(meta.get("kind", ""))
			var is_fish := (kind_s == "fish")
			var is_rod_tool := (kind_s == "tool" and int(meta.get("min_fishing_level", 0)) > 0)
			var is_axe_tool := (kind_s == "tool" and int(meta.get("min_woodcutting_level", 0)) > 0)
			var is_pick_tool := (kind_s == "tool" and int(meta.get("min_mining_level", 0)) > 0)
			var is_sickle_tool := (kind_s == "tool" and int(meta.get("min_harvesting_level", 0)) > 0)
			var is_bow_tool := (kind_s == "tool" and int(meta.get("min_hunting_level", 0)) > 0)
			var iid_s: String = str(item_id)
			var is_hunt_loot: bool = (kind_s in ["pelt", "trophy", "ammo", "trap"] or bool(meta.get("perfected", false)) or iid_s in ["raw_rabbit", "raw_venison", "raw_boar_meat", "raw_wolf_haunch", "raw_bear_steak", "rabbit_pelt", "deer_hide", "boar_hide", "wolf_pelt", "bear_pelt"])
			var is_dairy_item: bool = (iid_s in ["fresh_milk", "farm_eggs", "farmstead_cream", "aged_cheddar", "fresh_butter"])
			var is_mill_item: bool = (iid_s in ["golden_wheat", "wheat_flour", "wild_oats", "wildflower_honey", "hearth_spices"])
			var is_herb_or_forage: bool = (kind_s in ["harvest", "berry"] or bool(meta.get("harvest_produce", false)) or iid_s in ["meadow_mushroom", "silvermint_herb", "golden_lavender", "glowcap_mushroom", "starberry", "crisp_sunapple", "blossom_peach", "sunberries"])

			# Strict Merchant Trade Specialization — EVERY merchant only buys goods matching their actual trade!
			if is_gear_shop:
				if kind_s != "gear_upgrade":
					continue
			elif is_tackle_shop:
				if not (is_fish or kind_s == "bait" or is_rod_tool):
					continue
			elif is_mining_shop:
				if not (kind_s in ["ore", "gem"] or bool(meta.get("mining_loot", false)) or is_pick_tool):
					continue
			elif is_timber_shop:
				if not (kind_s == "log" or is_axe_tool):
					continue
			elif is_harvest_shop:
				if not (is_herb_or_forage or is_sickle_tool):
					continue
			elif is_alchemy_shop:
				if not (kind_s == "potion" or bool(meta.get("alchemy_potion", false)) or is_herb_or_forage):
					continue
			elif is_bakery_shop:
				if not (bool(meta.get("cooked_food", false)) or item_id == "burnt_dish"):
					continue
			elif is_hunt_shop:
				if not (is_hunt_loot or is_bow_tool):
					continue
				if bool(meta.get("perfected", false)):
					sv = int(round(float(sv) * 1.15))
			elif is_firestriker_shop:
				if not (kind_s in ["log", "firestriker"]):
					continue
			elif is_guild_shop:
				if kind_s != "prism":
					continue
			elif is_dairy_shop:
				if not is_dairy_item:
					continue
			elif is_mill_shop:
				if not is_mill_item:
					continue
			elif is_grocer_shop:
				if not (is_herb_or_forage or kind_s == "ingredient") or is_fish or bool(meta.get("cooked_food", false)):
					continue
			elif is_book_shop:
				if kind_s != "book":
					continue
			else:
				if is_fish or kind_s in ["book", "gear_upgrade", "tool", "prism"] or bool(meta.get("cooked_food", false)):
					continue
			if is_fish:
				var regs := GameState.get_fish_by_species(item_id, false, true)
				if regs.is_empty():
					continue
				any_sell = true
				var min_w := float(regs[regs.size() - 1]["weight_lb"])
				var max_w := float(regs[0]["weight_lb"])
				var lightest_g := int(regs[regs.size() - 1]["sell_gold"])
				var total_g := 0
				for rf in regs:
					total_g += int(rf["sell_gold"])
				var size_sub := ""
				if regs.size() == 1:
					var w1 := ("%.2f lb" % max_w) if max_w < 1.0 else ("%.1f lb" % max_w)
					size_sub = "%s (%.1f\") • Exact Value: %d G" % [w1, float(regs[0]["length_in"]), total_g]
				else:
					var w_lo := ("%.2f" % min_w) if min_w < 1.0 else ("%.1f" % min_w)
					var w_hi := ("%.2f lb" % max_w) if max_w < 1.0 else ("%.1f lb" % max_w)
					size_sub = "Sizes: %s – %s • Exact Total: %d G" % [w_lo, w_hi, total_g]

				var fcard := PanelContainer.new()
				fcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				var fcard_sb := _make_panel_style(Color(0.14, 0.20, 0.22, 0.96), Color(0.46, 0.78, 0.84), 11, 2)
				fcard_sb.content_margin_left = 12; fcard_sb.content_margin_right = 12; fcard_sb.content_margin_top = 10; fcard_sb.content_margin_bottom = 10
				fcard_sb.shadow_size = 3
				fcard.add_theme_stylebox_override("panel", fcard_sb)
				grid.add_child(fcard)

				var fcv := VBoxContainer.new()
				fcv.add_theme_constant_override("separation", 8)
				fcard.add_child(fcv)
				var ftop := HBoxContainer.new()
				ftop.add_theme_constant_override("separation", 10)
				fcv.add_child(ftop)
				var fib := PanelContainer.new()
				var fib_sb := _make_panel_style(Color(0.09, 0.13, 0.16), Color(0.42, 0.74, 0.82), 8, 1)
				fib_sb.content_margin_left = 6; fib_sb.content_margin_right = 6; fib_sb.content_margin_top = 6; fib_sb.content_margin_bottom = 6
				fib_sb.shadow_size = 0
				fib.add_theme_stylebox_override("panel", fib_sb)
				ftop.add_child(fib)
				var fic := TextureRect.new()
				fic.custom_minimum_size = Vector2(40, 40)
				fic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				fic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				fic.texture = GameState.get_item_icon(item_id)
				fib.add_child(fic)
				var ftv := VBoxContainer.new()
				ftv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				ftop.add_child(ftv)
				var fnl := Label.new()
				fnl.text = "%s  x%d" % [meta["name"], regs.size()]
				fnl.add_theme_font_size_override("font_size", 15)
				fnl.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
				ftv.add_child(fnl)
				var fvl := Label.new()
				fvl.text = size_sub
				fvl.add_theme_font_size_override("font_size", 12)
				fvl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
				ftv.add_child(fvl)

				var ffoot := HBoxContainer.new()
				ffoot.alignment = BoxContainer.ALIGNMENT_END
				ffoot.add_theme_constant_override("separation", 8)
				fcv.add_child(ffoot)
				var fid_s: String = item_id
				var fm_name: String = str(meta["name"])
				var fs1 := _make_btn("Sell 1 (+%dG)" % lightest_g, Color(0.44, 0.34, 0.14))
				fs1.custom_minimum_size = Vector2(108, 30)
				fs1.pressed.connect(func():
					var sr := GameState.sell_one_regular_fish(fid_s)
					if bool(sr["sold"]):
						_play_xp_chime(true)
						open_shop_modal(shop_title, stock_ids, "sell")
				)
				ffoot.add_child(fs1)
				if regs.size() > 1:
					var fsa := _make_btn("Sell All (+%dG)" % total_g, Color(0.54, 0.36, 0.12))
					fsa.custom_minimum_size = Vector2(126, 30)
					fsa.pressed.connect(func():
						var sr := GameState.sell_regular_fish_species(fid_s)
						if int(sr["count"]) > 0:
							_play_xp_chime(true)
							show_toast("Sold %d %s for %d G!" % [int(sr["count"]), fm_name, int(sr["gold"])])
							open_shop_modal(shop_title, stock_ids, "sell")
					)
					ffoot.add_child(fsa)
				continue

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
					GameState._sanitize_tool_belt()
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

		# 2. Individual Protected ★ Trophy Fish Cards (deliberate one-by-one sell at Fish & Tackle shops only!)
		for tf in (GameState.get_all_trophy_fish() if is_tackle_shop else []):
			any_sell = true
			var t_uid: String = str(tf["uid"])
			var tsp_id: String = str(tf["species_id"])
			var t_name: String = str(tf["name"])
			var twt := float(tf["weight_lb"])
			var twt_s := ("%.2f lb" % twt) if twt < 1.0 else ("%.1f lb" % twt)
			var t_g := int(tf["sell_gold"])

			var tcard := PanelContainer.new()
			tcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var tsb := _make_panel_style(Color(0.24, 0.18, 0.08, 0.96), Color(1.0, 0.84, 0.28), 11, 2)
			tsb.content_margin_left = 12; tsb.content_margin_right = 12; tsb.content_margin_top = 10; tsb.content_margin_bottom = 10
			tsb.shadow_size = 3
			tcard.add_theme_stylebox_override("panel", tsb)
			grid.add_child(tcard)

			var tcv := VBoxContainer.new()
			tcv.add_theme_constant_override("separation", 8)
			tcard.add_child(tcv)
			var ttop := HBoxContainer.new()
			ttop.add_theme_constant_override("separation", 10)
			tcv.add_child(ttop)
			var tib := PanelContainer.new()
			var tib_sb := _make_panel_style(Color(0.14, 0.10, 0.05), Color(1.0, 0.84, 0.30), 8, 1)
			tib_sb.content_margin_left = 6; tib_sb.content_margin_right = 6; tib_sb.content_margin_top = 6; tib_sb.content_margin_bottom = 6
			tib_sb.shadow_size = 0
			tib.add_theme_stylebox_override("panel", tib_sb)
			ttop.add_child(tib)
			var tic := TextureRect.new()
			tic.custom_minimum_size = Vector2(40, 40)
			tic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tic.texture = GameState.get_item_icon(tsp_id)
			tib.add_child(tic)
			var ttv := VBoxContainer.new()
			ttv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ttop.add_child(ttv)
			var tnl := Label.new()
			tnl.text = "★ TROPHY %s" % t_name
			tnl.add_theme_font_size_override("font_size", 15)
			tnl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.58))
			ttv.add_child(tnl)
			var tvl := Label.new()
			tvl.text = "%s • %.1f\" • Trophy Payout: %d G" % [twt_s, float(tf["length_in"]), t_g]
			tvl.add_theme_font_size_override("font_size", 12)
			tvl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
			ttv.add_child(tvl)

			var tfoot := HBoxContainer.new()
			tfoot.alignment = BoxContainer.ALIGNMENT_END
			tcv.add_child(tfoot)
			var tbtn := _make_btn("Sell Trophy (+%dG)" % t_g, Color(0.58, 0.38, 0.10))
			tbtn.custom_minimum_size = Vector2(142, 30)
			tbtn.pressed.connect(func():
				var sr := GameState.sell_fish_by_uid(t_uid)
				if bool(sr["sold"]):
					_play_xp_chime(true)
					show_toast("Sold ★ Trophy %s (%s) for %d G!" % [t_name, twt_s, int(sr["gold"])])
					open_shop_modal(shop_title, stock_ids, "sell")
			)
			tfoot.add_child(tbtn)

		if not any_sell:
			var empty_card := PanelContainer.new()
			empty_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.17, 0.13, 0.09, 0.90), Color(0.52, 0.42, 0.24), 10, 1))
			_window_body.add_child(empty_card)
			var none_l := Label.new()
			if is_gear_shop:
				none_l.text = "No spare tool belts or travel bags to sell right now — if you find or upgrade past an extra belt or pack, Outfitter Galen buys them here!"
			elif is_hunt_shop:
				none_l.text = "No hunting pelts, game meat, bows, arrows, or traps to sell right now — Huntsman Dain pays extra for ★ Perfected Pelts!"
			elif is_guild_shop:
				none_l.text = "No spare Bond Crystals to sell back to the Warden's Guild right now."
			elif is_dairy_shop:
				none_l.text = "No spare milk, eggs, cream, butter, or cheese to sell to Barn Keeper Martha right now."
			elif is_mill_shop:
				none_l.text = "No grain, flour, oats, honey, or spices to sell to Miller Pip right now."
			elif is_firestriker_shop:
				none_l.text = "No surplus logs or firestrikers to sell to Emberkeeper Torin right now."
			elif is_alchemy_shop:
				none_l.text = "No brewed potions, elixirs, or wild herbs to sell to Apothecary Vespera right now."
			elif is_book_shop:
				none_l.text = "No rare antique books to sell to Keeper Orin right now — hunt wildlife, fell timber, or battle Wildkin to discover lost volumes!"
			elif is_tackle_shop:
				none_l.text = "No fish, surplus bait, or spare rods to sell right now — cast a line in Sunmeadow River or Woodland Pond!"
			elif is_mining_shop:
				none_l.text = "No mined ores, gems, or spare pickaxes to sell right now — mine rocky ore veins in the quarry or foothills!"
			elif is_timber_shop:
				none_l.text = "No cut timber or spare axes to sell right now — chop Birch, Oak, Pine, or Willow trees!"
			elif is_harvest_shop:
				none_l.text = "No harvested herbs, fruits, berries, or spare sickles to sell right now!"
			elif is_bakery_shop:
				none_l.text = "No cooked dishes to sell right now — cook meals over a hearth or campfire to sell at Baker Talia's Bakery!"
			else:
				none_l.text = "No matching produce or raw ingredients to sell here right now — visit each town specialist for fish, timber, pelts, cooked meals, or gear!"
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
	# Public 3D world golden sparkle celebration aura around the hero!
	if _local_player != null and is_instance_valid(_local_player) and _local_player.has_method("play_world_levelup_celebration"):
		_local_player.play_world_levelup_celebration(skill_id, new_level)
	# Non-blocking floating golden Level-Up banner right above the player's head (fades out cleanly, ZERO popup modal!)
	if _levelup_panel != null:
		_levelup_panel.visible = false
	var head_s := _get_local_head_screen_pos()
	_spawn_levelup_overhead_banner(head_s + Vector2(0.0, -54.0), _get_skill_icon(skill_id), sk_name, new_level)
	_show_mini_xp_tracker(skill_id)

# ==============================================================================
# CONTINUOUS MMO FISHING DOCK (Upper-Center — Cast Once, Percentage-Based Bites!)
# ==============================================================================
func _build_woodcutting_overlay() -> void:
	_wc_panel = PanelContainer.new()
	_wc_panel.name = "ContinuousWoodcuttingDock"
	_wc_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_wc_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_wc_panel.offset_left = -496
	_wc_panel.offset_right = -14
	_wc_panel.offset_top = 252
	_wc_panel.offset_bottom = 252
	_wc_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.09, 0.17, 0.11, 0.94), Color(0.56, 0.88, 0.46), 14, 2))
	_wc_panel.visible = false
	add_child(_wc_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_wc_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	var hdr_l := VBoxContainer.new()
	hdr_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_l.add_theme_constant_override("separation", 1)
	hdr.add_child(hdr_l)

	_wc_title_lbl = Label.new()
	_wc_title_lbl.text = "MEADOW BIRCH • WOODCUTTING LV. 1"
	_wc_title_lbl.clip_text = true
	_wc_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_wc_title_lbl.add_theme_font_size_override("font_size", 14)
	_wc_title_lbl.add_theme_color_override("font_color", Color(0.92, 0.98, 0.86))
	hdr_l.add_child(_wc_title_lbl)

	_wc_axe_lbl = Label.new()
	_wc_axe_lbl.text = "Flintstone Hatchet"
	_wc_axe_lbl.clip_text = true
	_wc_axe_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_wc_axe_lbl.add_theme_font_size_override("font_size", 12)
	_wc_axe_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	hdr_l.add_child(_wc_axe_lbl)

	var stop_b := _make_btn("Stop", Color(0.38, 0.18, 0.18))
	stop_b.custom_minimum_size = Vector2(72, 28)
	stop_b.pressed.connect(func():
		if _local_player != null and is_instance_valid(_local_player):
			if _local_player.has_method("set_chopping_stance"):
				_local_player.set_chopping_stance(false)
			if _local_player.has_signal("chopping_cancelled"):
				_local_player.chopping_cancelled.emit()
		set_woodcutting_dock(false)
	)
	hdr.add_child(stop_b)

	_wc_progress_bar = ProgressBar.new()
	_wc_progress_bar.min_value = 0.0
	_wc_progress_bar.max_value = 1.0
	_wc_progress_bar.value = 0.0
	_wc_progress_bar.show_percentage = false
	_wc_progress_bar.custom_minimum_size = Vector2(0, 14)
	_style_bar(_wc_progress_bar, Color(0.36, 0.84, 0.42))
	v.add_child(_wc_progress_bar)

	_wc_status_lbl = Label.new()
	_wc_status_lbl.text = "Swinging axe... • Chopped: 0 logs"
	_wc_status_lbl.add_theme_font_size_override("font_size", 12)
	_wc_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.82))
	v.add_child(_wc_status_lbl)

func set_woodcutting_dock(_active: bool, _tree_name: String = "", _axe_name: String = "", _progress: float = 0.0, _logs_left: int = 0, _session_logs: int = 0, _tree_species_id: String = "") -> void:
	# Overhead +XP / +Logs popups communicate gathering cleanly without cluttering the screen with a progress panel!
	if _wc_panel != null:
		_wc_panel.visible = false
	return

func _build_harvesting_overlay() -> void:
	_harv_panel = PanelContainer.new()
	_harv_panel.name = "ContinuousHarvestingDock"
	_harv_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_harv_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_harv_panel.offset_left = -496
	_harv_panel.offset_right = -14
	_harv_panel.offset_top = 252
	_harv_panel.offset_bottom = 252
	_harv_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.18, 0.14, 0.94), Color(0.46, 0.92, 0.58), 14, 2))
	_harv_panel.visible = false
	add_child(_harv_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_harv_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	var hdr_l := VBoxContainer.new()
	hdr_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_l.add_theme_constant_override("separation", 1)
	hdr.add_child(hdr_l)

	_harv_title_lbl = Label.new()
	_harv_title_lbl.text = "WILD BERRY BUSH • HARVESTING LV. 1"
	_harv_title_lbl.clip_text = true
	_harv_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_harv_title_lbl.add_theme_font_size_override("font_size", 14)
	_harv_title_lbl.add_theme_color_override("font_color", Color(0.90, 0.99, 0.92))
	hdr_l.add_child(_harv_title_lbl)

	_harv_sickle_lbl = Label.new()
	_harv_sickle_lbl.text = "Flint Forager's Sickle"
	_harv_sickle_lbl.clip_text = true
	_harv_sickle_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_harv_sickle_lbl.add_theme_font_size_override("font_size", 12)
	_harv_sickle_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.44))
	hdr_l.add_child(_harv_sickle_lbl)

	var stop_b := _make_btn("Stop", Color(0.38, 0.18, 0.18))
	stop_b.custom_minimum_size = Vector2(72, 28)
	stop_b.pressed.connect(func():
		if _local_player != null and is_instance_valid(_local_player):
			if _local_player.has_method("set_harvesting_stance"):
				_local_player.set_harvesting_stance(false)
			if _local_player.has_signal("harvesting_cancelled"):
				_local_player.harvesting_cancelled.emit()
		set_harvesting_dock(false)
	)
	hdr.add_child(stop_b)

	_harv_progress_bar = ProgressBar.new()
	_harv_progress_bar.min_value = 0.0
	_harv_progress_bar.max_value = 1.0
	_harv_progress_bar.value = 0.0
	_harv_progress_bar.show_percentage = false
	_harv_progress_bar.custom_minimum_size = Vector2(0, 14)
	_style_bar(_harv_progress_bar, Color(0.32, 0.88, 0.56))
	v.add_child(_harv_progress_bar)

	_harv_status_lbl = Label.new()
	_harv_status_lbl.text = "Harvesting... • Gathered: 0 items"
	_harv_status_lbl.add_theme_font_size_override("font_size", 12)
	_harv_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.86))
	v.add_child(_harv_status_lbl)

func set_harvesting_dock(_active: bool, _node_name: String = "", _sickle_name: String = "", _progress: float = 0.0, _yields_left: int = 0, _session_items: int = 0, _node_species_id: String = "") -> void:
	# Overhead +XP / +Item popups communicate harvesting cleanly without cluttering the screen!
	if _harv_panel != null:
		_harv_panel.visible = false
	return

func _build_mining_overlay() -> void:
	_mine_panel = PanelContainer.new()
	_mine_panel.name = "ContinuousMiningDock"
	_mine_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mine_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_mine_panel.offset_left = -496
	_mine_panel.offset_right = -14
	_mine_panel.offset_top = 252
	_mine_panel.offset_bottom = 252
	_mine_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.13, 0.18, 0.94), Color(0.84, 0.72, 0.44), 14, 2))
	_mine_panel.visible = false
	add_child(_mine_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_mine_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	var hdr_l := VBoxContainer.new()
	hdr_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_l.add_theme_constant_override("separation", 1)
	hdr.add_child(hdr_l)

	_mine_title_lbl = Label.new()
	_mine_title_lbl.text = "COPPER ORE VEIN • MINING LV. 1"
	_mine_title_lbl.clip_text = true
	_mine_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_mine_title_lbl.add_theme_font_size_override("font_size", 14)
	_mine_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	hdr_l.add_child(_mine_title_lbl)

	_mine_pick_lbl = Label.new()
	_mine_pick_lbl.text = "Flintstone Pickaxe"
	_mine_pick_lbl.clip_text = true
	_mine_pick_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_mine_pick_lbl.add_theme_font_size_override("font_size", 12)
	_mine_pick_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	hdr_l.add_child(_mine_pick_lbl)

	var stop_b := _make_btn("Stop", Color(0.38, 0.18, 0.18))
	stop_b.custom_minimum_size = Vector2(72, 28)
	stop_b.pressed.connect(func():
		if _local_player != null and is_instance_valid(_local_player):
			if _local_player.has_method("set_mining_stance"):
				_local_player.set_mining_stance(false)
			if _local_player.has_signal("mining_cancelled"):
				_local_player.mining_cancelled.emit()
		set_mining_dock(false)
	)
	hdr.add_child(stop_b)

	_mine_progress_bar = ProgressBar.new()
	_mine_progress_bar.min_value = 0.0
	_mine_progress_bar.max_value = 1.0
	_mine_progress_bar.value = 0.0
	_mine_progress_bar.show_percentage = false
	_mine_progress_bar.custom_minimum_size = Vector2(0, 14)
	_style_bar(_mine_progress_bar, Color(0.88, 0.62, 0.28))
	v.add_child(_mine_progress_bar)

	_mine_status_lbl = Label.new()
	_mine_status_lbl.text = "Mining ore... • Session: 0 mined"
	_mine_status_lbl.add_theme_font_size_override("font_size", 12)
	_mine_status_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
	v.add_child(_mine_status_lbl)

func set_mining_dock(_active: bool, _vein_name: String = "", _pick_name: String = "", _progress: float = 0.0, _ores_left: int = 0, _session_ores: int = 0, _ore_species_id: String = "") -> void:
	# Overhead +XP / +Ore popups communicate mining cleanly without cluttering the screen!
	if _mine_panel != null:
		_mine_panel.visible = false
	return

func _build_cooking_overlay() -> void:
	_cook_panel = PanelContainer.new()
	_cook_panel.name = "ContinuousCookingDock"
	# Bottom-center dock (just above the interaction prompt) so it NEVER covers the hero working at a stove or campfire!
	_cook_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cook_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cook_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cook_panel.offset_left = -241
	_cook_panel.offset_right = 241
	_cook_panel.offset_top = -100
	_cook_panel.offset_bottom = -100
	_cook_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.20, 0.11, 0.06, 0.94), Color(1.0, 0.68, 0.28), 14, 2))
	_cook_panel.visible = false
	add_child(_cook_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_cook_panel.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	v.add_child(hdr)
	var hdr_l := VBoxContainer.new()
	hdr_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_l.add_theme_constant_override("separation", 1)
	hdr.add_child(hdr_l)

	_cook_title_lbl = Label.new()
	_cook_title_lbl.text = "COOKING • LV. 1"
	_cook_title_lbl.clip_text = true
	_cook_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cook_title_lbl.add_theme_font_size_override("font_size", 14)
	_cook_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80))
	hdr_l.add_child(_cook_title_lbl)

	_cook_sub_lbl = Label.new()
	_cook_sub_lbl.text = "Sunmeadow Village Campfire"
	_cook_sub_lbl.clip_text = true
	_cook_sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_cook_sub_lbl.add_theme_font_size_override("font_size", 12)
	_cook_sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.40))
	hdr_l.add_child(_cook_sub_lbl)

	var stop_b := _make_btn("Stop", Color(0.42, 0.16, 0.14))
	stop_b.custom_minimum_size = Vector2(72, 28)
	stop_b.pressed.connect(func():
		if _local_player != null and is_instance_valid(_local_player):
			if _local_player.has_method("set_cooking_stance"):
				_local_player.set_cooking_stance(false)
			if _local_player.has_signal("cooking_cancelled"):
				_local_player.cooking_cancelled.emit()
		cooking_dock_stop_requested.emit()
		set_cooking_dock(false)
	)
	hdr.add_child(stop_b)

	_cook_progress_bar = ProgressBar.new()
	_cook_progress_bar.min_value = 0.0
	_cook_progress_bar.max_value = 1.0
	_cook_progress_bar.value = 0.0
	_cook_progress_bar.show_percentage = false
	_cook_progress_bar.custom_minimum_size = Vector2(0, 14)
	_style_bar(_cook_progress_bar, Color(0.96, 0.54, 0.18))
	v.add_child(_cook_progress_bar)

	_cook_status_lbl = Label.new()
	_cook_status_lbl.text = "Simmering... • Remaining: 1"
	_cook_status_lbl.add_theme_font_size_override("font_size", 12)
	_cook_status_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.76))
	v.add_child(_cook_status_lbl)

func set_cooking_dock(active: bool, dish_name: String = "", station_name: String = "", progress: float = 0.0, remaining: int = 0, session_ok: int = 0, session_burnt: int = 0, is_stoking: bool = false) -> void:
	if _cook_panel == null:
		return
	_cook_panel.visible = active
	if not active:
		return
	if station_name == "Sunmeadow Windmill":
		_cook_title_lbl.text = "MILLING WHEAT • SUNMEADOW WINDMILL"
		_cook_sub_lbl.text = "Stone Hopper Grinding (~2.8s per sheaf)"
		_cook_progress_bar.value = clampf(progress, 0.0, 1.0)
		_cook_status_lbl.text = "Remaining: %d  •  Flour Milled: %d" % [maxi(0, remaining), session_ok]
		return
	if station_name == "Vespera's Brass Alembic":
		var alc_lvl := int(GameState.skills.get("alchemy", {}).get("level", 1))
		_cook_title_lbl.text = "BREWING %s • ALCHEMY LV. %d" % [dish_name.to_upper(), alc_lvl]
		_cook_sub_lbl.text = "Apothecary Vespera's Brass Alembic (+10% XP • ~2.0s per brew)"
		_cook_progress_bar.value = clampf(progress, 0.0, 1.0)
		_cook_status_lbl.text = "Remaining: %d  •  Brewed: %d" % [maxi(0, remaining), session_ok]
		return
	if is_stoking:
		var k_lvl := int(GameState.skills.get("kindling", {}).get("level", 1))
		var is_ign := dish_name.begins_with("Igniting") or dish_name.begins_with("Lighting")
		_cook_title_lbl.text = ("%s • KINDLING LV. %d" % [dish_name.to_upper(), k_lvl]) if is_ign else ("STOKING %s • KINDLING LV. %d" % [dish_name.to_upper(), k_lvl])
		_cook_sub_lbl.text = "%s  •  Burn Bonus: +%d%%" % [station_name, int(round((GameState.get_kindling_burn_mult() - 1.0) * 100.0))]
		_cook_progress_bar.value = clampf(progress, 0.0, 1.0)
		_cook_status_lbl.text = "Kindling flames — move to cancel" if is_ign else ("Remaining: %d  •  Stoked: %d" % [maxi(0, remaining), session_ok])
		return
	var c_lvl := int(GameState.skills.get("cooking", {}).get("level", 1))
	_cook_title_lbl.text = "%s • COOKING LV. %d" % [dish_name.to_upper(), c_lvl]
	var dbl_pct := int(round(GameState.get_cooking_double_chance() * 100.0))
	_cook_sub_lbl.text = "%s  •  Double Batch: %.1f%%" % [station_name, snappedf(GameState.get_cooking_double_chance(1, "Maren" in station_name) * 100.0, 0.1)]
	_cook_progress_bar.value = clampf(progress, 0.0, 1.0)
	var burn_str := ("  •  Scorched: %d" % session_burnt) if session_burnt > 0 else ""
	_cook_status_lbl.text = "Remaining: %d  •  Cooked: %d%s" % [maxi(0, remaining), session_ok, burn_str]

var _open_cooking_fire_id: String = ""

func is_cooking_modal_open_for(fire_id: String) -> bool:
	return _window_panel != null and _window_panel.visible and _active_window_kind == "cooking" and _open_cooking_fire_id == fire_id

func open_cooking_modal(station_info: Dictionary, filter_override: String = "", mode_override: String = "") -> void:
	if not filter_override.is_empty():
		_cook_filter_tab = filter_override
	if not mode_override.is_empty():
		_cook_mode_tab = mode_override
	var station_title := str(station_info.get("title", "Campfire Hearth"))
	var station_bonus := float(station_info.get("station_bonus", 0.0))
	var fuel_bonus := float(station_info.get("fuel_bonus", 0.0)) + GameState.get_kindling_cook_bonus()
	var speed_mult := float(station_info.get("speed_mult", 1.0))
	var can_stoke := bool(station_info.get("can_stoke", false))
	if not can_stoke:
		_cook_mode_tab = "cook"
	var fire_id := str(station_info.get("fire_id", ""))
	var current_fuel_id := str(station_info.get("fuel_id", "birch_logs"))
	var is_perm_fire := bool(station_info.get("is_permanent", false))
	var burn_end_s := float(station_info.get("burn_end_s", -1.0))
	var burn_left := float(station_info.get("burn_left_s", -1.0))
	if burn_end_s > 0.0:
		burn_left = maxf(0.0, burn_end_s - (Time.get_ticks_msec() / 1000.0))
	var require_same_wood := (not is_perm_fire) or (burn_left > 0.0)
	var cook_lvl := int(GameState.skills.get("cooking", {}).get("level", 1))
	var kindling_lvl := int(GameState.skills.get("kindling", {}).get("level", 1))
	var dbl_pct := int(round(GameState.get_cooking_double_chance() * 100.0))

	var modal_hdr := ("%s  —  Kindling Lv. %d / 99" % [station_title, kindling_lvl]) if _cook_mode_tab == "stoke" else ("%s  —  Cooking Lv. %d / 99" % [station_title, cook_lvl])
	_open_window(modal_hdr, "cooking", false, false)
	_open_cooking_fire_id = fire_id

	# 1. Warm Hearth Station Summary Banner
	var hdr_card := PanelContainer.new()
	hdr_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.14, 0.08, 0.96), Color(0.98, 0.68, 0.28), 11, 2))
	_window_body.add_child(hdr_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	hdr_card.add_child(hv)

	var total_bonus_pct := int(round((station_bonus + fuel_bonus) * 100.0))
	var burn_tag := ""
	if burn_left > 0.0:
		var bm := int(burn_left) / 60
		var bs := int(burn_left) % 60
		burn_tag = "   •   Flame: %d:%02d left" % [bm, bs]
	var info_l := Label.new()
	if _cook_mode_tab == "stoke":
		info_l.text = "Kindling Lv. %d   •   Flame Duration Bonus: +%d%%   •   Kindling Cook Boost: +%d%%%s" % [kindling_lvl, int(round((GameState.get_kindling_burn_mult() - 1.0) * 100.0)), int(round(GameState.get_kindling_cook_bonus() * 100.0)), burn_tag]
	else:
		info_l.text = "Burn Protection: +%d%%   •   Cook Speed: %.2fx   •   Chef's 2x Batch: %d%%%s" % [total_bonus_pct, speed_mult, dbl_pct, burn_tag]
	info_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	info_l.add_theme_font_size_override("font_size", 13)
	info_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	hv.add_child(info_l)

	var tip_l := Label.new()
	if _cook_mode_tab == "stoke":
		tip_l.text = "Feed matching timber logs onto the flames to train Kindling! Higher Kindling unlocks hotter, longer-burning fires with stronger cooking bonuses."
	else:
		tip_l.text = "★ Trophy fish are always protected — only regular fish are used when cooking. Burn rates drop to 0% as your Cooking level rises!"
	tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	tip_l.add_theme_font_size_override("font_size", 11)
	tip_l.add_theme_color_override("font_color", Color(0.88, 0.80, 0.68))
	hv.add_child(tip_l)

	# 2. Primary Mode Switcher: Cook Food vs Stoke Fire (Kindling)
	if can_stoke:
		var mode_row := HBoxContainer.new()
		mode_row.add_theme_constant_override("separation", 8)
		_window_body.add_child(mode_row)
		var b_cook := _make_btn("Cook Food  (Cooking Lv.%d)" % cook_lvl, Color(0.58, 0.30, 0.10) if _cook_mode_tab == "cook" else Color(0.18, 0.14, 0.10), Color(1.0, 0.82, 0.36) if _cook_mode_tab == "cook" else Color(0.48, 0.40, 0.28))
		b_cook.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_cook.custom_minimum_size = Vector2(0, 34)
		b_cook.add_theme_font_size_override("font_size", 13)
		b_cook.pressed.connect(func(): open_cooking_modal(station_info, "", "cook"))
		mode_row.add_child(b_cook)

		var b_stoke := _make_btn("Stoke Fire  (Kindling Lv.%d)" % kindling_lvl, Color(0.64, 0.26, 0.08) if _cook_mode_tab == "stoke" else Color(0.18, 0.14, 0.10), Color(1.0, 0.72, 0.28) if _cook_mode_tab == "stoke" else Color(0.48, 0.40, 0.28))
		b_stoke.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_stoke.custom_minimum_size = Vector2(0, 34)
		b_stoke.add_theme_font_size_override("font_size", 13)
		b_stoke.pressed.connect(func(): open_cooking_modal(station_info, "", "stoke"))
		mode_row.add_child(b_stoke)

	# 2B. STOKE FIRE (KINDLING) TAB — Hearth Warmth Buffs, Herb Smoke & Batch Timber Stoking!
	if _cook_mode_tab == "stoke" and can_stoke:
		var hearth_card := PanelContainer.new()
		hearth_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.13, 0.08, 0.96), Color(0.98, 0.72, 0.32), 10, 2))
		_window_body.add_child(hearth_card)
		var hbox_wrap := VBoxContainer.new()
		hbox_wrap.add_theme_constant_override("separation", 6)
		hearth_card.add_child(hbox_wrap)

		var hmeta_cur: Dictionary = GameState.HEARTH_WARMTH_DB.get(current_fuel_id, GameState.HEARTH_WARMTH_DB["birch_logs"])
		var h_desc := Label.new()
		h_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
		h_desc.text = "Hearth Warmth (%s): %s" % [str(hmeta_cur["name"]), str(hmeta_cur["desc"])]
		h_desc.add_theme_font_size_override("font_size", 12)
		h_desc.add_theme_color_override("font_color", Color(1.0, 0.90, 0.64))
		hbox_wrap.add_child(h_desc)

		var hbtn_row := HBoxContainer.new()
		hbtn_row.add_theme_constant_override("separation", 8)
		hbox_wrap.add_child(hbtn_row)

		var fuel_cap_h := current_fuel_id
		var b_warm := _make_btn("Warm Up & Rest (+Buff)", Color(0.54, 0.28, 0.10), Color(1.0, 0.80, 0.36))
		b_warm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_warm.custom_minimum_size = Vector2(0, 30)
		b_warm.add_theme_font_size_override("font_size", 12)
		b_warm.pressed.connect(func():
			var wres := GameState.activate_hearth_warmth(fuel_cap_h, true)
			AudioManager.heal()
			show_toast("★ %s active! %s" % [str(wres["name"]), str(wres["desc"])])
			open_cooking_modal(station_info, "", "stoke")
		)
		hbtn_row.add_child(b_warm)

		var b_ward := _make_btn("Ward Smoke (Lv.15)", Color(0.20, 0.40, 0.34) if kindling_lvl >= 15 else Color(0.22, 0.18, 0.16), Color(0.56, 0.94, 0.80))
		b_ward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_ward.custom_minimum_size = Vector2(0, 30)
		b_ward.add_theme_font_size_override("font_size", 12)
		b_ward.disabled = kindling_lvl < 15
		b_ward.tooltip_text = "Toss 1 Silvermint Leaf or Sunberry onto the coals: calms weak common encounters for 5m (+34 Kindling XP)."
		b_ward.pressed.connect(func():
			var sres := GameState.activate_kindling_smoke("ward_smoke")
			if bool(sres.get("ok", false)):
				AudioManager.fire_stoke()
				show_toast("★ Ward Smoke rising! Weak wild encounters calmed for 5m (+%d Kindling XP)." % int(sres["xp"]))
				open_cooking_modal(station_info, "", "stoke")
			else:
				show_toast(str(sres.get("msg", "Cannot infuse Ward Smoke.")))
		)
		hbtn_row.add_child(b_ward)

		var b_inc := _make_btn("Ember Incense (Lv.30)", Color(0.52, 0.22, 0.16) if kindling_lvl >= 30 else Color(0.22, 0.18, 0.16), Color(1.0, 0.62, 0.34))
		b_inc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_inc.custom_minimum_size = Vector2(0, 30)
		b_inc.add_theme_font_size_override("font_size", 12)
		b_inc.disabled = kindling_lvl < 30
		b_inc.tooltip_text = "Toss 1 Golden Lavender or Sunberry onto the coals: gently lures Ember & rarer Wildkin for 5m (+58 Kindling XP)."
		b_inc.pressed.connect(func():
			var sres := GameState.activate_kindling_smoke("ember_incense")
			if bool(sres.get("ok", false)):
				AudioManager.fire_stoke()
				show_toast("★ Ember Incense glowing! Ember & rare Wildkin resonance boosted for 5m (+%d Kindling XP)." % int(sres["xp"]))
				open_cooking_modal(station_info, "", "stoke")
			else:
				show_toast(str(sres.get("msg", "Cannot infuse Ember Incense.")))
		)
		hbtn_row.add_child(b_inc)

		var log_order: Array[String] = ["birch_logs", "oak_logs", "pine_logs", "willow_logs", "ironbark_logs", "yew_logs", "aetherwood_logs"]
		var sgrid := GridContainer.new()
		sgrid.columns = 2
		sgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sgrid.add_theme_constant_override("h_separation", 12)
		sgrid.add_theme_constant_override("v_separation", 10)
		_window_body.add_child(sgrid)

		var burn_mult := GameState.get_kindling_burn_mult()
		for lid in log_order:
			var fmeta: Dictionary = GameState.CAMPFIRE_FUEL_DB.get(lid, {})
			if fmeta.is_empty():
				continue
			var qty := int(GameState.inventory.get(lid, 0))
			var req_l := int(fmeta.get("min_level", 1))
			var unlocked := kindling_lvl >= req_l
			var matches_tier := (not require_same_wood) or (lid == current_fuel_id)
			var can_stoke_log := unlocked and matches_tier and qty > 0
			var log_nm := str(GameState.ITEMS_DB.get(lid, {}).get("name", lid))
			var xp_per := int(fmeta.get("stoke_xp", 16))
			var add_s := int(round(float(fmeta.get("burn_s", 90.0)) * burn_mult))
			var bon_p := int(round(float(fmeta.get("cook_bonus", 0.0)) * 100.0))

			var scard := PanelContainer.new()
			scard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var sbg := Color(0.24, 0.16, 0.10, 0.96) if can_stoke_log else Color(0.15, 0.12, 0.09, 0.90)
			var sbrd := Color(1.0, 0.72, 0.28) if can_stoke_log else (Color(0.54, 0.44, 0.28) if matches_tier else Color(0.34, 0.28, 0.22))
			var ssb := _make_panel_style(sbg, sbrd, 10, 2 if can_stoke_log else 1)
			ssb.content_margin_left = 10; ssb.content_margin_right = 10; ssb.content_margin_top = 8; ssb.content_margin_bottom = 8
			scard.add_theme_stylebox_override("panel", ssb)
			sgrid.add_child(scard)

			var sv := VBoxContainer.new()
			sv.add_theme_constant_override("separation", 6)
			scard.add_child(sv)

			var sr := HBoxContainer.new()
			sr.add_theme_constant_override("separation", 10)
			sv.add_child(sr)

			var sic_box := PanelContainer.new()
			var sic_sb := _make_panel_style(Color(0.12, 0.09, 0.06), sbrd, 8, 1)
			sic_sb.content_margin_left = 4; sic_sb.content_margin_right = 4; sic_sb.content_margin_top = 4; sic_sb.content_margin_bottom = 4
			sic_sb.shadow_size = 0
			sic_box.add_theme_stylebox_override("panel", sic_sb)
			sic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			sr.add_child(sic_box)

			var sic := TextureRect.new()
			sic.custom_minimum_size = Vector2(40, 40)
			sic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			sic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			sic.texture = GameState.get_item_icon(lid)
			if not can_stoke_log:
				sic.modulate = Color(0.62, 0.56, 0.50, 0.75)
			sic_box.add_child(sic)

			var stv := VBoxContainer.new()
			stv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stv.add_theme_constant_override("separation", 2)
			sr.add_child(stv)

			var snr := HBoxContainer.new()
			stv.add_child(snr)
			var snl := Label.new()
			snl.text = "%s  (In Bag: %d)" % [log_nm, qty]
			snl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			snl.add_theme_font_size_override("font_size", 14)
			snl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74) if can_stoke_log else Color(0.68, 0.62, 0.54))
			snr.add_child(snl)

			var slvl := Label.new()
			slvl.text = "Lv.%d" % req_l
			slvl.add_theme_font_size_override("font_size", 12)
			slvl.add_theme_color_override("font_color", Color(0.56, 0.96, 0.62) if unlocked else Color(0.92, 0.44, 0.38))
			snr.add_child(slvl)

			var smeta := Label.new()
			smeta.autowrap_mode = TextServer.AUTOWRAP_WORD
			smeta.text = "+%d Kindling XP / log  •  +%ds flame%s" % [xp_per, add_s, ("  •  +%d%% cook" % bon_p) if bon_p > 0 else ""]
			smeta.add_theme_font_size_override("font_size", 11)
			smeta.add_theme_color_override("font_color", Color(1.0, 0.80, 0.42) if unlocked else Color(0.84, 0.54, 0.46))
			stv.add_child(smeta)

			if not matches_tier:
				var need_nm := str(GameState.ITEMS_DB.get(current_fuel_id, {}).get("name", current_fuel_id))
				var snote := Label.new()
				snote.text = "This fire burns %s — step aside to light a new %s fire." % [need_nm, log_nm.replace(" Logs", "")]
				snote.autowrap_mode = TextServer.AUTOWRAP_WORD
				snote.add_theme_font_size_override("font_size", 10)
				snote.add_theme_color_override("font_color", Color(0.76, 0.66, 0.54))
				stv.add_child(snote)

			var sbrow := HBoxContainer.new()
			sbrow.alignment = BoxContainer.ALIGNMENT_END
			sbrow.add_theme_constant_override("separation", 6)
			sv.add_child(sbrow)

			var lid_cap := lid
			var sb1 := _make_btn("Stoke 1", Color(0.58, 0.26, 0.08) if can_stoke_log else Color(0.24, 0.20, 0.16), Color(1.0, 0.74, 0.30))
			sb1.custom_minimum_size = Vector2(72, 28)
			sb1.add_theme_font_size_override("font_size", 11)
			sb1.disabled = not can_stoke_log
			sb1.pressed.connect(func():
				AudioManager.confirm()
				close_all_modals(true)
				stoke_batch_requested.emit(fire_id, lid_cap, 1)
			)
			sbrow.add_child(sb1)

			var sb5 := _make_btn("Stoke 5", Color(0.48, 0.24, 0.08) if (can_stoke_log and qty >= 2) else Color(0.22, 0.18, 0.15), Color(0.96, 0.70, 0.30))
			sb5.custom_minimum_size = Vector2(72, 28)
			sb5.add_theme_font_size_override("font_size", 11)
			sb5.disabled = not (can_stoke_log and qty >= 2)
			sb5.pressed.connect(func():
				AudioManager.confirm()
				close_all_modals(true)
				stoke_batch_requested.emit(fire_id, lid_cap, 5)
			)
			sbrow.add_child(sb5)

			var sball := _make_btn("Stoke All (%d)" % qty if qty > 0 else "Stoke All", Color(0.22, 0.46, 0.24) if can_stoke_log else Color(0.22, 0.18, 0.15), Color(0.76, 0.96, 0.62))
			sball.custom_minimum_size = Vector2(98, 28)
			sball.add_theme_font_size_override("font_size", 11)
			sball.disabled = not can_stoke_log
			sball.pressed.connect(func():
				AudioManager.confirm()
				close_all_modals(true)
				stoke_batch_requested.emit(fire_id, lid_cap, qty)
			)
			sbrow.add_child(sball)
		return

	# 3. Filter Pills (Cook Food Mode)
	var fbar := HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 6)
	_window_body.add_child(fbar)
	var filters := [
		{"id": "all",   "label": "All (%d)" % GameState.COOKING_RECIPES.size()},
		{"id": "ready", "label": "Ready"},
		{"id": "snack", "label": "Holdable Snacks"},
		{"id": "buff",  "label": "Meal Buffs"},
		{"id": "drink", "label": "Drinks (+Uses)"},
	]
	for fd in filters:
		var fid_s := str(fd["id"])
		var is_sel := (_cook_filter_tab == fid_s)
		var fbtn := _make_btn(str(fd["label"]), Color(0.56, 0.30, 0.10) if is_sel else Color(0.20, 0.16, 0.12), Color(1.0, 0.78, 0.34) if is_sel else Color(0.54, 0.44, 0.28))
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.custom_minimum_size = Vector2(0, 30)
		fbtn.add_theme_font_size_override("font_size", 12)
		fbtn.pressed.connect(func(): open_cooking_modal(station_info, fid_s))
		fbar.add_child(fbtn)

	# 4. 2-Column Recipe Card Grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	_window_body.add_child(grid)

	var shown_any := false
	# List recipes in natural Cooking level order (new Pantry, Dairy & Hunting dishes slot in beside their level peers!)
	var sorted_recipes: Array = GameState.COOKING_RECIPES.duplicate()
	sorted_recipes.sort_custom(func(a, b): return int(a.get("min_level", 1)) < int(b.get("min_level", 1)))
	for rec in sorted_recipes:
		var rid := str(rec["id"])
		var min_l := int(rec.get("min_level", 1))
		var no_burn_l := int(rec.get("no_burn_level", min_l + 18))
		var max_c := GameState.get_max_cookable_count(rid)
		var unlocked := cook_lvl >= min_l
		var imeta: Dictionary = GameState.ITEMS_DB.get(rid, {})
		var has_buff := not str(imeta.get("buff_type", "")).is_empty()
		var uses_fish := false
		for ing_k in rec.get("ingredients", {}).keys():
			if GameState.FISH_SPECIES_DB.has(str(ing_k)):
				uses_fish = true
				break

		var is_drk := bool(imeta.get("is_drink", false))
		var is_hold_i := GameState.is_item_holdable(rid)
		if _cook_filter_tab == "ready" and (not unlocked or max_c <= 0):
			continue
		if _cook_filter_tab == "snack" and not is_hold_i:
			continue
		if _cook_filter_tab == "buff" and (not has_buff or is_drk):
			continue
		if _cook_filter_tab == "drink" and not is_drk:
			continue

		shown_any = true
		var can_cook := unlocked and max_c > 0
		var odds := GameState.get_cooking_success_chance(rid, station_bonus, fuel_bonus)
		var odds_pct := int(round(odds * 100.0))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cbg := Color(0.22, 0.16, 0.11, 0.96) if can_cook else Color(0.15, 0.12, 0.09, 0.90)
		var cbrd := Color(0.96, 0.72, 0.30) if can_cook else (Color(0.56, 0.46, 0.30) if unlocked else Color(0.36, 0.30, 0.24))
		var csb := _make_panel_style(cbg, cbrd, 10, 2 if can_cook else 1)
		csb.content_margin_left = 10; csb.content_margin_right = 10; csb.content_margin_top = 8; csb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", csb)
		grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 10)
		cv.add_child(top_r)

		var ic_box := PanelContainer.new()
		var ic_sb := _make_panel_style(Color(0.12, 0.09, 0.06), cbrd, 8, 1)
		ic_sb.content_margin_left = 4; ic_sb.content_margin_right = 4; ic_sb.content_margin_top = 4; ic_sb.content_margin_bottom = 4
		ic_sb.shadow_size = 0
		ic_box.add_theme_stylebox_override("panel", ic_sb)
		ic_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top_r.add_child(ic_box)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(44, 44)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.get_item_icon(rid)
		if not unlocked:
			ic.modulate = Color(0.60, 0.56, 0.52, 0.75)
		ic_box.add_child(ic)

		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 2)
		top_r.add_child(tv)

		var nr := HBoxContainer.new()
		tv.add_child(nr)
		var nl := Label.new()
		nl.text = str(rec["name"])
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74) if unlocked else Color(0.68, 0.62, 0.54))
		nr.add_child(nl)

		var lvl_l := Label.new()
		lvl_l.text = "Lv.%d" % min_l
		lvl_l.add_theme_font_size_override("font_size", 12)
		lvl_l.add_theme_color_override("font_color", Color(0.56, 0.96, 0.62) if unlocked else Color(0.92, 0.44, 0.38))
		nr.add_child(lvl_l)

		var is_hold_rec := GameState.is_item_holdable(rid)
		var is_full_party_rec := bool(imeta.get("full_party_heal", false))
		var role_tag := "Holdable" if is_hold_rec else ("Party Feast" if is_full_party_rec else ("Buff + Heal" if has_buff else "Turn Heal"))
		var role_col := Color(0.54, 0.90, 1.0) if is_hold_rec else (Color(1.0, 0.84, 0.42) if is_full_party_rec else (Color(0.88, 0.72, 1.0) if has_buff else Color(0.64, 0.96, 0.72)))
		var meta_l := Label.new()
		meta_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		if unlocked:
			var mastery_txt := "100% Zero-Burn ★" if odds_pct >= 100 else ("%d%% (0-Burn Lv.%d)" % [odds_pct, no_burn_l])
			meta_l.text = "+%d XP • %s • [%s]" % [int(rec.get("xp", 25)), mastery_txt, role_tag]
			meta_l.add_theme_color_override("font_color", role_col if odds_pct >= 100 else (Color(1.0, 0.86, 0.44) if odds_pct >= 80 else Color(0.98, 0.70, 0.38)))
		else:
			meta_l.text = "Cook Lv.%d • +%d XP • [%s]" % [min_l, int(rec.get("xp", 25)), role_tag]
			meta_l.add_theme_color_override("font_color", Color(0.84, 0.54, 0.46))
		meta_l.add_theme_font_size_override("font_size", 11)
		tv.add_child(meta_l)

		var eff_l := Label.new()
		eff_l.text = str(imeta.get("desc", ""))
		eff_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		eff_l.add_theme_font_size_override("font_size", 11)
		eff_l.add_theme_color_override("font_color", Color(0.84, 0.80, 0.70))
		tv.add_child(eff_l)

		# Ingredients line
		var ing_parts: Array[String] = []
		var ings: Dictionary = rec.get("ingredients", {})
		for ing_k in ings.keys():
			var need := int(ings[ing_k])
			var have := GameState.get_available_ingredient_count(str(ing_k))
			var inm := str(GameState.ITEMS_DB.get(str(ing_k), {}).get("name", str(ing_k)))
			ing_parts.append("%s %d/%d" % [inm, have, need])
		var ing_l := Label.new()
		ing_l.text = "Needs: " + "  +  ".join(ing_parts)
		ing_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		ing_l.add_theme_font_size_override("font_size", 11)
		ing_l.add_theme_color_override("font_color", Color(0.68, 0.94, 0.66) if max_c > 0 else Color(0.88, 0.56, 0.48))
		cv.add_child(ing_l)

		# Action Buttons: Cook 1 / Cook 5 / Cook All
		var brow := HBoxContainer.new()
		brow.alignment = BoxContainer.ALIGNMENT_END
		brow.add_theme_constant_override("separation", 6)
		cv.add_child(brow)

		var rid_cap := rid
		var b1 := _make_btn("Cook 1", Color(0.56, 0.28, 0.10) if can_cook else Color(0.24, 0.20, 0.16), Color(1.0, 0.76, 0.34))
		b1.custom_minimum_size = Vector2(72, 28)
		b1.add_theme_font_size_override("font_size", 11)
		b1.disabled = not can_cook
		b1.pressed.connect(func():
			AudioManager.confirm()
			close_all_modals(true)
			cook_batch_requested.emit(station_info, rid_cap, 1)
		)
		brow.add_child(b1)

		var b5 := _make_btn("Cook 5", Color(0.46, 0.26, 0.10) if (can_cook and max_c >= 2) else Color(0.22, 0.18, 0.15), Color(0.96, 0.72, 0.32))
		b5.custom_minimum_size = Vector2(72, 28)
		b5.add_theme_font_size_override("font_size", 11)
		b5.disabled = not (can_cook and max_c >= 2)
		b5.pressed.connect(func():
			AudioManager.confirm()
			close_all_modals(true)
			cook_batch_requested.emit(station_info, rid_cap, 5)
		)
		brow.add_child(b5)

		var ball := _make_btn("Cook All (%d)" % max_c if max_c > 0 else "Cook All", Color(0.22, 0.46, 0.24) if can_cook else Color(0.22, 0.18, 0.15), Color(0.76, 0.96, 0.62))
		ball.custom_minimum_size = Vector2(96, 28)
		ball.add_theme_font_size_override("font_size", 11)
		ball.disabled = not can_cook
		ball.pressed.connect(func():
			AudioManager.confirm()
			close_all_modals(true)
			cook_batch_requested.emit(station_info, rid_cap, max_c)
		)
		brow.add_child(ball)

	if not shown_any:
		var empty_l := Label.new()
		empty_l.text = "No recipes match this filter right now — fish in Sunmeadow River or harvest berries, apples, herbs & mushrooms to cook!"
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		empty_l.add_theme_font_size_override("font_size", 14)
		empty_l.add_theme_color_override("font_color", Color(0.86, 0.80, 0.68))
		_window_body.add_child(empty_l)

func refresh_open_idle_modal() -> void:
	# Live-refresh Skills or Bag window in real time while idle-woodcutting (matches RuneScape-style idle fishing!)
	if _window_panel != null and _window_panel.visible:
		if _active_window_kind == "skills":
			open_skills_modal(true)
		elif _active_window_kind == "bag":
			open_pack_modal(_pack_active_tab, true)
		elif _active_window_kind == "quests":
			open_quests_modal(_quest_journal_tab, true)

func _build_fishing_overlay() -> void:
	_fish_panel = PanelContainer.new()
	_fish_panel.name = "ContinuousFishingDock"
	_fish_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_fish_panel.offset_left = -168
	_fish_panel.offset_right = 168
	_fish_panel.offset_top = -78
	_fish_panel.offset_bottom = -20
	var dock_sb := _make_panel_style(Color(0.06, 0.11, 0.18, 0.92), Color(0.46, 0.84, 0.98), 11, 2)
	dock_sb.content_margin_left = 10
	dock_sb.content_margin_right = 10
	dock_sb.content_margin_top = 7
	dock_sb.content_margin_bottom = 7
	_fish_panel.add_theme_stylebox_override("panel", dock_sb)
	_fish_panel.visible = false
	add_child(_fish_panel)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_theme_constant_override("separation", 5)
	_fish_panel.add_child(v)

	# Row 1: Compact status + 1-click bait cycle pill + Stop button
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	v.add_child(top_row)

	_fish_status = Label.new()
	_fish_status.text = "Waiting for bite..."
	_fish_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fish_status.clip_text = true
	_fish_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fish_status.add_theme_font_size_override("font_size", 11)
	_fish_status.add_theme_color_override("font_color", Color(0.96, 0.94, 0.78))
	top_row.add_child(_fish_status)

	_fish_bait_cycle_btn = _make_btn("Bare Hook", Color(0.14, 0.28, 0.42), Color(0.50, 0.84, 0.98))
	_fish_bait_cycle_btn.add_theme_font_size_override("font_size", 10)
	_fish_bait_cycle_btn.custom_minimum_size = Vector2(0, 22)
	_fish_bait_cycle_btn.tooltip_text = "Click to cycle your equipped fishing bait"
	_fish_bait_cycle_btn.pressed.connect(func():
		_cycle_active_fishing_bait()
	)
	top_row.add_child(_fish_bait_cycle_btn)

	var close_x := _make_btn("Stop", Color(0.38, 0.16, 0.16), Color(0.86, 0.46, 0.42))
	close_x.add_theme_font_size_override("font_size", 10)
	close_x.custom_minimum_size = Vector2(44, 22)
	close_x.pressed.connect(func():
		stop_fishing()
	)
	top_row.add_child(close_x)

	# Row 2: Compact Live Cast/Bite Rhythm Meter
	_fish_progress_bar = ProgressBar.new()
	_fish_progress_bar.custom_minimum_size = Vector2(0, 12)
	_fish_progress_bar.min_value = 0.0
	_fish_progress_bar.max_value = 100.0
	_fish_progress_bar.value = 0.0
	_fish_progress_bar.show_percentage = false
	_style_bar(_fish_progress_bar, Color(0.24, 0.72, 0.94))
	v.add_child(_fish_progress_bar)

	# Row 3: Compact Last Catch Strip (only visible once a fish is caught)
	_fish_catch_card = PanelContainer.new()
	var card_sb := _make_panel_style(Color(0.10, 0.19, 0.28, 0.95), Color(0.52, 0.86, 0.96), 8, 1)
	card_sb.content_margin_left = 7
	card_sb.content_margin_right = 7
	card_sb.content_margin_top = 4
	card_sb.content_margin_bottom = 4
	_fish_catch_card.add_theme_stylebox_override("panel", card_sb)
	_fish_catch_card.visible = false
	v.add_child(_fish_catch_card)

	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 8)
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	_fish_catch_card.add_child(ch)

	var icon_bg := PanelContainer.new()
	icon_bg.custom_minimum_size = Vector2(32, 32)
	var ibg_sb := _make_panel_style(Color(0.05, 0.10, 0.16, 0.95), Color(0.42, 0.76, 0.92), 6, 1)
	ibg_sb.content_margin_left = 2; ibg_sb.content_margin_right = 2; ibg_sb.content_margin_top = 2; ibg_sb.content_margin_bottom = 2
	icon_bg.add_theme_stylebox_override("panel", ibg_sb)
	ch.add_child(icon_bg)

	_fish_catch_icon = TextureRect.new()
	_fish_catch_icon.custom_minimum_size = Vector2(26, 26)
	_fish_catch_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fish_catch_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_bg.add_child(_fish_catch_icon)

	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 1)
	ch.add_child(cv)

	_fish_catch_name = Label.new()
	_fish_catch_name.clip_text = true
	_fish_catch_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fish_catch_name.add_theme_font_size_override("font_size", 12)
	_fish_catch_name.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	cv.add_child(_fish_catch_name)

	_fish_catch_meta = Label.new()
	_fish_catch_meta.clip_text = true
	_fish_catch_meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_fish_catch_meta.add_theme_font_size_override("font_size", 10)
	_fish_catch_meta.add_theme_color_override("font_color", Color(0.76, 0.94, 0.84))
	cv.add_child(_fish_catch_meta)

func _cycle_active_fishing_bait() -> void:
	var ordered_baits: Array[String] = [
		"none", "bread_crumb", "river_worm", "cricket_hopper", "honey_grub",
		"minnow_jig", "shimmer_lure", "live_river_frog", "deep_stinkbait", "golden_bullfrog", "solara_spoon", "aether_bait"
	]
	var available: Array[String] = []
	for b_id in ordered_baits:
		if b_id == "none" or int(GameState.inventory.get(b_id, 0)) > 0:
			available.append(b_id)
	if available.is_empty():
		available.append("none")
	var cur_idx := available.find(GameState.active_bait_id)
	var next_idx := (cur_idx + 1) % available.size()
	GameState.active_bait_id = available[next_idx]
	AudioManager.blip()
	_refresh_fishing_bait_buttons()
	_refresh_fishing_header()

func _fit_fishing_dock_height() -> void:
	if _fish_panel == null:
		return
	var h := 56
	if _fish_catch_card != null and _fish_catch_card.visible:
		h = 104
	_fish_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_fish_panel.offset_left = -168
	_fish_panel.offset_right = 168
	_fish_panel.offset_bottom = -20
	_fish_panel.offset_top = -20 - h

func _get_fishing_bite_chance() -> float:
	var lvl: int = int(GameState.skills["fishing"]["level"])
	var bait_id: String = GameState.active_bait_id
	if bait_id != "none" and int(GameState.inventory.get(bait_id, 0)) <= 0:
		bait_id = "none"
	var rod_bonus: float = float(_fish_rod_data.get("bite_bonus", 0.0))
	if bait_id == "none":
		# Bare Hook: real hard to snag a fish without bait (5% base)!
		# Special Legendary Passive on T20 Solara Apex Rod: raises Bare Hook snag odds to 25%!
		if str(_fish_rod_data.get("id", "")) == "solara_apex_rod":
			return 0.25
		return 0.05
	var b_def: Dictionary = GameState.FISHING_BAIT_DEFS.get(bait_id, GameState.FISHING_BAIT_DEFS["none"])
	var bait_bonus: float = float(b_def.get("bite_bonus", 0.0))
	var hab_bonus: float = 0.04 if (_fish_habitat in b_def.get("habitats", [])) else 0.0
	var lvl_bonus: float = float(maxi(0, lvl - 1)) / 98.0 * 0.12
	var food_bonus: float = GameState.get_food_buff_bonus("fishing")
	var chance := 0.50 + lvl_bonus + rod_bonus + bait_bonus + hab_bonus + food_bonus
	return clampf(chance, 0.50, 0.99)

func _get_fishing_cycle_duration() -> float:
	var lvl: int = int(GameState.skills["fishing"]["level"])
	var spd_mult: float = maxf(0.85, float(_fish_rod_data.get("reel_speed", 1.0))) * (1.0 + GameState.get_food_buff_bonus("fishing"))
	var lvl_speed := 1.0 - minf(0.26, float(maxi(0, lvl - 1)) * 0.0026)
	return clampf((randf_range(3.8, 5.4) / spd_mult) * lvl_speed, 1.35, 5.6)

func _refresh_fishing_header() -> void:
	# Compact HUD intentionally keeps header text out of the way; bait pill tooltip holds live stats.
	if _fish_bait_cycle_btn == null:
		return
	var lvl: int = int(GameState.skills["fishing"]["level"])
	var bait_id: String = GameState.active_bait_id
	if bait_id != "none" and int(GameState.inventory.get(bait_id, 0)) <= 0:
		bait_id = "none"
	var bite_pct := int(round(_get_fishing_bite_chance() * 100.0))
	var trophy_pct := GameState.get_trophy_fish_chance(lvl, _fish_rod_data, bait_id) * 100.0
	_fish_bait_cycle_btn.tooltip_text = "%s • Bite %d%% • Trophy %.1f%% — Click to switch bait" % [str(_fish_rod_data.get("name", "Fishing Rod")), bite_pct, trophy_pct]

func _refresh_fishing_bait_buttons() -> void:
	var active_id: String = GameState.active_bait_id
	if active_id != "none" and int(GameState.inventory.get(active_id, 0)) <= 0:
		active_id = "none"
		GameState.active_bait_id = "none"
	if _fish_bait_cycle_btn != null:
		var def: Dictionary = GameState.FISHING_BAIT_DEFS.get(active_id, GameState.FISHING_BAIT_DEFS["none"])
		if active_id == "none":
			_fish_bait_cycle_btn.text = "Bare Hook"
		else:
			var qty: int = int(GameState.inventory.get(active_id, 0))
			var short_name: String = str(def.get("short", def["name"]))
			var is_hab: bool = (_fish_habitat in def.get("habitats", []))
			_fish_bait_cycle_btn.text = "%s%s (%d)" % ["★" if is_hab else "", short_name, qty]
	call_deferred("_fit_fishing_dock_height")

func stop_fishing(toast_msg: String = "") -> void:
	var was_active := _fish_active
	_fish_active = false
	_fish_spot_id = ""
	_fish_pending_wildkin = {}
	if _fish_catch_card != null:
		_fish_catch_card.visible = false
	if _fish_panel != null:
		_fish_panel.visible = false
		_fit_fishing_dock_height()
	if was_active:
		fishing_state_changed.emit(false, "idle", false)
	if not toast_msg.is_empty():
		show_toast(toast_msg)

func _show_fishing_catch_card(tex: Texture2D, title_txt: String, meta_txt: String, border_col: Color, bg_col: Color) -> void:
	if _fish_catch_card == null:
		return
	_fish_catch_icon.texture = tex
	_fish_catch_name.text = title_txt
	_fish_catch_meta.text = meta_txt
	var card_sb := _make_panel_style(bg_col, border_col, 8, 1)
	card_sb.content_margin_left = 7; card_sb.content_margin_right = 7; card_sb.content_margin_top = 4; card_sb.content_margin_bottom = 4
	_fish_catch_card.add_theme_stylebox_override("panel", card_sb)
	_fish_catch_card.visible = true
	call_deferred("_fit_fishing_dock_height")
	_fish_catch_card.pivot_offset = Vector2(158, 20)
	_fish_catch_card.scale = Vector2(0.94, 0.94)
	var tw := create_tween()
	tw.tween_property(_fish_catch_card, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func start_fishing_minigame(spot_id: String = "", spot_label: String = "Sunmeadow River", habitat: String = "river") -> void:
	if not GameState.has_any_fishing_rod():
		show_toast("You need a Fishing Rod first! Speak with Angler Barnaby at the West Riverbank.")
		return
	var equipped_rod := GameState.get_equipped_fishing_rod()
	_fish_rod_data = equipped_rod if not equipped_rod.is_empty() else GameState.get_best_fishing_rod()
	close_all_modals(false)

	_fish_spot_id = spot_id
	_fish_habitat = habitat.to_lower() if not habitat.is_empty() else "river"
	_fish_spot_label = spot_label.replace("Rippling Fishing Spot (", "").replace(")", "") if spot_label.find("(") != -1 else spot_label
	_fish_session_caught = 0
	_fish_pending_wildkin = {}
	_fish_active = true
	_fish_phase = "waiting"
	_fish_cycle_dur = _get_fishing_cycle_duration()
	_fish_wait_timer = _fish_cycle_dur
	_fish_reel_timer = 0.0
	_fish_progress_bar.value = 0.0
	_style_bar(_fish_progress_bar, Color(0.24, 0.72, 0.94))
	if _fish_catch_card != null:
		_fish_catch_card.visible = false

	_refresh_fishing_bait_buttons()
	_refresh_fishing_header()
	_fish_status.text = "Waiting for bite..."
	_fish_panel.visible = true
	call_deferred("_fit_fishing_dock_height")
	if _prompt_panel != null:
		_prompt_panel.visible = false
	# Non-blocking MMO fishing: player can walk away or click elsewhere anytime to stop!
	_set_modal_open(false)
	fishing_state_changed.emit(true, "waiting", false)
	AudioManager.splash()

func _resolve_fishing_catch() -> void:
	var lvl: int = int(GameState.skills["fishing"]["level"])
	var bait_id: String = GameState.active_bait_id
	if bait_id != "none" and int(GameState.inventory.get(bait_id, 0)) <= 0:
		bait_id = "none"
	var bait: Dictionary = GameState.FISHING_BAIT_DEFS.get(bait_id, GameState.FISHING_BAIT_DEFS["none"])

	# Roll Fish vs Water Wildkin strictly from the selected bait's exact odds!
	var catch_real_fish := (randf() < float(bait["fish_chance"]))

	if catch_real_fish:
		var ran_out_bait_name := ""
		if bait_id != "none":
			var saved_bait := (GameState.is_wearing_skill_cape("fishing") and randf() < 0.35)
			if not saved_bait:
				GameState.consume_item(bait_id, 1)
				if int(GameState.inventory.get(bait_id, 0)) <= 0:
					ran_out_bait_name = str(bait.get("name", bait_id))
		GameState.flags["caught_first_fish"] = true
		var catch_res := GameState.roll_caught_fish(_fish_habitat, lvl, _fish_rod_data, bait_id)
		var sp_id: String = str(catch_res["species_id"])
		var wt_lb: float = float(catch_res["weight_lb"])
		var len_in: float = float(catch_res["length_in"])
		var is_trophy: bool = bool(catch_res["is_trophy"])
		var sell_g: int = int(catch_res["sell_gold"])
		var xp_gain: int = int(catch_res.get("xp", 10))
		var fish_add := GameState.add_caught_fish(catch_res)
		var is_new_rec := bool(fish_add.get("is_new_record", false))
		GameState.add_skill_xp("fishing", xp_gain, sp_id)
		GameState.save_game()
		_fish_session_caught += 1
		var wt_str := ("%.2f lb" % wt_lb) if wt_lb < 1.0 else ("%.1f lb" % wt_lb)
		var trophy_tag := "  ★ TROPHY!" if is_trophy else ""
		var rec_tag := "  •  NEW RECORD!" if is_new_rec else ""
		AudioManager.fish_catch(is_trophy)
		if is_trophy:
			show_overhead_note("★ TROPHY CATCH!", Color(1.0, 0.88, 0.30))
		elif not ran_out_bait_name.is_empty():
			show_overhead_note("Out of %s (Bare Hook)" % ran_out_bait_name, Color(1.0, 0.78, 0.46))
		fishing_catch_visual.emit(sp_id, false, is_trophy)
		_refresh_fishing_bait_buttons()
		_refresh_fishing_header()
		# Live-refresh Skills or Bag window in real time while idle-fishing (RuneScape style!)
		if _window_panel != null and _window_panel.visible:
			if _active_window_kind == "skills":
				open_skills_modal(true)
			elif _active_window_kind == "bag":
				open_pack_modal(_pack_active_tab, true)
		var is_snag := (bait_id == "none")
		var catch_title := ("Snagged: %s%s" % [str(catch_res["name"]), trophy_tag]) if is_snag else ("Last: %s%s" % [str(catch_res["name"]), trophy_tag])
		_show_fishing_catch_card(
			GameState.get_item_icon(sp_id),
			catch_title,
			"%s • %.1f\" • %dG • +%d XP%s" % [wt_str, len_in, sell_g, xp_gain, rec_tag],
			Color(1.0, 0.84, 0.28) if is_trophy else Color(0.46, 0.88, 0.72),
			Color(0.22, 0.18, 0.08, 0.96) if is_trophy else Color(0.09, 0.21, 0.28, 0.96)
		)
		_fish_status.text = "Caught! Recasting..."
		_fish_phase = "cooldown"
		_fish_wait_timer = 1.15
		_fish_progress_bar.value = 100.0
		_style_bar(_fish_progress_bar, Color(0.28, 0.86, 0.56))
		fishing_state_changed.emit(true, "waiting", false)
	else:
		# Exact 2D Sunmeadow River water encounters (maps.ts: puddletad Lv.1-2, dewsnail Lv.1-2, nibblefin Lv.2-3 at Fish Lv.2+)
		var water_pool: Array[Dictionary] = [
			{"id": "puddletad", "w": 45, "min_l": 1, "max_l": 2},
			{"id": "dewsnail", "w": 35, "min_l": 1, "max_l": 2},
		]
		if lvl >= 2:
			water_pool.append({"id": "nibblefin", "w": 20, "min_l": 2, "max_l": 3})
		var total_ww := 0
		for wp in water_pool:
			total_ww += int(wp["w"])
		var w_roll := randi() % maxi(1, total_ww)
		var picked_w: Dictionary = water_pool[0]
		var w_acc := 0
		for wp in water_pool:
			w_acc += int(wp["w"])
			if w_roll < w_acc:
				picked_w = wp
				break
		var sp_id: String = str(picked_w["id"])
		var sp_def: Dictionary = GameState.SPECIES_DB[sp_id]
		var sp_name: String = str(sp_def["name"])
		var sp_tex: Texture2D = GameState.load_crisp_tex(str(sp_def["sprite"]))

		# If player hasn't bonded with a starter Wildkin yet, show the Wildkin splash & dive WITHOUT wasting bait!
		if GameState.party.is_empty():
			AudioManager.splash()
			fishing_catch_visual.emit(sp_id, true, false)
			_show_fishing_catch_card(
				sp_tex,
				"Wild %s Surfaced!" % sp_name,
				"Darted back under! Bond with a starter in the NW Guildhall to battle & catch aquatic Wildkin (bait saved).",
				Color(0.98, 0.72, 0.28),
				Color(0.22, 0.15, 0.08, 0.96)
			)
			_fish_status.text = "No starter Wildkin in party yet — bond with one in the NW Guildhall to battle hooked Wildkin!"
			_fish_phase = "cooldown"
			_fish_wait_timer = 1.65
			_fish_progress_bar.value = 100.0
			_style_bar(_fish_progress_bar, Color(0.96, 0.68, 0.26))
			fishing_state_changed.emit(true, "waiting", false)
			return

		var ran_out_wk_bait := ""
		if bait_id != "none":
			GameState.consume_item(bait_id, 1)
			if int(GameState.inventory.get(bait_id, 0)) <= 0:
				ran_out_wk_bait = str(bait.get("name", bait_id))
		GameState.flags["caught_first_fish"] = true
		var xp_gain: int = 28 + mini(24, lvl * 3)
		var bonus_gold := 0
		var pouch_chance := 0.08 + float(maxi(0, lvl - 1)) / 98.0 * 0.18
		if randf() < pouch_chance:
			bonus_gold = 20 + lvl * 4
		GameState.add_skill_xp("fishing", xp_gain)
		GameState.save_game()
		var wk_lvl := randi_range(int(picked_w["min_l"]), int(picked_w["max_l"]))
		var extra_g := ("  •  Carrying %dG sunken pouch!" % bonus_gold) if bonus_gold > 0 else ""
		if not ran_out_wk_bait.is_empty():
			extra_g += " (Used last %s)" % ran_out_wk_bait
		AudioManager.fish_catch(true)
		fishing_catch_visual.emit(sp_id, true, true)
		_refresh_fishing_bait_buttons()
		_refresh_fishing_header()
		# Live-refresh Skills or Bag window in real time while idle-fishing (RuneScape style!)
		if _window_panel != null and _window_panel.visible:
			if _active_window_kind == "skills":
				open_skills_modal(true)
			elif _active_window_kind == "bag":
				open_pack_modal(_pack_active_tab, true)
		_show_fishing_catch_card(
			sp_tex,
			"HOOKED WILD %s (Lv.%d)!" % [sp_name.to_upper(), wk_lvl],
			"Water Wildkin leaping from the river! +%d Fishing XP%s" % [xp_gain, extra_g],
			Color(0.36, 0.88, 1.0),
			Color(0.08, 0.20, 0.34, 0.98)
		)
		_fish_status.text = "A wild %s burst out of the ripples! Entering battle..." % sp_name
		_fish_pending_wildkin = {"species_id": sp_id, "level": wk_lvl, "name": sp_name, "extra_g": extra_g, "bonus_gold": bonus_gold}
		_fish_phase = "wildkin_leap"
		_fish_wait_timer = 0.72
		_fish_progress_bar.value = 100.0
		_style_bar(_fish_progress_bar, Color(0.32, 0.86, 1.0))

# ==============================================================================
# TURN-BASED WILDKIN BATTLE OVERLAY (EXACT 2D BattleView.tsx PORT!)
# ==============================================================================
func _elem_colors(el: String) -> Dictionary:
	match el:
		"Grass", "Verdant":
			return {"bg": Color(0.11, 0.44, 0.24), "border": Color(0.32, 0.86, 0.50), "text": Color(0.84, 1.0, 0.88)}
		"Fire", "Ember":
			return {"bg": Color(0.58, 0.18, 0.10), "border": Color(0.98, 0.52, 0.22), "text": Color(1.0, 0.90, 0.78)}
		"Water", "Tide":
			return {"bg": Color(0.10, 0.34, 0.58), "border": Color(0.30, 0.78, 0.98), "text": Color(0.84, 0.96, 1.0)}
		"Flying", "Gale", "Wind":
			return {"bg": Color(0.12, 0.42, 0.48), "border": Color(0.42, 0.88, 0.88), "text": Color(0.86, 1.0, 0.98)}
		"Bug":
			return {"bg": Color(0.28, 0.38, 0.08), "border": Color(0.74, 0.90, 0.24), "text": Color(0.95, 1.0, 0.76)}
		"Earth", "Stone":
			return {"bg": Color(0.38, 0.28, 0.14), "border": Color(0.84, 0.66, 0.38), "text": Color(0.98, 0.92, 0.80)}
		"Aether":
			return {"bg": Color(0.34, 0.18, 0.56), "border": Color(0.76, 0.54, 0.98), "text": Color(0.94, 0.88, 1.0)}
		"Normal", "Feral":
			return {"bg": Color(0.34, 0.27, 0.20), "border": Color(0.86, 0.76, 0.56), "text": Color(0.98, 0.95, 0.86)}
		_:
			return {"bg": Color(0.28, 0.26, 0.24), "border": Color(0.78, 0.72, 0.62), "text": Color(0.96, 0.94, 0.90)}

func _make_runic_circle_tex(is_enemy: bool) -> ImageTexture:
	var w := 260
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var main_col := Color(0.98, 0.75, 0.18) if is_enemy else Color(0.38, 0.90, 0.98)
	var soft_col := Color(0.96, 0.62, 0.08) if is_enemy else Color(0.22, 0.74, 0.97)
	var cx := float(w) * 0.5
	var cy := float(h) * 0.52
	for y in range(h):
		for x in range(w):
			var dx := (float(x) - cx) / 116.0
			var dy := (float(y) - cy) / 31.0
			var r := sqrt(dx * dx + dy * dy)
			if r > 1.15:
				continue
			var out_c := Color(0.0, 0.0, 0.0, 0.0)
			# Soft outer glow halo
			if r <= 1.12:
				var ga := pow(clampf(1.0 - r / 1.12, 0.0, 1.0), 1.6) * 0.34
				out_c = Color(soft_col.r, soft_col.g, soft_col.b, ga)
			# Dark grounded center disc
			if r < 0.96:
				var da := 0.42 if r < 0.48 else 0.24
				out_c = out_c.blend(Color(0.02, 0.05, 0.12, da))
			# Outer solid runic ellipse
			var ring1 := absf(r - 0.98)
			if ring1 < 0.032:
				var a1 := (1.0 - ring1 / 0.032) * 0.92
				out_c = out_c.blend(Color(main_col.r, main_col.g, main_col.b, a1))
			# Middle dashed runic ellipse
			var ring2 := absf(r - 0.85)
			if ring2 < 0.024:
				var ang := atan2(dy, dx)
				if fposmod(ang * 12.0 / PI + 24.0, 2.0) < 1.15:
					var a2 := (1.0 - ring2 / 0.024) * 0.82
					out_c = out_c.blend(Color(soft_col.r, soft_col.g, soft_col.b, a2))
			# Inner arcane ellipse
			var ring3 := absf(r - 0.62)
			if ring3 < 0.022:
				var a3 := (1.0 - ring3 / 0.022) * 0.68
				out_c = out_c.blend(Color(main_col.r, main_col.g, main_col.b, a3))
			# Diamond rune inscribed inside
			var md := absf(dx) / 0.58 + absf(dy) / 0.58
			var ring4 := absf(md - 1.0)
			if ring4 < 0.035:
				var a4 := (1.0 - ring4 / 0.035) * 0.55
				out_c = out_c.blend(Color(soft_col.r, soft_col.g, soft_col.b, a4))
			img.set_pixel(x, y, out_c)
	return ImageTexture.create_from_image(img)

func _make_target_ring_tex(main_col: Color, glow_col: Color) -> ImageTexture:
	# Radiant glowing elliptical ground ring + 4 cardinal target ticks matching the runic circle!
	var img := Image.create(304, 96, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := 152.0
	var cy := 48.0
	for y in range(96):
		for x in range(304):
			var dx := (float(x) - cx) / 138.0
			var dy := (float(y) - cy) / 36.0
			var r := sqrt(dx * dx + dy * dy)
			if r > 1.16:
				continue
			var out_c := Color(0, 0, 0, 0)
			# Soft wide golden halo around the runic circle edge
			var d_edge := absf(r - 0.94)
			if d_edge < 0.22:
				var h_a := pow(clampf(1.0 - d_edge / 0.22, 0.0, 1.0), 1.8) * 0.56
				out_c = Color(glow_col.r, glow_col.g, glow_col.b, h_a)
			# Bright glowing outer solid ring
			if d_edge < 0.052:
				var r_a := (1.0 - d_edge / 0.052) * 0.98
				out_c = out_c.blend(Color(main_col.r, main_col.g, main_col.b, r_a))
			# Inner luminous accent ring
			var d_in := absf(r - 0.78)
			if d_in < 0.028:
				var in_a := (1.0 - d_in / 0.028) * 0.72
				out_c = out_c.blend(Color(glow_col.r, glow_col.g, glow_col.b, in_a))
			# 4 crisp compass target notches at N/S/E/W
			if r >= 0.84 and r <= 1.10:
				var on_axis := (absf(dx) < 0.045) or (absf(dy) < 0.095)
				if on_axis:
					out_c = out_c.blend(Color(1.0, 0.98, 0.82, 0.95))
			img.set_pixel(x, y, out_c)
	return ImageTexture.create_from_image(img)

func _build_battle_overlay() -> void:
	_battle_panel = Control.new()
	_battle_panel.name = "BattleViewExact2D"
	_battle_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_panel.visible = false
	add_child(_battle_panel)

	var bg_base := ColorRect.new()
	bg_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_base.color = Color(0.03, 0.055, 0.095, 1.0)
	_battle_panel.add_child(bg_base)

	var root_v := VBoxContainer.new()
	root_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_v.add_theme_constant_override("separation", 0)
	_battle_panel.add_child(root_v)

	# 1. FULL-BLEED MEADOW BATTLE ARENA STAGE
	_battle_arena_stage = Control.new()
	_battle_arena_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle_arena_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_arena_stage.clip_contents = true
	root_v.add_child(_battle_arena_stage)

	_battle_arena_bg = TextureRect.new()
	_battle_arena_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_arena_bg.texture = GameState.load_tex("res://assets/sprites/battle-bg-meadow.jpg")
	_battle_arena_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_arena_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_battle_arena_stage.add_child(_battle_arena_bg)

	# Smooth top & bottom gradient scrims (seamless feathering matching BattleView.tsx!)
	var top_grad := GradientTexture2D.new()
	top_grad.width = 4; top_grad.height = 64
	top_grad.fill_from = Vector2(0, 0); top_grad.fill_to = Vector2(0, 1)
	var tg := Gradient.new()
	tg.set_color(0, Color(0.02, 0.04, 0.09, 0.56))
	tg.set_color(1, Color(0.02, 0.04, 0.09, 0.0))
	top_grad.gradient = tg
	var top_scrim := TextureRect.new()
	top_scrim.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_scrim.offset_bottom = 135
	top_scrim.texture = top_grad
	top_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	top_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_arena_stage.add_child(top_scrim)

	var bot_grad := GradientTexture2D.new()
	bot_grad.width = 4; bot_grad.height = 64
	bot_grad.fill_from = Vector2(0, 0); bot_grad.fill_to = Vector2(0, 1)
	var bg_g := Gradient.new()
	bg_g.set_color(0, Color(0.02, 0.04, 0.09, 0.0))
	bg_g.set_color(1, Color(0.02, 0.04, 0.09, 0.64))
	bot_grad.gradient = bg_g
	var bot_scrim := TextureRect.new()
	bot_scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_scrim.offset_top = -150
	bot_scrim.texture = bot_grad
	bot_scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bot_scrim.stretch_mode = TextureRect.STRETCH_SCALE
	bot_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_arena_stage.add_child(bot_scrim)

	# TOP ORNATE SOLARA CREST HUD BAR
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 14
	top_bar.offset_bottom = 186
	top_bar.add_theme_constant_override("separation", 14)
	_battle_arena_stage.add_child(top_bar)

	# Player Solara Crest Stack (Top-Left — 1 plate in 1v1/2v1, or 2 stacked plates in 2v2!)
	var p_crest_stack := VBoxContainer.new()
	p_crest_stack.custom_minimum_size = Vector2(360, 86)
	p_crest_stack.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p_crest_stack.add_theme_constant_override("separation", 6)
	top_bar.add_child(p_crest_stack)

	_battle_p_style_normal = _make_panel_style(Color(0.06, 0.11, 0.19, 0.94), Color(0.78, 0.64, 0.35, 0.85), 12, 2)
	_battle_p_style_normal.content_margin_left = 12; _battle_p_style_normal.content_margin_right = 12; _battle_p_style_normal.content_margin_top = 6; _battle_p_style_normal.content_margin_bottom = 6
	_battle_p_style_acting = _make_panel_style(Color(0.08, 0.18, 0.28, 0.97), Color(0.42, 0.92, 1.0, 1.0), 12, 3)
	_battle_p_style_acting.content_margin_left = 12; _battle_p_style_acting.content_margin_right = 12; _battle_p_style_acting.content_margin_top = 6; _battle_p_style_acting.content_margin_bottom = 6
	_battle_p_style_fainted = _make_panel_style(Color(0.06, 0.08, 0.11, 0.72), Color(0.38, 0.42, 0.46, 0.65), 12, 2)
	_battle_p_style_fainted.content_margin_left = 12; _battle_p_style_fainted.content_margin_right = 12; _battle_p_style_fainted.content_margin_top = 6; _battle_p_style_fainted.content_margin_bottom = 6

	var p_crest := HBoxContainer.new()
	p_crest.custom_minimum_size = Vector2(360, 82)
	p_crest.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p_crest.add_theme_constant_override("separation", 0)
	p_crest_stack.add_child(p_crest)

	var p_med := PanelContainer.new()
	p_med.custom_minimum_size = Vector2(68, 68)
	p_med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_med.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.20, 0.98), Color(0.83, 0.69, 0.39), 34, 2))
	p_crest.add_child(p_med)
	_battle_player_portrait = TextureRect.new()
	_battle_player_portrait.custom_minimum_size = Vector2(54, 54)
	_battle_player_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_player_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_med.add_child(_battle_player_portrait)

	var p_plate := PanelContainer.new()
	p_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_plate.add_theme_stylebox_override("panel", _battle_p_style_normal)
	p_crest.add_child(p_plate)
	_battle_p_plate = p_plate

	var p_pv := VBoxContainer.new()
	p_pv.add_theme_constant_override("separation", 4)
	p_plate.add_child(p_pv)

	var p_hdr := HBoxContainer.new()
	p_hdr.add_theme_constant_override("separation", 6)
	p_pv.add_child(p_hdr)
	_battle_p_active_tag = Label.new()
	_battle_p_active_tag.text = "▶"
	_battle_p_active_tag.add_theme_font_size_override("font_size", 12)
	_battle_p_active_tag.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	_battle_p_active_tag.visible = false
	p_hdr.add_child(_battle_p_active_tag)
	_battle_player_name = Label.new()
	_battle_player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_player_name.add_theme_font_size_override("font_size", 14)
	_battle_player_name.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	p_hdr.add_child(_battle_player_name)
	_battle_player_lvl = Label.new()
	_battle_player_lvl.add_theme_font_size_override("font_size", 12)
	_battle_player_lvl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.52))
	p_hdr.add_child(_battle_player_lvl)
	_battle_player_elem = Label.new()
	_battle_player_elem.add_theme_font_size_override("font_size", 10)
	p_hdr.add_child(_battle_player_elem)

	var p_hp_wrap := Control.new()
	p_hp_wrap.custom_minimum_size = Vector2(0, 16)
	p_pv.add_child(p_hp_wrap)
	_battle_player_hp = ProgressBar.new()
	_battle_player_hp.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_player_hp.show_percentage = false
	_style_bar(_battle_player_hp, Color(0.20, 0.82, 0.48))
	p_hp_wrap.add_child(_battle_player_hp)
	_battle_player_hp_lbl = Label.new()
	_battle_player_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_player_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_battle_player_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_battle_player_hp_lbl.offset_right = -6
	_battle_player_hp_lbl.add_theme_font_size_override("font_size", 10)
	_battle_player_hp_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_battle_player_hp_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_battle_player_hp_lbl.add_theme_constant_override("outline_size", 3)
	p_hp_wrap.add_child(_battle_player_hp_lbl)

	_battle_player_xp = ProgressBar.new()
	_battle_player_xp.custom_minimum_size = Vector2(0, 6)
	_battle_player_xp.show_percentage = false
	_style_bar(_battle_player_xp, Color(0.24, 0.74, 0.98))
	p_pv.add_child(_battle_player_xp)

	_battle_party_orbs = HBoxContainer.new()
	_battle_party_orbs.add_theme_constant_override("separation", 5)
	p_pv.add_child(_battle_party_orbs)

	# Second Player Crest Plate (Top-Left, shown ONLY in 2-VS-2 Double Battles when player has 2+ alive Wildkin!)
	_battle_p2_crest_box = HBoxContainer.new()
	_battle_p2_crest_box.custom_minimum_size = Vector2(360, 76)
	_battle_p2_crest_box.add_theme_constant_override("separation", 0)
	_battle_p2_crest_box.visible = false
	p_crest_stack.add_child(_battle_p2_crest_box)

	var p2_med := PanelContainer.new()
	p2_med.custom_minimum_size = Vector2(68, 68)
	p2_med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p2_med.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.20, 0.98), Color(0.83, 0.69, 0.39), 34, 2))
	_battle_p2_crest_box.add_child(p2_med)
	_battle_p2_portrait = TextureRect.new()
	_battle_p2_portrait.custom_minimum_size = Vector2(54, 54)
	_battle_p2_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_p2_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p2_med.add_child(_battle_p2_portrait)

	_battle_p2_plate = PanelContainer.new()
	_battle_p2_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_p2_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_battle_p2_plate.add_theme_stylebox_override("panel", _battle_p_style_normal)
	_battle_p2_crest_box.add_child(_battle_p2_plate)

	var p2_pv := VBoxContainer.new()
	p2_pv.add_theme_constant_override("separation", 4)
	_battle_p2_plate.add_child(p2_pv)

	var p2_hdr := HBoxContainer.new()
	p2_hdr.add_theme_constant_override("separation", 6)
	p2_pv.add_child(p2_hdr)
	_battle_p2_active_tag = Label.new()
	_battle_p2_active_tag.text = "▶"
	_battle_p2_active_tag.add_theme_font_size_override("font_size", 12)
	_battle_p2_active_tag.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	_battle_p2_active_tag.visible = false
	p2_hdr.add_child(_battle_p2_active_tag)
	_battle_p2_name = Label.new()
	_battle_p2_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_p2_name.add_theme_font_size_override("font_size", 14)
	_battle_p2_name.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	p2_hdr.add_child(_battle_p2_name)
	_battle_p2_lvl = Label.new()
	_battle_p2_lvl.add_theme_font_size_override("font_size", 12)
	_battle_p2_lvl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.52))
	p2_hdr.add_child(_battle_p2_lvl)
	_battle_p2_elem = Label.new()
	_battle_p2_elem.add_theme_font_size_override("font_size", 10)
	p2_hdr.add_child(_battle_p2_elem)

	var p2_hp_wrap := Control.new()
	p2_hp_wrap.custom_minimum_size = Vector2(0, 16)
	p2_pv.add_child(p2_hp_wrap)
	_battle_p2_hp = ProgressBar.new()
	_battle_p2_hp.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_p2_hp.show_percentage = false
	_style_bar(_battle_p2_hp, Color(0.20, 0.82, 0.48))
	p2_hp_wrap.add_child(_battle_p2_hp)
	_battle_p2_hp_lbl = Label.new()
	_battle_p2_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_p2_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_battle_p2_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_battle_p2_hp_lbl.offset_right = -6
	_battle_p2_hp_lbl.add_theme_font_size_override("font_size", 10)
	_battle_p2_hp_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_battle_p2_hp_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_battle_p2_hp_lbl.add_theme_constant_override("outline_size", 3)
	p2_hp_wrap.add_child(_battle_p2_hp_lbl)

	_battle_p2_xp = ProgressBar.new()
	_battle_p2_xp.custom_minimum_size = Vector2(0, 6)
	_battle_p2_xp.show_percentage = false
	_style_bar(_battle_p2_xp, Color(0.24, 0.74, 0.98))
	p2_pv.add_child(_battle_p2_xp)

	# Center Heraldic VS Ribbon Banner (+ optional 2-VS-1 Double Battle indicator!)
	var vs_wrap := CenterContainer.new()
	vs_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vs_wrap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_bar.add_child(vs_wrap)
	var vs_v := VBoxContainer.new()
	vs_v.add_theme_constant_override("separation", 6)
	vs_v.alignment = BoxContainer.ALIGNMENT_CENTER
	vs_wrap.add_child(vs_v)
	var vs_panel := PanelContainer.new()
	var vs_st := _make_panel_style(Color(0.07, 0.12, 0.21, 0.94), Color(0.78, 0.64, 0.35, 0.85), 10, 2)
	vs_st.content_margin_left = 18; vs_st.content_margin_right = 18; vs_st.content_margin_top = 6; vs_st.content_margin_bottom = 6
	vs_panel.add_theme_stylebox_override("panel", vs_st)
	vs_v.add_child(vs_panel)
	_battle_vs_label = Label.new()
	_battle_vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_vs_label.add_theme_font_size_override("font_size", 13)
	_battle_vs_label.add_theme_color_override("font_color", Color(0.96, 0.84, 0.54))
	vs_panel.add_child(_battle_vs_label)

	_battle_double_badge = PanelContainer.new()
	var dbl_st := _make_panel_style(Color(0.42, 0.11, 0.14, 0.95), Color(0.98, 0.80, 0.32, 0.95), 9, 2)
	dbl_st.content_margin_left = 14; dbl_st.content_margin_right = 14; dbl_st.content_margin_top = 4; dbl_st.content_margin_bottom = 4
	_battle_double_badge.add_theme_stylebox_override("panel", dbl_st)
	_battle_double_badge.visible = false
	vs_v.add_child(_battle_double_badge)
	_battle_double_badge_lbl = Label.new()
	_battle_double_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_double_badge_lbl.add_theme_font_size_override("font_size", 11)
	_battle_double_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	_battle_double_badge_lbl.text = "⚔ DOUBLE AMBUSH (2 VS 1) • CLICK AN ENEMY TO TARGET ⚔"
	_battle_double_badge.add_child(_battle_double_badge_lbl)

	# Enemy Solara Crest Stack (Top-Right — holds 1 plate in 1v1, or 2 clickable plates in 2v1!)
	var e_crest_stack := VBoxContainer.new()
	e_crest_stack.custom_minimum_size = Vector2(365, 86)
	e_crest_stack.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	e_crest_stack.add_theme_constant_override("separation", 6)
	top_bar.add_child(e_crest_stack)

	_battle_e_style_normal = _make_panel_style(Color(0.11, 0.09, 0.16, 0.94), Color(0.78, 0.64, 0.35, 0.85), 12, 2)
	_battle_e_style_normal.content_margin_left = 12; _battle_e_style_normal.content_margin_right = 12; _battle_e_style_normal.content_margin_top = 6; _battle_e_style_normal.content_margin_bottom = 6
	_battle_e_style_target = _make_panel_style(Color(0.18, 0.12, 0.22, 0.97), Color(1.0, 0.84, 0.28, 1.0), 12, 3)
	_battle_e_style_target.content_margin_left = 12; _battle_e_style_target.content_margin_right = 12; _battle_e_style_target.content_margin_top = 6; _battle_e_style_target.content_margin_bottom = 6
	_battle_e_style_fainted = _make_panel_style(Color(0.08, 0.08, 0.11, 0.72), Color(0.42, 0.40, 0.44, 0.65), 12, 2)
	_battle_e_style_fainted.content_margin_left = 12; _battle_e_style_fainted.content_margin_right = 12; _battle_e_style_fainted.content_margin_top = 6; _battle_e_style_fainted.content_margin_bottom = 6

	var e_crest := HBoxContainer.new()
	e_crest.custom_minimum_size = Vector2(365, 82)
	e_crest.add_theme_constant_override("separation", 0)
	e_crest.gui_input.connect(func(ev: InputEvent):
		if _battle_is_double and ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_battle_select_target(0)
	)
	e_crest_stack.add_child(e_crest)
	_battle_e_crest_box = e_crest

	var e_plate := PanelContainer.new()
	e_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	e_plate.add_theme_stylebox_override("panel", _battle_e_style_normal)
	e_crest.add_child(e_plate)
	_battle_e_plate = e_plate

	var e_pv := VBoxContainer.new()
	e_pv.add_theme_constant_override("separation", 4)
	e_plate.add_child(e_pv)

	var e_hdr := HBoxContainer.new()
	e_hdr.add_theme_constant_override("separation", 6)
	e_pv.add_child(e_hdr)
	_battle_e_target_tag = Label.new()
	_battle_e_target_tag.text = "▶"
	_battle_e_target_tag.add_theme_font_size_override("font_size", 12)
	_battle_e_target_tag.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	_battle_e_target_tag.visible = false
	e_hdr.add_child(_battle_e_target_tag)
	_battle_enemy_name = Label.new()
	_battle_enemy_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_enemy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_battle_enemy_name.add_theme_font_size_override("font_size", 14)
	_battle_enemy_name.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	e_hdr.add_child(_battle_enemy_name)
	_battle_enemy_lvl = Label.new()
	_battle_enemy_lvl.add_theme_font_size_override("font_size", 12)
	_battle_enemy_lvl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.52))
	e_hdr.add_child(_battle_enemy_lvl)
	_battle_enemy_elem = Label.new()
	_battle_enemy_elem.add_theme_font_size_override("font_size", 10)
	e_hdr.add_child(_battle_enemy_elem)

	var e_hp_wrap := Control.new()
	e_hp_wrap.custom_minimum_size = Vector2(0, 16)
	e_pv.add_child(e_hp_wrap)
	_battle_enemy_hp = ProgressBar.new()
	_battle_enemy_hp.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_enemy_hp.show_percentage = false
	_style_bar(_battle_enemy_hp, Color(0.92, 0.34, 0.36))
	e_hp_wrap.add_child(_battle_enemy_hp)
	_battle_enemy_hp_lbl = Label.new()
	_battle_enemy_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_enemy_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_battle_enemy_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_battle_enemy_hp_lbl.offset_left = 6
	_battle_enemy_hp_lbl.add_theme_font_size_override("font_size", 10)
	_battle_enemy_hp_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_battle_enemy_hp_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_battle_enemy_hp_lbl.add_theme_constant_override("outline_size", 3)
	e_hp_wrap.add_child(_battle_enemy_hp_lbl)

	_battle_enemy_elem_sub = Label.new()
	_battle_enemy_elem_sub.add_theme_font_size_override("font_size", 10)
	_battle_enemy_elem_sub.add_theme_color_override("font_color", Color(0.78, 0.82, 0.90))
	e_pv.add_child(_battle_enemy_elem_sub)

	var e_med := PanelContainer.new()
	e_med.custom_minimum_size = Vector2(68, 68)
	e_med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	e_med.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.20, 0.98), Color(0.83, 0.69, 0.39), 34, 2))
	e_crest.add_child(e_med)
	_battle_enemy_portrait = TextureRect.new()
	_battle_enemy_portrait.custom_minimum_size = Vector2(54, 54)
	_battle_enemy_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_enemy_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	e_med.add_child(_battle_enemy_portrait)

	# Second Enemy Crest Plate (Shown ONLY in 2-VS-1 Simultaneous Double Battles!)
	_battle_e2_crest_box = HBoxContainer.new()
	_battle_e2_crest_box.custom_minimum_size = Vector2(365, 82)
	_battle_e2_crest_box.add_theme_constant_override("separation", 0)
	_battle_e2_crest_box.visible = false
	_battle_e2_crest_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_battle_e2_crest_box.gui_input.connect(func(ev: InputEvent):
		if _battle_is_double and ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_battle_select_target(1)
	)
	e_crest_stack.add_child(_battle_e2_crest_box)

	_battle_e2_plate = PanelContainer.new()
	_battle_e2_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_e2_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_battle_e2_plate.add_theme_stylebox_override("panel", _battle_e_style_normal)
	_battle_e2_crest_box.add_child(_battle_e2_plate)

	var e2_pv := VBoxContainer.new()
	e2_pv.add_theme_constant_override("separation", 4)
	_battle_e2_plate.add_child(e2_pv)

	var e2_hdr := HBoxContainer.new()
	e2_hdr.add_theme_constant_override("separation", 6)
	e2_pv.add_child(e2_hdr)
	_battle_e2_target_tag = Label.new()
	_battle_e2_target_tag.text = "▶"
	_battle_e2_target_tag.add_theme_font_size_override("font_size", 12)
	_battle_e2_target_tag.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	_battle_e2_target_tag.visible = false
	e2_hdr.add_child(_battle_e2_target_tag)
	_battle_e2_name = Label.new()
	_battle_e2_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_e2_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_battle_e2_name.add_theme_font_size_override("font_size", 14)
	_battle_e2_name.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	e2_hdr.add_child(_battle_e2_name)
	_battle_e2_lvl = Label.new()
	_battle_e2_lvl.add_theme_font_size_override("font_size", 12)
	_battle_e2_lvl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.52))
	e2_hdr.add_child(_battle_e2_lvl)
	_battle_e2_elem = Label.new()
	_battle_e2_elem.add_theme_font_size_override("font_size", 10)
	e2_hdr.add_child(_battle_e2_elem)

	var e2_hp_wrap := Control.new()
	e2_hp_wrap.custom_minimum_size = Vector2(0, 16)
	e2_pv.add_child(e2_hp_wrap)
	_battle_e2_hp = ProgressBar.new()
	_battle_e2_hp.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_e2_hp.show_percentage = false
	_style_bar(_battle_e2_hp, Color(0.92, 0.34, 0.36))
	e2_hp_wrap.add_child(_battle_e2_hp)
	_battle_e2_hp_lbl = Label.new()
	_battle_e2_hp_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_e2_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_battle_e2_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_battle_e2_hp_lbl.offset_left = 6
	_battle_e2_hp_lbl.add_theme_font_size_override("font_size", 10)
	_battle_e2_hp_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_battle_e2_hp_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_battle_e2_hp_lbl.add_theme_constant_override("outline_size", 3)
	e2_hp_wrap.add_child(_battle_e2_hp_lbl)

	_battle_e2_elem_sub = Label.new()
	_battle_e2_elem_sub.add_theme_font_size_override("font_size", 10)
	_battle_e2_elem_sub.add_theme_color_override("font_color", Color(0.78, 0.82, 0.90))
	e2_pv.add_child(_battle_e2_elem_sub)

	var e2_med := PanelContainer.new()
	e2_med.custom_minimum_size = Vector2(68, 68)
	e2_med.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	e2_med.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.20, 0.98), Color(0.83, 0.69, 0.39), 34, 2))
	_battle_e2_crest_box.add_child(e2_med)
	_battle_e2_portrait = TextureRect.new()
	_battle_e2_portrait.custom_minimum_size = Vector2(54, 54)
	_battle_e2_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_e2_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	e2_med.add_child(_battle_e2_portrait)

	# SIDE-BY-SIDE JRPG DUEL STAGE (Runic Ground Circles + Wildkin Facing Each Other!)
	var p_rune_tex := _make_runic_circle_tex(false)
	var e_rune_tex := _make_runic_circle_tex(true)
	var e_tgt_ring_tex := _make_target_ring_tex(Color(1.0, 0.88, 0.24), Color(1.0, 0.96, 0.62))
	var p_act_ring_tex := _make_target_ring_tex(Color(0.36, 0.92, 1.0), Color(0.68, 0.98, 1.0))

	# Player Wildkin #2 (Back-Left — shown ONLY in 2-VS-2 Double Battles!)
	_battle_player2_stage = Control.new()
	_battle_player2_stage.anchor_left = 0.14
	_battle_player2_stage.anchor_right = 0.14
	_battle_player2_stage.anchor_top = 1.0
	_battle_player2_stage.anchor_bottom = 1.0
	_battle_player2_stage.offset_left = -115
	_battle_player2_stage.offset_right = 115
	_battle_player2_stage.offset_top = -336
	_battle_player2_stage.offset_bottom = -96
	_battle_player2_stage.visible = false
	_battle_arena_stage.add_child(_battle_player2_stage)

	var p2_rune := TextureRect.new()
	p2_rune.texture = p_rune_tex
	p2_rune.anchor_left = 0.5; p2_rune.anchor_right = 0.5; p2_rune.anchor_top = 1.0; p2_rune.anchor_bottom = 1.0
	p2_rune.offset_left = -142; p2_rune.offset_right = 142; p2_rune.offset_top = -60; p2_rune.offset_bottom = 28
	p2_rune.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p2_rune.stretch_mode = TextureRect.STRETCH_SCALE
	p2_rune.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_player2_stage.add_child(p2_rune)

	_battle_player2_active_ring = TextureRect.new()
	_battle_player2_active_ring.texture = p_act_ring_tex
	_battle_player2_active_ring.anchor_left = 0.5; _battle_player2_active_ring.anchor_right = 0.5
	_battle_player2_active_ring.anchor_top = 1.0; _battle_player2_active_ring.anchor_bottom = 1.0
	_battle_player2_active_ring.offset_left = -148; _battle_player2_active_ring.offset_right = 148
	_battle_player2_active_ring.offset_top = -64; _battle_player2_active_ring.offset_bottom = 32
	_battle_player2_active_ring.pivot_offset = Vector2(148, 48)
	_battle_player2_active_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_player2_active_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_battle_player2_active_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_player2_active_ring.visible = false
	_battle_player2_stage.add_child(_battle_player2_active_ring)

	_battle_player2_sprite = TextureRect.new()
	_battle_player2_sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_player2_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_player2_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_battle_player2_sprite.pivot_offset = Vector2(115, 214)
	_battle_player2_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_player2_stage.add_child(_battle_player2_sprite)

	_battle_player2_vfx = Label.new()
	_battle_player2_vfx.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_battle_player2_vfx.offset_left = -90; _battle_player2_vfx.offset_right = 90; _battle_player2_vfx.offset_top = -18; _battle_player2_vfx.offset_bottom = 20
	_battle_player2_vfx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_player2_vfx.add_theme_font_size_override("font_size", 18)
	_battle_player2_vfx.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
	_battle_player2_vfx.add_theme_constant_override("outline_size", 5)
	_battle_player2_vfx.visible = false
	_battle_player2_stage.add_child(_battle_player2_vfx)

	# Player Wildkin #1 (Left — ALWAYS faces RIGHT toward opponent!)
	_battle_player_stage = Control.new()
	_battle_player_stage.anchor_left = 0.20
	_battle_player_stage.anchor_right = 0.20
	_battle_player_stage.anchor_top = 1.0
	_battle_player_stage.anchor_bottom = 1.0
	_battle_player_stage.offset_left = -120
	_battle_player_stage.offset_right = 120
	_battle_player_stage.offset_top = -310
	_battle_player_stage.offset_bottom = -70
	_battle_arena_stage.add_child(_battle_player_stage)

	var p_rune := TextureRect.new()
	p_rune.texture = p_rune_tex
	p_rune.anchor_left = 0.5; p_rune.anchor_right = 0.5; p_rune.anchor_top = 1.0; p_rune.anchor_bottom = 1.0
	p_rune.offset_left = -152; p_rune.offset_right = 152; p_rune.offset_top = -64; p_rune.offset_bottom = 32
	p_rune.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_rune.stretch_mode = TextureRect.STRETCH_SCALE
	p_rune.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_player_stage.add_child(p_rune)

	_battle_player_active_ring = TextureRect.new()
	_battle_player_active_ring.texture = p_act_ring_tex
	_battle_player_active_ring.anchor_left = 0.5; _battle_player_active_ring.anchor_right = 0.5
	_battle_player_active_ring.anchor_top = 1.0; _battle_player_active_ring.anchor_bottom = 1.0
	_battle_player_active_ring.offset_left = -158; _battle_player_active_ring.offset_right = 158
	_battle_player_active_ring.offset_top = -68; _battle_player_active_ring.offset_bottom = 36
	_battle_player_active_ring.pivot_offset = Vector2(158, 52)
	_battle_player_active_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_player_active_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_battle_player_active_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_player_active_ring.visible = false
	_battle_player_stage.add_child(_battle_player_active_ring)

	_battle_player_sprite = TextureRect.new()
	_battle_player_sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_player_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_player_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_battle_player_sprite.pivot_offset = Vector2(120, 220)
	_battle_player_stage.add_child(_battle_player_sprite)

	_battle_player_vfx = Label.new()
	_battle_player_vfx.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_battle_player_vfx.offset_left = -90; _battle_player_vfx.offset_right = 90; _battle_player_vfx.offset_top = -18; _battle_player_vfx.offset_bottom = 20
	_battle_player_vfx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_player_vfx.add_theme_font_size_override("font_size", 18)
	_battle_player_vfx.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
	_battle_player_vfx.add_theme_constant_override("outline_size", 5)
	_battle_player_vfx.visible = false
	_battle_player_stage.add_child(_battle_player_vfx)

	# Warden Bonding Stage (Steps in on the left holding the luminous Bond Crystal when resonating!)
	_battle_wayfarer_box = Control.new()
	_battle_wayfarer_box.name = "BattleWayfarerBondStage"
	_battle_wayfarer_box.anchor_left = 0.08
	_battle_wayfarer_box.anchor_right = 0.08
	_battle_wayfarer_box.anchor_top = 1.0
	_battle_wayfarer_box.anchor_bottom = 1.0
	_battle_wayfarer_box.offset_left = -75
	_battle_wayfarer_box.offset_right = 125
	_battle_wayfarer_box.offset_top = -325
	_battle_wayfarer_box.offset_bottom = -65
	_battle_wayfarer_box.visible = false
	_battle_arena_stage.add_child(_battle_wayfarer_box)

	_battle_wayfarer_sprite = TextureRect.new()
	_battle_wayfarer_sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_wayfarer_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_wayfarer_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_battle_wayfarer_box.add_child(_battle_wayfarer_sprite)

	_battle_wayfarer_halo = Panel.new()
	_battle_wayfarer_halo.position = Vector2(126, 76)
	_battle_wayfarer_halo.size = Vector2(72, 72)
	_battle_wayfarer_halo.pivot_offset = Vector2(36, 36)
	_battle_wayfarer_halo.add_theme_stylebox_override("panel", _make_panel_style(Color(0.32, 0.88, 1.0, 0.28), Color(0.72, 0.96, 1.0, 0.92), 36, 2))
	_battle_wayfarer_box.add_child(_battle_wayfarer_halo)

	_battle_wayfarer_crystal = TextureRect.new()
	_battle_wayfarer_crystal.position = Vector2(134, 84)
	_battle_wayfarer_crystal.size = Vector2(56, 56)
	_battle_wayfarer_crystal.pivot_offset = Vector2(28, 28)
	_battle_wayfarer_crystal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_wayfarer_crystal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_battle_wayfarer_crystal.texture = GameState.get_item_icon("aether_prism")
	_battle_wayfarer_box.add_child(_battle_wayfarer_crystal)

	# Enemy Wildkin (Right — ALWAYS faces LEFT toward player!)
	_battle_enemy_stage = Control.new()
	_battle_enemy_stage.anchor_left = 0.80
	_battle_enemy_stage.anchor_right = 0.80
	_battle_enemy_stage.anchor_top = 1.0
	_battle_enemy_stage.anchor_bottom = 1.0
	_battle_enemy_stage.offset_left = -120
	_battle_enemy_stage.offset_right = 120
	_battle_enemy_stage.offset_top = -310
	_battle_enemy_stage.offset_bottom = -70
	_battle_enemy_stage.gui_input.connect(func(ev: InputEvent):
		if _battle_is_double and ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_battle_select_target(0)
	)
	_battle_arena_stage.add_child(_battle_enemy_stage)

	var e_rune := TextureRect.new()
	e_rune.texture = e_rune_tex
	e_rune.anchor_left = 0.5; e_rune.anchor_right = 0.5; e_rune.anchor_top = 1.0; e_rune.anchor_bottom = 1.0
	e_rune.offset_left = -152; e_rune.offset_right = 152; e_rune.offset_top = -64; e_rune.offset_bottom = 32
	e_rune.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	e_rune.stretch_mode = TextureRect.STRETCH_SCALE
	e_rune.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_enemy_stage.add_child(e_rune)

	_battle_enemy_target_ring = TextureRect.new()
	_battle_enemy_target_ring.texture = e_tgt_ring_tex
	_battle_enemy_target_ring.anchor_left = 0.5; _battle_enemy_target_ring.anchor_right = 0.5
	_battle_enemy_target_ring.anchor_top = 1.0; _battle_enemy_target_ring.anchor_bottom = 1.0
	_battle_enemy_target_ring.offset_left = -160; _battle_enemy_target_ring.offset_right = 160
	_battle_enemy_target_ring.offset_top = -68; _battle_enemy_target_ring.offset_bottom = 36
	_battle_enemy_target_ring.pivot_offset = Vector2(160, 52)
	_battle_enemy_target_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_enemy_target_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_battle_enemy_target_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_enemy_target_ring.visible = false
	_battle_enemy_stage.add_child(_battle_enemy_target_ring)

	_battle_enemy_sprite = TextureRect.new()
	_battle_enemy_sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_enemy_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_enemy_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_battle_enemy_sprite.pivot_offset = Vector2(120, 220)
	_battle_enemy_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_enemy_stage.add_child(_battle_enemy_sprite)

	_battle_enemy_target_arrow = Label.new()
	_battle_enemy_target_arrow.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_battle_enemy_target_arrow.offset_left = -80; _battle_enemy_target_arrow.offset_right = 80
	_battle_enemy_target_arrow.offset_top = -34; _battle_enemy_target_arrow.offset_bottom = -4
	_battle_enemy_target_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_enemy_target_arrow.text = "▼ TARGET ▼"
	_battle_enemy_target_arrow.add_theme_font_size_override("font_size", 13)
	_battle_enemy_target_arrow.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	_battle_enemy_target_arrow.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 0.96))
	_battle_enemy_target_arrow.add_theme_constant_override("outline_size", 4)
	_battle_enemy_target_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_enemy_target_arrow.visible = false
	_battle_enemy_stage.add_child(_battle_enemy_target_arrow)

	_battle_enemy_prism_box = Control.new()
	_battle_enemy_prism_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_battle_enemy_prism_box.offset_left = -48; _battle_enemy_prism_box.offset_right = 48
	_battle_enemy_prism_box.offset_top = -120; _battle_enemy_prism_box.offset_bottom = -24
	_battle_enemy_prism_box.visible = false
	_battle_enemy_stage.add_child(_battle_enemy_prism_box)

	var prism_ring := Panel.new()
	prism_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	prism_ring.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.74, 0.98, 0.22), Color(0.45, 0.88, 1.0, 0.90), 48, 3))
	_battle_enemy_prism_box.add_child(prism_ring)

	_battle_enemy_prism_icon = TextureRect.new()
	_battle_enemy_prism_icon.set_anchors_preset(Control.PRESET_CENTER)
	_battle_enemy_prism_icon.offset_left = -32; _battle_enemy_prism_icon.offset_right = 32
	_battle_enemy_prism_icon.offset_top = -32; _battle_enemy_prism_icon.offset_bottom = 32
	_battle_enemy_prism_icon.pivot_offset = Vector2(32, 32)
	_battle_enemy_prism_icon.texture = GameState.load_tex("res://assets/sprites/aether-prism.png")
	_battle_enemy_prism_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_enemy_prism_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_battle_enemy_prism_box.add_child(_battle_enemy_prism_icon)

	_battle_enemy_vfx = Label.new()
	_battle_enemy_vfx.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_battle_enemy_vfx.offset_left = -95; _battle_enemy_vfx.offset_right = 95; _battle_enemy_vfx.offset_top = -18; _battle_enemy_vfx.offset_bottom = 20
	_battle_enemy_vfx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_enemy_vfx.add_theme_font_size_override("font_size", 18)
	_battle_enemy_vfx.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
	_battle_enemy_vfx.add_theme_constant_override("outline_size", 5)
	_battle_enemy_vfx.visible = false
	_battle_enemy_stage.add_child(_battle_enemy_vfx)

	# Second Enemy Wildkin Stage (Back-Right in 2v2/2v1 Double Battles!)
	_battle_enemy2_stage = Control.new()
	_battle_enemy2_stage.anchor_left = 0.85
	_battle_enemy2_stage.anchor_right = 0.85
	_battle_enemy2_stage.anchor_top = 1.0
	_battle_enemy2_stage.anchor_bottom = 1.0
	_battle_enemy2_stage.offset_left = -115
	_battle_enemy2_stage.offset_right = 115
	_battle_enemy2_stage.offset_top = -336
	_battle_enemy2_stage.offset_bottom = -96
	_battle_enemy2_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_battle_enemy2_stage.visible = false
	_battle_enemy2_stage.gui_input.connect(func(ev: InputEvent):
		if _battle_is_double and ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_battle_select_target(1)
	)
	_battle_arena_stage.add_child(_battle_enemy2_stage)

	var e2_rune := TextureRect.new()
	e2_rune.texture = e_rune_tex
	e2_rune.anchor_left = 0.5; e2_rune.anchor_right = 0.5; e2_rune.anchor_top = 1.0; e2_rune.anchor_bottom = 1.0
	e2_rune.offset_left = -142; e2_rune.offset_right = 142; e2_rune.offset_top = -60; e2_rune.offset_bottom = 28
	e2_rune.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	e2_rune.stretch_mode = TextureRect.STRETCH_SCALE
	e2_rune.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_enemy2_stage.add_child(e2_rune)

	_battle_enemy2_target_ring = TextureRect.new()
	_battle_enemy2_target_ring.texture = e_tgt_ring_tex
	_battle_enemy2_target_ring.anchor_left = 0.5; _battle_enemy2_target_ring.anchor_right = 0.5
	_battle_enemy2_target_ring.anchor_top = 1.0; _battle_enemy2_target_ring.anchor_bottom = 1.0
	_battle_enemy2_target_ring.offset_left = -152; _battle_enemy2_target_ring.offset_right = 152
	_battle_enemy2_target_ring.offset_top = -66; _battle_enemy2_target_ring.offset_bottom = 34
	_battle_enemy2_target_ring.pivot_offset = Vector2(152, 50)
	_battle_enemy2_target_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_enemy2_target_ring.stretch_mode = TextureRect.STRETCH_SCALE
	_battle_enemy2_target_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_enemy2_target_ring.visible = false
	_battle_enemy2_stage.add_child(_battle_enemy2_target_ring)

	_battle_enemy2_sprite = TextureRect.new()
	_battle_enemy2_sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	_battle_enemy2_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_battle_enemy2_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_battle_enemy2_sprite.pivot_offset = Vector2(115, 214)
	_battle_enemy2_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_enemy2_stage.add_child(_battle_enemy2_sprite)

	_battle_enemy2_target_arrow = Label.new()
	_battle_enemy2_target_arrow.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_battle_enemy2_target_arrow.offset_left = -80; _battle_enemy2_target_arrow.offset_right = 80
	_battle_enemy2_target_arrow.offset_top = -34; _battle_enemy2_target_arrow.offset_bottom = -4
	_battle_enemy2_target_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_enemy2_target_arrow.text = "▼ TARGET ▼"
	_battle_enemy2_target_arrow.add_theme_font_size_override("font_size", 13)
	_battle_enemy2_target_arrow.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	_battle_enemy2_target_arrow.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 0.96))
	_battle_enemy2_target_arrow.add_theme_constant_override("outline_size", 4)
	_battle_enemy2_target_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_battle_enemy2_target_arrow.visible = false
	_battle_enemy2_stage.add_child(_battle_enemy2_target_arrow)

	_battle_enemy2_vfx = Label.new()
	_battle_enemy2_vfx.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_battle_enemy2_vfx.offset_left = -95; _battle_enemy2_vfx.offset_right = 95; _battle_enemy2_vfx.offset_top = -18; _battle_enemy2_vfx.offset_bottom = 20
	_battle_enemy2_vfx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_battle_enemy2_vfx.add_theme_font_size_override("font_size", 18)
	_battle_enemy2_vfx.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.95))
	_battle_enemy2_vfx.add_theme_constant_override("outline_size", 5)
	_battle_enemy2_vfx.visible = false
	_battle_enemy2_stage.add_child(_battle_enemy2_vfx)

	# 60 FPS Full-Arena Attack Animation Overlay (ALL 16 Move VFX + Parabolic Prism Throw!)
	_battle_vfx_overlay = BattleVfxScript.new()
	_battle_vfx_overlay.name = "BattleVfxOverlay"
	_battle_arena_stage.add_child(_battle_vfx_overlay)

	# TRANSLUCENT BEVELED NARRATIVE STRIP (Docked right above Bottom Command Dock!)
	var nar_panel := PanelContainer.new()
	nar_panel.z_index = 6
	nar_panel.anchor_left = 0.5; nar_panel.anchor_right = 0.5; nar_panel.anchor_top = 1.0; nar_panel.anchor_bottom = 1.0
	nar_panel.offset_left = -420; nar_panel.offset_right = 420; nar_panel.offset_top = -48; nar_panel.offset_bottom = -10
	var nar_st := _make_panel_style(Color(0.04, 0.075, 0.135, 0.92), Color(0.78, 0.64, 0.35, 0.78), 10, 2)
	nar_st.content_margin_left = 16; nar_st.content_margin_right = 16; nar_st.content_margin_top = 6; nar_st.content_margin_bottom = 6
	nar_panel.add_theme_stylebox_override("panel", nar_st)
	_battle_arena_stage.add_child(nar_panel)

	var nar_h := HBoxContainer.new()
	nar_h.add_theme_constant_override("separation", 12)
	nar_panel.add_child(nar_h)
	_battle_log = Label.new()
	_battle_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_log.add_theme_font_size_override("font_size", 14)
	_battle_log.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	nar_h.add_child(_battle_log)
	_battle_status_tag = Label.new()
	_battle_status_tag.add_theme_font_size_override("font_size", 12)
	_battle_status_tag.add_theme_color_override("font_color", Color(0.56, 0.84, 0.98))
	nar_h.add_child(_battle_status_tag)

	# 2. BOTTOM MODERN FANTASY JRPG COMMAND DOCK (EXACT 3-COLUMN LAYOUT FROM BattleView.tsx!)
	var dock := PanelContainer.new()
	dock.custom_minimum_size = Vector2(0, 134)
	var dock_st := StyleBoxFlat.new()
	dock_st.bg_color = Color(0.045, 0.075, 0.135, 0.99)
	dock_st.border_color = Color(0.78, 0.64, 0.35, 0.88)
	dock_st.border_width_top = 2
	dock_st.content_margin_left = 18; dock_st.content_margin_right = 18; dock_st.content_margin_top = 10; dock_st.content_margin_bottom = 10
	dock.add_theme_stylebox_override("panel", dock_st)
	root_v.add_child(dock)

	var dock_h := HBoxContainer.new()
	dock_h.add_theme_constant_override("separation", 12)
	dock.add_child(dock_h)

	# MAIN COLUMN: Clickable Elemental Skill Cards (or Satchel / Bond Team drawer)
	var card_st := _make_panel_style(Color(0.05, 0.09, 0.16, 0.96), Color(0.78, 0.64, 0.35, 0.58), 12, 1)
	card_st.content_margin_left = 10; card_st.content_margin_right = 10; card_st.content_margin_top = 8; card_st.content_margin_bottom = 8
	var center_card := PanelContainer.new()
	center_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_card.add_theme_stylebox_override("panel", card_st)
	dock_h.add_child(center_card)

	_battle_center_box = VBoxContainer.new()
	_battle_center_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_center_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_card.add_child(_battle_center_box)

	_battle_moves_box = HBoxContainer.new()
	_battle_moves_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_moves_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle_moves_box.add_theme_constant_override("separation", 10)
	_battle_center_box.add_child(_battle_moves_box)

	# RIGHT COLUMN: 2x2 Ornate Dark-Gold Utility Grid
	var right_grid := GridContainer.new()
	right_grid.columns = 2
	right_grid.custom_minimum_size = Vector2(280, 0)
	right_grid.add_theme_constant_override("h_separation", 8)
	right_grid.add_theme_constant_override("v_separation", 8)
	dock_h.add_child(right_grid)

	_battle_prism_btn = _make_btn("◆ Bond Crystal (5)", Color(0.09, 0.21, 0.34))
	_battle_prism_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_prism_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle_prism_btn.pressed.connect(_battle_throw_prism)
	right_grid.add_child(_battle_prism_btn)

	_battle_satchel_btn = _make_btn("Satchel", Color(0.10, 0.14, 0.22))
	_battle_satchel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_satchel_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle_satchel_btn.pressed.connect(func():
		if _battle_busy: return
		_battle_menu_tab = "skills" if _battle_menu_tab == "bag" else "bag"
		_refresh_battle_ui()
	)
	right_grid.add_child(_battle_satchel_btn)

	_battle_team_btn = _make_btn("Bond Team", Color(0.10, 0.14, 0.22))
	_battle_team_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_team_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle_team_btn.pressed.connect(func():
		if _battle_busy: return
		_battle_menu_tab = "skills" if _battle_menu_tab == "party" else "party"
		_refresh_battle_ui()
	)
	right_grid.add_child(_battle_team_btn)

	_battle_run_btn = _make_btn("Retreat", Color(0.12, 0.14, 0.20))
	_battle_run_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_run_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_battle_run_btn.pressed.connect(_battle_retreat)
	right_grid.add_child(_battle_run_btn)

	# Level-Up & Move-Learn Celebration Popup inside Battle View
	_battle_lvl_popup = PanelContainer.new()
	_battle_lvl_popup.set_anchors_preset(Control.PRESET_CENTER)
	_battle_lvl_popup.offset_left = -265; _battle_lvl_popup.offset_right = 265
	_battle_lvl_popup.offset_top = -195; _battle_lvl_popup.offset_bottom = 195
	var lvl_st := _make_panel_style(Color(0.08, 0.12, 0.22, 0.98), Color(0.98, 0.78, 0.24), 16, 3)
	lvl_st.content_margin_left = 20; lvl_st.content_margin_right = 20
	lvl_st.content_margin_top = 16; lvl_st.content_margin_bottom = 16
	_battle_lvl_popup.add_theme_stylebox_override("panel", lvl_st)
	_battle_lvl_popup.visible = false
	_battle_panel.add_child(_battle_lvl_popup)
	_battle_lvl_body = VBoxContainer.new()
	_battle_lvl_body.alignment = BoxContainer.ALIGNMENT_CENTER
	_battle_lvl_body.add_theme_constant_override("separation", 10)
	_battle_lvl_popup.add_child(_battle_lvl_body)

func open_alchemy_modal(at_cabin_table: bool = false, filter_override: String = "") -> void:
	if not filter_override.is_empty():
		_alchemy_filter_tab = filter_override
	var alc_lvl := int(GameState.skills.get("alchemy", {}).get("level", 1))
	var title_s := "Apothecary Vespera's Brass Alembic  —  Alchemy Lv. %d / 99" % alc_lvl if at_cabin_table else "Field Alembic Kit  —  Alchemy Lv. %d / 99" % alc_lvl
	_open_window(title_s, "alchemy", false, false)

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.11, 0.24, 0.96), Color(0.76, 0.50, 1.0), 11, 2))
	_window_body.add_child(hdr)
	var hl := Label.new()
	hl.text = ("Apothecary Table Bonus: +10% Alchemy XP & +1.5% Double-Brew Chance! Potions work separately from Food & Drinks — cure ailments, boost battle stats, or revive fainted Wildkin." if at_cabin_table else "Portable Field Alembic: Brew Remedies, Battle Stat Tonics, Utility Mists & Revivals anywhere! Visit Apothecary Vespera's Cabin on East Route for +10% XP & +1.5% Double-Brew.")
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD
	hl.add_theme_font_size_override("font_size", 12)
	hl.add_theme_color_override("font_color", Color(0.94, 0.88, 1.0))
	hdr.add_child(hl)

	var fbar := HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 6)
	_window_body.add_child(fbar)
	for fd in [
		{"id": "all", "label": "All (%d)" % GameState.ALCHEMY_RECIPES.size()},
		{"id": "ready", "label": "Ready"},
		{"id": "remedy", "label": "Remedies & Revives"},
		{"id": "combat", "label": "Combat Tonics"},
		{"id": "utility", "label": "Utility Brews"},
	]:
		var fid_s := str(fd["id"])
		var is_sel := (_alchemy_filter_tab == fid_s)
		var fbtn := _make_btn(str(fd["label"]), Color(0.42, 0.22, 0.62) if is_sel else Color(0.18, 0.14, 0.22), Color(0.86, 0.64, 1.0) if is_sel else Color(0.50, 0.40, 0.60))
		fbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fbtn.custom_minimum_size = Vector2(0, 30)
		fbtn.add_theme_font_size_override("font_size", 12)
		fbtn.pressed.connect(func(): open_alchemy_modal(at_cabin_table, fid_s))
		fbar.add_child(fbtn)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	_window_body.add_child(grid)

	var is_trial := (int(GameState.flags.get("vespera_alchemy_stage", 0)) == 1)
	for rec: Dictionary in GameState.ALCHEMY_RECIPES:
		var rid := str(rec["id"])
		var rcat := str(rec.get("category", "remedy"))
		var min_l := int(rec.get("min_level", 1))
		var unlocked := (alc_lvl >= min_l and GameState.is_skill_unlocked("alchemy")) or (is_trial and rid == "alchemy_antidote_vial")
		var ings: Dictionary = rec.get("ingredients", {})
		var max_b := 999
		var ing_parts: Array[String] = []
		for ik in ings.keys():
			var need := int(ings[ik])
			var have := int(GameState.inventory.get(ik, 0))
			max_b = mini(max_b, int(have / maxi(1, need)))
			var inm := str(GameState.ITEMS_DB.get(ik, {}).get("name", ik))
			ing_parts.append("%s (%d/%d)" % [inm, have, need])
		if max_b == 999: max_b = 0
		if _alchemy_filter_tab == "ready" and (not unlocked or max_b <= 0): continue
		if _alchemy_filter_tab == "remedy" and not (rcat in ["remedy", "revive"]): continue
		if _alchemy_filter_tab == "combat" and rcat != "combat": continue
		if _alchemy_filter_tab == "utility" and rcat != "utility": continue

		var can_brew := unlocked and max_b > 0
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := _make_panel_style(Color(0.20, 0.14, 0.26, 0.96) if can_brew else Color(0.14, 0.11, 0.17, 0.90), Color(0.78, 0.54, 1.0) if can_brew else Color(0.38, 0.30, 0.46), 10, 2 if can_brew else 1)
		csb.content_margin_left = 10; csb.content_margin_right = 10; csb.content_margin_top = 8; csb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", csb)
		grid.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		cv.add_child(top)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(36, 36)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.get_item_icon(rid)
		top.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(tv)
		var nl := Label.new()
		nl.text = "%s  (Lv.%d • +%d XP)" % [str(rec["name"]), min_l, int(rec["xp"])]
		nl.add_theme_font_size_override("font_size", 13)
		nl.add_theme_color_override("font_color", Color(0.96, 0.90, 1.0) if unlocked else Color(0.68, 0.62, 0.74))
		tv.add_child(nl)
		var sl := Label.new()
		sl.text = str(rec.get("summary", ""))
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD
		sl.add_theme_font_size_override("font_size", 11)
		sl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.96))
		tv.add_child(sl)
		var il := Label.new()
		il.text = "Needs: " + " • ".join(ing_parts)
		il.autowrap_mode = TextServer.AUTOWRAP_WORD
		il.add_theme_font_size_override("font_size", 11)
		il.add_theme_color_override("font_color", Color(0.70, 0.96, 0.72) if can_brew else Color(0.92, 0.66, 0.56))
		cv.add_child(il)
		var brow := HBoxContainer.new()
		brow.alignment = BoxContainer.ALIGNMENT_END
		brow.add_theme_constant_override("separation", 6)
		cv.add_child(brow)
		var rid_cap := rid
		var b1 := _make_btn("Brew 1", Color(0.46, 0.24, 0.68) if can_brew else Color(0.22, 0.18, 0.26), Color(0.90, 0.72, 1.0))
		b1.custom_minimum_size = Vector2(78, 28)
		b1.disabled = not can_brew
		b1.pressed.connect(func():
			if at_cabin_table and alchemy_brew_requested.get_connections().size() > 0:
				close_all_modals()
				alchemy_brew_requested.emit(rid_cap, 1, true)
				return
			var bres := GameState.execute_alchemy_brew(rid_cap, at_cabin_table)
			if bool(bres.get("ok", false)):
				AudioManager.heal()
				var qn := int(bres.get("qty", 1))
				show_toast("Brewed %dx %s!%s" % [qn, str(bres["name"]), (" (+%d Alchemy XP)" % int(bres["xp"])) if int(bres.get("xp", 0)) > 0 else " — Bring it to Apothecary Vespera!"])
				open_alchemy_modal(at_cabin_table)
			else:
				AudioManager.blip()
				show_toast(str(bres.get("msg", "Cannot brew.")))
		)
		brow.add_child(b1)
		if max_b >= 2 and not is_trial:
			var b5_cnt := mini(5, max_b)
			var b5 := _make_btn("Brew ×%d" % b5_cnt, Color(0.32, 0.44, 0.26), Color(0.78, 0.98, 0.70))
			b5.custom_minimum_size = Vector2(82, 28)
			b5.pressed.connect(func():
				if at_cabin_table and alchemy_brew_requested.get_connections().size() > 0:
					close_all_modals()
					alchemy_brew_requested.emit(rid_cap, b5_cnt, true)
					return
				var tot_q := 0; var tot_xp := 0; var nm_s := ""
				for _k in range(b5_cnt):
					var bres := GameState.execute_alchemy_brew(rid_cap, at_cabin_table)
					if not bool(bres.get("ok", false)): break
					tot_q += int(bres.get("qty", 1)); tot_xp += int(bres.get("xp", 0)); nm_s = str(bres["name"])
				if tot_q > 0:
					AudioManager.heal()
					show_toast("Brewed %dx %s (+%d Alchemy XP)!" % [tot_q, nm_s, tot_xp])
					open_alchemy_modal(at_cabin_table)
			)
			brow.add_child(b5)

func start_wild_battle(species_id: String, level: int = 2, bonus_gold: int = 0, encounter_source: String = "grass") -> void:
	_battle_trainer_team.clear()
	_battle_trainer_team_idx = 0
	_battle_mid_trainer_resume = false
	_battle_is_double = false
	_battle_enemies.clear()
	_start_battle_core(species_id, level, false, "", bonus_gold, Callable(), encounter_source)

func start_trainer_battle(trainer_name: String, species_id: String, level: int = 4, reward_gold: int = 150, on_complete: Callable = Callable()) -> void:
	_battle_trainer_team = [{"species_id": species_id, "level": level}]
	_battle_trainer_team_idx = 0
	_battle_mid_trainer_resume = false
	_battle_is_double = false
	_battle_enemies.clear()
	_start_battle_core(species_id, level, true, trainer_name, reward_gold, on_complete, "trainer")

func start_trainer_team_battle(trainer_name: String, team: Array, reward_gold: int = 60, on_complete: Callable = Callable()) -> void:
	if team.is_empty():
		return
	_battle_trainer_team = team.duplicate(true)
	_battle_trainer_team_idx = 0
	_battle_mid_trainer_resume = false
	_battle_is_double = false
	_battle_enemies.clear()
	var first_m: Dictionary = _battle_trainer_team[0]
	var sp_id := str(first_m.get("species_id", first_m.get("species", "pipmouse")))
	_start_battle_core(sp_id, int(first_m.get("level", 2)), true, trainer_name, reward_gold, on_complete, "trainer")

func start_double_trainer_battle(trainer_name: String, team: Array, reward_gold: int = 180, on_complete: Callable = Callable()) -> void:
	if team.size() < 2:
		start_trainer_team_battle(trainer_name, team, reward_gold, on_complete)
		return
	_battle_trainer_team = team.duplicate(true)
	_battle_trainer_team_idx = 0
	_battle_mid_trainer_resume = false
	_battle_is_double = true
	_battle_enemies.clear()
	for i in range(2):
		var spec: Dictionary = _battle_trainer_team[i]
		var sp_id := str(spec.get("species_id", spec.get("species", "bramblet")))
		var lvl := int(spec.get("level", 5))
		var wk := GameState.create_wildkin(sp_id, lvl, 0)
		GameState.normalize_wildkin(wk)
		_battle_enemies.append({
			"wk": wk,
			"stages": {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0},
			"status_turns": 0,
			"thorns_turns": 0,
			"owner_name": str(spec.get("owner_name", trainer_name)),
			"fainted": false,
			"xp_awarded": false,
		})
	_battle_target_idx = 0
	_battle_active_e_slot = 0
	var first_wk: Dictionary = _battle_enemies[0]["wk"]
	_start_battle_core(str(first_wk["species_id"]), int(first_wk["level"]), true, trainer_name, reward_gold, on_complete, "trainer")

func _start_battle_core(species_id: String, level: int, is_trainer: bool, trainer_name: String, reward_gold: int, on_complete: Callable, encounter_source: String = "grass") -> void:
	if GameState.party.is_empty():
		show_toast("Bond with a starter Wildkin in the NW Guildhall first!")
		return
	var first_alive := -1
	for i in range(GameState.party.size()):
		if int(GameState.party[i]["hp"]) > 0:
			first_alive = i
			break
	if first_alive < 0:
		GameState.heal_party_full()
		first_alive = 0
	_dlg_on_close = Callable()
	close_all_modals(false)
	_battle_is_trainer = is_trainer
	_battle_trainer_name = trainer_name
	_battle_reward_gold = reward_gold if is_trainer else 0
	_battle_bonus_gold = 0 if is_trainer else maxi(0, reward_gold)
	_battle_encounter_source = encounter_source
	if _battle_arena_bg != null:
		var is_cave_arena := (encounter_source == "cave" or GameState.current_zone_id == "sunstone_mine_cave")
		var bg_path := "res://assets/sprites/battle-bg-cave.jpg" if is_cave_arena else "res://assets/sprites/battle-bg-meadow.jpg"
		_battle_arena_bg.texture = GameState.load_tex(bg_path)
	_battle_on_complete = on_complete
	_battle_active_party_idx = first_alive
	GameState.normalize_wildkin(GameState.party[_battle_active_party_idx])
	_battle_p_slots.clear()
	_battle_p_slots.append(first_alive)
	if _battle_is_double:
		for pi in range(GameState.party.size()):
			if pi != first_alive and int(GameState.party[pi]["hp"]) > 0:
				GameState.normalize_wildkin(GameState.party[pi])
				_battle_p_slots.append(pi)
				break
	_battle_p_acting_slot = 0
	_battle_p_queued_actions.clear()
	_battle_p2_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
	_battle_p2_status_turns = 0
	_battle_p2_thorns_turns = 0
	var wild_is_elite := (not is_trainer) and GameState.roll_is_elite(species_id)
	if _battle_is_double and _battle_enemies.size() >= 2:
		_battle_target_idx = 0
		_battle_active_e_slot = 0
		_battle_bind_enemy_slot(0)
	else:
		_battle_is_double = false
		_battle_enemies.clear()
		_battle_target_idx = 0
		_battle_active_e_slot = 0
		_battle_enemy = GameState.create_wildkin(species_id, level, 1 if wild_is_elite else 0)
		_battle_e_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
	_battle_p_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
	_battle_bond_potion_bonus = 0.0
	_battle_used_stat_potions.clear()
	_battle_turn_num = 0
	_battle_p_hazard.clear()
	_battle_e_hazard.clear()
	_battle_p_thorns_turns = 0
	_battle_e_thorns_turns = 0
	_battle_p_status_turns = 0
	_battle_e_status_turns = 0
	_battle_pending_moves.clear()
	_battle_menu_tab = "skills"
	_battle_busy = false
	_battle_prism_state = "none"
	_battle_p_lunge = 0.0
	_battle_p2_lunge = 0.0
	_battle_e_lunge = 0.0
	_battle_e2_lunge = 0.0
	_battle_p_charge_t = 0.0
	_battle_p2_charge_t = 0.0
	_battle_e_charge_t = 0.0
	_battle_e2_charge_t = 0.0
	_battle_p_hit = 0.0
	_battle_p2_hit = 0.0
	_battle_e_hit = 0.0
	_battle_e2_hit = 0.0
	var p_is_dbl := _battle_is_player_double()
	if _battle_player_stage != null:
		if p_is_dbl:
			_battle_player_stage.anchor_left = 0.34
			_battle_player_stage.anchor_right = 0.34
			_battle_player_stage.offset_top = -304
			_battle_player_stage.offset_bottom = -70
			_battle_player_stage.z_index = 2
		else:
			_battle_player_stage.anchor_left = 0.20
			_battle_player_stage.anchor_right = 0.20
			_battle_player_stage.offset_top = -310
			_battle_player_stage.offset_bottom = -70
			_battle_player_stage.z_index = 1
	if _battle_player2_stage != null:
		_battle_player2_stage.visible = p_is_dbl
		_battle_player2_stage.z_index = 1
	if _battle_player2_sprite != null:
		_battle_player2_sprite.position = Vector2.ZERO
		_battle_player2_sprite.rotation_degrees = 0.0
		_battle_player2_sprite.visible = p_is_dbl
		_battle_player2_sprite.modulate = Color(1, 1, 1, 1)
	if _battle_player2_vfx != null:
		_battle_player2_vfx.visible = false
	if _battle_p2_crest_box != null:
		_battle_p2_crest_box.visible = p_is_dbl
	if _battle_enemy_stage != null:
		if _battle_is_double:
			# Enemy 0 sits in FRONT (closer to player) and is automatically defaulted as the target!
			_battle_enemy_stage.anchor_left = 0.64
			_battle_enemy_stage.anchor_right = 0.64
			_battle_enemy_stage.offset_top = -304
			_battle_enemy_stage.offset_bottom = -70
			_battle_enemy_stage.z_index = 2
			_battle_enemy_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		else:
			_battle_enemy_stage.anchor_left = 0.80
			_battle_enemy_stage.anchor_right = 0.80
			_battle_enemy_stage.offset_top = -310
			_battle_enemy_stage.offset_bottom = -70
			_battle_enemy_stage.z_index = 1
			_battle_enemy_stage.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if _battle_e_crest_box != null:
		_battle_e_crest_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _battle_is_double else Control.CURSOR_ARROW
	if _battle_enemy2_stage != null:
		_battle_enemy2_stage.visible = _battle_is_double
		_battle_enemy2_stage.z_index = 1
	if _battle_enemy2_sprite != null:
		_battle_enemy2_sprite.position = Vector2.ZERO
		_battle_enemy2_sprite.rotation_degrees = 0.0
		_battle_enemy2_sprite.visible = _battle_is_double
		_battle_enemy2_sprite.modulate = Color(1, 1, 1, 1)
	if _battle_enemy2_vfx != null:
		_battle_enemy2_vfx.visible = false
	if _battle_e2_crest_box != null:
		_battle_e2_crest_box.visible = _battle_is_double
	if _battle_double_badge != null:
		_battle_double_badge.visible = _battle_is_double
	_battle_enemy_sprite.position = Vector2.ZERO
	_battle_enemy_sprite.rotation_degrees = 0.0
	_battle_player_sprite.position = Vector2.ZERO
	_battle_player_sprite.rotation_degrees = 0.0
	_battle_enemy_sprite.visible = true
	_battle_enemy_sprite.modulate = Color(1, 1, 1, 1)
	_battle_player_sprite.modulate = Color(1, 1, 1, 1)
	_battle_enemy_prism_box.visible = false
	_battle_player_vfx.visible = false
	_battle_enemy_vfx.visible = false
	_battle_lvl_popup.visible = false
	if _hunt_aim_active:
		close_hunting_aim_bar(true)
	_battle_active = true
	_battle_panel.visible = true
	_refresh_tool_belt()
	_refresh_skills_dock()
	_refresh_backpack_dock()
	_refresh_quest_tracker_hud()
	_refresh_food_buff_pill()
	_set_modal_open(true)
	if _battle_vfx_overlay != null:
		_battle_vfx_overlay.clear_all()
	AudioManager.encounter()
	AudioManager.play_music("battle_trainer" if is_trainer else "battle_wild")
	if _battle_is_double and _battle_enemies.size() >= 2:
		var wk0: Dictionary = _battle_enemies[0]["wk"]
		var wk1: Dictionary = _battle_enemies[1]["wk"]
		if _battle_is_player_double():
			var pw0: Dictionary = GameState.party[_battle_p_slots[0]]
			var pw1: Dictionary = GameState.party[_battle_p_slots[1]]
			_battle_log.text = "2-VS-2 DOUBLE BATTLE! Go, %s & %s! Pick a move for %s (1/2) — Targeting %s!" % [pw0["name"], pw1["name"], pw0["name"], _battle_enemy_display_name(0)]
		else:
			_battle_log.text = "2-VS-1 DOUBLE AMBUSH! %s sent out %s (Lv.%d) & %s (Lv.%d) together — click either enemy to pick your target!" % [trainer_name, wk0["name"], int(wk0["level"]), wk1["name"], int(wk1["level"])]
	elif is_trainer:
		_battle_log.text = "%s sent out %s! Show them your bond!" % [trainer_name, _battle_enemy["name"]]
	elif bool(_battle_enemy.get("is_elite", false)):
		AudioManager.level_up()
		_battle_flash_vfx(true, "★ ELITE WILDKIN! ★", Color(1.0, 0.88, 0.28))
		_battle_log.text = "✦ AN ELITE WILD %s APPEARED! A rare radiant aura shimmers around it! ✦" % str(_battle_enemy["name"]).to_upper()
	elif _battle_encounter_source == "water":
		_battle_log.text = "A wild %s burst from the rippling river!" % _battle_enemy["name"]
	elif _battle_encounter_source == "cave":
		_battle_log.text = "A wild %s emerged from the cavern shadows!" % _battle_enemy["name"]
	else:
		_battle_log.text = "A wild %s sprang from the tall grass!" % _battle_enemy["name"]
	_battle_status_tag.text = ""
	_refresh_battle_ui()

func _battle_select_target(slot_idx: int) -> void:
	if not _battle_active or _battle_busy or not _battle_is_double:
		return
	if slot_idx < 0 or slot_idx >= _battle_enemies.size():
		return
	var entry: Dictionary = _battle_enemies[slot_idx]
	var wk: Dictionary = entry["wk"]
	if bool(entry.get("fainted", false)) or int(wk.get("hp", 0)) <= 0:
		return
	if _battle_target_idx == slot_idx:
		return
	_battle_sync_back_enemy_slot(_battle_active_e_slot)
	_battle_target_idx = slot_idx
	_battle_bind_enemy_slot(slot_idx)
	AudioManager.blip()
	_battle_log.text = "Targeting %s (Lv.%d %s)! Choose your move!" % [_battle_enemy_display_name(slot_idx), int(wk["level"]), str(wk["type"])]
	_refresh_battle_ui()

func _battle_bind_enemy_slot(slot_idx: int) -> void:
	if not _battle_is_double or slot_idx < 0 or slot_idx >= _battle_enemies.size():
		_battle_active_e_slot = 0
		return
	_battle_active_e_slot = slot_idx
	var entry: Dictionary = _battle_enemies[slot_idx]
	_battle_enemy = entry["wk"]
	_battle_e_stages = entry["stages"]
	_battle_e_status_turns = int(entry.get("status_turns", 0))
	_battle_e_thorns_turns = int(entry.get("thorns_turns", 0))

func _battle_sync_back_enemy_slot(slot_idx: int) -> void:
	if not _battle_is_double or slot_idx < 0 or slot_idx >= _battle_enemies.size():
		return
	var entry: Dictionary = _battle_enemies[slot_idx]
	entry["status_turns"] = _battle_e_status_turns
	entry["thorns_turns"] = _battle_e_thorns_turns
	if int((entry["wk"] as Dictionary).get("hp", 0)) <= 0:
		entry["fainted"] = true

func _battle_alive_enemy_indices() -> Array[int]:
	var res: Array[int] = []
	if _battle_is_double:
		for i in range(_battle_enemies.size()):
			var e: Dictionary = _battle_enemies[i]
			if not bool(e.get("fainted", false)) and int((e["wk"] as Dictionary).get("hp", 0)) > 0:
				res.append(i)
	else:
		if int(_battle_enemy.get("hp", 0)) > 0:
			res.append(0)
	return res

func _battle_first_alive_enemy_idx() -> int:
	var alive := _battle_alive_enemy_indices()
	return alive[0] if not alive.is_empty() else -1

func _battle_enemy_display_name(slot_idx: int = -1) -> String:
	var sidx := _battle_active_e_slot if slot_idx < 0 else slot_idx
	if _battle_is_double and sidx >= 0 and sidx < _battle_enemies.size():
		var e: Dictionary = _battle_enemies[sidx]
		var owner_n := str(e.get("owner_name", _battle_trainer_name))
		var wk: Dictionary = e["wk"]
		return "%s's %s" % [owner_n, wk["name"]]
	if _battle_is_trainer:
		return "%s's %s" % [_battle_trainer_name, _battle_enemy["name"]]
	return "Wild %s" % _battle_enemy["name"]

func _battle_is_player_double() -> bool:
	return _battle_is_double and _battle_p_slots.size() >= 2

func _battle_alive_player_slots() -> Array[int]:
	var out: Array[int] = []
	if _battle_is_player_double():
		for ps in range(_battle_p_slots.size()):
			var pidx: int = _battle_p_slots[ps]
			if pidx >= 0 and pidx < GameState.party.size() and int(GameState.party[pidx]["hp"]) > 0:
				out.append(ps)
	else:
		if _battle_active_party_idx >= 0 and _battle_active_party_idx < GameState.party.size() and int(GameState.party[_battle_active_party_idx]["hp"]) > 0:
			out.append(0)
	return out

func _battle_bind_player_slot(p_slot: int) -> void:
	if not _battle_is_player_double() or p_slot < 0 or p_slot >= _battle_p_slots.size():
		_battle_p_acting_slot = 0
		return
	_battle_p_acting_slot = p_slot
	_battle_active_party_idx = _battle_p_slots[p_slot]

func _battle_player_stages_for(p_slot: int) -> Dictionary:
	return _battle_p2_stages if (_battle_is_player_double() and p_slot == 1) else _battle_p_stages

func _battle_stage_center(is_enemy: bool) -> Vector2:
	var st: Control = _battle_player_stage
	if is_enemy:
		if _battle_is_double and _battle_active_e_slot == 1 and _battle_enemy2_stage != null:
			st = _battle_enemy2_stage
		else:
			st = _battle_enemy_stage
	elif _battle_is_player_double() and _battle_p_acting_slot == 1 and _battle_player2_stage != null:
		st = _battle_player2_stage
	if st != null:
		return st.position + st.size * Vector2(0.5, 0.44)
	var sz := _battle_arena_stage.size if _battle_arena_stage != null else Vector2(1280, 580)
	return Vector2(sz.x * (0.80 if is_enemy else 0.20), sz.y * 0.62)

func _refresh_battle_ui() -> void:
	if not _battle_active or GameState.party.is_empty():
		return
	var p_is_dbl := _battle_is_player_double()
	if p_is_dbl and _battle_p_acting_slot < _battle_p_slots.size():
		_battle_active_party_idx = clampi(_battle_p_slots[_battle_p_acting_slot], 0, GameState.party.size() - 1)
	else:
		_battle_active_party_idx = clampi(_battle_active_party_idx, 0, GameState.party.size() - 1)
	var p0_idx := _battle_p_slots[0] if (p_is_dbl and _battle_p_slots.size() >= 1) else _battle_active_party_idx
	p0_idx = clampi(p0_idx, 0, GameState.party.size() - 1)
	var p0_wk: Dictionary = GameState.party[p0_idx]
	var pwk: Dictionary = GameState.party[_battle_active_party_idx]
	var p0_sp_id := str(p0_wk["species_id"])
	var p0_is_elite := bool(p0_wk.get("is_elite", false))
	var p0_tex := GameState.load_crisp_tex(GameState.get_wildkin_battle_sprite_path(p0_wk))
	var p0_alive := int(p0_wk["hp"]) > 0
	var p0_acting := p_is_dbl and _battle_p_acting_slot == 0 and p0_alive and not _battle_busy

	# Top-Left Player Crest Plate #1 (Front Wildkin in 2v2, or sole active Wildkin in 1v1!)
	_battle_player_portrait.texture = p0_tex
	_battle_player_portrait.flip_h = GameState.should_flip_battle_sprite(p0_sp_id, true)
	_battle_player_name.text = ("★ " + str(p0_wk["name"]).to_upper()) if p0_is_elite else str(p0_wk["name"]).to_upper()
	_battle_player_lvl.text = "Lv.%d" % int(p0_wk["level"])
	var p_ec := _elem_colors(str(p0_wk["type"]))
	var p_st_tag := _format_battle_badges(p0_wk, _battle_p_stages)
	_battle_player_elem.text = " [%s]%s " % [str(p0_wk["type"]).to_upper(), p_st_tag]
	_battle_player_elem.add_theme_color_override("font_color", p_ec["border"])
	var p_ratio := float(p0_wk["hp"]) / maxf(1.0, float(p0_wk["max_hp"]))
	_battle_player_hp.max_value = float(p0_wk["max_hp"])
	_battle_player_hp.value = float(p0_wk["hp"])
	_style_bar(_battle_player_hp, Color(0.20, 0.84, 0.50) if p_ratio > 0.5 else (Color(0.96, 0.72, 0.16) if p_ratio > 0.22 else Color(0.92, 0.26, 0.34)))
	_battle_player_hp_lbl.text = "KO" if not p0_alive else ("%d/%d HP" % [int(p0_wk["hp"]), int(p0_wk["max_hp"])])
	_battle_player_xp.max_value = float(maxi(1, int(p0_wk.get("next_xp", 35))))
	_battle_player_xp.value = float(int(p0_wk.get("xp", 0)))
	if _battle_p_plate != null:
		_battle_p_plate.add_theme_stylebox_override("panel", _battle_p_style_fainted if not p0_alive else (_battle_p_style_acting if p0_acting else _battle_p_style_normal))
	if _battle_p_active_tag != null:
		_battle_p_active_tag.visible = p0_acting
	if _battle_player_active_ring != null:
		_battle_player_active_ring.visible = p0_acting

	for c in _battle_party_orbs.get_children():
		c.queue_free()
	for idx in range(GameState.party.size()):
		var k: Dictionary = GameState.party[idx]
		var orb := Panel.new()
		orb.custom_minimum_size = Vector2(12, 12)
		var alive := int(k["hp"]) > 0
		var is_on_field := (idx in _battle_p_slots) if p_is_dbl else (idx == _battle_active_party_idx)
		var fill := Color(0.98, 0.80, 0.26) if (alive and is_on_field) else (Color(0.84, 0.62, 0.18) if alive else Color(0.28, 0.32, 0.38))
		var bdr := Color(1, 1, 1) if (alive and idx == _battle_active_party_idx) else Color(0.92, 0.80, 0.48, 0.7)
		orb.add_theme_stylebox_override("panel", _make_panel_style(fill, bdr, 6, 1))
		_battle_party_orbs.add_child(orb)

	# Top-Left Player Crest Plate #2 & Stage #2 (2-VS-2 Double Battles ONLY!)
	if p_is_dbl and _battle_p2_crest_box != null:
		_battle_p2_crest_box.visible = true
		var p1_idx := clampi(_battle_p_slots[1], 0, GameState.party.size() - 1)
		var p1_wk: Dictionary = GameState.party[p1_idx]
		var p1_sp_id := str(p1_wk["species_id"])
		var p1_is_elite := bool(p1_wk.get("is_elite", false))
		var p1_tex := GameState.load_crisp_tex(GameState.get_wildkin_battle_sprite_path(p1_wk))
		var p1_alive := int(p1_wk["hp"]) > 0
		var p1_acting := (_battle_p_acting_slot == 1) and p1_alive and not _battle_busy
		_battle_p2_portrait.texture = p1_tex
		_battle_p2_portrait.flip_h = GameState.should_flip_battle_sprite(p1_sp_id, true)
		_battle_p2_name.text = ("★ " + str(p1_wk["name"]).to_upper()) if p1_is_elite else str(p1_wk["name"]).to_upper()
		_battle_p2_lvl.text = "Lv.%d" % int(p1_wk["level"])
		var p1_ec := _elem_colors(str(p1_wk["type"]))
		_battle_p2_elem.text = " [%s]%s " % [str(p1_wk["type"]).to_upper(), _format_battle_badges(p1_wk, _battle_p2_stages)]
		_battle_p2_elem.add_theme_color_override("font_color", p1_ec["border"])
		var p1_ratio := float(p1_wk["hp"]) / maxf(1.0, float(p1_wk["max_hp"]))
		_battle_p2_hp.max_value = float(p1_wk["max_hp"])
		_battle_p2_hp.value = float(p1_wk["hp"])
		_style_bar(_battle_p2_hp, Color(0.20, 0.84, 0.50) if p1_ratio > 0.5 else (Color(0.96, 0.72, 0.16) if p1_ratio > 0.22 else Color(0.92, 0.26, 0.34)))
		_battle_p2_hp_lbl.text = "KO" if not p1_alive else ("%d/%d HP" % [int(p1_wk["hp"]), int(p1_wk["max_hp"])])
		_battle_p2_xp.max_value = float(maxi(1, int(p1_wk.get("next_xp", 35))))
		_battle_p2_xp.value = float(int(p1_wk.get("xp", 0)))
		_battle_p2_plate.add_theme_stylebox_override("panel", _battle_p_style_fainted if not p1_alive else (_battle_p_style_acting if p1_acting else _battle_p_style_normal))
		_battle_p2_active_tag.visible = p1_acting
		if _battle_player2_active_ring != null:
			_battle_player2_active_ring.visible = p1_acting
		if _battle_player2_sprite != null:
			_battle_player2_sprite.texture = p1_tex
			_battle_player2_sprite.flip_h = GameState.should_flip_battle_sprite(p1_sp_id, true)
			_battle_p2_base_sc = 0.70 if (p1_sp_id in GameState.TINY_BATTLE_SPECIES) else 0.86
			if p1_alive:
				_battle_player2_sprite.scale = Vector2(_battle_p2_base_sc, _battle_p2_base_sc)
				_battle_player2_sprite.modulate = Color(1, 1, 1, 1)
	elif _battle_p2_crest_box != null:
		_battle_p2_crest_box.visible = false
		if _battle_player2_stage != null:
			_battle_player2_stage.visible = false
		if _battle_player_active_ring != null:
			_battle_player_active_ring.visible = false

	# Center VS Ribbon
	if _battle_is_double:
		_battle_vs_label.text = "%s   VS   %s" % [GameState.player_name.to_upper(), _battle_trainer_name.to_upper()]
		if _battle_double_badge != null:
			_battle_double_badge.visible = true
			var alive_n := _battle_alive_enemy_indices().size()
			var vs_mode := "DOUBLE BATTLE (2 VS 2)" if p_is_dbl else "DOUBLE AMBUSH (2 VS 1)"
			_battle_double_badge_lbl.text = ("⚔ %s • CLICK AN ENEMY TO TARGET ⚔" % vs_mode) if alive_n >= 2 else ("⚔ %s — 1 ENEMY REMAINING! ⚔" % vs_mode)
	elif _battle_is_trainer:
		_battle_vs_label.text = "%s   VS   %s" % [GameState.player_name.to_upper(), _battle_trainer_name.to_upper()]
		if _battle_double_badge != null:
			_battle_double_badge.visible = false
	else:
		_battle_vs_label.text = "%s   VS   WILD %s" % [GameState.player_name.to_upper(), str(_battle_enemy["name"]).to_upper()]
		if _battle_double_badge != null:
			_battle_double_badge.visible = false

	# Top-Right Enemy Crest Plate(s) — 1 in 1v1, or 2 clickable plates in 2v1!
	var e0_wk: Dictionary = (_battle_enemies[0]["wk"] as Dictionary) if (_battle_is_double and _battle_enemies.size() >= 2) else _battle_enemy
	var e0_stages: Dictionary = (_battle_enemies[0]["stages"] as Dictionary) if (_battle_is_double and _battle_enemies.size() >= 2) else _battle_e_stages
	var e0_owner := str(_battle_enemies[0].get("owner_name", _battle_trainer_name)) if (_battle_is_double and _battle_enemies.size() >= 2) else _battle_trainer_name
	var e0_fainted := (_battle_is_double and _battle_enemies.size() >= 2 and (bool(_battle_enemies[0].get("fainted", false)) or int(e0_wk["hp"]) <= 0))
	var e0_sp_id := str(e0_wk["species_id"])
	var e0_is_elite := bool(e0_wk.get("is_elite", false))
	var e0_tex := GameState.load_crisp_tex(GameState.get_wildkin_battle_sprite_path(e0_wk))

	_battle_enemy_portrait.texture = e0_tex
	_battle_enemy_portrait.flip_h = GameState.should_flip_battle_sprite(e0_sp_id, false)
	_battle_enemy_name.text = ("★ ELITE " + str(e0_wk["name"]).to_upper()) if e0_is_elite else str(e0_wk["name"]).to_upper()
	_battle_enemy_lvl.text = "Lv.%d" % int(e0_wk["level"])
	var e_ec := _elem_colors(str(e0_wk["type"]))
	var e_st_tag := _format_battle_badges(e0_wk, e0_stages)
	_battle_enemy_elem.text = " [%s]%s " % [str(e0_wk["type"]).to_upper(), e_st_tag]
	_battle_enemy_elem.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30) if e0_is_elite else e_ec["border"])
	var e0_is_tgt := _battle_is_double and _battle_target_idx == 0 and not e0_fainted
	if _battle_is_double:
		_battle_enemy_elem_sub.text = ("%s • FAINTED" % e0_owner) if e0_fainted else (("%s • 🎯 TARGETED" % e0_owner) if e0_is_tgt else ("%s • Click to target" % e0_owner))
	else:
		_battle_enemy_elem_sub.text = ("%s's Companion" % _battle_trainer_name) if _battle_is_trainer else ("★ Elite Wildkin" if e0_is_elite else "Wild Wildkin")
	var e_ratio := float(e0_wk["hp"]) / maxf(1.0, float(e0_wk["max_hp"]))
	_battle_enemy_hp.max_value = float(e0_wk["max_hp"])
	_battle_enemy_hp.value = float(e0_wk["hp"])
	_style_bar(_battle_enemy_hp, Color(0.94, 0.38, 0.32) if e_ratio > 0.5 else (Color(0.96, 0.72, 0.16) if e_ratio > 0.22 else Color(0.88, 0.20, 0.28)))
	_battle_enemy_hp_lbl.text = "KO" if e0_fainted else ("%d%%" % int(round(e_ratio * 100.0)))
	if _battle_e_plate != null:
		_battle_e_plate.add_theme_stylebox_override("panel", _battle_e_style_fainted if e0_fainted else (_battle_e_style_target if e0_is_tgt else _battle_e_style_normal))
	if _battle_e_target_tag != null:
		_battle_e_target_tag.visible = e0_is_tgt
	if _battle_enemy_target_ring != null:
		_battle_enemy_target_ring.visible = e0_is_tgt
	if _battle_enemy_target_arrow != null:
		_battle_enemy_target_arrow.visible = e0_is_tgt

	# Duel Stage Wildkin Sprites (Facing each other + authentic tiny-species battle scale!)
	_battle_player_sprite.texture = p0_tex
	_battle_player_sprite.flip_h = GameState.should_flip_battle_sprite(p0_sp_id, true)
	_battle_p_base_sc = 0.70 if (p0_sp_id in GameState.TINY_BATTLE_SPECIES) else (0.88 if p_is_dbl else 0.96)
	if p0_alive:
		_battle_player_sprite.scale = Vector2(_battle_p_base_sc, _battle_p_base_sc)

	_battle_enemy_sprite.texture = e0_tex
	_battle_enemy_sprite.flip_h = GameState.should_flip_battle_sprite(e0_sp_id, false)
	_battle_e_base_sc = 0.70 if (e0_sp_id in GameState.TINY_BATTLE_SPECIES) else (0.88 if _battle_is_double else 0.96)
	if not e0_fainted:
		_battle_enemy_sprite.scale = Vector2(_battle_e_base_sc, _battle_e_base_sc)

	# Second Enemy Crest Plate & Sprite (2-VS-1 Double Battles ONLY!)
	if _battle_is_double and _battle_enemies.size() >= 2 and _battle_e2_crest_box != null:
		_battle_e2_crest_box.visible = true
		var e1_wk: Dictionary = _battle_enemies[1]["wk"]
		var e1_stages: Dictionary = _battle_enemies[1]["stages"]
		var e1_owner := str(_battle_enemies[1].get("owner_name", _battle_trainer_name))
		var e1_fainted := bool(_battle_enemies[1].get("fainted", false)) or int(e1_wk["hp"]) <= 0
		var e1_sp_id := str(e1_wk["species_id"])
		var e1_tex := GameState.load_crisp_tex(GameState.get_wildkin_battle_sprite_path(e1_wk))
		var e1_ec := _elem_colors(str(e1_wk["type"]))
		var e1_is_tgt := (_battle_target_idx == 1) and not e1_fainted
		_battle_e2_portrait.texture = e1_tex
		_battle_e2_portrait.flip_h = GameState.should_flip_battle_sprite(e1_sp_id, false)
		_battle_e2_name.text = str(e1_wk["name"]).to_upper()
		_battle_e2_lvl.text = "Lv.%d" % int(e1_wk["level"])
		_battle_e2_elem.text = " [%s]%s " % [str(e1_wk["type"]).to_upper(), _format_battle_badges(e1_wk, e1_stages)]
		_battle_e2_elem.add_theme_color_override("font_color", e1_ec["border"])
		_battle_e2_elem_sub.text = ("%s • FAINTED" % e1_owner) if e1_fainted else (("%s • 🎯 TARGETED" % e1_owner) if e1_is_tgt else ("%s • Click to target" % e1_owner))
		var e1_ratio := float(e1_wk["hp"]) / maxf(1.0, float(e1_wk["max_hp"]))
		_battle_e2_hp.max_value = float(e1_wk["max_hp"])
		_battle_e2_hp.value = float(e1_wk["hp"])
		_style_bar(_battle_e2_hp, Color(0.94, 0.38, 0.32) if e1_ratio > 0.5 else (Color(0.96, 0.72, 0.16) if e1_ratio > 0.22 else Color(0.88, 0.20, 0.28)))
		_battle_e2_hp_lbl.text = "KO" if e1_fainted else ("%d%%" % int(round(e1_ratio * 100.0)))
		_battle_e2_plate.add_theme_stylebox_override("panel", _battle_e_style_fainted if e1_fainted else (_battle_e_style_target if e1_is_tgt else _battle_e_style_normal))
		_battle_e2_target_tag.visible = e1_is_tgt
		if _battle_enemy2_target_ring != null:
			_battle_enemy2_target_ring.visible = e1_is_tgt
		if _battle_enemy2_target_arrow != null:
			_battle_enemy2_target_arrow.visible = e1_is_tgt
		if _battle_enemy2_sprite != null:
			_battle_enemy2_sprite.texture = e1_tex
			_battle_enemy2_sprite.flip_h = GameState.should_flip_battle_sprite(e1_sp_id, false)
			_battle_e2_base_sc = 0.70 if (e1_sp_id in GameState.TINY_BATTLE_SPECIES) else 0.88
			if not e1_fainted:
				_battle_enemy2_sprite.scale = Vector2(_battle_e2_base_sc, _battle_e2_base_sc)
	elif _battle_e2_crest_box != null:
		_battle_e2_crest_box.visible = false
		if _battle_enemy2_stage != null:
			_battle_enemy2_stage.visible = false

	# Keep type-effectiveness badges on move buttons synced to currently targeted enemy!
	var tgt_wk: Dictionary = (_battle_enemies[_battle_target_idx]["wk"] as Dictionary) if (_battle_is_double and _battle_target_idx < _battle_enemies.size()) else _battle_enemy
	_battle_enemy = tgt_wk

	# Utility buttons (total Bond Crystals across all 5 tiers!)
	var prism_cnt := GameState.get_total_bond_crystal_count()
	_battle_prism_btn.text = "◆ Locked (Duel)" if _battle_is_trainer else ("◆ Bond Crystals (%d)" % prism_cnt)
	_battle_prism_btn.disabled = _battle_busy or _battle_is_trainer or prism_cnt <= 0
	_battle_satchel_btn.disabled = _battle_busy
	_battle_team_btn.disabled = _battle_busy
	_battle_run_btn.disabled = _battle_busy or _battle_is_trainer
	_battle_status_tag.text = "Resolving..." if _battle_busy else ""

	# Rebuild Center Drawer (Skills / Satchel / Bond Team)
	for c in _battle_moves_box.get_children():
		c.queue_free()

	if _battle_menu_tab == "skills":
		GameState.normalize_wildkin(pwk)
		var move_slots: Array = pwk.get("moves", [])
		var any_usable := false
		for ms in move_slots:
			if int(ms.get("uses", 0)) > 0:
				any_usable = true
				break
		for m_idx in range(move_slots.size()):
			var slot: Dictionary = move_slots[m_idx]
			var mid := str(slot.get("move_id", "tackle"))
			var m_dict: Dictionary = GameState.get_move_def(mid)
			var m_type := str(m_dict.get("type", "Normal"))
			var m_cat := str(m_dict.get("category", "Physical"))
			var m_pwr := int(m_dict.get("power", 0))
			var uses_left := int(slot.get("uses", 0))
			var max_u := int(slot.get("max_uses", int(m_dict.get("max_uses", 30))))
			var mc := _elem_colors(m_type)
			var top_tag := ""
			var is_sig := bool(m_dict.get("signature", false))
			if is_sig:
				top_tag += "  [★ SIG]"
			if m_cat == "Support":
				top_tag += "  [SUP]"
			else:
				var mult := GameState.type_multiplier(m_type, str(_battle_enemy["type"]))
				if mult > 1.1: top_tag += "  [2×]"
				elif mult < 0.9: top_tag += "  [½×]"
				if int(m_dict.get("priority", 0)) > 0:
					top_tag += " [1ST]"
			var sub_line := ""
			var compact_mv := move_slots.size() >= 4
			if m_cat == "Support":
				sub_line = "%s • %s • %d/%d" % [m_type, _short_support_tag(m_dict), uses_left, max_u]
			else:
				var cat_s := "PHY" if m_cat == "Physical" else "SPI"
				sub_line = ("%s %s • %d • %d/%d" if compact_mv else "%s %s • %d PWR • %d/%d") % [m_type, cat_s, m_pwr, uses_left, max_u]
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			btn.clip_text = true
			btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			btn.disabled = _battle_busy or (uses_left <= 0 and any_usable)
			btn.text = "%s%s\n%s" % [str(m_dict["name"]), top_tag, sub_line]
			btn.tooltip_text = str(m_dict.get("desc", ""))
			btn.add_theme_font_size_override("font_size", 12)
			btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_sig else Color(1.0, 1.0, 1.0))
			var bdr_c: Color = Color(0.98, 0.84, 0.26) if is_sig else mc["border"]
			btn.add_theme_stylebox_override("normal", _make_panel_style(mc["bg"], bdr_c, 10, 3 if is_sig else 2))
			btn.add_theme_stylebox_override("hover", _make_panel_style(mc["bg"].lightened(0.14), Color(1.0, 0.95, 0.72), 10, 2))
			btn.add_theme_stylebox_override("pressed", _make_panel_style(mc["bg"].darkened(0.15), bdr_c, 10, 2))
			var cap_idx := m_idx
			btn.pressed.connect(func(): _battle_player_attack_slot(cap_idx))
			_battle_moves_box.add_child(btn)
	elif _battle_menu_tab == "bag":
		var bag_items: Array[Dictionary] = []
		var crystal_styles := {
			"aether_prism":           {"sub": "1.0× Basic",     "col": Color(0.12, 0.30, 0.46)},
			"fine_bond_crystal":      {"sub": "1.5× Fine",      "col": Color(0.12, 0.38, 0.24)},
			"radiant_bond_crystal":   {"sub": "2.2× Radiant",   "col": Color(0.28, 0.16, 0.46)},
			"sovereign_bond_crystal": {"sub": "3.5× Sovereign", "col": Color(0.48, 0.30, 0.10)},
			"solara_apex_crystal":    {"sub": "100% Master",    "col": Color(0.32, 0.24, 0.48)},
		}
		for cid in GameState.get_bond_crystal_ids():
			var cq := int(GameState.inventory.get(cid, 0))
			if cq > 0 or cid == "aether_prism":
				var cmeta: Dictionary = GameState.ITEMS_DB.get(cid, {})
				var cst: Dictionary = crystal_styles.get(cid, {"sub": "Attune", "col": Color(0.12, 0.30, 0.46)})
				var cap_cid := cid
				bag_items.append({
					"id": cid,
					"label": str(cmeta.get("name", "Bond Crystal")),
					"sub": str(cst["sub"]),
					"col": cst["col"],
					"cb": func(): _battle_throw_prism(cap_cid),
				})
		# Dynamically include ALL cooked dishes (Fish, Hunting, Pantry, Dairy, Drinks), Tonics & Alchemy Battle Potions!
		# Keep owned Healing/Cooked dishes & Alchemy Battle Potions in separate reserved lists so carrying cooked food NEVER hides Alchemy remedies, tonics, or revives!
		var heal_candidates: Array[String] = ["solara_elixir", "aether_ether", "super_tonic", "herb_tonic"]
		for rec_c: Dictionary in GameState.COOKING_RECIPES:
			var cid := str(rec_c["id"])
			if not (cid in heal_candidates):
				heal_candidates.append(cid)
		for raw_f in ["starberry", "blossom_peach", "sunberry_tart", "wild_honeycomb", "crisp_sunapple", "sunberries"]:
			if not (raw_f in heal_candidates):
				heal_candidates.append(raw_f)
		var alc_candidates: Array[String] = []
		for rec_a: Dictionary in GameState.ALCHEMY_RECIPES:
			var aid := str(rec_a["id"])
			var am: Dictionary = GameState.ITEMS_DB.get(aid, {})
			if str(am.get("alchemy_buff", "")).is_empty() and not (aid in alc_candidates):
				alc_candidates.append(aid)
		var owned_heals: Array[String] = []
		for hid in heal_candidates:
			if int(GameState.inventory.get(hid, 0)) > 0:
				owned_heals.append(hid)
		var owned_alcs: Array[String] = []
		for aid in alc_candidates:
			if int(GameState.inventory.get(aid, 0)) > 0:
				owned_alcs.append(aid)
		var owned_battle_items: Array[String] = []
		if owned_heals.is_empty() and owned_alcs.is_empty():
			owned_battle_items = ["herb_tonic", "crisp_sunapple"]
		else:
			for h_i in range(mini(owned_heals.size(), 6)):
				owned_battle_items.append(owned_heals[h_i])
			for a_i in range(mini(owned_alcs.size(), 6)):
				owned_battle_items.append(owned_alcs[a_i])
		var added_heals := 0
		for hid in owned_battle_items:
			var hq := int(GameState.inventory.get(hid, 0))
			if hq > 0 or (hid in ["herb_tonic", "crisp_sunapple"] and added_heals < 2):
				var hmeta: Dictionary = GameState.ITEMS_DB.get(hid, {})
				var hamt := int(hmeta.get("heal", 0))
				var pp_amt := int(hmeta.get("pp_restore", 0))
				var is_full_p := bool(hmeta.get("full_party_heal", false))
				var is_alc_p := bool(hmeta.get("alchemy_potion", false))
				var sub_parts: Array[String] = []
				if is_alc_p:
					if hmeta.has("battle_stat_boost"):
						var sb_d: Dictionary = hmeta["battle_stat_boost"]
						for sk in sb_d.keys(): sub_parts.append("+%d %s" % [int(sb_d[sk]), str(sk).to_upper()])
					elif float(hmeta.get("battle_bond_bonus", 0.0)) > 0.0:
						sub_parts.append("+10% Bond")
					elif float(hmeta.get("revive_pct", 0.0)) > 0.0:
						sub_parts.append("Revive %d%%" % int(round(float(hmeta["revive_pct"]) * 100.0)))
					else:
						sub_parts.append("Cure Status")
				elif is_full_p:
					sub_parts.append("Full Party")
				else:
					if hamt > 0: sub_parts.append("+%d HP" % hamt)
					if pp_amt > 0: sub_parts.append("Full Uses" if pp_amt >= 99 else "+%d Uses" % pp_amt)
				var sub_s := " ".join(sub_parts) if not sub_parts.is_empty() else "Restorative"
				var cap_id := hid
				var cap_amt := hamt
				var cap_full := is_full_p
				var cap_alc := is_alc_p
				var cap_name := str(hmeta.get("name", hid))
				bag_items.append({
					"id": hid,
					"label": cap_name,
					"sub": sub_s,
					"col": Color(0.38, 0.20, 0.54) if is_alc_p else (Color(0.42, 0.24, 0.10) if bool(hmeta.get("cooked_food", false)) else (Color(0.12, 0.36, 0.22) if str(hmeta.get("kind", "")) == "heal" else Color(0.36, 0.24, 0.12))),
					"cb": func():
						if cap_alc:
							_battle_use_alchemy_potion(cap_id)
						elif not cap_full and GameState.party.size() > 1:
							_open_wildkin_target_picker("Use %s on which Wildkin?" % cap_name, "Heal", func(t_idx: int): _battle_use_heal_item(cap_id, cap_amt, t_idx), false, false)
						else:
							_battle_use_heal_item(cap_id, cap_amt, _battle_active_party_idx),
				})
				added_heals += 1
		var bag_row: HBoxContainer = _battle_moves_box
		if bag_items.size() > 5:
			var bsc := ScrollContainer.new()
			bsc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
			bsc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			bsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
			_battle_moves_box.add_child(bsc)
			var bhb := HBoxContainer.new()
			bhb.size_flags_vertical = Control.SIZE_EXPAND_FILL
			bhb.add_theme_constant_override("separation", 6)
			bsc.add_child(bhb)
			bag_row = bhb
		for bi in bag_items:
			var qty := int(GameState.inventory.get(str(bi["id"]), 0))
			var b := _make_btn("%s (×%d)\n%s" % [bi["label"], qty, bi["sub"]], bi["col"])
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			if bag_items.size() > 5:
				b.custom_minimum_size = Vector2(142, 0)
			b.disabled = _battle_busy or qty <= 0
			b.pressed.connect(bi["cb"])
			bag_row.add_child(b)
		var back_b := _make_btn("← Skills", Color(0.16, 0.18, 0.26))
		back_b.custom_minimum_size = Vector2(96, 0)
		back_b.pressed.connect(func(): _battle_menu_tab = "skills"; _refresh_battle_ui())
		_battle_moves_box.add_child(back_b)
	else: # "party"
		var p_is_dbl_m := _battle_is_player_double()
		for idx in range(GameState.party.size()):
			var k: Dictionary = GameState.party[idx]
			var is_front := p_is_dbl_m and _battle_p_slots.size() >= 1 and idx == _battle_p_slots[0]
			var is_back := p_is_dbl_m and _battle_p_slots.size() >= 2 and idx == _battle_p_slots[1]
			var is_on_field := (is_front or is_back) if p_is_dbl_m else (idx == _battle_active_party_idx)
			var role_tag := " [FRONT]" if is_front else (" [BACK]" if is_back else (" [OUT]" if is_on_field else ""))
			var b := _make_btn("%s%s\nLv.%d • %d/%d HP" % [k["name"], role_tag, int(k["level"]), int(k["hp"]), int(k["max_hp"])], Color(0.12, 0.28, 0.42) if is_on_field else Color(0.10, 0.16, 0.26))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
			b.disabled = _battle_busy or is_on_field or int(k["hp"]) <= 0
			var target_i := idx
			b.pressed.connect(func(): _battle_switch_party(target_i))
			_battle_moves_box.add_child(b)
		var back_p := _make_btn("← Skills", Color(0.16, 0.18, 0.26))
		back_p.custom_minimum_size = Vector2(96, 0)
		back_p.pressed.connect(func(): _battle_menu_tab = "skills"; _refresh_battle_ui())
		_battle_moves_box.add_child(back_p)

func _battle_flash_vfx(is_enemy: bool, txt: String, col: Color) -> void:
	var lbl: Label = _battle_player_vfx
	if is_enemy:
		if _battle_is_double and _battle_active_e_slot == 1 and _battle_enemy2_vfx != null:
			lbl = _battle_enemy2_vfx
		else:
			lbl = _battle_enemy_vfx
	elif _battle_is_player_double() and _battle_p_acting_slot == 1 and _battle_player2_vfx != null:
		lbl = _battle_player2_vfx
	lbl.text = txt
	lbl.add_theme_color_override("font_color", col)
	lbl.visible = true
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(lbl):
		lbl.visible = false

func _stat_label_upper(stat: String) -> String:
	match stat:
		"atk": return "ATK"
		"def": return "DEF"
		"spi": return "SPI"
		"res": return "RES"
		"spd": return "SPD"
		_: return stat.to_upper()

func _format_battle_badges(wk: Dictionary, stages: Dictionary) -> String:
	var parts: Array[String] = []
	var st := str(wk.get("status", "None"))
	if not st.is_empty() and st != "None":
		parts.append("[%s]" % st.to_upper())
	for k in ["atk", "def", "spi", "res", "spd"]:
		var sv := int(stages.get(k, 0))
		if sv != 0:
			parts.append("%s%s%d" % [_stat_label_upper(k), "+" if sv > 0 else "", sv])
	if parts.is_empty():
		return ""
	return " " + " ".join(parts)

func _short_support_tag(m_dict: Dictionary) -> String:
	var parts: Array[String] = []
	if m_dict.has("stat_change") and typeof(m_dict["stat_change"]) == TYPE_DICTIONARY:
		var sc: Dictionary = m_dict["stat_change"]
		var d := int(sc.get("stages", 0))
		parts.append("%s%s%d" % [_stat_label_upper(str(sc.get("stat", "atk"))), "+" if d > 0 else "", d])
	if m_dict.has("stat_change2") and typeof(m_dict["stat_change2"]) == TYPE_DICTIONARY:
		var sc2: Dictionary = m_dict["stat_change2"]
		var d2 := int(sc2.get("stages", 0))
		parts.append("%s%s%d" % [_stat_label_upper(str(sc2.get("stat", "atk"))), "+" if d2 > 0 else "", d2])
	if m_dict.has("status_effect") and typeof(m_dict["status_effect"]) == TYPE_DICTIONARY:
		var se: Dictionary = m_dict["status_effect"]
		var st_n := str(se.get("type", se.get("status", "Status")))
		var ch := float(se.get("chance", 1.0))
		parts.append("%s %d%%" % [st_n.to_upper(), int(round(ch * 100.0))] if ch < 0.99 else st_n.to_upper())
	return "/".join(parts) if not parts.is_empty() else "Support"

func _effective_battle_speed(wk: Dictionary, stages: Dictionary) -> float:
	var s := clampi(int(stages.get("spd", 0)), -6, 6)
	var mult := (2.0 + float(s)) / 2.0 if s >= 0 else 2.0 / (2.0 - float(s))
	var chill := 0.65 if str(wk.get("status", "None")) == "Chilled" else 1.0
	return float(int(wk.get("spd", 10))) * mult * chill

func _apply_stat_stage(stages: Dictionary, stat: String, delta: int) -> int:
	var cur := int(stages.get(stat, 0))
	var nxt := clampi(cur + delta, -6, 6)
	stages[stat] = nxt
	return nxt - cur

func _battle_pick_enemy_move_slot_for(wk: Dictionary) -> Dictionary:
	GameState.normalize_wildkin(wk)
	var slots: Array = wk.get("moves", [])
	if slots.is_empty():
		return {"move_id": "tackle", "uses": 35, "max_uses": 35}
	var usable: Array[Dictionary] = []
	for s in slots:
		if int(s.get("uses", 0)) > 0:
			usable.append(s)
	if usable.is_empty():
		usable = []
		for s in slots:
			usable.append(s)
	# Smart-light AI: 72% prefer damaging moves if any exist so fights stay brisk
	var dmg_slots: Array[Dictionary] = []
	for s in usable:
		var md := GameState.get_move_def(str(s.get("move_id", "tackle")))
		if str(md.get("category", "Physical")) != "Support":
			dmg_slots.append(s)
	if not dmg_slots.is_empty() and randf() < 0.72:
		return dmg_slots[randi() % dmg_slots.size()]
	return usable[randi() % usable.size()]

func _battle_pick_enemy_move_slot() -> Dictionary:
	return _battle_pick_enemy_move_slot_for(_battle_enemy)

func _battle_player_attack_slot(slot_idx: int) -> void:
	if not _battle_active or _battle_busy:
		return
	var pwk: Dictionary = GameState.party[_battle_active_party_idx]
	GameState.normalize_wildkin(pwk)
	var p_moves: Array = pwk.get("moves", [])
	if slot_idx < 0 or slot_idx >= p_moves.size():
		return
	var p_slot: Dictionary = p_moves[slot_idx]
	var p_def := GameState.get_move_def(str(p_slot.get("move_id", "tackle")))

	if _battle_is_double and _battle_enemies.size() >= 2:
		# Ensure target points to an alive enemy
		var alive_ids := _battle_alive_enemy_indices()
		if alive_ids.is_empty():
			return
		if not (_battle_target_idx in alive_ids):
			_battle_target_idx = alive_ids[0]
		# In 2-VS-2 (player has 2+ alive Wildkin on field), queue Slot 0's action first, then let player pick Slot 1's move & target!
		if _battle_is_player_double():
			var p_alive_slots := _battle_alive_player_slots()
			_battle_p_queued_actions.append({
				"kind": "move",
				"p_slot": _battle_p_acting_slot,
				"move_slot": p_slot,
				"target_idx": _battle_target_idx,
			})
			if _battle_p_acting_slot == 0 and (1 in p_alive_slots):
				_battle_busy = false
				_battle_bind_player_slot(1)
				_battle_menu_tab = "skills"
				AudioManager.blip()
				var next_pwk: Dictionary = GameState.party[_battle_p_slots[1]]
				_battle_log.text = "%s queued %s! Now pick a move for %s (2/2) — Targeting %s!" % [pwk["name"], str(p_def["name"]), next_pwk["name"], _battle_enemy_display_name(_battle_target_idx)]
				_refresh_battle_ui()
				return
			await _battle_resolve_double_round()
			return
		# 2-VS-1 fallback (player only has 1 alive Wildkin)
		_battle_p_queued_actions = [{
			"kind": "move",
			"p_slot": 0,
			"move_slot": p_slot,
			"target_idx": _battle_target_idx,
		}]
		await _battle_resolve_double_round()
		return
	_battle_busy = true

	var e_slot: Dictionary = _battle_pick_enemy_move_slot()
	var e_def := GameState.get_move_def(str(e_slot.get("move_id", "tackle")))

	var p_prio := int(p_def.get("priority", 0))
	var e_prio := int(e_def.get("priority", 0))
	var player_first := true
	if p_prio != e_prio:
		player_first = p_prio > e_prio
	else:
		var p_spd := _effective_battle_speed(pwk, _battle_p_stages)
		var e_spd := _effective_battle_speed(_battle_enemy, _battle_e_stages)
		player_first = (p_spd > e_spd) or (is_equal_approx(p_spd, e_spd) and randf() < 0.55)

	if player_first:
		var ended := await _battle_execute_single_move(true, p_slot)
		if ended or not _battle_active:
			return
		var ended2 := await _battle_execute_single_move(false, e_slot)
		if ended2 or not _battle_active:
			return
	else:
		var ended := await _battle_execute_single_move(false, e_slot)
		if ended or not _battle_active:
			return
		var ended2 := await _battle_execute_single_move(true, p_slot)
		if ended2 or not _battle_active:
			return

	var status_ended := await _battle_end_of_round_status()
	if status_ended or not _battle_active:
		return
	_battle_busy = false
	var cur_pwk: Dictionary = GameState.party[_battle_active_party_idx]
	_battle_log.text = "What will %s do?" % cur_pwk["name"]
	_refresh_battle_ui()

func _battle_resolve_double_round() -> void:
	_battle_busy = true
	_battle_menu_tab = "skills"
	var queued := _battle_p_queued_actions.duplicate(true)
	_battle_p_queued_actions.clear()
	_refresh_battle_ui()

	# 1. Execute any queued Bond Team switches FIRST (just like Pokémon double battles!)
	for qa: Dictionary in queued:
		if not _battle_active:
			return
		if str(qa.get("kind", "")) == "switch":
			var ps: int = int(qa.get("p_slot", 0))
			var new_idx: int = int(qa.get("new_party_idx", 0))
			if new_idx >= 0 and new_idx < GameState.party.size() and int(GameState.party[new_idx]["hp"]) > 0:
				if _battle_is_player_double() and ps < _battle_p_slots.size():
					_battle_p_slots[ps] = new_idx
					if ps == 1:
						_battle_p2_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
						if _battle_player2_sprite != null:
							_battle_player2_sprite.modulate = Color(1, 1, 1, 1)
					else:
						_battle_p_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
						_battle_player_sprite.modulate = Color(1, 1, 1, 1)
					_battle_bind_player_slot(ps)
				else:
					_battle_active_party_idx = new_idx
					_battle_p_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
				GameState.normalize_wildkin(GameState.party[new_idx])
				_battle_log.text = "Go, %s!" % GameState.party[new_idx]["name"]
				_refresh_battle_ui()
				await get_tree().create_timer(0.45).timeout
				if not _battle_active:
					return

	# 2. Build priority + speed turn order for ALL queued Player moves + ALL alive Enemies!
	var actors: Array[Dictionary] = []
	for qa: Dictionary in queued:
		if str(qa.get("kind", "")) != "move":
			continue
		var ps: int = int(qa.get("p_slot", 0))
		var pidx: int = _battle_p_slots[ps] if (_battle_is_player_double() and ps < _battle_p_slots.size()) else _battle_active_party_idx
		if pidx < 0 or pidx >= GameState.party.size() or int(GameState.party[pidx]["hp"]) <= 0:
			continue
		var p_wk: Dictionary = GameState.party[pidx]
		var ms: Dictionary = qa["move_slot"]
		var md := GameState.get_move_def(str(ms.get("move_id", "tackle")))
		actors.append({
			"is_player": true,
			"p_slot": ps,
			"target_idx": int(qa.get("target_idx", _battle_target_idx)),
			"move_slot": ms,
			"prio": int(md.get("priority", 0)),
			"spd": _effective_battle_speed(p_wk, _battle_player_stages_for(ps)) + 0.05 - float(ps) * 0.01,
		})
	for ei: int in _battle_alive_enemy_indices():
		var e_entry: Dictionary = _battle_enemies[ei]
		var e_wk: Dictionary = e_entry["wk"]
		var e_st: Dictionary = e_entry["stages"]
		var es: Dictionary = _battle_pick_enemy_move_slot_for(e_wk)
		var ed := GameState.get_move_def(str(es.get("move_id", "tackle")))
		actors.append({
			"is_player": false,
			"e_slot": ei,
			"move_slot": es,
			"prio": int(ed.get("priority", 0)),
			"spd": _effective_battle_speed(e_wk, e_st) + randf() * 0.04,
		})
	actors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["prio"]) != int(b["prio"]):
			return int(a["prio"]) > int(b["prio"])
		return float(a["spd"]) > float(b["spd"])
	)

	# 3. Execute every living combatant in order!
	for act: Dictionary in actors:
		if not _battle_active:
			return
		var alive_p := _battle_alive_player_slots()
		var alive_e := _battle_alive_enemy_indices()
		if alive_p.is_empty() or alive_e.is_empty():
			return
		if bool(act["is_player"]):
			var ps: int = int(act["p_slot"])
			if not (ps in alive_p):
				continue
			_battle_bind_player_slot(ps)
			var tgt: int = int(act["target_idx"])
			if not (tgt in alive_e):
				tgt = alive_e[0]
			_battle_target_idx = tgt
			_battle_bind_enemy_slot(tgt)
			var ended_p := await _battle_execute_single_move(true, act["move_slot"])
			if ended_p or not _battle_active:
				return
		else:
			var ei: int = int(act["e_slot"])
			if not (ei in alive_e):
				continue
			var chosen_p: int = alive_p[randi() % alive_p.size()]
			_battle_bind_player_slot(chosen_p)
			_battle_bind_enemy_slot(ei)
			var ended_e := await _battle_execute_single_move(false, act["move_slot"])
			if ended_e or not _battle_active:
				return

	# 4. End-of-round status & hazard ticks across all living combatants
	var status_ended_d := await _battle_end_of_round_status()
	if status_ended_d or not _battle_active:
		return

	# 5. Prepare next turn cleanly (default to first alive player slot & living frontmost enemy!)
	var next_e := _battle_first_alive_enemy_idx()
	if next_e >= 0:
		if not (_battle_target_idx in _battle_alive_enemy_indices()):
			_battle_target_idx = next_e
		_battle_bind_enemy_slot(_battle_target_idx)
	var next_ps := _battle_alive_player_slots()
	if not next_ps.is_empty():
		_battle_bind_player_slot(next_ps[0])
	_battle_busy = false
	var cur_pwk_d: Dictionary = GameState.party[_battle_active_party_idx]
	if _battle_is_player_double() and next_ps.size() >= 2:
		_battle_log.text = "Pick a move for %s (1/2) — Targeting %s!" % [cur_pwk_d["name"], _battle_enemy_display_name(_battle_target_idx)]
	else:
		_battle_log.text = "What will %s do? (Targeting %s)" % [cur_pwk_d["name"], _battle_enemy_display_name(_battle_target_idx)]
	_refresh_battle_ui()

func _battle_execute_single_move(is_player: bool, move_slot: Dictionary) -> bool:
	if not _battle_active:
		return true
	var pwk: Dictionary = GameState.party[_battle_active_party_idx]
	var p_stages: Dictionary = _battle_player_stages_for(_battle_p_acting_slot)
	var attacker: Dictionary = pwk if is_player else _battle_enemy
	var defender: Dictionary = _battle_enemy if is_player else pwk
	var atk_stages: Dictionary = p_stages if is_player else _battle_e_stages
	var def_stages: Dictionary = _battle_e_stages if is_player else p_stages
	var enemy_title := _battle_enemy_display_name(_battle_active_e_slot)
	var atk_name := str(pwk["name"]) if is_player else enemy_title
	var def_name := enemy_title if is_player else str(pwk["name"])
	var is_e2 := _battle_is_double and _battle_active_e_slot == 1
	var is_p2 := _battle_is_player_double() and _battle_p_acting_slot == 1

	# Drowsy check (35% wake up, 65% snooze!)
	if str(attacker.get("status", "None")) == "Drowsy":
		if randf() < 0.35:
			attacker["status"] = "None"
			_battle_flash_vfx(not is_player, "WOKE UP!", Color(0.95, 0.90, 0.44))
			_battle_log.text = "%s shook off drowsiness and woke up!" % atk_name
			_refresh_battle_ui()
			await get_tree().create_timer(0.42).timeout
			if not _battle_active: return true
		else:
			_battle_flash_vfx(not is_player, "ZZZ...", Color(0.68, 0.58, 0.98))
			_battle_log.text = "%s is fast asleep and skipped its turn!" % atk_name
			_refresh_battle_ui()
			await get_tree().create_timer(0.58).timeout
			return not _battle_active

	var mid := str(move_slot.get("move_id", "tackle"))
	var m_dict := GameState.get_move_def(mid)
	if int(move_slot.get("uses", 0)) > 0:
		move_slot["uses"] = int(move_slot["uses"]) - 1

	var mv_name := str(m_dict["name"])
	var mv_type := str(m_dict.get("type", "Normal"))
	var mv_cat := str(m_dict.get("category", "Physical"))
	var vfx_type := BattleVfxScript.resolve_move_vfx(mv_name, mv_type, str(m_dict.get("vfx", "")))
	var from_pt := _battle_stage_center(not is_player)
	var to_pt := _battle_stage_center(is_player)

	# --- SUPPORT / STRATEGY MOVES ---
	if mv_cat == "Support":
		var is_self_target := false
		if m_dict.has("stat_change") and typeof(m_dict["stat_change"]) == TYPE_DICTIONARY:
			is_self_target = (str(m_dict["stat_change"].get("target", "target")) == "self")
		var vfx_dest := from_pt if is_self_target else to_pt
		if is_player:
			if is_p2:
				_battle_p2_lunge = 0.55 if not is_self_target else 0.0
			else:
				_battle_p_lunge = 0.55 if not is_self_target else 0.0
		elif is_e2:
			_battle_e2_lunge = 0.55 if not is_self_target else 0.0
		else:
			_battle_e_lunge = 0.55 if not is_self_target else 0.0
		_battle_log.text = "%s used %s!" % [atk_name, mv_name]
		AudioManager.move_cast(vfx_type)
		if _battle_vfx_overlay != null:
			_battle_vfx_overlay.play_move(vfx_type, mv_type, from_pt, vfx_dest, false, 0.58)
		_refresh_battle_ui()
		await get_tree().create_timer(0.32).timeout
		if not _battle_active: return true

		var acc := int(m_dict.get("accuracy", 100))
		if randf() * 100.0 > float(acc):
			_battle_flash_vfx(is_player, "MISS!", Color(0.82, 0.86, 0.94))
			_battle_log.text = "%s used %s — but it missed!" % [atk_name, mv_name]
			_refresh_battle_ui()
			await get_tree().create_timer(0.50).timeout
			return not _battle_active

		var notes: Array[String] = []
		var flash_tags: Array[String] = []
		var flash_on_enemy := (is_player and not is_self_target) or ((not is_player) and is_self_target)

		for sc_key in ["stat_change", "stat_change2"]:
			if m_dict.has(sc_key) and typeof(m_dict[sc_key]) == TYPE_DICTIONARY:
				var sc: Dictionary = m_dict[sc_key]
				var st_stat := str(sc.get("stat", "atk"))
				var delta := int(sc.get("stages", 0))
				var tgt_self := str(sc.get("target", "target")) == "self"
				var target_stages: Dictionary = atk_stages if tgt_self else def_stages
				var who_n := atk_name if tgt_self else def_name
				var def_inst_chk := GameState.get_wildkin_instinct(defender)
				if not tgt_self and delta < 0 and str(def_inst_chk["id"]) == "rootbound":
					notes.append("%s's Rootbound blocked the stat drop!" % def_name)
					continue
				var applied := _apply_stat_stage(target_stages, st_stat, delta)
				var s_lbl := _stat_label_upper(st_stat)
				if applied != 0:
					flash_tags.append("%s %s%d!" % [s_lbl, "+" if applied > 0 else "", applied])
					notes.append("%s's %s %s!" % [who_n, s_lbl, "rose" if applied > 0 else "fell"])
				else:
					notes.append("%s's %s won't go %s!" % [who_n, s_lbl, "higher" if delta > 0 else "lower"])

		# Lingering Field Hazards (e.g., Shard Spikes — persists 3-5 turns even if user faints!)
		if m_dict.has("hazard_effect") and typeof(m_dict["hazard_effect"]) == TYPE_DICTIONARY:
			var hz: Dictionary = m_dict["hazard_effect"]
			var h_turns := randi_range(int(hz.get("min_turns", 3)), int(hz.get("max_turns", 5)))
			var h_obj := {"id": str(hz.get("id", "shard_spikes")), "name": str(hz.get("name", "Shard Spikes")), "turns": h_turns, "tick_pct": float(hz.get("tick_pct", 0.09))}
			if is_player:
				_battle_e_hazard = h_obj
			else:
				_battle_p_hazard = h_obj
			flash_tags.append("%s!" % str(h_obj["name"]).to_upper())
			notes.append("%s scattered across %s's ground!" % [str(h_obj["name"]), def_name])

		# Defensive Thorn Counter-Stance (Spiked Shell)
		var th_turns := int(m_dict.get("thorns_turns", 0))
		if th_turns > 0:
			if is_player:
				_battle_p_thorns_turns = th_turns
			else:
				_battle_e_thorns_turns = th_turns
			flash_tags.append("THORNS!")
			notes.append("%s bristled with sharp thorns!" % atk_name)

		if m_dict.has("status_effect") and typeof(m_dict["status_effect"]) == TYPE_DICTIONARY:
			var se: Dictionary = m_dict["status_effect"]
			var st_name := str(se.get("type", se.get("status", "Drowsy")))
			var st_ch := float(se.get("chance", 1.0))
			var def_inst_s := GameState.get_wildkin_instinct(defender)
			if st_name == "Scorched" and str(def_inst_s["id"]) == "tide_veil":
				notes.append("%s's Tide Veil shrugged off the Scorch!" % def_name)
			elif randf() < st_ch:
				if str(defender.get("status", "None")) == "None":
					defender["status"] = st_name
					var s_turns := randi_range(int(se.get("min_turns", 3)), int(se.get("max_turns", 5)))
					if is_player:
						_battle_e_status_turns = s_turns
					else:
						_battle_p_status_turns = s_turns
					flash_tags.append("%s!" % st_name.to_upper())
					notes.append("%s became %s!" % [def_name, st_name])
				elif st_ch >= 0.99:
					notes.append("%s is already %s!" % [def_name, str(defender["status"])])

		var badge_col := Color(0.45, 0.96, 0.65) if is_self_target else Color(0.98, 0.72, 0.34)
		if not flash_tags.is_empty():
			_battle_flash_vfx(flash_on_enemy, " ".join(flash_tags), badge_col)
		_battle_log.text = "%s used %s! %s" % [atk_name, mv_name, " ".join(notes)]
		_refresh_battle_ui()
		await get_tree().create_timer(0.58).timeout
		return not _battle_active

	# --- PHYSICAL & SPIRIT ATTACKING MOVES ---
	var atk_s := int(atk_stages.get("atk" if mv_cat == "Physical" else "spi", 0))
	var def_s := int(def_stages.get("def" if mv_cat == "Physical" else "res", 0))
	var res := GameState.compute_wildkin_damage(attacker, defender, m_dict, atk_s, def_s, false)

	_battle_log.text = "%s used %s!" % [atk_name, mv_name]
	var cast_elem_col := BattleVfxOverlay.element_color(mv_type)
	var is_contact_charge := (vfx_type in ["tackle", "pounce", "slash", "peck", "ember_dash"])
	if is_contact_charge:
		var c_dur := 0.68 if vfx_type in ["pounce", "ember_dash"] else 0.74
		if is_player:
			if is_p2:
				_battle_p2_charge_dur = c_dur
				_battle_p2_charge_t = c_dur
				_battle_p2_charge_style = vfx_type
				_battle_p2_cast_col = cast_elem_col
				if _battle_player2_stage != null: _battle_player2_stage.z_index = 4
			else:
				_battle_p_charge_dur = c_dur
				_battle_p_charge_t = c_dur
				_battle_p_charge_style = vfx_type
				_battle_p_cast_col = cast_elem_col
				if _battle_player_stage != null: _battle_player_stage.z_index = 4
			if _battle_enemy_stage != null: _battle_enemy_stage.z_index = 2 if _battle_is_double else 1
			if _battle_enemy2_stage != null: _battle_enemy2_stage.z_index = 1
		elif is_e2:
			_battle_e2_charge_dur = c_dur
			_battle_e2_charge_t = c_dur
			_battle_e2_charge_style = vfx_type
			_battle_e2_cast_col = cast_elem_col
			if _battle_enemy2_stage != null: _battle_enemy2_stage.z_index = 4
			if _battle_player_stage != null: _battle_player_stage.z_index = 2 if _battle_is_player_double() else 1
		else:
			_battle_e_charge_dur = c_dur
			_battle_e_charge_t = c_dur
			_battle_e_charge_style = vfx_type
			_battle_e_cast_col = cast_elem_col
			if _battle_enemy_stage != null: _battle_enemy_stage.z_index = 4
			if _battle_player_stage != null: _battle_player_stage.z_index = 2 if _battle_is_player_double() else 1
		AudioManager.move_cast(vfx_type)
		if _battle_vfx_overlay != null:
			_battle_vfx_overlay.play_move(vfx_type, mv_type, from_pt, to_pt, false, c_dur)
		_refresh_battle_ui()
		# Wait until the exact millisecond the charging body slams into the defender (50% of charge)!
		await get_tree().create_timer(c_dur * 0.50).timeout
		if not _battle_active: return true
	else:
		if is_player:
			if is_p2:
				_battle_p2_lunge = 1.0
				_battle_p2_cast_col = cast_elem_col
			else:
				_battle_p_lunge = 1.0
				_battle_p_cast_col = cast_elem_col
		elif is_e2:
			_battle_e2_lunge = 1.0
			_battle_e2_cast_col = cast_elem_col
		else:
			_battle_e_lunge = 1.0
			_battle_e_cast_col = cast_elem_col
		AudioManager.move_cast(vfx_type)
		if _battle_vfx_overlay != null:
			_battle_vfx_overlay.play_move(vfx_type, mv_type, from_pt, to_pt, false, 0.64)
		_refresh_battle_ui()
		await get_tree().create_timer(0.28).timeout
		if not _battle_active: return true

	if bool(res["missed"]):
		_battle_flash_vfx(is_player, "MISS!", Color(0.82, 0.86, 0.94))
		_battle_log.text = "%s used %s — but it missed!" % [atk_name, mv_name]
		_refresh_battle_ui()
		await get_tree().create_timer(0.50).timeout
		return not _battle_active

	var dmg := int(res["damage"])
	# Kindling Hearth Warmth: Ironbark Forgefire Guard (+6% DEF/RES reduces incoming damage cleanly!)
	if not is_player and dmg > 1:
		var def_b := GameState.get_hearth_buff_bonus("battle_def")
		if def_b > 0.0:
			dmg = maxi(1, int(round(float(dmg) * (1.0 - def_b))))
	var eff := float(res["effectiveness"])
	var is_crit := bool(res["is_crit"])

	defender["hp"] = maxi(0, int(defender["hp"]) - dmg)
	if _battle_vfx_overlay != null:
		_battle_vfx_overlay.trigger_impact_burst(to_pt, mv_type, vfx_type, is_crit, eff > 1.1)
	if is_player:
		if is_e2:
			_battle_e2_hit = 1.0
		else:
			_battle_e_hit = 1.0
		_battle_shake_t = 0.34 if (eff > 1.1 or is_crit) else 0.16
		_battle_shake_amp = 13.0 if (eff > 1.1 or is_crit) else 6.0
	else:
		if is_p2:
			_battle_p2_hit = 1.0
		else:
			_battle_p_hit = 1.0
		_battle_shake_t = 0.30 if (eff > 1.1 or is_crit) else 0.14
		_battle_shake_amp = 11.0 if (eff > 1.1 or is_crit) else 5.5

	AudioManager.hit(eff > 1.1 or is_crit, vfx_type)
	var vfx_txt := "-%d SUPER!" % dmg if eff > 1.1 else ("-%d CRIT!" % dmg if is_crit else "-%d" % dmg)
	var ec := _elem_colors(mv_type)
	_battle_flash_vfx(is_player, vfx_txt, ec["border"])
	var eff_msg := " It's super effective!" if eff > 1.1 else (" Not very effective..." if eff < 0.9 else "")
	var crit_msg := " Critical strike!" if is_crit else ""
	var extra_msgs: Array[String] = []

	# Drain moves (Vital Sap, Solara Blossom Burst, Nautilus Sanctuary)
	var drain_frac := maxf(float(m_dict.get("drain_fraction", 0.0)), float(m_dict.get("drain_pct", 0.0)))
	if drain_frac > 0.0 and dmg > 0 and int(attacker["hp"]) > 0:
		var heal_amt := maxi(1, int(round(float(dmg) * drain_frac)))
		var before_a := int(attacker["hp"])
		attacker["hp"] = mini(int(attacker["max_hp"]), before_a + heal_amt)
		var gained_a := int(attacker["hp"]) - before_a
		if gained_a > 0:
			AudioManager.heal()
			_battle_flash_vfx(not is_player, "+%d HP" % gained_a, Color(0.36, 0.96, 0.56))
			extra_msgs.append("%s drained +%d HP!" % [atk_name, gained_a])

	# Contact Bond Instincts & Spiked Shell Thorns on Physical Hits!
	if mv_cat == "Physical" and dmg > 0 and int(attacker["hp"]) > 0:
		var def_inst := GameState.get_wildkin_instinct(defender)
		var def_iid := str(def_inst["id"])
		var def_awk := bool(def_inst["awakened"])
		var def_thorns := _battle_e_thorns_turns if is_player else _battle_p_thorns_turns
		var recoil_frac := 0.0
		if def_iid == "crag_shell":
			recoil_frac += (0.125 if def_awk else 0.10)
		if def_thorns > 0:
			recoil_frac += 0.125
		if recoil_frac > 0.0:
			var thorn_dmg := maxi(1, int(round(float(int(attacker["max_hp"])) * recoil_frac)))
			attacker["hp"] = maxi(0, int(attacker["hp"]) - thorn_dmg)
			_battle_flash_vfx(not is_player, "-%d THORNS!" % thorn_dmg, Color(0.98, 0.70, 0.28))
			extra_msgs.append("%s took %d thorn recoil!" % [atk_name, thorn_dmg])
		elif def_iid == "ember_heart" and str(attacker.get("status", "None")) == "None" and int(defender["hp"]) > 0:
			var atk_inst := GameState.get_wildkin_instinct(attacker)
			if str(atk_inst["id"]) != "tide_veil" and randf() < (0.25 if def_awk else 0.15):
				attacker["status"] = "Scorched"
				if is_player:
					_battle_p_status_turns = randi_range(3, 5)
				else:
					_battle_e_status_turns = randi_range(3, 5)
				extra_msgs.append("%s was Scorched by Ember Heart!" % atk_name)

	# Secondary stat drop / status proc (e.g. Ember Bite Scorch, Coral Vortex SPD-1)
	if int(defender["hp"]) > 0:
		if m_dict.has("stat_change") and typeof(m_dict["stat_change"]) == TYPE_DICTIONARY:
			var sc: Dictionary = m_dict["stat_change"]
			if randf() < float(sc.get("chance", 1.0)):
				var tgt_self := str(sc.get("target", "target")) == "self"
				var st_stat := str(sc.get("stat", "spd"))
				var d := int(sc.get("stages", -1))
				var def_inst_sc := GameState.get_wildkin_instinct(defender)
				if not tgt_self and d < 0 and str(def_inst_sc["id"]) == "rootbound":
					extra_msgs.append("%s's Rootbound blocked the drop!" % def_name)
				else:
					var applied := _apply_stat_stage(atk_stages if tgt_self else def_stages, st_stat, d)
					if applied != 0:
						extra_msgs.append("%s's %s %s!" % [atk_name if tgt_self else def_name, _stat_label_upper(st_stat), "rose" if applied > 0 else "fell"])
		if m_dict.has("status_effect") and typeof(m_dict["status_effect"]) == TYPE_DICTIONARY:
			var se: Dictionary = m_dict["status_effect"]
			if str(defender.get("status", "None")) == "None" and randf() < float(se.get("chance", 0.15)):
				var st_name := str(se.get("type", se.get("status", "Scorched")))
				var def_inst_st := GameState.get_wildkin_instinct(defender)
				if not (st_name == "Scorched" and str(def_inst_st["id"]) == "tide_veil"):
					defender["status"] = st_name
					var s_t := randi_range(int(se.get("min_turns", 3)), int(se.get("max_turns", 5)))
					if is_player:
						_battle_e_status_turns = s_t
					else:
						_battle_p_status_turns = s_t
					extra_msgs.append("%s was %s!" % [def_name, st_name])

	_battle_log.text = "%s dealt %d damage!%s%s%s" % [mv_name, dmg, eff_msg, crit_msg, (" " + " ".join(extra_msgs)) if not extra_msgs.is_empty() else ""]

	# Auto-eat held battle snack or berry if player's HP drops to <= 50% (FREE!)
	if not is_player:
		var held: String = str(pwk.get("held_item", ""))
		if int(pwk["hp"]) > 0 and float(pwk["hp"]) <= float(pwk["max_hp"]) * 0.5 and not held.is_empty() and GameState.ITEMS_DB.has(held):
			var heal_amt := int(GameState.ITEMS_DB[held].get("heal", 18))
			var before_h := int(pwk["hp"])
			pwk["hp"] = mini(int(pwk["max_hp"]), before_h + heal_amt)
			var gained_h := int(pwk["hp"]) - before_h
			pwk["held_item"] = ""
			AudioManager.heal()
			_battle_flash_vfx(false, "+%d HP (HELD!)" % gained_h, Color(0.36, 0.98, 0.62))
			_battle_log.text += " ★ %s ate its held %s (+%d HP)!" % [pwk["name"], GameState.ITEMS_DB[held]["name"], gained_h]
			GameState.save_game()

	_battle_sync_back_enemy_slot(_battle_active_e_slot)
	_refresh_battle_ui()
	await get_tree().create_timer(0.55).timeout
	if not _battle_active: return true

	if int(_battle_enemy["hp"]) <= 0:
		return await _battle_handle_enemy_faint_or_victory(_battle_active_e_slot)
	if int(pwk["hp"]) <= 0:
		return await _battle_handle_player_faint()
	return false

func _battle_handle_enemy_faint_or_victory(slot_idx: int) -> bool:
	if not _battle_is_double or _battle_enemies.size() < 2:
		await _battle_handle_victory()
		return true
	_battle_bind_enemy_slot(slot_idx)
	var entry: Dictionary = _battle_enemies[slot_idx]
	entry["fainted"] = true
	var fainted_wk: Dictionary = entry["wk"]
	var fainted_title := _battle_enemy_display_name(slot_idx)
	var faint_sp: TextureRect = _battle_enemy2_sprite if slot_idx == 1 else _battle_enemy_sprite
	var remaining := _battle_alive_enemy_indices()
	if not remaining.is_empty():
		var pwk: Dictionary = GameState.party[_battle_active_party_idx]
		AudioManager.faint()
		if faint_sp != null:
			var ftw := create_tween().set_parallel(true)
			ftw.tween_property(faint_sp, "modulate", Color(0.45, 0.45, 0.50, 0.0), 0.48)
			ftw.tween_property(faint_sp, "scale", faint_sp.scale * Vector2(0.82, 0.38), 0.48)
		_battle_flash_vfx(true, "FAINTED!", Color(1.0, 0.36, 0.36))
		var ko_xp := GameState.calc_wildkin_battle_xp(str(fainted_wk["species_id"]), int(fainted_wk["level"]), true)
		entry["xp_awarded"] = true
		var ko_res: Dictionary = GameState.gain_wildkin_xp(pwk, ko_xp)
		GameState.save_game()
		var next_slot: int = remaining[0]
		_battle_target_idx = next_slot
		_battle_bind_enemy_slot(next_slot)
		var lvl_txt := ""
		if bool(ko_res.get("leveled", false)):
			AudioManager.level_up()
			_battle_flash_vfx(false, "LEVEL %d!" % int(pwk["level"]), Color(1.0, 0.88, 0.30))
			lvl_txt = " ★ %s reached Lv.%d!" % [pwk["name"], int(pwk["level"])]
		_battle_log.text = "%s fainted! (+%d XP)%s Shifting focus to %s!" % [fainted_title, ko_xp, lvl_txt, _battle_enemy_display_name(next_slot)]
		_refresh_battle_ui()
		await get_tree().create_timer(0.75).timeout
		return not _battle_active
	# All enemies defeated -> full Victory celebration!
	await _battle_handle_victory()
	return true

func _battle_end_of_round_status() -> bool:
	if not _battle_active:
		return true
	_battle_turn_num += 1
	if _battle_p_thorns_turns > 0:
		_battle_p_thorns_turns -= 1
	if _battle_is_double:
		for e_ent: Dictionary in _battle_enemies:
			var tt := int(e_ent.get("thorns_turns", 0))
			if tt > 0:
				e_ent["thorns_turns"] = tt - 1
	elif _battle_e_thorns_turns > 0:
		_battle_e_thorns_turns -= 1
	var pwk: Dictionary = GameState.party[_battle_active_party_idx]
	var checks: Array[Dictionary] = [{"is_enemy": false, "slot": -1}]
	if _battle_is_double:
		for ei: int in _battle_alive_enemy_indices():
			checks.append({"is_enemy": true, "slot": ei})
	else:
		checks.append({"is_enemy": true, "slot": 0})
	for chk: Dictionary in checks:
		var is_enemy: bool = bool(chk["is_enemy"])
		var eslot: int = int(chk["slot"])
		if is_enemy and _battle_is_double:
			_battle_bind_enemy_slot(eslot)
		var wk: Dictionary = _battle_enemy if is_enemy else pwk
		if int(wk["hp"]) <= 0:
			continue
		# 1. Multi-Turn Status DoTs (Scorched, Toxified, Poisoned)
		var st := str(wk.get("status", "None"))
		if st == "Scorched" or st == "Toxified" or st == "Poisoned":
			var chip := maxi(1, int(floor(float(int(wk["max_hp"])) / 10.0)))
			wk["hp"] = maxi(0, int(wk["hp"]) - chip)
			var tag := "-%d BURN!" % chip if st == "Scorched" else ("-%d POISON!" % chip if st == "Poisoned" else "-%d TOXIN!" % chip)
			var col := Color(1.0, 0.45, 0.16) if st == "Scorched" else Color(0.70, 0.36, 0.96)
			_battle_flash_vfx(is_enemy, tag, col)
			_battle_log.text = "%s took %d damage from %s!" % [wk["name"], chip, st]
			var w_inst := GameState.get_wildkin_instinct(wk)
			var dec := 2 if (str(w_inst["id"]) == "primal_grit" and bool(w_inst["awakened"])) else 1
			if is_enemy:
				_battle_e_status_turns -= dec
				if _battle_e_status_turns <= 0 and st == "Poisoned":
					wk["status"] = "None"
					_battle_log.text += " The poison wore off!"
				_battle_sync_back_enemy_slot(eslot)
			else:
				_battle_p_status_turns -= dec
				if _battle_p_status_turns <= 0 and st == "Poisoned":
					wk["status"] = "None"
					_battle_log.text += " The poison wore off!"
			_refresh_battle_ui()
			await get_tree().create_timer(0.45).timeout
			if not _battle_active: return true
			if is_enemy and int(wk["hp"]) <= 0:
				var ended_s := await _battle_handle_enemy_faint_or_victory(eslot)
				if ended_s:
					return true
			if int(pwk["hp"]) <= 0:
				return await _battle_handle_player_faint()

		# 2. Lingering Field Traps / Hazards (Shard Spikes — persists even after user faints!)
		var hz: Dictionary = _battle_e_hazard if is_enemy else _battle_p_hazard
		if not hz.is_empty() and int(wk["hp"]) > 0:
			var h_chip := maxi(1, int(round(float(int(wk["max_hp"])) * float(hz.get("tick_pct", 0.09)))))
			wk["hp"] = maxi(0, int(wk["hp"]) - h_chip)
			hz["turns"] = int(hz.get("turns", 1)) - 1
			_battle_flash_vfx(is_enemy, "-%d SPIKES!" % h_chip, Color(0.86, 0.72, 0.44))
			_battle_log.text = "%s was cut by %s for %d damage!" % [wk["name"], str(hz.get("name", "Shard Spikes")), h_chip]
			if int(hz["turns"]) <= 0:
				if is_enemy: _battle_e_hazard.clear()
				else: _battle_p_hazard.clear()
				_battle_log.text += " The spikes crumbled away."
			_refresh_battle_ui()
			await get_tree().create_timer(0.45).timeout
			if not _battle_active: return true
			if is_enemy and int(wk["hp"]) <= 0:
				var ended_h := await _battle_handle_enemy_faint_or_victory(eslot)
				if ended_h:
					return true
			if int(pwk["hp"]) <= 0:
				return await _battle_handle_player_faint()
	return false

func _battle_handle_player_faint() -> bool:
	var pwk: Dictionary = GameState.party[_battle_active_party_idx]
	AudioManager.faint()
	if _battle_is_player_double():
		var f_slot := _battle_p_acting_slot
		var f_sp: TextureRect = _battle_player2_sprite if f_slot == 1 else _battle_player_sprite
		# Look for an alive bench Wildkin NOT already on the field!
		var bench_idx := -1
		for i in range(GameState.party.size()):
			if int(GameState.party[i]["hp"]) > 0 and not (i in _battle_p_slots):
				bench_idx = i
				break
		if bench_idx >= 0:
			_battle_p_slots[f_slot] = bench_idx
			GameState.normalize_wildkin(GameState.party[bench_idx])
			if f_slot == 1:
				_battle_p2_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
			else:
				_battle_p_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
			_battle_bind_player_slot(f_slot)
			if f_sp != null:
				f_sp.modulate = Color(1, 1, 1, 1)
			_battle_log.text = "%s fainted! Go, %s!" % [pwk["name"], GameState.party[bench_idx]["name"]]
			_refresh_battle_ui()
			await get_tree().create_timer(0.55).timeout
			return not _battle_active
		# No bench left — fade out this fainted slot and check if partner is still standing!
		if f_sp != null:
			var ftw := create_tween().set_parallel(true)
			ftw.tween_property(f_sp, "modulate", Color(0.45, 0.45, 0.50, 0.0), 0.42)
		var rem_p := _battle_alive_player_slots()
		if not rem_p.is_empty():
			_battle_bind_player_slot(rem_p[0])
			_battle_log.text = "%s fainted! %s holds the line!" % [pwk["name"], GameState.party[_battle_p_slots[rem_p[0]]]["name"]]
			_refresh_battle_ui()
			await get_tree().create_timer(0.55).timeout
			return not _battle_active
		GameState.heal_party_full()
		var finish_cb_d := _battle_on_complete
		_battle_on_complete = Callable()
		close_all_modals()
		if finish_cb_d.is_valid():
			finish_cb_d.call(false)
		else:
			show_toast("Your Wildkin fainted! Returned safely to Sanctuary Lodge and restored to full health.")
		return true
	var next_alive := -1
	for i in range(GameState.party.size()):
		if int(GameState.party[i]["hp"]) > 0:
			next_alive = i
			break
	if next_alive >= 0:
		_battle_active_party_idx = next_alive
		GameState.normalize_wildkin(GameState.party[next_alive])
		_battle_p_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
		_battle_log.text = "%s fainted! Go, %s!" % [pwk["name"], GameState.party[next_alive]["name"]]
		_battle_busy = false
		_refresh_battle_ui()
		return true
	GameState.heal_party_full()
	var finish_cb := _battle_on_complete
	_battle_on_complete = Callable()
	close_all_modals()
	if finish_cb.is_valid():
		finish_cb.call(false)
	else:
		show_toast("%s fainted! Returned safely to Sanctuary Lodge and restored to full health." % pwk["name"])
	return true

func _battle_handle_victory() -> void:
	var pwk: Dictionary = GameState.party[_battle_active_party_idx]
	AudioManager.faint()
	var faint_sp: TextureRect = _battle_enemy2_sprite if (_battle_is_double and _battle_active_e_slot == 1 and _battle_enemy2_sprite != null) else _battle_enemy_sprite
	var ftw := create_tween().set_parallel(true)
	ftw.tween_property(faint_sp, "modulate", Color(0.45, 0.45, 0.50, 0.0), 0.52)
	ftw.tween_property(faint_sp, "scale", faint_sp.scale * Vector2(0.82, 0.38), 0.52)
	var enemy_title := _battle_enemy_display_name(_battle_active_e_slot)
	_battle_log.text = "%s fainted!" % enemy_title
	_battle_flash_vfx(true, "FAINTED!", Color(1.0, 0.36, 0.36))
	await get_tree().create_timer(0.70).timeout
	if not _battle_active: return

	var xp_gain := GameState.calc_wildkin_battle_xp(str(_battle_enemy["species_id"]), int(_battle_enemy["level"]), _battle_is_trainer)
	# Multi-Wildkin Sequential Trainer Team (ONLY when NOT simultaneous double battle!)
	if (not _battle_is_double) and _battle_is_trainer and _battle_trainer_team.size() > 1 and (_battle_trainer_team_idx + 1) < _battle_trainer_team.size():
		var mid_xp_res: Dictionary = GameState.gain_wildkin_xp(pwk, xp_gain)
		GameState.save_game()
		_refresh_battle_ui()
		if bool(mid_xp_res.get("leveled", false)):
			AudioManager.level_up()
			_battle_log.text = "%s gained +%d XP and reached Lv.%d!" % [pwk["name"], xp_gain, int(pwk["level"])]
			_battle_mid_trainer_resume = true
			_show_battle_levelup_card(pwk, mid_xp_res, xp_gain, 0)
			return
		_battle_send_next_trainer_wildkin(pwk, xp_gain)
		return
	var gold_gain := GameState.calc_battle_gold_reward(int(_battle_enemy["level"]), _battle_is_trainer, _battle_reward_gold) + _battle_bonus_gold
	_battle_bonus_gold = 0
	GameState.gold += gold_gain
	# Kindling Hearth Warmth: Cedar Hearth (+8% post-battle recovery for surviving party Wildkin!)
	var pb_heal := GameState.get_hearth_buff_bonus("post_battle_heal")
	if pb_heal > 0.0:
		for hwk in GameState.party:
			if int(hwk.get("hp", 0)) > 0 and int(hwk.get("hp", 0)) < int(hwk.get("max_hp", 20)):
				hwk["hp"] = mini(int(hwk["max_hp"]), int(hwk["hp"]) + maxi(2, int(round(float(hwk["max_hp"]) * pb_heal))))
	var xp_res: Dictionary = GameState.gain_wildkin_xp(pwk, xp_gain)
	# Rare Wildkin Victory Book Drop (1 in 200 Orin's quest tome / 1 in 100 rare world book — drops on ground for 30m if Bag is full!)
	var battle_book_msg := ""
	if not _battle_is_trainer:
		var b_book := GameState.roll_world_book_drop("battle")
		if not b_book.is_empty():
			var bb_title := str(GameState.BOOKS_DB.get(b_book, {}).get("title", "Rare Tome"))
			if GameState.can_add_item(b_book, 1):
				GameState.add_item(b_book, 1)
				GameState.unlock_book(b_book)
				battle_book_msg = " ★ Rare Book Found: \"%s\" tucked into your Bag!" % bb_title
			else:
				var p_drop := Vector2(_local_player.global_position.x, _local_player.global_position.z) if (_local_player != null and is_instance_valid(_local_player)) else Vector2.ZERO
				GameState.add_ground_book_drop(b_book, GameState.current_zone_id, p_drop + Vector2(0.8, 0.6))
				battle_book_msg = " ★ Rare Book Dropped: \"%s\" is waiting on the ground (30m — Bag full)!" % bb_title
	GameState.save_game()
	_refresh_battle_ui()

	if bool(xp_res["leveled"]):
		AudioManager.level_up()
		_battle_mid_trainer_resume = false
		_show_battle_levelup_card(pwk, xp_res, xp_gain, gold_gain)
		if not battle_book_msg.is_empty():
			show_toast(battle_book_msg.strip_edges())
	elif not GameState.get_pending_evolution(pwk).is_empty():
		# If the Wildkin crossed its evolution threshold earlier mid-battle, trigger the Evolution Ceremony right on victory!
		_battle_mid_trainer_resume = false
		_show_battle_evolution_ceremony(pwk, GameState.get_pending_evolution(pwk), xp_gain, gold_gain)
		if not battle_book_msg.is_empty():
			show_toast(battle_book_msg.strip_edges())
	else:
		_battle_log.text = (("Victory over %s! %s gained +%d XP and +%d Gold!" % [_battle_trainer_name, pwk["name"], xp_gain, gold_gain]) if _battle_is_trainer else ("Victory! %s gained +%d XP and +%d Gold!" % [pwk["name"], xp_gain, gold_gain])) + battle_book_msg
		await get_tree().create_timer(1.25 if not battle_book_msg.is_empty() else 0.95).timeout
		if not _battle_active: return
		var finish_cb := _battle_on_complete
		_battle_on_complete = Callable()
		close_all_modals()
		if finish_cb.is_valid():
			finish_cb.call(true)
		else:
			show_toast(("Victory! +%d XP, +%d Gold!" % [xp_gain, gold_gain]) + battle_book_msg)

func _battle_send_next_trainer_wildkin(pwk: Dictionary, xp_gain: int) -> void:
	_battle_trainer_team_idx += 1
	var next_spec: Dictionary = _battle_trainer_team[_battle_trainer_team_idx]
	var next_sp := str(next_spec.get("species_id", next_spec.get("species", "pipmouse")))
	_battle_enemy = GameState.create_wildkin(next_sp, int(next_spec.get("level", 3)), 0)
	_battle_e_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
	_battle_e_status_turns = 0
	_battle_e_thorns_turns = 0
	_battle_enemy_sprite.modulate = Color(1, 1, 1, 1)
	_battle_enemy_sprite.scale = Vector2.ONE
	_battle_log.text = "%s gained +%d XP! %s sent out %s (Lv.%d)!" % [pwk["name"], xp_gain, _battle_trainer_name, _battle_enemy["name"], int(_battle_enemy["level"])]
	GameState.save_game()
	_battle_busy = false
	_refresh_battle_ui()

func _finish_battle_victory_popup(pwk: Dictionary, xp_g: int, gold_g: int) -> void:
	if _battle_mid_trainer_resume:
		_battle_mid_trainer_resume = false
		_battle_lvl_popup.visible = false
		_battle_send_next_trainer_wildkin(pwk, xp_g)
		return
	# Before closing battle, check if this Wildkin reached its evolution level!
	var pending_evo := GameState.get_pending_evolution(pwk)
	if not pending_evo.is_empty():
		_show_battle_evolution_ceremony(pwk, pending_evo, xp_g, gold_g)
		return
	_battle_lvl_popup.visible = false
	var finish_cb := _battle_on_complete
	_battle_on_complete = Callable()
	close_all_modals()
	if finish_cb.is_valid():
		finish_cb.call(true)
	else:
		show_toast("%s reached Lv.%d! (+%d XP, +%d Gold)" % [pwk["name"], int(pwk["level"]), xp_g, gold_g])

func _show_battle_evolution_ceremony(pwk: Dictionary, evo_preview: Dictionary, xp_g: int, gold_g: int) -> void:
	for c in _battle_lvl_body.get_children():
		c.queue_free()
	var from_id := str(evo_preview["from_id"])
	var from_name := str(pwk.get("name", evo_preview["from_name"]))
	var to_id := str(evo_preview["to_id"])
	var to_sp: Dictionary = GameState.SPECIES_DB[to_id]
	var from_tex := GameState.load_crisp_tex(str(GameState.SPECIES_DB[from_id]["sprite"]))
	var to_tex := GameState.load_crisp_tex(str(to_sp["sprite"]))

	var hdr := Label.new()
	hdr.text = "✦  WHAT?! %s IS EVOLVING!  ✦" % from_name.to_upper()
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36))
	_battle_lvl_body.add_child(hdr)

	var stage_box := CenterContainer.new()
	stage_box.custom_minimum_size = Vector2(360, 176)
	_battle_lvl_body.add_child(stage_box)

	var evo_sprite := TextureRect.new()
	evo_sprite.custom_minimum_size = Vector2(164, 164)
	evo_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	evo_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	evo_sprite.pivot_offset = Vector2(82, 82)
	evo_sprite.texture = from_tex
	stage_box.add_child(evo_sprite)

	var sub := Label.new()
	sub.text = "Radiant Aether light envelops %s..." % from_name
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	_battle_lvl_body.add_child(sub)

	_battle_lvl_popup.visible = true

	# Rhythmic Aether pulse animation (3 glowing silhouette flashes -> dramatic morph into Stage 2/3!)
	for pulse_i in range(3):
		if not is_instance_valid(evo_sprite) or not _battle_active:
			return
		AudioManager.evolve_pulse()
		var tw := create_tween()
		tw.tween_property(evo_sprite, "modulate", Color(2.6, 2.6, 2.9, 1.0), 0.16)
		tw.parallel().tween_property(evo_sprite, "scale", Vector2(1.16, 1.16), 0.16)
		tw.tween_property(evo_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.16)
		tw.parallel().tween_property(evo_sprite, "scale", Vector2(0.96, 0.96), 0.16)
		await tw.finished

	if not is_instance_valid(evo_sprite) or not _battle_active:
		return

	# Commit permanent evolution in GameState (updates species_id, name, type, stats, saves to disk!)
	var evo_res: Dictionary = GameState.evolve_wildkin(pwk)
	_refresh_battle_ui()

	# Flash transform into the newly evolved sprite!
	var flash_tw := create_tween()
	flash_tw.tween_property(evo_sprite, "modulate", Color(3.2, 3.0, 2.4, 1.0), 0.14)
	flash_tw.parallel().tween_property(evo_sprite, "scale", Vector2(1.26, 1.26), 0.14)
	await flash_tw.finished
	if not is_instance_valid(evo_sprite) or not _battle_active:
		return

	evo_sprite.texture = to_tex
	AudioManager.evolve_fanfare()
	if _battle_vfx_overlay != null:
		_battle_vfx_overlay.play_move("aether_nova", str(to_sp["type"]), _battle_player_sprite.global_position + Vector2(110, 90), _battle_player_sprite.global_position + Vector2(110, 90), true, 0.75)

	var reveal_tw := create_tween()
	reveal_tw.tween_property(evo_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.34)
	reveal_tw.parallel().tween_property(evo_sprite, "scale", Vector2(1.04, 1.04), 0.34)
	await reveal_tw.finished
	if not is_instance_valid(hdr) or not _battle_active:
		return

	var new_sp_name := str(evo_res.get("new_species_name", to_sp["name"]))
	var os: Dictionary = evo_res.get("old_stats", {})
	var ns: Dictionary = evo_res.get("new_stats", {})
	var learned: Array = evo_res.get("learned_moves", [])
	var pending: Array = evo_res.get("pending_move_ids", [])

	hdr.text = "★  CONGRATULATIONS!  ★"
	sub.text = "%s evolved into %s (%s)!" % [from_name, new_sp_name, str(to_sp["type"])]
	sub.add_theme_color_override("font_color", Color(0.54, 1.0, 0.78))

	var stats := Label.new()
	stats.text = "HP: %d (+%d)  •  ATK: %d (+%d)  •  DEF: %d (+%d)\nSPI: %d (+%d)  •  RES: %d (+%d)  •  SPD: %d (+%d)" % [
		int(ns.get("hp", 0)), int(ns.get("hp", 0)) - int(os.get("hp", 0)),
		int(ns.get("atk", 0)), int(ns.get("atk", 0)) - int(os.get("atk", 0)),
		int(ns.get("def", 0)), int(ns.get("def", 0)) - int(os.get("def", 0)),
		int(ns.get("spi", 0)), int(ns.get("spi", 0)) - int(os.get("spi", 0)),
		int(ns.get("res", 0)), int(ns.get("res", 0)) - int(os.get("res", 0)),
		int(ns.get("spd", 0)), int(ns.get("spd", 0)) - int(os.get("spd", 0)),
	]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 12)
	stats.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	_battle_lvl_body.add_child(stats)

	if not learned.is_empty():
		var lrn := Label.new()
		lrn.text = "★ Evolution Move Learned: %s!" % ", ".join(learned)
		lrn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lrn.add_theme_font_size_override("font_size", 13)
		lrn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
		_battle_lvl_body.add_child(lrn)

	var ok_lbl := "Choose Evolution Move →" if not pending.is_empty() else "Continue →"
	var ok_b := _make_btn(ok_lbl, Color(0.16, 0.44, 0.26))
	ok_b.pressed.connect(func():
		if not pending.is_empty():
			var q: Array[String] = []
			for pid in pending:
				q.append(str(pid))
			_show_battle_move_learn_modal(pwk, q, xp_g, gold_g)
		else:
			_finish_battle_victory_popup(pwk, xp_g, gold_g)
	)
	_battle_lvl_body.add_child(ok_b)

func _show_battle_levelup_card(pwk: Dictionary, xp_res: Dictionary, xp_g: int, gold_g: int) -> void:
	for c in _battle_lvl_body.get_children():
		c.queue_free()
	var old_lv := int(xp_res["old_level"])
	var os: Dictionary = xp_res["old_stats"]
	var ns: Dictionary = xp_res["new_stats"]
	var learned: Array = xp_res.get("learned_moves", [])
	var learned_ids: Array = xp_res.get("learned_move_ids", [])
	var pending: Array = xp_res.get("pending_move_ids", [])

	var hdr := Label.new()
	hdr.text = "★  LEVEL UP!  ★"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 18)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	_battle_lvl_body.add_child(hdr)

	var sub := Label.new()
	sub.text = "%s grew from Lv.%d → Lv.%d!" % [pwk["name"], old_lv, int(pwk["level"])]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.86, 1.0, 0.90))
	_battle_lvl_body.add_child(sub)

	var stats := Label.new()
	stats.text = "HP: %d (+%d)  •  ATK: %d (+%d)  •  DEF: %d (+%d)\nSPI: %d (+%d)  •  RES: %d (+%d)  •  SPD: %d (+%d)" % [
		int(ns["hp"]), int(ns["hp"]) - int(os["hp"]),
		int(ns["atk"]), int(ns["atk"]) - int(os["atk"]),
		int(ns["def"]), int(ns["def"]) - int(os["def"]),
		int(ns["spi"]), int(ns["spi"]) - int(os["spi"]),
		int(ns["res"]), int(ns["res"]) - int(os["res"]),
		int(ns["spd"]), int(ns["spd"]) - int(os["spd"]),
	]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 12)
	stats.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	_battle_lvl_body.add_child(stats)

	if not learned.is_empty():
		var lrn := Label.new()
		lrn.text = "★ Learned: %s!" % ", ".join(learned)
		lrn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lrn.add_theme_font_size_override("font_size", 13)
		lrn.add_theme_color_override("font_color", Color(0.45, 0.96, 0.72))
		_battle_lvl_body.add_child(lrn)

	var has_new_moves := (not learned_ids.is_empty() or not learned.is_empty())
	var cont_lbl := ("Continue Battle (+%d XP) →" % xp_g) if _battle_mid_trainer_resume else ("Continue (+%d XP, +%d Gold)" % [xp_g, gold_g])
	var ok_lbl := "★ New Move Learned! →" if has_new_moves else ("★ Choose New Move! →" if not pending.is_empty() else ("✦ Continue — Evolving! →" if (not _battle_mid_trainer_resume and bool(xp_res.get("can_evolve", false))) else cont_lbl))
	var ok_b := _make_btn(ok_lbl, Color(0.56, 0.34, 0.10) if (has_new_moves or not pending.is_empty()) else Color(0.16, 0.44, 0.26), Color(1.0, 0.86, 0.36) if (has_new_moves or not pending.is_empty()) else Color(0.46, 0.88, 0.56))
	ok_b.pressed.connect(func():
		var pq: Array[String] = []
		for pid in pending:
			pq.append(str(pid))
		if not learned_ids.is_empty():
			var lq: Array[String] = []
			for lid in learned_ids:
				lq.append(str(lid))
			_show_battle_new_move_celebration(pwk, lq, pq, xp_g, gold_g)
		elif not pq.is_empty():
			_show_battle_move_learn_modal(pwk, pq, xp_g, gold_g)
		else:
			_finish_battle_victory_popup(pwk, xp_g, gold_g)
	)
	_battle_lvl_body.add_child(ok_b)
	_battle_lvl_popup.visible = true

func _show_battle_new_move_celebration(pwk: Dictionary, learned_queue: Array[String], pending_queue: Array[String], xp_g: int, gold_g: int) -> void:
	if learned_queue.is_empty():
		if not pending_queue.is_empty():
			_show_battle_move_learn_modal(pwk, pending_queue, xp_g, gold_g)
		else:
			_finish_battle_victory_popup(pwk, xp_g, gold_g)
		return
	var next_id := learned_queue[0]
	var rest: Array[String] = learned_queue.slice(1)
	var m_def := GameState.get_move_def(next_id)
	AudioManager.skill_level_up()
	for c in _battle_lvl_body.get_children():
		c.queue_free()

	var hdr := Label.new()
	hdr.text = "★  NEW MOVE LEARNED!  ★"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 20)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	_battle_lvl_body.add_child(hdr)

	var who := Label.new()
	who.text = "%s learned %s!" % [str(pwk["name"]), str(m_def["name"])]
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	who.add_theme_font_size_override("font_size", 17)
	who.add_theme_color_override("font_color", Color(0.68, 1.0, 0.80))
	_battle_lvl_body.add_child(who)

	var card := PanelContainer.new()
	var csb := _make_panel_style(Color(0.18, 0.13, 0.08, 0.96), Color(1.0, 0.82, 0.34), 10, 2)
	csb.content_margin_left = 14; csb.content_margin_right = 14; csb.content_margin_top = 10; csb.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", csb)
	_battle_lvl_body.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	card.add_child(cv)

	var m_cat := str(m_def.get("category", "Physical"))
	var stat_info := _short_support_tag(m_def) if m_cat == "Support" else ("%s  •  %d PWR  •  %d%% ACC  •  %d Uses" % [m_cat, int(m_def.get("power", 0)), int(m_def.get("accuracy", 100)), int(m_def.get("max_uses", 30))])
	var stats_l := Label.new()
	stats_l.text = "[%s]   %s" % [str(m_def.get("type", "Normal")).to_upper(), stat_info]
	stats_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_l.add_theme_font_size_override("font_size", 13)
	stats_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	cv.add_child(stats_l)

	var desc_l := Label.new()
	desc_l.text = str(m_def.get("desc", "A newly unlocked Wildkin technique!"))
	desc_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc_l.add_theme_font_size_override("font_size", 13)
	desc_l.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
	cv.add_child(desc_l)

	var next_lbl := "Next Learned Move →" if not rest.is_empty() else ("Choose Move to Replace →" if not pending_queue.is_empty() else "Continue →")
	var ok_b := _make_btn(next_lbl, Color(0.20, 0.48, 0.26), Color(0.98, 0.84, 0.36))
	ok_b.custom_minimum_size = Vector2(0, 36)
	ok_b.pressed.connect(func():
		AudioManager.confirm()
		_show_battle_new_move_celebration(pwk, rest, pending_queue, xp_g, gold_g)
	)
	_battle_lvl_body.add_child(ok_b)
	_battle_lvl_popup.visible = true

func _show_battle_move_learn_modal(pwk: Dictionary, queue: Array[String], xp_g: int, gold_g: int) -> void:
	if queue.is_empty():
		GameState.save_game()
		_finish_battle_victory_popup(pwk, xp_g, gold_g)
		return
	var next_id := queue[0]
	var rest: Array[String] = queue.slice(1)
	var m_def := GameState.get_move_def(next_id)
	for c in _battle_lvl_body.get_children():
		c.queue_free()

	var hdr := Label.new()
	var is_sig_mv := bool(m_def.get("signature", false))
	hdr.text = "★ SIGNATURE ULTIMATE UNLOCKED! ★" if is_sig_mv else "★ LEARN NEW MOVE? ★"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 16)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	_battle_lvl_body.add_child(hdr)

	var m_cat := str(m_def.get("category", "Physical"))
	var stat_info := _short_support_tag(m_def) if m_cat == "Support" else ("%s %d PWR • %d%% ACC" % [m_cat, int(m_def.get("power", 0)), int(m_def.get("accuracy", 100))])
	var sub := Label.new()
	sub.text = "%s wants to learn %s [%s • %s]!\n%s\nPick a move to replace (4 max):" % [
		pwk["name"], str(m_def["name"]), str(m_def["type"]), stat_info, str(m_def.get("desc", ""))
	]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0))
	_battle_lvl_body.add_child(sub)

	var moves: Array = pwk.get("moves", [])
	for i in range(moves.size()):
		var slot: Dictionary = moves[i]
		var old_d := GameState.get_move_def(str(slot.get("move_id", "tackle")))
		var o_cat := str(old_d.get("category", "Physical"))
		var o_info := _short_support_tag(old_d) if o_cat == "Support" else ("%d PWR" % int(old_d.get("power", 0)))
		var rb := _make_btn("Replace %s (%s • %s)" % [str(old_d["name"]), str(old_d["type"]), o_info], Color(0.24, 0.16, 0.30))
		var rep_i := i
		rb.pressed.connect(func():
			GameState.learn_move_on_wildkin(pwk, next_id, rep_i)
			GameState.save_game()
			AudioManager.level_up()
			_show_battle_move_learn_modal(pwk, rest, xp_g, gold_g)
		)
		_battle_lvl_body.add_child(rb)

	var skip_b := _make_btn("Keep Current Moves (Skip %s)" % str(m_def["name"]), Color(0.18, 0.22, 0.28))
	skip_b.pressed.connect(func():
		AudioManager.blip()
		_show_battle_move_learn_modal(pwk, rest, xp_g, gold_g)
	)
	_battle_lvl_body.add_child(skip_b)
	_battle_lvl_popup.visible = true

func _battle_throw_prism(chosen_crystal_id: String = "") -> void:
	if not _battle_active or _battle_busy:
		return
	if _battle_is_trainer:
		_battle_log.text = "You can't attune another Warden's bonded Wildkin!"
		return
	if GameState.party.size() >= 6:
		_battle_log.text = "Your Bond Team is full (6/6)! Make room before bonding another Wildkin."
		return
	var crystal_id := chosen_crystal_id
	if crystal_id.is_empty():
		# Count distinct crystal tiers owned: if multiple tiers owned, open Satchel so player chooses!
		var owned_tiers: Array[String] = []
		for cid in GameState.get_bond_crystal_ids():
			if GameState.get_item_qty(cid) > 0:
				owned_tiers.append(cid)
		if owned_tiers.is_empty():
			_battle_log.text = "No Bond Crystals left! Buy more from Guildmaster Aldric inside the Warden's Guildhall."
			return
		if owned_tiers.size() > 1:
			_battle_menu_tab = "bag"
			_battle_log.text = "Choose which Bond Crystal tier to resonate from your Satchel!"
			_refresh_battle_ui()
			return
		crystal_id = owned_tiers[0]
	if not GameState.consume_item(crystal_id, 1):
		_battle_log.text = "No %s left! Visit Guildmaster Aldric inside the Warden's Guildhall for Bond Crystals." % str(GameState.ITEMS_DB.get(crystal_id, {}).get("name", "Bond Crystals"))
		return
	_battle_busy = true
	_battle_menu_tab = "skills"
	var c_meta: Dictionary = GameState.ITEMS_DB.get(crystal_id, {})
	var c_tier := int(c_meta.get("bond_tier", 1))
	var c_mult := float(c_meta.get("bond_mult", 1.0))
	var is_guaranteed := bool(c_meta.get("guaranteed_bond", false))
	var has_heirloom := false
	var crystal_lbl := str(c_meta.get("name", "Basic Bond Crystal"))
	var preset := str(GameState.hero_preset) if not str(GameState.hero_preset).is_empty() else "hero-male-1"
	var hero_tex := GameState.load_crisp_tex("res://assets/sprites/%s-right.png" % preset)
	if hero_tex == null:
		hero_tex = GameState.load_crisp_tex("res://assets/sprites/hero-male-1-right.png")

	# 1. Warden steps out beside your Wildkin holding the chosen Bond Crystal aloft!
	var orig_p_anchor_l := _battle_player_stage.anchor_left
	var orig_p_anchor_r := _battle_player_stage.anchor_right
	var tier_halo_cols := [
		Color(0.32, 0.86, 1.0, 0.34), # Tier 1 Basic sky-blue
		Color(0.30, 0.92, 0.50, 0.36), # Tier 2 Fine emerald
		Color(0.76, 0.44, 1.0, 0.38),  # Tier 3 Radiant amethyst
		Color(1.0, 0.80, 0.24, 0.42),  # Tier 4 Sovereign gold
		Color(0.60, 0.96, 1.0, 0.46),  # Tier 5 Solara Apex starlight
	]
	var halo_col: Color = tier_halo_cols[clampi(c_tier - 1, 0, tier_halo_cols.size() - 1)]
	var halo_rim: Color = halo_col.lightened(0.35); halo_rim.a = 0.96
	if _battle_wayfarer_box != null:
		_battle_wayfarer_sprite.texture = hero_tex
		_battle_wayfarer_crystal.texture = GameState.get_item_icon(crystal_id)
		_battle_wayfarer_halo.add_theme_stylebox_override("panel", _make_panel_style(halo_col, halo_rim, 36, 2))
		_battle_wayfarer_box.visible = true
		_battle_wayfarer_box.modulate.a = 0.0
		_battle_wayfarer_box.offset_left = -165
		_battle_wayfarer_box.offset_right = 35
		_battle_wayfarer_crystal.scale = Vector2(0.55, 0.55)
		var tw_in := create_tween().set_parallel(true)
		tw_in.tween_property(_battle_wayfarer_box, "modulate:a", 1.0, 0.24)
		tw_in.tween_property(_battle_wayfarer_box, "offset_left", -55.0, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_in.tween_property(_battle_wayfarer_box, "offset_right", 145.0, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_in.tween_property(_battle_wayfarer_crystal, "scale", Vector2(1.08, 1.08), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_in.tween_property(_battle_player_stage, "anchor_left", orig_p_anchor_l + 0.075, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_in.tween_property(_battle_player_stage, "anchor_right", orig_p_anchor_r + 0.075, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_battle_log.text = "%s raises a %s — a resonant crystal arc reaches toward wild %s!" % [GameState.player_name, crystal_lbl, _battle_enemy["name"]]
	_refresh_battle_ui()
	AudioManager.pickup()
	await get_tree().create_timer(0.32).timeout
	if not _battle_active: return

	var crystal_origin := _battle_stage_center(false) + Vector2(-70.0, -45.0)
	if _battle_wayfarer_crystal != null and _battle_arena_stage != null:
		crystal_origin = (_battle_wayfarer_crystal.global_position + _battle_wayfarer_crystal.size * 0.5) - _battle_arena_stage.global_position
	var enemy_center := _battle_stage_center(true)

	# 2. Launch Twin-Helix Crystal Resonance Arc from the Player's raised crystal
	AudioManager.move_cast("prism")
	if _battle_vfx_overlay != null and _battle_vfx_overlay.has_method("play_bond_arc"):
		_battle_vfx_overlay.play_bond_arc(crystal_origin, enemy_center, c_tier >= 4 or has_heirloom, 0.56)
	if _battle_wayfarer_halo != null:
		var htw := create_tween()
		htw.tween_property(_battle_wayfarer_halo, "scale", Vector2(1.42, 1.42), 0.18).set_trans(Tween.TRANS_QUAD)
		htw.tween_property(_battle_wayfarer_halo, "scale", Vector2(1.0, 1.0), 0.26).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(0.54).timeout
	if not _battle_active: return

	# 3. Progressive Bond Formula: scales cleanly with Crystal Tier, Wildkin Level, Rarity Tier, HP & Status!
	var hp_ratio := float(_battle_enemy["hp"]) / maxf(1.0, float(_battle_enemy["max_hp"]))
	var e_lvl := int(_battle_enemy.get("level", 3))
	var e_st := str(_battle_enemy.get("status", "None"))
	var st_mult := 1.55 if (e_st == "Drowsy" or e_st == "Chilled") else (1.30 if (e_st == "Scorched" or e_st == "Toxified") else 1.0)
	var sp_meta: Dictionary = GameState.SPECIES_DB.get(str(_battle_enemy["species_id"]), {})
	var sp_cr_raw := float(sp_meta.get("catch_rate", 140.0))
	var sp_cr := clampf((sp_cr_raw / 255.0) if sp_cr_raw > 1.0 else sp_cr_raw, 0.08, 1.0)
	var rarity_s := str(sp_meta.get("rarity_tier", "common"))
	var rarity_mult := 1.0 if rarity_s == "common" else (0.78 if rarity_s == "uncommon" else (0.52 if rarity_s == "rare" else 0.34))
	# Every crystal tier works on ANY Wildkin — higher tiers simply raise the bond rate across the board AND
	# cut through the extra resistance of high-level, stronger & rarer Wildkin (Tier 1 = full resistance, Tier 4 = ~60% softer)!
	var tier_soften := clampf(float(c_tier - 1) * 0.20, 0.0, 0.60)
	rarity_mult = lerpf(rarity_mult, 1.0, tier_soften)
	var lvl_pen_per := 0.018 * (1.0 - tier_soften)
	var lvl_resist := clampf(1.0 - maxf(0.0, float(e_lvl - 5)) * lvl_pen_per, 0.38, 1.0)
	var heirloom_b := (0.06 if has_heirloom else 0.0) + _battle_bond_potion_bonus
	var base_odds := (0.14 + sp_cr * 0.26 + (1.0 - hp_ratio) * 0.44 + heirloom_b) * rarity_mult * lvl_resist * c_mult * st_mult
	var chance := 1.0 if is_guaranteed else clampf(base_odds, 0.06, 0.96)
	var roll := randf()
	var did_bond := is_guaranteed or (roll < chance)
	var break_on := 3
	if not did_bond:
		var miss_frac := clampf((roll - chance) / maxf(0.05, 1.0 - chance), 0.0, 1.0)
		break_on = 1 if miss_frac > 0.62 else (2 if miss_frac > 0.26 else 3)

	_battle_enemy_prism_box.visible = false
	_battle_enemy_sprite.visible = true
	var roman := ["I", "II", "III"]
	var beat_durs := [0.66, 0.72, 0.78]
	for seal_i: int in range(1, 4):
		if not _battle_active: return
		var stars := "✦".repeat(seal_i)
		_battle_flash_vfx(true, "%s RESONANCE %s..." % [stars, roman[seal_i - 1]], Color(0.46, 0.94, 1.0) if seal_i < 3 else Color(1.0, 0.88, 0.36))
		_battle_log.text = "%s Crystal Seal %d of 3 resonates around wild %s..." % [stars, seal_i, _battle_enemy["name"]]
		if _battle_vfx_overlay != null and _battle_vfx_overlay.has_method("play_bond_seal"):
			_battle_vfx_overlay.play_bond_seal(enemy_center, seal_i, has_heirloom, beat_durs[seal_i - 1] + 0.06)
		if seal_i == 1:
			AudioManager.blip()
		elif seal_i == 2:
			AudioManager.confirm()
		else:
			AudioManager.pickup()
		# Gentle pulsing glow + testing sway on the visible wild Wildkin & Warden's crystal!
		if _battle_enemy_sprite != null:
			var sway := 9.0 if seal_i % 2 == 1 else -9.0
			var tw_r := create_tween()
			tw_r.tween_property(_battle_enemy_sprite, "modulate", Color(0.72, 0.96, 1.0, 1.0) if seal_i < 3 else Color(1.0, 0.96, 0.72, 1.0), 0.16)
			tw_r.parallel().tween_property(_battle_enemy_sprite, "position:x", sway, 0.14).set_trans(Tween.TRANS_SINE)
			tw_r.tween_property(_battle_enemy_sprite, "position:x", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
			tw_r.parallel().tween_property(_battle_enemy_sprite, "modulate", Color.WHITE, 0.28)
		if _battle_wayfarer_crystal != null:
			var ctw := create_tween()
			ctw.tween_property(_battle_wayfarer_crystal, "scale", Vector2(1.22, 1.22), 0.14)
			ctw.tween_property(_battle_wayfarer_crystal, "scale", Vector2(1.05, 1.05), 0.22)
		await get_tree().create_timer(beat_durs[seal_i - 1]).timeout
		if not _battle_active: return

		# Did the wild Wildkin break free on this beat?
		if not did_bond and seal_i == break_on:
			if _battle_vfx_overlay != null and _battle_vfx_overlay.has_method("play_bond_shatter"):
				_battle_vfx_overlay.play_bond_shatter(enemy_center, seal_i, 0.54)
			AudioManager.hit()
			_battle_shake_t = 0.24
			_battle_shake_amp = 6.5
			_battle_flash_vfx(true, "RESONANCE BROKEN!", Color(1.0, 0.46, 0.38))
			if _battle_enemy_sprite != null:
				var ftw := create_tween()
				ftw.tween_property(_battle_enemy_sprite, "modulate", Color(1.0, 0.76, 0.68, 1.0), 0.10)
				ftw.tween_property(_battle_enemy_sprite, "modulate", Color.WHITE, 0.22)
			var fail_msg := "Wild %s shrugged off the first resonance chord! Weaken it further before trying again." % _battle_enemy["name"]
			if seal_i == 2:
				fail_msg = "Wild %s broke free on the second crystal seal! It's starting to listen — lower its HP a bit more!" % _battle_enemy["name"]
			elif seal_i == 3:
				fail_msg = "So close!! Wild %s shattered the third seal right before the bond locked!" % _battle_enemy["name"]
			_battle_log.text = fail_msg
			# Slide Warden smoothly back off-stage and restore your Wildkin's stance
			if _battle_wayfarer_box != null:
				var tw_out := create_tween().set_parallel(true)
				tw_out.tween_property(_battle_wayfarer_box, "modulate:a", 0.0, 0.24)
				tw_out.tween_property(_battle_wayfarer_box, "offset_left", -165.0, 0.26)
				tw_out.tween_property(_battle_wayfarer_box, "offset_right", 35.0, 0.26)
				tw_out.tween_property(_battle_player_stage, "anchor_left", orig_p_anchor_l, 0.26)
				tw_out.tween_property(_battle_player_stage, "anchor_right", orig_p_anchor_r, 0.26)
				tw_out.chain().tween_callback(func():
					if _battle_wayfarer_box != null:
						_battle_wayfarer_box.visible = false
				)
			_battle_prism_state = "none"
			_refresh_battle_ui()
			await get_tree().create_timer(0.72).timeout
			if not _battle_active: return
			await _battle_enemy_turn()
			return

	# 4. ALL 3 SEALS LOCKED — ★ BOND FORGED!!
	AudioManager.capture_success()
	if _battle_vfx_overlay != null and _battle_vfx_overlay.has_method("play_bond_forged"):
		_battle_vfx_overlay.play_bond_forged(enemy_center, crystal_origin, 1.08)
	_battle_flash_vfx(true, "★ BOND FORGED!", Color(0.32, 0.98, 0.64))
	_battle_log.text = "★ Tri-Seal Resonance Complete! Wild %s answered your %s and joined your Bond Team!" % [_battle_enemy["name"], crystal_lbl]
	# Joyful hop animation on the newly bonded Wildkin!
	if _battle_enemy_sprite != null:
		var jtw := create_tween()
		jtw.tween_property(_battle_enemy_sprite, "modulate", Color(1.18, 1.12, 0.84, 1.0), 0.18)
		jtw.parallel().tween_property(_battle_enemy_sprite, "position:y", -28.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		jtw.tween_property(_battle_enemy_sprite, "position:y", 0.0, 0.20).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		jtw.parallel().tween_property(_battle_enemy_sprite, "modulate", Color.WHITE, 0.30)
	if GameState.party.size() < 6:
		var caught: Dictionary = _battle_enemy.duplicate(true)
		GameState.normalize_wildkin(caught)
		GameState.party.append(caught)
	var pouch_g := _battle_bonus_gold
	_battle_bonus_gold = 0
	if pouch_g > 0:
		GameState.gold += pouch_g
	GameState.save_game()
	GameState.state_changed.emit()
	await get_tree().create_timer(1.22).timeout
	if not _battle_active: return
	if _battle_wayfarer_box != null:
		_battle_wayfarer_box.visible = false
	_battle_player_stage.anchor_left = orig_p_anchor_l
	_battle_player_stage.anchor_right = orig_p_anchor_r
	close_all_modals()
	var pouch_txt := (" (+%dG sunken pouch!)" % pouch_g) if pouch_g > 0 else ""
	show_toast("Bond forged with %s via your %s!%s" % [_battle_enemy["name"], crystal_lbl, pouch_txt])

func _battle_use_alchemy_potion(item_id: String) -> void:
	if not _battle_active or _battle_busy:
		return
	var meta: Dictionary = GameState.ITEMS_DB.get(item_id, {})
	if meta.is_empty():
		return
	var pwk: Dictionary = GameState.party[_battle_active_party_idx]
	GameState.normalize_wildkin(pwk)
	var p_name := str(meta.get("name", "Potion"))
	# 1. Calm Resonance Scent (+10% Bond Crystal stability for wild battles)
	var bond_b := float(meta.get("battle_bond_bonus", 0.0))
	if bond_b > 0.0:
		if _battle_is_trainer:
			_battle_log.text = "Calm Resonance Scent only works on wild Wildkin!"
			return
		if _battle_bond_potion_bonus > 0.0:
			_battle_log.text = "Calm Resonance Scent is already active in this battle!"
			return
		if not GameState.consume_item(item_id, 1): return
		_battle_busy = true; _battle_menu_tab = "skills"
		_battle_bond_potion_bonus = bond_b
		AudioManager.heal()
		_battle_flash_vfx(true, "CALMED (+10% BOND)!", Color(0.56, 0.94, 1.0))
		_battle_log.text = "Released %s — wild %s calmed down (+10%% Bond Crystal stability)!" % [p_name, str(_battle_enemy["name"])]
		GameState.save_game(); _refresh_battle_ui()
		await get_tree().create_timer(0.65).timeout
		if _battle_active: await _battle_enemy_turn()
		return
	# 2. Battle Stat Boost Tonics (+1 stage per stat, non-stackable per battle!)
	if meta.has("battle_stat_boost") and typeof(meta["battle_stat_boost"]) == TYPE_DICTIONARY:
		var boosts: Dictionary = meta["battle_stat_boost"]
		var any_new := false
		for sk in boosts.keys():
			if not bool(_battle_used_stat_potions.get(str(sk), false)):
				any_new = true
		if not any_new:
			_battle_log.text = "%s already has that potion stat boost active this battle!" % str(pwk["name"])
			return
		if not GameState.consume_item(item_id, 1): return
		_battle_busy = true; _battle_menu_tab = "skills"
		var b_tags: Array[String] = []
		for sk in boosts.keys():
			var sk_s := str(sk)
			if not bool(_battle_used_stat_potions.get(sk_s, false)):
				_battle_used_stat_potions[sk_s] = true
				_apply_stat_stage(_battle_p_stages, sk_s, int(boosts[sk]))
				b_tags.append("+%d %s" % [int(boosts[sk]), sk_s.to_upper()])
		AudioManager.heal()
		_battle_flash_vfx(false, " ".join(b_tags), Color(0.84, 0.62, 1.0))
		_battle_log.text = "%s drank %s (%s)!" % [str(pwk["name"]), p_name, ", ".join(b_tags)]
		GameState.save_game(); _refresh_battle_ui()
		await get_tree().create_timer(0.65).timeout
		if _battle_active: await _battle_enemy_turn()
		return
	# 3. Revival Draughts (Revives first fainted party member!)
	var rev_pct := float(meta.get("revive_pct", 0.0))
	if rev_pct > 0.0:
		var faint_idx := -1
		for pi in range(GameState.party.size()):
			if int(GameState.party[pi].get("hp", 0)) <= 0:
				faint_idx = pi
				break
		if faint_idx < 0:
			_battle_log.text = "None of your party Wildkin have fainted!"
			return
		if not GameState.consume_item(item_id, 1): return
		_battle_busy = true; _battle_menu_tab = "skills"
		var rwk: Dictionary = GameState.party[faint_idx]
		rwk["hp"] = maxi(1, int(round(float(rwk["max_hp"]) * rev_pct)))
		if bool(meta.get("cure_all_status", false)):
			rwk["status"] = "None"
		AudioManager.heal()
		_battle_flash_vfx(false, "REVIVED!", Color(1.0, 0.88, 0.36))
		_battle_log.text = "Used %s — %s rose back into the fight (%d/%d HP)!" % [p_name, str(rwk["name"]), int(rwk["hp"]), int(rwk["max_hp"])]
		GameState.save_game(); _refresh_battle_ui()
		await get_tree().create_timer(0.68).timeout
		if _battle_active: await _battle_enemy_turn()
		return
	# 4. Status Remedies (Antidote, Cooling Salve, Clarity Drops, Panacea)
	var cur_st := str(pwk.get("status", "None"))
	var cure_all := bool(meta.get("cure_all_status", false))
	var cure_list: Array = meta.get("cure_status", [])
	var heal_amt := int(meta.get("heal", 0))
	var did_cure := (cur_st != "None" and (cure_all or cur_st in cure_list))
	var did_heal := (heal_amt > 0 and int(pwk["hp"]) < int(pwk["max_hp"]))
	if not did_cure and not did_heal:
		_battle_log.text = "%s doesn't need %s right now!" % [str(pwk["name"]), p_name]
		return
	if not GameState.consume_item(item_id, 1): return
	_battle_busy = true; _battle_menu_tab = "skills"
	var notes: Array[String] = []
	if did_cure:
		pwk["status"] = "None"
		_battle_p_status_turns = 0
		notes.append("cured %s" % cur_st)
	if did_heal:
		var before := int(pwk["hp"])
		pwk["hp"] = mini(int(pwk["max_hp"]), before + heal_amt)
		notes.append("+%d HP" % (int(pwk["hp"]) - before))
	AudioManager.heal()
	_battle_flash_vfx(false, "CURED!" if did_cure else "+%d HP" % heal_amt, Color(0.46, 0.96, 0.72))
	_battle_log.text = "Used %s on %s (%s)!" % [p_name, str(pwk["name"]), ", ".join(notes)]
	GameState.save_game(); _refresh_battle_ui()
	await get_tree().create_timer(0.65).timeout
	if _battle_active: await _battle_enemy_turn()

func _battle_use_heal_item(item_id: String, amt: int, target_idx: int = -1) -> void:
	if not _battle_active or _battle_busy:
		return
	var t_idx: int = _battle_active_party_idx if target_idx < 0 else clampi(target_idx, 0, GameState.party.size() - 1)
	var meta: Dictionary = GameState.ITEMS_DB.get(item_id, {})
	var pwk: Dictionary = GameState.party[t_idx]
	GameState.normalize_wildkin(pwk)
	var is_full_p := bool(meta.get("full_party_heal", false))
	var pp_amt := int(meta.get("pp_restore", 0))
	var needs_pp := false
	if pp_amt > 0:
		for ms in pwk.get("moves", []):
			if int(ms.get("uses", 0)) < int(ms.get("max_uses", 30)):
				needs_pp = true
				break
	if not is_full_p and not needs_pp and int(pwk["hp"]) >= int(pwk["max_hp"]):
		_battle_log.text = "%s is already at full HP%s!" % [str(pwk["name"]), " & Move Uses" if pp_amt > 0 else ""]
		return
	if not GameState.consume_item(item_id, 1):
		_battle_log.text = "None left in your satchel!"
		return
	_battle_busy = true
	_battle_menu_tab = "skills"
	var gained := 0
	var pp_recharged := 0
	if is_full_p:
		GameState.heal_party_full()
		gained = int(pwk["max_hp"])
	else:
		if amt > 0:
			var before := int(pwk["hp"])
			pwk["hp"] = mini(int(pwk["max_hp"]), before + amt)
			gained = int(pwk["hp"]) - before
		if pp_amt > 0:
			pp_recharged = GameState.restore_wildkin_move_uses(pwk, pp_amt)
	AudioManager.heal()
	if _battle_vfx_overlay != null:
		_battle_vfx_overlay.play_move("buff", "Aether" if pp_amt > 0 else "Grass", _battle_stage_center(false), _battle_stage_center(false), pp_amt > 0, 0.52)
	if is_full_p:
		_battle_flash_vfx(false, "FULL RESTORE!", Color(0.40, 0.98, 0.64))
		_battle_log.text = "Shared %s — your entire Bond Team was fully restored!" % str(meta.get("name", "Feast"))
	elif pp_recharged > 0 and gained <= 0:
		if t_idx == _battle_active_party_idx:
			_battle_flash_vfx(false, "USES RECHARGED!", Color(0.76, 0.56, 1.0))
		_battle_log.text = "Used %s on %s — recharged move uses!" % [str(meta.get("name", "Dew")), pwk["name"]]
	else:
		if t_idx == _battle_active_party_idx:
			_battle_flash_vfx(false, "+%d HP%s" % [gained, " +USES" if pp_recharged > 0 else ""], Color(0.34, 0.94, 0.56))
		_battle_log.text = "Used %s on %s (+%d HP%s)!" % [str(meta.get("name", "Meal")), pwk["name"], gained, (" • Uses Recharged" if pp_recharged > 0 else "")]
	GameState.save_game()
	_refresh_battle_ui()
	await get_tree().create_timer(0.65).timeout
	if not _battle_active: return
	await _battle_enemy_turn()

func _battle_switch_party(new_idx: int) -> void:
	if not _battle_active or _battle_busy:
		return
	if _battle_is_player_double():
		if new_idx in _battle_p_slots or new_idx < 0 or new_idx >= GameState.party.size() or int(GameState.party[new_idx]["hp"]) <= 0:
			return
		var p_alive_s := _battle_alive_player_slots()
		_battle_p_queued_actions.append({
			"kind": "switch",
			"p_slot": _battle_p_acting_slot,
			"new_party_idx": new_idx,
		})
		_battle_menu_tab = "skills"
		if _battle_p_acting_slot == 0 and (1 in p_alive_s):
			_battle_bind_player_slot(1)
			AudioManager.blip()
			var next_pwk: Dictionary = GameState.party[_battle_p_slots[1]]
			_battle_log.text = "Queued switch to %s! Now pick a move for %s (2/2) — Targeting %s!" % [GameState.party[new_idx]["name"], next_pwk["name"], _battle_enemy_display_name(_battle_target_idx)]
			_refresh_battle_ui()
			return
		await _battle_resolve_double_round()
		return
	if new_idx == _battle_active_party_idx:
		return
	_battle_busy = true
	_battle_menu_tab = "skills"
	_battle_active_party_idx = new_idx
	GameState.normalize_wildkin(GameState.party[new_idx])
	_battle_p_stages = {"atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
	_battle_log.text = "Go, %s!" % GameState.party[new_idx]["name"]
	_refresh_battle_ui()
	await get_tree().create_timer(0.60).timeout
	if not _battle_active: return
	await _battle_enemy_turn()

func _battle_retreat() -> void:
	if not _battle_active or _battle_busy:
		return
	if _battle_is_trainer:
		_battle_log.text = "No running from a Warden duel!"
		return
	_battle_busy = true
	_battle_log.text = "Got away safely!"
	_refresh_battle_ui()
	await get_tree().create_timer(0.45).timeout
	if not _battle_active: return
	close_all_modals()
	show_toast("Safely retreated from battle.")

func _battle_enemy_turn() -> void:
	if not _battle_active:
		return
	if _battle_is_double and _battle_enemies.size() >= 2:
		for ei: int in _battle_alive_enemy_indices():
			if not _battle_active:
				return
			_battle_bind_enemy_slot(ei)
			var es: Dictionary = _battle_pick_enemy_move_slot_for(_battle_enemy)
			var ended_d := await _battle_execute_single_move(false, es)
			if ended_d or not _battle_active:
				return
		var status_ended_d := await _battle_end_of_round_status()
		if status_ended_d or not _battle_active:
			return
		var next_t := _battle_first_alive_enemy_idx()
		if next_t >= 0:
			if not (_battle_target_idx in _battle_alive_enemy_indices()):
				_battle_target_idx = next_t
			_battle_bind_enemy_slot(_battle_target_idx)
		var pwk_d: Dictionary = GameState.party[_battle_active_party_idx]
		_battle_busy = false
		_battle_log.text = "What will %s do? (Targeting %s)" % [pwk_d["name"], _battle_enemy_display_name(_battle_target_idx)]
		_refresh_battle_ui()
		return
	var e_slot: Dictionary = _battle_pick_enemy_move_slot()
	var ended := await _battle_execute_single_move(false, e_slot)
	if ended or not _battle_active:
		return
	var status_ended := await _battle_end_of_round_status()
	if status_ended or not _battle_active:
		return
	var pwk: Dictionary = GameState.party[_battle_active_party_idx]
	_battle_busy = false
	_battle_log.text = "What will %s do?" % pwk["name"]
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
	_refresh_tool_belt()

# ==============================================================================
# FRAME UPDATE (TOAST TIMER + FISHING BOBBER MOTION)
# ==============================================================================
func _process(delta: float) -> void:
	if _quest_tracker_panel != null and _quest_tracker_panel.visible:
		_quest_tracker_tick += delta
		if _quest_tracker_tick >= 0.20:
			_quest_tracker_tick = 0.0
			_update_quest_tracker_live_dir()
	if _hunt_aim_active and _hunt_aim_panel != null and _hunt_aim_panel.visible and _hunt_aim_cursor != null and _hunt_aim_track != null:
		_hunt_aim_pos += _hunt_aim_dir * _hunt_aim_speed * delta
		if _hunt_aim_pos >= 1.0:
			_hunt_aim_pos = 1.0
			_hunt_aim_dir = -1.0
		elif _hunt_aim_pos <= 0.0:
			_hunt_aim_pos = 0.0
			_hunt_aim_dir = 1.0
		var tw := maxf(40.0, _hunt_aim_track.size.x - 10.0)
		_hunt_aim_cursor.position.x = _hunt_aim_pos * tw
	if _battle_active:
		_battle_anim_t += delta
		var bob_p := sin(_battle_anim_t * 3.1) * 5.0
		var bob_p2 := sin(_battle_anim_t * 3.1 + 2.0) * 5.0
		var bob_e := sin(_battle_anim_t * 3.1 + 1.4) * 5.0
		var bob_e2 := sin(_battle_anim_t * 3.1 + 2.7) * 5.0
		if _battle_p_lunge > 0.0:
			_battle_p_lunge = maxf(0.0, _battle_p_lunge - delta * 3.4)
		if _battle_p2_lunge > 0.0:
			_battle_p2_lunge = maxf(0.0, _battle_p2_lunge - delta * 3.4)
		if _battle_e_lunge > 0.0:
			_battle_e_lunge = maxf(0.0, _battle_e_lunge - delta * 3.4)
		if _battle_e2_lunge > 0.0:
			_battle_e2_lunge = maxf(0.0, _battle_e2_lunge - delta * 3.4)
		if _battle_p_charge_t > 0.0:
			_battle_p_charge_t = maxf(0.0, _battle_p_charge_t - delta)
			if _battle_p_charge_t <= 0.0 and _battle_player_stage != null:
				_battle_player_stage.z_index = 2 if _battle_is_player_double() else 1
		if _battle_p2_charge_t > 0.0:
			_battle_p2_charge_t = maxf(0.0, _battle_p2_charge_t - delta)
			if _battle_p2_charge_t <= 0.0 and _battle_player2_stage != null:
				_battle_player2_stage.z_index = 1
		if _battle_e_charge_t > 0.0:
			_battle_e_charge_t = maxf(0.0, _battle_e_charge_t - delta)
			if _battle_e_charge_t <= 0.0 and _battle_enemy_stage != null:
				_battle_enemy_stage.z_index = 2 if _battle_is_double else 1
		if _battle_e2_charge_t > 0.0:
			_battle_e2_charge_t = maxf(0.0, _battle_e2_charge_t - delta)
			if _battle_e2_charge_t <= 0.0 and _battle_enemy2_stage != null:
				_battle_enemy2_stage.z_index = 1
		if _battle_p_hit > 0.0:
			_battle_p_hit = maxf(0.0, _battle_p_hit - delta * 3.0)
		if _battle_p2_hit > 0.0:
			_battle_p2_hit = maxf(0.0, _battle_p2_hit - delta * 3.0)
		if _battle_e_hit > 0.0:
			_battle_e_hit = maxf(0.0, _battle_e_hit - delta * 3.0)
		if _battle_e2_hit > 0.0:
			_battle_e2_hit = maxf(0.0, _battle_e2_hit - delta * 3.0)

		# Live distance across the battle arena so full-body tackles collide accurately at any window size!
		var active_p_st: Control = _battle_player2_stage if (_battle_is_player_double() and _battle_p_acting_slot == 1 and _battle_player2_stage != null) else _battle_player_stage
		var active_e_st: Control = _battle_enemy2_stage if (_battle_is_double and _battle_active_e_slot == 1 and _battle_enemy2_stage != null) else _battle_enemy_stage
		var arena_span := 660.0
		if active_p_st != null and active_e_st != null:
			arena_span = maxf(200.0, absf(active_e_st.position.x - active_p_st.position.x) - 108.0)
		var arena_span_e2 := 460.0
		if active_p_st != null and _battle_enemy2_stage != null:
			arena_span_e2 = maxf(200.0, absf(_battle_enemy2_stage.position.x - active_p_st.position.x) - 108.0)

		# Evaluate Player physical body motion (either full-arena melee charge OR ranged cast lunge)
		var p_lunge_x := 0.0
		var p_lunge_y := 0.0
		var p_rot := 0.0
		var p_sx := 1.0
		var p_sy := 1.0
		if _battle_p_charge_t > 0.0:
			var cu := 1.0 - (_battle_p_charge_t / maxf(0.1, _battle_p_charge_dur))
			var is_leap := _battle_p_charge_style in ["pounce", "ember_dash"]
			if cu < 0.22:
				# Phase 1: Anticipation coil / crouch
				var w := cu / 0.22
				var ew := sin(w * PI * 0.5)
				p_lunge_x = -26.0 * ew
				p_lunge_y = 6.0 * ew
				p_rot = -8.0 * ew
				p_sx = lerpf(1.0, 1.12, ew)
				p_sy = lerpf(1.0, 0.86, ew)
			elif cu < 0.50:
				# Phase 2: Full-body sprint/leap across the arena straight into contact!
				var s := (cu - 0.22) / 0.28
				var es := pow(s, 1.55)
				p_lunge_x = lerpf(-26.0, arena_span, es)
				p_lunge_y = (-sin(s * PI) * 58.0) if is_leap else (-absf(sin(s * PI * 2.0)) * 13.0)
				p_rot = lerpf(-6.0, 16.0, s)
				p_sx = 1.14
				p_sy = 0.90
			elif cu < 0.60:
				# Phase 3: Heavy impact crunch & brief anime hit-stop right at collision!
				p_lunge_x = arena_span
				p_lunge_y = 2.0
				p_rot = 14.0
				p_sx = 0.90
				p_sy = 1.10
			else:
				# Phase 4: Athletic parabolic rebound leap back onto starting pad!
				var r := (cu - 0.60) / 0.40
				var er := 1.0 - pow(1.0 - r, 2.2)
				p_lunge_x = lerpf(arena_span, 0.0, er)
				p_lunge_y = -sin(r * PI) * 62.0
				p_rot = -sin(r * PI) * 11.0
				if r > 0.85:
					var land := sin(((r - 0.85) / 0.15) * PI)
					p_sx = 1.0 + land * 0.08
					p_sy = 1.0 - land * 0.08
		elif _battle_p_lunge > 0.84:
			p_lunge_x = -16.0 * ((_battle_p_lunge - 0.84) / 0.16)
		elif _battle_p_lunge > 0.0:
			var lu := _battle_p_lunge / 0.84
			p_lunge_x = sin(lu * PI) * 64.0
			p_lunge_y = -sin(lu * PI) * 16.0
			p_rot = sin(_battle_p_lunge * PI) * 6.5

		# Evaluate Enemy physical body motion (mirrored full-arena melee charge OR ranged cast lunge)
		var e_lunge_x := 0.0
		var e_lunge_y := 0.0
		var e_rot := 0.0
		var e_sx := 1.0
		var e_sy := 1.0
		if _battle_e_charge_t > 0.0:
			var cu := 1.0 - (_battle_e_charge_t / maxf(0.1, _battle_e_charge_dur))
			var is_leap := _battle_e_charge_style in ["pounce", "ember_dash"]
			if cu < 0.22:
				var w := cu / 0.22
				var ew := sin(w * PI * 0.5)
				e_lunge_x = 26.0 * ew
				e_lunge_y = 6.0 * ew
				e_rot = 8.0 * ew
				e_sx = lerpf(1.0, 1.12, ew)
				e_sy = lerpf(1.0, 0.86, ew)
			elif cu < 0.50:
				var s := (cu - 0.22) / 0.28
				var es := pow(s, 1.55)
				e_lunge_x = lerpf(26.0, -arena_span, es)
				e_lunge_y = (-sin(s * PI) * 58.0) if is_leap else (-absf(sin(s * PI * 2.0)) * 13.0)
				e_rot = lerpf(6.0, -16.0, s)
				e_sx = 1.14
				e_sy = 0.90
			elif cu < 0.60:
				e_lunge_x = -arena_span
				e_lunge_y = 2.0
				e_rot = -14.0
				e_sx = 0.90
				e_sy = 1.10
			else:
				var r := (cu - 0.60) / 0.40
				var er := 1.0 - pow(1.0 - r, 2.2)
				e_lunge_x = lerpf(-arena_span, 0.0, er)
				e_lunge_y = -sin(r * PI) * 62.0
				e_rot = sin(r * PI) * 11.0
				if r > 0.85:
					var land := sin(((r - 0.85) / 0.15) * PI)
					e_sx = 1.0 + land * 0.08
					e_sy = 1.0 - land * 0.08
		elif _battle_e_lunge > 0.84:
			e_lunge_x = 16.0 * ((_battle_e_lunge - 0.84) / 0.16)
		elif _battle_e_lunge > 0.0:
			var lu := _battle_e_lunge / 0.84
			e_lunge_x = -sin(lu * PI) * 64.0
			e_lunge_y = -sin(lu * PI) * 16.0
			e_rot = -sin(_battle_e_lunge * PI) * 6.5

		# Apply heavy knockback recoil & hit-squash on impact!
		var p_hit_sq := sin(clampf(_battle_p_hit, 0.0, 1.0) * PI)
		var e_hit_sq := sin(clampf(_battle_e_hit, 0.0, 1.0) * PI)
		var p_dx := p_lunge_x - _battle_p_hit * 44.0 + sin(_battle_p_hit * PI * 6.0) * 8.0 * _battle_p_hit
		var e_dx := e_lunge_x + _battle_e_hit * 44.0 + sin(_battle_e_hit * PI * 6.0) * 8.0 * _battle_e_hit
		var e0_alive := (not _battle_is_double and int(_battle_enemy.get("hp", 1)) > 0) or (_battle_is_double and _battle_enemies.size() >= 1 and not bool(_battle_enemies[0].get("fainted", false)) and int((_battle_enemies[0]["wk"] as Dictionary).get("hp", 0)) > 0)
		_battle_player_sprite.position = Vector2(p_dx, (0.0 if _battle_p_charge_t > 0.0 else bob_p) + p_lunge_y)
		_battle_player_sprite.rotation_degrees = p_rot - _battle_p_hit * 13.0
		_battle_player_sprite.scale = Vector2(_battle_p_base_sc * p_sx * (1.0 - p_hit_sq * 0.14), _battle_p_base_sc * p_sy * (1.0 + p_hit_sq * 0.14))
		if e0_alive:
			_battle_enemy_sprite.position = Vector2(e_dx, (0.0 if _battle_e_charge_t > 0.0 else bob_e) + e_lunge_y)
			_battle_enemy_sprite.rotation_degrees = e_rot + _battle_e_hit * 13.0
			_battle_enemy_sprite.scale = Vector2(_battle_e_base_sc * e_sx * (1.0 - e_hit_sq * 0.14), _battle_e_base_sc * e_sy * (1.0 + e_hit_sq * 0.14))
		if _battle_p_hit > 0.68:
			_battle_player_sprite.modulate = Color(2.6, 2.6, 2.8, 1.0)
		elif _battle_p_hit > 0.05:
			_battle_player_sprite.modulate = Color(1.0, 0.50, 0.48, 1.0)
		elif _battle_p_lunge > 0.35:
			var glow_k := sin(((_battle_p_lunge - 0.35) / 0.65) * PI) * 0.55
			_battle_player_sprite.modulate = Color(1.0 + _battle_p_cast_col.r * glow_k, 1.0 + _battle_p_cast_col.g * glow_k, 1.0 + _battle_p_cast_col.b * glow_k, 1.0)
		else:
			_battle_player_sprite.modulate = Color(1, 1, 1, 1)
		if _battle_e_hit > 0.68:
			_battle_enemy_sprite.modulate = Color(2.6, 2.6, 2.8, 1.0)
		elif _battle_e_hit > 0.05:
			_battle_enemy_sprite.modulate = Color(1.0, 0.50, 0.48, 1.0)
		elif _battle_e_lunge > 0.35 and e0_alive:
			var glow_k := sin(((_battle_e_lunge - 0.35) / 0.65) * PI) * 0.55
			_battle_enemy_sprite.modulate = Color(1.0 + _battle_e_cast_col.r * glow_k, 1.0 + _battle_e_cast_col.g * glow_k, 1.0 + _battle_e_cast_col.b * glow_k, 1.0)
		elif e0_alive:
			_battle_enemy_sprite.modulate = Color(1, 1, 1, 1)

		# Animate Second Enemy Sprite & Gentle Target Arrow Bob in 2-VS-1 Double Battles!
		if _battle_is_double and _battle_enemy2_sprite != null and _battle_enemies.size() >= 2:
			var e1_alive := (not bool(_battle_enemies[1].get("fainted", false))) and int((_battle_enemies[1]["wk"] as Dictionary).get("hp", 0)) > 0
			var e2_lx := 0.0
			var e2_ly := 0.0
			var e2_rot := 0.0
			var e2_sx := 1.0
			var e2_sy := 1.0
			if _battle_e2_charge_t > 0.0:
				var cu2 := 1.0 - (_battle_e2_charge_t / maxf(0.1, _battle_e2_charge_dur))
				var is_leap2 := _battle_e2_charge_style in ["pounce", "ember_dash"]
				if cu2 < 0.22:
					var w2 := sin((cu2 / 0.22) * PI * 0.5)
					e2_lx = 24.0 * w2; e2_ly = 6.0 * w2; e2_rot = 8.0 * w2
					e2_sx = lerpf(1.0, 1.12, w2); e2_sy = lerpf(1.0, 0.86, w2)
				elif cu2 < 0.50:
					var s2 := (cu2 - 0.22) / 0.28
					e2_lx = lerpf(24.0, -arena_span_e2, pow(s2, 1.55))
					e2_ly = (-sin(s2 * PI) * 52.0) if is_leap2 else (-absf(sin(s2 * PI * 2.0)) * 12.0)
					e2_rot = lerpf(6.0, -16.0, s2); e2_sx = 1.14; e2_sy = 0.90
				elif cu2 < 0.60:
					e2_lx = -arena_span_e2; e2_ly = 2.0; e2_rot = -14.0; e2_sx = 0.90; e2_sy = 1.10
				else:
					var r2 := (cu2 - 0.60) / 0.40
					e2_lx = lerpf(-arena_span_e2, 0.0, 1.0 - pow(1.0 - r2, 2.2))
					e2_ly = -sin(r2 * PI) * 56.0; e2_rot = sin(r2 * PI) * 11.0
			elif _battle_e2_lunge > 0.84:
				e2_lx = 16.0 * ((_battle_e2_lunge - 0.84) / 0.16)
			elif _battle_e2_lunge > 0.0:
				var lu2 := _battle_e2_lunge / 0.84
				e2_lx = -sin(lu2 * PI) * 60.0; e2_ly = -sin(lu2 * PI) * 15.0; e2_rot = -sin(_battle_e2_lunge * PI) * 6.5
			var e2_hit_sq := sin(clampf(_battle_e2_hit, 0.0, 1.0) * PI)
			var e2_dx := e2_lx + _battle_e2_hit * 44.0 + sin(_battle_e2_hit * PI * 6.0) * 8.0 * _battle_e2_hit
			if e1_alive:
				_battle_enemy2_sprite.position = Vector2(e2_dx, (0.0 if _battle_e2_charge_t > 0.0 else bob_e2) + e2_ly)
				_battle_enemy2_sprite.rotation_degrees = e2_rot + _battle_e2_hit * 13.0
				_battle_enemy2_sprite.scale = Vector2(_battle_e2_base_sc * e2_sx * (1.0 - e2_hit_sq * 0.14), _battle_e2_base_sc * e2_sy * (1.0 + e2_hit_sq * 0.14))
			if _battle_e2_hit > 0.68:
				_battle_enemy2_sprite.modulate = Color(2.6, 2.6, 2.8, 1.0)
			elif _battle_e2_hit > 0.05:
				_battle_enemy2_sprite.modulate = Color(1.0, 0.50, 0.48, 1.0)
			elif _battle_e2_lunge > 0.35 and e1_alive:
				var glow2 := sin(((_battle_e2_lunge - 0.35) / 0.65) * PI) * 0.55
				_battle_enemy2_sprite.modulate = Color(1.0 + _battle_e2_cast_col.r * glow2, 1.0 + _battle_e2_cast_col.g * glow2, 1.0 + _battle_e2_cast_col.b * glow2, 1.0)
			elif e1_alive:
				_battle_enemy2_sprite.modulate = Color(1, 1, 1, 1)
			var arr_bob := sin(_battle_anim_t * 5.2) * 5.0
			var ring_pulse := 0.72 + 0.28 * sin(_battle_anim_t * 5.4)
			var ring_sc := 1.0 + 0.035 * sin(_battle_anim_t * 5.4)
			if _battle_enemy_target_arrow != null and _battle_enemy_target_arrow.visible:
				_battle_enemy_target_arrow.offset_top = -34.0 + arr_bob
				_battle_enemy_target_arrow.offset_bottom = -4.0 + arr_bob
			if _battle_enemy2_target_arrow != null and _battle_enemy2_target_arrow.visible:
				_battle_enemy2_target_arrow.offset_top = -34.0 + arr_bob
				_battle_enemy2_target_arrow.offset_bottom = -4.0 + arr_bob
			if _battle_enemy_target_ring != null and _battle_enemy_target_ring.visible:
				_battle_enemy_target_ring.modulate = Color(1.0, 1.0, 1.0, ring_pulse)
				_battle_enemy_target_ring.scale = Vector2(ring_sc, ring_sc)
			if _battle_enemy2_target_ring != null and _battle_enemy2_target_ring.visible:
				_battle_enemy2_target_ring.modulate = Color(1.0, 1.0, 1.0, ring_pulse)
				_battle_enemy2_target_ring.scale = Vector2(ring_sc, ring_sc)
			if _battle_player_active_ring != null and _battle_player_active_ring.visible:
				_battle_player_active_ring.modulate = Color(1.0, 1.0, 1.0, ring_pulse)
				_battle_player_active_ring.scale = Vector2(ring_sc, ring_sc)
			if _battle_player2_active_ring != null and _battle_player2_active_ring.visible:
				_battle_player2_active_ring.modulate = Color(1.0, 1.0, 1.0, ring_pulse)
				_battle_player2_active_ring.scale = Vector2(ring_sc, ring_sc)

		# Animate Second Player Sprite in 2-VS-2 Double Battles!
		if _battle_is_player_double() and _battle_player2_sprite != null and _battle_p_slots.size() >= 2:
			var p2_wk_i: int = _battle_p_slots[1]
			var p2_alive := p2_wk_i >= 0 and p2_wk_i < GameState.party.size() and int(GameState.party[p2_wk_i]["hp"]) > 0
			var p2_lx := 0.0
			var p2_ly := 0.0
			var p2_rot := 0.0
			var p2_sx := 1.0
			var p2_sy := 1.0
			if _battle_p2_charge_t > 0.0:
				var cp2 := 1.0 - (_battle_p2_charge_t / maxf(0.1, _battle_p2_charge_dur))
				var is_lp2 := _battle_p2_charge_style in ["pounce", "ember_dash"]
				if cp2 < 0.22:
					var wp2 := sin((cp2 / 0.22) * PI * 0.5)
					p2_lx = -24.0 * wp2; p2_ly = 6.0 * wp2; p2_rot = -8.0 * wp2
					p2_sx = lerpf(1.0, 1.12, wp2); p2_sy = lerpf(1.0, 0.86, wp2)
				elif cp2 < 0.50:
					var sp2 := (cp2 - 0.22) / 0.28
					p2_lx = lerpf(-24.0, arena_span, pow(sp2, 1.55))
					p2_ly = (-sin(sp2 * PI) * 52.0) if is_lp2 else (-absf(sin(sp2 * PI * 2.0)) * 12.0)
					p2_rot = lerpf(-6.0, 16.0, sp2); p2_sx = 1.14; p2_sy = 0.90
				elif cp2 < 0.60:
					p2_lx = arena_span; p2_ly = 2.0; p2_rot = 14.0; p2_sx = 0.90; p2_sy = 1.10
				else:
					var rp2 := (cp2 - 0.60) / 0.40
					p2_lx = lerpf(arena_span, 0.0, 1.0 - pow(1.0 - rp2, 2.2))
					p2_ly = -sin(rp2 * PI) * 56.0; p2_rot = -sin(rp2 * PI) * 11.0
			elif _battle_p2_lunge > 0.84:
				p2_lx = -16.0 * ((_battle_p2_lunge - 0.84) / 0.16)
			elif _battle_p2_lunge > 0.0:
				var lup2 := _battle_p2_lunge / 0.84
				p2_lx = sin(lup2 * PI) * 60.0; p2_ly = -sin(lup2 * PI) * 15.0; p2_rot = sin(_battle_p2_lunge * PI) * 6.5
			var p2_hsq := sin(clampf(_battle_p2_hit, 0.0, 1.0) * PI)
			var p2_dx := p2_lx - _battle_p2_hit * 44.0 + sin(_battle_p2_hit * PI * 6.0) * 8.0 * _battle_p2_hit
			if p2_alive:
				_battle_player2_sprite.position = Vector2(p2_dx, (0.0 if _battle_p2_charge_t > 0.0 else bob_p2) + p2_ly)
				_battle_player2_sprite.rotation_degrees = p2_rot - _battle_p2_hit * 13.0
				_battle_player2_sprite.scale = Vector2(_battle_p2_base_sc * p2_sx * (1.0 - p2_hsq * 0.14), _battle_p2_base_sc * p2_sy * (1.0 + p2_hsq * 0.14))
			if _battle_p2_hit > 0.68:
				_battle_player2_sprite.modulate = Color(2.6, 2.6, 2.8, 1.0)
			elif _battle_p2_hit > 0.05:
				_battle_player2_sprite.modulate = Color(1.0, 0.50, 0.48, 1.0)
			elif _battle_p2_lunge > 0.35 and p2_alive:
				var glp2 := sin(((_battle_p2_lunge - 0.35) / 0.65) * PI) * 0.55
				_battle_player2_sprite.modulate = Color(1.0 + _battle_p2_cast_col.r * glp2, 1.0 + _battle_p2_cast_col.g * glp2, 1.0 + _battle_p2_cast_col.b * glp2, 1.0)
			elif p2_alive:
				_battle_player2_sprite.modulate = Color(1, 1, 1, 1)
		if _battle_enemy_prism_box.visible:
			if _battle_prism_state == "shaking":
				_battle_enemy_prism_icon.rotation_degrees = sin(_battle_anim_t * 16.0) * 20.0
			else:
				_battle_enemy_prism_icon.rotation_degrees = 0.0
		if _battle_shake_t > 0.0:
			_battle_shake_t = maxf(0.0, _battle_shake_t - delta)
			var shk := clampf(_battle_shake_t / 0.28, 0.0, 1.2)
			_battle_arena_stage.position = Vector2(sin(_battle_anim_t * 68.0) * _battle_shake_amp * shk, cos(_battle_anim_t * 58.0) * (_battle_shake_amp * 0.62) * shk)
		else:
			_battle_arena_stage.position = Vector2.ZERO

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

	_food_buff_tick += delta
	if _food_buff_tick >= 0.5:
		_food_buff_tick = 0.0
		_refresh_food_buff_pill()

	if _fish_active:
		if not GameState.is_fishing_rod_equipped():
			stop_fishing()
			return
		if _fish_phase == "waiting":
			_fish_wait_timer -= delta
			var pct := clampf((1.0 - _fish_wait_timer / maxf(0.2, _fish_cycle_dur)) * 100.0, 0.0, 100.0)
			_fish_progress_bar.value = pct
			if _fish_wait_timer <= 0.0:
				var bite_odds := _get_fishing_bite_chance()
				if randf() < bite_odds:
					_fish_phase = "reeling"
					_fish_reel_timer = 0.78
					_fish_progress_bar.value = 100.0
					_style_bar(_fish_progress_bar, Color(0.98, 0.80, 0.24))
					_fish_status.text = "BITE! Reeling in..."
					_play_xp_chime(true)
					AudioManager.splash()
					fishing_state_changed.emit(true, "reeling", true)
				else:
					# Gentle nibble miss — line stays right in the active spot and rolls again!
					_fish_cycle_dur = _get_fishing_cycle_duration()
					_fish_wait_timer = _fish_cycle_dur
					_fish_progress_bar.value = 0.0
					var active_b := GameState.active_bait_id
					if active_b != "none" and int(GameState.inventory.get(active_b, 0)) <= 0:
						active_b = "none"
					if active_b == "none":
						_fish_status.text = "No snag (%d%%) — try bait!" % int(round(bite_odds * 100.0))
					else:
						_fish_status.text = "Nibble missed... waiting..."
		elif _fish_phase == "reeling":
			_fish_reel_timer -= delta
			if _fish_reel_timer <= 0.0:
				_resolve_fishing_catch()
				return
		elif _fish_phase == "wildkin_leap":
			_fish_wait_timer -= delta
			if _fish_wait_timer <= 0.0:
				var pw := _fish_pending_wildkin
				stop_fishing()
				if not pw.is_empty():
					start_wild_battle(str(pw["species_id"]), int(pw["level"]), int(pw.get("bonus_gold", 0)), "water")
				return
		elif _fish_phase == "cooldown":
			_fish_wait_timer -= delta
			if _fish_wait_timer <= 0.0:
				_fish_phase = "waiting"
				_fish_cycle_dur = _get_fishing_cycle_duration()
				_fish_wait_timer = _fish_cycle_dur
				_fish_progress_bar.value = 0.0
				_style_bar(_fish_progress_bar, Color(0.24, 0.72, 0.94))
				_fish_status.text = "Waiting for bite..."
				fishing_state_changed.emit(true, "waiting", false)

func _toggle_fullscreen_mode() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_F11 or (ke.alt_pressed and (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER))):
			_toggle_fullscreen_mode()
			get_viewport().set_input_as_handled()
			return
		if ke.pressed and not ke.echo and ke.keycode == KEY_M and not _battle_active and (_dialogue_box == null or not _dialogue_box.visible):
			if _world_map_overlay != null and _world_map_overlay.visible:
				AudioManager.blip()
				close_all_modals(true)
			elif not _any_modal_open:
				open_world_map()
			get_viewport().set_input_as_handled()
			return
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE and _world_map_overlay != null and _world_map_overlay.visible:
			AudioManager.blip()
			close_all_modals(true)
			get_viewport().set_input_as_handled()
			return
		if ke.pressed and not ke.echo and not _any_modal_open and not _battle_active and (_dialogue_box == null or not _dialogue_box.visible) and GameState.tool_belt_capacity > 0:
			match ke.keycode:
				KEY_1:
					if GameState.tool_belt_capacity >= 1:
						_on_tool_belt_slot_activated(0)
						get_viewport().set_input_as_handled()
						return
				KEY_2:
					if GameState.tool_belt_capacity >= 2:
						_on_tool_belt_slot_activated(1)
						get_viewport().set_input_as_handled()
						return
				KEY_3:
					if GameState.tool_belt_capacity >= 3:
						_on_tool_belt_slot_activated(2)
						get_viewport().set_input_as_handled()
						return
				KEY_4:
					if GameState.tool_belt_capacity >= 4:
						_on_tool_belt_slot_activated(3)
						get_viewport().set_input_as_handled()
						return
				KEY_5:
					if GameState.tool_belt_capacity >= 5:
						_on_tool_belt_slot_activated(4)
						get_viewport().set_input_as_handled()
						return
	if _hunt_aim_active:
		if event is InputEventKey:
			var hk := event as InputEventKey
			if hk.pressed and not hk.echo:
				if hk.keycode == KEY_SPACE or hk.keycode == KEY_E or hk.keycode == KEY_ENTER:
					_release_hunting_aim_shot()
					get_viewport().set_input_as_handled()
					return
				elif hk.keycode == KEY_ESCAPE:
					close_hunting_aim_bar(true)
					get_viewport().set_input_as_handled()
					return
	if _tool_preview_overlay != null and is_instance_valid(_tool_preview_overlay) and _tool_preview_overlay.visible:
		if event is InputEventKey:
			var tk := event as InputEventKey
			if tk.pressed and not tk.echo and tk.keycode == KEY_ESCAPE:
				AudioManager.blip()
				close_tool_preview_modal()
				get_viewport().set_input_as_handled()
				return
	if _hunt_loot_panel != null and _hunt_loot_panel.visible and not _battle_active:
		if event is InputEventKey:
			var lk := event as InputEventKey
			if lk.pressed and not lk.echo:
				if lk.keycode == KEY_ESCAPE:
					close_hunting_loot_modal()
					get_viewport().set_input_as_handled()
					return
				elif lk.keycode == KEY_SPACE or lk.keycode == KEY_E:
					var cap_bid := _hunt_loot_bag_id
					close_hunting_loot_modal()
					if not cap_bid.is_empty():
						hunting_loot_take_all_requested.emit(cap_bid)
					get_viewport().set_input_as_handled()
					return
	if _any_modal_open and not _battle_active and event.is_action_pressed("cancel"):
		close_all_modals(true)
		get_viewport().set_input_as_handled()
	elif _fish_active and event.is_action_pressed("cancel"):
		stop_fishing()
		get_viewport().set_input_as_handled()
	elif ((_wc_panel != null and _wc_panel.visible) or (_local_player != null and is_instance_valid(_local_player) and _local_player.is_chopping)) and event.is_action_pressed("cancel"):
		if _local_player != null and is_instance_valid(_local_player):
			if _local_player.has_method("set_chopping_stance"):
				_local_player.set_chopping_stance(false)
			if _local_player.has_signal("chopping_cancelled"):
				_local_player.chopping_cancelled.emit()
		set_woodcutting_dock(false)
		get_viewport().set_input_as_handled()
	elif ((_harv_panel != null and _harv_panel.visible) or (_local_player != null and is_instance_valid(_local_player) and _local_player.is_harvesting)) and event.is_action_pressed("cancel"):
		if _local_player != null and is_instance_valid(_local_player):
			if _local_player.has_method("set_harvesting_stance"):
				_local_player.set_harvesting_stance(false)
			if _local_player.has_signal("harvesting_cancelled"):
				_local_player.harvesting_cancelled.emit()
		set_harvesting_dock(false)
		get_viewport().set_input_as_handled()
	elif ((_mine_panel != null and _mine_panel.visible) or (_local_player != null and is_instance_valid(_local_player) and _local_player.is_mining)) and event.is_action_pressed("cancel"):
		if _local_player != null and is_instance_valid(_local_player):
			if _local_player.has_method("set_mining_stance"):
				_local_player.set_mining_stance(false)
			if _local_player.has_signal("mining_cancelled"):
				_local_player.mining_cancelled.emit()
		set_mining_dock(false)
		get_viewport().set_input_as_handled()
	elif ((_cook_panel != null and _cook_panel.visible) or (_local_player != null and is_instance_valid(_local_player) and _local_player.is_cooking)) and event.is_action_pressed("cancel"):
		if _local_player != null and is_instance_valid(_local_player):
			if _local_player.has_method("set_cooking_stance"):
				_local_player.set_cooking_stance(false)
			if _local_player.has_signal("cooking_cancelled"):
				_local_player.cooking_cancelled.emit()
		cooking_dock_stop_requested.emit()
		set_cooking_dock(false)
		get_viewport().set_input_as_handled()

# ==============================================================================
# HUNTING UI: BAIT PICKER FOR DEPLOYABLE TRAPS & STEADY-AIM BOW SHOT BAR
# ==============================================================================
func open_trap_bait_modal(trap_id: String) -> void:
	var tmeta := GameState.get_hunting_trap_tier(trap_id)
	if tmeta.is_empty():
		return
	var tr_nm := str(tmeta["name"])
	var max_t := GameState.get_max_hunting_traps()
	_open_window("Set %s  (%d / %d Active Traps)" % [tr_nm, GameState.active_traps.size(), max_t], "trap_bait", false, false)

	var pref := str(tmeta.get("preferred_diet", "herb"))
	var needs_water := bool(tmeta.get("requires_water_edge", false))
	var intro := Label.new()
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD
	if needs_water:
		intro.text = "Set near any river or pond bank (within 5.5m of water) to trap Live River Frogs & rare Golden Bullfrogs (~%ds wait). Ideal bait: River Worms, Meadow Crickets, or Honeyed Grubs (forage from Mossy Hollow Logs or buy from Barnaby)!" % int(round(float(tmeta.get("catch_s", 42.0))))
	else:
		intro.text = "Pick food bait from your pack to lure prey (~%ds wait). Preferred diet (%s) gives higher catch odds & faster lure! Traps are always returned when collected." % [int(round(float(tmeta.get("catch_s", 50.0)))), pref.to_upper()]
	intro.add_theme_font_size_override("font_size", 13)
	intro.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72))
	_window_body.add_child(intro)

	var any_bait := false
	for bait_id in GameState.HUNTING_BAIT_DB.keys():
		var have := GameState.get_available_ingredient_count(str(bait_id))
		if have <= 0:
			continue
		var bmeta: Dictionary = GameState.HUNTING_BAIT_DB[bait_id]
		var bdiet := str(bmeta.get("diet", "herb"))
		# Keep bait choices logical & coherent: frog traps take insects (+ sunberries fallback); land traps take land foods!
		if pref == "insect":
			if bdiet != "insect" and str(bait_id) != "sunberries":
				continue
		elif bdiet == "insect":
			continue
		any_bait = true
		var imeta: Dictionary = GameState.ITEMS_DB.get(bait_id, {})
		var is_match := (pref == bdiet) or (pref == "fish_meat" and bdiet in ["fish_meat", "meat"]) or (pref == "fruit" and bdiet in ["fruit", "herb"])

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.22, 0.19, 0.12) if is_match else Color(0.16, 0.14, 0.11), Color(0.96, 0.80, 0.36) if is_match else Color(0.46, 0.40, 0.30), 9, 2 if is_match else 1))
		_window_body.add_child(card)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		card.add_child(r)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s  (x%d)   •   %s" % [str(imeta.get("name", bait_id)), have, "★ Ideal Bait!" if is_match else "Usable Bait"]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if is_match else Color(0.84, 0.80, 0.72))
		r.add_child(lbl)

		var bid_cap := str(bait_id)
		var btn := _make_btn("Set Trap Here", Color(0.32, 0.46, 0.18), Color(0.96, 0.82, 0.38))
		btn.custom_minimum_size = Vector2(126, 30)
		btn.pressed.connect(func():
			AudioManager.confirm()
			close_all_modals(true)
			place_trap_requested.emit(trap_id, bid_cap)
		)
		r.add_child(btn)

	if not any_bait:
		var none_l := Label.new()
		none_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		if pref == "insect":
			none_l.text = "No frog trap bait in your pack yet! Forage River Worms, Meadow Crickets, or Honeyed Grubs from Mossy Hollow Logs (Harvesting Lv.5) or pick them up from Angler Barnaby."
		else:
			none_l.text = "No trap bait food in your pack yet! Gather Sunberries / Apples, catch regular Brook Perch / Trout, or hunt Raw Rabbit / Venison to bait traps."
		none_l.add_theme_font_size_override("font_size", 13)
		none_l.add_theme_color_override("font_color", Color(0.94, 0.68, 0.56))
		_window_body.add_child(none_l)

func is_hunting_loot_open() -> bool:
	return _hunt_loot_panel != null and _hunt_loot_panel.visible

func close_hunting_loot_modal() -> void:
	if _hunt_loot_panel != null:
		_hunt_loot_panel.visible = false
	if _book_overlay != null:
		_book_overlay.visible = false
	if _world_map_overlay != null:
		_world_map_overlay.visible = false
	_book_flipping = false
	close_tool_preview_modal()
	if _battle_wayfarer_box != null:
		_battle_wayfarer_box.visible = false
	_hunt_loot_bag_id = ""
	if _active_window_kind == "hunting_loot":
		_active_window_kind = ""

func open_hunting_loot_modal(bag_id: String, loot: Dictionary, anchor_screen_pos: Vector2 = Vector2.ZERO) -> void:
	var prey_nm := str(loot.get("prey_name", "Wild Game"))
	var items: Array = loot.get("items", [])
	var is_crit := bool(loot.get("clean_crit", false))
	var xp_amt := int(loot.get("xp", 32)) if not bool(loot.get("xp_claimed", false)) else 0

	if _hunt_loot_panel == null:
		_hunt_loot_panel = PanelContainer.new()
		_hunt_loot_panel.name = "CompactHuntingLootPopup"
		_hunt_loot_panel.custom_minimum_size = Vector2(288, 0)
		var psb := _make_panel_style(Color(0.11, 0.09, 0.07, 0.95), Color(0.95, 0.78, 0.34), 10, 2)
		psb.content_margin_left = 10; psb.content_margin_right = 10
		psb.content_margin_top = 8; psb.content_margin_bottom = 9
		_hunt_loot_panel.add_theme_stylebox_override("panel", psb)
		add_child(_hunt_loot_panel)

		var root_v := VBoxContainer.new()
		root_v.add_theme_constant_override("separation", 6)
		_hunt_loot_panel.add_child(root_v)

		var hdr := HBoxContainer.new()
		hdr.add_theme_constant_override("separation", 6)
		root_v.add_child(hdr)

		_hunt_loot_title = Label.new()
		_hunt_loot_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hunt_loot_title.add_theme_font_size_override("font_size", 14)
		_hunt_loot_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
		hdr.add_child(_hunt_loot_title)

		_hunt_loot_badge = Label.new()
		_hunt_loot_badge.add_theme_font_size_override("font_size", 11)
		_hunt_loot_badge.add_theme_color_override("font_color", Color(0.98, 0.80, 0.30))
		hdr.add_child(_hunt_loot_badge)

		var x_btn := _make_btn("✕", Color(0.34, 0.16, 0.14), Color(0.86, 0.48, 0.44))
		x_btn.custom_minimum_size = Vector2(22, 22)
		x_btn.add_theme_font_size_override("font_size", 11)
		x_btn.tooltip_text = "Close [Esc]"
		x_btn.pressed.connect(func():
			AudioManager.blip()
			close_hunting_loot_modal()
		)
		hdr.add_child(x_btn)

		var div := ColorRect.new()
		div.custom_minimum_size = Vector2(0, 1)
		div.color = Color(0.58, 0.46, 0.24, 0.45)
		root_v.add_child(div)

		_hunt_loot_list = VBoxContainer.new()
		_hunt_loot_list.add_theme_constant_override("separation", 4)
		root_v.add_child(_hunt_loot_list)

		_hunt_loot_all_btn = _make_btn("Loot All", Color(0.46, 0.30, 0.09), Color(1.0, 0.84, 0.36))
		_hunt_loot_all_btn.custom_minimum_size = Vector2(0, 30)
		_hunt_loot_all_btn.add_theme_font_size_override("font_size", 13)
		_hunt_loot_all_btn.pressed.connect(func():
			var cap_b := _hunt_loot_bag_id
			close_hunting_loot_modal()
			if not cap_b.is_empty():
				hunting_loot_take_all_requested.emit(cap_b)
		)
		root_v.add_child(_hunt_loot_all_btn)

	# Close any large fullscreen windows silently without blocking the world with a huge overlay
	if _window_panel.visible:
		_window_panel.visible = false
		_set_modal_open(false)
	_active_window_kind = "hunting_loot"
	_hunt_loot_bag_id = bag_id
	_hunt_loot_title.text = prey_nm
	var badge_parts: Array[String] = []
	if is_crit:
		badge_parts.append("★ Crit")
	if xp_amt > 0:
		badge_parts.append("+%d XP" % xp_amt)
	_hunt_loot_badge.text = " • ".join(badge_parts)

	for c in _hunt_loot_list.get_children():
		c.queue_free()

	if items.is_empty():
		close_hunting_loot_modal()
		return

	for i in range(items.size()):
		var entry: Dictionary = items[i]
		var iid := str(entry.get("id", ""))
		var qty := int(entry.get("qty", 1))
		var imeta: Dictionary = GameState.ITEMS_DB.get(iid, {})
		var is_gold := (str(imeta.get("kind", "")) == "trophy") or bool(imeta.get("perfected", false))
		var gold_val := int(imeta.get("sell", imeta.get("sell_gold", 0)))

		# Direct click-to-loot RPG item row (hover glows gold, click anywhere on the item to loot!)
		var slot_btn := Button.new()
		slot_btn.custom_minimum_size = Vector2(268, 44)
		slot_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot_btn.tooltip_text = str(imeta.get("desc", "Click to loot item."))
		var n_sb := _make_panel_style(Color(0.20, 0.16, 0.10, 0.96) if is_gold else Color(0.16, 0.13, 0.10, 0.94), Color(0.95, 0.78, 0.34) if is_gold else Color(0.42, 0.35, 0.25), 7, 1)
		var h_sb := _make_panel_style(Color(0.30, 0.24, 0.13, 1.0) if is_gold else Color(0.24, 0.20, 0.14, 1.0), Color(1.0, 0.88, 0.44), 7, 2)
		var p_sb := _make_panel_style(Color(0.36, 0.28, 0.14, 1.0), Color(1.0, 0.92, 0.56), 7, 2)
		slot_btn.add_theme_stylebox_override("normal", n_sb)
		slot_btn.add_theme_stylebox_override("hover", h_sb)
		slot_btn.add_theme_stylebox_override("pressed", p_sb)
		slot_btn.add_theme_stylebox_override("focus", h_sb)
		var idx_cap := i
		slot_btn.pressed.connect(func():
			hunting_loot_take_one_requested.emit(bag_id, idx_cap)
		)
		_hunt_loot_list.add_child(slot_btn)

		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 7; hb.offset_right = -9; hb.offset_top = 4; hb.offset_bottom = -4
		hb.add_theme_constant_override("separation", 9)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_btn.add_child(hb)

		var ico_box := PanelContainer.new()
		ico_box.custom_minimum_size = Vector2(34, 34)
		ico_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var isb := _make_panel_style(Color(0.10, 0.08, 0.06, 0.95), Color(0.86, 0.70, 0.30) if is_gold else Color(0.38, 0.32, 0.24), 5, 1)
		isb.content_margin_left = 2; isb.content_margin_right = 2; isb.content_margin_top = 2; isb.content_margin_bottom = 2
		ico_box.add_theme_stylebox_override("panel", isb)
		hb.add_child(ico_box)

		var ico := TextureRect.new()
		ico.custom_minimum_size = Vector2(28, 28)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var itex := GameState.get_item_icon(iid)
		if itex != null:
			ico.texture = itex
		ico_box.add_child(ico)

		var mid_v := VBoxContainer.new()
		mid_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_v.alignment = BoxContainer.ALIGNMENT_CENTER
		mid_v.add_theme_constant_override("separation", 0)
		mid_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(mid_v)

		var nm_l := Label.new()
		nm_l.text = "%s%s" % ["★ " if is_gold else "", str(imeta.get("name", iid))]
		nm_l.add_theme_font_size_override("font_size", 13)
		nm_l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.46) if is_gold else Color(0.98, 0.95, 0.88))
		nm_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_v.add_child(nm_l)

		var sub_l := Label.new()
		var sub_tag := "Perfected • %dg" % gold_val if bool(imeta.get("perfected", false)) else ("Trophy • %dg" % gold_val if str(imeta.get("kind", "")) == "trophy" else ("%dg" % gold_val if gold_val > 0 else "Click to loot"))
		sub_l.text = sub_tag
		sub_l.add_theme_font_size_override("font_size", 10)
		sub_l.add_theme_color_override("font_color", Color(0.86, 0.76, 0.48) if is_gold else Color(0.72, 0.68, 0.58))
		sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_v.add_child(sub_l)

		var qty_l := Label.new()
		qty_l.text = "×%d" % qty
		qty_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		qty_l.add_theme_font_size_override("font_size", 13)
		qty_l.add_theme_color_override("font_color", Color(0.98, 0.90, 0.64))
		qty_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(qty_l)

	_hunt_loot_all_btn.text = "Loot All"
	_hunt_loot_panel.reset_size()
	var vp := get_viewport().get_visible_rect().size
	var min_sz := _hunt_loot_panel.get_combined_minimum_size()
	var pw := maxf(288.0, min_sz.x)
	var ph := maxf(88.0 + float(items.size()) * 48.0, min_sz.y)
	_hunt_loot_panel.position = Vector2((vp.x - pw) * 0.5, (vp.y - ph) * 0.5)
	_hunt_loot_panel.visible = true

func open_hunting_aim_bar(prey_uid: String, prey_name: String, bow_name: String, arrow_name: String, aim_speed: float = 1.45, hit_half: float = 0.25, crit_half: float = 0.08) -> void:
	if _hunt_aim_panel == null:
		_hunt_aim_panel = PanelContainer.new()
		_hunt_aim_panel.name = "HuntingSteadyAimBar"
		_hunt_aim_panel.custom_minimum_size = Vector2(252, 0)
		_hunt_aim_panel.size = Vector2(252, 86)
		var sb := _make_panel_style(Color(0.12, 0.09, 0.07, 0.92), Color(0.96, 0.78, 0.34), 10, 2)
		sb.content_margin_left = 10; sb.content_margin_right = 10; sb.content_margin_top = 6; sb.content_margin_bottom = 7
		_hunt_aim_panel.add_theme_stylebox_override("panel", sb)
		add_child(_hunt_aim_panel)

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		_hunt_aim_panel.add_child(v)

		var hdr_row := HBoxContainer.new()
		hdr_row.add_theme_constant_override("separation", 4)
		v.add_child(hdr_row)

		_hunt_aim_title = Label.new()
		_hunt_aim_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hunt_aim_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hunt_aim_title.add_theme_font_size_override("font_size", 12)
		_hunt_aim_title.add_theme_color_override("font_color", Color(1.0, 0.92, 0.58))
		hdr_row.add_child(_hunt_aim_title)

		var b_cancel := _make_btn("✕", Color(0.36, 0.16, 0.14), Color(0.92, 0.52, 0.46))
		b_cancel.custom_minimum_size = Vector2(22, 20)
		b_cancel.add_theme_font_size_override("font_size", 11)
		b_cancel.tooltip_text = "Cancel Shot [Esc]"
		b_cancel.pressed.connect(func():
			AudioManager.blip()
			close_hunting_aim_bar(true)
		)
		hdr_row.add_child(b_cancel)

		_hunt_aim_track = Control.new()
		_hunt_aim_track.custom_minimum_size = Vector2(228, 15)
		_hunt_aim_track.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_hunt_aim_track.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_release_hunting_aim_shot()
		)
		v.add_child(_hunt_aim_track)

		var bg := ColorRect.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.color = Color(0.24, 0.14, 0.10, 1.0)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hunt_aim_track.add_child(bg)

		_hunt_aim_good_z = ColorRect.new()
		_hunt_aim_good_z.set_anchors_preset(Control.PRESET_FULL_RECT)
		_hunt_aim_good_z.anchor_left = 0.25; _hunt_aim_good_z.anchor_right = 0.75
		_hunt_aim_good_z.color = Color(0.24, 0.60, 0.28, 0.92)
		_hunt_aim_good_z.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hunt_aim_track.add_child(_hunt_aim_good_z)

		_hunt_aim_bull_z = ColorRect.new()
		_hunt_aim_bull_z.set_anchors_preset(Control.PRESET_FULL_RECT)
		_hunt_aim_bull_z.anchor_left = 0.42; _hunt_aim_bull_z.anchor_right = 0.58
		_hunt_aim_bull_z.color = Color(1.0, 0.84, 0.24, 0.98)
		_hunt_aim_bull_z.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hunt_aim_track.add_child(_hunt_aim_bull_z)

		_hunt_aim_cursor = ColorRect.new()
		_hunt_aim_cursor.size = Vector2(7, 19)
		_hunt_aim_cursor.position = Vector2(0, -2)
		_hunt_aim_cursor.color = Color(1.0, 1.0, 1.0, 1.0)
		_hunt_aim_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hunt_aim_track.add_child(_hunt_aim_cursor)

		var btn_row := HBoxContainer.new()
		btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(btn_row)

		var b_fire := _make_btn("LOOSE ARROW  [Space]", Color(0.54, 0.28, 0.10), Color(1.0, 0.84, 0.36))
		b_fire.custom_minimum_size = Vector2(168, 24)
		b_fire.add_theme_font_size_override("font_size", 11)
		b_fire.pressed.connect(_release_hunting_aim_shot)
		btn_row.add_child(b_fire)

	_hunt_aim_active = true
	_hunt_aim_prey_uid = prey_uid
	_hunt_aim_pos = 0.05
	_hunt_aim_dir = 1.0
	_hunt_aim_speed = clampf(aim_speed, 0.62, 2.2)
	if _hunt_aim_good_z != null:
		_hunt_aim_good_z.anchor_left = clampf(0.5 - hit_half, 0.06, 0.44)
		_hunt_aim_good_z.anchor_right = clampf(0.5 + hit_half, 0.56, 0.94)
	if _hunt_aim_bull_z != null:
		_hunt_aim_bull_z.anchor_left = clampf(0.5 - crit_half, 0.30, 0.46)
		_hunt_aim_bull_z.anchor_right = clampf(0.5 + crit_half, 0.54, 0.70)
	_hunt_aim_title.text = "%s" % prey_name.to_upper()
	_hunt_aim_panel.tooltip_text = "%s • %s" % [bow_name, arrow_name]
	_hunt_aim_panel.visible = true

func update_hunting_aim_screen_pos(player_foot_screen_pos: Vector2) -> void:
	if _hunt_aim_panel == null or not _hunt_aim_panel.visible:
		return
	var vp := get_viewport().get_visible_rect().size
	var pw := maxf(252.0, _hunt_aim_panel.size.x)
	var ph := maxf(84.0, _hunt_aim_panel.size.y)
	var x := clampf(player_foot_screen_pos.x - pw * 0.5, 16.0, vp.x - pw - 16.0)
	var y := clampf(player_foot_screen_pos.y + 18.0, 88.0, vp.y - ph - 74.0)
	_hunt_aim_panel.position = Vector2(x, y)

func _release_hunting_aim_shot() -> void:
	if not _hunt_aim_active:
		return
	var dist_from_center := absf(_hunt_aim_pos - 0.5) * 2.0
	var aim_quality := clampf(1.0 - dist_from_center, 0.0, 1.0)
	var uid := _hunt_aim_prey_uid
	close_hunting_aim_bar(false)
	hunting_shot_released.emit(uid, aim_quality)

func close_hunting_aim_bar(emit_cancel: bool = false) -> void:
	var was_act := _hunt_aim_active
	_hunt_aim_active = false
	_hunt_aim_prey_uid = ""
	if _hunt_aim_panel != null:
		_hunt_aim_panel.visible = false
	if emit_cancel and was_act:
		hunting_aim_cancelled.emit()

func _make_hunter_heart_tex(filled: bool) -> ImageTexture:
	const SZ := 28
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(SZ):
		for x in range(SZ):
			# Classic crisp parametric heart curve centered in 28x28
			var nx := (float(x) - 13.5) / 10.6
			var ny := -(float(y) - 14.2) / 10.6
			var a := nx * nx + ny * ny - 0.88
			var val := a * a * a - nx * nx * ny * ny * ny
			if val <= 0.0:
				var edge := clampf(-val * 3.8, 0.0, 1.0)
				if filled:
					var spec := 1.0 if (nx < -0.10 and ny > 0.14 and (nx + 0.36) * (nx + 0.36) + (ny - 0.36) * (ny - 0.36) < 0.085) else 0.0
					var col := Color(0.92, 0.18, 0.22, 1.0).lerp(Color(0.68, 0.09, 0.14, 1.0), clampf(-ny * 0.5 + 0.35, 0.0, 1.0))
					if edge < 0.28:
						col = Color(0.36, 0.05, 0.08, 1.0)
					elif spec > 0.5:
						col = Color(1.0, 0.78, 0.80, 1.0)
					img.set_pixel(x, y, col)
				else:
					var col_e := Color(0.24, 0.18, 0.18, 0.88) if edge >= 0.28 else Color(0.56, 0.38, 0.34, 0.92)
					img.set_pixel(x, y, col_e)
	return ImageTexture.create_from_image(img)

func _ensure_hunter_vitality_ui() -> void:
	if _hunter_vit_panel != null:
		return
	_hunter_vit_heart_full_tex = _make_hunter_heart_tex(true)
	_hunter_vit_heart_empty_tex = _make_hunter_heart_tex(false)

	_hunter_vit_panel = PanelContainer.new()
	_hunter_vit_panel.name = "HunterVitalityBar"
	_hunter_vit_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hunter_vit_panel.offset_left = -146; _hunter_vit_panel.offset_right = 146
	_hunter_vit_panel.offset_top = -54; _hunter_vit_panel.offset_bottom = -12
	_hunter_vit_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _make_panel_style(Color(0.14, 0.10, 0.09, 0.94), Color(0.92, 0.36, 0.32), 11, 2)
	sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 5; sb.content_margin_bottom = 5
	_hunter_vit_panel.add_theme_stylebox_override("panel", sb)
	_hunter_vit_panel.visible = false
	add_child(_hunter_vit_panel)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	_hunter_vit_panel.add_child(row)

	var title_l := Label.new()
	title_l.text = "VITALITY"
	title_l.add_theme_font_size_override("font_size", 11)
	title_l.add_theme_color_override("font_color", Color(0.98, 0.84, 0.56))
	row.add_child(title_l)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 4)
	row.add_child(hbox)
	_hunter_vit_hearts.clear()
	for _i in range(GameState.HUNTER_MAX_VITALITY):
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(22, 22)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = _hunter_vit_heart_full_tex
		hbox.add_child(tr)
		_hunter_vit_hearts.append(tr)

	_hunter_vit_status = Label.new()
	_hunter_vit_status.text = ""
	_hunter_vit_status.add_theme_font_size_override("font_size", 11)
	_hunter_vit_status.add_theme_color_override("font_color", Color(1.0, 0.54, 0.44))
	row.add_child(_hunter_vit_status)

	_hunter_hit_flash = ColorRect.new()
	_hunter_hit_flash.name = "HunterHitFlash"
	_hunter_hit_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hunter_hit_flash.color = Color(0.86, 0.10, 0.08, 0.0)
	_hunter_hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hunter_hit_flash)

	_hunter_ko_overlay = ColorRect.new()
	_hunter_ko_overlay.name = "HunterRecoveryOverlay"
	_hunter_ko_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hunter_ko_overlay.color = Color(0.05, 0.04, 0.06, 0.0)
	_hunter_ko_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hunter_ko_overlay.visible = false
	add_child(_hunter_ko_overlay)

	_hunter_ko_label = Label.new()
	_hunter_ko_label.set_anchors_preset(Control.PRESET_CENTER)
	_hunter_ko_label.offset_left = -280; _hunter_ko_label.offset_right = 280
	_hunter_ko_label.offset_top = -44; _hunter_ko_label.offset_bottom = 44
	_hunter_ko_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hunter_ko_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hunter_ko_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_hunter_ko_label.add_theme_font_size_override("font_size", 22)
	_hunter_ko_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	_hunter_ko_overlay.add_child(_hunter_ko_label)

func update_hunter_vitality_ui(cur_hearts: int, max_hearts: int, predator_charging: bool, regen_left_s: float = -1.0) -> void:
	_ensure_hunter_vitality_ui()
	var should_show := predator_charging or cur_hearts < max_hearts
	if _battle_active or (_cutscene_overlay != null and _cutscene_overlay.visible):
		should_show = false
	_hunter_vit_panel.visible = should_show
	if not should_show:
		return
	for i in range(_hunter_vit_hearts.size()):
		_hunter_vit_hearts[i].texture = _hunter_vit_heart_full_tex if i < cur_hearts else _hunter_vit_heart_empty_tex
	var sb := _hunter_vit_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = Color(1.0, 0.30, 0.24) if predator_charging else Color(0.86, 0.70, 0.36)
	if predator_charging:
		_hunter_vit_status.text = "CHARGING!"
		_hunter_vit_status.add_theme_color_override("font_color", Color(1.0, 0.44, 0.36))
	elif cur_hearts < max_hearts and regen_left_s > 0.0:
		_hunter_vit_status.text = "+1 in %ds" % int(ceil(regen_left_s))
		_hunter_vit_status.add_theme_color_override("font_color", Color(0.68, 0.94, 0.66))
	else:
		_hunter_vit_status.text = "SAFE"
		_hunter_vit_status.add_theme_color_override("font_color", Color(0.88, 0.86, 0.72))

func flash_hunter_damage() -> void:
	_ensure_hunter_vitality_ui()
	_hunter_hit_flash.color.a = 0.34
	var tw := create_tween()
	tw.tween_property(_hunter_hit_flash, "color:a", 0.0, 0.36)

func play_hunter_knockout_fade(predator_name: String, on_recover: Callable) -> void:
	_ensure_hunter_vitality_ui()
	close_hunting_aim_bar()
	_hunter_ko_label.text = "Knocked winded by %s!\nRetreating safely to Sunmeadow Sanctuary..." % predator_name
	_hunter_ko_overlay.color.a = 0.0
	_hunter_ko_overlay.visible = true
	var tw := create_tween()
	tw.tween_property(_hunter_ko_overlay, "color:a", 0.92, 0.45)
	tw.tween_interval(0.95)
	tw.tween_callback(func():
		if on_recover.is_valid():
			on_recover.call()
	)
	tw.tween_property(_hunter_ko_overlay, "color:a", 0.0, 0.45)
	tw.tween_callback(func():
		if is_instance_valid(_hunter_ko_overlay):
			_hunter_ko_overlay.visible = false
	)

# ==============================================================================
# INTERACTIVE SOLARA WORLD MAP OVERLAY ([M] OR TOP BAR "MAP")
# ==============================================================================
func _get_world_map_regions() -> Array[Dictionary]:
	return [
		{
			"id": "sunmeadow_village",
			"name": "Sunmeadow Village",
			"short": "Sunmeadow",
			"nx": 0.51, "ny": 0.77,
			"levels": "Safe Town • Starter Meadows (Lv. 1–3)",
			"waystone_id": "sunmeadow_waystone",
			"desc": "Your pastoral riverside home beneath Highcrest's quiet southern border. Home to Warden's Guildhall (Guildmaster Aldric), Market Square shops, Keeper Orin's Library, and the Sunmeadow Solara Waystone.",
		},
		{
			"id": "route2_willowmist_riverway",
			"name": "Willowmist Riverway",
			"short": "Willowmist",
			"nx": 0.17, "ny": 0.74,
			"levels": "West Route • Wildkin Lv. 2–4",
			"waystone_id": "",
			"desc": "Misty willow-lined riverbanks west of Sunmeadow. Home to Old Garrick's Woodshed (Woodcutting), scenic river fishing bends, and tranquil woodland trails.",
		},
		{
			"id": "route3_amberleaf_foothills",
			"name": "Amberleaf Foothills",
			"short": "Amberleaf",
			"nx": 0.77, "ny": 0.68,
			"levels": "East Route • Wildkin Lv. 3–6",
			"waystone_id": "",
			"desc": "Sunlit golden birch hills east of Sunmeadow featuring copper & iron quarry outcrops, Emberkeeper Torin's Kindling camp, and Alchemist Vespera's foothill cabin.",
		},
		{
			"id": "route1_timberland",
			"name": "Whispering Timberland",
			"short": "Timberland",
			"nx": 0.45, "ny": 0.52,
			"levels": "North Route • Wildkin Lv. 3–5",
			"waystone_id": "",
			"desc": "Dense emerald pine woods north of Sunmeadow housing Whispering Pond & pier, Huntsman Dain's Hunters' Camp, and the carved-rock Northern Pass Archway.",
		},
		{
			"id": "route4_verdant_highlands",
			"name": "Verdant Highlands",
			"short": "Verdant Highlands",
			"nx": 0.46, "ny": 0.28,
			"levels": "Highland Hub • Wildkin Lv. 5–8",
			"waystone_id": "verdant_highlands_waystone",
			"desc": "High emerald valley crossed by turquoise mineral springs and twin arched timber bridges. Houses the Ancient Solara Waystone Shrine (West Bluff) and branches West to Mossveil Hollow & East to Sunstone Ridge.",
		},
		{
			"id": "route6_mossveil_hollow",
			"name": "Mossveil Hollow",
			"short": "Mossveil Hollow",
			"nx": 0.18, "ny": 0.34,
			"levels": "NW Route • Wildkin Lv. 6–10",
			"waystone_id": "",
			"desc": "Misty ancient emerald woodland west of Verdant Highlands. Home to Herbalist Sylvi's Waystation, glowing Twilight Glowcap groves, a Syndicate Excavation Camp, and the Sunken Mossveil Ruins (West Rune Keystone).",
		},
		{
			"id": "route5_sunstone_ridge",
			"name": "Sunstone Ridge",
			"short": "Sunstone Ridge",
			"nx": 0.81, "ny": 0.33,
			"levels": "NE Route • Wildkin Lv. 6–10",
			"waystone_id": "",
			"desc": "Sun-drenched terracotta highland canyons east of Verdant Highlands. Features the Prospectors' Mining Camp (dense Copper/Tin/Iron clusters), hijacked Frontier Caravan Watchpost, and the Ancient Sunstone Cairn (East Rune Keystone).",
		},
		{
			"id": "sunstone_mine_cave",
			"name": "Sunstone Mine Cave",
			"short": "Mine Cave",
			"nx": 0.69, "ny": 0.40,
			"levels": "Underground Galleries • Mining Lv. 22–85",
			"waystone_id": "",
			"desc": "Lantern-lit subterranean mine tunnel beneath Sunstone Ridge overseen by Master Delver Torrik. Packed with clustered Iron, Silver, Gold, Mythril, Sunstone, and rare Ancient Aether Crystal veins.",
		},
		{
			"id": "deep_highlands_pass",
			"name": "Deep Highlands Pass",
			"short": "Deep Highlands",
			"nx": 0.48, "ny": 0.12,
			"levels": "Uncharted Northern Frontier (Next Chapter)",
			"waystone_id": "",
			"desc": "Towering mist-shrouded mountain passes north of the Verdant Highlands where Lieutenant Cael and Commander Vex's Ember Syndicate are gathering.",
		},
	]

func _build_world_map_overlay() -> void:
	_world_map_overlay = Control.new()
	_world_map_overlay.name = "SolaraWorldMapOverlay"
	_world_map_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_world_map_overlay.visible = false
	_world_map_overlay.z_index = 46
	add_child(_world_map_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.03, 0.02, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_world_map_overlay.add_child(dim)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 44
	frame.offset_right = -44
	frame.offset_top = 28
	frame.offset_bottom = -28
	var fstyle := StyleBoxFlat.new()
	fstyle.bg_color = Color(0.14, 0.10, 0.07, 0.98)
	fstyle.border_color = Color(0.84, 0.68, 0.34, 0.95)
	fstyle.set_border_width_all(3)
	fstyle.set_corner_radius_all(12)
	fstyle.content_margin_left = 14
	fstyle.content_margin_right = 14
	fstyle.content_margin_top = 10
	fstyle.content_margin_bottom = 12
	frame.add_theme_stylebox_override("panel", fstyle)
	_world_map_overlay.add_child(frame)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	frame.add_child(root_v)

	# Header bar
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title := Label.new()
	title.text = "ATLAS OF SOLARA — WORLD MAP"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var hint_l := Label.new()
	hint_l.text = "Click any region pin for details & Waystone Fast-Travel  •  [M] / [Esc] Close"
	hint_l.add_theme_font_size_override("font_size", 13)
	hint_l.add_theme_color_override("font_color", Color(0.82, 0.76, 0.62))
	hdr.add_child(hint_l)
	var close_btn := _make_btn("Close [M]", Color(0.42, 0.18, 0.14))
	close_btn.pressed.connect(func():
		AudioManager.blip()
		close_all_modals(true)
	)
	hdr.add_child(close_btn)

	# 16:9 Aspect-Locked Parchment Map Canvas (ensures pins sit pixel-perfectly on every landmark at any resolution!)
	var arc := AspectRatioContainer.new()
	arc.ratio = 16.0 / 9.0
	arc.stretch_mode = AspectRatioContainer.STRETCH_FIT
	arc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(arc)

	_world_map_stage = Control.new()
	_world_map_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_map_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arc.add_child(_world_map_stage)

	var map_tr := TextureRect.new()
	map_tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_tr.texture = GameState.load_crisp_tex("res://assets/textures/solara_world_map.jpg")
	map_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_tr.stretch_mode = TextureRect.STRETCH_SCALE
	_world_map_stage.add_child(map_tr)

	_world_map_pin_btns.clear()
	for reg: Dictionary in _get_world_map_regions():
		var rid: String = str(reg["id"])
		var nx: float = float(reg["nx"])
		var ny: float = float(reg["ny"])
		var pbtn := Button.new()
		pbtn.anchor_left = nx
		pbtn.anchor_right = nx
		pbtn.anchor_top = ny
		pbtn.anchor_bottom = ny
		pbtn.grow_horizontal = Control.GROW_DIRECTION_BOTH
		pbtn.grow_vertical = Control.GROW_DIRECTION_BOTH
		pbtn.offset_left = -74
		pbtn.offset_right = 74
		pbtn.offset_top = -16
		pbtn.offset_bottom = 16
		pbtn.text = str(reg["short"])
		pbtn.add_theme_font_size_override("font_size", 13)
		pbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var cb_sel := func():
			AudioManager.blip()
			_select_world_map_region(rid)
		pbtn.pressed.connect(cb_sel)
		_world_map_stage.add_child(pbtn)
		_world_map_pin_btns[rid] = pbtn

	# Bottom Region Dossier & Waystone Fast-Travel Bar
	var info_panel := PanelContainer.new()
	var istyle := StyleBoxFlat.new()
	istyle.bg_color = Color(0.95, 0.90, 0.76, 0.98)
	istyle.border_color = Color(0.62, 0.46, 0.24, 0.95)
	istyle.set_border_width_all(2)
	istyle.set_corner_radius_all(8)
	istyle.content_margin_left = 14
	istyle.content_margin_right = 14
	istyle.content_margin_top = 8
	istyle.content_margin_bottom = 8
	info_panel.add_theme_stylebox_override("panel", istyle)
	root_v.add_child(info_panel)

	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 14)
	info_panel.add_child(ih)

	var iv := VBoxContainer.new()
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iv.add_theme_constant_override("separation", 2)
	ih.add_child(iv)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 12)
	iv.add_child(top_r)

	_world_map_info_title = Label.new()
	_world_map_info_title.add_theme_font_size_override("font_size", 18)
	_world_map_info_title.add_theme_color_override("font_color", Color(0.20, 0.12, 0.06))
	top_r.add_child(_world_map_info_title)

	_world_map_info_meta = Label.new()
	_world_map_info_meta.add_theme_font_size_override("font_size", 13)
	_world_map_info_meta.add_theme_color_override("font_color", Color(0.36, 0.26, 0.14))
	_world_map_info_meta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	top_r.add_child(_world_map_info_meta)

	_world_map_info_desc = Label.new()
	_world_map_info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_world_map_info_desc.add_theme_font_size_override("font_size", 13)
	_world_map_info_desc.add_theme_color_override("font_color", Color(0.24, 0.18, 0.12))
	iv.add_child(_world_map_info_desc)

	_world_map_warp_btn = _make_btn("Fast-Travel via Waystone", Color(0.14, 0.46, 0.56))
	_world_map_warp_btn.custom_minimum_size = Vector2(220, 44)
	_world_map_warp_btn.visible = false
	_world_map_warp_btn.pressed.connect(func():
		for reg: Dictionary in _get_world_map_regions():
			if str(reg["id"]) == _world_map_selected_id:
				var wsid: String = str(reg.get("waystone_id", ""))
				if not wsid.is_empty():
					close_all_modals(true)
					AudioManager.capture_success()
					GameState.fast_travel_to_waystone(wsid)
				break
	)
	ih.add_child(_world_map_warp_btn)

func open_world_map() -> void:
	if _world_map_overlay == null:
		return
	close_all_modals(true)
	AudioManager.blip()
	_world_map_overlay.visible = true
	_set_modal_open(true)
	var cur_z := GameState.current_zone_id
	_select_world_map_region(cur_z if _world_map_pin_btns.has(cur_z) else "sunmeadow_village")

func _select_world_map_region(reg_id: String) -> void:
	_world_map_selected_id = reg_id
	var cur_z := GameState.current_zone_id
	var awakened := GameState.get_awakened_waystones()
	var awakened_ids: Array[String] = []
	for ws: Dictionary in awakened:
		awakened_ids.append(str(ws["id"]))

	var sel_reg: Dictionary = {}
	for reg: Dictionary in _get_world_map_regions():
		var rid: String = str(reg["id"])
		if rid == reg_id:
			sel_reg = reg
		var btn: Button = _world_map_pin_btns.get(rid, null)
		if btn == null:
			continue
		var is_here := (rid == cur_z)
		var is_sel := (rid == reg_id)
		var is_uncharted := (rid == "deep_highlands_pass")
		var wsid: String = str(reg.get("waystone_id", ""))
		var has_ws := (not wsid.is_empty() and awakened_ids.has(wsid))
		var prefix := "★ " if is_here else ("◆ " if has_ws else ("? " if is_uncharted else "• "))
		btn.text = prefix + str(reg["short"])
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(8)
		sb.set_border_width_all(3 if (is_sel or is_here) else 2)
		if is_here:
			sb.bg_color = Color(0.92, 0.72, 0.16, 0.96)
			sb.border_color = Color(1.0, 0.96, 0.72, 1.0)
			btn.add_theme_color_override("font_color", Color(0.14, 0.08, 0.02))
		elif is_sel:
			sb.bg_color = Color(0.18, 0.44, 0.52, 0.96)
			sb.border_color = Color(0.74, 0.96, 1.0, 1.0)
			btn.add_theme_color_override("font_color", Color(0.98, 0.98, 0.94))
		elif is_uncharted:
			sb.bg_color = Color(0.24, 0.22, 0.24, 0.84)
			sb.border_color = Color(0.62, 0.58, 0.54, 0.85)
			btn.add_theme_color_override("font_color", Color(0.84, 0.80, 0.76))
		else:
			sb.bg_color = Color(0.16, 0.12, 0.08, 0.88)
			sb.border_color = Color(0.86, 0.70, 0.36, 0.92) if not has_ws else Color(0.36, 0.92, 0.96, 0.96)
			btn.add_theme_color_override("font_color", Color(0.98, 0.92, 0.76))
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)

	if sel_reg.is_empty():
		return
	var here_tag := "  [YOU ARE HERE]" if str(sel_reg["id"]) == cur_z else ""
	_world_map_info_title.text = str(sel_reg["name"]) + here_tag
	var status_extra := ""
	if str(sel_reg["id"]) == "route5_sunstone_ridge":
		status_extra = "  •  East Keystone: %s" % ("Claimed" if bool(GameState.flags.get("has_east_keystone", false)) else "At NE Cairn")
	elif str(sel_reg["id"]) == "route6_mossveil_hollow":
		status_extra = "  •  West Keystone: %s" % ("Claimed" if bool(GameState.flags.get("has_west_keystone", false)) else "At NW Sunken Ruins")
	elif str(sel_reg["id"]) == "route4_verdant_highlands":
		status_extra = "  •  Waystone: %s" % ("Awakened" if bool(GameState.flags.get("waystone_highlands_awakened", false)) else "Dormant")
	_world_map_info_meta.text = str(sel_reg["levels"]) + status_extra
	_world_map_info_desc.text = str(sel_reg["desc"])

	var sel_ws := str(sel_reg.get("waystone_id", ""))
	var can_warp := (not sel_ws.is_empty() and awakened_ids.has(sel_ws) and str(sel_reg["id"]) != cur_z)
	_world_map_warp_btn.visible = can_warp
	if can_warp:
		_world_map_warp_btn.text = "Fast-Travel -> %s" % str(sel_reg["short"])

