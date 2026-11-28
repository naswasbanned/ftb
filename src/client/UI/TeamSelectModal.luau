--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile

local TeamSelectModal = {}

function TeamSelectModal.Create(screen: ScreenGui, showToast: (string) -> ())
	local selectedStage = 1
	local selectedUids: { string } = {}
	local cachedData: PlayerProfile? = nil

	local panel = Instance.new("Frame")
	panel.Name = "TeamSelectPanel"
	panel.Size = UDim2.fromOffset(620, 440)
	panel.Position = UDim2.new(0.5, -310, 0.5, -220)
	panel.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	panel.Visible = false
	panel.Parent = screen
	UIHelpers.MakeCorner(panel, 14)
	UIHelpers.MakeStroke(panel, Color3.fromRGB(224, 72, 82), 2)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -60, 0, 30)
	title.Position = UDim2.fromOffset(14, 10)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "3v3 Battle Setup — Choose Your Beasts to Send"
	title.Parent = panel

	local closeBtn = UIHelpers.MakeButton({
		Name = "CloseTeam",
		Text = "X",
		Size = UDim2.fromOffset(32, 30),
		Position = UDim2.new(1, -44, 0, 10),
		Color = Color3.fromRGB(165, 56, 56),
		Parent = panel,
	})
	closeBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)

	local stageRow = Instance.new("Frame")
	stageRow.Size = UDim2.new(1, -28, 0, 46)
	stageRow.Position = UDim2.fromOffset(14, 46)
	stageRow.BackgroundTransparency = 1
	stageRow.Parent = panel

	local stageLayout = Instance.new("UIListLayout")
	stageLayout.FillDirection = Enum.FillDirection.Horizontal
	stageLayout.Padding = UDim.new(0, 6)
	stageLayout.Parent = stageRow

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(1, -28, 0, 22)
	infoLabel.Position = UDim2.fromOffset(14, 98)
	infoLabel.BackgroundTransparency = 1
	infoLabel.TextColor3 = Color3.fromRGB(210, 224, 245)
	infoLabel.Font = Enum.Font.GothamMedium
	infoLabel.TextSize = 12
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.Parent = panel

	local rosterScroll = Instance.new("ScrollingFrame")
	rosterScroll.Size = UDim2.new(1, -28, 0, 252)
	rosterScroll.Position = UDim2.fromOffset(14, 124)
	rosterScroll.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	rosterScroll.BorderSizePixel = 0
	rosterScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rosterScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	rosterScroll.Parent = panel
	UIHelpers.MakeCorner(rosterScroll, 8)

	local rosterLayout = Instance.new("UIListLayout")
	rosterLayout.Padding = UDim.new(0, 6)
	rosterLayout.Parent = rosterScroll

	local sendBtn = UIHelpers.MakeButton({
		Name = "SendTeamBtn",
		Text = "Enter 3v3 Battle!",
		Size = UDim2.new(1, -28, 0, 44),
		Position = UDim2.new(0, 14, 1, -54),
		Color = Color3.fromRGB(218, 64, 74),
		TextSize = 16,
		Parent = panel,
	})

	local controller = {}

	function controller.Refresh(data: PlayerProfile?)
		cachedData = data or cachedData
		local profile = cachedData
		if not profile then
			return
		end

		-- Clean invalid UIDs and auto-populate up to 3 owned beasts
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
				Text = string.format("Stage %d\n%s", idx, st.Name),
				Size = UDim2.new(1 / #Beasts.PvEStages, -4, 1, 0),
				Color = if selectedStage == idx
					then Color3.fromRGB(235, 134, 38)
					else Color3.fromRGB(48, 54, 72),
				TextSize = 11,
				Parent = stageRow,
			})
			stBtn.MouseButton1Click:Connect(function()
				selectedStage = idx
				controller.Refresh(nil)
			end)
		end

		local stageDef = Beasts.PvEStages[selectedStage]
		infoLabel.Text = string.format(
			"Squad (%d/3) | Win: +%d Coins, +%d Fullness, +%d Player XP | Shared Turn Energy: 5",
			#selectedUids,
			stageDef.RewardCoins,
			stageDef.RewardFullness,
			stageDef.RewardPlayerXP
		)
		sendBtn.Text = string.format("Send %d Beast(s) to Battle!", #selectedUids)

		UIHelpers.ClearChildren(rosterScroll)
		local owned = UIHelpers.GetSortedOwnedBeasts(profile)
		for _, beast in owned do
			local species = Beasts.Species[beast.SpeciesId]
			local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
			local chosenSlot = UIHelpers.FindInList(selectedUids, beast.Uid)

			local btn = UIHelpers.MakeButton({
				Name = "Pick_" .. beast.Uid,
				Text = string.format(
					"%s %s [%s] Lv.%d (Full %d/%d) | HP:%.1f ATK:%.1f SPD:%.1f",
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
				Size = UDim2.new(1, -12, 0, 48),
				Color = if chosenSlot
					then Color3.fromRGB(46, 146, 92)
					else Color3.fromRGB(40, 46, 64),
				TextSize = 12,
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
		panel.Visible = visible
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	return controller
end

return TeamSelectModal
