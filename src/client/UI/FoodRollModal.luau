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
	panel.Size = UDim2.fromOffset(500, 420)
	panel.Position = UDim2.new(0.5, -250, 0.5, -210)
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

	-- Reveal Card
	local revealCard = Instance.new("Frame")
	revealCard.Size = UDim2.new(1, -32, 0, 124)
	revealCard.Position = UDim2.fromOffset(16, 50)
	revealCard.BackgroundColor3 = Color3.fromRGB(15, 19, 28)
	revealCard.Parent = panel
	UIHelpers.MakeCorner(revealCard, 10)
	local revealStroke = UIHelpers.MakeStroke(revealCard, Color3.fromRGB(80, 92, 118), 2)

	local revealRarity = Instance.new("TextLabel")
	revealRarity.Size = UDim2.new(1, -16, 0, 22)
	revealRarity.Position = UDim2.fromOffset(8, 10)
	revealRarity.BackgroundTransparency = 1
	revealRarity.TextColor3 = Color3.fromRGB(190, 204, 228)
	revealRarity.Font = Enum.Font.GothamBold
	revealRarity.TextSize = 13
	revealRarity.Text = "READY TO ROLL"
	revealRarity.Parent = revealCard

	local revealName = Instance.new("TextLabel")
	revealName.Size = UDim2.new(1, -16, 0, 34)
	revealName.Position = UDim2.fromOffset(8, 34)
	revealName.BackgroundTransparency = 1
	revealName.TextColor3 = Color3.fromRGB(255, 255, 255)
	revealName.Font = Enum.Font.GothamBlack
	revealName.TextSize = 22
	revealName.Text = "Mystery Dish"
	revealName.Parent = revealCard

	local revealDesc = Instance.new("TextLabel")
	revealDesc.Size = UDim2.new(1, -24, 0, 44)
	revealDesc.Position = UDim2.fromOffset(12, 72)
	revealDesc.BackgroundTransparency = 1
	revealDesc.TextColor3 = Color3.fromRGB(210, 222, 240)
	revealDesc.Font = Enum.Font.GothamMedium
	revealDesc.TextSize = 13
	revealDesc.TextWrapped = true
	revealDesc.Text = "Roll wild foods to boost stats, teach new attacks, and mutate your beasts!"
	revealDesc.Parent = revealCard

	-- Pity Bars Container
	local pityBox = Instance.new("Frame")
	pityBox.Size = UDim2.new(1, -32, 0, 44)
	pityBox.Position = UDim2.fromOffset(16, 184)
	pityBox.BackgroundTransparency = 1
	pityBox.Parent = panel

	-- Roll Action Button
	local rollActionBtn = UIHelpers.MakeButton({
		Name = "DoRollBtn",
		Text = "ROLL FOOD (Free Roll)",
		Size = UDim2.new(1, -32, 0, 48),
		Position = UDim2.fromOffset(16, 238),
		Color = Color3.fromRGB(235, 134, 38),
		TextSize = 16,
		Parent = panel,
	})

	-- Transparent Odds Table
	local oddsFrame = Instance.new("Frame")
	oddsFrame.Size = UDim2.new(1, -32, 0, 112)
	oddsFrame.Position = UDim2.fromOffset(16, 296)
	oddsFrame.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	oddsFrame.Parent = panel
	UIHelpers.MakeCorner(oddsFrame, 8)

	local oddsHeader = Instance.new("TextLabel")
	oddsHeader.Size = UDim2.new(1, -16, 0, 20)
	oddsHeader.Position = UDim2.fromOffset(8, 6)
	oddsHeader.BackgroundTransparency = 1
	oddsHeader.TextColor3 = Color3.fromRGB(190, 204, 228)
	oddsHeader.Font = Enum.Font.GothamBold
	oddsHeader.TextSize = 12
	oddsHeader.TextXAlignment = Enum.TextXAlignment.Left
	oddsHeader.Text = "Drop Odds (Guaranteed Rare+ every 10 rolls, Epic+ every 50):"
	oddsHeader.Parent = oddsFrame

	local oddsGrid = Instance.new("Frame")
	oddsGrid.Size = UDim2.new(1, -16, 0, 80)
	oddsGrid.Position = UDim2.fromOffset(8, 28)
	oddsGrid.BackgroundTransparency = 1
	oddsGrid.Parent = oddsFrame

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(108, 34)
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
			UDim2.new(0.49, 0, 0, 18),
			UDim2.fromOffset(0, 0),
			data.PityCounters.Rare / 10,
			Color3.fromRGB(76, 158, 255),
			string.format("Rare+ Pity: %d / 10", data.PityCounters.Rare)
		)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.49, 0, 0, 18),
			UDim2.fromScale(0.51, 0),
			data.PityCounters.Epic / 50,
			Color3.fromRGB(180, 96, 255),
			string.format("Epic+ Pity: %d / 50", data.PityCounters.Epic)
		)

		local infoLbl = Instance.new("TextLabel")
		infoLbl.Size = UDim2.new(1, 0, 0, 18)
		infoLbl.Position = UDim2.fromOffset(0, 22)
		infoLbl.BackgroundTransparency = 1
		infoLbl.TextColor3 = Color3.fromRGB(190, 206, 232)
		infoLbl.Font = Enum.Font.GothamMedium
		infoLbl.TextSize = 12
		infoLbl.Text = string.format(
			"Free Rolls: %d / 10 (regens 1 every 30s)  |  Coins: %d",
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
				revealDesc.Text = string.format("+%d XP — %s", f.XPGain, f.Description)
				showToast(
					string.format(
						"Rolled [%s] %s! Click a beast in your pen to feed it.",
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
