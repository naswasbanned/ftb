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
	FoodSpritesheet = "rbxassetid://139583335789784" :: string?, -- 1022x1022 7x7 Cartoon Medieval 49-Food Icon Atlas (146px/cell)
	GemIcon = nil :: string?,
	EnergyIcon = nil :: string?,
	HeartIcon = nil :: string?,
	StarIcon = nil :: string?,
}

Assets.FOOD_SHEET_CELL = 146
Assets.FOOD_SHEET_COLS = 7

-- 0-based atlas index for all 49 Mystery Foods (exact match to Foods.OrderedIds)
Assets.FoodIconIndex = {
	-- Common (0..9)
	crunchy_apple = 0,
	chili_nibble = 1,
	mint_cube = 2,
	zesty_lemon = 3,
	sour_shroom = 4,
	honey_turnip = 5,
	frost_radish = 6,
	volt_acorn = 7,
	bog_moss_bun = 8,
	dusk_berry = 9,
	-- Uncommon (10..19)
	shadow_plum = 10,
	spicy_skewer = 11,
	oak_rib_roast = 12,
	frost_pretzel = 13,
	spark_taffy = 14,
	swamp_jerky = 15,
	meadow_pie = 16,
	ember_biscuit = 17,
	crimson_eye_drop = 18,
	frost_spike_mint = 19,
	-- Rare (20..28)
	glacier_berry = 20,
	thunder_melon = 21,
	volcanic_sausage = 22,
	venom_truffle = 23,
	ancient_acorn_tart = 24,
	abyssal_fig = 25,
	spicy_halo_cookie = 26,
	static_fizz_candy = 27,
	golden_honey_drop = 28,
	-- Epic (29..36)
	magma_pepper = 29,
	frost_popsicle = 30,
	thorn_briar_stew = 31,
	void_shard_tart = 32,
	chaos_chili = 33,
	cursed_venom_brew = 34,
	pyro_prism_pepper = 35,
	frost_prism_gelato = 36,
	-- Legendary (37..42)
	iron_steak = 37,
	volt_jelly = 38,
	venom_fang_curry = 39,
	void_ring_candy = 40,
	volt_prism_elixir = 41,
	void_prism_ambrosia = 42,
	-- Mythic (43..46)
	void_donut = 43,
	supernova_chili = 44,
	glacial_crown_sorbet = 45,
	plague_cauldron_stew = 46,
	-- Secret (47..48)
	cosmic_truffle = 47,
	world_tree_nectar = 48,
} :: { [string]: number }

function Assets.ApplyFoodImage(img: ImageLabel, foodId: string): boolean
	local sheet = Assets.UI.FoodSpritesheet
	local idx = Assets.FoodIconIndex[foodId]
	if not sheet or idx == nil then
		return false
	end
	local col = idx % Assets.FOOD_SHEET_COLS
	local row = math.floor(idx / Assets.FOOD_SHEET_COLS)
	img.Image = sheet
	img.ImageRectOffset = Vector2.new(col * Assets.FOOD_SHEET_CELL, row * Assets.FOOD_SHEET_CELL)
	img.ImageRectSize = Vector2.new(Assets.FOOD_SHEET_CELL, Assets.FOOD_SHEET_CELL)
	img.ScaleType = Enum.ScaleType.Fit
	return true
end

Assets.VFX = {
	SlashArc = "rbxassetid://133800931185934" :: string?, -- AI-generated glowing sword slash energy streak
	MagicRuneCircle = "rbxassetid://136031119721456" :: string?, -- Luminous arcane medieval compass rune ring
	StarburstHit = "rbxassetid://118050625854356" :: string?, -- Stylized 8-point impact starburst flash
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
