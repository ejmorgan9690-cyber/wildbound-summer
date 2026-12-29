extends CanvasLayer
class_name CutsceneOverlay

# Full-Screen Cinematic Storybook Cutscene Theater for Wildbound: Chronicles of Solara!
# - prologue_fracture: "THE RIFT OVER SUNMEADOW" (triggers on new game right beside the Sunmeadow Waystone!)
# - chapter1_lab_bonding: "THE AMBUSH AT SUNMEADOW" (triggers on first entry into Wildbound Guildhall!)
# - chapter1_after_starter: "AN UNEXPECTED BOND" (triggers right after bonding your first Wildkin partner!)

signal cutscene_finished(cutscene_id: String)

const OutfitShader2D := preload("res://shaders/outfit_recolor_2d.gdshader")

const BACKDROPS := {
	"sunmeadow_peaceful": "res://assets/cutscenes/cutscene-sunmeadow_peaceful.jpg",
	"sunmeadow_dawn": "res://assets/cutscenes/cutscene-sunmeadow_dawn.jpg",
	"wayfarer_lab": "res://assets/cutscenes/cutscene-wayfarer_lab.jpg",
	"rift_clearing": "res://assets/cutscenes/cutscene-rift_clearing.jpg",
	"sanctum_hall": "res://assets/cutscenes/cutscene-sanctum_hall.jpg",
	"cg_pro_01_rift_react": "res://assets/cutscenes/cg-pro-01-rift-react.jpg",
	"cg_pro_02_pocket_hum": "res://assets/cutscenes/cg-pro-02-pocket-hum.jpg",
	"cg_pro_03_guildhall_smoke": "res://assets/cutscenes/cg-pro-03-guildhall-smoke.jpg",
	"cg_ch1_01_ambush": "res://assets/cutscenes/cg-ch1-01-ambush.jpg",
	"cg_ch1_01b_aldric_defiant": "res://assets/cutscenes/cg-ch1-01b-aldric-defiant.jpg",
	"cg_ch1_01c_vex_ambition": "res://assets/cutscenes/cg-ch1-01c-vex-ambition.jpg",
	"cg_ch1_02_wildkin_stand": "res://assets/cutscenes/cg-ch1-02-wildkin-stand.jpg",
	"cg_ch1_03_bind_prism": "res://assets/cutscenes/cg-ch1-03-bind-prism.jpg",
	"cg_ch1_04a_pocket_burst": "res://assets/cutscenes/cg-ch1-04a-pocket-burst.jpg",
	"cg_ch1_04b_prism_shatter": "res://assets/cutscenes/cg-ch1-04b-prism-shatter.jpg",
	"cg_ch1_05_vex_retreat": "res://assets/cutscenes/cg-ch1-05-vex-retreat.jpg",
	"cg_ch1_06_wildkin_gather": "res://assets/cutscenes/cg-ch1-06-wildkin-gather.jpg",
	"cg_ch1_07_aldric_stone": "res://assets/cutscenes/cg-ch1-07-aldric-stone.jpg",
	"cg_bond_bramblet": "res://assets/cutscenes/cg-bond-bramblet.jpg",
	"cg_bond_blazeling": "res://assets/cutscenes/cg-bond-blazeling.jpg",
	"cg_bond_finspark": "res://assets/cutscenes/cg-bond-finspark.jpg",
	"cg_bond_briefing": "res://assets/cutscenes/cg-bond-briefing.jpg",
	"cg_wc_01_garrick_meet": "res://assets/cutscenes/cg-wc-01-garrick-meet.jpg",
	"cg_wc_02_garrick_ask": "res://assets/cutscenes/cg-wc-02-garrick-ask.jpg",
	"cg_wc_03_garrick_loan_axe": "res://assets/cutscenes/cg-wc-03-garrick-loan-axe.jpg",
	"cg_wc_04_garrick_mastery": "res://assets/cutscenes/cg-wc-04-garrick-mastery.jpg",
	"cg_hunt_01_dain_meet": "res://assets/cutscenes/cg-hunt-01-dain-meet.jpg",
	"cg_hunt_02_dain_loan_bow": "res://assets/cutscenes/cg-hunt-02-dain-loan-bow.jpg",
	"cg_hunt_03_dain_inspect": "res://assets/cutscenes/cg-hunt-03-dain-inspect.jpg",
	"cg_hunt_04_dain_mastery": "res://assets/cutscenes/cg-hunt-04-dain-mastery.jpg",
	"cg_harv_01_fern_meet": "res://assets/cutscenes/cg-harv-01-fern-meet.jpg",
	"cg_harv_02_fern_sickle": "res://assets/cutscenes/cg-harv-02-fern-sickle.jpg",
	"cg_harv_03_fern_inspect": "res://assets/cutscenes/cg-harv-03-fern-inspect.jpg",
	"cg_harv_04_fern_mastery": "res://assets/cutscenes/cg-harv-04-fern-mastery.jpg",
	"cg_cook_01_maren_meet": "res://assets/cutscenes/cg-cook-01-maren-meet.jpg",
	"cg_cook_02_maren_lesson": "res://assets/cutscenes/cg-cook-02-maren-lesson.jpg",
	"cg_cook_03_maren_taste": "res://assets/cutscenes/cg-cook-03-maren-taste.jpg",
	"cg_cook_04_maren_mastery": "res://assets/cutscenes/cg-cook-04-maren-mastery.jpg",
	"cg_fish_01_barnaby_meet": "res://assets/cutscenes/cg-fish-01-barnaby-meet.jpg",
	"cg_fish_02_barnaby_quest": "res://assets/cutscenes/cg-fish-02-barnaby-quest.jpg",
	"cg_fish_03_barnaby_reel": "res://assets/cutscenes/cg-fish-03-barnaby-reel.jpg",
	"cg_fish_04_barnaby_mastery": "res://assets/cutscenes/cg-fish-04-barnaby-mastery.jpg",
	"cg_kind_01_torin_meet": "res://assets/cutscenes/cg-kind-01-torin-meet.jpg",
	"cg_kind_02_torin_flint": "res://assets/cutscenes/cg-kind-02-torin-flint.jpg",
	"cg_kind_03_torin_complete": "res://assets/cutscenes/cg-kind-03-torin-complete.jpg",
	"cg_alc_01_vespera_meet": "res://assets/cutscenes/cg-alc-01-vespera-meet.jpg",
	"cg_alc_02_vespera_herbs": "res://assets/cutscenes/cg-alc-02-vespera-herbs.jpg",
	"cg_alc_03_vespera_complete": "res://assets/cutscenes/cg-alc-03-vespera-complete.jpg",
}

var _root: Control
var _bg_rect: TextureRect
var _blackout_rect: ColorRect
var _flash_rect: ColorRect
var _chapter_pill: Label
var _title_lbl: Label
var _left_portrait: TextureRect
var _right_portrait: TextureRect
var _left_hero_mat: ShaderMaterial
var _right_hero_mat: ShaderMaterial
var _shard_aura_outer: TextureRect
var _shard_aura_star: TextureRect
var _shard_glow_active: bool = false
var _cg_glow_outer: TextureRect
var _cg_glow_star: TextureRect
var _cg_glow_active: bool = false
var _cg_glow_uv: Vector2 = Vector2(0.42, 0.56)
var _cg_glow_scale: float = 1.0
var _showcase_row: HBoxContainer
var _showcase_actors: Array[Dictionary] = []
var _showcase_shadow_tex: ImageTexture = null
var _showcase_aura_tex: ImageTexture = null
var _speaker_row: HBoxContainer
var _speaker_badge: Label
var _speaker_sub: Label
var _body_lbl: Label
var _hint_lbl: Label
var _next_btn: Button

var _active: bool = false
var _cur_id: String = ""
var _beats: Array[Dictionary] = []
var _beat_idx: int = 0
var _full_text: String = ""
var _shown_chars: float = 0.0
var _shake_timer: float = 0.0
var _opened_msec: int = 0
var _on_complete: Callable = Callable()

# Ken Burns anime camera motion state for full-bleed 16:9 CG panels!
var _kb_active: bool = false
var _kb_elapsed: float = 0.0
var _kb_dur: float = 6.5
var _kb_zoom_from: float = 1.02
var _kb_zoom_to: float = 1.07
var _kb_pan_from: Vector2 = Vector2.ZERO
var _kb_pan_to: Vector2 = Vector2.ZERO
var _kb_shader_mat: ShaderMaterial = null

func _ready() -> void:
	layer = 40
	_build_ui()
	visible = false

