-- Power ONLY grows while a player stands on an unlocked training platform. No passive gain, no clicking.
-- Gain per second = platform gain x rebirth multiplier (x pets later), up to the power cap.
-- This loop also fires the beam for players standing on the Fire Pad (Config.AutoFireOnPad).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.BeamShared.Config)
local Format = require(ReplicatedStorage.BeamShared.Format)
local Stats = require(script.Parent.Stats)
local Zones = require(script.Parent.Zones)
local Beam = require(script.Parent.Beam)

local Training = {}

local platformsById = {}
for _, p in Config.Platforms do
	platformsById[p.Id] = p
end

local lastLockedHint: { [Player]: number } = {}
local lastMaxHint: { [Player]: number } = {}

local function hint(store: { [Player]: number }, player: Player, text: string)
	local now = os.clock()
	if not store[player] or now - store[player] > 4 then
		store[player] = now
		Stats.notify(player, text)
	end
end

local function gainFor(player: Player, data, platformId: number?, dt: number): number
	if not platformId then
		return 0
	end
	local platform = platformsById[platformId]
	if not platform then
		return 0
	end
	if not Stats.owns(data, platformId) then
		if data.Rebirths < platform.Rebirths then
			hint(lastLockedHint, player, ("Locked: needs %d rebirths"):format(platform.Rebirths))
		else
			hint(lastLockedHint, player, ("Locked: unlock for %s Wins"):format(Format.short(platform.Cost)))
		end
		return 0
	end
	local boost = if RunService:IsStudio() then Config.StudioGainBoost else 1
	return platform.Gain * Stats.powerMultiplier(data, player) * boost * dt
end

local function tick(dt: number)
	for _, player in Players:GetPlayers() do
		local data = Stats.data(player)
		local position = Zones.rootPosition(player)
		if not data or not position then
			continue
		end
		local platformId = Zones.platformAt(position)
		local gained = gainFor(player, data, platformId, dt)
		local cap = Config.PowerCap(data.Rebirths)
		if gained > 0 then
			if data.Power >= cap then
				hint(lastMaxHint, player, "MAX! Rebirth to grow stronger")
			else
				data.Power = math.min(data.Power + gained, cap)
			end
			player:SetAttribute("PowerPerSecond", if data.Power >= cap then 0 else gained / dt)
		else
			player:SetAttribute("PowerPerSecond", 0)
		end
		player:SetAttribute("OnPlatform", platformId or 0)
		Stats.sync(player)

		if Config.AutoFireOnPad and Zones.onFirePad(position) then
			Beam.tryFire(player)
		end
	end
end

function Training.start()
	task.spawn(function()
		while true do
			local dt = math.min(task.wait(Config.TrainTick), 1)
			tick(dt)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastLockedHint[player] = nil
		lastMaxHint[player] = nil
	end)
end

return Training
