--!strict
-- Standalone Lune unit tests for Step 1 & Step 2 Progression Systems:
-- Branching Diet Evolution (Lv.20/45/80/100), Special Beast Catalysts, ShopCatalog, and Pre-Battle Treatments.

local Beasts = require("../src/shared/Data/Beasts")
local ShopCatalog = require("../src/shared/Data/ShopCatalog")
local BattleCore = require("../src/shared/BattleEngine/BattleCore")

local function assertEq(actual: any, expected: any, label: string)
	if actual ~= expected then
		error(
			string.format(
				"[FAIL] %s: expected %s, got %s",
				label,
				tostring(expected),
				tostring(actual)
			)
		)
	end
end

-- 1. Starter Branching Diet Affinity Evolution (Lv.20)
local pupPyro = Beasts.CreateInstance("pebble_pup", "pup_pyro", 1)
pupPyro.Level = 19
local tooEarly = Beasts.CheckEvolution(pupPyro, 0)
assertEq(tooEarly.CanEvolve, false, "Lv.19 Pebble Pup cannot evolve yet")

pupPyro.Level = 20
pupPyro.DietAffinity.Pyro = 25
local evoPyro = Beasts.CheckEvolution(pupPyro, 0)
assertEq(evoPyro.CanEvolve, true, "Lv.20 Pebble Pup with Pyro>=25 can evolve")
assertEq(evoPyro.TargetSpeciesId, "cinder_hound", "Pyro diet branches to Cinder Hound")
assertEq(evoPyro.RequiresCatalyst, false, "Starter evolution needs no Catalyst")

local pupFrost = Beasts.CreateInstance("pebble_pup", "pup_frost", 1)
pupFrost.Level = 20
pupFrost.DietAffinity.Frost = 30
local evoFrost = Beasts.CheckEvolution(pupFrost, 0)
assertEq(evoFrost.TargetSpeciesId, "glacier_wolf", "Frost diet branches to Glacier Wolf")

local pupBalanced = Beasts.CreateInstance("pebble_pup", "pup_bal", 1)
pupBalanced.Level = 20
local evoBal = Beasts.CheckEvolution(pupBalanced, 0)
assertEq(evoBal.TargetSpeciesId, "boulder_hound", "Balanced diet evolves to Boulder Hound")

local kitVoid = Beasts.CreateInstance("spark_kit", "kit_void", 1)
kitVoid.Level = 20
kitVoid.DietAffinity.Void = 28
assertEq(
	Beasts.CheckEvolution(kitVoid, 0).TargetSpeciesId,
	"void_lynx",
	"Spark Kit + Void diet branches to Void Lynx"
)

local grubNature = Beasts.CreateInstance("slime_grub", "grub_nat", 1)
grubNature.Level = 20
grubNature.DietAffinity.Nature = 25
assertEq(
	Beasts.CheckEvolution(grubNature, 0).TargetSpeciesId,
	"bloom_wyrm",
	"Slime Grub + Nature diet branches to Bloom Wyrm"
)

-- 2. Full 5-Stage Evolution Chain Verification (Lv.20 -> 45 -> 80 -> 100 -> Apex)
local expectedLevels = { 20, 45, 80, 100 }
local function verifyFiveStageChain(startId: string, needsCatalyst: boolean)
	local inst = Beasts.CreateInstance(startId, "chain_" .. startId, 1)
	for stepIdx, reqLv in expectedLevels do
		inst.Level = reqLv
		if needsCatalyst then
			local blocked = Beasts.CheckEvolution(inst, 0)
			assertEq(
				blocked.CanEvolve,
				false,
				startId .. " stage " .. stepIdx .. " requires Catalyst"
			)
			assertEq(blocked.RequiresCatalyst, true, startId .. " flags RequiresCatalyst")
		end
		local ok = Beasts.CheckEvolution(inst, if needsCatalyst then 1 else 0)
		assertEq(ok.CanEvolve, true, startId .. " evolves at Lv." .. reqLv)
		assert(
			ok.TargetSpeciesId ~= nil and Beasts.Species[ok.TargetSpeciesId] ~= nil,
			"Target species exists for " .. startId
		)
		local nextSp = Beasts.Species[ok.TargetSpeciesId :: string]
		inst.SpeciesId = nextSp.Id
		inst.Stage = nextSp.Stage
		assertEq(inst.Stage, stepIdx + 1, startId .. " reached Stage " .. (stepIdx + 1))
	end

	-- Stage 5 Apex should have no further evolutions
	local apex = Beasts.CheckEvolution(inst, 5)
	assertEq(apex.CanEvolve, false, startId .. " Stage 5 Apex cannot evolve further")
