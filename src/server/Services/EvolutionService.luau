--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Beasts = require(Shared:WaitForChild("Data"):WaitForChild("Beasts") :: ModuleScript)
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

local DataService = require("./DataService")

local EvolutionService = {}

local function round1(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

function EvolutionService.EvolveBeast(player: Player, beastUid: string): (boolean, string)
	local data = DataService.GetData(player)
	if not data then
		return false, "Profile not loaded."
	end

	local beast = data.Beasts[beastUid]
	if not beast then
		return false, "Beast not found."
	end

	local check = Beasts.CheckEvolution(beast, data.EvolutionCatalysts or 0)
	if not check.CanEvolve or not check.TargetSpeciesId then
		return false, check.Reason or "Cannot evolve yet."
	end

	local oldSpecies = Beasts.Species[beast.SpeciesId]
	local newSpecies = Beasts.Species[check.TargetSpeciesId]
	if not newSpecies then
		return false, "Target evolution species missing."
	end

	if check.RequiresCatalyst then
		data.EvolutionCatalysts = math.max(0, (data.EvolutionCatalysts or 0) - 1)
	end

	-- Evolve species & stage, surge stats while preserving custom food-trained moves & cosmetics!
	beast.SpeciesId = newSpecies.Id
	beast.Stage = newSpecies.Stage
	beast.Stats.HP = math.max(newSpecies.BaseStats.HP, round1(beast.Stats.HP * 1.18 + 12))
	beast.Stats.ATK = math.max(newSpecies.BaseStats.ATK, round1(beast.Stats.ATK * 1.18 + 4))
	beast.Stats.DEF = math.max(newSpecies.BaseStats.DEF, round1(beast.Stats.DEF * 1.18 + 4))
	beast.Stats.SPD = math.max(newSpecies.BaseStats.SPD, round1(beast.Stats.SPD * 1.15 + 3))
	beast.Stats.CRIT =
		math.clamp(math.max(newSpecies.BaseStats.CRIT, round1(beast.Stats.CRIT + 2)), 0, 75)

	data.Beastiary[newSpecies.Id] = true
	Beasts.AddPlayerXP(data, 120)

	local oldName = if oldSpecies then oldSpecies.Name else "Beast"
	local msg = string.format(
		"EVOLVED! %s transformed into Stage %d %s! (+120 Player XP)",
		oldName,
		newSpecies.Stage,
		newSpecies.Name
	)

	DataService.SyncToClient(player)
	Remotes.GetEvent(Remotes.Events.BeastEvolved):FireClient(player, {
		BeastUid = beastUid,
		OldName = oldName,
		NewName = newSpecies.Name,
		NewStage = newSpecies.Stage,
		Message = msg,
	})
	return true, msg
end

function EvolutionService.Init()
	local evolveFn = Remotes.GetFunction(Remotes.Functions.EvolveBeast)
	evolveFn.OnServerInvoke = function(player: Player, beastUid: any)
		if typeof(beastUid) ~= "string" then
			return { Ok = false, Message = "Invalid beast." }
		end
		local ok, msg = EvolutionService.EvolveBeast(player, beastUid)
		return { Ok = ok, Message = msg }
	end
end

return EvolutionService
