--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile
type BeastInstance = Types.BeastInstance

local UIHelpers = {}

function UIHelpers.MakeCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

function UIHelpers.MakeStroke(parent: Instance, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Parent = parent
	return s
end

function UIHelpers.MakeButton(props: {
	Name: string,
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	Color: Color3,
	TextSize: number?,
	Parent: Instance,
}): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = props.Name
	btn.Text = props.Text
	btn.Size = props.Size
	if props.Position then
		btn.Position = props.Position
	end
	btn.BackgroundColor3 = props.Color
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = props.TextSize or 14
	btn.TextWrapped = true
	btn.AutoButtonColor = true
	btn.Parent = props.Parent
	UIHelpers.MakeCorner(btn, 8)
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
	bg.BackgroundColor3 = Color3.fromRGB(34, 40, 54)
	bg.BorderSizePixel = 0
	bg.Parent = parent
	UIHelpers.MakeCorner(bg, 5)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	fill.Parent = bg
	UIHelpers.MakeCorner(fill, 5)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.Text = labelText
	lbl.Parent = bg

	return bg
end

function UIHelpers.ClearChildren(container: Instance)
	for _, child in container:GetChildren() do
		if
			not child:IsA("UIListLayout")
			and not child:IsA("UIGridLayout")
			and not child:IsA("UIPadding")
			and not child:IsA("UICorner")
			and not child:IsA("UIStroke")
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
