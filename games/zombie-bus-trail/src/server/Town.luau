--!strict
-- Fort Hope: the walled survivor camp where every trip starts and ends. Built from parts at server
-- start (finished art-pass models replace them by name).
--
-- Layout (ground top at Y = 0): spawn in the middle; the bus depot with one parking plot per
-- player along the north side (-Z); Pops' Trading Post to the west; scrap piles around the camp;
-- Rook at the east gate (+X) where the road leaves town.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

local Town = {}

Town.onTalk = function(_player: Player, _npc: string) end
Town.onScrapPile = function(_player: Player, _pile: number) end

local folder: Folder

local SAND = Color3.fromRGB(170, 150, 110)
local DARK = Color3.fromRGB(45, 45, 50)
local WOOD = Color3.fromRGB(120, 85, 55)

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function at(x: number, y: number, z: number, rotY: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(rotY or 0), 0)
end

-- Plot i: where player i's bus parks in the depot.
function Town.plotCFrame(slot: number): CFrame
	return CFrame.new(-175 + slot * 44, 0, -75)
end

function Town.spawnCFrame(): CFrame
	return CFrame.new(0, 3, 20)
end

-- Next to the player's own parked bus.
function Town.besidePlot(slot: number): CFrame
	return Town.plotCFrame(slot) * CFrame.new(0, 3, 12)
end

local function npc(name: string, title: string, position: Vector3, facing: Vector3, shirt: Color3): Model
	local feet = CFrame.lookAt(position, position + facing)
	local model = Build.figure(name, feet, folder, Color3.fromRGB(230, 180, 140), shirt, Color3.fromRGB(50, 60, 80), 1.1, false)
	local torso = model:FindFirstChild("Torso")
	if torso then
		Build.nameTag(model:FindFirstChild("Head") or torso, `{name}\n{title}`, Color3.fromRGB(255, 230, 150))
		local prompt = Build.prompt(torso, "Talk", name, 0)
		prompt.Triggered:Connect(function(player)
			Town.onTalk(player, name)
		end)
	end
	return model
end

local function buildWalls()
	-- A ring of junk walls (sandbags + car wrecks) with a gap at the east gate.
	local half = 200
	local depth = 150
	local wallH = 10
	local function wall(name: string, size: Vector3, cframe: CFrame)
		Build.part({ name = name, size = size, cframe = cframe, color = Color3.fromRGB(110, 100, 85), material = Enum.Material.Slate, parent = folder, model = "JunkWall" })
	end
	wall("WallNorth", v(half * 2, wallH, 4), at(0, wallH / 2, -depth))
	wall("WallSouth", v(half * 2, wallH, 4), at(0, wallH / 2, depth))
	wall("WallWest", v(4, wallH, depth * 2), at(-half, wallH / 2, 0))
	wall("WallEastN", v(4, wallH, depth - 20), at(half, wallH / 2, -(depth + 20) / 2))
	wall("WallEastS", v(4, wallH, depth - 20), at(half, wallH / 2, (depth + 20) / 2))
	-- Gate frame and sign.
	Build.part({ name = "GatePostN", size = v(4, 18, 4), cframe = at(half, 9, -20), color = WOOD, material = Enum.Material.Wood, parent = folder })
	Build.part({ name = "GatePostS", size = v(4, 18, 4), cframe = at(half, 9, 20), color = WOOD, material = Enum.Material.Wood, parent = folder })
	local gateSign = Build.raw({ name = "GateSign", size = v(2, 5, 44), cframe = at(half, 18, 0), color = DARK, parent = folder })
	Build.sign(gateSign, "THE ROAD", Enum.NormalId.Left, Color3.fromRGB(255, 200, 80))
	Build.sign(gateSign, "FORT HOPE", Enum.NormalId.Right, Color3.fromRGB(255, 200, 80))
	-- The road heading out of town.
	Build.raw({ name = "TownRoad", size = v(260, 0.2, 26), cframe = at(110, 0.1, 0), color = Color3.fromRGB(60, 60, 65), material = Enum.Material.Asphalt, parent = folder })
