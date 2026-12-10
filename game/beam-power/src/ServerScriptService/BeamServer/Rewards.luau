-- Codes (Shop > Codes box) and daily login rewards (Daily window).
-- RemoteFunctions RedeemCode(code) and ClaimDaily("day1".."day7") both return ok, message.
-- Every value comes from Config; the client only sends the code text or the day it pressed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.BeamShared.Config)
local Format = require(ReplicatedStorage.BeamShared.Format)
local Remotes = require(script.Parent.Remotes)
local Stats = require(script.Parent.Stats)

local Rewards = {}

-- Optional hook into the pets system for free egg hatches (daily days 3, 6, 7).
local function petService(): any
	local folder = ServerScriptService:FindFirstChild("BeamPets")
	local module = folder and folder:FindFirstChild("PetService")
	if not module then
		return nil
	end
	local ok, service = pcall(require, module)
	return if ok then service else nil
end

-- Pays one reward. Returns the text shown to the player.
local function pay(player: Player, data, reward): string
	if reward.Kind == "Power" then
		local cap = Config.PowerCap(data.Rebirths)
		data.Power = math.min(data.Power + reward.Amount, math.max(cap, data.Power))
		return "+" .. Format.short(reward.Amount) .. " Power"
	elseif reward.Kind == "Wins" then
		data.Wins += reward.Amount
		return "+" .. Format.short(reward.Amount) .. " Wins"
	elseif reward.Kind == "Boost" then
		local now = os.time()
		data.BoostUntil = math.max(data.BoostUntil, now) + reward.Minutes * 60
		return ("x%d Power for %d minutes"):format(Config.BoostMultiplier, reward.Minutes)
	elseif reward.Kind == "Egg" then
		local pets = petService()
		if pets and type(pets.GrantFreeHatch) == "function" then
			local ok, result = pcall(pets.GrantFreeHatch, player, reward.Egg)
			if ok and result then
				return "a free " .. reward.Egg .. " Egg hatch"
			end
		end
		data.Wins += reward.FallbackWins
		return "+" .. Format.short(reward.FallbackWins) .. " Wins (for a " .. reward.Egg .. " Egg)"
	end
	return "a reward"
end

function Rewards.redeem(player: Player, code: any): (boolean, string)
	if type(code) ~= "string" or #code == 0 or #code > 30 or not utf8.len(code) then
		return false, "That code doesn't work"
	end
	local key = string.upper((string.gsub(code, "%s", "")))
	local reward = Config.Codes[key]
	local data = Stats.data(player)
	if not reward or not data then
		return false, "That code doesn't work"
	end
	if table.find(data.Codes, key) then
		return false, "You already used this code"
	end
	-- no yields between the check above and these writes
	table.insert(data.Codes, key)
	local text = pay(player, data, reward)
	Stats.sync(player)
	return true, "Code claimed: " .. text .. "!"
end

function Rewards.claimDaily(player: Player, dayId: any): (boolean, string)
	local data = Stats.data(player)
	if not data or type(dayId) ~= "string" then
		return false, "Try again"
	end
	local day = tonumber(string.match(dayId, "^day(%d)$"))
	if not day or day < 1 or day > #Config.DailyRewards then
		return false, "Try again"
	end
	local now = os.time()
	if data.DailyLast > 0 and now - data.DailyLast > Config.DailyResetHours * 3600 then
		data.DailyNext = 1 -- streak broken
	end
	if data.DailyLast > 0 and now - data.DailyLast < Config.DailyCooldownHours * 3600 then
		local wait = data.DailyLast + Config.DailyCooldownHours * 3600 - now
		return false, ("Come back in %dh %dm"):format(wait // 3600, (wait % 3600) // 60)
	end
	if day ~= data.DailyNext then
		return false, ("Claim Day %d first"):format(data.DailyNext)
	end
	data.DailyLast = now
	data.DailyNext = if day >= #Config.DailyRewards then 1 else day + 1
	local text = pay(player, data, Config.DailyRewards[day])
	Stats.sync(player)
	return true, ("Day %d: %s!"):format(day, text)
end

function Rewards.start()
	Remotes.RedeemCode.OnServerInvoke = function(player, code, ...)
		if not Remotes.allow(player, "code", 1) then
			return false, "Slow down a little"
		end
		if select("#", ...) ~= 0 then
			return false, "That code doesn't work"
		end
		return Rewards.redeem(player, code)
	end
	Remotes.ClaimDaily.OnServerInvoke = function(player, dayId, ...)
		if not Remotes.allow(player, "daily", 1) then
			return false, "Slow down a little"
		end
		if select("#", ...) ~= 0 then
			return false, "Try again"
		end
		return Rewards.claimDaily(player, dayId)
	end
end

return Rewards
