# Wildbound: Chronicles of Solara — Multi-PC Handoff & Next Milestone Brief

**Last Updated:** 2026-12-15
**Repository:** `https://github.com/ejmorgan9690-cyber/wildbound-summer` (`main`)
**Engine:** Summer Engine (Godot 4.7 desktop app — `%LOCALAPPDATA%\Summer\engines\summerengine-*\summerengine.exe`)

---

## 1. Locked Project Rules & Constraints (DO NOT VIOLATE)
1. **\$0 Paid Summer Engine Cloud Credits:** NEVER run paid `assets.generate_*` / cloud generation calls. Use only local Summer Engine tools, local GDScript/shaders, Antigravity built-in tools, and free/CC0/local assets.
2. **Target Platforms:** **Steam (PC)** and **Google Play Store (Android)** — keep everything pure GDScript, mobile-safe shaders/materials, Vulkan Forward+ & OpenGL Compatibility verified, with touch D-pad **OFF by default** (toggleable via `Pad` button).
3. **Visual & Live-Physics Verification Rule (CRITICAL):**
   - **ALWAYS** inspect real GPU screenshots via `read_file` AND run real live physics tests (`scenes/test_live_walking.tscn`) before presenting changes to the user.
   - Use **new versioned filenames** for screenshots/artifacts so the viewer never displays cached images.
   - On Windows PowerShell 5.1, use `;` (never `&&`/`||`) and launch `summerengine.exe` with `Start-Process -Wait -PassThru -NoNewWindow` for headless/offscreen scripts, or `IsDaemon: true` (`Start-Process ... -Wait`) when launching the playable window for the user.
4. **Keep Old Phaser Backup Untouched:** Do not overwrite the user's older Phaser backup repo (`ejmorgan9690-cyber/wildbound`).

---

## 2. Where We Are Right Now (Completed & Working)
- **True HD-2D Storybook Sunmeadow Village (`scenes/sunmeadow_village.tscn` built by `tools/build_sunmeadow_scene.gd`, wrapped by `scenes/sunmeadow_playable.tscn`):**
  - Sculpted 3D rolling northern hills, sunken S-curve river (`WATER_Y = -0.52`), circular cobblestone Market Square + Waystone Peninsula, flared trodden-earth doorstep aprons directly under all 11 building doors, twin `±42°` walkable 3D arched stone bridges (`BridgeSW`, `BridgeSE`) with smooth beveled entrance ramps & solid invisible side guardrails.
  - All 11 hand-painted HD-2D buildings grounded at `y = -0.05m` (`WildboundGuildhall`, `SanctuaryLodge`, `OutfitterShop`, `TaliaBakery`, `YourHomeCottage`, `RowanCottage`, `KaelCottage`, `OrinCottage`, `FernCottage`, `PipCottage`, `SunmeadowRedBarn`), solid Central Fountain, 4 inward benches, 5 market stalls, glowing Waystone Obelisk, Red Barn, Horse Pasture (3 horses) + Chicken Coop (4 hens), Carpenter Timber Shed, and multi-leaf Cabbage & ribbed Pumpkin crop plots.
- **Playable Core Mechanics (All Wired & Verified Zero-Error):**
  - `scripts/game_state.gd` (Autoload `GameState`): Character customization (`player_name`, `hero_preset`, `outfit_top_name`, `outfit_bottom_name`), versioned JSON save/load (`user://wildbound_save_v1.json`), RuneScape 1–99 OSRS XP curve, Wildkin DB, Item DB with actual drawn item icons + gold values, building door & bench catalogs.
  - `scripts/title_screen.gd` (`scenes/title_screen.tscn`): Storybook Title Screen + Character Creator with Hero Name, 6 Hero Presets (`hero-male-1/2/3`, `hero-female-1/2/3`), independent **Top / Jacket Color (6 options)** and **Bottom / Pants Color (6 options)** with color swatches, turntable preview, Randomize, and Continue Adventure.
  - `scripts/village_pathfinder.gd`: Road- & bridge-aware `AStarGrid2D` pathfinder (prefers cobblestone & dirt roads, avoids obstacles & deep water, seals bridge railings so paths only enter cleanly through open bridge mouths — live-physics verified across BOTH `BridgeSW` and `BridgeSE`!).
  - `scripts/player_controller.gd`: WASD/Arrows, Click-to-Move with A\* pathfinding, wider camera zoom (`0.65×`–`3.80×` via scroll wheel + HUD `Z-`/`Z+`), Wildkin follower, bench sitting side-by-side, footstep dust puffs.
  - `scripts/sunmeadow_gameplay.gd`: Spawns player outside `YourHomeCottage` (`(-24.6, 0.0, -10.8)`), 9 village NPCs, all 11 enterable doors, 4 fountain benches, Waystone heal+save, Sunapple & Blossom Peach fruit trees (Harvesting XP), 3 river fishing spots, outer meadow wild encounters, Day/Dusk/Night lighting toggle.
  - `scripts/interior_controller.gd` (`scenes/interior_room.tscn`): All 11 enterable building interiors including **Wildbound Guildhall** (Guildmaster Aldric + 3 Starter Pedestals: `Bramblet`, `Blazeling`, `Morphkin`), Sanctuary Lodge (free full heal), Outfitter Shop, Hearth Bakery, Your Home Cottage, and Red Barn.
  - `scripts/hud_controller.gd`: Storybook Top Bar, Parchment Toasts, Dialogue Modal, Party Modal, Pack Modal (item icons + gold values + heal/equip), OSRS 1–99 Skills Modal + Level-Up Celebration Banner, Shop Modal, Fishing Reel-In Timing Bar, Turn-Based Wildkin Battle Overlay, optional Touch D-Pad (OFF by default).

