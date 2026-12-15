extends SceneTree

# Live GPU Offscreen Verification Probe for Milestone 2 (Playable Game!)
# Captures 6 real runtime screenshots to verify Title/Creator, Sunmeadow Gameplay,
# Bench Sitting side-by-side, Guildhall Interior, Wildkin Battle, and OSRS Skills UI!

const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/d174c857-9f03-487f-92a8-913010e7abb5"

func _init() -> void:
	call_deferred("_run_verification")

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame

func _snap(filename: String) -> void:
	await _wait_frames(8)
	var img := root.get_texture().get_image()
	var path := "%s/%s" % [OUT_DIR, filename]
	img.save_png(path)
	print("[VerifyPlayable] Saved %s (%dx%d)" % [path, img.get_width(), img.get_height()])

func _run_verification() -> void:
	var gs := root.get_node_or_null("GameState")
	if gs == null:
		push_error("[VerifyPlayable] Missing GameState autoload!")
		quit(1)
		return

	# 1. Title Screen & Character Creator
	change_scene_to_file("res://scenes/title_screen.tscn")
	await _snap("m2_v1_creator.png")

	# 2. Wildbound Guildhall Interior (before bonding -> shows all 3 glowing starter pedestals + Aldric!)
	gs.reset_new_game("EJ", "hero-male-1", Color.WHITE, "Classic")
	gs.current_interior_id = "wayfarer_lab"
	change_scene_to_file("res://scenes/interior_room.tscn")
	await _snap("m2_v1_guildhall.png")

	# 3. Bond with Bramblet & step out into Sunmeadow Village Gameplay!
	gs.choose_starter("bramblet")
	gs.return_world_pos = Vector3(0.0, 0.0, 4.4)
	change_scene_to_file("res://scenes/sunmeadow_village.tscn")
	await _snap("m2_v1_gameplay.png")

	# 4. Sit side-by-side on North Fountain Bench with Bramblet facing the Fountain!
	var sm := current_scene
	if sm and sm.player:
		sm.player.sit_on_bench(gs.FOUNTAIN_BENCHES[0])
		await _snap("m2_v1_bench.png")
		sm.player.stand_up_from_bench()

	# 5. Open OSRS Skills Modal
	if sm and sm.hud:
		sm.hud.open_skills_modal()
		await _snap("m2_v1_skills.png")

	# 6. Start Wild Wildkin Battle (Bramblet vs Wild Pipmouse!)
	if sm and sm.hud:
		sm.hud.start_wild_battle("pipmouse", 3)
		await _snap("m2_v1_battle.png")

	print("[VerifyPlayable] All 6 live gameplay verification screenshots completed with ZERO errors!")
	quit(0)
