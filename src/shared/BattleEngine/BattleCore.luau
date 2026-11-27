--!strict

local Types = require("../Types")
local Beasts = require("../Data/Beasts")
local Moves = require("../Data/Moves")
local DamageCalc = require("./DamageCalc")
local AutoAI = require("./AutoAI")

type BeastInstance = Types.BeastInstance
type BattleFighter = Types.BattleFighter
type BattleState = Types.BattleState
type BattleAction = Types.BattleAction
type TurnEvent = Types.TurnEvent
type TurnOrderEntry = Types.TurnOrderEntry
type StatusType = Types.StatusType

local BattleCore = {}

local function cloneMoves(moves: { Types.MoveInstance }): { Types.MoveInstance }
	local out: { Types.MoveInstance } = {}
	for _, m in moves do
		table.insert(out, {
			MoveId = m.MoveId,
			Tier = m.Tier,
			OverrideElement = m.OverrideElement,
			BonusStatus = m.BonusStatus,
			BonusStatusChance = m.BonusStatusChance,
			Locked = m.Locked,
		})
	end
	return out
end

function BattleCore.CreateFighter(
	beast: BeastInstance,
	side: "Player" | "Enemy",
	slotIndex: number
): BattleFighter
	local species = Beasts.Species[beast.SpeciesId]
	return {
		Uid = beast.Uid,
		SlotIndex = slotIndex,
		Side = side,
		Name = beast.Nickname or species.Name,
		SpeciesId = beast.SpeciesId,
		Level = beast.Level,
		Element = species.Element,
		MaxHP = beast.Stats.HP,
		HP = beast.Stats.HP,
		ATK = beast.Stats.ATK,
		DEF = beast.Stats.DEF,
		SPD = beast.Stats.SPD,
		CRIT = beast.Stats.CRIT,
		Energy = 2,
		MaxEnergy = 5,
		Moves = cloneMoves(beast.Moves),
		Traits = table.clone(beast.Traits),
		Mutations = table.clone(beast.Mutations),
		Statuses = {},
		StunImmuneTurns = 0,
	}
end

local function getEffectiveSpeed(fighter: BattleFighter): number
	local spd = fighter.SPD
	for _, st in fighter.Statuses do
		if st.Type == "Frostbite" then
			spd *= 0.75
		end
	end
	return spd
end

local function getTeam(state: BattleState, side: "Player" | "Enemy"): { BattleFighter }
	return if side == "Player" then state.PlayerTeam else state.EnemyTeam
end

local function hasAlive(team: { BattleFighter }): boolean
	for _, f in team do
		if f.HP > 0 then
			return true
		end
	end
	return false
end

local function firstAliveIndex(team: { BattleFighter }): number?
	for i, f in team do
		if f.HP > 0 then
			return i
		end
	end
	return nil
end

local function buildRoundQueue(state: BattleState): { TurnOrderEntry }
	local entries: { { Entry: TurnOrderEntry, Speed: number, Tie: number } } = {}

	for i, f in state.PlayerTeam do
		if f.HP > 0 then
			table.insert(entries, {
				Entry = { Side = "Player", SlotIndex = i },
				Speed = getEffectiveSpeed(f),
				Tie = 100 - i, -- Slight player priority on exact speed tie
			})
		end
	end

	for i, f in state.EnemyTeam do
		if f.HP > 0 then
			table.insert(entries, {
				Entry = { Side = "Enemy", SlotIndex = i },
				Speed = getEffectiveSpeed(f),
				Tie = 50 - i,
			})
		end
	end

	table.sort(entries, function(a, b)
		if a.Speed == b.Speed then
			return a.Tie > b.Tie
		end
		return a.Speed > b.Speed
	end)

	local queue: { TurnOrderEntry } = {}
	for _, item in entries do
		table.insert(queue, item.Entry)
	end
	return queue
end

