extends RefCounted
class_name InteriorPathfinder

# Fast, obstacle-aware 2D A* pathfinder for all 11 Hand-Painted Cutaway Diorama Interiors & 2nd Floors!
# Automatically builds an AStarGrid2D from the room's exact UV wall/furniture rectangles (fountains, beds,
# counters, tables, staircases, interior partition walls & archways) so click-to-move and click-to-talk
# walk smoothly AROUND every obstacle without ever getting stuck against a wall!

const MIN_X := -11.0
const MAX_X := 11.0
const MIN_Z := -10.0
const MAX_Z := 10.0
const CELL := 0.28 # Crisp 28 cm grid (~78x72 cells, builds in < 2 ms!)
const COLS := int((MAX_X - MIN_X) / CELL)
const ROWS := int((MAX_Z - MIN_Z) / CELL)

var _grid: AStarGrid2D
var _wall_rects: Array[Rect2] = []
var _inflate: float = 0.34

func build_from_wall_rects(rects: Array[Rect2], player_radius: float = 0.34) -> void:
	_wall_rects = rects.duplicate()
	_inflate = player_radius
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, COLS, ROWS)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()

	var inflated: Array[Rect2] = []
	for r in _wall_rects:
		inflated.append(r.grow(_inflate))

	for gy in range(ROWS):
		var wz := MIN_Z + (float(gy) + 0.5) * CELL
		for gx in range(COLS):
			var wx := MIN_X + (float(gx) + 0.5) * CELL
			var pt := Vector2(wx, wz)
			var blocked := false
			for ir in inflated:
				if ir.has_point(pt):
					blocked = true
					break
			if blocked:
				_grid.set_point_solid(Vector2i(gx, gy), true)

func _world_to_cell(xz: Vector2) -> Vector2i:
	var gx := clampi(int(floor((xz.x - MIN_X) / CELL)), 0, COLS - 1)
	var gy := clampi(int(floor((xz.y - MIN_Z) / CELL)), 0, ROWS - 1)
	return Vector2i(gx, gy)

func _cell_to_world(c: Vector2i) -> Vector3:
	return Vector3(MIN_X + (float(c.x) + 0.5) * CELL, 0.08, MIN_Z + (float(c.y) + 0.5) * CELL)

func _nearest_walkable_cell(c: Vector2i, max_r: int = 16) -> Vector2i:
	if not _grid.is_point_solid(c):
		return c
	var best := c
	var best_d2 := 999999
	for r in range(1, max_r + 1):
		var found := false
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if abs(dx) != r and abs(dy) != r:
					continue
				var nx := c.x + dx
				var ny := c.y + dy
				if nx < 0 or nx >= COLS or ny < 0 or ny >= ROWS:
					continue
				var cand := Vector2i(nx, ny)
				if not _grid.is_point_solid(cand):
					var d2 := dx * dx + dy * dy
					if d2 < best_d2:
						best_d2 = d2
						best = cand
						found = true
		if found:
			return best
	return c

func _segment_clear(a: Vector2, b: Vector2) -> bool:
	var dist := a.distance_to(b)
	if dist < 0.05:
		return true
	var steps := maxi(2, int(ceil(dist / (CELL * 0.45))))
	for i in range(1, steps):
		var t := float(i) / float(steps)
		var p := a.lerp(b, t)
		var c := _world_to_cell(p)
		if _grid.is_point_solid(c):
			return false
	return true

func find_path(from_w: Vector3, to_w: Vector3) -> Array[Vector3]:
	if _grid == null:
		return [Vector3(to_w.x, 0.08, to_w.z)]

	var start_xz := Vector2(from_w.x, from_w.z)
	var goal_xz := Vector2(to_w.x, to_w.z)
	var sc := _nearest_walkable_cell(_world_to_cell(start_xz))
	var gc := _nearest_walkable_cell(_world_to_cell(goal_xz))
	var goal_snapped := _cell_to_world(gc)

	# Fast path: direct line-of-sight straight across open floor!
	if not _grid.is_point_solid(_world_to_cell(goal_xz)) and _segment_clear(start_xz, goal_xz):
		return [Vector3(goal_xz.x, 0.08, goal_xz.y)]

	var id_path := _grid.get_id_path(sc, gc)
	if id_path.is_empty():
		return [goal_snapped]

	var raw_pts: Array[Vector2] = [start_xz]
	for i in range(1, id_path.size()):
		var w := _cell_to_world(id_path[i])
		raw_pts.append(Vector2(w.x, w.z))
	if not _grid.is_point_solid(_world_to_cell(goal_xz)):
		raw_pts[raw_pts.size() - 1] = goal_xz

	# Clean greedy string-pulling so EJ glides smoothly around fountains, beds & archways without grid zig-zag!
	var smooth_pts: Array[Vector2] = []
	var anchor := 0
	while anchor < raw_pts.size() - 1:
		var furthest := anchor + 1
		for j in range(raw_pts.size() - 1, anchor, -1):
			if _segment_clear(raw_pts[anchor], raw_pts[j]):
				furthest = j
				break
		smooth_pts.append(raw_pts[furthest])
		anchor = furthest

	var out: Array[Vector3] = []
	for pt in smooth_pts:
		out.append(Vector3(pt.x, 0.08, pt.y))
	return out
