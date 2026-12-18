# Wildbound: Chronicles of Solara — Cross-PC Project Handoff

**Last Updated:** 2026-12-18  
**Latest Synced Commit:** `962f059` (Fishing finalized + Woodcutting system added)  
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
4. **Always Launch Live Game Properly in `--maximized` (Windowed — Never Trap Fullscreen):**
   - On Windows, launching a GUI process from a non-daemon shell kills it on exit. Always launch the live game via `Start-Process ... --maximized -Wait` in a background daemon (`IsDaemon: true`), then bring the window to the foreground with Win32 `SetWindowPos` + `SetForegroundWindow`. Players can toggle Fullscreen/Windowed anytime with `F11`, `Alt+Enter`, or inside the in-game Menu.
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
- **Hero & Equipped Tool System (20 Fishing Rods + 20 Woodcutting Axes — Backpack Carry + Active 3D Cast/Chop):**
  - `scripts/hero_hd2d.gd` — 8-directional HD-2D Wayfarer M1 hero (`Idle`, clean 6/4-frame base `Walk`/`Run`, `Sit`, `Fish`/Cast, `Chop`/Woodcutting), outfit dye shader, **Backpack-Mounted Carry** (`~0.74–0.78×` stowed length strapped snugly across the backpack on N/NE/NW, leaning inward flush along the pack on E/W, behind torso on S/SE/SW).
  - **Fishing Rods (APPROVED & FINALIZED):** Full-length 100% pole-free hands & 3D water-aimed two-handed casting (`875deb6`); `assets/sprites/rods_long/rod_long-<id>.png` (`512×512` elongated straight-axis rods); Tier 14 (Lv. 65) **Mythril-Spun** & Tier 15 (Lv. 70) **Stormglass** swapped (`19a1980`); breathing glow & living energy sparks strictly on **Lv. 70–95 (T15–T20)** rods while T1–T14 stay clean (`05b6e4f`).
  - **Woodcutting Axes (NEW — ACTIVE FOCUS `962f059`):** 20 hand-painted axes (`flintstone_axe` → `solara_apex_axe`), Bag icons (`assets/sprites/axe-*.png`), full-res world sprites (`assets/sprites/axes_hi/axe_hi-*.png`), backpack carry & 3D chop swing animation, 7 choppable tree tiers & log items (`oak`, `birch`, `pine`, `willow`, `yew`, `ironbark`, `aetherwood` — `assets/sprites/log-*.png` & `prop-tree-{willow,yew,ironbark,aetherwood}-25d.png`), wired across `game_state.gd`, `hero_hd2d.gd`, `hud_controller.gd`, `player_controller.gd`, `sunmeadow_gameplay.gd`, `interior_controller.gd`, and `audio_manager.gd`.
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
- **Full Fishing System (Lv. 1–99 — APPROVED & COMPLETE):**
  - **20 Fishing Rods (`T1 Reed` Lv.1 → `T20 Solara Apex` Lv.95)** with doubled gold prices (`130 G` T2 Bamboo → `64,000 G` T20 Solara Apex), elongated backpack carry + 3D water-aimed casting, Mythril (T14 Lv.65) / Stormglass (T15 Lv.70) order, and breathing glow + energy sparks on **T15–T20 (Lv.70–95)**.
  - **10 Baits** (`Bare Hook` + 9 specialized baits) with habitat synergy across River / Pond / Lake / Ocean fish pools.
  - **Bare Hook Snag:** **5%** snag chance on T1–T19 (`"You snagged a [Fish Name]!"`) and **25%** as the **T20 Solara Apex Rod's** special passive.
  - **Idle Background Fishing:** Open Skills, Bag, Wildkin, Day, Save, or Menu while fishing keeps running and refreshes live.
  - **Same-Side Riverbank Routing:** Clicking active river spots always routes to the nearest walkable bank on your current side of the river.
  - **Fish Weight/Size/Trophy Stacking & Economy:** Lowered balanced fish sell values scaling by weight & trophy rarity.
- **Woodcutting System (Verified & Complete):**
  - **20 Axes** (`flintstone_axe` → `solara_apex_axe`), **7 Choppable Tree Tiers & Logs** (`birch`, `oak`, `pine`, `willow`, `ironbark`, `yew`, `aetherwood`), true 3D 8-direction backpack carry, 4-frame full-body right-hand sideways chop animation with curled-fingers grip overlay, honest Forest Cache odds (`3.5%–15.0%`), `0.55s` speed floor, Rowan's Workshop bulk Sell All Timber, and 37 verified walkable timber trees.
- **Harvesting System (NEW — Verified & Complete):**
  - **20 Progressive Forager's Sickles / Botanical Billhooks** (`flint_sickle` → `solara_apex_sickle`, Lv. 1 → Lv. 95) with true 3D 8-direction backpack carry, right-hand harvesting sweep animation, and T15–T20 prestige auras.
  - **8 Progressive Flora & Fungi Tiers (23 Walkable Nodes across 9 Species):** Lv.1 Wild Berry Bush & Crisp Sunapple Tree, Lv.12 Meadow Mushroom Patch, Lv.25 Blossom Peach Tree & Silvermint Herb, Lv.40 Golden Lavender Bush, Lv.55 Twilight Glowcap Mushrooms, Lv.70 Starberry Briar, and Lv.85 Ancient Aetherbloom — with visual depletion/regrowth, live Harvesting Dock, `Bag → Harvest` tab, and Herbalist Bram's Sickles & Remedies Shop (+ Sell All Harvest).
- **All Skills Curve:** Steep RuneScape-inspired Lv. 1–99 exponential XP progression (cached O(1) lookup, 100% golden Lv.99 bars).

---

## 4. IMPORTANT — Current Temporary Test-Mode State

EJ's synced account (`dev_saves/ej_account_save.json`) is **currently stocked for Fishing + Woodcutting + Harvesting testing**:
- **Fishing Level 99** (`12,753,625 XP`) | **Woodcutting Level 99** (`12,753,625 XP`) | **Harvesting Level 99** (`12,753,625 XP`) | **Mining Level 1**
- **All 20 Fishing Rods** + **All 20 Woodcutting Axes** + **All 20 Forager's Sickles** in `Bag → Tools`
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
