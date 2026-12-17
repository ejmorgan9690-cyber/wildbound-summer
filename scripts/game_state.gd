extends Node

# Autoload singleton: GameState
# Holds player character customization, party, RuneScape 1-99 skills, inventory, quests, interiors, and JSON save/load.

signal state_changed
signal skill_xp_gained(skill_id: String, amount: int, item_id: String)
signal skill_leveled_up(skill_id: String, new_level: int)
signal skill_unlocked(skill_id: String)
signal toast_requested(message: String)

const SAVE_PATH := "user://wildbound_save_v1.json"
const DEV_SYNC_SAVE_PATH := "res://dev_saves/ej_account_save.json"
const SAVE_VERSION := 1

# Character Customization (from Character Creator!)
var player_name: String = "EJ"
var hero_preset: String = "hero-male-1"
var outfit_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var outfit_top_name: String = "Classic"
var outfit_bottom_name: String = "Classic"

# World & Progression
var gold: int = 120
var rank: String = "Unbound"
var starter_chosen: bool = false
var starter_species: String = ""
var current_interior_id: String = ""
var return_world_pos: Vector3 = Vector3(-2.4, 0.0, 7.6) # All new players spawn beside the Sunmeadow Waystone!
var time_of_day: String = "day" # "day" | "dusk" | "night"
var show_touch_pad: bool = false
var cached_overworld: Node3D = null
var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null

# Party (array of Wildkin instance dictionaries)
var party: Array[Dictionary] = []

# Pack / Inventory (item_id -> quantity)
var inventory: Dictionary = {
	"aether_prism": 5,
	"herb_tonic": 3,
	"crisp_sunapple": 2,
	"wooden_rod": 1,
	"earthworm_bait": 5,
}
# Individual Caught Fish Tracker (preserves exact weight, length, ★ Trophy status & exact Gold per fish!)
var caught_fish: Array[Dictionary] = []
# Personal Best Fishing Records per species (species_id -> {max_lb, max_in, caught_count, trophy_count})
var fish_records: Dictionary = {}
var _fish_uid_seq: int = 1

# RuneScape 1-99 Skills (OSRS XP curve!)
var skills: Dictionary = {
	"harvesting": {"name": "Harvesting", "level": 1, "xp": 0, "unlocked": true},
	"fishing": {"name": "Fishing", "level": 1, "xp": 0, "unlocked": true},
	"mining": {"name": "Mining", "level": 1, "xp": 0, "unlocked": true},
}

# Story & Quests
var flags: Dictionary = {
	"met_aldric": false,
	"bonded_starter": false,
	"defeated_kael_lab": false,
	"caught_first_fish": false,
	"harvested_first_fruit": false,
	"seen_prologue_cutscene": false,
	"seen_guildhall_cutscene": false,
	"seen_bond_cutscene": false,
}

# ==============================================================================
# SPECIES & ITEM CATALOGS (Ported from Wildbound rough draft!)
# ==============================================================================
const SPECIES_DB: Dictionary = {
	"bramblet": {
		"name": "Bramblet", "type": "Verdant", "hp": 34, "atk": 13, "def": 12, "spd": 11,
		"sprite": "res://assets/sprites/bramblet.png",
		"moves": [
			{"name": "Vine Whip", "type": "Verdant", "power": 14},
			{"name": "Quick Scratch", "type": "Normal", "power": 11},
			{"name": "Briar Fang", "type": "Verdant", "power": 18},
		],
	},
	"blazeling": {
		"name": "Blazeling", "type": "Ember", "hp": 31, "atk": 15, "def": 10, "spd": 14,
		"sprite": "res://assets/sprites/blazeling.png",
		"moves": [
			{"name": "Ember Spark", "type": "Ember", "power": 14},
			{"name": "Flame Dash", "type": "Ember", "power": 18},
			{"name": "Quick Scratch", "type": "Normal", "power": 11},
		],
	},
	"finspark": {
		"name": "Finspark", "type": "Tide", "hp": 35, "atk": 14, "def": 11, "spd": 15,
		"sprite": "res://assets/sprites/finspark.png",
		"moves": [
			{"name": "Tide Flick", "type": "Tide", "power": 14},
			{"name": "Aqua Dart", "type": "Tide", "power": 18},
			{"name": "Reef Slap", "type": "Normal", "power": 12},
		],
	},
	"morphkin": {
		"name": "Morphkin", "type": "Aether", "hp": 35, "atk": 12, "def": 13, "spd": 12,
		"sprite": "res://assets/sprites/morphkin.png",
		"moves": [
			{"name": "Prism Ray", "type": "Aether", "power": 14},
			{"name": "Shimmer Pulse", "type": "Aether", "power": 18},
			{"name": "Tail Slap", "type": "Normal", "power": 11},
		],
	},
	"pipmouse": {
		"name": "Pipmouse", "type": "Normal", "hp": 22, "atk": 9, "def": 8, "spd": 13,
		"sprite": "res://assets/sprites/pipmouse.png",
		"moves": [{"name": "Nibble", "type": "Normal", "power": 9}, {"name": "Swift Dash", "type": "Normal", "power": 12}],
	},
	"peepchick": {
		"name": "Peepchick", "type": "Gale", "hp": 21, "atk": 10, "def": 7, "spd": 14,
		"sprite": "res://assets/sprites/peepchick.png",
		"moves": [{"name": "Peck", "type": "Gale", "power": 10}, {"name": "Gust Wing", "type": "Gale", "power": 13}],
	},
	"cottontuft": {
		"name": "Cottontuft", "type": "Verdant", "hp": 25, "atk": 8, "def": 10, "spd": 10,
		"sprite": "res://assets/sprites/cottontuft.png",
		"moves": [{"name": "Spore Puff", "type": "Verdant", "power": 10}, {"name": "Tackle", "type": "Normal", "power": 9}],
	},
	"twigsprout": {
		"name": "Twigsprout", "type": "Verdant", "hp": 26, "atk": 10, "def": 10, "spd": 9,
		"sprite": "res://assets/sprites/twigsprout.png",
		"moves": [{"name": "Leaf Flick", "type": "Verdant", "power": 11}, {"name": "Root Tap", "type": "Verdant", "power": 13}],
	},
	"fluffseed": {
		"name": "Fluffseed", "type": "Verdant", "hp": 23, "atk": 9, "def": 9, "spd": 12,
		"sprite": "res://assets/sprites/fluffseed.png",
		"moves": [{"name": "Spore Drift", "type": "Verdant", "power": 10}, {"name": "Seed Toss", "type": "Normal", "power": 11}],
	},
	"puddletad": {
		"name": "Puddletad", "type": "Tide", "hp": 24, "atk": 9, "def": 9, "spd": 11,
		"sprite": "res://assets/sprites/puddletad.png",
		"moves": [{"name": "Splash", "type": "Tide", "power": 11}, {"name": "Mud Slap", "type": "Normal", "power": 10}],
	},
	"dewsnail": {
		"name": "Dewsnail", "type": "Tide", "hp": 28, "atk": 8, "def": 13, "spd": 6,
		"sprite": "res://assets/sprites/dewsnail.png",
		"moves": [{"name": "Water Drop", "type": "Tide", "power": 10}, {"name": "Shell Bump", "type": "Normal", "power": 11}],
	},
	"nibblefin": {
		"name": "Nibblefin", "type": "Tide", "hp": 25, "atk": 11, "def": 9, "spd": 13,
		"sprite": "res://assets/sprites/nibblefin.png",
		"moves": [{"name": "Fin Slice", "type": "Tide", "power": 12}, {"name": "Bite", "type": "Normal", "power": 11}],
	},
}

