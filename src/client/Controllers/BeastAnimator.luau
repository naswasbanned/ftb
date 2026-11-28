--!strict
-- Phase 3 Expressive 60 FPS Cartoon-Medieval Beast Animator
-- Animates every Motor6D-rigged 3D MeshPart & procedural beast (Plot Pens, Roaming Courtyard, 3v3 Colosseum, Raid Arena):
--   • Layered Idle Breathing, Curious Head Look/Tilt, Tail Wag, Wing Beats & Mushroom Cap Jiggle
--   • Live Open-Field Roaming AI (smooth courtyard wandering with 4-leg alternating trot gait & rest pauses!)
--   • Juicy One-Shots: Eat (3-bite chomp + happy bounce), Happy (leap + 360° celebration spin),
--     Attack (coiled crouch -> explosive pounce lunge & wing sweep), Hurt (stagger + white flash),
--     Faint (smooth slump topple), and Evolve (levitation spin + landing bounce)!

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)

local BeastAnimator = {}

type ActionState = {
	Kind: "Eat" | "Happy" | "Attack" | "Hurt" | "Faint" | "Evolve",
	StartTime: number,
	Duration: number,
}

type RoamState = {
	HomePos: Vector3,
	CurrentPos: Vector3,
	TargetPos: Vector3,
	FacingYaw: number,
	Moving: boolean,
	NextSwitchTime: number,
	WalkSpeed: number,
}

type RigEntry = {
	Model: Model,
	RootPart: BasePart?,
	Archetype: string,
	IsRoaming: boolean,
	Phase: number,
	Motors: { [string]: Motor6D },
	BaseC0: { [string]: CFrame },
	Action: ActionState?,
	Fainted: boolean,
	FaintBlend: number,
	Roam: RoamState?,
}

local Rigs: { [Model]: RigEntry } = {}
local Started = false

local function shortestAngleDelta(fromAng: number, toAng: number): number
	local diff = (toAng - fromAng + math.pi) % (math.pi * 2) - math.pi
	return diff
end

local function registerBeast(inst: Instance)
	if not inst:IsA("Model") or Rigs[inst] then
		return
	end
	local motors: { [string]: Motor6D } = {}
	local baseC0: { [string]: CFrame } = {}

	for _, desc in inst:GetDescendants() do
		if desc:IsA("Motor6D") then
			motors[desc.Name] = desc
			baseC0[desc.Name] = desc.C0
		end
	end

	if not next(motors) then
		return
	end

	local arch = inst:GetAttribute("Archetype")
	local isRoaming = inst:GetAttribute("IsRoaming") == true
	local root = inst.PrimaryPart
	local roamState: RoamState? = nil

	if isRoaming and root then
		local pos = root.Position
		local _, yaw, _ = root.CFrame:ToOrientation()
		roamState = {
			HomePos = pos,
			CurrentPos = pos,
			TargetPos = pos,
			FacingYaw = yaw,
			Moving = false,
			NextSwitchTime = os.clock() + 1.2 + math.random() * 2.4,
			WalkSpeed = 4.6 + math.random() * 1.8,
		}
	end

	Rigs[inst] = {
		Model = inst,
		RootPart = root,
		Archetype = if typeof(arch) == "string" then arch else "BoarHound",
		IsRoaming = isRoaming,
		Phase = math.random() * math.pi * 2,
		Motors = motors,
		BaseC0 = baseC0,
		Action = nil,
		Fainted = false,
		FaintBlend = 0,
		Roam = roamState,
	}
end

local function unregisterBeast(inst: Instance)
	if inst:IsA("Model") then
		Rigs[inst] = nil
	end
end

local function spawnCartoonPuff(position: Vector3, color: Color3, count: number)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Name = "CartoonPuff"
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(0.62, 0.62, 0.62)
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Position = position
			+ Vector3.new(math.random(-20, 20) * 0.08, 0.8, math.random(-20, 20) * 0.08)
		p.Parent = Workspace

		local targetPos = p.Position
			+ Vector3.new(
				math.random(-24, 24) * 0.12,
				math.random(22, 42) * 0.1,
				math.random(-24, 24) * 0.12
			)
		TweenService:Create(
			p,
			TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = targetPos, Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }
		):Play()
		task.delay(0.6, function()
			if p.Parent then
				p:Destroy()
			end
		end)
	end
