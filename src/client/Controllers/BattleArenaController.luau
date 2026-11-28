--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local BeastModelBuilder =
	require(Shared:WaitForChild("Visuals"):WaitForChild("BeastModelBuilder") :: ModuleScript)

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Trove = require(Packages:WaitForChild("Trove") :: ModuleScript)

type BattleState = Types.BattleState
type BattleFighter = Types.BattleFighter
type TurnEvent = Types.TurnEvent

local BattleArenaController = {}

type FighterVisual = {
	Model: Model,
	Body: Part,
	HomeCF: CFrame,
	Ring: Part,
	HPBarFill: Frame,
	HPLabel: TextLabel,
	KnockedOut: boolean,
}

local ActiveTrove: any = nil
local VisualFolder: Folder? = nil
local FighterVisuals: { [string]: FighterVisual } = {}
local SpeedMultiplier = 1
local OnEnemyClickedCallback: ((number) -> ())? = nil
local OnAllyClickedCallback: ((number) -> ())? = nil
local SavedCameraType: Enum.CameraType? = nil

local ARENA_CENTER = Vector3.new(0, 3.0, -165)

local function fighterKey(side: "Player" | "Enemy", slot: number): string
	return string.format("%s_%d", side, slot)
end

local function buildTemporary3v3Stage(center: Vector3, parent: Folder)
	-- Clean temporary 3v3 platform while the Artist reworks the permanent 3v3 & Raid Arenas
	local floor = Instance.new("Part")
	floor.Name = "Temp3v3Floor"
	floor.Size = Vector3.new(86, 2, 54)
	floor.CFrame = CFrame.new(center - Vector3.new(0, 1, 0))
	floor.Color = Color3.fromRGB(46, 52, 68)
	floor.Material = Enum.Material.SmoothPlastic
	floor.Anchored = true
	floor.Parent = parent

	local blueZone = Instance.new("Part")
	blueZone.Name = "BlueZone"
	blueZone.Size = Vector3.new(26, 0.3, 42)
	blueZone.CFrame = CFrame.new(center + Vector3.new(-24, 0.15, 0))
	blueZone.Color = Color3.fromRGB(46, 138, 224)
	blueZone.Material = Enum.Material.Neon
	blueZone.Transparency = 0.65
	blueZone.Anchored = true
	blueZone.CanCollide = false
	blueZone.Parent = parent

	local redZone = Instance.new("Part")
	redZone.Name = "RedZone"
	redZone.Size = Vector3.new(26, 0.3, 42)
	redZone.CFrame = CFrame.new(center + Vector3.new(24, 0.15, 0))
	redZone.Color = Color3.fromRGB(224, 64, 76)
	redZone.Material = Enum.Material.Neon
	redZone.Transparency = 0.65
	redZone.Anchored = true
	redZone.CanCollide = false
	redZone.Parent = parent
end

local function getFormationCFrame(center: Vector3, side: "Player" | "Enemy", slot: number): CFrame
	local zOffsets = { -13, 0, 13 }
	local xOffset = if side == "Player" then -22 else 22
	if slot == 2 then
		xOffset = if side == "Player" then -27 else 27
	end
	local pos = Vector3.new(center.X + xOffset, center.Y, center.Z + (zOffsets[slot] or 0))
	local lookTarget = Vector3.new(center.X - xOffset, center.Y, pos.Z)
	return CFrame.lookAt(pos, lookTarget)
end

