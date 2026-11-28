--!strict
-- Authoritative Scam-Proof Trading Service (PRD v2.1 Step 4)
-- Enforces Player Lv.50 unlock, Special Beast Lv.45+ gate, two-stage Ready lock,
-- 5-second safety countdown, atomic ProfileStore swap, and audit logging!

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)
local TradeCore = require(Shared:WaitForChild("Trading"):WaitForChild("TradeCore") :: ModuleScript)

local DataService = require("./DataService")

type TradeSession = TradeCore.TradeSession
type TradeSessionView = Types.TradeSessionView

local TradeService = {}

type ActiveServerTrade = {
	Session: TradeSession,
	PlayerA: Player,
	PlayerB: Player,
}

type TradeInvite = {
	InviteId: string,
	FromUserId: number,
	ToUserId: number,
	ExpiresAt: number,
}

local ActiveTrades: { [Player]: ActiveServerTrade } = {}
local PendingInvites: { [string]: TradeInvite } = {}

local function buildViewFor(trade: ActiveServerTrade, viewer: Player): TradeSessionView?
	local profA = DataService.GetData(trade.PlayerA)
	local profB = DataService.GetData(trade.PlayerB)
	if not profA or not profB then
		return nil
	end

	local s = trade.Session
	local isA = (viewer == trade.PlayerA)
	local myOffer = if isA then s.OfferA else s.OfferB
	local partnerOffer = if isA then s.OfferB else s.OfferA
	local myProf = if isA then profA else profB
	local partnerProf = if isA then profB else profA

	local phase: "Negotiating" | "Countdown" | "ReadyToConfirm" = "Negotiating"
	local left = 0
	if s.OfferA.Ready and s.OfferB.Ready and s.CountdownEndsAt then
		left = math.max(0, math.ceil(s.CountdownEndsAt - os.time()))
		phase = if left > 0 then "Countdown" else "ReadyToConfirm"
	end

	return {
		TradeId = s.TradeId,
		Phase = phase,
		CountdownSecondsLeft = left,
		MyName = viewer.DisplayName,
		PartnerName = if isA then s.NameB else s.NameA,
		MyOffer = myOffer,
		PartnerOffer = partnerOffer,
		MyPreviews = TradeCore.BuildPreviews(myOffer, myProf),
		PartnerPreviews = TradeCore.BuildPreviews(partnerOffer, partnerProf),
		RarityWarning = TradeCore.GetRarityWarning(s.OfferA, profA, s.OfferB, profB),
	}
end

local function broadcastTrade(trade: ActiveServerTrade)
	local ev = Remotes.GetEvent(Remotes.Events.TradeStateUpdated)
	for _, plr in { trade.PlayerA, trade.PlayerB } do
		if plr.Parent == Players then
			local view = buildViewFor(trade, plr)
			if view then
				ev:FireClient(plr, view)
			end
		end
	end
end

local function closeTrade(trade: ActiveServerTrade, reason: string)
	ActiveTrades[trade.PlayerA] = nil
	ActiveTrades[trade.PlayerB] = nil
	local ev = Remotes.GetEvent(Remotes.Events.TradeClosed)
	for _, plr in { trade.PlayerA, trade.PlayerB } do
		if plr.Parent == Players then
			ev:FireClient(plr, { TradeId = trade.Session.TradeId, Message = reason })
		end
	end
end

local function startCountdownTicker(trade: ActiveServerTrade)
	task.spawn(function()
		while ActiveTrades[trade.PlayerA] == trade and not trade.Session.Completed do
			if trade.Session.CountdownEndsAt then
				broadcastTrade(trade)
				if os.time() >= trade.Session.CountdownEndsAt then
					break
				end
			else
				break
			end
			task.wait(1)
		end
	end)
end

