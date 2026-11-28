--!strict
-- Phase 3 World Architecture & Craft Enhancer Service
-- Idempotently builds 3-Pass Cartoon Medieval architectural details (Lantern Posts,
-- Crate/Barrel Clusters, Arcane Obelisks, Plot Courtyard Compass Medallions,
-- Colosseum Buttresses/Shields, and Raid Keep Magma Fissures) across the Flying Kingdom!

local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = require(Shared:WaitForChild("Assets") :: ModuleScript)
local MedievalWorldKit =
	require(Shared:WaitForChild("Visuals"):WaitForChild("MedievalWorldKit") :: ModuleScript)

local WorldCraftService = {}

local function applyCleanWorldMaterials()
	local cleanGrass = MaterialService:FindFirstChild(Assets.Materials.Grass, true)
	if cleanGrass and cleanGrass:IsA("MaterialVariant") then
		cleanGrass.StudsPerTile = 12
		for _, root in
			{
				Workspace:FindFirstChild("Hub"),
				Workspace:FindFirstChild("PlotPads"),
				Workspace:FindFirstChild("SkyBackdrop"),
				Workspace:FindFirstChild("Arenas"),
			}
		do
			if root then
				for _, desc in root:GetDescendants() do
					if desc:IsA("BasePart") and desc.Material == Enum.Material.Grass then
						desc.MaterialVariant = Assets.Materials.Grass
					end
				end
			end
		end
	end
end

