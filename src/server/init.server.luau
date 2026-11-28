--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

-- Initialize RemoteEvents & RemoteFunctions before services bind to them
Remotes.InitServer()

local Services = script:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService") :: ModuleScript)
local LightingService = require(Services:WaitForChild("LightingService") :: ModuleScript)
local FoodRNGService = require(Services:WaitForChild("FoodRNGService") :: ModuleScript)
local FeedingService = require(Services:WaitForChild("FeedingService") :: ModuleScript)
local EvolutionService = require(Services:WaitForChild("EvolutionService") :: ModuleScript)
local EggService = require(Services:WaitForChild("EggService") :: ModuleScript)
local PlotService = require(Services:WaitForChild("PlotService") :: ModuleScript)
local BattleService = require(Services:WaitForChild("BattleService") :: ModuleScript)

LightingService.Init()
DataService.Init()
FoodRNGService.Init()
FeedingService.Init()
EvolutionService.Init()
EggService.Init()
PlotService.Init()
BattleService.Init()

print("[FeedTheBeast] Server services initialized (Phase 2: Evolution, Eggs, Treatments & Pens).")