const FISHING_ROD_TIERS: Array[Dictionary] = [
	{
		"id": "reed_rod", "name": "Reed Fishing Rod", "tier": 1, "min_level": 1, "price": 0,
		"zone_bonus": 0.0, "reel_speed": 1.0, "rarity_boost": 0.0, "accent": Color(0.22, 0.74, 0.97),
	},
	{
		"id": "willow_rod", "name": "Willow Angler Rod", "tier": 2, "min_level": 15, "price": 280,
		"zone_bonus": 0.18, "reel_speed": 1.15, "rarity_boost": 0.15, "accent": Color(0.20, 0.83, 0.60),
	},
	{
		"id": "silverstream_rod", "name": "Silverstream Rod", "tier": 3, "min_level": 35, "price": 950,
		"zone_bonus": 0.30, "reel_speed": 1.32, "rarity_boost": 0.30, "accent": Color(0.38, 0.65, 0.98),
	},
	{
		"id": "tidecaller_rod", "name": "Sovereign Tidecaller Rod", "tier": 4, "min_level": 60, "price": 2400,
		"zone_bonus": 0.42, "reel_speed": 1.48, "rarity_boost": 0.48, "accent": Color(0.66, 0.33, 0.97),
	},
	{
		"id": "grandmaster_rod", "name": "Grandmaster Aether Rod", "tier": 5, "min_level": 80, "price": 4800,
		"zone_bonus": 0.55, "reel_speed": 1.65, "rarity_boost": 0.70, "accent": Color(0.98, 0.75, 0.14),
	},
]

const FISHING_BAIT_DEFS: Dictionary = {
	"none": {"id": "none", "name": "Bare Hook", "fish_chance": 0.60, "rarity_boost": 0.0, "tagline": "60% Fish • 40% Wildkin", "accent": Color(0.58, 0.64, 0.72)},
	"river_worm": {"id": "river_worm", "name": "River Worms", "fish_chance": 1.00, "rarity_boost": 0.08, "tagline": "100% Fish Only (+8% Rare)", "accent": Color(0.98, 0.45, 0.09)},
	"honey_grub": {"id": "honey_grub", "name": "Honeyed Grub", "fish_chance": 0.75, "rarity_boost": 0.22, "tagline": "75% Fish • 25% Wildkin (+22% Rare)", "accent": Color(0.98, 0.75, 0.14)},
	"shimmer_lure": {"id": "shimmer_lure", "name": "Shimmer Lure", "fish_chance": 0.50, "rarity_boost": 0.32, "tagline": "50% Fish • 50% Wildkin (+32% Rare)", "accent": Color(0.22, 0.74, 0.97)},
	"aether_bait": {"id": "aether_bait", "name": "Aether Essence Bait", "fish_chance": 0.00, "rarity_boost": 0.25, "tagline": "100% Water Wildkin (+25% Rare)", "accent": Color(0.75, 0.52, 0.99)},
}

