--!strict
-- Phase 3 Modular 3-Pass Cartoon Medieval World Architecture Kit (Track A Rojo Factory)
-- Follows roblox-asset-vfx-craft-v2:
--   • 3-Pass Geometry (Primary massing -> Silhouette breaks -> Micro-detail seam covers)
--   • 60-30-10 Medieval Palette (Cobblestone/Slate 60%, WoodPlanks 30%, Metal/Neon 10%)
--   • 3-Material Minimum on every hero prop & strict 0.03-stud seam offsets (Zero Z-fighting!)
--   • Decorative physics hygiene (CanCollide/CanTouch/CanQuery = false on details & trim)

local AssetBuilder = require("./AssetBuilder")

local MedievalWorldKit = {}

-- 60-30-10 Cartoon Medieval Architectural Palette
local PALETTE = {
	StoneBase = Color3.fromRGB(122, 118, 112),
	StoneDark = Color3.fromRGB(86, 84, 82),
	StoneWarm = Color3.fromRGB(168, 158, 142),
	WoodDark = Color3.fromRGB(92, 60, 40),
	WoodMid = Color3.fromRGB(134, 88, 54),
	IronDark = Color3.fromRGB(64, 68, 78),
	BrassGold = Color3.fromRGB(204, 162, 74),
	AmberGlow = Color3.fromRGB(255, 206, 112),
	EmberGlow = Color3.fromRGB(255, 96, 38),
	ArcaneGlow = Color3.fromRGB(174, 86, 255),
	Basalt = Color3.fromRGB(48, 44, 52),
	Crimson = Color3.fromRGB(186, 48, 48),
}

