--!strict
-- Standalone Lune unit tests for Phase 2 Steps 3, 4 & 5:
-- Live 3v3 PvP (BattleCore), Scam-Proof Trading (TradeCore), and 5p/15-Beast Co-op Raids (RaidCore)!

local Beasts = require("../src/shared/Data/Beasts")
local BattleCore = require("../src/shared/BattleEngine/BattleCore")
local TradeCore = require("../src/shared/Trading/TradeCore")
local RaidCore = require("../src/shared/BattleEngine/RaidCore")

local function assertEq(actual: any, expected: any, label: string)
	if actual ~= expected then
		error(
			string.format(
				"[FAIL] %s: expected %s, got %s",
				label,
				tostring(expected),
				tostring(actual)
			)
		)
	end
end

-- =====================================================================
-- 1. LIVE 3v3 PvP TESTS (Step 3)
-- =====================================================================
local b1 = Beasts.CreateInstance("pebble_pup", "blue_1", 101)
local b2 = Beasts.CreateInstance("spark_kit", "blue_2", 101)
local r1 = Beasts.CreateInstance("slime_grub", "red_1", 202)
local r2 = Beasts.CreateInstance("ember_drake", "red_2", 202)

local pvp = BattleCore.CreatePvPBattle(
	"pvp_test_1",
	"BlueHero",
	{ b1, b2 },
	{ { TreatmentId = "fury_tonic", BattlesLeft = 3 } },
	"RedRival",
	{ r1, r2 },
	{ { TreatmentId = "iron_salve", BattlesLeft = 3 } }
)
assertEq(pvp.IsPvP, true, "PvP flag is true")
assertEq(pvp.PlayerTeam[1].ATK, b1.Stats.ATK + 10, "Blue receives Fury Tonic ATK")
assertEq(pvp.EnemyTeam[1].MaxHP, r1.Stats.HP + 25, "Red receives Iron Salve HP")

-- Red cannot move during Blue's turn
local badRed = BattleCore.SubmitSideAction(
	pvp,
	"Enemy",
	{ Type = "Move", ActorSlot = 1, MoveSlot = 1, TargetIndex = 1 },
	function()
		return 0.5
	end
)
assertEq(badRed, false, "Red blocked during Blue turn")

-- Blue attacks once, then ends turn -> Red's turn with fresh 5 Energy!
local okBlue = BattleCore.SubmitSideAction(
	pvp,
	"Player",
	{ Type = "Move", ActorSlot = 1, MoveSlot = 1, TargetIndex = 1 },
	function()
		return 0.5
	end
)
assertEq(okBlue, true, "Blue move succeeds")
assertEq(pvp.TeamEnergy, 4, "Blue spent 1 Energy")

local okEnd = BattleCore.SubmitSideAction(pvp, "Player", { Type = "EndTurn" }, function()
	return 0.5
end)
assertEq(okEnd, true, "Blue ends turn cleanly")
assertEq(pvp.ActiveSide, "Enemy", "Turn passed to Red side")
assertEq(pvp.TeamEnergy, 5, "Red gets fresh 5 Shared Energy")

-- Red's perspective view mirrors teams so Red sees themselves as "Player" & ActiveSide == "Player"!
local redView = BattleCore.GetViewForSide(pvp, "Enemy")
assertEq(redView.ActiveSide, "Player", "Red viewer sees it is THEIR turn")
assertEq(redView.PlayerTeam[1].Uid, "red_1", "Red viewer sees Red beasts on PlayerTeam")
assertEq(redView.EnemyTeam[1].Uid, "blue_1", "Red viewer sees Blue beasts on EnemyTeam")

-- Red forfeits -> Blue wins
BattleCore.SubmitSideAction(pvp, "Enemy", { Type = "Forfeit" })
assertEq(pvp.Finished, true, "PvP match finished on forfeit")
assertEq(pvp.Winner, "Player", "Blue wins when Red forfeits")

