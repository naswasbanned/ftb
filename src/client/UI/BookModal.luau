--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Moves = require(Shared:WaitForChild("Data"):WaitForChild("Moves") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local ShopCatalog = require(Shared:WaitForChild("Data"):WaitForChild("ShopCatalog") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local BookModal = {}

function BookModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local activeTab: "MyBeasts" | "FoodBag" | "Beastiary" | "Cookbook" = "MyBeasts"

	local panel = UIHelpers.MakePanel({
		Name = "BookPanel",
		Size = UDim2.fromScale(0.68, 0.78),
		Position = UDim2.fromScale(0.5, 0.5),
		AccentColor = UIHelpers.Theme.Sky,
		MinSize = Vector2.new(520, 410),
		MaxSize = Vector2.new(680, 500),
		Parent = screen,
	})

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -68, 0, 30)
	header.Position = UDim2.fromOffset(18, 12)
	header.BackgroundTransparency = 1
	header.TextColor3 = UIHelpers.Theme.TextMain
	header.Font = Enum.Font.GothamBlack
	header.TextSize = 20
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Text = "BEAST BOOK & INVENTORY"
	header.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseBook",
		Text = "X",
		Size = UDim2.fromOffset(34, 34),
		Position = UDim2.new(1, -46, 0, 12),
		Color = UIHelpers.Theme.Crimson,
		TextSize = 15,
		Parent = panel,
	})

	local tip = Instance.new("TextLabel")
	tip.Size = UDim2.new(1, -36, 0, 16)
	tip.Position = UDim2.fromOffset(18, 42)
	tip.BackgroundTransparency = 1
	tip.TextColor3 = UIHelpers.Theme.Gold
	tip.Font = Enum.Font.GothamMedium
	tip.TextSize = 11
	tip.TextXAlignment = Enum.TextXAlignment.Left
	tip.Text =
		"Click penned beasts on your plot to feed  •  Sell or Cook 5x duplicates in Food Bag"
	tip.Parent = panel

	local tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -36, 0, 38)
	tabRow.Position = UDim2.fromOffset(18, 64)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = panel

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.Parent = tabRow

	local progressContainer = Instance.new("Frame")
	progressContainer.Size = UDim2.new(1, -36, 0, 20)
	progressContainer.Position = UDim2.fromOffset(18, 110)
	progressContainer.BackgroundTransparency = 1
	progressContainer.Parent = panel

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -36, 1, -150)
	scroll.Position = UDim2.fromOffset(18, 136)
	scroll.BackgroundColor3 = UIHelpers.Theme.BgDeep
	scroll.BorderSizePixel = 0
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.ScrollBarThickness = 5
	scroll.Parent = panel
	UIHelpers.MakeCorner(scroll, 10)
	UIHelpers.MakeStroke(scroll, UIHelpers.Theme.BorderSubtle, 1, 0.45)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = scroll

	local scrollLayout = Instance.new("UIListLayout")
	scrollLayout.Padding = UDim.new(0, 8)
	scrollLayout.Parent = scroll

	local tabButtons: { [string]: TextButton } = {}
	local cachedData: PlayerProfile? = nil
	local controller = {}

	local function makeStyledCard(height: number, stripeColor: Color3): Frame
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, -4, 0, height)
		card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		card.BorderSizePixel = 0
		card.Parent = scroll
		UIHelpers.MakeCorner(card, 10)
		UIHelpers.MakeGradient(card, Color3.fromRGB(30, 38, 58), Color3.fromRGB(20, 25, 40), 90)
		UIHelpers.MakeStroke(card, stripeColor, 1.2, 0.45)

		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(0, 5, 1, -12)
		stripe.Position = UDim2.fromOffset(6, 6)
		stripe.BackgroundColor3 = stripeColor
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

		for id, btn in tabButtons do
			local stroke = btn:FindFirstChildOfClass("UIStroke")
			local active = (activeTab == id)
			local col = if active then UIHelpers.Theme.Sky else Color3.fromRGB(46, 54, 76)
			btn.BackgroundColor3 = col
			btn:SetAttribute("BaseColor", col)
			if stroke then
				stroke.Color = if active
					then UIHelpers.Lighten(col, 0.28)
					else Color3.fromRGB(72, 84, 114)
			end
		end

		UIHelpers.ClearChildren(progressContainer)
		UIHelpers.ClearChildren(scroll)

		if activeTab == "MyBeasts" then
			local owned = UIHelpers.GetSortedOwnedBeasts(profile)
			local catalysts = profile.EvolutionCatalysts or 0
			local coinPensBought = profile.CoinPensBought or 0

			-- Map beastUid -> PenIndex for fast lookup
			local penByUid: { [string]: number } = {}
			for penIdx, uid in profile.ActivePenUids do
				if penIdx <= profile.UnlockedPens then
					penByUid[uid] = penIdx
				end
			end

			UIHelpers.MakeProgressBar(
				progressContainer,
				UDim2.fromScale(1, 1),
				UDim2.fromOffset(0, 0),
				#owned / 30,
				UIHelpers.Theme.Sky,
				string.format(
					"Owned Beasts: %d / 30   •   Feeding Pens: %d / 9   •   Catalysts: %d",
					#owned,
					profile.UnlockedPens,
					catalysts
				)
			)

			-- Plot Pen Upgrade & Evolution Catalyst Summary Strip
			local penCard = makeStyledCard(54, UIHelpers.Theme.Gold)
			local penInfo = Instance.new("TextLabel")
			penInfo.Size = UDim2.new(1, -210, 1, -8)
			penInfo.Position = UDim2.fromOffset(18, 4)
			penInfo.BackgroundTransparency = 1
			penInfo.TextColor3 = UIHelpers.Theme.TextMain
			penInfo.Font = Enum.Font.GothamBold
			penInfo.TextSize = 11
			penInfo.TextWrapped = true
			penInfo.TextXAlignment = Enum.TextXAlignment.Left
			penInfo.Text = string.format(
				"Feeding Pens: %d / 9  (Pens 1–3 Free • 4–5 Coins • 6–9 Robux)\nEvolution Catalysts: %d  (Defeat Stage 3 PvE Boss for Special Beast Evolutions!)",
				profile.UnlockedPens,
				catalysts
			)
			penInfo.Parent = penCard

			if coinPensBought < ShopCatalog.MAX_COIN_PENS then
				local nextPenNum = profile.UnlockedPens + 1
				local cost = ShopCatalog.COIN_PEN_PRICES[coinPensBought + 1] or 600
				local canAfford = profile.Coins >= cost
				local unlockBtn = UIHelpers.MakeButton({
					Name = "UnlockCoinPenBtn",
					Text = string.format("Unlock Pen #%d (%dC)", nextPenNum, cost),
					Size = UDim2.fromOffset(178, 36),
					Position = UDim2.new(1, -188, 0.5, -18),
					Color = if canAfford
						then UIHelpers.Theme.Emerald
						else Color3.fromRGB(54, 62, 82),
					TextSize = 11,
					CornerRadius = 9,
					Parent = penCard,
				})
				unlockBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.BuyCoinPen):InvokeServer()
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			else
				local maxCoinLbl = Instance.new("TextLabel")
				maxCoinLbl.Size = UDim2.fromOffset(178, 32)
				maxCoinLbl.Position = UDim2.new(1, -188, 0.5, -16)
				maxCoinLbl.BackgroundColor3 = Color3.fromRGB(40, 48, 70)
				maxCoinLbl.TextColor3 = UIHelpers.Theme.Gold
				maxCoinLbl.Font = Enum.Font.GothamBold
				maxCoinLbl.TextSize = 11
				maxCoinLbl.Text = "Pens 6–9: Robux Shop"
				maxCoinLbl.Parent = penCard
				UIHelpers.MakeCorner(maxCoinLbl, 8)
			end

			for _, beast in owned do
				local species = Beasts.Species[beast.SpeciesId]
				local ec = Elements.Colors[species.Element] or { 120, 180, 240 }
				local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
				local evoCheck = Beasts.CheckEvolution(beast, catalysts)
				local penSlot = penByUid[beast.Uid]

				local card = makeStyledCard(
					118,
					if evoCheck.CanEvolve
						then UIHelpers.Theme.Gold
						else Color3.fromRGB(ec[1], ec[2], ec[3])
				)

				local moveNames: { string } = {}
				for _, m in beast.Moves do
					local def = Moves[m.MoveId]
					table.insert(
						moveNames,
						string.format("%s [%s]", def.Name, m.OverrideElement or def.Element)
					)
				end

				local title = Instance.new("TextLabel")
				title.Size = UDim2.new(1, -116, 0, 22)
				title.Position = UDim2.fromOffset(18, 6)
				title.BackgroundTransparency = 1
				title.TextColor3 = UIHelpers.Theme.TextMain
				title.Font = Enum.Font.GothamBlack
				title.TextSize = 14
				title.TextXAlignment = Enum.TextXAlignment.Left
				title.Text = string.format(
					"%s%s  [%s]  —  Lv.%d/100  (Stage %d)",
					if species.IsSpecial then "★ " else "",
					beast.Nickname or species.Name,
					species.Element,
					beast.Level,
					beast.Stage
				)
				title.Parent = card

				local penTag = Instance.new("TextLabel")
				penTag.Size = UDim2.fromOffset(88, 20)
				penTag.Position = UDim2.new(1, -98, 0, 7)
				penTag.BackgroundColor3 = if penSlot
					then Color3.fromRGB(32, 96, 66)
					else Color3.fromRGB(42, 50, 72)
				penTag.TextColor3 = if penSlot
					then UIHelpers.Theme.Emerald
					else UIHelpers.Theme.TextMuted
				penTag.Font = Enum.Font.GothamBold
				penTag.TextSize = 10
				penTag.Text = if penSlot then string.format("Pen #%d", penSlot) else "Open Field"
				penTag.Parent = card
				UIHelpers.MakeCorner(penTag, 7)

				UIHelpers.MakeProgressBar(
					card,
					UDim2.new(1, -28, 0, 17),
					UDim2.fromOffset(18, 31),
					if beast.Level >= Beasts.MAX_BEAST_LEVEL
						then 1
						else beast.Fullness / math.max(1, fullNext),
					UIHelpers.Theme.Emerald,
					if beast.Level >= Beasts.MAX_BEAST_LEVEL
						then "MAX LEVEL 100"
						else string.format("Fullness: %d / %d", beast.Fullness, fullNext)
				)

				local domElem, domVal = Beasts.GetDominantDietElement(beast)
				local dietHint = if domElem and domVal > 0
					then string.format("  •  Diet: %s %d", domElem, domVal)
					else ""

				local detail = Instance.new("TextLabel")
				detail.Size = UDim2.new(1, -28, 0, 26)
				detail.Position = UDim2.fromOffset(18, 52)
				detail.BackgroundTransparency = 1
				detail.TextColor3 = UIHelpers.Theme.TextMuted
				detail.Font = Enum.Font.GothamMedium
				detail.TextSize = 11
				detail.TextWrapped = true
				detail.TextXAlignment = Enum.TextXAlignment.Left
				detail.Text = string.format(
					"HP %.1f • ATK %.1f • DEF %.1f • SPD %.1f%s  |  %s",
					beast.Stats.HP,
					beast.Stats.ATK,
					beast.Stats.DEF,
					beast.Stats.SPD,
					dietHint,
					table.concat(moveNames, ", ")
				)
				detail.Parent = card

				-- Action Row: Put in Pen / To Field + Evolve!
				local actionRow = Instance.new("Frame")
				actionRow.Size = UDim2.new(1, -28, 0, 28)
				actionRow.Position = UDim2.fromOffset(18, 82)
				actionRow.BackgroundTransparency = 1
				actionRow.Parent = card

				local actionLayout = Instance.new("UIListLayout")
				actionLayout.FillDirection = Enum.FillDirection.Horizontal
				actionLayout.Padding = UDim.new(0, 8)
				actionLayout.Parent = actionRow

				local penToggleBtn = UIHelpers.MakeButton({
					Name = "PenToggle_" .. beast.Uid,
					Text = if penSlot then "Move to Field" else "Put in Pen",
					Size = UDim2.fromOffset(114, 28),
					Color = if penSlot then Color3.fromRGB(68, 76, 102) else UIHelpers.Theme.Sky,
					TextSize = 11,
					CornerRadius = 7,
					Parent = actionRow,
				})
				penToggleBtn.MouseButton1Click:Connect(function()
					local res = if penSlot
						then Remotes.GetFunction(Remotes.Functions.RemoveFromPen)
							:InvokeServer(beast.Uid)
						else Remotes.GetFunction(Remotes.Functions.AssignPen)
							:InvokeServer(beast.Uid)
					if res and res.Message then
						showToast(res.Message)
					end
				end)

				local targetSp = if evoCheck.TargetSpeciesId
					then Beasts.Species[evoCheck.TargetSpeciesId]
					else nil
				if evoCheck.CanEvolve and targetSp then
					local evolveBtn = UIHelpers.MakeButton({
						Name = "Evolve_" .. beast.Uid,
						Text = string.format(
							"★ EVOLVE -> %s%s",
							targetSp.Name,
							if evoCheck.RequiresCatalyst then " (1 Catalyst)" else ""
						),
						Size = UDim2.fromOffset(250, 28),
						Color = UIHelpers.Theme.Emerald,
						TextSize = 11,
						CornerRadius = 7,
						Parent = actionRow,
					})
					evolveBtn.MouseButton1Click:Connect(function()
						local res = Remotes.GetFunction(Remotes.Functions.EvolveBeast)
							:InvokeServer(beast.Uid)
						if res and res.Message then
							showToast(res.Message)
						end
					end)
				elseif targetSp then
					local statusLbl = Instance.new("TextLabel")
					statusLbl.Size = UDim2.fromOffset(260, 28)
					statusLbl.BackgroundColor3 = Color3.fromRGB(34, 40, 58)
					statusLbl.TextColor3 = if evoCheck.RequiresCatalyst
							and beast.Level >= (evoCheck.RequiredLevel or 20)
						then UIHelpers.Theme.Amber
						else UIHelpers.Theme.TextMuted
					statusLbl.Font = Enum.Font.GothamBold
					statusLbl.TextSize = 11
					statusLbl.Text = if evoCheck.RequiresCatalyst
							and beast.Level >= (evoCheck.RequiredLevel or 20)
						then "Need 1 Catalyst (Stage 3 PvE Boss!)"
						else string.format(
							"Next Evo @ Lv.%d -> %s%s",
							evoCheck.RequiredLevel or 20,
							targetSp.Name,
							if evoCheck.RequiresCatalyst then " (+Catalyst)" else ""
						)
					statusLbl.Parent = actionRow
					UIHelpers.MakeCorner(statusLbl, 7)
				else
					local apexLbl = Instance.new("TextLabel")
					apexLbl.Size = UDim2.fromOffset(180, 28)
					apexLbl.BackgroundColor3 = Color3.fromRGB(58, 48, 22)
					apexLbl.TextColor3 = UIHelpers.Theme.Gold
					apexLbl.Font = Enum.Font.GothamBlack
					apexLbl.TextSize = 11
					apexLbl.Text = "★ STAGE 5 APEX (MAX)"
					apexLbl.Parent = actionRow
					UIHelpers.MakeCorner(apexLbl, 7)
				end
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
				UIHelpers.Theme.Amber,
				string.format(
					"Food Bag: %d items  •  Sell extras or Cook 5x -> Next Rarity!",
					totalCount
				)
			)

			local any = false
			for _, foodId in Foods.OrderedIds do
				local count = profile.FoodInventory[foodId] or 0
				local food = Foods.Catalog[foodId]
				if food and count > 0 then
					any = true
					local rc = Foods.RarityColors[food.Rarity] or { 120, 120, 120 }
					local card = makeStyledCard(58, Color3.fromRGB(rc[1], rc[2], rc[3]))

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.new(1, -206, 1, -8)
					lbl.Position = UDim2.fromOffset(18, 4)
					lbl.BackgroundTransparency = 1
					lbl.TextColor3 = UIHelpers.Theme.TextMain
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = 12
					lbl.TextWrapped = true
					lbl.TextXAlignment = Enum.TextXAlignment.Left
					lbl.Text = string.format(
						"[%s] %s  x%d\n%s",
						food.Rarity,
						food.Name,
						count,
						food.Description
					)
					lbl.Parent = card

					local sellBtn = UIHelpers.MakeButton({
						Name = "Sell_" .. foodId,
						Text = string.format("Sell +%dC", food.SellPrice),
						Size = UDim2.fromOffset(82, 34),
						Position = UDim2.new(1, -182, 0.5, -17),
						Color = UIHelpers.Theme.Amber,
						TextSize = 11,
						CornerRadius = 8,
						Parent = card,
					})
					sellBtn.MouseButton1Click:Connect(function()
						local res = Remotes.GetFunction(Remotes.Functions.SellFood)
							:InvokeServer(foodId, 1)
						if res and res.Message then
							showToast(res.Message)
						end
					end)

					local nextRarity = Foods.NextRarity[food.Rarity]
					if nextRarity then
						local canCook = count >= Foods.COOK_COMBINE_COUNT
						local cookBtn = UIHelpers.MakeButton({
							Name = "Cook_" .. foodId,
							Text = "Cook 5x",
							Size = UDim2.fromOffset(84, 34),
							Position = UDim2.new(1, -92, 0.5, -17),
							Color = if canCook
								then UIHelpers.Theme.Violet
								else Color3.fromRGB(52, 58, 74),
							TextSize = 11,
							CornerRadius = 8,
							Parent = card,
						})
						cookBtn.MouseButton1Click:Connect(function()
							local res = Remotes.GetFunction(Remotes.Functions.CookCombineFood)
								:InvokeServer(foodId)
							if res and res.Message then
								showToast(res.Message)
							end
						end)
					end
				end
			end
			if not any then
				local empty = Instance.new("TextLabel")
				empty.Size = UDim2.new(1, -12, 0, 48)
				empty.BackgroundTransparency = 1
				empty.TextColor3 = UIHelpers.Theme.TextMuted
				empty.Font = Enum.Font.GothamMedium
				empty.TextSize = 13
				empty.Text = "Your Food Bag is empty. Spin 'Roll Food' to collect dishes!"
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
				UIHelpers.Theme.Emerald,
				string.format(
					"Beastiary: %d / %d Discovered (3 Starters + 5 Special + Wild)",
					disc,
					#Beasts.SpeciesOrder
				)
			)

			for _, speciesId in Beasts.SpeciesOrder do
				local species = Beasts.Species[speciesId]
				local discovered = profile.Beastiary[speciesId] == true
				local ec = Elements.Colors[species.Element] or { 120, 120, 120 }
				local card = makeStyledCard(
					56,
					if discovered
						then Color3.fromRGB(ec[1], ec[2], ec[3])
						else Color3.fromRGB(58, 64, 80)
				)

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -24, 1, 0)
				lbl.Position = UDim2.fromOffset(18, 0)
				lbl.BackgroundTransparency = 1
				lbl.TextColor3 = if discovered
					then UIHelpers.Theme.TextMain
					else Color3.fromRGB(130, 138, 158)
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 12
				lbl.TextWrapped = true
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				local specialTag = if species.IsSpecial then "★ SPECIAL " else ""
				if discovered then
					lbl.Text = string.format(
						"%s%s  [%s]  —  Base HP:%d  ATK:%d  DEF:%d  SPD:%d",
						specialTag,
						species.Name,
						species.Element,
						species.BaseStats.HP,
						species.BaseStats.ATK,
						species.BaseStats.DEF,
						species.BaseStats.SPD
					)
				else
					lbl.Text = string.format(
						"LOCKED  •  %s???  [%s]  —  Acquire via PvE, Eggs, or Event Dispenser",
						specialTag,
						species.Element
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
				UIHelpers.Theme.Violet,
				string.format("Cookbook: %d / %d Recipes Discovered", disc, #Foods.OrderedIds)
			)

			for _, foodId in Foods.OrderedIds do
				local food = Foods.Catalog[foodId]
				local discovered = profile.Cookbook[foodId] == true
				local rc = Foods.RarityColors[food.Rarity] or { 120, 120, 120 }
				local card = makeStyledCard(
					50,
					if discovered
						then Color3.fromRGB(rc[1], rc[2], rc[3])
						else Color3.fromRGB(58, 64, 80)
				)

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -24, 1, 0)
				lbl.Position = UDim2.fromOffset(18, 0)
				lbl.BackgroundTransparency = 1
				lbl.TextColor3 = if discovered
					then UIHelpers.Theme.TextMain
					else Color3.fromRGB(130, 138, 158)
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 12
				lbl.TextWrapped = true
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				if discovered then
					lbl.Text = string.format(
						"[%s] %s (+%d Fullness) — %s",
						food.Rarity,
						food.Name,
						food.FullnessGain,
						food.Description
					)
				else
					lbl.Text = string.format(
						"[%s] ??? — Roll RNG Food or Cook 5x to unlock!",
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
			Size = UDim2.new(0.25, -6, 1, 0),
			Color = Color3.fromRGB(46, 54, 76),
			TextSize = 13,
			CornerRadius = 9,
			Parent = tabRow,
		})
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

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	closeBtn.MouseButton1Click:Connect(function()
		controller.SetVisible(false)
	end)

	return controller
end

return BookModal
