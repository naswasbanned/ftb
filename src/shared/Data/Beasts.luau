--!strict

local Types = require("../Types")
type BeastSpeciesDef = Types.BeastSpeciesDef
type BeastInstance = Types.BeastInstance
type MoveInstance = Types.MoveInstance
type PvEStageDef = Types.PvEStageDef

local BeastsModule = {}

BeastsModule.MAX_BEAST_LEVEL = 100
BeastsModule.TRADE_UNLOCK_PLAYER_LEVEL = 50
BeastsModule.SPECIAL_BEAST_TRADE_MIN_LEVEL = 45

-- 4 Evolutions = 5 Forms total (Stage 1 -> 2 at Lv 20, -> 3 at Lv 45, -> 4 at Lv 80, -> 5 at Lv 100)
BeastsModule.EVOLUTION_LEVELS = { 20, 45, 80, 100 }

BeastsModule.Starters = { "pebble_pup", "spark_kit", "slime_grub" }
BeastsModule.SpecialBeasts =
	{ "ember_drake", "glacier_stag", "volt_phoenix", "venom_hydra", "void_leviathan" }

BeastsModule.Species = {
	-- 3 Starter Beasts (IsSpecial = false)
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
				MinAffinity = 40,
				MinLevel = 20,
				RequiresCatalyst = false,
			},
		},
	},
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
		Evolutions = {},
	},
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
		Evolutions = {},
	},

	-- 5 Special Beasts (IsSpecial = true -> need Evolution Catalyst + Lv.45 to trade)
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
		Evolutions = {},
	},

	-- Wild PvE Opponents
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
		Evolutions = {},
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
		Evolutions = {},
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
		Evolutions = {},
	},
} :: { [string]: BeastSpeciesDef }

BeastsModule.SpeciesOrder = {
	"pebble_pup",
	"spark_kit",
	"slime_grub",
	"ember_drake",
	"glacier_stag",
	"volt_phoenix",
	"venom_hydra",
	"void_leviathan",
	"wild_sprout",
	"wild_ember",
	"wild_glacier",
}

-- PvE Stages: Stage 1 & 2 award your 2nd and 3rd beasts on first clear so a 1-starter player builds a full 3v3 squad!
BeastsModule.PvEStages = {
	{
		Stage = 1,
		Name = "Meadow Trial (1v1 -> Unlocks 2nd Beast!)",
		EnemySpeciesIds = { "wild_sprout" },
		RewardCoins = 45,
		RewardFullness = 25,
		RewardPlayerXP = 40,
		BonusBeastSpeciesId = "spark_kit",
	},
	{
		Stage = 2,
		Name = "Ember Duo (2v2 -> Unlocks 3rd Beast!)",
		EnemySpeciesIds = { "wild_sprout", "wild_ember" },
		RewardCoins = 75,
		RewardFullness = 40,
		RewardPlayerXP = 65,
		BonusBeastSpeciesId = "slime_grub",
	},
	{
		Stage = 3,
		Name = "Frost Den Trio (Full 3v3)",
		EnemySpeciesIds = { "wild_ember", "wild_sprout", "wild_glacier" },
		RewardCoins = 140,
		RewardFullness = 65,
		RewardPlayerXP = 110,
		BonusBeastSpeciesId = nil,
	},
} :: { PvEStageDef }

function BeastsModule.GetFullnessToNextLevel(level: number): number
	return math.max(1, level) * 25
end

function BeastsModule.GetNextEvolutionLevel(stage: number): number?
	return BeastsModule.EVOLUTION_LEVELS[stage]
end

function BeastsModule.GetPlayerXPToNextLevel(playerLevel: number): number
	return math.max(1, playerLevel) * 100
end

-- Fullness IS leveling/evolution progress!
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
