-- The ONLY module that reads or writes player saves.
-- Follows the vault's DataStore rules (skill roblox-datastore-safety):
--   * load and lock in one UpdateAsync (a lease with a per-session token), never GetAsync + SetAsync
--   * three load outcomes: ready / locked / failed. A profile that did not load never saves.
--   * autosave every 30 s (lease is 90 s), save + release on leave, parallel save on shutdown
--   * Studio uses a separate store so tests never touch live saves

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local IS_STUDIO = RunService:IsStudio()
local STORE_NAME = if IS_STUDIO then "BeamPower_Studio_v1" else "BeamPower_v1"
local CURRENT_SCHEMA = 1
local LEASE_SECONDS = 90
local AUTOSAVE_SECONDS = 30 -- at most a third of the lease
local CLAIM_ATTEMPTS = 6
local CLAIM_WAIT = 1.5

export type Data = {
	Power: number,
	Wins: number,
	Rebirths: number,
	Platforms: { number }, -- ids of unlocked training platforms
	Pets: { any }, -- reserved for later
	Codes: { string }, -- codes already redeemed (upper case)
	DailyNext: number, -- next daily reward day (1..7)
	DailyLast: number, -- os.time() of the last daily claim (0 = never)
	BoostUntil: number, -- os.time() when the x2 power boost ends (0 = none)
}

export type Profile = {
	Data: Data,
	CanSave: boolean, -- false when saving is off (unpublished Studio place) or the load failed
	Token: string,
	Lost: boolean,
}

local PlayerData = {}

local profiles: { [Player]: Profile } = {}
local savingNow: { [Player]: boolean } = {}
local inFlight = 0 -- saves currently running, so shutdown can wait for them

local function newData(): Data
	-- built fresh every time, so players never share one table
	return {
		Power = 0,
		Wins = 0,
		Rebirths = 0,
		Platforms = { 1 },
		Pets = {},
		Codes = {},
		DailyNext = 1,
		DailyLast = 0,
		BoostUntil = 0,
	}
end

-- Fill in fields added after a player's save was written, and drop anything broken.
local function reconcile(saved: any): Data
	local data = newData()
	if type(saved) ~= "table" then
		return data
	end
	local function num(v: any): number
		if type(v) == "number" and v == v and v ~= math.huge and v >= 0 then
			return v
		end
		return 0
	end
	data.Power = num(saved.Power)
	data.Wins = num(saved.Wins)
	data.Rebirths = math.floor(num(saved.Rebirths))
	if type(saved.Platforms) == "table" then
		local seen = { [1] = true }
		for _, id in saved.Platforms do
			if type(id) == "number" and id == math.floor(id) and id >= 1 and id <= 100 and not seen[id] then
				seen[id] = true
				table.insert(data.Platforms, id)
			end
		end
	end
	if type(saved.Pets) == "table" then
		data.Pets = saved.Pets
	end
	if type(saved.Codes) == "table" then
		for _, code in saved.Codes do
			if type(code) == "string" and #code <= 40 and #data.Codes < 200 then
				table.insert(data.Codes, code)
			end
		end
	end
	local nextDay = math.floor(num(saved.DailyNext))
	data.DailyNext = if nextDay >= 1 and nextDay <= 7 then nextDay else 1
	data.DailyLast = math.floor(num(saved.DailyLast))
	data.BoostUntil = math.floor(num(saved.BoostUntil))
	return data
end

local store: DataStore? = nil
local saveDisabledReason: string? = nil
if game.GameId == 0 then
	saveDisabledReason = "this place is not published yet, so progress is not saved"
else
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		saveDisabledReason = "data stores are off (" .. tostring(result) .. ")"
	end
end

local function keyFor(player: Player): string
	return "P_" .. player.UserId
end

-- pcall with a few retries and growing waits. Returns ok, errorMessage.
local function withRetry(label: string, fn: () -> ()): (boolean, string?)
	local lastErr: string? = nil
	for attempt = 1, 3 do
		local ok, err = pcall(fn)
		if ok then
			return true, nil
		end
		lastErr = tostring(err)
		warn(("[PlayerData] %s failed (try %d): %s"):format(label, attempt, lastErr))
		if attempt < 3 then
			task.wait(attempt * 2 + math.random())
		end
	end
	return false, lastErr
end

type LoadResult = "ready" | "locked" | "failed"

