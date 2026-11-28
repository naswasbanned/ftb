# Master Phase Checklist — Feed the Beast

**Last Updated:** 2026-11-28 (`v2.7` — Phase 2 100% Complete!)  
**Repository:** https://github.com/naswasbanned/ftb.git  
**Design References:** [`PRD.md`](./PRD.md) (v2.1) • [`DESIGN_QUESTIONS.md`](./DESIGN_QUESTIONS.md) • [`DESIGN_SPEC.md`](./DESIGN_SPEC.md)

Use this checklist as the single execution roadmap across all phases. Only check off items (`[x]`) once verified in automated tests and/or live Roblox Studio playtests.

---

## Phase 0: Pre-Production, Toolchain & Design Lock — `100%`
- [x] Create PRD, Technical Architecture, and Game Data Specs ([`PRD.md`](./PRD.md), [`ARCHITECTURE.md`](./ARCHITECTURE.md), [`GAME_DATA_SPEC.md`](./GAME_DATA_SPEC.md))
- [x] Answer all 30 design questions in [`DESIGN_QUESTIONS.md`](./DESIGN_QUESTIONS.md) and lock PRD v2.0+
- [x] Import visual style spec into [`DESIGN_SPEC.md`](./DESIGN_SPEC.md) (Cartoon Medieval UI, 3D Beasts, Lighting, World)
- [x] Install & configure Rokit toolchain (`rojo`, `wally`, `stylua`, `selene`, `lune`) + Rojo Studio Plugin
- [x] Install Wally packages (`ProfileStore`, `Trove`, `Signal`) & configure safe `default.project.json` (`$ignoreUnknownInstances: true`)
- [x] Connect GitHub remote (`origin` -> `naswasbanned/ftb.git`) and push baseline `main` branch

---

## Phase 1: Vertical Slice & Core Loop Foundation — `100%`
*Playable loop: Choose Starter -> Roll RNG Food -> Click-to-Feed on Plot -> Level/Stats/Moves Change -> Win 3v3 Colosseum PvE*

### Shared Data & Pure Combat Engine
- [x] `Types.luau`, `Remotes.luau`, `Theme.luau`, `Assets.luau`, `Motion.luau`, `BeastConfig.luau`
- [x] `Elements.luau` (6-element effectiveness chart), `Moves.luau`, `Foods.luau` (`0.1–3.0` stat scaling, Common–Rare stats, Epic–Leg moves, Mythic–Secret ultimates, Risky foods, Fun Cosmetic foods)
- [x] Pure `BattleEngine/` (`DamageCalc`, `AutoAI`, `BattleCore`) — Team-Turn 3v3 with **5 Shared Energy**, 1 move/beast/turn, End Turn, 30s turn skip timer, Auto-Battle toggle
- [x] Lune unit tests (`tests/BattleEngine.test.luau` + `tests/Progression.test.luau`) passing with 0 Selene warnings

### Core Server Services & Persistence
- [x] `DataService.luau` (`ProfileStore` live API persistence, 1-Starter Picker, Player Level + XP, 30-beast Vault)
- [x] `FoodRNGService.luau` (30s free rolls cap 10 / 25C paid rolls, pity @10 Rare / @50 Epic / @500 Mythic, Sell + Cook 5x duplicates)
- [x] `FeedingService.luau` (Fullness = Lv.1–100 progression, Move Slot picker & Move Lock, Fun Cosmetic food attachment)
- [x] `BattleService.luau` (authoritative 3v3 PvE loop, starter unlock progression on Stages 1 & 2, rewards)
- [x] `LightingService.luau` (Warm Cartoon Medieval lighting + ColorCorrection / Bloom / SunRays / Atmosphere)

### Visual Overhaul, 3D Beasts & World (Phase A Complete)
- [x] **Cartoon Medieval Flying Kingdom Map** saved in Studio (`Workspace.Arenas.Arena3v3`, `Workspace.Hub`, `Workspace.PlotPads.PlotPad_1..8`, unobstructed Timber Sky-Bridges, striped stalls, `Workspace.SkyBackdrop`, Z-fighting audited & fixed)
- [x] **Articulated 3D Cartoon-Medieval Beasts** (`BeastModelBuilder.luau` — 8 Motor6D-rigged archetypes, `Highlight` dark outlines, expressive eyes/brows, 5-tier evolution gear & scale)
- [x] **60 FPS Procedural Beast Animator** (`BeastAnimator.luau` — Idle, Eat/Chomp, Happy, Attack, Hurt flash, Faint, Evolve)
- [x] **Cartoon Medieval UI Overhaul** (`UIHelpers.luau` + `MainUI`, `ShopModal` with striped awning, `FoodRollModal`, `BookModal`, `ClickFeedModal`, `TeamSelectModal`, `BattleHUD`, Victory/Defeat ribbon & popping stars, responsive viewport scaling, minimal HUD)
- [x] Sprint/Run controller (`MovementController.luau` — Shift / Gamepad L3 + FOV kick) & Quick-Travel teleports (`My Plot` / `Colosseum`)

---

