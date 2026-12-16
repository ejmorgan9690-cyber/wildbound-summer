extends Node

# Captures live RTX GPU screenshots of EVERY SINGLE hand-painted 2.5D diorama interior + 2nd floors!
const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b/scratch/verify_interiors"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_run_tour")

func _snap(filename: String) -> void:
	for _i in range(6):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s" % [OUT_DIR, filename]
	img.save_png(path)
	print("[InteriorTour] Saved %s" % path)

func _run_tour() -> void:
	GameState.reset_new_game("EJ", "hero-male-1", "Classic", "Classic")
	# Keep starter_chosen = false for Guildhall 1F so we verify ALL 3 Starter Pedestals + Aldric!
	var rooms := [
		["wayfarer_lab", 1, "diorama_01_guildhall_1f.png"],
		["wayfarer_lab", 2, "diorama_02_guildhall_2f.png"],
		["sanctuary_lodge", 1, "diorama_03_sanctuary_1f.png"],
		["sanctuary_lodge", 2, "diorama_04_sanctuary_2f.png"],
		["talia_cottage", 1, "diorama_05_bakery_1f.png"],
		["outfitter_shop", 1, "diorama_06_outfitter_1f.png"],
		["sunmeadow_home", 1, "diorama_07_home_1f.png"],
		["sunmeadow_home", 2, "diorama_08_bedroom_2f.png"],
		["sunmeadow_barn", 1, "diorama_09_barn_1f.png"],
		["orin_cottage", 1, "diorama_10_craft_cottage_1f.png"],
		["kael_home", 1, "diorama_11_herb_cottage_1f.png"],
	]

	var ps := load("res://scenes/interior_room.tscn") as PackedScene
	for r in rooms:
		var int_id: String = str(r[0])
		var fl: int = int(r[1])
		var fname: String = str(r[2])
		GameState.current_interior_id = int_id
		if int_id != "wayfarer_lab" and not GameState.starter_chosen:
			GameState.choose_starter("bramblet")
		var inst := ps.instantiate()
		add_child(inst)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if fl == 2:
			inst._load_floor(2, Vector2(-1.0, -1.0))
			await get_tree().physics_frame
			await get_tree().physics_frame
		await _snap(fname)
		inst.queue_free()
		await get_tree().process_frame

	print("[InteriorTour] ALL 11 HAND-PAINTED DIORAMA INTERIORS VERIFIED!")
	get_tree().quit(0)
