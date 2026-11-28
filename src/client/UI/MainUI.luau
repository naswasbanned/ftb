--!strict
-- Cartoon Medieval Main HUD, Starter Picker, Victory/Defeat Ribbon Modal & Toast (per design.md)
-- Minimal top-left HUD (no run indicator), CurrencyPills top-center, 4-button Wooden NavDock bottom-center!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Motion = require(Shared:WaitForChild("Motion") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local CombatVFX = require(Shared:WaitForChild("VFX"):WaitForChild("CombatVFX") :: ModuleScript)

local UIFolder = script.Parent
local UIHelpers = require(UIFolder:WaitForChild("UIHelpers") :: ModuleScript)
local FoodRollModal = require(UIFolder:WaitForChild("FoodRollModal") :: ModuleScript)
local ClickFeedModal = require(UIFolder:WaitForChild("ClickFeedModal") :: ModuleScript)
local BookModal = require(UIFolder:WaitForChild("BookModal") :: ModuleScript)
local TeamSelectModal = require(UIFolder:WaitForChild("TeamSelectModal") :: ModuleScript)
local ShopModal = require(UIFolder:WaitForChild("ShopModal") :: ModuleScript)
local TradeModal = require(UIFolder:WaitForChild("TradeModal") :: ModuleScript)
local BattleHUD = require(UIFolder:WaitForChild("BattleHUD") :: ModuleScript)
local RaidHUD = require(UIFolder:WaitForChild("RaidHUD") :: ModuleScript)

local ClientRoot = UIFolder.Parent
local BattleArenaController = require(
	ClientRoot:WaitForChild("Controllers"):WaitForChild("BattleArenaController") :: ModuleScript
)
local RaidArenaController = require(
	ClientRoot:WaitForChild("Controllers"):WaitForChild("RaidArenaController") :: ModuleScript
)
local BeastAnimator =
	require(ClientRoot:WaitForChild("Controllers"):WaitForChild("BeastAnimator") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile
type BattleState = Types.BattleState

local MainUI = {}

function MainUI.Init()
	local localPlayer = Players.LocalPlayer
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	-- Disable replaced default Roblox CoreGui clutter (design.md §5.1)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	end)

	local currentProfile: PlayerProfile? = nil
	local inBattle = false
	local lastCoins = 0

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "FeedTheBeastUI"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.Parent = playerGui

	-- Edge-to-edge viewport-scaled root so phones, tablets & 1080p desktops all stay crisp!
	local screen: any = UIHelpers.CreateResponsiveRoot(screenGui)

	-- =====================================================================
	-- TOP-LEFT: WOODEN PLAYER CREST + QUICK-TRAVEL PILLS (Minimal!)
	-- =====================================================================
	local leftHud = Instance.new("Frame")
	leftHud.Name = "LeftHUD"
	leftHud.Size = UDim2.fromOffset(232, 108)
	leftHud.Position = UDim2.fromOffset(14, 10)
	leftHud.BackgroundTransparency = 1
	leftHud.Parent = screen

	local playerCard = Instance.new("Frame")
	playerCard.Size = UDim2.fromOffset(232, 60)
	playerCard.BackgroundColor3 = Theme.Color.WoodMid
	playerCard.BorderSizePixel = 0
	playerCard.Parent = leftHud
	UIHelpers.MakeCorner(playerCard, 13)
	UIHelpers.MakeGradient(playerCard, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(playerCard, Theme.Color.Outline, 2.8)

	local lvBadge = Instance.new("TextLabel")
	lvBadge.Size = UDim2.fromOffset(44, 44)
	lvBadge.Position = UDim2.fromOffset(8, 8)
	lvBadge.BackgroundColor3 = Theme.Color.Gold
	lvBadge.TextColor3 = Theme.Color.TextDark
	lvBadge.Font = Theme.Font.Title
	lvBadge.TextSize = 15
	lvBadge.Text = "Lv.1"
	lvBadge.Parent = playerCard
	UIHelpers.MakeCorner(lvBadge, 11)
	UIHelpers.MakeStroke(lvBadge, Theme.Color.Outline, 2.2)

	local playerNameLbl = Instance.new("TextLabel")
	playerNameLbl.Size = UDim2.new(1, -66, 0, 20)
	playerNameLbl.Position = UDim2.fromOffset(58, 6)
	playerNameLbl.BackgroundTransparency = 1
	playerNameLbl.TextColor3 = Theme.Color.Cream
	playerNameLbl.Font = Theme.Font.Body
	playerNameLbl.TextSize = 14
	playerNameLbl.TextXAlignment = Enum.TextXAlignment.Left
	playerNameLbl.Text = localPlayer.DisplayName
	playerNameLbl.Parent = playerCard
	UIHelpers.OutlineText(playerNameLbl, 1.6)

	local tradeStatusLbl = Instance.new("TextLabel")
	tradeStatusLbl.Size = UDim2.new(1, -66, 0, 14)
	tradeStatusLbl.Position = UDim2.fromOffset(58, 25)
	tradeStatusLbl.BackgroundTransparency = 1
	tradeStatusLbl.TextColor3 = Theme.Color.Gold
	tradeStatusLbl.Font = Theme.Font.Body
	tradeStatusLbl.TextSize = 11
	tradeStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	tradeStatusLbl.Text = "Trade Unlocks Lv.50"
	tradeStatusLbl.Parent = playerCard
	UIHelpers.OutlineText(tradeStatusLbl, 1.3)

	local playerXPBox = Instance.new("Frame")
	playerXPBox.Size = UDim2.new(1, -66, 0, 12)
	playerXPBox.Position = UDim2.fromOffset(58, 41)
	playerXPBox.BackgroundTransparency = 1
	playerXPBox.Parent = playerCard

	local tpRow = Instance.new("Frame")
	tpRow.Size = UDim2.fromOffset(232, 38)
	tpRow.Position = UDim2.fromOffset(0, 66)
	tpRow.BackgroundTransparency = 1
	tpRow.Parent = leftHud

	local tpLayout = Instance.new("UIListLayout")
	tpLayout.FillDirection = Enum.FillDirection.Horizontal
	tpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tpLayout.Padding = UDim.new(0, 8)
	tpLayout.Parent = tpRow

	local tpPlotBtn = UIHelpers.MakeButton({
		Name = "TeleportPlotBtn",
		Text = "My Plot",
		Size = UDim2.fromOffset(112, 36),
		Color = Theme.Color.Leaf,
		TextSize = 13,
		CornerRadius = 11,
		Parent = tpRow,
	})
	tpPlotBtn.LayoutOrder = 1
	local tpHubBtn = UIHelpers.MakeButton({
		Name = "TeleportHubBtn",
		Text = "Colosseum",
		Size = UDim2.fromOffset(112, 36),
		Color = Theme.Color.Gold,
		TextSize = 13,
		CornerRadius = 11,
		Parent = tpRow,
	})
	tpHubBtn.LayoutOrder = 2

	-- =====================================================================
	-- TOP-CENTER: CARTOON MEDIEVAL CURRENCY PILLS
	-- =====================================================================
	local topChips = Instance.new("Frame")
	topChips.Name = "TopCenterChips"
	topChips.AnchorPoint = Vector2.new(0.5, 0)
	topChips.Size = UDim2.fromOffset(446, 42)
	topChips.Position = UDim2.new(0.5, 0, 0, 10)
	topChips.BackgroundTransparency = 1
	topChips.Parent = screen

	local chipLayout = Instance.new("UIListLayout")
	chipLayout.FillDirection = Enum.FillDirection.Horizontal
	chipLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	chipLayout.SortOrder = Enum.SortOrder.LayoutOrder
	chipLayout.Padding = UDim.new(0, 8)
	chipLayout.Parent = topChips

	local coinsChip, coinsLbl = UIHelpers.MakeBadgeChip(
		topChips,
		"CoinsChip",
		UDim2.fromOffset(140, 40),
		Theme.Color.Gold,
		"0 Coins",
		"C"
	)
	coinsChip.LayoutOrder = 1
	local dexChip, dexLbl = UIHelpers.MakeBadgeChip(
		topChips,
		"DexChip",
		UDim2.fromOffset(146, 40),
		Theme.Rarity.Epic,
		"0/19 Beasts",
		"★"
	)
	dexChip.LayoutOrder = 2
	local rollsChip, rollsLbl = UIHelpers.MakeBadgeChip(
		topChips,
		"RollsChip",
		UDim2.fromOffset(142, 40),
		Theme.Color.Leaf,
		"0 Free Rolls",
		"R"
	)
	rollsChip.LayoutOrder = 3

	-- =====================================================================
	-- WOODEN ACHIEVEMENT-STYLE TOAST PLAQUE (design.md §5.3 & §9)
	-- =====================================================================
	local toastWrap = Instance.new("Frame")
	toastWrap.Name = "MedievalToast"
	toastWrap.AnchorPoint = Vector2.new(0.5, 0)
	toastWrap.Size = UDim2.fromOffset(520, 48)
	toastWrap.Position = UDim2.new(0.5, 0, 0, 62)
	toastWrap.BackgroundColor3 = Theme.Color.WoodDark
	toastWrap.BorderSizePixel = 0
	toastWrap.Visible = false
	toastWrap.ZIndex = 24
	toastWrap.Parent = screen
	UIHelpers.MakeCorner(toastWrap, 12)
	UIHelpers.MakeGradient(toastWrap, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(toastWrap, Theme.Color.Outline, 2.8)

	local toastEmblem = Instance.new("TextLabel")
	toastEmblem.Size = UDim2.fromOffset(32, 32)
	toastEmblem.Position = UDim2.fromOffset(10, 8)
	toastEmblem.BackgroundColor3 = Theme.Color.Ribbon
	toastEmblem.TextColor3 = Theme.Color.Gold
	toastEmblem.Font = Theme.Font.Title
	toastEmblem.TextSize = 18
	toastEmblem.Text = "★"
	toastEmblem.ZIndex = 25
	toastEmblem.Parent = toastWrap
	UIHelpers.MakeCorner(toastEmblem, 16)
	UIHelpers.MakeStroke(toastEmblem, Theme.Color.Outline, 2)

	local toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.new(1, -58, 1, -8)
	toastLabel.Position = UDim2.fromOffset(50, 4)
	toastLabel.BackgroundTransparency = 1
	toastLabel.TextColor3 = Theme.Color.Cream
	toastLabel.Font = Theme.Font.Body
	toastLabel.TextSize = 14
	toastLabel.TextWrapped = true
	toastLabel.TextXAlignment = Enum.TextXAlignment.Left
	toastLabel.ZIndex = 25
	toastLabel.Parent = toastWrap
	UIHelpers.OutlineText(toastLabel, 1.5)

	local toastToken = 0
	local function showToast(msg: string)
		toastToken += 1
		local myToken = toastToken
		toastLabel.Text = msg
		toastWrap.Visible = true
		toastWrap.Position = UDim2.new(0.5, 0, 0, 26)
		Motion.Tween(toastWrap, Motion.Preset.ToastIn, { Position = UDim2.new(0.5, 0, 0, 62) })
		task.delay(3.2, function()
			if toastToken == myToken then
				local outTw = Motion.Tween(
					toastWrap,
					Motion.Preset.ToastOut,
					{ Position = UDim2.new(0.5, 0, 0, 24) }
				)
				outTw.Completed:Once(function()
					if toastToken == myToken then
						toastWrap.Visible = false
					end
				end)
			end
		end)
	end

	-- =====================================================================
	-- PROXIMITY CONTEXT PILL (Auto-shows near landmarks, auto-hides out of reach)
	-- =====================================================================
	local contextPill = UIHelpers.MakeButton({
		Name = "ProximityContextPill",
		Text = "",
		Size = UDim2.fromOffset(330, 38),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -88),
		Color = Theme.Color.Gold,
		TextSize = 14,
		CornerRadius = 18,
		Parent = screen,
	})
	contextPill.Visible = false
	local currentContextAction: string? = nil

	-- =====================================================================
	-- FIRST-JOIN HERO STARTER PICKER MODAL (Cartoon Medieval Wood Panel!)
	-- =====================================================================
	local starterModal = UIHelpers.MakePanel({
		Name = "StarterPickerModal",
		Size = UDim2.fromScale(0.76, 0.64),
		Position = UDim2.fromScale(0.5, 0.5),
		MinSize = Vector2.new(470, 290),
		MaxSize = Vector2.new(660, 360),
		Title = "CHOOSE YOUR BEAST!",
		Parent = screen,
	})
	starterModal.ZIndex = 12

	local starterSub = Instance.new("TextLabel")
	starterSub.Size = UDim2.new(1, -36, 0, 22)
	starterSub.Position = UDim2.fromOffset(18, 36)
	starterSub.BackgroundTransparency = 1
	starterSub.TextColor3 = Theme.Color.TextDark
	starterSub.Font = Theme.Font.Body
	starterSub.TextSize = 14
	starterSub.Text = "Pick your first partner — earn your 2nd & 3rd beasts in Colosseum PvE!"
	starterSub.ZIndex = 3
	starterSub.Parent = starterModal

	local starterRow = Instance.new("Frame")
	starterRow.Size = UDim2.new(1, -44, 1, -92)
	starterRow.Position = UDim2.fromOffset(22, 66)
	starterRow.BackgroundTransparency = 1
	starterRow.ZIndex = 3
	starterRow.Parent = starterModal

	local starterLayout = Instance.new("UIListLayout")
	starterLayout.FillDirection = Enum.FillDirection.Horizontal
	starterLayout.SortOrder = Enum.SortOrder.LayoutOrder
	starterLayout.Padding = UDim.new(0, 12)
	starterLayout.Parent = starterRow

	for idx, speciesId in Beasts.Starters do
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
			Color = Theme.Color.WoodDark,
			TextSize = 14,
			CornerRadius = 13,
			Parent = starterRow,
		})
		btn.LayoutOrder = idx
		local st = btn:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = elemCol
			st.Thickness = 3
		end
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
	-- VICTORY / DEFEAT CARTOON MEDIEVAL RIBBON MODAL (design.md §5.4 & §8)
	-- =====================================================================
	local resultPanel = UIHelpers.MakePanel({
		Name = "BattleResultPanel",
		Size = UDim2.fromOffset(440, 270),
		Position = UDim2.fromScale(0.5, 0.5),
		Parent = screen,
	})
	resultPanel.ZIndex = 18

	local resultRibbon = UIHelpers.MakeRibbon(
		resultPanel,
		"VICTORY!",
		UDim2.fromOffset(310, 52),
		UDim2.new(0.5, 0, 0, 2),
		Theme.Color.Ribbon
	)

	local starRow = Instance.new("Frame")
	starRow.AnchorPoint = Vector2.new(0.5, 0)
	starRow.Size = UDim2.fromOffset(220, 52)
	starRow.Position = UDim2.new(0.5, 0, 0, 44)
	starRow.BackgroundTransparency = 1
	starRow.ZIndex = 4
	starRow.Parent = resultPanel

	local starLabels: { TextLabel } = {}
	for i = 1, 3 do
		local star = Instance.new("TextLabel")
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Size = UDim2.fromOffset(52, 52)
		star.Position = UDim2.fromOffset(42 + (i - 1) * 68, if i == 2 then 22 else 30)
		star.BackgroundTransparency = 1
		star.TextColor3 = Theme.Color.Gold
		star.Font = Theme.Font.Title
		star.TextSize = 42
		star.Text = "★"
		star.ZIndex = 5
		star.Parent = starRow
		UIHelpers.OutlineText(star, 2.5)
		local sc = Instance.new("UIScale")
		sc.Scale = 1
		sc.Parent = star
		table.insert(starLabels, star)
	end

	local resultDetails = Instance.new("TextLabel")
	resultDetails.Size = UDim2.new(1, -48, 0, 90)
	resultDetails.Position = UDim2.fromOffset(24, 102)
	resultDetails.BackgroundColor3 = Theme.Color.WoodDark
	resultDetails.TextColor3 = Theme.Color.Cream
	resultDetails.Font = Theme.Font.Body
	resultDetails.TextSize = 15
	resultDetails.TextWrapped = true
	resultDetails.ZIndex = 4
	resultDetails.Parent = resultPanel
	UIHelpers.MakeCorner(resultDetails, 11)
	UIHelpers.MakeStroke(resultDetails, Theme.Color.Outline, 2.2)
	UIHelpers.OutlineText(resultDetails, 1.5)

	local resultOkBtn = UIHelpers.MakeButton({
		Name = "ResultContinueBtn",
		Text = "CONTINUE!",
		Size = UDim2.fromOffset(200, 44),
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Color = Theme.Color.Leaf,
		TextSize = 17,
		CornerRadius = 11,
		Parent = resultPanel,
	})

	local onDismissResult: (() -> ())? = nil
	resultOkBtn.MouseButton1Click:Connect(function()
		UIHelpers.AnimateClose(resultPanel)
		if onDismissResult then
			local cb = onDismissResult
			onDismissResult = nil
			cb()
		end
	end)

	-- =====================================================================
	-- BOTTOM WOODEN PLANK ACTION DOCK (4 Evenly Spaced Medieval Buttons!)
	-- =====================================================================
	local navDock = Instance.new("Frame")
	navDock.Name = "NavDock"
	navDock.AnchorPoint = Vector2.new(0.5, 1)
	navDock.Size = UDim2.fromOffset(644, 68)
	navDock.Position = UDim2.new(0.5, 0, 1, -12)
	navDock.BackgroundColor3 = Theme.Color.WoodMid
	navDock.BorderSizePixel = 0
	navDock.Parent = screen
	UIHelpers.MakeCorner(navDock, 16)
	UIHelpers.MakeGradient(navDock, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(navDock, Theme.Color.Outline, 3)

	-- 4 Corner Rivets on Wooden Dock!
	for _, cornerPos in
		{
			UDim2.fromOffset(7, 7),
			UDim2.new(1, -13, 0, 7),
			UDim2.new(0, 7, 1, -13),
			UDim2.new(1, -13, 1, -13),
		}
	do
		local riv = Instance.new("Frame")
		riv.Size = UDim2.fromOffset(6, 6)
		riv.Position = cornerPos
		riv.BackgroundColor3 = Theme.Color.Metal
		riv.BorderSizePixel = 0
		riv.ZIndex = 2
		riv.Parent = navDock
		UIHelpers.MakeCorner(riv, 3)
		UIHelpers.MakeStroke(riv, Theme.Color.Outline, 1)
	end

	local navInner = Instance.new("Frame")
	navInner.Size = UDim2.new(1, -24, 1, -16)
	navInner.Position = UDim2.fromOffset(12, 8)
	navInner.BackgroundTransparency = 1
	navInner.ZIndex = 3
	navInner.Parent = navDock

	local navLayout = Instance.new("UIListLayout")
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	navLayout.SortOrder = Enum.SortOrder.LayoutOrder
	navLayout.Padding = UDim.new(0, 8)
	navLayout.Parent = navInner

	local battleNavBtn = UIHelpers.MakeButton({
		Name = "BattleBtn",
		Text = "Colosseum 3v3",
		Size = UDim2.fromOffset(148, 52),
		Color = Theme.Color.Ribbon,
		TextSize = 15,
		CornerRadius = 11,
		Parent = navInner,
	})
	battleNavBtn.LayoutOrder = 1

	local bookNavBtn = UIHelpers.MakeButton({
		Name = "BookBtn",
		Text = "Beast Book",
		Size = UDim2.fromOffset(148, 52),
		Color = Theme.Color.Energy,
		TextSize = 15,
		CornerRadius = 11,
		Parent = navInner,
	})
	bookNavBtn.LayoutOrder = 2
	local evoReadyDot = Instance.new("TextLabel")
	evoReadyDot.AnchorPoint = Vector2.new(1, 0)
	evoReadyDot.Size = UDim2.fromOffset(19, 19)
	evoReadyDot.Position = UDim2.new(1, -5, 0, 5)
	evoReadyDot.BackgroundColor3 = Theme.Color.Gold
	evoReadyDot.TextColor3 = Theme.Color.TextDark
	evoReadyDot.Font = Theme.Font.Title
	evoReadyDot.TextSize = 11
	evoReadyDot.Text = "★"
	evoReadyDot.Visible = false
	evoReadyDot.ZIndex = 6
	evoReadyDot.Parent = bookNavBtn
	UIHelpers.MakeCorner(evoReadyDot, 10)
	UIHelpers.MakeStroke(evoReadyDot, Theme.Color.Outline, 1.5)

	local rollNavBtn = UIHelpers.MakeButton({
		Name = "RollBtn",
		Text = "Roll Food",
		Size = UDim2.fromOffset(148, 52),
		Color = Theme.Color.Gold,
		TextSize = 15,
		CornerRadius = 11,
		Parent = navInner,
	})
	rollNavBtn.LayoutOrder = 3
	local freeRollDot = Instance.new("TextLabel")
	freeRollDot.AnchorPoint = Vector2.new(1, 0.5)
	freeRollDot.Size = UDim2.fromOffset(22, 22)
	freeRollDot.Position = UDim2.new(1, -7, 0.5, 0)
	freeRollDot.BackgroundColor3 = Theme.Color.Leaf
	freeRollDot.TextColor3 = Theme.Color.Cream
	freeRollDot.Font = Theme.Font.Body
	freeRollDot.TextSize = 12
	freeRollDot.Text = "5"
	freeRollDot.Visible = false
	freeRollDot.ZIndex = 6
	freeRollDot.Parent = rollNavBtn
	UIHelpers.MakeCorner(freeRollDot, 11)
	UIHelpers.MakeStroke(freeRollDot, Theme.Color.Outline, 1.6)

	local shopNavBtn = UIHelpers.MakeButton({
		Name = "ShopBtn",
		Text = "Shop & Eggs",
		Size = UDim2.fromOffset(148, 52),
		Color = Theme.Color.Leaf,
		TextSize = 15,
		CornerRadius = 11,
		Parent = navInner,
	})
	shopNavBtn.LayoutOrder = 4
	local eggReadyDot = Instance.new("TextLabel")
	eggReadyDot.AnchorPoint = Vector2.new(1, 0)
	eggReadyDot.Size = UDim2.fromOffset(19, 19)
	eggReadyDot.Position = UDim2.new(1, -5, 0, 5)
	eggReadyDot.BackgroundColor3 = Theme.Color.Gold
	eggReadyDot.TextColor3 = Theme.Color.TextDark
	eggReadyDot.Font = Theme.Font.Title
	eggReadyDot.TextSize = 12
	eggReadyDot.Text = "!"
	eggReadyDot.Visible = false
	eggReadyDot.ZIndex = 6
	eggReadyDot.Parent = shopNavBtn
	UIHelpers.MakeCorner(eggReadyDot, 10)
	UIHelpers.MakeStroke(eggReadyDot, Theme.Color.Outline, 1.5)

	-- Mount modular modals
	local rollModal = FoodRollModal.Create(screen, showToast)
	local feedModal = ClickFeedModal.Create(screen, showToast)
	local bookModal = BookModal.Create(screen, showToast)
	local teamModal = TeamSelectModal.Create(screen, showToast)
	local shopModal = ShopModal.Create(screen, showToast)
	local tradeModal = TradeModal.Create(screen, showToast)
	local raidHUD = RaidHUD.Create(screen, showToast)

	-- Incoming PvP / Trade Invite Cartoon Medieval Popup Banner!
	local invitePopup = UIHelpers.MakePanel({
		Name = "InvitePopupPanel",
		Size = UDim2.fromOffset(390, 126),
		Position = UDim2.new(0.5, 0, 0, 146),
		Compact = true,
		Parent = screen,
	})
	invitePopup.ZIndex = 22

	local inviteText = Instance.new("TextLabel")
	inviteText.Size = UDim2.new(1, -28, 0, 44)
	inviteText.Position = UDim2.fromOffset(14, 14)
	inviteText.BackgroundTransparency = 1
	inviteText.TextColor3 = Theme.Color.TextDark
	inviteText.Font = Theme.Font.Body
	inviteText.TextSize = 15
	inviteText.TextWrapped = true
	inviteText.ZIndex = 3
	inviteText.Parent = invitePopup

	local activeInviteKind: ("PvP" | "Trade")? = nil
	local activeInviteId: string? = nil

	local acceptInvBtn = UIHelpers.MakeButton({
		Name = "AcceptInviteBtn",
		Text = "ACCEPT!",
		Size = UDim2.fromOffset(168, 40),
		Position = UDim2.new(0, 18, 1, -54),
		Color = Theme.Color.Leaf,
		TextSize = 15,
		Parent = invitePopup,
	})
	local declineInvBtn = UIHelpers.MakeButton({
		Name = "DeclineInviteBtn",
		Text = "DECLINE",
		Size = UDim2.fromOffset(168, 40),
		Position = UDim2.new(1, -186, 1, -54),
		Color = Theme.Color.Ribbon,
		TextSize = 15,
		Parent = invitePopup,
	})

	local function respondInvite(accept: boolean)
		local kind = activeInviteKind
		local id = activeInviteId
		activeInviteKind = nil
		activeInviteId = nil
		UIHelpers.AnimateClose(invitePopup)
		if not kind or not id then
			return
		end
		local fnName = if kind == "PvP"
			then Remotes.Functions.RespondPvPInvite
			else Remotes.Functions.RespondTradeInvite
		local res = Remotes.GetFunction(fnName):InvokeServer(id, accept)
		if res and res.Message then
			showToast(res.Message)
		end
	end
	acceptInvBtn.MouseButton1Click:Connect(function()
		respondInvite(true)
	end)
	declineInvBtn.MouseButton1Click:Connect(function()
		respondInvite(false)
	end)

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
		tradeModal.SetVisible(false)
	end

	local function setChromeVisible(visible: boolean)
		leftHud.Visible = visible
		topChips.Visible = visible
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
			Theme.Color.Gold,
			""
		)
		tradeStatusLbl.Text = if data.PlayerLevel >= Beasts.TRADE_UNLOCK_PLAYER_LEVEL
			then "Trading Unlocked!"
			else string.format("XP %d/%d  •  Trade Lv.50", data.PlayerXP, xpNeed)

		if data.Coins ~= lastCoins then
			Motion.CountUpLabel(coinsLbl, lastCoins, data.Coins, function(v)
				return string.format("%d Coins", v)
			end)
			lastCoins = data.Coins
		else
			coinsLbl.Text = string.format("%d Coins", data.Coins)
		end

		rollsLbl.Text = string.format("%d Free Rolls", data.FreeRolls.Count)
		freeRollDot.Visible = data.FreeRolls.Count > 0
		freeRollDot.Text = tostring(data.FreeRolls.Count)

		eggReadyDot.Visible = data.ActiveEgg ~= nil
			and (data.ActiveEgg.ReadyAtTimestamp <= os.time())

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
		elseif currentContextAction == "TradePlaza" then
			closeAllModals()
			teamModal.OpenTab("PvP", currentProfile)
		elseif currentContextAction == "RaidPortal" then
			closeAllModals()
			teamModal.OpenTab("Raid", currentProfile)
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

	local lastCheck = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now - lastCheck < 0.25 then
			return
		end
		lastCheck = now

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

		local hub = Workspace:FindFirstChild("Hub")
		if hub then
			local shopPos = getWorldPos(hub:FindFirstChild("EggAndTreatmentShop"))
			if shopPos and (pos - shopPos).Magnitude < 24 then
				contextPill.Text = "Beast Market & Eggs  •  Tap to Open!"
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
			local tradePos = getWorldPos(hub:FindFirstChild("TradingPlazaPad"))
			if tradePos and (pos - tradePos).Magnitude < 24 then
				contextPill.Text = "Royal Trading Plaza (Lv.50)  •  Tap to Trade & Duel!"
				contextPill.Visible = true
				currentContextAction = "TradePlaza"
				return
			end
			local raidPos = getWorldPos(hub:FindFirstChild("RaidEventPortal"))
			if raidPos and (pos - raidPos).Magnitude < 24 then
				contextPill.Text = "Raid Boss Event Portal  •  Tap for Co-op Raid!"
				contextPill.Visible = true
				currentContextAction = "RaidPortal"
				return
			end
		end

		if pos.Magnitude < 84 then
			contextPill.Text = "Inside Grand Colosseum  •  Tap for 3v3 Battle!"
			contextPill.Visible = true
			currentContextAction = "Battle"
			return
		end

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

		contextPill.Visible = false
		currentContextAction = nil
	end)

	Remotes.GetEvent(Remotes.Events.OpenBeastFeed).OnClientEvent:Connect(function(beastUid: string)
		if inBattle or starterModal.Visible then
			return
		end
		closeAllModals()
		navDock.Visible = false
		feedModal.OpenForBeast(beastUid, currentProfile)
	end)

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
			if tradeModal.IsVisible() then
				tradeModal.Refresh(nil, profile)
			end
		end)

	-- Step 3 & Step 4: PvP & Trade Invites + Live Trade Window Events
	Remotes.GetEvent(Remotes.Events.PvPInviteReceived).OnClientEvent:Connect(function(payload: any)
		if inBattle or starterModal.Visible or typeof(payload) ~= "table" then
			return
		end
		activeInviteKind = "PvP"
		activeInviteId = payload.InviteId
		inviteText.Text =
			string.format("%s challenged you to a Live 3v3 PvP Duel!", tostring(payload.FromName))
		UIHelpers.AnimateOpen(invitePopup)
	end)

	Remotes.GetEvent(Remotes.Events.TradeInviteReceived).OnClientEvent
		:Connect(function(payload: any)
			if inBattle or starterModal.Visible or typeof(payload) ~= "table" then
				return
			end
			activeInviteKind = "Trade"
			activeInviteId = payload.InviteId
			inviteText.Text =
				string.format("%s invited you to a Safe Beast Trade!", tostring(payload.FromName))
			UIHelpers.AnimateOpen(invitePopup)
		end)

	Remotes.GetEvent(Remotes.Events.TradeStateUpdated).OnClientEvent:Connect(function(view: any)
		if typeof(view) == "table" then
			if not tradeModal.IsVisible() then
				closeAllModals()
				tradeModal.Open(view, currentProfile)
			else
				tradeModal.Refresh(view, currentProfile)
			end
		end
	end)

	Remotes.GetEvent(Remotes.Events.TradeClosed).OnClientEvent:Connect(function(payload: any)
		tradeModal.SetVisible(false)
		if typeof(payload) == "table" and typeof(payload.Message) == "string" then
			showToast(payload.Message)
		end
	end)

	-- Step 5: Co-op Raid Boss Event Listeners!
	Remotes.GetEvent(Remotes.Events.RaidPartyUpdated).OnClientEvent:Connect(function()
		if teamModal.IsVisible() then
			teamModal.Refresh(currentProfile)
		end
	end)

	Remotes.GetEvent(Remotes.Events.RaidStarted).OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or not payload.State then
			return
		end
		inBattle = true
		closeAllModals()
		setChromeVisible(false)
		raidHUD.Refresh(payload.State)
		RaidArenaController.StartRaid(payload.State)
	end)

	Remotes.GetEvent(Remotes.Events.RaidTurnResolved).OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or not payload.State then
			return
		end
		raidHUD.Refresh(payload.State)
		if payload.Events and #payload.Events > 0 then
			RaidArenaController.PlayEvents(payload.Events, payload.State)
		end
	end)

	Remotes.GetEvent(Remotes.Events.RaidEnded).OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		local won = payload.Victory == true
		local ribbonText = resultRibbon:FindFirstChild("RibbonText", true)
		if ribbonText and ribbonText:IsA("TextLabel") then
			ribbonText.Text = if won then "RAID VICTORY!" else "RAID DEFEAT"
		end
		local lines: { string } = {}
		if won then
			table.insert(
				lines,
				string.format(
					"Defeated %s! +%d Coins • +%d Fullness",
					tostring(payload.BossName),
					payload.CoinsEarned or 0,
					payload.FullnessEarned or 0
				)
			)
			if payload.CatalystEarned and payload.CatalystEarned > 0 then
				table.insert(lines, "★ BOSS DROP: +1 Evolution Catalyst!")
			end
			if payload.SpecialBeastName then
				table.insert(
					lines,
					"★ BONUS SPECIAL BEAST: " .. tostring(payload.SpecialBeastName) .. "!"
				)
			end
		else
			table.insert(
				lines,
				"The Raid Boss overwhelmed your party!\nBring more friends (up to 5 players / 15 beasts) & Treatments!"
			)
		end
		resultDetails.Text = table.concat(lines, "\n")

		for i, star in starLabels do
			star.TextColor3 = if won then Theme.Color.Gold else Theme.Color.MetalDark
			local sc = star:FindFirstChildOfClass("UIScale")
			if sc then
				sc.Scale = 0.01
				task.delay(0.15 + (i - 1) * 0.18, function()
					Motion.Tween(sc, Motion.Preset.StarPop, { Scale = 1 })
				end)
			end
		end

		onDismissResult = function()
			inBattle = false
			raidHUD.SetVisible(false)
			RaidArenaController.EndRaid()
			setChromeVisible(true)
			refreshHUD()
		end
		UIHelpers.AnimateOpen(resultPanel)
		resultRibbon.Position = UDim2.new(0.5, 0, 0, -40)
		Motion.Tween(resultRibbon, Motion.Preset.RibbonDrop, { Position = UDim2.new(0.5, 0, 0, 2) })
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
		if typeof(payload) == "table" then
			if typeof(payload.Message) == "string" then
				showToast(payload.Message)
			end
			if typeof(payload.BeastUid) == "string" then
				task.delay(0.2, function()
					local mdl = BeastAnimator.FindPlotBeastByUid(payload.BeastUid)
					if mdl then
						BeastAnimator.PlayAction(mdl, "Evolve")
						local pos = mdl:GetPivot().Position
						CombatVFX.PlayEvolutionFanfare(pos, Theme.Color.Gold, mdl)
					end
				end)
			end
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

		local won = payload.Winner == "Player"
		if won then
			BattleArenaController.CelebrateVictory()
		end

		-- Show Cartoon Medieval Victory / Defeat Ribbon + Staggered Star Pops (design.md §5.4 & §8)!
		local ribbonText = resultRibbon:FindFirstChild("RibbonText", true)
		if ribbonText and ribbonText:IsA("TextLabel") then
			ribbonText.Text = if won then "VICTORY!" else "DEFEATED"
		end
		local lines: { string } = {}
		if won then
			table.insert(
				lines,
				string.format(
					"+%d Coins   •   +%d Fullness XP",
					payload.CoinsEarned or 0,
					payload.FullnessEarned or 0
				)
			)
			if payload.UnlockedBeastName then
				table.insert(lines, "★ NEW PARTNER: " .. payload.UnlockedBeastName .. "!")
			end
			if payload.CatalystEarned and payload.CatalystEarned > 0 then
				table.insert(
					lines,
					string.format(
						"★ BOSS DROP: +%d Evolution Catalyst%s!",
						payload.CatalystEarned,
						if payload.CatalystEarned > 1 then "s" else ""
					)
				)
			end
			if payload.RecruitedBeastName then
				table.insert(
					lines,
					"★ WILD RECRUIT: " .. payload.RecruitedBeastName .. " joined your Plot!"
				)
			end
		else
			table.insert(
				lines,
				"Your beasts fought bravely!\nFeed them in your pens or apply Treatments to grow stronger."
			)
		end
		resultDetails.Text = table.concat(lines, "\n")

		local earnedStars = if won then math.clamp(payload.StarsEarned or 3, 1, 3) else 0
		for i, star in starLabels do
			star.TextColor3 = if i <= earnedStars then Theme.Color.Gold else Theme.Color.MetalDark
			local sc = star:FindFirstChildOfClass("UIScale")
			if sc then
				sc.Scale = 0.01
				task.delay(0.15 + (i - 1) * 0.18, function()
					Motion.Tween(sc, Motion.Preset.StarPop, { Scale = 1 })
				end)
			end
		end

		local function cleanupBattle()
			inBattle = false
			latestBattleState = nil
			battleHUD.SetVisible(false)
			BattleArenaController.EndBattle()
			setChromeVisible(true)
			refreshHUD()
		end

		onDismissResult = cleanupBattle
		UIHelpers.AnimateOpen(resultPanel)
		resultRibbon.Position = UDim2.new(0.5, 0, 0, -40)
		Motion.Tween(resultRibbon, Motion.Preset.RibbonDrop, { Position = UDim2.new(0.5, 0, 0, 2) })
	end)

	task.spawn(function()
		local initial = Remotes.GetFunction(Remotes.Functions.GetProfile):InvokeServer()
		if initial then
			currentProfile = initial
			lastCoins = initial.Coins
			refreshHUD()
		end
	end)
end

return MainUI
