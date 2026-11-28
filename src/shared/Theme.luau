--!strict
-- Single source of visual style truth (per design.md §3, §4 & §11.1 — Cartoon Medieval theme)

local Theme = {}

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

Theme.Color = {
	BgDeep = hex("#4A2F1B"),
	WoodLight = hex("#F2C98A"),
	WoodMid = hex("#C98A4B"),
	WoodDark = hex("#7A4A26"),
	WoodPanelInset = hex("#62391C"),
	Outline = hex("#2A140A"),
	Gold = hex("#FFD21F"),
	GoldShadow = hex("#F28B1B"),
	Ribbon = hex("#D8232A"),
	RibbonDark = hex("#8E1218"),
	Leaf = hex("#3E9B3F"),
	LeafDark = hex("#1F6B2A"),
	Metal = hex("#C9CED6"),
	MetalDark = hex("#7C8594"),
	Cream = hex("#FFF1D0"),
	TextDark = hex("#4B2A12"),
	Health = hex("#FF5C8A"),
	Energy = hex("#38C8F5"),
	Shield = hex("#AEB6C4"),
	Danger = hex("#E8412B"),
	Success = hex("#5FCB4B"),
}

Theme.Rarity = {
	Common = hex("#B8C1CC"),
	Uncommon = hex("#5FCB4B"),
	Rare = hex("#3FA2F5"),
	Epic = hex("#A55BE8"),
	Legendary = hex("#FFB020"),
	Mythic = hex("#FF4B6E"),
	Secret = hex("#38E5D8"),
}

Theme.Creature = {
	TealScale = hex("#2F8F86"),
	PlumHide = hex("#6B4468"),
	BoneIvory = hex("#EBD9A6"),
	BogGreen = hex("#93AE6B"),
	EmberBrown = hex("#B05A2E"),
	RoseRed = hex("#C8452E"),
	SparkYellow = hex("#FFE14A"),
	GhostBlue = hex("#8FD8FF"),
}

Theme.Font = {
	Title = Enum.Font.LuckiestGuy,
	Body = Enum.Font.FredokaOne,
}

Theme.Radius = {
	Small = 8,
	Medium = 14,
	Large = 22,
}

Theme.Stroke = {
	Label = 1.8,
	Title = 3,
	Panel = 3,
}

Theme.DesignResolution = Vector2.new(1920, 1080)

return Theme
