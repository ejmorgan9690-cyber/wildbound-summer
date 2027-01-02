extends Control
class_name SolaraMinimapWidget

# Wildbound: Chronicles of Solara — Interactive Circular Compass Minimap
# - Crisp top-down cartographic map baked directly from Sunmeadow Village's real roads, cobblestone plaza,
#   winding river, stone bridges, buildings, fountain, and tall grass wilderness.
# - Live markers for NPCs, active rippling fishing spots, mining veins, harvest nodes, player campfires,
#   Wildkin follower, player heading chevron, and click-to-walk destination flag.
# - Left-click anywhere inside the compass ring to walk smoothly to that world spot via A* pathfinding!
# - Mouse wheel over the minimap adjusts minimap zoom; clicking the 'N' medallion resets zoom.

const CircleMapShader := preload("res://shaders/minimap_circle.gdshader")

var _world_min_x: float = -48.0
var _world_min_z: float = -42.0
var _world_w: float = 96.0
var _world_h: float = 80.0

const WIDGET_W := 214.0
const WIDGET_H := 238.0
const MAP_CENTER := Vector2(107.0, 107.0)
const MAP_RADIUS := 91.0 # 182px crisp circular viewport

var _player: Node3D = null
var _pathfinder: RefCounted = null
var _location_name: String = "Sunmeadow Village"
var _px_per_meter: float = 3.25 # ~56m diameter visible at default zoom
var _pulse_time: float = 0.0
var _hovering_map: bool = false
var _last_flag_xz: Vector2 = Vector2.ZERO
var _has_flag: bool = false
var _poi_icons: Array[Dictionary] = []

var _map_tex: ImageTexture = null
var _map_rect: TextureRect = null
var _map_mat: ShaderMaterial = null
var _overlay_layer: Control = null
var _loc_pill: PanelContainer = null
var _loc_label: Label = null
var _n_btn: Button = null

func _ready() -> void:
	name = "SolaraMinimap"
	_px_per_meter = clampf(GameState.minimap_px_per_meter, 2.2, 5.2)
	custom_minimum_size = Vector2(WIDGET_W, WIDGET_H)
	size = Vector2(WIDGET_W, WIDGET_H)
	mouse_filter = Control.MOUSE_FILTER_PASS

	# 1. Circular Shader-Clipped Cartographic Map Texture
	_map_rect = TextureRect.new()
	_map_rect.name = "CircularMapView"
	_map_rect.position = MAP_CENTER - Vector2(MAP_RADIUS, MAP_RADIUS)
	_map_rect.size = Vector2(MAP_RADIUS * 2.0, MAP_RADIUS * 2.0)
	_map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_mat = ShaderMaterial.new()
	_map_mat.shader = CircleMapShader
	_map_rect.material = _map_mat
	add_child(_map_rect)

	# 2. Live Markers & Ornate Compass Bezel Overlay (drawn on top of circular map!)
	_overlay_layer = Control.new()
	_overlay_layer.name = "MinimapOverlay"
	_overlay_layer.position = Vector2.ZERO
	_overlay_layer.size = Vector2(WIDGET_W, WIDGET_H)
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.draw.connect(_draw_overlay)
	add_child(_overlay_layer)

	# 3. Sculpted 'N' North Compass Medallion on the upper-left rim (click to reset zoom!)
	_n_btn = Button.new()
	_n_btn.text = "N"
	_n_btn.tooltip_text = "North (Click to reset minimap zoom • Scroll wheel to zoom)"
	_n_btn.custom_minimum_size = Vector2(30, 30)
	_n_btn.size = Vector2(30, 30)
	_n_btn.position = MAP_CENTER + Vector2(-81.0, -81.0) - Vector2(15.0, 15.0)
	_n_btn.add_theme_font_size_override("font_size", 14)
	_n_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_n_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.72))
	_n_btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.82, 0.30))
	var n_sb := StyleBoxFlat.new()
	n_sb.bg_color = Color(0.14, 0.10, 0.06, 0.98)
	n_sb.border_color = Color(0.92, 0.74, 0.34)
	n_sb.set_border_width_all(2)
	n_sb.set_corner_radius_all(15)
	var n_sb_hov := n_sb.duplicate() as StyleBoxFlat
	n_sb_hov.bg_color = Color(0.24, 0.17, 0.10, 0.98)
	n_sb_hov.border_color = Color(1.0, 0.88, 0.48)
	_n_btn.add_theme_stylebox_override("normal", n_sb)
	_n_btn.add_theme_stylebox_override("hover", n_sb_hov)
	_n_btn.add_theme_stylebox_override("pressed", n_sb)
	_n_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_n_btn.pressed.connect(func():
		_px_per_meter = 3.25
		GameState.minimap_px_per_meter = _px_per_meter
		AudioManager.confirm()
		if _overlay_layer != null:
			_overlay_layer.queue_redraw()
	)
	add_child(_n_btn)

	# 4. Compact Location Pill centered neatly under the compass bezel
	_loc_pill = PanelContainer.new()
	_loc_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lp_st := StyleBoxFlat.new()
	lp_st.bg_color = Color(0.11, 0.08, 0.05, 0.92)
	lp_st.border_color = Color(0.86, 0.68, 0.34)
	lp_st.set_border_width_all(2)
	lp_st.set_corner_radius_all(10)
	lp_st.content_margin_left = 10
	lp_st.content_margin_right = 10
	lp_st.content_margin_top = 2
	lp_st.content_margin_bottom = 2
	_loc_pill.add_theme_stylebox_override("panel", lp_st)
	_loc_pill.position = Vector2(18, 206)
	_loc_pill.custom_minimum_size = Vector2(178, 24)
	add_child(_loc_pill)

	_loc_label = Label.new()
	_loc_label.text = _location_name
	_loc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loc_label.add_theme_font_size_override("font_size", 12)
	_loc_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.68))
	_loc_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_loc_pill.add_child(_loc_label)

func set_player_ref(p: Node3D) -> void:
	_player = p

func set_location_name(loc: String) -> void:
	_location_name = loc
	if _loc_label != null:
		_loc_label.text = loc

func _polyline_dist(pt: Vector2, pts: Array) -> float:
	var best := 9999.0
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var l2 := ab.length_squared()
		var t := clampf((pt - a).dot(ab) / maxf(0.0001, l2), 0.0, 1.0)
		var d := pt.distance_to(a + ab * t)
		if d < best:
			best = d
	return best

func _paint_river_color(col: Color, rdist: float) -> Color:
	if rdist < 3.15:
		if rdist < 2.25:
			var deep_t := clampf(1.0 - rdist / 2.25, 0.0, 1.0)
			return Color(0.24, 0.62, 0.74, 1.0).lerp(Color(0.16, 0.47, 0.63, 1.0), deep_t)
		elif rdist < 2.75:
			return Color(0.42, 0.74, 0.78, 1.0)
		else:
			var bank_t := clampf((3.15 - rdist) / 0.40, 0.0, 1.0)
			return col.lerp(Color(0.60, 0.56, 0.40, 1.0), bank_t * 0.55)
	return col

