--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Moves = require(Shared:WaitForChild("Data"):WaitForChild("Moves") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

local DataService = require("./DataService")

type ElementType = Types.ElementType

local FeedingService = {}
local MAX_MOVE_SLOTS = 4

local function addUnique(list: { string }, item: string, maxLen: number)
	for _, existing in list do
		if existing == item then
			return
		end
	end
	if #list < maxLen then
		table.insert(list, item)
	end
end

function FeedingService.FeedBeast(
	player: Player,
	beastUid: string,
	foodId: string,
	targetMoveSlot: number?
): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end

	local beast = data.Beasts[beastUid]
	if not beast then
		return false, "Beast not found."
	end

	local food = Foods.Catalog[foodId]
	if not food then
		return false, "Unknown food."
	end

	local ownedCount = data.FoodInventory[foodId] or 0
	if ownedCount <= 0 then
		return false, "You don't own this food."
	end

	if beast.Fullness + food.FullnessCost > beast.MaxFullness then
		return false, "Beast is too full! Battle to burn calories first."
	end

	local effect = food.Effect
	local slotIndex: number? = nil

	if food.NeedsMoveSlot then
		if effect.TeachMoveId then
			local desired = targetMoveSlot or math.min(MAX_MOVE_SLOTS, #beast.Moves + 1)
			desired = math.clamp(math.floor(desired), 1, MAX_MOVE_SLOTS)
			local existing = beast.Moves[desired]
			if existing and existing.Locked then
				return false, "That move slot is Locked! Unlock it or pick another slot."
			end
			slotIndex = desired
		else
			local desired = targetMoveSlot or 1
			desired = math.clamp(math.floor(desired), 1, #beast.Moves)
			local existing = beast.Moves[desired]
			if not existing then
				return false, "Select an existing move slot to mutate or upgrade."
			end
			if existing.Locked and (effect.MutateElement or effect.MutateStatus) then
				return false, "That move slot is Locked! Unlock it first."
			end
			slotIndex = desired
		end
	end

	-- Consume food
	data.FoodInventory[foodId] = ownedCount - 1
	if data.FoodInventory[foodId] <= 0 then
		data.FoodInventory[foodId] = nil
	end
	beast.Fullness = math.min(beast.MaxFullness, beast.Fullness + food.FullnessCost)

	local summaryParts: { string } = {}

	-- Grant XP & handle level-ups
	if food.XPGain > 0 then
		local levelsGained = Beasts.AddXP(beast, food.XPGain)
		if levelsGained > 0 then
			table.insert(summaryParts, string.format("LEVEL UP -> Lv.%d!", beast.Level))
		else
			table.insert(summaryParts, string.format("+%d XP", food.XPGain))
		end
	end

	-- Stat deltas
	if effect.StatDeltas then
		local d = effect.StatDeltas
		if d.HP then
			beast.Stats.HP = math.max(20, beast.Stats.HP + d.HP)
			table.insert(summaryParts, string.format("%+d HP", d.HP))
		end
		if d.ATK then
			beast.Stats.ATK = math.max(5, beast.Stats.ATK + d.ATK)
			table.insert(summaryParts, string.format("%+d ATK", d.ATK))
		end
		if d.DEF then
			beast.Stats.DEF = math.max(5, beast.Stats.DEF + d.DEF)
			table.insert(summaryParts, string.format("%+d DEF", d.DEF))
		end
		if d.SPD then
			beast.Stats.SPD = math.max(5, beast.Stats.SPD + d.SPD)
			table.insert(summaryParts, string.format("%+d SPD", d.SPD))
		end
		if d.CRIT then
			beast.Stats.CRIT = math.clamp(beast.Stats.CRIT + d.CRIT, 0, 75)
			table.insert(summaryParts, string.format("%+d%% CRIT", d.CRIT))
		end
	end

	-- Diet affinity
	if effect.DietAffinity then
		for elem, amt in effect.DietAffinity do
			local elementKey = elem :: ElementType
			beast.DietAffinity[elementKey] = (beast.DietAffinity[elementKey] or 0) + amt
		end
	end

	-- Move teaching / mutation / upgrade
	if slotIndex then
		if effect.TeachMoveId and Moves[effect.TeachMoveId] then
			local moveDef = Moves[effect.TeachMoveId]
			beast.Moves[slotIndex] = {
				MoveId = moveDef.Id,
				Tier = 1,
				OverrideElement = nil,
				BonusStatus = nil,
				BonusStatusChance = nil,
				Locked = false,
			}
			table.insert(
				summaryParts,
				string.format("Learned [%s] (Slot %d)", moveDef.Name, slotIndex)
			)
		else
			local moveInst = beast.Moves[slotIndex]
			if moveInst then
				if effect.MutateElement then
					moveInst.OverrideElement = effect.MutateElement
					table.insert(
						summaryParts,
						string.format("Slot %d -> %s", slotIndex, effect.MutateElement)
					)
				end
				if effect.MutateStatus then
					moveInst.BonusStatus = effect.MutateStatus
					moveInst.BonusStatusChance = effect.MutateStatusChance or 0.25
					table.insert(
						summaryParts,
						string.format("Slot %d +%s", slotIndex, effect.MutateStatus)
					)
				end
				if effect.UpgradeMoveTier then
					moveInst.Tier = math.min(3, moveInst.Tier + effect.UpgradeMoveTier)
					table.insert(
						summaryParts,
						string.format("Slot %d Tier %d", slotIndex, moveInst.Tier)
					)
				end
			end
		end
	end

	if effect.GrantTraitId then
		addUnique(beast.Traits, effect.GrantTraitId, 2)
		table.insert(summaryParts, "Trait: " .. effect.GrantTraitId)
	end

	if effect.VisualMutation then
		addUnique(beast.Mutations, effect.VisualMutation, 6)
	end

	local msg = string.format("Fed %s! (%s)", food.Name, table.concat(summaryParts, ", "))
	DataService.SyncToClient(player)
	Remotes.GetEvent(Remotes.Events.FeedResult):FireClient(player, {
		BeastUid = beastUid,
		FoodId = foodId,
		Message = msg,
	})
	return true, msg
end

function FeedingService.ToggleMoveLock(
	player: Player,
	beastUid: string,
	slot: number
): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	local beast = data.Beasts[beastUid]
	if not beast or not beast.Moves[slot] then
		return false, "Move slot not found."
	end
	beast.Moves[slot].Locked = not beast.Moves[slot].Locked
	DataService.SyncToClient(player)
	return true, if beast.Moves[slot].Locked then "Move Locked" else "Move Unlocked"
end

function FeedingService.Init()
	local feedFn = Remotes.GetFunction(Remotes.Functions.FeedBeast)
	feedFn.OnServerInvoke = function(player: Player, beastUid: any, foodId: any, targetSlot: any)
		if typeof(beastUid) ~= "string" or typeof(foodId) ~= "string" then
			return { Ok = false, Message = "Invalid arguments." }
		end
		local slotNum: number? = if typeof(targetSlot) == "number" then targetSlot else nil
		local ok, msg = FeedingService.FeedBeast(player, beastUid, foodId, slotNum)
		return { Ok = ok, Message = msg }
	end

	local lockFn = Remotes.GetFunction(Remotes.Functions.ToggleMoveLock)
	lockFn.OnServerInvoke = function(player: Player, beastUid: any, slot: any)
		if typeof(beastUid) ~= "string" or typeof(slot) ~= "number" then
			return { Ok = false, Message = "Invalid arguments." }
		end
		local ok, msg = FeedingService.ToggleMoveLock(player, beastUid, slot)
		return { Ok = ok, Message = msg }
	end
end

return FeedingService
