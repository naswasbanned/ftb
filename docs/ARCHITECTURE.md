# Technical Architecture — Feed the Beast (Rojo + Luau)

**Version:** 1.0  
**Last Updated:** 2026-11-28  

---

## 1. Toolchain & Workflow

- **Sync:** Rojo (`default.project.json`)
- **Tool Manager:** Rokit (`rokit.toml`)
- **Packages:** Wally (`wally.toml`)
- **Lint & Format:** Selene + StyLua + `--!strict` Luau typing
- **Source Control:** Git + GitHub (main branch protected; feature branches per system)

### Map & 3D Asset Sync Strategy
- **Git / Rojo owns:** `ServerScriptService`, `ReplicatedStorage/Shared`, `ReplicatedStorage/Packages`, `StarterPlayerScripts`.
- **Roblox Studio (Team Create) owns:** `Workspace` (Central Hub, Plot templates, Arena geometry) and `ReplicatedStorage/Assets` (Beast models, Food props, VFX templates, Animations).
- Rojo's `default.project.json` sets `"$ignoreUnknownInstances": true` on `ReplicatedStorage` and `Workspace` so Rojo never wipes Studio-placed maps or assets.

---

## 2. Recommended Wally Packages

| Role | Package | Notes |
| :--- | :--- | :--- |
| Data Persistence | `ProfileStore` | Session-locked profiles; essential for scam/dupe-proof trading |
| Networking | `Blink` or `ByteNet` or `sleitnick/comm` | Strictly typed client-server events & requests |
| Cleanup | `sleitnick/trove` | Lifecycle cleanup for plots, battle rigs, UI connections |
| UI (if code-driven) | `Fusion` or `Vide` | Lightweight reactive Luau UI |
| Promises / Async | `evaera/promise` | Clean async flows for matchmaking, saves, and trade timeouts |

---

## 3. Rojo Repository Layout

```text
feed-the-beast/
├── default.project.json
├── rokit.toml
├── wally.toml
├── stylua.toml
├── docs/                            # All PRD, progress, checklists, specs
└── src/
    ├── shared/
    │   ├── Types/
    │   │   ├── BeastTypes.luau
    │   │   ├── FoodTypes.luau
    │   │   ├── BattleTypes.luau
    │   │   └── TradeTypes.luau
    │   ├── Data/
    │   │   ├── Beasts.luau
    │   │   ├── Foods.luau
    │   │   ├── Moves.luau
    │   │   ├── Traits.luau
    │   │   ├── Elements.luau
    │   │   └── PvEStages.luau
    │   ├── BattleEngine/            # Pure deterministic combat logic
    │   │   ├── BattleState.luau
    │   │   ├── DamageCalc.luau
    │   │   ├── StatusResolver.luau
    │   │   └── AutoAI.luau
    │   └── Util/
    │       ├── WeightedRNG.luau
    │       └── Validation.luau
    ├── server/
    │   ├── init.server.luau
    │   └── Services/
    │       ├── DataService.luau
    │       ├── PlotService.luau
    │       ├── FoodRNGService.luau
    │       ├── FeedingService.luau
    │       ├── EvolutionService.luau
    │       ├── BattleService.luau
    │       ├── MatchmakingService.luau
    │       ├── TradeService.luau
    │       └── ShopService.luau
    └── client/
        ├── init.client.luau
        ├── Controllers/
        │   ├── PlotController.luau
        │   ├── BattleController.luau
        │   ├── TradeController.luau
        │   └── AudioVFXController.luau
        └── UI/
            ├── HUD.luau
            ├── FoodRollModal.luau
            ├── BeastInspector.luau
            ├── BattleUI.luau
            ├── TradeWindow.luau
            └── Beastiary.luau
```

---

## 4. Core Luau Type Contracts

