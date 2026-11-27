--!strict

local Types = require("../Types")
local Elements = require("../Data/Elements")
local Moves = require("../Data/Moves")

type BattleFighter = Types.BattleFighter
type MoveInstance = Types.MoveInstance
type ElementType = Types.ElementType

local DamageCalc = {}

local function hasStatus(fighter: BattleFighter, statusType: Types.StatusType): Types.ActiveStatus?
	for _, st in fighter.Statuses do
		if st.Type == statusType then
			return st
		end
	end
	return nil
end

local function hasTrait(fighter: BattleFighter, traitId: string): boolean
	for _, t in fighter.Traits do
		if t == traitId then
			return true
		end
	end
	return false
end

function DamageCalc.GetMoveElement(moveInst: MoveInstance): ElementType
	if moveInst.OverrideElement then
		return moveInst.OverrideElement
	end
	local def = Moves[moveInst.MoveId]
	return def.Element
end

function DamageCalc.GetEffectiveEnergyCost(fighter: BattleFighter, moveInst: MoveInstance): number
	local def = Moves[moveInst.MoveId]
	if def.EnergyCost <= 0 then
		return 0
	end
	local shockPenalty = if hasStatus(fighter, "Shock") then 1 else 0
	return def.EnergyCost + shockPenalty
end

function DamageCalc.ComputeDamage(
	attacker: BattleFighter,
	defender: BattleFighter,
	moveInst: MoveInstance,
	critRoll: number -- 0..100
): (number, boolean, number)
	local def = Moves[moveInst.MoveId]
	if def.Power <= 0 then
		return 0, false, 1.0
	end

	local tierMult = 1 + (math.max(1, moveInst.Tier) - 1) * 0.15
	local atkStat = attacker.ATK
	if hasStatus(attacker, "Burn") then
		atkStat *= 0.90
	end

	local defStat = math.max(1, defender.DEF)
	local base = def.Power * tierMult * (atkStat / (atkStat + defStat * 0.75))

	-- Poison stack bonus (e.g. Venom Burst)
	if def.BonusPerPoisonStack then
		local poison = hasStatus(defender, "Poison")
		if poison then
			base *= (1 + def.BonusPerPoisonStack * poison.Stacks)
		end
	end

	local moveElement = DamageCalc.GetMoveElement(moveInst)
	local effectiveness = Elements.GetMultiplier(moveElement, defender.Element)
	base *= effectiveness

	-- Iron Gut passive trait reduces non-super-effective hits
	if effectiveness <= 1.0 and hasTrait(defender, "iron_gut") then
		base *= 0.88
	end

	local isCrit = critRoll <= attacker.CRIT
	if isCrit then
		base *= 1.5
	end

	local finalDamage = math.max(1, math.floor(base + 0.5))
	return finalDamage, isCrit, effectiveness
end

return DamageCalc
