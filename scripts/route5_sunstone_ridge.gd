extends "res://scripts/sunmeadow_gameplay.gd"

# Route 5: Sunstone Ridge — True Multi-Tiered 3D Terracotta Canyon & Highland Gorge!
# Faithfully built from the ground up to match the Sunstone Ridge concept art:
#  - Real 3D sculpted terracotta canyon walls with triplanar horizontal-strata sandstone & gold-ore shading
#  - Deep rushing canyon gorge river (-3.15m) fed by an animated NW cliffside waterfall & cascading SE falls
#  - Three high cliff-to-cliff arched timber bridges with rock-anchored abutments, mathematically locked to road splines
#  - South-Center Mining Camp nestled against a sheer 4.1m sculpted cliff face with the Sunstone Mine Tunnel carved flush into the rock,
#    3D steel minecart rail tracks, loaded ore carts, stone smelter furnace, pavilion tent, split-rail canyon edge fences,
#    Foreman Brann & RuneScape-style dense Copper/Tin/Iron/Silver ore clusters!
#  - East-Center Hijacked Frontier Caravan Watchpost on an elevated cliff terrace wrapped by a continuous 3D sharpened-log palisade wall,
#    Watchtower Gatehouse, 3D spike barricades, Syndicate tents, wind-animated crimson banners & Sergeant Korr + Scout Vel double-battle!
#  - North-East Ancient Sunstone Cairn Sanctuary on the highest sunlit plateau (+5.45m), reached via a 3D carved cliffside stairway!

const R5_WORLD_MIN := Vector2(-48.0, -48.0)
const R5_WORLD_SIZE := Vector2(96.0, 96.0)
const R5_SPLAT_PATH := "res://assets/textures/route5_sunstone_splat.png"
const R5_WATER_Y := -3.15

const R5_CAMP_CENTER := Vector2(-7.5, 22.0)
const R5_MINE_DOOR_XZ := Vector2(-15.0, 14.2)
const R5_WATCHPOST_CENTER := Vector2(24.5, 11.8)
const R5_CAIRN_CENTER := Vector2(22.5, -23.5)
const R5_CAIRN_PED_XZ := Vector2(22.5, -20.2)

# Exact Cliff-to-Cliff Bridge Endpoints (bridges & splatmap roads share these exact coordinates -> 0.00m alignment error!)
const R5_BR_WEST_A  := Vector2(-21.2,  -7.2)
const R5_BR_WEST_B  := Vector2(-11.0, -16.2)
const R5_BR_LOWER_A := Vector2(  3.6,  19.6)
const R5_BR_LOWER_B := Vector2( 15.2,  12.6)
const R5_BR_UPPER_A := Vector2(  6.2,  -2.5)
const R5_BR_UPPER_B := Vector2( 17.4,   4.8)
const R5_BR_HALF_W  := 1.82

# Carved Cliffside Stairway climbing from Central Spine (+2.85m) up to Sunstone Cairn Plateau (+5.45m)
const R5_STAIR_A := Vector2( 7.5, -10.8)
const R5_STAIR_B := Vector2(15.5, -17.8)

# Continuous Canyon Gorge Centerline extending far past both borders (-58 to +88) so the river NEVER cuts off in a pit!
const R5_STREAM_POINTS: Array[Vector2] = [
	Vector2(-36.0, -68.0),
	Vector2(-30.0, -40.0),
	Vector2(-25.5, -23.0), # NW Cliff Waterfall Plunge Pool!
	Vector2(-16.1, -11.7), # Under West Waterfall Bridge!
	Vector2( -4.5,  -1.0),
	Vector2(  4.5,   9.0),
	Vector2(  9.4,  16.1), # Under Lower Camp Bridge!
	Vector2( 15.2,  26.0),
	Vector2( 19.5,  36.5), # SE Lower Canyon Waterfall Cascade!
	Vector2( 24.5,  56.0),
	Vector2( 31.0,  86.0),
]

const R5_SCOUT_A_XZ := Vector2(23.2, 11.4)
const R5_SCOUT_B_XZ := Vector2(25.3, 11.7)

var _r5_splat_img: Image = null
var _r5_splat_w: int = 1
var _r5_splat_h: int = 1
var _r5_bridges: Array[Dictionary] = []

var _r5_scouts: Array[Dictionary] = []
var _r5_watchpost_battle_running: bool = false
var _r5_watchpost_prox_cd: float = 0.0
var _r5_scout_retreat_active: bool = false
var _r5_scout_retreat_on_done: Callable = Callable()
var _r5_scout_retreat_dust_t: float = 0.0

var _r5_cairn_light: OmniLight3D = null
var _r5_cairn_ring: MeshInstance3D = null
var _r5_cairn_marker: Sprite3D = null
var _r5_cairn_inter: Dictionary = {}
var _r5_furnace_light: OmniLight3D = null
var _r5_smoke_timer: float = 0.0
var _r5_mist_timer: float = 0.0

func _is_sunmeadow_village() -> bool:
	return false

func _get_zone_id() -> String:
	return "route5_sunstone_ridge"

func _get_zone_title() -> String:
	return "Sunstone Ridge"

func _get_zone_bgm() -> String:
	return "route"

func _get_default_spawn_pos() -> Vector3:
	return Vector3(-37.5, 0.0, 12.5)

func _get_bgm_zone_for_pos(_pos: Vector3) -> String:
	return "route"

func _roll_wild_encounter_level() -> int:
	return randi_range(6, 10)

func _ensure_r5_bridge_defs() -> void:
	if not _r5_bridges.is_empty():
		return
	for spec in [
		{"name": "SunstoneBridge_West",  "a": R5_BR_WEST_A,  "b": R5_BR_WEST_B,  "sag": 0.46},
		{"name": "SunstoneBridge_Lower", "a": R5_BR_LOWER_A, "b": R5_BR_LOWER_B, "sag": 0.50},
		{"name": "SunstoneBridge_Upper", "a": R5_BR_UPPER_A, "b": R5_BR_UPPER_B, "sag": 0.48},
	]:
		var pa: Vector2 = spec["a"]
		var pb: Vector2 = spec["b"]
		var dir := (pb - pa).normalized()
		var span := pa.distance_to(pb)
		var rot_rad := atan2(-dir.y, dir.x)
		_r5_bridges.append({
			"name": str(spec["name"]),
			"a": pa,
			"b": pb,
			"c": (pa + pb) * 0.5,
			"dir": dir,
			"span": span,
			"rot_rad": rot_rad,
			"rot_deg": rad_to_deg(rot_rad),
			"half_w": R5_BR_HALF_W,
			"sag": float(spec["sag"]),
		})

func _get_minimap_config() -> Dictionary:
	_ensure_r5_bridge_defs()
	var mm_bridges: Array = []
	for b in _r5_bridges:
		mm_bridges.append({
			"c": b["c"],
			"a": float(b["rot_rad"]),
			"half_len": float(b["span"]) * 0.5,
			"half_w": float(b["half_w"]),
			"wood": true,
		})
	return {
		"world_min": R5_WORLD_MIN,
		"world_size": R5_WORLD_SIZE,
		"splat_path": R5_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R5_STREAM_POINTS,
		"has_bridges": true,
		"bridges": mm_bridges,
		"has_fountain": false,
		"has_doors": false,
		"is_forest": false,
		"gate_markers": [
			{"pos": Vector2(-42.0, 12.5), "label": "West: Verdant Highlands"},
			{"pos": R5_MINE_DOOR_XZ,      "label": "Sunstone Mine Cave"},
		],
		"extra_buildings": [
			{"pos": R5_CAMP_CENTER,      "half": Vector2(6.5, 4.5), "col": Color(0.72, 0.50, 0.28, 1.0)},
			{"pos": R5_WATCHPOST_CENTER, "half": Vector2(5.2, 4.2), "col": Color(0.58, 0.22, 0.24, 1.0)},
			{"pos": R5_CAIRN_CENTER,     "half": Vector2(4.2, 3.6), "col": Color(0.95, 0.72, 0.24, 1.0)},
		],
		"poi_icons": [
			{"pos": R5_MINE_DOOR_XZ,     "icon": "mining",  "label": "Sunstone Mine Cave"},
			{"pos": R5_WATCHPOST_CENTER, "icon": "hunting", "label": "Hijacked Frontier Watchpost"},
			{"pos": R5_CAIRN_CENTER,     "icon": "alchemy", "label": "Ancient Sunstone Cairn"},
		],
		"neighbors": [
			{
				"side": "west", "seam": -42.5,
				"splat_path": "res://assets/textures/route4_splat.png",
				"world_min": Vector2(-48.0, -48.0), "world_size": Vector2(96.0, 96.0),
				"offset": Vector2(-84.5, 0.0), "is_forest": true,
			},
		],
	}

func _is_pos_near_water(pos: Vector3) -> bool:
	return _r5_stream_dist_at(pos.x, pos.z) <= 13.5

func _get_wild_encounter_table(near_water: bool = false) -> Array[Dictionary]:
	# Sunstone Ridge (Lv. 6–10) — Warm Canyon & Highland Wildkin!
	if near_water:
		return [
			{"id": "puddletad", "w": 110},
			{"id": "creeknewt", "w": 95},
			{"id": "dewsnail",  "w": 85},
			{"id": "mosshell",  "w": 70},
			{"id": "ringkit",   "w": 120},
			{"id": "sootpip",   "w": 111},
			{"id": "pebblite",  "w": 4},
			{"id": "morphkin",  "w": 3},
			{"id": "pyrofox",   "w": 2},
		]
	return [
		{"id": "sootpip",    "w": 150},
		{"id": "ringkit",    "w": 125},
		{"id": "buzznib",    "w": 95},
		{"id": "peepchick",  "w": 85},
		{"id": "cottontuft", "w": 75},
		{"id": "twigsprout", "w": 59},
		{"id": "pyrofox",    "w": 5},
		{"id": "pebblite",   "w": 4},
		{"id": "morphkin",   "w": 2},
	]

func _check_zone_gate_transitions() -> void:
	if player == null or _zone_transitioning or _zone_gate_grace > 0.0:
		return
	if hud != null and hud._battle_active:
		return
	if player.global_position.x <= -41.4 and absf(player.global_position.z - 12.5) <= 4.2:
		if not _check_zone_gate_by_target("route4_verdant_highlands", Vector3(-39.2, player.global_position.y, 12.5)):
			return
		_transition_to_zone("route4_verdant_highlands", Vector3(38.0, 0.0, 12.5), "west")

# ==============================================================================
# SPLAT, CANYON GORGE & MULTI-TIERED 3D HEIGHTFIELD
# ==============================================================================
func _load_r5_splat() -> void:
	if _r5_splat_img != null:
		return
	var abs_p := ProjectSettings.globalize_path(R5_SPLAT_PATH)
	if FileAccess.file_exists(abs_p):
		_r5_splat_img = Image.load_from_file(abs_p)
		if _r5_splat_img != null:
			_r5_splat_w = maxi(1, _r5_splat_img.get_width())
			_r5_splat_h = maxi(1, _r5_splat_img.get_height())

func _sample_r5_splat(wx: float, wz: float) -> Color:
	if _r5_splat_img == null:
		return Color(0, 0, 0, 1)
	var sx := clampi(int((wx - R5_WORLD_MIN.x) / R5_WORLD_SIZE.x * float(_r5_splat_w)), 0, _r5_splat_w - 1)
	var sy := clampi(int((wz - R5_WORLD_MIN.y) / R5_WORLD_SIZE.y * float(_r5_splat_h)), 0, _r5_splat_h - 1)
	return _r5_splat_img.get_pixel(sx, sy)

func _r5_stream_z_at(x: float) -> float:
	if x <= R5_STREAM_POINTS[0].x:
		return R5_STREAM_POINTS[0].y
	var n := R5_STREAM_POINTS.size()
	for i in range(n - 1):
		if x <= R5_STREAM_POINTS[i + 1].x:
			var p0: Vector2 = R5_STREAM_POINTS[maxi(0, i - 1)]
			var p1: Vector2 = R5_STREAM_POINTS[i]
			var p2: Vector2 = R5_STREAM_POINTS[i + 1]
			var p3: Vector2 = R5_STREAM_POINTS[mini(n - 1, i + 2)]
			var t := clampf((x - p1.x) / maxf(0.001, p2.x - p1.x), 0.0, 1.0)
			var t2 := t * t
			var t3 := t2 * t
			return 0.5 * (2.0 * p1.y + (-p0.y + p2.y) * t + (2.0 * p0.y - 5.0 * p1.y + 4.0 * p2.y - p3.y) * t2 + (-p0.y + 3.0 * p1.y - 3.0 * p2.y + p3.y) * t3)
	return R5_STREAM_POINTS[n - 1].y

