--!strict
-- Phase 3 Ambient World & Landmark VFX Controller (Client-Side, Zero Server Cost)
-- Automatically enriches static Studio landmarks with matched PointLights & multi-layered ambient VFX:
--   • Colosseum & Raid Keep Braziers (layered fire + rising embers + warm PointLight)
--   • Hub Raid Event Portal (swirling VelocityPerpendicular vortex + crimson ash + PointLight)
--   • Hub Arcane Event Shrine (purple mana motes + arcane PointLight)
--   • Floating Sky Crystals (soft cyan mana glow + subtle upward crystal dust)
--   • Hub & Plot Hanging Lanterns (warm medieval torch glow so Nighttime shines!)

local Workspace = game:GetService("Workspace")

local WorldVFX = {}

local function attachLight(parent: BasePart, color: Color3, brightness: number, range: number)
	if parent:FindFirstChild("WorldVfxLight") then
		return
	end
	local light = Instance.new("PointLight")
	light.Name = "WorldVfxLight"
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = parent
end

local function attachBrazierFire(part: BasePart, isRaid: boolean)
	if part:FindFirstChild("BrazierEmbers") then
		return
	end
	local flameColor = if isRaid then Color3.fromRGB(255, 82, 34) else Color3.fromRGB(255, 168, 48)
	local coreColor = Color3.fromRGB(255, 242, 168)

	attachLight(part, flameColor, if isRaid then 2.8 else 2.1, if isRaid then 34 else 26)

	local embers = Instance.new("ParticleEmitter")
	embers.Name = "BrazierEmbers"
	embers.EmissionDirection = Enum.NormalId.Top
	embers.Color = ColorSequence.new(coreColor, flameColor)
	embers.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, if isRaid then 0.55 else 0.38),
		NumberSequenceKeypoint.new(0.5, 0.24),
		NumberSequenceKeypoint.new(1, 0),
	})
	embers.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.55, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	embers.Speed = NumberRange.new(3.5, 7.5)
	embers.Drag = 1.8
	embers.SpreadAngle = Vector2.new(28, 28)
	embers.Lifetime = NumberRange.new(0.9, 1.8)
	embers.Rate = if isRaid then 12 else 7
	embers.LightEmission = 1
	embers.LightInfluence = 0
	embers.Parent = part
end

local function attachPortalVortex(part: BasePart)
	if part:FindFirstChild("PortalVortex") then
		return
	end
	attachLight(part, Color3.fromRGB(218, 66, 255), 3.4, 32)

	-- Swirling VelocityPerpendicular core (Speed = 0.01 rule!)
	local swirl = Instance.new("ParticleEmitter")
	swirl.Name = "PortalVortex"
	swirl.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	swirl.EmissionDirection = Enum.NormalId.Front
	swirl.Speed = NumberRange.new(0.01)
	swirl.RotSpeed = NumberRange.new(90, 140)
	swirl.Color = ColorSequence.new(Color3.fromRGB(255, 96, 168), Color3.fromRGB(132, 48, 255))
	swirl.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 4.5),
		NumberSequenceKeypoint.new(0.5, 6.2),
		NumberSequenceKeypoint.new(1, 3.2),
	})
	swirl.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.65),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	swirl.Lifetime = NumberRange.new(1.2, 1.8)
	swirl.Rate = 4
	swirl.LightEmission = 1
	swirl.LightInfluence = 0
	swirl.Parent = part

	local motes = Instance.new("ParticleEmitter")
	motes.Name = "PortalSparks"
	motes.Speed = NumberRange.new(2.5, 6.0)
	motes.Drag = 2.0
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Color = ColorSequence.new(Color3.fromRGB(255, 198, 245), Color3.fromRGB(172, 72, 255))
	motes.Size = NumberSequence.new(0.28, 0)
	motes.Lifetime = NumberRange.new(1.0, 1.8)
	motes.Rate = 10
	motes.LightEmission = 1
	motes.Parent = part
end

local function attachArcaneShrine(part: BasePart)
	if part:FindFirstChild("ArcaneMotes") then
		return
	end
	attachLight(part, Color3.fromRGB(178, 102, 255), 2.5, 24)

	local motes = Instance.new("ParticleEmitter")
	motes.Name = "ArcaneMotes"
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Speed = NumberRange.new(1.8, 4.0)
	motes.SpreadAngle = Vector2.new(45, 45)
	motes.Color = ColorSequence.new(Color3.fromRGB(255, 224, 118), Color3.fromRGB(168, 78, 255))
	motes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.4, 0.34),
		NumberSequenceKeypoint.new(1, 0),
	})
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.6, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes.Lifetime = NumberRange.new(1.5, 2.6)
	motes.Rate = 8
	motes.LightEmission = 1
	motes.Parent = part
end

local function attachCrystalGlow(part: BasePart)
	if part:FindFirstChild("CrystalMana") then
		return
	end
	attachLight(part, part.Color, 1.8, 36)

	local dust = Instance.new("ParticleEmitter")
	dust.Name = "CrystalMana"
	dust.EmissionDirection = Enum.NormalId.Top
	dust.Speed = NumberRange.new(1.2, 3.0)
	dust.SpreadAngle = Vector2.new(60, 60)
	dust.Color = ColorSequence.new(Color3.fromRGB(220, 252, 255), part.Color)
	dust.Size = NumberSequence.new(0.45, 0)
	dust.Transparency = NumberSequence.new(0.3, 1)
	dust.Lifetime = NumberRange.new(1.8, 3.2)
	dust.Rate = 4
	dust.LightEmission = 1
	dust.Parent = part
end

local function decorateContainer(container: Instance?, isRaid: boolean)
	if not container then
		return
	end
	for _, desc in container:GetDescendants() do
		if not desc:IsA("BasePart") then
			continue
		end
		local n = desc.Name
		if
			n == "BrazierFlame"
			or n == "FlameCore"
			or n == "RaidFlame"
			or (desc.Material == Enum.Material.Neon and n:find("Flame"))
		then
			attachBrazierFire(desc, isRaid)
		elseif n == "PortalCore" or n == "RaidEventPortal" then
			attachPortalVortex(desc)
		elseif n == "ShrineCrystal" or n == "EventBeastDispenser" then
			attachArcaneShrine(desc)
		elseif n == "SkyCrystalCore" or n == "EmberCore" then
			attachCrystalGlow(desc)
		elseif n == "LanternGlow" or n == "LampGlobe" or n:find("Lantern") then
			if desc.Material == Enum.Material.Neon then
				attachLight(desc, Color3.fromRGB(255, 206, 118), 2.0, 22)
			end
		end
	end
end

local function runDecoratePass()
	decorateContainer(Workspace:FindFirstChild("Hub"), false)
	decorateContainer(Workspace:FindFirstChild("PlotPads"), false)
	local arenas = Workspace:FindFirstChild("Arenas")
	if arenas then
		decorateContainer(arenas:FindFirstChild("Arena3v3"), false)
		decorateContainer(arenas:FindFirstChild("RaidEventArena"), true)
	end
end

function WorldVFX.Init()
	task.defer(runDecoratePass)
	-- Second pass catches any Phase3CraftKit props spawned right after client joins!
	task.delay(1.2, runDecoratePass)
end

return WorldVFX
