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
	panel.Size = UDim2.fromOffset(600, 440)
	panel.Position = UDim2.new(0.5, -300, 0.5, -220)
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
	title.Text = "3v3 Arena Setup — Choose Your Beasts to Send"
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
	stageRow.Size = UDim2.new(1, -28, 0, 42)
	stageRow.Position = UDim2.fromOffset(14, 48)
	stageRow.BackgroundTransparency = 1
	stageRow.Parent = panel

	local stageLayout = Instance.new("UIListLayout")
	stageLayout.FillDirection = Enum.FillDirection.Horizontal
	stageLayout.Padding = UDim.new(0, 6)
	stageLayout.Parent = stageRow

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(1, -28, 0, 22)
	infoLabel.Position = UDim2.fromOffset(14, 96)
	infoLabel.BackgroundTransparency = 1
	infoLabel.TextColor3 = Color3.fromRGB(210, 224, 245)
	infoLabel.Font = Enum.Font.GothamMedium
	infoLabel.TextSize = 13
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.Parent = panel

	local rosterScroll = Instance.new("ScrollingFrame")
	rosterScroll.Size = UDim2.new(1, -28, 0, 254)
	rosterScroll.Position = UDim2.fromOffset(14, 122)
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
		Text = "Send Team to 3v3 Battle!",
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
				Text = string.format("Stage %d: %s", idx, st.Name),
				Size = UDim2.new(1 / #Beasts.PvEStages, -4, 1, 0),
				Color = if selectedStage == idx
					then Color3.fromRGB(235, 134, 38)
					else Color3.fromRGB(48, 54, 72),
				TextSize = 12,
				Parent = stageRow,
			})
			stBtn.MouseButton1Click:Connect(function()
				selectedStage = idx
				controller.Refresh(nil)
			end)
		end

		local stageDef = Beasts.PvEStages[selectedStage]
		infoLabel.Text = string.format(
			"Selected Squad (%d / 3)  |  Win Reward: +%d Coins, +%d XP per beast",
			#selectedUids,
			stageDef.RewardCoins,
			stageDef.RewardXP
		)
		sendBtn.Text = string.format("Enter 3D Arena with %d Beast(s)!", #selectedUids)

		UIHelpers.ClearChildren(rosterScroll)
		local owned = UIHelpers.GetSortedOwnedBeasts(profile)
		for _, beast in owned do
			local species = Beasts.Species[beast.SpeciesId]
			local xpNext = Beasts.GetXPToNextLevel(beast.Level)
			local chosenSlot = UIHelpers.FindInList(selectedUids, beast.Uid)

			local btn = UIHelpers.MakeButton({
				Name = "Pick_" .. beast.Uid,
				Text = string.format(
					"%s %s [%s] Lv.%d (XP %d/%d) | HP:%d ATK:%d SPD:%d",
					if chosenSlot then string.format("[SLOT %d]", chosenSlot) else "[+ ADD]",
					beast.Nickname or species.Name,
					species.Element,
					beast.Level,
					beast.XP,
					xpNext,
					beast.Stats.HP,
					beast.Stats.ATK,
					beast.Stats.SPD
				),
				Size = UDim2.new(1, -12, 0, 48),
				Color = if chosenSlot
					then Color3.fromRGB(46, 146, 92)
					else Color3.fromRGB(40, 46, 64),
				TextSize = 13,
				Parent = rosterScroll,
			})
			btn.MouseButton1Click:Connect(function()
				local existingIdx = UIHelpers.FindInList(selectedUids, beast.Uid)
				if existingIdx then
					table.remove(selectedUids, existingIdx)
				elseif #selectedUids < 3 then
					table.insert(selectedUids, beast.Uid)
				else
					showToast(
						"Max 3 beasts per 3v3 team! Click a selected beast to remove it first."
					)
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
			showToast(res.Message or "Could not start 3v3 battle.")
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
