--!strict
-- Phase 3 Complete 5-Layer Combat, Feeding, Evolution & Raid VFX Library
-- Uses VfxUtil recipes for all 6 Elements (Pyro, Frost, Volt, Venom, Nature, Void)

local TweenService = game:GetService("TweenService")

local Theme = require("../Theme")
local Assets = require("../Assets")
local VfxUtil = require("./VfxUtil")

local CombatVFX = {}

type ElementPalette = {
	Hot: Color3,
	Mid: Color3,
	Smoke: Color3,
	Debris: Color3,
}

local ELEMENT_PALETTES: { [string]: ElementPalette } = {
	Pyro = {
		Hot = Color3.fromRGB(255, 198, 72),
		Mid = Color3.fromRGB(242, 74, 34),
		Smoke = Color3.fromRGB(78, 56, 48),
		Debris = Color3.fromRGB(142, 68, 42),
	},
	Frost = {
		Hot = Color3.fromRGB(186, 244, 255),
		Mid = Color3.fromRGB(68, 178, 255),
		Smoke = Color3.fromRGB(214, 238, 255),
		Debris = Color3.fromRGB(142, 224, 255),
	},
	Volt = {
		Hot = Color3.fromRGB(255, 248, 138),
		Mid = Color3.fromRGB(248, 196, 36),
		Smoke = Color3.fromRGB(122, 118, 96),
		Debris = Color3.fromRGB(255, 228, 86),
	},
	Venom = {
		Hot = Color3.fromRGB(186, 255, 92),
		Mid = Color3.fromRGB(92, 198, 52),
		Smoke = Color3.fromRGB(82, 128, 62),
		Debris = Color3.fromRGB(112, 196, 68),
	},
	Nature = {
		Hot = Color3.fromRGB(146, 242, 118),
		Mid = Color3.fromRGB(62, 174, 86),
		Smoke = Color3.fromRGB(132, 148, 114),
		Debris = Color3.fromRGB(96, 158, 74),
	},
	Void = {
		Hot = Color3.fromRGB(216, 134, 255),
		Mid = Color3.fromRGB(126, 52, 236),
		Smoke = Color3.fromRGB(54, 34, 86),
		Debris = Color3.fromRGB(154, 86, 245),
	},
}

local function getPalette(element: string?): ElementPalette
	return ELEMENT_PALETTES[element or "Pyro"] or ELEMENT_PALETTES.Pyro
end

-- 5-Layer Elemental Strike (Core Flash + 175° Beam Slash + Shockwave + High-Drag Sparks + Smoke/Debris + Highlight Pulse)
function CombatVFX.PlayElementalStrike(
	attackerPos: Vector3,
	targetPos: Vector3,
	element: string?,
	isCrit: boolean,
	isUltimate: boolean,
	targetModel: Model?,
	parent: Instance?
)
	local pal = getPalette(element)
	local lookCF = CFrame.lookAt(targetPos, Vector3.new(attackerPos.X, targetPos.Y, attackerPos.Z))
	local radius = if isUltimate then 7.2 elseif isCrit then 5.6 else 4.2
	local dur = if isUltimate then 0.36 else 0.26

	-- Layer 1 & 2: Semicircular Beam Slash + Core Flash PointLight!
	VfxUtil.playBeamSlash(lookCF, radius, pal.Mid, dur, 16, parent)
	if isCrit or isUltimate then
		-- Cross-slash X arc on Crits & Ultimates!
		task.delay(0.05, function()
			VfxUtil.playBeamSlash(lookCF, radius * 1.12, pal.Hot, dur * 1.1, -24, parent)
		end)
	end

	-- Layer 1B + 3 + 4: Core burst flash + High-Drag VelocityParallel Sparks + Volume Smoke & Gravity Debris!
	local carrier, att = VfxUtil.createCarrier(CFrame.new(targetPos), "StrikeImpact", parent)

	-- Ultra-short hot core flash particle (0.08-0.14s, LightEmission = 1)
	local core = Instance.new("ParticleEmitter")
	core.Name = "CoreFlash"
	core.Speed = NumberRange.new(0.01)
	core.Lifetime = NumberRange.new(0.08, 0.14)
	core.LightEmission = 1
	core.LightInfluence = 0
	core.ZOffset = 0.05
	if Assets.VFX.StarburstHit then
		core.Texture = Assets.VFX.StarburstHit
		core.Rotation = NumberRange.new(0, 360)
	end
	core.Color = ColorSequence.new(Color3.fromRGB(255, 254, 246), pal.Hot)
	core.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, radius * 0.65),
		NumberSequenceKeypoint.new(0.4, radius * 1.05),
		NumberSequenceKeypoint.new(1, 0),
	})
	core.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	core:SetAttribute("EmitCount", 2)
	core.Parent = att

	VfxUtil.flashLight(att, pal.Hot, if isUltimate then 8 else 5, radius * 4.5, dur)
	VfxUtil.addHighDragSparks(
		att,
		pal.Hot,
		pal.Mid,
		if isUltimate then 26 elseif isCrit then 18 else 12,
		if isUltimate then 1.25 else 1.0
	)
	VfxUtil.addVolumeAndDebris(
		att,
		pal.Smoke,
		pal.Debris,
		if isUltimate then 10 else 6,
		if isUltimate then 12 elseif isCrit then 8 else 5
	)

	-- Ground Shockwave on Crits / Ultimates!
	if isCrit or isUltimate then
		VfxUtil.spawnGroundShockwave(
			targetPos - Vector3.new(0, 1.8, 0),
			pal.Mid,
			if isUltimate then 11.5 else 7.5,
			if isUltimate then 0.45 else 0.34,
			parent
		)
	end

	-- Layer 5: Reversing Highlight Impact Pulse on target beast!
	VfxUtil.pulseHighlight(targetModel, if isCrit then Theme.Color.Gold else pal.Hot, 0.24)
	VfxUtil.emitAndCleanup(carrier, dur + 0.12)
