class_name VRoidAnimRetargeter
extends RefCounted

# Retargets 60 FPS CC0 Universal Animation Library (Godot Standard) humanoid animations
# cleanly onto ANY VRoid J_Bip_* Skeleton3D in pure GDScript with mathematical precision!

const UAL_PATH := "res://assets/models/hero_anime/AnimationLibrary_Godot_Standard.gltf"

# Ordered parent-before-child humanoid bone correspondence: [ual_bone_name, vroid_bone_name]
const BONE_MAP := [
	["DEF-hips", "J_Bip_C_Hips"],
	["DEF-spine.001", "J_Bip_C_Spine"],
	["DEF-spine.002", "J_Bip_C_Chest"],
	["DEF-spine.003", "J_Bip_C_UpperChest"],
	["DEF-neck", "J_Bip_C_Neck"],
	["DEF-head", "J_Bip_C_Head"],
	["DEF-shoulder.L", "J_Bip_L_Shoulder"],
	["DEF-upper_arm.L", "J_Bip_L_UpperArm"],
	["DEF-forearm.L", "J_Bip_L_LowerArm"],
	["DEF-hand.L", "J_Bip_L_Hand"],
	["DEF-shoulder.R", "J_Bip_R_Shoulder"],
	["DEF-upper_arm.R", "J_Bip_R_UpperArm"],
	["DEF-forearm.R", "J_Bip_R_LowerArm"],
	["DEF-hand.R", "J_Bip_R_Hand"],
	["DEF-thigh.L", "J_Bip_L_UpperLeg"],
	["DEF-shin.L", "J_Bip_L_LowerLeg"],
	["DEF-foot.L", "J_Bip_L_Foot"],
	["DEF-toe.L", "J_Bip_L_ToeBase"],
	["DEF-thigh.R", "J_Bip_R_UpperLeg"],
	["DEF-shin.R", "J_Bip_R_LowerLeg"],
	["DEF-foot.R", "J_Bip_R_Foot"],
	["DEF-toe.R", "J_Bip_R_ToeBase"],
]

# Clip mapping: [target_clip_name, source_ual_clip_name, loop_mode, zero_xz_root]
const CLIP_MAP := [
	["Idle", "Idle", Animation.LOOP_LINEAR, true],
	["Walk", "Walk", Animation.LOOP_LINEAR, true],
	["Run", "Jog_Fwd", Animation.LOOP_LINEAR, true],
	["Sit", "Sitting_Idle", Animation.LOOP_LINEAR, true],
]

# 180-degree Y-axis flip basis (UAL faces +Z, VRoid faces -Z)
const FLIP_Y := Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0))

static var _cached_libs: Dictionary = {}
static var _ual_scene_cache: PackedScene = null

static func build_library_for_skeleton(vroid_skel: Skeleton3D, skel_track_prefix: String = "Skeleton3D") -> AnimationLibrary:
	var hips_idx := vroid_skel.find_bone("J_Bip_C_Hips")
	var vroid_hips_pos := vroid_skel.get_bone_rest(hips_idx).origin if hips_idx >= 0 else Vector3(0.0, 0.96, 0.0)
	# Cache by rounded hips height (1cm bucket) + track prefix so repeated spawns are instant!
	var cache_key := "%s_%.2f" % [skel_track_prefix, vroid_hips_pos.y]
	if _cached_libs.has(cache_key):
		return _cached_libs[cache_key]

	if _ual_scene_cache == null:
		_ual_scene_cache = load(UAL_PATH) as PackedScene
	if _ual_scene_cache == null:
		push_error("[VRoidAnimRetargeter] Failed to load UAL animation library at: %s" % UAL_PATH)
		return AnimationLibrary.new()

	var ual_inst := _ual_scene_cache.instantiate()
	var ual_skel := ual_inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var ual_ap := ual_inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ual_skel == null or ual_ap == null:
		ual_inst.free()
		return AnimationLibrary.new()

	var lib := AnimationLibrary.new()
	for entry in CLIP_MAP:
		var dst_name: String = str(entry[0])
		var src_name: String = str(entry[1])
		var loop_m: Animation.LoopMode = entry[2]
		var zero_xz: bool = bool(entry[3])
		if ual_ap.has_animation(src_name):
			var src_anim := ual_ap.get_animation(src_name)
			var dst_anim := _retarget_clip(src_anim, ual_skel, vroid_skel, vroid_hips_pos, skel_track_prefix, loop_m, zero_xz, dst_name == "Sit")
			lib.add_animation(StringName(dst_name), dst_anim)

	ual_inst.free()
	_cached_libs[cache_key] = lib
	return lib

