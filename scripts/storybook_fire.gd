extends Node3D
class_name StorybookFire

# Reusable Hand-Painted Animated Fire System for ALL fires across Wildbound:
# - Stone Fireplaces ("fireplace")
# - Kitchen Hearth Stoves ("stove")
# - Brick Bakery Ovens ("oven")
# - Outdoor Campfires / Bonfires ("campfire")
# - Torches ("torch")
# - Street Lamps & Bedside Lanterns ("lantern")
# - Arcane / Magic Flames ("magic")
#
# Combines:
# 1. Dual layered domain-warped FBM animated multi-tongue storybook flame quads
# 2. Real GPUParticles3D rising flame wisps (fire.gdshader)
# 3. Drifting golden ember sparks
# 4. Warm additive hearth glow halo + organic flickering OmniLight3D

const HearthFlameShader := preload("res://shaders/storybook_fire_3d.gdshader")
const ParticleFireShader := preload("res://addons/vfx/fire/fire.gdshader")

static var _glow_tex_cache: ImageTexture = null

var _glow_mesh: MeshInstance3D = null
var _glow_mat: StandardMaterial3D = null
var _light: OmniLight3D = null
var _base_light_energy: float = 1.6
var _phase: float = 0.0
var _billboard_camera: Camera3D = null
var _flame_pivot: Node3D = null
var _pending_light_pos: Vector3 = Vector3.INF

static func _get_soft_glow_tex() -> ImageTexture:
	if _glow_tex_cache != null:
		return _glow_tex_cache
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - smoothstep(0.0, 1.0, r), 0.0, 1.0)
			a = pow(a, 2.2)
			img.set_pixel(x, y, Color(1.0, 0.72, 0.28, a))
	_glow_tex_cache = ImageTexture.create_from_image(img)
	return _glow_tex_cache

static func create(preset: String = "fireplace", size_scale: float = 1.0, light_energy: float = 1.6, align_camera: Camera3D = null, light_world_pos: Vector3 = Vector3.INF) -> StorybookFire:
	var fire := StorybookFire.new()
	fire.name = "StorybookFire_%s" % preset
	fire._phase = randf_range(0.0, 30.0)
	fire._base_light_energy = light_energy
	fire._billboard_camera = align_camera
	fire._build(preset, size_scale, light_energy, align_camera, light_world_pos)
	return fire

