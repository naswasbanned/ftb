--!strict
-- Cartoon Medieval Beast Book & Inventory Modal (per design.md §2.1 & §5)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Motion = require(Shared:WaitForChild("Motion") :: ModuleScript)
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
		Size = UDim2.fromScale(0.70, 0.78),
		Position = UDim2.fromScale(0.5, 0.5),
		MinSize = Vector2.new(540, 430),
		MaxSize = Vector2.new(710, 525),
		Title = "BEAST BOOK & BAG",
		Parent = screen,
	})

	local controller = {}

	UIHelpers.MakeCloseButton(panel, function()
		controller.SetVisible(false)
	end)

	local tip = Instance.new("TextLabel")
	tip.Size = UDim2.new(1, -44, 0, 18)
	tip.Position = UDim2.fromOffset(22, 30)
	tip.BackgroundTransparency = 1
	tip.TextColor3 = Theme.Color.TextDark
	tip.Font = Theme.Font.Body
	tip.TextSize = 12
	tip.Text = "Manage Pens, Evolve Beasts, or Sell / Cook 5x duplicate foods!"
	tip.ZIndex = 3
	tip.Parent = panel

	local tabRow = Instance.new("Frame")
	tabRow.Size = UDim2.new(1, -44, 0, 36)
	tabRow.Position = UDim2.fromOffset(22, 54)
	tabRow.BackgroundTransparency = 1
	tabRow.ZIndex = 3
	tabRow.Parent = panel

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0, 8)
	tabLayout.Parent = tabRow

	local progressContainer = Instance.new("Frame")
	progressContainer.Size = UDim2.new(1, -44, 0, 22)
	progressContainer.Position = UDim2.fromOffset(22, 96)
	progressContainer.BackgroundTransparency = 1
	progressContainer.ZIndex = 3
	progressContainer.Parent = panel

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -44, 1, -148)
	scroll.Position = UDim2.fromOffset(22, 124)
	scroll.BackgroundColor3 = Theme.Color.WoodPanelInset
	scroll.BorderSizePixel = 0
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = Theme.Color.Gold
	scroll.ZIndex = 3
	scroll.Parent = panel
	UIHelpers.MakeCorner(scroll, 11)
	UIHelpers.MakeStroke(scroll, Theme.Color.Outline, 2.2)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = scroll

	local scrollLayout = Instance.new("UIListLayout")
	scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
	scrollLayout.Padding = UDim.new(0, 8)
	scrollLayout.Parent = scroll

	local tabButtons: { [string]: TextButton } = {}
	local cachedData: PlayerProfile? = nil

	function controller.Refresh(data: PlayerProfile?)
		cachedData = data or cachedData
		local profile = cachedData
		if not profile then
			return
		end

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

		UIHelpers.ClearChildren(progressContainer)
		UIHelpers.ClearChildren(scroll)

		local order = 0
		local function nextOrder(): number
			order += 1
			return order
		end

		if activeTab == "MyBeasts" then
			local owned = UIHelpers.GetSortedOwnedBeasts(profile)
			local catalysts = profile.EvolutionCatalysts or 0
			local coinPensBought = profile.CoinPensBought or 0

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
				Theme.Color.Energy,
				string.format(
					"Owned Beasts: %d / 30   •   Feeding Pens: %d / 9   •   Catalysts: %d",
					#owned,
					profile.UnlockedPens,
					catalysts
				)
			)

			local penCard = UIHelpers.MakeWoodCard(scroll, 58, Theme.Color.Gold, false)
			penCard.LayoutOrder = nextOrder()

			local penInfo = Instance.new("TextLabel")
			penInfo.Size = UDim2.new(1, -214, 1, -8)
			penInfo.Position = UDim2.fromOffset(20, 4)
			penInfo.BackgroundTransparency = 1
			penInfo.TextColor3 = Theme.Color.Cream
			penInfo.Font = Theme.Font.Body
			penInfo.TextSize = 12
			penInfo.TextWrapped = true
			penInfo.TextXAlignment = Enum.TextXAlignment.Left
			penInfo.Text = string.format(
				"Feeding Pens: %d / 9 (1–3 Free • 4–5 Coins • 6–9 Robux)\nEvolution Catalysts: %d (Beat Stage 3 PvE Boss!)",
				profile.UnlockedPens,
				catalysts
			)
			penInfo.ZIndex = 4
			penInfo.Parent = penCard
			UIHelpers.OutlineText(penInfo, 1.4)

			if coinPensBought < ShopCatalog.MAX_COIN_PENS then
				local nextPenNum = profile.UnlockedPens + 1
				local cost = ShopCatalog.COIN_PEN_PRICES[coinPensBought + 1] or 600
				local canAfford = profile.Coins >= cost
				local unlockBtn = UIHelpers.MakeButton({
					Name = "UnlockCoinPenBtn",
					Text = string.format("Unlock Pen #%d (%dC)", nextPenNum, cost),
					Size = UDim2.fromOffset(182, 38),
					Position = UDim2.new(1, -192, 0.5, -19),
					Color = if canAfford then Theme.Color.Leaf else Theme.Color.MetalDark,
					TextSize = 12,
					Parent = penCard,
				})
				unlockBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.BuyCoinPen):InvokeServer()
					if res and not res.Ok then
						Motion.ShakeHorizontal(unlockBtn)
					end
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			else
				local maxCoinLbl = Instance.new("TextLabel")
				maxCoinLbl.Size = UDim2.fromOffset(182, 34)
				maxCoinLbl.Position = UDim2.new(1, -192, 0.5, -17)
				maxCoinLbl.BackgroundColor3 = Theme.Color.BgDeep
				maxCoinLbl.TextColor3 = Theme.Color.Gold
				maxCoinLbl.Font = Theme.Font.Body
				maxCoinLbl.TextSize = 12
				maxCoinLbl.Text = "Pens 6–9: Robux Shop"
				maxCoinLbl.ZIndex = 4
				maxCoinLbl.Parent = penCard
				UIHelpers.MakeCorner(maxCoinLbl, 8)
				UIHelpers.MakeStroke(maxCoinLbl, Theme.Color.Outline, 2)
			end

			for _, beast in owned do
				local species = Beasts.Species[beast.SpeciesId]
				local ec = Elements.Colors[species.Element] or { 120, 180, 240 }
				local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
				local evoCheck = Beasts.CheckEvolution(beast, catalysts)
				local penSlot = penByUid[beast.Uid]

				local card = UIHelpers.MakeWoodCard(
					scroll,
					122,
					if evoCheck.CanEvolve
						then Theme.Color.Gold
						else Color3.fromRGB(ec[1], ec[2], ec[3]),
					species.IsSpecial
				)
				card.LayoutOrder = nextOrder()

				local moveNames: { string } = {}
				for _, m in beast.Moves do
					local def = Moves[m.MoveId]
					table.insert(
						moveNames,
						string.format("%s [%s]", def.Name, m.OverrideElement or def.Element)
					)
				end

				local title = Instance.new("TextLabel")
				title.Size = UDim2.new(1, -120, 0, 22)
				title.Position = UDim2.fromOffset(22, 6)
				title.BackgroundTransparency = 1
				title.TextColor3 = Theme.Color.Cream
				title.Font = Theme.Font.Body
				title.TextSize = 15
				title.TextXAlignment = Enum.TextXAlignment.Left
				title.Text = string.format(
					"%s%s  [%s]  —  Lv.%d/100  (Stage %d)",
					if species.IsSpecial then "★ " else "",
					beast.Nickname or species.Name,
					species.Element,
					beast.Level,
					beast.Stage
				)
				title.ZIndex = 4
				title.Parent = card
				UIHelpers.OutlineText(title, 1.6)

				local penTag = Instance.new("TextLabel")
				penTag.Size = UDim2.fromOffset(92, 22)
				penTag.Position = UDim2.new(1, -102, 0, 6)
				penTag.BackgroundColor3 = if penSlot then Theme.Color.Leaf else Theme.Color.BgDeep
				penTag.TextColor3 = Theme.Color.Cream
				penTag.Font = Theme.Font.Body
				penTag.TextSize = 11
				penTag.Text = if penSlot then string.format("Pen #%d", penSlot) else "Open Field"
				penTag.ZIndex = 4
				penTag.Parent = card
				UIHelpers.MakeCorner(penTag, 8)
				UIHelpers.MakeStroke(penTag, Theme.Color.Outline, 1.8)

				UIHelpers.MakeProgressBar(
					card,
					UDim2.new(1, -32, 0, 19),
					UDim2.fromOffset(22, 31),
					if beast.Level >= Beasts.MAX_BEAST_LEVEL
						then 1
						else beast.Fullness / math.max(1, fullNext),
					Theme.Color.Gold,
					if beast.Level >= Beasts.MAX_BEAST_LEVEL
						then "MAX LEVEL 100"
						else string.format("Fullness: %d / %d", beast.Fullness, fullNext)
				)

				local domElem, domVal = Beasts.GetDominantDietElement(beast)
				local dietHint = if domElem and domVal > 0
					then string.format("  •  Diet: %s %d", domElem, domVal)
					else ""

				local detail = Instance.new("TextLabel")
				detail.Size = UDim2.new(1, -32, 0, 26)
				detail.Position = UDim2.fromOffset(22, 54)
				detail.BackgroundTransparency = 1
				detail.TextColor3 = Theme.Color.WoodLight
				detail.Font = Theme.Font.Body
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
				detail.ZIndex = 4
				detail.Parent = card

				local actionRow = Instance.new("Frame")
				actionRow.Size = UDim2.new(1, -32, 0, 30)
				actionRow.Position = UDim2.fromOffset(22, 84)
				actionRow.BackgroundTransparency = 1
				actionRow.ZIndex = 4
				actionRow.Parent = card

				local actionLayout = Instance.new("UIListLayout")
				actionLayout.FillDirection = Enum.FillDirection.Horizontal
				actionLayout.Padding = UDim.new(0, 8)
				actionLayout.Parent = actionRow

				local penToggleBtn = UIHelpers.MakeButton({
					Name = "PenToggle_" .. beast.Uid,
					Text = if penSlot then "Move to Field" else "Put in Pen",
					Size = UDim2.fromOffset(118, 30),
					Color = if penSlot then Theme.Color.WoodMid else Theme.Color.Energy,
					TextSize = 12,
					CornerRadius = 8,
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
							if evoCheck.RequiresCatalyst then " (1 Cat)" else ""
						),
						Size = UDim2.fromOffset(254, 30),
						Color = Theme.Color.Leaf,
						TextSize = 12,
						CornerRadius = 8,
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
					statusLbl.Size = UDim2.fromOffset(264, 30)
					statusLbl.BackgroundColor3 = Theme.Color.BgDeep
					statusLbl.TextColor3 = if evoCheck.RequiresCatalyst
							and beast.Level >= (evoCheck.RequiredLevel or 20)
						then Theme.Color.Gold
						else Theme.Color.Cream
					statusLbl.Font = Theme.Font.Body
					statusLbl.TextSize = 11
					statusLbl.Text = if evoCheck.RequiresCatalyst
							and beast.Level >= (evoCheck.RequiredLevel or 20)
						then "Need 1 Catalyst (Stage 3 PvE Boss!)"
						else string.format(
							"Evo @ Lv.%d -> %s%s",
							evoCheck.RequiredLevel or 20,
							targetSp.Name,
							if evoCheck.RequiresCatalyst then " (+Cat)" else ""
						)
					statusLbl.ZIndex = 4
					statusLbl.Parent = actionRow
					UIHelpers.MakeCorner(statusLbl, 8)
					UIHelpers.MakeStroke(statusLbl, Theme.Color.Outline, 1.8)
				else
					local apexLbl = Instance.new("TextLabel")
					apexLbl.Size = UDim2.fromOffset(190, 30)
					apexLbl.BackgroundColor3 = Theme.Color.Gold
					apexLbl.TextColor3 = Theme.Color.TextDark
					apexLbl.Font = Theme.Font.Body
					apexLbl.TextSize = 12
					apexLbl.Text = "★ STAGE 5 TITAN (MAX)"
					apexLbl.ZIndex = 4
					apexLbl.Parent = actionRow
					UIHelpers.MakeCorner(apexLbl, 8)
					UIHelpers.MakeStroke(apexLbl, Theme.Color.Outline, 1.8)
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
				Theme.Color.GoldShadow,
				string.format("Food Bag: %d items  •  Tap (i) for stats", totalCount)
			)

			local gridWrap = Instance.new("Frame")
			gridWrap.Name = "FoodBagGrid"
			gridWrap.Size = UDim2.fromScale(1, 0)
			gridWrap.AutomaticSize = Enum.AutomaticSize.Y
			gridWrap.BackgroundTransparency = 1
			gridWrap.LayoutOrder = nextOrder()
			gridWrap.ZIndex = 4
			gridWrap.Parent = scroll

			local bagGrid = Instance.new("UIGridLayout")
			bagGrid.CellSize = UDim2.fromOffset(146, 150)
			bagGrid.CellPadding = UDim2.fromOffset(10, 10)
			bagGrid.SortOrder = Enum.SortOrder.LayoutOrder
			bagGrid.Parent = gridWrap

			local any = false
			local tileOrder = 0
			for _, foodId in Foods.OrderedIds do
				local count = profile.FoodInventory[foodId] or 0
				local food = Foods.Catalog[foodId]
				if food and count > 0 then
					any = true
					tileOrder += 1

					local cell = Instance.new("Frame")
					cell.Name = "BagCell_" .. foodId
					cell.BackgroundTransparency = 1
					cell.LayoutOrder = tileOrder
					cell.ZIndex = 4
					cell.Parent = gridWrap

					UIHelpers.MakeFoodTile({
						FoodId = foodId,
						Parent = cell,
						PopupRoot = screen,
						Size = UDim2.new(1, 0, 0, 114),
						Count = count,
						ShowName = true,
						OnClick = function()
							UIHelpers.ShowFoodInfoPopup(screen, foodId, count)
						end,
					})

					local nextRarity = Foods.NextRarity[food.Rarity]
					local sellBtn = UIHelpers.MakeButton({
						Name = "Sell_" .. foodId,
						Text = string.format("Sell %dC", food.SellPrice),
						Size = if nextRarity
							then UDim2.new(0.48, 0, 0, 30)
							else UDim2.new(1, 0, 0, 30),
						Position = UDim2.fromOffset(0, 118),
						Color = Theme.Color.Gold,
						TextSize = 11,
						CornerRadius = 8,
						Parent = cell,
					})
					sellBtn.MouseButton1Click:Connect(function()
						local res = Remotes.GetFunction(Remotes.Functions.SellFood)
							:InvokeServer(foodId, 1)
						if res and res.Message then
							showToast(res.Message)
						end
					end)

					if nextRarity then
						local canCook = count >= Foods.COOK_COMBINE_COUNT
						local cookBtn = UIHelpers.MakeButton({
							Name = "Cook_" .. foodId,
							Text = "Cook 5x",
							Size = UDim2.new(0.48, 0, 0, 30),
							Position = UDim2.new(0.52, 0, 0, 118),
							Color = if canCook then Theme.Rarity.Epic else Theme.Color.MetalDark,
							TextSize = 11,
							CornerRadius = 8,
							Parent = cell,
						})
						cookBtn.MouseButton1Click:Connect(function()
							local res = Remotes.GetFunction(Remotes.Functions.CookCombineFood)
								:InvokeServer(foodId)
							if res and not res.Ok then
								Motion.ShakeHorizontal(cookBtn)
							end
							if res and res.Message then
								showToast(res.Message)
							end
						end)
					end
				end
			end
			if not any then
				gridWrap:Destroy()
				local empty = Instance.new("TextLabel")
				empty.Size = UDim2.new(1, -12, 0, 52)
				empty.BackgroundTransparency = 1
				empty.TextColor3 = Theme.Color.Cream
				empty.Font = Theme.Font.Body
				empty.TextSize = 14
				empty.Text = "Your Food Bag is empty! Open 'Roll Food' to collect dishes!"
				empty.ZIndex = 4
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
				Theme.Color.Leaf,
				string.format("Beastiary: %d / %d Discovered", disc, #Beasts.SpeciesOrder)
			)

			for _, speciesId in Beasts.SpeciesOrder do
				local species = Beasts.Species[speciesId]
				local discovered = profile.Beastiary[speciesId] == true
				local ec = Elements.Colors[species.Element] or { 120, 120, 120 }
				local card = UIHelpers.MakeWoodCard(
					scroll,
					56,
					if discovered
						then Color3.fromRGB(ec[1], ec[2], ec[3])
						else Theme.Color.MetalDark,
					discovered and species.IsSpecial
				)
				card.LayoutOrder = nextOrder()

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -28, 1, 0)
				lbl.Position = UDim2.fromOffset(22, 0)
				lbl.BackgroundTransparency = 1
				lbl.TextColor3 = if discovered then Theme.Color.Cream else Theme.Color.Metal
				lbl.Font = Theme.Font.Body
				lbl.TextSize = 13
				lbl.TextWrapped = true
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				local specialTag = if species.IsSpecial then "★ SPECIAL " else ""
				if discovered then
					lbl.Text = string.format(
						"%s%s  [%s]  —  HP:%d  ATK:%d  DEF:%d  SPD:%d",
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
						"LOCKED  •  %s???  [%s]  —  Find via PvE, Eggs, or Event Shrine",
						specialTag,
						species.Element
					)
				end
				lbl.ZIndex = 4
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
				Theme.Rarity.Epic,
				string.format(
					"Cookbook: %d / %d Discovered  •  Tap (i) for stats",
					disc,
					#Foods.OrderedIds
				)
			)

			local cookGridWrap = Instance.new("Frame")
			cookGridWrap.Name = "CookbookGrid"
			cookGridWrap.Size = UDim2.fromScale(1, 0)
			cookGridWrap.AutomaticSize = Enum.AutomaticSize.Y
			cookGridWrap.BackgroundTransparency = 1
			cookGridWrap.LayoutOrder = nextOrder()
			cookGridWrap.ZIndex = 4
			cookGridWrap.Parent = scroll

			local cookGrid = Instance.new("UIGridLayout")
			cookGrid.CellSize = UDim2.fromOffset(118, 120)
			cookGrid.CellPadding = UDim2.fromOffset(8, 8)
			cookGrid.SortOrder = Enum.SortOrder.LayoutOrder
			cookGrid.Parent = cookGridWrap

			local cookOrder = 0
			for _, foodId in Foods.OrderedIds do
				local discovered = profile.Cookbook[foodId] == true
				cookOrder += 1
				UIHelpers.MakeFoodTile({
					FoodId = foodId,
					Parent = cookGridWrap,
					PopupRoot = screen,
					Size = UDim2.fromOffset(118, 120),
					Locked = not discovered,
					ShowName = true,
					LayoutOrder = cookOrder,
					OnClick = if discovered
						then function()
							UIHelpers.ShowFoodInfoPopup(
								screen,
								foodId,
								profile.FoodInventory[foodId]
							)
						end
						else nil,
				})
			end
		end
	end

	local tabDefs: { { Id: "MyBeasts" | "FoodBag" | "Beastiary" | "Cookbook", Label: string } } = {
		{ Id = "MyBeasts", Label = "My Beasts" },
		{ Id = "FoodBag", Label = "Food Bag" },
		{ Id = "Beastiary", Label = "Beastiary" },
		{ Id = "Cookbook", Label = "Cookbook" },
	}
	for idx, td in tabDefs do
		local tBtn = UIHelpers.MakeButton({
			Name = "Tab_" .. td.Id,
			Text = td.Label,
			Size = UDim2.new(0.25, -6, 1, 0),
			Color = Theme.Color.WoodDark,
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

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	return controller
end

return BookModal
