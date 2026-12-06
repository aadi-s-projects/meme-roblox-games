--!strict
-- Build mode: shows the empty slots on your own bus (green = armor, blue = roof) and turns taps on
-- the bus into Place/Remove requests. Slot markers are server parts; changing their Transparency
-- here only affects this player's screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer

local BuildMode = {}

export type Callbacks = {
	place: (slotId: string, pieceId: string) -> (),
	remove: (slotId: string) -> (),
	message: (text: string) -> (),
}

local active = false
local selected: string? = nil
local callbacks: Callbacks
local getState: () -> { [string]: any }

local function myBus(): Model?
	local buses = Workspace:FindFirstChild("Buses")
	local bus = buses and buses:FindFirstChild(`Bus_{player.UserId}`)
	return if bus and bus:IsA("Model") then bus else nil
end

function BuildMode.refresh()
	local bus = myBus()
	local slots = bus and bus:FindFirstChild("Slots")
	if not slots then
		return
	end
	local layout = getState().layout or {}
	local piece = if selected then Config.PieceById[selected] else nil
	for _, marker in slots:GetChildren() do
		if marker:IsA("BasePart") then
			local slotId = marker:GetAttribute("SlotId")
			local kind = marker:GetAttribute("Kind")
			local empty = type(slotId) == "string" and layout[slotId] == nil
			local fits = piece == nil or piece.kind == kind
			marker.Transparency = if active and empty and fits then 0.35 else 1
		end
	end
end

function BuildMode.set(on: boolean, pieceId: string?)
	active = on
	selected = pieceId
	BuildMode.refresh()
end

function BuildMode.isOn(): boolean
	return active
end

function BuildMode.selected(): string?
	return selected
end

local function slotAt(screenPosition: Vector2): string?
	local bus = myBus()
	if not bus then
		return nil
	end
	local slots = bus:FindFirstChild("Slots")
	local pieces = bus:FindFirstChild("Pieces")
	local camera = Workspace.CurrentCamera
	if not slots or not pieces or not camera then
		return nil
	end
	local ray = camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { slots, pieces }
	local result = Workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	if not result then
		return nil
	end
	-- Slot markers carry SlotId; piece parts are inside a piece model that carries it.
	local hit: Instance? = result.Instance
	while hit and hit ~= bus do
		local id = hit:GetAttribute("SlotId")
		if type(id) == "string" then
			return id
		end
		hit = hit.Parent
	end
	return nil
end

local function onTap(screenPosition: Vector2)
	local slotId = slotAt(screenPosition)
	if not slotId then
		return
	end
	local state = getState()
	local layout = state.layout or {}
	if layout[slotId] then
		if state.phase == "Town" then
			callbacks.remove(slotId)
		else
			callbacks.message("You can only take pieces off back in Fort Hope.")
		end
		return
	end
	if not selected then
		callbacks.message("Pick a piece from the bar first.")
		return
	end
	callbacks.place(slotId, selected)
end

function BuildMode.init(cb: Callbacks, stateGetter: () -> { [string]: any })
	callbacks = cb
	getState = stateGetter
	UserInputService.InputBegan:Connect(function(input, processed)
		if not active or processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			onTap(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
end

return BuildMode
