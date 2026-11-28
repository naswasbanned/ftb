--!strict
-- Centralized Asset ID Registry (Phase B — Live Uploaded Cartoon Medieval UI, VFX & PBR Materials!)
-- Every rbxassetid:// below was uploaded to Roblox Asset Server via Studio MCP.

local Assets = {}

Assets.UI = {
	PanelFrame = "rbxassetid://83472494274927" :: string?, -- 512x512 9-slice oak wood + iron rivets + parchment
	TitlePlaque = nil :: string?,
	PillButton = "rbxassetid://119559853024694" :: string?, -- 9-slice beveled golden medieval pill button
	RibbonBanner = "rbxassetid://74127807735001" :: string?, -- AI-generated crimson swallowtail victory ribbon
	ShopAwning = "rbxassetid://76135081169627" :: string?, -- Scalloped red-and-cream striped medieval awning
	CloseIcon = nil :: string?,
	CoinIcon = "rbxassetid://99989654893440" :: string?, -- AI-generated Cartoon Medieval Crown Gold Coin
	CatalystIcon = "rbxassetid://118646943993624" :: string?, -- Purple-and-gold Evolution Catalyst Star Gem
	GemIcon = nil :: string?,
	EnergyIcon = nil :: string?,
	HeartIcon = nil :: string?,
	StarIcon = nil :: string?,
}

Assets.VFX = {
	SlashArc = "rbxassetid://133800931185934" :: string?, -- AI-generated glowing sword slash energy streak
	MagicRuneCircle = "rbxassetid://136031119721456" :: string?, -- Luminous arcane medieval compass rune ring
	StarburstHit = "rbxassetid://118050625854356" :: string?, -- Stylized 8-point impact starburst flash
}

Assets.Materials = {
	Grass = "FTB_CleanStylizedGrass",
	Cobble = "FTB_MedievalCobble",
	WoodPlanks = "FTB_MedievalWoodPlanks",
	VolcanicBasalt = "FTB_VolcanicBasalt",
}

Assets.Audio = {
	HubMusic = nil :: string?,
	BattleMusic = nil :: string?,
	ButtonClick = nil :: string?,
	CoinTing = nil :: string?,
	StarPop = nil :: string?,
	VictoryFanfare = nil :: string?,
	FeedChomp = nil :: string?,
	EvolveHorn = nil :: string?,
}

return Assets
