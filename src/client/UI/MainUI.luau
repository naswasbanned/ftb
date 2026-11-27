--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

local UIFolder = script.Parent
local UIHelpers = require(UIFolder:WaitForChild("UIHelpers") :: ModuleScript)
local FoodRollModal = require(UIFolder:WaitForChild("FoodRollModal") :: ModuleScript)
local ClickFeedModal = require(UIFolder:WaitForChild("ClickFeedModal") :: ModuleScript)
local BookModal = require(UIFolder:WaitForChild("BookModal") :: ModuleScript)
local TeamSelectModal = require(UIFolder:WaitForChild("TeamSelectModal") :: ModuleScript)
local BattleHUD = require(UIFolder:WaitForChild("BattleHUD") :: ModuleScript)

local ClientRoot = UIFolder.Parent
local BattleArenaController = require(
	ClientRoot:WaitForChild("Controllers"):WaitForChild("BattleArenaController") :: ModuleScript
)

type PlayerProfile = Types.PlayerProfile
type BattleState = Types.BattleState

local MainUI = {}

function MainUI.Init()
	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	local currentProfile: PlayerProfile? = nil
	local inBattle = false

	local screen = Instance.new("ScreenGui")
	screen.Name = "FeedTheBeastUI"
	screen.ResetOnSpawn = false
	screen.Parent = playerGui

	-- Top Status Bar (hidden during 3D battle so BattleHUD banner owns the top!)
	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.fromOffset(540, 46)
	topBar.Position = UDim2.new(0.5, -270, 0, 10)
	topBar.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
	topBar.BackgroundTransparency = 0.12
	topBar.Parent = screen
	UIHelpers.MakeCorner(topBar, 10)
	UIHelpers.MakeStroke(topBar, Color3.fromRGB(64, 76, 104), 1.5)

	local statsLabel = Instance.new("TextLabel")
	statsLabel.Size = UDim2.fromScale(1, 1)
	statsLabel.BackgroundTransparency = 1
	statsLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	statsLabel.Font = Enum.Font.GothamBold
	statsLabel.TextSize = 14
	statsLabel.Text = "Loading Feed the Beast..."
	statsLabel.Parent = topBar

	-- Toast Banner
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(560, 34)
	toastLabel.Position = UDim2.new(0.5, -280, 0, 92)
	toastLabel.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
	toastLabel.BackgroundTransparency = 0.16
	toastLabel.TextColor3 = Color3.fromRGB(255, 232, 128)
	toastLabel.Font = Enum.Font.GothamMedium
	toastLabel.TextSize = 13
	toastLabel.Visible = false
	toastLabel.ZIndex = 10
	toastLabel.Parent = screen
	UIHelpers.MakeCorner(toastLabel, 8)

	local function showToast(msg: string)
		toastLabel.Text = msg
		toastLabel.Visible = true
		task.delay(3.5, function()
			if toastLabel.Text == msg then
				toastLabel.Visible = false
			end
		end)
	end

	-- Bottom Navigation Bar (hidden during 3D battle)
	local nav = Instance.new("Frame")
	nav.Name = "NavBar"
	nav.Size = UDim2.fromOffset(500, 56)
	nav.Position = UDim2.new(0.5, -250, 1, -68)
	nav.BackgroundTransparency = 1
	nav.Parent = screen

	local navLayout = Instance.new("UIListLayout")
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	navLayout.Padding = UDim.new(0, 10)
	navLayout.Parent = nav

	local rollNavBtn = UIHelpers.MakeButton({
		Name = "RollBtn",
		Text = "Roll Food",
		Size = UDim2.fromOffset(145, 48),
		Color = Color3.fromRGB(235, 134, 38),
		Parent = nav,
	})
	local bookNavBtn = UIHelpers.MakeButton({
		Name = "BookBtn",
		Text = "Book / Inventory",
		Size = UDim2.fromOffset(165, 48),
		Color = Color3.fromRGB(56, 152, 214),
		Parent = nav,
	})
	local battleNavBtn = UIHelpers.MakeButton({
		Name = "BattleBtn",
		Text = "Battle 3v3",
		Size = UDim2.fromOffset(145, 48),
		Color = Color3.fromRGB(214, 62, 72),
		Parent = nav,
	})

	-- Mount modular UI components
	local rollModal = FoodRollModal.Create(screen, showToast)
	local feedModal = ClickFeedModal.Create(screen, showToast)
	local bookModal = BookModal.Create(screen)
	local teamModal = TeamSelectModal.Create(screen, showToast)

	local latestBattleState: BattleState? = nil
	local battleHUD = BattleHUD.Create(screen, function(newTargetIdx: number)
		if latestBattleState then
			BattleArenaController.SyncState(latestBattleState, newTargetIdx)
		end
	end, function(mult: number)
		BattleArenaController.SetSpeedMultiplier(mult)
	end)

	-- Clicking a 3D Enemy Beast in Workspace.BattleArena updates the HUD target!
	BattleArenaController.SetOnEnemyClicked(function(enemySlot: number)
		battleHUD.SetSelectedTarget(enemySlot)
	end)

	local function closeAllModals()
		rollModal.SetVisible(false)
		feedModal.SetVisible(false)
		bookModal.SetVisible(false)
		teamModal.SetVisible(false)
	end

	local function refreshTopBar()
		local data = currentProfile
		if not data then
			return
		end
		local beastDisc = 0
		for _ in data.Beastiary do
			beastDisc += 1
		end
		local foodDisc = 0
		for _ in data.Cookbook do
			foodDisc += 1
		end
		statsLabel.Text = string.format(
			"Coins: %d  |  Free Rolls: %d  |  Beasts: %d/%d  |  Foods: %d/%d",
			data.Coins,
			data.FreeRolls.Count,
			beastDisc,
			#Beasts.SpeciesOrder,
			foodDisc,
			#Foods.OrderedIds
		)
	end

	-- Nav Button Handlers
	rollNavBtn.MouseButton1Click:Connect(function()
		if inBattle then
			return
		end
		local willOpen = not rollModal.IsVisible()
		closeAllModals()
		rollModal.SetVisible(willOpen)
		if willOpen then
			rollModal.Refresh(currentProfile)
		end
	end)

	bookNavBtn.MouseButton1Click:Connect(function()
		if inBattle then
			return
		end
		local willOpen = not bookModal.IsVisible()
		closeAllModals()
		bookModal.SetVisible(willOpen)
		if willOpen then
			bookModal.Refresh(currentProfile)
		end
	end)

	battleNavBtn.MouseButton1Click:Connect(function()
		if inBattle then
			return
		end
		local willOpen = not teamModal.IsVisible()
		closeAllModals()
		teamModal.SetVisible(willOpen)
		if willOpen then
			teamModal.Refresh(currentProfile)
		end
	end)

	-- Remote Event Listeners
	Remotes.GetEvent(Remotes.Events.OpenBeastFeed).OnClientEvent:Connect(function(beastUid: string)
		if inBattle then
			showToast("Finish your 3v3 battle before feeding beasts!")
			return
		end
		closeAllModals()
		feedModal.OpenForBeast(beastUid, currentProfile)
	end)

	Remotes.GetEvent(Remotes.Events.ProfileSync).OnClientEvent
		:Connect(function(profile: PlayerProfile)
			currentProfile = profile
			refreshTopBar()
			if rollModal.IsVisible() then
				rollModal.Refresh(profile)
			end
			if feedModal.IsVisible() then
				feedModal.Refresh(profile)
			end
			if bookModal.IsVisible() then
				bookModal.Refresh(profile)
			end
			if teamModal.IsVisible() then
				teamModal.Refresh(profile)
			end
		end)

	Remotes.GetEvent(Remotes.Events.BattleStarted).OnClientEvent:Connect(function(payload: any)
		inBattle = true
		latestBattleState = payload.State
		closeAllModals()
		topBar.Visible = false
		nav.Visible = false

		battleHUD.Refresh(payload.State)
		battleHUD.SetTicker(
			string.format(
				"Stage %d: %s — 3v3 Arena Fight!",
				payload.StageIndex,
				payload.StageName
			)
		)
		BattleArenaController.StartBattle(payload.State, battleHUD.GetSelectedTarget())

		if payload.InitEvents and #payload.InitEvents > 0 then
			battleHUD.SetTicker(battleHUD.FormatEvents(payload.InitEvents))
			BattleArenaController.PlayEvents(
				payload.InitEvents,
				payload.State,
				battleHUD.GetSelectedTarget()
			)
		end
	end)

	Remotes.GetEvent(Remotes.Events.BattleTurnResolved).OnClientEvent:Connect(function(payload: any)
		latestBattleState = payload.State
		battleHUD.Refresh(payload.State)
		if payload.Events and #payload.Events > 0 then
			battleHUD.SetTicker(battleHUD.FormatEvents(payload.Events))
			BattleArenaController.PlayEvents(
				payload.Events,
				payload.State,
				battleHUD.GetSelectedTarget()
			)
		end
	end)

	Remotes.GetEvent(Remotes.Events.BattleEnded).OnClientEvent:Connect(function(payload: any)
		latestBattleState = payload.State
		battleHUD.Refresh(payload.State)
		BattleArenaController.SyncState(payload.State, battleHUD.GetSelectedTarget())

		local msg = if payload.Winner == "Player"
			then string.format(
				"3v3 VICTORY! +%d Coins & +%d XP to your squad!",
				payload.CoinsEarned,
				payload.XPEarned or 0
			)
			else "3v3 DEFEAT! Click your beasts in the pens to feed them stronger moves!"
		showToast(msg)

		task.delay(2.2, function()
			inBattle = false
			latestBattleState = nil
			battleHUD.SetVisible(false)
			BattleArenaController.EndBattle()
			topBar.Visible = true
			nav.Visible = true
		end)
	end)

	-- Fetch initial profile
	task.spawn(function()
		local initial = Remotes.GetFunction(Remotes.Functions.GetProfile):InvokeServer()
		if initial then
			currentProfile = initial
			refreshTopBar()
		end
	end)
end

return MainUI
