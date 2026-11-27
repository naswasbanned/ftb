--!strict

local Types = require("../Types")
local Moves = require("../Data/Moves")
local DamageCalc = require("./DamageCalc")

type BattleFighter = Types.BattleFighter
type BattleAction = Types.BattleAction

local AutoAI = {}

function AutoAI.ChooseAction(actor: BattleFighter, enemyTeam: { BattleFighter }): BattleAction
	local bestSlot = 1
	local bestTarget = 1
	local bestScore = -1e9

	-- Pick first alive target as safe fallback
	for i, foe in enemyTeam do
		if foe.HP > 0 then
			bestTarget = i
			break
		end
	end

	for slot, moveInst in actor.Moves do
		local def = Moves[moveInst.MoveId]
		if not def then
			continue
		end

		local cost = DamageCalc.GetEffectiveEnergyCost(actor, moveInst)
		if cost > actor.Energy then
			continue
		end

		if def.ShieldPercent and def.ShieldPercent > 0 then
			local hpRatio = actor.HP / math.max(1, actor.MaxHP)
			local score = if hpRatio < 0.45 then 95 else 18
			if score > bestScore then
				bestScore = score
				bestSlot = slot
			end
			continue
		end

		for targetIdx, foe in enemyTeam do
			if foe.HP <= 0 then
				continue
			end

			local expectedDmg, _, mult = DamageCalc.ComputeDamage(actor, foe, moveInst, 999)
			local score = expectedDmg * (if mult > 1 then 1.25 else 1.0)
			if expectedDmg >= foe.HP then
				score += 500 -- Lethal focus-fire priority
			end
			if def.LifestealPercent and (actor.HP / math.max(1, actor.MaxHP)) < 0.6 then
				score += 35
			end
			if def.EnergyGain > 0 and actor.Energy <= 1 then
				score += 20
			end

			if score > bestScore then
				bestScore = score
				bestSlot = slot
				bestTarget = targetIdx
			end
		end
	end

	return {
		Type = "Move",
		Slot = bestSlot,
		TargetIndex = bestTarget,
	}
end

return AutoAI