func _build(preset: String, s: float, light_energy: float, align_camera: Camera3D, light_world_pos: Vector3) -> void:
	var cfg := _preset_config(preset)
	var fw: float = float(cfg["w"]) * s
	var fh: float = float(cfg["h"]) * s
	var is_magic := (preset == "magic")

	_flame_pivot = Node3D.new()
	_flame_pivot.name = "FlamePivot"
	add_child(_flame_pivot)
	_pending_light_pos = light_world_pos

	# 1. Soft Warm Ambient Hearth Halo (sits gently BEHIND the crisp dancing flames!)
	_glow_mesh = MeshInstance3D.new()
	_glow_mesh.name = "WarmHalo"
	var gq := QuadMesh.new()
	gq.size = Vector2(fw * 1.85, fh * 1.55)
	_glow_mesh.mesh = gq
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.albedo_texture = _get_soft_glow_tex()
	_glow_mat.albedo_color = Color(0.42, 0.72, 1.0, 0.34) if is_magic else Color(1.0, 0.62, 0.20, 0.36)
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_glow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_glow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow_mesh.material_override = _glow_mat
	_glow_mesh.position = Vector3(0.0, fh * 0.08, -0.08)
	_glow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame_pivot.add_child(_glow_mesh)

	# 2. Primary Multi-Tongue Animated Storybook Fire Quad
	var f1 := MeshInstance3D.new()
	f1.name = "PrimaryFlames"
	var q1 := QuadMesh.new()
	q1.size = Vector2(fw, fh)
	f1.mesh = q1
	var mat1 := ShaderMaterial.new()
	mat1.shader = HearthFlameShader
	mat1.set_shader_parameter("speed", float(cfg["speed"]))
	mat1.set_shader_parameter("noise_scale", float(cfg["nscale"]))
	mat1.set_shader_parameter("sway", float(cfg["sway"]))
	mat1.set_shader_parameter("seed_offset", _phase)
	mat1.set_shader_parameter("energy", float(cfg["energy"]))
	mat1.set_shader_parameter("opacity", float(cfg["opacity"]))
	mat1.set_shader_parameter("arch_clip", float(cfg["arch_clip"]))
	if is_magic:
		mat1.set_shader_parameter("color_core", Color(0.92, 0.99, 1.0))
		mat1.set_shader_parameter("color_inner", Color(0.42, 0.84, 1.0))
		mat1.set_shader_parameter("color_mid", Color(0.18, 0.45, 0.96))
		mat1.set_shader_parameter("color_outer", Color(0.08, 0.14, 0.56))
	f1.material_override = mat1
	f1.position = Vector3(0.0, fh * 0.08, 0.0)
	f1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flame_pivot.add_child(f1)

	# 3. Secondary Layered Flame Tongue Quad (adds rich motion depth & licking fire volume!)
	if preset != "lantern":
		var f2 := MeshInstance3D.new()
		f2.name = "SecondaryFlames"
		var q2 := QuadMesh.new()
		q2.size = Vector2(fw * 0.84, fh * 0.94)
		f2.mesh = q2
		var mat2 := ShaderMaterial.new()
		mat2.shader = HearthFlameShader
		mat2.set_shader_parameter("speed", float(cfg["speed"]) * 1.18)
		mat2.set_shader_parameter("noise_scale", float(cfg["nscale"]) * 1.12)
		mat2.set_shader_parameter("sway", float(cfg["sway"]) * 1.25)
		mat2.set_shader_parameter("seed_offset", _phase + 13.7)
		mat2.set_shader_parameter("energy", float(cfg["energy"]) * 1.14)
		mat2.set_shader_parameter("opacity", 0.72)
		mat2.set_shader_parameter("arch_clip", float(cfg["arch_clip"]))
		if is_magic:
			mat2.set_shader_parameter("color_core", Color(0.94, 0.99, 1.0))
			mat2.set_shader_parameter("color_inner", Color(0.48, 0.88, 1.0))
			mat2.set_shader_parameter("color_mid", Color(0.22, 0.52, 1.0))
			mat2.set_shader_parameter("color_outer", Color(0.10, 0.18, 0.62))
		f2.material_override = mat2
		f2.position = Vector3(0.0, fh * 0.12, 0.04)
		f2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame_pivot.add_child(f2)

	# 4. Real GPUParticles3D Rising Flame Wisps (vfx-fire recipe!)
	var pcount: int = int(cfg["particles"])
	if pcount > 0:
		var gpu := GPUParticles3D.new()
		gpu.name = "RisingFlameWisps"
		gpu.amount = pcount
		gpu.lifetime = float(cfg["p_life"])
		gpu.one_shot = false
		gpu.explosiveness = 0.0
		gpu.local_coords = true
		gpu.preprocess = 0.8
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(fw * 0.24, fh * 0.05, fw * 0.06)
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 16.0
		pm.initial_velocity_min = fh * 0.55
		pm.initial_velocity_max = fh * 0.98
		pm.gravity = Vector3(0.0, fh * 0.22, 0.0)
		pm.scale_min = fw * 0.16
		pm.scale_max = fw * 0.30
		pm.angle_min = -18.0
		pm.angle_max = 18.0
		gpu.process_material = pm

		var pq := QuadMesh.new()
		pq.size = Vector2(1.0, 1.0)
		var pmat := ShaderMaterial.new()
		pmat.shader = ParticleFireShader
		pmat.set_shader_parameter("emission_energy", 2.2)
		pmat.set_shader_parameter("noise_speed", 2.2)
		if is_magic:
			pmat.set_shader_parameter("color_hot", Color(0.88, 0.98, 1.0, 1.0))
			pmat.set_shader_parameter("color_mid", Color(0.24, 0.62, 1.0, 1.0))
			pmat.set_shader_parameter("color_cool", Color(0.08, 0.16, 0.65, 1.0))
		pq.material = pmat
		gpu.draw_pass_1 = pq
		gpu.position = Vector3(0.0, -fh * 0.24, 0.08)
		gpu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame_pivot.add_child(gpu)

	# 5. Drifting Tiny Glowing Embers spiraling upward out of the burning logs!
	var ember_count: int = int(cfg["embers"])
	if ember_count > 0:
		var embers := CPUParticles3D.new()
		embers.name = "GlowingEmbers"
		embers.amount = ember_count
		embers.lifetime = 0.95
		embers.local_coords = true
		embers.preprocess = 0.5
		var em_mesh := SphereMesh.new()
		em_mesh.radius = clampf(0.018 * s, 0.012, 0.032)
		em_mesh.height = em_mesh.radius * 2.0
		em_mesh.radial_segments = 5
		em_mesh.rings = 3
		var em_mat := StandardMaterial3D.new()
		em_mat.albedo_color = Color(0.68, 0.92, 1.0, 0.92) if is_magic else Color(1.0, 0.86, 0.36, 0.94)
		em_mat.emission_enabled = true
		em_mat.emission = Color(0.35, 0.78, 1.0) if is_magic else Color(1.0, 0.56, 0.10)
		em_mat.emission_energy_multiplier = 2.6
		em_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		em_mesh.material = em_mat
		embers.mesh = em_mesh
		embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		embers.emission_box_extents = Vector3(fw * 0.26, fh * 0.06, 0.04)
		embers.direction = Vector3(0.0, 1.0, 0.0)
		embers.spread = 22.0
		embers.initial_velocity_min = fh * 0.42
		embers.initial_velocity_max = fh * 0.78
		embers.gravity = Vector3(0.0, 0.14, 0.0)
		embers.position = Vector3(0.0, -fh * 0.18, 0.10)
		embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flame_pivot.add_child(embers)

	# 6. Warm Living Flickering OmniLight3D (illuminates hero, NPCs, and nearby props!)
	if light_energy > 0.01:
		_light = OmniLight3D.new()
		_light.name = "HearthLight"
		_light.light_color = Color(0.45, 0.76, 1.0) if is_magic else Color(1.0, 0.64, 0.26)
		_light.light_energy = light_energy
		_light.omni_range = float(cfg["range"]) * clampf(s, 0.75, 1.6)
		_light.shadow_enabled = false
		if light_world_pos != Vector3.INF:
			_light.top_level = true
			add_child(_light)
		else:
			_light.position = Vector3(0.0, fh * 0.25, 0.65)
			add_child(_light)

