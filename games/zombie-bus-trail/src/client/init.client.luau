--!strict
-- Zombie Bus Trail client entry point: wires the server's snapshots and messages to the UI, the
-- build mode and the weapon.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.UI)
local BuildMode = require(script.BuildMode)
local World = require(script.World)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name: string): any
	return remotes:WaitForChild(name)
end

local state: { [string]: any } = { phase = "Town" }
local function getState()
	return state
end

-- Calls a server function and shows its message (if any).
local function call(name: string, ...: any): boolean
	local ok, success, message = pcall(function(...)
		return remote(name):InvokeServer(...)
	end, ...)
	if not ok then
		UI.notify("Something went wrong, try again.", "bad")
		return false
	end
	if type(message) == "string" and message ~= "" then
		UI.notify(message, if success then "good" else "bad")
	end
	return success == true
end

local function setBuild(on: boolean, pieceId: string?)
	if on and state.phase ~= "Town" and state.phase ~= "City" then
		on = false
	end
	-- Pick the first piece in the inventory when opening build mode.
	if on and not pieceId then
		for _, piece in Config.Pieces do
			if (state.inventory or {})[piece.id] then
				pieceId = piece.id
				break
			end
		end
	end
	BuildMode.set(on, pieceId)
	UI.setBuild(on, pieceId)
end

UI.init({
	buy = function(pieceId)
		task.spawn(call, "Buy", pieceId)
	end,
	toggleBuild = function()
		setBuild(not BuildMode.isOn(), nil)
	end,
	selectPiece = function(pieceId)
		setBuild(true, pieceId)
	end,
	depart = function()
		setBuild(false)
		UI.toggleShop(false)
		task.spawn(call, "Depart")
	end,
	choose = function(index)
		task.spawn(call, "Choose", index)
	end,
	leaveStop = function()
		task.spawn(call, "LeaveStop")
	end,
	repair = function()
		task.spawn(call, "Repair")
	end,
	daily = function()
		task.spawn(call, "ClaimDaily")
	end,
	redeem = function(code)
		task.spawn(call, "RedeemCode", code)
	end,
	dialogAction = function(action)
		if action == "Depart" then
			setBuild(false)
			task.spawn(call, "Depart")
		elseif action == "Shop" then
			UI.toggleShop(true)
		end
	end,
})

BuildMode.init({
	place = function(slotId, pieceId)
		task.spawn(function()
			call("Place", slotId, pieceId)
			-- Keep the same piece selected while there are more of it.
			local left = (state.inventory or {})[pieceId] or 0
			setBuild(BuildMode.isOn(), if left > 0 then pieceId else nil)
		end)
	end,
	remove = function(slotId)
		task.spawn(call, "Remove", slotId)
	end,
	message = function(text)
		UI.notify(text, "info")
	end,
}, getState)

World.init(getState)

remote("State").OnClientEvent:Connect(function(snapshot)
	local previousPhase = state.phase
	state = snapshot
	UI.update(state)
	if BuildMode.isOn() then
		if state.phase ~= "Town" and state.phase ~= "City" then
			setBuild(false)
		else
			BuildMode.refresh()
		end
	end
	if previousPhase ~= state.phase and state.phase == "City" then
		UI.notify("Tip: press BUILD to fill broken spots before you drive on.", "info")
	end
end)

remote("Notify").OnClientEvent:Connect(function(text, kind)
	UI.notify(text, kind)
end)

remote("Banner").OnClientEvent:Connect(function(title, subtitle)
	UI.banner(title, subtitle)
end)

remote("Dialog").OnClientEvent:Connect(function(speaker, lines, action)
	UI.dialog(speaker, lines, action)
end)

remote("OpenShop").OnClientEvent:Connect(function()
	UI.toggleShop(true)
end)

remote("Tracer").OnClientEvent:Connect(function(from, to, color)
	World.tracer(from, to, color)
end)

-- Weapon: shoot where the mouse (or tap) points whenever the Scrap Blaster is out.
local mouse = player:GetMouse()
local shootRemote = remote("Shoot")
local function hookTool(tool: Instance)
	if not tool:IsA("Tool") or tool.Name ~= Config.Weapon.Name then
		return
	end
	tool.Activated:Connect(function()
		shootRemote:FireServer(mouse.Hit.Position)
	end)
end

local function onCharacter(character: Model)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and not child:GetAttribute("Hooked") then
			child:SetAttribute("Hooked", true)
			hookTool(child)
		end
	end)
end
if player.Character then
	onCharacter(player.Character)
end
player.CharacterAdded:Connect(onCharacter)
