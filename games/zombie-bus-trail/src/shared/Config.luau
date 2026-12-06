--!strict
-- Zombie Bus Trail: every price, stat, city, event and line of tutorial text lives here.

local Config = {}

Config.DataStoreName = "ZombieBusTrail_v1"
Config.MaxPlayers = 8 -- one depot plot and one trail zone per player

Config.StartingCash = 150
Config.StartingScrap = 0

-- Bus ---------------------------------------------------------------------------------------------
Config.Bus = {
	CoreHp = 400, -- the bus itself; zombies hit this when a slot is empty or its piece is broken
	Length = 32, -- along X (front is +X)
	Width = 10, -- along Z
	BodyBottom = 2.5, -- height of the body's underside
	BodyHeight = 9, -- body top (the roof deck) is BodyBottom + BodyHeight
	SideColumns = 4,
	Rows = 2,
	EndColumns = 2, -- slots across the front and back
	RoofSlots = 4,
}

-- Pieces you buy in the shop and put on the bus -------------------------------------------------
export type Piece = {
	id: string,
	name: string,
	kind: "armor" | "roof",
	tier: number,
	cash: number,
	scrap: number,
	unlockCities: number, -- total cities reached (all trips) before it shows up in the shop
	hp: number?,
	thorns: number?, -- damage dealt back to a zombie each time it hits this piece
	damage: number?,
	fireRate: number?, -- seconds between turret shots
	range: number?,
	color: Color3,
	material: Enum.Material,
	description: string,
}

Config.Pieces = {
	{
		id = "Wood",
		name = "Wood Barricade",
		kind = "armor",
		tier = 1,
		cash = 25,
		scrap = 0,
		unlockCities = 0,
		hp = 60,
		color = Color3.fromRGB(150, 105, 60),
		material = Enum.Material.WoodPlanks,
		description = "Planks nailed together. Better than nothing!",
	},
	{
		id = "ScrapSheet",
		name = "Scrap Sheet",
		kind = "armor",
		tier = 2,
		cash = 60,
		scrap = 5,
		unlockCities = 0,
		hp = 130,
		color = Color3.fromRGB(160, 90, 50),
		material = Enum.Material.CorrodedMetal,
		description = "Rusty metal bolted over the windows.",
	},
	{
		id = "Steel",
		name = "Steel Plate",
		kind = "armor",
		tier = 3,
		cash = 160,
		scrap = 15,
		unlockCities = 0,
		hp = 260,
		color = Color3.fromRGB(140, 145, 155),
		material = Enum.Material.DiamondPlate,
		description = "Thick steel. Zombies will chew on this for a while.",
	},
	{
		id = "Spiked",
		name = "Spiked Plate",
		kind = "armor",
		tier = 3,
		cash = 220,
		scrap = 20,
		unlockCities = 1,
		hp = 170,
		thorns = 8,
		color = Color3.fromRGB(90, 95, 105),
		material = Enum.Material.Metal,
		description = "Hurts every zombie that hits it.",
	},
	{
		id = "Reinforced",
		name = "Reinforced Plate",
		kind = "armor",
		tier = 4,
		cash = 450,
		scrap = 40,
		unlockCities = 2,
		hp = 520,
		color = Color3.fromRGB(60, 70, 85),
		material = Enum.Material.Metal,
		description = "Military-grade armor from an old army depot.",
	},
	{
		id = "TurretMk1",
		name = "Scrap Turret",
		kind = "roof",
		tier = 2,
		cash = 250,
		scrap = 15,
		unlockCities = 0,
		damage = 8,
		fireRate = 0.6,
		range = 55,
		color = Color3.fromRGB(110, 120, 90),
		material = Enum.Material.Metal,
		description = "Roof gun that shoots the closest zombie by itself.",
	},
	{
		id = "TurretMk2",
		name = "Heavy Turret",
		kind = "roof",
		tier = 4,
		cash = 700,
		scrap = 40,
		unlockCities = 2,
		damage = 15,
		fireRate = 0.4,
		range = 70,
		color = Color3.fromRGB(70, 80, 60),
		material = Enum.Material.Metal,
		description = "Faster, harder-hitting roof gun.",
	},
} :: { Piece }

