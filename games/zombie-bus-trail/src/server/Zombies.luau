--!strict
-- Scripted zombies (no Humanoids: cheap enough for big hordes on phones). Each zombie belongs to
-- one journey, picks a slot on that journey's bus, walks to it and hits it once a second.
-- Zombies are anchored part figures in workspace.Zombies, moved every frame with PivotTo.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)
local Bus = require(script.Parent.Bus)

export type Owner = {
	owner: Player,
	bus: Bus.BusState,
}

export type Zombie = {
	model: Model,
	kind: Config.ZombieType,
	hp: number,
	position: Vector3, -- feet, on the ground
	slotId: string,
	attackTimer: number,
	journey: Owner,
	phase: number, -- for the wobble
	dead: boolean,
}

local Zombies = {}

-- Set by Journey: called when a zombie dies to a player or turret, and when a bus piece breaks.
Zombies.onKill = function(_journey: Owner, _kind: Config.ZombieType) end
Zombies.onPieceBroken = function(_journey: Owner, _slotId: string, _pieceId: string) end

local folder = Instance.new("Folder")
folder.Name = "Zombies"
folder.Parent = Workspace
Zombies.Folder = folder

local all: { Zombie } = {}
local byModel: { [Model]: Zombie } = {}

local PANTS = Color3.fromRGB(60, 70, 90)

