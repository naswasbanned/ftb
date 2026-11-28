--!strict
-- Phase 3 Client Shader & Dynamic Zone Atmosphere Controller
-- Smoothly transitions Lighting, Atmosphere, ColorCorrection, Bloom & DepthOfField between:
--   1. GoldenDay (Flying Kingdom Hub & Player Plot Estates)
--   2. ColosseumHero (Dramatic 3v3 Colosseum Battle Focus)
--   3. VolcanicRaid (Fiery Twilight in the Ruined-Keep Raid Event Arena)
--   4. StarlightNight (Available for visual QA & cozy night atmosphere)
-- Also drives subtle local sky-motes drifting through sunlit air!

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

export type ShaderPresetName = "GoldenDay" | "ColosseumHero" | "VolcanicRaid" | "StarlightNight"

type ShaderPreset = {
	ClockTime: number,
	Brightness: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	ColorShift_Top: Color3,
	ExposureCompensation: number,
	AtmoDensity: number,
	AtmoColor: Color3,
	AtmoDecay: Color3,
	AtmoGlare: number,
	AtmoHaze: number,
	CCBrightness: number,
	CCContrast: number,
	CCSaturation: number,
	CCTint: Color3,
	BloomIntensity: number,
	BloomThreshold: number,
	SunRaysIntensity: number,
	DoFFarIntensity: number,
	DoFFocusDistance: number,
	DoFInFocusRadius: number,
}

local PRESETS: { [ShaderPresetName]: ShaderPreset } = {
	GoldenDay = {
		ClockTime = 15.1,
		Brightness = 2.75,
		Ambient = Color3.fromRGB(112, 100, 92),
		OutdoorAmbient = Color3.fromRGB(142, 138, 132),
		ColorShift_Top = Color3.fromRGB(255, 232, 194),
		ExposureCompensation = 0.05,
		AtmoDensity = 0.26,
		AtmoColor = Color3.fromRGB(206, 228, 255),
		AtmoDecay = Color3.fromRGB(255, 220, 176),
		AtmoGlare = 0.24,
		AtmoHaze = 1.35,
		CCBrightness = 0.03,
		CCContrast = 0.10,
		CCSaturation = 0.16,
		CCTint = Color3.fromRGB(255, 248, 236),
		BloomIntensity = 0.42,
		BloomThreshold = 1.25,
		SunRaysIntensity = 0.08,
		DoFFarIntensity = 0.08,
		DoFFocusDistance = 68,
		DoFInFocusRadius = 115,
	},
	ColosseumHero = {
		ClockTime = 16.0,
		Brightness = 2.85,
		Ambient = Color3.fromRGB(116, 98, 86),
		OutdoorAmbient = Color3.fromRGB(146, 134, 122),
		ColorShift_Top = Color3.fromRGB(255, 220, 168),
		ExposureCompensation = 0.06,
		AtmoDensity = 0.28,
		AtmoColor = Color3.fromRGB(218, 226, 252),
		AtmoDecay = Color3.fromRGB(255, 202, 148),
		AtmoGlare = 0.30,
		AtmoHaze = 1.45,
		CCBrightness = 0.02,
		CCContrast = 0.13,
		CCSaturation = 0.18,
		CCTint = Color3.fromRGB(255, 244, 226),
		BloomIntensity = 0.48,
		BloomThreshold = 1.20,
		SunRaysIntensity = 0.10,
		DoFFarIntensity = 0.16,
		DoFFocusDistance = 54,
		DoFInFocusRadius = 62,
	},
	VolcanicRaid = {
		ClockTime = 17.7,
		Brightness = 2.15,
		Ambient = Color3.fromRGB(92, 66, 76),
		OutdoorAmbient = Color3.fromRGB(118, 82, 84),
		ColorShift_Top = Color3.fromRGB(255, 148, 96),
		ExposureCompensation = 0.02,
		AtmoDensity = 0.36,
		AtmoColor = Color3.fromRGB(186, 112, 108),
		AtmoDecay = Color3.fromRGB(122, 48, 56),
		AtmoGlare = 0.36,
		AtmoHaze = 2.0,
		CCBrightness = -0.02,
		CCContrast = 0.15,
		CCSaturation = 0.20,
		CCTint = Color3.fromRGB(255, 228, 214),
		BloomIntensity = 0.58,
		BloomThreshold = 1.12,
		SunRaysIntensity = 0.06,
		DoFFarIntensity = 0.14,
		DoFFocusDistance = 72,
		DoFInFocusRadius = 86,
	},
	StarlightNight = {
		ClockTime = 21.5,
		Brightness = 1.65,
		Ambient = Color3.fromRGB(72, 82, 118),
		OutdoorAmbient = Color3.fromRGB(88, 102, 146),
		ColorShift_Top = Color3.fromRGB(168, 196, 255),
		ExposureCompensation = 0.12,
		AtmoDensity = 0.30,
		AtmoColor = Color3.fromRGB(78, 104, 166),
		AtmoDecay = Color3.fromRGB(38, 46, 82),
		AtmoGlare = 0.12,
		AtmoHaze = 1.65,
		CCBrightness = 0.0,
		CCContrast = 0.12,
		CCSaturation = 0.12,
		CCTint = Color3.fromRGB(224, 236, 255),
		BloomIntensity = 0.56,
		BloomThreshold = 1.10,
		SunRaysIntensity = 0.0,
		DoFFarIntensity = 0.10,
		DoFFocusDistance = 68,
		DoFInFocusRadius = 110,
	},
}

