--!strict
-- Pure Scam-Proof Trading Engine & Anti-Dupe Atomic Swap (PRD v2.1 Step 4)
-- Enforces:
--   1. Both traders MUST be Player Level >= 50 (Beasts.TRADE_UNLOCK_PLAYER_LEVEL)
--   2. Any ★ Special Beast MUST be Beast Level >= 45 (Beasts.SPECIAL_BEAST_TRADE_MIN_LEVEL)
--   3. Neither trader can give away their very last beast or exceed the 30-beast Vault limit
--   4. Two-stage Ready Lock (any item edit resets BOTH Ready & Confirmed + cancels countdown!)
--   5. 5-second cooldown before final confirmation + atomic single-frame swap!

local Types = require("../Types")
local Beasts = require("../Data/Beasts")
local Moves = require("../Data/Moves")

type PlayerProfile = Types.PlayerProfile
type BeastInstance = Types.BeastInstance
type TradeOffer = Types.TradeOffer
type TradeBeastPreview = Types.TradeBeastPreview

export type TradeSession = {
	TradeId: string,
	UserA: number,
	NameA: string,
	UserB: number,
	NameB: string,
	OfferA: TradeOffer,
	OfferB: TradeOffer,
	CountdownEndsAt: number?, -- os.time() + 5 when both locked Ready
	Completed: boolean,
}

local TradeCore = {}

TradeCore.MAX_BEASTS_PER_OFFER = 4
TradeCore.MAX_FOOD_STACKS_PER_OFFER = 6
TradeCore.COUNTDOWN_SECONDS = 5
TradeCore.MAX_VAULT_BEASTS = 30

local function countOwnedBeasts(profile: PlayerProfile): number
	local n = 0
	for _ in profile.Beasts do
		n += 1
	end
	return n
end

function TradeCore.CheckPlayerEligibility(profile: PlayerProfile): (boolean, string?)
	if profile.PlayerLevel < Beasts.TRADE_UNLOCK_PLAYER_LEVEL then
		return false,
			string.format(
				"Trading unlocks at Player Lv.%d (currently Lv.%d)!",
				Beasts.TRADE_UNLOCK_PLAYER_LEVEL,
				profile.PlayerLevel
			)
	end
	return true, nil
end

function TradeCore.ValidateBeastTradable(beast: BeastInstance): (boolean, string?)
	local sp = Beasts.Species[beast.SpeciesId]
	if not sp then
		return false, "Unknown beast species."
	end
	if sp.IsSpecial and beast.Level < Beasts.SPECIAL_BEAST_TRADE_MIN_LEVEL then
		return false,
			string.format(
				"★ Special Beast %s must reach Lv.%d before trading (currently Lv.%d)!",
				sp.Name,
				Beasts.SPECIAL_BEAST_TRADE_MIN_LEVEL,
				beast.Level
			)
	end
	return true, nil
end

function TradeCore.CreateSession(
	tradeId: string,
	userA: number,
	nameA: string,
	userB: number,
	nameB: string
): TradeSession
	return {
		TradeId = tradeId,
		UserA = userA,
		NameA = nameA,
		UserB = userB,
		NameB = nameB,
		OfferA = { BeastUids = {}, Foods = {}, Ready = false, Confirmed = false },
		OfferB = { BeastUids = {}, Foods = {}, Ready = false, Confirmed = false },
		CountdownEndsAt = nil,
		Completed = false,
	}
end

local function resetBothLocks(session: TradeSession)
	session.OfferA.Ready = false
	session.OfferA.Confirmed = false
	session.OfferB.Ready = false
	session.OfferB.Confirmed = false
	session.CountdownEndsAt = nil
end

local function getSideOffer(session: TradeSession, userId: number): TradeOffer?
	if userId == session.UserA then
		return session.OfferA
	elseif userId == session.UserB then
		return session.OfferB
	end
	return nil
end

