--!strict
-- Cartoon Medieval Articulated 3D Beast Builder (per design.md §2.2 & §6)
-- Supports Artist override models in ReplicatedStorage.Assets.Beasts[SpeciesId],
-- and builds rich Motor6D-rigged procedural cartoon-medieval beasts with Highlight outlines,
-- 8 distinct archetypes, 5-tier scale/armor progression, and food cosmetics!

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require("../Theme")
local Beasts = require("../Data/Beasts")
local BeastConfig = require("../Config/BeastConfig")

local BeastModelBuilder = {}

export type BuildOptions = {
	SpeciesId: string,
	Level: number,
	Stage: number?,
	Mutations: { string },
	CFrame: CFrame,
	Name: string?,
	Parent: Instance,
	IsBattle: boolean?,
	IsEnemy: boolean?,
	IsRoaming: boolean?,
	BeastUid: string?,
}

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	Anchored: boolean?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	if props.Shape then
		if
			props.Shape == Enum.PartType.Ball
			and (props.Size.X ~= props.Size.Y or props.Size.Y ~= props.Size.Z)
		then
			-- Non-uniform ellipsoid via SpecialMesh(Sphere) so mushroom caps, plump bodies & oval eyes never shrink!
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		else
			p.Shape = props.Shape
		end
	end
	p.Transparency = props.Transparency or 0
	p.Anchored = props.Anchored == true
	p.CanCollide = false
	p.Massless = true
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function weldTo(part: BasePart, parentPart: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = parentPart
	w.Part1 = part
	w.Parent = part
end

-- Connects part1 to part0 around a world-space pivot CFrame using a Motor6D so BeastAnimator can animate it smoothly!
local function motorJoint(name: string, part0: BasePart, part1: BasePart, pivotCF: CFrame): Motor6D
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = part0
	m.Part1 = part1
	m.C0 = part0.CFrame:ToObjectSpace(pivotCF)
	m.C1 = part1.CFrame:ToObjectSpace(pivotCF)
	m.Parent = part0
	return m
end

local function hasTag(tags: { string }, tag: string): boolean
	for _, m in tags do
		if m == tag then
			return true
		end
	end
	return false
end

local function lightenColor(c: Color3, amount: number): Color3
	return Color3.new(
		math.clamp(c.R + amount, 0, 1),
		math.clamp(c.G + amount, 0, 1),
		math.clamp(c.B + amount, 0, 1)
	)
end

local function darkenColor(c: Color3, amount: number): Color3
	return Color3.new(
		math.clamp(c.R - amount, 0, 1),
		math.clamp(c.G - amount, 0, 1),
		math.clamp(c.B - amount, 0, 1)
	)
end

-- Cartoon-Medieval Ink Outline via Roblox Highlight (design.md §6.3)
local function attachCartoonOutline(model: Model)
	local existing = model:FindFirstChild("CartoonOutline")
	if existing then
		return
	end
	local hl = Instance.new("Highlight")
	hl.Name = "CartoonOutline"
	hl.OutlineColor = Theme.Color.Outline
	hl.OutlineTransparency = 0
	hl.FillColor = Color3.new(1, 1, 1)
	hl.FillTransparency = 1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
end

-- Expressive Cartoon Eyes: big white sclera, colored/dark pupils, tiny catchlight, friendly or fierce brows!
local function addExpressiveEyes(
	model: Model,
	head: BasePart,
	scale: number,
	eyeOffsetZ: number,
	eyeSpacingX: number,
	eyeY: number,
	isEnemy: boolean,
	glowColor: Color3?,
	crimson: boolean
)
	local headCF = head.CFrame
	local pupilColor = if crimson
		then Color3.fromRGB(255, 36, 56)
		elseif glowColor then glowColor
		else Theme.Color.Outline
	local pupilMat = if crimson or glowColor
		then Enum.Material.Neon
		else Enum.Material.SmoothPlastic

	for _, side in { -1, 1 } do
		local sideTag = if side < 0 then "L" else "R"
		local eyeBaseCF = headCF
			* CFrame.new(side * eyeSpacingX * scale, eyeY * scale, eyeOffsetZ * scale)

		-- White sclera ball
		local sclera = makePart({
			Name = "EyeWhite_" .. sideTag,
			Size = Vector3.new(0.72, 0.80, 0.44) * scale,
			CFrame = eyeBaseCF,
			Color = if glowColor
				then darkenColor(glowColor, 0.55)
				else Color3.fromRGB(252, 250, 244),
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(sclera, head)

		-- Big expressive pupil
		local pupil = makePart({
			Name = "EyePupil_" .. sideTag,
			Size = Vector3.new(0.42, 0.50, 0.24) * scale,
			CFrame = eyeBaseCF * CFrame.new(0, -0.02 * scale, -0.18 * scale),
			Color = pupilColor,
			Material = pupilMat,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(pupil, head)

		-- Catchlight twinkle dot
		local glint = makePart({
			Name = "EyeGlint_" .. sideTag,
			Size = Vector3.new(0.16, 0.16, 0.12) * scale,
			CFrame = eyeBaseCF * CFrame.new(-0.10 * scale, 0.14 * scale, -0.26 * scale),
			Color = Color3.fromRGB(255, 255, 255),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(glint, head)

		-- Brows: enemies get angrier cartoon brows; allies get friendly expressive brows!
		local browAngle = if isEnemy then side * math.rad(-22) else side * math.rad(10)
		local brow = makePart({
			Name = "Brow_" .. sideTag,
			Size = Vector3.new(0.76, 0.20, 0.26) * scale,
			CFrame = eyeBaseCF
				* CFrame.new(0, 0.44 * scale, -0.08 * scale)
				* CFrame.Angles(0, 0, browAngle),
			Color = Theme.Color.Outline,
			Parent = model,
		})
		weldTo(brow, head)
	end
end

-- Stage 2..5 Medieval Evolution Accessories & Auras (per design.md §6.1)
local function addEvolutionTierGear(
	model: Model,
	rootPart: BasePart,
	body: BasePart,
	head: BasePart,
	scale: number,
	stage: number,
	elemColor: Color3
)
	-- Stage 2+ (Juvenile): Medieval leather collar with iron clasp!
	if stage >= 2 then
		local collar = makePart({
			Name = "Evo_LeatherCollar",
			Size = Vector3.new(2.7, 0.52, 2.7) * scale,
			CFrame = body.CFrame * CFrame.new(0, 0.72 * scale, -1.6 * scale),
			Color = Theme.Color.WoodMid,
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		weldTo(collar, body)

		local clasp = makePart({
			Name = "Evo_CollarClasp",
			Size = Vector3.new(0.62, 0.62, 0.45) * scale,
			CFrame = collar.CFrame * CFrame.new(0, -0.05 * scale, -1.3 * scale),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Metal,
			Parent = model,
		})
		weldTo(clasp, body)
	end

	-- Stage 3+ (Adult): Iron shoulder pauldrons with rivets + soft sparkles!
	if stage >= 3 then
		for _, side in { -1, 1 } do
			local pauldron = makePart({
				Name = if side < 0 then "Evo_PauldronL" else "Evo_PauldronR",
				Size = Vector3.new(1.1, 1.35, 1.65) * scale,
				CFrame = body.CFrame
					* CFrame.new(side * 2.05 * scale, 0.42 * scale, -0.7 * scale)
					* CFrame.Angles(0, 0, side * math.rad(-14)),
				Color = Theme.Color.Metal,
				Material = Enum.Material.SmoothPlastic,
				Parent = model,
			})
			weldTo(pauldron, body)

			local rivet = makePart({
				Name = "Evo_Rivet",
				Size = Vector3.new(0.28, 0.28, 0.28) * scale,
				CFrame = pauldron.CFrame * CFrame.new(side * 0.48 * scale, 0.22 * scale, 0),
				Color = Theme.Color.Gold,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(rivet, body)
		end

		local spk = Instance.new("Sparkles")
		spk.SparkleColor = elemColor
		spk.Parent = body
	end

	-- Stage 4+ (Elder): Crimson medieval war-cape + glowing particle aura!
	if stage >= 4 then
		local cape = makePart({
			Name = "Evo_WarCape",
			Size = Vector3.new(2.8, 0.24, 3.3) * scale,
			CFrame = body.CFrame
				* CFrame.new(0, 1.48 * scale, 0.65 * scale)
				* CFrame.Angles(math.rad(-12), 0, 0),
			Color = Theme.Color.Ribbon,
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		weldTo(cape, body)

		local capeTrim = makePart({
			Name = "Evo_CapeTrim",
			Size = Vector3.new(2.85, 0.28, 0.42) * scale,
			CFrame = cape.CFrame * CFrame.new(0, 0, 1.55 * scale),
			Color = Theme.Color.Gold,
			Parent = model,
		})
		weldTo(capeTrim, body)

		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(elemColor, Theme.Color.Gold)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.28 * scale),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Lifetime = NumberRange.new(0.6, 1.1)
		emitter.Rate = 8
		emitter.Speed = NumberRange.new(1.5, 3.2)
		emitter.SpreadAngle = Vector2.new(35, 35)
		emitter.Parent = body
	end

	-- Stage 5 (Titan): Golden Royal Crown + Ground Shockwave Ring!
	if stage >= 5 then
		local crownBase = makePart({
			Name = "Evo_TitanCrown",
			Size = Vector3.new(1.85, 0.55, 1.85) * scale,
			CFrame = head.CFrame * CFrame.new(0, 1.48 * scale, 0),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		weldTo(crownBase, head)

		for i = -1, 1 do
			local spike = makePart({
				Name = "Evo_CrownPoint",
				Size = Vector3.new(0.36, 0.65, 0.36) * scale,
				CFrame = crownBase.CFrame
					* CFrame.new(i * 0.62 * scale, 0.45 * scale, -0.78 * scale),
				Color = Theme.Color.Gold,
				Material = Enum.Material.Neon,
				Parent = model,
			})
			weldTo(spike, head)
		end

		local jewel = makePart({
			Name = "Evo_CrownJewel",
			Size = Vector3.new(0.45, 0.45, 0.28) * scale,
			CFrame = crownBase.CFrame * CFrame.new(0, 0.05 * scale, -0.95 * scale),
			Color = Theme.Color.Ribbon,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(jewel, head)

		local groundRing = makePart({
			Name = "Evo_TitanGroundRing",
			Size = Vector3.new(0.22, 6.2 * scale, 6.2 * scale),
			CFrame = rootPart.CFrame * CFrame.new(0, 0.14, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Cylinder,
			Transparency = 0.52,
			Parent = model,
		})
		weldTo(groundRing, rootPart)
	end
end

-- Fun Cosmetic Foods welded cleanly onto the animated bones!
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
			Size = Vector3.new(3.1, 0.62, 3.1) * scale,
			CFrame = body.CFrame * CFrame.new(0, 0.85 * scale, -1.55 * scale),
			Color = Color3.fromRGB(255, 102, 28),
			Material = Enum.Material.Neon,
			Parent = model,
		})
		weldTo(collar, body)
		local fire = Instance.new("Fire")
		fire.Heat = 6
		fire.Size = 2.6 * scale
		fire.Color = Color3.fromRGB(255, 118, 32)
		fire.SecondaryColor = Theme.Color.Gold
		fire.Parent = collar
	end

	if hasTag(cosmetics, "IceSpikes") then
		for _, offset in
			{
				Vector3.new(-0.85, 1.65, 0.35),
				Vector3.new(0, 1.95, 0.85),
				Vector3.new(0.85, 1.65, 0.35),
			}
		do
			local spike = makePart({
				Name = "Cos_IceSpike",
				Size = Vector3.new(0.65, 1.65, 0.65) * scale,
				CFrame = body.CFrame
					* CFrame.new(offset * scale)
					* CFrame.Angles(math.rad(-18), 0, 0),
				Color = Theme.Creature.GhostBlue,
				Material = Enum.Material.Ice,
				Parent = model,
			})
			weldTo(spike, body)
		end
	end

	if hasTag(cosmetics, "StaticAura") then
		local sparks = Instance.new("Sparkles")
		sparks.SparkleColor = Theme.Creature.SparkYellow
		sparks.Parent = body
	end

	if hasTag(cosmetics, "GoldenSparkle") then
		local sparks = Instance.new("Sparkles")
		sparks.SparkleColor = Theme.Color.Gold
		sparks.Parent = head
	end

	if hasTag(cosmetics, "VoidRing") then
		local ring = makePart({
			Name = "Cos_VoidRing",
			Size = Vector3.new(0.32, 5.4 * scale, 5.4 * scale),
			CFrame = body.CFrame * CFrame.Angles(0, 0, math.rad(90)),
			Color = Theme.Rarity.Epic,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Cylinder,
			Transparency = 0.25,
			Parent = model,
		})
		weldTo(ring, body)
	end

	if hasTag(cosmetics, "CosmicCrown") then
		local crown = makePart({
			Name = "Cos_CosmicCrown",
			Size = Vector3.new(1.9, 0.62, 1.9) * scale,
			CFrame = head.CFrame * CFrame.new(0, 1.65 * scale, 0),
			Color = Theme.Color.Energy,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		weldTo(crown, head)
		local light = Instance.new("PointLight")
		light.Color = Theme.Color.Energy
		light.Range = 14
		light.Brightness = 1.4
		light.Parent = crown
	end
end

-- Builds 4 sturdy articulated cartoon legs connected via Motor6Ds!
local function addFourLegs(
	model: Model,
	body: BasePart,
	scale: number,
	legColor: Color3,
	pawColor: Color3,
	xSpread: number,
	zSpread: number,
	legHeight: number
)
	local defs = {
		{ Name = "LegFL", Off = Vector3.new(-xSpread, -legHeight * 0.55, -zSpread) },
		{ Name = "LegFR", Off = Vector3.new(xSpread, -legHeight * 0.55, -zSpread) },
		{ Name = "LegBL", Off = Vector3.new(-xSpread, -legHeight * 0.55, zSpread) },
		{ Name = "LegBR", Off = Vector3.new(xSpread, -legHeight * 0.55, zSpread) },
	}
	for _, d in defs do
		local hipCF = body.CFrame * CFrame.new(d.Off.X * scale, -0.8 * scale, d.Off.Z * scale)
		local leg = makePart({
			Name = d.Name,
			Size = Vector3.new(0.95, legHeight, 0.95) * scale,
			CFrame = hipCF * CFrame.new(0, -legHeight * 0.5 * scale, 0),
			Color = legColor,
			Parent = model,
		})
		motorJoint("Motor_" .. d.Name, body, leg, hipCF)

		local paw = makePart({
			Name = d.Name .. "_Paw",
			Size = Vector3.new(1.06, 0.42, 1.15) * scale,
			CFrame = leg.CFrame * CFrame.new(0, -legHeight * 0.45 * scale, -0.1 * scale),
			Color = pawColor,
			Parent = model,
		})
		weldTo(paw, leg)
	end
end

-- Builds articulated flapping wings (used by WingedDrake & Cockatrice!)
local function addFlappingWings(
	model: Model,
	body: BasePart,
	scale: number,
	wingColor: Color3,
	tipColor: Color3,
	wingSpan: number
)
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "WingL" else "WingR"
		local shoulderCF = body.CFrame
			* CFrame.new(side * 1.85 * scale, 0.65 * scale, -0.25 * scale)
		local wing = makePart({
			Name = tag,
			Size = Vector3.new(wingSpan, 0.34, 2.35) * scale,
			CFrame = shoulderCF
				* CFrame.Angles(0, 0, side * math.rad(22))
				* CFrame.new(side * wingSpan * 0.48 * scale, 0, 0.25 * scale),
			Color = wingColor,
			Parent = model,
		})
		motorJoint("Motor_" .. tag, body, wing, shoulderCF)

		local wingTip = makePart({
			Name = tag .. "_Tip",
			Size = Vector3.new(wingSpan * 0.55, 0.28, 1.75) * scale,
			CFrame = wing.CFrame
				* CFrame.new(side * wingSpan * 0.56 * scale, 0.1 * scale, 0.2 * scale)
				* CFrame.Angles(0, side * math.rad(-14), side * math.rad(12)),
			Color = tipColor,
			Parent = model,
		})
		weldTo(wingTip, wing)
	end
end

function BeastModelBuilder.Build(opts: BuildOptions): (Model, BasePart)
	local species = Beasts.Species[opts.SpeciesId]
	assert(species ~= nil, "Unknown speciesId: " .. tostring(opts.SpeciesId))

	local stage = opts.Stage or species.Stage or 1
	local scale = if opts.IsBattle
		then BeastConfig.GetBattleScale(stage, opts.Level)
		else BeastConfig.GetPlotScale(stage, opts.Level)

	-- 1. Check for Artist-modeled override in ReplicatedStorage.Assets.Beasts[SpeciesId]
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
			attachCartoonOutline(clone)
			addCosmeticVisuals(clone, rootPart, rootPart, scale, opts.Mutations)
			clone.Parent = opts.Parent
			return clone, rootPart
		end
		clone:Destroy()
	end

	-- 2. Procedural Cartoon-Medieval Articulated Rig (Phase A — design.md §2.2 & §6)
	local archetype = BeastConfig.GetArchetype(opts.SpeciesId)
	local baseColor = Color3.fromRGB(species.Color[1], species.Color[2], species.Color[3])
	local accentColor = darkenColor(baseColor, 0.16)
	local bellyColor = lightenColor(baseColor, 0.22)
	local ivory = Theme.Creature.BoneIvory
	local isEnemy = opts.IsEnemy == true
	local crimson = hasTag(opts.Mutations, "CrimsonEyes")

	local model = Instance.new("Model")
	model.Name = opts.Name or ("Beast_" .. opts.SpeciesId)
	model:SetAttribute("Archetype", archetype)
	model:SetAttribute("Stage", stage)
	model:SetAttribute("IsEnemy", isEnemy)
	model:SetAttribute("IsRoaming", opts.IsRoaming == true)
	model:SetAttribute("ScaleFactor", scale)
	if opts.BeastUid then
		model:SetAttribute("BeastUid", opts.BeastUid)
	end

	-- Ground-level Anchored RootPart so feet always stay cleanly on ground & PivotTo works!
	local rootPart = makePart({
		Name = "RootPart",
		Size = Vector3.new(1, 0.4, 1),
		CFrame = opts.CFrame,
		Color = baseColor,
		Transparency = 1,
		Anchored = true,
		Parent = model,
	})
	model.PrimaryPart = rootPart

	local body: BasePart
	local head: BasePart

	if archetype == "BoarHound" then
		local bodyHeight = 2.35 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.8, 2.75, 4.3) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.0 * scale, 0))

		local belly = makePart({
			Name = "Belly",
			Size = Vector3.new(3.2, 1.2, 3.6) * scale,
			CFrame = bodyCF * CFrame.new(0, -0.95 * scale, 0),
			Color = bellyColor,
			Parent = model,
		})
		weldTo(belly, body)

		-- Spiny Bristle Mane (Tusk Boar reference silhouette!)
		for i = 0, 3 do
			local spine = makePart({
				Name = "ManeSpine_" .. i,
				Size = Vector3.new(0.68, 1.05 + (i % 2) * 0.25, 0.88) * scale,
				CFrame = bodyCF
					* CFrame.new(0, 1.62 * scale, (-1.4 + i * 0.95) * scale)
					* CFrame.Angles(math.rad(-22), 0, 0),
				Color = accentColor,
				Parent = model,
			})
			weldTo(spine, body)
		end

		-- Articulated Head & Jaw
		local neckCF = bodyCF * CFrame.new(0, 0.72 * scale, -1.95 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(3.0, 2.55, 2.65) * scale,
			CFrame = neckCF * CFrame.new(0, 0.45 * scale, -0.85 * scale),
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local jawPivot = head.CFrame * CFrame.new(0, -0.78 * scale, -0.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.9, 0.65, 1.45) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.18 * scale, -0.62 * scale),
			Color = accentColor,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		local snout = makePart({
			Name = "Snout",
			Size = Vector3.new(1.75, 0.95, 1.05) * scale,
			CFrame = head.CFrame * CFrame.new(0, -0.15 * scale, -1.42 * scale),
			Color = bellyColor,
			Parent = model,
		})
		weldTo(snout, head)

		-- Curved Bone-Ivory Tusks!
		for _, side in { -1, 1 } do
			local tusk = makePart({
				Name = if side < 0 then "TuskL" else "TuskR",
				Size = Vector3.new(0.42, 1.25 + stage * 0.18, 0.42) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 1.05 * scale, -0.25 * scale, -1.65 * scale)
					* CFrame.Angles(math.rad(-24), 0, side * math.rad(-22)),
				Color = ivory,
				Parent = model,
			})
			weldTo(tusk, head)

			local ear = makePart({
				Name = if side < 0 then "EarL" else "EarR",
				Size = Vector3.new(0.76, 1.25, 0.65) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 1.18 * scale, 1.38 * scale, 0.25 * scale)
					* CFrame.Angles(0, 0, side * math.rad(-20)),
				Color = accentColor,
				Parent = model,
			})
			weldTo(ear, head)
		end

		addExpressiveEyes(model, head, scale, -1.28, 0.82, 0.35, isEnemy, nil, crimson)

		local tailPivot = bodyCF * CFrame.new(0, 0.45 * scale, 2.1 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(0.85, 0.85, 2.0) * scale,
			CFrame = tailPivot * CFrame.Angles(math.rad(28), 0, 0) * CFrame.new(0, 0, 0.85 * scale),
			Color = accentColor,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		addFourLegs(model, body, scale, accentColor, ivory, 1.35, 1.45, 1.45)
	elseif archetype == "StormLynx" then
		local bodyHeight = 2.35 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.1, 2.35, 4.4) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.0 * scale, 0))

		local ruff = makePart({
			Name = "ChestRuff",
			Size = Vector3.new(2.7, 1.7, 1.6) * scale,
			CFrame = bodyCF * CFrame.new(0, 0.1 * scale, -1.85 * scale),
			Color = Theme.Creature.SparkYellow,
			Parent = model,
		})
		weldTo(ruff, body)

		local neckCF = bodyCF * CFrame.new(0, 0.85 * scale, -1.9 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.75, 2.35, 2.45) * scale,
			CFrame = neckCF * CFrame.new(0, 0.45 * scale, -0.75 * scale),
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local jawPivot = head.CFrame * CFrame.new(0, -0.72 * scale, -0.35 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.5, 0.52, 1.25) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.15 * scale, -0.52 * scale),
			Color = bellyColor,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Swept lightning-bolt ears & cheek tufts!
		for _, side in { -1, 1 } do
			local ear = makePart({
				Name = if side < 0 then "EarL" else "EarR",
				Size = Vector3.new(0.65, 1.75 + stage * 0.15, 0.65) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 0.98 * scale, 1.55 * scale, 0.25 * scale)
					* CFrame.Angles(math.rad(-18), 0, side * math.rad(-24)),
				Color = accentColor,
				Parent = model,
			})
			weldTo(ear, head)

			local tuft = makePart({
				Name = if side < 0 then "TuftL" else "TuftR",
				Size = Vector3.new(0.95, 0.48, 0.55) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 1.48 * scale, -0.25 * scale, -0.25 * scale)
					* CFrame.Angles(0, 0, side * math.rad(18)),
				Color = Theme.Creature.SparkYellow,
				Parent = model,
			})
			weldTo(tuft, head)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.2,
			0.74,
			0.24,
			isEnemy,
			Theme.Creature.SparkYellow,
			crimson
		)

		local tailPivot = bodyCF * CFrame.new(0, 0.65 * scale, 2.15 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(0.65, 0.65, 2.8) * scale,
			CFrame = tailPivot * CFrame.Angles(math.rad(36), 0, 0) * CFrame.new(0, 0, 1.25 * scale),
			Color = Theme.Creature.SparkYellow,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		addFourLegs(model, body, scale, accentColor, Theme.Creature.SparkYellow, 1.15, 1.55, 1.5)
	elseif archetype == "SlimeCap" then
		-- Chunky Bouncy Mushroom-Slime Creature (Bog Wraith + Maw Cap cartoon fusion!)
		local bodyHeight = 2.0 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.8, 3.2, 3.8) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 0.6 * scale, 0))

		-- Oversized Spotted Cartoon Mushroom Cap as the Head!
		local neckCF = bodyCF * CFrame.new(0, 1.2 * scale, 0)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(4.9, 1.95, 4.9) * scale,
			CFrame = neckCF * CFrame.new(0, 0.72 * scale, 0),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		-- Cream spots on cap
		for _, off in
			{
				Vector3.new(-1.35, 0.55, -1.15),
				Vector3.new(1.4, 0.45, -1.05),
				Vector3.new(0, 0.85, 1.2),
				Vector3.new(-1.2, 0.45, 1.1),
			}
		do
			local spot = makePart({
				Name = "CapSpot",
				Size = Vector3.new(0.88, 0.45, 0.88) * scale,
				CFrame = head.CFrame * CFrame.new(off * scale),
				Color = Theme.Color.Cream,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(spot, head)
		end

		-- Glowing Antenna Lure bobbing on top!
		local stem = makePart({
			Name = "LureStem",
			Size = Vector3.new(0.26, 1.25, 0.26) * scale,
			CFrame = head.CFrame
				* CFrame.new(0, 1.25 * scale, -0.5 * scale)
				* CFrame.Angles(math.rad(-25), 0, 0),
			Color = Theme.Color.WoodDark,
			Parent = model,
		})
		weldTo(stem, head)
		local lure = makePart({
			Name = "LureGlow",
			Size = Vector3.new(0.68, 0.68, 0.68) * scale,
			CFrame = stem.CFrame * CFrame.new(0, 0.68 * scale, 0),
			Color = Theme.Creature.GhostBlue,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(lure, head)

		local jawPivot = bodyCF * CFrame.new(0, -0.45 * scale, -1.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.8, 0.55, 0.8) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.15 * scale, -0.25 * scale),
			Color = Theme.Color.Outline,
			Parent = model,
		})
		motorJoint("Motor_Jaw", body, jaw, jawPivot)

		addExpressiveEyes(
			model,
			body,
			scale,
			-1.78,
			0.82,
			0.28,
			isEnemy,
			Theme.Creature.GhostBlue,
			crimson
		)

		-- Stubby bouncy root feet
		addFourLegs(
			model,
			body,
			scale,
			Theme.Color.WoodDark,
			Theme.Creature.BoneIvory,
			1.15,
			0.95,
			0.85
		)
	elseif archetype == "WingedDrake" then
		local bodyHeight = 2.65 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.6, 2.8, 4.8) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.1 * scale, 0))

		local chestPlate = makePart({
			Name = "BellyPlates",
			Size = Vector3.new(2.7, 1.4, 4.0) * scale,
			CFrame = bodyCF * CFrame.new(0, -0.85 * scale, -0.15 * scale),
			Color = ivory,
			Parent = model,
		})
		weldTo(chestPlate, body)

		local neckCF = bodyCF * CFrame.new(0, 1.1 * scale, -2.1 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.85, 2.35, 2.95) * scale,
			CFrame = neckCF * CFrame.new(0, 0.65 * scale, -0.85 * scale),
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local jawPivot = head.CFrame * CFrame.new(0, -0.78 * scale, -0.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(2.1, 0.62, 1.85) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.18 * scale, -0.75 * scale),
			Color = accentColor,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Curved Swept Dragon Horns!
		for _, side in { -1, 1 } do
			local horn = makePart({
				Name = if side < 0 then "HornL" else "HornR",
				Size = Vector3.new(0.48, 1.85 + stage * 0.22, 0.48) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 0.92 * scale, 1.42 * scale, 0.55 * scale)
					* CFrame.Angles(math.rad(-38), 0, side * math.rad(-18)),
				Color = ivory,
				Parent = model,
			})
			weldTo(horn, head)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.42,
			0.85,
			0.25,
			isEnemy,
			Theme.Creature.SparkYellow,
			crimson
		)
		addFlappingWings(model, body, scale, accentColor, Theme.Color.Gold, 3.3 + stage * 0.25)

		local tailPivot = bodyCF * CFrame.new(0, 0.2 * scale, 2.35 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(1.05, 1.05, 3.4) * scale,
			CFrame = tailPivot * CFrame.Angles(math.rad(12), 0, 0) * CFrame.new(0, 0, 1.55 * scale),
			Color = accentColor,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		local tailSpade = makePart({
			Name = "TailSpade",
			Size = Vector3.new(1.45, 0.35, 1.25) * scale,
			CFrame = tail.CFrame * CFrame.new(0, 0, 1.85 * scale),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		weldTo(tailSpade, tail)

		addFourLegs(model, body, scale, accentColor, ivory, 1.38, 1.55, 1.6)
	elseif archetype == "StagGuardian" then
		local bodyHeight = 2.8 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.3, 2.6, 4.7) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.15 * scale, 0))

		local crystal = makePart({
			Name = "ChestCrystal",
			Size = Vector3.new(1.1, 1.35, 0.65) * scale,
			CFrame = bodyCF * CFrame.new(0, 0.1 * scale, -2.35 * scale),
			Color = Theme.Creature.GhostBlue,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		weldTo(crystal, body)

		local neckCF = bodyCF * CFrame.new(0, 1.2 * scale, -1.95 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.55, 2.35, 2.75) * scale,
			CFrame = neckCF * CFrame.new(0, 0.85 * scale, -0.65 * scale),
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local jawPivot = head.CFrame * CFrame.new(0, -0.78 * scale, -0.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.5, 0.5, 1.35) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.15 * scale, -0.58 * scale),
			Color = bellyColor,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Noble Branching Antlers!
		for _, side in { -1, 1 } do
			local mainAntler = makePart({
				Name = if side < 0 then "AntlerL" else "AntlerR",
				Size = Vector3.new(0.42, 2.45 + stage * 0.25, 0.42) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 0.88 * scale, 1.85 * scale, 0.15 * scale)
					* CFrame.Angles(0, 0, side * math.rad(-26)),
				Color = ivory,
				Parent = model,
			})
			weldTo(mainAntler, head)

			local prong = makePart({
				Name = "AntlerProng",
				Size = Vector3.new(0.32, 1.15, 0.32) * scale,
				CFrame = mainAntler.CFrame
					* CFrame.new(side * 0.38 * scale, 0.25 * scale, -0.25 * scale)
					* CFrame.Angles(math.rad(28), 0, side * math.rad(35)),
				Color = Theme.Creature.GhostBlue,
				Material = Enum.Material.Neon,
				Parent = model,
			})
			weldTo(prong, head)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.32,
			0.78,
			0.22,
			isEnemy,
			Theme.Creature.GhostBlue,
			crimson
		)

		local tailPivot = bodyCF * CFrame.new(0, 0.65 * scale, 2.3 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(1.0, 1.0, 1.2) * scale,
			CFrame = tailPivot * CFrame.new(0, 0.2 * scale, 0.55 * scale),
			Color = Theme.Color.Cream,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		addFourLegs(model, body, scale, accentColor, Theme.Color.MetalDark, 1.2, 1.65, 1.8)
	elseif archetype == "Cockatrice" then
		-- Giant Plated Cartoon Thunder Bird (Cockatrice Mount reference!)
		local bodyHeight = 2.6 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.4, 3.1, 4.1) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.0 * scale, 0))

		local neckCF = bodyCF * CFrame.new(0, 1.25 * scale, -1.45 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.55, 2.45, 2.55) * scale,
			CFrame = neckCF * CFrame.new(0, 0.85 * scale, -0.45 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		-- Golden Hooked Beak + Jaw
		local upperBeak = makePart({
			Name = "Beak",
			Size = Vector3.new(1.05, 0.75, 1.45) * scale,
			CFrame = head.CFrame * CFrame.new(0, -0.1 * scale, -1.55 * scale),
			Color = Theme.Color.Gold,
			Parent = model,
		})
		weldTo(upperBeak, head)

		local jawPivot = head.CFrame * CFrame.new(0, -0.52 * scale, -0.95 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(0.88, 0.36, 1.05) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.1 * scale, -0.45 * scale),
			Color = Theme.Color.GoldShadow,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Plated Feather Crest!
		for i = 0, 2 do
			local plume = makePart({
				Name = "CrestPlume_" .. i,
				Size = Vector3.new(0.55, 1.45 - i * 0.22, 0.78) * scale,
				CFrame = head.CFrame
					* CFrame.new(0, 1.35 * scale, (-0.1 + i * 0.6) * scale)
					* CFrame.Angles(math.rad(-26 - i * 10), 0, 0),
				Color = Theme.Color.Ribbon,
				Parent = model,
			})
			weldTo(plume, head)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.1,
			0.76,
			0.25,
			isEnemy,
			Theme.Creature.SparkYellow,
			crimson
		)
		addFlappingWings(model, body, scale, accentColor, Theme.Color.Gold, 3.4 + stage * 0.25)

		local tailPivot = bodyCF * CFrame.new(0, 0.35 * scale, 1.85 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(2.2, 0.42, 2.55) * scale,
			CFrame = tailPivot * CFrame.Angles(math.rad(28), 0, 0) * CFrame.new(0, 0, 1.15 * scale),
			Color = Theme.Color.Gold,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		-- Two sturdy bird legs!
		for _, side in { -1, 1 } do
			local tag = if side < 0 then "LegFL" else "LegFR"
			local hipCF = bodyCF * CFrame.new(side * 0.95 * scale, -1.05 * scale, 0)
			local leg = makePart({
				Name = tag,
				Size = Vector3.new(0.75, 1.55, 0.75) * scale,
				CFrame = hipCF * CFrame.new(0, -0.75 * scale, 0),
				Color = Theme.Color.GoldShadow,
				Parent = model,
			})
			motorJoint("Motor_" .. tag, body, leg, hipCF)

			local talon = makePart({
				Name = tag .. "_Talon",
				Size = Vector3.new(1.15, 0.35, 1.45) * scale,
				CFrame = leg.CFrame * CFrame.new(0, -0.75 * scale, -0.25 * scale),
				Color = Theme.Color.Gold,
				Parent = model,
			})
			weldTo(talon, leg)
		end
	elseif archetype == "CoiledWyrm" then
		-- Articulated Segmented Armored Serpent (Thunder Wyrm reference!)
		local bodyHeight = 2.0 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, -0.6 * scale)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.1, 2.6, 3.2) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Parent = model,
		})
		motorJoint(
			"Motor_Body",
			rootPart,
			body,
			opts.CFrame * CFrame.new(0, 0.9 * scale, -0.6 * scale)
		)

		local neckCF = bodyCF * CFrame.new(0, 0.85 * scale, -1.55 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(3.0, 2.45, 2.9) * scale,
			CFrame = neckCF * CFrame.new(0, 0.45 * scale, -0.95 * scale),
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local jawPivot = head.CFrame * CFrame.new(0, -0.75 * scale, -0.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(2.2, 0.6, 1.8) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.18 * scale, -0.72 * scale),
			Color = accentColor,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Curved Serpent Horns
		for _, side in { -1, 1 } do
			local horn = makePart({
				Name = if side < 0 then "HornL" else "HornR",
				Size = Vector3.new(0.45, 1.9 + stage * 0.2, 0.45) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 1.05 * scale, 1.35 * scale, 0.5 * scale)
					* CFrame.Angles(math.rad(-42), 0, side * math.rad(-22)),
				Color = ivory,
				Parent = model,
			})
			weldTo(horn, head)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.4,
			0.9,
			0.22,
			isEnemy,
			Theme.Creature.SparkYellow,
			crimson
		)

		-- Undulating Armored Segments (Seg1 -> Seg2 -> Claw Tail!)
		local seg1Pivot = bodyCF * CFrame.new(0, -0.15 * scale, 1.65 * scale)
		local seg1 = makePart({
			Name = "Seg1",
			Size = Vector3.new(2.6, 2.15, 2.6) * scale,
			CFrame = seg1Pivot * CFrame.new(0, -0.1 * scale, 1.15 * scale),
			Color = accentColor,
			Parent = model,
		})
		motorJoint("Motor_Seg1", body, seg1, seg1Pivot)

		local fin1 = makePart({
			Name = "DorsalFin1",
			Size = Vector3.new(0.45, 1.25, 1.4) * scale,
			CFrame = seg1.CFrame * CFrame.new(0, 1.35 * scale, 0),
			Color = Theme.Color.Gold,
			Parent = model,
		})
		weldTo(fin1, seg1)

		local seg2Pivot = seg1.CFrame * CFrame.new(0, -0.15 * scale, 1.3 * scale)
		local seg2 = makePart({
			Name = "Seg2",
			Size = Vector3.new(2.0, 1.7, 2.2) * scale,
			CFrame = seg2Pivot * CFrame.new(0, -0.1 * scale, 1.0 * scale),
			Color = baseColor,
			Parent = model,
		})
		motorJoint("Motor_Seg2", seg1, seg2, seg2Pivot)

		local tailPivot = seg2.CFrame * CFrame.new(0, 0, 1.15 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(1.25, 1.1, 2.0) * scale,
			CFrame = tailPivot
				* CFrame.Angles(math.rad(16), 0, 0)
				* CFrame.new(0, 0.1 * scale, 0.9 * scale),
			Color = ivory,
			Parent = model,
		})
		motorJoint("Motor_Tail", seg2, tail, tailPivot)
	else
		-- RoseThorn (Thornling — rose-petal bloom head & leafy ruff!)
		local bodyHeight = 2.1 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(2.8, 2.5, 2.8) * scale,
			CFrame = bodyCF,
			Color = Theme.Color.Leaf,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 0.85 * scale, 0))

		local neckCF = bodyCF * CFrame.new(0, 1.25 * scale, 0)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.75, 2.45, 2.55) * scale,
			CFrame = neckCF * CFrame.new(0, 1.0 * scale, 0),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		-- Layered Rose/Leaf Petal Crown!
		for i = 0, 5 do
			local angle = (i / 6) * math.pi * 2
			local petal = makePart({
				Name = "RosePetal_" .. i,
				Size = Vector3.new(1.15, 1.35, 0.48) * scale,
				CFrame = head.CFrame
					* CFrame.Angles(0, angle, 0)
					* CFrame.new(0, 0.35 * scale, -1.48 * scale)
					* CFrame.Angles(math.rad(-25), 0, 0),
				Color = if i % 2 == 0
					then Theme.Creature.RoseRed
					else lightenColor(baseColor, 0.14),
				Parent = model,
			})
			weldTo(petal, head)
		end

		local jawPivot = head.CFrame * CFrame.new(0, -0.65 * scale, -0.8 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.2, 0.42, 0.65) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.1 * scale, -0.22 * scale),
			Color = accentColor,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		addExpressiveEyes(model, head, scale, -1.18, 0.68, 0.12, isEnemy, nil, crimson)
		addFourLegs(model, body, scale, Theme.Color.LeafDark, Theme.Color.WoodMid, 0.95, 0.75, 1.1)
	end

	addEvolutionTierGear(model, rootPart, body, head, scale, stage, baseColor)
	addCosmeticVisuals(model, body, head, scale, opts.Mutations)
	attachCartoonOutline(model)

	CollectionService:AddTag(model, "AnimatedBeast")
	model.Parent = opts.Parent
	return model, body
end

return BeastModelBuilder
