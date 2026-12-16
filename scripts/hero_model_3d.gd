class_name HeroModel3D
extends Node3D

# Reusable rigged 3D cel-shaded hero controller for Wildbound: Chronicles of Solara.
# Uses 100% CC0 Quaternius modular humanoid GLBs sharing an identical 62-bone Skeleton3D,
# styled with our hand-painted 2-band storybook cel-shader + warm espresso ink outline.

const TOON_SHADER := preload("res://shaders/hero_toon_3d.gdshader")
const OUTLINE_SHADER := preload("res://shaders/hero_outline_3d.gdshader")

# Preset blueprints faithfully matched to the 6 original hero portraits
const PRESET_SPECS := {
	"hero-male-1": {
		"gender": "male",
		"base_glb": "res://assets/models/hero/male_adventurer.glb",
		"head_glb": "res://assets/models/hero/male_suit.glb",
		"head_node": "Suit_Head",
		"body_glb": "", # keep Adventurer_Body + Backpack
		"body_node": "",
		"legs_glb": "", # keep Adventurer_Legs
		"legs_node": "",
		"feet_glb": "", # keep Adventurer_Feet
		"feet_node": "",
		"skin": Color(0.89, 0.68, 0.54),
		"hair": Color(0.46, 0.26, 0.14), # Spiky chestnut
		"classic_top": Color(0.18, 0.49, 0.46), # Teal Wayfarer jacket
		"classic_bottom": Color(0.20, 0.25, 0.34), # Dark slate pants
		"shirt": Color(0.94, 0.89, 0.80), # Cream inner shirt
		"boots": Color(0.39, 0.23, 0.13),
		"accessory": "none",
	},
	"hero-male-2": {
		"gender": "male",
		"base_glb": "res://assets/models/hero/male_adventurer.glb",
		"head_glb": "res://assets/models/hero/male_casual.glb",
		"head_node": "Casual2_Head",
		"body_glb": "",
		"body_node": "",
		"legs_glb": "",
		"legs_node": "",
		"feet_glb": "",
		"feet_node": "",
		"skin": Color(0.86, 0.65, 0.50),
		"hair": Color(0.24, 0.15, 0.09), # Parted dark brown
		"classic_top": Color(0.18, 0.42, 0.24), # Forest-green Scout vest
		"classic_bottom": Color(0.24, 0.22, 0.19), # Warm dark slate/brown
		"shirt": Color(0.93, 0.88, 0.78),
		"boots": Color(0.36, 0.22, 0.12),
		"accessory": "golden_scarf",
	},
	"hero-male-3": {
		"gender": "male",
		"base_glb": "res://assets/models/hero/male_adventurer.glb",
		"head_glb": "", # Adventurer_Head has short hair + neat beard!
		"head_node": "",
		"body_glb": "res://assets/models/hero/male_suit.glb",
		"body_node": "Suit_Body", # Tailored Scholar coat!
		"legs_glb": "",
		"legs_node": "",
		"feet_glb": "",
		"feet_node": "",
		"skin": Color(0.58, 0.37, 0.25), # Rich warm brown
		"hair": Color(0.13, 0.10, 0.08), # Dark curly fade + neat beard
		"classic_top": Color(0.15, 0.24, 0.40), # Navy Scholar coat
		"classic_bottom": Color(0.19, 0.22, 0.29),
		"shirt": Color(0.94, 0.90, 0.82),
		"boots": Color(0.30, 0.18, 0.11),
		"accessory": "none",
	},
	"hero-female-1": {
		"gender": "female",
		"base_glb": "res://assets/models/hero/female_adventurer.glb",
		"head_glb": "res://assets/models/hero/female_formal.glb",
		"head_node": "Formad_Head", # High tied-up hair matching ponytail portrait!
		"body_glb": "", # Female Adventurer_Body has cropped jacket + cream sleeves + backpack!
		"body_node": "",
		"legs_glb": "res://assets/models/hero/female_casual.glb",
		"legs_node": "Casual_Legs", # Full-length pants!
		"feet_glb": "", # Tall adventurer leather boots!
		"feet_node": "",
		"skin": Color(0.89, 0.69, 0.55),
		"hair": Color(0.47, 0.27, 0.15), # Chestnut ponytail
		"classic_top": Color(0.18, 0.50, 0.47), # Cropped teal jacket
		"classic_bottom": Color(0.20, 0.25, 0.35), # Dark slate pants
		"shirt": Color(0.94, 0.89, 0.80),
		"boots": Color(0.39, 0.23, 0.13),
		"accessory": "ponytail_tail",
	},
	"hero-female-2": {
		"gender": "female",
		"base_glb": "res://assets/models/hero/female_adventurer.glb",
		"head_glb": "res://assets/models/hero/female_soldier.glb",
		"head_node": "Soldier_Head", # Shoulder-length dark wavy hair!
		"body_glb": "",
		"body_node": "",
		"legs_glb": "res://assets/models/hero/female_soldier.glb",
		"legs_node": "Soldier_Legs", # Sleek scout trousers!
		"feet_glb": "",
		"feet_node": "",
		"skin": Color(0.88, 0.68, 0.54),
		"hair": Color(0.23, 0.14, 0.09), # Deep dark brown
		"classic_top": Color(0.18, 0.37, 0.66), # Cobalt gold-trimmed Scout jacket
		"classic_bottom": Color(0.22, 0.24, 0.30),
		"shirt": Color(0.94, 0.89, 0.81),
		"boots": Color(0.36, 0.21, 0.12),
		"accessory": "none",
	},
	"hero-female-3": {
		"gender": "female",
		"base_glb": "res://assets/models/hero/female_adventurer.glb",
		"head_glb": "res://assets/models/hero/female_formal.glb",
		"head_node": "Formad_Head", # Braided updo silhouette!
		"body_glb": "",
		"body_node": "",
		"legs_glb": "res://assets/models/hero/female_suit.glb",
		"legs_node": "Suit_Legs", # Tailored scholar trousers!
		"feet_glb": "",
		"feet_node": "",
		"skin": Color(0.56, 0.35, 0.23), # Rich warm brown
		"hair": Color(0.13, 0.09, 0.08), # Deep espresso braided updo
		"classic_top": Color(0.64, 0.17, 0.21), # Crimson gold-trimmed Scholar vest
		"classic_bottom": Color(0.19, 0.21, 0.28),
		"shirt": Color(0.95, 0.90, 0.82),
		"boots": Color(0.33, 0.19, 0.11),
		"accessory": "gold_hoops",
	},
}

