# Progress Tracker — Feed the Beast

**Project Phase:** Phase 3 Active (`v3.6`) — 28 Sculpted 3D Beast Meshes (100% Primary Beastiary + Both Raid Bosses!), Icon-First 49-Food UI, Always-Free Rolls, Zero-Reset Plots & Grounded 60 FPS Animation!  
**Overall Completion:** 87% (Phases 0–2 100% complete; Phase 3 ~58% complete)  
**Last Updated:** 2026-11-29  

---

## Phase Dashboard

| Phase | Name | Target Window | Status | Progress |
| :--- | :--- | :--- | :--- | :---: |
| **Phase 0** | Pre-Production, PRD & Rojo Setup | Week 0–1 | 🟢 Done | `100%` |
| **Phase 1** | Vertical Slice (Roll -> Feed -> Move Change -> 3D 3v3 Battle) | Weeks 1–3 | 🟢 Done (MVP) | `100%` |
| **Phase 2** | Core Loop Alpha (Evolution, Eggs/Treatments/Event Dispenser, Live PvP, Trading, Raids, 5-Zone PvE & 49 Foods) | Weeks 4–6 | 🟢 Done | `100%` |
| **Phase 3** | Beast Mesh Overhaul (28/66), Icon-First Food UI, 60 FPS Animation, VFX/Shaders, Audio, Meta & Mobile QA | Weeks 7–8 | 🟡 In Progress | `58%` |
| **Phase 4** | Fair Monetization, Analytics & Soft Launch | Weeks 9–10 | ⚪ Not Started | `0%` |

---

## Current Sprint Focus

- **Completed (Steps 1 & 2):**
  - **Step 1 — Branching Diet Evolution & Plot Pen Management:** 5-stage evolution chains (`Lv. 20 / 45 / 80 / 100`) for all 3 Starters (with Diet Affinity branching at Stage 1 -> 2) and all 5 Special Beasts (`RequiresCatalyst = true`), `EvolutionService`, live `★ EVOLVE!` buttons in `BookModal` & `ClickFeedModal`, `AssignPen` / `RemoveFromPen`, and Coin unlocks for Pens #4 (`300C`) & #5 (`600C`) with dynamic 3D fenced pen spawning.
  - **Step 2 — Biome Eggs, Pre-Battle Treatments, Event Beast Dispenser & PvE Wild Capture:** `ShopCatalog`, `EggService`, 3D incubating egg on `EggHatchPad` with live countdown -> `CLICK TO HATCH!`, 4 temporary squad treatments (lasting 3 battles, wired authoritatively into `BattleCore`), Event/Meta Beast Shrine (`200C`, 20-roll Special Beast pity), 25% PvE wild capture chance, Stage 3 Boss Evolution Catalyst drop, and full 3-tab `ShopModal` + 4-button `NavDock` + proximity pills.
- **Next Up:** See [`WHATS_NEXT.md`](./WHATS_NEXT.md) (Step 3: Live 3v3 PvP Colosseum Duels, Step 4: Scam-Proof Lv.50 Trading, Step 5: Raid Boss Event Lobby).

---

## System Readiness Matrix

