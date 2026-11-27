# Product Requirements Document (PRD): Feed the Beast

**Version:** 1.1  
**Last Updated:** 2026-11-28  
**Platform:** Roblox (PC, Mobile, Tablet, Console)  
**Toolchain:** Rojo + Luau + Git  
**Team Size:** 3 Developers  
**Target Genre:** Creature Collector / RNG Buildcrafter / Turn-Based & Auto Battler / Social Plot  

> Related Docs: [`ARCHITECTURE.md`](./ARCHITECTURE.md) | [`GAME_DATA_SPEC.md`](./GAME_DATA_SPEC.md) | [`CHECKLIST.md`](./CHECKLIST.md) | [`REVISIONS.md`](./REVISIONS.md)

---

## 1. Executive Summary & Vision

**Feed the Beast** is a Roblox creature-raising and battling game centered on a tactile, high-surprise **RNG Food Loop**. Players roll unpredictable, rare, and mutated foods, feed them to beasts housed in pens on their personal plot, and watch every meal permanently shape their creature—altering stats, elemental affinities, visual mutations, branching evolutions, and even **rewriting the beast's combat attacks**.

Players test their custom-fed builds in both **PvE** (biomes, bosses, endless gauntlets) and **Live PvP** (hub duels & bracketed arenas) using a dual-mode combat system: **Manual Turn-Based** for tactical mastery or **Auto-Battle** for relaxed grinding. A scam-proof **Trading System** anchors the social economy around rare mutated beasts and coveted move-changing foods.

### Design Pillars
1. **Every Meal Matters:** Food is not generic XP fodder. Every food item has a distinct mechanical identity—stat growth, attack replacement/mutation, passive traits, elemental shift, or risk/reward effects.
2. **Accessible Depth:** Anyone can enjoy rolling food, watching beasts react, and running Auto-Battle—while competitive players optimize diet paths, 4-move synergies, and Manual Turn-Based PvP counters.
3. **Social Flex & Fair Economy:** Personal plots let players show off mutated beasts; trading creates community value; monetization stays strictly light, fair, and non-pay-to-win.
4. **3-Person Scope Discipline:** Systems are modular, data-driven in Luau tables, and built around a single shared battle engine so a small team can ship fast and scale content cleanly.

---

## 2. Core Gameplay Loop

```mermaid
flowchart LR
    A["Roll RNG Food (Dispenser / Drops)"] --> B["Feed Beast on Personal Plot"]
    B --> C["Apply Effects (Stats, Moves, Affinity, Traits)"]
    C --> D{"Evolution Ready?"}
    D -- Yes --> E["Branching Diet Evolution"]
    D -- No --> F["Battle (PvE or Live PvP)"]
    E --> F
    F --> G["Earn Coins, Rare Food Rolls & Catalysts"]
    G --> H["Expand Pens / Trade with Players"]
    H --> A
```

### Session Pacing
- **Minute-to-Minute (Core Hook):** Roll food -> inspect rarity/effect -> feed beast -> watch visual reaction/stat/move change -> quick battle.
- **Session Loop (15–30 min):** Push PvE stages, challenge players in the Hub Arena, evolve a starter beast along a chosen diet branch, negotiate a trade.
- **Long-Term Retention (Days–Weeks):** Complete the **Beastiary** & **Cookbook (Food Index)**, craft ideal PvP moveset beasts, climb Ranked PvP brackets, defeat Raid Bosses, unlock all plot pens and trophies.

---

## 3. Core Game Systems

### 3.1 RNG Food System (Signature Mechanic)

Players acquire food primarily through the **RNG Feeder / Mystery Cauldron** on their plot (and in the Hub), supplemented by PvE loot tables and special events.

