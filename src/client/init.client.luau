--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldVFX = require(Shared:WaitForChild("VFX"):WaitForChild("WorldVFX") :: ModuleScript)

local Controllers = script:WaitForChild("Controllers")
local MovementController = require(Controllers:WaitForChild("MovementController") :: ModuleScript)
local BeastAnimator = require(Controllers:WaitForChild("BeastAnimator") :: ModuleScript)
local ShaderController = require(Controllers:WaitForChild("ShaderController") :: ModuleScript)

local UIFolder = script:WaitForChild("UI")
local MainUI = require(UIFolder:WaitForChild("MainUI") :: ModuleScript)

MovementController.Init()
BeastAnimator.Init()
ShaderController.Init()
WorldVFX.Init()
MainUI.Init()

print("[FeedTheBeast] Client initialized (Phase 3 Asset, 5-Layer VFX & Shader Overhaul).")