func _r5_stream_dist_at(x: float, z: float) -> float:
	var best_d := 9999.0
	var p := Vector2(x, z)
	for i in range(R5_STREAM_POINTS.size() - 1):
		var a: Vector2 = R5_STREAM_POINTS[i]
		var b: Vector2 = R5_STREAM_POINTS[i + 1]
		var ab := b - a
		var ab_l2 := maxf(0.0001, ab.length_squared())
		var t := clampf((p - a).dot(ab) / ab_l2, 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best_d:
			best_d = d
	return best_d

func _r5_seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _r5_seg_t(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	return clampf((p - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)

func _r5_rounded_box_sdf(p: Vector2, center: Vector2, half_ext: Vector2, corner_r: float) -> float:
	var b := Vector2(maxf(0.1, half_ext.x - corner_r), maxf(0.1, half_ext.y - corner_r))
	var q := Vector2(absf(p.x - center.x), absf(p.y - center.y)) - b
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - corner_r

func _is_point_in_r5_bridge_deck(wx: float, wz: float, extra_len: float = 0.85, extra_w: float = 0.25) -> bool:
	_ensure_r5_bridge_defs()
	for b in _r5_bridges:
		var bc: Vector2 = b["c"]
		var rad: float = float(b["rot_rad"])
		var dx := wx - bc.x
		var dz := wz - bc.y
		var lx := dx * cos(rad) - dz * sin(rad)
		var lz := dx * sin(rad) + dz * cos(rad)
		if absf(lx) <= float(b["span"]) * 0.5 + extra_len and absf(lz) <= float(b["half_w"]) + extra_w:
			return true
	return false

func _sample_ground_y(x: float, z: float) -> float:
	var p := Vector2(x, z)
	# Subtle organic canyon mesa relief so cliff tops feel natural and hand-sculpted
	var rock_wob := sin(x * 0.22 + cos(z * 0.19) * 1.4) * 0.36 + cos(x * 0.43 - z * 0.38) * 0.14
	var mesa_roll := sin(x * 0.09 + 0.5) * cos(z * 0.08 - 0.3) * 0.18 + cos((x - z) * 0.06) * 0.10

	# 1. Base Highland Canyon Rim Elevation (West Rim + Central Spine sit proudly at ~+2.75m!)
	var h := 2.75 + mesa_roll

	# 2. West Trailhead Descent (smoothly slopes from West Rim down to y=0.0 at Verdant Highlands border x <= -38!)
	var west_gate_band := 1.0 - smoothstep(4.5, 11.5, absf(z - 12.5))
	var west_descent := smoothstep(-24.5, -37.5, x)
	h = lerpf(h, 0.0, west_descent * clampf(west_gate_band * 1.25, 0.0, 1.0))

	# 3. South-Center Prospectors' Mining Camp Recessed Canyon Bowl (y = +0.55)
	var camp_sdf := _r5_rounded_box_sdf(p, Vector2(-10.0, 23.0), Vector2(13.5, 8.4), 4.2)
	var camp_mask := 1.0 - smoothstep(-0.6, 3.2, camp_sdf + rock_wob * 0.45)
	h = lerpf(h, 0.55, camp_mask)

	# 3B. Sculpted Terracotta Cliff Bluff directly BEHIND the Mine Tunnel & Mining Camp (organic rounded mesa!)
	var mine_cliff_sdf := _r5_rounded_box_sdf(p, Vector2(-11.8, 6.2), Vector2(8.0, 4.8), 3.6)
	var mine_cliff_mask := 1.0 - smoothstep(-0.5, 2.8, mine_cliff_sdf + rock_wob * 0.48)
	h = lerpf(h, 4.65 + rock_wob * 0.35, mine_cliff_mask)

	# 3C. Smooth Walkable Road Ramp from West Fork (-28, 12.0) -> West Shoulder -> Mining Camp (-23, 21.8)
	var d_camp_ramp := _r5_seg_dist(p, Vector2(-28.0, 12.0), Vector2(-24.0, 21.2))
	if d_camp_ramp < 5.0:
		var t_cr := _r5_seg_t(p, Vector2(-28.0, 12.0), Vector2(-24.0, 21.2))
		var target_cr := lerpf(1.15, 0.55, t_cr)
		h = lerpf(h, target_cr, 1.0 - smoothstep(2.0, 5.0, d_camp_ramp))

	# 3D. Smooth Walkable Road Ramp from West Fork (-28, 12.0) -> West Rim Trail (-26.0, -5.0)
	var d_rim_ramp := _r5_seg_dist(p, Vector2(-28.8, 12.0), Vector2(-28.2, -4.5))
	if d_rim_ramp < 5.0:
		var t_rr := _r5_seg_t(p, Vector2(-28.8, 12.0), Vector2(-28.2, -4.5))
		var target_rr := lerpf(1.15, 2.65, t_rr)
		h = lerpf(h, target_rr, 1.0 - smoothstep(2.2, 5.0, d_rim_ramp))

	# 3E. Smooth Walkable Road Ramp from Mining Camp East (-1.5, 21.8) -> Lower Bridge Cliff Rim (3.6, 19.6, y=+1.35)
	var d_lb_ramp := _r5_seg_dist(p, Vector2(-2.0, 21.8), R5_BR_LOWER_A)
	if d_lb_ramp < 4.2:
		var t_lbr := _r5_seg_t(p, Vector2(-2.0, 21.8), R5_BR_LOWER_A)
		h = lerpf(h, lerpf(0.55, 1.35, t_lbr), 1.0 - smoothstep(1.6, 4.2, d_lb_ramp))

	# 4. East-Center Hijacked Watchpost Fortified Cliff Terrace (y = +2.45) + SE Caravan Overlook (y = +2.25)
	var wp_sdf := _r5_rounded_box_sdf(p, Vector2(25.2, 12.0), Vector2(9.2, 7.6), 3.2)
	var wp_mask := 1.0 - smoothstep(-0.5, 2.8, wp_sdf + rock_wob * 0.35)
	h = lerpf(h, 2.45, wp_mask)
	var se_road_sdf := _r5_rounded_box_sdf(p, Vector2(30.5, 27.0), Vector2(7.0, 8.2), 3.0)
	var se_mask := 1.0 - smoothstep(-0.5, 3.2, se_road_sdf + rock_wob * 0.35)
	h = lerpf(h, 2.25, se_mask)

	# 5. North-East Ancient Sunstone Cairn High Plateau (organic rounded sunlit mesa at y = +5.45!)
	var cairn_sdf := _r5_rounded_box_sdf(p, Vector2(23.5, -24.5), Vector2(11.6, 10.6), 5.6)
	var cairn_mask := 1.0 - smoothstep(-0.4, 2.9, cairn_sdf + rock_wob * 0.65)
	h = lerpf(h, 5.45, cairn_mask)

	# 5A. NW Upper Highland Rim behind the NW Waterfall (y = +4.65 so upper feeder stream sits recessed INSIDE real canyon banks!)
	var nw_shelf := smoothstep(-20.5, -26.5, z) * (1.0 - smoothstep(-10.0, 4.0, x))
	h = lerpf(h, maxf(h, 4.75 + rock_wob * 0.45), nw_shelf)

	# 5B. Carved Cliffside Stairway Ramp climbing smoothly from Central Spine (+2.85) to Sunstone Cairn (+5.45)!
	var d_stair := _r5_seg_dist(p, R5_STAIR_A, R5_STAIR_B)
	if d_stair < 4.4:
		var t_st := _r5_seg_t(p, R5_STAIR_A, R5_STAIR_B)
		var stair_y := lerpf(2.85, 5.45, t_st)
		h = lerpf(h, stair_y, 1.0 - smoothstep(1.95, 4.4, d_stair))

	# 6. Towering Outer 3D Terracotta Canyon Mountain Walls framing all 4 edges (ZERO flat 2D cliff stickers!)
	# Never raises inside West Trailhead opening (x < -33, z in [6, 19]) or inside SE Canyon Gorge!
	var rim_noise := sin(x * 0.16 + z * 0.13) * 1.15 + cos(x * 0.31 - z * 0.27) * 0.55
	# Far North & NE towering peaks behind the Sunstone Cairn & Upper Gorge
	var north_wall := smoothstep(-32.0, -44.0, z)
	h += north_wall * (5.2 + rim_noise * 0.8)
	# Far East mountain ridge behind the Watchpost & Cairn
	var east_wall := smoothstep(35.0, 46.5, x)
	h += east_wall * (4.8 + rim_noise * 0.7)
	# Far West bluffs flanking North & South of the West Trailhead pass
	var west_bluff_mask := smoothstep(-34.5, -45.0, x) * smoothstep(5.2, 10.8, absf(z - 12.5))
	h += west_bluff_mask * (4.2 + rim_noise * 0.6)
	# Far South canyon rim framing the Mining Camp (leaves East gorge & SE trail open!)
	var south_wall := smoothstep(32.5, 43.0, z) * (1.0 - smoothstep(6.0, 14.0, x))
	h += south_wall * (4.0 + rim_noise * 0.6)
	# Far SE ridge East of the river gorge
	var se_outer := smoothstep(36.0, 46.5, z) * smoothstep(26.5, 34.0, x)
	h += se_outer * (3.6 + rim_noise * 0.5)

	# 7. Exact Flat Landing Aprons at All 6 Bridge Endpoints (guarantees 100% seamless bridge-to-road transitions!)
	var br_aprons := [
		[R5_BR_WEST_A,  2.65],
		[R5_BR_WEST_B,  2.85],
		[R5_BR_LOWER_A, 1.35],
		[R5_BR_LOWER_B, 2.45],
		[R5_BR_UPPER_A, 2.85],
		[R5_BR_UPPER_B, 2.45],
	]
	for ap in br_aprons:
		var ad := p.distance_to(ap[0])
		if ad < 4.2:
			h = lerpf(h, float(ap[1]), 1.0 - smoothstep(1.6, 4.2, ad))

	# 8. Side Rocky Gorge Ravine carved cleanly beneath the Upper Watchpost Bridge ((6.2,-2.5) -> (17.4,4.8))!
	var d_side_ravine := _r5_seg_dist(p, Vector2(4.2, 8.2), Vector2(17.5, -5.2))
	if d_side_ravine < 5.8:
		var rav_t := 1.0 - smoothstep(2.2, 5.6, d_side_ravine + rock_wob * 0.38)
		h = lerpf(h, -2.65 + rock_wob * 0.25, rav_t)

	# 9. DEEP SCULPTED MAIN CANYON GORGE & WATERFALL CLIFFS!
	var rdist := _r5_stream_dist_at(x, z)
	# Upstream of NW Waterfall (z < -24.0): recessed rocky feeder channel (bed at y=+2.25, banks at y=+4.75, water at y=+3.15!)
	var nw_falls_drop := smoothstep(-25.2, -21.8, z)
	# Downstream of SE Lower Falls (z > 35.5): river cascades cleanly over a rocky shelf down into the lower gorge!
	var se_falls_drop := smoothstep(34.6, 38.4, z)
	var bed_y := lerpf(2.25, -4.35, nw_falls_drop) - se_falls_drop * 2.45

	var gorge_half_w := lerpf(2.2, 4.0, nw_falls_drop)
	var gorge_rim_w := gorge_half_w + lerpf(2.6, 3.4, nw_falls_drop)
	if rdist < gorge_rim_w + 1.0:
		var crag := sin(x * 0.48 + z * 0.42) * 0.34 + cos(x * 0.95 - z * 0.85) * 0.14
		var g_t := 1.0 - smoothstep(gorge_half_w - 0.5, gorge_rim_w, rdist + crag)
		h = lerpf(h, bed_y, g_t)

	return h

func _sample_walkable_y(wx: float, wz: float) -> float:
	_ensure_r5_bridge_defs()
	var gy := _sample_ground_y(wx, wz)
	for b in _r5_bridges:
		var bc: Vector2 = b["c"]
		var rad: float = float(b["rot_rad"])
		var span: float = float(b["span"])
		var half_span := span * 0.5 + 0.45
		var half_w: float = float(b["half_w"])
		var dx := wx - bc.x
		var dz := wz - bc.y
		var lx := dx * cos(rad) - dz * sin(rad)
		var lz := dx * sin(rad) + dz * cos(rad)
		if absf(lx) <= half_span and absf(lz) <= half_w + 0.35:
			var t := clampf((lx + half_span) / (half_span * 2.0), 0.0, 1.0)
			var pa: Vector2 = b["a"]
			var pb: Vector2 = b["b"]
			var ya := _sample_ground_y(pa.x, pa.y)
			var yb := _sample_ground_y(pb.x, pb.y)
			var deck_y := lerpf(ya, yb, t) - sin(t * PI) * float(b.get("sag", 0.48))
			gy = maxf(gy, deck_y)
	return gy

func _r5_slope_at(wx: float, wz: float) -> float:
	var hl := _sample_ground_y(wx - 0.65, wz)
	var hr := _sample_ground_y(wx + 0.65, wz)
	var hb := _sample_ground_y(wx, wz - 0.65)
	var hf := _sample_ground_y(wx, wz + 0.65)
	return Vector2((hr - hl) / 1.30, (hf - hb) / 1.30).length()

func _is_r5_clear_of_roads(wx: float, wz: float, margin: float = 1.25) -> bool:
	if _r5_stream_dist_at(wx, wz) < 7.2 + margin * 0.45:
		return false
	if _sample_ground_y(wx, wz) < 0.20 or _r5_slope_at(wx, wz) > 0.38:
		return false
	if _is_point_in_r5_bridge_deck(wx, wz, 2.2, 1.4):
		return false
	var p := Vector2(wx, wz)
	if p.distance_to(R5_CAMP_CENTER) < 9.5 or p.distance_to(R5_WATCHPOST_CENTER) < 9.2 or p.distance_to(R5_CAIRN_CENTER) < 8.4:
		return false
	if p.distance_to(R5_MINE_DOOR_XZ) < 5.6:
		return false
	if _r5_seg_dist(p, R5_STAIR_A, R5_STAIR_B) < 3.6:
		return false
	var c0 := _sample_r5_splat(wx, wz)
	if c0.g > 0.14 or c0.r > 0.14:
		return false
	if margin > 0.1:
		for ang_i in range(8):
			var a := float(ang_i) * (TAU / 8.0)
			var c1 := _sample_r5_splat(wx + cos(a) * margin, wz + sin(a) * margin)
			if c1.g > 0.14 or c1.r > 0.14:
				return false
	return true

func _ensure_r5_off_road(pos_xz: Vector2, margin: float = 1.35) -> Vector2:
	if _is_r5_clear_of_roads(pos_xz.x, pos_xz.y, margin):
		return pos_xz
	for r_step in [1.0, 2.0, 3.2, 4.5, 6.0]:
		for ang_i in range(12):
			var a := float(ang_i) * (TAU / 12.0)
			var cand := pos_xz + Vector2(cos(a) * r_step, sin(a) * r_step)
			if cand.x < -38.5 or cand.x > 38.5 or cand.y < -38.5 or cand.y > 38.5:
				continue
			if _is_r5_clear_of_roads(cand.x, cand.y, margin):
				return cand
	return pos_xz

# ==============================================================================
# 1. HIGH-RES 3D SCULPTED CANYON TERRAIN, GORGE RIVER, WATERFALLS & 3 BRIDGES
# ==============================================================================
func _build_zone_geometry() -> void:
	_ensure_r5_bridge_defs()
	_load_r5_splat()
	if get_node_or_null("VillageProps") == null:
		var vp := Node3D.new()
		vp.name = "VillageProps"
		add_child(vp)
	_build_r5_terrain_mesh()
	_build_r5_stream_waterfalls_and_bridges()
	_build_r5_cliff_stairs()
	_build_r5_canyon_rim_safety_colliders()

func _build_r5_terrain_mesh() -> void:
	const MESH_MIN := -104.0
	const MESH_SIZE := 208.0
	const SUBDIV := 310 # ~0.67m crisp vertex resolution extending far past all borders!
	var step_x := MESH_SIZE / float(SUBDIV)
	var step_z := MESH_SIZE / float(SUBDIV)

	var heights := PackedFloat32Array()
	heights.resize((SUBDIV + 1) * (SUBDIV + 1))
	for iz in range(SUBDIV + 1):
		var wz := MESH_MIN + float(iz) * step_z
		for ix in range(SUBDIV + 1):
			var wx := MESH_MIN + float(ix) * step_x
			heights[iz * (SUBDIV + 1) + ix] = _sample_ground_y(wx, wz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(SUBDIV):
		for ix in range(SUBDIV):
			var p00 := Vector3(MESH_MIN + float(ix) * step_x, heights[iz * (SUBDIV + 1) + ix], MESH_MIN + float(iz) * step_z)
			var p10 := Vector3(MESH_MIN + float(ix + 1) * step_x, heights[iz * (SUBDIV + 1) + (ix + 1)], MESH_MIN + float(iz) * step_z)
			var p01 := Vector3(MESH_MIN + float(ix) * step_x, heights[(iz + 1) * (SUBDIV + 1) + ix], MESH_MIN + float(iz + 1) * step_z)
			var p11 := Vector3(MESH_MIN + float(ix + 1) * step_x, heights[(iz + 1) * (SUBDIV + 1) + (ix + 1)], MESH_MIN + float(iz + 1) * step_z)
			var n00 := _r5_grid_normal(heights, SUBDIV, ix, iz, step_x, step_z)
			var n10 := _r5_grid_normal(heights, SUBDIV, ix + 1, iz, step_x, step_z)
			var n01 := _r5_grid_normal(heights, SUBDIV, ix, iz + 1, step_x, step_z)
			var n11 := _r5_grid_normal(heights, SUBDIV, ix + 1, iz + 1, step_x, step_z)
			var uv00 := Vector2(float(ix) / float(SUBDIV), float(iz) / float(SUBDIV))
			var uv10 := Vector2(float(ix + 1) / float(SUBDIV), float(iz) / float(SUBDIV))
			var uv01 := Vector2(float(ix) / float(SUBDIV), float(iz + 1) / float(SUBDIV))
			var uv11 := Vector2(float(ix + 1) / float(SUBDIV), float(iz + 1) / float(SUBDIV))
			st.set_normal(n00); st.set_uv(uv00); st.add_vertex(p00)
			st.set_normal(n10); st.set_uv(uv10); st.add_vertex(p10)
			st.set_normal(n11); st.set_uv(uv11); st.add_vertex(p11)
			st.set_normal(n00); st.set_uv(uv00); st.add_vertex(p00)
			st.set_normal(n11); st.set_uv(uv11); st.add_vertex(p11)
			st.set_normal(n01); st.set_uv(uv01); st.add_vertex(p01)

	var mesh := st.commit()
	var terrain_mi := MeshInstance3D.new()
	terrain_mi.name = "GroundTerrain"
	terrain_mi.mesh = mesh

	var sh := load("res://shaders/terrain_sunstone_canyon.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("splat_map", GameState.load_tex(R5_SPLAT_PATH))
	mat.set_shader_parameter("tex_grass", GameState.load_tex("res://assets/textures/tex-highland-grass-gold.jpg"))
	mat.set_shader_parameter("tex_cobble", GameState.load_tex("res://assets/textures/tex-cobble.jpg"))
	mat.set_shader_parameter("tex_dirt", GameState.load_tex("res://assets/textures/tex-red-earth-trail.jpg"))
	mat.set_shader_parameter("tex_cliff", GameState.load_tex("res://assets/textures/tex-canyon-cliff-terracotta.jpg"))
	mat.set_shader_parameter("tex_meadow_west", GameState.load_tex("res://assets/textures/tex-meadow-grass.jpg"))
	mat.set_shader_parameter("world_min", R5_WORLD_MIN)
	mat.set_shader_parameter("world_size", R5_WORLD_SIZE)
	mat.set_shader_parameter("water_level_y", R5_WATER_Y)
	var r4_sp := GameState.load_tex("res://assets/textures/route4_splat.png")
	if r4_sp != null:
		mat.set_shader_parameter("neighbor_splat_map", r4_sp)
		mat.set_shader_parameter("neighbor_side", 2) # West neighbor = Verdant Highlands
		mat.set_shader_parameter("neighbor_world_min", Vector2(-48.0, -48.0))
		mat.set_shader_parameter("neighbor_world_size", Vector2(96.0, 96.0))
		mat.set_shader_parameter("neighbor_offset", Vector2(-84.5, 0.0))
		mat.set_shader_parameter("neighbor_seam", -42.5)
	terrain_mi.material_override = mat
	terrain_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(terrain_mi)

	var sb := StaticBody3D.new()
	sb.name = "GroundCollider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	sb.add_child(cs)
	terrain_mi.add_child(sb)

func _r5_grid_normal(heights: PackedFloat32Array, subdiv: int, ix: int, iz: int, sx: float, sz: float) -> Vector3:
	var xm := maxi(0, ix - 1); var xp := mini(subdiv, ix + 1)
	var zm := maxi(0, iz - 1); var zp := mini(subdiv, iz + 1)
	var hl := heights[iz * (subdiv + 1) + xm]; var hr := heights[iz * (subdiv + 1) + xp]
	var hd := heights[zm * (subdiv + 1) + ix]; var hu := heights[zp * (subdiv + 1) + ix]
	return Vector3(-(hr - hl) / maxf(0.01, float(xp - xm) * sx), 1.0, -(hu - hd) / maxf(0.01, float(zp - zm) * sz)).normalized()

func _build_r5_water_ribbon(mesh_name: String, x_start: float, x_end: float, water_y: float, half_w: float, segs: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = []
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var x := lerpf(x_start, x_end, t)
		pts.append(Vector2(x, _r5_stream_z_at(x)))
	for i in range(segs):
		var c0 := pts[i]
		var c1 := pts[i + 1]
		var dir0 := (pts[mini(segs, i + 1)] - pts[maxi(0, i - 1)]).normalized()
		var dir1 := (pts[mini(segs, i + 2)] - pts[i]).normalized()
		var n0 := Vector2(-dir0.y, dir0.x)
		var n1 := Vector2(-dir1.y, dir1.x)
		var p00 := Vector3(c0.x - n0.x * half_w, water_y, c0.y - n0.y * half_w)
		var p01 := Vector3(c0.x + n0.x * half_w, water_y, c0.y + n0.y * half_w)
		var p10 := Vector3(c1.x - n1.x * half_w, water_y, c1.y - n1.y * half_w)
		var p11 := Vector3(c1.x + n1.x * half_w, water_y, c1.y + n1.y * half_w)
		var u0 := float(i) / float(segs) * 7.5
		var u1 := float(i + 1) / float(segs) * 7.5
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p00)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p10)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p11)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p00)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p11)
		st.set_normal(Vector3.UP); st.set_uv(Vector2(u0, 1.0)); st.add_vertex(p01)
	var water_mi := MeshInstance3D.new()
	water_mi.name = mesh_name
	water_mi.mesh = st.commit()
	var wsh := load("res://shaders/crystal_spring_water.gdshader") as Shader
	var wmat := ShaderMaterial.new()
	wmat.shader = wsh
	var wtex := GameState.load_tex("res://assets/textures/tex-water-storybook.jpg")
	if wtex != null:
		wmat.set_shader_parameter("tex_water", wtex)
	water_mi.material_override = wmat
	water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mi)

