--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Moves = require(Shared:WaitForChild("Data"):WaitForChild("Moves") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local ClickFeedModal = {}

local MAX_FEED_REACH_STUDS = 58

local function findPenBeastModel(beastUid: string): Model?
	local targetName = "PenBeast_" .. beastUid
	local plotPads = Workspace:FindFirstChild("PlotPads")
	if plotPads then
		for _, pad in plotPads:GetChildren() do
			local activeFolder = pad:FindFirstChild("ActiveBeasts")
			if activeFolder then
				local found = activeFolder:FindFirstChild(targetName)
				if found and found:IsA("Model") then
					return found
				end
			end
		end
	end
	return nil
end

-- Spammable 3D Feeding Animation!
--   Stage 1 (Baby): Smooth Hand-Feed glide into mouth!
--   Stage 2+ (Adult): Parabolic Food-Throw arc into mouth!
local function play3DFeedMotion(beastUid: string, foodId: string, beastStage: number)
	local beastModel = findPenBeastModel(beastUid)
	if not beastModel or not beastModel.PrimaryPart then
		return
	end

	local foodDef = Foods.Catalog[foodId]
	local foodColor = if foodDef
		then Color3.fromRGB(foodDef.Color[1], foodDef.Color[2], foodDef.Color[3])
		else Color3.fromRGB(255, 192, 64)

	local body = beastModel.PrimaryPart
	local targetPos = (body.CFrame * CFrame.new(0, 1.0, -2.8)).Position

	local prop = Instance.new("Part")
	prop.Name = "FedFoodProp"
	prop.Shape = Enum.PartType.Ball
	prop.Size = Vector3.new(1.15, 1.15, 1.15)
	prop.Color = foodColor
	prop.Material = Enum.Material.Neon
	prop.Anchored = true
	prop.CanCollide = false
	prop.Parent = Workspace

	local startPos = if beastStage <= 1
		then (body.CFrame * CFrame.new(0, 0.8, -6.5)).Position
		else (body.CFrame * CFrame.new(math.random(-3, 3), 2.5, -15)).Position
	prop.Position = startPos

	task.spawn(function()
		local duration = if beastStage <= 1 then 0.20 else 0.28
		local arcHeight = if beastStage <= 1 then 0.6 else 5.4
		local t0 = os.clock()
		while true do
			local alpha = math.clamp((os.clock() - t0) / duration, 0, 1)
			local pos = startPos:Lerp(targetPos, alpha)
			pos += Vector3.new(0, math.sin(alpha * math.pi) * arcHeight, 0)
			prop.Position = pos
			if alpha >= 1 then
				break
			end
			task.wait()
		end

		TweenService:Create(
			prop,
			TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = Vector3.new(2.8, 2.8, 2.8), Transparency = 1 }
		):Play()
		task.delay(0.18, function()
			if prop.Parent then
				prop:Destroy()
			end
		end)
	end)
end

function ClickFeedModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local activeBeastUid: string? = nil
	local selectedMoveSlot = 2
	local savedCameraType: Enum.CameraType? = nil
	local rangeConn: RBXScriptConnection? = nil

	-- Sleek Top Hero Pill floating above the 3D beast!
	local topPill = UIHelpers.MakePanel({
		Name = "FeedTopPill",
		Size = UDim2.fromOffset(580, 70),
		Position = UDim2.new(0.5, 0, 0, 94),
		AccentColor = UIHelpers.Theme.Emerald,
		Parent = screen,
	})

	local beastHeroTitle = Instance.new("TextLabel")
	beastHeroTitle.Size = UDim2.new(1, -24, 0, 24)
	beastHeroTitle.Position = UDim2.fromOffset(12, 8)
	beastHeroTitle.BackgroundTransparency = 1
	beastHeroTitle.TextColor3 = UIHelpers.Theme.TextMain
	beastHeroTitle.Font = Enum.Font.GothamBlack
	beastHeroTitle.TextSize = 15
	beastHeroTitle.TextXAlignment = Enum.TextXAlignment.Left
	beastHeroTitle.Text = "Beast"
	beastHeroTitle.Parent = topPill

	local topFullnessBox = Instance.new("Frame")
	topFullnessBox.Size = UDim2.new(1, -24, 0, 20)
	topFullnessBox.Position = UDim2.fromOffset(12, 38)
	topFullnessBox.BackgroundTransparency = 1
	topFullnessBox.Parent = topPill

	local evolveNowBtn = UIHelpers.MakeButton({
		Name = "FeedEvolveNowBtn",
		Text = "★ EVOLVE!",
		Size = UDim2.fromOffset(146, 46),
		Position = UDim2.new(1, -158, 0.5, -23),
		Color = UIHelpers.Theme.Gold,
		TextSize = 13,
		CornerRadius = 10,
		Parent = topPill,
	})
	evolveNowBtn.Visible = false

	-- Bottom-docked Spammable Food Tray (keeps the center-top 3D beast 100% visible!)
	local panel = UIHelpers.MakePanel({
		Name = "ClickFeedPanel",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.new(0.84, 0, 0, 244),
		Position = UDim2.new(0.5, 0, 1, -12),
		AccentColor = UIHelpers.Theme.Emerald,
		MinSize = Vector2.new(460, 232),
		MaxSize = Vector2.new(780, 250),
		Parent = screen,
	})

	local feedStatsLabel = Instance.new("TextLabel")
	feedStatsLabel.Size = UDim2.new(1, -66, 0, 22)
	feedStatsLabel.Position = UDim2.fromOffset(16, 10)
	feedStatsLabel.BackgroundTransparency = 1
	feedStatsLabel.TextColor3 = UIHelpers.Theme.TextMain
	feedStatsLabel.Font = Enum.Font.GothamBold
	feedStatsLabel.TextSize = 13
	feedStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
	feedStatsLabel.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseFeed",
		Text = "Done",
		Size = UDim2.fromOffset(62, 26),
		Position = UDim2.new(1, -74, 0, 8),
		Color = UIHelpers.Theme.Crimson,
		TextSize = 12,
		CornerRadius = 8,
		Parent = panel,
	})

	-- Compact Move Slots Strip (Slots 1-4 + Lock)
	local slotRow = Instance.new("Frame")
	slotRow.Size = UDim2.new(1, -32, 0, 56)
	slotRow.Position = UDim2.fromOffset(16, 38)
	slotRow.BackgroundTransparency = 1
	slotRow.Parent = panel

	local slotLayout = Instance.new("UIListLayout")
	slotLayout.FillDirection = Enum.FillDirection.Horizontal
	slotLayout.Padding = UDim.new(0, 6)
	slotLayout.Parent = slotRow

	-- Bottom Horizontal Spammable Food Strip
	local foodScroll = Instance.new("ScrollingFrame")
	foodScroll.Size = UDim2.new(1, -32, 0, 132)
	foodScroll.Position = UDim2.fromOffset(16, 102)
	foodScroll.BackgroundColor3 = UIHelpers.Theme.BgDeep
	foodScroll.BorderSizePixel = 0
	foodScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	foodScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	foodScroll.ScrollingDirection = Enum.ScrollingDirection.X
	foodScroll.ScrollBarThickness = 5
	foodScroll.Parent = panel
	UIHelpers.MakeCorner(foodScroll, 10)
	UIHelpers.MakeStroke(foodScroll, UIHelpers.Theme.BorderSubtle, 1, 0.45)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 8)
	pad.Parent = foodScroll

	local foodLayout = Instance.new("UIListLayout")
	foodLayout.FillDirection = Enum.FillDirection.Horizontal
	foodLayout.Padding = UDim.new(0, 8)
	foodLayout.Parent = foodScroll

	local function stopRangeWatch()
		if rangeConn then
			rangeConn:Disconnect()
			rangeConn = nil
		end
	end

	local function restoreCamera()
		local camera = Workspace.CurrentCamera
		if camera and savedCameraType then
			camera.CameraType = savedCameraType
			local char = Players.LocalPlayer.Character
			if char then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					camera.CameraSubject = hum
				end
			end
			savedCameraType = nil
		end
	end

	local function focusCameraOnBeast(beastUid: string)
		local model = findPenBeastModel(beastUid)
		local camera = Workspace.CurrentCamera
		if not model or not model.PrimaryPart or not camera then
			return
		end
		if not savedCameraType then
			savedCameraType = camera.CameraType
		end
		camera.CameraType = Enum.CameraType.Scriptable
		local bodyCF = model.PrimaryPart.CFrame
		local camPos = (bodyCF * CFrame.new(0, 3.0, -13.0)).Position
		local lookPos = (bodyCF * CFrame.new(0, -1.0, 0)).Position
		TweenService:Create(
			camera,
			TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = CFrame.lookAt(camPos, lookPos) }
		):Play()
	end

	local controller = {}

	function controller.SetVisible(visible: boolean)
		if visible then
			UIHelpers.AnimateOpen(topPill)
			UIHelpers.AnimateOpen(panel)
		else
			stopRangeWatch()
			UIHelpers.AnimateClose(topPill)
			UIHelpers.AnimateClose(panel)
			activeBeastUid = nil
			restoreCamera()
		end
	end

	closeBtn.MouseButton1Click:Connect(function()
		controller.SetVisible(false)
	end)

	evolveNowBtn.MouseButton1Click:Connect(function()
		local uid = activeBeastUid
		if not uid then
			return
		end
		local res = Remotes.GetFunction(Remotes.Functions.EvolveBeast):InvokeServer(uid)
		if res and res.Message then
			showToast(res.Message)
		end
		if res and res.Ok then
			task.delay(0.2, function()
				if panel.Visible and activeBeastUid == uid then
					focusCameraOnBeast(uid)
				end
			end)
		end
	end)

	-- Auto-hide smoothly if the player walks/teleports out of reach of the beast!
	local function startRangeWatch(beastUid: string)
		stopRangeWatch()
		rangeConn = RunService.Heartbeat:Connect(function()
			if not panel.Visible or activeBeastUid ~= beastUid then
				stopRangeWatch()
				return
			end
			local char = Players.LocalPlayer.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
			local model = findPenBeastModel(beastUid)
			if not root or not root:IsA("BasePart") or not model or not model.PrimaryPart then
				return
			end
			if (root.Position - model.PrimaryPart.Position).Magnitude > MAX_FEED_REACH_STUDS then
				controller.SetVisible(false)
				showToast("Moved out of feeding range.")
			end
		end)
	end

	function controller.Refresh(data: PlayerProfile?)
		if not data or not activeBeastUid then
			return
		end
		local beast = data.Beasts[activeBeastUid]
		if not beast then
			controller.SetVisible(false)
			return
		end

		local species = Beasts.Species[beast.SpeciesId]
		local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
		local nextEvo = Beasts.GetNextEvolutionLevel(beast.Stage)
		local feedStyle = if beast.Stage <= 1 then "Baby Hand-Feed" else "Adult Throw-Feed"
		local evoCheck = Beasts.CheckEvolution(beast, data.EvolutionCatalysts or 0)

		if evoCheck.CanEvolve and evoCheck.TargetSpeciesId then
			local targetSp = Beasts.Species[evoCheck.TargetSpeciesId]
			evolveNowBtn.Visible = true
			evolveNowBtn.Text =
				string.format("★ EVOLVE!\n%s", if targetSp then targetSp.Name else "Next Stage")
			beastHeroTitle.Size = UDim2.new(1, -176, 0, 24)
			topFullnessBox.Size = UDim2.new(1, -176, 0, 20)
		else
			evolveNowBtn.Visible = false
			beastHeroTitle.Size = UDim2.new(1, -24, 0, 24)
			topFullnessBox.Size = UDim2.new(1, -24, 0, 20)
		end

		beastHeroTitle.Text = string.format(
			"%s  [%s]  •  Lv.%d/100  •  %s  (Evo Lv.%s)",
			beast.Nickname or species.Name,
			species.Element,
			beast.Level,
			feedStyle,
			tostring(nextEvo or "MAX")
		)

		UIHelpers.ClearChildren(topFullnessBox)
		UIHelpers.MakeProgressBar(
			topFullnessBox,
			UDim2.fromScale(1, 1),
			UDim2.fromOffset(0, 0),
			if beast.Level >= Beasts.MAX_BEAST_LEVEL
				then 1
				else beast.Fullness / math.max(1, fullNext),
			UIHelpers.Theme.Emerald,
			if beast.Level >= Beasts.MAX_BEAST_LEVEL
				then "MAX LEVEL 100"
				else string.format(
					"Fullness Progress: %d / %d  ->  Lv.%d",
					beast.Fullness,
					fullNext,
					beast.Level + 1
				)
		)

		feedStatsLabel.Text = string.format(
			"HP %.1f  •  ATK %.1f  •  DEF %.1f  •  SPD %.1f  •  CRIT %.1f%%    (Spam-click foods below!)",
			beast.Stats.HP,
			beast.Stats.ATK,
			beast.Stats.DEF,
			beast.Stats.SPD,
			beast.Stats.CRIT
		)

		UIHelpers.ClearChildren(slotRow)
		for slot = 1, 4 do
			local m = beast.Moves[slot]
			local col = Instance.new("Frame")
			col.Size = UDim2.new(0.25, -5, 1, 0)
			col.BackgroundTransparency = 1
			col.Parent = slotRow

			local moveColor = UIHelpers.Theme.BgCardLight
			local labelText = string.format("Slot %d (Empty)", slot)
			if m then
				local def = Moves[m.MoveId]
				local elem = m.OverrideElement or def.Element
				local ec = Elements.Colors[elem] or { 90, 120, 180 }
				moveColor = Color3.fromRGB(
					math.floor(ec[1] * 0.45),
					math.floor(ec[2] * 0.45),
					math.floor(ec[3] * 0.45)
				)
				labelText = string.format("Slot %d: %s [%s]", slot, def.Name, elem)
			end

			local slotBtn = UIHelpers.MakeButton({
				Name = "Slot_" .. slot,
				Text = labelText,
				Size = UDim2.new(1, 0, 0, 34),
				Color = if selectedMoveSlot == slot then UIHelpers.Theme.Sky else moveColor,
				TextSize = 11,
				CornerRadius = 8,
				Parent = col,
			})
			slotBtn.MouseButton1Click:Connect(function()
				selectedMoveSlot = slot
				controller.Refresh(data)
			end)

			if m then
				local lockBtn = UIHelpers.MakeButton({
					Name = "Lock_" .. slot,
					Text = if m.Locked then "LOCKED" else "Unlocked",
					Size = UDim2.new(1, 0, 0, 18),
					Position = UDim2.fromOffset(0, 37),
					Color = if m.Locked then UIHelpers.Theme.Amber else Color3.fromRGB(52, 60, 78),
					TextSize = 10,
					CornerRadius = 6,
					Parent = col,
				})
				lockBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.ToggleMoveLock)
						:InvokeServer(beast.Uid, slot)
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end
		end

		UIHelpers.ClearChildren(foodScroll)
		local anyFood = false
		for _, foodId in Foods.OrderedIds do
			local count = data.FoodInventory[foodId] or 0
			local food = Foods.Catalog[foodId]
			if food and count > 0 then
				anyFood = true
				local rc = Foods.RarityColors[food.Rarity] or { 120, 120, 120 }
				local cardBtn = UIHelpers.MakeButton({
					Name = "FeedCard_" .. foodId,
					Text = string.format(
						"[%s] x%d\n%s\n%s",
						food.Rarity,
						count,
						food.Name,
						food.Description
					),
					Size = UDim2.fromOffset(162, 112),
					Color = Color3.fromRGB(
						math.floor(rc[1] * 0.42),
						math.floor(rc[2] * 0.42),
						math.floor(rc[3] * 0.42)
					),
					TextSize = 11,
					CornerRadius = 10,
					Parent = foodScroll,
				})
				UIHelpers.MakeStroke(cardBtn, Color3.fromRGB(rc[1], rc[2], rc[3]), 1.6)

				cardBtn.MouseButton1Click:Connect(function()
					play3DFeedMotion(beast.Uid, foodId, beast.Stage)
					task.spawn(function()
						local res = Remotes.GetFunction(Remotes.Functions.FeedBeast)
							:InvokeServer(beast.Uid, foodId, selectedMoveSlot)
						if res and res.Message then
							showToast(res.Message)
						end
					end)
				end)
			end
		end

		if not anyFood then
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.Size = UDim2.fromOffset(500, 100)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.TextColor3 = UIHelpers.Theme.TextMuted
			emptyLbl.Font = Enum.Font.GothamMedium
			emptyLbl.TextSize = 14
			emptyLbl.Text = "Your Food Bag is empty! Open 'Roll Food' to spin more dishes."
			emptyLbl.Parent = foodScroll
		end
	end

	function controller.OpenForBeast(beastUid: string, data: PlayerProfile?)
		activeBeastUid = beastUid
		controller.SetVisible(true)
		focusCameraOnBeast(beastUid)
		startRangeWatch(beastUid)
		controller.Refresh(data)
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	return controller
end

return ClickFeedModal
