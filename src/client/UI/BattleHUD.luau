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
	onTargetChanged: (number) -> (),
	onSpeedChanged: (number) -> ()
)
	local currentState: BattleState? = nil
	local selectedEnemyTarget = 1
	local speedMult = 1

	-- Transparent full-screen container: keeps the center 3D Arena viewport 100% OPEN!
	local root = Instance.new("Frame")
	root.Name = "BattleHUD"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = screen

	-- Slim Top Banner + Combat Ticker
	local topBox = Instance.new("Frame")
	topBox.Size = UDim2.fromOffset(580, 74)
	topBox.Position = UDim2.new(0.5, -290, 0, 12)
	topBox.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	topBox.BackgroundTransparency = 0.18
	topBox.Parent = root
	UIHelpers.MakeCorner(topBox, 12)
	UIHelpers.MakeStroke(topBox, Color3.fromRGB(235, 148, 52), 1.5)

	local bannerLbl = Instance.new("TextLabel")
	bannerLbl.Size = UDim2.new(1, -20, 0, 26)
	bannerLbl.Position = UDim2.fromOffset(10, 4)
	bannerLbl.BackgroundTransparency = 1
	bannerLbl.TextColor3 = Color3.fromRGB(255, 232, 126)
	bannerLbl.Font = Enum.Font.GothamBold
	bannerLbl.TextSize = 15
	bannerLbl.Text = "3v3 Arena Battle"
	bannerLbl.Parent = topBox

	local tickerLbl = Instance.new("TextLabel")
	tickerLbl.Size = UDim2.new(1, -20, 0, 38)
	tickerLbl.Position = UDim2.fromOffset(10, 32)
	tickerLbl.BackgroundTransparency = 1
	tickerLbl.TextColor3 = Color3.fromRGB(220, 234, 250)
	tickerLbl.Font = Enum.Font.GothamMedium
	tickerLbl.TextSize = 12
	tickerLbl.TextWrapped = true
	tickerLbl.Text = "Click an enemy on the right (or in 3D!) to target, then pick a move."
	tickerLbl.Parent = topBox

	-- Left Edge: Your Team (compact strip)
	local leftCol = Instance.new("Frame")
	leftCol.Size = UDim2.fromOffset(224, 234)
	leftCol.Position = UDim2.new(0, 14, 0.5, -135)
	leftCol.BackgroundTransparency = 1
	leftCol.Parent = root

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.Padding = UDim.new(0, 8)
	leftLayout.Parent = leftCol

	-- Right Edge: Enemy Team (clickable compact strip)
	local rightCol = Instance.new("Frame")
	rightCol.Size = UDim2.fromOffset(224, 234)
	rightCol.Position = UDim2.new(1, -238, 0.5, -135)
	rightCol.BackgroundTransparency = 1
	rightCol.Parent = root

	local rightLayout = Instance.new("UIListLayout")
	rightLayout.Padding = UDim.new(0, 8)
	rightLayout.Parent = rightCol

	-- Bottom Action Dock
	local bottomDock = Instance.new("Frame")
	bottomDock.Size = UDim2.fromOffset(660, 124)
	bottomDock.Position = UDim2.new(0.5, -330, 1, -136)
	bottomDock.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	bottomDock.BackgroundTransparency = 0.16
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

	local autoBtn = UIHelpers.MakeButton({
		Name = "AutoToggle",
		Text = "Mode: MANUAL",
		Size = UDim2.fromOffset(165, 34),
		Position = UDim2.fromOffset(10, 84),
		Color = Color3.fromRGB(72, 116, 212),
		TextSize = 13,
		Parent = bottomDock,
	})

	local speedBtn = UIHelpers.MakeButton({
		Name = "SpeedToggle",
		Text = "Speed: 1x",
		Size = UDim2.fromOffset(110, 34),
		Position = UDim2.fromOffset(183, 84),
		Color = Color3.fromRGB(58, 68, 92),
		TextSize = 13,
		Parent = bottomDock,
	})

	local forfeitBtn = UIHelpers.MakeButton({
		Name = "ForfeitBtn",
		Text = "Forfeit",
		Size = UDim2.fromOffset(104, 34),
		Position = UDim2.new(1, -114, 0, 84),
		Color = Color3.fromRGB(156, 54, 54),
		TextSize = 13,
		Parent = bottomDock,
	})

	local controller = {}

	local function buildMiniCard(
		fighter: BattleFighter,
		parent: Instance,
		isActing: boolean,
		isTarget: boolean,
		onClick: (() -> ())?
	)
		local card = Instance.new("TextButton")
		card.Size = UDim2.new(1, 0, 0, 72)
		card.Text = ""
		card.AutoButtonColor = onClick ~= nil and fighter.HP > 0
		card.BackgroundColor3 = if fighter.HP <= 0
			then Color3.fromRGB(28, 28, 34)
			elseif isActing then Color3.fromRGB(32, 74, 52)
			elseif isTarget then Color3.fromRGB(84, 34, 42)
			else Color3.fromRGB(20, 24, 36)
		card.BackgroundTransparency = if fighter.HP <= 0 then 0.35 else 0.14
		card.Parent = parent
		UIHelpers.MakeCorner(card, 10)

		if isActing then
			UIHelpers.MakeStroke(card, Color3.fromRGB(76, 242, 146), 2)
		elseif isTarget and fighter.HP > 0 then
			UIHelpers.MakeStroke(card, Color3.fromRGB(255, 72, 84), 2)
		end

		local badge = if fighter.HP <= 0
			then "[KO]"
			elseif isActing then "[GO]"
			elseif isTarget then "[TGT]"
			else ""

		local head = Instance.new("TextLabel")
		head.Size = UDim2.new(1, -12, 0, 18)
		head.Position = UDim2.fromOffset(6, 5)
		head.BackgroundTransparency = 1
		head.TextColor3 = if fighter.HP <= 0
			then Color3.fromRGB(130, 134, 146)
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
		sub.Text = string.format(
			"%s  |  Energy: %d/%d",
			fighter.Element,
			fighter.Energy,
			fighter.MaxEnergy
		)
		sub.Parent = card

		if onClick and fighter.HP > 0 then
			card.MouseButton1Click:Connect(onClick)
		end
	end

	function controller.GetSelectedTarget(): number
		return selectedEnemyTarget
	end

	function controller.SetSelectedTarget(slotIdx: number)
		if
			currentState
			and currentState.EnemyTeam[slotIdx]
			and currentState.EnemyTeam[slotIdx].HP > 0
		then
			selectedEnemyTarget = slotIdx
			onTargetChanged(selectedEnemyTarget)
			controller.Refresh(currentState)
		end
	end

	function controller.SetTicker(text: string)
		tickerLbl.Text = text
	end

	function controller.Refresh(state: BattleState)
		currentState = state
		root.Visible = true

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

		local activePlayer: BattleFighter? = nil
		if state.ActiveActor and state.ActiveActor.Side == "Player" then
			activePlayer = state.PlayerTeam[state.ActiveActor.SlotIndex]
		end

		bannerLbl.Text = if state.Finished
			then string.format("Round %d — %s Victory!", state.Round, tostring(state.Winner))
			elseif activePlayer then string.format(
				"Round %d — %s's Turn! (Slot %d)",
				state.Round,
				activePlayer.Name,
				activePlayer.SlotIndex
			)
			else string.format("Round %d — Resolving...", state.Round)

		UIHelpers.ClearChildren(leftCol)
		for _, f in state.PlayerTeam do
			local isActing = activePlayer ~= nil and activePlayer.SlotIndex == f.SlotIndex
			buildMiniCard(f, leftCol, isActing, false, nil)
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
		if activePlayer and not state.Finished then
			for slot, moveInst in activePlayer.Moves do
				local def = Moves[moveInst.MoveId]
				local elem = moveInst.OverrideElement or def.Element
				local ec = Elements.Colors[elem] or { 90, 140, 220 }
				local canAfford = activePlayer.Energy >= def.EnergyCost

				local btn = UIHelpers.MakeButton({
					Name = "Move_" .. slot,
					Text = string.format(
						"%s [%s T%d]\nCost:%d | Pwr:%d",
						def.Name,
						elem,
						moveInst.Tier,
						def.EnergyCost,
						def.Power
					),
					Size = UDim2.new(0.25, -5, 1, 0),
					Color = if canAfford
						then Color3.fromRGB(
							math.floor(ec[1] * 0.55),
							math.floor(ec[2] * 0.55),
							math.floor(ec[3] * 0.55)
						)
						else Color3.fromRGB(54, 58, 68),
					TextSize = 12,
					Parent = moveRow,
				})
				if canAfford then
					UIHelpers.MakeStroke(btn, Color3.fromRGB(ec[1], ec[2], ec[3]), 1.5)
				end

				btn.MouseButton1Click:Connect(function()
					if
						currentState
						and not currentState.Finished
						and not currentState.AutoEnabled
					then
						Remotes.GetFunction(Remotes.Functions.SubmitBattleAction):InvokeServer({
							Type = "Move",
							Slot = slot,
							TargetIndex = selectedEnemyTarget,
						})
					end
				end)
			end
		end
	end

	function controller.SetVisible(visible: boolean)
		root.Visible = visible
		if not visible then
			currentState = nil
		end
	end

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
