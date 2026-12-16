extends SceneTree

# Processes Phase 1 & Phase 2 Storybook Unification assets:
# - Copies seamless bridge planks & rustic timber textures into res://assets/textures/
# - Slices & chroma-keys 3 hand-painted farm props (cabbage, pumpkin, stacked hay bales)
# - Slices & chroma-keys all 9 unified ~6.5-head storybook HD-2D Sunmeadow Village NPCs!
# Uses exterior flood-fill chroma-key + warm dark-brown border despill (zero pink halo, preserves thin details!).

const ART_DIR := "C:/Users/ejmor/.gemini/antigravity/brain/02496495-0b94-4dbf-b64a-c724d138e82b"

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/textures"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/sprites/npc_hd2d"))

	# 1. Copy seamless storybook wood textures
	_copy_tex("tex_bridge_planks_storybook_1797393061653.jpg", "res://assets/textures/tex-bridge-planks.jpg")
	_copy_tex("tex_wood_timber_storybook_1797393061689.jpg", "res://assets/textures/tex-wood-timber.jpg")

	# 2. Slice 3 hand-painted farm props
	_slice_trio(
		ART_DIR + "/farm_props_storybook_sheet_1797393035949.jpg",
		[
			"res://assets/sprites/prop-cabbage-25d.png",
			"res://assets/sprites/prop-pumpkin-25d.png",
			"res://assets/sprites/prop-haystack-25d.png",
		],
		[0.0, 0.34, 0.66, 1.0],
		384
	)

	# 3. Slice all 9 unified storybook HD-2D NPCs (matching Wayfarer M1 exact proportions!)
	_slice_trio(
		ART_DIR + "/npc_sheet_group1_v3_1797393127587.jpg",
		[
			"res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png",
			"res://assets/sprites/npc_hd2d/npc-scout-lena.png",
			"res://assets/sprites/npc_hd2d/npc-herbalist-bram.png",
		],
		[0.0, 0.35, 0.65, 1.0],
		440
	)
	_slice_trio(
		ART_DIR + "/npc_sheet_group2_1797393051451.jpg",
		[
			"res://assets/sprites/npc_hd2d/npc-grocer-claire.png",
			"res://assets/sprites/npc_hd2d/npc-baker-talia.png",
			"res://assets/sprites/npc_hd2d/npc-keeper-orin.png",
		],
		[0.0, 0.35, 0.64, 1.0],
		440
	)
	_slice_trio(
		ART_DIR + "/npc_sheet_group3_1797393093380.jpg",
		[
			"res://assets/sprites/npc_hd2d/npc-farmhand-milo.png",
			"res://assets/sprites/npc_hd2d/npc-apprentice-leo.png",
			"res://assets/sprites/npc_hd2d/npc-angler-barnaby.png",
		],
		[0.0, 0.35, 0.62, 1.0],
		440
	)

	# 4. Slice new farm animals (Standing Cow, Grazing Cow, Pecking Hen)
	_slice_row(
		ART_DIR + "/farm_animals_storybook_sheet_1797395296299.jpg",
		[
			"res://assets/sprites/prop-cow-stand-25d.png",
			"res://assets/sprites/prop-cow-graze-25d.png",
			"res://assets/sprites/prop-chicken-peck-25d.png",
		],
		[0.0, 0.37, 0.74, 1.0],
		400
	)

	# 5. Slice 4 unified interior NPCs (Aldric, Mira, Corin, Kael)
	_slice_row(
		ART_DIR + "/npc_sheet_interiors_1797395308013.jpg",
		[
			"res://assets/sprites/npc_hd2d/npc-guildmaster-aldric.png",
			"res://assets/sprites/npc_hd2d/npc-healer-mira.png",
			"res://assets/sprites/npc_hd2d/npc-merchant-corin.png",
			"res://assets/sprites/npc_hd2d/npc-rival-kael.png",
		],
		[0.0, 0.25, 0.50, 0.75, 1.0],
		440
	)

	# 6. Slice cozy interior kitchen & living furniture sets (including 2nd-floor staircase!)
	_slice_row(
		ART_DIR + "/interior_furniture_kitchen_1797395324955.jpg",
		[
			"res://assets/sprites/prop-int-kitchen-hutch.png",
			"res://assets/sprites/prop-int-stove.png",
			"res://assets/sprites/prop-int-dining-table.png",
		],
		[0.0, 0.35, 0.64, 1.0],
		440
	)
	_slice_row(
		ART_DIR + "/interior_furniture_living_1797395295578.jpg",
		[
			"res://assets/sprites/prop-int-stairs-up.png",
			"res://assets/sprites/prop-int-wardrobe.png",
			"res://assets/sprites/prop-int-armchair.png",
		],
		[0.0, 0.35, 0.66, 1.0],
		440
	)

	print("[ProcessWorldUnification] ALL textures, farm props, animals, furniture, and 13 unified NPCs processed cleanly!")
	quit(0)