const FISH_SPECIES_DB: Dictionary = {
	"sunmeadow_minnow": {"id": "sunmeadow_minnow", "name": "Sunmeadow Minnow", "rarity": "Common", "min_level": 1, "min_lb": 0.1, "typ_lb": 0.25, "max_lb": 0.6, "trophy_lb": 0.48, "min_in": 3.0, "max_in": 6.5, "base_gold": 8, "weight": 30, "preferred": ["sunmeadow_village"]},
	"brook_perch": {"id": "brook_perch", "name": "Brook Perch", "rarity": "Common", "min_level": 1, "min_lb": 0.4, "typ_lb": 1.0, "max_lb": 2.6, "trophy_lb": 2.0, "min_in": 6.0, "max_in": 13.5, "base_gold": 16, "weight": 28, "preferred": ["sunmeadow_village"]},
	"silver_trout": {"id": "silver_trout", "name": "Silver Trout", "rarity": "Common", "min_level": 1, "min_lb": 0.9, "typ_lb": 2.4, "max_lb": 6.8, "trophy_lb": 5.0, "min_in": 10.0, "max_in": 23.0, "base_gold": 26, "weight": 26, "preferred": ["sunmeadow_village"]},
	"largemouth_bass": {"id": "largemouth_bass", "name": "Largemouth Bass", "rarity": "Uncommon", "min_level": 1, "min_lb": 1.2, "typ_lb": 3.6, "max_lb": 11.4, "trophy_lb": 8.5, "min_in": 11.0, "max_in": 25.0, "base_gold": 36, "weight": 22, "preferred": ["sunmeadow_village"]},
	"golden_carp": {"id": "golden_carp", "name": "Golden Carp", "rarity": "Uncommon", "min_level": 2, "min_lb": 2.0, "typ_lb": 5.8, "max_lb": 16.5, "trophy_lb": 12.5, "min_in": 13.0, "max_in": 29.0, "base_gold": 48, "weight": 18, "preferred": ["sunmeadow_village"]},
	"river_pike": {"id": "river_pike", "name": "River Pike", "rarity": "Uncommon", "min_level": 2, "min_lb": 2.8, "typ_lb": 7.4, "max_lb": 21.5, "trophy_lb": 16.0, "min_in": 18.0, "max_in": 40.0, "base_gold": 56, "weight": 16, "preferred": []},
	"channel_catfish": {"id": "channel_catfish", "name": "Channel Catfish", "rarity": "Rare", "min_level": 2, "min_lb": 3.4, "typ_lb": 9.5, "max_lb": 32.0, "trophy_lb": 23.0, "min_in": 16.0, "max_in": 39.0, "base_gold": 64, "weight": 14, "preferred": []},
	"crimson_salmon": {"id": "crimson_salmon", "name": "Crimson Salmon", "rarity": "Rare", "min_level": 3, "min_lb": 4.2, "typ_lb": 11.2, "max_lb": 28.5, "trophy_lb": 21.0, "min_in": 20.0, "max_in": 38.0, "base_gold": 82, "weight": 12, "preferred": []},
	"tidewater_snapper": {"id": "tidewater_snapper", "name": "Tidewater Snapper", "rarity": "Rare", "min_level": 4, "min_lb": 2.5, "typ_lb": 7.2, "max_lb": 19.5, "trophy_lb": 14.5, "min_in": 14.0, "max_in": 32.0, "base_gold": 98, "weight": 11, "preferred": []},
	"solara_sturgeon": {"id": "solara_sturgeon", "name": "Solara Sturgeon", "rarity": "Trophy Rare", "min_level": 5, "min_lb": 14.0, "typ_lb": 30.0, "max_lb": 68.0, "trophy_lb": 48.0, "min_in": 34.0, "max_in": 72.0, "base_gold": 165, "weight": 7, "preferred": []},
}

