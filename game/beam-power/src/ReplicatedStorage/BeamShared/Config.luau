-- Beam Power: every game number lives here, so changing the balance never means touching game logic.
-- Numbers come from the design doc "+1 Beam Power: progression and map (v1)" and are first guesses.

local Config = {}

-- Studio-only speed-up for testing. Power gain is multiplied by this ONLY inside Studio playtests.
-- Leave at 1 for a real feel; set to 100 or 1000 to rush through walls and rebirths while testing.
Config.StudioGainBoost = 1

-- How often (seconds) the server adds power to players standing on a platform.
Config.TrainTick = 0.25

-- Gamepasses (put the real ids here after creating them on the Creator Dashboard; 0 = not set up yet)
Config.FastTrainingPassId = 0
Config.FastTrainingMultiplier = 1.5

-- Timed power boost (from codes and daily day 5)
Config.BoostMultiplier = 2

-- Codes: type in the Shop's Codes box. Keys are UPPER CASE. Each player can use each code once.
-- Reward kinds: Boost (x2 power for Minutes), Wins (amount), Power (amount, still capped).
Config.Codes = {
	BEAMLAUNCH = { Kind = "Boost", Minutes = 15 },
	GLASS = { Kind = "Wins", Amount = 100 },
}

-- Daily rewards: claim one a day in order (day1..day7), then it starts again.
-- Miss more than DailyResetHours and the streak goes back to day 1.
-- Kinds: Power (capped), Boost, Wins, Egg (free hatch from the pets system; falls back to Wins).
Config.DailyCooldownHours = 20
Config.DailyResetHours = 48
Config.DailyRewards = {
	{ Kind = "Power", Amount = 500 },
	{ Kind = "Power", Amount = 1_000 },
	{ Kind = "Egg", Egg = "Sprout", FallbackWins = 150 },
	{ Kind = "Power", Amount = 5_000 },
	{ Kind = "Boost", Minutes = 15 },
	{ Kind = "Egg", Egg = "Meadow", FallbackWins = 2_500 },
	{ Kind = "Egg", Egg = "Grove", FallbackWins = 25_000 },
}

-- Firing
-- Worlds, in travel order. Only the first is built; the Worlds menu shows the rest as "Coming soon".
Config.Worlds = { "Grassland" }
Config.PortalCooldown = 3 -- seconds before walking into the portal can open the Worlds menu again

Config.FireCooldown = 4 -- seconds between shots; glass also grows back after this long
Config.AutoFireOnPad = true -- standing on the Fire Pad fires by itself (no clicking needed)

-- Rebirth: rebirth k costs RebirthBaseCost * RebirthCostGrowth^(k-1) power
Config.RebirthBaseCost = 40_000
Config.RebirthCostGrowth = 2.5
Config.RebirthMultiplierBase = 1.6 -- power multiplier is 1.6^rebirths

function Config.RebirthCost(currentRebirths: number): number
	return Config.RebirthBaseCost * Config.RebirthCostGrowth ^ currentRebirths
end

function Config.RebirthMultiplier(rebirths: number): number
	return Config.RebirthMultiplierBase ^ rebirths
end

-- Power stops growing at PowerCapFactor x the next rebirth cost (80K before the first rebirth).
-- Only rebirthing raises the cap. The HUD shows "MAX! Rebirth to grow stronger" when it is reached.
Config.PowerCapFactor = 2

function Config.PowerCap(currentRebirths: number): number
	return Config.PowerCapFactor * Config.RebirthCost(currentRebirths)
end

-- Training platforms, in order along the training column. Id 1 is the free starter.
-- Gain = power per second; Rebirths = rebirths needed to unlock; Cost = Wins to unlock (once, kept on rebirth).
export type Platform = { Id: number, Name: string, Gain: number, Rebirths: number, Cost: number }
Config.Platforms = {
	{ Id = 1, Name = "Starter", Gain = 3, Rebirths = 0, Cost = 0 },
	{ Id = 2, Name = "Platform 1", Gain = 6, Rebirths = 0, Cost = 200 },
	{ Id = 3, Name = "Platform 2", Gain = 9, Rebirths = 0, Cost = 1_000 },
	{ Id = 4, Name = "Platform 3", Gain = 15, Rebirths = 0, Cost = 3_000 },
	{ Id = 5, Name = "Platform 4", Gain = 24, Rebirths = 0, Cost = 15_000 },
	{ Id = 6, Name = "Platform 5", Gain = 36, Rebirths = 1, Cost = 65_000 },
	{ Id = 7, Name = "Platform 6", Gain = 60, Rebirths = 3, Cost = 300_000 },
	{ Id = 8, Name = "Platform 7", Gain = 90, Rebirths = 5, Cost = 1_300_000 },
	{ Id = 9, Name = "Platform 8", Gain = 150, Rebirths = 7, Cost = 6_500_000 },
	{ Id = 10, Name = "Platform 9", Gain = 240, Rebirths = 10, Cost = 33_000_000 },
	{ Id = 11, Name = "Platform 10", Gain = 390, Rebirths = 12, Cost = 160_000_000 },
	{ Id = 12, Name = "Platform 11", Gain = 600, Rebirths = 15, Cost = 850_000_000 },
	{ Id = 13, Name = "Platform 12", Gain = 960, Rebirths = 17, Cost = 4_500_000_000 },
	{ Id = 14, Name = "Platform 13", Gain = 1_500, Rebirths = 20, Cost = 22_000_000_000 },
	{ Id = 15, Name = "Platform 14", Gain = 2_400, Rebirths = 22, Cost = 110_000_000_000 },
} :: { Platform }

