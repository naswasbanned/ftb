--!strict

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local BattleCore =
	require(Shared:WaitForChild("BattleEngine"):WaitForChild("BattleCore") :: ModuleScript)
local AutoAI = require(Shared:WaitForChild("BattleEngine"):WaitForChild("AutoAI") :: ModuleScript)

local DataService = require("./DataService")
local PvPService = require("./PvPService")

type BattleState = Types.BattleState
type BattleAction = Types.BattleAction
type BeastInstance = Types.BeastInstance

local BattleService = {}
local rng = Random.new()

local WILD_RECRUIT_CHANCE = 0.25 -- 25% chance to recruit a defeated wild PvE beast!

type ActiveSession = {
	State: BattleState,
	StageIndex: number,
	SentBeastUids: { string },
	AutoLoopRunning: boolean,
	TurnTimerToken: number,
	DidInteractThisTurn: boolean,
}

local ActiveBattles: { [Player]: ActiveSession } = {}

local function consumeBattleTreatments(data: Types.PlayerProfile)
	if not data.ActiveTreatments then
		return
	end
	for i = #data.ActiveTreatments, 1, -1 do
		local entry = data.ActiveTreatments[i]
		entry.BattlesLeft -= 1
		if entry.BattlesLeft <= 0 then
			table.remove(data.ActiveTreatments, i)
		end
	end
end

