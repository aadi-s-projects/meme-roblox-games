--!strict
-- Builds the map when the server starts, so the game is playable straight from the repo.
--
-- Every object is placed by name. If the Studio art pass has saved a finished model with that
-- name in ServerStorage.Models, the finished model is used; otherwise a colored placeholder made
-- of simple parts is built. Numbered names fall back to a shared model: a model called
-- "StreetLamp" is used for StreetLamp1, StreetLamp2, ... unless a model with the exact name exists.
--
-- Huss Huss Hoops map: "Partyville" at night. A road runs along X. North of the road, five fenced
-- basketball courts (Driveway → Park → School Gym → Rooftop → Stadium), each with an invite-only
-- party yard behind it. South of the road: the shop stand, the VIP lounge and houses that are all
-- partying. Spawn is on the lonely, floodlit driveway.
--
-- Gameplay tags (CollectionService) used by the game code:
--   Court      (attribute CourtId)  court floor: dribbling here uses that court's multiplier
--   PartyFloor (attribute CourtId)  party yard floor: extra bonus once you're invited
--   VipFloor                        VIP lounge floor
--   CourtGate  (attribute CourtId)  blocks a court until it's bought (client opens it)
--   PartyDoor  (attribute CourtId)  blocks a party yard until you're invited (client opens it)
--   VipGate                         blocks the VIP lounge for non-VIPs (client opens it)
--   HoopPad                         step on it for a "swish" bonus
--   ShopPad                         step on it to open the shop
--   DanceTile, Dancer, DiscoBall    party decoration animated on the client

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local MapBuilder = {}

export type PartSpec = {
	name: string,
	size: Vector3,
	position: Vector3,
	rotation: Vector3?, -- degrees (X, Y, Z)
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?,
	canCollide: boolean?,
	tag: string?, -- CollectionService tag for gameplay code (e.g. "Court", "HoopPad")
	attributes: { [string]: any }?,
	model: string?, -- shared art-pass model name to fall back to (e.g. "DiscoBall")
}

export type WallStyle = { color: Color3, material: Enum.Material, transparency: number }

export type GroupOptions = {
	model: string?, -- shared art-pass model name to fall back to (e.g. "Hoop")
	rotation: Vector3?,
	tag: string?,
	attributes: { [string]: any }?,
}

local mapFolder: Folder
local currentParent: Instance

-- Looks for a finished model: exact name, then the name without trailing digits, then `shared`.
local function finishedModel(name: string, shared: string?): Instance?
	local models = ServerStorage:FindFirstChild("Models")
	if not models then
		return nil
	end
	local model = models:FindFirstChild(name)
		or models:FindFirstChild((string.gsub(name, "%d+$", "")))
		or (if shared then models:FindFirstChild(shared) else nil)
	if not model then
		return nil
	end
	local clone = model:Clone()
	clone.Name = name
	return clone
end

local function rotationCFrame(rotation: Vector3?): CFrame
	if not rotation then
		return CFrame.identity
	end
	return CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
end

local function decorate(instance: Instance, tag: string?, attributes: { [string]: any }?)
	if tag then
		instance:AddTag(tag)
	end
	if attributes then
		for key, value in attributes do
			instance:SetAttribute(key, value)
		end
	end
end

local function placeFinished(model: Instance, cframe: CFrame)
	if model:IsA("Model") then
		model:PivotTo(cframe)
	elseif model:IsA("BasePart") then
		model.CFrame = cframe
	end
	model.Parent = currentParent
end

-- Places a finished model if one exists, otherwise a placeholder part.
function MapBuilder.place(spec: PartSpec): Instance
	local cframe = CFrame.new(spec.position) * rotationCFrame(spec.rotation)
	local model = finishedModel(spec.name, spec.model)
	if model then
		decorate(model, spec.tag, spec.attributes)
		placeFinished(model, cframe)
		return model
	end

	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = true
	part.Shape = spec.shape or Enum.PartType.Block
	part.Size = spec.size
	part.CFrame = cframe
	part.Color = spec.color or Color3.fromRGB(163, 162, 165)
	part.Material = spec.material or Enum.Material.SmoothPlastic
	part.Transparency = spec.transparency or 0
	part.CanCollide = if spec.canCollide == nil then true else spec.canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	decorate(part, spec.tag, spec.attributes)
	part.Parent = currentParent
	return part
end

-- Places a finished model if one exists, otherwise runs `build` to make a placeholder Model out of
-- several parts (each placed with MapBuilder.place in world coordinates). `pivot` is where the
-- finished model goes, so art-pass models should be pivoted at the object's center-bottom.
function MapBuilder.group(name: string, pivot: Vector3, build: () -> (), options: GroupOptions?): Instance
	local opts: GroupOptions = options or {}
	local cframe = CFrame.new(pivot) * rotationCFrame(opts.rotation)
	local finished = finishedModel(name, opts.model)
	if finished then
		decorate(finished, opts.tag, opts.attributes)
		placeFinished(finished, cframe)
		return finished
	end
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = currentParent
	local previous = currentParent
	currentParent = model
	build()
	currentParent = previous
	model.WorldPivot = cframe
	decorate(model, opts.tag, opts.attributes)
	return model
end

-- Helpers ------------------------------------------------------------------------------------

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local NEONS = {
	rgb(255, 70, 200), -- pink
	rgb(150, 80, 255), -- purple
	rgb(40, 230, 255), -- cyan
	rgb(255, 220, 60), -- yellow
	rgb(80, 255, 140), -- green
}

local function light(instance: Instance, color: Color3, range: number, brightness: number?)
	if instance:IsA("BasePart") then
		local pointLight = Instance.new("PointLight")
		pointLight.Color = color
		pointLight.Range = range
		pointLight.Brightness = brightness or 2
		pointLight.Shadows = false
		pointLight.Parent = instance
	end
