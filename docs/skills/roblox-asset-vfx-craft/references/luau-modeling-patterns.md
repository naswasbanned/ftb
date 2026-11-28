# Luau 3D Modeling Patterns, Procedural Models, and Audit Tools

Use these patterns for Track A (Roblox-native procedural Luau asset factories synced via Rojo).

## 1. R15 Scale Reference Table

Proportion every asset against a standard Roblox R15 character (`5.0` studs tall, `2.0` studs shoulder width):

| Element | Recommended Dimensions (Studs) |
| :--- | :--- |
| Character eye height | 4.3 to 4.5 |
| Standard doorway | 4.5 to 5.0 wide x 7.5 to 8.0 tall |
| Wall story height | 12.0 to 14.0 |
| Modular wall grid width | 8.0, 12.0, or 16.0 |
| Stair step | 0.75 to 1.0 rise x 1.25 to 1.5 run |
| Table / desk surface | 2.6 to 3.0 high |
| Chair seat | 1.6 to 1.8 high |
| Crate / barrel prop | 2.5 to 3.5 tall |
| One-handed sword / tool | 3.2 to 4.2 long, grip 0.20 to 0.28 thick |
| Streetlamp / pillar | 10.0 to 16.0 tall |

## 2. Connection Manifest Template (Plan Before Coding)

Before writing any part-creation code, define the contact chain as constants so child positions are mathematically derived from parent bounds:

```luau
-- Example: Sci-Fi Crate Connection Manifest
-- BasePlinth: rests on Y = 0 (center Y = plinthH / 2)
-- CoreBody: rests flush on BasePlinth top (center Y = plinthH + bodyH / 2)
-- Lid: overlaps CoreBody top by 0.04 studs (center Y = plinthH + bodyH + lidH / 2 - 0.04)
-- CornerPosts (x4): span BasePlinth to Lid, protruding 0.04 studs outward on X and Z
-- SideTrimPanels (x4): recessed 0.06 studs inside CornerPosts, framed by 4 border rails
-- StatusLight: mounted flush +0.03 studs on Front face of Lid
```

## 3. Local-Space AssetBuilder Helper (`src/ReplicatedStorage/Assets/AssetBuilder.luau`)

Build every model around a root `CFrame` with semantic folders (`Structure`, `Trim`, `Details`, `Lighting`, `VFX`) and automatic decorative collision hygiene:

```luau
--!strict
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
	root.Parent = model
	model.PrimaryPart = root

	local folders = {}
	for _, folderName in { "Structure", "Trim", "Details", "Lighting", "VFX" } do
		local folder = Instance.new("Folder")
		folder.Name = folderName
		folder.Parent = model
		folders[folderName] = folder
	end

	return model, root, folders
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
		part.Shape = spec.Shape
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
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end

	return part
end

-- Place a cylinder or rectangular strut between two local-space points (never guess Euler angles)
function AssetBuilder.addStrut(
	parent: Instance,
	root: BasePart,
	localA: Vector3,
	localB: Vector3,
	thickness: number,
	color: Color3,
	material: Enum.Material,
	isCylinder: boolean,
	anchored: boolean
): BasePart?
	local worldA = root.CFrame:PointToWorldSpace(localA)
	local worldB = root.CFrame:PointToWorldSpace(localB)
	local dist = (worldB - worldA).Magnitude
	if dist < 0.001 then
		return nil
	end

	local part = Instance.new("Part")
	part.Name = if isCylinder then "PipeStrut" else "BeamStrut"
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = anchored
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false

	local mid = (worldA + worldB) * 0.5
	if isCylinder then
		part.Shape = Enum.PartType.Cylinder
		-- Roblox cylinder length lies on local X axis, so rotate 90 deg around Y from lookAt (-Z)
		part.Size = Vector3.new(dist + thickness * 0.2, thickness, thickness)
		part.CFrame = CFrame.lookAt(mid, worldB) * CFrame.Angles(0, math.rad(90), 0)
	else
		part.Size = Vector3.new(thickness, thickness, dist)
		part.CFrame = CFrame.lookAt(mid, worldB)
	end

	part.Parent = parent
	if not anchored then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
	end
	return part
end

-- Build a 4-rail frame around a recessed panel face (eliminates flat box walls/crates/doors)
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
		{ Name = "RailTop", Size = Vector3.new(width, railWidth, railDepth), Offset = faceCenter * CFrame.new(0, halfH - halfR, 0) },
		{ Name = "RailBot", Size = Vector3.new(width, railWidth, railDepth), Offset = faceCenter * CFrame.new(0, -halfH + halfR, 0) },
		{ Name = "RailLeft", Size = Vector3.new(railWidth, height - railWidth * 2, railDepth), Offset = faceCenter * CFrame.new(-halfW + halfR, 0, 0) },
		{ Name = "RailRight", Size = Vector3.new(railWidth, height - railWidth * 2, railDepth), Offset = faceCenter * CFrame.new(halfW - halfR, 0, 0) },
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

return AssetBuilder
```

