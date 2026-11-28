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

	-- Open-viewport transparent root: center Colosseum 3D fight stays 100% open!
	local root = Instance.new("Frame")
	root.Name = "BattleHUD"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = screen

	-- Top Colosseum Banner + 5 Glowing Energy Crystal Orbs + 30s Timer
	local topBox = Instance.new("Frame")
	topBox.AnchorPoint = Vector2.new(0.5, 0)
	topBox.Size = UDim2.fromOffset(620, 102)
	topBox.Position = UDim2.new(0.5, 0, 0, 10)
	topBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	topBox.BackgroundTransparency = 0.08
	topBox.BorderSizePixel = 0
	topBox.Parent = root
	UIHelpers.MakeCorner(topBox, 14)
	UIHelpers.MakeGradient(topBox, Color3.fromRGB(26, 33, 52), Color3.fromRGB(14, 18, 30), 90)
	UIHelpers.MakeStroke(topBox, UIHelpers.Theme.Gold, 1.8, 0.15)

	local bannerLbl = Instance.new("TextLabel")
	bannerLbl.Size = UDim2.new(1, -110, 0, 24)
	bannerLbl.Position = UDim2.fromOffset(14, 6)
	bannerLbl.BackgroundTransparency = 1
	bannerLbl.TextColor3 = UIHelpers.Theme.Gold
	bannerLbl.Font = Enum.Font.GothamBlack
	bannerLbl.TextSize = 15
	bannerLbl.TextXAlignment = Enum.TextXAlignment.Left
	bannerLbl.Text = "TURN 1  •  YOUR TEAM TURN"
	bannerLbl.Parent = topBox

	local timerBadge = Instance.new("TextLabel")
	timerBadge.Size = UDim2.fromOffset(72, 26)
	timerBadge.Position = UDim2.new(1, -84, 0, 6)
	timerBadge.BackgroundColor3 = Color3.fromRGB(36, 44, 66)
	timerBadge.TextColor3 = UIHelpers.Theme.Gold
	timerBadge.Font = Enum.Font.GothamBlack
	timerBadge.TextSize = 14
	timerBadge.Text = "30s"
	timerBadge.Parent = topBox
	UIHelpers.MakeCorner(timerBadge, 8)
	UIHelpers.MakeStroke(timerBadge, UIHelpers.Theme.Gold, 1.2, 0.35)

	-- 5 Glowing Shared Energy Crystal Orbs!
	local orbRow = Instance.new("Frame")
	orbRow.Size = UDim2.new(1, -28, 0, 24)
	orbRow.Position = UDim2.fromOffset(14, 34)
	orbRow.BackgroundTransparency = 1
	orbRow.Parent = topBox

	local orbLayout = Instance.new("UIListLayout")
	orbLayout.FillDirection = Enum.FillDirection.Horizontal
	orbLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	orbLayout.Padding = UDim.new(0, 8)
	orbLayout.Parent = orbRow

	local tickerLbl = Instance.new("TextLabel")
	tickerLbl.Size = UDim2.new(1, -28, 0, 34)
	tickerLbl.Position = UDim2.fromOffset(14, 62)
	tickerLbl.BackgroundTransparency = 1
	tickerLbl.TextColor3 = UIHelpers.Theme.TextMain
	tickerLbl.Font = Enum.Font.GothamMedium
	tickerLbl.TextSize = 12
	tickerLbl.TextWrapped = true
	tickerLbl.Text =
		"Command your READY beasts (left), click an Enemy (right or 3D), spend Energy Orbs, then End Turn!"
	tickerLbl.Parent = topBox

	-- Left Edge: Your Team Strip
	local leftCol = Instance.new("Frame")
	leftCol.Size = UDim2.fromOffset(234, 246)
	leftCol.AnchorPoint = Vector2.new(0, 0.5)
	leftCol.Position = UDim2.new(0, 14, 0.5, -18)
	leftCol.BackgroundTransparency = 1
	leftCol.Parent = root

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.Padding = UDim.new(0, 8)
	leftLayout.Parent = leftCol

	-- Right Edge: Enemy Team Strip
	local rightCol = Instance.new("Frame")
	rightCol.Size = UDim2.fromOffset(234, 246)
	rightCol.AnchorPoint = Vector2.new(1, 0.5)
	rightCol.Position = UDim2.new(1, -14, 0.5, -18)
	rightCol.BackgroundTransparency = 1
	rightCol.Parent = root

	local rightLayout = Instance.new("UIListLayout")
	rightLayout.Padding = UDim.new(0, 8)
	rightLayout.Parent = rightCol

	-- Bottom Tactile Move & Action Dock
	local bottomDock = Instance.new("Frame")
	bottomDock.AnchorPoint = Vector2.new(0.5, 1)
	bottomDock.Size = UDim2.fromOffset(720, 134)
	bottomDock.Position = UDim2.new(0.5, 0, 1, -12)
	bottomDock.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	bottomDock.BackgroundTransparency = 0.08
	bottomDock.BorderSizePixel = 0
	bottomDock.Parent = root
	UIHelpers.MakeCorner(bottomDock, 16)
	UIHelpers.MakeGradient(bottomDock, Color3.fromRGB(26, 33, 52), Color3.fromRGB(14, 18, 30), 90)
	UIHelpers.MakeStroke(bottomDock, UIHelpers.Theme.BorderSubtle, 1.6)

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
		Size = UDim2.fromOffset(175, 38),
		Position = UDim2.fromOffset(12, 88),
		Color = UIHelpers.Theme.Emerald,
		TextSize = 15,
		CornerRadius = 10,
		Parent = bottomDock,
	})

	local autoBtn = UIHelpers.MakeButton({
		Name = "AutoToggle",
		Text = "Mode: MANUAL",
		Size = UDim2.fromOffset(145, 38),
		Position = UDim2.fromOffset(197, 88),
		Color = UIHelpers.Theme.Sky,
		TextSize = 13,
		CornerRadius = 10,
		Parent = bottomDock,
	})

	local speedBtn = UIHelpers.MakeButton({
		Name = "SpeedToggle",
		Text = "Speed: 1x",
		Size = UDim2.fromOffset(104, 38),
		Position = UDim2.fromOffset(352, 88),
		Color = Color3.fromRGB(58, 68, 94),
		TextSize = 13,
		CornerRadius = 10,
		Parent = bottomDock,
	})

	local forfeitBtn = UIHelpers.MakeButton({
		Name = "ForfeitBtn",
		Text = "Forfeit",
		Size = UDim2.fromOffset(100, 38),
		Position = UDim2.new(1, -112, 0, 88),
		Color = UIHelpers.Theme.Crimson,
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
				timerBadge.TextColor3 = if turnSecondsLeft <= 8
					then UIHelpers.Theme.Crimson
					else UIHelpers.Theme.Gold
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

		local card = Instance.new("TextButton")
		card.Size = UDim2.new(1, 0, 0, 74)
		card.Text = ""
		card.AutoButtonColor = false
		card.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		card.BackgroundTransparency = if fighter.HP <= 0 then 0.45 else 0.1
		card.BorderSizePixel = 0
		card.Parent = parent
		UIHelpers.MakeCorner(card, 11)

		local topCol = if fighter.HP <= 0
			then Color3.fromRGB(28, 30, 38)
			elseif fighter.Side == "Player" and fighter.HasActedThisTurn then Color3.fromRGB(
				32,
				36,
				48
			)
			elseif isSelectedAlly then Color3.fromRGB(34, 84, 58)
			elseif isTarget then Color3.fromRGB(92, 34, 44)
			else Color3.fromRGB(28, 35, 54)
		UIHelpers.MakeGradient(card, topCol, UIHelpers.Darken(topCol, 0.08), 90)

		if isSelectedAlly and not fighter.HasActedThisTurn and fighter.HP > 0 then
			UIHelpers.MakeStroke(card, UIHelpers.Theme.Emerald, 2.2)
		elseif isTarget and fighter.HP > 0 then
			UIHelpers.MakeStroke(card, UIHelpers.Theme.Crimson, 2.2)
		else
			UIHelpers.MakeStroke(card, UIHelpers.Theme.BorderSubtle, 1.2, 0.35)
		end

		if canClick then
			UIHelpers.AttachButtonJuice(card)
		end

		-- Element color stripe on left
		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(0, 4, 1, -14)
		stripe.Position = UDim2.fromOffset(6, 7)
		stripe.BackgroundColor3 = elemColor
		stripe.BorderSizePixel = 0
		stripe.Parent = card
		UIHelpers.MakeCorner(stripe, 2)

		local badge = if fighter.HP <= 0
			then "KO"
			elseif fighter.Side == "Player" and fighter.HasActedThisTurn then "DONE"
			elseif isSelectedAlly then "ACTIVE"
			elseif isTarget then "TARGET"
			elseif fighter.Side == "Player" then "READY"
			else ""

		local head = Instance.new("TextLabel")
		head.Size = UDim2.new(1, -22, 0, 18)
		head.Position = UDim2.fromOffset(15, 5)
		head.BackgroundTransparency = 1
		head.TextColor3 = if fighter.HP <= 0
				or (fighter.Side == "Player" and fighter.HasActedThisTurn)
			then Color3.fromRGB(142, 148, 164)
			else UIHelpers.Theme.TextMain
		head.Font = Enum.Font.GothamBlack
		head.TextSize = 12
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.Text = string.format(
			"%s  Lv.%d  %s",
			fighter.Name,
			fighter.Level,
			if badge ~= "" then "[" .. badge .. "]" else ""
		)
		head.Parent = card

		UIHelpers.MakeProgressBar(
			card,
			UDim2.new(1, -24, 0, 17),
			UDim2.fromOffset(15, 27),
			fighter.HP / math.max(1, fighter.MaxHP),
			if fighter.Side == "Player" then UIHelpers.Theme.Emerald else UIHelpers.Theme.Crimson,
			string.format("HP %d / %d", fighter.HP, fighter.MaxHP)
		)

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -24, 0, 18)
		sub.Position = UDim2.fromOffset(15, 49)
		sub.BackgroundTransparency = 1
		sub.TextColor3 = UIHelpers.Theme.TextMuted
		sub.Font = Enum.Font.GothamMedium
		sub.TextSize = 11
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Text = if fighter.Side == "Player"
			then string.format(
				"%s  •  %s",
				fighter.Element,
				if fighter.HasActedThisTurn then "Acted (1/1)" else "Click to Command"
			)
			else string.format("%s  •  Click to Target", fighter.Element)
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
				"TURN %d (YOUR TURN)  •  COMMANDING: %s",
				state.TurnNumber,
				string.upper(activeAlly.Name)
			)
			else string.format("TURN %d  •  OPPONENT TURN...", state.TurnNumber)

		-- Render 5 Glowing Shared Energy Crystal Orbs!
		UIHelpers.ClearChildren(orbRow)
		local energyLbl = Instance.new("TextLabel")
		energyLbl.Size = UDim2.fromOffset(122, 22)
		energyLbl.BackgroundTransparency = 1
		energyLbl.TextColor3 = UIHelpers.Theme.Sky
		energyLbl.Font = Enum.Font.GothamBlack
		energyLbl.TextSize = 12
		energyLbl.TextXAlignment = Enum.TextXAlignment.Left
		energyLbl.Text = string.format("ENERGY  %d / %d", state.TeamEnergy, state.MaxTeamEnergy)
		energyLbl.Parent = orbRow

		for i = 1, state.MaxTeamEnergy do
			local lit = i <= state.TeamEnergy
			local orb = Instance.new("Frame")
			orb.Size = UDim2.fromOffset(20, 20)
			orb.BackgroundColor3 = if lit then UIHelpers.Theme.Sky else Color3.fromRGB(36, 42, 58)
			orb.BorderSizePixel = 0
			orb.Parent = orbRow
			UIHelpers.MakeCorner(orb, 10)
			UIHelpers.MakeStroke(
				orb,
				if lit then Color3.fromRGB(168, 228, 255) else Color3.fromRGB(64, 74, 98),
				if lit then 2 else 1
			)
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
							math.floor(ec[1] * 0.56),
							math.floor(ec[2] * 0.56),
							math.floor(ec[3] * 0.56)
						)
						else Color3.fromRGB(46, 50, 62),
					TextSize = 12,
					CornerRadius = 11,
					NoJuice = not canAct,
					Parent = moveRow,
				})
				if canAct then
					UIHelpers.MakeStroke(btn, Color3.fromRGB(ec[1], ec[2], ec[3]), 1.8)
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
