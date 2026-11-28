--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = {}

Remotes.FolderName = "FeedTheBeastRemotes"

Remotes.Events = {
	ProfileSync = "ProfileSync",
	RollResult = "RollResult",
	FeedResult = "FeedResult",
	OpenBeastFeed = "OpenBeastFeed",
	OpenShopModal = "OpenShopModal",
	BeastEvolved = "BeastEvolved",
	EggHatched = "EggHatched",
	BattleStarted = "BattleStarted",
	BattleTurnResolved = "BattleTurnResolved",
	BattleEnded = "BattleEnded",
	ToastMessage = "ToastMessage",
	-- Step 3: Live 3v3 PvP
	PvPInviteReceived = "PvPInviteReceived",
	PvPStatusUpdate = "PvPStatusUpdate",
	-- Step 4: Scam-Proof Trading
	TradeInviteReceived = "TradeInviteReceived",
	TradeStateUpdated = "TradeStateUpdated",
	TradeClosed = "TradeClosed",
	-- Step 5: Co-op Raid Boss Event Lobby
	RaidPartyUpdated = "RaidPartyUpdated",
	RaidStarted = "RaidStarted",
	RaidTurnResolved = "RaidTurnResolved",
	RaidEnded = "RaidEnded",
}

Remotes.Functions = {
	GetProfile = "GetProfile",
	ChooseStarter = "ChooseStarter",
	TeleportToPlot = "TeleportToPlot",
	TeleportToHub = "TeleportToHub",
	AssignPen = "AssignPen",
	RemoveFromPen = "RemoveFromPen",
	BuyCoinPen = "BuyCoinPen",
	EvolveBeast = "EvolveBeast",
	BuyEgg = "BuyEgg",
	HatchEgg = "HatchEgg",
	BuyTreatment = "BuyTreatment",
	RollEventBeast = "RollEventBeast",
	RequestRoll = "RequestRoll",
	FeedBeast = "FeedBeast",
	SellFood = "SellFood",
	CookCombineFood = "CookCombineFood",
	ToggleMoveLock = "ToggleMoveLock",
	StartPvEBattle = "StartPvEBattle",
	SubmitBattleAction = "SubmitBattleAction",
	ToggleBattleAuto = "ToggleBattleAuto",
	-- Step 3: Live 3v3 PvP
	GetPvPLobby = "GetPvPLobby",
	SendPvPInvite = "SendPvPInvite",
	RespondPvPInvite = "RespondPvPInvite",
	SubmitPvPAction = "SubmitPvPAction",
	-- Step 4: Scam-Proof Trading
	SendTradeInvite = "SendTradeInvite",
	RespondTradeInvite = "RespondTradeInvite",
	TradeToggleBeast = "TradeToggleBeast",
	TradeSetFood = "TradeSetFood",
	TradeToggleReady = "TradeToggleReady",
	TradeFinalConfirm = "TradeFinalConfirm",
	TradeCancel = "TradeCancel",
	-- Step 5: Co-op Raid Boss Event Lobby
	GetRaidLobby = "GetRaidLobby",
	TeleportToRaidLobby = "TeleportToRaidLobby",
	RaidCreateParty = "RaidCreateParty",
	RaidJoinParty = "RaidJoinParty",
	RaidLeaveParty = "RaidLeaveParty",
	RaidStartBattle = "RaidStartBattle",
	RaidSubmitAction = "RaidSubmitAction",
}

function Remotes.InitServer(): Folder
	local existing = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	local folder: Folder
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = ReplicatedStorage
	end

	for _, eventName in Remotes.Events do
		if not folder:FindFirstChild(eventName) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = eventName
			remote.Parent = folder
		end
	end

	for _, funcName in Remotes.Functions do
		if not folder:FindFirstChild(funcName) then
			local remote = Instance.new("RemoteFunction")
			remote.Name = funcName
			remote.Parent = folder
		end
	end

	return folder
end

function Remotes.GetFolder(): Folder
	return ReplicatedStorage:WaitForChild(Remotes.FolderName) :: Folder
end

function Remotes.GetEvent(name: string): RemoteEvent
	return Remotes.GetFolder():WaitForChild(name) :: RemoteEvent
end

function Remotes.GetFunction(name: string): RemoteFunction
	return Remotes.GetFolder():WaitForChild(name) :: RemoteFunction
end

return Remotes
