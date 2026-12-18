--!strict
-- The road. Every player gets a private stretch of highway far from town (a "zone") where their
-- bus sits during a trip; the client scrolls the road stripes and roadside props to fake driving.
-- Scavenging stops build an abandoned place next to the road and remove it afterwards.
--
-- Tags: RoadScroll (attribute Zone) on parts the client slides backwards while driving.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

local Trail = {}

local ZONE_SPACING = Config.Zone.Spacing
local ZONE_START = Config.Zone.Start
local GROUND = Color3.fromRGB(110, 120, 75)
local ROAD = Color3.fromRGB(55, 55, 60)

local zonesFolder = Instance.new("Folder")
zonesFolder.Name = "TrailZones"
zonesFolder.Parent = Workspace

local built: { [number]: Folder } = {}

-- Ground point under the middle of the bus in a zone. The bus faces +X (down the road).
function Trail.busBase(zone: number): CFrame
	return CFrame.new(ZONE_START + zone * ZONE_SPACING, 0, 0)
end

local function rand(a: number, b: number): number
	return a + math.random() * (b - a)
end

function Trail.ensureZone(zone: number): Folder
	if built[zone] then
		return built[zone]
	end
	local origin = Trail.busBase(zone)
	local folder = Instance.new("Folder")
	folder.Name = `Zone{zone}`
	folder.Parent = zonesFolder

	Build.raw({
		name = "Ground",
		size = Vector3.new(700, 2, 700),
		cframe = origin * CFrame.new(0, -1, 0),
		color = GROUND,
		material = Enum.Material.Grass,
		parent = folder,
	})
	Build.raw({
		name = "Road",
		size = Vector3.new(700, 0.2, 26),
		cframe = origin * CFrame.new(0, 0.1, 0),
		color = ROAD,
		material = Enum.Material.Asphalt,
		parent = folder,
	})
	-- Dashed center line and roadside props: these scroll while driving.
	for i = -14, 14 do
		Build.raw({
			name = "Stripe",
			size = Vector3.new(8, 0.05, 0.6),
			cframe = origin * CFrame.new(i * 24, 0.23, 0),
			color = Color3.fromRGB(240, 200, 60),
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
			canQuery = false,
			tag = "RoadScroll",
			attributes = { Zone = zone },
			parent = folder,
		})
	end
	for i = 1, 26 do
		local side = if i % 2 == 0 then 1 else -1
		local x = rand(-330, 330)
		local z = side * rand(30, 160)
		if math.random() < 0.7 then
			-- Dead tree.
			local trunk = Build.part({
				name = `DeadTree{i}`,
				size = Vector3.new(1.4, rand(10, 18), 1.4),
				cframe = origin * CFrame.new(x, 6, z),
				color = Color3.fromRGB(80, 60, 45),
				material = Enum.Material.Wood,
				canCollide = false,
				canQuery = false,
				tag = "RoadScroll",
				attributes = { Zone = zone },
				model = "DeadTree",
				parent = folder,
			})
			if trunk:IsA("BasePart") then
				trunk.CFrame = origin * CFrame.new(x, trunk.Size.Y / 2, z) * CFrame.Angles(0, 0, math.rad(rand(-12, 12)))
			end
		else
			-- Wrecked car.
			Build.part({
				name = `WreckedCar{i}`,
				size = Vector3.new(9, 3.5, 4.5),
				cframe = origin * CFrame.new(x, 1.75, z) * CFrame.Angles(0, math.rad(rand(0, 180)), math.rad(rand(-8, 8))),
				color = Color3.fromHSV(math.random(), 0.3, 0.45),
				material = Enum.Material.CorrodedMetal,
				canCollide = false,
				canQuery = false,
				tag = "RoadScroll",
				attributes = { Zone = zone },
				model = "WreckedCar",
				parent = folder,
			})
		end
	end
	-- Mile marker sign.
	local sign = Build.raw({
		name = "RouteSign",
		size = Vector3.new(0.4, 5, 12),
		cframe = origin * CFrame.new(40, 9, -22),
		color = Color3.fromRGB(30, 110, 60),
		parent = folder,
	})
	Build.raw({
		name = "RouteSignPost",
		size = Vector3.new(0.5, 7, 0.5),
		cframe = origin * CFrame.new(40, 3.5, -22),
		color = Color3.fromRGB(120, 120, 120),
		material = Enum.Material.Metal,
		parent = folder,
	})
	local label = Build.sign(sign, "KEEP MOVING", Enum.NormalId.Left)
	if label then
		label.Name = "RouteLabel"
	end
	built[zone] = folder
	return folder
