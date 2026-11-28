--!strict
-- Cartoon Medieval 3v3 Battle HUD (per design.md §5.4 & §8)
-- Open center viewport so all 6 3D beasts stay 100% unoccluded!

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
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

	local root = Instance.new("Frame")
	root.Name = "BattleHUD"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = screen

	-- Top Wooden Colosseum Banner + 5 Glowing Cyan Energy Gems + Round Timer Plaque
	local topBox = Instance.new("Frame")
	topBox.AnchorPoint = Vector2.new(0.5, 0)
	topBox.Size = UDim2.fromOffset(630, 106)
	topBox.Position = UDim2.new(0.5, 0, 0, 10)
	topBox.BackgroundColor3 = Theme.Color.WoodMid
	topBox.BorderSizePixel = 0
	topBox.Parent = root
	UIHelpers.MakeCorner(topBox, 14)
	UIHelpers.MakeGradient(topBox, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(topBox, Theme.Color.Outline, 3)

	local bannerLbl = Instance.new("TextLabel")
	bannerLbl.Size = UDim2.new(1, -110, 0, 26)
	bannerLbl.Position = UDim2.fromOffset(16, 6)
	bannerLbl.BackgroundTransparency = 1
	bannerLbl.TextSize = 18
	bannerLbl.TextXAlignment = Enum.TextXAlignment.Left
	bannerLbl.Text = "TURN 1  •  YOUR TEAM TURN"
	bannerLbl.Parent = topBox
	UIHelpers.ApplyGoldTitle(bannerLbl)

	local timerBadge = Instance.new("TextLabel")
	timerBadge.Size = UDim2.fromOffset(74, 28)
	timerBadge.Position = UDim2.new(1, -86, 0, 6)
	timerBadge.BackgroundColor3 = Theme.Color.Ribbon
	timerBadge.TextColor3 = Theme.Color.Cream
	timerBadge.Font = Theme.Font.Body
	timerBadge.TextSize = 15
	timerBadge.Text = "30s"
	timerBadge.Parent = topBox
	UIHelpers.MakeCorner(timerBadge, 9)
	UIHelpers.MakeStroke(timerBadge, Theme.Color.Outline, 2.2)
	UIHelpers.OutlineText(timerBadge, 1.5)

	local orbRow = Instance.new("Frame")
	orbRow.Size = UDim2.new(1, -32, 0, 24)
	orbRow.Position = UDim2.fromOffset(16, 36)
	orbRow.BackgroundTransparency = 1
	orbRow.Parent = topBox

	local orbLayout = Instance.new("UIListLayout")
	orbLayout.FillDirection = Enum.FillDirection.Horizontal
	orbLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	orbLayout.Padding = UDim.new(0, 8)
	orbLayout.Parent = orbRow

	local tickerLbl = Instance.new("TextLabel")
	tickerLbl.Size = UDim2.new(1, -32, 0, 34)
	tickerLbl.Position = UDim2.fromOffset(16, 65)
	tickerLbl.BackgroundTransparency = 1
	tickerLbl.TextColor3 = Theme.Color.Cream
	tickerLbl.Font = Theme.Font.Body
	tickerLbl.TextSize = 12
	tickerLbl.TextWrapped = true
	tickerLbl.Text =
		"Command READY beasts (left), tap an Enemy (right or 3D), spend Energy, then End Turn!"
	tickerLbl.Parent = topBox
	UIHelpers.OutlineText(tickerLbl, 1.4)

	-- Left Edge: Player 3-Beast Team Strip
	local leftCol = Instance.new("Frame")
	leftCol.Size = UDim2.fromOffset(238, 250)
	leftCol.AnchorPoint = Vector2.new(0, 0.5)
	leftCol.Position = UDim2.new(0, 14, 0.5, -18)
	leftCol.BackgroundTransparency = 1
	leftCol.Parent = root

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.Padding = UDim.new(0, 8)
	leftLayout.Parent = leftCol

	-- Right Edge: Enemy 3-Beast Team Strip
	local rightCol = Instance.new("Frame")
	rightCol.Size = UDim2.fromOffset(238, 250)
	rightCol.AnchorPoint = Vector2.new(1, 0.5)
	rightCol.Position = UDim2.new(1, -14, 0.5, -18)
	rightCol.BackgroundTransparency = 1
	rightCol.Parent = root

	local rightLayout = Instance.new("UIListLayout")
	rightLayout.Padding = UDim.new(0, 8)
	rightLayout.Parent = rightCol

	-- Bottom Wooden Move & Action Dock
	local bottomDock = Instance.new("Frame")
	bottomDock.AnchorPoint = Vector2.new(0.5, 1)
	bottomDock.Size = UDim2.fromOffset(728, 138)
	bottomDock.Position = UDim2.new(0.5, 0, 1, -12)
	bottomDock.BackgroundColor3 = Theme.Color.WoodMid
	bottomDock.BorderSizePixel = 0
	bottomDock.Parent = root
	UIHelpers.MakeCorner(bottomDock, 15)
	UIHelpers.MakeGradient(bottomDock, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(bottomDock, Theme.Color.Outline, 3)

	local moveRow = Instance.new("Frame")
	moveRow.Size = UDim2.new(1, -24, 0, 72)
	moveRow.Position = UDim2.fromOffset(12, 10)
	moveRow.BackgroundTransparency = 1
	moveRow.Parent = bottomDock

	local moveLayout = Instance.new("UIListLayout")
	moveLayout.FillDirection = Enum.FillDirection.Horizontal
	moveLayout.Padding = UDim.new(0, 8)
	moveLayout.Parent = moveRow

	local endTurnBtn = UIHelpers.MakeButton({
		Name = "EndTurnBtn",
		Text = "END TURN >>",
		Size = UDim2.fromOffset(178, 40),
		Position = UDim2.fromOffset(12, 88),
		Color = Theme.Color.Leaf,
		TextSize = 16,
		CornerRadius = 10,
		Parent = bottomDock,
	})

	local autoBtn = UIHelpers.MakeButton({
		Name = "AutoToggle",
		Text = "Mode: MANUAL",
		Size = UDim2.fromOffset(148, 40),
		Position = UDim2.fromOffset(200, 88),
		Color = Theme.Color.Energy,
		TextSize = 13,
		CornerRadius = 10,
		Parent = bottomDock,
	})

	local speedBtn = UIHelpers.MakeButton({
		Name = "SpeedToggle",
		Text = "Speed: 1x",
		Size = UDim2.fromOffset(106, 40),
		Position = UDim2.fromOffset(358, 88),
		Color = Theme.Color.Cream,
		TextSize = 13,
		CornerRadius = 10,
		Parent = bottomDock,
	})

	local forfeitBtn = UIHelpers.MakeButton({
		Name = "ForfeitBtn",
		Text = "Forfeit",
		Size = UDim2.fromOffset(104, 40),
		Position = UDim2.new(1, -116, 0, 88),
		Color = Theme.Color.Ribbon,
		TextSize = 13,
		CornerRadius = 10,
		Parent = bottomDock,
	})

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
				timerBadge.Text = string.format("%ds", turnSecondsLeft)
				timerBadge.BackgroundColor3 = if turnSecondsLeft <= 8
					then Theme.Color.Danger
					else Theme.Color.Ribbon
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
		local ec = Elements.Colors[fighter.Element] or { 120, 160, 220 }
		local elemColor = Color3.fromRGB(ec[1], ec[2], ec[3])

		local cardCol = if fighter.HP <= 0
			then Theme.Color.MetalDark
			elseif fighter.Side == "Player" and fighter.HasActedThisTurn then Theme.Color.BgDeep
			elseif isSelectedAlly then Theme.Color.LeafDark
			elseif isTarget then Theme.Color.RibbonDark
			else Theme.Color.WoodDark

		local card = Instance.new("TextButton")
		card.Size = UDim2.new(1, 0, 0, 76)
		card.Text = ""
		card.AutoButtonColor = false
		card.BackgroundColor3 = cardCol
		card:SetAttribute("BaseColor", cardCol)
		card.BackgroundTransparency = if fighter.HP <= 0 then 0.35 else 0.04
		card.BorderSizePixel = 0
		card.Parent = parent
		UIHelpers.MakeCorner(card, 12)

		if
			(isSelectedAlly and not fighter.HasActedThisTurn and fighter.HP > 0)
			or (isTarget and fighter.HP > 0)
		then
			UIHelpers.MakeStroke(card, Theme.Color.Gold, 3)
		else
			UIHelpers.MakeStroke(card, Theme.Color.Outline, 2.4)
		end

		if canClick then
			UIHelpers.AttachButtonJuice(card, cardCol)
		end

		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(0, 6, 1, -14)
		stripe.Position = UDim2.fromOffset(6, 7)
		stripe.BackgroundColor3 = elemColor
		stripe.BorderSizePixel = 0
		stripe.Parent = card
		UIHelpers.MakeCorner(stripe, 3)
		UIHelpers.MakeStroke(stripe, Theme.Color.Outline, 1.4)

		local badge = if fighter.HP <= 0
			then "KO"
			elseif fighter.Side == "Player" and fighter.HasActedThisTurn then "DONE"
			elseif isSelectedAlly then "ACTIVE"
			elseif isTarget then "TARGET"
			elseif fighter.Side == "Player" then "READY"
			else ""

		local head = Instance.new("TextLabel")
		head.Size = UDim2.new(1, -24, 0, 20)
		head.Position = UDim2.fromOffset(18, 5)
		head.BackgroundTransparency = 1
		head.TextColor3 = if fighter.HP <= 0
				or (fighter.Side == "Player" and fighter.HasActedThisTurn)
			then Theme.Color.Metal
			else Theme.Color.Cream
		head.Font = Theme.Font.Body
		head.TextSize = 13
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.Text = string.format(
			"%s Lv.%d %s",
			fighter.Name,
			fighter.Level,
			if badge ~= "" then "[" .. badge .. "]" else ""
		)
		head.Parent = card
		UIHelpers.OutlineText(head, 1.4)

		UIHelpers.MakeProgressBar(
			card,
			UDim2.new(1, -26, 0, 19),
			UDim2.fromOffset(18, 28),
			fighter.HP / math.max(1, fighter.MaxHP),
			if fighter.Side == "Player" then Theme.Color.Health else Theme.Color.Danger,
			string.format("HP %d / %d", fighter.HP, fighter.MaxHP)
		)

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -26, 0, 18)
		sub.Position = UDim2.fromOffset(18, 51)
		sub.BackgroundTransparency = 1
		sub.TextColor3 = Theme.Color.WoodLight
		sub.Font = Theme.Font.Body
		sub.TextSize = 11
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Text = if fighter.Side == "Player"
			then string.format(
				"%s  •  %s",
				fighter.Element,
				if fighter.HasActedThisTurn then "Acted (1/1)" else "Tap to Command"
			)
			else string.format("%s  •  Tap to Target", fighter.Element)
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
			timerBadge.Text = string.format("%ds", turnSecondsLeft)
		end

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
			then string.format(
				"TURN %d  •  %s VICTORY!",
				state.TurnNumber,
				string.upper(tostring(state.Winner))
			)
			elseif state.ActiveSide == "Player" and activeAlly then string.format(
				"TURN %d  •  COMMANDING %s",
				state.TurnNumber,
				string.upper(activeAlly.Name)
			)
			else string.format("TURN %d  •  OPPONENT TURN...", state.TurnNumber)

		UIHelpers.ClearChildren(orbRow)
		local energyLbl = Instance.new("TextLabel")
		energyLbl.Size = UDim2.fromOffset(124, 22)
		energyLbl.BackgroundTransparency = 1
		energyLbl.TextColor3 = Theme.Color.Energy
		energyLbl.Font = Theme.Font.Body
		energyLbl.TextSize = 13
		energyLbl.TextXAlignment = Enum.TextXAlignment.Left
		energyLbl.Text = string.format("ENERGY  %d / %d", state.TeamEnergy, state.MaxTeamEnergy)
		energyLbl.Parent = orbRow
		UIHelpers.OutlineText(energyLbl, 1.5)

		for i = 1, state.MaxTeamEnergy do
			local lit = i <= state.TeamEnergy
			local orb = Instance.new("Frame")
			orb.Size = UDim2.fromOffset(20, 20)
			orb.BackgroundColor3 = if lit then Theme.Color.Energy else Theme.Color.BgDeep
			orb.BorderSizePixel = 0
			orb.Parent = orbRow
			UIHelpers.MakeCorner(orb, 10)
			UIHelpers.MakeStroke(orb, Theme.Color.Outline, 2.2)
		end

		UIHelpers.ClearChildren(leftCol)
		for idx, f in state.PlayerTeam do
			buildMiniCard(f, leftCol, selectedAllySlot == idx, false, function()
				controller.SetSelectedAlly(idx)
			end)
		end

		UIHelpers.ClearChildren(rightCol)
		for idx, f in state.EnemyTeam do
			buildMiniCard(f, rightCol, false, selectedEnemyTarget == idx, function()
				controller.SetSelectedTarget(idx)
			end)
		end

		autoBtn.Text = if state.AutoEnabled then "Mode: AUTO (ON)" else "Mode: MANUAL"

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
						"%s  [%s]\n%d Energy  •  %d Pwr",
						def.Name,
						elem,
						def.EnergyCost,
						def.Power
					),
					Size = UDim2.new(0.25, -6, 1, 0),
					Color = if canAct
						then Color3.fromRGB(
							math.floor(ec[1] * 0.65),
							math.floor(ec[2] * 0.65),
							math.floor(ec[3] * 0.65)
						)
						else Theme.Color.MetalDark,
					TextSize = 12,
					CornerRadius = 11,
					NoJuice = not canAct,
					Parent = moveRow,
				})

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
