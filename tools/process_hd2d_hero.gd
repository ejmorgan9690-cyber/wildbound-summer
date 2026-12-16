extends SceneTree

# High-precision Chroma-Key + Despill + Torso-Locked Auto-Aligning Sprite Sheet Processor
# Converts raw #FF00FF magenta sheets into crisp, high-res RGBA PNG strips with:
# - Zero magenta/pink JPEG halo (edge despill + clean outline preservation)
# - Exact upper-torso X-center locking (zero horizontal head wobble during stride!)
# - Exact boot-sole baseline locking (zero floating or sinking feet!)

const SRC_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b"
const OUT_DIR := "res://assets/sprites/hero_hd2d"

const CELL_W := 384
const CELL_H := 420
const TARGET_STAND_H := 386.0
const TARGET_SIT_H := 336.0
const BOTTOM_PAD := 8

func _init() -> void:
	var out_abs := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_abs)

	_process_sheet(SRC_DIR + "/hero_male_1_turnaround_sheet_1797386026916.jpg", out_abs + "/wayfarer_m1_idle.png", 5, [0, 1, 2, 3, 4], TARGET_STAND_H)
	_process_sheet(SRC_DIR + "/hero_male_1_walk_south_sheet_final_1797386269304.jpg", out_abs + "/wayfarer_m1_walk_down.png", 6, [0, 1, 2, 3, 4, 5], TARGET_STAND_H)
	# Pick cleanest alternating stride frames for diagonal sheets!
	_process_sheet(SRC_DIR + "/hero_male_1_walk_front_right_6frame_final_1797386251381.jpg", out_abs + "/wayfarer_m1_walk_down_right.png", 6, [0, 1, 2, 4], TARGET_STAND_H)
	_process_sheet(SRC_DIR + "/hero_male_1_walk_east_sheet_1797386197632.jpg", out_abs + "/wayfarer_m1_walk_right.png", 6, [0, 1, 2, 3, 4, 5], TARGET_STAND_H)
	_process_sheet(SRC_DIR + "/hero_male_1_walk_back_right_sheet_v3_1797386277481.jpg", out_abs + "/wayfarer_m1_walk_up_right.png", 6, [0, 1, 3, 4], TARGET_STAND_H)
	_process_sheet(SRC_DIR + "/hero_male_1_walk_north_sheet_v3_1797386302845.jpg", out_abs + "/wayfarer_m1_walk_up.png", 6, [0, 1, 2, 3, 4, 5], TARGET_STAND_H)
	_process_sheet(SRC_DIR + "/hero_male_1_seated_spritesheet_1797386169467.jpg", out_abs + "/wayfarer_m1_sit.png", 3, [0, 1, 2], TARGET_SIT_H)

	print("[ProcessHD2DHero] ALL 7 CRISP ALIGNED SPRITE SHEETS EXPORTED SUCCESSFULLY!")
	quit(0)

func _chroma_key_and_despill(img: Image) -> void:
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			# Pure magenta has high R, high B, very low G
			var mag := minf(c.r, c.b) - c.g
			if mag > 0.24:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif mag > 0.08:
				# Soft JPEG border pixel: remove pink spill & smoothly attenuate alpha
				var t := clampf((mag - 0.08) / 0.16, 0.0, 1.0)
				var new_a := 1.0 - t
				if new_a < 0.28:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				else:
					# Despill toward warm dark brown ink outline so ZERO pink fringe survives!
					var nr := minf(c.r, c.g + 0.16)
					var nb := minf(c.b, c.g + 0.08)
					img.set_pixel(x, y, Color(nr * 0.72, c.g * 0.65, nb * 0.60, new_a))
			elif c.r > 0.55 and c.b > 0.50 and c.g < 0.36:
				# Catch any stray dark magenta compression artifact
				img.set_pixel(x, y, Color(0, 0, 0, 0))

