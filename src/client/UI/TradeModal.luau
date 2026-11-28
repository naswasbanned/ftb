--!strict
-- Cartoon Medieval Scam-Proof Trade Modal (PRD v2.1 Step 4)
-- Shows side-by-side Beast Inspection Cards, Rarity Disparity Warning,
-- Two-Stage Ready Lock, 5-Second Safety Countdown, and Final Confirm!

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Motion = require(Shared:WaitForChild("Motion") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile
type TradeSessionView = Types.TradeSessionView
type TradeBeastPreview = Types.TradeBeastPreview

local TradeModal = {}

function TradeModal.Create(screen: any, showToast: (string) -> ())
	local currentView: TradeSessionView? = nil
	local cachedProfile: PlayerProfile? = nil

	local panel = UIHelpers.MakePanel({
		Name = "TradeModalPanel",
		Size = UDim2.fromScale(0.76, 0.80),
		Position = UDim2.fromScale(0.5, 0.48),
		MinSize = Vector2.new(580, 440),
		MaxSize = Vector2.new(760, 540),
		Title = "ROYAL TRADE PLAZA",
		Parent = screen,
	})
	panel.ZIndex = 16

	local controller = {}

	UIHelpers.MakeCloseButton(panel, function()
		Remotes.GetFunction(Remotes.Functions.TradeCancel):InvokeServer()
		controller.SetVisible(false)
	end)

	-- Rarity Disparity Warning Banner (hidden unless flagged!)
	local warnBanner = Instance.new("TextLabel")
	warnBanner.Size = UDim2.new(1, -44, 0, 26)
	warnBanner.Position = UDim2.fromOffset(22, 30)
	warnBanner.BackgroundColor3 = Theme.Color.Ribbon
	warnBanner.TextColor3 = Theme.Color.Gold
	warnBanner.Font = Theme.Font.Body
	warnBanner.TextSize = 12
	warnBanner.Visible = false
	warnBanner.ZIndex = 4
	warnBanner.Parent = panel
	UIHelpers.MakeCorner(warnBanner, 8)
	UIHelpers.MakeStroke(warnBanner, Theme.Color.Outline, 2)
	UIHelpers.OutlineText(warnBanner, 1.4)

	-- Side-by-side Offer Columns
	local columns = Instance.new("Frame")
	columns.Size = UDim2.new(1, -44, 0, 200)
	columns.Position = UDim2.fromOffset(22, 62)
	columns.BackgroundTransparency = 1
	columns.ZIndex = 3
	columns.Parent = panel

	local function makeOfferColumn(
		xScale: number,
		titleText: string
	): (Frame, TextLabel, ScrollingFrame)
		local col = Instance.new("Frame")
		col.Size = UDim2.fromScale(0.49, 1)
		col.Position = UDim2.fromScale(xScale, 0)
		col.BackgroundColor3 = Theme.Color.WoodPanelInset
		col.BorderSizePixel = 0
		col.ZIndex = 3
		col.Parent = columns
		UIHelpers.MakeCorner(col, 11)
		UIHelpers.MakeStroke(col, Theme.Color.Outline, 2.2)

		local hdr = Instance.new("TextLabel")
		hdr.Size = UDim2.new(1, -16, 0, 24)
		hdr.Position = UDim2.fromOffset(8, 4)
		hdr.BackgroundTransparency = 1
		hdr.TextColor3 = Theme.Color.Gold
		hdr.Font = Theme.Font.Body
		hdr.TextSize = 14
		hdr.TextXAlignment = Enum.TextXAlignment.Left
		hdr.Text = titleText
		hdr.ZIndex = 4
		hdr.Parent = col
		UIHelpers.OutlineText(hdr, 1.5)

		local list = Instance.new("ScrollingFrame")
		list.Size = UDim2.new(1, -14, 1, -34)
		list.Position = UDim2.fromOffset(7, 29)
		list.BackgroundTransparency = 1
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.CanvasSize = UDim2.new(0, 0, 0, 0)
		list.ScrollBarThickness = 4
		list.ZIndex = 4
		list.Parent = col

		local ll = Instance.new("UIListLayout")
		ll.Padding = UDim.new(0, 6)
		ll.Parent = list

		return col, hdr, list
	end

	local _, myHdr, myOfferList = makeOfferColumn(0, "YOUR OFFER")
	local _, partnerHdr, partnerOfferList = makeOfferColumn(0.51, "PARTNER'S OFFER")

	-- Bottom Vault Picker Strip (Tap your beasts to add/remove from offer!)
	local vaultTitle = Instance.new("TextLabel")
	vaultTitle.Size = UDim2.new(1, -44, 0, 18)
	vaultTitle.Position = UDim2.fromOffset(22, 268)
	vaultTitle.BackgroundTransparency = 1
	vaultTitle.TextColor3 = Theme.Color.TextDark
	vaultTitle.Font = Theme.Font.Body
	vaultTitle.TextSize = 12
	vaultTitle.TextXAlignment = Enum.TextXAlignment.Left
	vaultTitle.Text = "TAP YOUR BEASTS BELOW TO ADD/REMOVE (★ Special Beasts require Lv.45+)"
	vaultTitle.ZIndex = 3
	vaultTitle.Parent = panel

	local vaultScroll = Instance.new("ScrollingFrame")
	vaultScroll.Size = UDim2.new(1, -44, 1, -366)
	vaultScroll.Position = UDim2.fromOffset(22, 288)
	vaultScroll.BackgroundColor3 = Theme.Color.WoodPanelInset
	vaultScroll.BorderSizePixel = 0
	vaultScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	vaultScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	vaultScroll.ScrollingDirection = Enum.ScrollingDirection.X
	vaultScroll.ScrollBarThickness = 5
	vaultScroll.ZIndex = 3
	vaultScroll.Parent = panel
	UIHelpers.MakeCorner(vaultScroll, 10)
	UIHelpers.MakeStroke(vaultScroll, Theme.Color.Outline, 2.2)

	local vp = Instance.new("UIPadding")
	vp.PaddingLeft = UDim.new(0, 8)
	vp.PaddingTop = UDim.new(0, 8)
	vp.Parent = vaultScroll

	local vl = Instance.new("UIListLayout")
	vl.FillDirection = Enum.FillDirection.Horizontal
	vl.Padding = UDim.new(0, 8)
	vl.Parent = vaultScroll

	-- Action Buttons Row (Lock Offer / 5s Countdown / Final Confirm / Cancel)
	local readyBtn = UIHelpers.MakeButton({
		Name = "TradeReadyBtn",
		Text = "LOCK OFFER",
		Size = UDim2.new(0.42, 0, 0, 46),
		Position = UDim2.new(0, 22, 1, -66),
		Color = Theme.Color.Gold,
		TextSize = 15,
		Parent = panel,
	})

	local confirmBtn = UIHelpers.MakeButton({
		Name = "TradeConfirmBtn",
		Text = "WAITING FOR LOCKS...",
		Size = UDim2.new(0.42, 0, 0, 46),
		Position = UDim2.new(0.45, 16, 1, -66),
		Color = Theme.Color.MetalDark,
		TextSize = 14,
		Parent = panel,
	})

	local function renderPreviewCards(container: ScrollingFrame, previews: { TradeBeastPreview })
		UIHelpers.ClearChildren(container)
		if #previews == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, -8, 0, 36)
			empty.BackgroundTransparency = 1
			empty.TextColor3 = Theme.Color.WoodLight
			empty.Font = Theme.Font.Body
			empty.TextSize = 12
			empty.Text = "No beasts offered yet."
			empty.ZIndex = 4
			empty.Parent = container
			return
		end
		for _, prev in previews do
			local card = UIHelpers.MakeWoodCard(
				container,
				64,
				if prev.IsSpecial then Theme.Color.Gold else Theme.Color.Energy,
				prev.IsSpecial
			)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -24, 1, -6)
			lbl.Position = UDim2.fromOffset(18, 3)
			lbl.BackgroundTransparency = 1
			lbl.TextColor3 = Theme.Color.Cream
			lbl.Font = Theme.Font.Body
			lbl.TextSize = 11
			lbl.TextWrapped = true
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = string.format(
				"%s%s [%s] Lv.%d (Stage %d)\nHP %.0f • ATK %.0f • DEF %.0f • SPD %.0f  |  %s",
				if prev.IsSpecial then "★ " else "",
				prev.Name,
				prev.Element,
				prev.Level,
				prev.Stage,
				prev.Stats.HP,
				prev.Stats.ATK,
				prev.Stats.DEF,
				prev.Stats.SPD,
				table.concat(prev.MoveNames, ", ")
			)
			lbl.ZIndex = 5
			lbl.Parent = card
		end
	end

	function controller.Refresh(view: TradeSessionView?, profile: PlayerProfile?)
		currentView = view or currentView
		cachedProfile = profile or cachedProfile
		local v = currentView
		if not v then
			return
		end

		if v.RarityWarning then
			warnBanner.Visible = true
			warnBanner.Text = v.RarityWarning
		else
			warnBanner.Visible = false
		end

		myHdr.Text =
			string.format("YOUR OFFER %s", if v.MyOffer.Ready then "[LOCKED]" else "[Editing]")
		partnerHdr.Text = string.format(
			"%s %s",
			string.upper(v.PartnerName),
			if v.PartnerOffer.Ready then "[LOCKED]" else "[Editing]"
		)

		renderPreviewCards(myOfferList, v.MyPreviews)
		renderPreviewCards(partnerOfferList, v.PartnerPreviews)

		readyBtn.Text = if v.MyOffer.Ready then "UNLOCK OFFER" else "LOCK OFFER (STAGE 1)"
		local rCol = if v.MyOffer.Ready then Theme.Color.WoodMid else Theme.Color.Gold
		readyBtn.BackgroundColor3 = rCol
		readyBtn:SetAttribute("BaseColor", rCol)

		if v.Phase == "Countdown" then
			confirmBtn.Text = string.format("SAFETY WAIT: %ds...", v.CountdownSecondsLeft)
			confirmBtn.BackgroundColor3 = Theme.Color.MetalDark
			confirmBtn:SetAttribute("BaseColor", Theme.Color.MetalDark)
		elseif v.Phase == "ReadyToConfirm" then
			confirmBtn.Text = if v.MyOffer.Confirmed
				then "CONFIRMED! WAITING..."
				else "CONFIRM TRADE!"
			local cCol = if v.MyOffer.Confirmed then Theme.Color.Energy else Theme.Color.Leaf
			confirmBtn.BackgroundColor3 = cCol
			confirmBtn:SetAttribute("BaseColor", cCol)
		else
			confirmBtn.Text = "BOTH MUST LOCK FIRST"
			confirmBtn.BackgroundColor3 = Theme.Color.MetalDark
			confirmBtn:SetAttribute("BaseColor", Theme.Color.MetalDark)
		end

		UIHelpers.ClearChildren(vaultScroll)
		if cachedProfile then
			local offeredSet: { [string]: boolean } = {}
			for _, uid in v.MyOffer.BeastUids do
				offeredSet[uid] = true
			end
			for _, beast in UIHelpers.GetSortedOwnedBeasts(cachedProfile) do
				local sp = Beasts.Species[beast.SpeciesId]
				local inOffer = offeredSet[beast.Uid] == true
				local lockedSpecial = sp.IsSpecial
					and beast.Level < Beasts.SPECIAL_BEAST_TRADE_MIN_LEVEL
				local btn = UIHelpers.MakeButton({
					Name = "TrBeast_" .. beast.Uid,
					Text = string.format(
						"%s%s\nLv.%d [%s]\n%s",
						if sp.IsSpecial then "★ " else "",
						beast.Nickname or sp.Name,
						beast.Level,
						sp.Element,
						if lockedSpecial
							then "LOCKED (<Lv.45)"
							elseif inOffer then "IN OFFER ✓"
							else "Tap to Add"
					),
					Size = UDim2.fromOffset(136, 78),
					Color = if lockedSpecial
						then Theme.Color.MetalDark
						elseif inOffer then Theme.Color.Leaf
						else Theme.Color.WoodDark,
					TextSize = 11,
					CornerRadius = 9,
					Parent = vaultScroll,
				})
				btn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.TradeToggleBeast)
						:InvokeServer(beast.Uid)
					if res and not res.Ok then
						Motion.ShakeHorizontal(btn)
						if res.Message then
							showToast(res.Message)
						end
					end
				end)
			end
		end
	end

	readyBtn.MouseButton1Click:Connect(function()
		local res = Remotes.GetFunction(Remotes.Functions.TradeToggleReady):InvokeServer()
		if res and res.Message then
			showToast(res.Message)
		end
	end)

	confirmBtn.MouseButton1Click:Connect(function()
		local res = Remotes.GetFunction(Remotes.Functions.TradeFinalConfirm):InvokeServer()
		if res and not res.Ok then
			Motion.ShakeHorizontal(confirmBtn)
		end
		if res and res.Message then
			showToast(res.Message)
		end
	end)

	function controller.Open(view: TradeSessionView, profile: PlayerProfile?)
		controller.SetVisible(true)
		controller.Refresh(view, profile)
	end

	function controller.SetVisible(visible: boolean)
		if visible then
			UIHelpers.AnimateOpen(panel)
		else
			UIHelpers.AnimateClose(panel)
			currentView = nil
		end
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	return controller
end

return TradeModal
