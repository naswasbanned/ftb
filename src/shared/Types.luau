--!strict

export type ElementType = "Pyro" | "Frost" | "Volt" | "Venom" | "Nature" | "Void"
export type RarityType = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"
export type StatusType = "Burn" | "Poison" | "Frostbite" | "Shock" | "Shield" | "Stun"
export type MoveSlotKind = "Basic" | "Skill" | "Ultimate"

export type StatBlock = {
	HP: number,
	ATK: number,
	DEF: number,
	SPD: number,
	CRIT: number, -- Percentage 0..100
}

export type MoveDef = {
	Id: string,
	Name: string,
	Kind: MoveSlotKind,
	Element: ElementType,
	EnergyCost: number, -- Shared Team Energy cost (default 5 per team turn)
	Power: number,
	Description: string,
	StatusEffect: StatusType?,
	StatusChance: number?, -- 0..1
	ShieldPercent: number?, -- Self shield as % of max HP
	LifestealPercent: number?, -- % of damage dealt healed
	BonusPerPoisonStack: number?, -- Multiplier bonus per Poison stack on target
}

export type MoveInstance = {
	MoveId: string,
	Tier: number, -- 1..3
	OverrideElement: ElementType?,
	BonusStatus: StatusType?,
	BonusStatusChance: number?,
	Locked: boolean,
}

export type FoodEffect = {
	StatDeltas: {
		HP: number?,
		ATK: number?,
		DEF: number?,
		SPD: number?,
		CRIT: number?,
	}?,
	DietAffinity: { [ElementType]: number }?,
	TeachMoveId: string?,
	MutateElement: ElementType?,
	MutateStatus: StatusType?,
	MutateStatusChance: number?,
	UpgradeMoveTier: number?,
	GrantTraitId: string?,
	CosmeticLook: string?, -- Only on dedicated Fun Cosmetic Foods!
}

export type FoodDef = {
	Id: string,
	Name: string,
	Rarity: RarityType,
	Description: string,
	Color: { number }, -- { R, G, B } 0..255
	FullnessGain: number, -- Progress added toward beast level-up / evolution!
	SellPrice: number,
	IsCosmeticFunFood: boolean?,
	NeedsMoveSlot: boolean,
	Effect: FoodEffect,
}

export type EvolutionRule = {
	TargetSpeciesId: string,
	RequiredElement: ElementType?, -- Optional branch preference (nil = default fallback path)
	MinAffinity: number,
	MinLevel: number,
	RequiresCatalyst: boolean,
}

export type EvolutionCheckResult = {
	CanEvolve: boolean,
	Reason: string?,
	TargetSpeciesId: string?,
	NextStage: number?,
	RequiredLevel: number?,
	RequiresCatalyst: boolean,
}

export type BeastSpeciesDef = {
	Id: string,
	Name: string,
	Stage: number, -- 1..5 (evolves at Lv 20, 45, 80, 100)
	IsSpecial: boolean,
	Element: ElementType,
	BaseStats: StatBlock,
	StarterMoves: { string },
	Color: { number }, -- { R, G, B } 0..255
	SizeScale: number,
	Evolutions: { EvolutionRule },
}

export type BeastInstance = {
	Uid: string,
	SpeciesId: string,
	Nickname: string?,
	Stage: number, -- 1..5
	Level: number, -- 1..100
	Fullness: number, -- Feeding/XP progress toward Next Level!
	Stats: StatBlock,
	DietAffinity: { [ElementType]: number },
	Moves: { MoveInstance }, -- 1..4 slots
	Traits: { string }, -- Max 2
	Cosmetics: { string }, -- Applied via Fun Cosmetic Foods
	Favorite: boolean,
	OriginalOwnerId: number,
}

export type EggPoolEntry = {
	SpeciesId: string,
	Weight: number,
}

export type EggDef = {
	Id: string,
	Name: string,
	CostCoins: number,
	HatchSeconds: number,
	Color: { number },
	Description: string,
	Pool: { EggPoolEntry },
}

export type ActiveEggState = {
	EggId: string,
	ReadyAtTimestamp: number,
}

export type TreatmentDef = {
	Id: string,
	Name: string,
	CostCoins: number,
	BattlesDuration: number,
	Description: string,
	BonusHP: number,
	BonusATK: number,
	BonusDEF: number,
	BonusSPD: number,
	BonusCRIT: number,
}

export type ActiveTreatment = {
	TreatmentId: string,
	BattlesLeft: number,
}

export type ActiveStatus = {
	Type: StatusType,
	TurnsLeft: number,
	Stacks: number,
	ShieldAmount: number?,
}

export type BattleFighter = {
	Uid: string,
	SlotIndex: number, -- 1..3
	Side: "Player" | "Enemy",
	Name: string,
	SpeciesId: string,
	Stage: number,
	Level: number,
	Element: ElementType,
	MaxHP: number,
	HP: number,
	ATK: number,
	DEF: number,
	SPD: number,
	CRIT: number,
	HasActedThisTurn: boolean, -- Each living beast gets 1 move per team turn!
	Moves: { MoveInstance },
	Traits: { string },
	Cosmetics: { string },
	Statuses: { ActiveStatus },
	StunImmuneTurns: number,
}

export type BattleAction = {
	Type: "Move" | "EndTurn" | "Forfeit",
	ActorSlot: number?, -- Player beast slot 1..3
	MoveSlot: number?, -- Move slot 1..4
	TargetIndex: number?, -- Enemy beast slot 1..3
}

