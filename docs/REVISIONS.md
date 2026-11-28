# Revisions & Decision Log — Feed the Beast

Track all meaningful changes to the PRD, architecture, scope, and game balance here so the team always knows *what* changed and *why*.

---

## Document Version History

| Date | Version | Files Affected | Summary of Changes | Author |
| :--- | :--- | :--- | :--- | :--- |
| 2026-11-28 | **v3.2** | `BeastAnimator.luau`, Studio `ReplicatedStorage.Assets.Beasts` (+10 models → 14 total), `docs/CHECKLIST.md`, `docs/PROGRESS.md`, `docs/REVISIONS.md` | **Phase 3 Batch A (10 3D Beast Meshes) & Grounded Idle Polish:** Removed vertical up-and-down bobbing during standing idle (added counter-tilted planted paws); generated, auto-oriented (`-Z`), grounded (`Y=0`), and explicitly segmented 10 new 3D Beast `MeshPart` templates in `ReplicatedStorage.Assets.Beasts`: `wild_sprout`, `wild_ember`, `wild_glacier`, `wild_bramble_boar`, `ember_drake`, `glacier_stag`, `volt_phoenix`, `venom_hydra`, `void_leviathan`, and `singularity_apex` (2nd Raid Boss). | User / AI |
| 2026-11-28 | **v3.1** | `BeastModelBuilder.luau`, `BeastAnimator.luau`, `Assets.luau`, `init.server.luau`, Studio Place (`Workspace` + `MaterialService`), removed `WorldCraftService.luau` & `MedievalWorldKit.luau` | **Phase 3 Refinement (User Verdict):** Reverted all custom PBR world materials (`MaterialVariant = ""`) and Phase 3 world craft props (`WorldCraftService`/`MedievalWorldKit`) while preserving the 4 sculpted 3D Beast Mesh models (`ReplicatedStorage.Assets.Beasts`), shaders, 5-layer VFX, and uploaded UI art; removed `Batch3_BeastMeshPreview` from `PlotPad_1`; stripped all collars, crowns, rings, and accessories from beasts; upgraded anatomical `Motor6D` auto-rigging + 60 FPS `BeastAnimator` (layered idle breathing, head look/tilt, tail wag, wing beats, open-courtyard roaming wander AI with 4-leg alternating trot gait, and expressive `Eat`/`Happy`/`Attack`/`Hurt`/`Faint`/`Evolve` actions). | User / AI |
| 2026-11-28 | **v3.0** | `LightingService.luau`, `ShaderController.luau`, `VfxUtil.luau`, `CombatVFX.luau`, `WorldVFX.luau`, `AssetBuilder.luau`, `BeastModelBuilder.luau`, `MedievalWorldKit.luau`, `WorldCraftService.luau`, `BattleArenaController.luau`, `RaidArenaController.luau`, `ClickFeedModal.luau`, `MainUI.luau`, `PlotService.luau`, Studio `PlotPad_1..8` (`v53`), `docs/skills/roblox-asset-vfx-craft/*` | Started **Phase 3 Grand Asset Overhaul** applying `roblox-asset-vfx-craft-v2`: expanded all 8 player plots to `124×124` spacious U-shape estates, upgraded Shaders & dynamic zone lighting (`GoldenDay`/`ColosseumHero`/`VolcanicRaid`/`StarlightNight`), built full 5-Layer Combat/Feeding/Evolution/World VFX Engine, rebuilt all 8 3D Beast archetypes through 3 sculpted geometry passes with 3-Material Medieval Tier Armor, and added 3-Pass Modular World Craft Kit (`MedievalWorldKit` + `WorldCraftService`). | User / AI |
| 2026-11-28 | **v2.7** | `Types.luau`, `Moves.luau`, `Foods.luau`, `Beasts.luau`, `BeastConfig.luau`, `FeedingService.luau`, `DataService.luau`, `BattleService.luau`, `TeamSelectModal.luau`, `MainUI.luau`, `tests/Progression.test.luau`, `docs/FeedTheBeast_Catalog.docx` | Completed **Phase 2 Step 6 (Phase 2 100%)**: Expanded to **49 Mystery Foods** (Element Shift Prisms, Move Tier Upgrades, Cursed dishes, Fun Cosmetics, Ultimates across all 6 Elements) and **18 Moves**; built **5 PvE Biome Zones / 15 Stages** with 7 new Wild/Boss beasts, enemy level scaling, Biome Boss Catalyst drops, persistent **1–3 Star** ratings (`PvEStageStars`), World Map Shield Stage Select UI, and generated formatted Word Beast & Food Catalog. | User / AI |
| 2026-11-28 | **v2.6** | `Types.luau`, `Remotes.luau`, `BattleCore.luau`, `TradeCore.luau`, `RaidCore.luau`, `DataService.luau`, `BattleService.luau`, `PvPService.luau`, `TradeService.luau`, `RaidService.luau`, `RaidArenaController.luau`, `TradeModal.luau`, `RaidHUD.luau`, `TeamSelectModal.luau`, `MainUI.luau`, `Workspace.Arenas.RaidEventArena`, `tests/MultiplayerSystems.test.luau` | Completed **Phase 2 Steps 3, 4 & 5**: Live Casual 3v3 PvP (Colosseum pedestals + direct invites, 30s turn skip, 20s disconnect grace), Scam-Proof Lv.50 Trading (Special Lv.45+ gate, two-stage lock, edit-resets-ready, 5s countdown, atomic swap, rarity warning), and Co-op 5-Player / 15-Beast Raid Boss Event Lobby with dedicated Ruined-Keep Raid Arena & sweeping camera angle. | User / AI |
| 2026-11-28 | **v2.5** | Studio Place (`Workspace.Arenas.Arena3v3`, `Workspace.Hub`, `Workspace.PlotPads`, `Workspace.SkyBackdrop`), `docs/PROGRESS.md`, `docs/REVISIONS.md` | Redesigned the entire **Flying Sky-Island Map** into a **Cartoon Medieval Flying Kingdom** (`design.md §7`): timber-and-stone Grand Medieval Colosseum with red-and-leaf banners & braziers, Hub Courtyard with striped Market Stall, Arcane Shrine, Royal Gazebo, Raid Portal & 8 open medieval bridge gatehouses, 8 spacious Beast Den Plot Islands with timber sky-bridges, wooden welcome archways, striped food stalls & golden hay egg nests, and removed the blocking tree island (far-sky watchtower islets moved strictly outside `R = 375+`). | User / AI |
| 2026-11-28 | **v2.4** | `Theme.luau`, `Assets.luau`, `Motion.luau`, `BeastConfig.luau`, `LightingService.luau`, `BeastModelBuilder.luau`, `BeastAnimator.luau`, `BattleArenaController.luau`, `PlotService.luau`, `src/client/UI/*`, `docs/DESIGN_SPEC.md` | Full **Cartoon Medieval UI Overhaul & 3D Beast Animation System** implementing `design.md`: wooden plank panels with metal corner brackets/rivets/leaf sprigs/heart ribbon, striped Shop Awning, Gold `LuckiestGuy` TitlePlaques, round red CloseButtons, CurrencyPills with count-up, Victory/Defeat ribbon & star pop modal, warm lighting, 8 Motor6D-rigged cartoon-medieval beast archetypes with `Highlight` outlines & 5-tier armor/crown upgrades, and 60 FPS procedural `BeastAnimator` (Idle, Eat, Happy, Attack, Hurt, Faint, Evolve). | User / AI |
| 2026-11-28 | **v2.3** | `Types.luau`, `Remotes.luau`, `Beasts.luau`, `ShopCatalog.luau`, `BattleCore.luau`, `DataService.luau`, `EvolutionService.luau`, `EggService.luau`, `PlotService.luau`, `BattleService.luau`, `ShopModal.luau`, `BookModal.luau`, `ClickFeedModal.luau`, `TeamSelectModal.luau`, `MainUI.luau`, `MovementController.luau`, `tests/Progression.test.luau` | Completed **Phase 2 Steps 1 & 2**: Added Sprint/Run, full 5-stage branching Diet Evolution (`Lv.20/45/80/100`, Catalyst gating for 5 Special Beasts), Plot Pen management (`AssignPen`/`RemoveFromPen`) + Coin Pen #4–5 unlocks with dynamic 3D fences, Biome Eggs with 3D incubating nest on `EggHatchPad`, Temporary 3-Battle Squad Treatments, Event/Meta Beast RNG Dispenser (20-roll Special pity), PvE Wild Capture (25%), Stage 3 Boss Catalyst drop, and 3-tab `ShopModal` + 4-button `NavDock`. | User / AI |
| 2026-11-28 | **v2.2** | `src/client/UI/*`, `PlotService.luau`, `Remotes.luau` | UI/UX polish pass: fixed `UIGradient` button text invisibility, removed `UIScale` hover overflow, moved HUD chips to Top-Center, nested badges inside buttons, added Quick-Travel teleports (`My Plot` & `Colosseum`), and switched 3D billboards to `MaxDistance` + Scale children. | User / AI |
| 2026-11-28 | **v2.1** | Studio Map (`Hub`, `PlotPads`, `Arenas`), `PRD.md`, `BattleArenaController.luau`, `PROGRESS.md` | Redesigned lobby into a **Flying Sky-Island** with a **Central Grand Colosseum (`Arena3v3`)** at `(0,0,0)`, **8 spaciously ringed floating Plot Islands** (`R=240`, wide sky gaps, sky-bridges, rocky crystal undersides, clouds & sky-islets), removed flat `Baseplate`, and moved **Raid Boss** out of the main lobby into a UI-teleported Event Lobby. | User / AI |
| 2026-11-28 | **v2.0** | `DESIGN_QUESTIONS.md`, `PRD.md`, `REVISIONS.md`, `PROGRESS.md`, `CHECKLIST.md`, `WHATS_NEXT.md` | Locked full v2.0 spec from all 30 questionnaire answers: Team-Turn 3v3 combat with 5 Shared Energy + 30s skip timer, Fullness = leveling/evolution progress, `0.1–3.0` food scaling (Common–Rare stats, Epic–Leg moves, Mythic–Secret ultimates, dedicated Cosmetic Fun Foods), 500-roll Mythic pity, Beast Lv.100 cap (evolves at 20/45/80/100), Player Level 50 trade unlock, 3–9 Pens on 8-player open-field plot, 5-player/15-beast Co-op Raid, Studio ScreenGui workflow, remove old `BattleArena` for rework, Battle Pass roadmap. | User / AI |
| 2026-11-28 | **v1.2** | `BeastModelBuilder.luau`, `BattleArenaController.luau`, `PlotService.luau`, `src/client/UI/*`, `Types.luau`, `BattleCore.luau` | Option A complete: Wired 3D `Workspace.BattleArena` 3v3 battles (camera, lunges, hit bursts, floating damage, 3D click targeting), added 10 3D food mutations to pen & arena beasts, split UI into 7 modules with open-viewport `BattleHUD`, Move Lock toggles, and `FoodRollModal` with Odds & Pity tracker. | User / AI |
| 2026-11-28 | **v1.1** | `PRD.md`, `Types.luau`, `Beasts.luau`, `Foods.luau`, `BattleCore.luau`, `AutoAI.luau`, `DataService.luau`, `FeedingService.luau`, `PlotService.luau`, `BattleService.luau`, `MainUI.luau`, `tests/BattleEngine.test.luau` | Implemented 4 user playtest revisions: (1) Click-the-Beast-first 3D pen feeding, (2) Beast Level & `XP / NextXP` progress bars on pens + UI (XP from both feeding and battle), (3) 4-tab Progression Book & Inventory (`My Beasts`, `Food Bag`, `Beastiary`, `Cookbook`), (4) Full simultaneous **3v3** battle engine + pre-battle Team Select (choose beasts to send) and 3 starter beasts across 3 pens. | User / AI |
| 2026-11-28 | **v1.0.1** | `rokit.toml`, `wally.toml`, `default.project.json`, `src/**`, `tests/**`, `docs/*` | Installed Rokit/Rojo/Wally/StyLua/Selene/Lune + Rojo plugin; scaffolded and unit-tested Build #1 Vertical Slice (`$ignoreUnknownInstances: true` preserves `Workspace.BattleArena`). | Team / AI |
| 2026-11-28 | **v1.0** | `PRD.md`, `ARCHITECTURE.md`, `GAME_DATA_SPEC.md`, `CHECKLIST.md`, `PROGRESS.md`, `WHATS_NEXT.md` | Initial full PRD, Rojo technical architecture, starter data specs, and 10-week 3-person roadmap created. | Team / AI |

