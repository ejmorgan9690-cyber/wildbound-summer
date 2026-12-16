extends SceneTree

# Packs crisp chroma-keyed, despilled, baseline-locked, connected-component-cleaned sprite sheets for:
# - 4 Natural Ground Scatter Foliage/Debris Props
# - 3 Animated 4-Frame Pasture Animal Walk Sheets (Cow, Horse, Chicken)
# - 4 Animated 3x4 Roaming Villager Walk Sheets (Scout Lena, Apprentice Leo, Keeper Orin, Farmhand Milo)
# - Crisp Hand-Painted Cherry Blossom Tree (zero green interior holes!)
# - Angler Barnaby Active Long-Rod Fishing Sprite (preserving slender rod tip + printing exact rod tip & foot coords!)

const ART_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b"

func _init() -> void:
	# 1. Re-pack Farmhand Milo with automatic empty-gutter column detection + BFS isolation (ZERO severed arm bleed!)
	_pack_grid_sheet(ART_DIR + "/npc_walk_farmhand_milo_1797398326661.jpg", "res://assets/sprites/npc_hd2d/walk-farmhand-milo.png", 4, 3, 256, 320, [])

	# 2. Crisp Hand-Painted Storybook Cherry Blossom Tree (exterior flood-fill + solid canopy interior!)
	_process_blossom_tree(
		ART_DIR + "/prop_tree_blossom_hd_final_1797400088584.jpg",
		"res://assets/sprites/prop-tree-blossom.png",
		768
	)

	# 3. Angler Barnaby Active Long-Rod Fishing Sprite (rod-preserving chroma-key + exact boot/tip measurement!)
	_process_barnaby_fishing(
		ART_DIR + "/npc_barnaby_fishing_longrod_1797400061255.jpg",
		"res://assets/sprites/npc_hd2d/npc-angler-barnaby-fishing.png",
		512
	)

	print("[ProcessLivingSprites] ALL cleaned atlases, blossom tree & Barnaby fishing sprite complete!")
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

# Removes stray disconnected neighbor arms/hands/fragments bleeding across sprite-sheet grid boundaries!
func _keep_main_component(sub: Image) -> void:
	var w := sub.get_width()
	var h := sub.get_height()
	var labels := PackedInt32Array()
	labels.resize(w * h)
	labels.fill(-1)

	var comp_sizes: Array[int] = []
	var comp_touch_edge: Array[bool] = []
	var comp_min_x: Array[int] = []
	var comp_max_x: Array[int] = []
	var comp_min_y: Array[int] = []
	var comp_max_y: Array[int] = []

	var queue := PackedInt32Array()
	queue.resize(w * h)

	var cid := 0
	for sy in range(h):
		for sx in range(w):
			var idx := sy * w + sx
			if labels[idx] != -1 or sub.get_pixel(sx, sy).a <= 0.5:
				continue
			var head := 0
			var tail := 0
			queue[tail] = idx; tail += 1
			labels[idx] = cid
			var cnt := 0
			var edge := false
			var bminx := sx; var bmaxx := sx; var bminy := sy; var bmaxy := sy
			while head < tail:
				var cur := queue[head]; head += 1
				var cx := cur % w
				var cy := cur / w
				cnt += 1
				if cx <= 2 or cx >= w - 3 or cy <= 2 or cy >= h - 3:
					edge = true
				if cx < bminx: bminx = cx
				if cx > bmaxx: bmaxx = cx
				if cy < bminy: bminy = cy
				if cy > bmaxy: bmaxy = cy
				# 8-connected neighbors so thin wrists/ankles stay unified with body!
				for dy in range(-1, 2):
					var ny := cy + dy
					if ny < 0 or ny >= h: continue
					for dx in range(-1, 2):
						if dx == 0 and dy == 0: continue
						var nx := cx + dx
						if nx < 0 or nx >= w: continue
						var nidx := ny * w + nx
						if labels[nidx] == -1 and sub.get_pixel(nx, ny).a > 0.5:
							labels[nidx] = cid
							queue[tail] = nidx; tail += 1
			comp_sizes.append(cnt)
			comp_touch_edge.append(edge)
			comp_min_x.append(bminx); comp_max_x.append(bmaxx)
			comp_min_y.append(bminy); comp_max_y.append(bmaxy)
			cid += 1

	if cid <= 1:
		return

	# Find the largest connected component (the character/animal body)
	var main_id := 0
	var main_sz := comp_sizes[0]
	for i in range(1, cid):
		if comp_sizes[i] > main_sz:
			main_sz = comp_sizes[i]
			main_id = i

	var m_minx := comp_min_x[main_id]
	var m_maxx := comp_max_x[main_id]
	var m_miny := comp_min_y[main_id]
	var m_maxy := comp_max_y[main_id]

	var keep := PackedByteArray()
	keep.resize(cid)
	keep.fill(0)
	keep[main_id] = 1
	for i in range(cid):
		if i == main_id: continue
		# Discard ANY small fragment touching a cell border (neighbor arm/sleeve bleeding in!)
		if comp_touch_edge[i] and comp_sizes[i] < int(float(main_sz) * 0.25):
			continue
		# Discard ANY small detached fragment sitting outside the main body's bounding box (+4px margin)
		var near_main := (comp_max_x[i] >= m_minx - 4 and comp_min_x[i] <= m_maxx + 4 and comp_max_y[i] >= m_miny - 4 and comp_min_y[i] <= m_maxy + 4)
		if near_main and comp_sizes[i] >= 12:
			keep[i] = 1

	for y in range(h):
		for x in range(w):
			var lb := labels[y * w + x]
			if lb != -1 and keep[lb] == 0:
				sub.set_pixel(x, y, Color(0, 0, 0, 0))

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

