--!strict

local Controllers = script:WaitForChild("Controllers")
local MovementController = require(Controllers:WaitForChild("MovementController") :: ModuleScript)
local BeastAnimator = require(Controllers:WaitForChild("BeastAnimator") :: ModuleScript)

local UIFolder = script:WaitForChild("UI")
local MainUI = require(UIFolder:WaitForChild("MainUI") :: ModuleScript)

MovementController.Init()
BeastAnimator.Init()
MainUI.Init()

print("[FeedTheBeast] Client initialized (Cartoon Medieval Overhaul + 3D Beast Animator).")
