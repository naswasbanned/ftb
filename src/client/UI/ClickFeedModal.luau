--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

function ClickFeedModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local activeBeastUid: string? = nil
	local selectedMoveSlot = 2

	local panel = Instance.new("Frame")
	panel.Name = "ClickFeedPanel"
	panel.Size = UDim2.fromOffset(590, 480)
	panel.Position = UDim2.new(0.5, -295, 0.5, -240)
	panel.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	panel.Visible = false
	panel.Parent = screen
	UIHelpers.MakeCorner(panel, 14)
	UIHelpers.MakeStroke(panel, Color3.fromRGB(76, 206, 134), 2)

	local feedTitle = Instance.new("TextLabel")
	feedTitle.Size = UDim2.new(1, -60, 0, 30)
	feedTitle.Position = UDim2.fromOffset(14, 10)
	feedTitle.BackgroundTransparency = 1
	feedTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	feedTitle.Font = Enum.Font.GothamBold
	feedTitle.TextSize = 18
	feedTitle.TextXAlignment = Enum.TextXAlignment.Left
	feedTitle.Text = "Feed Beast"
	feedTitle.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseFeed",
		Text = "X",
		Size = UDim2.fromOffset(32, 30),
		Position = UDim2.new(1, -44, 0, 10),
		Color = Color3.fromRGB(165, 56, 56),
		Parent = panel,
	})
	closeBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
		activeBeastUid = nil
	end)

	local feedStatsLabel = Instance.new("TextLabel")
	feedStatsLabel.Size = UDim2.new(1, -28, 0, 20)
	feedStatsLabel.Position = UDim2.fromOffset(14, 42)
	feedStatsLabel.BackgroundTransparency = 1
	feedStatsLabel.TextColor3 = Color3.fromRGB(215, 228, 248)
	feedStatsLabel.Font = Enum.Font.GothamMedium
	feedStatsLabel.TextSize = 13
	feedStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
	feedStatsLabel.Parent = panel

	local dietLabel = Instance.new("TextLabel")
	dietLabel.Size = UDim2.new(1, -28, 0, 18)
	dietLabel.Position = UDim2.fromOffset(14, 62)
	dietLabel.BackgroundTransparency = 1
	dietLabel.TextColor3 = Color3.fromRGB(255, 220, 126)
	dietLabel.Font = Enum.Font.GothamMedium
	dietLabel.TextSize = 12
	dietLabel.TextXAlignment = Enum.TextXAlignment.Left
	dietLabel.Parent = panel

	local feedXPContainer = Instance.new("Frame")
	feedXPContainer.Size = UDim2.new(1, -28, 0, 20)
	feedXPContainer.Position = UDim2.fromOffset(14, 84)
	feedXPContainer.BackgroundTransparency = 1
	feedXPContainer.Parent = panel

	local slotHint = Instance.new("TextLabel")
	slotHint.Size = UDim2.new(1, -28, 0, 18)
	slotHint.Position = UDim2.fromOffset(14, 110)
	slotHint.BackgroundTransparency = 1
	slotHint.TextColor3 = Color3.fromRGB(185, 200, 225)
	slotHint.Font = Enum.Font.GothamMedium
	slotHint.TextSize = 12
	slotHint.TextXAlignment = Enum.TextXAlignment.Left
	slotHint.Text =
		"Target Move Slot (pick a slot for move-changing food, or Lock a move to protect it):"
	slotHint.Parent = panel

	local slotRow = Instance.new("Frame")
	slotRow.Size = UDim2.new(1, -28, 0, 86)
	slotRow.Position = UDim2.fromOffset(14, 132)
	slotRow.BackgroundTransparency = 1
	slotRow.Parent = panel

	local slotLayout = Instance.new("UIListLayout")
	slotLayout.FillDirection = Enum.FillDirection.Horizontal
	slotLayout.Padding = UDim.new(0, 6)
	slotLayout.Parent = slotRow

	local foodScroll = Instance.new("ScrollingFrame")
	foodScroll.Size = UDim2.new(1, -28, 0, 240)
	foodScroll.Position = UDim2.fromOffset(14, 228)
	foodScroll.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	foodScroll.BorderSizePixel = 0
	foodScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	foodScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	foodScroll.Parent = panel
	UIHelpers.MakeCorner(foodScroll, 8)

	local foodLayout = Instance.new("UIListLayout")
	foodLayout.Padding = UDim.new(0, 6)
	foodLayout.Parent = foodScroll

	local controller = {}

	function controller.Refresh(data: PlayerProfile?)
		if not data or not activeBeastUid then
			return
		end
		local beast = data.Beasts[activeBeastUid]
		if not beast then
			panel.Visible = false
			return
		end

		local species = Beasts.Species[beast.SpeciesId]
		local xpNext = Beasts.GetXPToNextLevel(beast.Level)
		feedTitle.Text = string.format(
			"Feeding: %s [%s] — Lv.%d",
			beast.Nickname or species.Name,
			species.Element,
			beast.Level
		)
		feedStatsLabel.Text = string.format(
			"HP:%d  ATK:%d  DEF:%d  SPD:%d  CRIT:%d%%   |   Belly: %d/%d",
			beast.Stats.HP,
			beast.Stats.ATK,
			beast.Stats.DEF,
			beast.Stats.SPD,
			beast.Stats.CRIT,
			beast.Fullness,
			beast.MaxFullness
		)

		local dietParts: { string } = {}
		for _, elem in Elements.List do
			local val = beast.DietAffinity[elem] or 0
			if val > 0 then
				table.insert(dietParts, string.format("%s:%d", elem, val))
			end
		end
		local mutText = if #beast.Mutations > 0 then table.concat(beast.Mutations, ", ") else "None"
		dietLabel.Text = string.format(
			"Diet: %s  |  Mutations: %s",
			if #dietParts > 0 then table.concat(dietParts, " ") else "Balanced",
			mutText
		)

		UIHelpers.ClearChildren(feedXPContainer)
		UIHelpers.MakeProgressBar(
			feedXPContainer,
			UDim2.fromScale(1, 1),
			UDim2.fromOffset(0, 0),
			beast.XP / math.max(1, xpNext),
			Color3.fromRGB(76, 206, 134),
			string.format("Level %d Progress: %d / %d XP", beast.Level, beast.XP, xpNext)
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
					"Slot %d: %s\n[%s | T%d]",
					slot,
					Moves[m.MoveId].Name,
					m.OverrideElement or Moves[m.MoveId].Element,
					m.Tier
				)
				else string.format("Slot %d\n(Empty)", slot)

			local slotBtn = UIHelpers.MakeButton({
				Name = "Slot_" .. slot,
				Text = labelText,
				Size = UDim2.new(1, 0, 0, 58),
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
					Size = UDim2.new(1, 0, 0, 22),
					Position = UDim2.fromOffset(0, 62),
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
				local rowBtn = UIHelpers.MakeButton({
					Name = "FeedFood_" .. foodId,
					Text = string.format(
						"[%s] %s x%d (+%d XP) — %s",
						food.Rarity,
						food.Name,
						count,
						food.XPGain,
						food.Description
					),
					Size = UDim2.new(1, -12, 0, 44),
					Color = Color3.fromRGB(
						math.floor(rc[1] * 0.42),
						math.floor(rc[2] * 0.42),
						math.floor(rc[3] * 0.42)
					),
					TextSize = 12,
					Parent = foodScroll,
				})
				rowBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.FeedBeast)
						:InvokeServer(beast.Uid, foodId, selectedMoveSlot)
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end
		end

		if not anyFood then
			local emptyLbl = Instance.new("TextLabel")
			emptyLbl.Size = UDim2.new(1, -12, 0, 40)
			emptyLbl.BackgroundTransparency = 1
			emptyLbl.TextColor3 = Color3.fromRGB(180, 190, 210)
			emptyLbl.Font = Enum.Font.GothamMedium
			emptyLbl.TextSize = 13
			emptyLbl.Text = "No food in your bag! Open 'Roll Food' to get more."
			emptyLbl.Parent = foodScroll
		end
	end

	function controller.OpenForBeast(beastUid: string, data: PlayerProfile?)
		activeBeastUid = beastUid
		panel.Visible = true
		controller.Refresh(data)
	end

	function controller.SetVisible(visible: boolean)
		panel.Visible = visible
		if not visible then
			activeBeastUid = nil
		end
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	return controller
end

return ClickFeedModal
