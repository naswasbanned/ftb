--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local FoodRollModal = {}

function FoodRollModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local rolling = false

	local panel = UIHelpers.MakePanel({
		Name = "FoodRollModal",
		Size = UDim2.fromScale(0.56, 0.78),
		Position = UDim2.fromScale(0.5, 0.5),
		AccentColor = UIHelpers.Theme.Amber,
		MinSize = Vector2.new(440, 400),
		MaxSize = Vector2.new(540, 470),
		Parent = screen,
	})

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -68, 0, 30)
	title.Position = UDim2.fromOffset(18, 12)
	title.BackgroundTransparency = 1
	title.TextColor3 = UIHelpers.Theme.TextMain
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 20
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "MYSTERY FOOD DISPENSER"
	title.Parent = panel

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.new(1, -68, 0, 16)
	subtitle.Position = UDim2.fromOffset(18, 40)
	subtitle.BackgroundTransparency = 1
	subtitle.TextColor3 = UIHelpers.Theme.TextMuted
	subtitle.Font = Enum.Font.GothamMedium
	subtitle.TextSize = 11
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Text = "Common-Rare: Stats  |  Epic-Leg: Moves  |  Mythic-Secret: Ultimates"
	subtitle.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseRoll",
		Text = "X",
		Size = UDim2.fromOffset(34, 34),
		Position = UDim2.new(1, -46, 0, 12),
		Color = UIHelpers.Theme.Crimson,
		TextSize = 15,
		Parent = panel,
	})

	-- Hero Reveal Stage with Spin Animation!
	local revealCard = Instance.new("Frame")
	revealCard.Size = UDim2.new(1, -36, 0, 136)
	revealCard.Position = UDim2.fromOffset(18, 64)
	revealCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	revealCard.BorderSizePixel = 0
	revealCard.Parent = panel
	UIHelpers.MakeCorner(revealCard, 14)
	UIHelpers.MakeGradient(revealCard, Color3.fromRGB(24, 30, 48), Color3.fromRGB(13, 17, 28), 90)
	local revealStroke = UIHelpers.MakeStroke(revealCard, UIHelpers.Theme.BorderSubtle, 2.2)

	local revealScale = Instance.new("UIScale")
	revealScale.Scale = 1
	revealScale.Parent = revealCard

	-- Rarity Pill Badge
	local rarityPill = Instance.new("TextLabel")
	rarityPill.Size = UDim2.fromOffset(160, 24)
	rarityPill.AnchorPoint = Vector2.new(0.5, 0)
	rarityPill.Position = UDim2.new(0.5, 0, 0, 12)
	rarityPill.BackgroundColor3 = Color3.fromRGB(40, 48, 70)
	rarityPill.TextColor3 = UIHelpers.Theme.TextMuted
	rarityPill.Font = Enum.Font.GothamBlack
	rarityPill.TextSize = 11
	rarityPill.Text = "READY TO ROLL"
	rarityPill.Parent = revealCard
	UIHelpers.MakeCorner(rarityPill, 12)

	local revealName = Instance.new("TextLabel")
	revealName.Size = UDim2.new(1, -24, 0, 36)
	revealName.Position = UDim2.fromOffset(12, 42)
	revealName.BackgroundTransparency = 1
	revealName.TextColor3 = Color3.fromRGB(255, 255, 255)
	revealName.Font = Enum.Font.GothamBlack
	revealName.TextSize = 24
	revealName.Text = "Mystery Dish"
	revealName.Parent = revealCard

	local revealDesc = Instance.new("TextLabel")
	revealDesc.Size = UDim2.new(1, -28, 0, 44)
	revealDesc.Position = UDim2.fromOffset(14, 82)
	revealDesc.BackgroundTransparency = 1
	revealDesc.TextColor3 = UIHelpers.Theme.TextMuted
	revealDesc.Font = Enum.Font.GothamMedium
	revealDesc.TextSize = 12
	revealDesc.TextWrapped = true
	revealDesc.Text =
		"Spin the dispenser to roll wild stat boosters, rare moves, and fun cosmetic dishes!"
	revealDesc.Parent = revealCard

	-- 3 Pity Progress Bars (Rare 10 / Epic 50 / Mythic 500)
	local pityBox = Instance.new("Frame")
	pityBox.Size = UDim2.new(1, -36, 0, 50)
	pityBox.Position = UDim2.fromOffset(18, 210)
	pityBox.BackgroundTransparency = 1
	pityBox.Parent = panel

	-- Big Tactile Roll Action Button
	local rollActionBtn = UIHelpers.MakeButton({
		Name = "DoRollBtn",
		Text = "SPIN DISPENSER",
		Size = UDim2.new(1, -36, 0, 50),
		Position = UDim2.fromOffset(18, 266),
		Color = UIHelpers.Theme.Emerald,
		TextSize = 17,
		CornerRadius = 12,
		Parent = panel,
	})

	-- Transparent Odds Strip
	local oddsFrame = Instance.new("Frame")
	oddsFrame.Size = UDim2.new(1, -36, 1, -340)
	oddsFrame.Position = UDim2.fromOffset(18, 326)
	oddsFrame.BackgroundColor3 = UIHelpers.Theme.BgDeep
	oddsFrame.BorderSizePixel = 0
	oddsFrame.Parent = panel
	UIHelpers.MakeCorner(oddsFrame, 10)
	UIHelpers.MakeStroke(oddsFrame, UIHelpers.Theme.BorderSubtle, 1, 0.45)

	local oddsHeader = Instance.new("TextLabel")
	oddsHeader.Size = UDim2.new(1, -16, 0, 20)
	oddsHeader.Position = UDim2.fromOffset(10, 6)
	oddsHeader.BackgroundTransparency = 1
	oddsHeader.TextColor3 = UIHelpers.Theme.TextMuted
	oddsHeader.Font = Enum.Font.GothamBold
	oddsHeader.TextSize = 11
	oddsHeader.TextXAlignment = Enum.TextXAlignment.Left
	oddsHeader.Text = "TRANSPARENT ODDS  (Guaranteed Rare @10  •  Epic @50  •  Mythic @500)"
	oddsHeader.Parent = oddsFrame

	local oddsGrid = Instance.new("Frame")
	oddsGrid.Size = UDim2.new(1, -16, 1, -30)
	oddsGrid.Position = UDim2.fromOffset(8, 26)
	oddsGrid.BackgroundTransparency = 1
	oddsGrid.Parent = oddsFrame

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(116, 36)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.Parent = oddsGrid

	for _, entry in Foods.RarityWeights do
		local rc = Foods.RarityColors[entry.Rarity] or { 180, 180, 180 }
		local pill = Instance.new("TextLabel")
		pill.BackgroundColor3 = Color3.fromRGB(
			math.floor(rc[1] * 0.24),
			math.floor(rc[2] * 0.24),
			math.floor(rc[3] * 0.24)
		)
		pill.TextColor3 = Color3.fromRGB(rc[1], rc[2], rc[3])
		pill.Font = Enum.Font.GothamBold
		pill.TextSize = 11
		pill.Text = string.format("%s\n%.2f%%", entry.Rarity, entry.Weight)
		pill.Parent = oddsGrid
		UIHelpers.MakeCorner(pill, 7)
		UIHelpers.MakeStroke(pill, Color3.fromRGB(rc[1], rc[2], rc[3]), 1, 0.55)
	end

	local controller = {}

	function controller.Refresh(data: PlayerProfile?)
		if not data then
			return
		end
		UIHelpers.ClearChildren(pityBox)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 20),
			UDim2.fromOffset(0, 0),
			data.PityCounters.Rare / 10,
			UIHelpers.Theme.Sky,
			string.format("Rare: %d / 10", data.PityCounters.Rare)
		)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 20),
			UDim2.fromScale(0.34, 0),
			data.PityCounters.Epic / 50,
			UIHelpers.Theme.Violet,
			string.format("Epic: %d / 50", data.PityCounters.Epic)
		)
		UIHelpers.MakeProgressBar(
			pityBox,
			UDim2.new(0.32, 0, 0, 20),
			UDim2.fromScale(0.68, 0),
			(data.PityCounters.Mythic or 0) / 500,
			Color3.fromRGB(255, 74, 126),
			string.format("Mythic: %d / 500", data.PityCounters.Mythic or 0)
		)

		local infoLbl = Instance.new("TextLabel")
		infoLbl.Size = UDim2.new(1, 0, 0, 18)
		infoLbl.Position = UDim2.fromOffset(0, 26)
		infoLbl.BackgroundTransparency = 1
		infoLbl.TextColor3 = UIHelpers.Theme.TextMuted
		infoLbl.Font = Enum.Font.GothamMedium
		infoLbl.TextSize = 12
		infoLbl.Text = string.format(
			"Free Rolls: %d / 10 (+1 every 30s)   •   Balance: %d Coins",
			data.FreeRolls.Count,
			data.Coins
		)
		infoLbl.Parent = pityBox

		if not rolling then
			if data.FreeRolls.Count > 0 then
				rollActionBtn.Text =
					string.format("ROLL FOOD — FREE (%d Left)", data.FreeRolls.Count)
			else
				rollActionBtn.Text = "ROLL FOOD — 25 Coins"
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

	closeBtn.MouseButton1Click:Connect(function()
		controller.SetVisible(false)
	end)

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
				-- Crisp 0.45s slot-spin suspense reel before slam-reveal!
				task.spawn(function()
					for step = 1, 6 do
						local randId = Foods.OrderedIds[math.random(1, #Foods.OrderedIds)]
						local fake = Foods.Catalog[randId]
						local frc = Foods.RarityColors[fake.Rarity] or { 200, 200, 200 }
						local fcol = Color3.fromRGB(frc[1], frc[2], frc[3])
						revealStroke.Color = fcol
						rarityPill.Text = string.upper(fake.Rarity)
						rarityPill.TextColor3 = fcol
						revealName.Text = fake.Name
						revealDesc.Text = "..."
						task.wait(0.045 + step * 0.012)
					end

					-- Slam-reveal the real rolled food!
					local rc = Foods.RarityColors[finalFood.Rarity] or { 255, 255, 255 }
					local col = Color3.fromRGB(rc[1], rc[2], rc[3])
					revealStroke.Color = col
					rarityPill.BackgroundColor3 = Color3.fromRGB(
						math.floor(rc[1] * 0.30),
						math.floor(rc[2] * 0.30),
						math.floor(rc[3] * 0.30)
					)
					rarityPill.TextColor3 = col
					rarityPill.Text = string.upper(finalFood.Rarity) .. " FOOD"
					revealName.Text = finalFood.Name
					revealDesc.Text = string.format(
						"+%d Fullness  •  %s",
						finalFood.FullnessGain,
						finalFood.Description
					)

					revealScale.Scale = 1.09
					TweenService:Create(
						revealScale,
						TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ Scale = 1 }
					):Play()

					showToast(string.format("Rolled [%s] %s!", finalFood.Rarity, finalFood.Name))
					rolling = false
				end)
				return
			end
		elseif res and res.Error then
			showToast(res.Error)
		end
		rolling = false
	end)

	return controller
end

return FoodRollModal
