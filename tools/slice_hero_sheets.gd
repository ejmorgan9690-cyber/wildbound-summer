extends SceneTree

# Headless GDScript Sprite Sheet Slicer & Flood-Fill Background Remover
# Slices 4-pose turnaround sheets into crisp transparent hero-*-down/right/up/left.png sprites
# with uniform foot baseline alignment and zero interior-white erasure!

const SCRATCH_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/d174c857-9f03-487f-92a8-913010e7abb5"
const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/scratch/wildbound-summer/assets/sprites"

const SHEETS := [
	["hero-male-1", "sheet_hero_male_1_1797370029675.jpg"],
	["hero-male-2", "sheet_hero_male_2_1797370029055.jpg"],
	["hero-male-3", "sheet_hero_male_3_1797370029801.jpg"],
	["hero-female-1", "sheet_hero_female_1_1797370025192.jpg"],
	["hero-female-2", "sheet_hero_female_2_1797370027510.jpg"],
	["hero-female-3", "sheet_hero_female_3_1797370034617.jpg"],
]

const DIR_NAMES := ["down", "right", "up", "left"]

func _init() -> void:
	for entry in SHEETS:
		var preset: String = entry[0]
		var fname: String = entry[1]
		var full_path := "%s/%s" % [SCRATCH_DIR, fname]
		if not FileAccess.file_exists(full_path):
			push_warning("[SliceHeroes] Missing %s — skipping" % full_path)
			continue
		_process_sheet(preset, full_path)
	print("[SliceHeroes] Done!")
	quit(0)

func _is_bg_color(c: Color, ref_c: Color) -> bool:
	if c.a < 0.08:
		return true
	var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var spread := maxf(maxf(c.r, c.g), c.b) - minf(minf(c.r, c.g), c.b)
	if lum > 0.90 and spread < 0.10:
		return true
	var dr := absf(c.r - ref_c.r)
	var dg := absf(c.g - ref_c.g)
	var db := absf(c.b - ref_c.b)
	return (dr + dg + db) < 0.16 and lum > 0.84

