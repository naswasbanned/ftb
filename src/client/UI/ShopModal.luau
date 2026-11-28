--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local ShopCatalog = require(Shared:WaitForChild("Data"):WaitForChild("ShopCatalog") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile
type ShopTabId = "Eggs" | "Treatments" | "Event"

local ShopModal = {}

local function formatPoolOdds(pool: { Types.EggPoolEntry }): string
	local total = 0
	for _, entry in pool do
		total += entry.Weight
	end
	local parts: { string } = {}
	for _, entry in pool do
		local sp = Beasts.Species[entry.SpeciesId]
		if sp then
			local pct = math.floor((entry.Weight / math.max(1, total)) * 100 + 0.5)
			local tag = if sp.IsSpecial then "★" else ""
			table.insert(parts, string.format("%s%s %d%%", tag, sp.Name, pct))
		end
	end
	return table.concat(parts, "  •  ")
end

function ShopModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local activeTab: ShopTabId = "Eggs"
	local cachedData: PlayerProfile? = nil
	local eventRolling = false
	local lastEventSpeciesId: string? = nil

	local panel = UIHelpers.MakePanel({
		Name = "ShopModalPanel",
		Size = UDim2.fromScale(0.68, 0.80),
		Position = UDim2.fromScale(0.5, 0.5),
		AccentColor = UIHelpers.Theme.Violet,
		MinSize = Vector2.new(520, 420),
		MaxSize = Vector2.new(680, 515),
		Parent = screen,
	})

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -180, 0, 30)
	header.Position = UDim2.fromOffset(18, 12)
	header.BackgroundTransparency = 1
	header.TextColor3 = UIHelpers.Theme.TextMain
	header.Font = Enum.Font.GothamBlack
	header.TextSize = 20
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = "SKY-ISLAND SHOP & EGGS"
	header.Parent = panel

	local balanceLbl = Instance.new("TextLabel")
	balanceLbl.Size = UDim2.fromOffset(170, 22)
	balanceLbl.Position = UDim2.new(1, -224, 0, 18)
	balanceLbl.BackgroundTransparency = 1
	balanceLbl.TextColor3 = UIHelpers.Theme.Gold
	balanceLbl.Font = Enum.Font.GothamBold
	balanceLbl.TextSize = 12
	balanceLbl.TextXAlignment = Enum.TextXAlignment.Right
	balanceLbl.Text = "0 Coins  •  0 Catalysts"
	balanceLbl.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseShop",
		Text = "X",
		Size = UDim2.fromOffset(34, 34),
		Position = UDim2.new(1, -46, 0, 12),
		Color = UIHelpers.Theme.Crimson,
		TextSize = 15,
		Parent = panel,
	})

	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.new(1, -36, 0, 16)
	subtitle.Position = UDim2.fromOffset(18, 42)
	subtitle.BackgroundTransparency = 1
	subtitle.TextColor3 = UIHelpers.Theme.TextMuted
	subtitle.Font = Enum.Font.GothamMedium
	subtitle.TextSize = 11
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.Text =
		"Hatch Biome Eggs on your Plot Nest  •  Boost your 3v3 squad  •  Roll Special Event Beasts"
	subtitle.Parent = panel

	local tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -36, 0, 38)
	tabRow.Position = UDim2.fromOffset(18, 64)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = panel

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.Parent = tabRow

	local bodyScroll = Instance.new("ScrollingFrame")
	bodyScroll.Size = UDim2.new(1, -36, 1, -124)
	bodyScroll.Position = UDim2.fromOffset(18, 110)
	bodyScroll.BackgroundColor3 = UIHelpers.Theme.BgDeep
	bodyScroll.BorderSizePixel = 0
	bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	bodyScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	bodyScroll.ScrollBarThickness = 5
	bodyScroll.Parent = panel
	UIHelpers.MakeCorner(bodyScroll, 10)
	UIHelpers.MakeStroke(bodyScroll, UIHelpers.Theme.BorderSubtle, 1, 0.45)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = bodyScroll

	local bodyLayout = Instance.new("UIListLayout")
	bodyLayout.Padding = UDim.new(0, 10)
	bodyLayout.Parent = bodyScroll

	local tabButtons: { [string]: TextButton } = {}
	local controller = {}

	-- Live Egg Timer refs for 1-second refresh without rebuilding the entire scroll list
	local activeEggCountdownLbl: TextLabel? = nil
	local activeEggReadyAt: number? = nil
	local activeEggName: string = ""
	local activeEggWasReady = false

	local function makeCard(height: number, accent: Color3): Frame
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -4, 0, height)
		card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		card.BorderSizePixel = 0
		card.Parent = bodyScroll
		UIHelpers.MakeCorner(card, 11)
		UIHelpers.MakeGradient(card, Color3.fromRGB(30, 38, 58), Color3.fromRGB(20, 25, 40), 90)
		UIHelpers.MakeStroke(card, accent, 1.4, 0.4)

		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(0, 5, 1, -14)
		stripe.Position = UDim2.fromOffset(6, 7)
		stripe.BackgroundColor3 = accent
		stripe.BorderSizePixel = 0
		stripe.Parent = card
		UIHelpers.MakeCorner(stripe, 3)

		return card
	end

	function controller.Refresh(data: PlayerProfile?)
		cachedData = data or cachedData
		local profile = cachedData
		if not profile then
			return
		end

		balanceLbl.Text = string.format(
			"%d Coins  •  %d Catalysts",
			profile.Coins,
			profile.EvolutionCatalysts or 0
		)

		for id, btn in tabButtons do
			local stroke = btn:FindFirstChildOfClass("UIStroke")
			local active = (activeTab == id)
			local col = if active then UIHelpers.Theme.Violet else Color3.fromRGB(46, 54, 76)
			btn.BackgroundColor3 = col
			btn:SetAttribute("BaseColor", col)
			if stroke then
				stroke.Color = if active
					then UIHelpers.Lighten(col, 0.28)
					else Color3.fromRGB(72, 84, 114)
			end
		end

		activeEggCountdownLbl = nil
		activeEggReadyAt = nil
		activeEggWasReady = false
		UIHelpers.ClearChildren(bodyScroll)

		if activeTab == "Eggs" then
			-- Incubator Nest Status Card
			local activeEgg = profile.ActiveEgg
			local eggDef = if activeEgg then ShopCatalog.Eggs[activeEgg.EggId] else nil
			local remaining = if activeEgg then activeEgg.ReadyAtTimestamp - os.time() else 0
			local isReady = activeEgg ~= nil and remaining <= 0

			local nestCard = makeCard(
				76,
				if isReady
					then UIHelpers.Theme.Emerald
					elseif activeEgg then UIHelpers.Theme.Gold
					else UIHelpers.Theme.Sky
			)

			local nestTitle = Instance.new("TextLabel")
			nestTitle.Size = UDim2.new(1, -172, 0, 24)
			nestTitle.Position = UDim2.fromOffset(18, 10)
			nestTitle.BackgroundTransparency = 1
			nestTitle.TextColor3 = if isReady
				then UIHelpers.Theme.Emerald
				else UIHelpers.Theme.TextMain
			nestTitle.Font = Enum.Font.GothamBlack
			nestTitle.TextSize = 15
			nestTitle.TextXAlignment = Enum.TextXAlignment.Left
			nestTitle.Text = if eggDef
				then "PLOT EGG NEST: " .. eggDef.Name
				else "PLOT EGG NEST: Empty"
			nestTitle.Parent = nestCard

			local nestSub = Instance.new("TextLabel")
			nestSub.Size = UDim2.new(1, -172, 0, 32)
			nestSub.Position = UDim2.fromOffset(18, 36)
			nestSub.BackgroundTransparency = 1
			nestSub.TextColor3 = UIHelpers.Theme.TextMuted
			nestSub.Font = Enum.Font.GothamBold
			nestSub.TextSize = 12
			nestSub.TextWrapped = true
			nestSub.TextXAlignment = Enum.TextXAlignment.Left
			if eggDef and activeEgg then
				if isReady then
					nestSub.TextColor3 = UIHelpers.Theme.Emerald
					nestSub.Text =
						"Your egg is glowing and ready! Hatch it now or click it on your Plot!"
				else
					nestSub.Text = string.format(
						"Incubating on your Plot Egg Hatching Nest — Ready in %ds...",
						remaining
					)
				end
				activeEggCountdownLbl = nestSub
				activeEggReadyAt = activeEgg.ReadyAtTimestamp
				activeEggName = eggDef.Name
				activeEggWasReady = isReady
			else
				nestSub.Text = "Buy a Biome Egg below to incubate a new Beast in 3D on your Plot!"
			end
			nestSub.Parent = nestCard

			if activeEgg then
				local hatchBtn = UIHelpers.MakeButton({
					Name = "HatchNowBtn",
					Text = if isReady
						then "HATCH EGG NOW!"
						else string.format("Wait %ds", remaining),
					Size = UDim2.fromOffset(144, 44),
					Position = UDim2.new(1, -156, 0.5, -22),
					Color = if isReady then UIHelpers.Theme.Emerald else Color3.fromRGB(52, 60, 82),
					TextSize = 13,
					CornerRadius = 10,
					Parent = nestCard,
				})
				hatchBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.HatchEgg):InvokeServer()
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end

			-- Biome Egg Catalog Cards
			for _, eggId in ShopCatalog.EggOrder do
				local def = ShopCatalog.Eggs[eggId]
				if not def then
					continue
				end
				local col = Color3.fromRGB(def.Color[1], def.Color[2], def.Color[3])
				local card = makeCard(92, col)

				local nameLbl = Instance.new("TextLabel")
				nameLbl.Size = UDim2.new(1, -162, 0, 24)
				nameLbl.Position = UDim2.fromOffset(18, 8)
				nameLbl.BackgroundTransparency = 1
				nameLbl.TextColor3 = UIHelpers.Theme.TextMain
				nameLbl.Font = Enum.Font.GothamBlack
				nameLbl.TextSize = 15
				nameLbl.TextXAlignment = Enum.TextXAlignment.Left
				nameLbl.Text = string.format("%s  (%ds Hatch)", def.Name, def.HatchSeconds)
				nameLbl.Parent = card

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.new(1, -162, 0, 18)
				descLbl.Position = UDim2.fromOffset(18, 33)
				descLbl.BackgroundTransparency = 1
				descLbl.TextColor3 = UIHelpers.Theme.Gold
				descLbl.Font = Enum.Font.GothamBold
				descLbl.TextSize = 11
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				descLbl.Text = def.Description
				descLbl.Parent = card

				local oddsLbl = Instance.new("TextLabel")
				oddsLbl.Size = UDim2.new(1, -162, 0, 32)
				oddsLbl.Position = UDim2.fromOffset(18, 53)
				oddsLbl.BackgroundTransparency = 1
				oddsLbl.TextColor3 = UIHelpers.Theme.TextMuted
				oddsLbl.Font = Enum.Font.GothamMedium
				oddsLbl.TextSize = 11
				oddsLbl.TextWrapped = true
				oddsLbl.TextXAlignment = Enum.TextXAlignment.Left
				oddsLbl.Text = "Odds: " .. formatPoolOdds(def.Pool)
				oddsLbl.Parent = card

				local canBuy = (profile.ActiveEgg == nil) and (profile.Coins >= def.CostCoins)
				local buyBtn = UIHelpers.MakeButton({
					Name = "BuyEgg_" .. def.Id,
					Text = if profile.ActiveEgg ~= nil
						then "Nest Busy"
						else string.format("Buy\n%d Coins", def.CostCoins),
					Size = UDim2.fromOffset(118, 48),
					Position = UDim2.new(1, -130, 0.5, -24),
					Color = if canBuy then UIHelpers.Theme.Emerald else Color3.fromRGB(54, 62, 82),
					TextSize = 12,
					CornerRadius = 10,
					Parent = card,
				})
				buyBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.BuyEgg):InvokeServer(def.Id)
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end
		elseif activeTab == "Treatments" then
			local activeList = profile.ActiveTreatments or {}
			local totals = ShopCatalog.ComputeTreatmentTotals(activeList)

			local sumCard = makeCard(
				62,
				if #activeList > 0 then UIHelpers.Theme.Emerald else UIHelpers.Theme.Amber
			)
			local sumTitle = Instance.new("TextLabel")
			sumTitle.Size = UDim2.new(1, -28, 0, 22)
			sumTitle.Position = UDim2.fromOffset(18, 8)
			sumTitle.BackgroundTransparency = 1
			sumTitle.TextColor3 = if #activeList > 0
				then UIHelpers.Theme.Emerald
				else UIHelpers.Theme.Gold
			sumTitle.Font = Enum.Font.GothamBlack
			sumTitle.TextSize = 14
			sumTitle.TextXAlignment = Enum.TextXAlignment.Left
			sumTitle.Text = if #activeList > 0
				then string.format(
					"ACTIVE SQUAD BOOSTS:  +%d HP  •  +%d ATK  •  +%d DEF  •  +%d SPD  •  +%d%% CRIT",
					totals.HP,
					totals.ATK,
					totals.DEF,
					totals.SPD,
					totals.CRIT
				)
				else "NO PRE-BATTLE TREATMENTS ACTIVE"
			sumTitle.Parent = sumCard

			local sumSub = Instance.new("TextLabel")
			sumSub.Size = UDim2.new(1, -28, 0, 22)
			sumSub.Position = UDim2.fromOffset(18, 32)
			sumSub.BackgroundTransparency = 1
			sumSub.TextColor3 = UIHelpers.Theme.TextMuted
			sumSub.Font = Enum.Font.GothamMedium
			sumSub.TextSize = 11
			sumSub.TextXAlignment = Enum.TextXAlignment.Left
			sumSub.Text =
				"Treatments buff every Beast in your 3v3 squad and automatically run out after 3 battles."
			sumSub.Parent = sumCard

			local activeMap: { [string]: number } = {}
			for _, entry in activeList do
				activeMap[entry.TreatmentId] = entry.BattlesLeft
			end

			for _, treatId in ShopCatalog.TreatmentOrder do
				local def = ShopCatalog.Treatments[treatId]
				if not def then
					continue
				end
				local left = activeMap[def.Id]
				local card =
					makeCard(74, if left then UIHelpers.Theme.Emerald else UIHelpers.Theme.Amber)

				local titleLbl = Instance.new("TextLabel")
				titleLbl.Size = UDim2.new(1, -156, 0, 24)
				titleLbl.Position = UDim2.fromOffset(18, 10)
				titleLbl.BackgroundTransparency = 1
				titleLbl.TextColor3 = UIHelpers.Theme.TextMain
				titleLbl.Font = Enum.Font.GothamBlack
				titleLbl.TextSize = 15
				titleLbl.TextXAlignment = Enum.TextXAlignment.Left
				titleLbl.Text = if left
					then string.format("%s   [ACTIVE: %d battles left]", def.Name, left)
					else string.format("%s   (%d Battles)", def.Name, def.BattlesDuration)
				titleLbl.Parent = card

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.new(1, -156, 0, 30)
				descLbl.Position = UDim2.fromOffset(18, 36)
				descLbl.BackgroundTransparency = 1
				descLbl.TextColor3 = UIHelpers.Theme.TextMuted
				descLbl.Font = Enum.Font.GothamMedium
				descLbl.TextSize = 12
				descLbl.TextWrapped = true
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				descLbl.Text = def.Description
				descLbl.Parent = card

				local canAfford = profile.Coins >= def.CostCoins
				local buyBtn = UIHelpers.MakeButton({
					Name = "BuyTreat_" .. def.Id,
					Text = string.format(
						"%s\n%d Coins",
						if left then "Refresh" else "Apply",
						def.CostCoins
					),
					Size = UDim2.fromOffset(124, 44),
					Position = UDim2.new(1, -136, 0.5, -22),
					Color = if canAfford then UIHelpers.Theme.Amber else Color3.fromRGB(54, 62, 82),
					TextSize = 12,
					CornerRadius = 10,
					Parent = card,
				})
				buyBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.BuyTreatment)
						:InvokeServer(def.Id)
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end
		elseif activeTab == "Event" then
			-- Hero Reveal Card
			local revealCard = Instance.new("Frame")
			revealCard.Size = UDim2.new(1, -4, 0, 122)
			revealCard.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			revealCard.BorderSizePixel = 0
			revealCard.Parent = bodyScroll
			UIHelpers.MakeCorner(revealCard, 13)
			UIHelpers.MakeGradient(
				revealCard,
				Color3.fromRGB(36, 24, 60),
				Color3.fromRGB(16, 14, 30),
				90
			)

			local revealColor = UIHelpers.Theme.Violet
			local badgeText = "EVENT & META BEAST SHRINE"
			local mainText = "Summon a Rare or ★ Special Beast!"
			local subText =
				"Contains all 5 ★ Special Beasts (Ember Drake, Glacier Stag, Volt Phoenix, Venom Hydra, Void Leviathan)."

			if lastEventSpeciesId then
				local sp = Beasts.Species[lastEventSpeciesId]
				if sp then
					local ec = Elements.Colors[sp.Element] or sp.Color
					revealColor = if sp.IsSpecial
						then UIHelpers.Theme.Gold
						else Color3.fromRGB(ec[1], ec[2], ec[3])
					badgeText = if sp.IsSpecial
						then "★ SPECIAL BEAST SUMMONED! ★"
						else string.upper(sp.Element) .. " BEAST SUMMONED!"
					mainText = sp.Name
					subText = string.format(
						"[%s]  •  Base HP %d  •  ATK %d  •  DEF %d  •  SPD %d",
						sp.Element,
						sp.BaseStats.HP,
						sp.BaseStats.ATK,
						sp.BaseStats.DEF,
						sp.BaseStats.SPD
					)
				end
			end

			UIHelpers.MakeStroke(revealCard, revealColor, 2.2)

			local revealScale = Instance.new("UIScale")
			revealScale.Scale = 1
			revealScale.Parent = revealCard

			local pill = Instance.new("TextLabel")
			pill.Size = UDim2.fromOffset(230, 22)
			pill.AnchorPoint = Vector2.new(0.5, 0)
			pill.Position = UDim2.new(0.5, 0, 0, 12)
			pill.BackgroundColor3 = Color3.fromRGB(48, 36, 78)
			pill.TextColor3 = revealColor
			pill.Font = Enum.Font.GothamBlack
			pill.TextSize = 11
			pill.Text = badgeText
			pill.Parent = revealCard
			UIHelpers.MakeCorner(pill, 11)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -24, 0, 36)
			nameLbl.Position = UDim2.fromOffset(12, 40)
			nameLbl.BackgroundTransparency = 1
			nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
			nameLbl.Font = Enum.Font.GothamBlack
			nameLbl.TextSize = 22
			nameLbl.Text = mainText
			nameLbl.Parent = revealCard

			local subLbl = Instance.new("TextLabel")
			subLbl.Size = UDim2.new(1, -28, 0, 36)
			subLbl.Position = UDim2.fromOffset(14, 78)
			subLbl.BackgroundTransparency = 1
			subLbl.TextColor3 = UIHelpers.Theme.TextMuted
			subLbl.Font = Enum.Font.GothamMedium
			subLbl.TextSize = 12
			subLbl.TextWrapped = true
			subLbl.Text = subText
			subLbl.Parent = revealCard

			-- Special Beast Pity Progress Bar
			local pity = profile.EventBeastPity or 0
			local pityLimit = ShopCatalog.EVENT_BEAST_PITY_LIMIT
			UIHelpers.MakeProgressBar(
				bodyScroll,
				UDim2.new(1, -4, 0, 24),
				UDim2.fromOffset(0, 0),
				pity / math.max(1, pityLimit),
				UIHelpers.Theme.Violet,
				string.format("★ Guaranteed Special Beast Pity: %d / %d", pity, pityLimit)
			)

			-- Roll Event Beast Button
			local canAfford = profile.Coins >= ShopCatalog.EVENT_BEAST_ROLL_COST
			local rollBtn = UIHelpers.MakeButton({
				Name = "RollEventBeastBtn",
				Text = if eventRolling
					then "SUMMONING..."
					else string.format(
						"SUMMON EVENT BEAST — %d Coins",
						ShopCatalog.EVENT_BEAST_ROLL_COST
					),
				Size = UDim2.new(1, -4, 0, 48),
				Color = if canAfford then UIHelpers.Theme.Violet else Color3.fromRGB(58, 62, 82),
				TextSize = 16,
				CornerRadius = 12,
				Parent = bodyScroll,
			})

			rollBtn.MouseButton1Click:Connect(function()
				if eventRolling then
					return
				end
				eventRolling = true
				rollBtn.Text = "SUMMONING..."

				local res = Remotes.GetFunction(Remotes.Functions.RollEventBeast):InvokeServer()
				eventRolling = false
				if res and res.Ok and res.SpeciesId then
					lastEventSpeciesId = res.SpeciesId
					showToast(res.Message or "Event Beast summoned!")
					controller.Refresh(nil)
					-- Subtle slam feedback on fresh reveal card
					local first = bodyScroll:FindFirstChildOfClass("Frame")
					if first then
						local sc = first:FindFirstChildOfClass("UIScale")
						if sc then
							sc.Scale = 1.07
							TweenService
								:Create(
									sc,
									TweenInfo.new(
										0.28,
										Enum.EasingStyle.Back,
										Enum.EasingDirection.Out
									),
									{ Scale = 1 }
								)
								:Play()
						end
					end
				else
					rollBtn.Text = string.format(
						"SUMMON EVENT BEAST — %d Coins",
						ShopCatalog.EVENT_BEAST_ROLL_COST
					)
					if res and res.Message then
						showToast(res.Message)
					end
				end
			end)

			-- Transparent Pool Odds Card
			local oddsCard = makeCard(86, UIHelpers.Theme.Gold)
			local oddsTitle = Instance.new("TextLabel")
			oddsTitle.Size = UDim2.new(1, -28, 0, 20)
			oddsTitle.Position = UDim2.fromOffset(18, 8)
			oddsTitle.BackgroundTransparency = 1
			oddsTitle.TextColor3 = UIHelpers.Theme.Gold
			oddsTitle.Font = Enum.Font.GothamBlack
			oddsTitle.TextSize = 12
			oddsTitle.TextXAlignment = Enum.TextXAlignment.Left
			oddsTitle.Text =
				"TRANSPARENT EVENT DISPENSER ODDS  (40% Total ★ Special Chance • 100% at Pity 20)"
			oddsTitle.Parent = oddsCard

			local oddsBody = Instance.new("TextLabel")
			oddsBody.Size = UDim2.new(1, -28, 0, 50)
			oddsBody.Position = UDim2.fromOffset(18, 30)
			oddsBody.BackgroundTransparency = 1
			oddsBody.TextColor3 = UIHelpers.Theme.TextMuted
			oddsBody.Font = Enum.Font.GothamMedium
			oddsBody.TextSize = 11
			oddsBody.TextWrapped = true
			oddsBody.TextXAlignment = Enum.TextXAlignment.Left
			oddsBody.Text = formatPoolOdds(ShopCatalog.EventBeastPool)
			oddsBody.Parent = oddsCard
		end
	end

	-- Live 1-second tick for incubating egg countdown while Shop is open on the Eggs tab!
	task.spawn(function()
		while true do
			task.wait(1)
			if
				panel.Visible
				and activeTab == "Eggs"
				and activeEggReadyAt
				and activeEggCountdownLbl
			then
				local left = activeEggReadyAt - os.time()
				if left <= 0 and not activeEggWasReady then
					-- Flip UI cleanly to the green HATCH EGG NOW! button
					controller.Refresh(nil)
				elseif left > 0 and activeEggCountdownLbl.Parent then
					activeEggCountdownLbl.Text = string.format(
						"Incubating %s on your Plot Nest — Ready in %ds...",
						activeEggName,
						left
					)
				end
			end
		end
	end)

	local tabDefs: { { Id: ShopTabId, Label: string } } = {
		{ Id = "Eggs", Label = "Eggs & Nest" },
		{ Id = "Treatments", Label = "Treatments" },
		{ Id = "Event", Label = "Event Beasts" },
	}
	for idx, td in tabDefs do
		local tBtn = UIHelpers.MakeButton({
			Name = "ShopTab_" .. td.Id,
			Text = td.Label,
			Size = UDim2.new(1 / 3, -6, 1, 0),
			Color = Color3.fromRGB(46, 54, 76),
			TextSize = 13,
			CornerRadius = 9,
			Parent = tabRow,
		})
		tBtn.LayoutOrder = idx
		tabButtons[td.Id] = tBtn
		tBtn.MouseButton1Click:Connect(function()
			activeTab = td.Id
			controller.Refresh(nil)
		end)
	end

	function controller.SetVisible(visible: boolean)
		if visible then
			UIHelpers.AnimateOpen(panel)
		else
			UIHelpers.AnimateClose(panel)
		end
	end

	function controller.OpenTab(tabId: ShopTabId, data: PlayerProfile?)
		activeTab = tabId
		controller.SetVisible(true)
		controller.Refresh(data)
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	closeBtn.MouseButton1Click:Connect(function()
		controller.SetVisible(false)
	end)

	return controller
end

return ShopModal
