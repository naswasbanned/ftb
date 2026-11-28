# What's Next — Feed the Beast

**Updated:** 2026-11-28  
**Current Gate:** Answer [`DESIGN_QUESTIONS.md`](./DESIGN_QUESTIONS.md) -> Lock PRD v2.0 -> Start Phase 2 (Evolution / New Beasts / Live PvP / Trading)

---

## 1. Open Design Decisions (Needs User Input)

Before writing code, confirm these 5 decisions so `ARCHITECTURE.md` and `PRD.md` reflect your exact vision:

1. **Battle Squad Format:** ✅ **Decided (v1.1) — Simultaneous 3v3** (players choose up to 3 beasts to send before battle).
2. **How Players Get New Beasts:**
   - Option A: Buy/unlock Biome Eggs with Coins + PvE Boss drops.
   - Option B: Separate RNG Beast Hatcher alongside RNG Food.
   - Option C: Capture / recruit defeated wild PvE beasts.
3. **Feeding Limits & Move Overwrites:**
   - Option A *(Recommended)*: **Belly/Fullness cap** (burned off by battling) + **Move Slot Picker & Move Lock** UI.
   - Option B: Unlimited feeding (hard stat caps per stage) + purely random/chaotic move overwrites.
4. **3-Person Team Skill Split:**
   - How are your 3 developers split across **Luau Programming**, **3D Modeling/Animation**, and **Building/UI Design**?
   - Also confirm preferred UI approach: **Code-driven (`Fusion`/`Vide`)** vs. **Roblox Studio-built UI templates** wired by Luau controllers.
5. **Art Style & Tone:**
   - Cute & vibrant cartoon vs. cool monster-battler vs. goofy/chaotic mutant creatures.

---

## 2. Immediate Next Actions (Phase 2 — Core Loop Alpha)

Phase 1 Vertical Slice (3D Arena Battles, Visual Mutations, Click-to-Feed, Level/XP Bars, Modular UI) is **complete**! Pick the next Phase 2 milestone:

1. **Diet-Driven Branching Evolution (`EvolutionService`) + Getting New Beasts:**
   - Feed enough Pyro/Frost/Volt/Void foods + reach level threshold -> evolve starters into Stage 2/3 forms with new species, stat jumps, and Beastiary unlocks.
   - Add beast acquisition (Biome Eggs / Coin Shop / PvE Capture) + Pen assignment controls.
2. **Live 3v3 PvP Duels (`Workspace.BattleArena` Pedestals):**
   - Wire `Red Team_Pedestal` & `Blue Team_Pedestal` prompts for live player-vs-player 3v3 matches with 15s turn timers.
3. **Scam-Proof Trading (`TradeService` + `TradeWindow`):**
   - Two-stage confirm, 5s countdown, full beast inspection cards, atomic `ProfileStore` swap.

---

## 3. Next Session Startup Prompt (Copy-Paste Helper)

> "Read `docs/WHATS_NEXT.md` and `docs/PROGRESS.md`, then continue from our next priority item."
