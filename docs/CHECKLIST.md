# Development Checklist — Feed the Beast

Use this file as the master execution checklist. Check off items (`[x]`) only when verified in Studio or automated tests, and mirror major milestones in [`PROGRESS.md`](./PROGRESS.md).

---

## Phase 0: Pre-Production & Rojo Setup
- [x] Create PRD v1.0 ([`PRD.md`](./PRD.md))
- [x] Create technical architecture spec ([`ARCHITECTURE.md`](./ARCHITECTURE.md))
- [x] Create initial game data templates ([`GAME_DATA_SPEC.md`](./GAME_DATA_SPEC.md))
- [ ] Resolve open design questions in [`WHATS_NEXT.md`](./WHATS_NEXT.md) and tag PRD v1.1
- [x] Initialize Git repository + `.gitignore`
- [x] Configure `rokit.toml` (Rojo, Wally, Selene, StyLua, Lune)
- [x] Configure `default.project.json` and `wally.toml`
- [x] Install core Wally dependencies (`ProfileStore`, `Trove`, `Signal`)
- [x] Verify `rojo serve` connects cleanly to Roblox Studio Team Create place
- [x] Implement Click-the-Beast-first feeding (`ClickDetector` in 3D pens)
- [x] Add Beast Level & XP progress bars (`XP / NextXP`) across pens, feed modal, and book
- [x] Build 4-tab Progression Book & Inventory (`My Beasts`, `Food Bag`, `Beastiary`, `Cookbook`)
- [x] Upgrade `BattleEngine`, `BattleService`, and UI to simultaneous **3v3** + Team Selection screen

---

## Phase 1: Vertical Slice (Playable Core Loop)
*Target: Roll Food -> Feed Beast on Plot -> Attack/Stats Change -> Win 1v1 PvE Turn-Based/Auto Battle*

### Shared Data & Pure Engine
- [x] Implement `shared/Types.luau` with `--!strict`
- [x] Implement `shared/Data/Elements.luau` (6-element effectiveness chart)
- [x] Implement `shared/Data/Moves.luau` (9 initial moves across elements + statuses)
- [x] Implement `shared/Data/Foods.luau` (17 initial foods, including move-changers/mutators/upgrades/cursed)
- [x] Implement `shared/Data/Beasts.luau` (3 starter beasts + 3 PvE stage enemies)
- [x] Build pure `shared/BattleEngine/` (`DamageCalc.luau`, `BattleCore.luau`, `AutoAI.luau`)
- [x] Write Lune unit tests (`tests/BattleEngine.test.luau`) for damage math, move mutations, and Auto-AI