| System | Design | Data Spec | Server Code | Client / UI | Tested |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Rojo Toolchain & Project Config | ✅ | N/A | ✅ | ✅ | ✅ |
| Player Data (`ProfileStore` v4 schema) | ✅ | ✅ | ✅ | ✅ | ✅ |
| RNG Food & Pity System (500 Mythic) | ✅ | ✅ | ✅ | ✅ | ✅ |
| Feeding, Move Mutation & Spammable UI | ✅ | ✅ | ✅ | ✅ | ✅ |
| Personal Plot, Pen Upgrades & Roaming Field | ✅ | ✅ | ✅ | ✅ | ✅ |
| Team-Turn 5E 3v3 Battle Engine + Treatments | ✅ | ✅ | ✅ | ✅ | ✅ (Lune) |
| Branching 5-Stage Evolution & Catalysts | ✅ | ✅ | ✅ | ✅ | ✅ (Lune) |
| Biome Eggs (3D Nest), Treatments & Event Dispenser | ✅ | ✅ | ✅ | ✅ | ✅ (Lune) |
| PvE Biomes, Boss Catalyst & Wild Capture | ✅ | ✅ (5 zones / 15 stages) | ✅ | ✅ (World Map + Stars) | ✅ (Lune) |
| Live 3v3 PvP (Colosseum Pedestals) | ✅ | ✅ | ✅ | ✅ | ✅ (Lune) |
| Scam-Proof Trading (Player Lv.50 / Special Lv.45) | ✅ | ✅ | ✅ | ✅ | ✅ (Lune) |
| Co-op Raid Boss Event Lobby (5p / 15 beasts) | ✅ | ✅ | ✅ | ✅ | ✅ (Lune + Studio) |
| Light Robux Shop, Battle Pass & Policy Compliance | ✅ | ⬜ | ⬜ | ⬜ | ⬜ |

*Legend: ✅ Done | 🟡 Draft/Partial | ⬜ Not Started*

---

## Session History Log

### 2026-11-28 — Session 14: Phase 3 Beast Mesh Overhaul, World Revert & 60 FPS Animation Rigging (`v3.1`)
- **Reverted World Assets per User Verdict:** Reset `MaterialVariant = ""` across all 402 `Workspace` parts, removed `MaterialService.AssistantMaterials` and `Workspace.Batch3_BeastMeshPreview`, and removed `WorldCraftService.luau` / `MedievalWorldKit.luau` while keeping the spacious `124×124` U-shape plots, Shaders (`LightingService`/`ShaderController`), 5-Layer `CombatVFX`/`WorldVFX`, uploaded UI art (`Assets.UI`), and all 4 sculpted 3D Beast Mesh models (`ReplicatedStorage.Assets.Beasts`: `pebble_pup`, `spark_kit`, `slime_grub`, `sunfire_god_drake`).
- **Clean Accessory-Free Silhouettes:** Removed collars, pauldrons, capes, crowns, rings, and spikes from `BeastModelBuilder.luau` across both 3D mesh and procedural rigs.
- **Anatomical Auto-Rigging & 60 FPS Expressive Animation:** Upgraded `BeastModelBuilder.luau` to orient every `Motor6D` joint using `opts.CFrame.Rotation` with rotation-invariant anatomical pivots (neck/stem, tail base, wing shoulders, top hip sockets, and merged `Motor_FrontLegs` / `Motor_BackLegs` / `Motor_Legs`), paired with upgraded `BeastAnimator.luau` (layered idle breathing, head look/tilt, tail wag, wing flaps, live open-courtyard roaming wander AI with 4-leg alternating trot gait, and expressive `Eat`, `Happy`, `Attack`, `Hurt`, `Faint`, `Evolve` actions).

### 2026-11-28 — Session 13: Phase 2 Step 6 — 5 PvE Biomes (15 Stages + Stars) & 49 Mystery Foods (`v2.7`)
- **49 Mystery Foods & 18 Moves (`Foods.luau`, `Moves.luau`, `FeedingService.luau`):** Expanded from 20 to 49 dishes across all 7 rarities (10 Common, 10 Uncommon, 9 Rare, 8 Epic, 6 Legendary, 4 Mythic, 2 Secret), adding 7 new Moves (including Frost/Venom/Nature Ultimates), Element Shift Prism dishes (`MutateElement`), Move Tier Upgrades (`UpgradeMoveTier`), Cursed Risky dishes, and Fun Cosmetic dishes (`IceSpikes`, `StaticAura`, `GoldenSparkle`).
- **5 PvE Zones / 15 Stages & 7 New Wild/Boss Beasts (`Beasts.luau`, `BeastConfig.luau`, `BattleService.luau`, `DataService.luau`):** Built `Beast Den`, `Training Meadow`, `Dark Woods`, `Ruined Keep`, and `Colosseum Bosses` with enemy level scaling (`ScaleInstanceToLevel`), unlock progression, Biome Boss Catalyst drops (2x on Stage 15), and persistent 1–3 Star ratings (`PvEStageStars`, `CalculatePvEStars`).
- **World Map Level Select UI (`TeamSelectModal.luau`, `MainUI.luau`):** Added 5-Zone selector strip with `★ X/9` totals, 3 Shield Stage Tiles per zone with boss crowns & lock states, and dynamic 1–3 Star Victory pops.
- Generated formatted Word catalog (`docs/FeedTheBeast_Catalog.docx`) covering every Beast species & Mystery Food.