#### Acquisition & Pity Rules
- **Free Timed Rolls:** Regenerating free roll charges (e.g., 1 free roll every 30s, stacking up to 10) to keep early players engaged immediately.
- **Soft-Currency Rolls:** Standard and Biome-Specific Roll Pots bought with battle Coins.
- **Pity System:** Guaranteed `Rare+` every 10 rolls and `Epic+` every 50 rolls to prevent feels-bad dry streaks.
- **Odds Transparency:** Exact drop percentages displayed directly on the Roll UI (compliant with Roblox Paid Random Item & regional disclosure guidelines).

#### Rarity Tiers
| Rarity | Base Drop Rate | Typical Effect Scope |
| :--- | :--- | :--- |
| **Common** | 55.0% | Small stat bumps, basic elemental affinity, starter moves |
| **Uncommon** | 25.0% | Targeted stat growth, tier-1 status moves, minor traits |
| **Rare** | 12.0% | Strong stat jumps, specialized moves, visible scale/color tint |
| **Epic** | 5.5% | Hybrid stat+move foods, passive combat traits, glow effects |
| **Legendary** | 2.0% | Signature Ultimate moves, dual-element shifts, major mutations |
| **Mythic** | 0.45% | Game-changing attacks, cursed high-roll stats, unique visual auras |
| **Secret** | 0.05% | Ultra-rare chase foods with bespoke VFX, hidden evolution triggers |

#### Food Effect Categories
1. **Stat Shapers:** Adds to `HP`, `ATK`, `DEF`, `SPD`, or `CRIT`. Soft-capped per Evolution Stage so low-stage beasts cannot infinitely scale without evolving.
2. **Attack / Move Changers (Key Differentiator):**
   - *Teach Move:* Replaces a player-selected Move Slot (Slots 1–4) with a new attack (e.g., *Magma Pepper* teaches **Inferno Belch**).
   - *Mutate Move:* Modifies an existing attack's property (e.g., *Volt Jelly* converts a move's element to **Volt** + adds 20% Stun chance; *Venom Truffle* adds Poison DoT).
   - *Upgrade Move:* Levels up an existing move's base power or reduces Energy cost/cooldown (Tier I -> Tier III).
   - **Anti-Accidental-Overwrite UX:** Whenever a food modifies moves, the Feeding UI opens a **Move Slot Picker** showing current moves vs. incoming move/mutation, plus a **Move Lock** toggle on treasured moves.
3. **Diet Affinity Shifters:** Increments elemental appetite points (`Pyro`, `Frost`, `Volt`, `Venom`, `Nature`, `Void`) that govern branching evolutions.
4. **Traits & Cosmetic Mutations:** Grants passive combat abilities (max 2 traits per beast) paired with visible physical modifiers (horns, aura particles, size scale, elemental trail).
5. **Cursed / Risk-Reward Foods:** High-variance foods (e.g., *Chaos Chili*: +35% ATK, -15% DEF; *Glitch Berry*: rerolls one random unlocked move into an Epic+ move).
6. **Pre-Battle Snacks (Temporary Consumables):** Last 3 battles (e.g., +10% Speed, +15% Coin drop)—provides a late-game sink for duplicate Common/Uncommon foods.

#### Satiety / Fullness Mechanic
- Each beast has a **Belly Capacity** (e.g., 10 meals per Evolution Stage, or a Fullness bar that digests over time + via battling).
- Battling burns calories (empties Fullness), tying the **Feed -> Battle -> Feed** loop together naturally.

---

### 3.2 Beasts & Diet-Driven Branching Evolution

#### Beast Anatomy
- **Species & Stage:** Stage 1 (Hatchling) -> Stage 2 (Juvenile) -> Stage 3 (Apex).
- **Core Stats:** `HP`, `ATK`, `DEF`, `SPD`, `CRIT%`.
- **Elemental Affinity Profile:** Primary element + accumulated Diet Affinity bars.
- **Moveset (4 Slots):** Slot 1 (Basic, generates Energy), Slot 2 (Tactical Skill), Slot 3 (Power Skill), Slot 4 (Signature/Ultimate, unlocked at Stage 2+ or via Legendary+ food).
- **Traits:** Up to 2 passive slots.
- **Cosmetic Modifiers:** Mutation tags (color palette, aura, scale multiplier, attachments).

