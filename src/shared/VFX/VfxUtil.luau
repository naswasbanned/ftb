--!strict
-- Phase 3 Core 5-Layer VFX Utility Module
-- Implements exact roblox-asset-vfx-craft-v2 formulas:
--   • Strict physics hygiene (CanCollide/CanTouch/CanQuery/CastShadow = false)
--   • EmitDelay + Lifetime.Max leak-free cleanup
--   • VelocityPerpendicular Speed = 0.01 rule + Hold-Then-Snap transparency curve
--   • Semicircular Beam formula: CurveSize = D * (2/3) + single-pivot 175° sweep
--   • High-Speed + High-Drag VelocityParallel sparks & gravity debris
--   • Reversing Highlight pulse (destroyed immediately to respect Roblox's Highlight cap)

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Assets = require("../Assets")

local VfxUtil = {}

function VfxUtil.createCarrier(cf: CFrame, name: string?, parent: Instance?): (Part, Attachment)
	local carrier = Instance.new("Part")
	carrier.Name = name or "VfxCarrier"
	carrier.Size = Vector3.new(0.2, 0.2, 0.2)
	carrier.CFrame = cf
	carrier.Transparency = 1
	carrier.Anchored = true
	carrier.CanCollide = false
	carrier.CanTouch = false
	carrier.CanQuery = false
	carrier.CastShadow = false
	carrier.Massless = true
	carrier.Parent = parent or Workspace

	local att = Instance.new("Attachment")
	att.Name = "RootAttachment"
	att.Parent = carrier
	return carrier, att
end

function VfxUtil.emitAndCleanup(container: Instance, minDuration: number?)
	local maxLifetime = minDuration or 0
	for _, desc in container:GetDescendants() do
		if desc:IsA("ParticleEmitter") then
			desc.Enabled = false
			local emitCount = (desc:GetAttribute("EmitCount") :: number?) or 12
			local emitDelay = (desc:GetAttribute("EmitDelay") :: number?) or 0
			local finishTime = emitDelay + desc.Lifetime.Max
			if finishTime > maxLifetime then
				maxLifetime = finishTime
			end
			if emitDelay > 0 then
				task.delay(emitDelay, function()
					if desc.Parent then
						desc:Emit(emitCount)
					end
				end)
			else
				desc:Emit(emitCount)
			end
		end
	end

	task.delay(maxLifetime + 0.15, function()
		if container.Parent then
			container:Destroy()
		end
	end)
end

-- Layer 1: Ultra-short PointLight punch tweening Brightness -> 0
function VfxUtil.flashLight(
	parent: Instance,
	color: Color3,
	brightness: number,
	range: number,
	duration: number
)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = parent

	TweenService:Create(
		light,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Brightness = 0, Range = range * 1.25 }
	):Play()
end

-- Layer 5: Reversing Highlight pulse (Circular Out, reverses = true, destroyed immediately on complete!)
function VfxUtil.pulseHighlight(target: Instance?, fillColor: Color3, duration: number)
	if not target or not target.Parent then
		return
	end
	local hl = Instance.new("Highlight")
	hl.Name = "VfxHitPulse"
	hl.FillColor = fillColor
	hl.FillTransparency = 1
	hl.OutlineColor = fillColor
	hl.OutlineTransparency = 0.25
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = target
	hl.Parent = target

	local tween = TweenService:Create(
		hl,
		TweenInfo.new(
			math.max(0.06, duration * 0.5),
			Enum.EasingStyle.Circular,
			Enum.EasingDirection.Out,
			0,
			true
		),
		{ FillTransparency = 0.42 }
	)
	tween:Play()
	tween.Completed:Once(function()
		if hl.Parent then
			hl:Destroy()
		end
	end)
end

