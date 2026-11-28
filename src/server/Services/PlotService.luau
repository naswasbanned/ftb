--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local BeastModelBuilder =
	require(Shared:WaitForChild("Visuals"):WaitForChild("BeastModelBuilder") :: ModuleScript)

local DataService = require("./DataService")

type PlayerProfile = Types.PlayerProfile
type BeastInstance = Types.BeastInstance

local PlotService = {}

local PlotsFolder: Folder
local PlayerPlots: { [Player]: { SlotIndex: number, Model: Model, PenAnchors: { BasePart }, FieldCenter: Vector3 } } =
	{}
local OccupiedSlots: { [number]: Player } = {}

-- 8 Players per server arranged facing a shared Central Hub!
local MAX_PLOTS = 8
local PLOT_CENTERS: { Vector3 } = {
	Vector3.new(-120, 1, 70),
	Vector3.new(-40, 1, 70),
	Vector3.new(40, 1, 70),
	Vector3.new(120, 1, 70),
	Vector3.new(-120, 1, -70),
	Vector3.new(-40, 1, -70),
	Vector3.new(40, 1, -70),
	Vector3.new(120, 1, -70),
}

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Anchored: boolean?,
	CanCollide: boolean?,
	Parent: Instance,
}): Part
	local p = Instance.new("Part")
	p.Name = props.Name
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Anchored = if props.Anchored ~= nil then props.Anchored else true
	p.CanCollide = if props.CanCollide ~= nil then props.CanCollide else true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.Parent
	return p
end