local function applyStatus(
	target: BattleFighter,
	statusType: StatusType,
	events: { TurnEvent },
	shieldAmount: number?
)
	if statusType == "Stun" and target.StunImmuneTurns > 0 then
		return
	end

	for _, existing in target.Statuses do
		if existing.Type == statusType then
			if statusType == "Poison" then
				existing.Stacks = math.min(3, existing.Stacks + 1)
				existing.TurnsLeft = 3
			elseif statusType == "Shield" then
				existing.ShieldAmount = math.max(existing.ShieldAmount or 0, shieldAmount or 0)
				existing.TurnsLeft = 2
			else
				existing.TurnsLeft = if statusType == "Burn" then 3 else 2
			end
			return
		end
	end

	local duration = if statusType == "Burn" or statusType == "Poison"
		then 3
		elseif statusType == "Stun" then 1
		else 2

	table.insert(target.Statuses, {
		Type = statusType,
		TurnsLeft = duration,
		Stacks = 1,
		ShieldAmount = shieldAmount,
	})

	table.insert(events, {
		ActorSide = target.Side,
		ActorSlot = target.SlotIndex,
		Kind = "StatusApplied",
		Message = string.format("%s is afflicted with %s!", target.Name, statusType),
	})
end

local function dealDamage(target: BattleFighter, amount: number): number
	local remaining = amount
	for i = #target.Statuses, 1, -1 do
		local st = target.Statuses[i]
		if st.Type == "Shield" and st.ShieldAmount and st.ShieldAmount > 0 then
			local absorbed = math.min(st.ShieldAmount, remaining)
			st.ShieldAmount -= absorbed
			remaining -= absorbed
			if st.ShieldAmount <= 0 then
				table.remove(target.Statuses, i)
			end
		end
	end
	local actual = math.min(target.HP, remaining)
	target.HP = math.max(0, target.HP - actual)
	return actual
end

local function isStunned(fighter: BattleFighter): boolean
	for _, st in fighter.Statuses do
		if st.Type == "Stun" then
			return true
		end
	end
	return false
end

local function tickFighterStatuses(fighter: BattleFighter, events: { TurnEvent })
	if fighter.HP <= 0 then
		return
	end
	if fighter.StunImmuneTurns > 0 then
		fighter.StunImmuneTurns -= 1
	end

	for i = #fighter.Statuses, 1, -1 do
		local st = fighter.Statuses[i]
		if st.Type == "Burn" then
			local dmg = math.max(1, math.floor(fighter.MaxHP * 0.08))
			dealDamage(fighter, dmg)
			table.insert(events, {
				ActorSide = fighter.Side,
				ActorSlot = fighter.SlotIndex,
				Kind = "StatusTick",
				Damage = dmg,
				Message = string.format("%s took %d Burn damage!", fighter.Name, dmg),
			})
		elseif st.Type == "Poison" then
			local dmg = math.max(1, math.floor(fighter.MaxHP * 0.05 * st.Stacks))
			dealDamage(fighter, dmg)
			table.insert(events, {
				ActorSide = fighter.Side,
				ActorSlot = fighter.SlotIndex,
				Kind = "StatusTick",
				Damage = dmg,
				Message = string.format("%s took %d Poison damage!", fighter.Name, dmg),
			})
		end

		st.TurnsLeft -= 1
		if st.TurnsLeft <= 0 then
			if st.Type == "Stun" then
				fighter.StunImmuneTurns = 1
			end
			table.remove(fighter.Statuses, i)
		end
	end

	if fighter.HP <= 0 then
		table.insert(events, {
			ActorSide = fighter.Side,
			ActorSlot = fighter.SlotIndex,
			Kind = "KO",
			Message = string.format("%s was knocked out by status effects!", fighter.Name),
		})
	end
end

local function checkWinCondition(state: BattleState, events: { TurnEvent }): boolean
	if not hasAlive(state.EnemyTeam) then
		state.Finished = true
		state.Winner = "Player"
		state.ActiveActor = nil
		table.insert(events, {
			ActorSide = "Player",
			Kind = "KO",
			Message = "All enemy beasts knocked out! Victory!",
		})
		return true
	end
	if not hasAlive(state.PlayerTeam) then
		state.Finished = true
		state.Winner = "Enemy"
		state.ActiveActor = nil
		table.insert(events, {
			ActorSide = "Enemy",
			Kind = "KO",
			Message = "All your beasts were knocked out! Defeat!",
		})
		return true
	end
	return false
