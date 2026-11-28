# Product Requirements Document (PRD): Feed the Beast

**Version:** 2.0 (Locked Design Spec)  
**Last Updated:** 2026-11-28  
**Platform:** Roblox (Single-Place Core Architecture — PC, Mobile, Tablet, Console)  
**Toolchain:** Rojo + Rokit + Wally + Luau + Git  
**Team Size:** 3 Developers (**2 Scripters + 1 Artist**; Studio-designed ScreenGuis bound by Luau controllers)  
**Art & Tone:** Cool stylized monster-battler with optional goofy/chaotic mutant charm; mid-paced RPG buildcrafter  

> Related Docs: [`DESIGN_QUESTIONS.md`](./DESIGN_QUESTIONS.md) | [`ARCHITECTURE.md`](./ARCHITECTURE.md) | [`GAME_DATA_SPEC.md`](./GAME_DATA_SPEC.md) | [`CHECKLIST.md`](./CHECKLIST.md) | [`REVISIONS.md`](./REVISIONS.md)

---

## 1. Executive Summary & Core Pillars

**Feed the Beast** is a Roblox RPG creature-raising and tactical 3v3 turn-based battler driven by an **RNG Food System**. Players pick 1 Starter Beast, acquire more through PvE, Biome Eggs, Boss Drops, and an Event/Meta RNG Beast Dispenser, and raise them on an open-field **Personal Plot** (shared 8-player server) equipped with dedicated **Feeding Pens**.

Every food scales beast stats incrementally (`0.1 – 3.0`), fills their **Fullness progression** toward Level `100` and **4 Evolution Tiers** (`Lv. 20 / 45 / 80 / 100`), and—at Epic+ rarities—teaches **Moves** and **Ultimate Moves** (plus dedicated fun cosmetic foods!). Players battle in **Team-Turn 3v3** combat with **5 Shared Turn Energy** across PvE, Live Casual PvP, and **5-Player / 15-Beast Co-op Party Raids**, and trade beasts & foods once they reach **Player Level 50**.

---

## 2. Core Systems (Locked v2.0 Spec)

### 2.1 RNG Food System & Feeding
- **Dispenser Economy & Pity:**
  - Free Roll regenerates 1 every 30s (max 10 stored); Coin Roll = 25 Coins.
  - Transparent odds: Common `55%`, Uncommon `25%`, Rare `12%`, Epic `5.5%`, Legendary `2.0%`, Mythic `0.45%`, Secret `0.05%`.
  - **Pity Guarantees:** `Rare+` every **10 rolls**, `Epic+` every **50 rolls**, **`Mythic+` every 500 rolls**.
- **Food Scaling & Rarity Roles:**
  - **Common → Rare:** Pure fine-grained stat growth (`0.1 – 3.0` per stat, e.g., HP `0.2 – 1.5`, ATK, DEF, SPD/Agility) + Fullness/Level progression + Diet Affinity.
  - **Epic & Legendary:** Higher stat growth + **Teach / Add Moves** (player selects Move Slot 1–4; Move Lock protects favorites).
  - **Mythic & Secret:** Massive stat growth + **Teach Ultimate Moves**.
  - **Risky / Cursed Foods:** Kept in pool for high-risk buildcraft trade-offs.
  - **Cosmetic Fun Foods:** Separate dedicated fun foods that apply cosmetic visual looks (*"this food makes your beast look..."*) without forcing unwanted accessories onto regular stat/move foods.
- **Duplicate Food Sinks:** Players can **Sell** unwanted foods for Coins AND **Cook / Combine** lower-rarity foods into higher-rarity dishes.
- **Click-to-Feed UX (Spammable!):**
  - Clicking a penned beast opens a clean split-view: **Beast centered/visible on top**, **Food List docked at the bottom**.
  - Clicking/dragging food plays a **spammable feeding animation**: **Hand-Feed motion** for Baby beasts (Stage 1), **Throwing Food arc** for Adult/Evolved beasts (Stage 2+).
- **Fullness = Progression:** Fullness is **not** a battle-energy lockout; feeding fills Fullness to level up and progress toward evolution!

### 2.2 Beasts, Acquisition, Leveling & Evolution
- **Launch Roster:** **3 Starter Beasts** (`Pebble Pup`, `Spark Kit`, `Slime Grub`) + **5 Special Beasts** (8 base families).
- **Starter & Acquisition:**
  - New players **choose 1 Starter Beast** on first join.
  - Earn more beasts via **PvE rewards/capture**, **Biome Eggs (Coins)**, **Boss Drops**, and an **RNG Beast Dispenser** featuring Event/Meta beasts.
