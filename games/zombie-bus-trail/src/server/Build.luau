--!strict
-- Small helpers for building the world out of parts: placeholders that the Studio art pass can
-- replace with finished models (ServerStorage.Models, matched by name, then by the name without
-- trailing digits, then by an optional shared model name).

local ServerStorage = game:GetService("ServerStorage")

local Build = {}

export type PartSpec = {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?,
	canCollide: boolean?,
	canQuery: boolean?,
	tag: string?,
	attributes: { [string]: any }?,
	model: string?, -- shared art-pass model name
	parent: Instance,
}

function Build.finishedModel(name: string, shared: string?): Instance?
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

-- A plain anchored part (never swapped for a model). Used for gameplay parts like slots.
function Build.raw(spec: PartSpec): Part
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = true
	part.Shape = spec.shape or Enum.PartType.Block
	part.Size = spec.size
	part.CFrame = spec.cframe
	part.Color = spec.color or Color3.fromRGB(163, 162, 165)
	part.Material = spec.material or Enum.Material.SmoothPlastic
	part.Transparency = spec.transparency or 0
	part.CanCollide = if spec.canCollide == nil then true else spec.canCollide
	part.CanQuery = if spec.canQuery == nil then true else spec.canQuery
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	decorate(part, spec.tag, spec.attributes)
	part.Parent = spec.parent
	return part
end

-- A finished model if the art pass made one, otherwise a placeholder part.
function Build.part(spec: PartSpec): Instance
	local model = Build.finishedModel(spec.name, spec.model)
	if model then
		if model:IsA("Model") then
			model:PivotTo(spec.cframe)
		elseif model:IsA("BasePart") then
			model.CFrame = spec.cframe
		end
		decorate(model, spec.tag, spec.attributes)
		model.Parent = spec.parent
		return model
	end
	return Build.raw(spec)
end

-- A finished model if one exists, otherwise a Model filled by `build(model)`.
function Build.group(name: string, pivot: CFrame, parent: Instance, build: (Model) -> (), shared: string?): Instance
	local finished = Build.finishedModel(name, shared)
	if finished then
		if finished:IsA("Model") then
			finished:PivotTo(pivot)
		elseif finished:IsA("BasePart") then
			finished.CFrame = pivot
		end
		finished.Parent = parent
		return finished
	end
	local model = Instance.new("Model")
	model.Name = name
	build(model)
	model.WorldPivot = pivot
	model.Parent = parent
	return model
end

function Build.light(part: Instance, color: Color3, range: number, brightness: number?)
	if part:IsA("BasePart") then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = range
		light.Brightness = brightness or 2
		light.Shadows = false
		light.Parent = part
	end
end

-- Text on one face of a part (signs). Returns the label so callers can change the text.
function Build.sign(part: Instance, text: string, face: Enum.NormalId, textColor: Color3?): TextLabel?
	if not part:IsA("BasePart") then
		return nil
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = textColor or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	return label
end

-- A floating name tag above a part.
function Build.nameTag(part: Instance, text: string, color: Color3?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 40)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 80
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
end

function Build.prompt(part: Instance, action: string, object: string, hold: number?): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = hold or 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

-- A blocky survivor or zombie figure made of parts. `feet` is where it stands; it faces the
-- CFrame's look direction (-Z). The model's pivot is its feet.
function Build.figure(name: string, feet: CFrame, parent: Instance, skin: Color3, shirt: Color3, pants: Color3, scale: number, zombie: boolean): Model
	local model = Instance.new("Model")
	model.Name = name
	local s = scale
	local function piece(partName: string, size: Vector3, offset: CFrame, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = partName
		part.Anchored = true
		part.CanCollide = false
		part.Size = size * s
		part.CFrame = feet * CFrame.new(offset.Position * s) * offset.Rotation
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = model
		return part
	end
	piece("LeftLeg", Vector3.new(1, 2, 1), CFrame.new(-0.5, 1, 0), pants)
	piece("RightLeg", Vector3.new(1, 2, 1), CFrame.new(0.5, 1, 0), pants)
	local torso = piece("Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0), shirt)
	piece("Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 4.6, 0), skin)
	if zombie then
		-- Arms stretched forward, the classic zombie walk.
		piece("LeftArm", Vector3.new(1, 1, 2), CFrame.new(-1.5, 3.5, -1), skin)
		piece("RightArm", Vector3.new(1, 1, 2), CFrame.new(1.5, 3.5, -1), skin)
		-- Cartoon eyes.
		piece("LeftEye", Vector3.new(0.3, 0.3, 0.1), CFrame.new(-0.25, 4.75, -0.61), Color3.fromRGB(255, 240, 120))
		piece("RightEye", Vector3.new(0.3, 0.3, 0.1), CFrame.new(0.25, 4.75, -0.61), Color3.fromRGB(255, 240, 120))
	else
		piece("LeftArm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 3, 0), skin)
		piece("RightArm", Vector3.new(1, 2, 1), CFrame.new(1.5, 3, 0), skin)
	end
	torso:SetAttribute("Body", true)
	model.WorldPivot = feet -- PivotTo(feetCFrame) moves the whole figure
	model.Parent = parent
	return model
end

return Build