end

local function executeFighterAction(
	state: BattleState,
	actor: BattleFighter,
	action: BattleAction,
	rng: () -> number,
	events: { TurnEvent }
)
	if actor.HP <= 0 then
		return
	end

	if isStunned(actor) then
		table.insert(events, {
			ActorSide = actor.Side,
			ActorSlot = actor.SlotIndex,
			Kind = "Stunned",
			Message = string.format("%s is Stunned and misses its turn!", actor.Name),
		})
		return
	end

	local opposingSide: "Player" | "Enemy" = if actor.Side == "Player" then "Enemy" else "Player"
	local opposingTeam = getTeam(state, opposingSide)

	local targetIdx = action.TargetIndex
	if not targetIdx or not opposingTeam[targetIdx] or opposingTeam[targetIdx].HP <= 0 then
		targetIdx = firstAliveIndex(opposingTeam)
	end
	if not targetIdx then
		return
	end
	local defender = opposingTeam[targetIdx]

	local slot = action.Slot or 1
	local moveInst = actor.Moves[slot] or actor.Moves[1]
	local moveDef = Moves[moveInst.MoveId]
	local cost = DamageCalc.GetEffectiveEnergyCost(actor, moveInst)

	if cost > actor.Energy then
		moveInst = actor.Moves[1]
		moveDef = Moves[moveInst.MoveId]
		cost = DamageCalc.GetEffectiveEnergyCost(actor, moveInst)
	end

	actor.Energy = math.clamp(actor.Energy - cost + moveDef.EnergyGain, 0, actor.MaxEnergy)

	if moveDef.ShieldPercent and moveDef.ShieldPercent > 0 then
		local shieldAmt = math.floor(actor.MaxHP * moveDef.ShieldPercent + 0.5)
		applyStatus(actor, "Shield", events, shieldAmt)
		table.insert(events, {
			ActorSide = actor.Side,
			ActorSlot = actor.SlotIndex,
			Kind = "Shield",
			MoveName = moveDef.Name,
			Message = string.format(
				"%s used %s (+%d Shield)!",
				actor.Name,
				moveDef.Name,
				shieldAmt
			),
		})
		return
	end

	local dmg, isCrit, effectiveness =
		DamageCalc.ComputeDamage(actor, defender, moveInst, rng() * 100)
	local dealt = dealDamage(defender, dmg)

	local effLabel = if effectiveness > 1
		then " (Super!)"
		elseif effectiveness < 1 then " (Resist)"
		else ""
	local critLabel = if isCrit then " CRIT!" else ""

	table.insert(events, {
		ActorSide = actor.Side,
		ActorSlot = actor.SlotIndex,
		TargetSlot = defender.SlotIndex,
		Kind = "Move",
		MoveName = moveDef.Name,
		Damage = dmg,
		IsCrit = isCrit,
		Effectiveness = effectiveness,
		Message = string.format(
			"%s -> %s with %s for %d dmg!%s%s",
			actor.Name,
			defender.Name,
			moveDef.Name,
			dmg,
			critLabel,
			effLabel
		),
	})

	if moveDef.LifestealPercent and dealt > 0 then
		local healAmt = math.max(1, math.floor(dealt * moveDef.LifestealPercent + 0.5))
		actor.HP = math.min(actor.MaxHP, actor.HP + healAmt)
		table.insert(events, {
			ActorSide = actor.Side,
			ActorSlot = actor.SlotIndex,
			Kind = "Heal",
			Message = string.format("%s drained %d HP!", actor.Name, healAmt),
		})
	end

	if defender.HP <= 0 then
		table.insert(events, {
			ActorSide = defender.Side,
			ActorSlot = defender.SlotIndex,
			Kind = "KO",
			Message = string.format("%s was knocked out!", defender.Name),
		})
		return
	end

	if moveDef.StatusEffect and moveDef.StatusChance then
		if rng() <= moveDef.StatusChance then
			applyStatus(defender, moveDef.StatusEffect, events, nil)
		end
	end

	if moveInst.BonusStatus and moveInst.BonusStatusChance then
		if rng() <= moveInst.BonusStatusChance then
			applyStatus(defender, moveInst.BonusStatus, events, nil)
		end
	end
