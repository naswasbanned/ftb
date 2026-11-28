--!strict

local Types = require("../Types")
type EggDef = Types.EggDef
type TreatmentDef = Types.TreatmentDef
type EggPoolEntry = Types.EggPoolEntry

local ShopCatalog = {}

-- Pen Expansion (Start with 3 Pens; Pens 4 & 5 via Coins; Pens 6-9 reserved for Robux Shop)
ShopCatalog.COIN_PEN_PRICES = {
	[1] = 300, -- Unlocks Pen #4
	[2] = 600, -- Unlocks Pen #5
}
ShopCatalog.MAX_COIN_PENS = 2

-- Biome Eggs (Hatched in 3D on the player's EggHatchPad!)
ShopCatalog.Eggs = {
	meadow_egg = {
		Id = "meadow_egg",
		Name = "Meadow Egg",
		CostCoins = 120,
		HatchSeconds = 15,
		Color = { 104, 212, 118 },
		Description = "Hatches Starter & Meadow beasts (rare Ember Drake chance!).",
		Pool = {
			{ SpeciesId = "pebble_pup", Weight = 28 },
			{ SpeciesId = "spark_kit", Weight = 26 },
			{ SpeciesId = "slime_grub", Weight = 26 },
			{ SpeciesId = "wild_sprout", Weight = 14 },
			{ SpeciesId = "ember_drake", Weight = 6 },
		},
	},
	elemental_egg = {
		Id = "elemental_egg",
		Name = "Elemental Egg",
		CostCoins = 280,
		HatchSeconds = 30,
		Color = { 76, 178, 255 },
		Description = "High chance for Ember Drake, Glacier Stag & Volt Phoenix!",
		Pool = {
			{ SpeciesId = "wild_ember", Weight = 28 },
			{ SpeciesId = "wild_glacier", Weight = 24 },
			{ SpeciesId = "ember_drake", Weight = 18 },
			{ SpeciesId = "glacier_stag", Weight = 16 },
			{ SpeciesId = "volt_phoenix", Weight = 14 },
		},
	},
	abyssal_egg = {
		Id = "abyssal_egg",
		Name = "Abyssal Special Egg",
		CostCoins = 550,
		HatchSeconds = 45,
		Color = { 172, 82, 255 },
		Description = "100% Special Beast Egg (all 5 Special Beasts!).",
		Pool = {
			{ SpeciesId = "ember_drake", Weight = 24 },
			{ SpeciesId = "glacier_stag", Weight = 24 },
			{ SpeciesId = "volt_phoenix", Weight = 20 },
			{ SpeciesId = "venom_hydra", Weight = 18 },
			{ SpeciesId = "void_leviathan", Weight = 14 },
		},
	},
} :: { [string]: EggDef }

ShopCatalog.EggOrder = { "meadow_egg", "elemental_egg", "abyssal_egg" }

-- Special Beast Treatments (Temporary pre-battle boosts that run out after X battles!)
ShopCatalog.Treatments = {
	fury_tonic = {
		Id = "fury_tonic",
		Name = "Fury Tonic",
		CostCoins = 60,
		BattlesDuration = 3,
		Description = "+10 ATK to your whole squad for 3 battles.",
		BonusHP = 0,
		BonusATK = 10,
		BonusDEF = 0,
		BonusSPD = 0,
		BonusCRIT = 0,
	},
	iron_salve = {
		Id = "iron_salve",
		Name = "Iron Salve",
		CostCoins = 60,
		BattlesDuration = 3,
		Description = "+25 HP & +10 DEF to your squad for 3 battles.",
		BonusHP = 25,
		BonusATK = 0,
		BonusDEF = 10,
		BonusSPD = 0,
		BonusCRIT = 0,
	},
	swift_elixir = {
		Id = "swift_elixir",
		Name = "Swift Elixir",
		CostCoins = 75,
		BattlesDuration = 3,
		Description = "+8 SPD & +10% CRIT to your squad for 3 battles.",
		BonusHP = 0,
		BonusATK = 0,
		BonusDEF = 0,
		BonusSPD = 8,
		BonusCRIT = 10,
	},
	apex_feast = {
		Id = "apex_feast",
		Name = "Apex Pre-Battle Feast",
		CostCoins = 150,
		BattlesDuration = 3,
		Description = "+30 HP, +12 ATK & +10 DEF to your squad for 3 battles!",
		BonusHP = 30,
		BonusATK = 12,
		BonusDEF = 10,
		BonusSPD = 0,
		BonusCRIT = 0,
	},
} :: { [string]: TreatmentDef }

ShopCatalog.TreatmentOrder = { "fury_tonic", "iron_salve", "swift_elixir", "apex_feast" }

-- Event / Meta Beast RNG Dispenser (Hub violet shrine!)
ShopCatalog.EVENT_BEAST_ROLL_COST = 200
ShopCatalog.EVENT_BEAST_PITY_LIMIT = 20 -- Guaranteed Special Beast every 20 rolls!
ShopCatalog.EventBeastPool = {
	{ SpeciesId = "pebble_pup", Weight = 20 },
	{ SpeciesId = "spark_kit", Weight = 20 },
	{ SpeciesId = "slime_grub", Weight = 20 },
	{ SpeciesId = "ember_drake", Weight = 10 },
	{ SpeciesId = "glacier_stag", Weight = 10 },
	{ SpeciesId = "volt_phoenix", Weight = 8 },
	{ SpeciesId = "venom_hydra", Weight = 7 },
	{ SpeciesId = "void_leviathan", Weight = 5 },
} :: { EggPoolEntry }

ShopCatalog.EventSpecialPool = {
	{ SpeciesId = "ember_drake", Weight = 25 },
	{ SpeciesId = "glacier_stag", Weight = 25 },
	{ SpeciesId = "volt_phoenix", Weight = 20 },
	{ SpeciesId = "venom_hydra", Weight = 18 },
	{ SpeciesId = "void_leviathan", Weight = 12 },
} :: { EggPoolEntry }

function ShopCatalog.ComputeTreatmentTotals(activeList: { Types.ActiveTreatment }?): {
	HP: number,
	ATK: number,
	DEF: number,
	SPD: number,
	CRIT: number,
}
	local totals = { HP = 0, ATK = 0, DEF = 0, SPD = 0, CRIT = 0 }
	if not activeList then
		return totals
	end
	for _, entry in activeList do
		if entry.BattlesLeft > 0 then
			local def = ShopCatalog.Treatments[entry.TreatmentId]
			if def then
				totals.HP += def.BonusHP
				totals.ATK += def.BonusATK
				totals.DEF += def.BonusDEF
				totals.SPD += def.BonusSPD
				totals.CRIT += def.BonusCRIT
			end
		end
	end
	return totals
end

return ShopCatalog
