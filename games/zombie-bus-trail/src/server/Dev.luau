--!strict
-- Studio-only test commands (does nothing in a live game). During a playtest, switch the Output
-- command bar to the Server and run:
--   workspace:SetAttribute("Dev", "ready")     finish the tutorial, +2000 cash, +200 scrap, armor the bus
--   workspace:SetAttribute("Dev", "depart")    set out on a trip
--   workspace:SetAttribute("Dev", "kill")      kill every zombie (with rewards)
--   workspace:SetAttribute("Dev", "choose 1")  answer a choice / city question
--   workspace:SetAttribute("Dev", "leave")     leave a scavenging stop
--   workspace:SetAttribute("Dev", "hp 10")     set the bus's HP (test overruns)
--   workspace:SetAttribute("Dev", "status")    print the journey state
-- Commands apply to the first player in the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)
local Bus = require(script.Parent.Bus)
local Zombies = require(script.Parent.Zombies)
local Journey = require(script.Parent.Journey)

local Dev = {}

local function run(command: string)
	local player = Players:GetPlayers()[1]
	if not player then
		return
	end
	local data = PlayerData.get(player)
	local state = Journey.state(player)
	if not data or not state then
		warn("[Dev] player not loaded yet")
		return
	end
	local word, arg = string.match(command, "^(%S+)%s*(.*)$")
	if word == "ready" then
		data.tutorialStep = #Config.Tutorial
		PlayerData.give(player, 2000, 200)
		for _, slotId in Bus.ArmorSlots do
			if not state.bus.pieces[slotId] then
				data.inventory.Wood = (data.inventory.Wood or 0) + 1
				Journey.place(player, slotId, "Wood")
			end
		end
		for _, slotId in { "T1", "T2" } do
			if not state.bus.pieces[slotId] then
				data.inventory.TurretMk1 = (data.inventory.TurretMk1 or 0) + 1
				Journey.place(player, slotId, "TurretMk1")
			end
		end
		print("[Dev] ready: tutorial at step", data.tutorialStep, "pieces placed")
	elseif word == "depart" then
		print("[Dev] depart:", Journey.depart(player))
	elseif word == "kill" then
		for _, z in Zombies.list(state) do
			Zombies.damage(z, 100000)
		end
		print("[Dev] killed zombies")
	elseif word == "choose" then
		print("[Dev] choose:", Journey.choose(player, tonumber(arg) or 1))
	elseif word == "leave" then
		print("[Dev] leave:", Journey.leaveStop(player))
	elseif word == "hp" then
		state.bus.coreHp = tonumber(arg) or 1
		print("[Dev] bus hp", state.bus.coreHp)
	elseif word == "status" then
		print(
			"[Dev] phase", state.phase, "|", state.current, "->", state.destination,
			"| miles", math.floor(state.milesDone), "/", state.legMiles,
			"| stop", state.stopIndex, "/", state.stops,
			"| bus", state.bus.coreHp, "| zombies", Zombies.count(state),
			"| cash", data.cash, "scrap", data.scrap
		)
	else
		warn("[Dev] unknown command:", command)
	end
end

function Dev.start()
	if not RunService:IsStudio() then
		return
	end
	Workspace:SetAttribute("Dev", "")
	Workspace:GetAttributeChangedSignal("Dev"):Connect(function()
		local command = Workspace:GetAttribute("Dev")
		if type(command) ~= "string" or command == "" then
			return
		end
		Workspace:SetAttribute("Dev", "")
		local ok, err = pcall(run, command)
		if not ok then
			warn("[Dev] command failed:", err)
		end
	end)
	print("[Dev] Studio test commands ready (see Dev.luau)")
end

return Dev