### 2026-11-28 — Session 12: Phase 2 Steps 3–5 — Live 3v3 PvP, Scam-Proof Trading & 5p/15-Beast Co-op Raid Boss (`v2.6`)
- **Step 3 (Live 3v3 PvP):** Extended `BattleCore.luau` with `CreatePvPBattle`, `SubmitSideAction`, `GetViewForSide`, and `MapEventsForSide`; built `PvPService.luau` supporting Colosseum `BluePedestal`/`RedPedestal` auto-matchmaking + direct player duel invites, 30s turn skip timer, 20s disconnect grace period, and Casual W/L tracking.
- **Step 4 (Scam-Proof Trading):** Built pure `TradeCore.luau` + `TradeService.luau` + Cartoon Medieval `TradeModal.luau` enforcing Player Lv.50 unlock, Special Beast Lv.45+ gate, last-beast & 30-vault checks, two-stage Ready lock (edit resets both locks), 5-second safety countdown, Rarity Disparity warnings, atomic single-frame swap with immediate `ProfileStore:Save()`, and audit logs.
- **Step 5 (Co-op Raid Boss Event Lobby):** Built dedicated Ruined-Keep Raid Boss Event Arena (`Workspace.Arenas.RaidEventArena` at `(0, 260, -720)`) with `RaidLobbySpawn`, `RaidBossSpawn`, 15 staggered `RaidPlayerSpawn_1..15`, and sweeping low-angle `RaidCameraAnchor`; built `RaidCore.luau`, `RaidService.luau`, `RaidArenaController.luau`, and `RaidHUD.luau` supporting 1–5 players (15 beasts), dynamic Boss stat scaling (`Obsidian Dragon-King`, `Abyssal Void-Hydra`), Enrage & AoE cleave phases, and shared Catalyst + 20% Special Beast rewards.
- Added `tests/MultiplayerSystems.test.luau` (100% pass alongside `BattleEngine` & `Progression` tests, 0 Selene warnings, Studio Playtest verified, pushed to branch `feat/phase2-pvp-trading-raids`).

### 2026-11-28 — Session 11: Cartoon Medieval Flying Kingdom Map Redesign (`v2.5`)
- Rebuilt the entire pre-built Studio world directly in `Feed The Beast` (`Edit` mode, saved to Team Create) to match `docs/DESIGN_SPEC.md` §7:
  - **Central Grand Medieval Colosseum (`Workspace.Arenas.Arena3v3`):** Timber-and-stone circular battle ring with 4 wide arched stone-and-timber gates, 12 glowing brazier banner pillars with inward & outward red-and-leaf royal banners, and preserved 3v3 spawn/pedestal/camera anchors.
  - **Hub Kingdom Courtyard (`Workspace.Hub`):** Cobblestone ring promenade + 8 wide cobblestone bridge spokes leading through 8 open medieval gatehouses (with hanging lantern posts & banners) + wooden palisades; 4 cartoon medieval stations cleanly placed in diagonal alcoves (`EggAndTreatmentShop` striped market stall with display eggs, `EventBeastDispenser` purple arcane shrine, `TradingPlazaPad` red-roofed royal gazebo, `RaidEventPortal` stone portal arch).
  - **8 Spacious Cartoon Medieval Plot Islands (`Workspace.PlotPads.PlotPad_1..8`) + Timber Sky-Bridges:** Unobstructed 14-stud timber sky-bridges with iron-capped posts, medieval Welcome Archways with `OwnerSign`, wooden palisades, 3 iron-cornered starter pens + 6 reserve slots, mini red-and-white striped Food Stall (`DispenserAnchor`), stone-ringed golden-hay Egg Hatching Nest (`EggHatchPad`), and back-corner oaks & giant mushrooms.
  - **Removed Blocking Tree Island & Built Far-Sky Backdrop (`Workspace.SkyBackdrop`):** Eliminated the old `FloatingIslandScenery` island blocking the plot bridge; placed 12 scenic floating watchtower & oak islets strictly outside `R = 375–450` (far beyond the `R = 240` plot ring) plus stylized cartoon clouds.