Config.PieceById = {} :: { [string]: Piece }
for _, piece in Config.Pieces do
	Config.PieceById[piece.id] = piece
end

-- Player weapon -----------------------------------------------------------------------------------
Config.Weapon = {
	Name = "Scrap Blaster",
	Damage = 12,
	Cooldown = 0.22,
	Range = 160,
}

-- Zombies -----------------------------------------------------------------------------------------
export type ZombieType = {
	id: string,
	hp: number,
	speed: number,
	damage: number, -- per hit, one hit per second
	cash: number,
	scrapChance: number,
	scrap: number,
	scale: number,
	skin: Color3,
	shirt: Color3,
}

Config.Zombies = {
	Walker = {
		id = "Walker",
		hp = 30,
		speed = 6,
		damage = 6,
		cash = 2,
		scrapChance = 0.35,
		scrap = 1,
		scale = 1,
		skin = Color3.fromRGB(120, 170, 90),
		shirt = Color3.fromRGB(90, 70, 120),
	},
	Runner = {
		id = "Runner",
		hp = 18,
		speed = 13,
		damage = 4,
		cash = 3,
		scrapChance = 0.35,
		scrap = 1,
		scale = 0.85,
		skin = Color3.fromRGB(150, 190, 100),
		shirt = Color3.fromRGB(200, 120, 40),
	},
	Brute = {
		id = "Brute",
		hp = 160,
		speed = 4,
		damage = 22,
		cash = 12,
		scrapChance = 1,
		scrap = 3,
		scale = 1.6,
		skin = Color3.fromRGB(100, 140, 80),
		shirt = Color3.fromRGB(60, 60, 70),
	},
} :: { [string]: ZombieType }

Config.ZombieAttackInterval = 1
Config.ZombieTouchDamage = 10 -- per second to a player standing next to a zombie
Config.MaxZombiesPerJourney = 40

-- Each player's private stretch of road is at X = Zone.Start + slot * Zone.Spacing.
Config.Zone = { Start = 6000, Spacing = 1500, RoadLength = 700 }

-- Journey -----------------------------------------------------------------------------------------
Config.TravelSeconds = 7 -- driving time between stops
Config.MilesPerStopDivisor = 180 -- leg miles / this = stops on the leg (clamped 2-4)
Config.MinStops = 2
Config.MaxStops = 4
Config.OverrunCashLoss = 0.5 -- share of this trip's cash lost when the bus is overrun

-- Danger grows with every leg and stop on a trip; it sets horde size and mix.
function Config.danger(legsDone: number, stopIndex: number): number
	return 1 + legsDone * 0.4 + stopIndex * 0.15
end

Config.EventWeights = { Horde = 45, Scavenge = 35, Choice = 20 }

Config.Horde = {
	BaseCount = 6,
	CountPerDanger = 4,
	RunnersFromDanger = 1.4,
	BrutesFromDanger = 2.2,
	SpawnRadius = 85,
	SpawnSeconds = 25, -- spread spawns over this long
	BonusCashPerDanger = 20,
}

export type ScavengePlace = {
	id: string,
	name: string,
	crates: number,
	cash: { number }, -- min, max per crate
	scrap: { number },
	roamers: number,
	color: Color3,
	flavor: string,
}

Config.ScavengeSeconds = 60
Config.ScavengePlaces = {
	{
		id = "GasStation",
		name = "Abandoned Gas Station",
		crates = 5,
		cash = { 10, 30 },
		scrap = { 0, 3 },
		roamers = 3,
		color = Color3.fromRGB(200, 60, 50),
		flavor = "The pumps are dry, but the register might not be.",
	},
	{
		id = "Factory",
		name = "Old Factory",
		crates = 6,
		cash = { 0, 10 },
		scrap = { 3, 8 },
		roamers = 5,
		color = Color3.fromRGB(110, 110, 120),
		flavor = "Piles of metal everywhere. Scrap heaven.",
	},
	{
		id = "Pharmacy",
		name = "Corner Pharmacy",
		crates = 4,
		cash = { 15, 35 },
		scrap = { 1, 3 },
		roamers = 3,
		color = Color3.fromRGB(60, 150, 200),
		flavor = "Somebody left in a hurry. Check behind the counter.",
	},
	{
		id = "Farmhouse",
		name = "Lonely Farmhouse",
		crates = 4,
		cash = { 5, 20 },
		scrap = { 2, 5 },
		roamers = 2,
		color = Color3.fromRGB(170, 60, 50),
		flavor = "A quiet barn. Too quiet?",
	},
	{
		id = "Hardware",
		name = "Hardware Store",
		crates = 5,
		cash = { 5, 15 },
		scrap = { 3, 6 },
		roamers = 4,
		color = Color3.fromRGB(230, 150, 40),
		flavor = "Bolts, sheet metal and power tools. Grab what you can.",
	},
} :: { ScavengePlace }

