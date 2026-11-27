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
local PlayerPlots: { [Player]: { SlotIndex: number, Model: Model, PenAnchors: { BasePart } } } = {}
local OccupiedSlots: { [number]: Player } = {}

local MAX_PLOTS = 6
local PLOT_CENTERS: { Vector3 } = {
	Vector3.new(0, 1, 60),
	Vector3.new(82, 1, 60),
	Vector3.new(-82, 1, 60),
	Vector3.new(164, 1, 60),
	Vector3.new(-164, 1, 60),
	Vector3.new(246, 1, 60),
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

local function buildPlotModel(ownerName: string, slotIndex: number): (Model, { BasePart })
	local center = PLOT_CENTERS[slotIndex] or Vector3.new(0, 1, 60)

	local model = Instance.new("Model")
	model.Name = string.format("Plot_%d_%s", slotIndex, ownerName)
	model.Parent = PlotsFolder

	makePart({
		Name = "PlotBase",
		Size = Vector3.new(72, 2, 54),
		CFrame = CFrame.new(center),
		Color = Color3.fromRGB(92, 168, 86),
		Material = Enum.Material.Grass,
		Parent = model,
	})

	local signPost = makePart({
		Name = "OwnerSign",
		Size = Vector3.new(12, 4, 1),
		CFrame = CFrame.new(center + Vector3.new(0, 4, 24)),
		Color = Color3.fromRGB(72, 54, 42),
		Material = Enum.Material.Wood,
		Parent = model,
	})
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(260, 50)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.AlwaysOnTop = false
	billboard.Parent = signPost

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.25
	label.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = ownerName .. "'s Plot — Click a Beast to Feed!"
	label.Parent = billboard

	local penAnchors: { BasePart } = {}
	local penOffsets = {
		Vector3.new(-22, 1.5, -4),
		Vector3.new(0, 1.5, -4),
		Vector3.new(22, 1.5, -4),
	}
	for i, offset in penOffsets do
		local penFloor = makePart({
			Name = "PenFloor_" .. tostring(i),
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
			Size = Vector3.new(18, 2.5, 1),
			CFrame = CFrame.new(center + offset + Vector3.new(0, 1.75, -9)),
			Color = fenceColor,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		makePart({
			Name = "FenceS_" .. i,
			Size = Vector3.new(18, 2.5, 1),
			CFrame = CFrame.new(center + offset + Vector3.new(0, 1.75, 9)),
			Color = fenceColor,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		makePart({
			Name = "FenceW_" .. i,
			Size = Vector3.new(1, 2.5, 18),
			CFrame = CFrame.new(center + offset + Vector3.new(-9, 1.75, 0)),
			Color = fenceColor,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		makePart({
			Name = "FenceE_" .. i,
			Size = Vector3.new(1, 2.5, 18),
			CFrame = CFrame.new(center + offset + Vector3.new(9, 1.75, 0)),
			Color = fenceColor,
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
	end

	makePart({
		Name = "FoodDispenser",
		Size = Vector3.new(6, 7, 6),
		CFrame = CFrame.new(center + Vector3.new(0, 4.5, 15)),
		Color = Color3.fromRGB(240, 148, 42),
		Material = Enum.Material.Metal,
		Parent = model,
	})

	return model, penAnchors
end

local function spawnClickableBeast(
	owner: Player,
	beast: BeastInstance,
	anchor: BasePart,
	parent: Instance
)
	local species = Beasts.Species[beast.SpeciesId]
	if not species then
		return
	end

	local groundCF = anchor.CFrame * CFrame.new(0, 0.5, 0)
	local beastModel, body = BeastModelBuilder.Build({
		SpeciesId = beast.SpeciesId,
		Level = beast.Level,
		Mutations = beast.Mutations,
		CFrame = groundCF,
		Name = "PenBeast_" .. beast.Uid,
		Parent = parent,
	})

	beastModel:SetAttribute("BeastUid", beast.Uid)
	beastModel:SetAttribute("OwnerUserId", owner.UserId)

	-- Make every BasePart clickable for easy PC/Mobile tapping!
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

	-- Overhead Name, Level & XP Progress Bar Billboard
	local xpNext = Beasts.GetXPToNextLevel(beast.Level)
	local xpRatio = math.clamp(beast.XP / math.max(1, xpNext), 0, 1)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(204, 70)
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
	barFill.Size = UDim2.fromScale(xpRatio, 1)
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
	xpText.Text = string.format("XP: %d / %d", beast.XP, xpNext)
	xpText.Parent = barBg

	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.new(1, -8, 0, 18)
	hint.Position = UDim2.fromOffset(4, 47)
	hint.BackgroundTransparency = 1
	hint.TextColor3 = Color3.fromRGB(255, 224, 118)
	hint.Font = Enum.Font.GothamMedium
	hint.TextScaled = true
	hint.Text = string.format("Click to Feed (Belly %d/%d)", beast.Fullness, beast.MaxFullness)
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

	for penIdx, beastUid in data.ActivePenUids do
		local anchor = plotInfo.PenAnchors[penIdx]
		local beast = data.Beasts[beastUid]
		if anchor and beast then
			spawnClickableBeast(player, beast, anchor, plotInfo.Model)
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
	local model, anchors = buildPlotModel(player.Name, freeSlot)
	PlayerPlots[player] = {
		SlotIndex = freeSlot,
		Model = model,
		PenAnchors = anchors,
	}

	PlotService.RefreshBeasts(player)

	local center = PLOT_CENTERS[freeSlot] or Vector3.new(0, 1, 60)
	local function moveCharacterToPlot(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and root:IsA("BasePart") then
			task.wait(0.1)
			root.CFrame =
				CFrame.lookAt(center + Vector3.new(0, 4, -22), center + Vector3.new(0, 3, -4))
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