static func _retarget_clip(
	src_anim: Animation,
	ual_skel: Skeleton3D,
	vroid_skel: Skeleton3D,
	vroid_hips_rest: Vector3,
	skel_prefix: String,
	loop_mode: Animation.LoopMode,
	zero_xz_root: bool,
	is_sit_clip: bool
) -> Animation:
	var dst := Animation.new()
	dst.length = src_anim.length
	dst.loop_mode = loop_mode

	# Index source animation rotation & position tracks by bone name
	var rot_tracks: Dictionary = {}
	var pos_tracks: Dictionary = {}
	for ti in range(src_anim.get_track_count()):
		var tp := String(src_anim.track_get_path(ti))
		var colon := tp.rfind(":")
		if colon < 0:
			continue
		var bname := tp.substr(colon + 1)
		var ttype := src_anim.track_get_type(ti)
		if ttype == Animation.TYPE_ROTATION_3D:
			rot_tracks[bname] = ti
		elif ttype == Animation.TYPE_POSITION_3D:
			pos_tracks[bname] = ti

	# Precompute UAL bone indices, parent indices, and global rest bases
	var ual_count := ual_skel.get_bone_count()
	var ual_global_rest: Array[Basis] = []
	ual_global_rest.resize(ual_count)
	for bi in range(ual_count):
		ual_global_rest[bi] = ual_skel.get_bone_global_rest(bi).basis.orthonormalized()

	var ual_hips_idx := ual_skel.find_bone("DEF-hips")
	var ual_hips_rest_y := ual_skel.get_bone_global_rest(ual_hips_idx).origin.y if ual_hips_idx >= 0 else 0.92
	var height_scale := vroid_hips_rest.y / maxf(0.1, ual_hips_rest_y)
	var ual_hips_local_rest := ual_skel.get_bone_rest(ual_hips_idx).origin if ual_hips_idx >= 0 else Vector3(0.0, 0.92, 0.0)

	# Build active mapped pairs + output tracks
	var active_pairs: Array[Dictionary] = []
	var vroid_to_ual: Dictionary = {}
	for pair in BONE_MAP:
		var u_name: String = str(pair[0])
		var v_name: String = str(pair[1])
		var u_idx := ual_skel.find_bone(u_name)
		var v_idx := vroid_skel.find_bone(v_name)
		if u_idx < 0 or v_idx < 0:
			continue
		var track_idx := dst.add_track(Animation.TYPE_ROTATION_3D)
		dst.track_set_path(track_idx, NodePath("%s:%s" % [skel_prefix, v_name]))
		active_pairs.append({
			"u_name": u_name, "v_name": v_name,
			"u_idx": u_idx, "v_idx": v_idx,
			"track_idx": track_idx,
		})
		vroid_to_ual[v_idx] = u_idx

	# Hips position track
	var hips_pos_track := dst.add_track(Animation.TYPE_POSITION_3D)
	dst.track_set_path(hips_pos_track, NodePath("%s:J_Bip_C_Hips" % skel_prefix))

	# Sample cleanly at 24 fps across the clip (ensures exact looping at t=0 and t=length)
	var sample_hz := 24.0
	var steps := maxi(4, int(round(src_anim.length * sample_hz)))
	var ual_global_pose: Array[Basis] = []
	ual_global_pose.resize(ual_count)
	var ual_global_delta: Array[Basis] = []
	ual_global_delta.resize(ual_count)

	for si in range(steps + 1):
		var t := (float(si) / float(steps)) * src_anim.length

		# Forward-kinematics pass over UAL skeleton in bone order (parents always precede children)
		for bi in range(ual_count):
			var bname := ual_skel.get_bone_name(bi)
			var local_q: Quaternion
			if rot_tracks.has(bname):
				local_q = src_anim.rotation_track_interpolate(int(rot_tracks[bname]), t).normalized()
			else:
				local_q = ual_skel.get_bone_rest(bi).basis.get_rotation_quaternion()
			var p_idx := ual_skel.get_bone_parent(bi)
			var gp := (ual_global_pose[p_idx] * Basis(local_q)) if p_idx >= 0 else Basis(local_q)
			gp = gp.orthonormalized()
			ual_global_pose[bi] = gp
			ual_global_delta[bi] = (gp * ual_global_rest[bi].inverse()).orthonormalized()

		# Compute exact VRoid bone rotations in parent-before-child order
		var vroid_global_delta: Dictionary = {} # v_idx -> Basis
		for pinfo in active_pairs:
			var u_idx: int = int(pinfo["u_idx"])
			var v_idx: int = int(pinfo["v_idx"])
			# Transform UAL global rotation delta (+Z forward) into VRoid space (-Z forward)
			var dg_vroid := (FLIP_Y * ual_global_delta[u_idx] * FLIP_Y).orthonormalized()
			vroid_global_delta[v_idx] = dg_vroid

			# Walk up VRoid parents to find closest mapped ancestor's global delta
			var parent_dg := Basis.IDENTITY
			var pv := vroid_skel.get_bone_parent(v_idx)
			while pv >= 0:
				if vroid_global_delta.has(pv):
					parent_dg = vroid_global_delta[pv]
					break
				pv = vroid_skel.get_bone_parent(pv)

			var local_vroid := (parent_dg.inverse() * dg_vroid).orthonormalized()
			var q_out := local_vroid.get_rotation_quaternion().normalized()
			# Polish Idle posture: relax arms closer to sides, soften elbows, & lift chin subtly so anime face reads clearly!
			if src_anim.resource_name == "Idle" or (not is_sit_clip and dst.length > 2.2):
				var vn: String = str(pinfo["v_name"])
				if vn == "J_Bip_L_UpperArm":
					q_out = (Quaternion(Vector3(0, 0, 1), deg_to_rad(8.0)) * q_out).normalized()
				elif vn == "J_Bip_R_UpperArm":
					q_out = (Quaternion(Vector3(0, 0, 1), deg_to_rad(-8.0)) * q_out).normalized()
				elif vn == "J_Bip_L_LowerArm":
					q_out = (Quaternion(Vector3(0, 1, 0), deg_to_rad(14.0)) * q_out).normalized()
				elif vn == "J_Bip_R_LowerArm":
					q_out = (Quaternion(Vector3(0, 1, 0), deg_to_rad(-14.0)) * q_out).normalized()
				elif vn == "J_Bip_C_Head":
					q_out = (Quaternion(Vector3(1, 0, 0), deg_to_rad(11.0)) * q_out).normalized()
			dst.rotation_track_insert_key(int(pinfo["track_idx"]), t, q_out)

		# Retarget Hips translation cleanly (preserve vertical bob & bench drop; remove forward drift)
		var out_hips := vroid_hips_rest
		if pos_tracks.has("DEF-hips"):
			var hp := src_anim.position_track_interpolate(int(pos_tracks["DEF-hips"]), t)
			var d_hp := (hp - ual_hips_local_rest) * height_scale
			if zero_xz_root:
				out_hips = Vector3(vroid_hips_rest.x - d_hp.x * 0.35, vroid_hips_rest.y + d_hp.y, vroid_hips_rest.z)
			else:
				out_hips = Vector3(vroid_hips_rest.x - d_hp.x, vroid_hips_rest.y + d_hp.y, vroid_hips_rest.z - d_hp.z)
			if is_sit_clip:
				# Keep hips seated comfortably right at bench plank height (~0.48m below standing hips)
				out_hips.y = clampf(out_hips.y, 0.42, 0.56)
		dst.position_track_insert_key(hips_pos_track, t, out_hips)

	# Retarget Hips translation cleanly (preserve vertical bob & bench drop; remove forward drift)
	# Also add natural relaxed curled fingers (eliminates stiff flat T-pose paddle hands!)
	_add_relaxed_finger_tracks(dst, vroid_skel, skel_prefix, src_anim.length)

	return dst