end

for _, starterId in Beasts.Starters do
	verifyFiveStageChain(starterId, false)
end
for _, specialId in Beasts.SpecialBeasts do
	verifyFiveStageChain(specialId, true)
end

-- 3. ShopCatalog Integrity Checks (Coin Pens, Biome Eggs, Event Beast Dispenser)
assertEq(ShopCatalog.MAX_COIN_PENS, 2, "Max 2 Coin Pens (Pens 4 & 5)")
assertEq(ShopCatalog.COIN_PEN_PRICES[1], 300, "Pen #4 costs 300 Coins")
assertEq(ShopCatalog.COIN_PEN_PRICES[2], 600, "Pen #5 costs 600 Coins")

for _, eggId in ShopCatalog.EggOrder do
	local egg = ShopCatalog.Eggs[eggId]
	assert(egg ~= nil and #egg.Pool > 0, "Egg exists with non-empty pool: " .. eggId)
	for _, entry in egg.Pool do
		local sp = Beasts.Species[entry.SpeciesId]
		assert(sp ~= nil, "Egg pool species exists: " .. entry.SpeciesId)
		if eggId == "abyssal_egg" then
			assertEq(sp.IsSpecial, true, "Abyssal Egg contains 100% Special Beasts: " .. sp.Id)
		end
	end
end

for _, entry in ShopCatalog.EventBeastPool do
	assert(Beasts.Species[entry.SpeciesId] ~= nil, "Event pool species exists: " .. entry.SpeciesId)
end
for _, entry in ShopCatalog.EventSpecialPool do
	local sp = Beasts.Species[entry.SpeciesId]
	assert(
		sp ~= nil and sp.IsSpecial,
		"Event pity pool contains 100% Special Beasts: " .. entry.SpeciesId
	)
end

-- 4. Special Beast Pre-Battle Treatments (ComputeTreatmentTotals + BattleCore integration)
local activeTreatments = {
	{ TreatmentId = "fury_tonic", BattlesLeft = 3 },
	{ TreatmentId = "iron_salve", BattlesLeft = 2 },
	{ TreatmentId = "swift_elixir", BattlesLeft = 0 }, -- expired: must contribute 0!
}
local totals = ShopCatalog.ComputeTreatmentTotals(activeTreatments)
assertEq(totals.HP, 25, "Iron Salve adds +25 HP")
assertEq(totals.ATK, 10, "Fury Tonic adds +10 ATK")
assertEq(totals.DEF, 10, "Iron Salve adds +10 DEF")
assertEq(totals.SPD, 0, "Expired Swift Elixir adds 0 SPD")
assertEq(totals.CRIT, 0, "Expired Swift Elixir adds 0 CRIT")

local hero = Beasts.CreateInstance("pebble_pup", "hero_treat", 1)
local foe = Beasts.CreateInstance("wild_sprout", "foe_treat", 0)
local boostedBattle = BattleCore.CreateBattle("treat_test", { hero }, { foe }, activeTreatments)
local f = boostedBattle.PlayerTeam[1]
assertEq(f.MaxHP, hero.Stats.HP + 25, "BattleCore applies treatment MaxHP")
assertEq(f.ATK, hero.Stats.ATK + 10, "BattleCore applies treatment ATK")
assertEq(f.DEF, hero.Stats.DEF + 10, "BattleCore applies treatment DEF")
assertEq(boostedBattle.EnemyTeam[1].ATK, foe.Stats.ATK, "Enemy team does not get player treatments")

print(
	"[PASS] All Step 1 & Step 2 Progression tests passed! (Branching Evos, 5-Stage Chains, Catalysts, ShopCatalog, Treatments)"
)