## 4. Safe CSG Cutouts, Sweeps, and Fragments (`GeometryService`)

Use `GeometryService` for clean recessed arches, window frames, or swept pipes. Always wrap in `pcall`, clean up cutter parts, and run CSG at build/cache time rather than per frame:

```luau
local GeometryService = game:GetService("GeometryService")

local function subtractCutters(basePart: BasePart, cutters: { BasePart }): { BasePart }
	local ok, result = pcall(function()
		return GeometryService:SubtractAsync(basePart, cutters, {
			CollisionFidelity = Enum.CollisionFidelity.Hull,
			RenderFidelity = Enum.RenderFidelity.Automatic,
			SplitApart = true,
		})
	end)

	for _, cutter in cutters do
		cutter:Destroy()
	end

	if ok and result and #result > 0 then
		local parent = basePart.Parent
		for _, newPart in result do
			newPart.Parent = parent
		end
		basePart:Destroy()
		return result
	end

	return { basePart }
end
```

## 5. Roblox ProceduralModel Pattern

When building non-destructive resizable assets for Studio, expose an `OnGenerate` module pattern driven by `Attribute` parameters (e.g., `Width`, `Height`, `VariantSeed`, `PrimaryColor`). Keep generation deterministic from the seed so Team Create and Undo/Redo stay consistent.

## 6. Structural Audit Helper (Run in Studio / MCP Before Shipping)

Verify bounds, ground contact, part counts, and decorative collision flags programmatically:

```luau
--!strict
local function auditModel(model: Model, expectedMaxParts: number?): { string }
	local warnings = {}
	local root = model.PrimaryPart
	if not root then
		table.insert(warnings, "Missing Model.PrimaryPart")
	end

	local partCount = 0
	local cf, size = model:GetBoundingBox()
	local bottomY = cf.Position.Y - size.Y * 0.5
	if root and math.abs(bottomY - root.Position.Y) > 0.25 then
		table.insert(warnings, string.format("Ground pivot offset: bottomY=%.2f vs rootY=%.2f", bottomY, root.Position.Y))
	end

	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") and desc ~= root then
			partCount += 1
			if not desc.Anchored and not desc:FindFirstChildWhichIsA("WeldConstraint") then
				table.insert(warnings, "Unanchored part without WeldConstraint: " .. desc:GetFullName())
			end
			if desc.Parent and (desc.Parent.Name == "Details" or desc.Parent.Name == "Trim") then
				if desc.CanCollide or desc.CanTouch or desc.CanQuery then
					table.insert(warnings, "Decorative part has physics flags enabled: " .. desc:GetFullName())
				end
			end
		end
	end

	if expectedMaxParts and partCount > expectedMaxParts then
		table.insert(warnings, string.format("Part count %d exceeds budget %d", partCount, expectedMaxParts))
	end

	return warnings
end
```

## 7. Material and Color Pairing Recipes (60-30-10)

| Theme | Primary (60%) | Secondary (30%) | Accent (10%) |
| :--- | :--- | :--- | :--- |
| Sci-Fi / Cyberpunk | `SmoothPlastic` dark slate `(38, 42, 52)` | `Metal` gunmetal `(78, 86, 98)` | `Neon` cyan `(70, 210, 255)` or amber `(255, 165, 55)` |
| Medieval / Fantasy | `Cobblestone` / `Slate` warm gray `(112, 108, 102)` | `WoodPlanks` dark oak `(92, 64, 44)` | `Metal` tarnished brass `(172, 142, 78)` + `Neon` torch amber |
| Stylized / Low-Poly | `SmoothPlastic` muted pastel | `SmoothPlastic` 15% darker shade | `Neon` / `Glass` bright accent |
| Industrial / Military | `Concrete` weathered `(124, 126, 122)` | `DiamondPlate` / `CorrodedMetal` `(72, 76, 74)` | `Metal` hazard yellow `(214, 170, 48)` |