func _find_row_x_spans(row_img: Image, cols: int) -> Array:
	var w := row_img.get_width()
	var h := row_img.get_height()
	var col_has := PackedByteArray()
	col_has.resize(w)
	for x in range(w):
		var cnt := 0
		for y in range(h):
			if row_img.get_pixel(x, y).a > 0.5:
				cnt += 1
		col_has[x] = 1 if cnt >= 4 else 0

	# Collect contiguous opaque X-intervals (sprites separated by empty transparent gutters!)
	var spans: Array = []
	var in_span := false
	var s0 := 0
	for x in range(w):
		if col_has[x] == 1 and not in_span:
			in_span = true
			s0 = x
		elif col_has[x] == 0 and in_span:
			in_span = false
			if (x - s0) >= 16:
				spans.append(Vector2i(maxi(0, s0 - 2), mini(w, x + 2)))
	if in_span and (w - s0) >= 16:
		spans.append(Vector2i(maxi(0, s0 - 2), w))

	if spans.size() == cols:
		return spans

	# Fallback to uniform slicing if an image merges or splits spans
	var uni: Array = []
	var slot_w := float(w) / float(cols)
	for c in range(cols):
		var x0 := clampi(int(floor(float(c) * slot_w)), 0, w - 1)
		var x1 := clampi(int(ceil(float(c + 1) * slot_w)), x0 + 1, w)
		uni.append(Vector2i(x0, x1))
	return uni

func _pack_grid_sheet(src_path: String, dst_res: String, cols: int, rows: int, cell_w: int, cell_h: int, flip_cells: Array) -> void:
	var src := Image.load_from_file(src_path)
	if src == null:
		push_error("[ProcessLivingSprites] Failed to load %s" % src_path)
		return
	src.convert(Image.FORMAT_RGBA8)
	var sw := src.get_width(); var sh := src.get_height()
	var slot_h := float(sh) / float(rows)

	var atlas := Image.create(cols * cell_w, rows * cell_h, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 0))

	var cells_data: Array = []
	var max_src_h := 1.0
	var max_src_w := 1.0
	for r in range(rows):
		var y0 := clampi(int(floor(float(r) * slot_h)), 0, sh - 1)
		var y1 := clampi(int(ceil(float(r + 1) * slot_h)), y0 + 1, sh)
		var row_strip := Image.create(sw, y1 - y0, false, Image.FORMAT_RGBA8)
		row_strip.blit_rect(src, Rect2i(0, y0, sw, y1 - y0), Vector2i.ZERO)
		_clean_chroma(row_strip)
		var spans := _find_row_x_spans(row_strip, cols)
		for c in range(cols):
			var spv: Vector2i = spans[c]
			var x0 := spv.x
			var x1 := spv.y
			var sub := Image.create(maxi(1, x1 - x0), y1 - y0, false, Image.FORMAT_RGBA8)
			sub.blit_rect(row_strip, Rect2i(x0, 0, maxi(1, x1 - x0), y1 - y0), Vector2i.ZERO)
			_keep_main_component(sub)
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
	print("[ProcessLivingSprites] Packed cleaned atlas %s (%dx%d, %dx%d cells)" % [dst_res, atlas.get_width(), atlas.get_height(), cols, rows])

