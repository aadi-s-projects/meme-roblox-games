--!strict
-- Builds the map when the server starts, so a game is playable straight from the repo.
--
-- Every object is placed by name. If the Studio art pass has saved a finished model with that
-- name in ServerStorage.Models, the finished model is used; otherwise a colored placeholder made
-- of simple parts is built. That way the code can run before the art exists, and the art can be
-- swapped in without changing code.

local ServerStorage = game:GetService("ServerStorage")

local MapBuilder = {}

export type PartSpec = {
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?,
	canCollide: boolean?,
	tag: string?, -- CollectionService tag for gameplay code (e.g. "Checkpoint", "Collectible")
}

local mapFolder: Folder

local function finishedModel(name: string): Instance?
	local models = ServerStorage:FindFirstChild("Models")
	local model = models and models:FindFirstChild(name)
	return if model then model:Clone() else nil
end

-- Places a finished model if one exists, otherwise a placeholder part.
function MapBuilder.place(spec: PartSpec): Instance
	local model = finishedModel(spec.name)
	if model then
		if model:IsA("Model") then
			model:PivotTo(CFrame.new(spec.position))
		elseif model:IsA("BasePart") then
			model.Position = spec.position
		end
		if spec.tag then
			model:AddTag(spec.tag)
		end
		model.Parent = mapFolder
		return model
	end

	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = true
	part.Size = spec.size
	part.Position = spec.position
	part.Color = spec.color or Color3.fromRGB(163, 162, 165)
	part.Material = spec.material or Enum.Material.SmoothPlastic
	part.Shape = spec.shape or Enum.PartType.Block
	part.Transparency = spec.transparency or 0
	part.CanCollide = if spec.canCollide == nil then true else spec.canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if spec.tag then
		part:AddTag(spec.tag)
	end
	part.Parent = mapFolder
	return part
end

-- Lighting and sky for a bright, kid-friendly look. Games can override in their own build().
local function setupLighting()
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 14
	Lighting.Brightness = 3
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 170)
	Lighting.GlobalShadows = true
end

-- Template layout: spawn island, a short path of platforms, and a shop pad.
-- Each game replaces this function with its own map.
local function buildLayout()
	MapBuilder.place({
		name = "SpawnIsland",
		size = Vector3.new(60, 4, 60),
		position = Vector3.new(0, 0, 0),
		color = Color3.fromRGB(106, 190, 48),
		material = Enum.Material.Grass,
	})
	for i = 1, 5 do
		MapBuilder.place({
			name = `Platform{i}`,
			size = Vector3.new(10, 2, 10),
			position = Vector3.new(0, i * 3, 30 + i * 14),
			color = Color3.fromHSV(i / 6, 0.7, 1),
			tag = "Platform",
		})
	end
	MapBuilder.place({
		name = "ShopPad",
		size = Vector3.new(12, 1, 12),
		position = Vector3.new(-20, 2.5, -15),
		color = Color3.fromRGB(255, 200, 40),
		material = Enum.Material.Neon,
		tag = "ShopPad",
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = Vector3.new(0, 2.5, 0)
	spawn.Transparency = 0.5
	spawn.Parent = mapFolder
end

function MapBuilder.build()
	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = workspace
	setupLighting()
	buildLayout()
end

return MapBuilder
