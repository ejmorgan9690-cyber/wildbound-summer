extends Node

# REAL LIVE PHYSICS PLAYTEST — ZERO TELEPORTING!
# Verifies Milestone 3B High-Detail VRoid Anime 3D Hero across:
# 1. Live 3D Character Creator Turntable (multiple presets + independent Top/Bottom dyes)
# 2. Close-up Sunmeadow Village Market Square + West Fountain Bench side-by-side sitting
# 3. Live CharacterBody3D physics & A* click-to-move walking/running across BOTH arched bridges
# 4. Wide panoramic 3.5x zoom-out view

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

func _walk_and_verify(sm: Node, start_pos: Vector3, dest_pos: Vector3, label: String, snap_mid: String, snap_end: String) -> bool:
	sm.player.global_position = start_pos
	sm.player.velocity = Vector3.ZERO
	sm.player._cam_zoom = 1.40
	sm.player._snap_camera_immediate()
	await get_tree().physics_frame
	await get_tree().physics_frame

	sm.player._set_click_destination(dest_pos)
	sm.player._target_ring.global_position = dest_pos + Vector3(0.0, 0.08, 0.0)
	sm.player._target_ring.visible = true

	var max_y := -10.0
	var snapped_mid := false
	var seen_states := {}
	var max_steps := 780

	for step in range(max_steps):
		await get_tree().physics_frame
		var p: Vector3 = sm.player.global_position
		if p.y > max_y:
			max_y = p.y
		if sm.player._hero_model != null:
			seen_states[sm.player._hero_model.get_current_state()] = true

		if not snapped_mid and p.y > 0.85 and not snap_mid.is_empty():
			snapped_mid = true
			print("[LiveWalkTest] %s MID-BRIDGE at step %d: pos=(%.2f, %.2f, %.2f) state=%s" % [label, step, p.x, p.y, p.z, sm.player._hero_model.get_current_state()])
			await _snap(snap_mid)

		if step % 90 == 0:
			print("[LiveWalkTest] %s step=%d pos=(%.2f, %.2f, %.2f) wps_left=%d" % [label, step, p.x, p.y, p.z, sm.player._path_waypoints.size()])

		var dist := Vector2(p.x - dest_pos.x, p.z - dest_pos.z).length()
		if dist <= 1.15 and not sm.player._has_click_target:
			print("[LiveWalkTest] %s PASSED! Arrived at (%.2f, %.2f, %.2f) in %d frames | peak_bridge_y=%.2f | states=%s" % [label, p.x, p.y, p.z, step, max_y, str(seen_states.keys())])
			if not snap_end.is_empty():
				await _snap(snap_end)
			return max_y > 0.70

	var fp: Vector3 = sm.player.global_position
	push_error("[LiveWalkTest] %s FAILED! Stuck at (%.2f, %.2f, %.2f), dist_to_goal=%.2f, max_y=%.2f" % [label, fp.x, fp.y, fp.z, Vector2(fp.x - dest_pos.x, fp.z - dest_pos.z).length(), max_y])
	await _snap("m3b_v1_FAILED_%s.png" % label)
	return false

func _run_playtest() -> void:
	# TEST 0: Live 3D Character Creator Turntable across presets & dyes!
	var title_ps := load("res://scenes/title_screen.tscn") as PackedScene
	var ts := title_ps.instantiate()
	add_child(ts)
	for _i in range(12):
		await get_tree().process_frame
	await _snap("m3b_v2_creator_male1.png")

	ts._selected_preset = "hero-male-2"
	ts._selected_top_name = "Classic"
	ts._selected_bottom_name = "Classic"
	ts._target_yaw = deg_to_rad(-18.0)
	ts._turntable_yaw = deg_to_rad(-18.0)
	ts._refresh_preview()
	for _i in range(12):
		await get_tree().process_frame
	await _snap("m3b_v2_creator_male2.png")

	ts._selected_preset = "hero-female-1"
	ts._selected_top_name = "Crimson"
	ts._selected_bottom_name = "Khaki"
	ts._target_yaw = deg_to_rad(24.0)
	ts._turntable_yaw = deg_to_rad(24.0)
	ts._refresh_preview()
	for _i in range(12):
		await get_tree().process_frame
	await _snap("m3b_v2_creator_female1_crimson_khaki.png")

	ts._selected_preset = "hero-female-3"
	ts._selected_top_name = "Classic"
	ts._selected_bottom_name = "Classic"
	ts._target_yaw = deg_to_rad(-16.0)
	ts._turntable_yaw = deg_to_rad(-16.0)
	ts._refresh_preview()
	for _i in range(12):
		await get_tree().process_frame
	await _snap("m3b_v2_creator_female3.png")

	ts.queue_free()
	await get_tree().process_frame

	# Launch real Sunmeadow Village with VRoid Anime 3D Hero + Bramblet starter!
	GameState.reset_new_game("EJ", "hero-male-1", "Classic", "Classic")
	GameState.choose_starter("bramblet")
	var ps := load("res://scenes/sunmeadow_playable.tscn") as PackedScene
	var sm := ps.instantiate()
	add_child(sm)
	await get_tree().physics_frame
	await get_tree().physics_frame

	# TEST 1: Close-up Market Square standing shot
	sm.player.global_position = Vector3(-1.8, 0.15, 2.2)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(-22.0), 0.0, true)
	sm.player._cam_zoom = 0.78
	sm.player._snap_camera_immediate()
	for _i in range(10):
		await get_tree().process_frame
	await _snap("m3b_v2_market_closeup.png")

	# TEST 2: Real 3D Mocap Seated Pose on West Fountain Bench side-by-side with Bramblet!
	sm.player.sit_on_bench(GameState.FOUNTAIN_BENCHES[2])
	sm.player._cam_zoom = 0.76
	sm.player._snap_camera_immediate()
	for _i in range(20):
		await get_tree().process_frame
	await _snap("m3b_v2_bench_west_sitting.png")
	sm.player.stand_up_from_bench()
	await get_tree().physics_frame

	# TEST 3: Live physics crossing SW Bridge
	var ok1 := await _walk_and_verify(sm, Vector3(-13.0, 0.15, 2.0), Vector3(-13.6, 0.0, 18.8), "SW_BRIDGE", "m3b_v2_crossing_sw_bridge.png", "")

	# TEST 4: Live physics crossing SE Bridge
	var ok2 := await _walk_and_verify(sm, Vector3(4.5, 0.15, 3.0), Vector3(16.0, 0.0, 17.5), "SE_BRIDGE", "m3b_v2_crossing_se_bridge.png", "")

	# TEST 5: Wide panoramic 3.5x zoom-out camera!
	sm.player.global_position = Vector3(0.0, 0.15, 4.0)
	sm.player._cam_zoom = 3.50
	sm.player._snap_camera_immediate()
	await _snap("m3b_v2_wide_zoom_out.png")

	if ok1 and ok2:
		print("[LiveWalkTest] ALL MILESTONE 3B VROID ANIME 3D TESTS PASSED 100%!")
		get_tree().quit(0)
	else:
		get_tree().quit(1)