local ShaderController = {}

local CurrentPreset: ShaderPresetName = "GoldenDay"
local ManualOverride: ShaderPresetName? = nil
local MotePart: Part? = nil
local MoteEmitter: ParticleEmitter? = nil

local function ensureEffects()
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local cc = Lighting:FindFirstChild("CartoonMedievalCC") :: ColorCorrectionEffect?
	local bloom = Lighting:FindFirstChild("CartoonMedievalBloom") :: BloomEffect?
	local rays = Lighting:FindFirstChild("CartoonMedievalSunRays") :: SunRaysEffect?
	local dof = Lighting:FindFirstChild("CartoonMedievalDoF") :: DepthOfFieldEffect?
	return atmo, cc, bloom, rays, dof
end

function ShaderController.ApplyPreset(name: ShaderPresetName, duration: number?)
	local p = PRESETS[name]
	if not p then
		return
	end
	CurrentPreset = name
	local dur = duration or 1.1
	local ti = TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

	TweenService:Create(Lighting, ti, {
		ClockTime = p.ClockTime,
		Brightness = p.Brightness,
		Ambient = p.Ambient,
		OutdoorAmbient = p.OutdoorAmbient,
		ColorShift_Top = p.ColorShift_Top,
		ExposureCompensation = p.ExposureCompensation,
	}):Play()

	local atmo, cc, bloom, rays, dof = ensureEffects()
	if atmo then
		TweenService:Create(atmo, ti, {
			Density = p.AtmoDensity,
			Color = p.AtmoColor,
			Decay = p.AtmoDecay,
			Glare = p.AtmoGlare,
			Haze = p.AtmoHaze,
		}):Play()
	end
	if cc then
		TweenService:Create(cc, ti, {
			Brightness = p.CCBrightness,
			Contrast = p.CCContrast,
			Saturation = p.CCSaturation,
			TintColor = p.CCTint,
		}):Play()
	end
	if bloom then
		TweenService:Create(bloom, ti, {
			Intensity = p.BloomIntensity,
			Threshold = p.BloomThreshold,
		}):Play()
	end
	if rays then
		TweenService:Create(rays, ti, {
			Intensity = p.SunRaysIntensity,
		}):Play()
	end
	if dof then
		TweenService:Create(dof, ti, {
			FarIntensity = p.DoFFarIntensity,
			FocusDistance = p.DoFFocusDistance,
			InFocusRadius = p.DoFInFocusRadius,
		}):Play()
	end

	-- Tint local atmospheric sun-motes / volcanic ash to match zone mood!
	if MoteEmitter then
		if name == "VolcanicRaid" then
			MoteEmitter.Color =
				ColorSequence.new(Color3.fromRGB(255, 168, 72), Color3.fromRGB(255, 76, 42))
			MoteEmitter.Rate = 16
			MoteEmitter.Speed = NumberRange.new(2.2, 4.5)
		elseif name == "StarlightNight" then
			MoteEmitter.Color =
				ColorSequence.new(Color3.fromRGB(162, 224, 255), Color3.fromRGB(255, 240, 168))
			MoteEmitter.Rate = 10
			MoteEmitter.Speed = NumberRange.new(0.8, 1.8)
		else
			MoteEmitter.Color =
				ColorSequence.new(Color3.fromRGB(255, 248, 210), Color3.fromRGB(255, 222, 130))
			MoteEmitter.Rate = 8
			MoteEmitter.Speed = NumberRange.new(0.7, 1.6)
		end
	end
