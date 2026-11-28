--!strict

local Types = require("../Types")
local Beasts = require("../Data/Beasts")
local Moves = require("../Data/Moves")
local ShopCatalog = require("../Data/ShopCatalog")
local DamageCalc = require("./DamageCalc")
local AutoAI = require("./AutoAI")

type BeastInstance = Types.BeastInstance
type BattleFighter = Types.BattleFighter
type BattleState = Types.BattleState
type BattleAction = Types.BattleAction
type TurnEvent = Types.TurnEvent
type StatusType = Types.StatusType

local BattleCore = {}

BattleCore.DEFAULT_SHARED_ENERGY = 5
BattleCore.DEFAULT_TURN_SECONDS = 30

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
		Stage = beast.Stage,
		Level = beast.Level,
		Element = species.Element,
		MaxHP = math.floor(beast.Stats.HP + 0.5),
		HP = math.floor(beast.Stats.HP + 0.5),
		ATK = beast.Stats.ATK,
		DEF = beast.Stats.DEF,
		SPD = beast.Stats.SPD,
		CRIT = beast.Stats.CRIT,
		HasActedThisTurn = false,
		Moves = cloneMoves(beast.Moves),
		Traits = table.clone(beast.Traits),
		Cosmetics = table.clone(beast.Cosmetics),
		Statuses = {},
		StunImmuneTurns = 0,
	}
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

local function isStunned(fighter: BattleFighter): boolean
	for _, st in fighter.Statuses do
		if st.Type == "Stun" then
			return true
		end
	end
	return false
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

local function tickTeamStatuses(team: { BattleFighter }, events: { TurnEvent })
	for _, fighter in team do
		if fighter.HP <= 0 then
			continue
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
end

local function checkWinCondition(state: BattleState, events: { TurnEvent }): boolean
	if not hasAlive(state.EnemyTeam) then
		state.Finished = true
		state.Winner = "Player"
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
		table.insert(events, {
			ActorSide = "Enemy",
			Kind = "KO",
			Message = "All your beasts were knocked out! Defeat!",
		})
		return true
	end
	return false
end

local function resetTeamForTurn(team: { BattleFighter })
	for _, f in team do
		f.HasActedThisTurn = false
	end
end

local function executeMove(
	state: BattleState,
	actor: BattleFighter,
	moveSlot: number,
	targetIdx: number?,
	rng: () -> number,
	events: { TurnEvent }
): (boolean, string?)
	if actor.HP <= 0 then
		return false, "That beast is knocked out!"
	end
	if actor.HasActedThisTurn then
		return false, "That beast already acted this turn (1 move per beast per turn)!"
	end
	if isStunned(actor) then
		actor.HasActedThisTurn = true
		table.insert(events, {
			ActorSide = actor.Side,
			ActorSlot = actor.SlotIndex,
			Kind = "Stunned",
			Message = string.format("%s is Stunned and cannot act this turn!", actor.Name),
		})
		return true, nil
	end

	local moveInst = actor.Moves[moveSlot]
	if not moveInst then
		return false, "Invalid move slot."
	end
	local moveDef = Moves[moveInst.MoveId]
	local cost = DamageCalc.GetEffectiveEnergyCost(actor, moveInst)
	if cost > state.TeamEnergy then
		return false,
			string.format("Not enough Shared Energy! Need %d, have %d.", cost, state.TeamEnergy)
	end

	local opposingTeam = if actor.Side == "Player" then state.EnemyTeam else state.PlayerTeam
	local resolvedTarget = targetIdx
	if
		not resolvedTarget
		or not opposingTeam[resolvedTarget]
		or opposingTeam[resolvedTarget].HP <= 0
	then
		resolvedTarget = firstAliveIndex(opposingTeam)
	end
	if not resolvedTarget then
		return false, "No valid target."
	end

	-- Spend shared team energy & mark this beast as having used its 1 move this turn!
	state.TeamEnergy -= cost
	actor.HasActedThisTurn = true

	if moveDef.ShieldPercent and moveDef.ShieldPercent > 0 then
		local shieldAmt = math.floor(actor.MaxHP * moveDef.ShieldPercent + 0.5)
		applyStatus(actor, "Shield", events, shieldAmt)
		table.insert(events, {
			ActorSide = actor.Side,
			ActorSlot = actor.SlotIndex,
			Kind = "Shield",
			MoveName = moveDef.Name,
			Message = string.format(
				"%s used %s (+%d Shield) [-%dE]",
				actor.Name,
				moveDef.Name,
				shieldAmt,
				cost
			),
		})
		return true, nil
	end

	local defender = opposingTeam[resolvedTarget]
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
			"%s -> %s with %s for %d dmg!%s%s [-%dE]",
			actor.Name,
			defender.Name,
			moveDef.Name,
			dmg,
			critLabel,
			effLabel,
			cost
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
		return true, nil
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

	return true, nil