- **Leveling & 5-Form Evolution Curve:**
  - **Beast Max Level:** `100`.
  - **Evolution Milestones:** Stage 1 → Stage 2 at **Lv. 20** → Stage 3 at **Lv. 45** → Stage 4 at **Lv. 80** → Stage 5 (Final Apex) at **Lv. 100**.
  - **Starter Beasts:** Evolve via **"EVOLVE!"** button once Level + Diet Affinity thresholds are met.
  - **Special Beasts:** Require Level + Diet Affinity + an **Evolution Catalyst** item.
- **Player Level System (Account Progression):**
  - Separate **Player Level** earned from feeding, winning PvE/PvP battles, evolving beasts, and discovering Beastiary/Cookbook entries.
  - Unlocks **Trading at Player Level 50** (and scales Battle Pass / milestone rewards).

### 2.3 Flying Sky-Island Lobby, Central Colosseum & 8 Ringed Plots
- **Theme:** Entire main lobby is a **Flying Sky-Island** suspended above clouds with rocky crystal-cored undersides, stylized grass/sandstone trim, and drifting sky-islets.
- **Central Grand Colosseum (`Workspace.Arenas.Arena3v3` at `0, 0, 0`):** Circular Roman-style Colosseum with stepped spectator seating, marble pillars, glowing braziers, 4 grand open gates, and 3v3 battle pads at the center of the island.
- **8 Players per Server (Wide Circular Ring):** 8 spacious floating open-field **Plot Islands** (`PlotPad_1..8`) circle the Central Colosseum at `R = 240` studs (~110+ studs of open sky gap between plots) connected by wide stone sky-bridges.
- **Plot Layout:** Open grass field containing:
  - **Feeding Pens** (dedicated strictly to feeding; no passive perks). Start with **3 Pens**, max **9 Pens** (**+2 via Coins** = 5 F2P; **+4 via Robux**).
  - **Egg Hatching Nest** + **Free-Roaming Field** where non-penned beasts hang out visibly.
  - **Plot Decorations** purchased with Coins/Robux.
- **Co-op Raid Boss (Event Lobby):** Accessed via UI (and Hub Event Portal) -> **teleports party to a separate Event Raid Lobby** (not placed on the main sky-island!).

### 2.4 3v3 Team-Turn Combat (PvE, Live PvP & 15-Beast Raids)
- **Team-Turn Flow (Manual & Auto):**
  - Each turn belongs to **1 player/side**.
  - The active player commands all **3 living beasts** (`1 move per beast` per turn) spending from **5 Shared Team Energy** (refreshes to 5 at the start of every team turn).
  - Player clicks **End Turn** when finished to pass the turn to the opponent (or toggles **AUTO** anytime).
  - **Turn Timer (Live PvP):** **30 seconds** per turn; if no interaction occurs, the turn skips with **0 moves**!
- **Elements & Statuses:** 6 Elements in two triangles (`Pyro > Nature > Frost > Pyro`, `Volt > Venom > Void > Volt`, `1.25x / 0.80x`) + 6 Statuses (`Burn`, `Poison`, `Frostbite`, `Shock`, `Shield`, `Stun`).
- **Pre-Battle Treatments:** Temporary Coin-bought boosts (e.g., `+10 ATK for 3 battles`) that expire after battle uses.
- **Battle Modes:**
  - **PvE Stage Ladders & Bosses** (client-side 3D arena rendering so players never collide).
  - **Endless Tower** & **Daily/Event Food Bosses**.
  - **Live Casual 3v3 PvP** (server-side 3D arena so hub players can spectate; awards **Coins + Foods**).
  - **Co-op Party Raid:** Up to **5 players (15 beasts total)** fighting 1 Raid Boss scaled to party size, in a dedicated **Raid Arena** with a wider boss camera angle.

### 2.5 Trading, Economy & Fair Monetization
- **Trading (Beasts + Foods):**
  - Unlocks at **Player Level 50**.
  - Cannot trade away your last beast; **Special Beasts cannot be traded until Beast Level 45**; Favorite/Trade-Lock protection; two-stage Ready + 5s countdown + `ProfileStore` atomic anti-dupe swap.
- **Coin Sinks:** RNG Food Rolls, **2 Extra Pens** (Pens 4–5), Plot Decorations, Beast Eggs, and temporary **Special Beast Treatments**.
- **Fair Robux Shop + Battle Pass:** VIP Cosmetic Pack, Multi-Roll/Auto-Roll QoL, Expanded Bag/Vault, Extra Pens (Pens 6–9), Server-Wide Luck Boost, Plot Themes/Cosmetics, and a seasonal **Battle Pass**.
- **Persistence:** Studio API Services enabled -> live `ProfileStore` saving active in single-place architecture.