end

local function flashHighlight(model: Model, color: Color3, duration: number)
	local hl = model:FindFirstChild("CartoonOutline")
	if hl and hl:IsA("Highlight") then
		hl.FillColor = color
		hl.FillTransparency = 0.25
		TweenService:Create(
			hl,
			TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ FillTransparency = 1 }
		):Play()
	end
end

local function setMotor(rig: RigEntry, name: string, offset: CFrame)
	local m = rig.Motors[name]
	local b = rig.BaseC0[name]
	if m and b then
		m.C0 = b * offset
	end
end

local function stepRoamAI(rig: RigEntry, t: number, dt: number): boolean
	local roam = rig.Roam
	local root = rig.RootPart
	if not roam or not root or rig.Fainted or rig.Action then
		return false
	end

	if t >= roam.NextSwitchTime then
		if roam.Moving then
			roam.Moving = false
			roam.NextSwitchTime = t + 2.0 + math.random() * 2.8
		else
			local angle = math.random() * math.pi * 2
			local dist = 6 + math.random() * 14
			roam.TargetPos = roam.HomePos
				+ Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
			roam.Moving = true
			roam.NextSwitchTime = t + 4.5 + math.random() * 2.0
		end
	end

	if roam.Moving then
		local delta = Vector3.new(
			roam.TargetPos.X - roam.CurrentPos.X,
			0,
			roam.TargetPos.Z - roam.CurrentPos.Z
		)
		local dist = delta.Magnitude
		if dist < 0.8 then
			roam.Moving = false
			roam.NextSwitchTime = t + 2.0 + math.random() * 2.5
			return false
		end

		local dir = delta / dist
		local desiredYaw = math.atan2(-dir.X, -dir.Z)
		local yawDelta = shortestAngleDelta(roam.FacingYaw, desiredYaw)
		roam.FacingYaw += yawDelta * math.min(1, dt * 6.0)

		local stepDist = math.min(dist, roam.WalkSpeed * dt)
		roam.CurrentPos += dir * stepDist
		root.CFrame = CFrame.new(roam.CurrentPos) * CFrame.Angles(0, roam.FacingYaw, 0)
		return true
	end

	return false
end

