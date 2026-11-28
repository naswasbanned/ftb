--!strict
-- Cartoon Medieval 3v3 Colosseum Arena Controller (per design.md §6.5 & §8)
-- Uses articulated BeastModelBuilder rigs + BeastAnimator (Attack/Hurt/Faint/Happy),
-- 70ms hit-stop, subtle camera shake, gold Highlight pulse on active/target fighter,
-- and FredokaOne outlined floating damage numbers!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Elements = require(Shared:WaitForChild("Data"):WaitForChild("Elements") :: ModuleScript)
local BeastModelBuilder =
	require(Shared:WaitForChild("Visuals"):WaitForChild("BeastModelBuilder") :: ModuleScript)

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Trove = require(Packages:WaitForChild("Trove") :: ModuleScript)

local BeastAnimator = require(script.Parent:WaitForChild("BeastAnimator") :: ModuleScript)

type BattleState = Types.BattleState
type BattleFighter = Types.BattleFighter
type TurnEvent = Types.TurnEvent

local BattleArenaController = {}

type FighterVisual = {
	Model: Model,
	Body: BasePart,
	HomeCF: CFrame,
	Ring: Part,
	HPBarFill: Frame,
	HPBarGhost: Frame,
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
local BaseBattleCameraCF: CFrame? = nil

local FALLBACK_CENTER = Vector3.new(0, 2.55, 0)

local function fighterKey(side: "Player" | "Enemy", slot: number): string
	return string.format("%s_%d", side, slot)
end

local function getStaticArena3v3(): Model?
	local arenas = Workspace:FindFirstChild("Arenas")
	if arenas then
		local a3 = arenas:FindFirstChild("Arena3v3")
		if a3 and a3:IsA("Model") then
			return a3
		end
	end
	return nil
end

local function getFormationCFrame(
	arenaModel: Model?,
	side: "Player" | "Enemy",
	slot: number
): CFrame
	if arenaModel then
		local prefix = if side == "Player" then "BlueSpawn_" else "RedSpawn_"
		local marker = arenaModel:FindFirstChild(prefix .. tostring(slot))
		if marker and marker:IsA("BasePart") then
			return marker.CFrame * CFrame.new(0, marker.Size.Y * 0.5, 0)
		end
	end

	local zOffsets = { -14, 0, 14 }
	local xOffset = if side == "Player" then -22 else 22
	if slot == 2 then
		xOffset = if side == "Player" then -28 else 28
	end
	local pos = Vector3.new(
		FALLBACK_CENTER.X + xOffset,
		FALLBACK_CENTER.Y,
		FALLBACK_CENTER.Z + (zOffsets[slot] or 0)
	)
	local lookTarget = Vector3.new(FALLBACK_CENTER.X - xOffset, FALLBACK_CENTER.Y, pos.Z)
	return CFrame.lookAt(pos, lookTarget)
end

local function getBattleCameraCFrame(arenaModel: Model?): CFrame
	if arenaModel then
		local camAnchor = arenaModel:FindFirstChild("CameraAnchor")
		if camAnchor and camAnchor:IsA("BasePart") then
			return camAnchor.CFrame
		end
	end
	return CFrame.lookAt(
		FALLBACK_CENTER + Vector3.new(-3, 25, 45),
		FALLBACK_CENTER + Vector3.new(0, 4, -2)
	)
end

-- Subtle camera hit-shake (design.md §8: 0.15s small shake)
local function playCameraShake(intensity: number)
	local camera = Workspace.CurrentCamera
	local baseCF = BaseBattleCameraCF
	if not camera or not baseCF then
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		local dur = 0.15
		while os.clock() - t0 < dur and VisualFolder do
			local decay = 1 - ((os.clock() - t0) / dur)
			local rx = (math.random() - 0.5) * 2 * intensity * decay
			local ry = (math.random() - 0.5) * 2 * intensity * decay
			camera.CFrame = baseCF * CFrame.new(rx, ry, 0)
			task.wait()
		end
		if VisualFolder and BaseBattleCameraCF then
			camera.CFrame = BaseBattleCameraCF
		end
	end)
end

