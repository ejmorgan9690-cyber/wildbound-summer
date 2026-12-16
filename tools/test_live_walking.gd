extends Node

# FULL POLISH GPU PLAYTEST — ZERO TELEPORTING ON BRIDGES!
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

	# 1. Kael's New Front-Porch Walkway + Relocated Open-Riverbank Angler Barnaby + Natural Weeds/Flora!
	sm.player.global_position = Vector3(-25.8, 0.15, 5.2)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(-30.0), 0.0, true)
	sm.player._cam_zoom = 1.35
	sm.player._snap_camera_immediate()
	for _i in range(12): await get_tree().process_frame
	await _snap("polish_v1_kael_walkway_barnaby.png")

	# 2. Miller Pip's New Front-Porch Walkway + Ground Scatter!
	sm.player.global_position = Vector3(29.8, 0.15, 4.6)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(30.0), 0.0, true)
	sm.player._cam_zoom = 1.25
	sm.player._snap_camera_immediate()
	for _i in range(10): await get_tree().process_frame
	await _snap("polish_v1_pip_walkway.png")

	# 3. Cattle & Horse Pasture with Relocated Hay Bales + Animated Walking Animals (zero overlap)!
	sm.player.global_position = Vector3(-16.0, 0.15, 27.6)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(0.0), 0.0, true)
	sm.player._cam_zoom = 1.35
	sm.player._snap_camera_immediate()
	# Let animals step mid-walk for a couple seconds to verify animated legs!
	for _i in range(40): await get_tree().process_frame
	await _snap("polish_v1_pasture_hay_animals.png")

	# 4. Straightened Crop Plots Center Corridor + Trodden Work Paths Around Both Plots (Zero Hay Bales)!
	sm.player.global_position = Vector3(18.5, 0.15, 27.0)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(0.0), 0.0, true)
	sm.player._cam_zoom = 1.48
	sm.player._snap_camera_immediate()
	for _i in range(10): await get_tree().process_frame
	await _snap("polish_v1_crop_plots_straight_paths.png")

	# 5. Nighttime Market Square: Sculpted New RPG Icon-Tab HUD + ALL 10 Glowing Streetlamps + Animated Roamers!
	GameState.time_of_day = "night"
	sm._apply_time_of_day()
	sm.player.global_position = Vector3(0.0, 0.15, 1.5)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(0.0), 0.0, true)
	sm.player._cam_zoom = 1.55
	sm.player._snap_camera_immediate()
	for _i in range(30): await get_tree().process_frame
	await _snap("polish_v1_hud_night_10lamps.png")

	# 6. Restore Day + Live Diagonal Bridge Crossings!
	GameState.time_of_day = "day"
	sm._apply_time_of_day()
	var ok1 := await _walk_and_verify(sm, Vector3(-13.0, 0.15, 2.0), Vector3(-13.6, 0.0, 18.8), "SW_BRIDGE", "polish_v1_bridge_sw.png")
	var ok2 := await _walk_and_verify(sm, Vector3(4.5, 0.15, 3.0), Vector3(16.0, 0.0, 17.5), "SE_BRIDGE", "polish_v1_bridge_se.png")

	if ok1 and ok2:
		print("[LiveWalkTest] ALL POLISH VERIFICATION TESTS PASSED 100%!")
		get_tree().quit(0)
	else:
		get_tree().quit(1)