-- Story choices on the road. Effects: cash, scrap, busHp (negative = damage), horde (true starts a
-- small horde right away), extraStop (adds a stop to this leg). `chance` is the odds the main result
-- happens; otherwise the fail result happens.
export type Effects = { cash: number?, scrap: number?, busHp: number?, horde: boolean?, extraStop: boolean? }
export type ChoiceOption = {
	label: string,
	result: string,
	effects: Effects,
	chance: number?,
	failResult: string?,
	failEffects: Effects?,
}
export type ChoiceEvent = { id: string, title: string, text: string, options: { ChoiceOption } }

Config.ChoiceEvents = {
	{
		id = "Hitchhiker",
		title = "A Survivor Waves",
		text = "A woman with a toolbox waves from the roadside. \"Room for one more? I can fix things!\"",
		options = {
			{
				label = "Pick her up (-20 cash for food)",
				result = "She patches up the bus before hopping off at the next town. +80 bus HP.",
				effects = { cash = -20, busHp = 80 },
			},
			{ label = "Keep driving", result = "You wave back. She'll find another ride... probably.", effects = {} },
		},
	},
	{
		id = "Bridge",
		title = "Bridge Out!",
		text = "The bridge ahead has a huge hole in it. The river below looks shallow.",
		options = {
			{
				label = "Drive through the river",
				result = "Splash! The bus makes it across.",
				effects = {},
				chance = 0.5,
				failResult = "The bus scrapes a rock. -60 bus HP.",
				failEffects = { busHp = -60 },
			},
			{
				label = "Take the long detour",
				result = "The detour adds another stop to this trip.",
				effects = { extraStop = true },
			},
		},
	},
	{
		id = "Checkpoint",
		title = "Abandoned Checkpoint",
		text = "Army trucks sit empty at an old checkpoint. Something rattles inside one of them.",
		options = {
			{
				label = "Search the trucks",
				result = "Jackpot! +12 scrap and +40 cash.",
				effects = { scrap = 12, cash = 40 },
				chance = 0.6,
				failResult = "The rattling was zombies. Lots of them!",
				failEffects = { scrap = 4, horde = true },
			},
			{ label = "Drive past", result = "Better safe than sorry.", effects = {} },
		},
	},
	{
		id = "Trader",
		title = "Radio Trader",
		text = "\"Breaker breaker! Trader Jo here. I'll swap cash for scrap, fair and square.\"",
		options = {
			{ label = "Trade 10 scrap for 60 cash", result = "Deal! Jo tosses a bag of cash onto the roof.", effects = { scrap = -10, cash = 60 } },
			{ label = "Trade 50 cash for 10 scrap", result = "Jo hands over a crate of bolts and sheet metal.", effects = { cash = -50, scrap = 10 } },
			{ label = "No thanks", result = "\"Your loss, road buddy!\"", effects = {} },
		},
	},
	{
		id = "Tree",
		title = "Fallen Tree",
		text = "A giant tree blocks the whole road.",
		options = {
			{ label = "Ram it!", result = "CRUNCH. It moves, and so does your bumper. -40 bus HP.", effects = { busHp = -40 } },
			{ label = "Chop it up (-3 scrap for tools)", result = "It takes a while, but the road is clear. You keep the wood: +15 cash.", effects = { scrap = -3, cash = 15 } },
		},
	},
	{
		id = "Mall",
		title = "Dead Mall",
		text = "A huge shopping mall. The doors are chained, but a side window is open.",
		options = {
			{
				label = "Sneak in",
				result = "You find a cash register full of money! +70 cash.",
				effects = { cash = 70 },
				chance = 0.5,
				failResult = "Zombie mall cops! They chase you back to the bus.",
				failEffects = { horde = true },
			},
			{ label = "Not worth it", result = "Malls were always too crowded anyway.", effects = {} },
		},
	},
	{
		id = "Kid",
		title = "Lost Dog",
		text = "A scruffy dog is sitting in the middle of the road, wagging its tail.",
		options = {
			{
				label = "Let it ride along",
				result = "The dog sniffs out a buried stash before running home. +8 scrap, +25 cash.",
				effects = { scrap = 8, cash = 25 },
			},
			{ label = "Honk and go around", result = "The dog barks at you. Rude.", effects = {} },
		},
	},
	{
		id = "Storm",
		title = "Dust Storm",
		text = "A wall of dust rolls across the highway. You can barely see.",
		options = {
			{ label = "Wait it out", result = "The storm passes. Zombies were hiding in it, though!", effects = { horde = true } },
			{
				label = "Drive through it",
				result = "You make it through without a scratch.",
				effects = {},
				chance = 0.6,
				failResult = "You hit a wrecked car. -50 bus HP.",
				failEffects = { busHp = -50 },
			},
		},
	},
} :: { ChoiceEvent }

