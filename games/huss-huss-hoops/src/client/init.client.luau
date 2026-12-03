--!strict
-- Huss Huss Hoops client entry point: wires server state into the UI and the world visuals,
-- and adds [VIP] / [Party Animal] chat tags.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.Config)
local UI = require(script.UI)
local World = require(script.World)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Wait for the whole map to arrive so tagged gates, pads and dancers are all there.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

World.start()
World.onShopPad(function()
	UI.openShop()
end)

local likeReminderShown = false

local function applyState(state: { [string]: any }?)
	if not state then
		return
	end
	UI.setState(state)
	World.refreshGates(state)
end

(remotes:WaitForChild("State") :: RemoteEvent).OnClientEvent:Connect(applyState);
(remotes:WaitForChild("Progress") :: RemoteEvent).OnClientEvent:Connect(UI.onProgress);
(remotes:WaitForChild("Notify") :: RemoteEvent).OnClientEvent:Connect(function(text: string, kind: string?)
	UI.toast(text, kind)
	-- One gentle like reminder per session, after a good moment (first party invite).
	if kind == "invite" and not likeReminderShown then
		likeReminderShown = true
		task.delay(4, function()
			UI.toast(`Having fun? Give {Config.GameName} a like!`, "info")
		end)
	end
end)

-- Live Huss counter from the leaderboard value (updates every dribble).
task.spawn(function()
	local stats = player:WaitForChild("leaderstats")
	local huss = stats:WaitForChild(Config.CurrencyName) :: NumberValue
	UI.setHuss(huss.Value)
	huss.Changed:Connect(function(value)
		UI.setHuss(value)
	end)
end)

-- First state (the server also pushes it once data loads).
task.spawn(function()
	applyState((remotes:WaitForChild("GetState") :: RemoteFunction):InvokeServer())
end)

UI.toast("Everybody's out partying... except you. Hold DRIBBLE!", "info")

-- Chat tags -------------------------------------------------------------------------------------

TextChatService.OnIncomingMessage = function(message: TextChatMessage)
	local properties = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	local speaker = source and Players:GetPlayerByUserId(source.UserId)
	if speaker then
		local prefix = ""
		if speaker:GetAttribute("VIP") then
			prefix ..= "<font color='#FFD24D'>[VIP]</font> "
		end
		if speaker:GetAttribute("PartyAnimal") then
			prefix ..= `<font color='#FF4FB4'>[{Config.PartyAnimalTitle}]</font> `
		end
		if prefix ~= "" then
			properties.PrefixText = prefix .. message.PrefixText
		end
	end
	return properties
end