# Exact Top & Bottom dye colors (matched to GameState.OUTFIT_TOP_DYES / OUTFIT_BOTTOM_DYES)
const TOP_SWATCH_COLORS := {
	"Classic": Color(-1, -1, -1), # sentinel -> preset's signature classic_top
	"Emerald": Color(0.16, 0.56, 0.31),
	"Cobalt": Color(0.17, 0.39, 0.72),
	"Crimson": Color(0.70, 0.18, 0.22),
	"Sunlit Gold": Color(0.84, 0.61, 0.16),
	"Amethyst": Color(0.48, 0.24, 0.65),
}

const BOTTOM_SWATCH_COLORS := {
	"Classic": Color(-1, -1, -1), # sentinel -> preset's signature classic_bottom
	"Indigo": Color(0.17, 0.25, 0.45),
	"Forest": Color(0.16, 0.35, 0.21),
	"Burgundy": Color(0.45, 0.14, 0.19),
	"Khaki": Color(0.62, 0.53, 0.37),
	"Charcoal": Color(0.20, 0.21, 0.25),
}

var _current_preset: String = ""
var _current_top: String = "Classic"
var _current_bottom: String = "Classic"

var _rig_root: Node3D
var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _anim_tree: AnimationTree
var _state_playback: AnimationNodeStateMachinePlayback
var _outline_mat: ShaderMaterial
var _outline_width: float = 0.0055

var _top_mats: Array[ShaderMaterial] = []
var _bottom_mats: Array[ShaderMaterial] = []
var _current_state: String = "Idle"
var _facing_yaw: float = 0.0