function TradeCore.ToggleBeastOffer(
	session: TradeSession,
	userId: number,
	profile: PlayerProfile,
	beastUid: string
): (boolean, string)
	local offer = getSideOffer(session, userId)
	if not offer then
		return false, "Not part of this trade."
	end

	-- Remove if already in offer
	for i, uid in offer.BeastUids do
		if uid == beastUid then
			table.remove(offer.BeastUids, i)
			resetBothLocks(session)
			return true, "Removed beast from offer (Ready locks reset)."
		end
	end

	local beast = profile.Beasts[beastUid]
	if not beast then
		return false, "Beast not found in your Vault."
	end

	local tradable, err = TradeCore.ValidateBeastTradable(beast)
	if not tradable then
		return false, err or "Beast cannot be traded."
	end

	if #offer.BeastUids >= TradeCore.MAX_BEASTS_PER_OFFER then
		return false,
			string.format("Max %d beasts per trade offer!", TradeCore.MAX_BEASTS_PER_OFFER)
	end

	local ownedCount = countOwnedBeasts(profile)
	if ownedCount - (#offer.BeastUids + 1) < 1 then
		return false, "You must keep at least 1 beast in your Vault!"
	end

	table.insert(offer.BeastUids, beastUid)
	resetBothLocks(session)
	return true, "Added beast to offer (Ready locks reset)."
end

function TradeCore.SetFoodOffer(
	session: TradeSession,
	userId: number,
	profile: PlayerProfile,
	foodId: string,
	qty: number
): (boolean, string)
	local offer = getSideOffer(session, userId)
	if not offer then
		return false, "Not part of this trade."
	end

	local cleanQty = math.max(0, math.floor(qty))
	if cleanQty == 0 then
		offer.Foods[foodId] = nil
		resetBothLocks(session)
		return true, "Removed food from offer."
	end

	local have = profile.FoodInventory[foodId] or 0
	if cleanQty > have then
		return false, "You don't own that many of this food."
	end

	local stacks = 0
	for k in offer.Foods do
		if k ~= foodId then
			stacks += 1
		end
	end
	if stacks >= TradeCore.MAX_FOOD_STACKS_PER_OFFER then
		return false, "Max 6 food types per trade!"
	end

	offer.Foods[foodId] = cleanQty
	resetBothLocks(session)
	return true, "Updated food offer (Ready locks reset)."
end

function TradeCore.ToggleReady(
	session: TradeSession,
	userId: number,
	nowTimestamp: number
): (boolean, string)
	local offer = getSideOffer(session, userId)
	if not offer then
		return false, "Not part of this trade."
	end

	if offer.Ready then
		resetBothLocks(session)
		return true, "Unlocked offer."
	end

	offer.Ready = true
	if session.OfferA.Ready and session.OfferB.Ready then
		session.CountdownEndsAt = nowTimestamp + TradeCore.COUNTDOWN_SECONDS
		return true, "Both traders locked! 5-second safety countdown started..."
	end
	return true, "Offer locked! Waiting for partner..."
end

function TradeCore.GetRarityWarning(
	offerA: TradeOffer,
	profA: PlayerProfile,
	offerB: TradeOffer,
	profB: PlayerProfile
): string?
	local aSpecial, bSpecial = 0, 0
	local aMaxLv, bMaxLv = 0, 0
	for _, uid in offerA.BeastUids do
		local b = profA.Beasts[uid]
		if b then
			if Beasts.Species[b.SpeciesId] and Beasts.Species[b.SpeciesId].IsSpecial then
				aSpecial += 1
			end
			aMaxLv = math.max(aMaxLv, b.Level)
		end
	end
	for _, uid in offerB.BeastUids do
		local b = profB.Beasts[uid]
		if b then
			if Beasts.Species[b.SpeciesId] and Beasts.Species[b.SpeciesId].IsSpecial then
				bSpecial += 1
			end
			bMaxLv = math.max(bMaxLv, b.Level)
		end
	end

	if (aSpecial > 0 and bSpecial == 0) or (bSpecial > 0 and aSpecial == 0) then
		return "CAUTION: One side is offering a ★ Special Beast while the other is not!"
	end
	if math.abs(aMaxLv - bMaxLv) >= 25 then
		return "CAUTION: Large Beast Level difference between offers — inspect cards carefully!"
	end
	return nil
end

function TradeCore.BuildPreviews(offer: TradeOffer, profile: PlayerProfile): { TradeBeastPreview }
	local list: { TradeBeastPreview } = {}
	for _, uid in offer.BeastUids do
		local b = profile.Beasts[uid]
		if b then
			local sp = Beasts.Species[b.SpeciesId]
			if sp then
				local mNames: { string } = {}
				for _, m in b.Moves do
					local def = Moves[m.MoveId]
					table.insert(mNames, if def then def.Name else m.MoveId)
				end
				table.insert(list, {
					Uid = b.Uid,
					SpeciesId = b.SpeciesId,
					Name = b.Nickname or sp.Name,
					Element = sp.Element,
					Stage = b.Stage,
					Level = b.Level,
					IsSpecial = sp.IsSpecial,
					Stats = table.clone(b.Stats),
					MoveNames = mNames,
				})
			end
		end
	end
	return list
end

local function scrubTradedBeastRefs(profile: PlayerProfile, removedUid: string)
	for penIdx, uid in profile.ActivePenUids do
		if uid == removedUid then
			profile.ActivePenUids[penIdx] = nil
		end
	end
	for i = #profile.BattlePartyUids, 1, -1 do
		if profile.BattlePartyUids[i] == removedUid then
			table.remove(profile.BattlePartyUids, i)
		end
	end
end

-- Single-frame Atomic Trade Finalization! Re-validates EVERY invariant before mutating either profile!
function TradeCore.FinalConfirmAndSwap(
	session: TradeSession,
	userId: number,
	profA: PlayerProfile,
	profB: PlayerProfile,
	nowTimestamp: number
): (boolean, boolean, string)
	if session.Completed then
		return false, false, "Trade already completed."
	end
	if not session.OfferA.Ready or not session.OfferB.Ready or not session.CountdownEndsAt then
		return false, false, "Both players must lock offers first!"
	end
	if nowTimestamp < session.CountdownEndsAt then
		return false,
			false,
			string.format(
				"Safety countdown: wait %ds...",
				math.ceil(session.CountdownEndsAt - nowTimestamp)
			)
	end

	local offer = getSideOffer(session, userId)
	if not offer then
		return false, false, "Not part of this trade."
	end
	offer.Confirmed = true

	if not (session.OfferA.Confirmed and session.OfferB.Confirmed) then
		return true, false, "Confirmed! Waiting for partner's final confirm..."
	end

	-- === FULL RE-VALIDATION BEFORE ATOMIC SWAP ===
	local okA, errA = TradeCore.CheckPlayerEligibility(profA)
	local okB, errB = TradeCore.CheckPlayerEligibility(profB)
	if not okA then
		return false, false, errA or "Player A ineligible."
	end
	if not okB then
		return false, false, errB or "Player B ineligible."
	end

	local aBeasts: { BeastInstance } = {}
	local bBeasts: { BeastInstance } = {}
	local seenA: { [string]: boolean } = {}
	local seenB: { [string]: boolean } = {}

	for _, uid in session.OfferA.BeastUids do
		if seenA[uid] then
			return false, false, "Duplicate beast detected in Offer A."
		end
		seenA[uid] = true
		local beast = profA.Beasts[uid]
		if not beast then
			return false, false, "Offer A beast no longer owned."
		end
		local valid, verr = TradeCore.ValidateBeastTradable(beast)
		if not valid then
			return false, false, verr or "Offer A beast untradable."
		end
		table.insert(aBeasts, beast)
	end

	for _, uid in session.OfferB.BeastUids do
		if seenB[uid] then
			return false, false, "Duplicate beast detected in Offer B."
		end
		seenB[uid] = true
		local beast = profB.Beasts[uid]
		if not beast then
			return false, false, "Offer B beast no longer owned."
		end
		local valid, verr = TradeCore.ValidateBeastTradable(beast)
		if not valid then
			return false, false, verr or "Offer B beast untradable."
		end
		table.insert(bBeasts, beast)
	end

	-- Validate food quantities
	for foodId, qty in session.OfferA.Foods do
		if qty < 0 or (profA.FoodInventory[foodId] or 0) < qty then
			return false, false, "Offer A food count invalid."
		end
	end
	for foodId, qty in session.OfferB.Foods do
		if qty < 0 or (profB.FoodInventory[foodId] or 0) < qty then
			return false, false, "Offer B food count invalid."
		end
	end

	-- Validate Vault bounds (keep >= 1 beast and <= 30 beasts)
	local finalCountA = countOwnedBeasts(profA) - #aBeasts + #bBeasts
	local finalCountB = countOwnedBeasts(profB) - #bBeasts + #aBeasts
	if finalCountA < 1 or finalCountB < 1 then
		return false, false, "Both players must keep at least 1 beast!"
	end
	if finalCountA > TradeCore.MAX_VAULT_BEASTS or finalCountB > TradeCore.MAX_VAULT_BEASTS then
		return false, false, "Trade would exceed the 30-beast Vault limit!"
	end

	-- === ATOMIC SINGLE-FRAME SWAP ===
	for _, beast in aBeasts do
		profA.Beasts[beast.Uid] = nil
		scrubTradedBeastRefs(profA, beast.Uid)
	end
	for _, beast in bBeasts do
		profB.Beasts[beast.Uid] = nil
		scrubTradedBeastRefs(profB, beast.Uid)
	end
	for _, beast in aBeasts do
		profB.Beasts[beast.Uid] = beast
		profB.Beastiary[beast.SpeciesId] = true
	end
	for _, beast in bBeasts do
		profA.Beasts[beast.Uid] = beast
		profA.Beastiary[beast.SpeciesId] = true
	end

	for foodId, qty in session.OfferA.Foods do
		if qty > 0 then
			profA.FoodInventory[foodId] = (profA.FoodInventory[foodId] or 0) - qty
			if profA.FoodInventory[foodId] <= 0 then
				profA.FoodInventory[foodId] = nil
			end
			profB.FoodInventory[foodId] = (profB.FoodInventory[foodId] or 0) + qty
			profB.Cookbook[foodId] = true
		end
	end
	for foodId, qty in session.OfferB.Foods do
		if qty > 0 then
			profB.FoodInventory[foodId] = (profB.FoodInventory[foodId] or 0) - qty
			if profB.FoodInventory[foodId] <= 0 then
				profB.FoodInventory[foodId] = nil
			end
			profA.FoodInventory[foodId] = (profA.FoodInventory[foodId] or 0) + qty
			profA.Cookbook[foodId] = true
		end
	end

	-- Ensure both players have at least 1 beast in their BattlePartyUids
	if #profA.BattlePartyUids == 0 then
		for uid in profA.Beasts do
			table.insert(profA.BattlePartyUids, uid)
			break
		end
	end
	if #profB.BattlePartyUids == 0 then
		for uid in profB.Beasts do
			table.insert(profB.BattlePartyUids, uid)
			break
		end
	end

	session.Completed = true
	return true, true, "TRADE COMPLETED! Beasts & dishes swapped safely."
end

return TradeCore
