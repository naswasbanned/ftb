# Feed the Beast — Design & Alignment Questionnaire (LOCKED v2.0)

**Status:** ✅ All 30 questions answered by Project Lead on 2026-11-28. Locked into [`PRD.md`](./PRD.md) v2.0.

---

## Section 1: Game Identity, Art & Team Workflow
- **Q1 (Art Style):** **B, with elements of C** — Cool stylized monster-battler with optional goofy/mutant charm.
- **Q2 (Team Split):** **2 Scripters + 1 Artist**.
- **Q3 (UI Workflow):** **Teammate will design ScreenGuis in Roblox Studio** (keep UI logic modular & clean to bind to Studio-built ScreenGui templates!).
- **Q4 (Pacing):** **B — Mid-paced RPG buildcrafter** (deliberate feeding choices, tactical battles, meaningful progression).

## Section 2: RNG Food & Feeding Mechanics
- **Q5 (RNG Economy & Pity):** Keep 30s free rolls (max 10), 25 Coins/roll, Rare+ pity at 10, Epic+ pity at 50, **PLUS guaranteed Mythic at 500 rolls**.
- **Q6 (Click-to-Feed UX):** Click beast -> opens UI with **beast visible on top** and **food list at the bottom**; clicking/dragging food triggers an **animated feeding motion (spammable!)** — **hand-feed** motion when baby (Stage 1), **throwing food** motion when more adult (Stage 2+).
- **Q7 (Fullness / Belly):** **Fullness is progression for leveling up & evolving** (NOT a battle-energy lockout).
- **Q8 (Food Stat Scaling & Rarity Roles):** Fine stat scaling **`0.1 – 3.0`** (e.g., HP `0.2 – 1.5`, Agility/SPD, ATK, DEF). **Common → Rare** = stats only. **Epic & Legendary** = higher stats + add/teach Moves. **Mythic & Secret** = grant **Ultimate Moves**.
- **Q9 (Risky/Cursed Foods):** **Yes, keep risky foods!**
- **Q10 (Duplicate Food Sink):** **A & B** — **Sell** extra foods for Coins AND **Cook/Combine** lower-rarity foods into higher ones.

## Section 3: Beasts, Leveling, Acquisition & Evolution
- **Q11 (Starting Beasts):** **B** — Player **chooses 1 Starter Beast**, then earns additional beasts via **PvE**.
- **Q12 (Getting New Beasts):** **All combined** — Biome Eggs (Coins), PvE Capture/Recruit, Boss Drops, AND **RNG Beast Dispenser** for Event / Meta beasts.
- **Q13 (Level Cap & Evolution Milestones):** **Max Level = 100** on every beast. Evolutions at **Lv. 20 → Lv. 45 → Lv. 80 → Lv. 100** (5 total forms!).
- **Q14 (Evolution Trigger):** **Starter Beasts** = Option A ("EVOLVE!" button on Level + Diet Affinity). **Special Beasts** = Option B (also requires an **Evolution Catalyst**).
- **Q15 (Launch Roster Size):** **3 Starter Beasts + ~5 Special Beasts** (8 base families).
- **Q16 (Visual Mutations / Cosmetic Foods):** Do **not** force accessory mutations on normal foods; instead create dedicated **fun cosmetic foods** (e.g., *"this food makes your beast look..."*).

## Section 4: Personal Plot & World Layout
- **Q17 (Plot & Pens):** Start with **3 Pens**, max **9 Pens** (2 more via Coins = 5 F2P; remaining 4 via Robux). Pens give **no passive perk** — pens are strictly for **Feeding**. The Plot itself looks like an **open field** containing **egg hatching** and **non-penned beasts hanging out**.
- **Q18 (Hub & Arena Rework):** Need permanent Hub + fixed Plot Pads. **Remove the old `Workspace.BattleArena`** — doesn't fit 3v3 and needs a proper rework.
- **Q19 (Session Size & Plot Sharing):** **8 players per session**, sharing plot views and able to interact with each other.

## Section 5: 3v3 Battle System (PvE & Live PvP)
- **Q20 (3v3 Turn Structure):** **Team Turn System** — Each turn belongs to **1 player**; that player controls all **3 beasts simultaneously** (`1 move per beast` per turn), then presses **End Turn** to hand control to the opponent. Repeats until one side loses.
- **Q21 (Energy System):** **Shared Team Energy per turn, default = 5 Energy** (refills at start of each team turn).
- **Q22 (Elements & Statuses):** **Good** (keep 6 elements in 2 triangles + 6 core statuses).
- **Q23 (3D Arena Visibility):** **Correct** (PvE client-side, Live PvP server-side for spectators).
- **Q24 (Live PvP Rules):** (1) **30-second turn timer** or until **End Turn**; timeout skips turn with **0 moves**; (2) **Casual** mode for now; (3) Rewards: **Both Coins and Foods**.
- **Q25 (PvE Modes & 5-Player Co-op Raid):** All modes (Biome Stages, Endless Tower, Daily/Event Food Bosses, **Co-op Party Raid**: max **5 players = 15 beasts total** vs. 1 boss scaled to party size, in a **dedicated Raid Arena** with its own camera angle).

## Section 6: Trading & Economy
- **Q26 (Tradeable Items):** **A** — **Beasts + Foods**.
- **Q27 (Trading Rules & Player Leveling):** (1) Add a **Player Level** system; Trading unlocks at **Player Level 50**; (2) Cannot trade last beast + **Special Beasts cannot be traded before Beast Level 45**; (3) Favorite / Trade-Lock flag.
- **Q28 (Coin Sinks):** **2 extra Pens** (rest Robux), **Plot Decorations**, **New Beast Eggs**, and **Special Beast Treatments** (temporary pre-battle boosts like `+10 ATK` that run out).

## Section 7: Monetization, Saving & Architecture
- **Q29 (Monetization):** Keep fair light Robux shop + add **Battle Pass** next.
- **Q30 (Architecture & API):** **Studio Access to API Services is now ENABLED**. Use **Single Roblox Place** architecture for Plots + Hub + PvE + Casual PvP + Trading (fastest load times & cleanest 2-scripter workflow; optional sub-place only later if large cross-server Ranked/Raids require it).
