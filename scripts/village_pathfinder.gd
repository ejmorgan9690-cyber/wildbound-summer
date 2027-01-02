extends RefCounted
class_name VillagePathfinder

# Road-Aware AStarGrid2D Pathfinder for Sunmeadow Village AND Surrounding Open-World Routes!
# Automatically marks all buildings, props, trees, cliffs & water solid,
# carves walkable corridors across arched stone bridges or wooden piers, and weights roads/trails
# so click-to-move naturally follows village paths and forest trails!

const CELL_SIZE := 0.5

var world_min_x: float = -48.0
var world_min_z: float = -42.0
var world_w: float = 96.0
var world_h: float = 80.0
var grid_w: int = 192 # 96m / 0.5m
var grid_h: int = 160 # 80m / 0.5m
var walk_min_x: float = -43.5
var walk_max_x: float = 43.5
var walk_min_z: float = -37.5
var walk_max_z: float = 35.5

# Water geometry mode: "river" (Sunmeadow River + stone bridges OR custom route river + wooden bridges) | "pond" (Woodland Pond + pier) | "none"
var water_kind: String = "river"
var river_points: Array[Vector2] = []
var river_bank_min_dist: float = 3.45
var bridge_specs: Array[Dictionary] = []
var pond_center: Vector2 = Vector2(-18.5, 13.5)
var pond_rx: float = 7.8
var pond_rz: float = 6.2
var pier_rect: Rect2 = Rect2() # Legacy axis-aligned pier fallback
var pier_center: Vector2 = Vector2.ZERO
var pier_rot_rad: float = 0.0
var pier_half_len: float = 0.0
var pier_half_w: float = 0.0

var _astar := AStarGrid2D.new()
var _ready_flag := false

func build_from_scene(village_root: Node3D) -> void:
	world_min_x = -48.0
	world_min_z = -42.0
	world_w = 96.0
	world_h = 80.0
	grid_w = 192
	grid_h = 160
	walk_min_x = -47.2
	walk_max_x = 47.2
	walk_min_z = -38.5
	walk_max_z = 35.5
	water_kind = "river"
	river_points = []
	river_bank_min_dist = 3.45
	bridge_specs = []
	pier_rect = Rect2()
	pier_half_len = 0.0
	pier_half_w = 0.0

	_astar.region = Rect2i(0, 0, grid_w, grid_h)
	_astar.cell_size = Vector2(CELL_SIZE, CELL_SIZE)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()

	# 1. Load splat map to prefer Cobblestone & Dirt Roads over off-road grass
	var splat_path := ProjectSettings.globalize_path("res://assets/textures/sunmeadow_splat.png")
	var splat_img: Image = Image.load_from_file(splat_path) if FileAccess.file_exists(splat_path) else null
	var sw := splat_img.get_width() if splat_img else 1
	var sh := splat_img.get_height() if splat_img else 1

	for gy in range(grid_h):
		var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
		for gx in range(grid_w):
			var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
			var cell := Vector2i(gx, gy)

			# Outer world boundary padding
			if wx < walk_min_x or wx > walk_max_x or wz < walk_min_z or wz > walk_max_z:
				_astar.set_point_solid(cell, true)
				continue

			# Mark river water + wet bank margin solid (bridges will punch clean walkable decks through below!)
			if _river_dist_at(wx, wz) < 3.40:
				_astar.set_point_solid(cell, true)
				continue

			# Road / Cobblestone weight preference (roads = 1.0, meadow grass = 2.5)
			var w := 2.5
			if splat_img != null:
				var sx := clampi(int((wx - world_min_x) / world_w * float(sw)), 0, sw - 1)
				var sy := clampi(int((wz - world_min_z) / world_h * float(sh)), 0, sh - 1)
				var px := splat_img.get_pixel(sx, sy)
				if px.r > 0.25 or px.g > 0.25:
					w = 1.0
				elif px.r > 0.08 or px.g > 0.08:
					w = 1.4
			_astar.set_point_weight_scale(cell, w)

	# 2. Mark EVERY StaticBody3D obstacle under Buildings, MarketSquare, Farmlands, VillageProps & Cliff Borders solid!
	for group_name in ["Buildings", "MarketSquare", "Farmlands", "VillageProps", "NorthCliffGateBorder", "EastWestCliffGateBorders"]:
		var grp := village_root.get_node_or_null(group_name)
		if grp:
			_mark_obstacles_recursive(grp)

	# 2B. Add soft proximity cost halo around solid obstacles so A* curves smoothly around rocks & trees instead of grazing corners!
	_apply_obstacle_proximity_halo()

	# 3. Unblock BOTH walkable +-42 deg arched stone bridge decks & their dry bank landings!
	_carve_bridge_deck(Vector2(-11.2, 10.4), deg_to_rad(42.0), 10.6, 2.0)
	_carve_bridge_deck(Vector2(11.2, 10.4), deg_to_rad(-42.0), 10.6, 2.0)

	# 4. Ensure all 11 building doorstep exits, bench fronts & North Trailhead are guaranteed walkable!
	for d in GameState.BUILDING_DOORS:
		_unblock_circle(d["exit_xz"], 0.85)
	# Open wide east+south entrance apron right in front of Sunmeadow Red Barn's double doors so approaching from east walks straight in!
	_unblock_circle(Vector2(-15.1, 23.6), 1.35)
	_unblock_circle(Vector2(-14.1, 22.7), 1.30)
	for b in GameState.FOUNTAIN_BENCHES:
		_unblock_circle(b["front_xz"], 0.75)
	_unblock_circle(Vector2(-0.2, -36.8), 2.5)
	_unblock_circle(Vector2(-41.6, -0.75), 2.5)
	_unblock_circle(Vector2(42.0, -0.90), 2.5)

	_ready_flag = true

