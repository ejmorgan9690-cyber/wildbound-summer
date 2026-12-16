extends SceneTree

# Packs crisp chroma-keyed, despilled, baseline-locked sprite sheets for:
# - 4 Natural Ground Scatter Foliage/Debris Props (weed tuft, fallen branch, mossy stones, wildflowers)
# - 3 Animated 4-Frame Pasture Animal Walk Sheets (Cow, Horse, Chicken)
# - 4 Animated 3x4 Roaming Villager Walk Sheets (Scout Lena, Apprentice Leo, Keeper Orin, Farmhand Milo)

const ART_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b"

func _init() -> void:
	# 1. Ground Scatter Props (4 isolated items)
	_slice_individual_row(
		ART_DIR + "/ground_scatter_sheet_1797398204995.jpg",
		[
			"res://assets/sprites/prop-weed-tuft.png",
			"res://assets/sprites/prop-fallen-branch.png",
			"res://assets/sprites/prop-mossy-stones.png",
			"res://assets/sprites/prop-wildflowers.png",
		],
		[0.0, 0.25, 0.50, 0.76, 1.0],
		280
	)

	# 2. Animated 4-Frame Animal Walk Sheets (aligned to exact hoof/foot baseline & center!)
	_pack_grid_sheet(ART_DIR + "/cow_walk_4frame_sheet_1797398287518.jpg", "res://assets/sprites/prop-cow-walk-sheet.png", 4, 1, 340, 260, [])
	_pack_grid_sheet(ART_DIR + "/horse_walk_4frame_sheet_1797398218791.jpg", "res://assets/sprites/prop-horse-walk-sheet.png", 4, 1, 340, 280, [])
	_pack_grid_sheet(ART_DIR + "/chicken_walk_4frame_sheet_1797398335866.jpg", "res://assets/sprites/prop-chicken-walk-sheet.png", 4, 1, 240, 220, [])

	# 3. Animated 3x4 Roaming Villager Walk Sheets (Row 0 = Down, Row 1 = Right, Row 2 = Up)
	_pack_grid_sheet(ART_DIR + "/npc_walk_scout_lena_1797398298375.jpg", "res://assets/sprites/npc_hd2d/walk-scout-lena.png", 4, 3, 256, 320, [])
	# Leo Row 1 cols 2 & 3 generated facing left -> flip horizontally so all 4 side frames face RIGHT!
	_pack_grid_sheet(ART_DIR + "/npc_walk_apprentice_leo_1797398271401.jpg", "res://assets/sprites/npc_hd2d/walk-apprentice-leo.png", 4, 3, 256, 320, [Vector2i(2, 1), Vector2i(3, 1)])
	_pack_grid_sheet(ART_DIR + "/npc_walk_keeper_orin_1797398303008.jpg", "res://assets/sprites/npc_hd2d/walk-keeper-orin.png", 4, 3, 256, 320, [])
	_pack_grid_sheet(ART_DIR + "/npc_walk_farmhand_milo_1797398326661.jpg", "res://assets/sprites/npc_hd2d/walk-farmhand-milo.png", 4, 3, 256, 320, [])

	print("[ProcessLivingSprites] ALL ground scatter, animal walk cycles & villager walk sheets packed cleanly!")
	quit(0)

func _is_magenta_bg(c: Color) -> bool:
	var mag_score := (c.r + c.b) * 0.5 - c.g
	return mag_score > 0.24 and c.r > 0.42 and c.b > 0.42

