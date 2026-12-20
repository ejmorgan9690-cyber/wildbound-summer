extends SceneTree

# Reusable diagnostic tool: renders an annotated top-down map of any route's real splat roads
# overlaid with every spawned trail lamp (yellow dots) and every NPC patrol polyline (cyan/white)
# so road-edge placement and road-centerline NPC walking can always be visually verified with 100% accuracy.

const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b/scratch"

func _initialize() -> void:
	call_deferred("_run")

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame

func _draw_dot(img: Image, cx: int, cy: int, rad: int, col: Color) -> void:
	for dy in range(-rad, rad + 1):
		for dx in range(-rad, rad + 1):
			if dx * dx + dy * dy <= rad * rad:
				var px := clampi(cx + dx, 0, img.get_width() - 1)
				var py := clampi(cy + dy, 0, img.get_height() - 1)
				img.set_pixel(px, py, col)

func _draw_line(img: Image, a: Vector2i, b: Vector2i, col: Color) -> void:
	var steps := maxi(1, int(Vector2(a).distance_to(Vector2(b)) * 2.0))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var x := int(roundf(lerpf(float(a.x), float(b.x), t)))
		var y := int(roundf(lerpf(float(a.y), float(b.y), t)))
		_draw_dot(img, x, y, 1, col)

func _export_overlay(zone_node: Node3D, splat_img: Image, wmin: Vector2, wsize: Vector2, out_name: String) -> void:
	if splat_img == null:
		return
	var img := splat_img.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	# Convert splat RGB into human-readable green grass / brown dirt / grey cobble / blue bank
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			var grass := Color(0.22, 0.48, 0.20, 1.0)
			var col := grass.lerp(Color(0.55, 0.36, 0.18, 1.0), clampf(c.g, 0.0, 1.0))
			col = col.lerp(Color(0.60, 0.60, 0.58, 1.0), clampf(c.r, 0.0, 1.0))
			col = col.lerp(Color(0.18, 0.42, 0.68, 1.0), clampf(c.b, 0.0, 1.0))
			img.set_pixel(x, y, col)

	# Draw NPC patrol polylines in bright cyan + dots in white
	var agents: Array = zone_node._npc_agents
	for ag in agents:
		var wps: Array = ag.get("waypoints", [])
		for i in range(wps.size()):
			var p: Vector2 = wps[i]
			var px := int((p.x - wmin.x) / wsize.x * float(w))
			var py := int((p.y - wmin.y) / wsize.y * float(h))
			if i > 0:
				var prev: Vector2 = wps[i - 1]
				var ax := int((prev.x - wmin.x) / wsize.x * float(w))
				var ay := int((prev.y - wmin.y) / wsize.y * float(h))
				_draw_line(img, Vector2i(ax, ay), Vector2i(px, py), Color(0.1, 0.95, 1.0, 1.0))
			_draw_dot(img, px, py, 2, Color(1.0, 1.0, 1.0, 1.0))

	# Draw every trail lamp in bright yellow with black outline + verify road_weight == 0!
	var props := zone_node.get_node_or_null("VillageProps")
	if props != null:
		for ch in props.get_children():
			if "Lamp" in str(ch.name):
				var p3: Vector3 = (ch as Node3D).position
				var rw: float = zone_node._sample_splat_road_strength(splat_img, Vector2(p3.x, p3.z), wmin, wsize)
				print("  LAMP %-18s pos=(%.2f, %.2f) road_w=%.3f" % [str(ch.name), p3.x, p3.z, rw])
				var lx := int((p3.x - wmin.x) / wsize.x * float(w))
				var ly := int((p3.z - wmin.y) / wsize.y * float(h))
				_draw_dot(img, lx, ly, 5, Color(0.0, 0.0, 0.0, 1.0))
				_draw_dot(img, lx, ly, 3, Color(1.0, 0.95, 0.1, 1.0))

	img.save_png("%s/%s" % [OUT_DIR, out_name])
	print("SAVED_OVERLAY: %s" % out_name)

func _run() -> void:
	var gs := root.get_node_or_null("/root/GameState")
	gs.suppress_saving = true
	gs.flags["seen_prologue_cutscene"] = true
	gs.set_time_phase_manual("day")
	gs.weather = "clear"

	# 1. Route 2: export road/lamp/NPC overlay AND GPU screenshot at Bridge North + North Spur!
	print("--- ROUTE 2 ---")
	gs.return_world_pos = Vector3(8.5, 0.0, -5.0)
	var r2 := (load("res://scenes/route2_willowmist_riverway.tscn") as PackedScene).instantiate()
	root.add_child(r2)
	await _wait_frames(18)
	_export_overlay(r2, r2._r2_splat_img, r2.R2_WORLD_MIN, r2.R2_WORLD_SIZE, "verify_road_map_r2.png")

	# Position Galen on his North Spur waypoint (~z=-10) so we visually see him walking dead-center!
	for ag in r2._npc_agents:
		if str(ag.get("id", "")) == "wayfarer_galen":
			var wps: Array = ag["waypoints"]
			var mid_wp: Vector2 = wps[mini(wps.size() - 1, int(wps.size() * 0.52))]
			var nd := ag["node"] as Node3D
			nd.position = Vector3(mid_wp.x, r2._sample_ground_y(mid_wp.x, mid_wp.y), mid_wp.y)
			print("  GALEN R2 placed at snapped mid waypoint: (%.2f, %.2f)" % [mid_wp.x, mid_wp.y])
	if r2.player != null:
		r2.player.global_position = Vector3(8.0, r2._sample_ground_y(8.0, -4.5), -4.5)
	await _wait_frames(8)
	var shot := root.get_viewport().get_texture().get_image()
	shot.save_png("%s/verify_r2_lamp_and_galen_center.png" % OUT_DIR)
	print("SAVED: verify_r2_lamp_and_galen_center.png")
	r2.queue_free()
	await _wait_frames(6)

	# 2. Route 3: export road/lamp/NPC overlay!
	print("--- ROUTE 3 ---")
	gs.return_world_pos = Vector3(2.0, 0.0, -3.0)
	var r3 := (load("res://scenes/route3_amberleaf_foothills.tscn") as PackedScene).instantiate()
	root.add_child(r3)
	await _wait_frames(18)
	_export_overlay(r3, r3._r3_splat_img, r3.R3_WORLD_MIN, r3.R3_WORLD_SIZE, "verify_road_map_r3.png")
	r3.queue_free()
	await _wait_frames(4)

	print("ROAD_AUDIT_COMPLETE!")
	quit(0)