func _make_box(bg: Color, border: Color, radius := 12, bw := 2, px := 16, py := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = px
	sb.content_margin_right = px
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb

func _build_ui() -> void:
	# Solid dark backing beneath _root so dramatic screen-shake NEVER exposes village pixels at screen edges!
	var under_bg := ColorRect.new()
	under_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	under_bg.color = Color(0.04, 0.03, 0.05, 1.0)
	under_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(under_bg)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# 1. Full-Bleed Cutscene Backdrop with silky sub-pixel GPU UV Ken Burns shader (ZERO 1px Control snapping/jitter!)
	_bg_rect = TextureRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.offset_left = -8
	_bg_rect.offset_top = -8
	_bg_rect.offset_right = 8
	_bg_rect.offset_bottom = 8
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kb_sh := Shader.new()
	kb_sh.code = """
shader_type canvas_item;
uniform float kb_zoom = 1.0;
uniform vec2 kb_pan = vec2(0.0, 0.0);
void fragment() {
	vec2 uv = (UV - vec2(0.5)) / max(kb_zoom, 0.5) + vec2(0.5) + kb_pan;
	uv = clamp(uv, vec2(0.001), vec2(0.999));
	COLOR = texture(TEXTURE, uv);
}
"""
	_kb_shader_mat = ShaderMaterial.new()
	_kb_shader_mat.shader = kb_sh
	_kb_shader_mat.set_shader_parameter("kb_zoom", 1.0)
	_kb_shader_mat.set_shader_parameter("kb_pan", Vector2.ZERO)
	_bg_rect.material = _kb_shader_mat
	_root.add_child(_bg_rect)

	# Live Animated Additive Azure Radiance + Shimmering Starlight Glint tracked onto full-bleed CG stones!
	var cg_add_mat := CanvasItemMaterial.new()
	cg_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_cg_glow_outer = TextureRect.new()
	_cg_glow_outer.texture = _make_shard_glow_tex(false)
	_cg_glow_outer.material = cg_add_mat
	_cg_glow_outer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_glow_outer.stretch_mode = TextureRect.STRETCH_SCALE
	_cg_glow_outer.size = Vector2(280, 280)
	_cg_glow_outer.pivot_offset = Vector2(140, 140)
	_cg_glow_outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_glow_outer.visible = false
	_root.add_child(_cg_glow_outer)

	_cg_glow_star = TextureRect.new()
	_cg_glow_star.texture = _make_shard_glow_tex(true)
	_cg_glow_star.material = cg_add_mat
	_cg_glow_star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cg_glow_star.stretch_mode = TextureRect.STRETCH_SCALE
	_cg_glow_star.size = Vector2(210, 210)
	_cg_glow_star.pivot_offset = Vector2(105, 105)
	_cg_glow_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cg_glow_star.visible = false
	_root.add_child(_cg_glow_star)

	# Soft atmospheric letterbox shading top & bottom
	var top_bar := ColorRect.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 68
	top_bar.color = Color(0.05, 0.04, 0.06, 0.72)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_bar)

	var bot_dim := ColorRect.new()
	bot_dim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_dim.offset_top = -190
	bot_dim.color = Color(0.05, 0.04, 0.06, 0.36)
	bot_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bot_dim)

	# 2. Top Cinematic Chapter Header + Skip Button
	var hdr := HBoxContainer.new()
	hdr.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hdr.offset_left = 28
	hdr.offset_right = -28
	hdr.offset_top = 14
	hdr.offset_bottom = 56
	hdr.add_theme_constant_override("separation", 14)
	_root.add_child(hdr)

	var pill_wrap := PanelContainer.new()
	pill_wrap.add_theme_stylebox_override("panel", _make_box(Color(0.95, 0.76, 0.24), Color(1.0, 0.92, 0.62), 6, 1, 12, 4))
	hdr.add_child(pill_wrap)
	_chapter_pill = Label.new()
	_chapter_pill.text = "PROLOGUE"
	_chapter_pill.add_theme_font_size_override("font_size", 13)
	_chapter_pill.add_theme_color_override("font_color", Color(0.12, 0.08, 0.03))
	pill_wrap.add_child(_chapter_pill)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 19)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.04))
	_title_lbl.add_theme_constant_override("outline_size", 4)
	hdr.add_child(_title_lbl)

	var skip_btn := Button.new()
	skip_btn.text = "Skip Cutscene >>"
	skip_btn.add_theme_font_size_override("font_size", 13)
	skip_btn.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
	skip_btn.add_theme_stylebox_override("normal", _make_box(Color(0.18, 0.14, 0.11, 0.88), Color(0.84, 0.68, 0.34), 8, 2, 12, 6))
	skip_btn.add_theme_stylebox_override("hover", _make_box(Color(0.28, 0.22, 0.16, 0.96), Color(1.0, 0.88, 0.48), 8, 2, 12, 6))
	skip_btn.pressed.connect(_finish_cutscene)
	hdr.add_child(skip_btn)

	# 3. Left & Right Expressive Character Bust Portraits (standing cleanly above dialogue box!)
	_left_hero_mat = ShaderMaterial.new()
	_left_hero_mat.shader = OutfitShader2D
	_right_hero_mat = ShaderMaterial.new()
	_right_hero_mat.shader = OutfitShader2D

	_left_portrait = TextureRect.new()
	_left_portrait.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_left_portrait.offset_left = 48
	_left_portrait.offset_right = 330
	_left_portrait.offset_top = -530
	_left_portrait.offset_bottom = -205
	_left_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_left_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_left_portrait)

	# Live Animated Additive Azure Glow + Starlight Glint centered on the Solara Heartshard in Aldric's hand!
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_shard_aura_outer = TextureRect.new()
	_shard_aura_outer.texture = _make_shard_glow_tex(false)
	_shard_aura_outer.material = add_mat
	_shard_aura_outer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shard_aura_outer.stretch_mode = TextureRect.STRETCH_SCALE
	_shard_aura_outer.size = Vector2(168, 168)
	_shard_aura_outer.pivot_offset = Vector2(84, 84)
	_shard_aura_outer.position = Vector2(246 - 84, 130 - 84)
	_shard_aura_outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shard_aura_outer.visible = false
	_left_portrait.add_child(_shard_aura_outer)

	_shard_aura_star = TextureRect.new()
	_shard_aura_star.texture = _make_shard_glow_tex(true)
	_shard_aura_star.material = add_mat
	_shard_aura_star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shard_aura_star.stretch_mode = TextureRect.STRETCH_SCALE
	_shard_aura_star.size = Vector2(116, 116)
	_shard_aura_star.pivot_offset = Vector2(58, 58)
	_shard_aura_star.position = Vector2(246 - 58, 130 - 58)
	_shard_aura_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shard_aura_star.visible = false
	_left_portrait.add_child(_shard_aura_star)

	_right_portrait = TextureRect.new()
	_right_portrait.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_right_portrait.offset_left = -330
	_right_portrait.offset_right = -48
	_right_portrait.offset_top = -530
	_right_portrait.offset_bottom = -205
	_right_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_right_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_right_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_right_portrait)

	# Optional Center 3-Starter Wildkin Showcase Strip (grounded elemental halos + living breathing/hopping animation!)
	_showcase_shadow_tex = _make_soft_oval_tex(Color(0.05, 0.04, 0.06, 0.56), 1.9)
	_showcase_aura_tex = _make_soft_oval_tex(Color(1.0, 1.0, 1.0, 0.72), 2.1)
	_showcase_row = HBoxContainer.new()
	_showcase_row.set_anchors_preset(Control.PRESET_CENTER)
	_showcase_row.offset_left = -290
	_showcase_row.offset_right = 290
	_showcase_row.offset_top = -145
	_showcase_row.offset_bottom = 65
	_showcase_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_showcase_row.add_theme_constant_override("separation", 34)
	_showcase_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showcase_row.visible = false
	_root.add_child(_showcase_row)

	# 4. Ornate Bottom Storybook Dialogue Box (sleek cinema framing so full-bleed CGs breathe!)
	var dlg := PanelContainer.new()
	dlg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dlg.offset_left = 56
	dlg.offset_right = -56
	dlg.offset_top = -172
	dlg.offset_bottom = -20
	dlg.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.09, 0.07, 0.93), Color(0.90, 0.74, 0.34), 14, 3, 22, 12))
	_root.add_child(dlg)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dlg.add_child(dv)

	_speaker_row = HBoxContainer.new()
	_speaker_row.add_theme_constant_override("separation", 12)
	dv.add_child(_speaker_row)

	_speaker_badge = Label.new()
	_speaker_badge.add_theme_font_size_override("font_size", 21)
	_speaker_badge.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	_speaker_row.add_child(_speaker_badge)

	_speaker_sub = Label.new()
	_speaker_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speaker_sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_speaker_sub.add_theme_font_size_override("font_size", 13)
	_speaker_sub.add_theme_color_override("font_color", Color(0.76, 0.74, 0.66))
	_speaker_row.add_child(_speaker_sub)

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("font_size", 17)
	_body_lbl.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	dv.add_child(_body_lbl)

	var foot := HBoxContainer.new()
	dv.add_child(foot)

	_hint_lbl = Label.new()
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Color(0.74, 0.68, 0.56))
	foot.add_child(_hint_lbl)

	_next_btn = Button.new()
	_next_btn.text = "Continue ->"
	_next_btn.add_theme_font_size_override("font_size", 14)
	_next_btn.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88))
	_next_btn.add_theme_stylebox_override("normal", _make_box(Color(0.20, 0.46, 0.24), Color(0.96, 0.82, 0.38), 8, 2, 16, 6))
	_next_btn.add_theme_stylebox_override("hover", _make_box(Color(0.26, 0.56, 0.30), Color(1.0, 0.92, 0.52), 8, 2, 16, 6))
	_next_btn.pressed.connect(_advance)
	foot.add_child(_next_btn)

	# 5. Dramatic Blackout & Rift Flash Overlays
	_blackout_rect = ColorRect.new()
	_blackout_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blackout_rect.color = Color(0.03, 0.02, 0.05, 0.0)
	_blackout_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_blackout_rect)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(0.88, 0.72, 1.0, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash_rect)

func _make_soft_oval_tex(tint: Color, power_exp: float) -> ImageTexture:
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - r, 0.0, 1.0), power_exp)
			img.set_pixel(x, y, Color(tint.r, tint.g, tint.b, a * tint.a))
	return ImageTexture.create_from_image(img)

func _make_shard_glow_tex(star_flare: bool) -> ImageTexture:
	var sz := 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			if not star_flare:
				# Smooth radiant azure-cyan crystal halo (zero jagged edge!)
				var a := pow(clampf(1.0 - r, 0.0, 1.0), 2.35)
				var core := pow(clampf(1.0 - r * 1.8, 0.0, 1.0), 2.0)
				var col := Color(0.18, 0.78, 1.0, a * 0.78).lerp(Color(0.82, 0.98, 1.0, a * 0.95), core)
				img.set_pixel(x, y, Color(col.r, col.g, col.b, a * 0.82))
			else:
				# Crisp 4-point starlight ray flare + crystalline diamond sparkle
				var ax := absf(dx)
				var ay := absf(dy)
				var ray_h := exp(-ay * 18.0) * clampf(1.0 - ax * 1.15, 0.0, 1.0)
				var ray_v := exp(-ax * 18.0) * clampf(1.0 - ay * 1.15, 0.0, 1.0)
				var diag := exp(-absf(ax - ay) * 14.0) * clampf(1.0 - r * 1.65, 0.0, 1.0) * 0.45
				var center := exp(-r * 6.5) * 0.85
				var v := clampf(ray_h + ray_v + diag + center, 0.0, 1.0)
				img.set_pixel(x, y, Color(0.76, 0.96, 1.0, v * 0.88))
	return ImageTexture.create_from_image(img)

