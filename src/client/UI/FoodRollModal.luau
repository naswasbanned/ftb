--!strict
-- Cartoon Medieval Mystery Food Dispenser Modal (per design.md §2.1 & §5)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Motion = require(Shared:WaitForChild("Motion") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local FoodRollModal = {}

function FoodRollModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local rolling = false

	local panel = UIHelpers.MakePanel({
		Name = "FoodRollModal",
		Size = UDim2.fromScale(0.58, 0.78),
		Position = UDim2.fromScale(0.5, 0.5),
		MinSize = Vector2.new(480, 420),
		MaxSize = Vector2.new(580, 495),
		Title = "FOOD DISPENSER",
		Parent = screen,
	})

	local controller = {}

	UIHelpers.MakeCloseButton(panel, function()
		controller.SetVisible(false)
	end)

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.new(1, -44, 0, 20)
	subtitle.Position = UDim2.fromOffset(22, 30)
	subtitle.BackgroundTransparency = 1
	subtitle.TextColor3 = Theme.Color.TextDark
	subtitle.Font = Theme.Font.Body
	subtitle.TextSize = 13
	subtitle.Text = "Common-Rare: Stats  •  Epic-Leg: Moves  •  Mythic-Secret: Ultimates"
	subtitle.ZIndex = 3
	subtitle.Parent = panel

	-- Hero Wooden Reveal Stage with Spin Animation!
	local revealCard = Instance.new("Frame")
	revealCard.Size = UDim2.new(1, -44, 0, 134)
	revealCard.Position = UDim2.fromOffset(22, 56)
	revealCard.BackgroundColor3 = Theme.Color.WoodDark
	revealCard.BorderSizePixel = 0
	revealCard.ZIndex = 3
	revealCard.Parent = panel
	UIHelpers.MakeCorner(revealCard, 13)
	UIHelpers.MakeGradient(revealCard, Theme.Color.WoodDark, Theme.Color.BgDeep, 90)
	local revealStroke = UIHelpers.MakeStroke(revealCard, Theme.Color.Outline, 2.8)

	local revealScale = Instance.new("UIScale")
	revealScale.Scale = 1
	revealScale.Parent = revealCard

	local rarityPill = Instance.new("TextLabel")
	rarityPill.Size = UDim2.fromOffset(175, 24)
	rarityPill.AnchorPoint = Vector2.new(0.5, 0)
	rarityPill.Position = UDim2.new(0.5, 0, 0, 12)
	rarityPill.BackgroundColor3 = Theme.Color.Ribbon
	rarityPill.TextColor3 = Theme.Color.Cream
	rarityPill.Font = Theme.Font.Body
	rarityPill.TextSize = 12
	rarityPill.Text = "READY TO ROLL"
	rarityPill.ZIndex = 4
	rarityPill.Parent = revealCard
	UIHelpers.MakeCorner(rarityPill, 11)
	UIHelpers.MakeStroke(rarityPill, Theme.Color.Outline, 2)
	UIHelpers.OutlineText(rarityPill, 1.4)

	local revealName = Instance.new("TextLabel")
	revealName.Size = UDim2.new(1, -24, 0, 38)
	revealName.Position = UDim2.fromOffset(12, 40)
	revealName.BackgroundTransparency = 1
	revealName.TextSize = 26
	revealName.Text = "Mystery Dish"
	revealName.ZIndex = 4
	revealName.Parent = revealCard
	UIHelpers.ApplyGoldTitle(revealName)

	local revealDesc = Instance.new("TextLabel")
	revealDesc.Size = UDim2.new(1, -28, 0, 44)
	revealDesc.Position = UDim2.fromOffset(14, 82)
	revealDesc.BackgroundTransparency = 1
	revealDesc.TextColor3 = Theme.Color.Cream
	revealDesc.Font = Theme.Font.Body
	revealDesc.TextSize = 13
	revealDesc.TextWrapped = true
	revealDesc.Text =
		"Spin the dispenser to roll stat boosters, elemental moves, and fun cosmetic dishes!"
	revealDesc.ZIndex = 4
	revealDesc.Parent = revealCard
	UIHelpers.OutlineText(revealDesc, 1.4)

	local pityBox = Instance.new("Frame")
	pityBox.Size = UDim2.new(1, -44, 0, 52)
	pityBox.Position = UDim2.fromOffset(22, 198)
	pityBox.BackgroundTransparency = 1
	pityBox.ZIndex = 3
	pityBox.Parent = panel

	local rollActionBtn = UIHelpers.MakeButton({
		Name = "DoRollBtn",
		Text = "SPIN DISPENSER!",
		Size = UDim2.new(1, -44, 0, 50),
		Position = UDim2.fromOffset(22, 256),
		Color = Theme.Color.Leaf,
		TextSize = 18,
		CornerRadius = 12,
		Parent = panel,
	})

	local oddsFrame = Instance.new("Frame")
	oddsFrame.Size = UDim2.new(1, -44, 1, -334)
	oddsFrame.Position = UDim2.fromOffset(22, 314)
	oddsFrame.BackgroundColor3 = Theme.Color.WoodPanelInset
	oddsFrame.BorderSizePixel = 0
	oddsFrame.ZIndex = 3
	oddsFrame.Parent = panel
	UIHelpers.MakeCorner(oddsFrame, 11)
	UIHelpers.MakeStroke(oddsFrame, Theme.Color.Outline, 2.2)

	local oddsHeader = Instance.new("TextLabel")
	oddsHeader.Size = UDim2.new(1, -18, 0, 20)
	oddsHeader.Position = UDim2.fromOffset(10, 6)
	oddsHeader.BackgroundTransparency = 1
	oddsHeader.TextColor3 = Theme.Color.Gold
	oddsHeader.Font = Theme.Font.Body
	oddsHeader.TextSize = 12
	oddsHeader.TextXAlignment = Enum.TextXAlignment.Left
	oddsHeader.Text = "TRANSPARENT ODDS  (Rare @10  •  Epic @50  •  Mythic @500)"
	oddsHeader.ZIndex = 4
	oddsHeader.Parent = oddsFrame
	UIHelpers.OutlineText(oddsHeader, 1.4)

	local oddsGrid = Instance.new("Frame")
	oddsGrid.Size = UDim2.new(1, -16, 1, -30)
	oddsGrid.Position = UDim2.fromOffset(8, 28)
	oddsGrid.BackgroundTransparency = 1
	oddsGrid.ZIndex = 4
	oddsGrid.Parent = oddsFrame

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(118, 38)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.Parent = oddsGrid

	for _, entry in Foods.RarityWeights do
		local rCol = Theme.Rarity[entry.Rarity] or Theme.Color.Cream
		local pill = Instance.new("TextLabel")
		pill.BackgroundColor3 = Theme.Color.WoodDark
		pill.TextColor3 = rCol
		pill.Font = Theme.Font.Body
		pill.TextSize = 12
		pill.Text = string.format("%s\n%.2f%%", entry.Rarity, entry.Weight)
		pill.ZIndex = 4
		pill.Parent = oddsGrid
		UIHelpers.MakeCorner(pill, 8)
		UIHelpers.MakeStroke(pill, rCol, 1.8)
		UIHelpers.OutlineText(pill, 1.4)
	end

	function controller.Refresh(data: PlayerProfile?)
		if not data then
			return
		end
		UIHelpers.ClearChildren(pityBox)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 22),
			UDim2.fromOffset(0, 0),
			data.PityCounters.Rare / 10,
			Theme.Rarity.Rare,
			string.format("Rare: %d / 10", data.PityCounters.Rare)
		)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 22),
			UDim2.fromScale(0.34, 0),
			data.PityCounters.Epic / 50,
			Theme.Rarity.Epic,
			string.format("Epic: %d / 50", data.PityCounters.Epic)
		)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 22),
			UDim2.fromScale(0.68, 0),
			(data.PityCounters.Mythic or 0) / 500,
			Theme.Rarity.Mythic,
			string.format("Mythic: %d / 500", data.PityCounters.Mythic or 0)
		)

		local infoLbl = Instance.new("TextLabel")
		infoLbl.Size = UDim2.new(1, 0, 0, 20)
		infoLbl.Position = UDim2.fromOffset(0, 28)
		infoLbl.BackgroundTransparency = 1
		infoLbl.TextColor3 = Theme.Color.TextDark
		infoLbl.Font = Theme.Font.Body
		infoLbl.TextSize = 13
		infoLbl.Text = string.format(
			"Free Rolls: %d / 10 (+1 every 30s)   •   Balance: %d Coins",
			data.FreeRolls.Count,
			data.Coins
		)
		infoLbl.ZIndex = 4
		infoLbl.Parent = pityBox

		if not rolling then
			if data.FreeRolls.Count > 0 then
				rollActionBtn.Text =
					string.format("ROLL FOOD — FREE (%d Left)", data.FreeRolls.Count)
				rollActionBtn.BackgroundColor3 = Theme.Color.Leaf
				rollActionBtn:SetAttribute("BaseColor", Theme.Color.Leaf)
			else
				rollActionBtn.Text = "ROLL FOOD — 25 Coins"
				rollActionBtn.BackgroundColor3 = Theme.Color.Gold
				rollActionBtn:SetAttribute("BaseColor", Theme.Color.Gold)
			end
		end
	end

	function controller.SetVisible(visible: boolean)
		if visible then
			UIHelpers.AnimateOpen(panel)
		else
			UIHelpers.AnimateClose(panel)
		end
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	rollActionBtn.MouseButton1Click:Connect(function()
		if rolling then
			return
		end
		rolling = true
		rollActionBtn.Text = "ROLLING..."

		local res = Remotes.GetFunction(Remotes.Functions.RequestRoll):InvokeServer()
		if res and res.Ok then
			local finalFood = Foods.Catalog[res.FoodId]
			if finalFood then
				task.spawn(function()
					for step = 1, 6 do
						local randId = Foods.OrderedIds[math.random(1, #Foods.OrderedIds)]
						local fake = Foods.Catalog[randId]
						local fcol = Theme.Rarity[fake.Rarity] or Theme.Color.Cream
						revealStroke.Color = fcol
						rarityPill.Text = string.upper(fake.Rarity)
						revealName.Text = fake.Name
						revealDesc.Text = "..."
						task.wait(0.045 + step * 0.012)
					end

					local col = Theme.Rarity[finalFood.Rarity] or Theme.Color.Gold
					revealStroke.Color = col
					rarityPill.BackgroundColor3 = col
					rarityPill.Text = string.upper(finalFood.Rarity) .. " FOOD"
					revealName.Text = finalFood.Name
					revealDesc.Text = finalFood.Description

					revealScale.Scale = 1.1
					Motion.Tween(revealScale, Motion.Preset.StarPop, { Scale = 1 })

					showToast(string.format("Rolled [%s] %s!", finalFood.Rarity, finalFood.Name))
					rolling = false
				end)
				return
			end
		elseif res and res.Error then
			Motion.ShakeHorizontal(rollActionBtn)
			showToast(res.Error)
		end
		rolling = false
	end)

	return controller
end

return FoodRollModal