end

-- Shield Barrier Cast VFX
function CombatVFX.PlayShieldCast(position: Vector3, targetModel: Model?, parent: Instance?)
	local carrier, att = VfxUtil.createCarrier(CFrame.new(position), "ShieldVFX", parent)

	local dome = Instance.new("Part")
	dome.Name = "ShieldDome"
	dome.Shape = Enum.PartType.Ball
	dome.Size = Vector3.new(3.2, 3.2, 3.2)
	dome.CFrame = CFrame.new(position)
	dome.Color = Theme.Color.Shield
	dome.Material = Enum.Material.ForceField
	dome.Transparency = 0.25
	dome.Anchored = true
	dome.CanCollide = false
	dome.CanTouch = false
	dome.CanQuery = false
	dome.CastShadow = false
	dome.Parent = carrier

	TweenService:Create(
		dome,
		TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(9.5, 9.5, 9.5), Transparency = 1 }
	):Play()

	VfxUtil.flashLight(att, Theme.Color.Shield, 4, 14, 0.4)
	VfxUtil.addHighDragSparks(att, Color3.fromRGB(205, 245, 255), Theme.Color.Shield, 14, 0.7)
	VfxUtil.spawnGroundShockwave(
		position - Vector3.new(0, 1.8, 0),
		Theme.Color.Shield,
		6.5,
		0.4,
		parent
	)
	VfxUtil.pulseHighlight(targetModel, Theme.Color.Shield, 0.35)
	VfxUtil.emitAndCleanup(carrier, 0.5)
end

-- Heal Bloom VFX
function CombatVFX.PlayHealBloom(position: Vector3, targetModel: Model?, parent: Instance?)
	local carrier, att = VfxUtil.createCarrier(CFrame.new(position), "HealVFX", parent)
	local motes = Instance.new("ParticleEmitter")
	motes.Name = "HealMotes"
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Speed = NumberRange.new(8, 16)
	motes.Drag = 2.5
	motes.SpreadAngle = Vector2.new(35, 35)
	motes.Lifetime = NumberRange.new(0.45, 0.85)
	motes.LightEmission = 1
	motes.Color = ColorSequence.new(Theme.Color.Gold, Theme.Color.Success)
	motes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.6, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.55, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes:SetAttribute("EmitCount", 16)
	motes.Parent = att

	VfxUtil.flashLight(att, Theme.Color.Success, 3.5, 12, 0.4)
	VfxUtil.spawnGroundShockwave(
		position - Vector3.new(0, 1.8, 0),
		Theme.Color.Success,
		5.5,
		0.4,
		parent
	)
	VfxUtil.pulseHighlight(targetModel, Theme.Color.Success, 0.3)
	VfxUtil.emitAndCleanup(carrier, 0.5)