func _get_cutscene_data(cs_id: String) -> Dictionary:
	var pname := GameState.player_name
	match cs_id:
		"prologue_fracture":
			return {
				"chapter": "PROLOGUE",
				"title": "THE RIFT OVER SUNMEADOW",
				"default_bg": "sunmeadow_dawn",
				"beats": [
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.96, 0.88, 0.60),
						"bg": "sunmeadow_peaceful", "full_cg": true, "active": "center", "music": "village",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.0), "kb_p1": Vector2(0.008, -0.006),
						"text": "For ages, humans and elemental creatures called Wildkin have lived side by side across the realm of Solara — while the ancient Waystones stood quiet in every village square.",
					},
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.82, 0.64, 1.0),
						"bg": "sunmeadow_dawn", "full_cg": true, "active": "center", "blackout": true, "flash": true,
						"music": "rift_omen", "sfx": "rift_tear",
						"kb_z0": 1.04, "kb_z1": 1.10, "kb_p0": Vector2(0.0, -0.010), "kb_p1": Vector2(0.0, -0.026),
						"text": "Until this morning... when a jagged violet rift tore open above the northern peaks, sending a deep tremor rolling across Sunmeadow Valley.",
					},
					{
						"speaker": "Kael", "sub": "Childhood Friend", "accent": Color(0.56, 0.62, 1.0),
						"bg": "cg_pro_01_rift_react", "full_cg": true, "active": "right",
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(-0.008, 0.006), "kb_p1": Vector2(0.014, -0.004),
						"text": "Whoa, %s — did you just feel that?! The sky literally split open over the northern ridge! Even the old Waystone in the square is humming right through my boots!" % pname,
					},
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.62, 0.90, 1.0),
						"bg": "cg_pro_02_pocket_hum", "full_cg": true, "active": "left",
						"kb_z0": 1.24, "kb_z1": 1.28, "kb_p0": Vector2(-0.022, 0.092), "kb_p1": Vector2(-0.036, 0.104),
						"text": "Inside your coat pocket, something suddenly turns warm — the dull, strange old stone passed down in your family for generations. For the first time in your life, it gives a faint, steady hum.",
					},
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.98, 0.68, 0.42),
						"bg": "cg_pro_03_guildhall_smoke", "full_cg": true, "active": "center", "flash": true, "sfx": "guildhall_crash",
						"kb_z0": 1.04, "kb_z1": 1.10, "kb_p0": Vector2(-0.012, -0.004), "kb_p1": Vector2(-0.028, -0.012),
						"text": "Before you can even pull it out, a loud crash and shouting echo from up the northwest cobblestone path — and pale smoke curls out of the Wildbound Guildhall!",
					},
					{
						"speaker": "Kael", "sub": "Childhood Friend", "accent": Color(0.56, 0.62, 1.0),
						"bg": "cg_pro_03_guildhall_smoke", "full_cg": true, "active": "right",
						"kb_z0": 1.08, "kb_z1": 1.13, "kb_p0": Vector2(0.006, -0.004), "kb_p1": Vector2(0.026, -0.008),
						"text": "Hey — that came from Guildmaster Aldric's hall! Someone's in there with him! Come on, %s — up the northwest path, hurry!" % pname,
					},
				],
			}
		"chapter1_lab_bonding":
			return {
				"chapter": "CHAPTER 1",
				"title": "THE AMBUSH AT SUNMEADOW",
				"default_bg": "cg_ch1_01_ambush",
				"beats": [
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.86, 0.68, 1.0),
						"bg": "cg_ch1_01_ambush", "full_cg": true, "active": "center", "music": "rift_omen", "sfx": "guildhall_crash",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(0.0, 0.006), "kb_p1": Vector2(0.012, 0.012),
						"text": "You and Kael burst through the heavy oak doors — just in time to see a jagged violet portal crackling behind a tall armored intruder cornering Guildmaster Aldric!",
					},
					{
						"speaker": "Commander Vex", "sub": "Syndicate of Cinders", "accent": Color(0.98, 0.34, 0.44),
						"bg": "cg_ch1_01_ambush", "full_cg": true, "active": "right",
						"kb_z0": 1.08, "kb_z1": 1.13, "kb_p0": Vector2(0.016, 0.010), "kb_p1": Vector2(0.032, 0.014),
						"text": "Still playing the humble village scholar, Aldric? My Rift-Anchor didn't drag me across half the realm for nothing. One of the ancient stones is in this valley — hand it over before I tear this hall apart.",
					},
					{
						"speaker": "Guildmaster Aldric", "sub": "Sunmeadow Guildmaster", "accent": Color(0.32, 0.88, 0.62),
						"bg": "cg_ch1_01b_aldric_defiant", "full_cg": true, "active": "left",
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(-0.024, 0.008),
						"text": "You're mad, Vex! Even when you studied under our Order, you chased fairy tales — and now you're tearing open the sky over a myth! Whatever stone you're hunting, it isn't here!",
					},
					{
						"speaker": "Commander Vex", "sub": "Syndicate of Cinders", "accent": Color(0.98, 0.34, 0.44),
						"bg": "cg_ch1_01c_vex_ambition", "full_cg": true, "active": "right",
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(0.008, 0.004), "kb_p1": Vector2(0.022, 0.008),
						"text": "A myth? Hah. I already hold one, old man. Once I gather the rest, I won't need to rely on Wildkin — or answer to any throne in this realm. Their elemental power will belong to me.",
					},
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.96, 0.84, 0.48),
						"bg": "cg_ch1_02_wildkin_stand", "full_cg": true, "active": "center", "music": "heroic_stand",
						"kb_z0": 1.06, "kb_z1": 1.12, "kb_p0": Vector2(-0.006, 0.022), "kb_p1": Vector2(0.008, 0.032),
						"text": "Before Vex can take another step, three young rescued Wildkin Aldric shelters in the hall — Bramblet, Blazeling, and Finspark — rush out from the side alcove and plant themselves defiantly in front of him!",
					},
					{
						"speaker": "Commander Vex", "sub": "Syndicate of Cinders", "accent": Color(0.98, 0.34, 0.44),
						"bg": "cg_ch1_03_bind_prism", "full_cg": true, "active": "right",
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(0.004, 0.0), "kb_p1": Vector2(-0.012, 0.006),
						"text": "Three half-grown runts? How touching. Good thing I never travel unprepared... let's see how brave they feel under a Bind-Prism.",
					},
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.58, 0.92, 1.0),
						"bg": "cg_ch1_04a_pocket_burst", "full_cg": true, "active": "left", "flash": true, "sfx": "azure_shockwave",
						"kb_z0": 1.04, "kb_z1": 1.11, "kb_p0": Vector2(-0.008, 0.014), "kb_p1": Vector2(0.008, 0.024),
						"text": "Before Vex can trigger the Bind-Prism, the old stone STILL HIDDEN INSIDE YOUR COAT POCKET unleashes a blinding shockwave of pale azure light!",
					},
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.58, 0.92, 1.0),
						"bg": "cg_ch1_04b_prism_shatter", "full_cg": true, "active": "right", "flash": true,
						"kb_z0": 1.08, "kb_z1": 1.03, "kb_p0": Vector2(0.010, 0.004), "kb_p1": Vector2(-0.006, 0.008),
						"text": "The surge tears straight across the hall — shattering Vex's Bind-Prism mid-air and sending violent sparks erupting out of his Rift-Anchor!",
					},
					{
						"speaker": "Commander Vex", "sub": "Syndicate of Cinders", "accent": Color(0.98, 0.34, 0.44),
						"bg": "cg_ch1_05_vex_retreat", "full_cg": true, "active": "right",
						"kb_z0": 1.06, "kb_z1": 1.12, "kb_p0": Vector2(-0.006, 0.020), "kb_p1": Vector2(0.016, 0.028),
						"text": "Tch—! Still hiding old Guildhall defense wards under the floorboards, Aldric?! Fine. My scouts are already watching the valley roads. Nothing leaves Sunmeadow without me knowing!",
					},
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.82, 0.64, 1.0),
						"bg": "cg_ch1_05_vex_retreat", "full_cg": true, "active": "center", "flash": true, "sfx": "rift_tear",
						"kb_z0": 1.12, "kb_z1": 1.18, "kb_p0": Vector2(0.018, 0.026), "kb_p1": Vector2(0.040, 0.032),
						"text": "Aldric braces against the rushing wind as Vex staggers halfway backward into his collapsing portal before it snaps shut. Dust drifts down over the silent Guildhall... and Vex never once saw what was in your pocket.",
					},
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.62, 0.90, 1.0),
						"bg": "cg_ch1_06_wildkin_gather", "full_cg": true, "active": "center", "music": "wonder_aftermath",
						"kb_z0": 1.08, "kb_z1": 1.14, "kb_p0": Vector2(0.0, 0.032), "kb_p1": Vector2(0.0, 0.044),
						"text": "Instead of retreating to their alcove, Bramblet, Blazeling, and Finspark walk straight over to you — softly nudging your coat pocket where a faint, steady light still seeps through the cloth.",
					},
					{
						"speaker": "Guildmaster Aldric", "sub": "Sunmeadow Guildmaster", "accent": Color(0.32, 0.88, 0.62),
						"bg": "cg_ch1_07_aldric_stone", "full_cg": true, "active": "left", "flash": true,
						"stone_glow_uv": Vector2(0.438, 0.630), "stone_glow_scale": 1.15,
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(-0.008, 0.012), "kb_p1": Vector2(0.006, 0.020),
						"text": "Wait... let me see that. That wasn't any Guildhall ward — it was THIS stone?! Impossible... I've studied every archive in the Guild, and I don't recognize markings like these at all. Vex knows what this is, %s — and I don't. Not yet." % pname,
					},
					{
						"speaker": "Guildmaster Aldric", "sub": "Sunmeadow Guildmaster", "accent": Color(0.32, 0.88, 0.62),
						"bg": "cg_ch1_06_wildkin_gather", "full_cg": true, "active": "left",
						"kb_z0": 1.12, "kb_z1": 1.17, "kb_p0": Vector2(0.0, 0.038), "kb_p1": Vector2(0.0, 0.048),
						"text": "Look at those three — they're completely drawn to its warmth after standing up to Vex. If his scouts are watching the trails beyond Sunmeadow, we need eyes out there — reach out to whichever Companion calls to you!",
					},
				],
			}
		"chapter1_after_starter":
			var sp_name: String = str(GameState.SPECIES_DB.get(GameState.starter_species, {}).get("name", "your Wildkin"))
			var kael_sp_id: String = GameState.get_kael_starter_species()
			var kael_sp_name: String = str(GameState.SPECIES_DB.get(kael_sp_id, {}).get("name", "Finspark"))
			var bond_bg: String = "cg_bond_" + GameState.starter_species
			if not BACKDROPS.has(bond_bg):
				bond_bg = "cg_bond_finspark"
			return {
				"chapter": "CHAPTER 1",
				"title": "AN UNEXPECTED BOND",
				"default_bg": bond_bg,
				"beats": [
					{
						"speaker": "Guildmaster Aldric", "sub": "Sunmeadow Guildmaster", "accent": Color(0.32, 0.88, 0.62),
						"bg": bond_bg, "full_cg": true, "active": "left", "flash": true, "music": "wonder_aftermath",
						"kb_z0": 1.24, "kb_z1": 1.28, "kb_p0": Vector2(-0.014, 0.096), "kb_p1": Vector2(-0.002, 0.104),
						"text": "Incredible... the moment you reached out, the stone's light steadied — and %s bonded right to your side, %s! I'll keep the third little one safe here in the sanctuary." % [sp_name, pname],
					},
					{
						"speaker": "Kael", "sub": "Childhood Friend", "accent": Color(0.56, 0.62, 1.0),
						"bg": bond_bg, "full_cg": true, "active": "right",
						"kb_z0": 1.26, "kb_z1": 1.30, "kb_p0": Vector2(0.006, 0.100), "kb_p1": Vector2(0.024, 0.108),
						"text": "Whoa — %s actually chose you right on the spot! And look, %s hasn't left my heels since Vex bolted either! Guess we've both got Wildkin Companions now, %s." % [sp_name, kael_sp_name, pname],
					},
					{
						"speaker": "Guildmaster Aldric", "sub": "Sunmeadow Guildmaster", "accent": Color(0.32, 0.88, 0.62),
						"bg": "cg_bond_briefing", "full_cg": true, "active": "left",
						"kb_z0": 1.03, "kb_z1": 1.08, "kb_p0": Vector2(-0.012, 0.008), "kb_p1": Vector2(0.004, 0.012),
						"text": "Keep that stone tucked out of sight for now — Vex thinks I triggered a Guild ward, which buys Sunmeadow precious time. Take these Aether Prisms and healing tonics, and don't charge straight at Syndicate scouts with brand-new Companions!",
					},
					{
						"speaker": "Guildmaster Aldric", "sub": "Sunmeadow Guildmaster", "accent": Color(0.32, 0.88, 0.62),
						"bg": "cg_bond_briefing", "full_cg": true, "active": "left",
						"kb_z0": 1.07, "kb_z1": 1.11, "kb_p0": Vector2(-0.018, 0.010), "kb_p1": Vector2(-0.006, 0.012),
						"text": "Train in the tall grass around the valley, gear up with the townsfolk, and when you're ready, head north into Whispering Timberland to warn Trailwarden Bram about Vex's scouts.",
					},
					{
						"speaker": "Kael", "sub": "Childhood Friend", "accent": Color(0.56, 0.62, 1.0),
						"bg": "cg_bond_briefing", "full_cg": true, "active": "right",
						"kb_z0": 1.08, "kb_z1": 1.13, "kb_p0": Vector2(0.014, 0.010), "kb_p1": Vector2(0.032, 0.012),
						"text": "I'm heading outside to grab my pack and start training %s by the northern trail! Meet you out there once our Companions have gotten a bit stronger!" % kael_sp_name,
					},
				],
			}
		"garrick_wc_intro":
			return {
				"chapter": "WOODCUTTING QUEST",
				"title": "OLD GARRICK'S HEARTH",
				"default_bg": "cg_wc_01_garrick_meet",
				"beats": [
					{
						"speaker": "Old Garrick", "sub": "Retired Master Woodsman", "accent": Color(0.95, 0.72, 0.36),
						"bg": "cg_wc_01_garrick_meet", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(-0.020, 0.008),
						"text": "Well now, step on in out of the woods! Name's Garrick. Back in my prime, folks from Sunmeadow to the highland ridges knew nobody swung a sharper axe than mine.",
					},
					{
						"speaker": "Old Garrick", "sub": "Retired Master Woodsman", "accent": Color(0.95, 0.72, 0.36),
						"bg": "cg_wc_01_garrick_meet", "full_cg": true, "active": "left",
						"kb_z0": 1.06, "kb_z1": 1.11, "kb_p0": Vector2(-0.016, 0.006), "kb_p1": Vector2(-0.028, 0.012),
						"text": "Used to fell Silver Willows and towering Ironbarks all day long... 'til this stubborn old knee finally decided it was time to hang my hatchet up on the wall.",
					},
					{
						"speaker": "Old Garrick", "sub": "Retired Master Woodsman", "accent": Color(0.95, 0.72, 0.36),
						"bg": "cg_wc_02_garrick_ask", "full_cg": true, "active": "left",
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(-0.006, 0.004), "kb_p1": Vector2(0.012, 0.008),
						"text": "Say, %s — my hearth is nearly down to embers and this damp air is murder on my joints. Would you step out to the firewood stack on the east side of my cabin and bring me an armload of seasoned birch?" % pname,
					},
				],
			}
		"garrick_wc_loan":
			return {
				"chapter": "WOODCUTTING QUEST",
				"title": "TEST OF THE AXE",
				"default_bg": "cg_wc_03_garrick_loan_axe",
				"beats": [
					{
						"speaker": "Narrator", "sub": "", "accent": Color(0.98, 0.78, 0.42),
						"bg": "cg_wc_03_garrick_loan_axe", "full_cg": true, "active": "center", "music": "hearth_cabin", "sfx": "fire_stoke",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.020, 0.004), "kb_p1": Vector2(-0.006, 0.008),
						"text": "You stack the dry seasoned birch onto the coals — within moments, the stone hearth roars warmly back to life as Garrick lifts his old starter hatchet down from the wall pegs.",
					},
					{
						"speaker": "Old Garrick", "sub": "Retired Master Woodsman", "accent": Color(0.95, 0.72, 0.36),
						"bg": "cg_wc_03_garrick_loan_axe", "full_cg": true, "active": "left",
						"kb_z0": 1.06, "kb_z1": 1.12, "kb_p0": Vector2(-0.004, 0.004), "kb_p1": Vector2(0.014, 0.008),
						"text": "Much obliged, %s — you've got sturdy hands! Tell you what: borrow my old Flintstone Hatchet, step outside, and fell one Meadow Birch to prove your swing. Come back in once she drops, and the axe is yours for good!" % pname,
					},
				],
			}
		"garrick_wc_complete":
			return {
				"chapter": "WOODCUTTING UNLOCKED",
				"title": "THE WOODSMAN'S CRAFT",
				"default_bg": "cg_wc_04_garrick_mastery",
				"beats": [
					{
						"speaker": "Old Garrick", "sub": "Retired Master Woodsman", "accent": Color(0.95, 0.72, 0.36),
						"bg": "cg_wc_04_garrick_mastery", "full_cg": true, "active": "left", "music": "hearth_cabin", "sfx": "skill_level_up",
						"kb_z0": 1.02, "kb_z1": 1.08, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(0.008, 0.008),
						"text": "Hah! Clean notches and a textbook drop — I could hear that Meadow Birch come down from right here by the hearth! You've got natural woodsman's timber in you, %s!" % pname,
					},
					{
						"speaker": "Old Garrick", "sub": "Retired Master Woodsman", "accent": Color(0.95, 0.72, 0.36),
						"bg": "cg_wc_04_garrick_mastery", "full_cg": true, "active": "left",
						"kb_z0": 1.07, "kb_z1": 1.12, "kb_p0": Vector2(0.006, 0.006), "kb_p1": Vector2(0.018, 0.010),
						"text": "That Flintstone Hatchet is officially yours to keep. Respect the forest, listen for the creak before the fall, and keep a sharper blade on hand as your skill grows. The woods of Solara are open to you now!",
					},
				],
			}
		"dain_hunt_intro":
			return {
				"chapter": "HUNTING QUEST",
				"title": "HUNTSMAN DAIN'S TRIAL",
				"default_bg": "cg_hunt_01_dain_meet",
				"beats": [
					{
						"speaker": "Huntsman Dain", "sub": "Timberland Master Tracker", "accent": Color(0.56, 0.86, 0.48),
						"bg": "cg_hunt_01_dain_meet", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(-0.018, 0.008),
						"text": "Easy footsteps, %s — welcome to the Hunters' Camp! Name's Dain. Kestrel, Mina, and I pitched tents up here along Whispering Timberland to watch the rabbit runs and northern deer trails." % pname,
					},
					{
						"speaker": "Huntsman Dain", "sub": "Timberland Master Tracker", "accent": Color(0.56, 0.86, 0.48),
						"bg": "cg_hunt_01_dain_meet", "full_cg": true, "active": "left",
						"kb_z0": 1.06, "kb_z1": 1.11, "kb_p0": Vector2(-0.016, 0.006), "kb_p1": Vector2(-0.026, 0.010),
						"text": "A proper Wayfarer never turns Wildkin flames or claws on wild game — that ruins the pelt and spooks the whole wood. Out here, quiet boots, steady breathing, and clean bowcraft do all the work.",
					},
					{
						"speaker": "Huntsman Dain", "sub": "Timberland Master Tracker", "accent": Color(0.56, 0.86, 0.48),
						"bg": "cg_hunt_02_dain_loan_bow", "full_cg": true, "active": "left",
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(-0.006, 0.004), "kb_p1": Vector2(0.012, 0.008),
						"text": "Tell you what — borrow my spare Ashwood Shortbow and a quiver of Flint Arrows. Step out into the glades, bag one Meadow Rabbit, gather its Rabbit Pelt from the loot pouch, and bring it right back here to prove your aim!",
					},
				],
			}
		"dain_hunt_complete":
			return {
				"chapter": "HUNTING UNLOCKED",
				"title": "THE WAYFARER'S BOW",
				"default_bg": "cg_hunt_03_dain_inspect",
				"beats": [
					{
						"speaker": "Huntsman Dain", "sub": "Timberland Master Tracker", "accent": Color(0.56, 0.86, 0.48),
						"bg": "cg_hunt_03_dain_inspect", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.08, "kb_p0": Vector2(-0.010, 0.004), "kb_p1": Vector2(0.006, 0.008),
						"text": "Well I'll be — look at that pelt! Clean fur, not a stray tear on it. For a first shot on a quick Meadow Rabbit, you've got sharper eyes and calmer nerves than half the scouts I've trained, %s!" % pname,
					},
					{
						"speaker": "Huntsman Dain", "sub": "Timberland Master Tracker", "accent": Color(0.56, 0.86, 0.48),
						"bg": "cg_hunt_04_dain_mastery", "full_cg": true, "active": "left", "sfx": "skill_level_up",
						"kb_z0": 1.03, "kb_z1": 1.10, "kb_p0": Vector2(0.004, 0.006), "kb_p1": Vector2(0.018, 0.010),
						"text": "That Ashwood Shortbow and a fresh quiver of Flint Arrows are officially yours to keep. Crouch low with Ctrl or C to slip close to shy game, and upgrade your bows and arrows as your skill grows. The hunting trails of Solara are open to you now!",
					},
				],
			}
		"fern_harv_intro":
			return {
				"chapter": "HARVESTING QUEST",
				"title": "HERBALIST FERN'S FORAGER TRIAL",
				"default_bg": "cg_harv_01_fern_meet",
				"beats": [
					{
						"speaker": "Herbalist Fern", "sub": "Sunmeadow Village Herbalist", "accent": Color(0.42, 0.88, 0.46),
						"bg": "cg_harv_01_fern_meet", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(-0.018, 0.008),
						"text": "Welcome in, %s! Mind the hanging lavender — I've been drying fresh meadow herbs all morning. Sunmeadow's hills are brimming with wild berries, apples, and medicinal mushrooms if you know how to cut them cleanly." % pname,
					},
					{
						"speaker": "Herbalist Fern", "sub": "Sunmeadow Village Herbalist", "accent": Color(0.42, 0.88, 0.46),
						"bg": "cg_harv_01_fern_meet", "full_cg": true, "active": "left",
						"kb_z0": 1.06, "kb_z1": 1.11, "kb_p0": Vector2(-0.016, 0.006), "kb_p1": Vector2(-0.026, 0.010),
						"text": "Tugging wild berries bare-handed bruises the stems and ruins the next season's bloom. A true Wayfarer forager uses a sharp curved sickle and a gentle flick of the wrist.",
					},
					{
						"speaker": "Herbalist Fern", "sub": "Sunmeadow Village Herbalist", "accent": Color(0.42, 0.88, 0.46),
						"bg": "cg_harv_02_fern_sickle", "full_cg": true, "active": "left",
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(-0.006, 0.004), "kb_p1": Vector2(0.012, 0.008),
						"text": "Here — borrow my spare Flint Forager's Sickle. Step outside to any Wild Berry Bush around Sunmeadow, gather 3 fresh Sunberries, and bring them right back here so I can check your harvest!",
					},
				],
			}
		"fern_harv_complete":
			return {
				"chapter": "HARVESTING UNLOCKED",
				"title": "THE FORAGER'S BLADE",
				"default_bg": "cg_harv_03_fern_inspect",
				"beats": [
					{
						"speaker": "Herbalist Fern", "sub": "Sunmeadow Village Herbalist", "accent": Color(0.42, 0.88, 0.46),
						"bg": "cg_harv_03_fern_inspect", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.08, "kb_p0": Vector2(-0.010, 0.004), "kb_p1": Vector2(0.006, 0.008),
						"text": "Oh, look at these Sunberries, %s — glossy skins, crisp green leaves, and not a single bruised stem! You've got a natural touch for the meadow." % pname,
					},
					{
						"speaker": "Herbalist Fern", "sub": "Sunmeadow Village Herbalist", "accent": Color(0.42, 0.88, 0.46),
						"bg": "cg_harv_04_fern_mastery", "full_cg": true, "active": "left", "sfx": "skill_level_up",
						"kb_z0": 1.03, "kb_z1": 1.10, "kb_p0": Vector2(0.004, 0.006), "kb_p1": Vector2(0.018, 0.010),
						"text": "That Flint Forager's Sickle is officially yours to keep! Forage berries, crisp apples, chanterelles, and rare herbs across Solara — and stop back by anytime for my Daily Foraging Orders!",
					},
				],
			}
		"maren_cook_intro":
			return {
				"chapter": "COOKING QUEST",
				"title": "GRANDMA MAREN'S HEARTH TRIAL",
				"default_bg": "cg_cook_01_maren_meet",
				"beats": [
					{
						"speaker": "Grandma Maren", "sub": "Sunmeadow Hearth Cook", "accent": Color(0.98, 0.72, 0.34),
						"bg": "cg_cook_01_maren_meet", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(-0.018, 0.008),
						"text": "Well come right in out of the breeze, %s! Pull up by the hearth — a young Wayfarer heading down Solara's trails can't live on cold trail rations forever." % pname,
					},
					{
						"speaker": "Grandma Maren", "sub": "Sunmeadow Hearth Cook", "accent": Color(0.98, 0.72, 0.34),
						"bg": "cg_cook_01_maren_meet", "full_cg": true, "active": "left",
						"kb_z0": 1.06, "kb_z1": 1.11, "kb_p0": Vector2(-0.016, 0.006), "kb_p1": Vector2(-0.026, 0.010),
						"text": "Whether you're roasting river fish over a woodland campfire or simmering herb teas right here on my cast-iron stove, good cooking keeps both you and your Wildkin fighting strong.",
					},
					{
						"speaker": "Grandma Maren", "sub": "Sunmeadow Hearth Cook", "accent": Color(0.98, 0.72, 0.34),
						"bg": "cg_cook_02_maren_lesson", "full_cg": true, "active": "left",
						"kb_z0": 1.03, "kb_z1": 1.09, "kb_p0": Vector2(-0.006, 0.004), "kb_p1": Vector2(0.012, 0.008),
						"text": "Take these two fresh Sunmeadow Minnows right here, dear. Step over to my glowing Hearth Cookstove — or any lit campfire outside — sear up 1 Pan-Seared Minnow Skewer, and bring it over for me to taste!",
					},
				],
			}
		"maren_cook_complete":
			return {
				"chapter": "COOKING UNLOCKED",
				"title": "THE WARMTH OF THE HEARTH",
				"default_bg": "cg_cook_03_maren_taste",
				"beats": [
					{
						"speaker": "Grandma Maren", "sub": "Sunmeadow Hearth Cook", "accent": Color(0.98, 0.72, 0.34),
						"bg": "cg_cook_03_maren_taste", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.08, "kb_p0": Vector2(-0.010, 0.004), "kb_p1": Vector2(0.006, 0.008),
						"text": "Mmm—just smell that crisp golden sear, %s! Flaky inside, zero char on the skin, and warm with meadow herbs. You've got real hearth-cook hands!" % pname,
					},
					{
						"speaker": "Grandma Maren", "sub": "Sunmeadow Hearth Cook", "accent": Color(0.98, 0.72, 0.34),
						"bg": "cg_cook_04_maren_mastery", "full_cg": true, "active": "left", "sfx": "skill_level_up",
						"kb_z0": 1.03, "kb_z1": 1.10, "kb_p0": Vector2(0.004, 0.006), "kb_p1": Vector2(0.018, 0.010),
						"text": "You're officially a Hearth Cook of Sunmeadow! My cast-iron stove is always open to you whenever you visit, and drop by every day for my Daily Hearth Orders whenever you want extra Gold and Cooking XP!",
					},
				],
			}
		"barnaby_fish_intro":
			var has_f1 := FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/cutscenes/cg-fish-01-barnaby-meet.jpg"))
			var has_f2 := FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/cutscenes/cg-fish-02-barnaby-quest.jpg"))
			return {
				"chapter": "FISHING QUEST",
				"title": "ANGLER BARNABY'S RIVER LESSON",
				"default_bg": "cg_fish_01_barnaby_meet" if has_f1 else "sunmeadow_peaceful",
				"beats": [
					{
						"speaker": "Angler Barnaby", "sub": "Sunmeadow Master Angler", "accent": Color(0.38, 0.84, 0.98),
						"bg": "cg_fish_01_barnaby_meet" if has_f1 else "sunmeadow_peaceful",
						"full_cg": has_f1, "left": "barnaby", "right": "hero", "active": "left", "music": "village",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(-0.018, 0.008),
						"text": "Well howdy there, %s! Fine afternoon down by Sunmeadow River, isn't it? See those ripples and splashes along the bend — the brook perch and silver trout are jumping and biting strong today!" % pname,
					},
					{
						"speaker": "Angler Barnaby", "sub": "Sunmeadow Master Angler", "accent": Color(0.38, 0.84, 0.98),
						"bg": "cg_fish_01_barnaby_meet" if has_f1 else "sunmeadow_peaceful",
						"full_cg": has_f1, "left": "barnaby", "right": "hero", "active": "left",
						"kb_z0": 1.06, "kb_z1": 1.11, "kb_p0": Vector2(-0.014, 0.006), "kb_p1": Vector2(-0.024, 0.010),
						"text": "Every seasoned Wayfarer learns how to read the water. Catching fresh river fish keeps your Wildkin fed on long trails — and with the right bait, you can even haul in prized ★ Trophy lunkers or rare Water Wildkin!",
					},
					{
						"speaker": "Angler Barnaby", "sub": "Sunmeadow Master Angler", "accent": Color(0.38, 0.84, 0.98),
						"bg": "cg_fish_02_barnaby_quest" if has_f2 else "sunmeadow_dawn",
						"full_cg": has_f2, "left": "barnaby", "right": "hero", "active": "left", "sfx": "confirm",
						"kb_z0": 1.02, "kb_z1": 1.08, "kb_p0": Vector2(0.006, 0.004), "kb_p1": Vector2(0.018, 0.008),
						"text": "I've got a spare hand-bound Reed Fishing Rod with your name on it — trouble is, I dropped my Heirloom Brass Reel across the wooden bridge along the southern riverbank meadow! Fetch that gleaming brass reel back to me, and I'll teach you the ways of Solara angling!",
					},
				],
			}
		"barnaby_fish_complete":
			var has_f3 := FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/cutscenes/cg-fish-03-barnaby-reel.jpg"))
			var has_f4 := FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/cutscenes/cg-fish-04-barnaby-mastery.jpg"))
			return {
				"chapter": "FISHING UNLOCKED",
				"title": "THE RIVER WAYFARER",
				"default_bg": "cg_fish_03_barnaby_reel" if has_f3 else "sunmeadow_dawn",
				"beats": [
					{
						"speaker": "Angler Barnaby", "sub": "Sunmeadow Master Angler", "accent": Color(0.38, 0.84, 0.98),
						"bg": "cg_fish_03_barnaby_reel" if has_f3 else "sunmeadow_dawn",
						"full_cg": has_f3, "left": "barnaby", "right": "hero", "active": "left", "music": "village",
						"kb_z0": 1.02, "kb_z1": 1.08, "kb_p0": Vector2(-0.010, 0.004), "kb_p1": Vector2(0.006, 0.008),
						"text": "By Solara's tide — you found my Heirloom Brass Reel, %s! Not a scratch on the gears either. That reel's been in my tackle box since I was your age!" % pname,
					},
					{
						"speaker": "Angler Barnaby", "sub": "Sunmeadow Master Angler", "accent": Color(0.38, 0.84, 0.98),
						"bg": "cg_fish_04_barnaby_mastery" if has_f4 else "sunmeadow_peaceful",
						"full_cg": has_f4, "left": "barnaby", "right": "hero", "active": "left", "sfx": "skill_level_up",
						"kb_z0": 1.03, "kb_z1": 1.10, "kb_p0": Vector2(0.004, 0.006), "kb_p1": Vector2(0.018, 0.010),
						"text": "As promised, this hand-bound Reed Fishing Rod and 5 fresh River Worms are officially yours! Click any rippling river or pond spot where fish are splashing to cast your line — and step inside Merchant Corin's Hook & Line Tackle shop behind me anytime for upgraded Fishing Rods, Baits, or to sell your catch!",
					},
				],
			}
		"torin_kindling_intro":
			return {
				"chapter": "KINDLING QUEST",
				"title": "EMBERKEEPER TORIN'S FIRST FLAME",
				"default_bg": "cg_kind_01_torin_meet",
				"beats": [
					{
						"speaker": "Emberkeeper Torin", "sub": "Foothill Firekeeper", "accent": Color(1.0, 0.62, 0.24),
						"bg": "cg_kind_01_torin_meet", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(-0.018, 0.008),
						"text": "Welcome to my camp, %s — warm your hands by the fire if you've walked far. Name's Torin. I've kept trail fires burning from Sunmeadow all the way up to the high ridges." % pname,
					},
					{
						"speaker": "Emberkeeper Torin", "sub": "Foothill Firekeeper", "accent": Color(1.0, 0.62, 0.24),
						"bg": "cg_kind_01_torin_meet", "full_cg": true, "active": "left",
						"kb_z0": 1.06, "kb_z1": 1.11, "kb_p0": Vector2(-0.014, 0.006), "kb_p1": Vector2(-0.024, 0.010),
						"text": "A seasoned Wayfarer never relies on someone else's hearth. Out in the wilds, a good campfire cooks your rations, drives off damp chill, and wraps you and your Wildkin in Hearth Warmth.",
					},
					{
						"speaker": "Emberkeeper Torin", "sub": "Foothill Firekeeper", "accent": Color(1.0, 0.62, 0.24),
						"bg": "cg_kind_02_torin_flint", "full_cg": true, "active": "left", "sfx": "confirm",
						"kb_z0": 1.02, "kb_z1": 1.08, "kb_p0": Vector2(0.004, 0.004), "kb_p1": Vector2(0.016, 0.008),
						"text": "Take this Flint & Dry Moss and a pair of split Birch Logs. Angle the steel briskly across the flint edge — open your Bag, light a fresh campfire right out here in the clearing, and let me see your spark!",
					},
				],
			}
		"torin_kindling_complete":
			return {
				"chapter": "KINDLING UNLOCKED",
				"title": "KEEPER OF THE TRAIL FIRE",
				"default_bg": "cg_kind_03_torin_complete",
				"beats": [
					{
						"speaker": "Emberkeeper Torin", "sub": "Foothill Firekeeper", "accent": Color(1.0, 0.62, 0.24),
						"bg": "cg_kind_03_torin_complete", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(0.008, 0.008),
						"text": "Hah! Clean sparks, steady wrist, and a textbook catch — that blaze took right hold, %s! Not a wasted strike!" % pname,
					},
					{
						"speaker": "Emberkeeper Torin", "sub": "Foothill Firekeeper", "accent": Color(1.0, 0.62, 0.24),
						"bg": "cg_kind_03_torin_complete", "full_cg": true, "active": "left", "sfx": "skill_level_up",
						"kb_z0": 1.06, "kb_z1": 1.12, "kb_p0": Vector2(0.004, 0.006), "kb_p1": Vector2(0.018, 0.010),
						"text": "That Flint & Dry Moss is yours for good. As your Kindling skill grows, stoke fires with finer timber for stronger Hearth Warmth buffs and seasoned charcoal — and swing back by my camp anytime for upgraded Firestrikers!",
					},
				],
			}
		"vespera_alchemy_intro":
			return {
				"chapter": "ALCHEMY QUEST",
				"title": "APOTHECARY VESPERA'S FIRST DRAUGHT",
				"default_bg": "cg_alc_01_vespera_meet",
				"beats": [
					{
						"speaker": "Apothecary Vespera", "sub": "Foothill Master Alchemist", "accent": Color(0.76, 0.56, 1.0),
						"bg": "cg_alc_01_vespera_meet", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(-0.018, 0.008),
						"text": "Well now — a curious Wayfarer found my quiet foothill cabin! Welcome inside, %s. I'm Vespera." % pname,
					},
					{
						"speaker": "Apothecary Vespera", "sub": "Foothill Master Alchemist", "accent": Color(0.76, 0.56, 1.0),
						"bg": "cg_alc_01_vespera_meet", "full_cg": true, "active": "left",
						"kb_z0": 1.06, "kb_z1": 1.11, "kb_p0": Vector2(-0.014, 0.006), "kb_p1": Vector2(-0.024, 0.010),
						"text": "Campfire cooking restores health and steadies your hands, while brewed drinks refresh tired moves — but Alchemy unlocks an older craft: status remedies, battle tonics, wild wards, and even reviving fainted Wildkin.",
					},
					{
						"speaker": "Apothecary Vespera", "sub": "Foothill Master Alchemist", "accent": Color(0.76, 0.56, 1.0),
						"bg": "cg_alc_02_vespera_herbs", "full_cg": true, "active": "left", "sfx": "confirm",
						"kb_z0": 1.02, "kb_z1": 1.08, "kb_p0": Vector2(0.004, 0.004), "kb_p1": Vector2(0.016, 0.008),
						"text": "Take these sprigs of fresh Silvermint and a bucket of clear spring water. Step over to my gleaming Brass Alembic right here, distill a single Antidote Vial, and let me inspect your handiwork!",
					},
				],
			}
		"vespera_alchemy_complete":
			return {
				"chapter": "ALCHEMY UNLOCKED",
				"title": "THE ALCHEMIST'S CRAFT",
				"default_bg": "cg_alc_03_vespera_complete",
				"beats": [
					{
						"speaker": "Apothecary Vespera", "sub": "Foothill Master Alchemist", "accent": Color(0.76, 0.56, 1.0),
						"bg": "cg_alc_03_vespera_complete", "full_cg": true, "active": "left", "music": "hearth_cabin",
						"kb_z0": 1.02, "kb_z1": 1.07, "kb_p0": Vector2(-0.008, 0.004), "kb_p1": Vector2(0.006, 0.008),
						"text": "Crystal clear, crisp herbal aroma, and not a speck of sediment — a splendid first distillation, %s!" % pname,
					},
					{
						"speaker": "Apothecary Vespera", "sub": "Foothill Master Alchemist", "accent": Color(0.76, 0.56, 1.0),
						"bg": "cg_alc_03_vespera_complete", "full_cg": true, "active": "left", "sfx": "skill_level_up",
						"kb_z0": 1.06, "kb_z1": 1.12, "kb_p0": Vector2(0.004, 0.006), "kb_p1": Vector2(0.018, 0.010),
						"text": "This portable Field Alembic Kit is yours — brew remedies and elixirs anywhere on the trail! And whenever you're passing through Amberleaf Foothills, my cabin Alembic grants +10% bonus Alchemy XP and extra double-brew odds!",
					},
				],
			}
		_:
			return {}