func _build_r5_waterfall(wf_name: String, top_pos: Vector3, bot_pos: Vector3, width: float, facing_yaw_deg: float) -> void:
	# Curved falling water curtain pouring smoothly over the cliff lip into the canyon gorge pool!
	var wf_root := Node3D.new()
	wf_root.name = wf_name
	wf_root.position = Vector3(top_pos.x, 0.0, top_pos.z)
	wf_root.rotation_degrees = Vector3(0.0, facing_yaw_deg, 0.0)
	add_child(wf_root)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 16
	const COLS := 8
	var h_drop := top_pos.y - bot_pos.y
	var fwd_reach := Vector2(bot_pos.x - top_pos.x, bot_pos.z - top_pos.z).length()
	var half_w := width * 0.5
	for r in range(ROWS):
		var v0 := float(r) / float(ROWS)
		var v1 := float(r + 1) / float(ROWS)
		# Parabolic waterfall arc curving outward over the cliff rim and plunging downward
		var y0 := top_pos.y - h_drop * (v0 * v0 * 0.55 + v0 * 0.45)
		var y1 := top_pos.y - h_drop * (v1 * v1 * 0.55 + v1 * 0.45)
		var z0 := fwd_reach * sqrt(v0)
		var z1 := fwd_reach * sqrt(v1)
		for c in range(COLS):
			var u0 := float(c) / float(COLS)
			var u1 := float(c + 1) / float(COLS)
			var x0 := lerpf(-half_w, half_w, u0)
			var x1 := lerpf(-half_w, half_w, u1)
			var p00 := Vector3(x0, y0, z0); var p10 := Vector3(x1, y0, z0)
			var p01 := Vector3(x0, y1, z1); var p11 := Vector3(x1, y1, z1)
			var nrm := Vector3(0.0, 0.25, 1.0).normalized()
			st.set_normal(nrm); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(nrm); st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_normal(nrm); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_normal(nrm); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(nrm); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_normal(nrm); st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/canyon_waterfall.gdshader") as Shader
	mat.set_shader_parameter("tex_waterfall", GameState.load_tex("res://assets/textures/tex-canyon-waterfall.jpg"))
	mat.set_shader_parameter("scroll_speed", 0.72)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(mi)

	# Frothy soft lip crest hiding the seam where the flat stream bends over the waterfall cliff!
	var lip_mi := MeshInstance3D.new()
	var lm := PlaneMesh.new()
	lm.size = Vector2(width * 1.12, 1.55)
	lip_mi.mesh = lm
	var lmat := StandardMaterial3D.new()
	var soft_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if soft_tex != null:
		lmat.albedo_texture = soft_tex
	lmat.albedo_color = Color(0.92, 0.98, 1.0, 0.82)
	lmat.emission_enabled = true; lmat.emission = Color(0.80, 0.95, 1.0); lmat.emission_energy_multiplier = 0.45
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	lip_mi.material_override = lmat
	lip_mi.position = Vector3(0.0, top_pos.y + 0.05, 0.15)
	lip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(lip_mi)

	# Soft radial misty plunge-pool spray decal (organic feathered foam!)
	var foam_mi := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(width * 1.95, width * 1.55)
	foam_mi.mesh = fm
	var fmat := StandardMaterial3D.new()
	if soft_tex != null:
		fmat.albedo_texture = soft_tex
	fmat.albedo_color = Color(0.92, 0.98, 1.0, 0.78)
	fmat.emission_enabled = true; fmat.emission = Color(0.76, 0.94, 0.98); fmat.emission_energy_multiplier = 0.45
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	foam_mi.material_override = fmat
	foam_mi.position = Vector3(0.0, bot_pos.y + 0.06, fwd_reach)
	foam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(foam_mi)

func _build_r5_stream_waterfalls_and_bridges() -> void:
	# 1. Upper NW Feeder Stream (tucked cleanly inside its carved rocky canyon notch at y=+3.15, meeting the waterfall crest seamlessly!)
	var nw_lip_z := _r5_stream_z_at(-26.1)
	var se_lip_z := _r5_stream_z_at(19.0)
	_build_r5_water_ribbon("CanyonUpperFeederWater", -35.8, -26.05, 3.15, 2.35, 18)
	# 2. Main Deep Canyon Gorge River (y=-3.15, from NW Plunge Pool cleanly into the exact SE Waterfall crest!)
	_build_r5_water_ribbon("CanyonStreamWater", -25.4, 19.05, R5_WATER_Y, 4.9, 68)
	# 3. Lower SE Outflow River (below SE Lower Falls, y=-5.55, extending completely off-map to x=31, z=86!)
	_build_r5_water_ribbon("CanyonLowerOutflowWater", 19.6, 30.8, R5_WATER_Y - 2.40, 5.4, 26)

	# 4. Animated Sparkling Waterfalls (curling directly over the exact river lip with ZERO gap or horizontal overhang!)
	_build_r5_waterfall("NWCanyonWaterfall", Vector3(-26.1, 3.18, nw_lip_z - 0.18), Vector3(-24.8, R5_WATER_Y, nw_lip_z + 2.55), 5.0, 19.0)
	_build_r5_waterfall("SECanyonWaterfall", Vector3( 19.0, R5_WATER_Y + 0.03, se_lip_z - 0.20), Vector3(20.1, R5_WATER_Y - 2.40, se_lip_z + 2.85), 9.6, 15.0)

	# 5. Three High Cliff-to-Cliff Arched Timber Bridges (anchored with deep stone/timber abutments into the rock!)
	for b in _r5_bridges:
		_build_r5_canyon_bridge(b)