func _ready() -> void:
	if _flame_pivot != null and _billboard_camera != null and is_instance_valid(_billboard_camera) and _billboard_camera.is_inside_tree():
		_flame_pivot.global_basis = _billboard_camera.global_basis
	if _light != null and _pending_light_pos != Vector3.INF:
		_light.global_position = _pending_light_pos

func _preset_config(preset: String) -> Dictionary:
	match preset:
		"oven":
			return {"w": 1.05, "h": 0.95, "speed": 2.6, "nscale": 3.4, "sway": 0.14, "energy": 1.38, "opacity": 0.96, "arch_clip": 0.92, "particles": 26, "p_life": 0.65, "embers": 9, "range": 9.0}
		"stove":
			return {"w": 0.66, "h": 0.56, "speed": 2.4, "nscale": 3.6, "sway": 0.11, "energy": 1.32, "opacity": 0.95, "arch_clip": 0.92, "particles": 18, "p_life": 0.52, "embers": 5, "range": 6.0}
		"lantern":
			return {"w": 0.22, "h": 0.28, "speed": 1.65, "nscale": 2.4, "sway": 0.07, "energy": 1.35, "opacity": 0.90, "arch_clip": 0.40, "particles": 0, "p_life": 0.40, "embers": 0, "range": 3.6}
		"torch":
			return {"w": 0.42, "h": 0.72, "speed": 2.8, "nscale": 3.5, "sway": 0.18, "energy": 1.45, "opacity": 0.96, "arch_clip": 0.15, "particles": 24, "p_life": 0.75, "embers": 6, "range": 7.5}
		"campfire":
			return {"w": 1.25, "h": 1.45, "speed": 2.7, "nscale": 3.0, "sway": 0.20, "energy": 1.42, "opacity": 0.98, "arch_clip": 0.0, "particles": 40, "p_life": 0.95, "embers": 12, "range": 11.0}
		_:
			# "fireplace" & "magic"
			return {"w": 0.96, "h": 0.92, "speed": 2.45, "nscale": 3.2, "sway": 0.14, "energy": 1.36, "opacity": 0.96, "arch_clip": 0.90, "particles": 28, "p_life": 0.68, "embers": 9, "range": 9.0}

func set_light_multiplier(mult: float) -> void:
	if _light != null:
		_light.visible = (mult > 0.02)
	visible = (mult > 0.02)

func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var flick := sin(t * 7.6 + _phase) * 0.16 + cos(t * 13.8 + _phase * 1.9) * 0.09 + sin(t * 21.0 + _phase * 0.7) * 0.04
	if _light != null and _light.visible:
		_light.light_energy = maxf(0.1, _base_light_energy + flick * (_base_light_energy * 0.42))
	if _glow_mesh != null and _glow_mat != null:
		var sc := 1.0 + flick * 0.24
		_glow_mesh.scale = Vector3(sc, sc * (1.0 + sin(t * 11.2 + _phase) * 0.08), 1.0)
		_glow_mat.albedo_color.a = clampf(0.32 + flick * 0.28, 0.18, 0.52)
