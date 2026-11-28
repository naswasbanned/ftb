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

FoodsModule.NextRarity = {
	Common = "Uncommon" :: RarityType,
	Uncommon = "Rare" :: RarityType,
	Rare = "Epic" :: RarityType,
	Epic = "Legendary" :: RarityType,
	Legendary = "Mythic" :: RarityType,
} :: { [RarityType]: RarityType? }

FoodsModule.COOK_COMBINE_COUNT = 5

FoodsModule.RarityColors = {
	Common = { 185, 195, 205 },
	Uncommon = { 92, 206, 122 },
	Rare = { 76, 158, 255 },
	Epic = { 180, 96, 255 },
	Legendary = { 255, 184, 48 },
	Mythic = { 255, 74, 126 },
	Secret = { 64, 245, 232 },
}

-- v2.0 Scaling:
--   Common -> Rare: Pure 0.1 - 1.5 stat scaling + Fullness/XP + Diet Affinity (no moves)
--   Epic & Legendary: Higher stats (1.5 - 3.0) + Teach Moves / Risky Cursed trade-offs
--   Mythic & Secret: Major stats (2.5 - 3.0) + Ultimate Moves
--   Fun Cosmetic Foods: Dedicated fun foods that give cosmetic looks ("makes your beast look...")
FoodsModule.Catalog = {
	-- COMMON (Stats 0.2 - 0.6)
	crunchy_apple = {
		Id = "crunchy_apple",
		Name = "Crunchy Apple",
		Rarity = "Common",
		Description = "+0.5 HP, +0.2 DEF, +8 Fullness (+5 Nature).",
		Color = { 220, 68, 68 },
		FullnessGain = 8,
		SellPrice = 5,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 0.5, DEF = 0.2 },
			DietAffinity = { Nature = 5 },
		},
	},
	chili_nibble = {
		Id = "chili_nibble",
		Name = "Chili Nibble",
		Rarity = "Common",
		Description = "+0.4 ATK, +8 Fullness (+5 Pyro).",
		Color = { 240, 88, 42 },
		FullnessGain = 8,
		SellPrice = 5,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 0.4 },
			DietAffinity = { Pyro = 5 },
		},
	},
	mint_cube = {
		Id = "mint_cube",
		Name = "Mint Cube",
		Rarity = "Common",
		Description = "+0.4 DEF, +8 Fullness (+5 Frost).",
		Color = { 112, 224, 245 },
		FullnessGain = 8,
		SellPrice = 5,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { DEF = 0.4 },
			DietAffinity = { Frost = 5 },
		},
	},
	zesty_lemon = {
		Id = "zesty_lemon",
		Name = "Zesty Lemon",
		Rarity = "Common",
		Description = "+0.4 SPD, +8 Fullness (+5 Volt).",
		Color = { 252, 224, 62 },
		FullnessGain = 8,
		SellPrice = 5,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { SPD = 0.4 },
			DietAffinity = { Volt = 5 },
		},
	},
	sour_shroom = {
		Id = "sour_shroom",
		Name = "Sour Shroom",
		Rarity = "Common",
		Description = "+0.4 HP, +0.2 ATK, +8 Fullness (+5 Venom).",
		Color = { 138, 212, 66 },
		FullnessGain = 8,
		SellPrice = 5,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 0.4, ATK = 0.2 },
			DietAffinity = { Venom = 5 },
		},
	},

	-- UNCOMMON (Stats 0.6 - 1.0)
	shadow_plum = {
		Id = "shadow_plum",
		Name = "Shadow Plum",
		Rarity = "Uncommon",
		Description = "+0.7 ATK, +0.3 CRIT%, +14 Fullness (+10 Void).",
		Color = { 128, 66, 198 },
		FullnessGain = 14,
		SellPrice = 12,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 0.7, CRIT = 0.3 },
			DietAffinity = { Void = 10 },
		},
	},
	spicy_skewer = {
		Id = "spicy_skewer",
		Name = "Spicy Skewer",
		Rarity = "Uncommon",
		Description = "+0.8 ATK, +0.6 HP, +14 Fullness (+10 Pyro).",
		Color = { 235, 110, 48 },
		FullnessGain = 14,
		SellPrice = 12,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 0.8, HP = 0.6 },
			DietAffinity = { Pyro = 10 },
		},
	},
	-- Dedicated Fun Cosmetic Food (Uncommon)
	crimson_eye_drop = {
		Id = "crimson_eye_drop",
		Name = "Crimson Eye Candy",
		Rarity = "Uncommon",
		Description = "FUN LOOK: Makes your beast's eyes glow fierce crimson! (+0.3 ATK, +10 Fullness)",
		Color = { 235, 38, 68 },
		FullnessGain = 10,
		SellPrice = 15,
		IsCosmeticFunFood = true,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 0.3 },
			CosmeticLook = "CrimsonEyes",
		},
	},

	-- RARE (Pure stronger stats 1.0 - 1.5 + Fun Cosmetic foods — NO moves yet)
	glacier_berry = {
		Id = "glacier_berry",
		Name = "Glacier Berry",
		Rarity = "Rare",
		Description = "+1.5 HP, +1.2 DEF, +22 Fullness (+18 Frost).",
		Color = { 82, 192, 255 },
		FullnessGain = 22,
		SellPrice = 25,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 1.5, DEF = 1.2 },
			DietAffinity = { Frost = 18 },
		},
	},
	thunder_melon = {
		Id = "thunder_melon",
		Name = "Thunder Melon",
		Rarity = "Rare",
		Description = "+1.4 SPD, +1.0 ATK, +22 Fullness (+18 Volt).",
		Color = { 255, 224, 62 },
		FullnessGain = 22,
		SellPrice = 25,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { SPD = 1.4, ATK = 1.0 },
			DietAffinity = { Volt = 18 },
		},
	},
	spicy_halo_cookie = {
		Id = "spicy_halo_cookie",
		Name = "Blaze Collar Cookie",
		Rarity = "Rare",
		Description = "FUN LOOK: Gives your beast a fiery Flame Collar! (+1.0 HP, +18 Fullness)",
		Color = { 255, 102, 32 },
		FullnessGain = 18,
		SellPrice = 30,
		IsCosmeticFunFood = true,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 1.0 },
			DietAffinity = { Pyro = 12 },
			CosmeticLook = "FlameCollar",
		},
	},

	-- EPIC (Stronger stats 1.5 - 2.4 + TEACH MOVES / RISKY CURSED!)
	magma_pepper = {
		Id = "magma_pepper",
		Name = "Magma Pepper",
		Rarity = "Epic",
		Description = "Teaches [Inferno Belch] +2.0 ATK, +35 Fullness (+25 Pyro).",
		Color = { 255, 68, 28 },
		FullnessGain = 35,
		SellPrice = 55,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { ATK = 2.0 },
			DietAffinity = { Pyro = 25 },
			TeachMoveId = "inferno_belch",
		},
	},
	frost_popsicle = {
		Id = "frost_popsicle",
		Name = "Frost Popsicle",
		Rarity = "Epic",
		Description = "Teaches [Glacier Chomp] +2.0 DEF, +35 Fullness (+25 Frost).",
		Color = { 82, 192, 255 },
		FullnessGain = 35,
		SellPrice = 55,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { DEF = 2.0 },
			DietAffinity = { Frost = 25 },
			TeachMoveId = "glacier_chomp",
		},
	},
	chaos_chili = {
		Id = "chaos_chili",
		Name = "Chaos Chili",
		Rarity = "Epic",
		Description = "RISKY: +3.0 ATK, +2.0% CRIT, -1.5 DEF, +35 Fullness (+30 Pyro).",
		Color = { 212, 24, 52 },
		FullnessGain = 35,
		SellPrice = 60,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 3.0, DEF = -1.5, CRIT = 2.0 },
			DietAffinity = { Pyro = 30 },
		},
	},

	-- LEGENDARY (High stats 2.0 - 2.8 + Premium Moves / Upgrades / Fun Looks)
	iron_steak = {
		Id = "iron_steak",
		Name = "Iron Steak",
		Rarity = "Legendary",
		Description = "Teaches [Titan Guard] + [Iron Gut] trait (+2.8 HP, +2.2 DEF, +55 Fullness).",
		Color = { 172, 182, 196 },
		FullnessGain = 55,
		SellPrice = 120,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 2.8, DEF = 2.2 },
			DietAffinity = { Nature = 25 },
			TeachMoveId = "titan_guard",
			GrantTraitId = "iron_gut",
		},
	},
	volt_jelly = {
		Id = "volt_jelly",
		Name = "Volt Jelly",
		Rarity = "Legendary",
		Description = "Teaches [Volt Rush] +2.4 SPD, +2.0 ATK, +55 Fullness (+30 Volt).",
		Color = { 255, 232, 74 },
		FullnessGain = 55,
		SellPrice = 120,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { SPD = 2.4, ATK = 2.0 },
			DietAffinity = { Volt = 30 },
			TeachMoveId = "volt_rush",
		},
	},
	void_ring_candy = {
		Id = "void_ring_candy",
		Name = "Void Halo Tart",
		Rarity = "Legendary",
		Description = "FUN LOOK: Gives your beast a glowing Void Ring! (+2.2 All Stats, +50 Fullness)",
		Color = { 164, 72, 255 },
		FullnessGain = 50,
		SellPrice = 130,
		IsCosmeticFunFood = true,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 2.2, ATK = 2.2, DEF = 2.2, SPD = 2.2 },
			DietAffinity = { Void = 30 },
			CosmeticLook = "VoidRing",
		},
	},

	-- MYTHIC (Guaranteed in 500 rolls! Teaches ULTIMATE Moves + 2.8-3.0 stats)
	void_donut = {
		Id = "void_donut",
		Name = "Void Donut",
		Rarity = "Mythic",
		Description = "ULTIMATE: Teaches [Abyss Devour] +3.0 ATK, +3.0 HP, +90 Fullness (+45 Void).",
		Color = { 154, 68, 255 },
		FullnessGain = 90,
		SellPrice = 300,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { ATK = 3.0, HP = 3.0 },
			DietAffinity = { Void = 45 },
			TeachMoveId = "abyss_devour",
		},
	},
	supernova_chili = {
		Id = "supernova_chili",
		Name = "Supernova Chili",
		Rarity = "Mythic",
		Description = "ULTIMATE: Teaches [Supernova Roar] +3.0 ATK, +2.5 SPD, +90 Fullness (+45 Pyro).",
		Color = { 255, 58, 126 },
		FullnessGain = 90,
		SellPrice = 300,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { ATK = 3.0, SPD = 2.5 },
			DietAffinity = { Pyro = 45 },
			TeachMoveId = "supernova_roar",
		},
	},

	-- SECRET (Ultra-rare Ultimate + Fun Cosmic Crown!)
	cosmic_truffle = {
		Id = "cosmic_truffle",
		Name = "Cosmic Truffle",
		Rarity = "Secret",
		Description = "SECRET ULTIMATE: Teaches [Tempest Cataclysm] +3.0 All Stats + Cosmic Crown!",
		Color = { 56, 245, 232 },
		FullnessGain = 140,
		SellPrice = 750,
		IsCosmeticFunFood = true,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 3.0, ATK = 3.0, DEF = 3.0, SPD = 3.0, CRIT = 2.0 },
			DietAffinity = { Void = 60 },
			TeachMoveId = "tempest_cataclysm",
			CosmeticLook = "CosmicCrown",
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
	"crimson_eye_drop",
	"glacier_berry",
	"thunder_melon",
	"spicy_halo_cookie",
	"magma_pepper",
	"frost_popsicle",
	"chaos_chili",
	"iron_steak",
	"volt_jelly",
	"void_ring_candy",
	"void_donut",
	"supernova_chili",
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