-- 1. 3-Pass Wrought-Iron & Oak Lantern Post (R15 Scale: 11.5 studs tall — shines beautifully at Night!)
function MedievalWorldKit.CreateLanternPost(rootCF: CFrame, parent: Instance): Model
	local model, root, f = AssetBuilder.createModel("MedievalLanternPost", rootCF, true)

	-- Pass 1: Stepped Stone Plinth + Tapered Oak Post
	AssetBuilder.addPart(f.Structure, root, {
		Name = "StonePlinth",
		Size = Vector3.new(2.2, 1.4, 2.2),
		Offset = CFrame.new(0, 0.7, 0),
		Color = PALETTE.StoneBase,
		Material = Enum.Material.Cobblestone,
	}, true)
	AssetBuilder.addPart(f.Trim, root, {
		Name = "PlinthCap",
		Size = Vector3.new(1.75, 0.45, 1.75),
		Offset = CFrame.new(0, 1.62, 0),
		Color = PALETTE.StoneWarm,
		Material = Enum.Material.Slate,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Structure, root, {
		Name = "OakPost",
		Size = Vector3.new(0.95, 9.2, 0.95),
		Offset = CFrame.new(0, 6.2, 0),
		Color = PALETTE.WoodDark,
		Material = Enum.Material.WoodPlanks,
	}, true)

	-- Pass 2: Iron Collar Bands + Crossbar + Vector-Aligned Diagonal Brace!
	for _, y in { 2.4, 9.6 } do
		AssetBuilder.addPart(f.Trim, root, {
			Name = "IronCollar",
			Size = Vector3.new(1.06, 0.36, 1.06),
			Offset = CFrame.new(0, y, 0),
			Color = PALETTE.IronDark,
			Material = Enum.Material.Metal,
			Reflectance = 0.2,
			Decorative = true,
		}, true)
	end
	AssetBuilder.addPart(f.Trim, root, {
		Name = "PostFinial",
		Size = Vector3.new(1.15, 0.55, 1.15),
		Offset = CFrame.new(0, 11.05, 0),
		Color = PALETTE.BrassGold,
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Ball,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Trim, root, {
		Name = "LanternArm",
		Size = Vector3.new(0.38, 0.38, 3.2),
		Offset = CFrame.new(0, 10.2, -1.5),
		Color = PALETTE.IronDark,
		Material = Enum.Material.Metal,
		Decorative = true,
	}, true)
	AssetBuilder.addStrut(
		f.Trim,
		root,
		Vector3.new(0, 8.4, -0.45),
		Vector3.new(0, 10.1, -2.2),
		0.22,
		PALETTE.IronDark,
		Enum.Material.Metal,
		true,
		true,
		"IronBrace"
	)

	-- Pass 3: Hanging Metal Lantern Cage + Glowing Amber Core (auto-lit by WorldVFX!)
	AssetBuilder.addPart(f.Details, root, {
		Name = "LanternChain",
		Size = Vector3.new(0.16, 0.75, 0.16),
		Offset = CFrame.new(0, 9.7, -2.75),
		Color = PALETTE.IronDark,
		Material = Enum.Material.Metal,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Details, root, {
		Name = "LanternCap",
		Size = Vector3.new(1.35, 0.35, 1.35),
		Offset = CFrame.new(0, 9.2, -2.75),
		Color = PALETTE.IronDark,
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Ball,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Lighting, root, {
		Name = "LanternGlow",
		Size = Vector3.new(0.88, 1.15, 0.88),
		Offset = CFrame.new(0, 8.5, -2.75),
		Color = PALETTE.AmberGlow,
		Material = Enum.Material.Neon,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Details, root, {
		Name = "LanternBase",
		Size = Vector3.new(1.1, 0.25, 1.1),
		Offset = CFrame.new(0, 7.82, -2.75),
		Color = PALETTE.IronDark,
		Material = Enum.Material.Metal,
		Decorative = true,
	}, true)

	model.Parent = parent
	return model
end

-- 2. 3-Pass Medieval Supply Crate & Iron-Banded Barrel Cluster (R15 Prop Scale: 2.8-3.2 studs)
function MedievalWorldKit.CreateCrateBarrelCluster(rootCF: CFrame, parent: Instance): Model
	local model, root, f = AssetBuilder.createModel("SupplyCrateCluster", rootCF, true)

	-- Framed Supply Crate (recessed inner wood core + 4-rail trim frame on front & sides!)
	local crateH = 3.0
	AssetBuilder.addPart(f.Structure, root, {
		Name = "CrateCore",
		Size = Vector3.new(2.9, crateH, 2.9),
		Offset = CFrame.new(-1.2, crateH * 0.5, 0),
		Color = PALETTE.WoodMid,
		Material = Enum.Material.WoodPlanks,
	}, true)
	for _, ang in { 0, 90, 180, 270 } do
		AssetBuilder.addFramedPanel(
			f.Trim,
			root,
			CFrame.new(-1.2, crateH * 0.5, 0)
				* CFrame.Angles(0, math.rad(ang), 0)
				* CFrame.new(0, 0, -1.48),
			2.98,
			crateH,
			0.32,
			0.14,
			PALETTE.WoodDark,
			Enum.Material.WoodPlanks,
			true
		)
	end
	-- Iron corner rivets on crate top
	AssetBuilder.addPart(f.Details, root, {
		Name = "CrateLidBand",
		Size = Vector3.new(3.04, 0.16, 0.34),
		Offset = CFrame.new(-1.2, crateH + 0.04, 0),
		Color = PALETTE.IronDark,
		Material = Enum.Material.Metal,
		Decorative = true,
	}, true)

	-- Iron-Banded Oak Barrel beside the crate!
	AssetBuilder.addPart(f.Structure, root, {
		Name = "OakBarrel",
		Size = Vector3.new(3.3, 2.4, 2.4),
		Offset = CFrame.new(1.75, 1.65, 0.45) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.WoodDark,
		Material = Enum.Material.WoodPlanks,
		Shape = Enum.PartType.Cylinder,
	}, true)
	for _, yOff in { 0.85, 2.45 } do
		AssetBuilder.addPart(f.Trim, root, {
			Name = "BarrelHoop",
			Size = Vector3.new(0.28, 2.48, 2.48),
			Offset = CFrame.new(1.75, yOff, 0.45) * CFrame.Angles(0, 0, math.rad(90)),
			Color = PALETTE.IronDark,
			Material = Enum.Material.Metal,
			Reflectance = 0.25,
			Shape = Enum.PartType.Cylinder,
			Decorative = true,
		}, true)
	end

	-- Glowing Elixir Potion Bottle sitting atop the barrel!
	AssetBuilder.addPart(f.Details, root, {
		Name = "PotionFlask",
		Size = Vector3.new(0.65, 0.85, 0.65),
		Offset = CFrame.new(1.75, 3.72, 0.45),
		Color = Color3.fromRGB(82, 218, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.2,
		Shape = Enum.PartType.Ball,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Details, root, {
		Name = "PotionCork",
		Size = Vector3.new(0.28, 0.28, 0.28),
		Offset = CFrame.new(1.75, 4.2, 0.45),
		Color = PALETTE.WoodMid,
		Material = Enum.Material.Wood,
		Decorative = true,
	}, true)

	model.Parent = parent
	return model
end

-- 3. 3-Pass Arcane Rune Obelisk (For Event Beast Shrine & Raid Keep!)
function MedievalWorldKit.CreateArcaneObelisk(
	rootCF: CFrame,
	glowColor: Color3,
	isRaid: boolean,
	parent: Instance
): Model
	local model, root, f = AssetBuilder.createModel("ArcaneObelisk", rootCF, true)
	local stoneCol = if isRaid then PALETTE.Basalt else PALETTE.StoneDark
	local h = if isRaid then 18.0 else 11.5

	-- Pass 1: Stepped Stone Pedestal + Tapered Obelisk Shaft
	AssetBuilder.addPart(f.Structure, root, {
		Name = "ObeliskBase",
		Size = Vector3.new(4.2, 1.6, 4.2),
		Offset = CFrame.new(0, 0.8, 0),
		Color = stoneCol,
		Material = Enum.Material.Slate,
	}, true)
	AssetBuilder.addPart(f.Structure, root, {
		Name = "ObeliskShaft",
		Size = Vector3.new(2.5, h, 2.5),
		Offset = CFrame.new(0, 1.6 + h * 0.5, 0),
		Color = stoneCol,
		Material = Enum.Material.Cobblestone,
	}, true)

	-- Pass 2: Beveled Pyramid Cap + Tarnished Brass Rune Rings (+0.08 protrusion, zero Z-fighting!)
	AssetBuilder.addPart(f.Trim, root, {
		Name = "ObeliskCap",
		Size = Vector3.new(2.8, 1.8, 2.8),
		Offset = CFrame.new(0, 1.6 + h + 0.7, 0),
		Color = PALETTE.IronDark,
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Ball,
		Decorative = true,
	}, true)
	for _, frac in { 0.28, 0.68 } do
		AssetBuilder.addPart(f.Trim, root, {
			Name = "RuneRing",
			Size = Vector3.new(2.74, 0.42, 2.74),
			Offset = CFrame.new(0, 1.6 + h * frac, 0),
			Color = PALETTE.BrassGold,
			Material = Enum.Material.Metal,
			Reflectance = 0.25,
			Decorative = true,
		}, true)
	end

	-- Pass 3: Recessed Glowing Rune Strips + Floating Crystal / Flame Crown!
	for _, ang in { 0, 90, 180, 270 } do
		AssetBuilder.addPart(f.Details, root, {
			Name = "RuneInlay",
			Size = Vector3.new(0.42, h * 0.52, 0.14),
			Offset = CFrame.new(0, 1.6 + h * 0.5, 0)
				* CFrame.Angles(0, math.rad(ang), 0)
				* CFrame.new(0, 0, -1.28),
			Color = glowColor,
			Material = Enum.Material.Neon,
			Decorative = true,
		}, true)
	end
	AssetBuilder.addPart(f.Lighting, root, {
		Name = if isRaid then "RaidFlame" else "ShrineCrystal",
		Size = Vector3.new(1.85, 2.55, 1.85),
		Offset = CFrame.new(0, 1.6 + h + 2.6, 0) * CFrame.Angles(math.rad(15), math.rad(45), 0),
		Color = glowColor,
		Material = Enum.Material.Neon,
		Shape = Enum.PartType.Ball,
		Decorative = true,
	}, true)

	model.Parent = parent
	return model
end

-- 4. 3-Pass Decorative Stone & Brass Compass Medallion (For the huge 82x83 Open Plot Courtyard!)
function MedievalWorldKit.CreatePlotCourtyardMedallion(rootCF: CFrame, parent: Instance): Model
	local model, root, f = AssetBuilder.createModel("CourtyardMedallion", rootCF, true)

	-- Stepped height offsets (+0.04, +0.08, +0.12) eliminate all coplanar Z-fighting!
	AssetBuilder.addPart(f.Trim, root, {
		Name = "OuterStoneRing",
		Size = Vector3.new(0.18, 22.0, 22.0),
		Offset = CFrame.new(0, 0.04, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.StoneWarm,
		Material = Enum.Material.Cobblestone,
		Shape = Enum.PartType.Cylinder,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Trim, root, {
		Name = "InnerSlateRing",
		Size = Vector3.new(0.20, 16.5, 16.5),
		Offset = CFrame.new(0, 0.08, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.StoneBase,
		Material = Enum.Material.Slate,
		Shape = Enum.PartType.Cylinder,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Details, root, {
		Name = "BrassRim",
		Size = Vector3.new(0.22, 10.0, 10.0),
		Offset = CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.BrassGold,
		Material = Enum.Material.Metal,
		Reflectance = 0.2,
		Shape = Enum.PartType.Cylinder,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Details, root, {
		Name = "CenterCrestStone",
		Size = Vector3.new(0.24, 8.2, 8.2),
		Offset = CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.StoneWarm,
		Material = Enum.Material.Cobblestone,
		Shape = Enum.PartType.Cylinder,
		Decorative = true,
	}, true)

	-- 4 Cardinal Brass Compass Pointers pointing cleanly toward Bridge & U-Shape Pens!
	for _, ang in { 0, 90, 180, 270 } do
		AssetBuilder.addPart(f.Details, root, {
			Name = "CompassPointer",
			Size = Vector3.new(1.1, 0.22, 6.2),
			Offset = CFrame.Angles(0, math.rad(ang), 0) * CFrame.new(0, 0.14, -7.8),
			Color = PALETTE.BrassGold,
			Material = Enum.Material.Metal,
			Decorative = true,
		}, true)
	end

	model.Parent = parent
	return model
end

-- 5. 3-Pass Colosseum Battle-Ring Crest & Outer Buttresses + Battlements
function MedievalWorldKit.CreateColosseumEnhancements(
	arenaCenterCF: CFrame,
	parent: Instance
): Model
	local model, root, f =
		AssetBuilder.createModel("ColosseumCraftEnhancements", arenaCenterCF, true)

	-- Layered Brass & Slate Center Arena Medallion (strictly stepped Y offsets, zero Z-fighting!)
	AssetBuilder.addPart(f.Trim, root, {
		Name = "ArenaBrassRing",
		Size = Vector3.new(0.16, 20.0, 20.0),
		Offset = CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.BrassGold,
		Material = Enum.Material.Metal,
		Reflectance = 0.22,
		Shape = Enum.PartType.Cylinder,
		Decorative = true,
	}, true)
	AssetBuilder.addPart(f.Trim, root, {
		Name = "ArenaInnerSlate",
		Size = Vector3.new(0.18, 17.6, 17.6),
		Offset = CFrame.new(0, 0.10, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = PALETTE.StoneBase,
		Material = Enum.Material.Slate,
		Shape = Enum.PartType.Cylinder,
		Decorative = true,
	}, true)

	-- 12 Outer Stone Buttresses & Crown Battlements ringing the Colosseum wall (R = 64 studs)
	for i = 0, 11 do
		local ang = math.rad(i * 30 + 15)
		local radialCF = CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -64.5)
		-- Stepped stone buttress column
		AssetBuilder.addPart(f.Structure, root, {
			Name = "OuterButtress_" .. i,
			Size = Vector3.new(4.2, 16.5, 3.8),
			Offset = radialCF * CFrame.new(0, 8.25, 0),
			Color = PALETTE.StoneBase,
			Material = Enum.Material.Cobblestone,
		}, true)
		AssetBuilder.addPart(f.Trim, root, {
			Name = "ButtressCap_" .. i,
			Size = Vector3.new(4.8, 1.2, 4.4),
			Offset = radialCF * CFrame.new(0, 17.0, 0),
			Color = PALETTE.StoneWarm,
			Material = Enum.Material.Slate,
			Decorative = true,
		}, true)
		-- Royal Crimson & Gold Shield Crest mounted cleanly +0.06 off the outer stone face!
		AssetBuilder.addPart(f.Details, root, {
			Name = "ButtressShield_" .. i,
			Size = Vector3.new(2.4, 3.0, 0.35),
			Offset = radialCF * CFrame.new(0, 10.5, -2.02),
			Color = PALETTE.Crimson,
			Material = Enum.Material.SmoothPlastic,
			Decorative = true,
		}, true)
		AssetBuilder.addPart(f.Details, root, {
			Name = "ShieldEmblem_" .. i,
			Size = Vector3.new(1.1, 1.1, 0.25),
			Offset = radialCF * CFrame.new(0, 10.6, -2.18),
			Color = PALETTE.BrassGold,
			Material = Enum.Material.Metal,
			Shape = Enum.PartType.Ball,
			Decorative = true,
		}, true)
	end

	model.Parent = parent
	return model
end

-- 6. 3-Pass Raid Keep Magma Fissures & Iron-Caged Ember Obelisks
function MedievalWorldKit.CreateRaidKeepEnhancements(arenaCF: CFrame, parent: Instance): Model
	local model, root, f = AssetBuilder.createModel("RaidKeepCraftEnhancements", arenaCF, true)

	-- 8 Radiating Molten Magma Fissures inlaid cleanly at Y = +0.06 (zero Z-fighting!)
	for i = 0, 7 do
		local ang = math.rad(i * 45 + 22.5)
		AssetBuilder.addPart(f.Details, root, {
			Name = "MagmaFissure_" .. i,
			Size = Vector3.new(1.4, 0.14, 42.0),
			Offset = CFrame.Angles(0, ang, 0) * CFrame.new(0, 0.06, -34.0),
			Color = PALETTE.EmberGlow,
			Material = Enum.Material.Neon,
			Decorative = true,
		}, true)
		AssetBuilder.addPart(f.Trim, root, {
			Name = "FissureCrust_" .. i,
			Size = Vector3.new(2.4, 0.10, 43.2),
			Offset = CFrame.Angles(0, ang, 0) * CFrame.new(0, 0.02, -34.0),
			Color = PALETTE.Basalt,
			Material = Enum.Material.Slate,
			Decorative = true,
		}, true)
	end

	-- 6 Towering Ember Obelisks framing the Raid Boss Dais!
	for i = 0, 5 do
		local ang = math.rad(-75 + i * 30)
		local obCF = arenaCF * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -62)
		MedievalWorldKit.CreateArcaneObelisk(obCF, PALETTE.EmberGlow, true, model)
	end

	model.Parent = parent
	return model
end

return MedievalWorldKit
