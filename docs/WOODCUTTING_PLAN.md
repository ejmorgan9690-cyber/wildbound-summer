# Wildbound: Chronicles of Solara — Woodcutting Skill Design Plan

> **Originality Principle:** Inspired by cozy open-world gathering RPGs, designed as a **100% original Wildbound system** with Solara-native tree species, original tool tiers, and Wildkin-integrated forest events. No trademarked names, formulas, or copied progression tables from external games.

---

## 1. Core Identity & World Rules

- **Skill Name:** **Woodcutting** (Lv. 1–99 mastery, tracked alongside Harvesting, Fishing, and Mining in the Skills window and floating XP popups).
- **Harvestable Tree Separation (Strict Rule):**
  - **Fruit & Blossom Trees** (Sunapple Trees, Blossom Peach Trees) remain **Harvesting-only** — you shake/pick them for fruit and Harvesting XP; they can **never** be chopped down.
  - **Wild Timber Trees** (the 5 distinct tree styles below) are **Woodcutting targets** — clicking or interacting beside them walks the player into chopping range, swings their hatchet/axe with crisp wood-chip particles & chop SFX, yields timber logs, and turns the tree into a regrowth stump before sprouting back naturally.

---

## 2. Five Wildbound Timber Tree Styles

Each style has a distinct painted silhouette already grounded in Solara's HD-2D storybook art style, scaling cleanly across Sunmeadow Village and future world regions:

| Tier | Tree Style | Unlock Lv. | Log Item | Sell Value | Regrowth Time | Where Found |
| :--- | :--- | :---: | :--- | :---: | :---: | :--- |
| **1** | **Meadow Birch** | Lv. 1 | Birch Logs | 6 G | 18 s | Sunmeadow Village hills & outskirts |
| **2** | **Sunmeadow Oak** | Lv. 15 | Sunmeadow Oak Logs | 14 G | 26 s | Sunmeadow meadows & eastern groves |
| **3** | **Highland Pine** | Lv. 30 | Highland Pine Logs | 26 G | 34 s | Northern ridge, foothills & timber routes |
| **4** | **Silver Willow** | Lv. 50 | Silver Willow Logs | 48 G | 45 s | Riverbanks, misty marshes & lake shores |
| **5** | **Ancient Aetherwood** | Lv. 70 | Aetherwood Logs | 95 G | 65 s | Deep sanctuaries, ruins & high-level groves |

*(All five timber trees use `kind: "log"` so they automatically sort into the **Fish & Loot** tab of the Explorer's Pack!)*

---

## 3. Five Original Wildbound Axe Tiers

Stored in the **Tools** tab of the Explorer's Pack (`kind: "tool"`, `unique_tool: true`). Upgrading your axe improves chop speed, bonus double-log chance, and unlocks higher-tier trees:

| Tier | Tool Name | Req. Woodcutting Lv. | Chop Speed Bonus | Bonus Log Odds | How Obtained |
| :---: | :--- | :---: | :---: | :---: | :--- |
| **1** | **Copperwood Hatchet** | Lv. 1 | Base (1.0×) | +0% | Starter woodcutting quest / Outfitter |
| **2** | **Forged Iron Hatchet** | Lv. 15 | 1.20× | +8% | Village Blacksmith / Outfitter |
| **3** | **Tempered Steel Axe** | Lv. 30 | 1.40× | +15% | Regional Craftsman Shop |
| **4** | **Starforged Silver Axe** | Lv. 50 | 1.65× | +22% | Master Carpenter / Guild Rank |
| **5** | **Solara Aether Axe** | Lv. 70 | 1.95× | +30% | Endgame Crafting / Sanctuary Trial |

---

## 4. Wildbound-Unique Gameplay Twist (Creature-Taming Synergy)

Rather than passive click-and-wait grinding, chopping timber ties directly into Wildbound's world:
- **Rhythmic Chop Feedback:** Visual axe swing, floating wood chips, subtle trunk wobble, and satisfying timber-thud SFX; a clean progress ring fills per log so players get tactile feedback on both PC and Android.
- **Canopy Rustle Events (Rare):** While felling a tree, there is a small chance a **Wildkin Forest Cache** (extra Prism, rare berry, or ancient seed) drops from the branches — OR a startled canopy-dwelling Wildkin (like **Peepchick**, **Twigsprout**, or rare species in later zones) hops down for an optional encounter!
- **Stump & Regrowth:** When a tree's log charges (2–5 logs depending on tier) deplete, it smoothly transitions to a mossy stump sprite for its regrowth timer, then pops back with leaf-flutter particles.

---

## 5. Future Downstream Uses (Later Phases)

- **Campfire & Cooking:** Burn logs at village hearths or wilderness campfires to cook caught river fish (Sunmeadow Minnow, Silver Trout, Largemouth Bass, Channel Catfish, Solara Sturgeon, etc.) into restorative trail meals for your Wildkin party.
- **Woodworking & Carpentry:** Combine logs at the Sunmeadow Woodworking Workshop to craft camp supplies, upgraded fishing rod shafts, and village furniture.
- **Village Economy & Quests:** Sell extra logs to villagers/merchants or fulfill Notice Board timber orders for Gold and Guild standing.

---

## 6. Queued Companion Design Tasks (After Fishing Testing)

1. **Exact Combat Balance Pass:** Port the tuned level-scaled damage formula and XP curve so Lv. 1 battles play smoothly without single hits chunking >50% HP or leveling after 1 fight.
2. **Full Wildkin Move Learnset & Type Chart Review:** Present the complete move-by-level table (starting with Tackle, first elemental move at Lv. 5, spaced-out utility/non-elemental moves) and type effectiveness chart for approval before implementing.
