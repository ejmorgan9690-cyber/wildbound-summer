class_name HeroModel3D
extends Node3D

# High-Detail Storybook Anime 3D Hero Controller for Wildbound: Chronicles of Solara.
# Uses high-res VRoid anime 3D rigs (.glb) styled with warm storybook skin tones, crisp facial
# features (zero paper-white blow-out!), fantasy two-tone open jackets/vests over cream inner shirts,
# relaxed curled fingers, heroic JRPG proportions, and 60 FPS retargeted humanoid animations.
# Drop-in custom VRoid Studio override: place res://assets/models/hero_custom/<preset_id>.glb!

const ANIME_SHADER := preload("res://shaders/anime_toon_3d.gdshader")
const TOON_SOLID_SHADER := preload("res://shaders/hero_toon_3d.gdshader")
const OUTLINE_SHADER := preload("res://shaders/hero_outline_3d.gdshader")
const RetargeterScript := preload("res://scripts/vroid_anim_retargeter.gd")

const PRESET_SPECS := {
	"hero-male-1": {
		# Wayfarer M1: Open Teal Adventurer Jacket over Cream Shirt + Cargo Pants + Tall Brown Boots + Chestnut Hair!
		"glb": "res://assets/models/hero_anime/vroid_male_3.glb",
		"target_h": 1.84,
		"skin_tint": Color(0.92, 0.78, 0.67), # Warm peach (zero paper-white washout!)
		"hair_recolor": 0.90,
		"hair_color": Color(0.55, 0.31, 0.16), # Warm chestnut
		"classic_top": Color(0.18, 0.50, 0.47), # Teal Wayfarer open jacket
		"classic_bottom": Color(0.20, 0.25, 0.34), # Dark slate utility pants
		"top_recolor": 0.92,
		"bot_recolor": 0.88,
		"two_tone_top": true,
		"split_lum": 0.23,
		"shirt_color": Color(0.93, 0.88, 0.77), # Cream V-neck inner shirt
		"boot_color": Color(0.42, 0.25, 0.14), # Rich leather adventurer boots
		"strip_neon_body": false,
		"accessory": "wayfarer_straps",
	},
	"hero-male-2": {
		# Scout M2: Forest-Green Layered Vest over Cream Shirt + Golden Scarf + Dark Brown Hair + Brown Boots!
		"glb": "res://assets/models/hero_anime/vroid_male_2.glb",
		"target_h": 1.84,
		"skin_tint": Color(0.90, 0.74, 0.62), # Warm light tan
		"hair_recolor": 0.88,
		"hair_color": Color(0.28, 0.18, 0.11), # Dark brown parted hair
		"classic_top": Color(0.18, 0.44, 0.25), # Forest-green Scout vest
		"classic_bottom": Color(0.26, 0.23, 0.19), # Dark earth-brown pants
		"top_recolor": 0.90,
		"bot_recolor": 0.88,
		"two_tone_top": true,
		"split_lum": 0.45,
		"shirt_color": Color(0.94, 0.89, 0.79), # Cream collared inner shirt
		"boot_color": Color(0.39, 0.23, 0.13),
		"strip_neon_body": false,
		"accessory": "golden_scarf",
	},
	"hero-male-3": {
		# Scholar M3: Deep Navy Explorer Coat over Cream Shirt + Rich Warm Brown Skin + Dark Hair & Short Beard!
		"glb": "res://assets/models/hero_anime/vroid_male_3.glb",
		"target_h": 1.86,
		"skin_tint": Color(0.62, 0.43, 0.32), # Rich warm brown skin
		"hair_recolor": 0.85,
		"hair_color": Color(0.13, 0.10, 0.08), # Deep espresso hair
		"classic_top": Color(0.16, 0.26, 0.44), # Deep navy Scholar jacket
		"classic_bottom": Color(0.19, 0.22, 0.29), # Dark slate trousers
		"top_recolor": 0.92,
		"bot_recolor": 0.88,
		"two_tone_top": true,
		"split_lum": 0.23,
		"shirt_color": Color(0.94, 0.89, 0.79),
		"boot_color": Color(0.34, 0.20, 0.12),
		"strip_neon_body": false,
		"accessory": "scholar_beard",
	},
	"hero-female-1": {
		# Wayfarer F1: Cropped Open Teal Jacket over Cream Tunic + High Chestnut Ponytail + Dark Pants + Brown Boots!
		"glb": "res://assets/models/hero_anime/vroid_female_1.glb",
		"target_h": 1.76,
		"skin_tint": Color(0.93, 0.79, 0.68), # Warm fair peach
		"hair_recolor": 0.88,
		"hair_color": Color(0.55, 0.31, 0.17), # Warm chestnut hair
		"classic_top": Color(0.18, 0.50, 0.47), # Teal open adventurer jacket
		"classic_bottom": Color(0.21, 0.26, 0.36), # Dark slate bottoms
		"top_recolor": 0.88,
		"bot_recolor": 0.86,
		"two_tone_top": false,
		"split_lum": 0.50,
		"shirt_color": Color(0.93, 0.88, 0.78),
		"boot_color": Color(0.42, 0.25, 0.14),
		"strip_neon_body": true, # Turns dark black inner shirt into warm cream tunic matching portrait!
		"accessory": "high_ponytail",
	},
	"hero-female-2": {
		# Scout F2: Long Flowing Dark Brown Hair + Cobalt Vest over Cream Sleeves + Dark Bottoms + Brown Boots!
		"glb": "res://assets/models/hero_anime/vroid_female_2.glb",
		"target_h": 1.76,
		"skin_tint": Color(0.92, 0.78, 0.67),
		"hair_recolor": 0.88,
		"hair_color": Color(0.25, 0.15, 0.10), # Deep dark brown
		"classic_top": Color(0.18, 0.38, 0.68), # Cobalt Scout vest
		"classic_bottom": Color(0.22, 0.24, 0.32),
		"top_recolor": 0.90,
		"bot_recolor": 0.88,
		"two_tone_top": true,
		"split_lum": 0.48,
		"shirt_color": Color(0.94, 0.89, 0.79), # Crisp cream inner sleeves
		"boot_color": Color(0.39, 0.23, 0.13),
		"strip_neon_body": false,
		"accessory": "none",
	},
	"hero-female-3": {
		# Scholar F3: Rich Brown Skin + Crimson Vest over Cream Sleeves + Clean Cream Undershirt + Gold Hoops!
		"glb": "res://assets/models/hero_anime/vroid_female_3.glb",
		"target_h": 1.78,
		"skin_tint": Color(0.76, 0.56, 0.43), # Rich warm brown skin
		"hair_recolor": 0.86,
		"hair_color": Color(0.13, 0.09, 0.09), # Deep dark braided hair
		"classic_top": Color(0.66, 0.18, 0.22), # Crimson Scholar jacket
		"classic_bottom": Color(0.20, 0.22, 0.29),
		"top_recolor": 0.92,
		"bot_recolor": 0.88,
		"two_tone_top": true,
		"split_lum": 0.44,
		"shirt_color": Color(0.94, 0.89, 0.79), # Cream sleeves matching portrait!
		"boot_color": Color(0.38, 0.22, 0.13),
		"strip_neon_body": true, # Replaces modern neon cyberpunk logo with clean cream linen undershirt!
		"accessory": "gold_hoops",
	},
}