-- Cartoon Medieval Floating Damage Number (FredokaOne + thick Outline stroke — design.md §8)
local function spawnFloatingNumber(position: Vector3, text: string, color: Color3, isBig: boolean?)
	if not VisualFolder then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "DmgPop"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CFrame = CFrame.new(position + Vector3.new(0, 4.4, 0))
	anchor.Parent = VisualFolder

	local bb = Instance.new("BillboardGui")
	bb.Size = if isBig then UDim2.fromOffset(220, 56) else UDim2.fromOffset(175, 44)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = color
	lbl.Font = Theme.Font.Body
	lbl.TextScaled = true
	lbl.Text = text
	lbl.Parent = bb

	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Color.Outline
	stroke.Thickness = if isBig then 3.2 else 2.4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Parent = lbl

	local dur = 0.8 / SpeedMultiplier
	TweenService:Create(
		anchor,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = anchor.CFrame * CFrame.new(0, 4.8, 0) }
	):Play()
	TweenService:Create(
		lbl,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1 }
	):Play()
	TweenService:Create(
		stroke,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Transparency = 1 }
	):Play()
	task.delay(dur + 0.05, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

-- Stylized Cartoon Starburst Hit VFX (design.md §8)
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
	sphere.Transparency = 0.18
	sphere.Anchored = true
	sphere.CanCollide = false
	sphere.Parent = VisualFolder

	local dur = 0.26 / SpeedMultiplier
	TweenService:Create(
		sphere,
		TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(8.2, 8.2, 8.2), Transparency = 1 }
	):Play()

	for _ = 1, 5 do
		local spark = Instance.new("Part")
		spark.Size = Vector3.new(0.75, 0.75, 0.75)
		spark.Color = Theme.Color.Gold
		spark.Material = Enum.Material.Neon
		spark.Anchored = true
		spark.CanCollide = false
		spark.CFrame = CFrame.new(position)
			* CFrame.Angles(math.random(), math.random(), math.random())
		spark.Parent = VisualFolder
		local dir = Vector3.new(math.random(-10, 10), math.random(2, 12), math.random(-10, 10)).Unit
			* 5.5
		TweenService:Create(
			spark,
			TweenInfo.new(dur * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = position + dir, Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }
		):Play()
		task.delay(dur * 1.3, function()
			if spark.Parent then
				spark:Destroy()
			end
		end)
	end

	task.delay(dur + 0.05, function()
		if sphere.Parent then
			sphere:Destroy()
		end
	end)
end

