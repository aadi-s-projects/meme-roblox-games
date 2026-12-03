--!strict
-- Huss Huss Hoops server entry point.
-- Core loop: dribble → earn Huss → buy balls / shoes / courts → earn each court's party invite →
-- rebirth ("the party's over, back home alone") for a permanent multiplier.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.PlayerData)
local Monetization = require(script.Monetization)
local MapBuilder = require(script.MapBuilder)
local Zones = require(script.Zones)

MapBuilder.build()
Zones.start()
PlayerData.start()
Monetization.start()

-- Remotes -------------------------------------------------------------------------------------

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"

local function remoteFunction(name: string): RemoteFunction
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local function remoteEvent(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local DribbleEvent = remoteEvent("Dribble") -- client → server: one dribble
local SetAutoEvent = remoteEvent("SetAutoDribble") -- client → server: toggle auto-dribble
local StateEvent = remoteEvent("State") -- server → client: full state snapshot
local ProgressEvent = remoteEvent("Progress") -- server → client: where you are + invite progress
local NotifyEvent = remoteEvent("Notify") -- server → client: (text, kind)
local GetState = remoteFunction("GetState")
local Buy = remoteFunction("Buy")
local EquipTrail = remoteFunction("EquipTrail")
local Rebirth = remoteFunction("Rebirth")
local ClaimDaily = remoteFunction("ClaimDaily")
local RedeemCode = remoteFunction("RedeemCode")
local GoToCourt = remoteFunction("GoToCourt")

-- Helpers -------------------------------------------------------------------------------------

local DAY = 24 * 60 * 60

local courtById: { [string]: Config.Court } = {}
local courtIndex: { [string]: number } = {}
for i, court in Config.Courts do
	courtById[court.id] = court
	courtIndex[court.id] = i
end

local autoOn: { [Player]: boolean } = {}
local lastDribble: { [Player]: number } = {}
local lastSwish: { [Player]: number } = {}

local function snapshot(player: Player): { [string]: any }?
	local data = PlayerData.get(player)
	if not data then
		return nil
	end
	local packs = {}
	for name in Config.Products do
		packs[name] = Monetization.packHuss(player, name)
	end
	local sinceDaily = os.time() - data.lastDailyClaim
	return {
		huss = data.huss,
		rebirths = data.rebirths,
		ball = data.ball,
		shoe = data.shoe,
		courts = data.courts,
		invites = data.invites,
		courtDribbles = data.courtDribbles,
		trails = data.trails,
		equippedTrail = data.equippedTrail,
		partyAnimal = data.partyAnimal,
		rebirthCost = PlayerData.rebirthCost(data),
		rebirthMultiplier = PlayerData.rebirthMultiplier(data),
		dribbleValue = PlayerData.dribbleValue(data),
		passes = Monetization.passes(player),
		autoDribble = autoOn[player] == true,
		dailySecondsLeft = math.max(0, DAY - sinceDaily),
		packHuss = packs,
	}
end

local function pushState(player: Player)
	local state = snapshot(player)
	if state then
		StateEvent:FireClient(player, state)
	end
end

local function notify(player: Player, text: string, kind: string?)
	NotifyEvent:FireClient(player, text, kind or "info")
end

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

local function bestCourtMultiplier(data: PlayerData.Data): number
	local best = 1
	for _, court in Config.Courts do
		if data.courts[court.id] then
			best = math.max(best, court.multiplier)
		end
	end
	return best
end

-- Huss per dribble at the player's current spot, and the court whose invite this dribble counts
-- toward (if any). Courts you haven't bought and parties you aren't invited to pay the base rate.
local function dribbleRate(player: Player, data: PlayerData.Data): (number, string?, string)
	local location = Zones.locate(player)
	local multiplier = PlayerData.rebirthMultiplier(data)
	local countsFor: string? = nil
	local label = "Street"

	if location.party and data.invites[location.party] then
		local court = courtById[location.party]
		multiplier *= court.multiplier * Config.PartyBonus
		label = court.party
	elseif location.court and data.courts[location.court] then
		local court = courtById[location.court]
		multiplier *= court.multiplier
		label = court.name
		if not data.invites[court.id] then
			countsFor = court.id
		end
	elseif location.vip and Monetization.hasPass(player, "VIP") then
		multiplier *= bestCourtMultiplier(data) * Config.VipBonus
		label = "VIP Lounge"
	elseif location.court then
		label = `{courtById[location.court].name} (locked)`
	end

	if Monetization.hasPass(player, "DoubleHuss") then
		multiplier *= 2
	end
	return Config.Balls[data.ball].power * multiplier, countsFor, label
end

local function applyTitles(player: Player, data: PlayerData.Data)
	player:SetAttribute("PartyAnimal", data.partyAnimal)
	player:SetAttribute("BallTier", data.ball)
end

local function applyTrail(player: Player)
	local data = PlayerData.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not data or not root then
		return
	end
	local old = root:FindFirstChild("HussTrail")
	if old then
		old:Destroy()
	end
	for _, name in { "HussTrailTop", "HussTrailBottom" } do
		local attachment = root:FindFirstChild(name)
		if attachment then
			attachment:Destroy()
		end
	end
	local trailConfig: Config.Trail? = nil
	for _, trail in Config.Trails do
		if trail.name == data.equippedTrail and data.trails[trail.name] then
			trailConfig = trail
		end
	end
	if not trailConfig then
		return
	end
	local top = Instance.new("Attachment")
	top.Name = "HussTrailTop"
	top.Position = Vector3.new(0, 0.8, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Name = "HussTrailBottom"
	bottom.Position = Vector3.new(0, -0.8, 0)
	bottom.Parent = root
	local trail = Instance.new("Trail")
	trail.Name = "HussTrail"
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = ColorSequence.new(trailConfig.colors[1], trailConfig.colors[#trailConfig.colors])
	trail.Lifetime = 0.6
	trail.LightEmission = 0.7
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.Parent = root
end

-- Core loop: dribbling ------------------------------------------------------------------------

local function doDribble(player: Player, auto: boolean?): boolean
	local data = PlayerData.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not character or not humanoid or humanoid.Health <= 0 then
		return false
	end
	local now = os.clock()
	local cooldown = Config.Shoes[data.shoe].cooldown
	-- Client dribbles get a little slack for network jitter; auto-dribble runs at exactly the shoe speed.
	local minGap = if auto then cooldown else cooldown * 0.9
	if lastDribble[player] and now - lastDribble[player] < minGap then
		return false -- too fast: ignore (stops autoclickers going past the shoe speed)
	end
	lastDribble[player] = now

	local rate, countsFor, label = dribbleRate(player, data)
	PlayerData.addHuss(player, rate)
	data.totalDribbles += 1
	character:SetAttribute("Dribbling", true)

	local progress: { [string]: any } = { label = label, rate = rate }
	if countsFor then
		local court = courtById[countsFor]
		local count = (data.courtDribbles[countsFor] or 0) + 1
		data.courtDribbles[countsFor] = count
		progress.court = countsFor
		progress.count = count
		progress.needed = court.inviteDribbles
		if count >= court.inviteDribbles then
			data.invites[countsFor] = true
			progress.invited = true
			notify(player, `You're invited to the {court.party}! The door is open.`, "invite")
			local all = true
			for _, c in Config.Courts do
				if not data.invites[c.id] then
					all = false
				end
			end
			if all and not data.partyAnimal then
				data.partyAnimal = true
				applyTitles(player, data)
				notify(player, `Every party invited you! You earned the "{Config.PartyAnimalTitle}" title.`, "invite")
			end
			pushState(player)
		end
	end
	ProgressEvent:FireClient(player, progress)
	return true
end

DribbleEvent.OnServerEvent:Connect(function(player: Player)
	doDribble(player)
end)

SetAutoEvent.OnServerEvent:Connect(function(player: Player, on: unknown)
	autoOn[player] = on == true and Monetization.hasPass(player, "AutoDribble")
	pushState(player)
end)

-- Auto-dribble (pass) and clearing the "Dribbling" look when someone stops.
task.spawn(function()
	while true do
		task.wait(0.05)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			if autoOn[player] then
				doDribble(player, true)
			end
			local character = player.Character
			if character and character:GetAttribute("Dribbling") and now - (lastDribble[player] or 0) > 0.7 then
				character:SetAttribute("Dribbling", false)
			end
		end
	end
end)

-- Hoop pads: a swish pays Config.HoopBonusDribbles dribbles' worth, once every few seconds.
local function onHoopTouched(hit: BasePart)
	local character = hit.Parent
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end
	local data = PlayerData.get(player)
	local now = os.clock()
	if not data or (lastSwish[player] and now - lastSwish[player] < Config.HoopCooldown) then
		return
	end
	lastSwish[player] = now
	local rate = dribbleRate(player, data)
	local gained = PlayerData.addHuss(player, rate * Config.HoopBonusDribbles)
	notify(player, `SWISH! +{formatNumber(gained)} Huss`, "swish")
end

for _, pad in CollectionService:GetTagged("HoopPad") do
	local parts: { Instance } = if pad:IsA("BasePart") then { pad } else pad:GetDescendants()
	for _, part in parts do
		if part:IsA("BasePart") then
			part.Touched:Connect(onHoopTouched)
		end
	end
end

-- Shop ----------------------------------------------------------------------------------------

type BuyResult = { ok: boolean, message: string }

Buy.OnServerInvoke = function(player: Player, category: unknown, which: unknown): BuyResult
	local data = PlayerData.get(player)
	if not data then
		return { ok = false, message = "Still loading..." }
	end

	if category == "ball" or category == "shoe" then
		local list: { { name: string, price: number } } = if category == "ball"
			then Config.Balls :: any
			else Config.Shoes :: any
		local current = if category == "ball" then data.ball else data.shoe
		if which ~= current + 1 or not list[current + 1] then
			return { ok = false, message = "Buy the one before it first" }
		end
		local item = list[current + 1]
		if not PlayerData.spend(player, item.price) then
			return { ok = false, message = `Need {formatNumber(item.price)} Huss` }
		end
		if category == "ball" then
			data.ball = current + 1
			applyTitles(player, data)
		else
			data.shoe = current + 1
		end
		pushState(player)
		return { ok = true, message = `Got the {item.name}!` }
	elseif category == "court" then
		if type(which) ~= "string" or not courtById[which] then
			return { ok = false, message = "Unknown court" }
		end
		local court = courtById[which]
		if data.courts[court.id] then
			return { ok = false, message = "Already unlocked" }
		end
		local previous = Config.Courts[courtIndex[court.id] - 1]
		if previous and not data.courts[previous.id] then
			return { ok = false, message = `Unlock {previous.name} first` }
		end
		if not PlayerData.spend(player, court.price) then
			return { ok = false, message = `Need {formatNumber(court.price)} Huss` }
		end
		data.courts[court.id] = true
		pushState(player)
		notify(player, `{court.name} unlocked! Huss x{court.multiplier} there.`, "unlock")
		return { ok = true, message = `{court.name} unlocked!` }
	elseif category == "trail" then
		local trail: Config.Trail? = nil
		for _, t in Config.Trails do
			if t.name == which then
				trail = t
			end
		end
		if not trail then
			return { ok = false, message = "Unknown trail" }
		end
		if not data.trails[trail.name] then
			if not PlayerData.spend(player, trail.price) then
				return { ok = false, message = `Need {formatNumber(trail.price)} Huss` }
			end
			data.trails[trail.name] = true
		end
		data.equippedTrail = trail.name
		applyTrail(player)
		pushState(player)
		return { ok = true, message = `{trail.name} equipped!` }
	end
	return { ok = false, message = "Unknown item" }
end

EquipTrail.OnServerInvoke = function(player: Player, name: unknown): BuyResult
	local data = PlayerData.get(player)
	if not data or type(name) ~= "string" then
		return { ok = false, message = "Can't do that" }
	end
	if name ~= "" and not data.trails[name] then
		return { ok = false, message = "You don't own that trail" }
	end
	data.equippedTrail = name
	applyTrail(player)
	pushState(player)
	return { ok = true, message = if name == "" then "Trail off" else `{name} equipped!` }
end

-- Rebirth, daily reward, codes -----------------------------------------------------------------

Rebirth.OnServerInvoke = function(player: Player): BuyResult
	local data = PlayerData.get(player)
	if not data then
		return { ok = false, message = "Still loading..." }
	end
	local cost = PlayerData.rebirthCost(data)
	if not PlayerData.rebirth(player, false) then
		return { ok = false, message = `Need {formatNumber(cost)} Huss to rebirth` }
	end
	applyTitles(player, data)
	pushState(player)
	-- Back home alone: send them to the driveway.
	player:LoadCharacter()
	return { ok = true, message = `The party's over... back home alone. Huss x{PlayerData.rebirthMultiplier(data)} forever!` }
end

ClaimDaily.OnServerInvoke = function(player: Player): BuyResult
	local data = PlayerData.get(player)
	if not data then
		return { ok = false, message = "Still loading..." }
	end
	local now = os.time()
	local since = now - data.lastDailyClaim
	if since < DAY then
		local hours = math.ceil((DAY - since) / 3600)
		return { ok = false, message = `Next reward in {hours}h` }
	end
	-- Missing a day resets the streak to 1. Players never lose items or Huss.
	if since < 2 * DAY then
		data.dailyStreak = math.min(data.dailyStreak + 1, Config.DailyReward.MaxStreak)
	else
		data.dailyStreak = 1
	end
	data.lastDailyClaim = now
	local dribbles = Config.DailyReward.BaseDribbles + (data.dailyStreak - 1) * Config.DailyReward.StreakBonusDribbles
	local gained = PlayerData.addHuss(player, dribbles * PlayerData.dribbleValue(data))
	pushState(player)
	return { ok = true, message = `+{formatNumber(gained)} Huss! Day {data.dailyStreak} streak` }
end

RedeemCode.OnServerInvoke = function(player: Player, code: unknown): BuyResult
	local data = PlayerData.get(player)
	if not data or type(code) ~= "string" then
		return { ok = false, message = "Invalid code" }
	end
	local key = string.upper((code:gsub("%s", "")))
	local dribbles = (Config.Codes :: { [string]: number })[key]
	if not dribbles then
		return { ok = false, message = "Invalid code" }
	end
	if data.redeemedCodes[key] then
		return { ok = false, message = "Already redeemed" }
	end
	data.redeemedCodes[key] = true
	local gained = PlayerData.addHuss(player, dribbles * PlayerData.dribbleValue(data))
	pushState(player)
	return { ok = true, message = `Code redeemed: +{formatNumber(gained)} Huss!` }
end

GetState.OnServerInvoke = function(player: Player)
	return snapshot(player)
end

-- Shop "GO" button: jump to a court you own (handy on phones; the town is long).
local courtSpots: { [string]: Vector3 } = {}
for _, floor in CollectionService:GetTagged("Court") do
	local id = floor:GetAttribute("CourtId")
	if type(id) == "string" then
		local cframe: CFrame, size: Vector3
		if floor:IsA("BasePart") then
			cframe, size = floor.CFrame, floor.Size
		elseif floor:IsA("Model") then
			cframe, size = floor:GetBoundingBox()
		else
			continue
		end
		courtSpots[id] = cframe.Position + Vector3.new(0, size.Y / 2 + 4, -size.Z / 4)
	end
end

GoToCourt.OnServerInvoke = function(player: Player, courtId: unknown): BuyResult
	local data = PlayerData.get(player)
	local character = player.Character
	if not data or not character or type(courtId) ~= "string" or not courtSpots[courtId] then
		return { ok = false, message = "Can't go there" }
	end
	if not data.courts[courtId] then
		return { ok = false, message = "Unlock it first" }
	end
	character:PivotTo(CFrame.new(courtSpots[courtId]))
	return { ok = true, message = `Welcome to the {courtById[courtId].name}!` }
end

-- Player lifecycle ------------------------------------------------------------------------------

PlayerData.Loaded:Connect(function(player: Player)
	local data = PlayerData.get(player)
	if data then
		applyTitles(player, data)
	end
	pushState(player)
	applyTrail(player)
end)

Monetization.Changed:Connect(function(player: Player, what: string)
	if not Monetization.hasPass(player, "AutoDribble") then
		autoOn[player] = nil
	end
	local data = PlayerData.get(player)
	if what == "RebirthToken" and data then
		-- Same as a Huss rebirth: reset the ball look and send them home (out of locked areas).
		applyTitles(player, data)
		player:LoadCharacter()
		notify(player, `The party's over... back home alone. Huss x{PlayerData.rebirthMultiplier(data)} forever!`, "invite")
	end
	pushState(player)
end)

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function()
		task.defer(applyTrail, player)
	end)
end
Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	autoOn[player] = nil
	lastDribble[player] = nil
	lastSwish[player] = nil
end)

-- Remotes go live last, so clients never call into a half-started server.
remotes.Parent = ReplicatedStorage