func _build_r5_canyon_bridge(b: Dictionary) -> void:
	# Authentic Sunstone Canyon Sagging Rope-and-Timber Suspension Bridge (matching the concept art —
	# totally distinct from Sunmeadow's flat wooden bridges!):
	#  - Natural catenary-sagging wooden plank catwalk dipping gracefully over the gorge
	#  - Heavy cliff-anchored timber anchor pylons with iron collars & back-stay cables
	#  - Thick braided hemp main suspension cables, mid safety ropes & vertical rope hangers!
	var pa: Vector2 = b["a"]
	var pb: Vector2 = b["b"]
	var bc: Vector2 = b["c"]
	var span: float = float(b["span"])
	var half_span := span * 0.5
	var half_w: float = float(b["half_w"])
	var sag_h: float = float(b.get("sag", 0.48))
	var ya := _sample_ground_y(pa.x, pa.y)
	var yb := _sample_ground_y(pb.x, pb.y)

	var br_root := Node3D.new()
	br_root.name = str(b["name"])
	br_root.position = Vector3(bc.x, 0.0, bc.y)
	br_root.rotation_degrees = Vector3(0.0, float(b["rot_deg"]), 0.0)
	add_child(br_root)

	var plank_mat := StandardMaterial3D.new()
	plank_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	plank_mat.albedo_color = Color(0.88, 0.74, 0.56)
	plank_mat.uv1_scale = Vector3(0.70, 0.70, 0.70)
	plank_mat.roughness = 0.88
	plank_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var timber_mat := StandardMaterial3D.new()
	timber_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	timber_mat.albedo_color = Color(0.56, 0.40, 0.26)
	timber_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	timber_mat.roughness = 0.90
	timber_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var rope_mat := StandardMaterial3D.new()
	rope_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	rope_mat.albedo_color = Color(0.80, 0.68, 0.46)
	rope_mat.roughness = 0.94

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.28, 0.27, 0.26)
	iron_mat.metallic = 0.55; iron_mat.roughness = 0.50

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-canyon-cliff-terracotta.jpg")
	stone_mat.albedo_color = Color(0.84, 0.70, 0.56)
	stone_mat.uv1_scale = Vector3(0.50, 0.50, 0.50)
	stone_mat.roughness = 0.90

	# 1. Smooth Invisible Sagging Walkable Collision Deck (100% locked to _sample_walkable_y!)
	var ext := 0.55
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	const B_SEGS := 20
	for i in range(B_SEGS):
		var t0 := float(i) / float(B_SEGS)
		var t1 := float(i + 1) / float(B_SEGS)
		var x0 := lerpf(-half_span - ext, half_span + ext, t0)
		var x1 := lerpf(-half_span - ext, half_span + ext, t1)
		var y0 := lerpf(ya, yb, t0) - sin(t0 * PI) * sag_h
		var y1 := lerpf(ya, yb, t1) - sin(t1 * PI) * sag_h
		var p00 := Vector3(x0, y0, -half_w); var p10 := Vector3(x1, y1, -half_w)
		var p01 := Vector3(x0, y0,  half_w); var p11 := Vector3(x1, y1,  half_w)
		var nrm := Vector3(y0 - y1, x1 - x0, 0.0).normalized()
		bst.set_normal(nrm); bst.set_uv(Vector2(t0 * 3.8, 0.0)); bst.add_vertex(p00)
		bst.set_normal(nrm); bst.set_uv(Vector2(t1 * 3.8, 0.0)); bst.add_vertex(p10)
		bst.set_normal(nrm); bst.set_uv(Vector2(t1 * 3.8, 1.0)); bst.add_vertex(p11)
		bst.set_normal(nrm); bst.set_uv(Vector2(t0 * 3.8, 0.0)); bst.add_vertex(p00)
		bst.set_normal(nrm); bst.set_uv(Vector2(t1 * 3.8, 1.0)); bst.add_vertex(p11)
		bst.set_normal(nrm); bst.set_uv(Vector2(t0 * 3.8, 1.0)); bst.add_vertex(p01)
	var deck_mesh := bst.commit()
	var br_sb := StaticBody3D.new()
	br_sb.name = "PierDeckCollider"
	br_sb.collision_layer = 1
	br_sb.collision_mask = 0
	var br_cs := CollisionShape3D.new()
	br_cs.shape = deck_mesh.create_trimesh_shape()
	br_sb.add_child(br_cs)
	br_root.add_child(br_sb)

	# 2. Individual Hand-Laid Rustic Weathered Timber Catwalk Planks following the exact catenary sag!
	var rng_p := RandomNumberGenerator.new()
	rng_p.seed = int(bc.x * 91.0 + bc.y * 53.0)
	var total_deck_len := (half_span + ext) * 2.0
	var n_planks := maxi(16, int(round(total_deck_len / 0.52)))
	var plank_step := total_deck_len / float(n_planks)
	for pi in range(n_planks):
		var t := (float(pi) + 0.5) / float(n_planks)
		var px := lerpf(-half_span - ext, half_span + ext, t)
		var py := lerpf(ya, yb, t) - sin(t * PI) * sag_h
		var dt := 0.015
		var ya_d := lerpf(ya, yb, clampf(t - dt, 0.0, 1.0)) - sin(clampf(t - dt, 0.0, 1.0) * PI) * sag_h
		var yb_d := lerpf(ya, yb, clampf(t + dt, 0.0, 1.0)) - sin(clampf(t + dt, 0.0, 1.0) * PI) * sag_h
		var slope_ang := atan2(yb_d - ya_d, total_deck_len * dt * 2.0)
		var p_mi := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(plank_step * 0.84, 0.13, half_w * 2.0 + rng_p.randf_range(-0.10, 0.08))
		p_mi.mesh = pm; p_mi.material_override = plank_mat
		p_mi.position = Vector3(px, py - 0.065, rng_p.randf_range(-0.03, 0.03))
		p_mi.rotation = Vector3(rng_p.randf_range(-0.012, 0.012), rng_p.randf_range(-0.018, 0.018), slope_ang)
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		br_root.add_child(p_mi)

	# 3. Twin Underside Sagging Load-Bearing Hemp Cables + Timber Stringers supporting the planks!
	for rz: float in [-half_w + 0.24, half_w - 0.24]:
		for i in range(12):
			var t0 := float(i) / 12.0
			var t1 := float(i + 1) / 12.0
			var x0 := lerpf(-half_span - 0.45, half_span + 0.45, t0)
			var x1 := lerpf(-half_span - 0.45, half_span + 0.45, t1)
			var y0 := lerpf(ya, yb, t0) - sin(t0 * PI) * sag_h - 0.16
			var y1 := lerpf(ya, yb, t1) - sin(t1 * PI) * sag_h - 0.16
			var seg_v := Vector3(x1 - x0, y1 - y0, 0.0)
			var cab := MeshInstance3D.new()
			var cm := CylinderMesh.new(); cm.top_radius = 0.065; cm.bottom_radius = 0.065; cm.height = seg_v.length() + 0.05; cm.radial_segments = 7
			cab.mesh = cm; cab.material_override = rope_mat
			cab.position = Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, rz)
			cab.rotation.z = atan2(y1 - y0, x1 - x0) - PI * 0.5
			cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			br_root.add_child(cab)

	# 4. Deep Stone Cliff Abutments + Tall Rugged Timber Suspension Anchor Pylons & Back-Stay Ropes at BOTH Cliff Rims!
	var pylon_h := 2.05
	for end_i in range(2):
		var ex := (-half_span - 0.30) if end_i == 0 else (half_span + 0.30)
		var ey := ya if end_i == 0 else yb
		var s_sign := -1.0 if end_i == 0 else 1.0
		var abut := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(1.85, 6.2, half_w * 2.0 + 0.65)
		abut.mesh = am; abut.material_override = stone_mat
		abut.position = Vector3(ex, ey - 3.15, 0.0)
		abut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		br_root.add_child(abut)

		for pz: float in [-half_w - 0.06, half_w + 0.06]:
			# Heavy square anchor pylon post
			var pylon := MeshInstance3D.new()
			var pym := BoxMesh.new(); pym.size = Vector3(0.32, pylon_h + 0.55, 0.32)
			pylon.mesh = pym; pylon.material_override = timber_mat
			pylon.position = Vector3(ex, ey + pylon_h * 0.5 - 0.15, pz)
			pylon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			br_root.add_child(pylon)

			# Iron strap collar near top of pylon
			var band := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(0.36, 0.14, 0.36)
			band.mesh = bm; band.material_override = iron_mat
			band.position = Vector3(ex, ey + pylon_h - 0.28, pz)
			br_root.add_child(band)

			# Diagonal anchor back-stay rope staked into the cliff behind the pylon!
			var anchor_top := Vector3(ex, ey + pylon_h - 0.24, pz)
			var anchor_bot := Vector3(ex + s_sign * 1.65, ey - 0.12, pz)
			var av := anchor_bot - anchor_top
			var stay := MeshInstance3D.new()
			var sm := CylinderMesh.new(); sm.top_radius = 0.055; sm.bottom_radius = 0.055; sm.height = av.length(); sm.radial_segments = 7
			stay.mesh = sm; stay.material_override = rope_mat
			stay.position = (anchor_top + anchor_bot) * 0.5
			stay.rotation.z = atan2(av.y, av.x) - PI * 0.5
			stay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			br_root.add_child(stay)

	# 5. Sweeping Catenary Hemp Suspension Cables, Secondary Mid-Safety Rope & Vertical Hanger Ropes along BOTH sides!
	const ROPE_SEGS := 14
	var x_a := -half_span - 0.30
	var x_b :=  half_span + 0.30
	var top_a := ya + pylon_h - 0.24
	var top_b := yb + pylon_h - 0.24
	var cable_dip := 1.08 + sag_h * 0.45
	for rz: float in [-half_w - 0.06, half_w + 0.06]:
		for i in range(ROPE_SEGS):
			var t0 := float(i) / float(ROPE_SEGS)
			var t1 := float(i + 1) / float(ROPE_SEGS)
			var rx0 := lerpf(x_a, x_b, t0)
			var rx1 := lerpf(x_a, x_b, t1)
			# Upper sweeping catenary suspension cable
			var cy0 := lerpf(top_a, top_b, t0) - sin(t0 * PI) * cable_dip
			var cy1 := lerpf(top_a, top_b, t1) - sin(t1 * PI) * cable_dip
			var main_rope := MeshInstance3D.new()
			var mrm := CylinderMesh.new(); mrm.top_radius = 0.068; mrm.bottom_radius = 0.068
			mrm.height = Vector2(rx1 - rx0, cy1 - cy0).length() + 0.05; mrm.radial_segments = 7
			main_rope.mesh = mrm; main_rope.material_override = rope_mat
			main_rope.position = Vector3((rx0 + rx1) * 0.5, (cy0 + cy1) * 0.5, rz)
			main_rope.rotation.z = atan2(cy1 - cy0, rx1 - rx0) - PI * 0.5
			main_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			br_root.add_child(main_rope)

			# Lower mid-height safety rope paralleling the sagging deck
			var dy0 := lerpf(ya, yb, t0) - sin(t0 * PI) * sag_h + 0.46
			var dy1 := lerpf(ya, yb, t1) - sin(t1 * PI) * sag_h + 0.46
			var mid_rope := MeshInstance3D.new()
			var mmr := CylinderMesh.new(); mmr.top_radius = 0.042; mmr.bottom_radius = 0.042
			mmr.height = Vector2(rx1 - rx0, dy1 - dy0).length() + 0.04; mmr.radial_segments = 6
			mid_rope.mesh = mmr; mid_rope.material_override = rope_mat
			mid_rope.position = Vector3((rx0 + rx1) * 0.5, (dy0 + dy1) * 0.5, rz)
			mid_rope.rotation.z = atan2(dy1 - dy0, rx1 - rx0) - PI * 0.5
			mid_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			br_root.add_child(mid_rope)

			# Vertical rope hangers lashing the upper suspension cable down to the sagging planks!
			if i > 0:
				var deck_y0 := lerpf(ya, yb, t0) - sin(t0 * PI) * sag_h - 0.04
				var hang_h := maxf(0.25, cy0 - deck_y0)
				var hanger := MeshInstance3D.new()
				var hm := CylinderMesh.new(); hm.top_radius = 0.030; hm.bottom_radius = 0.030; hm.height = hang_h; hm.radial_segments = 6
				hanger.mesh = hm; hanger.material_override = rope_mat
				hanger.position = Vector3(rx0, deck_y0 + hang_h * 0.5, rz)
				hanger.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				br_root.add_child(hanger)

	# 6. Solid Invisible Bridge Guardrail Colliders (prevents EVER slipping sideways off the rope bridge!)
	var mid_y := (ya + yb) * 0.5 - sag_h * 0.5
	for side_idx: int in range(2):
		var rz_wall: float = (-half_w - 0.06) if side_idx == 0 else (half_w + 0.06)
		var rail_sb := StaticBody3D.new()
		rail_sb.name = "BridgeRailWall_%s" % ("N" if side_idx == 0 else "S")
		rail_sb.collision_layer = 3
		rail_sb.collision_mask = 0
		var rail_cs := CollisionShape3D.new()
		var rail_box := BoxShape3D.new()
		rail_box.size = Vector3(span + 1.40, 4.4, 0.46)
		rail_cs.shape = rail_box
		rail_cs.position = Vector3(0.0, mid_y + 1.20, rz_wall)
		rail_sb.add_child(rail_cs)
		br_root.add_child(rail_sb)

func _build_r5_cliff_stairs() -> void:
	# Hand-crafted 3D Carved Timber & Sandstone Cliffside Stairway ascending to the Ancient Sunstone Cairn!
	var stairs_root := Node3D.new()
	stairs_root.name = "SunstoneCairnStairway"
	add_child(stairs_root)

	var step_mat := StandardMaterial3D.new()
	step_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	step_mat.albedo_color = Color(0.92, 0.78, 0.58)
	step_mat.roughness = 0.88

	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-canyon-cliff-terracotta.jpg")
	curb_mat.albedo_color = Color(0.94, 0.78, 0.60)
	curb_mat.roughness = 0.90

	var dir := (R5_STAIR_B - R5_STAIR_A).normalized()
	var yaw := atan2(-dir.y, dir.x)
	var total_len := R5_STAIR_A.distance_to(R5_STAIR_B)
	const NUM_STEPS := 18
	for i in range(NUM_STEPS):
		var t := (float(i) + 0.5) / float(NUM_STEPS)
		var pos_xz := R5_STAIR_A.lerp(R5_STAIR_B, t)
		var sy := _sample_ground_y(pos_xz.x, pos_xz.y)
		var step_mi := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(total_len / float(NUM_STEPS) + 0.22, 0.24, 3.35)
		step_mi.mesh = sm; step_mi.material_override = step_mat
		step_mi.position = Vector3(pos_xz.x, sy - 0.04, pos_xz.y)
		step_mi.rotation.y = yaw
		step_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		stairs_root.add_child(step_mi)

		# Weathered terracotta stone side curb posts every 3rd step
		if i % 3 == 0:
			var nrm := Vector2(-dir.y, dir.x)
			for side_s: float in [-1.0, 1.0]:
				var cp := pos_xz + nrm * (side_s * 1.82)
				var post := MeshInstance3D.new()
				var pm := BoxMesh.new(); pm.size = Vector3(0.45, 0.62, 0.42)
				post.mesh = pm; post.material_override = curb_mat
				post.position = Vector3(cp.x, sy + 0.14, cp.y)
				post.rotation.y = yaw
				post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				stairs_root.add_child(post)

func _is_pos_unsafe_cliff(pos: Vector3) -> bool:
	# Prevents walking or slipping off the steep canyon gorge rim into the river below!
	if _is_point_in_r5_bridge_deck(pos.x, pos.z, 1.25, 0.55):
		return false
	if _r5_seg_dist(Vector2(pos.x, pos.z), R5_STAIR_A, R5_STAIR_B) < 2.35:
		return false
	var rdist := _r5_stream_dist_at(pos.x, pos.z)
	if rdist < 6.55:
		return true
	var gy := _sample_ground_y(pos.x, pos.z)
	if gy < 0.35:
		return true
	if _r5_slope_at(pos.x, pos.z) > 0.68 and rdist < 9.5:
		return true
	return false

func _rescue_player_from_cliff_if_needed() -> void:
	if player == null or not is_instance_valid(player):
		return
	if not _is_pos_unsafe_cliff(player.global_position):
		return
	# Rescue player cleanly onto the nearest flat dry grassy rim spot!
	var p0 := Vector2(player.global_position.x, player.global_position.z)
	var best_p := Vector2(-10.5, 22.0)
	var best_d := 99999.0
	for r_step in [1.5, 2.5, 3.8, 5.2, 7.0, 9.5]:
		for ai in range(16):
			var ang := float(ai) * (TAU / 16.0)
			var cand := p0 + Vector2(cos(ang) * r_step, sin(ang) * r_step)
			if cand.x < -39.0 or cand.x > 39.0 or cand.y < -37.0 or cand.y > 39.0:
				continue
			var cy := _sample_ground_y(cand.x, cand.y)
			if cy >= 0.45 and _r5_stream_dist_at(cand.x, cand.y) >= 7.2 and _r5_slope_at(cand.x, cand.y) <= 0.40:
				var d := p0.distance_to(cand)
				if d < best_d:
					best_d = d
					best_p = cand
		if best_d < 9000.0:
			break
	var safe_y := _sample_walkable_y(best_p.x, best_p.y)
	player.global_position = Vector3(best_p.x, safe_y + 0.08, best_p.y)
	player.reset_navigation()

func _build_r5_canyon_rim_safety_colliders() -> void:
	# Tight Top-of-Rim Gorge-Edge Safety Barriers so WASD or click-walk can NEVER slip down the terracotta cliff wall!
	var rim_sb := StaticBody3D.new()
	rim_sb.name = "CanyonRimWall"
	rim_sb.collision_layer = 2 # Obstacle layer ONLY — never hijack Layer-1 mouse ground raycasts!
	rim_sb.collision_mask = 0
	add_child(rim_sb)
	const STEP := 1.15
	var x := -42.0
	while x <= 42.0:
		var z := -42.0
		while z <= 42.0:
			if not _is_point_in_r5_bridge_deck(x, z, 1.15, 0.48) and _r5_seg_dist(Vector2(x, z), R5_STAIR_A, R5_STAIR_B) >= 2.2:
				var rdist := _r5_stream_dist_at(x, z)
				var gy := _sample_ground_y(x, z)
				var is_drop := (rdist < 6.45) or (gy < 0.30) or (rdist < 8.4 and _r5_slope_at(x, z) > 0.56)
				if is_drop:
					# Place tall invisible guard posts right along the dry-rim drop border!
					var near_dry := false
					for off in [Vector2(STEP, 0), Vector2(-STEP, 0), Vector2(0, STEP), Vector2(0, -STEP)]:
						var nx: float = x + off.x
						var nz: float = z + off.y
						if _r5_stream_dist_at(nx, nz) >= 6.45 and _sample_ground_y(nx, nz) >= 0.40 and _r5_slope_at(nx, nz) <= 0.56:
							near_dry = true
							break
					if near_dry:
						var cs := CollisionShape3D.new()
						var bx := BoxShape3D.new()
						bx.size = Vector3(STEP + 0.30, 10.0, STEP + 0.30)
						cs.shape = bx
						cs.position = Vector3(x, gy + 4.5, z)
						rim_sb.add_child(cs)
			z += STEP
		x += STEP

