--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

local ServerPackages = ServerScriptService:WaitForChild("ServerPackages")
local ProfileStore = require(ServerPackages:WaitForChild("ProfileStore") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local PROFILE_TEMPLATE: PlayerProfile = {
	SchemaVersion = 2,
	Coins = 100,
	PlaytimeSeconds = 0,
	HighestPvEStage = 0,
	PvPRating = 1000,
	UnlockedPens = 3,
	ActivePenUids = {},
	BattlePartyUids = {},
	Beasts = {},
	FoodInventory = {},
	PityCounters = {
		Rare = 0,
		Epic = 0,
	},
	FreeRolls = {
		Count = 5,
		LastRegenTimestamp = 0,
	},
	Beastiary = {},
	Cookbook = {},
	PlotTheme = "Meadow",
}

local DataService = {}
local PlayerStore = ProfileStore.New("FeedTheBeast_Alpha_v2", PROFILE_TEMPLATE)
local ActiveProfiles: { [Player]: any } = {}
local OnLoadedCallbacks: { (Player, PlayerProfile) -> () } = {}
local OnUpdatedCallbacks: { (Player, PlayerProfile) -> () } = {}

local function ensureStarterTeam(player: Player, data: PlayerProfile)
	local count = 0
	for _ in data.Beasts do
		count += 1
	end
	if count >= 3 then
		return
	end

	-- Give all 3 starter beasts so players can immediately feed in 3 pens and run 3v3 battles
	for i, speciesId in Beasts.Starters do
		local alreadyHasSpecies = false
		for _, existing in data.Beasts do
			if existing.SpeciesId == speciesId then
				alreadyHasSpecies = true
				break
			end
		end
		if not alreadyHasSpecies then
			local uid = HttpService:GenerateGUID(false)
			local starter = Beasts.CreateInstance(speciesId, uid, player.UserId)
			data.Beasts[uid] = starter
			data.ActivePenUids[i] = uid
			table.insert(data.BattlePartyUids, uid)
			data.Beastiary[speciesId] = true
		end
	end

	if data.UnlockedPens < 3 then
		data.UnlockedPens = 3
	end

	-- Starter foods so players can immediately click a beast and try stats + move teaching + mutation
	if next(data.FoodInventory) == nil then
		data.FoodInventory["crunchy_apple"] = 2
		data.FoodInventory["magma_pepper"] = 1
		data.FoodInventory["volt_jelly"] = 1
		data.Cookbook["crunchy_apple"] = true
		data.Cookbook["magma_pepper"] = true
		data.Cookbook["volt_jelly"] = true
	end

	if data.FreeRolls.LastRegenTimestamp <= 0 then
		data.FreeRolls.LastRegenTimestamp = os.time()
	end
end

function DataService.OnProfileLoaded(callback: (Player, PlayerProfile) -> ())
	table.insert(OnLoadedCallbacks, callback)
	for player, profile in ActiveProfiles do
		task.spawn(callback, player, profile.Data)
	end
end

function DataService.OnProfileUpdated(callback: (Player, PlayerProfile) -> ())
	table.insert(OnUpdatedCallbacks, callback)
end

function DataService.GetData(player: Player): PlayerProfile?
	local profile = ActiveProfiles[player]
	return if profile then profile.Data else nil
end

function DataService.SyncToClient(player: Player)
	local data = DataService.GetData(player)
	if not data then
		return
	end
	for _, cb in OnUpdatedCallbacks do
		task.spawn(cb, player, data)
	end
	Remotes.GetEvent(Remotes.Events.ProfileSync):FireClient(player, data)
end

local function onPlayerAdded(player: Player)
	local profile = PlayerStore:StartSessionAsync("Player_" .. tostring(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})

	if not profile then
		player:Kick("Unable to load your Feed the Beast save data. Please rejoin!")
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		ActiveProfiles[player] = nil
		if player.Parent == Players then
			player:Kick("Your save session ended on another server.")
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	ensureStarterTeam(player, profile.Data)
	ActiveProfiles[player] = profile

	for _, cb in OnLoadedCallbacks do
		task.spawn(cb, player, profile.Data)
	end

	DataService.SyncToClient(player)
end

local function onPlayerRemoving(player: Player)
	local profile = ActiveProfiles[player]
	if profile then
		profile:EndSession()
		ActiveProfiles[player] = nil
	end
end

function DataService.Init()
	local getProfileFn = Remotes.GetFunction(Remotes.Functions.GetProfile)
	getProfileFn.OnServerInvoke = function(player: Player)
		local started = os.clock()
		while
			not ActiveProfiles[player]
			and player.Parent == Players
			and (os.clock() - started) < 10
		do
			task.wait(0.1)
		end
		return DataService.GetData(player)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return DataService