-- Cities ------------------------------------------------------------------------------------------
export type City = { name: string, lat: number, lon: number }

Config.Cities = {
	{ name = "Atlanta", lat = 33.75, lon = -84.39 },
	{ name = "Nashville", lat = 36.16, lon = -86.78 },
	{ name = "Charlotte", lat = 35.23, lon = -80.84 },
	{ name = "Birmingham", lat = 33.52, lon = -86.8 },
	{ name = "Memphis", lat = 35.15, lon = -90.05 },
	{ name = "Louisville", lat = 38.25, lon = -85.76 },
	{ name = "St. Louis", lat = 38.63, lon = -90.2 },
	{ name = "Kansas City", lat = 39.1, lon = -94.58 },
	{ name = "Dallas", lat = 32.78, lon = -96.8 },
	{ name = "Houston", lat = 29.76, lon = -95.37 },
	{ name = "San Antonio", lat = 29.42, lon = -98.49 },
	{ name = "Oklahoma City", lat = 35.47, lon = -97.52 },
	{ name = "Denver", lat = 39.74, lon = -104.99 },
	{ name = "Albuquerque", lat = 35.08, lon = -106.65 },
	{ name = "Phoenix", lat = 33.45, lon = -112.07 },
	{ name = "Las Vegas", lat = 36.17, lon = -115.14 },
	{ name = "Los Angeles", lat = 34.05, lon = -118.24 },
	{ name = "San Francisco", lat = 37.77, lon = -122.42 },
	{ name = "Portland", lat = 45.52, lon = -122.68 },
	{ name = "Seattle", lat = 47.61, lon = -122.33 },
	{ name = "Salt Lake City", lat = 40.76, lon = -111.89 },
	{ name = "Omaha", lat = 41.26, lon = -95.93 },
	{ name = "Minneapolis", lat = 44.98, lon = -93.27 },
	{ name = "Chicago", lat = 41.88, lon = -87.63 },
	{ name = "Indianapolis", lat = 39.77, lon = -86.16 },
	{ name = "Columbus", lat = 39.96, lon = -83.0 },
	{ name = "Detroit", lat = 42.33, lon = -83.05 },
	{ name = "Pittsburgh", lat = 40.44, lon = -80.0 },
	{ name = "Washington, D.C.", lat = 38.91, lon = -77.04 },
	{ name = "Philadelphia", lat = 39.95, lon = -75.17 },
	{ name = "New York", lat = 40.71, lon = -74.01 },
	{ name = "Boston", lat = 42.36, lon = -71.06 },
	{ name = "Jacksonville", lat = 30.33, lon = -81.66 },
	{ name = "Orlando", lat = 28.54, lon = -81.38 },
	{ name = "Miami", lat = 25.76, lon = -80.19 },
	{ name = "New Orleans", lat = 29.95, lon = -90.07 },
} :: { City }