### 2026-11-28 — Session 10: Cartoon Medieval UI Overhaul & Articulated 3D Beasts (`v2.4`)
- Consumed `design.md` (saved to `docs/DESIGN_SPEC.md`) as the single visual source of truth.
- Built foundation modules: `Theme.luau` (exact Cartoon Medieval & Creature palette + `LuckiestGuy`/`FredokaOne`), `Assets.luau` (Phase A procedural / Phase B art-swap registry), `Motion.luau` (named tween presets, count-up, shake, reduced-motion), `BeastConfig.luau` (1.0x–5.0x tier growth & archetype mapping), and `LightingService.luau` (warm cartoon-medieval lighting + ColorCorrection/Bloom/SunRays/Atmosphere).
- Overhauled `BeastModelBuilder.luau` with 8 distinct Cartoon Medieval Motor6D-rigged archetypes (`BoarHound`, `StormLynx`, `SlimeCap`, `WingedDrake`, `StagGuardian`, `Cockatrice`, `CoiledWyrm`, `RoseThorn`), `Highlight` dark cartoon outlines, expressive cartoon eyes & brows, non-uniform ellipsoid shapes, and 5-tier evolution gear (collar → pauldrons → war cape → Titan crown & ground ring).
- Built `BeastAnimator.luau` (60 FPS procedural Idle, Eat/Chomp, Happy, Attack, Hurt flash, Faint, Evolve) wired across Plot pens, Roaming field, `ClickFeedModal`, and `BattleArenaController` (with 70ms hit-stop, camera shake, starburst hit VFX, and `FredokaOne` outlined damage numbers).
- Overhauled `UIHelpers.luau` and all UI screens (`MainUI`, `ShopModal` with striped shop awning, `FoodRollModal`, `BookModal`, `ClickFeedModal`, `TeamSelectModal`, `BattleHUD`, plus Victory/Defeat dropping ribbon & popping stars) with responsive edge-to-edge viewport scaling and minimal HUD (no Run button).

### 2026-11-28 — Session 9: Phase 2 Steps 1 & 2 — Evolution, Plot Pens, Eggs, Treatments & Event Dispenser (`v2.3`)
- Added **Sprint/Run** (`MovementController.luau`: Shift / Gamepad L3 / HUD toggle pill, FOV kick).
- **Step 1 (Evolution & Pens):** Built full 5-stage evolution chains (`Lv. 20 / 45 / 80 / 100`) in `Beasts.luau` with Diet Affinity branching for all 3 Starters and Catalyst-gated evolutions for all 5 Special Beasts; built `EvolutionService.luau`; added `AssignPen`, `RemoveFromPen`, and `BuyCoinPen` (`300C` / `600C`) in `PlotService.luau` with dynamic 3D fenced pen visuals and gold `★ READY TO EVOLVE!` highlights; wired `EVOLVE` and pen toggle controls into `BookModal.luau` & `ClickFeedModal.luau`.
- **Step 2 (Eggs, Treatments, Event Dispenser & Wild Capture):** Added `ShopCatalog.luau` & `EggService.luau` (`BuyEgg`, `HatchEgg`, `BuyTreatment`, `RollEventBeast` with 20-roll Special Beast pity); rendered clickable 3D incubating eggs on `EggHatchPad`; wired temporary 3-battle treatments into `BattleCore.luau`, `BattleService.luau`, and `TeamSelectModal.luau`; added 25% PvE wild capture chance & Stage 3 Boss Evolution Catalyst drops; built 3-tab `ShopModal.luau`, upgraded `NavDock` to 4 evenly-spaced buttons with Egg/Evo ready badges, and added proximity context pills for Hub shops and Plot Egg Nests.
- Added `tests/Progression.test.luau` (100% pass alongside `tests/BattleEngine.test.luau`, 0 Selene warnings, clean `rojo build`, verified in live Studio Playtest).

