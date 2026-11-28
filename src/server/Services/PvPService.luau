--!strict
-- Authoritative Live 3v3 Casual PvP Service (PRD v2.1 Step 3)
-- Supports Colosseum BluePedestal/RedPedestal matchmaking + Direct Player Duel Invites,
-- Shared 5 Energy Team-Turn combat, 30s turn skip timer, and 20s disconnect grace period!

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local BattleCore =
	require(Shared:WaitForChild("BattleEngine"):WaitForChild("BattleCore") :: ModuleScript)

local DataService = require("./DataService")

type BattleState = Types.BattleState
type BattleAction = Types.BattleAction
type BeastInstance = Types.BeastInstance

local PvPService = {}

local DISCONNECT_GRACE_SECONDS = 20
local WIN_COINS = 80
local WIN_FULLNESS = 35
local WIN_XP = 50
local LOSS_COINS = 25
local LOSS_FULLNESS = 15
local LOSS_XP = 20

type PvPMatch = {
	MatchId: string,
	BluePlayer: Player,
	RedPlayer: Player,
	BlueUids: { string },
	RedUids: { string },
	State: BattleState,
	TurnTimerToken: number,
	DisconnectedSide: ("Player" | "Enemy")?,
}

type PendingInvite = {
	InviteId: string,
	FromUserId: number,
	FromName: string,
	ToUserId: number,
	ExpiresAt: number,
}

local ActiveMatches: { [Player]: PvPMatch } = {}
local PendingInvites: { [string]: PendingInvite } = {}
local PedestalBluePlayer: Player? = nil
local PedestalRedPlayer: Player? = nil

local function getSquadForPlayer(player: Player): ({ string }, { BeastInstance })
	local data = DataService.GetData(player)
	local uids: { string } = {}
	local beasts: { BeastInstance } = {}
	if not data then
		return uids, beasts
	end
	for _, uid in data.BattlePartyUids do
		if data.Beasts[uid] and #beasts < 3 then
			table.insert(uids, uid)
			table.insert(beasts, data.Beasts[uid])
		end
	end
	if #beasts == 0 then
		for uid, b in data.Beasts do
			table.insert(uids, uid)
			table.insert(beasts, b)
			if #beasts >= 3 then
				break
			end
		end
	end
	return uids, beasts
end

local function consumeTreatments(data: Types.PlayerProfile)
	if not data.ActiveTreatments then
		return
	end
	for i = #data.ActiveTreatments, 1, -1 do
		data.ActiveTreatments[i].BattlesLeft -= 1
		if data.ActiveTreatments[i].BattlesLeft <= 0 then
			table.remove(data.ActiveTreatments, i)
		end
	end
end

function PvPService.IsInPvP(player: Player): boolean
	return ActiveMatches[player] ~= nil
end

local function awardPvPParticipant(
	player: Player,
	sentUids: { string },
	won: boolean,
	viewState: BattleState
)
	local data = DataService.GetData(player)
	local coins = if won then WIN_COINS else LOSS_COINS
	local fullness = if won then WIN_FULLNESS else LOSS_FULLNESS
	local xp = if won then WIN_XP else LOSS_XP

	if data then
		consumeTreatments(data)
		data.Coins += coins
		Beasts.AddPlayerXP(data, xp)
		if won then
			data.PvPWins = (data.PvPWins or 0) + 1
		else
			data.PvPLosses = (data.PvPLosses or 0) + 1
		end
		for _, uid in sentUids do
			local b = data.Beasts[uid]
			if b then
				Beasts.AddFullness(b, fullness)
			end
		end
		DataService.SyncToClient(player)
	end

	if player.Parent == Players then
		Remotes.GetEvent(Remotes.Events.BattleEnded):FireClient(player, {
			Winner = if won then "Player" else "Enemy",
			IsPvP = true,
			CoinsEarned = coins,
			FullnessEarned = fullness,
			CatalystEarned = 0,
			UnlockedBeastName = nil,
			RecruitedBeastName = nil,
			StageIndex = 0,
			State = viewState,
		})
	end
end

local function finishMatch(match: PvPMatch)
	ActiveMatches[match.BluePlayer] = nil
	ActiveMatches[match.RedPlayer] = nil

	local blueWon = match.State.Winner == "Player"
	local blueView = BattleCore.GetViewForSide(match.State, "Player")
	local redView = BattleCore.GetViewForSide(match.State, "Enemy")

	awardPvPParticipant(match.BluePlayer, match.BlueUids, blueWon, blueView)
	awardPvPParticipant(match.RedPlayer, match.RedUids, not blueWon, redView)
end

local schedulePvPTurnTimeout: (PvPMatch) -> ()

