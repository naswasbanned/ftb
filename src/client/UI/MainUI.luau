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
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = playerGui

	-- Top Status Bar (includes Player Level toward Lv.50 Trading Unlock!)
	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.fromOffset(640, 46)
	topBar.Position = UDim2.new(0.5, -320, 0, 10)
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
	statsLabel.TextSize = 13
	statsLabel.Text = "Loading Feed the Beast..."
	statsLabel.Parent = topBar

	-- Toast Banner
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(580, 34)
	toastLabel.Position = UDim2.new(0.5, -290, 0, 112)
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

	-- First-Join Starter Picker Modal (Q11: Choose 1 Starter Beast!)
	local starterModal = Instance.new("Frame")
	starterModal.Name = "StarterPickerModal"
	starterModal.AnchorPoint = Vector2.new(0.5, 0.5)
	starterModal.Size = UDim2.fromScale(0.74, 0.60)
	starterModal.Position = UDim2.fromScale(0.5, 0.5)
	starterModal.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
	starterModal.Visible = false
	starterModal.ZIndex = 8
	starterModal.Parent = screen
	UIHelpers.MakeCorner(starterModal, 14)
	UIHelpers.MakeStroke(starterModal, Color3.fromRGB(240, 184, 54), 2)

	local starterConstraint = Instance.new("UISizeConstraint")
	starterConstraint.MinSize = Vector2.new(360, 210)
	starterConstraint.MaxSize = Vector2.new(600, 300)
	starterConstraint.Parent = starterModal

	local starterTitle = Instance.new("TextLabel")
	starterTitle.Size = UDim2.new(1, -24, 0, 34)
	starterTitle.Position = UDim2.fromOffset(12, 12)
	starterTitle.BackgroundTransparency = 1
	starterTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	starterTitle.Font = Enum.Font.GothamBlack
	starterTitle.TextSize = 20
	starterTitle.Text = "Choose Your Starter Beast!"
	starterTitle.Parent = starterModal

	local starterSub = Instance.new("TextLabel")
	starterSub.Size = UDim2.new(1, -24, 0, 22)
	starterSub.Position = UDim2.fromOffset(12, 46)
	starterSub.BackgroundTransparency = 1
	starterSub.TextColor3 = Color3.fromRGB(198, 214, 238)
	starterSub.Font = Enum.Font.GothamMedium
	starterSub.TextSize = 13
	starterSub.Text = "Pick 1 partner to begin — earn more beasts in PvE Stages & Eggs!"
	starterSub.Parent = starterModal

	local starterRow = Instance.new("Frame")
	starterRow.Size = UDim2.new(1, -28, 1, -94)
	starterRow.Position = UDim2.fromOffset(14, 78)
	starterRow.BackgroundTransparency = 1
	starterRow.Parent = starterModal

	local starterLayout = Instance.new("UIListLayout")
	starterLayout.FillDirection = Enum.FillDirection.Horizontal
	starterLayout.Padding = UDim.new(0, 10)
	starterLayout.Parent = starterRow

	for _, speciesId in Beasts.Starters do
		local sp = Beasts.Species[speciesId]
		local btn = UIHelpers.MakeButton({
			Name = "Choose_" .. speciesId,
			Text = string.format(
				"%s\n[%s]\n\nHP:%d  ATK:%d\nDEF:%d  SPD:%d\n\nCLICK TO PICK",
				sp.Name,
				sp.Element,
				sp.BaseStats.HP,
				sp.BaseStats.ATK,
				sp.BaseStats.DEF,
				sp.BaseStats.SPD
			),
			Size = UDim2.new(1 / 3, -7, 1, 0),
			Color = Color3.fromRGB(
				math.floor(sp.Color[1] * 0.45),
				math.floor(sp.Color[2] * 0.45),
				math.floor(sp.Color[3] * 0.45)
			),
			TextSize = 13,
			Parent = starterRow,
		})
		UIHelpers.MakeStroke(btn, Color3.fromRGB(sp.Color[1], sp.Color[2], sp.Color[3]), 2)
		btn.MouseButton1Click:Connect(function()
			local res = Remotes.GetFunction(Remotes.Functions.ChooseStarter):InvokeServer(speciesId)
			if res and res.Ok then
				starterModal.Visible = false
				showToast(res.Message)
			elseif res and res.Message then
				showToast(res.Message)
			end
		end)
	end

	-- Bottom Navigation Bar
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
	local bookModal = BookModal.Create(screen, showToast)
	local teamModal = TeamSelectModal.Create(screen, showToast)

	local latestBattleState: BattleState? = nil
	local battleHUD = BattleHUD.Create(
		screen,
		showToast,
		function(allySlot: number, enemySlot: number)
			if latestBattleState then
				BattleArenaController.SyncState(latestBattleState, allySlot, enemySlot)
			end
		end,
		function(mult: number)
			BattleArenaController.SetSpeedMultiplier(mult)
		end
	)

	BattleArenaController.SetSelectionCallbacks(function(allySlot: number)
		battleHUD.SetSelectedAlly(allySlot)
	end, function(enemySlot: number)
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
		local tradeTag = if data.PlayerLevel >= Beasts.TRADE_UNLOCK_PLAYER_LEVEL
			then "Trade: ON"
			else "Trade: Lv.50"
		statsLabel.Text = string.format(
			"Player Lv.%d (%s)  |  Coins: %d  |  Rolls: %d  |  Beasts: %d/%d  |  Foods: %d/%d",
			data.PlayerLevel,
			tradeTag,
			data.Coins,
			data.FreeRolls.Count,
			beastDisc,
			#Beasts.SpeciesOrder,
			foodDisc,
			#Foods.OrderedIds
		)

		if not data.HasChosenStarter and not inBattle then
			starterModal.Visible = true
			nav.Visible = false
		else
			starterModal.Visible = false
			if not inBattle then
				nav.Visible = true
			end
		end
	end

	rollNavBtn.MouseButton1Click:Connect(function()
		if inBattle or starterModal.Visible then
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
		if inBattle or starterModal.Visible then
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
		if inBattle or starterModal.Visible then
			return
		end
		local willOpen = not teamModal.IsVisible()
		closeAllModals()
		teamModal.SetVisible(willOpen)
		if willOpen then
			teamModal.Refresh(currentProfile)
		end
	end)

	Remotes.GetEvent(Remotes.Events.OpenBeastFeed).OnClientEvent:Connect(function(beastUid: string)
		if inBattle or starterModal.Visible then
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
				"Stage %d: %s — Your Team Turn (5 Shared Energy)!",
				payload.StageIndex,
				payload.StageName
			)
		)
		local allySlot, enemySlot = battleHUD.GetSelections()
		BattleArenaController.StartBattle(payload.State, allySlot, enemySlot)
	end)

	Remotes.GetEvent(Remotes.Events.BattleTurnResolved).OnClientEvent:Connect(function(payload: any)
		latestBattleState = payload.State
		battleHUD.Refresh(payload.State)
		if payload.Events and #payload.Events > 0 then
			battleHUD.SetTicker(battleHUD.FormatEvents(payload.Events))
			local allySlot, enemySlot = battleHUD.GetSelections()
			BattleArenaController.PlayEvents(payload.Events, payload.State, allySlot, enemySlot)
		end
	end)

	Remotes.GetEvent(Remotes.Events.BattleEnded).OnClientEvent:Connect(function(payload: any)
		latestBattleState = payload.State
		battleHUD.Refresh(payload.State)
		local allySlot, enemySlot = battleHUD.GetSelections()
		BattleArenaController.SyncState(payload.State, allySlot, enemySlot)

		local msg: string
		if payload.Winner == "Player" then
			msg = string.format(
				"VICTORY! +%d Coins, +%d Fullness!",
				payload.CoinsEarned,
				payload.FullnessEarned or 0
			)
			if payload.UnlockedBeastName then
				msg ..= string.format(" NEW BEAST JOINED: %s!", payload.UnlockedBeastName)
			end
		else
			msg = "DEFEAT! Click your beasts in the pens to feed & power up!"
		end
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

	task.spawn(function()
		local initial = Remotes.GetFunction(Remotes.Functions.GetProfile):InvokeServer()
		if initial then
			currentProfile = initial
			refreshTopBar()
		end
	end)
end

return MainUI
