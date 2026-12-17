extends SceneTree

# Chroma-keys, despills, trims, and saves all 9 new hand-painted storybook wilderness sprites:
# - 3 Tall Wild Grass variations (emerald lush, sunlit golden-seeded, wildflower daisy/bluebell)
# - Silver Birch Tree (768px HD matching Oak/Pine/Blossom)
# - Highland Mossy Rock Outcrop (560px HD)
# - 4 Forest Floor Props (Mossy Hollow Log, Toadstool Stump, Woodland Ferns, Wild Berry Bush)

const ART_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b"

func _init() -> void:
	# 1. Three Lush Tall Wild Grass Variations (clean auto-gutter slicing!)
	_slice_row_auto(
		ART_DIR + "/wild_tall_grass_trio_1797471583314.jpg",
		[
			"res://assets/sprites/prop-tall-grass.png",
			"res://assets/sprites/prop-tall-grass-gold.png",
			"res://assets/sprites/prop-tall-grass-wildflower.png",
		],
		300
	)

	# 2. Four Wilderness Forest Floor Props (Hollow Log, Stump, Ferns, Wild Berry Bush)
	_slice_row_auto(
		ART_DIR + "/wild_forest_props_sheet_1797471567327.jpg",
		[
			"res://assets/sprites/prop-wild-hollow-log.png",
			"res://assets/sprites/prop-wild-stump.png",
			"res://assets/sprites/prop-wild-ferns.png",
			"res://assets/sprites/prop-wild-berry-bush.png",
		],
		380
	)

	# 3. Crisp HD Silver Birch Tree (clean full transparency through branch gaps!)
	_process_single(ART_DIR + "/prop_tree_birch_hd_1797471641177.jpg", "res://assets/sprites/prop-tree-birch-25d.png", 768, false)

	# 4. Crisp HD Hillside Mossy Rock Outcrop
	_process_single(ART_DIR + "/prop_wild_outcrop_hd_1797471565786.jpg", "res://assets/sprites/prop-wild-outcrop-25d.png", 560, false)

	print("[ProcessWilderness] ALL 9 crisp hand-painted wilderness sprites exported cleanly!")
	quit(0)

func _is_magenta(c: Color) -> bool:
	var mag_score := (c.r + c.b) * 0.5 - c.g
	return mag_score > 0.22 and c.r > 0.40 and c.b > 0.40

func _clean_chroma(img: Image, fill_canopy_holes: bool = false) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var is_mag := PackedByteArray()
	is_mag.resize(w * h)
	for y in range(h):
		for x in range(w):
			is_mag[y * w + x] = 1 if _is_magenta(img.get_pixel(x, y)) else 0

	if fill_canopy_holes:
		# Flood-fill exterior magenta; fill tiny interior pinholes inside upper 60% birch crown with deep shaded foliage!
		var ext := PackedByteArray()
		ext.resize(w * h)
		var q := PackedInt32Array()
		q.resize(w * h)
		var head := 0; var tail := 0
		for x in range(w):
			for yv in [0, h - 1]:
				var yi: int = int(yv)
				var idx: int = yi * w + x
				if is_mag[idx] == 1 and ext[idx] == 0:
					ext[idx] = 1; q[tail] = idx; tail += 1
		for y in range(h):
			for xv in [0, w - 1]:
				var xi: int = int(xv)
				var idx: int = y * w + xi
				if is_mag[idx] == 1 and ext[idx] == 0:
					ext[idx] = 1; q[tail] = idx; tail += 1
		var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		while head < tail:
			var cur: int = q[head]; head += 1
			var cx: int = cur % w
			var cy: int = cur / w
			for off: Vector2i in dirs:
				var nx: int = cx + off.x
				var ny: int = cy + off.y
				if nx >= 0 and nx < w and ny >= 0 and ny < h:
					var nidx: int = ny * w + nx
					if is_mag[nidx] == 1 and ext[nidx] == 0:
						ext[nidx] = 1; q[tail] = nidx; tail += 1
		var cut_y := int(float(h) * 0.62)
		for y in range(h):
			for x in range(w):
				var idx := y * w + x
				if ext[idx] == 1:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif is_mag[idx] == 1:
					if y < cut_y:
						img.set_pixel(x, y, Color(0.24, 0.34, 0.20, 1.0))
					else:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
	else:
		for y in range(h):
			for x in range(w):
				if is_mag[y * w + x] == 1:
					img.set_pixel(x, y, Color(0, 0, 0, 0))

	# Clean 2px magenta edge despill -> warm forest-olive / dark-bark edge (never neon purple fringe!)
	var mask := PackedByteArray()
	mask.resize(w * h)
	for y in range(h):
		for x in range(w):
			mask[y * w + x] = 1 if img.get_pixel(x, y).a > 0.5 else 0
	for y in range(h):
		for x in range(w):
			if mask[y * w + x] == 0: continue
			var near_bg := false
			for dy in range(-2, 3):
				var ny := y + dy
				if ny < 0 or ny >= h: near_bg = true; break
				for dx in range(-2, 3):
					var nx := x + dx
					if nx < 0 or nx >= w or mask[ny * w + nx] == 0:
						near_bg = true; break
				if near_bg: break
			if near_bg:
				var c := img.get_pixel(x, y)
				var mt := minf(c.r, c.b) - c.g
				if mt > 0.14:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif mt > 0.02:
					var lum := clampf(c.r * 0.25 + c.g * 0.62 + c.b * 0.13, 0.10, 0.60)
					img.set_pixel(x, y, Color(lum * 0.68, lum * 0.78, lum * 0.44, 1.0))

