class_name HeroHD2D
extends Node3D

# High-Craft 8-Directional Hand-Painted HD-2D Hero Controller (Wayfarer M1 Prototype).
# Features:
# - Exact portrait-matched high-res 384x420 RGBA sprite sheets (zero blur, zero shader artifacts!)
# - Full 8-directional facing (S, SE, E, NE, N, NW, W, SW) for smooth 42-deg bridge crossings
# - Distance-driven 6-frame smooth walk/run cycle with torso-locked zero-wobble alignment
# - Subtle idle breathing, organic stride bounce, momentum lean, and grounded Contact AO boot shadow
# - Dedicated Front / Side / Back hand-painted seated poses for all 4 Fountain Benches

const WORLD_STAND_H := 2.22
const WORLD_SIT_H := 2.26 # Calibrated 1:1 with new 5-cell foreshortened isometric sit sheet!
const CELL_W := 384
const CELL_H := 420
const TILT_X_DEG := -18.0

const TEX_IDLE := "res://assets/sprites/hero_hd2d/wayfarer_m1_idle.png"
const TEX_SIT := "res://assets/sprites/hero_hd2d/wayfarer_m1_sit.png"
const TEX_HELD_ROD := "res://assets/sprites/prop-held-fishing-rod.png"
# Preset-keyed extensible tool sprite tables (add future hero presets or axes/pickaxes here with zero code rewrites!)
const TOOL_SHEETS := {
	"hero-male-1": {
		"fishing_rod": {
			"idle_path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_idle_8dir.png",
			"idle_cell": Vector2i(640, 520),
			"walk_path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_down.png",
			"walk_cell": Vector2i(640, 520),
			"cast_path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_cast.png",
			"cast_cell": Vector2i(620, 440),
			# Calibrated exact pixel (dx_from_center, dy_from_bottom) for each of the 4 cast poses:
			# 0=Down, 1=Down-Right, 2=Right, 3=Up
			"cast_tips": [Vector2(124.0, 318.0), Vector2(161.0, 319.0), Vector2(188.0, 334.0), Vector2(94.0, 340.0)],
		},
	},
}
const CAST_CELL := {
	"down": [0, false],
	"down_right": [1, false],
	"right": [2, false],
	"up_right": [3, false],
	"up": [3, false],
	"up_left": [3, true],
	"left": [2, true],
	"down_left": [1, true],
}
const ROD_IDLE_8DIR_CELL := {
	"down": 0,
	"down_right": 1,
	"right": 2,
	"up_right": 3,
	"up": 4,
	"up_left": 5,
	"left": 6,
	"down_left": 7,
}
const ROD_WALK_SHEETS := {
	"down": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_down.png", "frames": 6, "flip": false},
	"down_right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_down_right.png", "frames": 4, "flip": false},
	"right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_right.png", "frames": 6, "flip": false},
	"up_right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_up_right.png", "frames": 4, "flip": false},
	"up": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_up.png", "frames": 6, "flip": false},
	"up_left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_up_left.png", "frames": 4, "flip": false},
	"left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_left.png", "frames": 6, "flip": false},
	"down_left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_rod_walk_down_left.png", "frames": 4, "flip": false},
}
const WALK_SHEETS := {
	"down": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_down.png", "frames": 6, "flip": false},
	"down_right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_down_right.png", "frames": 4, "flip": false},
	"right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_right.png", "frames": 6, "flip": false},
	"up_right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_up_right.png", "frames": 4, "flip": false},
	"up": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_up.png", "frames": 6, "flip": false},
	"up_left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_up_right.png", "frames": 4, "flip": true},
	"left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_right.png", "frames": 6, "flip": true},
	"down_left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_down_right.png", "frames": 4, "flip": true},
}

const IDLE_CELL := {
	"down": [0, false],
	"down_right": [1, false],
	"right": [2, false],
	"up_right": [3, false],
	"up": [4, false],
	"up_left": [3, true],
	"left": [2, true],
	"down_left": [1, true],
}

