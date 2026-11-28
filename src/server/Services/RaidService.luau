--!strict
-- Authoritative Co-op Raid Boss Event Lobby Service (PRD v2.1 Step 5)
-- Supports UI teleport to dedicated RaidEventArena, 1..5 player parties (up to 15 beasts),
-- dynamic Raid Boss scaling, simultaneous 25s party turns, and shared Catalyst + Special Beast rewards!

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local RaidCore =
	require(Shared:WaitForChild("BattleEngine"):WaitForChild("RaidCore") :: ModuleScript)

local DataService = require("./DataService")

type RaidPartyView = Types.RaidPartyView
type RaidBattleState = Types.RaidBattleState

local RaidService = {}
local rng = Random.new()

local SPECIAL_DROP_CHANCE = 0.20

type RaidParty = {
	PartyId: string,
	Host: Player,
	BossId: string,
	Members: { Player },
	ActiveRaid: ActiveRaidSession?,
}

type ActiveRaidSession = {
	Party: RaidParty,
	State: RaidBattleState,
	TurnTimerToken: number,
}

local Parties: { [string]: RaidParty } = {}
local PlayerParty: { [Player]: RaidParty } = {}

local function getPlayerBeasts(player: Player): { Types.BeastInstance }
	local data = DataService.GetData(player)
	local list: { Types.BeastInstance } = {}
	if not data then
		return list
	end
	for _, uid in data.BattlePartyUids do
		if data.Beasts[uid] and #list < 3 then
			table.insert(list, data.Beasts[uid])
		end
	end
	if #list == 0 then
		for _, b in data.Beasts do
			table.insert(list, b)
			if #list >= 3 then
				break
			end
		end
	end
	return list
end

local function buildPartyView(party: RaidParty): RaidPartyView
	local members: { Types.RaidPartyMember } = {}
	local totalBeasts = 0
	for _, plr in party.Members do
		local bCount = #getPlayerBeasts(plr)
		totalBeasts += bCount
		table.insert(members, {
			UserId = plr.UserId,
			Name = plr.DisplayName,
			BeastCount = bCount,
			Ready = true,
		})
	end
	return {
		PartyId = party.PartyId,
		HostUserId = party.Host.UserId,
		HostName = party.Host.DisplayName,
		BossId = party.BossId,
		InProgress = party.ActiveRaid ~= nil,
		Members = members,
		TotalBeasts = math.min(RaidCore.MAX_PARTY_BEASTS, totalBeasts),
		MaxPlayers = RaidCore.MAX_PARTY_PLAYERS,
	}
end

local function broadcastParties()
	local list: { RaidPartyView } = {}
	for _, p in Parties do
		table.insert(list, buildPartyView(p))
	end
	Remotes.GetEvent(Remotes.Events.RaidPartyUpdated):FireAllClients(list)
end

function RaidService.TeleportPlayerToRaidLobby(player: Player): (boolean, string)
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return false, "Character not ready."
	end
	local arenas = Workspace:FindFirstChild("Arenas")
	local raidArena = if arenas then arenas:FindFirstChild("RaidEventArena") else nil
	local lobbySpawn = if raidArena then raidArena:FindFirstChild("RaidLobbySpawn") else nil
	local targetCF = if lobbySpawn and lobbySpawn:IsA("BasePart")
		then lobbySpawn.CFrame * CFrame.new(0, 3.5, 0)
		else CFrame.new(0, 265, -648)
	root.CFrame = targetCF
	return true, "Teleported to the Raid Boss Event Lobby!"
end