local function nearestSlots(journey: Owner, from: Vector3): { string }
	local scored = {}
	for _, slotId in Bus.ArmorSlots do
		local point = Bus.attackPoint(journey.bus, slotId)
		table.insert(scored, { id = slotId, d = (point - from).Magnitude })
	end
	table.sort(scored, function(a, b)
		return a.d < b.d
	end)
	local ids = {}
	for i = 1, math.min(4, #scored) do
		table.insert(ids, scored[i].id)
	end
	return ids
end

function Zombies.count(journey: Owner): number
	local n = 0
	for _, z in all do
		if z.journey == journey and not z.dead then
			n += 1
		end
	end
	return n
end

function Zombies.spawn(journey: Owner, kindId: string, position: Vector3): Zombie?
	local kind = Config.Zombies[kindId]
	if not kind or Zombies.count(journey) >= Config.MaxZombiesPerJourney then
		return nil
	end
	local options = nearestSlots(journey, position)
	local slotId = options[math.random(1, #options)]
	local target = Bus.attackPoint(journey.bus, slotId)
	local feet = CFrame.lookAt(position, Vector3.new(target.X, position.Y, target.Z))
	local model = Build.figure(`Zombie{kind.id}`, feet, folder, kind.skin, kind.shirt, PANTS, kind.scale, true)
	model:SetAttribute("Owner", journey.owner.UserId)
	model:SetAttribute("Kind", kind.id)
	local zombie: Zombie = {
		model = model,
		kind = kind,
		hp = kind.hp,
		position = position,
		slotId = slotId,
		attackTimer = 0,
		journey = journey,
		phase = math.random() * 10,
		dead = false,
	}
	table.insert(all, zombie)
	byModel[model] = zombie
	return zombie
end

local function poof(position: Vector3)
	local part = Build.raw({
		name = "Poof",
		size = Vector3.new(3, 3, 3),
		cframe = CFrame.new(position + Vector3.new(0, 2.5, 0)),
		color = Color3.fromRGB(150, 220, 120),
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		transparency = 0.3,
		canCollide = false,
		canQuery = false,
		parent = folder,
	})
	task.spawn(function()
		for i = 1, 6 do
			part.Size += Vector3.new(0.6, 0.6, 0.6)
			part.Transparency = 0.3 + i * 0.12
			task.wait(0.04)
		end
		part:Destroy()
	end)
end

local function remove(zombie: Zombie)
	zombie.dead = true
	byModel[zombie.model] = nil
	zombie.model:Destroy()
end

-- Damages a zombie. Returns true if it died. `byPlayer` = killed by the player or a turret
-- (rewards); false for thorns... which also reward, since the player built the spikes.
function Zombies.damage(zombie: Zombie, amount: number): boolean
	if zombie.dead then
		return false
	end
	zombie.hp -= amount
	-- Flash white.
	for _, part in zombie.model:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Torso" then
			local original = part.Color
			part.Color = Color3.new(1, 1, 1)
			task.delay(0.08, function()
				if part.Parent then
					part.Color = original
				end
			end)
		end
	end
	if zombie.hp <= 0 then
		poof(zombie.position)
		remove(zombie)
		Zombies.onKill(zombie.journey, zombie.kind)
		return true
	end
	return false
end

function Zombies.fromPart(part: Instance): Zombie?
	local model = part:FindFirstAncestorOfClass("Model")
	while model and not byModel[model] do
		model = model:FindFirstAncestorOfClass("Model")
	end
	return if model then byModel[model] else nil
end

function Zombies.nearest(journey: Owner, from: Vector3, range: number): Zombie?
	local best: Zombie? = nil
	local bestDistance = range
	for _, z in all do
		if z.journey == journey and not z.dead then
			local d = (z.position + Vector3.new(0, 3, 0) - from).Magnitude
			if d <= bestDistance then
				best = z
				bestDistance = d
			end
		end
	end
	return best
end

-- Every living zombie of a journey (copy, safe to damage while iterating).
function Zombies.list(journey: Owner): { Zombie }
	local list = {}
	for _, z in all do
		if z.journey == journey and not z.dead then
			table.insert(list, z)
		end
	end
	return list
end

-- Removes every zombie of a journey (no rewards).
function Zombies.clear(journey: Owner)
	for _, z in all do
		if z.journey == journey and not z.dead then
			remove(z)
		end
	end
end

local function hurtNearbyPlayer(zombie: Zombie, dt: number)
	local character = zombie.journey.owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or not root:IsA("BasePart") then
		return
	end
	local offset = root.Position - (zombie.position + Vector3.new(0, 3, 0))
	if offset.Magnitude < 3.5 * zombie.kind.scale then
		humanoid:TakeDamage(Config.ZombieTouchDamage * dt)
	end
end

local function step(dt: number)
	local i = 1
	while i <= #all do
		local z = all[i]
		if z.dead or not z.journey.bus.model.Parent then
			if not z.dead then
				remove(z)
			end
			table.remove(all, i)
			continue
		end
		z.phase += dt
		local target = Bus.attackPoint(z.journey.bus, z.slotId)
		local flatTarget = Vector3.new(target.X, z.position.Y, target.Z)
		local toTarget = flatTarget - z.position
		local distance = toTarget.Magnitude
		local wobble = math.sin(z.phase * 8) * 0.15
		if distance > 0.6 then
			local move = math.min(distance, z.kind.speed * dt)
			z.position += toTarget.Unit * move
			z.model:PivotTo(CFrame.lookAt(z.position, flatTarget) * CFrame.Angles(0, 0, wobble))
		else
			-- At the bus: face it and hit the slot once a second.
			local busCenter = z.journey.bus.base.Position
			z.model:PivotTo(CFrame.lookAt(z.position, Vector3.new(busCenter.X, z.position.Y, busCenter.Z)) * CFrame.Angles(math.sin(z.phase * 12) * 0.15, 0, 0))
			z.attackTimer += dt
			if z.attackTimer >= Config.ZombieAttackInterval then
				z.attackTimer = 0
				local thorns, broken = Bus.hit(z.journey.bus, z.slotId, z.kind.damage)
				if broken then
					Zombies.onPieceBroken(z.journey, z.slotId, broken)
				end
				if thorns > 0 then
					Zombies.damage(z, thorns)
				end
			end
		end
		if not z.dead then
			hurtNearbyPlayer(z, dt)
		end
		i += 1
	end
end

function Zombies.start()
	RunService.Heartbeat:Connect(step)
	Players.PlayerRemoving:Connect(function(player)
		for _, z in all do
			if z.journey.owner == player and not z.dead then
				remove(z)
			end
		end
	end)
end

return Zombies
