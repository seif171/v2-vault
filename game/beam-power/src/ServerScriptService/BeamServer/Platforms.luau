-- Unlocking training platforms with Wins. Each one costs Wins once, needs enough rebirths,
-- and stays unlocked through rebirths. Two ways in: the prompt on each locked platform,
-- or the RequestUnlockPlatform remote (a shop menu button).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.BeamShared.Config)
local Format = require(ReplicatedStorage.BeamShared.Format)
local Remotes = require(script.Parent.Remotes)
local Stats = require(script.Parent.Stats)
local Zones = require(script.Parent.Zones)

local Platforms = {}

local byId = {}
for _, p in Config.Platforms do
	byId[p.Id] = p
end

function Platforms.tryUnlock(player: Player, id: number): boolean
	local platform = byId[id]
	local data = Stats.data(player)
	if not platform or not data then
		return false
	end
	if Stats.owns(data, id) then
		Stats.notify(player, platform.Name .. " is already yours. Stand on it to train!")
		return false
	end
	if data.Rebirths < platform.Rebirths then
		Stats.notify(player, ("%s needs %d rebirths."):format(platform.Name, platform.Rebirths))
		return false
	end
	if data.Wins < platform.Cost then
		Stats.notify(player, ("%s costs %s Wins (you have %s)."):format(platform.Name, Format.short(platform.Cost), Format.short(data.Wins)))
		return false
	end
	-- no yields between the checks above and these writes
	data.Wins -= platform.Cost
	table.insert(data.Platforms, id)
	Stats.sync(player)
	Stats.notify(player, ("Unlocked %s! +%s Power per second while you stand on it."):format(platform.Name, Format.short(platform.Gain)))
	return true
end

function Platforms.start()
	for id, pad in Zones.Pads do
		local platform = byId[id]
		if platform and platform.Cost > 0 then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "UnlockPrompt"
			prompt.ActionText = "Unlock (" .. Format.short(platform.Cost) .. " Wins)"
			prompt.ObjectText = platform.Name
			prompt.HoldDuration = 0.5
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt.Parent = pad
			prompt.Triggered:Connect(function(player)
				if Remotes.allow(player, "unlock", 0.5) then
					Platforms.tryUnlock(player, id)
				end
			end)
		end
	end

	Remotes.RequestUnlockPlatform.OnServerEvent:Connect(function(player, id, ...)
		if not Remotes.allow(player, "unlock", 0.5) then
			return
		end
		if select("#", ...) ~= 0 or type(id) ~= "number" or id ~= id or id ~= math.floor(id) or not byId[id] then
			return
		end
		Platforms.tryUnlock(player, id)
	end)
end

return Platforms
