# Progress Tracker — Feed the Beast

**Project Phase:** Phase 1.5 — v2.0 Core Alignment Complete! (Ready for Phase 2: Evolution / Eggs / Live PvP / Trading / Raids)  
**Overall Completion:** 50% (PRD v2.0 Locked & Implemented — Team-Turn 5E 3v3, Fullness-XP, 0.1–3.0 Foods, Spammable Feeding, Starter Picker & Live ProfileStore!)  
**Last Updated:** 2026-11-28  

---

## Phase Dashboard

| Phase | Name | Target Window | Status | Progress |
| :--- | :--- | :--- | :--- | :---: |
| **Phase 0** | Pre-Production, PRD & Rojo Setup | Week 0–1 | 🟢 Done | `100%` |
| **Phase 1** | Vertical Slice (Roll -> Feed -> Move Change -> 3D 3v3 Battle) | Weeks 1–3 | 🟢 Done (MVP) | `100%` |
| **Phase 2** | Core Loop Alpha (Evolution, New Beasts, Live 3v3 PvP, Trading) | Weeks 4–6 | ⚪ Not Started | `0%` |
| **Phase 3** | Meta, Ranked PvP, Polish & Mobile QA | Weeks 7–8 | ⚪ Not Started | `0%` |
| **Phase 4** | Fair Monetization, Analytics & Soft Launch | Weeks 9–10 | ⚪ Not Started | `0%` |

---

## Current Sprint Focus

- **Goal:** Run `rojo serve`, connect Roblox Studio (`Feed The Beast`, `placeId: 130080877790660`), and playtest the full Build #1 vertical slice live (Plot Pen spawn -> Roll Food -> Feed & Mutate Attack -> 1v1 PvE Manual & Auto Battle).
- **Next Pending Decisions:** Confirm the 5 design questions in [`WHATS_NEXT.md`](./WHATS_NEXT.md) before starting Phase 2 (Evolution, 3-Beast Party, Live PvP, Trading).

---

## System Readiness Matrix

| System | Design | Data Spec | Server Code | Client / UI | Tested |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Rojo Toolchain & Project Config | ✅ | N/A | ✅ | ✅ | ✅ |
| Player Data (`ProfileStore`) | ✅ | ✅ | ✅ | ✅ | 🟡 |
| RNG Food & Pity System | ✅ | ✅ | ✅ | ✅ | 🟡 |
| Feeding & Move Mutation System | ✅ | ✅ | ✅ | ✅ | 🟡 |
| Personal Plot & Beast Pens (MVP) | ✅ | ✅ | ✅ | 🟡 | ⬜ |
| Pure Turn-Based + Auto Battle Engine | ✅ | ✅ | ✅ | ✅ | ✅ (Lune) |
| Branching Evolution System | ✅ | ✅ | ⬜ | ⬜ | ⬜ |
| PvE Biomes & Bosses (Full) | ✅ | 🟡 | 🟡 (3 stages) | 🟡 | ⬜ |
| Live PvP (Duels & Matchmaking) | ✅ | 🟡 | ⬜ | ⬜ | ⬜ |
| Scam-Proof Trading | ✅ | ✅ | ⬜ | ⬜ | ⬜ |
| Light Robux Shop & Policy Compliance | ✅ | ⬜ | ⬜ | ⬜ | ⬜ |

*Legend: ✅ Done | 🟡 Draft/Partial | ⬜ Not Started*

---

## Session History Log

### 2026-11-28 — Session 8: Studio-Grade UI/UX Overhaul, Teleports & Proximity Auto-Hide (`v2.2`)
- Added `TeleportToPlot` & `TeleportToHub` server remotes with neon sky-crystal burst VFX and top-left Quick-Travel buttons (`My Plot` & `Colosseum`).
- Implemented proximity-aware auto-hiding UI: 3D pen beast billboards hide cleanly past 42 studs, `ClickFeedModal` auto-closes and restores camera when out of reach (`> 58` studs), and dynamic proximity context pills slide in near the Grand Colosseum or RNG Food Dispenser.
- Overhauled all 7 UI modules (`UIHelpers`, `MainUI`, `FoodRollModal`, `ClickFeedModal`, `BookModal`, `TeamSelectModal`, `BattleHUD`) with vertical `UIGradient` depth, rim strokes, `Back` spring modal animations, hover/press button juice, animated RNG slot-spin reveal, 5 glowing Shared Energy Crystal Orbs, and modular HUD chips.

### 2026-11-28 — Session 7: Flying Sky-Island Lobby & Central Grand Colosseum (`v2.1`)
- Removed flat `Baseplate` and `RaidArena` from main lobby (Raid Boss moved to UI-teleported Event Lobby).
- Built **Flying Sky-Island Lobby** in Studio Edit mode: **Central Grand Colosseum (`Arena3v3`)** at `(0,0,0)` with stepped seating, 12 glowing brazier pillars, 4 open gates, and 3v3 spawns; **8 spacious floating open-field Plot Islands** circling at `R=240` with sky-bridges; tapered cliff undersides with glowing sky crystals, stylized trees, drifting sky-islets, clouds, and sky atmosphere.

### 2026-11-28 — Session 6: Pre-Built Static Studio World & Anchor-Driven Runtime (`v0.2.1`)
- Built permanent Edit-mode world directly in Roblox Studio (`Feed The Beast` place): `Workspace.Hub` (central plaza, walkways, Trading Plaza, Egg/Treatment Shop, Event Beast Dispenser, Leaderboard), `Workspace.PlotPads` (`PlotPad_1..8` with `PenAnchor_1..9`, `EggHatchPad`, `DispenserAnchor`, `FieldCenter`, `SpawnPoint`), `Workspace.Arenas` (`Arena3v3` + 15-beast `RaidArena` with dedicated camera anchors), and `ReplicatedStorage.Assets/{Beasts,Foods,Cosmetics}`.
- Wired `PlotService`, `BattleArenaController`, `ClickFeedModal`, and `BeastModelBuilder` to bind directly onto static Studio anchors and automatically clone Artist models from `ReplicatedStorage.Assets.Beasts` when available.

