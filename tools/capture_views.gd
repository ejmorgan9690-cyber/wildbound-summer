extends SceneTree

# Captures overview + ALL 7 close-up inspection views of Sunmeadow Village so we inspect every corner up close!
var _shots := [
	["overview_concept1.png", Vector3(0.0, 38.0, 54.0), Vector3(0.0, -0.5, 2.5), 34.0],
	["plaza_closeup.png", Vector3(0.0, 15.0, 14.0), Vector3(0.0, 0.8, -5.5), 36.0],
	["bridges_river.png", Vector3(0.0, 14.0, 26.5), Vector3(0.0, 0.2, 9.0), 36.0],
	["farmlands.png", Vector3(-4.0, 16.5, 42.0), Vector3(-10.0, 0.2, 22.0), 36.0],
	["inspect_west_houses.png", Vector3(-24.0, 15.0, 16.0), Vector3(-24.0, 0.5, -4.5), 36.0],
	["inspect_east_houses.png", Vector3(26.0, 15.0, 16.0), Vector3(26.0, 0.5, -4.5), 36.0],
]
var _idx := -1
var _frames_wait := 0
var _cam: Camera3D
var _out_dir := ""

func _init() -> void:
	_out_dir = "C:/Users/ejmor/.gemini/antigravity/brain/d174c857-9f03-487f-92a8-913010e7abb5/scratch/summer_renders"
	DirAccess.make_dir_recursive_absolute(_out_dir)

	var packed := load("res://scenes/sunmeadow_village.tscn") as PackedScene
	if packed == null:
		push_error("[Capture] Failed to load res://scenes/sunmeadow_village.tscn")
		quit(1)
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	_cam = scene.get_node_or_null("Concept1OverviewCamera") as Camera3D
	if _cam == null:
		_cam = Camera3D.new()
		scene.add_child(_cam)
	_cam.current = true
	_idx = 0
	_apply_shot(0)
	_frames_wait = 6

func _apply_shot(i: int) -> void:
	var s: Array = _shots[i]
	_cam.fov = s[3]
	_cam.look_at_from_position(s[1], s[2], Vector3.UP)

func _process(_delta: float) -> bool:
	if _idx < 0:
		return true
	_frames_wait -= 1
	if _frames_wait > 0:
		return false

	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	var fname: String = _shots[_idx][0]
	var full_path := "%s/%s" % [_out_dir, fname]
	img.save_png(full_path)
	print("[Capture] Saved %s (%dx%d)" % [full_path, img.get_width(), img.get_height()])

	_idx += 1
	if _idx >= _shots.size():
		print("[Capture] All shots captured cleanly!")
		quit(0)
		return true

	_apply_shot(_idx)
	_frames_wait = 4
	return false