```luau
--!strict
export type ElementType = "Pyro" | "Frost" | "Volt" | "Venom" | "Nature" | "Void"
export type RarityType = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"

export type MoveInstance = {
	MoveId: string,
	Tier: number,               -- 1..3
	OverrideElement: ElementType?,
	BonusStatus: string?,
	Locked: boolean,
}

export type BeastInstance = {
	Uid: string,
	SpeciesId: string,
	Nickname: string?,
	Stage: number,              -- 1..3
	Level: number,
	XP: number,
	Stats: { HP: number, ATK: number, DEF: number, SPD: number, CRIT: number },
	DietAffinity: { [ElementType]: number },
	Moves: { MoveInstance },    -- 1..4 slots
	Traits: { string },         -- Max 2
	Mutations: { string },      -- Visual modifier tags
	Fullness: number,
	Favorite: boolean,
	OriginalOwnerId: number,
}

export type FoodStack = {
	FoodId: string,
	Count: number,
}

export type PlayerProfile = {
	SchemaVersion: number,
	Coins: number,
	PlaytimeSeconds: number,
	HighestPvEStage: number,
	PvPRating: number,
	UnlockedPens: number,
	ActivePenUids: { [number]: string }, -- PenIndex -> BeastUid
	BattlePartyUids: { string },         -- Max 3 BeastUids
	Beasts: { [string]: BeastInstance },
	FoodInventory: { [string]: number }, -- FoodId -> Count
	PityCounters: { Rare: number, Epic: number },
	FreeRolls: { Count: number, LastRegenTimestamp: number },
	Beastiary: { [string]: boolean },
	Cookbook: { [string]: boolean },
	PlotTheme: string,
}
```

---

## 5. Server-Authoritative Security Boundaries

1. **RNG Rolls (`FoodRNGService`):** Server generates roll results using `Random.new()`, updates pity counters, adds food to `Profile.Data.FoodInventory`, and sends only the result ID to the client for animation.
2. **Feeding (`FeedingService`):** Client sends `(BeastUid, FoodId, TargetMoveSlot?)`. Server verifies ownership, food count > 0, fullness cap, move lock status, and applies all stat/move/diet/trait mutations atomically.
3. **Battles (`BattleService`):** Client only sends intents (`{ Type = "Move", Slot = 2 }` or `{ Type = "Swap", PartyIndex = 2 }` or `{ Type = "SetAuto", Enabled = true }`). Server validates Energy/turn ownership, runs `BattleEngine`, broadcasts structured `TurnEvent[]` logs, and updates rewards/ELO.
4. **Trading (`TradeService`):** Never trust client-sent beast stat payloads. Client only references `BeastUid` / `FoodId`. Server verifies items are not locked/favorited/in-battle, enforces 5s countdown server-side, swaps references in a single tick while both `ProfileStore` sessions are active, and triggers immediate save + audit log.

---

## 6. Remote Event / Request Surface (High-Level)

| Namespace | Client -> Server (Requests) | Server -> Client (Events) |
| :--- | :--- | :--- |
| **FoodRNG** | `RequestRoll(PotId, Count)` | `RollResult(Foods[])`, `ServerLuckUpdated(EndsAt)` |
| **Feeding** | `FeedBeast(BeastUid, FoodId, MoveSlot?)`, `ToggleMoveLock(BeastUid, Slot)` | `BeastUpdated(BeastUid, Patch)` |
| **Evolution** | `RequestEvolve(BeastUid, TargetSpeciesId)` | `BeastEvolved(BeastUid, NewBeast)` |
| **Plot** | `AssignPen(PenIdx, BeastUid)`, `BuyPen()`, `SetPrivacy(Mode)` | `PlotStateSync(PlotSnapshot)` |
| **Battle** | `StartPvE(StageId)`, `ChallengePvP(TargetPlayer, Mode)`, `SubmitAction(Action)`, `ToggleAuto(Bool)` | `BattleStarted(Snapshot)`, `TurnResolved(Events[], NewState)`, `BattleEnded(Summary)` |
| **Trade** | `RequestTrade(Player)`, `SetOffer(Items)`, `SetReady(Bool)`, `ConfirmTrade()` | `TradeUpdated(SessionState)`, `TradeCompleted()`, `TradeCancelled(Reason)` |