---

## 3. EXACT NEXT TASK (Approved by User — Start Here on the Other PC!)

### **Milestone 3: Upgrade Playable Hero to Option A — Real 3D Cel-Shaded Anime Character Rig (`.glb` + `Skeleton3D` + `AnimationTree`)**

**Why the user chose Option A:**
- 2D flipbook sprite walking (even with 48 painted stride frames + distance-driven cadence) still felt unnatural/stiff when navigating a 3D world with curved bridges, and thin 2D sprites got mipmap-blurred compared to the old chibi NPCs (which also clashed in art style).
- The user approved **Option A**: Keep our gorgeous **HD-2D Storybook Sunmeadow Village** (3D terrain, river, arched stone bridges, hand-painted cottages/fountain/stalls), and upgrade the **playable hero to a real rigged 3D cel-shaded anime character** based directly off the **original 6 character portraits**:
  - `assets/sprites/portrait-hero-male-1.png` (Wayfarer M1: spiky chestnut hair, teal jacket, cream V-neck shirt, brown backpack, dark slate pants, brown boots)
  - `assets/sprites/portrait-hero-male-2.png` (Scout M2: parted dark brown hair, forest-green gold-trimmed vest, golden scarf, cream laced shirt, backpack)
  - `assets/sprites/portrait-hero-male-3.png` (Scholar M3: curly fade, neat short beard, navy gold-trimmed long coat, cream shirt, backpack)
  - `assets/sprites/portrait-hero-female-1.png` (Wayfarer F1: high chestnut ponytail, cropped teal jacket, cream shirt, backpack, dark slate pants, boots)
  - `assets/sprites/portrait-hero-female-2.png` (Scout F2: long wavy dark brown hair + side braid, cobalt gold-trimmed jacket, cream laced shirt, backpack)
  - `assets/sprites/portrait-hero-female-3.png` (Scholar F3: braided updo with gold cuffs, gold hoops, crimson gold-trimmed vest, cream rolled sleeves, backpack)

**Key Requirements for Milestone 3:**
1. **NO blocky Roblox code-box models** and **\$0 paid Summer Engine credits**:
   - Inspect/source a **real, clean stylized anime/RPG 3D humanoid base rig** (`.glb` with clean `Skeleton3D` + smooth 60 FPS **Idle, Walk, Run, and Bench-Sit** animations — e.g., VRoid Studio / CC0 anime humanoid base + Mixamo/Godot retargeted animations, OR ask the user if they want to export a free VRoid Studio `.vrm`/`.glb` base or use a free open-source stylized anime `.glb` rig we can fetch/configure cleanly).
   - **Discuss the exact rig sourcing approach briefly with the user first** if any external download/VRoid export is needed before building.
2. **Hand-Painted Storybook Cel-Shader (`shaders/hero_toon_3d.gdshader`):**
   - Warm 2-band storybook cel-shading + subtle warm dark-brown inverted-hull or fresnel outline so the 3D hero looks **hand-painted** and blends seamlessly right into Sunmeadow Village's cottages, fountain, and bridges!
   - Zero blurriness at every zoom level (`0.65×`–`3.80×`).
3. **True 60 FPS 360° Movement & Navigation:**
   - Smooth character facing rotation in 360° (following both WASD and Click-to-Move A\* paths smoothly over both arched bridges!).
   - Real skeletal `AnimationTree` blending: `Idle ↔ Walk ↔ Run`, plus a real **Seated** pose with actual bent knees when sitting side-by-side with your Wildkin on any of the 4 Market Square benches!
4. **True 3D Character Customization in the Character Creator:**
   - Embed a live **3D `SubViewport` Turntable** right in the Character Creator (`scripts/title_screen.gd`) next to the **Dialogue Portrait** so the player can rotate their real 3D cel-shaded hero 360°!
   - Swap separate 3D material slots for **Top / Jacket Color (6+ options)** and **Bottom / Pants Color (6+ options)** (plus hair/skin/preset meshes) with 100% clean separation and zero shader bleed.
5. **Follow-Up (After Hero Navigation Feels Great):**
   - Bring Sunmeadow Village NPCs onto matching stylized 3D rigs/proportions so every character in town shares one cohesive art style!

---

## 4. Useful Local Commands on Windows
```powershell
# Launch playable game directly:
Start-Process -FilePath "$env:LOCALAPPDATA\Summer\engines\summerengine-1.0.6\summerengine.exe" -ArgumentList "--path","<REPO_PATH>"

# Run live physics bridge-crossing & walk verification (exits 0 on pass):
Start-Process -FilePath "$env:LOCALAPPDATA\Summer\engines\summerengine-1.0.6\summerengine.exe" -ArgumentList "--audio-driver","Dummy","--summer-offscreen","--path","<REPO_PATH>","--resolution","1600x900","res://scenes/test_live_walking.tscn" -Wait -PassThru -NoNewWindow
```
