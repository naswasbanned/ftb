--!strict
-- Cartoon Medieval Colosseum & Events Hub Modal (PvE Trials | Live 3v3 PvP & Trade | Co-op Raid Lobby!)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local Motion = require(Shared:WaitForChild("Motion") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local ShopCatalog = require(Shared:WaitForChild("Data"):WaitForChild("ShopCatalog") :: ModuleScript)
local RaidCore =
	require(Shared:WaitForChild("BattleEngine"):WaitForChild("RaidCore") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local UIHelpers = require(script.Parent:WaitForChild("UIHelpers") :: ModuleScript)

type PlayerProfile = Types.PlayerProfile
type ColosseumTabId = "PvE" | "PvP" | "Raid"

local TeamSelectModal = {}

function TeamSelectModal.Create(screen: any, showToast: (string) -> ())
	local activeTab: ColosseumTabId = "PvE"
	local selectedZone = 1
	local selectedStage = 1
	local selectedBossId = RaidCore.BossOrder[1]
	local selectedUids: { string } = {}
	local cachedData: PlayerProfile? = nil

	local panel = UIHelpers.MakePanel({
		Name = "TeamSelectPanel",
		Size = UDim2.fromScale(0.70, 0.78),
		Position = UDim2.fromScale(0.5, 0.48),
		MinSize = Vector2.new(540, 440),
		MaxSize = Vector2.new(710, 530),
		Title = "COLOSSEUM & EVENTS",
		Parent = screen,
	})

	local controller = {}

	UIHelpers.MakeCloseButton(panel, function()
		controller.SetVisible(false)
	end)

	-- 3 Mode Tabs: PvE Trials | PvP & Trade | Co-op Raid
	local modeRow = Instance.new("Frame")
	modeRow.Size = UDim2.new(1, -44, 0, 36)
	modeRow.Position = UDim2.fromOffset(22, 32)
	modeRow.BackgroundTransparency = 1
	modeRow.ZIndex = 3
	modeRow.Parent = panel

	local modeLayout = Instance.new("UIListLayout")
	modeLayout.FillDirection = Enum.FillDirection.Horizontal
	modeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	modeLayout.Padding = UDim.new(0, 8)
	modeLayout.Parent = modeRow

	local contentBox = Instance.new("Frame")
	contentBox.Size = UDim2.new(1, -44, 1, -92)
	contentBox.Position = UDim2.fromOffset(22, 74)
	contentBox.BackgroundTransparency = 1
	contentBox.ZIndex = 3
	contentBox.Parent = panel

	local tabButtons: { [string]: TextButton } = {}

	local function getStageStars(profile: PlayerProfile, stageIdx: number): number
		local starsMap = profile.PvEStageStars
		if starsMap then
			local s = starsMap[tostring(stageIdx)] or (starsMap :: any)[stageIdx]
			if typeof(s) == "number" and s > 0 then
				return math.clamp(s, 1, 3)
			end
		end
		if (profile.HighestPvEStage or 0) >= stageIdx then
			return 3
		end
		return 0
	end

	local function formatStars(count: number): string
		return string.rep("★", count) .. string.rep("☆", 3 - count)
	end

	local function buildPvETab(profile: PlayerProfile)
		local highestCleared = profile.HighestPvEStage or 0
		local maxUnlocked = math.min(#Beasts.PvEStages, highestCleared + 1)

		-- 5-Zone World Map Selector Strip
		local zoneRow = Instance.new("Frame")
		zoneRow.Size = UDim2.new(1, 0, 0, 38)
		zoneRow.BackgroundTransparency = 1
		zoneRow.ZIndex = 3
		zoneRow.Parent = contentBox

		local zoneLayout = Instance.new("UIListLayout")
		zoneLayout.FillDirection = Enum.FillDirection.Horizontal
		zoneLayout.SortOrder = Enum.SortOrder.LayoutOrder
		zoneLayout.Padding = UDim.new(0, 6)
		zoneLayout.Parent = zoneRow

		for _, zone in Beasts.PvEZones do
			local zStars = 0
			for _, st in Beasts.PvEStages do
				if st.ZoneIndex == zone.Index then
					zStars += getStageStars(profile, st.Stage)
				end
			end
			local isZoneActive = (selectedZone == zone.Index)
			local zBtn = UIHelpers.MakeButton({
				Name = "Zone_" .. zone.Index,
				Text = string.format("%s\n★%d/9", zone.ShortName, zStars),
				Size = UDim2.new(1 / #Beasts.PvEZones, -5, 1, 0),
				Color = if isZoneActive then Theme.Color.Gold else Theme.Color.WoodDark,
				TextSize = 10,
				CornerRadius = 9,
				Parent = zoneRow,
			})
			zBtn.LayoutOrder = zone.Index
			if isZoneActive then
				zBtn.TextColor3 = Theme.Color.TextDark
				for _, ch in zBtn:GetChildren() do
					if
						ch:IsA("UIStroke")
						and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
					then
						ch.Enabled = false
					end
				end
			end
			zBtn.MouseButton1Click:Connect(function()
				selectedZone = zone.Index
				local firstInZone = (zone.Index - 1) * 3 + 1
				if selectedStage < firstInZone or selectedStage > firstInZone + 2 then
					selectedStage = firstInZone
				end
				controller.Refresh(nil)
			end)
		end

		-- 3 Shield Stage Tiles for Selected Zone
		local stageRow = Instance.new("Frame")
		stageRow.Size = UDim2.new(1, 0, 0, 56)
		stageRow.Position = UDim2.fromOffset(0, 44)
		stageRow.BackgroundTransparency = 1
		stageRow.ZIndex = 3
		stageRow.Parent = contentBox

		local stageLayout = Instance.new("UIListLayout")
		stageLayout.FillDirection = Enum.FillDirection.Horizontal
		stageLayout.SortOrder = Enum.SortOrder.LayoutOrder
		stageLayout.Padding = UDim.new(0, 8)
		stageLayout.Parent = stageRow

		local zoneStages: { Types.PvEStageDef } = {}
		for _, st in Beasts.PvEStages do
			if st.ZoneIndex == selectedZone then
				table.insert(zoneStages, st)
			end
		end

		for i, st in zoneStages do
			local unlocked = st.Stage <= maxUnlocked
			local stars = getStageStars(profile, st.Stage)
			local starStr = if unlocked then formatStars(stars) else "LOCKED"
			local isSel = (selectedStage == st.Stage)
			local btnColor = if not unlocked
				then Theme.Color.MetalDark
				elseif isSel then Theme.Color.Gold
				elseif st.IsBoss then Theme.Color.Ribbon
				else Theme.Color.WoodDark

			local stBtn = UIHelpers.MakeButton({
				Name = "Stage_" .. st.Stage,
				Text = string.format(
					"%sSTG %d (Lv.%d) %s\n%s",
					if st.IsBoss then "👑 " else "",
					st.Stage,
					st.EnemyLevel,
					starStr,
					st.Name
				),
				Size = UDim2.new(1 / math.max(1, #zoneStages), -6, 1, 0),
				Color = btnColor,
				TextSize = 10,
				CornerRadius = 11,
				Parent = stageRow,
			})
			stBtn.LayoutOrder = i
			if isSel and unlocked then
				stBtn.TextColor3 = Theme.Color.TextDark
				for _, ch in stBtn:GetChildren() do
					if
						ch:IsA("UIStroke")
						and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual
					then
						ch.Enabled = false
					end
				end
			end
			stBtn.MouseButton1Click:Connect(function()
				if not unlocked then
					Motion.ShakeHorizontal(stBtn)
					showToast(
						string.format(
							"Clear Stage %d first to unlock Stage %d!",
							maxUnlocked,
							st.Stage
						)
					)
					return
				end
				selectedStage = st.Stage
				controller.Refresh(nil)
			end)
		end

		local stageDef = Beasts.PvEStages[selectedStage] or Beasts.PvEStages[1]
		local catCount = if stageDef.DropsCatalyst then (stageDef.CatalystCount or 1) else 0
		local infoLabel = Instance.new("TextLabel")
		infoLabel.Size = UDim2.new(1, 0, 0, 20)
		infoLabel.Position = UDim2.fromOffset(0, 105)
		infoLabel.BackgroundTransparency = 1
		infoLabel.TextColor3 = Theme.Color.TextDark
		infoLabel.Font = Theme.Font.Body
		infoLabel.TextSize = 12
		infoLabel.TextXAlignment = Enum.TextXAlignment.Left
		infoLabel.Text = string.format(
			"SQUAD (%d/3)  •  WIN: +%dC • +%d Fullness • +%d XP%s",
			#selectedUids,
			stageDef.RewardCoins,
			stageDef.RewardFullness,
			stageDef.RewardPlayerXP,
			if catCount > 0 then string.format(" • +%d ★ CATALYST!", catCount) else ""
		)
		infoLabel.ZIndex = 3
		infoLabel.Parent = contentBox

		local treatBar = Instance.new("TextLabel")
		treatBar.Size = UDim2.new(1, 0, 0, 22)
		treatBar.Position = UDim2.fromOffset(0, 127)
		treatBar.BackgroundColor3 = Theme.Color.WoodDark
		treatBar.Font = Theme.Font.Body
		treatBar.TextSize = 11
		treatBar.TextXAlignment = Enum.TextXAlignment.Left
		treatBar.ZIndex = 3
		treatBar.Parent = contentBox
		UIHelpers.MakeCorner(treatBar, 7)
		UIHelpers.MakeStroke(treatBar, Theme.Color.Outline, 1.8)

		local activeTreats = profile.ActiveTreatments or {}
		local tParts: { string } = {}
		for _, tr in activeTreats do
			local def = ShopCatalog.Treatments[tr.TreatmentId]
			if def and tr.BattlesLeft > 0 then
				table.insert(tParts, string.format("%s (%d left)", def.Name, tr.BattlesLeft))
			end
		end
		if #tParts > 0 then
			treatBar.TextColor3 = Theme.Color.Success
			treatBar.Text = "  ACTIVE BOOSTS: " .. table.concat(tParts, " • ")
		else
			treatBar.TextColor3 = Theme.Color.Cream
			treatBar.Text = "  No Pre-Battle Treatments active  •  Visit Shop & Eggs for boosts!"
		end

		local rosterScroll = Instance.new("ScrollingFrame")
		rosterScroll.Size = UDim2.new(1, 0, 1, -212)
		rosterScroll.Position = UDim2.fromOffset(0, 154)
		rosterScroll.BackgroundColor3 = Theme.Color.WoodPanelInset
		rosterScroll.BorderSizePixel = 0
		rosterScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		rosterScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		rosterScroll.ScrollBarThickness = 5
		rosterScroll.ZIndex = 3
		rosterScroll.Parent = contentBox
		UIHelpers.MakeCorner(rosterScroll, 10)
		UIHelpers.MakeStroke(rosterScroll, Theme.Color.Outline, 2.2)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.PaddingTop = UDim.new(0, 8)
		pad.Parent = rosterScroll
		local rl = Instance.new("UIListLayout")
		rl.SortOrder = Enum.SortOrder.LayoutOrder
		rl.Padding = UDim.new(0, 7)
		rl.Parent = rosterScroll

		for idx, beast in UIHelpers.GetSortedOwnedBeasts(profile) do
			local species = Beasts.Species[beast.SpeciesId]
			local chosenSlot = UIHelpers.FindInList(selectedUids, beast.Uid)
			local btn = UIHelpers.MakeButton({
				Name = "Pick_" .. beast.Uid,
				Text = string.format(
					"%s  %s [%s]  Lv.%d  •  HP %.0f  ATK %.0f  SPD %.0f",
					if chosenSlot then string.format("[SLOT %d]", chosenSlot) else "[+ ADD]",
					beast.Nickname or species.Name,
					species.Element,
					beast.Level,
					beast.Stats.HP,
					beast.Stats.ATK,
					beast.Stats.SPD
				),
				Size = UDim2.new(1, -4, 0, 46),
				Color = if chosenSlot then Theme.Color.Leaf else Theme.Color.WoodDark,
				TextSize = 12,
				CornerRadius = 9,
				Parent = rosterScroll,
			})
			btn.LayoutOrder = idx
			btn.MouseButton1Click:Connect(function()
				local existingIdx = UIHelpers.FindInList(selectedUids, beast.Uid)
				if existingIdx then
					table.remove(selectedUids, existingIdx)
				elseif #selectedUids < 3 then
					table.insert(selectedUids, beast.Uid)
				else
					Motion.ShakeHorizontal(btn)
					showToast("Max 3 beasts per 3v3 squad!")
				end
				controller.Refresh(nil)
			end)
		end

		local sendBtn = UIHelpers.MakeButton({
			Name = "SendTeamBtn",
			Text = string.format("ENTER COLOSSEUM WITH %d BEAST(S)!", #selectedUids),
			Size = UDim2.new(1, 0, 0, 48),
			Position = UDim2.new(0, 0, 1, -50),
			Color = Theme.Color.Ribbon,
			TextSize = 17,
			CornerRadius = 12,
			Parent = contentBox,
		})
		sendBtn.MouseButton1Click:Connect(function()
			if #selectedUids == 0 then
				Motion.ShakeHorizontal(sendBtn)
				showToast("Choose at least 1 beast!")
				return
			end
			local res = Remotes.GetFunction(Remotes.Functions.StartPvEBattle)
				:InvokeServer(selectedStage, selectedUids)
			if res and not res.Ok then
				Motion.ShakeHorizontal(sendBtn)
				showToast(res.Message or "Could not start battle.")
			end
		end)
	end

	local function buildPvPAndTradeTab(profile: PlayerProfile)
		local lobby = Remotes.GetFunction(Remotes.Functions.GetPvPLobby):InvokeServer()
		local wins = if lobby then lobby.MyWins else (profile.PvPWins or 0)
		local losses = if lobby then lobby.MyLosses else (profile.PvPLosses or 0)

		local headerCard = UIHelpers.MakeWoodCard(contentBox, 72, Theme.Color.Gold, false)
		headerCard.Size = UDim2.new(1, 0, 0, 72)

		local hLbl = Instance.new("TextLabel")
		hLbl.Size = UDim2.new(1, -28, 1, -8)
		hLbl.Position = UDim2.fromOffset(20, 4)
		hLbl.BackgroundTransparency = 1
		hLbl.TextColor3 = Theme.Color.Cream
		hLbl.Font = Theme.Font.Body
		hLbl.TextSize = 12
		hLbl.TextWrapped = true
		hLbl.TextXAlignment = Enum.TextXAlignment.Left
		hLbl.Text = string.format(
			"CASUAL 3v3 PvP RECORD: %d Wins  •  %d Losses   |   Trading Gate: Player Lv.%d (You: Lv.%d)\nColosseum Pedestals: Blue [%s]  vs  Red [%s]  (Step on pedestals or challenge below!)",
			wins,
			losses,
			Beasts.TRADE_UNLOCK_PLAYER_LEVEL,
			profile.PlayerLevel,
			if lobby and lobby.BluePedestalName then lobby.BluePedestalName else "Open",
			if lobby and lobby.RedPedestalName then lobby.RedPedestalName else "Open"
		)
		hLbl.ZIndex = 4
		hLbl.Parent = headerCard
		UIHelpers.OutlineText(hLbl, 1.4)

		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, 0, 1, -84)
		scroll.Position = UDim2.fromOffset(0, 80)
		scroll.BackgroundColor3 = Theme.Color.WoodPanelInset
		scroll.BorderSizePixel = 0
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		scroll.ScrollBarThickness = 5
		scroll.ZIndex = 3
		scroll.Parent = contentBox
		UIHelpers.MakeCorner(scroll, 10)
		UIHelpers.MakeStroke(scroll, Theme.Color.Outline, 2.2)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.PaddingTop = UDim.new(0, 8)
		pad.Parent = scroll
		local ll = Instance.new("UIListLayout")
		ll.Padding = UDim.new(0, 8)
		ll.Parent = scroll

		local opps = if lobby and lobby.Opponents then lobby.Opponents else {}
		if #opps == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, -12, 0, 74)
			empty.BackgroundTransparency = 1
			empty.TextColor3 = Theme.Color.Cream
			empty.Font = Theme.Font.Body
			empty.TextSize = 14
			empty.TextWrapped = true
			empty.Text =
				"No other players in this server yet!\nInvite friends or test with a 2-Player Local Server in Studio to Duel 3v3 & Trade!"
			empty.ZIndex = 4
			empty.Parent = scroll
		else
			for _, opp in opps do
				local card = UIHelpers.MakeWoodCard(scroll, 62, Theme.Color.Energy, false)
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -242, 1, -8)
				lbl.Position = UDim2.fromOffset(20, 4)
				lbl.BackgroundTransparency = 1
				lbl.TextColor3 = Theme.Color.Cream
				lbl.Font = Theme.Font.Body
				lbl.TextSize = 14
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.Text = string.format(
					"%s  (Lv.%d)  %s",
					opp.Name,
					opp.Level,
					if opp.InMatch then "[In Battle]" else "[Ready]"
				)
				lbl.ZIndex = 4
				lbl.Parent = card
				UIHelpers.OutlineText(lbl, 1.5)

				local duelBtn = UIHelpers.MakeButton({
					Name = "Duel_" .. opp.UserId,
					Text = "Duel 3v3",
					Size = UDim2.fromOffset(102, 38),
					Position = UDim2.new(1, -218, 0.5, -19),
					Color = Theme.Color.Ribbon,
					TextSize = 12,
					Parent = card,
				})
				duelBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.SendPvPInvite)
						:InvokeServer(opp.UserId)
					if res and res.Message then
						showToast(res.Message)
					end
				end)

				local canTrade = profile.PlayerLevel >= Beasts.TRADE_UNLOCK_PLAYER_LEVEL
				local tradeBtn = UIHelpers.MakeButton({
					Name = "Trade_" .. opp.UserId,
					Text = if canTrade then "Trade" else "Trade Lv.50",
					Size = UDim2.fromOffset(102, 38),
					Position = UDim2.new(1, -110, 0.5, -19),
					Color = if canTrade then Theme.Color.Gold else Theme.Color.MetalDark,
					TextSize = 12,
					Parent = card,
				})
				tradeBtn.MouseButton1Click:Connect(function()
					local res = Remotes.GetFunction(Remotes.Functions.SendTradeInvite)
						:InvokeServer(opp.UserId)
					if res and not res.Ok then
						Motion.ShakeHorizontal(tradeBtn)
					end
					if res and res.Message then
						showToast(res.Message)
					end
				end)
			end
		end
	end

	local function buildRaidTab()
		local raidLobby = Remotes.GetFunction(Remotes.Functions.GetRaidLobby):InvokeServer()
		local parties = if raidLobby and raidLobby.Parties then raidLobby.Parties else {}
		local myPartyId = if raidLobby then raidLobby.MyPartyId else nil

		-- Boss Selector Row
		local bossRow = Instance.new("Frame")
		bossRow.Size = UDim2.new(1, 0, 0, 56)
		bossRow.BackgroundTransparency = 1
		bossRow.ZIndex = 3
		bossRow.Parent = contentBox

		local bl = Instance.new("UIListLayout")
		bl.FillDirection = Enum.FillDirection.Horizontal
		bl.SortOrder = Enum.SortOrder.LayoutOrder
		bl.Padding = UDim.new(0, 8)
		bl.Parent = bossRow

		for idx, bossId in RaidCore.BossOrder do
			local bDef = RaidCore.Bosses[bossId]
			local btn = UIHelpers.MakeButton({
				Name = "Boss_" .. bossId,
				Text = string.format(
					"%s [%s]\nBase HP %d • +%dC • +1 ★ Catalyst",
					bDef.Name,
					bDef.Element,
					bDef.BaseHP,
					bDef.RewardCoins
				),
				Size = UDim2.new(0.5, -4, 1, 0),
				Color = if selectedBossId == bossId then Theme.Color.Gold else Theme.Color.WoodDark,
				TextSize = 11,
				CornerRadius = 10,
				Parent = bossRow,
			})
			btn.LayoutOrder = idx
			btn.MouseButton1Click:Connect(function()
				selectedBossId = bossId
				controller.Refresh(nil)
			end)
		end

		-- Action Strip: Teleport to Event Lobby / Create Party / Leave Party
		local actRow = Instance.new("Frame")
		actRow.Size = UDim2.new(1, 0, 0, 42)
		actRow.Position = UDim2.fromOffset(0, 62)
		actRow.BackgroundTransparency = 1
		actRow.ZIndex = 3
		actRow.Parent = contentBox

		local al = Instance.new("UIListLayout")
		al.FillDirection = Enum.FillDirection.Horizontal
		al.SortOrder = Enum.SortOrder.LayoutOrder
		al.Padding = UDim.new(0, 8)
		al.Parent = actRow

		local tpBtn = UIHelpers.MakeButton({
			Name = "TpRaidBtn",
			Text = "Teleport to Raid Lobby",
			Size = UDim2.new(0.36, -6, 1, 0),
			Color = Theme.Color.Energy,
			TextSize = 12,
			Parent = actRow,
		})
		tpBtn.LayoutOrder = 1
		tpBtn.MouseButton1Click:Connect(function()
			local res = Remotes.GetFunction(Remotes.Functions.TeleportToRaidLobby):InvokeServer()
			if res and res.Message then
				showToast(res.Message)
			end
		end)

		local createBtn = UIHelpers.MakeButton({
			Name = "CreateRaidBtn",
			Text = "Create Raid Party (Up to 5p)",
			Size = UDim2.new(0.42, -6, 1, 0),
			Color = Theme.Color.Leaf,
			TextSize = 12,
			Parent = actRow,
		})
		createBtn.LayoutOrder = 2
		createBtn.MouseButton1Click:Connect(function()
			local res = Remotes.GetFunction(Remotes.Functions.RaidCreateParty)
				:InvokeServer(selectedBossId)
			if res and res.Message then
				showToast(res.Message)
			end
			controller.Refresh(nil)
		end)

		local leaveBtn = UIHelpers.MakeButton({
			Name = "LeaveRaidBtn",
			Text = "Leave Party",
			Size = UDim2.fromScale(0.22, 1),
			Color = Theme.Color.Ribbon,
			TextSize = 12,
			Parent = actRow,
		})
		leaveBtn.LayoutOrder = 3
		leaveBtn.MouseButton1Click:Connect(function()
			local res = Remotes.GetFunction(Remotes.Functions.RaidLeaveParty):InvokeServer()
			if res and res.Message then
				showToast(res.Message)
			end
			controller.Refresh(nil)
		end)

		-- Active Raid Parties List
		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, 0, 1, -116)
		scroll.Position = UDim2.fromOffset(0, 112)
		scroll.BackgroundColor3 = Theme.Color.WoodPanelInset
		scroll.BorderSizePixel = 0
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		scroll.ScrollBarThickness = 5
		scroll.ZIndex = 3
		scroll.Parent = contentBox
		UIHelpers.MakeCorner(scroll, 10)
		UIHelpers.MakeStroke(scroll, Theme.Color.Outline, 2.2)

		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.PaddingRight = UDim.new(0, 8)
		pad.PaddingTop = UDim.new(0, 8)
		pad.Parent = scroll
		local pl = Instance.new("UIListLayout")
		pl.Padding = UDim.new(0, 8)
		pl.Parent = scroll

		if #parties == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, -12, 0, 66)
			empty.BackgroundTransparency = 1
			empty.TextColor3 = Theme.Color.Cream
			empty.Font = Theme.Font.Body
			empty.TextSize = 13
			empty.TextWrapped = true
			empty.Text =
				"No open Raid Parties yet!\nClick 'Create Raid Party' above to teleport to the Raid Event Lobby & launch (1–5 Players, up to 15 Beasts)!"
			empty.ZIndex = 4
			empty.Parent = scroll
		else
			local myUid = Players.LocalPlayer.UserId
			for _, p in parties do
				local bDef = RaidCore.Bosses[p.BossId]
				local isMine = (myPartyId == p.PartyId)
				local isHost = (p.HostUserId == myUid)
				local card = UIHelpers.MakeWoodCard(
					scroll,
					74,
					if isMine then Theme.Color.Gold else Theme.Color.Ribbon,
					true
				)

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, -166, 1, -8)
				lbl.Position = UDim2.fromOffset(22, 4)
				lbl.BackgroundTransparency = 1
				lbl.TextColor3 = Theme.Color.Cream
				lbl.Font = Theme.Font.Body
				lbl.TextSize = 12
				lbl.TextWrapped = true
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.Text = string.format(
					"%s's Party  •  Boss: %s\nParty: %d / %d Players  (%d / 15 Beasts)  %s",
					p.HostName,
					if bDef then bDef.Name else p.BossId,
					#p.Members,
					p.MaxPlayers,
					p.TotalBeasts,
					if p.InProgress then "[IN BATTLE]" else "[Recruiting]"
				)
				lbl.ZIndex = 4
				lbl.Parent = card
				UIHelpers.OutlineText(lbl, 1.4)

				if isHost and not p.InProgress then
					local launchBtn = UIHelpers.MakeButton({
						Name = "LaunchRaidBtn",
						Text = "LAUNCH RAID!",
						Size = UDim2.fromOffset(136, 44),
						Position = UDim2.new(1, -148, 0.5, -22),
						Color = Theme.Color.Ribbon,
						TextSize = 13,
						Parent = card,
					})
					launchBtn.MouseButton1Click:Connect(function()
						local res = Remotes.GetFunction(Remotes.Functions.RaidStartBattle)
							:InvokeServer()
						if res and res.Message then
							showToast(res.Message)
						end
					end)
				elseif not isMine and not p.InProgress then
					local joinBtn = UIHelpers.MakeButton({
						Name = "JoinRaid_" .. p.PartyId,
						Text = "Join Party",
						Size = UDim2.fromOffset(124, 42),
						Position = UDim2.new(1, -136, 0.5, -21),
						Color = Theme.Color.Leaf,
						TextSize = 13,
						Parent = card,
					})
					joinBtn.MouseButton1Click:Connect(function()
						local res = Remotes.GetFunction(Remotes.Functions.RaidJoinParty)
							:InvokeServer(p.PartyId)
						if res and res.Message then
							showToast(res.Message)
						end
						controller.Refresh(nil)
					end)
				end
			end
		end
	end

	function controller.Refresh(data: PlayerProfile?)
		cachedData = data or cachedData
		local profile = cachedData
		if not profile then
			return
		end

		local valid: { string } = {}
		for _, uid in selectedUids do
			if profile.Beasts[uid] then
				table.insert(valid, uid)
			end
		end
		selectedUids = valid
		if #selectedUids == 0 then
			for _, uid in profile.BattlePartyUids do
				if profile.Beasts[uid] and #selectedUids < 3 then
					table.insert(selectedUids, uid)
				end
			end
		end

		for id, btn in tabButtons do
			local active = (activeTab == id)
			local col = if active then Theme.Color.Gold else Theme.Color.WoodDark
			btn.BackgroundColor3 = col
			btn:SetAttribute("BaseColor", col)
			btn.TextColor3 = if active then Theme.Color.TextDark else Theme.Color.Cream
			for _, ch in btn:GetChildren() do
				if ch:IsA("UIStroke") and ch.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
					ch.Enabled = not active
				end
			end
		end

		UIHelpers.ClearChildren(contentBox)
		if activeTab == "PvE" then
			buildPvETab(profile)
		elseif activeTab == "PvP" then
			buildPvPAndTradeTab(profile)
		elseif activeTab == "Raid" then
			buildRaidTab()
		end
	end

	local tabDefs: { { Id: ColosseumTabId, Label: string } } = {
		{ Id = "PvE", Label = "PvE Trials" },
		{ Id = "PvP", Label = "Live PvP & Trade" },
		{ Id = "Raid", Label = "Co-op Raid Boss" },
	}
	for idx, td in tabDefs do
		local tBtn = UIHelpers.MakeButton({
			Name = "ColTab_" .. td.Id,
			Text = td.Label,
			Size = UDim2.new(1 / 3, -6, 1, 0),
			Color = Theme.Color.WoodDark,
			TextSize = 13,
			CornerRadius = 9,
			Parent = modeRow,
		})
		tBtn.LayoutOrder = idx
		tabButtons[td.Id] = tBtn
		tBtn.MouseButton1Click:Connect(function()
			activeTab = td.Id
			controller.Refresh(nil)
		end)
	end

	function controller.OpenTab(tabId: ColosseumTabId, data: PlayerProfile?)
		activeTab = tabId
		controller.SetVisible(true)
		controller.Refresh(data)
	end

	function controller.SetVisible(visible: boolean)
		if visible then
			UIHelpers.AnimateOpen(panel)
		else
			UIHelpers.AnimateClose(panel)
		end
	end

	function controller.IsVisible(): boolean
		return panel.Visible
	end

	return controller
end

return TeamSelectModal