local function applyPvPAction(
	match: PvPMatch,
	side: "Player" | "Enemy",
	action: BattleAction
): (boolean, string?)
	if match.State.Finished then
		return false, "Match already finished."
	end
	local prevActive = match.State.ActiveSide
	local ok, events, err = BattleCore.SubmitSideAction(match.State, side, action)
	if not ok then
		return false, err
	end

	local blueView = BattleCore.GetViewForSide(match.State, "Player")
	local redView = BattleCore.GetViewForSide(match.State, "Enemy")
	local blueEvents = BattleCore.MapEventsForSide(events, "Player")
	local redEvents = BattleCore.MapEventsForSide(events, "Enemy")

	local turnEv = Remotes.GetEvent(Remotes.Events.BattleTurnResolved)
	if match.BluePlayer.Parent == Players then
		turnEv:FireClient(match.BluePlayer, { Events = blueEvents, State = blueView })
	end
	if match.RedPlayer.Parent == Players then
		turnEv:FireClient(match.RedPlayer, { Events = redEvents, State = redView })
	end

	if match.State.Finished then
		finishMatch(match)
	elseif match.State.ActiveSide ~= prevActive then
		schedulePvPTurnTimeout(match)
	end
	return true, nil
end

schedulePvPTurnTimeout = function(match: PvPMatch)
	match.TurnTimerToken += 1
	local token = match.TurnTimerToken
	local expectedSide = match.State.ActiveSide
	task.delay(match.State.TurnDurationSeconds, function()
		if
			match.State.Finished
			or match.TurnTimerToken ~= token
			or match.State.ActiveSide ~= expectedSide
		then
			return
		end
		-- 30-second turn skip: 0 moves, passes turn to opponent!
		applyPvPAction(match, expectedSide, { Type = "EndTurn" })
	end)
end

function PvPService.StartDuel(bluePlayer: Player, redPlayer: Player): (boolean, string)
	if bluePlayer == redPlayer then
		return false, "Cannot duel yourself!"
	end
	if ActiveMatches[bluePlayer] or ActiveMatches[redPlayer] then
		return false, "One of the players is already in a PvP duel!"
	end

	local blueData = DataService.GetData(bluePlayer)
	local redData = DataService.GetData(redPlayer)
	if not blueData or not redData then
		return false, "Player data not loaded."
	end

	local blueUids, blueBeasts = getSquadForPlayer(bluePlayer)
	local redUids, redBeasts = getSquadForPlayer(redPlayer)
	if #blueBeasts == 0 or #redBeasts == 0 then
		return false, "Both players need at least 1 beast!"
	end

	local matchId = HttpService:GenerateGUID(false)
	local state = BattleCore.CreatePvPBattle(
		matchId,
		bluePlayer.DisplayName,
		blueBeasts,
		blueData.ActiveTreatments,
		redPlayer.DisplayName,
		redBeasts,
		redData.ActiveTreatments
	)

	local match: PvPMatch = {
		MatchId = matchId,
		BluePlayer = bluePlayer,
		RedPlayer = redPlayer,
		BlueUids = blueUids,
		RedUids = redUids,
		State = state,
		TurnTimerToken = 0,
		DisconnectedSide = nil,
	}
	ActiveMatches[bluePlayer] = match
	ActiveMatches[redPlayer] = match

	local startEv = Remotes.GetEvent(Remotes.Events.BattleStarted)
	startEv:FireClient(bluePlayer, {
		StageName = "LIVE 3v3 PvP vs " .. redPlayer.DisplayName,
		StageIndex = 0,
		IsPvP = true,
		State = BattleCore.GetViewForSide(state, "Player"),
	})
	startEv:FireClient(redPlayer, {
		StageName = "LIVE 3v3 PvP vs " .. bluePlayer.DisplayName,
		StageIndex = 0,
		IsPvP = true,
		State = BattleCore.GetViewForSide(state, "Enemy"),
	})

	schedulePvPTurnTimeout(match)
	return true, "Live 3v3 PvP Duel started!"
end

function PvPService.HandleAction(player: Player, action: BattleAction): (boolean, string?)
	local match = ActiveMatches[player]
	if not match then
		return false, "Not in a PvP match."
	end
	local side: "Player" | "Enemy" = if match.BluePlayer == player then "Player" else "Enemy"
	return applyPvPAction(match, side, action)
end

-- Poll Colosseum BluePedestal & RedPedestal for live walk-on 3v3 matchmaking!
local function startPedestalLoop()
	task.spawn(function()
		while true do
			task.wait(0.5)
			local arenas = Workspace:FindFirstChild("Arenas")
			local arena = if arenas then arenas:FindFirstChild("Arena3v3") else nil
			local bluePad = if arena then arena:FindFirstChild("BluePedestal") else nil
			local redPad = if arena then arena:FindFirstChild("RedPedestal") else nil
			if not (bluePad and bluePad:IsA("BasePart") and redPad and redPad:IsA("BasePart")) then
				continue
			end

			local foundBlue: Player? = nil
			local foundRed: Player? = nil

			for _, plr in Players:GetPlayers() do
				if ActiveMatches[plr] then
					continue
				end
				local char = plr.Character
				local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
				if not root or not root:IsA("BasePart") then
					continue
				end
				if not foundBlue and (root.Position - bluePad.Position).Magnitude < 6.5 then
					foundBlue = plr
				elseif not foundRed and (root.Position - redPad.Position).Magnitude < 6.5 then
					foundRed = plr
				end
			end

			PedestalBluePlayer = foundBlue
			PedestalRedPlayer = foundRed

			if foundBlue and foundRed and foundBlue ~= foundRed then
				PvPService.StartDuel(foundBlue, foundRed)
			end
		end
	end)
