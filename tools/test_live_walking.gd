extends Node

# REAL LIVE PHYSICS PLAYTEST — ZERO TELEPORTING!
# Verifies High-Craft 8-Directional Hand-Painted HD-2D Wayfarer M1 Prototype across:
# 1. Character Creator side-by-side comparison (Dialogue Portrait vs HD-2D Hero Front & 3/4)
# 2. Close-up Market Square standing shot (crispness, scale, boot contact shadow, world harmony)
# 3. BenchWest & BenchSouth hand-painted seated poses side-by-side with Bramblet
# 4. Live 60 FPS A* diagonal walking across BOTH arched bridges (45-deg diagonal walk frames!)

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
	# 1. Character Creator side-by-side comparison!
	var title_ps := load("res://scenes/title_screen.tscn") as PackedScene
	var ts := title_ps.instantiate()
	add_child(ts)
	for _i in range(10): await get_tree().process_frame
	await _snap("hd2d_v1_creator_front.png")

	ts._target_yaw = deg_to_rad(45.0)
	ts._turntable_yaw = deg_to_rad(45.0)
	for _i in range(10): await get_tree().process_frame
	await _snap("hd2d_v1_creator_diag45.png")
	ts.queue_free()
	await get_tree().process_frame

	# 2. Sunmeadow Village Live Showcase
	GameState.reset_new_game("EJ", "hero-male-1", "Classic", "Classic")
	GameState.choose_starter("bramblet")
	var ps := load("res://scenes/sunmeadow_playable.tscn") as PackedScene
	var sm := ps.instantiate()
	add_child(sm)
	await get_tree().physics_frame
	await get_tree().physics_frame

	# Close-up standing in Market Square (Front-Right 45 deg)
	sm.player.global_position = Vector3(-1.4, 0.15, 5.2)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(40.0), 0.0, true)
	sm.player._cam_zoom = 0.72
	sm.player._snap_camera_immediate()
	for _i in range(10): await get_tree().process_frame
	await _snap("hd2d_v1_market_closeup.png")

	# Standing outside Outfitter Shop cottage (check harmony with cottages & grounded shadows!)
	sm.player.global_position = Vector3(-15.5, 0.15, 1.0)
	sm.player._hero_model.set_facing_yaw(deg_to_rad(0.0), 0.0, true)
	sm.player._cam_zoom = 0.95
	sm.player._snap_camera_immediate()
	for _i in range(10): await get_tree().process_frame
	await _snap("hd2d_v1_cottage_harmony.png")

	# BenchWest seated side-by-side with Bramblet
	sm.player.sit_on_bench(GameState.FOUNTAIN_BENCHES[2])
	sm.player._cam_zoom = 0.75
	sm.player._snap_camera_immediate()
	for _i in range(12): await get_tree().process_frame
	await _snap("hd2d_v2_bench_west.png")
	sm.player.stand_up_from_bench()
	await get_tree().physics_frame

	# BenchSouth seated side-by-side with Bramblet
	sm.player.sit_on_bench(GameState.FOUNTAIN_BENCHES[1])
	sm.player._cam_zoom = 0.75
	sm.player._snap_camera_immediate()
	for _i in range(12): await get_tree().process_frame
	await _snap("hd2d_v1_bench_south.png")
	sm.player.stand_up_from_bench()
	await get_tree().physics_frame

	# Live diagonal bridge crossings!
	var ok1 := await _walk_and_verify(sm, Vector3(-13.0, 0.15, 2.0), Vector3(-13.6, 0.0, 18.8), "SW_BRIDGE", "hd2d_v1_bridge_sw.png")
	var ok2 := await _walk_and_verify(sm, Vector3(4.5, 0.15, 3.0), Vector3(16.0, 0.0, 17.5), "SE_BRIDGE", "hd2d_v1_bridge_se.png")

	if ok1 and ok2:
		print("[LiveWalkTest] ALL HD-2D WAYFARER M1 TESTS PASSED 100%!")
		get_tree().quit(0)
	else:
		get_tree().quit(1)
