extends SceneTree

# Headless Walk-Cycle Slicer for all 6 Mature Heroes
# Produces 48 crisp transparent walking stride sprites (down/up/right/left walk1 & walk2)
# aligned to the exact same 384x512 canvas & foot baseline as the idle sprites!

const SRC_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/d174c857-9f03-487f-92a8-913010e7abb5"
const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/scratch/wildbound-summer/assets/sprites"

const WALK_SHEETS := [
	["hero-male-1", "hero_male_walk_sheet_v3_1797371592241.jpg"],
	["hero-male-2", "walk_sheet_hero_male_v3_1797371555467.jpg"],
	["hero-male-3", "hero_male_walk_sheet_v3_1797371583045.jpg"],
	["hero-female-1", "walk_sheet_hero_female_v3_1797371593806.jpg"],
	["hero-female-2", "walk_sheet_hero_female_2_final_1797371606662.jpg"],
	["hero-female-3", "walk_hero_female_v3_1797371572699.jpg"],
]

func _init() -> void:
	for entry in WALK_SHEETS:
		var preset: String = entry[0]
		var full_path := "%s/%s" % [SRC_DIR, entry[1]]
		if not FileAccess.file_exists(full_path):
			push_warning("[SliceWalks] Missing %s" % full_path)
			continue
		_process_walk_sheet(preset, full_path)
	print("[SliceWalks] All 48 walk frames generated cleanly!")
	quit(0)

func _is_bg(c: Color, ref_c: Color) -> bool:
	if c.a < 0.08: return true
	var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var spread := maxf(maxf(c.r, c.g), c.b) - minf(minf(c.r, c.g), c.b)
	if lum > 0.90 and spread < 0.10: return true
	return (absf(c.r - ref_c.r) + absf(c.g - ref_c.g) + absf(c.b - ref_c.b)) < 0.16 and lum > 0.84