const SIT_CELL := {
	"down": [0, false],
	"down_right": [1, false],
	"right": [2, false],
	"up_right": [3, false],
	"up": [4, false],
	"up_left": [3, true],
	"left": [2, true],
	"down_left": [1, true],
}

const OutfitShader3D := preload("res://shaders/outfit_recolor_3d.gdshader")

var _sprite: Sprite3D
var _tool_sprite: Sprite3D
var _outfit_mat: ShaderMaterial
var _shadow_disc: MeshInstance3D
var _tex_cache: Dictionary = {}

var _preset_id: String = "hero-male-1"
var _top_name: String = "Classic"
var _bottom_name: String = "Classic"
var _preview_flat: bool = false

var _dir8: String = "down"
var _state: String = "Idle" # "Idle" | "Walk" | "Run" | "Sit" | "Fish"
var _active_tool_kind: String = "" # "" | "fishing_rod" | future "axe" | "pickaxe"
var _is_fishing: bool = false
var _walk_phase: float = 0.0
var _idle_time: float = 0.0
var _lean_z: float = 0.0

func _ready() -> void:
	_sprite = Sprite3D.new()
	_sprite.name = "HeroSpriteHD2D"
	_sprite.centered = false
	_sprite.rotation_degrees = Vector3(0.0 if _preview_flat else TILT_X_DEG, 0.0, 0.0)
	_sprite.position = Vector3(0.0, 0.0 if _preview_flat else -0.04, 0.0)
	_sprite.shaded = true
	_sprite.double_sided = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.alpha_scissor_threshold = 0.45
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_sprite.modulate = Color(1.0, 0.96, 0.89, 1.0)
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.region_enabled = true

	_outfit_mat = ShaderMaterial.new()
	_outfit_mat.shader = OutfitShader3D
	_outfit_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	_sprite.material_override = _outfit_mat
	add_child(_sprite)

	# Modular Hand-Held Tool Sprite (Fishing Rod / future Woodcutting Axes!)
	# Child of _sprite so it inherits exact -18 deg tilt, stride bounce, momentum lean, and breathing —
	# keeping the hero's 8-directional 6-frame walking animation 100% identical whether holding a tool or not!
	_tool_sprite = Sprite3D.new()
	_tool_sprite.name = "HeldToolSprite"
	_tool_sprite.centered = false
	_tool_sprite.offset = Vector2(-86.0, -104.0)
	_tool_sprite.pixel_size = 0.0033
	_tool_sprite.shaded = true
	_tool_sprite.double_sided = true
	_tool_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_tool_sprite.alpha_scissor_threshold = 0.40
	_tool_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_tool_sprite.modulate = Color(1.0, 0.96, 0.89, 1.0)
	_tool_sprite.visible = false
	_sprite.add_child(_tool_sprite)

	# Grounded soft Contact AO oval right under his boots so he NEVER looks floating!
	_shadow_disc = MeshInstance3D.new()
	_shadow_disc.name = "BootContactAO"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.05, 0.62)
	_shadow_disc.mesh = pm
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shadow_disc.material_override = smat
	_shadow_disc.position = Vector3(0.0, 0.025, 0.0)
	_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_disc)

	_apply_dye_uniforms()
	_apply_frame()

func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t := GameState.load_crisp_tex(path)
	if t != null:
		_tex_cache[path] = t
	return t

func set_outline_width(_w: float) -> void:
	pass

func set_preview_flat(enabled: bool) -> void:
	_preview_flat = enabled
	if _sprite != null:
		_sprite.rotation_degrees = Vector3(0.0 if _preview_flat else TILT_X_DEG, 0.0, 0.0)
		_sprite.position = Vector3(0.0, 0.0 if _preview_flat else -0.04, 0.0)
	if _outfit_mat != null:
		_outfit_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))

func apply_customization(preset_id: String, top_name: String, bottom_name: String) -> void:
	_preset_id = preset_id if not preset_id.is_empty() else "hero-male-1"
	_top_name = top_name if not top_name.is_empty() else "Classic"
	_bottom_name = bottom_name if not bottom_name.is_empty() else "Classic"
	_apply_dye_uniforms()
	_apply_frame()

