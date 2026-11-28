--!strict
-- Phase 3 Stylized Cartoon Medieval Lighting, Skybox & Post-Processing Baseline
-- Follows roblox-asset-vfx-craft-v2 (vfx-and-lighting-recipes.md §7) & design.md §7.3:
-- Warm golden-afternoon hero lighting, soft shadows, crisp skybox, calibrated Bloom/CC/Atmosphere/DoF.

local Lighting = game:GetService("Lighting")

local LightingService = {}

local function getOrCreate<T>(className: string, name: string): T
	local existing = Lighting:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing :: any
	end
	if existing then
		existing:Destroy()
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return inst :: any
end

function LightingService.Init()
	-- Clean golden-afternoon hero angle casting warm directional depth across towers & beasts
	Lighting.ClockTime = 15.1
	Lighting.GeographicLatitude = 36
	Lighting.Brightness = 2.75
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.Ambient = Color3.fromRGB(112, 100, 92)
	Lighting.OutdoorAmbient = Color3.fromRGB(142, 138, 132)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 232, 194)
	Lighting.ColorShift_Bottom = Color3.fromRGB(118, 132, 158)
	Lighting.EnvironmentDiffuseScale = 0.85
	Lighting.EnvironmentSpecularScale = 0.45
	Lighting.ExposureCompensation = 0.05

	-- Stylized Sky Dome (clean warm daylight + crisp starfield for night QA)
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then
		sky = Instance.new("Sky")
		sky.Name = "CartoonMedievalSky"
		sky.Parent = Lighting
	end
	if sky then
		sky.CelestialBodiesShown = true
		sky.SunAngularSize = 16
		sky.MoonAngularSize = 11
		sky.StarCount = 1800
	end

	-- Atmospheric depth: keeps distant floating sky-islets dreamy without washing foreground silhouettes
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmo then
		atmo = Instance.new("Atmosphere")
		atmo.Name = "CartoonMedievalAtmosphere"
		atmo.Parent = Lighting
	end
	if atmo then
		atmo.Density = 0.26
		atmo.Offset = 0.14
		atmo.Color = Color3.fromRGB(206, 228, 255)
		atmo.Decay = Color3.fromRGB(255, 220, 176)
		atmo.Glare = 0.24
		atmo.Haze = 1.35
	end

	-- Color Grading: rich medieval warmth & punchy contrast without clipping highlights
	local cc = getOrCreate("ColorCorrectionEffect", "CartoonMedievalCC") :: ColorCorrectionEffect
	cc.Brightness = 0.03
	cc.Contrast = 0.10
	cc.Saturation = 0.16
	cc.TintColor = Color3.fromRGB(255, 248, 236)

	-- Calibrated Bloom (Threshold 1.25 makes Neon & LightEmission=1 VFX pop without daytime blowout)
	local bloom = getOrCreate("BloomEffect", "CartoonMedievalBloom") :: BloomEffect
	bloom.Intensity = 0.42
	bloom.Size = 22
	bloom.Threshold = 1.25

	-- Subtle warm SunRays
	local rays = getOrCreate("SunRaysEffect", "CartoonMedievalSunRays") :: SunRaysEffect
	rays.Intensity = 0.08
	rays.Spread = 0.55

	-- Gentle DepthOfField for distant sky-island bokeh while keeping gameplay crisp
	local dof = getOrCreate("DepthOfFieldEffect", "CartoonMedievalDoF") :: DepthOfFieldEffect
	dof.Enabled = true
	dof.FarIntensity = 0.08
	dof.NearIntensity = 0
	dof.FocusDistance = 68
	dof.InFocusRadius = 115
end

return LightingService