local function buildOpenFieldPlot(
	ownerName: string,
	slotIndex: number
): (Model, { BasePart }, Vector3)
	local center = PLOT_CENTERS[slotIndex] or Vector3.new(0, 1, 70)

	local model = Instance.new("Model")
	model.Name = string.format("Plot_%d_%s", slotIndex, ownerName)
	model.Parent = PlotsFolder

	-- Open grassy field (pens sit inside the field; room for egg hatching & roaming non-penned beasts)
	makePart({
		Name = "PlotField",
		Size = Vector3.new(74, 2, 64),
		CFrame = CFrame.new(center),
		Color = Color3.fromRGB(96, 174, 88),
		Material = Enum.Material.Grass,
		Parent = model,
	})

	-- Owner signpost
	local signPost = makePart({
		Name = "OwnerSign",
		Size = Vector3.new(12, 4, 1),
		CFrame = CFrame.new(center + Vector3.new(0, 4, 29)),
		Color = Color3.fromRGB(72, 54, 42),
		Material = Enum.Material.Wood,
		Parent = model,
	})
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(260, 48)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.Parent = signPost

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.22
	label.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = ownerName .. "'s Field — Click Penned Beast to Feed!"
	label.Parent = billboard

	-- 3 Starter Feeding Pens inside the open field (expandable to 9!)
	local penAnchors: { BasePart } = {}
	local penOffsets = {
		Vector3.new(-22, 1.5, -10),
		Vector3.new(0, 1.5, -10),
		Vector3.new(22, 1.5, -10),
	}
	for i, offset in penOffsets do
		local penFloor = makePart({
			Name = "FeedingPen_" .. tostring(i),
			Size = Vector3.new(18, 1, 18),
			CFrame = CFrame.new(center + offset),
			Color = Color3.fromRGB(196, 174, 134),
			Material = Enum.Material.Sand,
			Parent = model,
		})
		table.insert(penAnchors, penFloor)

		local fenceColor = Color3.fromRGB(132, 92, 56)
		makePart({
			Name = "FenceN_" .. i,
			Size = Vector3.new(18, 2.2, 1),
			CFrame = CFrame.new(center + offset + Vector3.new(0, 1.6, -9)),
			Color = fenceColor,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		makePart({
			Name = "FenceS_" .. i,
			Size = Vector3.new(18, 2.2, 1),
			CFrame = CFrame.new(center + offset + Vector3.new(0, 1.6, 9)),
			Color = fenceColor,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		makePart({
			Name = "FenceW_" .. i,
			Size = Vector3.new(1, 2.2, 18),
			CFrame = CFrame.new(center + offset + Vector3.new(-9, 1.6, 0)),
			Color = fenceColor,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		makePart({
			Name = "FenceE_" .. i,
			Size = Vector3.new(1, 2.2, 18),
			CFrame = CFrame.new(center + offset + Vector3.new(9, 1.6, 0)),
			Color = fenceColor,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end

	-- Egg Hatching Nest area in the open field
	makePart({
		Name = "EggHatchPad",
		Size = Vector3.new(12, 1, 12),
		CFrame = CFrame.new(center + Vector3.new(-22, 1.5, 16)),
		Color = Color3.fromRGB(228, 206, 152),
		Material = Enum.Material.Pebble,
		Parent = model,
	})

	-- RNG Feeder Dispenser prop
	makePart({
		Name = "FoodDispenser",
		Size = Vector3.new(6, 7, 6),
		CFrame = CFrame.new(center + Vector3.new(22, 4.5, 16)),
		Color = Color3.fromRGB(240, 148, 42),
		Material = Enum.Material.Metal,
		Parent = model,
	})

	return model, penAnchors, center + Vector3.new(0, 1.5, 14)
end

local function spawnPlotBeast(
	owner: Player,
	beast: BeastInstance,
	groundCF: CFrame,
	parent: Instance,
	inFeedingPen: boolean
)
	local species = Beasts.Species[beast.SpeciesId]
	if not species then
		return
	end

	local beastModel, body = BeastModelBuilder.Build({
		SpeciesId = beast.SpeciesId,
		Level = beast.Level,
		Mutations = beast.Cosmetics,
		CFrame = groundCF,
		Name = "PenBeast_" .. beast.Uid,
		Parent = parent,
	})

	beastModel:SetAttribute("BeastUid", beast.Uid)
	beastModel:SetAttribute("OwnerUserId", owner.UserId)

	-- Penned beasts are clickable for Feeding!
	if inFeedingPen then
		for _, desc in beastModel:GetDescendants() do
			if desc:IsA("BasePart") then
				local cd = Instance.new("ClickDetector")
				cd.MaxActivationDistance = 48
				cd.Parent = desc
				cd.MouseClick:Connect(function(clickingPlayer: Player)
					if clickingPlayer == owner then
						Remotes.GetEvent(Remotes.Events.OpenBeastFeed)
							:FireClient(clickingPlayer, beast.Uid)
					end
				end)
			end
		end
	end

	-- Overhead Level, Fullness-XP bar & Next Evolution milestone
	local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
	local ratio = if beast.Level >= Beasts.MAX_BEAST_LEVEL
		then 1
		else math.clamp(beast.Fullness / math.max(1, fullNext), 0, 1)
	local nextEvo = Beasts.GetNextEvolutionLevel(beast.Stage)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(214, 72)
	gui.StudsOffset = Vector3.new(0, 4.6, 0)
	gui.Parent = body

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
	card.BackgroundTransparency = 0.18
	card.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = card

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -8, 0, 22)
	title.Position = UDim2.fromOffset(4, 3)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextScaled = true
	title.Text =
		string.format("%s [%s] Lv.%d", beast.Nickname or species.Name, species.Element, beast.Level)
	title.Parent = card

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -16, 0, 15)
	barBg.Position = UDim2.fromOffset(8, 28)
	barBg.BackgroundColor3 = Color3.fromRGB(40, 46, 62)
	barBg.BorderSizePixel = 0
	barBg.Parent = card

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 4)
	barCorner.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(ratio, 1)
	barFill.BackgroundColor3 = Color3.fromRGB(76, 206, 134)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = barFill

	local xpText = Instance.new("TextLabel")
	xpText.Size = UDim2.fromScale(1, 1)
	xpText.BackgroundTransparency = 1
	xpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	xpText.Font = Enum.Font.GothamBold
	xpText.TextSize = 11
	xpText.Text = if beast.Level >= Beasts.MAX_BEAST_LEVEL
		then "MAX LV.100"
		else string.format("Fullness: %d / %d", beast.Fullness, fullNext)
	xpText.Parent = barBg

	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.new(1, -8, 0, 18)
	hint.Position = UDim2.fromOffset(4, 48)
	hint.BackgroundTransparency = 1
	hint.TextColor3 = Color3.fromRGB(255, 224, 118)
	hint.Font = Enum.Font.GothamMedium
	hint.TextScaled = true
	hint.Text = if inFeedingPen
		then string.format("Click to Feed! (Evo Lv.%s)", tostring(nextEvo or "MAX"))
		else "Roaming Field"
	hint.Parent = card
end

function PlotService.RefreshBeasts(player: Player)
	local plotInfo = PlayerPlots[player]
	local data = DataService.GetData(player)
	if not plotInfo or not data then
		return
	end

	for _, child in plotInfo.Model:GetChildren() do
		if string.sub(child.Name, 1, 9) == "PenBeast_" then
			child:Destroy()
		end
	end

	local penned: { [string]: boolean } = {}
	for penIdx, beastUid in data.ActivePenUids do
		local anchor = plotInfo.PenAnchors[penIdx]
		local beast = data.Beasts[beastUid]
		if anchor and beast then
			penned[beastUid] = true
			spawnPlotBeast(
				player,
				beast,
				anchor.CFrame * CFrame.new(0, 0.5, 0),
				plotInfo.Model,
				true
			)
		end
	end

	-- Non-penned beasts hang out freely in the open field!
	local roamIdx = 0
	for uid, beast in data.Beasts do
		if not penned[uid] and roamIdx < 6 then
			roamIdx += 1
			local offset = Vector3.new(-10 + (roamIdx - 1) * 7, 0, (roamIdx % 2) * 6)
			spawnPlotBeast(
				player,
				beast,
				CFrame.new(plotInfo.FieldCenter + offset),
				plotInfo.Model,
				false
			)
		end
	end
end

local function assignPlot(player: Player, _data: PlayerProfile)
	local freeSlot: number? = nil
	for i = 1, MAX_PLOTS do
		if not OccupiedSlots[i] then
			freeSlot = i
			break
		end
	end
	if not freeSlot then
		return
	end

	OccupiedSlots[freeSlot] = player
	local model, anchors, fieldCenter = buildOpenFieldPlot(player.Name, freeSlot)
	PlayerPlots[player] = {
		SlotIndex = freeSlot,
		Model = model,
		PenAnchors = anchors,
		FieldCenter = fieldCenter,
	}

	PlotService.RefreshBeasts(player)

	local center = PLOT_CENTERS[freeSlot] or Vector3.new(0, 1, 70)
	local function moveCharacterToPlot(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and root:IsA("BasePart") then
			task.wait(0.1)
			root.CFrame =
				CFrame.lookAt(center + Vector3.new(0, 4, -27), center + Vector3.new(0, 3, -10))
		end
	end

	if player.Character then
		task.spawn(moveCharacterToPlot, player.Character)
	end
	player.CharacterAdded:Connect(moveCharacterToPlot)
end

local function releasePlot(player: Player)
	local plotInfo = PlayerPlots[player]
	if plotInfo then
		OccupiedSlots[plotInfo.SlotIndex] = nil
		plotInfo.Model:Destroy()
		PlayerPlots[player] = nil
	end
end

function PlotService.Init()
	local existing = Workspace:FindFirstChild("PlayerPlots")
	if existing and existing:IsA("Folder") then
		PlotsFolder = existing
	else
		PlotsFolder = Instance.new("Folder")
		PlotsFolder.Name = "PlayerPlots"
		PlotsFolder.Parent = Workspace
	end

	DataService.OnProfileLoaded(assignPlot)
	DataService.OnProfileUpdated(function(player: Player)
		PlotService.RefreshBeasts(player)
	end)
	Players.PlayerRemoving:Connect(releasePlot)
end

return PlotService
