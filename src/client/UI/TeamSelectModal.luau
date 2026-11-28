--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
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
		Size = UDim2.fromScale(0.66, 0.76),
		Position = UDim2.fromScale(0.5, 0.5),
		AccentColor = UIHelpers.Theme.Crimson,
		MinSize = Vector2.new(500, 400),
		MaxSize = Vector2.new(640, 470),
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
	title.Text = "GRAND COLOSSEUM — 3v3 SQUAD"
	title.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseTeam",
		Text = "X",
		Size = UDim2.fromOffset(34, 34),
		Position = UDim2.new(1, -46, 0, 12),
		Color = UIHelpers.Theme.Crimson,
		TextSize = 15,
		Parent = panel,
	})

	local stageRow = Instance.new("Frame")
	stageRow.Size = UDim2.new(1, -36, 0, 50)
	stageRow.Position = UDim2.fromOffset(18, 52)
	stageRow.BackgroundTransparency = 1
	stageRow.Parent = panel

	local stageLayout = Instance.new("UIListLayout")
	stageLayout.FillDirection = Enum.FillDirection.Horizontal
	stageLayout.Padding = UDim.new(0, 8)
	stageLayout.Parent = stageRow

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(1, -36, 0, 20)
	infoLabel.Position = UDim2.fromOffset(18, 108)
	infoLabel.BackgroundTransparency = 1
	infoLabel.TextColor3 = UIHelpers.Theme.Gold
	infoLabel.Font = Enum.Font.GothamBold
	infoLabel.TextSize = 12
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.Parent = panel

	local treatmentBar = Instance.new("TextLabel")
	treatmentBar.Name = "ActiveTreatmentsBar"
	treatmentBar.Size = UDim2.new(1, -36, 0, 22)
	treatmentBar.Position = UDim2.fromOffset(18, 130)
	treatmentBar.BackgroundColor3 = Color3.fromRGB(24, 32, 50)
	treatmentBar.TextColor3 = UIHelpers.Theme.TextMuted
	treatmentBar.Font = Enum.Font.GothamBold
	treatmentBar.TextSize = 11
	treatmentBar.TextXAlignment = Enum.TextXAlignment.Left
	treatmentBar.Text = "  No Pre-Battle Treatments active  •  Visit Shop & Eggs for boosts!"
	treatmentBar.Parent = panel
	UIHelpers.MakeCorner(treatmentBar, 7)

	local rosterScroll = Instance.new("ScrollingFrame")
	rosterScroll.Size = UDim2.new(1, -36, 1, -226)
	rosterScroll.Position = UDim2.fromOffset(18, 156)
	rosterScroll.BackgroundColor3 = UIHelpers.Theme.BgDeep
	rosterScroll.BorderSizePixel = 0
	rosterScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rosterScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	rosterScroll.ScrollBarThickness = 5
	rosterScroll.Parent = panel
	UIHelpers.MakeCorner(rosterScroll, 10)
	UIHelpers.MakeStroke(rosterScroll, UIHelpers.Theme.BorderSubtle, 1, 0.45)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 8)
	pad.Parent = rosterScroll

	local rosterLayout = Instance.new("UIListLayout")
	rosterLayout.Padding = UDim.new(0, 8)
	rosterLayout.Parent = rosterScroll

	local sendBtn = UIHelpers.MakeButton({
		Name = "SendTeamBtn",
		Text = "ENTER COLOSSEUM!",
		Size = UDim2.new(1, -36, 0, 48),
		Position = UDim2.new(0, 18, 1, -60),
		Color = UIHelpers.Theme.Crimson,
		TextSize = 17,
		CornerRadius = 12,
		Parent = panel,
	})

	local controller = {}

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
			local stBtn = UIHelpers.MakeButton({
				Name = "Stage_" .. idx,
				Text = string.format("STAGE %d\n%s", idx, st.Name),
				Size = UDim2.new(1 / #Beasts.PvEStages, -6, 1, 0),
				Color = if selectedStage == idx
					then UIHelpers.Theme.Amber
					else Color3.fromRGB(46, 54, 74),
				TextSize = 11,
				CornerRadius = 10,
				Parent = stageRow,
			})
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
				treatmentBar.TextColor3 = UIHelpers.Theme.Emerald
				treatmentBar.Text = "  ACTIVE BOOSTS: " .. table.concat(parts, "  •  ")
			else
				treatmentBar.TextColor3 = UIHelpers.Theme.TextMuted
				treatmentBar.Text =
					"  No Pre-Battle Treatments active  •  Visit Shop & Eggs for boosts!"
			end
		else
			treatmentBar.TextColor3 = UIHelpers.Theme.TextMuted
			treatmentBar.Text =
				"  No Pre-Battle Treatments active  •  Visit Shop & Eggs for boosts!"
		end

		sendBtn.Text = string.format("ENTER COLOSSEUM WITH %d BEAST(S)!", #selectedUids)

		UIHelpers.ClearChildren(rosterScroll)
		local owned = UIHelpers.GetSortedOwnedBeasts(profile)
		for _, beast in owned do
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
				Color = if chosenSlot then UIHelpers.Theme.Emerald else Color3.fromRGB(40, 48, 68),
				TextSize = 12,
				CornerRadius = 10,
				Parent = rosterScroll,
			})
			btn.MouseButton1Click:Connect(function()
				local existingIdx = UIHelpers.FindInList(selectedUids, beast.Uid)
				if existingIdx then
					table.remove(selectedUids, existingIdx)
				elseif #selectedUids < 3 then
					table.insert(selectedUids, beast.Uid)
				else
					showToast("Max 3 beasts per 3v3 squad! Click a selected beast to swap.")
				end
				controller.Refresh(nil)
			end)
		end
	end

	sendBtn.MouseButton1Click:Connect(function()
		if #selectedUids == 0 then
			showToast("Choose at least 1 beast to send!")
			return
		end
		local res = Remotes.GetFunction(Remotes.Functions.StartPvEBattle)
			:InvokeServer(selectedStage, selectedUids)
		if res and not res.Ok then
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

	closeBtn.MouseButton1Click:Connect(function()
		controller.SetVisible(false)
	end)

	return controller
end

return TeamSelectModal
