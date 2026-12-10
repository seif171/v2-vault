-- Creates every remote in one place (ReplicatedStorage.BeamShared.Remotes) and holds a tiny rate limiter.
-- Clients only send requests ("I want to rebirth"); the server decides everything.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local shared = ReplicatedStorage:WaitForChild("BeamShared")
local folder = shared:FindFirstChild("Remotes")
if folder then
	folder:Destroy() -- always rebuild from the list below, so no stray remotes survive
end
folder = Instance.new("Folder")
folder.Name = "Remotes"

local function event(name: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = folder
	return r
end

local function func(name: string): RemoteFunction
	local r = Instance.new("RemoteFunction")
	r.Name = name
	r.Parent = folder
	return r
end

local Remotes = {
	-- client -> server
	RequestRebirth = event("RequestRebirth"), -- no arguments
	RequestFire = event("RequestFire"), -- no arguments; only works while standing on the Fire Pad
	RequestUnlockPlatform = event("RequestUnlockPlatform"), -- (platformId: number)
	RedeemCode = func("RedeemCode"), -- (code: string) -> ok: boolean, message: string
	ClaimDaily = func("ClaimDaily"), -- (dayId: "day1".."day7") -> ok: boolean, message: string
	TravelWorld = func("TravelWorld"), -- (worldName: string) -> ok: boolean, message: string
	-- server -> client
	Notify = event("Notify"), -- (text: string)
	BeamFired = event("BeamFired"), -- (shooter: Player, wallsBroken: number, stoppedAtWall: number)
	OpenWorlds = event("OpenWorlds"), -- no arguments; the player walked into the Worlds portal, so open the Worlds menu
}
folder.Parent = shared

-- Rate limit: returns true if this player may do `action` now (at most once per `seconds`).
local last: { [Player]: { [string]: number } } = {}
function Remotes.allow(player: Player, action: string, seconds: number): boolean
	local now = os.clock()
	local byAction = last[player]
	if not byAction then
		byAction = {}
		last[player] = byAction
	end
	local t = byAction[action]
	if t and now - t < seconds then
		return false
	end
	byAction[action] = now
	return true
end

Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
end)

return Remotes