func _process_sheet(preset: String, path: String) -> void:
	var img := Image.load_from_file(path)
	if img == null:
		push_error("[SliceHeroes] Failed loading %s" % path)
		return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var ref_c := img.get_pixel(2, 2)

	# 1. Flood-fill background from all 4 borders so interior cream shirts & eye whites are 100% preserved!
	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue := PackedInt32Array()
	queue.resize(w * h)
	var q_head := 0
	var q_tail := 0

	for x in range(w):
		for y_val in [0, h - 1]:
			var y: int = int(y_val)
			var idx: int = y * w + x
			if visited[idx] == 0 and _is_bg_color(img.get_pixel(x, y), ref_c):
				visited[idx] = 1
				queue[q_tail] = idx
				q_tail += 1
	for y in range(h):
		for x_val in [0, w - 1]:
			var x: int = int(x_val)
			var idx: int = y * w + x
			if visited[idx] == 0 and _is_bg_color(img.get_pixel(x, y), ref_c):
				visited[idx] = 1
				queue[q_tail] = idx
				q_tail += 1

	while q_head < q_tail:
		var cur := queue[q_head]
		q_head += 1
		var cx := cur % w
		var cy := cur / w
		img.set_pixel(cx, cy, Color(0, 0, 0, 0))
		if cx > 0:
			var n := cur - 1
			if visited[n] == 0 and _is_bg_color(img.get_pixel(cx - 1, cy), ref_c):
				visited[n] = 1; queue[q_tail] = n; q_tail += 1
		if cx < w - 1:
			var n := cur + 1
			if visited[n] == 0 and _is_bg_color(img.get_pixel(cx + 1, cy), ref_c):
				visited[n] = 1; queue[q_tail] = n; q_tail += 1
		if cy > 0:
			var n := cur - w
			if visited[n] == 0 and _is_bg_color(img.get_pixel(cx, cy - 1), ref_c):
				visited[n] = 1; queue[q_tail] = n; q_tail += 1
		if cy < h - 1:
			var n := cur + w
			if visited[n] == 0 and _is_bg_color(img.get_pixel(cx, cy + 1), ref_c):
				visited[n] = 1; queue[q_tail] = n; q_tail += 1

	# Soft anti-halo cleanup: 1px outer fringe pixels that are nearly pure white become transparent
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				var near_empty := (img.get_pixel(x - 1, y).a == 0.0 or img.get_pixel(x + 1, y).a == 0.0 or img.get_pixel(x, y - 1).a == 0.0 or img.get_pixel(x, y + 1).a == 0.0)
				if near_empty:
					var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
					var sp := maxf(maxf(c.r, c.g), c.b) - minf(minf(c.r, c.g), c.b)
					if lum > 0.82 and sp < 0.14:
						img.set_pixel(x, y, Color(0, 0, 0, 0))

	# 2. Find horizontal occupied column bands for the 4 poses
	var col_counts := PackedInt32Array()
	col_counts.resize(w)
	for x in range(w):
		var cnt := 0
		for y in range(h):
			if img.get_pixel(x, y).a > 0.15:
				cnt += 1
		col_counts[x] = cnt

	var raw_spans: Array = []
	var in_span := false
	var s_start := 0
	for x in range(w):
		if col_counts[x] >= 4:
			if not in_span:
				in_span = true
				s_start = x
		else:
			if in_span:
				in_span = false
				raw_spans.append([s_start, x - 1])
	if in_span:
		raw_spans.append([s_start, w - 1])

	# Merge tiny gaps (< 10px) inside the same character pose
	var spans: Array = []
	for sp in raw_spans:
		if spans.is_empty():
			spans.append(sp)
		elif int(sp[0]) - int(spans[spans.size() - 1][1]) <= 12:
			spans[spans.size() - 1][1] = sp[1]
		else:
			spans.append(sp)

	# Keep only substantial figure spans (width >= 35px)
	var fig_spans: Array = []
	for sp in spans:
		if int(sp[1]) - int(sp[0]) >= 35:
			fig_spans.append(sp)

	if fig_spans.size() != 4:
		print("[SliceHeroes] %s found %d spans (expected 4) — falling back to quarter slices" % [preset, fig_spans.size()])
		fig_spans.clear()
		for i in range(4):
			fig_spans.append([int(i * w / 4), int((i + 1) * w / 4) - 1])

	# 3. Crop each figure tightly & place onto uniform 384x512 canvas with aligned feet!
	var out_w := 384
	var out_h := 512
	var target_char_h := 468
	var foot_y := 496

	for i in range(4):
		var x0: int = fig_spans[i][0]
		var x1: int = fig_spans[i][1]
		var min_x := x1
		var max_x := x0
		var min_y := h
		var max_y := 0
		for y in range(h):
			for x in range(x0, x1 + 1):
				if img.get_pixel(x, y).a > 0.15:
					if x < min_x: min_x = x
					if x > max_x: max_x = x
					if y < min_y: min_y = y
					if y > max_y: max_y = y

		if max_x <= min_x or max_y <= min_y:
			push_warning("[SliceHeroes] Empty pose %d for %s" % [i, preset])
			continue

		var cw := max_x - min_x + 1
		var ch := max_y - min_y + 1
		var crop := img.get_region(Rect2i(min_x, min_y, cw, ch))

		# Scale proportionally to uniform height (preserving exact adult proportions across all 4 angles!)
		var scale := minf(float(target_char_h) / float(ch), float(out_w - 28) / float(cw))
		var nw := maxi(1, int(round(float(cw) * scale)))
		var nh := maxi(1, int(round(float(ch) * scale)))
		crop.resize(nw, nh, Image.INTERPOLATE_LANCZOS)

		var canvas := Image.create(out_w, out_h, false, Image.FORMAT_RGBA8)
		canvas.fill(Color(0, 0, 0, 0))
		var dx := int((out_w - nw) / 2)
		var dy := foot_y - nh
		canvas.blit_rect(crop, Rect2i(0, 0, nw, nh), Vector2i(dx, dy))

		var out_path := "%s/%s-%s.png" % [OUT_DIR, preset, DIR_NAMES[i]]
		canvas.save_png(out_path)
		print("[SliceHeroes] Saved %s (%dx%d -> %dx%d)" % [out_path, cw, ch, nw, nh])
