--!strict

local Types = require("../Types")
type BeastSpeciesDef = Types.BeastSpeciesDef
type BeastInstance = Types.BeastInstance
type MoveInstance = Types.MoveInstance
type PvEStageDef = Types.PvEStageDef
type ElementType = Types.ElementType
type EvolutionCheckResult = Types.EvolutionCheckResult

local BeastsModule = {}

BeastsModule.MAX_BEAST_LEVEL = 100
BeastsModule.TRADE_UNLOCK_PLAYER_LEVEL = 50
BeastsModule.SPECIAL_BEAST_TRADE_MIN_LEVEL = 45

-- 4 Evolutions = 5 Forms total (Stage 1->2 @ Lv.20, 2->3 @ Lv.45, 3->4 @ Lv.80, 4->5 @ Lv.100)
BeastsModule.EVOLUTION_LEVELS = { 20, 45, 80, 100 }

BeastsModule.Starters = { "pebble_pup", "spark_kit", "slime_grub" }
BeastsModule.SpecialBeasts =
	{ "ember_drake", "glacier_stag", "volt_phoenix", "venom_hydra", "void_leviathan" }

local function linearEvo(
	targetId: string,
	minLevel: number,
	needsCatalyst: boolean
): { Types.EvolutionRule }
	return {
		{
			TargetSpeciesId = targetId,
			RequiredElement = nil,
			MinAffinity = 0,
			MinLevel = minLevel,
			RequiresCatalyst = needsCatalyst,
		},
	}
end

