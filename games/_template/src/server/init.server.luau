--!strict
-- Server entry point. Wires up data, monetization, daily rewards, codes and rebirths.
-- Each game replaces the demo "Click" earning with its own core loop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.PlayerData)
local Monetization = require(script.Monetization)
local MapBuilder = require(script.MapBuilder)

MapBuilder.build()
PlayerData.start()
Monetization.start()

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function remoteFunction(name: string): RemoteFunction
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

-- Demo core loop: each click earns coins, rate-limited to stop autoclicker abuse.
local lastClick: { [Player]: number } = {}
remoteFunction("Click").OnServerInvoke = function(player: Player)
	local now = os.clock()
	if lastClick[player] and now - lastClick[player] < 0.1 then
		return 0
	end
	lastClick[player] = now
	return PlayerData.earnCoins(player, 1, Monetization.hasPass(player, "DoubleCoins"))
end

remoteFunction("Rebirth").OnServerInvoke = function(player: Player)
	return PlayerData.tryRebirth(player)
end

remoteFunction("GetRebirthCost").OnServerInvoke = function(player: Player)
	return PlayerData.rebirthCost(player)
end

local DAY = 24 * 60 * 60
remoteFunction("ClaimDaily").OnServerInvoke = function(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return nil
	end
	local now = os.time()
	local since = now - data.lastDailyClaim
	if since < DAY then
		return { ok = false, secondsLeft = DAY - since }
	end
	-- Missing a day resets the streak to 1. Players never lose items or coins.
	if since < 2 * DAY then
		data.dailyStreak = math.min(data.dailyStreak + 1, Config.DailyReward.MaxStreak)
	else
		data.dailyStreak = 1
	end
	data.lastDailyClaim = now
	local reward = Config.DailyReward.BaseCoins + (data.dailyStreak - 1) * Config.DailyReward.StreakBonus
	PlayerData.addCoins(player, reward)
	return { ok = true, reward = reward, streak = data.dailyStreak }
end

remoteFunction("RedeemCode").OnServerInvoke = function(player: Player, code: unknown)
	local data = PlayerData.get(player)
	if not data or type(code) ~= "string" then
		return "Invalid code"
	end
	local key = string.upper(code)
	local reward = Config.Codes[key]
	if not reward then
		return "Invalid code"
	end
	if data.redeemedCodes[key] then
		return "Already redeemed"
	end
	data.redeemedCodes[key] = true
	PlayerData.addCoins(player, reward)
	return `+{reward} coins!`
end

game:GetService("Players").PlayerRemoving:Connect(function(player)
	lastClick[player] = nil
end)
