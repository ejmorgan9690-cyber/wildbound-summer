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
- **Milestone 3 (Option A) — Rigged 3D Cel-Shaded Playable Hero + Live 3D Character Creator (COMPLETE & GPU-VERIFIED):**
  - **CC0 Rigged 3D Modular Character Pack (`assets/models/hero/`):** 8 CC0 1.0 Quaternius modular humanoid `.glb` rigs sharing an identical 62-bone `Skeleton3D` + 24 built-in 60 FPS animations (`Idle`, `Walk`, `Run`, `Wave`, `Interact`, etc.) + `LICENSE-Quaternius.txt`.
  - **Hand-Painted Storybook Cel-Shader (`shaders/hero_toon_3d.gdshader` + `shaders/hero_outline_3d.gdshader`):** Mobile-safe 2-band storybook diffuse shading with warm plum-brown shadows, subtle rim highlight, and thin warm espresso inverted-hull ink outline (`0.0046`–`0.0060`) that stays razor-sharp at every zoom (`0.65×`–`3.80×`).
  - **Reusable 3D Hero Controller (`scripts/hero_model_3d.gd`, `HeroModel3D`):** Assembles all **6 portrait-accurate presets** (`hero-male-1/2/3`, `hero-female-1/2/3`) including distinct hairstyles, skin tones, backpacks, golden scarf (Scout M2), ponytail (Wayfarer F1), and gold hoops (Scholar F3). Separate per-surface material overrides guarantee **100% independent Top / Jacket (6 options) & Bottom / Pants (6 options)** colors with **zero color bleed**. Includes `AnimationTree` StateMachine (`Idle ↔ Walk ↔ Run ↔ Sit`) with synthesized anatomically-grounded bent-knee `Sit` pose for Fountain benches.
  - **360° 3D Gameplay Navigation (`scripts/player_controller.gd`):** Smooth 360° yaw rotation following WASD/Arrows & road-aware A\* bridge waypoints, `Shift` / long-click Sprint (`Run` ↔ `Walk` ↔ `Idle`), footstep dust puffs, and grounded bench sitting side-by-side with your Wildkin follower.
  - **Live 3D Character Creator Turntable (`scripts/title_screen.gd`):** Embedded 3D `SubViewportContainer` studio with meadow pedestal right beside the Dialogue Portrait — supports click-and-drag 360° spinning, `< Turn` / `Turn >`, `Walk`/`Idle` toggle, `Random`, and instant real-time 3D preset & dye swapping.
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
