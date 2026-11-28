--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile
type BeastInstance = Types.BeastInstance

local UIHelpers = {}

UIHelpers.Theme = {
	BgDeep = Color3.fromRGB(14, 18, 29),
	BgCard = Color3.fromRGB(22, 28, 44),
	BgCardLight = Color3.fromRGB(32, 40, 62),
	BorderSubtle = Color3.fromRGB(64, 78, 112),
	Gold = Color3.fromRGB(246, 194, 68),
	Emerald = Color3.fromRGB(62, 206, 128),
	Sky = Color3.fromRGB(64, 174, 255),
	Crimson = Color3.fromRGB(228, 68, 82),
	Amber = Color3.fromRGB(242, 142, 44),
	Violet = Color3.fromRGB(168, 88, 252),
	TextMain = Color3.fromRGB(246, 250, 255),
	TextMuted = Color3.fromRGB(172, 188, 218),
}

function UIHelpers.MakeCorner(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

function UIHelpers.MakeStroke(
	parent: Instance,
	color: Color3,
	thickness: number,
	transparency: number?
): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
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

function UIHelpers.MakePanel(props: {
	Name: string,
	Size: UDim2,
	Position: UDim2,
	AnchorPoint: Vector2?,
	AccentColor: Color3?,
	Parent: Instance,
	MinSize: Vector2?,
	MaxSize: Vector2?,
}): Frame
	local frame = Instance.new("Frame")
	frame.Name = props.Name
	frame.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
	frame.Size = props.Size
	frame.Position = props.Position
	frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = props.Parent

	UIHelpers.MakeCorner(frame, 16)
	UIHelpers.MakeGradient(frame, Color3.fromRGB(28, 35, 56), Color3.fromRGB(15, 19, 31), 90)
	UIHelpers.MakeStroke(frame, props.AccentColor or UIHelpers.Theme.BorderSubtle, 2)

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

	-- Top accent sheen line
	local accentBar = Instance.new("Frame")
	accentBar.Name = "TopAccent"
	accentBar.Size = UDim2.new(0.45, 0, 0, 3)
	accentBar.AnchorPoint = Vector2.new(0.5, 0)
	accentBar.Position = UDim2.fromScale(0.5, 0)
	accentBar.BackgroundColor3 = props.AccentColor or UIHelpers.Theme.Sky
	accentBar.BorderSizePixel = 0
	accentBar.Parent = frame
	UIHelpers.MakeCorner(accentBar, 2)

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
		scale.Scale = 0.88
		TweenService:Create(
			scale,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
	end
end

function UIHelpers.AnimateClose(frame: Frame)
	if not frame.Visible then
		return
	end
	local scale = frame:FindFirstChild("AnimScale")
	if scale and scale:IsA("UIScale") then
		local tw = TweenService:Create(
			scale,
			TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Scale = 0.92 }
		)
		tw:Play()
		tw.Completed:Once(function()
			if scale.Scale < 0.96 then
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
	local hoverColor = UIHelpers.Lighten(origColor, 0.08)
	local pressColor = UIHelpers.Darken(origColor, 0.08)
	local tweenInfo = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	btn.MouseEnter:Connect(function()
		local currentBase = btn:GetAttribute("BaseColor")
		local target = if typeof(currentBase) == "Color3"
			then UIHelpers.Lighten(currentBase, 0.08)
			else hoverColor
		TweenService:Create(btn, tweenInfo, { BackgroundColor3 = target }):Play()
	end)
	btn.MouseLeave:Connect(function()
		local currentBase = btn:GetAttribute("BaseColor")
		local target = if typeof(currentBase) == "Color3" then currentBase else origColor
		TweenService:Create(btn, tweenInfo, { BackgroundColor3 = target }):Play()
	end)
	btn.MouseButton1Down:Connect(function()
		local currentBase = btn:GetAttribute("BaseColor")
		local target = if typeof(currentBase) == "Color3"
			then UIHelpers.Darken(currentBase, 0.08)
			else pressColor
		TweenService
			:Create(btn, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundColor3 = target,
			})
			:Play()
	end)
	btn.MouseButton1Up:Connect(function()
		local currentBase = btn:GetAttribute("BaseColor")
		local target = if typeof(currentBase) == "Color3"
			then UIHelpers.Lighten(currentBase, 0.08)
			else hoverColor
		TweenService:Create(btn, tweenInfo, { BackgroundColor3 = target }):Play()
	end)
end

function UIHelpers.MakeButton(props: {
	Name: string,
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	Color: Color3,
	TextSize: number?,
	CornerRadius: number?,
	NoJuice: boolean?,
	Parent: Instance,
}): TextButton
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
	btn.BackgroundColor3 = props.Color
	btn:SetAttribute("BaseColor", props.Color)
	btn.BorderSizePixel = 0
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextStrokeColor3 = Color3.fromRGB(10, 14, 22)
	btn.TextStrokeTransparency = 0.55
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = props.TextSize or 14
	btn.TextWrapped = true
	btn.AutoButtonColor = false
	btn.ClipsDescendants = true
	btn.Parent = props.Parent

	UIHelpers.MakeCorner(btn, props.CornerRadius or 10)
	UIHelpers.MakeStroke(btn, UIHelpers.Lighten(props.Color, 0.24), 1.6, 0.15)

	local sheen = Instance.new("Frame")
	sheen.Name = "GlossSheen"
	sheen.Size = UDim2.fromScale(1, 0.44)
	sheen.Position = UDim2.fromScale(0, 0)
	sheen.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	sheen.BackgroundTransparency = 0.90
	sheen.BorderSizePixel = 0
	sheen.Parent = btn

	if not props.NoJuice then
		UIHelpers.AttachButtonJuice(btn)
	end
	return btn
end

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
	bg.BackgroundColor3 = Color3.fromRGB(26, 32, 48)
	bg.BorderSizePixel = 0
	bg.Parent = parent
	UIHelpers.MakeCorner(bg, 6)
	UIHelpers.MakeStroke(bg, Color3.fromRGB(52, 64, 92), 1, 0.35)

	local clamped = math.clamp(ratio, 0, 1)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(clamped, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	fill.BorderSizePixel = 0
	fill.Parent = bg
	UIHelpers.MakeCorner(fill, 6)
	UIHelpers.MakeGradient(
		fill,
		UIHelpers.Lighten(fillColor, 0.12),
		UIHelpers.Darken(fillColor, 0.1),
		90
	)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeTransparency = 0.55
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.Text = labelText
	lbl.Parent = bg

	return bg
end

function UIHelpers.MakeBadgeChip(
	parent: Instance,
	name: string,
	size: UDim2,
	accent: Color3,
	text: string
): (Frame, TextLabel)
	local chip = Instance.new("Frame")
	chip.Name = name
	chip.Size = size
	chip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	chip.BorderSizePixel = 0
	chip.Parent = parent
	UIHelpers.MakeCorner(chip, 10)
	UIHelpers.MakeGradient(chip, Color3.fromRGB(28, 35, 54), Color3.fromRGB(16, 21, 34), 90)
	UIHelpers.MakeStroke(chip, accent, 1.5, 0.25)

	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(8, 8)
	dot.AnchorPoint = Vector2.new(0, 0.5)
	dot.Position = UDim2.new(0, 10, 0.5, 0)
	dot.BackgroundColor3 = accent
	dot.BorderSizePixel = 0
	dot.Parent = chip
	UIHelpers.MakeCorner(dot, 4)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -26, 1, 0)
	lbl.Position = UDim2.fromOffset(22, 0)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = UIHelpers.Theme.TextMain
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = text
	lbl.Parent = chip

	return chip, lbl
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
