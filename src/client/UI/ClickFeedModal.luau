--!strict
-- Cartoon Medieval Click-to-Feed Modal + Juicy 3D Beast Eat/Evolve Animations (per design.md §5.4 & §6.1)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Moves = require(Shared:WaitForChild("Data"):WaitForChild("Moves") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local CombatVFX = require(Shared:WaitForChild("VFX"):WaitForChild("CombatVFX") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

local ClientRoot = script.Parent.Parent
local BeastAnimator =
	require(ClientRoot:WaitForChild("Controllers"):WaitForChild("BeastAnimator") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local ClickFeedModal = {}

local MAX_FEED_REACH_STUDS = 58

-- Spammable 3D Feeding Motion + Triggers BeastAnimator "Eat" Chomp Animation!
local function play3DFeedMotion(beastUid: string, foodId: string, beastStage: number)
	local beastModel = BeastAnimator.FindPlotBeastByUid(beastUid)
	if not beastModel then
		return
	end
	local body = beastModel:FindFirstChild("Body") or beastModel.PrimaryPart
	if not body or not body:IsA("BasePart") then
		return
	end

	local foodDef = Foods.Catalog[foodId]
	local foodColor = if foodDef
		then Color3.fromRGB(foodDef.Color[1], foodDef.Color[2], foodDef.Color[3])
		else Theme.Color.Gold

	local targetPos = (body.CFrame * CFrame.new(0, 0.9, -2.5)).Position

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
		then (body.CFrame * CFrame.new(0, 0.7, -6.2)).Position
		else (body.CFrame * CFrame.new(math.random(-3, 3), 2.6, -14.5)).Position
	prop.Position = startPos

	task.spawn(function()
		local duration = if beastStage <= 1 then 0.20 else 0.28
		local arcHeight = if beastStage <= 1 then 0.6 else 5.2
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

		-- Trigger juicy cartoon Chomp + 5-layer feed sparkle burst!
		BeastAnimator.PlayAction(beastModel, "Eat")
		local isHighRarity = foodDef ~= nil
			and (
				foodDef.Rarity == "Rare"
				or foodDef.Rarity == "Epic"
				or foodDef.Rarity == "Legendary"
				or foodDef.Rarity == "Mythic"
				or foodDef.Rarity == "Secret"
			)
		CombatVFX.PlayFeedBurst(targetPos, foodColor, isHighRarity)

		TweenService:Create(
			prop,
			TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = Vector3.new(2.6, 2.6, 2.6), Transparency = 1 }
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

	-- Top Wooden Hero Plaque floating cleanly above the unoccluded 3D beast!
	local topPill = UIHelpers.MakePanel({
		Name = "FeedTopPill",
		Size = UDim2.fromOffset(590, 74),
		Position = UDim2.new(0.5, 0, 0, 96),
		Compact = true,
		Parent = screen,
	})

	local beastHeroTitle = Instance.new("TextLabel")
	beastHeroTitle.Size = UDim2.new(1, -28, 0, 24)
	beastHeroTitle.Position = UDim2.fromOffset(14, 10)
	beastHeroTitle.BackgroundTransparency = 1
	beastHeroTitle.TextColor3 = Theme.Color.TextDark
	beastHeroTitle.Font = Theme.Font.Body
	beastHeroTitle.TextSize = 15
	beastHeroTitle.TextXAlignment = Enum.TextXAlignment.Left
	beastHeroTitle.Text = "Beast"
	beastHeroTitle.ZIndex = 3
	beastHeroTitle.Parent = topPill

	local topFullnessBox = Instance.new("Frame")
	topFullnessBox.Size = UDim2.new(1, -28, 0, 22)
	topFullnessBox.Position = UDim2.fromOffset(14, 39)
	topFullnessBox.BackgroundTransparency = 1
	topFullnessBox.ZIndex = 3
	topFullnessBox.Parent = topPill

	local evolveNowBtn = UIHelpers.MakeButton({
		Name = "FeedEvolveNowBtn",
		Text = "★ EVOLVE!",
		Size = UDim2.fromOffset(152, 48),
		Position = UDim2.new(1, -166, 0.5, -24),
		Color = Theme.Color.Leaf,
		TextSize = 13,
		CornerRadius = 10,
		Parent = topPill,
	})
	evolveNowBtn.Visible = false

	-- Bottom-docked Wooden Spammable Food Tray (Beast stays 100% visible in center!)
	local panel = UIHelpers.MakePanel({
		Name = "ClickFeedPanel",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.new(0.84, 0, 0, 250),
		Position = UDim2.new(0.5, 0, 1, -12),
		MinSize = Vector2.new(480, 238),
		MaxSize = Vector2.new(790, 256),
		Compact = true,
		Parent = screen,
	})

	local feedStatsLabel = Instance.new("TextLabel")
	feedStatsLabel.Size = UDim2.new(1, -96, 0, 22)
	feedStatsLabel.Position = UDim2.fromOffset(18, 12)
	feedStatsLabel.BackgroundTransparency = 1
	feedStatsLabel.TextColor3 = Theme.Color.TextDark
	feedStatsLabel.Font = Theme.Font.Body
	feedStatsLabel.TextSize = 13
	feedStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
	feedStatsLabel.ZIndex = 3
	feedStatsLabel.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseFeed",
		Text = "Done",
		Size = UDim2.fromOffset(72, 28),
		Position = UDim2.new(1, -86, 0, 10),
		Color = Theme.Color.Ribbon,
		TextSize = 13,
		CornerRadius = 9,
		Parent = panel,
	})

	local slotRow = Instance.new("Frame")
	slotRow.Size = UDim2.new(1, -36, 0, 58)
	slotRow.Position = UDim2.fromOffset(18, 42)
	slotRow.BackgroundTransparency = 1
	slotRow.ZIndex = 3
	slotRow.Parent = panel

	local slotLayout = Instance.new("UIListLayout")
	slotLayout.FillDirection = Enum.FillDirection.Horizontal
	slotLayout.Padding = UDim.new(0, 6)
	slotLayout.Parent = slotRow

	local foodScroll = Instance.new("ScrollingFrame")
	foodScroll.Size = UDim2.new(1, -36, 0, 130)
	foodScroll.Position = UDim2.fromOffset(18, 106)
	foodScroll.BackgroundColor3 = Theme.Color.WoodPanelInset
	foodScroll.BorderSizePixel = 0
	foodScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	foodScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	foodScroll.ScrollingDirection = Enum.ScrollingDirection.X
	foodScroll.ScrollBarThickness = 5
	foodScroll.ScrollBarImageColor3 = Theme.Color.Gold
	foodScroll.ZIndex = 3
	foodScroll.Parent = panel
	UIHelpers.MakeCorner(foodScroll, 10)
	UIHelpers.MakeStroke(foodScroll, Theme.Color.Outline, 2.2)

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
		local model = BeastAnimator.FindPlotBeastByUid(beastUid)
		local camera = Workspace.CurrentCamera
		if not model or not camera then
			return
		end
		local anchor = model:FindFirstChild("Body") or model.PrimaryPart
		if not anchor or not anchor:IsA("BasePart") then
			return
		end
		if not savedCameraType then
			savedCameraType = camera.CameraType
		end
		camera.CameraType = Enum.CameraType.Scriptable
		local bodyCF = anchor.CFrame
		local scaleAttr = model:GetAttribute("ScaleFactor")
		local distScale = if typeof(scaleAttr) == "number"
			then math.clamp(scaleAttr, 0.7, 2.2)
			else 1
		local camPos = (bodyCF * CFrame.new(0, 2.6 * distScale, -12.5 * distScale)).Position
		local lookPos = (bodyCF * CFrame.new(0, -0.6 * distScale, 0)).Position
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
			task.delay(0.22, function()
				local evolvedModel = BeastAnimator.FindPlotBeastByUid(uid)
				if evolvedModel then
					BeastAnimator.PlayAction(evolvedModel, "Evolve")
				end
				if panel.Visible and activeBeastUid == uid then
					focusCameraOnBeast(uid)
				end
			end)
		end
	end)

	local function startRangeWatch(beastUid: string)
		stopRangeWatch()
		rangeConn = RunService.Heartbeat:Connect(function()
			if not panel.Visible or activeBeastUid ~= beastUid then
				stopRangeWatch()
				return
			end
			local char = Players.LocalPlayer.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
			local model = BeastAnimator.FindPlotBeastByUid(beastUid)
			local anchor = if model then model.PrimaryPart else nil
			if not root or not root:IsA("BasePart") or not anchor then
				return
			end
			if (root.Position - anchor.Position).Magnitude > MAX_FEED_REACH_STUDS then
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
			beastHeroTitle.Size = UDim2.new(1, -184, 0, 24)
			topFullnessBox.Size = UDim2.new(1, -184, 0, 22)
		else
			evolveNowBtn.Visible = false
			beastHeroTitle.Size = UDim2.new(1, -28, 0, 24)
			topFullnessBox.Size = UDim2.new(1, -28, 0, 22)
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
			Theme.Color.Gold,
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
			"HP %.1f  •  ATK %.1f  •  DEF %.1f  •  SPD %.1f  •  CRIT %.1f%%   (Tap foods to toss!)",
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
			col.ZIndex = 3
			col.Parent = slotRow

			local moveColor = Theme.Color.WoodDark
			local labelText = string.format("Slot %d (Empty)", slot)
			if m then
				local def = Moves[m.MoveId]
				local elem = m.OverrideElement or def.Element
				local ec = Elements.Colors[elem] or { 90, 120, 180 }
				moveColor = Color3.fromRGB(
					math.floor(ec[1] * 0.56),
					math.floor(ec[2] * 0.56),
					math.floor(ec[3] * 0.56)
				)
				labelText = string.format("Slot %d: %s [%s]", slot, def.Name, elem)
			end

			local slotBtn = UIHelpers.MakeButton({
				Name = "Slot_" .. slot,
				Text = labelText,
				Size = UDim2.new(1, 0, 0, 34),
				Color = if selectedMoveSlot == slot then Theme.Color.Gold else moveColor,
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
					Size = UDim2.new(1, 0, 0, 20),
					Position = UDim2.fromOffset(0, 37),
					Color = if m.Locked then Theme.Color.Ribbon else Theme.Color.WoodDark,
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
				local rCol = Theme.Rarity[food.Rarity] or Theme.Color.Cream
				local cardBtn = UIHelpers.MakeButton({
					Name = "FeedCard_" .. foodId,
					Text = string.format(
						"[%s] x%d\n%s\n%s",
						food.Rarity,
						count,
						food.Name,
						food.Description
					),
					Size = UDim2.fromOffset(166, 112),
					Color = Theme.Color.WoodDark,
					TextSize = 11,
					CornerRadius = 10,
					Parent = foodScroll,
				})
				local st = cardBtn:FindFirstChildOfClass("UIStroke")
				if st then
					st.Color = rCol
					st.Thickness = 2.6
				end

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
			emptyLbl.TextColor3 = Theme.Color.Cream
			emptyLbl.Font = Theme.Font.Body
			emptyLbl.TextSize = 14
			emptyLbl.Text = "Your Food Bag is empty! Open 'Roll Food' to spin more dishes."
			emptyLbl.ZIndex = 4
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