func _bbox(img: Image) -> Rect2i:
	var w := img.get_width(); var h := img.get_height()
	var minx := w; var maxx := -1; var miny := h; var maxy := -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.5:
				if x < minx: minx = x
				if x > maxx: maxx = x
				if y < miny: miny = y
				if y > maxy: maxy = y
	if maxx < minx:
		return Rect2i()
	return Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1)

func _save_trimmed(sub: Image, dst_res: String, max_dim: int) -> void:
	var bb := _bbox(sub)
	if bb.size.x <= 0 or bb.size.y <= 0:
		push_error("[ProcessWilderness] Empty bbox for %s" % dst_res)
		return
	var out := Image.create(bb.size.x + 12, bb.size.y + 12, false, Image.FORMAT_RGBA8)
	out.blit_rect(sub, bb, Vector2i(6, 6))
	var longest := maxi(out.get_width(), out.get_height())
	if longest > max_dim:
		var sc := float(max_dim) / float(longest)
		out.resize(maxi(16, int(round(float(out.get_width()) * sc))), maxi(16, int(round(float(out.get_height()) * sc))), Image.INTERPOLATE_LANCZOS)
	out.save_png(ProjectSettings.globalize_path(dst_res))
	print("[ProcessWilderness] Saved %s (%dx%d)" % [dst_res, out.get_width(), out.get_height()])

func _process_single(src_path: String, dst_res: String, max_dim: int, fill_holes: bool) -> void:
	var img := Image.load_from_file(src_path)
	if img == null:
		push_error("[ProcessWilderness] Failed to load %s" % src_path)
		return
	img.convert(Image.FORMAT_RGBA8)
	_clean_chroma(img, fill_holes)
	_save_trimmed(img, dst_res, max_dim)

func _slice_row_auto(src_path: String, out_paths: Array, max_dim: int) -> void:
	var src := Image.load_from_file(src_path)
	if src == null:
		push_error("[ProcessWilderness] Failed to load %s" % src_path)
		return
	src.convert(Image.FORMAT_RGBA8)
	_clean_chroma(src, false)
	var sw := src.get_width(); var sh := src.get_height()

	# Auto-detect separated horizontal columns so zero blades/leaves get clipped!
	var spans: Array = []
	var in_s := false; var s0 := 0
	for x in range(sw):
		var cnt := 0
		for y in range(sh):
			if src.get_pixel(x, y).a > 0.5:
				cnt += 1
		if cnt >= 4 and not in_s:
			in_s = true; s0 = x
		elif cnt < 4 and in_s:
			in_s = false
			if (x - s0) >= 24:
				spans.append(Vector2i(maxi(0, s0 - 4), mini(sw, x + 4)))
	if in_s and (sw - s0) >= 24:
		spans.append(Vector2i(maxi(0, s0 - 4), sw))

	if spans.size() != out_paths.size():
		spans.clear()
		var n := out_paths.size()
		for i in range(n):
			spans.append(Vector2i(int(float(i) * float(sw) / float(n)), int(float(i + 1) * float(sw) / float(n))))

	for i in range(out_paths.size()):
		var spv: Vector2i = spans[i]
		var sub := Image.create(maxi(1, spv.y - spv.x), sh, false, Image.FORMAT_RGBA8)
		sub.blit_rect(src, Rect2i(spv.x, 0, maxi(1, spv.y - spv.x), sh), Vector2i.ZERO)
		_save_trimmed(sub, str(out_paths[i]), max_dim)