-- =====================================================================
-- 2. SCAM-PROOF TRADING & ANTI-DUPE TESTS (Step 4)
-- =====================================================================
local function makeMockProfile(ownerId: number, playerLv: number)
	local p1 = Beasts.CreateInstance("pebble_pup", "p_" .. ownerId .. "_1", ownerId)
	local p2 = Beasts.CreateInstance("ember_drake", "p_" .. ownerId .. "_2", ownerId)
	return {
		SchemaVersion = 4,
		HasChosenStarter = true,
		PlayerLevel = playerLv,
		PlayerXP = 0,
		Coins = 500,
		EvolutionCatalysts = 0,
		PlaytimeSeconds = 0,
		HighestPvEStage = 3,
		PvPRating = 1000,
		UnlockedPens = 3,
		CoinPensBought = 0,
		ActivePenUids = { [1] = p1.Uid, [2] = p2.Uid },
		BattlePartyUids = { p1.Uid, p2.Uid },
		Beasts = { [p1.Uid] = p1, [p2.Uid] = p2 },
		FoodInventory = { crunchy_apple = 4 },
		ActiveEgg = nil,
		ActiveTreatments = {},
		EventBeastPity = 0,
		PityCounters = { Rare = 0, Epic = 0, Mythic = 0 },
		FreeRolls = { Count = 5, LastRegenTimestamp = 0 },
		Beastiary = { pebble_pup = true, ember_drake = true },
		Cookbook = { crunchy_apple = true },
		PlotTheme = "Meadow",
	}
end

local lowProf = makeMockProfile(1, 49)
local eligLow = TradeCore.CheckPlayerEligibility(lowProf)
assertEq(eligLow, false, "Player Lv.49 blocked from trading")

local profA = makeMockProfile(10, 50)
local profB = makeMockProfile(20, 55)
assertEq(TradeCore.CheckPlayerEligibility(profA), true, "Player Lv.50 allowed to trade")

local sess = TradeCore.CreateSession("tr_1", 10, "Alice", 20, "Bob")

-- Special Beast Lv.1 blocked (< Lv.45 rule!)
local okLowSpec = TradeCore.ToggleBeastOffer(sess, 10, profA, "p_10_2")
assertEq(okLowSpec, false, "Special Beast < Lv.45 cannot be offered")

-- Level Special Beast up to Lv.45 -> tradable!
profA.Beasts["p_10_2"].Level = 45
local okSpec45 = TradeCore.ToggleBeastOffer(sess, 10, profA, "p_10_2")
assertEq(okSpec45, true, "Special Beast Lv.45 can be offered")

-- Cannot trade away last remaining beast!
local okLast = TradeCore.ToggleBeastOffer(sess, 10, profA, "p_10_1")
assertEq(okLast, false, "Cannot trade away very last beast")

-- Bob offers his normal pup -> Rarity Disparity Warning should trigger!
assertEq(TradeCore.ToggleBeastOffer(sess, 20, profB, "p_20_1"), true, "Bob offers pup")
local warnMsg = TradeCore.GetRarityWarning(sess.OfferA, profA, sess.OfferB, profB)
assert(warnMsg ~= nil, "Rarity disparity warning triggered for Special vs Normal")

-- Both lock Ready -> 5s countdown starts
local t0 = 1000
TradeCore.ToggleReady(sess, 10, t0)
TradeCore.ToggleReady(sess, 20, t0)
assertEq(sess.CountdownEndsAt, 1005, "5-second countdown set")

-- Anti-scam: editing food offer resets BOTH Ready locks & clears countdown!
assertEq(TradeCore.SetFoodOffer(sess, 10, profA, "crunchy_apple", 2), true, "Alice adds 2 apples")
assertEq(sess.OfferA.Ready, false, "Edit reset Alice Ready lock")
assertEq(sess.OfferB.Ready, false, "Edit reset Bob Ready lock")
assertEq(sess.CountdownEndsAt, nil, "Edit cleared countdown")

-- Re-lock both -> confirm too early fails -> confirm at t+5s succeeds atomically!
TradeCore.ToggleReady(sess, 10, t0)
TradeCore.ToggleReady(sess, 20, t0)
local earlyOk = TradeCore.FinalConfirmAndSwap(sess, 10, profA, profB, t0 + 2)
assertEq(earlyOk, false, "Cannot confirm before 5s countdown ends")

local c1Ok, c1Done = TradeCore.FinalConfirmAndSwap(sess, 10, profA, profB, t0 + 5)
assertEq(c1Ok, true, "Alice final confirm accepted")
assertEq(c1Done, false, "Waiting on Bob final confirm")

