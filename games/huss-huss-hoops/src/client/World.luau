--!strict
-- Client-side world: opens gates/doors you've unlocked, bounces everyone's basketball while they
-- dribble, makes the parties move (dance tiles, dancers, disco balls) and opens the shop pad.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer

local World = {}

local NEONS = {
	Color3.fromRGB(255, 70, 200),
	Color3.fromRGB(150, 80, 255),
	Color3.fromRGB(40, 230, 255),
	Color3.fromRGB(255, 220, 60),
	Color3.fromRGB(80, 255, 140),
}

local function partsOf(instance: Instance): { BasePart }
	local parts = {}
	if instance:IsA("BasePart") then
		table.insert(parts, instance)
	end
	for _, d in instance:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	return parts
end

-- Gates -----------------------------------------------------------------------------------------

local function setOpen(instance: Instance, open: boolean)
	for _, part in partsOf(instance) do
		if part:GetAttribute("ClosedTransparency") == nil then
			part:SetAttribute("ClosedTransparency", part.Transparency)
		end
		part.CanCollide = not open
		part.Transparency = if open then 0.9 else part:GetAttribute("ClosedTransparency") :: number
	end
end

-- Opens the court gates, party doors and VIP gate this player has earned. Locally only: other
-- players still see (and bump into) their own locked gates.
local lastState: { [string]: any }? = nil

function World.refreshGates(state: { [string]: any })
	lastState = state
	for _, gate in CollectionService:GetTagged("CourtGate") do
		local id = gate:GetAttribute("CourtId")
		setOpen(gate, type(id) == "string" and state.courts[id] == true)
	end
	for _, door in CollectionService:GetTagged("PartyDoor") do
		local id = door:GetAttribute("CourtId")
		setOpen(door, type(id) == "string" and state.invites[id] == true)
	end
	local vip = state.passes.VIP == true or player:GetAttribute("VIP") == true
	for _, gate in CollectionService:GetTagged("VipGate") do
		setOpen(gate, vip)
	end
end

-- Dribbling basketballs -----------------------------------------------------------------------

local ballFolder = Instance.new("Folder")
ballFolder.Name = "DribbleBalls"
ballFolder.Parent = workspace

local balls: { [Player]: BasePart } = {}

local function ballFor(p: Player): BasePart
	local ball = balls[p]
	if not ball or not ball.Parent then
		ball = Instance.new("Part")
		ball.Name = `Ball_{p.Name}`
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.new(2, 2, 2)
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CanTouch = false
		ball.CastShadow = true
		ball.Parent = ballFolder
		balls[p] = ball
	end
	return ball :: BasePart
end

local function updateBalls(now: number)
	for _, p in Players:GetPlayers() do
		local character = p.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			local old = balls[p]
			if old then
				old:Destroy()
				balls[p] = nil
			end
			continue
		end
		local ball = ballFor(p)
		local tier = math.clamp((p:GetAttribute("BallTier") :: number?) or 1, 1, #Config.Balls)
		local ballConfig = Config.Balls[tier]
		ball.Color = ballConfig.color
		ball.Material = if tier >= 3 then Enum.Material.Neon else Enum.Material.SmoothPlastic

		-- Ground is about (HipHeight + half the root part) below the root.
		local toGround = humanoid.HipHeight + root.Size.Y / 2
		local y: number
		if character and character:GetAttribute("Dribbling") then
			local bounce = math.abs(math.sin(now * math.pi / 0.42))
			y = -toGround + 1 + bounce * (toGround - 1.2)
		else
			y = -0.6 -- held at the hip
		end
		ball.CFrame = root.CFrame * CFrame.new(1.6, y, -1.2)
	end
end

Players.PlayerRemoving:Connect(function(p)
	local ball = balls[p]
	if ball then
		ball:Destroy()
		balls[p] = nil
	end
end)

-- Party animation -----------------------------------------------------------------------------

type Dancer = { model: Instance, base: CFrame, phase: number }
local dancers: { Dancer } = {}

local function trackDancer(instance: Instance)
	local base: CFrame
	if instance:IsA("Model") then
		base = instance:GetPivot()
	elseif instance:IsA("BasePart") then
		base = instance.CFrame
	else
		return
	end
	table.insert(dancers, { model = instance, base = base, phase = math.random() * math.pi * 2 })
end

local function pivot(instance: Instance, cframe: CFrame)
	if instance:IsA("Model") then
		instance:PivotTo(cframe)
	elseif instance:IsA("BasePart") then
		instance.CFrame = cframe
	end
end

local function animateParties(now: number)
	for _, dancer in dancers do
		local bob = math.abs(math.sin(now * 5 + dancer.phase)) * 0.9
		local sway = math.sin(now * 2.5 + dancer.phase) * 0.25
		pivot(dancer.model, dancer.base * CFrame.new(0, bob, 0) * CFrame.Angles(0, sway, 0))
	end
	for _, disco in CollectionService:GetTagged("DiscoBall") do
		if disco:IsA("BasePart") then
			disco.CFrame = CFrame.new(disco.Position) * CFrame.Angles(0, now * 1.5, 0)
		end
	end
end

local function cycleTiles(step: number)
	for i, tile in CollectionService:GetTagged("DanceTile") do
		if tile:IsA("BasePart") then
			tile.Color = NEONS[(i + step) % #NEONS + 1]
		end
	end
end

-- Shop pad --------------------------------------------------------------------------------------

function World.onShopPad(callback: () -> ())
	local last = 0
	local function touched(hit: BasePart)
		local character = player.Character
		if character and hit:IsDescendantOf(character) and os.clock() - last > 3 then
			last = os.clock()
			callback()
		end
	end
	local function hook(pad: Instance)
		for _, part in partsOf(pad) do
			part.Touched:Connect(touched)
		end
	end
	for _, pad in CollectionService:GetTagged("ShopPad") do
		hook(pad)
	end
	CollectionService:GetInstanceAddedSignal("ShopPad"):Connect(hook)
end

function World.start()
	for _, tag in { "CourtGate", "PartyDoor", "VipGate" } do
		CollectionService:GetInstanceAddedSignal(tag):Connect(function()
			if lastState then
				World.refreshGates(lastState)
			end
		end)
	end
	player:GetAttributeChangedSignal("VIP"):Connect(function()
		if lastState then
			World.refreshGates(lastState)
		end
	end)
	for _, dancer in CollectionService:GetTagged("Dancer") do
		trackDancer(dancer)
	end
	CollectionService:GetInstanceAddedSignal("Dancer"):Connect(trackDancer)

	local step = 0
	task.spawn(function()
		while true do
			task.wait(0.45)
			step += 1
			cycleTiles(step)
		end
	end)

	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		updateBalls(now)
		animateParties(now)
	end)
end

return World
