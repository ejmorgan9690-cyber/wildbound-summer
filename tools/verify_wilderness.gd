extends Node

# GPU Wilderness Showcase & Encounter Verification
const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b/scratch/verify_wild"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_run")

func _snap(fname: String) -> void:
	for _i in range(8):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s" % [OUT_DIR, fname])
	print("[WildVerify] Saved %s" % fname)

func _run() -> void:
	GameState.reset_new_game("EJ", "hero-male-1", "Classic", "Classic")
	GameState.flags["seen_prologue_cutscene"] = true
	GameState.choose_starter("bramblet")
	GameState.time_of_day = "day"

	var ps := load("res://scenes/sunmeadow_playable.tscn") as PackedScene
	var sm := ps.instantiate()
	add_child(sm)
	for _i in range(6): await get_tree().physics_frame
	# Close any intro cutscene overlay if triggered
	for ch in sm.get_children():
		if "Cutscene" in ch.name:
			ch.queue_free()
	for _i in range(6): await get_tree().physics_frame

	# 1. Exact Match to User's Screenshot (North Hills + Village Wide Shot!)
	sm.player.global_position = Vector3(0.0, sm._sample_ground_y(0.0, -18.5) + 0.15, -18.5)
	sm.player._cam_zoom = 2.35
	sm.player._snap_camera_immediate()
	await _snap("wild_01_north_hills_overview.png")
	var on_road_in_grass: bool = sm.player.in_tall_grass
	print("[WildVerify] On North Road in_tall_grass=%s (expected false)" % str(on_road_in_grass))

	# 2. Close-up NW Rolling Hillside Wilderness (step RIGHT into tall grass — verify in_tall_grass == true!)
	sm.player.global_position = Vector3(-10.5, sm._sample_ground_y(-10.5, -30.5) + 0.15, -30.5)
	sm.player._cam_zoom = 1.45
	sm.player._snap_camera_immediate()
	for _i in range(10): await get_tree().physics_frame
	await _snap("wild_02_nw_hills_closeup.png")
	var in_nw_grass: bool = sm.player.in_tall_grass
	print("[WildVerify] In NW Hilltop Tall Grass in_tall_grass=%s (expected true) | total_tufts=%d" % [str(in_nw_grass), sm._tall_grass_tufts.size()])

	# 3. Close-up NE Hilltop & Birch/Pine/Outcrop Grove
	sm.player.global_position = Vector3(14.5, sm._sample_ground_y(14.5, -31.5) + 0.15, -31.5)
	sm.player._cam_zoom = 1.55
	sm.player._snap_camera_immediate()
	await _snap("wild_03_ne_hills_closeup.png")

	# 4. West & East Village Perimeter Wilds
	sm.player.global_position = Vector3(-34.5, 0.15, -12.5)
	sm.player._cam_zoom = 1.55
	sm.player._snap_camera_immediate()
	await _snap("wild_04_west_perimeter_wilds.png")

	sm.player.global_position = Vector3(34.5, 0.15, 22.0)
	sm.player._cam_zoom = 1.55
	sm.player._snap_camera_immediate()
	await _snap("wild_05_se_perimeter_wilds.png")

	if (not on_road_in_grass) and in_nw_grass:
		print("[WildVerify] WILDERNESS VERIFICATION PASSED 100%!")
		get_tree().quit(0)
	else:
		push_error("[WildVerify] FAILED grass zone check: road=%s nw=%s" % [str(on_road_in_grass), str(in_nw_grass)])
		get_tree().quit(1)
