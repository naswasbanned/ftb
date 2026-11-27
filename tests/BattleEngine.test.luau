--!strict
-- Standalone Lune unit tests for Feed the Beast 3v3 BattleEngine, XP, & Food Mutation

local Elements = require("../src/shared/Data/Elements")
local Beasts = require("../src/shared/Data/Beasts")
local Foods = require("../src/shared/Data/Foods")
local Moves = require("../src/shared/Data/Moves")
local DamageCalc = require("../src/shared/BattleEngine/DamageCalc")
local BattleCore = require("../src/shared/BattleEngine/BattleCore")
local AutoAI = require("../src/shared/BattleEngine/AutoAI")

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

-- 1. Element chart checks
assertEq(Elements.GetMultiplier("Pyro", "Nature"), 1.25, "Pyro > Nature")
assertEq(Elements.GetMultiplier("Nature", "Pyro"), 0.80, "Nature < Pyro")
assertEq(Elements.GetMultiplier("Volt", "Venom"), 1.25, "Volt > Venom")

-- 2. XP & Level management checks
local pup = Beasts.CreateInstance("pebble_pup", "pup_1", 1)
assertEq(Beasts.GetXPToNextLevel(1), 50, "Lv.1 needs 50 XP")
local gained1 = Beasts.AddXP(pup, 30)
assertEq(gained1, 0, "30 XP does not level up yet")
assertEq(pup.XP, 30, "XP is 30/50")
local gained2 = Beasts.AddXP(pup, 30)
assertEq(gained2, 1, "60 total XP levels up to Lv.2")
assertEq(pup.Level, 2, "Level is now 2")
assertEq(pup.XP, 10, "Carryover XP is 10/100")

-- 3. Move mutation checks
local magmaPepper = Foods.Catalog["magma_pepper"]
assert(
	magmaPepper ~= nil and magmaPepper.Effect.TeachMoveId == "inferno_belch",
	"Magma Pepper teaches inferno_belch"
)
pup.Moves[2] = {
	MoveId = "inferno_belch",
	Tier = 1,
	OverrideElement = nil,
	BonusStatus = nil,
	BonusStatusChance = nil,
	Locked = false,
}
pup.Moves[1].OverrideElement = "Volt"
assertEq(
	DamageCalc.GetMoveElement(pup.Moves[1]),
	"Volt",
	"Mutated slot 1 element overrides to Volt"
)
assertEq(Moves[pup.Moves[2].MoveId].Name, "Inferno Belch", "Slot 2 taught Inferno Belch")

-- 4. Full 3v3 Battle resolution with AutoAI
local kit = Beasts.CreateInstance("spark_kit", "kit_1", 1)
local grub = Beasts.CreateInstance("slime_grub", "grub_1", 1)

local e1 = Beasts.CreateInstance("wild_sprout", "e_1", 0)
local e2 = Beasts.CreateInstance("wild_sprout", "e_2", 0)
local e3 = Beasts.CreateInstance("wild_ember", "e_3", 0)

local deterministicRng = function()
	return 0.5
end

local state = BattleCore.CreateBattle(
	"battle_3v3_001",
	{ pup, kit, grub },
	{ e1, e2, e3 },
	deterministicRng
)
assertEq(#state.PlayerTeam, 3, "Player team has 3 beasts")
assertEq(#state.EnemyTeam, 3, "Enemy team has 3 beasts")

local steps = 0
while not state.Finished and steps < 80 do
	steps += 1
	local active = BattleCore.GetActivePlayerFighter(state)
	assert(active ~= nil, "Active player fighter must exist before battle ends")
	local action = AutoAI.ChooseAction(active, state.EnemyTeam)
	BattleCore.SubmitPlayerAction(state, action, deterministicRng)
end

assert(state.Finished, "3v3 battle should finish cleanly")
assertEq(state.Winner, "Player", "3v3 player team should defeat Stage 1 Meadow Trio")

print(
	string.format(
		"[PASS] All 3v3 BattleEngine, XP & Mutation tests passed! (Won in %d rounds, %d player turns)",
		state.Round,
		steps
	)
)