# ==============================================================================
# 2. SLOPE-AWARE CANYON PATHFINDER & WORLD BOUNDS
# ==============================================================================
func _build_zone_pathfinder() -> void:
	_ensure_r5_bridge_defs()
	_tighten_all_building_colliders()
	_tighten_all_large_prop_colliders()
	if player != null:
		player.world_bounds_min = Vector2(-42.5, -40.5)
		player.world_bounds_max = Vector2(42.5, 42.5)
	var bspecs: Array = []
	for b in _r5_bridges:
		bspecs.append({
			"c": b["c"],
			"a": float(b["rot_rad"]),
			"span": float(b["span"]) + 1.2,
			"half_w": float(b["half_w"]) + 0.35,
		})
	# Also ensure the entire carved cliffside stairway corridor is guaranteed smoothly walkable!
	var stair_clear: Array = [
		{"pos": Vector2(-40.5, 12.5), "r": 2.8},
		{"pos": R5_CAMP_CENTER,       "r": 2.6},
		{"pos": R5_MINE_DOOR_XZ + Vector2(0.0, 2.5), "r": 2.4},
		{"pos": R5_WATCHPOST_CENTER,  "r": 2.6},
		{"pos": R5_CAIRN_PED_XZ,      "r": 2.6},
	]
	for si in range(9):
		var st_t := float(si) / 8.0
		stair_clear.append({"pos": R5_STAIR_A.lerp(R5_STAIR_B, st_t), "r": 1.85})
	# Keep bridge landings open in A*
	for b in _r5_bridges:
		stair_clear.append({"pos": b["a"], "r": 1.9})
		stair_clear.append({"pos": b["b"], "r": 1.9})

	pathfinder.build_from_route_config(self, {
		"world_min": R5_WORLD_MIN,
		"world_size": R5_WORLD_SIZE,
		"walk_min": Vector2(-42.5, -40.5),
		"walk_max": Vector2(42.5, 42.5),
		"splat_path": R5_SPLAT_PATH,
		"water_kind": "river",
		"river_points": R5_STREAM_POINTS,
		"river_bank_min_dist": 5.8,
		"cliff_slope_check": true,
		"min_walk_y": -0.25,
		"max_walk_slope": 0.78,
		"bridge_specs": bspecs,
		"obstacle_groups": ["VillageProps", "WatchpostPalisade3D", "CanyonFences3D"],
		"clear_circles": stair_clear,
	})
	if pathfinder != null and pathfinder.has_method("mark_dynamic_circle"):
		for cf in _campfires.values():
			pathfinder.mark_dynamic_circle(cf.get("pos_xz", Vector2.ZERO), 0.92)

# ==============================================================================
# 3. 3D ARCHITECTURAL HELPERS (PALISADES, SPLIT-RAIL FENCES, RAILS, BARRICADES)
# ==============================================================================
func _build_r5_palisade_chain(parent: Node3D, pts: Array, log_h: float = 2.45) -> void:
	var timber_mat := StandardMaterial3D.new()
	timber_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	timber_mat.albedo_color = Color(0.62, 0.44, 0.28)
	timber_mat.roughness = 0.90
	timber_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var tip_mat := StandardMaterial3D.new()
	tip_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	tip_mat.albedo_color = Color(0.84, 0.68, 0.48)
	tip_mat.roughness = 0.88

	var col_sb := StaticBody3D.new()
	col_sb.collision_layer = 2
	col_sb.collision_mask = 0
	parent.add_child(col_sb)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(pts[0].x * 131.0 + pts[0].y * 73.0)
	for si in range(pts.size() - 1):
		var a: Vector2 = pts[si]
		var b: Vector2 = pts[si + 1]
		var seg := b - a
		var slen := seg.length()
		if slen < 0.2:
			continue
		var dir := seg / slen
		var yaw := atan2(-dir.y, dir.x)

		# Individual sharpened vertical log stakes spaced every 0.34m -> continuous, gapless 3D palisade!
		var n_logs := maxi(2, int(round(slen / 0.34)))
		for li in range(n_logs + 1):
			var t := float(li) / float(n_logs)
			var lp := a.lerp(b, t)
			var gy := _sample_ground_y(lp.x, lp.y)
			var lh := log_h + rng.randf_range(-0.14, 0.18)
			var body := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.155; cm.bottom_radius = 0.175; cm.height = lh; cm.radial_segments = 7
			body.mesh = cm; body.material_override = timber_mat
			body.position = Vector3(lp.x, gy + lh * 0.5 - 0.18, lp.y)
			body.rotation.z = rng.randf_range(-0.025, 0.025)
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(body)

			var tip := MeshInstance3D.new()
			var tm := CylinderMesh.new()
			tm.top_radius = 0.015; tm.bottom_radius = 0.155; tm.height = 0.36; tm.radial_segments = 7
			tip.mesh = tm; tip.material_override = tip_mat
			tip.position = Vector3(lp.x, gy + lh - 0.02, lp.y)
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(tip)

		# Two horizontal timber cross-beams lashing the palisade together
		var mid := (a + b) * 0.5
		var my := (_sample_ground_y(a.x, a.y) + _sample_ground_y(b.x, b.y)) * 0.5
		for bh: float in [0.68, 1.55]:
			var beam := MeshInstance3D.new()
			var bm := BoxMesh.new(); bm.size = Vector3(slen + 0.15, 0.18, 0.28)
			beam.mesh = bm; beam.material_override = timber_mat
			beam.position = Vector3(mid.x, my + bh, mid.y)
			beam.rotation.y = yaw
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(beam)

		# Solid wall collider matching this exact palisade segment
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new(); bx.size = Vector3(slen + 0.20, 2.8, 0.48)
		cs.shape = bx
		cs.position = Vector3(mid.x, my + 1.2, mid.y)
		cs.rotation.y = yaw
		col_sb.add_child(cs)

func _build_r5_split_rail_fence(parent: Node3D, pts: Array) -> void:
	# Cozy concept-art wooden split-rail fence hugging the Mining Camp cliff edge & cabins!
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	wood_mat.albedo_color = Color(0.72, 0.54, 0.36)
	wood_mat.roughness = 0.88

	var col_sb := StaticBody3D.new()
	col_sb.collision_layer = 2
	col_sb.collision_mask = 0
	parent.add_child(col_sb)

	for si in range(pts.size() - 1):
		var a: Vector2 = pts[si]
		var b: Vector2 = pts[si + 1]
		var seg := b - a
		var slen := seg.length()
		if slen < 0.2:
			continue
		var dir := seg / slen
		var yaw := atan2(-dir.y, dir.x)
		var n_posts := maxi(1, int(round(slen / 1.85)))
		for pi in range(n_posts + 1):
			var pp := a.lerp(b, float(pi) / float(n_posts))
			var gy := _sample_ground_y(pp.x, pp.y)
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new(); pm.size = Vector3(0.16, 1.05, 0.16)
			post.mesh = pm; post.material_override = wood_mat
			post.position = Vector3(pp.x, gy + 0.42, pp.y)
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(post)
		var mid := (a + b) * 0.5
		var ya := _sample_ground_y(a.x, a.y)
		var yb := _sample_ground_y(b.x, b.y)
		var pitch := atan2(yb - ya, slen)
		for rh: float in [0.36, 0.72]:
			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new(); rm.size = Vector3(slen + 0.08, 0.10, 0.09)
			rail.mesh = rm; rail.material_override = wood_mat
			rail.position = Vector3(mid.x, (ya + yb) * 0.5 + rh, mid.y)
			rail.rotation.y = yaw
			rail.rotation.z = pitch
			rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			parent.add_child(rail)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new(); bx.size = Vector3(slen, 1.4, 0.34)
		cs.shape = bx
		cs.position = Vector3(mid.x, (ya + yb) * 0.5 + 0.5, mid.y)
		cs.rotation.y = yaw
		col_sb.add_child(cs)

func _build_r5_minecart_tracks(parent: Node3D, start_xz: Vector2, end_xz: Vector2) -> void:
	# Authentic 3D wooden ties + twin iron minecart rails rolling straight out of the Sunstone Mine Tunnel!
	var tie_mat := StandardMaterial3D.new()
	tie_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	tie_mat.albedo_color = Color(0.56, 0.40, 0.26)
	tie_mat.roughness = 0.90

	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color(0.46, 0.48, 0.52)
	steel_mat.metallic = 0.55; steel_mat.roughness = 0.42

	var seg := end_xz - start_xz
	var slen := seg.length()
	var dir := seg / maxf(0.01, slen)
	var nrm := Vector2(-dir.y, dir.x)
	var yaw := atan2(-dir.y, dir.x)
	var n_ties := maxi(4, int(round(slen / 0.58)))
	for i in range(n_ties + 1):
		var tp := start_xz.lerp(end_xz, float(i) / float(n_ties))
		var gy := _sample_ground_y(tp.x, tp.y)
		var tie := MeshInstance3D.new()
		var tm := BoxMesh.new(); tm.size = Vector3(0.22, 0.08, 1.18)
		tie.mesh = tm; tie.material_override = tie_mat
		tie.position = Vector3(tp.x, gy + 0.03, tp.y)
		tie.rotation.y = yaw
		parent.add_child(tie)

	var mid := (start_xz + end_xz) * 0.5
	var ya := _sample_ground_y(start_xz.x, start_xz.y)
	var yb := _sample_ground_y(end_xz.x, end_xz.y)
	for side_s: float in [-0.38, 0.38]:
		var rp := mid + nrm * side_s
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new(); rm.size = Vector3(slen + 0.15, 0.09, 0.08)
		rail.mesh = rm; rail.material_override = steel_mat
		rail.position = Vector3(rp.x, (ya + yb) * 0.5 + 0.08, rp.y)
		rail.rotation.y = yaw
		rail.rotation.z = atan2(yb - ya, slen)
		parent.add_child(rail)

func _build_r5_picnic_table(parent: Node3D, pos_xz: Vector2, rot_deg: float) -> void:
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-bridge-planks.jpg")
	wood_mat.albedo_color = Color(0.82, 0.64, 0.44)
	wood_mat.roughness = 0.86

	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	holder.rotation_degrees = Vector3(0.0, rot_deg, 0.0)
	parent.add_child(holder)

	var top := MeshInstance3D.new()
	var tm := BoxMesh.new(); tm.size = Vector3(1.85, 0.12, 0.86)
	top.mesh = tm; top.material_override = wood_mat
	top.position = Vector3(0.0, 0.72, 0.0)
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(top)
	for bz: float in [-0.66, 0.66]:
		var bench := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(1.80, 0.10, 0.28)
		bench.mesh = bm; bench.material_override = wood_mat
		bench.position = Vector3(0.0, 0.42, bz)
		bench.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(bench)
	for lx: float in [-0.65, 0.65]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new(); lm.size = Vector3(0.14, 0.72, 1.35)
		leg.mesh = lm; leg.material_override = wood_mat
		leg.position = Vector3(lx, 0.36, 0.0)
		holder.add_child(leg)
	var sb := StaticBody3D.new(); sb.collision_layer = 2; sb.collision_mask = 0
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(1.85, 1.0, 1.55)
	cs.shape = bx; cs.position = Vector3(0.0, 0.5, 0.0); sb.add_child(cs); holder.add_child(sb)

func _build_r5_spike_barricade(parent: Node3D, pos_xz: Vector2, rot_deg: float) -> void:
	# Authentic concept-art wooden cheval-de-frise spike barricade at the Hijacked Watchpost!
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_texture = GameState.load_crisp_tex("res://assets/textures/tex-wood-timber.jpg")
	wood_mat.albedo_color = Color(0.60, 0.42, 0.26)
	wood_mat.roughness = 0.90

	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	holder.rotation_degrees = Vector3(0.0, rot_deg, 0.0)
	parent.add_child(holder)

	var spine := MeshInstance3D.new()
	var sm := CylinderMesh.new(); sm.top_radius = 0.10; sm.bottom_radius = 0.11; sm.height = 2.2
	spine.mesh = sm; spine.material_override = wood_mat
	spine.position = Vector3(0.0, 0.58, 0.0); spine.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	spine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(spine)

	for sx: float in [-0.72, -0.24, 0.24, 0.72]:
		for ang: float in [-38.0, 38.0]:
			var spk := MeshInstance3D.new()
			var km := CylinderMesh.new(); km.top_radius = 0.015; km.bottom_radius = 0.075; km.height = 1.48; km.radial_segments = 6
			spk.mesh = km; spk.material_override = wood_mat
			spk.position = Vector3(sx, 0.58, 0.0)
			spk.rotation_degrees = Vector3(ang, 0.0, 0.0)
			spk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			holder.add_child(spk)
	var sb := StaticBody3D.new(); sb.collision_layer = 2; sb.collision_mask = 0
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(2.2, 1.3, 0.95)
	cs.shape = bx; cs.position = Vector3(0.0, 0.65, 0.0); sb.add_child(cs); holder.add_child(sb)

# ==============================================================================
# 4. POPULATE SUNSTONE RIDGE LANDMARKS, MINING CAMP, WATCHPOST & CAIRN
# ==============================================================================
func _populate_zone_content() -> void:
	_spawn_r5_west_gate_and_trails()
	_spawn_r5_prospectors_mining_camp()
	_spawn_r5_hijacked_watchpost()
	_spawn_r5_ancient_sunstone_cairn()
	_spawn_r5_autumn_groves_and_rocks()
	_spawn_r5_mining_clusters()
	_spawn_r5_harvest_and_fishing()
	_upgrade_world_prop_grounding_and_cleanup()
	_cache_occluders_and_lamps()
	_build_zone_pathfinder()
	_spawn_r5_tall_grass_and_wildlife()
	call_deferred("_rescue_player_from_cliff_if_needed")

func _spawn_r5_prop(parent: Node3D, node_name: String, tex_path: String, pos_xz: Vector2, world_h: float, flip_h: bool = false, add_col_r: float = 0.0, y_sink: float = -0.05, tint: Color = Color(1.0, 0.96, 0.88, 1.0)) -> Node3D:
	var tex := GameState.load_crisp_tex(tex_path)
	if tex == null:
		return null
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.set_meta("prop_tex_path", tex_path)
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)

	var sp := Sprite3D.new()
	sp.name = "Sprite"
	sp.texture = tex
	sp.centered = false
	sp.pixel_size = world_h / maxf(1.0, float(tex.get_height()))
	sp.offset = Vector2(-float(tex.get_width()) * 0.5, 0.0)
	sp.flip_h = flip_h
	sp.position = Vector3(0.0, y_sink, 0.0)
	sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.alpha_scissor_threshold = 0.36
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sp.modulate = tint
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(sp)

	var ao_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	if ao_tex != null:
		var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
		var ww := world_h * aspect
		var ao := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(clampf(ww * 0.88, 0.95, 6.2), clampf(ww * 0.44, 0.55, 3.4))
		ao.mesh = pm
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = ao_tex
		smat.albedo_color = Color(0.14, 0.09, 0.05, 0.70)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ao.material_override = smat
		ao.position = Vector3(0.0, 0.03, 0.04)
		ao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ao)

	if add_col_r > 0.05:
		var sb := StaticBody3D.new()
		sb.collision_layer = 2
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = add_col_r
		cyl.height = 2.6
		cs.shape = cyl
		cs.position = Vector3(0.0, 1.3, 0.0)
		sb.add_child(cs)
		holder.add_child(sb)
	return holder