end

local function spotlight(instance: Instance, color: Color3, range: number, brightness: number)
	if instance:IsA("BasePart") then
		local spot = Instance.new("SpotLight")
		spot.Color = color
		spot.Range = range
		spot.Brightness = brightness
		spot.Angle = 100
		spot.Face = Enum.NormalId.Bottom
		spot.Shadows = true
		spot.Parent = instance
	end
end

-- Puts readable text on one face of a placeholder part.
local function sign(instance: Instance, text: string, face: Enum.NormalId, textColor: Color3?)
	if not instance:IsA("BasePart") then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = instance
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = textColor or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
end

local function formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

-- A wall along X from x1 to x2 at depth z, standing on y0.
local function wallX(name: string, x1: number, x2: number, z: number, y0: number, height: number, style: WallStyle)
	if x2 - x1 < 0.5 then
		return
	end
	MapBuilder.place({
		name = name,
		size = v(x2 - x1, height, 1),
		position = v((x1 + x2) / 2, y0 + height / 2, z),
		color = style.color,
		material = style.material,
		transparency = style.transparency,
	})
end

-- A wall along Z from z1 to z2 at x, standing on y0.
local function wallZ(name: string, z1: number, z2: number, x: number, y0: number, height: number, style: WallStyle)
	MapBuilder.place({
		name = name,
		size = v(1, height, z2 - z1),
		position = v(x, y0 + height / 2, (z1 + z2) / 2),
		color = style.color,
		material = style.material,
		transparency = style.transparency,
	})
end


-- Lighting -----------------------------------------------------------------------------------

-- Night-time party town: dark purple sky, warm street lamps, neon party glow. Kept bright enough
-- to play comfortably on phones.
local function setupLighting()
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 20.3
	Lighting.Brightness = 1.6
	Lighting.Ambient = rgb(80, 70, 115)
	Lighting.OutdoorAmbient = rgb(125, 110, 170)
	Lighting.ColorShift_Top = rgb(255, 170, 220)
	Lighting.EnvironmentDiffuseScale = 0.4
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true

	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.28
		atmosphere.Color = rgb(150, 110, 200)
		atmosphere.Decay = rgb(70, 40, 110)
		atmosphere.Glare = 0.2
		atmosphere.Haze = 1.2
		atmosphere.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("BloomEffect") then
		local bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.6
		bloom.Size = 30
		bloom.Threshold = 1.6
		bloom.Parent = Lighting
	end
end

-- Props --------------------------------------------------------------------------------------

-- A hoop at (x, floorY, z). dir = +1 faces +X (hoop on the left end), -1 faces -X.
local function buildHoop(name: string, x: number, floorY: number, z: number, dir: number)
	MapBuilder.group(name, v(x, floorY, z), function()
		MapBuilder.place({
			name = "Pole",
			size = v(1, 12, 1),
			position = v(x - dir * 0.5, floorY + 6, z),
			color = rgb(60, 60, 70),
			material = Enum.Material.Metal,
		})
		MapBuilder.place({
			name = "Arm",
			size = v(2, 0.6, 0.6),
			position = v(x + dir * 0.5, floorY + 11.5, z),
			color = rgb(60, 60, 70),
			material = Enum.Material.Metal,
		})
		MapBuilder.place({
			name = "Backboard",
			size = v(0.3, 4, 7),
			position = v(x + dir * 1.6, floorY + 11.5, z),
			color = rgb(245, 245, 255),
			material = Enum.Material.Glass,
			transparency = 0.2,
		})
		MapBuilder.place({
			name = "Rim",
			size = v(0.25, 3, 3),
			position = v(x + dir * 3.3, floorY + 10, z),
			rotation = v(0, 0, 90),
			shape = Enum.PartType.Cylinder,
			color = rgb(255, 110, 30),
			material = Enum.Material.Neon,
			canCollide = false,
		})
		MapBuilder.place({
			name = "Net",
			size = v(2, 2.6, 2.6),
			position = v(x + dir * 3.3, floorY + 8.9, z),
			rotation = v(0, 0, 90),
			shape = Enum.PartType.Cylinder,
			color = rgb(255, 255, 255),
			material = Enum.Material.Fabric,
			transparency = 0.45,
			canCollide = false,
		})
	end, { model = "Hoop", rotation = v(0, if dir > 0 then 0 else 180, 0) })
	MapBuilder.place({
		name = `{name}Pad`,
		size = v(6, 0.3, 6),
		position = v(x + dir * 6, floorY + 0.2, z),
		color = rgb(255, 140, 40),
		material = Enum.Material.Neon,
		transparency = 0.35,
		canCollide = false,
		tag = "HoopPad",
	})
end

local function buildStreetLamp(name: string, x: number, z: number)
	MapBuilder.group(name, v(x, 0.4, z), function()
		MapBuilder.place({
			name = "Post",
			size = v(0.8, 14, 0.8),
			position = v(x, 7.4, z),
			color = rgb(40, 40, 50),
			material = Enum.Material.Metal,
		})
		local bulb = MapBuilder.place({
			name = "Bulb",
			size = v(2.4, 1.4, 2.4),
			position = v(x, 14.8, z),
			color = rgb(255, 200, 120),
			material = Enum.Material.Neon,
		})
		light(bulb, rgb(255, 190, 120), 28, 1.6)
	end)
end