## Phase 2: Core Loop Alpha (Progression, PvP, Trading & Raids) — `100%`
*Full collection progression, social trading, competitive duels, and cooperative boss raids*

### Step 1 — Branching Evolution & Plot Pen Management — `Done`
- [x] Full 5-stage evolution chains (`Lv. 20 → 45 → 80 → 100`) for all 3 Starters (Diet Affinity branching) & all 5 Special Beasts (`RequiresCatalyst = true`)
- [x] `EvolutionService.luau` (authoritative validation, Catalyst consumption, stat surge, preserved moves/cosmetics, +120 Player XP, `BeastEvolved` VFX/anim)
- [x] Plot Pen controls (`AssignPen`, `RemoveFromPen`, Coin unlock for Pens #4 `300C` & #5 `600C`, dynamic 3D fenced pens, gold ready-to-evolve highlights)

### Step 2 — Eggs, Pre-Battle Treatments, Event Dispenser & Wild Capture — `Done`
- [x] `ShopCatalog.luau` & `EggService.luau` (3 Biome Eggs, 4 Temporary 3-Battle Squad Treatments, Event/Meta Beast Shrine w/ 20-roll Special pity)
- [x] Clickable 3D incubating egg on `EggHatchPad` with live countdown -> `CLICK TO HATCH!`
- [x] Temporary Treatments wired authoritatively into `BattleCore.luau` & decremented in `BattleService.luau`
- [x] PvE Wild Capture (25% recruit chance) & Stage 3 Boss guaranteed ★ Evolution Catalyst drop

### Step 3 — Live 3v3 PvP Colosseum Duels — `Done`
- [x] `PvPService.luau` (matchmaking via `BluePedestal` & `RedPedestal` in Colosseum + direct player Duel Invites, Casual mode)
- [x] Reuse pure `BattleCore` (`CreatePvPBattle`, `SubmitSideAction`, `GetViewForSide`) + `BattleArenaController` for two live players (shared 5 Energy, 30s turn skip timer, synchronized turn broadcast)
- [x] 20-second PvP disconnect grace period & clean forfeit/reward resolution
- [x] PvP Invite / Ready popup UI & W/L stats tracking (`TeamSelectModal` Live PvP & Trade tab)

### Step 4 — Scam-Proof Player Trading — `Done`
- [x] `TradeCore.luau` + `TradeService.luau` (session management at `TradingPlazaPad` or player invite)
- [x] Enforce locked progression gates: **Player Lv. 50** to unlock trading + **Special Beasts require Beast Lv. 45+**
- [x] Two-stage Ready/Confirm lock (any item edit resets both Ready locks) + 5-second final countdown
- [x] Atomic single-frame server swap with immediate `ProfileStore:Save()` + trade audit log
- [x] `TradeModal.luau` UI with full Beast inspection cards (stats, moves, stage) & rarity disparity warning
- [x] Automated anti-dupe, edit-reset, countdown & Lv.50/Lv.45 Lune security tests (`tests/MultiplayerSystems.test.luau`)

### Step 5 — Co-op Raid Boss Event Lobby — `Done`
- [x] `RaidCore.luau` + `RaidService.luau` + UI-triggered Event Lobby teleport (from `RaidEventPortal` or Colosseum Raid tab)
- [x] Dedicated **Raid Boss Event Arena** (`Workspace.Arenas.RaidEventArena` at `(0, 260, -720)`) with heroic low camera angle (`RaidCameraAnchor`) supporting up to **5 players (15 beasts total)**
- [x] Dynamic Raid Boss stat scaling based on party size + Enrage & AoE cleave phase mechanics (`Obsidian Dragon-King`, `Abyssal Void-Hydra`)
- [x] Shared Raid rewards (Coins, Fullness, Player XP, +1 ★ Catalyst, 20% Special Beast bonus) + 3D `RaidArenaController` & `RaidHUD`

### Step 6 — PvE Biome & Content Expansion — `Done`
- [x] Expand `Beasts.luau` / PvE Stages into **5 Zones** (`Beast Den`, `Training Meadow`, `Dark Woods`, `Ruined Keep`, `Colosseum Bosses`) across 15 stages with 7 new Biome Wild/Boss beasts, enemy level scaling, Biome Boss Catalysts, & 1–3 star stage ratings (`PvEStageStars`)
- [x] Expand `Foods.luau` to **49 dishes** (Stat/Move/Ultimate foods across all 6 Elements, Element Shift Prisms, Move Tier Upgrades, Cursed risky dishes, and Fun Cosmetic foods) + 18 Moves in `Moves.luau`
- [x] Add multi-zone World Map / Level Select shield tiles with star tracking in `TeamSelectModal.luau` + dynamic 1–3 Star Victory pops in `MainUI.luau`

---

## Phase 3: Polish, Asset Overhaul, Art Handoff, Meta & Cross-Platform QA — `~58%`
- [x] **Phase 3 Beast Mesh, Animation, UI Art, 5-Layer VFX & Shader Overhaul (`roblox-asset-vfx-craft-v2`):**
  - [x] **Shaders & Dynamic Atmosphere:** Upgraded `LightingService.luau` (golden-afternoon Skybox, soft shadows, calibrated Bloom/CC/Atmosphere/SunRays/DepthOfField) + `ShaderController.luau` (smooth zone transitions: `GoldenDay` / `ColosseumHero` / `VolcanicRaid` / `StarlightNight` + ambient drifting sky-motes)
  - [x] **5-Layer VFX Engine & Uploaded UI Art:** Built `VfxUtil.luau`, `CombatVFX.luau` (175° semicircular `D*2/3` Beam slashes, `VelocityPerpendicular` `Speed=0.01` ground shockwaves, high-drag sparks, gravity debris, reversing `Highlight` pulses across all 6 Elements + Raid Boss Cleaves + Feeding + Evolution Fanfare), `WorldVFX.luau`, uploaded 9 custom UI/VFX PNGs + 49-Food Icon Spritesheet (`rbxassetid://139583335789784`), and overhauled all food UIs to picture-first tiles with rarity outlines & `'i'` stats popover
  - [x] **Sculpted 3D Textured Beast Meshes & Clean Silhouettes (`28/66` live — 100% of Primary Beastiary + Both Raid Bosses!):** Normalized, auto-oriented (`-Z`), segmented 3D Beast Mesh models in `ReplicatedStorage.Assets.Beasts` — 3 Starters, all 8 Starter Stage 2 Evolutions, all 5 Base Special Beasts, all 10 Zone 1–5 PvE Wilds & Bosses (`wild_sprout`, `wild_ember`, `wild_glacier`, `wild_bramble_boar`, `wild_bog_toad`, `wild_shadow_lynx`, `wild_iron_cockatrice`, `wild_obsidian_drake`, `wild_frost_warden`, `wild_abyss_wyrm`), and both Stage 5 Raid Bosses (`sunfire_god_drake`, `singularity_apex`) — accessory-free silhouettes
  - [x] **60 FPS 3D Beast Auto-Rigging & Expressive Animation:** Anatomical `Motor6D` auto-rigging in `BeastModelBuilder.luau` + grounded standing idle (zero vertical bobbing, counter-tilted planted paws), curious head look/tilt, tail wag, wing beats, open-courtyard roaming wander AI with 4-leg alternating trot gait, and juicy `Eat`/`Happy`/`Attack`/`Hurt`/`Faint`/`Evolve` actions in `BeastAnimator.luau`
- [ ] **Audio Pass (`Assets.luau` + `AudioController`):** Orchestral fantasy BGM (Hub vs. Battle vs. Boss), UI wood clicks, coin tings, star pops, feeding chomp SFX, evolution horn fanfare
- [ ] **Options, Pause & Loading Screens:** Music/SFX/UI volume sliders, Graphics quality chips, Reduced Motion toggle, Cartoon Medieval Loading screen
- [ ] **Ranked PvP & Leaderboards:** ELO/Power bracket matchmaking (`MatchmakingService`), Endless Gauntlet PvE Tower, weekly Hub leaderboard
- [ ] **Plot Decorations & Social Visiting:** Buyable medieval plot decorations (banners, lanterns, statues, fountains) + visiting other players' plots
- [ ] **Beastiary & Cookbook Milestone Rewards:** Claimable Coin/Catalyst/Cosmetic rewards for discovery milestones
- [ ] **90-Second FTUE Onboarding:** Guided first-join arrows/prompts (Pick Starter -> Roll Food -> Feed Beast -> First Battle)
- [ ] **Artist 3D Asset & Teammate Studio UI Handoff:** Swap procedural beast rigs with Artist rigged models in `ReplicatedStorage.Assets.Beasts` & integrate custom Studio `ScreenGui` templates / Phase B 9-slice UI art
- [ ] **Mobile, Tablet & Console QA:** Portrait/landscape phone layout pass (≥ 44px touch targets), hold-to-inspect tooltips, Gamepad navigation, 60 FPS stress test with 8 players

---

## Phase 4: Fair Monetization, Battle Pass & Soft Launch — `0%`
- [ ] `MonetizationService.luau` with `PolicyService` compliance (`ArePaidRandomItemsRestricted` check)
- [ ] **Robux Pens #6–#9** unlock flow + **Gems** premium currency integration (`CurrencyPill` + top-up)
- [ ] **Fair QoL Game Passes & Dev Products:** Extra Vault/Bag slots, Fast/Multi-Roll QoL, Server-Wide Luck Boost, Plot Decoration packs, Diet Reset elixir (zero pay-to-win RNG lockouts)
- [ ] **Seasonal Battle Pass:** Free & Premium tracks driven by daily/weekly feeding, evolution, PvE, PvP & Raid quests
- [ ] **Analytics & Telemetry (`AnalyticsService`):** FTUE drop-off funnel, Manual vs. Auto battle ratio, economy Coin faucets/sinks
- [ ] **Final Balance & Security Pass:** Tune Lv.1–100 progression curve, food drop rates, 3v3 move power, exploit fuzzing
- [ ] **Soft Launch / Public Beta:** Publish experience, open community feedback & bug tracker