end

function ShaderController.SetBattleMood(mode: "None" | "Colosseum" | "Raid")
	if mode == "Colosseum" then
		ManualOverride = "ColosseumHero"
		ShaderController.ApplyPreset("ColosseumHero", 0.65)
	elseif mode == "Raid" then
		ManualOverride = "VolcanicRaid"
		ShaderController.ApplyPreset("VolcanicRaid", 0.75)
	else
		ManualOverride = nil
	end
end

function ShaderController.SetManualPreset(name: ShaderPresetName?)
	ManualOverride = name
	if name then
		ShaderController.ApplyPreset(name, 0.8)
	end
end

function ShaderController.Init()
	-- Local ambient sun-motes / volcanic embers carrier orbiting gently around the player camera
	local carrier = Instance.new("Part")
	carrier.Name = "LocalAtmosphereMotes"
	carrier.Size = Vector3.new(44, 18, 44)
	carrier.Transparency = 1
	carrier.Anchored = true
	carrier.CanCollide = false
	carrier.CanTouch = false
	carrier.CanQuery = false
	carrier.CastShadow = false
	carrier.Parent = Workspace
	MotePart = carrier

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "SkyMotes"
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 248, 210), Color3.fromRGB(255, 222, 130))
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.4, 0.22),
		NumberSequenceKeypoint.new(1, 0.04),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0.35),
		NumberSequenceKeypoint.new(0.75, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(3.2, 5.5)
	emitter.Rate = 8
	emitter.Speed = NumberRange.new(0.7, 1.6)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.LightEmission = 0.9
	emitter.LightInfluence = 0.2
	emitter.Parent = carrier
	MoteEmitter = emitter

	ShaderController.ApplyPreset("GoldenDay", 0.4)

	local checkAcc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local cam = Workspace.CurrentCamera
		if cam and MotePart then
			MotePart.CFrame = CFrame.new(cam.CFrame.Position + cam.CFrame.LookVector * 18)
		end

		checkAcc += dt
		if checkAcc < 0.45 then
			return
		end
		checkAcc = 0

		if ManualOverride then
			return
		end

		local lp = Players.LocalPlayer
		local char = lp and lp.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if not root or not root:IsA("BasePart") then
			return
		end

		-- Detect when player enters the high-altitude Raid Event Arena (Y > 180, Z < -450)!
		local desired: ShaderPresetName = if root.Position.Y > 170
				and root.Position.Z < -450
			then "VolcanicRaid"
			else "GoldenDay"
		if desired ~= CurrentPreset then
			ShaderController.ApplyPreset(desired, 1.1)
		end
	end)
end

return ShaderController
