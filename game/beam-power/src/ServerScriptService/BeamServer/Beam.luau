-- Firing the beam: it goes down the track and breaks every wall the player's power is high enough for,
-- in order, stopping at the first wall it can't break (too weak, or a Rebirth Gate not yet opened).
-- Each broken wall pays its Wins. Firing does not use up power. The server decides everything;
-- clients only draw the beam and the breaking glass (BeamFired event).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.BeamShared.Config)
local Format = require(ReplicatedStorage.BeamShared.Format)
local Remotes = require(script.Parent.Remotes)
local Stats = require(script.Parent.Stats)
local Zones = require(script.Parent.Zones)

local Beam = {}

local lastFire: { [Player]: number } = {}

-- Pure maths, easy to test: how many walls in a row this power and rebirth count can break.
function Beam.wallsBroken(power: number, rebirths: number): (number, number)
	local broken, wins = 0, 0
	for _, wall in Config.Walls do
		if rebirths < wall.Rebirths or power < wall.Power then
			break
		end
		broken += 1
		wins += wall.Wins
	end
	return broken, wins
end

function Beam.tryFire(player: Player): boolean
	local now = os.clock()
	if lastFire[player] and now - lastFire[player] < Config.FireCooldown then
		return false
	end
	local data = Stats.data(player)
	if not data then
		return false
	end
	lastFire[player] = now

	local broken, wins = Beam.wallsBroken(data.Power, data.Rebirths)
	data.Wins += wins
	Stats.sync(player)
	Remotes.BeamFired:FireAllClients(player, broken, broken + 1)

	local nextWall = Config.Walls[broken + 1]
	local msg
	if broken > 0 then
		msg = ("Smashed %d wall%s! +%s Wins."):format(broken, if broken == 1 then "" else "s", Format.short(wins))
	else
		msg = "Your beam bounced off!"
	end
	if not nextWall then
		msg ..= " You broke every wall!"
	elseif data.Rebirths < nextWall.Rebirths then
		msg ..= (" Next: Rebirth Gate (needs %d rebirths)."):format(nextWall.Rebirths)
	else
		msg ..= (" Next wall needs %s Power."):format(Format.short(nextWall.Power))
	end
	Stats.notify(player, msg)
	return true
end

function Beam.start()
	Remotes.RequestFire.OnServerEvent:Connect(function(player, ...)
		if not Remotes.allow(player, "fire", 0.5) then
			return
		end
		if select("#", ...) ~= 0 then
			return
		end
		local position = Zones.rootPosition(player)
		if not position or not Zones.onFirePad(position) then
			Stats.notify(player, "Stand on the Fire Pad to fire your beam.")
			return
		end
		Beam.tryFire(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastFire[player] = nil
	end)
end

return Beam
