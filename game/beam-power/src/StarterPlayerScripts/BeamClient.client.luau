-- Client visuals only (no game logic): draws the beam when anyone fires, hides the glass the local player
-- broke for a few seconds, hides Rebirth Gates the local player has already opened, and spins the portal swirl.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("BeamShared"):WaitForChild("Config"))
local remotes = ReplicatedStorage.BeamShared:WaitForChild("Remotes")
local map = Workspace:WaitForChild("BeamMap")
local walls = map:WaitForChild("Track"):WaitForChild("Walls")
local gates = map.Track:WaitForChild("Gates")
local beamStart = map:WaitForChild("BeamStart") :: BasePart

local player = Players.LocalPlayer

local function glassOf(index: number): BasePart?
	local model = walls:FindFirstChild("Wall_" .. index)
	local glass = model and model:FindFirstChild("Glass")
	return if glass and glass:IsA("BasePart") then glass else nil
end

local function drawBeam(toZ: number, color: Color3)
	local from = beamStart.Position
	local length = math.abs(from.Z - toZ)
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(length, 3, 3)
	beam.CFrame = CFrame.new(from.X, from.Y, from.Z - length / 2) * CFrame.Angles(0, math.rad(90), 0)
	beam.Parent = Workspace
	TweenService:Create(beam, TweenInfo.new(0.6), { Transparency = 1, Size = Vector3.new(length, 0.5, 0.5) }):Play()
	task.delay(0.7, beam.Destroy, beam)
end

local function shatter(glass: BasePart)
	local old = glass.Transparency
	glass.Transparency = 1
	glass.CanCollide = false
	local label = glass:FindFirstChild("Label")
	if label then
		(label :: BillboardGui).Enabled = false
	end
	for _ = 1, 6 do
		local shard = Instance.new("Part")
		shard.Size = Vector3.new(2, 2, 0.3)
		shard.Color = glass.Color
		shard.Material = Enum.Material.Glass
		shard.Transparency = 0.3
		shard.CanCollide = false
		shard.CFrame = glass.CFrame * CFrame.new(math.random(-15, 15), math.random(-8, 8), 0)
		shard.AssemblyLinearVelocity = Vector3.new(math.random(-20, 20), math.random(10, 30), math.random(-30, -10))
		shard.Parent = Workspace
		task.delay(1.2, shard.Destroy, shard)
	end
	task.delay(Config.FireCooldown - 0.3, function()
		glass.Transparency = old
		glass.CanCollide = true
		if label then
			(label :: BillboardGui).Enabled = true
		end
	end)
end

remotes:WaitForChild("BeamFired").OnClientEvent:Connect(function(shooter: Player, broken: number, stopAt: number)
	if typeof(shooter) ~= "Instance" or type(broken) ~= "number" or type(stopAt) ~= "number" then
		return
	end
	local stopGlass = glassOf(stopAt)
	local toZ = if stopGlass then stopGlass.Position.Z else beamStart.Position.Z - 1500
	drawBeam(toZ, if shooter == player then Color3.new(1, 1, 0.8) else Color3.fromHex("bfe9ff"))
	if shooter == player then
		for i = 1, broken do
			local glass = glassOf(i)
			if glass then
				task.delay(i * 0.03, shatter, glass)
			end
		end
	end
end)

-- Rebirth Gates: hide the ones this player has opened
local function refreshGates()
	local rebirths = 0
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Rebirths")
	if value then
		rebirths = (value :: NumberValue).Value
	end
	for _, gate in gates:GetChildren() do
		local need = gate:GetAttribute("Rebirths") or 0
		if gate:IsA("BasePart") then
			gate.LocalTransparencyModifier = if rebirths >= need then 1 else 0
			local label = gate:FindFirstChild("Label")
			if label then
				(label :: BillboardGui).Enabled = rebirths < need
			end
		end
	end
end
task.spawn(function()
	local stats = player:WaitForChild("leaderstats")
	local value = stats:WaitForChild("Rebirths") :: NumberValue
	value.Changed:Connect(refreshGates)
	refreshGates()
end)

-- Worlds portal: spin the swirl (if the portal model has one) around its pivot
task.spawn(function()
	local stage = map:WaitForChild("Stage")
	local portalModel = stage:WaitForChild("WorldsPortal", 10)
	local swirl = portalModel and portalModel:FindFirstChild("Swirl")
	if not swirl or not swirl:IsA("Model") then
		return
	end
	local base = swirl:GetPivot()
	local angle = 0
	game:GetService("RunService").RenderStepped:Connect(function(dt)
		angle = (angle + dt * 2) % (math.pi * 2)
		swirl:PivotTo(base * CFrame.Angles(0, 0, -angle))
	end)
end)