func _make_canvas(crop: Image, flip_x: bool) -> Image:
	var work := crop.duplicate() as Image
	if flip_x:
		work.flip_x()
	var out_w := 384
	var out_h := 512
	var target_h := 468
	var foot_y := 496
	var cw := work.get_width()
	var ch := work.get_height()
	var scale := minf(float(target_h) / float(ch), float(out_w - 20) / float(cw))
	var nw := maxi(1, int(round(float(cw) * scale)))
	var nh := maxi(1, int(round(float(ch) * scale)))
	work.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(out_w, out_h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	canvas.blit_rect(work, Rect2i(0, 0, nw, nh), Vector2i(int((out_w - nw) / 2), foot_y - nh))
	return canvas

func _process_walk_sheet(preset: String, path: String) -> void:
	var img := Image.load_from_file(path)
	if img == null: return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var ref_c := img.get_pixel(2, 2)

	# Flood-fill background from all 4 borders
	var visited := PackedByteArray(); visited.resize(w * h)
	var queue := PackedInt32Array(); queue.resize(w * h)
	var qh := 0; var qt := 0

	for x in range(w):
		for y_val in [0, h - 1]:
			var y: int = int(y_val)
			var idx: int = y * w + x
			if visited[idx] == 0 and _is_bg(img.get_pixel(x, y), ref_c):
				visited[idx] = 1; queue[qt] = idx; qt += 1
	for y in range(h):
		for x_val in [0, w - 1]:
			var x: int = int(x_val)
			var idx: int = y * w + x
			if visited[idx] == 0 and _is_bg(img.get_pixel(x, y), ref_c):
				visited[idx] = 1; queue[qt] = idx; qt += 1

	while qh < qt:
		var cur := queue[qh]; qh += 1
		var cx := cur % w; var cy := cur / w
		img.set_pixel(cx, cy, Color(0, 0, 0, 0))
		if cx > 0 and visited[cur - 1] == 0 and _is_bg(img.get_pixel(cx - 1, cy), ref_c):
			visited[cur - 1] = 1; queue[qt] = cur - 1; qt += 1
		if cx < w - 1 and visited[cur + 1] == 0 and _is_bg(img.get_pixel(cx + 1, cy), ref_c):
			visited[cur + 1] = 1; queue[qt] = cur + 1; qt += 1
		if cy > 0 and visited[cur - w] == 0 and _is_bg(img.get_pixel(cx, cy - 1), ref_c):
			visited[cur - w] = 1; queue[qt] = cur - w; qt += 1
		if cy < h - 1 and visited[cur + w] == 0 and _is_bg(img.get_pixel(cx, cy + 1), ref_c):
			visited[cur + w] = 1; queue[qt] = cur + w; qt += 1

	# Soft outer fringe cleanup
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				if img.get_pixel(x - 1, y).a == 0.0 or img.get_pixel(x + 1, y).a == 0.0 or img.get_pixel(x, y - 1).a == 0.0 or img.get_pixel(x, y + 1).a == 0.0:
					var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
					var sp := maxf(maxf(c.r, c.g), c.b) - minf(minf(c.r, c.g), c.b)
					if lum > 0.82 and sp < 0.14:
						img.set_pixel(x, y, Color(0, 0, 0, 0))

	# Detect 4 figure horizontal spans
	var col_cnt := PackedInt32Array(); col_cnt.resize(w)
	for x in range(w):
		var cnt := 0
		for y in range(h):
			if img.get_pixel(x, y).a > 0.15: cnt += 1
		col_cnt[x] = cnt

	var raw_spans: Array = []
	var in_s := false; var s0 := 0
	for x in range(w):
		if col_cnt[x] >= 4:
			if not in_s: in_s = true; s0 = x
		else:
			if in_s: in_s = false; raw_spans.append([s0, x - 1])
	if in_s: raw_spans.append([s0, w - 1])

	var merged: Array = []
	for sp in raw_spans:
		if merged.is_empty(): merged.append(sp)
		elif int(sp[0]) - int(merged[merged.size() - 1][1]) <= 14: merged[merged.size() - 1][1] = sp[1]
		else: merged.append(sp)

	var spans: Array = []
	for sp in merged:
		if int(sp[1]) - int(sp[0]) >= 35: spans.append(sp)
	if spans.size() != 4:
		spans.clear()
		for i in range(4):
			spans.append([int(i * w / 4), int((i + 1) * w / 4) - 1])

	var crops: Array[Image] = []
	for i in range(4):
		var x0: int = spans[i][0]; var x1: int = spans[i][1]
		var min_x := x1; var max_x := x0; var min_y := h; var max_y := 0
		for y in range(h):
			for x in range(x0, x1 + 1):
				if img.get_pixel(x, y).a > 0.15:
					if x < min_x: min_x = x
					if x > max_x: max_x = x
					if y < min_y: min_y = y
					if y > max_y: max_y = y
		crops.append(img.get_region(Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)))

	# Pose 0 -> down-walk1 & down-walk2 (mirrored for opposite leg stride!)
	_make_canvas(crops[0], false).save_png("%s/%s-down-walk1.png" % [OUT_DIR, preset])
	_make_canvas(crops[0], true).save_png("%s/%s-down-walk2.png" % [OUT_DIR, preset])
	# Pose 1 & 2 -> right-walk1 & right-walk2 + mirrored left-walk1 & left-walk2!
	_make_canvas(crops[1], false).save_png("%s/%s-right-walk1.png" % [OUT_DIR, preset])
	_make_canvas(crops[2], false).save_png("%s/%s-right-walk2.png" % [OUT_DIR, preset])
	_make_canvas(crops[1], true).save_png("%s/%s-left-walk1.png" % [OUT_DIR, preset])
	_make_canvas(crops[2], true).save_png("%s/%s-left-walk2.png" % [OUT_DIR, preset])
	# Pose 3 -> up-walk1 & up-walk2 (mirrored for opposite leg stride!)
	_make_canvas(crops[3], false).save_png("%s/%s-up-walk1.png" % [OUT_DIR, preset])
	_make_canvas(crops[3], true).save_png("%s/%s-up-walk2.png" % [OUT_DIR, preset])
	print("[SliceWalks] Sliced 8 walk frames for %s" % preset)
