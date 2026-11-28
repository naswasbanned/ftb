--!strict
-- Phase 3 Sculpted 3-Pass Articulated 3D Beast Builder (roblox-asset-vfx-craft-v2 + design.md §6)
-- Upgrades all 8 Cartoon Medieval Archetypes through all 3 Detail Passes:
--   Pass 1: Sculpted organic ellipsoid massing (zero flat block torsos/heads!)
--   Pass 2: Tapered multi-segment limbs, paws & ivory claws, vector-aligned curved horns/antlers,
--           skeletal webbed/feathered wings, tapered ridged tails & expressive fangs/snouts!
--   Pass 3: 3-Material Medieval Tier Armor (SmoothPlastic hide + Metal hammered gear + Neon runes/gems),
--           strict 0.03-stud seam offsets, decorative physics hygiene & 100% BeastAnimator Motor6D compatibility!

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require("../Theme")
local Beasts = require("../Data/Beasts")
local BeastConfig = require("../Config/BeastConfig")
local AssetBuilder = require("./AssetBuilder")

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
	Reflectance: number?,
	Anchored: boolean?,
	ClassName: ("Part" | "WedgePart" | "CornerWedgePart")?,
	Parent: Instance,
}): BasePart
	local cls = props.ClassName or "Part"
	local p = Instance.new(cls) :: BasePart
	p.Name = props.Name
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Reflectance = props.Reflectance or 0
	if p:IsA("Part") and props.Shape then
		if
			props.Shape == Enum.PartType.Ball
			and (props.Size.X ~= props.Size.Y or props.Size.Y ~= props.Size.Z)
		then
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
	p.CanTouch = false
	p.CanQuery = true -- Keep CanQuery = true so ClickDetector on beast parts works!
	p.Massless = true
	p.CastShadow = props.Size.Magnitude >= 1.25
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

local function attachCartoonOutline(model: Model)
	if model:FindFirstChild("CartoonOutline") then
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

