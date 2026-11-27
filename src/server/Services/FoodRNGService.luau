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

local function pickRarity(pityRare: number, pityEpic: number): RarityType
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

	local rarity = pickRarity(data.PityCounters.Rare, data.PityCounters.Epic)
	if isAtLeastRare(rarity) then
		data.PityCounters.Rare = 0
	end
	if isAtLeastEpic(rarity) then
		data.PityCounters.Epic = 0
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
end

return FoodRNGService
