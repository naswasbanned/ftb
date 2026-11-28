--!strict
-- Pure Co-op Raid Boss Engine (PRD v2.1 Step 5)
-- Supports 1..5 players (up to 15 beasts total) fighting 1 dynamically-scaled Titan Raid Boss!

local Types = require("../Types")
local Moves = require("../Data/Moves")
local Elements = require("../Data/Elements")
local BattleCore = require("./BattleCore")
local DamageCalc = require("./DamageCalc")

type BeastInstance = Types.BeastInstance
type RaidBossDef = Types.RaidBossDef
type RaidBattleState = Types.RaidBattleState
type RaidPlayerUnit = Types.RaidPlayerUnit
type TurnEvent = Types.TurnEvent

local RaidCore = {}

RaidCore.MAX_PARTY_PLAYERS = 5
RaidCore.MAX_PARTY_BEASTS = 15
RaidCore.PLAYER_TURN_ENERGY = 5
RaidCore.RAID_TURN_SECONDS = 25

RaidCore.Bosses = {
	obsidian_dragon_king = {
		Id = "obsidian_dragon_king",
		Name = "Obsidian Dragon-King",
		SpeciesId = "sunfire_god_drake",
		Element = "Pyro",
		BaseHP = 620,
		BaseATK = 34,
		BaseDEF = 22,
		BaseSPD = 25,
		RewardCoins = 220,
		RewardFullness = 85,
		RewardPlayerXP = 150,
		Description = "Colossal Stage 5 Titan Drake! Enrages at 50% HP with blazing Inferno Cleave!",
	},
	abyssal_void_hydra = {
		Id = "abyssal_void_hydra",
		Name = "Abyssal Void-Hydra",
		SpeciesId = "singularity_apex",
		Element = "Void",
		BaseHP = 780,
		BaseATK = 38,
		BaseDEF = 26,
		BaseSPD = 28,
		RewardCoins = 300,
		RewardFullness = 115,
		RewardPlayerXP = 210,
		Description = "Ancient Stage 5 Void Titan! Unleashes Abyssal Singularity waves across all 15 beasts!",
	},
} :: { [string]: RaidBossDef }

RaidCore.BossOrder = { "obsidian_dragon_king", "abyssal_void_hydra" }

-- Dynamic Boss Scaling based on party size (1..5 players & total fielded beasts!)
function RaidCore.ScaleBossStats(
	bossDef: RaidBossDef,
	playerCount: number,
	totalBeasts: number
): (number, number, number)
	local p = math.clamp(playerCount, 1, RaidCore.MAX_PARTY_PLAYERS)
	local b = math.clamp(totalBeasts, 1, RaidCore.MAX_PARTY_BEASTS)
	local hpMult = 1 + (p - 1) * 0.55 + math.max(0, b - 3) * 0.05
	local atkMult = 1 + (p - 1) * 0.08
	local defMult = 1 + (p - 1) * 0.08
	return math.floor(bossDef.BaseHP * hpMult + 0.5),
		math.floor(bossDef.BaseATK * atkMult + 0.5),
		math.floor(bossDef.BaseDEF * defMult + 0.5)
end

local function chooseBossIntent(
	bossDef: RaidBossDef,
	turnNumber: number,
	enraged: boolean
): (string, boolean)
	if enraged or turnNumber % 2 == 0 then
		return if bossDef.Element == "Pyro"
			then "TITAN INFERNO CLEAVE (AoE!)"
			else "VOID SINGULARITY WAVE (AoE!)",
			true
	end
	return if bossDef.Element == "Pyro" then "Molten Claw Smash" else "Rift Fang Strike", false
end

export type PartyEntryInput = {
	UserId: number,
	Name: string,
	Beasts: { BeastInstance },
	ActiveTreatments: { Types.ActiveTreatment }?,
}

