--!strict

local Types = require("../Types")
type BeastSpeciesDef = Types.BeastSpeciesDef
type BeastInstance = Types.BeastInstance
type MoveInstance = Types.MoveInstance
type PvEStageDef = Types.PvEStageDef

local BeastsModule = {}

BeastsModule.Starters = { "pebble_pup", "spark_kit", "slime_grub" }

BeastsModule.Species = {
	pebble_pup = {
		Id = "pebble_pup",
		Name = "Pebble Pup",
		Stage = 1,
		Element = "Nature",
		BaseStats = { HP = 115, ATK = 22, DEF = 24, SPD = 18, CRIT = 5 },
		StarterMoves = { "chomp", "titan_guard" },
		Color = { 120, 178, 112 },
		SizeScale = 1.0,
		Evolutions = {
			{
				TargetSpeciesId = "cinder_hound",
				RequiredElement = "Pyro",
				MinAffinity = 60,
				MinLevel = 5,
			},
		},
	},
	spark_kit = {
		Id = "spark_kit",
		Name = "Spark Kit",
		Stage = 1,
		Element = "Volt",
		BaseStats = { HP = 95, ATK = 26, DEF = 16, SPD = 28, CRIT = 8 },
		StarterMoves = { "spark_nip", "volt_rush" },
		Color = { 250, 212, 64 },
		SizeScale = 0.95,
		Evolutions = {},
	},
	slime_grub = {
		Id = "slime_grub",
		Name = "Slime Grub",
		Stage = 1,
		Element = "Venom",
		BaseStats = { HP = 130, ATK = 19, DEF = 26, SPD = 14, CRIT = 5 },
		StarterMoves = { "sludge_spit", "venom_burst" },
		Color = { 124, 212, 74 },
		SizeScale = 1.05,
		Evolutions = {},
	},

	-- Wild / PvE Species (Discoverable in Beastiary!)
	wild_sprout = {
		Id = "wild_sprout",
		Name = "Wild Sproutling",
		Stage = 1,
		Element = "Nature",
		BaseStats = { HP = 85, ATK = 16, DEF = 14, SPD = 15, CRIT = 4 },
		StarterMoves = { "chomp" },
		Color = { 90, 198, 92 },
		SizeScale = 0.9,
		Evolutions = {},
	},
	wild_ember = {
		Id = "wild_ember",
		Name = "Cinder Imp",
		Stage = 1,
		Element = "Pyro",
		BaseStats = { HP = 110, ATK = 23, DEF = 16, SPD = 21, CRIT = 6 },
		StarterMoves = { "chomp", "inferno_belch" },
		Color = { 235, 84, 48 },
		SizeScale = 1.0,
		Evolutions = {},
	},
	wild_glacier = {
		Id = "wild_glacier",
		Name = "Frost Cub",
		Stage = 2,
		Element = "Frost",
		BaseStats = { HP = 150, ATK = 27, DEF = 25, SPD = 19, CRIT = 6 },
		StarterMoves = { "chomp", "glacier_chomp", "titan_guard" },
		Color = { 96, 198, 255 },
		SizeScale = 1.25,
		Evolutions = {},
	},
} :: { [string]: BeastSpeciesDef }

BeastsModule.SpeciesOrder = {
	"pebble_pup",
	"spark_kit",
	"slime_grub",
	"wild_sprout",
	"wild_ember",
	"wild_glacier",
}

-- 3v3 PvE Stages
BeastsModule.PvEStages = {
	{
		Stage = 1,
		Name = "Meadow Trio (3v3)",
		EnemySpeciesIds = { "wild_sprout", "wild_sprout", "wild_ember" },
		RewardCoins = 45,
		RewardXP = 30,
	},
	{
		Stage = 2,
		Name = "Ember Pack (3v3)",
		EnemySpeciesIds = { "wild_ember", "wild_sprout", "wild_ember" },
		RewardCoins = 80,
		RewardXP = 55,
	},
	{
		Stage = 3,
		Name = "Frost Den Bosses (3v3)",
		EnemySpeciesIds = { "wild_ember", "wild_glacier", "wild_glacier" },
		RewardCoins = 140,
		RewardXP = 95,
	},
} :: { PvEStageDef }

function BeastsModule.GetXPToNextLevel(level: number): number
	return math.max(1, level) * 50
end

function BeastsModule.AddXP(beast: BeastInstance, xpGain: number): number
	if xpGain <= 0 then
		return 0
	end
	beast.XP += xpGain
	local levelsGained = 0
	while beast.XP >= BeastsModule.GetXPToNextLevel(beast.Level) do
		beast.XP -= BeastsModule.GetXPToNextLevel(beast.Level)
		beast.Level += 1
		levelsGained += 1
		beast.Stats.HP += 6
		beast.Stats.ATK += 2
		beast.Stats.DEF += 2
		beast.Stats.SPD += 1
	end
	return levelsGained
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
		XP = 0,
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
		Mutations = {},
		Fullness = 0,
		MaxFullness = 10,
		Favorite = false,
		OriginalOwnerId = ownerId,
	}
end

return BeastsModule