### 2026-11-28 — Session 5: PRD v2.0 Lock & Core Rework Complete (`v0.2`)
- Locked all 30 project lead answers in `DESIGN_QUESTIONS.md` & `PRD.md` v2.0.
- Removed legacy `Workspace.BattleArena` in Studio for 3v3 & Raid Arena rework; added clean temporary 3v3 client arena stage.
- Rewrote `BattleCore`, `AutoAI`, `BattleService`, and `BattleHUD` for **Team-Turn 3v3 with Shared 5 Energy**, 1 move per beast per turn, **End Turn**, and **30s turn skip timer**.
- Reworked `Foods.luau`, `Beasts.luau`, `FoodRNGService`, and `FeedingService`: fine `0.1–3.0` stat scaling, Common–Rare stats only, Epic–Leg moves, Mythic–Secret ultimates, dedicated **Fun Cosmetic Foods**, **500-roll Mythic pity**, **Sell + Cook 5x** duplicate food sinks, **Fullness = Lv.1–100 progression** (evolutions at `20/45/80/100`), **Player Level** (Trading unlocks Lv.50), and **1-Starter Picker + PvE unlock progression**.
- Upgraded `ClickFeedModal` to bottom-docked **spammable feeding** (3D beast framed on top, Baby hand-feed vs Adult throw-food animations) and `PlotService` to 8-player open-field plots with roaming non-penned beasts.

### 2026-11-28 — Session 4: Option A Complete — 3D Arena Battles, Visual Mutations & Modular UI (`v0.1`)
- Built shared `BeastModelBuilder.luau` with stylized 3D beasts + all 10 visual food mutations (`FlameCollar`, `IceSpikes`, `StaticAura`, `ToxicDrip`, `MetallicSheen`, `GoldenSparkle`, `CrimsonEyes`, `VoidRing`, `GlitchAura`, `CosmicCrown`).
- Built `BattleArenaController.luau` wired into `Workspace.BattleArena` (`Blue Team_Pad` / `Red Team_Pad`): spawns all 6 3D beasts with their mutations, cinematic 3v3 camera, glowing active/target ground rings, clickable 3D enemy targeting, lunge animations, elemental hit bursts, and floating damage numbers (`1x`/`2x` speed).
- Split `MainUI.luau` into 7 clean modules: `UIHelpers`, `FoodRollModal` (reveal card, Rare/Epic pity bars, transparent odds table), `ClickFeedModal` (diet affinity, mutations, Move Lock toggles), `BookModal` (completion progress bars), `TeamSelectModal`, open-viewport `BattleHUD`, and `MainUI`.
- Created baseline Git commit (`v0.1-vertical-slice`).

### 2026-11-28 — Session 3: Revision v1.1 (Playtest Feedback Implemented)
- Switched feeding to **Click-the-Beast-first** via 3D `ClickDetector` on beasts inside pens (`PlotService` -> `OpenBeastFeed` remote -> `ClickFeedPanel`).
- Added **Level & XP management** (`Beasts.GetXPToNextLevel`, `Beasts.AddXP`, XP from feeding + battles) with `XP / NextXP` progress bars on pen billboards, feed modal, book, and team select.
- Replaced the old `Beast & Feed` modal with a 4-tab **Book / Inventory** (`My Beasts`, `Food Bag`, `Beastiary`, `Cookbook` tracking discovered vs. undiscovered beasts & foods).
- Upgraded `BattleCore`, `AutoAI`, `BattleService`, and `MainUI` to simultaneous **3v3 Battles** with a pre-battle **Team Select** screen to choose up to 3 beasts to send, plus target selection in Manual mode.
- Expanded starting setup to **3 starter beasts across 3 pens** so 3v3 and click-to-feed are testable immediately.

### 2026-11-28 — Session 2: Rokit/Rojo Setup & Build #1 Vertical Slice Scaffold
- Installed **Rokit 1.2.0**, **Rojo 7.7.1**, **Wally 0.3.2**, **StyLua 2.6.0**, **Selene 0.32.0**, **Lune 0.11.1**, and the **Rojo Studio Plugin**.
- Initialized Git, `.gitignore`, `rokit.toml`, `wally.toml`, `default.project.json`, `stylua.toml`, `selene.toml`.
- Installed Wally packages: `lm-loleris/profilestore@1.0.3`, `sleitnick/trove@1.8.0`, `sleitnick/signal@2.0.3`.
- Built complete Build #1 code:
  - `src/shared/`: `Types`, `Remotes`, `Data/{Elements,Moves,Foods,Beasts}`, `BattleEngine/{DamageCalc,AutoAI,BattleCore}`.
  - `src/server/`: `init.server`, `Services/{DataService,FoodRNGService,FeedingService,PlotService,BattleService}`.
  - `src/client/`: `init.client`, `UI/MainUI` (Roll, Feed + Move Slot Picker, Manual + Auto Battle).
  - `tests/BattleEngine.test.luau` passing via Lune; `rojo build`, `stylua`, and `selene` all passing cleanly.

### 2026-11-28 — Session 1: Initial PRD & Dev Documentation Workspace
- Drafted comprehensive PRD v1.0 and created the full `docs/` documentation hub.
