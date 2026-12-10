-- Rebirth: when Power reaches the rebirth cost, Power and Wins go back to 0 and Rebirths goes up by 1
-- (permanent x1.6 power gain each time, and a higher power cap). Kept: unlocked platforms, pets.
-- Two ways in: the Rebirth altar's prompt in the map, or the RequestRebirth remote (the menu button).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.BeamShared.Config)
local Format = require(ReplicatedStorage.BeamShared.Format)
local Remotes = require(script.Parent.Remotes)
local Stats = require(script.Parent.Stats)
local Zones = require(script.Parent.Zones)

local Rebirth = {}

function Rebirth.try(player: Player): boolean
	local data = Stats.data(player)
	if not data then
		return false
	end
	local cost = Config.RebirthCost(data.Rebirths)
	if data.Power < cost then
		Stats.notify(player, ("Rebirth needs %s Power (you have %s)."):format(Format.short(cost), Format.short(data.Power)))
		return false
	end
	-- no yields between the check above and these writes
	data.Rebirths += 1
	data.Power = 0
	data.Wins = 0
	Stats.sync(player)
	local mult = Config.RebirthMultiplier(data.Rebirths)
	local multText = if mult < 1000 then string.format("%.1f", mult) else Format.short(mult)
	Stats.notify(player, ("Rebirth %d! Your power now grows x%s faster."):format(data.Rebirths, multText))
	return true
end

function Rebirth.start()
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Rebirth"
	prompt.ObjectText = "Rebirth Altar"
	prompt.HoldDuration = 1
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = Zones.RebirthAltar
	prompt.Triggered:Connect(function(player)
		if Remotes.allow(player, "rebirth", 1) then
			Rebirth.try(player)
		end
	end)

	Remotes.RequestRebirth.OnServerEvent:Connect(function(player, ...)
		if not Remotes.allow(player, "rebirth", 1) then
			return
		end
		if select("#", ...) ~= 0 then
			return
		end
		Rebirth.try(player)
	end)
end

return Rebirth
