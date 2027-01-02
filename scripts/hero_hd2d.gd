class_name HeroHD2D
extends Node3D

# High-Craft 8-Directional Hand-Painted HD-2D Hero Controller (Wayfarer M1 Prototype).
# Features:
# - Exact portrait-matched high-res 384x420 RGBA sprite sheets (zero blur, zero shader artifacts!)
# - Full 8-directional facing (S, SE, E, NE, N, NW, W, SW) for smooth 42-deg bridge crossings
# - Distance-driven 6-frame smooth walk/run cycle with torso-locked zero-wobble alignment
# - Subtle idle breathing, organic stride bounce, momentum lean, and grounded Contact AO boot shadow
# - Dedicated Front / Side / Back hand-painted seated poses for all 4 Fountain Benches

const WORLD_STAND_H := 2.22
const WORLD_SIT_H := 2.26 # Calibrated 1:1 with new 5-cell foreshortened isometric sit sheet!
const CELL_W := 384
const CELL_H := 420
const TILT_X_DEG := -18.0

const TEX_IDLE := "res://assets/sprites/hero_hd2d/wayfarer_m1_idle.png"
const TEX_IDLE_NOBAG := "res://assets/sprites/hero_hd2d/wayfarer_m1_nobag_idle.png"
const TEX_SIT := "res://assets/sprites/hero_hd2d/wayfarer_m1_sit.png"
const TEX_HELD_ROD := "res://assets/sprites/prop-held-fishing-rod.png"
const TEX_CHOP_RIGHT := "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_right.png"
const TEX_CHOP_RIGHT_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_right_fg.png"
const TEX_CHOP_UP := "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_up.png"
const TEX_CHOP_UP_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_up_fg.png"
const TEX_CHOP_DOWN := "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_down.png"
const TEX_CHOP_DOWN_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_down_fg.png"
const TEX_HARVEST_RIGHT := "res://assets/sprites/hero_hd2d/wayfarer_m1_harvest_right.png"
const TEX_HARVEST_RIGHT_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_harvest_right_fg.png"
const TEX_HARVEST_UP := "res://assets/sprites/hero_hd2d/wayfarer_m1_harvest_up.png"
const TEX_HARVEST_UP_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_harvest_up_fg.png"
const TEX_HARVEST_DOWN := "res://assets/sprites/hero_hd2d/wayfarer_m1_harvest_down.png"
const TEX_HARVEST_DOWN_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_harvest_down_fg.png"
const TEX_LOG_DIG := "res://assets/sprites/hero_hd2d/wayfarer_m1_log_dig.png"
const TEX_CAST_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_cast_fg.png"
const TEX_PET_KNEEL := "res://assets/sprites/hero-male-1-pet.png"
const TEX_KINDLE_KNEEL := "res://assets/sprites/hero-male-1-kindle.png"
const TEX_COOK_KNEEL := "res://assets/sprites/hero-male-1-cook.png"
const TEX_MILL_WORK := "res://assets/sprites/hero-male-1-mill-work.png"
const PET_CELL_W := 256
const COOK_CELL_W := 320
const PET_CELL_H := 320
const CHOP_CELL_W := 620
const CHOP_CELL_H := 440
# Exact pixel-measured right-fist grip centers (dx from cell center, dy from cell bottom) from *_fg.png alpha centroids!
const CHOP_FIST_PX := [
	Vector2(-21.0, 223.1), # Frame 0: Ready stance
	Vector2(-56.0, 343.0), # Frame 1: High-back NE wind-up (exact curled palm center)
	Vector2(111.0, 287.2), # Frame 2: Sideways NE->SW impact strike
	Vector2(67.0, 207.5),  # Frame 3: Low-SW follow-through
]
const CHOP_UP_FIST_PX := [
	Vector2(65.3, 185.8),  # Frame 0: Back-view ready stance (exact 0.0px fg fist centroid)
	Vector2(88.6, 343.0),  # Frame 1: High right wind-up (exact 0.0px fg fist centroid)
	Vector2(107.6, 325.4), # Frame 2: Forward North impact strike (exact 0.0px fg fist centroid)
	Vector2(75.6, 210.2),  # Frame 3: Waist follow-through (exact 0.0px fg fist centroid)
]
const CHOP_DOWN_FIST_PX := [
	Vector2(-73.5, 222.8), # Frame 0: Front-view ready stance
	Vector2(-70.0, 347.5), # Frame 1: High screen-left wind-up
	Vector2(14.3, 171.3),  # Frame 2: Forward downward impact strike
	Vector2(4.7, 200.7),   # Frame 3: Low follow-through
]
const HARVEST_FIST_PX := [
	Vector2(-33.1, 216.8), # Frame 0: Low ready crouch
	Vector2(85.9, 194.2),  # Frame 1: Low forward reach around plant stems
	Vector2(-104.8, 229.1),# Frame 2: Horizontal pull-back reaping sweep!
	Vector2(-32.5, 217.3), # Frame 3: Smooth recovery to ready crouch
]
const HARVEST_UP_FIST_PX := [
	Vector2(95.9, 135.7),  # Frame 0: Back-view low ready crouch
	Vector2(116.1, 137.1), # Frame 1: Low forward-right reach around stems
	Vector2(67.2, 165.8),  # Frame 2: Horizontal reaping pull-back!
	Vector2(90.7, 138.7),  # Frame 3: Smooth recovery
]
const HARVEST_DOWN_FIST_PX := [
	Vector2(-98.9, 127.1), # Frame 0: Front-view low ready crouch
	Vector2(-101.4, 93.4), # Frame 1: Low forward-left reach around stems
	Vector2(31.3, 113.0),  # Frame 2: Low horizontal reaping sweep across front!
	Vector2(-77.3, 131.9), # Frame 3: Smooth recovery
]
# Exact pixel-measured right-fist centers on all 6 hand-drawn caped swing sheets (0.0px drift with *_caped_*_fg.png!)
const CAPED_CHOP_FIST_PX := [
	Vector2(-22.5, 222.0),
	Vector2(-56.5, 344.5),
	Vector2(110.2, 288.4),
	Vector2(59.1, 198.5),
]
const CAPED_CHOP_UP_FIST_PX := [
	Vector2(68.5, 182.3),
	Vector2(85.6, 353.3),
	Vector2(112.0, 330.4),
	Vector2(78.8, 210.4),
]
const CAPED_CHOP_DOWN_FIST_PX := [
	Vector2(-77.2, 220.8),
	Vector2(-55.0, 374.0),
	Vector2(14.7, 169.8),
	Vector2(17.9, 196.1),
]
const CAPED_HARVEST_FIST_PX := [
	Vector2(-18.0, 219.0),
	Vector2(90.4, 191.4),
	Vector2(-109.9, 226.3),
	Vector2(-18.0, 219.0),
]
const CAPED_HARVEST_UP_FIST_PX := [
	Vector2(99.6, 129.8),
	Vector2(118.1, 134.6),
	Vector2(73.1, 160.6),
	Vector2(94.2, 131.0),
]
const CAPED_HARVEST_DOWN_FIST_PX := [
	Vector2(-97.7, 114.9),
	Vector2(-107.6, 83.0),
	Vector2(34.0, 116.0),
	Vector2(-73.2, 122.4),
]
# Preset-keyed extensible tool sprite tables (add future hero presets or axes/pickaxes here with zero code rewrites!)
const TOOL_SHEETS := {
	"hero-male-1": {
		"fishing_rod": {
			"idle_path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_idle_8dir.png",
			"idle_cell": Vector2i(760, 600),
			"walk_path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_down.png",
			"walk_cell": Vector2i(760, 600),
			"cast_path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_cast.png",
			"cast_cell": Vector2i(620, 440),
			"cast_tips": [Vector2(124.0, 318.0), Vector2(161.0, 319.0), Vector2(188.0, 334.0), Vector2(94.0, 340.0)],
		},
	},
}
const CAST_CELL := {
	"down": [0, false],
	"down_right": [1, false],
	"right": [2, false],
	"up_right": [3, false],
	"up": [3, false],
	"up_left": [3, true],
	"left": [2, true],
	"down_left": [1, true],
}
const ROD_IDLE_8DIR_CELL := {
	"down": 0,
	"down_right": 1,
	"right": 2,
	"up_right": 3,
	"up": 4,
	"up_left": 5,
	"left": 6,
	"down_left": 7,
}
# Exact pixel-measured (dx_from_center, dy_from_bottom) of the whip tip & reel hub across all 8 over-the-shoulder directions
const ROD_IDLE_TIPS := {
	"down": Vector2(257.0, 492.0),
	"down_right": Vector2(236.0, 492.0),
	"right": Vector2(-246.0, 511.0),
	"up_right": Vector2(-223.0, 542.0),
	"up": Vector2(-258.0, 492.0),
	"up_left": Vector2(-258.0, 492.0),
	"left": Vector2(258.0, 489.0),
	"down_left": Vector2(225.0, 540.0),
}
# Exact open-air mid-shaft gleam anchor (72% up the diagonal rod — safely outside hero's face/neck in ALL 8 directions!)
const ROD_IDLE_REELS := {
	"down": Vector2(182.0, 444.0),
	"down_right": Vector2(165.0, 444.0),
	"right": Vector2(-175.0, 456.0),
	"up_right": Vector2(-156.0, 482.0),
	"up": Vector2(-182.0, 444.0),
	"up_left": Vector2(-182.0, 444.0),
	"left": Vector2(182.0, 442.0),
	"down_left": Vector2(158.0, 480.0),
}
const ROD_CAST_REELS := [Vector2(88.0, 294.0), Vector2(118.0, 296.0), Vector2(138.0, 304.0), Vector2(68.0, 302.0)]