func _spawn_r5_wind_banner(parent: Node3D, node_name: String, pos_xz: Vector2, world_h: float, flip_h: bool, phase_off: float) -> void:
	var tex := GameState.load_crisp_tex("res://assets/sprites/prop-syndicate-banner.png")
	if tex == null:
		return
	var gy := _sample_ground_y(pos_xz.x, pos_xz.y)
	var holder := Node3D.new()
	holder.name = node_name
	holder.position = Vector3(pos_xz.x, gy, pos_xz.y)
	parent.add_child(holder)
	var aspect := float(tex.get_width()) / maxf(1.0, float(tex.get_height()))
	var qm := QuadMesh.new()
	qm.size = Vector2(world_h * aspect, world_h)
	qm.subdivide_width = 16
	qm.subdivide_depth = 20
	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/banner_wind.gdshader") as Shader
	smat.set_shader_parameter("banner_tex", tex)
	smat.set_shader_parameter("tint_color", Color(1.0, 0.96, 0.88, 1.0))
	smat.set_shader_parameter("wind_speed", 3.3)
	smat.set_shader_parameter("wind_strength", 0.17)
	smat.set_shader_parameter("phase_offset", phase_off)
	smat.set_shader_parameter("flip_x", 1.0 if flip_h else 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = qm; mi.material_override = smat
	mi.position = Vector3(0.0, world_h * 0.5 - 0.06, 0.0)
	mi.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	holder.add_child(mi)

func _spawn_r5_west_gate_and_trails() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var west_sign_xz := Vector2(-38.6, 8.8)
	var west_lamp_xz := Vector2(-38.6, 16.0)
	_spawn_r5_prop(props_root, "R5WestSignpost", "res://assets/sprites/prop-signpost.png", west_sign_xz, 2.05, true, 0.35)
	_spawn_hd_trail_lantern(props_root, "R5TrailLamp_West", west_lamp_xz, false)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "r5_west_gate_sign",
		"label": "Travel West -> Verdant Highlands",
		"pos_xz": west_sign_xz,
		"walk_xz": Vector2(-37.8, 12.2),
		"ring_xz": west_sign_xz,
		"click_radius": 2.4,
		"target_zone": "route4_verdant_highlands",
		"spawn_pos": Vector3(38.0, 0.0, 12.5),
		"facing": "west",
	})
	# Fork signpost & warm trail lanterns tucked neatly off-road!
	_spawn_r5_prop(props_root, "R5ForkSignpost", "res://assets/sprites/prop-signpost.png", Vector2(-26.4, 9.8), 1.95, false, 0.32)
	_spawn_hd_trail_lantern(props_root, "R5Lamp_CampW", Vector2(-17.8, 25.8), false)
	_spawn_hd_trail_lantern(props_root, "R5Lamp_CampE", Vector2(  0.6, 18.2), true)
	_spawn_hd_trail_lantern(props_root, "R5Lamp_Stair", Vector2(  5.2, -10.8), false)
	_spawn_hd_trail_lantern(props_root, "R5Lamp_Cairn", Vector2( 15.8, -20.5), false)

func _spawn_r5_prospectors_mining_camp() -> void:
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if npc_root == null:
		npc_root = Node3D.new(); npc_root.name = "VillageNPCs"; add_child(npc_root)
	if props_root == null:
		return

	var fences_root := Node3D.new()
	fences_root.name = "CanyonFences3D"
	add_child(fences_root)

	# 1. ENTERABLE SUNSTONE MINE TUNNEL — Embedded DIRECTLY flush into the 4.1m sculpted terracotta cliff wall!
	var mine_holder := _spawn_r5_prop(props_root, "SunstoneMineTunnel", "res://assets/sprites/prop-mine-tunnel.png", R5_MINE_DOOR_XZ, 5.20, false, 1.85, -0.14)
	if mine_holder != null:
		var ml := OmniLight3D.new()
		ml.light_color = Color(1.0, 0.78, 0.38)
		ml.light_energy = 1.75
		ml.omni_range = 9.0
		ml.position = Vector3(1.0, 2.2, 1.4)
		mine_holder.add_child(ml)
	player.interactables.append({
		"kind": "zone_gate",
		"id": "sunstone_mine_cave_entrance",
		"label": "Enter Sunstone Mine Cave (Copper, Tin, Iron, Silver & Gold Veins)",
		"pos_xz": R5_MINE_DOOR_XZ + Vector2(0.0, 1.8),
		"walk_xz": R5_MINE_DOOR_XZ + Vector2(0.0, 2.9),
		"ring_xz": R5_MINE_DOOR_XZ + Vector2(0.0, 1.8),
		"glint_pos": Vector3(R5_MINE_DOOR_XZ.x, _sample_ground_y(R5_MINE_DOOR_XZ.x, R5_MINE_DOOR_XZ.y) + 2.45, R5_MINE_DOOR_XZ.y + 1.1),
		"click_radius": 2.95,
		"target_zone": "sunstone_mine_cave",
		"spawn_pos": Vector3(0.0, 0.0, 22.5),
		"facing": "north",
	})

	# 2. 3D Steel & Timber Minecart Rail Tracks extending cleanly from the tunnel mouth + 2 ore carts seated squarely ON rails!
	_build_r5_minecart_tracks(props_root, Vector2(-14.1, 15.3), Vector2(-7.8, 19.3))
	_spawn_r5_prop(props_root, "SunstoneMinecart_A", "res://assets/sprites/prop-minecart-ore.png", Vector2(-11.8, 16.8), 1.72, false, 0.72, -0.02)
	_spawn_r5_prop(props_root, "SunstoneMinecart_B", "res://assets/sprites/prop-minecart-ore.png", Vector2( -9.3, 18.4), 1.66, false, 0.70, -0.02)

	# 3. Stone Smelting Furnace with warm firelight & chimney smoke on its cobble pad!
	var furn := _spawn_r5_prop(props_root, "SunstoneSmelterFurnace", "res://assets/sprites/prop-smelter-furnace.png", Vector2(-2.0, 16.6), 3.45, false, 1.35, -0.08)
	if furn != null:
		_r5_furnace_light = OmniLight3D.new()
		_r5_furnace_light.light_color = Color(1.0, 0.56, 0.18)
		_r5_furnace_light.light_energy = 2.2
		_r5_furnace_light.omni_range = 9.5
		_r5_furnace_light.position = Vector3(-0.3, 1.3, 1.3)
		furn.add_child(_r5_furnace_light)

	# 4. Rustic Prospectors' Cabins (Green-roof cabin flipped so its front door faces SE onto its worn camp walkway!) + Cream-Canvas Pavilion Tent + Single Grassy Picnic Bench!
	_spawn_r5_prop(props_root, "ProspectorCabin_West",  "res://assets/sprites/prop-house-shingle-right.png",  Vector2(-21.8, 24.4), 5.5, false, 2.30, -0.10, Color(1.0, 0.92, 0.80, 1.0))
	_spawn_r5_prop(props_root, "ProspectorCabin_South", "res://assets/sprites/prop-house-mossstone-left.png", Vector2(-14.6, 29.0), 5.3, true,  2.20, -0.10, Color(1.0, 0.92, 0.80, 1.0))
	_spawn_r5_prop(props_root, "ProspectorPavilion",    "res://assets/sprites/prop-prospector-tent.png",      Vector2(  1.6, 25.0), 4.6, false, 2.00, -0.10)
	_spawn_r5_prop(props_root, "ProspectorWoodpile",    "res://assets/sprites/prop-woodpile.png",             Vector2(-10.0, 27.2), 1.45, false, 0.65, -0.05)
	_build_r5_picnic_table(fences_root, Vector2(-5.2, 30.8), 10.0)

	# 5. Concept-Art Wooden Split-Rail Fences along the Mining Camp canyon rim & cabin yard!
	_build_r5_split_rail_fence(fences_root, [Vector2(-1.2, 30.8), Vector2(3.4, 29.4), Vector2(5.6, 25.8), Vector2(5.4, 22.8)])
	_build_r5_split_rail_fence(fences_root, [Vector2(-23.5, 28.4), Vector2(-19.5, 30.2)])

	# 7. Foreman Brann (Friendly Head Prospector NPC!)
	var brann_xz := Vector2(-8.2, 23.0)
	var btex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png")
	var bwalk := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-carpenter-rowan.png")
	var bh := Node3D.new()
	bh.name = "prospector_foreman_brann"
	bh.position = Vector3(brann_xz.x, _sample_ground_y(brann_xz.x, brann_xz.y), brann_xz.y)
	npc_root.add_child(bh)
	var bsp := Sprite3D.new()
	if btex != null:
		bsp.texture = btex
		bsp.pixel_size = 2.18 / maxf(1.0, float(btex.get_height()))
		bsp.centered = false
		bsp.offset = Vector2(-float(btex.get_width()) * 0.5, 0.0)
	bsp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	bsp.position = Vector3(0.0, -0.04, 0.0)
	bsp.shaded = true; bsp.double_sided = true
	bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; bsp.alpha_scissor_threshold = 0.45
	bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	bsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var bcmat := ShaderMaterial.new()
	bcmat.shader = CrispCharShader
	bcmat.set_shader_parameter("sprite_tex", btex)
	bcmat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.88))
	bsp.material_override = bcmat
	bh.add_child(bsp)

	var brann_inter := {
		"kind": "npc",
		"id": "prospector_foreman_brann",
		"label": "Talk to Foreman Brann",
		"pos_xz": brann_xz,
		"pos_y": bh.position.y,
		"walk_xz": brann_xz + Vector2(0.0, 1.55),
		"ring_xz": brann_xz,
		"click_radius": 1.85,
		"has_4dir": true,
		"is_npc": true,
		"npc_data": {
			"id": "prospector_foreman_brann",
			"name": "Foreman Brann (Sunstone Prospectors)",
			"portrait": "res://assets/sprites/npc_hd2d/npc-carpenter-rowan.png",
			"lines": [
				"Welcome to Sunstone Ridge, Warden! All the rich ore seams lie straight inside that timbered tunnel mouth carved into the terracotta cliff behind our minecarts.",
				"Inside Sunstone Mine Cave you'll find clustered Copper, Tin, Iron, Silver, and Gold veins — Old Torrik's down in the east workings chipping away right now.",
				"Fair warning though: those crimson-cloaked Syndicate thugs hijacked the old Frontier Caravan Watchpost across the lower rope bridge! That palisade was built decades ago to keep mountain boars off our ore wagons — now Commander Vex's scouts locked it down to stop anyone climbing the cliff stairs to the Ancient Sunstone Cairn!"
			],
		},
	}
	player.interactables.append(brann_inter)
	_npc_agents.append({
		"id": "prospector_foreman_brann", "node": bh, "sprite": bsp, "mat": bcmat,
		"home": brann_xz, "height": 2.18, "base_height": 2.18, "base_tint": Color(1.0, 0.96, 0.88, 1.0),
		"stationary": true, "routine": "", "waypoints": [], "wp_idx": 0, "wait_timer": 0.0, "move_speed": 2.0,
		"has_4dir": true, "walk_tex": bwalk, "walk_diag_tex": _load_npc_diag_walk_tex("res://assets/sprites/npc_hd2d/walk-carpenter-rowan.png"),
		"idle_tex": btex, "interactable": brann_inter, "state": "idle", "timer": 0.0, "target": brann_xz,
		"walk_phase": 0.0, "dir4": "down", "dir8": "down", "phase": 0.4, "highlight_timer": 0.0,
	})

func _spawn_r5_hijacked_watchpost() -> void:
	var props_root := get_node_or_null("VillageProps")
	var npc_root := get_node_or_null("VillageNPCs")
	if props_root == null or npc_root == null:
		return

	var pal_root := Node3D.new()
	pal_root.name = "WatchpostPalisade3D"
	add_child(pal_root)

	# Continuous, Gapless 3D Sharpened-Log Palisade Walls wrapping the Watchpost cliff rim!
	# Leaves clean wide gateways ONLY at:
	#  - Lower Bridge SW Rim landing (15.2, 12.6)
	#  - Upper Bridge NW Rim landing (17.4, 4.8)
	#  - South Watchtower Gatehouse (25.5, 19.4) — fused tightly at x=23.4 and x=27.6 with ZERO gap!
	_build_r5_palisade_chain(pal_root, [Vector2(16.8, 15.6), Vector2(18.6, 18.8), Vector2(23.4, 19.4)], 2.45) # SW corner -> Gatehouse West jamb
	_build_r5_palisade_chain(pal_root, [Vector2(27.6, 19.4), Vector2(33.2, 18.6), Vector2(34.4, 12.2), Vector2(33.6, 5.8)], 2.50) # Gatehouse East jamb -> East rim
	_build_r5_palisade_chain(pal_root, [Vector2(33.6, 5.8), Vector2(26.5, 4.4), Vector2(21.2, 4.6)], 2.45) # North rim -> East of Upper Bridge

	# Hand-Painted Watchtower Gatehouse aligned DEAD-CENTER over the South Caravan Road at (25.5, 19.6)!
	_spawn_r5_prop(props_root, "WatchpostGatehouse", "res://assets/sprites/prop-watchtower-gate.png", Vector2(25.5, 19.4), 5.9, false, 1.35, -0.10)

	# 3D Cheval-de-Frise Wooden Spike Barricades inside & flanking the Watchpost (exact concept art detail!)
	_build_r5_spike_barricade(pal_root, Vector2(21.4, 15.2),  24.0)
	_build_r5_spike_barricade(pal_root, Vector2(29.8, 15.4), -18.0)
	_build_r5_spike_barricade(pal_root, Vector2(29.5, 22.8),  32.0)

	# Charcoal Syndicate Tents & Wind-Animated Crimson Banners inside the hijacked Watchpost!
	_spawn_r5_prop(props_root, "WatchpostTent_E",  "res://assets/sprites/prop-syndicate-tent.png", Vector2(31.2, 11.4), 3.45, false, 1.45, -0.10)
	_spawn_r5_prop(props_root, "WatchpostTent_NE", "res://assets/sprites/prop-syndicate-tent.png", Vector2(29.6,  7.2), 3.40, true,  1.45, -0.10)
	_spawn_r5_prop(props_root, "WatchpostTent_N",  "res://assets/sprites/prop-syndicate-tent.png", Vector2(24.0,  6.8), 3.35, false, 1.45, -0.10)
	_spawn_r5_wind_banner(props_root, "WatchpostBanner_SW", Vector2(18.2, 16.5), 3.25, false, 0.3)
	_spawn_r5_wind_banner(props_root, "WatchpostBanner_NW", Vector2(18.6,  8.6), 3.25, true,  2.4)
	_spawn_r5_wind_banner(props_root, "WatchpostBanner_SE", Vector2(31.0, 17.6), 3.15, false, 4.1)

	# Syndicate Sergeant Korr & Scout Vel (living breathing/wind-cloak idle shader + 6f back-sprint retreat!)
	_r5_scouts.clear()
	var scout_tex := GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/npc-syndicate-scout.png")
	var scout_idle_sh := load("res://shaders/scout_idle_wind.gdshader") as Shader
	if scout_tex != null:
		var s_aspect := float(scout_tex.get_width()) / maxf(1.0, float(scout_tex.get_height()))
		var s_h := 1.90
		for sc in [
			{"id": "syndicate_sgt_korr", "name": "Syndicate Sergeant Korr", "xz": R5_SCOUT_A_XZ, "flip": false, "phase": 0.0},
			{"id": "syndicate_scout_vel", "name": "Syndicate Scout Vel",    "xz": R5_SCOUT_B_XZ, "flip": true,  "phase": 2.1},
		]:
			var sxz: Vector2 = sc["xz"]
			var sh := Node3D.new()
			sh.name = str(sc["id"])
			sh.position = Vector3(sxz.x, _sample_ground_y(sxz.x, sxz.y), sxz.y)
			npc_root.add_child(sh)

			var idle_qm := QuadMesh.new()
			idle_qm.size = Vector2(s_h * s_aspect, s_h)
			idle_qm.subdivide_width = 16; idle_qm.subdivide_depth = 20
			var idle_mat := ShaderMaterial.new()
			idle_mat.shader = scout_idle_sh
			idle_mat.set_shader_parameter("sprite_tex", scout_tex)
			idle_mat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.88))
			idle_mat.set_shader_parameter("phase_offset", float(sc["phase"]))
			idle_mat.set_shader_parameter("flip_x", 1.0 if bool(sc["flip"]) else 0.0)
			var idle_mi := MeshInstance3D.new()
			idle_mi.mesh = idle_qm; idle_mi.material_override = idle_mat
			idle_mi.position = Vector3(0.0, s_h * 0.5 - 0.04, 0.0)
			idle_mi.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			idle_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			sh.add_child(idle_mi)

			var ssp := Sprite3D.new()
			ssp.texture = scout_tex
			ssp.pixel_size = s_h / maxf(1.0, float(scout_tex.get_height()))
			ssp.centered = false
			ssp.offset = Vector2(-float(scout_tex.get_width()) * 0.5, 0.0)
			ssp.flip_h = bool(sc["flip"])
			ssp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			ssp.position = Vector3(0.0, -0.04, 0.0)
			ssp.shaded = true; ssp.double_sided = true
			ssp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; ssp.alpha_scissor_threshold = 0.52
			ssp.visible = false
			sh.add_child(ssp)

			var sinter := {
				"kind": "npc", "id": str(sc["id"]), "label": "Confront %s" % str(sc["name"]),
				"pos_xz": sxz, "pos_y": sh.position.y, "walk_xz": sxz + Vector2(0.0, 2.2),
				"ring_xz": sxz, "click_radius": 1.9, "has_4dir": false, "is_npc": true,
				"npc_data": {"id": str(sc["id"]), "name": str(sc["name"]), "portrait": "res://assets/sprites/npc_hd2d/npc-syndicate-scout.png", "lines": ["Halt! This watchpost belongs to the Ember Syndicate now!"]},
			}
			_r5_scouts.append({
				"id": str(sc["id"]), "node": sh, "idle_mesh": idle_mi, "sprite": ssp,
				"xz": sxz, "inter": sinter,
				"walk_up_6f": GameState.load_crisp_tex("res://assets/sprites/npc_hd2d/walk-syndicate-scout-up-6f.png"),
				"retreat_path": [], "retreat_wp": 0, "retreat_phase": 0.0, "retreat_done": false,
			})
	_sync_r5_story_state()