const TOP_SWATCH_COLORS := {
	"Classic": Color(-1, -1, -1),
	"Emerald": Color(0.16, 0.54, 0.31),
	"Cobalt": Color(0.18, 0.40, 0.72),
	"Crimson": Color(0.70, 0.18, 0.22),
	"Sunlit Gold": Color(0.84, 0.60, 0.17),
	"Amethyst": Color(0.49, 0.25, 0.66),
}

const BOTTOM_SWATCH_COLORS := {
	"Classic": Color(-1, -1, -1),
	"Indigo": Color(0.18, 0.28, 0.50),
	"Forest": Color(0.17, 0.38, 0.23),
	"Burgundy": Color(0.48, 0.16, 0.21),
	"Khaki": Color(0.68, 0.58, 0.40),
	"Charcoal": Color(0.21, 0.22, 0.26),
}

var _current_preset: String = ""
var _current_top: String = "Classic"
var _current_bottom: String = "Classic"

var _rig_root: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _anim_tree: AnimationTree
var _state_playback: AnimationNodeStateMachinePlayback
var _outline_width: float = 0.0026

var _top_mats: Array[ShaderMaterial] = []
var _bottom_mats: Array[ShaderMaterial] = []
var _outline_mats: Array[ShaderMaterial] = []
var _current_state: String = "Idle"
var _facing_yaw: float = 0.0

