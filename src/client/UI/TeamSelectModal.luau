--!strict
-- Cartoon Medieval Colosseum 3v3 Team & Stage Select Modal (per design.md §5.3–5.4)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Motion = require(Shared:WaitForChild("Motion") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local ShopCatalog = require(Shared:WaitForChild("Data"):WaitForChild("ShopCatalog") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local TeamSelectModal = {}

function TeamSelectModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local selectedStage = 1
	local selectedUids: { string } = {}
	local cachedData: PlayerProfile? = nil

	local panel = UIHelpers.MakePanel({
		Name = "TeamSelectPanel",
		Size = UDim2.fromScale(0.68, 0.78),
		Position = UDim2.fromScale(0.5, 0.5),
		MinSize = Vector2.new(520, 420),
		MaxSize = Vector2.new(670, 505),
		Title = "COLOSSEUM 3v3 SQUAD",
		Parent = screen,
	})

	local controller = {}

	UIHelpers.MakeCloseButton(panel, function()
		controller.SetVisible(false)
	end)

	local stageRow = Instance.new("Frame")
	stageRow.Size = UDim2.new(1, -44, 0, 58)
	stageRow.Position = UDim2.fromOffset(22, 34)
	stageRow.BackgroundTransparency = 1
	stageRow.ZIndex = 3
	stageRow.Parent = panel

	local stageLayout = Instance.new("UIListLayout")
	stageLayout.FillDirection = Enum.FillDirection.Horizontal
	stageLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stageLayout.Padding = UDim.new(0, 8)
	stageLayout.Parent = stageRow

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(1, -44, 0, 20)
	infoLabel.Position = UDim2.fromOffset(22, 98)
	infoLabel.BackgroundTransparency = 1
	infoLabel.TextColor3 = Theme.Color.TextDark
	infoLabel.Font = Theme.Font.Body
	infoLabel.TextSize = 13
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.ZIndex = 3
	infoLabel.Parent = panel

	local treatmentBar = Instance.new("TextLabel")
	treatmentBar.Name = "ActiveTreatmentsBar"
	treatmentBar.Size = UDim2.new(1, -44, 0, 24)
	treatmentBar.Position = UDim2.fromOffset(22, 122)
	treatmentBar.BackgroundColor3 = Theme.Color.WoodDark
	treatmentBar.TextColor3 = Theme.Color.Cream
	treatmentBar.Font = Theme.Font.Body
	treatmentBar.TextSize = 12
	treatmentBar.TextXAlignment = Enum.TextXAlignment.Left
	treatmentBar.Text = "  No Pre-Battle Treatments active  •  Visit Shop & Eggs for boosts!"
	treatmentBar.ZIndex = 3
	treatmentBar.Parent = panel
	UIHelpers.MakeCorner(treatmentBar, 8)
	UIHelpers.MakeStroke(treatmentBar, Theme.Color.Outline, 1.8)

	local rosterScroll = Instance.new("ScrollingFrame")
	rosterScroll.Size = UDim2.new(1, -44, 1, -228)
	rosterScroll.Position = UDim2.fromOffset(22, 152)
	rosterScroll.BackgroundColor3 = Theme.Color.WoodPanelInset
	rosterScroll.BorderSizePixel = 0
	rosterScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rosterScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	rosterScroll.ScrollBarThickness = 6
	rosterScroll.ScrollBarImageColor3 = Theme.Color.Gold
	rosterScroll.ZIndex = 3
	rosterScroll.Parent = panel
	UIHelpers.MakeCorner(rosterScroll, 11)
	UIHelpers.MakeStroke(rosterScroll, Theme.Color.Outline, 2.2)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = rosterScroll

	local rosterLayout = Instance.new("UIListLayout")
	rosterLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rosterLayout.Padding = UDim.new(0, 8)
	rosterLayout.Parent = rosterScroll

	local sendBtn = UIHelpers.MakeButton({
		Name = "SendTeamBtn",
		Text = "ENTER COLOSSEUM!",
		Size = UDim2.new(1, -44, 0, 48),
		Position = UDim2.new(0, 22, 1, -66),
		Color = Theme.Color.Ribbon,
		TextSize = 18,
		CornerRadius = 12,
		Parent = panel,
	})

	function controller.Refresh(data: PlayerProfile?)
		cachedData = data or cachedData
		local profile = cachedData
		if not profile then
			return
		end

		local valid: { string } = {}
		for _, uid in selectedUids do
			if profile.Beasts[uid] then
				table.insert(valid, uid)
			end
		end
		selectedUids = valid
		if #selectedUids == 0 then
			for _, uid in profile.BattlePartyUids do
				if profile.Beasts[uid] and #selectedUids < 3 then
					table.insert(selectedUids, uid)
				end
			end
		end

		UIHelpers.ClearChildren(stageRow)
		for idx, st in Beasts.PvEStages do
			local cleared = (profile.HighestPvEStage or 0) >= idx
			local stars = if cleared then "★★★" else "☆☆☆"
			local stBtn = UIHelpers.MakeButton({
				Name = "Stage_" .. idx,
				Text = string.format("STAGE %d  %s\n%s", idx, stars, st.Name),
				Size = UDim2.new(1 / #Beasts.PvEStages, -6, 1, 0),
				Color = if selectedStage == idx then Theme.Color.Gold else Theme.Color.WoodDark,
				TextSize = 11,
				CornerRadius = 10,
				Parent = stageRow,
			})
			stBtn.LayoutOrder = idx
			stBtn.MouseButton1Click:Connect(function()
				selectedStage = idx
				controller.Refresh(nil)
			end)
		end

		local stageDef = Beasts.PvEStages[selectedStage]
		infoLabel.Text = string.format(
			"SQUAD (%d/3)   •   WIN: +%d Coins  •  +%d Fullness  •  +%d XP%s",
			#selectedUids,
			stageDef.RewardCoins,
			stageDef.RewardFullness,
			stageDef.RewardPlayerXP,
			if stageDef.DropsCatalyst then "  •  +1 ★ CATALYST!" else ""
		)

		local activeTreats = profile.ActiveTreatments or {}
		if #activeTreats > 0 then
			local parts: { string } = {}
			for _, tr in activeTreats do
				local def = ShopCatalog.Treatments[tr.TreatmentId]
				if def and tr.BattlesLeft > 0 then
					table.insert(parts, string.format("%s (%d left)", def.Name, tr.BattlesLeft))
				end
			end
			if #parts > 0 then
				treatmentBar.TextColor3 = Theme.Color.Success
				treatmentBar.Text = "  ACTIVE BOOSTS: " .. table.concat(parts, "  •  ")
			else
				treatmentBar.TextColor3 = Theme.Color.Cream
				treatmentBar.Text =
					"  No Pre-Battle Treatments active  •  Visit Shop & Eggs for boosts!"
			end
		else
			treatmentBar.TextColor3 = Theme.Color.Cream
			treatmentBar.Text =
				"  No Pre-Battle Treatments active  •  Visit Shop & Eggs for boosts!"
		end

		sendBtn.Text = string.format("ENTER COLOSSEUM WITH %d BEAST(S)!", #selectedUids)

		UIHelpers.ClearChildren(rosterScroll)
		local owned = UIHelpers.GetSortedOwnedBeasts(profile)
		for idx, beast in owned do
			local species = Beasts.Species[beast.SpeciesId]
			local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
			local chosenSlot = UIHelpers.FindInList(selectedUids, beast.Uid)

			local btn = UIHelpers.MakeButton({
				Name = "Pick_" .. beast.Uid,
				Text = string.format(
					"%s  %s [%s]  Lv.%d  (Full %d/%d)  •  HP %.1f  ATK %.1f  SPD %.1f",
					if chosenSlot then string.format("[SLOT %d]", chosenSlot) else "[+ ADD]",
					beast.Nickname or species.Name,
					species.Element,
					beast.Level,
					beast.Fullness,
					fullNext,
					beast.Stats.HP,
					beast.Stats.ATK,
					beast.Stats.SPD
				),
				Size = UDim2.new(1, -4, 0, 50),
				Color = if chosenSlot then Theme.Color.Leaf else Theme.Color.WoodDark,
				TextSize = 12,
				CornerRadius = 10,
				Parent = rosterScroll,
			})
			btn.LayoutOrder = idx
			btn.MouseButton1Click:Connect(function()
				local existingIdx = UIHelpers.FindInList(selectedUids, beast.Uid)
				if existingIdx then
					table.remove(selectedUids, existingIdx)
				elseif #selectedUids < 3 then
					table.insert(selectedUids, beast.Uid)
				else
					Motion.ShakeHorizontal(btn)
					showToast("Max 3 beasts per 3v3 squad! Click a selected beast to swap.")
				end
				controller.Refresh(nil)
			end)
		end
	end

	sendBtn.MouseButton1Click:Connect(function()
		if #selectedUids == 0 then
			Motion.ShakeHorizontal(sendBtn)
			showToast("Choose at least 1 beast to send!")
			return
		end
		local res = Remotes.GetFunction(Remotes.Functions.StartPvEBattle)
			:InvokeServer(selectedStage, selectedUids)
		if res and not res.Ok then
			Motion.ShakeHorizontal(sendBtn)
			showToast(res.Message or "Could not start battle.")
		end
	end)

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

return TeamSelectModal
