# First Build Guide (Essential Vertical Slice) — Feed the Beast

This document defines the **exact minimum file structure and build order** for **Build #1 (Phase 1 Vertical Slice)**:

> **Goal of Build #1:** Join game -> see Starter Beast on Personal Plot -> Roll RNG Food -> Feed Beast (stats + **attack move changes/mutates**) -> Battle a PvE Enemy (**Manual Turn-Based** or **Auto-Battle**) -> Earn Coins -> Roll more food.

---

## 1. Essential Rojo File Structure (Build #1 Only)

Only build these files first. Do **not** build Trading, Ranked PvP, Shop, or Evolution until this vertical slice is playable end-to-end.

```text
feed-the-beast/
├── rokit.toml                       # Pins rojo, wally, stylua, selene
├── wally.toml                       # Dependencies (ProfileStore, Trove)
├── default.project.json             # Rojo map ($ignoreUnknownInstances: true)
├── stylua.toml
└── src/
    ├── shared/                      # -> ReplicatedStorage.Shared
    │   ├── Types.luau               # Strict Luau types (Beast, Food, Move, Battle)
    │   ├── Remotes.luau             # Central remote names / typed wrappers
    │   ├── Data/
    │   │   ├── Elements.luau        # 6-element matchup multipliers
    │   │   ├── Moves.luau           # 9 starter moves (Basic, Skill, Ultimate)
    │   │   ├── Foods.luau           # 15 starter foods (Stat, Teach Move, Mutate Move, Upgrade)
    │   │   └── Beasts.luau          # 3 starters + 3 PvE wild test enemies
    │   └── BattleEngine/
    │       ├── DamageCalc.luau      # Pure damage, crit, element math
    │       ├── BattleCore.luau      # Pure turn resolver (SPD, Energy, Status, KO)
    │       └── AutoAI.luau          # Utility AI for Auto-Battle mode
    ├── server/                      # -> ServerScriptService.Server
    │   ├── init.server.luau         # Service bootstrapper
    │   └── Services/
    │       ├── DataService.luau     # Profile load/save + starter beast grant
    │       ├── FoodRNGService.luau  # Weighted RNG + free roll regen + pity
    │       ├── FeedingService.luau  # Apply food, change/mutate move slots, fullness
    │       ├── PlotService.luau     # Assign personal plot + spawn beast in Pen #1
    │       └── BattleService.luau   # Authoritative 1v1 PvE loop (Manual + Auto)
    └── client/                      # -> StarterPlayerScripts.Client
        ├── init.client.luau         # Client bootstrapper
        └── UI/
            ├── MainHUD.luau         # Coins, Roll/Beasts/Battle buttons
            ├── FoodRollUI.luau      # RNG Roll modal, rarity reveal, odds display
            ├── BeastFeedUI.luau     # Beast stats, 4 move slots, Move Slot Picker
            └── BattleUI.luau        # HP/Energy bars, 4 moves, Manual/Auto + 1x/2x
```

---

## 2. Exact First-Time Build Order

| Step | What to Build | Verification Milestone |
| :---: | :--- | :--- |
| **1** | **Toolchain Setup** (`rokit`, `rojo`, `wally`, Studio Rojo plugin) | `rojo serve` connects to your `Feed The Beast` Studio place |
| **2** | **Studio Place Check & Rojo Config** (`default.project.json`, `wally.toml`) | Existing Studio map/models remain untouched on sync |
| **3** | **Shared Data + `DataService`** (`Types`, `Elements`, `Moves`, `Foods`, `Beasts`) | Player joins and receives Starter Beast + 3 free rolls in profile |
| **4** | **RNG Roll + Feeding + Move Mutation** (`FoodRNGService`, `FeedingService`, `FoodRollUI`, `BeastFeedUI`) | Roll *Magma Pepper* -> Feed Starter -> Attack slot changes to *Inferno Belch* |
| **5** | **Personal Plot & Pen #1** (`PlotService`) | Player spawns at their plot with their beast physically visible in Pen #1 |
| **6** | **1v1 PvE Battle (Manual + Auto)** (`BattleEngine`, `BattleService`, `BattleUI`) | Enter PvE fight, attack with newly learned move in Manual OR toggle Auto, win Coins |

---

## 3. Environment & Tool Audit (2026-11-28 — Verified After Setup)

| Tool / Integration | Status | Details |
| :--- | :---: | :--- |
| **Roblox Studio MCP** | ✅ Working | Connected to open place **`Feed The Beast`** (`placeId: 130080877790660`, `universeId: 10779374113`) |
| **Git** | ✅ Working | `git 2.53.0` (initialized in `feed-the-beast/`) |
| **Rokit** | ✅ Installed | `rokit 1.2.0` |
| **Rojo** | ✅ Installed | `Rojo 7.7.1` (`rojo build` verified) |
| **Rojo Studio Plugin** | ✅ Installed | Installed via `rojo plugin install` |
| **Wally** | ✅ Installed | `wally 0.3.2` (`ProfileStore`, `Trove`, `Signal` installed) |
| **StyLua** | ✅ Installed | `stylua 2.6.0` |
| **Selene** | ✅ Installed | `selene 0.32.0` |
| **Lune** | ✅ Installed | `lune 0.11.1` (`tests/BattleEngine.test.luau` passes) |
