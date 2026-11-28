--!strict
-- Centralized Asset ID Registry (per design.md §5.2 & §10)
-- Phase A (Procedural Cartoon Medieval): nil entries fall back cleanly to procedural styling.
-- Phase B (Art-Ready): drop uploaded rbxassetid:// strings here to swap art without touching UI code.

local Assets = {}

Assets.UI = {
	PanelFrame = nil :: string?,
	TitlePlaque = nil :: string?,
	PillButton = nil :: string?,
	RibbonBanner = nil :: string?,
	ShopAwning = nil :: string?,
	CloseIcon = nil :: string?,
	CoinIcon = nil :: string?,
	GemIcon = nil :: string?,
	EnergyIcon = nil :: string?,
	HeartIcon = nil :: string?,
	StarIcon = nil :: string?,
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
