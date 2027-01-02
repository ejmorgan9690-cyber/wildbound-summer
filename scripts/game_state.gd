extends Node

# Autoload singleton: GameState
# Holds player character customization, party, RuneScape 1-99 skills, inventory, quests, interiors, and JSON save/load.

signal state_changed
signal skill_xp_gained(skill_id: String, amount: int, item_id: String, item_qty: int)
signal skill_leveled_up(skill_id: String, new_level: int)
signal skill_unlocked(skill_id: String)
signal toast_requested(message: String)

const SAVE_PATH := "user://wildbound_save_v1.json"
const DEV_SYNC_SAVE_PATH := "res://dev_saves/ej_account_save.json"
const SAVE_VERSION := 1
var suppress_saving: bool = false
var _save_session_initialized: bool = false
var minimap_px_per_meter: float = 3.25
var world_ground_wetness: float = 0.0

func _ready() -> void:
	# Cleanly maximize the live game window from inside Godot (avoids the Windows 11 --maximized taskbar focus lock!)
	if DisplayServer.get_name() != "headless":
		var is_test_run := false
		for arg in OS.get_cmdline_args():
			var a := str(arg).to_lower()
			if a == "--script" or "_verify_" in a or "qa_deep_audit" in a or "test_" in a:
				is_test_run = true
				break
		if not is_test_run and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

# Character Customization (from Character Creator!)
var player_name: String = "EJ"
var hero_preset: String = "hero-male-1"
var outfit_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var outfit_top_name: String = "Classic"
var outfit_bottom_name: String = "Classic"

# World & Progression
const ZONE_SCENES: Dictionary = {
	"sunmeadow_village": "res://scenes/sunmeadow_playable.tscn",
	"route1_timberland": "res://scenes/route1_whispering_timberland.tscn",
	"route2_willowmist_riverway": "res://scenes/route2_willowmist_riverway.tscn",
	"route3_amberleaf_foothills": "res://scenes/route3_amberleaf_foothills.tscn",
	"route4_verdant_highlands": "res://scenes/route4_verdant_highlands.tscn",
	"route5_sunstone_ridge": "res://scenes/route5_sunstone_ridge.tscn",
	"sunstone_mine_cave": "res://scenes/sunstone_mine_cave.tscn",
	"route6_mossveil_hollow": "res://scenes/route6_mossveil_hollow.tscn",
}

const ZONE_LOADING_COPY: Dictionary = {
	"sunmeadow_village": {
		"enter": "Returning to Sunmeadow Village...",
		"prep": "Preparing cottages, river & Market Square...",
	},
	"route1_timberland": {
		"enter": "Entering Route 1: Whispering Timberland...",
		"prep": "Preparing forest trails, woodland pond & Wildkin glades...",
	},
	"route2_willowmist_riverway": {
		"enter": "Entering Route 2: Willowmist Riverway...",
		"prep": "Preparing willow riverbanks, wooden bridge & fishing eddies...",
	},
	"route3_amberleaf_foothills": {
		"enter": "Entering Route 3: Amberleaf Foothills...",
		"prep": "Preparing birch foothills, mining pockets & sunlit trails...",
	},
	"route4_verdant_highlands": {
		"enter": "Entering Route 4: Verdant Highlands...",
		"prep": "Preparing crystal springs, timber bridges & ancient highland shrine...",
	},
	"route5_sunstone_ridge": {
		"enter": "Entering Route 5: Sunstone Ridge...",
		"prep": "Preparing terracotta canyons, Prospectors' Mining Camp & Ancient Sunstone Cairn...",
	},
	"sunstone_mine_cave": {
		"enter": "Descending into Sunstone Mine Cave...",
		"prep": "Lighting cavern lanterns & rich underground ore galleries...",
	},
	"route6_mossveil_hollow": {
		"enter": "Entering Route 6: Mossveil Hollow...",
		"prep": "Preparing misty ancient woods, glowing mushrooms & Sunken Mossveil Ruins...",
	},
}

const WAYSTONES_DB: Array[Dictionary] = [
	{"id": "sunmeadow_waystone", "name": "Sunmeadow Village Waystone", "zone_id": "sunmeadow_village", "pos": Vector3(-2.4, 0.0, 7.6), "facing": "south", "requires_flag": ""},
	{"id": "verdant_highlands_waystone", "name": "Verdant Highlands Waystone", "zone_id": "route4_verdant_highlands", "pos": Vector3(-18.5, 0.48, -8.8), "facing": "south", "requires_flag": "waystone_highlands_awakened"},
]

func get_awakened_waystones() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ws: Dictionary in WAYSTONES_DB:
		var req := str(ws.get("requires_flag", ""))
		if req.is_empty() or bool(flags.get(req, false)):
			out.append(ws)
	return out

func get_nearest_waystone() -> Dictionary:
	# Prioritize any awakened Waystone in the player's current zone; otherwise pick the nearest awakened regional Waystone!
	var cur_pos := Vector3.ZERO
	if _active_player_node != null and is_instance_valid(_active_player_node):
		cur_pos = _active_player_node.global_position
	var best_same: Dictionary = {}
	var best_same_d := 999999.0
	var avail := get_awakened_waystones()
	for ws: Dictionary in avail:
		if str(ws["zone_id"]) == current_zone_id:
			var d := cur_pos.distance_to(ws["pos"] as Vector3)
			if d < best_same_d:
				best_same_d = d
				best_same = ws
	if not best_same.is_empty():
		return best_same
	return avail[0] if not avail.is_empty() else WAYSTONES_DB[0]

func fast_travel_to_waystone(ws_id: String) -> Dictionary:
	var target_ws: Dictionary = {}
	for ws: Dictionary in get_awakened_waystones():
		if str(ws["id"]) == ws_id:
			target_ws = ws
			break
	if target_ws.is_empty():
		return {"ok": false, "msg": "That Solara Waystone has not been awakened yet."}
	var target_zone: String = str(target_ws["zone_id"])
	var target_pos: Vector3 = target_ws["pos"]
	var target_facing: String = str(target_ws.get("facing", "south"))
	var ws_name: String = str(target_ws["name"])
	if (not _active_player_is_interior) and current_zone_id == target_zone and _active_player_node != null and is_instance_valid(_active_player_node):
		var p := _active_player_node
		if p.has_method("reset_navigation"):
			p.reset_navigation()
		p.global_position = target_pos + Vector3(0.0, 0.14, 0.0)
		p.velocity = Vector3.ZERO
		if p.has_method("snap_follower_to_player"):
			p.snap_follower_to_player()
		return_world_pos = target_pos
		has_saved_world_pos = true
		save_game()
		return {"ok": true, "same_zone": true, "waystone_name": ws_name}
	current_interior_id = ""
	has_saved_interior_pos = false
	has_saved_world_pos = true
	return_world_pos = target_pos
	transition_to_zone_with_loading(target_zone, target_pos, target_facing)
	return {"ok": true, "same_zone": false, "waystone_name": ws_name}

func teleport_to_nearest_waystone() -> Dictionary:
	var ws := get_nearest_waystone()
	var target_zone: String = str(ws["zone_id"])
	var target_pos: Vector3 = ws["pos"]
	var target_facing: String = str(ws.get("facing", "south"))
	var ws_name: String = str(ws["name"])
	if (not _active_player_is_interior) and current_zone_id == target_zone and _active_player_node != null and is_instance_valid(_active_player_node):
		var p := _active_player_node
		if p.has_method("reset_navigation"):
			p.reset_navigation()
		if p.has_method("set_chopping_stance"):
			p.set_chopping_stance(false)
		if p.has_method("set_fishing_stance"):
			p.set_fishing_stance(false)
		if p.has_method("set_harvesting_stance"):
			p.set_harvesting_stance(false)
		if p.has_method("set_mining_stance"):
			p.set_mining_stance(false)
		if p.has_method("set_cooking_stance"):
			p.set_cooking_stance(false)
		p.global_position = target_pos + Vector3(0.0, 0.14, 0.0)
		p.velocity = Vector3.ZERO
		if p.has_method("snap_follower_to_player"):
			p.snap_follower_to_player()
		return_world_pos = target_pos
		has_saved_world_pos = true
		save_game()
		return {"ok": true, "same_zone": true, "waystone_name": ws_name}
	# Cross-zone or escaping an interior: load directly beside the nearest Waystone!
	current_interior_id = ""
	has_saved_interior_pos = false
	has_saved_world_pos = true
	return_world_pos = target_pos
	transition_to_zone_with_loading(target_zone, target_pos, target_facing)
	return {"ok": true, "same_zone": false, "waystone_name": ws_name}

var gold: int = 120
var rank: String = "Unbound"
var starter_chosen: bool = false
var starter_species: String = ""
var current_zone_id: String = "sunmeadow_village"
var pending_spawn_facing: String = "" # "north" | "south" | "east" | "west" | ""
var saved_facing_yaw: float = 0.0 # Exact 360-degree yaw saved & restored on login!
var current_interior_id: String = ""
var return_world_pos: Vector3 = Vector3(-2.4, 0.0, 7.6) # Exact outdoor world (X, Y, Z) saved & restored on login!
var has_saved_world_pos: bool = false
var saved_interior_pos: Vector3 = Vector3.ZERO # Exact indoor (X, Y, Z) when saved inside a building!
var saved_interior_floor: int = 1
var has_saved_interior_pos: bool = false
var _active_player_node: Node3D = null
var _active_player_is_interior: bool = false
var _active_interior_floor_cb: Callable = Callable()
const DAY_DURATION_S: float = 3600.0   # 60 minutes of Daylight
const DUSK_DURATION_S: float = 300.0   # 5 minutes of Dusk
const NIGHT_DURATION_S: float = 1200.0 # 20 minutes of Dark / Night
const FULL_CYCLE_S: float = DAY_DURATION_S + DUSK_DURATION_S + NIGHT_DURATION_S

var time_of_day: String = "day" # "day" | "dusk" | "night"
var day_cycle_elapsed: float = 0.0 # Advances continuously in real time: 60m Day -> 5m Dusk -> 20m Night -> repeat!
var weather: String = "clear" # "clear" | "light_rain" | "heavy_rain"
var weather_timer: float = 540.0 # Seconds until next natural weather shift (rolls every 7-16 min)

func get_time_phase_for_elapsed(sec: float) -> String:
	var s := fposmod(sec, FULL_CYCLE_S)
	if s < DAY_DURATION_S:
		return "day"
	if s < DAY_DURATION_S + DUSK_DURATION_S:
		return "dusk"
	return "night"

func set_time_phase_manual(phase: String) -> void:
	time_of_day = phase
	if phase == "day":
		day_cycle_elapsed = 0.0
	elif phase == "dusk":
		day_cycle_elapsed = DAY_DURATION_S + 1.0
	else:
		day_cycle_elapsed = DAY_DURATION_S + DUSK_DURATION_S + 1.0

func cycle_weather_manual() -> String:
	if weather == "clear":
		weather = "light_rain"
		weather_timer = randf_range(420.0, 780.0)
	elif weather == "light_rain":
		weather = "heavy_rain"
		weather_timer = randf_range(360.0, 660.0)
	else:
		weather = "clear"
		weather_timer = randf_range(540.0, 960.0)
	return weather

func advance_world_clock(delta: float) -> Dictionary:
	var out := {"time_changed": false, "weather_changed": false}
	if delta <= 0.0:
		return out
	day_cycle_elapsed = fposmod(day_cycle_elapsed + delta, FULL_CYCLE_S)
	var next_phase := get_time_phase_for_elapsed(day_cycle_elapsed)
	if next_phase != time_of_day:
		time_of_day = next_phase
		out["time_changed"] = true
	weather_timer -= delta
	if weather_timer <= 0.0:
		var r := randf()
		var next_w := "clear"
		if weather == "clear":
			# Natural clear-day break: 56% stay clear, 30% gentle light rain, 14% heavy rainstorm
			next_w = "clear" if r < 0.56 else ("light_rain" if r < 0.86 else "heavy_rain")
		elif weather == "light_rain":
			# Light rain naturally clears up (52%), builds to heavy rain (24%), or continues softly (24%)
			next_w = "clear" if r < 0.52 else ("heavy_rain" if r < 0.76 else "light_rain")
		else:
			# Heavy rain eases into light rain (55%) or clears out (45%)
			next_w = "light_rain" if r < 0.55 else "clear"
		weather_timer = randf_range(480.0, 960.0) if next_w == "clear" else (randf_range(360.0, 720.0) if next_w == "light_rain" else randf_range(270.0, 540.0))
		if next_w != weather:
			weather = next_w
			out["weather_changed"] = true
	return out

func get_zone_scene_path(zone_id: String = "") -> String:
	var zid := zone_id if not zone_id.is_empty() else current_zone_id
	return str(ZONE_SCENES.get(zid, ZONE_SCENES["sunmeadow_village"]))
var show_touch_pad: bool = false
var saved_cam_zoom: float = 1.72 # Preserved seamlessly across all outdoor zone transitions & indoor/outdoor returns!
var cached_overworld: Node3D = null
var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _zone_load_layer: CanvasLayer = null
var _zone_load_root: Control = null
var _zone_load_bar: ProgressBar = null
var _zone_load_status: Label = null
var _zone_load_active: bool = false
var _zone_load_scene_path: String = ""
var _zone_load_target_id: String = ""
var _zone_load_elapsed: float = 0.0

# Party (array of Wildkin instance dictionaries)
var party: Array[Dictionary] = []

# Pack / Inventory (item_id -> quantity)
var inventory: Dictionary = {
	"aether_prism": 5,
	"herb_tonic": 3,
	"crisp_sunapple": 2,
}
# Individual Caught Fish Tracker (preserves exact weight, length, ★ Trophy status & exact Gold per fish!)
var caught_fish: Array[Dictionary] = []
# Personal Best Fishing Records per species (species_id -> {max_lb, max_in, caught_count, trophy_count})
var fish_records: Dictionary = {}
var _fish_uid_seq: int = 1
# Acquisition recency tracker so Bag -> All always puts the newest acquired items right at the top!
var item_recent_seq: Dictionary = {}
var _item_recent_counter: int = 1

# RuneScape 1-99 Skills (OSRS XP curve! Every skill unlocks via its own mentor quest!)
var skills: Dictionary = {
	"harvesting": {"name": "Harvesting", "level": 1, "xp": 0, "unlocked": false},
	"fishing": {"name": "Fishing", "level": 1, "xp": 0, "unlocked": false},
	"woodcutting": {"name": "Woodcutting", "level": 1, "xp": 0, "unlocked": false},
	"mining": {"name": "Mining", "level": 1, "xp": 0, "unlocked": false},
	"cooking": {"name": "Cooking", "level": 1, "xp": 0, "unlocked": false},
	"kindling": {"name": "Kindling", "level": 1, "xp": 0, "unlocked": false},
	"hunting": {"name": "Hunting", "level": 1, "xp": 0, "unlocked": false},
	"alchemy": {"name": "Alchemy", "level": 1, "xp": 0, "unlocked": false},
}
# Active Timed Buffs — Separate Food & Drink slots work together simultaneously! Alchemy Utility & Hearth/Smoke buffs also stack cleanly!
var active_food_buff: Dictionary = {}
var active_drink_buff: Dictionary = {}
var active_alchemy_buff: Dictionary = {}
# Active Timed Kindling Hearth Warmth Buff (10-12m) & Herb Smoke Infusion (5m)
var active_hearth_buff: Dictionary = {}
var active_smoke_buff: Dictionary = {}
# Kindling: Currently selected Firestriker tool id (empty = auto-pick highest usable owned)
var active_firestriker_id: String = ""
# Townsfolk & Route NPC Trainer Battles -> Favor Quests -> 24h Scaling Rematches (up to Lv.100!)
var trainer_challengers: Dictionary = {}
# Hunting Skill State: Equipped Quiver Arrow, Persistent Deployed Field Traps, Hunter Vitality & Personal Hunting Records
const HUNTER_MAX_VITALITY: int = 3
var hunter_vitality: int = HUNTER_MAX_VITALITY
var active_arrow_id: String = ""
var active_traps: Array[Dictionary] = []
var hunting_records: Dictionary = {}
var _trap_uid_seq: int = 1
# Persistent Living Interior NPC Routines (keeps Fern, Orin, Garrick, Pip, etc. moving continuously even across leaving/re-entering!)
var interior_npc_states: Dictionary = {}
# Persistent 30-Minute Ground Book Drops (when a rare book drops while your Bag is full!)
const GROUND_BOOK_EXPIRE_S: int = 1800
var ground_book_drops: Array[Dictionary] = []
var _book_drop_seq: int = 1
# RuneScape-Style Compact Skills Dock & Backpack Dock Toggle + Normalized Custom Positions
var skills_dock_visible: bool = false
var backpack_dock_visible: bool = false
var skills_dock_norm_pos: Vector2 = Vector2(-1.0, -1.0)
var backpack_dock_norm_pos: Vector2 = Vector2(-1.0, -1.0)
# Client-Side Local Quest Tracker (visible only to local player — never synced over multiplayer!)
var tracked_quest_id: String = ""
# Equipped Lv.99 Skill Mastery Cape (cosmetic draped back cape + active skill mastery perk!)
var equipped_cape_id: String = ""

const SKILL_CAPE_PRICE := 50000
const SKILL_CAPES_DB: Dictionary = {
	"woodcutting": {
		"cape_id": "cape_woodcutting",
		"skill_id": "woodcutting",
		"name": "Timberwright's Mastery Cape",
		"master": "Old Garrick",
		"price": SKILL_CAPE_PRICE,
		"primary": Color(0.14, 0.36, 0.19),
		"secondary": Color(0.56, 0.38, 0.18),
		"trim": Color(0.98, 0.84, 0.32),
		"emblem": Color(0.96, 0.86, 0.44),
		"perk": "While worn: +10% Woodcutting chop speed & +5% bonus Double-Log chance on any Solara tree!",
		"shock_line": "By the great roots of Solara, %s... Level 99 Woodcutting?! I've swung an axe for fifty winters and never seen hands work timber like yours!",
		"offer_line": "You've surpassed your old teacher. For 50,000 Gold, I'd be honored to stitch the Timberwright's Mastery Cape for your shoulders — wear it and your axe swings 10%% faster with +5%% bonus double-log odds!",
		"owned_line": "Still wearing Solara's finest timber mastery with pride, %s! Even the ancient Elderwoods bow when you step into the grove.",
	},
	"fishing": {
		"cape_id": "cape_fishing",
		"skill_id": "fishing",
		"name": "Riverlord's Mastery Cape",
		"master": "Angler Barnaby",
		"price": SKILL_CAPE_PRICE,
		"primary": Color(0.12, 0.34, 0.58),
		"secondary": Color(0.24, 0.62, 0.72),
		"trim": Color(0.98, 0.84, 0.32),
		"emblem": Color(0.82, 0.96, 1.0),
		"perk": "While worn: +12% Trophy-weight catch odds & 35% chance to preserve bait on every catch!",
		"shock_line": "Well dip my bobber and call me a minnow! Level 99 Fishing, %s?! Even the oldest river kings whisper your name beneath the bridge!",
		"offer_line": "You've earned the Riverlord's Mastery Cape, friend. It's 50,000 Gold for the woven tide-cloth — wear it for +12%% Trophy lunker odds and a 35%% chance to save your bait on every catch!",
		"owned_line": "Ah, the Riverlord returns! Every trout and river pike in Solara knows better than to test your line, %s.",
	},
	"harvesting": {
		"cape_id": "cape_harvesting",
		"skill_id": "harvesting",
		"name": "Verdant Forager's Cape",
		"master": "Herbalist Fern",
		"price": SKILL_CAPE_PRICE,
		"primary": Color(0.22, 0.48, 0.24),
		"secondary": Color(0.46, 0.74, 0.34),
		"trim": Color(0.98, 0.84, 0.32),
		"emblem": Color(0.98, 0.88, 0.46),
		"perk": "While worn: +10% Harvesting pace & +6% bonus Double-Harvest chance on all flora!",
		"shock_line": "Oh my goodness, %s — Level 99 Harvesting?! I can hardly believe my eyes! Every meadow bloom in Solara practically leans toward your sickle!",
		"offer_line": "I saved my finest moss-spun cloak for a true master. For 50,000 Gold, the Verdant Forager's Cape is yours — wear it for +10%% faster gathering and +6%% bonus double-harvest odds!",
		"owned_line": "Welcome back, Grand Forager %s! The whole valley smells sweeter whenever you pass through with that cape.",
	},
	"cooking": {
		"cape_id": "cape_cooking",
		"skill_id": "cooking",
		"name": "Grand Hearthmaster's Cape",
		"master": "Grandma Maren",
		"price": SKILL_CAPE_PRICE,
		"primary": Color(0.56, 0.14, 0.22),
		"secondary": Color(0.84, 0.44, 0.18),
		"trim": Color(0.98, 0.84, 0.32),
		"emblem": Color(1.0, 0.90, 0.50),
		"perk": "While worn: NEVER burn any dish (0% burn rate) on any campfire or hearth stove!",
		"shock_line": "Mercy me, %s — Level 99 Cooking?! My little hearth apprentice has become the finest chef in all of Solara! I'm positively beaming!",
		"offer_line": "Every Grand Hearthmaster deserves their ceremonial cloak. For 50,000 Gold, the Grand Hearthmaster's Cape is yours — wear it and you will NEVER burn a single dish on any fire or stove again!",
		"owned_line": "Look at you in that Grand Hearthmaster's Cape, %s! Not a single scorched skillet anywhere in Solara while you're at the fire!",
	},
	"hunting": {
		"cape_id": "cape_hunting",
		"skill_id": "hunting",
		"name": "Wildwood Ranger's Cape",
		"master": "Huntsman Dain",
		"price": SKILL_CAPE_PRICE,
		"primary": Color(0.24, 0.32, 0.18),
		"secondary": Color(0.52, 0.34, 0.16),
		"trim": Color(0.98, 0.84, 0.32),
		"emblem": Color(0.96, 0.82, 0.44),
		"perk": "While worn: +12% Perfected Pelt odds & +6% Rare Wildlife Trophy drop chance!",
		"shock_line": "Steady my bowstring... Level 99 Hunting, %s?! You walk quieter than the wind and never miss a mark — I've never trained a ranger like you!",
		"offer_line": "Only true apex trackers wear the Wildwood Ranger's Cape. Put down 50,000 Gold and it's yours — wear it for +12%% Perfected pelt odds and +6%% rare trophy drops on every hunt!",
		"owned_line": "Good to see another Grand Ranger at camp, %s! Even the Royal Crowned Stag keeps a respectful eye out for that cloak.",
	},
	"kindling": {
		"cape_id": "cape_kindling",
		"skill_id": "kindling",
		"name": "Eternal Ember Cape",
		"master": "Emberkeeper Torin",
		"price": SKILL_CAPE_PRICE,
		"primary": Color(0.22, 0.14, 0.12),
		"secondary": Color(0.86, 0.36, 0.08),
		"trim": Color(0.98, 0.84, 0.32),
		"emblem": Color(1.0, 0.78, 0.24),
		"perk": "While worn: Acts as an eternal Firestriker, +25% faster ignition & +25% longer campfire burn time!",
		"shock_line": "Well I'll be coals and cinders, %s... Level 99 Kindling?! You don't just light fires anymore — the flames practically leap to answer your hand!",
		"offer_line": "You've earned the Eternal Ember Cape. For 50,000 Gold, I'll weave ember-silk into your cloak — wear it to light logs even without a firestriker, 25%% faster, and keep campfires roaring 25%% longer!",
		"owned_line": "The trail's always warmer when an Eternal Ember Master walks by, %s. Keep that hearth spirit burning bright!",
	},
	"alchemy": {
		"cape_id": "cape_alchemy",
		"skill_id": "alchemy",
		"name": "Sovereign Alchemist's Cape",
		"master": "Apothecary Vespera",
		"price": SKILL_CAPE_PRICE,
		"primary": Color(0.32, 0.16, 0.48),
		"secondary": Color(0.20, 0.64, 0.56),
		"trim": Color(0.98, 0.84, 0.32),
		"emblem": Color(0.98, 0.86, 0.42),
		"perk": "While worn: +5% bonus Double-Brew chance anywhere & brewed elixirs last +20% longer!",
		"shock_line": "Extraordinary! Truly extraordinary, %s — Level 99 Alchemy?! Not in three decades has an apprentice balanced distillates with such flawless precision!",
		"offer_line": "A Grand Alchemist must wear the Sovereign Alchemist's Cape. For 50,000 Gold, it is yours — granting +5%% bonus double-brew odds anywhere and +20%% longer duration on overworld elixirs!",
		"owned_line": "Ah, my Sovereign Alchemist returns! My Brass Alembic practically hums whenever you step inside, %s.",
	},
	"mining": {
		"cape_id": "cape_mining",
		"skill_id": "mining",
		"name": "Deepvein Forgemaster's Cape",
		"master": "Mining Master",
		"price": SKILL_CAPE_PRICE,
		"primary": Color(0.24, 0.27, 0.34),
		"secondary": Color(0.46, 0.68, 0.84),
		"trim": Color(0.98, 0.84, 0.32),
		"emblem": Color(0.84, 0.94, 1.0),
		"perk": "While worn: +10% Mining pace & +5% bonus Uncut Gem discovery chance!",
		"shock_line": "By the bedrock of Solara, %s — Level 99 Mining?! You've cracked every vein in the realm!",
		"offer_line": "For 50,000 Gold, claim the Deepvein Forgemaster's Cape — +10%% faster mining and +5%% bonus Uncut Gem discovery!",
		"owned_line": "True master of Solara's stone, %s!",
	},
}

# Story & Quests
var flags: Dictionary = {
	"met_aldric": false,
	"bonded_starter": false,
	"guildhall_ambush_done": false,
	"defeated_kael_lab": false,
	"warned_bram_r1": false,
	"checked_hunters_camp_r1": false,
	"mina_pass_stage": 0,
	"mina_pass_reported_dain": false,
	"highland_shrine_stage": 0,
	"has_west_keystone": false,
	"has_east_keystone": false,
	"r5_watchpost_cleared": false,
	"r6_excavation_cleared": false,
	"shrine_guardian_beaten": false,
	"waystone_highlands_awakened": false,
	"caught_first_fish": false,
	"harvested_first_fruit": false,
	"seen_prologue_cutscene": false,
	"seen_guildhall_cutscene": false,
	"seen_bond_cutscene": false,
}

# ==============================================================================
# SPECIES & ITEM CATALOGS (Ported from Wildbound rough draft!)
# ==============================================================================
# ==============================================================================
# WILDKIN MOVE DATABASE (Restored & Refined from Original 2D Wildbound Draft!)
# Categories: "Physical" (ATK vs DEF), "Spirit" (SPI vs RES), "Support" (Buff/Debuff/Status/Heal)
# ==============================================================================
const MOVES_DB: Dictionary = {
	# --- BASIC / NORMAL & STRATEGY MOVES ---
	"tackle": {
		"id": "tackle", "name": "Ramming Tackle", "type": "Normal", "category": "Physical",
		"power": 30, "accuracy": 100, "max_uses": 35, "priority": 0, "high_crit": false,
		"vfx": "tackle", "desc": "A sturdy full-body charge into the target.",
	},
	"scratch": {
		"id": "scratch", "name": "Claw Scratch", "type": "Normal", "category": "Physical",
		"power": 30, "accuracy": 100, "max_uses": 35, "priority": 0, "high_crit": false,
		"vfx": "slash", "desc": "Rakes the foe with sharp little claws.",
	},
	"nibble": {
		"id": "nibble", "name": "Quick Nibble", "type": "Normal", "category": "Physical",
		"power": 40, "accuracy": 100, "max_uses": 30, "priority": 1, "high_crit": false,
		"vfx": "bite", "desc": "A swift darting snap that always strikes first.",
	},
	"quick_pounce": {
		"id": "quick_pounce", "name": "Quick Pounce", "type": "Normal", "category": "Physical",
		"power": 40, "accuracy": 100, "max_uses": 30, "priority": 1, "high_crit": false,
		"vfx": "pounce", "desc": "Lunges at blinding speed, always striking first.",
	},
	"hush_growl": {
		"id": "hush_growl", "name": "Hush Growl", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "atk", "stages": -1, "chance": 1.0},
		"vfx": "growl", "desc": "A low warning rumble that lowers the foe's Attack.",
	},
	"taunt_glare": {
		"id": "taunt_glare", "name": "Taunt Glare", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 1.0},
		"vfx": "glare", "desc": "Unnerves the foe with a piercing stare, lowering Defense.",
	},
	"guard_curl": {
		"id": "guard_curl", "name": "Guard Curl", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"vfx": "shield", "desc": "Tightens stance into a tough guard, raising Defense.",
	},
	"rally_cry": {
		"id": "rally_cry", "name": "Rally Cry", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "atk", "stages": 1, "chance": 1.0},
		"vfx": "rally", "desc": "Lets out a fierce battle cry, raising Attack.",
	},
	"swift_step": {
		"id": "swift_step", "name": "Swift Step", "type": "Flying", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "atk", "stages": 1, "chance": 1.0},
		"vfx": "haste", "desc": "Sharpens footwork to raise both Speed and Attack.",
	},
	"focus_mind": {
		"id": "focus_mind", "name": "Aether Focus", "type": "Aether", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spi", "stages": 1, "chance": 1.0},
		"vfx": "rally", "desc": "Calms the spirit to raise Spirit Attack.",
	},
	# --- EMBER (BLAZELING LINE) ---
	"ember_bite": {
		"id": "ember_bite", "name": "Ember Bite", "type": "Fire", "category": "Physical",
		"power": 36, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.15},
		"vfx": "ember_bite", "desc": "Bites with superheated fangs. May Scorch.",
	},
	"smokescreen": {
		"id": "smokescreen", "name": "Cinder Smoke", "type": "Fire", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 1.0},
		"status_effect": {"type": "Scorched", "chance": 0.25},
		"vfx": "smoke", "desc": "Blinds the foe in hot ash, lowering Defense & may Scorch.",
	},
	"ember_flare": {
		"id": "ember_flare", "name": "Ember Flare", "type": "Fire", "category": "Spirit",
		"power": 50, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.20},
		"vfx": "burst", "desc": "Launches glowing molten coals that may Scorch.",
	},
	"sear_bite": {
		"id": "sear_bite", "name": "Sear Bite", "type": "Fire", "category": "Physical",
		"power": 66, "accuracy": 98, "max_uses": 18, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.20},
		"vfx": "ember_bite", "desc": "Chomps with blazing lava jaws. May Scorch.",
	},
	"magma_rush": {
		"id": "magma_rush", "name": "Magma Rush", "type": "Fire", "category": "Physical",
		"power": 82, "accuracy": 95, "max_uses": 15, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.20},
		"vfx": "burst", "desc": "Cloaks in molten fire and charges fiercely. May Scorch.",
	},
	"caldera_burst": {
		"id": "caldera_burst", "name": "Caldera Burst", "type": "Fire", "category": "Spirit",
		"power": 98, "accuracy": 90, "max_uses": 10, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.30},
		"vfx": "eruption", "desc": "Unleashes an erupting volcanic wave of incandescent flame.",
	},
	"obsidian_guard": {
		"id": "obsidian_guard", "name": "Obsidian Guard", "type": "Fire", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "obsidian_guard", "desc": "Cools magma plating into volcanic glass, raising DEF & RES.",
	},
	"solar_supernova": {
		"id": "solar_supernova", "name": "Solar Supernova", "type": "Fire", "category": "Spirit",
		"power": 135, "accuracy": 95, "max_uses": 5, "priority": 0, "high_crit": false,
		"signature": true, "exclusive_species": "blazeling",
		"status_effect": {"type": "Scorched", "chance": 0.30},
		"vfx": "supernova", "desc": "BLAZELING Lv.50 EXCLUSIVE: Condenses its molten core into a blinding miniature sun (5 uses).",
	},
	"cinder_dash": {
		"id": "cinder_dash", "name": "Cinder Dash", "type": "Fire", "category": "Physical",
		"power": 72, "accuracy": 100, "max_uses": 15, "priority": 1, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.15},
		"vfx": "ember_dash", "desc": "Strikes FIRST in a blazing comet streak. May Scorch.",
	},
	"pyroclasm_fang": {
		"id": "pyroclasm_fang", "name": "Pyroclasm Fang", "type": "Fire", "category": "Physical",
		"power": 102, "accuracy": 95, "max_uses": 12, "priority": 0, "high_crit": true,
		"status_effect": {"type": "Scorched", "chance": 0.20},
		"vfx": "ember_bite", "desc": "Rends with white-hot volcanic fangs. High crit & may Scorch.",
	},
	"forge_overdrive": {
		"id": "forge_overdrive", "name": "Forge Overdrive", "type": "Fire", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 12, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "atk", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "overdrive", "desc": "Superheats internal magma to sharply raise ATK (+2) & SPD (+1).",
	},
	"meteor_crash": {
		"id": "meteor_crash", "name": "Meteor Crash", "type": "Fire", "category": "Physical",
		"power": 116, "accuracy": 92, "max_uses": 10, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.25},
		"vfx": "meteor", "desc": "Plummets from above like a burning meteor. May Scorch.",
	},
	"inferno_tempest": {
		"id": "inferno_tempest", "name": "Inferno Tempest", "type": "Fire", "category": "Spirit",
		"power": 122, "accuracy": 90, "max_uses": 8, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.35},
		"vfx": "inferno_vortex", "desc": "Engulfs the foe in a roaring cyclone of white flame.",
	},
	"cataclysmic_hearth": {
		"id": "cataclysmic_hearth", "name": "Cataclysmic Hearth", "type": "Fire", "category": "Physical",
		"power": 130, "accuracy": 92, "max_uses": 6, "priority": 0, "high_crit": true,
		"status_effect": {"type": "Scorched", "chance": 0.30},
		"vfx": "eruption", "desc": "Shatters the arena with seismic magma tremors. High crit.",
	},
	# --- TIDE (FINSPARK LINE) ---
	"tide_flick": {
		"id": "tide_flick", "name": "Tide Flick", "type": "Water", "category": "Spirit",
		"power": 36, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"vfx": "wave", "desc": "Flicks a brisk ribbon of creek water into the foe.",
	},
	"aqua_dart": {
		"id": "aqua_dart", "name": "Aqua Dart", "type": "Water", "category": "Spirit",
		"power": 50, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"vfx": "wave", "desc": "Fires pressurized foam jets straight at the target.",
	},
	"reef_tail": {
		"id": "reef_tail", "name": "Reef Tail", "type": "Water", "category": "Physical",
		"power": 64, "accuracy": 95, "max_uses": 20, "priority": 0, "high_crit": false,
		"vfx": "wave", "desc": "Whips the opponent with a heavy water-slick tail.",
	},
	"coral_vortex": {
		"id": "coral_vortex", "name": "Coral Vortex", "type": "Water", "category": "Spirit",
		"power": 78, "accuracy": 95, "max_uses": 16, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 0.25},
		"vfx": "vortex", "desc": "Traps the foe in a tidal gyre. May lower Speed.",
	},
	"abyssal_surge": {
		"id": "abyssal_surge", "name": "Abyssal Surge", "type": "Water", "category": "Spirit",
		"power": 96, "accuracy": 92, "max_uses": 10, "priority": 0, "high_crit": false,
		"vfx": "wave", "desc": "Summons a crushing deep-sea torrent across the arena.",
	},
	"tidal_barrier": {
		"id": "tidal_barrier", "name": "Tidal Barrier", "type": "Water", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "tide_barrier", "desc": "Weaves swirling sea-foam armor, raising DEF & RES.",
	},
	"leviathan_maelstrom": {
		"id": "leviathan_maelstrom", "name": "Leviathan Maelstrom", "type": "Water", "category": "Spirit",
		"power": 135, "accuracy": 95, "max_uses": 5, "priority": 0, "high_crit": false,
		"signature": true, "exclusive_species": "finspark",
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 0.30},
		"vfx": "maelstrom", "desc": "FINSPARK Lv.50 EXCLUSIVE: Summons a colossal abyssal maelstrom (5 uses).",
	},
	"riptide_jet": {
		"id": "riptide_jet", "name": "Riptide Jet", "type": "Water", "category": "Physical",
		"power": 72, "accuracy": 100, "max_uses": 15, "priority": 1, "high_crit": false,
		"vfx": "aqua_jet", "desc": "Strikes FIRST in a supersonic burst of river spray.",
	},
	"abyssal_jaws": {
		"id": "abyssal_jaws", "name": "Abyssal Jaws", "type": "Water", "category": "Physical",
		"power": 102, "accuracy": 95, "max_uses": 12, "priority": 0, "high_crit": true,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 0.25},
		"vfx": "abyssal_bite", "desc": "Crushes the foe with deep-sea fangs. High crit & may lower DEF.",
	},
	"deep_focus": {
		"id": "deep_focus", "name": "Deep Focus", "type": "Water", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 12, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spi", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "haste", "desc": "Channels calm abyssal currents to sharply raise SPI (+2) & SPD (+1).",
	},
	"glacier_crush": {
		"id": "glacier_crush", "name": "Glacier Crush", "type": "Frost", "category": "Physical",
		"power": 112, "accuracy": 94, "max_uses": 10, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Chilled", "chance": 0.25},
		"vfx": "frost", "desc": "Freezes ocean spray into a crushing ice ram. May Chill.",
	},
	"tsunami_roar": {
		"id": "tsunami_roar", "name": "Tsunami Roar", "type": "Water", "category": "Spirit",
		"power": 122, "accuracy": 90, "max_uses": 8, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "atk", "stages": -1, "chance": 0.25},
		"vfx": "tsunami", "desc": "Unleashes a towering ocean wall that may lower foe ATK.",
	},
	"sovereign_deluge": {
		"id": "sovereign_deluge", "name": "Sovereign Deluge", "type": "Water", "category": "Spirit",
		"power": 130, "accuracy": 92, "max_uses": 6, "priority": 0, "high_crit": true,
		"vfx": "maelstrom", "desc": "Commands a sovereign storm of crushing tidal torrents. High crit.",
	},
	# --- VERDANT (BRAMBLET LINE) ---
	"leaf_flick": {
		"id": "leaf_flick", "name": "Leaf Flick", "type": "Grass", "category": "Physical",
		"power": 36, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"vfx": "leaf", "desc": "Whips a crisp forest leaf edge across the foe.",
	},
	"briar_swipe": {
		"id": "briar_swipe", "name": "Briar Swipe", "type": "Grass", "category": "Physical",
		"power": 50, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": true,
		"vfx": "slash", "desc": "Slashes swiftly with thorny vines. High critical rate.",
	},
	"lullaby_spore": {
		"id": "lullaby_spore", "name": "Lullaby Spore", "type": "Grass", "category": "Support",
		"power": 0, "accuracy": 82, "max_uses": 15, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Drowsy", "chance": 1.0},
		"vfx": "lullaby", "desc": "Drifts calming glowing pollen that makes foes Drowsy.",
	},
	"razor_fern": {
		"id": "razor_fern", "name": "Razor Fern", "type": "Grass", "category": "Spirit",
		"power": 64, "accuracy": 95, "max_uses": 20, "priority": 0, "high_crit": true,
		"vfx": "leaf", "desc": "Hurls spinning razor-edged fern fronds. High crit rate.",
	},
	"vital_sap": {
		"id": "vital_sap", "name": "Vital Sap", "type": "Grass", "category": "Spirit",
		"power": 72, "accuracy": 100, "max_uses": 14, "priority": 0, "high_crit": false,
		"drain_fraction": 0.45,
		"vfx": "drain", "desc": "Drains forest vitality to restore 45% of damage dealt.",
	},
	"sylvan_nova": {
		"id": "sylvan_nova", "name": "Sylvan Nova", "type": "Grass", "category": "Spirit",
		"power": 98, "accuracy": 92, "max_uses": 10, "priority": 0, "high_crit": false,
		"vfx": "leaf", "desc": "Unleashes a storm of radiant emerald petals & Aether.",
	},
	"root_ward": {
		"id": "root_ward", "name": "Root Ward", "type": "Grass", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "root_ward", "desc": "Weaves living bark & mossy ward, raising DEF & RES.",
	},
	"solara_worldbloom": {
		"id": "solara_worldbloom", "name": "Solara Worldbloom", "type": "Grass", "category": "Spirit",
		"power": 130, "accuracy": 95, "max_uses": 5, "priority": 0, "high_crit": false,
		"signature": true, "exclusive_species": "bramblet",
		"drain_fraction": 0.30,
		"vfx": "worldbloom", "desc": "BRAMBLET Lv.50 EXCLUSIVE: Awakens ancient radiant spirit roots & heals 30% of damage (5 uses).",
	},
	"thorn_ambush": {
		"id": "thorn_ambush", "name": "Thorn Ambush", "type": "Grass", "category": "Physical",
		"power": 72, "accuracy": 100, "max_uses": 15, "priority": 1, "high_crit": true,
		"vfx": "thorn_barrage", "desc": "Strikes FIRST with snapping briar vines. High crit rate.",
	},
	"bramble_guillotine": {
		"id": "bramble_guillotine", "name": "Bramble Guillotine", "type": "Grass", "category": "Physical",
		"power": 104, "accuracy": 95, "max_uses": 12, "priority": 0, "high_crit": true,
		"vfx": "slash", "desc": "Carves through defenses with twin razor-vine blades. High crit.",
	},
	"verdant_bloom": {
		"id": "verdant_bloom", "name": "Verdant Bloom", "type": "Grass", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 12, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spi", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "root_ward", "desc": "Bathes in sunlit canopy vigor to sharply raise SPI (+2) & RES (+1).",
	},
	"canopy_gale": {
		"id": "canopy_gale", "name": "Canopy Gale", "type": "Grass", "category": "Spirit",
		"power": 112, "accuracy": 95, "max_uses": 10, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Toxified", "chance": 0.25},
		"vfx": "leaf", "desc": "Whips up a fierce emerald storm of razor leaves. May Toxify.",
	},
	"heartwood_leech": {
		"id": "heartwood_leech", "name": "Heartwood Leech", "type": "Grass", "category": "Spirit",
		"power": 116, "accuracy": 95, "max_uses": 8, "priority": 0, "high_crit": false,
		"drain_fraction": 0.45,
		"vfx": "drain", "desc": "Siphons deep forest vitality, restoring 45% of damage dealt.",
	},
	"elderwood_cataclysm": {
		"id": "elderwood_cataclysm", "name": "Elderwood Cataclysm", "type": "Grass", "category": "Physical",
		"power": 130, "accuracy": 92, "max_uses": 6, "priority": 0, "high_crit": true,
		"vfx": "thorn_barrage", "desc": "Summons ancient timber quakes & towering briar spears. High crit.",
	},
	# --- WILD SPECIES & SHARED LATE-GAME MOVES ---
	"quick_peck": {
		"id": "quick_peck", "name": "Quick Peck", "type": "Flying", "category": "Physical",
		"power": 30, "accuracy": 100, "max_uses": 35, "priority": 0, "high_crit": false,
		"vfx": "peck", "desc": "A darting beak strike favored by woodland birds.",
	},
	"wing_gust": {
		"id": "wing_gust", "name": "Wing Gust", "type": "Flying", "category": "Spirit",
		"power": 34, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"vfx": "gust", "desc": "Beats wings briskly to send a crisp puff of wind.",
	},
	"gale_cutter": {
		"id": "gale_cutter", "name": "Gale Cutter", "type": "Flying", "category": "Spirit",
		"power": 68, "accuracy": 98, "max_uses": 20, "priority": 0, "high_crit": true,
		"vfx": "gust", "desc": "Slices with crescent air blades. High critical rate.",
	},
	"sky_tempest": {
		"id": "sky_tempest", "name": "Sky Tempest", "type": "Flying", "category": "Spirit",
		"power": 104, "accuracy": 92, "max_uses": 10, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 0.25},
		"vfx": "gust", "desc": "Calls down a howling mountain squall that may slow foes.",
	},
	"hurricane_dive": {
		"id": "hurricane_dive", "name": "Hurricane Dive", "type": "Flying", "category": "Physical",
		"power": 120, "accuracy": 92, "max_uses": 8, "priority": 0, "high_crit": true,
		"vfx": "pounce", "desc": "Plunges from the clouds in a roaring wind-sheathed strike.",
	},
	"spore_puff": {
		"id": "spore_puff", "name": "Spore Puff", "type": "Grass", "category": "Spirit",
		"power": 34, "accuracy": 100, "max_uses": 28, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Toxified", "chance": 0.15},
		"vfx": "spore", "desc": "Scatters stinging woodland spores.",
	},
	"venom_bloom": {
		"id": "venom_bloom", "name": "Venom Bloom", "type": "Grass", "category": "Spirit",
		"power": 78, "accuracy": 96, "max_uses": 15, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Toxified", "chance": 0.30},
		"vfx": "spore", "desc": "Bursts a dense cloud of toxic meadow spores.",
	},
	"star_gleam": {
		"id": "star_gleam", "name": "Star Gleam", "type": "Aether", "category": "Spirit",
		"power": 36, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"vfx": "beam", "desc": "Emits a bright needle of resonant prism light.",
	},
	"prism_pulse": {
		"id": "prism_pulse", "name": "Prism Pulse", "type": "Aether", "category": "Spirit",
		"power": 58, "accuracy": 100, "max_uses": 22, "priority": 0, "high_crit": false,
		"vfx": "beam", "desc": "Emits a shimmering wave of pure adaptable Aether.",
	},
	"aether_lance": {
		"id": "aether_lance", "name": "Aether Lance", "type": "Aether", "category": "Spirit",
		"power": 84, "accuracy": 98, "max_uses": 15, "priority": 0, "high_crit": true,
		"vfx": "beam", "desc": "Fires a piercing lance of condensed starlight. High crit.",
	},
	"astral_barrage": {
		"id": "astral_barrage", "name": "Astral Barrage", "type": "Aether", "category": "Spirit",
		"power": 108, "accuracy": 94, "max_uses": 10, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "res", "stages": -1, "chance": 0.25},
		"vfx": "aether_nova", "desc": "Rains resonant Aether comets that may lower RES.",
	},
	"starlight_nova": {
		"id": "starlight_nova", "name": "Starlight Nova", "type": "Aether", "category": "Spirit",
		"power": 124, "accuracy": 92, "max_uses": 8, "priority": 0, "high_crit": true,
		"vfx": "aether_nova", "desc": "Detonates a dazzling ring of pure Solara starlight.",
	},
	"mud_slap": {
		"id": "mud_slap", "name": "Silt Fling", "type": "Earth", "category": "Physical",
		"power": 32, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 0.30},
		"vfx": "rock", "desc": "Flings damp riverbank silt into the target's face. May lower Speed.",
	},
	"shell_bump": {
		"id": "shell_bump", "name": "Shell Bump", "type": "Normal", "category": "Physical",
		"power": 32, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"vfx": "tackle", "desc": "Bumps the target with a sturdy glossy shell.",
	},
	"body_slam": {
		"id": "body_slam", "name": "Crushing Impact", "type": "Normal", "category": "Physical",
		"power": 78, "accuracy": 98, "max_uses": 18, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 0.25},
		"vfx": "tackle", "desc": "Crashes full weight into the foe. May lower Speed.",
	},
	"hyper_fang": {
		"id": "hyper_fang", "name": "Fierce Chomp", "type": "Normal", "category": "Physical",
		"power": 94, "accuracy": 95, "max_uses": 14, "priority": 0, "high_crit": true,
		"vfx": "bite", "desc": "Bites down with ferocious twin fangs. High crit rate.",
	},
	"seismic_stomp": {
		"id": "seismic_stomp", "name": "Seismic Stomp", "type": "Normal", "category": "Physical",
		"power": 106, "accuracy": 94, "max_uses": 10, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 0.25},
		"vfx": "rock", "desc": "Shakes the ground with a crushing stomp. May lower DEF.",
	},
	"wild_charge": {
		"id": "wild_charge", "name": "Apex Stampede", "type": "Normal", "category": "Physical",
		"power": 120, "accuracy": 92, "max_uses": 8, "priority": 0, "high_crit": true,
		"vfx": "pounce", "desc": "Charges with untamed fury at full velocity. High crit.",
	},
	"iron_shell": {
		"id": "iron_shell", "name": "Iron Shell", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 15, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "shield", "desc": "Fortifies outer plating to sharply raise DEF (+2) & RES (+1).",
	},
	# --- ORIGINAL WILDBOUND SPECIES-ACCURATE MOVES (ZERO EXTERNAL COPIES) ---
	"tail_flick": {
		"id": "tail_flick", "name": "Tail Flick", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 1.0},
		"vfx": "tail_flick", "desc": "Distracts the foe with a nimble tail flick, lowering Defense.",
	},
	"dust_kick": {
		"id": "dust_kick", "name": "Dust Kick", "type": "Earth", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "atk", "stages": -1, "chance": 1.0},
		"stat_change2": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 1.0},
		"vfx": "dust_kick", "desc": "Kicks trail grit into the foe's path, lowering ATK & SPD.",
	},
	"scurry_dash": {
		"id": "scurry_dash", "name": "Scurry Dash", "type": "Normal", "category": "Physical",
		"power": 52, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"vfx": "pounce", "desc": "Darts rapidly across the ground to strike the foe's flank.",
	},
	"gnaw_crunch": {
		"id": "gnaw_crunch", "name": "Gnaw Crunch", "type": "Normal", "category": "Physical",
		"power": 68, "accuracy": 98, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 0.25},
		"vfx": "bite", "desc": "Chews down with sturdy incisors. May lower Defense.",
	},
	"burrow_ambush": {
		"id": "burrow_ambush", "name": "Burrow Ambush", "type": "Earth", "category": "Physical",
		"power": 80, "accuracy": 100, "max_uses": 15, "priority": 1, "high_crit": false,
		"vfx": "burrow_ambush", "desc": "Tunnels quickly and erupts FIRST from beneath the foe.",
	},
	"nimble_scurry": {
		"id": "nimble_scurry", "name": "Nimble Scurry", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 15, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spd", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "atk", "stages": 1, "chance": 1.0},
		"vfx": "haste", "desc": "Limbers up into a blazing sprint, raising SPD (+2) & ATK (+1).",
	},
	"frenzy_chomp": {
		"id": "frenzy_chomp", "name": "Frenzy Chomp", "type": "Normal", "category": "Physical",
		"power": 112, "accuracy": 94, "max_uses": 10, "priority": 0, "high_crit": true,
		"vfx": "bite", "desc": "Unleashes a relentless flurry of crushing bites. High crit.",
	},
	"chirp_song": {
		"id": "chirp_song", "name": "Chirp Song", "type": "Flying", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "atk", "stages": -1, "chance": 1.0},
		"vfx": "chirp", "desc": "Trills a disarming meadow song that lowers the foe's Attack.",
	},
	"plume_puff": {
		"id": "plume_puff", "name": "Plume Puff", "type": "Flying", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "feather_fluff", "desc": "Fluffs buoyant feathers to raise Defense & Speed.",
	},
	"wind_swoop": {
		"id": "wind_swoop", "name": "Wind Swoop", "type": "Flying", "category": "Physical",
		"power": 58, "accuracy": 100, "max_uses": 22, "priority": 0, "high_crit": false,
		"vfx": "gust", "desc": "Banks sharply on a gust to rake the foe in mid-dive.",
	},
	"breeze_surge": {
		"id": "breeze_surge", "name": "Breeze Surge", "type": "Flying", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spd", "stages": 2, "chance": 1.0},
		"vfx": "haste", "desc": "Catches a brisk updraft to sharply raise Speed (+2).",
	},
	"plume_flurry": {
		"id": "plume_flurry", "name": "Plume Flurry", "type": "Flying", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 18, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "atk", "stages": -2, "chance": 1.0},
		"vfx": "feather_fluff", "desc": "Blankets the foe in swirling down, sharply lowering ATK (-2).",
	},
	"sky_plunge": {
		"id": "sky_plunge", "name": "Sky Plunge", "type": "Flying", "category": "Physical",
		"power": 96, "accuracy": 95, "max_uses": 14, "priority": 0, "high_crit": true,
		"vfx": "sky_plunge", "desc": "Drops like a falcon from high above. High critical rate.",
	},
	"updraft_focus": {
		"id": "updraft_focus", "name": "Updraft Focus", "type": "Flying", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 14, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spi", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "haste", "desc": "Centers on soaring currents to raise SPI (+2) & SPD (+1).",
	},
	"sovereign_squall": {
		"id": "sovereign_squall", "name": "Sovereign Squall", "type": "Flying", "category": "Spirit",
		"power": 126, "accuracy": 92, "max_uses": 6, "priority": 0, "high_crit": true,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 0.25},
		"vfx": "gust", "desc": "Commands a roaring highland gale. High crit & may slow foe.",
	},
	"downy_fluff": {
		"id": "downy_fluff", "name": "Downy Fluff", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"vfx": "cotton_fluff", "desc": "Puffs up soft meadow fur to cushion hits, raising Defense.",
	},
	"spring_hop": {
		"id": "spring_hop", "name": "Spring Hop", "type": "Normal", "category": "Physical",
		"power": 40, "accuracy": 100, "max_uses": 30, "priority": 1, "high_crit": false,
		"vfx": "pounce", "desc": "Springs forward with snappy hind legs, striking FIRST.",
	},
	"meadow_wink": {
		"id": "meadow_wink", "name": "Meadow Wink", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "atk", "stages": -1, "chance": 1.0},
		"vfx": "chirp", "desc": "Catches the foe off-guard with innocent charm, lowering ATK.",
	},
	"twin_thump": {
		"id": "twin_thump", "name": "Twin Thump", "type": "Normal", "category": "Physical",
		"power": 56, "accuracy": 100, "max_uses": 22, "priority": 0, "high_crit": false,
		"vfx": "tackle", "desc": "Delivers a rapid one-two hind-leg kick combo.",
	},
	"downy_cushion": {
		"id": "downy_cushion", "name": "Downy Cushion", "type": "Normal", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 18, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 2, "chance": 1.0},
		"vfx": "cotton_fluff", "desc": "Wraps in thick springy wool-fur, sharply raising DEF (+2).",
	},
	"bound_kick": {
		"id": "bound_kick", "name": "Bound Kick", "type": "Normal", "category": "Physical",
		"power": 78, "accuracy": 98, "max_uses": 16, "priority": 0, "high_crit": true,
		"vfx": "pounce", "desc": "Vaults high and drives a powerful leaping kick. High crit.",
	},
	"thump_tremor": {
		"id": "thump_tremor", "name": "Thump Tremor", "type": "Normal", "category": "Physical",
		"power": 94, "accuracy": 95, "max_uses": 12, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 0.25},
		"vfx": "rock", "desc": "Slams mighty hind feet to rattle the ground. May lower DEF.",
	},
	"meadow_blitz": {
		"id": "meadow_blitz", "name": "Meadow Blitz", "type": "Normal", "category": "Physical",
		"power": 126, "accuracy": 92, "max_uses": 6, "priority": 0, "high_crit": true,
		"vfx": "pounce", "desc": "Blurs across the field in a dazzling high-speed strike. High crit.",
	},
	"root_snare": {
		"id": "root_snare", "name": "Root Snare", "type": "Grass", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 1.0},
		"vfx": "root_snare", "desc": "Sends creeping tendrils underfoot to lower the foe's Speed.",
	},
	"puff_bump": {
		"id": "puff_bump", "name": "Puff Bump", "type": "Normal", "category": "Physical",
		"power": 28, "accuracy": 100, "max_uses": 35, "priority": 0, "high_crit": false,
		"vfx": "tackle", "desc": "Floats forward for a light, springy dandelion bump.",
	},
	"pollen_drift": {
		"id": "pollen_drift", "name": "Pollen Drift", "type": "Grass", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "atk", "stages": -1, "chance": 1.0},
		"vfx": "pollen_drift", "desc": "Scatters tickling dandelion fuzz that lowers the foe's Attack.",
	},
	"thermal_lift": {
		"id": "thermal_lift", "name": "Thermal Lift", "type": "Flying", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "haste", "desc": "Rises gracefully on warm breezes, raising Speed & Resolve.",
	},
	"slick_coat": {
		"id": "slick_coat", "name": "Slick Coat", "type": "Water", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 25, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "tide_barrier", "desc": "Coats scales in glossy creek water to boost Speed.",
	},
	"dew_trail": {
		"id": "dew_trail", "name": "Dew Trail", "type": "Water", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -2, "chance": 1.0},
		"vfx": "dew_trail", "desc": "Leaves slick glistening dew underfoot, sharply slowing foe (-2).",
	},
	"fin_slap": {
		"id": "fin_slap", "name": "Fin Slap", "type": "Normal", "category": "Physical",
		"power": 32, "accuracy": 100, "max_uses": 35, "priority": 0, "high_crit": false,
		"vfx": "wave", "desc": "Whips the foe with a brisk, splashy tail-fin slap.",
	},
	"prism_shroud": {
		"id": "prism_shroud", "name": "Prism Shroud", "type": "Aether", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "prism_shroud", "desc": "Bends crystal light around itself to raise DEF & RES.",
	},
	"refract_ward": {
		"id": "refract_ward", "name": "Refract Ward", "type": "Aether", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 16, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "res", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "prism_shroud", "desc": "Summons refracting crystal shields, raising RES (+2) & SPD (+1).",
	},
	"crystal_snap": {
		"id": "crystal_snap", "name": "Crystal Snap", "type": "Aether", "category": "Physical",
		"power": 92, "accuracy": 96, "max_uses": 14, "priority": 0, "high_crit": true,
		"vfx": "crystal_snap", "desc": "Strikes with razor-faceted prism shards. High crit rate.",
	},
	"astral_focus": {
		"id": "astral_focus", "name": "Astral Focus", "type": "Aether", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 14, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spi", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "rally", "desc": "Aligns starlight shards to sharply raise SPI (+2) & SPD (+1).",
	},
	"prismatic_finale": {
		"id": "prismatic_finale", "name": "Prismatic Finale", "type": "Aether", "category": "Spirit",
		"power": 132, "accuracy": 92, "max_uses": 6, "priority": 0, "high_crit": true,
		"vfx": "aether_nova", "desc": "Detonates a dazzling chorus of radiant crystal prisms. High crit.",
	},
	# --- STONE (PEBBLITE -> COBBLEBUG -> BOULDERBACK & EARTH EVOLUTIONS) ---
	"pebble_flick": {
		"id": "pebble_flick", "name": "Pebble Flick", "type": "Earth", "category": "Physical",
		"power": 34, "accuracy": 100, "max_uses": 32, "priority": 0, "high_crit": false,
		"vfx": "rock", "desc": "Kicks a crisp volley of smooth trail gravel at the target.",
	},
	"cobble_curl": {
		"id": "cobble_curl", "name": "Cobble Curl", "type": "Earth", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 22, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "atk", "stages": 1, "chance": 1.0},
		"vfx": "obsidian_guard", "desc": "Locks interlocking stone plates to raise DEF & ATK.",
	},
	"quartz_toss": {
		"id": "quartz_toss", "name": "Quartz Toss", "type": "Earth", "category": "Physical",
		"power": 52, "accuracy": 98, "max_uses": 24, "priority": 0, "high_crit": false,
		"vfx": "rock", "desc": "Hurls gleaming shards of jagged foothill quartz.",
	},
	"cobble_roll": {
		"id": "cobble_roll", "name": "Cobble Roll", "type": "Earth", "category": "Physical",
		"power": 68, "accuracy": 96, "max_uses": 18, "priority": 0, "high_crit": true,
		"vfx": "cobble_roll", "desc": "Curls into a heavy granite orb and bowls over the foe. High crit.",
	},
	"basalt_crash": {
		"id": "basalt_crash", "name": "Basalt Crash", "type": "Earth", "category": "Physical",
		"power": 88, "accuracy": 95, "max_uses": 14, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 0.25},
		"vfx": "rock", "desc": "Slams down with massive volcanic stone armor. May lower DEF.",
	},
	"quartz_aegis": {
		"id": "quartz_aegis", "name": "Quartz Aegis", "type": "Earth", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 15, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 2, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "obsidian_guard", "desc": "Hardens crystalline mineral seams, raising DEF (+2) & RES (+1).",
	},
	"tectonic_rift": {
		"id": "tectonic_rift", "name": "Tectonic Rift", "type": "Earth", "category": "Physical",
		"power": 112, "accuracy": 92, "max_uses": 10, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 0.25},
		"vfx": "rock", "desc": "Splits the earth beneath the foe with seismic weight. May slow.",
	},
	"monolith_crush": {
		"id": "monolith_crush", "name": "Monolith Crush", "type": "Earth", "category": "Physical",
		"power": 126, "accuracy": 90, "max_uses": 6, "priority": 0, "high_crit": true,
		"vfx": "meteor", "desc": "Brings down a titan boulder avalanche. High critical rate.",
	},
	# --- PYROFOX -> CINDERVULP -> SOLAKITSUNE SIGNATURE MOVES ---
	"cinder_wisp": {
		"id": "cinder_wisp", "name": "Cinder Wisp", "type": "Fire", "category": "Spirit",
		"power": 36, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.15},
		"vfx": "cinder_wisp", "desc": "Flicks dancing golden ember sparks from its flame tails. May Scorch.",
	},
	"foxfire_waltz": {
		"id": "foxfire_waltz", "name": "Foxfire Waltz", "type": "Fire", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spi", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "cinder_wisp", "desc": "Twirls in a ribbon of warm foxfire to raise Spirit & Speed.",
	},
	"solar_plume": {
		"id": "solar_plume", "name": "Solar Plume", "type": "Fire", "category": "Spirit",
		"power": 78, "accuracy": 96, "max_uses": 16, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.20},
		"vfx": "burst", "desc": "Sweeps blazing flame tails in a searing crescent wave. May Scorch.",
	},
	"sunburst_crown": {
		"id": "sunburst_crown", "name": "Sunburst Crown", "type": "Fire", "category": "Spirit",
		"power": 124, "accuracy": 92, "max_uses": 6, "priority": 0, "high_crit": true,
		"status_effect": {"type": "Scorched", "chance": 0.30},
		"vfx": "supernova", "desc": "Ignites a radiant ring of dawn flames over the arena. High crit.",
	},
	# --- SELECTIVE MID/HIGH-LEVEL TACTICAL MOVES (SPECIALIST LINES ONLY!) ---
	"spore_venom": {
		"id": "spore_venom", "name": "Spore Venom", "type": "Grass", "category": "Support",
		"power": 0, "accuracy": 92, "max_uses": 18, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Poisoned", "chance": 1.0, "min_turns": 3, "max_turns": 5},
		"vfx": "spore", "desc": "Drifts toxic meadow spores onto the foe, dealing steady Poison damage for 3–5 turns.",
	},
	"shard_spikes": {
		"id": "shard_spikes", "name": "Shard Spikes", "type": "Earth", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 16, "priority": 0, "high_crit": false,
		"hazard_effect": {"id": "shard_spikes", "name": "Shard Spikes", "min_turns": 3, "max_turns": 5, "tick_pct": 0.09},
		"vfx": "stone", "desc": "Scatters razor stone spikes across the foe's ground for 3–5 turns — persists even if the user faints!",
	},
	"spiked_shell": {
		"id": "spiked_shell", "name": "Spiked Shell", "type": "Earth", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 16, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"thorns_turns": 4,
		"vfx": "shield", "desc": "Hardens armor (+1 DEF) and bristles with sharp thorns for 4 turns, reflecting damage at physical attackers.",
	},
	# --- LV. 50 ELITE-EXCLUSIVE SIGNATURE MOVES (UNLOCKED ONLY BY ELITE WILDKIN!) ---
	"gilded_fang_blitz": {
		"id": "gilded_fang_blitz", "name": "Gilded Fang Blitz", "type": "Normal", "category": "Physical",
		"power": 98, "accuracy": 100, "max_uses": 6, "priority": 1, "high_crit": true,
		"elite_signature": true, "vfx": "bite",
		"desc": "ELITE Lv.50 EXCLUSIVE: A blinding priority golden-fang strike with high critical odds.",
	},
	"zephyr_sovereign": {
		"id": "zephyr_sovereign", "name": "Zephyr Sovereign", "type": "Flying", "category": "Spirit",
		"power": 104, "accuracy": 96, "max_uses": 6, "priority": 0, "high_crit": true,
		"stat_change": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"elite_signature": true, "vfx": "gale",
		"desc": "ELITE Lv.50 EXCLUSIVE: Calls down a gilded storm-crest cyclone that boosts the user's Speed.",
	},
	"starlight_vault": {
		"id": "starlight_vault", "name": "Starlight Vault", "type": "Normal", "category": "Physical",
		"power": 106, "accuracy": 98, "max_uses": 6, "priority": 1, "high_crit": true,
		"elite_signature": true, "vfx": "pounce",
		"desc": "ELITE Lv.50 EXCLUSIVE: Leaps through starlit wind in a priority meteor-kick strike.",
	},
	"solara_blossom_burst": {
		"id": "solara_blossom_burst", "name": "Solara Blossom Burst", "type": "Grass", "category": "Spirit",
		"power": 102, "accuracy": 98, "max_uses": 6, "priority": 0, "high_crit": false,
		"drain_pct": 0.30, "elite_signature": true, "vfx": "worldbloom",
		"desc": "ELITE Lv.50 EXCLUSIVE: Unleashes a radiant golden forest bloom, healing 30% of damage dealt.",
	},
	"celestial_spore_drift": {
		"id": "celestial_spore_drift", "name": "Celestial Spore Drift", "type": "Grass", "category": "Spirit",
		"power": 96, "accuracy": 96, "max_uses": 6, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Poisoned", "chance": 0.55, "min_turns": 3, "max_turns": 5},
		"elite_signature": true, "vfx": "spore",
		"desc": "ELITE Lv.50 EXCLUSIVE: Rains luminous star-spores over the arena with high Poison chance.",
	},
	"koi_ribbon_deluge": {
		"id": "koi_ribbon_deluge", "name": "Koi Ribbon Deluge", "type": "Water", "category": "Spirit",
		"power": 106, "accuracy": 96, "max_uses": 6, "priority": 0, "high_crit": true,
		"stat_change": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 0.65},
		"elite_signature": true, "vfx": "vortex",
		"desc": "ELITE Lv.50 EXCLUSIVE: Twin golden-azure water ribbons surge forth, slowing the target.",
	},
	"nautilus_sanctuary": {
		"id": "nautilus_sanctuary", "name": "Nautilus Sanctuary", "type": "Water", "category": "Spirit",
		"power": 94, "accuracy": 100, "max_uses": 6, "priority": 0, "high_crit": false,
		"drain_pct": 0.35, "stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"elite_signature": true, "vfx": "vortex",
		"desc": "ELITE Lv.50 EXCLUSIVE: Channels its crystal dew-orb to strike, heal 35% of damage & raise DEF.",
	},
	"gilded_rapids_rend": {
		"id": "gilded_rapids_rend", "name": "Gilded Rapids Rend", "type": "Water", "category": "Physical",
		"power": 108, "accuracy": 96, "max_uses": 6, "priority": 0, "high_crit": true,
		"elite_signature": true, "vfx": "slash",
		"desc": "ELITE Lv.50 EXCLUSIVE: Slices through whitewater with crowned golden fins. High critical odds.",
	},
	"amethyst_bastion_crush": {
		"id": "amethyst_bastion_crush", "name": "Amethyst Bastion Crush", "type": "Earth", "category": "Physical",
		"power": 110, "accuracy": 95, "max_uses": 6, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"elite_signature": true, "vfx": "stone",
		"desc": "ELITE Lv.50 EXCLUSIVE: Slams the foe with amethyst-studded basalt plates while fortifying Defense.",
	},
	"azure_kitsune_flare": {
		"id": "azure_kitsune_flare", "name": "Azure Solar Flare", "type": "Fire", "category": "Spirit",
		"power": 112, "accuracy": 96, "max_uses": 6, "priority": 0, "high_crit": true,
		"status_effect": {"type": "Scorched", "chance": 0.40},
		"elite_signature": true, "vfx": "supernova",
		"desc": "ELITE Lv.50 EXCLUSIVE: Unleashes a radiant wave of azure solar spirit-fire that sears and Scorches the target.",
	},
	"astral_crown_prism": {
		"id": "astral_crown_prism", "name": "Astral Crown Prism", "type": "Aether", "category": "Spirit",
		"power": 116, "accuracy": 96, "max_uses": 5, "priority": 0, "high_crit": true,
		"stat_change": {"target": "self", "stat": "spi", "stages": 1, "chance": 0.60},
		"elite_signature": true, "vfx": "aether_nova",
		"desc": "ELITE Lv.50 EXCLUSIVE: Focuses orbiting royal amethyst shards into a piercing starlight beam.",
	},
	"gilded_shadow_swipe": {
		"id": "gilded_shadow_swipe", "name": "Gilded Shadow Swipe", "type": "Normal", "category": "Physical",
		"power": 106, "accuracy": 98, "max_uses": 7, "priority": 1, "high_crit": true,
		"elite_signature": true, "vfx": "slash",
		"desc": "ELITE Lv.50 EXCLUSIVE: Strikes first in a frost-silver blur with gilded scout claws.",
	},
	"gilded_gale_barrage": {
		"id": "gilded_gale_barrage", "name": "Gilded Swarm Barrage", "type": "Bug", "category": "Spirit",
		"power": 106, "accuracy": 96, "max_uses": 7, "priority": 0, "high_crit": true,
		"stat_change": {"target": "self", "stat": "spd", "stages": 1, "chance": 0.50},
		"elite_signature": true, "vfx": "bug_swarm",
		"desc": "ELITE Lv.50 EXCLUSIVE: Unleashes a dazzling amber-gold swarm of sonic wingbeats that slices foes and boosts Speed.",
	},
	# --- BUG (BUZZNIB / CLOVERWING / AMBERHORN & FUTURE INSECT LINES) ---
	"nectar_sting": {
		"id": "nectar_sting", "name": "Nectar Sting", "type": "Bug", "category": "Physical",
		"power": 42, "accuracy": 100, "max_uses": 30, "priority": 0, "high_crit": false,
		"vfx": "sting",
		"desc": "A darting, needle-sharp stinger jab packed with meadow nectar.",
	},
	"chitin_hum": {
		"id": "chitin_hum", "name": "Chitin Hum", "type": "Bug", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 20, "priority": 0, "high_crit": false,
		"stat_change": {"target": "self", "stat": "spd", "stages": 1, "chance": 1.0},
		"vfx": "bug_swarm",
		"desc": "Vibrates wing casings at high speed, sharpening reflexes and raising Speed.",
	},
	"buzz_dart": {
		"id": "buzz_dart", "name": "Buzz Dart", "type": "Bug", "category": "Spirit",
		"power": 58, "accuracy": 98, "max_uses": 22, "priority": 1, "high_crit": false,
		"vfx": "bug_swarm",
		"desc": "Always strikes first with a zipping sonic buzz that rattles the foe.",
	},
	"pollen_burst": {
		"id": "pollen_burst", "name": "Pollen Burst", "type": "Bug", "category": "Spirit",
		"power": 68, "accuracy": 95, "max_uses": 18, "priority": 0, "high_crit": false,
		"stat_change": {"target": "foe", "stat": "spd", "stages": -1, "chance": 0.25},
		"vfx": "pollen_drift",
		"desc": "Scatters a cloud of golden meadow pollen that stings and may slow the target.",
	},
	"amber_lance": {
		"id": "amber_lance", "name": "Amber Lance", "type": "Bug", "category": "Physical",
		"power": 82, "accuracy": 95, "max_uses": 15, "priority": 0, "high_crit": true,
		"vfx": "sting",
		"desc": "Charges forward with hardened amber horns for a high-crit piercing strike.",
	},
	"swarm_tempest": {
		"id": "swarm_tempest", "name": "Swarm Tempest", "type": "Bug", "category": "Spirit",
		"power": 96, "accuracy": 92, "max_uses": 10, "priority": 0, "high_crit": false,
		"stat_change": {"target": "foe", "stat": "res", "stages": -1, "chance": 0.25},
		"vfx": "bug_swarm",
		"desc": "Whips up a deafening cyclone of buzzing wingbeats that may lower Spirit Resistance.",
	},
	"honeycomb_ward": {
		"id": "honeycomb_ward", "name": "Honeycomb Ward", "type": "Bug", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 12, "priority": 0, "high_crit": false,
		"heal_pct": 0.30,
		"stat_change": {"target": "self", "stat": "def", "stages": 1, "chance": 1.0},
		"vfx": "buff",
		"desc": "Coats chitin in soothing golden nectar, restoring 30% HP and raising Defense.",
	},
	"solara_horn_rush": {
		"id": "solara_horn_rush", "name": "Solara Horn Rush", "type": "Bug", "category": "Physical",
		"power": 114, "accuracy": 90, "max_uses": 6, "priority": 0, "high_crit": true,
		"vfx": "sting",
		"desc": "A blinding, full-speed golden beetle charge that shatters enemy guards.",
	},
	"rosewood_cinder_volley": {
		"id": "rosewood_cinder_volley", "name": "Rosewood Cinder Volley", "type": "Fire", "category": "Physical",
		"power": 108, "accuracy": 95, "max_uses": 6, "priority": 0, "high_crit": false,
		"status_effect": {"type": "Scorched", "chance": 0.35},
		"elite_signature": true, "vfx": "ember",
		"desc": "ELITE Lv.50 EXCLUSIVE: Launches a barrage of glowing rose-gold ember quills that Scorch the target.",
	},
	# --- CAVERN WILDKIN MOVES (ECHOWING, GLIMMOLE, LUMENMOTH LINES) ---
	"echo_screech": {
		"id": "echo_screech", "name": "Echo Screech", "type": "Flying", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 24, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 1.0},
		"stat_change2": {"target": "enemy", "stat": "spd", "stages": -1, "chance": 1.0},
		"vfx": "gust", "desc": "Emits a piercing cavern echolocation pulse that lowers foe DEF & SPD.",
	},
	"cavern_dive": {
		"id": "cavern_dive", "name": "Cavern Dive", "type": "Flying", "category": "Physical",
		"power": 62, "accuracy": 98, "max_uses": 20, "priority": 0, "high_crit": true,
		"vfx": "pounce", "desc": "Swoops down from dark cave rafters for a silent, high-crit wing strike.",
	},
	"nocturne_fang": {
		"id": "nocturne_fang", "name": "Nocturne Fang", "type": "Flying", "category": "Physical",
		"power": 92, "accuracy": 95, "max_uses": 14, "priority": 0, "high_crit": false,
		"drain_pct": 0.25, "vfx": "bite",
		"desc": "Strikes with shadowed dusk-wings and fangs, draining 25% of damage dealt as HP.",
	},
	"stone_horn_ram": {
		"id": "stone_horn_ram", "name": "Stone Horn Ram", "type": "Earth", "category": "Physical",
		"power": 56, "accuracy": 98, "max_uses": 22, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 0.20},
		"vfx": "rock", "desc": "Charges horn-first with rugged cavern stone to crack enemy armor. May lower DEF.",
	},
	"drill_breach": {
		"id": "drill_breach", "name": "Drill Breach", "type": "Earth", "category": "Physical",
		"power": 96, "accuracy": 94, "max_uses": 12, "priority": 0, "high_crit": true,
		"vfx": "burrow_ambush", "desc": "Spirals beneath the rock and erupts horn-first through bedrock. High crit rate.",
	},
	"lumen_powder": {
		"id": "lumen_powder", "name": "Lumen Powder", "type": "Bug", "category": "Spirit",
		"power": 52, "accuracy": 100, "max_uses": 24, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "res", "stages": -1, "chance": 0.30},
		"vfx": "pollen_drift", "desc": "Scatters bioluminescent cave-moth scales that sting and may lower Spirit Resistance.",
	},
	"radiant_veil": {
		"id": "radiant_veil", "name": "Radiant Veil", "type": "Aether", "category": "Support",
		"power": 0, "accuracy": 100, "max_uses": 16, "priority": 0, "high_crit": false,
		"heal_pct": 0.20,
		"stat_change": {"target": "self", "stat": "spi", "stages": 1, "chance": 1.0},
		"stat_change2": {"target": "self", "stat": "res", "stages": 1, "chance": 1.0},
		"vfx": "prism_shroud", "desc": "Weaves glowing cavern wing-light to restore 20% HP and raise SPI & RES.",
	},
	"solara_wingflare": {
		"id": "solara_wingflare", "name": "Solara Wingflare", "type": "Bug", "category": "Spirit",
		"power": 118, "accuracy": 92, "max_uses": 6, "priority": 0, "high_crit": true,
		"vfx": "aether_nova", "desc": "Unleashes a blinding aurora of golden cave-moth scales across the cavern. High crit.",
	},
	"gilded_echo_dive": {
		"id": "gilded_echo_dive", "name": "Gilded Echo Dive", "type": "Flying", "category": "Physical",
		"power": 108, "accuracy": 98, "max_uses": 6, "priority": 1, "high_crit": true,
		"elite_signature": true, "vfx": "gust",
		"desc": "ELITE Lv.50 EXCLUSIVE: Plunges first in a supersonic silver-gold shadow dive with high critical odds.",
	},
	"gilded_drill_quake": {
		"id": "gilded_drill_quake", "name": "Gilded Drill Quake", "type": "Earth", "category": "Physical",
		"power": 112, "accuracy": 95, "max_uses": 6, "priority": 0, "high_crit": false,
		"stat_change": {"target": "enemy", "stat": "def", "stages": -1, "chance": 0.50},
		"elite_signature": true, "vfx": "rock",
		"desc": "ELITE Lv.50 EXCLUSIVE: Shatters the cavern floor with a gilded spiral horn quake that often breaks Defense.",
	},
	"gilded_lumen_aurora": {
		"id": "gilded_lumen_aurora", "name": "Gilded Lumen Aurora", "type": "Bug", "category": "Spirit",
		"power": 110, "accuracy": 98, "max_uses": 6, "priority": 0, "high_crit": true,
		"drain_pct": 0.30,
		"stat_change": {"target": "self", "stat": "spi", "stages": 1, "chance": 0.60},
		"elite_signature": true, "vfx": "aether_nova",
		"desc": "ELITE Lv.50 EXCLUSIVE: Bathes the arena in radiant cavern starlight, healing 30% of damage dealt & raising Spirit.",
	},
}

# ==============================================================================
# WILDBOUND ORIGINAL SYSTEMS: NATURAL LEANS, BOND INSTINCTS & ELITE WILDKIN!
# ==============================================================================
const NATURAL_LEANS_DB: Dictionary = {
	"fierce":    {"id": "fierce",    "name": "Fierce",    "bonuses": {"atk": 1.08}, "summary": "+8% ATK"},
	"stalwart":  {"id": "stalwart",  "name": "Stalwart",  "bonuses": {"def": 1.08}, "summary": "+8% DEF"},
	"luminous":  {"id": "luminous",  "name": "Luminous",  "bonuses": {"spi": 1.08}, "summary": "+8% SPI"},
	"resolute":  {"id": "resolute",  "name": "Resolute",  "bonuses": {"res": 1.08}, "summary": "+8% RES"},
	"swiftfoot": {"id": "swiftfoot", "name": "Swiftfoot", "bonuses": {"spd": 1.08}, "summary": "+8% SPD"},
	"hearty":    {"id": "hearty",    "name": "Hearty",    "bonuses": {"hp":  1.08}, "summary": "+8% HP"},
	"vanguard":  {"id": "vanguard",  "name": "Vanguard",  "bonuses": {"atk": 1.04, "def": 1.04}, "summary": "+4% ATK, +4% DEF"},
	"zephyr":    {"id": "zephyr",    "name": "Zephyr",    "bonuses": {"spd": 1.04, "spi": 1.04}, "summary": "+4% SPD, +4% SPI"},
	"bastion":   {"id": "bastion",   "name": "Bastion",   "bonuses": {"hp":  1.04, "res": 1.04}, "summary": "+4% HP, +4% RES"},
}

const BOND_INSTINCTS_DB: Dictionary = {
	"crag_shell": {
		"id": "crag_shell", "name": "Crag Shell",
		"base_desc": "Reflects 1/10 HP thorn recoil at physical attackers & softens critical hits.",
		"awakened_desc": "Awakened (Bond 50+): Reflects 1/8 HP thorn recoil & further blunts crits.",
	},
	"ember_heart": {
		"id": "ember_heart", "name": "Ember Heart",
		"base_desc": "15% chance to Scorch melee attackers; +15% Fire power below 35% HP.",
		"awakened_desc": "Awakened (Bond 50+): 25% Scorch on contact & +24% Fire power below 35% HP.",
	},
	"rootbound": {
		"id": "rootbound", "name": "Rootbound",
		"base_desc": "Resists enemy stat-lowering moves & gains +15% Grass power below 35% HP.",
		"awakened_desc": "Awakened (Bond 50+): Blocks stat drops & gains +24% Grass power below 35% HP.",
	},
	"gale_stride": {
		"id": "gale_stride", "name": "Gale Stride",
		"base_desc": "Rides the wind for +20% Speed on Turn 1 of battle.",
		"awakened_desc": "Awakened (Bond 50+): +30% Speed on Turn 1 & +8% Flying move power.",
	},
	"tide_veil": {
		"id": "tide_veil", "name": "Tide Veil",
		"base_desc": "Immune to Scorch & reduces incoming Spirit damage by 12%.",
		"awakened_desc": "Awakened (Bond 50+): Immune to Scorch, -18% Spirit damage & +18% Water power low HP.",
	},
	"primal_grit": {
		"id": "primal_grit", "name": "Primal Grit",
		"base_desc": "+15% Physical ATK below 50% HP & shakes off status faster.",
		"awakened_desc": "Awakened (Bond 50+): +22% Physical ATK below 50% HP & rapid status recovery.",
	},
	"prism_aegis": {
		"id": "prism_aegis", "name": "Prism Aegis",
		"base_desc": "Refracts super-effective hits (-15% damage) & boosts Spirit power by 8%.",
		"awakened_desc": "Awakened (Bond 50+): -22% super-effective damage & +14% Spirit power.",
	},
	"hive_reflex": {
		"id": "hive_reflex", "name": "Hive Reflex",
		"base_desc": "Sharpens insect reflexes for +15% Bug move power below 40% HP & +6% crit chance.",
		"awakened_desc": "Awakened (Bond 50+): +24% Bug move power below 40% HP & +12% crit chance.",
	},
	"meadow_sprinter": {
		"id": "meadow_sprinter", "name": "Meadow Sprinter",
		"base_desc": "Nimble woodland scout instincts granting +8% Physical power & +6% crit chance.",
		"awakened_desc": "Awakened (Bond 50+): +14% Physical power & +12% crit chance.",
	},
}

const ELITE_LV50_MOVES: Dictionary = {
	"pipmouse": "gilded_fang_blitz", "burrowrat": "gilded_fang_blitz", "cragvole": "gilded_fang_blitz",
	"peepchick": "zephyr_sovereign", "fieldlark": "zephyr_sovereign", "skycrest": "zephyr_sovereign",
	"cottontuft": "starlight_vault", "bramblehare": "starlight_vault", "briarstride": "starlight_vault",
	"twigsprout": "solara_blossom_burst", "hedgebush": "solara_blossom_burst", "thornwarden": "solara_blossom_burst",
	"fluffseed": "celestial_spore_drift", "breezedown": "celestial_spore_drift", "galebloom": "celestial_spore_drift",
	"puddletad": "koi_ribbon_deluge", "creeknewt": "koi_ribbon_deluge", "streamdrake": "koi_ribbon_deluge",
	"dewsnail": "nautilus_sanctuary", "mosshell": "nautilus_sanctuary", "gladeshell": "nautilus_sanctuary",
	"nibblefin": "gilded_rapids_rend", "ripjaw": "gilded_rapids_rend", "crestfin": "gilded_rapids_rend",
	"pebblite": "amethyst_bastion_crush", "cobblebug": "amethyst_bastion_crush", "boulderback": "amethyst_bastion_crush",
	"pyrofox": "azure_kitsune_flare", "cindervulp": "azure_kitsune_flare", "solakitsune": "azure_kitsune_flare",
	"morphkin": "astral_crown_prism", "prismalix": "astral_crown_prism", "solaprism": "astral_crown_prism",
	"ringkit": "gilded_shadow_swipe", "rufftail": "gilded_shadow_swipe", "maskprowl": "gilded_shadow_swipe",
	"buzznib": "gilded_gale_barrage", "cloverwing": "gilded_gale_barrage", "amberhorn": "gilded_gale_barrage",
	"sootpip": "rosewood_cinder_volley", "emberback": "rosewood_cinder_volley", "cinderquill": "rosewood_cinder_volley",
	"echowing": "gilded_echo_dive", "duskfang": "gilded_echo_dive", "nocturnyx": "gilded_echo_dive",
	"glimmole": "gilded_drill_quake", "delvecrag": "gilded_drill_quake", "tunnellord": "gilded_drill_quake",
	"lumenmoth": "gilded_lumen_aurora", "gleamveil": "gilded_lumen_aurora", "solarmoth": "gilded_lumen_aurora",
}

const SPECIES_DB: Dictionary = {
	# ==========================================================================
	# 1-3: STARTER LINES (3 STAGES EACH: BASE -> Lv.16 -> Lv.32 + Lv.50 SIGNATURE)
	# ==========================================================================
	"bramblet": {
		"name": "Bramblet", "type": "Grass", "trait": "Rootbound", "instinct_id": "rootbound", "rarity_tier": "rare", "catch_rate": 45, "base_exp": 64,
		"stage": 1, "evolves_to": "canopyrex", "evolve_level": 30,
		"hp": 48, "atk": 58, "def": 46, "spi": 56, "res": 48, "spd": 68,
		"sprite": "res://assets/sprites/bramblet.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "guard_curl"},
			{"level": 5,  "move_id": "leaf_flick"},
			{"level": 9,  "move_id": "quick_pounce"},
			{"level": 13, "move_id": "briar_swipe"},
			{"level": 17, "move_id": "lullaby_spore"},
			{"level": 21, "move_id": "razor_fern"},
			{"level": 27, "move_id": "vital_sap"},
			{"level": 34, "move_id": "sylvan_nova"},
			{"level": 42, "move_id": "root_ward"},
			{"level": 50, "move_id": "solara_worldbloom"},
			{"level": 58, "move_id": "thorn_ambush"},
			{"level": 66, "move_id": "bramble_guillotine"},
			{"level": 74, "move_id": "verdant_bloom"},
			{"level": 82, "move_id": "canopy_gale"},
			{"level": 90, "move_id": "heartwood_leech"},
			{"level": 98, "move_id": "elderwood_cataclysm"},
		],
	},
	"canopyrex": {
		"name": "Canopyrex", "type": "Grass", "trait": "Rootbound", "instinct_id": "rootbound", "rarity_tier": "rare", "catch_rate": 45, "base_exp": 142,
		"stage": 2, "evolves_to": "verdantyr", "evolve_level": 60,
		"hp": 70, "atk": 88, "def": 62, "spi": 76, "res": 66, "spd": 96,
		"sprite": "res://assets/sprites/canopyrex.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "guard_curl"},
			{"level": 5,  "move_id": "leaf_flick"},
			{"level": 9,  "move_id": "quick_pounce"},
			{"level": 13, "move_id": "briar_swipe"},
			{"level": 16, "move_id": "razor_fern"},
			{"level": 17, "move_id": "lullaby_spore"},
			{"level": 21, "move_id": "razor_fern"},
			{"level": 27, "move_id": "vital_sap"},
			{"level": 34, "move_id": "sylvan_nova"},
			{"level": 42, "move_id": "root_ward"},
			{"level": 50, "move_id": "solara_worldbloom"},
			{"level": 58, "move_id": "thorn_ambush"},
			{"level": 66, "move_id": "bramble_guillotine"},
			{"level": 74, "move_id": "verdant_bloom"},
			{"level": 82, "move_id": "canopy_gale"},
			{"level": 90, "move_id": "heartwood_leech"},
			{"level": 98, "move_id": "elderwood_cataclysm"},
		],
	},
	"verdantyr": {
		"name": "Verdantyr", "type": "Grass", "trait": "Rootbound", "instinct_id": "rootbound", "rarity_tier": "rare", "catch_rate": 30, "base_exp": 235,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 96, "atk": 112, "def": 90, "spi": 88, "res": 82, "spd": 92,
		"sprite": "res://assets/sprites/verdantyr.png",
		"learnset": [
			{"level": 1,  "move_id": "leaf_flick"},
			{"level": 1,  "move_id": "briar_swipe"},
			{"level": 21, "move_id": "razor_fern"},
			{"level": 27, "move_id": "vital_sap"},
			{"level": 32, "move_id": "sylvan_nova"},
			{"level": 42, "move_id": "root_ward"},
			{"level": 50, "move_id": "solara_worldbloom"},
			{"level": 58, "move_id": "thorn_ambush"},
			{"level": 66, "move_id": "bramble_guillotine"},
			{"level": 74, "move_id": "verdant_bloom"},
			{"level": 82, "move_id": "canopy_gale"},
			{"level": 90, "move_id": "heartwood_leech"},
			{"level": 98, "move_id": "elderwood_cataclysm"},
		],
	},
	"blazeling": {
		"name": "Blazeling", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "rare", "catch_rate": 45, "base_exp": 64,
		"stage": 1, "evolves_to": "scorchrex", "evolve_level": 30,
		"hp": 54, "atk": 60, "def": 52, "spi": 50, "res": 46, "spd": 50,
		"sprite": "res://assets/sprites/blazeling.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "hush_growl"},
			{"level": 5,  "move_id": "ember_bite"},
			{"level": 9,  "move_id": "smokescreen"},
			{"level": 13, "move_id": "ember_flare"},
			{"level": 17, "move_id": "rally_cry"},
			{"level": 21, "move_id": "sear_bite"},
			{"level": 27, "move_id": "magma_rush"},
			{"level": 34, "move_id": "caldera_burst"},
			{"level": 42, "move_id": "obsidian_guard"},
			{"level": 50, "move_id": "solar_supernova"},
			{"level": 58, "move_id": "cinder_dash"},
			{"level": 66, "move_id": "pyroclasm_fang"},
			{"level": 74, "move_id": "forge_overdrive"},
			{"level": 82, "move_id": "meteor_crash"},
			{"level": 90, "move_id": "inferno_tempest"},
			{"level": 98, "move_id": "cataclysmic_hearth"},
		],
	},
	"scorchrex": {
		"name": "Scorchrex", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "rare", "catch_rate": 45, "base_exp": 142,
		"stage": 2, "evolves_to": "infernarch", "evolve_level": 60,
		"hp": 78, "atk": 92, "def": 80, "spi": 64, "res": 62, "spd": 66,
		"sprite": "res://assets/sprites/scorchrex.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "hush_growl"},
			{"level": 5,  "move_id": "ember_bite"},
			{"level": 9,  "move_id": "smokescreen"},
			{"level": 13, "move_id": "ember_flare"},
			{"level": 16, "move_id": "sear_bite"},
			{"level": 17, "move_id": "rally_cry"},
			{"level": 21, "move_id": "sear_bite"},
			{"level": 27, "move_id": "magma_rush"},
			{"level": 34, "move_id": "caldera_burst"},
			{"level": 42, "move_id": "obsidian_guard"},
			{"level": 50, "move_id": "solar_supernova"},
			{"level": 58, "move_id": "cinder_dash"},
			{"level": 66, "move_id": "pyroclasm_fang"},
			{"level": 74, "move_id": "forge_overdrive"},
			{"level": 82, "move_id": "meteor_crash"},
			{"level": 90, "move_id": "inferno_tempest"},
			{"level": 98, "move_id": "cataclysmic_hearth"},
		],
	},
	"infernarch": {
		"name": "Infernarch", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "rare", "catch_rate": 30, "base_exp": 235,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 102, "atk": 118, "def": 110, "spi": 80, "res": 76, "spd": 70,
		"sprite": "res://assets/sprites/infernarch.png",
		"learnset": [
			{"level": 1,  "move_id": "ember_bite"},
			{"level": 1,  "move_id": "ember_flare"},
			{"level": 21, "move_id": "sear_bite"},
			{"level": 27, "move_id": "magma_rush"},
			{"level": 32, "move_id": "caldera_burst"},
			{"level": 42, "move_id": "obsidian_guard"},
			{"level": 50, "move_id": "solar_supernova"},
			{"level": 58, "move_id": "cinder_dash"},
			{"level": 66, "move_id": "pyroclasm_fang"},
			{"level": 74, "move_id": "forge_overdrive"},
			{"level": 82, "move_id": "meteor_crash"},
			{"level": 90, "move_id": "inferno_tempest"},
			{"level": 98, "move_id": "cataclysmic_hearth"},
		],
	},
	"finspark": {
		"name": "Finspark", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "rare", "catch_rate": 45, "base_exp": 64,
		"stage": 1, "evolves_to": "surgefang", "evolve_level": 30,
		"hp": 52, "atk": 58, "def": 48, "spi": 50, "res": 46, "spd": 62,
		"sprite": "res://assets/sprites/finspark.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "taunt_glare"},
			{"level": 5,  "move_id": "tide_flick"},
			{"level": 9,  "move_id": "nibble"},
			{"level": 13, "move_id": "aqua_dart"},
			{"level": 17, "move_id": "swift_step"},
			{"level": 21, "move_id": "reef_tail"},
			{"level": 27, "move_id": "coral_vortex"},
			{"level": 34, "move_id": "abyssal_surge"},
			{"level": 42, "move_id": "tidal_barrier"},
			{"level": 50, "move_id": "leviathan_maelstrom"},
			{"level": 58, "move_id": "riptide_jet"},
			{"level": 66, "move_id": "abyssal_jaws"},
			{"level": 74, "move_id": "deep_focus"},
			{"level": 82, "move_id": "glacier_crush"},
			{"level": 90, "move_id": "tsunami_roar"},
			{"level": 98, "move_id": "sovereign_deluge"},
		],
	},
	"surgefang": {
		"name": "Surgefang", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "rare", "catch_rate": 45, "base_exp": 142,
		"stage": 2, "evolves_to": "abyssaltusk", "evolve_level": 60,
		"hp": 74, "atk": 90, "def": 70, "spi": 66, "res": 62, "spd": 90,
		"sprite": "res://assets/sprites/surgefang.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "taunt_glare"},
			{"level": 5,  "move_id": "tide_flick"},
			{"level": 9,  "move_id": "nibble"},
			{"level": 13, "move_id": "aqua_dart"},
			{"level": 16, "move_id": "reef_tail"},
			{"level": 17, "move_id": "swift_step"},
			{"level": 21, "move_id": "reef_tail"},
			{"level": 27, "move_id": "coral_vortex"},
			{"level": 34, "move_id": "abyssal_surge"},
			{"level": 42, "move_id": "tidal_barrier"},
			{"level": 50, "move_id": "leviathan_maelstrom"},
			{"level": 58, "move_id": "riptide_jet"},
			{"level": 66, "move_id": "abyssal_jaws"},
			{"level": 74, "move_id": "deep_focus"},
			{"level": 82, "move_id": "glacier_crush"},
			{"level": 90, "move_id": "tsunami_roar"},
			{"level": 98, "move_id": "sovereign_deluge"},
		],
	},
	"abyssaltusk": {
		"name": "Abyssaltusk", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "rare", "catch_rate": 30, "base_exp": 235,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 96, "atk": 114, "def": 88, "spi": 80, "res": 76, "spd": 104,
		"sprite": "res://assets/sprites/abyssaltusk.png",
		"learnset": [
			{"level": 1,  "move_id": "tide_flick"},
			{"level": 1,  "move_id": "aqua_dart"},
			{"level": 21, "move_id": "reef_tail"},
			{"level": 27, "move_id": "coral_vortex"},
			{"level": 32, "move_id": "abyssal_surge"},
			{"level": 42, "move_id": "tidal_barrier"},
			{"level": 50, "move_id": "leviathan_maelstrom"},
			{"level": 58, "move_id": "riptide_jet"},
			{"level": 66, "move_id": "abyssal_jaws"},
			{"level": 74, "move_id": "deep_focus"},
			{"level": 82, "move_id": "glacier_crush"},
			{"level": 90, "move_id": "tsunami_roar"},
			{"level": 98, "move_id": "sovereign_deluge"},
		],
	},

	# ==========================================================================
	# 4: PIPMOUSE -> BURROWRAT (Lv.12) -> CRAGVOLE (Lv.28)
	# ==========================================================================
	"pipmouse": {
		"name": "Pipmouse", "type": "Normal", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 255, "base_exp": 38,
		"stage": 1, "evolves_to": "burrowrat", "evolve_level": 22,
		"hp": 34, "atk": 28, "def": 26, "spi": 22, "res": 24, "spd": 42,
		"sprite": "res://assets/sprites/pipmouse.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "tail_flick"},
			{"level": 2,  "move_id": "nibble"},
			{"level": 6,  "move_id": "dust_kick"},
			{"level": 11, "move_id": "scurry_dash"},
			{"level": 17, "move_id": "swift_step"},
			{"level": 24, "move_id": "gnaw_crunch"},
			{"level": 32, "move_id": "rally_cry"},
			{"level": 41, "move_id": "hyper_fang"},
			{"level": 50, "move_id": "burrow_ambush"},
			{"level": 58, "move_id": "nimble_scurry"},
			{"level": 68, "move_id": "body_slam"},
			{"level": 78, "move_id": "frenzy_chomp"},
			{"level": 90, "move_id": "wild_charge"},
		],
	},
	"burrowrat": {
		"name": "Burrowrat", "type": "Normal", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 140, "base_exp": 118,
		"stage": 2, "evolves_to": "cragvole", "evolve_level": 50,
		"hp": 54, "atk": 58, "def": 50, "spi": 32, "res": 42, "spd": 66,
		"sprite": "res://assets/sprites/burrowrat.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "tail_flick"},
			{"level": 2,  "move_id": "nibble"},
			{"level": 6,  "move_id": "dust_kick"},
			{"level": 11, "move_id": "scurry_dash"},
			{"level": 12, "move_id": "pebble_flick"},
			{"level": 17, "move_id": "swift_step"},
			{"level": 24, "move_id": "gnaw_crunch"},
			{"level": 32, "move_id": "rally_cry"},
			{"level": 41, "move_id": "hyper_fang"},
			{"level": 50, "move_id": "burrow_ambush"},
			{"level": 58, "move_id": "nimble_scurry"},
			{"level": 68, "move_id": "body_slam"},
			{"level": 78, "move_id": "frenzy_chomp"},
			{"level": 90, "move_id": "wild_charge"},
		],
	},
	"cragvole": {
		"name": "Cragvole", "type": "Earth", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 65, "base_exp": 185,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 80, "atk": 88, "def": 78, "spi": 44, "res": 62, "spd": 84,
		"sprite": "res://assets/sprites/cragvole.png",
		"learnset": [
			{"level": 1,  "move_id": "scurry_dash"},
			{"level": 1,  "move_id": "gnaw_crunch"},
			{"level": 28, "move_id": "basalt_crash"},
			{"level": 32, "move_id": "rally_cry"},
			{"level": 41, "move_id": "hyper_fang"},
			{"level": 50, "move_id": "burrow_ambush"},
			{"level": 58, "move_id": "nimble_scurry"},
			{"level": 68, "move_id": "tectonic_rift"},
			{"level": 78, "move_id": "frenzy_chomp"},
			{"level": 90, "move_id": "wild_charge"},
		],
	},

	# ==========================================================================
	# 5: PEEPCHICK -> FIELDLARK (Lv.12) -> SKYCREST (Lv.28)
	# ==========================================================================
	"peepchick": {
		"name": "Peepchick", "type": "Flying", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 255, "base_exp": 38,
		"stage": 1, "evolves_to": "fieldlark", "evolve_level": 22,
		"hp": 34, "atk": 30, "def": 26, "spi": 26, "res": 26, "spd": 42,
		"sprite": "res://assets/sprites/peepchick.png",
		"learnset": [
			{"level": 1,  "move_id": "quick_peck"},
			{"level": 1,  "move_id": "chirp_song"},
			{"level": 2,  "move_id": "wing_gust"},
			{"level": 6,  "move_id": "plume_puff"},
			{"level": 11, "move_id": "quick_pounce"},
			{"level": 17, "move_id": "wind_swoop"},
			{"level": 24, "move_id": "breeze_surge"},
			{"level": 32, "move_id": "gale_cutter"},
			{"level": 41, "move_id": "plume_flurry"},
			{"level": 50, "move_id": "sky_plunge"},
			{"level": 58, "move_id": "sky_tempest"},
			{"level": 68, "move_id": "updraft_focus"},
			{"level": 78, "move_id": "hurricane_dive"},
			{"level": 90, "move_id": "sovereign_squall"},
		],
	},
	"fieldlark": {
		"name": "Fieldlark", "type": "Flying", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 135, "base_exp": 118,
		"stage": 2, "evolves_to": "skycrest", "evolve_level": 50,
		"hp": 54, "atk": 58, "def": 46, "spi": 44, "res": 46, "spd": 70,
		"sprite": "res://assets/sprites/fieldlark.png",
		"learnset": [
			{"level": 1,  "move_id": "quick_peck"},
			{"level": 1,  "move_id": "chirp_song"},
			{"level": 2,  "move_id": "wing_gust"},
			{"level": 6,  "move_id": "plume_puff"},
			{"level": 11, "move_id": "quick_pounce"},
			{"level": 12, "move_id": "wind_swoop"},
			{"level": 24, "move_id": "breeze_surge"},
			{"level": 32, "move_id": "gale_cutter"},
			{"level": 41, "move_id": "plume_flurry"},
			{"level": 50, "move_id": "sky_plunge"},
			{"level": 58, "move_id": "sky_tempest"},
			{"level": 68, "move_id": "updraft_focus"},
			{"level": 78, "move_id": "hurricane_dive"},
			{"level": 90, "move_id": "sovereign_squall"},
		],
	},
	"skycrest": {
		"name": "Skycrest", "type": "Flying", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 60, "base_exp": 190,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 74, "atk": 84, "def": 64, "spi": 74, "res": 64, "spd": 94,
		"sprite": "res://assets/sprites/skycrest.png",
		"learnset": [
			{"level": 1,  "move_id": "wing_gust"},
			{"level": 1,  "move_id": "wind_swoop"},
			{"level": 28, "move_id": "gale_cutter"},
			{"level": 41, "move_id": "plume_flurry"},
			{"level": 50, "move_id": "sky_plunge"},
			{"level": 58, "move_id": "sky_tempest"},
			{"level": 68, "move_id": "updraft_focus"},
			{"level": 78, "move_id": "hurricane_dive"},
			{"level": 90, "move_id": "sovereign_squall"},
		],
	},

	# ==========================================================================
	# 6: COTTONTUFT -> BRAMBLEHARE (Lv.14) -> BRIARSTRIDE (Lv.30)
	# ==========================================================================
	"cottontuft": {
		"name": "Cottontuft", "type": "Normal", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 255, "base_exp": 40,
		"stage": 1, "evolves_to": "bramblehare", "evolve_level": 26,
		"hp": 38, "atk": 26, "def": 28, "spi": 24, "res": 30, "spd": 44,
		"sprite": "res://assets/sprites/cottontuft.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "downy_fluff"},
			{"level": 3,  "move_id": "spring_hop"},
			{"level": 7,  "move_id": "meadow_wink"},
			{"level": 12, "move_id": "twin_thump"},
			{"level": 18, "move_id": "swift_step"},
			{"level": 25, "move_id": "downy_cushion"},
			{"level": 33, "move_id": "bound_kick"},
			{"level": 42, "move_id": "body_slam"},
			{"level": 51, "move_id": "thump_tremor"},
			{"level": 60, "move_id": "nimble_scurry"},
			{"level": 70, "move_id": "seismic_stomp"},
			{"level": 80, "move_id": "wild_charge"},
			{"level": 92, "move_id": "meadow_blitz"},
		],
	},
	"bramblehare": {
		"name": "Bramblehare", "type": "Normal", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 130, "base_exp": 120,
		"stage": 2, "evolves_to": "briarstride", "evolve_level": 54,
		"hp": 56, "atk": 58, "def": 48, "spi": 38, "res": 48, "spd": 74,
		"sprite": "res://assets/sprites/bramblehare.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "downy_fluff"},
			{"level": 3,  "move_id": "spring_hop"},
			{"level": 7,  "move_id": "meadow_wink"},
			{"level": 12, "move_id": "twin_thump"},
			{"level": 14, "move_id": "swift_step"},
			{"level": 25, "move_id": "downy_cushion"},
			{"level": 33, "move_id": "bound_kick"},
			{"level": 42, "move_id": "body_slam"},
			{"level": 51, "move_id": "thump_tremor"},
			{"level": 60, "move_id": "nimble_scurry"},
			{"level": 70, "move_id": "seismic_stomp"},
			{"level": 80, "move_id": "wild_charge"},
			{"level": 92, "move_id": "meadow_blitz"},
		],
	},
	"briarstride": {
		"name": "Briarstride", "type": "Normal", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 60, "base_exp": 192,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 80, "atk": 86, "def": 68, "spi": 52, "res": 72, "spd": 100,
		"sprite": "res://assets/sprites/briarstride.png",
		"learnset": [
			{"level": 1,  "move_id": "spring_hop"},
			{"level": 1,  "move_id": "twin_thump"},
			{"level": 30, "move_id": "bound_kick"},
			{"level": 42, "move_id": "body_slam"},
			{"level": 51, "move_id": "thump_tremor"},
			{"level": 60, "move_id": "nimble_scurry"},
			{"level": 70, "move_id": "seismic_stomp"},
			{"level": 80, "move_id": "wild_charge"},
			{"level": 92, "move_id": "meadow_blitz"},
		],
	},

	# ==========================================================================
	# 7: TWIGSPROUT -> HEDGEBUSH (Lv.12) -> THORNWARDEN (Lv.28)
	# ==========================================================================
	"twigsprout": {
		"name": "Twigsprout", "type": "Grass", "trait": "Rootbound", "instinct_id": "rootbound", "rarity_tier": "common", "catch_rate": 255, "base_exp": 38,
		"stage": 1, "evolves_to": "hedgebush", "evolve_level": 24,
		"hp": 38, "atk": 26, "def": 30, "spi": 30, "res": 30, "spd": 26,
		"sprite": "res://assets/sprites/twigsprout.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "guard_curl"},
			{"level": 2,  "move_id": "leaf_flick"},
			{"level": 7,  "move_id": "root_snare"},
			{"level": 12, "move_id": "spore_puff"},
			{"level": 18, "move_id": "briar_swipe"},
			{"level": 26, "move_id": "vital_sap"},
			{"level": 34, "move_id": "venom_bloom"},
			{"level": 44, "move_id": "root_ward"},
			{"level": 54, "move_id": "sylvan_nova"},
			{"level": 64, "move_id": "verdant_bloom"},
			{"level": 74, "move_id": "canopy_gale"},
			{"level": 84, "move_id": "heartwood_leech"},
			{"level": 94, "move_id": "elderwood_cataclysm"},
		],
	},
	"hedgebush": {
		"name": "Hedgebush", "type": "Grass", "trait": "Rootbound", "instinct_id": "rootbound", "rarity_tier": "common", "catch_rate": 135, "base_exp": 118,
		"stage": 2, "evolves_to": "thornwarden", "evolve_level": 52,
		"hp": 60, "atk": 48, "def": 60, "spi": 52, "res": 54, "spd": 42,
		"sprite": "res://assets/sprites/hedgebush.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "guard_curl"},
			{"level": 2,  "move_id": "leaf_flick"},
			{"level": 7,  "move_id": "root_snare"},
			{"level": 12, "move_id": "briar_swipe"},
			{"level": 18, "move_id": "spore_puff"},
			{"level": 26, "move_id": "vital_sap"},
			{"level": 34, "move_id": "venom_bloom"},
			{"level": 44, "move_id": "root_ward"},
			{"level": 54, "move_id": "sylvan_nova"},
			{"level": 64, "move_id": "verdant_bloom"},
			{"level": 74, "move_id": "canopy_gale"},
			{"level": 84, "move_id": "heartwood_leech"},
			{"level": 94, "move_id": "elderwood_cataclysm"},
		],
	},
	"thornwarden": {
		"name": "Thornwarden", "type": "Grass", "trait": "Rootbound", "instinct_id": "rootbound", "rarity_tier": "common", "catch_rate": 60, "base_exp": 190,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 88, "atk": 74, "def": 86, "spi": 74, "res": 76, "spd": 54,
		"sprite": "res://assets/sprites/thornwarden.png",
		"learnset": [
			{"level": 1,  "move_id": "briar_swipe"},
			{"level": 1,  "move_id": "vital_sap"},
			{"level": 28, "move_id": "bramble_guillotine"},
			{"level": 34, "move_id": "venom_bloom"},
			{"level": 44, "move_id": "root_ward"},
			{"level": 54, "move_id": "sylvan_nova"},
			{"level": 64, "move_id": "verdant_bloom"},
			{"level": 74, "move_id": "canopy_gale"},
			{"level": 84, "move_id": "heartwood_leech"},
			{"level": 94, "move_id": "elderwood_cataclysm"},
		],
	},

	# ==========================================================================
	# 8: FLUFFSEED -> BREEZEDOWN (Lv.13) -> GALEBLOOM (Lv.29)
	# ==========================================================================
	"fluffseed": {
		"name": "Fluffseed", "type": "Grass", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 255, "base_exp": 38,
		"stage": 1, "evolves_to": "breezedown", "evolve_level": 25,
		"hp": 36, "atk": 22, "def": 26, "spi": 30, "res": 34, "spd": 38,
		"sprite": "res://assets/sprites/fluffseed.png",
		"learnset": [
			{"level": 1,  "move_id": "puff_bump"},
			{"level": 1,  "move_id": "pollen_drift"},
			{"level": 2,  "move_id": "spore_puff"},
			{"level": 6,  "move_id": "wing_gust"},
			{"level": 11, "move_id": "lullaby_spore"},
			{"level": 18, "move_id": "razor_fern"},
			{"level": 26, "move_id": "thermal_lift"},
			{"level": 34, "move_id": "gale_cutter"},
			{"level": 42, "move_id": "spore_venom"},
			{"level": 48, "move_id": "venom_bloom"},
			{"level": 56, "move_id": "sylvan_nova"},
			{"level": 66, "move_id": "sky_tempest"},
			{"level": 76, "move_id": "canopy_gale"},
			{"level": 88, "move_id": "heartwood_leech"},
		],
	},
	"breezedown": {
		"name": "Breezedown", "type": "Grass", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 135, "base_exp": 120,
		"stage": 2, "evolves_to": "galebloom", "evolve_level": 53,
		"hp": 56, "atk": 38, "def": 46, "spi": 58, "res": 60, "spd": 62,
		"sprite": "res://assets/sprites/breezedown.png",
		"learnset": [
			{"level": 1,  "move_id": "puff_bump"},
			{"level": 1,  "move_id": "pollen_drift"},
			{"level": 2,  "move_id": "spore_puff"},
			{"level": 6,  "move_id": "wing_gust"},
			{"level": 11, "move_id": "lullaby_spore"},
			{"level": 13, "move_id": "razor_fern"},
			{"level": 26, "move_id": "thermal_lift"},
			{"level": 34, "move_id": "gale_cutter"},
			{"level": 42, "move_id": "spore_venom"},
			{"level": 48, "move_id": "venom_bloom"},
			{"level": 56, "move_id": "sylvan_nova"},
			{"level": 66, "move_id": "sky_tempest"},
			{"level": 76, "move_id": "canopy_gale"},
			{"level": 88, "move_id": "heartwood_leech"},
		],
	},
	"galebloom": {
		"name": "Galebloom", "type": "Grass", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 60, "base_exp": 192,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 76, "atk": 54, "def": 64, "spi": 86, "res": 88, "spd": 88,
		"sprite": "res://assets/sprites/galebloom.png",
		"learnset": [
			{"level": 1,  "move_id": "razor_fern"},
			{"level": 1,  "move_id": "lullaby_spore"},
			{"level": 29, "move_id": "gale_cutter"},
			{"level": 42, "move_id": "spore_venom"},
			{"level": 48, "move_id": "venom_bloom"},
			{"level": 56, "move_id": "sylvan_nova"},
			{"level": 66, "move_id": "sky_tempest"},
			{"level": 76, "move_id": "canopy_gale"},
			{"level": 88, "move_id": "heartwood_leech"},
		],
	},

	# ==========================================================================
	# 9: PUDDLETAD -> CREEKNEWT (Lv.12) -> STREAMDRAKE (Lv.28)
	# ==========================================================================
	"puddletad": {
		"name": "Puddletad", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "common", "catch_rate": 255, "base_exp": 38,
		"stage": 1, "evolves_to": "creeknewt", "evolve_level": 24,
		"hp": 36, "atk": 26, "def": 26, "spi": 30, "res": 28, "spd": 38,
		"sprite": "res://assets/sprites/puddletad.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "slick_coat"},
			{"level": 2,  "move_id": "tide_flick"},
			{"level": 6,  "move_id": "mud_slap"},
			{"level": 12, "move_id": "aqua_dart"},
			{"level": 19, "move_id": "reef_tail"},
			{"level": 27, "move_id": "coral_vortex"},
			{"level": 36, "move_id": "tidal_barrier"},
			{"level": 46, "move_id": "riptide_jet"},
			{"level": 56, "move_id": "abyssal_surge"},
			{"level": 68, "move_id": "deep_focus"},
			{"level": 80, "move_id": "tsunami_roar"},
			{"level": 92, "move_id": "sovereign_deluge"},
		],
	},
	"creeknewt": {
		"name": "Creeknewt", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "common", "catch_rate": 135, "base_exp": 120,
		"stage": 2, "evolves_to": "streamdrake", "evolve_level": 52,
		"hp": 56, "atk": 50, "def": 48, "spi": 56, "res": 52, "spd": 58,
		"sprite": "res://assets/sprites/creeknewt.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "slick_coat"},
			{"level": 2,  "move_id": "tide_flick"},
			{"level": 6,  "move_id": "mud_slap"},
			{"level": 12, "move_id": "aqua_dart"},
			{"level": 19, "move_id": "reef_tail"},
			{"level": 27, "move_id": "coral_vortex"},
			{"level": 36, "move_id": "tidal_barrier"},
			{"level": 46, "move_id": "riptide_jet"},
			{"level": 56, "move_id": "abyssal_surge"},
			{"level": 68, "move_id": "deep_focus"},
			{"level": 80, "move_id": "tsunami_roar"},
			{"level": 92, "move_id": "sovereign_deluge"},
		],
	},
	"streamdrake": {
		"name": "Streamdrake", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "common", "catch_rate": 60, "base_exp": 192,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 80, "atk": 72, "def": 68, "spi": 84, "res": 76, "spd": 80,
		"sprite": "res://assets/sprites/streamdrake.png",
		"learnset": [
			{"level": 1,  "move_id": "aqua_dart"},
			{"level": 1,  "move_id": "reef_tail"},
			{"level": 28, "move_id": "coral_vortex"},
			{"level": 36, "move_id": "tidal_barrier"},
			{"level": 46, "move_id": "riptide_jet"},
			{"level": 56, "move_id": "abyssal_surge"},
			{"level": 68, "move_id": "deep_focus"},
			{"level": 80, "move_id": "tsunami_roar"},
			{"level": 92, "move_id": "sovereign_deluge"},
		],
	},

	# ==========================================================================
	# 10: DEWSNAIL -> MOSSHELL (Lv.13) -> GLADESHELL (Lv.29)
	# ==========================================================================
	"dewsnail": {
		"name": "Dewsnail", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "common", "catch_rate": 255, "base_exp": 38,
		"stage": 1, "evolves_to": "mosshell", "evolve_level": 26,
		"hp": 42, "atk": 24, "def": 38, "spi": 28, "res": 34, "spd": 18,
		"sprite": "res://assets/sprites/dewsnail.png",
		"learnset": [
			{"level": 1,  "move_id": "shell_bump"},
			{"level": 1,  "move_id": "guard_curl"},
			{"level": 2,  "move_id": "tide_flick"},
			{"level": 7,  "move_id": "dew_trail"},
			{"level": 13, "move_id": "aqua_dart"},
			{"level": 20, "move_id": "tidal_barrier"},
			{"level": 28, "move_id": "body_slam"},
			{"level": 37, "move_id": "coral_vortex"},
			{"level": 46, "move_id": "iron_shell"},
			{"level": 56, "move_id": "abyssal_surge"},
			{"level": 68, "move_id": "glacier_crush"},
			{"level": 80, "move_id": "tsunami_roar"},
			{"level": 92, "move_id": "sovereign_deluge"},
		],
	},
	"mosshell": {
		"name": "Mosshell", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "common", "catch_rate": 130, "base_exp": 120,
		"stage": 2, "evolves_to": "gladeshell", "evolve_level": 54,
		"hp": 66, "atk": 44, "def": 68, "spi": 56, "res": 62, "spd": 28,
		"sprite": "res://assets/sprites/mosshell.png",
		"learnset": [
			{"level": 1,  "move_id": "shell_bump"},
			{"level": 1,  "move_id": "guard_curl"},
			{"level": 2,  "move_id": "tide_flick"},
			{"level": 7,  "move_id": "dew_trail"},
			{"level": 13, "move_id": "aqua_dart"},
			{"level": 20, "move_id": "tidal_barrier"},
			{"level": 28, "move_id": "body_slam"},
			{"level": 37, "move_id": "coral_vortex"},
			{"level": 46, "move_id": "iron_shell"},
			{"level": 56, "move_id": "abyssal_surge"},
			{"level": 68, "move_id": "glacier_crush"},
			{"level": 80, "move_id": "tsunami_roar"},
			{"level": 92, "move_id": "sovereign_deluge"},
		],
	},
	"gladeshell": {
		"name": "Gladeshell", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "common", "catch_rate": 58, "base_exp": 195,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 96, "atk": 58, "def": 96, "spi": 82, "res": 90, "spd": 40,
		"sprite": "res://assets/sprites/gladeshell.png",
		"learnset": [
			{"level": 1,  "move_id": "aqua_dart"},
			{"level": 1,  "move_id": "tidal_barrier"},
			{"level": 29, "move_id": "vital_sap"},
			{"level": 37, "move_id": "coral_vortex"},
			{"level": 46, "move_id": "iron_shell"},
			{"level": 56, "move_id": "abyssal_surge"},
			{"level": 68, "move_id": "glacier_crush"},
			{"level": 80, "move_id": "tsunami_roar"},
			{"level": 92, "move_id": "sovereign_deluge"},
		],
	},

	# ==========================================================================
	# 11: NIBBLEFIN -> RIPJAW (Lv.14) -> CRESTFIN (Lv.30) [FISHING ONLY!]
	# ==========================================================================
	"nibblefin": {
		"name": "Nibblefin", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "uncommon", "catch_rate": 220, "base_exp": 56,
		"stage": 1, "evolves_to": "ripjaw", "evolve_level": 28,
		"hp": 42, "atk": 48, "def": 36, "spi": 38, "res": 34, "spd": 50,
		"sprite": "res://assets/sprites/nibblefin.png",
		"learnset": [
			{"level": 1,  "move_id": "fin_slap"},
			{"level": 1,  "move_id": "taunt_glare"},
			{"level": 2,  "move_id": "nibble"},
			{"level": 4,  "move_id": "tide_flick"},
			{"level": 10, "move_id": "aqua_dart"},
			{"level": 17, "move_id": "swift_step"},
			{"level": 24, "move_id": "reef_tail"},
			{"level": 33, "move_id": "coral_vortex"},
			{"level": 43, "move_id": "riptide_jet"},
			{"level": 54, "move_id": "abyssal_jaws"},
			{"level": 66, "move_id": "glacier_crush"},
			{"level": 78, "move_id": "tsunami_roar"},
			{"level": 90, "move_id": "sovereign_deluge"},
		],
	},
	"ripjaw": {
		"name": "Ripjaw", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "uncommon", "catch_rate": 85, "base_exp": 146,
		"stage": 2, "evolves_to": "crestfin", "evolve_level": 56,
		"hp": 64, "atk": 82, "def": 54, "spi": 58, "res": 50, "spd": 70,
		"sprite": "res://assets/sprites/ripjaw.png",
		"learnset": [
			{"level": 1,  "move_id": "fin_slap"},
			{"level": 1,  "move_id": "nibble"},
			{"level": 4,  "move_id": "tide_flick"},
			{"level": 10, "move_id": "aqua_dart"},
			{"level": 14, "move_id": "reef_tail"},
			{"level": 17, "move_id": "swift_step"},
			{"level": 33, "move_id": "coral_vortex"},
			{"level": 43, "move_id": "riptide_jet"},
			{"level": 54, "move_id": "abyssal_jaws"},
			{"level": 66, "move_id": "glacier_crush"},
			{"level": 78, "move_id": "tsunami_roar"},
			{"level": 90, "move_id": "sovereign_deluge"},
		],
	},
	"crestfin": {
		"name": "Crestfin", "type": "Water", "trait": "Tide Veil", "instinct_id": "tide_veil", "rarity_tier": "uncommon", "catch_rate": 45, "base_exp": 212,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 84, "atk": 106, "def": 72, "spi": 76, "res": 66, "spd": 100,
		"sprite": "res://assets/sprites/crestfin.png",
		"learnset": [
			{"level": 1,  "move_id": "reef_tail"},
			{"level": 1,  "move_id": "aqua_dart"},
			{"level": 30, "move_id": "riptide_jet"},
			{"level": 33, "move_id": "coral_vortex"},
			{"level": 54, "move_id": "abyssal_jaws"},
			{"level": 66, "move_id": "glacier_crush"},
			{"level": 78, "move_id": "tsunami_roar"},
			{"level": 90, "move_id": "sovereign_deluge"},
		],
	},

	# ==========================================================================
	# 12: PEBBLITE -> COBBLEBUG (Lv.28) -> BOULDERBACK (Lv.58) [ULTRA-RARE 1/300 TANK!]
	# ==========================================================================
	"pebblite": {
		"name": "Pebblite", "type": "Earth", "trait": "Crag Shell", "instinct_id": "crag_shell", "rarity_tier": "ultra_rare", "catch_rate": 90, "base_exp": 68,
		"stage": 1, "evolves_to": "cobblebug", "evolve_level": 28,
		"hp": 52, "atk": 44, "def": 66, "spi": 26, "res": 44, "spd": 28,
		"sprite": "res://assets/sprites/pebblite.png",
		"learnset": [
			{"level": 1,  "move_id": "shell_bump"},
			{"level": 1,  "move_id": "guard_curl"},
			{"level": 2,  "move_id": "pebble_flick"},
			{"level": 6,  "move_id": "dust_kick"},
			{"level": 11, "move_id": "cobble_curl"},
			{"level": 16, "move_id": "quartz_toss"},
			{"level": 23, "move_id": "cobble_roll"},
			{"level": 32, "move_id": "basalt_crash"},
			{"level": 44, "move_id": "shard_spikes"},
			{"level": 48, "move_id": "spiked_shell"},
			{"level": 54, "move_id": "burrow_ambush"},
			{"level": 62, "move_id": "seismic_stomp"},
			{"level": 74, "move_id": "tectonic_rift"},
			{"level": 86, "move_id": "iron_shell"},
			{"level": 94, "move_id": "monolith_crush"},
		],
	},
	"cobblebug": {
		"name": "Cobblebug", "type": "Earth", "trait": "Crag Shell", "instinct_id": "crag_shell", "rarity_tier": "ultra_rare", "catch_rate": 55, "base_exp": 158,
		"stage": 2, "evolves_to": "boulderback", "evolve_level": 58,
		"hp": 82, "atk": 78, "def": 106, "spi": 40, "res": 68, "spd": 42,
		"sprite": "res://assets/sprites/cobblebug.png",
		"learnset": [
			{"level": 1,  "move_id": "shell_bump"},
			{"level": 1,  "move_id": "guard_curl"},
			{"level": 2,  "move_id": "pebble_flick"},
			{"level": 6,  "move_id": "dust_kick"},
			{"level": 11, "move_id": "cobble_curl"},
			{"level": 14, "move_id": "quartz_toss"},
			{"level": 23, "move_id": "cobble_roll"},
			{"level": 32, "move_id": "basalt_crash"},
			{"level": 44, "move_id": "shard_spikes"},
			{"level": 48, "move_id": "spiked_shell"},
			{"level": 54, "move_id": "burrow_ambush"},
			{"level": 62, "move_id": "seismic_stomp"},
			{"level": 74, "move_id": "tectonic_rift"},
			{"level": 86, "move_id": "iron_shell"},
			{"level": 94, "move_id": "monolith_crush"},
		],
	},
	"boulderback": {
		"name": "Boulderback", "type": "Earth", "trait": "Crag Shell", "instinct_id": "crag_shell", "rarity_tier": "ultra_rare", "catch_rate": 28, "base_exp": 244,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 112, "atk": 106, "def": 136, "spi": 52, "res": 94, "spd": 52,
		"sprite": "res://assets/sprites/boulderback.png",
		"learnset": [
			{"level": 1,  "move_id": "quartz_toss"},
			{"level": 1,  "move_id": "cobble_roll"},
			{"level": 30, "move_id": "basalt_crash"},
			{"level": 44, "move_id": "shard_spikes"},
			{"level": 48, "move_id": "spiked_shell"},
			{"level": 54, "move_id": "burrow_ambush"},
			{"level": 62, "move_id": "seismic_stomp"},
			{"level": 74, "move_id": "tectonic_rift"},
			{"level": 86, "move_id": "iron_shell"},
			{"level": 94, "move_id": "monolith_crush"},
		],
	},

	# ==========================================================================
	# 13: PYROFOX -> CINDERVULP (Lv.32) -> SOLAMANE (Lv.62) [RARER ROUTE CATCH!]
	# ==========================================================================
	"pyrofox": {
		"name": "Pyrofox", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "rare", "catch_rate": 120, "base_exp": 66,
		"stage": 1, "evolves_to": "cindervulp", "evolve_level": 32,
		"hp": 42, "atk": 44, "def": 36, "spi": 50, "res": 42, "spd": 56,
		"sprite": "res://assets/sprites/pyrofox.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "tail_flick"},
			{"level": 2,  "move_id": "cinder_wisp"},
			{"level": 7,  "move_id": "quick_pounce"},
			{"level": 12, "move_id": "foxfire_waltz"},
			{"level": 17, "move_id": "ember_flare"},
			{"level": 24, "move_id": "sear_bite"},
			{"level": 32, "move_id": "solar_plume"},
			{"level": 42, "move_id": "cinder_dash"},
			{"level": 52, "move_id": "caldera_burst"},
			{"level": 62, "move_id": "astral_focus"},
			{"level": 74, "move_id": "inferno_tempest"},
			{"level": 86, "move_id": "starlight_nova"},
			{"level": 94, "move_id": "sunburst_crown"},
		],
	},
	"cindervulp": {
		"name": "Cindervulp", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "rare", "catch_rate": 65, "base_exp": 152,
		"stage": 2, "evolves_to": "solakitsune", "evolve_level": 62,
		"hp": 62, "atk": 72, "def": 56, "spi": 84, "res": 64, "spd": 72,
		"sprite": "res://assets/sprites/cindervulp.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "tail_flick"},
			{"level": 2,  "move_id": "cinder_wisp"},
			{"level": 7,  "move_id": "quick_pounce"},
			{"level": 12, "move_id": "foxfire_waltz"},
			{"level": 16, "move_id": "ember_flare"},
			{"level": 24, "move_id": "sear_bite"},
			{"level": 32, "move_id": "solar_plume"},
			{"level": 42, "move_id": "cinder_dash"},
			{"level": 52, "move_id": "caldera_burst"},
			{"level": 62, "move_id": "astral_focus"},
			{"level": 74, "move_id": "inferno_tempest"},
			{"level": 86, "move_id": "starlight_nova"},
			{"level": 94, "move_id": "sunburst_crown"},
		],
	},
	"solakitsune": {
		"name": "Solamane", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "rare", "catch_rate": 30, "base_exp": 232,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 80, "atk": 86, "def": 70, "spi": 112, "res": 88, "spd": 108,
		"sprite": "res://assets/sprites/solakitsune.png",
		"learnset": [
			{"level": 1,  "move_id": "ember_flare"},
			{"level": 1,  "move_id": "foxfire_waltz"},
			{"level": 32, "move_id": "solar_plume"},
			{"level": 42, "move_id": "cinder_dash"},
			{"level": 52, "move_id": "caldera_burst"},
			{"level": 62, "move_id": "astral_focus"},
			{"level": 74, "move_id": "inferno_tempest"},
			{"level": 86, "move_id": "starlight_nova"},
			{"level": 94, "move_id": "sunburst_crown"},
		],
	},

	# ==========================================================================
	# 14: MORPHKIN -> PRISMALIX (Lv.16) -> SOLAPRISM (Lv.32) [RARE AETHER CATCH!]
	# ==========================================================================
	"morphkin": {
		"name": "Morphkin", "type": "Aether", "trait": "Prism Aegis", "instinct_id": "prism_aegis", "rarity_tier": "ultra_rare", "catch_rate": 85, "base_exp": 78,
		"stage": 1, "evolves_to": "prismalix", "evolve_level": 34,
		"hp": 46, "atk": 42, "def": 42, "spi": 50, "res": 48, "spd": 48,
		"sprite": "res://assets/sprites/morphkin.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "focus_mind"},
			{"level": 3,  "move_id": "star_gleam"},
			{"level": 8,  "move_id": "prism_shroud"},
			{"level": 14, "move_id": "prism_pulse"},
			{"level": 21, "move_id": "swift_step"},
			{"level": 28, "move_id": "aether_lance"},
			{"level": 38, "move_id": "refract_ward"},
			{"level": 48, "move_id": "crystal_snap"},
			{"level": 58, "move_id": "astral_barrage"},
			{"level": 70, "move_id": "astral_focus"},
			{"level": 82, "move_id": "starlight_nova"},
			{"level": 94, "move_id": "prismatic_finale"},
		],
	},
	"prismalix": {
		"name": "Prismalix", "type": "Aether", "trait": "Prism Aegis", "instinct_id": "prism_aegis", "rarity_tier": "ultra_rare", "catch_rate": 55, "base_exp": 164,
		"stage": 2, "evolves_to": "solaprism", "evolve_level": 64,
		"hp": 72, "atk": 66, "def": 66, "spi": 86, "res": 78, "spd": 76,
		"sprite": "res://assets/sprites/prismalix.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "focus_mind"},
			{"level": 3,  "move_id": "star_gleam"},
			{"level": 8,  "move_id": "prism_shroud"},
			{"level": 14, "move_id": "prism_pulse"},
			{"level": 16, "move_id": "prism_shroud"},
			{"level": 21, "move_id": "swift_step"},
			{"level": 28, "move_id": "aether_lance"},
			{"level": 38, "move_id": "refract_ward"},
			{"level": 48, "move_id": "crystal_snap"},
			{"level": 58, "move_id": "astral_barrage"},
			{"level": 70, "move_id": "astral_focus"},
			{"level": 82, "move_id": "starlight_nova"},
			{"level": 94, "move_id": "prismatic_finale"},
		],
	},
	"solaprism": {
		"name": "Solaprism", "type": "Aether", "trait": "Prism Aegis", "instinct_id": "prism_aegis", "rarity_tier": "ultra_rare", "catch_rate": 30, "base_exp": 250,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 96, "atk": 90, "def": 88, "spi": 120, "res": 110, "spd": 108,
		"sprite": "res://assets/sprites/solaprism.png",
		"learnset": [
			{"level": 1,  "move_id": "prism_pulse"},
			{"level": 1,  "move_id": "aether_lance"},
			{"level": 32, "move_id": "crystal_snap"},
			{"level": 38, "move_id": "refract_ward"},
			{"level": 58, "move_id": "astral_barrage"},
			{"level": 70, "move_id": "astral_focus"},
			{"level": 82, "move_id": "starlight_nova"},
			{"level": 94, "move_id": "prismatic_finale"},
		],
	},
	# ==========================================================================
	# 15: RINGKIT -> RUFFTAIL (Lv.18) -> MASKPROWL (Lv.38) [COMMON WOODLAND SCOUT]
	# ==========================================================================
	"ringkit": {
		"name": "Ringkit", "type": "Normal", "trait": "Meadow Sprinter", "instinct_id": "meadow_sprinter", "rarity_tier": "common", "catch_rate": 240, "base_exp": 40,
		"stage": 1, "evolves_to": "rufftail", "evolve_level": 18,
		"hp": 36, "atk": 40, "def": 30, "spi": 28, "res": 32, "spd": 48,
		"sprite": "res://assets/sprites/ringkit.png",
		"learnset": [
			{"level": 1,  "move_id": "scratch"},
			{"level": 1,  "move_id": "tail_flick"},
			{"level": 5,  "move_id": "quick_pounce"},
			{"level": 10, "move_id": "scurry_dash"},
			{"level": 16, "move_id": "swift_step"},
			{"level": 24, "move_id": "gnaw_crunch"},
			{"level": 36, "move_id": "body_slam"},
			{"level": 52, "move_id": "wild_charge"},
		],
	},
	"rufftail": {
		"name": "Rufftail", "type": "Normal", "trait": "Meadow Sprinter", "instinct_id": "meadow_sprinter", "rarity_tier": "common", "catch_rate": 135, "base_exp": 112,
		"stage": 2, "evolves_to": "maskprowl", "evolve_level": 38,
		"hp": 56, "atk": 62, "def": 48, "spi": 44, "res": 48, "spd": 74,
		"sprite": "res://assets/sprites/rufftail.png",
		"learnset": [
			{"level": 1,  "move_id": "scratch"},
			{"level": 1,  "move_id": "quick_pounce"},
			{"level": 10, "move_id": "scurry_dash"},
			{"level": 16, "move_id": "swift_step"},
			{"level": 24, "move_id": "gnaw_crunch"},
			{"level": 36, "move_id": "body_slam"},
			{"level": 52, "move_id": "wild_charge"},
		],
	},
	"maskprowl": {
		"name": "Maskprowl", "type": "Normal", "trait": "Meadow Sprinter", "instinct_id": "meadow_sprinter", "rarity_tier": "common", "catch_rate": 65, "base_exp": 182,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 76, "atk": 84, "def": 66, "spi": 62, "res": 66, "spd": 102,
		"sprite": "res://assets/sprites/maskprowl.png",
		"learnset": [
			{"level": 1,  "move_id": "quick_pounce"},
			{"level": 1,  "move_id": "gnaw_crunch"},
			{"level": 36, "move_id": "body_slam"},
			{"level": 52, "move_id": "wild_charge"},
		],
	},
	# ==========================================================================
	# 16: BUZZNIB -> CLOVERWING (Lv.16) -> AMBERHORN (Lv.36) [COMMON BUG INSECT]
	# ==========================================================================
	"buzznib": {
		"name": "Buzznib", "type": "Bug", "trait": "Hive Reflex", "instinct_id": "hive_reflex", "rarity_tier": "common", "catch_rate": 245, "base_exp": 38,
		"stage": 1, "evolves_to": "cloverwing", "evolve_level": 16,
		"hp": 34, "atk": 36, "def": 34, "spi": 38, "res": 32, "spd": 42,
		"sprite": "res://assets/sprites/buzznib.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "nectar_sting"},
			{"level": 6,  "move_id": "chitin_hum"},
			{"level": 12, "move_id": "buzz_dart"},
			{"level": 18, "move_id": "pollen_burst"},
			{"level": 26, "move_id": "amber_lance"},
			{"level": 38, "move_id": "swarm_tempest"},
			{"level": 48, "move_id": "honeycomb_ward"},
			{"level": 62, "move_id": "solara_horn_rush"},
		],
	},
	"cloverwing": {
		"name": "Cloverwing", "type": "Bug", "trait": "Hive Reflex", "instinct_id": "hive_reflex", "rarity_tier": "common", "catch_rate": 140, "base_exp": 108,
		"stage": 2, "evolves_to": "amberhorn", "evolve_level": 36,
		"hp": 52, "atk": 56, "def": 50, "spi": 58, "res": 48, "spd": 64,
		"sprite": "res://assets/sprites/cloverwing.png",
		"learnset": [
			{"level": 1,  "move_id": "nectar_sting"},
			{"level": 1,  "move_id": "buzz_dart"},
			{"level": 18, "move_id": "pollen_burst"},
			{"level": 26, "move_id": "amber_lance"},
			{"level": 38, "move_id": "swarm_tempest"},
			{"level": 48, "move_id": "honeycomb_ward"},
			{"level": 62, "move_id": "solara_horn_rush"},
		],
	},
	"amberhorn": {
		"name": "Amberhorn", "type": "Bug", "trait": "Hive Reflex", "instinct_id": "hive_reflex", "rarity_tier": "common", "catch_rate": 65, "base_exp": 178,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 70, "atk": 78, "def": 68, "spi": 80, "res": 66, "spd": 86,
		"sprite": "res://assets/sprites/amberhorn.png",
		"learnset": [
			{"level": 1,  "move_id": "buzz_dart"},
			{"level": 1,  "move_id": "amber_lance"},
			{"level": 38, "move_id": "swarm_tempest"},
			{"level": 48, "move_id": "honeycomb_ward"},
			{"level": 62, "move_id": "solara_horn_rush"},
		],
	},
	# ==========================================================================
	# 17: SOOTPIP -> EMBERBACK (Lv.18) -> CINDERQUILL (Lv.38) [COMMON EMBER CRITTER]
	# ==========================================================================
	"sootpip": {
		"name": "Sootpip", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "common", "catch_rate": 235, "base_exp": 40,
		"stage": 1, "evolves_to": "emberback", "evolve_level": 18,
		"hp": 38, "atk": 38, "def": 38, "spi": 36, "res": 32, "spd": 32,
		"sprite": "res://assets/sprites/sootpip.png",
		"learnset": [
			{"level": 1,  "move_id": "tackle"},
			{"level": 1,  "move_id": "cinder_wisp"},
			{"level": 6,  "move_id": "guard_curl"},
			{"level": 12, "move_id": "ember_flare"},
			{"level": 22, "move_id": "cinder_dash"},
			{"level": 34, "move_id": "caldera_burst"},
			{"level": 50, "move_id": "inferno_tempest"},
		],
	},
	"emberback": {
		"name": "Emberback", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "common", "catch_rate": 135, "base_exp": 112,
		"stage": 2, "evolves_to": "cinderquill", "evolve_level": 38,
		"hp": 58, "atk": 58, "def": 58, "spi": 56, "res": 50, "spd": 50,
		"sprite": "res://assets/sprites/emberback.png",
		"learnset": [
			{"level": 1,  "move_id": "cinder_wisp"},
			{"level": 1,  "move_id": "ember_flare"},
			{"level": 22, "move_id": "cinder_dash"},
			{"level": 34, "move_id": "caldera_burst"},
			{"level": 50, "move_id": "inferno_tempest"},
		],
	},
	"cinderquill": {
		"name": "Cinderquill", "type": "Fire", "trait": "Ember Heart", "instinct_id": "ember_heart", "rarity_tier": "common", "catch_rate": 65, "base_exp": 180,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 78, "atk": 78, "def": 78, "spi": 76, "res": 68, "spd": 68,
		"sprite": "res://assets/sprites/cinderquill.png",
		"learnset": [
			{"level": 1,  "move_id": "ember_flare"},
			{"level": 1,  "move_id": "cinder_dash"},
			{"level": 34, "move_id": "caldera_burst"},
			{"level": 50, "move_id": "inferno_tempest"},
		],
	},
	# ==========================================================================
	# 18: ECHOWING -> DUSKFANG (Lv.18) -> NOCTURNYX (Lv.38) [CAVERN BAT LINE]
	# ==========================================================================
	"echowing": {
		"name": "Echowing", "type": "Flying", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 220, "base_exp": 44,
		"stage": 1, "evolves_to": "duskfang", "evolve_level": 18,
		"hp": 42, "atk": 46, "def": 36, "spi": 40, "res": 38, "spd": 64,
		"sprite": "res://assets/sprites/echowing.png",
		"learnset": [
			{"level": 1,  "move_id": "scratch"},
			{"level": 1,  "move_id": "echo_screech"},
			{"level": 4,  "move_id": "wing_gust"},
			{"level": 8,  "move_id": "swift_step"},
			{"level": 13, "move_id": "cavern_dive"},
			{"level": 20, "move_id": "gale_cutter"},
			{"level": 28, "move_id": "thermal_lift"},
			{"level": 36, "move_id": "nocturne_fang"},
			{"level": 46, "move_id": "hyper_fang"},
			{"level": 58, "move_id": "sky_tempest"},
			{"level": 74, "move_id": "hurricane_dive"},
			{"level": 90, "move_id": "wild_charge"},
		],
	},
	"duskfang": {
		"name": "Duskfang", "type": "Flying", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 120, "base_exp": 118,
		"stage": 2, "evolves_to": "nocturnyx", "evolve_level": 38,
		"hp": 64, "atk": 72, "def": 54, "spi": 60, "res": 56, "spd": 90,
		"sprite": "res://assets/sprites/duskfang.png",
		"learnset": [
			{"level": 1,  "move_id": "echo_screech"},
			{"level": 1,  "move_id": "cavern_dive"},
			{"level": 20, "move_id": "gale_cutter"},
			{"level": 28, "move_id": "thermal_lift"},
			{"level": 36, "move_id": "nocturne_fang"},
			{"level": 46, "move_id": "hyper_fang"},
			{"level": 58, "move_id": "sky_tempest"},
			{"level": 74, "move_id": "hurricane_dive"},
			{"level": 90, "move_id": "wild_charge"},
		],
	},
	"nocturnyx": {
		"name": "Nocturnyx", "type": "Flying", "trait": "Gale Stride", "instinct_id": "gale_stride", "rarity_tier": "common", "catch_rate": 55, "base_exp": 212,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 88, "atk": 98, "def": 72, "spi": 82, "res": 76, "spd": 114,
		"sprite": "res://assets/sprites/nocturnyx.png",
		"learnset": [
			{"level": 1,  "move_id": "cavern_dive"},
			{"level": 1,  "move_id": "gale_cutter"},
			{"level": 36, "move_id": "nocturne_fang"},
			{"level": 46, "move_id": "hyper_fang"},
			{"level": 58, "move_id": "sky_tempest"},
			{"level": 74, "move_id": "hurricane_dive"},
			{"level": 90, "move_id": "wild_charge"},
		],
	},
	# ==========================================================================
	# 19: GLIMMOLE -> DELVECRAG (Lv.18) -> TUNNELLORD (Lv.38) [CAVERN MOLE LINE]
	# ==========================================================================
	"glimmole": {
		"name": "Glimmole", "type": "Earth", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 215, "base_exp": 46,
		"stage": 1, "evolves_to": "delvecrag", "evolve_level": 18,
		"hp": 52, "atk": 54, "def": 52, "spi": 28, "res": 36, "spd": 40,
		"sprite": "res://assets/sprites/glimmole.png",
		"learnset": [
			{"level": 1,  "move_id": "scratch"},
			{"level": 1,  "move_id": "dust_kick"},
			{"level": 4,  "move_id": "pebble_flick"},
			{"level": 8,  "move_id": "cobble_curl"},
			{"level": 13, "move_id": "stone_horn_ram"},
			{"level": 20, "move_id": "quartz_toss"},
			{"level": 28, "move_id": "burrow_ambush"},
			{"level": 36, "move_id": "basalt_crash"},
			{"level": 46, "move_id": "drill_breach"},
			{"level": 58, "move_id": "shard_spikes"},
			{"level": 72, "move_id": "tectonic_rift"},
			{"level": 88, "move_id": "monolith_crush"},
		],
	},
	"delvecrag": {
		"name": "Delvecrag", "type": "Earth", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 115, "base_exp": 124,
		"stage": 2, "evolves_to": "tunnellord", "evolve_level": 38,
		"hp": 78, "atk": 82, "def": 78, "spi": 42, "res": 54, "spd": 56,
		"sprite": "res://assets/sprites/delvecrag.png",
		"learnset": [
			{"level": 1,  "move_id": "pebble_flick"},
			{"level": 1,  "move_id": "stone_horn_ram"},
			{"level": 20, "move_id": "quartz_toss"},
			{"level": 28, "move_id": "burrow_ambush"},
			{"level": 36, "move_id": "basalt_crash"},
			{"level": 46, "move_id": "drill_breach"},
			{"level": 58, "move_id": "shard_spikes"},
			{"level": 72, "move_id": "tectonic_rift"},
			{"level": 88, "move_id": "monolith_crush"},
		],
	},
	"tunnellord": {
		"name": "Tunnellord", "type": "Earth", "trait": "Primal Grit", "instinct_id": "primal_grit", "rarity_tier": "common", "catch_rate": 55, "base_exp": 220,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 106, "atk": 112, "def": 104, "spi": 56, "res": 74, "spd": 70,
		"sprite": "res://assets/sprites/tunnellord.png",
		"learnset": [
			{"level": 1,  "move_id": "stone_horn_ram"},
			{"level": 1,  "move_id": "burrow_ambush"},
			{"level": 36, "move_id": "basalt_crash"},
			{"level": 46, "move_id": "drill_breach"},
			{"level": 58, "move_id": "shard_spikes"},
			{"level": 72, "move_id": "tectonic_rift"},
			{"level": 88, "move_id": "monolith_crush"},
		],
	},
	# ==========================================================================
	# 20: LUMENMOTH -> GLEAMVEIL (Lv.18) -> SOLARMOTH (Lv.38) [RARE CAVERN MOTH!]
	# ==========================================================================
	"lumenmoth": {
		"name": "Lumenmoth", "type": "Bug", "trait": "Prism Aegis", "instinct_id": "prism_aegis", "rarity_tier": "rare", "catch_rate": 120, "base_exp": 58,
		"stage": 1, "evolves_to": "gleamveil", "evolve_level": 18,
		"hp": 46, "atk": 32, "def": 40, "spi": 58, "res": 56, "spd": 52,
		"sprite": "res://assets/sprites/lumenmoth.png",
		"learnset": [
			{"level": 1,  "move_id": "star_gleam"},
			{"level": 1,  "move_id": "chitin_hum"},
			{"level": 5,  "move_id": "lumen_powder"},
			{"level": 10, "move_id": "buzz_dart"},
			{"level": 15, "move_id": "prism_pulse"},
			{"level": 22, "move_id": "pollen_burst"},
			{"level": 30, "move_id": "radiant_veil"},
			{"level": 38, "move_id": "aether_lance"},
			{"level": 48, "move_id": "swarm_tempest"},
			{"level": 60, "move_id": "astral_focus"},
			{"level": 72, "move_id": "solara_wingflare"},
			{"level": 86, "move_id": "starlight_nova"},
		],
	},
	"gleamveil": {
		"name": "Gleamveil", "type": "Bug", "trait": "Prism Aegis", "instinct_id": "prism_aegis", "rarity_tier": "rare", "catch_rate": 70, "base_exp": 142,
		"stage": 2, "evolves_to": "solarmoth", "evolve_level": 38,
		"hp": 70, "atk": 46, "def": 60, "spi": 86, "res": 84, "spd": 76,
		"sprite": "res://assets/sprites/gleamveil.png",
		"learnset": [
			{"level": 1,  "move_id": "lumen_powder"},
			{"level": 1,  "move_id": "prism_pulse"},
			{"level": 22, "move_id": "pollen_burst"},
			{"level": 30, "move_id": "radiant_veil"},
			{"level": 38, "move_id": "aether_lance"},
			{"level": 48, "move_id": "swarm_tempest"},
			{"level": 60, "move_id": "astral_focus"},
			{"level": 72, "move_id": "solara_wingflare"},
			{"level": 86, "move_id": "starlight_nova"},
		],
	},
	"solarmoth": {
		"name": "Solarmoth", "type": "Bug", "trait": "Prism Aegis", "instinct_id": "prism_aegis", "rarity_tier": "rare", "catch_rate": 35, "base_exp": 236,
		"stage": 3, "evolves_to": "", "evolve_level": 0,
		"hp": 94, "atk": 62, "def": 80, "spi": 116, "res": 112, "spd": 98,
		"sprite": "res://assets/sprites/solarmoth.png",
		"learnset": [
			{"level": 1,  "move_id": "pollen_burst"},
			{"level": 1,  "move_id": "radiant_veil"},
			{"level": 38, "move_id": "aether_lance"},
			{"level": 48, "move_id": "swarm_tempest"},
			{"level": 60, "move_id": "astral_focus"},
			{"level": 72, "move_id": "solara_wingflare"},
			{"level": 86, "move_id": "starlight_nova"},
		],
	},
	# ==========================================================================
	# ANCIENT SHRINE GUARDIAN: RUNESTAG [SOLARA WAYSTONE SENTINEL]
	# ==========================================================================
	"runestag": {
		"name": "Runestag", "type": "Aether", "trait": "Prism Aegis", "instinct_id": "prism_aegis", "rarity_tier": "ultra_rare", "catch_rate": 35, "base_exp": 165,
		"stage": 1, "evolves_to": "", "evolve_level": 0,
		"hp": 68, "atk": 56, "def": 62, "spi": 68, "res": 64, "spd": 60,
		"sprite": "res://assets/sprites/runestag.png",
		"learnset": [
			{"level": 1,  "move_id": "prism_pulse"},
			{"level": 1,  "move_id": "root_ward"},
			{"level": 5,  "move_id": "quartz_toss"},
			{"level": 8,  "move_id": "aether_lance"},
			{"level": 12, "move_id": "vital_sap"},
			{"level": 20, "move_id": "crystal_snap"},
			{"level": 28, "move_id": "refract_ward"},
		],
	},
}

const FISHING_ROD_TIERS: Array[Dictionary] = [
	{"id": "reed_rod", "name": "Reed Fishing Rod", "tier": 1, "min_level": 1, "price": 0, "bite_bonus": 0.000, "reel_speed": 1.00, "high_tier_boost": 0.00, "trophy_bonus": 0.000, "accent": Color(0.68, 0.56, 0.34)},
	{"id": "bamboo_rod", "name": "Bamboo River Rod", "tier": 2, "min_level": 5, "price": 130, "bite_bonus": 0.009, "reel_speed": 1.05, "high_tier_boost": 0.22, "trophy_bonus": 0.008, "accent": Color(0.55, 0.78, 0.36)},
	{"id": "ashwood_rod", "name": "Ashwood Creek Rod", "tier": 3, "min_level": 10, "price": 280, "bite_bonus": 0.018, "reel_speed": 1.10, "high_tier_boost": 0.45, "trophy_bonus": 0.016, "accent": Color(0.76, 0.62, 0.44)},
	{"id": "willow_rod", "name": "Willow Angler Rod", "tier": 4, "min_level": 15, "price": 520, "bite_bonus": 0.027, "reel_speed": 1.15, "high_tier_boost": 0.72, "trophy_bonus": 0.025, "accent": Color(0.24, 0.80, 0.54)},
	{"id": "cedar_rod", "name": "Cedar Cast Rod", "tier": 5, "min_level": 20, "price": 840, "bite_bonus": 0.036, "reel_speed": 1.20, "high_tier_boost": 1.00, "trophy_bonus": 0.034, "accent": Color(0.80, 0.46, 0.26)},
	{"id": "riverbone_rod", "name": "Riverbone Rod", "tier": 6, "min_level": 25, "price": 1300, "bite_bonus": 0.045, "reel_speed": 1.25, "high_tier_boost": 1.32, "trophy_bonus": 0.044, "accent": Color(0.86, 0.84, 0.74)},
	{"id": "coppertip_rod", "name": "Copper-Tipped Rod", "tier": 7, "min_level": 30, "price": 1900, "bite_bonus": 0.055, "reel_speed": 1.30, "high_tier_boost": 1.65, "trophy_bonus": 0.054, "accent": Color(0.88, 0.54, 0.30)},
	{"id": "silverstream_rod", "name": "Silverstream Rod", "tier": 8, "min_level": 35, "price": 2700, "bite_bonus": 0.065, "reel_speed": 1.34, "high_tier_boost": 2.00, "trophy_bonus": 0.065, "accent": Color(0.42, 0.72, 0.98)},
	{"id": "ironwood_rod", "name": "Ironwood Caster", "tier": 9, "min_level": 40, "price": 3700, "bite_bonus": 0.075, "reel_speed": 1.38, "high_tier_boost": 2.38, "trophy_bonus": 0.076, "accent": Color(0.54, 0.56, 0.62)},
	{"id": "amberfin_rod", "name": "Amberfin Rod", "tier": 10, "min_level": 45, "price": 5000, "bite_bonus": 0.085, "reel_speed": 1.42, "high_tier_boost": 2.75, "trophy_bonus": 0.088, "accent": Color(0.95, 0.64, 0.18)},
	{"id": "brassweave_rod", "name": "Brassweave Spinner", "tier": 11, "min_level": 50, "price": 6600, "bite_bonus": 0.095, "reel_speed": 1.46, "high_tier_boost": 3.15, "trophy_bonus": 0.100, "accent": Color(0.88, 0.76, 0.34)},
	{"id": "coralspine_rod", "name": "Coralspine Rod", "tier": 12, "min_level": 55, "price": 8600, "bite_bonus": 0.105, "reel_speed": 1.50, "high_tier_boost": 3.55, "trophy_bonus": 0.112, "accent": Color(0.96, 0.44, 0.46)},
	{"id": "tidecaller_rod", "name": "Sovereign Tidecaller Rod", "tier": 13, "min_level": 60, "price": 11200, "bite_bonus": 0.115, "reel_speed": 1.54, "high_tier_boost": 3.95, "trophy_bonus": 0.124, "accent": Color(0.66, 0.38, 0.96)},
	{"id": "mythril_rod", "name": "Mythril-Spun Rod", "tier": 14, "min_level": 65, "price": 14400, "bite_bonus": 0.125, "reel_speed": 1.58, "high_tier_boost": 4.35, "trophy_bonus": 0.136, "accent": Color(0.74, 0.84, 0.98)},
	{"id": "stormglass_rod", "name": "Stormglass Rod", "tier": 15, "min_level": 70, "price": 18400, "bite_bonus": 0.135, "reel_speed": 1.62, "high_tier_boost": 4.75, "trophy_bonus": 0.148, "accent": Color(0.32, 0.86, 0.92)},
	{"id": "sunforged_rod", "name": "Sunforged Caster", "tier": 16, "min_level": 75, "price": 23600, "bite_bonus": 0.145, "reel_speed": 1.66, "high_tier_boost": 5.15, "trophy_bonus": 0.160, "accent": Color(0.99, 0.76, 0.20)},
	{"id": "grandmaster_rod", "name": "Grandmaster Aether Rod", "tier": 17, "min_level": 80, "price": 30000, "bite_bonus": 0.154, "reel_speed": 1.70, "high_tier_boost": 5.55, "trophy_bonus": 0.172, "accent": Color(0.84, 0.48, 0.99)},
	{"id": "leviathan_rod", "name": "Leviathan Spine Rod", "tier": 18, "min_level": 85, "price": 39000, "bite_bonus": 0.162, "reel_speed": 1.74, "high_tier_boost": 5.95, "trophy_bonus": 0.184, "accent": Color(0.18, 0.68, 0.88)},
	{"id": "celestial_rod", "name": "Celestial Current Rod", "tier": 19, "min_level": 90, "price": 50000, "bite_bonus": 0.171, "reel_speed": 1.78, "high_tier_boost": 6.35, "trophy_bonus": 0.196, "accent": Color(0.94, 0.90, 0.56)},
	{"id": "solara_apex_rod", "name": "Solara Apex Rod", "tier": 20, "min_level": 95, "price": 64000, "bite_bonus": 0.180, "reel_speed": 1.82, "high_tier_boost": 6.80, "trophy_bonus": 0.210, "accent": Color(1.00, 0.84, 0.28)},
]

const FISHING_BAIT_DEFS: Dictionary = {
	"none": {
		"id": "none", "name": "Bare Hook", "short": "Bare", "fish_chance": 1.00, "bite_bonus": 0.000,
		"high_tier_boost": 0.00, "trophy_bonus": 0.000, "habitats": [], "fav_species": [], "fav_mult": 1.0,
		"tagline": "No Bait • 5% Snag (25% w/ Solara Apex) — Add bait!", "accent": Color(0.64, 0.68, 0.74),
	},
	"bread_crumb": {
		"id": "bread_crumb", "name": "Bread Crumbs", "short": "Bread", "fish_chance": 1.00, "bite_bonus": 0.040,
		"high_tier_boost": 0.12, "trophy_bonus": 0.005, "habitats": ["river", "pond"], "fav_species": [], "fav_mult": 1.0,
		"tagline": "100% Fish • Cheap River/Pond bait", "accent": Color(0.92, 0.78, 0.52),
	},
	"river_worm": {
		"id": "river_worm", "name": "River Worms", "short": "Worms", "fish_chance": 1.00, "bite_bonus": 0.060,
		"high_tier_boost": 0.35, "trophy_bonus": 0.012, "habitats": ["river", "lake"], "fav_species": [], "fav_mult": 1.0,
		"tagline": "100% Fish • River & Lake classic", "accent": Color(0.96, 0.48, 0.22),
	},
	"cricket_hopper": {
		"id": "cricket_hopper", "name": "Meadow Crickets", "short": "Cricket", "fish_chance": 0.90, "bite_bonus": 0.075,
		"high_tier_boost": 0.55, "trophy_bonus": 0.018, "habitats": ["pond", "river"],
		"fav_species": ["brook_perch", "silver_trout", "largemouth_bass"], "fav_mult": 1.55,
		"tagline": "90% Fish • Bass, Perch & Trout favorite", "accent": Color(0.54, 0.80, 0.30),
	},
	"honey_grub": {
		"id": "honey_grub", "name": "Honeyed Grubs", "short": "Grubs", "fish_chance": 0.80, "bite_bonus": 0.085,
		"high_tier_boost": 0.75, "trophy_bonus": 0.025, "habitats": ["river", "pond", "lake"],
		"fav_species": ["golden_carp", "largemouth_bass"], "fav_mult": 1.65,
		"tagline": "80% Fish • Strong Carp & mid-tier lure", "accent": Color(0.98, 0.75, 0.14),
	},
	"minnow_jig": {
		"id": "minnow_jig", "name": "Silver Minnow Jig", "short": "Jig", "fish_chance": 0.95, "bite_bonus": 0.100,
		"high_tier_boost": 1.00, "trophy_bonus": 0.032, "habitats": ["river", "lake", "ocean"],
		"fav_species": ["largemouth_bass", "river_pike", "crimson_salmon"], "fav_mult": 1.65,
		"tagline": "95% Fish • Draws Pike, Bass & Salmon", "accent": Color(0.68, 0.82, 0.96),
	},
	"shimmer_lure": {
		"id": "shimmer_lure", "name": "Shimmer Lure", "short": "Shimmer", "fish_chance": 0.55, "bite_bonus": 0.110,
		"high_tier_boost": 1.15, "trophy_bonus": 0.038, "habitats": ["river", "lake", "ocean"],
		"fav_species": ["golden_carp", "crimson_salmon", "tidewater_snapper"], "fav_mult": 1.55,
		"tagline": "55% Fish • 45% Wildkin • Rare bite boost", "accent": Color(0.22, 0.74, 0.97),
	},
	"live_river_frog": {
		"id": "live_river_frog", "name": "Live River Frog", "short": "Frog", "fish_chance": 1.00, "bite_bonus": 0.110,
		"high_tier_boost": 1.25, "trophy_bonus": 0.042, "habitats": ["river", "pond", "lake"],
		"fav_species": ["largemouth_bass", "river_pike", "channel_catfish"], "fav_mult": 1.85,
		"tagline": "100% Fish • Hunting Lv.25 Trap • Bass, Pike & Catfish favorite", "accent": Color(0.32, 0.78, 0.34),
		"source_note": "Hunting Lv.25 Reed Frog Trap",
	},
	"deep_stinkbait": {
		"id": "deep_stinkbait", "name": "Catfish Dough", "short": "Dough", "fish_chance": 1.00, "bite_bonus": 0.115,
		"high_tier_boost": 1.35, "trophy_bonus": 0.045, "habitats": ["river", "pond", "lake"],
		"fav_species": ["channel_catfish", "solara_sturgeon"], "fav_mult": 1.75,
		"tagline": "100% Fish • Heavy Catfish & bottom lunkers", "accent": Color(0.76, 0.54, 0.30),
	},
	"golden_bullfrog": {
		"id": "golden_bullfrog", "name": "Golden Bullfrog", "short": "Gold Frog", "fish_chance": 1.00, "bite_bonus": 0.135,
		"high_tier_boost": 1.70, "trophy_bonus": 0.058, "habitats": ["river", "pond", "lake"],
		"fav_species": ["largemouth_bass", "river_pike", "channel_catfish", "solara_sturgeon"], "fav_mult": 2.05,
		"tagline": "100% Fish • Rare Hunting Lv.25 Trap • Apex freshwater lunker bait!", "accent": Color(0.98, 0.80, 0.24),
		"source_note": "Rare • Hunting Lv.25 Reed Frog Trap",
	},
	"solara_spoon": {
		"id": "solara_spoon", "name": "Gilded Solara Spoon", "short": "Spoon", "fish_chance": 1.00, "bite_bonus": 0.140,
		"high_tier_boost": 1.85, "trophy_bonus": 0.060, "habitats": ["river", "pond", "lake", "ocean"],
		"fav_species": ["channel_catfish", "crimson_salmon", "tidewater_snapper", "solara_sturgeon"], "fav_mult": 2.05,
		"tagline": "100% Fish • Master High-Tier & Trophy lure", "accent": Color(1.00, 0.82, 0.24),
	},
	"aether_bait": {
		"id": "aether_bait", "name": "Aether Essence Bait", "short": "Aether", "fish_chance": 0.00, "bite_bonus": 0.125,
		"high_tier_boost": 0.00, "trophy_bonus": 0.000, "habitats": ["river", "pond", "lake", "ocean"], "fav_species": [], "fav_mult": 1.0,
		"tagline": "100% Water Wildkin • Aquatic encounters", "accent": Color(0.75, 0.52, 0.99),
	},
}

const FISH_SPECIES_DB: Dictionary = {
	"sunmeadow_minnow": {"id": "sunmeadow_minnow", "name": "Sunmeadow Minnow", "rarity": "Common", "min_level": 1, "xp": 10, "min_lb": 0.10, "typ_lb": 0.25, "max_lb": 0.60, "trophy_lb": 0.48, "min_in": 3.0, "max_in": 6.5, "base_gold": 3, "weight": 38, "habitats": ["river", "pond", "lake"]},
	"brook_perch": {"id": "brook_perch", "name": "Brook Perch", "rarity": "Common", "min_level": 5, "xp": 18, "min_lb": 0.40, "typ_lb": 1.00, "max_lb": 2.60, "trophy_lb": 2.00, "min_in": 6.0, "max_in": 13.5, "base_gold": 6, "weight": 30, "habitats": ["river", "pond", "lake"]},
	"silver_trout": {"id": "silver_trout", "name": "Silver Trout", "rarity": "Common", "min_level": 12, "xp": 28, "min_lb": 0.90, "typ_lb": 2.40, "max_lb": 6.80, "trophy_lb": 5.00, "min_in": 10.0, "max_in": 23.0, "base_gold": 10, "weight": 24, "habitats": ["river", "lake"]},
	"largemouth_bass": {"id": "largemouth_bass", "name": "Largemouth Bass", "rarity": "Uncommon", "min_level": 20, "xp": 42, "min_lb": 1.20, "typ_lb": 3.60, "max_lb": 11.40, "trophy_lb": 8.50, "min_in": 11.0, "max_in": 25.0, "base_gold": 16, "weight": 19, "habitats": ["river", "pond", "lake"]},
	"golden_carp": {"id": "golden_carp", "name": "Golden Carp", "rarity": "Uncommon", "min_level": 30, "xp": 60, "min_lb": 2.00, "typ_lb": 5.80, "max_lb": 16.50, "trophy_lb": 12.50, "min_in": 13.0, "max_in": 29.0, "base_gold": 24, "weight": 15, "habitats": ["river", "pond", "lake"]},
	"tidewater_snapper": {"id": "tidewater_snapper", "name": "Tidewater Snapper", "rarity": "Rare", "min_level": 35, "xp": 78, "min_lb": 2.50, "typ_lb": 7.20, "max_lb": 19.50, "trophy_lb": 14.50, "min_in": 14.0, "max_in": 32.0, "base_gold": 36, "weight": 13, "habitats": ["ocean"]},
	"river_pike": {"id": "river_pike", "name": "River Pike", "rarity": "Uncommon", "min_level": 42, "xp": 85, "min_lb": 2.80, "typ_lb": 7.40, "max_lb": 21.50, "trophy_lb": 16.00, "min_in": 18.0, "max_in": 40.0, "base_gold": 32, "weight": 11, "habitats": ["river", "lake"]},
	"channel_catfish": {"id": "channel_catfish", "name": "Channel Catfish", "rarity": "Rare", "min_level": 55, "xp": 115, "min_lb": 3.40, "typ_lb": 9.50, "max_lb": 32.00, "trophy_lb": 23.00, "min_in": 16.0, "max_in": 39.0, "base_gold": 46, "weight": 8, "habitats": ["river", "pond", "lake"]},
	"crimson_salmon": {"id": "crimson_salmon", "name": "Crimson Salmon", "rarity": "Rare", "min_level": 68, "xp": 155, "min_lb": 4.20, "typ_lb": 11.20, "max_lb": 28.50, "trophy_lb": 21.00, "min_in": 20.0, "max_in": 38.0, "base_gold": 62, "weight": 5.5, "habitats": ["river", "ocean"]},
	"solara_sturgeon": {"id": "solara_sturgeon", "name": "Solara Sturgeon", "rarity": "Trophy Rare", "min_level": 85, "xp": 240, "min_lb": 14.00, "typ_lb": 30.00, "max_lb": 68.00, "trophy_lb": 48.00, "min_in": 34.0, "max_in": 72.0, "base_gold": 110, "weight": 3.2, "habitats": ["river", "lake"]},
}

# ==============================================================================
# WOODCUTTING: 20 PROGRESSIVE AXES (Lv. 1 -> Lv. 95) & 7 TIMBER TREE SPECIES
# ==============================================================================
const WOODCUTTING_AXE_TIERS: Array[Dictionary] = [
	{"id": "flintstone_axe",    "name": "Flintstone Hatchet",      "tier": 1,  "min_level": 1,  "price": 0,     "chop_speed": 1.00, "double_log": 0.00, "cache_bonus": 0.000, "accent": Color(0.68, 0.64, 0.56)},
	{"id": "copperwood_axe",    "name": "Copperwood Hatchet",      "tier": 2,  "min_level": 5,  "price": 130,   "chop_speed": 1.06, "double_log": 0.02, "cache_bonus": 0.005, "accent": Color(0.86, 0.50, 0.30)},
	{"id": "tinbronze_axe",     "name": "Tin-Bronze Hatchet",      "tier": 3,  "min_level": 10, "price": 280,   "chop_speed": 1.12, "double_log": 0.04, "cache_bonus": 0.010, "accent": Color(0.82, 0.68, 0.34)},
	{"id": "forgediron_axe",    "name": "Forged Iron Axe",         "tier": 4,  "min_level": 15, "price": 520,   "chop_speed": 1.18, "double_log": 0.06, "cache_bonus": 0.015, "accent": Color(0.56, 0.58, 0.62)},
	{"id": "temperedsteel_axe", "name": "Tempered Steel Axe",      "tier": 5,  "min_level": 20, "price": 840,   "chop_speed": 1.24, "double_log": 0.08, "cache_bonus": 0.020, "accent": Color(0.76, 0.80, 0.86)},
	{"id": "timberwright_axe",  "name": "Timberwright Axe",        "tier": 6,  "min_level": 25, "price": 1300,  "chop_speed": 1.30, "double_log": 0.10, "cache_bonus": 0.025, "accent": Color(0.70, 0.56, 0.38)},
	{"id": "deepiron_axe",      "name": "Deepiron Cleaver",        "tier": 7,  "min_level": 30, "price": 1900,  "chop_speed": 1.36, "double_log": 0.12, "cache_bonus": 0.030, "accent": Color(0.46, 0.50, 0.56)},
	{"id": "silveredge_axe",    "name": "Silveredge Axe",          "tier": 8,  "min_level": 35, "price": 2700,  "chop_speed": 1.42, "double_log": 0.14, "cache_bonus": 0.036, "accent": Color(0.80, 0.86, 0.94)},
	{"id": "gildedbrass_axe",   "name": "Gilded Brass Axe",        "tier": 9,  "min_level": 40, "price": 3700,  "chop_speed": 1.48, "double_log": 0.16, "cache_bonus": 0.042, "accent": Color(0.92, 0.78, 0.32)},
	{"id": "ambersteel_axe",    "name": "Ambersteel Axe",          "tier": 10, "min_level": 45, "price": 5000,  "chop_speed": 1.54, "double_log": 0.18, "cache_bonus": 0.048, "accent": Color(0.94, 0.62, 0.22)},
	{"id": "cobaltforge_axe",   "name": "Cobalt Forge Axe",        "tier": 11, "min_level": 50, "price": 6600,  "chop_speed": 1.60, "double_log": 0.20, "cache_bonus": 0.054, "accent": Color(0.36, 0.54, 0.88)},
	{"id": "crimsonite_axe",    "name": "Crimsonite Axe",          "tier": 12, "min_level": 55, "price": 8600,  "chop_speed": 1.66, "double_log": 0.22, "cache_bonus": 0.060, "accent": Color(0.86, 0.28, 0.32)},
	{"id": "heartwood_axe",     "name": "Heartwood Sylvan Axe",    "tier": 13, "min_level": 60, "price": 11200, "chop_speed": 1.72, "double_log": 0.24, "cache_bonus": 0.066, "accent": Color(0.46, 0.74, 0.42)},
	{"id": "starforged_axe",    "name": "Starforged Silver Axe",   "tier": 14, "min_level": 65, "price": 14400, "chop_speed": 1.78, "double_log": 0.26, "cache_bonus": 0.072, "accent": Color(0.84, 0.90, 0.98)},
	{"id": "stormglass_axe",    "name": "Stormglass Axe",          "tier": 15, "min_level": 70, "price": 18400, "chop_speed": 1.85, "double_log": 0.28, "cache_bonus": 0.078, "accent": Color(0.32, 0.88, 0.98)},
	{"id": "sunforged_axe",     "name": "Sunforged Ember Axe",     "tier": 16, "min_level": 75, "price": 23600, "chop_speed": 1.92, "double_log": 0.30, "cache_bonus": 0.085, "accent": Color(1.00, 0.62, 0.16)},
	{"id": "grandmaster_axe",   "name": "Grandmaster Aether Axe",  "tier": 17, "min_level": 80, "price": 30000, "chop_speed": 2.00, "double_log": 0.32, "cache_bonus": 0.092, "accent": Color(0.82, 0.44, 1.00)},
	{"id": "elderwood_axe",     "name": "Elderwood Titan Axe",     "tier": 18, "min_level": 85, "price": 39000, "chop_speed": 2.08, "double_log": 0.35, "cache_bonus": 0.100, "accent": Color(0.24, 0.94, 0.56)},
	{"id": "celestial_axe",     "name": "Celestial Star Axe",      "tier": 19, "min_level": 90, "price": 50000, "chop_speed": 2.16, "double_log": 0.38, "cache_bonus": 0.107, "accent": Color(0.96, 0.90, 0.58)},
	{"id": "solara_apex_axe",   "name": "Solara Apex Axe",         "tier": 20, "min_level": 95, "price": 64000, "chop_speed": 2.25, "double_log": 0.42, "cache_bonus": 0.115, "accent": Color(1.00, 0.84, 0.28)},
]

const TIMBER_TREE_DB: Dictionary = {
	"meadow_birch": {
		"id": "meadow_birch", "name": "Meadow Birch", "min_level": 1, "log_id": "birch_logs",
		"xp": 25, "chop_time": 2.35, "low_chance": 0.36, "high_chance": 0.80, "min_logs": 2, "max_logs": 4, "respawn_s": 30.0,
		"sprite": "res://assets/sprites/prop-tree-birch-25d.png",
		"chip_col": Color(0.90, 0.84, 0.72), "leaf_col": Color(0.46, 0.78, 0.28),
	},
	"sunmeadow_oak": {
		"id": "sunmeadow_oak", "name": "Sunmeadow Oak", "min_level": 15, "log_id": "oak_logs",
		"xp": 42, "chop_time": 2.85, "low_chance": 0.26, "high_chance": 0.72, "min_logs": 3, "max_logs": 6, "respawn_s": 60.0,
		"sprite": "res://assets/sprites/prop-oak-25d.png",
		"chip_col": Color(0.76, 0.56, 0.34), "leaf_col": Color(0.32, 0.68, 0.24),
	},
	"highland_pine": {
		"id": "highland_pine", "name": "Highland Pine", "min_level": 30, "log_id": "pine_logs",
		"xp": 68, "chop_time": 3.35, "low_chance": 0.18, "high_chance": 0.64, "min_logs": 4, "max_logs": 7, "respawn_s": 120.0,
		"sprite": "res://assets/sprites/prop-pine-25d.png",
		"chip_col": Color(0.78, 0.46, 0.28), "leaf_col": Color(0.18, 0.52, 0.28),
	},
	"silver_willow": {
		"id": "silver_willow", "name": "Silver Willow", "min_level": 45, "log_id": "willow_logs",
		"xp": 98, "chop_time": 3.80, "low_chance": 0.12, "high_chance": 0.56, "min_logs": 5, "max_logs": 9, "respawn_s": 300.0,
		"sprite": "res://assets/sprites/prop-tree-willow-25d.png",
		"chip_col": Color(0.78, 0.78, 0.72), "leaf_col": Color(0.54, 0.76, 0.52),
	},
	"ironbark_cedar": {
		"id": "ironbark_cedar", "name": "Ironbark Cedar", "min_level": 60, "log_id": "ironbark_logs",
		"xp": 145, "chop_time": 4.35, "low_chance": 0.08, "high_chance": 0.48, "min_logs": 5, "max_logs": 9, "respawn_s": 420.0,
		"sprite": "res://assets/sprites/prop-tree-ironbark-25d.png",
		"chip_col": Color(0.66, 0.32, 0.20), "leaf_col": Color(0.24, 0.54, 0.28),
	},
	"golden_yew": {
		"id": "golden_yew", "name": "Golden Yew", "min_level": 75, "log_id": "yew_logs",
		"xp": 210, "chop_time": 4.95, "low_chance": 0.05, "high_chance": 0.42, "min_logs": 6, "max_logs": 10, "respawn_s": 600.0,
		"sprite": "res://assets/sprites/prop-tree-yew-25d.png",
		"chip_col": Color(0.78, 0.58, 0.22), "leaf_col": Color(0.88, 0.76, 0.26),
	},
	"ancient_aetherwood": {
		"id": "ancient_aetherwood", "name": "Ancient Aetherwood", "min_level": 85, "log_id": "aetherwood_logs",
		"xp": 310, "chop_time": 5.60, "low_chance": 0.03, "high_chance": 0.36, "min_logs": 6, "max_logs": 12, "respawn_s": 900.0,
		"sprite": "res://assets/sprites/prop-tree-aetherwood-25d.png",
		"chip_col": Color(0.42, 0.94, 0.96), "leaf_col": Color(0.56, 0.90, 0.88),
	},
}

# ==============================================================================
# HARVESTING: 20 PROGRESSIVE FORAGER'S SICKLES (Lv. 1 -> Lv. 95) & 8 FLORA/FUNGI TIERS
# ==============================================================================
const HARVESTING_SICKLE_TIERS: Array[Dictionary] = [
	{"id": "flint_sickle",         "name": "Flint Forager's Sickle",     "tier": 1,  "min_level": 1,  "price": 0,     "harvest_speed": 1.00, "double_yield": 0.00, "rare_bonus": 0.000, "accent": Color(0.72, 0.68, 0.58)},
	{"id": "copperwood_sickle",    "name": "Copperwood Sickle",          "tier": 2,  "min_level": 5,  "price": 130,   "harvest_speed": 1.06, "double_yield": 0.02, "rare_bonus": 0.005, "accent": Color(0.86, 0.50, 0.30)},
	{"id": "tinbronze_sickle",     "name": "Tin-Bronze Pruner",          "tier": 3,  "min_level": 10, "price": 280,   "harvest_speed": 1.12, "double_yield": 0.04, "rare_bonus": 0.010, "accent": Color(0.84, 0.68, 0.34)},
	{"id": "forgediron_sickle",    "name": "Forged Iron Sickle",         "tier": 4,  "min_level": 15, "price": 520,   "harvest_speed": 1.18, "double_yield": 0.06, "rare_bonus": 0.015, "accent": Color(0.56, 0.60, 0.64)},
	{"id": "temperedsteel_sickle", "name": "Tempered Steel Billhook",    "tier": 5,  "min_level": 20, "price": 840,   "harvest_speed": 1.24, "double_yield": 0.08, "rare_bonus": 0.020, "accent": Color(0.76, 0.80, 0.86)},
	{"id": "herbalist_sickle",     "name": "Herbalist's Curved Sickle",  "tier": 6,  "min_level": 25, "price": 1300,  "harvest_speed": 1.30, "double_yield": 0.10, "rare_bonus": 0.025, "accent": Color(0.52, 0.78, 0.44)},
	{"id": "deepiron_sickle",      "name": "Deepiron Reaper",            "tier": 7,  "min_level": 30, "price": 1900,  "harvest_speed": 1.36, "double_yield": 0.12, "rare_bonus": 0.030, "accent": Color(0.46, 0.50, 0.56)},
	{"id": "silverleaf_sickle",    "name": "Silverleaf Sickle",          "tier": 8,  "min_level": 35, "price": 2700,  "harvest_speed": 1.42, "double_yield": 0.14, "rare_bonus": 0.036, "accent": Color(0.82, 0.88, 0.96)},
	{"id": "gildedbrass_sickle",   "name": "Gilded Brass Billhook",      "tier": 9,  "min_level": 40, "price": 3700,  "harvest_speed": 1.48, "double_yield": 0.16, "rare_bonus": 0.042, "accent": Color(0.92, 0.78, 0.32)},
	{"id": "amberbloom_sickle",    "name": "Amberbloom Sickle",          "tier": 10, "min_level": 45, "price": 5000,  "harvest_speed": 1.54, "double_yield": 0.18, "rare_bonus": 0.048, "accent": Color(0.95, 0.64, 0.20)},
	{"id": "cobalt_sickle",        "name": "Cobalt Botanist's Sickle",   "tier": 11, "min_level": 50, "price": 6600,  "harvest_speed": 1.60, "double_yield": 0.20, "rare_bonus": 0.054, "accent": Color(0.36, 0.56, 0.90)},
	{"id": "crimsonbriar_sickle",  "name": "Crimson Briar Billhook",     "tier": 12, "min_level": 55, "price": 8600,  "harvest_speed": 1.66, "double_yield": 0.22, "rare_bonus": 0.060, "accent": Color(0.88, 0.30, 0.34)},
	{"id": "sylvan_sickle",        "name": "Sylvan Heartwood Sickle",    "tier": 13, "min_level": 60, "price": 11200, "harvest_speed": 1.72, "double_yield": 0.24, "rare_bonus": 0.066, "accent": Color(0.42, 0.80, 0.44)},
	{"id": "starforged_sickle",    "name": "Starforged Silver Sickle",   "tier": 14, "min_level": 65, "price": 14400, "harvest_speed": 1.78, "double_yield": 0.26, "rare_bonus": 0.072, "accent": Color(0.84, 0.90, 0.98)},
	{"id": "stormglass_sickle",    "name": "Stormglass Crescent Sickle", "tier": 15, "min_level": 70, "price": 18400, "harvest_speed": 1.85, "double_yield": 0.28, "rare_bonus": 0.078, "accent": Color(0.30, 0.90, 0.98)},
	{"id": "sunforged_sickle",     "name": "Sunforged Harvest Sickle",   "tier": 16, "min_level": 75, "price": 23600, "harvest_speed": 1.92, "double_yield": 0.30, "rare_bonus": 0.085, "accent": Color(1.00, 0.64, 0.16)},
	{"id": "grandmaster_sickle",   "name": "Grandmaster Aether Sickle",  "tier": 17, "min_level": 80, "price": 30000, "harvest_speed": 2.00, "double_yield": 0.32, "rare_bonus": 0.092, "accent": Color(0.82, 0.46, 1.00)},
	{"id": "elderbloom_sickle",    "name": "Elderbloom Titan Sickle",    "tier": 18, "min_level": 85, "price": 39000, "harvest_speed": 2.08, "double_yield": 0.35, "rare_bonus": 0.100, "accent": Color(0.24, 0.96, 0.56)},
	{"id": "celestial_sickle",     "name": "Celestial Moon Sickle",      "tier": 19, "min_level": 90, "price": 50000, "harvest_speed": 2.16, "double_yield": 0.38, "rare_bonus": 0.107, "accent": Color(0.96, 0.92, 0.62)},
	{"id": "solara_apex_sickle",   "name": "Solara Apex Sickle",         "tier": 20, "min_level": 95, "price": 64000, "harvest_speed": 2.25, "double_yield": 0.42, "rare_bonus": 0.115, "accent": Color(1.00, 0.84, 0.28)},
]

const HARVEST_NODE_DB: Dictionary = {
	"wild_berry_bush": {
		"id": "wild_berry_bush", "name": "Wild Berry Bush", "min_level": 1, "item_id": "sunberries",
		"xp": 22, "harvest_time": 2.15, "low_chance": 0.38, "high_chance": 0.82, "min_yield": 3, "max_yield": 5, "respawn_s": 30.0,
		"sprite": "res://assets/sprites/prop-harvest-berry-bush.png",
		"depleted_sprite": "res://assets/sprites/prop-harvest-depleted-bush.png",
		"world_h": 1.38, "is_tree": false, "particle_col": Color(0.92, 0.24, 0.22),
	},
	"sunapple_tree": {
		"id": "sunapple_tree", "name": "Crisp Sunapple Tree", "min_level": 1, "item_id": "crisp_sunapple",
		"xp": 28, "harvest_time": 2.35, "low_chance": 0.35, "high_chance": 0.78, "min_yield": 3, "max_yield": 6, "respawn_s": 45.0,
		"sprite": "res://assets/sprites/prop-tree-sunapple.png",
		"depleted_sprite": "",
		"world_h": 6.4, "is_tree": true, "particle_col": Color(0.94, 0.30, 0.20),
	},
	"fallen_hollow_log": {
		"id": "fallen_hollow_log", "name": "Mossy Hollow Log", "min_level": 5, "item_id": "honey_grub", "icon_id": "fallen_hollow_log",
		"xp": 30, "harvest_time": 2.45, "low_chance": 0.34, "high_chance": 0.76, "min_yield": 3, "max_yield": 5, "respawn_s": 65.0,
		"sprite": "res://assets/sprites/prop-wild-hollow-log.png",
		"depleted_sprite": "",
		"world_h": 1.38, "is_tree": false, "is_bug_log": true, "particle_col": Color(0.58, 0.44, 0.26),
	},
	"meadow_mushroom": {
		"id": "meadow_mushroom", "name": "Meadow Mushroom Patch", "min_level": 12, "item_id": "woodland_chanterelle",
		"xp": 40, "harvest_time": 2.65, "low_chance": 0.27, "high_chance": 0.72, "min_yield": 3, "max_yield": 6, "respawn_s": 75.0,
		"sprite": "res://assets/sprites/prop-harvest-mushroom-meadow.png",
		"depleted_sprite": "res://assets/sprites/prop-harvest-depleted.png",
		"world_h": 0.96, "is_tree": false, "particle_col": Color(0.95, 0.72, 0.22),
	},
	"blossom_peach_tree": {
		"id": "blossom_peach_tree", "name": "Blossom Peach Tree", "min_level": 25, "item_id": "blossom_peach",
		"xp": 62, "harvest_time": 3.05, "low_chance": 0.19, "high_chance": 0.64, "min_yield": 4, "max_yield": 7, "respawn_s": 120.0,
		"sprite": "res://assets/sprites/prop-tree-blossom.png",
		"depleted_sprite": "",
		"world_h": 6.4, "is_tree": true, "particle_col": Color(0.98, 0.68, 0.78),
	},
	"silvermint_herb": {
		"id": "silvermint_herb", "name": "Silvermint Herb Patch", "min_level": 25, "item_id": "silvermint_leaf",
		"xp": 60, "harvest_time": 3.00, "low_chance": 0.20, "high_chance": 0.65, "min_yield": 4, "max_yield": 7, "respawn_s": 120.0,
		"sprite": "res://assets/sprites/prop-harvest-silvermint.png",
		"depleted_sprite": "res://assets/sprites/prop-harvest-depleted.png",
		"world_h": 1.05, "is_tree": false, "particle_col": Color(0.68, 0.88, 0.78),
	},
	"golden_lavender": {
		"id": "golden_lavender", "name": "Golden Lavender Bush", "min_level": 40, "item_id": "golden_lavender",
		"xp": 92, "harvest_time": 3.55, "low_chance": 0.14, "high_chance": 0.57, "min_yield": 4, "max_yield": 8, "respawn_s": 210.0,
		"sprite": "res://assets/sprites/prop-harvest-lavender.png",
		"depleted_sprite": "res://assets/sprites/prop-harvest-depleted.png",
		"world_h": 1.28, "is_tree": false, "particle_col": Color(0.66, 0.56, 0.98),
	},
	"glowcap_mushroom": {
		"id": "glowcap_mushroom", "name": "Twilight Glowcap Mushrooms", "min_level": 55, "item_id": "twilight_glowcap",
		"xp": 135, "harvest_time": 4.10, "low_chance": 0.09, "high_chance": 0.50, "min_yield": 5, "max_yield": 8, "respawn_s": 330.0,
		"sprite": "res://assets/sprites/prop-harvest-glowcap.png",
		"depleted_sprite": "res://assets/sprites/prop-harvest-depleted.png",
		"world_h": 1.08, "is_tree": false, "particle_col": Color(0.32, 0.78, 1.00), "glow_col": Color(0.28, 0.68, 1.00),
	},
	"starberry_briar": {
		"id": "starberry_briar", "name": "Starberry Briar", "min_level": 70, "item_id": "starberry",
		"xp": 195, "harvest_time": 4.65, "low_chance": 0.06, "high_chance": 0.43, "min_yield": 5, "max_yield": 9, "respawn_s": 480.0,
		"sprite": "res://assets/sprites/prop-harvest-starberry.png",
		"depleted_sprite": "res://assets/sprites/prop-harvest-depleted-bush.png",
		"world_h": 1.48, "is_tree": false, "particle_col": Color(1.00, 0.84, 0.28), "glow_col": Color(1.00, 0.82, 0.28),
	},
	"ancient_aetherbloom": {
		"id": "ancient_aetherbloom", "name": "Ancient Aetherbloom", "min_level": 85, "item_id": "aetherbloom_petal",
		"xp": 295, "harvest_time": 5.30, "low_chance": 0.035, "high_chance": 0.36, "min_yield": 5, "max_yield": 10, "respawn_s": 720.0,
		"sprite": "res://assets/sprites/prop-harvest-aetherbloom.png",
		"depleted_sprite": "res://assets/sprites/prop-harvest-depleted.png",
		"world_h": 1.42, "is_tree": false, "particle_col": Color(0.38, 0.96, 0.96), "glow_col": Color(0.34, 0.95, 0.98),
	},
}

# ==============================================================================
# MINING: 20 PROGRESSIVE PICKAXES (Lv. 1 -> Lv. 95) & 8 ORE VEIN TIERS
# ==============================================================================
const MINING_PICKAXE_TIERS: Array[Dictionary] = [
	{"id": "flint_pickaxe",         "name": "Flintstone Pickaxe",           "tier": 1,  "min_level": 1,  "price": 0,     "mine_speed": 1.00, "double_ore": 0.00, "gem_bonus": 0.000, "accent": Color(0.70, 0.68, 0.62)},
	{"id": "copper_pickaxe",        "name": "Copper Miner's Pick",          "tier": 2,  "min_level": 5,  "price": 130,   "mine_speed": 1.06, "double_ore": 0.02, "gem_bonus": 0.005, "accent": Color(0.88, 0.52, 0.30)},
	{"id": "tinbronze_pickaxe",     "name": "Tin-Bronze Pickaxe",           "tier": 3,  "min_level": 10, "price": 280,   "mine_speed": 1.12, "double_ore": 0.04, "gem_bonus": 0.010, "accent": Color(0.84, 0.68, 0.34)},
	{"id": "forgediron_pickaxe",    "name": "Forged Iron Pickaxe",          "tier": 4,  "min_level": 15, "price": 520,   "mine_speed": 1.18, "double_ore": 0.06, "gem_bonus": 0.015, "accent": Color(0.56, 0.58, 0.62)},
	{"id": "temperedsteel_pickaxe", "name": "Tempered Steel Pickaxe",       "tier": 5,  "min_level": 20, "price": 840,   "mine_speed": 1.24, "double_ore": 0.08, "gem_bonus": 0.020, "accent": Color(0.78, 0.82, 0.88)},
	{"id": "quarryman_pickaxe",     "name": "Quarryman's Heavy Pick",       "tier": 6,  "min_level": 25, "price": 1300,  "mine_speed": 1.30, "double_ore": 0.10, "gem_bonus": 0.025, "accent": Color(0.68, 0.62, 0.52)},
	{"id": "deepiron_pickaxe",      "name": "Deepiron Delver Pick",         "tier": 7,  "min_level": 30, "price": 1900,  "mine_speed": 1.36, "double_ore": 0.12, "gem_bonus": 0.030, "accent": Color(0.46, 0.52, 0.60)},
	{"id": "silvervein_pickaxe",    "name": "Silvervein Pickaxe",           "tier": 8,  "min_level": 35, "price": 2700,  "mine_speed": 1.42, "double_ore": 0.14, "gem_bonus": 0.036, "accent": Color(0.84, 0.88, 0.96)},
	{"id": "gildedbrass_pickaxe",   "name": "Gilded Brass Prospector Pick", "tier": 9,  "min_level": 40, "price": 3700,  "mine_speed": 1.48, "double_ore": 0.16, "gem_bonus": 0.042, "accent": Color(0.94, 0.80, 0.32)},
	{"id": "amberstone_pickaxe",    "name": "Amberstone Pickaxe",           "tier": 10, "min_level": 45, "price": 5000,  "mine_speed": 1.54, "double_ore": 0.18, "gem_bonus": 0.048, "accent": Color(0.96, 0.64, 0.20)},
	{"id": "cobalt_pickaxe",        "name": "Cobalt Delver Pickaxe",        "tier": 11, "min_level": 50, "price": 6600,  "mine_speed": 1.60, "double_ore": 0.20, "gem_bonus": 0.054, "accent": Color(0.36, 0.56, 0.92)},
	{"id": "crimsonite_pickaxe",    "name": "Crimsonite Pickaxe",           "tier": 12, "min_level": 55, "price": 8600,  "mine_speed": 1.66, "double_ore": 0.22, "gem_bonus": 0.060, "accent": Color(0.90, 0.28, 0.34)},
	{"id": "mythril_pickaxe",       "name": "Mythril Vein-Breaker",         "tier": 13, "min_level": 60, "price": 11200, "mine_speed": 1.72, "double_ore": 0.24, "gem_bonus": 0.066, "accent": Color(0.56, 0.84, 0.98)},
	{"id": "starforged_pickaxe",    "name": "Starforged Silver Pickaxe",    "tier": 14, "min_level": 65, "price": 14400, "mine_speed": 1.78, "double_ore": 0.26, "gem_bonus": 0.072, "accent": Color(0.86, 0.90, 0.98)},
	{"id": "stormglass_pickaxe",    "name": "Stormglass Crystal Pickaxe",   "tier": 15, "min_level": 70, "price": 18400, "mine_speed": 1.85, "double_ore": 0.28, "gem_bonus": 0.078, "accent": Color(0.30, 0.90, 0.98)},
	{"id": "sunforged_pickaxe",     "name": "Sunforged Ember Pickaxe",      "tier": 16, "min_level": 75, "price": 23600, "mine_speed": 1.92, "double_ore": 0.30, "gem_bonus": 0.085, "accent": Color(1.00, 0.62, 0.16)},
	{"id": "grandmaster_pickaxe",   "name": "Grandmaster Aether Pickaxe",   "tier": 17, "min_level": 80, "price": 30000, "mine_speed": 2.00, "double_ore": 0.32, "gem_bonus": 0.092, "accent": Color(0.80, 0.46, 1.00)},
	{"id": "earthshaker_pickaxe",   "name": "Earthshaker Titan Pickaxe",    "tier": 18, "min_level": 85, "price": 39000, "mine_speed": 2.08, "double_ore": 0.35, "gem_bonus": 0.100, "accent": Color(0.24, 0.94, 0.56)},
	{"id": "celestial_pickaxe",     "name": "Celestial Starlight Pickaxe",  "tier": 19, "min_level": 90, "price": 50000, "mine_speed": 2.16, "double_ore": 0.38, "gem_bonus": 0.107, "accent": Color(0.96, 0.92, 0.62)},
	{"id": "solara_apex_pickaxe",   "name": "Solara Apex Pickaxe",          "tier": 20, "min_level": 95, "price": 64000, "mine_speed": 2.25, "double_ore": 0.42, "gem_bonus": 0.115, "accent": Color(1.00, 0.84, 0.28)},
]

const MINING_ORE_DB: Dictionary = {
	"copper_vein": {
		"id": "copper_vein", "name": "Copper Ore Vein", "min_level": 1, "item_id": "copper_ore",
		"xp": 24, "low_chance": 0.36, "high_chance": 0.80, "min_ore": 2, "max_ore": 4, "respawn_s": 22.0,
		"spawn_weight": 55, "zone": "overworld", "world_h": 1.38,
		"sprite": "res://assets/sprites/prop-ore-copper_vein.png",
		"chip_col": Color(0.58, 0.54, 0.48), "spark_col": Color(0.94, 0.56, 0.26),
	},
	"tin_vein": {
		"id": "tin_vein", "name": "Tin Ore Vein", "min_level": 10, "item_id": "tin_ore",
		"xp": 38, "low_chance": 0.28, "high_chance": 0.74, "min_ore": 3, "max_ore": 5, "respawn_s": 30.0,
		"spawn_weight": 40, "zone": "overworld_or_cave", "world_h": 1.40,
		"sprite": "res://assets/sprites/prop-ore-tin_vein.png",
		"chip_col": Color(0.70, 0.72, 0.72), "spark_col": Color(0.86, 0.90, 0.94),
	},
	"iron_vein": {
		"id": "iron_vein", "name": "Iron Ore Vein", "min_level": 22, "item_id": "iron_ore",
		"xp": 58, "low_chance": 0.21, "high_chance": 0.66, "min_ore": 3, "max_ore": 6, "respawn_s": 40.0,
		"spawn_weight": 30, "zone": "foothills_or_cave", "world_h": 1.44,
		"sprite": "res://assets/sprites/prop-ore-iron_vein.png",
		"chip_col": Color(0.46, 0.38, 0.34), "spark_col": Color(0.88, 0.62, 0.38),
	},
	"silver_vein": {
		"id": "silver_vein", "name": "Silver Ore Vein", "min_level": 35, "item_id": "silver_ore",
		"xp": 88, "low_chance": 0.15, "high_chance": 0.58, "min_ore": 4, "max_ore": 7, "respawn_s": 54.0,
		"spawn_weight": 22, "zone": "cave", "world_h": 1.46,
		"sprite": "res://assets/sprites/prop-ore-silver_vein.png",
		"chip_col": Color(0.62, 0.68, 0.74), "spark_col": Color(0.94, 0.96, 1.00),
	},
	"gold_vein": {
		"id": "gold_vein", "name": "Gold Ore Vein", "min_level": 48, "item_id": "gold_ore",
		"xp": 128, "low_chance": 0.10, "high_chance": 0.51, "min_ore": 4, "max_ore": 8, "respawn_s": 70.0,
		"spawn_weight": 15, "zone": "cave", "world_h": 1.48,
		"sprite": "res://assets/sprites/prop-ore-gold_vein.png",
		"chip_col": Color(0.42, 0.42, 0.44), "spark_col": Color(1.00, 0.86, 0.28),
	},
	"mythril_vein": {
		"id": "mythril_vein", "name": "Mythril Ore Vein", "min_level": 60, "item_id": "mythril_ore",
		"xp": 175, "low_chance": 0.075, "high_chance": 0.46, "min_ore": 5, "max_ore": 8, "respawn_s": 88.0,
		"spawn_weight": 10, "zone": "deep_cave", "world_h": 1.52,
		"sprite": "res://assets/sprites/prop-ore-mythril_vein.png",
		"chip_col": Color(0.32, 0.40, 0.52), "spark_col": Color(0.56, 0.86, 1.00), "glow_col": Color(0.40, 0.76, 1.00),
	},
	"sunstone_vein": {
		"id": "sunstone_vein", "name": "Sunstone Ore Vein", "min_level": 72, "item_id": "sunstone_ore",
		"xp": 235, "low_chance": 0.05, "high_chance": 0.41, "min_ore": 5, "max_ore": 9, "respawn_s": 108.0,
		"spawn_weight": 6, "zone": "deep_cave", "world_h": 1.55,
		"sprite": "res://assets/sprites/prop-ore-sunstone_vein.png",
		"chip_col": Color(0.34, 0.26, 0.24), "spark_col": Color(1.00, 0.68, 0.18), "glow_col": Color(1.00, 0.58, 0.16),
	},
	"aether_crystal_vein": {
		"id": "aether_crystal_vein", "name": "Ancient Aether Crystal Vein", "min_level": 85, "item_id": "aether_crystal",
		"xp": 320, "low_chance": 0.03, "high_chance": 0.36, "min_ore": 6, "max_ore": 10, "respawn_s": 135.0,
		"spawn_weight": 3, "zone": "sanctuary_cave", "world_h": 1.62,
		"sprite": "res://assets/sprites/prop-ore-aether_crystal_vein.png",
		"chip_col": Color(0.62, 0.68, 0.58), "spark_col": Color(0.38, 0.96, 0.96), "glow_col": Color(0.34, 0.95, 0.98),
	},
}

# ==============================================================================
# COOKING: OSRS-INSPIRED CAMPFIRE LOG FUELS (7 TIERS) & 16 GOURMET RECIPES (Lv. 1 -> Lv. 90)
# Connects Woodcutting (fire fuel) + Fishing (fish meals) + Harvesting (buff teas, stews & tarts) + Mining (broth)!
# ==============================================================================
const CAMPFIRE_FUEL_DB: Dictionary = {
	"birch_logs":      {"id": "birch_logs",      "name": "Birch Campfire",           "min_level": 1,  "burn_s": 90.0,  "cook_bonus": 0.00, "speed_mult": 1.00, "light_xp": 22,  "stoke_xp": 16,  "stoke_s": 1.65, "flame_col": Color(1.00, 0.62, 0.20)},
	"oak_logs":        {"id": "oak_logs",        "name": "Oak Campfire",             "min_level": 10, "burn_s": 120.0, "cook_bonus": 0.03, "speed_mult": 1.06, "light_xp": 36,  "stoke_xp": 26,  "stoke_s": 1.75, "flame_col": Color(1.00, 0.56, 0.16)},
	"pine_logs":       {"id": "pine_logs",       "name": "Highland Pine Fire",       "min_level": 22, "burn_s": 150.0, "cook_bonus": 0.05, "speed_mult": 1.12, "light_xp": 54,  "stoke_xp": 40,  "stoke_s": 1.85, "flame_col": Color(1.00, 0.50, 0.14)},
	"willow_logs":     {"id": "willow_logs",     "name": "Silver Willow Fire",       "min_level": 35, "burn_s": 185.0, "cook_bonus": 0.08, "speed_mult": 1.18, "light_xp": 78,  "stoke_xp": 58,  "stoke_s": 1.95, "flame_col": Color(1.00, 0.72, 0.28)},
	"ironbark_logs":   {"id": "ironbark_logs",   "name": "Ironbark Hearth Fire",     "min_level": 50, "burn_s": 220.0, "cook_bonus": 0.11, "speed_mult": 1.24, "light_xp": 112, "stoke_xp": 84,  "stoke_s": 2.05, "flame_col": Color(1.00, 0.44, 0.14)},
	"yew_logs":        {"id": "yew_logs",        "name": "Golden Yew Bonfire",       "min_level": 65, "burn_s": 260.0, "cook_bonus": 0.14, "speed_mult": 1.30, "light_xp": 152, "stoke_xp": 114, "stoke_s": 2.15, "flame_col": Color(1.00, 0.80, 0.24)},
	"aetherwood_logs": {"id": "aetherwood_logs", "name": "Ancient Aetherwood Flame", "min_level": 80, "burn_s": 320.0, "cook_bonus": 0.18, "speed_mult": 1.38, "light_xp": 210, "stoke_xp": 158, "stoke_s": 2.25, "flame_col": Color(0.32, 0.94, 0.98)},
}

# Kindling Pillar 2: Hearth Warmth Bonfire Buffs (10-12 min duration when resting or stoking a lit fire!)
const HEARTH_WARMTH_DB: Dictionary = {
	"birch_logs":      {"id": "birch_logs",      "name": "Cozy Embers",           "dur_s": 600.0, "buff_type": "camp_rest",    "buff_val": 0.15, "desc": "Warm firelight restores party HP & steady spirit (+15% rest recovery)."},
	"oak_logs":        {"id": "oak_logs",        "name": "Trailblazer Warmth",    "dur_s": 600.0, "buff_type": "skill_xp",     "buff_val": 0.05, "desc": "+5% Skill XP across all gathering & crafting skills (10m)."},
	"pine_logs":       {"id": "pine_logs",       "name": "Clear Skies Hearth",    "dur_s": 600.0, "buff_type": "battle_xp",    "buff_val": 0.06, "desc": "+6% Wildkin Battle XP & shrugs off rain gloom (10m)."},
	"willow_logs":     {"id": "willow_logs",     "name": "Soothing Mist",         "dur_s": 600.0, "buff_type": "post_heal",    "buff_val": 0.08, "desc": "Restores 8% HP to your party after every battle (10m)."},
	"ironbark_logs":   {"id": "ironbark_logs",   "name": "Forgefire Guard",       "dur_s": 600.0, "buff_type": "battle_def",   "buff_val": 0.06, "desc": "+6% Wildkin DEF & RES in battle (10m)."},
	"yew_logs":        {"id": "yew_logs",        "name": "Golden Canopy Aura",    "dur_s": 600.0, "buff_type": "gather_rare",  "buff_val": 0.10, "desc": "+10% Gathering Skill XP & +5% rare find odds (10m)."},
	"aetherwood_logs": {"id": "aetherwood_logs", "name": "Solara Flame Blessing", "dur_s": 720.0, "buff_type": "solara_flame", "buff_val": 0.08, "desc": "+8% Battle & Skill XP + subtle Rare Wildkin resonance (12m)."},
}

# Kindling Pillar 3: Aromatic Herb Smoke Infusions (toss herbs onto a lit campfire!)
const KINDLING_SMOKE_DB: Dictionary = {
	"ward_smoke":    {"id": "ward_smoke",    "name": "Ward Smoke",    "min_level": 15, "dur_s": 300.0, "xp": 34, "herbs": ["silvermint_leaf", "sunberries"], "herb_qty": 1, "desc": "Calms weak common wild encounters for 5m so you can travel peacefully."},
	"ember_incense": {"id": "ember_incense", "name": "Ember Incense", "min_level": 30, "dur_s": 300.0, "xp": 58, "herbs": ["golden_lavender", "sunberries"], "herb_qty": 1, "desc": "Fragrant ember smoke gently attracts Ember & rarer Wildkin for 5m."},
}

# ==============================================================================
# HUNTING SKILL SYSTEM (Lv. 1 -> Lv. 99): BOWS, ARROWS, TRAPS, BAITS & WILD PREY
# ==============================================================================
const HUNTING_BOW_TIERS: Array[Dictionary] = [
	{"id": "ashwood_shortbow",    "name": "Ashwood Shortbow",    "tier": 1, "min_level": 1,  "price": 0,     "power": 12, "range_m": 8.8,  "aim_bonus": 0.00, "crit": 0.08, "accent": Color(0.68, 0.52, 0.34)},
	{"id": "willow_hunting_bow",  "name": "Willow Hunting Bow",  "tier": 2, "min_level": 10, "price": 240,   "power": 18, "range_m": 9.6,  "aim_bonus": 0.05, "crit": 0.12, "accent": Color(0.58, 0.66, 0.44)},
	{"id": "birch_recurve_bow",   "name": "Birch Recurve Bow",   "tier": 3, "min_level": 20, "price": 780,   "power": 26, "range_m": 10.4, "aim_bonus": 0.10, "crit": 0.16, "accent": Color(0.84, 0.78, 0.64)},
	{"id": "oak_longbow",         "name": "Sunmeadow Oak Longbow","tier": 4,"min_level": 30, "price": 1850,  "power": 35, "range_m": 11.2, "aim_bonus": 0.15, "crit": 0.20, "accent": Color(0.76, 0.56, 0.28)},
	{"id": "pine_composite_bow",  "name": "Pine Composite Bow",  "tier": 5, "min_level": 40, "price": 3600,  "power": 46, "range_m": 12.0, "aim_bonus": 0.20, "crit": 0.24, "accent": Color(0.60, 0.46, 0.30)},
	{"id": "ironbark_warbow",     "name": "Ironbark Warbow",     "tier": 6, "min_level": 50, "price": 6800,  "power": 60, "range_m": 12.8, "aim_bonus": 0.25, "crit": 0.28, "accent": Color(0.58, 0.30, 0.24)},
	{"id": "yew_greatbow",        "name": "Golden Yew Greatbow", "tier": 7, "min_level": 65, "price": 14500, "power": 78, "range_m": 13.6, "aim_bonus": 0.32, "crit": 0.34, "accent": Color(0.92, 0.74, 0.26)},
	{"id": "solara_sovereign_bow","name": "Solara Sovereign Bow","tier": 8, "min_level": 80, "price": 32000, "power": 98, "range_m": 14.5, "aim_bonus": 0.40, "crit": 0.42, "accent": Color(0.36, 0.92, 0.96)},
]

const HUNTING_ARROW_TIERS: Array[Dictionary] = [
	{"id": "flint_arrows",          "name": "Flint Arrows",          "tier": 1, "min_level": 1,  "price": 2,  "power": 8,  "pierce": 1, "perfected_chance": 0.08},
	{"id": "copperhead_arrows",     "name": "Copperhead Arrows",     "tier": 2, "min_level": 10, "price": 5,  "power": 14, "pierce": 2, "perfected_chance": 0.16},
	{"id": "bronze_bodkin_arrows",  "name": "Bronze Bodkin Arrows",  "tier": 3, "min_level": 20, "price": 10, "power": 22, "pierce": 3, "perfected_chance": 0.26},
	{"id": "iron_broadhead_arrows", "name": "Iron Broadhead Arrows", "tier": 4, "min_level": 30, "price": 18, "power": 32, "pierce": 4, "perfected_chance": 0.38},
	{"id": "steel_barbed_arrows",   "name": "Steel Barbed Arrows",   "tier": 5, "min_level": 45, "price": 32, "power": 46, "pierce": 5, "perfected_chance": 0.50},
	{"id": "mythril_piercer_arrows","name": "Mythril Piercer Arrows","tier": 6, "min_level": 60, "price": 56, "power": 64, "pierce": 6, "perfected_chance": 0.62},
	{"id": "solara_sunfire_arrows", "name": "Solara Sunfire Arrows", "tier": 7, "min_level": 75, "price": 95, "power": 84, "pierce": 7, "perfected_chance": 0.72},
]

const HUNTING_TRAP_TIERS: Array[Dictionary] = [
	{"id": "twig_snare",           "name": "Twig Snare",           "tier": 1, "min_level": 8,  "price": 35,   "targets": ["rabbit"],              "catch_s": 45.0, "base_rate": 0.72, "xp": 38,  "pristine_bonus": 0.00, "preferred_diet": "herb"},
	{"id": "woven_box_trap",       "name": "Woven Box Trap",       "tier": 2, "min_level": 18, "price": 110,  "targets": ["rabbit"],              "catch_s": 40.0, "base_rate": 0.88, "xp": 62,  "pristine_bonus": 0.25, "preferred_diet": "herb"},
	{"id": "reed_frog_trap",       "name": "Reed Frog Trap",       "tier": 3, "min_level": 25, "price": 220,  "targets": ["river_frog"],          "catch_s": 42.0, "base_rate": 0.80, "xp": 85,  "pristine_bonus": 0.00, "preferred_diet": "insect", "requires_water_edge": true},
	{"id": "cord_trail_snare",     "name": "Cord Trail Snare",     "tier": 4, "min_level": 32, "price": 340,  "targets": ["doe", "buck", "boar"], "catch_s": 65.0, "base_rate": 0.76, "xp": 118, "pristine_bonus": 0.15, "preferred_diet": "fruit"},
	{"id": "ironjaw_wolf_snare",   "name": "Ironjaw Wolf Snare",   "tier": 5, "min_level": 48, "price": 860,  "targets": ["wolf", "boar"],        "catch_s": 75.0, "base_rate": 0.74, "xp": 185, "pristine_bonus": 0.15, "preferred_diet": "meat"},
	{"id": "reinforced_bear_cage", "name": "Reinforced Bear Cage", "tier": 6, "min_level": 62, "price": 1950, "targets": ["bear"],                "catch_s": 90.0, "base_rate": 0.78, "xp": 290, "pristine_bonus": 0.25, "preferred_diet": "fish_meat"},
]

const HUNTING_BAIT_DB: Dictionary = {
	"river_worm":       {"id": "river_worm",       "diet": "insect",    "rate_bonus": 0.12, "speed_mult": 1.12},
	"cricket_hopper":   {"id": "cricket_hopper",   "diet": "insect",    "rate_bonus": 0.18, "speed_mult": 1.18},
	"honey_grub":       {"id": "honey_grub",       "diet": "insect",    "rate_bonus": 0.24, "speed_mult": 1.24},
	"sunberries":       {"id": "sunberries",       "diet": "herb",      "rate_bonus": 0.12, "speed_mult": 1.10},
	"crisp_sunapple":   {"id": "crisp_sunapple",   "diet": "fruit",     "rate_bonus": 0.18, "speed_mult": 1.15},
	"blossom_peach":    {"id": "blossom_peach",    "diet": "fruit",     "rate_bonus": 0.24, "speed_mult": 1.22},
	"silvermint_leaf":  {"id": "silvermint_leaf",  "diet": "herb",      "rate_bonus": 0.16, "speed_mult": 1.15},
	"brook_perch":      {"id": "brook_perch",      "diet": "fish_meat", "rate_bonus": 0.16, "speed_mult": 1.12},
	"silver_trout":     {"id": "silver_trout",     "diet": "fish_meat", "rate_bonus": 0.20, "speed_mult": 1.18},
	"crimson_salmon":   {"id": "crimson_salmon",   "diet": "fish_meat", "rate_bonus": 0.28, "speed_mult": 1.28},
	"raw_rabbit":       {"id": "raw_rabbit",       "diet": "meat",      "rate_bonus": 0.18, "speed_mult": 1.15},
	"raw_venison":      {"id": "raw_venison",      "diet": "meat",      "rate_bonus": 0.24, "speed_mult": 1.24},
}

const HUNTING_USE_TIMING_BAR: bool = false # Toggle: false = OSRS-style click-to-shoot % accuracy; true = interactive timing bar!

const HUNTING_PREY_DB: Dictionary = {
	"rabbit":     {"id": "rabbit",     "name": "Meadow Rabbit",       "min_level": 1,  "hp": 18,  "armor": 1, "xp": 32,  "meat": "raw_rabbit",      "pelt": "rabbit_pelt",     "trophy": "",                    "rare": "lucky_rabbits_foot"},
	"doe":        {"id": "doe",        "name": "Woodland Doe",        "min_level": 8,  "hp": 34,  "armor": 2, "xp": 74,  "meat": "raw_venison",     "pelt": "soft_deerskin",   "trophy": "",                    "rare": ""},
	"buck":       {"id": "buck",       "name": "Antlered Stag",       "min_level": 16, "hp": 52,  "armor": 3, "xp": 120, "meat": "raw_venison",     "pelt": "soft_deerskin",   "trophy": "stag_antlers",        "rare": ""},
	"boar":       {"id": "boar",       "name": "Nocturnal Wild Boar", "min_level": 24, "hp": 66,  "armor": 3, "xp": 142, "meat": "raw_boar_shank",  "pelt": "coarse_boar_hide","trophy": "boar_tusks",          "rare": ""},
	"river_frog": {"id": "river_frog", "name": "River Frog",          "min_level": 25, "hp": 0,   "armor": 0, "xp": 85,  "meat": "",                "pelt": "live_river_frog", "trophy": "",                    "rare": "golden_bullfrog", "trap_only": true},
	"wolf":       {"id": "wolf",       "name": "Wild Gray Wolf",      "min_level": 34, "hp": 76,  "armor": 4, "xp": 168, "meat": "raw_wolf_haunch", "pelt": "sturdy_wolf_pelt","trophy": "",                    "rare": "pristine_wolf_fang"},
	"ghost_stag": {"id": "ghost_stag", "name": "Royal Crowned Stag",  "min_level": 45, "hp": 112, "armor": 5, "xp": 360, "meat": "raw_venison",     "pelt": "soft_deerskin",   "trophy": "royal_crown_antlers", "rare": ""},
	"bear":       {"id": "bear",       "name": "Wild Brown Bear",     "min_level": 50, "hp": 126, "armor": 5, "xp": 255, "meat": "raw_bear_steak",  "pelt": "thick_bear_hide", "trophy": "",                    "rare": "grizzly_claw"},
}

const COOKING_RECIPES: Array[Dictionary] = [
	{"id": "cooked_minnow_skewer",    "name": "Pan-Seared Minnow Skewer",   "category": "snack", "min_level": 1,  "no_burn_level": 18, "xp": 28,  "cook_s": 1.65, "ingredients": {"sunmeadow_minnow": 1}, "summary": "Holdable Auto-Heal (+25 HP at ≤50% HP) or Use on any Wildkin • 7 G"},
	{"id": "cooked_sunberry_jam",     "name": "Sunberry Campfire Jam",      "category": "snack", "min_level": 5,  "no_burn_level": 22, "xp": 36,  "cook_s": 1.75, "ingredients": {"sunberries": 2}, "summary": "Holdable Auto-Heal (+35 HP at ≤50% HP) or Use on any Wildkin • 16 G"},
	{"id": "cooked_herb_perch",       "name": "Herb-Crusted Perch",         "category": "snack", "min_level": 8,  "no_burn_level": 26, "xp": 44,  "cook_s": 1.80, "ingredients": {"brook_perch": 1}, "summary": "Holdable Auto-Heal (+45 HP at ≤50% HP) or Use on any Wildkin • 13 G"},
	{"id": "cooked_sunapple_pie",     "name": "Warm Sunapple Pie",          "category": "snack", "min_level": 14, "no_burn_level": 32, "xp": 58,  "cook_s": 1.90, "ingredients": {"crisp_sunapple": 1, "sunberries": 1}, "summary": "Holdable Auto-Heal (+62 HP at ≤50% HP) or Use on any Wildkin • 28 G"},
	{"id": "cooked_sunberry_cider",   "name": "Warm Sunberry Cider",        "category": "drink", "min_level": 15, "no_burn_level": 34, "xp": 62,  "cook_s": 1.90, "ingredients": {"sunberries": 2, "water_bucket": 1}, "summary": "Drink Slot: +30 HP & +4 Move Uses + DRINK BUFF (5m): +8% Wildkin Battle XP • 34 G"},
	{"id": "cooked_roast_trout",      "name": "Hearth-Roasted Trout",       "category": "snack", "min_level": 18, "no_burn_level": 36, "xp": 68,  "cook_s": 1.95, "ingredients": {"silver_trout": 1}, "summary": "Holdable Auto-Heal (+68 HP at ≤50% HP) or Use on any Wildkin • 22 G"},
	{"id": "cooked_chanterelle_stew", "name": "Woodland Chanterelle Stew",  "category": "buff",  "min_level": 24, "no_burn_level": 44, "xp": 86,  "cook_s": 2.05, "ingredients": {"woodland_chanterelle": 2, "water_bucket": 1}, "summary": "Food Buff Meal: +55 HP + FOOD BUFF (5m): +12% Fishing Bite & Trophy • 42 G"},
	{"id": "cooked_honey_bass",       "name": "Honey-Glazed Bass",          "category": "snack", "min_level": 28, "no_burn_level": 48, "xp": 95,  "cook_s": 2.05, "ingredients": {"largemouth_bass": 1}, "summary": "Holdable Auto-Heal (+95 HP at ≤50% HP) or Use on any Wildkin • 34 G"},
	{"id": "cooked_silvermint_tea",   "name": "Silvermint Focus Tea",       "category": "drink", "min_level": 34, "no_burn_level": 54, "xp": 118, "cook_s": 2.10, "ingredients": {"silvermint_leaf": 2, "water_bucket": 1}, "summary": "Drink Slot: +45 HP & +5 Move Uses + DRINK BUFF (5m): +12% WC & Harvest • 60 G"},
	{"id": "cooked_golden_carp",      "name": "Golden Carp Fillet",         "category": "fish",  "min_level": 40, "no_burn_level": 60, "xp": 132, "cook_s": 2.15, "ingredients": {"golden_carp": 1}, "summary": "Holdable Auto-Heal (+125 HP at ≤50% HP) or Turn Heal on any Wildkin • 50 G"},
	{"id": "cooked_lavender_elixir",  "name": "Golden Lavender Cider",      "category": "drink", "min_level": 46, "no_burn_level": 66, "xp": 158, "cook_s": 2.20, "ingredients": {"golden_lavender": 1, "blossom_peach": 1, "water_bucket": 1}, "summary": "Drink Slot: +60 HP & +8 Move Uses + DRINK BUFF (5m): +15% Harvest & +10% Battle XP • 92 G"},
	{"id": "cooked_smoked_pike",      "name": "Smoked River Pike",          "category": "fish",  "min_level": 52, "no_burn_level": 72, "xp": 175, "cook_s": 2.25, "ingredients": {"river_pike": 1}, "summary": "Turn Meal: Restores 155 HP to any chosen Wildkin • 68 G"},
	{"id": "cooked_salmon_jerky",     "name": "Spiced Salmon Travel Jerky", "category": "snack", "min_level": 56, "no_burn_level": 76, "xp": 198, "cook_s": 2.25, "ingredients": {"river_pike": 1, "hearth_spices": 1}, "summary": "Holdable Auto-Heal (+155 HP at ≤50% HP) or Use on any Wildkin • 88 G"},
	{"id": "cooked_glowcap_broth",    "name": "Glowcap Miner's Broth",      "category": "drink", "min_level": 58, "no_burn_level": 78, "xp": 208, "cook_s": 2.30, "ingredients": {"twilight_glowcap": 2, "water_bucket": 1}, "summary": "Drink Slot: +75 HP & +10 Move Uses + DRINK BUFF (5m): +15% Mining & Gems • 145 G"},
	{"id": "cooked_catfish_platter",  "name": "Blackened Catfish Platter",  "category": "fish",  "min_level": 64, "no_burn_level": 84, "xp": 225, "cook_s": 2.35, "ingredients": {"channel_catfish": 1}, "summary": "Turn Meal: Restores 195 HP to any chosen Wildkin • 96 G"},
	{"id": "cooked_starberry_tart",   "name": "Starberry Blossom Tart",     "category": "buff",  "min_level": 72, "no_burn_level": 90, "xp": 275, "cook_s": 2.40, "ingredients": {"starberry": 1, "blossom_peach": 1, "farm_eggs": 1, "farmstead_cream": 1}, "summary": "Food Buff Meal: Full Heal + FOOD BUFF (6m): +12% Gathering XP • 190 G"},
	{"id": "cooked_cedar_salmon",     "name": "Cedar-Planked Salmon",       "category": "fish",  "min_level": 76, "no_burn_level": 93, "xp": 285, "cook_s": 2.45, "ingredients": {"crimson_salmon": 1}, "summary": "Turn Meal: Restores 240 HP to any chosen Wildkin • 130 G"},
	{"id": "cooked_starberry_crisp",  "name": "Golden Starberry Trail Crisp","category": "snack","min_level": 78, "no_burn_level": 94, "xp": 310, "cook_s": 2.45, "ingredients": {"starberry": 1, "wheat_flour": 1, "wildflower_honey": 1}, "summary": "Holdable Auto-Heal (+215 HP at ≤50% HP) or Use on any Wildkin • 165 G"},
	{"id": "cooked_sturgeon_feast",   "name": "Royal Solara Sturgeon Feast","category": "fish",  "min_level": 90, "no_burn_level": 99, "xp": 440, "cook_s": 2.60, "ingredients": {"solara_sturgeon": 1, "aetherbloom_petal": 1}, "summary": "Turn Feast: Full Party Heal + FOOD BUFF (8m): +15% ALL Gathering Skills • 310 G"},
	# Hunting Game Meat Campfire Recipes!
	{"id": "cooked_roast_rabbit",     "name": "Campfire Roast Rabbit",      "category": "snack", "min_level": 6,  "no_burn_level": 24, "xp": 42,  "cook_s": 1.80, "ingredients": {"raw_rabbit": 1}, "summary": "Holdable Auto-Heal (+42 HP at ≤50% HP) or Use on any Wildkin • 16 G"},
	{"id": "cooked_venison_roast",    "name": "Herb-Crusted Venison",       "category": "buff",  "min_level": 20, "no_burn_level": 40, "xp": 82,  "cook_s": 2.00, "ingredients": {"raw_venison": 1}, "summary": "Food Buff Meal: +82 HP + FOOD BUFF (5m): +10% Hunting Aim & Traps • 38 G"},
	{"id": "cooked_boar_roast",       "name": "Glazed Boar Hearth Shank",   "category": "snack", "min_level": 30, "no_burn_level": 50, "xp": 106, "cook_s": 2.10, "ingredients": {"raw_boar_shank": 1}, "summary": "Holdable Auto-Heal (+102 HP at ≤50% HP) or Use on any Wildkin • 48 G"},
	{"id": "cooked_wolf_jerky",       "name": "Smoked Trail Jerky",         "category": "snack", "min_level": 38, "no_burn_level": 58, "xp": 128, "cook_s": 2.15, "ingredients": {"raw_wolf_haunch": 1}, "summary": "Holdable Auto-Heal (+115 HP at ≤50% HP) or Use on any Wildkin • 56 G"},
	{"id": "cooked_bear_steak",       "name": "Hearty Bear Hearth Steak",   "category": "buff",  "min_level": 54, "no_burn_level": 76, "xp": 195, "cook_s": 2.30, "ingredients": {"raw_bear_steak": 1}, "summary": "Food Buff Meal: +185 HP + FOOD BUFF (6m): +10% All Gathering XP • 94 G"},
	# Miller Pip's Pantry Hearth Baking & Seasoning Recipes!
	{"id": "cooked_hearth_bread",     "name": "Golden Hearth Bread",        "category": "snack", "min_level": 3,  "no_burn_level": 20, "xp": 32,  "cook_s": 1.70, "ingredients": {"wheat_flour": 1, "fresh_butter": 1}, "summary": "Holdable Auto-Heal (+38 HP at ≤50% HP) or Use on any Wildkin • 24 G"},
	{"id": "cooked_oat_porridge",     "name": "Honeyed Oat Porridge",       "category": "buff",  "min_level": 10, "no_burn_level": 28, "xp": 48,  "cook_s": 1.85, "ingredients": {"wild_oats": 1, "wildflower_honey": 1, "water_bucket": 1}, "summary": "Food Buff Meal: +54 HP + FOOD BUFF (5m): +10% Mining Speed & Gems • 34 G"},
	{"id": "cooked_honey_pie",        "name": "Honey-Glazed Sunapple Pie",  "category": "snack", "min_level": 22, "no_burn_level": 42, "xp": 84,  "cook_s": 2.00, "ingredients": {"wheat_flour": 1, "crisp_sunapple": 1, "wildflower_honey": 1, "farm_eggs": 1}, "summary": "Holdable Auto-Heal (+90 HP at ≤50% HP) or Use on any Wildkin • 58 G"},
	{"id": "cooked_spiced_venison",   "name": "Spiced Butter Venison",      "category": "buff",  "min_level": 32, "no_burn_level": 52, "xp": 115, "cook_s": 2.10, "ingredients": {"raw_venison": 1, "fresh_butter": 1, "hearth_spices": 1}, "summary": "Food Buff Meal: +120 HP + FOOD BUFF (6m): +12% Hunting Aim & Traps • 68 G"},
	# Barn Keeper Martha's Dairy & Egg Hearth Recipes!
	{"id": "cooked_farmhouse_omelet", "name": "Farmhouse Herb Omelet",      "category": "snack", "min_level": 4,  "no_burn_level": 21, "xp": 34,  "cook_s": 1.72, "ingredients": {"farm_eggs": 2, "fresh_milk": 1}, "summary": "Holdable Auto-Heal (+40 HP at ≤50% HP) or Use on any Wildkin • 28 G"},
	{"id": "cooked_sunberry_pancakes","name": "Sunberry Honey Pancakes",    "category": "buff",  "min_level": 12, "no_burn_level": 30, "xp": 54,  "cook_s": 1.85, "ingredients": {"wheat_flour": 1, "farm_eggs": 1, "fresh_milk": 1, "sunberries": 1}, "summary": "Food Buff Meal: +60 HP + FOOD BUFF (5m): +10% WC & Harvest Speed • 42 G"},
	{"id": "cooked_cheddar_chowder",  "name": "Creamy River Perch Chowder", "category": "buff",  "min_level": 16, "no_burn_level": 35, "xp": 64,  "cook_s": 1.92, "ingredients": {"brook_perch": 1, "fresh_milk": 1, "aged_cheddar": 1}, "summary": "Food Buff Meal: +72 HP + FOOD BUFF (5m): +10% Fishing Bite & Trophy • 50 G"},
	{"id": "cooked_cream_custard",    "name": "Peach Blossom Cream Custard","category": "snack", "min_level": 26, "no_burn_level": 46, "xp": 92,  "cook_s": 2.02, "ingredients": {"blossom_peach": 1, "farm_eggs": 2, "farmstead_cream": 1}, "summary": "Holdable Auto-Heal (+105 HP at ≤50% HP) or Use on any Wildkin • 76 G"},
	{"id": "cooked_cheddar_venison_pie","name": "Savory Venison & Cheddar Pie","category": "buff","min_level": 44, "no_burn_level": 64, "xp": 152, "cook_s": 2.18, "ingredients": {"raw_venison": 1, "wheat_flour": 1, "farm_eggs": 1, "aged_cheddar": 1}, "summary": "Food Buff Meal: +150 HP + FOOD BUFF (6m): +12% Hunting Aim & Traps • 115 G"},
]

# ==============================================================================
# KINDLING FIRESTRIKER TOOLS (7 Progressive Animated Fire-Starting Tools, Lv.1->88!)
# ==============================================================================
const FIRESTRIKER_ORDER: Array[String] = [
	"flint_dry_moss", "iron_strike_steel", "brass_tinderbox",
	"spark_wheel_striker", "stormflint_igniter", "emberglass_sun_lens", "solara_hearthstone"
]
const FIRESTRIKER_DB: Dictionary = {
	"flint_dry_moss":      {"id": "flint_dry_moss",      "tier": 1, "name": "Flint & Dry Moss",    "min_level": 1,  "ignite_s": 11.5, "burn_bonus": 0.00, "charcoal_bonus": 0.00, "cook_bonus": 0.00, "hearth_extra_s": 0.0,   "rain_tier": 0, "fx": "flint_moss",   "spark_col": Color(1.0, 0.72, 0.25), "desc": "Tier 1 Firestriker (Lv.1) — Knapped flint & dry moss bundle. ~11.5s base ignite."},
	"iron_strike_steel":   {"id": "iron_strike_steel",   "tier": 2, "name": "Iron Strike-Steel",   "min_level": 12, "ignite_s": 9.2,  "burn_bonus": 0.08, "charcoal_bonus": 0.00, "cook_bonus": 0.00, "hearth_extra_s": 0.0,   "rain_tier": 0, "fx": "iron_steel",   "spark_col": Color(1.0, 0.84, 0.42), "desc": "Tier 2 Firestriker (Lv.12) — Hand-forged C-striker. ~9.2s ignite • +8% Burn Duration."},
	"brass_tinderbox":     {"id": "brass_tinderbox",     "tier": 3, "name": "Brass Tinderbox",     "min_level": 25, "ignite_s": 7.4,  "burn_bonus": 0.14, "charcoal_bonus": 0.05, "cook_bonus": 0.00, "hearth_extra_s": 0.0,   "rain_tier": 1, "fx": "brass_box",    "spark_col": Color(1.0, 0.60, 0.18), "desc": "Tier 3 Firestriker (Lv.25) — Charcloth brass box. ~7.4s ignite • +14% Burn • Rain-resistant!"},
	"spark_wheel_striker": {"id": "spark_wheel_striker", "tier": 4, "name": "Spark-Wheel Striker", "min_level": 40, "ignite_s": 5.6,  "burn_bonus": 0.20, "charcoal_bonus": 0.10, "cook_bonus": 0.01, "hearth_extra_s": 0.0,   "rain_tier": 1, "fx": "spark_wheel",  "spark_col": Color(1.0, 0.90, 0.35), "desc": "Tier 4 Firestriker (Lv.40) — Mechanical flint wheel. ~5.6s ignite • +20% Burn • +10% Charcoal!"},
	"stormflint_igniter":  {"id": "stormflint_igniter",  "tier": 5, "name": "Stormflint Igniter",  "min_level": 56, "ignite_s": 4.0,  "burn_bonus": 0.26, "charcoal_bonus": 0.15, "cook_bonus": 0.02, "hearth_extra_s": 30.0,  "rain_tier": 2, "fx": "stormflint",   "spark_col": Color(0.45, 0.86, 1.0), "desc": "Tier 5 Firestriker (Lv.56) — Thunderstone striker. ~4.0s ignite • Lights in Heavy Storms • +26% Burn!"},
	"emberglass_sun_lens": {"id": "emberglass_sun_lens", "tier": 6, "name": "Emberglass Sun-Lens", "min_level": 72, "ignite_s": 2.7,  "burn_bonus": 0.34, "charcoal_bonus": 0.20, "cook_bonus": 0.03, "hearth_extra_s": 60.0,  "rain_tier": 2, "fx": "sun_lens",     "spark_col": Color(1.0, 0.94, 0.56), "desc": "Tier 6 Firestriker (Lv.72) — Focusing sun-crystal lens. ~2.7s ignite • +34% Burn • +3% Cook Protect!"},
	"solara_hearthstone":  {"id": "solara_hearthstone",  "tier": 7, "name": "Solara Hearthstone",  "min_level": 88, "ignite_s": 1.6,  "burn_bonus": 0.42, "charcoal_bonus": 0.25, "cook_bonus": 0.04, "hearth_extra_s": 120.0, "rain_tier": 2, "fx": "solara_stone", "spark_col": Color(1.0, 0.82, 0.24), "desc": "Tier 7 Master Igniter (Lv.88) — Eternal sun-ember lantern. ~1.6s ignite • +42% Burn • +2m Hearth Buff!"},
}

# ==============================================================================
# ALCHEMY SKILL RECIPES (16 Distinct Potions, Remedies, Battle Tonics & Revives!)
# ==============================================================================
const ALCHEMY_RECIPES: Array[Dictionary] = [
	{"id": "alchemy_antidote_vial",   "name": "Antidote Vial",          "category": "remedy", "min_level": 1,  "xp": 32,  "ingredients": {"silvermint_leaf": 1, "water_bucket": 1}, "summary": "Status Remedy: Cures Poison / Toxic in or out of battle • 18 G"},
	{"id": "alchemy_cave_hush_vial",  "name": "Cavern Hush Vial",       "category": "utility","min_level": 6,  "xp": 40,  "ingredients": {"silvermint_leaf": 1, "copper_ore": 1, "water_bucket": 1}, "summary": "Cave Potion (8m): Reduces cave Wildkin encounter rate by 40%! • 24 G"},
	{"id": "alchemy_cooling_salve",   "name": "Cooling Ember Salve",    "category": "remedy", "min_level": 8,  "xp": 46,  "ingredients": {"sunberries": 1, "silvermint_leaf": 1, "water_bucket": 1}, "summary": "Status Remedy: Soothes Scorched / Burn + restores 15 HP • 26 G"},
	{"id": "alchemy_echo_lure_vial",  "name": "Echo Lure Vial",         "category": "utility","min_level": 10, "xp": 52,  "ingredients": {"sunberries": 1, "tin_ore": 1, "water_bucket": 1}, "summary": "Cave Potion (8m): Increases cave Wildkin encounter rate by +50%! • 32 G"},
	{"id": "alchemy_brawler_tonic",   "name": "Brawler's Tonic",        "category": "combat", "min_level": 12, "xp": 58,  "ingredients": {"crisp_sunapple": 1, "hearth_spices": 1, "water_bucket": 1}, "summary": "Battle Tonic: Grants +1 ATK stage to your active Wildkin (non-stacking) • 34 G"},
	{"id": "alchemy_focus_drops",     "name": "Clarity Focus Drops",    "category": "remedy", "min_level": 16, "xp": 66,  "ingredients": {"woodland_chanterelle": 1, "water_bucket": 1}, "summary": "Status Remedy: Clears Drowsy / Stunned / Confused immediately • 38 G"},
	{"id": "alchemy_aegis_draught",   "name": "Ironbark Aegis Draught", "category": "combat", "min_level": 18, "xp": 74,  "ingredients": {"seasoned_charcoal": 1, "silvermint_leaf": 1, "water_bucket": 1}, "summary": "Battle Tonic: Grants +1 DEF stage to your active Wildkin (non-stacking) • 44 G"},
	{"id": "alchemy_calm_scent",      "name": "Calm Resonance Scent",   "category": "utility","min_level": 20, "xp": 82,  "ingredients": {"blossom_peach": 1, "silvermint_leaf": 1, "water_bucket": 1}, "summary": "Capture Utility: Boosts Bond Crystal resonance by +10% for this battle! • 52 G"},
	{"id": "alchemy_deep_ward_tonic", "name": "Deep Ward Tonic",        "category": "utility","min_level": 22, "xp": 90,  "ingredients": {"silvermint_leaf": 2, "iron_ore": 1, "seasoned_charcoal": 1, "water_bucket": 1}, "summary": "Cave Potion (10m): Reduces cave Wildkin encounter rate by 70%! • 58 G"},
	{"id": "alchemy_aether_focus",    "name": "Aether Focus Draught",   "category": "combat", "min_level": 24, "xp": 94,  "ingredients": {"woodland_chanterelle": 1, "wildflower_honey": 1, "water_bucket": 1}, "summary": "Battle Tonic: Grants +1 SPI stage to your active Wildkin (non-stacking) • 58 G"},
	{"id": "alchemy_cavern_call_brew","name": "Cavern Call Brew",       "category": "utility","min_level": 26, "xp": 102, "ingredients": {"wildflower_honey": 1, "iron_ore": 1, "woodland_chanterelle": 1, "water_bucket": 1}, "summary": "Cave Potion (10m): Increases cave Wildkin encounter rate by +100%! • 66 G"},
	{"id": "alchemy_wayfarer_mist",   "name": "Warden's Ward Mist",   "category": "utility","min_level": 28, "xp": 108, "ingredients": {"silvermint_leaf": 2, "seasoned_charcoal": 1, "water_bucket": 1}, "summary": "Overworld Potion (6m): Calms weaker wild encounters while exploring! • 64 G"},
	{"id": "alchemy_ward_vial",       "name": "Spirit Ward Vial",       "category": "combat", "min_level": 30, "xp": 116, "ingredients": {"golden_lavender": 1, "water_bucket": 1}, "summary": "Battle Tonic: Grants +1 RES stage to your active Wildkin (non-stacking) • 68 G"},
	{"id": "alchemy_fleetfoot_vial",  "name": "Fleetfoot Gale Vial",    "category": "combat", "min_level": 36, "xp": 134, "ingredients": {"golden_lavender": 1, "wildflower_honey": 1, "water_bucket": 1}, "summary": "Battle Tonic: Grants +1 SPD stage to your active Wildkin (non-stacking) • 78 G"},
	{"id": "alchemy_tracker_draught", "name": "Hunter's Tracker Brew",  "category": "utility","min_level": 38, "xp": 146, "ingredients": {"rabbit_pelt": 1, "golden_lavender": 1, "water_bucket": 1}, "summary": "Overworld Potion (10m): +10% Rare Wildlife & Trophy Drop Odds! • 92 G"},
	{"id": "alchemy_silent_depths_elixir", "name": "Silent Depths Elixir", "category": "utility","min_level": 38, "xp": 152, "ingredients": {"golden_lavender": 1, "silver_ore": 1, "seasoned_charcoal": 1, "water_bucket": 1}, "summary": "Cave Potion (12m): -100% Cave Encounters — totally peaceful mining! • 104 G"},
	{"id": "alchemy_panacea_draught", "name": "Solara Panacea Draught", "category": "remedy", "min_level": 42, "xp": 168, "ingredients": {"golden_lavender": 1, "blossom_peach": 1, "seasoned_charcoal": 1, "water_bucket": 1}, "summary": "Master Remedy: Cures ANY status ailment & restores +40 HP • 110 G"},
	{"id": "alchemy_abyssal_beacon_elixir", "name": "Abyssal Beacon Elixir", "category": "utility","min_level": 44, "xp": 178, "ingredients": {"uncut_sunquartz": 1, "gold_ore": 1, "golden_lavender": 1, "water_bucket": 1}, "summary": "Cave Potion (12m): +175% Cave Encounters & boosts Rare Cave Wildkin odds! • 136 G"},
	{"id": "alchemy_lure_elixir",     "name": "Aether Lure Elixir",     "category": "utility","min_level": 48, "xp": 195, "ingredients": {"uncut_sunquartz": 1, "golden_lavender": 1, "seasoned_charcoal": 1, "water_bucket": 1}, "summary": "Overworld Potion (8m): Draws rarer & higher-tier Wildkin encounters! • 145 G"},
	{"id": "alchemy_titan_draught",   "name": "Titan's Guard Draught",  "category": "combat", "min_level": 54, "xp": 228, "ingredients": {"twilight_glowcap": 1, "stag_antlers": 1, "water_bucket": 1}, "summary": "Elite Battle Tonic: Grants +1 ATK & +1 DEF stage simultaneously! • 175 G"},
	{"id": "alchemy_revival_draught", "name": "Solara Revival Draught", "category": "revive", "min_level": 60, "xp": 265, "ingredients": {"twilight_glowcap": 1, "pristine_wolf_fang": 1, "water_bucket": 1}, "summary": "Revival Potion: Revives a fainted Wildkin to 50% HP in or out of battle! • 220 G"},
	{"id": "alchemy_arcane_elixir",   "name": "Arcane Resonance Elixir","category": "combat", "min_level": 68, "xp": 310, "ingredients": {"uncut_sapphire": 1, "twilight_glowcap": 1, "water_bucket": 1}, "summary": "Elite Battle Tonic: Grants +1 SPI & +1 RES stage simultaneously! • 260 G"},
	{"id": "alchemy_phoenix_elixir",  "name": "Phoenix Solara Elixir",  "category": "revive", "min_level": 85, "xp": 460, "ingredients": {"aetherbloom_petal": 1, "uncut_amethyst": 1, "grizzly_claw": 1, "water_bucket": 1}, "summary": "Apex Revival Potion: Revives a fainted Wildkin to 100% HP & clears all status! • 480 G"},
]

# ==============================================================================
# TOWNSFOLK & ROUTE NPC TRAINER CHALLENGERS -> FAVOR QUESTS -> 24H REMATCHES!
# ==============================================================================
const TRAINER_REMATCH_COOLDOWN_S: float = 86400.0 # 24 real-world hours
const TRAINER_CHALLENGER_DB: Dictionary = {
	"farmhand_milo": {
		"id": "farmhand_milo", "name": "Farmhand Milo", "zone": "sunmeadow_village",
		"portrait": "res://assets/sprites/npc_hd2d/npc-farmhand-milo.png",
		"base_level": 2, "base_gold": 38,
		"team": ["pipmouse", "peepchick"],
		"challenge_lines": [
			"Hey %s! I've been training my barn-yard Wildkin between chores — want a friendly battle?",
		],
		"favors": [
			{"type": "item", "item_id": "cooked_hearth_bread", "qty": 1, "title": "Milo's Warm Loaf", "prompt": "Whoa, your Wildkin packs a real punch! Say, hauling hay has me starving — if you bake me a warm Golden Hearth Bread, I've got Gold and a Bond Shard with your name on it!", "turnin": "Still piping warm! You're a lifesaver, %s — take this Gold and Bond Shard, and let's rematch tomorrow once my team catches up!"},
			{"type": "item", "item_id": "cooked_farmhouse_omelet", "qty": 1, "title": "Milo's Barn Breakfast", "prompt": "You beat us again! Tell you what — cook me up a Farmhouse Herb Omelet and I'll trade you a fresh Bond Shard and Gold!", "turnin": "Best omelet in Sunmeadow! Here's your reward, %s — my team will be even stronger tomorrow!"},
			{"type": "wildkin", "species_id": "peepchick", "title": "Milo's Barn Helper", "prompt": "My cousin wants a cheerful Peepchick to help around his coop, and I haven't had luck bonding one. Bring me a bonded Peepchick and I'll reward you well!", "turnin": "Look at that lively little Peepchick! Take this Gold and Bond Shard, %s — I'll be ready for our next duel in a day!"},
		],
	},
	"forager_tobias": {
		"id": "forager_tobias", "name": "Forager Tobias", "zone": "sunmeadow_village",
		"portrait": "res://assets/sprites/npc_hd2d/npc-forager-tobias.png",
		"base_level": 3, "base_gold": 44,
		"team": ["twigsprout", "fluffseed"],
		"challenge_lines": [
			"Fancy testing your Wildkin against a seasoned woodland forager, %s? Let's have a quick battle!",
		],
		"favors": [
			{"type": "wildkin", "species_id": "cottontuft", "title": "Tobias's Elusive Cottontuft", "prompt": "Well fought, %s! I've been trying all week to bond with a Cottontuft in the tall grass, but they keep bolting on me. If you bond with one and bring it to me, I'll gladly part with Gold and a Bond Shard!", "turnin": "You actually bonded with a Cottontuft! I'll take great care of it — here's your Gold and Bond Shard, %s. Give me a day to train and let's go again!"},
			{"type": "item", "item_id": "cooked_sunberry_jam", "qty": 1, "title": "Tobias's Trail Jam", "prompt": "Your team keeps getting sharper! Whip me up a jar of Sunberry Campfire Jam for my foraging pack and I'll pay you in Gold and a Bond Shard.", "turnin": "Sweet as summer sun! Take this Gold and Bond Shard, %s — see you tomorrow for a rematch!"},
			{"type": "item", "item_id": "cooked_sunapple_pie", "qty": 1, "title": "Tobias's Orchard Pie", "prompt": "Another clean victory! Bring me a Warm Sunapple Pie for the trail and I'll hand over a Bond Shard and Gold.", "turnin": "Nothing beats warm sunapple pie! Here's your reward, %s!"},
		],
	},
	"scout_lena": {
		"id": "scout_lena", "name": "Scout Lena", "zone": "sunmeadow_village",
		"portrait": "res://assets/sprites/npc_hd2d/npc-scout-lena.png",
		"base_level": 3, "base_gold": 48,
		"team": ["ringkit", "peepchick"],
		"challenge_lines": [
			"Keeping sharp between patrols, %s! Care for a quick Wildkin battle right here in Sunmeadow?",
		],
		"favors": [
			{"type": "item", "item_id": "cooked_minnow_skewer", "qty": 1, "title": "Lena's Patrol Rations", "prompt": "Sharp instincts, %s! I'm heading back on watch soon — cook me a Pan-Seared Minnow Skewer and I'll reward you with Gold and a Bond Shard.", "turnin": "Crisp and hot — just what a scout needs! Here's your Gold and Bond Shard, %s. I'll train hard for our rematch tomorrow!"},
			{"type": "wildkin", "species_id": "ringkit", "title": "Lena's Scout Partner", "prompt": "You outmaneuvered us again! I'm training a second patrol scout who needs a keen-eyed Ringkit. Bond with one and bring it to me for Gold and a Bond Shard!", "turnin": "Sharp ears and bright eyes — a born scout! Thanks, %s, here's your reward!"},
			{"type": "item", "item_id": "cooked_roast_rabbit", "qty": 1, "title": "Lena's Campfire Supper", "prompt": "Impressive form! Bring me a Campfire Roast Rabbit before my night watch and I'll trade you a Bond Shard and Gold.", "turnin": "Hearty and well-seasoned! Take this Gold and Bond Shard, %s!"},
		],
	},
	"pond_angler_silas": {
		"id": "pond_angler_silas", "name": "Pond Angler Silas", "zone": "route1_timberland",
		"portrait": "res://assets/sprites/npc_hd2d/npc-angler-barnaby.png",
		"base_level": 4, "base_gold": 56,
		"team": ["puddletad", "dewsnail"],
		"challenge_lines": [
			"Quiet morning by the pond, %s — care to stretch our Wildkin's legs with a friendly lakeside battle?",
		],
		"favors": [
			{"type": "fish_size", "species_id": "brook_perch", "min_weight_lb": 0.75, "title": "Silas's Big Pond Perch", "prompt": "Fine battling! Listen, I've been casting since sunrise and only landing tiny nibblers. Catch me a Brook Perch weighing at least 0.75 lb and I'll pay you in Gold and a Bond Shard!", "turnin": "Now THAT is a proper Brook Perch! Take this Gold and Bond Shard, %s — give my water team a day to train and come back for a rematch!"},
			{"type": "item", "item_id": "cooked_herb_perch", "qty": 1, "title": "Silas's Lakeside Lunch", "prompt": "You bested my pond crew again! Cook me an Herb-Crusted Perch and I'll trade you Gold and a Bond Shard.", "turnin": "Smells incredible! Here's your Gold and Bond Shard, %s!"},
			{"type": "fish_size", "species_id": "largemouth_bass", "min_weight_lb": 2.8, "title": "Silas's Trophy Pond Bass", "prompt": "Your team's growing tough! Land me a Largemouth Bass of at least 2.8 lb and I'll hand over a rich pouch of Gold and a Bond Shard!", "turnin": "What a lunker! You've earned every coin and this Bond Shard, %s!"},
		],
	},
	"trailwarden_bram": {
		"id": "trailwarden_bram", "name": "Trailwarden Bram", "zone": "route1_timberland",
		"portrait": "res://assets/sprites/npc_hd2d/npc-herbalist-bram.png",
		"base_level": 5, "base_gold": 64,
		"team": ["ringkit", "cottontuft"],
		"challenge_lines": [
			"Word travels fast along the timber road — driving those Syndicate scouts clean off the Northern Pass took real nerve, %s! How about testing your team of Wildkin against my trail partners?" ,
		],
		"favors": [
			{"type": "wildkin", "species_id": "ringkit", "title": "Bram's Timberland Tracker", "prompt": "What a battle, %s! Since those Syndicate scouts spooked the northern bend, I could use a keen-eared Ringkit to help patrol the timber trails. Bond with one and bring it by for Gold and a Bond Shard!", "turnin": "Sharp ears and steady paws — this Ringkit's a natural trailwarden! Take this Gold and Bond Shard, %s, and come back tomorrow once my team's trained up!"},
			{"type": "item", "item_id": "cooked_roast_rabbit", "qty": 1, "title": "Bram's Trail Supper", "prompt": "Your Wildkin beat us again! Long shifts out on the timber road build up a real appetite — cook me a Campfire Roast Rabbit and I'll pay you in Gold and a Bond Shard.", "turnin": "Warm and savory — beats cold trail jerky any day! Here's your Gold and Bond Shard, %s!"},
			{"type": "wildkin", "species_id": "twigsprout", "title": "Bram's Woodland Ward", "prompt": "Your team's growing tough, %s! I'm trying to mend the trampled brush along the north ridge — bond with a Twigsprout and bring it here for Gold and a Bond Shard!", "turnin": "A lively Twigsprout — these woods will perk right back up! Take your reward, %s, and come rematch me in a day!"},
		],
	},
	"camp_scout_kestrel": {
		"id": "camp_scout_kestrel", "name": "Scout Kestrel", "zone": "route1_timberland",
		"portrait": "res://assets/sprites/npc_hd2d/npc-camp-kestrel.png",
		"base_level": 4, "base_gold": 58,
		"team": ["sootpip", "buzznib"],
		"challenge_lines": [
			"Timberland keeps your reflexes sharp, %s! How about a proper trail battle right here by camp?",
		],
		"favors": [
			{"type": "wildkin", "species_id": "pipmouse", "title": "Kestrel's Camp Forager", "prompt": "Solid battle, %s! We've been wanting a nimble Pipmouse to help sniff out hidden trail mushrooms, but they're quick. Bond with a Pipmouse and bring it here for Gold and a Bond Shard!", "turnin": "A lively Pipmouse — it'll fit right in at camp! Take this Gold and Bond Shard, %s, and come back tomorrow to test my stronger squad!"},
			{"type": "item", "item_id": "cooked_roast_rabbit", "qty": 1, "title": "Kestrel's Camp Roast", "prompt": "You took us down again! Bring me a Campfire Roast Rabbit for the camp crew and I'll reward you with Gold and a Bond Shard.", "turnin": "Roasted to perfection! Here's your Gold and Bond Shard, %s!"},
			{"type": "wildkin", "species_id": "buzznib", "title": "Kestrel's Timber Scout", "prompt": "You're getting seriously strong! Bond with a Buzznib from the woodland grass and bring it to camp for Gold and a Bond Shard.", "turnin": "Feisty little Buzznib! Take your reward, %s — see you in a day!"},
		],
	},
	"river_angler_hal": {
		"id": "river_angler_hal", "name": "River Angler Hal", "zone": "route2_willowmist",
		"portrait": "res://assets/sprites/npc_hd2d/npc-angler-hal.png",
		"base_level": 4, "base_gold": 62,
		"team": ["puddletad", "dewsnail"],
		"challenge_lines": [
			"Waiting on the river current to turn, %s — got time for a quick Wildkin battle along Willowmist bank?",
		],
		"favors": [
			{"type": "fish_size", "species_id": "silver_trout", "min_weight_lb": 2.0, "title": "Hal's Heavy River Trout", "prompt": "Ha! Clean win, %s! Say, I've been fishing this bend all day and haven't pulled a decent trout. Catch me a Silver Trout weighing at least 2.0 lb and I'll give you Gold and a Bond Shard!", "turnin": "Well I'll be — look at the heft on that Silver Trout! You've got real angler's luck, %s. Take this Gold and Bond Shard, and rematch me tomorrow!"},
			{"type": "fish_size", "species_id": "brook_perch", "min_weight_lb": 0.90, "title": "Hal's Plump Willow Perch", "prompt": "Beat my river crew again! Reel in a Brook Perch at least 0.90 lb from these waters and I'll pay you Gold and a Bond Shard.", "turnin": "That's a prime Willowmist Perch! Here's your Gold and Bond Shard, %s!"},
			{"type": "item", "item_id": "cooked_roast_trout", "qty": 1, "title": "Hal's Riverbank Supper", "prompt": "Your team's tough as driftwood! Cook me a Hearth-Roasted Trout and I'll trade you Gold and a Bond Shard.", "turnin": "Warm and flaky — hits the spot! Take your reward, %s!"},
		],
	},
	"river_scout_lena": {
		"id": "river_scout_lena", "name": "River Scout Lena", "zone": "route2_willowmist",
		"portrait": "res://assets/sprites/npc_hd2d/npc-scout-lena.png",
		"base_level": 5, "base_gold": 64,
		"team": ["twigsprout", "puddletad"],
		"challenge_lines": [
			"The Willowmist air is great for training, %s! Ready for a Wildkin battle?",
		],
		"favors": [
			{"type": "wildkin", "species_id": "puddletad", "title": "River Scout's Water Ally", "prompt": "Well played, %s! I've been trying to bond with a second Puddletad near the reeds to help check the bridge footings, with no luck. Bring me a bonded Puddletad and I'll reward you with Gold and a Bond Shard!", "turnin": "What a bright little Puddletad! Here's your Gold and Bond Shard, %s — I'll be training hard for our rematch tomorrow!"},
			{"type": "item", "item_id": "cooked_sunberry_cider", "qty": 1, "title": "Warm Cider by the River", "prompt": "Strong win! This river mist gets chilly — brew me a Warm Sunberry Cider and I'll reward you with Gold and a Bond Shard.", "turnin": "Warms you right to your boots! Take this Gold and Bond Shard, %s!"},
			{"type": "wildkin", "species_id": "dewsnail", "title": "Riverbank Dewsnail", "prompt": "You're unstoppable! Bond with a Dewsnail along the damp grass and bring it to me for Gold and a Bond Shard.", "turnin": "Gentle little Dewsnail — thank you, %s! Here's your reward!"},
		],
	},
	"forester_leo": {
		"id": "forester_leo", "name": "Forester Leo", "zone": "route3_amberleaf",
		"portrait": "res://assets/sprites/npc_hd2d/npc-apprentice-leo.png",
		"base_level": 5, "base_gold": 68,
		"team": ["sootpip", "twigsprout"],
		"challenge_lines": [
			"Taking a breather at Woodcutter's Rest, %s! Care for a lively foothills battle?",
		],
		"favors": [
			{"type": "item", "item_id": "cooked_herb_perch", "qty": 1, "title": "Leo's Foothills Meal", "prompt": "Whoa, your Wildkin didn't hold back! Hauling birch up these foothills works up an appetite — cook me an Herb-Crusted Perch and I'll trade you Gold and a Bond Shard!", "turnin": "Best trail meal I've had all week! Take this Gold and Bond Shard, %s — my team will be stronger when we duel tomorrow!"},
			{"type": "wildkin", "species_id": "sootpip", "title": "Leo's Foothill Emberkin", "prompt": "Beat us fair and square! I've been trying to bond with a Sootpip to help warm our timber camp, but they're too quick. Bring me a bonded Sootpip for Gold and a Bond Shard!", "turnin": "Look at those bright little sparks! Thanks, %s — here's your Gold and Bond Shard!"},
			{"type": "item", "item_id": "cooked_venison_roast", "qty": 1, "title": "Leo's Venison Feast", "prompt": "Your squad is seriously formidable! Cook me an Herb-Crusted Venison for camp and I'll hand over Gold and a Bond Shard.", "turnin": "Now that's a true woodsman's supper! Take your reward, %s!"},
		],
	},
}

const ITEMS_DB: Dictionary = {
	# 5 Progressive Pure Bond Crystal Tiers (Basic -> Fine -> Radiant -> Sovereign -> Solara Apex!)
	"aether_prism": {"name": "Basic Bond Crystal", "desc": "Tier 1 Bond Crystal (1.0× bond rate) — Works on ANY Wildkin. The standard crystal: stronger, higher-level & rarer Wildkin resist it the most.", "price": 25, "sell": 10, "kind": "prism", "bond_mult": 1.0, "bond_tier": 1},
	"fine_bond_crystal": {"name": "Fine Bond Crystal", "desc": "Tier 2 Bond Crystal (1.5× bond rate) — Higher bond chance on every Wildkin, and cuts through 20% of the resistance of higher-level & rarer Wildkin.", "price": 90, "sell": 36, "kind": "prism", "bond_mult": 1.5, "bond_tier": 2},
	"radiant_bond_crystal": {"name": "Radiant Bond Crystal", "desc": "Tier 3 Bond Crystal (2.2× bond rate) — Much higher bond chance on every Wildkin, and cuts through 40% of the resistance of higher-level & rarer Wildkin.", "price": 280, "sell": 112, "kind": "prism", "bond_mult": 2.2, "bond_tier": 3},
	"sovereign_bond_crystal": {"name": "Sovereign Bond Crystal", "desc": "Tier 4 Bond Crystal (3.5× bond rate) — Excellent bond chance on every Wildkin, and cuts through 60% of the resistance of higher-level & rarer Wildkin.", "price": 850, "sell": 340, "kind": "prism", "bond_mult": 3.5, "bond_tier": 4},
	"solara_apex_crystal": {"name": "Solara Apex Crystal", "desc": "Master-Tier Bond Crystal (100% Guaranteed Bond) — Priceless celestial crystal that resonates effortlessly with any wild Wildkin.", "price": 0, "sell": 0, "kind": "prism", "bond_mult": 99.0, "bond_tier": 5, "guaranteed_bond": true},
	# Village Wells & Fresh Water Buckets (Empty bucket sold by Grocer Claire; filled at any Stone Well!)
	"wooden_bucket": {"name": "Wooden Bucket", "desc": "Sturdy iron-banded oak bucket sold by Grocer Claire. Click any Stone Well to draw Fresh Spring Water!", "price": 15, "sell": 6, "kind": "ingredient"},
	"water_bucket": {"name": "Bucket of Fresh Water", "desc": "Cool spring water drawn from a village Stone Well. Essential for porridge, stews, teas & broths (returns empty Wooden Bucket when cooked!).", "price": 0, "sell": 6, "kind": "ingredient"},
	# Miller Pip's Mill & Pantry Ingredients + Hearth Baked Dishes!
	"golden_wheat": {"name": "Golden Wheat", "desc": "Sun-ripened Solara wheat sheaves harvested from the valley farms. Used in milling, bait, and hearth baking.", "price": 4, "sell": 2, "kind": "ingredient"},
	"wheat_flour": {"name": "Milled Wheat Flour", "desc": "Fine stone-ground flour from Miller Pip's Mill. Essential for baking Hearth Bread and Sunapple Pies.", "price": 8, "sell": 3, "kind": "ingredient"},
	"wild_oats": {"name": "Wild Oats", "desc": "Hearty rolled valley oats used to simmer warming Honeyed Oat Porridge over a hearth or campfire.", "price": 6, "sell": 2, "kind": "ingredient"},
	"fresh_butter": {"name": "Fresh Churn Butter", "desc": "Creamy hand-churned farmstead butter that elevates breads, pies, and seared venison.", "price": 12, "sell": 5, "kind": "ingredient"},
	"wildflower_honey": {"name": "Wildflower Honey Jar", "desc": "Thick golden valley honey prized for glazes, sweet pies, and warming trail porridge.", "price": 18, "sell": 7, "kind": "ingredient"},
	"hearth_spices": {"name": "Rock Salt & Hearth Spices", "desc": "Savory blend of pink mountain salt, thyme, and dried herbs for seasoning roasts and stews.", "price": 10, "sell": 4, "kind": "ingredient"},
	"cooked_hearth_bread": {"name": "Golden Hearth Bread", "desc": "Holdable Snack or Turn Use: Warm buttered loaf restoring 38 HP to any Wildkin (auto-eats at ≤50% HP).", "price": 32, "sell": 24, "kind": "food", "cooked_food": true, "holdable": true, "heal": 38, "icon_override": "sunberry_tart"},
	"cooked_oat_porridge": {"name": "Honeyed Oat Porridge", "desc": "Turn Meal: Restores 54 HP to any Wildkin + Grants +10% Mining Speed & Gems (5m).", "price": 46, "sell": 34, "kind": "food", "cooked_food": true, "heal": 54, "buff_type": "mining", "buff_val": 0.10, "buff_dur_s": 300.0, "buff_label": "+10% Mining Speed & Gems", "icon_override": "cooked_chanterelle_stew"},
	"cooked_honey_pie": {"name": "Honey-Glazed Sunapple Pie", "desc": "Holdable Snack or Turn Use: Rich egg-glazed pie restoring 90 HP to any Wildkin (auto-eats at ≤50% HP).", "price": 76, "sell": 58, "kind": "food", "cooked_food": true, "holdable": true, "heal": 90, "icon_override": "cooked_sunapple_pie"},
	"cooked_spiced_venison": {"name": "Spiced Butter Venison", "desc": "Turn Meal: Restores 120 HP to any Wildkin + Grants +12% Hunting Aim & Trap Luck (6m).", "price": 90, "sell": 68, "kind": "food", "cooked_food": true, "heal": 120, "buff_type": "hunting", "buff_val": 0.12, "buff_dur_s": 360.0, "buff_label": "+12% Hunting Aim & Traps", "icon_override": "cooked_venison_roast"},
	# Barn Keeper Martha's Dairy & Eggs Ingredients + Farmhouse Recipes!
	"fresh_milk": {"name": "Fresh Farm Milk", "desc": "Cool, rich morning milk bottled at Sunmeadow Red Barn. Essential for omelets, pancakes, creamy chowders & baking!", "price": 10, "sell": 4, "kind": "ingredient"},
	"farm_eggs": {"name": "Sunmeadow Farm Eggs", "desc": "Speckled free-range eggs gathered fresh from the barn yard hens. Used in omelets, pancakes, tarts, custards & pies!", "price": 8, "sell": 3, "kind": "ingredient"},
	"farmstead_cream": {"name": "Thick Barn Cream", "desc": "Velvety cream skimmed fresh off Martha's morning milk churn. Used in silky custards and luxury Starberry Blossom Tarts!", "price": 16, "sell": 6, "kind": "ingredient"},
	"aged_cheddar": {"name": "Sunmeadow Cheddar Wheel", "desc": "Tangy golden farmhouse cheese aged in the barn loft. Elevates creamy fish chowders and hearty venison pies!", "price": 22, "sell": 9, "kind": "ingredient"},
	"cooked_farmhouse_omelet": {"name": "Farmhouse Herb Omelet", "desc": "Holdable Snack or Turn Use: Fluffy herb omelet restoring 40 HP to any Wildkin (auto-eats at ≤50% HP).", "price": 36, "sell": 28, "kind": "food", "cooked_food": true, "holdable": true, "heal": 40},
	"cooked_sunberry_pancakes": {"name": "Sunberry Honey Pancakes", "desc": "Turn Meal: Restores 60 HP to any Wildkin + Grants +10% Woodcutting & Harvest Speed (5m).", "price": 56, "sell": 42, "kind": "food", "cooked_food": true, "heal": 60, "buff_type": "wc_harvest", "buff_val": 0.10, "buff_dur_s": 300.0, "buff_label": "+10% WC & Harvest Speed"},
	"cooked_cheddar_chowder": {"name": "Creamy River Perch Chowder", "desc": "Turn Meal: Restores 72 HP to any Wildkin + Grants +10% Fishing Bite & Trophy (5m).", "price": 66, "sell": 50, "kind": "food", "cooked_food": true, "heal": 72, "buff_type": "fishing", "buff_val": 0.10, "buff_dur_s": 300.0, "buff_label": "+10% Fishing Bite & Trophy"},
	"cooked_cream_custard": {"name": "Peach Blossom Cream Custard", "desc": "Holdable Snack or Turn Use: Silky peach cream custard restoring 105 HP to any Wildkin (auto-eats at ≤50% HP).", "price": 100, "sell": 76, "kind": "food", "cooked_food": true, "holdable": true, "heal": 105},
	"cooked_cheddar_venison_pie": {"name": "Savory Venison & Cheddar Pie", "desc": "Turn Meal: Restores 150 HP to any Wildkin + Grants +12% Hunting Aim & Trap Luck (6m).", "price": 152, "sell": 115, "kind": "food", "cooked_food": true, "heal": 150, "buff_type": "hunting", "buff_val": 0.12, "buff_dur_s": 360.0, "buff_label": "+12% Hunting Aim & Traps", "icon_override": "cooked_sunapple_pie"},
	# 10 Rare Collectible Solara Books (Readable from Bag, Keepable, or Sellable to Keeper Orin!)
	"book_ember_smith": {"name": "The Ember-Smith of Cinderfall", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (85 G).", "price": 0, "sell": 85, "kind": "book", "book_id": "book_ember_smith", "icon_override": "book_red"},
	"book_willow_lanterns": {"name": "Lanterns Along the Willowmist", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (90 G).", "price": 0, "sell": 90, "kind": "book", "book_id": "book_willow_lanterns", "icon_override": "book_emerald"},
	"book_waystone_riddle": {"name": "The Seventh Waystone Riddle", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (120 G).", "price": 0, "sell": 120, "kind": "book", "book_id": "book_waystone_riddle", "icon_override": "book_sapphire"},
	"book_crimson_angler": {"name": "Memoirs of the Crimson Angler", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (80 G).", "price": 0, "sell": 80, "kind": "book", "book_id": "book_crimson_angler", "icon_override": "book_vellum"},
	"book_frostpeak_journal": {"name": "Frostpeak Expedition Journal", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (115 G).", "price": 0, "sell": 115, "kind": "book", "book_id": "book_frostpeak_journal", "icon_override": "book_vellum"},
	"book_bramble_fable": {"name": "The Fox and the Bramble-Thorn", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (75 G).", "price": 0, "sell": 75, "kind": "book", "book_id": "book_bramble_fable", "icon_override": "book_emerald"},
	"book_starlight_mariner": {"name": "Charts of the Starlight Mariner", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (130 G).", "price": 0, "sell": 130, "kind": "book", "book_id": "book_starlight_mariner", "icon_override": "book_sapphire"},
	"book_ironbark_ballad": {"name": "Ballad of the Ironbark Woods", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (95 G).", "price": 0, "sell": 95, "kind": "book", "book_id": "book_ironbark_ballad", "icon_override": "book_emerald"},
	"book_hollow_crown": {"name": "The Sovereign Without a Crown", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (140 G).", "price": 0, "sell": 140, "kind": "book", "book_id": "book_hollow_crown", "icon_override": "book_red"},
	"book_solara_hearth_tales": {"name": "Tales Around the Sunmeadow Hearth", "desc": "Rare Antique Book — Click Read in Bag, keep in your Chest, or sell to Keeper Orin (85 G).", "price": 0, "sell": 85, "kind": "book", "book_id": "book_solara_hearth_tales", "icon_override": "book_vellum"},
	"herb_tonic": {"name": "Herb Tonic", "desc": "Turn Use: Restores 35 HP to any chosen Wildkin.", "price": 20, "sell": 8, "kind": "heal", "heal": 35},
	"super_tonic": {"name": "Super Tonic", "desc": "Turn Use: Restores 90 HP to any chosen Wildkin.", "price": 55, "sell": 22, "kind": "heal", "heal": 90},
	"aether_ether": {"name": "Aether Dew", "desc": "Turn Use: Recharges +5 Uses on ALL moves for a chosen Wildkin (recharges Lv.50 Ultimates!).", "price": 45, "sell": 18, "kind": "heal", "heal": 0, "pp_restore": 5},
	"solara_elixir": {"name": "Solara Elixir", "desc": "Turn Use: Restores 60 HP & FULLY recharges all move Uses for a chosen Wildkin!", "price": 120, "sell": 48, "kind": "heal", "heal": 60, "pp_restore": 99},
	"crisp_sunapple": {"name": "Crisp Sunapple", "desc": "Holdable or Use: Restores 18 HP (auto-eats in battle at ≤50% HP).", "price": 18, "sell": 7, "kind": "berry", "heal": 18, "holdable": true, "harvest_produce": true},
	"blossom_peach": {"name": "Sweet Blossom Peach", "desc": "Holdable or Use: Restores 40 HP (auto-eats in battle at ≤50% HP).", "price": 45, "sell": 18, "kind": "berry", "heal": 40, "holdable": true, "harvest_produce": true},
	"sunberry_tart": {"name": "Sunberry Tart", "desc": "Holdable or Use: Warm bakery treat restoring 50 HP (auto-eats at ≤50% HP).", "price": 32, "sell": 12, "kind": "heal", "heal": 50, "holdable": true},
	# Quest & 20 Progressive Fishing Rods (Lv. 1 -> Lv. 95, major driver of higher-level fish & Trophy odds!)
	"brass_reel": {"name": "Heirloom Brass Reel", "desc": "Angler Barnaby's lost brass fishing reel. Return it to him by the West Riverbank!", "price": 0, "sell": 0, "kind": "quest"},
	"garrick_birch_bundle": {"name": "Seasoned Birch Bundle", "desc": "Dry, split birch firewood gathered from Old Garrick's woodshed. Bring it inside to stoke his hearth!", "price": 0, "sell": 0, "kind": "quest"},
	"parents_letter": {"name": "Mom & Dad's Sealed Letter", "desc": "A folded handwritten wax-sealed letter your parents asked Clara and Harlan to keep safe until the day you earned your Bonding Rite. Click Read to open.", "price": 0, "sell": 0, "kind": "quest", "book_id": "parents_letter"},
	"heirloom_bond_crystal": {"name": "Heirloom Warden Crystal", "desc": "Your parents' luminous rite-of-passage Bond Crystal, entrusted to you for your Warden Bonding Rite. Resonates with wild Wildkin to forge a bond!", "price": 0, "sell": 0, "kind": "quest"},
	"west_rune_keystone": {"name": "Mossveil Rune Keystone", "desc": "An ancient emerald-cyan hexagonal keystone recovered from Mossveil Hollow. Fits the left rune socket of the Highland Waystone Shrine.", "price": 0, "sell": 0, "kind": "quest"},
	"east_rune_keystone": {"name": "Sunstone Rune Keystone", "desc": "An ancient amber-gold hexagonal keystone recovered from Sunstone Ridge. Fits the right rune socket of the Highland Waystone Shrine.", "price": 0, "sell": 0, "kind": "quest"},
	"reed_rod": {"name": "Reed Fishing Rod", "desc": "Tier 1 Rod (Lv. 1) — Starter river rod. Unlocks fishing across Solara's waters.", "price": 0, "sell": 0, "kind": "tool", "min_fishing_level": 1, "unique_tool": true},
	"bamboo_rod": {"name": "Bamboo River Rod", "desc": "Tier 2 Rod (Lv. 5) — 1.05x cast pace, +22% higher-tier fish odds, +0.8% Trophy.", "price": 130, "sell": 58, "kind": "tool", "min_fishing_level": 5, "unique_tool": true},
	"ashwood_rod": {"name": "Ashwood Creek Rod", "desc": "Tier 3 Rod (Lv. 10) — 1.10x cast pace, +45% higher-tier fish odds, +1.6% Trophy.", "price": 280, "sell": 126, "kind": "tool", "min_fishing_level": 10, "unique_tool": true},
	"willow_rod": {"name": "Willow Angler Rod", "desc": "Tier 4 Rod (Lv. 15) — 1.15x cast pace, +72% higher-tier fish odds, +2.5% Trophy.", "price": 520, "sell": 234, "kind": "tool", "min_fishing_level": 15, "unique_tool": true},
	"cedar_rod": {"name": "Cedar Cast Rod", "desc": "Tier 5 Rod (Lv. 20) — 1.20x cast pace, +100% higher-tier fish odds, +3.4% Trophy.", "price": 840, "sell": 378, "kind": "tool", "min_fishing_level": 20, "unique_tool": true},
	"riverbone_rod": {"name": "Riverbone Rod", "desc": "Tier 6 Rod (Lv. 25) — 1.25x cast pace, +132% higher-tier fish odds, +4.4% Trophy.", "price": 1300, "sell": 585, "kind": "tool", "min_fishing_level": 25, "unique_tool": true},
	"coppertip_rod": {"name": "Copper-Tipped Rod", "desc": "Tier 7 Rod (Lv. 30) — 1.30x cast pace, +165% higher-tier fish odds, +5.4% Trophy.", "price": 1900, "sell": 855, "kind": "tool", "min_fishing_level": 30, "unique_tool": true},
	"silverstream_rod": {"name": "Silverstream Rod", "desc": "Tier 8 Rod (Lv. 35) — 1.34x cast pace, +200% higher-tier fish odds, +6.5% Trophy.", "price": 2700, "sell": 1215, "kind": "tool", "min_fishing_level": 35, "unique_tool": true},
	"ironwood_rod": {"name": "Ironwood Caster", "desc": "Tier 9 Rod (Lv. 40) — 1.38x cast pace, +238% higher-tier fish odds, +7.6% Trophy.", "price": 3700, "sell": 1665, "kind": "tool", "min_fishing_level": 40, "unique_tool": true},
	"amberfin_rod": {"name": "Amberfin Rod", "desc": "Tier 10 Rod (Lv. 45) — 1.42x cast pace, +275% higher-tier fish odds, +8.8% Trophy.", "price": 5000, "sell": 2250, "kind": "tool", "min_fishing_level": 45, "unique_tool": true},
	"brassweave_rod": {"name": "Brassweave Spinner", "desc": "Tier 11 Rod (Lv. 50) — 1.46x cast pace, +315% higher-tier fish odds, +10.0% Trophy.", "price": 6600, "sell": 2970, "kind": "tool", "min_fishing_level": 50, "unique_tool": true},
	"coralspine_rod": {"name": "Coralspine Rod", "desc": "Tier 12 Rod (Lv. 55) — 1.50x cast pace, +355% higher-tier fish odds, +11.2% Trophy.", "price": 8600, "sell": 3870, "kind": "tool", "min_fishing_level": 55, "unique_tool": true},
	"tidecaller_rod": {"name": "Sovereign Tidecaller Rod", "desc": "Tier 13 Rod (Lv. 60) — Violet rune prestige aura, 1.54x pace, +395% higher-tier, +12.4% Trophy.", "price": 11200, "sell": 5040, "kind": "tool", "min_fishing_level": 60, "unique_tool": true},
	"mythril_rod": {"name": "Mythril-Spun Rod", "desc": "Tier 14 Rod (Lv. 65) — Icy-silver mythril shimmer, 1.58x pace, +435% higher-tier, +13.6% Trophy.", "price": 14400, "sell": 6480, "kind": "tool", "min_fishing_level": 65, "unique_tool": true},
	"stormglass_rod": {"name": "Stormglass Rod", "desc": "Tier 15 Rod (Lv. 70) — Electric cyan storm aura, 1.62x pace, +475% higher-tier, +14.8% Trophy.", "price": 18400, "sell": 8280, "kind": "tool", "min_fishing_level": 70, "unique_tool": true},
	"sunforged_rod": {"name": "Sunforged Caster", "desc": "Tier 16 Rod (Lv. 75) — Radiant golden ember aura, 1.66x pace, +515% higher-tier, +16.0% Trophy.", "price": 23600, "sell": 10620, "kind": "tool", "min_fishing_level": 75, "unique_tool": true},
	"grandmaster_rod": {"name": "Grandmaster Aether Rod", "desc": "Tier 17 Rod (Lv. 80) — Violet-gold Aether aura, 1.70x pace, +555% higher-tier, +17.2% Trophy.", "price": 30000, "sell": 13500, "kind": "tool", "min_fishing_level": 80, "unique_tool": true},
	"leviathan_rod": {"name": "Leviathan Spine Rod", "desc": "Tier 18 Rod (Lv. 85) — Bioluminescent ocean aura, 1.74x pace, +595% higher-tier, +18.4% Trophy.", "price": 39000, "sell": 17550, "kind": "tool", "min_fishing_level": 85, "unique_tool": true},
	"celestial_rod": {"name": "Celestial Current Rod", "desc": "Tier 19 Rod (Lv. 90) — Orbiting starlight aura, 1.78x pace, +635% higher-tier, +19.6% Trophy.", "price": 50000, "sell": 22500, "kind": "tool", "min_fishing_level": 90, "unique_tool": true},
	"solara_apex_rod": {"name": "Solara Apex Rod", "desc": "Tier 20 Rod (Lv. 95) — APEX PASSIVE: 25% Bare Hook Snag (5x normal!) • 1.82x pace, +680% higher-tier, +21% Trophy!", "price": 64000, "sell": 28800, "kind": "tool", "min_fishing_level": 95, "unique_tool": true},
	# 9 Purchasable Baits with Habitat Synergy, Fish/Wildkin Mix & High-Tier Boosts
	"bread_crumb": {"name": "Bread Crumbs", "desc": "100% Fish (River/Pond) — Affordable rookie bait with +12% higher-tier lift.", "price": 2, "sell": 1, "kind": "bait"},
	"river_worm": {"name": "River Worms", "desc": "100% Fish (River/Lake) — Classic live worms with +35% higher-tier & +1.2% Trophy odds.", "price": 5, "sell": 2, "kind": "bait"},
	"cricket_hopper": {"name": "Meadow Crickets", "desc": "90% Fish (Pond/River) — Draws Perch, Trout & Bass with +55% higher-tier odds.", "price": 9, "sell": 4, "kind": "bait"},
	"honey_grub": {"name": "Honeyed Grubs", "desc": "80% Fish / 20% Wildkin (River/Pond/Lake) — +75% higher-tier & +2.5% Trophy odds.", "price": 14, "sell": 6, "kind": "bait"},
	"minnow_jig": {"name": "Silver Minnow Jig", "desc": "95% Fish (River/Lake/Ocean) — Predator lure with +100% higher-tier & +3.2% Trophy odds.", "price": 22, "sell": 10, "kind": "bait"},
	"shimmer_lure": {"name": "Shimmer Lure", "desc": "55% Fish / 45% Wildkin (River/Lake/Ocean) — +115% higher-tier & +3.8% Trophy odds.", "price": 30, "sell": 14, "kind": "bait"},
	"deep_stinkbait": {"name": "Catfish Dough", "desc": "100% Fish (River/Pond/Lake) — Heavy bottom bait with +135% higher-tier & +4.5% Trophy odds.", "price": 38, "sell": 18, "kind": "bait"},
	"live_river_frog": {"name": "Live River Frog", "desc": "100% Fish (River/Pond/Lake) — Caught via Hunting Lv.25 Reed Frog Traps! +125% higher-tier & +4.2% Trophy odds; predator lunkers love them.", "price": 0, "sell": 16, "kind": "bait", "hunting_loot": true},
	"golden_bullfrog": {"name": "Golden Bullfrog", "desc": "★ RARE FROG BAIT (River/Pond/Lake) — Rare Hunting Lv.25 Reed Frog Trap catch! +170% higher-tier & +5.8% Trophy odds, or sells for 45 G!", "price": 0, "sell": 45, "kind": "bait", "hunting_loot": true},
	"solara_spoon": {"name": "Gilded Solara Spoon", "desc": "100% Fish (All Waters) — Master lure with +185% higher-tier & +6.0% Trophy odds!", "price": 65, "sell": 30, "kind": "bait"},
	"aether_bait": {"name": "Aether Essence Bait", "desc": "100% Water Wildkin (All Waters) — Attracts aquatic Wildkin every cast!", "price": 50, "sell": 24, "kind": "bait"},
	# Real Fish Species (Balanced Economy — weight & Trophy records scale exact payout!)
	"sunmeadow_minnow": {"name": "Sunmeadow Minnow", "desc": "Small freshwater minnow found in rivers, ponds & lakes.", "price": 6, "sell": 3, "kind": "fish"},
	"brook_perch": {"name": "Brook Perch", "desc": "Sweet flaky perch found in rivers, ponds & lakes.", "price": 12, "sell": 6, "kind": "fish"},
	"silver_trout": {"name": "Silver Trout", "desc": "Delicate river & lake trout with shimmering silver scales.", "price": 20, "sell": 10, "kind": "fish"},
	"largemouth_bass": {"name": "Largemouth Bass", "desc": "Hearty green-backed bass that puts up a spirited fight.", "price": 32, "sell": 16, "kind": "fish"},
	"golden_carp": {"name": "Golden Carp", "desc": "Prized glittering golden carp from calm freshwater bends.", "price": 48, "sell": 24, "kind": "fish"},
	"river_pike": {"name": "River Pike", "desc": "Long predatory freshwater pike prized by trail cooks.", "price": 64, "sell": 32, "kind": "fish"},
	"channel_catfish": {"name": "Channel Catfish", "desc": "Heavy bottom-dwelling freshwater catfish — true lunkers!", "price": 92, "sell": 46, "kind": "fish"},
	"crimson_salmon": {"name": "Crimson Salmon", "desc": "Vibrant migrating salmon prized for restorative feasts.", "price": 124, "sell": 62, "kind": "fish"},
	"tidewater_snapper": {"name": "Tidewater Snapper", "desc": "Saltwater ocean snapper sought after by coastal chefs.", "price": 72, "sell": 36, "kind": "fish"},
	"solara_sturgeon": {"name": "Solara Sturgeon", "desc": "Armored ancient river & lake giant — a legendary Trophy catch!", "price": 220, "sell": 110, "kind": "fish"},
	# 20 Progressive Woodcutting Axes (Lv. 1 -> Lv. 95)
	"flintstone_axe":    {"name": "Flintstone Hatchet",     "desc": "Tier 1 Axe (Lv. 1) — Hand-lashed starter hatchet. Unlocks Woodcutting across Solara.", "price": 0, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 1, "unique_tool": true},
	"copperwood_axe":    {"name": "Copperwood Hatchet",     "desc": "Tier 2 Axe (Lv. 5) — 1.06x chop speed, +2% bonus double-log odds.", "price": 130, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 5, "unique_tool": true},
	"tinbronze_axe":     {"name": "Tin-Bronze Hatchet",     "desc": "Tier 3 Axe (Lv. 10) — 1.12x chop speed, +4% bonus double-log odds.", "price": 280, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 10, "unique_tool": true},
	"forgediron_axe":    {"name": "Forged Iron Axe",        "desc": "Tier 4 Axe (Lv. 15) — 1.18x chop speed, +6% bonus double-log odds.", "price": 520, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 15, "unique_tool": true},
	"temperedsteel_axe": {"name": "Tempered Steel Axe",     "desc": "Tier 5 Axe (Lv. 20) — 1.24x chop speed, +8% bonus double-log odds.", "price": 840, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 20, "unique_tool": true},
	"timberwright_axe":  {"name": "Timberwright Axe",       "desc": "Tier 6 Axe (Lv. 25) — 1.30x chop speed, +10% bonus double-log odds.", "price": 1300, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 25, "unique_tool": true},
	"deepiron_axe":      {"name": "Deepiron Cleaver",       "desc": "Tier 7 Axe (Lv. 30) — 1.36x chop speed, +12% bonus double-log odds.", "price": 1900, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 30, "unique_tool": true},
	"silveredge_axe":    {"name": "Silveredge Axe",         "desc": "Tier 8 Axe (Lv. 35) — 1.42x chop speed, +14% bonus double-log odds.", "price": 2700, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 35, "unique_tool": true},
	"gildedbrass_axe":   {"name": "Gilded Brass Axe",       "desc": "Tier 9 Axe (Lv. 40) — 1.48x chop speed, +16% bonus double-log odds.", "price": 3700, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 40, "unique_tool": true},
	"ambersteel_axe":    {"name": "Ambersteel Axe",         "desc": "Tier 10 Axe (Lv. 45) — 1.54x chop speed, +18% bonus double-log odds.", "price": 5000, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 45, "unique_tool": true},
	"cobaltforge_axe":   {"name": "Cobalt Forge Axe",       "desc": "Tier 11 Axe (Lv. 50) — 1.60x chop speed, +20% bonus double-log odds.", "price": 6600, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 50, "unique_tool": true},
	"crimsonite_axe":    {"name": "Crimsonite Axe",         "desc": "Tier 12 Axe (Lv. 55) — 1.66x chop speed, +22% bonus double-log odds.", "price": 8600, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 55, "unique_tool": true},
	"heartwood_axe":     {"name": "Heartwood Sylvan Axe",   "desc": "Tier 13 Axe (Lv. 60) — 1.72x chop speed, +24% bonus double-log odds.", "price": 11200, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 60, "unique_tool": true},
	"starforged_axe":    {"name": "Starforged Silver Axe",  "desc": "Tier 14 Axe (Lv. 65) — 1.78x chop speed, +26% bonus double-log odds.", "price": 14400, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 65, "unique_tool": true},
	"stormglass_axe":    {"name": "Stormglass Axe",         "desc": "Tier 15 Axe (Lv. 70) — Electric cyan storm aura • 1.85x chop speed, +28% double logs.", "price": 18400, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 70, "unique_tool": true},
	"sunforged_axe":     {"name": "Sunforged Ember Axe",    "desc": "Tier 16 Axe (Lv. 75) — Molten golden ember aura • 1.92x chop speed, +30% double logs.", "price": 23600, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 75, "unique_tool": true},
	"grandmaster_axe":   {"name": "Grandmaster Aether Axe", "desc": "Tier 17 Axe (Lv. 80) — Violet-gold Aether aura • 2.00x chop speed, +32% double logs.", "price": 30000, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 80, "unique_tool": true},
	"elderwood_axe":     {"name": "Elderwood Titan Axe",    "desc": "Tier 18 Axe (Lv. 85) — Worldtree emerald rune aura • 2.08x chop speed, +35% double logs.", "price": 39000, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 85, "unique_tool": true},
	"celestial_axe":     {"name": "Celestial Star Axe",     "desc": "Tier 19 Axe (Lv. 90) — Orbiting starlight aura • 2.16x chop speed, +38% double logs.", "price": 50000, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 90, "unique_tool": true},
	"solara_apex_axe":   {"name": "Solara Apex Axe",        "desc": "Tier 20 Axe (Lv. 95) — APEX PASSIVE: 2.25x chop speed, +42% double logs & +11.5% Forest Cache odds (15% total)!", "price": 64000, "sell": 0, "kind": "tool", "tool_kind": "woodcutting_axe", "min_woodcutting_level": 95, "unique_tool": true},
	# 7 Timber Logs (Sorted cleanly in Explorer's Pack -> Fish & Loot, sellable to Carpenter Rowan!)
	"birch_logs":      {"name": "Birch Logs",              "desc": "Pale meadow birch timber — burns cleanly for campfires or sells to Carpenter Rowan.", "price": 12, "sell": 6, "kind": "log"},
	"oak_logs":        {"name": "Sunmeadow Oak Logs",      "desc": "Sturdy golden-grained oak timber prized by village carpenters.", "price": 28, "sell": 14, "kind": "log"},
	"pine_logs":       {"name": "Highland Pine Logs",      "desc": "Aromatic resin-rich pine logs felled from Sunmeadow's northern slopes.", "price": 48, "sell": 24, "kind": "log"},
	"willow_logs":     {"name": "Silver Willow Logs",      "desc": "Supple silver-barked riverside willow timber — valued by artisans.", "price": 76, "sell": 38, "kind": "log"},
	"ironbark_logs":   {"name": "Ironbark Cedar Logs",     "desc": "Dense mahogany-red highland cedar hard as forged iron.", "price": 120, "sell": 60, "kind": "log"},
	"yew_logs":        {"name": "Golden Yew Logs",         "desc": "Sacred gnarled yew wood laced with warm golden grain.", "price": 180, "sell": 90, "kind": "log"},
	"aetherwood_logs": {"name": "Ancient Aetherwood Logs", "desc": "Luminous Waystone-veined sanctuary timber — rare masterwork material!", "price": 290, "sell": 145, "kind": "log"},
	# 20 Progressive Forager's Sickles / Botanical Billhooks (Lv. 1 -> Lv. 95)
	"flint_sickle":         {"name": "Flint Forager's Sickle",     "desc": "Tier 1 Sickle (Lv. 1) — Hand-lashed flint crescent. Unlocks Harvesting across Solara.", "price": 0, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 1, "unique_tool": true},
	"copperwood_sickle":    {"name": "Copperwood Sickle",          "desc": "Tier 2 Sickle (Lv. 5) — 1.06x harvest speed, +2% double yield.", "price": 130, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 5, "unique_tool": true},
	"tinbronze_sickle":     {"name": "Tin-Bronze Pruner",          "desc": "Tier 3 Sickle (Lv. 10) — 1.12x harvest speed, +4% double yield.", "price": 280, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 10, "unique_tool": true},
	"forgediron_sickle":    {"name": "Forged Iron Sickle",         "desc": "Tier 4 Sickle (Lv. 15) — 1.18x harvest speed, +6% double yield.", "price": 520, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 15, "unique_tool": true},
	"temperedsteel_sickle": {"name": "Tempered Steel Billhook",    "desc": "Tier 5 Sickle (Lv. 20) — 1.24x harvest speed, +8% double yield.", "price": 840, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 20, "unique_tool": true},
	"herbalist_sickle":     {"name": "Herbalist's Curved Sickle",  "desc": "Tier 6 Sickle (Lv. 25) — 1.30x harvest speed, +10% double yield.", "price": 1300, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 25, "unique_tool": true},
	"deepiron_sickle":      {"name": "Deepiron Reaper",            "desc": "Tier 7 Sickle (Lv. 30) — 1.36x harvest speed, +12% double yield.", "price": 1900, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 30, "unique_tool": true},
	"silverleaf_sickle":    {"name": "Silverleaf Sickle",          "desc": "Tier 8 Sickle (Lv. 35) — 1.42x harvest speed, +14% double yield.", "price": 2700, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 35, "unique_tool": true},
	"gildedbrass_sickle":   {"name": "Gilded Brass Billhook",      "desc": "Tier 9 Sickle (Lv. 40) — 1.48x harvest speed, +16% double yield.", "price": 3700, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 40, "unique_tool": true},
	"amberbloom_sickle":    {"name": "Amberbloom Sickle",          "desc": "Tier 10 Sickle (Lv. 45) — 1.54x harvest speed, +18% double yield.", "price": 5000, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 45, "unique_tool": true},
	"cobalt_sickle":        {"name": "Cobalt Botanist's Sickle",   "desc": "Tier 11 Sickle (Lv. 50) — 1.60x harvest speed, +20% double yield.", "price": 6600, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 50, "unique_tool": true},
	"crimsonbriar_sickle":  {"name": "Crimson Briar Billhook",     "desc": "Tier 12 Sickle (Lv. 55) — 1.66x harvest speed, +22% double yield.", "price": 8600, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 55, "unique_tool": true},
	"sylvan_sickle":        {"name": "Sylvan Heartwood Sickle",    "desc": "Tier 13 Sickle (Lv. 60) — Living vine grip • 1.72x harvest speed, +24% double yield.", "price": 11200, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 60, "unique_tool": true},
	"starforged_sickle":    {"name": "Starforged Silver Sickle",   "desc": "Tier 14 Sickle (Lv. 65) — Starlit silver edge • 1.78x harvest speed, +26% double yield.", "price": 14400, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 65, "unique_tool": true},
	"stormglass_sickle":    {"name": "Stormglass Crescent Sickle", "desc": "Tier 15 Sickle (Lv. 70) — Electric cyan storm aura • 1.85x harvest speed, +28% double yield.", "price": 18400, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 70, "unique_tool": true},
	"sunforged_sickle":     {"name": "Sunforged Harvest Sickle",   "desc": "Tier 16 Sickle (Lv. 75) — Molten golden ember aura • 1.92x harvest speed, +30% double yield.", "price": 23600, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 75, "unique_tool": true},
	"grandmaster_sickle":   {"name": "Grandmaster Aether Sickle",  "desc": "Tier 17 Sickle (Lv. 80) — Violet-gold Aether aura • 2.00x harvest speed, +32% double yield.", "price": 30000, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 80, "unique_tool": true},
	"elderbloom_sickle":    {"name": "Elderbloom Titan Sickle",    "desc": "Tier 18 Sickle (Lv. 85) — Worldtree emerald blossom aura • 2.08x harvest speed, +35% double yield.", "price": 39000, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 85, "unique_tool": true},
	"celestial_sickle":     {"name": "Celestial Moon Sickle",      "desc": "Tier 19 Sickle (Lv. 90) — Orbiting starlight aura • 2.16x harvest speed, +38% double yield.", "price": 50000, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 90, "unique_tool": true},
	"solara_apex_sickle":   {"name": "Solara Apex Sickle",         "desc": "Tier 20 Sickle (Lv. 95) — APEX PASSIVE: 2.25x harvest speed, +42% double yield & +11.5% Rare Find odds (15% total)!", "price": 64000, "sell": 0, "kind": "tool", "tool_kind": "harvesting_sickle", "min_harvesting_level": 95, "unique_tool": true},
	# 7 New Harvested Botanicals, Berries & Mushrooms (plus Crisp Sunapple & Blossom Peach!)
	"sunberries":           {"name": "Sunberries",           "desc": "Holdable or Use: Sweet meadow berries restoring 12 HP (auto-eats at ≤50% HP).", "price": 10, "sell": 5, "kind": "berry", "heal": 12, "holdable": true, "harvest_produce": true},
	"woodland_chanterelle": {"name": "Woodland Chanterelle", "desc": "Golden forest mushrooms prized by village cooks and Herbalist Bram.", "price": 22, "sell": 11, "kind": "harvest", "harvest_produce": true},
	"silvermint_leaf":      {"name": "Silvermint Leaf",      "desc": "Fragrant silvery-green riverside herbs valued for soothing tonics.", "price": 36, "sell": 18, "kind": "harvest", "harvest_produce": true},
	"golden_lavender":      {"name": "Golden Lavender",      "desc": "Sun-warmed indigo & gold meadow lavender prized by herbalists.", "price": 60, "sell": 30, "kind": "harvest", "harvest_produce": true},
	"twilight_glowcap":     {"name": "Twilight Glowcap",     "desc": "Luminous sapphire forest mushrooms gathered beneath the northern pines.", "price": 96, "sell": 48, "kind": "harvest", "harvest_produce": true},
	"starberry":            {"name": "Starberry",            "desc": "Holdable or Use: Radiant star-fruit restoring 65 HP (auto-eats in battle at ≤50% HP!).", "price": 144, "sell": 72, "kind": "berry", "heal": 65, "holdable": true, "harvest_produce": true},
	"aetherbloom_petal":    {"name": "Aetherbloom Petal",    "desc": "Crystalline turquoise-and-gold sanctuary blossom — rare masterwork botanical!", "price": 230, "sell": 115, "kind": "harvest", "harvest_produce": true},
	# 20 Progressive Mining Pickaxes (Lv. 1 -> Lv. 95)
	"flint_pickaxe":         {"name": "Flintstone Pickaxe",           "desc": "Tier 1 Pickaxe (Lv. 1) — Starter flint pick. Unlocks Mining across Solara's ore veins.", "price": 0, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 1, "unique_tool": true},
	"copper_pickaxe":        {"name": "Copper Miner's Pick",          "desc": "Tier 2 Pickaxe (Lv. 5) — 1.06x swing pace, higher ore odds, +2% Rich Vein double ore.", "price": 130, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 5, "unique_tool": true},
	"tinbronze_pickaxe":     {"name": "Tin-Bronze Pickaxe",           "desc": "Tier 3 Pickaxe (Lv. 10) — 1.12x swing pace, +4% double ore, +1.0% Uncut Gem odds.", "price": 280, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 10, "unique_tool": true},
	"forgediron_pickaxe":    {"name": "Forged Iron Pickaxe",          "desc": "Tier 4 Pickaxe (Lv. 15) — 1.18x swing pace, +6% double ore, +1.5% Uncut Gem odds.", "price": 520, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 15, "unique_tool": true},
	"temperedsteel_pickaxe": {"name": "Tempered Steel Pickaxe",       "desc": "Tier 5 Pickaxe (Lv. 20) — 1.24x swing pace, +8% double ore, +2.0% Uncut Gem odds.", "price": 840, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 20, "unique_tool": true},
	"quarryman_pickaxe":     {"name": "Quarryman's Heavy Pick",       "desc": "Tier 6 Pickaxe (Lv. 25) — 1.30x swing pace, +10% double ore, +2.5% Uncut Gem odds.", "price": 1300, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 25, "unique_tool": true},
	"deepiron_pickaxe":      {"name": "Deepiron Delver Pick",         "desc": "Tier 7 Pickaxe (Lv. 30) — 1.36x swing pace, +12% double ore, +3.0% Uncut Gem odds.", "price": 1900, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 30, "unique_tool": true},
	"silvervein_pickaxe":    {"name": "Silvervein Pickaxe",           "desc": "Tier 8 Pickaxe (Lv. 35) — 1.42x swing pace, +14% double ore, +3.6% Uncut Gem odds.", "price": 2700, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 35, "unique_tool": true},
	"gildedbrass_pickaxe":   {"name": "Gilded Brass Prospector Pick", "desc": "Tier 9 Pickaxe (Lv. 40) — 1.48x swing pace, +16% double ore, +4.2% Uncut Gem odds.", "price": 3700, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 40, "unique_tool": true},
	"amberstone_pickaxe":    {"name": "Amberstone Pickaxe",           "desc": "Tier 10 Pickaxe (Lv. 45) — 1.54x swing pace, +18% double ore, +4.8% Uncut Gem odds.", "price": 5000, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 45, "unique_tool": true},
	"cobalt_pickaxe":        {"name": "Cobalt Delver Pickaxe",        "desc": "Tier 11 Pickaxe (Lv. 50) — 1.60x swing pace, +20% double ore, +5.4% Uncut Gem odds.", "price": 6600, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 50, "unique_tool": true},
	"crimsonite_pickaxe":    {"name": "Crimsonite Pickaxe",           "desc": "Tier 12 Pickaxe (Lv. 55) — 1.66x swing pace, +22% double ore, +6.0% Uncut Gem odds.", "price": 8600, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 55, "unique_tool": true},
	"mythril_pickaxe":       {"name": "Mythril Vein-Breaker",         "desc": "Tier 13 Pickaxe (Lv. 60) — 1.72x swing pace, +24% double ore, +6.6% Uncut Gem odds.", "price": 11200, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 60, "unique_tool": true},
	"starforged_pickaxe":    {"name": "Starforged Silver Pickaxe",    "desc": "Tier 14 Pickaxe (Lv. 65) — 1.78x swing pace, +26% double ore, +7.2% Uncut Gem odds.", "price": 14400, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 65, "unique_tool": true},
	"stormglass_pickaxe":    {"name": "Stormglass Crystal Pickaxe",   "desc": "Tier 15 Pickaxe (Lv. 70) — Electric cyan aura, 1.85x pace, +28% double ore, +7.8% Gem.", "price": 18400, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 70, "unique_tool": true},
	"sunforged_pickaxe":     {"name": "Sunforged Ember Pickaxe",      "desc": "Tier 16 Pickaxe (Lv. 75) — Solar ember aura, 1.92x pace, +30% double ore, +8.5% Gem.", "price": 23600, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 75, "unique_tool": true},
	"grandmaster_pickaxe":   {"name": "Grandmaster Aether Pickaxe",   "desc": "Tier 17 Pickaxe (Lv. 80) — Violet arcane aura, 2.00x pace, +32% double ore, +9.2% Gem.", "price": 30000, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 80, "unique_tool": true},
	"earthshaker_pickaxe":   {"name": "Earthshaker Titan Pickaxe",    "desc": "Tier 18 Pickaxe (Lv. 85) — Ancient jade aura, 2.08x pace, +35% double ore, +10% Gem.", "price": 39000, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 85, "unique_tool": true},
	"celestial_pickaxe":     {"name": "Celestial Starlight Pickaxe",  "desc": "Tier 19 Pickaxe (Lv. 90) — Orbiting starlight aura, 2.16x pace, +38% double ore, +10.7% Gem.", "price": 50000, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 90, "unique_tool": true},
	"solara_apex_pickaxe":   {"name": "Solara Apex Pickaxe",          "desc": "Tier 20 Pickaxe (Lv. 95) — APEX PASSIVE: 2.25x pace, +42% double ore (+50% at Lv.99) & +11.5% Uncut Gem odds!", "price": 64000, "sell": 0, "kind": "tool", "tool_kind": "mining_pickaxe", "min_mining_level": 95, "unique_tool": true},
	# 8 Mined Ores + 3 Rare Uncut Gems
	"copper_ore":      {"name": "Copper Ore",             "desc": "Raw woodland copper ore mined from surface rock outcrops. Sells cleanly at Rowan's Forge.", "price": 12, "sell": 6, "kind": "ore", "mining_loot": true},
	"tin_ore":         {"name": "Tin Ore",                "desc": "Pale silvery-pewter tin ore prized for bronze alloy smithing.", "price": 20, "sell": 10, "kind": "ore", "mining_loot": true},
	"iron_ore":        {"name": "Iron Ore",               "desc": "Heavy dark iron ore mined from rugged foothills and shallow caves.", "price": 34, "sell": 17, "kind": "ore", "mining_loot": true},
	"silver_ore":      {"name": "Silver Ore",             "desc": "Gleaming pure silver ore found deep inside Solara's cavern galleries.", "price": 56, "sell": 28, "kind": "ore", "mining_loot": true},
	"gold_ore":        {"name": "Gold Ore",               "desc": "Rich golden mineral veins prized by village smiths and jewelers.", "price": 90, "sell": 45, "kind": "ore", "mining_loot": true},
	"mythril_ore":     {"name": "Mythril Ore",            "desc": "Luminous sapphire-blue cavern metal lighter and stronger than steel.", "price": 136, "sell": 68, "kind": "ore", "mining_loot": true},
	"sunstone_ore":    {"name": "Sunstone Ore",           "desc": "Warm volcanic crystal-ore radiating embers from deep subterranean seams.", "price": 190, "sell": 95, "kind": "ore", "mining_loot": true},
	"aether_crystal":  {"name": "Ancient Aether Crystal", "desc": "Rare turquoise-and-gold leyline crystal mined from ancient sanctuary veins!", "price": 260, "sell": 130, "kind": "ore", "mining_loot": true},
	"uncut_sunquartz": {"name": "Uncut Sunquartz",        "desc": "Rare rough golden gemstone uncovered while mining! Valuable to merchants & future crafting.", "price": 76, "sell": 38, "kind": "gem", "mining_loot": true},
	"uncut_sapphire":  {"name": "Uncut River Sapphire",   "desc": "Rare deep-blue raw sapphire crystal uncovered inside an ore vein!", "price": 150, "sell": 75, "kind": "gem", "mining_loot": true},
	"uncut_amethyst":  {"name": "Uncut Aether Amethyst",  "desc": "Prized royal-violet raw gemstone pulsing with faint Aether resonance!", "price": 290, "sell": 145, "kind": "gem", "mining_loot": true},
	# 16 Gourmet Cooked Dishes + Burnt Scrap (Holdable Battle Snacks auto-eat at <=50% HP; Hearty Meals & Buffs use your turn!)
	"cooked_minnow_skewer":    {"name": "Pan-Seared Minnow Skewer",    "desc": "Holdable Snack or Turn Use: Restores 25 HP to any Wildkin (auto-eats in battle at ≤50% HP).", "price": 14, "sell": 7, "kind": "food", "cooked_food": true, "holdable": true, "heal": 25},
	"cooked_sunberry_jam":     {"name": "Sunberry Campfire Jam",       "desc": "Holdable Snack or Turn Use: Restores 35 HP to any Wildkin (auto-eats in battle at ≤50% HP).", "price": 32, "sell": 16, "kind": "food", "cooked_food": true, "holdable": true, "heal": 35},
	"cooked_herb_perch":       {"name": "Herb-Crusted Perch",          "desc": "Holdable Snack or Turn Use: Restores 45 HP to any Wildkin (auto-eats in battle at ≤50% HP).", "price": 26, "sell": 13, "kind": "food", "cooked_food": true, "holdable": true, "heal": 45},
	"cooked_sunapple_pie":     {"name": "Warm Sunapple Pie",           "desc": "Holdable Snack or Turn Use: Restores 62 HP to any Wildkin (auto-eats in battle at ≤50% HP).", "price": 56, "sell": 28, "kind": "food", "cooked_food": true, "holdable": true, "heal": 62},
	"cooked_roast_trout":      {"name": "Hearth-Roasted Trout",        "desc": "Holdable Snack or Turn Use: Restores 68 HP to any Wildkin (auto-eats in battle at ≤50% HP).", "price": 44, "sell": 22, "kind": "food", "cooked_food": true, "holdable": true, "heal": 68},
	"cooked_chanterelle_stew": {"name": "Woodland Chanterelle Stew",   "desc": "Turn Meal: Restores 55 HP to any chosen Wildkin + Grants +12% Fishing Bite & Trophy (5m).", "price": 84, "sell": 42, "kind": "food", "cooked_food": true, "heal": 55, "buff_type": "fishing", "buff_val": 0.12, "buff_dur_s": 300.0, "buff_label": "+12% Fishing Bite & Trophy"},
	"cooked_honey_bass":       {"name": "Honey-Glazed Bass",           "desc": "Holdable Snack or Turn Use: Restores 95 HP to any Wildkin (auto-eats in battle at ≤50% HP).", "price": 68, "sell": 34, "kind": "food", "cooked_food": true, "holdable": true, "heal": 95},
	"cooked_silvermint_tea":   {"name": "Silvermint Focus Tea",        "desc": "Drink Slot: Restores 45 HP & +5 Move Uses + DRINK BUFF (5m): +12% WC & Harvest (stacks with Food!).", "price": 120, "sell": 60, "kind": "food", "cooked_food": true, "is_drink": true, "heal": 45, "pp_restore": 5, "buff_type": "wc_harvest", "buff_val": 0.12, "buff_dur_s": 300.0, "buff_label": "+12% WC & Harvest"},
	"cooked_golden_carp":      {"name": "Golden Carp Fillet",          "desc": "Holdable Snack or Turn Use: Rich butter-seared carp fillet restoring 125 HP (auto-eats at ≤50% HP).", "price": 100, "sell": 50, "kind": "food", "cooked_food": true, "holdable": true, "heal": 125},
	"cooked_lavender_elixir":  {"name": "Golden Lavender Cider",       "desc": "Drink Slot: Restores 60 HP & +8 Move Uses + DRINK BUFF (5m): +15% Harvest & +10% Wildkin Battle XP!", "price": 184, "sell": 92, "kind": "food", "cooked_food": true, "is_drink": true, "heal": 60, "pp_restore": 8, "buff_type": "harvest_battle", "buff_val": 0.15, "buff_dur_s": 300.0, "buff_label": "+15% Harvest & +10% Battle XP"},
	"cooked_smoked_pike":      {"name": "Smoked River Pike",           "desc": "Turn Meal: Hearty wood-smoked pike fillet restoring 155 HP to any chosen Wildkin.", "price": 136, "sell": 68, "kind": "food", "cooked_food": true, "heal": 155},
	"cooked_glowcap_broth":    {"name": "Glowcap Miner's Broth",       "desc": "Drink Slot: Restores 75 HP & +10 Move Uses + DRINK BUFF (5m): +15% Mining & Gems (stacks with Food!).", "price": 290, "sell": 145, "kind": "food", "cooked_food": true, "is_drink": true, "heal": 75, "pp_restore": 10, "buff_type": "mining", "buff_val": 0.15, "buff_dur_s": 300.0, "buff_label": "+15% Mining & Gems"},
	"cooked_sunberry_cider":   {"name": "Warm Sunberry Cider",         "desc": "Drink Slot: Restores 30 HP & +4 Move Uses + DRINK BUFF (5m): +8% Wildkin Battle XP (stacks with Food!).", "price": 68, "sell": 34, "kind": "food", "cooked_food": true, "is_drink": true, "heal": 30, "pp_restore": 4, "buff_type": "battle_xp", "buff_val": 0.08, "buff_dur_s": 300.0, "buff_label": "+8% Wildkin Battle XP", "icon_override": "cooked_silvermint_tea"},
	"cooked_salmon_jerky":     {"name": "Spiced Salmon Travel Jerky",  "desc": "Holdable Snack or Turn Use: Spiced trail jerky restoring 155 HP to any Wildkin (auto-eats at ≤50% HP).", "price": 176, "sell": 88, "kind": "food", "cooked_food": true, "holdable": true, "heal": 155, "icon_override": "cooked_wolf_jerky"},
	"cooked_starberry_crisp":  {"name": "Golden Starberry Trail Crisp","desc": "Holdable Snack or Turn Use: Crisp honeyed starberry pastry restoring 215 HP (auto-eats at ≤50% HP).", "price": 330, "sell": 165, "kind": "food", "cooked_food": true, "holdable": true, "heal": 215, "icon_override": "cooked_starberry_tart"},
	# Wildkin XP Bond Shards (Earned from Townsfolk & Route NPC Trainer Favors!)
	"lesser_bond_shard":       {"name": "Lesser Bond Shard",           "desc": "Use on any party Wildkin to channel +150 Wildkin XP directly into their bond!", "price": 0, "sell": 40, "kind": "xp_crystal", "xp_amount": 150},
	"radiant_bond_shard":      {"name": "Radiant Bond Shard",          "desc": "Use on any party Wildkin to channel +450 Wildkin XP directly into their bond!", "price": 0, "sell": 115, "kind": "xp_crystal", "xp_amount": 450, "icon_override": "lesser_bond_shard"},
	"solara_bond_crystal":     {"name": "Solara Bond Crystal",         "desc": "Use on any party Wildkin to channel +1,200 Wildkin XP directly into their bond!", "price": 0, "sell": 280, "kind": "xp_crystal", "xp_amount": 1200, "icon_override": "lesser_bond_shard"},
	# 7 Progressive Kindling Firestrikers (Lv.1 -> Lv.88, each with its own animated fire-starting style!)
	"flint_dry_moss":          {"name": "Flint & Dry Moss",            "desc": "Tier 1 Firestriker (Kindling Lv.1) — Knapped flint & dry moss bundle. ~11.5s base ignite. Click in Bag to set active!", "price": 0,     "sell": 0, "kind": "firestriker", "min_kindling_level": 1,  "unique_tool": true},
	"iron_strike_steel":       {"name": "Iron Strike-Steel",           "desc": "Tier 2 Firestriker (Kindling Lv.12) — Forged C-striker. ~9.2s ignite • +8% Burn Duration. Click in Bag to set active!", "price": 180,   "sell": 0, "kind": "firestriker", "min_kindling_level": 12, "unique_tool": true},
	"brass_tinderbox":         {"name": "Brass Tinderbox",             "desc": "Tier 3 Firestriker (Kindling Lv.25) — Charcloth brass box. ~7.4s ignite • +14% Burn • Rain-resistant! Click in Bag to set active!", "price": 620,   "sell": 0, "kind": "firestriker", "min_kindling_level": 25, "unique_tool": true},
	"spark_wheel_striker":     {"name": "Spark-Wheel Striker",         "desc": "Tier 4 Firestriker (Kindling Lv.40) — Mechanical flint wheel. ~5.6s ignite • +20% Burn • +10% Charcoal! Click in Bag to set active!", "price": 1850,  "sell": 0, "kind": "firestriker", "min_kindling_level": 40, "unique_tool": true},
	"stormflint_igniter":      {"name": "Stormflint Igniter",          "desc": "Tier 5 Firestriker (Kindling Lv.56) — Thunderstone striker. ~4.0s ignite • Lights in Heavy Storms • +26% Burn! Click in Bag to set active!", "price": 4600,  "sell": 0, "kind": "firestriker", "min_kindling_level": 56, "unique_tool": true},
	"emberglass_sun_lens":     {"name": "Emberglass Sun-Lens",         "desc": "Tier 6 Firestriker (Kindling Lv.72) — Focusing amber sun-lens. ~2.7s ignite • +34% Burn • +3% Cook Protect! Click in Bag to set active!", "price": 11500, "sell": 0, "kind": "firestriker", "min_kindling_level": 72, "unique_tool": true},
	"solara_hearthstone":      {"name": "Solara Hearthstone",          "desc": "Tier 7 Master Igniter (Kindling Lv.88) — Eternal sun-ember lantern. ~1.6s ignite • +42% Burn • +2m Hearth Buff! Click in Bag to set active!", "price": 28000, "sell": 0, "kind": "firestriker", "min_kindling_level": 88, "unique_tool": true},
	# Alchemy Field Alembic + 17 Distinct Alchemy Potions (Status Remedies, Combat Stat Tonics, Overworld Utility & Faint Revivals!)
	"field_alembic_kit":       {"name": "Field Alembic Kit",           "desc": "Portable brass alchemy distiller gifted by Apothecary Vespera. Click in Bag to brew Alchemy potions anywhere!", "price": 0, "sell": 0, "kind": "alembic_kit", "unique_tool": true, "icon_override": "aether_ether"},
	"alchemy_antidote_vial":   {"name": "Antidote Vial",               "desc": "Alchemy Remedy: Cures Poison / Toxic on any chosen Wildkin.", "price": 36,  "sell": 18,  "kind": "potion", "alchemy_potion": true, "cure_status": ["Poisoned", "Toxic"], "icon_override": "herb_tonic"},
	"alchemy_cooling_salve":   {"name": "Cooling Ember Salve",         "desc": "Alchemy Remedy: Cures Scorched / Burned & restores 15 HP.", "price": 52,  "sell": 26,  "kind": "potion", "alchemy_potion": true, "cure_status": ["Scorched", "Burned"], "heal": 15, "icon_override": "super_tonic"},
	"alchemy_brawler_tonic":   {"name": "Brawler's Tonic",             "desc": "Battle Potion: Grants +1 ATK stage to your active Wildkin for this battle.", "price": 68,  "sell": 34,  "kind": "potion", "alchemy_potion": true, "battle_stat_boost": {"atk": 1}, "icon_override": "herb_tonic"},
	"alchemy_focus_drops":     {"name": "Clarity Focus Drops",         "desc": "Alchemy Remedy: Clears Drowsy, Stunned, or Confused immediately.", "price": 76,  "sell": 38,  "kind": "potion", "alchemy_potion": true, "cure_status": ["Drowsy", "Stunned", "Confused"], "icon_override": "aether_ether"},
	"alchemy_aegis_draught":   {"name": "Ironbark Aegis Draught",      "desc": "Battle Potion: Grants +1 DEF stage to your active Wildkin for this battle.", "price": 88,  "sell": 44,  "kind": "potion", "alchemy_potion": true, "battle_stat_boost": {"def": 1}, "icon_override": "super_tonic"},
	"alchemy_calm_scent":      {"name": "Calm Resonance Scent",        "desc": "Battle Utility Potion: Adds +10% Bond Crystal resonance for this battle!", "price": 104, "sell": 52,  "kind": "potion", "alchemy_potion": true, "battle_bond_bonus": 0.10, "icon_override": "aether_ether"},
	"alchemy_aether_focus":    {"name": "Aether Focus Draught",        "desc": "Battle Potion: Grants +1 SPI stage to your active Wildkin for this battle.", "price": 116, "sell": 58,  "kind": "potion", "alchemy_potion": true, "battle_stat_boost": {"spi": 1}, "icon_override": "aether_ether"},
	"alchemy_wayfarer_mist":   {"name": "Warden's Ward Mist",        "desc": "Overworld Potion (6m): Calms weaker wild encounters so you can explore peacefully.", "price": 128, "sell": 64,  "kind": "potion", "alchemy_potion": true, "alchemy_buff": "ward_mist", "buff_val": 0.70, "buff_dur_s": 360.0, "buff_label": "Ward Mist (Calm Wilds)", "icon_override": "super_tonic"},
	"alchemy_ward_vial":       {"name": "Spirit Ward Vial",            "desc": "Battle Potion: Grants +1 RES stage to your active Wildkin for this battle.", "price": 136, "sell": 68,  "kind": "potion", "alchemy_potion": true, "battle_stat_boost": {"res": 1}, "icon_override": "super_tonic"},
	"alchemy_fleetfoot_vial":  {"name": "Fleetfoot Gale Vial",         "desc": "Battle Potion: Grants +1 SPD stage to your active Wildkin for this battle.", "price": 156, "sell": 78,  "kind": "potion", "alchemy_potion": true, "battle_stat_boost": {"spd": 1}, "icon_override": "herb_tonic"},
	"alchemy_tracker_draught": {"name": "Hunter's Tracker Brew",       "desc": "Overworld Potion (10m): +10% Rare Wildlife & Trophy Drop Odds!", "price": 184, "sell": 92,  "kind": "potion", "alchemy_potion": true, "alchemy_buff": "tracker_odds", "buff_val": 0.10, "buff_dur_s": 600.0, "buff_label": "+10% Rare Wildlife & Trophies", "icon_override": "solara_elixir"},
	"alchemy_panacea_draught": {"name": "Solara Panacea Draught",      "desc": "Master Remedy: Cures ANY status ailment & restores +40 HP to any Wildkin.", "price": 220, "sell": 110, "kind": "potion", "alchemy_potion": true, "cure_all_status": true, "heal": 40, "icon_override": "solara_elixir"},
	"alchemy_lure_elixir":     {"name": "Aether Lure Elixir",          "desc": "Overworld Potion (8m): Draws rarer & higher-tier Wildkin encounters!", "price": 290, "sell": 145, "kind": "potion", "alchemy_potion": true, "alchemy_buff": "lure_rare", "buff_val": 0.35, "buff_dur_s": 480.0, "buff_label": "Aether Lure (Rare Wildkin)", "icon_override": "aether_ether"},
	"alchemy_titan_draught":   {"name": "Titan's Guard Draught",       "desc": "Elite Battle Potion: Grants +1 ATK & +1 DEF stage simultaneously!", "price": 350, "sell": 175, "kind": "potion", "alchemy_potion": true, "battle_stat_boost": {"atk": 1, "def": 1}, "icon_override": "solara_elixir"},
	"alchemy_revival_draught": {"name": "Solara Revival Draught",      "desc": "Revival Potion: Revives a fainted Wildkin to 50% HP in or out of battle!", "price": 440, "sell": 220, "kind": "potion", "alchemy_potion": true, "revive_pct": 0.50, "icon_override": "solara_elixir"},
	"alchemy_arcane_elixir":   {"name": "Arcane Resonance Elixir",     "desc": "Elite Battle Potion: Grants +1 SPI & +1 RES stage simultaneously!", "price": 520, "sell": 260, "kind": "potion", "alchemy_potion": true, "battle_stat_boost": {"spi": 1, "res": 1}, "icon_override": "aether_ether"},
	"alchemy_phoenix_elixir":  {"name": "Phoenix Solara Elixir",       "desc": "Apex Revival Potion: Revives a fainted Wildkin to 100% HP & clears all status!", "price": 960, "sell": 480, "kind": "potion", "alchemy_potion": true, "revive_pct": 1.00, "cure_all_status": true, "icon_override": "solara_elixir"},
	# Tiered Subterranean Cave Encounter Alchemy Potions (3 Repel Tiers & 3 Lure Tiers!)
	"alchemy_cave_hush_vial":        {"name": "Cavern Hush Vial",       "desc": "Cave Potion (8m): Reduces subterranean cave Wildkin encounter rate by 40%.", "price": 48,  "sell": 24,  "kind": "potion", "alchemy_potion": true, "alchemy_buff": "cave_repel",     "buff_val": 0.40, "buff_dur_s": 480.0, "buff_label": "-40% Cave Encounters", "icon_override": "herb_tonic"},
	"alchemy_deep_ward_tonic":       {"name": "Deep Ward Tonic",        "desc": "Cave Potion (10m): Reduces subterranean cave Wildkin encounter rate by 70%.", "price": 116, "sell": 58,  "kind": "potion", "alchemy_potion": true, "alchemy_buff": "cave_repel",     "buff_val": 0.70, "buff_dur_s": 600.0, "buff_label": "-70% Cave Encounters", "icon_override": "super_tonic"},
	"alchemy_silent_depths_elixir":  {"name": "Silent Depths Elixir",   "desc": "Cave Potion (12m): Silences 100% of wild cave encounters so you can mine in total peace!", "price": 208, "sell": 104, "kind": "potion", "alchemy_potion": true, "alchemy_buff": "cave_repel",     "buff_val": 1.00, "buff_dur_s": 720.0, "buff_label": "-100% Cave Encounters", "icon_override": "solara_elixir"},
	"alchemy_echo_lure_vial":        {"name": "Echo Lure Vial",         "desc": "Cave Potion (8m): Resonates through cavern tunnels to increase cave Wildkin encounters by +50%.", "price": 64,  "sell": 32,  "kind": "potion", "alchemy_potion": true, "alchemy_buff": "cave_lure",      "buff_val": 0.50, "buff_dur_s": 480.0, "buff_label": "+50% Cave Encounters", "icon_override": "aether_ether"},
	"alchemy_cavern_call_brew":      {"name": "Cavern Call Brew",       "desc": "Cave Potion (10m): Echoes across deep shafts to double cave Wildkin encounter rate (+100%).", "price": 132, "sell": 66,  "kind": "potion", "alchemy_potion": true, "alchemy_buff": "cave_lure",      "buff_val": 1.00, "buff_dur_s": 600.0, "buff_label": "+100% Cave Encounters", "icon_override": "aether_ether"},
	"alchemy_abyssal_beacon_elixir": {"name": "Abyssal Beacon Elixir",  "desc": "Cave Potion (12m): +175% cave Wildkin encounter rate & strongly boosts Rare Cave Wildkin odds!", "price": 272, "sell": 136, "kind": "potion", "alchemy_potion": true, "alchemy_buff": "cave_lure_rare", "buff_val": 1.75, "buff_dur_s": 720.0, "buff_label": "+175% Cave & Rare Lure", "icon_override": "solara_elixir"},
	"cooked_catfish_platter":  {"name": "Blackened Catfish Platter",   "desc": "Turn Meal: Cast-iron spiced river catfish restoring 195 HP to any chosen Wildkin.", "price": 192, "sell": 96, "kind": "food", "cooked_food": true, "heal": 195},
	"cooked_starberry_tart":   {"name": "Starberry Blossom Tart",      "desc": "Turn Meal: Full Heal on any chosen Wildkin + Grants +12% Gathering XP across all skills (6m)!", "price": 380, "sell": 190, "kind": "food", "cooked_food": true, "heal": 999, "buff_type": "all_xp", "buff_val": 0.12, "buff_dur_s": 360.0, "buff_label": "+12% All Gathering XP"},
	"cooked_cedar_salmon":     {"name": "Cedar-Planked Salmon",        "desc": "Turn Meal: Smoky cedar-roasted crimson salmon restoring 240 HP to any chosen Wildkin.", "price": 260, "sell": 130, "kind": "food", "cooked_food": true, "heal": 240},
	"cooked_sturgeon_feast":   {"name": "Royal Solara Sturgeon Feast", "desc": "Turn Feast: Full Party Heal + Grants +15% ALL Gathering Skills & XP for 8 minutes!", "price": 620, "sell": 310, "kind": "food", "cooked_food": true, "heal": 999, "full_party_heal": true, "buff_type": "all_gather", "buff_val": 0.15, "buff_dur_s": 480.0, "buff_label": "+15% ALL Gathering & XP"},
	"burnt_dish":              {"name": "Charred Skillet Scrap",       "desc": "Left over the coals a little too long!", "price": 2, "sell": 1, "kind": "food", "cooked_food": true},
	# Kindling Charcoal Byproduct
	"seasoned_charcoal":       {"name": "Seasoned Charcoal",           "desc": "Dense hearth charcoal left behind by stoking Oak or higher timber. Used in future forging & crafting!", "price": 28, "sell": 14, "kind": "material"},
	# Hunting Bows (8 Progressive Hunting Tools — Slot 5 on Tool Belt!)
	"ashwood_shortbow":        {"name": "Ashwood Shortbow",            "desc": "Tier 1 Bow (Lv. 1) — Starter hunting bow. Damage 12 • Range 8.8m • +8% Clean Crit.", "price": 0,     "sell": 0, "kind": "tool", "tool_kind": "hunting_bow", "min_hunting_level": 1,  "unique_tool": true},
	"willow_hunting_bow":      {"name": "Willow Hunting Bow",          "desc": "Tier 2 Bow (Lv. 10) — Supple draw. Damage 18 • Range 9.6m • +5% Aim • +12% Crit.", "price": 240,   "sell": 0, "kind": "tool", "tool_kind": "hunting_bow", "min_hunting_level": 10, "unique_tool": true},
	"birch_recurve_bow":       {"name": "Birch Recurve Bow",           "desc": "Tier 3 Bow (Lv. 20) — Crisp recurve limbs. Damage 26 • Range 10.4m • +10% Aim • +16% Crit.", "price": 780,   "sell": 0, "kind": "tool", "tool_kind": "hunting_bow", "min_hunting_level": 20, "unique_tool": true},
	"oak_longbow":             {"name": "Sunmeadow Oak Longbow",       "desc": "Tier 4 Bow (Lv. 30) — Heavy stag-hunter draw. Damage 35 • Range 11.2m • +15% Aim • +20% Crit.", "price": 1850,  "sell": 0, "kind": "tool", "tool_kind": "hunting_bow", "min_hunting_level": 30, "unique_tool": true},
	"pine_composite_bow":      {"name": "Pine Composite Bow",          "desc": "Tier 5 Bow (Lv. 40) — Horn-backed range bow. Damage 46 • Range 12.0m • +20% Aim • +24% Crit.", "price": 3600,  "sell": 0, "kind": "tool", "tool_kind": "hunting_bow", "min_hunting_level": 40, "unique_tool": true},
	"ironbark_warbow":         {"name": "Ironbark Warbow",             "desc": "Tier 6 Bow (Lv. 50) — Bear & wolf grade draw. Damage 60 • Range 12.8m • +25% Aim • +28% Crit.", "price": 6800,  "sell": 0, "kind": "tool", "tool_kind": "hunting_bow", "min_hunting_level": 50, "unique_tool": true},
	"yew_greatbow":            {"name": "Golden Yew Greatbow",         "desc": "Tier 7 Bow (Lv. 65) — Master ranger greatbow. Damage 78 • Range 13.6m • +32% Aim • +34% Crit.", "price": 14500, "sell": 0, "kind": "tool", "tool_kind": "hunting_bow", "min_hunting_level": 65, "unique_tool": true},
	"solara_sovereign_bow":    {"name": "Solara Sovereign Bow",        "desc": "Tier 8 Bow (Lv. 80) — Radiant apex bow. Damage 98 • Range 14.5m • +40% Aim • +42% Crit!", "price": 32000, "sell": 0, "kind": "tool", "tool_kind": "hunting_bow", "min_hunting_level": 80, "unique_tool": true},
	# Hunting Arrows (7 Quiver Ammunition Tiers)
	"flint_arrows":            {"name": "Flint Arrows",                "desc": "Tier 1 Arrows (Lv. 1) — Damage +8 • Pierce 1. Ideal for Meadow Rabbits.", "price": 2,  "sell": 1,  "kind": "ammo", "min_hunting_level": 1},
	"copperhead_arrows":       {"name": "Copperhead Arrows",           "desc": "Tier 2 Arrows (Lv. 10) — Damage +14 • Pierce 2. Clean penetration on Woodland Does.", "price": 5,  "sell": 2,  "kind": "ammo", "min_hunting_level": 10},
	"bronze_bodkin_arrows":    {"name": "Bronze Bodkin Arrows",        "desc": "Tier 3 Arrows (Lv. 20) — Damage +22 • Pierce 3. Pierces Antlered Stag hide cleanly.", "price": 10, "sell": 4,  "kind": "ammo", "min_hunting_level": 20},
	"iron_broadhead_arrows":   {"name": "Iron Broadhead Arrows",       "desc": "Tier 4 Arrows (Lv. 30) — Damage +32 • Pierce 4. Built for Gray Wolves & Stags.", "price": 18, "sell": 8,  "kind": "ammo", "min_hunting_level": 30},
	"steel_barbed_arrows":     {"name": "Steel Barbed Arrows",         "desc": "Tier 5 Arrows (Lv. 45) — Damage +46 • Pierce 5. Pierces thick Brown Bear & Crowned Stag hide!", "price": 32, "sell": 15, "kind": "ammo", "min_hunting_level": 45},
	"mythril_piercer_arrows":  {"name": "Mythril Piercer Arrows",      "desc": "Tier 6 Arrows (Lv. 60) — Damage +64 • Pierce 6. Feather-light master ranger arrows.", "price": 56, "sell": 26, "kind": "ammo", "min_hunting_level": 60},
	"solara_sunfire_arrows":   {"name": "Solara Sunfire Arrows",       "desc": "Tier 7 Arrows (Lv. 75) — Damage +84 • Pierce 7. Legendary apex hunting ammunition!", "price": 95, "sell": 44, "kind": "ammo", "min_hunting_level": 75},
	# Lv.99 Skill Mastery Capes (Purchased for 50,000 G from each Skill Master at Lv.99 — auto-Trims in Gold at 2+ Lv.99s!)
	"cape_woodcutting":        {"name": "Timberwright's Mastery Cape", "desc": "Lv.99 Woodcutting Mastery Cape (Old Garrick). While worn: +10% chop speed & +5% bonus Double-Log chance on any tree!", "price": 50000, "sell": 0, "kind": "cape", "skill_id": "woodcutting", "unique_tool": true},
	"cape_fishing":            {"name": "Riverlord's Mastery Cape",    "desc": "Lv.99 Fishing Mastery Cape (Angler Barnaby). While worn: +12% Trophy catch odds & 35% chance to preserve bait on every catch!", "price": 50000, "sell": 0, "kind": "cape", "skill_id": "fishing", "unique_tool": true},
	"cape_harvesting":         {"name": "Verdant Forager's Cape",      "desc": "Lv.99 Harvesting Mastery Cape (Herbalist Fern). While worn: +10% gathering pace & +6% bonus Double-Harvest chance!", "price": 50000, "sell": 0, "kind": "cape", "skill_id": "harvesting", "unique_tool": true},
	"cape_cooking":            {"name": "Grand Hearthmaster's Cape",   "desc": "Lv.99 Cooking Mastery Cape (Grandma Maren). While worn: NEVER burn any dish (0% burn rate) on any fire or stove!", "price": 50000, "sell": 0, "kind": "cape", "skill_id": "cooking", "unique_tool": true},
	"cape_hunting":            {"name": "Wildwood Ranger's Cape",      "desc": "Lv.99 Hunting Mastery Cape (Huntsman Dain). While worn: +12% Perfected Pelt odds & +6% Rare Trophy drop chance!", "price": 50000, "sell": 0, "kind": "cape", "skill_id": "hunting", "unique_tool": true},
	"cape_kindling":           {"name": "Eternal Ember Cape",          "desc": "Lv.99 Kindling Mastery Cape (Emberkeeper Torin). While worn: Eternal Firestriker, +25% faster lighting & +25% longer campfires!", "price": 50000, "sell": 0, "kind": "cape", "skill_id": "kindling", "unique_tool": true},
	"cape_alchemy":            {"name": "Sovereign Alchemist's Cape",  "desc": "Lv.99 Alchemy Mastery Cape (Apothecary Vespera). While worn: +5% bonus Double-Brew chance & +20% longer elixir duration!", "price": 50000, "sell": 0, "kind": "cape", "skill_id": "alchemy", "unique_tool": true},
	"cape_mining":             {"name": "Deepvein Forgemaster's Cape", "desc": "Lv.99 Mining Mastery Cape. While worn: +10% mining pace & +5% bonus Uncut Gem discovery chance!", "price": 50000, "sell": 0, "kind": "cape", "skill_id": "mining", "unique_tool": true},
	# Deployable Hunting Traps & Cages (6 Tiers)
	"twig_snare":              {"name": "Twig Snare",                  "desc": "Trap (Hunting Lv. 8) — Set & bait on route grass to catch Meadow Rabbits.", "price": 35,   "sell": 15,  "kind": "trap", "min_hunting_level": 8},
	"woven_box_trap":          {"name": "Woven Box Trap",              "desc": "Cage Trap (Hunting Lv. 18) — High-success rabbit cage that preserves pristine pelts!", "price": 110,  "sell": 48,  "kind": "trap", "min_hunting_level": 18},
	"reed_frog_trap":          {"name": "Reed Frog Trap",              "desc": "Water-Edge Trap (Hunting Lv. 25) — Set near rivers or ponds with insects to trap Live River Frogs & rare Golden Bullfrogs for Fishing bait!", "price": 220,  "sell": 96,  "kind": "trap", "min_hunting_level": 25},
	"cord_trail_snare":        {"name": "Cord Trail Snare",            "desc": "Trap (Hunting Lv. 32) — Heavy woodland snare baited with fruit for Does & Stags.", "price": 340,  "sell": 150, "kind": "trap", "min_hunting_level": 32},
	"ironjaw_wolf_snare":      {"name": "Ironjaw Wolf Snare",          "desc": "Trap (Hunting Lv. 48) — Reinforced meat-baited trap built for Wild Gray Wolves.", "price": 860,  "sell": 390, "kind": "trap", "min_hunting_level": 48},
	"reinforced_bear_cage":    {"name": "Reinforced Bear Cage",        "desc": "Heavy Cage (Hunting Lv. 62) — Timber-and-iron trap baited with fish or meat for Brown Bears!", "price": 1950, "sell": 880, "kind": "trap", "min_hunting_level": 62},
	# Raw Game Meats, Pelts, Hides & Antler Trophies
	"raw_rabbit":              {"name": "Raw Rabbit",                  "desc": "Fresh wild rabbit meat. Roast over a Kindling campfire or use as wolf bait!", "price": 14,  "sell": 7,   "kind": "meat", "hunting_loot": true},
	"raw_venison":             {"name": "Raw Venison",                 "desc": "Tender woodland venison cut. Cooks into Hunter's Venison or baits predator traps!", "price": 30,  "sell": 15,  "kind": "meat", "hunting_loot": true},
	"raw_wolf_haunch":         {"name": "Raw Wolf Haunch",             "desc": "Lean wild game meat ideal for smoking into long-lasting Trail Jerky.", "price": 46,  "sell": 23,  "kind": "meat", "hunting_loot": true},
	"raw_boar_shank":          {"name": "Raw Wild Boar Shank",         "desc": "Hearty nocturnal boar cut — roasts into a rich campfire shank!", "price": 38,  "sell": 19,  "kind": "meat", "hunting_loot": true},
	"raw_bear_steak":          {"name": "Raw Bear Steak",              "desc": "Thick prime bear cut that sears into a hearty restorative hearth steak!", "price": 76,  "sell": 38,  "kind": "meat", "hunting_loot": true},
	"rabbit_pelt":             {"name": "Soft Rabbit Pelt",            "desc": "Warm woodland rabbit fur prized by village outfitters and leatherworkers.", "price": 18,  "sell": 9,   "kind": "pelt", "hunting_loot": true},
	"soft_deerskin":           {"name": "Soft Deerskin",               "desc": "Supple woodland deerskin hide — valuable to outfitters & future crafting.", "price": 44,  "sell": 22,  "kind": "pelt", "hunting_loot": true},
	"coarse_boar_hide":        {"name": "Coarse Boar Hide",            "desc": "Tough bristly woodland boar hide valued for sturdy leatherwork.", "price": 66,  "sell": 33,  "kind": "pelt", "hunting_loot": true},
	"sturdy_wolf_pelt":        {"name": "Sturdy Wolf Pelt",            "desc": "Thick silver-gray wolf fur prized by northern rangers and tailors.", "price": 88,  "sell": 44,  "kind": "pelt", "hunting_loot": true},
	"thick_bear_hide":         {"name": "Thick Bear Hide",             "desc": "Heavy rugged brown bear hide worth a hefty pouch of gold.", "price": 148, "sell": 74,  "kind": "pelt", "hunting_loot": true},
	"perfected_rabbit_pelt":   {"name": "Perfected Rabbit Pelt",       "desc": "Flawless, unmarred woodland rabbit fur taken with precision arrows — sells for 2.5× gold & ideal for fine crafting!", "price": 46,  "sell": 23,  "kind": "pelt", "hunting_loot": true, "perfected": true},
	"perfected_deerskin":      {"name": "Perfected Deerskin",          "desc": "Pristine, unblemished deerskin harvested cleanly — sells for 2.5× gold & prized by master leatherworkers!", "price": 110, "sell": 55,  "kind": "pelt", "hunting_loot": true, "perfected": true},
	"perfected_boar_hide":     {"name": "Perfected Boar Hide",         "desc": "Supple, cleanly harvested boar leather with zero arrow tearing — worth 2.5× gold!", "price": 166, "sell": 83,  "kind": "pelt", "hunting_loot": true, "perfected": true},
	"perfected_wolf_pelt":     {"name": "Perfected Wolf Pelt",         "desc": "Lustrous, unmarred silver wolf fur prized by grand tailors — worth 2.5× gold!", "price": 220, "sell": 110, "kind": "pelt", "hunting_loot": true, "perfected": true},
	"perfected_bear_hide":     {"name": "Perfected Bear Hide",         "desc": "Masterwork, flawless thick bear hide harvested with precision arrows — commands a small fortune!", "price": 370, "sell": 185, "kind": "pelt", "hunting_loot": true, "perfected": true},
	"boar_tusks":              {"name": "Wild Boar Tusks",             "desc": "Curved ivory tusks from a nocturnal woodland boar — prized hunter's trophy!", "price": 84,  "sell": 42,  "kind": "trophy", "hunting_loot": true},
	"stag_antlers":            {"name": "Stag Antlers",                "desc": "Fine branching antlers from a wild woodland buck — prized hunter's trophy!", "price": 96,  "sell": 48,  "kind": "trophy", "hunting_loot": true},
	"royal_crown_antlers":     {"name": "Royal Crowned Antlers",       "desc": "★ ULTRA-RARE TROPHY: Magnificent pale-ivory antlers from a legendary Royal Crowned Stag!", "price": 420, "sell": 210, "kind": "trophy", "hunting_loot": true},
	"lucky_rabbits_foot":      {"name": "Lucky Rabbit's Foot",         "desc": "★ RARE HUNTER FIND: A soft lucky meadow charm coveted by travelers and merchants.", "price": 90,  "sell": 45,  "kind": "trophy", "hunting_loot": true},
	"pristine_wolf_fang":      {"name": "Pristine Wolf Fang",          "desc": "★ RARE HUNTER FIND: Razor-sharp ivory fang from a nocturnal timberland wolf.", "price": 170, "sell": 85,  "kind": "trophy", "hunting_loot": true},
	"grizzly_claw":            {"name": "Grizzly Bear Claw",           "desc": "★ RARE HUNTER FIND: Massive curved claw from a wild woodland bear — prized hunter keepsake!", "price": 250, "sell": 125, "kind": "trophy", "hunting_loot": true},
	"wild_honeycomb":          {"name": "Wild Golden Honeycomb",       "desc": "★ RARE HUNTER FIND: Sweet golden forest honeycomb raided by bears! Holdable/Use (+75 HP) or sell for 70 G.", "price": 140, "sell": 70,  "kind": "food", "hunting_loot": true, "holdable": true, "heal": 75},
	# 5 New Cooked Game Meat Meals
	"cooked_roast_rabbit":     {"name": "Campfire Roast Rabbit",       "desc": "Holdable Snack or Turn Use: Restores 42 HP to any Wildkin (auto-eats at ≤50% HP).", "price": 32,  "sell": 16,  "kind": "food", "cooked_food": true, "holdable": true, "heal": 42},
	"cooked_venison_roast":    {"name": "Herb-Crusted Venison",        "desc": "Turn Meal: Restores 82 HP to any Wildkin + Grants +10% Hunting Aim & Trap Luck (5m).", "price": 76,  "sell": 38,  "kind": "food", "cooked_food": true, "heal": 82, "buff_type": "hunting", "buff_val": 0.10, "buff_dur_s": 300.0, "buff_label": "+10% Hunting Aim & Traps"},
	"cooked_boar_roast":       {"name": "Glazed Boar Hearth Shank",    "desc": "Holdable Snack or Turn Use: Restores 102 HP to any Wildkin (auto-eats at ≤50% HP).", "price": 96,  "sell": 48,  "kind": "food", "cooked_food": true, "holdable": true, "heal": 102},
	"cooked_wolf_jerky":       {"name": "Smoked Trail Jerky",          "desc": "Holdable Snack or Turn Use: Restores 115 HP to any Wildkin (auto-eats at ≤50% HP).", "price": 112, "sell": 56,  "kind": "food", "cooked_food": true, "holdable": true, "heal": 115},
	"cooked_bear_steak":       {"name": "Hearty Bear Hearth Steak",    "desc": "Turn Meal: Restores 185 HP to any Wildkin + Grants +10% All Gathering XP (6m).", "price": 188, "sell": 94,  "kind": "food", "cooked_food": true, "heal": 185, "buff_type": "all_xp", "buff_val": 0.10, "buff_dur_s": 360.0, "buff_label": "+10% All Gathering XP"},
	# Miller Pip's Windmill Quest Item
	"oak_mill_pin": {"name": "Seasoned Oak Mill Pin", "desc": "A sturdy hand-carved oak gear pin shaped by Carpenter Rowan. Fit it into the Sunmeadow Windmill to unjam the millstones!", "price": 0, "sell": 0, "kind": "quest"},
	# Outfitter Galen's Tool Belt Upgrades (0 slots by default -> 2 / 3 / 4 / 5 quick-draw slots!)
	"tool_belt_2": {"name": "2-Slot Leather Tool Belt", "desc": "Unlocks a 2-slot Quick Tool Belt ([1–2] hotkeys & quick-switching). Tools on your belt don't use Bag slots!", "price": 2000, "sell": 800, "kind": "gear_upgrade", "upgrade_kind": "tool_belt", "belt_slots": 2},
	"tool_belt_3": {"name": "3-Slot Ranger Tool Belt",  "desc": "Upgrades your Quick Tool Belt to 3 slots ([1–3] hotkeys, drag-and-drop & quick-switching, frees 3 Bag slots!).", "price": 6000, "sell": 2400, "kind": "gear_upgrade", "upgrade_kind": "tool_belt", "belt_slots": 3},
	"tool_belt_4": {"name": "4-Slot Hunter Tool Belt",  "desc": "Upgrades your Quick Tool Belt to 4 slots ([1–4] hotkeys, drag-and-drop & quick-switching, frees 4 Bag slots!).", "price": 9000, "sell": 3600, "kind": "gear_upgrade", "upgrade_kind": "tool_belt", "belt_slots": 4},
	"tool_belt_5": {"name": "5-Slot Solara Master Belt","desc": "Masterwork 5-slot Quick Tool Belt — carry Rod, Axe, Sickle, Pickaxe & Bow on your belt at once!", "price": 20000, "sell": 8000, "kind": "gear_upgrade", "upgrade_kind": "tool_belt", "belt_slots": 5},
	# Outfitter Galen's Progressive Backpack Upgrades (16 default -> 24 / 36 / 52 / 75 / 110 slots!)
	"bag_satchel_24":    {"name": "Forager's Leather Satchel",   "desc": "Upgrades your Bag capacity to 24 unique item slots (up from 16). Stackables take 1 slot; Quest & belted tools are free!", "price": 1500,  "sell": 600, "kind": "gear_upgrade", "upgrade_kind": "bag", "bag_slots": 24},
	"bag_rucksack_36":   {"name": "Ranger's Stitched Rucksack",  "desc": "Upgrades your Bag capacity to 36 unique item slots. Built for longer valley foraging, fishing & hunting trips.", "price": 4500,  "sell": 1800, "kind": "gear_upgrade", "upgrade_kind": "bag", "bag_slots": 36},
	"bag_wayfarer_52":   {"name": "Reinforced Warden's Pack",  "desc": "Upgrades your Bag capacity to 52 unique item slots — structured leather compartments for serious multi-skill runs.", "price": 10000, "sell": 4000, "kind": "gear_upgrade", "upgrade_kind": "bag", "bag_slots": 52},
	"bag_expedition_75": {"name": "Expedition Master's Pack",    "desc": "Upgrades your Bag capacity to 75 unique item slots — grand adventurer's pack with twin pouches & bronze trim.", "price": 22000, "sell": 8800, "kind": "gear_upgrade", "upgrade_kind": "bag", "bag_slots": 75},
	"bag_solara_110":    {"name": "Solara Aether-Weave Pack",    "desc": "Endgame luxury backpack expanding your Bag to 110 unique item slots with celestial Aether-woven capacity!", "price": 45000, "sell": 18000, "kind": "gear_upgrade", "upgrade_kind": "bag", "bag_slots": 110},
}

var active_bait_id: String = "none"
var active_tool_id: String = "" # Currently held active tool in hand (rods, axes, sickles, pickaxes, hunting bows)
const TOOL_BELT_SIZE: int = 5
# Tool Belt & Bag Capacities (start with 0 Tool Belt slots & 16-slot Starter Travel Pack — upgrade at Outfitter Galen!)
var tool_belt_capacity: int = 0
const MAX_BAG_STACK_SIZE: int = 60
var bag_capacity: int = 16
# Up to 5 Quick Tool Belt slots unlocked via Outfitter Galen (2 -> 3 -> 4 -> 5 slots)
var tool_belt: Array[String] = ["", "", "", "", ""]

func reset_new_game(p_name: String, preset: String, top_name: String = "Classic", bottom_name: String = "Classic") -> void:
	_save_session_initialized = true
	player_name = p_name.strip_edges()
	if player_name.is_empty():
		player_name = "EJ"
	hero_preset = preset
	outfit_tint = Color.WHITE
	outfit_top_name = top_name
	outfit_bottom_name = bottom_name
	gold = 120
	rank = "Unbound"
	starter_chosen = false
	starter_species = ""
	current_zone_id = "sunmeadow_village"
	pending_spawn_facing = ""
	saved_facing_yaw = 0.0
	current_interior_id = ""
	return_world_pos = Vector3(-2.4, 0.0, 7.6) # All new players spawn beside the Sunmeadow Waystone!
	has_saved_world_pos = false
	saved_interior_pos = Vector3.ZERO
	saved_interior_floor = 1
	has_saved_interior_pos = false
	clear_active_player()
	party.clear()
	inventory = {
		"aether_prism": 5,
		"herb_tonic": 3,
		"crisp_sunapple": 2,
	}
	active_bait_id = "none"
	active_tool_id = ""
	tool_belt_capacity = 0
	bag_capacity = 16
	tool_belt = ["", "", "", "", ""]
	caught_fish.clear()
	fish_records.clear()
	item_recent_seq.clear()
	_item_recent_counter = 1
	skills = {
		"harvesting": {"name": "Harvesting", "level": 1, "xp": 0, "unlocked": false},
		"fishing": {"name": "Fishing", "level": 1, "xp": 0, "unlocked": false},
		"woodcutting": {"name": "Woodcutting", "level": 1, "xp": 0, "unlocked": false},
		"mining": {"name": "Mining", "level": 1, "xp": 0, "unlocked": false},
		"cooking": {"name": "Cooking", "level": 1, "xp": 0, "unlocked": false},
		"kindling": {"name": "Kindling", "level": 1, "xp": 0, "unlocked": false},
		"hunting": {"name": "Hunting", "level": 1, "xp": 0, "unlocked": false},
		"alchemy": {"name": "Alchemy", "level": 1, "xp": 0, "unlocked": false},
	}
	active_food_buff.clear()
	active_drink_buff.clear()
	active_alchemy_buff.clear()
	active_hearth_buff.clear()
	active_smoke_buff.clear()
	active_firestriker_id = ""
	trainer_challengers.clear()
	active_arrow_id = ""
	active_traps.clear()
	hunting_records.clear()
	_trap_uid_seq = 1
	searched_containers.clear()
	flags = {
		"met_aldric": false,
		"bonded_starter": false,
		"guildhall_ambush_done": false,
		"defeated_kael_lab": false,
		"warned_bram_r1": false,
		"checked_hunters_camp_r1": false,
		"mina_pass_stage": 0,
		"mina_pass_reported_dain": false,
		"barnaby_rod_quest_started": false,
		"found_brass_reel": false,
		"earned_fishing_rod": false,
		"garrick_wc_stage": 0,
		"woodcutting_unlocked": false,
		"dain_hunt_stage": 0,
		"hunting_unlocked": false,
		"fern_harv_stage": 0,
		"harvesting_unlocked": false,
		"maren_cook_stage": 0,
		"cooking_unlocked": false,
		"pip_mill_stage": 0,
		"windmill_unlocked": false,
		"dain_daily_count": 0,
		"dain_daily_active": {},
		"dain_daily_next_unix": 0.0,
		"fern_daily_count": 0,
		"fern_daily_active": {},
		"fern_daily_next_unix": 0.0,
		"maren_daily_count": 0,
		"maren_daily_active": {},
		"maren_daily_next_unix": 0.0,
		"garrick_daily_count": 0,
		"garrick_daily_active": {},
		"garrick_daily_next_unix": 0.0,
		"caught_first_fish": false,
		"harvested_first_fruit": false,
		"seen_prologue_cutscene": false,
		"seen_guildhall_cutscene": false,
		"seen_bond_cutscene": false,
	}
	save_game()
	state_changed.emit()

# ==============================================================================
# WILDKIN CREATION, STATS, MOVES, HEALING & BONDING (Exact Original 2D Engine!)
# ==============================================================================
func wildkin_xp_for_level(lvl: int) -> int:
	if lvl <= 1:
		return 16
	return int(floor(16.0 * pow(float(lvl), 2.32)))

func wildkin_next_level_xp(lvl: int) -> int:
	return maxi(16, wildkin_xp_for_level(lvl + 1) - wildkin_xp_for_level(lvl))

func calc_wildkin_battle_xp(enemy_species_id: String, enemy_level: int, is_trainer: bool = false) -> int:
	var sp: Dictionary = SPECIES_DB.get(enemy_species_id, SPECIES_DB["pipmouse"])
	var base_exp := float(sp.get("base_exp", 40))
	var mult := 1.55 if is_trainer else 1.0
	# Apply Kindling Hearth Warmth (+6% Pine / +8% Aetherwood) & Drink Buff (+8% Sunberry Cider / +10% Lavender Cider)!
	var bonus_mult := 1.0 + get_hearth_buff_bonus("battle_xp") + get_drink_buff_bonus("battle_xp")
	return maxi(6, int(round(((base_exp * float(maxi(1, enemy_level))) / 4.0) * mult * bonus_mult)))

func calc_battle_gold_reward(enemy_level: int, is_trainer: bool = false, explicit_trainer_gold: int = 0) -> int:
	if is_trainer and explicit_trainer_gold > 0:
		return explicit_trainer_gold
	var lv := maxi(1, enemy_level)
	# Early wild Wildkin drop a modest 3-10 Gold, scaling gently by +8% per level for tougher late-game zones!
	var base_roll := float(randi_range(3, 10))
	var level_scale := 1.0 + float(lv - 1) * 0.08
	var trainer_mult := 1.45 if is_trainer else 1.0
	return maxi(3, int(round(base_roll * level_scale * trainer_mult)))

func get_species_rarity_tier(species_id: String) -> String:
	return str(SPECIES_DB.get(species_id, {}).get("rarity_tier", "common"))

func get_elite_odds_denom(species_id: String) -> int:
	var tier := get_species_rarity_tier(species_id)
	if tier in ["ultra_rare", "legendary", "mythic"]:
		return 6000
	return 5000

func roll_is_elite(species_id: String) -> bool:
	var denom := get_elite_odds_denom(species_id)
	return randi_range(1, denom) == 1

func roll_natural_lean_id() -> String:
	var keys := NATURAL_LEANS_DB.keys()
	return str(keys[randi() % keys.size()])

func get_wildkin_lean(wk: Dictionary) -> Dictionary:
	var lid := str(wk.get("natural_lean", "vanguard"))
	if not NATURAL_LEANS_DB.has(lid):
		lid = "vanguard"
	return NATURAL_LEANS_DB[lid]

func get_wildkin_instinct(wk: Dictionary) -> Dictionary:
	var sp_id := str(wk.get("species_id", "bramblet"))
	var sp: Dictionary = SPECIES_DB.get(sp_id, {})
	var iid := str(wk.get("instinct_id", sp.get("instinct_id", "primal_grit")))
	if not BOND_INSTINCTS_DB.has(iid):
		iid = "primal_grit"
	var base: Dictionary = BOND_INSTINCTS_DB[iid].duplicate()
	base["awakened"] = int(wk.get("bond", 10)) >= 50
	if bool(wk.get("is_elite", false)):
		base["is_elite_trait"] = true
		base["name"] = "Sovereign " + str(base["name"])
		base["elite_desc"] = "ELITE TRAIT — Sovereign Aura: +8% crit rate, +6% all move power, and reduces incoming damage by 6% (only Elite Wildkin possess this!)."
	else:
		base["is_elite_trait"] = false
		base["elite_desc"] = ""
	return base

func get_wildkin_battle_sprite_path(wk: Dictionary) -> String:
	var sp_id := str(wk.get("species_id", "bramblet"))
	if bool(wk.get("is_elite", false)):
		var ep := "res://assets/sprites/elite-%s.png" % sp_id
		if ResourceLoader.exists(ep) or FileAccess.file_exists(ProjectSettings.globalize_path(ep)):
			return ep
	return str(SPECIES_DB.get(sp_id, SPECIES_DB["bramblet"]).get("sprite", "res://assets/sprites/bramblet.png"))

func get_wildkin_potential_label(wk: Dictionary) -> String:
	var ivs: Dictionary = wk.get("ivs", {})
	var total := 0
	for k in ["hp", "atk", "def", "spi", "res", "spd"]:
		total += int(ivs.get(k, 15))
	if bool(wk.get("is_elite", false)) or total >= 152:
		return "Radiant Potential"
	if total >= 122:
		return "Exceptional"
	if total >= 88:
		return "Strong"
	return "Steady"

func reorder_wildkin_move(party_idx: int, from_idx: int, to_idx: int) -> bool:
	if party_idx < 0 or party_idx >= party.size():
		return false
	var wk: Dictionary = party[party_idx]
	var moves: Array = wk.get("moves", [])
	if from_idx < 0 or from_idx >= moves.size() or to_idx < 0 or to_idx >= moves.size() or from_idx == to_idx:
		return false
	var tmp: Variant = moves[from_idx]
	moves[from_idx] = moves[to_idx]
	moves[to_idx] = tmp
	wk["moves"] = moves
	save_game()
	state_changed.emit()
	return true

func use_supply_item_on_wildkin(item_id: String, target_party_idx: int) -> Dictionary:
	if target_party_idx < 0 or target_party_idx >= party.size():
		return {"ok": false, "msg": "No Wildkin selected!"}
	if int(inventory.get(item_id, 0)) <= 0:
		return {"ok": false, "msg": "You don't have any left!"}
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if meta.is_empty():
		return {"ok": false, "msg": "Unknown item!"}
	if str(meta.get("kind", "")) == "food" or bool(meta.get("cooked_food", false)):
		return eat_cooked_food(item_id, target_party_idx)
	var wk: Dictionary = party[target_party_idx]
	normalize_wildkin(wk)
	var heal_amt := int(meta.get("heal", 0))
	var pp_amt := int(meta.get("pp_restore", 0))
	var did_any := false
	var notes: Array[String] = []
	if heal_amt > 0 and int(wk["hp"]) < int(wk["max_hp"]):
		var before_hp := int(wk["hp"])
		wk["hp"] = mini(int(wk["max_hp"]), before_hp + heal_amt)
		did_any = true
		notes.append("+%d HP" % (int(wk["hp"]) - before_hp))
	if pp_amt > 0:
		var restored_any := false
		for ms in wk.get("moves", []):
			if typeof(ms) == TYPE_DICTIONARY and int(ms.get("uses", 0)) < int(ms.get("max_uses", 30)):
				ms["uses"] = mini(int(ms.get("max_uses", 30)), int(ms.get("uses", 0)) + pp_amt)
				restored_any = true
		if restored_any:
			did_any = true
			notes.append("Moves recharged")
	if not did_any:
		return {"ok": false, "msg": "%s is already at full health & uses!" % str(wk["name"])}
	consume_item(item_id, 1)
	wk["bond"] = mini(100, int(wk.get("bond", 10)) + 1)
	save_game()
	state_changed.emit()
	return {"ok": true, "msg": "Used %s on %s (%s)!" % [str(meta["name"]), str(wk["name"]), ", ".join(notes)]}

func calc_wildkin_stats(species_id: String, level: int, ivs: Dictionary, mastery: Dictionary, natural_lean: String = "", is_elite: bool = false) -> Dictionary:
	var sp: Dictionary = SPECIES_DB.get(species_id, SPECIES_DB["bramblet"])
	var lv := maxi(1, level)
	var lean_bonuses: Dictionary = NATURAL_LEANS_DB.get(natural_lean, {}).get("bonuses", {})
	var elite_mult := 1.10 if is_elite else 1.0
	var b_hp := float(sp.get("hp", 45))
	var base_hp_off := maxi(8, int(round(b_hp / 3.1)))
	var raw_hp := float(int(floor(((2.0 * b_hp + float(ivs.get("hp", 14)) + floor(float(mastery.get("hp", 0)) * 0.5)) * float(lv)) / 50.0)) + lv + base_hp_off)
	var hp := maxi(10, int(round(raw_hp * float(lean_bonuses.get("hp", 1.0)) * elite_mult)))
	var calc_one := func(stat_key: String) -> int:
		var base_v := float(sp.get(stat_key, 40))
		var iv_v := float(ivs.get(stat_key, 14))
		var m_v := float(mastery.get(stat_key, 0))
		var raw_v := float(int(floor(((2.0 * base_v + iv_v + floor(m_v * 0.5)) * float(lv)) / 50.0)) + maxi(3, int(round(base_v / 6.5))))
		return maxi(4, int(round(raw_v * float(lean_bonuses.get(stat_key, 1.0)) * elite_mult)))
	return {
		"hp": hp,
		"atk": calc_one.call("atk"),
		"def": calc_one.call("def"),
		"spi": calc_one.call("spi"),
		"res": calc_one.call("res"),
		"spd": calc_one.call("spd"),
	}

func get_move_def(move_id: String) -> Dictionary:
	return MOVES_DB.get(move_id, MOVES_DB["tackle"])

func create_wildkin(species_id: String, level: int = 1, force_elite: int = -1) -> Dictionary:
	var sp: Dictionary = SPECIES_DB.get(species_id, SPECIES_DB["bramblet"])
	var lv := clampi(level, 1, 100)
	var is_elite := (force_elite == 1) if force_elite >= 0 else false
	var iv_lo := 24 if is_elite else 0
	var ivs := {
		"hp": randi_range(iv_lo, 31),
		"atk": randi_range(iv_lo, 31),
		"def": randi_range(iv_lo, 31),
		"spi": randi_range(iv_lo, 31),
		"res": randi_range(iv_lo, 31),
		"spd": randi_range(iv_lo, 31),
	}
	var lean_id := roll_natural_lean_id()
	var instinct_id := str(sp.get("instinct_id", "primal_grit"))
	var mastery := {"hp": 0, "atk": 0, "def": 0, "spi": 0, "res": 0, "spd": 0}
	var st := calc_wildkin_stats(species_id, lv, ivs, mastery, lean_id, is_elite)

	var learned_ids: Array[String] = []
	for entry in sp.get("learnset", []):
		if int(entry.get("level", 1)) <= lv:
			var mid := str(entry.get("move_id", ""))
			if MOVES_DB.has(mid) and not (mid in learned_ids):
				learned_ids.append(mid)
	if is_elite and lv >= 50 and ELITE_LV50_MOVES.has(species_id):
		var emid := str(ELITE_LV50_MOVES[species_id])
		if MOVES_DB.has(emid) and not (emid in learned_ids):
			learned_ids.append(emid)
	if learned_ids.size() > 4:
		learned_ids = learned_ids.slice(learned_ids.size() - 4)
	if learned_ids.is_empty():
		learned_ids.append("tackle")

	var moves: Array[Dictionary] = []
	for mid in learned_ids:
		var md: Dictionary = MOVES_DB[mid]
		var mu := int(md.get("max_uses", 30))
		moves.append({"move_id": mid, "uses": mu, "max_uses": mu})

	return {
		"species_id": species_id,
		"name": sp["name"],
		"type": sp["type"],
		"level": lv,
		"xp": 0,
		"next_xp": wildkin_next_level_xp(lv),
		"hp": int(st["hp"]),
		"max_hp": int(st["hp"]),
		"atk": int(st["atk"]),
		"def": int(st["def"]),
		"spi": int(st["spi"]),
		"res": int(st["res"]),
		"spd": int(st["spd"]),
		"ivs": ivs,
		"mastery": mastery,
		"natural_lean": lean_id,
		"instinct_id": instinct_id,
		"is_elite": is_elite,
		"moves": moves,
		"status": "None",
		"bond": 10,
		"held_item": "",
	}

func normalize_wildkin(wk: Dictionary) -> Dictionary:
	var sp_id := str(wk.get("species_id", "bramblet"))
	if not SPECIES_DB.has(sp_id):
		sp_id = "bramblet"
	var sp: Dictionary = SPECIES_DB[sp_id]
	var lv := clampi(int(wk.get("level", 1)), 1, 100)
	wk["species_id"] = sp_id
	wk["name"] = str(wk.get("name", sp["name"]))
	wk["type"] = str(sp["type"])
	wk["level"] = lv
	if typeof(wk.get("ivs", null)) != TYPE_DICTIONARY or (wk["ivs"] as Dictionary).is_empty():
		wk["ivs"] = {"hp": 15, "atk": 15, "def": 15, "spi": 15, "res": 15, "spd": 15}
	if typeof(wk.get("mastery", null)) != TYPE_DICTIONARY or (wk["mastery"] as Dictionary).is_empty():
		var m_lv := mini(40, maxi(0, lv - 1))
		wk["mastery"] = {"hp": m_lv, "atk": m_lv, "def": m_lv, "spi": m_lv, "res": m_lv, "spd": m_lv}
	if not wk.has("natural_lean") or not NATURAL_LEANS_DB.has(str(wk.get("natural_lean", ""))):
		wk["natural_lean"] = roll_natural_lean_id()
	if not wk.has("instinct_id") or not BOND_INSTINCTS_DB.has(str(wk.get("instinct_id", ""))):
		wk["instinct_id"] = str(sp.get("instinct_id", "primal_grit"))
	if not wk.has("is_elite"):
		wk["is_elite"] = false
	var st := calc_wildkin_stats(sp_id, lv, wk["ivs"], wk["mastery"], str(wk["natural_lean"]), bool(wk["is_elite"]))
	var old_max := maxi(1, int(wk.get("max_hp", st["hp"])))
	var old_hp := int(wk.get("hp", st["hp"]))
	var hp_ratio := clampf(float(old_hp) / float(old_max), 0.0, 1.0)
	wk["max_hp"] = int(st["hp"])
	wk["hp"] = 0 if old_hp <= 0 else clampi(int(round(float(st["hp"]) * hp_ratio)), 1, int(st["hp"]))
	wk["atk"] = int(st["atk"])
	wk["def"] = int(st["def"])
	wk["spi"] = int(st["spi"])
	wk["res"] = int(st["res"])
	wk["spd"] = int(st["spd"])
	wk["next_xp"] = wildkin_next_level_xp(lv)
	wk["xp"] = clampi(int(wk.get("xp", 0)), 0, maxi(0, int(wk["next_xp"]) - 1))
	if not wk.has("status"):
		wk["status"] = "None"
	if not wk.has("bond"):
		wk["bond"] = 10
	if not wk.has("held_item"):
		wk["held_item"] = ""
	# Ensure valid moves array from learnset
	var valid_moves: Array[Dictionary] = []
	if typeof(wk.get("moves", null)) == TYPE_ARRAY:
		for ms in wk["moves"]:
			if typeof(ms) == TYPE_DICTIONARY:
				var mid := str(ms.get("move_id", ""))
				if MOVES_DB.has(mid):
					var md: Dictionary = MOVES_DB[mid]
					var mu := int(md.get("max_uses", 30))
					valid_moves.append({"move_id": mid, "uses": clampi(int(ms.get("uses", mu)), 0, mu), "max_uses": mu})
	if valid_moves.is_empty():
		var fresh := create_wildkin(sp_id, lv)
		valid_moves = fresh["moves"]
	wk["moves"] = valid_moves
	return wk

func learn_move_on_wildkin(wk: Dictionary, move_id: String, replace_idx: int = -1) -> bool:
	if not MOVES_DB.has(move_id):
		return false
	var moves: Array = wk.get("moves", [])
	for ms in moves:
		if str(ms.get("move_id", "")) == move_id:
			return false
	var md: Dictionary = MOVES_DB[move_id]
	var mu := int(md.get("max_uses", 30))
	var slot := {"move_id": move_id, "uses": mu, "max_uses": mu}
	if moves.size() < 4:
		moves.append(slot)
		wk["moves"] = moves
		state_changed.emit()
		return true
	if replace_idx >= 0 and replace_idx < moves.size():
		moves[replace_idx] = slot
		wk["moves"] = moves
		state_changed.emit()
		return true
	return false

func compute_wildkin_damage(attacker: Dictionary, defender: Dictionary, move_def: Dictionary, atk_stage: int = 0, def_stage: int = 0, used_surge: bool = false) -> Dictionary:
	var acc := int(move_def.get("accuracy", 100))
	if randf() * 100.0 > float(acc):
		return {"damage": 0, "effectiveness": 1.0, "is_crit": false, "missed": true}
	var cat := str(move_def.get("category", "Physical"))
	var pwr := float(move_def.get("power", 0))
	if cat == "Support" or pwr <= 0.0:
		return {"damage": 0, "effectiveness": 1.0, "is_crit": false, "missed": false}

	var stage_mult := func(s: int) -> float:
		var cl := clampi(s, -6, 6)
		return (2.0 + float(cl)) / 2.0 if cl >= 0 else 2.0 / (2.0 - float(cl))

	var atk_stat: float = float(attacker.get("atk" if cat == "Physical" else "spi", 12)) * float(stage_mult.call(atk_stage))
	var def_stat: float = float(defender.get("def" if cat == "Physical" else "res", 10)) * float(stage_mult.call(def_stage))

	var mv_type := str(move_def.get("type", "Normal"))
	var stab := 1.25 if str(attacker.get("type", "")) == mv_type else 1.0
	var eff := type_multiplier(mv_type, str(defender.get("type", "Normal")))

	# Wildbound Bond Instincts (Base -> Awakened at Bond 50+!)
	var trait_mult := 1.0
	var a_inst := get_wildkin_instinct(attacker)
	var d_inst := get_wildkin_instinct(defender)
	var a_iid := str(a_inst["id"])
	var a_awk := bool(a_inst["awakened"])
	var d_iid := str(d_inst["id"])
	var d_awk := bool(d_inst["awakened"])
	var hp_frac := float(attacker.get("hp", 1)) / maxf(1.0, float(attacker.get("max_hp", 1)))
	if hp_frac <= 0.35:
		if a_iid == "ember_heart" and mv_type in ["Fire", "Ember"]:
			trait_mult *= (1.24 if a_awk else 1.15)
		elif a_iid == "rootbound" and mv_type in ["Grass", "Verdant"]:
			trait_mult *= (1.24 if a_awk else 1.15)
		elif a_iid == "tide_veil" and a_awk and mv_type in ["Water", "Tide"]:
			trait_mult *= 1.18
	if a_iid == "primal_grit" and cat == "Physical" and hp_frac <= 0.50:
		trait_mult *= (1.22 if a_awk else 1.15)
	elif a_iid == "gale_stride" and a_awk and mv_type in ["Flying", "Gale"]:
		trait_mult *= 1.08
	elif a_iid == "hive_reflex" and mv_type == "Bug" and hp_frac <= 0.40:
		trait_mult *= (1.24 if a_awk else 1.15)
	elif a_iid == "meadow_sprinter" and cat == "Physical":
		trait_mult *= (1.14 if a_awk else 1.08)
	elif a_iid == "prism_aegis" and cat == "Spirit":
		trait_mult *= (1.14 if a_awk else 1.08)

	# Defensive Bond Instinct mitigation
	if d_iid == "tide_veil" and cat == "Spirit":
		trait_mult *= (0.82 if d_awk else 0.88)
	elif d_iid == "prism_aegis" and eff > 1.0:
		trait_mult *= (0.78 if d_awk else 0.85)

	# Elite-Exclusive Sovereign Aura Trait (+6% power, +8% crit chance, -6% damage taken!)
	if bool(attacker.get("is_elite", false)):
		trait_mult *= 1.06
	if bool(defender.get("is_elite", false)):
		trait_mult *= 0.94

	# Scorched reduces physical attack damage by 20%
	var burn_mult := 0.80 if (str(attacker.get("status", "None")) == "Scorched" and cat == "Physical") else 1.0
	var inst_crit_bonus := (0.12 if a_awk else 0.06) if (a_iid in ["hive_reflex", "meadow_sprinter"]) else 0.0
	var crit_chance := (0.167 if bool(move_def.get("high_crit", false)) else 0.0625) + (0.08 if bool(attacker.get("is_elite", false)) else 0.0) + inst_crit_bonus
	var is_crit := randf() < crit_chance
	var crit_mult := 1.0
	if is_crit:
		crit_mult = (1.15 if d_awk else 1.25) if (d_iid == "crag_shell" and cat == "Physical") else 1.50
	var surge_mult := 1.50 if used_surge else 1.0
	var variance := randf_range(0.88, 1.02)

	var stat_ratio := atk_stat / maxf(1.0, def_stat)
	var lv := float(maxi(1, int(attacker.get("level", 1))))
	var base := (((2.0 * lv) / 5.0 + 2.0) * pwr * stat_ratio) / 36.0 + maxf(1.0, round(1.5 * stat_ratio))
	var dmg := maxi(1, int(round(base * stab * eff * trait_mult * burn_mult * crit_mult * surge_mult * variance)))
	return {"damage": dmg, "effectiveness": eff, "is_crit": is_crit, "missed": false}

func choose_starter(species_id: String) -> void:
	starter_chosen = true
	starter_species = species_id
	rank = "Initiate"
	flags["met_aldric"] = true
	flags["bonded_starter"] = true
	party.clear()
	party.append(create_wildkin(species_id, 1))
	save_game()
	state_changed.emit()
	toast_requested.emit("Bonded with %s! You are now an Initiate of the Wardens!" % SPECIES_DB[species_id]["name"])

func heal_party_full() -> void:
	for wk in party:
		wk["hp"] = wk["max_hp"]
		wk["status"] = "None"
		for ms in wk.get("moves", []):
			if typeof(ms) == TYPE_DICTIONARY:
				ms["uses"] = int(ms.get("max_uses", 30))
	hunter_vitality = HUNTER_MAX_VITALITY
	state_changed.emit()

func restore_hunter_vitality(amount: int = HUNTER_MAX_VITALITY) -> int:
	var before := hunter_vitality
	hunter_vitality = clampi(hunter_vitality + amount, 0, HUNTER_MAX_VITALITY)
	var gained := hunter_vitality - before
	if gained > 0:
		state_changed.emit()
	return gained

func mark_item_recent(item_id: String) -> void:
	if item_id.is_empty():
		return
	_item_recent_counter += 1
	item_recent_seq[item_id] = _item_recent_counter

func get_bag_tier_name() -> String:
	if bag_capacity >= 110:
		return "Solara Aether-Weave Pack"
	if bag_capacity >= 75:
		return "Expedition Master's Pack"
	if bag_capacity >= 52:
		return "Reinforced Warden's Pack"
	if bag_capacity >= 36:
		return "Ranger's Stitched Rucksack"
	if bag_capacity >= 24:
		return "Forager's Leather Satchel"
	return "Starter Travel Pack"

func get_slots_for_item_qty(item_id: String, qty: int) -> int:
	if qty <= 0 or not ITEMS_DB.has(item_id):
		return 0
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	var k := str(meta.get("kind", ""))
	if k == "quest" or k == "gear_upgrade":
		return 0
	# Tools carried on your purchased Quick Tool Belt don't consume Bag slots!
	if is_tool_on_belt(item_id):
		return 0
	return maxi(1, int(ceil(float(qty) / float(MAX_BAG_STACK_SIZE))))

func get_bag_used_slots() -> int:
	var used := 0
	for iid in inventory.keys():
		var cnt := int(inventory[iid])
		if cnt <= 0:
			continue
		used += get_slots_for_item_qty(str(iid), cnt)
	return used

func can_add_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0:
		return true
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	var k := str(meta.get("kind", ""))
	if k == "quest" or k == "gear_upgrade" or is_tool_on_belt(item_id):
		return true
	var cur_q := int(inventory.get(item_id, 0))
	var cur_slots := get_slots_for_item_qty(item_id, cur_q)
	var new_slots := get_slots_for_item_qty(item_id, cur_q + qty)
	var extra_slots := maxi(0, new_slots - cur_slots)
	if extra_slots <= 0:
		return true
	return (get_bag_used_slots() + extra_slots) <= bag_capacity

func get_max_addable_qty(item_id: String, desired_qty: int) -> int:
	if desired_qty <= 0:
		return 0
	if can_add_item(item_id, desired_qty):
		return desired_qty
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	var k := str(meta.get("kind", ""))
	if k == "quest" or k == "gear_upgrade" or is_tool_on_belt(item_id):
		return desired_qty
	var cur_q := int(inventory.get(item_id, 0))
	var cur_slots := get_slots_for_item_qty(item_id, cur_q)
	var free_slots := maxi(0, bag_capacity - get_bag_used_slots())
	var max_total_for_item := (cur_slots + free_slots) * MAX_BAG_STACK_SIZE
	return clampi(max_total_for_item - cur_q, 0, desired_qty)

func purchase_gear_upgrade(item_id: String) -> Dictionary:
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if meta.is_empty() or str(meta.get("kind", "")) != "gear_upgrade":
		return {"ok": false, "msg": "Not a gear upgrade."}
	var price := int(meta.get("price", 0))
	var up_kind := str(meta.get("upgrade_kind", ""))
	if up_kind == "tool_belt":
		var target_slots := int(meta.get("belt_slots", 2))
		if tool_belt_capacity >= target_slots:
			return {"ok": false, "msg": "You already have a %d-slot Tool Belt!" % tool_belt_capacity}
		if gold < price:
			return {"ok": false, "msg": "Need %d G (you have %d G)." % [price, gold]}
		gold -= price
		var prev_cap := tool_belt_capacity
		# Return the player's previous outgrown Tool Belt into their Bag so they can sell it back to Outfitter Galen!
		var old_belt_map := {2: "tool_belt_2", 3: "tool_belt_3", 4: "tool_belt_4"}
		if old_belt_map.has(prev_cap):
			inventory[str(old_belt_map[prev_cap])] = int(inventory.get(str(old_belt_map[prev_cap]), 0)) + 1
		tool_belt_capacity = target_slots
		# If this is the player's very first Tool Belt, neatly place their active tool into Slot 1!
		if prev_cap == 0 and not active_tool_id.is_empty() and int(inventory.get(active_tool_id, 0)) > 0 and bool(can_use_tool(active_tool_id).get("ok", false)):
			tool_belt[0] = active_tool_id
		_sanitize_tool_belt(false)
		save_game()
		state_changed.emit()
		return {"ok": true, "msg": "Equipped %s — %d Quick Tool Belt slots unlocked!" % [str(meta["name"]), tool_belt_capacity]}
	elif up_kind == "bag":
		var target_bag := int(meta.get("bag_slots", 24))
		if bag_capacity >= target_bag:
			return {"ok": false, "msg": "You already carry a %d-slot pack!" % bag_capacity}
		if gold < price:
			return {"ok": false, "msg": "Need %d G (you have %d G)." % [price, gold]}
		gold -= price
		var prev_bag := bag_capacity
		# Return the player's previous outgrown Travel Bag into their Bag so they can sell it back to Outfitter Galen!
		var old_bag_map := {24: "bag_satchel_24", 36: "bag_rucksack_36", 52: "bag_wayfarer_52", 75: "bag_expedition_75"}
		if old_bag_map.has(prev_bag):
			inventory[str(old_bag_map[prev_bag])] = int(inventory.get(str(old_bag_map[prev_bag]), 0)) + 1
		bag_capacity = target_bag
		save_game()
		state_changed.emit()
		return {"ok": true, "msg": "Upgraded to %s — Bag now holds %d slots (up to %d per stack)!" % [str(meta["name"]), bag_capacity, MAX_BAG_STACK_SIZE]}
	return {"ok": false, "msg": "Unknown upgrade."}

func add_item(item_id: String, qty: int = 1) -> void:
	# Strict Lv.99 Mastery Cape guard: a player CANNOT hold a Mastery Cape in their bag without Lv.99 in that skill!
	var imeta_c: Dictionary = ITEMS_DB.get(item_id, {})
	if qty > 0 and str(imeta_c.get("kind", "")) == "cape":
		var csk := str(imeta_c.get("skill_id", ""))
		if int(skills.get(csk, {}).get("level", 1)) < 99:
			return
	inventory[item_id] = int(inventory.get(item_id, 0)) + qty
	if qty > 0:
		mark_item_recent(item_id)
		# Only auto-slot into an EMPTY unlocked Tool Belt slot if the player actually owns a Tool Belt!
		if tool_belt_capacity > 0:
			var t_kind := get_tool_kind_for_item(item_id)
			if not t_kind.is_empty() and get_belt_tool_for_kind(t_kind).is_empty() and bool(can_use_tool(item_id).get("ok", false)):
				var b_slot := get_tool_belt_slot_for_item(item_id)
				if b_slot >= 0 and b_slot < tool_belt_capacity and tool_belt[b_slot].is_empty():
					tool_belt[b_slot] = item_id
				else:
					for si in range(tool_belt_capacity):
						if tool_belt[si].is_empty():
							tool_belt[si] = item_id
							break
	state_changed.emit()

func consume_item(item_id: String, qty: int = 1) -> bool:
	var cur: int = int(inventory.get(item_id, 0))
	if cur < qty:
		return false
	inventory[item_id] = cur - qty
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	state_changed.emit()
	return true

# ==============================================================================
# SOLARA 1-99 EXPONENTIAL SKILL XP CURVE (Fast Lv. 1-6, doubling every ~7.05 lvls)
# ==============================================================================
var _xp_table_cache: PackedInt64Array = PackedInt64Array()

func _ensure_xp_table() -> void:
	if _xp_table_cache.size() >= 100:
		return
	_xp_table_cache.resize(100)
	_xp_table_cache[0] = 0
	_xp_table_cache[1] = 0
	var total: float = 0.0
	for i in range(1, 99):
		total += floor(86.0 * pow(2.0, float(i - 1) / 7.05) + float(i) * 4.5)
		_xp_table_cache[i + 1] = int(total)

func xp_for_level(lvl: int) -> int:
	if lvl <= 1:
		return 0
	_ensure_xp_table()
	return int(_xp_table_cache[clampi(lvl, 1, 99)])

func level_for_xp(xp_val: int) -> int:
	_ensure_xp_table()
	var lvl := 1
	while lvl < 99 and xp_val >= int(_xp_table_cache[lvl + 1]):
		lvl += 1
	return lvl

func is_skill_unlocked(skill_id: String) -> bool:
	if not skills.has(skill_id):
		return false
	return bool(skills[skill_id].get("unlocked", false))

func add_skill_xp(skill_id: String, amount: int, item_id: String = "", item_qty: int = 1) -> void:
	if not skills.has(skill_id) or amount <= 0:
		return
	var sk: Dictionary = skills[skill_id]
	# Strict progression rule: NEVER award XP or auto-unlock a skill until its mentor quest unlocks it!
	if not bool(sk.get("unlocked", false)):
		return
	var xp_mult := 1.0 + get_food_buff_bonus("all_xp") + get_hearth_buff_bonus("skill_xp")
	var eff_amount := maxi(1, int(round(float(amount) * xp_mult)))
	sk["xp"] = int(sk["xp"]) + eff_amount
	var cur_lvl: int = int(sk["level"])
	var leveled_to := -1
	while cur_lvl < 99 and int(sk["xp"]) >= xp_for_level(cur_lvl + 1):
		cur_lvl += 1
		sk["level"] = cur_lvl
		leveled_to = cur_lvl
	save_game()
	# Strictly client-local XP drop signal (only the earning player's HUD listens!)
	skill_xp_gained.emit(skill_id, eff_amount, item_id, maxi(1, item_qty))
	if leveled_to > 0:
		skill_leveled_up.emit(skill_id, leveled_to)
	state_changed.emit()

# ==============================================================================
# OLD GARRICK'S DAILY TIMBER COMMISSIONS & UNIFIED QUEST JOURNAL DATA
# ==============================================================================
const GARRICK_DAILY_COOLDOWN_S: float = 86400.0 # 24 real-world hours after completion
const GARRICK_DAILY_MAX_TIER: int = 16
const GARRICK_DAILY_LADDER: Array[Dictionary] = [
	{"num": 1,  "log_id": "birch_logs",  "qty": 10, "req_lvl": 1,  "xp": 120,  "gold": 85},
	{"num": 2,  "log_id": "birch_logs",  "qty": 10, "req_lvl": 1,  "xp": 145,  "gold": 95},
	{"num": 3,  "log_id": "birch_logs",  "qty": 12, "req_lvl": 1,  "xp": 175,  "gold": 110},
	{"num": 4,  "log_id": "birch_logs",  "qty": 14, "req_lvl": 1,  "xp": 200,  "gold": 125},
	{"num": 5,  "log_id": "oak_logs",    "qty": 6,  "req_lvl": 15, "xp": 260,  "gold": 135},
	{"num": 6,  "log_id": "oak_logs",    "qty": 8,  "req_lvl": 15, "xp": 310,  "gold": 165},
	{"num": 7,  "log_id": "oak_logs",    "qty": 9,  "req_lvl": 15, "xp": 355,  "gold": 190},
	{"num": 8,  "log_id": "oak_logs",    "qty": 10, "req_lvl": 15, "xp": 400,  "gold": 215},
	{"num": 9,  "log_id": "pine_logs",   "qty": 6,  "req_lvl": 30, "xp": 480,  "gold": 230},
	{"num": 10, "log_id": "pine_logs",   "qty": 8,  "req_lvl": 30, "xp": 545,  "gold": 275},
	{"num": 11, "log_id": "pine_logs",   "qty": 9,  "req_lvl": 30, "xp": 610,  "gold": 315},
	{"num": 12, "log_id": "pine_logs",   "qty": 10, "req_lvl": 30, "xp": 680,  "gold": 360},
	{"num": 13, "log_id": "willow_logs", "qty": 6,  "req_lvl": 45, "xp": 780,  "gold": 365},
	{"num": 14, "log_id": "willow_logs", "qty": 8,  "req_lvl": 45, "xp": 885,  "gold": 430},
	{"num": 15, "log_id": "willow_logs", "qty": 9,  "req_lvl": 45, "xp": 990,  "gold": 490},
	{"num": 16, "log_id": "willow_logs", "qty": 10, "req_lvl": 45, "xp": 1100, "gold": 550},
]

func format_cooldown_hm(seconds: int) -> String:
	var s := maxi(0, seconds)
	var hrs := int(s / 3600)
	var mins := int((s % 3600) / 60)
	if hrs > 0:
		return "%dh %02dm" % [hrs, mins]
	return "%dm" % maxi(1, mins)

func get_garrick_daily_spec(next_num: int) -> Dictionary:
	var n := maxi(1, next_num)
	if n <= GARRICK_DAILY_LADDER.size():
		return GARRICK_DAILY_LADDER[n - 1].duplicate(true)
	# Past Completion #16 (MAX CAP): rotate cleanly across Oak, Pine & Silver Willow (10 logs each, capped +1,100 XP / 550g!)
	var day_bucket := int(floor(Time.get_unix_time_from_system() / 86400.0))
	var rot_idx := int(abs((n * 7 + day_bucket * 3) % 3))
	var pool: Array[Dictionary] = [
		{"log_id": "willow_logs", "qty": 10, "req_lvl": 45},
		{"log_id": "pine_logs",   "qty": 10, "req_lvl": 30},
		{"log_id": "oak_logs",    "qty": 10, "req_lvl": 15},
	]
	var pick: Dictionary = pool[rot_idx]
	return {
		"num": n,
		"log_id": str(pick["log_id"]),
		"qty": int(pick["qty"]),
		"req_lvl": int(pick["req_lvl"]),
		"xp": 1100,
		"gold": 550,
		"is_max_cap": true,
	}

func get_garrick_daily_status() -> Dictionary:
	var wc_stage := int(flags.get("garrick_wc_stage", 0))
	var done_cnt := int(flags.get("garrick_daily_count", 0))
	if wc_stage < 5 or not is_skill_unlocked("woodcutting"):
		return {
			"state": "locked",
			"active": {},
			"next_spec": get_garrick_daily_spec(1),
			"have_qty": 0,
			"cooldown_s": 0,
			"completed_count": done_cnt,
		}
	var act_raw: Variant = flags.get("garrick_daily_active", {})
	var act: Dictionary = act_raw if (typeof(act_raw) == TYPE_DICTIONARY) else {}
	if not act.is_empty() and act.has("log_id"):
		var lid := str(act["log_id"])
		var need_q := int(act.get("qty", 10))
		var have_q := int(inventory.get(lid, 0))
		return {
			"state": "ready_turn_in" if have_q >= need_q else "in_progress",
			"active": act,
			"next_spec": act,
			"have_qty": have_q,
			"cooldown_s": 0,
			"completed_count": done_cnt,
		}
	var now_u := float(Time.get_unix_time_from_system())
	var next_u := float(flags.get("garrick_daily_next_unix", 0.0))
	var rem_s := int(ceil(maxf(0.0, next_u - now_u)))
	var next_spec := get_garrick_daily_spec(done_cnt + 1)
	if rem_s > 0:
		return {
			"state": "cooldown",
			"active": {},
			"next_spec": next_spec,
			"have_qty": int(inventory.get(str(next_spec["log_id"]), 0)),
			"cooldown_s": rem_s,
			"completed_count": done_cnt,
		}
	return {
		"state": "available",
		"active": {},
		"next_spec": next_spec,
		"have_qty": int(inventory.get(str(next_spec["log_id"]), 0)),
		"cooldown_s": 0,
		"completed_count": done_cnt,
	}

const DAIN_DAILY_COOLDOWN_S: float = 86400.0 # 24 real-world hours after completion
const DAIN_DAILY_MAX_TIER: int = 16
const DAIN_DAILY_LADDER: Array[Dictionary] = [
	{"num": 1,  "item_id": "rabbit_pelt",      "qty": 4, "req_lvl": 1,  "xp": 125,  "gold": 85},
	{"num": 2,  "item_id": "rabbit_pelt",      "qty": 5, "req_lvl": 1,  "xp": 150,  "gold": 95},
	{"num": 3,  "item_id": "rabbit_pelt",      "qty": 6, "req_lvl": 1,  "xp": 180,  "gold": 110},
	{"num": 4,  "item_id": "rabbit_pelt",      "qty": 7, "req_lvl": 1,  "xp": 210,  "gold": 125},
	{"num": 5,  "item_id": "soft_deerskin",    "qty": 4, "req_lvl": 8,  "xp": 265,  "gold": 140},
	{"num": 6,  "item_id": "soft_deerskin",    "qty": 5, "req_lvl": 8,  "xp": 315,  "gold": 165},
	{"num": 7,  "item_id": "soft_deerskin",    "qty": 6, "req_lvl": 8,  "xp": 360,  "gold": 195},
	{"num": 8,  "item_id": "stag_antlers",     "qty": 3, "req_lvl": 16, "xp": 410,  "gold": 220},
	{"num": 9,  "item_id": "coarse_boar_hide", "qty": 4, "req_lvl": 24, "xp": 485,  "gold": 240},
	{"num": 10, "item_id": "coarse_boar_hide", "qty": 5, "req_lvl": 24, "xp": 550,  "gold": 280},
	{"num": 11, "item_id": "sturdy_wolf_pelt", "qty": 4, "req_lvl": 34, "xp": 620,  "gold": 320},
	{"num": 12, "item_id": "sturdy_wolf_pelt", "qty": 5, "req_lvl": 34, "xp": 690,  "gold": 365},
	{"num": 13, "item_id": "thick_bear_hide",  "qty": 3, "req_lvl": 50, "xp": 790,  "gold": 375},
	{"num": 14, "item_id": "thick_bear_hide",  "qty": 4, "req_lvl": 50, "xp": 890,  "gold": 435},
	{"num": 15, "item_id": "thick_bear_hide",  "qty": 5, "req_lvl": 50, "xp": 995,  "gold": 495},
	{"num": 16, "item_id": "thick_bear_hide",  "qty": 6, "req_lvl": 50, "xp": 1100, "gold": 550},
]

func _get_dain_daily_have_qty(item_id: String) -> int:
	# Count both standard pelts AND perfected pelts of the same species so lucky perfected drops still count!
	var base_q := int(inventory.get(item_id, 0))
	var perf_id := get_perfected_pelt_id(item_id)
	if perf_id != item_id:
		return base_q + int(inventory.get(perf_id, 0))
	return base_q

func _consume_dain_daily_items(item_id: String, qty: int, prefer_perfected: bool = false) -> Dictionary:
	if _get_dain_daily_have_qty(item_id) < qty:
		return {"ok": false, "std_used": 0, "perf_used": 0}
	var base_q := int(inventory.get(item_id, 0))
	var perf_id := get_perfected_pelt_id(item_id)
	var perf_q := int(inventory.get(perf_id, 0)) if perf_id != item_id else 0
	var take_base := 0
	var take_perf := 0
	if prefer_perfected and perf_id != item_id:
		take_perf = mini(perf_q, qty)
		take_base = qty - take_perf
	else:
		take_base = mini(base_q, qty)
		take_perf = qty - take_base
	if take_base > 0:
		consume_item(item_id, take_base)
	if take_perf > 0 and perf_id != item_id:
		consume_item(perf_id, take_perf)
	return {"ok": true, "std_used": take_base, "perf_used": take_perf}

func calc_dain_perfected_bonus(item_id: String, qty: int, base_xp: int, perf_used: int) -> Dictionary:
	if perf_used <= 0:
		return {"bonus_gold": 0, "bonus_xp": 0}
	var perf_id := get_perfected_pelt_id(item_id)
	var std_sell := int(ITEMS_DB.get(item_id, {}).get("sell", 10))
	var perf_sell := int(ITEMS_DB.get(perf_id, {}).get("sell", std_sell + 12))
	# Pay slightly above the raw Perfected-vs-Standard sell gap per perfected pelt + 25% bonus Hunting XP per perfected pelt!
	var gold_per_perf := maxi(15, int(round(float(perf_sell - std_sell) * 1.10)))
	var xp_per_perf := maxi(15, int(round((float(base_xp) / float(maxi(1, qty))) * 0.25)))
	return {
		"bonus_gold": gold_per_perf * perf_used,
		"bonus_xp": xp_per_perf * perf_used,
	}

func get_dain_daily_spec(next_num: int) -> Dictionary:
	var n := maxi(1, next_num)
	if n <= DAIN_DAILY_LADDER.size():
		return DAIN_DAILY_LADDER[n - 1].duplicate(true)
	var day_bucket := int(floor(Time.get_unix_time_from_system() / 86400.0))
	var rot_idx := int(abs((n * 5 + day_bucket * 3) % 4))
	var pool: Array[Dictionary] = [
		{"item_id": "thick_bear_hide",  "qty": 5, "req_lvl": 50},
		{"item_id": "sturdy_wolf_pelt", "qty": 5, "req_lvl": 34},
		{"item_id": "coarse_boar_hide", "qty": 5, "req_lvl": 24},
		{"item_id": "soft_deerskin",    "qty": 6, "req_lvl": 8},
	]
	var pick: Dictionary = pool[rot_idx]
	return {
		"num": n,
		"item_id": str(pick["item_id"]),
		"qty": int(pick["qty"]),
		"req_lvl": int(pick["req_lvl"]),
		"xp": 1100,
		"gold": 550,
		"is_max_cap": true,
	}

func get_dain_daily_status() -> Dictionary:
	var h_stage := int(flags.get("dain_hunt_stage", 0))
	var done_cnt := int(flags.get("dain_daily_count", 0))
	if h_stage < 3 or not is_skill_unlocked("hunting"):
		return {
			"state": "locked",
			"active": {},
			"next_spec": get_dain_daily_spec(1),
			"have_qty": 0,
			"cooldown_s": 0,
			"completed_count": done_cnt,
		}
	var act_raw: Variant = flags.get("dain_daily_active", {})
	var act: Dictionary = act_raw if (typeof(act_raw) == TYPE_DICTIONARY) else {}
	if not act.is_empty() and act.has("item_id"):
		var iid := str(act["item_id"])
		var need_q := int(act.get("qty", 4))
		var have_q := _get_dain_daily_have_qty(iid)
		return {
			"state": "ready_turn_in" if have_q >= need_q else "in_progress",
			"active": act,
			"next_spec": act,
			"have_qty": have_q,
			"cooldown_s": 0,
			"completed_count": done_cnt,
		}
	var now_u := float(Time.get_unix_time_from_system())
	var next_u := float(flags.get("dain_daily_next_unix", 0.0))
	var rem_s := int(ceil(maxf(0.0, next_u - now_u)))
	var next_spec := get_dain_daily_spec(done_cnt + 1)
	if rem_s > 0:
		return {
			"state": "cooldown",
			"active": {},
			"next_spec": next_spec,
			"have_qty": _get_dain_daily_have_qty(str(next_spec["item_id"])),
			"cooldown_s": rem_s,
			"completed_count": done_cnt,
		}
	return {
		"state": "available",
		"active": {},
		"next_spec": next_spec,
		"have_qty": _get_dain_daily_have_qty(str(next_spec["item_id"])),
		"cooldown_s": 0,
		"completed_count": done_cnt,
	}

func accept_dain_daily() -> Dictionary:
	var ds := get_dain_daily_status()
	if str(ds.get("state", "")) != "available":
		return {"ok": false, "reason": "No daily hunting order is ready right now."}
	var spec: Dictionary = ds["next_spec"].duplicate(true)
	spec["accepted_unix"] = float(Time.get_unix_time_from_system())
	flags["dain_daily_active"] = spec
	save_game()
	state_changed.emit()
	return {"ok": true, "spec": spec}

func complete_dain_daily(prefer_perfected: bool = false) -> Dictionary:
	var ds := get_dain_daily_status()
	if str(ds.get("state", "")) != "ready_turn_in":
		return {"ok": false, "reason": "You don't have enough pelts or trophies for Huntsman Dain's order yet."}
	var act: Dictionary = ds["active"]
	var iid := str(act["item_id"])
	var qty := int(act.get("qty", 4))
	var cons := _consume_dain_daily_items(iid, qty, prefer_perfected)
	if not bool(cons.get("ok", false)):
		return {"ok": false, "reason": "Missing hunting pelts in your bag."}
	var perf_used := int(cons.get("perf_used", 0))
	var base_xp := int(act.get("xp", 125))
	var base_gold := int(act.get("gold", 85))
	var p_bon := calc_dain_perfected_bonus(iid, qty, base_xp, perf_used)
	var bonus_xp := int(p_bon["bonus_xp"])
	var bonus_gold := int(p_bon["bonus_gold"])
	var xp_reward := base_xp + bonus_xp
	var gold_reward := base_gold + bonus_gold
	gold += gold_reward
	flags["dain_daily_count"] = int(flags.get("dain_daily_count", 0)) + 1
	flags["dain_daily_active"] = {}
	flags["dain_daily_next_unix"] = float(Time.get_unix_time_from_system()) + DAIN_DAILY_COOLDOWN_S
	add_skill_xp("hunting", xp_reward, iid, qty)
	save_game()
	state_changed.emit()
	return {
		"ok": true,
		"item_id": iid,
		"qty": qty,
		"perf_used": perf_used,
		"xp": xp_reward,
		"gold": gold_reward,
		"bonus_xp": bonus_xp,
		"bonus_gold": bonus_gold,
		"completed_count": int(flags.get("dain_daily_count", 0)),
	}

func get_barnaby_quest_marker() -> String:
	if has_any_fishing_rod():
		return ""
	if not starter_chosen:
		return ""
	if bool(flags.get("found_brass_reel", false)):
		return "gold_question"
	if bool(flags.get("barnaby_rod_quest_started", false)):
		return "silver_question"
	return "gold_exclaim"

func get_highest_party_wildkin_level() -> int:
	var best := 1
	for wk in party:
		if wk is Dictionary:
			best = maxi(best, int((wk as Dictionary).get("level", 1)))
	return best

func is_party_ready_for_northern_pass() -> bool:
	return get_highest_party_wildkin_level() >= 5

func get_mina_pass_stage() -> int:
	var stg := int(flags.get("mina_pass_stage", 0))
	if stg == 0 and bool(flags.get("checked_hunters_camp_r1", false)):
		return 1
	return stg

func get_highland_shrine_stage() -> int:
	return int(flags.get("highland_shrine_stage", 0))

func get_bram_quest_marker() -> String:
	if starter_chosen and not bool(flags.get("warned_bram_r1", false)):
		return "gold_exclaim"
	return ""

func get_mina_quest_marker() -> String:
	if get_mina_pass_stage() == 2:
		return "gold_exclaim"
	return ""

func get_dain_quest_marker() -> String:
	if bool(flags.get("warned_bram_r1", false)) and not bool(flags.get("checked_hunters_camp_r1", false)):
		return "gold_question"
	var mp := get_mina_pass_stage()
	if mp == 1:
		return "gold_exclaim" if is_party_ready_for_northern_pass() else "silver_question"
	if mp == 3 and not bool(flags.get("mina_pass_reported_dain", false)):
		return "gold_question"
	var h_stage := int(flags.get("dain_hunt_stage", 0))
	if h_stage == 0:
		return "gold_exclaim"
	if h_stage == 1:
		return "silver_question"
	if h_stage == 2:
		return "gold_question"
	var ds := get_dain_daily_status()
	match str(ds.get("state", "")):
		"available":
			return "gold_exclaim"
		"in_progress":
			return "silver_question"
		"ready_turn_in":
			return "gold_question"
	return ""

func get_garrick_quest_marker() -> String:
	var wc_stage := int(flags.get("garrick_wc_stage", 0))
	if wc_stage == 0:
		return "gold_exclaim"
	if wc_stage == 1 or wc_stage == 3:
		return "silver_question"
	if wc_stage == 2 or wc_stage == 4:
		return "gold_question"
	var ds := get_garrick_daily_status()
	match str(ds.get("state", "")):
		"available":
			return "gold_exclaim"
		"in_progress":
			return "silver_question"
		"ready_turn_in":
			return "gold_question"
	return ""

# ==============================================================================
# HERBALIST FERN'S DAILY HARVESTING ORDERS & GRANDMA MAREN'S DAILY COOKING ORDERS
# ==============================================================================
const FERN_DAILY_COOLDOWN_S: float = 86400.0
const FERN_DAILY_MAX_TIER: int = 16
const FERN_DAILY_LADDER: Array[Dictionary] = [
	{"num": 1,  "item_id": "sunberries",           "qty": 6,  "req_lvl": 1,  "xp": 115,  "gold": 80},
	{"num": 2,  "item_id": "crisp_sunapple",       "qty": 5,  "req_lvl": 1,  "xp": 145,  "gold": 95},
	{"num": 3,  "item_id": "sunberries",           "qty": 9,  "req_lvl": 1,  "xp": 175,  "gold": 110},
	{"num": 4,  "item_id": "crisp_sunapple",       "qty": 8,  "req_lvl": 1,  "xp": 205,  "gold": 125},
	{"num": 5,  "item_id": "woodland_chanterelle", "qty": 5,  "req_lvl": 12, "xp": 260,  "gold": 135},
	{"num": 6,  "item_id": "woodland_chanterelle", "qty": 6,  "req_lvl": 12, "xp": 310,  "gold": 165},
	{"num": 7,  "item_id": "woodland_chanterelle", "qty": 8,  "req_lvl": 12, "xp": 360,  "gold": 190},
	{"num": 8,  "item_id": "woodland_chanterelle", "qty": 9,  "req_lvl": 12, "xp": 410,  "gold": 215},
	{"num": 9,  "item_id": "silvermint_leaf",      "qty": 5,  "req_lvl": 25, "xp": 485,  "gold": 235},
	{"num": 10, "item_id": "blossom_peach",        "qty": 6,  "req_lvl": 25, "xp": 550,  "gold": 275},
	{"num": 11, "item_id": "silvermint_leaf",      "qty": 7,  "req_lvl": 25, "xp": 620,  "gold": 315},
	{"num": 12, "item_id": "blossom_peach",        "qty": 8,  "req_lvl": 25, "xp": 690,  "gold": 360},
	{"num": 13, "item_id": "golden_lavender",      "qty": 6,  "req_lvl": 40, "xp": 790,  "gold": 370},
	{"num": 14, "item_id": "golden_lavender",      "qty": 8,  "req_lvl": 40, "xp": 895,  "gold": 435},
	{"num": 15, "item_id": "twilight_glowcap",     "qty": 6,  "req_lvl": 55, "xp": 1000, "gold": 495},
	{"num": 16, "item_id": "twilight_glowcap",     "qty": 8,  "req_lvl": 55, "xp": 1120, "gold": 550},
]

func get_fern_daily_spec(next_num: int) -> Dictionary:
	var n := maxi(1, next_num)
	if n <= FERN_DAILY_LADDER.size():
		return FERN_DAILY_LADDER[n - 1].duplicate(true)
	var day_bucket := int(floor(Time.get_unix_time_from_system() / 86400.0))
	var rot_idx := int(abs((n * 5 + day_bucket * 3) % 4))
	var pool: Array[Dictionary] = [
		{"item_id": "twilight_glowcap",     "qty": 8, "req_lvl": 55},
		{"item_id": "golden_lavender",      "qty": 8, "req_lvl": 40},
		{"item_id": "silvermint_leaf",      "qty": 8, "req_lvl": 25},
		{"item_id": "woodland_chanterelle", "qty": 9, "req_lvl": 12},
	]
	var pick: Dictionary = pool[rot_idx]
	return {
		"num": n,
		"item_id": str(pick["item_id"]),
		"qty": int(pick["qty"]),
		"req_lvl": int(pick["req_lvl"]),
		"xp": 1100,
		"gold": 550,
		"is_max_cap": true,
	}

func get_fern_daily_status() -> Dictionary:
	var h_stage := int(flags.get("fern_harv_stage", 0))
	var done_cnt := int(flags.get("fern_daily_count", 0))
	if h_stage < 3 or not is_skill_unlocked("harvesting"):
		return {
			"state": "locked",
			"active": {},
			"next_spec": get_fern_daily_spec(1),
			"have_qty": 0,
			"cooldown_s": 0,
			"completed_count": done_cnt,
		}
	var act_raw: Variant = flags.get("fern_daily_active", {})
	var act: Dictionary = act_raw if (typeof(act_raw) == TYPE_DICTIONARY) else {}
	if not act.is_empty() and act.has("item_id"):
		var iid := str(act["item_id"])
		var need_q := int(act.get("qty", 6))
		var have_q := get_item_qty(iid)
		return {
			"state": "ready_turn_in" if have_q >= need_q else "in_progress",
			"active": act,
			"next_spec": act,
			"have_qty": have_q,
			"cooldown_s": 0,
			"completed_count": done_cnt,
		}
	var now_u := float(Time.get_unix_time_from_system())
	var next_u := float(flags.get("fern_daily_next_unix", 0.0))
	var rem_s := int(ceil(maxf(0.0, next_u - now_u)))
	var next_spec := get_fern_daily_spec(done_cnt + 1)
	if rem_s > 0:
		return {
			"state": "cooldown",
			"active": {},
			"next_spec": next_spec,
			"have_qty": get_item_qty(str(next_spec["item_id"])),
			"cooldown_s": rem_s,
			"completed_count": done_cnt,
		}
	return {
		"state": "available",
		"active": {},
		"next_spec": next_spec,
		"have_qty": get_item_qty(str(next_spec["item_id"])),
		"cooldown_s": 0,
		"completed_count": done_cnt,
	}

func accept_fern_daily() -> Dictionary:
	var ds := get_fern_daily_status()
	if str(ds.get("state", "")) != "available":
		return {"ok": false, "reason": "No daily foraging order is ready right now."}
	var spec: Dictionary = ds["next_spec"].duplicate(true)
	spec["accepted_unix"] = float(Time.get_unix_time_from_system())
	flags["fern_daily_active"] = spec
	save_game()
	state_changed.emit()
	return {"ok": true, "spec": spec}

func complete_fern_daily() -> Dictionary:
	var ds := get_fern_daily_status()
	if str(ds.get("state", "")) != "ready_turn_in":
		return {"ok": false, "reason": "You don't have enough foraged produce for Herbalist Fern's order yet."}
	var act: Dictionary = ds["active"]
	var iid := str(act["item_id"])
	var qty := int(act.get("qty", 6))
	if not consume_item(iid, qty):
		return {"ok": false, "reason": "Missing harvested produce in your bag."}
	var xp_reward := int(act.get("xp", 115))
	var gold_reward := int(act.get("gold", 80))
	gold += gold_reward
	flags["fern_daily_count"] = int(flags.get("fern_daily_count", 0)) + 1
	flags["fern_daily_active"] = {}
	flags["fern_daily_next_unix"] = float(Time.get_unix_time_from_system()) + FERN_DAILY_COOLDOWN_S
	add_skill_xp("harvesting", xp_reward, iid, qty)
	save_game()
	state_changed.emit()
	return {
		"ok": true,
		"item_id": iid,
		"qty": qty,
		"xp": xp_reward,
		"gold": gold_reward,
		"completed_count": int(flags.get("fern_daily_count", 0)),
	}

func get_fern_quest_marker() -> String:
	var f_stage := int(flags.get("fern_harv_stage", 0))
	if f_stage == 0:
		return "gold_exclaim"
	if f_stage == 1:
		return "gold_question" if get_item_qty("sunberries") >= 3 else "silver_question"
	if f_stage == 2:
		return "gold_question"
	var ds := get_fern_daily_status()
	match str(ds.get("state", "")):
		"available":
			return "gold_exclaim"
		"in_progress":
			return "silver_question"
		"ready_turn_in":
			return "gold_question"
	return ""

const MAREN_DAILY_COOLDOWN_S: float = 86400.0
const MAREN_DAILY_MAX_TIER: int = 16
const MAREN_DAILY_LADDER: Array[Dictionary] = [
	{"num": 1,  "item_id": "cooked_minnow_skewer",    "qty": 3, "req_lvl": 1,  "xp": 120,  "gold": 85},
	{"num": 2,  "item_id": "cooked_minnow_skewer",    "qty": 4, "req_lvl": 1,  "xp": 150,  "gold": 100},
	{"num": 3,  "item_id": "cooked_sunberry_jam",     "qty": 3, "req_lvl": 5,  "xp": 180,  "gold": 115},
	{"num": 4,  "item_id": "cooked_herb_perch",       "qty": 3, "req_lvl": 8,  "xp": 215,  "gold": 130},
	{"num": 5,  "item_id": "cooked_sunapple_pie",     "qty": 3, "req_lvl": 14, "xp": 265,  "gold": 145},
	{"num": 6,  "item_id": "cooked_sunapple_pie",     "qty": 4, "req_lvl": 14, "xp": 320,  "gold": 170},
	{"num": 7,  "item_id": "cooked_roast_trout",      "qty": 3, "req_lvl": 18, "xp": 370,  "gold": 195},
	{"num": 8,  "item_id": "cooked_chanterelle_stew", "qty": 3, "req_lvl": 24, "xp": 425,  "gold": 225},
	{"num": 9,  "item_id": "cooked_honey_bass",       "qty": 3, "req_lvl": 28, "xp": 495,  "gold": 245},
	{"num": 10, "item_id": "cooked_honey_bass",       "qty": 4, "req_lvl": 28, "xp": 560,  "gold": 285},
	{"num": 11, "item_id": "cooked_silvermint_tea",   "qty": 3, "req_lvl": 34, "xp": 630,  "gold": 325},
	{"num": 12, "item_id": "cooked_golden_carp",      "qty": 3, "req_lvl": 40, "xp": 700,  "gold": 365},
	{"num": 13, "item_id": "cooked_lavender_elixir",  "qty": 3, "req_lvl": 46, "xp": 800,  "gold": 380},
	{"num": 14, "item_id": "cooked_smoked_pike",      "qty": 3, "req_lvl": 52, "xp": 910,  "gold": 445},
	{"num": 15, "item_id": "cooked_glowcap_broth",    "qty": 3, "req_lvl": 58, "xp": 1020, "gold": 505},
	{"num": 16, "item_id": "cooked_catfish_platter",  "qty": 3, "req_lvl": 64, "xp": 1150, "gold": 560},
]

func get_maren_daily_spec(next_num: int) -> Dictionary:
	var n := maxi(1, next_num)
	if n <= MAREN_DAILY_LADDER.size():
		return MAREN_DAILY_LADDER[n - 1].duplicate(true)
	var day_bucket := int(floor(Time.get_unix_time_from_system() / 86400.0))
	var rot_idx := int(abs((n * 3 + day_bucket * 5) % 4))
	var pool: Array[Dictionary] = [
		{"item_id": "cooked_golden_carp",      "qty": 3, "req_lvl": 40},
		{"item_id": "cooked_silvermint_tea",   "qty": 3, "req_lvl": 34},
		{"item_id": "cooked_chanterelle_stew", "qty": 3, "req_lvl": 24},
		{"item_id": "cooked_roast_trout",      "qty": 4, "req_lvl": 18},
	]
	var pick: Dictionary = pool[rot_idx]
	return {
		"num": n,
		"item_id": str(pick["item_id"]),
		"qty": int(pick["qty"]),
		"req_lvl": int(pick["req_lvl"]),
		"xp": 1120,
		"gold": 550,
		"is_max_cap": true,
	}

func get_maren_daily_status() -> Dictionary:
	var c_stage := int(flags.get("maren_cook_stage", 0))
	var done_cnt := int(flags.get("maren_daily_count", 0))
	if c_stage < 3 or not is_skill_unlocked("cooking"):
		return {
			"state": "locked",
			"active": {},
			"next_spec": get_maren_daily_spec(1),
			"have_qty": 0,
			"cooldown_s": 0,
			"completed_count": done_cnt,
		}
	var act_raw: Variant = flags.get("maren_daily_active", {})
	var act: Dictionary = act_raw if (typeof(act_raw) == TYPE_DICTIONARY) else {}
	if not act.is_empty() and act.has("item_id"):
		var iid := str(act["item_id"])
		var need_q := int(act.get("qty", 3))
		var have_q := get_item_qty(iid)
		return {
			"state": "ready_turn_in" if have_q >= need_q else "in_progress",
			"active": act,
			"next_spec": act,
			"have_qty": have_q,
			"cooldown_s": 0,
			"completed_count": done_cnt,
		}
	var now_u := float(Time.get_unix_time_from_system())
	var next_u := float(flags.get("maren_daily_next_unix", 0.0))
	var rem_s := int(ceil(maxf(0.0, next_u - now_u)))
	var next_spec := get_maren_daily_spec(done_cnt + 1)
	if rem_s > 0:
		return {
			"state": "cooldown",
			"active": {},
			"next_spec": next_spec,
			"have_qty": get_item_qty(str(next_spec["item_id"])),
			"cooldown_s": rem_s,
			"completed_count": done_cnt,
		}
	return {
		"state": "available",
		"active": {},
		"next_spec": next_spec,
		"have_qty": get_item_qty(str(next_spec["item_id"])),
		"cooldown_s": 0,
		"completed_count": done_cnt,
	}

func accept_maren_daily() -> Dictionary:
	var ds := get_maren_daily_status()
	if str(ds.get("state", "")) != "available":
		return {"ok": false, "reason": "No daily hearth order is ready right now."}
	var spec: Dictionary = ds["next_spec"].duplicate(true)
	spec["accepted_unix"] = float(Time.get_unix_time_from_system())
	flags["maren_daily_active"] = spec
	save_game()
	state_changed.emit()
	return {"ok": true, "spec": spec}

func complete_maren_daily() -> Dictionary:
	var ds := get_maren_daily_status()
	if str(ds.get("state", "")) != "ready_turn_in":
		return {"ok": false, "reason": "You don't have enough cooked dishes for Grandma Maren's order yet."}
	var act: Dictionary = ds["active"]
	var iid := str(act["item_id"])
	var qty := int(act.get("qty", 3))
	if not consume_item(iid, qty):
		return {"ok": false, "reason": "Missing cooked dishes in your bag."}
	var xp_reward := int(act.get("xp", 120))
	var gold_reward := int(act.get("gold", 85))
	gold += gold_reward
	flags["maren_daily_count"] = int(flags.get("maren_daily_count", 0)) + 1
	flags["maren_daily_active"] = {}
	flags["maren_daily_next_unix"] = float(Time.get_unix_time_from_system()) + MAREN_DAILY_COOLDOWN_S
	add_skill_xp("cooking", xp_reward, iid, qty)
	save_game()
	state_changed.emit()
	return {
		"ok": true,
		"item_id": iid,
		"qty": qty,
		"xp": xp_reward,
		"gold": gold_reward,
		"completed_count": int(flags.get("maren_daily_count", 0)),
	}

func get_maren_quest_marker() -> String:
	var m_stage := int(flags.get("maren_cook_stage", 0))
	if m_stage == 0:
		return "gold_exclaim"
	if m_stage == 1:
		return "gold_question" if get_item_qty("cooked_minnow_skewer") >= 1 else "silver_question"
	if m_stage == 2:
		return "gold_question"
	var ds := get_maren_daily_status()
	match str(ds.get("state", "")):
		"available":
			return "gold_exclaim"
		"in_progress":
			return "silver_question"
		"ready_turn_in":
			return "gold_question"
	return ""

func get_pip_quest_marker() -> String:
	var stg := int(flags.get("pip_mill_stage", 0))
	if stg == 0:
		return "gold_exclaim"
	if stg == 1 or stg == 2:
		return "silver_question"
	if stg == 3:
		return "gold_question"
	return ""

func accept_garrick_daily() -> Dictionary:
	var ds := get_garrick_daily_status()
	if str(ds.get("state", "")) != "available":
		return {"ok": false, "reason": "No daily timber commission is ready right now."}
	var spec: Dictionary = ds["next_spec"].duplicate(true)
	spec["accepted_unix"] = float(Time.get_unix_time_from_system())
	flags["garrick_daily_active"] = spec
	save_game()
	state_changed.emit()
	return {"ok": true, "spec": spec}

func complete_garrick_daily() -> Dictionary:
	var ds := get_garrick_daily_status()
	if str(ds.get("state", "")) != "ready_turn_in":
		return {"ok": false, "reason": "You don't have enough logs for Old Garrick's order yet."}
	var act: Dictionary = ds["active"]
	var lid := str(act["log_id"])
	var qty := int(act.get("qty", 10))
	if not consume_item(lid, qty):
		return {"ok": false, "reason": "Missing logs in your bag."}
	var xp_reward := int(act.get("xp", 120))
	var gold_reward := int(act.get("gold", 85))
	gold += gold_reward
	flags["garrick_daily_count"] = int(flags.get("garrick_daily_count", 0)) + 1
	flags["garrick_daily_active"] = {}
	flags["garrick_daily_next_unix"] = float(Time.get_unix_time_from_system()) + GARRICK_DAILY_COOLDOWN_S
	add_skill_xp("woodcutting", xp_reward, lid, qty)
	save_game()
	state_changed.emit()
	return {
		"ok": true,
		"xp": xp_reward,
		"gold": gold_reward,
		"count": int(flags["garrick_daily_count"]),
		"log_name": str(ITEMS_DB.get(lid, {}).get("name", lid)),
		"qty": qty,
	}

func get_quest_journal_data() -> Dictionary:
	var active_list: Array[Dictionary] = []
	var daily_list: Array[Dictionary] = []
	var completed_list: Array[Dictionary] = []

	# 1. Main Story Arc — Sunmeadow Village & Whispering Timberland
	if bool(flags.get("seen_prologue_cutscene", false)):
		completed_list.append({
			"title": "The Rift Over Sunmeadow",
			"region": "Sunmeadow Village",
			"category": "Main Story",
			"summary": "Witnessed the violet rift tear open over Sunmeadow while the heirloom stone in your pocket stirred awake.",
		})
	if not starter_chosen:
		active_list.append({
			"id": "main_ambush_sunmeadow",
			"title": "The Ambush at Sunmeadow",
			"region": "Sunmeadow Village",
			"category": "Main Story",
			"objective": "Reach out to Bramblet, Blazeling, or Finspark inside the Warden's Guildhall to form your bond." if bool(flags.get("seen_guildhall_cutscene", false)) else "Hurry inside the NW Warden's Guildhall to check on Guildmaster Aldric!",
			"giver": "Guildmaster Aldric",
			"track_target": {"zone": "sunmeadow_village", "interior": "wayfarer_lab", "interact_kind": "starter_pedestal", "interact_id": "", "hint": "Warden's Guildhall"},
		})
	else:
		completed_list.append({
			"title": "The Ambush at Sunmeadow",
			"region": "Sunmeadow Village",
			"category": "Main Story",
			"summary": "Repelled Commander Vex's Syndicate ambush and bonded with your starter Wildkin Companion.",
		})
		if not bool(flags.get("warned_bram_r1", false)):
			active_list.append({
				"id": "main_warn_bram",
				"title": "Warn Trailwarden Bram",
				"region": "Whispering Timberland (North)",
				"category": "Main Story",
				"objective": "Head north out of Sunmeadow into Whispering Timberland and warn Trailwarden Bram about Vex's scouts.",
				"giver": "Guildmaster Aldric",
				"track_target": {"zone": "route1_timberland", "interior": "", "interact_kind": "npc", "interact_id": "trailwarden_bram", "hint": "Trailwarden Bram"},
			})
		else:
			completed_list.append({
				"title": "Warn Trailwarden Bram",
				"region": "Whispering Timberland",
				"category": "Main Story",
				"summary": "Delivered Aldric's warning about Syndicate scouts watching the northern trails.",
			})
			if not bool(flags.get("checked_hunters_camp_r1", false)):
				active_list.append({
					"id": "main_hunters_camp",
					"title": "Tracks at the Hunters' Camp",
					"region": "Whispering Timberland (NE)",
					"category": "Main Story",
					"objective": "Visit Huntsman Dain at the NE Hunters' Camp to pass along Guildmaster Aldric's warning and check the scout tracks Bram spotted.",
					"giver": "Guildmaster Aldric",
					"track_target": {"zone": "route1_timberland", "interior": "", "interact_kind": "npc", "interact_id": "camp_prospector_dain", "hint": "Huntsman Dain (NE Camp)"},
				})
			else:
				completed_list.append({
					"title": "Tracks at the Hunters' Camp",
					"region": "Whispering Timberland",
					"category": "Main Story",
					"summary": "Investigated the charred Syndicate prism casing with Huntsman Dain at the NE Hunters' Camp.",
				})
				var mp_stg := get_mina_pass_stage()
				if mp_stg == 1:
					var top_lv := get_highest_party_wildkin_level()
					var prep_obj := (
						"Your team of Wildkin is strong enough! Speak to Huntsman Dain at the NE Hunters' Camp to send Ranger Mina ahead to the Northern Pass."
						if top_lv >= 5 else
						"Train at least one Wildkin in your party to Lv. 5 (currently Lv. %d/5), then return to Huntsman Dain at the NE Hunters' Camp to move on the Northern Pass." % top_lv
					)
					active_list.append({
						"id": "main_mina_prep",
						"title": "Scout the Northern Pass",
						"region": "Whispering Timberland (NE)",
						"category": "Main Story",
						"objective": prep_obj,
						"giver": "Huntsman Dain",
						"track_target": {"zone": "route1_timberland", "interior": "", "interact_kind": "npc", "interact_id": "camp_prospector_dain", "hint": "Huntsman Dain (NE Camp)"},
					})
				elif mp_stg == 2:
					active_list.append({
						"id": "main_mina_ambush",
						"title": "Ambush in the Verdant Highlands",
						"region": "Verdant Highlands (East Camp)",
						"category": "Main Story",
						"objective": "Ranger Mina crossed through the North Archway Gate into the Verdant Highlands! Follow her north through the pass to the East Cliff Syndicate Camp and back her up!",
						"giver": "Huntsman Dain",
						"track_target": {"zone": "route4_verdant_highlands", "interior": "", "interact_kind": "npc", "interact_id": "camp_cook_mina", "hint": "Ranger Mina (Verdant Highlands)"},
					})
				elif mp_stg >= 3:
					completed_list.append({
						"title": "Ambush in the Verdant Highlands",
						"region": "Verdant Highlands",
						"category": "Main Story",
						"summary": "Followed Ranger Mina into the Verdant Highlands, defeated Syndicate Scout Vane's Wildkin at the East Cliff Research Camp, and drove the scouts north across the upper bridge.",
					})
					var hs_stg := get_highland_shrine_stage()
					if hs_stg == 0:
						active_list.append({
							"id": "main_highland_ledger",
							"title": "The Syndicate Field Ledger",
							"region": "Verdant Highlands (East Camp)",
							"category": "Main Story",
							"objective": "Inspect the open Syndicate Field Ledger left behind on the East Cliff research table in the Verdant Highlands.",
							"giver": "Ranger Mina",
							"track_target": {"zone": "route4_verdant_highlands", "interior": "", "interact_kind": "highland_ledger", "interact_id": "r4_syndicate_ledger", "hint": "Syndicate Field Ledger"},
						})
					elif hs_stg == 1:
						active_list.append({
							"id": "main_highland_report",
							"title": "Report to Guildmaster Aldric",
							"region": "Sunmeadow Guildhall",
							"category": "Main Story",
							"objective": "Return to Guildmaster Aldric inside Sunmeadow Guildhall and share what the Syndicate Field Ledger revealed about the Ancient Highland Shrine.",
							"giver": "Syndicate Field Ledger",
							"track_target": {"zone": "sunmeadow_village", "interior": "wayfarer_lab", "interact_kind": "aldric", "interact_id": "aldric", "hint": "Guildmaster Aldric (Guildhall)"},
						})
					elif hs_stg == 2:
						active_list.append({
							"id": "main_highland_shrine",
							"title": "The Solara Waystone Shrine",
							"region": "Verdant Highlands (West Bluff)",
							"category": "Main Story",
							"objective": "Return to the Ancient Solara Waystone Shrine on the western bluff of the Verdant Highlands, inspect its dormant Rune Sockets (linked to Mossveil Hollow West & Sunstone Ridge East), and test your family's crystal at the Waystone pedestal.",
							"giver": "Guildmaster Aldric",
							"track_target": {"zone": "route4_verdant_highlands", "interior": "", "interact_kind": "highland_shrine", "interact_id": "r4_ancient_shrine_pedestal", "hint": "Ancient Solara Waystone Shrine"},
						})
					elif hs_stg >= 3:
						completed_list.append({
							"title": "The Solara Waystone Shrine",
							"region": "Verdant Highlands (West Bluff)",
							"category": "Main Story",
							"summary": "Passed the Ancient Shrine Guardian Runestag's trial, awakened the Verdant Highlands Solara Waystone into a permanent fast-travel & healing shrine, and uncovered Commander Vex's deeper trail through the Highlands.",
						})

	# 2. Skill Unlock Quest — Old Garrick's Hearth (Woodcutting, Willowmist Riverway)
	var wc_stg := int(flags.get("garrick_wc_stage", 0))
	if wc_stg >= 5:
		completed_list.append({
			"title": "Old Garrick's Hearth",
			"region": "Willowmist Riverway",
			"category": "Skill Unlock",
			"summary": "Reignited Old Garrick's fireplace, proved your swing on a Meadow Birch, earned the Flintstone Hatchet, and unlocked Woodcutting.",
		})
	elif wc_stg > 0:
		var wc_obj := ""
		match wc_stg:
			1: wc_obj = "Gather a Seasoned Birch Bundle from the glowing firewood stack under the east eaves of Old Garrick's cabin."
			2: wc_obj = "Bring the Seasoned Birch Bundle back inside Old Garrick's cabin to rekindle his hearth."
			3: wc_obj = "Use Old Garrick's loaned Flintstone Hatchet outside and fell 1 Meadow Birch tree to prove your swing."
			4: wc_obj = "Return inside Old Garrick's cabin in Willowmist Riverway to keep the hatchet and unlock Woodcutting!"
		var wc_tt := {"zone": "route2_willowmist", "interior": "garrick_cabin", "interact_kind": "garrick_host", "interact_id": "garrick_host", "hint": "Old Garrick's Cabin"}
		if wc_stg == 1:
			wc_tt = {"zone": "route2_willowmist", "interior": "", "interact_kind": "garrick_woodpile", "interact_id": "", "hint": "Garrick's Firewood Stack"}
		elif wc_stg == 3:
			wc_tt = {"zone": "route2_willowmist", "interior": "", "interact_kind": "tree", "interact_id": "", "hint": "Meadow Birch Tree"}
		active_list.append({
			"id": "skill_old_garrick",
			"title": "Old Garrick's Hearth",
			"region": "Willowmist Riverway (North Trail)",
			"category": "Skill Unlock",
			"objective": wc_obj,
			"giver": "Old Garrick",
			"track_target": wc_tt,
		})

	# 2a-bis. Village Side Quest — Miller Pip's "The Jammed Millstone" (Unlocks Free Timed Windmill Milling!)
	var pip_stg := int(flags.get("pip_mill_stage", 0))
	if pip_stg >= 4:
		completed_list.append({
			"title": "The Jammed Millstone",
			"region": "Sunmeadow Village",
			"category": "Side Quest",
			"summary": "Fetched Carpenter Rowan's Seasoned Oak Mill Pin, repaired the Sunmeadow Windmill hopper, and earned free wheat milling for life.",
		})
	elif pip_stg > 0:
		var pip_obj := ""
		match pip_stg:
			1: pip_obj = "Ask Carpenter Rowan outside his Timber Shed (SE Sunmeadow, west of the Windmill) for a replacement Seasoned Oak Mill Pin."
			2: pip_obj = "Enter the Sunmeadow Windmill on the southeast bluff and fit the Seasoned Oak Mill Pin into the jammed Stone Gristmill."
			3: pip_obj = "Return to Miller Pip inside Miller Pip's Cottage across the river to report the repaired Windmill and claim your reward!"
		var pip_tt := {"zone": "sunmeadow_village", "interior": "pip_cottage", "interact_kind": "miller_pip", "interact_id": "miller_pip", "hint": "Miller Pip's Cottage"}
		if pip_stg == 1:
			pip_tt = {"zone": "sunmeadow_village", "interior": "", "interact_kind": "npc", "interact_id": "carpenter_rowan", "hint": "Carpenter Rowan"}
		elif pip_stg == 2:
			pip_tt = {"zone": "sunmeadow_village", "interior": "sunmeadow_windmill", "interact_kind": "windmill_gristmill", "interact_id": "indoor_gristmill", "hint": "Sunmeadow Windmill"}
		active_list.append({
			"id": "side_jammed_millstone",
			"title": "The Jammed Millstone",
			"region": "Sunmeadow Village",
			"category": "Side Quest",
			"objective": pip_obj,
			"giver": "Miller Pip",
			"track_target": pip_tt,
		})

	# 2b. Skill Unlock Quest — Huntsman Dain's Trial (Hunting, Whispering Timberland NE Hunters' Camp)
	var hu_stg := int(flags.get("dain_hunt_stage", 0))
	if hu_stg >= 3:
		completed_list.append({
			"title": "Huntsman Dain's Trial",
			"region": "Whispering Timberland",
			"category": "Skill Unlock",
			"summary": "Stalked down your first Meadow Rabbit with Huntsman Dain's loaned bow, delivered a clean Rabbit Pelt, earned the Ashwood Shortbow, and unlocked Hunting.",
		})
	elif hu_stg > 0:
		var hu_obj := ""
		match hu_stg:
			1: hu_obj = "Use Huntsman Dain's loaned Ashwood Shortbow & Flint Arrows to hunt 1 Meadow Rabbit and loot its Rabbit Pelt. (Hold Ctrl or C to sneak closer!)"
			2: hu_obj = "Bring the Rabbit Pelt back to Huntsman Dain at the NE Hunters' Camp in Whispering Timberland to unlock Hunting!"
		active_list.append({
			"id": "skill_huntsman_dain",
			"title": "Huntsman Dain's Trial",
			"region": "Whispering Timberland (NE Hunters' Camp)",
			"category": "Skill Unlock",
			"objective": hu_obj,
			"giver": "Huntsman Dain",
			"track_target": {"zone": "route1_timberland", "interior": "", "interact_kind": "npc", "interact_id": "huntsman_dain", "hint": "Huntsman Dain (NE Camp)"},
		})

	# 2c. Skill Unlock Quest — Herbalist Fern's Forager Trial (Harvesting, Sunmeadow Village)
	var fv_stg := int(flags.get("fern_harv_stage", 0))
	if fv_stg >= 3:
		completed_list.append({
			"title": "Herbalist Fern's Forager Trial",
			"region": "Sunmeadow Village",
			"category": "Skill Unlock",
			"summary": "Foraged fresh Sunberries with Herbalist Fern's loaned Flint Sickle, earned your own sickle, and unlocked Harvesting.",
		})
	elif fv_stg > 0:
		var fv_have := get_item_qty("sunberries")
		var fv_obj := "Bring 3 Sunberries back to Herbalist Fern inside Herbalist Fern's Cottage in Sunmeadow Village to unlock Harvesting!" if (fv_stg >= 2 or fv_have >= 3) else ("Use Herbalist Fern's loaned Flint Sickle outside to harvest 3 Sunberries from Wild Berry Bushes (%d / 3)." % mini(3, fv_have))
		var fv_ready := (fv_stg >= 2 or fv_have >= 3)
		active_list.append({
			"id": "skill_herbalist_fern",
			"title": "Herbalist Fern's Forager Trial",
			"region": "Sunmeadow Village (East Cottage)",
			"category": "Skill Unlock",
			"objective": fv_obj,
			"giver": "Herbalist Fern",
			"track_target": {"zone": "sunmeadow_village", "interior": "fern_cottage", "interact_kind": "herbalist_fern", "interact_id": "herbalist_fern", "hint": "Herbalist Fern's Cottage"} if fv_ready else {"zone": "sunmeadow_village", "interior": "", "interact_kind": "harvest", "interact_id": "", "hint": "Wild Berry Bushes"},
		})

	# 2d. Skill Unlock Quest — Grandma Maren's Hearth Trial (Cooking, Sunmeadow Village)
	var mc_stg := int(flags.get("maren_cook_stage", 0))
	if mc_stg >= 3:
		completed_list.append({
			"title": "Grandma Maren's Hearth Trial",
			"region": "Sunmeadow Village",
			"category": "Skill Unlock",
			"summary": "Prepared a warm Pan-Seared Minnow Skewer at Grandma Maren's hearth kitchen and unlocked Cooking.",
		})
	elif mc_stg > 0:
		var mc_have := get_item_qty("cooked_minnow_skewer")
		var mc_obj := "Bring the Pan-Seared Minnow Skewer to Grandma Maren inside her Hearth Kitchen to unlock Cooking!" if (mc_stg >= 2 or mc_have >= 1) else "Use Grandma Maren's Hearth Cookstove (or any lit campfire) to cook 1 Pan-Seared Minnow Skewer from the fresh minnows she gave you."
		var mc_ready := (mc_stg >= 2 or mc_have >= 1)
		active_list.append({
			"id": "skill_grandma_maren",
			"title": "Grandma Maren's Hearth Trial",
			"region": "Sunmeadow Village (West Hearth Kitchen)",
			"category": "Skill Unlock",
			"objective": mc_obj,
			"giver": "Grandma Maren",
			"track_target": {"zone": "sunmeadow_village", "interior": "kael_home", "interact_kind": "grandma_maren" if mc_ready else "maren_stove", "interact_id": "", "hint": "Grandma Maren" if mc_ready else "Maren's Hearth Stove"},
		})

	# 3. Skill Unlock Quest — Angler Barnaby's Lost Brass Reel (Fishing, Sunmeadow)
	var has_rod := has_any_fishing_rod() or bool(flags.get("earned_fishing_rod", false))
	if has_rod:
		completed_list.append({
			"title": "Barnaby's Heirloom Brass Reel",
			"region": "Sunmeadow Village",
			"category": "Skill Unlock",
			"summary": "Recovered Angler Barnaby's lost Brass Reel along the riverbank and earned your first Fishing Rod.",
		})
	elif bool(flags.get("barnaby_rod_quest_started", false)):
		var found_reel := bool(flags.get("found_brass_reel", false))
		active_list.append({
			"id": "skill_barnaby_reel",
			"title": "Barnaby's Heirloom Brass Reel",
			"region": "Sunmeadow Village (West Riverbank)",
			"category": "Skill Unlock",
			"objective": "Return the Heirloom Brass Reel to Angler Barnaby at the West Riverbank!" if found_reel else "Search the southern riverbank meadow in Sunmeadow for Angler Barnaby's lost Brass Reel.",
			"giver": "Angler Barnaby",
			"track_target": {"zone": "sunmeadow_village", "interior": "", "interact_kind": "npc", "interact_id": "angler_barnaby", "hint": "Angler Barnaby"} if found_reel else {"zone": "sunmeadow_village", "interior": "", "interact_kind": "brass_reel", "interact_id": "", "hint": "Lost Brass Reel"},
		})

	# 4. Daily Commissions Tab (Old Garrick's Daily Timber Commission + extensible for future skills!)
	var gds := get_garrick_daily_status()
	var gspec: Dictionary = gds["next_spec"]
	var g_lid := str(gspec.get("log_id", "birch_logs"))
	var g_lnm := str(ITEMS_DB.get(g_lid, {}).get("name", g_lid))
	var g_req_lvl := int(gspec.get("req_lvl", 1))
	var g_qty := int(gspec.get("qty", 10))
	var g_have := int(gds.get("have_qty", 0))
	var g_num := int(gspec.get("num", 1))
	daily_list.append({
		"id": "garrick_daily_timber",
		"title": "Old Garrick's Daily Timber Order",
		"giver": "Old Garrick",
		"region": "Willowmist Riverway (North Cabin)",
		"skill": "Woodcutting",
		"locked_hint": "Complete Old Garrick's Hearth in Willowmist Riverway to unlock Woodcutting and Daily Timber Orders.",
		"state": str(gds["state"]),
		"tier_num": g_num,
		"is_max_cap": g_num >= GARRICK_DAILY_MAX_TIER,
		"completed_count": int(gds["completed_count"]),
		"log_id": g_lid,
		"log_name": g_lnm,
		"qty": g_qty,
		"have_qty": g_have,
		"req_lvl": g_req_lvl,
		"xp": int(gspec.get("xp", 120)),
		"gold": int(gspec.get("gold", 85)),
		"cooldown_s": int(gds["cooldown_s"]),
		"track_target": {"zone": "route2_willowmist", "interior": "garrick_cabin", "interact_kind": "garrick_host", "interact_id": "garrick_host", "hint": "Old Garrick's Cabin"},
	})

	var dds := get_dain_daily_status()
	var dspec: Dictionary = dds["next_spec"]
	var d_iid := str(dspec.get("item_id", "rabbit_pelt"))
	var d_inm := str(ITEMS_DB.get(d_iid, {}).get("name", d_iid))
	var d_req_lvl := int(dspec.get("req_lvl", 1))
	var d_qty := int(dspec.get("qty", 4))
	var d_have := int(dds.get("have_qty", 0))
	var d_num := int(dspec.get("num", 1))
	daily_list.append({
		"id": "dain_daily_hunting",
		"title": "Huntsman Dain's Daily Hunting Order",
		"giver": "Huntsman Dain",
		"region": "Whispering Timberland (NE Hunters' Camp)",
		"skill": "Hunting",
		"locked_hint": "Complete Huntsman Dain's Trial at the NE Hunters' Camp in Whispering Timberland to unlock Hunting and Daily Hunting Orders.",
		"state": str(dds["state"]),
		"tier_num": d_num,
		"is_max_cap": d_num >= DAIN_DAILY_MAX_TIER,
		"completed_count": int(dds["completed_count"]),
		"log_id": d_iid,
		"log_name": d_inm,
		"qty": d_qty,
		"have_qty": d_have,
		"req_lvl": d_req_lvl,
		"xp": int(dspec.get("xp", 125)),
		"gold": int(dspec.get("gold", 85)),
		"cooldown_s": int(dds["cooldown_s"]),
		"track_target": {"zone": "route1_timberland", "interior": "", "interact_kind": "npc", "interact_id": "huntsman_dain", "hint": "Huntsman Dain (NE Camp)"},
	})

	var fds := get_fern_daily_status()
	var fspec: Dictionary = fds["next_spec"]
	var f_iid := str(fspec.get("item_id", "sunberries"))
	var f_inm := str(ITEMS_DB.get(f_iid, {}).get("name", f_iid))
	var f_num := int(fspec.get("num", 1))
	daily_list.append({
		"id": "fern_daily_harvesting",
		"title": "Herbalist Fern's Daily Foraging Order",
		"giver": "Herbalist Fern",
		"region": "Sunmeadow Village (Herbalist Fern's Cottage)",
		"skill": "Harvesting",
		"locked_hint": "Complete Herbalist Fern's Forager Trial inside Herbalist Fern's Cottage in Sunmeadow Village to unlock Harvesting and Daily Foraging Orders.",
		"state": str(fds["state"]),
		"tier_num": f_num,
		"is_max_cap": f_num >= FERN_DAILY_MAX_TIER,
		"completed_count": int(fds["completed_count"]),
		"log_id": f_iid,
		"log_name": f_inm,
		"qty": int(fspec.get("qty", 6)),
		"have_qty": int(fds.get("have_qty", 0)),
		"req_lvl": int(fspec.get("req_lvl", 1)),
		"xp": int(fspec.get("xp", 115)),
		"gold": int(fspec.get("gold", 80)),
		"cooldown_s": int(fds["cooldown_s"]),
		"track_target": {"zone": "sunmeadow_village", "interior": "fern_cottage", "interact_kind": "herbalist_fern", "interact_id": "herbalist_fern", "hint": "Herbalist Fern's Cottage"},
	})

	var mds := get_maren_daily_status()
	var mspec: Dictionary = mds["next_spec"]
	var m_iid := str(mspec.get("item_id", "cooked_minnow_skewer"))
	var m_inm := str(ITEMS_DB.get(m_iid, {}).get("name", m_iid))
	var m_num := int(mspec.get("num", 1))
	daily_list.append({
		"id": "maren_daily_cooking",
		"title": "Grandma Maren's Daily Hearth Order",
		"giver": "Grandma Maren",
		"region": "Sunmeadow Village (Grandma Maren's Hearth Kitchen)",
		"skill": "Cooking",
		"locked_hint": "Complete Grandma Maren's Hearth Trial inside Grandma Maren's Hearth Kitchen in Sunmeadow Village to unlock Cooking and Daily Hearth Orders.",
		"state": str(mds["state"]),
		"tier_num": m_num,
		"is_max_cap": m_num >= MAREN_DAILY_MAX_TIER,
		"completed_count": int(mds["completed_count"]),
		"log_id": m_iid,
		"log_name": m_inm,
		"qty": int(mspec.get("qty", 3)),
		"have_qty": int(mds.get("have_qty", 0)),
		"req_lvl": int(mspec.get("req_lvl", 1)),
		"xp": int(mspec.get("xp", 120)),
		"gold": int(mspec.get("gold", 85)),
		"cooldown_s": int(mds["cooldown_s"]),
		"track_target": {"zone": "sunmeadow_village", "interior": "kael_home", "interact_kind": "grandma_maren", "interact_id": "grandma_maren", "hint": "Grandma Maren's Kitchen"},
	})

	# Skill Unlock Quest — Emberkeeper Torin's First Flame (Kindling, Amberleaf Foothills)
	var torin_stg := int(flags.get("torin_kindling_stage", 0))
	if torin_stg >= 3:
		completed_list.append({
			"title": "Emberkeeper Torin's First Flame",
			"region": "Amberleaf Foothills (East)",
			"category": "Skill Unlock",
			"summary": "Struck your first campfire with Flint & Dry Moss beside Emberkeeper Torin and unlocked the Kindling skill.",
		})
	elif torin_stg > 0:
		active_list.append({
			"id": "skill_emberkeeper_torin",
			"title": "Emberkeeper Torin's First Flame",
			"region": "Amberleaf Foothills (East)",
			"category": "Skill Unlock",
			"objective": "Return to Emberkeeper Torin at his Amberleaf Foothills campfire to claim your Kindling mastery!" if torin_stg >= 2 else "Use Birch Logs from your Bag to light a fresh campfire beside Emberkeeper Torin in Amberleaf Foothills.",
			"giver": "Emberkeeper Torin",
			"track_target": {"zone": "route3_amberleaf", "interior": "", "interact_kind": "npc", "interact_id": "emberkeeper_torin", "hint": "Emberkeeper Torin"},
		})

	# Skill Unlock Quest — Apothecary Vespera's First Draught (Alchemy, Amberleaf Foothills Cabin)
	var vesp_stg := int(flags.get("vespera_alchemy_stage", 0))
	if vesp_stg >= 3:
		completed_list.append({
			"title": "Apothecary Vespera's First Draught",
			"region": "Amberleaf Foothills (NE Cabin)",
			"category": "Skill Unlock",
			"summary": "Brewed your first Antidote Vial at Apothecary Vespera's brass Alembic, earned the Field Alembic Kit, and unlocked Alchemy.",
		})
	elif vesp_stg > 0:
		active_list.append({
			"id": "skill_apothecary_vespera",
			"title": "Apothecary Vespera's First Draught",
			"region": "Amberleaf Foothills (NE Cabin)",
			"category": "Skill Unlock",
			"objective": "Return to Apothecary Vespera with your freshly brewed Antidote Vial!" if vesp_stg >= 2 else "Use the gleaming brass Alembic Workbench inside Apothecary Vespera's Cabin to brew 1 Antidote Vial.",
			"giver": "Apothecary Vespera",
			"track_target": {"zone": "route3_amberleaf", "interior": "alchemist_cabin", "interact_kind": "vespera_host" if vesp_stg >= 2 else "alembic_station", "interact_id": "", "hint": "Apothecary Vespera" if vesp_stg >= 2 else "Brass Alembic Workbench"},
		})

	# Active Townsfolk & Route NPC Trainer Favor Quests!
	for cid in TRAINER_CHALLENGER_DB.keys():
		var crec: Dictionary = trainer_challengers.get(cid, {})
		if str(crec.get("favor_state", "none")) == "active":
			var cfg: Dictionary = TRAINER_CHALLENGER_DB[cid]
			var fav := get_challenger_active_favor(cid)
			var fobj := ""
			var ft := str(fav.get("type", ""))
			if ft == "item":
				var inm := str(ITEMS_DB.get(str(fav.get("item_id", "")), {}).get("name", "Dish"))
				fobj = "Bring %dx %s to %s for Gold & a Wildkin XP Bond Shard." % [int(fav.get("qty", 1)), inm, str(cfg["name"])]
			elif ft == "wildkin":
				var spnm := str(SPECIES_DB.get(str(fav.get("species_id", "")), {}).get("name", "Wildkin"))
				fobj = "Bond with a spare %s and bring it to %s for Gold & a Wildkin XP Bond Shard." % [spnm, str(cfg["name"])]
			elif ft == "fish_size":
				var fnm := str(FISH_SPECIES_DB.get(str(fav.get("species_id", "")), {}).get("name", "Fish"))
				fobj = "Catch a %s weighing at least %.2f lb and bring it to %s for Gold & a Wildkin XP Bond Shard." % [fnm, float(fav.get("min_weight_lb", 1.0)), str(cfg["name"])]
			var zlabels := {
				"sunmeadow_village": "Sunmeadow Village",
				"route1_timberland": "Whispering Timberland (North)",
				"route2_willowmist": "Willowmist Riverway (West)",
				"route3_amberleaf": "Amberleaf Foothills (East)",
				"route4_verdant_highlands": "Verdant Highlands (Far North)",
			}
			active_list.append({
				"id": "favor_" + str(cid),
				"title": str(fav.get("title", "%s's Favor" % str(cfg["name"]))),
				"region": str(zlabels.get(str(cfg.get("zone", "sunmeadow_village")), "Solara")),
				"category": "Trainer Favor",
				"objective": fobj,
				"giver": str(cfg["name"]),
				"track_target": {"zone": str(cfg.get("zone", "sunmeadow_village")), "interior": "", "interact_kind": "npc", "interact_id": str(cid), "hint": str(cfg["name"])},
			})

	return {
		"active": active_list,
		"dailies": daily_list,
		"completed": completed_list,
	}

func set_tracked_quest(qid: String) -> void:
	tracked_quest_id = "" if (tracked_quest_id == qid or qid.is_empty()) else qid
	save_game()
	state_changed.emit()

func get_tracked_quest_entry() -> Dictionary:
	if tracked_quest_id.is_empty():
		return {}
	var qd := get_quest_journal_data()
	for q in qd.get("active", []):
		if str(q.get("id", "")) == tracked_quest_id:
			return q
	# Seamless Main Story auto-handoff: keep tracking automatically as each Main Story step advances!
	if tracked_quest_id.begins_with("main_"):
		for q in qd.get("active", []):
			var qid_s := str(q.get("id", ""))
			if qid_s.begins_with("main_"):
				tracked_quest_id = qid_s
				return q
	for d in qd.get("dailies", []):
		if str(d.get("id", "")) == tracked_quest_id:
			var st := str(d.get("state", "locked"))
			if st in ["available", "in_progress", "ready_turn_in"]:
				var obj_s := "Speak with %s to accept today's order." % str(d.get("giver", ""))
				if st == "ready_turn_in":
					obj_s = "Return to %s with %d× %s to claim your reward!" % [str(d.get("giver", "")), int(d.get("qty", 1)), str(d.get("log_name", ""))]
				elif st == "in_progress":
					obj_s = "Gather %d / %d %s for %s." % [mini(int(d.get("have_qty", 0)), int(d.get("qty", 1))), int(d.get("qty", 1)), str(d.get("log_name", "")), str(d.get("giver", ""))]
				return {
					"id": tracked_quest_id,
					"title": str(d.get("title", "Daily Commission")),
					"region": str(d.get("region", "")),
					"category": "Daily",
					"objective": obj_s,
					"giver": str(d.get("giver", "")),
					"track_target": d.get("track_target", {}),
				}
	# Auto-clear once completed/unavailable
	tracked_quest_id = ""
	return {}

var _quest_marker_tex_cache: Dictionary = {}

func get_quest_marker_texture(marker_kind: String) -> Texture2D:
	if marker_kind.is_empty():
		return null
	if marker_kind == "!":
		marker_kind = "gold_exclaim"
	elif marker_kind == "?":
		marker_kind = "gold_question"
	if _quest_marker_tex_cache.has(marker_kind):
		return _quest_marker_tex_cache[marker_kind]
	if marker_kind == "battle":
		var btex := load_crisp_tex("res://assets/sprites/ui-trainer-battle-crest.png")
		if btex != null:
			_quest_marker_tex_cache[marker_kind] = btex
			return btex
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var is_gold := marker_kind.begins_with("gold")
	var is_exclaim := marker_kind.ends_with("exclaim")
	var c_dark := Color(0.14, 0.09, 0.04, 1.0)
	var c_rim := Color(1.0, 0.86, 0.34, 1.0) if is_gold else Color(0.84, 0.88, 0.94, 1.0)
	var c_bg_top := Color(0.30, 0.21, 0.08, 0.96) if is_gold else Color(0.20, 0.23, 0.28, 0.95)
	var c_bg_bot := Color(0.16, 0.11, 0.04, 0.96) if is_gold else Color(0.12, 0.14, 0.18, 0.95)
	var c_glyph_hi := Color(1.0, 0.97, 0.72, 1.0) if is_gold else Color(0.95, 0.97, 1.0, 1.0)
	var c_glyph_lo := Color(1.0, 0.76, 0.18, 1.0) if is_gold else Color(0.72, 0.78, 0.86, 1.0)

	# Crisp round heraldic RPG medallion with warm golden/silver rim & dark ink outline
	var cx := 31.5
	var cy := 31.5
	for y in range(sz):
		for x in range(sz):
			var dx := float(x) - cx
			var dy := float(y) - cy
			var r := sqrt(dx * dx + dy * dy)
			if r <= 27.5:
				var col: Color
				if r >= 25.0:
					col = c_dark
				elif r >= 21.5:
					var rim_t := clampf((cy - float(y)) / 26.0 * 0.5 + 0.5, 0.0, 1.0)
					col = c_rim.lerp(c_glyph_hi, rim_t * 0.35)
				elif r >= 19.6:
					col = c_dark
				else:
					var bg_t := clampf((float(y) - 10.0) / 42.0, 0.0, 1.0)
					col = c_bg_top.lerp(c_bg_bot, bg_t)
				img.set_pixel(x, y, col)

	# Bold crisp '!' or '?' glyph with 2px dark outline
	var glyph_mask := PackedByteArray()
	glyph_mask.resize(sz * sz)
	for y in range(sz):
		for x in range(sz):
			var inside := false
			if is_exclaim:
				# Tapered exclamation stem (y=15..38) + round dot (y=43..50)
				if y >= 15 and y <= 37:
					var t_w := lerpf(4.4, 2.7, float(y - 15) / 22.0)
					if absf(float(x) - cx) <= t_w:
						inside = true
				var dot_d := Vector2(float(x) - cx, float(y) - 45.5).length()
				if dot_d <= 3.8:
					inside = true
			else:
				# Classic bold question mark: upper hook + stem + dot
				var hook_d := Vector2(float(x) - cx, float(y) - 23.0).length()
				if hook_d >= 4.2 and hook_d <= 9.6 and (y <= 25 or x >= 31):
					inside = true
				if x >= 29 and x <= 35 and y >= 28 and y <= 37:
					inside = true
				var qdot_d := Vector2(float(x) - cx, float(y) - 45.5).length()
				if qdot_d <= 3.8:
					inside = true
			if inside:
				glyph_mask[y * sz + x] = 1

	for y in range(2, sz - 2):
		for x in range(2, sz - 2):
			if glyph_mask[y * sz + x] == 1:
				var gt := clampf(float(y - 14) / 34.0, 0.0, 1.0)
				img.set_pixel(x, y, c_glyph_hi.lerp(c_glyph_lo, gt))
			else:
				var near_g := false
				for oy in range(-2, 3):
					for ox in range(-2, 3):
						if glyph_mask[(y + oy) * sz + (x + ox)] == 1:
							near_g = true
							break
					if near_g:
						break
				if near_g:
					img.set_pixel(x, y, c_dark)

	var tex := ImageTexture.create_from_image(img)
	_quest_marker_tex_cache[marker_kind] = tex
	return tex

var _tex_cache: Dictionary = {}
var _crisp_tex_cache: Dictionary = {}
var _item_icon_cache: Dictionary = {}

# Shared doorway locations matching build_sunmeadow_scene.gd exact painted door centers & front-step walk thresholds!
const BUILDING_DOORS: Array[Dictionary] = [
	{"id": "wayfarer_lab", "name": "Warden's Guildhall", "door_xz": Vector2(-9.95, -14.2), "door_y": 1.85, "door_w": 1.55, "door_h": 2.45, "exit_xz": Vector2(-10.0, -12.2)},
	{"id": "sanctuary_lodge", "name": "Sanctuary Lodge", "door_xz": Vector2(10.10, -14.2), "door_y": 1.82, "door_w": 1.50, "door_h": 2.40, "exit_xz": Vector2(10.0, -12.2)},
	{"id": "outfitter_shop", "name": "Hook & Line Tackle", "door_xz": Vector2(-14.72, -1.85), "door_y": 1.65, "door_w": 1.25, "door_h": 2.15, "exit_xz": Vector2(-14.9, 0.2)},
	{"id": "talia_cottage", "name": "Baker Talia's Hearth Bakery", "door_xz": Vector2(16.0, -1.6), "door_y": 1.24, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(15.8, 0.3)},
	{"id": "sunmeadow_home", "name": "Family Home (Your & Kael's Home)", "door_xz": Vector2(-24.25, -13.25), "door_y": 1.55, "door_w": 1.25, "door_h": 2.05, "exit_xz": Vector2(-24.4, -11.2)},
	{"id": "rowan_cottage", "name": "Rowan's Timber & Axe Workshop", "door_xz": Vector2(-32.75, -4.10), "door_y": 1.42, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(-32.2, -3.1)},
	{"id": "kael_home", "name": "Grandma Maren's Hearth Kitchen", "door_xz": Vector2(-28.60, 5.70), "door_y": 1.50, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(-28.0, 6.6)},
	{"id": "orin_cottage", "name": "Keeper Orin's Lore Cottage", "door_xz": Vector2(24.15, -15.10), "door_y": 1.52, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(24.3, -13.1)},
	{"id": "fern_cottage", "name": "Herbalist Fern's Cottage", "door_xz": Vector2(32.55, -6.55), "door_y": 1.50, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(32.2, -4.6)},
	{"id": "pip_cottage", "name": "Miller Pip's Cottage", "door_xz": Vector2(31.85, 5.50), "door_y": 1.38, "door_w": 1.30, "door_h": 2.05, "exit_xz": Vector2(31.2, 6.5)},
	{"id": "sunmeadow_barn", "name": "Sunmeadow Red Barn", "door_xz": Vector2(-16.1, 22.0), "door_y": 1.55, "door_w": 2.20, "door_h": 2.50, "exit_xz": Vector2(-14.6, 23.6)},
]

# Fountain benches around the Central Fountain (hero sits cleanly facing INWARD; Wildkin lounges & animates naturally beside the bench!)
const FOUNTAIN_BENCHES: Array[Dictionary] = [
	{"id": "bench_south", "name": "South Fountain Bench", "pos_xz": Vector2(0.0, 2.7), "front_xz": Vector2(0.0, 1.4), "face_dir": "up", "seat_player": Vector3(0.0, 0.30, 2.68), "seat_wk": Vector3(2.10, 0.04, 1.95), "wk_stand": Vector3(2.10, 0.04, 1.95)},
	{"id": "bench_west", "name": "West Fountain Bench", "pos_xz": Vector2(-4.2, -1.2), "front_xz": Vector2(-2.9, -1.2), "face_dir": "right", "seat_player": Vector3(-3.98, 0.38, -1.12), "seat_wk": Vector3(-3.30, 0.04, 0.35), "wk_stand": Vector3(-3.30, 0.04, 0.35)},
	{"id": "bench_east", "name": "East Fountain Bench", "pos_xz": Vector2(4.2, -1.2), "front_xz": Vector2(2.9, -1.2), "face_dir": "left", "seat_player": Vector3(3.98, 0.38, -1.12), "seat_wk": Vector3(3.30, 0.04, 0.35), "wk_stand": Vector3(3.30, 0.04, 0.35)},
]

func clear_cached_overworld() -> void:
	if is_instance_valid(cached_overworld):
		cached_overworld.queue_free()
	cached_overworld = null

func play_quick_door_fade(duration: float = 0.22) -> void:
	if _fade_layer == null or not is_instance_valid(_fade_layer):
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = 120
		add_child(_fade_layer)
		_fade_rect = ColorRect.new()
		_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_rect.color = Color(0.08, 0.06, 0.04, 0.0)
		_fade_layer.add_child(_fade_rect)
	_fade_rect.color = Color(0.08, 0.06, 0.04, 0.88)
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _ensure_zone_loading_screen() -> void:
	if _zone_load_layer != null and is_instance_valid(_zone_load_layer):
		return
	_zone_load_layer = CanvasLayer.new()
	_zone_load_layer.name = "ZoneLoadingLayer"
	_zone_load_layer.layer = 130
	add_child(_zone_load_layer)

	_zone_load_root = Control.new()
	_zone_load_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zone_load_root.visible = false
	_zone_load_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_zone_load_layer.add_child(_zone_load_root)

	var key_art := TextureRect.new()
	key_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	key_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	key_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	key_art.texture = load_tex("res://assets/textures/title-keyart.jpg")
	_zone_load_root.add_child(key_art)

	var load_logo := TextureRect.new()
	load_logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	load_logo.offset_left = -192
	load_logo.offset_right = 218
	load_logo.offset_top = 6
	load_logo.offset_bottom = 184
	load_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	load_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	load_logo.texture = load_crisp_tex("res://assets/ui/meadowborn_logo.png")
	_zone_load_root.add_child(load_logo)

	var banner := PanelContainer.new()
	banner.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	banner.offset_left = 190
	banner.offset_right = -190
	banner.offset_top = -78
	banner.offset_bottom = -22
	var b_sb := StyleBoxFlat.new()
	b_sb.bg_color = Color(0.06, 0.06, 0.09, 0.56)
	b_sb.border_color = Color(0.92, 0.78, 0.42, 0.80)
	b_sb.border_width_left = 1
	b_sb.border_width_right = 1
	b_sb.border_width_top = 2
	b_sb.border_width_bottom = 2
	b_sb.set_corner_radius_all(16)
	b_sb.content_margin_left = 20
	b_sb.content_margin_right = 20
	b_sb.content_margin_top = 8
	b_sb.content_margin_bottom = 8
	banner.add_theme_stylebox_override("panel", b_sb)
	_zone_load_root.add_child(banner)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	banner.add_child(bv)

	_zone_load_status = Label.new()
	_zone_load_status.text = "Traveling across Solara..."
	_zone_load_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_load_status.add_theme_font_size_override("font_size", 13)
	_zone_load_status.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	_zone_load_status.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.05, 0.92))
	_zone_load_status.add_theme_constant_override("outline_size", 2)
	bv.add_child(_zone_load_status)

	_zone_load_bar = ProgressBar.new()
	_zone_load_bar.min_value = 0.0
	_zone_load_bar.max_value = 100.0
	_zone_load_bar.value = 10.0
	_zone_load_bar.show_percentage = false
	_zone_load_bar.custom_minimum_size = Vector2(0, 8)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.10, 0.09, 0.12, 0.65)
	bg_sb.border_color = Color(0.76, 0.60, 0.30, 0.88)
	bg_sb.set_border_width_all(2)
	bg_sb.set_corner_radius_all(7)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.95, 0.78, 0.30, 1.0)
	fill_sb.set_corner_radius_all(6)
	_zone_load_bar.add_theme_stylebox_override("background", bg_sb)
	_zone_load_bar.add_theme_stylebox_override("fill", fill_sb)
	bv.add_child(_zone_load_bar)

func transition_to_zone_with_loading(target_zone_id: String, spawn_pos: Vector3, facing: String = "north") -> void:
	if _zone_load_active:
		return
	_ensure_zone_loading_screen()
	_zone_load_active = true
	_zone_load_target_id = target_zone_id
	_zone_load_elapsed = 0.0
	_zone_load_scene_path = get_zone_scene_path(target_zone_id)

	clear_cached_overworld()
	clear_active_player()
	current_zone_id = target_zone_id
	current_interior_id = ""
	has_saved_interior_pos = false
	saved_interior_floor = 1
	return_world_pos = spawn_pos
	has_saved_world_pos = true
	pending_spawn_facing = facing
	if facing == "north":
		saved_facing_yaw = PI
	elif facing == "south":
		saved_facing_yaw = 0.0
	elif facing == "east":
		saved_facing_yaw = PI * 0.5
	elif facing == "west":
		saved_facing_yaw = -PI * 0.5
	save_game()

	_zone_load_root.modulate.a = 1.0
	_zone_load_root.visible = true
	_zone_load_bar.value = 10.0
	var zcopy: Dictionary = ZONE_LOADING_COPY.get(target_zone_id, ZONE_LOADING_COPY["sunmeadow_village"])
	_zone_load_status.text = str(zcopy.get("enter", "Traveling across Solara..."))
	ResourceLoader.load_threaded_request(_zone_load_scene_path)

func _process(delta: float) -> void:
	# Tick active culinary buff ONLY during live gameplay (paused while logged out, on Title/Creator, or loading!)
	if not active_food_buff.is_empty() and not _zone_load_active and _active_player_node != null and is_instance_valid(_active_player_node):
		if not active_food_buff.has("remaining_s"):
			var leg_rem := maxf(0.0, float(active_food_buff.get("expires_at_unix", 0.0)) - Time.get_unix_time_from_system())
			active_food_buff["remaining_s"] = leg_rem
			active_food_buff.erase("expires_at_unix")
		var rem_s := float(active_food_buff.get("remaining_s", 0.0)) - delta
		if rem_s <= 0.0:
			var ended_name := str(active_food_buff.get("name", ""))
			active_food_buff.clear()
			if not ended_name.is_empty():
				toast_requested.emit("%s buff has worn off." % ended_name)
			state_changed.emit()
		else:
			active_food_buff["remaining_s"] = rem_s
	# Tick Kindling Hearth Warmth Buff, Herb Smoke Buff & Active Hunting Traps during live gameplay!
	if not _zone_load_active and _active_player_node != null and is_instance_valid(_active_player_node):
		if not active_drink_buff.is_empty():
			var d_rem := float(active_drink_buff.get("remaining_s", 0.0)) - delta
			if d_rem <= 0.0:
				var d_nm := str(active_drink_buff.get("name", "Drink"))
				active_drink_buff.clear()
				toast_requested.emit("%s drink buff has worn off." % d_nm)
				state_changed.emit()
			else:
				active_drink_buff["remaining_s"] = d_rem
		if not active_alchemy_buff.is_empty():
			var a_rem := float(active_alchemy_buff.get("remaining_s", 0.0)) - delta
			if a_rem <= 0.0:
				var a_nm := str(active_alchemy_buff.get("name", "Potion"))
				active_alchemy_buff.clear()
				toast_requested.emit("%s potion effect has faded." % a_nm)
				state_changed.emit()
			else:
				active_alchemy_buff["remaining_s"] = a_rem
		if not active_hearth_buff.is_empty():
			var h_rem := float(active_hearth_buff.get("remaining_s", 0.0)) - delta
			if h_rem <= 0.0:
				var h_nm := str(active_hearth_buff.get("name", "Hearth Warmth"))
				active_hearth_buff.clear()
				toast_requested.emit("%s has faded." % h_nm)
				state_changed.emit()
			else:
				active_hearth_buff["remaining_s"] = h_rem
		if not active_smoke_buff.is_empty():
			var s_rem := float(active_smoke_buff.get("remaining_s", 0.0)) - delta
			if s_rem <= 0.0:
				var s_nm := str(active_smoke_buff.get("name", "Campfire Smoke"))
				active_smoke_buff.clear()
				toast_requested.emit("%s has drifted away." % s_nm)
				state_changed.emit()
			else:
				active_smoke_buff["remaining_s"] = s_rem
		if not active_traps.is_empty():
			var traps_dirty := false
			for tr in active_traps:
				if str(tr.get("state", "")) == "armed":
					var t_rem := float(tr.get("remaining_s", 0.0)) - delta
					if t_rem <= 0.0:
						tr["remaining_s"] = 0.0
						var catch_rate := clampf(float(tr.get("catch_rate", 0.72)), 0.25, 0.98)
						if randf() <= catch_rate:
							tr["state"] = "caught"
							var prey_id := str(tr.get("rolled_prey", "rabbit"))
							var prey_nm := str(HUNTING_PREY_DB.get(prey_id, {}).get("name", "Wild Game"))
							var tr_nm := str(ITEMS_DB.get(str(tr.get("trap_id", "")), {}).get("name", "Trap"))
							toast_requested.emit("★ Your %s caught a %s! Return to collect it." % [tr_nm, prey_nm])
						else:
							tr["state"] = "sprung_empty"
							var tr_nm2 := str(ITEMS_DB.get(str(tr.get("trap_id", "")), {}).get("name", "Trap"))
							toast_requested.emit("Your %s snapped empty — retrieve & rebait it!" % tr_nm2)
						traps_dirty = true
					else:
						tr["remaining_s"] = t_rem
			if traps_dirty:
				save_game()
				state_changed.emit()

	if not _zone_load_active:
		return
	_zone_load_elapsed += delta
	var progress_arr: Array = []
	var st := ResourceLoader.load_threaded_get_status(_zone_load_scene_path, progress_arr)
	var raw_p := float(progress_arr[0]) if not progress_arr.is_empty() else 0.0
	var min_dur := 0.78
	var time_p := clampf(_zone_load_elapsed / min_dur, 0.0, 1.0)
	var shown_p := minf(raw_p, time_p) if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS else time_p
	if _zone_load_bar != null:
		_zone_load_bar.value = lerpf(_zone_load_bar.value, maxf(10.0, shown_p * 100.0), clampf(delta * 14.0, 0.0, 1.0))
	if _zone_load_status != null:
		var zcopy: Dictionary = ZONE_LOADING_COPY.get(_zone_load_target_id, ZONE_LOADING_COPY["sunmeadow_village"])
		if shown_p < 0.55:
			_zone_load_status.text = str(zcopy.get("enter", "Traveling across Solara..."))
		else:
			_zone_load_status.text = str(zcopy.get("prep", "Preparing trails & Wildkin glades..."))
	if st == ResourceLoader.THREAD_LOAD_LOADED and _zone_load_elapsed >= min_dur:
		_zone_load_active = false
		var packed := ResourceLoader.load_threaded_get(_zone_load_scene_path) as PackedScene
		if packed != null:
			get_tree().change_scene_to_packed(packed)
		else:
			get_tree().change_scene_to_file(_zone_load_scene_path)
		if _zone_load_root != null and is_instance_valid(_zone_load_root):
			var tw := create_tween()
			tw.tween_interval(0.10)
			tw.tween_property(_zone_load_root, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func():
				if _zone_load_root != null and is_instance_valid(_zone_load_root):
					_zone_load_root.visible = false
					_zone_load_root.modulate.a = 1.0
			)
	elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_zone_load_active = false
		get_tree().change_scene_to_file(_zone_load_scene_path)
		if _zone_load_root != null and is_instance_valid(_zone_load_root):
			_zone_load_root.visible = false

# Per-preset garment UV & HSV mask keys (guarantees ZERO bleed between Top, Bottom, skin, hair, and boots!)
const HERO_GARMENT_KEYS: Dictionary = {
	"hero-male-1":   {"src_hue": 0.50, "hue_tol": 0.15, "min_sat": 0.10, "max_val": 0.96, "top_max_y": 0.54, "bot_min_y": 0.55, "bot_max_y": 0.81},
	"hero-male-2":   {"src_hue": 0.34, "hue_tol": 0.14, "min_sat": 0.14, "max_val": 0.96, "top_max_y": 0.57, "bot_min_y": 0.56, "bot_max_y": 0.79},
	"hero-male-3":   {"src_hue": 0.60, "hue_tol": 0.15, "min_sat": 0.16, "max_val": 0.96, "top_max_y": 0.72, "bot_min_y": 0.55, "bot_max_y": 0.79},
	"hero-female-1": {"src_hue": 0.50, "hue_tol": 0.15, "min_sat": 0.10, "max_val": 0.96, "top_max_y": 0.50, "bot_min_y": 0.52, "bot_max_y": 0.81},
	"hero-female-2": {"src_hue": 0.59, "hue_tol": 0.15, "min_sat": 0.14, "max_val": 0.96, "top_max_y": 0.57, "bot_min_y": 0.56, "bot_max_y": 0.80},
	"hero-female-3": {"src_hue": 0.985, "hue_tol": 0.055, "min_sat": 0.34, "max_val": 0.78, "top_max_y": 0.57, "bot_min_y": 0.56, "bot_max_y": 0.80},
}

# 6 Independent Top / Jacket Colors
const OUTFIT_TOP_DYES: Array[Dictionary] = [
	{"name": "Classic",     "enabled": 0.0, "dst_hue": 0.50, "sat_mult": 1.00, "val_mult": 1.00, "swatch": Color(0.28, 0.58, 0.58)},
	{"name": "Emerald",     "enabled": 1.0, "dst_hue": 0.36, "sat_mult": 1.22, "val_mult": 0.92, "swatch": Color(0.18, 0.62, 0.30)},
	{"name": "Cobalt",      "enabled": 1.0, "dst_hue": 0.61, "sat_mult": 1.32, "val_mult": 0.98, "swatch": Color(0.20, 0.44, 0.88)},
	{"name": "Crimson",     "enabled": 1.0, "dst_hue": 0.98, "sat_mult": 1.42, "val_mult": 0.96, "swatch": Color(0.82, 0.20, 0.24)},
	{"name": "Sunlit Gold", "enabled": 1.0, "dst_hue": 0.11, "sat_mult": 1.40, "val_mult": 1.18, "swatch": Color(0.92, 0.68, 0.18)},
	{"name": "Amethyst",    "enabled": 1.0, "dst_hue": 0.78, "sat_mult": 1.32, "val_mult": 0.96, "swatch": Color(0.58, 0.28, 0.82)},
]

# 6 Independent Bottom / Pants Colors
const OUTFIT_BOTTOM_DYES: Array[Dictionary] = [
	{"name": "Classic",  "enabled": 0.0, "dst_hue": 0.60, "dst_sat": 0.26, "val_mult": 1.00, "swatch": Color(0.28, 0.33, 0.40)},
	{"name": "Indigo",   "enabled": 1.0, "dst_hue": 0.62, "dst_sat": 0.62, "val_mult": 1.18, "swatch": Color(0.20, 0.36, 0.72)},
	{"name": "Forest",   "enabled": 1.0, "dst_hue": 0.35, "dst_sat": 0.54, "val_mult": 1.12, "swatch": Color(0.20, 0.46, 0.26)},
	{"name": "Burgundy", "enabled": 1.0, "dst_hue": 0.97, "dst_sat": 0.60, "val_mult": 1.16, "swatch": Color(0.58, 0.18, 0.24)},
	{"name": "Khaki",    "enabled": 1.0, "dst_hue": 0.10, "dst_sat": 0.36, "val_mult": 1.72, "swatch": Color(0.72, 0.60, 0.40)},
	{"name": "Charcoal", "enabled": 1.0, "dst_hue": 0.60, "dst_sat": 0.08, "val_mult": 0.62, "swatch": Color(0.16, 0.17, 0.19)},
]

func get_top_dye(dye_name: String) -> Dictionary:
	for d in OUTFIT_TOP_DYES:
		if str(d["name"]) == dye_name:
			return d
	return OUTFIT_TOP_DYES[0]

func get_bottom_dye(dye_name: String) -> Dictionary:
	for d in OUTFIT_BOTTOM_DYES:
		if str(d["name"]) == dye_name:
			return d
	return OUTFIT_BOTTOM_DYES[0]

func apply_outfit_dye_to_material(mat: ShaderMaterial, preset_id: String, top_name: String, bottom_name: String = "Classic", portrait_mode: bool = false) -> void:
	if mat == null:
		return
	var gkey: Dictionary = HERO_GARMENT_KEYS.get(preset_id, HERO_GARMENT_KEYS["hero-male-1"])
	var td: Dictionary = get_top_dye(top_name)
	var bd: Dictionary = get_bottom_dye(bottom_name)

	mat.set_shader_parameter("is_portrait", 1.0 if portrait_mode else 0.0)
	mat.set_shader_parameter("top_enabled", float(td["enabled"]))
	mat.set_shader_parameter("top_src_hue", float(gkey["src_hue"]))
	mat.set_shader_parameter("top_hue_tol", float(gkey["hue_tol"]))
	mat.set_shader_parameter("top_min_sat", float(gkey["min_sat"]))
	mat.set_shader_parameter("top_max_val", float(gkey["max_val"]))
	mat.set_shader_parameter("top_max_y", float(gkey["top_max_y"]))
	mat.set_shader_parameter("top_dst_hue", float(td["dst_hue"]))
	mat.set_shader_parameter("top_dst_sat_mult", float(td["sat_mult"]))
	mat.set_shader_parameter("top_dst_val_mult", float(td["val_mult"]))

	mat.set_shader_parameter("bot_enabled", float(bd["enabled"]))
	mat.set_shader_parameter("bot_min_y", float(gkey["bot_min_y"]))
	mat.set_shader_parameter("bot_max_y", float(gkey["bot_max_y"]))
	mat.set_shader_parameter("bot_dst_hue", float(bd["dst_hue"]))
	mat.set_shader_parameter("bot_dst_sat", float(bd["dst_sat"]))
	mat.set_shader_parameter("bot_dst_val_mult", float(bd["val_mult"]))

func load_tex(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null:
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_tex_cache[res_path] = tex
	return tex

# Loads character/NPC sprites directly from lossless PNG with full generated mipmaps (eliminates 3D downscale shimmer & compression blur!)
func load_crisp_tex(res_path: String) -> Texture2D:
	if _crisp_tex_cache.has(res_path):
		return _crisp_tex_cache[res_path]
	var tex: Texture2D = null
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null:
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		tex = load_tex(res_path)
	if tex != null:
		if not tex.has_meta("src_res_path"):
			tex.set_meta("src_res_path", res_path)
		_crisp_tex_cache[res_path] = tex
	return tex

func get_item_qty(item_id: String) -> int:
	return int(inventory.get(item_id, 0))

func get_item_icon(item_id: String) -> Texture2D:
	var meta_cap: Dictionary = ITEMS_DB.get(item_id, {})
	if str(meta_cap.get("kind", "")) == "cape":
		var sk_id := str(meta_cap.get("skill_id", "cooking"))
		var cape_path := "res://assets/sprites/capes/cape-%s.png" % sk_id
		if _item_icon_cache.has(cape_path):
			return _item_icon_cache[cape_path]
		var real_tex := load_crisp_tex(cape_path)
		if real_tex != null:
			_item_icon_cache[cape_path] = real_tex
			return real_tex
		var trim_key := item_id + ("_t" if are_skill_capes_trimmed() else "_u")
		if _item_icon_cache.has(trim_key):
			return _item_icon_cache[trim_key]
		var ctex := _make_skill_cape_icon_tex(sk_id, are_skill_capes_trimmed())
		_item_icon_cache[trim_key] = ctex
		return ctex
	if _item_icon_cache.has(item_id):
		return _item_icon_cache[item_id]
	var ov_id := str((ITEMS_DB.get(item_id, {}) as Dictionary).get("icon_override", ""))
	if not ov_id.is_empty():
		var ov_path := "res://assets/sprites/item-%s.png" % ov_id
		if FileAccess.file_exists(ProjectSettings.globalize_path(ov_path)):
			var ovt := load_crisp_tex(ov_path)
			if ovt != null:
				_item_icon_cache[item_id] = ovt
				return ovt
		if ov_id != item_id:
			var rec_t := get_item_icon(ov_id)
			if rec_t != null:
				_item_icon_cache[item_id] = rec_t
				return rec_t
	var item_art_path := "res://assets/sprites/item-%s.png" % item_id
	if FileAccess.file_exists(ProjectSettings.globalize_path(item_art_path)):
		var itex := load_crisp_tex(item_art_path)
		if itex != null:
			_item_icon_cache[item_id] = itex
			return itex
	if item_id == "aether_prism":
		var ptex := load_tex("res://assets/sprites/aether-prism.png")
		if ptex != null:
			_item_icon_cache[item_id] = ptex
			return ptex
	var hunt_art_path := "res://assets/sprites/hunt-%s.png" % item_id
	if FileAccess.file_exists(ProjectSettings.globalize_path(hunt_art_path)):
		var htex := load_crisp_tex(hunt_art_path)
		if htex != null:
			_item_icon_cache[item_id] = htex
			return htex
	# Crisp 32x32 hand-crafted pixel/storybook item icons (actual item shapes, never plain circles!)
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match item_id:
		"herb_tonic", "super_tonic", "aether_ether", "solara_elixir":
			var liq := Color(0.24, 0.78, 0.36) if item_id == "herb_tonic" else (Color(0.22, 0.62, 0.96) if item_id == "super_tonic" else (Color(0.68, 0.36, 0.98) if item_id == "aether_ether" else Color(1.0, 0.78, 0.22)))
			var glass := Color(0.84, 0.93, 0.98)
			var cork := Color(0.68, 0.46, 0.24)
			for y in range(4, 9):
				for x in range(13, 19): img.set_pixel(x, y, cork)
			for y in range(9, 13):
				for x in range(12, 20): img.set_pixel(x, y, glass)
			for y in range(13, 28):
				for x in range(8, 24):
					var dx := absf(x - 15.5)
					var dy := absf(y - 20.5)
					if dx * dx * 0.9 + dy * dy * 0.85 <= 56.0:
						img.set_pixel(x, y, liq if y >= 17 else glass)
			for y in range(16, 22): img.set_pixel(11, y, Color(1, 1, 1, 0.7))
		"crisp_sunapple", "blossom_peach":
			var body := Color(0.90, 0.24, 0.18) if item_id == "crisp_sunapple" else Color(0.98, 0.62, 0.68)
			var hi := Color(1.0, 0.76, 0.42) if item_id == "crisp_sunapple" else Color(1.0, 0.86, 0.88)
			for y in range(10, 28):
				for x in range(7, 25):
					var dx := (x - 15.5)
					var dy := (y - 19.0)
					if dx * dx + dy * dy <= 64.0 and not (y < 12 and absf(dx) < 2.2):
						img.set_pixel(x, y, hi if (x < 14 and y < 18) else body)
			for y in range(5, 11): img.set_pixel(15, y, Color(0.45, 0.26, 0.12)); img.set_pixel(16, y, Color(0.45, 0.26, 0.12))
			for y in range(6, 11):
				for x in range(17, 23):
					if (x - 17) + (y - 6) <= 6: img.set_pixel(x, y, Color(0.30, 0.74, 0.26))
		"sunberry_tart":
			var crust := Color(0.84, 0.60, 0.28)
			var jam := Color(0.82, 0.20, 0.36)
			for y in range(14, 26):
				for x in range(5, 27):
					var dx := (x - 15.5) / 10.5
					var dy := (y - 20.0) / 5.5
					if dx * dx + dy * dy <= 1.0:
						img.set_pixel(x, y, jam if (y < 19 and absf(x - 15.5) < 7.5) else crust)
		"brass_reel":
			for y in range(8, 25):
				for x in range(8, 25):
					var d := Vector2(x - 16.0, y - 16.0).length()
					if d <= 8.5 and d >= 2.5:
						img.set_pixel(x, y, Color(0.94, 0.76, 0.28) if d > 5.5 else Color(0.62, 0.44, 0.16))
		"sunmeadow_minnow", "brook_perch", "silver_trout", "largemouth_bass", "golden_carp", "river_pike", "channel_catfish", "crimson_salmon", "tidewater_snapper", "solara_sturgeon":
			var fish_art_path := "res://assets/sprites/fish-%s.png" % item_id
			var fish_art := load_tex(fish_art_path)
			if fish_art != null:
				_item_icon_cache[item_id] = fish_art
				return fish_art
			var body := Color(0.40, 0.72, 0.84)
			var belly := Color(0.86, 0.94, 0.96)
			if item_id == "golden_carp": body = Color(0.96, 0.74, 0.16); belly = Color(1.0, 0.92, 0.58)
			elif item_id == "largemouth_bass" or item_id == "river_pike": body = Color(0.24, 0.68, 0.36); belly = Color(0.84, 0.94, 0.78)
			elif item_id == "crimson_salmon" or item_id == "tidewater_snapper": body = Color(0.92, 0.36, 0.34); belly = Color(1.0, 0.82, 0.78)
			elif item_id == "brook_perch": body = Color(0.82, 0.68, 0.22); belly = Color(0.96, 0.92, 0.68)
			elif item_id == "channel_catfish": body = Color(0.44, 0.50, 0.58); belly = Color(0.76, 0.80, 0.84)
			elif item_id == "solara_sturgeon": body = Color(0.56, 0.42, 0.88); belly = Color(0.86, 0.80, 0.98)
			for y in range(11, 22):
				for x in range(8, 25):
					var dx := (x - 16.0) / 8.5
					var dy := (y - 16.5) / 5.0
					if dx * dx + dy * dy <= 1.0:
						img.set_pixel(x, y, belly if y > 17 else body)
			for y in range(12, 21):
				for x in range(4, 9):
					if absf(y - 16.5) <= float(9 - x): img.set_pixel(x, y, body.darkened(0.15))
			img.set_pixel(21, 14, Color(0.1, 0.1, 0.15))
		_:
			var drawn_dynamic := false
			for rod in FISHING_ROD_TIERS:
				if str(rod["id"]) == item_id:
					var rod_art := load_tex("res://assets/sprites/rod-%s.png" % item_id)
					if rod_art != null:
						_item_icon_cache[item_id] = rod_art
						return rod_art
					var wood: Color = rod.get("accent", Color(0.64, 0.48, 0.24))
					var grip := wood.darkened(0.32)
					for i in range(22):
						var x := 5 + i
						var y := 27 - i
						if x < 31 and y > 2:
							var c := grip if i < 5 else wood
							img.set_pixel(x, y, c); img.set_pixel(x + 1, y, c)
					img.set_pixel(9, 25, Color(0.92, 0.78, 0.34)); img.set_pixel(10, 25, Color(0.92, 0.78, 0.34))
					for y in range(6, 22): img.set_pixel(26, y, Color(0.85, 0.94, 1.0))
					for x in range(24, 28): img.set_pixel(x, 22, Color(0.95, 0.26, 0.22))
					for x in range(24, 28): img.set_pixel(x, 23, Color(1.0, 1.0, 1.0))
					drawn_dynamic = true
					break
			if not drawn_dynamic:
				for axe in WOODCUTTING_AXE_TIERS:
					if str(axe["id"]) == item_id:
						var axe_art := load_tex("res://assets/sprites/axe-%s.png" % item_id)
						if axe_art != null:
							_item_icon_cache[item_id] = axe_art
							return axe_art
						drawn_dynamic = true
						break
			if not drawn_dynamic:
				for sickle in HARVESTING_SICKLE_TIERS:
					if str(sickle["id"]) == item_id:
						var sic_art := load_tex("res://assets/sprites/sickle-%s.png" % item_id)
						if sic_art != null:
							_item_icon_cache[item_id] = sic_art
							return sic_art
						drawn_dynamic = true
						break
			if not drawn_dynamic:
				for pick in MINING_PICKAXE_TIERS:
					if str(pick["id"]) == item_id:
						var pk_art := load_tex("res://assets/sprites/pickaxe-%s.png" % item_id)
						if pk_art != null:
							_item_icon_cache[item_id] = pk_art
							return pk_art
						drawn_dynamic = true
						break
			if not drawn_dynamic and bool(ITEMS_DB.get(item_id, {}).get("mining_loot", false)):
				var ore_art := load_tex("res://assets/sprites/ore-%s.png" % item_id)
				if ore_art != null:
					_item_icon_cache[item_id] = ore_art
					return ore_art
			if not drawn_dynamic and item_id.ends_with("_logs"):
				var log_art := load_tex("res://assets/sprites/log-%s.png" % item_id)
				if log_art != null:
					_item_icon_cache[item_id] = log_art
					return log_art
			if not drawn_dynamic and bool(ITEMS_DB.get(item_id, {}).get("harvest_produce", false)):
				var harv_art := load_tex("res://assets/sprites/harvest-%s.png" % item_id)
				if harv_art != null:
					_item_icon_cache[item_id] = harv_art
					return harv_art
			if not drawn_dynamic and bool(ITEMS_DB.get(item_id, {}).get("cooked_food", false)):
				var cook_art := load_tex("res://assets/sprites/cook-%s.png" % item_id)
				if cook_art != null:
					_item_icon_cache[item_id] = cook_art
					return cook_art
			if not drawn_dynamic and FISHING_BAIT_DEFS.has(item_id):
				var b_accent: Color = FISHING_BAIT_DEFS[item_id].get("accent", Color(0.92, 0.56, 0.56))
				var jar := Color(0.76, 0.58, 0.38)
				var lid := Color(0.42, 0.28, 0.16)
				for y in range(8, 12):
					for x in range(10, 22): img.set_pixel(x, y, lid)
				for y in range(12, 26):
					for x in range(9, 23): img.set_pixel(x, y, jar)
				for y in range(16, 22):
					for x in range(11, 21): img.set_pixel(x, y, b_accent)
				drawn_dynamic = true
			if not drawn_dynamic and (item_id.begins_with("raw_") and item_id in ["raw_rabbit", "raw_venison", "raw_boar_meat", "raw_boar_shank", "raw_wolf_haunch", "raw_bear_steak", "raw_stag_tenderloin"]):
				# Crisp hand-shaded RPG bone-in wild game meat cut!
				var meat_c := Color(0.84, 0.36, 0.32) if item_id == "raw_rabbit" else (Color(0.72, 0.22, 0.22) if item_id in ["raw_venison", "raw_bear_steak"] else (Color(0.80, 0.28, 0.26) if item_id == "raw_boar_meat" else Color(0.76, 0.30, 0.34)))
				var meat_hi := meat_c.lightened(0.28)
				var outline := Color(0.24, 0.10, 0.08)
				var bone := Color(0.95, 0.91, 0.80)
				for y in range(9, 25):
					for x in range(6, 23):
						var dx := (x - 14.5) / 7.5
						var dy := (y - 17.0) / 6.2
						var d2 := dx * dx + dy * dy
						if d2 <= 1.0:
							if d2 > 0.72:
								img.set_pixel(x, y, outline)
							elif (x + y) % 5 == 0 and d2 < 0.48:
								img.set_pixel(x, y, Color(0.96, 0.84, 0.78))
							elif y < 15:
								img.set_pixel(x, y, meat_hi)
							else:
								img.set_pixel(x, y, meat_c)
				for y in range(15, 20):
					for x in range(21, 27):
						img.set_pixel(x, y, bone if (y > 15 and y < 19) else outline)
				for y in range(13, 22):
					for x in range(25, 29):
						var d_kn := Vector2(x - 26.5, y - 15.0).length()
						var d_kn2 := Vector2(x - 26.5, y - 19.5).length()
						if d_kn <= 2.3 or d_kn2 <= 2.3:
							img.set_pixel(x, y, bone)
				drawn_dynamic = true
			if not drawn_dynamic and ("pelt" in item_id or "skin" in item_id or "hide" in item_id):
				# Crisp RPG stretched wild fur/hide icon (golden gilded border + corner sparkle on Perfected Pelts!)
				var is_perf := item_id.begins_with("perfected_") or bool(ITEMS_DB.get(item_id, {}).get("perfected", false))
				var fur_c := Color(0.84, 0.76, 0.64) # Rabbit
				if "deer" in item_id: fur_c = Color(0.76, 0.50, 0.28)
				elif "boar" in item_id: fur_c = Color(0.42, 0.32, 0.26)
				elif "wolf" in item_id: fur_c = Color(0.56, 0.60, 0.66)
				elif "bear" in item_id: fur_c = Color(0.44, 0.26, 0.16)
				elif "stag" in item_id: fur_c = Color(0.88, 0.94, 0.98)
				var fur_hi := fur_c.lightened(0.24)
				var edge_c := Color(0.98, 0.82, 0.28) if is_perf else fur_c.darkened(0.48)
				for y in range(5, 27):
					for x in range(6, 26):
						var ny := (y - 16.0) / 10.5
						var waist := 0.64 + 0.32 * absf(ny)
						var nx := absf(x - 15.5) / (9.2 * waist)
						if nx <= 1.0 and absf(ny) <= 1.0:
							var is_edge := (nx > 0.78 or absf(ny) > 0.82)
							if is_edge:
								img.set_pixel(x, y, edge_c)
							else:
								var stripe := ((x - 15) * (x - 15) < 9)
								img.set_pixel(x, y, fur_hi if (stripe or y < 14) else fur_c)
				if is_perf:
					for d in range(-3, 4):
						img.set_pixel(25 + d, 6, Color(1.0, 0.94, 0.42))
						img.set_pixel(25, 6 + d, Color(1.0, 0.94, 0.42))
					img.set_pixel(25, 6, Color(1.0, 1.0, 1.0))
				drawn_dynamic = true
			if not drawn_dynamic and item_id == "wild_honeycomb":
				# Crisp golden dripping wild honeycomb icon!
				var wax_hi := Color(1.00, 0.86, 0.30)
				var wax_mid := Color(0.92, 0.64, 0.14)
				var wax_dk := Color(0.54, 0.32, 0.06)
				for y in range(7, 25):
					for x in range(6, 26):
						var dx := (x - 15.5) / 9.5
						var dy := (y - 16.0) / 8.5
						var d2 := dx * dx + dy * dy
						if d2 <= 1.0:
							if d2 > 0.78:
								img.set_pixel(x, y, wax_dk)
							elif ((x + (y / 3) * 2) % 4 == 0) or (y % 4 == 0):
								img.set_pixel(x, y, wax_dk)
							elif y < 14:
								img.set_pixel(x, y, wax_hi)
							else:
								img.set_pixel(x, y, wax_mid)
				for y in range(24, 29):
					img.set_pixel(13, y, wax_hi); img.set_pixel(14, y, wax_mid)
					if y < 27:
						img.set_pixel(19, y, wax_hi)
				drawn_dynamic = true
			if not drawn_dynamic and item_id == "lucky_rabbits_foot":
				# Soft lucky woodland rabbit's foot charm with gilded clasp!
				var fur_l := Color(0.92, 0.86, 0.74)
				var fur_s := Color(0.74, 0.65, 0.52)
				var gold_c := Color(0.98, 0.80, 0.24)
				var out_c := Color(0.28, 0.20, 0.12)
				for y in range(6, 11):
					for x in range(13, 19):
						img.set_pixel(x, y, gold_c if (x > 13 and x < 18) else out_c)
				for y in range(11, 27):
					for x in range(10, 22):
						var dx := (x - 15.5) / (4.4 + float(y - 11) * 0.10)
						var dy := (y - 19.0) / 8.0
						var d2 := dx * dx + dy * dy
						if d2 <= 1.0:
							img.set_pixel(x, y, out_c if d2 > 0.76 else (fur_l if x < 16 else fur_s))
				drawn_dynamic = true
			if not drawn_dynamic and (str(ITEMS_DB.get(item_id, {}).get("kind", "")) == "trophy" or item_id in ["rabbit_foot_charm", "buck_antler", "boar_tusk", "boar_tusks", "wolf_fang", "bear_claw", "radiant_stag_antler"]):
				# Crisp RPG Hunting Trophy icon (curved ivory fang/tusk/claw or branching antler!)
				var iv := Color(0.96, 0.92, 0.82)
				var iv_sh := Color(0.76, 0.68, 0.54)
				var out_t := Color(0.26, 0.18, 0.10)
				if "antler" in item_id:
					var ac := Color(0.82, 0.96, 1.0) if "radiant" in item_id else Color(0.76, 0.64, 0.46)
					for y in range(7, 26):
						var x := 10 + int((25 - y) * 0.42)
						for dx in range(-1, 2): img.set_pixel(clampi(x + dx, 0, 31), y, ac)
					for k in range(7):
						img.set_pixel(15 - k, 18 - k, ac); img.set_pixel(16 - k, 18 - k, ac)
						img.set_pixel(18 + k, 14 - k, ac); img.set_pixel(19 + k, 14 - k, ac)
				else:
					for i in range(18):
						var t := float(i) / 17.0
						var cx := 10.0 + t * 14.0
						var cy := 24.0 - sin(t * PI * 0.82) * 14.0
						var rad := lerpf(3.8, 1.0, t)
						for dy in range(-4, 5):
							for dx in range(-4, 5):
								var dd := Vector2(dx, dy).length()
								if dd <= rad:
									var px := clampi(int(cx) + dx, 0, 31)
									var py := clampi(int(cy) + dy, 0, 31)
									img.set_pixel(px, py, out_t if dd > rad - 1.0 else (iv if dy < 0 else iv_sh))
				drawn_dynamic = true
			if not drawn_dynamic:
				for y in range(8, 24):
					for x in range(8, 24): img.set_pixel(x, y, Color(0.85, 0.72, 0.32))
	var tex := ImageTexture.create_from_image(img)
	_item_icon_cache[item_id] = tex
	return tex

func gain_wildkin_xp(wk: Dictionary, amount: int) -> Dictionary:
	normalize_wildkin(wk)
	var old_lv := int(wk["level"])
	var old_stats := {
		"hp": int(wk["max_hp"]), "atk": int(wk["atk"]), "def": int(wk["def"]),
		"spi": int(wk["spi"]), "res": int(wk["res"]), "spd": int(wk["spd"]),
	}
	wk["xp"] = int(wk.get("xp", 0)) + maxi(0, amount)
	wk["bond"] = mini(100, int(wk.get("bond", 10)) + 2)
	var leveled := false
	var learned_moves: Array[String] = []
	var learned_move_ids: Array[String] = []
	var pending_move_ids: Array[String] = []
	var sp_id := str(wk["species_id"])
	var sp: Dictionary = SPECIES_DB.get(sp_id, SPECIES_DB["bramblet"])

	while int(wk["level"]) < 100 and int(wk["xp"]) >= int(wk.get("next_xp", wildkin_next_level_xp(int(wk["level"])))):
		wk["xp"] = int(wk["xp"]) - int(wk["next_xp"])
		wk["level"] = int(wk["level"]) + 1
		leveled = true
		var m_dict: Dictionary = wk["mastery"]
		for k in ["hp", "atk", "def", "spi", "res", "spd"]:
			m_dict[k] = mini(40, int(m_dict.get(k, 0)) + 1)
		var st := calc_wildkin_stats(sp_id, int(wk["level"]), wk["ivs"], m_dict, str(wk.get("natural_lean", "")), bool(wk.get("is_elite", false)))
		wk["max_hp"] = int(st["hp"])
		wk["hp"] = int(st["hp"]) # Full HP heal + PP restore on level-up!
		wk["status"] = "None"
		wk["atk"] = int(st["atk"])
		wk["def"] = int(st["def"])
		wk["spi"] = int(st["spi"])
		wk["res"] = int(st["res"])
		wk["spd"] = int(st["spd"])
		wk["next_xp"] = wildkin_next_level_xp(int(wk["level"]))
		for ms in wk.get("moves", []):
			if typeof(ms) == TYPE_DICTIONARY:
				ms["uses"] = int(ms.get("max_uses", 30))

		# Check newly unlocked moves at this exact level (plus Lv.50 Elite Signature Move!)
		var cur_moves: Array = wk.get("moves", [])
		var unlock_ids: Array[String] = []
		for entry in sp.get("learnset", []):
			if int(entry.get("level", 0)) == int(wk["level"]):
				unlock_ids.append(str(entry.get("move_id", "")))
		if int(wk["level"]) == 50 and bool(wk.get("is_elite", false)) and ELITE_LV50_MOVES.has(sp_id):
			unlock_ids.append(str(ELITE_LV50_MOVES[sp_id]))
		for mid in unlock_ids:
			if not MOVES_DB.has(mid) or (mid in pending_move_ids):
				continue
			var already := false
			for ms in cur_moves:
				if str(ms.get("move_id", "")) == mid:
					already = true
					break
			if already:
				continue
			var md: Dictionary = MOVES_DB[mid]
			if cur_moves.size() < 4:
				var mu := int(md.get("max_uses", 30))
				cur_moves.append({"move_id": mid, "uses": mu, "max_uses": mu})
				learned_moves.append(str(md["name"]))
				learned_move_ids.append(mid)
			else:
				pending_move_ids.append(mid)
		wk["moves"] = cur_moves

	var evo_info := get_pending_evolution(wk)
	state_changed.emit()
	return {
		"leveled": leveled,
		"old_level": old_lv,
		"new_level": int(wk["level"]),
		"old_stats": old_stats,
		"new_stats": {
			"hp": int(wk["max_hp"]), "atk": int(wk["atk"]), "def": int(wk["def"]),
			"spi": int(wk["spi"]), "res": int(wk["res"]), "spd": int(wk["spd"]),
		},
		"learned_moves": learned_moves,
		"learned_move_ids": learned_move_ids,
		"pending_move_ids": pending_move_ids,
		"can_evolve": not evo_info.is_empty(),
		"evo_target_id": str(evo_info.get("to_id", "")),
	}

func get_pending_evolution(wk: Dictionary) -> Dictionary:
	var sp_id := str(wk.get("species_id", ""))
	var sp: Dictionary = SPECIES_DB.get(sp_id, {})
	if sp.is_empty():
		return {}
	var target_id := str(sp.get("evolves_to", ""))
	var req_lv := int(sp.get("evolve_level", 0))
	if target_id.is_empty() or req_lv <= 0 or not SPECIES_DB.has(target_id):
		return {}
	if int(wk.get("level", 1)) >= req_lv:
		return {
			"from_id": sp_id,
			"from_name": str(sp.get("name", sp_id)),
			"to_id": target_id,
			"to_name": str(SPECIES_DB[target_id].get("name", target_id)),
			"evolve_level": req_lv,
		}
	return {}

func evolve_wildkin(wk: Dictionary) -> Dictionary:
	var info := get_pending_evolution(wk)
	if info.is_empty():
		return {"evolved": false}
	normalize_wildkin(wk)
	var from_id := str(info["from_id"])
	var from_sp: Dictionary = SPECIES_DB[from_id]
	var to_id := str(info["to_id"])
	var to_sp: Dictionary = SPECIES_DB[to_id]
	var old_stats := {
		"hp": int(wk["max_hp"]), "atk": int(wk["atk"]), "def": int(wk["def"]),
		"spi": int(wk["spi"]), "res": int(wk["res"]), "spd": int(wk["spd"]),
	}
	var old_default_name := str(from_sp.get("name", from_id))
	var old_display_name := str(wk.get("name", old_default_name))
	var had_custom_nick := (old_display_name != old_default_name)

	wk["species_id"] = to_id
	if not had_custom_nick:
		wk["name"] = str(to_sp["name"])
	wk["type"] = str(to_sp["type"])

	var st := calc_wildkin_stats(to_id, int(wk["level"]), wk["ivs"], wk["mastery"])
	var hp_gain := maxi(0, int(st["hp"]) - int(wk["max_hp"]))
	wk["max_hp"] = int(st["hp"])
	wk["hp"] = clampi(int(wk["hp"]) + hp_gain, 1, int(st["hp"]))
	wk["atk"] = int(st["atk"])
	wk["def"] = int(st["def"])
	wk["spi"] = int(st["spi"])
	wk["res"] = int(st["res"])
	wk["spd"] = int(st["spd"])

	if starter_species == from_id and not party.is_empty() and party[0] == wk:
		starter_species = to_id

	# Check any signature evolution move unlocked at this evolution level!
	var learned_moves: Array[String] = []
	var learned_move_ids: Array[String] = []
	var pending_move_ids: Array[String] = []
	var cur_moves: Array = wk.get("moves", [])
	var evo_lv := int(info["evolve_level"])
	for entry in to_sp.get("learnset", []):
		if int(entry.get("level", 0)) == evo_lv:
			var mid := str(entry.get("move_id", ""))
			if not MOVES_DB.has(mid) or (mid in pending_move_ids):
				continue
			var already := false
			for ms in cur_moves:
				if str(ms.get("move_id", "")) == mid:
					already = true
					break
			if already:
				continue
			var md: Dictionary = MOVES_DB[mid]
			if cur_moves.size() < 4:
				var mu := int(md.get("max_uses", 30))
				cur_moves.append({"move_id": mid, "uses": mu, "max_uses": mu})
				learned_moves.append(str(md["name"]))
				learned_move_ids.append(mid)
			else:
				pending_move_ids.append(mid)
	wk["moves"] = cur_moves
	save_game()
	state_changed.emit()
	return {
		"evolved": true,
		"from_id": from_id,
		"from_name": old_display_name,
		"to_id": to_id,
		"to_name": str(wk["name"]),
		"new_species_name": str(to_sp["name"]),
		"old_stats": old_stats,
		"new_stats": {
			"hp": int(wk["max_hp"]), "atk": int(wk["atk"]), "def": int(wk["def"]),
			"spi": int(wk["spi"]), "res": int(wk["res"]), "spd": int(wk["spd"]),
		},
		"learned_moves": learned_moves,
		"learned_move_ids": learned_move_ids,
		"pending_move_ids": pending_move_ids,
	}

func can_use_tool(item_id: String) -> Dictionary:
	if item_id.is_empty() or int(inventory.get(item_id, 0)) <= 0:
		return {"ok": false, "skill": "", "req_lvl": 0, "cur_lvl": 0}
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	var req_fish := int(meta.get("min_fishing_level", 0))
	if req_fish > 0:
		var cur_f := int(skills.get("fishing", {}).get("level", 1))
		return {"ok": cur_f >= req_fish, "skill": "Fishing", "req_lvl": req_fish, "cur_lvl": cur_f}
	var req_wc := int(meta.get("min_woodcutting_level", 0))
	if req_wc > 0:
		var cur_w := int(skills.get("woodcutting", {}).get("level", 1))
		return {"ok": cur_w >= req_wc, "skill": "Woodcutting", "req_lvl": req_wc, "cur_lvl": cur_w}
	var req_harv := int(meta.get("min_harvesting_level", 0))
	if req_harv > 0:
		var cur_h := int(skills.get("harvesting", {}).get("level", 1))
		return {"ok": cur_h >= req_harv, "skill": "Harvesting", "req_lvl": req_harv, "cur_lvl": cur_h}
	var req_mine := int(meta.get("min_mining_level", 0))
	if req_mine > 0:
		var cur_m := int(skills.get("mining", {}).get("level", 1))
		return {"ok": cur_m >= req_mine, "skill": "Mining", "req_lvl": req_mine, "cur_lvl": cur_m}
	var req_hunt := int(meta.get("min_hunting_level", 0))
	if req_hunt > 0:
		var cur_hu := int(skills.get("hunting", {}).get("level", 1))
		return {"ok": cur_hu >= req_hunt, "skill": "Hunting", "req_lvl": req_hunt, "cur_lvl": cur_hu}
	return {"ok": true, "skill": "", "req_lvl": 0, "cur_lvl": 0}

func has_any_fishing_rod() -> bool:
	for rod in FISHING_ROD_TIERS:
		if int(inventory.get(str(rod["id"]), 0)) > 0:
			return true
	return false

func get_best_fishing_rod() -> Dictionary:
	var best: Dictionary = {}
	var f_lvl := int(skills.get("fishing", {}).get("level", 1))
	for rod in FISHING_ROD_TIERS:
		if int(inventory.get(str(rod["id"]), 0)) > 0 and f_lvl >= int(rod.get("min_level", 1)):
			if best.is_empty() or int(rod["tier"]) > int(best["tier"]):
				best = rod
	return best

func get_equipped_fishing_rod() -> Dictionary:
	if not active_tool_id.is_empty() and int(inventory.get(active_tool_id, 0)) > 0:
		var f_lvl := int(skills.get("fishing", {}).get("level", 1))
		for rod in FISHING_ROD_TIERS:
			if str(rod["id"]) == active_tool_id and f_lvl >= int(rod.get("min_level", 1)):
				return rod
	return {}

func is_fishing_rod_equipped() -> bool:
	return not get_equipped_fishing_rod().is_empty()

func has_any_woodcutting_axe() -> bool:
	for axe in WOODCUTTING_AXE_TIERS:
		if int(inventory.get(str(axe["id"]), 0)) > 0:
			return true
	return false

func get_best_woodcutting_axe() -> Dictionary:
	var best: Dictionary = {}
	var wc_lvl := int(skills.get("woodcutting", {}).get("level", 1))
	for axe in WOODCUTTING_AXE_TIERS:
		if int(inventory.get(str(axe["id"]), 0)) > 0 and wc_lvl >= int(axe.get("min_level", 1)):
			if best.is_empty() or int(axe["tier"]) > int(best["tier"]):
				best = axe
	return best

func get_equipped_woodcutting_axe() -> Dictionary:
	if not active_tool_id.is_empty() and int(inventory.get(active_tool_id, 0)) > 0:
		var wc_lvl := int(skills.get("woodcutting", {}).get("level", 1))
		for axe in WOODCUTTING_AXE_TIERS:
			if str(axe["id"]) == active_tool_id and wc_lvl >= int(axe.get("min_level", 1)):
				return axe
	return {}

func is_woodcutting_axe_equipped() -> bool:
	return not get_equipped_woodcutting_axe().is_empty()

func has_any_harvesting_sickle() -> bool:
	for s in HARVESTING_SICKLE_TIERS:
		if int(inventory.get(str(s["id"]), 0)) > 0:
			return true
	return false

func get_best_harvesting_sickle() -> Dictionary:
	var best: Dictionary = {}
	var h_lvl := int(skills.get("harvesting", {}).get("level", 1))
	for s in HARVESTING_SICKLE_TIERS:
		if int(inventory.get(str(s["id"]), 0)) > 0 and h_lvl >= int(s.get("min_level", 1)):
			if best.is_empty() or int(s["tier"]) > int(best["tier"]):
				best = s
	return best

func get_equipped_harvesting_sickle() -> Dictionary:
	if not active_tool_id.is_empty() and int(inventory.get(active_tool_id, 0)) > 0:
		var h_lvl := int(skills.get("harvesting", {}).get("level", 1))
		for s in HARVESTING_SICKLE_TIERS:
			if str(s["id"]) == active_tool_id and h_lvl >= int(s.get("min_level", 1)):
				return s
	return {}

func is_harvesting_sickle_equipped() -> bool:
	return not get_equipped_harvesting_sickle().is_empty()

func has_any_mining_pickaxe() -> bool:
	for p in MINING_PICKAXE_TIERS:
		if int(inventory.get(str(p["id"]), 0)) > 0:
			return true
	return false

func get_best_mining_pickaxe() -> Dictionary:
	var best: Dictionary = {}
	var m_lvl := int(skills.get("mining", {}).get("level", 1))
	for p in MINING_PICKAXE_TIERS:
		if int(inventory.get(str(p["id"]), 0)) > 0 and m_lvl >= int(p.get("min_level", 1)):
			if best.is_empty() or int(p["tier"]) > int(best["tier"]):
				best = p
	return best

func get_equipped_mining_pickaxe() -> Dictionary:
	if not active_tool_id.is_empty() and int(inventory.get(active_tool_id, 0)) > 0:
		var m_lvl := int(skills.get("mining", {}).get("level", 1))
		for p in MINING_PICKAXE_TIERS:
			if str(p["id"]) == active_tool_id and m_lvl >= int(p.get("min_level", 1)):
				return p
	return {}

func is_mining_pickaxe_equipped() -> bool:
	return not get_equipped_mining_pickaxe().is_empty()

func has_any_hunting_bow() -> bool:
	for b in HUNTING_BOW_TIERS:
		if int(inventory.get(str(b["id"]), 0)) > 0:
			return true
	return false

func get_best_hunting_bow() -> Dictionary:
	var best: Dictionary = {}
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	for b in HUNTING_BOW_TIERS:
		if int(inventory.get(str(b["id"]), 0)) > 0 and hu_lvl >= int(b.get("min_level", 1)):
			if best.is_empty() or int(b["tier"]) > int(best["tier"]):
				best = b
	return best

func get_equipped_hunting_bow() -> Dictionary:
	if not active_tool_id.is_empty() and int(inventory.get(active_tool_id, 0)) > 0:
		var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
		for b in HUNTING_BOW_TIERS:
			if str(b["id"]) == active_tool_id and hu_lvl >= int(b.get("min_level", 1)):
				return b
	return {}

func is_hunting_bow_equipped() -> bool:
	return not get_equipped_hunting_bow().is_empty()

func get_active_arrow() -> Dictionary:
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	if not active_arrow_id.is_empty() and int(inventory.get(active_arrow_id, 0)) > 0:
		for ar in HUNTING_ARROW_TIERS:
			if str(ar["id"]) == active_arrow_id and hu_lvl >= int(ar.get("min_level", 1)):
				return ar
	# Auto-pick highest usable arrow in bag if none explicitly selected or current ran dry!
	var best: Dictionary = {}
	for ar in HUNTING_ARROW_TIERS:
		if int(inventory.get(str(ar["id"]), 0)) > 0 and hu_lvl >= int(ar.get("min_level", 1)):
			if best.is_empty() or int(ar["tier"]) > int(best["tier"]):
				best = ar
	if not best.is_empty():
		active_arrow_id = str(best["id"])
	return best

func set_active_arrow(arrow_id: String) -> bool:
	var chk := can_use_tool(arrow_id)
	if not bool(chk.get("ok", false)):
		return false
	active_arrow_id = arrow_id
	save_game()
	state_changed.emit()
	return true

func get_tool_kind_for_item(item_id: String) -> String:
	if item_id.is_empty():
		return ""
	for rod in FISHING_ROD_TIERS:
		if str(rod["id"]) == item_id:
			return "fishing_rod"
	for axe in WOODCUTTING_AXE_TIERS:
		if str(axe["id"]) == item_id:
			return "woodcutting_axe"
	for s in HARVESTING_SICKLE_TIERS:
		if str(s["id"]) == item_id:
			return "harvesting_sickle"
	for p in MINING_PICKAXE_TIERS:
		if str(p["id"]) == item_id:
			return "mining_pickaxe"
	for b in HUNTING_BOW_TIERS:
		if str(b["id"]) == item_id:
			return "hunting_bow"
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if str(meta.get("kind", "")) == "tool":
		return str(meta.get("tool_kind", "other_tool"))
	return ""

func get_tool_belt_slot_for_item(item_id: String) -> int:
	match get_tool_kind_for_item(item_id):
		"fishing_rod": return 0
		"woodcutting_axe": return 1
		"harvesting_sickle": return 2
		"other_tool", "mining_pickaxe": return 3
		"hunting_bow": return 4
		_: return -1

func is_tool_on_belt(item_id: String) -> bool:
	if item_id.is_empty() or tool_belt_capacity <= 0:
		return false
	for i in range(mini(tool_belt_capacity, tool_belt.size())):
		if tool_belt[i] == item_id:
			return true
	return false

func _sanitize_tool_belt(auto_fill_defaults: bool = false) -> void:
	tool_belt_capacity = clampi(tool_belt_capacity, 0, TOOL_BELT_SIZE)
	while tool_belt.size() < TOOL_BELT_SIZE:
		tool_belt.append("")
	if tool_belt.size() > TOOL_BELT_SIZE:
		tool_belt.resize(TOOL_BELT_SIZE)
	var seen_tools: Dictionary = {}
	for i in range(TOOL_BELT_SIZE):
		if i >= tool_belt_capacity:
			tool_belt[i] = ""
			continue
		var sid := str(tool_belt[i])
		if not sid.is_empty():
			if seen_tools.has(sid) or int(inventory.get(sid, 0)) <= 0 or not bool(can_use_tool(sid).get("ok", false)):
				tool_belt[i] = ""
			else:
				seen_tools[sid] = true
	if auto_fill_defaults and tool_belt_capacity > 0:
		var best_cands := [
			get_best_fishing_rod(), get_best_woodcutting_axe(), get_best_harvesting_sickle(),
			get_best_mining_pickaxe(), get_best_hunting_bow(),
		]
		for bi in range(mini(tool_belt_capacity, best_cands.size())):
			var bc: Dictionary = best_cands[bi]
			if tool_belt[bi].is_empty() and not bc.is_empty() and not is_tool_on_belt(str(bc["id"])):
				tool_belt[bi] = str(bc["id"])

func swap_tool_belt_slots(from_idx: int, to_idx: int) -> bool:
	_sanitize_tool_belt(false)
	if tool_belt_capacity <= 1:
		return false
	if from_idx < 0 or from_idx >= tool_belt_capacity or to_idx < 0 or to_idx >= tool_belt_capacity or from_idx == to_idx:
		return false
	var tmp: String = tool_belt[from_idx]
	tool_belt[from_idx] = tool_belt[to_idx]
	tool_belt[to_idx] = tmp
	# Slot #1 is the primary quick-draw slot: dragging any tool into Slot #1 (or swapping Slot #1) immediately equips it on your character!
	if from_idx == 0 or to_idx == 0:
		var slot1_id := str(tool_belt[0])
		if not slot1_id.is_empty() and int(inventory.get(slot1_id, 0)) > 0 and bool(can_use_tool(slot1_id).get("ok", false)):
			active_tool_id = slot1_id
		elif slot1_id.is_empty():
			active_tool_id = ""
	save_game()
	state_changed.emit()
	return true

func assign_tool_to_belt(item_id: String, explicit_slot: int = -1) -> int:
	if tool_belt_capacity <= 0:
		toast_requested.emit("You don't have a Tool Belt yet! Buy a 2-Slot Tool Belt from Outfitter Galen in Market Square.")
		return -1
	var chk := can_use_tool(item_id)
	if not bool(chk.get("ok", false)):
		var m_name := str(ITEMS_DB.get(item_id, {}).get("name", item_id))
		toast_requested.emit("Requires %s Level %d to slot %s (currently Lv.%d)!" % [str(chk["skill"]), int(chk["req_lvl"]), m_name, int(chk["cur_lvl"])])
		return -1
	_sanitize_tool_belt(false)
	var slot := explicit_slot
	if slot < 0 or slot >= tool_belt_capacity:
		# Respect custom drag-and-drop placement: if another tool of the same kind is already on the belt, upgrade it in-place!
		var new_kind := get_tool_kind_for_item(item_id)
		for i in range(tool_belt_capacity):
			if not tool_belt[i].is_empty() and get_tool_kind_for_item(tool_belt[i]) == new_kind:
				slot = i
				break
		if slot < 0:
			var pref := get_tool_belt_slot_for_item(item_id)
			if pref >= 0 and pref < tool_belt_capacity and tool_belt[pref].is_empty():
				slot = pref
			else:
				for i in range(tool_belt_capacity):
					if tool_belt[i].is_empty():
						slot = i
						break
			if slot < 0:
				slot = clampi(pref, 0, tool_belt_capacity - 1)
	if slot < 0 or slot >= tool_belt_capacity:
		return -1
	for i in range(tool_belt_capacity):
		if tool_belt[i] == item_id:
			tool_belt[i] = ""
	tool_belt[slot] = item_id
	save_game()
	state_changed.emit()
	return slot

func unassign_tool_from_belt(item_id: String) -> void:
	_sanitize_tool_belt(false)
	for i in range(TOOL_BELT_SIZE):
		if tool_belt[i] == item_id:
			tool_belt[i] = ""
	save_game()
	state_changed.emit()

func activate_tool_belt_slot(slot_idx: int) -> Dictionary:
	_sanitize_tool_belt(false)
	if slot_idx < 0 or slot_idx >= tool_belt_capacity:
		return {"ok": false, "empty": true, "equipped": false, "item_id": ""}
	var sid := str(tool_belt[slot_idx])
	if sid.is_empty():
		return {"ok": false, "empty": true, "equipped": false, "item_id": ""}
	var now_on := toggle_active_tool(sid)
	return {"ok": true, "empty": false, "equipped": now_on, "item_id": sid}

func get_belt_tool_for_kind(kind: String) -> String:
	_sanitize_tool_belt(false)
	if tool_belt_capacity <= 0:
		return ""
	# Scan ALL unlocked Tool Belt slots (0..tool_belt_capacity-1) so drag-and-drop reordered tools always auto-equip cleanly!
	for i in range(mini(tool_belt_capacity, tool_belt.size())):
		var sid := str(tool_belt[i])
		if sid.is_empty() or int(inventory.get(sid, 0)) <= 0:
			continue
		if get_tool_kind_for_item(sid) != kind:
			continue
		if not bool(can_use_tool(sid).get("ok", false)):
			continue
		return sid
	return ""

func has_equipped_or_belt_tool(kind: String) -> bool:
	if get_active_tool_kind() == kind and not active_tool_id.is_empty():
		return true
	return not get_belt_tool_for_kind(kind).is_empty()

func auto_equip_belt_tool_for_kind(kind: String) -> String:
	if get_active_tool_kind() == kind and not active_tool_id.is_empty():
		return active_tool_id
	var belt_id := get_belt_tool_for_kind(kind)
	if belt_id.is_empty():
		return ""
	if active_tool_id != belt_id:
		active_tool_id = belt_id
		save_game()
		state_changed.emit()
	return belt_id

# ==============================================================================
# RUNESCAPE-STYLE GATHERING ROLL FORMULAS (Level 1-99 x Node Tier x Tool Tier)
# ==============================================================================
func get_woodcutting_swing_duration(axe: Dictionary) -> float:
	var spd := maxf(1.0, float(axe.get("chop_speed", 1.0))) * (1.10 if is_wearing_skill_cape("woodcutting") else 1.0)
	return clampf(1.56 / sqrt(spd), 0.94, 1.56)

func get_woodcutting_success_chance(wc_lvl: int, axe: Dictionary, tree_def: Dictionary) -> float:
	var lvl_t := clampf(float(clampi(wc_lvl, 1, 99) - 1) / 98.0, 0.0, 1.0)
	var low_c := float(tree_def.get("low_chance", 0.34))
	var high_c := float(tree_def.get("high_chance", 0.78))
	var base := lerpf(low_c, high_c, lvl_t)
	var tier := clampi(int(axe.get("tier", 1)), 1, 20)
	var tool_mult := 1.0 + float(tier - 1) / 19.0 * 0.65
	return clampf(base * tool_mult, 0.08, 0.96)

func get_woodcutting_double_chance(wc_lvl: int, axe: Dictionary, tree_req_lvl: int = 1) -> float:
	if wc_lvl < 25:
		return 0.0
	var lvl_t := clampf(float(clampi(wc_lvl, 25, 99) - 25) / 74.0, 0.0, 1.0)
	var tool_t := clampf(float(clampi(int(axe.get("tier", 1)), 1, 20) - 1) / 19.0, 0.0, 1.0)
	var base_common := lerpf(0.01, 0.075, lvl_t) + tool_t * 0.025
	var rarity_mult := lerpf(1.0, 0.40, clampf(float(maxi(1, tree_req_lvl) - 1) / 75.0, 0.0, 1.0))
	var cape_b := 0.05 if is_wearing_skill_cape("woodcutting") else 0.0
	return clampf(base_common * rarity_mult + cape_b, 0.0, 0.15)

func get_woodcutting_cache_chance(wc_lvl: int, axe: Dictionary) -> float:
	var lvl_t := clampf(float(clampi(wc_lvl, 1, 99) - 1) / 98.0, 0.0, 1.0)
	return clampf(0.035 + float(axe.get("cache_bonus", 0.0)) + lvl_t * 0.030, 0.035, 0.22)

func get_harvesting_swing_duration(sickle: Dictionary) -> float:
	var spd := maxf(1.0, float(sickle.get("harvest_speed", 1.0))) * (1.10 if is_wearing_skill_cape("harvesting") else 1.0)
	return clampf(1.52 / sqrt(spd), 0.90, 1.52)

func get_harvesting_success_chance(h_lvl: int, sickle: Dictionary, node_def: Dictionary) -> float:
	var lvl_t := clampf(float(clampi(h_lvl, 1, 99) - 1) / 98.0, 0.0, 1.0)
	var low_c := float(node_def.get("low_chance", 0.36))
	var high_c := float(node_def.get("high_chance", 0.80))
	var base := lerpf(low_c, high_c, lvl_t)
	var tier := clampi(int(sickle.get("tier", 1)), 1, 20)
	var tool_mult := 1.0 + float(tier - 1) / 19.0 * 0.65
	return clampf(base * tool_mult, 0.08, 0.96)

func get_harvesting_double_chance(h_lvl: int, sickle: Dictionary, node_req_lvl: int = 1) -> float:
	if h_lvl < 25:
		return 0.0
	var lvl_t := clampf(float(clampi(h_lvl, 25, 99) - 25) / 74.0, 0.0, 1.0)
	var tool_t := clampf(float(clampi(int(sickle.get("tier", 1)), 1, 20) - 1) / 19.0, 0.0, 1.0)
	var base_common := lerpf(0.01, 0.075, lvl_t) + tool_t * 0.025
	var rarity_mult := lerpf(1.0, 0.40, clampf(float(maxi(1, node_req_lvl) - 1) / 75.0, 0.0, 1.0))
	var cape_b := 0.06 if is_wearing_skill_cape("harvesting") else 0.0
	return clampf(base_common * rarity_mult + cape_b, 0.0, 0.16)

func get_harvesting_rare_chance(h_lvl: int, sickle: Dictionary) -> float:
	var lvl_t := clampf(float(clampi(h_lvl, 1, 99) - 1) / 98.0, 0.0, 1.0)
	return clampf(0.035 + float(sickle.get("rare_bonus", 0.0)) + lvl_t * 0.030, 0.035, 0.22)

func roll_hollow_log_bug_drop(h_lvl: int, sickle: Dictionary) -> String:
	# Harvesting Lv.5+ Mossy Hollow Log foraging table:
	# Lv.5: 50% River Worms, 35% Meadow Crickets, 15% Honeyed Grubs
	# Scales smoothly with Harvesting level + Sickle rare_bonus up to ~25% Worms, ~38% Crickets, ~37% Grubs!
	var lvl_t := clampf(float(maxi(0, h_lvl - 5)) / 40.0, 0.0, 1.0)
	var rare_b := float(sickle.get("rare_bonus", 0.0))
	var grub_c := clampf(0.15 + lvl_t * 0.18 + rare_b * 0.55, 0.15, 0.42)
	var cricket_c := clampf(0.35 + lvl_t * 0.03, 0.32, 0.40)
	var r := randf()
	if r < grub_c:
		return "honey_grub"
	if r < grub_c + cricket_c:
		return "cricket_hopper"
	return "river_worm"

func get_mining_swing_duration(pickaxe: Dictionary) -> float:
	var spd := maxf(1.0, float(pickaxe.get("mine_speed", 1.0))) * (1.10 if is_wearing_skill_cape("mining") else 1.0)
	return clampf(1.56 / sqrt(spd), 0.94, 1.56)

func get_mining_success_chance(m_lvl: int, pickaxe: Dictionary, ore_def: Dictionary) -> float:
	var lvl_t := clampf(float(clampi(m_lvl, 1, 99) - 1) / 98.0, 0.0, 1.0)
	var low_c := float(ore_def.get("low_chance", 0.36))
	var high_c := float(ore_def.get("high_chance", 0.80))
	var base := lerpf(low_c, high_c, lvl_t)
	var tier := clampi(int(pickaxe.get("tier", 1)), 1, 20)
	var tool_mult := 1.0 + float(tier - 1) / 19.0 * 0.65
	return clampf(base * tool_mult, 0.08, 0.96)

func get_mining_double_chance(m_lvl: int, pickaxe: Dictionary, ore_req_lvl: int = 1) -> float:
	if m_lvl < 25:
		return 0.0
	var lvl_t := clampf(float(clampi(m_lvl, 25, 99) - 25) / 74.0, 0.0, 1.0)
	var tool_t := clampf(float(clampi(int(pickaxe.get("tier", 1)), 1, 20) - 1) / 19.0, 0.0, 1.0)
	var base_common := lerpf(0.01, 0.075, lvl_t) + tool_t * 0.025
	var rarity_mult := lerpf(1.0, 0.40, clampf(float(maxi(1, ore_req_lvl) - 1) / 75.0, 0.0, 1.0))
	return clampf(base_common * rarity_mult, 0.0, 0.10)

func get_mining_gem_chance(m_lvl: int, pickaxe: Dictionary) -> float:
	var lvl_t := clampf(float(clampi(m_lvl, 1, 99) - 1) / 98.0, 0.0, 1.0)
	var cape_b := 0.05 if is_wearing_skill_cape("mining") else 0.0
	return clampf(0.035 + float(pickaxe.get("gem_bonus", 0.0)) + lvl_t * 0.030 + cape_b, 0.035, 0.27)

func get_active_tool_kind() -> String:
	if active_tool_id.is_empty() or int(inventory.get(active_tool_id, 0)) <= 0:
		return ""
	if not bool(can_use_tool(active_tool_id).get("ok", false)):
		return ""
	return get_tool_kind_for_item(active_tool_id)

func toggle_active_tool(item_id: String) -> bool:
	if item_id.is_empty() or int(inventory.get(item_id, 0)) <= 0:
		active_tool_id = ""
		save_game()
		state_changed.emit()
		return false
	if active_tool_id == item_id:
		active_tool_id = ""
		save_game()
		state_changed.emit()
		return false
	var chk := can_use_tool(item_id)
	if not bool(chk.get("ok", false)):
		var m_name := str(ITEMS_DB.get(item_id, {}).get("name", item_id))
		toast_requested.emit("Requires %s Level %d to equip %s (currently Lv.%d)!" % [str(chk["skill"]), int(chk["req_lvl"]), m_name, int(chk["cur_lvl"])])
		return false
	active_tool_id = item_id
	_sanitize_tool_belt(false)
	if tool_belt_capacity > 0 and not is_tool_on_belt(item_id):
		var b_slot := get_tool_belt_slot_for_item(item_id)
		if b_slot >= 0 and b_slot < tool_belt_capacity and tool_belt[b_slot].is_empty():
			tool_belt[b_slot] = item_id
	save_game()
	state_changed.emit()
	return true

func get_fish_sell_price(species_id: String, weight_lb: float, is_trophy: bool) -> int:
	var def: Dictionary = FISH_SPECIES_DB.get(species_id, {})
	if def.is_empty():
		return 2
	var ratio := weight_lb / maxf(0.1, float(def["typ_lb"]))
	var scaled := float(def["base_gold"]) * pow(maxf(0.45, ratio), 0.85)
	var trophy_mult := 1.0
	if is_trophy:
		var trophy_w := float(def["trophy_lb"])
		var max_w := float(def["max_lb"])
		var trophy_span := clampf((weight_lb - trophy_w) / maxf(0.05, max_w - trophy_w), 0.0, 1.0)
		trophy_mult = lerpf(2.15, 2.75, trophy_span)
	return maxi(1, int(round(scaled * trophy_mult)))

func get_trophy_fish_chance(fishing_lvl: int, rod_data: Dictionary = {}, bait_id: String = "none") -> float:
	if bait_id == "none":
		return 0.005 # Bare hook accidental snag: virtually never yields a Trophy — use real bait!
	# Authentic Lv. 1-99 + 20-Rod + 10-Bait Trophy Curve:
	# Rare & meaningful for rookies (~1.9%-2.6% at Lv.1 Reed Rod), scaling cleanly up to 35.4% for Lv.99 Solara Apex + Spoon!
	var lvl_norm := clampf(float(maxi(1, fishing_lvl) - 1) / 98.0, 0.0, 1.0)
	var lvl_bonus := 0.070 * pow(lvl_norm, 0.88)
	var rod_bonus := float(rod_data.get("trophy_bonus", 0.0))
	var b_def: Dictionary = FISHING_BAIT_DEFS.get(bait_id, FISHING_BAIT_DEFS["none"])
	var bait_bonus := float(b_def.get("trophy_bonus", 0.0))
	var food_bonus := get_food_buff_bonus("fishing") * 0.50
	var cape_bonus := 0.12 if is_wearing_skill_cape("fishing") else 0.0
	return clampf(0.014 + lvl_bonus + rod_bonus + bait_bonus + food_bonus + cape_bonus, 0.014, 0.56)

func get_high_tier_fish_boost(habitat: String, fishing_lvl: int, rod_data: Dictionary = {}, bait_id: String = "none") -> float:
	if bait_id == "none":
		return 0.0 # Bare hook snag gets zero high-tier boost — real bait is needed to target higher species!
	var rod_boost := float(rod_data.get("high_tier_boost", 0.0))
	var b_def: Dictionary = FISHING_BAIT_DEFS.get(bait_id, FISHING_BAIT_DEFS["none"])
	var bait_boost := float(b_def.get("high_tier_boost", 0.0))
	var b_habs: Array = b_def.get("habitats", [])
	if habitat in b_habs:
		bait_boost *= 1.35
	var lvl_mastery := clampf(float(maxi(1, fishing_lvl) - 1) / 98.0, 0.0, 1.0) * 0.85
	return rod_boost + bait_boost + lvl_mastery

func roll_caught_fish(habitat: String, fishing_lvl: int, rod_data: Dictionary = {}, bait_id: String = "none") -> Dictionary:
	var eff_hab := habitat.to_lower()
	if eff_hab.is_empty():
		eff_hab = "river"
	var pool: Array[Dictionary] = []
	for sp_id in FISH_SPECIES_DB.keys():
		var def: Dictionary = FISH_SPECIES_DB[sp_id]
		var habs: Array = def.get("habitats", ["river"])
		if eff_hab in habs and int(def["min_level"]) <= maxi(1, fishing_lvl):
			pool.append(def)
	if pool.is_empty():
		pool.append(FISH_SPECIES_DB["sunmeadow_minnow"])

	# Mystery Pool: Lower-level fish ALWAYS remain possible, while Fishing Rod (primary), Bait high-tier boost + habitat synergy,
	# and Bait favorite-species affinity all stack cleanly without saturating!
	var total_boost := get_high_tier_fish_boost(eff_hab, fishing_lvl, rod_data, bait_id)
	var b_def: Dictionary = FISHING_BAIT_DEFS.get(bait_id, FISHING_BAIT_DEFS["none"])
	var fav_species: Array = b_def.get("fav_species", [])
	var fav_mult: float = float(b_def.get("fav_mult", 1.0))
	var low_trim_floor := 1.0 / (1.0 + total_boost * 0.22)
	var total_w := 0.0
	var weights: Array[float] = []
	for f in pool:
		var min_lvl := float(int(f["min_level"]))
		var tier_factor := clampf(min_lvl / 85.0, 0.0, 1.0)
		var high_mult := 1.0 + total_boost * pow(tier_factor, 1.15)
		var low_trim := lerpf(1.0, low_trim_floor, 1.0 - tier_factor)
		var sp_affinity := fav_mult if (str(f["id"]) in fav_species) else 1.0
		var w := float(f["weight"]) * high_mult * low_trim * sp_affinity
		weights.append(w)
		total_w += w

	var r := randf() * total_w
	var picked: Dictionary = pool[0]
	for i in range(pool.size()):
		r -= weights[i]
		if r <= 0.0:
			picked = pool[i]
			break

	var min_w := float(picked["min_lb"])
	var max_w := float(picked["max_lb"])
	var trophy_w := float(picked["trophy_lb"])
	var rod_tier := clampi(int(rod_data.get("tier", 1)), 1, 20)
	var rod_norm := float(rod_tier - 1) / 19.0
	var trophy_chance := get_trophy_fish_chance(fishing_lvl, rod_data, bait_id)
	var is_trophy := randf() < trophy_chance
	var raw_w := 0.0
	var size_t := 0.5
	if is_trophy:
		# True Trophy lunker: guaranteed >= trophy_lb up to record max_lb!
		var master_bias := clampf(float(maxi(1, fishing_lvl) - 1) / 98.0 * 0.22 + rod_norm * 0.20, 0.0, 0.42)
		var tr := clampf(pow(randf(), 1.38 - master_bias), 0.0, 1.0)
		raw_w = lerpf(trophy_w, max_w, tr)
		size_t = clampf((raw_w - min_w) / maxf(0.01, max_w - min_w), 0.72, 1.0)
	else:
		# Normal catch bell curve strictly below trophy threshold so trophy odds stay 100% honest!
		var norm_cap := maxf(min_w + 0.02, trophy_w * 0.96)
		var u := (randf() + randf() + randf()) / 3.0
		var lvl_nudge := clampf(float(maxi(1, fishing_lvl) - 1) / 98.0 * 0.14 + rod_norm * 0.12, 0.0, 0.26)
		var nu := clampf(pow(u, 1.18) + lvl_nudge, 0.0, 0.98)
		raw_w = lerpf(min_w, norm_cap, nu)
		size_t = clampf((raw_w - min_w) / maxf(0.01, max_w - min_w), 0.0, 0.74)

	var weight_lb := snappedf(raw_w, 0.01 if raw_w < 2.0 else 0.1)
	if is_trophy and weight_lb < trophy_w:
		weight_lb = trophy_w
	elif not is_trophy and weight_lb >= trophy_w:
		weight_lb = maxf(min_w, snappedf(trophy_w - (0.01 if trophy_w < 2.0 else 0.1), 0.01 if trophy_w < 2.0 else 0.1))
	var len_t := clampf(pow(size_t, 0.78) + randf_range(-0.03, 0.03), 0.0, 1.0)
	var length_in := snappedf(lerpf(float(picked["min_in"]), float(picked["max_in"]), len_t), 0.1)
	var base_xp := int(picked.get("xp", 12))
	var trophy_xp := int(round(float(base_xp) * 0.55)) if is_trophy else 0
	return {
		"species_id": str(picked["id"]),
		"name": str(picked["name"]),
		"rarity": str(picked["rarity"]),
		"min_level": int(picked["min_level"]),
		"habitat": eff_hab,
		"xp": base_xp + trophy_xp,
		"weight_lb": weight_lb,
		"length_in": length_in,
		"is_trophy": is_trophy,
		"sell_gold": get_fish_sell_price(str(picked["id"]), weight_lb, is_trophy),
	}

func get_daily_tackle_fish_stock(shop_key: String = "sunmeadow_tackle") -> Array[Dictionary]:
	# Deterministic real-world calendar-day rotating fresh catch (refreshes every day!)
	var dt := Time.get_date_dict_from_system()
	var day_key := "%04d-%02d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1))]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s::%s" % [shop_key, day_key])

	var commons: Array[String] = ["sunmeadow_minnow", "brook_perch", "silver_trout"]
	var mid_tier: Array[String] = ["largemouth_bass", "golden_carp", "river_pike"]
	var specials: Array[String] = ["channel_catfish", "crimson_salmon", "tidewater_snapper", "river_pike", "golden_carp"]

	var chosen: Array[String] = []
	# 2 common/fresh daily fish + 1 mid-tier fish + 1 rotating market special
	var c_pool := commons.duplicate()
	for _i in range(2):
		var ci := rng.randi_range(0, c_pool.size() - 1)
		chosen.append(c_pool[ci])
		c_pool.remove_at(ci)
	var m_pick := mid_tier[rng.randi_range(0, mid_tier.size() - 1)]
	if not (m_pick in chosen):
		chosen.append(m_pick)
	for _tries in range(6):
		var s_pick := specials[rng.randi_range(0, specials.size() - 1)]
		if not (s_pick in chosen):
			chosen.append(s_pick)
			break

	var bought_map: Dictionary = {}
	if typeof(flags.get("tackle_daily_bought", null)) == TYPE_DICTIONARY:
		bought_map = flags["tackle_daily_bought"]

	var out: Array[Dictionary] = []
	for idx in range(chosen.size()):
		var sp_id := chosen[idx]
		var def: Dictionary = FISH_SPECIES_DB[sp_id]
		var typ_w := float(def["typ_lb"])
		var min_w := float(def["min_lb"])
		var trophy_w := float(def["trophy_lb"])
		var wt := clampf(typ_w * rng.randf_range(0.82, 1.24), min_w, trophy_w * 0.92)
		wt = snappedf(wt, 0.01 if wt < 2.0 else 0.1)
		var size_t := clampf((wt - min_w) / maxf(0.01, float(def["max_lb"]) - min_w), 0.15, 0.72)
		var len_in := snappedf(lerpf(float(def["min_in"]), float(def["max_in"]), size_t), 0.1)
		var sell_val := get_fish_sell_price(sp_id, wt, false)
		var buy_price := maxi(sell_val + 3, int(round(float(sell_val) * 2.25)))
		var max_stock := rng.randi_range(3, 6) if idx < 2 else rng.randi_range(2, 4)
		var slot_id := "%s_%s_%s" % [shop_key, day_key, sp_id]
		var bought_cnt := int(bought_map.get(slot_id, 0))
		out.append({
			"slot_id": slot_id,
			"day_key": day_key,
			"species_id": sp_id,
			"name": str(def["name"]),
			"rarity": str(def["rarity"]),
			"weight_lb": wt,
			"length_in": len_in,
			"price": buy_price,
			"sell_gold": sell_val,
			"max_stock": max_stock,
			"remaining": maxi(0, max_stock - bought_cnt),
		})
	return out

func buy_daily_tackle_fish(slot: Dictionary) -> Dictionary:
	var rem := int(slot.get("remaining", 0))
	var price := int(slot.get("price", 10))
	if rem <= 0:
		return {"ok": false, "reason": "Sold out for today — fresh catch arrives tomorrow!"}
	if gold < price:
		return {"ok": false, "reason": "Not enough Gold!"}
	gold -= price
	if typeof(flags.get("tackle_daily_bought", null)) != TYPE_DICTIONARY:
		flags["tackle_daily_bought"] = {}
	var bmap: Dictionary = flags["tackle_daily_bought"]
	var slot_id := str(slot["slot_id"])
	bmap[slot_id] = int(bmap.get(slot_id, 0)) + 1
	flags["tackle_daily_bought"] = bmap
	var fish_entry := {
		"species_id": str(slot["species_id"]),
		"name": str(slot["name"]),
		"rarity": str(slot["rarity"]),
		"weight_lb": float(slot["weight_lb"]),
		"length_in": float(slot["length_in"]),
		"is_trophy": false,
		"sell_gold": int(slot["sell_gold"]),
	}
	add_caught_fish(fish_entry, false)
	save_game()
	state_changed.emit()
	return {"ok": true, "fish": fish_entry, "price": price}

func _sync_fish_inventory_counts() -> void:
	var counts: Dictionary = {}
	for f in caught_fish:
		var sid := str(f.get("species_id", ""))
		if not sid.is_empty():
			counts[sid] = int(counts.get(sid, 0)) + 1
	for sp_id in FISH_SPECIES_DB.keys():
		var c := int(counts.get(sp_id, 0))
		if c > 0:
			inventory[sp_id] = c
		elif inventory.has(sp_id):
			inventory.erase(sp_id)

func add_caught_fish(catch_res: Dictionary, record_as_caught: bool = true) -> Dictionary:
	var sp_id := str(catch_res.get("species_id", "sunmeadow_minnow"))
	var wt_lb := float(catch_res.get("weight_lb", 0.25))
	var len_in := float(catch_res.get("length_in", 4.0))
	var is_trophy := bool(catch_res.get("is_trophy", false))
	var sell_g := int(catch_res.get("sell_gold", get_fish_sell_price(sp_id, wt_lb, is_trophy)))
	var sp_name := str(catch_res.get("name", ITEMS_DB.get(sp_id, {}).get("name", sp_id)))
	_fish_uid_seq += 1
	var uid := "f_%d_%d" % [int(Time.get_unix_time_from_system()), _fish_uid_seq]
	var entry := {
		"uid": uid,
		"species_id": sp_id,
		"name": sp_name,
		"weight_lb": wt_lb,
		"length_in": len_in,
		"is_trophy": is_trophy,
		"sell_gold": sell_g,
	}
	caught_fish.append(entry)
	_sync_fish_inventory_counts()
	mark_item_recent(sp_id)

	var rec: Dictionary = fish_records.get(sp_id, {"max_lb": 0.0, "max_in": 0.0, "caught_count": 0, "trophy_count": 0})
	var is_new_record := false
	if record_as_caught:
		var prev_max := float(rec.get("max_lb", 0.0))
		is_new_record = (prev_max > 0.0 and wt_lb > prev_max)
		rec["max_lb"] = maxf(prev_max, wt_lb)
		rec["max_in"] = maxf(float(rec.get("max_in", 0.0)), len_in)
		rec["caught_count"] = int(rec.get("caught_count", 0)) + 1
		if is_trophy:
			rec["trophy_count"] = int(rec.get("trophy_count", 0)) + 1
		fish_records[sp_id] = rec
	state_changed.emit()
	return {"entry": entry, "is_new_record": is_new_record, "record": rec}

func _backfill_legacy_fish_if_needed() -> void:
	# Convert any legacy count-only fish in inventory into realistic individual caught_fish records cleanly!
	var existing_counts: Dictionary = {}
	for f in caught_fish:
		var sid := str(f.get("species_id", ""))
		existing_counts[sid] = int(existing_counts.get(sid, 0)) + 1
	var added_any := false
	for sp_id in FISH_SPECIES_DB.keys():
		var inv_q := int(inventory.get(sp_id, 0))
		var have_q := int(existing_counts.get(sp_id, 0))
		if inv_q > have_q:
			var def: Dictionary = FISH_SPECIES_DB[sp_id]
			var min_w := float(def["min_lb"])
			var typ_w := float(def["typ_lb"])
			var trophy_w := float(def["trophy_lb"])
			var min_in := float(def["min_in"])
			var max_in := float(def["max_in"])
			for i in range(inv_q - have_q):
				var frac := clampf(0.32 + float(i % 5) * 0.12, 0.25, 0.85)
				var raw_w := lerpf(min_w, minf(trophy_w * 0.92, typ_w * 1.38), frac)
				var wt_lb := snappedf(raw_w, 0.01 if raw_w < 2.0 else 0.1)
				var len_in := snappedf(lerpf(min_in, max_in * 0.78, frac), 0.1)
				var sell_g := get_fish_sell_price(sp_id, wt_lb, false)
				_fish_uid_seq += 1
				caught_fish.append({
					"uid": "legacy_%s_%d" % [sp_id, _fish_uid_seq],
					"species_id": sp_id,
					"name": str(def["name"]),
					"weight_lb": wt_lb,
					"length_in": len_in,
					"is_trophy": false,
					"sell_gold": sell_g,
				})
				var rec: Dictionary = fish_records.get(sp_id, {"max_lb": 0.0, "max_in": 0.0, "caught_count": 0, "trophy_count": 0})
				rec["max_lb"] = maxf(float(rec.get("max_lb", 0.0)), wt_lb)
				rec["max_in"] = maxf(float(rec.get("max_in", 0.0)), len_in)
				rec["caught_count"] = maxi(int(rec.get("caught_count", 0)), inv_q)
				fish_records[sp_id] = rec
				added_any = true
	if added_any or not caught_fish.is_empty():
		_sync_fish_inventory_counts()

func get_fish_by_species(species_id: String, trophies_only: bool = false, regular_only: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in caught_fish:
		if str(f.get("species_id", "")) != species_id:
			continue
		var is_t := bool(f.get("is_trophy", false))
		if trophies_only and not is_t:
			continue
		if regular_only and is_t:
			continue
		out.append(f)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("weight_lb", 0.0)) > float(b.get("weight_lb", 0.0))
	)
	return out

func get_all_trophy_fish() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f in caught_fish:
		if bool(f.get("is_trophy", false)):
			out.append(f)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("sell_gold", 0)) > int(b.get("sell_gold", 0))
	)
	return out

func get_regular_fish_summary() -> Dictionary:
	var count := 0
	var total_gold := 0
	for f in caught_fish:
		if not bool(f.get("is_trophy", false)):
			count += 1
			total_gold += int(f.get("sell_gold", 0))
	return {"count": count, "gold": total_gold}

# ==============================================================================
# COOKING ENGINE (TROPHY-SAFE FISH CONSUMPTION, OSRS BURN/MASTERY & LIVE FOOD BUFFS!)
# ==============================================================================
func get_cooking_recipe(recipe_id: String) -> Dictionary:
	for r in COOKING_RECIPES:
		if str(r["id"]) == recipe_id:
			return r
	return {}

func get_available_ingredient_count(item_id: String) -> int:
	# Strictly protect ★ Trophy catches — only regular non-trophy fish count as cooking ingredients!
	if FISH_SPECIES_DB.has(item_id):
		return get_fish_by_species(item_id, false, true).size()
	return int(inventory.get(item_id, 0))

func get_max_cookable_count(recipe_id: String) -> int:
	var rec := get_cooking_recipe(recipe_id)
	if rec.is_empty():
		return 0
	var ings: Dictionary = rec.get("ingredients", {})
	if ings.is_empty():
		return 0
	var max_n := 999999
	for ing_id in ings.keys():
		var need := maxi(1, int(ings[ing_id]))
		var have := get_available_ingredient_count(str(ing_id))
		max_n = mini(max_n, have / need)
	return maxi(0, max_n)

func get_cooking_success_chance(recipe_id: String, station_bonus: float = 0.0, fuel_bonus: float = 0.0) -> float:
	var rec := get_cooking_recipe(recipe_id)
	if rec.is_empty():
		return 0.0
	var cook_lvl := int(skills.get("cooking", {}).get("level", 1))
	var min_lvl := int(rec.get("min_level", 1))
	var no_burn := int(rec.get("no_burn_level", min_lvl + 18))
	if cook_lvl < min_lvl:
		return 0.0
	var span := maxf(1.0, float(no_burn - min_lvl))
	var t := clampf(float(cook_lvl - min_lvl) / span, 0.0, 1.0)
	# Authentic OSRS feel: ~62% success right at unlock level -> 100% Zero-Burn mastery at no_burn_level!
	# Wearing Grandma Maren's Lv.99 Grand Hearthmaster's Cape guarantees 0% burn rate on EVERY dish!
	if is_wearing_skill_cape("cooking"):
		return 1.00
	var base_odds := lerpf(0.62, 1.00, t)
	return clampf(base_odds + station_bonus + fuel_bonus, 0.55, 1.00)

func get_cooking_double_chance(recipe_req_lvl: int = 1, at_maren_stove: bool = false) -> float:
	var cook_lvl := int(skills.get("cooking", {}).get("level", 1))
	var stove_bonus := 0.015 if at_maren_stove else 0.0
	if cook_lvl < 25:
		return stove_bonus
	var norm := clampf(float(clampi(cook_lvl, 25, 99) - 25) / 74.0, 0.0, 1.0)
	var base_c := lerpf(0.01, 0.08, norm)
	var rarity_mult := lerpf(1.0, 0.625, clampf(float(maxi(1, recipe_req_lvl) - 1) / 75.0, 0.0, 1.0))
	return clampf(base_c * rarity_mult + stove_bonus, 0.0, 0.095)

func get_kindling_burn_mult() -> float:
	var k_lvl := int(skills.get("kindling", {}).get("level", 1))
	var norm := clampf(float(maxi(1, k_lvl) - 1) / 98.0, 0.0, 1.0)
	var cape_m := 0.25 if is_wearing_skill_cape("kindling") else 0.0
	return 1.0 + norm * 0.50 + get_firestriker_burn_bonus() + cape_m

func get_kindling_cook_bonus() -> float:
	var k_lvl := int(skills.get("kindling", {}).get("level", 1))
	var norm := clampf(float(maxi(1, k_lvl) - 1) / 98.0, 0.0, 1.0)
	return norm * 0.05 + get_firestriker_cook_bonus()

func _consume_regular_fish_for_cooking(species_id: String, qty: int) -> bool:
	var regs := get_fish_by_species(species_id, false, true)
	if regs.size() < qty:
		return false
	# Consume lightest regular fish first (keep biggest & all ★ Trophies safe!)
	for _i in range(qty):
		var victim: Dictionary = regs.pop_back()
		var uid := str(victim.get("uid", ""))
		for k in range(caught_fish.size() - 1, -1, -1):
			if str(caught_fish[k].get("uid", "")) == uid:
				caught_fish.remove_at(k)
				break
	_sync_fish_inventory_counts()
	return true

func execute_cook_attempt(recipe_id: String, station_bonus: float = 0.0, fuel_bonus: float = 0.0) -> Dictionary:
	var rec := get_cooking_recipe(recipe_id)
	if rec.is_empty():
		return {"ok": false, "reason": "Unknown recipe."}
	var cook_lvl := int(skills.get("cooking", {}).get("level", 1))
	var min_lvl := int(rec.get("min_level", 1))
	if cook_lvl < min_lvl:
		return {"ok": false, "reason": "Requires Cooking Lv.%d!" % min_lvl}
	if get_max_cookable_count(recipe_id) <= 0:
		return {"ok": false, "reason": "Out of ingredients!"}

	var ings: Dictionary = rec.get("ingredients", {})
	for ing_id in ings.keys():
		var need := int(ings[ing_id])
		if FISH_SPECIES_DB.has(str(ing_id)):
			if not _consume_regular_fish_for_cooking(str(ing_id), need):
				return {"ok": false, "reason": "Not enough regular fish!"}
		else:
			if not consume_item(str(ing_id), need):
				return {"ok": false, "reason": "Not enough ingredients!"}
			if str(ing_id) == "water_bucket":
				add_item("wooden_bucket", need)

	var is_maren_trial := (int(flags.get("maren_cook_stage", 0)) == 1 and recipe_id == "cooked_minnow_skewer")
	var odds := 1.0 if is_maren_trial else get_cooking_success_chance(recipe_id, station_bonus, fuel_bonus)
	if randf() <= odds:
		var is_maren_stove := (station_bonus >= 0.08)
		var qty := 2 if (not is_maren_trial and randf() < get_cooking_double_chance(min_lvl, is_maren_stove)) else 1
		add_item(recipe_id, qty)
		if is_maren_trial:
			flags["maren_cook_stage"] = 2
			save_game()
			state_changed.emit()
		var xp_gain := int(rec.get("xp", 25)) * qty
		add_skill_xp("cooking", xp_gain, recipe_id, qty)
		return {"ok": true, "burned": false, "item_id": recipe_id, "name": str(rec["name"]), "qty": qty, "xp": xp_gain}
	else:
		add_item("burnt_dish", 1)
		var pity_xp := maxi(4, int(round(float(rec.get("xp", 25)) * 0.15)))
		add_skill_xp("cooking", pity_xp, "burnt_dish", 1)
		return {"ok": true, "burned": true, "item_id": "burnt_dish", "name": str(rec["name"]), "qty": 1, "xp": pity_xp}

func get_active_food_buff_remaining_s() -> float:
	if active_food_buff.is_empty():
		return 0.0
	if not active_food_buff.has("remaining_s"):
		var leg_rem := maxf(0.0, float(active_food_buff.get("expires_at_unix", 0.0)) - Time.get_unix_time_from_system())
		active_food_buff["remaining_s"] = leg_rem
		active_food_buff.erase("expires_at_unix")
	var rem := float(active_food_buff.get("remaining_s", 0.0))
	if rem <= 0.0:
		active_food_buff.clear()
		return 0.0
	return rem

func get_active_drink_buff_remaining_s() -> float:
	if active_drink_buff.is_empty():
		return 0.0
	var rem := float(active_drink_buff.get("remaining_s", 0.0))
	if rem <= 0.0:
		active_drink_buff.clear()
		return 0.0
	return rem

func get_active_alchemy_buff_remaining_s() -> float:
	if active_alchemy_buff.is_empty():
		return 0.0
	var rem := float(active_alchemy_buff.get("remaining_s", 0.0))
	if rem <= 0.0:
		active_alchemy_buff.clear()
		return 0.0
	return rem

func get_drink_buff_bonus(buff_key: String) -> float:
	if get_active_drink_buff_remaining_s() <= 0.0:
		return 0.0
	var btype := str(active_drink_buff.get("buff_type", ""))
	var bval := float(active_drink_buff.get("buff_val", 0.0))
	if btype == "harvest_battle":
		if buff_key == "harvesting": return bval
		if buff_key == "battle_xp": return 0.10
		return 0.0
	if (buff_key == "woodcutting" or buff_key == "harvesting") and btype == "wc_harvest":
		return bval
	if buff_key == btype:
		return bval
	return 0.0

func get_alchemy_buff_bonus(buff_key: String) -> float:
	if get_active_alchemy_buff_remaining_s() <= 0.0:
		return 0.0
	if str(active_alchemy_buff.get("buff_type", "")) == buff_key:
		return float(active_alchemy_buff.get("buff_val", 0.0))
	return 0.0

func has_ward_mist_active() -> bool:
	return get_alchemy_buff_bonus("ward_mist") > 0.0

func has_lure_elixir_active() -> bool:
	return get_alchemy_buff_bonus("lure_rare") > 0.0

func has_cave_rare_lure_active() -> bool:
	return get_alchemy_buff_bonus("cave_lure_rare") > 0.0

func has_cave_encounter_potion_active() -> bool:
	if get_active_alchemy_buff_remaining_s() <= 0.0:
		return false
	return str(active_alchemy_buff.get("buff_type", "")) in ["cave_repel", "cave_lure", "cave_lure_rare"]

func get_cave_encounter_rate_mult() -> float:
	# Multiplies subterranean cave Wildkin encounter probability cleanly!
	# Dedicated Cave Alchemy potions (Cavern Hush -40%, Deep Ward -70%, Silent Depths -100%,
	# Echo Lure +50%, Cavern Call +100%, Abyssal Beacon +175%) take priority; outdoor Ward Mist / Smoke also calm caves.
	var repel := get_alchemy_buff_bonus("cave_repel")
	if repel > 0.0:
		return clampf(1.0 - repel, 0.0, 1.0)
	var lure := get_alchemy_buff_bonus("cave_lure")
	if lure > 0.0:
		return 1.0 + lure
	var lure_rare := get_alchemy_buff_bonus("cave_lure_rare")
	if lure_rare > 0.0:
		return 1.0 + lure_rare
	var mult := 1.0
	if has_ward_smoke_active() or has_ward_mist_active():
		mult *= 0.40
	return mult

func get_food_buff_bonus(buff_key: String) -> float:
	var total := 0.0
	if get_active_food_buff_remaining_s() > 0.0:
		var btype := str(active_food_buff.get("buff_type", ""))
		var bval := float(active_food_buff.get("buff_val", 0.0))
		if btype == "all_gather":
			total += bval
		elif buff_key == "all_xp" and btype == "all_xp":
			total += bval
		elif buff_key == "fishing" and btype == "fishing":
			total += bval
		elif (buff_key == "woodcutting" or buff_key == "harvesting") and btype == "wc_harvest":
			total += bval
		elif buff_key == "harvesting" and btype == "harvesting":
			total += bval
		elif buff_key == "mining" and btype == "mining":
			total += bval
		elif buff_key == "hunting" and btype == "hunting":
			total += bval
	# Food & Drink buffs work together! Add matching Drink bonus cleanly!
	total += get_drink_buff_bonus(buff_key)
	return total

# ==============================================================================
# KINDLING PILLARS 2 & 3: HEARTH WARMTH BONFIRE BUFFS & HERB SMOKE INFUSIONS
# ==============================================================================
func activate_hearth_warmth(fuel_id: String, heal_party: bool = true) -> Dictionary:
	var hmeta: Dictionary = HEARTH_WARMTH_DB.get(fuel_id, HEARTH_WARMTH_DB["birch_logs"])
	var fs_extra := float(FIRESTRIKER_DB.get(get_active_firestriker_id(), {}).get("hearth_extra_s", 0.0))
	active_hearth_buff = {
		"id": str(hmeta["id"]),
		"name": str(hmeta["name"]),
		"buff_type": str(hmeta["buff_type"]),
		"buff_val": float(hmeta["buff_val"]),
		"desc": str(hmeta["desc"]),
		"remaining_s": float(hmeta["dur_s"]) + fs_extra,
	}
	var healed_any := false
	if heal_party:
		for wk in party:
			var mhp := int(wk.get("max_hp", 20))
			var chp := int(wk.get("hp", mhp))
			if chp < mhp:
				wk["hp"] = mini(mhp, chp + maxi(6, int(round(float(mhp) * 0.35))))
				healed_any = true
	save_game()
	state_changed.emit()
	return {"ok": true, "name": str(hmeta["name"]), "desc": str(hmeta["desc"]), "healed": healed_any}

func get_hearth_buff_bonus(buff_key: String) -> float:
	if active_hearth_buff.is_empty() or float(active_hearth_buff.get("remaining_s", 0.0)) <= 0.0:
		return 0.0
	var bt := str(active_hearth_buff.get("buff_type", ""))
	var bv := float(active_hearth_buff.get("buff_val", 0.0))
	if bt == "solara_flame" and buff_key in ["skill_xp", "battle_xp", "rare_odds"]:
		return bv
	if bt == "gather_rare" and buff_key in ["skill_xp", "rare_odds"]:
		return bv if buff_key == "skill_xp" else 0.05
	if bt == buff_key:
		return bv
	return 0.0

func activate_kindling_smoke(smoke_id: String) -> Dictionary:
	var sm: Dictionary = KINDLING_SMOKE_DB.get(smoke_id, {})
	if sm.is_empty():
		return {"ok": false, "msg": "Unknown smoke infusion."}
	var k_lvl := int(skills.get("kindling", {}).get("level", 1))
	var req_l := int(sm.get("min_level", 15))
	if k_lvl < req_l:
		return {"ok": false, "msg": "Requires Kindling Lv.%d!" % req_l}
	var used_herb := ""
	var qty_need := maxi(1, int(sm.get("herb_qty", 1)))
	for h_id in sm.get("herbs", []):
		if int(inventory.get(str(h_id), 0)) >= qty_need:
			used_herb = str(h_id)
			break
	if used_herb.is_empty():
		return {"ok": false, "msg": "Need a fragrant herb (Silvermint, Lavender, or Sunberries) in your bag!"}
	consume_item(used_herb, qty_need)
	active_smoke_buff = {
		"id": smoke_id,
		"name": str(sm["name"]),
		"desc": str(sm["desc"]),
		"remaining_s": float(sm["dur_s"]),
	}
	var xp_g := int(sm.get("xp", 35))
	add_skill_xp("kindling", xp_g, "")
	save_game()
	state_changed.emit()
	return {"ok": true, "name": str(sm["name"]), "xp": xp_g, "herb": str(ITEMS_DB.get(used_herb, {}).get("name", used_herb))}

func has_ward_smoke_active() -> bool:
	return str(active_smoke_buff.get("id", "")) == "ward_smoke" and float(active_smoke_buff.get("remaining_s", 0.0)) > 0.0

func has_ember_incense_active() -> bool:
	return str(active_smoke_buff.get("id", "")) == "ember_incense" and float(active_smoke_buff.get("remaining_s", 0.0)) > 0.0

# ==============================================================================
# HUNTING ENGINE: LIVE BOW SHOTS & PERSISTENT BAITED FIELD TRAPS / CAGES
# ==============================================================================
func get_max_hunting_traps() -> int:
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	if hu_lvl >= 55:
		return 3
	if hu_lvl >= 30:
		return 2
	return 1

func get_hunting_trap_tier(trap_id: String) -> Dictionary:
	for tr in HUNTING_TRAP_TIERS:
		if str(tr["id"]) == trap_id:
			return tr
	return {}

func place_hunting_trap(trap_id: String, bait_id: String, zone_id: String, pos_xz: Vector2) -> Dictionary:
	var tmeta := get_hunting_trap_tier(trap_id)
	if tmeta.is_empty():
		return {"ok": false, "msg": "Unknown hunting trap."}
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var req_l := int(tmeta.get("min_level", 8))
	if hu_lvl < req_l:
		return {"ok": false, "msg": "Requires Hunting Lv.%d to set %s!" % [req_l, str(tmeta["name"])]}
	if int(inventory.get(trap_id, 0)) <= 0:
		return {"ok": false, "msg": "You don't have a %s in your pack." % str(tmeta["name"])}
	var max_t := get_max_hunting_traps()
	if active_traps.size() >= max_t:
		return {"ok": false, "msg": "Trap limit reached (%d/%d active — unlock more at Hunting Lv.30 & Lv.55)!" % [active_traps.size(), max_t]}
	var bmeta: Dictionary = HUNTING_BAIT_DB.get(bait_id, {})
	if bmeta.is_empty() or get_available_ingredient_count(bait_id) <= 0:
		return {"ok": false, "msg": "Choose a valid food bait from your pack to lure prey!"}
	# Consume 1 trap item (returned when retrieved!) + 1 bait food
	if not consume_item(trap_id, 1):
		return {"ok": false, "msg": "Trap unavailable."}
	if FISH_SPECIES_DB.has(bait_id):
		if not _consume_regular_fish_for_cooking(bait_id, 1):
			add_item(trap_id, 1)
			return {"ok": false, "msg": "Need a regular non-Trophy fish for bait!"}
	elif not consume_item(bait_id, 1):
		add_item(trap_id, 1)
		return {"ok": false, "msg": "Bait unavailable."}

	var pref_diet := str(tmeta.get("preferred_diet", "herb"))
	var bait_diet := str(bmeta.get("diet", "herb"))
	var diet_match := (pref_diet == bait_diet) or (pref_diet == "fish_meat" and bait_diet in ["fish_meat", "meat"]) or (pref_diet == "fruit" and bait_diet in ["fruit", "herb"])
	var rate_b := float(bmeta.get("rate_bonus", 0.10)) * (1.0 if diet_match else 0.45)
	var spd_m := float(bmeta.get("speed_mult", 1.10)) * (1.0 if diet_match else 0.90)
	var hunt_food_b := get_food_buff_bonus("hunting")
	var lvl_bonus := clampf(float(maxi(0, hu_lvl - req_l)) * 0.004, 0.0, 0.16)
	var final_rate := clampf(float(tmeta.get("base_rate", 0.72)) + rate_b + lvl_bonus + hunt_food_b, 0.40, 0.96)
	var final_dur := maxf(24.0, float(tmeta.get("catch_s", 50.0)) / maxf(0.8, spd_m))
	var tgts: Array = tmeta.get("targets", ["rabbit"])
	var rolled_prey: String = str(tgts[randi() % maxi(1, tgts.size())])

	var uid := "trap_%d_%d" % [Time.get_unix_time_from_system(), _trap_uid_seq]
	_trap_uid_seq += 1
	var entry := {
		"uid": uid,
		"trap_id": trap_id,
		"bait_id": bait_id,
		"zone_id": zone_id,
		"pos_x": pos_xz.x,
		"pos_z": pos_xz.y,
		"state": "armed",
		"remaining_s": final_dur,
		"total_s": final_dur,
		"catch_rate": final_rate,
		"rolled_prey": rolled_prey,
		"pristine_bonus": float(tmeta.get("pristine_bonus", 0.0)),
	}
	active_traps.append(entry)
	save_game()
	state_changed.emit()
	return {"ok": true, "trap": entry, "msg": "Set %s baited with %s — check back in ~%ds!" % [str(tmeta["name"]), str(ITEMS_DB.get(bait_id, {}).get("name", bait_id)), int(round(final_dur))]}

func collect_hunting_trap(trap_uid: String) -> Dictionary:
	var idx := -1
	for i in range(active_traps.size()):
		if str(active_traps[i].get("uid", "")) == trap_uid:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "msg": "Trap not found."}
	var tr: Dictionary = active_traps[idx]
	var trap_id := str(tr.get("trap_id", ""))
	var st := str(tr.get("state", "armed"))
	active_traps.remove_at(idx)
	# Always return the reusable trap/cage to your bag!
	add_item(trap_id, 1)

	if st != "caught":
		save_game()
		state_changed.emit()
		var msg_e := "Retrieved %s (sprung empty — rebait to try again!)." % str(ITEMS_DB.get(trap_id, {}).get("name", trap_id)) if st == "sprung_empty" else "Picked up %s." % str(ITEMS_DB.get(trap_id, {}).get("name", trap_id))
		return {"ok": true, "caught": false, "msg": msg_e}

	var prey_id := str(tr.get("rolled_prey", "rabbit"))
	var pmeta: Dictionary = HUNTING_PREY_DB.get(prey_id, HUNTING_PREY_DB["rabbit"])
	var tmeta := get_hunting_trap_tier(trap_id)
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var lvl_norm := clampf(float(maxi(0, hu_lvl - 1)) / 98.0, 0.0, 1.0)

	# Water-Edge Reed Frog Trap — catches Live River Frogs (+ rare Golden Bullfrog) as Hunting-exclusive Fishing bait!
	if prey_id == "river_frog":
		var frog_qty := randi_range(2, 3)
		if randf() < clampf(float(maxi(0, hu_lvl - 25)) / 74.0 * 0.40, 0.0, 0.40):
			frog_qty += 1
		add_item("live_river_frog", frog_qty)
		var gold_odds := clampf(0.08 + float(maxi(0, hu_lvl - 25)) / 74.0 * 0.10 + get_hearth_buff_bonus("rare_odds") + get_alchemy_buff_bonus("tracker_odds"), 0.08, 0.30)
		var got_gold := (randf() < gold_odds)
		if got_gold:
			add_item("golden_bullfrog", 1)
		var xp_f := int(tmeta.get("xp", 85))
		add_skill_xp("hunting", xp_f, "live_river_frog", frog_qty)
		hunting_records["river_frog"] = int(hunting_records.get("river_frog", 0)) + frog_qty
		save_game()
		state_changed.emit()
		var frog_loot_txt := "+%d Live River Frog%s%s" % [
			frog_qty,
			"s" if frog_qty != 1 else "",
			(", +1 ★ Golden Bullfrog!" if got_gold else "")
		]
		return {"ok": true, "caught": true, "prey_id": "river_frog", "prey_name": "River Frogs", "xp": xp_f, "loot_txt": frog_loot_txt, "msg": "Emptied Reed Frog Trap! (+%d Hunting XP • %s)" % [xp_f, frog_loot_txt]}

	var meat_id := str(pmeta.get("meat", "raw_rabbit"))
	var base_pelt_id := str(pmeta.get("pelt", "rabbit_pelt"))
	var trophy_id := str(pmeta.get("trophy", ""))
	# Humane traps catch prey intact without arrow holes -> clean Perfected Pelt odds (pristine_bonus + Hunting level scaling, capped 75%)!
	var trap_perf_odds := clampf(float(tr.get("pristine_bonus", 0.0)) + 0.10 + lvl_norm * 0.25 + get_hearth_buff_bonus("rare_odds") + get_alchemy_buff_bonus("tracker_odds"), 0.10, 0.80)
	var got_perf := (randf() < trap_perf_odds)
	var pelt_id := get_perfected_pelt_id(base_pelt_id) if got_perf else base_pelt_id
	var bonus_yield := (randf() < lvl_norm * 0.20)
	var pelt_qty := 2 if bonus_yield else 1
	add_item(meat_id, 1)
	add_item(pelt_id, pelt_qty)
	var got_trophy := false
	var trophy_odds := clampf(0.45 + lvl_norm * 0.28, 0.45, 0.78)
	if not trophy_id.is_empty() and randf() < trophy_odds:
		add_item(trophy_id, 1)
		got_trophy = true
	var xp_g := maxi(int(tmeta.get("xp", 40)), int(pmeta.get("xp", 32)))
	add_skill_xp("hunting", xp_g, pelt_id, pelt_qty)
	hunting_records[prey_id] = int(hunting_records.get(prey_id, 0)) + 1
	save_game()
	state_changed.emit()
	var loot_txt := "+1 %s, +%d %s%s" % [
		str(ITEMS_DB.get(meat_id, {}).get("name", meat_id)),
		pelt_qty,
		str(ITEMS_DB.get(pelt_id, {}).get("name", pelt_id)),
		(", +1 ★ %s" % str(ITEMS_DB.get(trophy_id, {}).get("name", trophy_id))) if got_trophy else ""
	]
	return {"ok": true, "caught": true, "prey_id": prey_id, "prey_name": str(pmeta["name"]), "xp": xp_g, "loot_txt": loot_txt, "msg": "Collected %s! (+%d Hunting XP • %s)" % [str(pmeta["name"]), xp_g, loot_txt]}

func get_hunting_aim_profile(is_sneaking: bool = false) -> Dictionary:
	var bow := get_equipped_hunting_bow()
	if bow.is_empty():
		bow = get_best_hunting_bow()
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var aim_b := float(bow.get("aim_bonus", 0.0))
	var lvl_step := float(maxi(0, hu_lvl - 1))
	# Higher Hunting level + better Bow steadily widen Green Hit & Gold Bullseye zones and slow the sweep!
	var hit_half := clampf(0.22 + minf(0.11, lvl_step * 0.0019) + aim_b * 0.08, 0.22, 0.34)
	var crit_half := clampf(0.06 + minf(0.055, lvl_step * 0.0010) + aim_b * 0.05, 0.06, 0.13)
	var speed := clampf(1.62 - minf(0.36, lvl_step * 0.0055) - aim_b * 0.85, 0.72, 1.62)
	if is_sneaking:
		speed = maxf(0.66, speed * 0.86)
	return {
		"hit_half": hit_half,
		"crit_half": crit_half,
		"speed": speed,
		"hit_min_q": 1.0 - hit_half * 2.0,
		"crit_min_q": 1.0 - crit_half * 2.0,
	}

func get_arrow_visual_style(arrow_id: String = "") -> Dictionary:
	var aid := arrow_id
	if aid.is_empty():
		var ar := get_active_arrow()
		aid = str(ar.get("id", "flint_arrows"))
	match aid:
		"copperhead_arrows":
			return {"id": aid, "shaft": Color(0.58, 0.38, 0.20), "tip": Color(0.92, 0.54, 0.28), "fletch": Color(0.96, 0.86, 0.68), "glow": 0.65}
		"bronze_bodkin_arrows":
			return {"id": aid, "shaft": Color(0.52, 0.34, 0.18), "tip": Color(0.86, 0.68, 0.34), "fletch": Color(0.88, 0.76, 0.44), "glow": 0.75}
		"iron_broadhead_arrows":
			return {"id": aid, "shaft": Color(0.46, 0.30, 0.16), "tip": Color(0.76, 0.80, 0.86), "fletch": Color(0.86, 0.26, 0.22), "glow": 0.80}
		"steel_barbed_arrows":
			return {"id": aid, "shaft": Color(0.40, 0.26, 0.15), "tip": Color(0.92, 0.95, 1.00), "fletch": Color(0.24, 0.56, 0.86), "glow": 0.95}
		"mythril_piercer_arrows":
			return {"id": aid, "shaft": Color(0.36, 0.48, 0.58), "tip": Color(0.44, 0.92, 1.00), "fletch": Color(0.76, 0.96, 1.00), "glow": 1.45}
		"solara_sunfire_arrows":
			return {"id": aid, "shaft": Color(0.68, 0.48, 0.16), "tip": Color(1.00, 0.84, 0.24), "fletch": Color(1.00, 0.52, 0.16), "glow": 1.85}
		_:
			return {"id": "flint_arrows", "shaft": Color(0.58, 0.40, 0.22), "tip": Color(0.68, 0.66, 0.60), "fletch": Color(0.94, 0.92, 0.86), "glow": 0.45}

var hunting_miss_streak: int = 0

func get_hunting_skill_perfected_bonus() -> float:
	# Pillar 1 (Hunting Level): +0% at Lv.1 -> +20% at Lv.99 Field-Dressing Mastery (+12% with Wildwood Ranger's Cape)!
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var norm := clampf(float(maxi(0, hu_lvl - 1)) / 98.0, 0.0, 1.0)
	return norm * 0.20 + (0.12 if is_wearing_skill_cape("hunting") else 0.0)

func get_hunting_bonus_yield_chance(prey_req_lvl: int = 1) -> float:
	# MMO-balanced Hunting Mastery: 0% below Lv.25 -> 1%..8% on common prey (4% max on rare endgame prey at Lv.99); trophies NEVER double-drop!
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	if hu_lvl < 25:
		return 0.0
	var norm := clampf(float(clampi(hu_lvl, 25, 99) - 25) / 74.0, 0.0, 1.0)
	var base_h := lerpf(0.01, 0.08, norm)
	var rarity_mult := lerpf(1.0, 0.50, clampf(float(maxi(1, prey_req_lvl) - 1) / 75.0, 0.0, 1.0))
	return clampf(base_h * rarity_mult, 0.0, 0.08)

func get_hunting_arrow_recovery_chance() -> float:
	# Pillar 1 (Hunting Level): 15% at Lv.1 -> 50% at Lv.99 chance to salvage your arrow intact inside the loot bag!
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var norm := clampf(float(maxi(0, hu_lvl - 1)) / 98.0, 0.0, 1.0)
	return lerpf(0.15, 0.50, norm)

func get_hunting_trophy_chance() -> float:
	# Pillar 1 (Hunting Level): 55% at Lv.1 -> 80% at Lv.99!
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var norm := clampf(float(maxi(0, hu_lvl - 1)) / 98.0, 0.0, 1.0)
	return lerpf(0.55, 0.80, norm)

func get_hunting_rare_drop_chance() -> float:
	# Pillar 1 (Hunting Level): 2% at Lv.1 -> 7% at Lv.99 (+ Kindling Yew/Solara rare buff + Wildwood Ranger's Cape)!
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var norm := clampf(float(maxi(0, hu_lvl - 1)) / 98.0, 0.0, 1.0)
	var cape_b := 0.06 if is_wearing_skill_cape("hunting") else 0.0
	return clampf(lerpf(0.02, 0.07, norm) + get_hearth_buff_bonus("rare_odds") + get_alchemy_buff_bonus("tracker_odds") + cape_b, 0.02, 0.28)

func get_hunting_stats_summary() -> Dictionary:
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var bow := get_equipped_hunting_bow()
	if bow.is_empty():
		bow = get_best_hunting_bow()
	var arrow := get_active_arrow()
	var odds_stand := get_hunting_shot_odds("rabbit", false)
	var odds_sneak := get_hunting_shot_odds("rabbit", true)
	var ar_perf := float(arrow.get("perfected_chance", 0.08)) if not arrow.is_empty() else 0.0
	var lvl_perf := get_hunting_skill_perfected_bonus()
	var tot_perf := clampf(ar_perf + lvl_perf, 0.05, 0.95)
	var crit_perf := clampf(tot_perf + 0.12, 0.05, 0.95)
	return {
		"level": hu_lvl,
		"bow_id": str(bow.get("id", "")),
		"bow_name": str(bow.get("name", "None Equipped")),
		"bow_tier": int(bow.get("tier", 0)),
		"bow_power": int(bow.get("power", 0)),
		"bow_range_m": float(bow.get("range_m", 0.0)),
		"arrow_id": str(arrow.get("id", "")),
		"arrow_name": str(arrow.get("name", "No Arrows")),
		"arrow_tier": int(arrow.get("tier", 0)),
		"arrow_power": int(arrow.get("power", 0)),
		"arrow_pierce": int(arrow.get("pierce", 0)),
		"arrow_qty": get_item_qty(str(arrow.get("id", ""))) if not arrow.is_empty() else 0,
		"hit_stand_pct": int(round(float(odds_stand["hit_chance"]) * 100.0)),
		"hit_sneak_pct": int(round(float(odds_sneak["hit_chance"]) * 100.0)),
		"crit_pct": int(round(float(odds_stand["crit_chance"]) * 100.0)),
		"perf_arrow_pct": int(round(ar_perf * 100.0)),
		"perf_lvl_pct": int(round(lvl_perf * 100.0)),
		"perf_total_pct": int(round(tot_perf * 100.0)),
		"perf_crit_pct": int(round(crit_perf * 100.0)),
		"bonus_yield_pct": int(round(get_hunting_bonus_yield_chance() * 100.0)),
		"trophy_pct": int(round(get_hunting_trophy_chance() * 100.0)),
		"arrow_recovery_pct": int(round(get_hunting_arrow_recovery_chance() * 100.0)),
		"rare_drop_pct": snappedf(get_hunting_rare_drop_chance() * 100.0, 0.1),
		"traps_active": active_traps.size(),
		"traps_max": get_max_hunting_traps(),
	}

func get_hunting_shot_odds(prey_id: String, is_sneaking: bool = false) -> Dictionary:
	var pmeta: Dictionary = HUNTING_PREY_DB.get(prey_id, HUNTING_PREY_DB["rabbit"])
	var bow := get_equipped_hunting_bow()
	if bow.is_empty():
		bow = get_best_hunting_bow()
	var arrow := get_active_arrow()
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var req_l := int(pmeta.get("min_level", 1))
	var bow_tier := int(bow.get("tier", 1))
	var ar_tier := int(arrow.get("tier", 1))
	# 3-Pillar Balanced Accuracy Formula:
	# - Pillar 1 (Level): +0.40%/lvl above prey req (capped +20%)
	# - Pillar 2 (Bow):   +2.5%/tier (+ reach & crit)
	# - Pillar 3 (Arrow): +1.5%/tier (+ hide pierce & perfected pelts)
	# - Sneaking (+10%) + food buff + anti-frustration miss streak focus -> Hard Cap 96%!
	var lvl_over := maxi(0, hu_lvl - req_l)
	var base_hit := 0.66
	var lvl_b := minf(0.20, float(lvl_over) * 0.0040)
	var bow_b := float(maxi(0, bow_tier - 1)) * 0.025
	var ar_b := float(maxi(0, ar_tier - 1)) * 0.015
	var sneak_b := 0.10 if is_sneaking else 0.0
	var food_b := get_food_buff_bonus("hunting")
	var streak_b := 0.24 if hunting_miss_streak >= 2 else (0.10 if hunting_miss_streak == 1 else 0.0)
	var hit_chance := clampf(base_hit + lvl_b + bow_b + ar_b + sneak_b + food_b + streak_b, 0.55, 0.96)
	var crit_chance := clampf(float(bow.get("crit", 0.08)) + minf(0.12, float(lvl_over) * 0.0025) + (0.08 if is_sneaking else 0.0) + food_b, 0.08, 0.58)
	var perf_chance := clampf(float(arrow.get("perfected_chance", 0.08)) + get_hunting_skill_perfected_bonus(), 0.05, 0.95)
	return {
		"hit_chance": hit_chance,
		"crit_chance": crit_chance,
		"perfected_chance": perf_chance,
	}

func resolve_hunting_bow_shot(prey_id: String, aim_quality: float, is_sneaking: bool) -> Dictionary:
	var pmeta: Dictionary = HUNTING_PREY_DB.get(prey_id, {})
	if pmeta.is_empty():
		return {"ok": false, "msg": "Unknown wild prey."}
	var bow := get_equipped_hunting_bow()
	if bow.is_empty():
		bow = get_best_hunting_bow()
	if bow.is_empty():
		return {"ok": false, "msg": "You need a Hunting Bow equipped to shoot!"}
	var arrow := get_active_arrow()
	if arrow.is_empty():
		return {"ok": false, "msg": "Out of usable Hunting Arrows!"}
	var hu_lvl := int(skills.get("hunting", {}).get("level", 1))
	var req_l := int(pmeta.get("min_level", 1))
	if hu_lvl < req_l:
		return {"ok": false, "msg": "Requires Hunting Lv.%d to hunt %s!" % [req_l, str(pmeta["name"])]}
	# Consume 1 arrow per shot
	var arrow_id := str(arrow["id"])
	consume_item(arrow_id, 1)

	var armor := int(pmeta.get("armor", 1))
	var pierce := int(arrow.get("pierce", 1))
	var hide_mult := 1.0 if pierce >= armor else (0.55 if pierce == armor - 1 else 0.25)
	var base_dmg := float(int(bow.get("power", 12)) + int(arrow.get("power", 8)))
	var lvl_mult := 1.0 + float(maxi(0, hu_lvl - req_l)) * 0.015
	var sneak_mult := 1.22 if is_sneaking else 1.0
	var is_crit := false
	var hit_mult := 0.0
	var odds := get_hunting_shot_odds(prey_id, is_sneaking)
	var hit_pct := int(round(float(odds["hit_chance"]) * 100.0))

	if aim_quality < 0.0 or not HUNTING_USE_TIMING_BAR:
		# Auto-Draw Percentage Mode (OSRS-style: level + bow + arrow + sneaking + streak protection!)
		if randf() < float(odds["hit_chance"]):
			hunting_miss_streak = 0
			if randf() < float(odds["crit_chance"]):
				is_crit = true
				hit_mult = 1.48
			else:
				hit_mult = randf_range(0.88, 1.14)
		else:
			hunting_miss_streak += 1
			hit_mult = 0.0
	else:
		# Interactive Steady-Aim Timing Bar Mode (100% preserved if toggled back on!)
		var prof := get_hunting_aim_profile(is_sneaking)
		var hit_min_q := float(prof["hit_min_q"])
		var crit_min_q := float(prof["crit_min_q"])
		var aim_q := clampf(aim_quality, 0.0, 1.0)
		is_crit = (aim_q >= crit_min_q)
		if aim_q >= crit_min_q:
			hit_mult = 1.50
		elif aim_q >= hit_min_q:
			var span := maxf(0.05, crit_min_q - hit_min_q)
			var green_t := clampf((aim_q - hit_min_q) / span, 0.0, 1.0)
			hit_mult = lerpf(0.75, 1.15, green_t)
			if randf() < (float(bow.get("crit", 0.08)) + get_food_buff_bonus("hunting")):
				is_crit = true
				hit_mult = 1.45
	var damage := int(round(base_dmg * hide_mult * lvl_mult * sneak_mult * hit_mult))
	var deflected := (pierce < armor and damage > 0)
	return {
		"ok": true,
		"hit": damage > 0,
		"crit": is_crit and damage > 0,
		"deflected": deflected,
		"damage": damage,
		"hit_chance_pct": hit_pct,
		"arrow_id": arrow_id,
		"arrow_name": str(arrow["name"]),
		"prey_name": str(pmeta["name"]),
		"need_pierce": armor,
	}

func get_effective_bow_range(prey_species: String = "") -> float:
	var bow := get_equipped_hunting_bow()
	if bow.is_empty():
		bow = get_best_hunting_bow()
	var base_r := float(bow.get("range_m", 8.8)) if not bow.is_empty() else 8.8
	# Tiny meadow rabbits require getting reasonably close so shots look natural & grounded!
	if prey_species == "rabbit":
		return minf(base_r, 9.6)
	return base_r

func get_hunting_arrow_tier(arrow_id: String) -> Dictionary:
	for ar in HUNTING_ARROW_TIERS:
		if str(ar["id"]) == arrow_id:
			return ar
	return {}

func get_perfected_pelt_id(base_pelt_id: String) -> String:
	match base_pelt_id:
		"rabbit_pelt": return "perfected_rabbit_pelt"
		"soft_deerskin": return "perfected_deerskin"
		"coarse_boar_hide": return "perfected_boar_hide"
		"sturdy_wolf_pelt": return "perfected_wolf_pelt"
		"thick_bear_hide": return "perfected_bear_hide"
		_: return base_pelt_id

func roll_hunting_prey_loot(prey_id: String, clean_crit: bool = false, arrow_id: String = "") -> Dictionary:
	var pmeta: Dictionary = HUNTING_PREY_DB.get(prey_id, HUNTING_PREY_DB["rabbit"])
	# Huntsman Dain's Trial (Stage 1): First Meadow Rabbit kill drops ONLY 1 Rabbit Pelt in the loot bag (zero early XP/meat until skill unlocks!)
	if prey_id == "rabbit" and int(flags.get("dain_hunt_stage", 0)) == 1:
		return {
			"prey_id": "rabbit",
			"prey_name": str(pmeta["name"]),
			"clean_crit": clean_crit,
			"perfected_pelt": false,
			"quest_trial": true,
			"items": [{"id": "rabbit_pelt", "qty": 1}],
			"meat_id": "",
			"meat_qty": 0,
			"pelt_id": "rabbit_pelt",
			"pelt_qty": 1,
			"trophy_id": "",
			"xp": 0,
			"xp_claimed": false,
		}
	var meat_id := str(pmeta.get("meat", "raw_rabbit"))
	var base_pelt_id := str(pmeta.get("pelt", "rabbit_pelt"))
	var trophy_id := str(pmeta.get("trophy", ""))
	var rare_id := str(pmeta.get("rare", ""))
	var yield_bonus := get_hunting_bonus_yield_chance()
	var meat_qty := 2 if (prey_id == "ghost_stag" or clean_crit) else 1
	if randf() < yield_bonus:
		meat_qty += 1
	var pelt_qty := 2 if ((clean_crit and randf() < 0.35) or (randf() < yield_bonus * 0.65)) else 1
	# 3-Pillar Perfected Pelt Formula: Arrow Tier (8-72%) + Hunting Level Field-Dressing (+0-20%) + Clean Crit (+12%), hard cap 95%!
	var ar_meta := get_hunting_arrow_tier(arrow_id) if not arrow_id.is_empty() else get_active_arrow()
	var used_arrow_id := str(ar_meta.get("id", arrow_id))
	var perf_chance := float(ar_meta.get("perfected_chance", 0.08)) + get_hunting_skill_perfected_bonus() + (0.12 if clean_crit else 0.0)
	var is_perfected := (randf() < clampf(perf_chance, 0.05, 0.95))
	var pelt_id := get_perfected_pelt_id(base_pelt_id) if is_perfected else base_pelt_id
	var got_trophy := (not trophy_id.is_empty() and (prey_id == "ghost_stag" or clean_crit or randf() < get_hunting_trophy_chance()))
	var xp_g := int(round(float(pmeta.get("xp", 32)) * (1.25 if clean_crit else 1.0)))
	var items: Array[Dictionary] = [
		{"id": meat_id, "qty": meat_qty},
		{"id": pelt_id, "qty": pelt_qty},
	]
	if got_trophy:
		items.append({"id": trophy_id, "qty": 1})
	# Rare Hunter Surprise Drops (2% -> 7% with Hunting Level + Kindling rare aura!)
	var got_rare_id := ""
	if not rare_id.is_empty() and randf() < get_hunting_rare_drop_chance():
		got_rare_id = ("wild_honeycomb" if (prey_id == "bear" and randf() < 0.48) else rare_id)
		items.append({"id": got_rare_id, "qty": 1})
	# Intact Arrow Salvage (15% at Lv.1 -> 50% at Lv.99!) right inside the animal's loot bag!
	var recovered_arrow := false
	if not used_arrow_id.is_empty() and ITEMS_DB.has(used_arrow_id) and randf() < get_hunting_arrow_recovery_chance():
		items.append({"id": used_arrow_id, "qty": 1})
		recovered_arrow = true
	# Rare (~4%) weathered lost book found near woodland prey dens/trails (deer, boar, wolf, bear)!
	if prey_id in ["deer", "boar", "wolf", "bear"] and randf() < 0.04:
		var rbook := roll_random_rare_book_id()
		items.append({"id": rbook, "qty": 1})
	return {
		"prey_id": prey_id,
		"prey_name": str(pmeta["name"]),
		"clean_crit": clean_crit,
		"perfected_pelt": is_perfected,
		"items": items,
		"meat_id": meat_id,
		"meat_qty": meat_qty,
		"pelt_id": pelt_id,
		"pelt_qty": pelt_qty,
		"trophy_id": trophy_id if got_trophy else "",
		"rare_id": got_rare_id,
		"recovered_arrow": recovered_arrow,
		"xp": xp_g,
		"xp_claimed": false,
	}

func claim_hunting_kill_xp(loot: Dictionary) -> int:
	if bool(loot.get("xp_claimed", false)):
		return 0
	loot["xp_claimed"] = true
	var prey_id := str(loot.get("prey_id", "rabbit"))
	hunting_records[prey_id] = int(hunting_records.get(prey_id, 0)) + 1
	var xp_g := int(loot.get("xp", 0))
	if xp_g > 0 and bool(skills.get("hunting", {}).get("unlocked", false)):
		add_skill_xp("hunting", xp_g, "", 1)
		return xp_g
	save_game()
	state_changed.emit()
	return 0

func take_hunting_loot_item(loot: Dictionary, item_idx: int) -> Dictionary:
	var items: Array = loot.get("items", [])
	if item_idx < 0 or item_idx >= items.size():
		return {"ok": false, "msg": "Item already taken."}
	var entry: Dictionary = items[item_idx]
	var iid := str(entry.get("id", ""))
	var qty := int(entry.get("qty", 1))
	if not can_add_item(iid, qty):
		return {"ok": false, "full": true, "msg": "Bag full (%d/%d slots)! Stash items in your Bedroom Chest or upgrade your pack at Outfitter Galen's stall." % [get_bag_used_slots(), bag_capacity]}
	items.remove_at(item_idx)
	loot["items"] = items
	add_item(iid, qty)
	if str(ITEMS_DB.get(iid, {}).get("kind", "")) == "book":
		unlock_book(str(ITEMS_DB[iid].get("book_id", iid)))
	var dain_advanced := false
	if iid == "rabbit_pelt" and int(flags.get("dain_hunt_stage", 0)) == 1:
		flags["dain_hunt_stage"] = 2
		dain_advanced = true
	var xp_awarded := 0
	if not bool(loot.get("xp_claimed", false)):
		loot["xp_claimed"] = true
		xp_awarded = int(loot.get("xp", 32))
		if xp_awarded > 0:
			add_skill_xp("hunting", xp_awarded, iid, qty)
		var prey_id := str(loot.get("prey_id", "rabbit"))
		hunting_records[prey_id] = int(hunting_records.get(prey_id, 0)) + 1
	save_game()
	state_changed.emit()
	var nm := str(ITEMS_DB.get(iid, {}).get("name", iid))
	return {"ok": true, "item_name": nm, "qty": qty, "xp": xp_awarded, "empty": items.is_empty(), "dain_advanced": dain_advanced}

func _hunt_loot_item_priority(entry: Dictionary) -> int:
	var iid := str(entry.get("id", ""))
	var qty := maxi(1, int(entry.get("qty", 1)))
	var meta: Dictionary = ITEMS_DB.get(iid, {})
	var kind := str(meta.get("kind", ""))
	var sv := int(meta.get("sell", meta.get("sell_gold", 0)))
	var score := sv * qty
	if kind == "book":
		score += 100000
	elif kind == "quest" or kind == "key":
		score += 90000
	elif bool(meta.get("perfected", false)) or kind == "trophy":
		score += 5000
	# If this item already exists in a stackable inventory slot (takes 0 new bag slots!), grab it first!
	if not bool(meta.get("unique_tool", false)) and kind != "fish" and int(inventory.get(iid, 0)) > 0:
		score += 500000
	return score

func collect_hunting_loot_bag(loot: Dictionary) -> Dictionary:
	var items: Array = loot.get("items", []).duplicate()
	# Smart Loot All: prioritize already-stacking items (0 extra slots) and highest-value/rare loot first!
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _hunt_loot_item_priority(a) > _hunt_loot_item_priority(b)
	)
	var taken_parts: Array[String] = []
	var leftover_items: Array = []
	var first_id := ""
	var first_qty := 1
	var dain_advanced := false
	for entry in items:
		var iid := str(entry.get("id", ""))
		var qty := int(entry.get("qty", 1))
		if not can_add_item(iid, qty):
			leftover_items.append(entry)
			continue
		if first_id.is_empty():
			first_id = iid; first_qty = qty
		add_item(iid, qty)
		if str(ITEMS_DB.get(iid, {}).get("kind", "")) == "book":
			unlock_book(str(ITEMS_DB[iid].get("book_id", iid)))
		if iid == "rabbit_pelt" and int(flags.get("dain_hunt_stage", 0)) == 1:
			flags["dain_hunt_stage"] = 2
			dain_advanced = true
		taken_parts.append("+%d %s" % [qty, str(ITEMS_DB.get(iid, {}).get("name", iid))])
	loot["items"] = leftover_items
	var xp_g := 0
	if not taken_parts.is_empty() and not bool(loot.get("xp_claimed", false)):
		loot["xp_claimed"] = true
		xp_g = int(loot.get("xp", 32))
		if xp_g > 0:
			add_skill_xp("hunting", xp_g, first_id, first_qty)
		var prey_id := str(loot.get("prey_id", "rabbit"))
		hunting_records[prey_id] = int(hunting_records.get(prey_id, 0)) + 1
	save_game()
	state_changed.emit()
	return {"xp": xp_g, "loot_txt": ", ".join(taken_parts), "prey_name": str(loot.get("prey_name", "Wild Game")), "dain_advanced": dain_advanced, "leftover": leftover_items.size(), "empty": leftover_items.is_empty()}

func drop_inventory_item(item_id: String, qty: int = 1, is_trophy: bool = false, trophy_uid: String = "") -> Dictionary:
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if meta.is_empty():
		return {"ok": false, "msg": "Unknown item."}
	var kind := str(meta.get("kind", ""))
	if kind in ["quest", "key", "cape"] or bool(meta.get("unique_tool", false)):
		return {"ok": false, "msg": "Important quest items, capes, and unique tools cannot be dropped."}
	if kind == "tool" and active_tool_id == item_id and int(inventory.get(item_id, 0)) <= qty:
		return {"ok": false, "msg": "Unequip that tool first before dropping it."}
	if kind == "fish":
		if is_trophy and not trophy_uid.is_empty():
			for i in range(caught_fish.size() - 1, -1, -1):
				if str(caught_fish[i].get("uid", "")) == trophy_uid:
					var nm := str(caught_fish[i].get("name", meta.get("name", item_id)))
					caught_fish.remove_at(i)
					_sync_fish_inventory_counts()
					save_game()
					state_changed.emit()
					return {"ok": true, "msg": "Dropped ★ Trophy %s." % nm, "dropped": 1}
			return {"ok": false, "msg": "Trophy fish not found."}
		var regs := get_fish_by_species(item_id, false, true)
		if regs.is_empty():
			return {"ok": false, "msg": "No regular %s to drop." % str(meta.get("name", item_id))}
		var to_drop := mini(maxi(1, qty), regs.size())
		var drop_uids := {}
		# Drop lightest regular fish first!
		for di in range(to_drop):
			drop_uids[str(regs[regs.size() - 1 - di].get("uid", ""))] = true
		for i in range(caught_fish.size() - 1, -1, -1):
			if drop_uids.has(str(caught_fish[i].get("uid", ""))):
				caught_fish.remove_at(i)
		_sync_fish_inventory_counts()
		save_game()
		state_changed.emit()
		return {"ok": true, "msg": "Dropped %d× %s." % [to_drop, str(meta.get("name", item_id))], "dropped": to_drop}
	var have := int(inventory.get(item_id, 0))
	var amt := mini(maxi(1, qty), have)
	if amt <= 0:
		return {"ok": false, "msg": "Nothing to drop."}
	consume_item(item_id, amt)
	if active_bait_id == item_id and int(inventory.get(item_id, 0)) <= 0:
		active_bait_id = ""
	if active_arrow_id == item_id and int(inventory.get(item_id, 0)) <= 0:
		active_arrow_id = ""
	_sanitize_tool_belt()
	save_game()
	state_changed.emit()
	return {"ok": true, "msg": "Dropped %d× %s." % [amt, str(meta.get("name", item_id))], "dropped": amt}

func award_hunting_prey_kill(prey_id: String, clean_crit: bool = false) -> Dictionary:
	var rolled := roll_hunting_prey_loot(prey_id, clean_crit)
	return collect_hunting_loot_bag(rolled)

func is_item_holdable(item_id: String) -> bool:
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if meta.is_empty():
		return false
	return bool(meta.get("holdable", false)) or str(meta.get("kind", "")) == "berry"

func equip_held_item_on_wildkin(item_id: String, target_party_idx: int) -> Dictionary:
	if target_party_idx < 0 or target_party_idx >= party.size():
		return {"ok": false, "msg": "Choose a Wildkin in your party first."}
	if not is_item_holdable(item_id):
		return {"ok": false, "msg": "That item is too hearty to hold — use it during your turn instead!"}
	if int(inventory.get(item_id, 0)) <= 0:
		return {"ok": false, "msg": "None left in your pack."}
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if not consume_item(item_id, 1):
		return {"ok": false, "msg": "None left in your pack."}
	var wk: Dictionary = party[target_party_idx]
	var old_held: String = str(wk.get("held_item", ""))
	if not old_held.is_empty():
		add_item(old_held, 1)
	wk["held_item"] = item_id
	save_game()
	state_changed.emit()
	return {"ok": true, "msg": "%s is now holding %s (auto-heals +%d HP at ≤50%% HP in battle)!" % [str(wk["name"]), str(meta.get("name", item_id)), int(meta.get("heal", 18))]}

func unequip_held_item_from_wildkin(target_party_idx: int) -> Dictionary:
	if target_party_idx < 0 or target_party_idx >= party.size():
		return {"ok": false, "msg": "No Wildkin selected."}
	var wk: Dictionary = party[target_party_idx]
	var old_held: String = str(wk.get("held_item", ""))
	if old_held.is_empty():
		return {"ok": false, "msg": "%s isn't holding anything." % str(wk["name"])}
	wk["held_item"] = ""
	add_item(old_held, 1)
	var old_name: String = str(ITEMS_DB.get(old_held, {}).get("name", old_held))
	save_game()
	state_changed.emit()
	return {"ok": true, "msg": "Took %s back from %s." % [old_name, str(wk["name"])]}

func restore_wildkin_move_uses(wk: Dictionary, amount: int) -> int:
	normalize_wildkin(wk)
	var restored_total := 0
	for ms in wk.get("moves", []):
		if typeof(ms) == TYPE_DICTIONARY:
			var cur := int(ms.get("uses", 0))
			var mx := int(ms.get("max_uses", 30))
			if cur < mx:
				var nxt := mini(mx, cur + amount)
				restored_total += (nxt - cur)
				ms["uses"] = nxt
	return restored_total

func heal_wildkin_with_item(item_id: String, target_party_idx: int = 0) -> Dictionary:
	if int(inventory.get(item_id, 0)) <= 0:
		return {"ok": false, "msg": "None left in your pack."}
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if meta.is_empty():
		return {"ok": false, "msg": "Cannot use that item."}
	if party.is_empty():
		return {"ok": false, "msg": "Bond with a Wildkin first!"}
	var idx: int = clampi(target_party_idx, 0, party.size() - 1)
	var wk: Dictionary = party[idx]
	normalize_wildkin(wk)
	var heal_amt := int(meta.get("heal", 0))
	var pp_amt := int(meta.get("pp_restore", 0))
	var needs_hp := heal_amt > 0 and int(wk["hp"]) < int(wk["max_hp"])
	var needs_pp := false
	if pp_amt > 0:
		for ms in wk.get("moves", []):
			if int(ms.get("uses", 0)) < int(ms.get("max_uses", 30)):
				needs_pp = true
				break
	if not needs_hp and not needs_pp:
		if pp_amt > 0 and heal_amt <= 0:
			return {"ok": false, "msg": "%s's moves are already fully charged!" % str(wk["name"])}
		return {"ok": false, "msg": "%s is already at full HP%s!" % [str(wk["name"]), " & Move Uses" if pp_amt > 0 else ""]}
	if not consume_item(item_id, 1):
		return {"ok": false, "msg": "None left in your pack."}
	var gained := 0
	if needs_hp:
		var before: int = int(wk["hp"])
		wk["hp"] = mini(int(wk["max_hp"]), before + heal_amt)
		gained = int(wk["hp"]) - before
	var pp_gained := restore_wildkin_move_uses(wk, pp_amt) if pp_amt > 0 else 0
	save_game()
	state_changed.emit()
	var notes: Array[String] = []
	if gained > 0:
		notes.append("+%d HP" % gained)
	if pp_gained > 0:
		notes.append("Move Uses recharged!")
	return {"ok": true, "msg": "Used %s on %s (%s)!" % [str(meta.get("name", item_id)), str(wk["name"]), " • ".join(notes)]}

func eat_cooked_food(item_id: String, target_party_idx: int = 0) -> Dictionary:
	if int(inventory.get(item_id, 0)) <= 0:
		return {"ok": false, "msg": "None left in your pack."}
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if meta.is_empty() or not bool(meta.get("cooked_food", false)):
		return {"ok": false, "msg": "Cannot eat that item."}
	if item_id == "burnt_dish":
		return {"ok": false, "msg": "Ugh — too charred to eat! Sell it for 1 G instead."}
	var has_buff := not str(meta.get("buff_type", "")).is_empty()
	var heal_amt := int(meta.get("heal", 0))
	var pp_amt := int(meta.get("pp_restore", 0))
	var full_party := bool(meta.get("full_party_heal", false))
	var healed_any := false
	var target_name := ""
	var healed_hp := 0
	var pp_recharged := 0
	if full_party and not party.is_empty():
		heal_party_full()
		healed_any = true
	elif (heal_amt > 0 or pp_amt > 0) and not party.is_empty():
		var idx: int = clampi(target_party_idx, 0, party.size() - 1)
		var wk: Dictionary = party[idx]
		normalize_wildkin(wk)
		target_name = str(wk["name"])
		if heal_amt > 0 and int(wk["hp"]) < int(wk["max_hp"]):
			var before: int = int(wk["hp"])
			wk["hp"] = mini(int(wk["max_hp"]), before + heal_amt)
			healed_hp = int(wk["hp"]) - before
			healed_any = true
		if pp_amt > 0:
			pp_recharged = restore_wildkin_move_uses(wk, pp_amt)
			if pp_recharged > 0:
				healed_any = true
	var healed_hunter := 0
	if heal_amt > 0 and hunter_vitality < HUNTER_MAX_VITALITY:
		healed_hunter = restore_hunter_vitality(HUNTER_MAX_VITALITY)
		healed_any = true
	if not has_buff and not healed_any:
		if party.is_empty():
			return {"ok": false, "msg": "Bond with a Wildkin first to heal them with this meal (or sell it to Baker Talia)!"}
		return {"ok": false, "msg": "%s is already at full HP!" % target_name}

	consume_item(item_id, 1)
	var parts: Array[String] = []
	if healed_any:
		if full_party:
			parts.append("Full Party HP & Moves restored!")
		else:
			if healed_hp > 0:
				parts.append("Healed %s (+%d HP)" % [target_name, healed_hp])
			if pp_recharged > 0:
				parts.append("Recharged %s's Move Uses!" % target_name)
		if healed_hunter > 0:
			parts.append("Hunter Vitality Restored!")
	if has_buff:
		var dur_s := float(meta.get("buff_dur_s", 300.0))
		var b_obj := {
			"id": item_id,
			"name": str(meta["name"]),
			"buff_type": str(meta["buff_type"]),
			"buff_val": float(meta.get("buff_val", 0.12)),
			"buff_label": str(meta.get("buff_label", "Culinary Buff")),
			"remaining_s": dur_s,
		}
		if bool(meta.get("is_drink", false)):
			active_drink_buff = b_obj
			parts.append("Drink Slot: %s (%dm)" % [str(meta.get("buff_label", "Drink active")), int(round(dur_s / 60.0))])
		else:
			active_food_buff = b_obj
			parts.append("Food Slot: %s (%dm)" % [str(meta.get("buff_label", "Buff active")), int(round(dur_s / 60.0))])
	save_game()
	state_changed.emit()
	return {"ok": true, "msg": "Enjoyed %s — %s" % [str(meta["name"]), " • ".join(parts)]}

# ==============================================================================
# KINDLING FIRESTRIKER HELPERS (7 Animated Progressive Fire-Starting Tools!)
# ==============================================================================
func get_active_firestriker_id() -> String:
	if not active_firestriker_id.is_empty() and FIRESTRIKER_DB.has(active_firestriker_id) and int(inventory.get(active_firestriker_id, 0)) > 0:
		return active_firestriker_id
	var k_lvl := int(skills.get("kindling", {}).get("level", 1))
	var best_usable := ""
	var best_any := ""
	for fid in FIRESTRIKER_ORDER:
		if int(inventory.get(fid, 0)) > 0:
			best_any = fid
			if k_lvl >= int(FIRESTRIKER_DB[fid].get("min_level", 1)):
				best_usable = fid
	if not best_usable.is_empty():
		return best_usable
	if not best_any.is_empty():
		return best_any
	# Lv.99 Eternal Ember Cape acts as a built-in master Firestriker even if your pack has none!
	if is_wearing_skill_cape("kindling"):
		return "solara_hearthstone"
	return ""

func set_active_firestriker(fid: String) -> Dictionary:
	if not FIRESTRIKER_DB.has(fid) or int(inventory.get(fid, 0)) <= 0:
		return {"ok": false, "msg": "You don't own that Firestriker."}
	active_firestriker_id = fid
	save_game()
	state_changed.emit()
	return {"ok": true, "msg": "Equipped %s as your active Firestriker!" % str(FIRESTRIKER_DB[fid]["name"])}

func get_kindling_ignite_time_s(fid: String = "") -> float:
	var use_id := fid if not fid.is_empty() else get_active_firestriker_id()
	var fs: Dictionary = FIRESTRIKER_DB.get(use_id, FIRESTRIKER_DB["flint_dry_moss"])
	var base_s := float(fs.get("ignite_s", 11.5))
	var k_lvl := int(skills.get("kindling", {}).get("level", 1))
	# Higher Kindling level smoothly shaves up to 30% off your current tool's base ignition time!
	var lvl_mult := clampf(1.0 - float(maxi(0, k_lvl - 1)) / 98.0 * 0.30, 0.70, 1.0)
	var cape_mult := 0.75 if is_wearing_skill_cape("kindling") else 1.0
	return maxf(0.95, base_s * lvl_mult * cape_mult)

func get_firestriker_burn_bonus() -> float:
	var fid := get_active_firestriker_id()
	return float(FIRESTRIKER_DB.get(fid, {}).get("burn_bonus", 0.0))

func get_firestriker_cook_bonus() -> float:
	var fid := get_active_firestriker_id()
	return float(FIRESTRIKER_DB.get(fid, {}).get("cook_bonus", 0.0))

func get_firestriker_charcoal_bonus() -> float:
	var fid := get_active_firestriker_id()
	return float(FIRESTRIKER_DB.get(fid, {}).get("charcoal_bonus", 0.0))

func can_firestriker_light_in_weather(w_str: String) -> bool:
	var fid := get_active_firestriker_id()
	var rt := int(FIRESTRIKER_DB.get(fid, {}).get("rain_tier", 0))
	if w_str == "heavy_rain" and rt < 2:
		return true # Still lightable, just +25% slower unless Stormflint+!
	return true

func get_weather_ignite_mult() -> float:
	var fid := get_active_firestriker_id()
	var rt := int(FIRESTRIKER_DB.get(fid, {}).get("rain_tier", 0))
	if weather == "heavy_rain":
		return 1.0 if rt >= 2 else 1.30
	if weather == "light_rain":
		return 1.0 if rt >= 1 else 1.15
	return 1.0

# ==============================================================================
# WILDKIN XP BOND SHARDS (Balanced Fair XP Boosts from Trainer Favors!)
# ==============================================================================
func use_xp_crystal_on_wildkin(item_id: String, party_idx: int) -> Dictionary:
	if int(inventory.get(item_id, 0)) <= 0:
		return {"ok": false, "msg": "No Bond Shards left in your bag."}
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if str(meta.get("kind", "")) != "xp_crystal":
		return {"ok": false, "msg": "Not a Wildkin XP Crystal."}
	if party.is_empty():
		return {"ok": false, "msg": "Bond with a Wildkin first!"}
	var idx := clampi(party_idx, 0, party.size() - 1)
	var wk: Dictionary = party[idx]
	normalize_wildkin(wk)
	if int(wk.get("level", 1)) >= 100:
		return {"ok": false, "msg": "%s is already at max Level 100!" % str(wk["name"])}
	var xp_amt := int(meta.get("xp_amount", 150))
	consume_item(item_id, 1)
	var res := gain_wildkin_xp(wk, xp_amt)
	save_game()
	state_changed.emit()
	var msg := "%s absorbed %s (+%d XP)!" % [str(wk["name"]), str(meta["name"]), xp_amt]
	if bool(res.get("leveled", false)):
		msg = "★ %s reached Lv.%d! (+%d XP from %s)" % [str(wk["name"]), int(res["new_level"]), xp_amt, str(meta["name"])]
	return {"ok": true, "msg": msg, "xp_res": res, "wk": wk, "xp_amount": xp_amt}

# ==============================================================================
# ALCHEMY BREWING & POTION USAGE (Distinct Combat, Remedy, Utility & Revive!)
# ==============================================================================
func get_alchemy_double_chance(recipe_req_lvl: int = 1, at_apothecaries_table: bool = false) -> float:
	# MMO-balanced Alchemy Double-Brew: 0% portable below Lv.25 (+1.5% at Vespera's Brass Alembic),
	# scaling gently from 0.5% at Lv.25 -> 5.0% portable / 6.5% at Vespera's table at Lv.99 (3.5%/5.0% max on endgame elixirs).
	var alc_lvl := int(skills.get("alchemy", {}).get("level", 1))
	var table_bonus := 0.015 if at_apothecaries_table else 0.0
	if alc_lvl < 25:
		return table_bonus
	var norm := clampf(float(clampi(alc_lvl, 25, 99) - 25) / 74.0, 0.0, 1.0)
	var base_a := lerpf(0.005, 0.05, norm)
	var rarity_mult := lerpf(1.0, 0.70, clampf(float(maxi(1, recipe_req_lvl) - 1) / 75.0, 0.0, 1.0))
	var cape_b := 0.05 if is_wearing_skill_cape("alchemy") else 0.0
	return clampf(base_a * rarity_mult + table_bonus + cape_b, 0.0, 0.115)

func execute_alchemy_brew(recipe_id: String, at_apothecaries_table: bool = false) -> Dictionary:
	var rec: Dictionary = {}
	for r in ALCHEMY_RECIPES:
		if str(r["id"]) == recipe_id:
			rec = r
			break
	if rec.is_empty():
		return {"ok": false, "msg": "Unknown alchemy recipe."}
	var is_vespera_trial := (int(flags.get("vespera_alchemy_stage", 0)) == 1 and recipe_id == "alchemy_antidote_vial")
	if not is_skill_unlocked("alchemy") and not is_vespera_trial:
		return {"ok": false, "msg": "Visit Apothecary Vespera in the East Route cabin to unlock Alchemy first!"}
	var alc_lvl := int(skills.get("alchemy", {}).get("level", 1))
	var req_lvl := int(rec.get("min_level", 1))
	if alc_lvl < req_lvl and not is_vespera_trial:
		return {"ok": false, "msg": "Requires Alchemy Lv.%d (currently Lv.%d)." % [req_lvl, alc_lvl]}
	var ings: Dictionary = rec.get("ingredients", {})
	for ik in ings.keys():
		if int(inventory.get(ik, 0)) < int(ings[ik]):
			return {"ok": false, "msg": "Missing %s!" % str(ITEMS_DB.get(ik, {}).get("name", ik))}
	if not can_add_item(recipe_id, 1):
		return {"ok": false, "msg": "Your pack is full! Free up 1 bag slot before brewing."}
	var empty_buckets_back := 0
	for ik in ings.keys():
		var need_q := int(ings[ik])
		consume_item(ik, need_q)
		if ik == "water_bucket":
			empty_buckets_back += need_q
	if empty_buckets_back > 0:
		add_item("wooden_bucket", empty_buckets_back)
	# MMO-balanced double-brew chance (0% portable below Lv.25, +1.5% at Vespera's Brass Alembic, 6.5% hard cap at Lv.99!)
	var dbl_chance := get_alchemy_double_chance(req_lvl, at_apothecaries_table)
	var qty := 2 if (not is_vespera_trial and randf() < dbl_chance) else 1
	add_item(recipe_id, qty)
	if is_vespera_trial:
		flags["vespera_alchemy_stage"] = 2
		save_game()
		state_changed.emit()
		return {"ok": true, "item_id": recipe_id, "name": str(rec["name"]), "qty": qty, "xp": 0, "trial": true}
	var base_xp := int(rec.get("xp", 32))
	var xp_gain := int(round(float(base_xp * qty) * (1.10 if at_apothecaries_table else 1.0)))
	add_skill_xp("alchemy", xp_gain, recipe_id, qty)
	save_game()
	state_changed.emit()
	return {"ok": true, "item_id": recipe_id, "name": str(rec["name"]), "qty": qty, "xp": xp_gain, "trial": false}

func use_alchemy_potion_overworld(item_id: String, target_party_idx: int = 0) -> Dictionary:
	if int(inventory.get(item_id, 0)) <= 0:
		return {"ok": false, "msg": "None left in your pack."}
	var meta: Dictionary = ITEMS_DB.get(item_id, {})
	if not bool(meta.get("alchemy_potion", false)):
		return {"ok": false, "msg": "Not an Alchemy potion."}
	# Overworld utility potions (Warden Mist, Tracker Brew, Aether Lure Elixir)
	var abuff := str(meta.get("alchemy_buff", ""))
	if not abuff.is_empty():
		var dur_s := float(meta.get("buff_dur_s", 360.0)) * (1.20 if is_wearing_skill_cape("alchemy") else 1.0)
		consume_item(item_id, 1)
		active_alchemy_buff = {
			"id": item_id,
			"name": str(meta["name"]),
			"buff_type": abuff,
			"buff_val": float(meta.get("buff_val", 0.10)),
			"buff_label": str(meta.get("buff_label", "Alchemy Effect")),
			"remaining_s": dur_s,
		}
		save_game()
		state_changed.emit()
		return {"ok": true, "msg": "Activated %s — %s (%dm)!" % [str(meta["name"]), str(active_alchemy_buff["buff_label"]), int(round(dur_s / 60.0))]}
	if meta.has("battle_stat_boost") or float(meta.get("battle_bond_bonus", 0.0)) > 0.0:
		return {"ok": false, "msg": "%s is a Combat Potion — use it from your Bag during a Wildkin Battle!" % str(meta["name"])}
	if party.is_empty():
		return {"ok": false, "msg": "Bond with a Wildkin first!"}
	var idx := clampi(target_party_idx, 0, party.size() - 1)
	var wk: Dictionary = party[idx]
	normalize_wildkin(wk)
	var rev_pct := float(meta.get("revive_pct", 0.0))
	if rev_pct > 0.0:
		if int(wk.get("hp", 0)) > 0:
			return {"ok": false, "msg": "%s is still standing — Revival potions are for fainted Wildkin!" % str(wk["name"])}
		consume_item(item_id, 1)
		wk["hp"] = maxi(1, int(round(float(wk["max_hp"]) * rev_pct)))
		if bool(meta.get("cure_all_status", false)):
			wk["status"] = "None"
		save_game()
		state_changed.emit()
		return {"ok": true, "msg": "Revived %s with %s (%d/%d HP)!" % [str(wk["name"]), str(meta["name"]), int(wk["hp"]), int(wk["max_hp"])]}
	# Status remedies (Antidote, Cooling Salve, Focus Drops, Panacea)
	var cur_st := str(wk.get("status", "None"))
	var cure_all := bool(meta.get("cure_all_status", false))
	var cure_list: Array = meta.get("cure_status", [])
	var heal_amt := int(meta.get("heal", 0))
	var did_cure := (cur_st != "None" and (cure_all or cur_st in cure_list))
	var did_heal := (heal_amt > 0 and int(wk["hp"]) > 0 and int(wk["hp"]) < int(wk["max_hp"]))
	if not did_cure and not did_heal:
		return {"ok": false, "msg": "%s doesn't need %s right now." % [str(wk["name"]), str(meta["name"])]}
	consume_item(item_id, 1)
	var notes: Array[String] = []
	if did_cure:
		wk["status"] = "None"
		notes.append("cured %s" % cur_st)
	if did_heal:
		var before := int(wk["hp"])
		wk["hp"] = mini(int(wk["max_hp"]), before + heal_amt)
		notes.append("+%d HP" % (int(wk["hp"]) - before))
	save_game()
	state_changed.emit()
	return {"ok": true, "msg": "Used %s on %s (%s)!" % [str(meta["name"]), str(wk["name"]), ", ".join(notes)]}

# ==============================================================================
# TOWNSFOLK & ROUTE NPC TRAINER CHALLENGERS -> FAVORS -> 24H +1 LVL REMATCHES!
# ==============================================================================
func get_challenger_record(npc_id: String) -> Dictionary:
	if not trainer_challengers.has(npc_id) or typeof(trainer_challengers[npc_id]) != TYPE_DICTIONARY:
		trainer_challengers[npc_id] = {
			"wins": 0,
			"favor_state": "none", # "none" | "offer" | "active"
			"favor_idx": 0,
			"next_battle_unix": 0.0,
		}
	return trainer_challengers[npc_id]

func get_challenger_team_level(npc_id: String) -> int:
	var cfg: Dictionary = TRAINER_CHALLENGER_DB.get(npc_id, {})
	if cfg.is_empty():
		return 2
	var rec := get_challenger_record(npc_id)
	return clampi(int(cfg.get("base_level", 2)) + int(rec.get("wins", 0)), 1, 100)

func get_challenger_battle_gold(npc_id: String) -> int:
	var cfg: Dictionary = TRAINER_CHALLENGER_DB.get(npc_id, {})
	var rec := get_challenger_record(npc_id)
	var wins := int(rec.get("wins", 0))
	return int(cfg.get("base_gold", 40)) + wins * 16

func get_challenger_team(npc_id: String) -> Array[Dictionary]:
	var cfg: Dictionary = TRAINER_CHALLENGER_DB.get(npc_id, {})
	var out: Array[Dictionary] = []
	if cfg.is_empty():
		return out
	var lv := get_challenger_team_level(npc_id)
	var species_arr: Array = cfg.get("team", ["pipmouse"])
	for i in range(species_arr.size()):
		# Second partner starts 1 level lower on early wins, both climb +1 every win up to Lv.100!
		var sp_lv := clampi(lv - (1 if i > 0 and lv > 2 else 0), 1, 100)
		out.append({"species_id": str(species_arr[i]), "level": sp_lv})
	return out

func get_challenger_active_favor(npc_id: String) -> Dictionary:
	var cfg: Dictionary = TRAINER_CHALLENGER_DB.get(npc_id, {})
	if cfg.is_empty():
		return {}
	var favors: Array = cfg.get("favors", [])
	if favors.is_empty():
		return {}
	var rec := get_challenger_record(npc_id)
	var fidx := int(rec.get("favor_idx", 0)) % favors.size()
	return favors[fidx]

func get_challenger_cooldown_remaining_s(npc_id: String) -> float:
	var rec := get_challenger_record(npc_id)
	var nxt := float(rec.get("next_battle_unix", 0.0))
	if nxt <= 0.0:
		return 0.0
	return maxf(0.0, nxt - Time.get_unix_time_from_system())

func is_challenger_favor_ready_to_turn_in(npc_id: String) -> bool:
	var rec := get_challenger_record(npc_id)
	if str(rec.get("favor_state", "none")) != "active":
		return false
	var fav := get_challenger_active_favor(npc_id)
	if fav.is_empty():
		return false
	var ftype := str(fav.get("type", ""))
	if ftype == "item":
		return int(inventory.get(str(fav.get("item_id", "")), 0)) >= int(fav.get("qty", 1))
	elif ftype == "wildkin":
		return not find_deliverable_wildkin_indices(str(fav.get("species_id", ""))).is_empty()
	elif ftype == "fish_size":
		return not find_qualifying_fish_for_favor(str(fav.get("species_id", "")), float(fav.get("min_weight_lb", 1.0))).is_empty()
	return false

func find_deliverable_wildkin_indices(species_id: String) -> Array[int]:
	var out: Array[int] = []
	# Safety guard: NEVER allow handing over your last remaining Wildkin or your chosen starter!
	if party.size() <= 1:
		return out
	for i in range(party.size()):
		var wk: Dictionary = party[i]
		if str(wk.get("species_id", "")) != species_id:
			continue
		if i == 0 and str(wk.get("species_id", "")) == starter_species:
			continue
		if bool(wk.get("is_starter", false)) or bool(wk.get("favorite", false)):
			continue
		out.append(i)
	return out

func find_qualifying_fish_for_favor(species_id: String, min_weight_lb: float) -> Dictionary:
	var best: Dictionary = {}
	for f in caught_fish:
		if str(f.get("species_id", "")) != species_id:
			continue
		var w := float(f.get("weight_lb", 0.0))
		if w >= min_weight_lb:
			# Pick the smallest qualifying fish so we don't accidentally consume a massive personal-best trophy!
			if best.is_empty() or w < float(best.get("weight_lb", 9999.0)):
				best = f
	return best

func get_challenger_marker(npc_id: String) -> String:
	if not TRAINER_CHALLENGER_DB.has(npc_id):
		return ""
	if not starter_chosen or party.is_empty():
		return ""
	if npc_id == "trailwarden_bram" and get_mina_pass_stage() < 3:
		return ""
	var rec := get_challenger_record(npc_id)
	var fst := str(rec.get("favor_state", "none"))
	if fst == "offer":
		return "!"
	if fst == "active":
		return "?" if is_challenger_favor_ready_to_turn_in(npc_id) else "!"
	if get_challenger_cooldown_remaining_s(npc_id) <= 0.0:
		return "battle"
	return ""

func record_challenger_battle_win(npc_id: String) -> Dictionary:
	if not TRAINER_CHALLENGER_DB.has(npc_id):
		return {"offer_favor": false}
	var rec := get_challenger_record(npc_id)
	var new_wins := int(rec.get("wins", 0)) + 1
	rec["wins"] = new_wins
	# Win #1 unlocks their immediate Favor Quest! Then every 4th win (#5, #9, #13...) offers a fresh milestone favor!
	var offer_favor := (new_wins == 1) or ((new_wins - 1) % 4 == 0)
	if offer_favor:
		rec["favor_state"] = "offer"
		rec["favor_idx"] = int((new_wins - 1) / 4)
		rec["next_battle_unix"] = 0.0
	else:
		rec["favor_state"] = "none"
		rec["next_battle_unix"] = Time.get_unix_time_from_system() + TRAINER_REMATCH_COOLDOWN_S
	save_game()
	state_changed.emit()
	return {"offer_favor": offer_favor, "wins": new_wins, "next_level": get_challenger_team_level(npc_id)}

func accept_challenger_favor(npc_id: String) -> void:
	var rec := get_challenger_record(npc_id)
	rec["favor_state"] = "active"
	save_game()
	state_changed.emit()

func complete_challenger_favor(npc_id: String) -> Dictionary:
	var rec := get_challenger_record(npc_id)
	if str(rec.get("favor_state", "")) != "active":
		return {"ok": false, "msg": "No active favor."}
	var fav := get_challenger_active_favor(npc_id)
	var ftype := str(fav.get("type", ""))
	if ftype == "item":
		var iid := str(fav.get("item_id", ""))
		var q := int(fav.get("qty", 1))
		if int(inventory.get(iid, 0)) < q:
			return {"ok": false, "msg": "You don't have the requested item yet!"}
		consume_item(iid, q)
	elif ftype == "wildkin":
		var idxs := find_deliverable_wildkin_indices(str(fav.get("species_id", "")))
		if idxs.is_empty():
			return {"ok": false, "msg": "Bond with a spare %s first (your starter/last Wildkin is always protected)!" % str(SPECIES_DB.get(str(fav.get("species_id", "")), {}).get("name", "Wildkin"))}
		# Hand over the lowest-level spare match!
		var pick_i: int = idxs[0]
		for ci in idxs:
			if int(party[ci].get("level", 1)) < int(party[pick_i].get("level", 1)):
				pick_i = ci
		party.remove_at(pick_i)
	elif ftype == "fish_size":
		var qf := find_qualifying_fish_for_favor(str(fav.get("species_id", "")), float(fav.get("min_weight_lb", 1.0)))
		if qf.is_empty():
			return {"ok": false, "msg": "You haven't caught a big enough fish for this favor yet!"}
		var uid := str(qf.get("uid", ""))
		for i in range(caught_fish.size()):
			if str(caught_fish[i].get("uid", "")) == uid:
				caught_fish.remove_at(i)
				break
		consume_item(str(fav.get("species_id", "")), 1)
	var wins := int(rec.get("wins", 1))
	var reward_gold := 65 + wins * 22
	var shard_id := "lesser_bond_shard" if wins <= 4 else ("radiant_bond_shard" if wins <= 12 else "solara_bond_crystal")
	gold += reward_gold
	add_item(shard_id, 1)
	rec["favor_state"] = "none"
	rec["next_battle_unix"] = Time.get_unix_time_from_system() + TRAINER_REMATCH_COOLDOWN_S
	save_game()
	state_changed.emit()
	return {"ok": true, "gold": reward_gold, "shard_id": shard_id, "shard_name": str(ITEMS_DB[shard_id]["name"]), "turnin": str(fav.get("turnin", "Thank you!"))}

func sell_fish_by_uid(uid: String) -> Dictionary:
	for i in range(caught_fish.size()):
		var f: Dictionary = caught_fish[i]
		if str(f.get("uid", "")) == uid:
			var g := int(f.get("sell_gold", 10))
			caught_fish.remove_at(i)
			gold += g
			_sync_fish_inventory_counts()
			save_game()
			state_changed.emit()
			return {"sold": true, "gold": g, "fish": f}
	return {"sold": false, "gold": 0}

func sell_one_regular_fish(species_id: String) -> Dictionary:
	# Sell the lightest regular fish of this species first (keeping your heaviest & all trophies!)
	var best_idx := -1
	var min_w := 999999.0
	for i in range(caught_fish.size()):
		var f: Dictionary = caught_fish[i]
		if str(f.get("species_id", "")) == species_id and not bool(f.get("is_trophy", false)):
			var w := float(f.get("weight_lb", 0.0))
			if w < min_w:
				min_w = w
				best_idx = i
	if best_idx < 0:
		return {"sold": false, "gold": 0}
	var sold_f: Dictionary = caught_fish[best_idx]
	var g := int(sold_f.get("sell_gold", 10))
	caught_fish.remove_at(best_idx)
	gold += g
	_sync_fish_inventory_counts()
	save_game()
	state_changed.emit()
	return {"sold": true, "gold": g, "fish": sold_f}

func sell_regular_fish_species(species_id: String) -> Dictionary:
	var kept: Array[Dictionary] = []
	var count := 0
	var total_g := 0
	for f in caught_fish:
		if str(f.get("species_id", "")) == species_id and not bool(f.get("is_trophy", false)):
			count += 1
			total_g += int(f.get("sell_gold", 10))
		else:
			kept.append(f)
	if count <= 0:
		return {"count": 0, "gold": 0}
	caught_fish = kept
	gold += total_g
	_sync_fish_inventory_counts()
	save_game()
	state_changed.emit()
	return {"count": count, "gold": total_g}

func sell_all_regular_fish() -> Dictionary:
	var kept: Array[Dictionary] = []
	var count := 0
	var total_g := 0
	for f in caught_fish:
		if not bool(f.get("is_trophy", false)):
			count += 1
			total_g += int(f.get("sell_gold", 10))
		else:
			kept.append(f)
	if count <= 0:
		return {"count": 0, "gold": 0}
	caught_fish = kept
	gold += total_g
	_sync_fish_inventory_counts()
	save_game()
	state_changed.emit()
	return {"count": count, "gold": total_g}

func get_timber_summary() -> Dictionary:
	var count := 0
	var total_gold := 0
	for item_id in inventory.keys():
		var qty := int(inventory[item_id])
		if qty <= 0 or not ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = ITEMS_DB[item_id]
		if str(meta.get("kind", "")) == "log":
			var sv := int(meta.get("sell", 0))
			if sv > 0:
				count += qty
				total_gold += sv * qty
	return {"count": count, "gold": total_gold}

func sell_all_timber() -> Dictionary:
	var count := 0
	var total_g := 0
	var to_erase: Array[String] = []
	for item_id in inventory.keys():
		var qty := int(inventory[item_id])
		if qty <= 0 or not ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = ITEMS_DB[item_id]
		if str(meta.get("kind", "")) == "log":
			var sv := int(meta.get("sell", 0))
			if sv > 0:
				count += qty
				total_g += sv * qty
				to_erase.append(str(item_id))
	if count <= 0:
		return {"count": 0, "gold": 0}
	for lid in to_erase:
		inventory.erase(lid)
	gold += total_g
	save_game()
	state_changed.emit()
	return {"count": count, "gold": total_g}

func get_harvest_summary() -> Dictionary:
	var count := 0
	var total_gold := 0
	for item_id in inventory.keys():
		var qty := int(inventory[item_id])
		if qty <= 0 or not ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = ITEMS_DB[item_id]
		if str(meta.get("kind", "")) == "harvest" or bool(meta.get("harvest_produce", false)):
			var sv := int(meta.get("sell", 0))
			if sv > 0:
				count += qty
				total_gold += sv * qty
	return {"count": count, "gold": total_gold}

func sell_all_harvest() -> Dictionary:
	var count := 0
	var total_g := 0
	var to_erase: Array[String] = []
	for item_id in inventory.keys():
		var qty := int(inventory[item_id])
		if qty <= 0 or not ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = ITEMS_DB[item_id]
		if str(meta.get("kind", "")) == "harvest" or bool(meta.get("harvest_produce", false)):
			var sv := int(meta.get("sell", 0))
			if sv > 0:
				count += qty
				total_g += sv * qty
				to_erase.append(str(item_id))
	if count <= 0:
		return {"count": 0, "gold": 0}
	for hid in to_erase:
		inventory.erase(hid)
	gold += total_g
	save_game()
	state_changed.emit()
	return {"count": count, "gold": total_g}

func get_mining_summary() -> Dictionary:
	var count := 0
	var total_gold := 0
	for item_id in inventory.keys():
		var qty := int(inventory[item_id])
		if qty <= 0 or not ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = ITEMS_DB[item_id]
		if bool(meta.get("mining_loot", false)) or str(meta.get("kind", "")) in ["ore", "gem"]:
			var sv := int(meta.get("sell", 0))
			if sv > 0:
				count += qty
				total_gold += sv * qty
	return {"count": count, "gold": total_gold}

func sell_all_mining() -> Dictionary:
	var count := 0
	var total_g := 0
	var to_erase: Array[String] = []
	for item_id in inventory.keys():
		var qty := int(inventory[item_id])
		if qty <= 0 or not ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = ITEMS_DB[item_id]
		if bool(meta.get("mining_loot", false)) or str(meta.get("kind", "")) in ["ore", "gem"]:
			var sv := int(meta.get("sell", 0))
			if sv > 0:
				count += qty
				total_g += sv * qty
				to_erase.append(str(item_id))
	if count <= 0:
		return {"count": 0, "gold": 0}
	for mid in to_erase:
		inventory.erase(mid)
	gold += total_g
	save_game()
	state_changed.emit()
	return {"count": count, "gold": total_g}

func get_cooked_summary() -> Dictionary:
	var count := 0
	var total_gold := 0
	for item_id in inventory.keys():
		var qty := int(inventory[item_id])
		if qty <= 0 or not ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = ITEMS_DB[item_id]
		if bool(meta.get("cooked_food", false)) or str(meta.get("kind", "")) == "food":
			var sv := int(meta.get("sell", 0))
			if sv > 0:
				count += qty
				total_gold += sv * qty
	return {"count": count, "gold": total_gold}

func sell_all_cooked() -> Dictionary:
	var count := 0
	var total_g := 0
	var to_erase: Array[String] = []
	for item_id in inventory.keys():
		var qty := int(inventory[item_id])
		if qty <= 0 or not ITEMS_DB.has(item_id):
			continue
		var meta: Dictionary = ITEMS_DB[item_id]
		if bool(meta.get("cooked_food", false)) or str(meta.get("kind", "")) == "food":
			var sv := int(meta.get("sell", 0))
			if sv > 0:
				count += qty
				total_g += sv * qty
				to_erase.append(str(item_id))
	if count <= 0:
		return {"count": 0, "gold": 0}
	for cid in to_erase:
		inventory.erase(cid)
	gold += total_g
	save_game()
	state_changed.emit()
	return {"count": count, "gold": total_g}

func get_kael_starter_species() -> String:
	match starter_species:
		"blazeling": return "finspark"
		"bramblet": return "blazeling"
		"finspark": return "bramblet"
		_: return "finspark"

func get_active_quest_text() -> String:
	if not starter_chosen:
		if bool(flags.get("seen_guildhall_cutscene", false)):
			return "Reach out to Bramblet, Blazeling, or Finspark inside the Guildhall — they're drawn to your glowing stone!"
		return "A crash echoed from the NW Warden's Guildhall — hurry inside to check on Guildmaster Aldric!"
	if not bool(flags.get("warned_bram_r1", false)):
		return "Train your Wildkin around Sunmeadow, then head north into Whispering Timberland to warn Trailwarden Bram about Vex's scouts!"
	if not bool(flags.get("checked_hunters_camp_r1", false)):
		return "Visit Huntsman Dain at the NE Hunters' Camp in Whispering Timberland to report Bram's warning!"
	var mp_q := get_mina_pass_stage()
	if mp_q == 1:
		if is_party_ready_for_northern_pass():
			return "Your team of Wildkin is ready! Speak to Huntsman Dain at the NE Hunters' Camp to send Ranger Mina ahead!"
		return "Train a Wildkin in your party to Lv. 5 (currently Lv. %d/5), then return to Huntsman Dain at the NE Hunters' Camp!" % get_highest_party_wildkin_level()
	if mp_q == 2:
		return "Follow Ranger Mina through the North Archway Gate into the Verdant Highlands and back her up at the East Syndicate Camp!"
	var hs_q := get_highland_shrine_stage()
	if mp_q >= 3 and hs_q == 0:
		return "Inspect the Syndicate Field Ledger left on the East Camp table in the Verdant Highlands!"
	if hs_q == 1:
		return "Report what you read in the Syndicate Field Ledger to Guildmaster Aldric inside Sunmeadow Guildhall!"
	if hs_q == 2:
		return "Inspect the Ancient Solara Waystone Shrine on the western bluff of the Verdant Highlands!"
	if not has_any_fishing_rod():
		if bool(flags.get("found_brass_reel", false)):
			return "Return the Heirloom Brass Reel to Angler Barnaby at the West Riverbank!"
		if bool(flags.get("barnaby_rod_quest_started", false)):
			return "Find Angler Barnaby's lost Brass Reel along the southern riverbank meadow!"
		return "Explore Sunmeadow & the surrounding routes, train your skills, or speak with Angler Barnaby for a Fishing Rod!"
	return "Explore Sunmeadow, Whispering Timberland, Willowmist Riverway & Amberleaf Foothills — train your Wildkin and level up your skills!"

const RIGHT_FACING_BATTLE_SPRITES: Array[String] = [
	"blazeling", "nibblefin", "morphkin", "pipmouse", "twigsprout", "dewsnail",
	"surgefang", "canopyrex", "pebblite",
	"fieldlark", "bramblehare",
	"skycrest", "briarstride", "crestfin", "prismalix", "solaprism",
]

const TINY_BATTLE_SPECIES: Array[String] = [
	"peepchick", "pipmouse", "dewsnail", "fluffseed", "puddletad", "twigsprout", "cottontuft", "pebblite",
	"echowing", "glimmole", "lumenmoth",
]

func should_flip_battle_sprite(species_id: String, want_right: bool) -> bool:
	var naturally_right := species_id in RIGHT_FACING_BATTLE_SPRITES
	return (not naturally_right) if want_right else naturally_right

func type_multiplier(move_type: String, target_type: String) -> float:
	if move_type == "Grass":
		if target_type in ["Water", "Earth"]: return 2.0
		if target_type in ["Fire", "Flying", "Grass", "Bug"]: return 0.5
	elif move_type == "Water":
		if target_type in ["Fire", "Earth"]: return 2.0
		if target_type in ["Grass", "Water"]: return 0.5
	elif move_type == "Fire":
		if target_type in ["Grass", "Frost", "Bug"]: return 2.0
		if target_type in ["Water", "Earth", "Fire"]: return 0.5
	elif move_type == "Flying":
		if target_type in ["Grass", "Bug"]: return 2.0
		if target_type == "Earth": return 0.5
	elif move_type == "Bug":
		if target_type in ["Grass", "Aether"]: return 2.0
		if target_type in ["Fire", "Flying", "Earth"]: return 0.5
	elif move_type == "Earth":
		if target_type in ["Fire", "Flying", "Frost", "Bug"]: return 2.0
		if target_type in ["Grass", "Earth"]: return 0.5
	elif move_type == "Frost":
		if target_type in ["Grass", "Flying", "Earth"]: return 2.0
		if target_type in ["Fire", "Water", "Frost"]: return 0.5
	return 1.0

# ==============================================================================
# VERSIONED JSON SAVE / LOAD (user:// + GitHub Dev-Synced Account Mirror)
# ==============================================================================
func _get_dev_sync_abs_path() -> String:
	if OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web"):
		return ""
	var abs_path := ProjectSettings.globalize_path(DEV_SYNC_SAVE_PATH)
	if abs_path.is_empty() or abs_path.begins_with("res://"):
		return ""
	if not DirAccess.dir_exists_absolute(abs_path.get_base_dir()):
		return ""
	return abs_path

func _read_save_dict(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	return {}

func _get_save_timestamp(path: String, data: Dictionary) -> float:
	var ts := float(data.get("saved_at_unix", 0.0))
	if ts > 0.0:
		return ts
	return float(FileAccess.get_modified_time(path))

func has_save() -> bool:
	if FileAccess.file_exists(SAVE_PATH):
		return true
	var dev_path := _get_dev_sync_abs_path()
	return not dev_path.is_empty() and FileAccess.file_exists(dev_path)

func register_active_player(p: Node3D, is_interior: bool, floor_cb: Callable = Callable()) -> void:
	_active_player_node = p
	_active_player_is_interior = is_interior
	_active_interior_floor_cb = floor_cb

func clear_active_player() -> void:
	_active_player_node = null
	_active_player_is_interior = false
	_active_interior_floor_cb = Callable()

func sync_live_player_transform() -> void:
	if _active_player_node == null or not is_instance_valid(_active_player_node):
		return
	if _active_player_node.has_method("get_facing_yaw"):
		saved_facing_yaw = float(_active_player_node.call("get_facing_yaw"))
	if _active_player_is_interior:
		saved_interior_pos = _active_player_node.global_position
		has_saved_interior_pos = true
		if _active_interior_floor_cb.is_valid():
			saved_interior_floor = maxi(1, int(_active_interior_floor_cb.call()))
	else:
		return_world_pos = _active_player_node.global_position
		has_saved_world_pos = true
		current_interior_id = ""
		has_saved_interior_pos = false

const STORAGE_CHEST_MAX_SLOTS: int = 50
var storage_chest: Dictionary = {} # item_id -> qty (max 50 unique stackable slots!)
var obtained_books: Array[String] = [] # Collected & read Solara lore books & letters
var searched_containers: Dictionary = {} # container_id -> true (strict one-time world loot guard!)

const BOOKS_DB: Dictionary = {
	"chronicles_of_solara": {
		"id": "chronicles_of_solara",
		"title": "Chronicles of the Waystones",
		"author": "Archivist Maelen of Highcrest (Third Age)",
		"category": "Ancient History",
		"cover_style": "sapphire",
		"cover_col": Color(0.18, 0.28, 0.46),
		"pages": [
			"Chapter I — The Quiet Anchors\n\nLong before timber cottages lined the banks of Sunmeadow River, the ancient Waystones stood sentinel at the crossroads of Solara. Each monolith hums along hidden ley currents beneath the soil, calming storms and guiding travelers safely home.",
			"For generations, villagers gathered beside the Sunmeadow Waystone whenever a youth turned eighteen — the traditional Rite of the Warden. On that day, young Wardens receive their first Bond Crystal and step beyond the hedgerows to walk with Wildkin.",
			"Chapter II — The Bond Crystal\n\nA Bond Crystal is neither trap nor cage. Carved from resonant Waystone quartz, it rings at the exact harmonic pitch of a Wildkin's spirit. Basic quartz shards suffice for gentle meadow kin, while stronger, higher-grade crystals are needed to attune older or elusive creatures.",
			"Those who treat Wildkin with patience and courage find their bonds deepening with every mile traveled. Ancient chronicles whisper that certain Heirloom Crystals carry an echo of the Wardens who held them before.",
			"Chapter III — The Sky Fracture\n\nOlder annals warn that whenever the Waystones hum unprompted beneath a calm sky, something sleeping beyond the northern frontiers has stirred. Wardens are urged to keep their wits sharp across every woodland trail and valley pass."
		],
	},
	"wildkin_field_compendium": {
		"id": "wildkin_field_compendium",
		"title": "Field Compendium of Wildkin",
		"author": "Naturalist Clara Vance (Solara Guild)",
		"category": "Wildkin Study",
		"cover_style": "emerald",
		"cover_col": Color(0.20, 0.40, 0.24),
		"pages": [
			"Chapter I — Elemental Harmony\n\nEvery Wildkin in Solara draws strength from nature's elements: Fire, Water, Grass, Bug, Flying, Earth, and Normal. Fire scorches Grass and Bug, Water douses Fire, Grass roots deep through Water and Earth, and Bug thrives against Grass.",
			"Flying Wildkin strike swiftly from above against Grass and Bug foes, while Earth Wildkin endure heavy blows and shatter Fire attackers. Normal Wildkin rely on pure grit, speed, and versatile physical techniques.",
			"Chapter II — Natural Leans & Instincts\n\nNo two Wildkin of the same species grow identically. Each creature carries a subtle Natural Lean — such as Fierce, Sturdy, Swift, or Spirited — shifting its strengths in battle, alongside an innate Bond Instinct that awakens as your bond deepens.",
			"Chapter III — Rare & Elite Sightings\n\nWhile common woodland Wildkin roam freely across the starter meadows, sharp-eyed travelers occasionally spot elusive species like the solitary Pyrofox, the heavy-armored Pebblite, or the mysterious Morphkin — requiring Fine, Radiant, or Sovereign Bond Crystals to attune reliably.",
			"Rarest of all are Elite Wildkin — sighted perhaps once in five thousand encounters. Marked by radiant forms, heightened vitality, and signature Level 50 arts, an Elite partner is the pride of any Warden's lifelong journey."
		],
	},
	"parents_letter": {
		"id": "parents_letter",
		"title": "Mom & Dad's Sealed Letter",
		"author": "Mom & Dad",
		"category": "Handwritten Letter",
		"cover_style": "letter",
		"cover_col": Color(0.50, 0.30, 0.16),
		"pages": [
			"To our dearest child,\n\nIf Clara and Harlan have finally handed you this letter, then you've reached the day you're old enough to earn your Bonding Rite and set out into Solara on your own — just as we asked them to wait for — and we wish more than anything in Solara that we could be standing beside you today.\n\nWe asked them to keep a small pouch of 100 Gold and a few road supplies safe with this letter until the day you left home as a Warden. Clara and Harlan promised to love and raise you alongside Kael like brothers, and we know you'll have grown up in the warmest home we could ever ask for.",
			"The morning we left, we placed our family's strange glowing crystal into your keeping. If you still have it safe after all these years, then it is finally time you knew where it truly came from.\n\nLong before you were born, your mother's parents were relic archaeologists who traveled the farthest corners of Solara searching ancient ruins for rare crystals. Most scholars insisted a crystal like this one was only a myth — until your grandparents unearthed it deep beneath an overgrown sanctuary and passed it down through our family.",
			"Your mother grew up enchanted by their stories and took up the very same calling her mother held before her — exploring ancient mysteries, forgotten ruins, and rare crystals across the realm. Your father fell in love with those expeditions almost from the day we met, and joined her down every trail.\n\nWhen we uncovered signs of an old disturbance stirring north of the Waystones, we knew we had to follow the trail before it could ever reach Sunmeadow. Leaving the crystal with you was the only way we knew to keep it out of the wrong hands — and keep you safe.",
			"Keep that crystal close, trust your instincts, and grow strong in Sunmeadow first. Learn the ways of the woods, the rivers, and the hearth, and look out for Kael just as he'll look out for you.\n\nIf we haven't made it home by the time you read these words, know that we never stopped loving you — and that wherever our trail took us, we were always proud of the person you'd become.\n\nWith all our love,\nMom & Dad"
		],
	},
	"syndicate_field_ledger": {
		"id": "syndicate_field_ledger",
		"title": "Syndicate Field Ledger",
		"author": "Scout Vane — Syndicate Survey Unit",
		"category": "Field Journal",
		"cover_style": "red",
		"cover_col": Color(0.46, 0.14, 0.12),
		"pages": [
			"Day 2 — East Highland Camp\n\nEstablished forward camp overlooking the steaming turquoise springs per Commander Vex's directive. The Sunmeadow Ranger nearly slipped past our perimeter before Nyx and I cornered her Wildkin near the ridge.\n\nEquipment note: Two siphon pylons calibrated. Still unable to pierce the outer ward of the ancient stone shrine across the upper timber bridge.",
			"Day 4 — Verdant Highlands\n\nThe ancient shrine across the turquoise springs hums at the same harmonic frequency recorded near Sunmeadow. Without the missing crystal, our siphon arrays barely scratch its ward.\n\nMargin note (Vex's ember seal): 'Readings place the crystal somewhere in or near Sunmeadow.'",
			"Standing Orders — Priority Urgent\n\nIntercept anyone traveling north out of the Sunmeadow area and check them for the crystal. Seal the upper bridge approach and report at once to Lieutenant Cael at the Deep Highlands watchpost.\n\nDo not let the Guild reach the Highland Shrine before Commander Vex arrives.\n\n— Ember Seal of Commander Vex"
		],
	},
	"book_ember_smith": {
		"id": "book_ember_smith",
		"title": "The Ember-Smith of Cinderfall",
		"author": "Scribe Torin Ashfell",
		"category": "Solara Legend",
		"cover_style": "red",
		"cover_col": Color(0.52, 0.20, 0.16),
		"skill_xp_skill": "kindling",
		"skill_xp_amount": 450,
		"pages": [
			"In the old foothills east of Sunmeadow once lived a blacksmith named Halden who refused to burn living timber in his forge. Instead, he shared his hearth with a tiny wounded Blazeling he had sheltered through a winter blizzard.",
			"Each dawn, the Blazeling breathed a single steady ribbon of golden fire into Halden's crucible. In return, the smith baked sweet sunapples in the cooling ashes and forged bells whose chime could calm startled mountain deer.",
			"When a landslide sealed the Cinderfall mine with six villagers inside, Halden and his now-evolved partner melted through six feet of fallen granite in a single night. Travelers still claim that on warm autumn evenings, you can hear Halden's bronze bells ringing softly across the amber ridges."
		],
	},
	"book_willow_lanterns": {
		"id": "book_willow_lanterns",
		"title": "Lanterns Along the Willowmist",
		"author": "Bard Elowen of Willowbrook",
		"category": "Folk Tale",
		"cover_style": "emerald",
		"cover_col": Color(0.18, 0.38, 0.24),
		"skill_xp_skill": "woodcutting",
		"skill_xp_amount": 450,
		"pages": [
			"Every autumn when mist settles thick over Willowmist Riverway, old ferrymen hang paper lanterns dipped in golden beeswax from the lowest willow boughs. Young travelers assume the lanterns are merely for guiding boats to shore.",
			"Yet the eldest woodcutters tell a gentler story: centuries ago, a lost child followed glowing blue fireflies down the fogbound bank, only to discover they were the luminous tail-sparks of a school of Puddletads leading her safely back to the wooden bridge.",
			"Since that autumn, the villagers light the willow lanterns once a year to thank the river Wildkin — and anyone who leaves a crumb of sweet bread beside the bridge rails is said to fish with calm waters all winter long."
		],
	},
	"book_waystone_riddle": {
		"id": "book_waystone_riddle",
		"title": "The Seventh Waystone Riddle",
		"author": "Magister Veyra Solis",
		"category": "Arcane Treatise",
		"cover_style": "sapphire",
		"cover_col": Color(0.16, 0.24, 0.44),
		"skill_xp_skill": "alchemy",
		"skill_xp_amount": 450,
		"pages": [
			"Every valley map of Solara charts six great Waystones forming a tranquil ring around the central lowlands. Yet survey records from the Second Age repeatedly mention a seventh resonant pulse — heard only during eclipses and heavy summer storms.",
			"When three Guild surveyors triangulated the faint harmonic chime from Amberleaf Peak and Whispering Ridge, their compasses pointed neither to a village nor a ruin, but directly beneath the deep northern pass.",
			"I leave this treatise incomplete for whichever curious Warden finds it next: listen closely whenever your Bond Crystal rings on its own. The Waystones do not merely mark roads — they remember who built them."
		],
	},
	"book_crimson_angler": {
		"id": "book_crimson_angler",
		"title": "Memoirs of the Crimson Angler",
		"author": "Captain Corvus Brightwater",
		"category": "Travel Journal",
		"cover_style": "vellum",
		"cover_col": Color(0.56, 0.44, 0.30),
		"skill_xp_skill": "fishing",
		"skill_xp_amount": 450,
		"pages": [
			"Day 14 — Sunmeadow Bend:\nNever trust an angler who claims fish bite best at noon. The wisest silver trout rise just as morning mist lifts off the reeds, and the biggest sturgeon lurk in deep eddies where willow roots overhang the bank.",
			"Day 29 — The Crimson Salmon:\nFor three seasons I chased a scarred Crimson Salmon along the eastern rapids. Ordinary bread crumbs earned nothing but a mocking flick of its tail — until an old trapper taught me to set a reed frog trap by the reeds at dusk.",
			"Day 31:\nWhen the salmon finally struck, the fight lasted half an hour down both banks. I measured her at forty-two inches, sketched her crimson scales in this very margin, and released her back into the foam. Some trophies belong to the river."
		],
	},
	"book_frostpeak_journal": {
		"id": "book_frostpeak_journal",
		"title": "Frostpeak Expedition Journal",
		"author": "Cartographer Bramwell Vance",
		"category": "Expedition Log",
		"cover_style": "vellum",
		"cover_col": Color(0.48, 0.44, 0.38),
		"pages": [
			"Entry IV — Above the Timberline:\nOur pack mules balked at the frozen shale ridge today, yet our guide's sturdy Pebblite trotted up the scree without a single slip, nudging loose rocks aside to clear a path for our boots.",
			"Entry IX — Crystal Cavern:\nBeneath an overhang of blue ice we discovered raw quartz seams humming with the exact frequency of Solara's Waystones. Even our lantern flames bent gently toward the cavern walls as though pulled by a quiet tide.",
			"Entry XII — Turning Back:\nWinter storms closed the upper pass before we could map the valley beyond. I sealed my rough sketches inside my saddlebag — should this journal ever drift south to Sunmeadow, tell the Guild the northern peaks hold far more than snow."
		],
	},
	"book_bramble_fable": {
		"id": "book_bramble_fable",
		"title": "The Fox and the Bramble-Thorn",
		"author": "Storyteller Maren-the-Elder",
		"category": "Solara Fable",
		"cover_style": "emerald",
		"cover_col": Color(0.22, 0.40, 0.22),
		"pages": [
			"Once a proud crimson Pyrofox boasted to all the meadow that no creature could outrun her fiery paws. A small Bramblet, curled quietly beneath a sunberry bush, merely smiled and offered a race to the top of Whispering Hill.",
			"The Pyrofox sprinted ahead in a blaze of sparks, pausing twice to chase butterflies and once to admire her reflection in a woodland pond. Meanwhile, the Bramblet crept steadily along the shaded root paths without wasting a single breath.",
			"When the Pyrofox arrived panting at the summit, the Bramblet was already sharing wild sunberries with a flock of Peepchicks. From that day on, village elders tell young Wardens: speed wins a sprint, but steady roots win the valley."
		],
	},
	"book_starlight_mariner": {
		"id": "book_starlight_mariner",
		"title": "Charts of the Starlight Mariner",
		"author": "Navigator Lyra Tideborn",
		"category": "Celestial Lore",
		"cover_style": "sapphire",
		"cover_col": Color(0.14, 0.22, 0.42),
		"pages": [
			"Sailors of the Southern Reach do not steer by sun alone. Three constellations govern Solara's seasons: the Ember Stag of summer, the Silver Heron of autumn, and the Sleeping Wyrm that circles low over the northern mountains each winter.",
			"On cloudless nights when the Heron's brightest star aligns above Sunmeadow River, water surfaces take on an unmistakable silver-blue shimmer. Old fishermen swear rare crystal-scaled fish rise to the surface under that very star.",
			"Keep this chart dry and folded inside your pack. Whether you navigate tall timberlands or open coast, the sky above Solara never forgets the way home."
		],
	},
	"book_ironbark_ballad": {
		"id": "book_ironbark_ballad",
		"title": "Ballad of the Ironbark Woods",
		"author": "Forester Garrick's Grandfather",
		"category": "Woodland Verse",
		"cover_style": "emerald",
		"cover_col": Color(0.20, 0.34, 0.20),
		"pages": [
			"Strike true, young axe, but spare the root,\nLeave sapling green beneath your boot;\nFor every Ironbark you fell,\nPlant two fresh acorns in the dell.",
			"The birch stands silver, straight, and tall,\nThe willow weeps beside the fall,\nThe ancient yew remembers kings,\nAnd Aetherwood in moonlight sings.",
			"So keep your edge both keen and clean,\nRespect the shadows of the green,\nAnd Solara's woods from hill to glen\nWill shelter Wardens again."
		],
	},
	"book_hollow_crown": {
		"id": "book_hollow_crown",
		"title": "The Sovereign Without a Crown",
		"author": "Chronicler Aldous of Oakhaven",
		"category": "Historical Fiction",
		"cover_style": "red",
		"cover_col": Color(0.48, 0.18, 0.16),
		"pages": [
			"Three hundred years ago, a young prince of Oakhaven grew weary of marble halls and courtly decrees. One midsummer eve he left his golden circlet on the council table, slipped on a woolen cloak, and walked west with nothing but a walking stick and a Basic Bond Crystal.",
			"For seven years he worked as an ordinary miller's hand, fisherman, and woodcutter across Solara's quiet villages. Nobody knew his name, yet everywhere he passed he mended broken bridges, planted orchards, and mediated quarrels with gentle humor.",
			"When he finally returned to Oakhaven, the people begged him to wear the crown once more. He melted the gold down to forge a Waystone lantern for the town gate instead, declaring that a true sovereign walks beside the people, never above them."
		],
	},
	"book_solara_hearth_tales": {
		"id": "book_solara_hearth_tales",
		"title": "Tales Around the Sunmeadow Hearth",
		"author": "Collected Village Elders",
		"category": "Short Stories",
		"cover_style": "vellum",
		"cover_col": Color(0.54, 0.42, 0.28),
		"skill_xp_skill": "cooking",
		"skill_xp_amount": 450,
		"pages": [
			"Story I — The Baker's Missing Pie:\nOne summer morning Baker Talia set three warm Sunapple Pies on her windowsill to cool, only to return five minutes later to find three neat pawprints of cinnamon leading straight toward the fountain.",
			"Everyone suspected a cheeky Ringkit from the eastern woods — until the town spotted Barley the Barn Dog fast asleep beneath the willow tree with bright red sunapple jam smeared squarely across his nose.",
			"Story II — The Whispering Millstone:\nWhenever Miller Pip grinds the first harvest of autumn wheat, children press their ears to the millhouse wall and swear the turning wheel hums an old lullaby. Pip just laughs, hands them warm buttered hearth bread, and says good grain always sings when it's happy."
		],
	},
	# Keeper Orin's 2nd-Floor Grand Library — 8 Rare Skill Tomes (+1,000 Skill XP each upon reading to the final page!)
	"tome_skill_woodcutting": {
		"id": "tome_skill_woodcutting",
		"title": "Grain & Timber: The Woodsman's Codex",
		"author": "Master Forester Halvard",
		"category": "Skill Tome • Woodcutting",
		"cover_style": "emerald",
		"cover_col": Color(0.24, 0.36, 0.18),
		"skill_xp_skill": "woodcutting",
		"skill_xp_amount": 1000,
		"orin_library_tome": true,
		"pages": [
			"Chapter I — Reading the Bark:\nEvery veteran woodcutter knows an axe does half the work and patience does the rest. Before taking your first swing at a Meadow Birch or Valley Oak, trace the natural lean of the crown and notch the falling side clean at waist height.",
			"Chapter II — Rhythm Over Force:\nA rushed chop bites too shallow and jars the wrists. Plant your boots shoulder-width apart, let the weight of the steel fall through the grain, and listen for the hollow crack that tells you the heartwood is ready to yield.",
			"Chapter III — Rare Timber & Nests:\nHigher-grade steel cuts cleanly through Silver Willow, Highland Pine, and Ironbark alike — and keep an eye on the upper boughs as a trunk comes down. Birds aren't the only travelers who leave strange keepsakes tangled in the canopy."
		],
	},
	"tome_skill_fishing": {
		"id": "tome_skill_fishing",
		"title": "Currents & Corks: Solara Angling Lore",
		"author": "Captain Corvus Brightwater",
		"category": "Skill Tome • Fishing",
		"cover_style": "sapphire",
		"cover_col": Color(0.14, 0.30, 0.48),
		"skill_xp_skill": "fishing",
		"skill_xp_amount": 1000,
		"orin_library_tome": true,
		"pages": [
			"Chapter I — Watching the Ripples:\nCalm mirror water rarely hides big fish. Look instead for dimpled rings beside mossy stones, overhanging willow shade, and the tail-end of bridge eddies where insects drift downcurrent.",
			"Chapter II — Matching Bait to Water:\nRiver worms and crickets tempt quick perch and trout, while live river frogs and honeyed grubs draw trophy bass and stubborn river salmon up from the deep pools.",
			"Chapter III — Patience on the Line:\nWhen a lunker strikes, never yank blind against its first run. Let a sturdy rod bend and tire the fish along the bank — the heaviest trophies belong to anglers with calm hands."
		],
	},
	"tome_skill_harvesting": {
		"id": "tome_skill_harvesting",
		"title": "The Green-Thumb Herbal of Sunmeadow",
		"author": "Botanist Lyra Dewleaf",
		"category": "Skill Tome • Harvesting",
		"cover_style": "emerald",
		"cover_col": Color(0.18, 0.44, 0.24),
		"skill_xp_skill": "harvesting",
		"skill_xp_amount": 1000,
		"orin_library_tome": true,
		"pages": [
			"Chapter I — Cutting Without Bruising:\nA sharp crescent sickle slices cleanly above the leaf node, keeping berry brambles and wild mint healthy so they regrow thick and fragrant for the next season.",
			"Chapter II — Shade Fungi & High Blooms:\nChanterelles and twilight glowcaps hide along damp roots and shaded boulder edges, while golden lavender and rare aetherbloom open brightest along sunlit foothill ridges.",
			"Chapter III — From Basket to Kettle:\nFreshly harvested herbs power both campfire cooking and apothecary distillation alike. Always inspect hollow fallen logs too — fishermen pay well for meadow crickets and river worms."
		],
	},
	"tome_skill_mining": {
		"id": "tome_skill_mining",
		"title": "Veins Beneath the Foothills",
		"author": "Master Delver Brokk Stonebrow",
		"category": "Skill Tome • Mining",
		"cover_style": "vellum",
		"cover_col": Color(0.42, 0.36, 0.30),
		"skill_xp_skill": "mining",
		"skill_xp_amount": 1000,
		"orin_library_tome": true,
		"pages": [
			"Chapter I — Sounding the Stone:\nTap a cliff face gently with the flat of your pickaxe before swinging hard. Copper and tin ring dull and warm, iron strikes crisp, and hollow crystal pockets hum like a quiet bell.",
			"Chapter II — Reading Fracture Lines:\nNever hammer straight into solid granite. Wedge the pick tip into natural seam cracks so whole chunks of ore break free in half the strokes.",
			"Chapter III — Uncut Gems:\nDeep inside silver, gold, and high-ridge veins lie uncut sunquartz, sapphires, and amethysts — prized equally by jewelers and master alchemists brewing apex elixirs."
		],
	},
	"tome_skill_hunting": {
		"id": "tome_skill_hunting",
		"title": "Silent Steps: The Valley Tracker's Guide",
		"author": "Ranger Aldwin Swiftarrow",
		"category": "Skill Tome • Hunting",
		"cover_style": "red",
		"cover_col": Color(0.44, 0.24, 0.14),
		"skill_xp_skill": "hunting",
		"skill_xp_amount": 1000,
		"orin_library_tome": true,
		"pages": [
			"Chapter I — Moving With the Wind:\nRabbits bolt at a heavy bootstep and deer listen to every snapping twig. Crouch low (Ctrl or C) as you crest a glade, stay behind timber cover, and wait for the quarry to lower its head to graze.",
			"Chapter II — Clean Shots & Pelts:\nA well-timed bow release from steady range preserves pristine pelts, thick hides, and unbroken antlers, fangs, and claws — worth far more at market and in apothecary brews.",
			"Chapter III — Snares & Rare Legends:\nBaited traps work while you explore nearby trails. Keep your eyes sharp for pale Ghost Stags and rare white woodland quarry — sightings happen only once in a blue moon."
		],
	},
	"tome_skill_cooking": {
		"id": "tome_skill_cooking",
		"title": "Golden Crusts & Campfire Kettles",
		"author": "Chef Marigold of Sunmeadow",
		"category": "Skill Tome • Cooking",
		"cover_style": "vellum",
		"cover_col": Color(0.56, 0.34, 0.14),
		"skill_xp_skill": "cooking",
		"skill_xp_amount": 1000,
		"orin_library_tome": true,
		"pages": [
			"Chapter I — Knowing Your Coals:\nRoaring yellow flames char the outside of a trout before the center warms. Cook over glowing orange coals or a steady cast-iron hearth stove to turn fresh ingredients into golden-brown dishes.",
			"Chapter II — Food & Drink Together:\nA hearty roasted meal sharpens your gathering hands while a warm spiced cider or herbal tea restores energy and battle XP — experienced Wardens always pair both before a long trek.",
			"Chapter III — Mastering the Pantry:\nFreshly milled wheat flour from the Windmill, farmhouse eggs, butter, and wild honey unlock pies, custards, and trail rations that Baker Talia gladly buys right off the hearth."
		],
	},
	"tome_skill_kindling": {
		"id": "tome_skill_kindling",
		"title": "Spark, Tinder & Hearth Warmth",
		"author": "Emberkeeper Torin",
		"category": "Skill Tome • Kindling",
		"cover_style": "red",
		"cover_col": Color(0.60, 0.24, 0.10),
		"skill_xp_skill": "kindling",
		"skill_xp_amount": 1000,
		"orin_library_tome": true,
		"pages": [
			"Chapter I — Catching the First Spark:\nStrike downward at a sharp forty-five degree angle so sparks shower straight into dry tinder moss. In pouring rain, shield the nest with your body and strike briskly until the ember glows red.",
			"Chapter II — Timber & Hearth Warmth:\nBirch catches fast for quick camp cooking, while Oak, Willow, Pine, Ironbark, and Solara Heartwood burn far longer — wrapping nearby travelers in lasting Hearth Warmth buffs and leaving Seasoned Charcoal behind.",
			"Chapter III — Tools of the Firekeeper:\nUpgrading from raw flint to forged steel, brass tinderboxes, spark wheels, and stormflint igniters shaves precious seconds off every fire you strike in the frontier."
		],
	},
	"tome_skill_alchemy": {
		"id": "tome_skill_alchemy",
		"title": "Principles of the Brass Alembic",
		"author": "Apothecary Vespera",
		"category": "Skill Tome • Alchemy",
		"cover_style": "sapphire",
		"cover_col": Color(0.36, 0.18, 0.52),
		"skill_xp_skill": "alchemy",
		"skill_xp_amount": 1000,
		"orin_library_tome": true,
		"pages": [
			"Chapter I — Pure Water & Clean Glass:\nEvery lasting elixir begins with clear spring water drawn fresh from the river or well. Steep silvermint, chanterelles, or golden lavender slowly — boiling too fiercely burns away the delicate essence.",
			"Chapter II — Remedies & Battle Tonics:\nAntidotes, cooling ember salves, and clarity drops cleanse status ailments in a single turn, while battle tonics sharpen attack, defense, spirit, and speed right when a rival Wildkin presses hardest.",
			"Chapter III — The Apex Arts:\nPair rare twilight glowcaps, seasoned charcoal, hunting trophies, and uncut gems at a true brass Alembic to distill Wild Wards, Aether Lures, and even Solara Revival Draughts."
		],
	},
}

const RARE_COLLECTIBLE_BOOK_IDS: Array[String] = [
	"book_ember_smith",
	"book_willow_lanterns",
	"book_waystone_riddle",
	"book_crimson_angler",
	"book_frostpeak_journal",
	"book_bramble_fable",
	"book_starlight_mariner",
	"book_ironbark_ballad",
	"book_hollow_crown",
	"book_solara_hearth_tales",
]

func get_bond_crystal_ids() -> Array[String]:
	return ["aether_prism", "fine_bond_crystal", "radiant_bond_crystal", "sovereign_bond_crystal", "solara_apex_crystal"]

func get_total_bond_crystal_count() -> int:
	var tot := 0
	for cid in get_bond_crystal_ids():
		tot += int(inventory.get(cid, 0))
	return tot

func roll_random_rare_book_id() -> String:
	return RARE_COLLECTIBLE_BOOK_IDS[randi() % RARE_COLLECTIBLE_BOOK_IDS.size()]

func get_orin_daily_book_status() -> Dictionary:
	var now_s := int(Time.get_unix_time_from_system())
	var active_book := str(flags.get("orin_daily_book_id", ""))
	var last_done := int(flags.get("orin_daily_last_done", 0))
	var count := int(flags.get("orin_daily_count", 0))
	if not active_book.is_empty() and BOOKS_DB.has(active_book):
		var base_sell := int((ITEMS_DB.get(active_book, {}) as Dictionary).get("sell", 90))
		var bounty := int(round(float(base_sell) * 2.8))
		var have_q := get_item_qty(active_book)
		return {
			"state": "ready_turn_in" if have_q >= 1 else "in_progress",
			"book_id": active_book,
			"title": str(BOOKS_DB[active_book]["title"]),
			"bounty": bounty,
			"have_qty": have_q,
			"completed_count": count,
		}
	var elapsed := now_s - last_done
	if last_done > 0 and elapsed < 86400:
		return {
			"state": "cooldown",
			"cooldown_s": 86400 - elapsed,
			"completed_count": count,
		}
	# Deterministically pick today's requested rare book from the 10 collectible titles!
	var day_seed := int(now_s / 86400) + count * 3
	var next_bid := RARE_COLLECTIBLE_BOOK_IDS[abs(day_seed) % RARE_COLLECTIBLE_BOOK_IDS.size()]
	var base_s := int((ITEMS_DB.get(next_bid, {}) as Dictionary).get("sell", 90))
	return {
		"state": "available",
		"book_id": next_bid,
		"title": str(BOOKS_DB[next_bid]["title"]),
		"bounty": int(round(float(base_s) * 2.8)),
		"completed_count": count,
	}

func accept_orin_daily_book() -> Dictionary:
	var st := get_orin_daily_book_status()
	if str(st.get("state", "")) != "available":
		return {"ok": false}
	flags["orin_daily_book_id"] = str(st["book_id"])
	save_game()
	state_changed.emit()
	return {"ok": true, "book_id": str(st["book_id"]), "title": str(st["title"]), "bounty": int(st["bounty"])}

func complete_orin_daily_book() -> Dictionary:
	var st := get_orin_daily_book_status()
	if str(st.get("state", "")) != "ready_turn_in":
		return {"ok": false}
	var bid := str(st["book_id"])
	var bounty := int(st["bounty"])
	if not consume_item(bid, 1):
		return {"ok": false}
	gold += bounty
	flags["orin_daily_book_id"] = ""
	flags["orin_daily_last_done"] = int(Time.get_unix_time_from_system())
	flags["orin_daily_count"] = int(flags.get("orin_daily_count", 0)) + 1
	var first_unlock := not bool(flags.get("orin_library_unlocked", false))
	flags["orin_library_unlocked"] = true
	unlock_book(bid)
	save_game()
	state_changed.emit()
	return {"ok": true, "title": str(st["title"]), "gold": bounty, "first_library_unlock": first_unlock}

func has_claimed_book_read_xp(book_id: String) -> bool:
	var claimed_raw: Variant = flags.get("read_xp_books", [])
	if typeof(claimed_raw) == TYPE_ARRAY:
		return book_id in (claimed_raw as Array)
	return false

func claim_book_read_xp(book_id: String) -> Dictionary:
	var bdef: Dictionary = BOOKS_DB.get(book_id, {})
	if bdef.is_empty():
		return {"ok": false}
	var sk_id := str(bdef.get("skill_xp_skill", ""))
	var xp_amt := int(bdef.get("skill_xp_amount", 0))
	if sk_id.is_empty() or xp_amt <= 0:
		return {"ok": false}
	if has_claimed_book_read_xp(book_id):
		return {"ok": false, "already_claimed": true}
	if not is_skill_unlocked(sk_id):
		var sk_nm := str(skills.get(sk_id, {}).get("name", sk_id.capitalize()))
		return {"ok": false, "locked": true, "skill_name": sk_nm, "xp": xp_amt}
	var claimed_arr: Array = []
	var raw_c: Variant = flags.get("read_xp_books", [])
	if typeof(raw_c) == TYPE_ARRAY:
		claimed_arr = (raw_c as Array).duplicate()
	claimed_arr.append(book_id)
	flags["read_xp_books"] = claimed_arr
	var before_lvl := int(skills.get(sk_id, {}).get("level", 1))
	add_skill_xp(sk_id, xp_amt, "")
	var after_lvl := int(skills.get(sk_id, {}).get("level", 1))
	var sk_name := str(skills.get(sk_id, {}).get("name", sk_id.capitalize()))
	save_game()
	state_changed.emit()
	return {
		"ok": true,
		"skill_id": sk_id,
		"skill_name": sk_name,
		"xp": xp_amt,
		"leveled_up": after_lvl > before_lvl,
		"new_level": after_lvl,
		"title": str(bdef.get("title", "Rare Tome")),
	}

func roll_world_book_drop(source: String) -> String:
	var active_orin := str(flags.get("orin_daily_book_id", ""))
	var pick_book := func() -> String:
		if not active_orin.is_empty() and BOOKS_DB.has(active_orin) and randf() < 0.60:
			return active_orin
		return roll_random_rare_book_id()
	match source:
		"woodcutting":
			# 1 in 300 chance per log chopped!
			if randi() % 300 == 0:
				return pick_book.call()
		"battle":
			# 1 in 200 chance for Orin's quest tome (when active) OR 1 in 100 rare world book from Wildkin victory!
			if not active_orin.is_empty() and BOOKS_DB.has(active_orin) and randi() % 200 == 0:
				return active_orin
			if randi() % 100 == 0:
				return pick_book.call()
		"hunting":
			# 1 in 150 chance for Orin's quest tome (when active) OR 1 in 100 rare world book in hunting loot!
			if not active_orin.is_empty() and BOOKS_DB.has(active_orin) and randi() % 150 == 0:
				return active_orin
			if randi() % 100 == 0:
				return pick_book.call()
	return ""

func prune_expired_ground_book_drops() -> bool:
	var now_u := int(Time.get_unix_time_from_system())
	var kept: Array[Dictionary] = []
	var changed := false
	for gd in ground_book_drops:
		if int(gd.get("expires_at_unix", 0)) > now_u:
			kept.append(gd)
		else:
			changed = true
	if changed:
		ground_book_drops = kept
		save_game()
	return changed

func add_ground_book_drop(book_id: String, zone_id: String, pos_xz: Vector2) -> Dictionary:
	prune_expired_ground_book_drops()
	var now_u := int(Time.get_unix_time_from_system())
	var uid := "gbook_%d_%d" % [now_u, _book_drop_seq]
	_book_drop_seq += 1
	var entry := {
		"id": uid,
		"book_id": book_id,
		"title": str(BOOKS_DB.get(book_id, {}).get("title", "Rare Tome")),
		"zone": zone_id,
		"x": pos_xz.x,
		"z": pos_xz.y,
		"expires_at_unix": now_u + GROUND_BOOK_EXPIRE_S,
	}
	ground_book_drops.append(entry)
	save_game()
	state_changed.emit()
	return entry

func collect_ground_book_drop(drop_id: String) -> Dictionary:
	prune_expired_ground_book_drops()
	for i in range(ground_book_drops.size()):
		var gd: Dictionary = ground_book_drops[i]
		if str(gd.get("id", "")) == drop_id:
			var bid := str(gd.get("book_id", ""))
			if not can_add_item(bid, 1):
				return {"ok": false, "msg": "Your Bag is still full! Free up 1 slot and come back within 30 minutes to pick up \"%s\"." % str(gd.get("title", "Rare Book"))}
			add_item(bid, 1)
			unlock_book(bid)
			ground_book_drops.remove_at(i)
			save_game()
			state_changed.emit()
			return {"ok": true, "book_id": bid, "title": str(gd.get("title", "Rare Book"))}
	return {"ok": false, "msg": "That book weathered away into the grass."}

func get_orin_quest_marker() -> String:
	var st := get_orin_daily_book_status()
	match str(st.get("state", "")):
		"available":
			return "gold_exclaim"
		"in_progress":
			return "silver_question"
		"ready_turn_in":
			return "gold_question"
		_:
			return ""

func unlock_book(book_id: String) -> bool:
	if not BOOKS_DB.has(book_id):
		return false
	if not (book_id in obtained_books):
		obtained_books.append(book_id)
		save_game()
		state_changed.emit()
		return true
	return false

func has_searched_container(container_id: String) -> bool:
	if container_id.is_empty():
		return false
	return bool(searched_containers.get(container_id, false))

func search_world_container_once(container_id: String, min_gold: int = 7, max_gold: int = 12) -> Dictionary:
	# Strict atomic one-time guard: records searched_containers[container_id] = true BEFORE granting gold & saving
	# so double-clicks, reloads, or re-entering a zone can NEVER award duplicate gold!
	if container_id.is_empty() or bool(searched_containers.get(container_id, false)):
		return {"ok": false, "already_searched": true, "gold": 0}
	searched_containers[container_id] = true
	var g_found := randi_range(mini(min_gold, max_gold), maxi(min_gold, max_gold))
	gold += g_found
	save_game()
	state_changed.emit()
	return {"ok": true, "already_searched": false, "gold": g_found}

func get_chest_slot_count() -> int:
	var n := 0
	for k in storage_chest.keys():
		if int(storage_chest[k]) > 0:
			n += 1
	return n

func deposit_to_chest(item_id: String, qty: int = 1) -> Dictionary:
	var have := get_item_qty(item_id)
	if have <= 0 or qty <= 0:
		return {"ok": false, "msg": "None in your bag."}
	if str(ITEMS_DB.get(item_id, {}).get("kind", "")) == "quest":
		return {"ok": false, "msg": "Important quest & story keepsakes stay safely in your Bag."}
	var existing := int(storage_chest.get(item_id, 0))
	if existing <= 0 and get_chest_slot_count() >= STORAGE_CHEST_MAX_SLOTS:
		return {"ok": false, "msg": "Your bedroom chest is full (%d / %d slots)!" % [STORAGE_CHEST_MAX_SLOTS, STORAGE_CHEST_MAX_SLOTS]}
	var move_q := mini(have, qty)
	# If depositing the last copy of an active or belted tool, cleanly stow/unassign it first!
	if move_q >= have:
		if active_tool_id == item_id:
			active_tool_id = ""
		for i in range(tool_belt.size()):
			if tool_belt[i] == item_id:
				tool_belt[i] = ""
	consume_item(item_id, move_q)
	storage_chest[item_id] = existing + move_q
	save_game()
	state_changed.emit()
	return {"ok": true, "qty": move_q}

func withdraw_from_chest(item_id: String, qty: int = 1) -> Dictionary:
	var have := int(storage_chest.get(item_id, 0))
	if have <= 0 or qty <= 0:
		return {"ok": false, "msg": "None in your chest."}
	var req_q := mini(have, qty)
	var move_q := get_max_addable_qty(item_id, req_q)
	if move_q <= 0:
		return {"ok": false, "full": true, "msg": "Your bag is full (%d/%d slots, max %d/stack)! Free a slot or upgrade your pack at Outfitter Galen's stall." % [get_bag_used_slots(), bag_capacity, MAX_BAG_STACK_SIZE]}
	var rem := have - move_q
	if rem <= 0:
		storage_chest.erase(item_id)
	else:
		storage_chest[item_id] = rem
	add_item(item_id, move_q)
	save_game()
	state_changed.emit()
	return {"ok": true, "qty": move_q}

func save_game() -> void:
	if suppress_saving or not _save_session_initialized:
		return
	sync_live_player_transform()
	var data := {
		"version": SAVE_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"player_name": player_name,
		"hero_preset": hero_preset,
		"outfit_tint": var_to_str(outfit_tint),
		"outfit_top_name": outfit_top_name,
		"outfit_bottom_name": outfit_bottom_name,
		"gold": gold,
		"rank": rank,
		"starter_chosen": starter_chosen,
		"starter_species": starter_species,
		"current_zone_id": current_zone_id,
		"return_world_pos": var_to_str(return_world_pos),
		"has_saved_world_pos": has_saved_world_pos,
		"saved_facing_yaw": saved_facing_yaw,
		"current_interior_id": current_interior_id,
		"saved_interior_pos": var_to_str(saved_interior_pos),
		"saved_interior_floor": saved_interior_floor,
		"has_saved_interior_pos": has_saved_interior_pos,
		"day_cycle_elapsed": day_cycle_elapsed,
		"time_of_day": time_of_day,
		"weather": weather,
		"party": party,
		"inventory": inventory,
		"item_recent_seq": item_recent_seq,
		"item_recent_counter": _item_recent_counter,
		"caught_fish": caught_fish,
		"fish_records": fish_records,
		"active_bait_id": active_bait_id,
		"active_tool_id": active_tool_id,
		"tool_belt_capacity": tool_belt_capacity,
		"bag_capacity": bag_capacity,
		"tool_belt": tool_belt,
		"skills": skills,
		"active_food_buff": active_food_buff,
		"active_drink_buff": active_drink_buff,
		"active_alchemy_buff": active_alchemy_buff,
		"active_hearth_buff": active_hearth_buff,
		"active_smoke_buff": active_smoke_buff,
		"active_firestriker_id": active_firestriker_id,
		"trainer_challengers": trainer_challengers,
		"active_arrow_id": active_arrow_id,
		"active_traps": active_traps,
		"hunting_records": hunting_records,
		"trap_uid_seq": _trap_uid_seq,
		"storage_chest": storage_chest,
		"obtained_books": obtained_books,
		"searched_containers": searched_containers,
		"ground_book_drops": ground_book_drops,
		"skills_dock_visible": skills_dock_visible,
		"backpack_dock_visible": backpack_dock_visible,
		"skills_dock_norm_pos": [skills_dock_norm_pos.x, skills_dock_norm_pos.y],
		"backpack_dock_norm_pos": [backpack_dock_norm_pos.x, backpack_dock_norm_pos.y],
		"tracked_quest_id": tracked_quest_id,
		"saved_cam_zoom": saved_cam_zoom,
		"equipped_cape_id": equipped_cape_id,
		"flags": flags,
	}
	var json_str := JSON.stringify(data, "\t")
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(json_str)
		f.close()
	var dev_path := _get_dev_sync_abs_path()
	if not dev_path.is_empty():
		var df := FileAccess.open(dev_path, FileAccess.WRITE)
		if df != null:
			df.store_string(json_str)
			df.close()

func load_game() -> bool:
	_save_session_initialized = true
	var local_d := _read_save_dict(SAVE_PATH)
	var dev_path := _get_dev_sync_abs_path()
	var dev_d := _read_save_dict(dev_path)
	if local_d.is_empty() and dev_d.is_empty():
		return false
	var d: Dictionary = local_d
	var loaded_from_dev := false
	if local_d.is_empty():
		d = dev_d
		loaded_from_dev = true
	elif not dev_d.is_empty():
		var local_ts := _get_save_timestamp(SAVE_PATH, local_d)
		var dev_ts := _get_save_timestamp(dev_path, dev_d)
		if dev_ts > local_ts:
			d = dev_d
			loaded_from_dev = true
	player_name = str(d.get("player_name", "EJ"))
	hero_preset = str(d.get("hero_preset", "hero-male-1"))
	var tint_v: Variant = str_to_var(str(d.get("outfit_tint", "Color(1, 1, 1, 1)")))
	if tint_v is Color:
		outfit_tint = tint_v
	outfit_top_name = str(d.get("outfit_top_name", d.get("outfit_tint_name", "Classic")))
	outfit_bottom_name = str(d.get("outfit_bottom_name", "Classic"))
	gold = int(d.get("gold", 120))
	rank = str(d.get("rank", "Unbound"))
	starter_chosen = bool(d.get("starter_chosen", false))
	starter_species = str(d.get("starter_species", ""))
	current_zone_id = str(d.get("current_zone_id", "sunmeadow_village"))
	if not ZONE_SCENES.has(current_zone_id):
		current_zone_id = "sunmeadow_village"
	var pos_v: Variant = str_to_var(str(d.get("return_world_pos", "Vector3(-2.4, 0, 7.6)")))
	if pos_v is Vector3:
		return_world_pos = pos_v
	has_saved_world_pos = bool(d.get("has_saved_world_pos", d.has("return_world_pos")))
	saved_facing_yaw = float(d.get("saved_facing_yaw", 0.0))
	current_interior_id = str(d.get("current_interior_id", ""))
	var ipos_v: Variant = str_to_var(str(d.get("saved_interior_pos", "Vector3(0, 0, 0)")))
	if ipos_v is Vector3:
		saved_interior_pos = ipos_v
	saved_interior_floor = maxi(1, int(d.get("saved_interior_floor", 1)))
	has_saved_interior_pos = bool(d.get("has_saved_interior_pos", false)) and not current_interior_id.is_empty()
	if d.has("day_cycle_elapsed"):
		day_cycle_elapsed = fposmod(float(d.get("day_cycle_elapsed", 0.0)), FULL_CYCLE_S)
		time_of_day = get_time_phase_for_elapsed(day_cycle_elapsed)
	elif d.has("time_of_day"):
		set_time_phase_manual(str(d.get("time_of_day", "day")))
	var w_str: String = str(d.get("weather", "clear"))
	if w_str in ["clear", "light_rain", "heavy_rain"]:
		weather = w_str
	party.clear()
	for wk in d.get("party", []):
		if typeof(wk) == TYPE_DICTIONARY:
			party.append(normalize_wildkin(wk))
	if typeof(d.get("inventory", null)) == TYPE_DICTIONARY:
		inventory = d["inventory"]
	item_recent_seq.clear()
	if typeof(d.get("item_recent_seq", null)) == TYPE_DICTIONARY:
		item_recent_seq = d["item_recent_seq"]
	_item_recent_counter = int(d.get("item_recent_counter", 1))
	for r_val in item_recent_seq.values():
		_item_recent_counter = maxi(_item_recent_counter, int(r_val))
	caught_fish.clear()
	for cf in d.get("caught_fish", []):
		if typeof(cf) == TYPE_DICTIONARY:
			caught_fish.append(cf)
	fish_records.clear()
	if typeof(d.get("fish_records", null)) == TYPE_DICTIONARY:
		fish_records = d["fish_records"]
	if typeof(d.get("skills", null)) == TYPE_DICTIONARY:
		skills = d["skills"]
	var default_skill_names := {
		"harvesting": "Harvesting",
		"fishing": "Fishing",
		"woodcutting": "Woodcutting",
		"mining": "Mining",
		"cooking": "Cooking",
		"kindling": "Kindling",
		"hunting": "Hunting",
		"alchemy": "Alchemy",
	}
	for req_sk in default_skill_names.keys():
		if not skills.has(req_sk) or typeof(skills[req_sk]) != TYPE_DICTIONARY:
			skills[req_sk] = {"name": default_skill_names[req_sk], "level": 1, "xp": 0, "unlocked": false}
	if typeof(d.get("active_food_buff", null)) == TYPE_DICTIONARY:
		active_food_buff = d["active_food_buff"]
		if not active_food_buff.is_empty():
			if not active_food_buff.has("remaining_s"):
				var saved_ts := float(d.get("saved_at_unix", Time.get_unix_time_from_system()))
				var leg_exp := float(active_food_buff.get("expires_at_unix", 0.0))
				active_food_buff["remaining_s"] = maxf(0.0, leg_exp - saved_ts)
				active_food_buff.erase("expires_at_unix")
			if float(active_food_buff.get("remaining_s", 0.0)) <= 0.0:
				active_food_buff.clear()
	else:
		active_food_buff = {}
	active_drink_buff = d["active_drink_buff"] if typeof(d.get("active_drink_buff", null)) == TYPE_DICTIONARY else {}
	if float(active_drink_buff.get("remaining_s", 0.0)) <= 0.0:
		active_drink_buff.clear()
	active_alchemy_buff = d["active_alchemy_buff"] if typeof(d.get("active_alchemy_buff", null)) == TYPE_DICTIONARY else {}
	if float(active_alchemy_buff.get("remaining_s", 0.0)) <= 0.0:
		active_alchemy_buff.clear()
	active_hearth_buff = d["active_hearth_buff"] if typeof(d.get("active_hearth_buff", null)) == TYPE_DICTIONARY else {}
	if float(active_hearth_buff.get("remaining_s", 0.0)) <= 0.0:
		active_hearth_buff.clear()
	active_smoke_buff = d["active_smoke_buff"] if typeof(d.get("active_smoke_buff", null)) == TYPE_DICTIONARY else {}
	if float(active_smoke_buff.get("remaining_s", 0.0)) <= 0.0:
		active_smoke_buff.clear()
	active_firestriker_id = str(d.get("active_firestriker_id", ""))
	trainer_challengers = d["trainer_challengers"] if typeof(d.get("trainer_challengers", null)) == TYPE_DICTIONARY else {}
	active_arrow_id = str(d.get("active_arrow_id", ""))
	active_traps.clear()
	if typeof(d.get("active_traps", null)) == TYPE_ARRAY:
		for tr_d in d["active_traps"]:
			if typeof(tr_d) == TYPE_DICTIONARY:
				active_traps.append(tr_d)
	hunting_records = d["hunting_records"] if typeof(d.get("hunting_records", null)) == TYPE_DICTIONARY else {}
	_trap_uid_seq = maxi(1, int(d.get("trap_uid_seq", 1)))
	storage_chest = d["storage_chest"] if typeof(d.get("storage_chest", null)) == TYPE_DICTIONARY else {}
	searched_containers = d["searched_containers"] if typeof(d.get("searched_containers", null)) == TYPE_DICTIONARY else {}
	obtained_books.clear()
	if typeof(d.get("obtained_books", null)) == TYPE_ARRAY:
		for bk in d["obtained_books"]:
			var bks := str(bk)
			if BOOKS_DB.has(bks) and not (bks in obtained_books):
				obtained_books.append(bks)
	ground_book_drops.clear()
	if typeof(d.get("ground_book_drops", null)) == TYPE_ARRAY:
		var now_u_ld := int(Time.get_unix_time_from_system())
		for gd in d["ground_book_drops"]:
			if typeof(gd) == TYPE_DICTIONARY and int((gd as Dictionary).get("expires_at_unix", 0)) > now_u_ld:
				ground_book_drops.append(gd)
	skills_dock_visible = bool(d.get("skills_dock_visible", false))
	backpack_dock_visible = bool(d.get("backpack_dock_visible", false))
	saved_cam_zoom = clampf(float(d.get("saved_cam_zoom", 1.72)), 0.72, 2.85)
	var sdp = d.get("skills_dock_norm_pos", null)
	if typeof(sdp) == TYPE_ARRAY and (sdp as Array).size() >= 2:
		skills_dock_norm_pos = Vector2(float((sdp as Array)[0]), float((sdp as Array)[1]))
	else:
		skills_dock_norm_pos = Vector2(-1.0, -1.0)
	var bdp = d.get("backpack_dock_norm_pos", null)
	if typeof(bdp) == TYPE_ARRAY and (bdp as Array).size() >= 2:
		backpack_dock_norm_pos = Vector2(float((bdp as Array)[0]), float((bdp as Array)[1]))
	else:
		backpack_dock_norm_pos = Vector2(-1.0, -1.0)
	tracked_quest_id = str(d.get("tracked_quest_id", ""))
	equipped_cape_id = str(d.get("equipped_cape_id", ""))
	if not equipped_cape_id.is_empty() and int(inventory.get(equipped_cape_id, 0)) <= 0:
		equipped_cape_id = ""
	if typeof(d.get("flags", null)) == TYPE_DICTIONARY:
		flags = d["flags"]
	active_bait_id = str(d.get("active_bait_id", "none"))
	active_tool_id = str(d.get("active_tool_id", ""))
	if not active_tool_id.is_empty() and int(inventory.get(active_tool_id, 0)) <= 0:
		active_tool_id = ""
	# Clean migration: strip legacy placeholder free wooden_rod / earthworm_bait from pre-quest saves!
	if inventory.has("wooden_rod"):
		inventory.erase("wooden_rod")
	if inventory.has("earthworm_bait"):
		inventory.erase("earthworm_bait")
	if inventory.has("river_trout"):
		var rt_q := int(inventory.get("river_trout", 0))
		inventory.erase("river_trout")
		if rt_q > 0:
			inventory["silver_trout"] = int(inventory.get("silver_trout", 0)) + rt_q
	_backfill_legacy_fish_if_needed()
	# Recalculate skill levels cleanly against the active 1-99 XP curve & backfill legacy unlock flags
	for sk_key in skills.keys():
		if typeof(skills[sk_key]) == TYPE_DICTIONARY:
			var sk_xp := int(skills[sk_key].get("xp", 0))
			var sk_lvl := level_for_xp(sk_xp)
			skills[sk_key]["level"] = sk_lvl
			if not skills[sk_key].has("unlocked"):
				var inferred_unlock := (sk_xp > 0 or sk_lvl > 1)
				if sk_key == "woodcutting" and bool(flags.get("woodcutting_unlocked", false)):
					inferred_unlock = true
				skills[sk_key]["unlocked"] = inferred_unlock
			elif sk_xp > 0 and not bool(skills[sk_key].get("unlocked", false)):
				skills[sk_key]["unlocked"] = true
	if not active_tool_id.is_empty() and not bool(can_use_tool(active_tool_id).get("ok", false)):
		active_tool_id = ""
	# Strict Lv.99 Mastery Cape integrity check on load: strip any cape whose skill isn't Lv.99!
	for sk_c in SKILL_CAPES_DB.keys():
		var cid_c := str(SKILL_CAPES_DB[sk_c].get("cape_id", ""))
		if not cid_c.is_empty() and int(skills.get(sk_c, {}).get("level", 1)) < 99:
			if inventory.has(cid_c):
				inventory.erase(cid_c)
			if equipped_cape_id == cid_c:
				equipped_cape_id = ""
	tool_belt_capacity = clampi(int(d.get("tool_belt_capacity", 0)), 0, TOOL_BELT_SIZE)
	bag_capacity = maxi(16, int(d.get("bag_capacity", 16)))
	var has_saved_belt := d.has("tool_belt") and typeof(d.get("tool_belt", null)) == TYPE_ARRAY
	if has_saved_belt:
		tool_belt.clear()
		for tb_item in d["tool_belt"]:
			tool_belt.append(str(tb_item))
	else:
		tool_belt = ["", "", "", "", ""]
	_sanitize_tool_belt(false)
	for cf_entry in caught_fish:
		var sid := str(cf_entry.get("species_id", ""))
		if FISH_SPECIES_DB.has(sid):
			cf_entry["sell_gold"] = get_fish_sell_price(sid, float(cf_entry.get("weight_lb", 0.25)), bool(cf_entry.get("is_trophy", false)))
	# Mirror the newer save to the other slot so both PCs stay aligned
	if loaded_from_dev:
		var lf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if lf != null:
			lf.store_string(JSON.stringify(d, "\t"))
			lf.close()
	state_changed.emit()
	return true

# ==============================================================================
# LV.99 SKILL MASTERY CAPES (RuneScape-Style 50,000 G Capes + Trimmed @ 2+ 99s!)
# ==============================================================================
func get_lv99_skill_count() -> int:
	var n := 0
	for sk in skills.values():
		if typeof(sk) == TYPE_DICTIONARY and int(sk.get("level", 1)) >= 99:
			n += 1
	return n

func are_skill_capes_trimmed() -> bool:
	return get_lv99_skill_count() >= 2

func get_skill_cape_def(skill_id: String) -> Dictionary:
	return SKILL_CAPES_DB.get(skill_id, {})

func get_cape_def_by_item(cape_id: String) -> Dictionary:
	for k in SKILL_CAPES_DB.keys():
		if str(SKILL_CAPES_DB[k].get("cape_id", "")) == cape_id:
			return SKILL_CAPES_DB[k]
	return {}

func owns_skill_cape(skill_id: String) -> bool:
	var def := get_skill_cape_def(skill_id)
	if def.is_empty():
		return false
	return int(inventory.get(str(def["cape_id"]), 0)) > 0

func is_wearing_skill_cape(skill_id: String) -> bool:
	if equipped_cape_id.is_empty():
		return false
	if int(skills.get(skill_id, {}).get("level", 1)) < 99:
		return false
	var def := get_skill_cape_def(skill_id)
	if def.is_empty():
		return false
	return equipped_cape_id == str(def["cape_id"]) and int(inventory.get(equipped_cape_id, 0)) > 0

func buy_skill_cape(skill_id: String) -> Dictionary:
	var def := get_skill_cape_def(skill_id)
	if def.is_empty():
		return {"ok": false, "msg": "Unknown mastery cape."}
	var lv := int(skills.get(skill_id, {}).get("level", 1))
	if lv < 99:
		return {"ok": false, "msg": "Reach Level 99 %s first (currently Lv.%d)!" % [str(skills.get(skill_id, {}).get("name", skill_id)), lv]}
	var cid := str(def["cape_id"])
	if int(inventory.get(cid, 0)) > 0:
		return {"ok": false, "msg": "You already own the %s!" % str(def["name"])}
	var price := int(def.get("price", SKILL_CAPE_PRICE))
	if gold < price:
		return {"ok": false, "msg": "You need %d Gold to claim the %s (you have %d G)." % [price, str(def["name"]), gold]}
	gold -= price
	add_item(cid, 1)
	equipped_cape_id = cid
	save_game()
	state_changed.emit()
	var tr_tag := " (Gold-Trimmed!)" if are_skill_capes_trimmed() else ""
	return {"ok": true, "cape_id": cid, "msg": "★ Claimed & Equipped %s%s!" % [str(def["name"]), tr_tag]}

func equip_skill_cape(cape_id: String) -> Dictionary:
	if cape_id.is_empty():
		equipped_cape_id = ""
		save_game()
		state_changed.emit()
		return {"ok": true, "equipped": false, "msg": "Unequipped Mastery Cape."}
	var def := get_cape_def_by_item(cape_id)
	if def.is_empty() or int(inventory.get(cape_id, 0)) <= 0:
		return {"ok": false, "equipped": false, "msg": "You don't own that Mastery Cape."}
	var sk_id := str(def.get("skill_id", ""))
	var sk_lv := int(skills.get(sk_id, {}).get("level", 1))
	if sk_lv < 99:
		var sk_nm := str(skills.get(sk_id, {}).get("name", sk_id.capitalize()))
		return {"ok": false, "equipped": false, "msg": "Requires %s Lv.99 to wear %s (currently Lv.%d)!" % [sk_nm, str(def["name"]), sk_lv]}
	if equipped_cape_id == cape_id:
		equipped_cape_id = ""
		save_game()
		state_changed.emit()
		return {"ok": true, "equipped": false, "msg": "Unequipped %s." % str(def["name"])}
	equipped_cape_id = cape_id
	save_game()
	state_changed.emit()
	return {"ok": true, "equipped": true, "msg": "Equipped %s! %s" % [str(def["name"]), str(def["perk"])]}

func _make_skill_cape_icon_tex(skill_id: String, trimmed: bool) -> ImageTexture:
	var def := get_skill_cape_def(skill_id)
	var c_pri: Color = def.get("primary", Color(0.28, 0.20, 0.42))
	var c_sec: Color = def.get("secondary", Color(0.62, 0.42, 0.20))
	var c_trim: Color = def.get("trim", Color(1.0, 0.86, 0.32))
	var c_emb: Color = def.get("emblem", Color(1.0, 0.92, 0.56))
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(6, 59):
		var ty := float(y - 6) / 52.0
		var half_w := lerpf(12.0, 22.0, pow(ty, 0.72))
		var hem_wave := sin(ty * PI) * 1.4
		for x in range(sz):
			var dx := absf(float(x) - 31.5)
			if dx > half_w + hem_wave:
				continue
			# Shoulder collar arch cut at very top center
			if y < 13 and dx < (6.5 - float(y - 6) * 0.8):
				continue
			var edge_d := (half_w + hem_wave) - dx
			var bot_d := 58.0 - float(y)
			var is_outline := (edge_d < 1.8 or bot_d < 1.8 or y <= 7)
			if is_outline:
				img.set_pixel(x, y, Color(0.14, 0.09, 0.05, 1.0))
				continue
			# Side trim bands (Secondary color untrimmed -> Shimmering Gold when Trimmed at 2+ Lv.99s!)
			var trim_w := 5.2 if trimmed else 3.6
			var is_side_trim := (edge_d < trim_w or bot_d < (4.2 if trimmed else 3.0))
			var col := c_pri
			if is_side_trim:
				col = c_trim if trimmed else c_sec
				if trimmed and (int(x + y) % 5 == 0):
					col = col.lightened(0.18)
			else:
				# Gentle vertical drapery fold shading
				var fold := sin((float(x) - 31.5) * 0.32) * 0.09
				col = Color(clampf(c_pri.r + fold, 0.0, 1.0), clampf(c_pri.g + fold, 0.0, 1.0), clampf(c_pri.b + fold, 0.0, 1.0), 1.0)
				if ty < 0.16:
					col = c_sec.lerp(c_trim, 0.35)
			img.set_pixel(x, y, col)
	# Twin golden shoulder clasps
	for cx in [21, 42]:
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if dx * dx + dy * dy <= 9:
					img.set_pixel(cx + dx, 12 + dy, c_trim if (dx * dx + dy * dy <= 4) else Color(0.32, 0.20, 0.06, 1.0))
	# Heraldic diamond crest emblem in the center of the cape
	for y in range(24, 46):
		for x in range(21, 43):
			var manh := absf(float(x) - 31.5) + absf(float(y) - 35.0)
			if manh <= 9.2:
				if manh > 7.6:
					img.set_pixel(x, y, Color(0.16, 0.10, 0.05, 1.0))
				elif manh > 5.8:
					img.set_pixel(x, y, c_trim)
				else:
					img.set_pixel(x, y, c_emb)
	return ImageTexture.create_from_image(img)