func bake_world_map(village_root: Node3D, pathfinder: RefCounted, map_cfg: Dictionary = {}) -> void:
	_pathfinder = pathfinder
	var orig_min: Vector2 = map_cfg.get("world_min", Vector2(-48.0, -42.0))
	var orig_size: Vector2 = map_cfg.get("world_size", Vector2(96.0, 80.0))
	const PAD_M := 30.0 # Render seamless neighbor-zone terrain, roads, rivers & cottages 30m past all borders!
	_world_min_x = orig_min.x - PAD_M
	_world_min_z = orig_min.y - PAD_M
	_world_w = orig_size.x + PAD_M * 2.0
	_world_h = orig_size.y + PAD_M * 2.0
	var tex_w := int(round(_world_w * 3.0)) # 3 px / meter across full padded world + neighbor margins
	var tex_h := int(round(_world_h * 3.0))
	var img := Image.create(tex_w, tex_h, false, Image.FORMAT_RGBA8)

	var splat_res := str(map_cfg.get("splat_path", "res://assets/textures/sunmeadow_splat.png"))
	var splat_path := ProjectSettings.globalize_path(splat_res)
	var splat_img: Image = Image.load_from_file(splat_path) if FileAccess.file_exists(splat_path) else null
	var sw := splat_img.get_width() if splat_img != null else 1
	var sh := splat_img.get_height() if splat_img != null else 1

	# Preload neighbor-zone splat maps so bordering zones appear seamlessly right on the circular minimap!
	var neighbors: Array[Dictionary] = []
	for raw_nb in map_cfg.get("neighbors", []):
		if not (raw_nb is Dictionary):
			continue
		var nb: Dictionary = (raw_nb as Dictionary).duplicate()
		var npath := ProjectSettings.globalize_path(str(nb.get("splat_path", "")))
		var nimg: Image = Image.load_from_file(npath) if (not npath.is_empty() and FileAccess.file_exists(npath)) else null
		nb["_img"] = nimg
		nb["_w"] = nimg.get_width() if nimg != null else 1
		nb["_h"] = nimg.get_height() if nimg != null else 1
		neighbors.append(nb)

	var water_kind := str(map_cfg.get("water_kind", "river"))
	var own_river_pts: Array = map_cfg.get("river_points", [])
	var has_bridges := bool(map_cfg.get("has_bridges", water_kind == "river"))
	var has_fountain := bool(map_cfg.get("has_fountain", water_kind == "river"))
	var has_doors := bool(map_cfg.get("has_doors", water_kind == "river"))
	var pier_rect: Rect2 = map_cfg.get("pier_rect", Rect2())
	var pier_center: Vector2 = map_cfg.get("pier_center", Vector2.ZERO)
	var pier_rot_rad: float = float(map_cfg.get("pier_rot_rad", 0.0))
	var pier_half_len: float = float(map_cfg.get("pier_half_len", 0.0))
	var pier_half_w: float = float(map_cfg.get("pier_half_w", 0.0))
	var is_forest := bool(map_cfg.get("is_forest", false))

	var grass_zones: Array = []
	if _player != null and _player.get("tall_grass_zones") != null:
		grass_zones = _player.get("tall_grass_zones")

	var orig_half_w := orig_size.x * 0.5
	var orig_half_h := orig_size.y * 0.5
	var center_x := orig_min.x + orig_half_w
	var center_z := orig_min.y + orig_half_h

	# 1. Base cartographic terrain pass (active zone + seamless neighbor-zone splats, rivers & woodland borders!)
	for py in range(tex_h):
		var wz := _world_min_z + (float(py) + 0.5) / float(tex_h) * _world_h
		for px in range(tex_w):
			var wx := _world_min_x + (float(px) + 0.5) / float(tex_w) * _world_w

			# Check if this pixel belongs to an adjacent neighbor zone past its seam!
			var active_nb: Dictionary = {}
			for nb in neighbors:
				var side := str(nb.get("side", ""))
				var seam := float(nb.get("seam", 0.0))
				if (side == "west" and wx < seam) or (side == "east" and wx > seam) or (side == "north" and wz < seam) or (side == "south" and wz > seam):
					active_nb = nb
					break

			var grain := sin(wx * 0.75 + wz * 0.42) * 0.018 + cos(wx * 0.35 - wz * 0.85) * 0.014
			var col: Color
			if not active_nb.is_empty():
				var nb_forest := bool(active_nb.get("is_forest", true))
				col = Color(0.30 + grain, 0.50 + grain * 1.1, 0.22 + grain * 0.5, 1.0) if nb_forest else Color(0.35 + grain, 0.56 + grain * 1.2, 0.24 + grain * 0.5, 1.0)
				var nimg: Image = active_nb.get("_img", null)
				if nimg != null:
					var nmin: Vector2 = active_nb.get("world_min", Vector2(-48.0, -48.0))
					var nsize: Vector2 = active_nb.get("world_size", Vector2(96.0, 96.0))
					var noff: Vector2 = active_nb.get("offset", Vector2.ZERO)
					var nlocal := Vector2(wx, wz) - noff
					var nsx := clampi(int((nlocal.x - nmin.x) / nsize.x * float(int(active_nb["_w"]))), 0, int(active_nb["_w"]) - 1)
					var nsy := clampi(int((nlocal.y - nmin.y) / nsize.y * float(int(active_nb["_h"]))), 0, int(active_nb["_h"]) - 1)
					var nspx := nimg.get_pixel(nsx, nsy)
					if nspx.g > 0.06:
						col = col.lerp(Color(0.67, 0.49, 0.30, 1.0), clampf(nspx.g * 1.15, 0.0, 1.0))
					if nspx.r > 0.06:
						col = col.lerp(Color(0.77, 0.73, 0.63, 1.0), clampf(nspx.r * 1.15, 0.0, 1.0))
				var nb_rpts: Array = active_nb.get("river_points", [])
				if not nb_rpts.is_empty():
					col = _paint_river_color(col, _polyline_dist(Vector2(wx, wz), nb_rpts))
				# Gentle subtle cartographic tint across neighbor border so you can still sense the zone boundary!
				col = col.lerp(Color(0.18, 0.24, 0.16, 1.0), 0.14)
				img.set_pixel(px, py, col)
				continue

			# Active zone pixel (or frontier woodland beyond borders with no built neighbor yet)
			var edge_d := maxf(absf(wx - center_x) / maxf(1.0, orig_half_w - 2.0), absf(wz - center_z) / maxf(1.0, orig_half_h - 2.0))
			col = Color(0.32 + grain, 0.53 + grain * 1.1, 0.23 + grain * 0.5, 1.0) if is_forest else Color(0.36 + grain, 0.57 + grain * 1.2, 0.25 + grain * 0.5, 1.0)
			if edge_d > 0.88:
				var dark_t := clampf((edge_d - 0.88) / 0.35, 0.0, 1.0)
				col = col.lerp(Color(0.17, 0.33, 0.15, 1.0), dark_t * 0.62)

			# Tall Grass Wilderness patches (rich olive-emerald meadow tufts)
			for gz in grass_zones:
				if (gz as Rect2).has_point(Vector2(wx, wz)):
					var tuft := 0.05 if ((px + py * 3) % 5 == 0) else 0.0
					col = Color(0.25 + tuft, 0.46 + tuft, 0.18, 1.0)
					break

			# Splat Roads (R = Cobblestone Plaza/Clearing, G = Dirt Trails & Paths!)
			if splat_img != null:
				var sx := clampi(int((wx - orig_min.x) / orig_size.x * float(sw)), 0, sw - 1)
				var sy := clampi(int((wz - orig_min.y) / orig_size.y * float(sh)), 0, sh - 1)
				var spx := splat_img.get_pixel(sx, sy)
				if spx.g > 0.06:
					var dt := clampf(spx.g * 1.15, 0.0, 1.0)
					col = col.lerp(Color(0.69, 0.51, 0.31, 1.0), dt)
				if spx.r > 0.06:
					var ct := clampf(spx.r * 1.15, 0.0, 1.0)
					var stone_var := 0.025 if ((px / 2 + py / 2) % 2 == 0) else -0.015
					col = col.lerp(Color(0.79 + stone_var, 0.75 + stone_var, 0.65 + stone_var, 1.0), ct)

			# Water rendering: River OR Woodland Pond!
			if not own_river_pts.is_empty():
				col = _paint_river_color(col, _polyline_dist(Vector2(wx, wz), own_river_pts))
			elif water_kind == "river" and pathfinder != null and pathfinder.has_method("_river_dist_at"):
				col = _paint_river_color(col, float(pathfinder._river_dist_at(wx, wz)))
			elif water_kind == "pond" and pathfinder != null and pathfinder.has_method("pond_norm_dist"):
				var pd: float = pathfinder.pond_norm_dist(wx, wz)
				if pd < 1.18:
					if pd < 0.85:
						var deep_p := clampf(1.0 - pd / 0.85, 0.0, 1.0)
						col = Color(0.22, 0.58, 0.72, 1.0).lerp(Color(0.13, 0.42, 0.58, 1.0), deep_p)
					elif pd < 1.02:
						col = Color(0.40, 0.73, 0.78, 1.0)
					else:
						var shore_t := clampf((1.18 - pd) / 0.16, 0.0, 1.0)
						col = col.lerp(Color(0.62, 0.57, 0.41, 1.0), shore_t * 0.58)

			# Wooden Fishing Pier over pond water (supports angled OR axis-aligned pier)!
			if pier_half_len > 0.1 and pier_half_w > 0.1:
				var pdir_x := Vector2(cos(pier_rot_rad), -sin(pier_rot_rad))
				var pdir_z := Vector2(sin(pier_rot_rad), cos(pier_rot_rad))
				var prel := Vector2(wx, wz) - pier_center
				var plx := prel.dot(pdir_x)
				var plz := prel.dot(pdir_z)
				if absf(plx) <= pier_half_len and absf(plz) <= pier_half_w:
					var edge_p := (pier_half_len - absf(plx) < 0.28) or (pier_half_w - absf(plz) < 0.25)
					col = Color(0.44, 0.29, 0.16, 1.0) if edge_p else Color(0.68, 0.49, 0.30, 1.0)
			elif pier_rect.size.x > 0.1 and pier_rect.has_point(Vector2(wx, wz)):
				var edge_p := (wx - pier_rect.position.x < 0.25) or (pier_rect.end.x - wx < 0.25) or (wz - pier_rect.position.y < 0.25) or (pier_rect.end.y - wz < 0.25)
				col = Color(0.44, 0.29, 0.16, 1.0) if edge_p else Color(0.68, 0.49, 0.30, 1.0)

			# Arched Stone or Wooden Bridges cleanly drawn over the river!
			if has_bridges:
				var map_bridges: Array = map_cfg.get("bridges", [])
				if map_bridges.is_empty():
					map_bridges = [
						{"c": Vector2(-11.2, 10.4), "a": deg_to_rad(42.0), "half_len": 5.4, "half_w": 1.75, "wood": false},
						{"c": Vector2(11.2, 10.4), "a": deg_to_rad(-42.0), "half_len": 5.4, "half_w": 1.75, "wood": false},
					]
				for br in map_bridges:
					var bc: Vector2 = br["c"]
					var bang: float = float(br["a"])
					var bhl: float = float(br.get("half_len", 5.4))
					var bhw: float = float(br.get("half_w", 1.75))
					var is_wood: bool = bool(br.get("wood", false))
					var rel := Vector2(wx, wz) - bc
					var lx := rel.x * cos(bang) - rel.y * sin(bang)
					var lz := rel.x * sin(bang) + rel.y * cos(bang)
					if absf(lx) <= bhl and absf(lz) <= bhw:
						if absf(lz) >= bhw - 0.44:
							col = Color(0.42, 0.27, 0.14, 1.0) if is_wood else Color(0.40, 0.36, 0.31, 1.0)
						else:
							col = Color(0.69, 0.50, 0.30, 1.0) if is_wood else Color(0.79, 0.74, 0.64, 1.0)

			# Central Village Fountain in the heart of the Cobblestone Plaza
			if has_fountain:
				var fd := Vector2(wx, wz).distance_to(Vector2(0.0, -1.2))
				if fd < 2.05:
					if fd < 1.45:
						col = Color(0.32, 0.72, 0.88, 1.0)
					else:
						col = Color(0.86, 0.82, 0.74, 1.0)

			img.set_pixel(px, py, col)

	# 2. Paint all Building Roof Footprints directly from live scene StaticBody3D boxes & record crisp POI landmark icons!
	_poi_icons.clear()
	if village_root != null:
		var b_grp := village_root.get_node_or_null("Buildings")
		if b_grp != null:
			_paint_group_boxes(img, b_grp, Color(0.68, 0.33, 0.22, 1.0), Color(0.30, 0.16, 0.10, 1.0), true)
			_collect_building_poi_icons(b_grp)
		var m_grp := village_root.get_node_or_null("MarketSquare")
		if m_grp != null:
			_paint_group_boxes(img, m_grp, Color(0.76, 0.56, 0.28, 1.0), Color(0.34, 0.22, 0.10, 1.0), false)
			var ws := m_grp.get_node_or_null("WaystoneObelisk") as Node3D
			if ws != null:
				_poi_icons.append({
					"pos": Vector2(ws.global_position.x, ws.global_position.z),
					"icon": "waystone",
					"label": "Sunmeadow Waystone",
				})
	if has_doors:
		# Carpenter Rowan's outdoor Woodcutting Axes stand south of the east bridge
		_poi_icons.append({
			"pos": Vector2(18.8, 19.4),
			"icon": "woodcutting",
			"label": "Carpenter Rowan (Woodcutting Axes)",
		})
	for p_cfg in map_cfg.get("poi_icons", []):
		if p_cfg is Dictionary:
			_poi_icons.append(p_cfg)

	# 2B. Paint extra route cabins/shacks AND mirrored neighboring village cottages right onto the minimap!
	var extra_blds: Array = map_cfg.get("extra_buildings", [])
	for nb in neighbors:
		for nb_b in nb.get("buildings", []):
			extra_blds.append(nb_b)
	for eb in extra_blds:
		if eb is Dictionary:
			var ec: Vector2 = eb.get("pos", Vector2.ZERO)
			var eh: Vector2 = eb.get("half", Vector2(2.4, 1.8))
			var ecol: Color = eb.get("col", Color(0.60, 0.40, 0.24, 1.0))
			var erot: float = deg_to_rad(float(eb.get("rot_deg", 0.0)))
			_paint_oriented_box(img, Transform3D(Basis(Vector3.UP, erot), Vector3(ec.x, 0.0, ec.y)), eh.x, eh.y, ecol, Color(0.28, 0.16, 0.09, 1.0), true)

	# 3. Paint subtle golden doorway notches for enterable buildings (Sunmeadow only)!
	if has_doors:
		for d in GameState.BUILDING_DOORS:
			var dxz: Vector2 = d["door_xz"]
			_paint_disc_px(img, dxz, 0.65, Color(1.0, 0.86, 0.36, 1.0), Color(0.30, 0.18, 0.06, 1.0))

	# 4. Paint subtle warm trailhead gate chevrons if configured!
	for gate in map_cfg.get("gate_markers", []):
		if gate is Dictionary:
			_paint_disc_px(img, gate.get("pos", Vector2.ZERO), 1.05, Color(1.0, 0.86, 0.38, 1.0), Color(0.32, 0.20, 0.08, 1.0))

	_map_tex = ImageTexture.create_from_image(img)
	if _map_rect != null:
		_map_rect.texture = _map_tex