local function spawnFighterVisual(
	fighter: BattleFighter,
	arenaModel: Model?,
	parent: Folder
): FighterVisual
	local homeCF = getFormationCFrame(arenaModel, fighter.Side, fighter.SlotIndex)

	local model, body = BeastModelBuilder.Build({
		SpeciesId = fighter.SpeciesId,
		Level = fighter.Level,
		Stage = fighter.Stage,
		Mutations = fighter.Cosmetics or {},
		CFrame = homeCF,
		Name = string.format("Arena_%s_%d", fighter.Side, fighter.SlotIndex),
		Parent = parent,
		IsBattle = true,
		IsEnemy = fighter.Side == "Enemy",
		IsRoaming = false,
	})

	local ring = Instance.new("Part")
	ring.Name = "HighlightRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.25, 8.2, 8.2)
	ring.CFrame = CFrame.new(homeCF.Position + Vector3.new(0, 0.15, 0))
		* CFrame.Angles(0, 0, math.rad(90))
	ring.Color = if fighter.Side == "Player" then Theme.Color.Gold else Theme.Color.Ribbon
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.72
	ring.Anchored = true
	ring.CanCollide = false
	ring.Parent = parent

	-- Cartoon Medieval Overhead Mini Stat Bar (design.md §6.5)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(5.6, 1.55)
	gui.StudsOffset = Vector3.new(0, 4.6, 0)
	gui.AlwaysOnTop = true
	gui.Parent = body

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Theme.Color.WoodDark
	card.BackgroundTransparency = 0.08
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Color = Theme.Color.Outline
	stroke.Thickness = 2.2
	stroke.Parent = card

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.fromScale(0.92, 0.42)
	nameLbl.Position = UDim2.fromScale(0.04, 0.05)
	nameLbl.BackgroundTransparency = 1
	nameLbl.TextColor3 = Theme.Color.Cream
	nameLbl.TextStrokeColor3 = Theme.Color.Outline
	nameLbl.TextStrokeTransparency = 0.1
	nameLbl.Font = Theme.Font.Body
	nameLbl.TextScaled = true
	nameLbl.Text = string.format("%s Lv.%d", fighter.Name, fighter.Level)
	nameLbl.Parent = card

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.fromScale(0.9, 0.38)
	barBg.Position = UDim2.fromScale(0.05, 0.52)
	barBg.BackgroundColor3 = Theme.Color.Outline
	barBg.BorderSizePixel = 0
	barBg.Parent = card
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.28, 0)
	bc.Parent = barBg

	-- Pale ghost damage bar that drains 0.4s later (design.md §5.3 StatBar!)
	local barGhost = Instance.new("Frame")
	barGhost.Size = UDim2.fromScale(1, 1)
	barGhost.BackgroundColor3 = Theme.Color.Cream
	barGhost.BackgroundTransparency = 0.3
	barGhost.BorderSizePixel = 0
	barGhost.Parent = barBg
	local gc = Instance.new("UICorner")
	gc.CornerRadius = UDim.new(0.28, 0)
	gc.Parent = barGhost

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(1, 1)
	barFill.BackgroundColor3 = if fighter.Side == "Player"
		then Theme.Color.Health
		else Theme.Color.Danger
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	local fc = Instance.new("UICorner")
	fc.CornerRadius = UDim.new(0.28, 0)
	fc.Parent = barFill

	local hpLbl = Instance.new("TextLabel")
	hpLbl.Size = UDim2.fromScale(0.94, 0.9)
	hpLbl.Position = UDim2.fromScale(0.03, 0.05)
	hpLbl.BackgroundTransparency = 1
	hpLbl.TextColor3 = Theme.Color.Cream
	hpLbl.TextStrokeColor3 = Theme.Color.Outline
	hpLbl.TextStrokeTransparency = 0.1
	hpLbl.Font = Theme.Font.Body
	hpLbl.TextScaled = true
	hpLbl.Text = string.format("%d/%d", fighter.HP, fighter.MaxHP)
	hpLbl.Parent = barBg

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
		HPBarGhost = barGhost,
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

	local arenaModel = getStaticArena3v3()

	for _, fighter in state.PlayerTeam do
		FighterVisuals[fighterKey("Player", fighter.SlotIndex)] =
			spawnFighterVisual(fighter, arenaModel, folder)
	end
	for _, fighter in state.EnemyTeam do
		FighterVisuals[fighterKey("Enemy", fighter.SlotIndex)] =
			spawnFighterVisual(fighter, arenaModel, folder)
	end

	local camera = Workspace.CurrentCamera
	if camera then
		SavedCameraType = camera.CameraType
		camera.CameraType = Enum.CameraType.Scriptable
		local targetCF = getBattleCameraCFrame(arenaModel)
		BaseBattleCameraCF = targetCF
		TweenService:Create(
			camera,
			TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = targetCF }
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
			TweenService:Create(
				vis.HPBarFill,
				TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = UDim2.fromScale(ratio, 1) }
			):Play()
			task.delay(0.35, function()
				if vis.HPBarGhost.Parent then
					TweenService:Create(
						vis.HPBarGhost,
						TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ Size = UDim2.fromScale(ratio, 1) }
					):Play()
				end
			end)
			vis.HPLabel.Text = string.format("%d/%d", fighter.HP, fighter.MaxHP)

			local hl = vis.Model:FindFirstChild("CartoonOutline")

			if fighter.HP <= 0 and not vis.KnockedOut then
				vis.KnockedOut = true
				BeastAnimator.PlayAction(vis.Model, "Faint")
				vis.Ring.Transparency = 1
				if hl and hl:IsA("Highlight") then
					hl.OutlineColor = Theme.Color.Outline
				end
			elseif fighter.HP > 0 then
				if fighter.Side == "Player" then
					if fighter.HasActedThisTurn then
						vis.Ring.Color = Theme.Color.MetalDark
						vis.Ring.Transparency = 0.85
						if hl and hl:IsA("Highlight") then
							hl.OutlineColor = Theme.Color.Outline
						end
					elseif selectedAlly == fighter.SlotIndex then
						-- Selected fighter gets a Gold Highlight outline + glowing ring (design.md §6.5)!
						vis.Ring.Color = Theme.Color.Gold
						vis.Ring.Transparency = 0.14
						if hl and hl:IsA("Highlight") then
							hl.OutlineColor = Theme.Color.Gold
						end
					else
						vis.Ring.Color = Theme.Color.Energy
						vis.Ring.Transparency = 0.58
						if hl and hl:IsA("Highlight") then
							hl.OutlineColor = Theme.Color.Outline
						end
					end
				else
					if selectedEnemy == fighter.SlotIndex then
						vis.Ring.Color = Theme.Color.Ribbon
						vis.Ring.Transparency = 0.14
						if hl and hl:IsA("Highlight") then
							hl.OutlineColor = Theme.Color.Gold
						end
					else
						vis.Ring.Color = Theme.Color.RibbonDark
						vis.Ring.Transparency = 0.78
						if hl and hl:IsA("Highlight") then
							hl.OutlineColor = Theme.Color.Outline
						end
					end
				end
			end
		end
	end

	updateTeam(state.PlayerTeam)
	updateTeam(state.EnemyTeam)
