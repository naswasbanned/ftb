--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local ShopCatalog = require(Shared:WaitForChild("Data"):WaitForChild("ShopCatalog") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

local DataService = require("./DataService")

local EggService = {}
local rng = Random.new()

local function rollWeightedPool(pool: { Types.EggPoolEntry }): string
	local total = 0
	for _, entry in pool do
		total += entry.Weight
	end
	local pick = rng:NextNumber(0, total)
	local acc = 0
	for _, entry in pool do
		acc += entry.Weight
		if pick <= acc then
			return entry.SpeciesId
		end
	end
	return pool[1].SpeciesId
end

function EggService.BuyEgg(player: Player, eggId: string): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	if data.ActiveEgg ~= nil then
		return false, "You already have an egg incubating on your Egg Hatching Nest!"
	end
	local eggDef = ShopCatalog.Eggs[eggId]
	if not eggDef then
		return false, "Unknown egg."
	end
	if data.Coins < eggDef.CostCoins then
		return false, string.format("Need %d Coins to buy %s!", eggDef.CostCoins, eggDef.Name)
	end

	data.Coins -= eggDef.CostCoins
	data.ActiveEgg = {
		EggId = eggDef.Id,
		ReadyAtTimestamp = os.time() + eggDef.HatchSeconds,
	}

	DataService.SyncToClient(player)
	return true,
		string.format(
			"Placed %s on your Plot Nest! Ready in %ds.",
			eggDef.Name,
			eggDef.HatchSeconds
		)
end

function EggService.HatchEgg(player: Player): (boolean, string, string?)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded.", nil
	end
	local active = data.ActiveEgg
	if not active then
		return false, "No egg on your nest! Buy one in the Shop.", nil
	end
	local remaining = active.ReadyAtTimestamp - os.time()
	if remaining > 0 then
		return false, string.format("Still incubating... %ds left!", remaining), nil
	end

	local eggDef = ShopCatalog.Eggs[active.EggId]
	if not eggDef then
		data.ActiveEgg = nil
		DataService.SyncToClient(player)
		return false, "Invalid egg cleared.", nil
	end

	local speciesId = rollWeightedPool(eggDef.Pool)
	local beast, err = DataService.GrantBeast(player, speciesId)
	if not beast then
		return false, err or "Vault full!", nil
	end

	data.ActiveEgg = nil
	Beasts.AddPlayerXP(data, 35)

	local sp = Beasts.Species[speciesId]
	local msg = string.format(
		"HATCHED! %s%s [%s] joined your plot! (+35 Player XP)",
		if sp.IsSpecial then "★ SPECIAL " else "",
		sp.Name,
		sp.Element
	)

	DataService.SyncToClient(player)
	Remotes.GetEvent(Remotes.Events.EggHatched):FireClient(player, {
		SpeciesId = speciesId,
		Name = sp.Name,
		IsSpecial = sp.IsSpecial,
		Message = msg,
	})
	return true, msg, speciesId
end

function EggService.BuyTreatment(player: Player, treatmentId: string): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end
	local def = ShopCatalog.Treatments[treatmentId]
	if not def then
		return false, "Unknown treatment."
	end
	if data.Coins < def.CostCoins then
		return false, string.format("Need %d Coins for %s!", def.CostCoins, def.Name)
	end

	data.Coins -= def.CostCoins
	data.ActiveTreatments = data.ActiveTreatments or {}

	-- Refresh existing treatment of same type or append new active treatment
	local refreshed = false
	for _, active in data.ActiveTreatments do
		if active.TreatmentId == treatmentId then
			active.BattlesLeft = def.BattlesDuration
			refreshed = true
			break
		end
	end
	if not refreshed then
		table.insert(data.ActiveTreatments, {
			TreatmentId = def.Id,
			BattlesLeft = def.BattlesDuration,
		})
	end

	DataService.SyncToClient(player)
	return true,
		string.format("Applied %s! Active for your next %d battles.", def.Name, def.BattlesDuration)
end

function EggService.RollEventBeast(player: Player): (boolean, string, string?)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded.", nil
	end
	if data.Coins < ShopCatalog.EVENT_BEAST_ROLL_COST then
		return false,
			string.format(
				"Need %d Coins to roll the Event Beast Dispenser!",
				ShopCatalog.EVENT_BEAST_ROLL_COST
			),
			nil
	end
	if DataService.CountOwnedBeasts(data) >= 30 then
		return false, "Your Beast Vault is full (30/30)!", nil
	end

	data.Coins -= ShopCatalog.EVENT_BEAST_ROLL_COST
	data.EventBeastPity = (data.EventBeastPity or 0) + 1

	local pool = if data.EventBeastPity >= ShopCatalog.EVENT_BEAST_PITY_LIMIT
		then ShopCatalog.EventSpecialPool
		else ShopCatalog.EventBeastPool

	local speciesId = rollWeightedPool(pool)
	local sp = Beasts.Species[speciesId]
	if sp and sp.IsSpecial then
		data.EventBeastPity = 0
	end

	local beast, err = DataService.GrantBeast(player, speciesId)
	if not beast then
		-- Refund if somehow blocked
		data.Coins += ShopCatalog.EVENT_BEAST_ROLL_COST
		return false, err or "Could not grant beast.", nil
	end

	Beasts.AddPlayerXP(data, 30)
	DataService.SyncToClient(player)

	local msg = string.format(
		"EVENT DISPENSER: %s%s [%s] joined your field!",
		if sp.IsSpecial then "★ SPECIAL " else "",
		sp.Name,
		sp.Element
	)
	return true, msg, speciesId
end

function EggService.Init()
	local buyEggFn = Remotes.GetFunction(Remotes.Functions.BuyEgg)
	buyEggFn.OnServerInvoke = function(player: Player, eggId: any)
		if typeof(eggId) ~= "string" then
			return { Ok = false, Message = "Invalid egg." }
		end
		local ok, msg = EggService.BuyEgg(player, eggId)
		return { Ok = ok, Message = msg }
	end

	local hatchEggFn = Remotes.GetFunction(Remotes.Functions.HatchEgg)
	hatchEggFn.OnServerInvoke = function(player: Player)
		local ok, msg, speciesId = EggService.HatchEgg(player)
		return { Ok = ok, Message = msg, SpeciesId = speciesId }
	end

	local treatFn = Remotes.GetFunction(Remotes.Functions.BuyTreatment)
	treatFn.OnServerInvoke = function(player: Player, treatmentId: any)
		if typeof(treatmentId) ~= "string" then
			return { Ok = false, Message = "Invalid treatment." }
		end
		local ok, msg = EggService.BuyTreatment(player, treatmentId)
		return { Ok = ok, Message = msg }
	end

	local eventRollFn = Remotes.GetFunction(Remotes.Functions.RollEventBeast)
	eventRollFn.OnServerInvoke = function(player: Player)
		local ok, msg, speciesId = EggService.RollEventBeast(player)
		return { Ok = ok, Message = msg, SpeciesId = speciesId }
	end
end

return EggService