func play_cutscene(cs_id: String, on_complete: Callable = Callable()) -> void:
	var data := _get_cutscene_data(cs_id)
	if data.is_empty():
		if on_complete.is_valid():
			on_complete.call()
		return
	_cur_id = cs_id
	_on_complete = on_complete
	_beats.clear()
	for b in data["beats"]:
		_beats.append(b)
	_beat_idx = 0
	_chapter_pill.text = str(data["chapter"])
	_title_lbl.text = str(data["title"])
	_active = true
	visible = true
	AudioManager.set_cutscene_mode(true)
	_opened_msec = Time.get_ticks_msec()
	_show_beat(0, str(data["default_bg"]))

func _resolve_portrait(key: String, mood: String) -> Dictionary:
	if key.is_empty() or key == "none":
		return {"tex": null, "is_hero": false}
	if key == "hero":
		var preset := GameState.hero_preset
		var path := "res://assets/sprites/portrait-%s.png" % preset
		if mood in ["shocked", "serious"]:
			if preset == "hero-male-1":
				path = "res://assets/cutscenes/portrait-hero-male-1-shocked.png"
			elif preset == "hero-female-1":
				path = "res://assets/cutscenes/portrait-hero-female-1-shocked.png"
		return {"tex": GameState.load_tex(path), "is_hero": true}
	if key == "aldric":
		var p := "res://assets/cutscenes/portrait-aldric.png"
		if mood == "shocked": p = "res://assets/cutscenes/portrait-aldric-shocked.png"
		elif mood == "serious": p = "res://assets/cutscenes/portrait-aldric-serious.png"
		elif mood == "thinking": p = "res://assets/cutscenes/portrait-aldric-thinking.png"
		return {"tex": GameState.load_tex(p), "is_hero": false}
	if key == "kael":
		var p := "res://assets/cutscenes/portrait-kael-shocked.png" if mood in ["shocked", "serious"] else "res://assets/cutscenes/portrait-kael.png"
		return {"tex": GameState.load_tex(p), "is_hero": false}
	if key == "vex":
		return {"tex": GameState.load_tex("res://assets/cutscenes/portrait-vex.png"), "is_hero": false}
	if key == "barnaby":
		return {"tex": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-angler-barnaby.png"), "is_hero": false}
	return {"tex": null, "is_hero": false}

func _apply_portrait(rect: TextureRect, mat: ShaderMaterial, key: String, mood: String, is_active: bool) -> void:
	var info := _resolve_portrait(key, mood)
	var tex: Texture2D = info["tex"]
	rect.visible = (tex != null)
	if tex == null:
		return
	rect.texture = tex
	if bool(info["is_hero"]):
		rect.material = mat
		GameState.apply_outfit_dye_to_material(mat, GameState.hero_preset, GameState.outfit_top_name, GameState.outfit_bottom_name, true)
	else:
		rect.material = null
	rect.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_active else Color(0.56, 0.56, 0.62, 0.90)

func _show_beat(idx: int, default_bg: String) -> void:
	if idx < 0 or idx >= _beats.size():
		_finish_cutscene()
		return
	var b: Dictionary = _beats[idx]
	var bg_key: String = str(b.get("bg", default_bg))
	if BACKDROPS.has(bg_key):
		_bg_rect.texture = GameState.load_tex(str(BACKDROPS[bg_key]))

	# Silky sub-pixel GPU UV Ken Burns camera pan/zoom (ZERO Control pixel-snap shaking!)
	var is_full_cg := bool(b.get("full_cg", false))
	_kb_active = is_full_cg or b.has("kb_z0")
	_kb_elapsed = 0.0
	_kb_dur = float(b.get("kb_dur", 7.2))
	_kb_zoom_from = float(b.get("kb_z0", 1.02 if is_full_cg else 1.0))
	_kb_zoom_to = float(b.get("kb_z1", 1.08 if is_full_cg else 1.0))
	_kb_pan_from = b.get("kb_p0", Vector2.ZERO)
	_kb_pan_to = b.get("kb_p1", Vector2.ZERO)
	if _kb_shader_mat != null:
		_kb_shader_mat.set_shader_parameter("kb_zoom", _kb_zoom_from if _kb_active else 1.0)
		_kb_shader_mat.set_shader_parameter("kb_pan", _kb_pan_from if _kb_active else Vector2.ZERO)

	var active_side: String = str(b.get("active", "center"))
	var l_key: String = "" if is_full_cg else str(b.get("left", ""))
	var l_mood: String = str(b.get("left_mood", "neutral"))
	var r_key: String = "" if is_full_cg else str(b.get("right", ""))
	_apply_portrait(_left_portrait, _left_hero_mat, l_key, l_mood, active_side == "left" or active_side == "center")
	_apply_portrait(_right_portrait, _right_hero_mat, r_key, str(b.get("right_mood", "neutral")), active_side == "right" or active_side == "center")

	# Activate live animated azure Heartshard radiance whenever Aldric holds up the crystal!
	_shard_glow_active = (l_key == "aldric" and l_mood == "thinking")
	if _shard_aura_outer != null:
		_shard_aura_outer.visible = _shard_glow_active
	if _shard_aura_star != null:
		_shard_aura_star.visible = _shard_glow_active

	# Activate live animated azure stone radiance directly on full-bleed CGs (tracked to GPU Ken Burns pan/zoom!)
	_cg_glow_active = b.has("stone_glow_uv")
	if _cg_glow_active:
		_cg_glow_uv = b.get("stone_glow_uv", Vector2(0.425, 0.605))
		_cg_glow_scale = float(b.get("stone_glow_scale", 1.0))
	if _cg_glow_outer != null:
		_cg_glow_outer.visible = _cg_glow_active
	if _cg_glow_star != null:
		_cg_glow_star.visible = _cg_glow_active

	for c in _showcase_row.get_children():
		c.queue_free()
	_showcase_actors.clear()
	var sc_list: Array = b.get("showcase", [])
	_showcase_row.visible = not sc_list.is_empty()
	var add_sc := CanvasItemMaterial.new()
	add_sc.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var idx_s := 0
	for sp_id in sc_list:
		var sid := str(sp_id)
		var meta: Dictionary = GameState.SPECIES_DB.get(sid, {"name": sid.capitalize(), "type": "Wildkin"})
		var el_col := Color(0.34, 0.88, 0.44)
		if sid == "blazeling":
			el_col = Color(1.0, 0.48, 0.16)
		elif sid == "finspark":
			el_col = Color(0.24, 0.82, 1.0)

		var col_box := VBoxContainer.new()
		col_box.custom_minimum_size = Vector2(156, 200)
		col_box.alignment = BoxContainer.ALIGNMENT_END
		col_box.add_theme_constant_override("separation", 6)
		col_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_showcase_row.add_child(col_box)

		var stage := Control.new()
		stage.custom_minimum_size = Vector2(156, 152)
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_box.add_child(stage)

		# Glowing Elemental Aura Disc behind each Wildkin (grounds them into the Guildhall light!)
		var aura := TextureRect.new()
		aura.texture = _showcase_aura_tex
		aura.material = add_sc
		aura.modulate = Color(el_col.r, el_col.g, el_col.b, 0.62)
		aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		aura.stretch_mode = TextureRect.STRETCH_SCALE
		aura.size = Vector2(146, 146)
		aura.pivot_offset = Vector2(73, 73)
		aura.position = Vector2(5, 8)
		aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(aura)

		# Soft Grounded Contact Shadow right under the starter's feet (eliminates floating sticker look!)
		var shad := TextureRect.new()
		shad.texture = _showcase_shadow_tex
		shad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shad.stretch_mode = TextureRect.STRETCH_SCALE
		shad.size = Vector2(104, 24)
		shad.pivot_offset = Vector2(52, 12)
		shad.position = Vector2(26, 126)
		shad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(shad)

		# Living Animated Wildkin Sprite (pivoted at feet for natural breathing squash/stretch + eager hops!)
		var sp_path := "res://assets/sprites/%s.png" % sid
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = GameState.load_crisp_tex(sp_path)
		tr.size = Vector2(132, 132)
		tr.pivot_offset = Vector2(66, 126)
		tr.position = Vector2(12, 12)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(tr)

		# Crisp Storybook Elemental Nameplate Pill underneath
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.09, 0.07, 0.90), el_col.lerp(Color(0.95, 0.85, 0.55), 0.35), 8, 2, 12, 3))
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col_box.add_child(pill)

		var nlbl := Label.new()
		nlbl.text = "%s · %s" % [str(meta.get("name", sid.capitalize())), str(meta.get("type", ""))]
		nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nlbl.add_theme_font_size_override("font_size", 12)
		nlbl.add_theme_color_override("font_color", Color(0.98, 0.95, 0.86))
		pill.add_child(nlbl)

		_showcase_actors.append({
			"sprite": tr, "shadow": shad, "aura": aura,
			"base_y": 12.0, "phase": float(idx_s) * 2.15, "el_col": el_col,
		})
		idx_s += 1

	var sp_name: String = str(b.get("speaker", ""))
	var is_narr := sp_name.is_empty() or sp_name == "Narrator"
	if _speaker_row != null:
		_speaker_row.visible = not is_narr
	_speaker_badge.text = "" if is_narr else sp_name
	_speaker_badge.add_theme_color_override("font_color", b.get("accent", Color(1.0, 0.88, 0.46)))
	_speaker_sub.text = "" if is_narr else str(b.get("sub", ""))
	_full_text = str(b.get("text", ""))
	_shown_chars = 0.0
	_body_lbl.text = ""
	_hint_lbl.text = "Click or press Space to continue  (%d / %d)" % [idx + 1, _beats.size()]
	_next_btn.text = "Begin ->" if idx == _beats.size() - 1 else "Continue ->"

	# Dynamic per-beat cutscene soundtrack & dramatic SFX cues!
	var cue_music := str(b.get("music", ""))
	if not cue_music.is_empty():
		AudioManager.play_music(cue_music, 0.35)
	var cue_sfx := str(b.get("sfx", ""))
	if not cue_sfx.is_empty() and AudioManager.has_method(cue_sfx):
		AudioManager.call(cue_sfx)

	if bool(b.get("shake", false)):
		_shake_timer = 0.42
	if bool(b.get("blackout", false)):
		_blackout_rect.color.a = 1.0
		var btw := create_tween()
		btw.tween_property(_blackout_rect, "color:a", 0.0, 0.35).set_delay(0.14)
	if bool(b.get("flash", false)):
		_flash_rect.color.a = 0.82
		var ftw := create_tween()
		ftw.tween_property(_flash_rect, "color:a", 0.0, 0.38).set_delay(0.08)

