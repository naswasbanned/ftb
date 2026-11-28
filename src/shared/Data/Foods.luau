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

-- v2.6 Expanded 49-Dish Medieval Mystery Food Catalog:
--   Common -> Rare: Pure 0.2 - 1.6 stat scaling + Fullness/XP + Diet Affinity + Fun Cosmetics (no moves)
--   Epic & Legendary: Stronger stats (1.6 - 2.9) + Teach Moves, Element Shift Prisms, Move Tier Ups, Risky Cursed dishes
--   Mythic & Secret: Major stats (2.8 - 3.0) + Ultimate Moves across all 6 Elements!
FoodsModule.Catalog = {
	-- =====================================================================
	-- COMMON (10 Dishes — Stats 0.2 - 0.6, +8 to +10 Fullness)
	-- =====================================================================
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
	honey_turnip = {
		Id = "honey_turnip",
		Name = "Honey Turnip",
		Rarity = "Common",
		Description = "+0.6 HP, +0.2 SPD, +9 Fullness (+6 Nature).",
		Color = { 244, 198, 92 },
		FullnessGain = 9,
		SellPrice = 6,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 0.6, SPD = 0.2 },
			DietAffinity = { Nature = 6 },
		},
	},
	frost_radish = {
		Id = "frost_radish",
		Name = "Frost Radish",
		Rarity = "Common",
		Description = "+0.4 HP, +0.3 DEF, +9 Fullness (+6 Frost).",
		Color = { 142, 214, 248 },
		FullnessGain = 9,
		SellPrice = 6,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 0.4, DEF = 0.3 },
			DietAffinity = { Frost = 6 },
		},
	},
	volt_acorn = {
		Id = "volt_acorn",
		Name = "Spark Acorn",
		Rarity = "Common",
		Description = "+0.3 ATK, +0.3 SPD, +9 Fullness (+6 Volt).",
		Color = { 235, 198, 52 },
		FullnessGain = 9,
		SellPrice = 6,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 0.3, SPD = 0.3 },
			DietAffinity = { Volt = 6 },
		},
	},
	bog_moss_bun = {
		Id = "bog_moss_bun",
		Name = "Bog Moss Bun",
		Rarity = "Common",
		Description = "+0.5 HP, +0.3 DEF, +9 Fullness (+6 Venom).",
		Color = { 116, 178, 86 },
		FullnessGain = 9,
		SellPrice = 6,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 0.5, DEF = 0.3 },
			DietAffinity = { Venom = 6 },
		},
	},
	dusk_berry = {
		Id = "dusk_berry",
		Name = "Dusk Berry",
		Rarity = "Common",
		Description = "+0.3 ATK, +0.2% CRIT, +10 Fullness (+6 Void).",
		Color = { 124, 78, 176 },
		FullnessGain = 10,
		SellPrice = 6,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 0.3, CRIT = 0.2 },
			DietAffinity = { Void = 6 },
		},
	},

	-- =====================================================================
	-- UNCOMMON (10 Dishes — Stats 0.6 - 1.0, +10 to +16 Fullness)
	-- =====================================================================
	shadow_plum = {
		Id = "shadow_plum",
		Name = "Shadow Plum",
		Rarity = "Uncommon",
		Description = "+0.7 ATK, +0.3% CRIT, +14 Fullness (+10 Void).",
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
	oak_rib_roast = {
		Id = "oak_rib_roast",
		Name = "Oak Rib Roast",
		Rarity = "Uncommon",
		Description = "+0.9 HP, +0.6 DEF, +15 Fullness (+11 Nature).",
		Color = { 168, 102, 54 },
		FullnessGain = 15,
		SellPrice = 13,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 0.9, DEF = 0.6 },
			DietAffinity = { Nature = 11 },
		},
	},
	frost_pretzel = {
		Id = "frost_pretzel",
		Name = "Glaze Frost Pretzel",
		Rarity = "Uncommon",
		Description = "+0.9 DEF, +0.5 HP, +15 Fullness (+11 Frost).",
		Color = { 126, 208, 250 },
		FullnessGain = 15,
		SellPrice = 13,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { DEF = 0.9, HP = 0.5 },
			DietAffinity = { Frost = 11 },
		},
	},
	spark_taffy = {
		Id = "spark_taffy",
		Name = "Spark Taffy",
		Rarity = "Uncommon",
		Description = "+0.9 SPD, +0.5 ATK, +15 Fullness (+11 Volt).",
		Color = { 255, 226, 76 },
		FullnessGain = 15,
		SellPrice = 13,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { SPD = 0.9, ATK = 0.5 },
			DietAffinity = { Volt = 11 },
		},
	},
	swamp_jerky = {
		Id = "swamp_jerky",
		Name = "Swamp Jerky",
		Rarity = "Uncommon",
		Description = "+0.8 HP, +0.7 ATK, +15 Fullness (+11 Venom).",
		Color = { 112, 184, 72 },
		FullnessGain = 15,
		SellPrice = 13,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 0.8, ATK = 0.7 },
			DietAffinity = { Venom = 11 },
		},
	},
	meadow_pie = {
		Id = "meadow_pie",
		Name = "Meadow Berry Pie",
		Rarity = "Uncommon",
		Description = "+1.0 HP, +0.4 DEF, +16 Fullness (+12 Nature).",
		Color = { 104, 192, 96 },
		FullnessGain = 16,
		SellPrice = 14,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 1.0, DEF = 0.4 },
			DietAffinity = { Nature = 12 },
		},
	},
	ember_biscuit = {
		Id = "ember_biscuit",
		Name = "Ember Hearth Biscuit",
		Rarity = "Uncommon",
		Description = "+0.9 ATK, +0.4 SPD, +15 Fullness (+11 Pyro).",
		Color = { 242, 108, 48 },
		FullnessGain = 15,
		SellPrice = 13,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 0.9, SPD = 0.4 },
			DietAffinity = { Pyro = 11 },
		},
	},
	frost_spike_mint = {
		Id = "frost_spike_mint",
		Name = "Icicle Spike Mint",
		Rarity = "Uncommon",
		Description = "FUN LOOK: Sprouts crystalline Ice Spikes on your beast's back! (+0.6 DEF, +12 Fullness)",
		Color = { 118, 226, 255 },
		FullnessGain = 12,
		SellPrice = 16,
		IsCosmeticFunFood = true,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { DEF = 0.6 },
			DietAffinity = { Frost = 10 },
			CosmeticLook = "IceSpikes",
		},
	},

	-- =====================================================================
	-- RARE (9 Dishes — Pure Strong Stats 1.0 - 1.6 + Fun Cosmetics — NO moves)
	-- =====================================================================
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
	volcanic_sausage = {
		Id = "volcanic_sausage",
		Name = "Volcanic Bratwurst",
		Rarity = "Rare",
		Description = "+1.5 ATK, +1.1 HP, +24 Fullness (+19 Pyro).",
		Color = { 232, 76, 38 },
		FullnessGain = 24,
		SellPrice = 26,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 1.5, HP = 1.1 },
			DietAffinity = { Pyro = 19 },
		},
	},
	venom_truffle = {
		Id = "venom_truffle",
		Name = "Mire Venom Truffle",
		Rarity = "Rare",
		Description = "+1.4 HP, +1.3 DEF, +24 Fullness (+19 Venom).",
		Color = { 116, 214, 72 },
		FullnessGain = 24,
		SellPrice = 26,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 1.4, DEF = 1.3 },
			DietAffinity = { Venom = 19 },
		},
	},
	ancient_acorn_tart = {
		Id = "ancient_acorn_tart",
		Name = "Ancient Acorn Tart",
		Rarity = "Rare",
		Description = "+1.6 HP, +1.2 DEF, +25 Fullness (+20 Nature).",
		Color = { 82, 178, 92 },
		FullnessGain = 25,
		SellPrice = 26,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 1.6, DEF = 1.2 },
			DietAffinity = { Nature = 20 },
		},
	},
	abyssal_fig = {
		Id = "abyssal_fig",
		Name = "Abyssal Night Fig",
		Rarity = "Rare",
		Description = "+1.4 ATK, +1.0% CRIT, +24 Fullness (+19 Void).",
		Color = { 148, 72, 232 },
		FullnessGain = 24,
		SellPrice = 28,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 1.4, CRIT = 1.0 },
			DietAffinity = { Void = 19 },
		},
	},
	static_fizz_candy = {
		Id = "static_fizz_candy",
		Name = "Static Fizz Drop",
		Rarity = "Rare",
		Description = "FUN LOOK: Surrounds your beast in crackling Static Aura! (+1.2 SPD, +20 Fullness)",
		Color = { 255, 236, 92 },
		FullnessGain = 20,
		SellPrice = 30,
		IsCosmeticFunFood = true,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { SPD = 1.2 },
			DietAffinity = { Volt = 14 },
			CosmeticLook = "StaticAura",
		},
	},
	golden_honey_drop = {
		Id = "golden_honey_drop",
		Name = "Royal Honey Glaze",
		Rarity = "Rare",
		Description = "FUN LOOK: Crowns your beast with Golden Sparkles! (+1.2 HP, +0.8 ATK, +22 Fullness)",
		Color = { 255, 206, 56 },
		FullnessGain = 22,
		SellPrice = 32,
		IsCosmeticFunFood = true,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { HP = 1.2, ATK = 0.8 },
			DietAffinity = { Nature = 14 },
			CosmeticLook = "GoldenSparkle",
		},
	},

	-- =====================================================================
	-- EPIC (8 Dishes — Stats 1.6 - 2.6 + Teach Moves / Element Shifts / Cursed!)
	-- =====================================================================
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
		Description = "RISKY CURSED: +3.0 ATK, +2.0% CRIT, -1.5 DEF, +35 Fullness (+30 Pyro).",
		Color = { 212, 24, 52 },
		FullnessGain = 35,
		SellPrice = 60,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 3.0, DEF = -1.5, CRIT = 2.0 },
			DietAffinity = { Pyro = 30 },
		},
	},
	thorn_briar_stew = {
		Id = "thorn_briar_stew",
		Name = "Briar Thorn Stew",
		Rarity = "Epic",
		Description = "Teaches [Thorn Whip] (Lifesteal!) +2.2 HP, +1.5 DEF, +36 Fullness (+25 Nature).",
		Color = { 66, 178, 84 },
		FullnessGain = 36,
		SellPrice = 58,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 2.2, DEF = 1.5 },
			DietAffinity = { Nature = 25 },
			TeachMoveId = "thorn_whip",
		},
	},
	void_shard_tart = {
		Id = "void_shard_tart",
		Name = "Void Shard Tart",
		Rarity = "Epic",
		Description = "Teaches [Void Spike] +2.0 ATK, +1.2% CRIT, +36 Fullness (+25 Void).",
		Color = { 154, 74, 245 },
		FullnessGain = 36,
		SellPrice = 58,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { ATK = 2.0, CRIT = 1.2 },
			DietAffinity = { Void = 25 },
			TeachMoveId = "void_spike",
		},
	},
	cursed_venom_brew = {
		Id = "cursed_venom_brew",
		Name = "Cursed Venom Brew",
		Rarity = "Epic",
		Description = "RISKY CURSED: +2.8 ATK, +2.4 SPD, -2.0 HP, +38 Fullness (+30 Venom).",
		Color = { 108, 228, 52 },
		FullnessGain = 38,
		SellPrice = 62,
		NeedsMoveSlot = false,
		Effect = {
			StatDeltas = { ATK = 2.8, SPD = 2.4, HP = -2.0 },
			DietAffinity = { Venom = 30 },
		},
	},
	pyro_prism_pepper = {
		Id = "pyro_prism_pepper",
		Name = "Pyro Shift Spice",
		Rarity = "Epic",
		Description = "ELEMENT SHIFT: Converts selected move slot to [Pyro]! +1.8 ATK, +34 Fullness.",
		Color = { 255, 96, 36 },
		FullnessGain = 34,
		SellPrice = 65,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { ATK = 1.8 },
			DietAffinity = { Pyro = 28 },
			MutateElement = "Pyro",
		},
	},
	frost_prism_gelato = {
		Id = "frost_prism_gelato",
		Name = "Frost Shift Gelato",
		Rarity = "Epic",
		Description = "ELEMENT SHIFT: Converts selected move slot to [Frost]! +1.8 DEF, +34 Fullness.",
		Color = { 96, 212, 255 },
		FullnessGain = 34,
		SellPrice = 65,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { DEF = 1.8 },
			DietAffinity = { Frost = 28 },
			MutateElement = "Frost",
		},
	},

	-- =====================================================================
	-- LEGENDARY (6 Dishes — Stats 2.0 - 2.9 + Premium Moves / Element Shifts + Tier Up!)
	-- =====================================================================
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
	venom_fang_curry = {
		Id = "venom_fang_curry",
		Name = "Hydra Fang Curry",
		Rarity = "Legendary",
		Description = "Teaches [Venom Burst] + [Toxic Skin] trait (+2.6 HP, +2.2 ATK, +55 Fullness).",
		Color = { 112, 234, 72 },
		FullnessGain = 55,
		SellPrice = 125,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 2.6, ATK = 2.2 },
			DietAffinity = { Venom = 32 },
			TeachMoveId = "venom_burst",
			GrantTraitId = "toxic_skin",
		},
	},
	volt_prism_elixir = {
		Id = "volt_prism_elixir",
		Name = "Storm Prism Elixir",
		Rarity = "Legendary",
		Description = "ELEMENT SHIFT + TIER UP: Converts move to [Volt] & upgrades Tier +1! (+2.4 SPD, +55 Fullness)",
		Color = { 255, 240, 88 },
		FullnessGain = 55,
		SellPrice = 135,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { SPD = 2.4, ATK = 1.8 },
			DietAffinity = { Volt = 34 },
			MutateElement = "Volt",
			UpgradeMoveTier = 1,
		},
	},
	void_prism_ambrosia = {
		Id = "void_prism_ambrosia",
		Name = "Eclipse Prism Ambrosia",
		Rarity = "Legendary",
		Description = "ELEMENT SHIFT + TIER UP: Converts move to [Void] & upgrades Tier +1! (+2.5 ATK, +1.5% CRIT)",
		Color = { 184, 78, 255 },
		FullnessGain = 55,
		SellPrice = 140,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { ATK = 2.5, CRIT = 1.5 },
			DietAffinity = { Void = 34 },
			MutateElement = "Void",
			UpgradeMoveTier = 1,
		},
	},

	-- =====================================================================
	-- MYTHIC (4 Dishes — Guaranteed @500 rolls! Teaches ULTIMATE Moves!)
	-- =====================================================================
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
	glacial_crown_sorbet = {
		Id = "glacial_crown_sorbet",
		Name = "Glacial Crown Sorbet",
		Rarity = "Mythic",
		Description = "ULTIMATE: Teaches [Glacial Nova] +3.0 DEF, +3.0 HP, +90 Fullness (+45 Frost).",
		Color = { 112, 232, 255 },
		FullnessGain = 90,
		SellPrice = 300,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { DEF = 3.0, HP = 3.0 },
			DietAffinity = { Frost = 45 },
			TeachMoveId = "glacial_nova",
		},
	},
	plague_cauldron_stew = {
		Id = "plague_cauldron_stew",
		Name = "Plague Cauldron Stew",
		Rarity = "Mythic",
		Description = "ULTIMATE: Teaches [Plague Deluge] +3.0 HP, +2.8 DEF, +90 Fullness (+45 Venom).",
		Color = { 128, 248, 82 },
		FullnessGain = 90,
		SellPrice = 300,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 3.0, DEF = 2.8 },
			DietAffinity = { Venom = 45 },
			TeachMoveId = "plague_deluge",
		},
	},

	-- =====================================================================
	-- SECRET (2 Dishes — Ultra-Rare Ultimates + Cosmetics + 3.0 All Stats!)
	-- =====================================================================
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
	world_tree_nectar = {
		Id = "world_tree_nectar",
		Name = "World-Tree Golden Nectar",
		Rarity = "Secret",
		Description = "SECRET ULTIMATE: Teaches [Verdant Cataclysm] +3.0 All Stats + Golden Sparkles!",
		Color = { 112, 248, 134 },
		FullnessGain = 140,
		SellPrice = 750,
		IsCosmeticFunFood = true,
		NeedsMoveSlot = true,
		Effect = {
			StatDeltas = { HP = 3.0, ATK = 3.0, DEF = 3.0, SPD = 3.0, CRIT = 2.0 },
			DietAffinity = { Nature = 60 },
			TeachMoveId = "verdant_cataclysm",
			CosmeticLook = "GoldenSparkle",
		},
	},
} :: { [string]: FoodDef }