func set_outline_width(w: float) -> void:
	_outline_width = clampf(w * 0.48, 0.0018, 0.0034)
	for om in _outline_mats:
		if is_instance_valid(om):
			om.set_shader_parameter("outline_width", _outline_width)

func apply_customization(preset_id: String, top_name: String, bottom_name: String) -> void:
	var pid := preset_id if PRESET_SPECS.has(preset_id) else "hero-male-1"
	_current_top = top_name if TOP_SWATCH_COLORS.has(top_name) else "Classic"
	_current_bottom = bottom_name if BOTTOM_SWATCH_COLORS.has(bottom_name) else "Classic"

	if pid != _current_preset or _rig_root == null:
		_current_preset = pid
		_rebuild_rig(pid)
	else:
		_apply_outfit_colors(pid)

func _rebuild_rig(preset_id: String) -> void:
	if _anim_tree:
		_anim_tree.queue_free()
		_anim_tree = null
	if _rig_root:
		_rig_root.queue_free()
		_rig_root = null
	_skeleton = null
	_anim_player = null
	_state_playback = null
	_top_mats.clear()
	_bottom_mats.clear()
	_outline_mats.clear()

	var spec: Dictionary = PRESET_SPECS[preset_id]
	var custom_path := "res://assets/models/hero_custom/%s.glb" % preset_id
	var glb_path := custom_path if ResourceLoader.exists(custom_path) else str(spec["glb"])
	var ps := load(glb_path) as PackedScene
	if ps == null:
		push_error("[HeroModel3D] Failed to load VRoid anime GLB: %s" % glb_path)
		return

	_rig_root = ps.instantiate() as Node3D
	_rig_root.name = "VRoidHeroRig"
	# VRoid native forward is -Z; rotate 180 deg so HeroModel3D forward matches +Z!
	_rig_root.rotation.y = PI
	add_child(_rig_root)

	_skeleton = _rig_root.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skeleton == null:
		push_error("[HeroModel3D] Skeleton3D missing in %s" % glb_path)
		return

	# Heroic Storybook JRPG Proportions (slightly sturdier & clearer face/hair readability in Sunmeadow Village!)
	var head_idx := _skeleton.find_bone("J_Bip_C_Head")
	var raw_h := 1.62
	if head_idx >= 0:
		raw_h = _skeleton.get_bone_global_rest(head_idx).origin.y + 0.16
		# Gentle JRPG head scale boost (+10%) so anime eyes & hair read clearly from 3/4 gameplay camera!
		_skeleton.set_bone_pose_scale(head_idx, Vector3(1.10, 1.08, 1.10))
	var norm_scale := float(spec["target_h"]) / maxf(1.0, raw_h)
	_rig_root.scale = Vector3(norm_scale * 1.07, norm_scale * 0.96, norm_scale * 1.07)

	# Apply warm storybook MToon cel-shader + alpha-aware espresso ink outline
	_skin_vroid_materials(_rig_root, spec)
	_apply_outfit_colors(preset_id)

	# Attach styled adventurer backpack + signature portrait accessories
	_attach_adventurer_gear(spec)

	# Retarget & wire 60 FPS humanoid AnimationTree (Idle <-> Walk <-> Run <-> Sit)
	_setup_retargeted_animations()

func _make_outline_mat(tex: Texture2D, alpha_scissor: bool, scissor_val: float) -> ShaderMaterial:
	var om := ShaderMaterial.new()
	om.shader = OUTLINE_SHADER
	om.set_shader_parameter("outline_color", Color(0.18, 0.11, 0.08, 1.0))
	om.set_shader_parameter("outline_width", _outline_width)
	om.set_shader_parameter("use_alpha_scissor", alpha_scissor)
	om.set_shader_parameter("alpha_scissor", scissor_val)
	if tex != null:
		om.set_shader_parameter("albedo_tex", tex)
	_outline_mats.append(om)
	return om

