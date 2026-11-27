--!strict

local Types = require("../Types")
type FoodDef = Types.FoodDef
type RarityType = Types.RarityType

local FoodsModule = {}

FoodsModule.RarityWeights = {
	{ Rarity = "Common" :: RarityType, Weight = 55.0 },
	{ Rarity = "Uncommon" :: RarityType, Weight = 25.0 },
	{ Rarity = "Rare" :: RarityType, Weight = 12.0 },
	{ Rarity = "Epic" :: RarityType, Weight = 5.5 },
	{ Rarity = "Legendary" :: RarityType, Weight = 2.0 },
	{ Rarity = "Mythic" :: RarityType, Weight = 0.45 },
	{ Rarity = "Secret" :: RarityType, Weight = 0.05 },
}

FoodsModule.RarityOrder = {
	Common = 1,
	Uncommon = 2,
	Rare = 3,
	Epic = 4,
	Legendary = 5,
	Mythic = 6,
	Secret = 7,
}

FoodsModule.RarityColors = {
	Common = { 185, 195, 205 },
	Uncommon = { 92, 206, 122 },
	Rare = { 76, 158, 255 },
	Epic = { 180, 96, 255 },
	Legendary = { 255, 184, 48 },
	Mythic = { 255, 74, 126 },
	Secret = { 64, 245, 232 },
}

