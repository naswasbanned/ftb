--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

-- Initialize RemoteEvents & RemoteFunctions before services bind to them
Remotes.InitServer()

local Services = script:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService") :: ModuleScript)
local LightingService = require(Services:WaitForChild("LightingService") :: ModuleScript)
local WorldCraftService = require(Services:WaitForChild("WorldCraftService") :: ModuleScript)
local FoodRNGService = require(Services:WaitForChild("FoodRNGService") :: ModuleScript)
local FeedingService = require(Services:WaitForChild("FeedingService") :: ModuleScript)
local EvolutionService = require(Services:WaitForChild("EvolutionService") :: ModuleScript)
local EggService = require(Services:WaitForChild("EggService") :: ModuleScript)
local PlotService = require(Services:WaitForChild("PlotService") :: ModuleScript)
local BattleService = require(Services:WaitForChild("BattleService") :: ModuleScript)
local PvPService = require(Services:WaitForChild("PvPService") :: ModuleScript)
local TradeService = require(Services:WaitForChild("TradeService") :: ModuleScript)
local RaidService = require(Services:WaitForChild("RaidService") :: ModuleScript)

LightingService.Init()
WorldCraftService.Init()
DataService.Init()
FoodRNGService.Init()
FeedingService.Init()
EvolutionService.Init()
EggService.Init()
PlotService.Init()
BattleService.Init()
PvPService.Init()
TradeService.Init()
RaidService.Init()

print(
	"[FeedTheBeast] Server services initialized (Phase 3 Asset, World, Beast, 5-Layer VFX & Shader Overhaul)."
)