function RaidCore.CreateRaidBattle(
	raidId: string,
	bossId: string,
	partyInputs: { PartyEntryInput }
): RaidBattleState
	local bossDef = RaidCore.Bosses[bossId] or RaidCore.Bosses["obsidian_dragon_king"]
	local units: { RaidPlayerUnit } = {}
	local energies: { [number]: number } = {}
	local ended: { [number]: boolean } = {}

	local globalSlot = 0
	for _, pIn in partyInputs do
		energies[pIn.UserId] = RaidCore.PLAYER_TURN_ENERGY
		ended[pIn.UserId] = false
		local tempState = BattleCore.CreateBattle("raid_tmp", pIn.Beasts, {}, pIn.ActiveTreatments)
		for localIdx, fighter in tempState.PlayerTeam do
			if globalSlot >= RaidCore.MAX_PARTY_BEASTS then
				break
			end
			globalSlot += 1
			fighter.SlotIndex = globalSlot
			table.insert(units, {
				OwnerUserId = pIn.UserId,
				OwnerName = pIn.Name,
				SlotIndex = globalSlot,
				LocalSlot = localIdx,
				Fighter = fighter,
			})
		end
	end

	local maxHP, atk, def = RaidCore.ScaleBossStats(bossDef, #partyInputs, #units)
	local nextName, nextAoE = chooseBossIntent(bossDef, 1, false)

	return {
		RaidId = raidId,
		BossId = bossDef.Id,
		BossName = bossDef.Name,
		BossSpeciesId = bossDef.SpeciesId,
		BossElement = bossDef.Element,
		BossMaxHP = maxHP,
		BossHP = maxHP,
		BossATK = atk,
		BossDEF = def,
		BossEnraged = false,
		NextBossMoveName = nextName,
		NextBossIsAoE = nextAoE,
		TurnNumber = 1,
		TurnSecondsLeft = RaidCore.RAID_TURN_SECONDS,
		Finished = false,
		Victory = false,
		Units = units,
		PlayerEnergies = energies,
		PlayerEndedTurn = ended,
	}
end

local function hasAlivePartyUnit(state: RaidBattleState): boolean
	for _, u in state.Units do
		if u.Fighter.HP > 0 then
			return true
		end
	end
	return false
end

function RaidCore.AllPlayersEnded(state: RaidBattleState): boolean
	for uid, isDone in state.PlayerEndedTurn do
		-- Check if this player still has any living beast
		local anyAlive = false
		for _, u in state.Units do
			if u.OwnerUserId == uid and u.Fighter.HP > 0 then
				anyAlive = true
				break
			end
		end
		if anyAlive and not isDone then
			return false
		end
	end
	return true
end

function RaidCore.SubmitPartyMove(
	state: RaidBattleState,
	userId: number,
	localSlot: number,
	moveSlot: number,
	rngFn: (() -> number)?
): (boolean, { TurnEvent }, string?)
	local events: { TurnEvent } = {}
	if state.Finished then
		return false, events, "Raid already finished."
	end
	if state.PlayerEndedTurn[userId] then
		return false, events, "You already ended your turn! Waiting for party/Boss..."
	end

	local unit: RaidPlayerUnit? = nil
	for _, u in state.Units do
		if u.OwnerUserId == userId and u.LocalSlot == localSlot then
			unit = u
			break
		end
	end
	if not unit then
		return false, events, "Beast slot not found."
	end

	local f = unit.Fighter
	if f.HP <= 0 then
		return false, events, "That beast is knocked out!"
	end
	if f.HasActedThisTurn then
		return false, events, "That beast already acted this turn!"
	end

	local moveInst = f.Moves[moveSlot]
	if not moveInst then
		return false, events, "Invalid move slot."
	end
	local moveDef = Moves[moveInst.MoveId]
	local cost = DamageCalc.GetEffectiveEnergyCost(f, moveInst)
	local curEnergy = state.PlayerEnergies[userId] or 0
	if cost > curEnergy then
		return false, events, string.format("Need %d Energy (you have %d).", cost, curEnergy)
	end

	state.PlayerEnergies[userId] = curEnergy - cost
	f.HasActedThisTurn = true

	if moveDef.ShieldPercent and moveDef.ShieldPercent > 0 then
		local shieldAmt = math.floor(f.MaxHP * moveDef.ShieldPercent + 0.5)
		table.insert(f.Statuses, {
			Type = "Shield",
			TurnsLeft = 2,
			Stacks = 1,
			ShieldAmount = shieldAmt,
		})
		table.insert(events, {
			ActorSide = "Player",
			ActorSlot = unit.SlotIndex,
			Kind = "Shield",
			MoveName = moveDef.Name,
			Message = string.format("%s shielded +%d HP!", f.Name, shieldAmt),
		})
		return true, events, nil
	end

	local rng = rngFn or math.random
	local elem = moveInst.OverrideElement or moveDef.Element
	local eff = Elements.GetMultiplier(elem, state.BossElement)
	local tierMult = 1 + (moveInst.Tier - 1) * 0.15
	local atkRatio = f.ATK / math.max(10, state.BossDEF)
	local raw = moveDef.Power * atkRatio * 0.42 * eff * tierMult
	local isCrit = (rng() * 100) <= f.CRIT
	if isCrit then
		raw *= 1.5
	end
	local dmg = math.max(4, math.floor(raw + 0.5))

	state.BossHP = math.max(0, state.BossHP - dmg)

	table.insert(events, {
		ActorSide = "Player",
		ActorSlot = unit.SlotIndex,
		TargetSlot = 1,
		Kind = "Move",
		MoveName = moveDef.Name,
		Damage = dmg,
		IsCrit = isCrit,
		Effectiveness = eff,
		Message = string.format(
			"%s (%s) struck %s with %s for %d!%s",
			f.Name,
			unit.OwnerName,
			state.BossName,
			moveDef.Name,
			dmg,
			if isCrit then " CRIT!" else ""
		),
	})

	if moveDef.LifestealPercent and dmg > 0 then
		local heal = math.max(1, math.floor(dmg * moveDef.LifestealPercent + 0.5))
		f.HP = math.min(f.MaxHP, f.HP + heal)
		table.insert(events, {
			ActorSide = "Player",
			ActorSlot = unit.SlotIndex,
			Kind = "Heal",
			Message = string.format("%s healed +%d HP!", f.Name, heal),
		})
	end

	if state.BossHP <= 0 then
		state.Finished = true
		state.Victory = true
		table.insert(events, {
			ActorSide = "Player",
			Kind = "KO",
			Message = string.format(
				"RAID BOSS %s DEFEATED! PARTY VICTORY!",
				string.upper(state.BossName)
			),
		})
	elseif not state.BossEnraged and state.BossHP <= state.BossMaxHP * 0.5 then
		state.BossEnraged = true
		table.insert(events, {
			ActorSide = "Enemy",
			Kind = "Info",
			Message = string.format(
				"%s ENTERED ENRAGE PHASE (+25%% ATK)!",
				string.upper(state.BossName)
			),
		})
	end

	return true, events, nil
end

function RaidCore.EndPlayerTurn(state: RaidBattleState, userId: number): boolean
	if state.Finished or state.PlayerEndedTurn[userId] == nil then
		return false
	end
	state.PlayerEndedTurn[userId] = true
	return true
end

function RaidCore.ResolveBossPhase(state: RaidBattleState, rngFn: (() -> number)?): { TurnEvent }
	local events: { TurnEvent } = {}
	if state.Finished then
		return events
	end

	local rng = rngFn or math.random
	local bossDef = RaidCore.Bosses[state.BossId] or RaidCore.Bosses["obsidian_dragon_king"]
	local atk = if state.BossEnraged then state.BossATK * 1.25 else state.BossATK

	local aliveUnits: { RaidPlayerUnit } = {}
	for _, u in state.Units do
		if u.Fighter.HP > 0 then
			table.insert(aliveUnits, u)
		end
	end

	if #aliveUnits > 0 then
		if state.NextBossIsAoE then
			-- Sweeping AoE cleave hits every living beast!
			for _, u in aliveUnits do
				local f = u.Fighter
				local eff = Elements.GetMultiplier(state.BossElement, f.Element)
				local raw = (atk * 0.65) * (20 / math.max(14, f.DEF)) * eff
				local dmg = math.max(5, math.floor(raw + 0.5))
				f.HP = math.max(0, f.HP - dmg)
				table.insert(events, {
					ActorSide = "Enemy",
					ActorSlot = 1,
					TargetSlot = u.SlotIndex,
					Kind = "Move",
					MoveName = state.NextBossMoveName,
					Damage = dmg,
					Effectiveness = eff,
					Message = string.format(
						"%s hit %s with %s for %d!",
						state.BossName,
						f.Name,
						state.NextBossMoveName,
						dmg
					),
				})
			end
		else
			-- Heavy single-target smash hits up to 2 beasts!
			local hits = math.min(2, #aliveUnits)
			for _ = 1, hits do
				local pick =
					aliveUnits[math.max(1, math.min(#aliveUnits, math.ceil(rng() * #aliveUnits)))]
				local f = pick.Fighter
				if f.HP > 0 then
					local eff = Elements.GetMultiplier(state.BossElement, f.Element)
					local raw = (atk * 1.25) * (20 / math.max(14, f.DEF)) * eff
					local dmg = math.max(8, math.floor(raw + 0.5))
					f.HP = math.max(0, f.HP - dmg)
					table.insert(events, {
						ActorSide = "Enemy",
						ActorSlot = 1,
						TargetSlot = pick.SlotIndex,
						Kind = "Move",
						MoveName = state.NextBossMoveName,
						Damage = dmg,
						Effectiveness = eff,
						Message = string.format(
							"%s smashed %s for %d!",
							state.BossName,
							f.Name,
							dmg
						),
					})
				end
			end
		end
	end

	if not hasAlivePartyUnit(state) then
		state.Finished = true
		state.Victory = false
		table.insert(events, {
			ActorSide = "Enemy",
			Kind = "KO",
			Message = "The Raid Party was overwhelmed! Regroup & power up!",
		})
		return events
	end

	-- Next Raid Turn: refresh everyone's 5 Shared Energy & beast actions!
	state.TurnNumber += 1
	state.TurnSecondsLeft = RaidCore.RAID_TURN_SECONDS
	for uid in state.PlayerEnergies do
		state.PlayerEnergies[uid] = RaidCore.PLAYER_TURN_ENERGY
		state.PlayerEndedTurn[uid] = false
	end
	for _, u in state.Units do
		u.Fighter.HasActedThisTurn = false
	end
	local nextName, nextAoE = chooseBossIntent(bossDef, state.TurnNumber, state.BossEnraged)
	state.NextBossMoveName = nextName
	state.NextBossIsAoE = nextAoE
	return events
end

return RaidCore