local function spawnFloatingNumber(position: Vector3, text: string, color: Color3)
	if not VisualFolder then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "DmgPop"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CFrame = CFrame.new(position + Vector3.new(0, 4.5, 0))
	anchor.Parent = VisualFolder

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 42)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.2
	lbl.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Text = text
	lbl.Parent = bb

	local dur = 0.8 / SpeedMultiplier
	TweenService:Create(
		anchor,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = anchor.CFrame * CFrame.new(0, 5.5, 0) }
	):Play()
	TweenService:Create(
		lbl,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
	task.delay(dur + 0.05, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

local function spawnHitBurst(position: Vector3, color: Color3)
	if not VisualFolder then
		return
	end
	local sphere = Instance.new("Part")
	sphere.Shape = Enum.PartType.Ball
	sphere.Size = Vector3.new(2, 2, 2)
	sphere.CFrame = CFrame.new(position)
	sphere.Color = color
	sphere.Material = Enum.Material.Neon
	sphere.Transparency = 0.2
	sphere.Anchored = true
	sphere.CanCollide = false
	sphere.Parent = VisualFolder

	local dur = 0.28 / SpeedMultiplier
	TweenService:Create(
		sphere,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(8.5, 8.5, 8.5), Transparency = 1 }
	):Play()

	task.delay(dur + 0.05, function()
		if sphere.Parent then
			sphere:Destroy()
		end
	end)
end

local function spawnFighterVisual(
	fighter: BattleFighter,
	center: Vector3,
	parent: Folder
): FighterVisual
	local homeCF = getFormationCFrame(center, fighter.Side, fighter.SlotIndex)

	local model, body = BeastModelBuilder.Build({
		SpeciesId = fighter.SpeciesId,
		Level = fighter.Level,
		Mutations = fighter.Cosmetics or {},
		CFrame = homeCF,
		Name = string.format("Arena_%s_%d", fighter.Side, fighter.SlotIndex),
		Parent = parent,
	})

	local ring = Instance.new("Part")
	ring.Name = "HighlightRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.25, 8.2, 8.2)
	ring.CFrame = CFrame.new(homeCF.Position + Vector3.new(0, 0.15, 0))
		* CFrame.Angles(0, 0, math.rad(90))
	ring.Color = if fighter.Side == "Player"
		then Color3.fromRGB(64, 178, 255)
		else Color3.fromRGB(235, 76, 84)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.72
	ring.Anchored = true
	ring.CanCollide = false
	ring.Parent = parent

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(156, 40)
	gui.StudsOffset = Vector3.new(0, 4.4, 0)
	gui.AlwaysOnTop = true
	gui.Parent = body

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	card.BackgroundTransparency = 0.2
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = card

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -6, 0, 16)
	nameLbl.Position = UDim2.fromOffset(3, 2)
	nameLbl.BackgroundTransparency = 1
	nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextScaled = true
	nameLbl.Text = string.format("%s Lv.%d", fighter.Name, fighter.Level)
	nameLbl.Parent = card

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -12, 0, 14)
	barBg.Position = UDim2.fromOffset(6, 21)
	barBg.BackgroundColor3 = Color3.fromRGB(38, 42, 54)
	barBg.BorderSizePixel = 0
	barBg.Parent = card
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 4)
	bc.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(1, 1)
	barFill.BackgroundColor3 = if fighter.Side == "Player"
		then Color3.fromRGB(72, 208, 126)
		else Color3.fromRGB(235, 76, 84)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0, 4)
	fc.Parent = barFill

	local hpLbl = Instance.new("TextLabel")
	hpLbl.Size = UDim2.fromScale(1, 1)
	hpLbl.BackgroundTransparency = 1
	hpLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpLbl.Font = Enum.Font.GothamBold
	hpLbl.TextSize = 11
	hpLbl.Text = string.format("%d/%d", fighter.HP, fighter.MaxHP)
	hpLbl.Parent = barBg

	-- Clickable 3D beasts for selecting both Ally (who attacks) and Enemy (target)!
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			local cd = Instance.new("ClickDetector")
			cd.MaxActivationDistance = 200
			cd.Parent = desc
			cd.MouseClick:Connect(function()
				if fighter.Side == "Enemy" and OnEnemyClickedCallback then
					OnEnemyClickedCallback(fighter.SlotIndex)
				elseif fighter.Side == "Player" and OnAllyClickedCallback then
					OnAllyClickedCallback(fighter.SlotIndex)
				end
			end)
		end
	end

	return {
		Model = model,
		Body = body,
		HomeCF = homeCF,
		Ring = ring,
		HPBarFill = barFill,
		HPLabel = hpLbl,
		KnockedOut = false,
	}
end

function BattleArenaController.SetSelectionCallbacks(
	onAlly: (number) -> (),
	onEnemy: (number) -> ()
)
	OnAllyClickedCallback = onAlly
	OnEnemyClickedCallback = onEnemy
end

function BattleArenaController.SetSpeedMultiplier(mult: number)
	SpeedMultiplier = if mult >= 2 then 2 else 1
end

function BattleArenaController.StartBattle(
	state: BattleState,
	selectedAlly: number,
	selectedEnemy: number
)
	BattleArenaController.EndBattle()

	ActiveTrove = Trove.new()
	local folder = Instance.new("Folder")
	folder.Name = "LocalBattleVisuals"
	folder.Parent = Workspace
	VisualFolder = folder
	ActiveTrove:Add(folder)
	FighterVisuals = {}

	buildTemporary3v3Stage(ARENA_CENTER, folder)

	for _, fighter in state.PlayerTeam do
		FighterVisuals[fighterKey("Player", fighter.SlotIndex)] =
			spawnFighterVisual(fighter, ARENA_CENTER, folder)
	end
	for _, fighter in state.EnemyTeam do
		FighterVisuals[fighterKey("Enemy", fighter.SlotIndex)] =
			spawnFighterVisual(fighter, ARENA_CENTER, folder)
	end

	local camera = Workspace.CurrentCamera
	if camera then
		SavedCameraType = camera.CameraType
		camera.CameraType = Enum.CameraType.Scriptable
		local camCF = CFrame.lookAt(
			ARENA_CENTER + Vector3.new(-3, 24, 44),
			ARENA_CENTER + Vector3.new(0, 4, -2)
		)
		TweenService:Create(
			camera,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = camCF }
		):Play()
	end

	BattleArenaController.SyncState(state, selectedAlly, selectedEnemy)
end