Config.CityByName = {} :: { [string]: City }
for _, city in Config.Cities do
	Config.CityByName[city.name] = city
end

-- Straight-line miles between two cities.
function Config.miles(a: City, b: City): number
	local r = 3959
	local dLat = math.rad(b.lat - a.lat)
	local dLon = math.rad(b.lon - a.lon)
	local h = math.sin(dLat / 2) ^ 2 + math.cos(math.rad(a.lat)) * math.cos(math.rad(b.lat)) * math.sin(dLon / 2) ^ 2
	return math.floor(2 * r * math.asin(math.sqrt(h)))
end

Config.CityRepair = { cash = 40, hp = 150 } -- patch up the bus at a city
Config.CityRewardCash = 60 -- plus 0.2 cash per mile of the leg
Config.CityRewardScrap = 6
Config.NextCityChoices = 3 -- next stop is random among this many nearest unvisited cities

-- Town --------------------------------------------------------------------------------------------
Config.ScrapPileCooldown = 45 -- seconds, per player per pile
Config.ScrapPileScrap = { 1, 3 }
Config.ScrapPileCash = { 0, 5 }

-- Tutorial: step index -> what to do. Saved as tutorialStep; #Tutorial + 1 means finished.
Config.Tutorial = {
	"Talk to Mags at the bus depot",
	"Collect scrap from 3 scrap piles",
	"Buy a Wood Barricade from Pops",
	"Press BUILD and put the barricade on your bus",
	"Talk to Rook at the town gate to hit the road",
}
Config.TutorialScrapPiles = 3

Config.Dialog = {
	Mags = {
		intro = {
			"Name's Mags. I keep this town's buses running.",
			"The radio says the only safe places left are on the move. Zombies swarm anything that stays put.",
			"So we keep driving! That big yellow bus with your name on it? It's yours now.",
			"But a bare bus won't last ten miles. Go grab some scrap from the piles around town, then come see Pops at the shop.",
		},
		after = {
			"Armor goes on the sides, front and back. Turrets go on the roof.",
			"If a slot is empty, zombies hit the bus itself. Cover every gap!",
		},
	},
	Pops = {
		intro = {
			"Well hey there, rookie! Pops' Trading Post, finest junk in the state.",
			"Wood Barricades are cheap. Grab one and put it on your bus.",
		},
		after = { "Cash buys materials, scrap makes the good stuff. Come back when your pockets are heavy!" },
	},
	Rook = {
		notReady = {
			"I scout the roads. You're not ready yet.",
			"Get some armor on that bus first. Mags will show you how.",
		},
		intro = {
			"Looking sturdy! Here's how the road works.",
			"Every few miles something happens. A horde might hit you: get up on the roof and shoot!",
			"Sometimes you'll find an abandoned place. Hop off, grab supplies, get back before time runs out.",
			"Make it to the next city and you'll get paid. Ready?",
		},
		after = { "The road's waiting. Where to next?" },
	},
}

Config.OpeningRadio = "\"...if anyone can hear this: the cities are overrun. Don't stop. Keep moving...\""

-- Monetization (IDs are 0 until Aadi creates them on the Creator Dashboard) ----------------------
Config.GamePasses = {
	DoubleCash = { id = 0, price = 149, name = "2x Cash", description = "Earn double cash from everything, forever" },
	DoubleScrap = { id = 0, price = 149, name = "2x Scrap", description = "Earn double scrap from everything, forever" },
}

Config.Products = {
	CashSmall = { id = 0, price = 25, cash = 300, name = "Cash Bag", description = "300 cash" },
	CashLarge = { id = 0, price = 99, cash = 1500, name = "Cash Crate", description = "1,500 cash" },
}

Config.DailyReward = { BaseCash = 50, StreakBonus = 25, MaxStreak = 7 }

Config.Codes = {
	ROADTRIP = { cash = 100 },
	KEEPMOVING = { scrap = 10 },
}

return Config
