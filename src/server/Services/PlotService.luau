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

type ClaimedPlot = {
	SlotIndex: number,
	PadModel: Model,
	DynamicBeastsFolder: Folder,
	PenAnchors: { [number]: BasePart },
	FieldCenterCF: CFrame,
	SpawnCF: CFrame,
}

local PlayerPlots: { [Player]: ClaimedPlot } = {}
local OccupiedSlots: { [number]: Player } = {}
local MAX_PLOTS = 8

local function updateOwnerSign(padModel: Model, text: string)
	local sign = padModel:FindFirstChild("OwnerSign")
	if not sign then
		return
	end
	local gui = sign:FindFirstChild("SignGui")
	if gui then
		local lbl = gui:FindFirstChild("OwnerLabel")
		if lbl and lbl:IsA("TextLabel") then
			lbl.Text = text
		end
	end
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

	local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
	local ratio = if beast.Level >= Beasts.MAX_BEAST_LEVEL
		then 1
		else math.clamp(beast.Fullness / math.max(1, fullNext), 0, 1)
	local nextEvo = Beasts.GetNextEvolutionLevel(beast.Stage)

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(6.2, 2.2)
	gui.StudsOffset = Vector3.new(0, 4.3, 0)
	gui.MaxDistance = 28 -- Cleanly auto-hides when out of reach!
	gui.Parent = body

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
	card.BackgroundTransparency = 0.15
	card.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.14, 0)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(76, 206, 134)
	stroke.Thickness = 1.5
	stroke.Transparency = 0.35
	stroke.Parent = card

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.92, 0.30)
	title.Position = UDim2.fromScale(0.04, 0.05)
	title.BackgroundTransparency = 1
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.Text =
		string.format("%s [%s] Lv.%d", beast.Nickname or species.Name, species.Element, beast.Level)
	title.Parent = card

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.fromScale(0.88, 0.26)
	barBg.Position = UDim2.fromScale(0.06, 0.39)
	barBg.BackgroundColor3 = Color3.fromRGB(36, 42, 58)
	barBg.BorderSizePixel = 0
	barBg.Parent = card

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0.25, 0)
	barCorner.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(ratio, 1)
	barFill.BackgroundColor3 = Color3.fromRGB(72, 208, 130)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.25, 0)
	fillCorner.Parent = barFill

	local xpText = Instance.new("TextLabel")
	xpText.Size = UDim2.fromScale(0.94, 0.90)
	xpText.Position = UDim2.fromScale(0.03, 0.05)
	xpText.BackgroundTransparency = 1
	xpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	xpText.Font = Enum.Font.GothamBold
	xpText.TextScaled = true
	xpText.Text = if beast.Level >= Beasts.MAX_BEAST_LEVEL
		then "MAX LV.100"
		else string.format("Fullness %d / %d", beast.Fullness, fullNext)
	xpText.Parent = barBg

	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.fromScale(0.92, 0.24)
	hint.Position = UDim2.fromScale(0.04, 0.70)
	hint.BackgroundTransparency = 1
	hint.TextColor3 = Color3.fromRGB(255, 224, 118)
	hint.Font = Enum.Font.GothamBold
	hint.TextScaled = true
	hint.Text = if inFeedingPen
		then string.format("Click to Feed • Evo Lv.%s", tostring(nextEvo or "MAX"))
		else "Roaming Field"
	hint.Parent = card
end

function PlotService.RefreshBeasts(player: Player)
	local plotInfo = PlayerPlots[player]
	local data = DataService.GetData(player)
	if not plotInfo or not data then
		return
	end

	plotInfo.DynamicBeastsFolder:ClearAllChildren()

	local penned: { [string]: boolean } = {}
	for penIdx, beastUid in data.ActivePenUids do
		local anchor = plotInfo.PenAnchors[penIdx]
		local beast = data.Beasts[beastUid]
		if anchor and beast then
			penned[beastUid] = true
			local groundCF = anchor.CFrame * CFrame.new(0, anchor.Size.Y * 0.5, 0)
			spawnPlotBeast(player, beast, groundCF, plotInfo.DynamicBeastsFolder, true)
		end
	end

	-- Non-penned beasts roam freely in the open field!
	local roamIdx = 0
	for uid, beast in data.Beasts do
		if not penned[uid] and roamIdx < 6 then
			roamIdx += 1
			local offset = Vector3.new(-10 + (roamIdx - 1) * 7, 0, (roamIdx % 2) * 5)
			spawnPlotBeast(
				player,
				beast,
				plotInfo.FieldCenterCF * CFrame.new(offset),
				plotInfo.DynamicBeastsFolder,
				false
			)
		end
	end
end