function TradeService.Init()
	local sendInviteFn = Remotes.GetFunction(Remotes.Functions.SendTradeInvite)
	sendInviteFn.OnServerInvoke = function(player: Player, targetUserId: any)
		if typeof(targetUserId) ~= "number" then
			return { Ok = false, Message = "Invalid player." }
		end
		local myData = DataService.GetData(player)
		if not myData then
			return { Ok = false, Message = "Profile not loaded." }
		end
		local elig, eligErr = TradeCore.CheckPlayerEligibility(myData)
		if not elig then
			return { Ok = false, Message = eligErr }
		end
		if ActiveTrades[player] then
			return { Ok = false, Message = "You are already in a trade!" }
		end

		local target = Players:GetPlayerByUserId(targetUserId)
		if not target or target == player then
			return { Ok = false, Message = "Player not available." }
		end
		local targetData = DataService.GetData(target)
		if not targetData then
			return { Ok = false, Message = "Partner profile not loaded." }
		end
		local tElig, tErr = TradeCore.CheckPlayerEligibility(targetData)
		if not tElig then
			return { Ok = false, Message = target.DisplayName .. ": " .. (tErr or "Not eligible.") }
		end
		if ActiveTrades[target] then
			return { Ok = false, Message = target.DisplayName .. " is busy trading!" }
		end

		local inviteId = HttpService:GenerateGUID(false)
		PendingInvites[inviteId] = {
			InviteId = inviteId,
			FromUserId = player.UserId,
			ToUserId = target.UserId,
			ExpiresAt = os.time() + 25,
		}
		Remotes.GetEvent(Remotes.Events.TradeInviteReceived):FireClient(target, {
			InviteId = inviteId,
			FromName = player.DisplayName,
		})
		return { Ok = true, Message = "Sent Trade invite to " .. target.DisplayName .. "!" }
	end

	local respondFn = Remotes.GetFunction(Remotes.Functions.RespondTradeInvite)
	respondFn.OnServerInvoke = function(player: Player, inviteId: any, accept: any)
		if typeof(inviteId) ~= "string" then
			return { Ok = false, Message = "Invalid invite." }
		end
		local inv = PendingInvites[inviteId]
		PendingInvites[inviteId] = nil
		if not inv or inv.ToUserId ~= player.UserId or os.time() > inv.ExpiresAt then
			return { Ok = false, Message = "Trade invite expired." }
		end
		local sender = Players:GetPlayerByUserId(inv.FromUserId)
		if not sender then
			return { Ok = false, Message = "Trader left the server." }
		end
		if accept ~= true then
			Remotes.GetEvent(Remotes.Events.ToastMessage)
				:FireClient(sender, player.DisplayName .. " declined your trade request.")
			return { Ok = true, Message = "Trade declined." }
		end
		if ActiveTrades[sender] or ActiveTrades[player] then
			return { Ok = false, Message = "One player is already trading!" }
		end

		local session = TradeCore.CreateSession(
			HttpService:GenerateGUID(false),
			sender.UserId,
			sender.DisplayName,
			player.UserId,
			player.DisplayName
		)
		local trade: ActiveServerTrade = {
			Session = session,
			PlayerA = sender,
			PlayerB = player,
		}
		ActiveTrades[sender] = trade
		ActiveTrades[player] = trade
		broadcastTrade(trade)
		return { Ok = true, Message = "Trade window opened!" }
	end

	local toggleBeastFn = Remotes.GetFunction(Remotes.Functions.TradeToggleBeast)
	toggleBeastFn.OnServerInvoke = function(player: Player, beastUid: any)
		local trade = ActiveTrades[player]
		local data = DataService.GetData(player)
		if not trade or not data or typeof(beastUid) ~= "string" then
			return { Ok = false, Message = "No active trade." }
		end
		local ok, msg = TradeCore.ToggleBeastOffer(trade.Session, player.UserId, data, beastUid)
		if ok then
			broadcastTrade(trade)
		end
		return { Ok = ok, Message = msg }
	end

	local setFoodFn = Remotes.GetFunction(Remotes.Functions.TradeSetFood)
	setFoodFn.OnServerInvoke = function(player: Player, foodId: any, qty: any)
		local trade = ActiveTrades[player]
		local data = DataService.GetData(player)
		if not trade or not data or typeof(foodId) ~= "string" or typeof(qty) ~= "number" then
			return { Ok = false, Message = "Invalid trade food update." }
		end
		local ok, msg = TradeCore.SetFoodOffer(trade.Session, player.UserId, data, foodId, qty)
		if ok then
			broadcastTrade(trade)
		end
		return { Ok = ok, Message = msg }
	end

	local readyFn = Remotes.GetFunction(Remotes.Functions.TradeToggleReady)
	readyFn.OnServerInvoke = function(player: Player)
		local trade = ActiveTrades[player]
		if not trade then
			return { Ok = false, Message = "No active trade." }
		end
		local ok, msg = TradeCore.ToggleReady(trade.Session, player.UserId, os.time())
		if ok then
			broadcastTrade(trade)
			if trade.Session.CountdownEndsAt then
				startCountdownTicker(trade)
			end
		end
		return { Ok = ok, Message = msg }
	end

	local confirmFn = Remotes.GetFunction(Remotes.Functions.TradeFinalConfirm)
	confirmFn.OnServerInvoke = function(player: Player)
		local trade = ActiveTrades[player]
		if not trade then
			return { Ok = false, Message = "No active trade." }
		end
		local profA = DataService.GetData(trade.PlayerA)
		local profB = DataService.GetData(trade.PlayerB)
		if not profA or not profB then
			closeTrade(trade, "Trade cancelled: profile unavailable.")
			return { Ok = false, Message = "Profile unavailable." }
		end

		local ok, finalized, msg =
			TradeCore.FinalConfirmAndSwap(trade.Session, player.UserId, profA, profB, os.time())
		if finalized then
			-- Immediate ProfileStore save + client sync + audit log!
			DataService.SaveNow(trade.PlayerA)
			DataService.SaveNow(trade.PlayerB)
			DataService.SyncToClient(trade.PlayerA)
			DataService.SyncToClient(trade.PlayerB)
			print(
				string.format(
					"[TradeAudit] %s (%d) <-> %s (%d) swapped %d/%d beasts safely.",
					trade.PlayerA.Name,
					trade.PlayerA.UserId,
					trade.PlayerB.Name,
					trade.PlayerB.UserId,
					#trade.Session.OfferA.BeastUids,
					#trade.Session.OfferB.BeastUids
				)
			)
			closeTrade(trade, msg)
		elseif ok then
			broadcastTrade(trade)
		end
		return { Ok = ok, Message = msg }
	end

	local cancelFn = Remotes.GetFunction(Remotes.Functions.TradeCancel)
	cancelFn.OnServerInvoke = function(player: Player)
		local trade = ActiveTrades[player]
		if trade then
			closeTrade(trade, player.DisplayName .. " cancelled the trade.")
		end
		return { Ok = true }
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		local trade = ActiveTrades[player]
		if trade then
			closeTrade(trade, player.DisplayName .. " disconnected — trade safely cancelled.")
		end
	end)
end

return TradeService