end

-- Staggered team celebration on Victory (design.md §6.5: 0.15s per beast!)
function BattleArenaController.CelebrateVictory()
	for slot = 1, 3 do
		local vis = FighterVisuals[fighterKey("Player", slot)]
		if vis and not vis.KnockedOut then
			task.delay((slot - 1) * 0.15, function()
				if vis.Model.Parent then
					BeastAnimator.PlayAction(vis.Model, "Happy")
				end
			end)
		end
	end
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
					BeastAnimator.PlayAction(actorVis.Model, "Attack")
					local dir = (targetVis.HomeCF.Position - actorVis.HomeCF.Position)
					local lungePos = actorVis.HomeCF.Position + dir * 0.36
					actorVis.Model:PivotTo(CFrame.lookAt(lungePos, targetVis.HomeCF.Position))

					-- Hit-stop (70ms) + screen shake + white flash hurt animation!
					task.wait(0.07 / SpeedMultiplier)
					BeastAnimator.PlayAction(targetVis.Model, "Hurt")
					playCameraShake(if ev.IsCrit then 0.55 else 0.28)

					local isBig = ev.IsCrit == true
						or (ev.Effectiveness ~= nil and ev.Effectiveness > 1)
					local numColor = if ev.IsCrit
						then Theme.Color.Gold
						elseif ev.Effectiveness and ev.Effectiveness > 1 then Theme.Color.Danger
						else Theme.Color.Cream
					local burstColor = if ev.IsCrit
						then Theme.Color.Gold
						elseif ev.Effectiveness and ev.Effectiveness > 1 then Theme.Color.Danger
						else Theme.Color.Energy

					spawnHitBurst(targetVis.Body.Position, burstColor)

					local dmgText = string.format("-%d", ev.Damage or 0)
					if ev.IsCrit then
						dmgText ..= " CRIT!"
					elseif ev.Effectiveness and ev.Effectiveness > 1 then
						dmgText ..= " SUPER!"
					end
					spawnFloatingNumber(targetVis.Body.Position, dmgText, numColor, isBig)

					task.wait(0.22 / SpeedMultiplier)
					if actorVis.Model.Parent and not actorVis.KnockedOut then
						actorVis.Model:PivotTo(actorVis.HomeCF)
					end
				end
			elseif ev.Kind == "Shield" and ev.ActorSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				if actorVis then
					spawnHitBurst(actorVis.Body.Position, Theme.Color.Shield)
					spawnFloatingNumber(
						actorVis.Body.Position,
						"+SHIELD",
						Theme.Color.Shield,
						false
					)
				end
			elseif ev.Kind == "Heal" and ev.ActorSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				if actorVis then
					BeastAnimator.PlayAction(actorVis.Model, "Happy")
					spawnFloatingNumber(actorVis.Body.Position, "+HEAL", Theme.Color.Success, false)
				end
			elseif ev.Kind == "StatusTick" and ev.ActorSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				if actorVis then
					BeastAnimator.PlayAction(actorVis.Model, "Hurt")
					spawnFloatingNumber(
						actorVis.Body.Position,
						string.format("-%d DoT", ev.Damage or 0),
						Theme.Color.Danger,
						false
					)
				end
			elseif ev.Kind == "StatusApplied" and ev.ActorSlot then
				local actorVis = FighterVisuals[fighterKey(ev.ActorSide, ev.ActorSlot)]
				if actorVis then
					local col = Elements.Colors.Void
					spawnFloatingNumber(
						actorVis.Body.Position,
						"STATUS!",
						Color3.fromRGB(col[1], col[2], col[3]),
						false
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
	BaseBattleCameraCF = nil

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
