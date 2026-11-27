--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Moves = require(Shared:WaitForChild("Data"):WaitForChild("Moves") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local BookModal = {}

function BookModal.Create(screen: ScreenGui)
	local activeTab: "MyBeasts" | "FoodBag" | "Beastiary" | "Cookbook" = "MyBeasts"

	local panel = Instance.new("Frame")
	panel.Name = "BookPanel"
	panel.Size = UDim2.fromOffset(630, 460)
	panel.Position = UDim2.new(0.5, -315, 0.5, -230)
	panel.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	panel.Visible = false
	panel.Parent = screen
	UIHelpers.MakeCorner(panel, 14)
	UIHelpers.MakeStroke(panel, Color3.fromRGB(76, 158, 255), 2)

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -60, 0, 30)
	header.Position = UDim2.fromOffset(14, 10)
	header.BackgroundTransparency = 1
	header.TextColor3 = Color3.fromRGB(255, 255, 255)
	header.Font = Enum.Font.GothamBold
	header.TextSize = 18
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = "Progression Book & Inventory"
	header.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseBook",
		Text = "X",
		Size = UDim2.fromOffset(32, 30),
		Position = UDim2.new(1, -44, 0, 10),
		Color = Color3.fromRGB(165, 56, 56),
		Parent = panel,
	})
	closeBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)

	local tip = Instance.new("TextLabel")
	tip.Size = UDim2.new(1, -28, 0, 18)
	tip.Position = UDim2.fromOffset(14, 42)
	tip.BackgroundTransparency = 1
	tip.TextColor3 = Color3.fromRGB(255, 224, 124)
	tip.Font = Enum.Font.GothamMedium
	tip.TextSize = 12
	tip.TextXAlignment = Enum.TextXAlignment.Left
	tip.Text = "Tip: Click any beast directly inside your pens on your plot to feed it!"
	tip.Parent = panel

	local tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -28, 0, 36)
	tabRow.Position = UDim2.fromOffset(14, 66)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = panel

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabRow

	local progressContainer = Instance.new("Frame")
	progressContainer.Size = UDim2.new(1, -28, 0, 18)
	progressContainer.Position = UDim2.fromOffset(14, 108)
	progressContainer.BackgroundTransparency = 1
	progressContainer.Parent = panel

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -28, 0, 316)
	scroll.Position = UDim2.fromOffset(14, 132)
	scroll.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	scroll.BorderSizePixel = 0
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = panel
	UIHelpers.MakeCorner(scroll, 8)

	local scrollLayout = Instance.new("UIListLayout")
	scrollLayout.Padding = UDim.new(0, 8)
	scrollLayout.Parent = scroll

	local tabButtons: { [string]: TextButton } = {}
	local cachedData: PlayerProfile? = nil
	local controller = {}

	function controller.Refresh(data: PlayerProfile?)
		cachedData = data or cachedData
		local profile = cachedData
		if not profile then
			return
		end

		for id, btn in tabButtons do
			btn.BackgroundColor3 = if activeTab == id
				then Color3.fromRGB(64, 152, 240)
				else Color3.fromRGB(44, 52, 68)
		end

		UIHelpers.ClearChildren(progressContainer)
		UIHelpers.ClearChildren(scroll)

		if activeTab == "MyBeasts" then
			local owned = UIHelpers.GetSortedOwnedBeasts(profile)
			UIHelpers.MakeProgressBar(
				progressContainer,
				UDim2.fromScale(1, 1),
				UDim2.fromOffset(0, 0),
				#owned / 30,
				Color3.fromRGB(64, 152, 240),
				string.format("Owned Beasts: %d / 30 Vault Capacity", #owned)
			)

			for _, beast in owned do
				local species = Beasts.Species[beast.SpeciesId]
				local xpNext = Beasts.GetXPToNextLevel(beast.Level)

				local card = Instance.new("Frame")
				card.Size = UDim2.new(1, -12, 0, 94)
				card.BackgroundColor3 = Color3.fromRGB(28, 34, 50)
				card.Parent = scroll
				UIHelpers.MakeCorner(card, 8)

				local moveNames: { string } = {}
				for _, m in beast.Moves do
					local def = Moves[m.MoveId]
					local el = m.OverrideElement or def.Element
					table.insert(moveNames, string.format("%s[%s T%d]", def.Name, el, m.Tier))
				end

				local title = Instance.new("TextLabel")
				title.Size = UDim2.new(1, -16, 0, 22)
				title.Position = UDim2.fromOffset(8, 6)
				title.BackgroundTransparency = 1
				title.TextColor3 = Color3.fromRGB(255, 255, 255)
				title.Font = Enum.Font.GothamBold
				title.TextSize = 14
				title.TextXAlignment = Enum.TextXAlignment.Left
				title.Text = string.format(
					"%s [%s] — Lv.%d  (Belly %d/%d)",
					beast.Nickname or species.Name,
					species.Element,
					beast.Level,
					beast.Fullness,
					beast.MaxFullness
				)
				title.Parent = card

				UIHelpers.MakeProgressBar(
					card,
					UDim2.new(1, -16, 0, 16),
					UDim2.fromOffset(8, 30),
					beast.XP / math.max(1, xpNext),
					Color3.fromRGB(76, 206, 134),
					string.format("XP: %d / %d", beast.XP, xpNext)
				)

				local detail = Instance.new("TextLabel")
				detail.Size = UDim2.new(1, -16, 0, 40)
				detail.Position = UDim2.fromOffset(8, 50)
				detail.BackgroundTransparency = 1
				detail.TextColor3 = Color3.fromRGB(198, 212, 236)
				detail.Font = Enum.Font.Gotham
				detail.TextSize = 12
				detail.TextWrapped = true
				detail.TextXAlignment = Enum.TextXAlignment.Left
				detail.Text = string.format(
					"HP:%d ATK:%d DEF:%d SPD:%d | Moves: %s",
					beast.Stats.HP,
					beast.Stats.ATK,
					beast.Stats.DEF,
					beast.Stats.SPD,
					table.concat(moveNames, ", ")
				)
				detail.Parent = card
			end
		elseif activeTab == "FoodBag" then
			local totalCount = 0
			for _, c in profile.FoodInventory do
				totalCount += c
			end
			UIHelpers.MakeProgressBar(
				progressContainer,
				UDim2.fromScale(1, 1),
				UDim2.fromOffset(0, 0),
				totalCount / 100,
				Color3.fromRGB(235, 148, 48),
				string.format("Food Bag Items: %d / 100", totalCount)
			)

			local any = false
			for _, foodId in Foods.OrderedIds do
				local count = profile.FoodInventory[foodId] or 0
				local food = Foods.Catalog[foodId]
				if food and count > 0 then
					any = true
					local rc = Foods.RarityColors[food.Rarity] or { 120, 120, 120 }
					local card = Instance.new("Frame")
					card.Size = UDim2.new(1, -12, 0, 48)
					card.BackgroundColor3 = Color3.fromRGB(
						math.floor(rc[1] * 0.35),
						math.floor(rc[2] * 0.35),
						math.floor(rc[3] * 0.35)
					)
					card.Parent = scroll
					UIHelpers.MakeCorner(card, 8)

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.new(1, -16, 1, 0)
					lbl.Position = UDim2.fromOffset(8, 0)
					lbl.BackgroundTransparency = 1
					lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = 13
					lbl.TextWrapped = true
					lbl.TextXAlignment = Enum.TextXAlignment.Left
					lbl.Text = string.format(
						"[%s] %s  x%d   —   %s",
						food.Rarity,
						food.Name,
						count,
						food.Description
					)
					lbl.Parent = card
				end
			end
			if not any then
				local empty = Instance.new("TextLabel")
				empty.Size = UDim2.new(1, -12, 0, 40)
				empty.BackgroundTransparency = 1
				empty.TextColor3 = Color3.fromRGB(185, 195, 215)
				empty.Font = Enum.Font.GothamMedium
				empty.TextSize = 13
				empty.Text = "Your Food Bag is empty. Use 'Roll Food' to collect more!"
				empty.Parent = scroll
			end
		elseif activeTab == "Beastiary" then
			local disc = 0
			for _ in profile.Beastiary do
				disc += 1
			end
			UIHelpers.MakeProgressBar(
				progressContainer,
				UDim2.fromScale(1, 1),
				UDim2.fromOffset(0, 0),
				disc / math.max(1, #Beasts.SpeciesOrder),
				Color3.fromRGB(76, 206, 134),
				string.format("Beastiary Discovered: %d / %d", disc, #Beasts.SpeciesOrder)
			)

			for _, speciesId in Beasts.SpeciesOrder do
				local species = Beasts.Species[speciesId]
				local discovered = profile.Beastiary[speciesId] == true

				local card = Instance.new("Frame")
				card.Size = UDim2.new(1, -12, 0, 56)
				card.BackgroundColor3 = if discovered
					then Color3.fromRGB(32, 40, 58)
					else Color3.fromRGB(22, 24, 32)
				card.Parent = scroll
				UIHelpers.MakeCorner(card, 8)

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -16, 1, 0)
				lbl.Position = UDim2.fromOffset(8, 0)
				lbl.BackgroundTransparency = 1
				lbl.TextColor3 = if discovered
					then Color3.fromRGB(255, 255, 255)
					else Color3.fromRGB(130, 138, 154)
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 13
				lbl.TextWrapped = true
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				if discovered then
					lbl.Text = string.format(
						"[DISCOVERED] %s (%s | Stage %d) — Base HP:%d ATK:%d DEF:%d SPD:%d",
						species.Name,
						species.Element,
						species.Stage,
						species.BaseStats.HP,
						species.BaseStats.ATK,
						species.BaseStats.DEF,
						species.BaseStats.SPD
					)
				else
					lbl.Text = string.format(
						"[LOCKED] ??? (%s | Stage %d) — Defeat or acquire this beast to discover!",
						species.Element,
						species.Stage
					)
				end
				lbl.Parent = card
			end
		elseif activeTab == "Cookbook" then
			local disc = 0
			for _ in profile.Cookbook do
				disc += 1
			end
			UIHelpers.MakeProgressBar(
				progressContainer,
				UDim2.fromScale(1, 1),
				UDim2.fromOffset(0, 0),
				disc / math.max(1, #Foods.OrderedIds),
				Color3.fromRGB(180, 96, 255),
				string.format("Cookbook Recipes Discovered: %d / %d", disc, #Foods.OrderedIds)
			)

			for _, foodId in Foods.OrderedIds do
				local food = Foods.Catalog[foodId]
				local discovered = profile.Cookbook[foodId] == true
				local rc = Foods.RarityColors[food.Rarity] or { 120, 120, 120 }

				local card = Instance.new("Frame")
				card.Size = UDim2.new(1, -12, 0, 50)
				card.BackgroundColor3 = if discovered
					then Color3.fromRGB(
						math.floor(rc[1] * 0.35),
						math.floor(rc[2] * 0.35),
						math.floor(rc[3] * 0.35)
					)
					else Color3.fromRGB(22, 24, 32)
				card.Parent = scroll
				UIHelpers.MakeCorner(card, 8)

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -16, 1, 0)
				lbl.Position = UDim2.fromOffset(8, 0)
				lbl.BackgroundTransparency = 1
				lbl.TextColor3 = if discovered
					then Color3.fromRGB(255, 255, 255)
					else Color3.fromRGB(130, 138, 154)
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 12
				lbl.TextWrapped = true
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				if discovered then
					lbl.Text = string.format(
						"[%s] %s (+%d XP) — %s",
						food.Rarity,
						food.Name,
						food.XPGain,
						food.Description
					)
				else
					lbl.Text = string.format(
						"[%s] ??? — Roll RNG Food to discover this recipe!",
						food.Rarity
					)
				end
				lbl.Parent = card
			end
		end
	end

	local tabDefs: { { Id: "MyBeasts" | "FoodBag" | "Beastiary" | "Cookbook", Label: string } } = {
		{ Id = "MyBeasts", Label = "My Beasts" },
		{ Id = "FoodBag", Label = "Food Bag" },
		{ Id = "Beastiary", Label = "Beastiary" },
		{ Id = "Cookbook", Label = "Cookbook" },
	}
	for _, td in tabDefs do
		local tBtn = UIHelpers.MakeButton({
			Name = "Tab_" .. td.Id,
			Text = td.Label,
			Size = UDim2.new(0.25, -5, 1, 0),
			Color = Color3.fromRGB(44, 52, 68),
			TextSize = 13,
			Parent = tabRow,
		})
		tabButtons[td.Id] = tBtn
		tBtn.MouseButton1Click:Connect(function()
			activeTab = td.Id
			controller.Refresh(nil)
		end)
	end

	function controller.SetVisible(visible: boolean)
		panel.Visible = visible
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	return controller
end

return BookModal
