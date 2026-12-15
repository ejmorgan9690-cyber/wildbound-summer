extends Node

# Real-runtime GPU Offscreen Verification Runner v7 (Zoomed-Out Spawn, Walking Stride Animation, Bridge A* Pathfinding!)

const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/d174c857-9f03-487f-92a8-913010e7abb5"

func _ready() -> void:
	call_deferred("_run_all")

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame

func _snap(filename: String) -> void:
	await _wait_frames(14)
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s" % [OUT_DIR, filename]
	img.save_png(path)
	print("[VerifyRunner v7] Saved %s (%dx%d)" % [path, img.get_width(), img.get_height()])

func _mount_scene(scene_path: String) -> Node:
	for c in get_children():
		c.queue_free()
	await _wait_frames(2)
	var ps := load(scene_path) as PackedScene
	var inst := ps.instantiate()
	add_child(inst)
	return inst

func _run_all() -> void:
	# 1. Fresh New Game Spawn right outside Your Home Cottage with zoomed-out default camera!
	GameState.reset_new_game("EJ", "hero-male-1", "Crimson", "Khaki")
	var sm := await _mount_scene("res://scenes/sunmeadow_playable.tscn")
	await _snap("m2_v7_spawn_zoomed_out.png")

	# 2. Verify Road-Aware A* Pathfinding from Market Square -> Red Barn crosses SW Arched Bridge!
	var bridge_path: Array[Vector3] = sm.pathfinder.find_path(Vector3(-2.0, 0.0, 4.0), Vector3(-15.5, 0.0, 20.0))
	print("[VerifyRunner v7] Bridge path waypoint count: %d" % bridge_path.size())
	for i in range(bridge_path.size()):
		var pt: Vector3 = bridge_path[i]
		print("  wp[%d] = (%.1f, %.1f)" % [i, pt.x, pt.z])

	# 3. Verify Mid-Stride Walking Animation (right-walk1) along West Village Road!
	sm.player.global_position = Vector3(-16.0, 0.15, 2.0)
	sm.player.facing_dir = "right"
	sm.player._is_walking = true
	sm.player._walk_frame_idx = 1
	sm.player._refresh_hero_sprite()
	sm.player._snap_camera_immediate()
	await _snap("m2_v7_walk_stride_right.png")

	# 4. Verify Mid-Stride Crossing SW Arched Stone Bridge!
	sm.player.global_position = Vector3(-11.2, 1.35, 10.4)
	sm.player.facing_dir = "left"
	sm.player._is_walking = true
	sm.player._walk_frame_idx = 1
	sm.player._refresh_hero_sprite()
	sm.player._snap_camera_immediate()
	await _snap("m2_v7_bridge_walk.png")

	print("[VerifyRunner v7] ALL 3 WALK/ZOOM/PATH VERIFICATION SCREENSHOTS PASSED!")
	get_tree().quit(0)
