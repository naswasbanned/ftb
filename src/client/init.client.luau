--!strict

local Controllers = script:WaitForChild("Controllers")
local MovementController = require(Controllers:WaitForChild("MovementController") :: ModuleScript)

local UIFolder = script:WaitForChild("UI")
local MainUI = require(UIFolder:WaitForChild("MainUI") :: ModuleScript)

MovementController.Init()
MainUI.Init()

print("[FeedTheBeast] Client initialized (Sprint + v2.2 UI Overhaul).")