func _infer_building_map_style(sb: StaticBody3D, default_fill: Color, default_border: Color) -> Dictionary:
	# Inspect the actual parent building node & its painted Sprite3D (texture + flip_h)
	# so every house on the minimap matches its true 3/4 isometric angle, roof hue & trim!
	var parent_n := sb.get_parent()
	var combined_name: String = (str(sb.name) + " " + (str(parent_n.name) if parent_n != null else "")).to_lower()
	var tex_name := ""
	var is_flipped := false
	if parent_n != null:
		for sib in parent_n.get_children():
			if sib is Sprite3D:
				var sp := sib as Sprite3D
				if sp.texture != null:
					tex_name = sp.texture.resource_path.get_file().to_lower()
				is_flipped = sp.flip_h
				break

	var yaw_deg := 0.0
	var fill := default_fill
	var border := default_border
	var ridge_col := Color(0.86, 0.72, 0.48, 1.0)
	var scale_xz := Vector2(1.0, 1.0)

	if "guildhall" in combined_name or "guildhall" in tex_name:
		yaw_deg = -24.0
		fill = Color(0.32, 0.44, 0.58, 1.0) # Slate-blue tiled Guildhall roof
		border = Color(0.16, 0.22, 0.30, 1.0)
		ridge_col = Color(0.82, 0.64, 0.36, 1.0)
		scale_xz = Vector2(0.96, 1.04)
	elif "sanctuary" in combined_name or "lodge" in combined_name or "lodge" in tex_name:
		yaw_deg = 24.0
		fill = Color(0.76, 0.36, 0.20, 1.0) # Warm terracotta Sanctuary Lodge roof
		border = Color(0.20, 0.36, 0.22, 1.0) # Emerald-timber eaves trim!
		ridge_col = Color(0.92, 0.72, 0.46, 1.0)
		scale_xz = Vector2(0.96, 1.04)
	elif "outfitter" in combined_name or "cottage-blue" in tex_name:
		yaw_deg = -26.0
		fill = Color(0.35, 0.48, 0.60, 1.0) # Slate-blue Tackle Shop shingles
		border = Color(0.18, 0.26, 0.34, 1.0)
		ridge_col = Color(0.76, 0.82, 0.88, 1.0)
	elif "bakery" in combined_name or "talia" in combined_name or "redtile-front" in tex_name:
		yaw_deg = -14.0
		fill = Color(0.80, 0.36, 0.22, 1.0) # Terracotta Hearth Bakery tiles
		border = Color(0.34, 0.16, 0.10, 1.0)
		ridge_col = Color(0.92, 0.68, 0.42, 1.0)
	elif "barn" in combined_name or "barn" in tex_name:
		yaw_deg = -24.0
		fill = Color(0.50, 0.31, 0.21, 1.0) # Weathered cedar gambrel roof
		border = Color(0.64, 0.16, 0.14, 1.0) # Classic crimson red barn walls!
		ridge_col = Color(0.74, 0.56, 0.38, 1.0)
		scale_xz = Vector2(0.96, 1.04)
	elif "mossstone" in tex_name or "pip" in combined_name:
		yaw_deg = -26.0 if is_flipped else 26.0
		fill = Color(0.42, 0.56, 0.32, 1.0) # Mossy sage-green slate shingles
		border = Color(0.22, 0.30, 0.16, 1.0)
		ridge_col = Color(0.74, 0.66, 0.46, 1.0)
	elif "shingle-right" in tex_name or "rowan" in combined_name:
		yaw_deg = 26.0 if is_flipped else -26.0
		fill = Color(0.56, 0.40, 0.26, 1.0) # Warm cedar-shingle cottage roof
		border = Color(0.28, 0.18, 0.11, 1.0)
		ridge_col = Color(0.80, 0.66, 0.46, 1.0)
	elif "thatch-left" in tex_name:
		yaw_deg = 26.0 if is_flipped else -26.0
		fill = Color(0.83, 0.68, 0.32, 1.0) # Golden straw thatch cottage roof
		border = Color(0.42, 0.31, 0.14, 1.0)
		ridge_col = Color(0.96, 0.86, 0.54, 1.0)

	return {
		"yaw_rad": deg_to_rad(yaw_deg),
		"fill": fill,
		"border": border,
		"ridge": ridge_col,
		"scale_xz": scale_xz,
	}

func _paint_group_boxes(img: Image, node: Node, fill_col: Color, border_col: Color, is_building: bool) -> void:
	if node is StaticBody3D:
		var sb := node as StaticBody3D
		for child in sb.get_children():
			if child is CollisionShape3D and child.shape is BoxShape3D:
				var cs := child as CollisionShape3D
				var bs := cs.shape as BoxShape3D
				if is_building and (bs.size.x < 1.8 or bs.size.z < 1.8):
					continue
				if not is_building and (bs.size.x < 1.0 or bs.size.z < 1.0 or bs.size.x > 6.0):
					continue
				if is_building:
					var st := _infer_building_map_style(sb, fill_col, border_col)
					var xf := cs.global_transform
					var yaw_r := float(st["yaw_rad"])
					if absf(yaw_r) > 0.001:
						xf = Transform3D(xf.basis * Basis(Vector3.UP, yaw_r), xf.origin)
					var sc: Vector2 = st["scale_xz"]
					_paint_oriented_box(img, xf, bs.size.x * 0.5 * sc.x, bs.size.z * 0.5 * sc.y, st["fill"], st["border"], true, st["ridge"])
				else:
					# Market stalls & awnings: warm striped canvas accents!
					var pnm: String = (str(sb.get_parent().name) if sb.get_parent() != null else str(sb.name)).to_lower()
					var scol := fill_col
					if "herb" in pnm or "bram" in pnm:
						scol = Color(0.36, 0.60, 0.34, 1.0)
					elif "grocer" in pnm or "claire" in pnm:
						scol = Color(0.80, 0.42, 0.24, 1.0)
					_paint_oriented_box(img, cs.global_transform, bs.size.x * 0.5, bs.size.z * 0.5, scol, border_col, false)
	for c in node.get_children():
		_paint_group_boxes(img, c, fill_col, border_col, is_building)

func _collect_building_poi_icons(b_grp: Node) -> void:
	# Map each important village building directly to its live roof center so icons sit dead-center on every roof!
	var poi_map := {
		"wildboundguildhall": {"icon": "guildhall",    "label": "Wayfarer Guildhall"},
		"sanctuarylodge":     {"icon": "healer",       "label": "Sanctuary Lodge (Wildkin Healer)"},
		"outfittershop":      {"icon": "fishing_shop", "label": "Hook & Line Tackle (Fishing Store)"},
		"taliabakery":        {"icon": "bakery",       "label": "Baker Talia's Hearth Bakery"},
		"yourhomecottage":    {"icon": "home",         "label": "Family Home (Bed & 50-Slot Chest)"},
		"kaelcottage":        {"icon": "cooking",      "label": "Grandma Maren's Hearth Kitchen (Cooking)"},
		"orincottage":        {"icon": "library",      "label": "Keeper Orin's Lore Library (Books)"},
		"ferncottage":        {"icon": "harvesting",   "label": "Herbalist Fern's Cottage (Harvesting)"},
		"pipcottage":         {"icon": "mill",         "label": "Miller Pip's Mill & Pantry (Flour & Grains)"},
		"sunmeadowredbarn":   {"icon": "dairy",        "label": "Sunmeadow Red Barn (Milk, Eggs & Dairy)"},
		"sunmeadowwindmill":  {"icon": "windmill",     "label": "Sunmeadow Windmill (Grain Mill)"},
	}
	for bnode in b_grp.get_children():
		var key := str(bnode.name).to_lower()
		if not poi_map.has(key):
			continue
		var spec: Dictionary = poi_map[key]
		var center_xz := Vector2.ZERO
		var found_pos := false
		for sub in bnode.get_children():
			if sub is StaticBody3D:
				for cs in sub.get_children():
					if cs is CollisionShape3D and cs.shape is BoxShape3D:
						var bs := cs.shape as BoxShape3D
						if bs.size.x >= 1.8 and bs.size.z >= 1.8:
							center_xz = Vector2(cs.global_position.x, cs.global_position.z)
							found_pos = true
							break
			if found_pos:
				break
		if not found_pos and bnode is Node3D:
			var gp := (bnode as Node3D).global_position
			center_xz = Vector2(gp.x, gp.z)
			found_pos = true
		if found_pos:
			_poi_icons.append({
				"pos": center_xz,
				"icon": str(spec["icon"]),
				"label": str(spec["label"]),
			})

