extends SceneTree

# Slices the 6 true opposite-stride right-walk2 poses into transparent 384x512 right-walk2.png & mirrored left-walk2.png

const SRC_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/d174c857-9f03-487f-92a8-913010e7abb5"
const OUT_DIR := "C:/Users/ejmor/.gemini/antigravity/scratch/wildbound-summer/assets/sprites"

const FILES := [
	["hero-male-1", "hero_male_1_right_walk2_1797374539215.jpg"],
	["hero-male-2", "hero_male_2_right_walk2_1797374534733.jpg"],
	["hero-male-3", "hero_male_3_right_walk2_1797374539357.jpg"],
	["hero-female-1", "hero_female_1_right_walk2_v3_1797374360660.jpg"],
	["hero-female-2", "hero_female_2_right_walk2_1797374533324.jpg"],
	["hero-female-3", "hero_female_3_right_walk2_1797374537935.jpg"],
]

func _init() -> void:
	for entry in FILES:
		_process_one(entry[0], "%s/%s" % [SRC_DIR, entry[1]])
	print("[SliceWalk2] All 12 true opposite-stride side frames saved!")
	quit(0)

func _is_bg(c: Color, ref_c: Color) -> bool:
	if c.a < 0.08: return true
	var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	var spread := maxf(maxf(c.r, c.g), c.b) - minf(minf(c.r, c.g), c.b)
	if lum > 0.90 and spread < 0.10: return true
	return (absf(c.r - ref_c.r) + absf(c.g - ref_c.g) + absf(c.b - ref_c.b)) < 0.16 and lum > 0.84

func _make_canvas(crop: Image, flip_x: bool) -> Image:
	var work := crop.duplicate() as Image
	if flip_x: work.flip_x()
	var out_w := 384; var out_h := 512; var target_h := 468; var foot_y := 496
	var scale := minf(float(target_h) / float(work.get_height()), float(out_w - 20) / float(work.get_width()))
	var nw := maxi(1, int(round(float(work.get_width()) * scale)))
	var nh := maxi(1, int(round(float(work.get_height()) * scale)))
	work.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(out_w, out_h, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	canvas.blit_rect(work, Rect2i(0, 0, nw, nh), Vector2i(int((out_w - nw) / 2), foot_y - nh))
	return canvas

func _process_one(preset: String, path: String) -> void:
	var img := Image.load_from_file(path)
	if img == null: return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width(); var h := img.get_height()
	var ref_c := img.get_pixel(2, 2)
	var visited := PackedByteArray(); visited.resize(w * h)
	var queue := PackedInt32Array(); queue.resize(w * h)
	var qh := 0; var qt := 0

	for x in range(w):
		for yv in [0, h - 1]:
			var y: int = int(yv); var idx: int = y * w + x
			if visited[idx] == 0 and _is_bg(img.get_pixel(x, y), ref_c):
				visited[idx] = 1; queue[qt] = idx; qt += 1
	for y in range(h):
		for xv in [0, w - 1]:
			var x: int = int(xv); var idx: int = y * w + x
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

	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				if img.get_pixel(x - 1, y).a == 0.0 or img.get_pixel(x + 1, y).a == 0.0 or img.get_pixel(x, y - 1).a == 0.0 or img.get_pixel(x, y + 1).a == 0.0:
					var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
					var sp := maxf(maxf(c.r, c.g), c.b) - minf(minf(c.r, c.g), c.b)
					if lum > 0.82 and sp < 0.14:
						img.set_pixel(x, y, Color(0, 0, 0, 0))

	var min_x := w; var max_x := 0; var min_y := h; var max_y := 0
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.15:
				if x < min_x: min_x = x
				if x > max_x: max_x = x
				if y < min_y: min_y = y
				if y > max_y: max_y = y
	var crop := img.get_region(Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1))
	_make_canvas(crop, false).save_png("%s/%s-right-walk2.png" % [OUT_DIR, preset])
	_make_canvas(crop, true).save_png("%s/%s-left-walk2.png" % [OUT_DIR, preset])
	print("[SliceWalk2] Saved %s right-walk2 & left-walk2" % preset)
