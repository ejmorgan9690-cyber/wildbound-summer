# Wildbound: Chronicles of Solara — Cross-PC Project Handoff

**Last Updated:** 2026-12-17  
**Repository:** `https://github.com/ejmorgan9690-cyber/wildbound-summer` (branch `main`)  
**Engine:** Summer Engine `1.0.6` (Godot 4.7-based, Forward+ renderer)  
**Target Platforms:** Steam PC + Android (keep all shaders/UI/inputs compatible with both; \$0 Summer Engine cloud credits)

---

## 1. Strict Rules & Standards (READ FIRST — NEVER VIOLATE)

1. **Zero Shortcuts / Exact Fidelity to Approved Concept Art:**
   - Never substitute quick recolors, placeholder shapes, or lazy approximations when a feature has approved artwork or a clear design plan. If something cannot be done as planned, tell EJ upfront before building it.
2. **Mandatory Visual GPU Verification Before Claiming Done:**
   - Never claim a visual change is fixed based on code alone. Always render live GPU screenshots via `summerengine.exe`, inspect **every angle, direction, and contact point** closely with `read_file` (hand-to-handle contact, depth layering, face/shoulder/backpack clearance, transparency edges against bright grass/dirt, UI bounds), and fix any flaw before showing EJ.
3. **Always Push to GitHub `origin/main` After Every Update:**
   - EJ switches between two computers regularly. Commit and push clean scripts, shaders, scenes, and art PNGs after every update (never commit `.import` / `.uid` churn).
4. **Always Launch Live Game Properly in `--fullscreen`:**
   - On Windows, launching a GUI process from a non-daemon shell kills it on exit. Always launch the live game via `Start-Process ... --fullscreen -Wait` in a background daemon (`IsDaemon: true`), then bring the window to the foreground with Win32 `SetWindowPos` + `SetForegroundWindow`.
   - When running headless/scripted verification (`summerengine.exe --script ...`), ALWAYS pipe `2>&1 | ForEach-Object { "$_" }` so PowerShell waits for exit before cleaning up the temp script, and **NEVER overwrite EJ's live save** during tests.
5. **Read-Only Original 2D Backup:**
   - If the original 2D reference project exists on the machine (`wildbound`), treat it as **strictly read-only** — use it only as lore/mechanic/Wildkin reference.
6. **Cross-PC Synced Test Account (`EJ`):**
   - Dev save is stored in `res://dev_saves/ej_account_save.json` and mirrored with Godot's user save path (`%APPDATA%\Godot\app_userdata\Wildbound- Chronicles of Solara\wildbound_save_v1.json`).

---

## 2. Key Paths & Architecture

- **Main Entry Scene:** `res://scenes/title_screen.tscn` → `res://scenes/sunmeadow_playable.tscn`
- **Core Singletons (Autoloads):**
  - `scripts/game_state.gd` — Player stats, Lv. 1–99 exponential Solara XP curve (RuneScape-inspired), Bag/Inventory, 20 Fishing Rods, 10 Baits, Fish species (habitat-specific + weight/size/trophy tiers), Wildkin roster, daily rotating shop stock, save/load & cross-PC dev save sync.
  - `scripts/audio_manager.gd` — Music & SFX.
- **Hero & 20-Rod In-Hand System:**
  - `scripts/hero_hd2d.gd` — 8-directional HD-2D Wayfarer M1 hero (`Idle`, 6/4-frame `Walk`/`Run`, `Sit`, `Fish`/Cast), outfit dye shader, 3-layer over-the-shoulder carry rig (`HeroSpriteHD2D` `z=0` → `HeldToolSprite` `z=+0.022..0.024` → `HeadHandFgOverlay` `z=+0.036`), and animated prestige VFX (`T13–T20`).
  - `shaders/painted_rod_3d.gdshader` — Contrast-Adaptive Sharpening, `depth_prepass_alpha` smooth alpha blending, `carry_reel_up` diagonal reflection (`1.0` over-the-shoulder so the reel sits cleanly up in open air above the right fist; `0.0` reel-down when casting), metallic sheen (`T7+`), and animated prestige emission pulsing directly inside each rod's painted runes/crystals/lightning/rings/sun-crest (`T13–T20`).
  - `assets/sprites/rods_hi/rod_hi-<id>.png` — All 20 full-res `256×256` cleanly extracted hand-painted concept-art rods.
  - `assets/sprites/rod-<id>.png` — All 20 custom Bag/Shop icons.
  - `assets/sprites/hero_hd2d/wayfarer_m1_grip_idle_8dir.png`, `wayfarer_m1_grip_walk_<dir>.png`, `wayfarer_m1_grip_cast.png` — Pole-free hero grip sheets.
  - `assets/sprites/hero_hd2d/wayfarer_m1_grip_fg_8dir.png` — 8-direction foreground mask (head/chin + gripping right fingers on front/west; right fingers only on East so the rod sits physically in front on his near right shoulder).