-- Glass sections on the track. Each has 10 walls; power and Wins grow evenly (geometric) from first to last.
-- Colours are only used by the map builder and the client effects.
export type Section = {
	Name: string,
	Rebirths: number,
	FirstPower: number,
	LastPower: number,
	FirstWins: number,
	LastWins: number,
	Glass: Color3,
	Frame: Color3,
	Floor: Color3,
}
Config.WallsPerSection = 10
Config.Sections = {
	{ Name = "Window", Rebirths = 0, FirstPower = 10, LastPower = 5_000, FirstWins = 1, LastWins = 15,
		Glass = Color3.fromHex("bfe9ff"), Frame = Color3.fromHex("ffffff"), Floor = Color3.fromHex("6fcf5c") },
	{ Name = "Frosted", Rebirths = 0, FirstPower = 8_000, LastPower = 60_000, FirstWins = 15, LastWins = 220,
		Glass = Color3.fromHex("e4eef6"), Frame = Color3.fromHex("7fb3e0"), Floor = Color3.fromHex("6fcf5c") },
	{ Name = "Stained", Rebirths = 1, FirstPower = 150_000, LastPower = 2_000_000, FirstWins = 300, LastWins = 4_500,
		Glass = Color3.fromHex("ff8fa8"), Frame = Color3.fromHex("7a4b2a"), Floor = Color3.fromHex("6fcf5c") },
	{ Name = "Bulletproof", Rebirths = 5, FirstPower = 5e6, LastPower = 1e8, FirstWins = 6_000, LastWins = 90_000,
		Glass = Color3.fromHex("9fe3c6"), Frame = Color3.fromHex("3b4356"), Floor = Color3.fromHex("9aa6b8") },
	{ Name = "Crystal", Rebirths = 10, FirstPower = 3e8, LastPower = 1e10, FirstWins = 150_000, LastWins = 2.2e6,
		Glass = Color3.fromHex("c39bff"), Frame = Color3.fromHex("7a4cff"), Floor = Color3.fromHex("9aa6b8") },
	{ Name = "Diamond", Rebirths = 15, FirstPower = 3e10, LastPower = 1e12, FirstWins = 4e6, LastWins = 6e7,
		Glass = Color3.fromHex("f7fdff"), Frame = Color3.fromHex("c99a1e"), Floor = Color3.fromHex("e8c45a") },
	{ Name = "Prism", Rebirths = 20, FirstPower = 3e12, LastPower = 1e14, FirstWins = 1e8, LastWins = 1.5e9,
		Glass = Color3.fromHex("ffffff"), Frame = Color3.fromHex("ff3d8b"), Floor = Color3.fromHex("f3f0ff") },
} :: { Section }

-- Round to 2 significant digits so signs show tidy numbers (5,000 not 4,987).
local function tidy(n: number): number
	if n < 100 then
		return math.floor(n + 0.5)
	end
	local digits = math.floor(math.log10(n)) - 1
	local step = 10 ^ digits
	return math.floor(n / step + 0.5) * step
end

-- Every wall on the track, in order. Index 1 is the first wall the beam hits.
export type Wall = { Index: number, Section: number, Power: number, Wins: number, Rebirths: number }
local walls: { Wall } = {}
for s, section in Config.Sections do
	for i = 1, Config.WallsPerSection do
		local t = (i - 1) / (Config.WallsPerSection - 1)
		local power = section.FirstPower * (section.LastPower / section.FirstPower) ^ t
		local wins = section.FirstWins * (section.LastWins / section.FirstWins) ^ t
		table.insert(walls, {
			Index = #walls + 1,
			Section = s,
			Power = tidy(power),
			Wins = tidy(wins),
			Rebirths = section.Rebirths,
		})
	end
end
Config.Walls = walls

return Config