#### Branching Evolution
```mermaid
flowchart TD
    S1["Stage 1: Pebble Pup"] -->|"Dominant Pyro Diet"| S2A["Stage 2: Cinder Hound"]
    S1 -->|"Dominant Frost Diet"| S2B["Stage 2: Slush Wolf"]
    S1 -->|"Dominant Void Diet"| S2C["Stage 2: Shadow Maw"]
    S2A -->|"High ATK + Magma Core"| S3A["Stage 3: Caldera Fenrir"]
    S2B -->|"High DEF + Glacier Mint"| S3B["Stage 3: Boreal Titan"]
    S2C -->|"Cursed Food Trigger"| S3C["Stage 3: Abyssal Devourer"]
```

---

### 3.3 Personal Plot & Beast Pens (Home Base)

Servers host **6–8 Player Plots** arranged around a compact **Central Hub** (Battle Arena Portal, Trading Plaza, Food Leaderboard, Event Board).

- **Beast Pens:** Start with **3 Pens** (housing 3 starter beasts immediately so players can form a 3v3 squad right away, expandable up to **6 Pens** via Coins, +2 optional via light QoL). Active beasts roam inside pens with an overhead **Level + XP Progress Bar (`XP / NextXP`)** and visibly react when fed.
- **Plot Feeder Station:** Dedicated RNG Dispenser on the plot (also accessible via quick-HUD button while on plot).
- **Click-the-Beast Feeding UX:** Players click directly on a beast inside their pen (`ClickDetector`) to open that beast's Feeding Modal, pick a target Move Slot (1–4) if feeding a move-changing food, and choose which food to give.
- **Progression Book & Inventory:** Dedicated 4-tab Book/Inventory UI (`My Beasts`, `Food Bag`, `Beastiary`, `Cookbook`) to inspect owned beasts (with Level & XP bars), owned foods, and discovered vs. undiscovered beasts/foods.
- **Storage Barn / Vault:** Extra beast storage (30 base slots, expandable).
- **Trophy Pedestals & Themes:** Showcase PvP rank banners / boss trophies; unlockable plot themes.
- **Plot Privacy:** Toggle *Open to Visitors* vs. *Friends Only*.

---

### 3.4 Battle System: Live PvP + PvE (Manual Turn-Based & Auto)

#### Squad Format (Confirmed v1.1)
- **Simultaneous 3v3 Battles (PvE & Live PvP):** Players choose up to **3 beasts to send** in a pre-battle Team Select screen. All 6 beasts (3v3) take turns in `SPD` initiative order; in Manual mode, players choose a target enemy (1–3) and move (1–4) for their active beast, or toggle **Auto-Battle** anytime.

#### Turn-Based Combat Mechanics
- **Turn Order:** Driven by active beast `SPD`.
- **Energy Economy:** Start at 2 Energy (max 5). Basics generate +1/+2 Energy; Skills spend 2–3; Ultimates spend 4–5.
- **Elemental Matchups (6 Elements):**
  - Triangle 1: `Pyro` > `Nature` > `Frost` > `Pyro` (1.25x / 0.8x)
  - Triangle 2: `Volt` > `Venom` > `Void` > `Volt` (1.25x / 0.8x)
- **Core Status Effects:** `Burn`, `Poison`, `Frostbite`, `Shock`, `Shield`, `Stun` (with 1-turn Stun Immunity after trigger).
- **Manual Turn Actions:** Use Move (1–4), Swap Beast, Tactical Snack (PvE only), Forfeit.

