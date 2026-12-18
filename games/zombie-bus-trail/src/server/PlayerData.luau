--!strict
-- Loads, saves and exposes each player's data. Shows Cash and Cities on the leaderboard.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Data = {
	cash: number,
	scrap: number,
	inventory: { [string]: number }, -- pieces bought but not on the bus
	layout: { [string]: string }, -- slotId -> pieceId
	tutorialStep: number,
	tutorialScrap: number,
	homeCity: string,
	citiesReached: number, -- all trips
	bestTripCities: number,
	bestTripMiles: number,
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
local noSave: { [Player]: boolean } = {}
local loaded = Instance.new("BindableEvent")

local PlayerData = {}
PlayerData.Loaded = loaded.Event -- fires (player) once their data is ready

local function defaultData(): Data
	local city = Config.Cities[math.random(1, #Config.Cities)]
	return {
		cash = Config.StartingCash,
		scrap = Config.StartingScrap,
		inventory = {},
		layout = {},
		tutorialStep = 1,
		tutorialScrap = 0,
		homeCity = city.name,
		citiesReached = 0,
		bestTripCities = 0,
		bestTripMiles = 0,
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
	(stats:FindFirstChild("Cash") :: IntValue).Value = data.cash;
	(stats:FindFirstChild("Cities") :: IntValue).Value = data.citiesReached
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
	if not Config.CityByName[data.homeCity] then
		data.homeCity = Config.Cities[1].name
	end
	-- Drop pieces that no longer exist in Config.
	for slotId, pieceId in data.layout do
		if not Config.PieceById[pieceId] then
			data.layout[slotId] = nil
		end
	end
	if player.Parent == nil then
		return
	end
	cache[player] = data

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = stats
	local cities = Instance.new("IntValue")
	cities.Name = "Cities"
	cities.Parent = stats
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

function PlayerData.saveNow(player: Player): boolean
	if not store then
		return true
	end
	return save(player)
end

function PlayerData.get(player: Player): Data?
	return cache[player]
end

function PlayerData.refresh(player: Player)
	updateLeaderstats(player)
end

-- Adds (or with negative numbers, removes) cash and scrap. Never goes below 0.
function PlayerData.give(player: Player, cash: number, scrap: number)
	local data = cache[player]
	if not data then
		return
	end
	data.cash = math.max(0, data.cash + math.floor(cash))
	data.scrap = math.max(0, data.scrap + math.floor(scrap))
	updateLeaderstats(player)
end

function PlayerData.canAfford(data: Data, cash: number, scrap: number): boolean
	return data.cash >= cash and data.scrap >= scrap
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