func _paint_oriented_box(img: Image, xform: Transform3D, hx: float, hz: float, fill_col: Color, border_col: Color, pitched_roof: bool = false, ridge_col: Color = Color(0.92, 0.80, 0.56, 1.0)) -> void:
	var tw := img.get_width()
	var th := img.get_height()
	var c := xform.origin
	var max_r := sqrt(hx * hx + hz * hz) + 1.3
	var x0 := clampi(int(floor((c.x - max_r - _world_min_x) / _world_w * float(tw))), 0, tw - 1)
	var x1 := clampi(int(ceil((c.x + max_r - _world_min_x) / _world_w * float(tw))), 0, tw - 1)
	var y0 := clampi(int(floor((c.z - max_r - _world_min_z) / _world_h * float(th))), 0, th - 1)
	var y1 := clampi(int(ceil((c.z + max_r - _world_min_z) / _world_h * float(th))), 0, th - 1)
	var inv := xform.affine_inverse()

	# Soft cartographic ground drop shadow slightly SE beneath pitched buildings!
	if pitched_roof:
		var sh_inv := Transform3D(xform.basis, c + Vector3(0.52, 0.0, 0.62)).affine_inverse()
		for py in range(y0, y1 + 1):
			var wz := _world_min_z + (float(py) + 0.5) / float(th) * _world_h
			for px in range(x0, x1 + 1):
				var wx := _world_min_x + (float(px) + 0.5) / float(tw) * _world_w
				var slp := sh_inv * Vector3(wx, c.y, wz)
				if absf(slp.x) <= hx and absf(slp.z) <= hz:
					var base_c := img.get_pixel(px, py)
					img.set_pixel(px, py, base_c.lerp(Color(0.08, 0.10, 0.06, 1.0), 0.34))

	for py in range(y0, y1 + 1):
		var wz := _world_min_z + (float(py) + 0.5) / float(th) * _world_h
		for px in range(x0, x1 + 1):
			var wx := _world_min_x + (float(px) + 0.5) / float(tw) * _world_w
			var lp := inv * Vector3(wx, c.y, wz)
			if absf(lp.x) <= hx and absf(lp.z) <= hz:
				var is_edge := (hx - absf(lp.x) < 0.36) or (hz - absf(lp.z) < 0.36)
				if is_edge:
					img.set_pixel(px, py, border_col)
				elif pitched_roof:
					# Two-tone pitched gable roof: sunlit upper slope, shaded lower slope & crisp timber ridge beam!
					if absf(lp.z) < 0.28:
						img.set_pixel(px, py, ridge_col)
					elif lp.z < 0.0:
						var slope_t := clampf(-lp.z / maxf(0.1, hz), 0.0, 1.0)
						img.set_pixel(px, py, fill_col.lightened(0.11 - slope_t * 0.04))
					else:
						var slope_t := clampf(lp.z / maxf(0.1, hz), 0.0, 1.0)
						img.set_pixel(px, py, fill_col.darkened(0.10 + slope_t * 0.09))
				else:
					var stripe := 0.07 if (int(floor((lp.x + hx) * 1.5)) % 2 == 0) else -0.05
					img.set_pixel(px, py, Color(clampf(fill_col.r + stripe, 0.0, 1.0), clampf(fill_col.g + stripe, 0.0, 1.0), clampf(fill_col.b + stripe, 0.0, 1.0), 1.0))

func _paint_disc_px(img: Image, center_xz: Vector2, r_m: float, fill_col: Color, border_col: Color) -> void:
	var tw := img.get_width()
	var th := img.get_height()
	var x0 := clampi(int(floor((center_xz.x - r_m - 0.3 - _world_min_x) / _world_w * float(tw))), 0, tw - 1)
	var x1 := clampi(int(ceil((center_xz.x + r_m + 0.3 - _world_min_x) / _world_w * float(tw))), 0, tw - 1)
	var y0 := clampi(int(floor((center_xz.y - r_m - 0.3 - _world_min_z) / _world_h * float(th))), 0, th - 1)
	var y1 := clampi(int(ceil((center_xz.y + r_m + 0.3 - _world_min_z) / _world_h * float(th))), 0, th - 1)
	for py in range(y0, y1 + 1):
		var wz := _world_min_z + (float(py) + 0.5) / float(th) * _world_h
		for px in range(x0, x1 + 1):
			var wx := _world_min_x + (float(px) + 0.5) / float(tw) * _world_w
			var d := Vector2(wx, wz).distance_to(center_xz)
			if d <= r_m:
				img.set_pixel(px, py, fill_col if d <= r_m - 0.22 else border_col)

func _is_indoors() -> bool:
	return _player != null and bool(_player.get("is_interior_mode"))

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta
	var indoors := _is_indoors()
	if _map_rect != null:
		_map_rect.visible = not indoors
	if not indoors and _player != null and _map_mat != null:
		var px := _player.global_position.x
		var pz := _player.global_position.z
		var u := (px - _world_min_x) / _world_w
		var v := (pz - _world_min_z) / _world_h
		var rad_m := MAP_RADIUS / _px_per_meter
		_map_mat.set_shader_parameter("uv_center", Vector2(u, v))
		_map_mat.set_shader_parameter("uv_radius", Vector2(rad_m / _world_w, rad_m / _world_h))
		# Keep waypoint flag synced with live player click-to-walk state!
		if _player.has_method("get_click_target_info"):
			var info: Dictionary = _player.call("get_click_target_info")
			_has_flag = bool(info.get("active", false))
			if _has_flag:
				_last_flag_xz = info.get("dest_xz", Vector2.ZERO)
		else:
			_has_flag = false
	else:
		_has_flag = false

	if _overlay_layer != null:
		_overlay_layer.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		var inside := m.position.distance_to(MAP_CENTER) <= MAP_RADIUS
		if inside != _hovering_map:
			_hovering_map = inside
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (inside and not _is_indoors()) else Control.CURSOR_ARROW
		if inside and not _is_indoors() and _player != null:
			var p_xz := Vector2(_player.global_position.x, _player.global_position.z)
			var hit_lbl := ""
			var best_d := 12.5
			for poi in _poi_icons:
				var mp := _world_to_minimap(poi["pos"], p_xz)
				var d := m.position.distance_to(mp)
				if d < best_d:
					best_d = d
					hit_lbl = str(poi.get("label", ""))
			if hit_lbl.is_empty():
				var inters_h = _player.get("interactables")
				if inters_h is Array:
					var best_nd := 9.5
					for it_h in inters_h:
						var kh := str(it_h.get("kind", ""))
						if kh == "door" or kh == "bench":
							continue
						if not bool(it_h.get("active", true)):
							continue
						var mhp := _world_to_minimap(it_h["pos_xz"], p_xz)
						var dh := m.position.distance_to(mhp)
						if dh < best_nd:
							best_nd = dh
							hit_lbl = str(it_h.get("label", ""))
			tooltip_text = hit_lbl if not hit_lbl.is_empty() else "Left-click to walk • Scroll wheel to zoom"
		else:
			tooltip_text = ""
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var inside := mb.position.distance_to(MAP_CENTER) <= MAP_RADIUS + 4.0
		if not inside:
			return
		# Always consume mouse events inside the compass ring so they NEVER leak into 3D world click/zoom!
		accept_event()
		if not mb.pressed:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_px_per_meter = clampf(_px_per_meter + 0.35, 2.2, 5.2)
			GameState.minimap_px_per_meter = _px_per_meter
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_px_per_meter = clampf(_px_per_meter - 0.35, 2.2, 5.2)
			GameState.minimap_px_per_meter = _px_per_meter
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and not _is_indoors() and _player != null:
			if bool(_player.get("input_locked")):
				return
			var delta_px := mb.position - MAP_CENTER
			var target_xz := Vector2(
				_player.global_position.x + delta_px.x / _px_per_meter,
				_player.global_position.z + delta_px.y / _px_per_meter
			)
			if _player.has_method("walk_to_minimap_xz"):
				var res: Dictionary = _player.call("walk_to_minimap_xz", target_xz)
				if bool(res.get("ok", false)):
					_has_flag = true
					_last_flag_xz = res.get("dest_xz", target_xz)
					AudioManager.confirm()

func _world_to_minimap(world_xz: Vector2, p_xz: Vector2) -> Vector2:
	return MAP_CENTER + (world_xz - p_xz) * _px_per_meter