local function buildTree(name: string, x: number, z: number, scale: number)
	MapBuilder.group(name, v(x, 0, z), function()
		MapBuilder.place({
			name = "Trunk",
			size = v(8 * scale, 2 * scale, 2 * scale),
			position = v(x, 4 * scale, z),
			rotation = v(0, 0, 90),
			shape = Enum.PartType.Cylinder,
			color = rgb(100, 70, 50),
			material = Enum.Material.Wood,
		})
		MapBuilder.place({
			name = "Leaves",
			size = v(10 * scale, 10 * scale, 10 * scale),
			position = v(x, 10 * scale, z),
			shape = Enum.PartType.Ball,
			color = rgb(40, 110, 70),
			material = Enum.Material.Grass,
		})
	end)
end

local function buildCar(name: string, x: number, z: number, color: Color3)
	MapBuilder.group(name, v(x, 0, z), function()
		MapBuilder.place({ name = "Body", size = v(14, 3, 6.5), position = v(x, 2.2, z), color = color })
		MapBuilder.place({
			name = "Cabin",
			size = v(7, 2.6, 6),
			position = v(x - 0.5, 5, z),
			color = rgb(170, 220, 255),
			material = Enum.Material.Glass,
			transparency = 0.3,
		})
		for i, wx in { x - 4.5, x + 4.5 } do
			MapBuilder.place({
				name = `Wheels{i}`,
				size = v(7, 2.6, 2.6),
				position = v(wx, 1.3, z),
				rotation = v(0, 90, 0),
				shape = Enum.PartType.Cylinder,
				color = rgb(25, 25, 30),
			})
		end
	end, { rotation = v(0, 0, 0) })
end

-- A blocky party guest that bobs to the music (client animates "Dancer").
local function buildDancer(name: string, x: number, y: number, z: number, color: Color3)
	MapBuilder.group(name, v(x, y, z), function()
		MapBuilder.place({ name = "Legs", size = v(2, 2, 1), position = v(x, y + 1, z), color = rgb(40, 40, 70) })
		MapBuilder.place({ name = "Torso", size = v(2, 2, 1), position = v(x, y + 3, z), color = color })
		MapBuilder.place({
			name = "Head",
			size = v(1.6, 1.6, 1.6),
			position = v(x, y + 4.9, z),
			shape = Enum.PartType.Ball,
			color = rgb(255, 210, 170),
		})
	end, { tag = "Dancer", model = "Dancer" })
end

