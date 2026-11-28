--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Beasts = require("../Data/Beasts")

local BeastModelBuilder = {}

export type BuildOptions = {
	SpeciesId: string,
	Level: number,
	Mutations: { string },
	CFrame: CFrame,
	Name: string?,
	Parent: Instance,
}

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Transparency = props.Transparency or 0
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function hasTag(tags: { string }, tag: string): boolean
	for _, m in tags do
		if m == tag then
			return true
		end
	end
	return false
end

local function addCosmeticVisuals(
	model: Model,
	body: BasePart,
	head: BasePart,
	scale: number,
	cosmetics: { string }
)
	if hasTag(cosmetics, "FlameCollar") then
		local collar = makePart({
			Name = "Cos_FlameCollar",
			Size = Vector3.new(3.2, 0.7, 3.2) * scale,
			CFrame = body.CFrame * CFrame.new(0, 0.9 * scale, -1.7 * scale),
			Color = Color3.fromRGB(255, 102, 28),
			Material = Enum.Material.Neon,
			Parent = model,
		})
		local fire = Instance.new("Fire")
		fire.Heat = 6
		fire.Size = 3 * scale
		fire.Color = Color3.fromRGB(255, 118, 32)
		fire.SecondaryColor = Color3.fromRGB(255, 224, 96)
		fire.Parent = collar
	end

	if hasTag(cosmetics, "IceSpikes") then
		for _, offset in
			{ Vector3.new(-0.9, 1.9, 0.4), Vector3.new(0, 2.2, 0.9), Vector3.new(0.9, 1.9, 0.4) }
		do
			makePart({
				Name = "Cos_IceSpike",
				Size = Vector3.new(0.7, 1.8, 0.7) * scale,
				CFrame = body.CFrame
					* CFrame.new(offset * scale)
					* CFrame.Angles(math.rad(-18), 0, 0),
				Color = Color3.fromRGB(130, 228, 255),
				Material = Enum.Material.Ice,
				Parent = model,
			})
		end
	end

	if hasTag(cosmetics, "StaticAura") then
		local sparks = Instance.new("Sparkles")
		sparks.SparkleColor = Color3.fromRGB(255, 232, 62)
		sparks.Parent = body
	end

	if hasTag(cosmetics, "GoldenSparkle") then
		local sparks = Instance.new("Sparkles")
		sparks.SparkleColor = Color3.fromRGB(255, 214, 64)
		sparks.Parent = head
	end

	if hasTag(cosmetics, "VoidRing") then
		makePart({
			Name = "Cos_VoidRing",
			Size = Vector3.new(5.6, 0.35, 5.6) * scale,
			CFrame = body.CFrame * CFrame.new(0, 0.2 * scale, 0),
			Color = Color3.fromRGB(168, 72, 255),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Cylinder,
			Transparency = 0.25,
			Parent = model,
		})
	end

	if hasTag(cosmetics, "CosmicCrown") then
		local crown = makePart({
			Name = "Cos_CosmicCrown",
			Size = Vector3.new(2.0, 0.7, 2.0) * scale,
			CFrame = head.CFrame * CFrame.new(0, 1.7 * scale, 0),
			Color = Color3.fromRGB(64, 245, 232),
			Material = Enum.Material.Neon,
			Parent = model,
		})
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(64, 245, 232)
		light.Range = 14
		light.Brightness = 1.6
		light.Parent = crown
	end
end

