--!strict
-- Phase 3 Local-Space 3-Pass Procedural Asset Builder & Structural QA Auditor
-- Follows roblox-asset-vfx-craft-v2 (luau-modeling-patterns.md):
--   • Derived parent-bound connections (zero floating gaps, 0.02-0.05 stud seam offsets)
--   • Vector-aligned struts & curved horns via CFrame.lookAt (+90° Y cylinder correction)
--   • Framed panels, sculpted ellipsoids, decorative physics hygiene & auditModel QA gate

local AssetBuilder = {}

export type PartSpec = {
	Name: string?,
	Size: Vector3,
	Offset: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	Reflectance: number?,
	Decorative: boolean?,
	ClassName: ("Part" | "WedgePart" | "CornerWedgePart")?,
}

function AssetBuilder.createModel(name: string, rootCFrame: CFrame, anchored: boolean)
	local model = Instance.new("Model")
	model.Name = name

	local root = Instance.new("Part")
	root.Name = "PrimaryRoot"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.CFrame = rootCFrame
	root.Transparency = 1
	root.Anchored = anchored
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.Massless = true
	root.Parent = model
	model.PrimaryPart = root

	local folders: { [string]: Folder } = {}
	for _, folderName in { "Structure", "Trim", "Details", "Lighting", "VFX" } do
		local folder = Instance.new("Folder")
		folder.Name = folderName
		folder.Parent = model
		folders[folderName] = folder
	end

	return model, root, folders
end

function AssetBuilder.weld(part0: BasePart, part1: BasePart): WeldConstraint
	local w = Instance.new("WeldConstraint")
	w.Part0 = part0
	w.Part1 = part1
	w.Parent = part1
	return w
end

function AssetBuilder.addPart(
	parent: Instance,
	root: BasePart,
	spec: PartSpec,
	anchored: boolean
): BasePart
	local className = spec.ClassName or "Part"
	local part = Instance.new(className) :: BasePart
	part.Name = spec.Name or "Part"
	part.Size = spec.Size
	part.CFrame = root.CFrame * spec.Offset
	part.Color = spec.Color
	part.Material = spec.Material or Enum.Material.SmoothPlastic
	part.Transparency = spec.Transparency or 0
	part.Reflectance = spec.Reflectance or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = anchored

	if part:IsA("Part") and spec.Shape then
		if
			spec.Shape == Enum.PartType.Ball
			and (spec.Size.X ~= spec.Size.Y or spec.Size.Y ~= spec.Size.Z)
		then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		else
			part.Shape = spec.Shape
		end
	end

	if spec.Decorative then
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		if spec.Size.Magnitude < 1.5 then
			part.CastShadow = false
		end
	end

	part.Parent = parent

	if not anchored then
		AssetBuilder.weld(root, part)
	end

	return part
end

-- Place a cylinder or rectangular strut between two local-space points (never guess Euler angles!)
function AssetBuilder.addStrut(
	parent: Instance,
	anchorPart: BasePart,
	localA: Vector3,
	localB: Vector3,
	thickness: number,
	color: Color3,
	material: Enum.Material,
	isCylinder: boolean,
	anchored: boolean,
	name: string?
): BasePart?
	local worldA = anchorPart.CFrame:PointToWorldSpace(localA)
	local worldB = anchorPart.CFrame:PointToWorldSpace(localB)
	local dist = (worldB - worldA).Magnitude
	if dist < 0.001 then
		return nil
	end

	local part = Instance.new("Part")
	part.Name = name or (if isCylinder then "PipeStrut" else "BeamStrut")
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = anchored
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	if thickness < 0.6 then
		part.CastShadow = false
	end

	local mid = (worldA + worldB) * 0.5
	if isCylinder then
		part.Shape = Enum.PartType.Cylinder
		-- Roblox cylinder length lies on local X axis -> rotate 90° Y from lookAt (-Z)
		part.Size = Vector3.new(dist + thickness * 0.28, thickness, thickness)
		part.CFrame = CFrame.lookAt(mid, worldB) * CFrame.Angles(0, math.rad(90), 0)
	else
		part.Size = Vector3.new(thickness, thickness, dist)
		part.CFrame = CFrame.lookAt(mid, worldB)
	end

	part.Parent = parent
	if not anchored then
		AssetBuilder.weld(anchorPart, part)
	end
	return part
end