FoodsModule.OrderedIds = {
	-- Common (10)
	"crunchy_apple",
	"chili_nibble",
	"mint_cube",
	"zesty_lemon",
	"sour_shroom",
	"honey_turnip",
	"frost_radish",
	"volt_acorn",
	"bog_moss_bun",
	"dusk_berry",
	-- Uncommon (10)
	"shadow_plum",
	"spicy_skewer",
	"oak_rib_roast",
	"frost_pretzel",
	"spark_taffy",
	"swamp_jerky",
	"meadow_pie",
	"ember_biscuit",
	"crimson_eye_drop",
	"frost_spike_mint",
	-- Rare (9)
	"glacier_berry",
	"thunder_melon",
	"volcanic_sausage",
	"venom_truffle",
	"ancient_acorn_tart",
	"abyssal_fig",
	"spicy_halo_cookie",
	"static_fizz_candy",
	"golden_honey_drop",
	-- Epic (8)
	"magma_pepper",
	"frost_popsicle",
	"thorn_briar_stew",
	"void_shard_tart",
	"chaos_chili",
	"cursed_venom_brew",
	"pyro_prism_pepper",
	"frost_prism_gelato",
	-- Legendary (6)
	"iron_steak",
	"volt_jelly",
	"venom_fang_curry",
	"void_ring_candy",
	"volt_prism_elixir",
	"void_prism_ambrosia",
	-- Mythic (4)
	"void_donut",
	"supernova_chili",
	"glacial_crown_sorbet",
	"plague_cauldron_stew",
	-- Secret (2)
	"cosmic_truffle",
	"world_tree_nectar",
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