local function claimStaticPlot(player: Player, _data: PlayerProfile)
	local plotPads = Workspace:FindFirstChild("PlotPads")
	if not plotPads then
		warn("[PlotService] Workspace.PlotPads folder not found!")
		return
	end

	local freeSlot: number? = nil
	local chosenPad: Model? = nil
	for i = 1, MAX_PLOTS do
		if not OccupiedSlots[i] then
			local pad = plotPads:FindFirstChild("PlotPad_" .. tostring(i))
			if pad and pad:IsA("Model") then
				freeSlot = i
				chosenPad = pad
				break
			end
		end
	end
	if not freeSlot or not chosenPad then
		return
	end

	OccupiedSlots[freeSlot] = player

	local dynamicFolder = chosenPad:FindFirstChild("ActiveBeasts")
	if not dynamicFolder or not dynamicFolder:IsA("Folder") then
		local f = Instance.new("Folder")
		f.Name = "ActiveBeasts"
		f.Parent = chosenPad
		dynamicFolder = f
	end

	local penAnchors: { [number]: BasePart } = {}
	local anchorsFolder = chosenPad:FindFirstChild("PenAnchors")
	if anchorsFolder then
		for i = 1, 9 do
			local a = anchorsFolder:FindFirstChild("PenAnchor_" .. tostring(i))
			if a and a:IsA("BasePart") then
				penAnchors[i] = a
			end
		end
	end

	local fieldPart = chosenPad:FindFirstChild("FieldCenter")
	local spawnPart = chosenPad:FindFirstChild("SpawnPoint")
	local baseCF = chosenPad:GetPivot()

	local fieldCF = if fieldPart and fieldPart:IsA("BasePart")
		then fieldPart.CFrame * CFrame.new(0, 0.2, 0)
		else baseCF * CFrame.new(0, 1.2, -16)

	local spawnCF = if spawnPart and spawnPart:IsA("BasePart")
		then CFrame.lookAt(
			spawnPart.Position + Vector3.new(0, 3, 0),
			fieldCF.Position + Vector3.new(0, 2, 0)
		)
		else baseCF * CFrame.new(0, 4, -26)

	PlayerPlots[player] = {
		SlotIndex = freeSlot,
		PadModel = chosenPad,
		DynamicBeastsFolder = dynamicFolder :: Folder,
		PenAnchors = penAnchors,
		FieldCenterCF = fieldCF,
		SpawnCF = spawnCF,
	}

	updateOwnerSign(chosenPad, player.Name .. "'s Field — Click Beast to Feed!")
	PlotService.RefreshBeasts(player)

	local function moveCharacterToPlot(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and root:IsA("BasePart") then
			task.wait(0.1)
			root.CFrame = spawnCF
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
		plotInfo.DynamicBeastsFolder:ClearAllChildren()
		updateOwnerSign(plotInfo.PadModel, string.format("Available Plot #%d", plotInfo.SlotIndex))
		PlayerPlots[player] = nil
	end
end

local function spawnTeleportBurst(pos: Vector3, color: Color3)
	local orb = Instance.new("Part")
	orb.Name = "TeleportBurst"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(2, 2, 2)
	orb.CFrame = CFrame.new(pos)
	orb.Color = color
	orb.Material = Enum.Material.Neon
	orb.Transparency = 0.25
	orb.Anchored = true
	orb.CanCollide = false
	orb.Parent = Workspace
	local TweenService = game:GetService("TweenService")
	TweenService:Create(
		orb,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(12, 12, 12), Transparency = 1 }
	):Play()
	task.delay(0.4, function()
		if orb.Parent then
			orb:Destroy()
		end
	end)
end

function PlotService.TeleportPlayerToPlot(player: Player): (boolean, string)
	local plotInfo = PlayerPlots[player]
	if not plotInfo then
		return false, "Your plot is still loading!"
	end
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return false, "Character not ready."
	end
	root.CFrame = plotInfo.SpawnCF
	spawnTeleportBurst(plotInfo.SpawnCF.Position, Color3.fromRGB(78, 224, 255))
	return true, "Teleported to your Plot!"
end

function PlotService.TeleportPlayerToHub(player: Player): (boolean, string)
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return false, "Character not ready."
	end
	local hubCF = CFrame.lookAt(Vector3.new(0, 5.5, 96), Vector3.new(0, 6, 0))
	root.CFrame = hubCF
	spawnTeleportBurst(hubCF.Position, Color3.fromRGB(255, 214, 86))
	return true, "Teleported to Grand Colosseum!"
end

function PlotService.Init()
	local tpPlotFn = Remotes.GetFunction(Remotes.Functions.TeleportToPlot)
	tpPlotFn.OnServerInvoke = function(player: Player)
		local ok, msg = PlotService.TeleportPlayerToPlot(player)
		return { Ok = ok, Message = msg }
	end

	local tpHubFn = Remotes.GetFunction(Remotes.Functions.TeleportToHub)
	tpHubFn.OnServerInvoke = function(player: Player)
		local ok, msg = PlotService.TeleportPlayerToHub(player)
		return { Ok = ok, Message = msg }
	end

	DataService.OnProfileLoaded(claimStaticPlot)
	DataService.OnProfileUpdated(function(player: Player)
		PlotService.RefreshBeasts(player)
	end)
	Players.PlayerRemoving:Connect(releasePlot)
end

return PlotService