local function getOrCreateFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function WorldCraftService.BuildAll()
	-- 1. Hub Kingdom Courtyard: Wrought-Iron Lantern Ring + Station Hero Props + Arcane Obelisks
	local hub = Workspace:FindFirstChild("Hub")
	if hub and not hub:FindFirstChild("Phase3CraftKit") then
		local kit = getOrCreateFolder(hub, "Phase3CraftKit")

		-- 8 Wrought-Iron Lantern Posts ringing the Hub promenade (makes Nighttime glow warmly!)
		for i = 0, 7 do
			local ang = math.rad(i * 45 + 22.5)
			local pos = Vector3.new(math.sin(ang) * 92, 0.2, math.cos(ang) * 92)
			local cf = CFrame.lookAt(pos, Vector3.new(0, 0.2, 0))
			MedievalWorldKit.CreateLanternPost(cf, kit)
		end

		-- Market Stall Crate & Barrel supply cluster beside EggAndTreatmentShop
		local shopPad = hub:FindFirstChild("EggAndTreatmentShop", true)
		if shopPad and shopPad:IsA("BasePart") then
			local dirOut = Vector3.new(shopPad.Position.X, 0, shopPad.Position.Z).Unit
			local right = dirOut:Cross(Vector3.new(0, 1, 0)).Unit
			local cratePos = Vector3.new(shopPad.Position.X, 0.2, shopPad.Position.Z) + right * 11.5
			MedievalWorldKit.CreateCrateBarrelCluster(
				CFrame.lookAt(cratePos, Vector3.new(0, 0.2, 0)),
				kit
			)
		end

		-- Twin Arcane Rune Obelisks flanking the Event Beast Shrine
		local shrinePad = hub:FindFirstChild("EventBeastDispenser", true)
		if shrinePad and shrinePad:IsA("BasePart") then
			local dirOut = Vector3.new(shrinePad.Position.X, 0, shrinePad.Position.Z).Unit
			local right = dirOut:Cross(Vector3.new(0, 1, 0)).Unit
			for _, side in { -1, 1 } do
				local obPos = Vector3.new(shrinePad.Position.X, 0.2, shrinePad.Position.Z)
					+ right * (side * 10.5)
				MedievalWorldKit.CreateArcaneObelisk(
					CFrame.lookAt(obPos, Vector3.new(0, 0.2, 0)),
					Color3.fromRGB(174, 86, 255),
					false,
					kit
				)
			end
		end

		-- Twin Ember Obelisks flanking the Raid Event Portal!
		local portalPad = hub:FindFirstChild("RaidEventPortal", true)
		if portalPad and portalPad:IsA("BasePart") then
			local dirOut = Vector3.new(portalPad.Position.X, 0, portalPad.Position.Z).Unit
			local right = dirOut:Cross(Vector3.new(0, 1, 0)).Unit
			for _, side in { -1, 1 } do
				local obPos = Vector3.new(portalPad.Position.X, 0.2, portalPad.Position.Z)
					+ right * (side * 10.5)
				MedievalWorldKit.CreateArcaneObelisk(
					CFrame.lookAt(obPos, Vector3.new(0, 0.2, 0)),
					Color3.fromRGB(255, 86, 42),
					false,
					kit
				)
			end
		end
	end

	-- 2. Grand Medieval Colosseum (Arena3v3): Center Brass Medallion + 12 Outer Buttresses & Shields!
	local arenas = Workspace:FindFirstChild("Arenas")
	local arena3v3 = if arenas then arenas:FindFirstChild("Arena3v3") else nil
	if arena3v3 and not arena3v3:FindFirstChild("Phase3CraftKit") then
		local kit = getOrCreateFolder(arena3v3, "Phase3CraftKit")
		MedievalWorldKit.CreateColosseumEnhancements(CFrame.new(0, 2.55, 0), kit)
	end

	-- 3. Dedicated Raid Event Arena: Molten Magma Fissures + 6 Ember Keep Obelisks!
	local raidArena = if arenas then arenas:FindFirstChild("RaidEventArena") else nil
	if raidArena and not raidArena:FindFirstChild("Phase3CraftKit") then
		local kit = getOrCreateFolder(raidArena, "Phase3CraftKit")
		local floor = raidArena:FindFirstChild("RaidArenaFloor")
			or raidArena:FindFirstChildWhichIsA("BasePart")
		local baseY = if floor and floor:IsA("BasePart")
			then floor.Position.Y + floor.Size.Y * 0.5
			else 262.0
		MedievalWorldKit.CreateRaidKeepEnhancements(CFrame.new(0, baseY, -720), kit)
	end

	-- 4. All 8 Spacious 124x124 Player Plots: Central Courtyard Compass + Arch Lanterns + Supply Crates!
	local plotPads = Workspace:FindFirstChild("PlotPads")
	if plotPads then
		for i = 1, 8 do
			local pad = plotPads:FindFirstChild("PlotPad_" .. tostring(i))
			local field = if pad then pad:FindFirstChild("PlotField") else nil
			if
				pad
				and field
				and field:IsA("BasePart")
				and not pad:FindFirstChild("Phase3CraftKit")
			then
				local kit = getOrCreateFolder(pad, "Phase3CraftKit")
				local fieldCF = field.CFrame
				local topY = field.Size.Y * 0.5

				-- Center Courtyard Compass Medallion dead-middle of the 82x83 open field!
				MedievalWorldKit.CreatePlotCourtyardMedallion(
					fieldCF * CFrame.new(0, topY, 4.0),
					kit
				)

				-- Twin Wrought-Iron Lantern Posts framing the entrance courtyard!
				for _, side in { -1, 1 } do
					local lCF = fieldCF
						* CFrame.new(side * 16.5, topY, -53.5)
						* CFrame.Angles(0, math.rad(if side < 0 then -90 else 90), 0)
					MedievalWorldKit.CreateLanternPost(lCF, kit)
				end

				-- Medieval Supply Crate & Barrel Cluster tucked beside the Food Stall!
				MedievalWorldKit.CreateCrateBarrelCluster(
					fieldCF * CFrame.new(-50.5, topY, -44.0) * CFrame.Angles(0, math.rad(25), 0),
					kit
				)
			end
		end
	end
end

function WorldCraftService.Init()
	applyCleanWorldMaterials()
	WorldCraftService.BuildAll()
end

return WorldCraftService
