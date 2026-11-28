--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Foods = require(Shared:WaitForChild("Data"):WaitForChild("Foods") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

local DataService = require("./DataService")

type RarityType = Types.RarityType
type FoodDef = Types.FoodDef

local FoodRNGService = {}

local ROLL_COIN_COST = 25
local FREE_ROLL_REGEN_SECONDS = 30
local MAX_FREE_ROLLS = 10
local RARE_PITY_THRESHOLD = 10
local EPIC_PITY_THRESHOLD = 50
local MYTHIC_PITY_THRESHOLD = 500

local rng = Random.new()

local function regenFreeRolls(data: Types.PlayerProfile)
	local now = os.time()
	if data.FreeRolls.LastRegenTimestamp <= 0 then
		data.FreeRolls.LastRegenTimestamp = now
		return
	end
	local elapsed = now - data.FreeRolls.LastRegenTimestamp
	if elapsed >= FREE_ROLL_REGEN_SECONDS and data.FreeRolls.Count < MAX_FREE_ROLLS then
		local gained = math.floor(elapsed / FREE_ROLL_REGEN_SECONDS)
		data.FreeRolls.Count = math.min(MAX_FREE_ROLLS, data.FreeRolls.Count + gained)
		data.FreeRolls.LastRegenTimestamp = now - (elapsed % FREE_ROLL_REGEN_SECONDS)
	end
end

local function pickRarity(pityRare: number, pityEpic: number, pityMythic: number): RarityType
	if pityMythic >= MYTHIC_PITY_THRESHOLD then
		return "Mythic"
	end
	if pityEpic >= EPIC_PITY_THRESHOLD then
		return "Epic"
	end
	if pityRare >= RARE_PITY_THRESHOLD then
		return "Rare"
	end

	local totalWeight = 0
	for _, entry in Foods.RarityWeights do
		totalWeight += entry.Weight
	end

	local roll = rng:NextNumber(0, totalWeight)
	local acc = 0
	for _, entry in Foods.RarityWeights do
		acc += entry.Weight
		if roll <= acc then
			return entry.Rarity
		end
	end
	return "Common"
end

local function isAtLeastRare(rarity: RarityType): boolean
	return rarity == "Rare"
		or rarity == "Epic"
		or rarity == "Legendary"
		or rarity == "Mythic"
		or rarity == "Secret"
end

local function isAtLeastEpic(rarity: RarityType): boolean
	return rarity == "Epic" or rarity == "Legendary" or rarity == "Mythic" or rarity == "Secret"
end

local function isAtLeastMythic(rarity: RarityType): boolean
	return rarity == "Mythic" or rarity == "Secret"
end

function FoodRNGService.RollOnce(player: Player): (boolean, FoodDef | string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded yet."
	end

	regenFreeRolls(data)

	if data.FreeRolls.Count > 0 then
		data.FreeRolls.Count -= 1
		if data.FreeRolls.Count == MAX_FREE_ROLLS - 1 then
			data.FreeRolls.LastRegenTimestamp = os.time()
		end
	elseif data.Coins >= ROLL_COIN_COST then
		data.Coins -= ROLL_COIN_COST
	else
		return false, string.format("Need %d Coins or wait for a Free Roll!", ROLL_COIN_COST)
	end

	data.PityCounters.Rare += 1
	data.PityCounters.Epic += 1
	data.PityCounters.Mythic = (data.PityCounters.Mythic or 0) + 1

	local rarity =
		pickRarity(data.PityCounters.Rare, data.PityCounters.Epic, data.PityCounters.Mythic)
	if isAtLeastRare(rarity) then
		data.PityCounters.Rare = 0
	end
	if isAtLeastEpic(rarity) then
		data.PityCounters.Epic = 0
	end
	if isAtLeastMythic(rarity) then
		data.PityCounters.Mythic = 0
	end

	local pool = Foods.GetByRarity(rarity)
	if #pool == 0 then
		pool = Foods.GetByRarity("Common")
	end

	local chosen = pool[rng:NextInteger(1, #pool)]
	data.FoodInventory[chosen.Id] = (data.FoodInventory[chosen.Id] or 0) + 1
	data.Cookbook[chosen.Id] = true

	DataService.SyncToClient(player)
	Remotes.GetEvent(Remotes.Events.RollResult):FireClient(player, chosen.Id)
	return true, chosen
end

-- Duplicate food sink A: Sell extra food for Coins
function FoodRNGService.SellFood(player: Player, foodId: string, amount: number): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	local food = Foods.Catalog[foodId]
	if not food then
		return false, "Unknown food."
	end
	local owned = data.FoodInventory[foodId] or 0
	local qty = math.clamp(math.floor(amount), 1, owned)
	if owned <= 0 then
		return false, "You don't have any of that food to sell."
	end

	data.FoodInventory[foodId] = owned - qty
	if data.FoodInventory[foodId] <= 0 then
		data.FoodInventory[foodId] = nil
	end

	local earned = food.SellPrice * qty
	data.Coins += earned
	DataService.SyncToClient(player)
	return true, string.format("Sold %dx %s for +%d Coins!", qty, food.Name, earned)
end

-- Duplicate food sink B: Cook/Combine 5 identical foods into 1 higher-rarity dish!
function FoodRNGService.CookCombine(player: Player, foodId: string): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	local food = Foods.Catalog[foodId]
	if not food then
		return false, "Unknown food."
	end
	local nextRarity = Foods.NextRarity[food.Rarity]
	if not nextRarity then
		return false, "This rarity is already too high to cook-combine!"
	end

	local owned = data.FoodInventory[foodId] or 0
	if owned < Foods.COOK_COMBINE_COUNT then
		return false,
			string.format(
				"Need %dx %s to cook into a %s dish!",
				Foods.COOK_COMBINE_COUNT,
				food.Name,
				nextRarity
			)
	end

	local pool = Foods.GetByRarity(nextRarity)
	if #pool == 0 then
		return false, "No recipes available at next rarity."
	end

	data.FoodInventory[foodId] = owned - Foods.COOK_COMBINE_COUNT
	if data.FoodInventory[foodId] <= 0 then
		data.FoodInventory[foodId] = nil
	end

	local cooked = pool[rng:NextInteger(1, #pool)]
	data.FoodInventory[cooked.Id] = (data.FoodInventory[cooked.Id] or 0) + 1
	data.Cookbook[cooked.Id] = true
	DataService.SyncToClient(player)
	return true, string.format("Cooked 5x %s -> [%s] %s!", food.Name, cooked.Rarity, cooked.Name)
end

function FoodRNGService.Init()
	local requestRollFn = Remotes.GetFunction(Remotes.Functions.RequestRoll)
	requestRollFn.OnServerInvoke = function(player: Player)
		local ok, result = FoodRNGService.RollOnce(player)
		if ok then
			local food = result :: FoodDef
			return { Ok = true, FoodId = food.Id }
		end
		return { Ok = false, Error = result :: string }
	end

	local sellFn = Remotes.GetFunction(Remotes.Functions.SellFood)
	sellFn.OnServerInvoke = function(player: Player, foodId: any, qty: any)
		if typeof(foodId) ~= "string" then
			return { Ok = false, Message = "Invalid food." }
		end
		local amount = if typeof(qty) == "number" then qty else 1
		local ok, msg = FoodRNGService.SellFood(player, foodId, amount)
		return { Ok = ok, Message = msg }
	end

	local cookFn = Remotes.GetFunction(Remotes.Functions.CookCombineFood)
	cookFn.OnServerInvoke = function(player: Player, foodId: any)
		if typeof(foodId) ~= "string" then
			return { Ok = false, Message = "Invalid food." }
		end
		local ok, msg = FoodRNGService.CookCombine(player, foodId)
		return { Ok = ok, Message = msg }
	end
end

return FoodRNGService