end

function BattleCore.CreateBattle(
	battleId: string,
	playerBeasts: { BeastInstance },
	enemyBeasts: { BeastInstance },
	activeTreatments: { Types.ActiveTreatment }?
): BattleState
	local bonus = ShopCatalog.ComputeTreatmentTotals(activeTreatments)
	local playerTeam: { BattleFighter } = {}
	for i = 1, math.min(3, #playerBeasts) do
		local fighter = BattleCore.CreateFighter(playerBeasts[i], "Player", i)
		fighter.MaxHP += bonus.HP
		fighter.HP += bonus.HP
		fighter.ATK += bonus.ATK
		fighter.DEF += bonus.DEF
		fighter.SPD += bonus.SPD
		fighter.CRIT = math.clamp(fighter.CRIT + bonus.CRIT, 0, 85)
		table.insert(playerTeam, fighter)
	end

	local enemyTeam: { BattleFighter } = {}
	for i = 1, math.min(3, #enemyBeasts) do
		table.insert(enemyTeam, BattleCore.CreateFighter(enemyBeasts[i], "Enemy", i))
	end

	return {
		BattleId = battleId,
		TurnNumber = 1,
		ActiveSide = "Player",
		TeamEnergy = BattleCore.DEFAULT_SHARED_ENERGY,
		MaxTeamEnergy = BattleCore.DEFAULT_SHARED_ENERGY,
		TurnDurationSeconds = BattleCore.DEFAULT_TURN_SECONDS,
		Finished = false,
		Winner = nil,
		AutoEnabled = false,
		PlayerTeam = playerTeam,
		EnemyTeam = enemyTeam,
	}
end

function BattleCore.ExecuteEnemyTurn(state: BattleState, rngFn: (() -> number)?): { TurnEvent }
	local events: { TurnEvent } = {}
	if state.Finished then
		return events
	end

	local rng = rngFn or math.random
	state.ActiveSide = "Enemy"
	state.TeamEnergy = state.MaxTeamEnergy
	resetTeamForTurn(state.EnemyTeam)

	local safety = 0
	while not state.Finished and safety < 6 do
		safety += 1
		local aiAction =
			AutoAI.ChooseNextTeamMove(state.EnemyTeam, state.PlayerTeam, state.TeamEnergy)
		if not aiAction or not aiAction.ActorSlot or not aiAction.MoveSlot then
			break
		end
		local actor = state.EnemyTeam[aiAction.ActorSlot]
		if not actor then
			break
		end
		local ok = executeMove(state, actor, aiAction.MoveSlot, aiAction.TargetIndex, rng, events)
		if not ok then
			break
		end
		if checkWinCondition(state, events) then
			return events
		end
	end

	-- Tick enemy team statuses at end of enemy turn
	tickTeamStatuses(state.EnemyTeam, events)
	if checkWinCondition(state, events) then
		return events
	end

	-- Hand turn back to Player with fresh 5 Shared Energy!
	state.TurnNumber += 1
	state.ActiveSide = "Player"
	state.TeamEnergy = state.MaxTeamEnergy
	resetTeamForTurn(state.PlayerTeam)
	return events
end

function BattleCore.SubmitPlayerAction(
	state: BattleState,
	action: BattleAction,
	rngFn: (() -> number)?
): (boolean, { TurnEvent }, string?)
	local events: { TurnEvent } = {}
	if state.Finished then
		return false, events, "Battle already finished."
	end

	if action.Type == "Forfeit" then
		state.Finished = true
		state.Winner = "Enemy"
		table.insert(events, {
			ActorSide = "Player",
			Kind = "Info",
			Message = "You forfeited the battle.",
		})
		return true, events, nil
	end

	if state.ActiveSide ~= "Player" then
		return false, events, "Wait for the opponent's turn to finish."
	end

	local rng = rngFn or math.random

	if action.Type == "EndTurn" then
		tickTeamStatuses(state.PlayerTeam, events)
		if checkWinCondition(state, events) then
			return true, events, nil
		end
		local enemyEvents = BattleCore.ExecuteEnemyTurn(state, rng)
		for _, ev in enemyEvents do
			table.insert(events, ev)
		end
		return true, events, nil
	end

	-- Execute 1 move for the chosen Player beast using Shared Team Energy!
	local actorSlot = action.ActorSlot or 1
	local moveSlot = action.MoveSlot or 1
	local actor = state.PlayerTeam[actorSlot]
	if not actor then
		return false, events, "Choose a valid beast on your team."
	end

	local ok, err = executeMove(state, actor, moveSlot, action.TargetIndex, rng, events)
	if not ok then
		return false, events, err
	end

	checkWinCondition(state, events)
	return true, events, nil
end

function BattleCore.CanPlayerStillAct(state: BattleState): boolean
	if state.Finished or state.ActiveSide ~= "Player" or state.TeamEnergy <= 0 then
		return false
	end
	for _, f in state.PlayerTeam do
		if f.HP > 0 and not f.HasActedThisTurn then
			for _, m in f.Moves do
				if DamageCalc.GetEffectiveEnergyCost(f, m) <= state.TeamEnergy then
					return true
				end
			end
		end
	end
	return false
end

-- =====================================================================
-- LIVE 3v3 PvP SUPPORT (Two real players sharing the exact same BattleCore!)
-- "Player" = Blue Side | "Enemy" = Red Side
-- =====================================================================
function BattleCore.CreatePvPBattle(
	battleId: string,
	blueName: string,
	blueBeasts: { BeastInstance },
	blueTreatments: { Types.ActiveTreatment }?,
	redName: string,
	redBeasts: { BeastInstance },
	redTreatments: { Types.ActiveTreatment }?
): BattleState
	local state = BattleCore.CreateBattle(battleId, blueBeasts, redBeasts, blueTreatments)
	state.IsPvP = true
	state.BluePlayerName = blueName
	state.RedPlayerName = redName

	local redBonus = ShopCatalog.ComputeTreatmentTotals(redTreatments)
	for _, f in state.EnemyTeam do
		f.MaxHP += redBonus.HP
		f.HP += redBonus.HP
		f.ATK += redBonus.ATK
		f.DEF += redBonus.DEF
		f.SPD += redBonus.SPD
		f.CRIT = math.clamp(f.CRIT + redBonus.CRIT, 0, 85)
	end
	return state
end

function BattleCore.SubmitSideAction(
	state: BattleState,
	side: "Player" | "Enemy",
	action: BattleAction,
	rngFn: (() -> number)?
): (boolean, { TurnEvent }, string?)
	local events: { TurnEvent } = {}
	if state.Finished then
		return false, events, "Match already finished."
	end

	local otherSide: "Player" | "Enemy" = if side == "Player" then "Enemy" else "Player"

	if action.Type == "Forfeit" then
		state.Finished = true
		state.Winner = otherSide
		table.insert(events, {
			ActorSide = side,
			Kind = "Info",
			Message = string.format(
				"%s forfeited the duel!",
				if side == "Player"
					then (state.BluePlayerName or "Blue")
					else (state.RedPlayerName or "Red")
			),
		})
		return true, events, nil
	end

	if state.ActiveSide ~= side then
		return false, events, "Wait for your opponent's turn!"
	end

	local myTeam = if side == "Player" then state.PlayerTeam else state.EnemyTeam
	local nextTeam = if side == "Player" then state.EnemyTeam else state.PlayerTeam
	local rng = rngFn or math.random

	if action.Type == "EndTurn" then
		tickTeamStatuses(myTeam, events)
		if checkWinCondition(state, events) then
			return true, events, nil
		end
		if side == "Enemy" then
			state.TurnNumber += 1
		end
		state.ActiveSide = otherSide
		state.TeamEnergy = state.MaxTeamEnergy
		resetTeamForTurn(nextTeam)
		table.insert(events, {
			ActorSide = otherSide,
			Kind = "Info",
			Message = string.format(
				"Turn passed to %s! (5 Shared Energy)",
				if otherSide == "Player"
					then (state.BluePlayerName or "Blue")
					else (state.RedPlayerName or "Red")
			),
		})
		return true, events, nil
	end

	local actorSlot = action.ActorSlot or 1
	local moveSlot = action.MoveSlot or 1
	local actor = myTeam[actorSlot]
	if not actor then
		return false, events, "Choose a valid beast on your team."
	end

	local ok, err = executeMove(state, actor, moveSlot, action.TargetIndex, rng, events)
	if not ok then
		return false, events, err
	end
	checkWinCondition(state, events)
	return true, events, nil
end

local function cloneFighterForSide(f: BattleFighter, newSide: "Player" | "Enemy"): BattleFighter
	local copy = table.clone(f)
	copy.Side = newSide
	return copy
end

-- Mirrors BattleState so the Red player ALSO sees their own team on the left ("Player") in BattleHUD & BattleArenaController!
function BattleCore.GetViewForSide(state: BattleState, viewerSide: "Player" | "Enemy"): BattleState
	if viewerSide == "Player" then
		return state
	end
	local myTeam: { BattleFighter } = {}
	for _, f in state.EnemyTeam do
		table.insert(myTeam, cloneFighterForSide(f, "Player"))
	end
	local foeTeam: { BattleFighter } = {}
	for _, f in state.PlayerTeam do
		table.insert(foeTeam, cloneFighterForSide(f, "Enemy"))
	end
	local flippedWinner: ("Player" | "Enemy")? = nil
	if state.Winner == "Player" then
		flippedWinner = "Enemy"
	elseif state.Winner == "Enemy" then
		flippedWinner = "Player"
	end

	return {
		BattleId = state.BattleId,
		IsPvP = state.IsPvP,
		BluePlayerName = state.RedPlayerName,
		RedPlayerName = state.BluePlayerName,
		TurnNumber = state.TurnNumber,
		ActiveSide = if state.ActiveSide == "Enemy" then "Player" else "Enemy",
		TeamEnergy = state.TeamEnergy,
		MaxTeamEnergy = state.MaxTeamEnergy,
		TurnDurationSeconds = state.TurnDurationSeconds,
		Finished = state.Finished,
		Winner = flippedWinner,
		AutoEnabled = false,
		PlayerTeam = myTeam,
		EnemyTeam = foeTeam,
	}
end

function BattleCore.MapEventsForSide(
	events: { TurnEvent },
	viewerSide: "Player" | "Enemy"
): { TurnEvent }
	if viewerSide == "Player" then
		return events
	end
	local out: { TurnEvent } = {}
	for _, ev in events do
		local c = table.clone(ev)
		c.ActorSide = if ev.ActorSide == "Enemy" then "Player" else "Enemy"
		table.insert(out, c)
	end
	return out
end

return BattleCore
