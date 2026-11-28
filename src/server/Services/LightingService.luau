--!strict
-- Warm Cartoon Medieval Lighting Setup (per design.md §7.3)

local Lighting = game:GetService("Lighting")

local LightingService = {}

local function getOrCreate<T>(className: string, name: string): T
	local existing = Lighting:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing :: any
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return inst :: any
end

function LightingService.Init()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(120, 105, 95)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 140, 130)
	Lighting.ColorShift_Top = Color3.fromRGB(255, 235, 200)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.2
	Lighting.ShadowSoftness = 0.35

	local cc = getOrCreate("ColorCorrectionEffect", "CartoonMedievalCC") :: ColorCorrectionEffect
	cc.Saturation = 0.24
	cc.Contrast = 0.08
	cc.TintColor = Color3.fromRGB(255, 246, 232)

	local bloom = getOrCreate("BloomEffect", "CartoonMedievalBloom") :: BloomEffect
	bloom.Intensity = 0.22
	bloom.Size = 24
	bloom.Threshold = 1.05

	local rays = getOrCreate("SunRaysEffect", "CartoonMedievalSunRays") :: SunRaysEffect
	rays.Intensity = 0.05
	rays.Spread = 0.45

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmo then
		atmo = Instance.new("Atmosphere")
		atmo.Parent = Lighting
	end
	if atmo then
		atmo.Density = 0.22
		atmo.Offset = 0.1
		atmo.Color = Color3.fromRGB(214, 232, 255)
		atmo.Decay = Color3.fromRGB(255, 226, 188)
		atmo.Haze = 0.9
	end
end

return LightingService