local function updateRig(rig: RigEntry, t: number, dt: number)
	if not rig.Model.Parent then
		Rigs[rig.Model] = nil
		return
	end

	local isWalking = stepRoamAI(rig, t, dt)

	local p = t + rig.Phase
	local bodyOff = CFrame.new()
	local headOff = CFrame.new()
	local jawOff = CFrame.new()
	local tailOff = CFrame.new()
	local wingLOff = CFrame.new()
	local wingROff = CFrame.new()
	local seg1Off = CFrame.new()
	local seg2Off = CFrame.new()
	local legFLOff = CFrame.new()
	local legFROff = CFrame.new()
	local legBLOff = CFrame.new()
	local legBROff = CFrame.new()
	local frontLegsOff = CFrame.new()
	local backLegsOff = CFrame.new()
	local legsOff = CFrame.new()

	-- Smooth Faint Topple Interpolation
	if rig.Fainted then
		rig.FaintBlend = math.min(1, rig.FaintBlend + dt * 3.8)
		local fb = rig.FaintBlend * rig.FaintBlend * (3 - 2 * rig.FaintBlend)
		bodyOff = CFrame.new(0, -0.78 * fb, 0) * CFrame.Angles(0, 0, math.rad(82 * fb))
		headOff = CFrame.Angles(math.rad(18 * fb), 0, math.rad(16 * fb))
		wingLOff = CFrame.Angles(0, 0, math.rad(-25 * fb))
		wingROff = CFrame.Angles(0, 0, math.rad(25 * fb))
	else
		rig.FaintBlend = 0
		local breath = math.sin(p * 2.8)
		local secondary = math.sin(p * 1.4 + 0.7)
		local slowLook = math.sin(p * 0.95) * 0.7 + math.sin(p * 2.15) * 0.3
		local tailWag = math.sin(p * 5.6)

		if isWalking then
			-- Expressive Walking / Trotting Gait!
			local stride = p * 8.2
			local stepA = math.sin(stride)
			local bounce = math.abs(math.cos(stride))
			local strideAmp = if rig.Archetype == "SlimeCap" then 0.36 else 0.44

			bodyOff = CFrame.new(
				0,
				bounce * (if rig.Archetype == "SlimeCap" then 0.48 else 0.24),
				0
			) * CFrame.Angles(math.sin(stride) * 0.05, 0, stepA * 0.06)
			headOff = CFrame.Angles(-bounce * 0.08, stepA * 0.08, -stepA * 0.05)
			tailOff = CFrame.Angles(0.16, math.sin(stride * 1.2) * 0.45, 0)

			legFLOff = CFrame.Angles(stepA * strideAmp, 0, 0)
			legBROff = CFrame.Angles(stepA * strideAmp, 0, 0)
			legFROff = CFrame.Angles(-stepA * strideAmp, 0, 0)
			legBLOff = CFrame.Angles(-stepA * strideAmp, 0, 0)
			frontLegsOff = CFrame.Angles(stepA * strideAmp * 0.75, 0, 0)
			backLegsOff = CFrame.Angles(-stepA * strideAmp * 0.75, 0, 0)
			legsOff = CFrame.Angles(stepA * strideAmp * 0.45, 0, 0)

			local flap = math.sin(stride * 0.7)
			wingLOff = CFrame.Angles(0, 0, flap * 0.32 + 0.12)
			wingROff = CFrame.Angles(0, 0, -flap * 0.32 - 0.12)
		else
			-- Expressive Standing Idle Personality!
			local bobAmp = if rig.Archetype == "SlimeCap" then 0.24 else 0.13
			bodyOff = CFrame.new(0, breath * bobAmp, 0)
				* CFrame.Angles(breath * 0.035, 0, secondary * 0.025)
			headOff = CFrame.Angles(math.sin(p * 2.1) * 0.07, slowLook * 0.24, slowLook * 0.08)
			jawOff = CFrame.Angles(math.max(0, breath) * 0.09, 0, 0)
			tailOff = CFrame.Angles(math.sin(p * 2.6) * 0.12, tailWag * 0.38, 0)

			-- Majestic rhythmic wing breathing for WingedDrake & Cockatrice!
			local flap = math.sin(p * 3.2)
			wingLOff = CFrame.Angles(0, 0, flap * 0.34 + 0.08)
			wingROff = CFrame.Angles(0, 0, -flap * 0.34 - 0.08)

			-- Serpent undulation for CoiledWyrm!
			local wave = math.sin(p * 3.4)
			seg1Off = CFrame.Angles(0, wave * 0.24, 0)
			seg2Off = CFrame.Angles(0, -wave * 0.30, 0)

			-- Subtle weight-shift on legs
			local sway = math.sin(p * 2.8) * 0.05
			legFLOff = CFrame.Angles(sway, 0, 0)
			legFROff = CFrame.Angles(-sway, 0, 0)
			legBLOff = CFrame.Angles(-sway * 0.8, 0, 0)
			legBROff = CFrame.Angles(sway * 0.8, 0, 0)
			frontLegsOff = CFrame.Angles(sway, 0, 0)
			backLegsOff = CFrame.Angles(-sway, 0, 0)
		end
	end

	-- One-Shot Action Overlay (Eat, Happy, Attack, Hurt, Evolve)
	local act = rig.Action
	if act then
		local alpha = (t - act.StartTime) / math.max(0.01, act.Duration)
		if alpha >= 1 then
			rig.Action = nil
		else
			local s = math.sin(alpha * math.pi)
			if act.Kind == "Eat" then
				-- Excited 3-bite chomp + eager head dip + joyful bounce & tail wag!
				local chomp = math.abs(math.sin(alpha * math.pi * 3))
				jawOff = CFrame.Angles(chomp * 0.78, 0, 0)
				headOff *= CFrame.Angles(
					chomp * 0.26 - 0.14,
					0,
					math.sin(alpha * math.pi * 6) * 0.08
				)
				bodyOff *= CFrame.new(0, math.sin(alpha * math.pi * 3) * 0.34, 0)
				tailOff = CFrame.Angles(0.28, math.sin(alpha * math.pi * 8) * 0.75, 0)
				wingLOff = CFrame.Angles(0, 0, chomp * 0.42)
				wingROff = CFrame.Angles(0, 0, -chomp * 0.42)
			elseif act.Kind == "Happy" then
				-- Energetic joyful double-leap + 360° celebration spin + wing flourish!
				local hop = math.abs(math.sin(alpha * math.pi * 2))
				bodyOff *= CFrame.new(0, hop * 1.55, 0) * CFrame.Angles(0, alpha * math.pi * 2, 0)
				headOff *= CFrame.Angles(-0.24 * hop, 0, 0)
				tailOff = CFrame.Angles(0.35, math.sin(alpha * math.pi * 10) * 0.82, 0)
				wingLOff = CFrame.Angles(0, 0, 0.82 * hop)
				wingROff = CFrame.Angles(0, 0, -0.82 * hop)
				legFLOff = CFrame.Angles(-0.5 * hop, 0, 0)
				legFROff = CFrame.Angles(-0.5 * hop, 0, 0)
				legBLOff = CFrame.Angles(0.5 * hop, 0, 0)
				legBROff = CFrame.Angles(0.5 * hop, 0, 0)
				frontLegsOff = CFrame.Angles(-0.45 * hop, 0, 0)
				backLegsOff = CFrame.Angles(0.45 * hop, 0, 0)
				legsOff = CFrame.Angles(0.32 * hop, 0, 0)
			elseif act.Kind == "Attack" then
				-- Anticipation crouch/coil (0..0.32) -> Explosive forward pounce & wing sweep (0.32..1.0)
				if alpha < 0.32 then
					local pull = alpha / 0.32
					bodyOff *= CFrame.new(0, -0.22 * pull, 0.95 * pull) * CFrame.Angles(
						0.22 * pull,
						0,
						0
					)
					headOff *= CFrame.Angles(-0.18 * pull, 0, 0)
					jawOff = CFrame.Angles(0.72 * pull, 0, 0)
					wingLOff = CFrame.Angles(0, 0, 0.88 * pull)
					wingROff = CFrame.Angles(0, 0, -0.88 * pull)
					legFLOff = CFrame.Angles(-0.45 * pull, 0, 0)
					legFROff = CFrame.Angles(-0.45 * pull, 0, 0)
					frontLegsOff = CFrame.Angles(-0.42 * pull, 0, 0)
					legsOff = CFrame.Angles(-0.22 * pull, 0, 0)
				else
					local strike = math.sin(((alpha - 0.32) / 0.68) * math.pi)
					bodyOff *= CFrame.new(0, 0.52 * strike, -1.75 * strike) * CFrame.Angles(
						-0.26 * strike,
						0,
						0
					)
					headOff *= CFrame.Angles(0.24 * strike, 0, 0)
					jawOff = CFrame.Angles(0.25 * strike, 0, 0)
					wingLOff = CFrame.Angles(0, 0, -0.72 * strike)
					wingROff = CFrame.Angles(0, 0, 0.72 * strike)
					legFLOff = CFrame.Angles(0.65 * strike, 0, 0)
					legFROff = CFrame.Angles(0.65 * strike, 0, 0)
					legBLOff = CFrame.Angles(-0.55 * strike, 0, 0)
					legBROff = CFrame.Angles(-0.55 * strike, 0, 0)
					frontLegsOff = CFrame.Angles(0.55 * strike, 0, 0)
					backLegsOff = CFrame.Angles(-0.45 * strike, 0, 0)
					legsOff = CFrame.Angles(0.32 * strike, 0, 0)
				end
			elseif act.Kind == "Hurt" then
				-- Crisp knockback flinch + stagger wobble
				bodyOff *= CFrame.new(0, -0.25 * s, 0.95 * s) * CFrame.Angles(
					0.35 * s,
					0,
					math.sin(alpha * math.pi * 4) * 0.24
				)
				headOff *= CFrame.Angles(0.38 * s, 0, 0)
				wingLOff = CFrame.Angles(0, 0, -0.45 * s)
				wingROff = CFrame.Angles(0, 0, 0.45 * s)
			elseif act.Kind == "Evolve" then
				-- Heroic rising levitation + accelerating spin + wing flare!
				bodyOff *= CFrame.new(0, s * 2.5, 0) * CFrame.Angles(0, alpha * math.pi * 4, 0)
				headOff *= CFrame.Angles(-0.28 * s, 0, 0)
				wingLOff = CFrame.Angles(0, 0, 0.92 * s)
				wingROff = CFrame.Angles(0, 0, -0.92 * s)
			end
		end
	end

	setMotor(rig, "Motor_Body", bodyOff)
	setMotor(rig, "Motor_Head", headOff)
	setMotor(rig, "Motor_Jaw", jawOff)
	setMotor(rig, "Motor_Tail", tailOff)
	setMotor(rig, "Motor_WingL", wingLOff)
	setMotor(rig, "Motor_WingR", wingROff)
	setMotor(rig, "Motor_Seg1", seg1Off)
	setMotor(rig, "Motor_Seg2", seg2Off)
	setMotor(rig, "Motor_LegFL", legFLOff)
	setMotor(rig, "Motor_LegFR", legFROff)
	setMotor(rig, "Motor_LegBL", legBLOff)
	setMotor(rig, "Motor_LegBR", legBROff)
	setMotor(rig, "Motor_FrontLegs", frontLegsOff)
	setMotor(rig, "Motor_BackLegs", backLegsOff)
	setMotor(rig, "Motor_Legs", legsOff)