func _clean_chroma(sub: Image) -> void:
	var rw := sub.get_width()
	var sh := sub.get_height()
	for y in range(sh):
		for x in range(rw):
			if _is_magenta_bg(sub.get_pixel(x, y)):
				sub.set_pixel(x, y, Color(0, 0, 0, 0))
	var mask := PackedByteArray()
	mask.resize(rw * sh)
	for y in range(sh):
		for x in range(rw):
			mask[y * rw + x] = 1 if sub.get_pixel(x, y).a > 0.5 else 0
	for y in range(sh):
		for x in range(rw):
			if mask[y * rw + x] == 0:
				continue
			var near_bg := false
			for dy in range(-2, 3):
				var ny := y + dy
				if ny < 0 or ny >= sh:
					near_bg = true; break
				for dx in range(-2, 3):
					var nx := x + dx
					if nx < 0 or nx >= rw or mask[ny * rw + nx] == 0:
						near_bg = true; break
				if near_bg: break
			if near_bg:
				var c := sub.get_pixel(x, y)
				var mt := minf(c.r, c.b) - c.g
				if mt > 0.14:
					sub.set_pixel(x, y, Color(0, 0, 0, 0))
				elif mt > 0.02:
					var lum := clampf(c.r * 0.28 + c.g * 0.58 + c.b * 0.14, 0.08, 0.65)
					sub.set_pixel(x, y, Color(lum * 0.82, lum * 0.64, lum * 0.48, 1.0))

func _bbox_and_torso_cx(img: Image) -> Dictionary:
	var w := img.get_width()
	var h := img.get_height()
	var min_x := w; var max_x := -1; var min_y := h; var max_y := -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.5:
				if x < min_x: min_x = x
				if x > max_x: max_x = x
				if y < min_y: min_y = y
				if y > max_y: max_y = y
	if max_x < min_x:
		return {"valid": false}
	var bh := max_y - min_y + 1
	var top_limit := min_y + int(round(float(bh) * 0.55))
	var sx := 0.0; var cnt := 0
	for y in range(min_y, mini(h, top_limit)):
		for x in range(min_x, max_x + 1):
			if img.get_pixel(x, y).a > 0.5:
				sx += float(x)
				cnt += 1
	var cx := (sx / float(cnt)) if cnt > 0 else float(min_x + max_x) * 0.5
	return {"valid": true, "min_x": min_x, "max_x": max_x, "min_y": min_y, "max_y": max_y, "cx": cx}

func _slice_individual_row(src_path: String, out_paths: Array, cuts: Array, max_dim: int) -> void:
	var src := Image.load_from_file(src_path)
	if src == null:
		push_error("[ProcessLivingSprites] Failed to load %s" % src_path)
		return
	src.convert(Image.FORMAT_RGBA8)
	var sw := src.get_width(); var sh := src.get_height()
	for i in range(out_paths.size()):
		var x0 := clampi(int(round(float(cuts[i]) * float(sw))), 0, sw - 1)
		var x1 := clampi(int(round(float(cuts[i + 1]) * float(sw))), x0 + 1, sw)
		var sub := Image.create(x1 - x0, sh, false, Image.FORMAT_RGBA8)
		sub.blit_rect(src, Rect2i(x0, 0, x1 - x0, sh), Vector2i.ZERO)
		_clean_chroma(sub)
		var bb := _bbox_and_torso_cx(sub)
		if not bool(bb["valid"]): continue
		var cw := int(bb["max_x"]) - int(bb["min_x"]) + 1
		var ch := int(bb["max_y"]) - int(bb["min_y"]) + 1
		var out := Image.create(cw + 12, ch + 10, false, Image.FORMAT_RGBA8)
		out.blit_rect(sub, Rect2i(int(bb["min_x"]), int(bb["min_y"]), cw, ch), Vector2i(6, 6))
		var longest := maxi(out.get_width(), out.get_height())
		if longest > max_dim:
			var sc := float(max_dim) / float(longest)
			out.resize(maxi(16, int(round(float(out.get_width()) * sc))), maxi(16, int(round(float(out.get_height()) * sc))), Image.INTERPOLATE_LANCZOS)
		out.save_png(ProjectSettings.globalize_path(str(out_paths[i])))
		print("[ProcessLivingSprites] Saved %s (%dx%d)" % [str(out_paths[i]), out.get_width(), out.get_height()])

