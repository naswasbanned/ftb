--!strict
-- Dedicated 3D Co-op Raid Boss Arena Controller (PRD v2.1 Step 5)
-- Spawns 1 colossal Stage 5 Titan Raid Boss + up to 15 Player Beasts in Workspace.Arenas.RaidEventArena
-- with a sweeping heroic low-angle camera, Boss AoE shockwave ring, and BeastAnimator action hooks!

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared:WaitForChild("Types") :: ModuleScript)
local Theme = require(Shared:WaitForChild("Theme") :: ModuleScript)
local BeastModelBuilder =
	require(Shared:WaitForChild("Visuals"):WaitForChild("BeastModelBuilder") :: ModuleScript)
local CombatVFX = require(Shared:WaitForChild("VFX"):WaitForChild("CombatVFX") :: ModuleScript)

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Trove = require(Packages:WaitForChild("Trove") :: ModuleScript)

local BeastAnimator = require(script.Parent:WaitForChild("BeastAnimator") :: ModuleScript)
local ShaderController = require(script.Parent:WaitForChild("ShaderController") :: ModuleScript)

type RaidBattleState = Types.RaidBattleState
type TurnEvent = Types.TurnEvent

local RaidArenaController = {}

local ActiveTrove: any = nil
local VisualFolder: Folder? = nil
local BossModel: Model? = nil
local BossBody: BasePart? = nil
local UnitModels: { [number]: { Model: Model, Body: BasePart, HomeCF: CFrame, KnockedOut: boolean } } =
	{}
local SavedCameraType: Enum.CameraType? = nil
local BaseCamCF: CFrame? = nil

local FALLBACK_ORIGIN = Vector3.new(0, 260, -720)

local function getRaidArena(): Model?
	local arenas = Workspace:FindFirstChild("Arenas")
	local ra = if arenas then arenas:FindFirstChild("RaidEventArena") else nil
	return if ra and ra:IsA("Model") then ra else nil
end

local function spawnDmgPop(pos: Vector3, text: string, color: Color3, big: boolean)
	if not VisualFolder then
		return
	end
	local anchor = Instance.new("Part")
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CFrame = CFrame.new(pos + Vector3.new(0, 5, 0))
	anchor.Parent = VisualFolder

	local bb = Instance.new("BillboardGui")
	bb.Size = if big then UDim2.fromOffset(230, 58) else UDim2.fromOffset(170, 44)
	bb.AlwaysOnTop = true
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.TextColor3 = color
	lbl.Font = Theme.Font.Body
	lbl.TextScaled = true
	lbl.Text = text
	lbl.Parent = bb

	local st = Instance.new("UIStroke")
	st.Color = Theme.Color.Outline
	st.Thickness = 2.8
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Parent = lbl

	TweenService:Create(
		anchor,
		TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = anchor.CFrame * CFrame.new(0, 6.5, 0) }
	):Play()
	TweenService:Create(lbl, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
	}):Play()
	task.delay(0.9, function()
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

local function shakeCamera(intensity: number)
	local cam = Workspace.CurrentCamera
	local base = BaseCamCF
	if not cam or not base then
		return
	end
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 0.22 and VisualFolder do
			local decay = 1 - (os.clock() - t0) / 0.22
			cam.CFrame = base
				* CFrame.new(
					(math.random() - 0.5) * 2 * intensity * decay,
					(math.random() - 0.5) * 2 * intensity * decay,
					0
				)
			task.wait()
		end
		if VisualFolder and BaseCamCF then
			cam.CFrame = BaseCamCF
		end
	end)
end

