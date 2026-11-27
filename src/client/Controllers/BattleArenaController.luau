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
local SavedCameraType: Enum.CameraType? = nil

local function fighterKey(side: "Player" | "Enemy", slot: number): string
	return string.format("%s_%d", side, slot)
end

local function getArenaAnchor(): (Vector3, number)
	local arena = Workspace:FindFirstChild("BattleArena")
	if arena then
		local floor = arena:FindFirstChild("ArenaFloor")
		if floor and floor:IsA("BasePart") then
			return Vector3.new(floor.Position.X, floor.Position.Y + 1.0, floor.Position.Z),
				floor.Position.Y + 1.0
		end
	end
	return Vector3.new(0, 3.0, -120), 3.0
end

local function getFormationCFrame(center: Vector3, side: "Player" | "Enemy", slot: number): CFrame
	local zOffsets = { -13, 0, 13 }
	local xOffset = if side == "Player" then -24 else 24
	if slot == 2 then
		xOffset = if side == "Player" then -29 else 29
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

	local dur = 0.85 / SpeedMultiplier
	local riseTween = TweenService:Create(
		anchor,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = anchor.CFrame * CFrame.new(0, 5.5, 0) }
	)
	local fadeTween = TweenService:Create(
		lbl,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	)
	riseTween:Play()
	fadeTween:Play()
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

	local dur = 0.3 / SpeedMultiplier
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
		Mutations = fighter.Mutations or {},
		CFrame = homeCF,
		Name = string.format("Arena_%s_%d", fighter.Side, fighter.SlotIndex),
		Parent = parent,
	})

	-- Ground highlight ring (shows Active Actor or Selected Target)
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

	-- Overhead mini HP billboard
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

	-- Clicking an Enemy 3D beast selects it as your target!
	if fighter.Side == "Enemy" then
		for _, desc in model:GetDescendants() do
			if desc:IsA("BasePart") then
				local cd = Instance.new("ClickDetector")
				cd.MaxActivationDistance = 200
				cd.Parent = desc
				cd.MouseClick:Connect(function()
					if OnEnemyClickedCallback then
						OnEnemyClickedCallback(fighter.SlotIndex)
					end
				end)
			end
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

function BattleArenaController.SetOnEnemyClicked(cb: (number) -> ())
	OnEnemyClickedCallback = cb
end

function BattleArenaController.SetSpeedMultiplier(mult: number)
	SpeedMultiplier = if mult >= 2 then 2 else 1
end

function BattleArenaController.StartBattle(state: BattleState, selectedEnemyTarget: number)
	BattleArenaController.EndBattle()

	ActiveTrove = Trove.new()
	local folder = Instance.new("Folder")
	folder.Name = "LocalBattleVisuals"
	folder.Parent = Workspace
	VisualFolder = folder
	ActiveTrove:Add(folder)
	FighterVisuals = {}

	local center = getArenaAnchor()

	for _, fighter in state.PlayerTeam do
		FighterVisuals[fighterKey("Player", fighter.SlotIndex)] =
			spawnFighterVisual(fighter, center, folder)
	end
	for _, fighter in state.EnemyTeam do
		FighterVisuals[fighterKey("Enemy", fighter.SlotIndex)] =
			spawnFighterVisual(fighter, center, folder)
	end

	-- Switch camera smoothly to cinematic 3v3 Arena vantage point
	local camera = Workspace.CurrentCamera
	if camera then
		SavedCameraType = camera.CameraType
		camera.CameraType = Enum.CameraType.Scriptable
		local camCF =
			CFrame.lookAt(center + Vector3.new(-4, 24, 46), center + Vector3.new(0, 4, -2))
		TweenService:Create(
			camera,
			TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = camCF }
		):Play()
	end

	BattleArenaController.SyncState(state, selectedEnemyTarget)
end

function BattleArenaController.SyncState(state: BattleState, selectedEnemyTarget: number)
	local activeSide = if state.ActiveActor then state.ActiveActor.Side else nil
	local activeSlot = if state.ActiveActor then state.ActiveActor.SlotIndex else nil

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
				local isActive = (activeSide == fighter.Side and activeSlot == fighter.SlotIndex)
				local isTarget = (
					fighter.Side == "Enemy" and selectedEnemyTarget == fighter.SlotIndex
				)

				if isActive then
					vis.Ring.Color = Color3.fromRGB(76, 242, 146)
					vis.Ring.Transparency = 0.15
				elseif isTarget then
					vis.Ring.Color = Color3.fromRGB(255, 64, 76)
					vis.Ring.Transparency = 0.12
				else
					vis.Ring.Color = if fighter.Side == "Player"
						then Color3.fromRGB(64, 152, 235)
						else Color3.fromRGB(210, 80, 88)
					vis.Ring.Transparency = 0.78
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
	selectedEnemyTarget: number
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
					-- Quick lunge toward target and snap back
					local dir = (targetVis.HomeCF.Position - actorVis.HomeCF.Position)
					local lungePos = actorVis.HomeCF.Position + dir * 0.42
					local lungeCF = CFrame.lookAt(lungePos, targetVis.HomeCF.Position)
					actorVis.Model:PivotTo(lungeCF)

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

					task.wait(0.22 / SpeedMultiplier)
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

			task.wait(0.18 / SpeedMultiplier)
		end

		BattleArenaController.SyncState(state, selectedEnemyTarget)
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