# All 20 Solara Fishing Rods — Hand-crafted in-hand material palette, reel accent, metallic finish & prestige VFX!
# T1-T12: Grounded woods, bone, metals & coral (NO glow). T13-T20: Subtle -> mythic animated prestige auras & motes!
const ROD_VISUAL_STYLES := {
	"reed_rod":         {"shaft": Color(0.70, 0.57, 0.36), "reel": Color(0.76, 0.62, 0.34), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.00, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"bamboo_rod":       {"shaft": Color(0.68, 0.72, 0.30), "reel": Color(0.32, 0.56, 0.28), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.00, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"ashwood_rod":      {"shaft": Color(0.84, 0.74, 0.54), "reel": Color(0.42, 0.44, 0.48), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.05, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"willow_rod":       {"shaft": Color(0.42, 0.66, 0.28), "reel": Color(0.86, 0.72, 0.28), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.08, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"cedar_rod":        {"shaft": Color(0.64, 0.30, 0.16), "reel": Color(0.76, 0.48, 0.24), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.10, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"riverbone_rod":    {"shaft": Color(0.92, 0.89, 0.76), "reel": Color(0.82, 0.74, 0.52), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.12, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"coppertip_rod":    {"shaft": Color(0.46, 0.26, 0.18), "reel": Color(0.92, 0.52, 0.32), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.35, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"silverstream_rod": {"shaft": Color(0.46, 0.74, 0.96), "reel": Color(0.88, 0.93, 0.98), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.55, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"ironwood_rod":     {"shaft": Color(0.32, 0.30, 0.34), "reel": Color(0.64, 0.68, 0.74), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.48, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"amberfin_rod":     {"shaft": Color(0.88, 0.52, 0.14), "reel": Color(1.00, 0.76, 0.18), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.42, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"brassweave_rod":   {"shaft": Color(0.76, 0.58, 0.24), "reel": Color(0.94, 0.78, 0.34), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.58, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"coralspine_rod":   {"shaft": Color(0.94, 0.38, 0.38), "reel": Color(0.96, 0.88, 0.80), "glow": Color(0.0, 0.0, 0.0),  "metal": 0.25, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"tidecaller_rod":   {"shaft": Color(0.42, 0.26, 0.78), "reel": Color(0.80, 0.44, 1.00), "glow": Color(0.0, 0.0, 0.0),   "metal": 0.50, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"mythril_rod":      {"shaft": Color(0.76, 0.88, 1.00), "reel": Color(0.94, 0.97, 1.00), "glow": Color(0.0, 0.0, 0.0),   "metal": 0.74, "gstr": 0.00, "fx": 0.0, "tip_s": 0.00, "reel_s": 0.00, "motes": 0,  "orbit": 0, "light": 0.00},
	"stormglass_rod":   {"shaft": Color(0.38, 0.88, 0.94), "reel": Color(0.66, 0.96, 1.00), "glow": Color(0.26, 0.95, 1.00), "metal": 0.64, "gstr": 0.78, "fx": 2.0, "tip_s": 0.28, "reel_s": 0.20, "motes": 11, "orbit": 0, "light": 0.36},
	"sunforged_rod":    {"shaft": Color(0.96, 0.64, 0.18), "reel": Color(1.00, 0.84, 0.26), "glow": Color(1.00, 0.74, 0.20), "metal": 0.68, "gstr": 0.86, "fx": 3.0, "tip_s": 0.32, "reel_s": 0.24, "motes": 12, "orbit": 0, "light": 0.48},
	"grandmaster_rod":  {"shaft": Color(0.24, 0.20, 0.30), "reel": Color(0.86, 0.44, 1.00), "glow": Color(0.82, 0.44, 1.00), "metal": 0.66, "gstr": 0.94, "fx": 4.0, "tip_s": 0.34, "reel_s": 0.28, "motes": 13, "orbit": 0, "light": 0.56},
	"leviathan_rod":    {"shaft": Color(0.14, 0.64, 0.72), "reel": Color(0.32, 0.96, 0.92), "glow": Color(0.20, 0.98, 0.92), "metal": 0.60, "gstr": 1.02, "fx": 5.0, "tip_s": 0.38, "reel_s": 0.30, "motes": 15, "orbit": 0, "light": 0.65},
	"celestial_rod":    {"shaft": Color(0.72, 0.78, 0.94), "reel": Color(1.00, 0.86, 0.42), "glow": Color(0.86, 0.92, 1.00), "metal": 0.76, "gstr": 1.08, "fx": 6.0, "tip_s": 0.40, "reel_s": 0.30, "motes": 15, "orbit": 1, "light": 0.72},
	"solara_apex_rod":  {"shaft": Color(1.00, 0.90, 0.56), "reel": Color(0.34, 0.94, 1.00), "glow": Color(1.00, 0.86, 0.34), "metal": 0.84, "gstr": 1.22, "fx": 7.0, "tip_s": 0.48, "reel_s": 0.34, "motes": 18, "orbit": 2, "light": 0.90},
}

# All 20 Solara Woodcutting Axes — Grounded stone/wood/metal (T1-T14, ZERO glow) -> Elite animated prestige auras (T15-T20 Lv. 70-95)!
const AXE_VISUAL_STYLES := {
	"flintstone_axe":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.00, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"copperwood_axe":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.24, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"tinbronze_axe":     {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.30, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"forgediron_axe":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.36, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"temperedsteel_axe": {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.45, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"timberwright_axe":  {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.40, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"deepiron_axe":      {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.46, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"silveredge_axe":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.56, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"gildedbrass_axe":   {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.60, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"ambersteel_axe":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.54, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"cobaltforge_axe":   {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.58, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"crimsonite_axe":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.56, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"heartwood_axe":     {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.34, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"starforged_axe":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.72, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"stormglass_axe":    {"glow": Color(0.28, 0.94, 1.00), "metal": 0.66, "gstr": 0.84, "fx": 2.0, "motes": 11, "orbit": 0, "light": 0.40},
	"sunforged_axe":     {"glow": Color(1.00, 0.64, 0.16), "metal": 0.70, "gstr": 0.92, "fx": 3.0, "motes": 12, "orbit": 0, "light": 0.50},
	"grandmaster_axe":   {"glow": Color(0.84, 0.44, 1.00), "metal": 0.68, "gstr": 0.98, "fx": 4.0, "motes": 13, "orbit": 0, "light": 0.58},
	"elderwood_axe":     {"glow": Color(0.22, 0.96, 0.52), "metal": 0.62, "gstr": 1.05, "fx": 8.0, "motes": 15, "orbit": 0, "light": 0.66},
	"celestial_axe":     {"glow": Color(0.92, 0.94, 1.00), "metal": 0.78, "gstr": 1.12, "fx": 6.0, "motes": 15, "orbit": 1, "light": 0.74},
	"solara_apex_axe":   {"glow": Color(1.00, 0.86, 0.32), "metal": 0.86, "gstr": 1.24, "fx": 7.0, "motes": 18, "orbit": 2, "light": 0.92},
}

# All 20 Solara Forager's Sickles — Grounded stone/wood/metal (T1-T14, ZERO glow) -> Elite animated prestige auras (T15-T20 Lv. 70-95)!
const SICKLE_VISUAL_STYLES := {
	"flint_sickle":         {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.00, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"copperwood_sickle":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.24, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"tinbronze_sickle":     {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.30, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"forgediron_sickle":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.36, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"temperedsteel_sickle": {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.45, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"herbalist_sickle":     {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.42, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"deepiron_sickle":      {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.46, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"silverleaf_sickle":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.58, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"gildedbrass_sickle":   {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.62, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"amberbloom_sickle":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.56, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"cobalt_sickle":        {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.58, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"crimsonbriar_sickle":  {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.56, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"sylvan_sickle":        {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.36, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"starforged_sickle":    {"glow": Color(0.0, 0.0, 0.0),   "metal": 0.72, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"stormglass_sickle":    {"glow": Color(0.28, 0.94, 1.00), "metal": 0.56, "gstr": 0.46, "fx": 2.0, "motes": 11, "orbit": 0, "light": 0.36},
	"sunforged_sickle":     {"glow": Color(1.00, 0.64, 0.16), "metal": 0.60, "gstr": 0.50, "fx": 3.0, "motes": 12, "orbit": 0, "light": 0.44},
	"grandmaster_sickle":   {"glow": Color(0.84, 0.44, 1.00), "metal": 0.58, "gstr": 0.54, "fx": 4.0, "motes": 13, "orbit": 0, "light": 0.50},
	"elderbloom_sickle":    {"glow": Color(0.22, 0.96, 0.52), "metal": 0.54, "gstr": 0.56, "fx": 8.0, "motes": 15, "orbit": 0, "light": 0.56},
	"celestial_sickle":     {"glow": Color(0.92, 0.94, 1.00), "metal": 0.66, "gstr": 0.58, "fx": 6.0, "motes": 15, "orbit": 1, "light": 0.62},
	"solara_apex_sickle":   {"glow": Color(1.00, 0.86, 0.32), "metal": 0.72, "gstr": 0.64, "fx": 7.0, "motes": 18, "orbit": 2, "light": 0.76},
}
const PICKAXE_VISUAL_STYLES := {
	"flint_pickaxe":         {"glow": Color(0.70, 0.68, 0.62), "metal": 0.08, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"copper_pickaxe":        {"glow": Color(0.88, 0.52, 0.30), "metal": 0.16, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"tinbronze_pickaxe":     {"glow": Color(0.84, 0.68, 0.34), "metal": 0.20, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"forgediron_pickaxe":    {"glow": Color(0.56, 0.58, 0.62), "metal": 0.22, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"temperedsteel_pickaxe": {"glow": Color(0.78, 0.82, 0.88), "metal": 0.28, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"quarryman_pickaxe":     {"glow": Color(0.68, 0.62, 0.52), "metal": 0.24, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"deepiron_pickaxe":      {"glow": Color(0.46, 0.52, 0.60), "metal": 0.28, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"silvervein_pickaxe":    {"glow": Color(0.84, 0.88, 0.96), "metal": 0.38, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"gildedbrass_pickaxe":   {"glow": Color(0.94, 0.80, 0.32), "metal": 0.42, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"amberstone_pickaxe":    {"glow": Color(0.96, 0.64, 0.20), "metal": 0.44, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"cobalt_pickaxe":        {"glow": Color(0.36, 0.56, 0.92), "metal": 0.48, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"crimsonite_pickaxe":    {"glow": Color(0.90, 0.28, 0.34), "metal": 0.50, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"mythril_pickaxe":       {"glow": Color(0.56, 0.84, 0.98), "metal": 0.54, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"starforged_pickaxe":    {"glow": Color(0.86, 0.90, 0.98), "metal": 0.58, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"stormglass_pickaxe":    {"glow": Color(0.28, 0.94, 1.00), "metal": 0.56, "gstr": 0.46, "fx": 2.0, "motes": 11, "orbit": 0, "light": 0.36},
	"sunforged_pickaxe":     {"glow": Color(1.00, 0.64, 0.16), "metal": 0.60, "gstr": 0.50, "fx": 3.0, "motes": 12, "orbit": 0, "light": 0.44},
	"grandmaster_pickaxe":   {"glow": Color(0.80, 0.44, 1.00), "metal": 0.58, "gstr": 0.54, "fx": 4.0, "motes": 13, "orbit": 0, "light": 0.50},
	"earthshaker_pickaxe":   {"glow": Color(0.22, 0.96, 0.52), "metal": 0.54, "gstr": 0.56, "fx": 8.0, "motes": 15, "orbit": 0, "light": 0.56},
	"celestial_pickaxe":     {"glow": Color(0.92, 0.94, 1.00), "metal": 0.66, "gstr": 0.58, "fx": 6.0, "motes": 15, "orbit": 1, "light": 0.62},
	"solara_apex_pickaxe":   {"glow": Color(1.00, 0.86, 0.32), "metal": 0.72, "gstr": 0.64, "fx": 7.0, "motes": 18, "orbit": 2, "light": 0.76},
}
const BOW_VISUAL_STYLES := {
	"ashwood_shortbow":      {"glow": Color(0.76, 0.58, 0.36), "metal": 0.06, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"willow_hunting_bow":    {"glow": Color(0.62, 0.72, 0.44), "metal": 0.10, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"birch_recurve_bow":     {"glow": Color(0.86, 0.80, 0.66), "metal": 0.16, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"oak_longbow":           {"glow": Color(0.80, 0.58, 0.28), "metal": 0.22, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"pine_composite_bow":    {"glow": Color(0.64, 0.50, 0.34), "metal": 0.28, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"ironbark_warbow":       {"glow": Color(0.68, 0.36, 0.28), "metal": 0.36, "gstr": 0.00, "fx": 0.0, "motes": 0,  "orbit": 0, "light": 0.00},
	"yew_greatbow":          {"glow": Color(0.96, 0.78, 0.28), "metal": 0.48, "gstr": 0.36, "fx": 3.0, "motes": 8,  "orbit": 0, "light": 0.28},
	"solara_sovereign_bow":  {"glow": Color(0.36, 0.94, 1.00), "metal": 0.68, "gstr": 0.60, "fx": 7.0, "motes": 16, "orbit": 2, "light": 0.68},
}
const ROD_WALK_SHEETS := {
	"down": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_down.png", "frames": 6, "flip": false},
	"down_right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_down_right.png", "frames": 4, "flip": false},
	"right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_right.png", "frames": 6, "flip": false},
	"up_right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_up_right.png", "frames": 4, "flip": false},
	"up": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_up.png", "frames": 6, "flip": false},
	"up_left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_up_left.png", "frames": 4, "flip": false},
	"left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_left.png", "frames": 6, "flip": false},
	"down_left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_grip_walk_down_left.png", "frames": 4, "flip": false},
}
const WALK_SHEETS := {
	"down": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_down.png", "frames": 6, "flip": false},
	"down_right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_down_right.png", "frames": 6, "flip": false},
	"right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_right.png", "frames": 6, "flip": false},
	"up_right": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_up_right.png", "frames": 6, "flip": false},
	"up": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_up.png", "frames": 6, "flip": false},
	"up_left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_up_right.png", "frames": 6, "flip": true},
	"left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_right.png", "frames": 6, "flip": true},
	"down_left": {"path": "res://assets/sprites/hero_hd2d/wayfarer_m1_walk_down_right.png", "frames": 6, "flip": true},
}

const IDLE_CELL := {
	"down": [0, false],
	"down_right": [1, false],
	"right": [2, false],
	"up_right": [3, false],
	"up": [4, false],
	"up_left": [3, true],
	"left": [2, true],
	"down_left": [1, true],
}

const SIT_CELL := {
	"down": [0, false],
	"down_right": [1, false],
	"right": [2, false],
	"up_right": [3, false],
	"up": [4, false],
	"up_left": [3, true],
	"left": [2, true],
	"down_left": [1, true],
}

const OutfitShader3D := preload("res://shaders/outfit_recolor_3d.gdshader")
const OutfitFgShader3D := preload("res://shaders/outfit_recolor_fg_3d.gdshader")
const PaintedRodShader3D := preload("res://shaders/painted_rod_3d.gdshader")

const TOOL_2H_ANCHORS := {
	"caped_axe_right": [
		[Vector2(32.1, 241.9), 37.4, 72.0, true],
		[Vector2(-61.8, 348.2), 50.4, 86.8, true],
		[Vector2(56.0, 217.0), 34.0, 86.0, true],
		[Vector2(-9.7, 212.9), -25.8, 62.0, true],
	],
	"caped_axe_up": [
		[Vector2(40.0, 241.0), 42.0, 88.0, false],
		[Vector2(38.0, 338.0), 124.0, 92.0, true],
		[Vector2(62.0, 296.0), 34.0, 92.0, false],
		[Vector2(36.0, 224.0), -18.0, 86.0, false],
	],
	"caped_axe_down": [
		[Vector2(11.2, 217.4), 30.0, 72.3, true],
		[Vector2(-57.0, 370.0), 41.0, 96.0, true],
		[Vector2(16.8, 199.7), -113.6, 74.7, false],
		[Vector2(11.2, 217.4), 30.0, 72.3, true],
	],
	"caped_pick_right": [
		[Vector2(-6.8, 243.6), 140.7, 107.5, false],
		[Vector2(-60.8, 337.3), 116.2, 65.5, false],
		[Vector2(41.4, 226.3), 30.3, 94.7, false],
		[Vector2(8.7, 194.3), -27.8, 94.1, false],
	],
	"caped_pick_up": [
		[Vector2(40.0, 241.0), 42.0, 90.0, false],
		[Vector2(38.0, 338.0), 124.0, 94.0, false],
		[Vector2(62.0, 296.0), 34.0, 94.0, false],
		[Vector2(36.0, 224.0), -18.0, 88.0, false],
	],
	"caped_pick_down": [
		[Vector2(4.5, 215.1), 29.8, 98.1, false],
		[Vector2(-59.0, 370.0), 41.0, 98.0, true],
		[Vector2(14.7, 196.3), -113.3, 89.3, true],
		[Vector2(4.5, 215.1), 29.8, 98.1, false],
	],
	"caped_sickle_right": [
		[Vector2(-37.4, 177.3), -31.0, 18.0, false],
		[Vector2(32.6, 162.8), -26.1, 30.0, false],
		[Vector2(-108.2, 205.0), -73.8, 23.5, true],
		[Vector2(-37.4, 177.3), -31.0, 18.0, false],
	],
	"caped_sickle_up": [
		[Vector2(76.3, 130.9), 29.8, 18.0, false],
		[Vector2(54.3, 108.0), 8.0, 23.6, false],
		[Vector2(71.9, 114.8), 2.8, 18.0, false],
		[Vector2(74.9, 130.8), 35.9, 28.2, false],
	],
	"caped_sickle_down": [
		[Vector2(-60.6, 160.4), -31.9, 24.4, false],
		[Vector2(-99.1, 236.2), 128.1, 24.1, true],
		[Vector2(5.3, 148.6), -56.7, 25.5, true],
		[Vector2(-59.7, 161.2), -31.5, 23.8, false],
	],
	"axe_right": [
		[Vector2(24.2, 239.6), 43.4, 75.7, true],
		[Vector2(13.7, 385.5), 146.9, 96.1, true],
		[Vector2(50.0, 238.0), 30.0, 80.8, true],
		[Vector2(-23.8, 221.8), -27.2, 62.0, true],
	],
	"axe_up": [
		[Vector2(48.0, 222.0), 42.0, 88.0, false],
		[Vector2(44.0, 358.0), 124.0, 92.0, true],
		[Vector2(66.0, 314.0), 34.0, 92.0, false],
		[Vector2(44.0, 212.0), -18.0, 86.0, false],
	],
	"axe_down": [
		[Vector2(13.4, 229.8), 133.5, 106.8, false],
		[Vector2(-60.0, 362.0), 44.0, 95.0, true],
		[Vector2(-19.1, 207.3), -41.9, 62.0, true],
		[Vector2(-25.2, 194.6), 22.2, 51.9, true],
	],
	"pick_right": [
		[Vector2(5.1, 241.8), 21.1, 92.2, false],
		[Vector2(4.0, 385.4), 141.1, 92.3, false],
		[Vector2(51.2, 240.2), 43.4, 88.5, false],
		[Vector2(12.6, 203.1), -27.3, 82.7, false],
	],
	"pick_up": [
		[Vector2(48.0, 222.0), 42.0, 90.0, false],
		[Vector2(44.0, 358.0), 124.0, 94.0, false],
		[Vector2(66.0, 314.0), 34.0, 94.0, false],
		[Vector2(44.0, 212.0), -18.0, 88.0, false],
	],
	"pick_down": [
		[Vector2(2.0, 218.0), 28.0, 94.0, false],
		[Vector2(-64.5, 361.0), 42.1, 110.3, true],
		[Vector2(0.0, 178.2), -131.0, 82.5, true],
		[Vector2(2.0, 218.0), 28.0, 94.0, false],
	],
	"sickle_right": [
		[Vector2(-29.8, 200.4), -18.5, 21.7, false],
		[Vector2(11.3, 179.7), -23.3, 18.0, false],
		[Vector2(62.4, 243.5), 52.1, 27.5, false],
		[Vector2(-41.9, 187.9), -31.2, 18.0, false],
	],
	"sickle_up": [
		[Vector2(57.6, 108.9), -31.7, 19.5, false],
		[Vector2(48.8, 94.3), -45.0, 18.0, false],
		[Vector2(59.2, 113.1), -22.3, 27.8, false],
		[Vector2(55.4, 109.5), -32.3, 19.4, false],
	],
	"sickle_down": [
		[Vector2(-73.1, 91.4), -142.6, 18.0, false],
		[Vector2(-79.0, 132.8), -151.9, 27.9, true],
		[Vector2(16.5, 90.0), -33.1, 18.0, true],
		[Vector2(-69.6, 118.5), -54.1, 24.5, true],
	],
}

var _sprite: Sprite3D
var _tool_sprite: Sprite3D
var _east_fist_sprite: Sprite3D
var _east_fist_mat: ShaderMaterial = null
var _swing_arm_pivot: Node3D = null
var _swing_arm_sprite: Sprite3D = null
var _swing_arm_fg_sprite: Sprite3D = null
var _swing_arm_up_sprite: Sprite3D = null
var _swing_arm2_pivot: Node3D = null
var _swing_arm2_sprite: Sprite3D = null
var _swing_arm2_fg_sprite: Sprite3D = null
var _swing_arm2_up_sprite: Sprite3D = null
var _swing_arm_mat: ShaderMaterial = null
var _swing_arm_fg_mat: ShaderMaterial = null
var _swing_arm_up_mat: ShaderMaterial = null
var _using_rigged_swing_arm: bool = false
var _rod_mat: ShaderMaterial
var _outfit_mat: ShaderMaterial
var _shadow_disc: MeshInstance3D
var _tex_cache: Dictionary = {}
var _tool_grip_cache: Dictionary = {}

var _preset_id: String = "hero-male-1"
var _top_name: String = "Classic"
var _bottom_name: String = "Classic"
var _preview_flat: bool = false

var _dir8: String = "down"
var _state: String = "Idle" # "Idle" | "Walk" | "Run" | "Sit" | "Fish" | "Chop"
var _active_tool_kind: String = "" # "" | "fishing_rod" | "woodcutting_axe" | "harvesting_sickle" | "mining_pickaxe" | "hunting_bow"
var _active_rod_id: String = "reed_rod"
var _active_axe_id: String = "flintstone_axe"
var _active_sickle_id: String = "flint_sickle"
var _active_pickaxe_id: String = "flint_pickaxe"
var _active_bow_id: String = "ashwood_shortbow"
var _is_fishing: bool = false
var _fish_water_target: Vector3 = Vector3.ZERO
var _is_chopping: bool = false
var _is_harvesting: bool = false
var _harvest_is_tree: bool = false
var _harvest_bare_handed: bool = false
var _is_mining: bool = false
var _is_petting: bool = false
const TEX_BOW_RIGHT := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_right.png"
const TEX_BOW_RIGHT_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_right_fg.png"
const TEX_BOW_UP := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_up.png"
const TEX_BOW_DOWN := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_down.png"
const TEX_BOW_DOWN_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_down_fg.png"
const TEX_BOW_DOWN_RIGHT := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_down_right.png"
const TEX_BOW_DOWN_RIGHT_FG := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_down_right_fg.png"
const TEX_BOW_UP_RIGHT := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_up_right.png"
const TEX_BOW_STEEP_DOWN := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_steep_down.png"
const TEX_BOW_STEEP_UP := "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_steep_up.png"
# Exact pixel-measured [nock_px, tip_px] in sprite coordinates (origin bottom-center x=310, y=560) for all 7 baked bow sheets!
const BAKED_BOW_ARROW_LAYOUT := {
	TEX_BOW_RIGHT:      [Vector2(-20.0, 310.0), Vector2( 174.0, 311.0)],
	TEX_BOW_DOWN_RIGHT: [Vector2(-21.0, 313.0), Vector2( 167.0, 279.0)],
	TEX_BOW_DOWN:       [Vector2(-23.0, 315.0), Vector2( 156.0, 221.0)],
	TEX_BOW_STEEP_DOWN: [Vector2( -8.0, 316.0), Vector2( 133.0, 120.0)],
	TEX_BOW_UP_RIGHT:   [Vector2( 18.0, 321.0), Vector2( 172.0, 359.0)],
	TEX_BOW_UP:         [Vector2( 47.0, 315.0), Vector2(-144.0, 408.0)],
	TEX_BOW_STEEP_UP:   [Vector2( 46.0, 308.0), Vector2( -75.0, 470.0)],
}
const BOW_CELL_W := 620
const BOW_CELL_H := 440
const BOW_BAKED_CELL_W := 620
const BOW_BAKED_CELL_H := 560

var _is_cooking: bool = false
var _is_bow_aiming: bool = false
var _using_baked_bow_sheet: bool = false
var _active_baked_bow_path: String = ""
var _using_baked_tool_sheet: bool = false
var _using_2h_tool_sheet: bool = false
var _active_2h_sheet_key: String = ""
var _active_2h_fg_path: String = ""
var _bow_aim_target: Vector3 = Vector3.ZERO
var _bow_release_t: float = 0.0
var _bow_aim_dir_id: String = "right"
var _last_bow_pose_key: String = ""
var _bow_arrow_sprite: Sprite3D = null
var _bow_arrow_loaded_id: String = ""
var _bow_str_top: MeshInstance3D = null
var _bow_str_bot: MeshInstance3D = null
var _bow_str_mat: StandardMaterial3D = null
var _cook_mode: String = "cook" # "cook" | "stoke" | "ignite:<firestriker_id>"
var _cook_phase: float = 0.0
var _cook_prop_sprite: Sprite3D = null
var _cook_skillet_tex: ImageTexture = null
var _cook_log_tex: ImageTexture = null
var _cape_mesh: MeshInstance3D = null
var _cape_mat: ShaderMaterial = null
var _cape_front_mesh: MeshInstance3D = null
var _cape_front_mat: ShaderMaterial = null
var _cape_arm_fg_sprite: Sprite3D = null
var _cape_arm_fg_mat: ShaderMaterial = null
var _using_baked_caped_sheet: bool = false
var _baked_emblem_key: String = ""
var _baked_emblem_frame: int = 0

# Exact pixel-measured rear cloak panel anchors [cx, cy, half_w, half_h, lean_rad, cell_aspect] for cloth-projected skill emblems!
const BAKED_CAPE_EMBLEM_LAYOUT := {
	"chop_up": [
		[0.464, 0.525, 0.078, 0.110, -0.06, 1.409],
		[0.464, 0.514, 0.078, 0.110, -0.06, 1.409],
		[0.464, 0.539, 0.078, 0.110, -0.06, 1.409],
		[0.464, 0.530, 0.078, 0.110, -0.06, 1.409],
	],
	"harvest_up": [
		[0.464, 0.652, 0.072, 0.098, -0.06, 1.409],
		[0.464, 0.645, 0.072, 0.098, -0.06, 1.409],
		[0.464, 0.661, 0.072, 0.098, -0.06, 1.409],
		[0.464, 0.654, 0.072, 0.098, -0.06, 1.409],
	],
	"bow_up": [
		[0.485, 0.472, 0.078, 0.110, -0.03, 1.409],
		[0.487, 0.465, 0.078, 0.110, -0.04, 1.409],
	],
	"bow_up_right": [
		[0.464, 0.526, 0.072, 0.108, -0.22, 1.409],
		[0.463, 0.520, 0.072, 0.108, -0.23, 1.409],
	],
	"baked_bow_up": [
		[0.479, 0.595, 0.076, 0.086, -0.006, 1.107],
		[0.471, 0.630, 0.076, 0.086,  0.012, 1.107],
	],
	"baked_bow_steep_up": [
		[0.486, 0.648, 0.076, 0.088,  0.008, 1.107],
		[0.486, 0.648, 0.076, 0.088,  0.008, 1.107],
	],
	"baked_bow_up_right": [
		[0.452, 0.615, 0.072, 0.084, -0.260, 1.107],
		[0.448, 0.628, 0.072, 0.084, -0.103, 1.107],
	],
	"baked_axe_up": [
		[0.433, 0.676, 0.072, 0.082, -0.076, 1.107],
		[0.417, 0.674, 0.072, 0.082, -0.100, 1.107],
		[0.400, 0.658, 0.072, 0.082, -0.282, 1.107],
		[0.430, 0.677, 0.072, 0.082, -0.069, 1.107],
	],
	"baked_pick_up": [
		[0.433, 0.676, 0.072, 0.082, -0.076, 1.107],
		[0.417, 0.674, 0.072, 0.082, -0.100, 1.107],
		[0.400, 0.658, 0.072, 0.082, -0.282, 1.107],
		[0.430, 0.677, 0.072, 0.082, -0.069, 1.107],
	],
	"baked_sickle_up": [
		[0.478, 0.751, 0.070, 0.078, -0.077, 1.107],
		[0.431, 0.763, 0.070, 0.078, -0.219, 1.107],
		[0.427, 0.762, 0.070, 0.078, -0.195, 1.107],
		[0.479, 0.750, 0.070, 0.078, -0.066, 1.107],
	],
	"mill": [
		[0.312, 0.475, 0.175, 0.080, -0.02, 0.458],
	],
}

# Exact standing-cape cloth palettes for 1:1 seamless shader recoloring of all 15 hand-drawn caped action sheets!
const CAPE_CLOTH_PALETTES := {
	"woodcutting": {"pri": Color(0.18, 0.35, 0.16), "sec": Color(0.24, 0.36, 0.17), "trim": Color(0.86, 0.68, 0.32)},
	"fishing":     {"pri": Color(0.14, 0.35, 0.47), "sec": Color(0.16, 0.36, 0.48), "trim": Color(0.68, 0.80, 0.78)},
	"harvesting":  {"pri": Color(0.28, 0.44, 0.22), "sec": Color(0.32, 0.48, 0.22), "trim": Color(0.88, 0.78, 0.36)},
	"mining":      {"pri": Color(0.18, 0.20, 0.24), "sec": Color(0.38, 0.40, 0.45), "trim": Color(0.76, 0.68, 0.44)},
	"hunting":     {"pri": Color(0.38, 0.34, 0.17), "sec": Color(0.46, 0.30, 0.16), "trim": Color(0.72, 0.50, 0.24)},
	"cooking":     {"pri": Color(0.50, 0.10, 0.11), "sec": Color(0.46, 0.10, 0.11), "trim": Color(0.92, 0.74, 0.30)},
	"kindling":    {"pri": Color(0.24, 0.18, 0.13), "sec": Color(0.42, 0.26, 0.15), "trim": Color(0.88, 0.42, 0.14)},
	"alchemy":     {"pri": Color(0.34, 0.16, 0.36), "sec": Color(0.32, 0.15, 0.34), "trim": Color(0.84, 0.72, 0.40)},
}
var _cape_tex_back: Texture2D = null
var _cape_tex_side: Texture2D = null
var _cape_tex_front_collar: Texture2D = null
var _equipped_cape_id: String = ""
var _cape_is_trimmed: bool = false
var _cape_billow_t: float = 0.0
var _cape_walk_smooth: float = 0.0
var _ignite_fx_node: Node3D = null
var _ignite_beam_mesh: MeshInstance3D = null
var _ignite_glow_mesh: MeshInstance3D = null
var _ignite_light: OmniLight3D = null
var _chop_tree_target: Vector3 = Vector3.ZERO
var _chop_swing_t: float = 0.0 # 0.0..1.0 normalized rhythmic swing progress!
var _chop_frame_idx: int = 0 # 0=Ready, 1=Wind-Up, 2=Impact Strike, 3=Follow-Through
var _chop_first_swing: bool = true
var _walk_phase: float = 0.0
var _idle_time: float = 0.0
var _lean_z: float = 0.0
var _vfx_time: float = 0.0

# 3D Prestige Rod VFX Rig (T13-T20 animated tip starburst, reel crystal glow, floating motes, orbiting celestial/Solara stars!)
var _rod_vfx_root: Node3D
var _rod_tip_anchor: Node3D
var _rod_reel_anchor: Node3D
var _rod_tip_halo: Sprite3D
var _rod_tip_core: Sprite3D
var _rod_reel_halo: Sprite3D
var _rod_motes: CPUParticles3D
var _rod_shaft_motes: CPUParticles3D
var _rod_orbit_root: Node3D
var _rod_orbit_a: Sprite3D
var _rod_orbit_b: Sprite3D
var _rod_aura_light: OmniLight3D
var _star_tex: ImageTexture
var _glow_dot_tex: ImageTexture

func _ready() -> void:
	_sprite = Sprite3D.new()
	_sprite.name = "HeroSpriteHD2D"
	_sprite.centered = false
	_sprite.rotation_degrees = Vector3(0.0 if _preview_flat else TILT_X_DEG, 0.0, 0.0)
	_sprite.position = Vector3(0.0, 0.0 if _preview_flat else -0.04, 0.0)
	_sprite.shaded = true
	_sprite.double_sided = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.alpha_scissor_threshold = 0.45
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_sprite.modulate = Color(1.0, 0.96, 0.89, 1.0)
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.region_enabled = true

	_outfit_mat = ShaderMaterial.new()
	_outfit_mat.shader = OutfitShader3D
	_outfit_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	_sprite.material_override = _outfit_mat
	add_child(_sprite)

	# High-Res Hand-Painted 20-Tier Concept Rod Sprite!
	# Renders the ACTUAL custom painted concept art (bone, coral, wings, lightning, serpent fins, celestial rings, Solara sun-crest)
	# directly in the hero's raised right hand — inheriting exact -18 deg tilt, walk bounce, lean, and breathing!
	_tool_sprite = Sprite3D.new()
	_tool_sprite.name = "HeldToolSprite"
	_tool_sprite.centered = false
	_tool_sprite.offset = Vector2(-94.0, -94.0)
	_tool_sprite.pixel_size = 0.0056
	_tool_sprite.shaded = true
	_tool_sprite.double_sided = true
	_tool_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_tool_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_tool_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tool_sprite.visible = false
	_rod_mat = ShaderMaterial.new()
	_rod_mat.shader = PaintedRodShader3D
	_rod_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	_tool_sprite.material_override = _rod_mat
	_sprite.add_child(_tool_sprite)

	# 8-Directional Head + Gripping Right Fingers foreground overlay (z = +0.036):
	# Lets the painted rod sit VISIBLY ON TOP of his right shoulder (z = +0.022), while his
	# head/hair naturally stays in front of the upper shaft and his right fingers wrap OVER the handle!
	_east_fist_sprite = Sprite3D.new()
	_east_fist_sprite.name = "HeadHandFgOverlay"
	_east_fist_sprite.centered = false
	_east_fist_sprite.region_enabled = true
	_east_fist_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
	_east_fist_sprite.offset = Vector2(-380.0, 0.0)
	_east_fist_sprite.shaded = true
	_east_fist_sprite.double_sided = true
	_east_fist_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_east_fist_sprite.alpha_scissor_threshold = 0.45
	_east_fist_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_east_fist_sprite.modulate = Color(1.0, 0.96, 0.89, 1.0)
	_east_fist_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_east_fist_sprite.texture = _get_tex("res://assets/sprites/hero_hd2d/wayfarer_m1_grip_fg_8dir.png")
	_east_fist_sprite.position = Vector3(0.0, 0.0, 0.036)
	_east_fist_sprite.visible = false
	_east_fist_mat = ShaderMaterial.new()
	_east_fist_mat.shader = OutfitFgShader3D
	_east_fist_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	_sprite.add_child(_east_fist_sprite)

	# Shoulder-Pivoted Hand-Drawn Anime Swinging Arm Rig (60-FPS continuous shoulder + wrist arc with equipped custom tool
	# physically sandwiched between the base palm and 4 curled front fingers — 0.0px drift across all 60 custom tools!)
	_swing_arm_pivot = Node3D.new()
	_swing_arm_pivot.name = "SwingArmPivot"
	_swing_arm_pivot.visible = false
	_sprite.add_child(_swing_arm_pivot)

	var arm_tex := _get_tex("res://assets/sprites/hero_hd2d/wayfarer_m1_swing_arm.png")
	var arm_fg_tex := _get_tex("res://assets/sprites/hero_hd2d/wayfarer_m1_swing_arm_fg.png")
	var arm_px_sz := (114.0 / 362.7) * (WORLD_STAND_H / float(CELL_H))

	_swing_arm_sprite = Sprite3D.new()
	_swing_arm_sprite.name = "SwingArmBase"
	_swing_arm_sprite.centered = false
	_swing_arm_sprite.pixel_size = arm_px_sz
	_swing_arm_sprite.offset = Vector2(-74.0, -133.3)
	_swing_arm_sprite.shaded = true
	_swing_arm_sprite.double_sided = true
	_swing_arm_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_swing_arm_sprite.alpha_scissor_threshold = 0.45
	_swing_arm_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_swing_arm_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swing_arm_sprite.texture = arm_tex
	_swing_arm_mat = ShaderMaterial.new()
	_swing_arm_mat.shader = OutfitFgShader3D
	_swing_arm_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	if arm_tex != null:
		_swing_arm_mat.set_shader_parameter("sprite_tex", arm_tex)
	_swing_arm_mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, 1.0))
	_swing_arm_mat.set_shader_parameter("cape_dye_enabled", 0.0)
	_swing_arm_mat.set_shader_parameter("rod_enabled", 0.0)
	_swing_arm_mat.set_shader_parameter("tool_blade_dye_enabled", 0.0)
	_swing_arm_sprite.material_override = _swing_arm_mat
	_swing_arm_pivot.add_child(_swing_arm_sprite)

	_swing_arm_fg_sprite = Sprite3D.new()
	_swing_arm_fg_sprite.name = "SwingArmCurledFingers"
	_swing_arm_fg_sprite.centered = false
	_swing_arm_fg_sprite.pixel_size = arm_px_sz
	_swing_arm_fg_sprite.offset = Vector2(-74.0, -133.3)
	_swing_arm_fg_sprite.shaded = true
	_swing_arm_fg_sprite.double_sided = true
	_swing_arm_fg_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_swing_arm_fg_sprite.alpha_scissor_threshold = 0.45
	_swing_arm_fg_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_swing_arm_fg_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swing_arm_fg_sprite.texture = arm_fg_tex
	_swing_arm_fg_sprite.position = Vector3(0.0, 0.0, 0.024)
	_swing_arm_fg_mat = ShaderMaterial.new()
	_swing_arm_fg_mat.shader = OutfitFgShader3D
	_swing_arm_fg_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	if arm_fg_tex != null:
		_swing_arm_fg_mat.set_shader_parameter("sprite_tex", arm_fg_tex)
	_swing_arm_fg_mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, 1.0))
	_swing_arm_fg_mat.set_shader_parameter("cape_dye_enabled", 0.0)
	_swing_arm_fg_mat.set_shader_parameter("rod_enabled", 0.0)
	_swing_arm_fg_mat.set_shader_parameter("tool_blade_dye_enabled", 0.0)
	_swing_arm_fg_sprite.material_override = _swing_arm_fg_mat
	_swing_arm_pivot.add_child(_swing_arm_fg_sprite)

	# Full-bodied hand-drawn BACK-VIEW right arm for straight-North chopping / mining / harvesting (never paper-thin!)
	var arm_up_tex := _get_tex("res://assets/sprites/hero_hd2d/wayfarer_m1_swing_arm_up.png")
	var arm_up_px_sz := (116.0 / 376.0) * (WORLD_STAND_H / float(CELL_H))
	_swing_arm_up_sprite = Sprite3D.new()
	_swing_arm_up_sprite.name = "SwingArmBackView"
	_swing_arm_up_sprite.centered = false
	_swing_arm_up_sprite.pixel_size = arm_up_px_sz
	_swing_arm_up_sprite.offset = Vector2(-120.8, -64.4)
	_swing_arm_up_sprite.shaded = true
	_swing_arm_up_sprite.double_sided = true
	_swing_arm_up_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_swing_arm_up_sprite.alpha_scissor_threshold = 0.45
	_swing_arm_up_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_swing_arm_up_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swing_arm_up_sprite.texture = arm_up_tex
	_swing_arm_up_sprite.visible = false
	_swing_arm_up_mat = ShaderMaterial.new()
	_swing_arm_up_mat.shader = OutfitFgShader3D
	_swing_arm_up_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	if arm_up_tex != null:
		_swing_arm_up_mat.set_shader_parameter("sprite_tex", arm_up_tex)
	_swing_arm_up_mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, 1.0))
	_swing_arm_up_mat.set_shader_parameter("cape_dye_enabled", 0.0)
	_swing_arm_up_mat.set_shader_parameter("rod_enabled", 0.0)
	_swing_arm_up_mat.set_shader_parameter("tool_blade_dye_enabled", 0.0)
	_swing_arm_up_sprite.material_override = _swing_arm_up_mat
	_swing_arm_pivot.add_child(_swing_arm_up_sprite)

	# Secondary Left-Shoulder Articulated Arm Rig for Two-Handed Pickaxe Mining (0.000px welded onto upper pickaxe handle!)
	_swing_arm2_pivot = Node3D.new()
	_swing_arm2_pivot.name = "SwingArm2Pivot"
	_swing_arm2_pivot.visible = false
	_sprite.add_child(_swing_arm2_pivot)

	_swing_arm2_sprite = Sprite3D.new()
	_swing_arm2_sprite.name = "SwingArm2Base"
	_swing_arm2_sprite.centered = false
	_swing_arm2_sprite.pixel_size = arm_px_sz
	_swing_arm2_sprite.offset = Vector2(-74.0, -133.3)
	_swing_arm2_sprite.shaded = true
	_swing_arm2_sprite.double_sided = true
	_swing_arm2_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_swing_arm2_sprite.alpha_scissor_threshold = 0.45
	_swing_arm2_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_swing_arm2_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swing_arm2_sprite.texture = arm_tex
	_swing_arm2_sprite.material_override = _swing_arm_mat
	_swing_arm2_pivot.add_child(_swing_arm2_sprite)

	_swing_arm2_fg_sprite = Sprite3D.new()
	_swing_arm2_fg_sprite.name = "SwingArm2CurledFingers"
	_swing_arm2_fg_sprite.centered = false
	_swing_arm2_fg_sprite.pixel_size = arm_px_sz
	_swing_arm2_fg_sprite.offset = Vector2(-74.0, -133.3)
	_swing_arm2_fg_sprite.shaded = true
	_swing_arm2_fg_sprite.double_sided = true
	_swing_arm2_fg_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_swing_arm2_fg_sprite.alpha_scissor_threshold = 0.45
	_swing_arm2_fg_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_swing_arm2_fg_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swing_arm2_fg_sprite.texture = arm_fg_tex
	_swing_arm2_fg_sprite.position = Vector3(0.0, 0.0, 0.024)
	_swing_arm2_fg_sprite.material_override = _swing_arm_fg_mat
	_swing_arm2_pivot.add_child(_swing_arm2_fg_sprite)

	_swing_arm2_up_sprite = Sprite3D.new()
	_swing_arm2_up_sprite.name = "SwingArm2BackView"
	_swing_arm2_up_sprite.centered = false
	_swing_arm2_up_sprite.pixel_size = arm_up_px_sz
	_swing_arm2_up_sprite.flip_h = true
	_swing_arm2_up_sprite.offset = Vector2(-(float(arm_up_tex.get_width()) - 120.8) if arm_up_tex != null else -135.2, -64.4)
	_swing_arm2_up_sprite.shaded = true
	_swing_arm2_up_sprite.double_sided = true
	_swing_arm2_up_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_swing_arm2_up_sprite.alpha_scissor_threshold = 0.45
	_swing_arm2_up_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_swing_arm2_up_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swing_arm2_up_sprite.texture = arm_up_tex
	_swing_arm2_up_sprite.visible = false
	_swing_arm2_up_sprite.material_override = _swing_arm_up_mat
	_swing_arm2_pivot.add_child(_swing_arm2_up_sprite)

	# Campfire Cooking Skillet & Stoking Log Prop (held cleanly in outstretched hand while kneeling by a fire!)
	_cook_skillet_tex = _make_cook_skillet_tex()
	_cook_log_tex = _make_stoke_log_tex()
	_cook_prop_sprite = Sprite3D.new()
	_cook_prop_sprite.name = "CookPropSprite"
	_cook_prop_sprite.centered = true
	_cook_prop_sprite.pixel_size = 0.0085
	_cook_prop_sprite.shaded = true
	_cook_prop_sprite.double_sided = true
	_cook_prop_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_cook_prop_sprite.alpha_scissor_threshold = 0.35
	_cook_prop_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cook_prop_sprite.modulate = Color(1.0, 0.96, 0.89, 1.0)
	_cook_prop_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cook_prop_sprite.texture = _cook_skillet_tex
	_cook_prop_sprite.visible = false
	_sprite.add_child(_cook_prop_sprite)

	# Full-Length Hand-Drawn Lv.99 Skill Mastery Cape (Subdivided 12x20 Cloth Mesh + True Multi-Angle Support!)
	_cape_mesh = MeshInstance3D.new()
	_cape_mesh.name = "SkillMasteryCape"
	var cquad := QuadMesh.new()
	# Exact 512x640 aspect (0.80): 1.58m tall -> wraps cleanly at actual neck/shoulders (~1.71m) down to ~0.13m above ground!
	cquad.size = Vector2(1.26, 1.58)
	cquad.subdivide_width = 12
	cquad.subdivide_depth = 20
	_cape_mesh.mesh = cquad
	var csh := load("res://shaders/skill_cape_3d.gdshader") as Shader
	if csh != null:
		_cape_mat = ShaderMaterial.new()
		_cape_mat.shader = csh
		_cape_mat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.89))
		_cape_mesh.material_override = _cape_mat
	_cape_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_cape_mesh.visible = false
	_sprite.add_child(_cape_mesh)

	# Dedicated Front-View Shoulder Mantle & Ornate Clasps Overlay (subdivided so shoulder lifts smoothly with raised arms!)
	_cape_front_mesh = MeshInstance3D.new()
	_cape_front_mesh.name = "SkillMasteryCapeFrontCollar"
	var fquad := QuadMesh.new()
	fquad.size = Vector2(0.76, 0.48) # Exact 512x320 aspect (1.60)
	fquad.subdivide_width = 16
	fquad.subdivide_depth = 10
	_cape_front_mesh.mesh = fquad
	if csh != null:
		_cape_front_mat = ShaderMaterial.new()
		_cape_front_mat.shader = csh
		_cape_front_mat.set_shader_parameter("sprite_tint", Color(1.0, 0.96, 0.89))
		_cape_front_mat.set_shader_parameter("sway_scale", 0.0)
		_cape_front_mesh.material_override = _cape_front_mat
	_cape_front_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cape_front_mesh.visible = false
	_sprite.add_child(_cape_front_mesh)

	# Foreground Swinging/Drawing Arm Overlay (renders strictly IN FRONT of cape collar/side-mantle so raised/extended arms NEVER get clipped by pauldrons!)
	_cape_arm_fg_sprite = Sprite3D.new()
	_cape_arm_fg_sprite.name = "CapeArmFgOverlay"
	_cape_arm_fg_sprite.centered = false
	_cape_arm_fg_sprite.region_enabled = true
	_cape_arm_fg_sprite.shaded = true
	_cape_arm_fg_sprite.double_sided = true
	_cape_arm_fg_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_cape_arm_fg_sprite.alpha_scissor_threshold = 0.45
	_cape_arm_fg_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cape_arm_fg_sprite.modulate = Color(1.0, 0.96, 0.89, 1.0)
	_cape_arm_fg_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cape_arm_fg_mat = ShaderMaterial.new()
	_cape_arm_fg_mat.shader = OutfitFgShader3D
	_cape_arm_fg_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	_cape_arm_fg_sprite.material_override = _cape_arm_fg_mat
	_cape_arm_fg_sprite.visible = false
	_sprite.add_child(_cape_arm_fg_sprite)

	# 7-Tool Firestriker Animated VFX Rig (sparks, lightning flash, golden sun-lens beam, Solara halo!)
	_ignite_fx_node = Node3D.new()
	_ignite_fx_node.name = "IgniteToolFx"
	_ignite_fx_node.visible = false
	_sprite.add_child(_ignite_fx_node)

	_ignite_glow_mesh = MeshInstance3D.new()
	var ig_sp := SphereMesh.new()
	ig_sp.radius = 0.14; ig_sp.height = 0.28
	_ignite_glow_mesh.mesh = ig_sp
	var ig_mat := StandardMaterial3D.new()
	ig_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ig_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ig_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ig_mat.albedo_color = Color(1.0, 0.76, 0.28, 0.85)
	_ignite_glow_mesh.material_override = ig_mat
	_ignite_fx_node.add_child(_ignite_glow_mesh)

	_ignite_beam_mesh = MeshInstance3D.new()
	var ib_cyl := CylinderMesh.new()
	ib_cyl.top_radius = 0.055; ib_cyl.bottom_radius = 0.014; ib_cyl.height = 0.72
	_ignite_beam_mesh.mesh = ib_cyl
	var ib_mat := StandardMaterial3D.new()
	ib_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ib_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ib_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ib_mat.albedo_color = Color(1.0, 0.94, 0.50, 0.65)
	_ignite_beam_mesh.material_override = ib_mat
	_ignite_beam_mesh.visible = false
	_ignite_fx_node.add_child(_ignite_beam_mesh)

	_ignite_light = OmniLight3D.new()
	_ignite_light.light_color = Color(1.0, 0.74, 0.30)
	_ignite_light.light_energy = 1.6
	_ignite_light.omni_range = 2.6
	_ignite_fx_node.add_child(_ignite_light)

	# Grounded soft Contact AO oval right under his boots so he NEVER looks floating!
	_shadow_disc = MeshInstance3D.new()
	_shadow_disc.name = "BootContactAO"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.05, 0.62)
	_shadow_disc.mesh = pm
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = GameState.load_tex("res://assets/textures/contact_ao_soft.png")
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shadow_disc.material_override = smat
	_shadow_disc.position = Vector3(0.0, 0.025, 0.0)
	_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_disc)

	_build_rod_prestige_rig()
	_apply_dye_uniforms()
	_apply_rod_style_uniforms()
	_apply_frame()

func _make_cook_skillet_tex() -> ImageTexture:
	# Hand-painted 96x56 rustic cast-iron skillet with wooden handle & sizzling golden meal inside!
	var w := 96
	var h := 56
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Wooden handle extending from left (held in hand) -> pan center on right
	for y in range(25, 34):
		for x in range(4, 42):
			var edge := (y == 25 or y == 33 or x == 4)
			var col := Color(0.22, 0.14, 0.08, 1.0) if edge else (Color(0.58, 0.38, 0.20, 1.0) if y < 29 else Color(0.42, 0.26, 0.13, 1.0))
			img.set_pixel(x, y, col)
	# Iron collar & cast-iron pan body (ellipse on right half)
	for y in range(16, 46):
		for x in range(38, 92):
			var nx := (float(x) - 65.0) / 25.0
			var ny := (float(y) - 31.0) / 13.0
			var d := nx * nx + ny * ny
			if d <= 1.05:
				var rim := (d > 0.78)
				var col := Color(0.14, 0.14, 0.16, 1.0) if d > 0.92 else (Color(0.32, 0.34, 0.38, 1.0) if rim else Color(0.20, 0.21, 0.24, 1.0))
				if y < 28 and not rim and d < 0.70:
					# Warm golden-brown roasting fillet / meal sizzling inside pan
					var fnx := (float(x) - 65.0) / 15.0
					var fny := (float(y) - 26.0) / 6.5
					if fnx * fnx + fny * fny <= 1.0:
						col = Color(0.95, 0.66, 0.28, 1.0) if y < 25 else Color(0.76, 0.44, 0.18, 1.0)
				img.set_pixel(x, y, col)
	# Soft warm steam wisps rising above the skillet
	for s_x in [56, 66, 74]:
		for s_y in range(6, 17):
			var wave := int(round(sin(float(s_y) * 0.65) * 1.4))
			var px := clampi(s_x + wave, 0, w - 1)
			var alpha := clampf(float(s_y - 5) / 12.0, 0.18, 0.62)
			img.set_pixel(px, s_y, Color(1.0, 0.96, 0.86, alpha))
			if px + 1 < w:
				img.set_pixel(px + 1, s_y, Color(1.0, 0.96, 0.86, alpha * 0.6))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_stoke_log_tex() -> ImageTexture:
	# Hand-painted 96x48 split firewood log with rough bark, warm cream heartwood & glowing ember tip!
	var w := 96
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(14, 36):
		for x in range(10, 86):
			var edge := (y == 14 or y == 35 or x == 10 or x == 85)
			var col := Color(0.20, 0.13, 0.08, 1.0)
			if not edge:
				if y < 22:
					col = Color(0.84, 0.72, 0.50, 1.0) if ((x + y) % 5 != 0) else Color(0.72, 0.58, 0.38, 1.0)
				else:
					col = Color(0.46, 0.30, 0.17, 1.0) if ((x * 3 + y) % 7 != 0) else Color(0.32, 0.20, 0.11, 1.0)
				# Warm orange-gold ember glow on the leading right tip going into the fire!
				if x >= 74:
					var gt := clampf(float(x - 74) / 11.0, 0.0, 1.0)
					col = col.lerp(Color(1.0, 0.58, 0.14, 1.0), gt * 0.85)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _make_starburst_tex(sz: int = 64, sharp_rays: bool = true) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) + 0.5 - half) / half
			var ny := (float(y) + 0.5 - half) / half
			var r := sqrt(nx * nx + ny * ny)
			var halo := pow(clampf(1.0 - r, 0.0, 1.0), 2.3) * 0.65
			var core := pow(clampf(1.0 - r * 2.2, 0.0, 1.0), 2.0) * 0.95
			var rays := 0.0
			if sharp_rays:
				var rx := exp(-absf(ny) * 14.0) * pow(clampf(1.0 - absf(nx), 0.0, 1.0), 1.6)
				var ry := exp(-absf(nx) * 14.0) * pow(clampf(1.0 - absf(ny), 0.0, 1.0), 1.6)
				var d1 := exp(-absf(nx - ny) * 16.0) * pow(clampf(1.0 - r * 1.35, 0.0, 1.0), 1.8) * 0.48
				var d2 := exp(-absf(nx + ny) * 16.0) * pow(clampf(1.0 - r * 1.35, 0.0, 1.0), 1.8) * 0.48
				rays = clampf(rx + ry + d1 + d2, 0.0, 1.0) * 0.92
			var a := clampf(halo + core + rays, 0.0, 1.0)
			var w := clampf(core + rays * 0.7, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.98 + 0.02 * w, 0.94 + 0.06 * w, a))
	return ImageTexture.create_from_image(img)

func _build_rod_prestige_rig() -> void:
	_star_tex = _make_starburst_tex(64, true)
	_glow_dot_tex = _make_starburst_tex(32, false)

	_rod_vfx_root = Node3D.new()
	_rod_vfx_root.name = "RodPrestigeVFX"
	_rod_vfx_root.visible = false
	_sprite.add_child(_rod_vfx_root)

	_rod_tip_anchor = Node3D.new()
	_rod_tip_anchor.name = "TipAnchor"
	_rod_vfx_root.add_child(_rod_tip_anchor)

	_rod_reel_anchor = Node3D.new()
	_rod_reel_anchor.name = "ReelAnchor"
	_rod_vfx_root.add_child(_rod_reel_anchor)

	_rod_tip_halo = Sprite3D.new()
	_rod_tip_halo.texture = _star_tex
	_rod_tip_halo.pixel_size = 0.011
	_rod_tip_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rod_tip_halo.shaded = false
	_rod_tip_halo.no_depth_test = false
	_rod_tip_halo.render_priority = 4
	_rod_tip_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hmat := StandardMaterial3D.new()
	hmat.albedo_texture = _star_tex
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	hmat.vertex_color_use_as_albedo = true
	_rod_tip_halo.material_override = hmat
	_rod_tip_anchor.add_child(_rod_tip_halo)

	_rod_tip_core = Sprite3D.new()
	_rod_tip_core.texture = _glow_dot_tex
	_rod_tip_core.pixel_size = 0.010
	_rod_tip_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod_tip_core.material_override = hmat.duplicate()
	(_rod_tip_core.material_override as StandardMaterial3D).albedo_texture = _glow_dot_tex
	_rod_tip_anchor.add_child(_rod_tip_core)

	_rod_reel_halo = Sprite3D.new()
	_rod_reel_halo.texture = _glow_dot_tex
	_rod_reel_halo.pixel_size = 0.010
	_rod_reel_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod_reel_halo.material_override = _rod_tip_core.material_override.duplicate()
	_rod_reel_anchor.add_child(_rod_reel_halo)

	# Delicate orbiting celestial / Solara Apex sparkles around the upper rod tip!
	_rod_orbit_root = Node3D.new()
	_rod_orbit_root.visible = false
	_rod_tip_anchor.add_child(_rod_orbit_root)
	_rod_orbit_a = Sprite3D.new()
	_rod_orbit_a.texture = _star_tex
	_rod_orbit_a.pixel_size = 0.0045
	_rod_orbit_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod_orbit_a.material_override = hmat.duplicate()
	_rod_orbit_root.add_child(_rod_orbit_a)
	_rod_orbit_b = Sprite3D.new()
	_rod_orbit_b.texture = _star_tex
	_rod_orbit_b.pixel_size = 0.0040
	_rod_orbit_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod_orbit_b.material_override = hmat.duplicate()
	_rod_orbit_root.add_child(_rod_orbit_b)

	# Crisp living breathing-in-and-out energy sparks along the tip & mid-shaft (Lv. 70–95: T15–T20 only!)
	var pulse_curve := Curve.new()
	pulse_curve.add_point(Vector2(0.0, 0.0))
	pulse_curve.add_point(Vector2(0.28, 1.0))
	pulse_curve.add_point(Vector2(0.55, 0.55))
	pulse_curve.add_point(Vector2(0.78, 0.95))
	pulse_curve.add_point(Vector2(1.0, 0.0))

	_rod_motes = CPUParticles3D.new()
	_rod_motes.emitting = false
	_rod_motes.amount = 10
	_rod_motes.lifetime = 0.75
	_rod_motes.randomness = 0.45
	_rod_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rod_motes.emission_sphere_radius = 0.16
	_rod_motes.direction = Vector3(0.0, 1.0, 0.0)
	_rod_motes.spread = 110.0
	_rod_motes.initial_velocity_min = 0.08
	_rod_motes.initial_velocity_max = 0.28
	_rod_motes.gravity = Vector3(0.0, 0.08, 0.0)
	_rod_motes.scale_amount_min = 0.55
	_rod_motes.scale_amount_max = 1.05
	_rod_motes.scale_amount_curve = pulse_curve
	var pm := QuadMesh.new()
	pm.size = Vector2(0.095, 0.095)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_texture = _star_tex
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	pmat.vertex_color_use_as_albedo = true
	pm.material = pmat
	_rod_motes.mesh = pm
	_rod_tip_anchor.add_child(_rod_motes)

	# Mid-shaft crackling / breathing energy sparks along the length of the pole (gives T15-T20 full-pole life!)
	_rod_shaft_motes = CPUParticles3D.new()
	_rod_shaft_motes.emitting = false
	_rod_shaft_motes.amount = 10
	_rod_shaft_motes.lifetime = 0.68
	_rod_shaft_motes.randomness = 0.55
	_rod_shaft_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rod_shaft_motes.emission_sphere_radius = 0.28
	_rod_shaft_motes.direction = Vector3(0.0, 0.6, 0.0)
	_rod_shaft_motes.spread = 160.0
	_rod_shaft_motes.initial_velocity_min = 0.05
	_rod_shaft_motes.initial_velocity_max = 0.22
	_rod_shaft_motes.gravity = Vector3(0.0, 0.04, 0.0)
	_rod_shaft_motes.scale_amount_min = 0.45
	_rod_shaft_motes.scale_amount_max = 0.90
	_rod_shaft_motes.scale_amount_curve = pulse_curve
	_rod_shaft_motes.mesh = pm
	_rod_reel_anchor.add_child(_rod_shaft_motes)

	_rod_aura_light = OmniLight3D.new()
	_rod_aura_light.visible = false
	_rod_aura_light.omni_range = 3.2
	_rod_aura_light.light_energy = 0.55
	_rod_aura_light.shadow_enabled = false
	_rod_tip_anchor.add_child(_rod_aura_light)

func _get_rod_style() -> Dictionary:
	if _is_mining or _active_tool_kind == "mining_pickaxe":
		return PICKAXE_VISUAL_STYLES.get(_active_pickaxe_id, PICKAXE_VISUAL_STYLES["flint_pickaxe"])
	if _is_harvesting or _active_tool_kind == "harvesting_sickle":
		return SICKLE_VISUAL_STYLES.get(_active_sickle_id, SICKLE_VISUAL_STYLES["flint_sickle"])
	if _is_chopping or _active_tool_kind == "woodcutting_axe":
		return AXE_VISUAL_STYLES.get(_active_axe_id, AXE_VISUAL_STYLES["flintstone_axe"])
	if _active_tool_kind == "hunting_bow" and not _is_fishing:
		return BOW_VISUAL_STYLES.get(_active_bow_id, BOW_VISUAL_STYLES["ashwood_shortbow"])
	return ROD_VISUAL_STYLES.get(_active_rod_id, ROD_VISUAL_STYLES["reed_rod"])

func _apply_rod_style_uniforms() -> void:
	var st: Dictionary = _get_rod_style()
	if _outfit_mat != null:
		if _using_baked_bow_sheet and not _active_baked_bow_path.is_empty():
			_sync_baked_bow_tier_dye(_active_baked_bow_path)
		else:
			_outfit_mat.set_shader_parameter("rod_enabled", 0.0)
		if _using_baked_tool_sheet:
			_sync_baked_tool_blade_dye(true)
	if _tool_sprite != null:
		var tool_tex: Texture2D = null
		if _is_mining or _active_tool_kind == "mining_pickaxe":
			tool_tex = _get_tex("res://assets/sprites/pickaxes_hi/pickaxe_hi-%s.png" % _active_pickaxe_id)
			if tool_tex == null:
				tool_tex = _get_tex("res://assets/sprites/pickaxe-%s.png" % _active_pickaxe_id)
		elif _is_harvesting or _active_tool_kind == "harvesting_sickle":
			tool_tex = _get_tex("res://assets/sprites/sickles_hi/sickle_hi-%s.png" % _active_sickle_id)
			if tool_tex == null:
				tool_tex = _get_tex("res://assets/sprites/sickle-%s.png" % _active_sickle_id)
		elif _is_chopping or _active_tool_kind == "woodcutting_axe":
			tool_tex = _get_tex("res://assets/sprites/axes_hi/axe_hi-%s.png" % _active_axe_id)
			if tool_tex == null:
				tool_tex = _get_tex("res://assets/sprites/axe-%s.png" % _active_axe_id)
		elif _active_tool_kind == "hunting_bow" and not _is_fishing:
			if _is_bow_aiming or _bow_release_t > 0.0:
				tool_tex = _get_tex("res://assets/sprites/bow_staves/stave-%s.png" % _active_bow_id)
			if tool_tex == null:
				tool_tex = _get_tex("res://assets/sprites/hunt-%s.png" % _active_bow_id)
		else:
			tool_tex = _get_tex("res://assets/sprites/rods_long/rod_long-%s.png" % _active_rod_id)
			if tool_tex == null:
				tool_tex = _get_tex("res://assets/sprites/rods_hi/rod_hi-%s.png" % _active_rod_id)
			if tool_tex == null:
				tool_tex = _get_tex(TEX_HELD_ROD)
		_tool_sprite.texture = tool_tex
		if _rod_mat != null and tool_tex != null:
			_rod_mat.set_shader_parameter("sprite_tex", tool_tex)
			_rod_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
			_rod_mat.set_shader_parameter("metallic_sheen", float(st["metal"]))
			_rod_mat.set_shader_parameter("glow_strength", float(st["gstr"]))
			_rod_mat.set_shader_parameter("fx_style", float(st["fx"]))
			_rod_mat.set_shader_parameter("glow_tint", st["glow"])
	if _rod_vfx_root == null:
		return
	var gstr := float(st["gstr"])
	var glow_c: Color = st["glow"]
	var has_fx := gstr > 0.01
	# Keep 3D prestige VFX ultra-refined (NO puffy blobs hiding the painted art!) — tiny delicate motes & subtle night light!
	_rod_tip_halo.visible = false
	_rod_tip_core.visible = false
	_rod_reel_halo.visible = false

	var m_cnt := int(st["motes"])
	if m_cnt > 0:
		_rod_motes.amount = mini(14, maxi(6, m_cnt - 2))
		_rod_motes.scale_amount_min = 0.45
		_rod_motes.scale_amount_max = 0.88
		_rod_motes.color = Color(glow_c.r, glow_c.g, glow_c.b, 0.95)
		var ramp := Gradient.new()
		if int(st["orbit"]) == 2:
			ramp.set_color(0, Color(1.0, 0.92, 0.45, 0.0))
			ramp.add_point(0.22, Color(1.0, 0.92, 0.45, 0.98))
			ramp.add_point(0.58, Color(0.32, 0.96, 1.0, 0.92))
			ramp.set_color(1, Color(1.0, 0.96, 0.70, 0.0))
		else:
			ramp.set_color(0, Color(glow_c.r, glow_c.g, glow_c.b, 0.0))
			ramp.add_point(0.25, Color(minf(1.0, glow_c.r + 0.22), minf(1.0, glow_c.g + 0.22), minf(1.0, glow_c.b + 0.22), 0.98))
			ramp.add_point(0.70, Color(glow_c.r, glow_c.g, glow_c.b, 0.75))
			ramp.set_color(1, Color(glow_c.r, glow_c.g, glow_c.b, 0.0))
		_rod_motes.color_ramp = ramp
		if _rod_shaft_motes != null:
			_rod_shaft_motes.amount = mini(14, maxi(6, m_cnt - 3))
			_rod_shaft_motes.color = Color(glow_c.r, glow_c.g, glow_c.b, 0.92)
			_rod_shaft_motes.color_ramp = ramp
	var orb := int(st["orbit"])
	_rod_orbit_root.visible = (orb > 0)
	if orb == 1:
		(_rod_orbit_a.material_override as StandardMaterial3D).albedo_color = Color(0.88, 0.94, 1.0, 0.95)
		(_rod_orbit_b.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.90, 0.48, 0.92)
	elif orb == 2:
		(_rod_orbit_a.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.88, 0.36, 0.98)
		(_rod_orbit_b.material_override as StandardMaterial3D).albedo_color = Color(0.32, 0.96, 1.0, 0.98)
	var le := float(st["light"])
	_rod_aura_light.visible = has_fx and le > 0.01
	_rod_aura_light.light_color = glow_c
	_rod_aura_light.light_energy = le * 0.72

func _get_held_rod_tip_local_on_sprite() -> Vector3:
	if _tool_sprite == null or not _tool_sprite.visible:
		return Vector3(0.6, 1.9, 0.0)
	var is_left := _tool_sprite.flip_h
	if _is_chopping or _is_harvesting or _is_mining or _active_tool_kind in ["woodcutting_axe", "harvesting_sickle", "mining_pickaxe"]:
		var head_px := Vector2(140.0 if is_left else 372.0, 365.0)
		var local_axe := Vector3((head_px.x + _tool_sprite.offset.x) * _tool_sprite.pixel_size, (head_px.y + _tool_sprite.offset.y) * _tool_sprite.pixel_size, 0.0)
		return _tool_sprite.transform * local_axe
	var tip_px := Vector2(100.0 if is_left else 412.0, 412.0)
	var local_rod := Vector3((tip_px.x + _tool_sprite.offset.x) * _tool_sprite.pixel_size, (tip_px.y + _tool_sprite.offset.y) * _tool_sprite.pixel_size, 0.0)
	return _tool_sprite.transform * local_rod

func _get_held_rod_mid_local_on_sprite() -> Vector3:
	if _tool_sprite == null or not _tool_sprite.visible:
		return Vector3(0.3, 1.4, 0.0)
	var is_left := _tool_sprite.flip_h
	if _is_chopping or _is_harvesting or _is_mining or _active_tool_kind in ["woodcutting_axe", "harvesting_sickle", "mining_pickaxe"]:
		var mid_axe_px := Vector2(215.0 if is_left else 297.0, 297.0)
		var local_ma := Vector3((mid_axe_px.x + _tool_sprite.offset.x) * _tool_sprite.pixel_size, (mid_axe_px.y + _tool_sprite.offset.y) * _tool_sprite.pixel_size, 0.0)
		return _tool_sprite.transform * local_ma
	var mid_px := Vector2(237.0 if is_left else 275.0, 275.0)
	var local_rod := Vector3((mid_px.x + _tool_sprite.offset.x) * _tool_sprite.pixel_size, (mid_px.y + _tool_sprite.offset.y) * _tool_sprite.pixel_size, 0.0)
	return _tool_sprite.transform * local_rod

func _update_rod_prestige_vfx(delta: float) -> void:
	if _rod_vfx_root == null:
		return
	var st: Dictionary = _get_rod_style()
	var holding := (_is_fishing or _is_chopping or _is_harvesting or _is_mining or _active_tool_kind in ["fishing_rod", "woodcutting_axe", "harvesting_sickle", "mining_pickaxe"]) and _state != "Sit" and not _is_petting and not _preview_flat and (_tool_sprite != null and _tool_sprite.visible)
	var show_fx := holding and float(st["gstr"]) > 0.01
	_rod_vfx_root.visible = show_fx
	var emit_motes := show_fx and int(st["motes"]) > 0
	_rod_motes.emitting = emit_motes
	if _rod_shaft_motes != null:
		_rod_shaft_motes.emitting = emit_motes
	if not show_fx:
		return
	_vfx_time += delta
	var tip_local := _get_held_rod_tip_local_on_sprite()
	var mid_local := _get_held_rod_mid_local_on_sprite()
	_rod_tip_anchor.position = tip_local + Vector3(0.0, 0.0, 0.03)
	_rod_reel_anchor.position = mid_local + Vector3(0.0, 0.0, 0.03)
	if _rod_orbit_root.visible:
		var ang := _vfx_time * (2.6 if int(st["orbit"]) == 2 else 2.1)
		var rad := 0.16 if int(st["orbit"]) == 2 else 0.13
		_rod_orbit_a.position = Vector3(cos(ang) * rad, sin(ang) * rad * 0.72, sin(ang) * 0.04)
		_rod_orbit_b.position = Vector3(cos(ang + PI) * rad, sin(ang + PI) * rad * 0.72, sin(ang + PI) * 0.04)

func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var abs_p := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_p) and not ResourceLoader.exists(path):
		_tex_cache[path] = null
		return null
	var t := GameState.load_crisp_tex(path)
	_tex_cache[path] = t
	return t

func _get_exact_tool_grip_px(tex: Texture2D, grip_pct: float = 0.22, fallback: Vector2 = Vector2(142.0, 146.0)) -> Vector2:
	# Mathematically measures the exact wooden handle centerline at grip_pct (22% up from butt -> ~18% pommel peeks cleanly below pinky!)
	# Cached once per tool texture so ALL 60 hand-painted axes, pickaxes, and sickles sit 0.0px dead-center inside hero's closed fist!
	if tex == null:
		return fallback
	var key := "%s:%.2f" % [str(tex.get_rid().get_id()), grip_pct]
	if _tool_grip_cache.has(key):
		return _tool_grip_cache[key]
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		_tool_grip_cache[key] = fallback
		return fallback
	var iw := img.get_width()
	var ih := img.get_height()
	if iw <= 0 or ih <= 0:
		_tool_grip_cache[key] = fallback
		return fallback
	var min_d := 999999.0
	var max_d := -999999.0
	var pts: Array[Vector2] = []
	var step := maxi(2, iw / 128)
	for py in range(0, ih, step):
		var by := float(ih - 1 - py)
		for px in range(0, iw, step):
			if img.get_pixel(px, py).a >= 0.55:
				var d := float(px) + by
				if d < min_d:
					min_d = d
				if d > max_d:
					max_d = d
				pts.append(Vector2(float(px), by))
	if pts.is_empty() or max_d <= min_d + 8.0:
		_tool_grip_cache[key] = fallback
		return fallback
	var target_d := min_d + (max_d - min_d) * grip_pct
	var band := maxf(8.0, (max_d - min_d) * 0.025)
	var sx := 0.0
	var sy := 0.0
	var cnt := 0
	for p in pts:
		if absf((p.x + p.y) - target_d) <= band:
			sx += p.x
			sy += p.y
			cnt += 1
	var res := Vector2(sx / float(cnt), sy / float(cnt)) if cnt > 0 else fallback
	# Normalize into 512x512 Sprite3D offset space if texture size differs
	res.x *= 512.0 / float(iw)
	res.y *= 512.0 / float(ih)
	_tool_grip_cache[key] = res
	return res

func set_outline_width(_w: float) -> void:
	pass

func set_preview_flat(enabled: bool) -> void:
	_preview_flat = enabled
	if _sprite != null:
		_sprite.rotation_degrees = Vector3(0.0 if _preview_flat else TILT_X_DEG, 0.0, 0.0)
		_sprite.position = Vector3(0.0, 0.0 if _preview_flat else -0.04, 0.0)
	if _outfit_mat != null:
		_outfit_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	if _cape_arm_fg_mat != null:
		_cape_arm_fg_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	if _east_fist_mat != null:
		_east_fist_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	if _swing_arm_mat != null:
		_swing_arm_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	if _swing_arm_fg_mat != null:
		_swing_arm_fg_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))
	if _swing_arm_up_mat != null:
		_swing_arm_up_mat.set_shader_parameter("sprite_tint", Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89))

func apply_customization(preset_id: String, top_name: String, bottom_name: String) -> void:
	_preset_id = preset_id if not preset_id.is_empty() else "hero-male-1"
	_top_name = top_name if not top_name.is_empty() else "Classic"
	_bottom_name = bottom_name if not bottom_name.is_empty() else "Classic"
	_apply_dye_uniforms()
	_apply_frame()

func _apply_dye_uniforms() -> void:
	if _outfit_mat == null:
		return
	GameState.apply_outfit_dye_to_material(_outfit_mat, _preset_id, _top_name, _bottom_name, false)
	if _cape_arm_fg_mat != null:
		GameState.apply_outfit_dye_to_material(_cape_arm_fg_mat, _preset_id, _top_name, _bottom_name, false)
	if _east_fist_mat != null:
		GameState.apply_outfit_dye_to_material(_east_fist_mat, _preset_id, _top_name, _bottom_name, false)
	if _swing_arm_mat != null:
		GameState.apply_outfit_dye_to_material(_swing_arm_mat, _preset_id, _top_name, _bottom_name, false)
		_swing_arm_mat.set_shader_parameter("top_max_y", 0.99)
		_swing_arm_mat.set_shader_parameter("bot_enabled", 0.0)
	if _swing_arm_up_mat != null:
		GameState.apply_outfit_dye_to_material(_swing_arm_up_mat, _preset_id, _top_name, _bottom_name, false)
		_swing_arm_up_mat.set_shader_parameter("top_max_y", 0.99)
		_swing_arm_up_mat.set_shader_parameter("bot_enabled", 0.0)

func set_facing_yaw(yaw_rad: float, _delta: float, _immediate: bool = false) -> void:
	# Convert 360-degree yaw (atan2(move.x, move.z)) cleanly to 8-directional octant!
	var deg := fposmod(rad_to_deg(yaw_rad) + 360.0, 360.0)
	var new_dir := "down"
	if deg >= 337.5 or deg < 22.5:
		new_dir = "down"
	elif deg < 67.5:
		new_dir = "down_right"
	elif deg < 112.5:
		new_dir = "right"
	elif deg < 157.5:
		new_dir = "up_right"
	elif deg < 202.5:
		new_dir = "up"
	elif deg < 247.5:
		new_dir = "up_left"
	elif deg < 292.5:
		new_dir = "left"
	else:
		new_dir = "down_left"

	if new_dir != _dir8:
		_dir8 = new_dir
		_apply_frame()

func set_active_tool_kind(tool_kind: String) -> void:
	if tool_kind != _active_tool_kind:
		_active_tool_kind = tool_kind
		_apply_rod_style_uniforms()
		_apply_frame()
		_update_rod_prestige_vfx(0.0)

func set_active_rod_id(rod_id: String) -> void:
	var eff := rod_id if ROD_VISUAL_STYLES.has(rod_id) else "reed_rod"
	if eff != _active_rod_id:
		_active_rod_id = eff
		_apply_rod_style_uniforms()
		_update_rod_prestige_vfx(0.0)

func set_active_axe_id(axe_id: String) -> void:
	var eff := axe_id if AXE_VISUAL_STYLES.has(axe_id) else "flintstone_axe"
	if eff != _active_axe_id:
		_active_axe_id = eff
		_apply_rod_style_uniforms()
		_update_rod_prestige_vfx(0.0)

func set_active_sickle_id(sickle_id: String) -> void:
	var eff := sickle_id if SICKLE_VISUAL_STYLES.has(sickle_id) else "flint_sickle"
	if eff != _active_sickle_id:
		_active_sickle_id = eff
		_apply_rod_style_uniforms()
		_update_rod_prestige_vfx(0.0)

func set_active_pickaxe_id(pick_id: String) -> void:
	var eff := pick_id if PICKAXE_VISUAL_STYLES.has(pick_id) else "flint_pickaxe"
	if eff != _active_pickaxe_id:
		_active_pickaxe_id = eff
		_apply_rod_style_uniforms()
		_update_rod_prestige_vfx(0.0)

func set_active_bow_id(bow_id: String) -> void:
	var eff := bow_id if BOW_VISUAL_STYLES.has(bow_id) else "ashwood_shortbow"
	if eff != _active_bow_id:
		_active_bow_id = eff
		_apply_rod_style_uniforms()

func set_equipped_cape(cape_id: String, is_trimmed: bool = false) -> void:
	if cape_id == _equipped_cape_id and is_trimmed == _cape_is_trimmed and (_cape_mesh == null or _cape_mesh.visible == (not cape_id.is_empty())):
		return
	var prev_had := not _equipped_cape_id.is_empty()
	_equipped_cape_id = cape_id
	_cape_is_trimmed = is_trimmed
	var now_has := not _equipped_cape_id.is_empty()
	if _cape_mesh == null:
		return
	if cape_id.is_empty():
		_cape_mesh.visible = false
		if _cape_front_mesh != null:
			_cape_front_mesh.visible = false
		if _cape_arm_fg_sprite != null:
			_cape_arm_fg_sprite.visible = false
		_cape_tex_back = null
		_cape_tex_side = null
		_cape_tex_front_collar = null
		_sync_baked_cape_dye(false)
		if prev_had != now_has:
			_apply_frame()
		return
	var cdef := GameState.get_cape_def_by_item(cape_id)
	var sk_id := str(cdef.get("skill_id", "fishing"))
	_cape_tex_back = GameState.get_item_icon(cape_id)
	_cape_tex_side = _get_tex("res://assets/sprites/capes/cape-%s-side.png" % sk_id)
	_cape_tex_front_collar = _get_tex("res://assets/sprites/capes/cape-%s-front-collar.png" % sk_id)
	if _cape_tex_back == null:
		_cape_mesh.visible = false
		if _cape_front_mesh != null:
			_cape_front_mesh.visible = false
		return
	var tint_c := Color(1.0, 1.0, 1.0) if _preview_flat else Color(1.0, 0.96, 0.89)
	if _cape_mat != null:
		_cape_mat.set_shader_parameter("cape_tex", _cape_tex_back)
		_cape_mat.set_shader_parameter("is_trimmed", 1.0 if is_trimmed else 0.0)
		_cape_mat.set_shader_parameter("sprite_tint", tint_c)
	if _cape_front_mat != null and _cape_tex_front_collar != null:
		_cape_front_mat.set_shader_parameter("cape_tex", _cape_tex_front_collar)
		_cape_front_mat.set_shader_parameter("is_trimmed", 1.0 if is_trimmed else 0.0)
		_cape_front_mat.set_shader_parameter("sprite_tint", tint_c)
	_cape_mesh.visible = true
	if prev_had != now_has:
		_apply_frame()
	elif _using_baked_caped_sheet:
		_sync_baked_cape_dye(true, _baked_emblem_key, _baked_emblem_frame)
	_update_skill_cape_pose(0.0, false)

func _sync_baked_cape_dye(enabled: bool, emblem_key: String = "", emblem_frame: int = 0) -> void:
	_using_baked_caped_sheet = enabled and (not _equipped_cape_id.is_empty())
	_baked_emblem_key = emblem_key if _using_baked_caped_sheet else ""
	_baked_emblem_frame = emblem_frame if _using_baked_caped_sheet else 0
	if _outfit_mat == null:
		return
	if not _using_baked_caped_sheet:
		_outfit_mat.set_shader_parameter("cape_dye_enabled", 0.0)
		_outfit_mat.set_shader_parameter("cape_emblem_enabled", 0.0)
		return
	var cdef := GameState.get_cape_def_by_item(_equipped_cape_id)
	var sk_id := str(cdef.get("skill_id", "woodcutting"))
	var pal: Dictionary = CAPE_CLOTH_PALETTES.get(sk_id, CAPE_CLOTH_PALETTES["woodcutting"])
	_outfit_mat.set_shader_parameter("cape_dye_enabled", 1.0)
	_outfit_mat.set_shader_parameter("cape_pri_col", pal["pri"])
	_outfit_mat.set_shader_parameter("cape_sec_col", pal["sec"])
	_outfit_mat.set_shader_parameter("cape_trim_col", pal["trim"])
	if not emblem_key.is_empty() and BAKED_CAPE_EMBLEM_LAYOUT.has(emblem_key):
		var em_tex := _get_tex("res://assets/sprites/capes/emblem-%s.png" % sk_id)
		var arr: Array = BAKED_CAPE_EMBLEM_LAYOUT[emblem_key]
		if em_tex != null and not arr.is_empty():
			var lay: Array = arr[clampi(emblem_frame, 0, arr.size() - 1)]
			_outfit_mat.set_shader_parameter("cape_emblem_enabled", 1.0)
			_outfit_mat.set_shader_parameter("cape_emblem_tex", em_tex)
			_outfit_mat.set_shader_parameter("cape_emblem_rect", Vector4(float(lay[0]), float(lay[1]), float(lay[2]), float(lay[3])))
			_outfit_mat.set_shader_parameter("cape_emblem_rot", float(lay[4]))
			_outfit_mat.set_shader_parameter("cape_emblem_aspect", float(lay[5]))
			return
	_outfit_mat.set_shader_parameter("cape_emblem_enabled", 0.0)

func _get_baked_tool_blade_color(tool_id: String) -> Color:
	var tid := tool_id.to_lower()
	if "flint" in tid: return Color(0.68, 0.64, 0.56)
	if "copper" in tid: return Color(0.84, 0.48, 0.28)
	if "bronze" in tid: return Color(0.76, 0.58, 0.30)
	if "deepiron" in tid: return Color(0.36, 0.40, 0.48)
	if "iron" in tid: return Color(0.58, 0.62, 0.68)
	if "timberwright" in tid: return Color(0.66, 0.61, 0.54)
	if "herbalist" in tid: return Color(0.62, 0.72, 0.62)
	if "quarryman" in tid: return Color(0.50, 0.48, 0.46)
	if "silver" in tid: return Color(0.86, 0.90, 0.96)
	if "gilded" in tid or "brass" in tid: return Color(0.92, 0.76, 0.30)
	if "amber" in tid: return Color(0.90, 0.60, 0.20)
	if "cobalt" in tid: return Color(0.28, 0.54, 0.92)
	if "crimson" in tid: return Color(0.84, 0.22, 0.24)
	if "mythril" in tid: return Color(0.50, 0.84, 1.00)
	if "heartwood" in tid or "sylvan" in tid or "elder" in tid or "earthshaker" in tid: return Color(0.28, 0.84, 0.50)
	if "obsidian" in tid: return Color(0.34, 0.28, 0.42)
	if "starforged" in tid: return Color(0.76, 0.86, 1.00)
	if "celestial" in tid: return Color(0.96, 0.97, 1.00)
	if "stormglass" in tid: return Color(0.34, 0.88, 0.96)
	if "sunforged" in tid: return Color(0.98, 0.68, 0.20)
	if "grandmaster" in tid: return Color(0.76, 0.44, 0.96)
	if "solara" in tid: return Color(1.00, 0.86, 0.34)
	return Color(0.74, 0.78, 0.84) # Tempered steel / default crisp steel

const BOW_DYE_PALETTES := {
	"ashwood_shortbow":     {"shaft": Color(0.92, 0.78, 0.56), "tip": Color(0.76, 0.60, 0.38), "glow": Color(0.0, 0.0, 0.0),   "metal": 0.05, "gstr": 0.00, "fx": 0.0},
	"willow_hunting_bow":   {"shaft": Color(0.62, 0.80, 0.36), "tip": Color(0.46, 0.66, 0.26), "glow": Color(0.0, 0.0, 0.0),   "metal": 0.10, "gstr": 0.00, "fx": 0.0},
	"birch_recurve_bow":    {"shaft": Color(0.98, 0.94, 0.84), "tip": Color(0.62, 0.52, 0.38), "glow": Color(0.0, 0.0, 0.0),   "metal": 0.18, "gstr": 0.00, "fx": 0.0},
	"oak_longbow":          {"shaft": Color(0.90, 0.62, 0.24), "tip": Color(0.74, 0.46, 0.16), "glow": Color(0.0, 0.0, 0.0),   "metal": 0.22, "gstr": 0.00, "fx": 0.0},
	"pine_composite_bow":   {"shaft": Color(0.84, 0.48, 0.22), "tip": Color(0.56, 0.38, 0.24), "glow": Color(0.0, 0.0, 0.0),   "metal": 0.28, "gstr": 0.00, "fx": 0.0},
	"ironbark_warbow":      {"shaft": Color(0.70, 0.24, 0.20), "tip": Color(0.58, 0.62, 0.68), "glow": Color(0.0, 0.0, 0.0),   "metal": 0.42, "gstr": 0.00, "fx": 0.0},
	"yew_greatbow":         {"shaft": Color(1.00, 0.78, 0.22), "tip": Color(1.00, 0.90, 0.42), "glow": Color(1.00, 0.78, 0.24), "metal": 0.58, "gstr": 0.52, "fx": 1.0},
	"solara_sovereign_bow": {"shaft": Color(1.00, 0.90, 0.54), "tip": Color(0.28, 0.98, 1.00), "glow": Color(0.32, 0.96, 1.00), "metal": 0.78, "gstr": 0.95, "fx": 5.0},
}

func _sync_baked_bow_tier_dye(bow_sheet_path: String) -> void:
	if _outfit_mat == null:
		return
	var mask_path := bow_sheet_path.replace(".png", "_mask.png")
	var mtex := _get_tex(mask_path)
	if mtex == null:
		_outfit_mat.set_shader_parameter("rod_enabled", 0.0)
		return
	var bp: Dictionary = BOW_DYE_PALETTES.get(_active_bow_id, BOW_DYE_PALETTES["ashwood_shortbow"])
	_outfit_mat.set_shader_parameter("rod_enabled", 1.0)
	_outfit_mat.set_shader_parameter("rod_mask_tex", mtex)
	_outfit_mat.set_shader_parameter("rod_shaft_col", bp["shaft"])
	_outfit_mat.set_shader_parameter("rod_reel_col", bp["tip"])
	_outfit_mat.set_shader_parameter("rod_metallic", float(bp["metal"]))
	_outfit_mat.set_shader_parameter("rod_glow_col", bp["glow"])
	_outfit_mat.set_shader_parameter("rod_glow_strength", float(bp["gstr"]))
	_outfit_mat.set_shader_parameter("rod_fx_style", float(bp["fx"]))

func _sync_baked_tool_blade_dye(enabled: bool) -> void:
	_using_baked_tool_sheet = enabled
	if _outfit_mat == null:
		return
	if not enabled:
		_outfit_mat.set_shader_parameter("tool_blade_dye_enabled", 0.0)
		_outfit_mat.set_shader_parameter("tool_blade_glow_str", 0.0)
		return
	var st: Dictionary = _get_rod_style()
	var tid := _active_pickaxe_id if _is_mining else (_active_sickle_id if _is_harvesting else _active_axe_id)
	_outfit_mat.set_shader_parameter("tool_blade_dye_enabled", 1.0)
	_outfit_mat.set_shader_parameter("tool_blade_col", _get_baked_tool_blade_color(tid))
	_outfit_mat.set_shader_parameter("tool_blade_glow", st.get("glow", Color(0.0, 0.0, 0.0)))
	_outfit_mat.set_shader_parameter("tool_blade_glow_str", float(st.get("gstr", 0.0)))

func _update_skill_cape_pose(delta: float, is_moving: bool) -> void:
	if _cape_mesh == null:
		return
	if _equipped_cape_id.is_empty() or _using_baked_caped_sheet:
		_cape_mesh.visible = false
		if _cape_front_mesh != null:
			_cape_front_mesh.visible = false
		if _cape_arm_fg_sprite != null:
			_cape_arm_fg_sprite.visible = false
		return
	if _state == "Sit":
		_cape_mesh.visible = false
		if _cape_front_mesh != null:
			_cape_front_mesh.visible = false
		if _cape_arm_fg_sprite != null:
			_cape_arm_fg_sprite.visible = false
		return
	_cape_mesh.visible = true
	var target_w := 1.0 if is_moving else 0.0
	var is_swing_action := (_is_chopping or _is_harvesting or _is_mining or _state == "Chop")
	var is_bow_action := (_is_bow_aiming or _bow_release_t > 0.0)
	var is_fish_action := (_is_fishing or _state == "Fish")
	if is_swing_action and (_chop_frame_idx == 1 or _chop_frame_idx == 2):
		target_w = 0.85
	elif _bow_release_t > 0.0:
		target_w = 0.90
	_cape_walk_smooth = lerpf(_cape_walk_smooth, target_w, clampf(delta * 8.5, 0.0, 1.0)) if delta > 0.0 else target_w
	_cape_billow_t += delta * lerpf(2.2, 8.2, _cape_walk_smooth)

	# Full-length cape seated high around hero's actual neck & shoulders (~1.71m), hanging down to ~0.13m above ground!
	var center_y := 0.92
	var px := 0.0
	var pz := -0.042
	var sx := 0.86
	var sy := 1.00
	var rz := 0.0
	var tx := 0.0
	var tz := 0.25
	var use_tex: Texture2D = _cape_tex_back
	var flip_u := 0.0
	var show_front_collar := false
	var fc_tex: Texture2D = _cape_tex_front_collar
	var fc_pos := Vector3(0.0, 1.50, 0.014)
	var fc_sx := 1.0
	var fc_sy := 0.96
	var fc_rz := 0.0
	var fc_flip := 0.0
	var fc_v_back := 1.0
	var fc_v_front := 1.0
	var cape_lift_l := 0.0
	var cape_lift_r := 0.0
	var fc_lift_l := 0.0
	var fc_lift_r := 0.0

	# Foreground swinging/drawing arm overlay state (drawn at cam_view_local * 0.032, strictly forearm/cuff/hand emerging from under cape shoulder!)
	var arm_fg_path := ""
	var arm_fg_col := 0
	var arm_fg_cw := CHOP_CELL_W
	var arm_fg_ch := CHOP_CELL_H
	var arm_fg_px_h := float(CELL_H)
	var arm_fg_flip := false

	if (_is_cooking and _cook_mode != "mill") or _is_petting:
		# Kneeling SIDEWAYS (Cooking, Firemaking/Kindling, or Petting): drape shortened side-profile cloak cleanly over kneeling back + forearm FG!
		var face_left_k := (_chop_tree_target != Vector3.ZERO and _chop_tree_target.x < global_position.x - 0.04)
		var is_cook_skillet := (_is_cooking and _cook_mode == "cook")
		var sgn_k := -1.0 if face_left_k else 1.0
		if _cape_tex_side != null:
			use_tex = _cape_tex_side
			flip_u = 1.0 if face_left_k else 0.0
			# Pixel-measured neck/collar center on 320x320 cook & 256x320 kindle/pet sheets (100% back shoulder coverage!)
			px = (-0.53 if is_cook_skillet else (-0.46 if _is_petting else -0.35)) * sgn_k
			center_y = 0.700 if is_cook_skillet else (0.705 if _is_petting else 0.665)
			pz = 0.016
			sx = 0.90 if (is_cook_skillet or _is_petting) else 0.84
			sy = 0.70 if (is_cook_skillet or _is_petting) else 0.67
			rz = (-16.0 if is_cook_skillet else (-14.5 if _is_petting else -22.0)) * sgn_k
			tx = -0.35 * sgn_k
			tz = 0.14
		else:
			px = (-0.25 if is_cook_skillet else -0.14) * sgn_k
			center_y = 0.56
			pz = -0.072
			sx = 0.78
			sy = 0.56
			rz = 13.0 * sgn_k
		arm_fg_path = "res://assets/sprites/hero-male-1-cook_arm_fg.png" if is_cook_skillet else ("res://assets/sprites/hero-male-1-pet_arm_fg.png" if _is_petting else "res://assets/sprites/hero-male-1-kindle_arm_fg.png")
		arm_fg_col = clampi(_chop_frame_idx, 0, 1)
		arm_fg_cw = COOK_CELL_W if is_cook_skillet else PET_CELL_W
		arm_fg_ch = PET_CELL_H
		arm_fg_px_h = float(PET_CELL_H)
		arm_fg_flip = face_left_k
	elif _is_cooking and _cook_mode == "mill":
		# Standing 3/4 rear-facing machine-tending pose at Gristmill: full back cloak covers back & backpack cleanly while right hand reaches out!
		var face_left_m := (_chop_tree_target != Vector3.ZERO and _chop_tree_target.x < global_position.x - 0.04)
		var sgn_m := -1.0 if face_left_m else 1.0
		use_tex = _cape_tex_back
		px = -0.14 * sgn_m
		center_y = 1.012
		pz = 0.044
		sx = 0.97
		sy = 1.05
		rz = 0.0
		tx = -0.35 * sgn_m
		tz = 0.45
	elif is_swing_action:
		# Woodcutting, Mining & Harvesting: true pose-matched cape (Back on Up, Front Collar + Arm FG on Down/3-4, Side Cape + Arm FG on Sideways!)
		var sdir_c := _get_swing_dir4()
		var fi := clampi(_chop_frame_idx, 0, 3)
		var is_low_harv := (_is_harvesting and not _harvest_is_tree)
		match sdir_c:
			"up":
				if is_low_harv:
					# Frame-synced spine/shoulder shift for crouching back-view Harvesting!
					px = float([0.000, 0.052, 0.030, 0.000][fi])
					center_y = float([0.860, 0.800, 0.830, 0.860][fi])
					pz = 0.044
					sx = 0.96
					sy = float([0.90, 0.86, 0.88, 0.90][fi])
					rz = float([0.0, -6.0, 3.5, 0.0][fi])
					tx = float([0.0, -0.75, 0.55, 0.0][fi])
					tz = float([0.45, 0.72, 0.62, 0.45][fi])
				else:
					# Exact pixel-measured spine/shoulder shift + lean + right-shoulder lift on Back-View Chop (ZERO stationary hovering!)
					px = float([-0.022, 0.044, 0.074, 0.022][fi])
					center_y = float([0.968, 0.986, 0.936, 0.956][fi])
					pz = 0.044
					sx = float([0.96, 0.98, 0.98, 0.96][fi])
					sy = float([1.03, 1.03, 1.01, 1.02][fi])
					rz = float([0.0, 4.5, -6.5, -2.5][fi])
					tx = float([0.0, 0.38, -0.95, -0.38][fi])
					tz = float([0.45, 0.58, 0.88, 0.58][fi])
					cape_lift_r = float([0.0, 0.85, 0.62, 0.15][fi])
			"down":
				if is_low_harv:
					var h_dy := 0.0 if (fi == 0 or fi == 3) else -0.08
					px = 0.0; center_y = 0.72 + h_dy; pz = -0.078; sx = 0.92; sy = 0.76; rz = 0.0; tx = 0.0; tz = -0.28
					if _cape_tex_front_collar != null:
						show_front_collar = true
						fc_tex = _cape_tex_front_collar
						fc_pos = Vector3(0.0, 1.198 + h_dy, 0.014)
						fc_sx = 0.92; fc_sy = 0.86
				else:
					var cd_dx: float = float([0.0, 0.005, 0.020, 0.010][fi])
					var cd_dy: float = float([0.0, 0.0, -0.085, 0.0][fi])
					px = cd_dx; center_y = 0.945 + cd_dy; pz = -0.078; sx = 0.90; sy = (0.94 if fi == 2 else 1.01); rz = 0.0; tx = 0.0; tz = -0.32
					if _cape_tex_front_collar != null:
						show_front_collar = true
						fc_tex = _cape_tex_front_collar
						fc_pos = Vector3(cd_dx, 1.515 + cd_dy, 0.014)
						fc_sx = 0.96; fc_sy = 0.94
						if fi == 1:
							fc_lift_l = 0.92
					if fi >= 1:
						arm_fg_path = "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_down_arm_fg.png"
						arm_fg_col = fi
			_:
				var is_left_s := (sdir_c == "left")
				var sgn := -1.0 if is_left_s else 1.0
				if is_low_harv:
					if fi == 1 and _cape_tex_side != null:
						# Sideways forward reach: shortened side-profile cape covers 100% of upper back & shoulder cleanly below chin!
						use_tex = _cape_tex_side
						flip_u = 1.0 if is_left_s else 0.0
						px = -0.208 * sgn
						center_y = 0.872
						pz = 0.016
						sx = 0.96
						sy = 0.97
						rz = -5.0 * sgn
						tx = -0.85 * sgn
						tz = 0.16
						arm_fg_path = "res://assets/sprites/hero_hd2d/wayfarer_m1_harvest_right_arm_fg.png"
						arm_fg_col = 1
						arm_fg_flip = is_left_s
					else:
						var hsh_dx: float = float([-0.012, 0.070, 0.044, -0.012][fi]) * sgn
						var hsh_dy: float = float([-0.018, -0.075, -0.056, -0.018][fi])
						px = hsh_dx - 0.055 * sgn
						center_y = 0.935 + hsh_dy
						pz = -0.076
						sx = 0.88
						sy = 0.99
						rz = (-1.0 if fi != 2 else 0.0) * sgn
						tx = -0.50 * sgn; tz = -0.25
						if _cape_tex_front_collar != null:
							show_front_collar = true
							fc_tex = _cape_tex_front_collar
							fc_pos = Vector3(hsh_dx, 1.472 + hsh_dy, 0.014)
							fc_sx = 0.92; fc_sy = 0.88
							fc_flip = 1.0 if is_left_s else 0.0
							if fi == 2:
								fc_lift_l = 0.58
						if fi == 2:
							arm_fg_path = "res://assets/sprites/hero_hd2d/wayfarer_m1_harvest_right_arm_fg.png"
							arm_fg_col = 2
							arm_fg_flip = is_left_s
				else:
					if (fi == 2 or fi == 3) and _cape_tex_side != null:
						# F2 Impact & F3 Follow-through: shortened side-profile cape covers 100% of upper back, neck & shoulder cleanly BELOW chin!
						# Only his forearm/cuff/fist emerges cleanly OUT FROM UNDERNEATH the cape shoulder!
						use_tex = _cape_tex_side
						flip_u = 1.0 if is_left_s else 0.0
						px = (-0.210 if fi == 2 else -0.212) * sgn
						center_y = 0.928 if fi == 2 else 0.922
						pz = 0.016
						sx = 0.97
						sy = 1.00
						rz = (-2.5 if fi == 2 else -1.5) * sgn
						tx = -1.05 * sgn
						tz = 0.16
						arm_fg_path = "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_right_arm_fg.png"
						arm_fg_col = fi
						arm_fg_flip = is_left_s
					else:
						# F0 Ready & F1 Overhead Windup: collar covers 100% of blue shirt collar cleanly below chin; on F1 shoulder lifts UP over upper arm!
						var csh_dx: float = float([-0.012, 0.022, 0.030, 0.012][fi]) * sgn
						var csh_dy: float = float([0.000, 0.000, -0.042, -0.038][fi])
						px = csh_dx - 0.055 * sgn
						center_y = 0.94 + csh_dy
						pz = -0.076
						sx = 0.88
						sy = 1.01
						rz = (-1.0 if fi == 0 else 0.0) * sgn
						tx = -0.50 * sgn
						tz = -0.25
						if _cape_tex_front_collar != null:
							show_front_collar = true
							fc_tex = _cape_tex_front_collar
							fc_pos = Vector3(csh_dx, 1.496 + csh_dy, 0.014)
							fc_sx = 0.95; fc_sy = 0.91
							fc_flip = 1.0 if is_left_s else 0.0
							if fi == 1:
								fc_lift_l = 0.78
						if fi == 1:
							arm_fg_path = "res://assets/sprites/hero_hd2d/wayfarer_m1_chop_right_arm_fg.png"
							arm_fg_col = 1
							arm_fg_flip = is_left_s
	elif is_bow_action:
		# Hunting Bow Aim & Release: full back cloak + collar hiding blue shirt + lifted shoulders + forearms/hands emerging cleanly!
		var bspec_c := _get_bow_aim_pose_spec()
		var bpath_c := str(bspec_c.get("path", ""))
		var bflip_c := bool(bspec_c.get("flip", false))
		var bf_c := 0 if _is_bow_aiming else 1
		if bpath_c == TEX_BOW_UP or bpath_c == TEX_BOW_UP_RIGHT:
			px = (-0.015 if bflip_c else 0.015) if bpath_c == TEX_BOW_UP_RIGHT else 0.0
			center_y = 0.965; pz = 0.044; sx = 0.96; sy = 1.03; rz = 0.0; tx = (0.35 if bflip_c else -0.35); tz = 0.45
		elif bpath_c == TEX_BOW_DOWN:
			var sgn_bd := -1.0 if bflip_c else 1.0
			px = -0.03 * sgn_bd; center_y = 0.945; pz = -0.078; sx = 0.90; sy = 1.01; rz = 0.0; tx = 0.0; tz = -0.30
			if _cape_tex_front_collar != null:
				show_front_collar = true
				fc_tex = _cape_tex_front_collar
				fc_pos = Vector3(-0.032 * sgn_bd, 1.515, 0.014)
				fc_sx = 0.94; fc_sy = 0.93
				fc_flip = 1.0 if bflip_c else 0.0
				fc_lift_l = 0.72
			arm_fg_path = "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_down_arm_fg.png"
			arm_fg_col = bf_c; arm_fg_cw = BOW_CELL_W; arm_fg_ch = BOW_CELL_H; arm_fg_flip = bflip_c
		else:
			var sgn_br := -1.0 if bflip_c else 1.0
			var is_bdr := (bpath_c == TEX_BOW_DOWN_RIGHT)
			px = -0.055 * sgn_br
			center_y = 0.945; pz = -0.076; sx = 0.88; sy = 1.01; rz = 1.5 * sgn_br; tx = -0.45 * sgn_br; tz = -0.25
			if _cape_tex_front_collar != null:
				show_front_collar = true
				fc_tex = _cape_tex_front_collar
				fc_pos = Vector3((0.018 if is_bdr else 0.004) * sgn_br, 1.495 if is_bdr else 1.500, 0.014)
				fc_sx = 0.94; fc_sy = 0.93
				fc_flip = 1.0 if bflip_c else 0.0
				fc_lift_l = 0.78
				fc_lift_r = 0.35 if not is_bdr else 0.15
			arm_fg_path = "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_down_right_arm_fg.png" if is_bdr else "res://assets/sprites/hero_hd2d/wayfarer_m1_bow_right_arm_fg.png"
			arm_fg_col = bf_c; arm_fg_cw = BOW_CELL_W; arm_fg_ch = BOW_CELL_H; arm_fg_flip = bflip_c
	elif is_fish_action:
		# Fishing Casting Stance: match exact 4-column cast sheet (0=down, 1=down_right, 2=pure side right, 3=up)!
		var cc_c: Array = _get_fishing_cast_cell()
		var fcol := int(cc_c[0])
		var fflip := bool(cc_c[1])
		match fcol:
			3:
				px = 0.0; center_y = 0.965; pz = 0.044; sx = 0.96; sy = 1.03; rz = 0.0; tx = 0.0; tz = 0.55
			2:
				if _cape_tex_side != null:
					use_tex = _cape_tex_side
					flip_u = 1.0 if fflip else 0.0
					px = 0.22 if fflip else -0.22
					center_y = 0.975; pz = 0.024; sx = 0.90; sy = 1.02; rz = 0.0; tx = (0.95 if fflip else -0.95); tz = 0.14
				else:
					px = 0.16 if fflip else -0.16; pz = -0.072; sx = 0.78; sy = 1.00
			1:
				px = 0.05 if fflip else -0.05; center_y = 0.94; pz = -0.076; sx = 0.88; sy = 1.01; rz = (-1.5 if fflip else 1.5); tx = (0.35 if fflip else -0.35); tz = -0.28
				if _cape_tex_front_collar != null:
					show_front_collar = true
					fc_tex = _cape_tex_front_collar
					fc_pos = Vector3(-0.014 if fflip else 0.014, 1.500, 0.014)
					fc_sx = 0.94; fc_sy = 0.93; fc_flip = 1.0 if fflip else 0.0
			_:
				px = 0.0; center_y = 0.94; pz = -0.078; sx = 0.90; sy = 1.01; rz = 0.0; tx = 0.0; tz = -0.32
				if _cape_tex_front_collar != null:
					show_front_collar = true
					fc_tex = _cape_tex_front_collar
					fc_pos = Vector3(0.0, 1.508, 0.014)
					fc_sx = 0.95; fc_sy = 0.94
	else:
		match _dir8:
			"up":
				# Full iconic back view: high standing collar hugs base of hair (1.75m), pauldrons cover 100% of BOTH shoulder tops!
				px = 0.0; center_y = 0.965; pz = 0.044; sx = 0.96; sy = 1.03; rz = 0.0; tx = 0.0; tz = 0.60
			"up_right":
				# 3/4 rear-right: centered squarely over BOTH shoulders & neck so ZERO collar or shoulder top pokes out!
				px = 0.015; center_y = 0.965; pz = 0.042; sx = 0.96; sy = 1.03; rz = 0.0; tx = -0.45; tz = 0.45
			"up_left":
				# 3/4 rear-left: exact mirror of up_right!
				px = -0.015; center_y = 0.965; pz = 0.042; sx = 0.96; sy = 1.03; rz = 0.0; tx = 0.45; tz = 0.45
			"right":
				# True open-front hand-drawn side profile (facing RIGHT):
				# High collar covers neck right up to jawline/hairline; open cutaway leaves arm/chest/front leg uncovered; vertical border sweeps cleanly down back of arm/hip!
				if _cape_tex_side != null:
					use_tex = _cape_tex_side
					flip_u = 0.0
					px = -0.22; center_y = 0.975; pz = 0.024; sx = 0.90; sy = 1.02; rz = 0.0; tx = -0.95; tz = 0.14
				else:
					px = -0.18; pz = -0.068; sx = 0.56; sy = 1.00; rz = 6.0; tx = -1.0; tz = -0.20
			"left":
				# True open-front hand-drawn side profile (facing LEFT — exact mirror!)
				if _cape_tex_side != null:
					use_tex = _cape_tex_side
					flip_u = 1.0
					px = 0.22; center_y = 0.975; pz = 0.024; sx = 0.90; sy = 1.02; rz = 0.0; tx = 0.95; tz = 0.14
				else:
					px = 0.18; pz = -0.068; sx = 0.56; sy = 1.00; rz = -6.0; tx = 1.0; tz = -0.20
			"down_right":
				# 3/4 front-right: full cloak behind + front shoulder mantle aligned cleanly under turned chin!
				px = -0.05; center_y = 0.94; pz = -0.076; sx = 0.88; sy = 1.01; rz = 1.5; tx = -0.35; tz = -0.28
				if _cape_tex_front_collar != null:
					show_front_collar = true
					fc_tex = _cape_tex_front_collar
					fc_pos = Vector3(0.014, 1.515, 0.036)
					fc_sx = 0.96
					fc_sy = 0.97
			"down_left":
				# 3/4 front-left: exact mirror of down_right!
				px = 0.05; center_y = 0.94; pz = -0.076; sx = 0.88; sy = 1.01; rz = -1.5; tx = 0.35; tz = -0.28
				if _cape_tex_front_collar != null:
					show_front_collar = true
					fc_tex = _cape_tex_front_collar
					fc_pos = Vector3(-0.014, 1.515, 0.036)
					fc_sx = 0.96
					fc_sy = 0.97
					fc_flip = 1.0
			_:
				# Facing South (front view): full cloak framing boots from behind + front shoulder mantle & twin clasps!
				px = 0.0; center_y = 0.94; pz = -0.078; sx = 0.90; sy = 1.01; rz = 0.0; tx = 0.0; tz = -0.32
				if _cape_tex_front_collar != null:
					show_front_collar = true
					fc_tex = _cape_tex_front_collar
					fc_pos = Vector3(0.0, 1.528, 0.036)
					fc_sx = 0.98
					fc_sy = 0.99

	_cape_mesh.position = Vector3(px, center_y, pz)
	_cape_mesh.scale = Vector3(sx, sy, 1.0)
	_cape_mesh.rotation_degrees = Vector3(0.0, 0.0, rz)
	if _cape_mat != null:
		if use_tex != null:
			_cape_mat.set_shader_parameter("cape_tex", use_tex)
		_cape_mat.set_shader_parameter("flip_x", flip_u)
		_cape_mat.set_shader_parameter("walk_amt", _cape_walk_smooth)
		_cape_mat.set_shader_parameter("sway_phase", _cape_billow_t)
		_cape_mat.set_shader_parameter("trail_x", tx)
		_cape_mat.set_shader_parameter("trail_z", tz)
		_cape_mat.set_shader_parameter("v_cut_back", 1.0)
		_cape_mat.set_shader_parameter("v_cut_front", 1.0)
		_cape_mat.set_shader_parameter("shoulder_lift_l", cape_lift_l)
		_cape_mat.set_shader_parameter("shoulder_lift_r", cape_lift_r)

	if _cape_front_mesh != null:
		_cape_front_mesh.visible = show_front_collar and fc_tex != null
		if _cape_front_mesh.visible:
			_cape_front_mesh.position = fc_pos
			_cape_front_mesh.scale = Vector3(fc_sx, fc_sy, 1.0)
			_cape_front_mesh.rotation_degrees = Vector3(0.0, 0.0, fc_rz)
			if _cape_front_mat != null:
				_cape_front_mat.set_shader_parameter("cape_tex", fc_tex)
				_cape_front_mat.set_shader_parameter("flip_x", fc_flip)
				_cape_front_mat.set_shader_parameter("v_cut_back", fc_v_back)
				_cape_front_mat.set_shader_parameter("v_cut_front", fc_v_front)
				_cape_front_mat.set_shader_parameter("shoulder_lift_l", fc_lift_l)
				_cape_front_mat.set_shader_parameter("shoulder_lift_r", fc_lift_r)

	if _cape_arm_fg_sprite != null:
		var afg_tex: Texture2D = _get_tex(arm_fg_path) if (not arm_fg_path.is_empty() and _preset_id == "hero-male-1") else null
		if afg_tex != null:
			var cam_view_a := Vector3(0.0, 0.612, 0.791).normalized()
			var cam_local_a := _sprite.global_transform.basis.orthonormalized().inverse() * cam_view_a
			var tw_a := maxf(1.0, float(afg_tex.get_width()))
			var th_a := maxf(1.0, float(afg_tex.get_height()))
			_cape_arm_fg_sprite.texture = afg_tex
			_cape_arm_fg_sprite.region_enabled = true
			_cape_arm_fg_sprite.region_rect = Rect2(float(arm_fg_col * arm_fg_cw), 0.0, float(arm_fg_cw), float(arm_fg_ch))
			_cape_arm_fg_sprite.pixel_size = WORLD_STAND_H / arm_fg_px_h
			_cape_arm_fg_sprite.offset = Vector2(-float(arm_fg_cw) * 0.5, 0.0)
			_cape_arm_fg_sprite.flip_h = arm_fg_flip
			_cape_arm_fg_sprite.position = cam_local_a * 0.032
			if _cape_arm_fg_mat != null:
				_cape_arm_fg_mat.set_shader_parameter("sprite_tex", afg_tex)
				_cape_arm_fg_mat.set_shader_parameter("uv_region", Vector4(float(arm_fg_col * arm_fg_cw) / tw_a, 0.0, float(arm_fg_cw) / tw_a, float(arm_fg_ch) / th_a))
				_cape_arm_fg_mat.set_shader_parameter("rod_enabled", 0.0)
			_cape_arm_fg_sprite.visible = true
		else:
			_cape_arm_fg_sprite.visible = false
	_update_rod_prestige_vfx(0.0)

func set_bow_aim_pose(active: bool, target_pos: Vector3 = Vector3.ZERO) -> void:
	_is_bow_aiming = active
	if target_pos != Vector3.ZERO:
		_bow_aim_target = target_pos
	if active:
		_is_fishing = false
		_is_chopping = false
		_is_harvesting = false
		_is_mining = false
		_is_cooking = false
		_is_petting = false
		_bow_release_t = 0.0
		_bow_aim_dir_id = ""
		_last_bow_pose_key = ""
		if _active_tool_kind != "hunting_bow":
			_active_tool_kind = "hunting_bow"
	_apply_rod_style_uniforms()
	_apply_frame()

func trigger_bow_release_anim() -> void:
	_is_bow_aiming = false
	_bow_release_t = 0.44
	_apply_rod_style_uniforms()
	_apply_frame()

func get_bow_release_world_pos() -> Vector3:
	# Returns the EXACT 3D world position of the middle of the drawn bow (right above the bow hand / arrow rest!)
	# so released arrows ALWAYS fly straight out of the middle of the bow with zero orthographic vertical parallax drop!
	if _sprite == null:
		return global_position + Vector3(0.0, 1.48, 0.0)
	var bspec := _get_bow_aim_pose_spec()
	var bpath := str(bspec.get("path", TEX_BOW_RIGHT))
	var bflip := bool(bspec.get("flip", false))
	var px_m := WORLD_STAND_H / float(CELL_H)
	if BAKED_BOW_ARROW_LAYOUT.has(bpath):
		var pair: Array = BAKED_BOW_ARROW_LAYOUT[bpath]
		var nock_p: Vector2 = pair[0]
		var tip_p: Vector2 = pair[1]
		if bflip:
			nock_p.x = -nock_p.x
			tip_p.x = -tip_p.x
		# Spawn flying arrow centered along the forward middle of the drawn arrow so its arrowhead starts right at the bow rest!
		var mid_p := nock_p.lerp(tip_p, 0.62)
		return _sprite.global_transform * Vector3(mid_p.x * px_m, mid_p.y * px_m, 0.0)
	return _sprite.global_transform * Vector3(0.0, 310.0 * px_m, 0.0)

func _ensure_bow_nocked_arrow() -> void:
	if _sprite == null:
		return
	if _bow_arrow_sprite == null or not is_instance_valid(_bow_arrow_sprite):
		var asp := Sprite3D.new()
		asp.name = "BowNockedArrowSprite"
		asp.centered = false
		asp.shaded = false
		asp.double_sided = true
		asp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		asp.alpha_scissor_threshold = 0.25
		asp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		asp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		asp.visible = false
		_sprite.add_child(asp)
		_bow_arrow_sprite = asp
		_bow_arrow_loaded_id = ""
	if _bow_str_top == null or not is_instance_valid(_bow_str_top):
		_bow_str_mat = StandardMaterial3D.new()
		_bow_str_mat.albedo_color = Color(0.90, 0.84, 0.68, 1.0)
		_bow_str_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_bow_str_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for idx_s in range(2):
			var sm := MeshInstance3D.new()
			sm.name = "BowStringTop" if idx_s == 0 else "BowStringBot"
			var qm := BoxMesh.new()
			qm.size = Vector3(1.0, 0.011, 0.006)
			sm.mesh = qm
			sm.material_override = _bow_str_mat
			sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sm.visible = false
			_sprite.add_child(sm)
			if idx_s == 0:
				_bow_str_top = sm
			else:
				_bow_str_bot = sm

func _place_bow_string_segment(seg: MeshInstance3D, p_a: Vector3, p_b: Vector3) -> void:
	if seg == null or not is_instance_valid(seg):
		return
	var diff := p_b - p_a
	var seg_len := diff.length()
	if seg_len < 0.01:
		seg.visible = false
		return
	seg.visible = true
	seg.position = (p_a + p_b) * 0.5
	# True 3D orientation so the bowstring connects cleanly even when the bow is 3D-yawed for North/South shots!
	var x_ax := diff / seg_len
	var ref_z := Vector3(0.0, 0.0, 1.0)
	if absf(x_ax.dot(ref_z)) > 0.96:
		ref_z = Vector3(0.0, 1.0, 0.0)
	var y_ax := ref_z.cross(x_ax).normalized()
	var z_ax := x_ax.cross(y_ax).normalized()
	seg.basis = Basis(x_ax * seg_len, y_ax, z_ax)

func _hide_bow_string_and_arrow() -> void:
	if _bow_arrow_sprite != null and is_instance_valid(_bow_arrow_sprite):
		_bow_arrow_sprite.visible = false
	if _bow_str_top != null and is_instance_valid(_bow_str_top):
		_bow_str_top.visible = false
	if _bow_str_bot != null and is_instance_valid(_bow_str_bot):
		_bow_str_bot.visible = false

func _sync_nocked_arrow_colors() -> void:
	if _bow_arrow_sprite != null and is_instance_valid(_bow_arrow_sprite):
		var cur_ar := GameState.get_active_arrow()
		var aid := str(cur_ar.get("id", GameState.active_arrow_id))
		if aid.is_empty():
			aid = "flint_arrows"
		if aid != _bow_arrow_loaded_id or _bow_arrow_sprite.texture == null:
			var atex := _get_tex("res://assets/sprites/bow_arrows/arrow-%s.png" % aid)
			if atex == null:
				atex = _get_tex("res://assets/sprites/bow_arrows/arrow-flint_arrows.png")
			if atex != null:
				_bow_arrow_sprite.texture = atex
				# Pivot at exact rear nock (x=8, y=32 on 384x64 horizontal hand-painted arrow pointing +X RIGHT)!
				_bow_arrow_sprite.offset = Vector2(-8.0, -32.0)
				_bow_arrow_loaded_id = aid
		_bow_arrow_sprite.modulate = Color(1.08, 1.05, 0.96, 1.0) if aid == "solara_sunfire_arrows" else Color(1.0, 0.98, 0.94, 1.0)
	if _bow_str_mat != null:
		if _active_bow_id == "solara_sovereign_bow":
			_bow_str_mat.albedo_color = Color(0.86, 0.98, 1.0, 1.0)
			_bow_str_mat.emission_enabled = true
			_bow_str_mat.emission = Color(0.55, 0.94, 1.0)
			_bow_str_mat.emission_energy_multiplier = 0.85
		else:
			_bow_str_mat.albedo_color = Color(0.90, 0.84, 0.68, 1.0)
			_bow_str_mat.emission_enabled = false

func _bow_dir_center_deg(dir_id: String) -> float:
	# 14-sector true-angle compass tuned to every hand-drawn bow sheet's exact arrow direction (~12 deg max gap across all 360 deg!)
	match dir_id:
		"right": return 0.0
		"down_right": return 22.0
		"se_down": return 48.0
		"down_r": return 78.0
		"down_l": return 102.0
		"sw_down": return 132.0
		"down_left": return 158.0
		"left": return 180.0
		"up_left": return -158.0
		"nw_up": return -132.0
		"up_l": return -102.0
		"up_r": return -78.0
		"ne_up": return -48.0
		"up_right": return -22.0
		_: return 0.0

func _pick_bow_dir_with_hysteresis(ang_deg: float) -> String:
	# Smooth 14-sector compass selection with tight angular hysteresis so hero tracks moving animals within ~12-16 deg without flicker!
	var candidates := ["right", "down_right", "se_down", "down_r", "down_l", "sw_down", "down_left", "left", "up_left", "nw_up", "up_l", "up_r", "ne_up", "up_right"]
	if not _bow_aim_dir_id.is_empty():
		var cur_c := _bow_dir_center_deg(_bow_aim_dir_id)
		var d_cur := absf(wrapf(ang_deg - cur_c, -180.0, 180.0))
		var keep_thresh := 15.0 if (_bow_aim_dir_id in ["down_r", "down_l", "up_r", "up_l"]) else 18.0
		if d_cur <= keep_thresh:
			return _bow_aim_dir_id
	var best_id := "right"
	var best_d := 999.0
	for cid in candidates:
		var d := absf(wrapf(ang_deg - _bow_dir_center_deg(cid), -180.0, 180.0))
		if d < best_d:
			best_d = d
			best_id = cid
	_bow_aim_dir_id = best_id
	return best_id

func _get_bow_aim_pose_spec() -> Dictionary:
	var to_t := Vector2(_bow_aim_target.x - global_position.x, _bow_aim_target.z - global_position.z)
	if to_t.length_squared() < 0.01:
		to_t = Vector2(1.0, 0.0)
	var ang_deg := rad_to_deg(atan2(to_t.y, to_t.x))
	var did := _pick_bow_dir_with_hysteresis(ang_deg)
	match did:
		"up_r":
			return {"id": did, "path": TEX_BOW_STEEP_UP, "fg_path": "", "flip": true, "grip_px": Vector2(46.0, 355.0), "draw_px": Vector2(-24.0, 322.0), "bow_flip": true, "z_off": -0.24}
		"up_l":
			return {"id": did, "path": TEX_BOW_STEEP_UP, "fg_path": "", "flip": false, "grip_px": Vector2(-46.0, 355.0), "draw_px": Vector2(24.0, 322.0), "bow_flip": false, "z_off": -0.24}
		"ne_up":
			return {"id": did, "path": TEX_BOW_UP, "fg_path": "", "flip": true, "grip_px": Vector2(88.0, 340.0), "draw_px": Vector2(-28.0, 322.0), "bow_flip": true, "z_off": -0.20}
		"nw_up":
			return {"id": did, "path": TEX_BOW_UP, "fg_path": "", "flip": false, "grip_px": Vector2(-88.0, 340.0), "draw_px": Vector2(28.0, 322.0), "bow_flip": false, "z_off": -0.20}
		"up_right":
			return {"id": did, "path": TEX_BOW_UP_RIGHT, "fg_path": "", "flip": false, "grip_px": Vector2(142.0, 341.0), "draw_px": Vector2(-24.0, 316.0), "bow_flip": true, "z_off": -0.042}
		"up_left":
			return {"id": did, "path": TEX_BOW_UP_RIGHT, "fg_path": "", "flip": true, "grip_px": Vector2(-142.0, 341.0), "draw_px": Vector2(24.0, 316.0), "bow_flip": false, "z_off": -0.042}
		"down_right":
			return {"id": did, "path": TEX_BOW_DOWN_RIGHT, "fg_path": TEX_BOW_DOWN_RIGHT_FG, "flip": false, "grip_px": Vector2(124.0, 212.0), "draw_px": Vector2(-24.0, 326.0), "bow_flip": true, "z_off": 0.052}
		"down_left":
			return {"id": did, "path": TEX_BOW_DOWN_RIGHT, "fg_path": TEX_BOW_DOWN_RIGHT_FG, "flip": true, "grip_px": Vector2(-124.0, 212.0), "draw_px": Vector2(24.0, 326.0), "bow_flip": false, "z_off": 0.052}
		"se_down":
			return {"id": did, "path": TEX_BOW_DOWN, "fg_path": TEX_BOW_DOWN_FG, "flip": false, "grip_px": Vector2(64.0, 240.0), "draw_px": Vector2(-22.0, 322.0), "bow_flip": true, "z_off": 0.14}
		"sw_down":
			return {"id": did, "path": TEX_BOW_DOWN, "fg_path": TEX_BOW_DOWN_FG, "flip": true, "grip_px": Vector2(-64.0, 240.0), "draw_px": Vector2(22.0, 322.0), "bow_flip": false, "z_off": 0.14}
		"down_r":
			return {"id": did, "path": TEX_BOW_STEEP_DOWN, "fg_path": "", "flip": false, "grip_px": Vector2(26.0, 200.0), "draw_px": Vector2(-22.0, 322.0), "bow_flip": true, "z_off": 0.16}
		"down_l":
			return {"id": did, "path": TEX_BOW_STEEP_DOWN, "fg_path": "", "flip": true, "grip_px": Vector2(-26.0, 200.0), "draw_px": Vector2(22.0, 322.0), "bow_flip": false, "z_off": 0.16}
		"left":
			return {"id": did, "path": TEX_BOW_RIGHT, "fg_path": TEX_BOW_RIGHT_FG, "flip": true, "grip_px": Vector2(-156.0, 306.0), "draw_px": Vector2(28.0, 319.0), "bow_flip": false, "z_off": 0.050}
		_:
			return {"id": "right", "path": TEX_BOW_RIGHT, "fg_path": TEX_BOW_RIGHT_FG, "flip": false, "grip_px": Vector2(156.0, 306.0), "draw_px": Vector2(-28.0, 319.0), "bow_flip": true, "z_off": 0.050}

func set_fishing_pose(enabled: bool, water_target: Vector3 = Vector3.ZERO) -> void:
	if not enabled:
		_fish_water_target = Vector3.ZERO
	elif water_target != Vector3.ZERO:
		_fish_water_target = water_target
	if enabled != _is_fishing:
		_is_fishing = enabled
		if _is_fishing:
			_is_chopping = false
			_is_harvesting = false
			_is_mining = false
			_is_cooking = false
			_is_petting = false
			if _cook_prop_sprite != null:
				_cook_prop_sprite.visible = false
			_state = "Fish"
		elif _state == "Fish":
			_state = "Idle"
	_apply_frame()

func _get_chop_frame_for_phase(t: float) -> int:
	if _is_harvesting and _harvest_bare_handed:
		return 0 if t < 0.24 else (1 if t < 0.46 else (2 if t < 0.72 else 3))
	if _chop_first_swing and t < 0.14:
		return 0 # Crisp brief Ready Stance on start of chopping
	if t < 0.45:
		return 1 # High-back NE wind-up
	if t < 0.70:
		return 2 # Dynamic sideways NE->SW strike into trunk!
	return 3 # Low-SW follow-through

func _get_swing_dir4() -> String:
	if _chop_tree_target != Vector3.ZERO:
		var dx := _chop_tree_target.x - global_position.x
		var dz := _chop_tree_target.z - global_position.z
		# For low ground harvesting (mushrooms/herbs/bushes), only use pure North/South when actually straight N/S of the plant;
		# if the plant sits diagonally to his left/right, face directly Left/Right toward it instead of looking away!
		var ns_ratio := 1.45 if (_is_harvesting and not _harvest_is_tree) else 0.92
		if absf(dz) > absf(dx) * ns_ratio and absf(dz) > 0.16:
			return "up" if dz < 0.0 else "down"
		if absf(dx) > 0.10:
			return "left" if dx < 0.0 else "right"
	return _dir8_to_dir4(_dir8)

func _is_chop_facing_left() -> bool:
	return _get_swing_dir4() == "left"

func set_chopping_pose(enabled: bool, tree_target: Vector3 = Vector3.ZERO, swing_t: float = 0.0) -> void:
	if not enabled:
		if not _is_chopping:
			return
		if not _is_harvesting and not _is_mining:
			_chop_tree_target = Vector3.ZERO
			_chop_swing_t = 0.0
			_chop_frame_idx = 0
			_chop_first_swing = true
	else:
		if tree_target != Vector3.ZERO:
			_chop_tree_target = tree_target
		if not _is_chopping or tree_target != Vector3.ZERO or swing_t > 0.0:
			_chop_swing_t = clampf(swing_t, 0.0, 1.0)
	if enabled != _is_chopping:
		_is_chopping = enabled
		if _is_chopping:
			_is_fishing = false
			_is_harvesting = false
			_is_mining = false
			_is_cooking = false
			_is_petting = false
			if _cook_prop_sprite != null:
				_cook_prop_sprite.visible = false
			_state = "Chop"
			_chop_first_swing = true
			_chop_frame_idx = _get_chop_frame_for_phase(_chop_swing_t)
		elif _state == "Chop" and not _is_harvesting and not _is_mining:
			_state = "Idle"
		_apply_rod_style_uniforms()
		_apply_frame()
	elif _is_chopping:
		var new_f := _get_chop_frame_for_phase(_chop_swing_t)
		if new_f != _chop_frame_idx:
			_chop_frame_idx = new_f
			_apply_frame()
		else:
			_update_held_tool_pose(0.0)
			_update_rod_prestige_vfx(0.0)

func set_harvesting_pose(enabled: bool, target_pos: Vector3 = Vector3.ZERO, swing_t: float = 0.0, is_tree: bool = false, bare_handed: bool = false) -> void:
	if not enabled:
		if not _is_harvesting:
			return
		_harvest_is_tree = false
		_harvest_bare_handed = false
		if not _is_chopping and not _is_mining:
			_chop_tree_target = Vector3.ZERO
			_chop_swing_t = 0.0
			_chop_frame_idx = 0
			_chop_first_swing = true
	else:
		if not _is_harvesting or target_pos != Vector3.ZERO:
			_harvest_is_tree = is_tree
			_harvest_bare_handed = bare_handed
		if target_pos != Vector3.ZERO:
			_chop_tree_target = target_pos
		if not _is_harvesting or target_pos != Vector3.ZERO or swing_t > 0.0:
			_chop_swing_t = clampf(swing_t, 0.0, 1.0)
	if enabled != _is_harvesting:
		_is_harvesting = enabled
		if _is_harvesting:
			_is_fishing = false
			_is_chopping = false
			_is_mining = false
			_is_cooking = false
			_is_petting = false
			if _cook_prop_sprite != null:
				_cook_prop_sprite.visible = false
			_state = "Chop"
			_chop_first_swing = true
			_chop_frame_idx = _get_chop_frame_for_phase(_chop_swing_t)
		elif _state == "Chop" and not _is_chopping and not _is_mining:
			_state = "Idle"
		_apply_rod_style_uniforms()
		_apply_frame()
	elif _is_harvesting:
		var new_f := _get_chop_frame_for_phase(_chop_swing_t)
		if new_f != _chop_frame_idx:
			_chop_frame_idx = new_f
			_apply_frame()
		else:
			_update_held_tool_pose(0.0)
			_update_rod_prestige_vfx(0.0)

func set_chop_swing_phase(swing_t: float) -> void:
	var prev_t := _chop_swing_t
	_chop_swing_t = clampf(swing_t, 0.0, 1.0)
	if _chop_swing_t < prev_t - 0.35:
		_chop_first_swing = false
	if _is_chopping or _is_harvesting or _is_mining:
		var new_f := _get_chop_frame_for_phase(_chop_swing_t)
		if new_f != _chop_frame_idx:
			_chop_frame_idx = new_f
			_apply_frame()
		else:
			_update_held_tool_pose(0.0)
			_update_rod_prestige_vfx(0.0)

func set_harvest_swing_phase(swing_t: float) -> void:
	set_chop_swing_phase(swing_t)

func set_petting_pose(enabled: bool, target_pos: Vector3 = Vector3.ZERO, phase: float = 0.0) -> void:
	if not enabled:
		if not _is_petting:
			return
		_is_petting = false
		if _sprite != null:
			_sprite.position.y = 0.0
			_sprite.rotation_degrees.z = 0.0
		if not _is_chopping and not _is_harvesting and not _is_mining and not _is_cooking:
			_chop_tree_target = Vector3.ZERO
			_chop_frame_idx = 0
			if _state == "Chop":
				_state = "Idle"
		_apply_frame()
		return
	if target_pos != Vector3.ZERO:
		_chop_tree_target = target_pos
	# Dedicated 2-frame kneeling petting sheet (hero-male-1-pet.png): head, torso & kneeling legs stay 100% still
	# while ONLY his outstretched hand & forearm gently stroke the pet (zero awkward body bobbing or rocking!).
	var desired_f := int(floor(phase * 3.2)) % 2
	var changed := (not _is_petting) or (desired_f != _chop_frame_idx)
	_is_petting = true
	_is_cooking = false
	_is_fishing = false
	_is_chopping = false
	_is_harvesting = false
	_is_mining = false
	if _cook_prop_sprite != null:
		_cook_prop_sprite.visible = false
	_state = "Chop"
	_chop_frame_idx = desired_f
	if _sprite != null:
		_sprite.position.y = 0.0
		_sprite.rotation_degrees.z = 0.0
	if changed:
		_apply_frame()

func set_cooking_pose(enabled: bool, target_pos: Vector3 = Vector3.ZERO, phase: float = 0.0, mode: String = "cook") -> void:
	if not enabled:
		if not _is_cooking:
			return
		_is_cooking = false
		_cook_mode = "cook"
		_cook_phase = 0.0
		if _cook_prop_sprite != null:
			_cook_prop_sprite.visible = false
		if _ignite_fx_node != null:
			_ignite_fx_node.visible = false
		if _sprite != null:
			_sprite.position.y = 0.0 if _preview_flat else -0.04
			_sprite.rotation_degrees.z = 0.0
		if not _is_chopping and not _is_harvesting and not _is_mining and not _is_petting:
			_chop_tree_target = Vector3.ZERO
			_chop_frame_idx = 0
			if _state == "Chop":
				_state = "Idle"
		_apply_frame()
		return
	if target_pos != Vector3.ZERO:
		_chop_tree_target = target_pos
	_cook_mode = mode
	_cook_phase = phase
	var desired_f := int(floor(phase * (2.6 if mode == "cook" else 1.8))) % 2
	var changed := (not _is_cooking) or (desired_f != _chop_frame_idx)
	_is_cooking = true
	_is_petting = false
	_is_fishing = false
	_is_chopping = false
	_is_harvesting = false
	_is_mining = false
	_state = "Chop"
	_chop_frame_idx = desired_f
	if changed:
		_apply_frame()
	else:
		_update_cook_prop_transform()

func _update_cook_prop_transform() -> void:
	if _cook_prop_sprite == null:
		return
	if not _is_cooking:
		_cook_prop_sprite.visible = false
		if _ignite_fx_node != null:
			_ignite_fx_node.visible = false
		return
	var face_left_c := (_chop_tree_target != Vector3.ZERO and _chop_tree_target.x < global_position.x - 0.04)
	var sx := -1.0 if face_left_c else 1.0
	_cook_prop_sprite.flip_h = face_left_c
	_cook_prop_sprite.visible = true
	if _cook_mode.begins_with("ignite:"):
		# Clean kneeling kindling animation — NO hovering tool icon or floating yellow orb!
		_cook_prop_sprite.visible = false
		if _ignite_fx_node != null:
			_ignite_fx_node.visible = true
			_ignite_fx_node.position = Vector3(sx * 0.62, 0.42, 0.06)
			if _ignite_glow_mesh != null:
				_ignite_glow_mesh.visible = false
			if _ignite_beam_mesh != null:
				_ignite_beam_mesh.visible = false
			if _ignite_light != null:
				var flick := 0.5 + 0.5 * sin(_cook_phase * 11.0)
				_ignite_light.light_color = Color(1.0, 0.62, 0.22)
				_ignite_light.light_energy = 0.75 + flick * 0.65
		if _sprite != null:
			var work_t := 0.5 - 0.5 * cos(_cook_phase * 7.5)
			_sprite.position.y = (0.0 if _preview_flat else -0.04) - work_t * 0.022
		return
	if _ignite_fx_node != null:
		_ignite_fx_node.visible = false
	if _cook_mode == "mill":
		# Standing upright facing the Stone Gristmill with empty working hand extended — NO hovering wheat prop!
		_cook_prop_sprite.visible = false
		if _ignite_fx_node != null:
			_ignite_fx_node.visible = false
		if _sprite != null:
			var work_t := 0.5 - 0.5 * cos(_cook_phase * TAU)
			_sprite.position.y = (0.0 if _preview_flat else -0.04) + work_t * 0.025
			_sprite.rotation_degrees.z = sx * lerpf(-1.0, -4.5, work_t)
		return
	# NEVER show floating procedural skillet/log sprites — the cast-iron skillet & wooden spoon
	# are hand-painted directly in the hero's gripped hands inside hero-male-1-cook.png!
	_cook_prop_sprite.visible = false
	if _cook_mode == "stoke":
		if _sprite != null:
			var push_t := 0.5 - 0.5 * cos(_cook_phase * TAU)
			_sprite.position.y = (0.0 if _preview_flat else -0.04) - push_t * 0.018
	else:
		if _sprite != null:
			_sprite.position.y = (0.0 if _preview_flat else -0.04)
			_sprite.rotation_degrees.z = 0.0

func set_mining_pose(enabled: bool, target_pos: Vector3 = Vector3.ZERO, swing_t: float = 0.0) -> void:
	if not enabled:
		if not _is_mining:
			return
		if not _is_chopping and not _is_harvesting:
			_chop_tree_target = Vector3.ZERO
			_chop_swing_t = 0.0
			_chop_frame_idx = 0
			_chop_first_swing = true
	else:
		if target_pos != Vector3.ZERO:
			_chop_tree_target = target_pos
		if not _is_mining or target_pos != Vector3.ZERO or swing_t > 0.0:
			_chop_swing_t = clampf(swing_t, 0.0, 1.0)
	if enabled != _is_mining:
		_is_mining = enabled
		if _is_mining:
			_is_fishing = false
			_is_chopping = false
			_is_harvesting = false
			_is_cooking = false
			_is_petting = false
			if _cook_prop_sprite != null:
				_cook_prop_sprite.visible = false
			_state = "Chop"
			_chop_first_swing = true
			_chop_frame_idx = _get_chop_frame_for_phase(_chop_swing_t)
		elif _state == "Chop" and not _is_chopping and not _is_harvesting:
			_state = "Idle"
		_apply_rod_style_uniforms()
		_apply_frame()
	elif _is_mining:
		var new_f := _get_chop_frame_for_phase(_chop_swing_t)
		if new_f != _chop_frame_idx:
			_chop_frame_idx = new_f
			_apply_frame()
		else:
			_update_held_tool_pose(0.0)
			_update_rod_prestige_vfx(0.0)

func set_mining_swing_phase(swing_t: float) -> void:
	set_chop_swing_phase(swing_t)

func get_rod_tip_world_pos() -> Vector3:
	# Compute exact 3D world position of the actual mounted high-res painted rod tip!
	if _tool_sprite != null and _tool_sprite.visible and _sprite != null:
		return _sprite.global_transform * _get_held_rod_tip_local_on_sprite()
	var px_size := WORLD_STAND_H / float(CELL_H)
	var dx_px := 150.0
	var dy_px := 315.0
	var flip_h := false
	var cc2: Array = CAST_CELL.get(_dir8, [0, false])
	flip_h = bool(cc2[1])
	var local_x := (-dx_px if flip_h else dx_px) * px_size
	var local_y := dy_px * px_size
	var tilt_rad := deg_to_rad(0.0 if _preview_flat else TILT_X_DEG)
	var base_y := 0.0 if _preview_flat else -0.04
	var local_pt := Vector3(local_x, base_y + local_y * cos(tilt_rad), local_y * sin(tilt_rad))
	return global_transform * local_pt

func set_locomotion(speed_ratio: float, is_running: bool, is_sitting: bool) -> void:
	var desired := "Idle"
	if _is_fishing:
		desired = "Fish"
	elif _is_chopping or _is_harvesting or _is_mining or _is_petting or _is_cooking:
		desired = "Chop"
	elif is_sitting:
		desired = "Sit"
	elif speed_ratio > 0.08:
		desired = "Run" if is_running else "Walk"

	if desired != _state:
		_state = desired
		if _state in ["Idle", "Fish", "Chop"]:
			_walk_phase = 0.0
		_apply_frame()

func advance_stride(actual_moved: float, move_x: float, delta: float) -> void:
	_update_skill_cape_pose(delta, actual_moved > 0.002)
	if _bow_release_t > 0.0:
		_bow_release_t = maxf(0.0, _bow_release_t - delta)
		if _bow_release_t <= 0.0:
			_apply_rod_style_uniforms()
			_apply_frame()
		else:
			_update_held_tool_pose(0.0)
	elif _is_bow_aiming:
		var live_spec := _get_bow_aim_pose_spec()
		var live_key := "%s:%s" % [str(live_spec["path"]), str(live_spec["flip"])]
		if live_key != _last_bow_pose_key:
			_apply_frame()
		else:
			_update_held_tool_pose(0.0)
	var tilt_x := 0.0 if _preview_flat else TILT_X_DEG
	var base_y := 0.0 if _preview_flat else -0.04
	if _state == "Walk" or _state == "Run":
		# Smooth distance-synced frame rate: 1 full stride cycle every ~1.85–2.25m walked!
		var n_frames := 4
		var cycle_dist := 1.85
		if _preset_id == "hero-male-1":
			var info: Dictionary = WALK_SHEETS.get(_dir8, WALK_SHEETS["down"])
			n_frames = int(info["frames"])
			var is_diag := _dir8 in ["down_right", "down_left", "up_right", "up_left"]
			cycle_dist = 2.50 if is_diag else (2.25 if n_frames == 6 else 1.85)
		_walk_phase = fposmod(_walk_phase + (actual_moved / cycle_dist) * float(n_frames), float(n_frames))
		_apply_frame()

		# Subtle organic vertical step bounce (peaking softly mid-stride, planted on contact)
		var bounce := absf(sin((_walk_phase / float(n_frames)) * PI * 2.0)) * 0.045
		_sprite.position.y = lerpf(_sprite.position.y, base_y + bounce, clampf(delta * 20.0, 0.0, 1.0))
		# Subtle gentle lean into horizontal movement
		var target_lean := clampf(-move_x * 2.4, -2.5, 2.5)
		_lean_z = lerpf(_lean_z, target_lean, clampf(delta * 12.0, 0.0, 1.0))
		_sprite.rotation_degrees = Vector3(tilt_x, 0.0, _lean_z)
		_sprite.scale = _sprite.scale.lerp(Vector3.ONE, clampf(delta * 14.0, 0.0, 1.0))
		_shadow_disc.visible = not _preview_flat
		_update_held_tool_pose(sin((_walk_phase / float(n_frames)) * TAU) * 5.0)
		_update_rod_prestige_vfx(delta)
	elif _state == "Sit":
		_sprite.position.y = -0.02
		_sprite.rotation_degrees = Vector3(tilt_x, 0.0, 0.0)
		_sprite.scale = Vector3.ONE
		_shadow_disc.visible = false
		_update_held_tool_pose(0.0)
		_update_rod_prestige_vfx(delta)
	elif _state == "Chop":
		if _is_cooking or _is_petting:
			_sprite.position.y = 0.0
			_sprite.rotation_degrees = Vector3(tilt_x, 0.0, 0.0)
			_sprite.scale = Vector3.ONE
			_shadow_disc.visible = not _preview_flat
			if _tool_sprite != null:
				_tool_sprite.visible = false
			if _east_fist_sprite != null:
				_east_fist_sprite.visible = false
			if _is_cooking:
				_update_cook_prop_transform()
			_update_rod_prestige_vfx(0.0)
			return
		# Dedicated 4-frame full-body anime chop sprite sheet carries the torso twist & lunge;
		# add just a subtle crisp tactile impact micro-pop when the axe bites the bark!
		var chop_bob := 0.0
		var chop_lean := 0.0
		if _chop_frame_idx == 2:
			var imp_u := clampf((_chop_swing_t - 0.45) / 0.14, 0.0, 1.0)
			chop_bob = -0.022 * sin(imp_u * PI)
			chop_lean = (-2.2 if not _is_chop_facing_left() else 2.2) * (1.0 - imp_u)
		_sprite.position.y = base_y + chop_bob
		_sprite.rotation_degrees = Vector3(tilt_x, 0.0, chop_lean)
		_sprite.scale = Vector3.ONE
		_shadow_disc.visible = not _preview_flat
		_update_held_tool_pose(0.0)
		_update_rod_prestige_vfx(delta)
	else:
		# Subtle living breathing idle
		_idle_time += delta
		var breath := 1.0 + sin(_idle_time * 2.4) * 0.012
		_sprite.scale = Vector3(1.0, breath, 1.0)
		_sprite.position.y = lerpf(_sprite.position.y, base_y, clampf(delta * 14.0, 0.0, 1.0))
		_lean_z = lerpf(_lean_z, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		_sprite.rotation_degrees = Vector3(tilt_x, 0.0, _lean_z)
		_shadow_disc.visible = (not _preview_flat) and (_state != "Sit")
		_update_held_tool_pose(sin(_idle_time * 2.4) * 1.2)
		_update_rod_prestige_vfx(delta)

func _dir8_to_dir4(d8: String) -> String:
	match d8:
		"up", "up_right", "up_left": return "up"
		"right": return "right"
		"left": return "left"
		_: return "down"

func _get_fishing_cast_cell() -> Array:
	# For South-bank casting ("down"), use the natural 3/4 two-handed angler stance (Cell 1, mirrored if water is left)
	# so BOTH hands sit directly along the lifted rod handle & foregrip instead of flat belly-clasped hands!
	if _dir8 == "down":
		var water_left := (_fish_water_target != Vector3.ZERO) and (_fish_water_target.x < global_position.x - 0.18)
		return [1, water_left]
	return CAST_CELL.get(_dir8, [1, false])

func _update_held_tool_pose(sway_deg: float = 0.0) -> void:
	if _tool_sprite == null:
		return
	var is_pick_mode := _is_mining or (_active_tool_kind == "mining_pickaxe" and not _is_fishing and not _is_chopping and not _is_harvesting)
	var is_sickle_mode := _is_harvesting or (_active_tool_kind == "harvesting_sickle" and not _is_fishing and not _is_chopping and not _is_mining)
	var is_bow_mode := _is_bow_aiming or (_bow_release_t > 0.0) or (_active_tool_kind == "hunting_bow" and not _is_fishing and not _is_chopping and not _is_harvesting and not _is_mining)
	var is_axe_mode := _is_chopping or is_sickle_mode or is_pick_mode or is_bow_mode or _state == "Chop" or (_active_tool_kind == "woodcutting_axe" and not _is_fishing)
	var show_tool := (_is_fishing or _is_chopping or (_is_harvesting and not _harvest_bare_handed) or _is_mining or _is_bow_aiming or (_bow_release_t > 0.0) or _active_tool_kind in ["fishing_rod", "woodcutting_axe", "harvesting_sickle", "mining_pickaxe", "hunting_bow"]) and (_state != "Sit") and (not _preview_flat)
	_tool_sprite.visible = show_tool
	if _east_fist_sprite != null:
		_east_fist_sprite.visible = false
		_east_fist_sprite.material_override = null
	if _swing_arm_pivot != null:
		_swing_arm_pivot.visible = false
	if _swing_arm2_pivot != null:
		_swing_arm2_pivot.visible = false
	if not show_tool and not (_is_harvesting and _harvest_bare_handed):
		_hide_bow_string_and_arrow()
		return
	if _tool_sprite.texture == null:
		_apply_rod_style_uniforms()

	# ==========================================================================
	# WOODCUTTING AXE, HARVESTING SICKLE & MINING PICKAXE MODE: Right-Hand / 2H Mining Swing OR 8-Dir Backpack Carry
	# ==========================================================================
	if is_axe_mode:
		var grip_pct_primary := 0.16 if _is_mining else (0.20 if is_sickle_mode else 0.21)
		var exact_grip := _get_exact_tool_grip_px(_tool_sprite.texture, grip_pct_primary, Vector2(158.0, 122.0) if is_sickle_mode else Vector2(130.0, 134.0))
		var axe_grip_x := exact_grip.x
		var axe_grip_y := exact_grip.y
		var axe_scale := 0.35 if is_sickle_mode else (0.36 if is_pick_mode else 0.36)
		if is_pick_mode:
			if _active_pickaxe_id in ["earthshaker_pickaxe", "celestial_pickaxe"]:
				axe_scale = 0.39
			elif _active_pickaxe_id == "solara_apex_pickaxe":
				axe_scale = 0.41
		elif is_sickle_mode:
			if _active_sickle_id in ["elderbloom_sickle", "celestial_sickle"]:
				axe_scale = 0.37
			elif _active_sickle_id == "solara_apex_sickle":
				axe_scale = 0.39
		else:
			if _active_axe_id in ["elderwood_axe", "celestial_axe"]:
				axe_scale = 0.39
			elif _active_axe_id == "solara_apex_axe":
				axe_scale = 0.41

		if _is_petting or (_is_harvesting and _harvest_bare_handed):
			_tool_sprite.visible = false
			if _east_fist_sprite != null:
				_east_fist_sprite.visible = false
			if _swing_arm_pivot != null:
				_swing_arm_pivot.visible = false
			if _swing_arm2_pivot != null:
				_swing_arm2_pivot.visible = false
			if _rod_vfx_root != null:
				_rod_vfx_root.visible = false
			return
		if _is_chopping or _is_harvesting or _is_mining or _state == "Chop":
			if _using_baked_tool_sheet:
				# Tool is hand-drawn directly in hero's hands — hide separate floating tool & fist overlay!
				_tool_sprite.visible = false
				if _east_fist_sprite != null:
					_east_fist_sprite.visible = false
				return
			# True 4-Directional Tool Swinging (North back-view, South front-view, East right-profile, West mirrored)!
			# Uses exact orthographic cam_view depth offsetting so the handle grip has 0.000px screen drift and curled fingers
			# wrap 100% OVER the handle across every frame with zero Z-clipping!
			var sdir := _get_swing_dir4()
			var chop_left := (sdir == "left")
			var f_idx := clampi(_chop_frame_idx, 0, 3)
			var px_m := WORLD_STAND_H / float(CELL_H)
			var cam_view_w := Vector3(0.0, 0.612, 0.791).normalized()
			var cam_view_local := _sprite.global_transform.basis.orthonormalized().inverse() * cam_view_w

			# NEW: Two-Handed / Kneeling Hand-Drawn 2H Swing Sheets + Live Equipped Custom 512x512 Tool Overlay!
			# Combines EJ's crisp 2H overhead/kneeling body animations with ALL 60 custom hand-painted tools (with full
			# glow shaders & prestige starburst motes), exact gripping-hands + cape/backpack occlusion, and ZERO sleeve bleed!
			if _using_2h_tool_sheet and TOOL_2H_ANCHORS.has(_active_2h_sheet_key):
				var arr_2h: Array = TOOL_2H_ANCHORS[_active_2h_sheet_key]
				var row_2h: Array = arr_2h[f_idx]
				var gpx_2h: Vector2 = row_2h[0]
				var sdeg_2h: float = float(row_2h[1])
				var span_2h: float = float(row_2h[2])
				var cw_2h: bool = bool(row_2h[3])

				var eff_gx := (-gpx_2h.x if chop_left else gpx_2h.x) * px_m
				var eff_gy := gpx_2h.y * px_m
				var eff_deg := (180.0 - sdeg_2h) if chop_left else sdeg_2h
				var eff_cw := (not cw_2h) if chop_left else cw_2h

				# Measure EACH individual axe/pickaxe's exact lower-handle centerline (bottom third, grip_pct ~ 0.20-0.22)
				# so the hero holds the handle naturally near the pommel with full chopping leverage instead of choking up near the blade!
				var c_grip_x := 156.0
				var c_grip_y := 108.0
				if not is_sickle_mode:
					var grip_pct_2h := 0.22 if is_pick_mode else 0.20
					var fallback_2h := Vector2(126.0, 130.0) if is_pick_mode else Vector2(130.0, 134.0)
					var measured_g := _get_exact_tool_grip_px(_tool_sprite.texture, grip_pct_2h, fallback_2h)
					c_grip_x = measured_g.x
					c_grip_y = measured_g.y
				var c_shaft_deg := 56.8 if is_sickle_mode else (50.9 if is_pick_mode else 53.2)
				var c_ref_span := 131.0 if is_sickle_mode else (235.0 if is_pick_mode else 217.0)

				var flip_2h := false if is_pick_mode else (not eff_cw)
				var base_deg_2h := (180.0 - c_shaft_deg) if flip_2h else c_shaft_deg
				var rot_z_2h := wrapf(eff_deg - base_deg_2h, -180.0, 180.0)

				# Keep two-handed axes/picks 100% welded dead-center inside BOTH fists (0.0 deg wobble!); tiny crisp wrist snap on 1H sickles only
				var micro_rot := 0.0
				if is_sickle_mode:
					if f_idx == 1:
						var u1 := clampf((_chop_swing_t - 0.14) / 0.31, 0.0, 1.0)
						micro_rot = lerpf(-2.0, 3.0, ease(u1, 0.6)) * (-1.0 if chop_left else 1.0)
					elif f_idx == 2:
						var u2 := clampf((_chop_swing_t - 0.45) / 0.25, 0.0, 1.0)
						micro_rot = lerpf(3.0, -3.5, ease(clampf(u2 * 1.9, 0.0, 1.0), 0.35)) * (-1.0 if chop_left else 1.0)

				var sc_px := 0.265 if is_sickle_mode else clampf((span_2h / c_ref_span) * 0.94, 0.34, 0.42)
				# Preserve prestigious subtle size boost for endgame mythic tools (T18-T20)
				if is_pick_mode and _active_pickaxe_id == "solara_apex_pickaxe":
					sc_px *= 1.04
				elif is_sickle_mode and _active_sickle_id == "solara_apex_sickle":
					sc_px *= 1.05
				elif (not is_pick_mode and not is_sickle_mode) and _active_axe_id == "solara_apex_axe":
					sc_px *= 1.04
				var tool_sc_3d := sc_px * (px_m / maxf(0.0001, _tool_sprite.pixel_size))

				if _rod_mat != null:
					_rod_mat.set_shader_parameter("carry_reel_up", 0.0)
				_tool_sprite.basis = Basis.IDENTITY
				_tool_sprite.flip_h = flip_2h
				_tool_sprite.offset = Vector2(-(512.0 - c_grip_x) if flip_2h else -c_grip_x, -c_grip_y)
				_tool_sprite.position = Vector3(eff_gx, eff_gy, 0.0) + cam_view_local * 0.022
				_tool_sprite.rotation_degrees = Vector3(0.0, 0.0, rot_z_2h + micro_rot)
				_tool_sprite.scale = Vector3.ONE * tool_sc_3d

				# Wrap gripping hands + natural cape/backpack/hair occlusion strictly IN FRONT of the custom tool!
				if _east_fist_sprite != null and not _active_2h_fg_path.is_empty():
					var fg2_tex := _get_tex(_active_2h_fg_path)
					if fg2_tex != null:
						var ccw_2h := BOW_BAKED_CELL_W
						var cch_2h := BOW_BAKED_CELL_H
						_east_fist_sprite.texture = fg2_tex
						_east_fist_sprite.region_enabled = true
						_east_fist_sprite.region_rect = Rect2(float(f_idx * ccw_2h), 0.0, float(ccw_2h), float(cch_2h))
						_east_fist_sprite.pixel_size = px_m
						_east_fist_sprite.offset = Vector2(-float(ccw_2h) * 0.5, 0.0)
						_east_fist_sprite.flip_h = chop_left
						_east_fist_sprite.position = cam_view_local * 0.038
						if _using_baked_caped_sheet and _east_fist_mat != null:
							var tw_fg := maxf(1.0, float(fg2_tex.get_width()))
							var th_fg := maxf(1.0, float(fg2_tex.get_height()))
							_east_fist_mat.set_shader_parameter("sprite_tex", fg2_tex)
							_east_fist_mat.set_shader_parameter("uv_region", Vector4(float(f_idx * ccw_2h) / tw_fg, 0.0, float(ccw_2h) / tw_fg, float(cch_2h) / th_fg))
							_east_fist_mat.set_shader_parameter("rod_enabled", 0.0)
							_east_fist_mat.set_shader_parameter("tool_blade_dye_enabled", 0.0)
							var cdef_fg := GameState.get_cape_def_by_item(_equipped_cape_id)
							var sk_fg := str(cdef_fg.get("skill_id", "woodcutting"))
							var pal_fg: Dictionary = CAPE_CLOTH_PALETTES.get(sk_fg, CAPE_CLOTH_PALETTES["woodcutting"])
							_east_fist_mat.set_shader_parameter("cape_dye_enabled", 1.0)
							_east_fist_mat.set_shader_parameter("cape_pri_col", pal_fg["pri"])
							_east_fist_mat.set_shader_parameter("cape_sec_col", pal_fg["sec"])
							_east_fist_mat.set_shader_parameter("cape_trim_col", pal_fg["trim"])
							if not _baked_emblem_key.is_empty() and BAKED_CAPE_EMBLEM_LAYOUT.has(_baked_emblem_key):
								var em_fg := _get_tex("res://assets/sprites/capes/emblem-%s.png" % sk_fg)
								var arr_fg: Array = BAKED_CAPE_EMBLEM_LAYOUT[_baked_emblem_key]
								if em_fg != null and not arr_fg.is_empty():
									var lay_fg: Array = arr_fg[clampi(_baked_emblem_frame, 0, arr_fg.size() - 1)]
									_east_fist_mat.set_shader_parameter("cape_emblem_enabled", 1.0)
									_east_fist_mat.set_shader_parameter("cape_emblem_tex", em_fg)
									_east_fist_mat.set_shader_parameter("cape_emblem_rect", Vector4(float(lay_fg[0]), float(lay_fg[1]), float(lay_fg[2]), float(lay_fg[3])))
									_east_fist_mat.set_shader_parameter("cape_emblem_rot", float(lay_fg[4]))
									_east_fist_mat.set_shader_parameter("cape_emblem_aspect", float(lay_fg[5]))
								else:
									_east_fist_mat.set_shader_parameter("cape_emblem_enabled", 0.0)
							else:
								_east_fist_mat.set_shader_parameter("cape_emblem_enabled", 0.0)
							_east_fist_sprite.material_override = _east_fist_mat
						else:
							_east_fist_sprite.material_override = null
						_east_fist_sprite.visible = true
				return

			if _is_harvesting and not _harvest_is_tree and not _using_rigged_swing_arm:
				axe_scale *= 0.94
				var hrot_x := 0.0
				var hrot_y := 0.0
				var hrot_z := -124.0
				var sickle_flip := not chop_left
				var hfist_x := 0.0
				var hfist_y := 0.0
				var tool_z := 0.056
				var fg_path := TEX_HARVEST_RIGHT_FG
				var fg_flip := chop_left
				var show_fg := true

				if sdir == "up":
					# Facing NORTH (back view): low crouch reaping forward-north into the grass stems (blade stays LOW, handle locked in fist!)
					var hup: Vector2 = CAPED_HARVEST_UP_FIST_PX[f_idx] if _using_baked_caped_sheet else HARVEST_UP_FIST_PX[f_idx]
					hfist_x = hup.x * px_m
					hfist_y = hup.y * px_m
					sickle_flip = false
					tool_z = 0.014
					fg_path = TEX_HARVEST_UP_FG
					fg_flip = false
					show_fg = true
					hrot_x = -18.0
					if f_idx == 0:
						var u0 := clampf(_chop_swing_t / 0.14, 0.0, 1.0)
						hrot_z = lerpf(-94.0, -88.0, u0)
						hrot_y = 22.0
					elif f_idx == 1:
						var u1 := clampf((_chop_swing_t - 0.14) / 0.31, 0.0, 1.0)
						var eu1 := ease(u1, 0.55)
						hrot_z = lerpf(-88.0, -106.0, eu1)
						hrot_y = lerpf(22.0, 30.0, eu1)
					elif f_idx == 2:
						var u2 := clampf((_chop_swing_t - 0.45) / 0.25, 0.0, 1.0)
						var snap := ease(clampf(u2 * 2.1, 0.0, 1.0), 0.35)
						hrot_z = lerpf(-106.0, -126.0, snap)
						hrot_y = lerpf(30.0, 16.0, snap)
					else:
						var u3 := clampf((_chop_swing_t - 0.70) / 0.30, 0.0, 1.0)
						hrot_z = lerpf(-120.0, -94.0, u3)
						hrot_y = lerpf(16.0, 22.0, u3)
				elif sdir == "down":
					# Facing SOUTH (front view): low crouch reaping horizontally across front from screen-left to screen-right!
					var hdn: Vector2 = CAPED_HARVEST_DOWN_FIST_PX[f_idx] if _using_baked_caped_sheet else HARVEST_DOWN_FIST_PX[f_idx]
					hfist_x = hdn.x * px_m
					hfist_y = hdn.y * px_m
					sickle_flip = false
					tool_z = 0.056
					fg_path = TEX_HARVEST_DOWN_FG
					fg_flip = false
					if f_idx == 0:
						var u0 := clampf(_chop_swing_t / 0.14, 0.0, 1.0)
						hrot_z = lerpf(-156.0, -164.0, u0)
						hrot_y = 6.0
					elif f_idx == 1:
						var u1 := clampf((_chop_swing_t - 0.14) / 0.31, 0.0, 1.0)
						var eu1 := ease(u1, 0.55)
						hrot_z = lerpf(-164.0, -176.0, eu1)
						hrot_y = lerpf(6.0, 10.0, eu1)
					elif f_idx == 2:
						var u2 := clampf((_chop_swing_t - 0.45) / 0.25, 0.0, 1.0)
						var snap := ease(clampf(u2 * 2.1, 0.0, 1.0), 0.35)
						hrot_z = lerpf(-136.0, -104.0, snap)
						hrot_y = lerpf(8.0, -10.0, snap)
					else:
						var u3 := clampf((_chop_swing_t - 0.70) / 0.30, 0.0, 1.0)
						hrot_z = lerpf(-126.0, -156.0, u3)
						hrot_y = lerpf(-8.0, 6.0, u3)
				else:
					# Facing EAST or WEST: low side-profile forward-reach & low pull-back reaping sweep!
					var hfpx: Vector2 = CAPED_HARVEST_FIST_PX[f_idx] if _using_baked_caped_sheet else HARVEST_FIST_PX[f_idx]
					hfist_x = (-hfpx.x if chop_left else hfpx.x) * px_m
					hfist_y = hfpx.y * px_m
					if f_idx == 0:
						var u0 := clampf(_chop_swing_t / 0.14, 0.0, 1.0)
						hrot_z = lerpf(-120.0, -126.0, u0)
						hrot_y = lerpf(-4.0, -8.0, u0)
					elif f_idx == 1:
						var u1 := clampf((_chop_swing_t - 0.14) / 0.31, 0.0, 1.0)
						var eu1 := ease(u1, 0.55)
						hrot_z = lerpf(-126.0, -142.0, eu1)
						hrot_y = lerpf(-6.0, -10.0, eu1)
					elif f_idx == 2:
						var u2 := clampf((_chop_swing_t - 0.45) / 0.25, 0.0, 1.0)
						var snap := ease(clampf(u2 * 2.1, 0.0, 1.0), 0.35)
						hrot_z = lerpf(-186.0, -206.0, snap)
						hrot_y = lerpf(-4.0, 10.0, snap)
					else:
						var u3 := clampf((_chop_swing_t - 0.70) / 0.30, 0.0, 1.0)
						hrot_z = lerpf(-152.0, -122.0, u3)
						hrot_y = lerpf(8.0, -4.0, u3)
					if chop_left:
						hrot_z = -hrot_z
						hrot_y = -hrot_y

				if _preset_id != "hero-male-1":
					# Keep sickle anchored snugly to non-M1 standing hero's right hand instead of M1's crouched lunge offsets
					var nm_hx := 34.0 if sdir == "right" else (-34.0 if sdir == "left" else (24.0 if sdir == "up" else -26.0))
					var nm_hy := 138.0 if sdir == "up" else 132.0
					hfist_x = nm_hx * px_m
					hfist_y = nm_hy * px_m

				if _rod_mat != null:
					_rod_mat.set_shader_parameter("carry_reel_up", 0.0)
				_tool_sprite.basis = Basis.IDENTITY
				_tool_sprite.flip_h = sickle_flip
				_tool_sprite.offset = Vector2(-(512.0 - axe_grip_x) if sickle_flip else -axe_grip_x, -axe_grip_y)
				_tool_sprite.position = Vector3(hfist_x, hfist_y, 0.0) + cam_view_local * tool_z
				_tool_sprite.rotation_degrees = Vector3(hrot_x, hrot_y, hrot_z)
				_tool_sprite.scale = Vector3.ONE * axe_scale

				if show_fg and _east_fist_sprite != null and _preset_id == "hero-male-1":
					var eff_hfg := fg_path.replace("wayfarer_m1_", "wayfarer_m1_caped_") if _using_baked_caped_sheet else fg_path
					var hfg_tex := _get_tex(eff_hfg)
					if hfg_tex == null:
						hfg_tex = _get_tex(fg_path)
					if hfg_tex != null:
						var htw := maxf(1.0, float(hfg_tex.get_width()))
						var hth := maxf(1.0, float(hfg_tex.get_height()))
						_east_fist_sprite.texture = hfg_tex
						_east_fist_sprite.region_enabled = true
						_east_fist_sprite.region_rect = Rect2(float(f_idx * CHOP_CELL_W), 0.0, float(CHOP_CELL_W), float(CHOP_CELL_H))
						_east_fist_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
						_east_fist_sprite.offset = Vector2(-float(CHOP_CELL_W) * 0.5, 0.0)
						_east_fist_sprite.flip_h = fg_flip
						_east_fist_sprite.position = cam_view_local * 0.28
						if _east_fist_mat != null:
							_east_fist_mat.set_shader_parameter("sprite_tex", hfg_tex)
							_east_fist_mat.set_shader_parameter("uv_region", Vector4(float(f_idx * CHOP_CELL_W) / htw, 0.0, float(CHOP_CELL_W) / htw, float(CHOP_CELL_H) / hth))
							_east_fist_mat.set_shader_parameter("cape_dye_enabled", 0.0)
							_east_fist_mat.set_shader_parameter("cape_emblem_enabled", 0.0)
							_east_fist_mat.set_shader_parameter("rod_enabled", 0.0)
							_east_fist_mat.set_shader_parameter("tool_blade_dye_enabled", 0.0)
							_east_fist_sprite.material_override = _east_fist_mat
						_east_fist_sprite.visible = true
				return

			# Active 4-Directional Smooth 60-FPS Right-Hand Woodcutting Chop / Mining Pickaxe / Harvesting Sickle Rig!
			# When _using_rigged_swing_arm is active, the hand-drawn teal sleeve + forearm + clenched hand + equipped custom tool
			# rotate TOGETHER around his shoulder joint at 60 FPS with 0.000px grip drift and curled fingers physically over the handle!
			if _using_rigged_swing_arm and _swing_arm_pivot != null and _swing_arm_sprite != null:
				_swing_arm_sprite.visible = true
				if _swing_arm_up_sprite != null:
					_swing_arm_up_sprite.visible = false
				var t := clampf(_chop_swing_t, 0.0, 1.0)
				var arm_px_sz := (114.0 / 362.7) * px_m
				var grip_local := Vector3((436.7 - 74.0) * arm_px_sz, ((256.0 - 103.6) - 133.3) * arm_px_sz, 0.0)
				var sh_px := Vector2(-42.0, 288.0)
				var arm_deg := 0.0
				var wrist_deg := 0.0
				var pivot_scale_x := 1.0
				var arm_z := 0.032
				var tool_z_rel := 0.012
				var show_fg_fingers := true
				var tool_flip_h := false
				var custom_base_perp := 999.0
				var plane_yaw_deg := 0.0

				# Dedicated FULL-BODIED BACK-VIEW ARM path for straight-North Woodcutting, Mining, and Harvesting!
				# Uses wayfarer_m1_swing_arm_up.png facing camera (0 deg yaw = 100% thick natural arm, NEVER paper-thin!)
				# For TWO-HANDED MINING facing North: BOTH back-view arms lift high overhead behind his head holding the pickaxe
				# centered in the TRUE NORTH-SOUTH VERTICAL CLEAVAGE PLANE (+78 deg Y yaw) so the sharp front pick prong plunges
				# STRAIGHT DOWN into the ore boulder (NEVER slapping the flat side of the pickaxe sideways!).
				if sdir == "up" and not (_is_harvesting and _harvest_bare_handed) and _swing_arm_up_sprite != null:
					_swing_arm_sprite.visible = false
					if _swing_arm_fg_sprite != null:
						_swing_arm_fg_sprite.visible = false
					_swing_arm_up_sprite.visible = true
					var arm_up_px_sz := (116.0 / 376.0) * px_m
					var fist_up_local := Vector3(-9.8 * arm_up_px_sz, 375.9 * arm_up_px_sz, 0.0)
					var fist_up_local_l := Vector3(9.8 * arm_up_px_sz, 375.9 * arm_up_px_sz, 0.0)

					if _is_mining and _swing_arm2_pivot != null and _swing_arm2_up_sprite != null:
						# TRUE TWO-HANDED NORTH-FACING OVERHEAD PICKAXE SLAM!
						# In Basis(UP, +76 deg), local +X points straight North (-Z into the ore boulder!), and +39.1 deg makes the shaft vertical (+90 deg):
						#  - Wind-up: pick_swing_n = +28 deg -> shaft at 118 deg (cocked high overhead behind his head!)
						#  - Downswing impact: pick_swing_n = -112 deg -> shaft at -22 deg (sharp front pick prong plunging STRAIGHT DOWN into the ore boulder!)
						var pick_swing_n := 0.0
						var pick_lift_y := 0.0
						var pick_reach_z := -0.105
						if t < 0.42:
							var u := ease(t / 0.42, -1.6)
							pick_swing_n = lerpf(-96.0, +26.0, u)
							pick_lift_y = lerpf(278.0, 396.0, u)
							pick_reach_z = lerpf(-0.125, -0.092, u)
						elif t < 0.56:
							# Explosive downward-forward slam: plunges sharp front pick prong straight down into the center of the ore rock!
							var u := ease((t - 0.42) / 0.14, 0.34)
							pick_swing_n = lerpf(+26.0, -108.0, u)
							pick_lift_y = lerpf(396.0, 270.0, u)
							pick_reach_z = lerpf(-0.092, -0.132, u)
						elif t < 0.74:
							# Crisp rock impact bite
							var u := ease((t - 0.56) / 0.18, 0.55)
							pick_swing_n = lerpf(-108.0, -114.0, u)
							pick_lift_y = lerpf(270.0, 264.0, u)
							pick_reach_z = -0.135
						else:
							# Smooth lift back toward overhead wind-up
							var u := ease((t - 0.74) / 0.26, -1.4)
							pick_swing_n = lerpf(-114.0, -96.0, u)
							pick_lift_y = lerpf(264.0, 278.0, u)
							pick_reach_z = lerpf(-0.135, -0.125, u)

						if _rod_mat != null:
							_rod_mat.set_shader_parameter("carry_reel_up", 0.0)
						var north_plane_b := Basis(Vector3.UP, deg_to_rad(74.0))
						_tool_sprite.flip_h = false
						_tool_sprite.offset = Vector2(-axe_grip_x, -axe_grip_y)
						_tool_sprite.position = Vector3(0.0, pick_lift_y * px_m, 0.0) + cam_view_local * pick_reach_z
						_tool_sprite.basis = north_plane_b * Basis(Vector3.BACK, deg_to_rad(39.1 + pick_swing_n)) * Basis.from_scale(Vector3.ONE * (axe_scale * 1.04))

						# Aim BOTH full-bodied back-view arms visibly from right (+34) and left (-34) shoulders up to the centered handle!
						var lower_grip_pos: Vector3 = _tool_sprite.position
						var u2_n_px := _get_exact_tool_grip_px(_tool_sprite.texture, 0.40, Vector2(215.0, 215.0))
						var upper_grip_pos: Vector3 = _tool_sprite.transform * Vector3((u2_n_px.x + _tool_sprite.offset.x) * _tool_sprite.pixel_size, (u2_n_px.y + _tool_sprite.offset.y) * _tool_sprite.pixel_size, 0.0)

						var arm_up_len := 375.9 * arm_up_px_sz
						var sh_r_n := Vector3(34.0 * px_m, 274.0 * px_m, 0.0) + cam_view_local * (-0.044)
						var vr_n := Vector2(lower_grip_pos.x - sh_r_n.x, lower_grip_pos.y - sh_r_n.y)
						var len_r := clampf(vr_n.length() / arm_up_len, 0.44, 1.04)
						var ang_r := atan2(vr_n.y, vr_n.x) - PI * 0.5
						_swing_arm_pivot.position = sh_r_n
						_swing_arm_pivot.basis = Basis(Vector3.BACK, ang_r) * Basis.from_scale(Vector3(1.0, len_r, 1.0))
						_swing_arm_pivot.visible = true

						_swing_arm2_sprite.visible = false
						if _swing_arm2_fg_sprite != null:
							_swing_arm2_fg_sprite.visible = false
						_swing_arm2_up_sprite.visible = true
						var sh_l_n := Vector3(-34.0 * px_m, 274.0 * px_m, 0.0) + cam_view_local * (-0.044)
						var vl_n := Vector2(upper_grip_pos.x - sh_l_n.x, upper_grip_pos.y - sh_l_n.y)
						var len_l := clampf(vl_n.length() / arm_up_len, 0.44, 1.06)
						var ang_l := atan2(vl_n.y, vl_n.x) - PI * 0.5
						_swing_arm2_pivot.position = sh_l_n
						_swing_arm2_pivot.basis = Basis(Vector3.BACK, ang_l) * Basis.from_scale(Vector3(1.0, len_l, 1.0))
						_swing_arm2_pivot.visible = true
						return

					var arm_tilt_z := 0.0
					var arm_len_y := 0.85
					var tool_tilt_z := 0.0
					var tool_pitch_x := 0.0
					var tool_yaw_n := -38.0
					var base_perp_n := -39.1 if is_pick_mode else -36.8
					var north_flip_h := true
					var north_arm_z := -0.048
					if _is_harvesting:
						var is_low_hn := not _harvest_is_tree
						axe_scale *= 0.90
						sh_px = Vector2(30.0, 174.0) if is_low_hn else Vector2(30.0, 276.0)
						north_arm_z = -0.046
						tool_yaw_n = -26.0
						# Unflipped sickle (north_flip_h = false): handle extends along +53.2 deg, +36.8 deg makes it vertical +90 deg,
						# and the crescent curves CCW (inward LEFT-DOWN!) so the SHARP CONCAVE INNER HOOK leads every pull-back slice!
						north_flip_h = false
						base_perp_n = 36.8
						if is_low_hn:
							# Kneeling low North harvest: reach STRAIGHT FORWARD-INWARD directly over the mushroom ahead of him
							# with the SHARP CONCAVE INNER HOOK open back toward him, then PULL STRAIGHT BACK slicing through it!
							sh_px = Vector2(26.0, 162.0)
							tool_yaw_n = -18.0
							if t < 0.42:
								var u := ease(t / 0.42, -1.5)
								arm_tilt_z = lerpf(36.0, 16.0, u)
								arm_len_y = lerpf(0.42, 0.70, u)
								tool_tilt_z = lerpf(44.0, 8.0, u)
								tool_pitch_x = lerpf(-78.0, -70.0, u)
							elif t < 0.62:
								var u := ease((t - 0.42) / 0.20, 0.36)
								arm_tilt_z = lerpf(16.0, 44.0, u)
								arm_len_y = lerpf(0.70, 0.34, u)
								tool_tilt_z = lerpf(8.0, 56.0, u)
								tool_pitch_x = lerpf(-70.0, -82.0, u)
							else:
								var u := ease((t - 0.62) / 0.38, -1.3)
								arm_tilt_z = lerpf(44.0, 36.0, u)
								arm_len_y = lerpf(0.34, 0.42, u)
								tool_tilt_z = lerpf(56.0, 44.0, u)
								tool_pitch_x = lerpf(-82.0, -78.0, u)
						else:
							# Standing fruit-tree North harvest (Sunapple / Peach Tree):
							# Reaches UP into the canopy with sharp concave inner hook open toward the fruit/hero,
							# then pulls DOWN-INWARD (CCW) slicing cleanly with the sharp inner hook!
							if t < 0.42:
								var u := ease(t / 0.42, -1.5)
								arm_tilt_z = lerpf(20.0, -4.0, u)
								arm_len_y = lerpf(0.62, 0.96, u)
								tool_tilt_z = lerpf(34.0, -14.0, u)
								tool_pitch_x = lerpf(-48.0, -12.0, u)
							elif t < 0.62:
								var u := ease((t - 0.42) / 0.20, 0.36)
								arm_tilt_z = lerpf(-4.0, 26.0, u)
								arm_len_y = lerpf(0.96, 0.56, u)
								tool_tilt_z = lerpf(-14.0, 44.0, u)
								tool_pitch_x = lerpf(-12.0, -56.0, u)
							else:
								var u := ease((t - 0.62) / 0.38, -1.3)
								arm_tilt_z = lerpf(26.0, 20.0, u)
								arm_len_y = lerpf(0.56, 0.62, u)
								tool_tilt_z = lerpf(44.0, 34.0, u)
								tool_pitch_x = lerpf(-56.0, -48.0, u)
					else:
						# Straight-North Woodcutting Axe & Mining Pickaxe:
						# Raises full-bodied back-view arm boldly UP above right shoulder (axe poll facing camera),
						# then drives FORWARD-DOWNWARD & gently INWARD straight into the CENTER of the tree trunk / ore boulder!
						sh_px = Vector2(30.0, 276.0)
						north_arm_z = -0.048
						var pick_extra := 12.0 if is_pick_mode else 0.0
						if t < 0.42:
							var u := ease(t / 0.42, -1.6)
							arm_tilt_z = lerpf(12.0, -4.0, u)
							arm_len_y = lerpf(0.58, 1.00, u)
							tool_tilt_z = lerpf(14.0, -4.0, u)
							tool_pitch_x = lerpf(-56.0 - pick_extra, 12.0, u)
						elif t < 0.56:
							var u := ease((t - 0.42) / 0.14, 0.35)
							arm_tilt_z = lerpf(-4.0, 14.0, u)
							arm_len_y = lerpf(1.00, 0.56, u)
							tool_tilt_z = lerpf(-4.0, 14.0, u)
							tool_pitch_x = lerpf(12.0, -60.0 - pick_extra, u)
						elif t < 0.74:
							var u := ease((t - 0.56) / 0.18, 0.55)
							arm_tilt_z = lerpf(14.0, 16.0, u)
							arm_len_y = lerpf(0.56, 0.52, u)
							tool_tilt_z = lerpf(14.0, 18.0, u)
							tool_pitch_x = lerpf(-60.0 - pick_extra, -66.0 - pick_extra, u)
						else:
							var u := ease((t - 0.74) / 0.26, -1.4)
							arm_tilt_z = lerpf(16.0, 12.0, u)
							arm_len_y = lerpf(0.52, 0.58, u)
							tool_tilt_z = lerpf(18.0, 14.0, u)
							tool_pitch_x = lerpf(-66.0 - pick_extra, -56.0 - pick_extra, u)

					_swing_arm_pivot.position = Vector3(sh_px.x * px_m, sh_px.y * px_m, 0.0) + cam_view_local * north_arm_z
					_swing_arm_pivot.basis = Basis(Vector3.BACK, deg_to_rad(arm_tilt_z)) * Basis.from_scale(Vector3(1.0, arm_len_y, 1.0))
					_swing_arm_pivot.visible = true

					if _rod_mat != null:
						_rod_mat.set_shader_parameter("carry_reel_up", 0.0)
					_tool_sprite.flip_h = north_flip_h
					_tool_sprite.offset = Vector2(-(512.0 - axe_grip_x) if north_flip_h else -axe_grip_x, -axe_grip_y)
					var tool_z_off_n := -0.28 if (_is_harvesting and not _harvest_is_tree) else -0.028
					_tool_sprite.position = _swing_arm_pivot.transform * fist_up_local + cam_view_local * tool_z_off_n
					_tool_sprite.basis = Basis(Vector3.RIGHT, deg_to_rad(tool_pitch_x)) * Basis(Vector3.UP, deg_to_rad(tool_yaw_n)) * Basis(Vector3.BACK, deg_to_rad(base_perp_n + tool_tilt_z)) * Basis.from_scale(Vector3(axe_scale * 0.98, axe_scale * 0.98, axe_scale * 0.98))
					return

				if _is_harvesting and _harvest_bare_handed:
					# Bare-handed Fallen Log foraging: NO sickle shown! Kneels/crouches bare-handed, reaches LOW underneath the log,
					# and heaves UPWARD to tip and roll the hollow log over!
					_tool_sprite.visible = false
					if _rod_vfx_root != null:
						_rod_vfx_root.visible = false
					show_fg_fingers = false
					if sdir == "up":
						var log_up_sh := [Vector2(30.0, 224.0), Vector2(36.0, 214.0), Vector2(36.0, 214.0), Vector2(30.0, 224.0)]
						sh_px = log_up_sh[f_idx]
						arm_z = -0.055
						if t < 0.36:
							var u := ease(t / 0.36, -1.4)
							arm_deg = lerpf(-26.0, -58.0, u)
							pivot_scale_x = lerpf(0.76, 0.88, u)
						elif t < 0.62:
							var u := ease((t - 0.36) / 0.26, 0.42)
							arm_deg = lerpf(-58.0, +16.0, u)
							pivot_scale_x = lerpf(0.88, 0.72, u)
						else:
							var u := ease((t - 0.62) / 0.38, -1.3)
							arm_deg = lerpf(+16.0, -26.0, u)
							pivot_scale_x = lerpf(0.72, 0.76, u)
					elif sdir == "down":
						var log_dn_sh := [Vector2(-46.0, 218.0), Vector2(-50.0, 188.0), Vector2(-50.0, 188.0), Vector2(-46.0, 218.0)]
						sh_px = log_dn_sh[f_idx]
						arm_z = 0.038
						if t < 0.36:
							# Reach low underneath the fallen log
							var u := ease(t / 0.36, -1.4)
							arm_deg = lerpf(-48.0, -76.0, u)
							pivot_scale_x = 0.88
						elif t < 0.62:
							# Heave upward to lift & tip the log over!
							var u := ease((t - 0.36) / 0.26, 0.42)
							arm_deg = lerpf(-76.0, -6.0, u)
							pivot_scale_x = 0.94
						else:
							var u := ease((t - 0.62) / 0.38, -1.3)
							arm_deg = lerpf(-6.0, -48.0, u)
							pivot_scale_x = 0.88
					else:
						sh_px = Vector2(42.0 if chop_left else -42.0, 260.0)
						var dir_l := -1.0 if chop_left else 1.0
						arm_z = 0.034
						if t < 0.36:
							# Reach down underneath the fallen log
							var u := ease(t / 0.36, -1.4)
							arm_deg = lerpf(-38.0, -70.0, u)
							pivot_scale_x = dir_l * 0.92
						elif t < 0.62:
							# Heave upward to lift & roll the log over!
							var u := ease((t - 0.36) / 0.26, 0.42)
							arm_deg = lerpf(-70.0, +10.0, u)
							pivot_scale_x = dir_l * 0.98
						else:
							var u := ease((t - 0.62) / 0.38, -1.3)
							arm_deg = lerpf(+10.0, -38.0, u)
							pivot_scale_x = dir_l * 0.92
					var eff_log_rot := (-arm_deg if (pivot_scale_x < 0.0 and sdir != "up") else arm_deg)
					_swing_arm_pivot.position = Vector3(sh_px.x * px_m, sh_px.y * px_m, 0.0) + cam_view_local * arm_z
					_swing_arm_pivot.basis = Basis(Vector3.BACK, deg_to_rad(eff_log_rot)) * Basis.from_scale(Vector3(pivot_scale_x, 1.0, 1.0))
					_swing_arm_pivot.visible = true
					if _swing_arm_fg_sprite != null:
						_swing_arm_fg_sprite.visible = false
					return
				elif _is_harvesting:
					# Curved Harvesting Sickle: sharp CONCAVE INNER HOOK leads every reaping pull-slice (never the blunt outer back!)
					# Kneeling ground/bush harvest uses crouched/kneeling armless bodies; orchard/tree harvest uses standing armless bodies!
					var is_low_h := not _harvest_is_tree
					axe_scale *= 0.96
					if sdir == "up":
						# Facing NORTH (pure straight-North kneeling/standing back view):
						# Yaws swing plane +66 deg around Y so the sickle reaches STRAIGHT FORWARD into -Z directly into the mushroom/berry patch
						# right ahead of him (staying strictly BEHIND his head/body at arm_z = -0.095, NEVER reaching off East into empty grass!).
						var h_up_sh := [Vector2(20.0, 224.0), Vector2(20.0, 220.0), Vector2(20.0, 218.0), Vector2(20.0, 224.0)] if is_low_h else [Vector2(24.0, 282.0), Vector2(24.0, 284.0), Vector2(24.0, 284.0), Vector2(24.0, 282.0)]
						sh_px = h_up_sh[f_idx]
						plane_yaw_deg = 66.0
						pivot_scale_x = 0.94
						arm_z = -0.095
						tool_z_rel = 0.012
						show_fg_fingers = true
						tool_flip_h = true
						custom_base_perp = -114.0
						var reach_n := -10.0 if is_low_h else +38.0
						var pull_n := -58.0 if is_low_h else -28.0
						var rest_n := -46.0 if is_low_h else -20.0
						if t < 0.42:
							var u := ease(t / 0.42, -1.5)
							arm_deg = lerpf(rest_n, reach_n, u)
							wrist_deg = lerpf(-14.0, +10.0, u)
						elif t < 0.62:
							var u := ease((t - 0.42) / 0.20, 0.36)
							arm_deg = lerpf(reach_n, pull_n, u)
							wrist_deg = lerpf(+10.0, -24.0, u)
						else:
							var u := ease((t - 0.62) / 0.38, -1.3)
							arm_deg = lerpf(pull_n, rest_n, u)
							wrist_deg = lerpf(-24.0, -14.0, u)
					elif sdir == "down":
						# Facing SOUTH (front view): full kneeling crouch on both knees (low harvest) or standing (tree),
						# reaching forward across the berries and sweeping cleanly DOWN-AND-BACK with the sharp inner concave hook!
						var h_dn_sh := [Vector2(-46.0, 218.0), Vector2(-50.0, 188.0), Vector2(-50.0, 188.0), Vector2(-46.0, 218.0)] if is_low_h else [Vector2(-42.0, 290.0), Vector2(-42.0, 290.0), Vector2(-42.0, 290.0), Vector2(-42.0, 290.0)]
						sh_px = h_dn_sh[f_idx]
						arm_z = 0.038
						tool_z_rel = 0.012
						show_fg_fingers = true
						tool_flip_h = true
						custom_base_perp = -114.0 # Handle forward along forearm, crescent arching UP-OUT, sharp inner concave hook slicing DOWN-AND-BACK!
						var reach_a := -10.0 if is_low_h else +36.0
						var pull_a := -64.0 if is_low_h else -42.0
						var rest_a := -54.0 if is_low_h else -30.0
						if t < 0.42:
							var u := ease(t / 0.42, -1.5)
							arm_deg = lerpf(rest_a, reach_a, u)
							wrist_deg = lerpf(-14.0, +10.0, u)
							pivot_scale_x = 0.92 - 0.08 * sin(u * PI)
						elif t < 0.62:
							var u := ease((t - 0.42) / 0.20, 0.36)
							arm_deg = lerpf(reach_a, pull_a, u)
							wrist_deg = lerpf(+10.0, -20.0, u)
							pivot_scale_x = 0.94
						else:
							var u := ease((t - 0.62) / 0.38, -1.3)
							arm_deg = lerpf(pull_a, rest_a, u)
							wrist_deg = lerpf(-20.0, -14.0, u)
							pivot_scale_x = 0.92
					else:
						# Facing EAST or WEST: crouched forward lean (low harvest) or standing reach-up (fruit trees)!
						# Extends smoothly forward over the bush/branch, then sweeps cleanly DOWN-AND-BACK with the sharp inner hook!
						var h_sx := (-6.0 if (not is_low_h and f_idx == 2) else -42.0)
						sh_px = Vector2(-h_sx if chop_left else h_sx, 260.0 if is_low_h else 288.0)
						var dir_s := -1.0 if chop_left else 1.0
						arm_z = 0.034
						tool_z_rel = 0.012
						show_fg_fingers = true
						tool_flip_h = true
						custom_base_perp = -114.0
						var reach_a := -4.0 if is_low_h else +46.0
						var pull_a := -62.0 if is_low_h else -34.0
						var rest_a := -50.0 if is_low_h else -24.0
						if t < 0.42:
							var u := ease(t / 0.42, -1.5)
							arm_deg = lerpf(rest_a, reach_a, u)
							wrist_deg = lerpf(-18.0, +10.0, u)
							pivot_scale_x = dir_s * (0.96 - 0.08 * sin(u * PI))
						elif t < 0.62:
							var u := ease((t - 0.42) / 0.20, 0.36)
							arm_deg = lerpf(reach_a, pull_a, u)
							wrist_deg = lerpf(+10.0, -28.0, u)
							pivot_scale_x = dir_s * 0.98
						else:
							var u := ease((t - 0.62) / 0.38, -1.3)
							arm_deg = lerpf(pull_a, rest_a, u)
							wrist_deg = lerpf(-28.0, -18.0, u)
							pivot_scale_x = dir_s * 0.96
				elif sdir == "up":
					# Facing NORTH (pure straight-North back view facing face-on at the tree/ore):
					# Yaws the swing plane +74 deg around Y (cos=0.276 tight beside right shoulder, -sin=-0.961 straight forward into -Z!)
					# with arm_z = -0.105 strictly BEHIND his head/cape so you see the BACK END / edge profile of the axe raising straight UP
					# and slamming straight DOWN into the tree trunk / ore boulder — NEVER touching his hair and NEVER chopping East!
					var north_sh := [Vector2(22.0, 282.0), Vector2(22.0, 284.0), Vector2(22.0, 284.0), Vector2(22.0, 282.0)]
					sh_px = north_sh[f_idx]
					plane_yaw_deg = 74.0
					pivot_scale_x = 1.0
					arm_z = -0.105
					tool_z_rel = 0.012
					show_fg_fingers = true
					tool_flip_h = false
					var mine_drop_n := -12.0 if is_pick_mode else 0.0
					if t < 0.42:
						# Raise axe/pickaxe cleanly STRAIGHT UP above right shoulder (back end facing camera, blade aimed straight at tree!)
						var u := ease(t / 0.42, -1.6)
						arm_deg = lerpf(-24.0 + mine_drop_n, +76.0, u)
						wrist_deg = lerpf(-12.0, +6.0, u)
					elif t < 0.56:
						# Slam straight DOWN-FORWARD (-Z) into the tree trunk / ore boulder ahead of him!
						var u := ease((t - 0.42) / 0.14, 0.35)
						arm_deg = lerpf(+76.0, -26.0 + mine_drop_n, u)
						wrist_deg = lerpf(+6.0, -22.0 if is_pick_mode else -18.0, u)
					elif t < 0.74:
						# Crisp impact bite into bark/rock
						var u := ease((t - 0.56) / 0.18, 0.55)
						arm_deg = lerpf(-26.0 + mine_drop_n, -34.0 + mine_drop_n, u)
						wrist_deg = lerpf(-22.0 if is_pick_mode else -18.0, -14.0, u)
					else:
						# Smooth pullback ready to raise again
						var u := ease((t - 0.74) / 0.26, -1.4)
						arm_deg = lerpf(-34.0 + mine_drop_n, -24.0 + mine_drop_n, u)
						wrist_deg = lerpf(-14.0, -12.0, u)
				elif sdir == "down":
					# Facing SOUTH (front view): TRUE 3D forward-toward-target overhead chop / 2H pickaxe slam!
					# For 2H Mining, gentle -28 deg yaw & clean +60 deg overhead peak keep BOTH arms naturally extended (zero collar pinch!)
					sh_px = Vector2(-44.0 if _is_mining else -50.0, 290.0)
					plane_yaw_deg = -28.0 if _is_mining else -58.0
					pivot_scale_x = 1.0
					arm_z = 0.036
					tool_z_rel = 0.012
					show_fg_fingers = true
					axe_scale *= 0.96
					var mine_drop_s := -12.0 if is_pick_mode else 0.0
					var peak_s := 56.0 if _is_mining else 84.0
					var peak_w_s := -24.0 if _is_mining else 8.0
					if t < 0.42:
						# Lift cleanly overhead where both hands naturally grip the pickaxe handle!
						var u := ease(t / 0.42, -1.6)
						arm_deg = lerpf(-50.0 + mine_drop_s, peak_s, u)
						wrist_deg = lerpf(-14.0, peak_w_s, u)
					elif t < 0.56:
						# Explosive downward-forward slam straight into center-front target!
						var u := ease((t - 0.42) / 0.14, 0.35)
						arm_deg = lerpf(peak_s, -52.0 + mine_drop_s, u)
						wrist_deg = lerpf(peak_w_s, -24.0 if is_pick_mode else -20.0, u)
					elif t < 0.74:
						# Crisp impact bite
						var u := ease((t - 0.56) / 0.18, 0.55)
						arm_deg = lerpf(-52.0 + mine_drop_s, -62.0 + mine_drop_s, u)
						wrist_deg = lerpf(-24.0 if is_pick_mode else -20.0, -16.0, u)
					else:
						var u := ease((t - 0.74) / 0.26, -1.4)
						arm_deg = lerpf(-62.0 + mine_drop_s, -50.0 + mine_drop_s, u)
						wrist_deg = lerpf(-16.0, -14.0, u)
				else:
					# Facing EAST or WEST: crisp back-and-forth overhead chop / 2H pickaxe slam!
					var sx_raw := (-42.0 if _is_mining else (-6.0 if f_idx == 2 else -42.0))
					sh_px = Vector2(-sx_raw if chop_left else sx_raw, 288.0)
					var dir_sign := -1.0 if chop_left else 1.0
					arm_z = 0.032
					tool_z_rel = 0.012
					show_fg_fingers = true
					var mine_drop_e := -14.0 if is_pick_mode else 0.0
					if t < 0.42:
						var u := ease(t / 0.42, -1.6)
						arm_deg = lerpf(-26.0 + mine_drop_e, +80.0, u)
						wrist_deg = lerpf(-12.0, +10.0, u)
						pivot_scale_x = dir_sign * (1.0 - 0.12 * sin(u * PI))
					elif t < 0.56:
						var u := ease((t - 0.42) / 0.14, 0.35)
						arm_deg = lerpf(+80.0, -24.0 + mine_drop_e, u)
						wrist_deg = lerpf(+10.0, -26.0 if is_pick_mode else -20.0, u)
						pivot_scale_x = dir_sign
					elif t < 0.74:
						var u := ease((t - 0.56) / 0.18, 0.55)
						arm_deg = lerpf(-24.0 + mine_drop_e, -34.0 + mine_drop_e, u)
						wrist_deg = lerpf(-26.0 if is_pick_mode else -20.0, -18.0 if is_pick_mode else -16.0, u)
						pivot_scale_x = dir_sign
					else:
						var u := ease((t - 0.74) / 0.26, -1.4)
						arm_deg = lerpf(-34.0 + mine_drop_e, -26.0 + mine_drop_e, u)
						wrist_deg = lerpf(-18.0 if is_pick_mode else -16.0, -12.0, u)
						pivot_scale_x = dir_sign

				var eff_arm_rot_deg := (-arm_deg if (pivot_scale_x < 0.0 and sdir != "up") else arm_deg)
				var plane_basis := Basis(Vector3.UP, deg_to_rad(plane_yaw_deg))
				_swing_arm_pivot.position = Vector3(sh_px.x * px_m, sh_px.y * px_m, 0.0) + cam_view_local * arm_z
				_swing_arm_pivot.basis = plane_basis * Basis(Vector3.BACK, deg_to_rad(eff_arm_rot_deg)) * Basis.from_scale(Vector3(pivot_scale_x, 1.0, 1.0))
				_swing_arm_pivot.visible = true
				if _swing_arm_fg_sprite != null:
					_swing_arm_fg_sprite.visible = show_fg_fingers
					_swing_arm_fg_sprite.position = Vector3(0.0, 0.0, 0.024)

				# Weld equipped custom axe/pickaxe/sickle directly into the clenched hand with 0.000px drift and zero shear!
				if _rod_mat != null:
					_rod_mat.set_shader_parameter("carry_reel_up", 0.0)
				_tool_sprite.flip_h = tool_flip_h
				_tool_sprite.offset = Vector2(-(512.0 - axe_grip_x) if tool_flip_h else -axe_grip_x, -axe_grip_y)
				var base_perp := custom_base_perp if custom_base_perp < 500.0 else ((-39.1 if is_pick_mode else -36.8) if tool_flip_h else (39.1 if is_pick_mode else 36.8))
				var tool_sign := -1.0 if pivot_scale_x < 0.0 else 1.0
				var total_tool_deg := eff_arm_rot_deg + tool_sign * (base_perp + wrist_deg)
				_tool_sprite.position = _swing_arm_pivot.transform * (grip_local + Vector3(0.0, 0.0, tool_z_rel))
				_tool_sprite.basis = plane_basis * Basis(Vector3.BACK, deg_to_rad(total_tool_deg)) * Basis.from_scale(Vector3(axe_scale * 0.98 * tool_sign, axe_scale * 0.98, axe_scale * 0.98))

				# TWO-HANDED PICKAXE LEAD ARM (East / West / South):
				# Mathematically welds his left fist onto the UPPER pickaxe handle (42% up the shaft) with 0.000px drift
				# throughout the entire overhead wind-up, explosive downswing, and rock impact!
				if _is_mining and _swing_arm2_pivot != null and _swing_arm2_sprite != null:
					_swing_arm2_sprite.visible = true
					if _swing_arm2_up_sprite != null:
						_swing_arm2_up_sprite.visible = false
					var u2_px := _get_exact_tool_grip_px(_tool_sprite.texture, 0.42, Vector2(215.0, 215.0))
					var u2_lx: float = ((512.0 - u2_px.x) if _tool_sprite.flip_h else u2_px.x) + _tool_sprite.offset.x
					var u2_ly: float = u2_px.y + _tool_sprite.offset.y
					var grip2_pos: Vector3 = _tool_sprite.transform * Vector3(u2_lx * _tool_sprite.pixel_size, u2_ly * _tool_sprite.pixel_size, 0.0)
					var arm_len_base: float = 362.7 * arm_px_sz
					var fist_y_off: float = ((256.0 - 103.6) - 133.3) * arm_px_sz

					if sdir == "down":
						# Facing South: left arm reaches smoothly INWARD-FORWARD from screen-right shoulder (+46, 290) to upper pickaxe grip!
						var sh2_s := Vector3(46.0 * px_m, 290.0 * px_m, 0.0) + cam_view_local * 0.030
						var v3 := grip2_pos - sh2_s
						var dist3 := maxf(0.14, v3.length())
						var reach_s := clampf(dist3 / arm_len_base, 0.52, 1.16)
						var x_dir := v3 / dist3
						# Mirror arm horizontally (-X along reach toward left) so thumb sits naturally on top!
						var z_dir := Vector3(0.0, 0.0, 1.0)
						var y_dir := z_dir.cross(-x_dir)
						if y_dir.length_squared() < 0.001:
							y_dir = Vector3.UP
						else:
							y_dir = y_dir.normalized()
						z_dir = (-x_dir).cross(y_dir).normalized()
						# Compensate subtle fist_y_off perpendicular to arm axis so fist centers dead-on grip2_pos
						var corr_pos := sh2_s - y_dir * fist_y_off * 0.65
						_swing_arm2_pivot.position = corr_pos
						_swing_arm2_pivot.basis = Basis((-x_dir) * (-reach_s), y_dir, z_dir)
						_swing_arm2_pivot.visible = true
						if _swing_arm2_fg_sprite != null:
							_swing_arm2_fg_sprite.visible = true
							_swing_arm2_fg_sprite.position = Vector3(0.0, 0.0, 0.042)
					else:
						# Facing East or West: far (left) arm emerges cleanly from far shoulder behind chest/vest (-0.024 Z)
						# and grips the upper pickaxe handle with curled fingers wrapping right over the front of the shaft!
						var sh2_x := -26.0 if chop_left else 26.0
						var sh2_e := Vector3(sh2_x * px_m, 286.0 * px_m, 0.0) + cam_view_local * (-0.024)
						var d2 := Vector2(grip2_pos.x - sh2_e.x, grip2_pos.y - sh2_e.y)
						var dist2 := maxf(0.14, d2.length())
						var reach2 := clampf(dist2 / arm_len_base, 0.56, 1.18)
						var f_corr := atan2(fist_y_off, dist2)
						var ang2: float = (atan2(d2.y, d2.x) - PI + f_corr) if chop_left else (atan2(d2.y, d2.x) - f_corr)
						var sx2 := -reach2 if chop_left else reach2
						_swing_arm2_pivot.position = sh2_e
						_swing_arm2_pivot.basis = Basis(Vector3.BACK, ang2) * Basis.from_scale(Vector3(sx2, 1.0, 1.0))
						_swing_arm2_pivot.visible = true
						if _swing_arm2_fg_sprite != null:
							_swing_arm2_fg_sprite.visible = true
							# Offset curled fingers strictly forward of _tool_sprite so they visibly wrap around the upper handle!
							_swing_arm2_fg_sprite.position = Vector3(0.0, 0.0, 0.074)
				return

			axe_scale *= 0.98
			var swing_deg := -30.0
			var yaw_deg := 0.0
			var use_3d_plane := false
			var rot_x := 0.0
			var rot_y := 0.0
			var rot_z := -14.0
			var tool_flip := chop_left
			var fist_x := 0.0
			var fist_y := 0.0
			var chop_z := 0.024
			var c_fg_path := TEX_CHOP_RIGHT_FG
			var c_fg_flip := chop_left
			var c_show_fg := true

			if sdir == "up":
				# Facing NORTH (back view): true back-right overhead wind-up -> downward-forward-left cleave straight into the tree trunk!
				# Axe sits strictly behind hero's head/cape along view ray (chop_z = -0.065) so back-of-hand & hair naturally occlude it.
				var cup: Vector2 = CAPED_CHOP_UP_FIST_PX[f_idx] if _using_baked_caped_sheet else CHOP_UP_FIST_PX[f_idx]
				fist_x = cup.x * px_m
				fist_y = cup.y * px_m
				tool_flip = false
				use_3d_plane = true
				var is_ntree_sickle := (_is_harvesting and _harvest_is_tree)
				yaw_deg = 24.0 if is_ntree_sickle else 135.0
				chop_z = 0.014 if is_ntree_sickle else -0.065
				c_fg_path = TEX_CHOP_UP_FG
				c_fg_flip = false
				c_show_fg = is_ntree_sickle
				if is_ntree_sickle:
					axe_scale *= 0.80
					if f_idx == 0:
						var u0 := clampf(_chop_swing_t / 0.14, 0.0, 1.0)
						swing_deg = lerpf(-18.0, -10.0, u0)
					elif f_idx == 1:
						var u1 := clampf((_chop_swing_t - 0.14) / 0.31, 0.0, 1.0)
						swing_deg = lerpf(4.0, 22.0, ease(u1, 0.60))
					elif f_idx == 2:
						var u2 := clampf((_chop_swing_t - 0.45) / 0.25, 0.0, 1.0)
						swing_deg = lerpf(-14.0, -48.0, ease(clampf(u2 * 2.2, 0.0, 1.0), 0.35))
					else:
						var u3 := clampf((_chop_swing_t - 0.70) / 0.30, 0.0, 1.0)
						swing_deg = lerpf(-38.0, -18.0, u3)
				else:
					# Exact shaft angle A in the forward-left tree plane (0 deg = horizontal straight into trunk, +155 deg = cocked far back-right behind shoulder, -24 deg = downward bite into trunk!)
					# Since Basis(BACK, 40 + swing_deg) adds to texture's +53.2 deg base (= 93.2 deg + swing_deg), swing_deg = A - 93.2!
					if f_idx == 0:
						var u0 := clampf(_chop_swing_t / 0.14, 0.0, 1.0)
						swing_deg = lerpf(16.0, 30.0, u0) - 93.2
					elif f_idx == 1:
						var u1 := clampf((_chop_swing_t - 0.14) / 0.31, 0.0, 1.0)
						var eu1 := ease(u1, 0.60)
						swing_deg = lerpf(126.0, 158.0, eu1) - 93.2
					elif f_idx == 2:
						var u2 := clampf((_chop_swing_t - 0.45) / 0.25, 0.0, 1.0)
						var snap := ease(clampf(u2 * 2.2, 0.0, 1.0), 0.35)
						swing_deg = lerpf(36.0, -24.0, snap) - 93.2
					else:
						var u3 := clampf((_chop_swing_t - 0.70) / 0.30, 0.0, 1.0)
						swing_deg = lerpf(-30.0, -10.0, u3) - 93.2
			elif sdir == "down":
				# Facing SOUTH (front view): crisp lower-handle grip + real back-shoulder wind-up + clean downward strike!
				var cdn: Vector2 = CAPED_CHOP_DOWN_FIST_PX[f_idx] if _using_baked_caped_sheet else CHOP_DOWN_FIST_PX[f_idx]
				fist_x = cdn.x * px_m
				fist_y = cdn.y * px_m
				axe_scale *= 0.92
				tool_flip = false
				use_3d_plane = true
				yaw_deg = -22.0
				chop_z = 0.056
				c_fg_path = TEX_CHOP_DOWN_FG
				c_fg_flip = false
				c_show_fg = true
				if f_idx == 0:
					var u0 := clampf(_chop_swing_t / 0.14, 0.0, 1.0)
					swing_deg = lerpf(-22.0, -10.0, u0)
				elif f_idx == 1:
					var u1 := clampf((_chop_swing_t - 0.14) / 0.31, 0.0, 1.0)
					var eu1 := ease(u1, 0.60)
					swing_deg = lerpf(30.0, 56.0, eu1)
				elif f_idx == 2:
					var u2 := clampf((_chop_swing_t - 0.45) / 0.25, 0.0, 1.0)
					var snap := ease(clampf(u2 * 2.2, 0.0, 1.0), 0.35)
					swing_deg = lerpf(-34.0, -68.0, snap)
				else:
					var u3 := clampf((_chop_swing_t - 0.70) / 0.30, 0.0, 1.0)
					swing_deg = lerpf(-60.0, -30.0, u3)
			else:
				# Facing EAST or WEST: real lumberjack back-over-shoulder wind-up (136..166 deg, perpendicular across vertical forearm!)
				# followed by a massive 145-degree downward cleave straight into the tree trunk!
				var fpx: Vector2 = CAPED_CHOP_FIST_PX[f_idx] if _using_baked_caped_sheet else CHOP_FIST_PX[f_idx]
				fist_x = (-fpx.x if chop_left else fpx.x) * px_m
				fist_y = fpx.y * px_m
				var sickle_tree_offset := 0.0
				if _is_harvesting and _harvest_is_tree:
					tool_flip = not chop_left
					sickle_tree_offset = -71.3
				if f_idx == 0:
					var u0 := clampf(_chop_swing_t / 0.14, 0.0, 1.0)
					rot_z = lerpf(-20.0, 4.0, u0) + sickle_tree_offset
					rot_y = 0.0
				elif f_idx == 1:
					# True lumberjack wind-up: axe cocks BACK behind head/shoulder (+136..+166 deg shaft, perpendicular across vertical forearm — NEVER vertical like a torch!)
					var u1 := clampf((_chop_swing_t - 0.14) / 0.31, 0.0, 1.0)
					var eu1 := ease(u1, 0.60)
					rot_z = lerpf(82.0, 112.0, eu1) + sickle_tree_offset
					rot_y = 0.0
					rot_x = 0.0
				elif f_idx == 2:
					# Impact cleave: explosive downward-forward bite (+58 -> +24 deg shaft) straight into trunk, pommel cleanly below wrist!
					var u2 := clampf((_chop_swing_t - 0.45) / 0.25, 0.0, 1.0)
					var snap := ease(clampf(u2 * 2.1, 0.0, 1.0), 0.35)
					rot_z = lerpf(8.0, -28.0, snap) + sickle_tree_offset
					rot_y = 0.0
					rot_x = 0.0
				else:
					# Low follow-through: clean downward finish
					var u3 := clampf((_chop_swing_t - 0.70) / 0.30, 0.0, 1.0)
					rot_z = lerpf(-40.0, -56.0, u3) + sickle_tree_offset
					rot_y = 0.0
					rot_x = 0.0
				if chop_left:
					rot_z = -rot_z
					rot_y = -rot_y

			if _preset_id != "hero-male-1":
				# Anchor axe/pickaxe/tree-sickle grip near non-M1 hero's standing right hand so it never floats detached
				var nm_x := 36.0 if sdir == "right" else (-36.0 if sdir == "left" else (28.0 if sdir == "up" else -28.0))
				var nm_y := 184.0 if sdir == "up" else 176.0
				fist_x = nm_x * px_m
				fist_y = nm_y * px_m

			if _rod_mat != null:
				_rod_mat.set_shader_parameter("carry_reel_up", 0.0)
			_tool_sprite.flip_h = tool_flip
			_tool_sprite.offset = Vector2(-(512.0 - axe_grip_x) if tool_flip else -axe_grip_x, -axe_grip_y)
			_tool_sprite.position = Vector3(fist_x, fist_y, 0.0) + cam_view_local * chop_z
			if use_3d_plane:
				var plane_b := Basis(Vector3.UP, deg_to_rad(yaw_deg)) * Basis(Vector3.BACK, deg_to_rad(40.0 + swing_deg))
				_tool_sprite.basis = plane_b * Basis.from_scale(Vector3.ONE * axe_scale)
			else:
				_tool_sprite.basis = Basis.IDENTITY
				_tool_sprite.rotation_degrees = Vector3(rot_x, rot_y, rot_z)
				_tool_sprite.scale = Vector3.ONE * axe_scale

			# Wrap the hero's exact caped/non-caped curled right fingers 100% OVER the axe/pickaxe handle (0.0px drift!)
			if c_show_fg and _east_fist_sprite != null and _preset_id == "hero-male-1":
				var eff_cfg := c_fg_path.replace("wayfarer_m1_", "wayfarer_m1_caped_") if _using_baked_caped_sheet else c_fg_path
				var fg_tex := _get_tex(eff_cfg)
				if fg_tex == null:
					fg_tex = _get_tex(c_fg_path)
				if fg_tex != null:
					var ctw := maxf(1.0, float(fg_tex.get_width()))
					var cth := maxf(1.0, float(fg_tex.get_height()))
					_east_fist_sprite.texture = fg_tex
					_east_fist_sprite.region_enabled = true
					_east_fist_sprite.region_rect = Rect2(float(f_idx * CHOP_CELL_W), 0.0, float(CHOP_CELL_W), float(CHOP_CELL_H))
					_east_fist_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
					_east_fist_sprite.offset = Vector2(-float(CHOP_CELL_W) * 0.5, 0.0)
					_east_fist_sprite.flip_h = c_fg_flip
					_east_fist_sprite.position = cam_view_local * 0.28
					if _east_fist_mat != null:
						_east_fist_mat.set_shader_parameter("sprite_tex", fg_tex)
						_east_fist_mat.set_shader_parameter("uv_region", Vector4(float(f_idx * CHOP_CELL_W) / ctw, 0.0, float(CHOP_CELL_W) / ctw, float(CHOP_CELL_H) / cth))
						_east_fist_mat.set_shader_parameter("cape_dye_enabled", 0.0)
						_east_fist_mat.set_shader_parameter("cape_emblem_enabled", 0.0)
						_east_fist_mat.set_shader_parameter("rod_enabled", 0.0)
						_east_fist_mat.set_shader_parameter("tool_blade_dye_enabled", 0.0)
						_east_fist_sprite.material_override = _east_fist_mat
					_east_fist_sprite.visible = true
			return

		# 8-Direction True-3D Backpack-Mounted Axe Carry:
		# Axe is strapped FLAT across the hero's backpack (handle butt lower-left hip -> axe head upper-right shoulder,
		# cutting edge pointing hero-right, back/poll pointing hero-left) and rotates consistently in true 3D around Y
		# as the hero turns 360 deg:
		#   - North & South: exact approved flat back/front silhouettes (head at hero's right shoulder)
		#   - East (facing right): plane turns Y=-70 deg so FRONT/BLADE faces toward the player along the back of the pack
		#   - West (facing left):  plane turns Y=+70 deg so BACK of the axe & handle face toward the player along the back of the pack
		#   - Diagonals (NE/NW/SE/SW): true 3D intermediate Y-rotations keeping the axe locked to the SAME right-shoulder diagonal!
		var apos := Vector3(0.11, 1.06, -0.026)
		var arot_y := 0.0
		var arot_z := -8.0
		var ais_left := true
		var asway_mult := 0.14
		var use_mid_pivot := false
		match _dir8:
			"up":
				# North (back view — EJ-approved): flat across backpack, head over right shoulder, blade right
				apos = Vector3(-0.10, 1.06, 0.026); arot_y = 0.0; arot_z = 8.0; ais_left = false
			"up_right":
				# NE (3/4 back-right): ENTIRE axe cleanly in front of hero's back sprite (z > 0.18 prevents Z-plane slicing!)
				apos = Vector3(-0.07, 1.33, 0.19); arot_y = -36.0; arot_z = 8.0; ais_left = false; use_mid_pivot = true
			"right":
				# East (facing right): flush vertically on rear face of backpack, FRONT/BLADE facing toward player (clear of sleeve!)
				apos = Vector3(-0.240, 1.32, 0.026); arot_y = -66.0; arot_z = 18.0; ais_left = false; use_mid_pivot = true
			"down_right":
				# SE (3/4 front-right): ENTIRE axe strictly behind hero torso/arms (z = -0.23 prevents arm clipping!), head peeks left
				apos = Vector3(-0.12, 1.32, -0.23); arot_y = 36.0; arot_z = -8.0; ais_left = true; use_mid_pivot = true
			"down":
				# South (front view — EJ-approved): strictly behind hero, head peeking cleanly behind right shoulder (screen-left)
				apos = Vector3(0.11, 1.06, -0.026); arot_y = 0.0; arot_z = -8.0; ais_left = true
			"down_left":
				# SW (3/4 front-left): ENTIRE axe strictly behind hero torso/arms (z = -0.23 prevents arm clipping!), head stays at right shoulder
				apos = Vector3(0.02, 1.32, -0.23); arot_y = -40.0; arot_z = -8.0; ais_left = true; use_mid_pivot = true
			"left":
				# West (facing left): flush vertically on rear face of backpack, BACK of axe & handle facing toward player!
				apos = Vector3(0.245, 1.32, 0.014); arot_y = 66.0; arot_z = 16.0; ais_left = false; use_mid_pivot = true
			"up_left":
				# NW (3/4 back-left): ENTIRE axe cleanly in front of hero's back sprite (z > 0.18 prevents Z-plane slicing!)
				apos = Vector3(0.06, 1.33, 0.19); arot_y = 36.0; arot_z = 8.0; ais_left = false; use_mid_pivot = true

		if _rod_mat != null:
			_rod_mat.set_shader_parameter("carry_reel_up", 0.0)
		if is_bow_mode:
			if (_is_bow_aiming or _bow_release_t > 0.0) and _using_baked_bow_sheet:
				# Hand-drawn bow & taut string are painted in hero's hands — overlay the ACTUAL EQUIPPED ARROW sprite
				# cleanly from drawing fingers across the exact middle of the bow right above his bow hand while aiming!
				_tool_sprite.visible = false
				if _east_fist_sprite != null:
					_east_fist_sprite.visible = false
				if _bow_str_top != null and is_instance_valid(_bow_str_top):
					_bow_str_top.visible = false
				if _bow_str_bot != null and is_instance_valid(_bow_str_bot):
					_bow_str_bot.visible = false
				if _is_bow_aiming:
					var bspec_eq := _get_bow_aim_pose_spec()
					var bpath_eq := str(bspec_eq.get("path", TEX_BOW_RIGHT))
					var bflip_eq := bool(bspec_eq.get("flip", false))
					if BAKED_BOW_ARROW_LAYOUT.has(bpath_eq):
						_ensure_bow_nocked_arrow()
						_sync_nocked_arrow_colors()
						if _bow_arrow_sprite != null and is_instance_valid(_bow_arrow_sprite):
							var pair_eq: Array = BAKED_BOW_ARROW_LAYOUT[bpath_eq]
							var nock_eq: Vector2 = pair_eq[0]
							var tip_eq: Vector2 = pair_eq[1]
							if bflip_eq:
								nock_eq.x = -nock_eq.x
								tip_eq.x = -tip_eq.x
							var px_m_eq := WORLD_STAND_H / float(CELL_H)
							var diff_eq := tip_eq - nock_eq
							var len_m := diff_eq.length() * px_m_eq
							var ang_rad := atan2(diff_eq.y, diff_eq.x)
							var is_back_bow := (bpath_eq == TEX_BOW_UP or bpath_eq == TEX_BOW_STEEP_UP or bpath_eq == TEX_BOW_UP_RIGHT)
							# Place equipped arrow cleanly along exact nock -> tip line right over the middle of the bow!
							# On back-facing views (UP_RIGHT / UP / STEEP_UP), place strictly behind the hero's back/hood/hair (z = -0.018)
							# so his head & cape naturally occlude the near shaft while the equipped shaft & arrowhead project cleanly from the bow!
							_bow_arrow_sprite.pixel_size = maxf(0.0012, (len_m * 1.06) / 368.0)
							_bow_arrow_sprite.offset = Vector2(-8.0, -32.0)
							_bow_arrow_sprite.flip_h = false
							_bow_arrow_sprite.basis = Basis(Vector3.BACK, ang_rad)
							_bow_arrow_sprite.scale = Vector3(1.0, 1.18, 1.0)
							_bow_arrow_sprite.position = Vector3(nock_eq.x * px_m_eq, nock_eq.y * px_m_eq, -0.018 if is_back_bow else 0.022)
							_bow_arrow_sprite.visible = true
				else:
					if _bow_arrow_sprite != null and is_instance_valid(_bow_arrow_sprite):
						_bow_arrow_sprite.visible = false
				return
			var b_tex := _tool_sprite.texture
			var tw_b := float(b_tex.get_width()) if b_tex != null else 128.0
			var th_b := float(b_tex.get_height()) if b_tex != null else 128.0
			var bow_scale := (512.0 / maxf(64.0, th_b)) * 0.36
			if _active_bow_id in ["ironbark_warbow", "yew_greatbow"]:
				bow_scale *= 1.06
			elif _active_bow_id == "solara_sovereign_bow":
				bow_scale *= 1.12
			if _is_bow_aiming or _bow_release_t > 0.0:
				# TRUE 360-DEG LIVE TARGET AIMING: Hand-painted arrow resting ABOVE bow hand + live continuous bow/arrow tracking + pulled V-string!
				var bspec := _get_bow_aim_pose_spec()
				var px_m := WORLD_STAND_H / float(CELL_H)
				var gpx: Vector2 = bspec["grip_px"]
				var dpx: Vector2 = bspec["draw_px"]
				var hold_x := gpx.x * px_m
				if not _is_bow_aiming and str(bspec["id"]) in ["right", "left"]:
					hold_x += (0.025 if str(bspec["id"]) == "right" else -0.025)
				var hold_y := gpx.y * px_m
				var draw_x := dpx.x * px_m
				var draw_y := dpx.y * px_m
				var hold_z := float(bspec["z_off"])
				var bow_flip := bool(bspec["bow_flip"])
				var is_rear_view := (hold_z < 0.0)
				if not is_rear_view and not _equipped_cape_id.is_empty():
					hold_z = maxf(hold_z, 0.048)

				# Compute EXACT screen-aligned aim vector on _sprite's local XY plane pointing DEAD-STRAIGHT at _bow_aim_target!
				var shoulder_w := global_position + Vector3(0.0, 1.48, 0.0)
				var d_world := _bow_aim_target - shoulder_w
				# Keep flat ground-level horizontal shots cleanly level at chest height rather than dipping downward at close targets!
				var d_aim_y := d_world.y * 0.22
				var scr_aim := Vector2(d_world.x, d_aim_y * 0.791 - d_world.z * 0.612)
				var pose_vec := Vector2(hold_x - draw_x, hold_y - draw_y)
				var pose_dir := pose_vec.normalized() if pose_vec.length_squared() > 0.001 else Vector2(1.0 if bow_flip else -1.0, 0.0)
				var aim_dir := pose_dir
				var proj_scale := 1.0
				if scr_aim.length_squared() > 0.001:
					var d_flat_len := maxf(0.1, Vector2(d_world.x, d_world.z).length())
					proj_scale = clampf(scr_aim.length() / d_flat_len, 0.60, 1.0)
					# Compensate for _sprite's -18 deg X tilt relative to 37.7 deg camera pitch (cos(19.7 deg) = 0.941)
					aim_dir = Vector2(scr_aim.x, scr_aim.y / 0.941).normalized()
				var ang := atan2(aim_dir.y, aim_dir.x)
				var ang_deg := rad_to_deg(ang)
				var bid_now := str(bspec["id"])
				var is_cardinal_ns := (bid_now in ["down_r", "down_l", "up_r", "up_l"])
				var is_south_aim := (d_world.z >= 0.0)
				# On straight North/South shots, hold the bow 100% STRICTLY VERTICAL UPRIGHT (rot_z = 0) and turn its curved belly
				# cleanly in true 3D around Y toward the target (North = -Z away from camera, South = +Z toward camera)!
				# NEVER tilt sideways like a crossbow or crookedly across the torso!
				var raw_tilt := ang_deg if bow_flip else wrapf(ang_deg - 180.0, -180.0, 180.0)
				var base_tilt := 0.0 if is_cardinal_ns else clampf(raw_tilt, -38.0, 38.0)
				var bow_yaw_y := 0.0
				if is_cardinal_ns:
					# Right-handed Godot Y rotation: bow_flip=true (+X belly) -> -Y swings toward +Z (South), +Y swings toward -Z (North)!
					if is_south_aim:
						bow_yaw_y = -50.0 if bow_flip else 50.0
					else:
						bow_yaw_y = 50.0 if bow_flip else -50.0
				elif bid_now in ["up_right", "up_left", "down_right", "down_left"]:
					if is_south_aim:
						bow_yaw_y = -24.0 if bow_flip else 24.0
					else:
						bow_yaw_y = 24.0 if bow_flip else -24.0
				var t_now := float(Time.get_ticks_msec()) * 0.001
				var breathe := sin(t_now * 4.2) * 0.006 if _is_bow_aiming else 0.0
				var recoil := clampf(_bow_release_t / 0.44, 0.0, 1.0)
				var kick_z := (-10.0 if bow_flip else 10.0) * sin(recoil * PI)
				# stave-*.png has leather handle grip at (56, 64) and nock tips at (74, 21) & (74, 105) [Solara: (74, 17) & (74, 110)]!
				var grip_u := tw_b * (56.0 / 128.0)
				var grip_v := th_b * 0.50
				_tool_sprite.basis = Basis.IDENTITY
				_tool_sprite.position = Vector3(hold_x, hold_y + breathe + 0.020 * sin(recoil * PI), hold_z)
				_tool_sprite.scale = Vector3.ONE * (bow_scale * 1.14)
				_tool_sprite.flip_h = bow_flip
				_tool_sprite.offset = Vector2(-(tw_b - grip_u) if bow_flip else -grip_u, -grip_v)
				_tool_sprite.rotation_degrees = Vector3(0.0, bow_yaw_y, base_tilt + kick_z)
				_ensure_bow_nocked_arrow()
				_sync_nocked_arrow_colors()
				# Compute EXACT 3D local positions of the bow stave's TOP and BOTTOM nock tips on _sprite (keeping full 3D depth!)
				var tip_u := tw_b * (74.0 / 128.0)
				var is_solara_bow := (_active_bow_id == "solara_sovereign_bow")
				var top_v_from_top := th_b * (17.0 / 128.0) if is_solara_bow else th_b * (21.0 / 128.0)
				var bot_v_from_top := th_b * (110.0 / 128.0) if is_solara_bow else th_b * (105.0 / 128.0)
				var lx_tip := (((tw_b - tip_u) if bow_flip else tip_u) + _tool_sprite.offset.x) * _tool_sprite.pixel_size
				var ly_top := ((th_b - top_v_from_top) + _tool_sprite.offset.y) * _tool_sprite.pixel_size
				var ly_bot := ((th_b - bot_v_from_top) + _tool_sprite.offset.y) * _tool_sprite.pixel_size
				var top_pt: Vector3 = _tool_sprite.transform * Vector3(lx_tip, ly_top, 0.0)
				var bot_pt: Vector3 = _tool_sprite.transform * Vector3(lx_tip, ly_bot, 0.0)
				var str_z := hold_z + (0.008 if not is_rear_view else -0.006)
				var arr_z := hold_z + (0.032 if not is_rear_view else -0.012)
				if not is_cardinal_ns:
					top_pt.z = str_z
					bot_pt.z = str_z

				# Arrow shelf sits cleanly ABOVE/BESIDE his curled bow-gripping fist (never piercing through his palm!)
				var shelf_perp := Vector2(-aim_dir.y, aim_dir.x) if bow_flip else Vector2(aim_dir.y, -aim_dir.x)
				var shelf_dist := 0.0 if is_cardinal_ns else (0.056 if (bid_now in ["down_right", "down_left"]) else 0.068)
				var rest_pt := Vector2(hold_x, hold_y + breathe) + shelf_perp * shelf_dist
				var draw_pt := Vector2(draw_x, draw_y + breathe)
				if is_cardinal_ns:
					rest_pt = Vector2(hold_x, hold_y + breathe + 0.042)
				var draw_proj := (rest_pt - draw_pt).dot(aim_dir)
				var draw_len := clampf(draw_proj, 0.44, 0.96)
				if is_cardinal_ns:
					draw_len = 0.46
				if _is_bow_aiming:
					var pull_osc := sin(t_now * 4.6) * 0.007
					var ideal_nock := rest_pt - aim_dir * (draw_len + pull_osc)
					# Keep rear nock & bowstring vertex firmly anchored inside his pinched drawing fingers (NEVER drifting onto backpack or eyeball!)
					var nock_delta := ideal_nock - draw_pt
					var max_nock_drift := 0.042
					if nock_delta.length() > max_nock_drift:
						nock_delta = nock_delta.normalized() * max_nock_drift
					var nock_2d := draw_pt + nock_delta
					var vis_dir_2d := (rest_pt - nock_2d).normalized() if (rest_pt - nock_2d).length_squared() > 0.001 else aim_dir
					# Blend visual arrow angle cleanly toward exact target aim while keeping BOTH hands attached!
					var vis_ang := atan2(vis_dir_2d.y, vis_dir_2d.x)
					var aim_ang := atan2(aim_dir.y, aim_dir.x)
					var d_ang := clampf(wrapf(aim_ang - vis_ang, -PI, PI), deg_to_rad(-11.0), deg_to_rad(11.0))
					var final_ang_deg := rad_to_deg(vis_ang + d_ang)
					var vis_draw_len := maxf(0.46, (rest_pt - nock_2d).length())
					var nock_pt := Vector3(nock_2d.x, nock_2d.y, str_z)
					var shelf_3d := Vector3.ZERO
					if is_cardinal_ns:
						if is_south_aim:
							# Straight South (6h): rear nock locked into pinched cheek fingers, shaft riding cleanly across forward bow fist straight South!
							nock_pt = Vector3(draw_x, draw_y + breathe, 0.035)
							var s_shift_x := (-0.042 if bow_flip else 0.042) + clampf(aim_dir.x * 0.14, -0.055, 0.055)
							shelf_3d = Vector3(hold_x + s_shift_x, hold_y + breathe + 0.042, hold_z + 0.06)
						else:
							# Straight North (12h): bow held upright beside ear at shoulder height; arrow rides across bow fist pointing DEAD-STRAIGHT North!
							shelf_3d = Vector3(hold_x, hold_y + breathe + 0.036, hold_z - 0.03)
							var n_dir := Vector3(aim_dir.x, aim_dir.y, -0.18).normalized()
							nock_pt = shelf_3d - n_dir * 0.42
							nock_pt.z = minf(nock_pt.z, -0.08)
					_place_bow_string_segment(_bow_str_top, top_pt, nock_pt)
					_place_bow_string_segment(_bow_str_bot, bot_pt, nock_pt)
					if _bow_arrow_sprite != null and _bow_arrow_sprite.texture != null:
						_bow_arrow_sprite.visible = true
						_bow_arrow_sprite.pixel_size = 1.0
						if is_cardinal_ns:
							var arr_vec := shelf_3d - nock_pt
							var span_3d := maxf(0.28, arr_vec.length())
							var x_ax := arr_vec / span_3d
							var tip_past := 0.34 if is_south_aim else 0.40
							var desired_len_3d := span_3d + tip_past + pull_osc
							var px_x3 := desired_len_3d / 368.0
							var px_y3 := 0.19 / 44.0
							var cam_v := Vector3(0.0, 0.612, 0.791).normalized()
							var y_ax := cam_v.cross(x_ax)
							if y_ax.length_squared() < 0.001:
								y_ax = Vector3.RIGHT
							else:
								y_ax = y_ax.normalized()
							var z_ax := x_ax.cross(y_ax).normalized()
							_bow_arrow_sprite.position = nock_pt + Vector3(0.0, 0.0, 0.016 if not is_rear_view else -0.014)
							_bow_arrow_sprite.basis = Basis(x_ax * px_x3, y_ax * px_y3, z_ax)
						else:
							var desired_len := vis_draw_len + 0.31 + pull_osc
							var px_x := desired_len / 368.0
							var px_y := clampf(0.19 / 44.0, 0.0034, 0.0046)
							_bow_arrow_sprite.basis = Basis.IDENTITY
							_bow_arrow_sprite.scale = Vector3(px_x, px_y, 1.0)
							_bow_arrow_sprite.position = Vector3(nock_2d.x, nock_2d.y, arr_z)
							_bow_arrow_sprite.rotation_degrees = Vector3(0.0, 0.0, final_ang_deg)
				else:
					if _bow_arrow_sprite != null:
						_bow_arrow_sprite.visible = false
					var mid_rest := (top_pt + bot_pt) * 0.5
					var twang := sin((1.0 - recoil) * TAU * 3.5) * recoil * 0.048
					var mid_twang := mid_rest + Vector3(aim_dir.x * twang, aim_dir.y * twang, 0.0)
					_place_bow_string_segment(_bow_str_top, top_pt, mid_twang)
					_place_bow_string_segment(_bow_str_bot, bot_pt, mid_twang)
				# Wrap hero's curled bow-grip fist OVER the wooden bow handle (BELOW the arrow shelf!) & pinched drawing fingers over nock!
				var fg_bow_path := str(bspec.get("fg_path", ""))
				if not fg_bow_path.is_empty() and _east_fist_sprite != null and _preset_id == "hero-male-1":
					var bfg_tex := _get_tex(fg_bow_path)
					if bfg_tex != null:
						var bf_idx := 0 if _is_bow_aiming else 1
						var cam_view_b := Vector3(0.0, 0.612, 0.791).normalized()
						var cam_local_b := _sprite.global_transform.basis.orthonormalized().inverse() * cam_view_b
						_east_fist_sprite.texture = bfg_tex
						_east_fist_sprite.region_enabled = true
						_east_fist_sprite.region_rect = Rect2(float(bf_idx * BOW_CELL_W), 0.0, float(BOW_CELL_W), float(BOW_CELL_H))
						_east_fist_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
						_east_fist_sprite.offset = Vector2(-float(BOW_CELL_W) * 0.5, 0.0)
						_east_fist_sprite.flip_h = bool(bspec["flip"])
						_east_fist_sprite.position = cam_local_b * (0.20 if is_cardinal_ns else 0.14)
						_east_fist_sprite.visible = true
				return
			_hide_bow_string_and_arrow()
			# 8-Direction Backpack-Slung Hunting Bow (curved stave slung diagonally across backpack!)
			var bpos := Vector3(0.0, 1.24, 0.03)
			var brot_y := 0.0
			var brot_z := -34.0
			var bis_left := false
			match _dir8:
				"up":
					bpos = Vector3(0.01, 1.24, 0.032); brot_y = 0.0; brot_z = -34.0; bis_left = false
				"up_right":
					bpos = Vector3(-0.06, 1.28, 0.19); brot_y = -36.0; brot_z = -30.0; bis_left = false
				"right":
					bpos = Vector3(-0.235, 1.27, 0.026); brot_y = -66.0; brot_z = -18.0; bis_left = false
				"down_right":
					bpos = Vector3(-0.10, 1.26, -0.23); brot_y = 36.0; brot_z = 30.0; bis_left = true
				"down":
					bpos = Vector3(-0.01, 1.24, -0.030); brot_y = 0.0; brot_z = 34.0; bis_left = true
				"down_left":
					bpos = Vector3(0.04, 1.26, -0.23); brot_y = -40.0; brot_z = 30.0; bis_left = true
				"left":
					bpos = Vector3(0.240, 1.27, 0.018); brot_y = 66.0; brot_z = -18.0; bis_left = false
				"up_left":
					bpos = Vector3(0.06, 1.28, 0.19); brot_y = 36.0; brot_z = -30.0; bis_left = false
			if not _equipped_cape_id.is_empty():
				# Offset strictly along orthographic cam_view so screen placement is 0.000px exact while clearing full walking cape billow!
				var cv_b := _sprite.global_transform.basis.orthonormalized().inverse() * Vector3(0.0, 0.612, 0.791).normalized()
				match _dir8:
					"up":
						bpos = Vector3(bpos.x, bpos.y, 0.0) + cv_b * 0.44
					"up_right", "up_left":
						bpos = Vector3(bpos.x, bpos.y, 0.0) + cv_b * 0.56
					"right":
						bpos = Vector3(-0.205, 1.28, 0.0) + cv_b * 0.60
					"left":
						bpos = Vector3(0.205, 1.28, 0.0) + cv_b * 0.60
					"down":
						bpos = Vector3(bpos.x, bpos.y, 0.0) - cv_b * 0.42
					"down_right", "down_left":
						bpos = Vector3(bpos.x, bpos.y, 0.0) - cv_b * 0.64
			_tool_sprite.basis = Basis.IDENTITY
			_tool_sprite.position = bpos
			_tool_sprite.scale = Vector3.ONE * bow_scale
			_tool_sprite.flip_h = bis_left
			_tool_sprite.offset = Vector2(-tw_b * 0.5, -th_b * 0.5)
			_tool_sprite.rotation_degrees = Vector3(0.0, brot_y, brot_z + sway_deg * (-asway_mult if bis_left else asway_mult))
			return
		if not _equipped_cape_id.is_empty():
			# Offset strictly along orthographic cam_view so screen alignment has 0.000px parallax drift while
			# keeping carried axes/pickaxes/sickles 100% clear of the billowing 3D Skill Cape across ALL 8 directions!
			var cv_a := _sprite.global_transform.basis.orthonormalized().inverse() * Vector3(0.0, 0.612, 0.791).normalized()
			match _dir8:
				"up":
					apos = Vector3(apos.x, apos.y, 0.0) + cv_a * 0.42
				"up_right", "up_left":
					apos = Vector3(apos.x, apos.y, 0.0) + cv_a * 0.58
				"right":
					apos = Vector3(-0.215, 1.32, 0.0) + cv_a * 0.62
				"left":
					apos = Vector3(0.215, 1.32, 0.0) + cv_a * 0.62
				"down":
					apos = Vector3(apos.x, apos.y, 0.0) - cv_a * 0.42
				"down_right", "down_left":
					apos = Vector3(apos.x, apos.y, 0.0) - cv_a * 0.66
		_tool_sprite.basis = Basis.IDENTITY
		_tool_sprite.position = apos
		_tool_sprite.scale = Vector3.ONE * axe_scale
		_tool_sprite.flip_h = ais_left
		if use_mid_pivot:
			var px := 240.0
			var py := 240.0
			_tool_sprite.offset = Vector2(-(512.0 - px) if ais_left else -px, -py)
		else:
			_tool_sprite.offset = Vector2(-(512.0 - axe_grip_x) if ais_left else -axe_grip_x, -axe_grip_y)
		_tool_sprite.rotation_degrees = Vector3(0.0, arot_y, arot_z + sway_deg * (-asway_mult if ais_left else asway_mult))
		return

	# Subtle prestigious silhouette length boost for endgame mythic rods (T18-T20)
	var rod_scale := 1.0
	if _active_rod_id in ["leviathan_rod", "celestial_rod"]:
		rod_scale = 1.03
	elif _active_rod_id == "solara_apex_rod":
		rod_scale = 1.06

	# Exact uniform calibrated grip pixel inside 512x512 rod_long-*.png (identical across all 20 rods!)
	var grip_x := 94.0
	var grip_y := 94.0

	var pos := Vector3(0.10, 1.12, -0.024)
	var rot_x := 0.0
	var rot_z := -19.0
	var is_left := true
	var reel_up := false
	var sway_mult := 0.14 # Firmly strapped to backpack while walking (subtle torso bob only, zero arm-swing drift!)

	if _is_fishing or _state == "Fish":
		# Active two-handed elevated river casting stance:
		# Aim the FULL-LENGTH prestige rod in true 3D PROUDLY UP & OUT over the water, aligned straight through
		# BOTH of the hero's gripped hands (rear butt hand + extended front hand) with curled fingers layered in front!
		var cast_cc := _get_fishing_cast_cell()
		var cast_col := int(cast_cc[0])
		var cast_flip := bool(cast_cc[1])

		# Exact pixel-measured rear-hand grip centers in wayfarer_m1_grip_cast.png (620x440 cells):
		#   Cell 1 (down_right / down_left 3/4): rear fist (dx=+2, dy=202 -> 1.07m), front fist (dx=+72, dy=216 -> 1.14m)
		#   Cell 2 (right / left profile):       rear fist (dx=+12, dy=200 -> 1.06m), front fist (dx=+72, dy=215 -> 1.14m)
		#   Cell 3 (up / up_right / up_left):    back view, rod grip tucked cleanly behind back sprite (z = -0.05)
		var grip_local := Vector3(0.01, 1.07, 0.03)
		var fallback_horiz := Vector3(0.78, 0.0, 0.625)
		if cast_col == 1:
			grip_local = Vector3(-0.01 if cast_flip else 0.01, 1.07, 0.03)
			fallback_horiz = Vector3(-0.78 if cast_flip else 0.78, 0.0, 0.625)
		elif cast_col == 2:
			grip_local = Vector3(-0.06 if cast_flip else 0.06, 1.06, 0.03)
			fallback_horiz = Vector3(-1.0 if cast_flip else 1.0, 0.0, 0.0)
		elif cast_col == 3:
			grip_local = Vector3(-0.10 if cast_flip else 0.10, 1.15, -0.05)
			fallback_horiz = Vector3(-0.55 if cast_flip else 0.55, 0.0, -0.84)

		var grip_world := _sprite.global_transform * grip_local
		var horiz := fallback_horiz
		if _fish_water_target != Vector3.ZERO:
			var to_w := Vector3(_fish_water_target.x - grip_world.x, 0.0, _fish_water_target.z - grip_world.z)
			if to_w.length() > 0.12:
				horiz = to_w.normalized()

		# Keep a proud, natural, un-foreshortened angler horizontal angle that matches the 3/4 two-handed grip!
		if cast_col == 1:
			# South / SE / SW casting: keep clear 3/4 diagonal angle toward water on the hero's facing side
			var sx := -1.0 if cast_flip else 1.0
			horiz.x = sx * clampf(absf(horiz.x), 0.74, 0.86)
			horiz.z = clampf(maxf(horiz.z, 0.50), 0.50, 0.68)
			horiz = horiz.normalized()
		elif cast_col == 2:
			var sx2 := -1.0 if cast_flip else 1.0
			horiz.x = sx2 * maxf(absf(horiz.x), 0.88)
			horiz.z = clampf(horiz.z, -0.35, 0.35)
			horiz = horiz.normalized()
		elif cast_col == 3:
			if absf(horiz.x) < 0.46:
				horiz.x = (-0.46 if cast_flip else 0.46)
			horiz.z = minf(horiz.z, -0.55)
			horiz = horiz.normalized()

		# ALWAYS lift the fishing rod UPWARD above horizontal (natural angler hold — NEVER pointed down at the water!):
		# Solved so the rod shaft runs dead-center through BOTH hands (+12..+14 deg screen lift) with fishing line
		# dropping gracefully down from the elevated tip into the bobber!
		var dir_y := 0.32
		if cast_col == 1:
			dir_y = lerpf(0.58, 0.72, clampf((horiz.z - 0.50) / 0.18, 0.0, 1.0))
		elif cast_col == 2:
			dir_y = lerpf(0.32, 0.48, clampf(maxf(horiz.z, 0.0) / 0.35, 0.0, 1.0))
		else:
			dir_y = 0.24
		# Subtle living fishing tip bob
		dir_y += sway_deg * 0.004

		var rod_dir := Vector3(horiz.x, dir_y, horiz.z).normalized()
		# Orthographic camera view axis (from world toward camera) & screen-up axis
		var cam_view := Vector3(0.0, 0.612, 0.791).normalized()
		var cam_up := Vector3(0.0, 0.791, -0.612).normalized()
		var perp_up := cam_view.cross(rod_dir)
		if perp_up.length_squared() < 0.0001:
			perp_up = Vector3.RIGHT
		else:
			perp_up = perp_up.normalized()
		# Keep the fishing reel hanging naturally BELOW the shaft (never upside-down on top!)
		if absf(perp_up.dot(cam_up)) >= 0.15:
			if perp_up.dot(cam_up) < 0.0:
				perp_up = -perp_up
		else:
			if perp_up.x > 0.0:
				perp_up = -perp_up

		# Exact orthonormal 3D Basis mapping rod_long-*.png's +45 deg shaft -> rod_dir and perpendicular -> perp_up!
		const INV_SQRT2 := 0.70710678
		var bx := (rod_dir - perp_up) * INV_SQRT2
		var by := (rod_dir + perp_up) * INV_SQRT2
		var bz := bx.cross(by).normalized()
		var world_basis := Basis(bx, by, bz)
		var sprite_basis_inv := _sprite.global_transform.basis.orthonormalized().inverse()
		var local_basis := sprite_basis_inv * world_basis

		if _rod_mat != null:
			_rod_mat.set_shader_parameter("carry_reel_up", 0.0)
		_tool_sprite.flip_h = false
		_tool_sprite.offset = Vector2(-grip_x, -grip_y)
		_tool_sprite.position = grip_local
		_tool_sprite.basis = local_basis
		_tool_sprite.scale = Vector3.ONE * rod_scale

		# Wrap BOTH curled foreground hands cleanly OVER the rod handle & foregrip (zero orthographic parallax shift!)
		if _east_fist_sprite != null and _preset_id == "hero-male-1" and cast_col != 3:
			var cfg_tex := _get_tex(TEX_CAST_FG)
			if cfg_tex != null:
				_east_fist_sprite.texture = cfg_tex
				_east_fist_sprite.region_enabled = true
				_east_fist_sprite.region_rect = Rect2(float(cast_col * CHOP_CELL_W), 0.0, float(CHOP_CELL_W), float(CHOP_CELL_H))
				_east_fist_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
				_east_fist_sprite.offset = Vector2(-float(CHOP_CELL_W) * 0.5, 0.0)
				_east_fist_sprite.flip_h = cast_flip
				# Offset strictly along orthographic cam_view so screen alignment is 0.000px exact while sitting in front of BOTH gripped sections of the 3D-tilted rod!
				_east_fist_sprite.position = sprite_basis_inv * (cam_view * 0.34)
				_east_fist_sprite.visible = true
		return
	else:
		# Backpack-Mounted Carry across ALL 8 directions (compact ~0.74-0.78x stowed length, snug inward lean on E/W!):
		# Uses the exact clean 6-frame base walk & idle sheets (both hands 100% free & natural, zero drift, zero clipping!).
		rod_scale *= 0.74
		match _dir8:
			"up":
				# Back view: strapped snugly diagonally across center of brown backpack & bedroll, rising clear of head!
				pos = Vector3(-0.10, 1.12, 0.024); rot_z = 19.0; is_left = false
			"up_right":
				# 3/4 Back-Right: strapped snugly diagonally across visible backpack!
				pos = Vector3(-0.14, 1.11, 0.024); rot_z = 23.0; is_left = false
			"right":
				# East profile (facing right, pack on left): butt at rear-bottom of pack, leaning gently INWARD (~82 deg) flush along pack!
				pos = Vector3(-0.275, 1.07, 0.020); rot_z = 36.0; is_left = false
			"down_right":
				# 3/4 Front-Right: strictly behind hero (z < 0), tucked snugly behind pack/shoulder!
				pos = Vector3(-0.18, 1.10, -0.024); rot_z = 34.0; is_left = false
			"down":
				# Front view: strictly behind hero (z < 0), exact 180-deg match to Back view rising cleanly behind right shoulder!
				pos = Vector3(0.10, 1.12, -0.024); rot_z = -19.0; is_left = true
			"down_left":
				# 3/4 Front-Left: strictly behind hero (z < 0), exact mirror of down_right!
				pos = Vector3(0.18, 1.10, -0.024); rot_z = -34.0; is_left = true
			"left":
				# West profile (facing left, pack on right): butt at rear-bottom of pack, leaning gently INWARD (~98 deg) flush along pack!
				pos = Vector3(0.275, 1.07, 0.020); rot_z = -36.0; is_left = true
			"up_left":
				# 3/4 Back-Left: strapped snugly diagonally across visible backpack!
				pos = Vector3(0.04, 1.11, 0.024); rot_z = 22.0; is_left = false
		if not _equipped_cape_id.is_empty():
			var cv_r := _sprite.global_transform.basis.orthonormalized().inverse() * Vector3(0.0, 0.612, 0.791).normalized()
			match _dir8:
				"up", "up_right", "up_left":
					pos = Vector3(pos.x, pos.y, 0.0) + cv_r * 0.34
				"right":
					pos = Vector3(-0.26, 1.09, 0.0) + cv_r * 0.30
				"left":
					pos = Vector3(0.26, 1.09, 0.0) + cv_r * 0.30
				"down", "down_right", "down_left":
					pos = Vector3(pos.x, pos.y, 0.0) - cv_r * 0.38

	if _rod_mat != null:
		_rod_mat.set_shader_parameter("carry_reel_up", 1.0 if reel_up else 0.0)
	_tool_sprite.position = pos
	_tool_sprite.scale = Vector3.ONE * rod_scale
	_tool_sprite.flip_h = is_left
	_tool_sprite.offset = Vector2(-(512.0 - grip_x) if is_left else -grip_x, -grip_y)
	_tool_sprite.rotation_degrees = Vector3(rot_x, 0.0, rot_z + sway_deg * (-sway_mult if is_left else sway_mult))

func _apply_frame() -> void:
	if _sprite == null:
		return
	_using_baked_bow_sheet = false
	_active_baked_bow_path = ""

	# Dedicated Standing Machine-Tending Pose for Stone Gristmill (standing upright facing the machine, empty hand extended!)
	if _is_cooking and _cook_mode == "mill" and _state != "Sit" and _preset_id == "hero-male-1":
		var mill_path := TEX_MILL_WORK
		var used_baked_m := false
		if not _equipped_cape_id.is_empty():
			var cp_m := mill_path.replace("hero-male-1-", "hero-male-1-caped-")
			if _get_tex(cp_m) != null:
				mill_path = cp_m
				used_baked_m = true
		var m_tex := _get_tex(mill_path)
		if m_tex != null:
			_sync_baked_tool_blade_dye(false)
			_sync_baked_cape_dye(used_baked_m, "mill", 0)
			var face_left_m := (_chop_tree_target != Vector3.ZERO and _chop_tree_target.x < global_position.x - 0.04)
			var mw := maxf(1.0, float(m_tex.get_width()))
			var mh := maxf(1.0, float(m_tex.get_height()))
			_sprite.region_enabled = false
			_sprite.texture = m_tex
			_sprite.pixel_size = WORLD_STAND_H / mh
			_sprite.offset = Vector2(-mw * 0.5, 0.0)
			_sprite.flip_h = face_left_m
			if _outfit_mat != null:
				_outfit_mat.set_shader_parameter("sprite_tex", m_tex)
				_outfit_mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, 1.0))
				_outfit_mat.set_shader_parameter("rod_enabled", 0.0)
			if _tool_sprite != null:
				_tool_sprite.visible = false
			_update_cook_prop_transform()
			_update_skill_cape_pose(0.0, false)
			return

	# Dedicated 2-Frame Kneeling Sheets (with true hand-drawn dyeable caped variants when wearing any Lv.99 cape!):
	if (_is_petting or _is_cooking) and _state != "Sit" and _preset_id == "hero-male-1":
		var use_cook := (_is_cooking and _cook_mode == "cook")
		var use_kindle := (_is_cooking and (_cook_mode.begins_with("ignite:") or _cook_mode == "stoke"))
		var pet_path := TEX_COOK_KNEEL if use_cook else (TEX_KINDLE_KNEEL if use_kindle else TEX_PET_KNEEL)
		var used_baked_p := false
		if not _equipped_cape_id.is_empty():
			var cp_pet := pet_path.replace("hero-male-1-", "hero-male-1-caped-")
			if _get_tex(cp_pet) != null:
				pet_path = cp_pet
				used_baked_p = true
			else:
				var nb_pet := pet_path.replace("hero-male-1-", "hero-male-1-nobag-")
				if _get_tex(nb_pet) != null:
					pet_path = nb_pet
		var pet_tex := _get_tex(pet_path)
		var cell_w := COOK_CELL_W if (use_cook and pet_tex != null) else PET_CELL_W
		if pet_tex == null:
			pet_tex = _get_tex(TEX_PET_KNEEL)
			cell_w = PET_CELL_W
		if pet_tex != null:
			_sync_baked_tool_blade_dye(false)
			_sync_baked_cape_dye(used_baked_p)
			var pf_idx := clampi(_chop_frame_idx, 0, 1)
			var face_left_p := (_chop_tree_target != Vector3.ZERO and _chop_tree_target.x < global_position.x - 0.04)
			var tw_p := maxf(1.0, float(pet_tex.get_width()))
			var th_p := maxf(1.0, float(pet_tex.get_height()))
			_sprite.region_enabled = true
			_sprite.texture = pet_tex
			_sprite.region_rect = Rect2(float(pf_idx * cell_w), 0.0, float(cell_w), float(PET_CELL_H))
			_sprite.pixel_size = WORLD_STAND_H / float(PET_CELL_H)
			_sprite.offset = Vector2(-float(cell_w) * 0.5, 0.0)
			_sprite.flip_h = face_left_p
			_sprite.position.y = 0.0
			_sprite.rotation_degrees.z = 0.0
			if _outfit_mat != null:
				_outfit_mat.set_shader_parameter("sprite_tex", pet_tex)
				_outfit_mat.set_shader_parameter("uv_region", Vector4(float(pf_idx * cell_w) / tw_p, 0.0, float(cell_w) / tw_p, float(PET_CELL_H) / th_p))
				_outfit_mat.set_shader_parameter("rod_enabled", 0.0)
			if _tool_sprite != null:
				_tool_sprite.visible = false
			if _east_fist_sprite != null:
				_east_fist_sprite.visible = false
			_update_cook_prop_transform()
			_update_rod_prestige_vfx(0.0)
			_update_skill_cape_pose(0.0, false)
			return
	if _cook_prop_sprite != null and not _is_cooking:
		_cook_prop_sprite.visible = false

	# Dedicated 8-Directional 2-Frame Hand-Drawn Bow-in-Hand Archery Sheets (both caped & non-caped, exact *_mask.png tier dye!):
	if (_is_bow_aiming or _bow_release_t > 0.0) and _state != "Sit" and _preset_id == "hero-male-1":
		var bspec := _get_bow_aim_pose_spec()
		_last_bow_pose_key = "%s:%s" % [str(bspec["path"]), str(bspec["flip"])]
		var bow_path := str(bspec["path"])
		var used_baked_b := false
		var is_baked_bow_in_hand := false
		if not _equipped_cape_id.is_empty():
			var cp_baked_bow := bow_path.replace("wayfarer_m1_", "wayfarer_m1_caped_baked_")
			if _get_tex(cp_baked_bow) != null:
				bow_path = cp_baked_bow
				used_baked_b = true
				is_baked_bow_in_hand = true
			else:
				var cp_bow := bow_path.replace("wayfarer_m1_", "wayfarer_m1_caped_")
				if _get_tex(cp_bow) != null:
					bow_path = cp_bow
					used_baked_b = true
		else:
			var base_baked_bow := bow_path.replace("wayfarer_m1_", "wayfarer_m1_baked_")
			if _get_tex(base_baked_bow) != null:
				bow_path = base_baked_bow
				is_baked_bow_in_hand = true
		var bow_tex := _get_tex(bow_path)
		if bow_tex != null:
			_sync_baked_tool_blade_dye(false)
			_using_2h_tool_sheet = false
			_active_2h_sheet_key = ""
			_active_2h_fg_path = ""
			_using_baked_bow_sheet = is_baked_bow_in_hand
			_active_baked_bow_path = bow_path if is_baked_bow_in_hand else ""
			var bf_idx := 0 if _is_bow_aiming else 1
			var bow_em_key := ""
			if str(bspec["path"]) == TEX_BOW_UP:
				bow_em_key = "baked_bow_up" if is_baked_bow_in_hand else "bow_up"
			elif str(bspec["path"]) == TEX_BOW_STEEP_UP:
				bow_em_key = "baked_bow_steep_up" if is_baked_bow_in_hand else "bow_up"
			elif str(bspec["path"]) == TEX_BOW_UP_RIGHT:
				bow_em_key = "baked_bow_up_right" if is_baked_bow_in_hand else "bow_up_right"
			_sync_baked_cape_dye(used_baked_b, bow_em_key, bf_idx)
			var bcw := BOW_BAKED_CELL_W if is_baked_bow_in_hand else BOW_CELL_W
			var bch := BOW_BAKED_CELL_H if is_baked_bow_in_hand else BOW_CELL_H
			var tw_b := maxf(1.0, float(bow_tex.get_width()))
			var th_b := maxf(1.0, float(bow_tex.get_height()))
			_sprite.region_enabled = true
			_sprite.texture = bow_tex
			_sprite.region_rect = Rect2(float(bf_idx * bcw), 0.0, float(bcw), float(bch))
			_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
			_sprite.offset = Vector2(-float(bcw) * 0.5, 0.0)
			_sprite.flip_h = bool(bspec["flip"])
			if _outfit_mat != null:
				_outfit_mat.set_shader_parameter("sprite_tex", bow_tex)
				_outfit_mat.set_shader_parameter("uv_region", Vector4(float(bf_idx * bcw) / tw_b, 0.0, float(bcw) / tw_b, float(bch) / th_b))
				if is_baked_bow_in_hand:
					_sync_baked_bow_tier_dye(bow_path)
				else:
					_outfit_mat.set_shader_parameter("rod_enabled", 0.0)
			_apply_rod_style_uniforms()
			_update_held_tool_pose(0.0)
			_update_rod_prestige_vfx(0.0)
			_update_skill_cape_pose(0.0, false)
			return
	_using_baked_bow_sheet = false
	_active_baked_bow_path = ""
	_hide_bow_string_and_arrow()

	# Dedicated 4-Directional Two-Handed / Kneeling Swing Sheets + Live Equipped Custom 512x512 Tool Overlay!
	# Uses all 18 upgraded 2H body sheets (*_2h_*.png) + extracted gripping-hand/cape-occlusion layers (*_2h_*_fg.png)
	# so EJ's 2-handed overhead/kneeling animations ALWAYS swing the player's EXACT custom tool with ZERO sleeve bleed!
	if (_is_chopping or _is_harvesting or _is_mining or _is_petting or _state == "Chop") and _state != "Sit" and _preset_id == "hero-male-1":
		var sdir_f := _get_swing_dir4()
		var dir_tag := "up" if sdir_f == "up" else ("down" if sdir_f == "down" else "right")
		var tool_tag := "sickle" if (_is_petting or _is_harvesting) else ("pick" if _is_mining else "axe")
		var sheet_path := ""
		var used_baked_c := false
		var is_2h_sheet := false
		var key_2h := ""
		var fg_2h := ""
		# For tall fruit trees facing North ('up'), use the standing reach-up pose (with inward sickle!) rather than kneeling at roots
		var use_standing_tree_north := (_is_harvesting and _harvest_is_tree and sdir_f == "up")
		# Dedicated 4-frame kneeling bare-handed digging/prying/heaving animation for Fallen Hollow Logs (NO sickle!)
		var is_log_dig := (_is_harvesting and _harvest_bare_handed)
		# Use the smooth 60-FPS shoulder-pivoted arm + locked custom tool rig for ALL woodcutting axes, mining pickaxes, and sickle harvesting!
		var use_rig_arm := (not _is_petting) and (not is_log_dig) and (_is_chopping or _is_mining or _is_harvesting)
		if is_log_dig:
			sheet_path = TEX_LOG_DIG
			if not _equipped_cape_id.is_empty():
				var cp_log := sheet_path.replace("wayfarer_m1_", "wayfarer_m1_caped_")
				if _get_tex(cp_log) != null:
					sheet_path = cp_log
					used_baked_c = true
			_using_rigged_swing_arm = false
		elif use_rig_arm:
			var is_low_harv_rig := (_is_harvesting and not _harvest_is_tree)
			var rig_base := ""
			if is_low_harv_rig:
				rig_base = TEX_HARVEST_UP if sdir_f == "up" else (TEX_HARVEST_DOWN if sdir_f == "down" else TEX_HARVEST_RIGHT)
			else:
				rig_base = TEX_CHOP_UP if sdir_f == "up" else (TEX_CHOP_DOWN if sdir_f == "down" else TEX_CHOP_RIGHT)
			var rig_cand := rig_base.replace(".png", "_armless.png")
			# For Two-Handed Pickaxe Mining (East / West / South), use our spotless BOTH-ARMS-REMOVED body sheets!
			if _is_mining and sdir_f != "up":
				var m2h_cand := rig_cand.replace("_chop_", "_mine2h_")
				if _get_tex(m2h_cand) != null:
					rig_cand = m2h_cand
			if not _equipped_cape_id.is_empty():
				var rig_cp := rig_cand.replace("wayfarer_m1_", "wayfarer_m1_caped_")
				if _get_tex(rig_cp) != null:
					sheet_path = rig_cp
					used_baked_c = true
			if sheet_path.is_empty() and _get_tex(rig_cand) != null:
				sheet_path = rig_cand
			_using_rigged_swing_arm = not sheet_path.is_empty()
		else:
			_using_rigged_swing_arm = false

		# Always use the smooth 60-FPS 4-directional swing sheets (TEX_CHOP_* / TEX_HARVEST_*) with continuous
		# lerpf/ease rotation, true 3D depth-plane North/South strikes, and exact 0.0px unshadowed fist wrapping!
		var use_2h_static_override := false
		if sheet_path.is_empty() and use_2h_static_override and not use_standing_tree_north and not _is_petting:
			var var_pref := "caped_" if not _equipped_cape_id.is_empty() else ""
			var cand_2h := "res://assets/sprites/hero_hd2d/wayfarer_m1_%s2h_%s_%s.png" % [var_pref, tool_tag, dir_tag]
			var cand_key := "%s%s_%s" % [var_pref, tool_tag, dir_tag]
			if _get_tex(cand_2h) != null and TOOL_2H_ANCHORS.has(cand_key):
				sheet_path = cand_2h
				used_baked_c = (not _equipped_cape_id.is_empty())
				is_2h_sheet = true
				key_2h = cand_key
				fg_2h = "res://assets/sprites/hero_hd2d/wayfarer_m1_%s2h_%s_%s_fg.png" % [var_pref, tool_tag, dir_tag]
		if sheet_path.is_empty():
			if _is_petting or (_is_harvesting and not _harvest_is_tree):
				sheet_path = TEX_HARVEST_UP if sdir_f == "up" else (TEX_HARVEST_DOWN if sdir_f == "down" else TEX_HARVEST_RIGHT)
			else:
				sheet_path = TEX_CHOP_UP if sdir_f == "up" else (TEX_CHOP_DOWN if sdir_f == "down" else TEX_CHOP_RIGHT)
			if not _equipped_cape_id.is_empty():
				var cp_sh := sheet_path.replace("wayfarer_m1_", "wayfarer_m1_caped_")
				if _get_tex(cp_sh) != null:
					sheet_path = cp_sh
					used_baked_c = true
		var chop_tex := _get_tex(sheet_path)
		if chop_tex != null:
			var f_idx := clampi(_chop_frame_idx, 0, 3)
			if is_log_dig:
				# Crisp 4-beat kneeling dig sequence: F0 reach under -> F1 dig palm-up -> F2 heave log up -> F3 scoop bugs!
				f_idx = 0 if _chop_swing_t < 0.24 else (1 if _chop_swing_t < 0.46 else (2 if _chop_swing_t < 0.72 else 3))
			var chop_em_key := ""
			if sdir_f == "up" and not is_log_dig:
				if is_2h_sheet:
					chop_em_key = "baked_%s_up" % tool_tag
				else:
					chop_em_key = "harvest_up" if (_is_petting or (_is_harvesting and not _harvest_is_tree)) else "chop_up"
			_using_2h_tool_sheet = is_2h_sheet
			_active_2h_sheet_key = key_2h if is_2h_sheet else ""
			_active_2h_fg_path = fg_2h if is_2h_sheet else ""
			_sync_baked_cape_dye(used_baked_c, chop_em_key, f_idx)
			_sync_baked_tool_blade_dye(false)
			var ccw := BOW_BAKED_CELL_W if is_2h_sheet else CHOP_CELL_W
			var cch := BOW_BAKED_CELL_H if is_2h_sheet else CHOP_CELL_H
			var flip_c := ((_chop_tree_target.x < global_position.x - 0.05) if is_log_dig else (sdir_f == "left"))
			var tw_c := maxf(1.0, float(chop_tex.get_width()))
			var th_c := maxf(1.0, float(chop_tex.get_height()))
			_sprite.region_enabled = true
			_sprite.texture = chop_tex
			_sprite.region_rect = Rect2(float(f_idx * ccw), 0.0, float(ccw), float(cch))
			_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
			_sprite.offset = Vector2(-float(ccw) * 0.5, 0.0)
			_sprite.flip_h = flip_c
			if _outfit_mat != null:
				_outfit_mat.set_shader_parameter("sprite_tex", chop_tex)
				_outfit_mat.set_shader_parameter("uv_region", Vector4(float(f_idx * ccw) / tw_c, 0.0, float(ccw) / tw_c, float(cch) / th_c))
				_outfit_mat.set_shader_parameter("rod_enabled", 0.0)
			_apply_rod_style_uniforms()
			_update_held_tool_pose(0.0)
			_update_rod_prestige_vfx(0.0)
			_update_skill_cape_pose(0.0, false)
			return

	_using_2h_tool_sheet = false
	_using_rigged_swing_arm = false
	_active_2h_sheet_key = ""
	_active_2h_fg_path = ""
	_sync_baked_tool_blade_dye(false)
	_sync_baked_cape_dye(false)

	# Dedicated Two-Handed Casting Stance ONLY when actively fishing at the river!
	# Walking & Idle ALWAYS use the clean base 6-frame/4-frame sheets so hands NEVER disappear and all 6 heroes work cleanly!
	var preset_tools: Dictionary = TOOL_SHEETS.get(_preset_id, {})
	if (_is_fishing or _state == "Fish") and _state != "Sit" and preset_tools.has("fishing_rod"):
		var fdata: Dictionary = preset_tools["fishing_rod"]
		var cp := str(fdata["cast_path"])
		if not _equipped_cape_id.is_empty():
			var nb_cp := cp.replace("wayfarer_m1_", "wayfarer_m1_nobag_")
			if _get_tex(nb_cp) != null:
				cp = nb_cp
		var tex_t := _get_tex(cp)
		if tex_t != null:
			var csz: Vector2i = fdata["cast_cell"]
			var cw := csz.x; var ch := csz.y
			var cc: Array = _get_fishing_cast_cell()
			var col_idx := int(cc[0])
			var flip_h_t := bool(cc[1])
			var tw_t := maxf(1.0, float(tex_t.get_width()))
			var th_t := maxf(1.0, float(tex_t.get_height()))
			_sprite.region_enabled = true
			_sprite.texture = tex_t
			_sprite.region_rect = Rect2(float(col_idx * cw), 0.0, float(cw), float(ch))
			_sprite.pixel_size = WORLD_STAND_H / float(CELL_H)
			_sprite.offset = Vector2(-float(cw) * 0.5, 0.0)
			_sprite.flip_h = flip_h_t
			if _outfit_mat != null:
				_outfit_mat.set_shader_parameter("sprite_tex", tex_t)
				_outfit_mat.set_shader_parameter("uv_region", Vector4(float(col_idx * cw) / tw_t, 0.0, float(cw) / tw_t, float(ch) / th_t))
				_outfit_mat.set_shader_parameter("rod_enabled", 0.0)
			_apply_rod_style_uniforms()
			_update_held_tool_pose(0.0)
			_update_rod_prestige_vfx(0.0)
			return

	if _outfit_mat != null:
		if _using_baked_bow_sheet and not _active_baked_bow_path.is_empty():
			_sync_baked_bow_tier_dye(_active_baked_bow_path)
		else:
			_outfit_mat.set_shader_parameter("rod_enabled", 0.0)
		if _using_baked_tool_sheet:
			_sync_baked_tool_blade_dye(true)
	_update_held_tool_pose(0.0)
	_update_rod_prestige_vfx(0.0)
	_update_cook_prop_transform()

	# Full 8-directional HD-2D sprite sheets for Wayfarer M1
	if _preset_id == "hero-male-1":
		var tex: Texture2D = null
		var cell_idx := 0
		var flip_h := false
		var world_h := WORLD_STAND_H

		if _state == "Sit":
			tex = _get_tex(TEX_SIT)
			var sc: Array = SIT_CELL.get(_dir8, [0, false])
			cell_idx = int(sc[0])
			flip_h = bool(sc[1])
			world_h = WORLD_SIT_H
		elif _state == "Walk" or _state == "Run":
			var info: Dictionary = WALK_SHEETS.get(_dir8, WALK_SHEETS["down"])
			var wpath := str(info["path"])
			if not _equipped_cape_id.is_empty():
				var nb_path := wpath.replace("wayfarer_m1_", "wayfarer_m1_nobag_")
				var nb_t := _get_tex(nb_path)
				tex = nb_t if nb_t != null else _get_tex(wpath)
			else:
				tex = _get_tex(wpath)
			var n_frames: int = int(info["frames"])
			cell_idx = int(floor(_walk_phase)) % n_frames
			flip_h = bool(info["flip"])
		else:
			if not _equipped_cape_id.is_empty():
				var nb_i := _get_tex(TEX_IDLE_NOBAG)
				tex = nb_i if nb_i != null else _get_tex(TEX_IDLE)
			else:
				tex = _get_tex(TEX_IDLE)
			var ic: Array = IDLE_CELL.get(_dir8, [0, false])
			cell_idx = int(ic[0])
			flip_h = bool(ic[1])

		if tex == null:
			return

		var tex_w := maxf(1.0, float(tex.get_width()))
		var tex_h := maxf(1.0, float(tex.get_height()))
		var reg_h := float(CELL_H)
		var off_y := 0.0
		# When seated facing UP (away from camera on a solid wooden bench), legs bend FORWARD away from camera
		# behind the seat plank — clip straight lower legs/boots below hips so they NEVER hang below the bench!
		if _state == "Sit" and _dir8 == "up":
			reg_h = float(CELL_H) * 0.66
			off_y = float(CELL_H) - reg_h
		_sprite.region_enabled = true
		_sprite.texture = tex
		_sprite.region_rect = Rect2(float(cell_idx * CELL_W), 0.0, float(CELL_W), reg_h)
		_sprite.pixel_size = world_h / float(CELL_H)
		_sprite.offset = Vector2(-float(CELL_W) * 0.5, off_y)
		_sprite.flip_h = flip_h
		if _outfit_mat != null:
			_outfit_mat.set_shader_parameter("sprite_tex", tex)
			_outfit_mat.set_shader_parameter("uv_region", Vector4(float(cell_idx * CELL_W) / tex_w, 0.0, float(CELL_W) / tex_w, reg_h / tex_h))
		return

	# 4-directional full-body hand-painted presets (Scout M2, Scholar M3, Wayfarer F1, Scout F2, Scholar F3)
	var d4 := _dir8_to_dir4(_dir8)
	var suffix := ""
	if _state == "Walk" or _state == "Run":
		var step_i := int(floor(_walk_phase)) % 4
		if step_i == 1:
			suffix = "-walk1"
		elif step_i == 3:
			suffix = "-walk2"
	var path := "res://assets/sprites/%s-%s%s.png" % [_preset_id, d4, suffix]
	var tex_p := _get_tex(path)
	if tex_p == null:
		tex_p = _get_tex("res://assets/sprites/%s-%s.png" % [_preset_id, d4])
	if tex_p == null:
		return
	var wh := WORLD_SIT_H if _state == "Sit" else WORLD_STAND_H
	var pw := float(tex_p.get_width())
	var ph := maxf(1.0, float(tex_p.get_height()))
	if _state == "Sit" and d4 == "up":
		var clip_ph := ph * 0.66
		_sprite.region_enabled = true
		_sprite.texture = tex_p
		_sprite.region_rect = Rect2(0.0, 0.0, pw, clip_ph)
		_sprite.pixel_size = wh / ph
		_sprite.offset = Vector2(-pw * 0.5, ph - clip_ph)
		_sprite.flip_h = false
		if _outfit_mat != null:
			_outfit_mat.set_shader_parameter("sprite_tex", tex_p)
			_outfit_mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, clip_ph / ph))
		return
	_sprite.region_enabled = false
	_sprite.texture = tex_p
	_sprite.pixel_size = wh / ph
	_sprite.offset = Vector2(-pw * 0.5, 0.0)
	_sprite.flip_h = false
	if _outfit_mat != null:
		_outfit_mat.set_shader_parameter("sprite_tex", tex_p)
		_outfit_mat.set_shader_parameter("uv_region", Vector4(0.0, 0.0, 1.0, 1.0))

func get_current_state() -> String:
	return _state