func _draw_overlay() -> void:
	if _overlay_layer == null:
		return
	var c := _overlay_layer
	var indoors := _is_indoors()

	if indoors:
		# Warm dark interior compass medallion when inside a house/guildhall
		c.draw_circle(MAP_CENTER, MAP_RADIUS, Color(0.14, 0.11, 0.08, 0.94))
		c.draw_arc(MAP_CENTER, MAP_RADIUS - 14.0, 0.0, TAU, 48, Color(0.62, 0.48, 0.24, 0.40), 1.5, true)
		var f := ThemeDB.fallback_font
		c.draw_string(f, MAP_CENTER + Vector2(-36.0, 5.0), "INDOORS", HORIZONTAL_ALIGNMENT_CENTER, 72.0, 13, Color(0.92, 0.80, 0.50, 0.88))
	elif _player != null:
		var p_xz := Vector2(_player.global_position.x, _player.global_position.z)
		var clip_r := MAP_RADIUS - 5.0

		# 1. Live World Markers (Timber Trees, Harvest Nodes, Mining Veins, Fishing Spots, Campfires, NPCs!)
		var inters = _player.get("interactables")
		if inters is Array:
			# First pass: crisp mini tree emblems so choppable trees are immediately recognizable!
			for item in inters:
				var k := str(item.get("kind", ""))
				if k != "timber_tree":
					continue
				var mp := _world_to_minimap(item["pos_xz"], p_xz)
				if mp.distance_to(MAP_CENTER) > clip_r - 2.0:
					continue
				_draw_minimap_tree_emblem(c, mp, str(item.get("species_id", "meadow_birch")), bool(item.get("is_felled", false)))

			# Second pass: resource nodes, campfires, fishing spots, NPCs!
			for item in inters:
				var k := str(item.get("kind", ""))
				if k == "timber_tree" or k == "door" or k == "bench":
					continue
				if not bool(item.get("active", true)):
					continue
				var mp := _world_to_minimap(item["pos_xz"], p_xz)
				if mp.distance_to(MAP_CENTER) > clip_r - 2.0:
					continue
				if k == "npc" or bool(item.get("is_npc", false)):
					c.draw_circle(mp, 4.2, Color(0.18, 0.11, 0.04, 0.95))
					c.draw_circle(mp, 3.0, Color(1.0, 0.86, 0.26, 1.0))
				elif k == "fishing":
					# Crisp little storybook fish icon on the minimap (no plain blue circles!)
					var f_bob := sin(_pulse_time * 3.0 + mp.x * 0.2) * 0.7
					var fp := mp + Vector2(0.0, f_bob)
					var body_out := PackedVector2Array([
						fp + Vector2(-6.0, 0.0), fp + Vector2(-3.0, -3.5), fp + Vector2(2.2, -2.8),
						fp + Vector2(5.2, 0.0), fp + Vector2(2.2, 2.8), fp + Vector2(-3.0, 3.5),
					])
					var tail_out := PackedVector2Array([
						fp + Vector2(4.0, 0.0), fp + Vector2(7.6, -3.6), fp + Vector2(6.5, 0.0), fp + Vector2(7.6, 3.6),
					])
					c.draw_colored_polygon(body_out, Color(0.05, 0.20, 0.34, 0.96))
					c.draw_colored_polygon(tail_out, Color(0.05, 0.20, 0.34, 0.96))
					var body_in := PackedVector2Array([
						fp + Vector2(-4.8, 0.0), fp + Vector2(-2.4, -2.4), fp + Vector2(1.8, -1.9),
						fp + Vector2(4.0, 0.0), fp + Vector2(1.8, 1.9), fp + Vector2(-2.4, 2.4),
					])
					var tail_in := PackedVector2Array([
						fp + Vector2(4.2, 0.0), fp + Vector2(6.6, -2.5), fp + Vector2(5.7, 0.0), fp + Vector2(6.6, 2.5),
					])
					c.draw_colored_polygon(body_in, Color(0.42, 0.92, 1.0, 1.0))
					c.draw_colored_polygon(tail_in, Color(0.32, 0.80, 0.98, 1.0))
					c.draw_circle(fp + Vector2(-2.2, -0.5), 0.9, Color(0.04, 0.10, 0.18, 1.0))
				elif k == "mining_vein":
					_draw_minimap_ore_emblem(c, mp, str(item.get("species_id", "copper_vein")))
				elif k == "harvest_node":
					_draw_minimap_harvest_emblem(c, mp, str(item.get("species_id", "")), bool(item.get("is_depleted", false)))
				elif k == "cooking_fire":
					var fl := 0.85 + 0.15 * sin(_pulse_time * 9.0)
					c.draw_circle(mp, 4.6 * fl, Color(0.35, 0.10, 0.02, 0.90))
					c.draw_circle(mp, 3.2 * fl, Color(1.0, 0.56, 0.14, 1.0))
					c.draw_circle(mp, 1.5, Color(1.0, 0.94, 0.54, 1.0))

		# 1B. Crisp OSRS-Style Building & Landmark Icons (Guildhall, Healer, Fishing Store, Bakery, Forge, Home, Cooking, Harvesting, Library, Waystone, etc.)
		for poi in _poi_icons:
			var pmp := _world_to_minimap(poi["pos"], p_xz)
			if pmp.distance_to(MAP_CENTER) > clip_r - 3.0:
				continue
			_draw_poi_icon(c, pmp, str(poi.get("icon", "")))

		# 2. Wildkin Follower subtle dot
		var froot = _player.get("_follower_root")
		if froot is Node3D and (froot as Node3D).visible:
			var fpos := (froot as Node3D).global_position
			var fmp := _world_to_minimap(Vector2(fpos.x, fpos.z), p_xz)
			if fmp.distance_to(MAP_CENTER) <= clip_r:
				c.draw_circle(fmp, 3.2, Color(0.10, 0.20, 0.14, 0.92))
				c.draw_circle(fmp, 2.1, Color(0.68, 0.98, 0.82, 1.0))

		# 3. Active Click-to-Walk Destination Flag (classic red & gold pennant!)
		if _has_flag:
			var fmp := _world_to_minimap(_last_flag_xz, p_xz)
			var clamped := false
			var off := fmp - MAP_CENTER
			if off.length() > clip_r - 4.0:
				fmp = MAP_CENTER + off.normalized() * (clip_r - 4.0)
				clamped = true
			var ring_r := 4.5 + sin(_pulse_time * 6.5) * 1.5
			c.draw_arc(fmp, ring_r, 0.0, TAU, 18, Color(1.0, 0.86, 0.30, 0.85), 1.5, true)
			if not clamped:
				# Crisp dark-outlined flagpole + crimson pennant right on destination!
				c.draw_line(fmp + Vector2(0.0, 1.0), fmp + Vector2(0.0, -13.0), Color(0.16, 0.10, 0.05, 0.95), 3.0, true)
				c.draw_line(fmp + Vector2(0.0, 1.0), fmp + Vector2(0.0, -12.5), Color(1.0, 0.88, 0.44, 1.0), 1.4, true)
				var pen := PackedVector2Array([
					fmp + Vector2(0.5, -13.0),
					fmp + Vector2(10.5, -9.5),
					fmp + Vector2(0.5, -6.0),
				])
				c.draw_colored_polygon(pen, Color(0.92, 0.22, 0.18, 1.0))
				c.draw_polyline(PackedVector2Array([pen[0], pen[1], pen[2], pen[0]]), Color(0.28, 0.06, 0.04, 0.95), 1.1, true)
			else:
				c.draw_circle(fmp, 4.0, Color(0.94, 0.24, 0.18, 1.0))
				c.draw_circle(fmp, 2.0, Color(1.0, 0.90, 0.44, 1.0))

		# 3B. Client-Only Tracked Quest Gold Diamond / Rim Pointer!
		if _player.get("tracked_quest_has_target") == true:
			var tq_xz: Vector2 = _player.get("tracked_quest_world_xz")
			var qmp := _world_to_minimap(tq_xz, p_xz)
			var qoff := qmp - MAP_CENTER
			var q_clamped := false
			if qoff.length() > clip_r - 5.0:
				qmp = MAP_CENTER + qoff.normalized() * (clip_r - 5.0)
				q_clamped = true
			var qp_r := 5.2 + sin(_pulse_time * 6.0) * 1.4
			c.draw_arc(qmp, qp_r + 2.2, 0.0, TAU, 20, Color(1.0, 0.88, 0.28, 0.82), 1.6, true)
			var q_dir := qoff.normalized() if qoff.length() > 0.01 else Vector2(0.0, -1.0)
			var q_perp := Vector2(-q_dir.y, q_dir.x)
			if q_clamped:
				var tri_o := PackedVector2Array([
					qmp + q_dir * 7.5,
					qmp - q_dir * 4.5 + q_perp * 5.5,
					qmp - q_dir * 4.5 - q_perp * 5.5,
				])
				var tri_i := PackedVector2Array([
					qmp + q_dir * 5.5,
					qmp - q_dir * 3.2 + q_perp * 3.8,
					qmp - q_dir * 3.2 - q_perp * 3.8,
				])
				c.draw_colored_polygon(tri_o, Color(0.18, 0.10, 0.02, 0.96))
				c.draw_colored_polygon(tri_i, Color(1.0, 0.90, 0.28, 1.0))
			else:
				var dm_o := PackedVector2Array([
					qmp + Vector2(0.0, -6.8), qmp + Vector2(5.8, 0.0),
					qmp + Vector2(0.0, 6.8),  qmp + Vector2(-5.8, 0.0),
				])
				var dm_i := PackedVector2Array([
					qmp + Vector2(0.0, -4.8), qmp + Vector2(4.0, 0.0),
					qmp + Vector2(0.0, 4.8),  qmp + Vector2(-4.0, 0.0),
				])
				c.draw_colored_polygon(dm_o, Color(0.18, 0.10, 0.02, 0.96))
				c.draw_colored_polygon(dm_i, Color(1.0, 0.90, 0.28, 1.0))

		# 4. Player Position Marker (Dead Center — crisp Solara ivory-gold directional chevron!)
		var yaw := 0.0
		if _player.has_method("get_facing_yaw"):
			yaw = float(_player.call("get_facing_yaw"))
		# Godot yaw: atan2(dx, dz), so heading vector in screen XZ is (sin(yaw), cos(yaw))
		var fwd := Vector2(sin(yaw), cos(yaw)).normalized()
		var right := Vector2(-fwd.y, fwd.x)
		var p_outer := PackedVector2Array([
			MAP_CENTER + fwd * 8.0,
			MAP_CENTER - fwd * 5.2 + right * 5.8,
			MAP_CENTER - fwd * 2.2,
			MAP_CENTER - fwd * 5.2 - right * 5.8,
		])
		var p_inner := PackedVector2Array([
			MAP_CENTER + fwd * 6.0,
			MAP_CENTER - fwd * 3.8 + right * 4.0,
			MAP_CENTER - fwd * 1.4,
			MAP_CENTER - fwd * 3.8 - right * 4.0,
		])
		c.draw_colored_polygon(p_outer, Color(0.14, 0.09, 0.04, 0.98))
		c.draw_colored_polygon(p_inner, Color(1.0, 0.97, 0.84, 1.0))

	# 5. Ornate Bronze & Solara-Gold Double Compass Bezel Ring (matches our Tab Dock & Tool Belt!)
	c.draw_arc(MAP_CENTER, MAP_RADIUS + 5.5, 0.0, TAU, 72, Color(0.08, 0.06, 0.04, 0.88), 7.5, true)
	c.draw_arc(MAP_CENTER, MAP_RADIUS + 4.0, 0.0, TAU, 72, Color(0.88, 0.70, 0.34, 1.0), 2.8, true)
	c.draw_arc(MAP_CENTER, MAP_RADIUS + 0.5, 0.0, TAU, 72, Color(0.42, 0.30, 0.14, 0.95), 2.2, true)
	c.draw_arc(MAP_CENTER, MAP_RADIUS - 1.2, 0.0, TAU, 72, Color(1.0, 0.88, 0.48, 0.45), 1.0, true)

	# 8 subtle cardinal & intercardinal compass tick pips around the bronze bezel
	for i in range(8):
		var a := float(i) * PI * 0.25
		var is_card := (i % 2 == 0)
		var r0 := MAP_RADIUS + (1.5 if is_card else 2.2)
		var r1 := MAP_RADIUS + (6.2 if is_card else 5.0)
		var p0 := MAP_CENTER + Vector2(cos(a), sin(a)) * r0
		var p1 := MAP_CENTER + Vector2(cos(a), sin(a)) * r1
		c.draw_line(p0, p1, Color(1.0, 0.88, 0.46, 0.92 if is_card else 0.55), 2.0 if is_card else 1.2, true)

