--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

local UIFolder = script.Parent
local UIHelpers = require(UIFolder:WaitForChild("UIHelpers") :: ModuleScript)
local FoodRollModal = require(UIFolder:WaitForChild("FoodRollModal") :: ModuleScript)
local ClickFeedModal = require(UIFolder:WaitForChild("ClickFeedModal") :: ModuleScript)
local BookModal = require(UIFolder:WaitForChild("BookModal") :: ModuleScript)
local TeamSelectModal = require(UIFolder:WaitForChild("TeamSelectModal") :: ModuleScript)
local ShopModal = require(UIFolder:WaitForChild("ShopModal") :: ModuleScript)
local BattleHUD = require(UIFolder:WaitForChild("BattleHUD") :: ModuleScript)

local ClientRoot = UIFolder.Parent
local BattleArenaController = require(
	ClientRoot:WaitForChild("Controllers"):WaitForChild("BattleArenaController") :: ModuleScript
)
local MovementController = require(
	ClientRoot:WaitForChild("Controllers"):WaitForChild("MovementController") :: ModuleScript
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

	-- =====================================================================
	-- TOP-LEFT: PLAYER LEVEL CARD + QUICK TRAVEL TELEPORT STACK
	-- (Placed below Roblox's top-left CoreGui bar with clean clearance)
	-- =====================================================================
	local leftHud = Instance.new("Frame")
	leftHud.Name = "LeftHUD"
	leftHud.Size = UDim2.fromOffset(224, 152)
	leftHud.Position = UDim2.fromOffset(14, 10)
	leftHud.BackgroundTransparency = 1
	leftHud.Parent = screen

	local playerCard = Instance.new("Frame")
	playerCard.Size = UDim2.fromOffset(224, 58)
	playerCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	playerCard.BorderSizePixel = 0
	playerCard.Parent = leftHud
	UIHelpers.MakeCorner(playerCard, 12)
	UIHelpers.MakeGradient(playerCard, Color3.fromRGB(30, 38, 58), Color3.fromRGB(16, 21, 34), 90)
	UIHelpers.MakeStroke(playerCard, UIHelpers.Theme.Sky, 1.6, 0.2)

	local lvBadge = Instance.new("TextLabel")
	lvBadge.Size = UDim2.fromOffset(42, 42)
	lvBadge.Position = UDim2.fromOffset(8, 8)
	lvBadge.BackgroundColor3 = UIHelpers.Theme.Sky
	lvBadge.TextColor3 = Color3.fromRGB(255, 255, 255)
	lvBadge.Font = Enum.Font.GothamBlack
	lvBadge.TextSize = 15
	lvBadge.Text = "Lv.1"
	lvBadge.Parent = playerCard
	UIHelpers.MakeCorner(lvBadge, 10)
	UIHelpers.MakeStroke(lvBadge, Color3.fromRGB(172, 228, 255), 1.4)

	local playerNameLbl = Instance.new("TextLabel")
	playerNameLbl.Size = UDim2.new(1, -64, 0, 20)
	playerNameLbl.Position = UDim2.fromOffset(58, 7)
	playerNameLbl.BackgroundTransparency = 1
	playerNameLbl.TextColor3 = UIHelpers.Theme.TextMain
	playerNameLbl.Font = Enum.Font.GothamBlack
	playerNameLbl.TextSize = 13
	playerNameLbl.TextXAlignment = Enum.TextXAlignment.Left
	playerNameLbl.Text = localPlayer.DisplayName
	playerNameLbl.Parent = playerCard

	local tradeStatusLbl = Instance.new("TextLabel")
	tradeStatusLbl.Size = UDim2.new(1, -64, 0, 14)
	tradeStatusLbl.Position = UDim2.fromOffset(58, 25)
	tradeStatusLbl.BackgroundTransparency = 1
	tradeStatusLbl.TextColor3 = UIHelpers.Theme.Gold
	tradeStatusLbl.Font = Enum.Font.GothamBold
	tradeStatusLbl.TextSize = 10
	tradeStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	tradeStatusLbl.Text = "Trade Unlocks Lv.50"
	tradeStatusLbl.Parent = playerCard

	local playerXPBox = Instance.new("Frame")
	playerXPBox.Size = UDim2.new(1, -64, 0, 11)
	playerXPBox.Position = UDim2.fromOffset(58, 41)
	playerXPBox.BackgroundTransparency = 1
	playerXPBox.Parent = playerCard

	-- Quick Travel Teleport Pills (My Plot & Colosseum!)
	local tpRow = Instance.new("Frame")
	tpRow.Size = UDim2.fromOffset(224, 38)
	tpRow.Position = UDim2.fromOffset(0, 66)
	tpRow.BackgroundTransparency = 1
	tpRow.Parent = leftHud

	local tpLayout = Instance.new("UIListLayout")
	tpLayout.FillDirection = Enum.FillDirection.Horizontal
	tpLayout.Padding = UDim.new(0, 8)
	tpLayout.Parent = tpRow

	local tpPlotBtn = UIHelpers.MakeButton({
		Name = "TeleportPlotBtn",
		Text = "My Plot",
		Size = UDim2.fromOffset(108, 36),
		Color = UIHelpers.Theme.Emerald,
		TextSize = 12,
		CornerRadius = 10,
		Parent = tpRow,
	})
	local tpHubBtn = UIHelpers.MakeButton({
		Name = "TeleportHubBtn",
		Text = "Colosseum",
		Size = UDim2.fromOffset(108, 36),
		Color = UIHelpers.Theme.Amber,
		TextSize = 12,
		CornerRadius = 10,
		Parent = tpRow,
	})

	-- Sprint Toggle Pill (PC Shift / Mobile Tap / Gamepad L3)
	local sprintBtn = UIHelpers.MakeButton({
		Name = "SprintBtn",
		Text = "Run: OFF  [Shift]",
		Size = UDim2.fromOffset(224, 32),
		Position = UDim2.fromOffset(0, 110),
		Color = Color3.fromRGB(48, 58, 82),
		TextSize = 12,
		CornerRadius = 10,
		Parent = leftHud,
	})
	local function syncSprintButton(running: boolean)
		local col = if running then UIHelpers.Theme.Sky else Color3.fromRGB(48, 58, 82)
		sprintBtn.Text = if running then "Run: ON  [Shift]" else "Run: OFF  [Shift]"
		sprintBtn.BackgroundColor3 = col
		sprintBtn:SetAttribute("BaseColor", col)
	end
	sprintBtn.MouseButton1Click:Connect(function()
		MovementController.ToggleRun()
	end)
	MovementController.OnStateChanged(syncSprintButton)

	-- =====================================================================
	-- TOP-CENTER: MODULAR RESOURCE & DISCOVERY CHIPS
	-- (Clear of both top-left CoreGui and top-right Roblox PlayerList!)
	-- =====================================================================
	local rightHud = Instance.new("Frame")
	rightHud.Name = "TopCenterChips"
	rightHud.AnchorPoint = Vector2.new(0.5, 0)
	rightHud.Size = UDim2.fromOffset(412, 40)
	rightHud.Position = UDim2.new(0.5, 0, 0, 10)
	rightHud.BackgroundTransparency = 1
	rightHud.Parent = screen

	local rightLayout = Instance.new("UIListLayout")
	rightLayout.FillDirection = Enum.FillDirection.Horizontal
	rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rightLayout.Padding = UDim.new(0, 8)
	rightLayout.Parent = rightHud

	local _, coinsLbl = UIHelpers.MakeBadgeChip(
		rightHud,
		"CoinsChip",
		UDim2.fromOffset(124, 38),
		UIHelpers.Theme.Gold,
		"100 Coins"
	)
	local _, rollsLbl = UIHelpers.MakeBadgeChip(
		rightHud,
		"RollsChip",
		UDim2.fromOffset(132, 38),
		UIHelpers.Theme.Emerald,
		"5 Free Rolls"
	)
	local _, dexLbl = UIHelpers.MakeBadgeChip(
		rightHud,
		"DexChip",
		UDim2.fromOffset(136, 38),
		UIHelpers.Theme.Violet,
		"0/11 Beasts"
	)

	-- =====================================================================
	-- TOAST BANNER (Animated slide-in notification)
	-- =====================================================================
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "ToastBanner"
	toastLabel.AnchorPoint = Vector2.new(0.5, 0)
	toastLabel.Size = UDim2.fromOffset(520, 36)
	toastLabel.Position = UDim2.new(0.5, 0, 0, 62)
	toastLabel.BackgroundColor3 = UIHelpers.Theme.BgDeep
	toastLabel.BackgroundTransparency = 0.08
	toastLabel.TextColor3 = UIHelpers.Theme.Gold
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 13
	toastLabel.Visible = false
	toastLabel.ZIndex = 20
	toastLabel.Parent = screen
	UIHelpers.MakeCorner(toastLabel, 10)
	UIHelpers.MakeStroke(toastLabel, UIHelpers.Theme.Gold, 1.4, 0.25)

	local function showToast(msg: string)
		toastLabel.Text = msg
		toastLabel.Visible = true
		toastLabel.Position = UDim2.new(0.5, 0, 0, 46)
		TweenService:Create(
			toastLabel,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0.5, 0, 0, 62) }
		):Play()
		task.delay(3.4, function()
			if toastLabel.Text == msg then
				toastLabel.Visible = false
			end
		end)
	end

	-- =====================================================================
	-- PROXIMITY CONTEXT PILL (Auto-shows near landmarks, auto-hides out of reach!)
	-- =====================================================================
	local contextPill = UIHelpers.MakeButton({
		Name = "ProximityContextPill",
		Text = "",
		Size = UDim2.fromOffset(310, 36),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -86),
		Color = UIHelpers.Theme.Violet,
		TextSize = 13,
		CornerRadius = 18,
		Parent = screen,
	})
	contextPill.Visible = false
	local currentContextAction: string? = nil

	-- =====================================================================
	-- FIRST-JOIN HERO STARTER PICKER MODAL
	-- =====================================================================
	local starterModal = UIHelpers.MakePanel({
		Name = "StarterPickerModal",
		Size = UDim2.fromScale(0.76, 0.64),
		Position = UDim2.fromScale(0.5, 0.5),
		AccentColor = UIHelpers.Theme.Gold,
		MinSize = Vector2.new(440, 270),
		MaxSize = Vector2.new(650, 340),
		Parent = screen,
	})
	starterModal.ZIndex = 12

	local starterTitle = Instance.new("TextLabel")
	starterTitle.Size = UDim2.new(1, -28, 0, 34)
	starterTitle.Position = UDim2.fromOffset(14, 14)
	starterTitle.BackgroundTransparency = 1
	starterTitle.TextColor3 = UIHelpers.Theme.Gold
	starterTitle.Font = Enum.Font.GothamBlack
	starterTitle.TextSize = 22
	starterTitle.Text = "CHOOSE YOUR STARTER BEAST"
	starterTitle.Parent = starterModal

	local starterSub = Instance.new("TextLabel")
	starterSub.Size = UDim2.new(1, -28, 0, 20)
	starterSub.Position = UDim2.fromOffset(14, 48)
	starterSub.BackgroundTransparency = 1
	starterSub.TextColor3 = UIHelpers.Theme.TextMuted
	starterSub.Font = Enum.Font.GothamMedium
	starterSub.TextSize = 13
	starterSub.Text = "Pick your first partner — earn your 2nd & 3rd beasts in Colosseum PvE!"
	starterSub.Parent = starterModal

	local starterRow = Instance.new("Frame")
	starterRow.Size = UDim2.new(1, -32, 1, -94)
	starterRow.Position = UDim2.fromOffset(16, 78)
	starterRow.BackgroundTransparency = 1
	starterRow.Parent = starterModal

	local starterLayout = Instance.new("UIListLayout")
	starterLayout.FillDirection = Enum.FillDirection.Horizontal
	starterLayout.Padding = UDim.new(0, 12)
	starterLayout.Parent = starterRow

	for _, speciesId in Beasts.Starters do
		local sp = Beasts.Species[speciesId]
		local ec = Elements.Colors[sp.Element] or sp.Color
		local elemCol = Color3.fromRGB(ec[1], ec[2], ec[3])

		local btn = UIHelpers.MakeButton({
			Name = "Choose_" .. speciesId,
			Text = string.format(
				"%s\n[%s]\n\nHP %d  •  ATK %d\nDEF %d  •  SPD %d\n\nSELECT PARTNER",
				string.upper(sp.Name),
				sp.Element,
				sp.BaseStats.HP,
				sp.BaseStats.ATK,
				sp.BaseStats.DEF,
				sp.BaseStats.SPD
			),
			Size = UDim2.new(1 / 3, -8, 1, 0),
			Color = Color3.fromRGB(
				math.floor(ec[1] * 0.44),
				math.floor(ec[2] * 0.44),
				math.floor(ec[3] * 0.44)
			),
			TextSize = 13,
			CornerRadius = 12,
			Parent = starterRow,
		})
		UIHelpers.MakeStroke(btn, elemCol, 2)
		btn.MouseButton1Click:Connect(function()
			local res = Remotes.GetFunction(Remotes.Functions.ChooseStarter):InvokeServer(speciesId)
			if res and res.Ok then
				UIHelpers.AnimateClose(starterModal)
				showToast(res.Message)
			elseif res and res.Message then
				showToast(res.Message)
			end
		end)
	end

	-- =====================================================================
	-- BOTTOM GLASSMORPHIC ACTION DOCK (4 Clean Evenly-Spaced Action Buttons)
	-- =====================================================================
	local navDock = Instance.new("Frame")
	navDock.Name = "NavDock"
	navDock.AnchorPoint = Vector2.new(0.5, 1)
	navDock.Size = UDim2.fromOffset(632, 64)
	navDock.Position = UDim2.new(0.5, 0, 1, -12)
	navDock.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	navDock.BackgroundTransparency = 0.08
	navDock.BorderSizePixel = 0
	navDock.Parent = screen
	UIHelpers.MakeCorner(navDock, 16)
	UIHelpers.MakeGradient(navDock, Color3.fromRGB(28, 35, 56), Color3.fromRGB(15, 19, 31), 90)
	UIHelpers.MakeStroke(navDock, UIHelpers.Theme.BorderSubtle, 1.5)

	local navInner = Instance.new("Frame")
	navInner.Size = UDim2.new(1, -16, 1, -14)
	navInner.Position = UDim2.fromOffset(8, 7)
	navInner.BackgroundTransparency = 1
	navInner.Parent = navDock

	local navLayout = Instance.new("UIListLayout")
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	navLayout.Padding = UDim.new(0, 8)
	navLayout.Parent = navInner

	local rollNavBtn = UIHelpers.MakeButton({
		Name = "RollBtn",
		Text = "Roll Food",
		Size = UDim2.fromOffset(148, 50),
		Color = UIHelpers.Theme.Amber,
		TextSize = 14,
		CornerRadius = 11,
		Parent = navInner,
	})
	-- Clean unclipped notification pill inside the right side of Roll Food!
	local freeRollDot = Instance.new("TextLabel")
	freeRollDot.AnchorPoint = Vector2.new(1, 0.5)
	freeRollDot.Size = UDim2.fromOffset(22, 22)
	freeRollDot.Position = UDim2.new(1, -8, 0.5, 0)
	freeRollDot.BackgroundColor3 = UIHelpers.Theme.Emerald
	freeRollDot.TextColor3 = Color3.fromRGB(255, 255, 255)
	freeRollDot.Font = Enum.Font.GothamBlack
	freeRollDot.TextSize = 11
	freeRollDot.Text = "5"
	freeRollDot.Visible = false
	freeRollDot.Parent = rollNavBtn
	UIHelpers.MakeCorner(freeRollDot, 11)
	UIHelpers.MakeStroke(freeRollDot, Color3.fromRGB(255, 255, 255), 1.4)

	local shopNavBtn = UIHelpers.MakeButton({
		Name = "ShopBtn",
		Text = "Shop & Eggs",
		Size = UDim2.fromOffset(148, 50),
		Color = UIHelpers.Theme.Violet,
		TextSize = 14,
		CornerRadius = 11,
		Parent = navInner,
	})
	local eggReadyDot = Instance.new("TextLabel")
	eggReadyDot.AnchorPoint = Vector2.new(1, 0)
	eggReadyDot.Size = UDim2.fromOffset(18, 18)
	eggReadyDot.Position = UDim2.new(1, -5, 0, 5)
	eggReadyDot.BackgroundColor3 = UIHelpers.Theme.Emerald
	eggReadyDot.TextColor3 = Color3.fromRGB(255, 255, 255)
	eggReadyDot.Font = Enum.Font.GothamBlack
	eggReadyDot.TextSize = 11
	eggReadyDot.Text = "!"
	eggReadyDot.Visible = false
	eggReadyDot.Parent = shopNavBtn
	UIHelpers.MakeCorner(eggReadyDot, 9)
	UIHelpers.MakeStroke(eggReadyDot, Color3.fromRGB(255, 255, 255), 1.3)

	local bookNavBtn = UIHelpers.MakeButton({
		Name = "BookBtn",
		Text = "Beast Book",
		Size = UDim2.fromOffset(148, 50),
		Color = UIHelpers.Theme.Sky,
		TextSize = 14,
		CornerRadius = 11,
		Parent = navInner,
	})
	local evoReadyDot = Instance.new("TextLabel")
	evoReadyDot.AnchorPoint = Vector2.new(1, 0)
	evoReadyDot.Size = UDim2.fromOffset(18, 18)
	evoReadyDot.Position = UDim2.new(1, -5, 0, 5)
	evoReadyDot.BackgroundColor3 = UIHelpers.Theme.Gold
	evoReadyDot.TextColor3 = Color3.fromRGB(22, 26, 36)
	evoReadyDot.Font = Enum.Font.GothamBlack
	evoReadyDot.TextSize = 11
	evoReadyDot.Text = "★"
	evoReadyDot.Visible = false
	evoReadyDot.Parent = bookNavBtn
	UIHelpers.MakeCorner(evoReadyDot, 9)
	UIHelpers.MakeStroke(evoReadyDot, Color3.fromRGB(255, 255, 255), 1.3)

	local battleNavBtn = UIHelpers.MakeButton({
		Name = "BattleBtn",
		Text = "Colosseum 3v3",
		Size = UDim2.fromOffset(148, 50),
		Color = UIHelpers.Theme.Crimson,
		TextSize = 14,
		CornerRadius = 11,
		Parent = navInner,
	})

	-- Mount all modular modals
	local rollModal = FoodRollModal.Create(screen, showToast)
	local feedModal = ClickFeedModal.Create(screen, showToast)
	local bookModal = BookModal.Create(screen, showToast)
	local teamModal = TeamSelectModal.Create(screen, showToast)
	local shopModal = ShopModal.Create(screen, showToast)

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
		shopModal.SetVisible(false)
	end

	local function setChromeVisible(visible: boolean)
		leftHud.Visible = visible
		rightHud.Visible = visible
		navDock.Visible = visible
		if not visible then
			contextPill.Visible = false
		end
	end

	local function refreshHUD()
		local data = currentProfile
		if not data then
			return
		end

		lvBadge.Text = "Lv." .. tostring(data.PlayerLevel)
		local xpNeed = Beasts.GetPlayerXPToNextLevel(data.PlayerLevel)
		UIHelpers.ClearChildren(playerXPBox)
		UIHelpers.MakeProgressBar(
			playerXPBox,
			UDim2.fromScale(1, 1),
			UDim2.fromOffset(0, 0),
			data.PlayerXP / math.max(1, xpNeed),
			UIHelpers.Theme.Sky,
			""
		)
		tradeStatusLbl.Text = if data.PlayerLevel >= Beasts.TRADE_UNLOCK_PLAYER_LEVEL
			then "Trading Unlocked!"
			else string.format("XP %d/%d  •  Trade Lv.50", data.PlayerXP, xpNeed)

		coinsLbl.Text = string.format("%d Coins", data.Coins)
		rollsLbl.Text = string.format("%d Free Rolls", data.FreeRolls.Count)

		freeRollDot.Visible = data.FreeRolls.Count > 0
		freeRollDot.Text = tostring(data.FreeRolls.Count)

		-- Badge dot on Shop & Eggs when an incubating egg is ready to hatch
		eggReadyDot.Visible = data.ActiveEgg ~= nil
			and (data.ActiveEgg.ReadyAtTimestamp <= os.time())

		-- Badge star on Beast Book when any owned beast can evolve right now
		local anyCanEvolve = false
		local catalysts = data.EvolutionCatalysts or 0
		for _, b in data.Beasts do
			if Beasts.CheckEvolution(b, catalysts).CanEvolve then
				anyCanEvolve = true
				break
			end
		end
		evoReadyDot.Visible = anyCanEvolve

		local beastDisc = 0
		for _ in data.Beastiary do
			beastDisc += 1
		end
		dexLbl.Text = string.format("%d/%d Beasts", beastDisc, #Beasts.SpeciesOrder)

		if not data.HasChosenStarter and not inBattle then
			if not starterModal.Visible then
				UIHelpers.AnimateOpen(starterModal)
			end
			navDock.Visible = false
			contextPill.Visible = false
		else
			if starterModal.Visible then
				UIHelpers.AnimateClose(starterModal)
			end
			if not inBattle and not feedModal.IsVisible() then
				navDock.Visible = true
			end
		end
	end

	-- Quick-Travel Teleport handlers
	tpPlotBtn.MouseButton1Click:Connect(function()
		if inBattle or starterModal.Visible then
			return
		end
		closeAllModals()
		local res = Remotes.GetFunction(Remotes.Functions.TeleportToPlot):InvokeServer()
		if res and res.Message then
			showToast(res.Message)
		end
	end)

	tpHubBtn.MouseButton1Click:Connect(function()
		if inBattle or starterModal.Visible then
			return
		end
		closeAllModals()
		local res = Remotes.GetFunction(Remotes.Functions.TeleportToHub):InvokeServer()
		if res and res.Message then
			showToast(res.Message)
		end
	end)

	-- Dock Button Handlers
	local function openRoll()
		if inBattle or starterModal.Visible then
			return
		end
		local willOpen = not rollModal.IsVisible()
		closeAllModals()
		rollModal.SetVisible(willOpen)
		if willOpen then
			rollModal.Refresh(currentProfile)
		end
	end

	local function openBook()
		if inBattle or starterModal.Visible then
			return
		end
		local willOpen = not bookModal.IsVisible()
		closeAllModals()
		bookModal.SetVisible(willOpen)
		if willOpen then
			bookModal.Refresh(currentProfile)
		end
	end

	local function openShop(tabId: ("Eggs" | "Treatments" | "Event")?)
		if inBattle or starterModal.Visible then
			return
		end
		local willOpen = (tabId ~= nil) or (not shopModal.IsVisible())
		closeAllModals()
		if willOpen then
			shopModal.OpenTab(tabId or "Eggs", currentProfile)
		end
	end

	local function openBattleSelect()
		if inBattle or starterModal.Visible then
			return
		end
		local willOpen = not teamModal.IsVisible()
		closeAllModals()
		teamModal.SetVisible(willOpen)
		if willOpen then
			teamModal.Refresh(currentProfile)
		end
	end

	rollNavBtn.MouseButton1Click:Connect(openRoll)
	shopNavBtn.MouseButton1Click:Connect(function()
		openShop(nil)
	end)
	bookNavBtn.MouseButton1Click:Connect(openBook)
	battleNavBtn.MouseButton1Click:Connect(openBattleSelect)

	contextPill.MouseButton1Click:Connect(function()
		if currentContextAction == "Roll" then
			openRoll()
		elseif currentContextAction == "Battle" then
			openBattleSelect()
		elseif currentContextAction == "ShopEggs" then
			openShop("Eggs")
		elseif currentContextAction == "ShopEvent" then
			openShop("Event")
		elseif currentContextAction == "HatchEgg" then
			local res = Remotes.GetFunction(Remotes.Functions.HatchEgg):InvokeServer()
			if res and res.Message then
				showToast(res.Message)
			end
		end
	end)

	local function getWorldPos(inst: Instance?): Vector3?
		if not inst then
			return nil
		end
		if inst:IsA("BasePart") then
			return inst.Position
		end
		if inst:IsA("Model") then
			return inst:GetPivot().Position
		end
		return nil
	end

	-- Proximity Auto-Show / Auto-Hide Context Pill based on player distance to landmarks!
	local lastCheck = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastCheck < 0.25 then
			return
		end
		lastCheck = now

		-- Also keep eggReadyDot updated while player walks around
		if currentProfile and currentProfile.ActiveEgg then
			eggReadyDot.Visible = (currentProfile.ActiveEgg.ReadyAtTimestamp <= os.time())
		end

		if
			inBattle
			or starterModal.Visible
			or feedModal.IsVisible()
			or rollModal.IsVisible()
			or bookModal.IsVisible()
			or teamModal.IsVisible()
			or shopModal.IsVisible()
		then
			contextPill.Visible = false
			currentContextAction = nil
			return
		end

		local char = localPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if not root or not root:IsA("BasePart") then
			contextPill.Visible = false
			return
		end

		local pos = root.Position

		-- Check specific Hub interactive stations first so they aren't shadowed by the Colosseum radius!
		local hub = Workspace:FindFirstChild("Hub")
		if hub then
			local shopPos = getWorldPos(hub:FindFirstChild("EggAndTreatmentShop"))
			if shopPos and (pos - shopPos).Magnitude < 24 then
				contextPill.Text = "Egg & Treatment Shop  •  Tap to Open!"
				contextPill.Visible = true
				currentContextAction = "ShopEggs"
				return
			end
			local eventPos = getWorldPos(hub:FindFirstChild("EventBeastDispenser"))
			if eventPos and (pos - eventPos).Magnitude < 24 then
				contextPill.Text = "Event Beast Shrine  •  Tap to Summon!"
				contextPill.Visible = true
				currentContextAction = "ShopEvent"
				return
			end
		end

		-- Near Grand Colosseum center?
		if pos.Magnitude < 84 then
			contextPill.Text = "Inside Grand Colosseum  •  Tap for 3v3 Battle!"
			contextPill.Visible = true
			currentContextAction = "Battle"
			return
		end

		-- Near any Plot Food Dispenser or Egg Hatching Nest?
		local plotPads = Workspace:FindFirstChild("PlotPads")
		if plotPads then
			for _, pad in plotPads:GetChildren() do
				local dispPos = getWorldPos(pad:FindFirstChild("DispenserAnchor"))
				if dispPos and (pos - dispPos).Magnitude < 22 then
					contextPill.Text = "Near RNG Food Dispenser  •  Tap to Roll!"
					contextPill.Visible = true
					currentContextAction = "Roll"
					return
				end
				local eggPos = getWorldPos(pad:FindFirstChild("EggHatchPad"))
				if eggPos and (pos - eggPos).Magnitude < 18 then
					local activeEgg = if currentProfile then currentProfile.ActiveEgg else nil
					if activeEgg and activeEgg.ReadyAtTimestamp <= os.time() then
						contextPill.Text = "Egg Ready to Hatch!  •  Tap to Hatch Now!"
						currentContextAction = "HatchEgg"
					else
						contextPill.Text = "Egg Hatching Nest  •  Tap for Biome Eggs!"
						currentContextAction = "ShopEggs"
					end
					contextPill.Visible = true
					return
				end
			end
		end

		-- Out of reach of landmarks -> auto-hide cleanly!
		contextPill.Visible = false
		currentContextAction = nil
	end)

	-- Remote Event Listeners
	Remotes.GetEvent(Remotes.Events.OpenBeastFeed).OnClientEvent:Connect(function(beastUid: string)
		if inBattle or starterModal.Visible then
			return
		end
		closeAllModals()
		navDock.Visible = false
		feedModal.OpenForBeast(beastUid, currentProfile)
	end)

	-- Restore bottom dock when ClickFeed closes
	task.spawn(function()
		while true do
			task.wait(0.2)
			if
				not inBattle
				and not starterModal.Visible
				and not feedModal.IsVisible()
				and not navDock.Visible
			then
				navDock.Visible = true
			end
		end
	end)

	Remotes.GetEvent(Remotes.Events.ProfileSync).OnClientEvent
		:Connect(function(profile: PlayerProfile)
			currentProfile = profile
			refreshHUD()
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
			if shopModal.IsVisible() then
				shopModal.Refresh(profile)
			end
		end)

	Remotes.GetEvent(Remotes.Events.OpenShopModal).OnClientEvent:Connect(function(tabId: any)
		if tabId == "Eggs" or tabId == "Treatments" or tabId == "Event" then
			openShop(tabId)
		else
			openShop("Eggs")
		end
	end)

	Remotes.GetEvent(Remotes.Events.ToastMessage).OnClientEvent:Connect(function(msg: any)
		if typeof(msg) == "string" then
			showToast(msg)
		end
	end)

	Remotes.GetEvent(Remotes.Events.BeastEvolved).OnClientEvent:Connect(function(payload: any)
		if typeof(payload) == "table" and typeof(payload.Message) == "string" then
			showToast(payload.Message)
		end
	end)

	Remotes.GetEvent(Remotes.Events.EggHatched).OnClientEvent:Connect(function(payload: any)
		if typeof(payload) == "table" and typeof(payload.Message) == "string" then
			showToast(payload.Message)
		end
	end)

	Remotes.GetEvent(Remotes.Events.BattleStarted).OnClientEvent:Connect(function(payload: any)
		inBattle = true
		latestBattleState = payload.State
		closeAllModals()
		setChromeVisible(false)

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
				msg ..= string.format(" NEW BEAST: %s!", payload.UnlockedBeastName)
			end
			if payload.CatalystEarned and payload.CatalystEarned > 0 then
				msg ..= " +1 ★ Evolution Catalyst!"
			end
			if payload.RecruitedBeastName then
				msg ..= string.format(" RECRUITED WILD: %s!", payload.RecruitedBeastName)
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
			setChromeVisible(true)
			refreshHUD()
		end)
	end)

	task.spawn(function()
		local initial = Remotes.GetFunction(Remotes.Functions.GetProfile):InvokeServer()
		if initial then
			currentProfile = initial
			refreshHUD()
		end
	end)
end

return MainUI
