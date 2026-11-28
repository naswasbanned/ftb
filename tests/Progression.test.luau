--!strict
-- Standalone Lune unit tests for Step 1 & Step 2 Progression Systems:
-- Branching Diet Evolution (Lv.20/45/80/100), Special Beast Catalysts, ShopCatalog, and Pre-Battle Treatments.

local Beasts = require("../src/shared/Data/Beasts")
local Foods = require("../src/shared/Data/Foods")
local Moves = require("../src/shared/Data/Moves")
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

-- 5. Step 6 Content Expansion Checks: 45+ Mystery Foods (49) & 5 PvE Biomes (15 Stages + Stars)
assert(#Foods.OrderedIds >= 45, "Expected at least 45 Mystery Foods, got " .. #Foods.OrderedIds)
local rarityCounts: { [string]: number } = {}
local elementShiftCount = 0
local cosmeticFoodCount = 0
for _, foodId in Foods.OrderedIds do
	local fDef = Foods.Catalog[foodId]
	assert(fDef ~= nil, "Food exists in Catalog: " .. foodId)
	rarityCounts[fDef.Rarity] = (rarityCounts[fDef.Rarity] or 0) + 1
	if fDef.Effect.TeachMoveId then
		assert(
			Moves[fDef.Effect.TeachMoveId] ~= nil,
			"Food TeachMoveId exists in Moves: " .. fDef.Effect.TeachMoveId
		)
		assertEq(fDef.NeedsMoveSlot, true, "Move-teaching food requires move slot: " .. foodId)
	end
	if fDef.Effect.MutateElement then
		elementShiftCount += 1
		assertEq(fDef.NeedsMoveSlot, true, "Element shift food requires move slot: " .. foodId)
	end
	if fDef.IsCosmeticFunFood then
		cosmeticFoodCount += 1
	end
end
for _, rw in Foods.RarityWeights do
	assert(
		(rarityCounts[rw.Rarity] or 0) >= 2,
		"Every rarity tier has >= 2 foods: " .. tostring(rw.Rarity)
	)
end
assert(elementShiftCount >= 4, "At least 4 Element Shift Prism dishes exist")
assert(cosmeticFoodCount >= 6, "At least 6 Fun Cosmetic dishes exist")

-- Verify 5 PvE Zones & 15 Stages with Boss Catalysts & Enemy Scaling & 1-3 Stars
assertEq(#Beasts.PvEZones, 5, "5 PvE Biome Zones exist")
assertEq(#Beasts.PvEStages, 15, "15 PvE Stages exist (3 per zone)")
for idx, st in Beasts.PvEStages do
	assertEq(st.Stage, idx, "Stage index matches order: " .. idx)
	assert(
		#st.EnemySpeciesIds >= 1 and #st.EnemySpeciesIds <= 3,
		"Valid enemy count on stage " .. idx
	)
	for _, eid in st.EnemySpeciesIds do
		assert(Beasts.Species[eid] ~= nil, "Enemy species exists: " .. eid)
	end
	if st.StageInZone == 3 then
		assertEq(st.IsBoss, true, "Stage 3 of each zone is a Biome Boss: stage " .. idx)
		assertEq(st.DropsCatalyst, true, "Biome Boss drops Catalyst: stage " .. idx)
	end
end

local scaledEnemy = Beasts.CreateInstance("wild_obsidian_drake", "test_scale", 0)
local baseHP = scaledEnemy.Stats.HP
Beasts.ScaleInstanceToLevel(scaledEnemy, 48)
assertEq(scaledEnemy.Level, 48, "ScaleInstanceToLevel sets enemy level")
assert(scaledEnemy.Stats.HP > baseHP + 100, "ScaleInstanceToLevel boosts enemy HP")

assertEq(Beasts.CalculatePvEStars(3, 3, 5), 3, "0 deaths in <=8 turns = 3 stars")
assertEq(Beasts.CalculatePvEStars(2, 3, 7), 2, "2/3 alive = 2 stars")
assertEq(Beasts.CalculatePvEStars(1, 3, 12), 1, "1/3 alive in 12 turns = 1 star")

print(
	string.format(
		"[PASS] All Progression & Step 6 tests passed! (%d Foods, %d Moves, %d Zones, %d PvE Stages)",
		#Foods.OrderedIds,
		18,
		#Beasts.PvEZones,
		#Beasts.PvEStages
	)
)
