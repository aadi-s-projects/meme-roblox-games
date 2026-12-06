--!strict
-- Client-only visuals: scrolling the road while the bus "drives", and shot tracers.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local World = {}

local SPEED = 90 -- studs per second the scenery slides past
local getState: () -> { [string]: any }

local effects = Instance.new("Folder")
effects.Name = "ClientEffects"
effects.Parent = Workspace

function World.tracer(from: Vector3, to: Vector3, color: Color3)
	local distance = (to - from).Magnitude
	if distance < 0.1 then
		return
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.new(0.15, 0.15, distance)
	part.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -distance / 2)
	part.Parent = effects
	task.delay(0.06, function()
		part:Destroy()
	end)
end

local function scroll(dt: number)
	local state = getState()
	if state.phase ~= "Traveling" or not state.slot then
		return
	end
	local centerX = Config.Zone.Start + state.slot * Config.Zone.Spacing
	local half = Config.Zone.RoadLength / 2 - 10
	for _, part in CollectionService:GetTagged("RoadScroll") do
		if part:IsA("BasePart") and part:GetAttribute("Zone") == state.slot then
			local p = part.Position
			local x = p.X - SPEED * dt
			if x < centerX - half then
				x += half * 2
			end
			part.CFrame = part.CFrame + Vector3.new(x - p.X, 0, 0)
		end
	end
end

function World.init(stateGetter: () -> { [string]: any })
	getState = stateGetter
	RunService.RenderStepped:Connect(scroll)
end

return World