local function finishBattle(player: Player, session: ActiveSession)
	local data = DataService.GetData(player)
	local stageDef = Beasts.PvEStages[session.StageIndex] or Beasts.PvEStages[1]
	local won = session.State.Winner == "Player"
	local coinsEarned = 0
	local fullnessEarned = 0
	local catalystEarned = 0
	local starsEarned = 0
	local unlockedBeastName: string? = nil
	local recruitedBeastName: string? = nil

	if data then
		-- Active temporary treatments tick down by 1 battle
		consumeBattleTreatments(data)

		if won then
			local aliveAllies = 0
			for _, f in session.State.PlayerTeam do
				if f.HP > 0 then
					aliveAllies += 1
				end
			end
			starsEarned = Beasts.CalculatePvEStars(
				aliveAllies,
				#session.State.PlayerTeam,
				session.State.TurnNumber
			)

			coinsEarned = stageDef.RewardCoins
			fullnessEarned = stageDef.RewardFullness
			data.Coins += coinsEarned
			Beasts.AddPlayerXP(data, stageDef.RewardPlayerXP)

			for _, uid in session.SentBeastUids do
				local beast = data.Beasts[uid]
				if beast then
					Beasts.AddFullness(beast, fullnessEarned)
				end
			end

			if not data.PvEStageStars then
				data.PvEStageStars = {}
			end
			local starKey = tostring(session.StageIndex)
			local prevStars = data.PvEStageStars[starKey] or 0
			if starsEarned > prevStars then
				data.PvEStageStars[starKey] = starsEarned
			end

			local firstClear = session.StageIndex > data.HighestPvEStage
			if firstClear then
				data.HighestPvEStage = session.StageIndex
				if stageDef.BonusBeastSpeciesId then
					local alreadyOwns = false
					for _, b in data.Beasts do
						if b.SpeciesId == stageDef.BonusBeastSpeciesId then
							alreadyOwns = true
							break
						end
					end
					if not alreadyOwns then
						DataService.GrantBeast(player, stageDef.BonusBeastSpeciesId)
						unlockedBeastName = Beasts.Species[stageDef.BonusBeastSpeciesId].Name
					end
				end
			end

			-- Biome Boss stages drop Evolution Catalysts for Special Beasts!
			if stageDef.DropsCatalyst then
				catalystEarned = stageDef.CatalystCount or 1
				data.EvolutionCatalysts = (data.EvolutionCatalysts or 0) + catalystEarned
			end

			-- 25% PvE Wild Capture / Recruit chance!
			if
				not unlockedBeastName
				and #stageDef.EnemySpeciesIds > 0
				and rng:NextNumber() <= WILD_RECRUIT_CHANCE
			then
				local wildId =
					stageDef.EnemySpeciesIds[rng:NextInteger(1, #stageDef.EnemySpeciesIds)]
				local granted = DataService.GrantBeast(player, wildId)
				if granted then
					recruitedBeastName = Beasts.Species[wildId].Name
				end
			end

			for _, enemyId in stageDef.EnemySpeciesIds do
				data.Beastiary[enemyId] = true
			end
		end

		DataService.SyncToClient(player)
	end

	ActiveBattles[player] = nil
	Remotes.GetEvent(Remotes.Events.BattleEnded):FireClient(player, {
		Winner = session.State.Winner,
		StarsEarned = starsEarned,
		CoinsEarned = coinsEarned,
		FullnessEarned = fullnessEarned,
		CatalystEarned = catalystEarned,
		UnlockedBeastName = unlockedBeastName,
		RecruitedBeastName = recruitedBeastName,
		StageIndex = session.StageIndex,
		State = session.State,
	})
end

local scheduleTurnTimeout: (Player, ActiveSession) -> ()

local function stepAction(
	player: Player,
	session: ActiveSession,
	action: BattleAction
): (boolean, string?)
	if session.State.Finished then
		return false, "Battle already finished."
	end

	if action.Type == "Move" then
		session.DidInteractThisTurn = true
	end

	local prevTurn = session.State.TurnNumber
	local ok, events, err = BattleCore.SubmitPlayerAction(session.State, action)
	if not ok then
		return false, err
	end

	Remotes.GetEvent(Remotes.Events.BattleTurnResolved):FireClient(player, {
		Events = events,
		State = session.State,
	})

	if session.State.Finished then
		finishBattle(player, session)
	elseif session.State.TurnNumber ~= prevTurn then
		session.DidInteractThisTurn = false
		scheduleTurnTimeout(player, session)
	end
	return true, nil
end

scheduleTurnTimeout = function(player: Player, session: ActiveSession)
	session.TurnTimerToken += 1
	local token = session.TurnTimerToken
	task.delay(session.State.TurnDurationSeconds, function()
		if
			ActiveBattles[player] ~= session
			or session.State.Finished
			or session.TurnTimerToken ~= token
		then
			return
		end
		if session.State.ActiveSide == "Player" then
			stepAction(player, session, { Type = "EndTurn" })
		end
	end)
end

local function startAutoLoop(player: Player, session: ActiveSession)
	if session.AutoLoopRunning then
		return
	end
	session.AutoLoopRunning = true

	task.spawn(function()
		while
			ActiveBattles[player] == session
			and session.State.AutoEnabled
			and not session.State.Finished
		do
			local aiAction = AutoAI.ChooseNextTeamMove(
				session.State.PlayerTeam,
				session.State.EnemyTeam,
				session.State.TeamEnergy
			)
			if aiAction then
				stepAction(player, session, aiAction)
				task.wait(0.55)
			else
				stepAction(player, session, { Type = "EndTurn" })
				task.wait(0.75)
			end
		end
		session.AutoLoopRunning = false
	end)
end

function BattleService.StartPvE(
	player: Player,
	stageIndex: number,
	selectedBeastUids: { string }?
): (boolean, string)
	if ActiveBattles[player] then
		return false, "You are already in a battle!"
	end

	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end

	local chosenUids: { string } = {}
	local chosenBeasts: { BeastInstance } = {}
	local seen: { [string]: boolean } = {}

	local candidateList = selectedBeastUids or data.BattlePartyUids
	for _, uid in candidateList do
		if typeof(uid) == "string" and not seen[uid] and data.Beasts[uid] then
			seen[uid] = true
			table.insert(chosenUids, uid)
			table.insert(chosenBeasts, data.Beasts[uid])
			if #chosenBeasts >= 3 then
				break
			end
		end
	end

	if #chosenBeasts == 0 then
		return false, "Choose at least 1 beast to send into battle!"
	end

	data.BattlePartyUids = chosenUids

	local clampedStage = math.clamp(math.floor(stageIndex), 1, #Beasts.PvEStages)
	local maxUnlocked = math.min(#Beasts.PvEStages, (data.HighestPvEStage or 0) + 1)
	if clampedStage > maxUnlocked then
		return false,
			string.format("Clear Stage %d first to unlock Stage %d!", maxUnlocked, clampedStage)
	end
	local stageDef = Beasts.PvEStages[clampedStage]

	local enemyBeasts: { BeastInstance } = {}
	for i, speciesId in stageDef.EnemySpeciesIds do
		local enemy = Beasts.CreateInstance(
			speciesId,
			string.format("enemy_%d_%s", i, HttpService:GenerateGUID(false)),
			0
		)
		if stageDef.EnemyLevel and stageDef.EnemyLevel > 1 then
			Beasts.ScaleInstanceToLevel(enemy, stageDef.EnemyLevel)
		end
		table.insert(enemyBeasts, enemy)
	end

	-- Pass active pre-battle treatments directly into BattleCore!
	local battleState = BattleCore.CreateBattle(
		HttpService:GenerateGUID(false),
		chosenBeasts,
		enemyBeasts,
		data.ActiveTreatments
	)
	local session: ActiveSession = {
		State = battleState,
		StageIndex = clampedStage,
		SentBeastUids = chosenUids,
		AutoLoopRunning = false,
		TurnTimerToken = 0,
		DidInteractThisTurn = false,
	}
	ActiveBattles[player] = session

	Remotes.GetEvent(Remotes.Events.BattleStarted):FireClient(player, {
		StageName = stageDef.Name,
		StageIndex = clampedStage,
		State = battleState,
	})

	scheduleTurnTimeout(player, session)
	return true, "Battle started!"
end

function BattleService.Init()
	local startFn = Remotes.GetFunction(Remotes.Functions.StartPvEBattle)
	startFn.OnServerInvoke = function(player: Player, stageIdx: any, selectedUids: any)
		local idx = if typeof(stageIdx) == "number" then stageIdx else 1
		local uids: { string }? = if typeof(selectedUids) == "table" then selectedUids else nil
		local ok, msg = BattleService.StartPvE(player, idx, uids)
		return { Ok = ok, Message = msg }
	end

	local actionFn = Remotes.GetFunction(Remotes.Functions.SubmitBattleAction)
	actionFn.OnServerInvoke = function(player: Player, action: any)
		if typeof(action) ~= "table" then
			return { Ok = false, Message = "Invalid action." }
		end
		if action.Type ~= "Move" and action.Type ~= "EndTurn" and action.Type ~= "Forfeit" then
			return { Ok = false, Message = "Unknown action type." }
		end

		local parsed: BattleAction = {
			Type = action.Type,
			ActorSlot = if typeof(action.ActorSlot) == "number" then action.ActorSlot else 1,
			MoveSlot = if typeof(action.MoveSlot) == "number" then action.MoveSlot else 1,
			TargetIndex = if typeof(action.TargetIndex) == "number" then action.TargetIndex else 1,
		}

		-- Seamlessly route live PvP actions to PvPService!
		if PvPService.IsInPvP(player) then
			local ok, err = PvPService.HandleAction(player, parsed)
			return { Ok = ok, Message = err }
		end

		local session = ActiveBattles[player]
		if not session or session.State.Finished then
			return { Ok = false, Message = "No active battle." }
		end
		local ok, err = stepAction(player, session, parsed)
		return { Ok = ok, Message = err }
	end

	local autoFn = Remotes.GetFunction(Remotes.Functions.ToggleBattleAuto)
	autoFn.OnServerInvoke = function(player: Player, enabled: any)
		local session = ActiveBattles[player]
		if not session or session.State.Finished then
			return { Ok = false }
		end
		session.State.AutoEnabled = (enabled == true)
		if session.State.AutoEnabled then
			startAutoLoop(player, session)
		end
		return { Ok = true, AutoEnabled = session.State.AutoEnabled }
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		ActiveBattles[player] = nil
	end)
end

return BattleService
