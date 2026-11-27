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

type BattleState = Types.BattleState
type BattleAction = Types.BattleAction
type BeastInstance = Types.BeastInstance

local BattleService = {}

type ActiveSession = {
	State: BattleState,
	StageIndex: number,
	SentBeastUids: { string },
	AutoLoopRunning: boolean,
}

local ActiveBattles: { [Player]: ActiveSession } = {}

local function finishBattle(player: Player, session: ActiveSession)
	local data = DataService.GetData(player)
	local stageDef = Beasts.PvEStages[session.StageIndex] or Beasts.PvEStages[1]
	local won = session.State.Winner == "Player"
	local coinsEarned = 0
	local xpEarned = 0

	if data then
		for _, uid in session.SentBeastUids do
			local beast = data.Beasts[uid]
			if beast then
				beast.Fullness = math.max(0, beast.Fullness - 3)
				if won then
					Beasts.AddXP(beast, stageDef.RewardXP)
				end
			end
		end

		if won then
			coinsEarned = stageDef.RewardCoins
			xpEarned = stageDef.RewardXP
			data.Coins += coinsEarned
			if session.StageIndex > data.HighestPvEStage then
				data.HighestPvEStage = session.StageIndex
			end
			-- Record defeated wild enemy species in Beastiary!
			for _, enemyId in stageDef.EnemySpeciesIds do
				data.Beastiary[enemyId] = true
			end
		end
		DataService.SyncToClient(player)
	end

	ActiveBattles[player] = nil
	Remotes.GetEvent(Remotes.Events.BattleEnded):FireClient(player, {
		Winner = session.State.Winner,
		CoinsEarned = coinsEarned,
		XPEarned = xpEarned,
		StageIndex = session.StageIndex,
		State = session.State,
	})
end

local function stepAction(player: Player, session: ActiveSession, action: BattleAction)
	if session.State.Finished then
		return
	end

	local events = BattleCore.SubmitPlayerAction(session.State, action)
	Remotes.GetEvent(Remotes.Events.BattleTurnResolved):FireClient(player, {
		Events = events,
		State = session.State,
	})

	if session.State.Finished then
		finishBattle(player, session)
	end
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
			local activeFighter = BattleCore.GetActivePlayerFighter(session.State)
			if not activeFighter then
				break
			end
			local aiAction = AutoAI.ChooseAction(activeFighter, session.State.EnemyTeam)
			stepAction(player, session, aiAction)
			if session.State.Finished then
				break
			end
			task.wait(0.65)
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

	-- Resolve selected team (up to 3 unique owned beasts)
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
		return false, "Select at least 1 beast to send into battle!"
	end

	-- Save player's chosen squad as their current battle party
	data.BattlePartyUids = chosenUids

	local clampedStage = math.clamp(math.floor(stageIndex), 1, #Beasts.PvEStages)
	local stageDef = Beasts.PvEStages[clampedStage]

	local enemyBeasts: { BeastInstance } = {}
	for i, speciesId in stageDef.EnemySpeciesIds do
		local enemy = Beasts.CreateInstance(
			speciesId,
			string.format("enemy_%d_%s", i, HttpService:GenerateGUID(false)),
			0
		)
		table.insert(enemyBeasts, enemy)
	end

	local battleState, initEvents =
		BattleCore.CreateBattle(HttpService:GenerateGUID(false), chosenBeasts, enemyBeasts)

	local session: ActiveSession = {
		State = battleState,
		StageIndex = clampedStage,
		SentBeastUids = chosenUids,
		AutoLoopRunning = false,
	}
	ActiveBattles[player] = session

	Remotes.GetEvent(Remotes.Events.BattleStarted):FireClient(player, {
		StageName = stageDef.Name,
		StageIndex = clampedStage,
		InitEvents = initEvents,
		State = battleState,
	})

	if battleState.Finished then
		finishBattle(player, session)
	end

	return true, "3v3 Battle started!"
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
		local session = ActiveBattles[player]
		if not session or session.State.Finished then
			return { Ok = false, Message = "No active battle." }
		end
		if typeof(action) ~= "table" then
			return { Ok = false, Message = "Invalid action." }
		end
		if action.Type ~= "Move" and action.Type ~= "Forfeit" then
			return { Ok = false, Message = "Unknown action type." }
		end

		local parsed: BattleAction = {
			Type = action.Type,
			Slot = if typeof(action.Slot) == "number" then action.Slot else 1,
			TargetIndex = if typeof(action.TargetIndex) == "number" then action.TargetIndex else 1,
		}
		stepAction(player, session, parsed)
		return { Ok = true }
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
