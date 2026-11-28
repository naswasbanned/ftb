--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local FoodRollModal = {}

function FoodRollModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local panel = Instance.new("Frame")
	panel.Name = "FoodRollModal"
	panel.Size = UDim2.fromOffset(520, 440)
	panel.Position = UDim2.new(0.5, -260, 0.5, -220)
	panel.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	panel.Visible = false
	panel.Parent = screen
	UIHelpers.MakeCorner(panel, 14)
	UIHelpers.MakeStroke(panel, Color3.fromRGB(240, 148, 42), 2)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -60, 0, 32)
	title.Position = UDim2.fromOffset(16, 10)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "RNG Food Dispenser"
	title.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseRoll",
		Text = "X",
		Size = UDim2.fromOffset(32, 30),
		Position = UDim2.new(1, -44, 0, 10),
		Color = Color3.fromRGB(165, 56, 56),
		Parent = panel,
	})
	closeBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)

	local revealCard = Instance.new("Frame")
	revealCard.Size = UDim2.new(1, -32, 0, 118)
	revealCard.Position = UDim2.fromOffset(16, 48)
	revealCard.BackgroundColor3 = Color3.fromRGB(15, 19, 28)
	revealCard.Parent = panel
	UIHelpers.MakeCorner(revealCard, 10)
	local revealStroke = UIHelpers.MakeStroke(revealCard, Color3.fromRGB(80, 92, 118), 2)

	local revealRarity = Instance.new("TextLabel")
	revealRarity.Size = UDim2.new(1, -16, 0, 20)
	revealRarity.Position = UDim2.fromOffset(8, 8)
	revealRarity.BackgroundTransparency = 1
	revealRarity.TextColor3 = Color3.fromRGB(190, 204, 228)
	revealRarity.Font = Enum.Font.GothamBold
	revealRarity.TextSize = 13
	revealRarity.Text = "READY TO ROLL"
	revealRarity.Parent = revealCard

	local revealName = Instance.new("TextLabel")
	revealName.Size = UDim2.new(1, -16, 0, 32)
	revealName.Position = UDim2.fromOffset(8, 30)
	revealName.BackgroundTransparency = 1
	revealName.TextColor3 = Color3.fromRGB(255, 255, 255)
	revealName.Font = Enum.Font.GothamBlack
	revealName.TextSize = 22
	revealName.Text = "Mystery Dish"
	revealName.Parent = revealCard

	local revealDesc = Instance.new("TextLabel")
	revealDesc.Size = UDim2.new(1, -24, 0, 44)
	revealDesc.Position = UDim2.fromOffset(12, 66)
	revealDesc.BackgroundTransparency = 1
	revealDesc.TextColor3 = Color3.fromRGB(210, 222, 240)
	revealDesc.Font = Enum.Font.GothamMedium
	revealDesc.TextSize = 12
	revealDesc.TextWrapped = true
	revealDesc.Text = "Common-Rare: Stats | Epic-Leg: Moves | Mythic-Secret: Ultimates!"
	revealDesc.Parent = revealCard

	-- 3 Pity Bars Container (Rare 10 / Epic 50 / Mythic 500)
	local pityBox = Instance.new("Frame")
	pityBox.Size = UDim2.new(1, -32, 0, 62)
	pityBox.Position = UDim2.fromOffset(16, 174)
	pityBox.BackgroundTransparency = 1
	pityBox.Parent = panel

	local rollActionBtn = UIHelpers.MakeButton({
		Name = "DoRollBtn",
		Text = "ROLL FOOD (Free Roll)",
		Size = UDim2.new(1, -32, 0, 46),
		Position = UDim2.fromOffset(16, 244),
		Color = Color3.fromRGB(235, 134, 38),
		TextSize = 16,
		Parent = panel,
	})

	local oddsFrame = Instance.new("Frame")
	oddsFrame.Size = UDim2.new(1, -32, 0, 126)
	oddsFrame.Position = UDim2.fromOffset(16, 300)
	oddsFrame.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	oddsFrame.Parent = panel
	UIHelpers.MakeCorner(oddsFrame, 8)

	local oddsHeader = Instance.new("TextLabel")
	oddsHeader.Size = UDim2.new(1, -16, 0, 20)
	oddsHeader.Position = UDim2.fromOffset(8, 6)
	oddsHeader.BackgroundTransparency = 1
	oddsHeader.TextColor3 = Color3.fromRGB(190, 204, 228)
	oddsHeader.Font = Enum.Font.GothamBold
	oddsHeader.TextSize = 11
	oddsHeader.TextXAlignment = Enum.TextXAlignment.Left
	oddsHeader.Text = "Drop Odds (Guaranteed Rare+ @10, Epic+ @50, Mythic+ @500):"
	oddsHeader.Parent = oddsFrame

	local oddsGrid = Instance.new("Frame")
	oddsGrid.Size = UDim2.new(1, -16, 0, 92)
	oddsGrid.Position = UDim2.fromOffset(8, 28)
	oddsGrid.BackgroundTransparency = 1
	oddsGrid.Parent = oddsFrame

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(112, 36)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.Parent = oddsGrid

	for _, entry in Foods.RarityWeights do
		local rc = Foods.RarityColors[entry.Rarity] or { 180, 180, 180 }
		local pill = Instance.new("TextLabel")
		pill.BackgroundColor3 = Color3.fromRGB(
			math.floor(rc[1] * 0.28),
			math.floor(rc[2] * 0.28),
			math.floor(rc[3] * 0.28)
		)
		pill.TextColor3 = Color3.fromRGB(rc[1], rc[2], rc[3])
		pill.Font = Enum.Font.GothamBold
		pill.TextSize = 11
		pill.Text = string.format("%s\n%.2f%%", entry.Rarity, entry.Weight)
		pill.Parent = oddsGrid
		UIHelpers.MakeCorner(pill, 6)
	end

	local controller = {}

	function controller.Refresh(data: PlayerProfile?)
		if not data then
			return
		end
		UIHelpers.ClearChildren(pityBox)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 18),
			UDim2.fromOffset(0, 0),
			data.PityCounters.Rare / 10,
			Color3.fromRGB(76, 158, 255),
			string.format("Rare: %d/10", data.PityCounters.Rare)
		)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 18),
			UDim2.fromScale(0.34, 0),
			data.PityCounters.Epic / 50,
			Color3.fromRGB(180, 96, 255),
			string.format("Epic: %d/50", data.PityCounters.Epic)
		)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 18),
			UDim2.fromScale(0.68, 0),
			(data.PityCounters.Mythic or 0) / 500,
			Color3.fromRGB(255, 74, 126),
			string.format("Mythic: %d/500", data.PityCounters.Mythic or 0)
		)

		local infoLbl = Instance.new("TextLabel")
		infoLbl.Size = UDim2.new(1, 0, 0, 20)
		infoLbl.Position = UDim2.fromOffset(0, 26)
		infoLbl.BackgroundTransparency = 1
		infoLbl.TextColor3 = Color3.fromRGB(190, 206, 232)
		infoLbl.Font = Enum.Font.GothamMedium
		infoLbl.TextSize = 12
		infoLbl.Text = string.format(
			"Free Rolls: %d / 10 (1 every 30s)  |  Coins: %d",
			data.FreeRolls.Count,
			data.Coins
		)
		infoLbl.Parent = pityBox

		if data.FreeRolls.Count > 0 then
			rollActionBtn.Text = string.format("ROLL FOOD — FREE (%d left)", data.FreeRolls.Count)
			rollActionBtn.BackgroundColor3 = Color3.fromRGB(56, 178, 108)
		else
			rollActionBtn.Text = "ROLL FOOD — 25 Coins"
			rollActionBtn.BackgroundColor3 = Color3.fromRGB(235, 134, 38)
		end
	end

	function controller.SetVisible(visible: boolean)
		panel.Visible = visible
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	rollActionBtn.MouseButton1Click:Connect(function()
		local res = Remotes.GetFunction(Remotes.Functions.RequestRoll):InvokeServer()
		if res and res.Ok then
			local f = Foods.Catalog[res.FoodId]
			if f then
				local rc = Foods.RarityColors[f.Rarity] or { 255, 255, 255 }
				local col = Color3.fromRGB(rc[1], rc[2], rc[3])
				revealStroke.Color = col
				revealRarity.TextColor3 = col
				revealRarity.Text = string.upper(f.Rarity) .. " FOOD DISCOVERED!"
				revealName.Text = f.Name
				revealDesc.Text =
					string.format("+%d Fullness — %s", f.FullnessGain, f.Description)
				showToast(
					string.format(
						"Rolled [%s] %s! Click a penned beast to feed it.",
						f.Rarity,
						f.Name
					)
				)
			end
		elseif res and res.Error then
			showToast(res.Error)
		end
	end)

	return controller
end

return FoodRollModal
