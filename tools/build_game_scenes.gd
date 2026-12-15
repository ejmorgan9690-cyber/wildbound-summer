extends SceneTree

# Builds res://scenes/title_screen.tscn and res://scenes/interior_room.tscn headlessly.

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://scenes"))

	# 1. Title Screen & Character Creator scene
	var ts := Control.new()
	ts.name = "TitleScreen"
	ts.set_script(load("res://scripts/title_screen.gd"))
	var ts_pack := PackedScene.new()
	ts_pack.pack(ts)
	ResourceSaver.save(ts_pack, "res://scenes/title_screen.tscn")
	ts.free()

	# 2. Interior Room scene (serves all 11 enterable Sunmeadow Village buildings)
	var ir := Node3D.new()
	ir.name = "InteriorRoom"
	ir.set_script(load("res://scripts/interior_controller.gd"))
	var ir_pack := PackedScene.new()
	ir_pack.pack(ir)
	ResourceSaver.save(ir_pack, "res://scenes/interior_room.tscn")
	ir.free()

	print("[BuildGameScenes] Built title_screen.tscn and interior_room.tscn cleanly!")
	quit(0)