-- Build a tapered multi-segment curved horn / tusk / antler along a local polyline (vector-aligned!)
function AssetBuilder.addCurvedHorn(
	parent: Instance,
	anchorPart: BasePart,
	points: { Vector3 },
	baseRadius: number,
	tipRadius: number,
	color: Color3,
	material: Enum.Material,
	namePrefix: string
)
	local count = #points - 1
	if count < 1 then
		return
	end
	for i = 1, count do
		local frac = (i - 0.5) / count
		local radius = baseRadius + (tipRadius - baseRadius) * frac
		AssetBuilder.addStrut(
			parent,
			anchorPart,
			points[i],
			points[i + 1],
			radius * 2,
			color,
			material,
			true,
			false,
			string.format("%s_%d", namePrefix, i)
		)
	end
	-- Rounded smooth tip cap
	local tipPos = anchorPart.CFrame:PointToWorldSpace(points[#points])
	local cap = Instance.new("Part")
	cap.Name = namePrefix .. "_Tip"
	cap.Shape = Enum.PartType.Ball
	cap.Size = Vector3.new(tipRadius * 2.1, tipRadius * 2.1, tipRadius * 2.1)
	cap.CFrame = CFrame.new(tipPos)
	cap.Color = color
	cap.Material = material
	cap.Anchored = false
	cap.CanCollide = false
	cap.CanTouch = false
	cap.CanQuery = false
	cap.CastShadow = false
	cap.Massless = true
	cap.Parent = parent
	AssetBuilder.weld(anchorPart, cap)
end

-- Build a 4-rail frame around a recessed panel face (eliminates flat box walls/stalls/crates!)
function AssetBuilder.addFramedPanel(
	parent: Instance,
	root: BasePart,
	faceCenter: CFrame,
	width: number,
	height: number,
	railWidth: number,
	railDepth: number,
	color: Color3,
	material: Enum.Material,
	anchored: boolean
)
	local halfW = width * 0.5
	local halfH = height * 0.5
	local halfR = railWidth * 0.5
	local specs = {
		{
			Name = "RailTop",
			Size = Vector3.new(width, railWidth, railDepth),
			Offset = faceCenter * CFrame.new(0, halfH - halfR, 0),
		},
		{
			Name = "RailBot",
			Size = Vector3.new(width, railWidth, railDepth),
			Offset = faceCenter * CFrame.new(0, -halfH + halfR, 0),
		},
		{
			Name = "RailLeft",
			Size = Vector3.new(railWidth, height - railWidth * 2, railDepth),
			Offset = faceCenter * CFrame.new(-halfW + halfR, 0, 0),
		},
		{
			Name = "RailRight",
			Size = Vector3.new(railWidth, height - railWidth * 2, railDepth),
			Offset = faceCenter * CFrame.new(halfW - halfR, 0, 0),
		},
	}
	for _, s in specs do
		AssetBuilder.addPart(parent, root, {
			Name = s.Name,
			Size = s.Size,
			Offset = s.Offset,
			Color = color,
			Material = material,
			Decorative = true,
		}, anchored)
	end
end

-- Structural QA Audit Gate (luau-modeling-patterns.md §6)
function AssetBuilder.auditModel(model: Model, expectedMaxParts: number?): { string }
	local warnings: { string } = {}
	local root = model.PrimaryPart
	if not root then
		table.insert(warnings, "Missing Model.PrimaryPart")
	end

	local partCount = 0
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") and desc ~= root then
			partCount += 1
			if
				not desc.Anchored
				and not desc:FindFirstChildWhichIsA("WeldConstraint")
				and not desc:FindFirstChildWhichIsA("Motor6D")
			then
				-- Check if referenced as Part1 by a Motor6D on parent
				local linked = false
				for _, other in model:GetDescendants() do
					if other:IsA("Motor6D") and other.Part1 == desc then
						linked = true
						break
					end
				end
				if not linked then
					table.insert(warnings, "Unlinked unanchored part: " .. desc:GetFullName())
				end
			end
			if desc.Parent and (desc.Parent.Name == "Details" or desc.Parent.Name == "Trim") then
				if desc.CanCollide or desc.CanTouch or desc.CanQuery then
					table.insert(
						warnings,
						"Decorative part has physics flags: " .. desc:GetFullName()
					)
				end
			end
		end
	end

	if expectedMaxParts and partCount > expectedMaxParts then
		table.insert(
			warnings,
			string.format("Part count %d exceeds budget %d", partCount, expectedMaxParts)
		)
	end

	return warnings
end

return AssetBuilder