local function buildPartyHouse(name: string, x: number, z: number, glow: Color3)
	MapBuilder.group(name, v(x, 0, z), function()
		MapBuilder.place({
			name = "Walls",
			size = v(30, 16, 22),
			position = v(x, 8, z),
			color = rgb(90, 80, 120),
			material = Enum.Material.Brick,
		})
		MapBuilder.place({
			name = "Roof",
			size = v(33, 3, 25),
			position = v(x, 17.5, z),
			color = rgb(55, 45, 75),
			material = Enum.Material.Slate,
		})
		MapBuilder.place({
			name = "Door",
			size = v(5, 8, 0.4),
			position = v(x, 4, z + 11.1),
			color = rgb(120, 70, 40),
			material = Enum.Material.Wood,
		})
		for i, wx in { x - 9, x + 9 } do
			for j, wy in { 5, 12 } do
				local window = MapBuilder.place({
					name = `Window{i}{j}`,
					size = v(5, 4, 0.4),
					position = v(wx, wy, z + 11.1),
					color = NEONS[(i + j) % #NEONS + 1],
					material = Enum.Material.Neon,
				})
				if i == 1 and j == 1 then
					light(window, glow, 22, 2.5)
				end
			end
		end
		MapBuilder.place({
			name = "Lawn",
			size = v(30, 0.4, 14),
			position = v(x, 0.2, z + 18),
			color = rgb(50, 100, 60),
			material = Enum.Material.Grass,
		})
	end)
end

-- Courts and party yards ---------------------------------------------------------------------

type CourtLayout = {
	id: string,
	cx: number,
	cz: number,
	w: number, -- size along X
	d: number, -- size along Z
	floorY: number, -- top of the floor
	floorColor: Color3,
	floorMaterial: Enum.Material,
	paintColor: Color3,
	wall: WallStyle,
	wallHeight: number,
	hoops: number, -- 1 = left end only, 2 = both ends
	gate: boolean, -- false for the free driveway (open to the street)
	yardDepth: number,
	yardColor: Color3,
	partyGlow: Color3,
}

local function courtConfig(id: string): Config.Court
	for _, court in Config.Courts do
		if court.id == id then
			return court
		end
	end
	error(`No court {id} in Config.Courts`)
end

local function buildPartyYard(layout: CourtLayout)
	local id, cx, w, fy = layout.id, layout.cx, layout.w, layout.floorY
	local zStart = layout.cz + layout.d / 2
	local yd = layout.yardDepth
	local zc = zStart + yd / 2
	local court = courtConfig(id)

	MapBuilder.place({
		name = `{id}PartyFloor`,
		size = v(w, 1, yd),
		position = v(cx, fy - 0.5, zc),
		color = layout.yardColor,
		material = Enum.Material.SmoothPlastic,
		tag = "PartyFloor",
		attributes = { CourtId = id },
	})

	-- Dance floor tiles (client cycles their colors).
	local cols, rows, tile = 5, 3, 5
	for i = 1, cols do
		for j = 1, rows do
			MapBuilder.place({
				name = `{id}DanceTile{i}_{j}`,
				size = v(tile - 0.2, 0.2, tile - 0.2),
				position = v(cx + (i - (cols + 1) / 2) * tile, fy + 0.1, zc + (j - (rows + 1) / 2) * tile),
				color = NEONS[(i + j) % #NEONS + 1],
				material = Enum.Material.Neon,
				transparency = 0.15,
				tag = "DanceTile",
			})
		end
	end

	-- Yard walls (front wall with the invite-only door is the court's back wall).
	local h = layout.wallHeight
	wallZ(`{id}YardWallL`, zStart, zStart + yd, cx - w / 2, fy, h, layout.wall)
	wallZ(`{id}YardWallR`, zStart, zStart + yd, cx + w / 2, fy, h, layout.wall)
	wallX(`{id}YardWallBack`, cx - w / 2, cx + w / 2, zStart + yd, fy, h, layout.wall)

	-- String lights along the yard walls.
	for i, side in { -1, 1 } do
		MapBuilder.place({
			name = `{id}StringLights{i}`,
			size = v(0.4, 0.4, yd),
			position = v(cx + side * (w / 2 - 0.8), fy + h - 0.5, zc),
			color = layout.partyGlow,
			material = Enum.Material.Neon,
			canCollide = false,
		})
	end

	-- Centerpiece: a grill for the BBQ, a stage for the stadium, a DJ booth everywhere else.
	local backZ = zStart + yd - 4
	if id == "Driveway" then
		MapBuilder.group(`{id}Grill`, v(cx - 10, fy, backZ), function()
			MapBuilder.place({ name = "Body", size = v(5, 3, 3), position = v(cx - 10, fy + 3.5, backZ), color = rgb(30, 30, 35), material = Enum.Material.Metal })
			MapBuilder.place({ name = "Legs", size = v(4, 2, 2), position = v(cx - 10, fy + 1, backZ), color = rgb(60, 60, 60), material = Enum.Material.Metal })
			local coals = MapBuilder.place({ name = "Coals", size = v(4.4, 0.3, 2.4), position = v(cx - 10, fy + 5.1, backZ), color = rgb(255, 100, 30), material = Enum.Material.Neon })
			light(coals, rgb(255, 120, 40), 14, 2)
		end)
	elseif id == "Stadium" then
		MapBuilder.group(`{id}Stage`, v(cx, fy, backZ - 2), function()
			MapBuilder.place({ name = "Platform", size = v(30, 3, 10), position = v(cx, fy + 1.5, backZ - 2), color = rgb(40, 30, 60), material = Enum.Material.DiamondPlate })
			MapBuilder.place({ name = "Screen", size = v(26, 10, 0.6), position = v(cx, fy + 9, backZ + 2.5), color = layout.partyGlow, material = Enum.Material.Neon, canCollide = false })
		end)
	else
		MapBuilder.group(`{id}DJBooth`, v(cx, fy, backZ), function()
			MapBuilder.place({ name = "Desk", size = v(10, 3.5, 3), position = v(cx, fy + 1.75, backZ), color = rgb(30, 25, 45) })
			MapBuilder.place({ name = "Glow", size = v(10, 0.6, 0.2), position = v(cx, fy + 2.5, backZ - 1.6), color = layout.partyGlow, material = Enum.Material.Neon, canCollide = false })
			for i, dx in { -2.5, 2.5 } do
				MapBuilder.place({
					name = `Deck{i}`,
					size = v(0.3, 2.2, 2.2),
					position = v(cx + dx, fy + 3.65, backZ),
					rotation = v(0, 0, 90),
					shape = Enum.PartType.Cylinder,
					color = rgb(20, 20, 20),
				})
			end
		end, { model = "DJBooth" })
	end

	for i, side in { -1, 1 } do
		MapBuilder.group(`{id}Speaker{i}`, v(cx + side * (w / 2 - 4), fy, backZ), function()
			MapBuilder.place({ name = "Box", size = v(4, 7, 3), position = v(cx + side * (w / 2 - 4), fy + 3.5, backZ), color = rgb(20, 20, 25) })
			MapBuilder.place({
				name = "Cone",
				size = v(0.3, 3, 3),
				position = v(cx + side * (w / 2 - 4), fy + 4.5, backZ - 1.6),
				rotation = v(0, 90, 0),
				shape = Enum.PartType.Cylinder,
				color = layout.partyGlow,
				material = Enum.Material.Neon,
			})
		end, { model = "Speaker" })
	end

	local disco = MapBuilder.place({
		name = `{id}DiscoBall`,
		size = v(3, 3, 3),
		position = v(cx, fy + h + 2, zc),
		shape = Enum.PartType.Ball,
		color = rgb(230, 230, 255),
		material = Enum.Material.Foil,
		canCollide = false,
		tag = "DiscoBall",
		model = "DiscoBall",
	})
	light(disco, layout.partyGlow, 36, 3)

	MapBuilder.group(`{id}SnackTable`, v(cx + w / 2 - 6, fy, zc - 2), function()
		MapBuilder.place({ name = "Table", size = v(4, 3, 8), position = v(cx + w / 2 - 6, fy + 1.5, zc - 2), color = rgb(240, 240, 240) })
		MapBuilder.place({ name = "PizzaBox", size = v(3, 0.4, 3), position = v(cx + w / 2 - 6, fy + 3.2, zc - 4), color = rgb(210, 160, 100) })
		MapBuilder.place({ name = "Cups", size = v(2, 1.2, 2), position = v(cx + w / 2 - 6, fy + 3.6, zc), color = rgb(230, 50, 60) })
	end, { model = "SnackTable" })

	for i = 1, 3 do
		MapBuilder.place({
			name = `{id}Balloon{i}`,
			size = v(2.2, 2.6, 2.2),
			position = v(cx - w / 2 + 3, fy + h + 1 + i * 1.2, zStart + 3 + i * 2),
			shape = Enum.PartType.Ball,
			color = NEONS[i],
			material = Enum.Material.SmoothPlastic,
			canCollide = false,
		})
	end

	local guests = if id == "Stadium" then 6 else 4
	for i = 1, guests do
		local gx = cx + ((i - 0.5) / guests - 0.5) * (cols * tile - 4)
		local gz = zc + (if i % 2 == 0 then 3 else -3)
		buildDancer(`{id}Dancer{i}`, gx, fy + 0.2, gz, NEONS[(i % #NEONS) + 1])
	end

	-- Invite-only sign above the door, facing the court.
	local signPart = MapBuilder.place({
		name = `{id}PartySign`,
		size = v(18, 3.5, 0.5),
		position = v(cx, fy + h + 2, zStart - 0.6),
		color = rgb(30, 20, 50),
		canCollide = false,
	})
	sign(signPart, `{court.party}: INVITE ONLY`, Enum.NormalId.Front, layout.partyGlow)
end

local function buildCourt(layout: CourtLayout)
	local id, cx, cz, w, d, fy = layout.id, layout.cx, layout.cz, layout.w, layout.d, layout.floorY
	local court = courtConfig(id)
	local h = layout.wallHeight
	local front, back = cz - d / 2, cz + d / 2

	MapBuilder.place({
		name = `{id}CourtFloor`,
		size = v(w, 1, d),
		position = v(cx, fy - 0.5, cz),
		color = layout.floorColor,
		material = layout.floorMaterial,
		tag = "Court",
		attributes = { CourtId = id },
	})

	-- Court markings.
	local lineColor = rgb(250, 250, 250)
	MapBuilder.place({
		name = `{id}CenterLine`,
		size = v(0.5, 0.05, d - 4),
		position = v(cx, fy + 0.03, cz),
		color = lineColor,
		canCollide = false,
	})
	MapBuilder.place({
		name = `{id}CenterCircle`,
		size = v(0.06, 12, 12),
		position = v(cx, fy + 0.04, cz),
		rotation = v(0, 0, 90),
		shape = Enum.PartType.Cylinder,
		color = layout.paintColor,
		canCollide = false,
	})
	for i, side in { -1, 1 } do
		if layout.hoops == 2 or side == -1 then
			MapBuilder.place({
				name = `{id}Paint{i}`,
				size = v(14, 0.05, 12),
				position = v(cx + side * (w / 2 - 7), fy + 0.03, cz),
				color = layout.paintColor,
				canCollide = false,
			})
			local hoopX = cx + side * (w / 2 - 1.5)
			buildHoop(`{id}Hoop{i}`, hoopX, fy, cz, -side)
		end
	end

	-- Fence: side walls, back wall with the party door, front wall with the gate.
	wallZ(`{id}WallL`, front, back, cx - w / 2, fy, h, layout.wall)
	wallZ(`{id}WallR`, front, back, cx + w / 2, fy, h, layout.wall)
	local doorW = 10
	wallX(`{id}WallBackL`, cx - w / 2, cx - doorW / 2, back, fy, h, layout.wall)
	wallX(`{id}WallBackR`, cx + doorW / 2, cx + w / 2, back, fy, h, layout.wall)
	MapBuilder.place({
		name = `{id}PartyDoor`,
		size = v(doorW, h, 1),
		position = v(cx, fy + h / 2, back),
		color = rgb(255, 60, 120),
		material = Enum.Material.ForceField,
		transparency = 0.2,
		tag = "PartyDoor",
		attributes = { CourtId = id },
	})

	if layout.gate then
		local gateW = 14
		wallX(`{id}WallFrontL`, cx - w / 2, cx - gateW / 2, front, fy, h, layout.wall)
		wallX(`{id}WallFrontR`, cx + gateW / 2, cx + w / 2, front, fy, h, layout.wall)
		MapBuilder.place({
			name = `{id}Gate`,
			size = v(gateW, h, 1),
			position = v(cx, fy + h / 2, front),
			color = rgb(255, 200, 40),
			material = Enum.Material.ForceField,
			transparency = 0.2,
			tag = "CourtGate",
			attributes = { CourtId = id },
		})
		local gateSign = MapBuilder.place({
			name = `{id}GateSign`,
			size = v(22, 4, 0.5),
			position = v(cx, fy + h + 2.5, front - 0.6),
			color = rgb(25, 20, 45),
			canCollide = false,
		})
		sign(
			gateSign,
			`{court.name}: {formatNumber(court.price)} Huss (x{court.multiplier})`,
			Enum.NormalId.Front,
			rgb(255, 220, 80)
		)
	end

	buildPartyYard(layout)
end

-- Layout --------------------------------------------------------------------------------------

local ROAD_Z = -20 -- road runs along X from z = -32 to z = -8

local function buildTown()
	-- Ground, road and sidewalks.
	MapBuilder.place({
		name = "TownGround",
		size = v(720, 2, 300),
		position = v(240, -1, 20),
		color = rgb(45, 85, 60),
		material = Enum.Material.Grass,
	})
	MapBuilder.place({
		name = "MainStreet",
		size = v(720, 0.2, 24),
		position = v(240, 0.1, ROAD_Z),
		color = rgb(45, 45, 55),
		material = Enum.Material.Asphalt,
	})
	for i = 0, 34 do
		MapBuilder.place({
			name = `RoadStripe{i + 1}`,
			size = v(8, 0.05, 0.6),
			position = v(-100 + i * 20, 0.22, ROAD_Z),
			color = rgb(255, 210, 60),
			canCollide = false,
		})
	end
	for i, z in { -5, -35 } do
		MapBuilder.place({
			name = `Sidewalk{i}`,
			size = v(720, 0.6, 6),
			position = v(240, 0.3, z),
			color = rgb(150, 145, 160),
			material = Enum.Material.Concrete,
		})
	end

	-- Invisible walls around the town so nobody falls off the edge.
	local edge: WallStyle = { color = rgb(0, 0, 0), material = Enum.Material.SmoothPlastic, transparency = 1 }
	wallX("BoundaryNorth", -120, 600, 170, 0, 60, edge)
	wallX("BoundarySouth", -120, 600, -130, 0, 60, edge)
	wallZ("BoundaryWest", -130, 170, -120, 0, 60, edge)
	wallZ("BoundaryEast", -130, 170, 600, 0, 60, edge)

	-- Welcome sign: the whole joke in one line.
	local townSign = MapBuilder.place({
		name = "TownSign",
		size = v(24, 7, 1),
		position = v(-60, 6, -44),
		color = rgb(30, 20, 50),
	})
	sign(townSign, "WELCOME TO PARTYVILLE\nwhere everybody goes out partying (except you)", Enum.NormalId.Back, rgb(255, 120, 220))

	-- Home: the one quiet house, next to the lonely driveway.
	MapBuilder.group("HomeHouse", v(-44, 0, 26), function()
		MapBuilder.place({ name = "Walls", size = v(36, 16, 30), position = v(-44, 8, 26), color = rgb(150, 140, 120), material = Enum.Material.Brick })
		MapBuilder.place({ name = "Roof", size = v(39, 3, 33), position = v(-44, 17.5, 26), color = rgb(80, 60, 55), material = Enum.Material.Slate })
		MapBuilder.place({ name = "GarageDoor", size = v(0.4, 9, 14), position = v(-25.9, 4.5, 24), color = rgb(220, 220, 215), material = Enum.Material.CorrugatedMetal })
		local window = MapBuilder.place({ name = "BedroomWindow", size = v(5, 4, 0.4), position = v(-50, 12, 10.9), color = rgb(120, 140, 200), material = Enum.Material.Neon })
		light(window, rgb(120, 140, 220), 10, 0.6) -- the only dim window in town
	end)
	MapBuilder.group("Mailbox", v(-22, 0.6, 2), function()
		MapBuilder.place({ name = "Post", size = v(0.5, 4, 0.5), position = v(-22, 2.6, 2), color = rgb(80, 60, 40), material = Enum.Material.Wood })
		MapBuilder.place({ name = "Box", size = v(1.6, 1.4, 2.4), position = v(-22, 5.2, 2), color = rgb(40, 80, 160) })
	end)

	-- Shop stand across the street from spawn.
	MapBuilder.group("ShopStand", v(0, 0.6, -54), function()
		MapBuilder.place({ name = "Counter", size = v(20, 4, 4), position = v(0, 2.6, -52), color = rgb(240, 120, 40), material = Enum.Material.Wood })
		MapBuilder.place({ name = "Back", size = v(20, 12, 1), position = v(0, 6.6, -58), color = rgb(60, 40, 90) })
		for i = 1, 5 do
			MapBuilder.place({
				name = `Awning{i}`,
				size = v(4, 0.6, 8),
				position = v(-10 + (i - 0.5) * 4, 12.6, -54),
				color = if i % 2 == 0 then rgb(255, 255, 255) else rgb(255, 70, 120),
				canCollide = false,
			})
		end
		for i = 1, 4 do
			MapBuilder.place({
				name = `DisplayBall{i}`,
				size = v(1.6, 1.6, 1.6),
				position = v(-6 + (i - 1) * 4, 5.4, -52),
				shape = Enum.PartType.Ball,
				color = Config.Balls[i + 1].color,
				material = Enum.Material.Neon,
			})
		end
	end)
	local shopSign = MapBuilder.place({
		name = "ShopSign",
		size = v(18, 3.5, 0.5),
		position = v(0, 15, -54),
		color = rgb(30, 20, 50),
		canCollide = false,
	})
	sign(shopSign, "BALLS & SNEAKERS", Enum.NormalId.Back, rgb(255, 220, 80))
	MapBuilder.place({
		name = "ShopPad",
		size = v(12, 0.4, 6),
		position = v(0, 0.8, -46),
		color = rgb(255, 200, 40),
		material = Enum.Material.Neon,
		transparency = 0.25,
		canCollide = false,
		tag = "ShopPad",
	})

	-- VIP Party Lounge (VIP pass): gold floor, couches, rope gate facing the street.
	local vx, vz = 70, -62
	MapBuilder.place({
		name = "VipFloor",
		size = v(34, 1, 26),
		position = v(vx, 0.1, vz),
		color = rgb(255, 200, 60),
		material = Enum.Material.Marble,
		tag = "VipFloor",
	})
	local gold: WallStyle = { color = rgb(200, 150, 40), material = Enum.Material.Metal, transparency = 0 }
	local vFront, vBack = vz + 13, vz - 13
	wallZ("VipWallL", vBack, vFront, vx - 17, 0.6, 12, gold)
	wallZ("VipWallR", vBack, vFront, vx + 17, 0.6, 12, gold)
	wallX("VipWallBack", vx - 17, vx + 17, vBack, 0.6, 12, gold)
	wallX("VipWallFrontL", vx - 17, vx - 6, vFront, 0.6, 12, gold)
	wallX("VipWallFrontR", vx + 6, vx + 17, vFront, 0.6, 12, gold)
	MapBuilder.place({
		name = "VipGate",
		size = v(12, 12, 1),
		position = v(vx, 6.6, vFront),
		color = rgb(255, 215, 80),
		material = Enum.Material.ForceField,
		transparency = 0.2,
		tag = "VipGate",
	})
	local vipSign = MapBuilder.place({
		name = "VipSign",
		size = v(16, 3.5, 0.5),
		position = v(vx, 14.5, vFront + 0.6),
		color = rgb(30, 20, 50),
		canCollide = false,
	})
	sign(vipSign, "VIP PARTY LOUNGE", Enum.NormalId.Back, rgb(255, 215, 80))
	for i, cx in { vx - 10, vx + 10 } do
		MapBuilder.group(`VipCouch{i}`, v(cx, 0.6, vBack + 4), function()
			MapBuilder.place({ name = "Seat", size = v(10, 2, 4), position = v(cx, 1.6, vBack + 4), color = rgb(150, 40, 120), material = Enum.Material.Fabric })
			MapBuilder.place({ name = "Back", size = v(10, 3, 1), position = v(cx, 3.6, vBack + 2.5), color = rgb(150, 40, 120), material = Enum.Material.Fabric })
		end)
	end
	buildHoop("VipHoop", vx - 15.5, 0.6, vz, 1)
	local vipDisco = MapBuilder.place({
		name = "VipDiscoBall",
		size = v(3, 3, 3),
		position = v(vx, 13, vz),
		shape = Enum.PartType.Ball,
		color = rgb(255, 230, 150),
		material = Enum.Material.Foil,
		canCollide = false,
		tag = "DiscoBall",
	})
	light(vipDisco, rgb(255, 200, 80), 30, 2.5)

	-- Houses across the street, every one of them partying.
	for i = 1, 6 do
		buildPartyHouse(`PartyHouse{i}`, 140 + (i - 1) * 80, -78, NEONS[(i % #NEONS) + 1])
	end

	-- Street lamps on both sidewalks.
	local lamp = 0
	for i = 0, 10 do
		local northX = -60 + i * 60
		if math.abs(northX - 360) > 10 then -- keep the rooftop ramp entrance clear
			lamp += 1
			buildStreetLamp(`StreetLamp{lamp}`, northX, -4)
		end
		lamp += 1
		buildStreetLamp(`StreetLamp{lamp}`, -30 + i * 60, -36)
	end

	-- Trees behind the party yards and along the south edge.
	local trees = {
		{ -80, 60 }, { -80, 120 }, { 40, 120 }, { 70, 135 }, { 170, 130 }, { 290, 140 },
		{ 420, 150 }, { 560, 120 }, { 570, 40 }, { -90, -90 }, { 20, -100 }, { 120, -110 },
		{ 250, -112 }, { 400, -110 }, { 540, -105 }, { 160, 8 },
	}
	for i, t in trees do
		buildTree(`Tree{i}`, t[1], t[2], 0.8 + (i % 3) * 0.2)
	end

	-- Parked cars (their owners are at the party).
	local carColors = { rgb(220, 60, 60), rgb(60, 120, 220), rgb(250, 250, 250), rgb(255, 190, 40), rgb(80, 200, 120) }
	for i, x in { 40, 175, 300, 420, 545 } do
		buildCar(`Car{i}`, x, -28, carColors[i])
	end
end

local function buildCourts()
	local chainLink: WallStyle = { color = rgb(170, 170, 185), material = Enum.Material.DiamondPlate, transparency = 0.55 }
	local hedge: WallStyle = { color = rgb(40, 100, 55), material = Enum.Material.Grass, transparency = 0 }
	local brick: WallStyle = { color = rgb(150, 70, 60), material = Enum.Material.Brick, transparency = 0 }
	local glass: WallStyle = { color = rgb(120, 220, 255), material = Enum.Material.Glass, transparency = 0.5 }
	local stadiumWall: WallStyle = { color = rgb(40, 60, 140), material = Enum.Material.Metal, transparency = 0 }

	-- Driveway: free, open to the street, one hoop, a hedge around it and the BBQ behind.
	buildCourt({
		id = "Driveway", cx = 0, cz = 24, w = 40, d = 40, floorY = 0.4,
		floorColor = rgb(130, 128, 135), floorMaterial = Enum.Material.Concrete, paintColor = rgb(105, 103, 110),
		wall = hedge, wallHeight = 8, hoops = 1, gate = false,
		yardDepth = 30, yardColor = rgb(60, 110, 60), partyGlow = rgb(255, 150, 60),
	})
	-- The lonely floodlight over the driveway hoop.
	local flood = MapBuilder.place({
		name = "DrivewayFloodlight",
		size = v(3, 1, 3),
		position = v(-12, 22, 24),
		color = rgb(255, 240, 200),
		material = Enum.Material.Neon,
		canCollide = false,
	})
	spotlight(flood, rgb(255, 235, 200), 40, 3)
	MapBuilder.place({ name = "DrivewayFloodPole", size = v(0.8, 22, 0.8), position = v(-22.5, 11.4, 24), color = rgb(40, 40, 50), material = Enum.Material.Metal })
	MapBuilder.place({ name = "DrivewayFloodArm", size = v(11, 0.6, 0.6), position = v(-17, 22, 24), color = rgb(40, 40, 50), material = Enum.Material.Metal })

	buildCourt({
		id = "Park", cx = 115, cz = 30, w = 52, d = 46, floorY = 0.4,
		floorColor = rgb(50, 120, 90), floorMaterial = Enum.Material.Asphalt, paintColor = rgb(200, 90, 60),
		wall = chainLink, wallHeight = 14, hoops = 2, gate = true,
		yardDepth = 30, yardColor = rgb(35, 60, 45), partyGlow = rgb(80, 255, 140),
	})
	for i, bx in { 100, 130 } do
		MapBuilder.group(`ParkBench{i}`, v(bx, 0.4, 3), function()
			MapBuilder.place({ name = "Seat", size = v(8, 0.6, 2.4), position = v(bx, 2.2, 3), color = rgb(140, 90, 50), material = Enum.Material.Wood })
			MapBuilder.place({ name = "Legs", size = v(7, 1.6, 1.6), position = v(bx, 1.2, 3), color = rgb(50, 50, 55), material = Enum.Material.Metal })
		end)
	end

	buildCourt({
		id = "Gym", cx = 235, cz = 34, w = 62, d = 52, floorY = 0.4,
		floorColor = rgb(215, 170, 110), floorMaterial = Enum.Material.WoodPlanks, paintColor = rgb(60, 90, 200),
		wall = brick, wallHeight = 18, hoops = 2, gate = true,
		yardDepth = 30, yardColor = rgb(40, 35, 70), partyGlow = rgb(150, 80, 255),
	})
	local banner = MapBuilder.place({
		name = "GymBanner",
		size = v(24, 5, 0.4),
		position = v(235, 14, 34 + 26 - 1),
		color = rgb(60, 90, 200),
		canCollide = false,
	})
	sign(banner, "GO GOATS!", Enum.NormalId.Front, rgb(255, 230, 80))

	-- Rooftop: on top of a building, reached by a ramp from the sidewalk.
	local rx, rd, ryd, rTop = 360, 48, 30, 30
	local rFront = 56
	local rcz = rFront + rd / 2
	MapBuilder.place({
		name = "RooftopBuilding",
		size = v(56, rTop, rd + ryd),
		position = v(rx, rTop / 2, rFront + (rd + ryd) / 2),
		color = rgb(70, 75, 95),
		material = Enum.Material.Concrete,
	})
	for i = 1, 4 do
		for j, wx in { rx - 18, rx - 6, rx + 6, rx + 18 } do
			MapBuilder.place({
				name = `RooftopWindow{i}_{j}`,
				size = v(6, 3, 0.4),
				position = v(wx, 5 + (i - 1) * 6.5, rFront - 0.2),
				color = NEONS[(i + j) % #NEONS + 1],
				material = Enum.Material.Neon,
				canCollide = false,
			})
		end
	end
	local run = rFront - (-2) -- ramp from the north sidewalk up to the roof edge
	local rampLength = math.sqrt(run * run + rTop * rTop)
	local rampAngle = math.deg(math.atan2(rTop, run))
	MapBuilder.place({
		name = "RooftopRamp",
		size = v(14, 1, rampLength),
		position = v(rx, rTop / 2, (rFront - 2) / 2),
		rotation = v(-rampAngle, 0, 0),
		color = rgb(90, 90, 105),
		material = Enum.Material.DiamondPlate,
	})
	for i, side in { -1, 1 } do
		MapBuilder.place({
			name = `RooftopRampRail{i}`,
			size = v(0.6, 3, rampLength),
			position = v(rx + side * 7.3, rTop / 2 + 1.8, (rFront - 2) / 2),
			rotation = v(-rampAngle, 0, 0),
			color = rgb(255, 220, 60),
			material = Enum.Material.Metal,
		})
	end
	buildCourt({
		id = "Rooftop", cx = rx, cz = rcz, w = 52, d = rd, floorY = rTop + 0.4,
		floorColor = rgb(40, 110, 130), floorMaterial = Enum.Material.SmoothPlastic, paintColor = rgb(255, 90, 160),
		wall = glass, wallHeight = 12, hoops = 2, gate = true,
		yardDepth = ryd, yardColor = rgb(30, 25, 60), partyGlow = rgb(40, 230, 255),
	})

	-- Stadium: biggest court, bleachers, light towers and a scoreboard.
	local sx, scz, sw, sd = 505, 46, 84, 64
	buildCourt({
		id = "Stadium", cx = sx, cz = scz, w = sw, d = sd, floorY = 0.4,
		floorColor = rgb(225, 140, 60), floorMaterial = Enum.Material.WoodPlanks, paintColor = rgb(40, 60, 140),
		wall = stadiumWall, wallHeight = 16, hoops = 2, gate = true,
		yardDepth = 34, yardColor = rgb(35, 25, 55), partyGlow = rgb(255, 70, 200),
	})
	for i, side in { -1, 1 } do
		MapBuilder.group(`StadiumBleachers{i}`, v(sx + side * (sw / 2 + 8), 0, scz), function()
			for step = 1, 4 do
				MapBuilder.place({
					name = `Step{step}`,
					size = v(3, step * 3, sd - 4),
					position = v(sx + side * (sw / 2 + 1.5 + step * 3), step * 1.5, scz),
					color = if step % 2 == 0 then rgb(220, 60, 60) else rgb(240, 240, 240),
				})
			end
		end)
	end
	for i, corner in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local tx, tz = sx + corner[1] * (sw / 2 + 18), scz + corner[2] * (sd / 2 - 2)
		MapBuilder.group(`StadiumLightTower{i}`, v(tx, 0, tz), function()
			MapBuilder.place({ name = "Mast", size = v(1.5, 34, 1.5), position = v(tx, 17, tz), color = rgb(60, 60, 70), material = Enum.Material.Metal })
			local lamp = MapBuilder.place({ name = "Lamps", size = v(6, 3, 6), position = v(tx, 35, tz), color = rgb(255, 255, 240), material = Enum.Material.Neon })
			spotlight(lamp, rgb(255, 250, 235), 60, 2)
		end)
	end
	local scoreboard = MapBuilder.place({
		name = "StadiumScoreboard",
		size = v(28, 9, 1),
		position = v(sx, 26, scz - sd / 2 - 6),
		color = rgb(20, 20, 30),
	})
	sign(scoreboard, "PARTY 99 : YOU 0", Enum.NormalId.Front, rgb(255, 220, 60))
	for i, side in { -1, 1 } do
		MapBuilder.place({
			name = `StadiumScoreboardPost{i}`,
			size = v(1.5, 22, 1.5),
			position = v(sx + side * 13, 11, scz - sd / 2 - 6),
			color = rgb(60, 60, 70),
			material = Enum.Material.Metal,
		})
	end
end

local function buildLayout()
	buildTown()
	buildCourts()

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(6, 0.5, 16) -- on the driveway, facing the hoop
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = mapFolder
end

function MapBuilder.build()
	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = workspace
	currentParent = mapFolder
	setupLighting()
	buildLayout()
end

return MapBuilder
