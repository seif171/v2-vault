-- Keeps what players can see in step with their save:
--   leaderstats: Power, Wins, Rebirths (NumberValue)
--   player attributes: RebirthCost, PowerCap, AtMaxPower, PowerMultiplier, OwnedPlatforms ("1,2,3"),
--                      PowerPerSecond, OnPlatform, SavingOff, BoostUntil, DailyNext, DailyReadyAt
-- Other code changes profile.Data, then calls Stats.sync(player).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.BeamShared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Remotes = require(script.Parent.Remotes)

local Stats = {}

function Stats.data(player: Player): PlayerData.Data?
	local profile = PlayerData.get(player)
	return if profile then profile.Data else nil
end

function Stats.owns(data: PlayerData.Data, platformId: number): boolean
	return table.find(data.Platforms, platformId) ~= nil
end

-- Total power gain multiplier: rebirths x pets x Fast Training pass x timed boost (codes, daily day 5).
-- The pets system (server side) sets the player attribute "PetMultiplier" (1 = no bonus).
-- "FastTraining" is set true by Main when the player owns the Fast Training gamepass.
function Stats.powerMultiplier(data: PlayerData.Data, player: Player?): number
	local mult = Config.RebirthMultiplier(data.Rebirths)
	if player then
		local pet = player:GetAttribute("PetMultiplier")
		if type(pet) == "number" and pet == pet and pet >= 1 and pet < 1e9 then
			mult *= pet
		end
		if player:GetAttribute("FastTraining") == true then
			mult *= Config.FastTrainingMultiplier
		end
	end
	if data.BoostUntil > os.time() then
		mult *= Config.BoostMultiplier
	end
	return mult
end

function Stats.setup(player: Player)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, name in { "Power", "Wins", "Rebirths" } do
		local v = Instance.new("NumberValue")
		v.Name = name
		v.Parent = folder
	end
	folder.Parent = player
	player:SetAttribute("PowerPerSecond", 0)
	Stats.sync(player)
end

function Stats.sync(player: Player)
	local data = Stats.data(player)
	local folder = player:FindFirstChild("leaderstats")
	if not data or not folder then
		return
	end
	(folder :: any).Power.Value = math.floor(data.Power);
	(folder :: any).Wins.Value = math.floor(data.Wins);
	(folder :: any).Rebirths.Value = data.Rebirths
	local cap = Config.PowerCap(data.Rebirths)
	player:SetAttribute("RebirthCost", Config.RebirthCost(data.Rebirths))
	player:SetAttribute("PowerCap", cap)
	player:SetAttribute("AtMaxPower", data.Power >= cap)
	player:SetAttribute("PowerMultiplier", Stats.powerMultiplier(data, player))
	local ids = {}
	for _, id in data.Platforms do
		table.insert(ids, tostring(id))
	end
	player:SetAttribute("OwnedPlatforms", table.concat(ids, ","))
	player:SetAttribute("BoostUntil", data.BoostUntil)
	player:SetAttribute("DailyNext", data.DailyNext)
	player:SetAttribute("DailyReadyAt", if data.DailyLast == 0 then 0 else data.DailyLast + Config.DailyCooldownHours * 3600)
end

function Stats.notify(player: Player, text: string)
	Remotes.Notify:FireClient(player, text)
end

return Stats
