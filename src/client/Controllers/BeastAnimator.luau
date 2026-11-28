--!strict
-- Procedural 60 FPS Cartoon-Medieval Beast Animator (per design.md §6.1 & §6.3)
-- Animates every Motor6D-rigged beast (Plot Pens, Open Field & 3v3 Arena):
-- Idle breathing, head tilt, tail wag, wing flaps, serpent undulation,
-- plus juicy one-shots: Eat/Chomp, Happy, Attack, Hurt (flash), Faint, and Evolve!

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

type RigEntry = {
	Model: Model,
	Archetype: string,
	IsRoaming: boolean,
	Phase: number,
	Motors: { [string]: Motor6D },
	BaseC0: { [string]: CFrame },
	Action: ActionState?,
	Fainted: boolean,
}

local Rigs: { [Model]: RigEntry } = {}
local Started = false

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

	-- Only animate models that actually have our procedural Motor6Ds
	if not next(motors) then
		return
	end

	local arch = inst:GetAttribute("Archetype")
	Rigs[inst] = {
		Model = inst,
		Archetype = if typeof(arch) == "string" then arch else "BoarHound",
		IsRoaming = inst:GetAttribute("IsRoaming") == true,
		Phase = math.random() * math.pi * 2,
		Motors = motors,
		BaseC0 = baseC0,
		Action = nil,
		Fainted = false,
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
		p.Size = Vector3.new(0.65, 0.65, 0.65)
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide = false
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

local function updateRig(rig: RigEntry, t: number)
	if not rig.Model.Parent then
		Rigs[rig.Model] = nil
		return
	end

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

	-- Base Idle Animation (always warm & alive!)
	if rig.Fainted then
		bodyOff = CFrame.new(0, -0.75, 0) * CFrame.Angles(0, 0, math.rad(78))
		headOff = CFrame.Angles(math.rad(16), 0, math.rad(14))
	else
		local breath = math.sin(p * 3.0)
		local slowLook = math.sin(p * 1.15)
		local tailWag = math.sin(p * 5.2)

		local bobAmp = if rig.Archetype == "SlimeCap" then 0.24 else 0.12
		bodyOff = CFrame.new(0, breath * bobAmp, 0) * CFrame.Angles(breath * 0.03, 0, 0)
		headOff = CFrame.Angles(math.sin(p * 2.1) * 0.06, slowLook * 0.18, slowLook * 0.06)
		jawOff = CFrame.Angles(math.max(0, breath) * 0.08, 0, 0)
		tailOff = CFrame.Angles(math.sin(p * 2.6) * 0.10, tailWag * 0.34, 0)

		-- Flapping Wings for WingedDrake & Cockatrice!
		local flap = math.sin(p * 4.4)
		wingLOff = CFrame.Angles(0, 0, flap * 0.38)
		wingROff = CFrame.Angles(0, 0, -flap * 0.38)

		-- Serpent Undulation for CoiledWyrm!
		local wave = math.sin(p * 3.4)
		seg1Off = CFrame.Angles(0, wave * 0.22, 0)
		seg2Off = CFrame.Angles(0, -wave * 0.28, 0)

		-- Gentle playful leg shift (stronger bounce if roaming open field)
		if rig.IsRoaming then
			local trot = math.sin(p * 5.6) * 0.28
			legFLOff = CFrame.Angles(trot, 0, 0)
			legBROff = CFrame.Angles(trot, 0, 0)
			legFROff = CFrame.Angles(-trot, 0, 0)
			legBLOff = CFrame.Angles(-trot, 0, 0)
			bodyOff *= CFrame.new(0, math.abs(math.sin(p * 5.6)) * 0.18, 0)
		else
			local sway = math.sin(p * 3.0) * 0.05
			legFLOff = CFrame.Angles(sway, 0, 0)
			legFROff = CFrame.Angles(-sway, 0, 0)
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
				-- Chomp twice + happy squash bounce!
				local chomp = math.abs(math.sin(alpha * math.pi * 2))
				jawOff = CFrame.Angles(chomp * 0.72, 0, 0)
				headOff *= CFrame.Angles(-chomp * 0.18, 0, 0)
				bodyOff *= CFrame.new(0, math.sin(alpha * math.pi * 2) * 0.35, 0)
				tailOff = CFrame.Angles(0.25, math.sin(alpha * math.pi * 6) * 0.65, 0)
			elseif act.Kind == "Happy" then
				-- Energetic joyful double-hop + wing cheer!
				local hop = math.abs(math.sin(alpha * math.pi * 2))
				bodyOff *= CFrame.new(0, hop * 1.45, 0) * CFrame.Angles(0, alpha * math.pi * 2, 0)
				headOff *= CFrame.Angles(-0.22 * hop, 0, 0)
				tailOff = CFrame.Angles(0.3, math.sin(alpha * math.pi * 8) * 0.75, 0)
				wingLOff = CFrame.Angles(0, 0, 0.75 * hop)
				wingROff = CFrame.Angles(0, 0, -0.75 * hop)
			elseif act.Kind == "Attack" then
				-- Anticipation pull-back (0..0.3) -> Fierce forward lunge & snap (0.3..0.75) -> Return
				if alpha < 0.3 then
					local pull = alpha / 0.3
					bodyOff *= CFrame.new(0, 0.25 * pull, 0.85 * pull) * CFrame.Angles(
						0.18 * pull,
						0,
						0
					)
					jawOff = CFrame.Angles(0.65 * pull, 0, 0)
					wingLOff = CFrame.Angles(0, 0, 0.8 * pull)
					wingROff = CFrame.Angles(0, 0, -0.8 * pull)
				else
					local strike = math.sin(((alpha - 0.3) / 0.7) * math.pi)
					bodyOff *= CFrame.new(0, 0.4 * strike, -1.6 * strike) * CFrame.Angles(
						-0.22 * strike,
						0,
						0
					)
					jawOff = CFrame.Angles(0.2 * strike, 0, 0)
					wingLOff = CFrame.Angles(0, 0, -0.65 * strike)
					wingROff = CFrame.Angles(0, 0, 0.65 * strike)
				end
			elseif act.Kind == "Hurt" then
				-- Knockback flinch + recoil wobble
				bodyOff *= CFrame.new(0, -0.25 * s, 0.9 * s) * CFrame.Angles(
					0.32 * s,
					0,
					math.sin(alpha * math.pi * 4) * 0.22
				)
				headOff *= CFrame.Angles(0.35 * s, 0, 0)
			elseif act.Kind == "Evolve" then
				-- Heroic rising spin + radiant burst!
				bodyOff *= CFrame.new(0, s * 2.2, 0) * CFrame.Angles(0, alpha * math.pi * 4, 0)
				wingLOff = CFrame.Angles(0, 0, 0.85 * s)
				wingROff = CFrame.Angles(0, 0, -0.85 * s)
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
		Eat = 0.45,
		Happy = 0.85,
		Attack = 0.42,
		Hurt = 0.34,
		Evolve = 1.15,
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

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, rig in Rigs do
			updateRig(rig, t)
		end
	end)
end

return BeastAnimator
