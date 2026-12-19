# Wildbound: Chronicles of Solara — Cross-PC Project Handoff

**Last Updated:** 2026-12-19  
**Latest Feature:** Cooking Skill (Lv. 1–99) + OSRS-Style Player-Made Fire-Making  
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
- **Woodcutting System (Verified & Complete — OSRS-Style Rolls):**
  - **20 Axes** (`flintstone_axe` → `solara_apex_axe`), **7 Choppable Tree Tiers & Logs** (`birch`, `oak`, `pine`, `willow`, `ironbark`, `yew`, `aetherwood`), true 3D 8-direction backpack carry, 4-frame full-body right-hand sideways chop animation with curled-fingers grip overlay, RuneScape-style per-swing Success % (`low_chance → high_chance` interpolated Lv. 1–99 × Axe tier, soft 6-swing pity), level-scaled Crisp Split Double % (`0% → 50%`) & Forest Cache % (`3.5% → 18.0%`), Rowan's Workshop bulk Sell All Timber, and 37 verified walkable timber trees.
- **Harvesting System (Verified & Complete — OSRS-Style Rolls):**
  - **20 Progressive Forager's Sickles / Botanical Billhooks** (`flint_sickle` → `solara_apex_sickle`, Lv. 1 → Lv. 95) with true 3D 8-direction backpack carry, right-hand harvesting sweep animation, and T15–T20 prestige auras.
  - **8 Progressive Flora & Fungi Tiers (23 Walkable Nodes across 9 Species):** Lv.1 Wild Berry Bush & Crisp Sunapple Tree, Lv.12 Meadow Mushroom Patch, Lv.25 Blossom Peach Tree & Silvermint Herb, Lv.40 Golden Lavender Bush, Lv.55 Twilight Glowcap Mushrooms, Lv.70 Starberry Briar, and Lv.85 Ancient Aetherbloom — with RuneScape-style per-swing Success %, level-scaled Double (`0% → 50%`) & Rare Find (`3.5% → 18.0%`), visual depletion/regrowth, live Harvesting Dock, `Bag → Harvest` tab, and Herbalist Bram's Sickles & Remedies Shop (+ Sell All Harvest).
- **Mining System (NEW — Verified & Complete — OSRS-Style Rolls):**
  - **20 Progressive Mining Pickaxes** (`flint_pickaxe` → `solara_apex_pickaxe`, Lv. 1 → Lv. 95) with true 3D 8-direction backpack carry, right-hand mining swing animation + metallic clink/spark FX, and T15–T20 prestige auras.
  - **8 Progressive Ore Tiers** (`copper_vein` Lv.1 → `tin` Lv.10 → `iron` Lv.22 → `silver` Lv.35 → `gold` Lv.48 → `mythril` Lv.60 → `sunstone` Lv.72 → `aether_crystal_vein` Lv.85) + **3 Rare Uncut Gem Finds** (`uncut_sunquartz`, `uncut_sapphire`, `uncut_amethyst`), weighted spawn-spot architecture ready for future caves/cliffs, and **1 test Copper Ore Vein** tucked off in the northeast Sunmeadow woods (`26.5, -27.5`) that shatters/disappears when depleted and respawns in place after 22s.
  - **Rowan's Pickaxes & Ore Forge** (2nd shop on Carpenter Rowan), `Bag → Ores` tab, and live slate-gold Mining Dock.
- **Cooking & OSRS-Style Fire-Making System (NEW — Verified & Complete — Player-Made Fires Only):**
  - **OSRS Fire-Making:** Open `Bag → Timber` (or `All`) and click **`Light Fire`** on any chopped log (`birch_logs` Lv.1 → `oak_logs` Lv.15 → `pine_logs` Lv.28 → `willow_logs` Lv.40 → `ironbark_logs` Lv.55 → `yew_logs` Lv.68 → `aetherwood_logs` Lv.80). Consumes 1 log, awards Fire-Lighting Cooking XP, spawns a live hand-painted crackling campfire (`prop-player-campfire-25d.png` + `StorybookFire` + flickering `OmniLight3D` — mystical cyan-gold for Aetherwood!) right at your feet, and steps cleanly aside facing the fire. Higher-tier wood burns longer (`90s → 320s`), cooks faster (`1.00x → 1.38x`), and adds up to `+18%` burn-protection mastery! Clicking **`Stoke Fire`** inside the campfire modal (or lighting another log next to an active fire) feeds logs to extend & upgrade the flames. *(Per EJ: no permanent village/indoor hearths yet — player-made campfires only!)*
  - **16 Escalating Recipes (Lv. 1–90 Foods & Brewed Potions/Elixirs):** Combines Fishing + Harvesting ingredients (raw regular fish, Sunberries, Crisp Sunapples, Woodland Chanterelles, Silvermint Leaves, Golden Lavender, Twilight Glowcaps, Starberries, Ancient Aetherblooms) into hand-painted dishes & potions (`assets/sprites/cook-*.png`) — from `Pan-Seared Minnow Skewer` (Lv.1) & `Sunberry Campfire Jam` (Lv.5) up to `Silvermint Focus Tea`, `Golden Lavender Elixir`, `Twilight Glowcap Broth`, `Cedar-Plank Salmon`, `Starberry Tart`, and `Royal Solara Sturgeon Feast` (Lv.90).
  - **Usable Everywhere:** Eat/Drink from `Bag → Cooked` for Wildkin healing + live timed skilling buffs (shown in the **Top-Left Active Food Buff Pill** — speeds up Fishing, Woodcutting, Harvesting, Mining, and boosts +All Skill XP), use directly inside the **Wildkin Battle Satchel** (HP healing / Full Party heal / +Aether Surge charge), or sell dishes at Baker Talia's Hearth Bakery!
  - **Trophy-Safe & OSRS Mastery Curve:** `★ Trophy` fish are strictly protected and never consumed; burn odds start at `62%` at unlock and climb to `100% Zero-Burn` at each recipe's `no_burn_level`, plus Chef's Double Batch (`0% → 25%` across Lv. 1–99).
- **Quick Tool Belt & Per-Skill Bag Tool Sub-Tabs:**
  - Bottom-right **4-Slot Quick Tool Belt** (`[1]` Rod, `[2]` Axe, `[3]` Sickle, `[4]` Pickaxe) with 1-click / `1`–`4` instant equip/stow, right-click Bag swap, and auto-replace per skill when equipping from Bag.
  - `Bag → Tools` includes skill filter sub-tabs (`All Tools`, `Fishing Rods`, `Axes`, `Sickles`, `Pickaxes`).
- **Saved Feature Roadmap:** See `ROADMAP_IDEAS.md` for EJ's saved backlog (Cooking/Hearth, Collection Log + Luminous Skilling Wildkin, Live Bounty Board, Dusk/Night Fireflies & Atmosphere, Wildkin Follower Emotes).
- **All Skills Curve:** Steep RuneScape-inspired Lv. 1–99 exponential XP progression (cached O(1) lookup, 100% golden Lv.99 bars).

---

## 4. IMPORTANT — Current Temporary Test-Mode State

EJ's synced account (`dev_saves/ej_account_save.json`) is **currently stocked for testing all 4 Gathering Skills**:
- **Fishing Lv. 99** | **Woodcutting Lv. 99** | **Harvesting Lv. 99** | **Mining Lv. 99**
- **All 80 Progressive Tools** (`20 Rods` + `20 Axes` + `20 Sickles` + `20 Pickaxes`) in `Bag → Tools`, with all 4 Tier 20 Solara Apex tools pinned to the **4-Slot Quick Tool Belt** (`solara_apex_pickaxe` equipped)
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
