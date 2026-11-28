--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local ShopCatalog = require(Shared:WaitForChild("Data"):WaitForChild("ShopCatalog") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local BeastModelBuilder =
	require(Shared:WaitForChild("Visuals"):WaitForChild("BeastModelBuilder") :: ModuleScript)

local DataService = require("./DataService")
local EggService = require("./EggService")

type PlayerProfile = Types.PlayerProfile
type BeastInstance = Types.BeastInstance

local PlotService = {}

type SpawnedBeastEntry = {
	Model: Model,
	Signature: string,
	Stroke: UIStroke?,
	TitleLbl: TextLabel?,
	BarFill: Frame?,
	XpLbl: TextLabel?,
	HintLbl: TextLabel?,
}

type ClaimedPlot = {
	SlotIndex: number,
	PadModel: Model,
	DynamicBeastsFolder: Folder,
	DynamicPensFolder: Folder,
	PenAnchors: { [number]: BasePart },
	EggPad: BasePart?,
	FieldCenterCF: CFrame,
	SpawnCF: CFrame,
	LastUnlockedPens: number,
	LastEggKey: string,
	ActiveEggPart: BasePart?,
	SpawnedBeasts: { [string]: SpawnedBeastEntry },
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

local function makeFencePart(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	parent: Instance
)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.Anchored = true
	p.CanCollide = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Dynamically renders sandy pen floor + wooden fences on unlocked Pens 4..9 (only when UnlockedPens changes!)
local function refreshUnlockedPenVisuals(plotInfo: ClaimedPlot, unlockedPens: number)
	if plotInfo.LastUnlockedPens == unlockedPens then
		return
	end
	plotInfo.LastUnlockedPens = unlockedPens
	plotInfo.DynamicPensFolder:ClearAllChildren()
	for penIdx = 4, math.min(9, unlockedPens) do
		local anchor = plotInfo.PenAnchors[penIdx]
		if not anchor then
			continue
		end
		local penCF = anchor.CFrame
		makeFencePart(
			"UnlockedFloor_" .. penIdx,
			Vector3.new(12.8, 0.78, 10.8),
			penCF * CFrame.new(0, 0.06, 0),
			Color3.fromRGB(224, 198, 148),
			Enum.Material.Sand,
			plotInfo.DynamicPensFolder
		)
		local fc = Theme.Color.WoodDark
		makeFencePart(
			"FenceN_" .. penIdx,
			Vector3.new(11.8, 2.2, 0.8),
			penCF * CFrame.new(0, 1.3, -5.5),
			fc,
			Enum.Material.WoodPlanks,
			plotInfo.DynamicPensFolder
		)
		makeFencePart(
			"FenceS_" .. penIdx,
			Vector3.new(11.8, 2.2, 0.8),
			penCF * CFrame.new(0, 1.3, 5.5),
			fc,
			Enum.Material.WoodPlanks,
			plotInfo.DynamicPensFolder
		)
		makeFencePart(
			"FenceW_" .. penIdx,
			Vector3.new(0.8, 2.2, 9.8),
			penCF * CFrame.new(-6.5, 1.3, 0),
			fc,
			Enum.Material.WoodPlanks,
			plotInfo.DynamicPensFolder
		)
		makeFencePart(
			"FenceE_" .. penIdx,
			Vector3.new(0.8, 2.2, 9.8),
			penCF * CFrame.new(6.5, 1.3, 0),
			fc,
			Enum.Material.WoodPlanks,
			plotInfo.DynamicPensFolder
		)
		for _, cx in { -6.5, 6.5 } do
			for _, cz in { -5.5, 5.5 } do
				makeFencePart(
					"FenceCorner_" .. penIdx,
					Vector3.new(1.2, 2.8, 1.2),
					penCF * CFrame.new(cx, 1.6, cz),
					Theme.Color.MetalDark,
					Enum.Material.SmoothPlastic,
					plotInfo.DynamicPensFolder
				)
			end
		end
	end
end

-- Spawns or updates the player's incubating 3D Egg right on EggHatchPad (only rebuilds when ActiveEgg changes!)
local function refreshActiveEggVisual(
	owner: Player,
	plotInfo: ClaimedPlot,
	activeEgg: Types.ActiveEggState?
)
	local eggKey = if activeEgg
		then string.format("%s|%d", activeEgg.EggId, activeEgg.ReadyAtTimestamp)
		else ""
	if plotInfo.LastEggKey == eggKey then
		return
	end
	plotInfo.LastEggKey = eggKey

	if plotInfo.ActiveEggPart then
		plotInfo.ActiveEggPart:Destroy()
		plotInfo.ActiveEggPart = nil
	end

	if not activeEgg or not plotInfo.EggPad then
		return
	end
	local eggDef = ShopCatalog.Eggs[activeEgg.EggId]
	if not eggDef then
		return
	end

	local eggPart = Instance.new("Part")
	eggPart.Name = "ActiveHatchingEgg"
	eggPart.Shape = Enum.PartType.Ball
	eggPart.Size = Vector3.new(3.6, 4.6, 3.6)
	eggPart.CFrame = plotInfo.EggPad.CFrame * CFrame.new(0, 2.6, 0)
	eggPart.Color = Color3.fromRGB(eggDef.Color[1], eggDef.Color[2], eggDef.Color[3])
	eggPart.Material = Enum.Material.SmoothPlastic
	eggPart.Anchored = true
	eggPart.CanCollide = false
	eggPart.Parent = plotInfo.DynamicBeastsFolder
	plotInfo.ActiveEggPart = eggPart

	local cd = Instance.new("ClickDetector")
	cd.MaxActivationDistance = 42
	cd.Parent = eggPart
	cd.MouseClick:Connect(function(clickingPlayer: Player)
		if clickingPlayer == owner then
			local ok, msg = EggService.HatchEgg(clickingPlayer)
			if not ok then
				Remotes.GetEvent(Remotes.Events.ToastMessage):FireClient(clickingPlayer, msg)
			end
		end
	end)

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(6.2, 1.8)
	bb.StudsOffset = Vector3.new(0, 4.0, 0)
	bb.MaxDistance = 32
	bb.Parent = eggPart

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
	lbl.BackgroundTransparency = 0.16
	lbl.TextColor3 = Color3.fromRGB(255, 232, 128)
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.Parent = bb

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.2, 0)
	c.Parent = lbl

	-- Update countdown label cleanly until destroyed or ready
	local readyAt = activeEgg.ReadyAtTimestamp
	task.spawn(function()
		while eggPart.Parent do
			local left = readyAt - os.time()
			if left <= 0 then
				lbl.Text = eggDef.Name .. "\nCLICK TO HATCH!"
				lbl.TextColor3 = Color3.fromRGB(92, 245, 148)
				eggPart.Material = Enum.Material.Neon
				break
			else
				lbl.Text = string.format("%s\nHatching: %ds", eggDef.Name, left)
			end
			task.wait(1)
		end
	end)
end

local function updateBeastBillboard(
	entry: SpawnedBeastEntry,
	beast: BeastInstance,
	inFeedingPen: boolean,
	catalystCount: number
)
	local species = Beasts.Species[beast.SpeciesId]
	if not species then
		return
	end
	local fullNext = Beasts.GetFullnessToNextLevel(beast.Level)
	local ratio = if beast.Level >= Beasts.MAX_BEAST_LEVEL
		then 1
		else math.clamp(beast.Fullness / math.max(1, fullNext), 0, 1)
	local nextEvo = Beasts.GetNextEvolutionLevel(beast.Stage)
	local evoCheck = Beasts.CheckEvolution(beast, catalystCount)

	if entry.Stroke then
		entry.Stroke.Color = if evoCheck.CanEvolve then Theme.Color.Gold else Theme.Color.Outline
		entry.Stroke.Thickness = if evoCheck.CanEvolve then 2.6 else 2.2
	end
	if entry.TitleLbl then
		entry.TitleLbl.Text = string.format(
			"%s [%s] Lv.%d",
			beast.Nickname or species.Name,
			species.Element,
			beast.Level
		)
	end
	if entry.BarFill then
		entry.BarFill.Size = UDim2.fromScale(ratio, 1)
	end
	if entry.XpLbl then
		entry.XpLbl.Text = if beast.Level >= Beasts.MAX_BEAST_LEVEL
			then "MAX LV.100"
			else string.format("Fullness %d / %d", beast.Fullness, fullNext)
	end
	if entry.HintLbl then
		entry.HintLbl.TextColor3 = if evoCheck.CanEvolve
			then Theme.Color.Success
			else Theme.Color.Gold
		entry.HintLbl.Text = if evoCheck.CanEvolve
			then "★ READY TO EVOLVE!"
			elseif inFeedingPen then string.format(
				"Click to Feed • Evo Lv.%s",
				tostring(nextEvo or "MAX")
			)
			else "Roaming Field"
	end
end

local function spawnPlotBeast(
	owner: Player,
	beast: BeastInstance,
	groundCF: CFrame,
	parent: Instance,
	inFeedingPen: boolean,
	catalystCount: number,
	signature: string
): SpawnedBeastEntry?
	local species = Beasts.Species[beast.SpeciesId]
	if not species then
		return nil
	end

	local beastModel, body = BeastModelBuilder.Build({
		SpeciesId = beast.SpeciesId,
		Level = beast.Level,
		Stage = beast.Stage,
		Mutations = beast.Cosmetics,
		CFrame = groundCF,
		Name = "PenBeast_" .. beast.Uid,
		Parent = parent,
		IsBattle = false,
		IsEnemy = false,
		IsRoaming = not inFeedingPen,
		BeastUid = beast.Uid,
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

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(6.2, 2.2)
	gui.StudsOffset = Vector3.new(0, 4.3, 0)
	gui.MaxDistance = 28
	gui.Parent = body

	local card = Instance.new("Frame")
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = Theme.Color.WoodDark
	card.BackgroundTransparency = 0.08
	card.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.16, 0)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Transparency = 0
	stroke.Parent = card

	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(0.92, 0.30)
	title.Position = UDim2.fromScale(0.04, 0.05)
	title.BackgroundTransparency = 1
	title.TextColor3 = Theme.Color.Cream
	title.TextStrokeColor3 = Theme.Color.Outline
	title.TextStrokeTransparency = 0.1
	title.Font = Theme.Font.Body
	title.TextScaled = true
	title.Parent = card

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.fromScale(0.88, 0.26)
	barBg.Position = UDim2.fromScale(0.06, 0.39)
	barBg.BackgroundColor3 = Theme.Color.Outline
	barBg.BorderSizePixel = 0
	barBg.Parent = card

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0.25, 0)
	barCorner.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(0, 1)
	barFill.BackgroundColor3 = Theme.Color.Gold
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.25, 0)
	fillCorner.Parent = barFill

	local xpText = Instance.new("TextLabel")
	xpText.Size = UDim2.fromScale(0.94, 0.90)
	xpText.Position = UDim2.fromScale(0.03, 0.05)
	xpText.BackgroundTransparency = 1
	xpText.TextColor3 = Theme.Color.Cream
	xpText.TextStrokeColor3 = Theme.Color.Outline
	xpText.TextStrokeTransparency = 0.1
	xpText.Font = Theme.Font.Body
	xpText.TextScaled = true
	xpText.Parent = barBg

	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.fromScale(0.92, 0.24)
	hint.Position = UDim2.fromScale(0.04, 0.70)
	hint.BackgroundTransparency = 1
	hint.TextStrokeColor3 = Theme.Color.Outline
	hint.TextStrokeTransparency = 0.1
	hint.Font = Theme.Font.Body
	hint.TextScaled = true
	hint.Parent = card

	local entry: SpawnedBeastEntry = {
		Model = beastModel,
		Signature = signature,
		Stroke = stroke,
		TitleLbl = title,
		BarFill = barFill,
		XpLbl = xpText,
		HintLbl = hint,
	}
	updateBeastBillboard(entry, beast, inFeedingPen, catalystCount)
	return entry