### 2026-11-28 — Session 8: Studio-Grade UI/UX Overhaul, Teleports & Proximity Auto-Hide (`v2.2`)
- Added `TeleportToPlot` & `TeleportToHub` server remotes with neon sky-crystal burst VFX and top-left Quick-Travel buttons (`My Plot` & `Colosseum`).
- Implemented proximity-aware auto-hiding UI: 3D billboards use `MaxDistance` + 100% Scale children, `ClickFeedModal` auto-closes and restores camera past 58 studs, and dynamic proximity context pills slide in near landmarks.
- Overhauled all 7 UI modules (`UIHelpers`, `MainUI`, `FoodRollModal`, `ClickFeedModal`, `BookModal`, `TeamSelectModal`, `BattleHUD`), fixing `UIGradient` button text visibility, removing `UIScale` hover overflow, moving HUD chips to Top-Center, and nesting badges cleanly inside buttons.

### 2026-11-28 — Session 7: Flying Sky-Island Lobby & Central Grand Colosseum (`v2.1`)
- Removed flat `Baseplate` and `RaidArena` from main lobby (Raid Boss moved to UI-teleported Event Lobby).
- Built **Flying Sky-Island Lobby** in Studio Edit mode: **Central Grand Colosseum (`Arena3v3`)** at `(0,0,0)` with stepped seating, 12 glowing brazier pillars, 4 open gates, and 3v3 spawns; **8 spacious floating open-field Plot Islands** circling at `R=240` with sky-bridges; tapered cliff undersides with glowing sky crystals, stylized trees, drifting sky-islets, clouds, and sky atmosphere.

### 2026-11-28 — Session 6: Pre-Built Static Studio World & Anchor-Driven Runtime (`v0.2.1`)
- Built permanent Edit-mode world directly in Roblox Studio (`Feed The Beast` place): `Workspace.Hub`, `Workspace.PlotPads` (`PlotPad_1..8`), `Workspace.Arenas` (`Arena3v3`), and `ReplicatedStorage.Assets/{Beasts,Foods,Cosmetics}`.
- Wired `PlotService`, `BattleArenaController`, `ClickFeedModal`, and `BeastModelBuilder` to bind onto static Studio anchors and clone Artist models from `ReplicatedStorage.Assets.Beasts` when available.

### 2026-11-28 — Session 5: PRD v2.0 Lock & Core Rework Complete (`v0.2`)
- Locked all 30 project lead answers in `DESIGN_QUESTIONS.md` & `PRD.md` v2.0.
- Rewrote `BattleCore`, `AutoAI`, `BattleService`, and `BattleHUD` for **Team-Turn 3v3 with Shared 5 Energy**, 1 move per beast per turn, **End Turn**, and **30s turn skip timer**.
- Reworked `Foods.luau`, `Beasts.luau`, `FoodRNGService`, and `FeedingService`: fine `0.1–3.0` stat scaling, 500-roll Mythic pity, Sell + Cook 5x duplicate sinks, Fullness = Lv.1–100 progression, Player Level, and 1-Starter Picker.

### 2026-11-28 — Sessions 1–4: PRD, Rokit/Rojo Setup & Vertical Slice (`v0.1`–`v1.2`)
- Installed Rokit/Rojo/Wally/StyLua/Selene/Lune + Rojo plugin; scaffolded full Phase 1 vertical slice with 3D arena battles, visual mutations, Click-to-Feed, and Book/Inventory.
