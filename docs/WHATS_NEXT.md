# What's Next — Feed the Beast

**Updated:** 2026-11-28  
**Current Milestone:** Phase 2 Steps 1 & 2 Complete (`v2.3` — Branching 5-Stage Evolution, Plot Pen Upgrades, Biome Eggs, Pre-Battle Treatments, Event Beast Dispenser & Wild Capture)!

---

## 1. Completed Milestones

- ✅ **PRD v2.0+ Locked** ([`DESIGN_QUESTIONS.md`](./DESIGN_QUESTIONS.md) — all 30 project lead answers captured).
- ✅ **Flying Sky-Island Studio World** (`Workspace.Arenas.Arena3v3` Central Colosseum, `Workspace.Hub`, `Workspace.PlotPads.PlotPad_1..8`, `ReplicatedStorage.Assets`).
- ✅ **Core Gameplay & UI Polish** (Sprint/Run, 3v3 Team-Turn 5E Combat, Spammable Click-to-Feed, 500-roll Mythic pity Food RNG, Quick-Travel Teleports, Proximity Auto-Hide).
- ✅ **Phase 2 Step 1 — Evolution & Plot Pens** (`EvolutionService`, 5-stage Lv.20/45/80/100 chains with Diet Affinity branching & Special Beast Catalysts, `AssignPen`/`RemoveFromPen`, Coin unlocks for Pens #4 & #5).
- ✅ **Phase 2 Step 2 — Eggs, Treatments, Event Dispenser & Wild Capture** (`ShopCatalog`, `EggService`, 3D incubating egg on `EggHatchPad`, temporary 3-battle squad treatments, Event Beast Shrine with 20-roll Special pity, 25% PvE wild recruit, Stage 3 Boss Catalyst drop, 3-tab `ShopModal`).

---

## 2. Immediate Next Actions (Choose Next Step!)

1. **Step 3 — Live 3v3 PvP Colosseum Duels (`PvPService`):**
   - Wire Colosseum `BluePedestal` & `RedPedestal` (plus direct player duel invites) for live Casual 3v3 Team-Turn PvP using the exact same `BattleCore` & `BattleArenaController` (with 30s turn skip timer + 20s disconnect grace).
2. **Step 4 — Scam-Proof Trading (`TradeService` + `TradeModal`):**
   - Wire `TradingPlazaPad` + player trade requests with Player **Lv. 50** unlock gate, **Special Beast Lv. 45+** trade rule, two-stage ready lock (edit resets ready), 5-second countdown, full beast stat/move inspection cards, and atomic `ProfileStore` swap.
3. **Step 5 — Co-op Raid Boss Event Lobby (`RaidService` + Dedicated Event Arena):**
   - UI-triggered teleport to a separate Event Lobby / Raid Arena supporting up to **5 players (15 beasts)** vs. a dynamically scaled Raid Boss with unique camera angle and boss rewards.
4. **Step 6 — Plot Decorations, Robux Shop (`PolicyService`) & Battle Pass:**
   - Plot Decorations shop, Robux unlocks for Pens #6–#9, QoL passes, and Seasonal Battle Pass track.
5. **Step 7 — Artist 3D Assets & Teammate Studio `ScreenGui` Handoff:**
   - Drop rigged 3D beast models into `ReplicatedStorage.Assets.Beasts/<speciesId>` (auto-picked up by `BeastModelBuilder`) and begin connecting custom Studio UI templates if ready.

---

## 3. Next Session Startup Prompt (Copy-Paste Helper)

> "Read `docs/WHATS_NEXT.md` and `docs/PROGRESS.md`, then continue from our next priority item."
