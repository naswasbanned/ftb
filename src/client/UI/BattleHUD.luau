--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Moves = require(Shared:WaitForChild("Data"):WaitForChild("Moves") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type BattleState = Types.BattleState
type BattleFighter = Types.BattleFighter
type TurnEvent = Types.TurnEvent

local BattleHUD = {}

function BattleHUD.Create(
	screen: ScreenGui,
	showToast: (string) -> (),
	onSelectionChanged: (number, number) -> (),
	onSpeedChanged: (number) -> ()
)
	local currentState: BattleState? = nil
	local selectedAllySlot = 1
	local selectedEnemyTarget = 1
	local speedMult = 1
	local turnSecondsLeft = 30
	local lastTurnNumber = 0

	-- Open-viewport container: keeps the center 3D Battle Arena unobstructed!
	local root = Instance.new("Frame")
	root.Name = "BattleHUD"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = screen

	-- Top Banner: Team Turn, Shared 5 Energy Bar, 30s Timer & Live Ticker
	local topBox = Instance.new("Frame")
	topBox.Size = UDim2.fromOffset(620, 96)
	topBox.Position = UDim2.new(0.5, -310, 0, 10)
	topBox.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	topBox.BackgroundTransparency = 0.16
	topBox.Parent = root
	UIHelpers.MakeCorner(topBox, 12)
	UIHelpers.MakeStroke(topBox, Color3.fromRGB(235, 148, 52), 1.5)

	local bannerLbl = Instance.new("TextLabel")
	bannerLbl.Size = UDim2.new(1, -110, 0, 24)
	bannerLbl.Position = UDim2.fromOffset(12, 5)
	bannerLbl.BackgroundTransparency = 1
	bannerLbl.TextColor3 = Color3.fromRGB(255, 232, 126)
	bannerLbl.Font = Enum.Font.GothamBold
	bannerLbl.TextSize = 15
	bannerLbl.TextXAlignment = Enum.TextXAlignment.Left
	bannerLbl.Text = "Turn 1 — YOUR TEAM TURN"
	bannerLbl.Parent = topBox

	local timerLbl = Instance.new("TextLabel")
	timerLbl.Size = UDim2.fromOffset(92, 24)
	timerLbl.Position = UDim2.new(1, -102, 0, 5)
	timerLbl.BackgroundColor3 = Color3.fromRGB(42, 48, 66)
	timerLbl.TextColor3 = Color3.fromRGB(255, 224, 118)
	timerLbl.Font = Enum.Font.GothamBlack
	timerLbl.TextSize = 13
	timerLbl.Text = "30s"
	timerLbl.Parent = topBox
	UIHelpers.MakeCorner(timerLbl, 6)

	local energyBox = Instance.new("Frame")
	energyBox.Size = UDim2.new(1, -24, 0, 18)
	energyBox.Position = UDim2.fromOffset(12, 33)
	energyBox.BackgroundTransparency = 1
	energyBox.Parent = topBox

	local tickerLbl = Instance.new("TextLabel")
	tickerLbl.Size = UDim2.new(1, -24, 0, 36)
	tickerLbl.Position = UDim2.fromOffset(12, 56)
	tickerLbl.BackgroundTransparency = 1
	tickerLbl.TextColor3 = Color3.fromRGB(220, 234, 250)
	tickerLbl.Font = Enum.Font.GothamMedium
	tickerLbl.TextSize = 12
	tickerLbl.TextWrapped = true
	tickerLbl.Text =
		"Pick one of your READY beasts (left), click an Enemy (right), spend Shared Energy, then End Turn!"
	tickerLbl.Parent = topBox

	-- Left Edge: Your Team (clickable to pick which READY beast acts!)
	local leftCol = Instance.new("Frame")
	leftCol.Size = UDim2.fromOffset(228, 238)
	leftCol.Position = UDim2.new(0, 14, 0.5, -135)
	leftCol.BackgroundTransparency = 1
	leftCol.Parent = root

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.Padding = UDim.new(0, 8)
	leftLayout.Parent = leftCol

	-- Right Edge: Enemy Team (clickable to set TARGET!)
	local rightCol = Instance.new("Frame")
	rightCol.Size = UDim2.fromOffset(228, 238)
	rightCol.Position = UDim2.new(1, -242, 0.5, -135)
	rightCol.BackgroundTransparency = 1
	rightCol.Parent = root

	local rightLayout = Instance.new("UIListLayout")
	rightLayout.Padding = UDim.new(0, 8)
	rightLayout.Parent = rightCol

	-- Bottom Action Dock
	local bottomDock = Instance.new("Frame")
	bottomDock.Size = UDim2.fromOffset(700, 128)
	bottomDock.Position = UDim2.new(0.5, -350, 1, -138)
	bottomDock.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	bottomDock.BackgroundTransparency = 0.14
	bottomDock.Parent = root
	UIHelpers.MakeCorner(bottomDock, 14)
	UIHelpers.MakeStroke(bottomDock, Color3.fromRGB(70, 84, 112), 1.5)

	local moveRow = Instance.new("Frame")
	moveRow.Size = UDim2.new(1, -20, 0, 68)
	moveRow.Position = UDim2.fromOffset(10, 10)
	moveRow.BackgroundTransparency = 1
	moveRow.Parent = bottomDock

	local moveLayout = Instance.new("UIListLayout")
	moveLayout.FillDirection = Enum.FillDirection.Horizontal
	moveLayout.Padding = UDim.new(0, 6)
	moveLayout.Parent = moveRow

	local endTurnBtn = UIHelpers.MakeButton({
		Name = "EndTurnBtn",
		Text = "END TURN >>",
		Size = UDim2.fromOffset(165, 36),
		Position = UDim2.fromOffset(10, 84),
		Color = Color3.fromRGB(52, 178, 104),
		TextSize = 14,
		Parent = bottomDock,
	})

	local autoBtn = UIHelpers.MakeButton({
		Name = "AutoToggle",
		Text = "Mode: MANUAL",
		Size = UDim2.fromOffset(145, 36),
		Position = UDim2.fromOffset(183, 84),
		Color = Color3.fromRGB(72, 116, 212),
		TextSize = 13,
		Parent = bottomDock,
	})

	local speedBtn = UIHelpers.MakeButton({
		Name = "SpeedToggle",
		Text = "Speed: 1x",
		Size = UDim2.fromOffset(105, 36),
		Position = UDim2.fromOffset(336, 84),
		Color = Color3.fromRGB(58, 68, 92),
		TextSize = 13,
		Parent = bottomDock,
	})

	local forfeitBtn = UIHelpers.MakeButton({
		Name = "ForfeitBtn",
		Text = "Forfeit",
		Size = UDim2.fromOffset(100, 36),
		Position = UDim2.new(1, -110, 0, 84),
		Color = Color3.fromRGB(156, 54, 54),
		TextSize = 13,
		Parent = bottomDock,
	})

	-- Client visual countdown tick for the 30-second turn timer
	task.spawn(function()
		while true do
			task.wait(1)
			if
				root.Visible
				and currentState
				and not currentState.Finished
				and currentState.ActiveSide == "Player"
			then
				turnSecondsLeft = math.max(0, turnSecondsLeft - 1)
				timerLbl.Text = string.format("%ds", turnSecondsLeft)
				timerLbl.TextColor3 = if turnSecondsLeft <= 8
					then Color3.fromRGB(255, 84, 84)
					else Color3.fromRGB(255, 224, 118)
			end
		end
	end)

	local controller = {}

	local function buildMiniCard(
		fighter: BattleFighter,
		parent: Instance,
		isSelectedAlly: boolean,
		isTarget: boolean,
		onClick: (() -> ())?
	)
		local canClick = onClick ~= nil and fighter.HP > 0
		local card = Instance.new("TextButton")
		card.Size = UDim2.new(1, 0, 0, 72)
		card.Text = ""
		card.AutoButtonColor = canClick
		card.BackgroundColor3 = if fighter.HP <= 0
			then Color3.fromRGB(28, 28, 34)
			elseif fighter.Side == "Player" and fighter.HasActedThisTurn then Color3.fromRGB(
				30,
				34,
				44
			)
			elseif isSelectedAlly then Color3.fromRGB(32, 78, 54)
			elseif isTarget then Color3.fromRGB(84, 34, 42)
			else Color3.fromRGB(20, 24, 36)
		card.BackgroundTransparency = if fighter.HP <= 0 then 0.38 else 0.14
		card.Parent = parent
		UIHelpers.MakeCorner(card, 10)

		if isSelectedAlly and not fighter.HasActedThisTurn and fighter.HP > 0 then
			UIHelpers.MakeStroke(card, Color3.fromRGB(76, 242, 146), 2)
		elseif isTarget and fighter.HP > 0 then
			UIHelpers.MakeStroke(card, Color3.fromRGB(255, 72, 84), 2)
		end

		local badge = if fighter.HP <= 0
			then "[KO]"
			elseif fighter.Side == "Player" and fighter.HasActedThisTurn then "[DONE]"
			elseif isSelectedAlly then "[READY]"
			elseif isTarget then "[TGT]"
			elseif fighter.Side == "Player" then "[READY]"
			else ""

		local head = Instance.new("TextLabel")
		head.Size = UDim2.new(1, -12, 0, 18)
		head.Position = UDim2.fromOffset(6, 5)
		head.BackgroundTransparency = 1
		head.TextColor3 = if fighter.HP <= 0
				or (fighter.Side == "Player" and fighter.HasActedThisTurn)
			then Color3.fromRGB(142, 148, 162)
			else Color3.fromRGB(255, 255, 255)
		head.Font = Enum.Font.GothamBold
		head.TextSize = 12
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.Text = string.format("%s Lv.%d %s", fighter.Name, fighter.Level, badge)
		head.Parent = card

		UIHelpers.MakeProgressBar(
			card,
			UDim2.new(1, -12, 0, 16),
			UDim2.fromOffset(6, 26),
			fighter.HP / math.max(1, fighter.MaxHP),
			if fighter.Side == "Player"
				then Color3.fromRGB(72, 204, 122)
				else Color3.fromRGB(228, 72, 82),
			string.format("HP %d/%d", fighter.HP, fighter.MaxHP)
		)

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -12, 0, 18)
		sub.Position = UDim2.fromOffset(6, 48)
		sub.BackgroundTransparency = 1
		sub.TextColor3 = Color3.fromRGB(190, 206, 232)
		sub.Font = Enum.Font.GothamMedium
		sub.TextSize = 11
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Text = if fighter.Side == "Player"
			then string.format(
				"%s | %s",
				fighter.Element,
				if fighter.HasActedThisTurn then "Used 1/1 Move" else "Click to Command"
			)
			else string.format("%s | Click to Target", fighter.Element)
		sub.Parent = card

		if canClick and onClick then
			card.MouseButton1Click:Connect(onClick)
		end
	end

	function controller.GetSelections(): (number, number)
		return selectedAllySlot, selectedEnemyTarget
	end

	function controller.SetSelectedAlly(slotIdx: number)
		if
			currentState
			and currentState.PlayerTeam[slotIdx]
			and currentState.PlayerTeam[slotIdx].HP > 0
		then
			selectedAllySlot = slotIdx
			onSelectionChanged(selectedAllySlot, selectedEnemyTarget)
			controller.Refresh(currentState)
		end
	end

	function controller.SetSelectedTarget(slotIdx: number)
		if
			currentState
			and currentState.EnemyTeam[slotIdx]
			and currentState.EnemyTeam[slotIdx].HP > 0
		then
			selectedEnemyTarget = slotIdx
			onSelectionChanged(selectedAllySlot, selectedEnemyTarget)
			controller.Refresh(currentState)
		end
	end

	function controller.SetTicker(text: string)
		tickerLbl.Text = text
	end

	function controller.Refresh(state: BattleState)
		currentState = state
		root.Visible = true

		if state.TurnNumber ~= lastTurnNumber then
			lastTurnNumber = state.TurnNumber
			turnSecondsLeft = state.TurnDurationSeconds
			timerLbl.Text = string.format("%ds", turnSecondsLeft)
		end

		-- Auto-pick an alive un-acted ally if current selection already acted or is KO
		local curAlly = state.PlayerTeam[selectedAllySlot]
		if not curAlly or curAlly.HP <= 0 or curAlly.HasActedThisTurn then
			for i, ally in state.PlayerTeam do
				if ally.HP > 0 and not ally.HasActedThisTurn then
					selectedAllySlot = i
					break
				end
			end
		end

		if
			not state.EnemyTeam[selectedEnemyTarget]
			or state.EnemyTeam[selectedEnemyTarget].HP <= 0
		then
			for i, foe in state.EnemyTeam do
				if foe.HP > 0 then
					selectedEnemyTarget = i
					break
				end
			end
		end

		local activeAlly = state.PlayerTeam[selectedAllySlot]

		bannerLbl.Text = if state.Finished
			then string.format("Turn %d — %s Victory!", state.TurnNumber, tostring(state.Winner))
			elseif state.ActiveSide == "Player" and activeAlly then string.format(
				"Turn %d (YOUR TURN) — Commanding: %s",
				state.TurnNumber,
				activeAlly.Name
			)
			else string.format("Turn %d — Enemy Team Turn...", state.TurnNumber)

		UIHelpers.ClearChildren(energyBox)
		UIHelpers.MakeProgressBar(
			energyBox,
			UDim2.fromScale(1, 1),
			UDim2.fromOffset(0, 0),
			state.TeamEnergy / math.max(1, state.MaxTeamEnergy),
			Color3.fromRGB(64, 178, 255),
			string.format("SHARED TEAM ENERGY: %d / %d", state.TeamEnergy, state.MaxTeamEnergy)
		)

		UIHelpers.ClearChildren(leftCol)
		for idx, f in state.PlayerTeam do
			local isSelected = (selectedAllySlot == idx)
			buildMiniCard(f, leftCol, isSelected, false, function()
				controller.SetSelectedAlly(idx)
			end)
		end

		UIHelpers.ClearChildren(rightCol)
		for idx, f in state.EnemyTeam do
			local isTarget = (selectedEnemyTarget == idx)
			buildMiniCard(f, rightCol, false, isTarget, function()
				controller.SetSelectedTarget(idx)
			end)
		end

		autoBtn.Text = if state.AutoEnabled then "Mode: AUTO (ON)" else "Mode: MANUAL"
		autoBtn.BackgroundColor3 = if state.AutoEnabled
			then Color3.fromRGB(56, 178, 108)
			else Color3.fromRGB(72, 116, 212)

		UIHelpers.ClearChildren(moveRow)
		if activeAlly and not state.Finished and state.ActiveSide == "Player" then
			for slot, moveInst in activeAlly.Moves do
				local def = Moves[moveInst.MoveId]
				local elem = moveInst.OverrideElement or def.Element
				local ec = Elements.Colors[elem] or { 90, 140, 220 }
				local canAct = not activeAlly.HasActedThisTurn
					and (state.TeamEnergy >= def.EnergyCost)
					and activeAlly.HP > 0

				local btn = UIHelpers.MakeButton({
					Name = "Move_" .. slot,
					Text = string.format(
						"%s [%s]\nCost:%dE | Pwr:%d",
						def.Name,
						elem,
						def.EnergyCost,
						def.Power
					),
					Size = UDim2.new(0.25, -5, 1, 0),
					Color = if canAct
						then Color3.fromRGB(
							math.floor(ec[1] * 0.55),
							math.floor(ec[2] * 0.55),
							math.floor(ec[3] * 0.55)
						)
						else Color3.fromRGB(50, 54, 64),
					TextSize = 12,
					Parent = moveRow,
				})
				if canAct then
					UIHelpers.MakeStroke(btn, Color3.fromRGB(ec[1], ec[2], ec[3]), 1.5)
				end

				btn.MouseButton1Click:Connect(function()
					if
						currentState
						and not currentState.Finished
						and not currentState.AutoEnabled
					then
						local res = Remotes.GetFunction(Remotes.Functions.SubmitBattleAction)
							:InvokeServer({
								Type = "Move",
								ActorSlot = selectedAllySlot,
								MoveSlot = slot,
								TargetIndex = selectedEnemyTarget,
							})
						if res and not res.Ok and res.Message then
							showToast(res.Message)
						end
					end
				end)
			end
		end
	end

	function controller.SetVisible(visible: boolean)
		root.Visible = visible
		if not visible then
			currentState = nil
			lastTurnNumber = 0
		end
	end

	endTurnBtn.MouseButton1Click:Connect(function()
		if currentState and not currentState.Finished and not currentState.AutoEnabled then
			Remotes.GetFunction(Remotes.Functions.SubmitBattleAction)
				:InvokeServer({ Type = "EndTurn" })
		end
	end)

	autoBtn.MouseButton1Click:Connect(function()
		if not currentState or currentState.Finished then
			return
		end
		local res = Remotes.GetFunction(Remotes.Functions.ToggleBattleAuto)
			:InvokeServer(not currentState.AutoEnabled)
		if res and res.Ok and currentState then
			currentState.AutoEnabled = res.AutoEnabled
			controller.Refresh(currentState)
		end
	end)

	speedBtn.MouseButton1Click:Connect(function()
		speedMult = if speedMult == 1 then 2 else 1
		speedBtn.Text = string.format("Speed: %dx", speedMult)
		speedBtn.BackgroundColor3 = if speedMult == 2
			then Color3.fromRGB(218, 134, 42)
			else Color3.fromRGB(58, 68, 92)
		onSpeedChanged(speedMult)
	end)

	forfeitBtn.MouseButton1Click:Connect(function()
		if currentState and not currentState.Finished then
			Remotes.GetFunction(Remotes.Functions.SubmitBattleAction)
				:InvokeServer({ Type = "Forfeit" })
		end
	end)

	function controller.FormatEvents(events: { TurnEvent }): string
		local lines: { string } = {}
		local startIdx = math.max(1, #events - 1)
		for i = startIdx, #events do
			table.insert(lines, "• " .. events[i].Message)
		end
		return table.concat(lines, "\n")
	end

	return controller
end

return BattleHUD
