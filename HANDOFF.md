# Wildbound: Chronicles of Solara — Multi-PC Handoff & Next Milestone Brief

**Last Updated:** 2026-12-16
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
- **High-Craft 8-Directional Hand-Painted HD-2D Hero Prototype (`Wayfarer M1` — COMPLETE & GPU-VERIFIED):**
  - **Exact Portrait-Matched Sprite Sheets (`assets/sprites/hero_hd2d/`):** Generated from `portrait-hero-male-1.png` into a 5-angle turnaround sheet, 5 directional multi-frame walk cycles (`down`, `down_right`, `right`, `up_right`, `up` -> full **8-directional movement** via clean horizontal mirroring!), and 3 dedicated hand-painted seated bench poses (`down`, `right`, `up`).
  - **2D Connected-Component Auto-Aligner (`tools/process_hd2d_hero.gd`):** Chroma-keys pure `#FF00FF` magenta with warm dark-brown edge despill (zero pink halo!), isolates every figure cleanly via 2D BFS flood-fill (zero neighbor hand/boot bleed), and locks every single frame to exact upper-torso centroid X + uniform height + boot-sole baseline inside crisp `384×420` RGBA cells.
  - **8-Directional HD-2D Controller (`scripts/hero_hd2d.gd`):** Distance-synced smooth 6-frame/4-frame walk & sprint animation (zero ice-skating), full 8-octant facing across both `±42°` arched bridges, subtle living idle breathing, organic stride bounce, momentum lean, anisotropic crisp filtering, and a grounded soft Contact AO boot shadow.
  - **Grounded Sunmeadow Village (`tools/build_sunmeadow_scene.gd` & `scenes/sunmeadow_village.tscn`):** Auto-trimmed transparent bottom padding on every building, tree, bush, barrel, stall, lamp, and sign; replaced detached flat-cardboard shadows with grounded Contact AO + directional ground shadow ovals (`assets/textures/contact_ao_soft.png`); stripped Guildhall magenta fringe; aligned all 4 Fountain Benches (`BenchNorth/South/West/East`) for cozy side-by-side sitting with Bramblet.
- **Note:** Legacy 3D VRoid test scripts (`hero_model_3d.gd`, `vroid_anim_retargeter.gd`) remain archived in repo for reference, while `player_controller.gd` and `title_screen.gd` now run the crisp `HeroHD2D` prototype pending user feedback before scaling to all 6 hero presets and Village NPCs.
- **True HD-2D Storybook Sunmeadow Village (`scenes/sunmeadow_village.tscn`, wrapped by `scenes/sunmeadow_playable.tscn`):**
  - Sculpted 3D rolling northern hills, sunken S-curve river, circular cobblestone Market Square + Waystone Peninsula, flared doorstep aprons under all 11 enterable buildings, twin `±42°` walkable 3D arched stone bridges (`BridgeSW`, `BridgeSE`), Central Fountain, 4 inward benches, 5 market stalls, glowing Waystone Obelisk, Red Barn, Horse Pasture, Chicken Coop, Carpenter Timber Shed, and Cabbage/Pumpkin plots.
- **Playable Core Mechanics (`game_state.gd`, `sunmeadow_gameplay.gd`, `interior_controller.gd`, `hud_controller.gd`, `village_pathfinder.gd`):**
  - All 11 interiors (including Wildbound Guildhall starter selection), 9 village NPCs, OSRS 1–99 Skills, Harvesting, Fishing timing minigame, Turn-based Wildkin battles, Shops, Pack/Party/Save modals, Day/Dusk/Night cycle.

---

## 3. EXACT NEXT TASK (Milestone 4 — Next Up!)

### **Milestone 4: Cohesive 3D Cel-Shaded Village NPCs & Living Town Polish**
1. **Upgrade Sunmeadow Village's 9 NPCs (+ Guildmaster Aldric inside Guildhall)** onto the same CC0 stylized 3D cel-shaded rig (`HeroModel3D` / `NpcModel3D`) with distinct outfits, hairstyles, idle animations, gentle look-at-player facing when spoken to, and matching proportions so every character in town shares one cohesive storybook art style (no more old chibi sprites clashing next to the 3D hero!).
2. **Angler Barnaby** holding a proper 3D fishing rod along Sunmeadow River with subtle casting idle animation.
3. **Optional 3D / Polished Wildkin Follower & Interior Hero Camera Polish.**

---

## 4. Useful Local Commands on Windows
```powershell
# Launch playable game directly:
Start-Process -FilePath "$env:LOCALAPPDATA\Summer\engines\summerengine-1.0.6\summerengine.exe" -ArgumentList "--path","<REPO_PATH>"

# Run live physics bridge-crossing & walk verification (exits 0 on pass):
Start-Process -FilePath "$env:LOCALAPPDATA\Summer\engines\summerengine-1.0.6\summerengine.exe" -ArgumentList "--audio-driver","Dummy","--summer-offscreen","--path","<REPO_PATH>","--resolution","1600x900","res://scenes/test_live_walking.tscn" -Wait -PassThru -NoNewWindow
```
