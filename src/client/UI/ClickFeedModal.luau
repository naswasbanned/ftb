--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Moves = require(Shared:WaitForChild("Data"):WaitForChild("Moves") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local ClickFeedModal = {}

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
	prop.Size = Vector3.new(1.1, 1.1, 1.1)
	prop.Color = foodColor
	prop.Material = Enum.Material.Neon
	prop.Anchored = true
	prop.CanCollide = false
	prop.Parent = Workspace

	local startPos = if beastStage <= 1
		-- Baby Hand-Feed: close & gentle right in front of snout
		then (body.CFrame * CFrame.new(0, 0.8, -6.5)).Position
		-- Adult Throw-Food: tossed from further away in a high arc
		else (body.CFrame * CFrame.new(math.random(-3, 3), 2.5, -15)).Position

	prop.Position = startPos

	task.spawn(function()
		local duration = if beastStage <= 1 then 0.22 else 0.30
		local arcHeight = if beastStage <= 1 then 0.6 else 5.5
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

		-- Chomp burst!
		TweenService:Create(
			prop,
			TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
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

	-- Bottom-docked overlay so the 3D Beast stays clearly visible in the TOP half!
	local panel = Instance.new("Frame")
	panel.Name = "ClickFeedPanel"
	panel.Size = UDim2.fromOffset(740, 264)
	panel.Position = UDim2.new(0.5, -370, 1, -276)
	panel.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
	panel.BackgroundTransparency = 0.08
	panel.Visible = false
	panel.Parent = screen
	UIHelpers.MakeCorner(panel, 14)
	UIHelpers.MakeStroke(panel, Color3.fromRGB(76, 206, 134), 2)

	local feedTitle = Instance.new("TextLabel")
	feedTitle.Size = UDim2.new(1, -60, 0, 26)
	feedTitle.Position = UDim2.fromOffset(14, 8)
	feedTitle.BackgroundTransparency = 1
	feedTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	feedTitle.Font = Enum.Font.GothamBold
	feedTitle.TextSize = 16
	feedTitle.TextXAlignment = Enum.TextXAlignment.Left
	feedTitle.Text = "Feed Beast"
	feedTitle.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseFeed",
		Text = "X",
		Size = UDim2.fromOffset(30, 28),
		Position = UDim2.new(1, -40, 0, 8),
		Color = Color3.fromRGB(165, 56, 56),
		Parent = panel,
	})

	local feedStatsLabel = Instance.new("TextLabel")
	feedStatsLabel.Size = UDim2.new(0.58, -14, 0, 20)
	feedStatsLabel.Position = UDim2.fromOffset(14, 36)
	feedStatsLabel.BackgroundTransparency = 1
	feedStatsLabel.TextColor3 = Color3.fromRGB(212, 226, 248)
	feedStatsLabel.Font = Enum.Font.GothamMedium
	feedStatsLabel.TextSize = 12
	feedStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
	feedStatsLabel.Parent = panel

	local feedXPContainer = Instance.new("Frame")
	feedXPContainer.Size = UDim2.new(0.42, -16, 0, 20)
	feedXPContainer.Position = UDim2.new(0.58, 4, 0, 36)
	feedXPContainer.BackgroundTransparency = 1
	feedXPContainer.Parent = panel

	-- Compact Move Slot Row (Slots 1-4 + Lock toggle)
	local slotRow = Instance.new("Frame")
	slotRow.Size = UDim2.new(1, -28, 0, 56)
	slotRow.Position = UDim2.fromOffset(14, 62)
	slotRow.BackgroundTransparency = 1
	slotRow.Parent = panel

	local slotLayout = Instance.new("UIListLayout")
	slotLayout.FillDirection = Enum.FillDirection.Horizontal
	slotLayout.Padding = UDim.new(0, 6)
	slotLayout.Parent = slotRow

	-- Bottom Horizontal Spammable Food Strip!
	local foodScroll = Instance.new("ScrollingFrame")
	foodScroll.Size = UDim2.new(1, -28, 0, 128)
	foodScroll.Position = UDim2.fromOffset(14, 126)
	foodScroll.BackgroundColor3 = Color3.fromRGB(12, 16, 24)
	foodScroll.BorderSizePixel = 0
	foodScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	foodScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	foodScroll.ScrollingDirection = Enum.ScrollingDirection.X
	foodScroll.Parent = panel
	UIHelpers.MakeCorner(foodScroll, 8)

	local foodLayout = Instance.new("UIListLayout")
	foodLayout.FillDirection = Enum.FillDirection.Horizontal
	foodLayout.Padding = UDim.new(0, 8)
	foodLayout.Parent = foodScroll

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
		-- Frame the beast cleanly in the upper half above our bottom food dock!
		local camPos = (bodyCF * CFrame.new(0, 3.2, -13.5)).Position
		local lookPos = (bodyCF * CFrame.new(0, -1.2, 0)).Position
		TweenService:Create(
			camera,
			TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = CFrame.lookAt(camPos, lookPos) }
		):Play()
	end

	closeBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
		activeBeastUid = nil
		restoreCamera()
	end)

	local controller = {}

	function controller.Refresh(data: PlayerProfile?)
		if not data or not activeBeastUid then
			return
		end
		local beast = data.Beasts[activeBeastUid]
		if not beast then
			panel.Visible = false
			restoreCamera()
			return
		end

		local species = Beasts.Species[beast.SpeciesId]
		local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
		local nextEvo = Beasts.GetNextEvolutionLevel(beast.Stage)
		local feedStyle = if beast.Stage <= 1 then "Hand-Feed (Baby)" else "Throw Food (Adult)"

		feedTitle.Text = string.format(
			"%s [%s] — Lv.%d/100 (Stage %d | %s | Evo Lv.%s)",
			beast.Nickname or species.Name,
			species.Element,
			beast.Level,
			beast.Stage,
			feedStyle,
			tostring(nextEvo or "MAX")
		)
		feedStatsLabel.Text = string.format(
			"HP:%.1f  ATK:%.1f  DEF:%.1f  SPD:%.1f  CRIT:%.1f%%",
			beast.Stats.HP,
			beast.Stats.ATK,
			beast.Stats.DEF,
			beast.Stats.SPD,
			beast.Stats.CRIT
		)

		UIHelpers.ClearChildren(feedXPContainer)
		UIHelpers.MakeProgressBar(
			feedXPContainer,
			UDim2.fromScale(1, 1),
			UDim2.fromOffset(0, 0),
			if beast.Level >= Beasts.MAX_BEAST_LEVEL
				then 1
				else beast.Fullness / math.max(1, fullNext),
			Color3.fromRGB(76, 206, 134),
			if beast.Level >= Beasts.MAX_BEAST_LEVEL
				then "MAX LEVEL 100"
				else string.format(
					"Fullness: %d / %d -> Lv.%d",
					beast.Fullness,
					fullNext,
					beast.Level + 1
				)
		)

		UIHelpers.ClearChildren(slotRow)
		for slot = 1, 4 do
			local m = beast.Moves[slot]
			local col = Instance.new("Frame")
			col.Size = UDim2.new(0.25, -5, 1, 0)
			col.BackgroundTransparency = 1
			col.Parent = slotRow

			local labelText = if m
				then string.format(
					"Slot %d: %s [%s]",
					slot,
					Moves[m.MoveId].Name,
					m.OverrideElement or Moves[m.MoveId].Element
				)
				else string.format("Slot %d (Empty)", slot)

			local slotBtn = UIHelpers.MakeButton({
				Name = "Slot_" .. slot,
				Text = labelText,
				Size = UDim2.new(1, 0, 0, 34),
				Color = if selectedMoveSlot == slot
					then Color3.fromRGB(64, 152, 240)
					else Color3.fromRGB(44, 52, 70),
				TextSize = 11,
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
					Color = if m.Locked
						then Color3.fromRGB(214, 146, 42)
						else Color3.fromRGB(54, 62, 78),
					TextSize = 10,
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
					Size = UDim2.fromOffset(156, 114),
					Color = Color3.fromRGB(
						math.floor(rc[1] * 0.40),
						math.floor(rc[2] * 0.40),
						math.floor(rc[3] * 0.40)
					),
					TextSize = 11,
					Parent = foodScroll,
				})
				UIHelpers.MakeStroke(cardBtn, Color3.fromRGB(rc[1], rc[2], rc[3]), 1.5)

				-- Spammable feeding! Fires animation immediately & calls server!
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
			emptyLbl.TextColor3 = Color3.fromRGB(185, 198, 220)
			emptyLbl.Font = Enum.Font.GothamMedium
			emptyLbl.TextSize = 14
			emptyLbl.Text = "Your Food Bag is empty! Click 'Roll Food' to roll more dishes."
			emptyLbl.Parent = foodScroll
		end
	end

	function controller.OpenForBeast(beastUid: string, data: PlayerProfile?)
		activeBeastUid = beastUid
		panel.Visible = true
		focusCameraOnBeast(beastUid)
		controller.Refresh(data)
	end

	function controller.SetVisible(visible: boolean)
		panel.Visible = visible
		if not visible then
			activeBeastUid = nil
			restoreCamera()
		end
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	return controller
end

return ClickFeedModal