end

local function advanceToNextPlayerPrompt(
	state: BattleState,
	rng: () -> number,
	events: { TurnEvent }
)
	local safety = 0
	while not state.Finished and safety < 60 do
		safety += 1
		if state.QueueCursor > #state.TurnQueue then
			-- End-of-round status ticks
			for _, f in state.PlayerTeam do
				tickFighterStatuses(f, events)
			end
			for _, f in state.EnemyTeam do
				tickFighterStatuses(f, events)
			end
			if checkWinCondition(state, events) then
				return
			end
			state.Round += 1
			state.TurnQueue = buildRoundQueue(state)
			state.QueueCursor = 1
		end

		local entry = state.TurnQueue[state.QueueCursor]
		local team = getTeam(state, entry.Side)
		local fighter = team[entry.SlotIndex]

		if not fighter or fighter.HP <= 0 then
			state.QueueCursor += 1
			continue
		end

		if entry.Side == "Enemy" then
			local enemyAction = AutoAI.ChooseAction(fighter, state.PlayerTeam)
			executeFighterAction(state, fighter, enemyAction, rng, events)
			state.QueueCursor += 1
			if checkWinCondition(state, events) then
				return
			end
		else
			-- Ready for Player input on this living beast!
			state.ActiveActor = entry
			return
		end
	end
end

function BattleCore.CreateBattle(
	battleId: string,
	playerBeasts: { BeastInstance },
	enemyBeasts: { BeastInstance },
	rngFn: (() -> number)?
): (BattleState, { TurnEvent })
	local playerTeam: { BattleFighter } = {}
	for i = 1, math.min(3, #playerBeasts) do
		table.insert(playerTeam, BattleCore.CreateFighter(playerBeasts[i], "Player", i))
	end

	local enemyTeam: { BattleFighter } = {}
	for i = 1, math.min(3, #enemyBeasts) do
		table.insert(enemyTeam, BattleCore.CreateFighter(enemyBeasts[i], "Enemy", i))
	end

	local state: BattleState = {
		BattleId = battleId,
		Round = 1,
		Finished = false,
		Winner = nil,
		AutoEnabled = false,
		PlayerTeam = playerTeam,
		EnemyTeam = enemyTeam,
		TurnQueue = {},
		QueueCursor = 1,
		ActiveActor = nil,
	}

	state.TurnQueue = buildRoundQueue(state)
	local initEvents: { TurnEvent } = {}
	advanceToNextPlayerPrompt(state, rngFn or math.random, initEvents)
	return state, initEvents
end

function BattleCore.SubmitPlayerAction(
	state: BattleState,
	action: BattleAction,
	rngFn: (() -> number)?
): { TurnEvent }
	local events: { TurnEvent } = {}
	if state.Finished then
		return events
	end

	if action.Type == "Forfeit" then
		state.Finished = true
		state.Winner = "Enemy"
		state.ActiveActor = nil
		table.insert(events, {
			ActorSide = "Player",
			Kind = "Info",
			Message = "You forfeited the 3v3 battle.",
		})
		return events
	end

	local rng = rngFn or math.random
	local active = state.ActiveActor
	if not active or active.Side ~= "Player" then
		advanceToNextPlayerPrompt(state, rng, events)
		return events
	end

	local actor = state.PlayerTeam[active.SlotIndex]
	if actor and actor.HP > 0 then
		executeFighterAction(state, actor, action, rng, events)
	end

	state.QueueCursor += 1
	state.ActiveActor = nil

	if not checkWinCondition(state, events) then
		advanceToNextPlayerPrompt(state, rng, events)
	end

	return events
end

function BattleCore.GetActivePlayerFighter(state: BattleState): BattleFighter?
	if state.ActiveActor and state.ActiveActor.Side == "Player" then
		return state.PlayerTeam[state.ActiveActor.SlotIndex]
	end
	return nil
end

return BattleCore