-- Layer 2: Exact Semicircular Beam Slash (CurveSize = D * 2/3, single pivot 175° sweep, micro ZOffset!)
function VfxUtil.playBeamSlash(
	originCF: CFrame,
	radius: number,
	primaryColor: Color3,
	duration: number,
	tiltDeg: number?,
	parent: Instance?
)
	local tiltedCF = originCF
		* CFrame.Angles(math.rad(tiltDeg or 14), 0, math.rad((tiltDeg or 14) * 0.5))
	local carrier, pivot = VfxUtil.createCarrier(tiltedCF, "BeamSlash", parent)
	local diameter = radius * 2
	local curveSize = diameter * (2 / 3) -- Exact semicircle curve formula

	-- Start rotated back so the 175-degree sweep cuts cleanly across the front arc (never exact 180!)
	pivot.CFrame = CFrame.Angles(0, math.rad(-85), 0)

	local att0 = Instance.new("Attachment")
	att0.Position = Vector3.new(-radius, 0, 0)
	att0.Orientation = Vector3.new(0, 90, 0)
	att0.Parent = pivot

	local att1 = Instance.new("Attachment")
	att1.Position = Vector3.new(radius, 0, 0)
	att1.Orientation = Vector3.new(0, -90, 0)
	att1.Parent = pivot

	local function addArcBeam(
		name: string,
		color: Color3,
		w0: number,
		w1: number,
		zOff: number,
		lightEm: number
	)
		local beam = Instance.new("Beam")
		beam.Name = name
		beam.Attachment0 = att0
		beam.Attachment1 = att1
		beam.CurveSize0 = curveSize
		beam.CurveSize1 = curveSize
		beam.Segments = 28
		beam.FaceCamera = true
		beam.LightEmission = lightEm
		beam.LightInfluence = 0
		beam.ZOffset = zOff
		if Assets.VFX.SlashArc then
			beam.Texture = Assets.VFX.SlashArc
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureSpeed = 0
		end
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0),
			NumberSequenceKeypoint.new(0.82, 0.12),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Width0 = w0 * 1.25
		beam.Width1 = w1 * 1.25
		beam.Parent = pivot

		TweenService:Create(
			beam,
			TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Width0 = 0, Width1 = 0 }
		):Play()
	end

	-- Outer colored arc + inner hot white core separated by 0.02 ZOffset
	addArcBeam("OuterArc", primaryColor, 0.25, radius * 0.58, 0.0, 0.92)
	addArcBeam("InnerCore", Color3.fromRGB(248, 252, 255), 0.12, radius * 0.22, 0.02, 1.0)

	-- Single-pivot 175° sweep (-85° -> +90°)
	TweenService:Create(
		pivot,
		TweenInfo.new(duration * 0.72, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
		{ CFrame = CFrame.Angles(0, math.rad(90), 0) }
	):Play()

	VfxUtil.flashLight(pivot, primaryColor, 4.5, radius * 3.2, duration)
	VfxUtil.emitAndCleanup(carrier, duration + 0.1)
end

-- Layer 2B: VelocityPerpendicular Ground Shockwave (Speed = 0.01 rule + Hold-Then-Snap transparency!)
function VfxUtil.spawnGroundShockwave(
	position: Vector3,
	color: Color3,
	maxRadius: number,
	duration: number,
	parent: Instance?
)
	local carrier, att = VfxUtil.createCarrier(
		CFrame.new(position + Vector3.new(0, 0.25, 0)),
		"GroundShockwave",
		parent
	)

	-- Expanding neon shockwave ring mesh
	local ring = Instance.new("Part")
	ring.Name = "ShockRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.32, 2.2, 2.2)
	ring.CFrame = carrier.CFrame * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.15
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Parent = carrier

	TweenService:Create(
		ring,
		TweenInfo.new(duration, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.16, maxRadius * 2, maxRadius * 2), Transparency = 1 }
	):Play()

	-- Flat VelocityPerpendicular ground flash particle (Speed = 0.01 so Roblox never culls it!)
	local wave = Instance.new("ParticleEmitter")
	wave.Name = "FlatShockParticle"
	wave.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	wave.EmissionDirection = Enum.NormalId.Top
	wave.Speed = NumberRange.new(0.01)
	wave.Lifetime = NumberRange.new(duration * 0.85, duration)
	wave.LightEmission = 0.9
	wave.LightInfluence = 0
	wave.ZOffset = 0.01
	if Assets.VFX.MagicRuneCircle then
		wave.Texture = Assets.VFX.MagicRuneCircle
		wave.RotSpeed = NumberRange.new(35, 65)
	end
	wave.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 252, 240)),
		ColorSequenceKeypoint.new(0.35, color),
		ColorSequenceKeypoint.new(1, color),
	})
	wave.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(0.55, maxRadius * 0.72),
		NumberSequenceKeypoint.new(1, maxRadius * 0.95),
	})
	-- Hold-Then-Snap curve: crisp 0.12 until t=0.5, then sharp fade to 1.0!
	wave.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.5, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	wave:SetAttribute("EmitCount", 2)
	wave.Parent = att

	VfxUtil.emitAndCleanup(carrier, duration + 0.08)