func _spawn_r5_ancient_sunstone_cairn() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return
	var ch := _spawn_r5_prop(props_root, "AncientSunstoneCairn", "res://assets/sprites/prop-sunstone-cairn.png", R5_CAIRN_CENTER, 7.6, false, 2.55, -0.14, Color(1.0, 0.98, 0.90, 1.0))
	if ch != null:
		_r5_cairn_light = OmniLight3D.new()
		_r5_cairn_light.light_color = Color(1.0, 0.80, 0.28)
		_r5_cairn_light.light_energy = 2.6
		_r5_cairn_light.omni_range = 14.0
		_r5_cairn_light.position = Vector3(0.0, 3.4, 1.2)
		ch.add_child(_r5_cairn_light)

		# Ethereal Painterly Golden Sunbeam Rays shining softly down from the NE sky onto the Sunstone Cairn (ZERO hard cap edges!)
		var beam_tex := GameState.load_tex("res://assets/textures/contact_ao_soft.png")
		for r_i in range(2):
			var ray := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(7.5 + float(r_i) * 2.2, 16.5)
			ray.mesh = qm
			var bmat := StandardMaterial3D.new()
			if beam_tex != null:
				bmat.albedo_texture = beam_tex
			bmat.albedo_color = Color(1.0, 0.90, 0.56, 0.14 if r_i == 0 else 0.09)
			bmat.emission_enabled = true; bmat.emission = Color(1.0, 0.86, 0.42); bmat.emission_energy_multiplier = 0.65
			bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
			bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			ray.material_override = bmat
			ray.position = Vector3(2.8 + float(r_i) * 0.9, 6.8, -1.2)
			ray.rotation_degrees = Vector3(-18.0, 0.0, 26.0)
			ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ch.add_child(ray)

		var ped := Node3D.new()
		ped.position = Vector3(0.0, 0.0, 3.3)
		ch.add_child(ped)
		_r5_cairn_ring = _create_r5_objective_ring(ped, 1.65)
		_r5_cairn_marker = Sprite3D.new()
		_r5_cairn_marker.centered = true
		_r5_cairn_marker.pixel_size = 0.0102
		_r5_cairn_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_r5_cairn_marker.shaded = false
		_r5_cairn_marker.render_priority = 6
		_r5_cairn_marker.position = Vector3(0.0, 4.6, -0.15)
		ped.add_child(_r5_cairn_marker)

	_r5_cairn_inter = {
		"kind": "sunstone_cairn",
		"id": "r5_ancient_sunstone_cairn",
		"label": "Inspect Ancient Sunstone Cairn",
		"pos_xz": R5_CAIRN_PED_XZ,
		"walk_xz": R5_CAIRN_PED_XZ + Vector2(0.0, 1.55),
		"ring_xz": R5_CAIRN_PED_XZ,
		"glint_pos": Vector3(R5_CAIRN_CENTER.x, _sample_ground_y(R5_CAIRN_CENTER.x, R5_CAIRN_CENTER.y) + 3.0, R5_CAIRN_CENTER.y + 0.35),
		"click_radius": 2.65,
		"is_quest_objective": false,
	}
	player.interactables.append(_r5_cairn_inter)
	_sync_r5_story_state()

