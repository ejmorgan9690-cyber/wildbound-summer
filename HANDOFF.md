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
- **Milestone 3B — High-Detail VRoid Anime 3D Hero Pipeline + Live 3D Character Creator (COMPLETE & GPU-VERIFIED):**
  - **High-Detail VRoid Anime 3D Rigs (`assets/models/hero_anime/`):** Replaced low-poly Quaternius base meshes with 6 high-detail **VRoid anime 3D rigs** (`vroid_male_1..3.glb`, `vroid_female_1..3.glb`) featuring 1024×1024–2048×2048 hand-painted anime eyes, eyelashes, sculpted layered anime hair strands, and detailed layered jackets/vests/pants/boots — imported natively into Godot 4.7 with zero external plugins and \$0 credits.
  - **Drop-In Custom VRoid Studio Support:** Place any custom exported `.vrm` (renamed to `.glb`) at `assets/models/hero_custom/<preset_id>.glb` and `HeroModel3D` loads it automatically with MToon cel-shading, Top/Bottom color dyes, and 60 FPS animations!
  - **60 FPS Humanoid Animation Retargeter (`scripts/vroid_anim_retargeter.gd` + CC0 `AnimationLibrary_Godot_Standard.gltf`):** Pure GDScript mathematical retargeting from CC0 Quaternius Universal Animation Library onto ANY VRoid `J_Bip_*` skeleton (`Idle`, `Walk`, `Run`/`Jog_Fwd`, and real mocap `Sitting_Idle` for Fountain benches!) wired through `AnimationTree` StateMachine crossfades.
  - **Textured Anime MToon 2-Band Cel-Shader (`shaders/anime_toon_3d.gdshader` + alpha-aware `shaders/hero_outline_3d.gdshader`):** Mobile-safe (PC Steam + Android Google Play) 2-band warm storybook cel-shading preserving painted anime eyes/lashes/folds, vivid independent Top (6 options) & Bottom (6 options) recoloring even on dark base textures, and alpha-scissor-aware thin warm espresso ink outlines.
  - **Reusable 3D Hero Controller (`scripts/hero_model_3d.gd`, `HeroModel3D`):** All 6 presets (`Wayfarer M1`, `Scout M2` with golden scarf, `Scholar M3`, `Wayfarer F1`, `Scout F2`, `Scholar F3` with gold hoops), sculpted 3D leather adventurer backpack with rolled bedroll & gold buckles, live 360° movement & sprint (`scripts/player_controller.gd`), and live interactive 3D `SubViewport` turntable in `scripts/title_screen.gd`.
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
