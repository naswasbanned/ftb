# Roblox VFX, Mesh VFX, Flipbooks, and Lighting Recipes (Luau + Rojo)

Use these production patterns to build responsive, multi-layered combat and environmental VFX in Luau.

## 1. Five-Layer VFX Stack Blueprint

Every high-impact effect (slash, hit spark, explosion, spell cast, aura, pickup) should combine 3 to 5 synchronized layers:

1. **Core Flash and Light:** Ultra-short `LightEmission = 1` burst (`0.05-0.15s`) + `PointLight` flash tweening `Brightness` to `0`.
2. **Primary Shape (Beam Slash / Mesh VFX / Shockwave):** Curved ribbon `MeshPart` with animated texture/flipbook, OR layered semicircular `Beam`s on one rotating pivot `Attachment`, OR expanding `Neon` shockwave driven by `TweenService` (`Expo` or `Quad` Out).
3. **Directional Energy and Sparks:** `VelocityParallel` particles with `Squash`, high `Speed` (`60-100`), high `Drag` (`5-7`), and hot-to-cool `ColorSequence` (near-white core -> saturated mid-tone -> dark fade).
4. **Volume, Smoke, and Debris:** Slower `LightInfluence = 0.8` smoke/dust plus gravity-affected debris (`Acceleration = Vector3.new(0, -30, 0)`).
5. **Impact Feedback:** Reversing `Highlight` pulse (`EasingStyle.Circular`, `reverses = true`), sound effect, and optional camera shake.

## 2. Critical Roblox VFX Engine Tricks and Formulas

- **`VelocityPerpendicular` `Speed = 0.01` Rule:** When using `Enum.ParticleOrientation.VelocityPerpendicular` for flat slashes, ground rings, or shockwaves, NEVER set `Speed = 0` or Roblox will not render the particle. Always use `Speed = NumberRange.new(0.01)`.
- **Micro `ZOffset` Layering:** When stacking dark base, colored body, and bright core slash/impact particles on the same `Attachment`, separate their `ZOffset` by tiny increments (`0.001` to `0.05`) so they layer cleanly without clipping or popping in front of characters.
- **Perfect Semicircle `Beam` Formula:** To build a clean circular slash arc with a `Beam`, place `Attachment0` at `(-R, 0, 0)` and `Attachment1` at `(+R, 0, 0)` (diameter `D = 2 * R`), orient both attachments `90` degrees outward along the arc tangent, and set `CurveSize0 = CurveSize1 = D * (2 / 3)` (diameter divided by `1.5`).
- **Single-Pivot `175` Degree Sweep Rule:** Parent all layered slash `Beam` attachments under ONE central pivot `Attachment` (or pivot part) and tween its Y rotation by `175` degrees (not `180`, because exact `180` degree CFrame interpolation can flip backwards).
- **Attribute-Driven Beam Width Tween:** Store each beam's target `Width0` and `Width1` in Attributes, multiply them up slightly on trigger (since shrinking starts immediately on frame 1), and tween both `Width0` and `Width1` down to `0`.
- **Hold-Then-Snap Transparency Curve:** Never rely on a simple 2-point `0 -> 1` linear fade for combat VFX (it washes out immediately). Add a hold keypoint: `0` at `t = 0`, `0` at `t = 0.45..0.6`, and `1` at `t = 1.0`.
- **Flipbook Setup (`ParticleEmitter`):** For 4x4 or 8x8 sprite-sheet PNGs, set `FlipbookLayout` to match the grid (e.g., `Enum.ParticleFlipbookLayout.Grid4x4`), `FlipbookMode = Enum.ParticleFlipbookMode.OneShot`, `Rate = 0`, exact `Lifetime` matching frame duration, and trigger with `emitter:Emit(1)`.

## 3. Core VFX Utility Module (`src/ReplicatedStorage/VFX/VfxUtil.luau`)

Always run cosmetic VFX on the client (`RemoteEvent:FireAllClients` with effect ID and `CFrame`) for zero server overhead and smooth 60 FPS tweening.

```luau
--!strict
local TweenService = game:GetService("TweenService")

local VfxUtil = {}

function VfxUtil.createCarrier(cf: CFrame, name: string?): (Part, Attachment)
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
	carrier.Parent = workspace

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

function VfxUtil.flashLight(parent: Instance, color: Color3, brightness: number, range: number, duration: number)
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

function VfxUtil.pulseHighlight(target: Instance, fillColor: Color3, duration: number)
	local hl = Instance.new("Highlight")
	hl.FillColor = fillColor
	hl.FillTransparency = 1
	hl.OutlineTransparency = 1
	hl.Adornee = target
	hl.Parent = target

	local tween = TweenService:Create(
		hl,
		TweenInfo.new(duration * 0.5, Enum.EasingStyle.Circular, Enum.EasingDirection.Out, 0, true),
		{ FillTransparency = 0.55 }
	)
	tween:Play()
	tween.Completed:Connect(function()
		hl:Destroy()
	end)
end

return VfxUtil
```

## 4. Semicircular Beam Slash Recipe (Single-Pivot `175` Degree Sweep)