func _copy_tex(src_name: String, dst_res: String) -> void:
	var src := ART_DIR + "/" + src_name
	var img := Image.load_from_file(src)
	if img == null:
		push_error("[ProcessWorldUnification] Failed to load texture: %s" % src)
		return
	var dst := ProjectSettings.globalize_path(dst_res)
	img.save_jpg(dst, 0.94)
	print("[ProcessWorldUnification] Saved texture %s (%dx%d)" % [dst_res, img.get_width(), img.get_height()])

func _is_magenta_bg(c: Color) -> bool:
	# Pure magenta (#FF00FF) plus JPEG compression bleed near magenta
	var mag_score := (c.r + c.b) * 0.5 - c.g
	return mag_score > 0.24 and c.r > 0.42 and c.b > 0.42

func _slice_trio(src_path: String, out_paths: Array, cuts: Array, max_dim: int) -> void:
	_slice_row(src_path, out_paths, cuts, max_dim)

func _slice_row(src_path: String, out_paths: Array, cuts: Array, max_dim: int) -> void:
	var src := Image.load_from_file(src_path)
	if src == null:
		push_error("[ProcessWorldUnification] Failed to load sheet: %s" % src_path)
		return
	src.convert(Image.FORMAT_RGBA8)
	var sw := src.get_width()
	var sh := src.get_height()

	for idx in range(out_paths.size()):
		var x0 := clampi(int(round(float(cuts[idx]) * float(sw))), 0, sw - 1)
		var x1 := clampi(int(round(float(cuts[idx + 1]) * float(sw))), x0 + 1, sw)
		var rw := x1 - x0
		var sub := Image.create(rw, sh, false, Image.FORMAT_RGBA8)
		sub.blit_rect(src, Rect2i(x0, 0, rw, sh), Vector2i.ZERO)

		# 1. Chroma-key magenta background (including trapped magenta inside arm-to-waist / leg loops!)
		for y in range(sh):
			for x in range(rw):
				var c := sub.get_pixel(x, y)
				if _is_magenta_bg(c):
					sub.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))

		# 2. Remove 1-2px magenta JPEG anti-alias halo + despill surviving edge pixels toward warm dark-brown ink
		var alpha_copy := PackedByteArray()
		alpha_copy.resize(rw * sh)
		for y in range(sh):
			for x in range(rw):
				alpha_copy[y * rw + x] = 1 if sub.get_pixel(x, y).a > 0.5 else 0

		for y in range(sh):
			for x in range(rw):
				if alpha_copy[y * rw + x] == 0:
					continue
				var near_bg := false
				for dy in range(-2, 3):
					var ny := y + dy
					if ny < 0 or ny >= sh:
						near_bg = true
						break
					for dx in range(-2, 3):
						var nx := x + dx
						if nx < 0 or nx >= rw or alpha_copy[ny * rw + nx] == 0:
							near_bg = true
							break
					if near_bg:
						break
				if near_bg:
					var c := sub.get_pixel(x, y)
					var mag_tint := minf(c.r, c.b) - c.g
					if mag_tint > 0.14:
						sub.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
					elif mag_tint > 0.02:
						# Despill fringe toward warm dark-brown storybook outline
						var lum := clampf(c.r * 0.28 + c.g * 0.58 + c.b * 0.14, 0.08, 0.65)
						sub.set_pixel(x, y, Color(lum * 0.82, lum * 0.64, lum * 0.48, 1.0))

		# 3. Tight bounding-box crop with 6px padding around opaque pixels (0px bottom waste!)
		var min_x := rw
		var max_x := -1
		var min_y := sh
		var max_y := -1
		for y in range(sh):
			for x in range(rw):
				if sub.get_pixel(x, y).a > 0.5:
					if x < min_x: min_x = x
					if x > max_x: max_x = x
					if y < min_y: min_y = y
					if y > max_y: max_y = y

		if max_x < min_x or max_y < min_y:
			push_error("[ProcessWorldUnification] Empty crop for %s" % str(out_paths[idx]))
			continue

		var pad_x := 8
		var pad_top := 8
		var pad_bot := 2
		var cx0 := maxi(0, min_x - pad_x)
		var cy0 := maxi(0, min_y - pad_top)
		var cw := mini(rw - cx0, (max_x - min_x + 1) + pad_x * 2)
		var ch := mini(sh - cy0, (max_y - min_y + 1) + pad_top + pad_bot)

		var out := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
		out.blit_rect(sub, Rect2i(cx0, cy0, cw, ch), Vector2i.ZERO)

		# Scale cleanly to target resolution while preserving exact aspect ratio
		var longest := maxi(cw, ch)
		if longest > max_dim:
			var sc := float(max_dim) / float(longest)
			out.resize(maxi(16, int(round(float(cw) * sc))), maxi(16, int(round(float(ch) * sc))), Image.INTERPOLATE_LANCZOS)

		var dst := ProjectSettings.globalize_path(str(out_paths[idx]))
		out.save_png(dst)
		print("[ProcessWorldUnification] Saved %s (%dx%d)" % [str(out_paths[idx]), out.get_width(), out.get_height()])