end

function PvPService.Init()
	local getLobbyFn = Remotes.GetFunction(Remotes.Functions.GetPvPLobby)
	getLobbyFn.OnServerInvoke = function(player: Player)
		local myData = DataService.GetData(player)
		local opponents: { { UserId: number, Name: string, Level: number, InMatch: boolean } } = {}
		for _, other in Players:GetPlayers() do
			if other ~= player then
				local od = DataService.GetData(other)
				table.insert(opponents, {
					UserId = other.UserId,
					Name = other.DisplayName,
					Level = if od then od.PlayerLevel else 1,
					InMatch = ActiveMatches[other] ~= nil,
				})
			end
		end
		return {
			MyWins = if myData then (myData.PvPWins or 0) else 0,
			MyLosses = if myData then (myData.PvPLosses or 0) else 0,
			BluePedestalName = if PedestalBluePlayer then PedestalBluePlayer.DisplayName else nil,
			RedPedestalName = if PedestalRedPlayer then PedestalRedPlayer.DisplayName else nil,
			Opponents = opponents,
		}
	end

	local inviteFn = Remotes.GetFunction(Remotes.Functions.SendPvPInvite)
	inviteFn.OnServerInvoke = function(player: Player, targetUserId: any)
		if typeof(targetUserId) ~= "number" then
			return { Ok = false, Message = "Invalid player." }
		end
		if ActiveMatches[player] then
			return { Ok = false, Message = "You are already in a duel!" }
		end
		local target = Players:GetPlayerByUserId(targetUserId)
		if not target or target == player then
			return { Ok = false, Message = "Player not available." }
		end
		if ActiveMatches[target] then
			return { Ok = false, Message = target.DisplayName .. " is already in a battle!" }
		end

		local inviteId = HttpService:GenerateGUID(false)
		PendingInvites[inviteId] = {
			InviteId = inviteId,
			FromUserId = player.UserId,
			FromName = player.DisplayName,
			ToUserId = target.UserId,
			ExpiresAt = os.time() + 25,
		}
		Remotes.GetEvent(Remotes.Events.PvPInviteReceived):FireClient(target, {
			InviteId = inviteId,
			FromName = player.DisplayName,
		})
		return { Ok = true, Message = "Sent 3v3 Duel challenge to " .. target.DisplayName .. "!" }
	end

	local respondFn = Remotes.GetFunction(Remotes.Functions.RespondPvPInvite)
	respondFn.OnServerInvoke = function(player: Player, inviteId: any, accept: any)
		if typeof(inviteId) ~= "string" then
			return { Ok = false, Message = "Invalid invite." }
		end
		local inv = PendingInvites[inviteId]
		PendingInvites[inviteId] = nil
		if not inv or inv.ToUserId ~= player.UserId or os.time() > inv.ExpiresAt then
			return { Ok = false, Message = "Duel invite expired." }
		end
		local challenger = Players:GetPlayerByUserId(inv.FromUserId)
		if not challenger then
			return { Ok = false, Message = "Challenger left the server." }
		end
		if accept ~= true then
			Remotes.GetEvent(Remotes.Events.ToastMessage)
				:FireClient(challenger, player.DisplayName .. " declined your 3v3 Duel.")
			return { Ok = true, Message = "Duel declined." }
		end
		local ok, msg = PvPService.StartDuel(challenger, player)
		return { Ok = ok, Message = msg }
	end

	local actionFn = Remotes.GetFunction(Remotes.Functions.SubmitPvPAction)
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
		local ok, err = PvPService.HandleAction(player, parsed)
		return { Ok = ok, Message = err }
	end

	-- 20-second PvP Disconnect Grace Period!
	Players.PlayerRemoving:Connect(function(leavingPlayer: Player)
		local match = ActiveMatches[leavingPlayer]
		if not match or match.State.Finished then
			return
		end
		local leavingSide: "Player" | "Enemy" = if match.BluePlayer == leavingPlayer
			then "Player"
			else "Enemy"
		local stayPlayer = if leavingSide == "Player" then match.RedPlayer else match.BluePlayer
		match.DisconnectedSide = leavingSide

		if stayPlayer.Parent == Players then
			Remotes.GetEvent(Remotes.Events.ToastMessage):FireClient(
				stayPlayer,
				string.format(
					"%s disconnected — %ds grace period before forfeit win...",
					leavingPlayer.DisplayName,
					DISCONNECT_GRACE_SECONDS
				)
			)
		end

		task.delay(DISCONNECT_GRACE_SECONDS, function()
			if not match.State.Finished and match.DisconnectedSide == leavingSide then
				match.State.Finished = true
				match.State.Winner = if leavingSide == "Player" then "Enemy" else "Player"
				finishMatch(match)
			end
		end)
	end)

	startPedestalLoop()
end

return PvPService