-- First checks ReplicatedStorage.Assets.Beasts[SpeciesId] for Artist-built models!
-- Falls back seamlessly to our stylized placeholder beast if not modeled yet.
function BeastModelBuilder.Build(opts: BuildOptions): (Model, BasePart)
	local species = Beasts.Species[opts.SpeciesId]
	assert(species ~= nil, "Unknown speciesId: " .. tostring(opts.SpeciesId))

	local scale = species.SizeScale * (1 + math.min(0.42, math.max(0, opts.Level - 1) * 0.015))

	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local beastsFolder = if assets then assets:FindFirstChild("Beasts") else nil
	local template = if beastsFolder then beastsFolder:FindFirstChild(opts.SpeciesId) else nil

	if template and template:IsA("Model") then
		local clone = template:Clone()
		clone.Name = opts.Name or ("Beast_" .. opts.SpeciesId)
		local rootPart: BasePart? = clone.PrimaryPart
			or clone:FindFirstChildWhichIsA("BasePart", true)
		if rootPart then
			clone.PrimaryPart = rootPart
			for _, desc in clone:GetDescendants() do
				if desc:IsA("BasePart") then
					desc.Anchored = true
					desc.CanCollide = false
				end
			end
			clone:PivotTo(opts.CFrame * CFrame.new(0, rootPart.Size.Y * 0.5, 0))
			addCosmeticVisuals(clone, rootPart, rootPart, scale, opts.Mutations)
			clone.Parent = opts.Parent
			return clone, rootPart
		end
		clone:Destroy()
	end

	-- Stylized fallback placeholder beast
	local baseColor = Color3.fromRGB(species.Color[1], species.Color[2], species.Color[3])
	local accentColor = Color3.fromRGB(
		math.clamp(species.Color[1] - 32, 20, 255),
		math.clamp(species.Color[2] - 32, 20, 255),
		math.clamp(species.Color[3] - 32, 20, 255)
	)

	local model = Instance.new("Model")
	model.Name = opts.Name or ("Beast_" .. opts.SpeciesId)

	local bodyCF = opts.CFrame * CFrame.new(0, 2.3 * scale, 0)
	local body = makePart({
		Name = "Body",
		Size = Vector3.new(3.8, 2.8, 4.4) * scale,
		CFrame = bodyCF,
		Color = baseColor,
		Parent = model,
	})
	model.PrimaryPart = body

	local headCF = bodyCF * CFrame.new(0, 1.0 * scale, -2.5 * scale)
	local head = makePart({
		Name = "Head",
		Size = Vector3.new(2.8, 2.3, 2.4) * scale,
		CFrame = headCF,
		Color = baseColor,
		Parent = model,
	})

	makePart({
		Name = "Snout",
		Size = Vector3.new(1.5, 0.9, 0.9) * scale,
		CFrame = headCF * CFrame.new(0, -0.35 * scale, -1.3 * scale),
		Color = accentColor,
		Parent = model,
	})

	makePart({
		Name = "EarL",
		Size = Vector3.new(0.7, 1.2, 0.7) * scale,
		CFrame = headCF
			* CFrame.new(-1.0 * scale, 1.45 * scale, 0.2 * scale)
			* CFrame.Angles(0, 0, math.rad(14)),
		Color = accentColor,
		Parent = model,
	})
	makePart({
		Name = "EarR",
		Size = Vector3.new(0.7, 1.2, 0.7) * scale,
		CFrame = headCF
			* CFrame.new(1.0 * scale, 1.45 * scale, 0.2 * scale)
			* CFrame.Angles(0, 0, math.rad(-14)),
		Color = accentColor,
		Parent = model,
	})

	local crimson = hasTag(opts.Mutations, "CrimsonEyes")
	local eyeColor = if crimson then Color3.fromRGB(255, 36, 56) else Color3.fromRGB(24, 24, 30)
	local eyeMat = if crimson then Enum.Material.Neon else Enum.Material.SmoothPlastic
	makePart({
		Name = "EyeL",
		Size = Vector3.new(0.55, 0.65, 0.25) * scale,
		CFrame = headCF * CFrame.new(-0.75 * scale, 0.25 * scale, -1.22 * scale),
		Color = eyeColor,
		Material = eyeMat,
		Parent = model,
	})
	makePart({
		Name = "EyeR",
		Size = Vector3.new(0.55, 0.65, 0.25) * scale,
		CFrame = headCF * CFrame.new(0.75 * scale, 0.25 * scale, -1.22 * scale),
		Color = eyeColor,
		Material = eyeMat,
		Parent = model,
	})

	makePart({
		Name = "Tail",
		Size = Vector3.new(1.0, 1.0, 2.2) * scale,
		CFrame = bodyCF
			* CFrame.new(0, 0.6 * scale, 2.7 * scale)
			* CFrame.Angles(math.rad(25), 0, 0),
		Color = accentColor,
		Parent = model,
	})

	for i, legOff in
		{
			Vector3.new(-1.3, -1.65, -1.4),
			Vector3.new(1.3, -1.65, -1.4),
			Vector3.new(-1.3, -1.65, 1.4),
			Vector3.new(1.3, -1.65, 1.4),
		}
	do
		makePart({
			Name = "Leg_" .. i,
			Size = Vector3.new(1.0, 1.3, 1.0) * scale,
			CFrame = bodyCF * CFrame.new(legOff * scale),
			Color = accentColor,
			Parent = model,
		})
	end

	addCosmeticVisuals(model, body, head, scale, opts.Mutations)

	model.Parent = opts.Parent
	return model, body
end

return BeastModelBuilder