func _skin_vroid_materials(node: Node, spec: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var m := mi.mesh
		if m != null:
			var skin_tint: Color = spec["skin_tint"]
			var hair_col: Color = spec["hair_color"]
			var hair_rec: float = float(spec["hair_recolor"])
			var top_rec: float = float(spec["top_recolor"])
			var bot_rec: float = float(spec["bot_recolor"])
			var two_tone: bool = bool(spec.get("two_tone_top", false))
			var split_lum: float = float(spec.get("split_lum", 0.36))
			var shirt_col: Color = spec.get("shirt_color", Color(0.93, 0.88, 0.78))
			var boot_col: Color = spec.get("boot_color", Color(0.40, 0.24, 0.14))
			var strip_neon: bool = bool(spec.get("strip_neon_body", false))

			for s in range(m.get_surface_count()):
				var orig := m.surface_get_material(s)
				var mname := orig.resource_name if orig else ""
				var tex: Texture2D = null
				var orig_tr := BaseMaterial3D.TRANSPARENCY_DISABLED
				if orig is BaseMaterial3D:
					tex = (orig as BaseMaterial3D).albedo_texture
					orig_tr = (orig as BaseMaterial3D).transparency

				var sm := ShaderMaterial.new()
				sm.shader = ANIME_SHADER
				if tex != null:
					sm.set_shader_parameter("albedo_tex", tex)

				var is_eye_feature := ("Eye" in mname or "Brow" in mname or "Mouth" in mname)
				var is_eye_glow := ("EyeIris" in mname or "EyeWhite" in mname or "EyeHighlight" in mname)
				var is_face_skin := ("Face_00_SKIN" in mname)
				var is_body_skin := ("Body_00_SKIN" in mname)
				var is_skin := ("SKIN" in mname)
				var is_hair := ("HAIR" in mname)
				var is_top := ("Tops" in mname or "Outer" in mname or "Jacket" in mname)
				var is_bottom := ("Bottoms" in mname or "Pants" in mname)
				var is_shoes := ("Shoes" in mname)
				var is_neck_acc := ("AccessoryNeck" in mname)

				var use_scissor := (orig_tr != BaseMaterial3D.TRANSPARENCY_DISABLED) or is_eye_feature or is_hair or is_top or is_bottom or is_shoes
				var scissor_val := 0.30 if is_eye_feature else 0.50
				sm.set_shader_parameter("use_alpha_scissor", use_scissor)
				sm.set_shader_parameter("alpha_scissor", scissor_val)
				sm.set_shader_parameter("is_unlit_eye", is_eye_glow)
				sm.set_shader_parameter("is_face_skin", is_face_skin)

				if is_skin:
					sm.set_shader_parameter("tint_color", skin_tint)
					if is_body_skin and strip_neon:
						sm.set_shader_parameter("strip_neon_logo", true)
					if not is_face_skin:
						sm.next_pass = _make_outline_mat(tex, use_scissor, scissor_val)
				elif is_hair:
					sm.set_shader_parameter("recolor_strength", hair_rec)
					sm.set_shader_parameter("recolor_target", hair_col)
					sm.set_shader_parameter("recolor_lum_gain", 1.24)
					sm.set_shader_parameter("recolor_lum_bias", 0.64)
					sm.next_pass = _make_outline_mat(tex, use_scissor, scissor_val)
				elif is_top:
					sm.set_shader_parameter("recolor_strength", top_rec)
					sm.set_shader_parameter("recolor_target", spec["classic_top"])
					sm.set_shader_parameter("recolor_lum_gain", 1.24)
					sm.set_shader_parameter("recolor_lum_bias", 0.58)
					if two_tone:
						sm.set_shader_parameter("use_two_tone_split", true)
						sm.set_shader_parameter("split_lum_thresh", split_lum)
						sm.set_shader_parameter("secondary_color", shirt_col)
					sm.next_pass = _make_outline_mat(tex, use_scissor, scissor_val)
					_top_mats.append(sm)
				elif is_bottom:
					sm.set_shader_parameter("recolor_strength", bot_rec)
					sm.set_shader_parameter("recolor_target", spec["classic_bottom"])
					sm.set_shader_parameter("recolor_lum_gain", 1.22)
					sm.set_shader_parameter("recolor_lum_bias", 0.66)
					sm.next_pass = _make_outline_mat(tex, use_scissor, scissor_val)
					_bottom_mats.append(sm)
				elif is_neck_acc:
					sm.set_shader_parameter("recolor_strength", 0.80)
					sm.set_shader_parameter("recolor_target", Color(0.90, 0.68, 0.22))
					sm.next_pass = _make_outline_mat(tex, use_scissor, scissor_val)
				elif is_shoes:
					# Warm brown leather adventurer boots matching all 6 portraits!
					sm.set_shader_parameter("recolor_strength", 0.85)
					sm.set_shader_parameter("recolor_target", boot_col)
					sm.set_shader_parameter("recolor_lum_gain", 1.22)
					sm.set_shader_parameter("recolor_lum_bias", 0.58)
					sm.next_pass = _make_outline_mat(tex, use_scissor, scissor_val)
				elif "FaceBrow" in mname or "FaceEyeline" in mname or "FaceEyelash" in mname:
					sm.set_shader_parameter("tint_color", Color(0.65, 0.50, 0.42))
				elif "FaceMouth" in mname:
					sm.set_shader_parameter("tint_color", Color(0.88, 0.62, 0.58))
				elif "EyeIris" in mname:
					# Warm expressive amber-brown / dark anime irises matching portraits
					sm.set_shader_parameter("recolor_strength", 0.62)
					sm.set_shader_parameter("recolor_target", hair_col.lightened(0.18))

				mi.set_surface_override_material(s, sm)

	for c in node.get_children():
		_skin_vroid_materials(c, spec)

func _apply_outfit_colors(preset_id: String) -> void:
	var spec: Dictionary = PRESET_SPECS[preset_id]
	var top_col: Color = TOP_SWATCH_COLORS.get(_current_top, Color(-1, -1, -1))
	if top_col.r < 0.0:
		top_col = spec["classic_top"]
	var bot_col: Color = BOTTOM_SWATCH_COLORS.get(_current_bottom, Color(-1, -1, -1))
	if bot_col.r < 0.0:
		bot_col = spec["classic_bottom"]

	for tm in _top_mats:
		if is_instance_valid(tm):
			tm.set_shader_parameter("recolor_target", top_col)
	for bm in _bottom_mats:
		if is_instance_valid(bm):
			bm.set_shader_parameter("recolor_target", bot_col)

func _make_solid_toon(col: Color, roughness: float = 0.70, metallic: float = 0.0) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = TOON_SOLID_SHADER
	sm.set_shader_parameter("albedo_color", col)
	sm.set_shader_parameter("roughness_val", roughness)
	sm.set_shader_parameter("metallic_val", metallic)
	sm.next_pass = _make_outline_mat(null, false, 0.5)
	return sm

func _attach_adventurer_gear(spec: Dictionary) -> void:
	# 1. Styled Adventurer Leather Backpack + Shoulder Straps attached cleanly to UpperChest
	var pack_ba := BoneAttachment3D.new()
	pack_ba.name = "AdventurerBackpack"
	pack_ba.bone_name = "J_Bip_C_UpperChest" if _skeleton.find_bone("J_Bip_C_UpperChest") >= 0 else "J_Bip_C_Chest"
	_skeleton.add_child(pack_ba)

	var leather_mat := _make_solid_toon(Color(0.49, 0.29, 0.15), 0.68, 0.0)
	var flap_mat := _make_solid_toon(Color(0.58, 0.36, 0.20), 0.65, 0.0)
	var roll_mat := _make_solid_toon(Color(0.30, 0.44, 0.30), 0.78, 0.0)
	var gold_mat := _make_solid_toon(Color(0.90, 0.72, 0.26), 0.28, 0.55)

	var main_pack := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.24, 0.30, 0.13)
	main_pack.mesh = pm
	main_pack.material_override = leather_mat
	main_pack.position = Vector3(0.0, -0.02, 0.15)
	pack_ba.add_child(main_pack)

	var flap := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.255, 0.09, 0.145)
	flap.mesh = fm
	flap.material_override = flap_mat
	flap.position = Vector3(0.0, 0.095, 0.15)
	pack_ba.add_child(flap)

	var bedroll := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.046
	bm.bottom_radius = 0.046
	bm.height = 0.27
	bm.radial_segments = 14
	bedroll.mesh = bm
	bedroll.material_override = roll_mat
	bedroll.position = Vector3(0.0, 0.162, 0.15)
	bedroll.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	pack_ba.add_child(bedroll)

	for sx in [-0.065, 0.065]:
		var buckle := MeshInstance3D.new()
		var bkm := BoxMesh.new()
		bkm.size = Vector3(0.032, 0.042, 0.022)
		buckle.mesh = bkm
		buckle.material_override = gold_mat
		buckle.position = Vector3(sx, 0.055, 0.22)
		pack_ba.add_child(buckle)

	# 2. Preset-specific signature accessories matching the 6 portraits!
	var acc := str(spec.get("accessory", "none"))
	if acc == "golden_scarf" and _skeleton.find_bone("J_Bip_C_Neck") >= 0:
		var scarf_ba := BoneAttachment3D.new()
		scarf_ba.name = "GoldenScarf"
		scarf_ba.bone_name = "J_Bip_C_Neck"
		_skeleton.add_child(scarf_ba)
		var scarf_mat := _make_solid_toon(Color(0.92, 0.69, 0.22), 0.72, 0.0)

		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.058
		tm.outer_radius = 0.105
		tm.rings = 16
		tm.ring_segments = 10
		ring.mesh = tm
		ring.material_override = scarf_mat
		ring.position = Vector3(0.0, -0.015, 0.0)
		ring.scale = Vector3(1.05, 0.72, 1.08)
		scarf_ba.add_child(ring)

		var tail := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.028
		cm.height = 0.20
		tail.mesh = cm
		tail.material_override = scarf_mat
		tail.position = Vector3(-0.045, -0.085, -0.075)
		tail.rotation_degrees = Vector3(-20.0, 0.0, 14.0)
		scarf_ba.add_child(tail)

	elif acc == "high_ponytail" and _skeleton.find_bone("J_Bip_C_Head") >= 0:
		# Sculpted high chestnut ponytail matching Wayfarer F1's portrait!
		var pt_ba := BoneAttachment3D.new()
		pt_ba.name = "HighPonytail"
		pt_ba.bone_name = "J_Bip_C_Head"
		_skeleton.add_child(pt_ba)
		var hair_mat := _make_solid_toon(spec["hair_color"], 0.56, 0.0)
		var band_mat := _make_solid_toon(Color(0.82, 0.62, 0.24), 0.45, 0.25)

		var band := MeshInstance3D.new()
		var btm := TorusMesh.new()
		btm.inner_radius = 0.024
		btm.outer_radius = 0.045
		band.mesh = btm
		band.material_override = band_mat
		band.position = Vector3(0.0, 0.175, 0.095)
		band.rotation_degrees = Vector3(-50.0, 0.0, 0.0)
		pt_ba.add_child(band)

		var tail := MeshInstance3D.new()
		var ptm := CapsuleMesh.new()
		ptm.radius = 0.052
		ptm.height = 0.28
		tail.mesh = ptm
		tail.material_override = hair_mat
		tail.position = Vector3(0.0, 0.10, 0.155)
		tail.rotation_degrees = Vector3(-26.0, 0.0, 0.0)
		pt_ba.add_child(tail)

	elif acc == "scholar_beard" and _skeleton.find_bone("J_Bip_C_Head") >= 0:
		# Neat short beard along jawline matching Scholar M3's portrait!
		var bd_ba := BoneAttachment3D.new()
		bd_ba.name = "ScholarBeard"
		bd_ba.bone_name = "J_Bip_C_Head"
		_skeleton.add_child(bd_ba)
		var beard_mat := _make_solid_toon(spec["hair_color"], 0.80, 0.0)
		var chin := MeshInstance3D.new()
		var csm := SphereMesh.new()
		csm.radius = 0.054
		csm.height = 0.070
		chin.mesh = csm
		chin.material_override = beard_mat
		chin.position = Vector3(0.0, 0.015, -0.052)
		chin.scale = Vector3(1.15, 0.78, 0.92)
		bd_ba.add_child(chin)

	elif acc == "gold_hoops" and _skeleton.find_bone("J_Bip_C_Head") >= 0:
		var ear_ba := BoneAttachment3D.new()
		ear_ba.name = "GoldHoops"
		ear_ba.bone_name = "J_Bip_C_Head"
		_skeleton.add_child(ear_ba)
		for sx in [-0.088, 0.088]:
			var hoop := MeshInstance3D.new()
			var hm := TorusMesh.new()
			hm.inner_radius = 0.013
			hm.outer_radius = 0.020
			hm.rings = 12
			hm.ring_segments = 8
			hoop.mesh = hm
			hoop.material_override = gold_mat
			hoop.position = Vector3(sx, 0.058, 0.005)
			hoop.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			ear_ba.add_child(hoop)