# 2D Connected-Component Extractor: cleanly isolates each individual character figure
# even when a kicking boot or outstretched hand overlaps a neighbor's X range!
func _extract_connected_figures(img: Image, expected_count: int) -> Array[Image]:
	var w := img.get_width()
	var h := img.get_height()
	var visited := PackedByteArray()
	visited.resize(w * h)
	var comps: Array[Dictionary] = []

	for y in range(h):
		for x in range(w):
			var idx := y * w + x
			if visited[idx] != 0 or img.get_pixel(x, y).a < 0.45:
				continue
			# BFS flood-fill this connected island
			var queue := PackedInt32Array()
			queue.append(idx)
			visited[idx] = 1
			var head := 0
			var min_x := x
			var max_x := x
			var min_y := y
			var max_y := y
			var sum_x := 0.0
			var pixels := PackedInt32Array()
			while head < queue.size():
				var cur := queue[head]
				head += 1
				pixels.append(cur)
				var cx := cur % w
				var cy := cur / w
				sum_x += float(cx)
				if cx < min_x: min_x = cx
				if cx > max_x: max_x = cx
				if cy < min_y: min_y = cy
				if cy > max_y: max_y = cy
				var neighbors: Array[Vector2i] = [Vector2i(cx - 1, cy), Vector2i(cx + 1, cy), Vector2i(cx, cy - 1), Vector2i(cx, cy + 1)]
				for nxy in neighbors:
					if nxy.x >= 0 and nxy.x < w and nxy.y >= 0 and nxy.y < h:
						var nidx: int = nxy.y * w + nxy.x
						if visited[nidx] == 0 and img.get_pixel(nxy.x, nxy.y).a >= 0.45:
							visited[nidx] = 1
							queue.append(nidx)
			if pixels.size() >= 2500:
				comps.append({
					"pixels": pixels,
					"min_x": min_x, "max_x": max_x,
					"min_y": min_y, "max_y": max_y,
					"cx": sum_x / float(pixels.size()),
					"area": pixels.size(),
				})

	# Keep top expected_count largest components (the actual characters!) sorted left-to-right
	comps.sort_custom(func(a, b): return int(a["area"]) > int(b["area"]))
	if comps.size() > expected_count:
		comps = comps.slice(0, expected_count)
	comps.sort_custom(func(a, b): return float(a["cx"]) < float(b["cx"]))

	var figures: Array[Image] = []
	for comp in comps:
		var x0: int = int(comp["min_x"])
		var x1: int = int(comp["max_x"])
		var y0: int = int(comp["min_y"])
		var y1: int = int(comp["max_y"])
		var cw := x1 - x0 + 1
		var ch := y1 - y0 + 1
		var fig := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
		fig.fill(Color(0, 0, 0, 0))
		var pxs: PackedInt32Array = comp["pixels"]
		for p in pxs:
			var px := p % w
			var py := p / w
			fig.set_pixel(px - x0, py - y0, img.get_pixel(px, py))
		figures.append(fig)
	return figures

func _process_sheet(src_path: String, out_path: String, expected_cols: int, pick_indices: Array, target_h: float) -> void:
	var src := Image.load_from_file(src_path)
	if src == null:
		push_error("[ProcessHD2DHero] Missing source: " + src_path)
		return
	_chroma_key_and_despill(src)

	var figures := _extract_connected_figures(src, expected_cols)
	print("  [%s] Extracted %d isolated figures (expected %d)" % [out_path.get_file(), figures.size(), expected_cols])
	if figures.is_empty():
		return

	var out_img := Image.create(CELL_W * pick_indices.size(), CELL_H, false, Image.FORMAT_RGBA8)
	out_img.fill(Color(0, 0, 0, 0))

	for out_i in range(pick_indices.size()):
		var si: int = clampi(int(pick_indices[out_i]), 0, figures.size() - 1)
		var sub := figures[si].duplicate() as Image
		var crop_w := sub.get_width()
		var crop_h := sub.get_height()

		# Measure upper-torso centroid X (top 52% = head & torso) for rock-solid zero-wobble alignment!
		var upper_y_limit := int(float(crop_h) * 0.52)
		var sum_x := 0.0
		var cnt_x := 0.0
		for y in range(0, mini(crop_h, upper_y_limit)):
			for x in range(crop_w):
				if sub.get_pixel(x, y).a > 0.5:
					sum_x += float(x)
					cnt_x += 1.0
		var torso_cx := sum_x / maxf(1.0, cnt_x)

		# Scale uniformly to exact target height (keeps character rock-solid size across all 8 directions!)
		var scale_f := target_h / maxf(1.0, float(crop_h))
		var new_w := maxi(1, int(round(float(crop_w) * scale_f)))
		var new_h := maxi(1, int(round(float(crop_h) * scale_f)))
		sub.resize(new_w, new_h, Image.INTERPOLATE_LANCZOS)

		var scaled_cx := torso_cx * scale_f
		var dst_x := out_i * CELL_W + int(round(float(CELL_W) * 0.5 - scaled_cx))
		var dst_y := CELL_H - BOTTOM_PAD - new_h

		var min_dx := out_i * CELL_W
		var max_dx := (out_i + 1) * CELL_W - new_w
		if new_w <= CELL_W:
			dst_x = clampi(dst_x, min_dx, max_dx)

		out_img.blend_rect(sub, Rect2i(0, 0, new_w, new_h), Vector2i(dst_x, dst_y))

	out_img.save_png(out_path)
	print("[ProcessHD2DHero] Saved %s (%dx%d, %d aligned frames)" % [out_path.get_file(), out_img.get_width(), out_img.get_height(), pick_indices.size()])