function RaidArenaController.StartRaid(state: RaidBattleState)
	RaidArenaController.EndRaid()

	ActiveTrove = Trove.new()
	local folder = Instance.new("Folder")
	folder.Name = "LocalRaidVisuals"
	folder.Parent = Workspace
	VisualFolder = folder
	ActiveTrove:Add(folder)
	UnitModels = {}

	local arena = getRaidArena()
	local bossMarker = if arena then arena:FindFirstChild("RaidBossSpawn") else nil
	local bossCF = if bossMarker and bossMarker:IsA("BasePart")
		then bossMarker.CFrame
		else CFrame.lookAt(
			FALLBACK_ORIGIN + Vector3.new(0, 2.8, -36),
			FALLBACK_ORIGIN + Vector3.new(0, 2.8, 20)
		)

	-- Spawn Colossal Stage 5 Titan Raid Boss!
	local bModel, bBody = BeastModelBuilder.Build({
		SpeciesId = state.BossSpeciesId,
		Level = 100,
		Stage = 5,
		Mutations = { "FlameCollar", "VoidRing" },
		CFrame = bossCF,
		Name = "TitanRaidBoss",
		Parent = folder,
		IsBattle = false, -- Full massive Titan scale!
		IsEnemy = true,
	})
	BossModel = bModel
	BossBody = bBody

	-- Spawn up to 15 Party Beasts in staggered semi-circular arcs!
	for _, u in state.Units do
		local marker = if arena
			then arena:FindFirstChild("RaidPlayerSpawn_" .. u.SlotIndex)
			else nil
		local uCF: CFrame
		if marker and marker:IsA("BasePart") then
			uCF = marker.CFrame
		else
			local frac = (u.SlotIndex - 0.5) / math.max(1, #state.Units)
			local ang = math.rad(-52 + frac * 104)
			local pos = bossCF.Position + Vector3.new(math.sin(ang) * 46, -2.0, math.cos(ang) * 46)
			uCF = CFrame.lookAt(pos, Vector3.new(bossCF.Position.X, pos.Y, bossCF.Position.Z))
		end

		local m, body = BeastModelBuilder.Build({
			SpeciesId = u.Fighter.SpeciesId,
			Level = u.Fighter.Level,
			Stage = u.Fighter.Stage,
			Mutations = u.Fighter.Cosmetics or {},
			CFrame = uCF,
			Name = "RaidUnit_" .. u.SlotIndex,
			Parent = folder,
			IsBattle = true,
			IsEnemy = false,
		})
		UnitModels[u.SlotIndex] = {
			Model = m,
			Body = body,
			HomeCF = uCF,
			KnockedOut = false,
		}
	end

	-- Sweeping Low Heroic Raid Camera!
	local cam = Workspace.CurrentCamera
	if cam then
		SavedCameraType = cam.CameraType
		cam.CameraType = Enum.CameraType.Scriptable
		local camMarker = if arena then arena:FindFirstChild("RaidCameraAnchor") else nil
		local camCF = if camMarker and camMarker:IsA("BasePart")
			then camMarker.CFrame
			else CFrame.lookAt(
				FALLBACK_ORIGIN + Vector3.new(54, 24, 52),
				FALLBACK_ORIGIN + Vector3.new(0, 10, -16)
			)
		BaseCamCF = camCF
		TweenService:Create(
			cam,
			TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = camCF }
		):Play()
	end
	ShaderController.SetBattleMood("Raid")
end

function RaidArenaController.PlayEvents(events: { TurnEvent }, state: RaidBattleState)
	task.spawn(function()
		local playedBossCleave = false
		for _, ev in events do
			if not VisualFolder then
				break
			end
			if ev.ActorSide == "Player" and ev.Kind == "Move" and ev.ActorSlot then
				local unit = UnitModels[ev.ActorSlot]
				if unit and BossModel and BossBody then
					BeastAnimator.PlayAction(unit.Model, "Attack")
					BeastAnimator.PlayAction(BossModel, "Hurt")
					local uElem = "Pyro"
					for _, u in state.Units do
						if u.SlotIndex == ev.ActorSlot then
							uElem = u.Fighter.Element
							break
						end
					end
					CombatVFX.PlayElementalStrike(
						unit.Body.Position,
						BossBody.Position,
						uElem,
						ev.IsCrit == true,
						(ev.Damage or 0) >= 65,
						BossModel,
						VisualFolder
					)
					spawnDmgPop(
						BossBody.Position + Vector3.new(math.random(-4, 4), 2, math.random(-3, 3)),
						string.format("-%d%s", ev.Damage or 0, if ev.IsCrit then " CRIT!" else ""),
						if ev.IsCrit then Theme.Color.Gold else Theme.Color.Cream,
						ev.IsCrit == true
					)
				end
			elseif ev.ActorSide == "Enemy" and ev.Kind == "Move" and ev.TargetSlot then
				local target = UnitModels[ev.TargetSlot]
				if BossModel and BossBody and not playedBossCleave then
					playedBossCleave = true
					BeastAnimator.PlayAction(BossModel, "Attack")
					CombatVFX.PlayRaidBossCleave(BossBody.Position, state.BossElement, VisualFolder)
					shakeCamera(0.85)
				end
				if target then
					BeastAnimator.PlayAction(target.Model, "Hurt")
					if BossBody then
						CombatVFX.PlayElementalStrike(
							BossBody.Position,
							target.Body.Position,
							state.BossElement,
							false,
							false,
							target.Model,
							VisualFolder
						)
					end
					spawnDmgPop(
						target.Body.Position,
						string.format("-%d", ev.Damage or 0),
						Theme.Color.Danger,
						false
					)
				end
			end
			task.wait(0.12)
		end

		-- Sync KO states
		for _, u in state.Units do
			local vis = UnitModels[u.SlotIndex]
			if vis and u.Fighter.HP <= 0 and not vis.KnockedOut then
				vis.KnockedOut = true
				BeastAnimator.PlayAction(vis.Model, "Faint")
			end
		end
		if state.BossHP <= 0 and BossModel then
			BeastAnimator.PlayAction(BossModel, "Faint")
			for _, vis in UnitModels do
				if not vis.KnockedOut then
					BeastAnimator.PlayAction(vis.Model, "Happy")
				end
			end
		end
	end)
end

function RaidArenaController.EndRaid()
	if ActiveTrove then
		ActiveTrove:Destroy()
		ActiveTrove = nil
	end
	VisualFolder = nil
	BossModel = nil
	BossBody = nil
	UnitModels = {}
	BaseCamCF = nil
	ShaderController.SetBattleMood("None")

	local cam = Workspace.CurrentCamera
	if cam and SavedCameraType then
		cam.CameraType = SavedCameraType
		local char = Players.LocalPlayer.Character
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
		end
		SavedCameraType = nil
	end
end

return RaidArenaController