func _advance() -> void:
	if not _active:
		return
	if int(_shown_chars) < _full_text.length():
		_shown_chars = float(_full_text.length())
		_body_lbl.text = _full_text
		return
	if _beat_idx + 1 < _beats.size():
		_beat_idx += 1
		var def_bg := str(_get_cutscene_data(_cur_id).get("default_bg", "sunmeadow_dawn"))
		_show_beat(_beat_idx, def_bg)
	else:
		_finish_cutscene()

func _finish_cutscene() -> void:
	if not _active:
		return
	_active = false
	visible = false
	_root.position = Vector2.ZERO
	AudioManager.set_cutscene_mode(false)
	var finished_id := _cur_id
	if finished_id == "prologue_fracture" and not bool(GameState.flags.get("seen_guildhall_cutscene", false)):
		# Keep the intense Rift Omen soundtrack rolling seamlessly until you enter the Guildhall!
		AudioManager.set_overworld_music_memory("rift_omen")
		AudioManager.play_music("rift_omen", 0.0)
	elif finished_id == "chapter1_lab_bonding":
		AudioManager.set_overworld_music_memory("mystic")
		AudioManager.play_music("mystic", 0.65)
	else:
		AudioManager.resume_overworld_music(0.45)
	var cb := _on_complete
	_on_complete = Callable()
	cutscene_finished.emit(finished_id)
	if cb.is_valid():
		cb.call()