func _create_r5_objective_ring(parent: Node3D, radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = radius * 0.84; tor.outer_radius = radius
	mi.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.82, 0.24, 0.90)
	mat.emission_enabled = true; mat.emission = Color(1.0, 0.76, 0.18); mat.emission_energy_multiplier = 1.65
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat; mi.position = Vector3(0.0, 0.08, 0.0); mi.scale = Vector3(1.0, 0.16, 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false
	parent.add_child(mi)
	return mi

func _sync_r5_story_state() -> void:
	var wp_cleared := bool(GameState.flags.get("r5_watchpost_cleared", false))
	var has_east_ks := bool(GameState.flags.get("has_east_keystone", false))
	for sc in _r5_scouts:
		var hn: Node3D = sc["node"]
		var sinter: Dictionary = sc["inter"]
		if hn != null and is_instance_valid(hn) and not _r5_scout_retreat_active:
			hn.visible = not wp_cleared
		if player != null:
			var has_it: bool = player.interactables.has(sinter)
			if not wp_cleared and not has_it:
				player.interactables.append(sinter)
			elif wp_cleared and has_it:
				player.interactables.erase(sinter)
	var cairn_obj := not has_east_ks
	_r5_cairn_inter["is_quest_objective"] = cairn_obj
	if _r5_cairn_ring != null and is_instance_valid(_r5_cairn_ring):
		_r5_cairn_ring.visible = cairn_obj
	if _r5_cairn_marker != null and is_instance_valid(_r5_cairn_marker):
		if cairn_obj and _r5_cairn_marker.texture == null:
			_r5_cairn_marker.texture = GameState.get_quest_marker_texture("gold_exclaim")
		_r5_cairn_marker.visible = cairn_obj

func _trigger_r5_watchpost_confrontation() -> void:
	if _r5_watchpost_battle_running or bool(GameState.flags.get("r5_watchpost_cleared", false)):
		return
	_r5_watchpost_battle_running = true
	if player != null and is_instance_valid(player):
		player.reset_navigation()
		player.input_locked = true
		player.face_toward_xz((R5_SCOUT_A_XZ + R5_SCOUT_B_XZ) * 0.5)
	hud.open_dialogue(
		"Syndicate Sergeant Korr",
		[
			"Hold it right there! This old caravan watchpost is under Ember Syndicate lockdown — none of those miners or Wardens are climbing up to the Sunstone Cairn!",
			"Commander Vex wants that Amber-Gold Rune Keystone pulled from the plateau by sundown. Vel, move up — let's throw this Meadowborn right back across the gorge!"
		],
		"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
		[],
		func():
			var team := [
				{"species_id": "rufftail",  "level": 7, "owner_name": "Sergeant Korr"},
				{"species_id": "emberback", "level": 8, "owner_name": "Scout Vel"},
			]
			hud.start_double_trainer_battle("Sergeant Korr & Scout Vel", team, 240, func(won: bool):
				if won:
					_finish_r5_watchpost_victory()
				else:
					_r5_watchpost_battle_running = false
					_r5_watchpost_prox_cd = 6.0
					if player != null and is_instance_valid(player):
						player.input_locked = false
					hud.show_toast("Sergeant Korr's squad held the Watchpost! Heal up and challenge them again when ready.")
			)
	)

func _finish_r5_watchpost_victory() -> void:
	if player != null and is_instance_valid(player):
		player.input_locked = true
	hud.open_dialogue(
		"Syndicate Sergeant Korr",
		[
			"Tch — the same Meadowborn Vane warned us about?! Fall back, Vel! Pull out down the south canyon road and tell Lieutenant Cael the Sunstone watchpost fell!"
		],
		"res://assets/sprites/npc_hd2d/npc-syndicate-scout.png",
		[],
		func():
			_r5_scout_retreat_active = true
			_r5_scout_retreat_dust_t = 0.0
			var paths := [
				[Vector2(25.2, 18.0), Vector2(26.5, 24.5), Vector2(32.5, 31.5), Vector2(38.5, 36.5)],
				[Vector2(26.2, 18.2), Vector2(27.8, 25.0), Vector2(33.5, 32.0), Vector2(39.5, 37.0)],
			]
			for i in range(_r5_scouts.size()):
				var sc: Dictionary = _r5_scouts[i]
				var im: MeshInstance3D = sc.get("idle_mesh", null)
				if im != null and is_instance_valid(im):
					im.visible = false
				var ssp: Sprite3D = sc["sprite"]
				var wtex: Texture2D = sc.get("walk_up_6f", null)
				if ssp != null and is_instance_valid(ssp) and wtex != null:
					ssp.visible = true; ssp.texture = wtex; ssp.hframes = 6; ssp.vframes = 1
					ssp.frame = (i * 3) % 6; ssp.flip_h = false
					ssp.pixel_size = 2.04 / maxf(1.0, float(wtex.get_height()))
					ssp.offset = Vector2(-float(wtex.get_width()) / 12.0, 0.0)
				sc["retreat_path"] = paths[mini(i, paths.size() - 1)]
				sc["retreat_wp"] = 0; sc["retreat_phase"] = float(i) * 2.5; sc["retreat_done"] = false
			_r5_scout_retreat_on_done = func():
				GameState.flags["r5_watchpost_cleared"] = true
				GameState.save_game()
				GameState.state_changed.emit()
				_r5_watchpost_battle_running = false
				_sync_r5_story_state()
				if player != null and is_instance_valid(player):
					player.input_locked = false
				hud.show_toast("Frontier Watchpost Cleared! Cross the upper bridge & climb the cliff stairs to the Ancient Sunstone Cairn!")
	)

func _on_interact_sunstone_cairn() -> void:
	if bool(GameState.flags.get("has_east_keystone", false)):
		hud.open_dialogue("Ancient Sunstone Cairn", [
			"The sunlit monoliths hum peacefully high above the golden canyon. You have already claimed the Sunstone Rune Keystone safely before Commander Vex's scouts could seize it."
		])
		return
	AudioManager.capture_success()
	var py := _sample_ground_y(R5_CAIRN_CENTER.x, R5_CAIRN_CENTER.y)
	for _k in range(24):
		_spawn_micro_particle(
			Vector3(R5_CAIRN_CENTER.x + randf_range(-1.8, 1.8), py + randf_range(1.6, 3.8), R5_CAIRN_CENTER.y + randf_range(-1.2, 1.2)),
			Vector3(randf_range(-0.7, 0.7), randf_range(1.4, 2.8), randf_range(-0.7, 0.7)),
			Color(1.0, 0.80, 0.24, 0.95), 0.24, 1.45, -0.30
		)
	GameState.flags["has_east_keystone"] = true
	GameState.add_item("east_rune_keystone", 1)
	GameState.save_game()
	GameState.state_changed.emit()
	_sync_r5_story_state()
	hud.open_dialogue(
		"Ancient Sunstone Cairn",
		[
			"Warm amber-gold light chimes across the monolith circle as the hexagonal Sunstone Rune Keystone lifts cleanly into your palm!",
			"Carved with the exact twin Solara sunburst matching the right-hand socket of the Verdant Highlands Waystone Shrine — Commander Vex won't be laying hands on this one."
		],
		"",
		[],
		func():
			hud.show_item_received("east_rune_keystone", 1, "Obtained Sunstone Rune Keystone (East Keystone)!")
	)

# ==============================================================================
# 5. AUTUMN-GOLD CANYON TREES, SCENIC BOULDERS, RUNESCAPE ORE CLUSTERS & FAUNA
# ==============================================================================
func _spawn_r5_autumn_groves_and_rocks() -> void:
	var props_root := get_node_or_null("VillageProps")
	if props_root == null:
		return

	# Autumn-Gold Birches, Highland Pines & Golden Yews perched naturally on the canyon mesas & cliff tops!
	# (ZERO flat 2D cliff-stair stickers anywhere!)
	_timber_trees.clear()
	var stump_tex := GameState.load_crisp_tex("res://assets/sprites/prop-wild-stump.png")
	var tree_specs: Array = [
		# West Rim & Bluff framing the West Trailhead and NW Waterfall
		["highland_pine", Vector2(-36.5,  24.5), 7.0, false],
		["meadow_birch",  Vector2(-32.0,  28.5), 6.2, true],
		["highland_pine", Vector2(-36.5,  -1.5), 7.2, false],
		["meadow_birch",  Vector2(-34.0,  -8.5), 6.3, true],
		["highland_pine", Vector2(-34.5, -16.5), 7.0, false],
		["meadow_birch",  Vector2(-29.5, -15.5), 5.8, false],
		# Scenic cliff-top trees on the sculpted terracotta ridge above the Mining Camp!
		["meadow_birch",  Vector2(-19.5,   6.5), 5.8, true],
		["highland_pine", Vector2(-24.8,   4.2), 6.8, false],
		["meadow_birch",  Vector2(-14.2,   2.4), 5.9, false],
		["golden_yew",    Vector2(-21.6,   0.8), 6.2, true],
		["meadow_birch",  Vector2( -9.5,   8.2), 5.6, false],
		["highland_pine", Vector2(-17.8,  -1.4), 6.4, true],
		# Central Spine & North Cliff framing the Sunstone Cairn plateau
		["highland_pine", Vector2( -5.0, -24.0), 7.2, false],
		["meadow_birch",  Vector2(  4.5, -26.5), 6.4, true],
		["highland_pine", Vector2( 34.5, -17.0), 7.4, false],
		["highland_pine", Vector2( 35.8,   1.5), 7.2, true],
		["highland_pine", Vector2( 36.2,   8.5), 7.0, false],
		# South-East Autumn Canyon Overlook (exact concept art bottom-right golden grove!)
		["golden_yew",    Vector2( 34.2,  23.5), 6.6, true],
		["meadow_birch",  Vector2( 26.5,  31.5), 6.2, false],
		["meadow_birch",  Vector2( 33.8,  34.2), 6.4, true],
		# Lush South Meadow Grove framing the Mining Camp & Southern Rim (clear of cabin walkway & SE fishing rim!)
		["meadow_birch",  Vector2(  1.8,  33.2), 6.0, false],
		["highland_pine", Vector2(  5.2,  35.6), 6.6, true],
		["golden_yew",    Vector2( -7.8,  36.8), 6.2, false],
		["meadow_birch",  Vector2(-15.2,  36.8), 5.9, true],
		["highland_pine", Vector2(-20.4,  35.6), 6.8, false],
		["meadow_birch",  Vector2(-24.8,  33.2), 6.0, false],
		["golden_yew",    Vector2(-29.2,  31.8), 6.4, true],
	]
	var ti := 0
	for ts in tree_specs:
		var sp_id: String = str(ts[0])
		var pos_c: Vector2 = ts[1]
		# Allow scenic cliff-top trees even on slightly elevated ridges, while keeping them strictly off roads & out of the gorge!
		if _r5_stream_dist_at(pos_c.x, pos_c.y) < 6.8 or _sample_r5_splat(pos_c.x, pos_c.y).g > 0.16:
			pos_c = _ensure_r5_off_road(pos_c, 1.65)
		var th := _spawn_extra_timber_tree(props_root, "R5Tree_%02d" % ti, sp_id, pos_c, float(ts[2]), bool(ts[3]))
		if th != null:
			var spr := th.get_node_or_null("Sprite") as Sprite3D
			if spr != null:
				if sp_id == "meadow_birch":
					spr.modulate = Color(1.08, 0.88, 0.48, 1.0) # Rich autumn-gold canyon birch!
				elif sp_id == "golden_yew":
					spr.modulate = Color(1.05, 0.90, 0.56, 1.0)
				_register_timber_tree_node("r5_tree_%02d" % ti, th, spr, sp_id, stump_tex)
				ti += 1

	# Warm Sandstone Boulders accenting cliff rims, waterfall lips & Cairn outer ring (matching concept art!)
	var rock_pts: Array = [
		[Vector2(-24.2, -11.5), 1.65, false],
		[Vector2(-29.2, -24.0), 2.35, true],  # NW Waterfall West cliff rock
		[Vector2(-23.2, -23.6), 2.25, false], # NW Waterfall East cliff rock
		[Vector2( 15.2,  35.6), 2.35, true],  # SE Waterfall West cliff rock
		[Vector2( 22.8,  35.8), 2.30, false], # SE Waterfall East cliff rock
		[Vector2( -3.5, -16.5), 1.85, true],
		[Vector2( 14.8, -25.8), 1.75, false],
		[Vector2( 29.8, -27.2), 1.90, true],
		[Vector2( 31.2, -18.2), 1.65, false],
		[Vector2( 22.8,  25.8), 1.70, true],
		[Vector2(-28.5,  17.5), 1.60, false],
	]
	for ri in range(rock_pts.size()):
		var rp: Array = rock_pts[ri]
		_spawn_r5_prop(props_root, "R5CanyonRock_%02d" % ri, "res://assets/sprites/prop-boulder.png", rp[0], float(rp[1]), bool(rp[2]), 0.65, -0.08, Color(1.05, 0.84, 0.66, 1.0))

func _spawn_r5_mining_clusters() -> void:
	# All mineable ore veins on Sunstone Ridge now live exclusively inside Sunstone Mine Cave!
	_mining_spots.clear()

func _spawn_r5_harvest_and_fishing() -> void:
	_harvest_nodes.clear()
	var props_root := get_node_or_null("VillageProps")
	if props_root != null:
		var patches := [
			["golden_lavender", Vector2(-31.5, 19.5), false],
			["golden_lavender", Vector2( 14.5, -23.0), true],
			["silvermint_herb", Vector2(-26.5,  -9.5), false],
			["starberry_briar", Vector2( 31.5,  26.0), true],
			["sunberry_bush",   Vector2( -8.5,  30.5), false],
		]
		for hi in range(patches.size()):
			var ps: Array = patches[hi]
			var pxz := _ensure_r5_off_road(ps[1], 1.35)
			var spawned := _spawn_harvest_patch(props_root, "R5_Harvest_%02d" % hi, str(ps[0]), pxz, bool(ps[2]))
			if not spawned.is_empty():
				_register_harvest_node("r5_harvest_%02d" % hi, spawned["holder"], spawned["sprite"], spawned["depleted"], str(ps[0]), spawned["glow"])

	# Rim-Casting Canyon Gorge Fishing Spots (verified safe grassy cliff-rim stand spots on BOTH sides of the gorge,
	# exact water_y = R5_WATER_Y so the yellow click ring, bobber & screen-space click test match 0.00px!)
	_dynamic_fish_spots.clear()
	var spots_root := Node3D.new()
	spots_root.name = "DynamicFishingSpots"
	add_child(spots_root)
	var fspots := [
		{
			"id": "r5_canyon_pool_nw",  "label": "Waterfall Plunge Pool (Upper)",
			"water_xz": Vector2(-21.2, -16.8),
			"bank_west": Vector2(-27.2, -12.6),
		},
		{
			"id": "r5_canyon_pool_mid", "label": "Sunstone Gorge Pool (Central)",
			"water_xz": Vector2( -2.2,   2.2),
			"bank_west": Vector2( -9.6,   4.6),
			"bank_east": Vector2(  2.6,  -5.2),
		},
		{
			"id": "r5_canyon_pool_se",  "label": "Canyon Rapids Pool (Lower)",
			"water_xz": Vector2( 14.2,  25.2),
			"bank_west": Vector2(  6.8,  27.2),
			"bank_east": Vector2( 22.4,  24.8),
		},
	]
	for i in range(fspots.size()):
		var c: Dictionary = fspots[i]
		var wxz: Vector2 = c["water_xz"]
		var bw: Vector2 = c["bank_west"]
		var sr := Node3D.new(); sr.name = str(c["id"]); sr.position = Vector3(wxz.x, R5_WATER_Y + 0.05, wxz.y)
		spots_root.add_child(sr)
		var vfx := _create_natural_fishing_spot_vfx(sr)
		var inter := {
			"kind": "fishing", "id": str(c["id"]), "label": str(c["label"]), "habitat": "river",
			"pos_xz": wxz, "walk_xz": bw, "ring_xz": wxz,
			"water_y": R5_WATER_Y + 0.08,
			"bank_y": _sample_ground_y(bw.x, bw.y),
			"bank_west": bw,
			"fixed_bank": true,
			"click_radius": 3.2, "active": false,
		}
		if c.has("bank_east"):
			inter["bank_east"] = c["bank_east"]
		player.interactables.append(inter)
		_dynamic_fish_spots.append({
			"id": str(c["id"]), "root": sr, "ring1": vfx["ring1"], "ring2": vfx["ring2"], "splash": vfx["splash"],
			"interactable": inter, "active": false, "time_left": 0.0, "phase_offset": float(i) * 0.45,
		})
	for sp in _dynamic_fish_spots:
		_set_fish_spot_active(sp, true, randf_range(75.0, 175.0))

func _spawn_r5_tall_grass_and_wildlife() -> void:
	var tex_gold := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass-gold.png")
	var tex_lush := GameState.load_crisp_tex("res://assets/sprites/prop-tall-grass.png")
	if tex_gold == null:
		tex_gold = tex_lush
	if tex_gold == null:
		return
	var root_g := Node3D.new(); root_g.name = "WildTallGrassMeadows"; add_child(root_g)
	var glades := [
		[-32.5,  24.0, 5.5, 5.0],
		[-31.0,  -4.0, 5.5, 6.0],
		[-18.5,   4.8, 7.0, 4.4], # Grassy overlook meadow above Sunstone Mine Cave!
		[-20.5,  34.8, 6.8, 3.2], # Lush south-west tall grass meadow below the cabins!
		[ -9.0,  34.4, 7.2, 3.0], # South-center tall grass meadow beside the grassy bench!
		[  3.5,  33.0, 4.4, 3.2], # South-east rim tall grass glade!
		[ -3.5, -18.5, 6.5, 5.5],
		[ 30.0,  27.5, 6.0, 5.5],
		[ 16.0, -29.0, 5.5, 4.0],
	]
	var rng := RandomNumberGenerator.new(); rng.seed = 55812
	for gl in glades:
		var cx: float = float(gl[0]); var cz: float = float(gl[1])
		var rx: float = float(gl[2]); var rz: float = float(gl[3])
		for _k in range(38):
			var jx := cx + rng.randf_range(-rx, rx)
			var jz := cz + rng.randf_range(-rz, rz)
			if _r5_stream_dist_at(jx, jz) < 7.4 or _is_point_in_r5_bridge_deck(jx, jz, 2.0, 1.4):
				continue
			if _sample_ground_y(jx, jz) < 0.35 or _r5_slope_at(jx, jz) > 0.56:
				continue
			if _sample_r5_splat(jx, jz).g > 0.14 or _sample_r5_splat(jx, jz).r > 0.14:
				continue
			var jp := Vector2(jx, jz)
			if jp.distance_to(R5_CAMP_CENTER) < 8.4 or jp.distance_to(R5_WATCHPOST_CENTER) < 9.2 or jp.distance_to(R5_CAIRN_CENTER) < 8.2:
				continue
			if jp.distance_to(Vector2(-5.2, 30.8)) < 2.2 or jp.distance_to(Vector2(-14.6, 29.0)) < 3.6:
				continue
			var gy := _sample_ground_y(jx, jz)
			var sp := Sprite3D.new()
			sp.texture = tex_gold if rng.randf() < 0.82 else tex_lush
			sp.centered = false
			var th := rng.randf_range(0.92, 1.25)
			sp.pixel_size = th / maxf(1.0, float(sp.texture.get_height()))
			sp.offset = Vector2(-float(sp.texture.get_width()) * 0.5, 0.0)
			sp.flip_h = rng.randf() < 0.5
			sp.position = Vector3(jx, gy - 0.05, jz)
			sp.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
			sp.shaded = true; sp.double_sided = true; sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.modulate = Color(1.04, 0.92, 0.72, 1.0)
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root_g.add_child(sp)
			_tall_grass_tufts.append({"sprite": sp, "x": jx, "z": jz, "pos_xz": Vector2(jx, jz), "base_x": jx, "base_y": gy - 0.05, "phase": rng.randf_range(0.0, TAU), "rustle": 0.0})

	var wildlife_root := Node3D.new(); wildlife_root.name = "AmbientWildlife"; add_child(wildlife_root)
	_wildlife_root = wildlife_root
	# Keep ambient wildlife strictly on flat, wide highland meadows (never near vertical cliff faces!)
	_init_route_woodland_fauna(
		[Vector2(-33.5, 24.5)],
		[Vector2( -3.0, -20.5)],
		[],
		[Vector2( 31.0,  27.5)],
		[Vector2(-32.5,  -4.5), Vector2( 28.5, -26.5)]
	)

func _process(delta: float) -> void:
	super._process(delta)
	var t := Time.get_ticks_msec() * 0.001

	if _r5_cairn_light != null and is_instance_valid(_r5_cairn_light):
		_r5_cairn_light.light_energy = 2.55 + sin(t * 2.2) * 0.38
	if _r5_furnace_light != null and is_instance_valid(_r5_furnace_light):
		_r5_furnace_light.light_energy = 2.05 + sin(t * 7.5) * 0.28
	if _r5_cairn_marker != null and is_instance_valid(_r5_cairn_marker) and _r5_cairn_marker.visible:
		_r5_cairn_marker.position.y = 4.6 + (sin(t * 3.4) * 0.5 + 0.5) * 0.18
	if _r5_cairn_ring != null and is_instance_valid(_r5_cairn_ring) and _r5_cairn_ring.visible:
		var ps := 1.0 + sin(t * 3.6) * 0.08
		_r5_cairn_ring.scale = Vector3(ps, 0.16, ps)

	# Chimney smoke wisps rising from the Prospectors' Stone Smelting Furnace!
	_r5_smoke_timer -= delta
	if _r5_smoke_timer <= 0.0:
		_r5_smoke_timer = 0.42
		var fy := _sample_ground_y(-2.0, 16.6)
		_spawn_micro_particle(
			Vector3(-2.0 + randf_range(-0.15, 0.15), fy + 3.15, 16.3),
			Vector3(randf_range(0.18, 0.38), randf_range(0.75, 1.15), randf_range(-0.12, 0.12)),
			Color(0.86, 0.80, 0.72, 0.40), randf_range(0.34, 0.54), 1.90, -0.05
		)

	# Sparkling waterfall mist spray drifting up from the NW & SE canyon plunge pools!
	_r5_mist_timer -= delta
	if _r5_mist_timer <= 0.0:
		_r5_mist_timer = 0.28
		_spawn_micro_particle(
			Vector3(-24.8 + randf_range(-1.8, 1.8), R5_WATER_Y + 0.25, -21.8 + randf_range(-1.0, 1.0)),
			Vector3(randf_range(-0.35, 0.35), randf_range(0.85, 1.55), randf_range(0.20, 0.65)),
			Color(0.88, 0.96, 1.0, 0.42), randf_range(0.45, 0.85), 1.55, -0.10
		)
		_spawn_micro_particle(
			Vector3(20.1 + randf_range(-1.6, 1.6), R5_WATER_Y - 2.15, 38.4 + randf_range(-1.0, 1.0)),
			Vector3(randf_range(-0.30, 0.30), randf_range(0.75, 1.35), randf_range(0.20, 0.55)),
			Color(0.88, 0.96, 1.0, 0.38), randf_range(0.42, 0.78), 1.45, -0.10
		)

	# Syndicate Watchpost scouts retreat animation!
	if _r5_scout_retreat_active:
		_r5_scout_retreat_dust_t -= delta
		var emit_d := _r5_scout_retreat_dust_t <= 0.0
		if emit_d:
			_r5_scout_retreat_dust_t = 0.15
		var all_done := true
		for sc in _r5_scouts:
			if bool(sc.get("retreat_done", false)):
				continue
			all_done = false
			var hn: Node3D = sc["node"]
			var ssp: Sprite3D = sc["sprite"]
			var path: Array = sc.get("retreat_path", [])
			var wp_idx: int = int(sc.get("retreat_wp", 0))
			if hn == null or not is_instance_valid(hn) or wp_idx >= path.size():
				sc["retreat_done"] = true; continue
			var cur_xz := Vector2(hn.position.x, hn.position.z)
			var tgt_xz: Vector2 = path[wp_idx]
			var diff := tgt_xz - cur_xz
			var step := 6.2 * delta
			if diff.length() <= step:
				cur_xz = tgt_xz; wp_idx += 1; sc["retreat_wp"] = wp_idx
			else:
				cur_xz += diff.normalized() * step
			hn.position = Vector3(cur_xz.x, _sample_walkable_y(cur_xz.x, cur_xz.y), cur_xz.y)
			sc["retreat_phase"] = float(sc.get("retreat_phase", 0.0)) + delta * 12.0
			if ssp != null and is_instance_valid(ssp) and ssp.hframes == 6:
				ssp.frame = int(floor(float(sc["retreat_phase"]))) % 6
			if emit_d:
				_spawn_micro_particle(Vector3(cur_xz.x, hn.position.y + 0.08, cur_xz.y), Vector3(0, 0.5, 0), Color(0.84, 0.66, 0.48, 0.48), 0.22, 0.45, -0.15)
			if wp_idx >= path.size():
				sc["retreat_done"] = true; hn.visible = false
		if all_done:
			_r5_scout_retreat_active = false
			var cb := _r5_scout_retreat_on_done
			_r5_scout_retreat_on_done = Callable()
			if cb.is_valid():
				cb.call()

	# Auto-trigger Watchpost confrontation cleanly when stepping into the hijacked Watchpost courtyard!
	if _r5_watchpost_prox_cd > 0.0:
		_r5_watchpost_prox_cd = maxf(0.0, _r5_watchpost_prox_cd - delta)
	elif not _r5_watchpost_battle_running and not bool(GameState.flags.get("r5_watchpost_cleared", false)) and player != null and is_instance_valid(player) and not player.input_locked and hud != null and not hud._any_modal_open and not hud._battle_active:
		var p_xz := Vector2(player.global_position.x, player.global_position.z)
		if p_xz.distance_to(R5_SCOUT_A_XZ) <= 4.6:
			_trigger_r5_watchpost_confrontation()