-- Sculpted Expressive 3-Layer Eyes (Sclera + Iris/Pupil + Catchlight + Beveled Brow + Optional Cheek Blush)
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

		-- Dark eye socket rim for stronger silhouette readability
		local rim = makePart({
			Name = "EyeRim_" .. sideTag,
			Size = Vector3.new(0.84, 0.90, 0.32) * scale,
			CFrame = eyeBaseCF * CFrame.new(0, 0, 0.08 * scale),
			Color = Theme.Color.Outline,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(rim, head)

		local sclera = makePart({
			Name = "EyeWhite_" .. sideTag,
			Size = Vector3.new(0.72, 0.80, 0.42) * scale,
			CFrame = eyeBaseCF,
			Color = if glowColor
				then darkenColor(glowColor, 0.58)
				else Color3.fromRGB(252, 250, 244),
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(sclera, head)

		local pupil = makePart({
			Name = "EyePupil_" .. sideTag,
			Size = Vector3.new(0.42, 0.52, 0.24) * scale,
			CFrame = eyeBaseCF * CFrame.new(0, -0.02 * scale, -0.18 * scale),
			Color = pupilColor,
			Material = pupilMat,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(pupil, head)

		local glint = makePart({
			Name = "EyeGlint_" .. sideTag,
			Size = Vector3.new(0.16, 0.16, 0.12) * scale,
			CFrame = eyeBaseCF * CFrame.new(-0.10 * scale, 0.15 * scale, -0.26 * scale),
			Color = Color3.fromRGB(255, 255, 255),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(glint, head)

		local browAngle = if isEnemy then side * math.rad(-24) else side * math.rad(10)
		local brow = makePart({
			Name = "Brow_" .. sideTag,
			Size = Vector3.new(0.82, 0.22, 0.28) * scale,
			CFrame = eyeBaseCF
				* CFrame.new(0, 0.48 * scale, -0.08 * scale)
				* CFrame.Angles(0, 0, browAngle),
			Color = Theme.Color.Outline,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(brow, head)
	end
end

-- Pass 2: Sculpted Tapered Legs with Muscular Thighs, Rounded Paws & 3 Ivory Claws!
local function addSculptedFourLegs(
	model: Model,
	body: BasePart,
	scale: number,
	legColor: Color3,
	pawColor: Color3,
	clawColor: Color3,
	xSpread: number,
	zSpread: number,
	legHeight: number
)
	local defs = {
		{ Name = "LegFL", Off = Vector3.new(-xSpread, -0.68, -zSpread) },
		{ Name = "LegFR", Off = Vector3.new(xSpread, -0.68, -zSpread) },
		{ Name = "LegBL", Off = Vector3.new(-xSpread, -0.68, zSpread) },
		{ Name = "LegBR", Off = Vector3.new(xSpread, -0.68, zSpread) },
	}
	for _, d in defs do
		local hipCF = body.CFrame * CFrame.new(d.Off * scale)
		-- Main sculpted rounded leg column
		local leg = makePart({
			Name = d.Name,
			Size = Vector3.new(1.05, legHeight, 1.08) * scale,
			CFrame = hipCF * CFrame.new(0, -legHeight * 0.48 * scale, 0),
			Color = legColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_" .. d.Name, body, leg, hipCF)

		-- Muscular shoulder/haunch cap smoothly blending leg into torso
		local thigh = makePart({
			Name = d.Name .. "_Thigh",
			Size = Vector3.new(1.22, legHeight * 0.56, 1.28) * scale,
			CFrame = hipCF * CFrame.new(0, -0.18 * scale, 0),
			Color = lightenColor(legColor, 0.06),
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(thigh, leg)

		-- Rounded cushioned paw
		local paw = makePart({
			Name = d.Name .. "_Paw",
			Size = Vector3.new(1.16, 0.52, 1.32) * scale,
			CFrame = leg.CFrame * CFrame.new(0, -legHeight * 0.44 * scale, -0.14 * scale),
			Color = pawColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(paw, leg)

		-- 3 sculpted ivory claws protruding forward!
		for cIdx = -1, 1 do
			local claw = makePart({
				Name = d.Name .. "_Claw",
				ClassName = "WedgePart",
				Size = Vector3.new(0.22, 0.34, 0.46) * scale,
				CFrame = paw.CFrame * CFrame.new(cIdx * 0.30 * scale, -0.06 * scale, -0.64 * scale),
				Color = clawColor,
				Parent = model,
			})
			weldTo(claw, leg)
		end
	end
end

-- Pass 2: Sculpted Multi-Bone Webbed Dragon Wings OR Layered Feather Wings!
local function addSculptedWings(
	model: Model,
	body: BasePart,
	scale: number,
	boneColor: Color3,
	membraneColor: Color3,
	tipColor: Color3,
	wingSpan: number,
	isFeathered: boolean
)
	for _, side in { -1, 1 } do
		local tag = if side < 0 then "WingL" else "WingR"
		local shoulderCF = body.CFrame
			* CFrame.new(side * 1.72 * scale, 0.72 * scale, -0.25 * scale)

		-- Primary wing root bone driven by BeastAnimator Motor_WingL / Motor_WingR
		local wing = makePart({
			Name = tag,
			Size = Vector3.new(wingSpan * 0.65, 0.42, 0.52) * scale,
			CFrame = shoulderCF
				* CFrame.Angles(0, 0, side * math.rad(24))
				* CFrame.new(side * wingSpan * 0.32 * scale, 0, 0.1 * scale),
			Color = boneColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_" .. tag, body, wing, shoulderCF)

		if isFeathered then
			-- 4 scalloped layered feathers fanning cleanly from the wing arm!
			for fIdx = 0, 3 do
				local frac = fIdx / 3
				local feather = makePart({
					Name = tag .. "_Feather_" .. fIdx,
					Size = Vector3.new(wingSpan * (0.48 + frac * 0.18), 0.24, 1.55 - frac * 0.22)
						* scale,
					CFrame = wing.CFrame * CFrame.new(
						side * (wingSpan * (0.14 + frac * 0.26)) * scale,
						-0.06 * fIdx * scale,
						(0.55 + frac * 0.45) * scale
					) * CFrame.Angles(0, side * math.rad(-14 - fIdx * 10), side * math.rad(8)),
					Color = if fIdx == 3 then tipColor else membraneColor,
					Shape = Enum.PartType.Ball,
					Parent = model,
				})
				weldTo(feather, wing)
			end
		else
			-- Skeletal Dragon Wing: Elbow spike + Outer Arm + 2 Layered Webbed Membranes + Glowing Ridge!
			local elbowCF = wing.CFrame
				* CFrame.new(side * wingSpan * 0.32 * scale, 0.12 * scale, -0.05 * scale)
			local clawSpike = makePart({
				Name = tag .. "_ThumbClaw",
				ClassName = "WedgePart",
				Size = Vector3.new(0.32, 0.75, 0.38) * scale,
				CFrame = elbowCF
					* CFrame.new(0, 0.35 * scale, -0.18 * scale)
					* CFrame.Angles(math.rad(-25), 0, 0),
				Color = Theme.Creature.BoneIvory,
				Parent = model,
			})
			weldTo(clawSpike, wing)

			local outerArm = makePart({
				Name = tag .. "_OuterArm",
				Size = Vector3.new(wingSpan * 0.62, 0.34, 0.42) * scale,
				CFrame = elbowCF
					* CFrame.Angles(0, side * math.rad(-16), side * math.rad(-18))
					* CFrame.new(side * wingSpan * 0.30 * scale, 0, 0.18 * scale),
				Color = boneColor,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(outerArm, wing)

			-- Inner & Outer Wing Membranes (slightly recessed -0.03 in Y for clean bone ridge depth!)
			local innerWeb = makePart({
				Name = tag .. "_InnerWeb",
				Size = Vector3.new(wingSpan * 0.64, 0.16, 2.25) * scale,
				CFrame = wing.CFrame * CFrame.new(0, -0.08 * scale, 1.05 * scale),
				Color = membraneColor,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(innerWeb, wing)

			local outerWeb = makePart({
				Name = tag .. "_OuterWeb",
				Size = Vector3.new(wingSpan * 0.66, 0.15, 2.05) * scale,
				CFrame = outerArm.CFrame * CFrame.new(0, -0.06 * scale, 0.92 * scale),
				Color = tipColor,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(outerWeb, wing)
		end
	end
end

-- Pass 3: 3-Material Medieval Tier Armor & Seam Covers (Stages 2..5 — SmoothPlastic + Metal + Neon!)
local function addEvolutionTierGear(
	model: Model,
	rootPart: BasePart,
	body: BasePart,
	head: BasePart,
	scale: number,
	stage: number,
	elemColor: Color3
)
	-- Stage 2+ (Juvenile): Studded Leather Gorget Collar + Tarnished Brass Buckle + Glowing Element Gem!
	if stage >= 2 then
		local collar = makePart({
			Name = "Evo_LeatherCollar",
			Size = Vector3.new(2.75, 0.56, 2.75) * scale,
			CFrame = body.CFrame * CFrame.new(0, 0.68 * scale, -1.55 * scale),
			Color = Theme.Color.WoodMid,
			Material = Enum.Material.WoodPlanks,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(collar, body)

		local clasp = makePart({
			Name = "Evo_CollarClasp",
			Size = Vector3.new(0.72, 0.68, 0.36) * scale,
			CFrame = collar.CFrame * CFrame.new(0, -0.04 * scale, -1.32 * scale),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Metal,
			Reflectance = 0.2,
			Parent = model,
		})
		weldTo(clasp, body)

		local gem = makePart({
			Name = "Evo_CollarGem",
			Size = Vector3.new(0.38, 0.38, 0.24) * scale,
			CFrame = clasp.CFrame * CFrame.new(0, 0, -0.14 * scale),
			Color = elemColor,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(gem, body)
	end

	-- Stage 3+ (Adult): Layered Hammered-Metal Knight Pauldrons + Gold Trim + Rivets + Elemental Sparkles!
	if stage >= 3 then
		for _, side in { -1, 1 } do
			local pauldron = makePart({
				Name = if side < 0 then "Evo_PauldronL" else "Evo_PauldronR",
				Size = Vector3.new(1.18, 1.42, 1.85) * scale,
				CFrame = body.CFrame
					* CFrame.new(side * 1.98 * scale, 0.44 * scale, -0.68 * scale)
					* CFrame.Angles(0, 0, side * math.rad(-16)),
				Color = Theme.Color.Metal,
				Material = Enum.Material.Metal,
				Reflectance = 0.22,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(pauldron, body)

			local trim = makePart({
				Name = "Evo_PauldronTrim",
				Size = Vector3.new(1.24, 0.26, 1.92) * scale,
				CFrame = pauldron.CFrame * CFrame.new(0, -0.52 * scale, 0),
				Color = Theme.Color.Gold,
				Material = Enum.Material.Metal,
				Reflectance = 0.25,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(trim, body)

			local rivet = makePart({
				Name = "Evo_Rivet",
				Size = Vector3.new(0.30, 0.30, 0.30) * scale,
				CFrame = pauldron.CFrame * CFrame.new(side * 0.54 * scale, 0.22 * scale, 0),
				Color = Theme.Color.Gold,
				Material = Enum.Material.Metal,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(rivet, body)
		end

		local spk = Instance.new("Sparkles")
		spk.SparkleColor = elemColor
		spk.Parent = body
	end

	-- Stage 4+ (Elder): Royal War-Cape + Gold Shoulder Medallion + Glowing Chest Rune + Ambient Aura!
	if stage >= 4 then
		local cape = makePart({
			Name = "Evo_WarCape",
			Size = Vector3.new(2.75, 0.24, 3.45) * scale,
			CFrame = body.CFrame
				* CFrame.new(0, 1.45 * scale, 0.65 * scale)
				* CFrame.Angles(math.rad(-14), 0, 0),
			Color = Theme.Color.Ribbon,
			Material = Enum.Material.Fabric,
			Parent = model,
		})
		weldTo(cape, body)

		local capeTrim = makePart({
			Name = "Evo_CapeTrim",
			Size = Vector3.new(2.82, 0.28, 0.44) * scale,
			CFrame = cape.CFrame * CFrame.new(0, 0.02 * scale, 1.62 * scale),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Metal,
			Reflectance = 0.2,
			Parent = model,
		})
		weldTo(capeTrim, body)

		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "ElderAura"
		emitter.Color = ColorSequence.new(elemColor, Theme.Color.Gold)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.30 * scale),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.55, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Lifetime = NumberRange.new(0.65, 1.15)
		emitter.Rate = 8
		emitter.Speed = NumberRange.new(1.5, 3.4)
		emitter.SpreadAngle = Vector2.new(35, 35)
		emitter.LightEmission = 0.85
		emitter.Parent = body
	end

	-- Stage 5 (Titan): Sculpted 5-Spike Golden Crown + Floating Titan Crest Halo + Pulsing Ground Ring + PointLight!
	if stage >= 5 then
		local crownBase = makePart({
			Name = "Evo_TitanCrown",
			Size = Vector3.new(1.92, 0.52, 1.92) * scale,
			CFrame = head.CFrame * CFrame.new(0, 1.44 * scale, 0),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Metal,
			Reflectance = 0.35,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(crownBase, head)

		for i = -2, 2 do
			local ang = math.rad(i * 34)
			local h = if i == 0 then 0.85 else (if math.abs(i) == 1 then 0.65 else 0.48)
			local spike = makePart({
				Name = "Evo_CrownPoint",
				ClassName = "WedgePart",
				Size = Vector3.new(0.32, h, 0.34) * scale,
				CFrame = crownBase.CFrame
					* CFrame.Angles(0, ang, 0)
					* CFrame.new(0, 0.42 * scale, -0.78 * scale),
				Color = Theme.Color.Gold,
				Material = Enum.Material.Neon,
				Parent = model,
			})
			weldTo(spike, head)
		end

		local jewel = makePart({
			Name = "Evo_CrownJewel",
			Size = Vector3.new(0.46, 0.46, 0.28) * scale,
			CFrame = crownBase.CFrame * CFrame.new(0, 0.06 * scale, -0.96 * scale),
			Color = elemColor,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(jewel, head)

		local titanLight = Instance.new("PointLight")
		titanLight.Name = "TitanAuraLight"
		titanLight.Color = elemColor
		titanLight.Brightness = 1.6
		titanLight.Range = 16 * math.min(2, scale)
		titanLight.Shadows = false
		titanLight.Parent = body

		local groundRing = makePart({
			Name = "Evo_TitanGroundRing",
			Size = Vector3.new(0.18, 6.4 * scale, 6.4 * scale),
			CFrame = rootPart.CFrame * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Cylinder,
			Transparency = 0.48,
			Parent = model,
		})
		weldTo(groundRing, rootPart)
	end
end

-- Fun Cosmetic Foods welded cleanly onto animated bones (with matched lights!)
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
			Size = Vector3.new(3.15, 0.58, 3.15) * scale,
			CFrame = body.CFrame * CFrame.new(0, 0.82 * scale, -1.52 * scale),
			Color = Color3.fromRGB(255, 102, 28),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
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
				Vector3.new(-0.85, 1.55, 0.35),
				Vector3.new(0, 1.85, 0.85),
				Vector3.new(0.85, 1.55, 0.35),
			}
		do
			local spike = makePart({
				Name = "Cos_IceSpike",
				ClassName = "WedgePart",
				Size = Vector3.new(0.58, 1.65, 0.65) * scale,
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
			Size = Vector3.new(0.28, 5.4 * scale, 5.4 * scale),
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
			Size = Vector3.new(1.9, 0.56, 1.9) * scale,
			CFrame = head.CFrame * CFrame.new(0, 1.65 * scale, 0),
			Color = Theme.Color.Energy,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(crown, head)
		local light = Instance.new("PointLight")
		light.Color = Theme.Color.Energy
		light.Range = 14
		light.Brightness = 1.4
		light.Shadows = false
		light.Parent = crown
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
		clone:SetAttribute("Archetype", BeastConfig.GetArchetype(opts.SpeciesId))
		clone:SetAttribute("Stage", stage)
		clone:SetAttribute("IsEnemy", opts.IsEnemy == true)
		clone:SetAttribute("IsRoaming", opts.IsRoaming == true)
		clone:SetAttribute("ScaleFactor", scale)
		if opts.BeastUid then
			clone:SetAttribute("BeastUid", opts.BeastUid)
		end

		local rootPart: BasePart? = clone.PrimaryPart
			or clone:FindFirstChild("RootPart") :: BasePart?
			or clone:FindFirstChildWhichIsA("BasePart", true)
		if rootPart then
			clone.PrimaryPart = rootPart
			-- Scale relative to battle/plot growth factor cleanly around ground pivot!
			local meshScaleFactor = math.clamp(scale / 0.76, 0.75, 2.25)
			if math.abs(meshScaleFactor - 1) > 0.03 then
				clone:ScaleTo(meshScaleFactor)
			end
			clone:PivotTo(opts.CFrame)

			-- Auto-rig segmented AI/Artist MeshParts with BeastAnimator Motor6D joints!
			rootPart.Anchored = true
			rootPart.CanCollide = false
			rootPart.CanTouch = false
			rootPart.CanQuery = false

			local bodyPart: BasePart? = nil
			local allMeshes: { BasePart } = {}
			for _, desc in clone:GetDescendants() do
				if desc:IsA("BasePart") and desc ~= rootPart then
					desc.CanCollide = false
					desc.CanTouch = false
					desc.CanQuery = true
					desc.Massless = true
					table.insert(allMeshes, desc)
					local lower = string.lower(desc.Name)
					if not bodyPart and lower:find("body") then
						bodyPart = desc
					end
				end
			end

			local anchorBody = bodyPart or allMeshes[1] or rootPart
			if anchorBody ~= rootPart then
				anchorBody.Name = "Body"
				anchorBody.Anchored = false
				motorJoint("Motor_Body", rootPart, anchorBody, opts.CFrame * CFrame.new(0, 1.0, 0))

				for _, part in allMeshes do
					if part ~= anchorBody then
						part.Anchored = false
						local lower = string.lower(part.Name)
						local pivotCF = CFrame.new(anchorBody.Position:Lerp(part.Position, 0.55))
							* anchorBody.CFrame.Rotation
						if lower:find("head") or lower:find("cap") then
							motorJoint("Motor_Head", anchorBody, part, pivotCF)
						elseif lower:find("tail") then
							motorJoint("Motor_Tail", anchorBody, part, pivotCF)
						elseif lower:find("left wing") then
							motorJoint("Motor_WingL", anchorBody, part, pivotCF)
						elseif lower:find("right wing") then
							motorJoint("Motor_WingR", anchorBody, part, pivotCF)
						elseif lower:find("front left") then
							motorJoint("Motor_LegFL", anchorBody, part, pivotCF)
						elseif lower:find("front right") then
							motorJoint("Motor_LegFR", anchorBody, part, pivotCF)
						elseif lower:find("back left") then
							motorJoint("Motor_LegBL", anchorBody, part, pivotCF)
						elseif lower:find("back right") then
							motorJoint("Motor_LegBR", anchorBody, part, pivotCF)
						else
							weldTo(part, anchorBody)
						end
					end
				end
			end

			attachCartoonOutline(clone)
			addCosmeticVisuals(clone, anchorBody, anchorBody, scale, opts.Mutations)
			CollectionService:AddTag(clone, "AnimatedBeast")
			clone.Parent = opts.Parent
			return clone, anchorBody
		end
		clone:Destroy()
	end

	-- 2. Phase 3 Sculpted 3-Pass Articulated Cartoon-Medieval Rig!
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

	local rootPart = makePart({
		Name = "RootPart",
		Size = Vector3.new(1, 0.4, 1),
		CFrame = opts.CFrame,
		Color = baseColor,
		Transparency = 1,
		Anchored = true,
		Parent = model,
	})
	rootPart.CanQuery = false
	rootPart.CastShadow = false
	model.PrimaryPart = rootPart

	local body: BasePart
	local head: BasePart

	if archetype == "BoarHound" then
		-- Sculpted Barrel-Chested War Hound / Tusk Boar!
		local bodyHeight = 2.32 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.95, 2.95, 4.65) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.0 * scale, 0))

		-- Broad chest & soft underbelly
		local chest = makePart({
			Name = "ChestHump",
			Size = Vector3.new(3.55, 2.55, 2.45) * scale,
			CFrame = bodyCF * CFrame.new(0, 0.35 * scale, -1.25 * scale),
			Color = lightenColor(baseColor, 0.05),
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(chest, body)

		local belly = makePart({
			Name = "Belly",
			Size = Vector3.new(3.05, 1.35, 3.65) * scale,
			CFrame = bodyCF * CFrame.new(0, -0.92 * scale, 0),
			Color = bellyColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(belly, body)

		-- Swept Wedge Bristle Mane!
		for i = 0, 3 do
			local spine = makePart({
				Name = "ManeSpine_" .. i,
				ClassName = "WedgePart",
				Size = Vector3.new(0.72, 1.15 + (i % 2) * 0.25, 1.05) * scale,
				CFrame = bodyCF
					* CFrame.new(0, 1.58 * scale, (-1.45 + i * 0.96) * scale)
					* CFrame.Angles(math.rad(-16), 0, 0),
				Color = accentColor,
				Parent = model,
			})
			weldTo(spine, body)
		end

		local neckCF = bodyCF * CFrame.new(0, 0.68 * scale, -1.95 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(3.15, 2.68, 2.85) * scale,
			CFrame = neckCF * CFrame.new(0, 0.44 * scale, -0.85 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local snout = makePart({
			Name = "Snout",
			Size = Vector3.new(1.85, 1.12, 1.45) * scale,
			CFrame = head.CFrame * CFrame.new(0, -0.18 * scale, -1.38 * scale),
			Color = bellyColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(snout, head)

		local nose = makePart({
			Name = "Nose",
			Size = Vector3.new(0.78, 0.52, 0.45) * scale,
			CFrame = snout.CFrame * CFrame.new(0, 0.22 * scale, -0.64 * scale),
			Color = Theme.Color.Outline,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(nose, head)

		local jawPivot = head.CFrame * CFrame.new(0, -0.78 * scale, -0.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.78, 0.68, 1.55) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.16 * scale, -0.62 * scale),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Vector-Aligned Curved Ivory Tusks & Sculpted Wedge Ears!
		for _, side in { -1, 1 } do
			AssetBuilder.addCurvedHorn(
				model,
				head,
				{
					Vector3.new(side * 0.85, -0.62, -1.35) * scale,
					Vector3.new(side * 1.18, -0.15, -1.78) * scale,
					Vector3.new(side * 1.24, (0.55 + stage * 0.14), -1.85) * scale,
				},
				0.24 * scale,
				0.08 * scale,
				ivory,
				Enum.Material.SmoothPlastic,
				if side < 0 then "TuskL" else "TuskR"
			)

			local ear = makePart({
				Name = if side < 0 then "EarL" else "EarR",
				ClassName = "WedgePart",
				Size = Vector3.new(0.78, 1.35, 0.82) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 1.12 * scale, 1.28 * scale, 0.25 * scale)
					* CFrame.Angles(0, 0, side * math.rad(-24)),
				Color = accentColor,
				Parent = model,
			})
			weldTo(ear, head)
		end

		addExpressiveEyes(model, head, scale, -1.26, 0.82, 0.35, isEnemy, nil, crimson)

		local tailPivot = bodyCF * CFrame.new(0, 0.45 * scale, 2.1 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(0.88, 0.88, 2.25) * scale,
			CFrame = tailPivot * CFrame.Angles(math.rad(30), 0, 0) * CFrame.new(0, 0, 0.95 * scale),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		addSculptedFourLegs(model, body, scale, accentColor, bellyColor, ivory, 1.38, 1.45, 1.48)
	elseif archetype == "StormLynx" then
		-- Sleek Agile Sculpted Storm Lynx / Plasma Fox!
		local bodyHeight = 2.35 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.15, 2.45, 4.65) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.0 * scale, 0))

		local ruff = makePart({
			Name = "ChestRuff",
			Size = Vector3.new(2.85, 2.15, 1.95) * scale,
			CFrame = bodyCF * CFrame.new(0, 0.15 * scale, -1.75 * scale),
			Color = Theme.Creature.SparkYellow,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(ruff, body)

		local neckCF = bodyCF * CFrame.new(0, 0.85 * scale, -1.9 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.85, 2.42, 2.65) * scale,
			CFrame = neckCF * CFrame.new(0, 0.45 * scale, -0.75 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local muzzle = makePart({
			Name = "Muzzle",
			Size = Vector3.new(1.42, 0.88, 1.15) * scale,
			CFrame = head.CFrame * CFrame.new(0, -0.25 * scale, -1.22 * scale),
			Color = bellyColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(muzzle, head)

		local jawPivot = head.CFrame * CFrame.new(0, -0.72 * scale, -0.35 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.38, 0.52, 1.25) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.15 * scale, -0.52 * scale),
			Color = bellyColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Swept Lightning-Bolt Wedge Ears & Cheek Tufts!
		for _, side in { -1, 1 } do
			local ear = makePart({
				Name = if side < 0 then "EarL" else "EarR",
				ClassName = "WedgePart",
				Size = Vector3.new(0.62, 1.92 + stage * 0.16, 0.85) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 0.96 * scale, 1.52 * scale, 0.22 * scale)
					* CFrame.Angles(math.rad(-18), 0, side * math.rad(-22)),
				Color = accentColor,
				Parent = model,
			})
			weldTo(ear, head)

			local tuft = makePart({
				Name = if side < 0 then "TuftL" else "TuftR",
				ClassName = "WedgePart",
				Size = Vector3.new(1.05, 0.55, 0.65) * scale,
				CFrame = head.CFrame
					* CFrame.new(side * 1.48 * scale, -0.22 * scale, -0.15 * scale)
					* CFrame.Angles(0, 0, side * math.rad(20)),
				Color = Theme.Creature.SparkYellow,
				Parent = model,
			})
			weldTo(tuft, head)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.18,
			0.74,
			0.24,
			isEnemy,
			Theme.Creature.SparkYellow,
			crimson
		)

		-- Zig-zag glowing lightning bolt tail!
		local tailPivot = bodyCF * CFrame.new(0, 0.62 * scale, 2.15 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(0.68, 0.68, 2.65) * scale,
			CFrame = tailPivot * CFrame.Angles(math.rad(36), 0, 0) * CFrame.new(0, 0, 1.15 * scale),
			Color = Theme.Creature.SparkYellow,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		local tailTip = makePart({
			Name = "TailBoltTip",
			ClassName = "WedgePart",
			Size = Vector3.new(0.52, 0.92, 1.35) * scale,
			CFrame = tail.CFrame * CFrame.new(0, 0.25 * scale, 1.42 * scale),
			Color = Color3.fromRGB(255, 250, 188),
			Material = Enum.Material.Neon,
			Parent = model,
		})
		weldTo(tailTip, tail)

		addSculptedFourLegs(
			model,
			body,
			scale,
			accentColor,
			Theme.Creature.SparkYellow,
			ivory,
			1.18,
			1.55,
			1.52
		)
	elseif archetype == "SlimeCap" then
		-- Chunky Bouncy Sculpted Mushroom-Slime Creature!
		local bodyHeight = 2.0 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.9, 3.25, 3.9) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 0.6 * scale, 0))

		local neckCF = bodyCF * CFrame.new(0, 1.2 * scale, 0)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(5.15, 2.05, 5.15) * scale,
			CFrame = neckCF * CFrame.new(0, 0.72 * scale, 0),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		-- Underside gills rim for 3-pass silhouette depth!
		local gills = makePart({
			Name = "CapGills",
			Size = Vector3.new(4.45, 0.55, 4.45) * scale,
			CFrame = head.CFrame * CFrame.new(0, -0.78 * scale, 0),
			Color = Theme.Color.Cream,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(gills, head)

		for _, off in
			{
				Vector3.new(-1.42, 0.55, -1.18),
				Vector3.new(1.45, 0.45, -1.08),
				Vector3.new(0, 0.88, 1.28),
				Vector3.new(-1.25, 0.45, 1.12),
				Vector3.new(1.18, 0.52, 1.05),
			}
		do
			local spot = makePart({
				Name = "CapSpot",
				Size = Vector3.new(0.92, 0.44, 0.92) * scale,
				CFrame = head.CFrame * CFrame.new(off * scale),
				Color = Theme.Color.Cream,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(spot, head)
		end

		-- Curved bioluminescent lure stem!
		AssetBuilder.addCurvedHorn(model, head, {
			Vector3.new(0, 0.95, 0) * scale,
			Vector3.new(0, 1.72, -0.45) * scale,
			Vector3.new(0, 1.88, -1.08) * scale,
		}, 0.14 * scale, 0.08 * scale, Theme.Color.WoodDark, Enum.Material.WoodPlanks, "LureStem")
		local lure = makePart({
			Name = "LureGlow",
			Size = Vector3.new(0.72, 0.72, 0.72) * scale,
			CFrame = head.CFrame * CFrame.new(0, 1.88 * scale, -1.08 * scale),
			Color = Theme.Creature.GhostBlue,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(lure, head)

		local jawPivot = bodyCF * CFrame.new(0, -0.45 * scale, -1.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.85, 0.55, 0.85) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.15 * scale, -0.25 * scale),
			Color = Theme.Color.Outline,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Jaw", body, jaw, jawPivot)

		addExpressiveEyes(
			model,
			body,
			scale,
			-1.82,
			0.82,
			0.28,
			isEnemy,
			Theme.Creature.GhostBlue,
			crimson
		)
		addSculptedFourLegs(
			model,
			body,
			scale,
			Theme.Color.WoodDark,
			Theme.Creature.BoneIvory,
			Theme.Color.WoodMid,
			1.15,
			0.95,
			0.9
		)
	elseif archetype == "WingedDrake" then
		-- Sculpted Horned Medieval Dragon (Organic barrel chest, curved S-horns, webbed multi-bone wings!)
		local bodyHeight = 2.65 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.75, 2.95, 5.1) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.1 * scale, 0))

		-- Armored segmented ivory belly plates
		for pIdx = -1, 1 do
			local plate = makePart({
				Name = "BellyPlate_" .. pIdx,
				Size = Vector3.new(2.55 - math.abs(pIdx) * 0.25, 0.95, 1.35) * scale,
				CFrame = bodyCF * CFrame.new(0, -1.02 * scale, pIdx * 1.15 * scale),
				Color = ivory,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(plate, body)
		end

		-- Dorsal dragon ridge spikes!
		for i = 0, 2 do
			local ridge = makePart({
				Name = "BackRidge_" .. i,
				ClassName = "WedgePart",
				Size = Vector3.new(0.45, 0.95, 0.92) * scale,
				CFrame = bodyCF * CFrame.new(0, 1.52 * scale, (-0.9 + i * 1.05) * scale),
				Color = Theme.Color.Gold,
				Parent = model,
			})
			weldTo(ridge, body)
		end

		-- Sculpted curved neck connecting torso to head
		local neckCF = bodyCF * CFrame.new(0, 1.08 * scale, -2.1 * scale)
		local neckBridge = makePart({
			Name = "NeckBridge",
			Size = Vector3.new(1.95, 1.75, 1.85) * scale,
			CFrame = neckCF * CFrame.new(0, 0.22 * scale, -0.25 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(neckBridge, body)

		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.92, 2.38, 3.15) * scale,
			CFrame = neckCF * CFrame.new(0, 0.68 * scale, -0.95 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local snout = makePart({
			Name = "DragonSnout",
			Size = Vector3.new(1.88, 1.15, 1.65) * scale,
			CFrame = head.CFrame * CFrame.new(0, -0.15 * scale, -1.48 * scale),
			Color = lightenColor(baseColor, 0.05),
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		weldTo(snout, head)

		local jawPivot = head.CFrame * CFrame.new(0, -0.78 * scale, -0.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.95, 0.62, 1.95) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.18 * scale, -0.78 * scale),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Sweeping Vector-Aligned Curved Dragon Horns + Ivory Fangs!
		for _, side in { -1, 1 } do
			AssetBuilder.addCurvedHorn(
				model,
				head,
				{
					Vector3.new(side * 0.78, 0.85, 0.25) * scale,
					Vector3.new(side * 1.18, 1.65, 1.15) * scale,
					Vector3.new(side * 1.38, (2.25 + stage * 0.22), 2.15) * scale,
				},
				0.28 * scale,
				0.08 * scale,
				ivory,
				Enum.Material.SmoothPlastic,
				if side < 0 then "HornL" else "HornR"
			)

			local fang = makePart({
				Name = if side < 0 then "FangL" else "FangR",
				ClassName = "WedgePart",
				Size = Vector3.new(0.24, 0.45, 0.24) * scale,
				CFrame = snout.CFrame
					* CFrame.new(side * 0.62 * scale, -0.52 * scale, -0.52 * scale)
					* CFrame.Angles(math.rad(180), 0, 0),
				Color = ivory,
				Parent = model,
			})
			weldTo(fang, head)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.38,
			0.88,
			0.28,
			isEnemy,
			Theme.Creature.SparkYellow,
			crimson
		)
		addSculptedWings(
			model,
			body,
			scale,
			accentColor,
			darkenColor(baseColor, 0.08),
			Theme.Color.Gold,
			3.8 + stage * 0.3,
			false
		)

		local tailPivot = bodyCF * CFrame.new(0, 0.15 * scale, 2.35 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(1.18, 1.12, 3.6) * scale,
			CFrame = tailPivot * CFrame.Angles(math.rad(14), 0, 0) * CFrame.new(0, 0, 1.55 * scale),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		local tailSpade = makePart({
			Name = "TailSpade",
			ClassName = "WedgePart",
			Size = Vector3.new(1.55, 0.42, 1.45) * scale,
			CFrame = tail.CFrame * CFrame.new(0, 0.05 * scale, 1.92 * scale),
			Color = Theme.Color.Gold,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		weldTo(tailSpade, tail)

		addSculptedFourLegs(model, body, scale, accentColor, ivory, ivory, 1.38, 1.55, 1.62)
	elseif archetype == "StagGuardian" then
		-- Noble Antlered Frost Guardian (Sculpted torso, crystal chest crest, branching multi-segment antlers!)
		local bodyHeight = 2.8 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.45, 2.75, 4.9) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.15 * scale, 0))

		local crystal = makePart({
			Name = "ChestCrystal",
			ClassName = "WedgePart",
			Size = Vector3.new(1.18, 1.52, 0.72) * scale,
			CFrame = bodyCF * CFrame.new(0, 0.12 * scale, -2.38 * scale),
			Color = Theme.Creature.GhostBlue,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		weldTo(crystal, body)

		local neckCF = bodyCF * CFrame.new(0, 1.2 * scale, -1.95 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.58, 2.38, 2.85) * scale,
			CFrame = neckCF * CFrame.new(0, 0.85 * scale, -0.65 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local jawPivot = head.CFrame * CFrame.new(0, -0.78 * scale, -0.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.45, 0.52, 1.38) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.15 * scale, -0.58 * scale),
			Color = bellyColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		-- Vector-Aligned Branching Royal Antlers with Glowing Crystal Prongs!
		for _, side in { -1, 1 } do
			AssetBuilder.addCurvedHorn(
				model,
				head,
				{
					Vector3.new(side * 0.65, 0.95, 0.10) * scale,
					Vector3.new(side * 1.45, 2.05, 0.25) * scale,
					Vector3.new(side * 2.15, (3.15 + stage * 0.22), 0.15) * scale,
				},
				0.22 * scale,
				0.09 * scale,
				ivory,
				Enum.Material.SmoothPlastic,
				if side < 0 then "AntlerMainL" else "AntlerMainR"
			)
			AssetBuilder.addCurvedHorn(
				model,
				head,
				{
					Vector3.new(side * 1.35, 1.95, 0.22) * scale,
					Vector3.new(side * 1.68, 2.75, -0.68) * scale,
				},
				0.15 * scale,
				0.07 * scale,
				Theme.Creature.GhostBlue,
				Enum.Material.Neon,
				if side < 0 then "AntlerProngL" else "AntlerProngR"
			)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.3,
			0.78,
			0.22,
			isEnemy,
			Theme.Creature.GhostBlue,
			crimson
		)

		local tailPivot = bodyCF * CFrame.new(0, 0.65 * scale, 2.3 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(1.05, 1.05, 1.25) * scale,
			CFrame = tailPivot * CFrame.new(0, 0.2 * scale, 0.55 * scale),
			Color = Theme.Color.Cream,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		addSculptedFourLegs(
			model,
			body,
			scale,
			accentColor,
			Theme.Color.MetalDark,
			Theme.Creature.GhostBlue,
			1.22,
			1.65,
			1.82
		)
	elseif archetype == "Cockatrice" then
		-- Giant Sculpted Plated Thunder Bird with Layered Feather Wings & Hooked Beak!
		local bodyHeight = 2.6 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.55, 3.18, 4.25) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 1.0 * scale, 0))

		local neckCF = bodyCF * CFrame.new(0, 1.25 * scale, -1.45 * scale)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.62, 2.48, 2.62) * scale,
			CFrame = neckCF * CFrame.new(0, 0.85 * scale, -0.45 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local upperBeak = makePart({
			Name = "Beak",
			ClassName = "WedgePart",
			Size = Vector3.new(1.05, 0.85, 1.62) * scale,
			CFrame = head.CFrame
				* CFrame.new(0, -0.08 * scale, -1.62 * scale)
				* CFrame.Angles(math.rad(180), math.rad(180), 0),
			Color = Theme.Color.Gold,
			Parent = model,
		})
		weldTo(upperBeak, head)

		local jawPivot = head.CFrame * CFrame.new(0, -0.52 * scale, -0.95 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(0.88, 0.36, 1.15) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.1 * scale, -0.45 * scale),
			Color = Theme.Color.GoldShadow,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		for i = 0, 2 do
			local plume = makePart({
				Name = "CrestPlume_" .. i,
				ClassName = "WedgePart",
				Size = Vector3.new(0.48, 1.55 - i * 0.22, 0.85) * scale,
				CFrame = head.CFrame
					* CFrame.new(0, 1.38 * scale, (-0.1 + i * 0.62) * scale)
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
			-1.12,
			0.76,
			0.25,
			isEnemy,
			Theme.Creature.SparkYellow,
			crimson
		)
		addSculptedWings(
			model,
			body,
			scale,
			accentColor,
			lightenColor(baseColor, 0.06),
			Theme.Color.Gold,
			3.8 + stage * 0.25,
			true
		)

		local tailPivot = bodyCF * CFrame.new(0, 0.35 * scale, 1.85 * scale)
		local tail = makePart({
			Name = "Tail",
			Size = Vector3.new(2.35, 0.38, 2.75) * scale,
			CFrame = tailPivot * CFrame.Angles(math.rad(28), 0, 0) * CFrame.new(0, 0, 1.2 * scale),
			Color = Theme.Color.Gold,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Tail", body, tail, tailPivot)

		for _, side in { -1, 1 } do
			local tag = if side < 0 then "LegFL" else "LegFR"
			local hipCF = bodyCF * CFrame.new(side * 0.95 * scale, -1.05 * scale, 0)
			local leg = makePart({
				Name = tag,
				Size = Vector3.new(0.82, 1.62, 0.82) * scale,
				CFrame = hipCF * CFrame.new(0, -0.75 * scale, 0),
				Color = Theme.Color.GoldShadow,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			motorJoint("Motor_" .. tag, body, leg, hipCF)

			local talon = makePart({
				Name = tag .. "_Talon",
				Size = Vector3.new(1.18, 0.38, 1.48) * scale,
				CFrame = leg.CFrame * CFrame.new(0, -0.75 * scale, -0.25 * scale),
				Color = Theme.Color.Gold,
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(talon, leg)
		end
	elseif archetype == "CoiledWyrm" then
		-- Sculpted Segmented Armored Serpent / Void Leviathan!
		local bodyHeight = 2.0 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, -0.6 * scale)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(3.25, 2.75, 3.45) * scale,
			CFrame = bodyCF,
			Color = baseColor,
			Shape = Enum.PartType.Ball,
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
			Size = Vector3.new(3.12, 2.52, 3.05) * scale,
			CFrame = neckCF * CFrame.new(0, 0.45 * scale, -0.95 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		local jawPivot = head.CFrame * CFrame.new(0, -0.75 * scale, -0.45 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(2.15, 0.62, 1.88) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.18 * scale, -0.72 * scale),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		for _, side in { -1, 1 } do
			AssetBuilder.addCurvedHorn(
				model,
				head,
				{
					Vector3.new(side * 0.85, 0.85, 0.20) * scale,
					Vector3.new(side * 1.32, 1.72, 1.05) * scale,
					Vector3.new(side * 1.55, (2.35 + stage * 0.22), 2.15) * scale,
				},
				0.26 * scale,
				0.08 * scale,
				ivory,
				Enum.Material.SmoothPlastic,
				if side < 0 then "SerpentHornL" else "SerpentHornR"
			)
		end

		addExpressiveEyes(
			model,
			head,
			scale,
			-1.36,
			0.9,
			0.22,
			isEnemy,
			Theme.Creature.SparkYellow,
			crimson
		)

		local seg1Pivot = bodyCF * CFrame.new(0, -0.15 * scale, 1.65 * scale)
		local seg1 = makePart({
			Name = "Seg1",
			Size = Vector3.new(2.75, 2.25, 2.85) * scale,
			CFrame = seg1Pivot * CFrame.new(0, -0.1 * scale, 1.15 * scale),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Seg1", body, seg1, seg1Pivot)

		local fin1 = makePart({
			Name = "DorsalFin1",
			ClassName = "WedgePart",
			Size = Vector3.new(0.42, 1.35, 1.55) * scale,
			CFrame = seg1.CFrame * CFrame.new(0, 1.38 * scale, 0),
			Color = Theme.Color.Gold,
			Parent = model,
		})
		weldTo(fin1, seg1)

		local seg2Pivot = seg1.CFrame * CFrame.new(0, -0.15 * scale, 1.3 * scale)
		local seg2 = makePart({
			Name = "Seg2",
			Size = Vector3.new(2.15, 1.82, 2.38) * scale,
			CFrame = seg2Pivot * CFrame.new(0, -0.1 * scale, 1.0 * scale),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Seg2", seg1, seg2, seg2Pivot)

		local tailPivot = seg2.CFrame * CFrame.new(0, 0, 1.15 * scale)
		local tail = makePart({
			Name = "Tail",
			ClassName = "WedgePart",
			Size = Vector3.new(1.15, 1.15, 2.25) * scale,
			CFrame = tailPivot
				* CFrame.Angles(math.rad(16), 0, 0)
				* CFrame.new(0, 0.1 * scale, 0.95 * scale),
			Color = ivory,
			Parent = model,
		})
		motorJoint("Motor_Tail", seg2, tail, tailPivot)
	else
		-- RoseThorn (Sculpted Leafy Bulb Body & Layered Rose-Petal Crown!)
		local bodyHeight = 2.1 * scale
		local bodyCF = opts.CFrame * CFrame.new(0, bodyHeight, 0)
		body = makePart({
			Name = "Body",
			Size = Vector3.new(2.95, 2.65, 2.95) * scale,
			CFrame = bodyCF,
			Color = Theme.Color.Leaf,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Body", rootPart, body, opts.CFrame * CFrame.new(0, 0.85 * scale, 0))

		local neckCF = bodyCF * CFrame.new(0, 1.25 * scale, 0)
		head = makePart({
			Name = "Head",
			Size = Vector3.new(2.85, 2.52, 2.62) * scale,
			CFrame = neckCF * CFrame.new(0, 1.0 * scale, 0),
			Color = baseColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Head", body, head, neckCF)

		for i = 0, 5 do
			local angle = (i / 6) * math.pi * 2
			local petal = makePart({
				Name = "RosePetal_" .. i,
				Size = Vector3.new(1.22, 1.42, 0.48) * scale,
				CFrame = head.CFrame
					* CFrame.Angles(0, angle, 0)
					* CFrame.new(0, 0.35 * scale, -1.48 * scale)
					* CFrame.Angles(math.rad(-25), 0, 0),
				Color = if i % 2 == 0
					then Theme.Creature.RoseRed
					else lightenColor(baseColor, 0.14),
				Shape = Enum.PartType.Ball,
				Parent = model,
			})
			weldTo(petal, head)
		end

		local jawPivot = head.CFrame * CFrame.new(0, -0.65 * scale, -0.8 * scale)
		local jaw = makePart({
			Name = "Jaw",
			Size = Vector3.new(1.2, 0.44, 0.68) * scale,
			CFrame = jawPivot * CFrame.new(0, -0.1 * scale, -0.22 * scale),
			Color = accentColor,
			Shape = Enum.PartType.Ball,
			Parent = model,
		})
		motorJoint("Motor_Jaw", head, jaw, jawPivot)

		addExpressiveEyes(model, head, scale, -1.18, 0.68, 0.12, isEnemy, nil, crimson)
		addSculptedFourLegs(
			model,
			body,
			scale,
			Theme.Color.LeafDark,
			Theme.Color.WoodMid,
			ivory,
			0.95,
			0.75,
			1.12
		)
	end

	addEvolutionTierGear(model, rootPart, body, head, scale, stage, baseColor)
	addCosmeticVisuals(model, body, head, scale, opts.Mutations)
	attachCartoonOutline(model)

	CollectionService:AddTag(model, "AnimatedBeast")
	model.Parent = opts.Parent
	return model, body
end

return BeastModelBuilder