func _process(delta: float) -> void:
	if not _active:
		return
	if int(_shown_chars) < _full_text.length():
		_shown_chars = minf(float(_full_text.length()), _shown_chars + delta * 78.0)
		_body_lbl.text = _full_text.substr(0, int(_shown_chars))
	var cur_z := 1.0
	var cur_p := Vector2.ZERO
	if _kb_active and _kb_shader_mat != null:
		_kb_elapsed = minf(_kb_dur, _kb_elapsed + delta)
		var u_kb := clampf(_kb_elapsed / maxf(0.1, _kb_dur), 0.0, 1.0)
		var ease_u := u_kb * u_kb * (3.0 - 2.0 * u_kb)
		cur_z = lerpf(_kb_zoom_from, _kb_zoom_to, ease_u)
		cur_p = _kb_pan_from.lerp(_kb_pan_to, ease_u)
		_kb_shader_mat.set_shader_parameter("kb_zoom", cur_z)
		_kb_shader_mat.set_shader_parameter("kb_pan", cur_p)

	# Living animated azure crystal aura + starlight glint locked onto full-bleed CG stone coordinates!
	if _cg_glow_active and _cg_glow_outer != null and _cg_glow_star != null and _bg_rect != null:
		var rect_sz := _bg_rect.size
		var tex_ar := 16.0 / 9.0
		if _bg_rect.texture != null and _bg_rect.texture.get_height() > 0:
			tex_ar = float(_bg_rect.texture.get_width()) / float(_bg_rect.texture.get_height())
		var draw_sz := rect_sz
		var draw_off := Vector2.ZERO
		if rect_sz.y > 0.0 and (rect_sz.x / rect_sz.y) > tex_ar:
			draw_sz = Vector2(rect_sz.x, rect_sz.x / tex_ar)
			draw_off = Vector2(0.0, (rect_sz.y - draw_sz.y) * 0.5)
		else:
			draw_sz = Vector2(rect_sz.y * tex_ar, rect_sz.y)
			draw_off = Vector2((rect_sz.x - draw_sz.x) * 0.5, 0.0)
		var screen_uv := (_cg_glow_uv - Vector2(0.5, 0.5) - cur_p) * cur_z + Vector2(0.5, 0.5)
		var pt := _bg_rect.position + draw_off + Vector2(screen_uv.x * draw_sz.x, screen_uv.y * draw_sz.y)
		var tc := Time.get_ticks_msec() * 0.001
		var cp := 0.5 + 0.5 * sin(tc * 3.6)
		var sz_f := (draw_sz.y / 720.0) * _cg_glow_scale
		_cg_glow_outer.position = pt - _cg_glow_outer.pivot_offset
		_cg_glow_outer.scale = Vector2.ONE * (0.90 + cp * 0.22) * sz_f
		_cg_glow_outer.modulate = Color(1.0, 1.0, 1.0, 0.62 + cp * 0.34)
		_cg_glow_star.position = pt - _cg_glow_star.pivot_offset
		_cg_glow_star.scale = Vector2.ONE * (0.82 + (0.5 + 0.5 * cos(tc * 5.0)) * 0.28) * sz_f
		_cg_glow_star.rotation = sin(tc * 1.15) * 0.22
		_cg_glow_star.modulate = Color(1.0, 1.0, 1.0, 0.58 + cp * 0.38)

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var mag := (_shake_timer / 0.42) * 9.0
		_root.position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	elif _root.position != Vector2.ZERO:
		_root.position = Vector2.ZERO

	# Living azure Heartshard glow pulse & shimmering starlight glint in Aldric's hand!
	if _shard_glow_active and _shard_aura_outer != null and _shard_aura_star != null:
		var t := Time.get_ticks_msec() * 0.001
		var pulse := 0.5 + 0.5 * sin(t * 3.8)
		var s_out := 0.94 + pulse * 0.18
		_shard_aura_outer.scale = Vector2(s_out, s_out)
		_shard_aura_outer.modulate = Color(1.0, 1.0, 1.0, 0.72 + pulse * 0.28)
		var s_star := 0.85 + (0.5 + 0.5 * cos(t * 5.2)) * 0.26
		_shard_aura_star.scale = Vector2(s_star, s_star)
		_shard_aura_star.rotation = sin(t * 1.1) * 0.18
		_shard_aura_star.modulate = Color(1.0, 1.0, 1.0, 0.62 + pulse * 0.34)

	# Natural living idle animation for Showcase Starters (feet-planted breathing, playful sway, eager hops & aura pulse!)
	if not _showcase_actors.is_empty():
		var ts := Time.get_ticks_msec() * 0.001
		for act in _showcase_actors:
			var sp: TextureRect = act["sprite"]
			var sh: TextureRect = act["shadow"]
			var au: TextureRect = act["aura"]
			if sp == null or not is_instance_valid(sp):
				continue
			var ph: float = float(act["phase"])
			var breath := sin(ts * 3.2 + ph)
			var sway := sin(ts * 1.85 + ph * 1.3) * 0.042
			# Periodic eager little hop (every 3.6s, staggered per Wildkin!)
			var hop_cycle := fposmod(ts + ph * 0.85, 3.6)
			var hop_y := 0.0
			var sx := 1.0 - breath * 0.026
			var sy := 1.0 + breath * 0.038
			var sh_scale := 1.0
			if hop_cycle < 0.10:
				# Pre-hop crouch squash
				var c := sin((hop_cycle / 0.10) * PI)
				sx += c * 0.07
				sy -= c * 0.08
			elif hop_cycle < 0.44:
				# Eager airborne hop arc!
				var u_h := (hop_cycle - 0.10) / 0.34
				var arc := sin(u_h * PI)
				hop_y = -arc * 18.0
				sx -= arc * 0.04
				sy += arc * 0.06
				sh_scale = 1.0 - arc * 0.24
			elif hop_cycle < 0.56:
				# Soft landing cushion squash
				var l := sin(((hop_cycle - 0.44) / 0.12) * PI)
				sx += l * 0.06
				sy -= l * 0.07
			sp.position.y = float(act["base_y"]) + hop_y
			sp.scale = Vector2(sx, sy)
			sp.rotation = sway
			if sh != null:
				sh.scale = Vector2(sh_scale, sh_scale)
				sh.modulate.a = clampf(0.85 * sh_scale, 0.35, 0.90)
			if au != null:
				var ap := 0.5 + 0.5 * sin(ts * 2.8 + ph)
				var asc := 0.92 + ap * 0.14
				au.scale = Vector2(asc, asc)
				var ec: Color = act["el_col"]
				au.modulate = Color(ec.r, ec.g, ec.b, 0.46 + ap * 0.24)

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if Time.get_ticks_msec() - _opened_msec < 200:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _next_btn.get_global_rect().has_point(mb.position):
				return
			# Allow Skip button click cleanly
			for child in _root.get_children():
				if child is HBoxContainer:
					for sub in child.get_children():
						if sub is Button and (sub as Button).get_global_rect().has_point(mb.position):
							return
			get_viewport().set_input_as_handled()
			_advance()
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
				get_viewport().set_input_as_handled()
				_advance()
			elif ke.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_finish_cutscene()
