--!strict

local Types = require("../Types")
local Moves = require("../Data/Moves")
local DamageCalc = require("./DamageCalc")

type BattleFighter = Types.BattleFighter
type BattleAction = Types.BattleAction

local AutoAI = {}

-- Picks a sequence of moves (at most 1 per living beast) spending from shared teamEnergy!
function AutoAI.ChooseNextTeamMove(
	ownTeam: { BattleFighter },
	enemyTeam: { BattleFighter },
	teamEnergy: number
): BattleAction?
	if teamEnergy <= 0 then
		return nil
	end

	local bestActorSlot: number? = nil
	local bestMoveSlot = 1
	local bestTarget = 1
	local bestScore = -1e9

	for actorSlot, actor in ownTeam do
		if actor.HP <= 0 or actor.HasActedThisTurn then
			continue
		end

		-- Skip stunned fighters
		local stunned = false
		for _, st in actor.Statuses do
			if st.Type == "Stun" then
				stunned = true
				break
			end
		end
		if stunned then
			continue
		end

		for moveSlot, moveInst in actor.Moves do
			local def = Moves[moveInst.MoveId]
			if not def then
				continue
			end
			local cost = DamageCalc.GetEffectiveEnergyCost(actor, moveInst)
			if cost > teamEnergy then
				continue
			end

			if def.ShieldPercent and def.ShieldPercent > 0 then
				local hpRatio = actor.HP / math.max(1, actor.MaxHP)
				local score = if hpRatio < 0.48 then 90 else 15
				if score > bestScore then
					bestScore = score
					bestActorSlot = actorSlot
					bestMoveSlot = moveSlot
					bestTarget = 1
				end
				continue
			end

			for targetIdx, foe in enemyTeam do
				if foe.HP <= 0 then
					continue
				end
				local expectedDmg, _, mult = DamageCalc.ComputeDamage(actor, foe, moveInst, 999)
				-- Score efficiency per energy point + lethal bonus
				local score = (expectedDmg / math.max(1, cost)) * (if mult > 1 then 1.25 else 1.0)
				if expectedDmg >= foe.HP then
					score += 500
				end
				if def.LifestealPercent and (actor.HP / math.max(1, actor.MaxHP)) < 0.65 then
					score += 30
				end
				if score > bestScore then
					bestScore = score
					bestActorSlot = actorSlot
					bestMoveSlot = moveSlot
					bestTarget = targetIdx
				end
			end
		end
	end

	if not bestActorSlot then
		return nil
	end

	return {
		Type = "Move",
		ActorSlot = bestActorSlot,
		MoveSlot = bestMoveSlot,
		TargetIndex = bestTarget,
	}
end

return AutoAI
