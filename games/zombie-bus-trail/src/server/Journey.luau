--!strict
-- Everything about a player's game: their bus, the trip from city to city, the events on the
-- road, the player weapon, roof turrets, the town tutorial and the shop. One State per player.
--
-- Phases: Town -> (Traveling -> Horde | Scavenge | Choice)... -> City -> Traveling ... -> Town.
-- A bus overrun at any point ends the trip ("Overrun") and sends the player home.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(script.Parent.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Monetization = require(script.Parent.Monetization)
local Bus = require(script.Parent.Bus)
local Zombies = require(script.Parent.Zombies)
local Trail = require(script.Parent.Trail)
local Town = require(script.Parent.Town)

export type EventInfo = {
	kind: string,
	title: string,
	text: string,
	options: { string }?,
	result: string?,
	endsAt: number?,
}

export type State = {
	owner: Player, -- Zombies.Owner fields
	bus: Bus.BusState,
	slot: number,
	phase: string,
	runId: number,
	current: string,
	destination: string,
	legMiles: number,
	milesDone: number,
	stops: number,
	stopIndex: number,
	legsDone: number,
	visited: { [string]: boolean },
	tripCash: number,
	tripScrap: number,
	tripMiles: number,
	tripCities: number,
	kills: number,
	event: EventInfo?,
	choice: number?,
	leaveStop: boolean,
	scavengeFolder: Folder?,
	lastShot: number,
	usedChoices: { [string]: boolean },
}

local Journey = {}

local states: { [Player]: State } = {}
local slotOwners: { [number]: Player } = {}
local busFolder = Instance.new("Folder")
busFolder.Name = "Buses"
busFolder.Parent = Workspace

local COMBAT = { Horde = true, Scavenge = true }
local DAY = 24 * 60 * 60

-- Helpers ----------------------------------------------------------------------------------------

local function notify(player: Player, text: string, kind: string?)
	Remotes.Notify:FireClient(player, text, kind or "info")
end

local function banner(player: Player, title: string, subtitle: string?)
	Remotes.Banner:FireClient(player, title, subtitle or "")
end

function Journey.snapshot(state: State): { [string]: any }
	local data = PlayerData.get(state.owner)
	local event = state.event
	local snap: { [string]: any } = {
		phase = state.phase,
		slot = state.slot,
		current = state.current,
		destination = state.destination,
		legMiles = state.legMiles,
		milesDone = math.floor(state.milesDone),
		stops = state.stops,
		stopIndex = state.stopIndex,
		busHp = math.ceil(state.bus.coreHp),
		busMax = state.bus.coreMax,
		zombies = Zombies.count(state),
		tripCash = state.tripCash,
		tripScrap = state.tripScrap,
		tripMiles = math.floor(state.tripMiles),
		tripCities = state.tripCities,
		passes = Monetization.passes(state.owner),
	}
	if event then
		snap.event = {
			kind = event.kind,
			title = event.title,
			text = event.text,
			options = event.options,
			result = event.result,
			timeLeft = if event.endsAt then math.max(0, math.ceil(event.endsAt - os.clock())) else nil,
		}
	end
	if data then
		snap.cash = data.cash
		snap.scrap = data.scrap
		snap.inventory = data.inventory
		snap.layout = data.layout
		snap.tutorialStep = data.tutorialStep
		snap.tutorialScrap = data.tutorialScrap
		snap.homeCity = data.homeCity
		snap.citiesReached = data.citiesReached
		snap.bestTripCities = data.bestTripCities
		snap.bestTripMiles = data.bestTripMiles
		snap.dailyReady = os.time() - data.lastDailyClaim >= DAY
	end
	return snap
end

function Journey.sync(player: Player)
	local state = states[player]
	if state then
		Remotes.State:FireClient(player, Journey.snapshot(state))
	end
end

-- Gives cash/scrap with pass bonuses. Positive amounts during a trip count toward trip totals.
local function reward(state: State, cash: number, scrap: number)
	local player = state.owner
	if cash > 0 and Monetization.hasPass(player, "DoubleCash") then
		cash *= 2
	end
	if scrap > 0 and Monetization.hasPass(player, "DoubleScrap") then
		scrap *= 2
	end
	PlayerData.give(player, cash, scrap)
	if state.phase ~= "Town" then
		state.tripCash += math.max(0, cash)
		state.tripScrap += math.max(0, scrap)
	end
end

local function teleport(player: Player, cframe: CFrame)
	local character = player.Character
	if character and character.Parent then
		character:PivotTo(cframe)
	end
end

local function advanceTutorial(state: State, fromStep: number)
	local data = PlayerData.get(state.owner)
	if not data or data.tutorialStep ~= fromStep then
		return
	end
	data.tutorialStep += 1
	local nextText = Config.Tutorial[data.tutorialStep]
	if nextText then
		notify(state.owner, `Next: {nextText}`, "good")
	else
		notify(state.owner, "Tutorial complete! The road is yours.", "good")
	end
end

local function randomRange(range: { number }): number
	return math.random(range[1], range[2])
end

-- Waits until `check()` is true. Returns false if the trip was cancelled meanwhile.
local function waitUntil(state: State, runId: number, check: () -> boolean): boolean
	while state.runId == runId do
		if check() then
			return true
		end
		task.wait(0.1)
	end
	return false
end

local function overrun(state: State): boolean
	return state.bus.coreHp <= 0
end

-- Next city: random among the nearest unvisited ones.
local function pickNext(state: State): Config.City
	local here = Config.CityByName[state.current]
	local options = {}
	for _, city in Config.Cities do
		if not state.visited[city.name] then
			table.insert(options, { city = city, miles = Config.miles(here, city) })
		end
	end
	if #options == 0 then
		-- Visited everything this trip: start the map over.
		state.visited = { [state.current] = true }
		return pickNext(state)
	end
	table.sort(options, function(a, b)
		return a.miles < b.miles
	end)
	local pick = options[math.random(1, math.min(Config.NextCityChoices, #options))]
	return pick.city
end

-- Shots ------------------------------------------------------------------------------------------

local function tracer(state: State, from: Vector3, to: Vector3, color: Color3)
	Remotes.Tracer:FireClient(state.owner, from, to, color)
end

local function killReward(state: State, kind: Config.ZombieType)
	local scrap = if math.random() < kind.scrapChance then kind.scrap else 0
	reward(state, kind.cash, scrap)
	state.kills += 1
end

-- Going home -------------------------------------------------------------------------------------

local function cleanupStop(state: State)
	if state.scavengeFolder then
		state.scavengeFolder:Destroy()
		state.scavengeFolder = nil
	end
end

local function goHome(state: State, wasOverrun: boolean)
	state.runId += 1 -- stops the trip thread
	local data = PlayerData.get(state.owner)
	Zombies.clear(state)
	cleanupStop(state)
	if data then
		data.bestTripMiles = math.max(data.bestTripMiles, math.floor(state.tripMiles))
		data.bestTripCities = math.max(data.bestTripCities, state.tripCities)
	end
	local summary = `Trip: {math.floor(state.tripMiles)} miles, {state.tripCities} cities, {state.kills} zombies, +{state.tripCash} cash, +{state.tripScrap} scrap`
	state.phase = "Town"
	state.event = nil
	state.choice = nil
	state.current = if data then data.homeCity else state.current
	state.destination = ""
	state.legMiles = 0
	state.milesDone = 0
	state.stops = 0
	state.stopIndex = 0
	Bus.moveTo(state.bus, Town.plotCFrame(state.slot))
	Bus.repairAll(state.bus)
	teleport(state.owner, Town.besidePlot(state.slot))
	if wasOverrun then
		banner(state.owner, "Back at Fort Hope", "Mags patched up your bus. Rebuild what broke!")
	else
		banner(state.owner, "Home sweet Fort Hope", "Your bus has been repaired.")
	end
	notify(state.owner, summary, "info")
	Journey.sync(state.owner)
end

local function doOverrun(state: State)
	local player = state.owner
	state.phase = "Overrun"
	state.event = { kind = "Overrun", title = "THE BUS IS OVERRUN!", text = "Everyone pile out and run!" }
	local loss = math.floor(state.tripCash * Config.OverrunCashLoss)
	if loss > 0 then
		PlayerData.give(player, -loss, 0)
		notify(player, `You dropped {loss} cash while escaping.`, "bad")
	end
	banner(player, "OVERRUN!", "The zombies broke through...")
	Journey.sync(player)
	local runId = state.runId
	task.wait(4)
	if state.runId == runId and states[player] == state then
		goHome(state, true)
	end
end

-- Events -----------------------------------------------------------------------------------------

-- Returns "ok", "overrun" or "cancel".
local function runHorde(state: State, runId: number, danger: number, small: boolean): string
	local H = Config.Horde
	local count = math.floor(H.BaseCount + H.CountPerDanger * danger)
	if small then
		count = math.max(3, math.floor(count * 0.5))
	end
	state.phase = "Horde"
	state.event = {
		kind = "Horde",
		title = if small then "Zombies!" else "HORDE INCOMING!",
		text = "Shoot them from the roof! Turrets fire by themselves.",
	}
	banner(state.owner, state.event.title, `{count} zombies are coming. Defend the bus!`)
	Journey.sync(state.owner)

	local spawned = 0
	local interval = H.SpawnSeconds / math.max(count, 1)
	local nextSpawn = 0
	local elapsed = 0
	while state.runId == runId do
		if overrun(state) then
			return "overrun"
		end
		if spawned < count and elapsed >= nextSpawn then
			local roll = math.random()
			local kind = "Walker"
			if danger >= H.BrutesFromDanger and roll < 0.12 then
				kind = "Brute"
			elseif danger >= H.RunnersFromDanger and roll < 0.4 then
				kind = "Runner"
			end
			-- Small bursts feel more like a horde than a steady trickle.
			local burst = math.min(count - spawned, if math.random() < 0.3 then 3 else 1)
			for _ = 1, burst do
				Zombies.spawn(state, kind, Trail.ring(state.slot, H.SpawnRadius + math.random(-10, 10)))
				spawned += 1
			end
			nextSpawn = elapsed + interval * burst
		end
		if spawned >= count and Zombies.count(state) == 0 then
			break
		end
		task.wait(0.1)
		elapsed += 0.1
	end
	if state.runId ~= runId then
		return "cancel"
	end
	local bonus = math.floor(H.BonusCashPerDanger * danger * (if small then 0.5 else 1))
	reward(state, bonus, 0)
	banner(state.owner, "Horde cleared!", `+{bonus} cash bonus`)
	return "ok"
end

local function runScavenge(state: State, runId: number): string
	local place = Config.ScavengePlaces[math.random(1, #Config.ScavengePlaces)]
	state.phase = "Scavenge"
	state.leaveStop = false
	state.event = {
		kind = "Scavenge",
		title = place.name,
		text = `{place.flavor} Search the glowing crates, then climb back aboard at the back of the bus.`,
		endsAt = os.clock() + Config.ScavengeSeconds,
	}
	local folder, crates = Trail.buildPlace(state.slot, place)
	state.scavengeFolder = folder
	local left = #crates
	for _, crate in crates do
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Search"
		prompt.ObjectText = "Crate"
		prompt.HoldDuration = 1
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = crate
		prompt.Triggered:Connect(function(player)
			if player ~= state.owner or state.phase ~= "Scavenge" or not crate.Parent then
				return
			end
			local cash = randomRange(place.cash)
			local scrap = randomRange(place.scrap)
			reward(state, cash, scrap)
			crate:Destroy()
			left -= 1
			local parts = {}
			if cash > 0 then
				table.insert(parts, `+{cash} cash`)
			end
			if scrap > 0 then
				table.insert(parts, `+{scrap} scrap`)
			end
			notify(player, if #parts > 0 then table.concat(parts, ", ") else "Empty... just old receipts.", "good")
			Journey.sync(player)
		end)
	end
	-- A few zombies wander over from the building.
	local center = Trail.busBase(state.slot) * CFrame.new(10, 0, 60)
	for _ = 1, place.roamers do
		local offset = Vector3.new(math.random(-25, 25), 0, math.random(-5, 25))
		Zombies.spawn(state, "Walker", (center * CFrame.new(offset)).Position)
	end
	teleport(state.owner, Bus.groundCFrame(state.bus) * CFrame.new(0, 0, 8))
	banner(state.owner, place.name, `{Config.ScavengeSeconds} seconds to grab supplies!`)
	Journey.sync(state.owner)

	local done = waitUntil(state, runId, function()
		return state.leaveStop or overrun(state) or left == 0 or os.clock() >= (state.event and state.event.endsAt or 0)
	end)
	if not done then
		return "cancel"
	end
	if overrun(state) then
		return "overrun"
	end
	if left == 0 then
		notify(state.owner, "You cleaned the place out!", "good")
	end
	cleanupStop(state)
	Zombies.clear(state) -- the bus drives off and leaves them behind
	teleport(state.owner, Bus.roofCFrame(state.bus))
	return "ok"
end

local function applyEffects(state: State, effects: Config.Effects)
	local cash = effects.cash or 0
	local scrap = effects.scrap or 0
	if cash ~= 0 or scrap ~= 0 then
		reward(state, cash, scrap)
	end
	if effects.busHp then
		Bus.repairCore(state.bus, effects.busHp)
	end
	if effects.extraStop then
		state.stops += 1
	end
end

local function runChoice(state: State, runId: number, danger: number): string
	local pool = {}
	for _, event in Config.ChoiceEvents do
		if not state.usedChoices[event.id] then
			table.insert(pool, event)
		end
	end
	if #pool == 0 then
		state.usedChoices = {}
		pool = table.clone(Config.ChoiceEvents)
	end
	local event = pool[math.random(1, #pool)]
	state.usedChoices[event.id] = true
	local labels = {}
	for _, option in event.options do
		table.insert(labels, option.label)
	end
	state.phase = "Choice"
	state.choice = nil
	state.event = { kind = "Choice", title = event.title, text = event.text, options = labels, endsAt = os.clock() + 45 }
	Journey.sync(state.owner)

	local answered = waitUntil(state, runId, function()
		return state.choice ~= nil or os.clock() >= (state.event and state.event.endsAt or 0)
	end)
	if not answered then
		return "cancel"
	end
	local index = state.choice or #event.options -- timed out: the last (safest) option
	local option = event.options[math.clamp(index, 1, #event.options)]
	local data = PlayerData.get(state.owner)
	-- Can't spend what you don't have.
	if data and (((option.effects.cash or 0) < 0 and data.cash < -(option.effects.cash or 0)) or ((option.effects.scrap or 0) < 0 and data.scrap < -(option.effects.scrap or 0))) then
		state.event = { kind = "Choice", title = event.title, text = event.text, result = "You can't afford that. You drive on." }
		Journey.sync(state.owner)
		task.wait(2.5)
		return if state.runId == runId then "ok" else "cancel"
	end
	local success = option.chance == nil or math.random() < option.chance
	local effects = if success then option.effects else (option.failEffects or {})
	local result = if success then option.result else (option.failResult or option.result)
	applyEffects(state, effects)
	state.event = { kind = "Choice", title = event.title, text = event.text, result = result }
	Journey.sync(state.owner)
	task.wait(3)
	if state.runId ~= runId then
		return "cancel"
	end
	if effects.horde then
		return runHorde(state, runId, danger, true)
	end
	return "ok"
end

local function runEvent(state: State, runId: number): string
	local data = PlayerData.get(state.owner)
	local danger = Config.danger(state.legsDone, state.stopIndex)
	local firstTrip = data ~= nil and data.citiesReached == 0 and state.legsDone == 0
	local kind: string
	if firstTrip and state.stopIndex == 1 then
		kind = "Horde" -- teach defending first, with a small horde
	elseif firstTrip and state.stopIndex == 2 then
		kind = "Scavenge"
	else
		local W = Config.EventWeights
		local roll = math.random() * (W.Horde + W.Scavenge + W.Choice)
		kind = if roll < W.Horde then "Horde" elseif roll < W.Horde + W.Scavenge then "Scavenge" else "Choice"
	end
	if kind == "Horde" then
		return runHorde(state, runId, danger, firstTrip)
	elseif kind == "Scavenge" then
		return runScavenge(state, runId)
	end
	return runChoice(state, runId, danger)
end

-- Drives `miles` over Config.TravelSeconds. Returns false if cancelled.
local function travel(state: State, runId: number, miles: number): boolean
	state.phase = "Traveling"
	state.event = nil
	local start = state.milesDone
	local elapsed = 0
	while elapsed < Config.TravelSeconds do
		task.wait(0.1)
		if state.runId ~= runId then
			return false
		end
		elapsed += 0.1
		local t = math.min(elapsed / Config.TravelSeconds, 1)
		local newDone = start + miles * t
		state.tripMiles += newDone - state.milesDone
		state.milesDone = newDone
	end
	return true
end

local function arriveCity(state: State, runId: number): boolean
	local player = state.owner
	local data = PlayerData.get(player)
	local city = state.destination
	state.current = city
	state.visited[city] = true
	state.tripCities += 1
	if data then
		data.citiesReached += 1
		PlayerData.refresh(player)
	end
	local cash = Config.CityRewardCash + math.floor(state.legMiles * 0.2)
	reward(state, cash, Config.CityRewardScrap)
	local nextCity = pickNext(state)
	local nextMiles = Config.miles(Config.CityByName[city], nextCity)
	state.phase = "City"
	state.choice = nil
	state.event = {
		kind = "City",
		title = `Welcome to {city}!`,
		text = `You made it! +{cash} cash, +{Config.CityRewardScrap} scrap. Buy and place new pieces, patch up the bus, then decide where to go.`,
		options = { `Drive on to {nextCity.name} ({nextMiles} mi)`, "Head back to Fort Hope" },
	}
	banner(player, `Welcome to {city}!`, "You survived the road. Take a breather.")
	Journey.sync(player)
	local answered = waitUntil(state, runId, function()
		return state.choice ~= nil
	end)
	if not answered then
		return false
	end
	if state.choice == 2 then
		goHome(state, false)
		return false
	end
	state.destination = nextCity.name
	return true
end

local function runTrip(state: State, runId: number)
	local player = state.owner
	local nextCity = pickNext(state)
	state.destination = nextCity.name
	while state.runId == runId do
		local from = Config.CityByName[state.current]
		local to = Config.CityByName[state.destination]
		state.legMiles = Config.miles(from, to)
		state.milesDone = 0
		state.stops = math.clamp(math.floor(state.legMiles / Config.MilesPerStopDivisor + 0.5), Config.MinStops, Config.MaxStops)
		state.stopIndex = 0
		Trail.setSign(state.slot, `{string.upper(to.name)}  {state.legMiles} MI`)
		banner(player, `Next stop: {to.name}`, `{state.legMiles} miles from {from.name}`)
		while state.stopIndex < state.stops do
			state.stopIndex += 1
			local remaining = state.legMiles - state.milesDone
			local segment = remaining / (state.stops - state.stopIndex + 2)
			if not travel(state, runId, segment) then
				return
			end
			local result = runEvent(state, runId)
			if result == "cancel" or state.runId ~= runId then
				return
			end
			if result == "overrun" then
				doOverrun(state)
				return
			end
		end
		if not travel(state, runId, state.legMiles - state.milesDone) then
			return
		end
		if not arriveCity(state, runId) then
			return
		end
		state.legsDone += 1
	end
end

-- Player actions ---------------------------------------------------------------------------------

function Journey.depart(player: Player): (boolean, string?)
	local state = states[player]
	local data = PlayerData.get(player)
	if not state or not data then
		return false, "Still loading"
	end
	if state.phase ~= "Town" then
		return false, "You're already on the road"
	end
	if data.tutorialStep < 5 then
		return false, "Finish getting ready first (see the checklist)"
	end
	if next(state.bus.pieces) == nil then
		return false, "Put at least one piece on your bus first!"
	end
	advanceTutorial(state, 5)
	state.runId += 1
	local runId = state.runId
	state.current = data.homeCity
	state.visited = { [data.homeCity] = true }
	state.legsDone = 0
	state.tripCash = 0
	state.tripScrap = 0
	state.tripMiles = 0
	state.tripCities = 0
	state.kills = 0
	state.usedChoices = {}
	Trail.ensureZone(state.slot)
	Bus.repairAll(state.bus)
	Bus.moveTo(state.bus, Trail.busBase(state.slot))
	teleport(player, Bus.roofCFrame(state.bus))
	state.phase = "Traveling"
	Journey.sync(player)
	task.spawn(runTrip, state, runId)
	return true, nil
end

function Journey.buy(player: Player, pieceId: unknown): (boolean, string?)
	local state = states[player]
	local data = PlayerData.get(player)
	if not state or not data or type(pieceId) ~= "string" then
		return false, "Not now"
	end
	if state.phase ~= "Town" and state.phase ~= "City" then
		return false, "You can only shop in town or in a city"
	end
	local piece = Config.PieceById[pieceId]
	if not piece then
		return false, "Unknown item"
	end
	if data.citiesReached < piece.unlockCities then
		return false, `Reach {piece.unlockCities} cities to unlock this`
	end
	if not PlayerData.canAfford(data, piece.cash, piece.scrap) then
		return false, "Not enough cash or scrap"
	end
	PlayerData.give(player, -piece.cash, -piece.scrap)
	data.inventory[pieceId] = (data.inventory[pieceId] or 0) + 1
	if pieceId == "Wood" then
		advanceTutorial(state, 3)
	end
	Journey.sync(player)
	return true, `Bought a {piece.name}! Press BUILD to put it on your bus.`
end

function Journey.place(player: Player, slotId: unknown, pieceId: unknown): (boolean, string?)
	local state = states[player]
	local data = PlayerData.get(player)
	if not state or not data or type(slotId) ~= "string" or type(pieceId) ~= "string" then
		return false, "Not now"
	end
	if state.phase ~= "Town" and state.phase ~= "City" then
		return false, "You can only build in town or in a city"
	end
	local slot = Bus.Slots[slotId]
	local piece = Config.PieceById[pieceId]
	if not slot or not piece then
		return false, "Can't put that there"
	end
	if (data.inventory[pieceId] or 0) <= 0 then
		return false, "You don't have one of those. Buy it from the shop!"
	end
	if slot.kind ~= piece.kind then
		return false, if piece.kind == "roof" then "Turrets go on the roof (blue spots)" else "Armor goes on the sides (green spots)"
	end
	if state.bus.pieces[slotId] then
		return false, "Something's already there"
	end
	if not Bus.place(state.bus, slotId, pieceId) then
		return false, "Can't put that there"
	end
	data.inventory[pieceId] -= 1
	if data.inventory[pieceId] <= 0 then
		data.inventory[pieceId] = nil
	end
	data.layout[slotId] = pieceId
	advanceTutorial(state, 4)
	Journey.sync(player)
	return true, nil
end

function Journey.remove(player: Player, slotId: unknown): (boolean, string?)
	local state = states[player]
	local data = PlayerData.get(player)
	if not state or not data or type(slotId) ~= "string" then
		return false, "Not now"
	end
	if state.phase ~= "Town" then
		return false, "You can only take pieces off in Fort Hope"
	end
	local removed = Bus.remove(state.bus, slotId)
	if not removed then
		return false, nil
	end
	data.layout[slotId] = nil
	data.inventory[removed] = (data.inventory[removed] or 0) + 1
	Journey.sync(player)
	return true, nil
end

function Journey.choose(player: Player, index: unknown): (boolean, string?)
	local state = states[player]
	if not state or type(index) ~= "number" or not state.event or not state.event.options then
		return false, nil
	end
	if state.phase ~= "Choice" and state.phase ~= "City" then
		return false, nil
	end
	local count = #state.event.options
	state.choice = math.clamp(math.floor(index), 1, count)
	return true, nil
end

function Journey.leaveStop(player: Player): (boolean, string?)
	local state = states[player]
	if not state or state.phase ~= "Scavenge" then
		return false, nil
	end
	state.leaveStop = true
	return true, nil
end

function Journey.repair(player: Player): (boolean, string?)
	local state = states[player]
	local data = PlayerData.get(player)
	if not state or not data or state.phase ~= "City" then
		return false, "You can only patch up the bus in a city"
	end
	if state.bus.coreHp >= state.bus.coreMax then
		return false, "The bus is already in great shape"
	end
	if data.cash < Config.CityRepair.cash then
		return false, "Not enough cash"
	end
	PlayerData.give(player, -Config.CityRepair.cash, 0)
	Bus.repairCore(state.bus, Config.CityRepair.hp)
	Journey.sync(player)
	return true, `Bus repaired +{Config.CityRepair.hp} HP`
end

local function shoot(player: Player, target: unknown)
	local state = states[player]
	if not state or not COMBAT[state.phase] or typeof(target) ~= "Vector3" then
		return
	end
	local now = os.clock()
	if now - state.lastShot < Config.Weapon.Cooldown then
		return
	end
	state.lastShot = now
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local origin = head.Position
	local direction = (target :: Vector3) - origin
	if direction.Magnitude < 0.1 then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Zombies.Folder }
	local result = Workspace:Raycast(origin, direction.Unit * Config.Weapon.Range, params)
	local hitPoint = if result then result.Position else origin + direction.Unit * Config.Weapon.Range
	tracer(state, origin, hitPoint, Color3.fromRGB(255, 230, 120))
	if result then
		local zombie = Zombies.fromPart(result.Instance)
		if zombie and zombie.journey == state then
			Zombies.damage(zombie, Config.Weapon.Damage)
		end
	end
end

-- Town interactions ------------------------------------------------------------------------------

local pileCooldowns: { [Player]: { [number]: number } } = {}

local function onScrapPile(player: Player, pile: number)
	local state = states[player]
	local data = PlayerData.get(player)
	if not state or not data or state.phase ~= "Town" then
		return
	end
	local cooldowns = pileCooldowns[player] or {}
	pileCooldowns[player] = cooldowns
	local now = os.clock()
	if (cooldowns[pile] or 0) > now then
		notify(player, `This pile is picked clean. Back in {math.ceil(cooldowns[pile] - now)}s`, "bad")
		return
	end
	cooldowns[pile] = now + Config.ScrapPileCooldown
	local scrap = randomRange(Config.ScrapPileScrap)
	local cash = randomRange(Config.ScrapPileCash)
	reward(state, cash, scrap)
	notify(player, if cash > 0 then `+{scrap} scrap, +{cash} cash` else `+{scrap} scrap`, "good")
	if data.tutorialStep == 2 then
		data.tutorialScrap += 1
		if data.tutorialScrap >= Config.TutorialScrapPiles then
			advanceTutorial(state, 2)
		end
	end
	Journey.sync(player)
end

local function onTalk(player: Player, npc: string)
	local state = states[player]
	local data = PlayerData.get(player)
	if not state or not data or state.phase ~= "Town" then
		return
	end
	local D = Config.Dialog
	if npc == "Mags" then
		if data.tutorialStep == 1 then
			Remotes.Dialog:FireClient(player, "Mags", D.Mags.intro, nil)
			advanceTutorial(state, 1)
			Journey.sync(player)
		else
			Remotes.Dialog:FireClient(player, "Mags", D.Mags.after, nil)
		end
	elseif npc == "Pops" then
		if data.tutorialStep <= 3 then
			Remotes.Dialog:FireClient(player, "Pops", D.Pops.intro, "Shop")
		else
			Remotes.OpenShop:FireClient(player)
		end
	elseif npc == "Rook" then
		if data.tutorialStep < 5 then
			Remotes.Dialog:FireClient(player, "Rook", D.Rook.notReady, nil)
		elseif data.tutorialStep == 5 then
			Remotes.Dialog:FireClient(player, "Rook", D.Rook.intro, "Depart")
		else
			Remotes.Dialog:FireClient(player, "Rook", D.Rook.after, "Depart")
		end
	end
end

-- Players ----------------------------------------------------------------------------------------

local function giveWeapon(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack or backpack:FindFirstChild(Config.Weapon.Name) then
		return
	end
	if player.Character and player.Character:FindFirstChild(Config.Weapon.Name) then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = Config.Weapon.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = "Tap or click to shoot zombies"
	tool.Grip = CFrame.new(0, -0.3, 0.6)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.5, 0.8, 2.2)
	handle.Color = Color3.fromRGB(120, 110, 90)
	handle.Material = Enum.Material.Metal
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	tool.Parent = backpack
end

local function onCharacter(player: Player, character: Model)
	task.defer(function()
		giveWeapon(player)
		local state = states[player]
		if not state then
			return
		end
		character:WaitForChild("HumanoidRootPart", 5)
		task.wait(0.1)
		if state.phase == "Town" then
			return
		end
		-- Died on the road: come back on the bus roof.
		teleport(player, if state.phase == "Scavenge" then Bus.groundCFrame(state.bus) else Bus.roofCFrame(state.bus))
	end)
end

local function freeSlot(): number?
	for slot = 1, Config.MaxPlayers do
		if not slotOwners[slot] then
			return slot
		end
	end
	return nil
end

local function onLoaded(player: Player)
	local data = PlayerData.get(player)
	if not data or states[player] then
		return
	end
	local slot = freeSlot()
	if not slot then
		player:Kick("This server is full of buses! Please join another server.")
		return
	end
	slotOwners[slot] = player
	local bus = Bus.create(player, Town.plotCFrame(slot), busFolder)
	local state: State = {
		owner = player,
		bus = bus,
		slot = slot,
		phase = "Town",
		runId = 0,
		current = data.homeCity,
		destination = "",
		legMiles = 0,
		milesDone = 0,
		stops = 0,
		stopIndex = 0,
		legsDone = 0,
		visited = {},
		tripCash = 0,
		tripScrap = 0,
		tripMiles = 0,
		tripCities = 0,
		kills = 0,
		event = nil,
		choice = nil,
		leaveStop = false,
		scavengeFolder = nil,
		lastShot = 0,
		usedChoices = {},
	}
	states[player] = state
	-- Rebuild their saved layout; drop anything that no longer fits.
	for slotId, pieceId in table.clone(data.layout) do
		if not Bus.place(bus, slotId, pieceId) then
			data.layout[slotId] = nil
			data.inventory[pieceId] = (data.inventory[pieceId] or 0) + 1
		end
	end
	local climb = bus.model:FindFirstChild("ClimbPoint")
	local prompt = climb and climb:FindFirstChild("ClimbPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Triggered:Connect(function(who)
			-- Only on the road: the roof's guard walls would trap a player in town.
			if who == player and state.phase ~= "Town" then
				teleport(player, Bus.roofCFrame(state.bus))
			end
		end)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
		if data.tutorialStep > 1 then
			teleport(player, Town.besidePlot(slot))
		end
	end
	Journey.sync(player)
	if data.tutorialStep == 1 then
		task.delay(2, function()
			if player.Parent then
				Remotes.Dialog:FireClient(player, "Radio", {
					Config.OpeningRadio,
					`You've made it to Fort Hope, a survivor camp outside {data.homeCity}.`,
					"Your bus is waiting at the depot. Talk to Mags, the mechanic, to get started.",
				}, nil)
			end
		end)
	end
end

local function onLeaving(player: Player)
	local state = states[player]
	if not state then
		return
	end
	state.runId += 1
	cleanupStop(state)
	Zombies.clear(state)
	Bus.destroy(state.bus)
	slotOwners[state.slot] = nil
	states[player] = nil
	pileCooldowns[player] = nil
end

local function stepTurrets(dt: number)
	for _, state in states do
		if COMBAT[state.phase] then
			for _, turret in Bus.turrets(state.bus) do
				turret.cooldown -= dt
				if turret.cooldown <= 0 and turret.head then
					local piece = Config.PieceById[turret.pieceId]
					local zombie = Zombies.nearest(state, turret.head.Position, piece.range or 50)
					if zombie then
						local aimAt = zombie.position + Vector3.new(0, 3 * zombie.kind.scale, 0)
						Bus.aimTurret(turret, aimAt)
						tracer(state, Bus.muzzle(turret), aimAt, Color3.fromRGB(255, 150, 60))
						Zombies.damage(zombie, piece.damage or 5)
						turret.cooldown = piece.fireRate or 0.6
					else
						turret.cooldown = 0.15
					end
				end
			end
		end
	end
end

function Journey.state(player: Player): State?
	return states[player]
end

function Journey.start()
	Zombies.onKill = function(journey, kind)
		killReward(journey :: any, kind)
	end
	Zombies.onPieceBroken = function(journey, slotId, pieceId)
		local state = journey :: any
		local data = PlayerData.get(state.owner)
		if data then
			data.layout[slotId] = nil
		end
		local piece = Config.PieceById[pieceId]
		notify(state.owner, `Your {if piece then piece.name else "armor"} broke! Zombies can get through there now.`, "bad")
	end
	Town.onTalk = onTalk
	Town.onScrapPile = onScrapPile

	Remotes.Shoot.OnServerEvent:Connect(shoot)
	Remotes.Buy.OnServerInvoke = Journey.buy
	Remotes.Place.OnServerInvoke = Journey.place
	Remotes.Remove.OnServerInvoke = Journey.remove
	Remotes.Depart.OnServerInvoke = Journey.depart
	Remotes.Choose.OnServerInvoke = Journey.choose
	Remotes.LeaveStop.OnServerInvoke = Journey.leaveStop
	Remotes.Repair.OnServerInvoke = Journey.repair
	Remotes.DialogDone.OnServerInvoke = function()
		return true
	end

	PlayerData.Loaded:Connect(onLoaded)
	for _, player in Players:GetPlayers() do
		if PlayerData.get(player) then
			task.spawn(onLoaded, player)
		end
	end
	Players.PlayerRemoving:Connect(onLeaving)
	Monetization.Changed:Connect(function(player)
		Journey.sync(player)
	end)

	RunService.Heartbeat:Connect(stepTurrets)
	-- Keep HUDs fresh (HP, timers, miles) while on the road.
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(0.25)
			tick += 1
			for player, state in states do
				if state.phase ~= "Town" or tick % 8 == 0 then
					Journey.sync(player)
				end
			end
		end
	end)
end

return Journey
