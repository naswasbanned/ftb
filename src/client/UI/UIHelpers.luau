--!strict
-- Cartoon Medieval UI Component Factory (per design.md §2.1, §3, §4, §5 & §9)
-- Single factory for Panel, TitlePlaque, CloseButton, PillButton, CurrencyPill, StatBar, Ribbon, ShopAwning & Toast.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Assets = require(Shared:WaitForChild("Assets") :: ModuleScript)
local Motion = require(Shared:WaitForChild("Motion") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile
type BeastInstance = Types.BeastInstance

local UIHelpers = {}

-- Expose Cartoon Medieval palette cleanly (all colors sourced from Theme.luau!)
UIHelpers.Theme = {
	BgDeep = Theme.Color.BgDeep,
	WoodLight = Theme.Color.WoodLight,
	WoodMid = Theme.Color.WoodMid,
	WoodDark = Theme.Color.WoodDark,
	WoodPanelInset = Theme.Color.WoodPanelInset,
	Outline = Theme.Color.Outline,
	Gold = Theme.Color.Gold,
	GoldShadow = Theme.Color.GoldShadow,
	Ribbon = Theme.Color.Ribbon,
	RibbonDark = Theme.Color.RibbonDark,
	Leaf = Theme.Color.Leaf,
	LeafDark = Theme.Color.LeafDark,
	Metal = Theme.Color.Metal,
	MetalDark = Theme.Color.MetalDark,
	Cream = Theme.Color.Cream,
	TextDark = Theme.Color.TextDark,
	Health = Theme.Color.Health,
	Energy = Theme.Color.Energy,
	Shield = Theme.Color.Shield,
	Danger = Theme.Color.Danger,
	Success = Theme.Color.Success,
	-- Friendly aliases so existing screen code stays clean and Theme-driven
	Emerald = Theme.Color.Leaf,
	Sky = Theme.Color.Energy,
	Crimson = Theme.Color.Ribbon,
	Amber = Theme.Color.GoldShadow,
	Violet = Theme.Rarity.Epic,
	TextMain = Theme.Color.Cream,
	TextMuted = Theme.Color.WoodLight,
	BorderSubtle = Theme.Color.WoodMid,
	BgCard = Theme.Color.WoodDark,
	BgCardLight = Theme.Color.WoodMid,
}

UIHelpers.Rarity = Theme.Rarity
UIHelpers.Font = Theme.Font

function UIHelpers.MakeCorner(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

function UIHelpers.MakeStroke(
	parent: Instance,
	color: Color3?,
	thickness: number?,
	transparency: number?
): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Color.Outline
	s.Thickness = thickness or Theme.Stroke.Panel
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UIHelpers.OutlineText(label: TextLabel | TextButton, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = Theme.Color.Outline
	s.Thickness = thickness or Theme.Stroke.Label
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = label
	return s
end

function UIHelpers.ApplyGoldTitle(label: TextLabel)
	label.Font = Theme.Font.Title
	label.TextColor3 = Color3.new(1, 1, 1)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Theme.Color.Gold, Theme.Color.GoldShadow)
	grad.Rotation = 90
	grad.Parent = label
	UIHelpers.OutlineText(label, Theme.Stroke.Title)
end

function UIHelpers.MakeGradient(
	parent: Instance,
	topColor: Color3,
	bottomColor: Color3,
	rotation: number?
): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(topColor, bottomColor)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

function UIHelpers.Lighten(color: Color3, amount: number): Color3
	return Color3.new(
		math.clamp(color.R + amount, 0, 1),
		math.clamp(color.G + amount, 0, 1),
		math.clamp(color.B + amount, 0, 1)
	)
end

function UIHelpers.Darken(color: Color3, amount: number): Color3
	return Color3.new(
		math.clamp(color.R - amount, 0, 1),
		math.clamp(color.G - amount, 0, 1),
		math.clamp(color.B - amount, 0, 1)
	)
end

-- Responsive Viewport UIScale wrapper (design.md §5.1 — mobile, tablet & desktop parity)
-- Keeps the root container pinned 100% edge-to-edge while scaling px elements proportionally!
function UIHelpers.CreateResponsiveRoot(screen: ScreenGui): Frame
	local root = Instance.new("Frame")
	root.Name = "ResponsiveRoot"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = screen

	local scale = Instance.new("UIScale")
	scale.Name = "ResponsiveScale"
	scale.Scale = 1
	scale.Parent = root

	local function refresh()
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		if vp.X <= 0 or vp.Y <= 0 then
			return
		end
		local s = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.62, 1.15)
		scale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end

	local cam = Workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
	end
	refresh()
	return root
end

-- Decorative Metal Corner Bracket + Rivet (design.md §2.1 & §5.3)
local function addCornerMetalAndLeaf(panel: Frame, isLeft: boolean, isTop: boolean)
	local ax = if isLeft then 0 else 1
	local ay = if isTop then 0 else 1
	local xOff = if isLeft then -3 else 3
	local yOff = if isTop then -3 else 3

	local bracket = Instance.new("Frame")
	bracket.Name = "MetalBracket"
	bracket.AnchorPoint = Vector2.new(ax, ay)
	bracket.Size = UDim2.fromOffset(22, 22)
	bracket.Position = UDim2.new(ax, xOff, ay, yOff)
	bracket.BackgroundColor3 = Theme.Color.Metal
	bracket.BorderSizePixel = 0
	bracket.ZIndex = 4
	bracket.Parent = panel
	UIHelpers.MakeCorner(bracket, 6)
	UIHelpers.MakeStroke(bracket, Theme.Color.Outline, 2)

	local rivet = Instance.new("Frame")
	rivet.AnchorPoint = Vector2.new(0.5, 0.5)
	rivet.Size = UDim2.fromOffset(8, 8)
	rivet.Position = UDim2.fromScale(0.5, 0.5)
	rivet.BackgroundColor3 = Theme.Color.MetalDark
	rivet.BorderSizePixel = 0
	rivet.ZIndex = 5
	rivet.Parent = bracket
	UIHelpers.MakeCorner(rivet, 4)

	-- Cartoon Leaf Sprig tucked beside the corner bracket!
	local leafA = Instance.new("Frame")
	leafA.Name = "LeafSprigA"
	leafA.AnchorPoint = Vector2.new(0.5, 0.5)
	leafA.Size = UDim2.fromOffset(18, 9)
	leafA.Position = UDim2.new(ax, if isLeft then 18 else -18, ay, if isTop then -4 else 4)
	leafA.Rotation = if isLeft == isTop then -24 else 24
	leafA.BackgroundColor3 = Theme.Color.Leaf
	leafA.BorderSizePixel = 0
	leafA.ZIndex = 3
	leafA.Parent = panel
	UIHelpers.MakeCorner(leafA, 6)
	UIHelpers.MakeStroke(leafA, Theme.Color.Outline, 1.8)

	local leafB = Instance.new("Frame")
	leafB.Name = "LeafSprigB"
	leafB.AnchorPoint = Vector2.new(0.5, 0.5)
	leafB.Size = UDim2.fromOffset(14, 8)
	leafB.Position = UDim2.new(ax, if isLeft then -4 else 4, ay, if isTop then 18 else -18)
	leafB.Rotation = if isLeft == isTop then 68 else -68
	leafB.BackgroundColor3 = Theme.Color.LeafDark
	leafB.BorderSizePixel = 0
	leafB.ZIndex = 3
	leafB.Parent = panel
	UIHelpers.MakeCorner(leafB, 5)
	UIHelpers.MakeStroke(leafB, Theme.Color.Outline, 1.6)
end

-- Cartoon Medieval Red-and-White Striped Shop Awning (Phase B custom image with procedural fallback!)
local function addShopAwning(panel: Frame)
	if Assets.UI.ShopAwning then
		local img = Instance.new("ImageLabel")
		img.Name = "ShopAwning"
		img.Size = UDim2.new(1, 22, 0, 56)
		img.AnchorPoint = Vector2.new(0.5, 0)
		img.Position = UDim2.new(0.5, 0, 0, -24)
		img.BackgroundTransparency = 1
		img.Image = Assets.UI.ShopAwning
		img.ScaleType = Enum.ScaleType.Stretch
		img.ZIndex = 6
		img.Parent = panel
		return
	end

	local awning = Instance.new("Frame")
	awning.Name = "ShopAwning"
	awning.Size = UDim2.new(1, 14, 0, 32)
	awning.AnchorPoint = Vector2.new(0.5, 0)
	awning.Position = UDim2.new(0.5, 0, 0, -14)
	awning.BackgroundTransparency = 1
	awning.ZIndex = 6
	awning.Parent = panel

	local stripes = 8
	for i = 0, stripes - 1 do
		local stripe = Instance.new("Frame")
		stripe.Size = UDim2.new(1 / stripes, 2, 1, 0)
		stripe.Position = UDim2.fromScale(i / stripes, 0)
		stripe.BackgroundColor3 = if i % 2 == 0 then Theme.Color.Ribbon else Theme.Color.Cream
		stripe.BorderSizePixel = 0
		stripe.ZIndex = 6
		stripe.Parent = awning
		UIHelpers.MakeCorner(stripe, 10)
		UIHelpers.MakeStroke(stripe, Theme.Color.Outline, 2.2)

		local shadow = Instance.new("Frame")
		shadow.Size = UDim2.new(1, 0, 0, 6)
		shadow.Position = UDim2.new(0, 0, 1, -6)
		shadow.BackgroundColor3 = if i % 2 == 0
			then Theme.Color.RibbonDark
			else Theme.Color.WoodLight
		shadow.BorderSizePixel = 0
		shadow.ZIndex = 6
		shadow.Parent = stripe
		UIHelpers.MakeCorner(shadow, 6)
	end
end

-- Reusable Medieval Title Plaque straddling the top edge of a Panel!
function UIHelpers.AddTitlePlaque(panel: Frame, titleText: string, yOffset: number?): Frame
	local plaque = Instance.new("Frame")
	plaque.Name = "TitlePlaque"
	plaque.AnchorPoint = Vector2.new(0.5, 0.5)
	plaque.Size = UDim2.fromOffset(330, 44)
	plaque.Position = UDim2.new(0.5, 0, 0, yOffset or 2)
	plaque.BackgroundColor3 = Theme.Color.WoodMid
	plaque.BorderSizePixel = 0
	plaque.ZIndex = 8
	plaque.Parent = panel
	UIHelpers.MakeCorner(plaque, 12)
	UIHelpers.MakeGradient(plaque, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(plaque, Theme.Color.Outline, 3)

	-- Metal clasps on left & right of plaque
	for _, xAnchor in { 0, 1 } do
		local clasp = Instance.new("Frame")
		clasp.AnchorPoint = Vector2.new(xAnchor, 0.5)
		clasp.Size = UDim2.fromOffset(12, 26)
		clasp.Position = UDim2.new(xAnchor, if xAnchor == 0 then -3 else 3, 0.5, 0)
		clasp.BackgroundColor3 = Theme.Color.Metal
		clasp.BorderSizePixel = 0
		clasp.ZIndex = 9
		clasp.Parent = plaque
		UIHelpers.MakeCorner(clasp, 4)
		UIHelpers.MakeStroke(clasp, Theme.Color.Outline, 2)
	end

	local lbl = Instance.new("TextLabel")
	lbl.Name = "PlaqueText"
	lbl.Size = UDim2.new(1, -24, 1, -4)
	lbl.Position = UDim2.fromOffset(12, 2)
	lbl.BackgroundTransparency = 1
	lbl.TextScaled = true
	lbl.Text = string.upper(titleText)
	lbl.ZIndex = 10
	lbl.Parent = plaque
	UIHelpers.ApplyGoldTitle(lbl)

	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 14
	tc.MaxTextSize = 24
	tc.Parent = lbl

	return plaque
end

-- Round Red Medieval Close Button pinned top-right (design.md §5.3)
function UIHelpers.MakeCloseButton(parent: Instance, onClick: () -> ()): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = "CloseButton"
	btn.AnchorPoint = Vector2.new(0.5, 0.5)
	btn.Size = UDim2.fromOffset(40, 40)
	btn.Position = UDim2.new(1, -6, 0, 6)
	btn.BackgroundColor3 = Theme.Color.Ribbon
	btn:SetAttribute("BaseColor", Theme.Color.Ribbon)
	btn.TextColor3 = Theme.Color.Cream
	btn.Font = Theme.Font.Title
	btn.TextSize = 22
	btn.Text = "X"
	btn.AutoButtonColor = false
	btn.ZIndex = 12
	btn.Parent = parent
	UIHelpers.MakeCorner(btn, 20)
	UIHelpers.MakeStroke(btn, Theme.Color.Outline, 2.8)
	UIHelpers.OutlineText(btn, 2)
	UIHelpers.AttachButtonJuice(btn, Theme.Color.Ribbon)

	btn.MouseButton1Click:Connect(onClick)
	return btn
end

-- Reusable Cartoon Medieval Ribbon Banner (design.md §2.1 & §5.3)
function UIHelpers.MakeRibbon(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	color: Color3?
): Frame
	local mainCol = color or Theme.Color.Ribbon
	local darkCol = UIHelpers.Darken(mainCol, 0.18)

	local wrap = Instance.new("Frame")
	wrap.Name = "MedievalRibbon"
	wrap.AnchorPoint = Vector2.new(0.5, 0.5)
	wrap.Size = size
	wrap.Position = position
	wrap.BackgroundTransparency = 1
	wrap.ZIndex = 12
	wrap.Parent = parent

	if Assets.UI.RibbonBanner then
		local bgImg = Instance.new("ImageLabel")
		bgImg.Name = "RibbonArt"
		bgImg.Size = UDim2.fromScale(1.18, 1.38)
		bgImg.AnchorPoint = Vector2.new(0.5, 0.5)
		bgImg.Position = UDim2.fromScale(0.5, 0.52)
		bgImg.BackgroundTransparency = 1
		bgImg.Image = Assets.UI.RibbonBanner
		bgImg.ScaleType = Enum.ScaleType.Fit
		bgImg.ZIndex = 12
		bgImg.Parent = wrap

		local lbl = Instance.new("TextLabel")
		lbl.Name = "RibbonText"
		lbl.Size = UDim2.fromScale(0.76, 0.64)
		lbl.AnchorPoint = Vector2.new(0.5, 0.5)
		lbl.Position = UDim2.fromScale(0.5, 0.48)
		lbl.BackgroundTransparency = 1
		lbl.TextScaled = true
		lbl.Text = text
		lbl.ZIndex = 13
		lbl.Parent = wrap
		UIHelpers.ApplyGoldTitle(lbl)

		local tc = Instance.new("UITextSizeConstraint")
		tc.MinTextSize = 14
		tc.MaxTextSize = 28
		tc.Parent = lbl
		return wrap
	end

	-- Left & right folded notch tails behind main banner
	for _, side in { -1, 1 } do
		local tail = Instance.new("Frame")
		tail.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
		tail.Size = UDim2.new(0, 24, 0.78, 0)
		tail.Position = UDim2.new(if side < 0 then 0 else 1, side * -6, 0.58, 0)
		tail.BackgroundColor3 = darkCol
		tail.BorderSizePixel = 0
		tail.ZIndex = 11
		tail.Parent = wrap
		UIHelpers.MakeCorner(tail, 6)
		UIHelpers.MakeStroke(tail, Theme.Color.Outline, 2.4)
	end

	local body = Instance.new("Frame")
	body.Size = UDim2.fromScale(1, 1)
	body.BackgroundColor3 = mainCol
	body.BorderSizePixel = 0
	body.ZIndex = 12
	body.Parent = wrap
	UIHelpers.MakeCorner(body, 10)
	UIHelpers.MakeStroke(body, Theme.Color.Outline, 2.8)

	local lbl = Instance.new("TextLabel")
	lbl.Name = "RibbonText"
	lbl.Size = UDim2.new(1, -16, 1, -4)
	lbl.Position = UDim2.fromOffset(8, 2)
	lbl.BackgroundTransparency = 1
	lbl.TextScaled = true
	lbl.Text = text
	lbl.ZIndex = 13
	lbl.Parent = body
	UIHelpers.ApplyGoldTitle(lbl)

	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 14
	tc.MaxTextSize = 28
	tc.Parent = lbl

	return wrap
end

-- Cartoon Medieval Wooden Plank Panel (design.md §2.1 & §5.3)
function UIHelpers.MakePanel(props: {
	Name: string,
	Size: UDim2,
	Position: UDim2,
	AnchorPoint: Vector2?,
	AccentColor: Color3?,
	Parent: Instance,
	MinSize: Vector2?,
	MaxSize: Vector2?,
	Title: string?,
	HasShopAwning: boolean?,
	Compact: boolean?,
}): Frame
	-- Outer wood frame
	local frame = Instance.new("Frame")
	frame.Name = props.Name
	frame.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
	frame.Size = props.Size
	frame.Position = props.Position
	frame.BackgroundColor3 = Theme.Color.WoodMid
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = props.Parent

	UIHelpers.MakeCorner(frame, Theme.Radius.Medium)
	UIHelpers.MakeGradient(frame, Theme.Color.WoodMid, Theme.Color.WoodDark, 90)
	UIHelpers.MakeStroke(frame, Theme.Color.Outline, Theme.Stroke.Panel)

	if props.MinSize or props.MaxSize then
		local constraint = Instance.new("UISizeConstraint")
		if props.MinSize then
			constraint.MinSize = props.MinSize
		end
		if props.MaxSize then
			constraint.MaxSize = props.MaxSize
		end
		constraint.Parent = frame
	end

	-- Inner warm parchment-wood face (or Phase B 9-Slice Carved Wood & Iron Frame!)
	if Assets.UI.PanelFrame and not props.Compact then
		frame.BackgroundTransparency = 1
		for _, ch in frame:GetChildren() do
			if ch:IsA("UIStroke") or ch:IsA("UIGradient") then
				ch:Destroy()
			end
		end
		local sliceBg = Instance.new("ImageLabel")
		sliceBg.Name = "Panel9SliceArt"
		sliceBg.Size = UDim2.fromScale(1, 1)
		sliceBg.BackgroundTransparency = 1
		sliceBg.Image = Assets.UI.PanelFrame
		sliceBg.ScaleType = Enum.ScaleType.Slice
		sliceBg.SliceCenter = Rect.new(86, 86, 426, 426)
		sliceBg.SliceScale = 0.42
		sliceBg.ZIndex = 1
		sliceBg.Parent = frame
	else
		local innerFace = Instance.new("Frame")
		innerFace.Name = "ParchmentFace"
		innerFace.Size = UDim2.new(1, -14, 1, -14)
		innerFace.Position = UDim2.fromOffset(7, 7)
		innerFace.BackgroundColor3 = Theme.Color.WoodLight
		innerFace.BorderSizePixel = 0
		innerFace.ZIndex = 1
		innerFace.Parent = frame
		UIHelpers.MakeCorner(innerFace, 10)
		UIHelpers.MakeGradient(
			innerFace,
			UIHelpers.Lighten(Theme.Color.WoodLight, 0.04),
			Theme.Color.WoodLight,
			90
		)
		UIHelpers.MakeStroke(innerFace, Theme.Color.WoodDark, 2, 0.25)
	end

	if not props.Compact and not Assets.UI.PanelFrame then
		-- Procedural corner fallback when no 9-slice art is configured
		addCornerMetalAndLeaf(frame, true, true)
		addCornerMetalAndLeaf(frame, false, true)
		addCornerMetalAndLeaf(frame, true, false)
		addCornerMetalAndLeaf(frame, false, false)
	end

	if not props.Compact then
		-- Bottom Heart/Notch Red Ribbon accent!
		local bottomRibbon = Instance.new("Frame")
		bottomRibbon.Name = "BottomHeartRibbon"
		bottomRibbon.AnchorPoint = Vector2.new(0.5, 0.5)
		bottomRibbon.Size = UDim2.fromOffset(72, 16)
		bottomRibbon.Position = UDim2.new(0.5, 0, 1, 2)
		bottomRibbon.BackgroundColor3 = Theme.Color.Ribbon
		bottomRibbon.BorderSizePixel = 0
		bottomRibbon.ZIndex = 5
		bottomRibbon.Parent = frame
		UIHelpers.MakeCorner(bottomRibbon, 8)
		UIHelpers.MakeStroke(bottomRibbon, Theme.Color.Outline, 2.2)

		local gem = Instance.new("Frame")
		gem.AnchorPoint = Vector2.new(0.5, 0.5)
		gem.Size = UDim2.fromOffset(10, 10)
		gem.Position = UDim2.fromScale(0.5, 0.5)
		gem.Rotation = 45
		gem.BackgroundColor3 = Theme.Color.Gold
		gem.BorderSizePixel = 0
		gem.ZIndex = 6
		gem.Parent = bottomRibbon
		UIHelpers.MakeStroke(gem, Theme.Color.Outline, 1.5)
	end

	if props.HasShopAwning then
		addShopAwning(frame)
	end

	if props.Title then
		UIHelpers.AddTitlePlaque(frame, props.Title, if props.HasShopAwning then 20 else 2)
	end

	local scale = Instance.new("UIScale")
	scale.Name = "AnimScale"
	scale.Scale = 1
	scale.Parent = frame

	return frame
end

function UIHelpers.AnimateOpen(frame: Frame)
	frame.Visible = true
	local scale = frame:FindFirstChild("AnimScale")
	if scale and scale:IsA("UIScale") then
		scale.Scale = 0.82
		Motion.Tween(scale, Motion.Preset.PanelOpen, { Scale = 1 })
	end
end

function UIHelpers.AnimateClose(frame: Frame)
	if not frame.Visible then
		return
	end
	local scale = frame:FindFirstChild("AnimScale")
	if scale and scale:IsA("UIScale") then
		local tw = Motion.Tween(scale, Motion.Preset.PanelClose, { Scale = 0.9 })
		tw.Completed:Once(function()
			if scale.Scale < 0.95 then
				frame.Visible = false
				scale.Scale = 1
			end
		end)
	else
		frame.Visible = false
	end
end

function UIHelpers.AttachButtonJuice(btn: GuiButton, baseColor: Color3?)
	local origColor = baseColor or btn.BackgroundColor3

	btn.MouseEnter:Connect(function()
		local currentBase = btn:GetAttribute("BaseColor")
		local base = if typeof(currentBase) == "Color3" then currentBase else origColor
		Motion.Tween(
			btn,
			Motion.Preset.ButtonHover,
			{ BackgroundColor3 = UIHelpers.Lighten(base, 0.08) }
		)
	end)
	btn.MouseLeave:Connect(function()
		local currentBase = btn:GetAttribute("BaseColor")
		local base = if typeof(currentBase) == "Color3" then currentBase else origColor
		Motion.Tween(btn, Motion.Preset.ButtonHover, { BackgroundColor3 = base })
	end)
	btn.MouseButton1Down:Connect(function()
		local currentBase = btn:GetAttribute("BaseColor")
		local base = if typeof(currentBase) == "Color3" then currentBase else origColor
		Motion.Tween(
			btn,
			Motion.Preset.ButtonPress,
			{ BackgroundColor3 = UIHelpers.Darken(base, 0.10) }
		)
	end)
	btn.MouseButton1Up:Connect(function()
		local currentBase = btn:GetAttribute("BaseColor")
		local base = if typeof(currentBase) == "Color3" then currentBase else origColor
		Motion.Tween(
			btn,
			Motion.Preset.ButtonRelease,
			{ BackgroundColor3 = UIHelpers.Lighten(base, 0.06) }
		)
	end)
end

-- Cartoon Medieval Pill Button (NEVER puts UIGradient directly on TextButton so text stays 100% crisp!)
function UIHelpers.MakeButton(props: {
	Name: string,
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	Color: Color3?,
	TextColor: Color3?,
	TextSize: number?,
	CornerRadius: number?,
	NoJuice: boolean?,
	ZIndex: number?,
	Parent: Instance,
}): TextButton
	local fillCol = props.Color or Theme.Color.Cream
	local isLightBg = (fillCol.R * 0.299 + fillCol.G * 0.587 + fillCol.B * 0.114) > 0.72

	local btn = Instance.new("TextButton")
	btn.Name = props.Name
	btn.Text = props.Text
	btn.Size = props.Size
	if props.Position then
		btn.Position = props.Position
	end
	if props.AnchorPoint then
		btn.AnchorPoint = props.AnchorPoint
	end
	btn.BackgroundColor3 = fillCol
	btn:SetAttribute("BaseColor", fillCol)
	btn.BorderSizePixel = 0
	btn.TextColor3 = props.TextColor
		or (if isLightBg then Theme.Color.TextDark else Theme.Color.Cream)
	btn.Font = Theme.Font.Body
	btn.TextSize = props.TextSize or 15
	btn.TextWrapped = true
	btn.AutoButtonColor = false
	btn.ClipsDescendants = true
	btn.ZIndex = props.ZIndex or 4
	btn.Parent = props.Parent

	UIHelpers.MakeCorner(btn, props.CornerRadius or 11)
	UIHelpers.MakeStroke(btn, Theme.Color.Outline, 2.4)

	if not isLightBg then
		UIHelpers.OutlineText(btn, 1.6)
	end

	-- Soft top cartoon highlight band (flat cel highlight per design.md §2.1)
	local sheen = Instance.new("Frame")
	sheen.Name = "CelHighlight"
	sheen.Size = UDim2.new(1, -8, 0.36, 0)
	sheen.Position = UDim2.fromOffset(4, 3)
	sheen.BackgroundColor3 = Color3.new(1, 1, 1)
	sheen.BackgroundTransparency = 0.84
	sheen.BorderSizePixel = 0
	sheen.ZIndex = btn.ZIndex
	sheen.Parent = btn
	UIHelpers.MakeCorner(sheen, 7)

	if not props.NoJuice then
		UIHelpers.AttachButtonJuice(btn, fillCol)
	end
	return btn
end

-- Cartoon Medieval Wood-Framed Stat/Progress Bar (design.md §5.3)
function UIHelpers.MakeProgressBar(
	parent: Instance,
	size: UDim2,
	position: UDim2,
	ratio: number,
	fillColor: Color3,
	labelText: string
): Frame
	local bg = Instance.new("Frame")
	bg.Size = size
	bg.Position = position
	bg.BackgroundColor3 = Theme.Color.WoodDark
	bg.BorderSizePixel = 0
	bg.ZIndex = 3
	bg.Parent = parent
	UIHelpers.MakeCorner(bg, 8)
	UIHelpers.MakeStroke(bg, Theme.Color.Outline, 2)

	local clamped = math.clamp(ratio, 0, 1)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(clamped, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.ZIndex = 4
	fill.Parent = bg
	UIHelpers.MakeCorner(fill, 7)
	UIHelpers.MakeGradient(
		fill,
		UIHelpers.Lighten(fillColor, 0.14),
		UIHelpers.Darken(fillColor, 0.08),
		90
	)

	-- Top glossy cel strip on fill
	if clamped > 0.04 then
		local gloss = Instance.new("Frame")
		gloss.Size = UDim2.new(1, -6, 0.35, 0)
		gloss.Position = UDim2.fromOffset(3, 2)
		gloss.BackgroundColor3 = Color3.new(1, 1, 1)
		gloss.BackgroundTransparency = 0.72
		gloss.BorderSizePixel = 0
		gloss.ZIndex = 5
		gloss.Parent = fill
		UIHelpers.MakeCorner(gloss, 4)
	end

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Theme.Color.Cream
	lbl.Font = Theme.Font.Body
	lbl.TextSize = 12
	lbl.Text = labelText
	lbl.ZIndex = 6
	lbl.Parent = bg
	if labelText ~= "" then
		UIHelpers.OutlineText(lbl, 1.6)
	end

	return bg
end

-- Cartoon Medieval Currency Pill (Round emblem overlapping left of WoodDark pill — design.md §2.1 & §5.3)
function UIHelpers.MakeBadgeChip(
	parent: Instance,
	name: string,
	size: UDim2,
	accent: Color3,
	text: string,
	glyph: string?
): (Frame, TextLabel)
	local chip = Instance.new("Frame")
	chip.Name = name
	chip.Size = size
	chip.BackgroundColor3 = Theme.Color.WoodDark
	chip.BorderSizePixel = 0
	chip.Parent = parent
	UIHelpers.MakeCorner(chip, 14)
	UIHelpers.MakeGradient(chip, Theme.Color.WoodDark, Theme.Color.WoodPanelInset, 90)
	UIHelpers.MakeStroke(chip, Theme.Color.Outline, 2.6)

	local iconAsset: string? = if glyph == "C"
		then Assets.UI.CoinIcon
		elseif glyph == "★" then Assets.UI.CatalystIcon
		else nil

	if iconAsset then
		local iconImg = Instance.new("ImageLabel")
		iconImg.Name = "EmblemIcon"
		iconImg.AnchorPoint = Vector2.new(0, 0.5)
		iconImg.Size = UDim2.fromOffset(34, 34)
		iconImg.Position = UDim2.new(0, 3, 0.5, 0)
		iconImg.BackgroundTransparency = 1
		iconImg.Image = iconAsset
		iconImg.ScaleType = Enum.ScaleType.Fit
		iconImg.ZIndex = 4
		iconImg.Parent = chip
	else
		local badge = Instance.new("Frame")
		badge.Name = "Emblem"
		badge.AnchorPoint = Vector2.new(0, 0.5)
		badge.Size = UDim2.fromOffset(30, 30)
		badge.Position = UDim2.new(0, 4, 0.5, 0)
		badge.BackgroundColor3 = accent
		badge.BorderSizePixel = 0
		badge.ZIndex = 3
		badge.Parent = chip
		UIHelpers.MakeCorner(badge, 15)
		UIHelpers.MakeStroke(badge, Theme.Color.Outline, 2.2)

		local glyphLbl = Instance.new("TextLabel")
		glyphLbl.Size = UDim2.fromScale(1, 1)
		glyphLbl.BackgroundTransparency = 1
		glyphLbl.TextColor3 = Theme.Color.Cream
		glyphLbl.Font = Theme.Font.Title
		glyphLbl.TextSize = 14
		glyphLbl.Text = glyph or "★"
		glyphLbl.ZIndex = 4
		glyphLbl.Parent = badge
		UIHelpers.OutlineText(glyphLbl, 1.5)
	end

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -44, 1, 0)
	lbl.Position = UDim2.fromOffset(40, 0)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Theme.Color.Cream
	lbl.Font = Theme.Font.Body
	lbl.TextSize = 14
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = text
	lbl.ZIndex = 3
	lbl.Parent = chip
	UIHelpers.OutlineText(lbl, 1.6)

	return chip, lbl
end

-- Wooden Item/Beast Plaque Card with Rarity Border & Corner Gem (design.md §3.2 & §5.3)
function UIHelpers.MakeWoodCard(
	parent: Instance,
	height: number,
	accentColor: Color3,
	showRarityGem: boolean?
): Frame
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -4, 0, height)
	card.BackgroundColor3 = Theme.Color.WoodDark
	card.BorderSizePixel = 0
	card.ZIndex = 3
	card.Parent = parent
	UIHelpers.MakeCorner(card, 11)
	UIHelpers.MakeGradient(card, Theme.Color.WoodDark, Theme.Color.WoodPanelInset, 90)
	UIHelpers.MakeStroke(card, Theme.Color.Outline, 2.2)

	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 7, 1, -12)
	stripe.Position = UDim2.fromOffset(6, 6)
	stripe.BackgroundColor3 = accentColor
	stripe.BorderSizePixel = 0
	stripe.ZIndex = 4
	stripe.Parent = card
	UIHelpers.MakeCorner(stripe, 4)
	UIHelpers.MakeStroke(stripe, Theme.Color.Outline, 1.4)

	if showRarityGem then
		local gem = Instance.new("Frame")
		gem.Size = UDim2.fromOffset(10, 10)
		gem.Position = UDim2.fromOffset(5, 5)
		gem.Rotation = 45
		gem.BackgroundColor3 = accentColor
		gem.BorderSizePixel = 0
		gem.ZIndex = 5
		gem.Parent = card
		UIHelpers.MakeStroke(gem, Theme.Color.Outline, 1.4)
	end

	return card
end

function UIHelpers.ClearChildren(container: Instance)
	for _, child in container:GetChildren() do
		if
			not child:IsA("UIListLayout")
			and not child:IsA("UIGridLayout")
			and not child:IsA("UIPadding")
			and not child:IsA("UICorner")
			and not child:IsA("UIStroke")
			and not child:IsA("UIGradient")
			and not child:IsA("UIScale")
			and not child:IsA("UISizeConstraint")
		then
			child:Destroy()
		end
	end
end

function UIHelpers.GetSortedOwnedBeasts(data: PlayerProfile): { BeastInstance }
	local list: { BeastInstance } = {}
	for _, beast in data.Beasts do
		table.insert(list, beast)
	end
	table.sort(list, function(a, b)
		if a.Level ~= b.Level then
			return a.Level > b.Level
		end
		return a.SpeciesId < b.SpeciesId
	end)
	return list
end

function UIHelpers.FindInList(list: { string }, value: string): number?
	for i, v in list do
		if v == value then
			return i
		end
	end
	return nil
end

return UIHelpers
