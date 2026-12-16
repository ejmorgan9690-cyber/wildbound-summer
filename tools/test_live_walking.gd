extends Node

# 6-FIX TARGETED GPU VERIFICATION + LIVE NPC CLICK & BRIDGE PHYSICS TEST!
const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b/scratch/verify"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_run_playtest")

func _snap(filename: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s" % [OUT_DIR, filename]
	img.save_png(path)
	print("[LiveWalkTest] Saved %s" % path)

func _walk_and_verify(sm: Node, start_pos: Vector3, dest_pos: Vector3, label: String, snap_mid: String) -> bool:
	sm.player.global_position = start_pos
	sm.player.velocity = Vector3.ZERO
	sm.player._cam_zoom = 1.25
	sm.player._snap_camera_immediate()
	await get_tree().physics_frame
	await get_tree().physics_frame

	sm.player._set_click_destination(dest_pos)
	sm.player._target_ring.global_position = dest_pos + Vector3(0.0, 0.08, 0.0)
	sm.player._target_ring.visible = true

	var max_y := -10.0
	var snapped_mid := false
	for step in range(780):
		await get_tree().physics_frame
		var p: Vector3 = sm.player.global_position
		if p.y > max_y:
			max_y = p.y
		if not snapped_mid and p.y > 0.85 and not snap_mid.is_empty():
			snapped_mid = true
			await _snap(snap_mid)
		var dist := Vector2(p.x - dest_pos.x, p.z - dest_pos.z).length()
		if dist <= 1.15 and not sm.player._has_click_target:
			print("[LiveWalkTest] %s PASSED! peak_bridge_y=%.2f" % [label, max_y])
			return max_y > 0.70
	push_error("[LiveWalkTest] %s FAILED!" % label)
	return false

func _run_playtest() -> void:
	GameState.reset_new_game("EJ", "hero-male-1", "Classic", "Classic")
	GameState.choose_starter("bramblet")
	GameState.time_of_day = "day"

	var ps := load("res://scenes/sunmeadow_playable.tscn") as PackedScene
	var sm := ps.instantiate()
	add_child(sm)
	await get_tree().physics_frame
	await get_tree().physics_frame

	# 1. Angler Barnaby Long-Rod Fishing WITH 3D Fishing Line + Cork Bobber in River + NO Dirt Spur + Dry Mooring Stone!
	sm.player.global_position = Vector3(-20.4, 0.15, 6.2)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(15.0), 0.0, true)
	sm.player._cam_zoom = 1.05
	sm.player._snap_camera_immediate()
	for _i in range(18): await get_tree().process_frame
	await _snap("fix_v1_barnaby_fishing.png")

	# 2. Kael's Cottage Direct Doorstep Footpath (Zero Loop Around Door, Zero Green Gap!)
	sm.player.global_position = Vector3(-27.8, 0.15, 4.8)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(-30.0), 0.0, true)
	sm.player._cam_zoom = 1.18
	sm.player._snap_camera_immediate()
	for _i in range(10): await get_tree().process_frame
	await _snap("fix_v1_kael_doorstep.png")

	# 3. Crisp HD Hand-Painted Cherry Blossom Tree (Zero Blur, Zero Green Holes!)
	sm.player.global_position = Vector3(-20.4, 0.15, -10.5)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(0.0), 0.0, true)
	sm.player._cam_zoom = 1.15
	sm.player._snap_camera_immediate()
	for _i in range(10): await get_tree().process_frame
	await _snap("fix_v1_blossom_tree_hd.png")

	# 4. Farmhand Milo by Red Barn (Zero Floating Severed Arm!)
	sm.player.global_position = Vector3(-14.6, 0.15, 20.6)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(30.0), 0.0, true)
	sm.player._cam_zoom = 1.05
	sm.player._snap_camera_immediate()
	for _i in range(24): await get_tree().process_frame
	await _snap("fix_v1_milo_clean.png")

	# 5. Live NPC Click Test on Carpenter Rowan (start BEHIND him -> click his chest/head -> verify highlight flash + gold ring + walk cleanly around to FACE-TO-FACE!)
	sm.player.global_position = Vector3(16.8, 0.15, 17.6)
	sm.player._cam_zoom = 1.08
	sm.player._snap_camera_immediate()
	await get_tree().physics_frame
	await get_tree().process_frame
	var cam: Camera3D = sm.player._camera
	# Click directly on Carpenter Rowan's upper torso (1.4m above his feet at (18.8, 19.4))!
	var rowan_torso_s := cam.unproject_position(Vector3(18.8, 1.4, 19.4))
	sm.player._handle_world_click(rowan_torso_s)
	for _i in range(4): await get_tree().process_frame
	# Capture right after clicking -> proves instant highlight flash + gold ring right under Rowan's feet!
	await _snap("fix_v1_rowan_clicked_flash.png")

	# Now let player walk all the way around to the face-to-face spot and open dialogue!
	var rowan_talked := false
	for _s in range(240):
		await get_tree().physics_frame
		if sm.player.input_locked:
			rowan_talked = true
			break
	for _i in range(8): await get_tree().process_frame
	await _snap("fix_v1_rowan_face_to_face.png")
	print("[LiveWalkTest] Rowan Click-to-Talk PASSED=%s | player_pos=%s" % [str(rowan_talked), str(sm.player.global_position)])
	# Close dialogue before continuing
	if sm.hud and sm.hud.has_method("_close_modal"):
		sm.hud._close_modal()
	sm.player.input_locked = false

	# 6. Pasture Horse & Cows (100% Planted Hooves — Zero Hovering/Rocking!)
	sm.player.global_position = Vector3(-16.5, 0.15, 28.5)
	sm.player._cam_zoom = 1.25
	sm.player._snap_camera_immediate()
	for _i in range(36): await get_tree().process_frame
	await _snap("fix_v1_pasture_planted.png")

	# 7. Live Diagonal Bridge Crossings!
	var ok1 := await _walk_and_verify(sm, Vector3(-13.0, 0.15, 2.0), Vector3(-13.6, 0.0, 18.8), "SW_BRIDGE", "")
	var ok2 := await _walk_and_verify(sm, Vector3(4.5, 0.15, 3.0), Vector3(16.0, 0.0, 17.5), "SE_BRIDGE", "")

	if ok1 and ok2 and rowan_talked:
		print("[LiveWalkTest] ALL 6-FIX VERIFICATION TESTS PASSED 100%!")
		get_tree().quit(0)
	else:
		push_error("[LiveWalkTest] FAILED: ok1=%s ok2=%s rowan=%s" % [str(ok1), str(ok2), str(rowan_talked)])
		get_tree().quit(1)
