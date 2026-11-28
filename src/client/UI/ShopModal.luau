--!strict
-- Cartoon Medieval Awning Shop Modal (per design.md §2.1 & §5.3–5.4)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Motion = require(Shared:WaitForChild("Motion") :: ModuleScript)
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
		Size = UDim2.fromScale(0.68, 0.74),
		Position = UDim2.fromScale(0.5, 0.48),
		MinSize = Vector2.new(540, 420),
		MaxSize = Vector2.new(700, 510),
		Title = "BEAST MARKET & EGGS",
		HasShopAwning = true,
		Parent = screen,
	})

	local controller = {}

	UIHelpers.MakeCloseButton(panel, function()
		controller.SetVisible(false)
	end)

	local balanceBar = Instance.new("TextLabel")
	balanceBar.Size = UDim2.new(1, -44, 0, 22)
	balanceBar.Position = UDim2.fromOffset(22, 46)
	balanceBar.BackgroundTransparency = 1
	balanceBar.TextColor3 = Theme.Color.TextDark
	balanceBar.Font = Theme.Font.Body
	balanceBar.TextSize = 14
	balanceBar.Text = "0 Coins  •  0 Catalysts  •  Hatch Biome Eggs & Buff Your 3v3 Squad!"
	balanceBar.ZIndex = 3
	balanceBar.Parent = panel

	local tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -44, 0, 38)
	tabRow.Position = UDim2.fromOffset(22, 72)
	tabRow.BackgroundTransparency = 1
	tabRow.ZIndex = 3
	tabRow.Parent = panel

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.Parent = tabRow

	local bodyScroll = Instance.new("ScrollingFrame")
	bodyScroll.Size = UDim2.new(1, -44, 1, -138)
	bodyScroll.Position = UDim2.fromOffset(22, 118)
	bodyScroll.BackgroundColor3 = Theme.Color.WoodPanelInset
	bodyScroll.BorderSizePixel = 0
	bodyScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	bodyScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	bodyScroll.ScrollBarThickness = 6
	bodyScroll.ScrollBarImageColor3 = Theme.Color.Gold
	bodyScroll.ZIndex = 3
	bodyScroll.Parent = panel
	UIHelpers.MakeCorner(bodyScroll, 11)
	UIHelpers.MakeStroke(bodyScroll, Theme.Color.Outline, 2.2)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = bodyScroll

	local bodyLayout = Instance.new("UIListLayout")
	bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
	bodyLayout.Padding = UDim.new(0, 10)
	bodyLayout.Parent = bodyScroll

	local tabButtons: { [string]: TextButton } = {}
	local activeEggCountdownLbl: TextLabel? = nil
	local activeEggReadyAt: number? = nil
	local activeEggName = ""
	local activeEggWasReady = false

	function controller.Refresh(data: PlayerProfile?)
		cachedData = data or cachedData
		local profile = cachedData
		if not profile then
			return
		end

		balanceBar.Text = string.format(
			"%d Coins   •   %d Catalysts   •   Hatch Biome Eggs & Buff Your 3v3 Squad!",
			profile.Coins,
			profile.EvolutionCatalysts or 0
		)

		for id, btn in tabButtons do
			local active = (activeTab == id)
			local col = if active then Theme.Color.Gold else Theme.Color.WoodDark
			btn.BackgroundColor3 = col
			btn:SetAttribute("BaseColor", col)
			btn.TextColor3 = if active then Theme.Color.TextDark else Theme.Color.Cream
			for _, child in btn:GetChildren() do
				if
					child:IsA("UIStroke")
					and child.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
				then
					child.Enabled = not active
				end
			end
		end

		activeEggCountdownLbl = nil
		activeEggReadyAt = nil
		activeEggWasReady = false
		UIHelpers.ClearChildren(bodyScroll)

		local order = 0
		local function nextOrder(): number
			order += 1
			return order
		end

		if activeTab == "Eggs" then
			local activeEgg = profile.ActiveEgg
			local eggDef = if activeEgg then ShopCatalog.Eggs[activeEgg.EggId] else nil
			local remaining = if activeEgg then activeEgg.ReadyAtTimestamp - os.time() else 0
			local isReady = activeEgg ~= nil and remaining <= 0

			local nestCard = UIHelpers.MakeWoodCard(
				bodyScroll,
				76,
				if isReady
					then Theme.Color.Success
					elseif activeEgg then Theme.Color.Gold
					else Theme.Color.Energy,
				false
			)
			nestCard.LayoutOrder = nextOrder()

			local nestTitle = Instance.new("TextLabel")
			nestTitle.Size = UDim2.new(1, -176, 0, 24)
			nestTitle.Position = UDim2.fromOffset(20, 10)
			nestTitle.BackgroundTransparency = 1
			nestTitle.TextColor3 = if isReady then Theme.Color.Success else Theme.Color.Gold
			nestTitle.Font = Theme.Font.Body
			nestTitle.TextSize = 16
			nestTitle.TextXAlignment = Enum.TextXAlignment.Left
			nestTitle.Text = if eggDef
				then "PLOT EGG NEST: " .. eggDef.Name
				else "PLOT EGG NEST: Empty"
			nestTitle.ZIndex = 4
			nestTitle.Parent = nestCard
			UIHelpers.OutlineText(nestTitle, 1.8)

			local nestSub = Instance.new("TextLabel")
			nestSub.Size = UDim2.new(1, -176, 0, 34)
			nestSub.Position = UDim2.fromOffset(20, 36)
			nestSub.BackgroundTransparency = 1
			nestSub.TextColor3 = Theme.Color.Cream
			nestSub.Font = Theme.Font.Body
			nestSub.TextSize = 13
			nestSub.TextWrapped = true
			nestSub.TextXAlignment = Enum.TextXAlignment.Left
			nestSub.ZIndex = 4
			if eggDef and activeEgg then
				if isReady then
					nestSub.TextColor3 = Theme.Color.Success
					nestSub.Text =
						"Your egg is glowing and ready! Hatch now or click it on your Plot!"
				else
					nestSub.Text =
						string.format("Incubating on your Plot Nest — Ready in %ds...", remaining)
				end
				activeEggCountdownLbl = nestSub
				activeEggReadyAt = activeEgg.ReadyAtTimestamp
				activeEggName = eggDef.Name
				activeEggWasReady = isReady
			else
				nestSub.Text = "Buy a Biome Egg below to incubate a new Beast in 3D on your Plot!"
			end
			nestSub.Parent = nestCard
			UIHelpers.OutlineText(nestSub, 1.4)

			if activeEgg then
				local hatchBtn = UIHelpers.MakeButton({
					Name = "HatchNowBtn",
					Text = if isReady then "HATCH NOW!" else string.format("Wait %ds", remaining),
					Size = UDim2.fromOffset(142, 44),
					Position = UDim2.new(1, -154, 0.5, -22),
					Color = if isReady then Theme.Color.Leaf else Theme.Color.MetalDark,
					TextSize = 14,
					Parent = nestCard,
				})
				hatchBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.HatchEgg):InvokeServer()
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end

			for _, eggId in ShopCatalog.EggOrder do
				local def = ShopCatalog.Eggs[eggId]
				if not def then
					continue
				end
				local col = Color3.fromRGB(def.Color[1], def.Color[2], def.Color[3])
				local card = UIHelpers.MakeWoodCard(bodyScroll, 96, col, true)
				card.LayoutOrder = nextOrder()

				local nameLbl = Instance.new("TextLabel")
				nameLbl.Size = UDim2.new(1, -166, 0, 24)
				nameLbl.Position = UDim2.fromOffset(22, 8)
				nameLbl.BackgroundTransparency = 1
				nameLbl.TextColor3 = Theme.Color.Cream
				nameLbl.Font = Theme.Font.Body
				nameLbl.TextSize = 16
				nameLbl.TextXAlignment = Enum.TextXAlignment.Left
				nameLbl.Text = string.format("%s  (%ds Hatch)", def.Name, def.HatchSeconds)
				nameLbl.ZIndex = 4
				nameLbl.Parent = card
				UIHelpers.OutlineText(nameLbl, 1.8)

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.new(1, -166, 0, 18)
				descLbl.Position = UDim2.fromOffset(22, 34)
				descLbl.BackgroundTransparency = 1
				descLbl.TextColor3 = Theme.Color.Gold
				descLbl.Font = Theme.Font.Body
				descLbl.TextSize = 12
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				descLbl.Text = def.Description
				descLbl.ZIndex = 4
				descLbl.Parent = card
				UIHelpers.OutlineText(descLbl, 1.4)

				local oddsLbl = Instance.new("TextLabel")
				oddsLbl.Size = UDim2.new(1, -166, 0, 34)
				oddsLbl.Position = UDim2.fromOffset(22, 54)
				oddsLbl.BackgroundTransparency = 1
				oddsLbl.TextColor3 = Theme.Color.WoodLight
				oddsLbl.Font = Theme.Font.Body
				oddsLbl.TextSize = 11
				oddsLbl.TextWrapped = true
				oddsLbl.TextXAlignment = Enum.TextXAlignment.Left
				oddsLbl.Text = "Odds: " .. formatPoolOdds(def.Pool)
				oddsLbl.ZIndex = 4
				oddsLbl.Parent = card

				local canBuy = (profile.ActiveEgg == nil) and (profile.Coins >= def.CostCoins)
				local buyBtn = UIHelpers.MakeButton({
					Name = "BuyEgg_" .. def.Id,
					Text = if profile.ActiveEgg ~= nil
						then "Nest Busy"
						else string.format("Buy\n%d Coins", def.CostCoins),
					Size = UDim2.fromOffset(122, 48),
					Position = UDim2.new(1, -134, 0.5, -24),
					Color = if canBuy then Theme.Color.Leaf else Theme.Color.MetalDark,
					TextSize = 13,
					Parent = card,
				})
				buyBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.BuyEgg):InvokeServer(def.Id)
					if res and not res.Ok then
						Motion.ShakeHorizontal(buyBtn)
					end
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end
		elseif activeTab == "Treatments" then
			local activeList = profile.ActiveTreatments or {}
			local totals = ShopCatalog.ComputeTreatmentTotals(activeList)

			local sumCard = UIHelpers.MakeWoodCard(
				bodyScroll,
				64,
				if #activeList > 0 then Theme.Color.Success else Theme.Color.Gold,
				false
			)
			sumCard.LayoutOrder = nextOrder()

			local sumTitle = Instance.new("TextLabel")
			sumTitle.Size = UDim2.new(1, -30, 0, 22)
			sumTitle.Position = UDim2.fromOffset(20, 8)
			sumTitle.BackgroundTransparency = 1
			sumTitle.TextColor3 = if #activeList > 0 then Theme.Color.Success else Theme.Color.Gold
			sumTitle.Font = Theme.Font.Body
			sumTitle.TextSize = 14
			sumTitle.TextXAlignment = Enum.TextXAlignment.Left
			sumTitle.Text = if #activeList > 0
				then string.format(
					"ACTIVE BOOSTS: +%d HP • +%d ATK • +%d DEF • +%d SPD • +%d%% CRIT",
					totals.HP,
					totals.ATK,
					totals.DEF,
					totals.SPD,
					totals.CRIT
				)
				else "NO PRE-BATTLE TREATMENTS ACTIVE"
			sumTitle.ZIndex = 4
			sumTitle.Parent = sumCard
			UIHelpers.OutlineText(sumTitle, 1.6)

			local sumSub = Instance.new("TextLabel")
			sumSub.Size = UDim2.new(1, -30, 0, 24)
			sumSub.Position = UDim2.fromOffset(20, 32)
			sumSub.BackgroundTransparency = 1
			sumSub.TextColor3 = Theme.Color.Cream
			sumSub.Font = Theme.Font.Body
			sumSub.TextSize = 12
			sumSub.TextXAlignment = Enum.TextXAlignment.Left
			sumSub.Text = "Treatments buff every Beast in your 3v3 squad and last for 3 battles."
			sumSub.ZIndex = 4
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
				local card = UIHelpers.MakeWoodCard(
					bodyScroll,
					76,
					if left then Theme.Color.Success else Theme.Color.Gold,
					true
				)
				card.LayoutOrder = nextOrder()

				local titleLbl = Instance.new("TextLabel")
				titleLbl.Size = UDim2.new(1, -162, 0, 24)
				titleLbl.Position = UDim2.fromOffset(22, 10)
				titleLbl.BackgroundTransparency = 1
				titleLbl.TextColor3 = Theme.Color.Cream
				titleLbl.Font = Theme.Font.Body
				titleLbl.TextSize = 16
				titleLbl.TextXAlignment = Enum.TextXAlignment.Left
				titleLbl.Text = if left
					then string.format("%s  [ACTIVE: %d left]", def.Name, left)
					else string.format("%s  (%d Battles)", def.Name, def.BattlesDuration)
				titleLbl.ZIndex = 4
				titleLbl.Parent = card
				UIHelpers.OutlineText(titleLbl, 1.8)

				local descLbl = Instance.new("TextLabel")
				descLbl.Size = UDim2.new(1, -162, 0, 30)
				descLbl.Position = UDim2.fromOffset(22, 38)
				descLbl.BackgroundTransparency = 1
				descLbl.TextColor3 = Theme.Color.WoodLight
				descLbl.Font = Theme.Font.Body
				descLbl.TextSize = 12
				descLbl.TextWrapped = true
				descLbl.TextXAlignment = Enum.TextXAlignment.Left
				descLbl.Text = def.Description
				descLbl.ZIndex = 4
				descLbl.Parent = card

				local canAfford = profile.Coins >= def.CostCoins
				local buyBtn = UIHelpers.MakeButton({
					Name = "BuyTreat_" .. def.Id,
					Text = string.format(
						"%s\n%d Coins",
						if left then "Refresh" else "Apply",
						def.CostCoins
					),
					Size = UDim2.fromOffset(124, 46),
					Position = UDim2.new(1, -136, 0.5, -23),
					Color = if canAfford then Theme.Color.Gold else Theme.Color.MetalDark,
					TextSize = 13,
					Parent = card,
				})
				buyBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.BuyTreatment)
						:InvokeServer(def.Id)
					if res and not res.Ok then
						Motion.ShakeHorizontal(buyBtn)
					end
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end
		elseif activeTab == "Event" then
			local revealCard = Instance.new("Frame")
			revealCard.LayoutOrder = nextOrder()
			revealCard.Size = UDim2.new(1, -4, 0, 120)
			revealCard.BackgroundColor3 = Theme.Color.WoodDark
			revealCard.BorderSizePixel = 0
			revealCard.ZIndex = 4
			revealCard.Parent = bodyScroll
			UIHelpers.MakeCorner(revealCard, 12)
			UIHelpers.MakeGradient(revealCard, Theme.Color.WoodDark, Theme.Color.BgDeep, 90)

			local revealColor = Theme.Rarity.Epic
			local badgeText = "EVENT & META BEAST SHRINE"
			local mainText = "Summon a Rare or ★ Special Beast!"
			local subText =
				"Contains all 5 ★ Special Beasts (Ember Drake, Glacier Stag, Volt Phoenix, Venom Hydra, Void Leviathan)."

			if lastEventSpeciesId then
				local sp = Beasts.Species[lastEventSpeciesId]
				if sp then
					local ec = Elements.Colors[sp.Element] or sp.Color
					revealColor = if sp.IsSpecial
						then Theme.Color.Gold
						else Color3.fromRGB(ec[1], ec[2], ec[3])
					badgeText = if sp.IsSpecial
						then "★ SPECIAL BEAST SUMMONED! ★"
						else string.upper(sp.Element) .. " BEAST SUMMONED!"
					mainText = sp.Name
					subText = string.format(
						"[%s]  •  HP %d  •  ATK %d  •  DEF %d  •  SPD %d",
						sp.Element,
						sp.BaseStats.HP,
						sp.BaseStats.ATK,
						sp.BaseStats.DEF,
						sp.BaseStats.SPD
					)
				end
			end

			UIHelpers.MakeStroke(revealCard, revealColor, 2.8)

			local revealScale = Instance.new("UIScale")
			revealScale.Scale = 1
			revealScale.Parent = revealCard

			local pill = Instance.new("TextLabel")
			pill.Size = UDim2.fromOffset(250, 24)
			pill.AnchorPoint = Vector2.new(0.5, 0)
			pill.Position = UDim2.new(0.5, 0, 0, 10)
			pill.BackgroundColor3 = Theme.Color.Ribbon
			pill.TextColor3 = Theme.Color.Cream
			pill.Font = Theme.Font.Body
			pill.TextSize = 12
			pill.Text = badgeText
			pill.ZIndex = 5
			pill.Parent = revealCard
			UIHelpers.MakeCorner(pill, 10)
			UIHelpers.MakeStroke(pill, Theme.Color.Outline, 2)
			UIHelpers.OutlineText(pill, 1.4)

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Size = UDim2.new(1, -24, 0, 36)
			nameLbl.Position = UDim2.fromOffset(12, 38)
			nameLbl.BackgroundTransparency = 1
			nameLbl.TextSize = 24
			nameLbl.Text = mainText
			nameLbl.ZIndex = 5
			nameLbl.Parent = revealCard
			UIHelpers.ApplyGoldTitle(nameLbl)

			local subLbl = Instance.new("TextLabel")
			subLbl.Size = UDim2.new(1, -28, 0, 36)
			subLbl.Position = UDim2.fromOffset(14, 78)
			subLbl.BackgroundTransparency = 1
			subLbl.TextColor3 = Theme.Color.Cream
			subLbl.Font = Theme.Font.Body
			subLbl.TextSize = 12
			subLbl.TextWrapped = true
			subLbl.Text = subText
			subLbl.ZIndex = 5
			subLbl.Parent = revealCard

			local pity = profile.EventBeastPity or 0
			local pityLimit = ShopCatalog.EVENT_BEAST_PITY_LIMIT
			local pityBar = UIHelpers.MakeProgressBar(
				bodyScroll,
				UDim2.new(1, -4, 0, 26),
				UDim2.fromOffset(0, 0),
				pity / math.max(1, pityLimit),
				Theme.Rarity.Epic,
				string.format("★ Guaranteed Special Beast Pity: %d / %d", pity, pityLimit)
			)
			pityBar.LayoutOrder = nextOrder()

			local canAfford = profile.Coins >= ShopCatalog.EVENT_BEAST_ROLL_COST
			local rollBtn = UIHelpers.MakeButton({
				Name = "RollEventBeastBtn",
				Text = if eventRolling
					then "SUMMONING..."
					else string.format(
						"SUMMON EVENT BEAST — %d Coins",
						ShopCatalog.EVENT_BEAST_ROLL_COST
					),
				Size = UDim2.new(1, -4, 0, 50),
				Color = if canAfford then Theme.Color.Gold else Theme.Color.MetalDark,
				TextSize = 17,
				Parent = bodyScroll,
			})
			rollBtn.LayoutOrder = nextOrder()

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
					local first = bodyScroll:FindFirstChildOfClass("Frame")
					if first then
						local sc = first:FindFirstChildOfClass("UIScale")
						if sc then
							sc.Scale = 1.08
							Motion.Tween(sc, Motion.Preset.StarPop, { Scale = 1 })
						end
					end
				else
					Motion.ShakeHorizontal(rollBtn)
					rollBtn.Text = string.format(
						"SUMMON EVENT BEAST — %d Coins",
						ShopCatalog.EVENT_BEAST_ROLL_COST
					)
					if res and res.Message then
						showToast(res.Message)
					end
				end
			end)

			local oddsCard = UIHelpers.MakeWoodCard(bodyScroll, 84, Theme.Color.Gold, false)
			oddsCard.LayoutOrder = nextOrder()

			local oddsTitle = Instance.new("TextLabel")
			oddsTitle.Size = UDim2.new(1, -28, 0, 20)
			oddsTitle.Position = UDim2.fromOffset(20, 8)
			oddsTitle.BackgroundTransparency = 1
			oddsTitle.TextColor3 = Theme.Color.Gold
			oddsTitle.Font = Theme.Font.Body
			oddsTitle.TextSize = 13
			oddsTitle.TextXAlignment = Enum.TextXAlignment.Left
			oddsTitle.Text = "TRANSPARENT ODDS (40% ★ Special Chance • 100% at Pity 20)"
			oddsTitle.ZIndex = 4
			oddsTitle.Parent = oddsCard
			UIHelpers.OutlineText(oddsTitle, 1.5)

			local oddsBody = Instance.new("TextLabel")
			oddsBody.Size = UDim2.new(1, -28, 0, 48)
			oddsBody.Position = UDim2.fromOffset(20, 30)
			oddsBody.BackgroundTransparency = 1
			oddsBody.TextColor3 = Theme.Color.Cream
			oddsBody.Font = Theme.Font.Body
			oddsBody.TextSize = 12
			oddsBody.TextWrapped = true
			oddsBody.TextXAlignment = Enum.TextXAlignment.Left
			oddsBody.Text = formatPoolOdds(ShopCatalog.EventBeastPool)
			oddsBody.ZIndex = 4
			oddsBody.Parent = oddsCard
		end
	end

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
			Color = Theme.Color.WoodDark,
			TextSize = 14,
			CornerRadius = 10,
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

	return controller
end

return ShopModal