BeastsModule.Species = {
	-- =====================================================================
	-- STARTER FAMILY 1: PEBBLE PUP (Branching at Lv.20 -> Lv.45 -> 80 -> 100)
	-- =====================================================================
	pebble_pup = {
		Id = "pebble_pup",
		Name = "Pebble Pup",
		Stage = 1,
		IsSpecial = false,
		Element = "Nature",
		BaseStats = { HP = 115, ATK = 22, DEF = 24, SPD = 18, CRIT = 5 },
		StarterMoves = { "chomp", "titan_guard" },
		Color = { 120, 178, 112 },
		SizeScale = 0.95,
		Evolutions = {
			{
				TargetSpeciesId = "cinder_hound",
				RequiredElement = "Pyro",
				MinAffinity = 25,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
			{
				TargetSpeciesId = "glacier_wolf",
				RequiredElement = "Frost",
				MinAffinity = 25,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
			{
				TargetSpeciesId = "boulder_hound",
				RequiredElement = nil,
				MinAffinity = 0,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
		},
	},
	cinder_hound = {
		Id = "cinder_hound",
		Name = "Cinder Hound",
		Stage = 2,
		IsSpecial = false,
		Element = "Pyro",
		BaseStats = { HP = 155, ATK = 34, DEF = 28, SPD = 24, CRIT = 8 },
		StarterMoves = { "chomp", "inferno_belch" },
		Color = { 235, 96, 46 },
		SizeScale = 1.15,
		Evolutions = linearEvo("magma_fenrir", 45, false),
	},
	glacier_wolf = {
		Id = "glacier_wolf",
		Name = "Glacier Wolf",
		Stage = 2,
		IsSpecial = false,
		Element = "Frost",
		BaseStats = { HP = 165, ATK = 28, DEF = 35, SPD = 23, CRIT = 7 },
		StarterMoves = { "chomp", "glacier_chomp" },
		Color = { 96, 198, 255 },
		SizeScale = 1.15,
		Evolutions = linearEvo("boreal_alpha", 45, false),
	},
	boulder_hound = {
		Id = "boulder_hound",
		Name = "Boulder Hound",
		Stage = 2,
		IsSpecial = false,
		Element = "Nature",
		BaseStats = { HP = 172, ATK = 30, DEF = 36, SPD = 20, CRIT = 6 },
		StarterMoves = { "chomp", "titan_guard" },
		Color = { 98, 166, 94 },
		SizeScale = 1.18,
		Evolutions = linearEvo("gaia_guardian", 45, false),
	},
	magma_fenrir = {
		Id = "magma_fenrir",
		Name = "Magma Fenrir",
		Stage = 3,
		IsSpecial = false,
		Element = "Pyro",
		BaseStats = { HP = 215, ATK = 48, DEF = 36, SPD = 32, CRIT = 12 },
		StarterMoves = { "chomp", "inferno_belch" },
		Color = { 248, 72, 32 },
		SizeScale = 1.32,
		Evolutions = linearEvo("caldera_sovereign", 80, false),
	},
	boreal_alpha = {
		Id = "boreal_alpha",
		Name = "Boreal Alpha",
		Stage = 3,
		IsSpecial = false,
		Element = "Frost",
		BaseStats = { HP = 230, ATK = 40, DEF = 48, SPD = 30, CRIT = 10 },
		StarterMoves = { "chomp", "glacier_chomp" },
		Color = { 76, 182, 255 },
		SizeScale = 1.32,
		Evolutions = linearEvo("permafrost_warden", 80, false),
	},
	gaia_guardian = {
		Id = "gaia_guardian",
		Name = "Gaia Guardian",
		Stage = 3,
		IsSpecial = false,
		Element = "Nature",
		BaseStats = { HP = 245, ATK = 42, DEF = 52, SPD = 26, CRIT = 8 },
		StarterMoves = { "chomp", "titan_guard" },
		Color = { 72, 158, 86 },
		SizeScale = 1.35,
		Evolutions = linearEvo("elder_colossus", 80, false),
	},
	caldera_sovereign = {
		Id = "caldera_sovereign",
		Name = "Caldera Sovereign",
		Stage = 4,
		IsSpecial = false,
		Element = "Pyro",
		BaseStats = { HP = 290, ATK = 66, DEF = 48, SPD = 40, CRIT = 16 },
		StarterMoves = { "chomp", "inferno_belch" },
		Color = { 255, 58, 28 },
		SizeScale = 1.48,
		Evolutions = linearEvo("solar_behemoth", 100, false),
	},
	permafrost_warden = {
		Id = "permafrost_warden",
		Name = "Permafrost Warden",
		Stage = 4,
		IsSpecial = false,
		Element = "Frost",
		BaseStats = { HP = 310, ATK = 55, DEF = 64, SPD = 38, CRIT = 12 },
		StarterMoves = { "chomp", "glacier_chomp" },
		Color = { 62, 166, 255 },
		SizeScale = 1.48,
		Evolutions = linearEvo("aurora_titan", 100, false),
	},
	elder_colossus = {
		Id = "elder_colossus",
		Name = "Elder Colossus",
		Stage = 4,
		IsSpecial = false,
		Element = "Nature",
		BaseStats = { HP = 335, ATK = 58, DEF = 70, SPD = 32, CRIT = 10 },
		StarterMoves = { "chomp", "titan_guard" },
		Color = { 58, 146, 76 },
		SizeScale = 1.50,
		Evolutions = linearEvo("world_root_apex", 100, false),
	},
	solar_behemoth = {
		Id = "solar_behemoth",
		Name = "Solar Behemoth",
		Stage = 5,
		IsSpecial = false,
		Element = "Pyro",
		BaseStats = { HP = 380, ATK = 88, DEF = 64, SPD = 52, CRIT = 22 },
		StarterMoves = { "chomp", "supernova_roar" },
		Color = { 255, 118, 32 },
		SizeScale = 1.65,
		Evolutions = {},
	},
	aurora_titan = {
		Id = "aurora_titan",
		Name = "Aurora Titan",
		Stage = 5,
		IsSpecial = false,
		Element = "Frost",
		BaseStats = { HP = 405, ATK = 74, DEF = 86, SPD = 48, CRIT = 16 },
		StarterMoves = { "chomp", "glacier_chomp" },
		Color = { 108, 226, 255 },
		SizeScale = 1.65,
		Evolutions = {},
	},
	world_root_apex = {
		Id = "world_root_apex",
		Name = "World-Root Apex",
		Stage = 5,
		IsSpecial = false,
		Element = "Nature",
		BaseStats = { HP = 440, ATK = 78, DEF = 92, SPD = 40, CRIT = 14 },
		StarterMoves = { "chomp", "titan_guard" },
		Color = { 62, 188, 98 },
		SizeScale = 1.68,
		Evolutions = {},
	},

	-- =====================================================================
	-- STARTER FAMILY 2: SPARK KIT (Branching at Lv.20 -> Lv.45 -> 80 -> 100)
	-- =====================================================================
	spark_kit = {
		Id = "spark_kit",
		Name = "Spark Kit",
		Stage = 1,
		IsSpecial = false,
		Element = "Volt",
		BaseStats = { HP = 98, ATK = 26, DEF = 17, SPD = 28, CRIT = 8 },
		StarterMoves = { "spark_nip", "volt_rush" },
		Color = { 250, 212, 64 },
		SizeScale = 0.90,
		Evolutions = {
			{
				TargetSpeciesId = "plasma_fox",
				RequiredElement = "Pyro",
				MinAffinity = 25,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
			{
				TargetSpeciesId = "void_lynx",
				RequiredElement = "Void",
				MinAffinity = 25,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
			{
				TargetSpeciesId = "tempest_lynx",
				RequiredElement = nil,
				MinAffinity = 0,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
		},
	},
	tempest_lynx = {
		Id = "tempest_lynx",
		Name = "Tempest Lynx",
		Stage = 2,
		IsSpecial = false,
		Element = "Volt",
		BaseStats = { HP = 138, ATK = 38, DEF = 24, SPD = 40, CRIT = 12 },
		StarterMoves = { "spark_nip", "volt_rush" },
		Color = { 255, 224, 58 },
		SizeScale = 1.12,
		Evolutions = linearEvo("storm_panther", 45, false),
	},
	plasma_fox = {
		Id = "plasma_fox",
		Name = "Plasma Fox",
		Stage = 2,
		IsSpecial = false,
		Element = "Pyro",
		BaseStats = { HP = 135, ATK = 42, DEF = 22, SPD = 38, CRIT = 14 },
		StarterMoves = { "spark_nip", "inferno_belch" },
		Color = { 255, 132, 46 },
		SizeScale = 1.12,
		Evolutions = linearEvo("storm_panther", 45, false),
	},
	void_lynx = {
		Id = "void_lynx",
		Name = "Void Lynx",
		Stage = 2,
		IsSpecial = false,
		Element = "Void",
		BaseStats = { HP = 140, ATK = 40, DEF = 25, SPD = 39, CRIT = 15 },
		StarterMoves = { "spark_nip", "abyss_devour" },
		Color = { 166, 86, 248 },
		SizeScale = 1.12,
		Evolutions = linearEvo("storm_panther", 45, false),
	},
	storm_panther = {
		Id = "storm_panther",
		Name = "Storm Panther",
		Stage = 3,
		IsSpecial = false,
		Element = "Volt",
		BaseStats = { HP = 195, ATK = 54, DEF = 34, SPD = 54, CRIT = 16 },
		StarterMoves = { "spark_nip", "volt_rush" },
		Color = { 255, 232, 74 },
		SizeScale = 1.28,
		Evolutions = linearEvo("raijin_stalker", 80, false),
	},
	raijin_stalker = {
		Id = "raijin_stalker",
		Name = "Raijin Stalker",
		Stage = 4,
		IsSpecial = false,
		Element = "Volt",
		BaseStats = { HP = 265, ATK = 74, DEF = 46, SPD = 68, CRIT = 20 },
		StarterMoves = { "spark_nip", "volt_rush" },
		Color = { 255, 240, 102 },
		SizeScale = 1.44,
		Evolutions = linearEvo("thunder_emperor", 100, false),
	},
	thunder_emperor = {
		Id = "thunder_emperor",
		Name = "Thunder Emperor",
		Stage = 5,
		IsSpecial = false,
		Element = "Volt",
		BaseStats = { HP = 345, ATK = 96, DEF = 60, SPD = 84, CRIT = 26 },
		StarterMoves = { "spark_nip", "tempest_cataclysm" },
		Color = { 255, 244, 128 },
		SizeScale = 1.60,
		Evolutions = {},
	},

	-- =====================================================================
	-- STARTER FAMILY 3: SLIME GRUB (Branching at Lv.20 -> Lv.45 -> 80 -> 100)
	-- =====================================================================
	slime_grub = {
		Id = "slime_grub",
		Name = "Slime Grub",
		Stage = 1,
		IsSpecial = false,
		Element = "Venom",
		BaseStats = { HP = 128, ATK = 20, DEF = 26, SPD = 15, CRIT = 5 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 124, 212, 74 },
		SizeScale = 1.0,
		Evolutions = {
			{
				TargetSpeciesId = "bloom_wyrm",
				RequiredElement = "Nature",
				MinAffinity = 25,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
			{
				TargetSpeciesId = "mire_drake",
				RequiredElement = nil,
				MinAffinity = 0,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
		},
	},
	mire_drake = {
		Id = "mire_drake",
		Name = "Mire Drake",
		Stage = 2,
		IsSpecial = false,
		Element = "Venom",
		BaseStats = { HP = 178, ATK = 32, DEF = 36, SPD = 22, CRIT = 7 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 104, 198, 68 },
		SizeScale = 1.18,
		Evolutions = linearEvo("plague_serpent", 45, false),
	},
	bloom_wyrm = {
		Id = "bloom_wyrm",
		Name = "Bloom Wyrm",
		Stage = 2,
		IsSpecial = false,
		Element = "Nature",
		BaseStats = { HP = 186, ATK = 29, DEF = 38, SPD = 21, CRIT = 7 },
		StarterMoves = { "sludge_spit", "titan_guard" },
		Color = { 76, 198, 118 },
		SizeScale = 1.18,
		Evolutions = linearEvo("plague_serpent", 45, false),
	},
	plague_serpent = {
		Id = "plague_serpent",
		Name = "Plague Serpent",
		Stage = 3,
		IsSpecial = false,
		Element = "Venom",
		BaseStats = { HP = 248, ATK = 46, DEF = 50, SPD = 29, CRIT = 10 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 96, 214, 62 },
		SizeScale = 1.34,
		Evolutions = linearEvo("blight_basilisk", 80, false),
	},
	blight_basilisk = {
		Id = "blight_basilisk",
		Name = "Blight Basilisk",
		Stage = 4,
		IsSpecial = false,
		Element = "Venom",
		BaseStats = { HP = 330, ATK = 62, DEF = 66, SPD = 36, CRIT = 13 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 82, 224, 58 },
		SizeScale = 1.48,
		Evolutions = linearEvo("toxic_overlord", 100, false),
	},
	toxic_overlord = {
		Id = "toxic_overlord",
		Name = "Toxic Overlord",
		Stage = 5,
		IsSpecial = false,
		Element = "Venom",
		BaseStats = { HP = 430, ATK = 84, DEF = 88, SPD = 44, CRIT = 16 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 112, 245, 76 },
		SizeScale = 1.66,
		Evolutions = {},
	},

	-- =====================================================================
	-- 5 SPECIAL BEASTS (IsSpecial = true -> Need Evolution Catalyst + Lv.45 to trade!)
	-- =====================================================================
	ember_drake = {
		Id = "ember_drake",
		Name = "Ember Drake",
		Stage = 1,
		IsSpecial = true,
		Element = "Pyro",
		BaseStats = { HP = 122, ATK = 30, DEF = 20, SPD = 24, CRIT = 9 },
		StarterMoves = { "chomp", "inferno_belch" },
		Color = { 242, 82, 42 },
		SizeScale = 1.05,
		Evolutions = linearEvo("ember_wyvern", 20, true),
	},
	ember_wyvern = {
		Id = "ember_wyvern",
		Name = "Ember Wyvern",
		Stage = 2,
		IsSpecial = true,
		Element = "Pyro",
		BaseStats = { HP = 185, ATK = 46, DEF = 32, SPD = 34, CRIT = 13 },
		StarterMoves = { "chomp", "inferno_belch" },
		Color = { 255, 72, 36 },
		SizeScale = 1.25,
		Evolutions = linearEvo("inferno_dragon", 45, true),
	},
	inferno_dragon = {
		Id = "inferno_dragon",
		Name = "Inferno Dragon",
		Stage = 3,
		IsSpecial = true,
		Element = "Pyro",
		BaseStats = { HP = 268, ATK = 66, DEF = 46, SPD = 44, CRIT = 17 },
		StarterMoves = { "chomp", "inferno_belch" },
		Color = { 255, 58, 24 },
		SizeScale = 1.42,
		Evolutions = linearEvo("ashen_monarch", 80, true),
	},
	ashen_monarch = {
		Id = "ashen_monarch",
		Name = "Ashen Monarch",
		Stage = 4,
		IsSpecial = true,
		Element = "Pyro",
		BaseStats = { HP = 355, ATK = 88, DEF = 62, SPD = 54, CRIT = 21 },
		StarterMoves = { "chomp", "supernova_roar" },
		Color = { 255, 96, 28 },
		SizeScale = 1.58,
		Evolutions = linearEvo("sunfire_god_drake", 100, true),
	},
	sunfire_god_drake = {
		Id = "sunfire_god_drake",
		Name = "Sunfire God-Drake",
		Stage = 5,
		IsSpecial = true,
		Element = "Pyro",
		BaseStats = { HP = 465, ATK = 115, DEF = 80, SPD = 66, CRIT = 28 },
		StarterMoves = { "chomp", "supernova_roar" },
		Color = { 255, 162, 42 },
		SizeScale = 1.75,
		Evolutions = {},
	},

	glacier_stag = {
		Id = "glacier_stag",
		Name = "Glacier Stag",
		Stage = 1,
		IsSpecial = true,
		Element = "Frost",
		BaseStats = { HP = 138, ATK = 24, DEF = 30, SPD = 21, CRIT = 6 },
		StarterMoves = { "chomp", "glacier_chomp", "titan_guard" },
		Color = { 96, 198, 255 },
		SizeScale = 1.1,
		Evolutions = linearEvo("frost_elk", 20, true),
	},
	frost_elk = {
		Id = "frost_elk",
		Name = "Frosthorn Elk",
		Stage = 2,
		IsSpecial = true,
		Element = "Frost",
		BaseStats = { HP = 205, ATK = 38, DEF = 44, SPD = 30, CRIT = 9 },
		StarterMoves = { "chomp", "glacier_chomp", "titan_guard" },
		Color = { 82, 208, 255 },
		SizeScale = 1.28,
		Evolutions = linearEvo("glacier_monarch", 45, true),
	},
	glacier_monarch = {
		Id = "glacier_monarch",
		Name = "Glacier Monarch",
		Stage = 3,
		IsSpecial = true,
		Element = "Frost",
		BaseStats = { HP = 295, ATK = 54, DEF = 64, SPD = 40, CRIT = 12 },
		StarterMoves = { "chomp", "glacier_chomp", "titan_guard" },
		Color = { 120, 224, 255 },
		SizeScale = 1.46,
		Evolutions = linearEvo("absolute_zero_stag", 80, true),
	},
	absolute_zero_stag = {
		Id = "absolute_zero_stag",
		Name = "Absolute-Zero Stag",
		Stage = 4,
		IsSpecial = true,
		Element = "Frost",
		BaseStats = { HP = 390, ATK = 72, DEF = 84, SPD = 48, CRIT = 16 },
		StarterMoves = { "chomp", "glacier_chomp", "titan_guard" },
		Color = { 164, 238, 255 },
		SizeScale = 1.60,
		Evolutions = linearEvo("celestial_winter", 100, true),
	},
	celestial_winter = {
		Id = "celestial_winter",
		Name = "Celestial Winter",
		Stage = 5,
		IsSpecial = true,
		Element = "Frost",
		BaseStats = { HP = 510, ATK = 94, DEF = 108, SPD = 58, CRIT = 20 },
		StarterMoves = { "chomp", "glacier_chomp", "titan_guard" },
		Color = { 196, 246, 255 },
		SizeScale = 1.75,
		Evolutions = {},
	},

	volt_phoenix = {
		Id = "volt_phoenix",
		Name = "Volt Phoenix",
		Stage = 1,
		IsSpecial = true,
		Element = "Volt",
		BaseStats = { HP = 112, ATK = 31, DEF = 19, SPD = 33, CRIT = 11 },
		StarterMoves = { "spark_nip", "volt_rush" },
		Color = { 255, 224, 72 },
		SizeScale = 1.05,
		Evolutions = linearEvo("storm_garuda", 20, true),
	},
	storm_garuda = {
		Id = "storm_garuda",
		Name = "Storm Garuda",
		Stage = 2,
		IsSpecial = true,
		Element = "Volt",
		BaseStats = { HP = 170, ATK = 48, DEF = 30, SPD = 46, CRIT = 15 },
		StarterMoves = { "spark_nip", "volt_rush" },
		Color = { 255, 232, 96 },
		SizeScale = 1.24,
		Evolutions = linearEvo("aether_phoenix", 45, true),
	},
	aether_phoenix = {
		Id = "aether_phoenix",
		Name = "Aether Phoenix",
		Stage = 3,
		IsSpecial = true,
		Element = "Volt",
		BaseStats = { HP = 248, ATK = 68, DEF = 44, SPD = 62, CRIT = 20 },
		StarterMoves = { "spark_nip", "tempest_cataclysm" },
		Color = { 255, 242, 132 },
		SizeScale = 1.42,
		Evolutions = linearEvo("sky_sovereign_bird", 80, true),
	},
	sky_sovereign_bird = {
		Id = "sky_sovereign_bird",
		Name = "Sky Sovereign",
		Stage = 4,
		IsSpecial = true,
		Element = "Volt",
		BaseStats = { HP = 335, ATK = 90, DEF = 58, SPD = 76, CRIT = 25 },
		StarterMoves = { "spark_nip", "tempest_cataclysm" },
		Color = { 255, 248, 168 },
		SizeScale = 1.58,
		Evolutions = linearEvo("zenith_thunderbird", 100, true),
	},
	zenith_thunderbird = {
		Id = "zenith_thunderbird",
		Name = "Zenith Thunderbird",
		Stage = 5,
		IsSpecial = true,
		Element = "Volt",
		BaseStats = { HP = 435, ATK = 118, DEF = 74, SPD = 94, CRIT = 32 },
		StarterMoves = { "spark_nip", "tempest_cataclysm" },
		Color = { 255, 250, 200 },
		SizeScale = 1.74,
		Evolutions = {},
	},

	venom_hydra = {
		Id = "venom_hydra",
		Name = "Venom Hydra",
		Stage = 1,
		IsSpecial = true,
		Element = "Venom",
		BaseStats = { HP = 148, ATK = 26, DEF = 28, SPD = 18, CRIT = 7 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 112, 224, 88 },
		SizeScale = 1.15,
		Evolutions = linearEvo("acid_hydra", 20, true),
	},
	acid_hydra = {
		Id = "acid_hydra",
		Name = "Acid Hydra",
		Stage = 2,
		IsSpecial = true,
		Element = "Venom",
		BaseStats = { HP = 220, ATK = 42, DEF = 42, SPD = 26, CRIT = 10 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 98, 232, 72 },
		SizeScale = 1.32,
		Evolutions = linearEvo("abyss_hydra", 45, true),
	},
	abyss_hydra = {
		Id = "abyss_hydra",
		Name = "Abyssal Hydra",
		Stage = 3,
		IsSpecial = true,
		Element = "Venom",
		BaseStats = { HP = 315, ATK = 60, DEF = 60, SPD = 35, CRIT = 14 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 84, 240, 62 },
		SizeScale = 1.48,
		Evolutions = linearEvo("venom_emperor", 80, true),
	},
	venom_emperor = {
		Id = "venom_emperor",
		Name = "Venom Emperor",
		Stage = 4,
		IsSpecial = true,
		Element = "Venom",
		BaseStats = { HP = 420, ATK = 80, DEF = 78, SPD = 44, CRIT = 18 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 126, 248, 84 },
		SizeScale = 1.62,
		Evolutions = linearEvo("plague_leviathan", 100, true),
	},
	plague_leviathan = {
		Id = "plague_leviathan",
		Name = "Plague Leviathan",
		Stage = 5,
		IsSpecial = true,
		Element = "Venom",
		BaseStats = { HP = 545, ATK = 104, DEF = 102, SPD = 54, CRIT = 22 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 154, 255, 102 },
		SizeScale = 1.78,
		Evolutions = {},
	},

	void_leviathan = {
		Id = "void_leviathan",
		Name = "Void Leviathan",
		Stage = 1,
		IsSpecial = true,
		Element = "Void",
		BaseStats = { HP = 142, ATK = 32, DEF = 25, SPD = 26, CRIT = 12 },
		StarterMoves = { "chomp", "abyss_devour" },
		Color = { 154, 78, 245 },
		SizeScale = 1.2,
		Evolutions = linearEvo("rift_serpent", 20, true),
	},
	rift_serpent = {
		Id = "rift_serpent",
		Name = "Rift Serpent",
		Stage = 2,
		IsSpecial = true,
		Element = "Void",
		BaseStats = { HP = 212, ATK = 50, DEF = 38, SPD = 36, CRIT = 16 },
		StarterMoves = { "chomp", "abyss_devour" },
		Color = { 168, 68, 255 },
		SizeScale = 1.36,
		Evolutions = linearEvo("eclipse_wyrm", 45, true),
	},
	eclipse_wyrm = {
		Id = "eclipse_wyrm",
		Name = "Eclipse Wyrm",
		Stage = 3,
		IsSpecial = true,
		Element = "Void",
		BaseStats = { HP = 305, ATK = 72, DEF = 54, SPD = 48, CRIT = 21 },
		StarterMoves = { "chomp", "abyss_devour" },
		Color = { 184, 58, 255 },
		SizeScale = 1.50,
		Evolutions = linearEvo("astral_devourer", 80, true),
	},
	astral_devourer = {
		Id = "astral_devourer",
		Name = "Astral Devourer",
		Stage = 4,
		IsSpecial = true,
		Element = "Void",
		BaseStats = { HP = 408, ATK = 96, DEF = 72, SPD = 58, CRIT = 26 },
		StarterMoves = { "chomp", "abyss_devour" },
		Color = { 202, 76, 255 },
		SizeScale = 1.64,
		Evolutions = linearEvo("singularity_apex", 100, true),
	},
	singularity_apex = {
		Id = "singularity_apex",
		Name = "Singularity Apex",
		Stage = 5,
		IsSpecial = true,
		Element = "Void",
		BaseStats = { HP = 530, ATK = 124, DEF = 92, SPD = 72, CRIT = 34 },
		StarterMoves = { "chomp", "abyss_devour" },
		Color = { 92, 232, 255 },
		SizeScale = 1.80,
		Evolutions = {},
	},

	-- =====================================================================
	-- WILD PvE OPPONENTS (Recruitable!)
	-- =====================================================================
	wild_sprout = {
		Id = "wild_sprout",
		Name = "Wild Sproutling",
		Stage = 1,
		IsSpecial = false,
		Element = "Nature",
		BaseStats = { HP = 82, ATK = 16, DEF = 14, SPD = 15, CRIT = 4 },
		StarterMoves = { "chomp" },
		Color = { 90, 198, 92 },
		SizeScale = 0.88,
		Evolutions = linearEvo("boulder_hound", 20, false),
	},
	wild_ember = {
		Id = "wild_ember",
		Name = "Cinder Imp",
		Stage = 1,
		IsSpecial = false,
		Element = "Pyro",
		BaseStats = { HP = 108, ATK = 22, DEF = 16, SPD = 21, CRIT = 6 },
		StarterMoves = { "chomp", "inferno_belch" },
		Color = { 235, 84, 48 },
		SizeScale = 0.96,
		Evolutions = linearEvo("cinder_hound", 20, false),
	},
	wild_glacier = {
		Id = "wild_glacier",
		Name = "Frost Cub",
		Stage = 2,
		IsSpecial = false,
		Element = "Frost",
		BaseStats = { HP = 145, ATK = 26, DEF = 24, SPD = 19, CRIT = 6 },
		StarterMoves = { "chomp", "glacier_chomp", "titan_guard" },
		Color = { 96, 198, 255 },
		SizeScale = 1.18,
		Evolutions = linearEvo("boreal_alpha", 45, false),
	},
	wild_bramble_boar = {
		Id = "wild_bramble_boar",
		Name = "Bramble Boar",
		Stage = 1,
		IsSpecial = false,
		Element = "Nature",
		BaseStats = { HP = 126, ATK = 24, DEF = 25, SPD = 17, CRIT = 6 },
		StarterMoves = { "chomp", "thorn_whip" },
		Color = { 82, 162, 74 },
		SizeScale = 1.04,
		Evolutions = linearEvo("boulder_hound", 20, false),
	},
	wild_bog_toad = {
		Id = "wild_bog_toad",
		Name = "Bog Shroom",
		Stage = 2,
		IsSpecial = false,
		Element = "Venom",
		BaseStats = { HP = 168, ATK = 29, DEF = 32, SPD = 19, CRIT = 7 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 108, 196, 72 },
		SizeScale = 1.18,
		Evolutions = linearEvo("plague_serpent", 45, false),
	},
	wild_shadow_lynx = {
		Id = "wild_shadow_lynx",
		Name = "Dusk Stalker",
		Stage = 2,
		IsSpecial = false,
		Element = "Void",
		BaseStats = { HP = 152, ATK = 38, DEF = 26, SPD = 36, CRIT = 14 },
		StarterMoves = { "spark_nip", "void_spike" },
		Color = { 132, 72, 224 },
		SizeScale = 1.20,
		Evolutions = linearEvo("storm_panther", 45, false),
	},
	wild_iron_cockatrice = {
		Id = "wild_iron_cockatrice",
		Name = "Iron Cockatrice",
		Stage = 3,
		IsSpecial = false,
		Element = "Volt",
		BaseStats = { HP = 212, ATK = 50, DEF = 38, SPD = 48, CRIT = 15 },
		StarterMoves = { "spark_nip", "volt_rush" },
		Color = { 238, 206, 82 },
		SizeScale = 1.35,
		Evolutions = linearEvo("raijin_stalker", 80, false),
	},
	wild_obsidian_drake = {
		Id = "wild_obsidian_drake",
		Name = "Obsidian Drake",
		Stage = 3,
		IsSpecial = false,
		Element = "Pyro",
		BaseStats = { HP = 248, ATK = 58, DEF = 44, SPD = 38, CRIT = 16 },
		StarterMoves = { "ember_bite", "inferno_belch" },
		Color = { 224, 66, 36 },
		SizeScale = 1.40,
		Evolutions = linearEvo("caldera_sovereign", 80, false),
	},
	wild_frost_warden = {
		Id = "wild_frost_warden",
		Name = "Glacial Sentinel",
		Stage = 4,
		IsSpecial = false,
		Element = "Frost",
		BaseStats = { HP = 325, ATK = 62, DEF = 70, SPD = 38, CRIT = 14 },
		StarterMoves = { "frost_shard", "glacier_chomp", "titan_guard" },
		Color = { 96, 212, 255 },
		SizeScale = 1.52,
		Evolutions = linearEvo("aurora_titan", 100, false),
	},
	wild_abyss_wyrm = {
		Id = "wild_abyss_wyrm",
		Name = "Abyssal Fangwyrm",
		Stage = 4,
		IsSpecial = false,
		Element = "Void",
		BaseStats = { HP = 340, ATK = 78, DEF = 58, SPD = 48, CRIT = 20 },
		StarterMoves = { "void_spike", "abyss_devour" },
		Color = { 164, 66, 248 },
		SizeScale = 1.56,
		Evolutions = {},
	},
} :: { [string]: BeastSpeciesDef }

-- Ordered primary Beastiary list (base forms + key evolutions + biome wilds cleanly ordered)
BeastsModule.SpeciesOrder = {
	"pebble_pup",
	"cinder_hound",
	"glacier_wolf",
	"boulder_hound",
	"spark_kit",
	"tempest_lynx",
	"plasma_fox",
	"void_lynx",
	"slime_grub",
	"mire_drake",
	"bloom_wyrm",
	"ember_drake",
	"glacier_stag",
	"volt_phoenix",
	"venom_hydra",
	"void_leviathan",
	"wild_sprout",
	"wild_ember",
	"wild_glacier",
	"wild_bramble_boar",
	"wild_bog_toad",
	"wild_shadow_lynx",
	"wild_iron_cockatrice",
	"wild_obsidian_drake",
	"wild_frost_warden",
	"wild_abyss_wyrm",
}

-- 5 Cartoon Medieval PvE Zones (3 stages each = 15 Stages total, with Biome Bosses & 1-3 Stars!)
BeastsModule.PvEZones = {
	{
		Id = "beast_den",
		Index = 1,
		Name = "Zone 1: Beast Den",
		ShortName = "1. Den",
		ThemeColor = { 82, 184, 92 },
		Description = "Rookie trials! Unlock your 2nd & 3rd starter partners and your first Catalyst!",
	},
	{
		Id = "training_meadow",
		Index = 2,
		Name = "Zone 2: Training Meadow",
		ShortName = "2. Meadow",
		ThemeColor = { 235, 186, 56 },
		Description = "Sunlit rolling fields guarded by Bramble Boars and Meadow Champions!",
	},
	{
		Id = "dark_woods",
		Index = 3,
		Name = "Zone 3: Dark Woods",
		ShortName = "3. Woods",
		ThemeColor = { 136, 78, 212 },
		Description = "Venomous bogs and shadow-veiled Dusk Stalkers lurk beneath the canopy!",
	},
	{
		Id = "ruined_keep",
		Index = 4,
		Name = "Zone 4: Ruined Keep",
		ShortName = "4. Keep",
		ThemeColor = { 228, 84, 46 },
		Description = "Ancient fortress spires patrolled by Iron Cockatrices and Obsidian Drakes!",
	},
	{
		Id = "colosseum_bosses",
		Index = 5,
		Name = "Zone 5: Colosseum Bosses",
		ShortName = "5. Bosses",
		ThemeColor = { 76, 178, 245 },
		Description = "Endgame Grand Trials! Defeat Stage 4 Titans for huge Coin, XP & 2x Catalyst hauls!",
	},
} :: { Types.PvEZoneDef }

BeastsModule.PvEStages = {
	-- ZONE 1: BEAST DEN (Stages 1-3 — Preserves starter unlock loop!)
	{
		Stage = 1,
		ZoneId = "beast_den",
		ZoneIndex = 1,
		StageInZone = 1,
		IsBoss = false,
		EnemyLevel = 1,
		Name = "Meadow Trial (1v1 -> Unlocks 2nd Beast!)",
		EnemySpeciesIds = { "wild_sprout" },
		RewardCoins = 45,
		RewardFullness = 25,
		RewardPlayerXP = 40,
		BonusBeastSpeciesId = "spark_kit",
		DropsCatalyst = false,
	},
	{
		Stage = 2,
		ZoneId = "beast_den",
		ZoneIndex = 1,
		StageInZone = 2,
		IsBoss = false,
		EnemyLevel = 2,
		Name = "Ember Duo (2v2 -> Unlocks 3rd Beast!)",
		EnemySpeciesIds = { "wild_sprout", "wild_ember" },
		RewardCoins = 75,
		RewardFullness = 40,
		RewardPlayerXP = 65,
		BonusBeastSpeciesId = "slime_grub",
		DropsCatalyst = false,
	},
	{
		Stage = 3,
		ZoneId = "beast_den",
		ZoneIndex = 1,
		StageInZone = 3,
		IsBoss = true,
		EnemyLevel = 4,
		Name = "Frost Den Boss (Drops ★ Catalyst!)",
		EnemySpeciesIds = { "wild_ember", "wild_sprout", "wild_glacier" },
		RewardCoins = 140,
		RewardFullness = 65,
		RewardPlayerXP = 110,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = true,
		CatalystCount = 1,
	},

	-- ZONE 2: TRAINING MEADOW (Stages 4-6)
	{
		Stage = 4,
		ZoneId = "training_meadow",
		ZoneIndex = 2,
		StageInZone = 1,
		IsBoss = false,
		EnemyLevel = 8,
		Name = "Bramble Patrol",
		EnemySpeciesIds = { "wild_bramble_boar", "wild_sprout" },
		RewardCoins = 155,
		RewardFullness = 75,
		RewardPlayerXP = 120,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = false,
	},
	{
		Stage = 5,
		ZoneId = "training_meadow",
		ZoneIndex = 2,
		StageInZone = 2,
		IsBoss = false,
		EnemyLevel = 12,
		Name = "Meadow Skirmish",
		EnemySpeciesIds = { "wild_bramble_boar", "wild_ember", "wild_sprout" },
		RewardCoins = 185,
		RewardFullness = 90,
		RewardPlayerXP = 145,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = false,
	},
	{
		Stage = 6,
		ZoneId = "training_meadow",
		ZoneIndex = 2,
		StageInZone = 3,
		IsBoss = true,
		EnemyLevel = 16,
		Name = "Meadow Champion Boss (★ Catalyst!)",
		EnemySpeciesIds = { "boulder_hound", "tempest_lynx", "wild_bramble_boar" },
		RewardCoins = 240,
		RewardFullness = 120,
		RewardPlayerXP = 190,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = true,
		CatalystCount = 1,
	},

	-- ZONE 3: DARK WOODS (Stages 7-9)
	{
		Stage = 7,
		ZoneId = "dark_woods",
		ZoneIndex = 3,
		StageInZone = 1,
		IsBoss = false,
		EnemyLevel = 20,
		Name = "Mire Ambush",
		EnemySpeciesIds = { "wild_bog_toad", "mire_drake" },
		RewardCoins = 260,
		RewardFullness = 135,
		RewardPlayerXP = 210,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = false,
	},
	{
		Stage = 8,
		ZoneId = "dark_woods",
		ZoneIndex = 3,
		StageInZone = 2,
		IsBoss = false,
		EnemyLevel = 24,
		Name = "Twilight Stalkers",
		EnemySpeciesIds = { "wild_bog_toad", "wild_shadow_lynx", "bloom_wyrm" },
		RewardCoins = 310,
		RewardFullness = 160,
		RewardPlayerXP = 250,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = false,
	},
	{
		Stage = 9,
		ZoneId = "dark_woods",
		ZoneIndex = 3,
		StageInZone = 3,
		IsBoss = true,
		EnemyLevel = 28,
		Name = "Shadow Woods Boss (★ Catalyst!)",
		EnemySpeciesIds = { "wild_shadow_lynx", "void_lynx", "plague_serpent" },
		RewardCoins = 380,
		RewardFullness = 200,
		RewardPlayerXP = 310,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = true,
		CatalystCount = 1,
	},

	-- ZONE 4: RUINED KEEP (Stages 10-12)
	{
		Stage = 10,
		ZoneId = "ruined_keep",
		ZoneIndex = 4,
		StageInZone = 1,
		IsBoss = false,
		EnemyLevel = 34,
		Name = "Keep Sentinels",
		EnemySpeciesIds = { "wild_iron_cockatrice", "wild_glacier", "cinder_hound" },
		RewardCoins = 420,
		RewardFullness = 230,
		RewardPlayerXP = 350,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = false,
	},
	{
		Stage = 11,
		ZoneId = "ruined_keep",
		ZoneIndex = 4,
		StageInZone = 2,
		IsBoss = false,
		EnemyLevel = 40,
		Name = "Gargoyle Spire",
		EnemySpeciesIds = { "wild_iron_cockatrice", "wild_obsidian_drake", "storm_panther" },
		RewardCoins = 480,
		RewardFullness = 265,
		RewardPlayerXP = 410,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = false,
	},
	{
		Stage = 12,
		ZoneId = "ruined_keep",
		ZoneIndex = 4,
		StageInZone = 3,
		IsBoss = true,
		EnemyLevel = 48,
		Name = "Obsidian Keep Lord (★ Catalyst!)",
		EnemySpeciesIds = { "wild_obsidian_drake", "inferno_dragon", "magma_fenrir" },
		RewardCoins = 580,
		RewardFullness = 320,
		RewardPlayerXP = 500,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = true,
		CatalystCount = 1,
	},

	-- ZONE 5: COLOSSEUM BOSSES (Stages 13-15 — Endgame Trials!)
	{
		Stage = 13,
		ZoneId = "colosseum_bosses",
		ZoneIndex = 5,
		StageInZone = 1,
		IsBoss = false,
		EnemyLevel = 56,
		Name = "Glacial Vanguard",
		EnemySpeciesIds = { "wild_frost_warden", "permafrost_warden", "raijin_stalker" },
		RewardCoins = 660,
		RewardFullness = 380,
		RewardPlayerXP = 580,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = false,
	},
	{
		Stage = 14,
		ZoneId = "colosseum_bosses",
		ZoneIndex = 5,
		StageInZone = 2,
		IsBoss = false,
		EnemyLevel = 66,
		Name = "Abyssal Gauntlet",
		EnemySpeciesIds = { "wild_abyss_wyrm", "eclipse_wyrm", "blight_basilisk" },
		RewardCoins = 780,
		RewardFullness = 440,
		RewardPlayerXP = 680,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = false,
	},
	{
		Stage = 15,
		ZoneId = "colosseum_bosses",
		ZoneIndex = 5,
		StageInZone = 3,
		IsBoss = true,
		EnemyLevel = 78,
		Name = "Grand Colosseum Apex (2x ★ Catalysts!)",
		EnemySpeciesIds = { "wild_abyss_wyrm", "wild_frost_warden", "caldera_sovereign" },
		RewardCoins = 980,
		RewardFullness = 560,
		RewardPlayerXP = 850,
		BonusBeastSpeciesId = nil,
		DropsCatalyst = true,
		CatalystCount = 2,
	},
} :: { PvEStageDef }

-- Pure 1-3 Star Rating Calculator for PvE victories!
function BeastsModule.CalculatePvEStars(
	aliveAllies: number,
	totalAllies: number,
	turnNumber: number
): number
	if totalAllies <= 0 or aliveAllies <= 0 then
		return 1
	end
	if aliveAllies >= totalAllies and turnNumber <= 8 then
		return 3
	end
	if aliveAllies >= math.ceil(totalAllies / 2) then
		return 2
	end
	return 1
end

-- Helper to scale a freshly spawned PvE enemy beast to the stage's target level cleanly!
function BeastsModule.ScaleInstanceToLevel(beast: BeastInstance, targetLevel: number)
	local clamped = math.clamp(math.floor(targetLevel), 1, BeastsModule.MAX_BEAST_LEVEL)
	local delta = clamped - beast.Level
	if delta <= 0 then
		return
	end
	beast.Level = clamped
	beast.Stats.HP = math.floor((beast.Stats.HP + delta * 2.5) * 10 + 0.5) / 10
	beast.Stats.ATK = math.floor((beast.Stats.ATK + delta * 0.8) * 10 + 0.5) / 10
	beast.Stats.DEF = math.floor((beast.Stats.DEF + delta * 0.8) * 10 + 0.5) / 10
	beast.Stats.SPD = math.floor((beast.Stats.SPD + delta * 0.5) * 10 + 0.5) / 10
end

function BeastsModule.GetFullnessToNextLevel(level: number): number
	return math.max(1, level) * 25
end

function BeastsModule.GetNextEvolutionLevel(stage: number): number?
	return BeastsModule.EVOLUTION_LEVELS[stage]
end

function BeastsModule.GetPlayerXPToNextLevel(playerLevel: number): number
	return math.max(1, playerLevel) * 100
end

function BeastsModule.GetDominantDietElement(beast: BeastInstance): (ElementType?, number)
	local bestElem: ElementType? = nil
	local bestVal = 0
	for elem, val in beast.DietAffinity do
		if val > bestVal then
			bestVal = val
			bestElem = elem
		end
	end
	return bestElem, bestVal
end

-- Single source of truth for checking whether a beast can evolve right now!
function BeastsModule.CheckEvolution(
	beast: BeastInstance,
	catalystCount: number
): EvolutionCheckResult
	local species = BeastsModule.Species[beast.SpeciesId]
	if not species or #species.Evolutions == 0 or beast.Stage >= 5 then
		return {
			CanEvolve = false,
			Reason = "Final Stage 5 Apex reached!",
			RequiresCatalyst = false,
		}
	end

	local domElem, domVal = BeastsModule.GetDominantDietElement(beast)
	local chosenRule: Types.EvolutionRule? = nil

	-- First try matching a diet-affinity branching evolution
	for _, rule in species.Evolutions do
		if
			rule.RequiredElement
			and rule.RequiredElement == domElem
			and domVal >= rule.MinAffinity
		then
			chosenRule = rule
			break
		end
	end

	-- Fallback to default evolution rule (RequiredElement == nil)
	if not chosenRule then
		for _, rule in species.Evolutions do
			if rule.RequiredElement == nil then
				chosenRule = rule
				break
			end
		end
	end

	if not chosenRule then
		chosenRule = species.Evolutions[1]
	end
	if not chosenRule then
		return { CanEvolve = false, Reason = "No evolution available.", RequiresCatalyst = false }
	end

	local nextStage = beast.Stage + 1
	if beast.Level < chosenRule.MinLevel then
		return {
			CanEvolve = false,
			Reason = string.format("Reach Lv.%d to evolve!", chosenRule.MinLevel),
			TargetSpeciesId = chosenRule.TargetSpeciesId,
			NextStage = nextStage,
			RequiredLevel = chosenRule.MinLevel,
			RequiresCatalyst = chosenRule.RequiresCatalyst,
		}
	end

	if chosenRule.RequiresCatalyst and catalystCount < 1 then
		return {
			CanEvolve = false,
			Reason = "Need 1 Evolution Catalyst (defeat Stage 3 PvE Boss!)",
			TargetSpeciesId = chosenRule.TargetSpeciesId,
			NextStage = nextStage,
			RequiredLevel = chosenRule.MinLevel,
			RequiresCatalyst = true,
		}
	end

	return {
		CanEvolve = true,
		Reason = nil,
		TargetSpeciesId = chosenRule.TargetSpeciesId,
		NextStage = nextStage,
		RequiredLevel = chosenRule.MinLevel,
		RequiresCatalyst = chosenRule.RequiresCatalyst,
	}
end

function BeastsModule.AddFullness(beast: BeastInstance, amount: number): number
	if amount <= 0 or beast.Level >= BeastsModule.MAX_BEAST_LEVEL then
		return 0
	end
	beast.Fullness += amount
	local levelsGained = 0
	while beast.Level < BeastsModule.MAX_BEAST_LEVEL do
		local needed = BeastsModule.GetFullnessToNextLevel(beast.Level)
		if beast.Fullness < needed then
			break
		end
		beast.Fullness -= needed
		beast.Level += 1
		levelsGained += 1
		beast.Stats.HP = math.floor((beast.Stats.HP + 2.5) * 10 + 0.5) / 10
		beast.Stats.ATK = math.floor((beast.Stats.ATK + 0.8) * 10 + 0.5) / 10
		beast.Stats.DEF = math.floor((beast.Stats.DEF + 0.8) * 10 + 0.5) / 10
		beast.Stats.SPD = math.floor((beast.Stats.SPD + 0.5) * 10 + 0.5) / 10
	end
	if beast.Level >= BeastsModule.MAX_BEAST_LEVEL then
		beast.Fullness = 0
	end
	return levelsGained
end

function BeastsModule.AddPlayerXP(profile: Types.PlayerProfile, amount: number): number
	if amount <= 0 then
		return 0
	end
	profile.PlayerXP += amount
	local gained = 0
	while profile.PlayerXP >= BeastsModule.GetPlayerXPToNextLevel(profile.PlayerLevel) do
		profile.PlayerXP -= BeastsModule.GetPlayerXPToNextLevel(profile.PlayerLevel)
		profile.PlayerLevel += 1
		gained += 1
	end
	return gained
end

function BeastsModule.CreateInstance(speciesId: string, uid: string, ownerId: number): BeastInstance
	local species = BeastsModule.Species[speciesId]
	assert(species ~= nil, "Unknown beast speciesId: " .. tostring(speciesId))

	local moves: { MoveInstance } = {}
	for _, moveId in species.StarterMoves do
		table.insert(moves, {
			MoveId = moveId,
			Tier = 1,
			OverrideElement = nil,
			BonusStatus = nil,
			BonusStatusChance = nil,
			Locked = false,
		})
	end

	return {
		Uid = uid,
		SpeciesId = species.Id,
		Nickname = nil,
		Stage = species.Stage,
		Level = 1,
		Fullness = 0,
		Stats = {
			HP = species.BaseStats.HP,
			ATK = species.BaseStats.ATK,
			DEF = species.BaseStats.DEF,
			SPD = species.BaseStats.SPD,
			CRIT = species.BaseStats.CRIT,
		},
		DietAffinity = {
			Pyro = 0,
			Frost = 0,
			Volt = 0,
			Venom = 0,
			Nature = 0,
			Void = 0,
		},
		Moves = moves,
		Traits = {},
		Cosmetics = {},
		Favorite = false,
		OriginalOwnerId = ownerId,
	}
end

return BeastsModule