func _apply_dye_uniforms() -> void:
	if _outfit_mat == null:
		return
	GameState.apply_outfit_dye_to_material(_outfit_mat, _preset_id, _top_name, _bottom_name, false)

func set_facing_yaw(yaw_rad: float, _delta: float, _immediate: bool = false) -> void:
	# Convert 360-degree yaw (atan2(move.x, move.z)) cleanly to 8-directional octant!
	var deg := fposmod(rad_to_deg(yaw_rad) + 360.0, 360.0)
	var new_dir := "down"
	if deg >= 337.5 or deg < 22.5:
		new_dir = "down"
	elif deg < 67.5:
		new_dir = "down_right"
	elif deg < 112.5:
		new_dir = "right"
	elif deg < 157.5:
		new_dir = "up_right"
	elif deg < 202.5:
		new_dir = "up"
	elif deg < 247.5:
		new_dir = "up_left"
	elif deg < 292.5:
		new_dir = "left"
	else:
		new_dir = "down_left"

	if new_dir != _dir8:
		_dir8 = new_dir
		_apply_frame()

func set_active_tool_kind(tool_kind: String) -> void:
	if tool_kind != _active_tool_kind:
		_active_tool_kind = tool_kind
		_apply_frame()

func set_fishing_pose(enabled: bool) -> void:
	if enabled != _is_fishing:
		_is_fishing = enabled
		if _is_fishing:
			_state = "Fish"
		elif _state == "Fish":
			_state = "Idle"
		_apply_frame()

func get_rod_tip_world_pos() -> Vector3:
	# Compute exact 3D world position of the hero's fishing rod tip (matches Sprite3D tilt & flip_h!)
	var px_size := WORLD_STAND_H / float(CELL_H)
	var dx_px := 150.0
	var dy_px := 315.0
	var flip_h := false
	var preset_tools: Dictionary = TOOL_SHEETS.get(_preset_id, {})
	if preset_tools.has("fishing_rod"):
		var fdata: Dictionary = preset_tools["fishing_rod"]
		var cc: Array = CAST_CELL.get(_dir8, [0, false])
		var idx := int(cc[0])
		flip_h = bool(cc[1])
		var tips: Array = fdata.get("cast_tips", [])
		if idx >= 0 and idx < tips.size():
			var tp: Vector2 = tips[idx]
			dx_px = tp.x
			dy_px = tp.y
	else:
		# Clean generic fallback offset for future presets before custom cast sheets are added
		var cc2: Array = CAST_CELL.get(_dir8, [0, false])
		flip_h = bool(cc2[1])
	var local_x := (-dx_px if flip_h else dx_px) * px_size
	var local_y := dy_px * px_size
	var tilt_rad := deg_to_rad(0.0 if _preview_flat else TILT_X_DEG)
	# Sprite3D rotates around local X by TILT_X_DEG (-18 deg tilts top slightly toward -Z)
	var base_y := 0.0 if _preview_flat else -0.04
	var local_pt := Vector3(local_x, base_y + local_y * cos(tilt_rad), local_y * sin(tilt_rad))
	return global_transform * local_pt

func set_locomotion(speed_ratio: float, is_running: bool, is_sitting: bool) -> void:
	var desired := "Idle"
	if _is_fishing:
		desired = "Fish"
	elif is_sitting:
		desired = "Sit"
	elif speed_ratio > 0.08:
		desired = "Run" if is_running else "Walk"

	if desired != _state:
		_state = desired
		if _state == "Idle" or _state == "Fish":
			_walk_phase = 0.0
		_apply_frame()