local c2Ok, c2Done = TradeCore.FinalConfirmAndSwap(sess, 20, profA, profB, t0 + 5)
assertEq(c2Ok, true, "Bob final confirm accepted")
assertEq(c2Done, true, "Atomic swap completed!")

-- Verify zero duplication & clean pen scrubbing
assertEq(profA.Beasts["p_10_2"], nil, "Alice no longer owns traded Special Beast")
assert(profB.Beasts["p_10_2"] ~= nil, "Bob now owns traded Special Beast")
assertEq(profB.Beasts["p_20_1"], nil, "Bob no longer owns traded Pup")
assert(profA.Beasts["p_20_1"] ~= nil, "Alice now owns traded Pup")
assertEq(profA.FoodInventory["crunchy_apple"], 2, "Alice has 2 apples left")
assertEq(profB.FoodInventory["crunchy_apple"], 6, "Bob received 2 apples (4 -> 6)")
assertEq(profA.ActivePenUids[2], nil, "Traded beast scrubbed from Alice's Pen #2")

-- Replay/dupe protection: second confirm rejected!
local replayOk = TradeCore.FinalConfirmAndSwap(sess, 20, profA, profB, t0 + 6)
assertEq(replayOk, false, "Completed trade cannot be replayed")

-- =====================================================================
-- 3. CO-OP 5-PLAYER / 15-BEAST RAID BOSS TESTS (Step 5)
-- =====================================================================
local bossDef = RaidCore.Bosses["obsidian_dragon_king"]
local hp1 = RaidCore.ScaleBossStats(bossDef, 1, 3)
local hp5 = RaidCore.ScaleBossStats(bossDef, 5, 15)
assert(hp5 > hp1 * 3, "5-player / 15-beast Raid Boss HP scales substantially above solo")

local partyInputs = {}
for p = 1, 5 do
	local team = {
		Beasts.CreateInstance("pebble_pup", "r_" .. p .. "_1", p),
		Beasts.CreateInstance("spark_kit", "r_" .. p .. "_2", p),
		Beasts.CreateInstance("slime_grub", "r_" .. p .. "_3", p),
	}
	for _, b in team do
		b.Stats.ATK = 65
		b.Stats.HP = 250
	end
	table.insert(partyInputs, { UserId = p, Name = "Player" .. p, Beasts = team })
end

local raid = RaidCore.CreateRaidBattle("raid_5p", "obsidian_dragon_king", partyInputs)
assertEq(#raid.Units, 15, "Full 5-player Raid spawns all 15 beasts!")

-- Every player moves with their own 5 Shared Energy, then Boss resolves phase
for p = 1, 5 do
	local okM = RaidCore.SubmitPartyMove(raid, p, 1, 1, function()
		return 0.5
	end)
	assertEq(okM, true, "Party member " .. p .. " move succeeds")
	RaidCore.EndPlayerTurn(raid, p)
end
assertEq(RaidCore.AllPlayersEnded(raid), true, "All 5 party members ended turn")

local bossEvs = RaidCore.ResolveBossPhase(raid, function()
	return 0.5
end)
assert(#bossEvs > 0, "Raid Boss executed counterattack phase")
assertEq(raid.TurnNumber, 2, "Raid advanced to Turn 2")
assertEq(raid.PlayerEnergies[1], 5, "Player 1 refreshed to 5 Shared Energy")

-- Finish defeating the Raid Boss
local safety = 0
while not raid.Finished and safety < 20 do
	safety += 1
	for p = 1, 5 do
		for slot = 1, 3 do
			if not raid.Finished then
				RaidCore.SubmitPartyMove(raid, p, slot, 1, function()
					return 0.5
				end)
			end
		end
		RaidCore.EndPlayerTurn(raid, p)
	end
	if not raid.Finished then
		RaidCore.ResolveBossPhase(raid, function()
			return 0.5
		end)
	end
end
assertEq(raid.Finished, true, "5-player Raid concluded cleanly")
assertEq(raid.Victory, true, "15-beast Raid Party defeated Obsidian Dragon-King!")

print(
	"[PASS] All Phase 2 Steps 3-5 tests passed! (Live 3v3 PvP, Scam-Proof Lv.50 Trading, 5p/15-Beast Co-op Raid)"
)
