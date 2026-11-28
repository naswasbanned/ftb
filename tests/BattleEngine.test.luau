--!strict
-- Standalone Lune unit tests for Feed the Beast v2.0 Team-Turn 3v3 BattleEngine, Shared 5 Energy & Lv.100 Fullness

local Elements = require("../src/shared/Data/Elements")
local Beasts = require("../src/shared/Data/Beasts")
local Foods = require("../src/shared/Data/Foods")
local Moves = require("../src/shared/Data/Moves")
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

-- 1. Element matchups
assertEq(Elements.GetMultiplier("Pyro", "Nature"), 1.25, "Pyro > Nature")
assertEq(Elements.GetMultiplier("Volt", "Venom"), 1.25, "Volt > Venom")

-- 2. Fullness = Leveling up to Lv.100 & Evolution Milestones (20, 45, 80, 100)
local pup = Beasts.CreateInstance("pebble_pup", "pup_1", 1)
assertEq(Beasts.GetNextEvolutionLevel(1), 20, "Stage 1 evolves at Lv.20")
assertEq(Beasts.GetNextEvolutionLevel(2), 45, "Stage 2 evolves at Lv.45")
assertEq(Beasts.GetNextEvolutionLevel(3), 80, "Stage 3 evolves at Lv.80")
assertEq(Beasts.GetNextEvolutionLevel(4), 100, "Stage 4 evolves at Lv.100")
assertEq(Beasts.GetFullnessToNextLevel(1), 25, "Lv.1 needs 25 Fullness")
local gained = Beasts.AddFullness(pup, 30)
assertEq(gained, 1, "30 Fullness levels up Lv.1 -> Lv.2")
assertEq(pup.Level, 2, "Level is 2")
assertEq(pup.Fullness, 5, "Carryover Fullness is 5")

-- 3. Food scaling & rarity role checks
local apple = Foods.Catalog["crunchy_apple"]
assert(
	apple ~= nil and not apple.NeedsMoveSlot and apple.Effect.StatDeltas.HP == 0.5,
	"Common food uses 0.1-3.0 stat scaling only"
)
local magmaPepper = Foods.Catalog["magma_pepper"]
assertEq(magmaPepper.Rarity, "Epic", "Magma Pepper is Epic and teaches a move")
local voidDonut = Foods.Catalog["void_donut"]
assertEq(voidDonut.Rarity, "Mythic", "Void Donut is Mythic and teaches Ultimate")
assertEq(
	Moves[voidDonut.Effect.TeachMoveId :: string].Kind,
	"Ultimate",
	"Mythic food teaches Ultimate move"
)

-- 4. Team-Turn 3v3 Battle with Shared 5 Energy!
local kit = Beasts.CreateInstance("spark_kit", "kit_1", 1)
local grub = Beasts.CreateInstance("slime_grub", "grub_1", 1)
local e1 = Beasts.CreateInstance("wild_sprout", "e_1", 0)
local e2 = Beasts.CreateInstance("wild_ember", "e_2", 0)
local e3 = Beasts.CreateInstance("wild_glacier", "e_3", 0)

local state = BattleCore.CreateBattle("v2_team_turn", { pup, kit, grub }, { e1, e2, e3 })
assertEq(state.TeamEnergy, 5, "Team starts with 5 Shared Energy")
assertEq(state.ActiveSide, "Player", "Player goes first")

-- Beast 1 acts once -> cannot act twice in the same turn!
local ok1 = BattleCore.SubmitPlayerAction(
	state,
	{ Type = "Move", ActorSlot = 1, MoveSlot = 1, TargetIndex = 1 },
	function()
		return 0.5
	end
)
assert(ok1, "Beast 1 first move succeeds")
assertEq(state.TeamEnergy, 4, "Shared energy decreased from 5 -> 4")
assert(state.PlayerTeam[1].HasActedThisTurn, "Beast 1 marked acted")

local okRepeat = BattleCore.SubmitPlayerAction(
	state,
	{ Type = "Move", ActorSlot = 1, MoveSlot = 1, TargetIndex = 1 },
	function()
		return 0.5
	end
)
assert(not okRepeat, "Beast 1 cannot act twice on same team turn")

-- Finish the 3v3 battle using AutoAI team turns
local turns = 0
while not state.Finished and turns < 30 do
	turns += 1
	while not state.Finished do
		local aiAction =
			AutoAI.ChooseNextTeamMove(state.PlayerTeam, state.EnemyTeam, state.TeamEnergy)
		if aiAction then
			BattleCore.SubmitPlayerAction(state, aiAction, function()
				return 0.5
			end)
		else
			BattleCore.SubmitPlayerAction(state, { Type = "EndTurn" }, function()
				return 0.5
			end)
			break
		end
	end
end

assert(state.Finished, "3v3 Team-Turn battle concludes cleanly")
assertEq(state.Winner, "Player", "Player 3v3 team wins")

print(
	string.format(
		"[PASS] All v2.0 Team-Turn 3v3, Shared 5 Energy & Lv.100 Fullness tests passed! (Won in %d team turns)",
		state.TurnNumber
	)
)
