--!strict
-- Loads, saves and exposes each player's data. Shows Huss and Rebirths on the leaderboard.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Data = {
	huss: number,
	totalHuss: number,
	rebirths: number,
	ball: number, -- tier index into Config.Balls
	shoe: number, -- tier index into Config.Shoes
	courts: { [string]: boolean }, -- unlocked courts by id
	invites: { [string]: boolean }, -- party invites earned by court id
	courtDribbles: { [string]: number }, -- dribbles on each court (for invites)
	trails: { [string]: boolean }, -- owned trail names
	equippedTrail: string, -- "" = none
	partyAnimal: boolean, -- ever earned every invite (title survives rebirth)
	totalDribbles: number,
	lastDailyClaim: number,
	dailyStreak: number,
	redeemedCodes: { [string]: boolean },
	purchases: { [string]: boolean }, -- processed developer-product PurchaseIds
}

-- GetDataStore can throw in an unpublished Studio place: play on without saving instead of failing.
local storeOk, storeResult = pcall(function()
	return DataStoreService:GetDataStore(Config.DataStoreName)
end)
local store: DataStore? = if storeOk then storeResult else nil
if not storeOk then
	warn("DataStores unavailable (publish the place and enable API access to save):", storeResult)
end
local cache: { [Player]: Data } = {}
-- Players whose save failed to load: never save over their real data.
local noSave: { [Player]: boolean } = {}
local loaded = Instance.new("BindableEvent")

local PlayerData = {}

-- Fires (player) once a player's data is ready.
PlayerData.Loaded = loaded.Event

local function defaultData(): Data
	return {
		huss = 0,
		totalHuss = 0,
		rebirths = 0,
		ball = 1,
		shoe = 1,
		courts = { Driveway = true },
		invites = {},
		courtDribbles = {},
		trails = {},
		equippedTrail = "",
		partyAnimal = false,
		totalDribbles = 0,
		lastDailyClaim = 0,
		dailyStreak = 0,
		redeemedCodes = {},
		purchases = {},
	}
end

local function updateLeaderstats(player: Player)
	local data = cache[player]
	local stats = player:FindFirstChild("leaderstats")
	if not data or not stats then
		return
	end
	(stats:FindFirstChild(Config.CurrencyName) :: NumberValue).Value = data.huss;
	(stats:FindFirstChild("Rebirths") :: IntValue).Value = data.rebirths
end

local function load(player: Player)
	local data = defaultData()
	if store then
		local ok, saved = false, nil
		for attempt = 1, 3 do
			ok, saved = pcall(function()
				return (store :: DataStore):GetAsync(tostring(player.UserId))
			end)
			if ok then
				break
			end
			task.wait(attempt * 2)
		end
		if not ok then
			-- Don't let them play on a blank save that would overwrite their real one.
			warn("Data load failed for", player.Name, saved)
			noSave[player] = true
			player:Kick("Your save didn't load. Please rejoin in a moment - your progress is safe.")
			return
		end
		if type(saved) == "table" then
			for key, value in saved do
				if (data :: any)[key] ~= nil then
					(data :: any)[key] = value
				end
			end
		end
	end
	data.courts.Driveway = true
	data.ball = math.clamp(data.ball, 1, #Config.Balls)
	data.shoe = math.clamp(data.shoe, 1, #Config.Shoes)
	if player.Parent == nil then
		return -- left while loading
	end
	cache[player] = data

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	-- NumberValue: Huss can grow past IntValue's comfortable range on later rebirths.
	local huss = Instance.new("NumberValue")
	huss.Name = Config.CurrencyName
	huss.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = stats
	stats.Parent = player
	updateLeaderstats(player)
	loaded:Fire(player)
end

local function save(player: Player): boolean
	local data = cache[player]
	if not data or not store or noSave[player] then
		return false
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(tostring(player.UserId), data)
	end)
	if not ok then
		warn("Data save failed for", player.Name, err)
	end
	return ok
end

-- Saves right away (used after Robux purchases). Returns true if the save went through, or if
-- saving is unavailable entirely (unpublished Studio place).
function PlayerData.saveNow(player: Player): boolean
	if not store then
		return true
	end
	return save(player)
end

function PlayerData.get(player: Player): Data?
	return cache[player]
end

function PlayerData.rebirthMultiplier(data: Data): number
	return 1 + data.rebirths * Config.RebirthMultiplier
end

-- Huss per dribble on the best court you own, ignoring party/VIP/pass bonuses.
-- Used to size daily rewards, codes and Huss packs so they stay useful at every stage.
function PlayerData.dribbleValue(data: Data): number
	local best = 1
	for _, court in Config.Courts do
		if data.courts[court.id] then
			best = math.max(best, court.multiplier)
		end
	end
	return Config.Balls[data.ball].power * best * PlayerData.rebirthMultiplier(data)
end

-- Adds Huss (already multiplied by the caller). Returns the whole amount added.
function PlayerData.addHuss(player: Player, amount: number): number
	local data = cache[player]
	if not data then
		return 0
	end
	local gained = math.floor(amount)
	data.huss += gained
	data.totalHuss += gained
	updateLeaderstats(player)
	return gained
end

-- Spends Huss if the player has enough. Returns true on success.
function PlayerData.spend(player: Player, amount: number): boolean
	local data = cache[player]
	if not data or data.huss < amount then
		return false
	end
	data.huss -= amount
	updateLeaderstats(player)
	return true
end

function PlayerData.rebirthCost(data: Data): number
	return math.floor(Config.RebirthCost * Config.RebirthCostGrowth ^ data.rebirths)
end

-- Rebirth: the party's over, back home alone. Keeps trails, title, codes and daily streak.
function PlayerData.rebirth(player: Player, free: boolean): boolean
	local data = cache[player]
	if not data then
		return false
	end
	if not free and data.huss < PlayerData.rebirthCost(data) then
		return false
	end
	data.huss = 0
	data.rebirths += 1
	data.ball = 1
	data.shoe = 1
	data.courts = { Driveway = true }
	data.invites = {}
	data.courtDribbles = {}
	updateLeaderstats(player)
	return true
end

function PlayerData.refresh(player: Player)
	updateLeaderstats(player)
end

function PlayerData.start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		cache[player] = nil
		noSave[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			task.spawn(save, player)
		end
		task.wait(3)
	end)
	-- Autosave every 2 minutes.
	task.spawn(function()
		while true do
			task.wait(120)
			for _, player in Players:GetPlayers() do
				task.spawn(save, player)
			end
		end
	end)
end

return PlayerData