---

## Key Architecture & Design Decisions (ADR Log)

### ADR-001: Battle Scope — Live PvP + PvE with Dual Mode (Manual Turn-Based & Auto)
- **Date:** 2026-11-28
- **Status:** Accepted
- **Context:** Players want both tactical turn-based attacks and relaxed auto-battling across PvE and Live PvP.
- **Decision:** Build a single pure deterministic `BattleEngine` module executed authoritatively on the server. Manual players submit move/swap commands; Auto-mode runs a server-side Utility AI using the exact same action pipeline.
- **Consequences:** Zero duplicated combat logic between PvE, PvP, Manual, and Auto; resistant to client exploiters.

### ADR-002: Home Base — Personal Plot with Beast Pens
- **Date:** 2026-11-28
- **Status:** Accepted
- **Context:** Players need a physical space to feed, showcase, and interact with beasts.
- **Decision:** 6–8 personal plots around a shared Central Hub; players start with 2 expandable Beast Pens + Plot Feeder Station, supporting both tactile food-tossing and fast menu feeding.
- **Consequences:** Drives social flexing and organic trading without requiring separate private servers.

### ADR-003: Monetization — Light, Fair Robux Shop
- **Date:** 2026-11-28
- **Status:** Accepted
- **Context:** Avoid pay-to-win backlash and comply with global Roblox paid-random-item restrictions.
- **Decision:** Keep RNG food rolls 100% funded by free timers and earned Coins. Monetize QoL passes, cosmetics, and Server-Wide Luck Boosts with `PolicyService` checks.
- **Consequences:** Strong player goodwill and global availability without region-locking issues.

### ADR-004: Rojo + Team Create Hybrid Workflow
- **Date:** 2026-11-28
- **Status:** Proposed (Default)
- **Context:** A 3-person team risks merge conflicts if binary `.rbxl` files are committed to Git.
- **Decision:** All `.luau` scripts and data tables live in Git via Rojo; 3D maps and beast rigs live in Roblox Team Create / exported asset IDs referenced by `src/shared/Data/`.
- **Consequences:** Clean Git history and parallel work between programmers and 3D artist/builder.

### ADR-005: Anti-Dupe Trading via ProfileStore Session Locking
- **Date:** 2026-11-28
- **Status:** Proposed (Default)
- **Context:** Creature trading games are prime targets for disconnect-duplication exploits.
- **Decision:** Use `ProfileStore` with strict session locking, two-step confirmation with 5s cooldown, and single-frame atomic server memory swaps with immediate save + audit log.
- **Consequences:** High economy integrity from Day 1 of trading.