func advance_stride(actual_moved: float, move_x: float, delta: float) -> void:
	var tilt_x := 0.0 if _preview_flat else TILT_X_DEG
	var base_y := 0.0 if _preview_flat else -0.04
	if _state == "Walk" or _state == "Run":
		# Smooth distance-synced frame rate: 1 full stride cycle every ~1.85–2.25m walked!
		var n_frames := 4
		var cycle_dist := 1.85
		if _preset_id == "hero-male-1":
			var info: Dictionary = WALK_SHEETS.get(_dir8, WALK_SHEETS["down"])
			n_frames = int(info["frames"])
			cycle_dist = 2.25 if n_frames == 6 else 1.85
		_walk_phase = fposmod(_walk_phase + (actual_moved / cycle_dist) * float(n_frames), float(n_frames))
		_apply_frame()

		# Subtle organic vertical step bounce (peaking softly mid-stride, planted on contact)
		var bounce := absf(sin((_walk_phase / float(n_frames)) * PI * 2.0)) * 0.045
		_sprite.position.y = lerpf(_sprite.position.y, base_y + bounce, clampf(delta * 20.0, 0.0, 1.0))
		# Subtle gentle lean into horizontal movement
		var target_lean := clampf(-move_x * 2.4, -2.5, 2.5)
		_lean_z = lerpf(_lean_z, target_lean, clampf(delta * 12.0, 0.0, 1.0))
		_sprite.rotation_degrees = Vector3(tilt_x, 0.0, _lean_z)
		_sprite.scale = _sprite.scale.lerp(Vector3.ONE, clampf(delta * 14.0, 0.0, 1.0))
		_shadow_disc.visible = not _preview_flat
		_update_held_tool_pose(sin((_walk_phase / float(n_frames)) * TAU) * 5.0)
	elif _state == "Sit":
		_sprite.position.y = -0.02
		_sprite.rotation_degrees = Vector3(tilt_x, 0.0, 0.0)
		_sprite.scale = Vector3.ONE
		_shadow_disc.visible = false
		_update_held_tool_pose(0.0)
	else:
		# Subtle living breathing idle
		_idle_time += delta
		var breath := 1.0 + sin(_idle_time * 2.4) * 0.012
		_sprite.scale = Vector3(1.0, breath, 1.0)
		_sprite.position.y = lerpf(_sprite.position.y, base_y, clampf(delta * 14.0, 0.0, 1.0))
		_lean_z = lerpf(_lean_z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		_sprite.rotation_degrees = Vector3(tilt_x, 0.0, _lean_z)
		_shadow_disc.visible = (not _preview_flat) and (_state != "Sit")
		_update_held_tool_pose(sin(_idle_time * 2.4) * 1.2)

func _dir8_to_dir4(d8: String) -> String:
	match d8:
		"up", "up_right", "up_left": return "up"
		"right": return "right"
		"left": return "left"
		_: return "down"

func _update_held_tool_pose(sway_deg: float = 0.0) -> void:
	if _tool_sprite == null:
		return
	var preset_tools: Dictionary = TOOL_SHEETS.get(_preset_id, {})
	# Presets registered in TOOL_SHEETS use genuine hand-painted over-the-shoulder rod sheets;
	# _tool_sprite stays hidden for them and acts as fallback only for other presets!
	var has_custom_rod := preset_tools.has("fishing_rod")
	var show_rod := (_active_tool_kind == "fishing_rod") and (not has_custom_rod) and (not _is_fishing) and (_state != "Fish") and (_state != "Sit") and (not _preview_flat)
	_tool_sprite.visible = show_rod
	if not show_rod:
		return
	if _tool_sprite.texture == null:
		_tool_sprite.texture = _get_tex(TEX_HELD_ROD)
	# Exact hand-grip anchor & natural carry angle across all 8 directions!
	# (scale.x = +1 points rod RIGHT, scale.x = -1 mirrors cleanly around exact hand-grip pivot to point LEFT!)
	var pos := Vector3(0.24, 0.96, 0.035)
	var rot_z := 50.0
	var sx := 1.0
	match _dir8:
		"down":
			pos = Vector3(0.25, 0.95, 0.038)
			rot_z = 54.0
			sx = 1.0
		"down_right":
			pos = Vector3(0.18, 0.97, 0.038)
			rot_z = 42.0
			sx = 1.0
		"right":
			pos = Vector3(0.10, 0.97, 0.038)
			rot_z = 35.0
			sx = 1.0
		"up_right":
			pos = Vector3(0.20, 0.98, -0.032)
			rot_z = 48.0
			sx = 1.0
		"up":
			pos = Vector3(0.25, 0.97, -0.032)
			rot_z = 56.0
			sx = 1.0
		"up_left":
			pos = Vector3(-0.20, 0.98, -0.032)
			rot_z = -48.0
			sx = -1.0
		"left":
			pos = Vector3(-0.10, 0.97, 0.038)
			rot_z = -35.0
			sx = -1.0
		"down_left":
			pos = Vector3(-0.18, 0.97, 0.038)
			rot_z = -42.0
			sx = -1.0
	_tool_sprite.position = pos
	_tool_sprite.scale = Vector3.ONE
	var is_left := (sx < 0.0)
	_tool_sprite.flip_h = is_left
	_tool_sprite.offset = Vector2(-426.0 if is_left else -86.0, -104.0)
	_tool_sprite.rotation_degrees = Vector3(0.0, 0.0, rot_z + sway_deg * sx)

func _apply_frame() -> void:
	if _sprite == null:
		return

	# Full 8-Directional Hand-Painted Over-The-Shoulder Fishing Rod Sheets (Idle, 6-Frame Walk/Run, Cast!)
	var preset_tools: Dictionary = TOOL_SHEETS.get(_preset_id, {})
	if (_is_fishing or _active_tool_kind == "fishing_rod") and _state != "Sit" and preset_tools.has("fishing_rod"):
		var fdata: Dictionary = preset_tools["fishing_rod"]
		var tex_t: Texture2D = null
		var cw := 540
		var ch := 440
		var col_idx := 0
		var flip_h_t := false

		if _is_fishing or _state == "Fish":
			tex_t = _get_tex(str(fdata["cast_path"]))
			var csz: Vector2i = fdata["cast_cell"]
			cw = csz.x; ch = csz.y
			var cc: Array = CAST_CELL.get(_dir8, [0, false])
			col_idx = int(cc[0])
			flip_h_t = bool(cc[1])
		elif _state == "Walk" or _state == "Run":
			var rinfo: Dictionary = ROD_WALK_SHEETS.get(_dir8, ROD_WALK_SHEETS["down"])
			tex_t = _get_tex(str(rinfo["path"]))
			var wsz: Vector2i = fdata["walk_cell"]
			cw = wsz.x; ch = wsz.y
			var n_frames: int = int(rinfo["frames"])
			col_idx = int(floor(_walk_phase)) % n_frames
			flip_h_t = bool(rinfo["flip"])
		else:
			tex_t = _get_tex(str(fdata["idle_path"]))
			var isz: Vector2i = fdata["idle_cell"]
			cw = isz.x; ch = isz.y
			col_idx = int(ROD_IDLE_8DIR_CELL.get(_dir8, 0))
			flip_h_t = false

		if tex_t != null:
			var tw_t := maxf(1.0, float(tex_t.get_width()))
			var th_t := maxf(1.0, float(tex_t.get_height()))
			_sprite.region_enabled = true
			_sprite.texture = tex_t
			_sprite.region_rect = Rect2(float(col_idx * cw), 0.0, float(cw), float(ch))
			_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
			_sprite.offset = Vector2(-float(cw) * 0.5, 0.0)
			_sprite.flip_h = flip_h_t
			if _outfit_mat != null:
				_outfit_mat.set_shader_parameter("sprite_tex", tex_t)
				_outfit_mat.set_shader_parameter("uv_region", Vector4(float(col_idx * cw) / tw_t, 0.0, float(cw) / tw_t, float(ch) / th_t))
			_update_held_tool_pose(0.0)
			return

	_update_held_tool_pose(0.0)

	# Full 8-directional HD-2D sprite sheets for Wayfarer M1
	if _preset_id == "hero-male-1":
		var tex: Texture2D = null
		var cell_idx := 0
		var flip_h := false
		var world_h := WORLD_STAND_H

		if _state == "Sit":
			tex = _get_tex(TEX_SIT)
			var sc: Array = SIT_CELL.get(_dir8, [0, false])
			cell_idx = int(sc[0])
			flip_h = bool(sc[1])
			world_h = WORLD_SIT_H
		elif _state == "Walk" or _state == "Run":
			var info: Dictionary = WALK_SHEETS.get(_dir8, WALK_SHEETS["down"])
			tex = _get_tex(str(info["path"]))
			var n_frames: int = int(info["frames"])
			cell_idx = int(floor(_walk_phase)) % n_frames
			flip_h = bool(info["flip"])
		else:
			tex = _get_tex(TEX_IDLE)
			var ic: Array = IDLE_CELL.get(_dir8, [0, false])
			cell_idx = int(ic[0])
			flip_h = bool(ic[1])

		if tex == null:
			return

		var tex_w := maxf(1.0, float(tex.get_width()))
		var tex_h := maxf(1.0, float(tex.get_height()))
		var reg_h := float(CELL_H)
		var off_y := 0.0
		# When seated facing UP (away from camera on a solid wooden bench), legs bend FORWARD away from camera
		# behind the seat plank — clip straight lower legs/boots below hips so they NEVER hang below the bench!
		if _state == "Sit" and _dir8 == "up":
			reg_h = float(CELL_H) * 0.66
			off_y = float(CELL_H) - reg_h
		_sprite.region_enabled = true
		_sprite.texture = tex
		_sprite.region_rect = Rect2(float(cell_idx * CELL_W), 0.0, float(CELL_W), reg_h)
		_sprite.pixel_size = world_h / float(CELL_H)
		_sprite.offset = Vector2(-float(CELL_W) * 0.5, off_y)
		_sprite.flip_h = flip_h
		if _outfit_mat != null:
			_outfit_mat.set_shader_parameter("sprite_tex", tex)
			_outfit_mat.set_shader_parameter("uv_region", Vector4(float(cell_idx * CELL_W) / tex_w, 0.0, float(CELL_W) / tex_w, reg_h / tex_h))
		return

	# 4-directional full-body hand-painted presets (Scout M2, Scholar M3, Wayfarer F1, Scout F2, Scholar F3)
	var d4 := _dir8_to_dir4(_dir8)
	var suffix := ""
	if _state == "Walk" or _state == "Run":
		var step_i := int(floor(_walk_phase)) % 4
		if step_i == 1:
			suffix = "-walk1"
		elif step_i == 3:
			suffix = "-walk2"
	var path := "res://assets/sprites/%s-%s%s.png" % [_preset_id, d4, suffix]
	var tex_p := _get_tex(path)
	if tex_p == null:
		tex_p = _get_tex("res://assets/sprites/%s-%s.png" % [_preset_id, d4])
	if tex_p == null:
		return
	var wh := WORLD_SIT_H if _state == "Sit" else WORLD_STAND_H
	var pw := float(tex_p.get_width())
	var ph := maxf(1.0, float(tex_p.get_height()))
	if _state == "Sit" and d4 == "up":
		var clip_ph := ph * 0.66
		_sprite.region_enabled = true
		_sprite.texture = tex_p
		_sprite.region_rect = Rect2(0.0, 0.0, pw, clip_ph)
		_sprite.pixel_size = wh / ph
		_sprite.offset = Vector2(-pw * 0.5, ph - clip_ph)
		_sprite.flip_h = false
		if _outfit_mat != null:
			_outfit_mat.set_shader_parameter("sprite_tex", tex_p)
			_outfit_mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, clip_ph / ph))
		return
	_sprite.region_enabled = false
	_sprite.texture = tex_p
	_sprite.pixel_size = wh / ph
	_sprite.offset = Vector2(-pw * 0.5, 0.0)
	_sprite.flip_h = false
	if _outfit_mat != null:
		_outfit_mat.set_shader_parameter("sprite_tex", tex_p)
		_outfit_mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, 1.0))

func get_current_state() -> String:
	return _state
