-- Beam Power server entry point. Loads saves, sets up leaderstats, starts every system.
-- Lives at ServerScriptService.BeamServer (a Script); the modules are its children.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.BeamShared.Config)

local PlayerData = require(script.PlayerData)
local Stats = require(script.Stats)
local Training = require(script.Training)
local Beam = require(script.Beam)
local Rebirth = require(script.Rebirth)
local Platforms = require(script.Platforms)
local Rewards = require(script.Rewards)
local Portal = require(script.Portal)
local Zones = require(script.Zones)

local function onPlayerAdded(player: Player)
	local profile = PlayerData.load(player)
	if not profile or not player.Parent then
		return
	end
	Stats.setup(player)
	player:SetAttribute("World", Config.Worlds[1]) -- the world the player is in (only Grassland exists so far)
	if Config.FastTrainingPassId ~= 0 then
		task.spawn(function()
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, Config.FastTrainingPassId)
			if ok and owns then
				player:SetAttribute("FastTraining", true)
				Stats.sync(player)
			end
		end)
	end
	local reason = PlayerData.savingDisabledReason()
	if not profile.CanSave then
		player:SetAttribute("SavingOff", true)
		task.delay(3, Stats.notify, player, "Test mode: " .. (reason or "saving is off") .. ".")
	end
end

-- Pets (separate system in ServerScriptService.BeamPets): let it spend Wins and read Rebirths from our save,
-- because leaderstats are only a display copy that Stats.sync overwrites.
task.spawn(function()
	local petsFolder = game:GetService("ServerScriptService"):WaitForChild("BeamPets", 10)
	local petModule = petsFolder and petsFolder:FindFirstChild("PetService")
	if not petModule then
		return
	end
	local PetService = require(petModule)
	PetService.SetEconomy({
		spendWins = function(player: Player, amount: number): boolean
			local data = Stats.data(player)
			if not data or type(amount) ~= "number" or amount ~= amount or amount < 0 or data.Wins < amount then
				return false
			end
			data.Wins -= amount
			Stats.sync(player)
			return true
		end,
		getRebirths = function(player: Player): number
			local data = Stats.data(player)
			return if data then data.Rebirths else 0
		end,
	})
end)

Training.start()
Beam.start()
Rebirth.start()
Platforms.start()
Rewards.start()
Portal.start()

-- Stubs: anything in the map with a "ComingSoon" attribute gets a prompt that just says so.
for _, part in Zones.Map:GetDescendants() do
	local text = part:GetAttribute("ComingSoon")
	if part:IsA("BasePart") and type(text) == "string" then
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Open"
		prompt.ObjectText = text
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = part
		prompt.Triggered:Connect(function(player)
			Stats.notify(player, text .. ": coming soon!")
		end)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
