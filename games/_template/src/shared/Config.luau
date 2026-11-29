--!strict
-- All prices, IDs and tuning numbers live here.
-- Replace the 0 IDs with real ones after creating the passes/products on the Creator Dashboard.

local Config = {}

Config.DataStoreName = "PlayerData_v1"

Config.StartingCoins = 0
Config.RebirthCost = 1000 -- coins needed for the first rebirth
Config.RebirthCostGrowth = 2.5 -- each rebirth costs this much more
Config.RebirthMultiplier = 0.5 -- +50% coins per rebirth

Config.DailyReward = {
	BaseCoins = 100,
	StreakBonus = 50, -- extra coins per day of streak
	MaxStreak = 7,
}

-- Free codes. Keys are case-insensitive.
Config.Codes = {
	RELEASE = 250,
}

-- Game passes: id = Roblox game pass id. Everything a pass does must be described here.
Config.GamePasses = {
	DoubleCoins = { id = 0, price = 199, description = "Earn 2x coins forever" },
	VIP = { id = 0, price = 149, description = "VIP chat tag and VIP area" },
}

-- Developer products (can be bought many times).
Config.Products = {
	CoinsSmall = { id = 0, price = 25, coins = 500, description = "500 coins" },
	CoinsLarge = { id = 0, price = 99, coins = 2500, description = "2,500 coins" },
}

-- Paid random items MUST list odds that add up to 100 and show them in the shop UI.
Config.PaidRandomItems = {}

return Config