end

-- Layer 3: High-Speed + High-Drag VelocityParallel Sparks (Squash + hot-to-cool ColorSequence!)
function VfxUtil.addHighDragSparks(
	att: Attachment,
	hotColor: Color3,
	midColor: Color3,
	count: number,
	speedMult: number?
)
	local sm = speedMult or 1
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "HighDragSparks"
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Squash = NumberSequence.new(0.85)
	sparks.Speed = NumberRange.new(45 * sm, 85 * sm)
	sparks.Drag = 6
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Lifetime = NumberRange.new(0.22, 0.48)
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.ZOffset = 0.03
	sparks.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 252, 244)),
		ColorSequenceKeypoint.new(0.35, hotColor),
		ColorSequenceKeypoint.new(1, midColor),
	})
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(0.45, 0.28),
		NumberSequenceKeypoint.new(1, 0),
	})
	-- Hold-then-snap transparency!
	sparks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.55, 0.08),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparks:SetAttribute("EmitCount", count)
	sparks.Parent = att
end

-- Layer 4: Volume Smoke (LightInfluence = 0.8) + Gravity Debris (Acceleration.Y = -30)
function VfxUtil.addVolumeAndDebris(
	att: Attachment,
	smokeColor: Color3,
	debrisColor: Color3,
	smokeCount: number,
	debrisCount: number
)
	if smokeCount > 0 then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "ImpactSmoke"
		smoke.Speed = NumberRange.new(10, 22)
		smoke.Drag = 4.5
		smoke.SpreadAngle = Vector2.new(180, 180)
		smoke.Lifetime = NumberRange.new(0.42, 0.78)
		smoke.RotSpeed = NumberRange.new(-90, 90)
		smoke.LightEmission = 0.1
		smoke.LightInfluence = 0.8
		smoke.ZOffset = -0.02
		smoke.Color = ColorSequence.new(smokeColor)
		smoke.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9),
			NumberSequenceKeypoint.new(0.5, 2.4),
			NumberSequenceKeypoint.new(1, 3.4),
		})
		smoke.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		smoke:SetAttribute("EmitCount", smokeCount)
		smoke.Parent = att
	end

	if debrisCount > 0 then
		local debris = Instance.new("ParticleEmitter")
		debris.Name = "ImpactDebris"
		debris.Speed = NumberRange.new(32, 62)
		debris.Drag = 3.5
		debris.Acceleration = Vector3.new(0, -34, 0)
		debris.SpreadAngle = Vector2.new(65, 65)
		debris.EmissionDirection = Enum.NormalId.Top
		debris.RotSpeed = NumberRange.new(-220, 220)
		debris.Lifetime = NumberRange.new(0.45, 0.88)
		debris.LightEmission = 0
		debris.LightInfluence = 0.85
		debris.Color = ColorSequence.new(debrisColor)
		debris.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(0.7, 0.25),
			NumberSequenceKeypoint.new(1, 0),
		})
		debris.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.65, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		debris:SetAttribute("EmitCount", debrisCount)
		debris.Parent = att
	end
end

return VfxUtil
