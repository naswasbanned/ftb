--!strict
-- Cartoon Medieval Co-op Raid Boss HUD (PRD v2.1 Step 5)
-- Shows Colossal Titan Boss Health Bar, Enrage & AoE Telegraph Warning,
-- and your 3 beasts + 5 Shared Energy + End Turn dock!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Moves = require(Shared:WaitForChild("Data"):WaitForChild("Moves") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type RaidBattleState = Types.RaidBattleState
type RaidPlayerUnit = Types.RaidPlayerUnit

local RaidHUD = {}

function RaidHUD.Create(screen: any, showToast: (string) -> ())
	local localUserId = Players.LocalPlayer.UserId
	local currentState: RaidBattleState? = nil
	local selectedLocalSlot = 1

	local root = Instance.new("Frame")
	root.Name = "RaidHUD"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Visible = false
	root.Parent = screen

	-- Top Colossal Boss Health & Telegraph Plaque
	local bossPlaque = Instance.new("Frame")
	bossPlaque.AnchorPoint = Vector2.new(0.5, 0)
	bossPlaque.Size = UDim2.fromOffset(660, 108)
	bossPlaque.Position = UDim2.new(0.5, 0, 0, 10)
	bossPlaque.BackgroundColor3 = Theme.Color.WoodMid
	bossPlaque.BorderSizePixel = 0
	bossPlaque.Parent = root
	UIHelpers.MakeCorner(bossPlaque, 15)
	UIHelpers.MakeGradient(bossPlaque, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(bossPlaque, Theme.Color.Outline, 3)

	local bossTitle = Instance.new("TextLabel")
	bossTitle.Size = UDim2.new(1, -32, 0, 28)
	bossTitle.Position = UDim2.fromOffset(16, 6)
	bossTitle.BackgroundTransparency = 1
	bossTitle.TextSize = 20
	bossTitle.TextXAlignment = Enum.TextXAlignment.Left
	bossTitle.Text = "RAID BOSS"
	bossTitle.Parent = bossPlaque
	UIHelpers.ApplyGoldTitle(bossTitle)

	local bossHPBox = Instance.new("Frame")
	bossHPBox.Size = UDim2.new(1, -32, 0, 28)
	bossHPBox.Position = UDim2.fromOffset(16, 38)
	bossHPBox.BackgroundTransparency = 1
	bossHPBox.Parent = bossPlaque

	local intentLbl = Instance.new("TextLabel")
	intentLbl.Size = UDim2.new(1, -32, 0, 26)
	intentLbl.Position = UDim2.fromOffset(16, 72)
	intentLbl.BackgroundColor3 = Theme.Color.Ribbon
	intentLbl.TextColor3 = Theme.Color.Cream
	intentLbl.Font = Theme.Font.Body
	intentLbl.TextSize = 13
	intentLbl.Text = "NEXT BOSS ATTACK: ..."
	intentLbl.Parent = bossPlaque
	UIHelpers.MakeCorner(intentLbl, 8)
	UIHelpers.MakeStroke(intentLbl, Theme.Color.Outline, 2)
	UIHelpers.OutlineText(intentLbl, 1.4)

	-- Left Side: Your 3 Raid Beasts
	local myCol = Instance.new("Frame")
	myCol.AnchorPoint = Vector2.new(0, 0.5)
	myCol.Size = UDim2.fromOffset(230, 240)
	myCol.Position = UDim2.new(0, 14, 0.5, -10)
	myCol.BackgroundTransparency = 1
	myCol.Parent = root

	local myLayout = Instance.new("UIListLayout")
	myLayout.Padding = UDim.new(0, 8)
	myLayout.Parent = myCol

	-- Bottom Move & Energy Dock
	local bottomDock = Instance.new("Frame")
	bottomDock.AnchorPoint = Vector2.new(0.5, 1)
	bottomDock.Size = UDim2.fromOffset(700, 134)
	bottomDock.Position = UDim2.new(0.5, 0, 1, -12)
	bottomDock.BackgroundColor3 = Theme.Color.WoodMid
	bottomDock.BorderSizePixel = 0
	bottomDock.Parent = root
	UIHelpers.MakeCorner(bottomDock, 15)
	UIHelpers.MakeGradient(bottomDock, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(bottomDock, Theme.Color.Outline, 3)

	local energyRow = Instance.new("Frame")
	energyRow.Size = UDim2.new(1, -24, 0, 22)
	energyRow.Position = UDim2.fromOffset(12, 8)
	energyRow.BackgroundTransparency = 1
	energyRow.Parent = bottomDock

	local moveRow = Instance.new("Frame")
	moveRow.Size = UDim2.new(1, -206, 0, 82)
	moveRow.Position = UDim2.fromOffset(12, 36)
	moveRow.BackgroundTransparency = 1
	moveRow.Parent = bottomDock

	local moveLayout = Instance.new("UIListLayout")
	moveLayout.FillDirection = Enum.FillDirection.Horizontal
	moveLayout.Padding = UDim.new(0, 8)
	moveLayout.Parent = moveRow

	local endTurnBtn = UIHelpers.MakeButton({
		Name = "RaidEndTurnBtn",
		Text = "END TURN\n(BOSS STRIKES)",
		Size = UDim2.fromOffset(176, 82),
		Position = UDim2.new(1, -188, 0, 36),
		Color = Theme.Color.Leaf,
		TextSize = 14,
		CornerRadius = 11,
		Parent = bottomDock,
	})

	local controller = {}

	function controller.Refresh(state: RaidBattleState)
		currentState = state
		root.Visible = true

		bossTitle.Text = string.format(
			"TURN %d  •  %s [%s]%s",
			state.TurnNumber,
			string.upper(state.BossName),
			state.BossElement,
			if state.BossEnraged then "  [ENRAGED!]" else ""
		)

		UIHelpers.ClearChildren(bossHPBox)
		UIHelpers.MakeProgressBar(
			bossHPBox,
			UDim2.fromScale(1, 1),
			UDim2.fromOffset(0, 0),
			state.BossHP / math.max(1, state.BossMaxHP),
			Theme.Color.Health,
			string.format("TITAN BOSS HP: %d / %d", state.BossHP, state.BossMaxHP)
		)

		local aliveCount = 0
		for _, u in state.Units do
			if u.Fighter.HP > 0 then
				aliveCount += 1
			end
		end

		intentLbl.Text = string.format(
			"TELEGRAPH: %s   •   Party Units Alive: %d / %d",
			state.NextBossMoveName,
			aliveCount,
			#state.Units
		)

		-- Roblox RemoteEvents serialize sparse numeric UserId keys as strings; check both!
		local uidKey = tostring(localUserId)
		local energiesAny: any = state.PlayerEnergies
		local endedAny: any = state.PlayerEndedTurn
		local myEnergy: number = if energiesAny[localUserId] ~= nil
			then energiesAny[localUserId]
			else (energiesAny[uidKey] or 0)
		local myDone: boolean = (endedAny[localUserId] == true) or (endedAny[uidKey] == true)

		UIHelpers.ClearChildren(energyRow)
		local eLbl = Instance.new("TextLabel")
		eLbl.Size = UDim2.fromScale(1, 1)
		eLbl.BackgroundTransparency = 1
		eLbl.TextColor3 = Theme.Color.Energy
		eLbl.Font = Theme.Font.Body
		eLbl.TextSize = 14
		eLbl.TextXAlignment = Enum.TextXAlignment.Left
		eLbl.Text = string.format(
			"YOUR SHARED ENERGY: %d / 5   %s",
			myEnergy,
			if myDone
				then "•  READY — WAITING FOR BOSS PHASE..."
				else "•  Select a beast on the left and attack!"
		)
		eLbl.Parent = energyRow
		UIHelpers.OutlineText(eLbl, 1.5)

		-- Gather local player's 3 units
		local myUnits: { RaidPlayerUnit } = {}
		for _, u in state.Units do
			if u.OwnerUserId == localUserId then
				table.insert(myUnits, u)
			end
		end

		local selectedUnit: RaidPlayerUnit? = nil
		for _, u in myUnits do
			if
				u.LocalSlot == selectedLocalSlot
				and u.Fighter.HP > 0
				and not u.Fighter.HasActedThisTurn
			then
				selectedUnit = u
				break
			end
		end
		if not selectedUnit then
			for _, u in myUnits do
				if u.Fighter.HP > 0 and not u.Fighter.HasActedThisTurn then
					selectedLocalSlot = u.LocalSlot
					selectedUnit = u
					break
				end
			end
		end

		UIHelpers.ClearChildren(myCol)
		for _, u in myUnits do
			local f = u.Fighter
			local isSel = (selectedLocalSlot == u.LocalSlot)
			local btn = UIHelpers.MakeButton({
				Name = "RaidUnitBtn_" .. u.LocalSlot,
				Text = string.format(
					"%s Lv.%d %s\nHP %d / %d",
					f.Name,
					f.Level,
					if f.HP <= 0
						then "[KO]"
						elseif f.HasActedThisTurn then "[DONE]"
						elseif isSel then "[ACTIVE]"
						else "[READY]",
					f.HP,
					f.MaxHP
				),
				Size = UDim2.new(1, 0, 0, 68),
				Color = if f.HP <= 0
					then Theme.Color.MetalDark
					elseif isSel then Theme.Color.Leaf
					else Theme.Color.WoodDark,
				TextSize = 12,
				CornerRadius = 11,
				Parent = myCol,
			})
			btn.MouseButton1Click:Connect(function()
				if f.HP > 0 then
					selectedLocalSlot = u.LocalSlot
					controller.Refresh(state)
				end
			end)
		end

		UIHelpers.ClearChildren(moveRow)
		if selectedUnit and not myDone and not state.Finished then
			local f = selectedUnit.Fighter
			for slot, moveInst in f.Moves do
				local def = Moves[moveInst.MoveId]
				local elem = moveInst.OverrideElement or def.Element
				local ec = Elements.Colors[elem] or { 90, 140, 220 }
				local canUse = (myEnergy >= def.EnergyCost) and not f.HasActedThisTurn and f.HP > 0
				local mBtn = UIHelpers.MakeButton({
					Name = "RaidMove_" .. slot,
					Text = string.format(
						"%s [%s]\n%dE • %d Pwr",
						def.Name,
						elem,
						def.EnergyCost,
						def.Power
					),
					Size = UDim2.new(1 / math.max(1, #f.Moves), -6, 1, 0),
					Color = if canUse
						then Color3.fromRGB(
							math.floor(ec[1] * 0.65),
							math.floor(ec[2] * 0.65),
							math.floor(ec[3] * 0.65)
						)
						else Theme.Color.MetalDark,
					TextSize = 12,
					CornerRadius = 10,
					Parent = moveRow,
				})
				mBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.RaidSubmitAction)
						:InvokeServer({
							Type = "Move",
							ActorSlot = selectedUnit.LocalSlot,
							MoveSlot = slot,
						})
					if res and not res.Ok and res.Message then
						showToast(res.Message)
					end
				end)
			end
		end

		endTurnBtn.Text = if myDone
			then "WAITING FOR\nBOSS PHASE..."
			else "END TURN\n(BOSS STRIKES)"
	end

	endTurnBtn.MouseButton1Click:Connect(function()
		if currentState and not currentState.Finished then
			Remotes.GetFunction(Remotes.Functions.RaidSubmitAction)
				:InvokeServer({ Type = "EndTurn" })
		end
	end)

	function controller.SetVisible(visible: boolean)
		root.Visible = visible
		if not visible then
			currentState = nil
		end
	end

	return controller
end

return RaidHUD