- **World, Navigation & Gameplay:**
  - `scripts/player_controller.gd` — Click-to-move + WASD/Arrows, exact door click entry, same-side riverbank fishing routing (`pathfinder.find_nearest_bank_point` keeps player on current side of river), bench sitting, tall grass encounters.
  - `scripts/village_pathfinder.gd` — Walkable grid, bridges, riverbanks (`side_pen = 28.0` to prevent unnecessary bridge crossings).
  - `scripts/hud_controller.gd` — RuneScape-style **Idle Background Fishing** (browse Skills, Bag, Wildkin, Day, Save, Menu tabs without cancelling fishing!), Bare Hook snag odds (**5%** T1–T19, **25%** T20 Solara Apex passive), floating overhead XP (private) & level-up celebration (public), hand-drawn scroll banner, top-left `In Hand` tool button (hides cleanly when stowed), organized Merchant/Tackle shop UI.
  - `scripts/interior_room.gd` & `scripts/interior_pathfinder.gd` — Building interiors, fireplaces with animated fire, chimneys extending cleanly through roofs. (Note: **indoor chair sitting is intentionally disabled** for now while keeping bench sitting active outdoors.)

---

## 3. What Is Complete & Verified on `main`

- **Sunmeadow Village Overworld:** Cobble plaza, Waystone spawn, dirt roads connecting cleanly to front steps, bridges, river + animated fishing ripple spots, night window glow & animated house lanterns, day/dusk/night cycle (subtle dusk tint), tall grass patches in north area with Wildkin encounters & 2D-style battle screen.
- **4 HD Landmark Exteriors (Option D: Crest + Hanging Sign + Colored Trim, Day & Night Verified):**
  - **Wildbound Guildhall** (starter Wildkin bonding pedestals + Guildmaster Aldric)
  - **Healer's Sanctuary** (Healer Mira — checks whether player owns a Wildkin before healing)
  - **Hook & Line Tackle** (dedicated Fishing Rods, Baits, **Daily Rotating Fresh Fish Stock**, and Fish selling; Barnaby also buys/sells fish)
  - **Baker Talia's Hearth Bakery** (specialized shop; Grocer Claire sells prisms/berries, Herbalist Bram sells tonics)
- **Full Fishing System (Lv. 1–99):**
  - **20 Fishing Rods (`T1 Reed` Lv.1 → `T20 Solara Apex` Lv.95)** with doubled gold prices (`130 G` T2 Bamboo → `64,000 G` T20 Solara Apex), real concept-art silhouettes in hand across all 8 directions & casting, and animated T13–T20 prestige VFX.
  - **10 Baits** (`Bare Hook` + 9 specialized baits) with habitat synergy across River / Pond / Lake / Ocean fish pools.
  - **Bare Hook Snag:** **5%** snag chance on T1–T19 (`"You snagged a [Fish Name]!"`) and **25%** as the **T20 Solara Apex Rod's** special passive.
  - **Idle Background Fishing:** Open Skills, Bag, Wildkin, Day, Save, or Menu while fishing keeps running and refreshes live.
  - **Same-Side Riverbank Routing:** Clicking active river spots always routes to the nearest walkable bank on your current side of the river.
  - **Fish Weight/Size/Trophy Stacking & Economy:** Lowered balanced fish sell values scaling by weight & trophy rarity.
- **All Skills Curve:** Steep RuneScape-inspired Lv. 1–99 exponential XP progression.

---

## 4. IMPORTANT — Current Temporary Test-Mode State

EJ's synced account (`dev_saves/ej_account_save.json`) is **currently stocked strictly for fishing testing**:
- **Fishing Level 99** (`12,752,106 XP`)
- **All 20 Fishing Rods** in `Bag → Tools`
- **100× of all 9 Baits** in `Bag`
- **Unbound** (before picking a starter Wildkin)

**Planned Production Progression (Do NOT forget later):**
- In the real game progression, new players cannot leave the starter area until bonding with their starter Wildkin, and **cannot fish without a pole** — they earn their first fishing rod later via a dedicated **Fishing Quest in another town**. Keep this in mind whenever EJ is ready to reset his test account or wire up the real progression/quest gate.

---

## 5. Technical Quirks to Remember on Windows

- **No Python installed** on this workstation (use PowerShell + inline C# `Add-Type -ReferencedAssemblies System.Drawing` for fast image processing).
- **Summer Engine binaries** (typical Windows install path — adjust username if different on second PC):
  - Runtime: `%LOCALAPPDATA%\Summer\engines\summerengine-1.0.6\summerengine.exe`
  - Headless Importer: `%LOCALAPPDATA%\Summer\engines\summerengine-1.0.6\summer-export.exe` (`--headless --path <proj> --import --quit`)
- Always check `git status` and avoid committing `.import` or `.uid` metadata noise.