end

function BeastAnimator.PlayAction(
	model: Model?,
	kind: "Eat" | "Happy" | "Attack" | "Hurt" | "Faint" | "Evolve"
)
	if not model then
		return
	end
	if not Rigs[model] then
		registerBeast(model)
	end
	local rig = Rigs[model]
	if not rig then
		return
	end

	local body = model:FindFirstChild("Body")
	local bodyPos = if body and body:IsA("BasePart")
		then body.Position
		else model:GetPivot().Position

	if kind == "Faint" then
		rig.Fainted = true
		rig.Action = nil
		return
	end

	rig.Fainted = false
	local durations = {
		Eat = 0.55,
		Happy = 0.92,
		Attack = 0.46,
		Hurt = 0.36,
		Evolve = 1.25,
	}
	rig.Action = {
		Kind = kind,
		StartTime = os.clock(),
		Duration = durations[kind] or 0.5,
	}

	if kind == "Eat" then
		spawnCartoonPuff(bodyPos, Theme.Color.Health, 3)
		spawnCartoonPuff(bodyPos, Theme.Color.Gold, 3)
	elseif kind == "Happy" then
		spawnCartoonPuff(bodyPos, Theme.Color.Gold, 6)
		spawnCartoonPuff(bodyPos, Theme.Color.Leaf, 4)
	elseif kind == "Hurt" then
		flashHighlight(model, Color3.new(1, 1, 1), 0.18)
	elseif kind == "Evolve" then
		flashHighlight(model, Theme.Color.Gold, 0.55)
		spawnCartoonPuff(bodyPos, Theme.Color.Gold, 10)
	end
end

function BeastAnimator.FindPlotBeastByUid(beastUid: string): Model?
	local targetName = "PenBeast_" .. beastUid
	local plotPads = Workspace:FindFirstChild("PlotPads")
	if plotPads then
		for _, pad in plotPads:GetChildren() do
			local activeFolder = pad:FindFirstChild("ActiveBeasts")
			if activeFolder then
				local found = activeFolder:FindFirstChild(targetName)
				if found and found:IsA("Model") then
					return found
				end
			end
		end
	end
	return nil
end

function BeastAnimator.Init()
	if Started then
		return
	end
	Started = true

	for _, inst in CollectionService:GetTagged("AnimatedBeast") do
		registerBeast(inst)
	end
	CollectionService:GetInstanceAddedSignal("AnimatedBeast"):Connect(registerBeast)
	CollectionService:GetInstanceRemovedSignal("AnimatedBeast"):Connect(unregisterBeast)

	RunService.RenderStepped:Connect(function(dt: number)
		local t = os.clock()
		for _, rig in Rigs do
			updateRig(rig, t, dt)
		end
	end)
end

return BeastAnimator
