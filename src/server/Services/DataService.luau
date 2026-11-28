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

local MAX_BEAST_VAULT = 30

local PROFILE_TEMPLATE: PlayerProfile = {
	SchemaVersion = 4,
	HasChosenStarter = false,
	PlayerLevel = 1,
	PlayerXP = 0,
	Coins = 100,
	EvolutionCatalysts = 0,
	PlaytimeSeconds = 0,
	HighestPvEStage = 0,
	PvEStageStars = {},
	PvPRating = 1000,
	PvPWins = 0,
	PvPLosses = 0,
	RaidsCleared = 0,
	UnlockedPens = 3,
	CoinPensBought = 0,
	ActivePenUids = {},
	BattlePartyUids = {},
	Beasts = {},
	FoodInventory = {},
	ActiveEgg = nil,
	ActiveTreatments = {},
	EventBeastPity = 0,
	PityCounters = {
		Rare = 0,
		Epic = 0,
		Mythic = 0,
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
-- Keep store key "FeedTheBeast_Alpha_v3" so existing test saves reconcile cleanly without wiping!
local PlayerStore = ProfileStore.New("FeedTheBeast_Alpha_v3", PROFILE_TEMPLATE)
local ActiveProfiles: { [Player]: any } = {}
local OnLoadedCallbacks: { (Player, PlayerProfile) -> () } = {}
local OnUpdatedCallbacks: { (Player, PlayerProfile) -> () } = {}

function DataService.CountOwnedBeasts(data: PlayerProfile): number
	local count = 0
	for _ in data.Beasts do
		count += 1
	end
	return count
end

function DataService.GrantBeast(player: Player, speciesId: string): (Types.BeastInstance?, string?)
	local data = DataService.GetData(player)
	if not data or not Beasts.Species[speciesId] then
		return nil, "Invalid species."
	end
	if DataService.CountOwnedBeasts(data) >= MAX_BEAST_VAULT then
		return nil, "Your Beast Vault is full (30/30)!"
	end

	local uid = HttpService:GenerateGUID(false)
	local beast = Beasts.CreateInstance(speciesId, uid, player.UserId)
	data.Beasts[uid] = beast
	data.Beastiary[speciesId] = true

	-- Auto-place into an empty Feeding Pen if available
	for penIdx = 1, data.UnlockedPens do
		if not data.ActivePenUids[penIdx] then
			data.ActivePenUids[penIdx] = uid
			break
		end
	end

	-- Auto-add to battle squad if under 3
	if #data.BattlePartyUids < 3 then
		table.insert(data.BattlePartyUids, uid)
	end

	return beast, nil
end

function DataService.ChooseStarter(player: Player, speciesId: string): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	if data.HasChosenStarter then
		return false, "You already chose your starter beast!"
	end

	local isValidStarter = false
	for _, s in Beasts.Starters do
		if s == speciesId then
			isValidStarter = true
			break
		end
	end
	if not isValidStarter then
		return false, "Invalid starter choice."
	end

	data.HasChosenStarter = true
	DataService.GrantBeast(player, speciesId)

	data.FoodInventory["crunchy_apple"] = 5
	data.FoodInventory["chili_nibble"] = 5
	data.FoodInventory["spicy_halo_cookie"] = 1
	data.FoodInventory["magma_pepper"] = 1
	data.Cookbook["crunchy_apple"] = true
	data.Cookbook["chili_nibble"] = true
	data.Cookbook["spicy_halo_cookie"] = true
	data.Cookbook["magma_pepper"] = true
	data.FreeRolls.LastRegenTimestamp = os.time()

	DataService.SyncToClient(player)
	return true, string.format("Welcome! %s joined Pen #1!", Beasts.Species[speciesId].Name)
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

function DataService.SaveNow(player: Player)
	local profile = ActiveProfiles[player]
	if profile and typeof(profile.Save) == "function" then
		pcall(function()
			profile:Save()
		end)
	end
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

	local d = profile.Data
	if d.FreeRolls.LastRegenTimestamp <= 0 then
		d.FreeRolls.LastRegenTimestamp = os.time()
	end
	if not d.PityCounters.Mythic then
		d.PityCounters.Mythic = 0
	end
	if not d.ActiveTreatments then
		d.ActiveTreatments = {}
	end
	if not d.EvolutionCatalysts then
		d.EvolutionCatalysts = 0
	end
	if not d.EventBeastPity then
		d.EventBeastPity = 0
	end
	if not d.PvPWins then
		d.PvPWins = 0
	end
	if not d.PvPLosses then
		d.PvPLosses = 0
	end
	if not d.RaidsCleared then
		d.RaidsCleared = 0
	end
	if not d.PvEStageStars then
		d.PvEStageStars = {}
	end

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

	local chooseStarterFn = Remotes.GetFunction(Remotes.Functions.ChooseStarter)
	chooseStarterFn.OnServerInvoke = function(player: Player, speciesId: any)
		if typeof(speciesId) ~= "string" then
			return { Ok = false, Message = "Invalid starter selection." }
		end
		local ok, msg = DataService.ChooseStarter(player, speciesId)
		return { Ok = ok, Message = msg }
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return DataService