Combine a wide outer color beam, a thin bright white core beam, and stretched trailing sparks:

```luau
local TweenService = game:GetService("TweenService")

local function playBeamSlash(originCF: CFrame, radius: number, primaryColor: Color3, duration: number)
	local carrier, pivot = VfxUtil.createCarrier(originCF, "BeamSlash")
	local diameter = radius * 2
	local curveSize = diameter * (2 / 3) -- Exact semicircle curve formula

	-- Start rotated back so the 175-degree sweep cuts across the front arc
	pivot.CFrame = CFrame.Angles(0, math.rad(-85), 0)

	local att0 = Instance.new("Attachment")
	att0.Position = Vector3.new(-radius, 0, 0)
	att0.Orientation = Vector3.new(0, 90, 0)
	att0.Parent = pivot

	local att1 = Instance.new("Attachment")
	att1.Position = Vector3.new(radius, 0, 0)
	att1.Orientation = Vector3.new(0, -90, 0)
	att1.Parent = pivot

	local function addArcBeam(name: string, color: Color3, w0: number, w1: number, zOff: number, lightEm: number)
		local beam = Instance.new("Beam")
		beam.Name = name
		beam.Attachment0 = att0
		beam.Attachment1 = att1
		beam.CurveSize0 = curveSize
		beam.CurveSize1 = curveSize
		beam.Segments = 32
		beam.FaceCamera = true
		beam.LightEmission = lightEm
		beam.LightInfluence = 0
		beam.ZOffset = zOff
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0),
			NumberSequenceKeypoint.new(0.85, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Width0 = w0 * 1.2
		beam.Width1 = w1 * 1.2
		beam.Parent = pivot

		TweenService:Create(
			beam,
			TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Width0 = 0, Width1 = 0 }
		):Play()
	end

	-- Outer colored arc + inner hot white core
	addArcBeam("OuterArc", primaryColor, 0.2, 3.2, 0.0, 0.9)
	addArcBeam("InnerCore", Color3.fromRGB(240, 250, 255), 0.1, 1.1, 0.02, 1.0)

	-- Sweep 175 deg (never exact 180)
	TweenService:Create(
		pivot,
		TweenInfo.new(duration * 0.75, Enum.EasingStyle.Expo, Enum.EasingDirection.Out),
		{ CFrame = CFrame.Angles(0, math.rad(90), 0) }
	):Play()

	VfxUtil.flashLight(pivot, primaryColor, 4, 14, duration)
	VfxUtil.emitAndCleanup(carrier, duration + 0.1)
end
```

## 5. Mesh VFX Animated Frame Swapper (Blender Ribbon -> Roblox)

When using a Blender-exported curved slash/tornado `MeshPart` with an array of uploaded PNG texture frame IDs (e.g., 12 to 16 frames at 24-30 FPS):

```luau
local function playMeshFrameVfx(templateMesh: MeshPart, cf: CFrame, frameIds: { string }, fps: number)
	local mesh = templateMesh:Clone()
	mesh.CFrame = cf
	mesh.Anchored = true
	mesh.CanCollide = false
	mesh.CanTouch = false
	mesh.CanQuery = false
	mesh.CastShadow = false
	mesh.Parent = workspace

	local step = 1 / fps
	task.spawn(function()
		for _, assetId in frameIds do
			if not mesh.Parent then
				return
			end
			mesh.TextureID = assetId
			task.wait(step)
		end
		mesh:Destroy()
	end)
end
```

## 6. High-Speed + High-Drag Debris and Sparks Recipe

For crisp combat hits or ground slams, pair high initial `Speed` with high `Drag` so particles burst outward fast and decelerate sharply:

- `Sparks`: `Orientation = VelocityParallel`, `Squash = NumberSequence.new(0.85)`, `Speed = NumberRange.new(45, 85)`, `Drag = 6`, `Lifetime = NumberRange.new(0.2, 0.45)`, `LightEmission = 1`.
- `Debris (rocks / leaves)`: `Speed = NumberRange.new(55, 95)`, `Drag = 5`, `Acceleration = Vector3.new(0, -30, 0)`, `RotSpeed = NumberRange.new(-180, 180)`, `Lifetime = NumberRange.new(0.45, 0.9)`, `LightEmission = 0`.
- `Ground Shockwave`: `Orientation = VelocityPerpendicular`, `Speed = NumberRange.new(0.01)`, `Size` growing linearly from `1` to `14`, `Transparency` holding `0.15` until `t = 0.5` then snapping to `1.0`.

## 7. Lighting and Post-Processing Baseline

Always test assets and VFX in both day and night under unified lighting:

- **Lighting Style:** Realistic / Future-quality lighting with soft shadows.
- **Atmosphere:** `Density = 0.25 to 0.35`, `Haze = 1.0 to 2.0`, `Glare = 0.2`.
- **BloomEffect:** `Intensity = 0.35 to 0.6`, `Size = 18 to 24`, `Threshold = 1.2 to 1.6` (makes `Neon` and `LightEmission = 1` VFX pop without washing out daytime geometry).
- **ColorCorrectionEffect:** `Contrast = 0.05 to 0.12`, `Saturation = 0.05 to 0.12`.