func _draw_poi_icon(c: Control, pos: Vector2, icon_kind: String) -> void:
	# Crisp circular dark-and-gold enamel medallion so every building icon pops unmistakably at a glance!
	var r := 7.6
	var bg_col := Color(0.14, 0.11, 0.08, 0.95)
	var ring_col := Color(0.94, 0.78, 0.36, 0.98)
	match icon_kind:
		"healer":
			bg_col = Color(0.96, 0.92, 0.86, 0.96)
			ring_col = Color(0.84, 0.20, 0.20, 0.98)
		"fishing_shop":
			bg_col = Color(0.08, 0.26, 0.36, 0.96)
			ring_col = Color(0.56, 0.92, 1.0, 0.98)
		"guildhall":
			bg_col = Color(0.14, 0.24, 0.42, 0.96)
			ring_col = Color(1.0, 0.84, 0.34, 0.98)
		"bakery":
			bg_col = Color(0.32, 0.16, 0.08, 0.96)
			ring_col = Color(0.98, 0.78, 0.38, 0.98)
		"home":
			bg_col = Color(0.28, 0.20, 0.10, 0.96)
			ring_col = Color(0.98, 0.86, 0.48, 0.98)
		"forge":
			bg_col = Color(0.18, 0.20, 0.26, 0.96)
			ring_col = Color(0.76, 0.84, 0.94, 0.98)
		"cooking":
			bg_col = Color(0.28, 0.10, 0.06, 0.96)
			ring_col = Color(1.0, 0.64, 0.22, 0.98)
		"library":
			bg_col = Color(0.24, 0.14, 0.30, 0.96)
			ring_col = Color(0.96, 0.86, 0.60, 0.98)
		"harvesting":
			bg_col = Color(0.10, 0.28, 0.14, 0.96)
			ring_col = Color(0.54, 0.94, 0.46, 0.98)
		"mill":
			bg_col = Color(0.30, 0.22, 0.08, 0.96)
			ring_col = Color(1.0, 0.86, 0.42, 0.98)
		"dairy":
			bg_col = Color(0.46, 0.14, 0.12, 0.96)
			ring_col = Color(0.98, 0.94, 0.84, 0.98)
		"windmill":
			bg_col = Color(0.28, 0.21, 0.13, 0.96)
			ring_col = Color(1.0, 0.90, 0.56, 0.98)
		"woodcutting":
			bg_col = Color(0.26, 0.17, 0.09, 0.96)
			ring_col = Color(0.88, 0.70, 0.40, 0.98)
		"hunting":
			bg_col = Color(0.14, 0.24, 0.12, 0.96)
			ring_col = Color(0.94, 0.76, 0.34, 0.98)
		"waystone":
			bg_col = Color(0.08, 0.20, 0.30, 0.96)
			ring_col = Color(0.46, 0.94, 1.0, 0.98)

	# Outer dark shadow + colored enamel disc + crisp rim
	c.draw_circle(pos + Vector2(0.5, 0.8), r + 1.2, Color(0.04, 0.03, 0.02, 0.75))
	c.draw_circle(pos, r + 0.8, Color(0.08, 0.06, 0.04, 0.96))
	c.draw_circle(pos, r - 0.3, bg_col)
	c.draw_arc(pos, r - 0.3, 0.0, TAU, 20, ring_col, 1.3, true)

	match icon_kind:
		"healer":
			# Crisp crimson healing cross '+'
			c.draw_rect(Rect2(pos + Vector2(-1.6, -4.4), Vector2(3.2, 8.8)), Color(0.86, 0.16, 0.18, 1.0))
			c.draw_rect(Rect2(pos + Vector2(-4.4, -1.6), Vector2(8.8, 3.2)), Color(0.86, 0.16, 0.18, 1.0))
		"fishing_shop":
			# Classic golden-silver J fishing hook with top eyelet & barb!
			c.draw_circle(pos + Vector2(1.4, -3.6), 1.4, Color(1.0, 0.88, 0.42, 1.0))
			c.draw_circle(pos + Vector2(1.4, -3.6), 0.6, bg_col)
			c.draw_line(pos + Vector2(1.4, -2.2), pos + Vector2(1.4, 2.2), Color(1.0, 0.88, 0.42, 1.0), 1.7, true)
			c.draw_arc(pos + Vector2(-0.8, 2.0), 2.2, 0.0, PI, 12, Color(1.0, 0.88, 0.42, 1.0), 1.7, true)
			c.draw_line(pos + Vector2(-3.0, 2.0), pos + Vector2(-3.0, 0.2), Color(1.0, 0.88, 0.42, 1.0), 1.6, true)
			c.draw_line(pos + Vector2(-3.0, 0.2), pos + Vector2(-1.6, 1.3), Color(1.0, 0.88, 0.42, 1.0), 1.4, true)
		"guildhall":
			# Golden 4-point Wayfarer Star / Crest!
			var star := PackedVector2Array([
				pos + Vector2(0.0, -5.0), pos + Vector2(1.5, -1.5),
				pos + Vector2(5.0, 0.0),  pos + Vector2(1.5, 1.5),
				pos + Vector2(0.0, 5.0),  pos + Vector2(-1.5, 1.5),
				pos + Vector2(-5.0, 0.0), pos + Vector2(-1.5, -1.5),
			])
			c.draw_colored_polygon(star, Color(1.0, 0.88, 0.34, 1.0))
			c.draw_circle(pos, 1.4, Color(0.42, 0.90, 1.0, 1.0))
		"bakery":
			# Warm golden bread loaf with diagonal score marks
			var loaf := PackedVector2Array([
				pos + Vector2(-4.5, 2.6), pos + Vector2(-4.2, -1.2), pos + Vector2(-2.2, -3.2),
				pos + Vector2(2.2, -3.2), pos + Vector2(4.2, -1.2),  pos + Vector2(4.5, 2.6),
			])
			c.draw_colored_polygon(loaf, Color(0.95, 0.70, 0.30, 1.0))
			c.draw_line(pos + Vector2(-2.2, -2.0), pos + Vector2(-0.8, 0.2), Color(0.48, 0.24, 0.08, 1.0), 1.2, true)
			c.draw_line(pos + Vector2(0.6, -2.0),  pos + Vector2(2.0, 0.2),  Color(0.48, 0.24, 0.08, 1.0), 1.2, true)
		"home":
			# Cozy little cottage silhouette with warm glowing window
			var roof := PackedVector2Array([
				pos + Vector2(0.0, -4.6), pos + Vector2(4.8, -0.4), pos + Vector2(-4.8, -0.4),
			])
			c.draw_colored_polygon(roof, Color(0.96, 0.48, 0.24, 1.0))
			c.draw_rect(Rect2(pos + Vector2(-3.4, -0.5), Vector2(6.8, 4.5)), Color(0.96, 0.90, 0.74, 1.0))
			c.draw_rect(Rect2(pos + Vector2(-1.1, 1.0), Vector2(2.2, 3.0)), Color(0.42, 0.24, 0.10, 1.0))
		"forge":
			# Crisp steel mining pickaxe
			c.draw_line(pos + Vector2(-3.2, 3.8), pos + Vector2(2.6, -2.2), Color(0.76, 0.54, 0.30, 1.0), 1.8, true)
			var head := PackedVector2Array([
				pos + Vector2(-1.8, -4.4), pos + Vector2(2.4, -3.4), pos + Vector2(4.6, 0.6),
				pos + Vector2(2.8, -0.6),  pos + Vector2(1.4, -2.0), pos + Vector2(-0.6, -2.8),
			])
			c.draw_colored_polygon(head, Color(0.84, 0.90, 0.98, 1.0))
		"cooking":
			# Bright glowing hearth flame
			var fl_out := PackedVector2Array([
				pos + Vector2(0.0, -5.0), pos + Vector2(3.4, -0.6), pos + Vector2(3.6, 2.4),
				pos + Vector2(0.0, 4.4),  pos + Vector2(-3.6, 2.4), pos + Vector2(-3.4, -0.6),
			])
			c.draw_colored_polygon(fl_out, Color(1.0, 0.46, 0.12, 1.0))
			var fl_in := PackedVector2Array([
				pos + Vector2(0.0, -2.4), pos + Vector2(1.8, 1.2), pos + Vector2(0.0, 3.4), pos + Vector2(-1.8, 1.2),
			])
			c.draw_colored_polygon(fl_in, Color(1.0, 0.92, 0.42, 1.0))
		"library":
			# Open ivory storybook pages
			var lpg := PackedVector2Array([
				pos + Vector2(-4.4, -2.8), pos + Vector2(-0.4, -2.0), pos + Vector2(-0.4, 3.4), pos + Vector2(-4.4, 2.6),
			])
			var rpg := PackedVector2Array([
				pos + Vector2(4.4, -2.8),  pos + Vector2(0.4, -2.0),  pos + Vector2(0.4, 3.4),  pos + Vector2(4.4, 2.6),
			])
			c.draw_colored_polygon(lpg, Color(0.98, 0.94, 0.80, 1.0))
			c.draw_colored_polygon(rpg, Color(0.92, 0.86, 0.70, 1.0))
			c.draw_line(pos + Vector2(0.0, -2.2), pos + Vector2(0.0, 3.6), Color(0.48, 0.28, 0.14, 1.0), 1.2, true)
		"harvesting":
			# Vibrant green botanical leaf with central vein
			var leaf := PackedVector2Array([
				pos + Vector2(-4.2, 3.4), pos + Vector2(-3.2, -1.6), pos + Vector2(0.4, -4.2),
				pos + Vector2(4.2, -3.6), pos + Vector2(3.4, 1.2),   pos + Vector2(0.2, 3.6),
			])
			c.draw_colored_polygon(leaf, Color(0.38, 0.88, 0.34, 1.0))
			c.draw_line(pos + Vector2(-3.8, 3.2), pos + Vector2(2.8, -2.4), Color(0.14, 0.44, 0.14, 1.0), 1.3, true)
		"mill":
			# Golden wheat sheaf stalk for Miller Pip's Mill & Pantry!
			c.draw_line(pos + Vector2(-3.4, 4.0), pos + Vector2(3.4, -3.8), Color(0.92, 0.72, 0.24, 1.0), 1.6, true)
			for g_off in [Vector2(-1.6, 0.6), Vector2(0.0, -1.0), Vector2(1.6, -2.6)]:
				c.draw_circle(pos + g_off + Vector2(-1.4, -0.8), 1.4, Color(1.0, 0.88, 0.38, 1.0))
				c.draw_circle(pos + g_off + Vector2(1.4, 0.8), 1.4, Color(0.96, 0.78, 0.28, 1.0))
		"dairy":
			# Crisp creamy milk bottle + cork stopper for Barn Keeper Martha's Red Barn!
			var bottle := PackedVector2Array([
				pos + Vector2(-1.5, -4.4), pos + Vector2(1.5, -4.4),
				pos + Vector2(1.6, -2.2),  pos + Vector2(3.2, -0.4),
				pos + Vector2(3.2, 4.2),   pos + Vector2(-3.2, 4.2),
				pos + Vector2(-3.2, -0.4), pos + Vector2(-1.6, -2.2),
			])
			c.draw_colored_polygon(bottle, Color(0.98, 0.96, 0.90, 1.0))
			c.draw_rect(Rect2(pos + Vector2(-1.3, -5.2), Vector2(2.6, 1.3)), Color(0.76, 0.54, 0.30, 1.0))
			c.draw_line(pos + Vector2(-2.2, 0.2), pos + Vector2(2.2, 0.2), Color(0.78, 0.86, 0.92, 0.9), 1.1, true)
		"windmill":
			# Crisp spinning-style 4-blade Sunmeadow Windmill cross!
			var ang_w := -_pulse_time * 0.55
			for bi in range(4):
				var ba := ang_w + float(bi) * (PI * 0.5)
				var bv := Vector2(cos(ba), sin(ba))
				var bp := Vector2(-bv.y, bv.x)
				var sail := PackedVector2Array([
					pos + bv * 1.1,
					pos + bv * 4.8,
					pos + bv * 4.8 + bp * 1.9,
					pos + bv * 1.5 + bp * 1.6,
				])
				c.draw_colored_polygon(sail, Color(0.98, 0.93, 0.78, 1.0))
				c.draw_line(pos, pos + bv * 5.0, Color(0.62, 0.40, 0.20, 1.0), 1.3, true)
			c.draw_circle(pos, 1.4, Color(0.86, 0.68, 0.36, 1.0))
		"woodcutting":
			# Crisp woodcutting axe (wooden haft + curved silver axe blade)
			c.draw_line(pos + Vector2(-3.4, 3.8), pos + Vector2(2.2, -3.4), Color(0.80, 0.56, 0.30, 1.0), 1.9, true)
			var blade := PackedVector2Array([
				pos + Vector2(0.4, -2.8), pos + Vector2(4.6, -2.6), pos + Vector2(4.2, 1.6), pos + Vector2(0.8, 0.2),
			])
			c.draw_colored_polygon(blade, Color(0.86, 0.90, 0.96, 1.0))
		"hunting":
			# Curved hunting bow + arrow!
			c.draw_arc(pos + Vector2(-1.4, 0.0), 4.2, -PI * 0.42, PI * 0.42, 12, Color(0.86, 0.62, 0.30, 1.0), 1.8, true)
			c.draw_line(pos + Vector2(-0.6, -4.0), pos + Vector2(-0.6, 4.0), Color(0.92, 0.90, 0.82, 0.92), 1.0, true)
			c.draw_line(pos + Vector2(-4.2, 0.0), pos + Vector2(4.4, 0.0), Color(0.96, 0.86, 0.52, 1.0), 1.3, true)
			var tip := PackedVector2Array([
				pos + Vector2(5.2, 0.0), pos + Vector2(3.0, -1.6), pos + Vector2(3.0, 1.6),
			])
			c.draw_colored_polygon(tip, Color(0.90, 0.94, 0.98, 1.0))
		"waystone":
			# Glowing Solara cyan Waystone crystal diamond!
			var dm := PackedVector2Array([
				pos + Vector2(0.0, -4.8), pos + Vector2(3.4, 0.0),
				pos + Vector2(0.0, 4.8),  pos + Vector2(-3.4, 0.0),
			])
			c.draw_colored_polygon(dm, Color(0.36, 0.90, 1.0, 1.0))
			var dm_in := PackedVector2Array([
				pos + Vector2(0.0, -2.4), pos + Vector2(1.5, 0.0),
				pos + Vector2(0.0, 2.4),  pos + Vector2(-1.5, 0.0),
			])
			c.draw_colored_polygon(dm_in, Color(0.88, 0.98, 1.0, 1.0))