func _ready() -> void:
	_outline_mat = ShaderMaterial.new()
	_outline_mat.shader = OUTLINE_SHADER
	_outline_mat.set_shader_parameter("outline_color", Color(0.16, 0.10, 0.07, 1.0))
	_outline_mat.set_shader_parameter("outline_width", _outline_width)

func set_outline_width(w: float) -> void:
	_outline_width = w
	if _outline_mat:
		_outline_mat.set_shader_parameter("outline_width", w)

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

	var spec: Dictionary = PRESET_SPECS[preset_id]
	var base_ps := load(str(spec["base_glb"])) as PackedScene
	if base_ps == null:
		push_error("[HeroModel3D] Failed to load base GLB: %s" % str(spec["base_glb"]))
		return

	_rig_root = base_ps.instantiate() as Node3D
	_rig_root.name = "HeroRig"
	add_child(_rig_root)

	_skeleton = _rig_root.find_child("Skeleton3D", true, false) as Skeleton3D
	_anim_player = _rig_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _skeleton == null:
		push_error("[HeroModel3D] Skeleton3D missing in %s" % str(spec["base_glb"]))
		return

	# Hide any unused weapon meshes on base
	for c in _skeleton.get_children():
		if c is MeshInstance3D and c.name in ["Pistol", "Sword"]:
			c.visible = false

	# Swap modular parts (Head, Body, Legs, Feet) cleanly onto the shared 62-bone Skeleton3D
	_swap_part_if_needed(str(spec["head_glb"]), str(spec["head_node"]), "Head")
	_swap_part_if_needed(str(spec["body_glb"]), str(spec["body_node"]), "Body")
	_swap_part_if_needed(str(spec["legs_glb"]), str(spec["legs_node"]), "Legs")
	_swap_part_if_needed(str(spec["feet_glb"]), str(spec["feet_node"]), "Feet")

	# Apply storybook 2-band cel-shader + warm espresso outline to all mesh parts
	_skin_all_materials(spec)
	_apply_outfit_colors(preset_id)

	# Attach portrait-accurate signature accessories (scarf / ponytail / gold hoops)
	_attach_accessories(spec)

	# Configure looping animations + synthesize anatomically-accurate Sit pose + AnimationTree
	_setup_animations(str(spec["gender"]))

func _swap_part_if_needed(donor_path: String, donor_node_name: String, slot_suffix: String) -> void:
	if donor_path.is_empty() or donor_node_name.is_empty():
		return
	var donor_ps := load(donor_path) as PackedScene
	if donor_ps == null:
		return
	var donor_inst := donor_ps.instantiate()
	var donor_mesh_node := donor_inst.find_child(donor_node_name, true, false) as MeshInstance3D
	if donor_mesh_node == null:
		donor_inst.free()
		return

	# Remove existing slot mesh from base Skeleton3D (preserve Backpack!)
	for c in _skeleton.get_children():
		if c is MeshInstance3D and c.name.ends_with("_" + slot_suffix):
			c.queue_free()

	var dup_mi := MeshInstance3D.new()
	dup_mi.name = donor_mesh_node.name
	dup_mi.mesh = donor_mesh_node.mesh
	dup_mi.skin = donor_mesh_node.skin
	dup_mi.transform = donor_mesh_node.transform
	dup_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_skeleton.add_child(dup_mi)
	dup_mi.skeleton = NodePath("..")
	donor_inst.free()

func _make_toon_mat(col: Color, roughness: float = 0.72, metallic: float = 0.0, with_outline: bool = true) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = TOON_SHADER
	sm.set_shader_parameter("albedo_color", col)
	sm.set_shader_parameter("roughness_val", roughness)
	sm.set_shader_parameter("metallic_val", metallic)
	if with_outline and _outline_mat:
		sm.next_pass = _outline_mat
	return sm