end

-- Diff-based RefreshBeasts: preserves existing beast models & roaming positions when only food/coins/fullness change!
function PlotService.RefreshBeasts(player: Player)
	local plotInfo = PlayerPlots[player]
	local data = DataService.GetData(player)
	if not plotInfo or not data then
		return
	end

	refreshUnlockedPenVisuals(plotInfo, data.UnlockedPens)

	local catalysts = data.EvolutionCatalysts or 0
	local desired: { [string]: { Beast: BeastInstance, CF: CFrame, InPen: boolean, Sig: string } } =
		{}
	local penned: { [string]: boolean } = {}

	for penIdx, beastUid in data.ActivePenUids do
		if penIdx <= data.UnlockedPens then
			local anchor = plotInfo.PenAnchors[penIdx]
			local beast = data.Beasts[beastUid]
			if anchor and beast then
				penned[beastUid] = true
				local groundCF = anchor.CFrame * CFrame.new(0, anchor.Size.Y * 0.5, 0)
				desired[beastUid] = {
					Beast = beast,
					CF = groundCF,
					InPen = true,
					Sig = string.format("%s|%d|pen_%d", beast.SpeciesId, beast.Stage, penIdx),
				}
			end
		end
	end

	-- Non-penned beasts roam freely in the open field (sorted by UID for deterministic slot assignment!)
	local roamUids: { string } = {}
	for uid in data.Beasts do
		if not penned[uid] then
			table.insert(roamUids, uid)
		end
	end
	table.sort(roamUids)

	for i = 1, math.min(8, #roamUids) do
		local uid = roamUids[i]
		local beast = data.Beasts[uid]
		if beast then
			local col = ((i - 1) % 4) - 1.5
			local row = math.floor((i - 1) / 4)
			local offset = Vector3.new(col * 6.5, 0, row * 7 - 2)
			desired[uid] = {
				Beast = beast,
				CF = plotInfo.FieldCenterCF * CFrame.new(offset),
				InPen = false,
				Sig = string.format("%s|%d|roam", beast.SpeciesId, beast.Stage),
			}
		end
	end

	-- 1. Remove beasts that are no longer on this plot or whose species/stage/pen changed
	for uid, existing in plotInfo.SpawnedBeasts do
		local target = desired[uid]
		if not target or target.Sig ~= existing.Signature or not existing.Model.Parent then
			if existing.Model.Parent then
				existing.Model:Destroy()
			end
			plotInfo.SpawnedBeasts[uid] = nil
		end
	end

	-- 2. Spawn new/changed beasts OR smoothly update existing beast billboards in-place (zero position reset!)
	for uid, target in desired do
		local existing = plotInfo.SpawnedBeasts[uid]
		if existing then
			updateBeastBillboard(existing, target.Beast, target.InPen, catalysts)
		else
			local created = spawnPlotBeast(
				player,
				target.Beast,
				target.CF,
				plotInfo.DynamicBeastsFolder,
				target.InPen,
				catalysts,
				target.Sig
			)
			if created then
				plotInfo.SpawnedBeasts[uid] = created
			end
		end
	end

	-- 3. Update 3D Egg on EggHatchPad only when incubating egg changes
	refreshActiveEggVisual(player, plotInfo, data.ActiveEgg)
end

-- Assign a beast into a specific Feeding Pen (or first open pen if penIndex == nil)
function PlotService.AssignPen(
	player: Player,
	beastUid: string,
	preferredPen: number?
): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	if not data.Beasts[beastUid] then
		return false, "Beast not found."
	end

	-- Clear beast from any pen it already occupies
	for idx, uid in data.ActivePenUids do
		if uid == beastUid then
			data.ActivePenUids[idx] = nil
		end
	end

	local targetPen = preferredPen
	if not targetPen then
		for i = 1, data.UnlockedPens do
			if not data.ActivePenUids[i] then
				targetPen = i
				break
			end
		end
	end

	if not targetPen then
		-- All pens full: swap into Pen 1
		targetPen = 1
	end
	targetPen = math.clamp(math.floor(targetPen), 1, data.UnlockedPens)

	data.ActivePenUids[targetPen] = beastUid
	DataService.SyncToClient(player)
	return true, string.format("Placed beast in Feeding Pen #%d!", targetPen)
end

function PlotService.RemoveFromPen(player: Player, beastUid: string): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	for idx, uid in data.ActivePenUids do
		if uid == beastUid then
			data.ActivePenUids[idx] = nil
			DataService.SyncToClient(player)
			return true, "Moved beast out to roam your Open Field!"
		end
	end
	return false, "Beast is already roaming your field."
end

-- Unlock Pens #4 and #5 with Coins (Pens 6-9 reserved for Robux Shop per PRD v2.0)
function PlotService.BuyCoinPen(player: Player): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	local bought = data.CoinPensBought or 0
	if bought >= ShopCatalog.MAX_COIN_PENS then
		return false, "All Coin Pens unlocked! Pens #6–#9 unlock in the Robux Shop."
	end

	local nextNum = bought + 1
	local cost = ShopCatalog.COIN_PEN_PRICES[nextNum] or 600
	if data.Coins < cost then
		return false,
			string.format("Need %d Coins to unlock Feeding Pen #%d!", cost, data.UnlockedPens + 1)
	end

	data.Coins -= cost
	data.CoinPensBought = nextNum
	data.UnlockedPens = math.min(9, data.UnlockedPens + 1)
	DataService.SyncToClient(player)
	return true, string.format("Unlocked Feeding Pen #%d on your Plot!", data.UnlockedPens)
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

	local pensFolder = chosenPad:FindFirstChild("UnlockedPenVisuals")
	if not pensFolder or not pensFolder:IsA("Folder") then
		local f = Instance.new("Folder")
		f.Name = "UnlockedPenVisuals"
		f.Parent = chosenPad
		pensFolder = f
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

	local eggPart = chosenPad:FindFirstChild("EggHatchPad")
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
		DynamicPensFolder = pensFolder :: Folder,
		PenAnchors = penAnchors,
		EggPad = if eggPart and eggPart:IsA("BasePart") then eggPart else nil,
		FieldCenterCF = fieldCF,
		SpawnCF = spawnCF,
		LastUnlockedPens = -1,
		LastEggKey = "",
		ActiveEggPart = nil,
		SpawnedBeasts = {},
	}

	updateOwnerSign(chosenPad, player.Name .. "'s Field")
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
		plotInfo.DynamicPensFolder:ClearAllChildren()
		updateOwnerSign(plotInfo.PadModel, string.format("Available Plot #%d", plotInfo.SlotIndex))
		PlayerPlots[player] = nil
	end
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

	local assignFn = Remotes.GetFunction(Remotes.Functions.AssignPen)
	assignFn.OnServerInvoke = function(player: Player, beastUid: any, penIdx: any)
		if typeof(beastUid) ~= "string" then
			return { Ok = false, Message = "Invalid beast." }
		end
		local idx: number? = if typeof(penIdx) == "number" then penIdx else nil
		local ok, msg = PlotService.AssignPen(player, beastUid, idx)
		return { Ok = ok, Message = msg }
	end

	local removeFn = Remotes.GetFunction(Remotes.Functions.RemoveFromPen)
	removeFn.OnServerInvoke = function(player: Player, beastUid: any)
		if typeof(beastUid) ~= "string" then
			return { Ok = false, Message = "Invalid beast." }
		end
		local ok, msg = PlotService.RemoveFromPen(player, beastUid)
		return { Ok = ok, Message = msg }
	end

	local buyPenFn = Remotes.GetFunction(Remotes.Functions.BuyCoinPen)
	buyPenFn.OnServerInvoke = function(player: Player)
		local ok, msg = PlotService.BuyCoinPen(player)
		return { Ok = ok, Message = msg }
	end

	DataService.OnProfileLoaded(claimStaticPlot)
	DataService.OnProfileUpdated(function(player: Player)
		PlotService.RefreshBeasts(player)
	end)
	Players.PlayerRemoving:Connect(releasePlot)
end

return PlotService
