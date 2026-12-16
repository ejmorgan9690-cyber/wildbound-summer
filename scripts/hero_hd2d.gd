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
const WORLD_SIT_H := 2.02
const CELL_W := 384
const CELL_H := 420
const TILT_X_DEG := -18.0

const TEX_IDLE := "res://assets/sprites/hero_hd2d/wayfarer_m1_idle.png"
const TEX_SIT := "res://assets/sprites/hero_hd2d/wayfarer_m1_sit.png"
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
	"right": [1, false],
	"up_right": [1, false],
	"up": [2, false],
	"up_left": [1, true],
	"left": [1, true],
	"down_left": [1, true],
}

var _sprite: Sprite3D
var _shadow_disc: MeshInstance3D
var _tex_cache: Dictionary = {}

var _dir8: String = "down"
var _state: String = "Idle" # "Idle" | "Walk" | "Run" | "Sit"
var _walk_phase: float = 0.0
var _idle_time: float = 0.0
var _lean_z: float = 0.0

func _ready() -> void:
	_sprite = Sprite3D.new()
	_sprite.name = "HeroSpriteHD2D"
	_sprite.centered = false
	_sprite.rotation_degrees = Vector3(TILT_X_DEG, 0.0, 0.0)
	_sprite.position = Vector3(0.0, -0.04, 0.0)
	_sprite.shaded = true
	_sprite.double_sided = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.alpha_scissor_threshold = 0.45
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_sprite.modulate = Color(1.0, 0.96, 0.89, 1.0)
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.region_enabled = true
	add_child(_sprite)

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

	_apply_frame()

func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var t := GameState.load_tex(path)
	if t != null:
		_tex_cache[path] = t
	return t

func set_outline_width(_w: float) -> void:
	pass

func apply_customization(_preset_id: String, _top_name: String, _bottom_name: String) -> void:
	_apply_frame()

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

func set_locomotion(speed_ratio: float, is_running: bool, is_sitting: bool) -> void:
	var desired := "Idle"
	if is_sitting:
		desired = "Sit"
	elif speed_ratio > 0.08:
		desired = "Run" if is_running else "Walk"

	if desired != _state:
		_state = desired
		if _state == "Idle":
			_walk_phase = 0.0
		_apply_frame()

func advance_stride(actual_moved: float, move_x: float, delta: float) -> void:
	if _state == "Walk" or _state == "Run":
		# Smooth distance-synced frame rate: 1 full 6-frame stride cycle every ~2.25m walked!
		var info: Dictionary = WALK_SHEETS.get(_dir8, WALK_SHEETS["down"])
		var n_frames: int = int(info["frames"])
		var cycle_dist := 2.25 if n_frames == 6 else 1.85
		_walk_phase = fposmod(_walk_phase + (actual_moved / cycle_dist) * float(n_frames), float(n_frames))
		_apply_frame()

		# Subtle organic vertical step bounce (peaking softly mid-stride, planted on contact)
		var bounce := absf(sin((_walk_phase / float(n_frames)) * PI * 2.0)) * 0.045
		_sprite.position.y = lerpf(_sprite.position.y, -0.04 + bounce, clampf(delta * 20.0, 0.0, 1.0))
		# Subtle gentle lean into horizontal movement
		var target_lean := clampf(-move_x * 2.4, -2.5, 2.5)
		_lean_z = lerpf(_lean_z, target_lean, clampf(delta * 12.0, 0.0, 1.0))
		_sprite.rotation_degrees = Vector3(TILT_X_DEG, 0.0, _lean_z)
		_sprite.scale = _sprite.scale.lerp(Vector3.ONE, clampf(delta * 14.0, 0.0, 1.0))
		_shadow_disc.visible = true
	elif _state == "Sit":
		_sprite.position.y = -0.02
		_sprite.rotation_degrees = Vector3(TILT_X_DEG, 0.0, 0.0)
		_sprite.scale = Vector3.ONE
		_shadow_disc.visible = false
	else:
		# Subtle living breathing idle
		_idle_time += delta
		var breath := 1.0 + sin(_idle_time * 2.4) * 0.012
		_sprite.scale = Vector3(1.0, breath, 1.0)
		_sprite.position.y = lerpf(_sprite.position.y, -0.04, clampf(delta * 14.0, 0.0, 1.0))
		_lean_z = lerpf(_lean_z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		_sprite.rotation_degrees = Vector3(TILT_X_DEG, 0.0, _lean_z)
		_shadow_disc.visible = true

func _apply_frame() -> void:
	if _sprite == null:
		return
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

	_sprite.texture = tex
	_sprite.region_rect = Rect2(float(cell_idx * CELL_W), 0.0, float(CELL_W), float(CELL_H))
	_sprite.pixel_size = world_h / float(CELL_H)
	_sprite.offset = Vector2(-float(CELL_W) * 0.5, 0.0)
	_sprite.flip_h = flip_h

func get_current_state() -> String:
	return _state