func _skin_all_materials(spec: Dictionary) -> void:
	var skin_col: Color = spec["skin"]
	var hair_col: Color = spec["hair"]
	var shirt_col: Color = spec["shirt"]
	var boots_col: Color = spec["boots"]
	var eye_col := Color(0.11, 0.08, 0.07)
	var brow_col := hair_col.darkened(0.25)
	var backpack_leather := Color(0.47, 0.29, 0.16)
	var backpack_trim := Color(0.62, 0.43, 0.26)
	var gold_col := Color(0.88, 0.70, 0.28)
	var belt_col := Color(0.34, 0.20, 0.11)
	var sole_col := Color(0.20, 0.13, 0.09)

	for child in _skeleton.get_children():
		if not (child is MeshInstance3D):
			continue
		var mi := child as MeshInstance3D
		if not mi.visible or mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var nname := mi.name
		var is_head := nname.ends_with("_Head")
		var is_body := nname.ends_with("_Body")
		var is_legs := nname.ends_with("_Legs")
		var is_feet := nname.ends_with("_Feet")
		var is_pack := nname == "Backpack"

		for s in range(mi.mesh.get_surface_count()):
			var orig := mi.mesh.surface_get_material(s)
			var mname := orig.resource_name if orig else ""
			var sm: ShaderMaterial = null

			if is_head:
				if mname == "Skin" or mname == "Skin_Darker":
					sm = _make_toon_mat(skin_col if mname == "Skin" else skin_col.darkened(0.08), 0.78, 0.0, true)
				elif mname in ["Hair", "Hair_Brown", "Hair_Blond", "Hair_Black", "Red"]:
					sm = _make_toon_mat(hair_col, 0.48, 0.0, true)
				elif mname == "Eyebrows":
					sm = _make_toon_mat(brow_col, 0.75, 0.0, false)
				elif mname in ["Eye", "Brown"]:
					sm = _make_toon_mat(eye_col, 0.25, 0.0, false)
				else:
					sm = _make_toon_mat(hair_col, 0.65, 0.0, true)

			elif is_pack:
				if mname == "Gold":
					sm = _make_toon_mat(gold_col, 0.30, 0.55, true)
				elif mname == "LightGreen":
					sm = _make_toon_mat(backpack_trim, 0.74, 0.0, true)
				elif mname == "Green":
					sm = _make_toon_mat(Color(0.32, 0.44, 0.30), 0.76, 0.0, true) # rolled sleeping mat
				else:
					sm = _make_toon_mat(backpack_leather, 0.68, 0.0, true)

			elif is_body:
				if mname == "Skin":
					sm = _make_toon_mat(skin_col, 0.78, 0.0, true)
				elif mname == "Suit":
					sm = _make_toon_mat(spec["classic_top"], 0.68, 0.0, true)
					_top_mats.append(sm)
				elif mname == "Green":
					# Male Adventurer Green is his jacket; Female Adventurer Green is her backpack!
					if str(spec["gender"]) == "female":
						sm = _make_toon_mat(backpack_leather, 0.68, 0.0, true)
					else:
						sm = _make_toon_mat(spec["classic_top"], 0.68, 0.0, true)
						_top_mats.append(sm)
				elif mname == "LightGreen":
					# Female Adventurer LightGreen is her sculpted tunic/jacket; Male Adventurer is inner cream shirt!
					if str(spec["gender"]) == "female":
						sm = _make_toon_mat(spec["classic_top"], 0.68, 0.0, true)
						_top_mats.append(sm)
					else:
						sm = _make_toon_mat(shirt_col, 0.75, 0.0, true)
				elif mname == "White":
					sm = _make_toon_mat(shirt_col, 0.76, 0.0, true)
				elif mname in ["Gold", "Tie"]:
					sm = _make_toon_mat(gold_col, 0.32, 0.50, true)
				elif mname == "Brown2":
					sm = _make_toon_mat(backpack_leather, 0.68, 0.0, true)
				else:
					sm = _make_toon_mat(shirt_col, 0.75, 0.0, true)

			elif is_legs:
				if mname == "Skin":
					sm = _make_toon_mat(skin_col, 0.78, 0.0, true)
				elif mname in ["Brown", "Orange", "Swat", "Black", "LightBlue", "Suit"]:
					sm = _make_toon_mat(spec["classic_bottom"], 0.76, 0.0, true)
					_bottom_mats.append(sm)
				elif mname in ["Brown2", "Grey"]:
					sm = _make_toon_mat(belt_col, 0.66, 0.0, true)
				elif mname == "Gold":
					sm = _make_toon_mat(gold_col, 0.32, 0.50, true)
				else:
					sm = _make_toon_mat(belt_col, 0.72, 0.0, true)

			elif is_feet:
				if mname == "Skin":
					sm = _make_toon_mat(skin_col, 0.78, 0.0, true)
				elif mname in ["Black", "Brown2"]:
					sm = _make_toon_mat(sole_col, 0.65, 0.0, true)
				else:
					sm = _make_toon_mat(boots_col, 0.52, 0.0, true)

			if sm != null:
				mi.set_surface_override_material(s, sm)