func build_from_route_config(zone_root: Node3D, cfg: Dictionary) -> void:
	var wmin: Vector2 = cfg.get("world_min", Vector2(-48.0, -48.0))
	var wsize: Vector2 = cfg.get("world_size", Vector2(96.0, 96.0))
	world_min_x = wmin.x
	world_min_z = wmin.y
	world_w = wsize.x
	world_h = wsize.y
	grid_w = int(round(world_w / CELL_SIZE))
	grid_h = int(round(world_h / CELL_SIZE))
	var wb_min: Vector2 = cfg.get("walk_min", Vector2(world_min_x + 4.5, world_min_z + 4.5))
	var wb_max: Vector2 = cfg.get("walk_max", Vector2(world_min_x + world_w - 4.5, world_min_z + world_h - 4.5))
	walk_min_x = wb_min.x
	walk_max_x = wb_max.x
	walk_min_z = wb_min.y
	walk_max_z = wb_max.y

	water_kind = str(cfg.get("water_kind", "pond"))
	river_points = []
	for rp in cfg.get("river_points", []):
		if rp is Vector2:
			river_points.append(rp)
	river_bank_min_dist = float(cfg.get("river_bank_min_dist", 3.45))
	bridge_specs = []
	for bs in cfg.get("bridge_specs", []):
		if bs is Dictionary:
			bridge_specs.append(bs)
	pond_center = cfg.get("pond_center", Vector2(-18.5, 13.5))
	pond_rx = float(cfg.get("pond_rx", 7.8))
	pond_rz = float(cfg.get("pond_rz", 6.2))
	pier_rect = cfg.get("pier_rect", Rect2())
	pier_center = cfg.get("pier_center", Vector2.ZERO)
	pier_rot_rad = float(cfg.get("pier_rot_rad", 0.0))
	pier_half_len = float(cfg.get("pier_half_len", 0.0))
	pier_half_w = float(cfg.get("pier_half_w", 0.0))

	_astar.region = Rect2i(0, 0, grid_w, grid_h)
	_astar.cell_size = Vector2(CELL_SIZE, CELL_SIZE)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()

	var splat_res := str(cfg.get("splat_path", ""))
	var splat_img: Image = null
	if not splat_res.is_empty():
		var abs_sp := ProjectSettings.globalize_path(splat_res)
		if FileAccess.file_exists(abs_sp):
			splat_img = Image.load_from_file(abs_sp)
	var sw := splat_img.get_width() if splat_img != null else 1
	var sh := splat_img.get_height() if splat_img != null else 1

	var cliff_slope_check := bool(cfg.get("cliff_slope_check", false))
	var min_walk_y := float(cfg.get("min_walk_y", -0.30))
	var max_walk_slope := float(cfg.get("max_walk_slope", 0.74))
	var has_ground_fn := cliff_slope_check and zone_root != null and zone_root.has_method("_sample_ground_y")

	for gy in range(grid_h):
		var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
		for gx in range(grid_w):
			var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
			var cell := Vector2i(gx, gy)

			if wx < walk_min_x or wx > walk_max_x or wz < walk_min_z or wz > walk_max_z:
				_astar.set_point_solid(cell, true)
				continue

			if water_kind == "pond" and pond_norm_dist(wx, wz) < 1.06 and not is_on_pier_xz(wx, wz):
				_astar.set_point_solid(cell, true)
				continue
			elif water_kind == "river" and _river_dist_at(wx, wz) < maxf(3.40, river_bank_min_dist - 0.10):
				_astar.set_point_solid(cell, true)
				continue

			if has_ground_fn:
				var hc := float(zone_root.call("_sample_ground_y", wx, wz))
				if hc < min_walk_y:
					_astar.set_point_solid(cell, true)
					continue
				var hl := float(zone_root.call("_sample_ground_y", wx - 0.55, wz))
				var hr := float(zone_root.call("_sample_ground_y", wx + 0.55, wz))
				var hb := float(zone_root.call("_sample_ground_y", wx, wz - 0.55))
				var hf := float(zone_root.call("_sample_ground_y", wx, wz + 0.55))
				var grad := Vector2((hr - hl) / 1.10, (hf - hb) / 1.10).length()
				var step_drop := maxf(maxf(absf(hc - hl), absf(hc - hr)), maxf(absf(hc - hb), absf(hc - hf)))
				if grad > max_walk_slope or step_drop > max_walk_slope * 0.65:
					_astar.set_point_solid(cell, true)
					continue

			# Prefer winding dirt forest trails & clearing stones naturally!
			var w := 2.4
			if splat_img != null:
				var sx := clampi(int((wx - world_min_x) / world_w * float(sw)), 0, sw - 1)
				var sy := clampi(int((wz - world_min_z) / world_h * float(sh)), 0, sh - 1)
				var px := splat_img.get_pixel(sx, sy)
				if px.r > 0.25 or px.g > 0.25:
					w = 1.0
				elif px.r > 0.08 or px.g > 0.08:
					w = 1.45
			_astar.set_point_weight_scale(cell, w)

	var groups: Array = cfg.get("obstacle_groups", ["VillageProps", "RouteProps"]).duplicate()
	for extra_cliff_grp in ["PerimeterCliffRidges", "NorthCliffGateBorder", "EastWestCliffGateBorders"]:
		if not groups.has(extra_cliff_grp):
			groups.append(extra_cliff_grp)
	for gname in groups:
		var grp := zone_root.get_node_or_null(str(gname))
		if grp != null:
			_mark_obstacles_recursive(grp)

	_apply_obstacle_proximity_halo()

	# Carve any custom route river bridges cleanly across the water channel!
	for br in bridge_specs:
		_carve_bridge_deck(
			br.get("c", Vector2.ZERO),
			float(br.get("a", 0.0)),
			float(br.get("span", 10.6)),
			float(br.get("half_w", 2.0))
		)

	# Carve clean walkable wooden fishing pier deck (oriented OR axis-aligned) + dry shoreline ramp apron!
	if pier_half_len > 0.1 and pier_half_w > 0.1:
		var dir_x := Vector2(cos(pier_rot_rad), -sin(pier_rot_rad)) # Godot +X after Y rotation
		var dir_z := Vector2(sin(pier_rot_rad), cos(pier_rot_rad))  # Godot +Z after Y rotation
		var max_r := pier_half_len + pier_half_w + 2.2
		var x0 := clampi(int(floor((pier_center.x - max_r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
		var x1 := clampi(int(ceil((pier_center.x + max_r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
		var z0 := clampi(int(floor((pier_center.y - max_r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
		var z1 := clampi(int(ceil((pier_center.y + max_r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
		for gy in range(z0, z1 + 1):
			var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
			for gx in range(x0, x1 + 1):
				var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
				var rel := Vector2(wx, wz) - pier_center
				var lx := rel.dot(dir_x)
				var lz := rel.dot(dir_z)
				# Walkable deck extends from pond tip (-pier_half_len + 0.25) all the way onto shore (+pier_half_len + 1.35)!
				if lx >= -pier_half_len + 0.25 and lx <= pier_half_len + 1.35 and absf(lz) <= maxf(0.45, pier_half_w - 0.18):
					_astar.set_point_solid(Vector2i(gx, gy), false)
					_astar.set_point_weight_scale(Vector2i(gx, gy), 0.85)
		# Guarantee wide open shore landing apron right at the pier entrance!
		_unblock_circle(pier_center + dir_x * (pier_half_len + 0.85), 1.55)
	elif pier_rect.size.x > 0.1 and pier_rect.size.y > 0.1:
		var x0 := clampi(int(floor((pier_rect.position.x - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
		var x1 := clampi(int(ceil((pier_rect.end.x + 1.0 - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
		var z0 := clampi(int(floor((pier_rect.position.y - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
		var z1 := clampi(int(ceil((pier_rect.end.y - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
		for gy in range(z0, z1 + 1):
			var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
			for gx in range(x0, x1 + 1):
				var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
				if wx >= pier_rect.position.x + 0.15 and wx <= pier_rect.end.x + 0.85 and wz >= pier_rect.position.y + 0.20 and wz <= pier_rect.end.y - 0.20:
					_astar.set_point_solid(Vector2i(gx, gy), false)
					_astar.set_point_weight_scale(Vector2i(gx, gy), 0.9)

	for cc in cfg.get("clear_circles", []):
		if cc is Dictionary:
			_unblock_circle(cc.get("pos", Vector2.ZERO), float(cc.get("r", 1.5)))

	_ready_flag = true

func _mark_obstacles_recursive(node: Node) -> void:
	if node is StaticBody3D:
		var sb := node as StaticBody3D
		if sb.name == "GroundCollider" or sb.name == "PierDeckCollider":
			return
		for child in sb.get_children():
			if child is CollisionShape3D and child.shape != null:
				var cs := child as CollisionShape3D
				var xform := cs.global_transform
				var pad := 0.56 # Exceeds 0.38m hero capsule + half-cell quantization so paths NEVER snag rock/tree corners!
				if cs.shape is BoxShape3D:
					var bs := cs.shape as BoxShape3D
					var hx := bs.size.x * 0.5 + pad
					var hz := bs.size.z * 0.5 + pad
					_mark_oriented_box(xform, hx, hz)
				elif cs.shape is CylinderShape3D:
					var cy := cs.shape as CylinderShape3D
					_mark_circle(Vector2(xform.origin.x, xform.origin.z), cy.radius + pad)
				elif cs.shape is CapsuleShape3D:
					var cp := cs.shape as CapsuleShape3D
					_mark_circle(Vector2(xform.origin.x, xform.origin.z), cp.radius + pad)
				elif cs.shape is SphereShape3D:
					var sp := cs.shape as SphereShape3D
					_mark_circle(Vector2(xform.origin.x, xform.origin.z), sp.radius + pad)
	for c in node.get_children():
		_mark_obstacles_recursive(c)

func _apply_obstacle_proximity_halo() -> void:
	for gy in range(1, grid_h - 1):
		for gx in range(1, grid_w - 1):
			var c := Vector2i(gx, gy)
			if _astar.is_point_solid(c):
				continue
			var touches := (
				_astar.is_point_solid(Vector2i(gx - 1, gy)) or _astar.is_point_solid(Vector2i(gx + 1, gy)) or
				_astar.is_point_solid(Vector2i(gx, gy - 1)) or _astar.is_point_solid(Vector2i(gx, gy + 1))
			)
			if touches:
				_astar.set_point_weight_scale(c, _astar.get_point_weight_scale(c) + 1.65)

func mark_dynamic_circle(center_xz: Vector2, r: float) -> void:
	if not _ready_flag:
		return
	_mark_circle(center_xz, r)

func unmark_dynamic_circle(center_xz: Vector2, r: float) -> void:
	if not _ready_flag:
		return
	_unblock_circle(center_xz, r)

func _mark_oriented_box(xform: Transform3D, hx: float, hz: float) -> void:
	var c := xform.origin
	var max_r := sqrt(hx * hx + hz * hz) + 0.5
	var x0 := clampi(int(floor((c.x - max_r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var x1 := clampi(int(ceil((c.x + max_r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var z0 := clampi(int(floor((c.z - max_r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	var z1 := clampi(int(ceil((c.z + max_r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	var inv := xform.affine_inverse()
	for gy in range(z0, z1 + 1):
		var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
		for gx in range(x0, x1 + 1):
			var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
			var lp := inv * Vector3(wx, c.y, wz)
			if absf(lp.x) <= hx and absf(lp.z) <= hz:
				_astar.set_point_solid(Vector2i(gx, gy), true)

func _mark_circle(center_xz: Vector2, r: float) -> void:
	var x0 := clampi(int(floor((center_xz.x - r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var x1 := clampi(int(ceil((center_xz.x + r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var z0 := clampi(int(floor((center_xz.y - r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	var z1 := clampi(int(ceil((center_xz.y + r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	for gy in range(z0, z1 + 1):
		var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
		for gx in range(x0, x1 + 1):
			var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
			if Vector2(wx, wz).distance_to(center_xz) <= r:
				_astar.set_point_solid(Vector2i(gx, gy), true)

func _unblock_circle(center_xz: Vector2, r: float) -> void:
	var x0 := clampi(int(floor((center_xz.x - r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var x1 := clampi(int(ceil((center_xz.x + r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var z0 := clampi(int(floor((center_xz.y - r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	var z1 := clampi(int(ceil((center_xz.y + r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	for gy in range(z0, z1 + 1):
		var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
		for gx in range(x0, x1 + 1):
			var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
			if Vector2(wx, wz).distance_to(center_xz) <= r:
				_astar.set_point_solid(Vector2i(gx, gy), false)
				_astar.set_point_weight_scale(Vector2i(gx, gy), 1.0)

func _unblock_circle_dry(center_xz: Vector2, r: float) -> void:
	var x0 := clampi(int(floor((center_xz.x - r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var x1 := clampi(int(ceil((center_xz.x + r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var z0 := clampi(int(floor((center_xz.y - r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	var z1 := clampi(int(ceil((center_xz.y + r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	for gy in range(z0, z1 + 1):
		var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
		for gx in range(x0, x1 + 1):
			var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
			if Vector2(wx, wz).distance_to(center_xz) <= r:
				if water_kind == "river" and not _is_on_bridge_xz(wx, wz) and _river_dist_at(wx, wz) < 3.15:
					continue
				_astar.set_point_solid(Vector2i(gx, gy), false)
				_astar.set_point_weight_scale(Vector2i(gx, gy), 1.0)

func _carve_bridge_deck(center_xz: Vector2, rot_y: float, span: float, _deck_w: float) -> void:
	var dir_x := Vector2(cos(rot_y), -sin(rot_y))
	var dir_z := Vector2(sin(rot_y), cos(rot_y))
	var half_span := span * 0.5
	var max_r := half_span + 3.2
	var x0 := clampi(int(floor((center_xz.x - max_r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var x1 := clampi(int(ceil((center_xz.x + max_r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var z0 := clampi(int(floor((center_xz.y - max_r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	var z1 := clampi(int(ceil((center_xz.y + max_r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	for gy in range(z0, z1 + 1):
		var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
		for gx in range(x0, x1 + 1):
			var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
			var rel := Vector2(wx, wz) - center_xz
			var lx := rel.dot(dir_x)
			var lz := rel.dot(dir_z)
			var cell := Vector2i(gx, gy)
			# Solid bridge railing barriers spanning past the full 11.6m physical BridgeRailWall + hero capsule radius!
			if absf(lx) <= (half_span + 0.98) and absf(lz) >= 0.96 and absf(lz) <= 2.55:
				_astar.set_point_solid(cell, true)
			elif absf(lx) <= (half_span + 1.40) and absf(lz) <= 0.86:
				_astar.set_point_solid(cell, false)
				_astar.set_point_weight_scale(cell, 0.70)

	# Wide dry road landings strictly beyond the railing ends (water-safe so shore edge beside abutments stays solid!)
	_unblock_circle_dry(center_xz + dir_x * (half_span + 1.85), 1.15)
	_unblock_circle_dry(center_xz - dir_x * (half_span + 1.85), 1.15)

func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(
		clampi(int(floor((pos.x - world_min_x) / CELL_SIZE)), 0, grid_w - 1),
		clampi(int(floor((pos.z - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	)

func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3(
		world_min_x + (float(cell.x) + 0.5) * CELL_SIZE,
		0.0,
		world_min_z + (float(cell.y) + 0.5) * CELL_SIZE
	)

func is_walkable_xz(wx: float, wz: float) -> bool:
	if not _ready_flag:
		return not is_water_xz(wx, wz)
	if is_water_xz(wx, wz):
		return false
	var c := world_to_cell(Vector3(wx, 0.0, wz))
	return not _astar.is_point_solid(c)

func _nearest_walkable_cell(cell: Vector2i) -> Vector2i:
	if not _astar.is_point_solid(cell):
		return cell
	for radius in range(1, 14):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if abs(dx) != radius and abs(dy) != radius:
					continue
				var c := Vector2i(clampi(cell.x + dx, 0, grid_w - 1), clampi(cell.y + dy, 0, grid_h - 1))
				if not _astar.is_point_solid(c):
					return c
	return cell

func _has_safe_grid_los(a: Vector2i, b: Vector2i) -> bool:
	var dist_cells := Vector2(b - a).length()
	var steps := maxi(2, int(ceil(dist_cells * 2.0)))
	for s in range(1, steps):
		var t := float(s) / float(steps)
		var fx := lerpf(float(a.x), float(b.x), t)
		var fy := lerpf(float(a.y), float(b.y), t)
		var cx := clampi(int(round(fx)), 0, grid_w - 1)
		var cy := clampi(int(round(fy)), 0, grid_h - 1)
		if _astar.is_point_solid(Vector2i(cx, cy)):
			return false
		if cx > 0 and _astar.is_point_solid(Vector2i(cx - 1, cy)) and fx < float(cx):
			return false
		if cx < grid_w - 1 and _astar.is_point_solid(Vector2i(cx + 1, cy)) and fx > float(cx):
			return false
		if cy > 0 and _astar.is_point_solid(Vector2i(cx, cy - 1)) and fy < float(cy):
			return false
		if cy < grid_h - 1 and _astar.is_point_solid(Vector2i(cx, cy + 1)) and fy > float(cy):
			return false
	return true

func _simplify_id_path(id_path: Array[Vector2i]) -> Array[Vector3]:
	if id_path.is_empty():
		return []
	var smooth_cells: Array[Vector2i] = [id_path[0]]
	var anchor_i := 0
	while anchor_i < id_path.size() - 1:
		var furthest := anchor_i + 1
		var max_look := mini(id_path.size() - 1, anchor_i + 14)
		for probe in range(max_look, anchor_i + 1, -1):
			if _has_safe_grid_los(id_path[anchor_i], id_path[probe]):
				furthest = probe
				break
		smooth_cells.append(id_path[furthest])
		anchor_i = furthest

	var pts: Array[Vector3] = []
	for i in range(1, smooth_cells.size()):
		pts.append(cell_to_world(smooth_cells[i]))
	if pts.is_empty():
		pts.append(cell_to_world(id_path[id_path.size() - 1]))
	return pts

func find_path(from_pos: Vector3, to_pos: Vector3) -> Array[Vector3]:
	if not _ready_flag:
		return [to_pos]
	var c_start := _nearest_walkable_cell(world_to_cell(from_pos))
	var c_end := _nearest_walkable_cell(world_to_cell(to_pos))
	var id_path := _astar.get_id_path(c_start, c_end)
	if id_path.is_empty():
		return [to_pos]
	return _simplify_id_path(id_path)

func find_path_avoiding(from_pos: Vector3, to_pos: Vector3, avoid_xz: Vector2, avoid_r: float = 0.95) -> Array[Vector3]:
	if not _ready_flag:
		return [to_pos]
	var saved_cells: Array[Vector2i] = []
	var x0 := clampi(int(floor((avoid_xz.x - avoid_r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var x1 := clampi(int(ceil((avoid_xz.x + avoid_r - world_min_x) / CELL_SIZE)), 0, grid_w - 1)
	var z0 := clampi(int(floor((avoid_xz.y - avoid_r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	var z1 := clampi(int(ceil((avoid_xz.y + avoid_r - world_min_z) / CELL_SIZE)), 0, grid_h - 1)
	var c_start := _nearest_walkable_cell(world_to_cell(from_pos))
	var c_end := _nearest_walkable_cell(world_to_cell(to_pos))
	for gy in range(z0, z1 + 1):
		var wz := world_min_z + (float(gy) + 0.5) * CELL_SIZE
		for gx in range(x0, x1 + 1):
			var wx := world_min_x + (float(gx) + 0.5) * CELL_SIZE
			var cell := Vector2i(gx, gy)
			if cell == c_start or cell == c_end:
				continue
			if Vector2(wx, wz).distance_to(avoid_xz) <= avoid_r and not _astar.is_point_solid(cell):
				_astar.set_point_solid(cell, true)
				saved_cells.append(cell)
	var id_path := _astar.get_id_path(c_start, c_end)
	var simplified: Array[Vector3] = []
	if not id_path.is_empty():
		simplified = _simplify_id_path(id_path)
	for sc in saved_cells:
		_astar.set_point_solid(sc, false)
	if simplified.is_empty():
		return find_path(from_pos, to_pos)
	return simplified

func pond_norm_dist(wx: float, wz: float) -> float:
	var pdx := (wx - pond_center.x) / maxf(0.1, pond_rx)
	var pdz := (wz - pond_center.y) / maxf(0.1, pond_rz)
	var ang := atan2(pdz, pdx)
	var wave := 1.0 + 0.08 * sin(3.0 * ang + 0.6) + 0.05 * cos(5.0 * ang - 0.4)
	return sqrt(pdx * pdx + pdz * pdz) / maxf(0.2, wave)

func is_on_pier_xz(wx: float, wz: float) -> bool:
	if pier_half_len > 0.1 and pier_half_w > 0.1:
		var dir_x := Vector2(cos(pier_rot_rad), -sin(pier_rot_rad))
		var dir_z := Vector2(sin(pier_rot_rad), cos(pier_rot_rad))
		var rel := Vector2(wx, wz) - pier_center
		var lx := rel.dot(dir_x)
		var lz := rel.dot(dir_z)
		return lx >= -pier_half_len - 0.15 and lx <= pier_half_len + 0.85 and absf(lz) <= pier_half_w + 0.15
	if pier_rect.size.x <= 0.1 or pier_rect.size.y <= 0.1:
		return false
	return pier_rect.has_point(Vector2(wx, wz))

func is_pond_water(wx: float, wz: float) -> bool:
	if is_on_pier_xz(wx, wz):
		return false
	return pond_norm_dist(wx, wz) < 1.0

func is_water_xz(wx: float, wz: float) -> bool:
	if water_kind == "pond":
		return is_pond_water(wx, wz)
	elif water_kind == "river":
		if _is_on_bridge_xz(wx, wz):
			return false
		return _river_dist_at(wx, wz) < 3.20
	return false

func _river_z_at(x: float) -> float:
	var pts: Array[Vector2] = river_points
	if pts.is_empty():
		pts = [
			Vector2(-52.0, 17.5), Vector2(-38.0, 15.2), Vector2(-24.0, 11.4),
			Vector2(-15.5, 9.0), Vector2(-11.2, 10.4), Vector2(-6.8, 13.6),
			Vector2(0.0, 15.0), Vector2(6.8, 13.6), Vector2(11.2, 10.4),
			Vector2(15.5, 9.0), Vector2(24.0, 10.6), Vector2(38.0, 11.4), Vector2(52.0, 12.2),
		]
	if x <= pts[0].x: return pts[0].y
	for i in range(pts.size() - 1):
		if x <= pts[i + 1].x:
			var p0: Vector2 = pts[max(0, i - 1)]
			var p1: Vector2 = pts[i]
			var p2: Vector2 = pts[i + 1]
			var p3: Vector2 = pts[min(pts.size() - 1, i + 2)]
			var t := clampf((x - p1.x) / maxf(0.001, p2.x - p1.x), 0.0, 1.0)
			var t2 := t * t
			var t3 := t2 * t
			return 0.5 * (2.0 * p1.y + (-p0.y + p2.y) * t + (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2 + (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3)
	return pts[pts.size() - 1].y

func _river_dist_at(x: float, z: float) -> float:
	var rz := _river_z_at(x)
	var rz_dx := (_river_z_at(x + 0.5) - _river_z_at(x - 0.5))
	return absf(z - rz) / sqrt(1.0 + rz_dx * rz_dx)

func is_river_water(x: float, z: float) -> bool:
	return is_water_xz(x, z)

func _is_on_bridge_xz(wx: float, wz: float) -> bool:
	if water_kind != "river":
		return false
	var blist: Array = bridge_specs
	if blist.is_empty():
		blist = [{"c": Vector2(-11.2, 10.4), "a": deg_to_rad(42.0), "span": 10.8, "half_w": 2.15}, {"c": Vector2(11.2, 10.4), "a": deg_to_rad(-42.0), "span": 10.8, "half_w": 2.15}]
	for b in blist:
		var c: Vector2 = b["c"]
		var ang: float = float(b["a"])
		var half_len: float = float(b.get("span", 10.8)) * 0.5 + 0.55
		# Only the actual walkable wooden deck between the rails is exempt from river water (never outside the stone abutments!)
		var half_w: float = minf(float(b.get("half_w", 1.05)), 1.05)
		var dx := wx - c.x
		var dz := wz - c.y
		var lx := dx * cos(ang) - dz * sin(ang)
		var lz := dx * sin(ang) + dz * cos(ang)
		if absf(lx) <= half_len and absf(lz) <= half_w:
			return true
	return false

func find_nearest_bank_point(from_pos: Vector3, water_pos: Vector3) -> Vector3:
	var c_water := world_to_cell(water_pos)
	var best_pt := Vector3.ZERO
	var best_score := 1e9

	if water_kind == "pond":
		for radius in range(2, 22):
			for dy in range(-radius, radius + 1):
				for dx in range(-radius, radius + 1):
					if abs(dx) != radius and abs(dy) != radius:
						continue
					var c := Vector2i(clampi(c_water.x + dx, 0, grid_w - 1), clampi(c_water.y + dy, 0, grid_h - 1))
					if _astar.is_point_solid(c):
						continue
					var wp := cell_to_world(c)
					if is_pond_water(wp.x, wp.z):
						continue
					if not is_on_pier_xz(wp.x, wp.z) and pond_norm_dist(wp.x, wp.z) < 1.12:
						continue
					var d_water := Vector2(wp.x - water_pos.x, wp.z - water_pos.z).length()
					var d_player := Vector2(wp.x - from_pos.x, wp.z - from_pos.z).length()
					var pier_bonus := -0.9 if is_on_pier_xz(wp.x, wp.z) else 0.0
					var score := d_water * 2.1 + d_player * 0.25 + pier_bonus
					if score < best_score:
						best_score = score
						best_pt = wp
			if best_score < 10.0:
				break
		if best_score >= 1e8:
			return cell_to_world(_nearest_walkable_cell(c_water))
		return best_pt

	# Default River bank search (preferring the player's current bank side & strictly outside any solid RiverBankWall!)
	var player_rz := _river_z_at(from_pos.x)
	var player_north := from_pos.z < player_rz
	for radius in range(2, 24):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if abs(dx) != radius and abs(dy) != radius:
					continue
				var c := Vector2i(clampi(c_water.x + dx, 0, grid_w - 1), clampi(c_water.y + dy, 0, grid_h - 1))
				if _astar.is_point_solid(c):
					continue
				var wp := cell_to_world(c)
				if _is_on_bridge_xz(wp.x, wp.z):
					continue
				var rdist := _river_dist_at(wp.x, wp.z)
				if rdist < river_bank_min_dist:
					continue
				var cand_north := wp.z < _river_z_at(wp.x)
				var side_pen := 0.0 if (cand_north == player_north) else 28.0
				var d_water := Vector2(wp.x - water_pos.x, wp.z - water_pos.z).length()
				var d_player := Vector2(wp.x - from_pos.x, wp.z - from_pos.z).length()
				var score := d_water * 2.2 + d_player * 0.25 + side_pen
				if score < best_score:
					best_score = score
					best_pt = wp
		if best_score < 16.0:
			break
	if best_score >= 1e8:
		return cell_to_world(_nearest_walkable_cell(c_water))
	return best_pt