func _setup_retargeted_animations() -> void:
	_anim_player = AnimationPlayer.new()
	_anim_player.name = "HeroAnimPlayer"
	_rig_root.add_child(_anim_player)

	var skel_prefix := String(_rig_root.get_path_to(_skeleton))
	var lib: AnimationLibrary = RetargeterScript.build_library_for_skeleton(_skeleton, skel_prefix)
	_anim_player.add_animation_library("", lib)

	_anim_tree = AnimationTree.new()
	_anim_tree.name = "HeroAnimTree"
	_rig_root.add_child(_anim_tree)

	var sm := AnimationNodeStateMachine.new()
	var n_idle := AnimationNodeAnimation.new()
	n_idle.animation = &"Idle"
	var n_walk := AnimationNodeAnimation.new()
	n_walk.animation = &"Walk"
	var n_run := AnimationNodeAnimation.new()
	n_run.animation = &"Run"
	var n_sit := AnimationNodeAnimation.new()
	n_sit.animation = &"Sit"

	sm.add_node(&"Idle", n_idle, Vector2(180, 120))
	sm.add_node(&"Walk", n_walk, Vector2(400, 60))
	sm.add_node(&"Run", n_run, Vector2(620, 120))
	sm.add_node(&"Sit", n_sit, Vector2(400, 240))

	var t_start := AnimationNodeStateMachineTransition.new()
	t_start.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	sm.add_transition(&"Start", &"Idle", t_start)

	var pairs := [
		[&"Idle", &"Walk", 0.14], [&"Walk", &"Idle", 0.16],
		[&"Walk", &"Run", 0.14], [&"Run", &"Walk", 0.15],
		[&"Idle", &"Run", 0.15], [&"Run", &"Idle", 0.18],
		[&"Idle", &"Sit", 0.22], [&"Sit", &"Idle", 0.20],
		[&"Walk", &"Sit", 0.22], [&"Sit", &"Walk", 0.16],
		[&"Run", &"Sit", 0.22], [&"Sit", &"Run", 0.16],
	]
	for pair in pairs:
		var tr := AnimationNodeStateMachineTransition.new()
		tr.xfade_time = float(pair[2])
		sm.add_transition(pair[0], pair[1], tr)

	_anim_tree.tree_root = sm
	_anim_tree.anim_player = _anim_tree.get_path_to(_anim_player)
	_anim_tree.active = true
	_state_playback = _anim_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if _state_playback:
		_state_playback.start(&"Idle")
	_current_state = "Idle"

func set_locomotion(speed_ratio: float, is_running: bool, is_sitting: bool) -> void:
	var desired := "Idle"
	if is_sitting:
		desired = "Sit"
	elif speed_ratio > 0.08:
		desired = "Run" if is_running else "Walk"

	if desired != _current_state:
		_current_state = desired
		if _state_playback:
			_state_playback.travel(StringName(desired))

func set_facing_yaw(yaw_rad: float, delta: float, immediate: bool = false) -> void:
	if immediate:
		_facing_yaw = yaw_rad
	else:
		_facing_yaw = lerp_angle(_facing_yaw, yaw_rad, clampf(delta * 13.0, 0.0, 1.0))
	rotation.y = _facing_yaw

func get_current_state() -> String:
	return _current_state