func _apply_outfit_colors(preset_id: String) -> void:
	var spec: Dictionary = PRESET_SPECS[preset_id]
	var top_col: Color = TOP_SWATCH_COLORS.get(_current_top, Color(-1, -1, -1))
	if top_col.r < 0.0:
		top_col = spec["classic_top"]
	var bot_col: Color = BOTTOM_SWATCH_COLORS.get(_current_bottom, Color(-1, -1, -1))
	if bot_col.r < 0.0:
		bot_col = spec["classic_bottom"]

	for i in range(_top_mats.size()):
		# Keep subtle lapel variation if female jacket has 2 surfaces
		var c := top_col if i == 0 else top_col.lightened(0.12)
		_top_mats[i].set_shader_parameter("albedo_color", c)

	for bm in _bottom_mats:
		bm.set_shader_parameter("albedo_color", bot_col)

func _attach_accessories(spec: Dictionary) -> void:
	var acc := str(spec.get("accessory", "none"))
	if acc == "golden_scarf":
		var ba := BoneAttachment3D.new()
		ba.name = "ScarfAttachment"
		ba.bone_name = "Neck"
		_skeleton.add_child(ba)

		var scarf_mat := _make_toon_mat(Color(0.90, 0.67, 0.22), 0.70, 0.0, true)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.068
		tm.outer_radius = 0.118
		tm.rings = 14
		tm.ring_segments = 10
		ring.mesh = tm
		ring.material_override = scarf_mat
		ring.position = Vector3(0.0, 0.02, 0.01)
		ring.scale = Vector3(1.05, 0.72, 1.12)
		ba.add_child(ring)

		var tail := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.032
		cm.height = 0.22
		tail.mesh = cm
		tail.material_override = scarf_mat
		tail.position = Vector3(0.055, -0.06, 0.085)
		tail.rotation_degrees = Vector3(22.0, 0.0, -14.0)
		ba.add_child(tail)

	elif acc == "ponytail_tail":
		var ba := BoneAttachment3D.new()
		ba.name = "PonytailAttachment"
		ba.bone_name = "Head"
		_skeleton.add_child(ba)

		var hair_mat := _make_toon_mat(spec["hair"], 0.48, 0.0, true)
		var tie_mat := _make_toon_mat(Color(0.86, 0.68, 0.26), 0.45, 0.25, true)

		var tie := MeshInstance3D.new()
		var tmesh := TorusMesh.new()
		tmesh.inner_radius = 0.028
		tmesh.outer_radius = 0.052
		tie.mesh = tmesh
		tie.material_override = tie_mat
		tie.position = Vector3(0.0, 0.16, -0.105)
		tie.rotation_degrees = Vector3(58.0, 0.0, 0.0)
		ba.add_child(tie)

		var tail := MeshInstance3D.new()
		var pmesh := CapsuleMesh.new()
		pmesh.radius = 0.048
		pmesh.height = 0.26
		tail.mesh = pmesh
		tail.material_override = hair_mat
		tail.position = Vector3(0.0, 0.075, -0.155)
		tail.rotation_degrees = Vector3(36.0, 0.0, 0.0)
		tail.scale = Vector3(0.95, 1.0, 0.85)
		ba.add_child(tail)

	elif acc == "gold_hoops":
		var ba := BoneAttachment3D.new()
		ba.name = "EarringsAttachment"
		ba.bone_name = "Head"
		_skeleton.add_child(ba)
		var gold_mat := _make_toon_mat(Color(0.94, 0.76, 0.28), 0.24, 0.70, false)
		for side in [-1.0, 1.0]:
			var hoop := MeshInstance3D.new()
			var hm := TorusMesh.new()
			hm.inner_radius = 0.015
			hm.outer_radius = 0.024
			hm.rings = 12
			hm.ring_segments = 8
			hoop.mesh = hm
			hoop.material_override = gold_mat
			hoop.position = Vector3(side * 0.105, 0.065, 0.005)
			hoop.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			ba.add_child(hoop)