end

-- Colossal Raid Boss AoE Cleave (Dual 175° Sweeping Beams + Massive Ground Shockwave + Volcanic Debris!)
function CombatVFX.PlayRaidBossCleave(bossPos: Vector3, element: string?, parent: Instance?)
	local pal = getPalette(element)
	local baseCF = CFrame.new(bossPos)
	VfxUtil.playBeamSlash(baseCF, 24, pal.Mid, 0.52, 8, parent)
	VfxUtil.playBeamSlash(
		baseCF * CFrame.Angles(0, math.rad(180), 0),
		22,
		pal.Hot,
		0.52,
		-10,
		parent
	)
	VfxUtil.spawnGroundShockwave(bossPos - Vector3.new(0, 3.5, 0), pal.Mid, 44, 0.6, parent)
	task.delay(0.14, function()
		VfxUtil.spawnGroundShockwave(bossPos - Vector3.new(0, 3.5, 0), pal.Hot, 52, 0.65, parent)
	end)

	local carrier, att = VfxUtil.createCarrier(baseCF, "RaidBossCleaveBurst", parent)
	VfxUtil.flashLight(att, pal.Hot, 10, 58, 0.55)
	VfxUtil.addHighDragSparks(att, pal.Hot, pal.Mid, 36, 1.6)
	VfxUtil.addVolumeAndDebris(att, pal.Smoke, pal.Debris, 14, 18)
	VfxUtil.emitAndCleanup(carrier, 0.7)
end

-- Tactile Feeding Chomp Burst (for ClickFeedModal!)
function CombatVFX.PlayFeedBurst(position: Vector3, foodColor: Color3, isRareOrHigher: boolean)
	local carrier, att = VfxUtil.createCarrier(CFrame.new(position), "FeedChompVFX")
	VfxUtil.flashLight(att, foodColor, if isRareOrHigher then 5 else 2.8, 12, 0.32)
	VfxUtil.addHighDragSparks(
		att,
		Theme.Color.Gold,
		foodColor,
		if isRareOrHigher then 16 else 9,
		0.55
	)
	if isRareOrHigher then
		VfxUtil.spawnGroundShockwave(position - Vector3.new(0, 1.4, 0), foodColor, 5.5, 0.36)
	end
	VfxUtil.emitAndCleanup(carrier, 0.45)
end

-- Grand Evolution Fanfare (3 Ascending Ground Shockwaves + Gold/Element Pillar + Highlight Flash!)
function CombatVFX.PlayEvolutionFanfare(position: Vector3, elemColor: Color3, beastModel: Model?)
	local carrier, att = VfxUtil.createCarrier(CFrame.new(position), "EvolutionFanfareVFX")

	-- Rising celestial pillar beam
	local pillar = Instance.new("Part")
	pillar.Name = "EvoPillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(32, 3.5, 3.5)
	pillar.CFrame = CFrame.new(position + Vector3.new(0, 14, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Color = Theme.Color.Gold
	pillar.Material = Enum.Material.Neon
	pillar.Transparency = 0.2
	pillar.Anchored = true
	pillar.CanCollide = false
	pillar.CanTouch = false
	pillar.CanQuery = false
	pillar.CastShadow = false
	pillar.Parent = carrier

	TweenService:Create(
		pillar,
		TweenInfo.new(0.85, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
		{ Size = Vector3.new(44, 11, 11), Transparency = 1 }
	):Play()

	VfxUtil.flashLight(att, Theme.Color.Gold, 9, 34, 0.85)
	VfxUtil.addHighDragSparks(att, Theme.Color.Gold, elemColor, 34, 1.1)
	VfxUtil.spawnGroundShockwave(position, Theme.Color.Gold, 11, 0.55)
	task.delay(0.16, function()
		VfxUtil.spawnGroundShockwave(position + Vector3.new(0, 0.4, 0), elemColor, 14, 0.65)
	end)
	VfxUtil.pulseHighlight(beastModel, Theme.Color.Gold, 0.75)
	VfxUtil.emitAndCleanup(carrier, 0.95)
end

return CombatVFX