static func _add_relaxed_finger_tracks(dst: Animation, vroid_skel: Skeleton3D, skel_prefix: String, anim_len: float) -> void:
	# Natural gentle curl on all 30 VRoid finger bones so hands look alive & relaxed!
	var fingers := ["Index", "Middle", "Ring", "Little"]
	var curls_deg := [20.0, 30.0, 18.0] # prox, inter, dist
	for side_i in range(2):
		var side := "L" if side_i == 0 else "R"
		# In VRoid T-pose: Left arm extends -X, curl inward is +Z; Right arm extends +X, curl inward is -Z
		var z_sign := 1.0 if side == "L" else -1.0
		for fi in range(fingers.size()):
			var spread := float(fi) * 3.5 # Ring & Little curl slightly more naturally
			for seg in range(3):
				var bname := "J_Bip_%s_%s%d" % [side, fingers[fi], seg + 1]
				if vroid_skel.find_bone(bname) < 0:
					continue
				var t_idx := dst.add_track(Animation.TYPE_ROTATION_3D)
				dst.track_set_path(t_idx, NodePath("%s:%s" % [skel_prefix, bname]))
				var q := Quaternion(Vector3(0.0, 0.0, 1.0), deg_to_rad((curls_deg[seg] + spread) * z_sign))
				dst.rotation_track_insert_key(t_idx, 0.0, q)
				dst.rotation_track_insert_key(t_idx, anim_len, q)
		# Softly relax thumb inward toward palm
		for seg in range(3):
			var tb := "J_Bip_%s_Thumb%d" % [side, seg + 1]
			if vroid_skel.find_bone(tb) < 0:
				continue
			var t_idx := dst.add_track(Animation.TYPE_ROTATION_3D)
			dst.track_set_path(t_idx, NodePath("%s:%s" % [skel_prefix, tb]))
			var angle_y := deg_to_rad((-18.0 if seg == 0 else -12.0) * z_sign)
			var angle_z := deg_to_rad((10.0 if seg > 0 else 6.0) * z_sign)
			var q := (Quaternion(Vector3.UP, angle_y) * Quaternion(Vector3.BACK, angle_z)).normalized()
			dst.rotation_track_insert_key(t_idx, 0.0, q)
			dst.rotation_track_insert_key(t_idx, anim_len, q)