func _draw_minimap_tree_emblem(c: Control, pos: Vector2, species_id: String, is_felled: bool) -> void:
	# Crisp miniature tree silhouette (evergreen conifer for Pines/Cedars, leafy crown for Birch/Oak/Willow/Yew, tiny stump if felled!)
	var out_c := Color(0.07, 0.12, 0.06, 0.94)
	if is_felled:
		# Tiny dark-outlined felled tree stump with pale wood top ring
		c.draw_rect(Rect2(pos + Vector2(-2.6, -1.0), Vector2(5.2, 3.6)), Color(0.20, 0.12, 0.06, 0.90))
		c.draw_rect(Rect2(pos + Vector2(-1.9, -0.3), Vector2(3.8, 2.2)), Color(0.56, 0.38, 0.22, 0.92))
		c.draw_rect(Rect2(pos + Vector2(-1.6, -0.8), Vector2(3.2, 1.2)), Color(0.86, 0.74, 0.52, 0.95))
		return

	var trunk_c := Color(0.48, 0.30, 0.16, 1.0)
	var leaf_c := Color(0.22, 0.58, 0.22, 1.0)
	var hi_c := Color(0.48, 0.84, 0.34, 1.0)
	var is_conifer := false
	match species_id:
		"meadow_birch":
			trunk_c = Color(0.90, 0.87, 0.80, 1.0)
			leaf_c = Color(0.32, 0.68, 0.24, 1.0)
			hi_c = Color(0.62, 0.90, 0.38, 1.0)
		"sunmeadow_oak":
			trunk_c = Color(0.46, 0.28, 0.15, 1.0)
			leaf_c = Color(0.18, 0.52, 0.20, 1.0)
			hi_c = Color(0.42, 0.76, 0.30, 1.0)
		"highland_pine":
			is_conifer = true
			leaf_c = Color(0.12, 0.44, 0.24, 1.0)
			hi_c = Color(0.28, 0.66, 0.38, 1.0)
		"silver_willow":
			trunk_c = Color(0.52, 0.48, 0.40, 1.0)
			leaf_c = Color(0.40, 0.66, 0.44, 1.0)
			hi_c = Color(0.68, 0.88, 0.68, 1.0)
		"ironbark_cedar":
			is_conifer = true
			trunk_c = Color(0.48, 0.22, 0.14, 1.0)
			leaf_c = Color(0.16, 0.46, 0.24, 1.0)
			hi_c = Color(0.38, 0.68, 0.34, 1.0)
		"golden_yew":
			trunk_c = Color(0.52, 0.34, 0.16, 1.0)
			leaf_c = Color(0.84, 0.66, 0.18, 1.0)
			hi_c = Color(1.0, 0.88, 0.42, 1.0)
		"ancient_aetherwood":
			trunk_c = Color(0.36, 0.44, 0.52, 1.0)
			leaf_c = Color(0.24, 0.76, 0.78, 1.0)
			hi_c = Color(0.64, 0.98, 1.0, 1.0)

	# Trunk with dark border
	c.draw_rect(Rect2(pos + Vector2(-1.6, 0.6), Vector2(3.2, 4.2)), out_c)
	c.draw_rect(Rect2(pos + Vector2(-0.9, 1.0), Vector2(1.8, 3.2)), trunk_c)

	if is_conifer:
		# Two-tiered evergreen pine silhouette
		var bot_o := PackedVector2Array([pos + Vector2(0.0, -3.8), pos + Vector2(4.6, 2.2), pos + Vector2(-4.6, 2.2)])
		var top_o := PackedVector2Array([pos + Vector2(0.0, -6.4), pos + Vector2(3.6, -1.2), pos + Vector2(-3.6, -1.2)])
		c.draw_colored_polygon(bot_o, out_c)
		c.draw_colored_polygon(top_o, out_c)
		var bot_i := PackedVector2Array([pos + Vector2(0.0, -3.0), pos + Vector2(3.5, 1.4), pos + Vector2(-3.5, 1.4)])
		var top_i := PackedVector2Array([pos + Vector2(0.0, -5.4), pos + Vector2(2.6, -1.8), pos + Vector2(-2.6, -1.8)])
		c.draw_colored_polygon(bot_i, leaf_c)
		c.draw_colored_polygon(top_i, hi_c)
	else:
		# Rounded 3-lobe broadleaf canopy
		c.draw_circle(pos + Vector2(0.0, -2.5), 3.7, out_c)
		c.draw_circle(pos + Vector2(-2.3, -0.6), 2.7, out_c)
		c.draw_circle(pos + Vector2(2.3, -0.6), 2.7, out_c)
		c.draw_circle(pos + Vector2(-2.1, -0.6), 1.9, leaf_c)
		c.draw_circle(pos + Vector2(2.1, -0.6), 1.9, leaf_c)
		c.draw_circle(pos + Vector2(0.0, -2.4), 2.8, leaf_c)
		c.draw_circle(pos + Vector2(-0.7, -3.2), 1.5, hi_c)

