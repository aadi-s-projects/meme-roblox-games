--!strict
-- Zombie Bus Trail server entry point.
--
-- The zombie apocalypse hit America and the only safe move is to keep moving. Players build armor
-- and turrets onto the outside of their own bus in the survivor camp Fort Hope, then ride it from
-- city to city, defending against hordes, scavenging abandoned places and making choices on the road.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Remotes)
local PlayerData = require(script.PlayerData)
local Monetization = require(script.Monetization)
local Town = require(script.Town)
local Zombies = require(script.Zombies)
local Journey = require(script.Journey)
local Dev = require(script.Dev)

Players.CharacterAutoLoads = true

Town.build()
PlayerData.start()
Monetization.start()
Zombies.start()
Journey.start()
Dev.start()

-- Daily reward: more cash for every day in a row (missing a day resets the streak, nothing is lost).
local DAY = 24 * 60 * 60
Remotes.ClaimDaily.OnServerInvoke = function(player: Player)
	local data = PlayerData.get(player)
	if not data then
		return false, "Still loading"
	end
	local now = os.time()
	local since = now - data.lastDailyClaim
	if since < DAY then
		local hours = math.ceil((DAY - since) / 3600)
		return false, `Come back in {hours}h for your next daily reward`
	end
	if since < 2 * DAY then
		data.dailyStreak = math.min(data.dailyStreak + 1, Config.DailyReward.MaxStreak)
	else
		data.dailyStreak = 1
	end
	data.lastDailyClaim = now
	local cash = Config.DailyReward.BaseCash + (data.dailyStreak - 1) * Config.DailyReward.StreakBonus
	PlayerData.give(player, cash, 0)
	Journey.sync(player)
	return true, `Daily supplies: +{cash} cash (day {data.dailyStreak} streak)`
end

Remotes.RedeemCode.OnServerInvoke = function(player: Player, code: unknown)
	local data = PlayerData.get(player)
	if not data or type(code) ~= "string" then
		return false, "Invalid code"
	end
	local key = string.upper((string.gsub(code, "%s", "")))
	local reward = (Config.Codes :: any)[key]
	if not reward then
		return false, "Invalid code"
	end
	if data.redeemedCodes[key] then
		return false, "Already redeemed"
	end
	data.redeemedCodes[key] = true
	PlayerData.give(player, reward.cash or 0, reward.scrap or 0)
	Journey.sync(player)
	local parts = {}
	if reward.cash then
		table.insert(parts, `+{reward.cash} cash`)
	end
	if reward.scrap then
		table.insert(parts, `+{reward.scrap} scrap`)
	end
	return true, table.concat(parts, ", ")
end