const ITEMS_DB: Dictionary = {
	"aether_prism": {"name": "Aether Prism", "desc": "Binds wild Wildkin in battle.", "price": 25, "sell": 10, "kind": "prism"},
	"herb_tonic": {"name": "Herb Tonic", "desc": "Restores 35 HP to a Wildkin.", "price": 20, "sell": 8, "kind": "heal", "heal": 35},
	"super_tonic": {"name": "Super Tonic", "desc": "Restores 90 HP to a Wildkin.", "price": 55, "sell": 22, "kind": "heal", "heal": 90},
	"crisp_sunapple": {"name": "Crisp Sunapple", "desc": "Equip/Use: Restores 18 HP automatically below 50% HP.", "price": 18, "sell": 7, "kind": "berry", "heal": 18},
	"blossom_peach": {"name": "Sweet Blossom Peach", "desc": "Equip/Use: Restores 40 HP automatically below 50% HP.", "price": 45, "sell": 18, "kind": "berry", "heal": 40},
	"sunberry_tart": {"name": "Sunberry Tart", "desc": "Warm bakery treat restoring 50 HP.", "price": 32, "sell": 12, "kind": "heal", "heal": 50},
	# Quest & Authentic Fishing Rods (Tier 1 via Barnaby Quest, Tiers 2-5 gated by Fishing Level & Gold!)
	"brass_reel": {"name": "Heirloom Brass Reel", "desc": "Angler Barnaby's lost brass fishing reel. Return it to him by the West Riverbank!", "price": 0, "sell": 0, "kind": "quest"},
	"reed_rod": {"name": "Reed Fishing Rod", "desc": "Tier 1 Rod (Lv. 1) — Earned from Angler Barnaby. Allows fishing along Solara's waters.", "price": 0, "sell": 0, "kind": "tool", "min_fishing_level": 1, "unique_tool": true},
	"willow_rod": {"name": "Willow Angler Rod", "desc": "Tier 2 Rod (Fishing Lv. 15) — +18% Catch Zone, 1.15x Reel Speed, +15% Rare/Trophy odds.", "price": 280, "sell": 0, "kind": "tool", "min_fishing_level": 15, "unique_tool": true},
	"silverstream_rod": {"name": "Silverstream Rod", "desc": "Tier 3 Rod (Fishing Lv. 35) — +30% Catch Zone, 1.32x Reel Speed, +30% Rare/Trophy odds.", "price": 950, "sell": 0, "kind": "tool", "min_fishing_level": 35, "unique_tool": true},
	"tidecaller_rod": {"name": "Sovereign Tidecaller Rod", "desc": "Tier 4 Rod (Fishing Lv. 60) — +42% Catch Zone, 1.48x Reel Speed, +48% Rare/Trophy odds.", "price": 2400, "sell": 0, "kind": "tool", "min_fishing_level": 60, "unique_tool": true},
	"grandmaster_rod": {"name": "Grandmaster Aether Rod", "desc": "Tier 5 Rod (Fishing Lv. 80) — +55% Catch Zone, 1.65x Reel Speed, +70% Rare/Trophy odds.", "price": 4800, "sell": 0, "kind": "tool", "min_fishing_level": 80, "unique_tool": true},
	# Authentic Baits with exact Fish vs Wildkin percentages & Rarity boosts!
	"river_worm": {"name": "River Worms", "desc": "100% Fish Only (+8% Rare) — pure angling bait for fish, Trophy lunkers & Gold.", "price": 15, "sell": 7, "kind": "bait"},
	"honey_grub": {"name": "Honeyed Grub", "desc": "75% Fish / 25% Wildkin (+22% Rare) — boosts Rare & Trophy fish size odds.", "price": 30, "sell": 15, "kind": "bait"},
	"shimmer_lure": {"name": "Shimmer Lure", "desc": "50% Fish / 50% Wildkin (+32% Rare) — attracts rare species & trophy bites.", "price": 45, "sell": 22, "kind": "bait"},
	"aether_bait": {"name": "Aether Essence Bait", "desc": "100% Water Wildkin (+25% Rare) — draws aquatic Wildkin every cast!", "price": 75, "sell": 35, "kind": "bait"},
	# Real Fish Species (sellable at Market Square & Tackle Shop!)
	"sunmeadow_minnow": {"name": "Sunmeadow Minnow", "desc": "Small brook minnow caught in Sunmeadow waters.", "price": 14, "sell": 8, "kind": "fish"},
	"brook_perch": {"name": "Brook Perch", "desc": "Sweet flaky perch prized in village chowders.", "price": 26, "sell": 16, "kind": "fish"},
	"silver_trout": {"name": "Silver Trout", "desc": "Delicate river trout with shimmering silver scales.", "price": 40, "sell": 26, "kind": "fish"},
	"largemouth_bass": {"name": "Largemouth Bass", "desc": "Hearty green-backed bass that puts up a spirited fight.", "price": 56, "sell": 36, "kind": "fish"},
	"golden_carp": {"name": "Golden Carp", "desc": "Prized glittering golden carp from Sunmeadow River.", "price": 72, "sell": 48, "kind": "fish"},
	"river_pike": {"name": "River Pike", "desc": "Long predatory river fish prized by trail cooks.", "price": 84, "sell": 56, "kind": "fish"},
	"channel_catfish": {"name": "Channel Catfish", "desc": "Heavy bottom-dwelling river catfish — true lunkers!", "price": 96, "sell": 64, "kind": "fish"},
	"crimson_salmon": {"name": "Crimson Salmon", "desc": "Vibrant highland salmon prized for restorative feasts.", "price": 120, "sell": 82, "kind": "fish"},
	"tidewater_snapper": {"name": "Tidewater Snapper", "desc": "Rare reef snapper sought after by coastal chefs.", "price": 145, "sell": 98, "kind": "fish"},
	"solara_sturgeon": {"name": "Solara Sturgeon", "desc": "Armored ancient river giant — a legendary Trophy catch!", "price": 240, "sell": 165, "kind": "fish"},
}

var active_bait_id: String = "none"
var active_tool_id: String = "" # Currently held active tool in hand (e.g. "reed_rod", future axes/pickaxes)

func reset_new_game(p_name: String, preset: String, top_name: String = "Classic", bottom_name: String = "Classic") -> void:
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
	current_interior_id = ""
	return_world_pos = Vector3(-2.4, 0.0, 7.6) # All new players spawn beside the Sunmeadow Waystone!
	party.clear()
	inventory = {
		"aether_prism": 5,
		"herb_tonic": 3,
		"crisp_sunapple": 2,
	}
	active_bait_id = "none"
	active_tool_id = ""
	caught_fish.clear()
	fish_records.clear()
	skills = {
		"harvesting": {"name": "Harvesting", "level": 1, "xp": 0, "unlocked": true},
		"fishing": {"name": "Fishing", "level": 1, "xp": 0, "unlocked": true},
		"mining": {"name": "Mining", "level": 1, "xp": 0, "unlocked": true},
	}
	flags = {
		"met_aldric": false,
		"bonded_starter": false,
		"defeated_kael_lab": false,
		"barnaby_rod_quest_started": false,
		"found_brass_reel": false,
		"earned_fishing_rod": false,
		"caught_first_fish": false,
		"harvested_first_fruit": false,
		"seen_prologue_cutscene": false,
		"seen_guildhall_cutscene": false,
		"seen_bond_cutscene": false,
	}
	save_game()
	state_changed.emit()

