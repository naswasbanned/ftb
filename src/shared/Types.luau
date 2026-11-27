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
	EnergyCost: number,
	EnergyGain: number,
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
	VisualMutation: string?,
	RerollRandomUnlockedMoveRarity: RarityType?,
}

export type FoodDef = {
	Id: string,
	Name: string,
	Rarity: RarityType,
	Description: string,
	Color: { number }, -- { R, G, B } 0..255
	FullnessCost: number,
	XPGain: number,
	NeedsMoveSlot: boolean,
	Effect: FoodEffect,
}

export type EvolutionRule = {
	TargetSpeciesId: string,
	RequiredElement: ElementType,
	MinAffinity: number,
	MinLevel: number,
}

export type BeastSpeciesDef = {
	Id: string,
	Name: string,
	Stage: number,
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
	Stage: number,
	Level: number,
	XP: number,
	Stats: StatBlock,
	DietAffinity: { [ElementType]: number },
	Moves: { MoveInstance }, -- 1..4 slots
	Traits: { string }, -- Max 2
	Mutations: { string },
	Fullness: number,
	MaxFullness: number,
	Favorite: boolean,
	OriginalOwnerId: number,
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
	Level: number,
	Element: ElementType,
	MaxHP: number,
	HP: number,
	ATK: number,
	DEF: number,
	SPD: number,
	CRIT: number,
	Energy: number,
	MaxEnergy: number,
	Moves: { MoveInstance },
	Traits: { string },
	Mutations: { string },
	Statuses: { ActiveStatus },
	StunImmuneTurns: number,
}

export type TurnOrderEntry = {
	Side: "Player" | "Enemy",
	SlotIndex: number,
}

export type BattleAction = {
	Type: "Move" | "Forfeit",
	Slot: number?, -- Move slot 1..4
	TargetIndex: number?, -- Enemy team slot 1..3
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
	Round: number,
	Finished: boolean,
	Winner: ("Player" | "Enemy")?,
	AutoEnabled: boolean,
	PlayerTeam: { BattleFighter },
	EnemyTeam: { BattleFighter },
	TurnQueue: { TurnOrderEntry },
	QueueCursor: number,
	ActiveActor: TurnOrderEntry?,
}

export type PvEStageDef = {
	Stage: number,
	Name: string,
	EnemySpeciesIds: { string }, -- 3 enemies for 3v3
	RewardCoins: number,
	RewardXP: number,
}

export type PlayerProfile = {
	SchemaVersion: number,
	Coins: number,
	PlaytimeSeconds: number,
	HighestPvEStage: number,
	PvPRating: number,
	UnlockedPens: number,
	ActivePenUids: { [number]: string },
	BattlePartyUids: { string },
	Beasts: { [string]: BeastInstance },
	FoodInventory: { [string]: number },
	PityCounters: {
		Rare: number,
		Epic: number,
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
