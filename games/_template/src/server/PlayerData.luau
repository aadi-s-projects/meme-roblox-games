--!strict
-- Loads, saves and exposes each player's data. Shows Coins and Rebirths on the leaderboard.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Data = {
	coins: number,
	rebirths: number,
	lastDailyClaim: number,
	dailyStreak: number,
	redeemedCodes: { [string]: boolean },
}

local store = DataStoreService:GetDataStore(Config.DataStoreName)
local cache: { [Player]: Data } = {}

local PlayerData = {}

local function defaultData(): Data
	return {
		coins = Config.StartingCoins,
		rebirths = 0,
		lastDailyClaim = 0,
		dailyStreak = 0,
		redeemedCodes = {},
	}
end

local function updateLeaderstats(player: Player)
	local data = cache[player]
	local stats = player:FindFirstChild("leaderstats")
	if not data or not stats then
		return
	end
	(stats:FindFirstChild("Coins") :: IntValue).Value = data.coins;
	(stats:FindFirstChild("Rebirths") :: IntValue).Value = data.rebirths
end

local function load(player: Player)
	local ok, saved = pcall(function()
		return store:GetAsync(tostring(player.UserId))
	end)
	local data = defaultData()
	if ok and type(saved) == "table" then
		for key, value in saved do
			(data :: any)[key] = value
		end
	elseif not ok then
		warn("Data load failed for", player.Name, saved)
	end
	cache[player] = data

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	local rebirths = Instance.new("IntValue")
	rebirths.Name = "Rebirths"
	rebirths.Parent = stats
	stats.Parent = player
	updateLeaderstats(player)
end

local function save(player: Player)
	local data = cache[player]
	if not data then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(tostring(player.UserId), data)
	end)
	if not ok then
		warn("Data save failed for", player.Name, err)
	end
end

function PlayerData.get(player: Player): Data?
	return cache[player]
end

-- Applies rebirth multiplier and double-coins pass. Returns coins actually added.
function PlayerData.earnCoins(player: Player, amount: number, hasDoubleCoins: boolean): number
	local data = cache[player]
	if not data then
		return 0
	end
	local multiplier = 1 + data.rebirths * Config.RebirthMultiplier
	if hasDoubleCoins then
		multiplier *= 2
	end
	local gained = math.floor(amount * multiplier)
	data.coins += gained
	updateLeaderstats(player)
	return gained
end

-- Adds coins with no multipliers (purchases, codes, daily rewards).
function PlayerData.addCoins(player: Player, amount: number)
	local data = cache[player]
	if not data then
		return
	end
	data.coins += amount
	updateLeaderstats(player)
end

function PlayerData.rebirthCost(player: Player): number
	local data = cache[player]
	local rebirths = if data then data.rebirths else 0
	return math.floor(Config.RebirthCost * Config.RebirthCostGrowth ^ rebirths)
end

function PlayerData.tryRebirth(player: Player): boolean
	local data = cache[player]
	if not data then
		return false
	end
	local cost = PlayerData.rebirthCost(player)
	if data.coins < cost then
		return false
	end
	data.coins = 0
	data.rebirths += 1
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
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			save(player)
		end
	end)
	-- Autosave every 2 minutes.
	task.spawn(function()
		while true do
			task.wait(120)
			for _, player in Players:GetPlayers() do
				save(player)
			end
		end
	end)
end

return PlayerData
