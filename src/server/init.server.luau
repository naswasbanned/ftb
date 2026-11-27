--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes") :: ModuleScript)

-- Initialize RemoteEvents & RemoteFunctions before services bind to them
Remotes.InitServer()

local Services = script:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService") :: ModuleScript)
local FoodRNGService = require(Services:WaitForChild("FoodRNGService") :: ModuleScript)
local FeedingService = require(Services:WaitForChild("FeedingService") :: ModuleScript)
local PlotService = require(Services:WaitForChild("PlotService") :: ModuleScript)
local BattleService = require(Services:WaitForChild("BattleService") :: ModuleScript)

DataService.Init()
FoodRNGService.Init()
FeedingService.Init()
PlotService.Init()
BattleService.Init()

print("[FeedTheBeast] Server services initialized (Build #1 Vertical Slice).")