local function claim(player: Player, token: string): (LoadResult, Data?)
	local s = store :: DataStore
	for _ = 1, CLAIM_ATTEMPTS do
		local lockedByOther = false
		local loaded: any = nil
		local ok = withRetry("load " .. player.Name, function()
			s:UpdateAsync(keyFor(player), function(old: any, keyInfo: DataStoreKeyInfo?)
				lockedByOther = false
				loaded = nil
				local now = os.time()
				if type(old) == "table" and type(old.Lease) == "table" then
					local lease = old.Lease
					if lease.Token ~= token and type(lease.ExpiresAt) == "number" and lease.ExpiresAt > now then
						lockedByOther = true
						return nil -- cancel the write; someone else owns this save
					end
				end
				if type(old) == "table" and type(old.Schema) == "number" and old.Schema > CURRENT_SCHEMA then
					lockedByOther = true -- a newer server version wrote this; do not touch it
					return nil
				end
				loaded = if type(old) == "table" then old.Data else nil
				local new = {
					Schema = CURRENT_SCHEMA,
					Data = if type(old) == "table" then old.Data else newData(),
					Lease = { JobId = game.JobId, Token = token, ExpiresAt = now + LEASE_SECONDS },
				}
				local userIds = if keyInfo then keyInfo:GetUserIds() else { player.UserId }
				local metadata = if keyInfo then keyInfo:GetMetadata() else nil
				return new, userIds, metadata
			end)
		end)
		if not ok then
			return "failed", nil
		end
		if not lockedByOther then
			return "ready", reconcile(loaded)
		end
		task.wait(CLAIM_WAIT)
		if not player.Parent then
			return "failed", nil
		end
	end
	return "locked", nil
end

-- Load a player's save. Returns the profile, or nil if the player was kicked.
function PlayerData.load(player: Player): Profile?
	local token = HttpService:GenerateGUID(false)
	if not store then
		local profile: Profile = { Data = newData(), CanSave = false, Token = token, Lost = false }
		profiles[player] = profile
		return profile
	end
	local result, data = claim(player, token)
	if result == "ready" and data then
		if not player.Parent then
			return nil
		end
		local profile: Profile = { Data = data, CanSave = true, Token = token, Lost = false }
		profiles[player] = profile
		return profile
	end
	if IS_STUDIO then
		-- in Studio, keep playing on fresh data that never saves (so a test never overwrites a real save)
		warn("[PlayerData] load " .. result .. " in Studio; playing without saving")
		local profile: Profile = { Data = newData(), CanSave = false, Token = token, Lost = false }
		profiles[player] = profile
		return profile
	end
	if result == "locked" then
		player:Kick("Your progress is still saving on another server. Please rejoin in a minute.")
	else
		player:Kick("Could not load your progress (Roblox data problem). Please rejoin in a few minutes.")
	end
	return nil
end

function PlayerData.get(player: Player): Profile?
	return profiles[player]
end

function PlayerData.savingDisabledReason(): string?
	return saveDisabledReason
end

-- Write the profile. release = true on leave/shutdown (gives the lease up).
local function save(player: Player, profile: Profile, release: boolean)
	if not profile.CanSave or profile.Lost or not store then
		return
	end
	if savingNow[player] and not release then
		return
	end
	savingNow[player] = true
	inFlight += 1
	local s = store :: DataStore
	local snapshot = table.clone(profile.Data)
	snapshot.Platforms = table.clone(profile.Data.Platforms)
	snapshot.Codes = table.clone(profile.Data.Codes)
	local ok = withRetry("save " .. player.Name, function()
		s:UpdateAsync(keyFor(player), function(old: any, keyInfo: DataStoreKeyInfo?)
			if type(old) == "table" then
				local lease = old.Lease
				if type(lease) ~= "table" or lease.Token ~= profile.Token then
					profile.Lost = true -- another server owns this save now; stop writing
					return nil
				end
			end
			local new = {
				Schema = CURRENT_SCHEMA,
				Data = snapshot,
				Lease = if release
					then nil
					else { JobId = game.JobId, Token = profile.Token, ExpiresAt = os.time() + LEASE_SECONDS },
			}
			local userIds = if keyInfo then keyInfo:GetUserIds() else { player.UserId }
			local metadata = if keyInfo then keyInfo:GetMetadata() else nil
			return new, userIds, metadata
		end)
	end)
	savingNow[player] = nil
	inFlight -= 1
	if not ok then
		warn("[PlayerData] could not save " .. player.Name .. " this time; will retry on the next autosave")
	end
end

function PlayerData.release(player: Player)
	local profile = profiles[player]
	profiles[player] = nil
	if profile then
		save(player, profile, true)
	end
end

-- Autosave loop: each player saved every AUTOSAVE_SECONDS, spread out so they don't all write at once.
task.spawn(function()
	while true do
		local list = {}
		for player, profile in profiles do
			if profile.CanSave then
				table.insert(list, player)
			end
		end
		local gap = if #list > 0 then AUTOSAVE_SECONDS / #list else AUTOSAVE_SECONDS
		if #list == 0 then
			task.wait(AUTOSAVE_SECONDS)
		end
		for _, player in list do
			local profile = profiles[player]
			if profile then
				task.spawn(save, player, profile, false)
			end
			task.wait(gap)
		end
	end
end)

game:BindToClose(function()
	for player in profiles do
		task.spawn(PlayerData.release, player)
	end
	task.wait() -- let the saves start
	local deadline = os.clock() + (if IS_STUDIO then 5 else 25)
	while inFlight > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	PlayerData.release(player)
end)

return PlayerData