end

function Trail.setSign(zone: number, text: string)
	local folder = built[zone]
	local sign = folder and folder:FindFirstChild("RouteSign")
	local gui = sign and sign:FindFirstChildOfClass("SurfaceGui")
	local label = gui and gui:FindFirstChild("RouteLabel")
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

-- Builds a scavenging place beside the road. Returns its folder and the loot crates.
function Trail.buildPlace(zone: number, place: Config.ScavengePlace): (Folder, { BasePart })
	local origin = Trail.busBase(zone)
	local folder = Instance.new("Folder")
	folder.Name = "ScavengePlace"
	folder.Parent = built[zone] or Trail.ensureZone(zone)
	local center = origin * CFrame.new(10, 0, 48)
	local crates: { BasePart } = {}

	Build.group(place.id, center, folder, function(m)
		local function part(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material?)
			return Build.raw({
				name = name,
				size = size,
				cframe = center * CFrame.new(offset),
				color = color,
				material = material,
				parent = m,
			})
		end
		part("Lot", Vector3.new(60, 0.3, 40), Vector3.new(0, 0.15, 0), Color3.fromRGB(90, 90, 95), Enum.Material.Concrete)
		-- Back wall, two side walls (open toward the road) and a roof.
		part("BackWall", Vector3.new(36, 12, 1), Vector3.new(0, 6, 16), place.color, Enum.Material.Brick)
		part("SideWallL", Vector3.new(1, 12, 14), Vector3.new(-17.5, 6, 9), place.color, Enum.Material.Brick)
		part("SideWallR", Vector3.new(1, 12, 14), Vector3.new(17.5, 6, 9), place.color, Enum.Material.Brick)
		part("Roof", Vector3.new(37, 1, 15), Vector3.new(0, 12.5, 9.5), Color3.fromRGB(60, 60, 65), Enum.Material.Metal)
		local signPart = part("Sign", Vector3.new(20, 4, 0.6), Vector3.new(0, 15, 2.5), Color3.fromRGB(30, 30, 35))
		Build.sign(signPart, string.upper(place.name), Enum.NormalId.Front, Color3.fromRGB(255, 220, 120))
		if place.id == "GasStation" then
			for i = -1, 1, 2 do
				part("Pump", Vector3.new(2, 5, 1.5), Vector3.new(i * 8, 2.5, -10), Color3.fromRGB(220, 220, 220))
			end
			part("Canopy", Vector3.new(26, 1, 10), Vector3.new(0, 9, -10), Color3.fromRGB(200, 60, 50))
		elseif place.id == "Factory" then
			part("Smokestack", Vector3.new(4, 26, 4), Vector3.new(14, 13, 22), Color3.fromRGB(120, 70, 60), Enum.Material.Brick)
			part("ScrapHeap", Vector3.new(8, 3, 6), Vector3.new(-12, 1.5, -8), Color3.fromRGB(130, 90, 60), Enum.Material.CorrodedMetal)
		elseif place.id == "Farmhouse" then
			part("Hay", Vector3.new(4, 3, 4), Vector3.new(-14, 1.5, -10), Color3.fromRGB(220, 190, 90), Enum.Material.Fabric)
		end
	end, nil)

	for i = 1, place.crates do
		local x = rand(-14, 14)
		local z = rand(-12, 12)
		local crate = Build.raw({
			name = `LootCrate{i}`,
			size = Vector3.new(3, 2.4, 3),
			cframe = center * CFrame.new(x, 1.5, z) * CFrame.Angles(0, math.rad(rand(0, 90)), 0),
			color = Color3.fromRGB(170, 120, 60),
			material = Enum.Material.WoodPlanks,
			tag = "LootCrate",
			parent = folder,
		})
		Build.light(crate, Color3.fromRGB(255, 220, 120), 8, 1)
		table.insert(crates, crate)
	end
	return folder, crates
end

-- Random point on the ground around the bus, `radius` studs away.
function Trail.ring(zone: number, radius: number): Vector3
	local angle = math.random() * math.pi * 2
	local base = Trail.busBase(zone).Position
	return Vector3.new(base.X + math.cos(angle) * radius, 0, base.Z + math.sin(angle) * radius)
end

return Trail