# ==============================================================================
# WILDKIN CREATION, HEALING & BONDING
# ==============================================================================
func create_wildkin(species_id: String, level: int = 1) -> Dictionary:
	var sp: Dictionary = SPECIES_DB.get(species_id, SPECIES_DB["bramblet"])
	var max_hp: int = int(sp["hp"]) + (level - 1) * 4
	return {
		"species_id": species_id,
		"name": sp["name"],
		"type": sp["type"],
		"level": level,
		"xp": 0,
		"next_xp": level * 35,
		"hp": max_hp,
		"max_hp": max_hp,
		"atk": int(sp["atk"]) + (level - 1) * 2,
		"def": int(sp["def"]) + (level - 1) * 2,
		"spd": int(sp["spd"]) + (level - 1) * 2,
		"held_item": "",
	}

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
	toast_requested.emit("Bonded with %s! You are now an Initiate of the Wildbound!" % SPECIES_DB[species_id]["name"])

func heal_party_full() -> void:
	for wk in party:
		wk["hp"] = wk["max_hp"]
	state_changed.emit()

func add_item(item_id: String, qty: int = 1) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + qty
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
# RUNESCAPE 1-99 SKILL XP CURVE (Exact OSRS progression!)
# ==============================================================================
func xp_for_level(lvl: int) -> int:
	if lvl <= 1:
		return 0
	var pts: float = 0.0
	for i in range(1, lvl):
		pts += floor(float(i) + 300.0 * pow(2.0, float(i) / 7.0))
	return int(floor(pts / 4.0))

func add_skill_xp(skill_id: String, amount: int, item_id: String = "") -> void:
	if not skills.has(skill_id):
		return
	var sk: Dictionary = skills[skill_id]
	sk["xp"] = int(sk["xp"]) + amount
	var cur_lvl: int = int(sk["level"])
	var leveled_to := -1
	while cur_lvl < 99 and int(sk["xp"]) >= xp_for_level(cur_lvl + 1):
		cur_lvl += 1
		sk["level"] = cur_lvl
		leveled_to = cur_lvl
	save_game()
	# Strictly client-local XP drop signal (only the earning player's HUD listens!)
	skill_xp_gained.emit(skill_id, amount, item_id)
	if leveled_to > 0:
		skill_leveled_up.emit(skill_id, leveled_to)
	state_changed.emit()

var _tex_cache: Dictionary = {}
var _crisp_tex_cache: Dictionary = {}
var _item_icon_cache: Dictionary = {}

# Shared doorway locations matching build_sunmeadow_scene.gd exact painted door centers & front-step walk thresholds!
const BUILDING_DOORS: Array[Dictionary] = [
	{"id": "wayfarer_lab", "name": "Wildbound Guildhall", "door_xz": Vector2(-9.95, -14.2), "door_y": 1.85, "door_w": 1.55, "door_h": 2.45, "exit_xz": Vector2(-10.0, -12.2)},
	{"id": "sanctuary_lodge", "name": "Sanctuary Lodge", "door_xz": Vector2(10.10, -14.2), "door_y": 1.82, "door_w": 1.50, "door_h": 2.40, "exit_xz": Vector2(10.0, -12.2)},
	{"id": "outfitter_shop", "name": "Outfitter Supply Shop", "door_xz": Vector2(-14.72, -1.85), "door_y": 1.65, "door_w": 1.25, "door_h": 2.15, "exit_xz": Vector2(-14.9, 0.2)},
	{"id": "talia_cottage", "name": "Baker Talia's Hearth Bakery", "door_xz": Vector2(16.0, -1.6), "door_y": 1.24, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(15.8, 0.3)},
	{"id": "sunmeadow_home", "name": "Your Home Cottage", "door_xz": Vector2(-24.25, -13.25), "door_y": 1.55, "door_w": 1.25, "door_h": 2.05, "exit_xz": Vector2(-24.4, -11.2)},
	{"id": "rowan_cottage", "name": "Carpenter Rowan's Cottage", "door_xz": Vector2(-32.75, -4.10), "door_y": 1.42, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(-32.2, -3.1)},
	{"id": "kael_home", "name": "Kael's Family Cottage", "door_xz": Vector2(-28.60, 5.70), "door_y": 1.50, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(-28.0, 6.6)},
	{"id": "orin_cottage", "name": "Keeper Orin's Lore Cottage", "door_xz": Vector2(24.15, -15.10), "door_y": 1.52, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(24.3, -13.1)},
	{"id": "fern_cottage", "name": "Herbalist Fern's Cottage", "door_xz": Vector2(32.55, -6.55), "door_y": 1.50, "door_w": 1.25, "door_h": 2.00, "exit_xz": Vector2(32.2, -4.6)},
	{"id": "pip_cottage", "name": "Miller Pip's Cottage", "door_xz": Vector2(31.85, 5.50), "door_y": 1.38, "door_w": 1.30, "door_h": 2.05, "exit_xz": Vector2(31.2, 6.5)},
	{"id": "sunmeadow_barn", "name": "Sunmeadow Red Barn", "door_xz": Vector2(-16.1, 22.0), "door_y": 1.55, "door_w": 2.20, "door_h": 2.50, "exit_xz": Vector2(-15.3, 24.0)},
]