function BattleArenaController.SyncState(
	state: BattleState,
	selectedAlly: number,
	selectedEnemy: number
)
	local function updateTeam(team: { BattleFighter })
		for _, fighter in team do
			local vis = FighterVisuals[fighterKey(fighter.Side, fighter.SlotIndex)]
			if not vis then
				continue
			end

			local ratio = math.clamp(fighter.HP / math.max(1, fighter.MaxHP), 0, 1)
			vis.HPBarFill.Size = UDim2.fromScale(ratio, 1)
			vis.HPLabel.Text = string.format("%d/%d", fighter.HP, fighter.MaxHP)

			if fighter.HP <= 0 and not vis.KnockedOut then
				vis.KnockedOut = true
				vis.Model:PivotTo(
					vis.HomeCF * CFrame.new(0, -0.8, 0) * CFrame.Angles(0, 0, math.rad(82))
				)
				vis.Ring.Transparency = 1
			elseif fighter.HP > 0 then
				if fighter.Side == "Player" then
					if fighter.HasActedThisTurn then
						vis.Ring.Color = Color3.fromRGB(110, 118, 134)
						vis.Ring.Transparency = 0.85
					elseif selectedAlly == fighter.SlotIndex then
						vis.Ring.Color = Color3.fromRGB(76, 242, 146)
						vis.Ring.Transparency = 0.12
					else
						vis.Ring.Color = Color3.fromRGB(64, 168, 255)
						vis.Ring.Transparency = 0.55
					end
				else
					if selectedEnemy == fighter.SlotIndex then
						vis.Ring.Color = Color3.fromRGB(255, 64, 76)
						vis.Ring.Transparency = 0.12
					else
						vis.Ring.Color = Color3.fromRGB(210, 80, 88)
						vis.Ring.Transparency = 0.78
					end
				end
			end
		end
	end

	updateTeam(state.PlayerTeam)
	updateTeam(state.EnemyTeam)
end

function BattleArenaController.PlayEvents(
	events: { TurnEvent },
	state: BattleState,
	selectedAlly: number,
	selectedEnemy: number
)
	task.spawn(function()
		for _, ev in events do
			if not VisualFolder then
				break
			end

			if ev.Kind == "Move" and ev.ActorSlot and ev.TargetSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				local targetSide: "Player" | "Enemy" = if ev.ActorSide == "Player"
					then "Enemy"
					else "Player"
				local targetVis = FighterVisuals[fighterKey(targetSide, ev.TargetSlot)]

				if actorVis and targetVis then
					local dir = (targetVis.HomeCF.Position - actorVis.HomeCF.Position)
					local lungePos = actorVis.HomeCF.Position + dir * 0.42
					actorVis.Model:PivotTo(CFrame.lookAt(lungePos, targetVis.HomeCF.Position))

					local burstColor = if ev.IsCrit
						then Color3.fromRGB(255, 224, 62)
						elseif ev.Effectiveness and ev.Effectiveness > 1 then Color3.fromRGB(
							255,
							118,
							42
						)
						else Color3.fromRGB(112, 208, 255)
					spawnHitBurst(targetVis.Body.Position, burstColor)

					local dmgText = string.format("-%d", ev.Damage or 0)
					if ev.IsCrit then
						dmgText ..= " CRIT!"
					elseif ev.Effectiveness and ev.Effectiveness > 1 then
						dmgText ..= " SUPER!"
					end
					spawnFloatingNumber(targetVis.Body.Position, dmgText, burstColor)

					task.wait(0.20 / SpeedMultiplier)
					if actorVis.Model.Parent and not actorVis.KnockedOut then
						actorVis.Model:PivotTo(actorVis.HomeCF)
					end
				end
			elseif ev.Kind == "Shield" and ev.ActorSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				if actorVis then
					spawnHitBurst(actorVis.Body.Position, Color3.fromRGB(102, 224, 255))
					spawnFloatingNumber(
						actorVis.Body.Position,
						"+SHIELD",
						Color3.fromRGB(102, 224, 255)
					)
				end
			elseif ev.Kind == "Heal" and ev.ActorSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				if actorVis then
					spawnFloatingNumber(
						actorVis.Body.Position,
						"+HEAL",
						Color3.fromRGB(84, 242, 134)
					)
				end
			elseif ev.Kind == "StatusTick" and ev.ActorSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				if actorVis then
					spawnFloatingNumber(
						actorVis.Body.Position,
						string.format("-%d DoT", ev.Damage or 0),
						Color3.fromRGB(255, 128, 72)
					)
				end
			elseif ev.Kind == "StatusApplied" and ev.ActorSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				if actorVis then
					local col = Elements.Colors.Void
					spawnFloatingNumber(
						actorVis.Body.Position,
						"STATUS!",
						Color3.fromRGB(col[1], col[2], col[3])
					)
				end
			end

			task.wait(0.16 / SpeedMultiplier)
		end

		BattleArenaController.SyncState(state, selectedAlly, selectedEnemy)
	end)
end

function BattleArenaController.EndBattle()
	if ActiveTrove then
		ActiveTrove:Destroy()
		ActiveTrove = nil
	end
	VisualFolder = nil
	FighterVisuals = {}

	local camera = Workspace.CurrentCamera
	if camera and SavedCameraType then
		camera.CameraType = SavedCameraType
		local char = Players.LocalPlayer.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				camera.CameraSubject = hum
			end
		end
		SavedCameraType = nil
	end
end

return BattleArenaController