func _pack_grid_sheet(src_path: String, dst_res: String, cols: int, rows: int, cell_w: int, cell_h: int, flip_cells: Array) -> void:
	var src := Image.load_from_file(src_path)
	if src == null:
		push_error("[ProcessLivingSprites] Failed to load %s" % src_path)
		return
	src.convert(Image.FORMAT_RGBA8)
	var sw := src.get_width(); var sh := src.get_height()
	var slot_w := float(sw) / float(cols)
	var slot_h := float(sh) / float(rows)

	var atlas := Image.create(cols * cell_w, rows * cell_h, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))

	# First measure average sprite height across all cells so every frame has 100% uniform scale!
	var cells_data: Array = []
	var max_src_h := 1.0
	var max_src_w := 1.0
	for r in range(rows):
		for c in range(cols):
			var x0 := clampi(int(floor(float(c) * slot_w)), 0, sw - 1)
			var y0 := clampi(int(floor(float(r) * slot_h)), 0, sh - 1)
			var x1 := clampi(int(ceil(float(c + 1) * slot_w)), x0 + 1, sw)
			var y1 := clampi(int(ceil(float(r + 1) * slot_h)), y0 + 1, sh)
			var sub := Image.create(x1 - x0, y1 - y0, false, Image.FORMAT_RGBA8)
			sub.blit_rect(src, Rect2i(x0, y0, x1 - x0, y1 - y0), Vector2i.ZERO)
			_clean_chroma(sub)
			if Vector2i(c, r) in flip_cells:
				sub.flip_x()
			var bb := _bbox_and_torso_cx(sub)
			if bool(bb["valid"]):
				var bw := float(int(bb["max_x"]) - int(bb["min_x"]) + 1)
				var bh := float(int(bb["max_y"]) - int(bb["min_y"]) + 1)
				if bh > max_src_h: max_src_h = bh
				if bw > max_src_w: max_src_w = bw
			cells_data.append({"r": r, "c": c, "img": sub, "bb": bb})

	var target_h := float(cell_h) * 0.90
	var target_w := float(cell_w) * 0.90
	var uni_scale := minf(target_h / max_src_h, target_w / max_src_w)

	for cd in cells_data:
		var bb: Dictionary = cd["bb"]
		if not bool(bb["valid"]): continue
		var sub: Image = cd["img"]
		var min_x := int(bb["min_x"]); var max_x := int(bb["max_x"])
		var min_y := int(bb["min_y"]); var max_y := int(bb["max_y"])
		var bw := max_x - min_x + 1; var bh := max_y - min_y + 1
		var crop := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
		crop.blit_rect(sub, Rect2i(min_x, min_y, bw, bh), Vector2i.ZERO)
		var nw := maxi(8, int(round(float(bw) * uni_scale)))
		var nh := maxi(8, int(round(float(bh) * uni_scale)))
		crop.resize(nw, nh, Image.INTERPOLATE_LANCZOS)

		var rel_cx := (float(bb["cx"]) - float(min_x)) * uni_scale
		var dst_x := int(cd["c"]) * cell_w + int(round(float(cell_w) * 0.5 - rel_cx))
		var dst_y := int(cd["r"]) * cell_h + (cell_h - 4 - nh)
		dst_x = clampi(dst_x, int(cd["c"]) * cell_w, (int(cd["c"]) + 1) * cell_w - nw)
		dst_y = clampi(dst_y, int(cd["r"]) * cell_h, (int(cd["r"]) + 1) * cell_h - nh)
		atlas.blit_rect(crop, Rect2i(0, 0, nw, nh), Vector2i(dst_x, dst_y))

	atlas.save_png(ProjectSettings.globalize_path(dst_res))
	print("[ProcessLivingSprites] Packed atlas %s (%dx%d, %dx%d cells)" % [dst_res, atlas.get_width(), atlas.get_height(), cols, rows])