# Fountain benches around the Central Fountain (hero sits cleanly facing INWARD; Wildkin lounges & animates naturally beside the bench!)
const FOUNTAIN_BENCHES: Array[Dictionary] = [
	{"id": "bench_north", "name": "North Fountain Bench", "pos_xz": Vector2(0.0, -5.0), "front_xz": Vector2(-0.68, -3.7), "face_dir": "down", "seat_player": Vector3(-0.68, 0.08, -4.82), "seat_wk": Vector3(-2.15, 0.04, -4.40), "wk_stand": Vector3(-2.15, 0.04, -4.40)},
	{"id": "bench_south", "name": "South Fountain Bench", "pos_xz": Vector2(0.0, 2.7), "front_xz": Vector2(0.0, 1.4), "face_dir": "up", "seat_player": Vector3(0.0, 0.30, 2.68), "seat_wk": Vector3(2.10, 0.04, 1.95), "wk_stand": Vector3(2.10, 0.04, 1.95)},
	{"id": "bench_west", "name": "West Fountain Bench", "pos_xz": Vector2(-4.2, -1.2), "front_xz": Vector2(-2.9, -1.2), "face_dir": "right", "seat_player": Vector3(-4.04, 0.08, -1.10), "seat_wk": Vector3(-3.30, 0.04, 0.35), "wk_stand": Vector3(-3.30, 0.04, 0.35)},
	{"id": "bench_east", "name": "East Fountain Bench", "pos_xz": Vector2(4.2, -1.2), "front_xz": Vector2(2.9, -1.2), "face_dir": "left", "seat_player": Vector3(4.04, 0.08, -1.10), "seat_wk": Vector3(3.30, 0.04, 0.35), "wk_stand": Vector3(3.30, 0.04, 0.35)},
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
		_crisp_tex_cache[res_path] = tex
	return tex

func get_item_icon(item_id: String) -> Texture2D:
	if _item_icon_cache.has(item_id):
		return _item_icon_cache[item_id]
	if item_id == "aether_prism":
		var ptex := load_tex("res://assets/sprites/aether-prism.png")
		if ptex != null:
			_item_icon_cache[item_id] = ptex
			return ptex
	# Crisp 32x32 hand-crafted pixel/storybook item icons (actual item shapes, never plain circles!)
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match item_id:
		"herb_tonic", "super_tonic":
			var liq := Color(0.24, 0.78, 0.36) if item_id == "herb_tonic" else Color(0.22, 0.62, 0.96)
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
		"reed_rod", "willow_rod", "silverstream_rod", "tidecaller_rod", "grandmaster_rod":
			var wood := Color(0.64, 0.48, 0.24)
			if item_id == "willow_rod": wood = Color(0.24, 0.72, 0.46)
			elif item_id == "silverstream_rod": wood = Color(0.45, 0.72, 0.96)
			elif item_id == "tidecaller_rod": wood = Color(0.68, 0.38, 0.94)
			elif item_id == "grandmaster_rod": wood = Color(0.98, 0.78, 0.20)
			for i in range(22):
				var x := 5 + i
				var y := 27 - i
				if x < 31 and y > 2:
					img.set_pixel(x, y, wood); img.set_pixel(x + 1, y, wood)
			for y in range(6, 22): img.set_pixel(26, y, Color(0.85, 0.94, 1.0))
			for x in range(24, 28): img.set_pixel(x, 22, Color(0.95, 0.26, 0.22))
			for x in range(24, 28): img.set_pixel(x, 23, Color(1.0, 1.0, 1.0))
		"brass_reel":
			for y in range(8, 25):
				for x in range(8, 25):
					var d := Vector2(x - 16.0, y - 16.0).length()
					if d <= 8.5 and d >= 2.5:
						img.set_pixel(x, y, Color(0.94, 0.76, 0.28) if d > 5.5 else Color(0.62, 0.44, 0.16))
		"river_worm", "honey_grub", "shimmer_lure", "aether_bait":
			var jar := Color(0.76, 0.54, 0.32)
			var accent := Color(0.92, 0.56, 0.56)
			if item_id == "honey_grub": accent = Color(0.98, 0.78, 0.22)
			elif item_id == "shimmer_lure": accent = Color(0.30, 0.80, 1.0)
			elif item_id == "aether_bait": accent = Color(0.76, 0.48, 1.0)
			var lid := Color(0.42, 0.28, 0.16)
			for y in range(8, 12):
				for x in range(10, 22): img.set_pixel(x, y, lid)
			for y in range(12, 26):
				for x in range(9, 23): img.set_pixel(x, y, jar)
			for y in range(17, 21):
				for x in range(12, 20): img.set_pixel(x, y, accent)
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
			for y in range(8, 24):
				for x in range(8, 24): img.set_pixel(x, y, Color(0.85, 0.72, 0.32))
	var tex := ImageTexture.create_from_image(img)
	_item_icon_cache[item_id] = tex
	return tex

func gain_wildkin_xp(wk: Dictionary, amount: int) -> bool:
	wk["xp"] = int(wk.get("xp", 0)) + amount
	var leveled := false
	while int(wk["xp"]) >= int(wk.get("next_xp", 35)):
		wk["xp"] = int(wk["xp"]) - int(wk.get("next_xp", 35))
		wk["level"] = int(wk["level"]) + 1
		wk["next_xp"] = int(wk["level"]) * 35
		wk["max_hp"] = int(wk["max_hp"]) + 4
		wk["hp"] = wk["max_hp"]
		wk["atk"] = int(wk["atk"]) + 2
		wk["def"] = int(wk["def"]) + 2
		wk["spd"] = int(wk["spd"]) + 2
		leveled = true
	state_changed.emit()
	return leveled

func has_any_fishing_rod() -> bool:
	for rod in FISHING_ROD_TIERS:
		if int(inventory.get(str(rod["id"]), 0)) > 0:
			return true
	return false

func get_best_fishing_rod() -> Dictionary:
	var best: Dictionary = {}
	for rod in FISHING_ROD_TIERS:
		if int(inventory.get(str(rod["id"]), 0)) > 0:
			if best.is_empty() or int(rod["tier"]) > int(best["tier"]):
				best = rod
	return best

func get_equipped_fishing_rod() -> Dictionary:
	if not active_tool_id.is_empty() and int(inventory.get(active_tool_id, 0)) > 0:
		for rod in FISHING_ROD_TIERS:
			if str(rod["id"]) == active_tool_id:
				return rod
	return {}

func is_fishing_rod_equipped() -> bool:
	return not get_equipped_fishing_rod().is_empty()

func get_active_tool_kind() -> String:
	if active_tool_id.is_empty() or int(inventory.get(active_tool_id, 0)) <= 0:
		return ""
	for rod in FISHING_ROD_TIERS:
		if str(rod["id"]) == active_tool_id:
			return "fishing_rod"
	var meta: Dictionary = ITEMS_DB.get(active_tool_id, {})
	return str(meta.get("tool_kind", ""))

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
	active_tool_id = item_id
	save_game()
	state_changed.emit()
	return true

func get_fish_sell_price(species_id: String, weight_lb: float, is_trophy: bool) -> int:
	var def: Dictionary = FISH_SPECIES_DB.get(species_id, {})
	if def.is_empty():
		return 10
	var ratio := weight_lb / maxf(0.1, float(def["typ_lb"]))
	var scaled := float(def["base_gold"]) * pow(maxf(0.45, ratio), 0.78)
	var trophy_mult := 1.75 if is_trophy else 1.0
	return maxi(5, int(round(scaled * trophy_mult)))

func get_trophy_fish_chance(fishing_lvl: int, rod_tier: int = 1, bait_rarity_boost: float = 0.0) -> float:
	# Authentic Lv. 1-99 + Rod Tier Trophy Curve:
	# Rare & meaningful for rookies (~1.5%-2.3% at Lv.1 Reed Rod), scaling up to ~27% for Lv.99 Grandmaster Anglers!
	var lvl_norm := clampf(float(maxi(1, fishing_lvl) - 1) / 98.0, 0.0, 1.0)
	var lvl_bonus := 0.095 * pow(lvl_norm, 0.85)
	var rod_bonus := 0.0
	match clampi(rod_tier, 1, 5):
		1: rod_bonus = 0.0
		2: rod_bonus = 0.025
		3: rod_bonus = 0.055
		4: rod_bonus = 0.090
		5: rod_bonus = 0.130
	var bait_bonus := maxf(0.0, bait_rarity_boost) * 0.10
	return clampf(0.015 + lvl_bonus + rod_bonus + bait_bonus, 0.015, 0.30)

func roll_caught_fish(zone_id: String, fishing_lvl: int, rarity_boost: float = 0.0, rod_tier: int = 1, bait_rarity_boost: float = 0.0) -> Dictionary:
	var pool: Array[Dictionary] = []
	for sp_id in FISH_SPECIES_DB.keys():
		var def: Dictionary = FISH_SPECIES_DB[sp_id]
		if int(def["min_level"]) <= maxi(1, fishing_lvl):
			pool.append(def)
	if pool.is_empty():
		pool.append(FISH_SPECIES_DB["sunmeadow_minnow"])

	var total_w := 0.0
	var weights: Array[float] = []
	for f in pool:
		var pref: Array = f.get("preferred", [])
		var hab_boost := 2.1 if zone_id in pref else 0.7
		var rar: String = str(f["rarity"])
		var r_bonus := 1.0
		if rarity_boost > 0.0:
			if rar == "Rare" or rar == "Trophy Rare":
				r_bonus = 1.0 + rarity_boost * 1.4
			elif rar == "Uncommon":
				r_bonus = 1.0 + rarity_boost * 0.6
		var w := float(f["weight"]) * hab_boost * r_bonus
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
	var trophy_chance := get_trophy_fish_chance(fishing_lvl, rod_tier, bait_rarity_boost)
	var is_trophy := randf() < trophy_chance
	var raw_w := 0.0
	var size_t := 0.5
	if is_trophy:
		# True Trophy lunker: guaranteed >= trophy_lb up to record max_lb!
		var master_bias := clampf(float(maxi(1, fishing_lvl) - 1) / 98.0 * 0.22 + float(maxi(0, rod_tier - 1)) * 0.05, 0.0, 0.35)
		var tr := clampf(pow(randf(), 1.35 - master_bias), 0.0, 1.0)
		raw_w = lerpf(trophy_w, max_w, tr)
		size_t = clampf((raw_w - min_w) / maxf(0.01, max_w - min_w), 0.72, 1.0)
	else:
		# Normal catch bell curve strictly below trophy threshold so trophy odds stay 100% honest!
		var norm_cap := maxf(min_w + 0.02, trophy_w * 0.96)
		var u := (randf() + randf() + randf()) / 3.0
		var lvl_nudge := clampf(float(maxi(1, fishing_lvl) - 1) / 98.0 * 0.14 + float(maxi(0, rod_tier - 1)) * 0.03, 0.0, 0.24)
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
	return {
		"species_id": str(picked["id"]),
		"name": str(picked["name"]),
		"rarity": str(picked["rarity"]),
		"weight_lb": weight_lb,
		"length_in": length_in,
		"is_trophy": is_trophy,
		"sell_gold": get_fish_sell_price(str(picked["id"]), weight_lb, is_trophy),
	}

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

func add_caught_fish(catch_res: Dictionary) -> Dictionary:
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

	var rec: Dictionary = fish_records.get(sp_id, {"max_lb": 0.0, "max_in": 0.0, "caught_count": 0, "trophy_count": 0})
	var prev_max := float(rec.get("max_lb", 0.0))
	var is_new_record := (prev_max > 0.0 and wt_lb > prev_max)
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

func get_kael_starter_species() -> String:
	match starter_species:
		"blazeling": return "finspark"
		"bramblet": return "blazeling"
		"finspark": return "bramblet"
		_: return "finspark"

func get_active_quest_text() -> String:
	if not starter_chosen:
		if bool(flags.get("seen_guildhall_cutscene", false)):
			return "Step up to a Resonance Pedestal in the Guildhall to bond with Bramblet, Blazeling, or Finspark!"
		return "Visit Guildmaster Aldric inside the NW Wildbound Guildhall for your Bonding Rite"
	if not bool(flags.get("defeated_kael_lab", false)):
		return "Spar with Rival Kael inside the Wildbound Guildhall!"
	if not flags.get("harvested_first_fruit", false):
		return "Shake a fruit tree in Sunmeadow Village to practice Harvesting"
	if not has_any_fishing_rod():
		if bool(flags.get("found_brass_reel", false)):
			return "Return the Heirloom Brass Reel to Angler Barnaby at the West Riverbank!"
		if bool(flags.get("barnaby_rod_quest_started", false)):
			return "Find Angler Barnaby's lost Brass Reel along the southern riverbank meadow!"
		return "Speak with Angler Barnaby at the West Riverbank to earn your first Fishing Rod"
	if not flags.get("caught_first_fish", false):
		return "Cast your Reed Fishing Rod along Sunmeadow River to reel in your first catch!"
	return "Explore Sunmeadow Village, train your Wildkin, and level up your skills!"

const RIGHT_FACING_BATTLE_SPRITES: Array[String] = [
	"blazeling", "nibblefin", "morphkin", "pipmouse", "twigsprout", "dewsnail",
]

const TINY_BATTLE_SPECIES: Array[String] = [
	"peepchick", "pipmouse", "dewsnail", "fluffseed", "puddletad", "twigsprout", "cottontuft",
]

func should_flip_battle_sprite(species_id: String, want_right: bool) -> bool:
	var naturally_right := species_id in RIGHT_FACING_BATTLE_SPRITES
	return (not naturally_right) if want_right else naturally_right

func type_multiplier(move_type: String, target_type: String) -> float:
	if move_type == "Verdant" and target_type == "Tide": return 1.5
	if move_type == "Tide" and target_type == "Ember": return 1.5
	if move_type == "Ember" and target_type == "Verdant": return 1.5
	if move_type == "Gale" and target_type == "Verdant": return 1.5
	if move_type == "Verdant" and target_type == "Ember": return 0.65
	if move_type == "Verdant" and target_type == "Gale": return 0.65
	if move_type == "Tide" and target_type == "Verdant": return 0.65
	if move_type == "Ember" and target_type == "Tide": return 0.65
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

func save_game() -> void:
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
		"return_world_pos": var_to_str(return_world_pos),
		"party": party,
		"inventory": inventory,
		"caught_fish": caught_fish,
		"fish_records": fish_records,
		"active_bait_id": active_bait_id,
		"active_tool_id": active_tool_id,
		"skills": skills,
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
	var pos_v: Variant = str_to_var(str(d.get("return_world_pos", "Vector3(0, 0, 4.2)")))
	if pos_v is Vector3:
		return_world_pos = pos_v
	party.clear()
	for wk in d.get("party", []):
		if typeof(wk) == TYPE_DICTIONARY:
			party.append(wk)
	if typeof(d.get("inventory", null)) == TYPE_DICTIONARY:
		inventory = d["inventory"]
	caught_fish.clear()
	for cf in d.get("caught_fish", []):
		if typeof(cf) == TYPE_DICTIONARY:
			caught_fish.append(cf)
	fish_records.clear()
	if typeof(d.get("fish_records", null)) == TYPE_DICTIONARY:
		fish_records = d["fish_records"]
	if typeof(d.get("skills", null)) == TYPE_DICTIONARY:
		skills = d["skills"]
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
	# Mirror the newer save to the other slot so both PCs stay aligned
	if loaded_from_dev:
		var lf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if lf != null:
			lf.store_string(JSON.stringify(d, "\t"))
			lf.close()
	state_changed.emit()
	return true