# Exterior flood-fill chroma key for the Cherry Blossom Tree:
# - Exterior magenta becomes clean transparent!
# - Tiny interior magenta pockets inside the pink blossom crown are filled with deep shadow-rose foliage
#   so ZERO green meadow grass polka-dots ever poke through the canopy!
func _process_blossom_tree(src_path: String, dst_res: String, out_h: int) -> void:
	var img := Image.load_from_file(src_path)
	if img == null:
		push_error("[ProcessLivingSprites] Failed to load blossom tree %s" % src_path)
		return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()

	# Classify bright magenta pixels (strict enough to never touch warm pastel blush-pink blossoms!)
	var is_mag := PackedByteArray()
	is_mag.resize(w * h)
	for y in range(h):
		for x in range(w):
			var c := img.get_pixel(x, y)
			# Bright #FF00FF magenta has very high B and R, very low G! Blush pink has high G (> 0.45)!
			var mscore := (c.r + c.b) * 0.5 - c.g
			is_mag[y * w + x] = 1 if (mscore > 0.30 and c.r > 0.55 and c.b > 0.55 and c.g < 0.42) else 0

	# Flood-fill from ALL 4 outer borders to identify exterior background magenta
	var ext_bg := PackedByteArray()
	ext_bg.resize(w * h)
	var queue := PackedInt32Array()
	queue.resize(w * h)
	var head := 0; var tail := 0
	for x in range(w):
		for y_val in [0, h - 1]:
			var y_i: int = int(y_val)
			var idx: int = y_i * w + x
			if is_mag[idx] == 1 and ext_bg[idx] == 0:
				ext_bg[idx] = 1; queue[tail] = idx; tail += 1
	for y in range(h):
		for x_val in [0, w - 1]:
			var x_i: int = int(x_val)
			var idx: int = y * w + x_i
			if is_mag[idx] == 1 and ext_bg[idx] == 0:
				ext_bg[idx] = 1; queue[tail] = idx; tail += 1

	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < tail:
		var cur: int = queue[head]; head += 1
		var cx: int = cur % w
		var cy: int = cur / w
		for off: Vector2i in dirs:
			var nx: int = cx + off.x
			var ny: int = cy + off.y
			if nx >= 0 and nx < w and ny >= 0 and ny < h:
				var nidx: int = ny * w + nx
				if is_mag[nidx] == 1 and ext_bg[nidx] == 0:
					ext_bg[nidx] = 1
					queue[tail] = nidx; tail += 1

	# Apply exterior transparency + lower branch cutouts; ONLY tiny deep-crown pinholes get filled with soft shadow-blossom!
	var canopy_cutoff_y := int(float(h) * 0.56)
	for y in range(h):
		for x in range(w):
			var idx := y * w + x
			if ext_bg[idx] == 1:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif is_mag[idx] == 1:
				if y < canopy_cutoff_y:
					img.set_pixel(x, y, Color(0.54, 0.34, 0.39, 1.0))
				else:
					img.set_pixel(x, y, Color(0, 0, 0, 0))

	# Clean 2px magenta fringe around BOTH exterior transparency AND any remaining magenta tint!
	var alpha_mask := PackedByteArray()
	alpha_mask.resize(w * h)
	for y in range(h):
		for x in range(w):
			alpha_mask[y * w + x] = 1 if img.get_pixel(x, y).a > 0.5 else 0
	for y in range(h):
		for x in range(w):
			if alpha_mask[y * w + x] == 0: continue
			var c := img.get_pixel(x, y)
			var mt := minf(c.r, c.b) - c.g
			var near_bg := false
			for dy in range(-2, 3):
				var ny := y + dy
				if ny < 0 or ny >= h: near_bg = true; break
				for dx in range(-2, 3):
					var nx := x + dx
					if nx < 0 or nx >= w or alpha_mask[ny * w + nx] == 0:
						near_bg = true; break
				if near_bg: break
			if near_bg and mt > 0.16 and c.b > c.g + 0.14:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif (near_bg and mt > 0.04 and c.b > c.g + 0.05) or (mt > 0.20 and c.b > c.g + 0.18):
				var lum := clampf(c.r * 0.32 + c.g * 0.52 + c.b * 0.16, 0.16, 0.72)
				img.set_pixel(x, y, Color(lum * 0.92, lum * 0.68, lum * 0.64, 1.0))

	_keep_main_component(img)
	var bb := _bbox_and_torso_cx(img)
	if bool(bb["valid"]):
		var cw := int(bb["max_x"]) - int(bb["min_x"]) + 1
		var ch := int(bb["max_y"]) - int(bb["min_y"]) + 1
		var out := Image.create(cw + 16, ch + 16, false, Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(int(bb["min_x"]), int(bb["min_y"]), cw, ch), Vector2i(8, 8))
		var sc := float(out_h) / float(out.get_height())
		out.resize(maxi(32, int(round(float(out.get_width()) * sc))), out_h, Image.INTERPOLATE_LANCZOS)
		out.save_png(ProjectSettings.globalize_path(dst_res))
		print("[ProcessLivingSprites] Saved Crisp HD Blossom Tree %s (%dx%d)" % [dst_res, out.get_width(), out.get_height()])