local function finishRaid(session: ActiveRaidSession)
	local party = session.Party
	party.ActiveRaid = nil
	local bossDef = RaidCore.Bosses[session.State.BossId] or RaidCore.Bosses["obsidian_dragon_king"]
	local won = session.State.Victory
	local endEv = Remotes.GetEvent(Remotes.Events.RaidEnded)

	for _, plr in party.Members do
		local data = DataService.GetData(plr)
		local specialName: string? = nil
		if data and won then
			data.Coins += bossDef.RewardCoins
			data.EvolutionCatalysts = (data.EvolutionCatalysts or 0) + 1
			data.RaidsCleared = (data.RaidsCleared or 0) + 1
			Beasts.AddPlayerXP(data, bossDef.RewardPlayerXP)
			for _, uid in data.BattlePartyUids do
				local b = data.Beasts[uid]
				if b then
					Beasts.AddFullness(b, bossDef.RewardFullness)
				end
			end
			if rng:NextNumber() <= SPECIAL_DROP_CHANCE then
				local spId = Beasts.SpecialBeasts[rng:NextInteger(1, #Beasts.SpecialBeasts)]
				local granted = DataService.GrantBeast(plr, spId)
				if granted then
					specialName = Beasts.Species[spId].Name
				end
			end
			DataService.SyncToClient(plr)
		end

		if plr.Parent == Players then
			endEv:FireClient(plr, {
				Victory = won,
				BossName = bossDef.Name,
				CoinsEarned = if won then bossDef.RewardCoins else 0,
				FullnessEarned = if won then bossDef.RewardFullness else 0,
				CatalystEarned = if won then 1 else 0,
				SpecialBeastName = specialName,
				State = session.State,
			})
		end
	end
	broadcastParties()
end

local scheduleRaidTurnTimeout: (ActiveRaidSession) -> ()

local function triggerBossPhase(session: ActiveRaidSession)
	if session.State.Finished then
		return
	end
	local bossEvents = RaidCore.ResolveBossPhase(session.State)
	local ev = Remotes.GetEvent(Remotes.Events.RaidTurnResolved)
	for _, plr in session.Party.Members do
		if plr.Parent == Players then
			ev:FireClient(plr, { Events = bossEvents, State = session.State })
		end
	end
	if session.State.Finished then
		finishRaid(session)
	else
		scheduleRaidTurnTimeout(session)
	end
end

scheduleRaidTurnTimeout = function(session: ActiveRaidSession)
	session.TurnTimerToken += 1
	local token = session.TurnTimerToken
	task.delay(RaidCore.RAID_TURN_SECONDS, function()
		if session.State.Finished or session.TurnTimerToken ~= token then
			return
		end
		triggerBossPhase(session)
	end)
end

local function removePlayerFromParty(player: Player)
	local party = PlayerParty[player]
	if not party then
		return
	end
	PlayerParty[player] = nil
	for i, plr in party.Members do
		if plr == player then
			table.remove(party.Members, i)
			break
		end
	end
	if #party.Members == 0 then
		Parties[party.PartyId] = nil
	elseif party.Host == player then
		party.Host = party.Members[1]
	end
	broadcastParties()
end

function RaidService.Init()
	local getLobbyFn = Remotes.GetFunction(Remotes.Functions.GetRaidLobby)
	getLobbyFn.OnServerInvoke = function(player: Player)
		local list: { RaidPartyView } = {}
		for _, p in Parties do
			table.insert(list, buildPartyView(p))
		end
		local myParty = PlayerParty[player]
		return {
			Parties = list,
			MyPartyId = if myParty then myParty.PartyId else nil,
		}
	end

	local tpFn = Remotes.GetFunction(Remotes.Functions.TeleportToRaidLobby)
	tpFn.OnServerInvoke = function(player: Player)
		local ok, msg = RaidService.TeleportPlayerToRaidLobby(player)
		return { Ok = ok, Message = msg }
	end

	local createFn = Remotes.GetFunction(Remotes.Functions.RaidCreateParty)
	createFn.OnServerInvoke = function(player: Player, bossId: any)
		if PlayerParty[player] then
			removePlayerFromParty(player)
		end
		local chosenBoss = if typeof(bossId) == "string" and RaidCore.Bosses[bossId]
			then bossId
			else RaidCore.BossOrder[1]
		local partyId = HttpService:GenerateGUID(false)
		local party: RaidParty = {
			PartyId = partyId,
			Host = player,
			BossId = chosenBoss,
			Members = { player },
			ActiveRaid = nil,
		}
		Parties[partyId] = party
		PlayerParty[player] = party
		RaidService.TeleportPlayerToRaidLobby(player)
		broadcastParties()
		return {
			Ok = true,
			PartyId = partyId,
			Message = "Created Raid Party & teleported to Raid Lobby!",
		}
	end

	local joinFn = Remotes.GetFunction(Remotes.Functions.RaidJoinParty)
	joinFn.OnServerInvoke = function(player: Player, partyId: any)
		if typeof(partyId) ~= "string" then
			return { Ok = false, Message = "Invalid party." }
		end
		local party = Parties[partyId]
		if not party then
			return { Ok = false, Message = "Raid party no longer exists." }
		end
		if party.ActiveRaid then
			return { Ok = false, Message = "That Raid is already in progress!" }
		end
		if #party.Members >= RaidCore.MAX_PARTY_PLAYERS then
			return { Ok = false, Message = "Party is full (5/5 players)!" }
		end
		if PlayerParty[player] then
			removePlayerFromParty(player)
		end
		table.insert(party.Members, player)
		PlayerParty[player] = party
		RaidService.TeleportPlayerToRaidLobby(player)
		broadcastParties()
		return { Ok = true, Message = "Joined " .. party.Host.DisplayName .. "'s Raid Party!" }
	end

	local leaveFn = Remotes.GetFunction(Remotes.Functions.RaidLeaveParty)
	leaveFn.OnServerInvoke = function(player: Player)
		removePlayerFromParty(player)
		return { Ok = true, Message = "Left Raid Party." }
	end

	local startFn = Remotes.GetFunction(Remotes.Functions.RaidStartBattle)
	startFn.OnServerInvoke = function(player: Player)
		local party = PlayerParty[player]
		if not party then
			return { Ok = false, Message = "Create or join a Raid Party first!" }
		end
		if party.Host ~= player then
			return { Ok = false, Message = "Only the Party Host can launch the Raid!" }
		end
		if party.ActiveRaid then
			return { Ok = false, Message = "Raid already active!" }
		end

		local inputs: { RaidCore.PartyEntryInput } = {}
		for _, member in party.Members do
			local beasts = getPlayerBeasts(member)
			local data = DataService.GetData(member)
			if #beasts > 0 then
				table.insert(inputs, {
					UserId = member.UserId,
					Name = member.DisplayName,
					Beasts = beasts,
					ActiveTreatments = if data then data.ActiveTreatments else nil,
				})
			end
		end
		if #inputs == 0 then
			return { Ok = false, Message = "Party needs at least 1 beast!" }
		end

		local state =
			RaidCore.CreateRaidBattle(HttpService:GenerateGUID(false), party.BossId, inputs)
		local session: ActiveRaidSession = {
			Party = party,
			State = state,
			TurnTimerToken = 0,
		}
		party.ActiveRaid = session

		local startEv = Remotes.GetEvent(Remotes.Events.RaidStarted)
		for _, member in party.Members do
			if member.Parent == Players then
				startEv:FireClient(member, { State = state })
			end
		end

		scheduleRaidTurnTimeout(session)
		broadcastParties()
		return { Ok = true, Message = "CO-OP RAID LAUNCHED!" }
	end

	local actionFn = Remotes.GetFunction(Remotes.Functions.RaidSubmitAction)
	actionFn.OnServerInvoke = function(player: Player, action: any)
		local party = PlayerParty[player]
		if not party or not party.ActiveRaid then
			return { Ok = false, Message = "No active Raid!" }
		end
		local session = party.ActiveRaid
		if typeof(action) ~= "table" then
			return { Ok = false, Message = "Invalid action." }
		end

		if action.Type == "EndTurn" then
			RaidCore.EndPlayerTurn(session.State, player.UserId)
			local ev = Remotes.GetEvent(Remotes.Events.RaidTurnResolved)
			for _, member in party.Members do
				if member.Parent == Players then
					ev:FireClient(member, { Events = {}, State = session.State })
				end
			end
			if RaidCore.AllPlayersEnded(session.State) then
				triggerBossPhase(session)
			end
			return { Ok = true }
		elseif action.Type == "Move" then
			local localSlot = if typeof(action.ActorSlot) == "number" then action.ActorSlot else 1
			local moveSlot = if typeof(action.MoveSlot) == "number" then action.MoveSlot else 1
			local ok, events, err =
				RaidCore.SubmitPartyMove(session.State, player.UserId, localSlot, moveSlot)
			if not ok then
				return { Ok = false, Message = err }
			end
			local ev = Remotes.GetEvent(Remotes.Events.RaidTurnResolved)
			for _, member in party.Members do
				if member.Parent == Players then
					ev:FireClient(member, { Events = events, State = session.State })
				end
			end
			if session.State.Finished then
				finishRaid(session)
			end
			return { Ok = true }
		end
		return { Ok = false, Message = "Unknown Raid action." }
	end

	Players.PlayerRemoving:Connect(removePlayerFromParty)
end

return RaidService