#### Auto-Battle Mode
- Toggleable mid-battle anytime.
- Server-side **Utility AI** (prioritizes lethal hits, elemental advantage, heal/shield under 40% HP, avoids duplicate status stacks).
- **Battle Speed:** `1x` and `2x` toggle in PvE (free for all players).

#### PvE Modes
1. **Wild Expedition Stages:** 4 Biomes x 10 Stages + Biome Bosses.
2. **Endless Gauntlet / Tower:** Escalating waves with weekly leaderboards.
3. **World / Raid Boss (Late Beta / Post-MVP):** Telegraphed heavy turns rewarding Manual Shields/Swaps.

#### Live PvP Modes
1. **Hub Duel Pads (In-Server):** Direct challenges supporting **Standard Mode** and **Equalized Mode**.
2. **Arena Matchmaking (Casual & Ranked):** Power/ELO brackets (`Bronze` -> `Apex`), 15s turn timer (Auto-AI fallback on timeout, forfeit after 2 consecutive timeouts), 20s disconnect grace window.

---

### 3.5 Trading System (Scam-Proof & Exploit-Resistant)

- **Tradeable Items:** Beasts, Foods, Evolution Catalysts.
- **Full Card Inspection:** Hover/tap any offered beast to view full stats, Moveset (Slots 1–4), Traits, Diet Affinity, and Stage.
- **Two-Stage Confirmation:** Lock-in -> any edit un-readies both players -> 5-second countdown -> Final Confirm.
- **Rarity Disparity Warning:** Banner alerts players to lopsided rarity swaps.
- **Trade Gate:** ~15 min playtime or Stage 5 cleared to block alt/bot farming.
- **Anti-Dupe Server Swap:** `ProfileStore` session locks + single atomic server-side swap + immediate save + audit log.

---

## 4. Monetization (Light, Fair Robux Shop)

**Rule:** Zero pay-to-win stats, zero Robux-exclusive OP beasts, full `PolicyService` regional compliance (`ArePaidRandomItemsRestricted`).

- **Game Passes:** VIP Chef Pack (cosmetics + 10% Coins/XP), Auto-Roll/Multi-Roll QoL (base Auto-Roll also earnable), Expanded Barn & Bag, Extra Plot Pens (+2).
- **Dev Products:** Server-Wide Luck Boost (benefits everyone in server), Diet Reset / Move Unlocker Potion (also earnable in PvE), Cosmetic Plot Themes & Beast Accessories.

---

## 5. Team Structure & 10-Week MVP Roadmap

- **Phase 1 (Weeks 1–3) — Vertical Slice:** Rojo pipeline, ProfileStore, 3 starter beasts, 15 foods (5 move-changers), 2-pen plot, 1v1 PvE Turn-Based + Auto battle.
- **Phase 2 (Weeks 4–6) — Core Loop Alpha:** Diet-driven branching evolution (15–20 beasts), 45+ foods, 3-beast party swap, 3 PvE biomes, Live PvP Hub Duels, Scam-Proof Trading.
- **Phase 3 (Weeks 7–8) — Meta & Polish:** Ranked PvP brackets, Endless Tower, Beastiary/Cookbook UI, Plot themes, Audio/VFX juice, Mobile QA.
- **Phase 4 (Weeks 9–10) — Soft Launch:** Light Robux Shop + Policy compliance, Analytics funnels, Balance pass, Public Beta launch.

---

## 6. Analytics, KPIs & Risk Mitigation

- **FTUE Funnel:** Join -> First Roll -> First Feed -> First Move Change -> First Battle Win -> First Evolution (target < 90s to first battle).
- **Retention Targets:** D1 >= 25%, D7 >= 8%, Avg Session >= 15 min.
- **Top Risks:** Trade dupes (`ProfileStore` atomic swap), accidental move overwrites (Move Slot Picker + Lock), PvP stalling (15s timer + Auto fallback), binary `.rbxl` git conflicts (Rojo for code + Team Create/asset IDs for maps & models).