end

local function buildDepot()
	local depot = Build.raw({ name = "DepotLot", size = v(370, 0.2, 40), cframe = at(0, 0.1, -75), color = Color3.fromRGB(75, 75, 80), material = Enum.Material.Concrete, parent = folder })
	local sign = Build.raw({ name = "DepotSign", size = v(40, 6, 1), cframe = at(0, 14, -97), color = DARK, parent = folder })
	Build.sign(sign, "BUS DEPOT", Enum.NormalId.Back, Color3.fromRGB(255, 200, 60))
	Build.raw({ name = "DepotSignPost", size = v(1, 14, 1), cframe = at(0, 7, -97), color = DARK, parent = folder })
	for slot = 1, Config.MaxPlayers do
		local plot = Town.plotCFrame(slot)
		Build.raw({
			name = `PlotLines{slot}`,
			size = v(40, 0.06, 18),
			cframe = plot * CFrame.new(0, 0.24, 0),
			color = Color3.fromRGB(230, 220, 120),
			material = Enum.Material.SmoothPlastic,
			transparency = 0.6,
			canCollide = false,
			parent = folder,
		})
		local post = Build.raw({ name = `PlotPost{slot}`, size = v(1, 8, 1), cframe = plot * CFrame.new(-21, 4, 9), color = DARK, parent = folder })
		Build.light(post, Color3.fromRGB(255, 210, 140), 30, 1.5)
	end
	-- Workbench and tire stack next to Mags.
	Build.part({ name = "Workbench", size = v(8, 3.5, 3), cframe = at(-8, 1.75, -48), color = WOOD, material = Enum.Material.WoodPlanks, parent = folder })
	Build.part({ name = "TireStack", size = v(4, 5, 4), cframe = at(8, 2.5, -48), color = DARK, material = Enum.Material.SmoothPlastic, shape = Enum.PartType.Block, parent = folder })
	local _ = depot
end

local function buildShop()
	Build.group("TradingPost", at(-120, 0, 40), folder, function(m)
		local base = at(-120, 0, 40)
		local function part(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material?)
			return Build.raw({ name = name, size = size, cframe = base * CFrame.new(offset), color = color, material = material, parent = m })
		end
		part("Counter", v(16, 4, 4), v(0, 2, 0), WOOD, Enum.Material.WoodPlanks)
		part("BackShelf", v(16, 9, 2), v(0, 4.5, 8), WOOD, Enum.Material.WoodPlanks)
		part("Awning", v(20, 0.6, 12), v(0, 11, 3), Color3.fromRGB(200, 80, 60), Enum.Material.Fabric)
		for _, x in { -9, 9 } do
			part("AwningPost", v(0.8, 11, 0.8), v(x, 5.5, -2.5), WOOD, Enum.Material.Wood)
		end
		local sign = part("ShopSign", v(16, 3, 0.6), v(0, 13, -2.6), DARK)
		Build.sign(sign, "POPS' TRADING POST", Enum.NormalId.Front, Color3.fromRGB(255, 220, 120))
		Build.light(sign, Color3.fromRGB(255, 200, 120), 25, 1.5)
	end, nil)
end