func _setup_animations(gender: String) -> void:
	if _anim_player == null:
		return

	# Ensure locomotion clips loop seamlessly!
	for clip_name in ["Idle", "Idle_Neutral", "Walk", "Run"]:
		if _anim_player.has_animation(clip_name):
			var a := _anim_player.get_animation(clip_name)
			a.loop_mode = Animation.LOOP_LINEAR

	# Synthesize anatomically accurate seated bench animation into the default AnimationLibrary
	var sit_anim := _build_sit_animation(gender)
	var lib := _anim_player.get_animation_library("")
	if lib != null:
		if lib.has_animation("Sit"):
			lib.remove_animation("Sit")
		lib.add_animation("Sit", sit_anim)

	# Build smooth 60 FPS AnimationTree with StateMachine crossfades (Idle <-> Walk <-> Run <-> Sit)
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

func _build_sit_animation(gender: String) -> Animation:
	# Compute exact skeleton-space rotations so thighs point forward (+Z),
	# shins hang downward (-Y), feet rest neatly on ground, and arms rest relaxed!
	var anim := Animation.new()
	anim.length = 2.4
	anim.loop_mode = Animation.LOOP_LINEAR

	var skel_path := "CharacterArmature/Skeleton3D"
	var body_idx := _skeleton.find_bone("Body")
	var body_rest := _skeleton.get_bone_rest(body_idx)
	var seat_drop := 0.34 if gender == "male" else 0.37

	# Body lowered cleanly onto bench plank, facing straight forward (+Z)
	var body_pos_t := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(body_pos_t, NodePath(skel_path + ":Body"))
	var seated_body_pos := Vector3(0.0, body_rest.origin.y - seat_drop, -0.02)
	anim.position_track_insert_key(body_pos_t, 0.0, seated_body_pos)
	anim.position_track_insert_key(body_pos_t, 1.2, seated_body_pos + Vector3(0.0, 0.008, 0.0))
	anim.position_track_insert_key(body_pos_t, 2.4, seated_body_pos)

	var body_rot_t := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(body_rot_t, NodePath(skel_path + ":Body"))
	anim.rotation_track_insert_key(body_rot_t, 0.0, Quaternion.IDENTITY)
	anim.rotation_track_insert_key(body_rot_t, 2.4, Quaternion.IDENTITY)

	# Compute exact local rotation for a bone whose bone axis (+Y) should point toward target_dir (in skeleton space)
	var leg_l_q := _solve_bone_dir_quat("UpperLeg.L", Vector3(0.06, -0.06, 0.99).normalized(), Vector3.UP, Basis.IDENTITY)
	var leg_r_q := _solve_bone_dir_quat("UpperLeg.R", Vector3(-0.06, -0.06, 0.99).normalized(), Vector3.UP, Basis.IDENTITY)
	var ul_l_basis := Basis(leg_l_q)
	var ul_r_basis := Basis(leg_r_q)
	var shin_l_q := _solve_bone_dir_quat("LowerLeg.L", Vector3(0.02, -0.99, 0.10).normalized(), Vector3.BACK, ul_l_basis)
	var shin_r_q := _solve_bone_dir_quat("LowerLeg.R", Vector3(-0.02, -0.99, 0.10).normalized(), Vector3.BACK, ul_r_basis)

	_add_const_rot_track(anim, skel_path + ":UpperLeg.L", leg_l_q)
	_add_const_rot_track(anim, skel_path + ":UpperLeg.R", leg_r_q)
	_add_const_rot_track(anim, skel_path + ":LowerLeg.L", shin_l_q)
	_add_const_rot_track(anim, skel_path + ":LowerLeg.R", shin_r_q)

	# Feet planted forward below bent knees
	var foot_l_t := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(foot_l_t, NodePath(skel_path + ":Foot.L"))
	anim.position_track_insert_key(foot_l_t, 0.0, Vector3(0.11, 0.02, 0.34))
	anim.position_track_insert_key(foot_l_t, 2.4, Vector3(0.11, 0.02, 0.34))

	var foot_r_t := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(foot_r_t, NodePath(skel_path + ":Foot.R"))
	anim.position_track_insert_key(foot_r_t, 0.0, Vector3(-0.11, 0.02, 0.34))
	anim.position_track_insert_key(foot_r_t, 2.4, Vector3(-0.11, 0.02, 0.34))

	# Upright relaxed spine + gentle breathing sway
	var chest_t := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(chest_t, NodePath(skel_path + ":Chest"))
	var chest_rest_q := _skeleton.get_bone_rest(_skeleton.find_bone("Chest")).basis.get_rotation_quaternion()
	anim.rotation_track_insert_key(chest_t, 0.0, chest_rest_q)
	anim.rotation_track_insert_key(chest_t, 1.2, chest_rest_q * Quaternion(Vector3.RIGHT, deg_to_rad(-2.5)))
	anim.rotation_track_insert_key(chest_t, 2.4, chest_rest_q)

	# Relaxed arms resting gently down onto thighs/knees
	var sh_l_g := _skeleton.get_bone_global_rest(_skeleton.find_bone("Shoulder.L")).basis
	var sh_r_g := _skeleton.get_bone_global_rest(_skeleton.find_bone("Shoulder.R")).basis
	var ua_l_q := _solve_bone_dir_quat("UpperArm.L", Vector3(0.06, -0.96, 0.28).normalized(), Vector3.RIGHT, sh_l_g)
	var ua_r_q := _solve_bone_dir_quat("UpperArm.R", Vector3(-0.06, -0.96, 0.28).normalized(), Vector3.LEFT, sh_r_g)
	var la_l_q := _solve_bone_dir_quat("LowerArm.L", Vector3(-0.18, -0.72, 0.67).normalized(), Vector3.UP, sh_l_g * Basis(ua_l_q))
	var la_r_q := _solve_bone_dir_quat("LowerArm.R", Vector3(0.18, -0.72, 0.67).normalized(), Vector3.UP, sh_r_g * Basis(ua_r_q))
	_add_const_rot_track(anim, skel_path + ":UpperArm.L", ua_l_q)
	_add_const_rot_track(anim, skel_path + ":UpperArm.R", ua_r_q)
	_add_const_rot_track(anim, skel_path + ":LowerArm.L", la_l_q)
	_add_const_rot_track(anim, skel_path + ":LowerArm.R", la_r_q)

	return anim

func _solve_bone_dir_quat(_bone_name: String, desired_y_global: Vector3, hint_z_global: Vector3, parent_global_basis: Basis) -> Quaternion:
	# Construct an orthonormal right-handed basis whose +Y aligns with desired_y_global
	var y_axis := desired_y_global.normalized()
	var x_axis := y_axis.cross(hint_z_global)
	if x_axis.length_squared() < 0.0001:
		x_axis = y_axis.cross(Vector3.RIGHT)
	x_axis = x_axis.normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	var target_global := Basis(x_axis, y_axis, z_axis).orthonormalized()
	var local_basis := (parent_global_basis.inverse() * target_global).orthonormalized()
	return local_basis.get_rotation_quaternion()

func _add_const_rot_track(anim: Animation, path: String, q: Quaternion) -> void:
	var t := anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(t, NodePath(path))
	anim.rotation_track_insert_key(t, 0.0, q)
	anim.rotation_track_insert_key(t, 2.4, q)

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