FoodsModule.Catalog = {
	crunchy_apple = {
		Id = "crunchy_apple",
		Name = "Crunchy Apple",
		Rarity = "Common",
		Description = "+8 HP, +2 DEF, +12 XP, +10 Nature.",
		Color = { 220, 68, 68 },
		FullnessCost = 1,
		XPGain = 12,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 8, DEF = 2 },
			DietAffinity = { Nature = 10 },
		},
	},
	chili_nibble = {
		Id = "chili_nibble",
		Name = "Chili Nibble",
		Rarity = "Common",
		Description = "+4 ATK, +12 XP, +10 Pyro.",
		Color = { 240, 88, 42 },
		FullnessCost = 1,
		XPGain = 12,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 4 },
			DietAffinity = { Pyro = 10 },
		},
	},
	mint_cube = {
		Id = "mint_cube",
		Name = "Mint Cube",
		Rarity = "Common",
		Description = "+4 DEF, +12 XP, +10 Frost.",
		Color = { 112, 224, 245 },
		FullnessCost = 1,
		XPGain = 12,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { DEF = 4 },
			DietAffinity = { Frost = 10 },
		},
	},
	zesty_lemon = {
		Id = "zesty_lemon",
		Name = "Zesty Lemon",
		Rarity = "Common",
		Description = "+4 SPD, +12 XP, +10 Volt.",
		Color = { 252, 224, 62 },
		FullnessCost = 1,
		XPGain = 12,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { SPD = 4 },
			DietAffinity = { Volt = 10 },
		},
	},
	sour_shroom = {
		Id = "sour_shroom",
		Name = "Sour Shroom",
		Rarity = "Common",
		Description = "+6 HP, +2 ATK, +12 XP, +10 Venom.",
		Color = { 138, 212, 66 },
		FullnessCost = 1,
		XPGain = 12,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 6, ATK = 2 },
			DietAffinity = { Venom = 10 },
		},
	},
	shadow_plum = {
		Id = "shadow_plum",
		Name = "Shadow Plum",
		Rarity = "Uncommon",
		Description = "+5 ATK, +2% CRIT, +20 XP, +15 Void.",
		Color = { 128, 66, 198 },
		FullnessCost = 1,
		XPGain = 20,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 5, CRIT = 2 },
			DietAffinity = { Void = 15 },
		},
	},
	spicy_skewer = {
		Id = "spicy_skewer",
		Name = "Spicy Skewer",
		Rarity = "Uncommon",
		Description = "+7 ATK, +4 HP, +20 XP, +15 Pyro.",
		Color = { 235, 110, 48 },
		FullnessCost = 1,
		XPGain = 20,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 7, HP = 4 },
			DietAffinity = { Pyro = 15 },
		},
	},
	magma_pepper = {
		Id = "magma_pepper",
		Name = "Magma Pepper",
		Rarity = "Rare",
		Description = "Teaches [Inferno Belch] +6 ATK, +30 XP, +25 Pyro.",
		Color = { 255, 68, 28 },
		FullnessCost = 2,
		XPGain = 30,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { ATK = 6 },
			DietAffinity = { Pyro = 25 },
			TeachMoveId = "inferno_belch",
			VisualMutation = "FlameCollar",
		},
	},
	frost_popsicle = {
		Id = "frost_popsicle",
		Name = "Frost Popsicle",
		Rarity = "Rare",
		Description = "Teaches [Glacier Chomp] +6 DEF, +30 XP, +25 Frost.",
		Color = { 82, 192, 255 },
		FullnessCost = 2,
		XPGain = 30,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { DEF = 6 },
			DietAffinity = { Frost = 25 },
			TeachMoveId = "glacier_chomp",
			VisualMutation = "IceSpikes",
		},
	},
	volt_jelly = {
		Id = "volt_jelly",
		Name = "Volt Jelly",
		Rarity = "Rare",
		Description = "Mutates attack -> Volt + 25% Shock (+30 XP).",
		Color = { 255, 232, 74 },
		FullnessCost = 2,
		XPGain = 30,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { SPD = 5 },
			DietAffinity = { Volt = 25 },
			MutateElement = "Volt",
			MutateStatus = "Shock",
			MutateStatusChance = 0.25,
			VisualMutation = "StaticAura",
		},
	},
	venom_truffle = {
		Id = "venom_truffle",
		Name = "Venom Truffle",
		Rarity = "Rare",
		Description = "Mutates attack -> +35% Poison (+30 XP).",
		Color = { 126, 224, 72 },
		FullnessCost = 2,
		XPGain = 30,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 10 },
			DietAffinity = { Venom = 25 },
			MutateStatus = "Poison",
			MutateStatusChance = 0.35,
			VisualMutation = "ToxicDrip",
		},
	},
	iron_steak = {
		Id = "iron_steak",
		Name = "Iron Steak",
		Rarity = "Epic",
		Description = "Teaches [Titan Guard] + [Iron Gut] trait (+45 XP).",
		Color = { 172, 182, 196 },
		FullnessCost = 2,
		XPGain = 45,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 18, DEF = 8 },
			DietAffinity = { Nature = 15 },
			TeachMoveId = "titan_guard",
			GrantTraitId = "iron_gut",
			VisualMutation = "MetallicSheen",
		},
	},
	golden_honey = {
		Id = "golden_honey",
		Name = "Golden Honey",
		Rarity = "Epic",
		Description = "Upgrades chosen attack +1 Tier (max T3) +45 XP.",
		Color = { 255, 202, 54 },
		FullnessCost = 2,
		XPGain = 45,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 12, SPD = 4 },
			DietAffinity = { Nature = 15 },
			UpgradeMoveTier = 1,
			VisualMutation = "GoldenSparkle",
		},
	},
	chaos_chili = {
		Id = "chaos_chili",
		Name = "Chaos Chili",
		Rarity = "Epic",
		Description = "CURSED: +18 ATK, +10% CRIT, -8 DEF, +45 XP.",
		Color = { 212, 24, 52 },
		FullnessCost = 2,
		XPGain = 45,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 18, DEF = -8, CRIT = 10 },
			DietAffinity = { Pyro = 30 },
			VisualMutation = "CrimsonEyes",
		},
	},
	void_donut = {
		Id = "void_donut",
		Name = "Void Donut",
		Rarity = "Legendary",
		Description = "Teaches Ultimate [Abyss Devour] +15 ATK, +70 XP.",
		Color = { 154, 68, 255 },
		FullnessCost = 3,
		XPGain = 70,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { ATK = 15, HP = 15 },
			DietAffinity = { Void = 40 },
			TeachMoveId = "abyss_devour",
			VisualMutation = "VoidRing",
		},
	},
	glitch_berry = {
		Id = "glitch_berry",
		Name = "Glitch Berry",
		Rarity = "Mythic",
		Description = "Teaches [Volt Rush] + +15 All Stats + 100 XP.",
		Color = { 255, 58, 138 },
		FullnessCost = 3,
		XPGain = 100,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 20, ATK = 15, DEF = 15, SPD = 15, CRIT = 5 },
			DietAffinity = { Void = 35 },
			TeachMoveId = "volt_rush",
			VisualMutation = "GlitchAura",
		},
	},
	cosmic_truffle = {
		Id = "cosmic_truffle",
		Name = "Cosmic Truffle",
		Rarity = "Secret",
		Description = "SECRET: Teaches [Abyss Devour] + +30 All Stats + 150 XP.",
		Color = { 56, 245, 232 },
		FullnessCost = 3,
		XPGain = 150,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 40, ATK = 25, DEF = 25, SPD = 20, CRIT = 10 },
			DietAffinity = { Void = 60 },
			TeachMoveId = "abyss_devour",
			VisualMutation = "CosmicCrown",
		},
	},
} :: { [string]: FoodDef }

FoodsModule.OrderedIds = {
	"crunchy_apple",
	"chili_nibble",
	"mint_cube",
	"zesty_lemon",
	"sour_shroom",
	"shadow_plum",
	"spicy_skewer",
	"magma_pepper",
	"frost_popsicle",
	"volt_jelly",
	"venom_truffle",
	"iron_steak",
	"golden_honey",
	"chaos_chili",
	"void_donut",
	"glitch_berry",
	"cosmic_truffle",
}

function FoodsModule.GetByRarity(rarity: RarityType): { FoodDef }
	local list: { FoodDef } = {}
	for _, food in FoodsModule.Catalog do
		if food.Rarity == rarity then
			table.insert(list, food)
		end
	end
	return list
end

return FoodsModule
