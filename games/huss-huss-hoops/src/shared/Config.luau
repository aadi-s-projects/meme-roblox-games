--!strict
-- Huss Huss Hoops: all prices, IDs and tuning numbers live here.
-- TODO(Aadi): create the game passes / developer products on the Creator Dashboard and replace
-- every `id = 0` below with the real ID. Items with id 0 show as "Coming soon" in the shop.

local Config = {}

Config.GameName = "Huss Huss Hoops"
Config.DataStoreName = "HussHussHoops_v1"
Config.CurrencyName = "Huss"

-- Dribbling -------------------------------------------------------------------------------

export type Ball = { name: string, power: number, price: number, color: Color3 }
export type Shoe = { name: string, cooldown: number, price: number }
export type Court = {
	id: string,
	name: string,
	price: number,
	multiplier: number,
	inviteDribbles: number, -- dribbles on this court needed for its party invite
	party: string, -- name of the party you get invited to
}
export type Trail = { name: string, price: number, colors: { Color3 } }

-- Huss per dribble before multipliers. Index = tier.
Config.Balls = {
	{ name = "Old Ball", power = 1, price = 0, color = Color3.fromRGB(196, 110, 52) },
	{ name = "Street Ball", power = 2, price = 50, color = Color3.fromRGB(235, 120, 40) },
	{ name = "Glow Ball", power = 5, price = 600, color = Color3.fromRGB(80, 255, 170) },
	{ name = "Disco Ball", power = 12, price = 5_000, color = Color3.fromRGB(210, 210, 255) },
	{ name = "Comet Ball", power = 30, price = 40_000, color = Color3.fromRGB(80, 170, 255) },
	{ name = "Golden Ball", power = 75, price = 300_000, color = Color3.fromRGB(255, 200, 40) },
	{ name = "Galaxy Ball", power = 200, price = 2_000_000, color = Color3.fromRGB(150, 70, 255) },
} :: { Ball }

-- Seconds between dribbles. Index = tier.
Config.Shoes = {
	{ name = "Socks", cooldown = 0.5, price = 0 },
	{ name = "Sneakers", cooldown = 0.4, price = 300 },
	{ name = "High-Tops", cooldown = 0.32, price = 4_000 },
	{ name = "Jet Kicks", cooldown = 0.25, price = 60_000 },
	{ name = "Cloud Steppers", cooldown = 0.2, price = 800_000 },
} :: { Shoe }

-- Courts in town order. The map builds one court + one party yard per entry.
Config.Courts = {
	{ id = "Driveway", name = "Driveway", price = 0, multiplier = 1, inviteDribbles = 100, party = "Next-Door BBQ" },
	{ id = "Park", name = "Park Court", price = 1_500, multiplier = 2, inviteDribbles = 300, party = "Park Glow Party" },
	{ id = "Gym", name = "School Gym", price = 20_000, multiplier = 3, inviteDribbles = 600, party = "School Dance" },
	{ id = "Rooftop", name = "Rooftop Court", price = 250_000, multiplier = 5, inviteDribbles = 1_000, party = "Rooftop Rave" },
	{ id = "Stadium", name = "Stadium", price = 2_500_000, multiplier = 8, inviteDribbles = 1_500, party = "Whole-Town Party" },
} :: { Court }

Config.PartyBonus = 1.5 -- extra multiplier while dribbling inside a party yard you're invited to
Config.VipBonus = 1.25 -- extra multiplier while dribbling in the VIP lounge
Config.HoopBonusDribbles = 20 -- a hoop-pad swish pays this many dribbles' worth
Config.HoopCooldown = 10 -- seconds between swishes per player
Config.PartyAnimalTitle = "Party Animal" -- earned by getting every party invite

-- Rebirth: "the party's over, back home alone". Resets Huss, balls, shoes, courts and invites.
Config.RebirthCost = 3_000_000
Config.RebirthCostGrowth = 2.5
Config.RebirthMultiplier = 0.5 -- +50% Huss per rebirth, forever

-- Cosmetic trails bought with Huss (show-off items, no gameplay effect).
Config.Trails = {
	{ name = "Confetti Trail", price = 2_000, colors = { Color3.fromRGB(255, 90, 200), Color3.fromRGB(255, 230, 60) } },
	{ name = "Neon Trail", price = 25_000, colors = { Color3.fromRGB(60, 255, 255), Color3.fromRGB(150, 70, 255) } },
	{ name = "Fire Trail", price = 200_000, colors = { Color3.fromRGB(255, 220, 60), Color3.fromRGB(255, 60, 30) } },
	{ name = "Rainbow Trail", price = 1_500_000, colors = { Color3.fromRGB(255, 60, 60), Color3.fromRGB(60, 120, 255) } },
} :: { Trail }

-- Daily reward and codes pay in "dribbles' worth" so they stay useful at every stage:
-- reward = dribbles × your current Huss per dribble (ball × best unlocked court × rebirths).
Config.DailyReward = {
	BaseDribbles = 100,
	StreakBonusDribbles = 25, -- extra dribbles' worth per day of streak
	MaxStreak = 7,
}

-- Free launch codes (case-insensitive). Value = dribbles' worth of Huss.
Config.Codes = {
	HUSSHUSS = 150,
	PARTYTIME = 300,
	DRIBBLE = 200,
}

-- Robux ---------------------------------------------------------------------------------------

-- Game passes. Everything a pass does is described here and shown in the shop.
Config.GamePasses = {
	DoubleHuss = { id = 0, price = 149, name = "2x Huss", description = "Earn 2x Huss from every dribble, forever" },
	AutoDribble = { id = 0, price = 199, name = "Auto-Dribble", description = "Dribble automatically (toggle on/off)" },
	VIP = { id = 0, price = 99, name = "VIP Lounge", description = "VIP Party Lounge (+25% Huss there) and a [VIP] chat tag" },
}

-- Developer products (can be bought many times). Huss packs are sized in dribbles' worth
-- so they're useful at every stage; the shop shows the exact Huss amount before buying.
Config.Products = {
	HussSmall = { id = 0, price = 25, dribbles = 300, description = "Huss pack: 300 dribbles' worth" },
	HussMedium = { id = 0, price = 75, dribbles = 1_000, description = "Huss pack: 1,000 dribbles' worth" },
	HussLarge = { id = 0, price = 149, dribbles = 2_500, description = "Huss pack: 2,500 dribbles' worth" },
	RebirthToken = { id = 0, price = 49, rebirth = true, description = "Rebirth now without paying Huss (+50% forever)" },
}

-- Paid random items MUST list odds that add up to 100 and show them in the shop UI.
-- Huss Huss Hoops has none.
Config.PaidRandomItems = {}

return Config