func _draw_minimap_harvest_emblem(c: Control, pos: Vector2, species_id: String, is_depleted: bool) -> void:
	# Species-matched crisp harvestable emblem (Fruit Tree, Mushroom, Berry Bush, Mint Herb, Lavender, Aetherbloom, Fallen Log!)
	if is_depleted:
		c.draw_circle(pos, 2.2, Color(0.14, 0.22, 0.12, 0.45))
		c.draw_circle(pos, 1.3, Color(0.56, 0.62, 0.46, 0.50))
		return

	var out_c := Color(0.08, 0.10, 0.06, 0.96)
	match species_id:
		"sunapple_tree", "blossom_peach_tree":
			var is_peach := (species_id == "blossom_peach_tree")
			var crown_c := Color(0.94, 0.56, 0.68, 1.0) if is_peach else Color(0.24, 0.62, 0.22, 1.0)
			var fruit_c := Color(1.0, 0.78, 0.36, 1.0) if is_peach else Color(0.98, 0.20, 0.18, 1.0)
			# Trunk + lush fruit-bearing canopy
			c.draw_rect(Rect2(pos + Vector2(-1.7, 0.8), Vector2(3.4, 4.2)), out_c)
			c.draw_rect(Rect2(pos + Vector2(-1.0, 1.2), Vector2(2.0, 3.2)), Color(0.52, 0.32, 0.16, 1.0))
			c.draw_circle(pos + Vector2(0.0, -2.5), 4.1, out_c)
			c.draw_circle(pos + Vector2(-2.4, -0.6), 2.9, out_c)
			c.draw_circle(pos + Vector2(2.4, -0.6), 2.9, out_c)
			c.draw_circle(pos + Vector2(-2.2, -0.6), 2.1, crown_c)
			c.draw_circle(pos + Vector2(2.2, -0.6), 2.1, crown_c)
			c.draw_circle(pos + Vector2(0.0, -2.4), 3.2, crown_c)
			# 3 bright unmistakable fruit dots!
			for f_off: Vector2 in [Vector2(-1.8, -1.6), Vector2(1.7, -1.1), Vector2(0.0, -3.5)]:
				c.draw_circle(pos + f_off, 1.25, out_c)
				c.draw_circle(pos + f_off, 0.90, fruit_c)
		"meadow_mushroom", "glowcap_mushroom":
			var is_glow := (species_id == "glowcap_mushroom")
			var cap_c := Color(0.28, 0.82, 1.0, 1.0) if is_glow else Color(0.94, 0.32, 0.18, 1.0)
			var spot_c := Color(0.86, 0.98, 1.0, 1.0) if is_glow else Color(1.0, 0.94, 0.72, 1.0)
			# Pale mushroom stem
			c.draw_rect(Rect2(pos + Vector2(-2.0, -0.2), Vector2(4.0, 4.4)), out_c)
			c.draw_rect(Rect2(pos + Vector2(-1.2, 0.2), Vector2(2.4, 3.2)), Color(0.94, 0.88, 0.74, 1.0))
			# Domed mushroom cap
			var cap_o := PackedVector2Array([
				pos + Vector2(-4.8, 0.8), pos + Vector2(-4.2, -2.4), pos + Vector2(-1.8, -4.4),
				pos + Vector2(1.8, -4.4), pos + Vector2(4.2, -2.4), pos + Vector2(4.8, 0.8),
			])
			var cap_i := PackedVector2Array([
				pos + Vector2(-3.8, 0.1), pos + Vector2(-3.3, -2.0), pos + Vector2(-1.4, -3.5),
				pos + Vector2(1.4, -3.5), pos + Vector2(3.3, -2.0), pos + Vector2(3.8, 0.1),
			])
			c.draw_colored_polygon(cap_o, out_c)
			c.draw_colored_polygon(cap_i, cap_c)
			c.draw_circle(pos + Vector2(-1.4, -1.7), 0.85, spot_c)
			c.draw_circle(pos + Vector2(1.5, -2.1), 0.75, spot_c)
		"wild_berry_bush", "starberry_briar":
			var is_star := (species_id == "starberry_briar")
			var berry_c := Color(1.0, 0.88, 0.24, 1.0) if is_star else Color(0.96, 0.18, 0.26, 1.0)
			# Compact leafy bush silhouette
			c.draw_circle(pos + Vector2(-2.2, 0.6), 3.0, out_c)
			c.draw_circle(pos + Vector2(2.2, 0.6), 3.0, out_c)
			c.draw_circle(pos + Vector2(0.0, -1.4), 3.3, out_c)
			c.draw_circle(pos + Vector2(-2.0, 0.6), 2.2, Color(0.18, 0.56, 0.22, 1.0))
			c.draw_circle(pos + Vector2(2.0, 0.6), 2.2, Color(0.18, 0.56, 0.22, 1.0))
			c.draw_circle(pos + Vector2(0.0, -1.3), 2.5, Color(0.28, 0.72, 0.28, 1.0))
			# 3 bright cluster berries!
			for b_off: Vector2 in [Vector2(-1.7, 0.2), Vector2(1.7, 0.3), Vector2(0.0, -1.8)]:
				c.draw_circle(pos + b_off, 1.3, out_c)
				c.draw_circle(pos + b_off, 0.95, berry_c)
		"golden_lavender":
			# Tall violet-lavender flower spike with tiny green leaf base
			c.draw_line(pos + Vector2(0.0, 4.0), pos + Vector2(0.0, -4.4), out_c, 3.6, true)
			c.draw_circle(pos + Vector2(-2.2, 2.2), 1.8, out_c)
			c.draw_circle(pos + Vector2(2.2, 2.2), 1.8, out_c)
			c.draw_circle(pos + Vector2(-2.0, 2.2), 1.1, Color(0.28, 0.70, 0.28, 1.0))
			c.draw_circle(pos + Vector2(2.0, 2.2), 1.1, Color(0.28, 0.70, 0.28, 1.0))
			for ly: float in [-3.4, -1.6, 0.2]:
				c.draw_circle(pos + Vector2(0.0, ly), 2.0, out_c)
				c.draw_circle(pos + Vector2(0.0, ly), 1.35, Color(0.72, 0.52, 1.0, 1.0))
			c.draw_circle(pos + Vector2(0.0, -3.5), 0.7, Color(1.0, 0.90, 0.44, 1.0))
		"ancient_aetherbloom":
			# Glowing 4-petal turquoise star flower
			for ang_i in range(4):
				var a := float(ang_i) * (PI * 0.5)
				var pv := Vector2(cos(a), sin(a)) * 2.6
				c.draw_circle(pos + pv, 2.1, out_c)
				c.draw_circle(pos + pv, 1.4, Color(0.36, 0.96, 1.0, 1.0))
			c.draw_circle(pos, 1.5, Color(1.0, 0.90, 0.36, 1.0))
		"fallen_hollow_log":
			# Horizontal dark-outlined mossy wooden log with hollow end
			c.draw_rect(Rect2(pos + Vector2(-4.8, -2.2), Vector2(9.6, 4.4)), out_c)
			c.draw_rect(Rect2(pos + Vector2(-4.0, -1.4), Vector2(8.0, 2.8)), Color(0.56, 0.36, 0.20, 1.0))
			c.draw_circle(pos + Vector2(3.6, 0.0), 1.8, Color(0.20, 0.12, 0.06, 1.0))
			c.draw_circle(pos + Vector2(-1.4, -1.5), 1.3, Color(0.36, 0.74, 0.28, 1.0))
		_:
			# Silvermint & wild herbs: crisp twin mint-leaf sprig!
			var l_out := PackedVector2Array([
				pos + Vector2(0.0, 3.6), pos + Vector2(-4.8, -0.6), pos + Vector2(-3.4, -4.0), pos + Vector2(-0.2, -0.6),
			])
			var r_out := PackedVector2Array([
				pos + Vector2(0.0, 3.6), pos + Vector2(0.2, -0.6), pos + Vector2(3.4, -4.0), pos + Vector2(4.8, -0.6),
			])
			c.draw_colored_polygon(l_out, out_c)
			c.draw_colored_polygon(r_out, out_c)
			var l_in := PackedVector2Array([
				pos + Vector2(-0.4, 2.2), pos + Vector2(-3.7, -0.7), pos + Vector2(-2.7, -2.9), pos + Vector2(-0.5, -0.3),
			])
			var r_in := PackedVector2Array([
				pos + Vector2(0.4, 2.2), pos + Vector2(0.5, -0.3), pos + Vector2(2.7, -2.9), pos + Vector2(3.7, -0.7),
			])
			c.draw_colored_polygon(l_in, Color(0.44, 0.92, 0.68, 1.0))
			c.draw_colored_polygon(r_in, Color(0.58, 0.96, 0.78, 1.0))

func _draw_minimap_ore_emblem(c: Control, pos: Vector2, species_id: String) -> void:
	# Crisp rocky ore boulder studded with species-colored metallic mineral veins!
	var out_c := Color(0.10, 0.12, 0.16, 0.96)
	var rock_c := Color(0.44, 0.48, 0.54, 1.0)
	var ore_c := Color(0.90, 0.52, 0.24, 1.0)
	if "tin" in species_id:
		ore_c = Color(0.80, 0.86, 0.92, 1.0)
	elif "iron" in species_id:
		ore_c = Color(0.68, 0.54, 0.44, 1.0)
	elif "silver" in species_id:
		ore_c = Color(0.92, 0.96, 1.0, 1.0)
	elif "gold" in species_id:
		ore_c = Color(1.0, 0.84, 0.24, 1.0)
	elif "mythril" in species_id or "aether" in species_id or "cobalt" in species_id:
		ore_c = Color(0.36, 0.88, 1.0, 1.0)
	elif "solara" in species_id or "sun" in species_id:
		ore_c = Color(1.0, 0.68, 0.18, 1.0)

	var rk_o := PackedVector2Array([
		pos + Vector2(-4.8, 2.8), pos + Vector2(-4.0, -2.0), pos + Vector2(-0.6, -4.4),
		pos + Vector2(3.6, -2.6), pos + Vector2(4.8, 2.8),
	])
	var rk_i := PackedVector2Array([
		pos + Vector2(-3.7, 2.0), pos + Vector2(-3.0, -1.5), pos + Vector2(-0.4, -3.3),
		pos + Vector2(2.7, -1.9), pos + Vector2(3.7, 2.0),
	])
	c.draw_colored_polygon(rk_o, out_c)
	c.draw_colored_polygon(rk_i, rock_c)
	# Bright mineral ore glints!
	c.draw_circle(pos + Vector2(-1.3, -1.0), 1.35, ore_c)
	c.draw_circle(pos + Vector2(1.7, 0.4), 1.25, ore_c)
	c.draw_circle(pos + Vector2(0.4, -2.0), 0.9, ore_c.lightened(0.28))
