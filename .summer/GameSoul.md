# Meadowborn: Chronicles of Solara (Summer Engine)

## Core Vision (priority: locked)
- **Official Title:** **Meadowborn: Chronicles of Solara** *(rebranded from "Wildbound" for a 100% original Steam-clear identity)*.
- **Genre:** Stylized 3D Storybook Creature-Collector + RuneScape-inspired 1–99 Skills RPG/MMO.
- **Visual Style (Option A — True 2.5D / HD-2D):** Real 3D stylized storybook world (rolling hills, sunken winding rivers, angled arched stone bridges, 3D cottages/guildhall/barn/fountain/market stalls, warm sunlight & shadows under a tilted 3/4 camera) populated with crisp illustrated 2D sprite characters and Wildkin casting real 3D shadows.
- **Target Platforms (priority: locked):** Steam (Windows/Linux/Mac) and Google Play Store (Android). Keep shaders, lighting, and draw calls mobile-safe (`gl_compatibility` / `mobile` renderer compatible; no `instance uniform` overuse, clean triangle budgets, touch + mouse + keyboard + gamepad input).
- **Language:** GDScript (`.gd`).
- **Asset & Cost Rule (priority: locked):** ZERO paid Summer Studio cloud credits (`assets.generate_*`). Build all 3D geometry locally via Godot/Summer scene scripting (`summer_run_script`), Blender fabrication if installed, and painted textures/sprites from Antigravity or `C:\Users\ejmor\.gemini\antigravity\scratch\wildbound`.
- **Reference Rough Draft:** `C:\Users\ejmor\.gemini\antigravity\scratch\wildbound` (untouched read-only backup holding early Wildkin species, moves, RuneScape 1–99 skill curves, quests, NPC dialogues, items, and sprites).

## World Identity & Regional Lore (priority: locked)
- **Sunmeadow Valley (The Cozy "Shire" Starting Home):** A peaceful, tucked-away sunlit valley of quiet rivers, warm hearths, fertile meadows, and friendly neighbors. Almost nobody from Sunmeadow ever leaves the valley to chase adventure across Solara — making a hero from Sunmeadow completely unexpected.
- **Regional Folk-Names Across Solara:** Every major region of Solara has its own folk-name for people raised under its Waystone:
  - **Sunmeadow Valley → *Meadowborn***: Known across Solara as warm, self-reliant homesteaders and skilled crafters/gatherers. Outsiders often underestimate them as simple valley folk until a Meadowborn shows up with a loyal team of Wildkin or a Lv. 99 Mastery Cape. Raised beside Solara's oldest, calmest Waystone, Meadowborn carry a naturally steady Aether resonance that Wildkin instinctively trust.
  - **Northern Mountains / Frostpeak → *Ridgeborn*** *(or Frostborn)*
  - **Coastal / Port Regions → *Tideborn***
  - **Deep Cavern / Forge Towns → *Stoneborn***
- **Story Resonance:** Your parents (whose Sealed Letter & Heirloom Wayfarer Crystal kick off your journey) were among the rare Meadowborn who ventured beyond the valley — and the rising threat in the main story reaches Sunmeadow precisely because of what makes Sunmeadow's Waystone and its bond with Wildkin unique.
- **Main Plot Pillar (Commander Vex & the Ancient Crystals):** Commander Vex and his Syndicate are hunting down **Ancient Crystals** hidden at old shrines and ruins across Solara so Vex can claim immense elemental power for himself (with deeper motives still unrevealed early on). Your parents' rare heirloom crystal is directly connected to those ancient sites, so keep early-game story beats focused clearly on Vex's hunt for Ancient Crystals rather than overly complicated tech jargon.

## Milestone 1 — Sunmeadow Village (Concept 1: Riverbend Storybook Village)
- **Visual Blueprint:** `res://docs/concepts/concept-1-riverbend-storybook-village.jpg`
- **Core Landmarks:**
  1. Circular cobblestone Market Square with tiered 3D Stone Fountain, 4 inward-facing wooden benches, and 4 Market Stalls framing the rim.
  2. Winding northern hilltop dirt road, west & east village roads, and footpaths terminating squarely at all 11 building doors.
  3. 10 Village Buildings (NW Blue-Roofed Wayfarer Guildhall, NE Red-Roofed Sanctuary Lodge, West Plaza Blue Outfitter Shop, East Plaza Red Bakery, 3 West Cottages facing east/toward road, 3 East Cottages facing west/toward road) + Southern Red Timber Barn (11 enterable doors total).
  4. Waystone Peninsula jutting south into a winding S-curve river spanned by **Twin Angled Arched Stone Bridges** (walkable plank decks over water flowing underneath).
  5. Southern Farmlands: Red Barn, fenced Horse Paddock with grazing horses, Chicken Coop + hens, SE Carpenter Woodworking Shed + timber stacks, haystacks, and fenced Cabbage & Pumpkin Crop Plots.