# Preserves Angler Barnaby's slender full-length wooden fishing rod tip & measures exact boot center + rod tip!
func _process_barnaby_fishing(src_path: String, dst_res: String, out_h: int) -> void:
	var img := Image.load_from_file(src_path)
	if img == null:
		push_error("[ProcessLivingSprites] Failed to load Barnaby fishing sprite %s" % src_path)
		return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()

	for y in range(h):
		for x in range(w):
			if _is_magenta_bg(img.get_pixel(x, y)):
				img.set_pixel(x, y, Color(0, 0, 0, 0))

	# Gentle 1px rod-safe despill so the 3px tapered wooden rod tip stays 100% continuous!
	var mask := PackedByteArray()
	mask.resize(w * h)
	for y in range(h):
		for x in range(w):
			mask[y * w + x] = 1 if img.get_pixel(x, y).a > 0.5 else 0
	for y in range(h):
		for x in range(w):
			if mask[y * w + x] == 0: continue
			var near_bg := false
			for dy in range(-1, 2):
				var ny := y + dy
				if ny < 0 or ny >= h: near_bg = true; break
				for dx in range(-1, 2):
					var nx := x + dx
					if nx < 0 or nx >= w or mask[ny * w + nx] == 0:
						near_bg = true; break
				if near_bg: break
			if near_bg:
				var c := img.get_pixel(x, y)
				var mt := minf(c.r, c.b) - c.g
				if mt > 0.22:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif mt > 0.03:
					var lum := clampf(c.r * 0.30 + c.g * 0.56 + c.b * 0.14, 0.10, 0.55)
					img.set_pixel(x, y, Color(lum * 0.88, lum * 0.64, lum * 0.44, 1.0))

	_keep_main_component(img)
	var bb := _bbox_and_torso_cx(img)
	if not bool(bb["valid"]): return
	var min_x := int(bb["min_x"]); var max_x := int(bb["max_x"])
	var min_y := int(bb["min_y"]); var max_y := int(bb["max_y"])
	var cw := max_x - min_x + 1; var ch := max_y - min_y + 1
	var out := Image.create(cw + 16, ch + 12, false, Image.FORMAT_RGBA8)
	out.blit_rect(img, Rect2i(min_x, min_y, cw, ch), Vector2i(8, 8))
	var sc := float(out_h) / float(out.get_height())
	var nw := maxi(32, int(round(float(out.get_width()) * sc)))
	out.resize(nw, out_h, Image.INTERPOLATE_LANCZOS)
	out.save_png(ProjectSettings.globalize_path(dst_res))

	# Measure exact boot center X (bottom 14% of sprite) and rod tip (rightmost opaque pixel)!
	var foot_sx := 0.0; var foot_cnt := 0
	for y in range(int(float(out_h) * 0.86), out_h):
		for x in range(0, int(float(nw) * 0.45)):
			if out.get_pixel(x, y).a > 0.45:
				foot_sx += float(x); foot_cnt += 1
	var foot_cx := (foot_sx / float(foot_cnt)) if foot_cnt > 0 else float(nw) * 0.16

	var tip_x := 0; var tip_y := out_h / 2
	for x in range(nw - 1, -1, -1):
		var found_col := false
		var ysum := 0.0; var ycnt := 0
		for y in range(out_h):
			if out.get_pixel(x, y).a > 0.35:
				ysum += float(y); ycnt += 1; found_col = true
		if found_col:
			tip_x = x
			tip_y = int(round(ysum / float(ycnt)))
			break

	print("[ProcessLivingSprites] Saved Barnaby Fishing %s (%dx%d) | foot_cx=%.1f | rod_tip=(%d, %d) [from_bottom=%d]" % [
		dst_res, nw, out_h, foot_cx, tip_x, tip_y, out_h - tip_y
	])
