-- Worlds portal: walking into BeamMap.WorldsPortalZone tells that player's client to open the Worlds menu
-- (Remotes.OpenWorlds). TravelWorld answers the menu's travel button; only Grassland exists so far.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.BeamShared.Config)
local Remotes = require(script.Parent.Remotes)
local Zones = require(script.Parent.Zones)

local Portal = {}

local inside: { [Player]: boolean } = {}

local function travel(player: Player, worldName: unknown): (boolean, string)
	if type(worldName) ~= "string" or #worldName > 40 then
		return false, "Unknown world."
	end
	if not Remotes.allow(player, "TravelWorld", 1) then
		return false, "Slow down!"
	end
	if player:GetAttribute("World") == worldName then
		return true, "You're already here!"
	end
	if table.find(Config.Worlds, worldName) == nil then
		return false, "Coming soon!"
	end
	-- Later: check the unlock, move the player to that world's spawn and set the World attribute.
	return false, "Coming soon!"
end

function Portal.start()
	Remotes.TravelWorld.OnServerInvoke = function(player: Player, ...): (boolean, string)
		if select("#", ...) ~= 1 then
			return false, "Unknown world."
		end
		return travel(player, (...))
	end

	-- edge-triggered: opens once each time the player walks in, not every tick while they stand there
	task.spawn(function()
		while true do
			task.wait(0.2)
			for _, player in Players:GetPlayers() do
				local pos = Zones.rootPosition(player)
				local now = pos ~= nil and Zones.inside(Zones.WorldsPortal, pos)
				if now and not inside[player] and Remotes.allow(player, "OpenWorlds", Config.PortalCooldown) then
					Remotes.OpenWorlds:FireClient(player)
				end
				inside[player] = now or nil
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		inside[player] = nil
	end)
end

return Portal
