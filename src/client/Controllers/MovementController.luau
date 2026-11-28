--!strict

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local MovementController = {}

local WALK_SPEED = 16
local RUN_SPEED = 28
local WALK_FOV = 70
local RUN_FOV = 78

local isRunning = false
local toggleMode = false
local onChangedCallbacks: { (boolean) -> () } = {}

local function applySpeedAndFOV(running: boolean)
	local player = Players.LocalPlayer
	local char = player.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if hum then
		hum.WalkSpeed = if running then RUN_SPEED else WALK_SPEED
	end

	local cam = Workspace.CurrentCamera
	if cam and cam.CameraType == Enum.CameraType.Custom then
		TweenService:Create(
			cam,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ FieldOfView = if running then RUN_FOV else WALK_FOV }
		):Play()
	end
end

local function setRunning(running: boolean)
	if isRunning == running then
		return
	end
	isRunning = running
	applySpeedAndFOV(isRunning)
	for _, cb in onChangedCallbacks do
		task.spawn(cb, isRunning)
	end
end

function MovementController.IsRunning(): boolean
	return isRunning
end

function MovementController.ToggleRun(): boolean
	toggleMode = not isRunning
	setRunning(toggleMode)
	return isRunning
end

function MovementController.OnStateChanged(cb: (boolean) -> ())
	table.insert(onChangedCallbacks, cb)
end

function MovementController.Init()
	local player = Players.LocalPlayer

	local function onCharacterAdded(character: Model)
		local hum = character:WaitForChild("Humanoid", 5)
		if hum and hum:IsA("Humanoid") then
			hum.WalkSpeed = if isRunning then RUN_SPEED else WALK_SPEED
		end
	end

	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end
	player.CharacterAdded:Connect(onCharacterAdded)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			toggleMode = false
			setRunning(true)
		elseif input.KeyCode == Enum.KeyCode.ButtonL3 then
			MovementController.ToggleRun()
		end
	end)

	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			if not toggleMode then
				setRunning(false)
			end
		end
	end)
end

return MovementController