local function buildCamp()
	-- Diner, watchtower and tents to make it feel lived in.
	Build.part({ name = "Diner", size = v(40, 14, 24), cframe = at(-120, 7, -10), color = Color3.fromRGB(180, 70, 70), material = Enum.Material.Brick, parent = folder })
	local dinerSign = Build.raw({ name = "DinerSign", size = v(20, 3, 0.6), cframe = at(-120, 16, 2.4), color = DARK, parent = folder })
	Build.sign(dinerSign, "LAST CHANCE DINER", Enum.NormalId.Front, Color3.fromRGB(255, 120, 160))
	Build.part({ name = "Watchtower", size = v(6, 24, 6), cframe = at(170, 12, -120), color = WOOD, material = Enum.Material.WoodPlanks, parent = folder })
	Build.part({ name = "WatchtowerTop", size = v(10, 1, 10), cframe = at(170, 24.5, -120), color = WOOD, material = Enum.Material.WoodPlanks, parent = folder })
	for i, spot in { v(60, 0, 80), v(90, 0, 100), v(30, 0, 110), v(120, 0, 70) } do
		Build.part({
			name = `Tent{i}`,
			size = v(10, 6, 8),
			cframe = CFrame.new(spot + v(0, 3, 0)) * CFrame.Angles(0, math.rad(i * 37), 0),
			color = Color3.fromHSV(0.08 + i * 0.12, 0.5, 0.7),
			material = Enum.Material.Fabric,
			model = "Tent",
			parent = folder,
		})
	end
	local fire = Build.part({ name = "Campfire", size = v(4, 1, 4), cframe = at(0, 0.5, 60), color = Color3.fromRGB(255, 120, 30), material = Enum.Material.Neon, parent = folder })
	Build.light(fire, Color3.fromRGB(255, 150, 60), 40, 3)
	local radio = Build.raw({ name = "RadioTower", size = v(2, 30, 2), cframe = at(-170, 15, 120), color = Color3.fromRGB(200, 60, 50), material = Enum.Material.Metal, parent = folder })
	Build.light(radio, Color3.fromRGB(255, 60, 60), 15, 2)
end

local function buildScrapPiles()
	local spots = {
		v(-60, 0, -20),
		v(-150, 0, 110),
		v(50, 0, -30),
		v(140, 0, 40),
		v(-40, 0, 110),
		v(100, 0, 120),
		v(-175, 0, -30),
		v(150, 0, -40),
	}
	for i, spot in spots do
		local pile = Build.part({
			name = `ScrapPile{i}`,
			size = v(6, 3, 6),
			cframe = CFrame.new(spot + v(0, 1.5, 0)) * CFrame.Angles(0, math.rad(i * 41), 0),
			color = Color3.fromRGB(140, 100, 70),
			material = Enum.Material.CorrodedMetal,
			tag = "ScrapPile",
			attributes = { Pile = i },
			model = "ScrapPile",
			parent = folder,
		})
		local anchor = if pile:IsA("BasePart") then pile else pile:FindFirstChildWhichIsA("BasePart", true)
		if anchor then
			Build.nameTag(anchor, "Scrap", Color3.fromRGB(255, 200, 120))
			local prompt = Build.prompt(anchor, "Scavenge", "Scrap pile", 0.8)
			prompt.Triggered:Connect(function(player)
				Town.onScrapPile(player, i)
			end)
		end
	end
end

function Town.build()
	folder = Instance.new("Folder")
	folder.Name = "FortHope"
	folder.Parent = Workspace

	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 17.6 -- golden hour
	Lighting.Brightness = 2.5
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 120, 110)
	Lighting.GlobalShadows = true

	Build.raw({ name = "TownGround", size = v(900, 2, 700), cframe = at(0, -1, 0), color = SAND, material = Enum.Material.Ground, parent = folder })

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "TownSpawn"
	spawn.Anchored = true
	spawn.Size = v(10, 1, 10)
	spawn.CFrame = at(0, 0.5, 20)
	spawn.Color = Color3.fromRGB(230, 180, 60)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = folder

	buildWalls()
	buildDepot()
	buildShop()
	buildCamp()
	buildScrapPiles()

	npc("Mags", "Mechanic", v(0, 0, -52), v(0, 0, 1), Color3.fromRGB(60, 110, 170))
	npc("Pops", "Trader", v(-120, 0, 34), v(0, 0, -1), Color3.fromRGB(150, 90, 50))
	npc("Rook", "Scout", v(185, 0, -10), v(-1, 0, 0), Color3.fromRGB(70, 100, 60))
end

return Town