### Server Services
- [x] `DataService.luau` (`ProfileStore` setup, starter beast grant, default profile schema)
- [x] `FoodRNGService.luau` (weighted RNG rolls, free roll timer, pity counters)
- [x] `FeedingService.luau` (stat application, Move Slot replacement/mutation, Move Lock validation, Fullness tracking)
- [x] `PlotService.luau` (assign plot on join, spawn 2 starter pens, spawn placeholder beast in Pen #1)
- [x] `BattleService.luau` (authoritative 1v1 PvE match loop, Manual input handling, Auto toggle, Coin/XP rewards)

### Client, UI & Art (Placeholder -> Playable)
- [x] Procedural placeholder Personal Plot with 2 Beast Pens + Food Dispenser station (`PlotService`)
- [ ] Replace placeholder beast blocks with custom rigged 3D Starter Beast models & animations
- [x] Playable MVP `MainUI.luau` (Roll Food, Beast Inspector + Move Slot Picker, Battle Manual/Auto UI)
- [x] Split & polish dedicated UI screens (`FoodRollModal` with Odds/Pity, `ClickFeedModal` with Move Lock, `BookModal`, `TeamSelectModal`, open-viewport `BattleHUD` with 1x/2x)
- [x] `BattleArenaController` (3D arena camera rig in `Workspace.BattleArena`, clickable 3D targets, lunge/burst animations, floating damage numbers)
- [x] `BeastModelBuilder` with 3D visual food mutations (FlameCollar, VoidRing, IceSpikes, CrimsonEyes, CosmicCrown, etc.)
- [x] End-to-end Vertical Slice Studio playtest & baseline Git commit (`v0.1`)

---

## Phase 2: Core Loop Alpha (Evolution, Squads, PvP & Trading)
*Target: Full progression, social plot flexing, live PvP duels, and scam-proof trading*

### Evolution & Content Expansion
- [ ] `EvolutionService.luau` (diet affinity threshold check, catalyst check, species upgrade, stat boost, VFX event)
- [ ] Expand `Beasts.luau` to 15–20 beasts (Stage 1 -> branching Stage 2 -> Stage 3)
- [ ] Expand `Foods.luau` to 45+ foods (including Traits, Cursed foods, Pre-Battle Snacks)
- [ ] Implement visual mutation attachment system (horns, elemental auras, material tints, scale)
- [ ] Expand `PlotService` for pen upgrades (2 -> 6 pens), Storage Barn/Vault, and visitor permissions

### Squad Battle & PvE Expansion
- [ ] Upgrade `BattleEngine` & `BattleService` to 3-Beast Party with mid-battle Swap
- [ ] Build 3 PvE Biomes (10 stages + 1 Biome Boss each) in `PvEStages.luau`
- [ ] Add Pre-Battle Snack consumption in PvE

### Live PvP (Hub Duels)
- [ ] Build Central Hub map (Arena Portal, Hub Duel Pads, Trading Plaza)
- [ ] Implement in-server Live PvP via Duel Pads & direct invites (Standard + Equalized modes)
- [ ] Implement 15s turn timer -> Auto-AI fallback -> 2-timeout forfeit logic
- [ ] Implement 20s PvP disconnect grace period & clean match resolution

### Trading System
- [ ] `TradeService.luau` (session management, two-stage lock, edit-resets-ready, 5s countdown)
- [ ] Atomic server-side item swap with `ProfileStore` validation + trade audit logs
- [ ] Trade progression gate (15m playtime or Stage 5 cleared)
- [ ] `TradeWindow` UI with full Beast Card inspection (moves, stats, traits, stage) + rarity disparity warning
- [ ] Security QA: Attempt disconnect/rejoin dupe tests and trade race-condition tests

---

## Phase 3: Meta, Ranked PvP, Polish & Mobile QA
- [ ] `MatchmakingService.luau` (Casual & Ranked queues, ELO/Power bracket matching)
- [ ] Endless Gauntlet / Tower PvE mode + weekly leaderboard
- [ ] Beastiary & Cookbook (Food Index) UI with completion milestone rewards
- [ ] 90-second FTUE guided onboarding flow (Roll -> Feed -> Move Change -> First Battle)
- [ ] Plot customization themes & trophy pedestals
- [ ] Audio pass (feeding crunch/burp SFX, rarity roll chimes, battle hit/status SFX, Hub/Battle BGM)
- [ ] Mobile & Tablet layout pass (48px+ touch targets, hold-to-inspect tooltips, 60 FPS stress test)
- [ ] Console / Gamepad navigation support check

---

## Phase 4: Fair Monetization, Analytics & Soft Launch
- [ ] `ShopService.luau` with `PolicyService` compliance checks (`ArePaidRandomItemsRestricted`)
- [ ] Implement Game Passes (VIP Chef, Auto/Multi-Roll QoL, Barn/Bag Expansion, Extra Pens)
- [ ] Implement Dev Products (Server-Wide Luck Boost, Diet Reset/Move Unlocker, Plot Themes/Accessories)
- [ ] Instrument `AnalyticsService` funnels (FTUE steps, battle Manual/Auto split, economy faucets/sinks)
- [ ] Balance pass across PvE difficulty curve, food drop rates, and PvP move power
- [ ] Soft Launch / Public Beta + community bug tracker setup
