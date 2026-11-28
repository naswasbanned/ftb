--!strict
-- Beast visual scale, tier names, and Cartoon Medieval archetype mapping (per design.md §6 & §15)
-- Values marked [ASSUMPTION] are centralized here as tweakable constants.

export type BeastArchetype =
	"BoarHound"
	| "StormLynx"
	| "SlimeCap"
	| "WingedDrake"
	| "StagGuardian"
	| "Cockatrice"
	| "CoiledWyrm"
	| "RoseThorn"

local BeastConfig = {}

-- Confirmed 1.0x -> 5.0x growth range (design.md §6.1)
-- [ASSUMPTION] Intermediate tier scales (2, 3, 4) are tweakable playtest values.
BeastConfig.TierNames = {
	[1] = "Hatchling",
	[2] = "Juvenile",
	[3] = "Adult",
	[4] = "Elder",
	[5] = "Titan",
}

BeastConfig.TierScales = {
	[1] = 1.0,
	[2] = 1.6,
	[3] = 2.4,
	[4] = 3.4,
	[5] = 5.0,
}

-- [ASSUMPTION] Compressed display scales so Titans look towering without overflowing 13-stud pens or 3v3 spacing.
-- Base unit scale is calibrated so Tier 1 (1.0x) is chunky & readable and Tier 5 (5.0x) is towering!
BeastConfig.BaseModelUnit = 0.76

function BeastConfig.GetTierScale(stage: number): number
	local clamped = math.clamp(math.floor(stage), 1, 5)
	return BeastConfig.TierScales[clamped] or 1.0
end

function BeastConfig.GetPlotScale(stage: number, level: number): number
	local tierScale = BeastConfig.GetTierScale(stage)
	-- Gentle level micro-growth within a tier + full 1.0x -> 5.0x tier leap (compressed slightly for pen fit)
	local penFactor = 1 + (tierScale - 1) * 0.42
	local lvMicro = 1 + math.min(0.14, math.max(0, level - 1) * 0.002)
	return BeastConfig.BaseModelUnit * penFactor * lvMicro
end

-- [ASSUMPTION, recommended in design.md §6.1] Battle compressed scale: 1 + (tierScale - 1) * 0.35
function BeastConfig.GetBattleScale(stage: number, level: number): number
	local tierScale = BeastConfig.GetTierScale(stage)
	local battleFactor = 1 + (tierScale - 1) * 0.35
	local lvMicro = 1 + math.min(0.10, math.max(0, level - 1) * 0.0015)
	return BeastConfig.BaseModelUnit * battleFactor * lvMicro
end

-- Maps every SpeciesId prefix / family in Beasts.luau to a distinct Cartoon Medieval 3D archetype!
local SPECIES_ARCHETYPE: { [string]: BeastArchetype } = {
	-- Starter Family 1: Pebble Pup -> Tusk Boar / Armored Hound
	pebble_pup = "BoarHound",
	cinder_hound = "BoarHound",
	glacier_wolf = "BoarHound",
	boulder_hound = "BoarHound",
	magma_fenrir = "BoarHound",
	boreal_alpha = "BoarHound",
	gaia_guardian = "BoarHound",
	caldera_sovereign = "BoarHound",
	permafrost_warden = "BoarHound",
	elder_colossus = "BoarHound",
	solar_behemoth = "BoarHound",
	aurora_titan = "BoarHound",
	world_root_apex = "BoarHound",

	-- Starter Family 2: Spark Kit -> Storm Lynx (agile horned/crested fanged beast)
	spark_kit = "StormLynx",
	tempest_lynx = "StormLynx",
	plasma_fox = "StormLynx",
	void_lynx = "StormLynx",
	storm_panther = "StormLynx",
	raijin_stalker = "StormLynx",
	thunder_emperor = "StormLynx",

	-- Starter Family 3: Slime Grub -> Bog Wraith / Maw Cap slime-shroom monster
	slime_grub = "SlimeCap",
	mire_drake = "SlimeCap",
	bloom_wyrm = "RoseThorn",
	plague_serpent = "SlimeCap",
	blight_basilisk = "SlimeCap",
	toxic_overlord = "SlimeCap",

	-- Special 1: Ember Drake -> Horned Winged Cartoon Dragon
	ember_drake = "WingedDrake",
	ember_wyvern = "WingedDrake",
	inferno_dragon = "WingedDrake",
	ashen_monarch = "WingedDrake",
	sunfire_god_drake = "WingedDrake",

	-- Special 2: Glacier Stag -> Antlered Armored Frost Guardian
	glacier_stag = "StagGuardian",
	frost_elk = "StagGuardian",
	glacier_monarch = "StagGuardian",
	absolute_zero_stag = "StagGuardian",
	celestial_winter = "StagGuardian",

	-- Special 3: Volt Phoenix -> Giant Plated Cockatrice / Thunder Bird
	volt_phoenix = "Cockatrice",
	storm_garuda = "Cockatrice",
	aether_phoenix = "Cockatrice",
	sky_sovereign_bird = "Cockatrice",
	zenith_thunderbird = "Cockatrice",

	-- Special 4 & 5: Venom Hydra & Void Leviathan -> Armored Coiled Thunder Wyrm
	venom_hydra = "CoiledWyrm",
	acid_hydra = "CoiledWyrm",
	abyss_hydra = "CoiledWyrm",
	venom_emperor = "CoiledWyrm",
	plague_leviathan = "CoiledWyrm",
	void_leviathan = "CoiledWyrm",
	rift_serpent = "CoiledWyrm",
	eclipse_wyrm = "CoiledWyrm",
	astral_devourer = "CoiledWyrm",
	singularity_apex = "CoiledWyrm",

	-- Wild PvE Opponents & Biome Bosses
	wild_sprout = "RoseThorn",
	wild_ember = "SlimeCap",
	wild_glacier = "BoarHound",
	wild_bramble_boar = "BoarHound",
	wild_bog_toad = "SlimeCap",
	wild_shadow_lynx = "StormLynx",
	wild_iron_cockatrice = "Cockatrice",
	wild_obsidian_drake = "WingedDrake",
	wild_frost_warden = "StagGuardian",
	wild_abyss_wyrm = "CoiledWyrm",
}

function BeastConfig.GetArchetype(speciesId: string): BeastArchetype
	return SPECIES_ARCHETYPE[speciesId] or "BoarHound"
end

return BeastConfig