export type TurnEvent = {
	ActorSide: "Player" | "Enemy",
	ActorSlot: number?,
	TargetSlot: number?,
	Kind: "Move" | "StatusTick" | "StatusApplied" | "Heal" | "Shield" | "Stunned" | "KO" | "Info",
	Message: string,
	Damage: number?,
	IsCrit: boolean?,
	Effectiveness: number?,
	MoveName: string?,
}

export type BattleState = {
	BattleId: string,
	IsPvP: boolean?,
	BluePlayerName: string?,
	RedPlayerName: string?,
	TurnNumber: number,
	ActiveSide: "Player" | "Enemy",
	TeamEnergy: number, -- Shared energy per team turn (default 5)
	MaxTeamEnergy: number,
	TurnDurationSeconds: number, -- 30s default
	Finished: boolean,
	Winner: ("Player" | "Enemy")?,
	AutoEnabled: boolean,
	PlayerTeam: { BattleFighter },
	EnemyTeam: { BattleFighter },
}

export type TradeOffer = {
	BeastUids: { string },
	Foods: { [string]: number },
	Ready: boolean,
	Confirmed: boolean,
}

export type TradeBeastPreview = {
	Uid: string,
	SpeciesId: string,
	Name: string,
	Element: ElementType,
	Stage: number,
	Level: number,
	IsSpecial: boolean,
	Stats: StatBlock,
	MoveNames: { string },
}

export type TradeSessionView = {
	TradeId: string,
	Phase: "Negotiating" | "Countdown" | "ReadyToConfirm",
	CountdownSecondsLeft: number,
	MyName: string,
	PartnerName: string,
	MyOffer: TradeOffer,
	PartnerOffer: TradeOffer,
	MyPreviews: { TradeBeastPreview },
	PartnerPreviews: { TradeBeastPreview },
	RarityWarning: string?,
}

export type RaidBossDef = {
	Id: string,
	Name: string,
	SpeciesId: string,
	Element: ElementType,
	BaseHP: number,
	BaseATK: number,
	BaseDEF: number,
	BaseSPD: number,
	RewardCoins: number,
	RewardFullness: number,
	RewardPlayerXP: number,
	Description: string,
}

export type RaidPartyMember = {
	UserId: number,
	Name: string,
	BeastCount: number,
	Ready: boolean,
}

export type RaidPartyView = {
	PartyId: string,
	HostUserId: number,
	HostName: string,
	BossId: string,
	InProgress: boolean,
	Members: { RaidPartyMember },
	TotalBeasts: number,
	MaxPlayers: number,
}

export type RaidPlayerUnit = {
	OwnerUserId: number,
	OwnerName: string,
	SlotIndex: number, -- 1..15 global raid arena slot
	LocalSlot: number, -- 1..3 owner's slot
	Fighter: BattleFighter,
}

export type RaidBattleState = {
	RaidId: string,
	BossId: string,
	BossName: string,
	BossSpeciesId: string,
	BossElement: ElementType,
	BossMaxHP: number,
	BossHP: number,
	BossATK: number,
	BossDEF: number,
	BossEnraged: boolean,
	NextBossMoveName: string,
	NextBossIsAoE: boolean,
	TurnNumber: number,
	TurnSecondsLeft: number,
	Finished: boolean,
	Victory: boolean,
	Units: { RaidPlayerUnit },
	PlayerEnergies: { [number]: number }, -- per-player 5 shared energy
	PlayerEndedTurn: { [number]: boolean },
}

export type PvEZoneDef = {
	Id: string,
	Index: number,
	Name: string,
	ShortName: string,
	ThemeColor: { number },
	Description: string,
}

export type PvEStageDef = {
	Stage: number,
	ZoneId: string,
	ZoneIndex: number,
	StageInZone: number,
	IsBoss: boolean,
	EnemyLevel: number,
	Name: string,
	EnemySpeciesIds: { string }, -- Up to 3 enemies
	RewardCoins: number,
	RewardFullness: number,
	RewardPlayerXP: number,
	BonusBeastSpeciesId: string?, -- First-clear PvE beast reward!
	DropsCatalyst: boolean?, -- Boss stages drop Evolution Catalysts!
	CatalystCount: number?, -- Defaults to 1 when DropsCatalyst is true
}

export type PlayerProfile = {
	SchemaVersion: number,
	HasChosenStarter: boolean,
	PlayerLevel: number, -- Unlocks Trading at Player Level 50
	PlayerXP: number,
	Coins: number,
	EvolutionCatalysts: number, -- Required to evolve Special Beasts!
	PlaytimeSeconds: number,
	HighestPvEStage: number,
	PvEStageStars: { [string]: number }?, -- Keyed by tostring(stageIndex) -> 1..3 stars
	PvPRating: number,
	PvPWins: number?,
	PvPLosses: number?,
	RaidsCleared: number?,
	UnlockedPens: number, -- Starts 3, +2 via Coins (5), +4 via Robux (9 max)
	CoinPensBought: number, -- Max 2
	ActivePenUids: { [number]: string },
	BattlePartyUids: { string },
	Beasts: { [string]: BeastInstance },
	FoodInventory: { [string]: number },
	ActiveEgg: ActiveEggState?,
	ActiveTreatments: { ActiveTreatment },
	EventBeastPity: number, -- Guaranteed Special Beast at 20 Event Dispenser rolls
	PityCounters: {
		Rare: number, -- Guaranteed at 10
		Epic: number, -- Guaranteed at 50
		Mythic: number, -- Guaranteed at 500
	},
	FreeRolls: {
		Count: number,
		LastRegenTimestamp: number,
	},
	Beastiary: { [string]: boolean },
	Cookbook: { [string]: boolean },
	PlotTheme: string,
}

return {}
