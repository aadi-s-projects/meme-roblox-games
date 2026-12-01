--!strict
-- Minimal placeholder UI so the template is playable: click, rebirth, daily reward, codes, shop.
-- Each game replaces this with its own UI, built in code using images from Assets.luau.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "TemplateUI"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local list = Instance.new("Frame")
list.Size = UDim2.fromScale(0.25, 0.6)
list.Position = UDim2.fromScale(0.02, 0.2)
list.BackgroundTransparency = 1
list.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.Parent = list

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 36)
status.TextScaled = true
status.BackgroundTransparency = 0.4
status.Text = "Welcome!"
status.Parent = list

local function button(text: string, onClick: () -> ())
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 44)
	b.TextScaled = true
	b.Text = text
	b.Parent = list
	b.Activated:Connect(onClick)
	return b
end

button("Click for coins", function()
	local gained = (remotes:WaitForChild("Click") :: RemoteFunction):InvokeServer()
	if gained > 0 then
		status.Text = `+{gained} coins`
	end
end)

button("Rebirth", function()
	local cost = (remotes:WaitForChild("GetRebirthCost") :: RemoteFunction):InvokeServer()
	local ok = (remotes:WaitForChild("Rebirth") :: RemoteFunction):InvokeServer()
	status.Text = if ok then "Rebirthed! Coins boosted." else `Need {cost} coins to rebirth`
end)

button("Daily reward", function()
	local result = (remotes:WaitForChild("ClaimDaily") :: RemoteFunction):InvokeServer()
	if result and result.ok then
		status.Text = `+{result.reward} coins (day {result.streak} streak)`
	elseif result then
		status.Text = `Come back in {math.ceil(result.secondsLeft / 3600)}h`
	end
end)

local codeBox = Instance.new("TextBox")
codeBox.Size = UDim2.new(1, 0, 0, 40)
codeBox.PlaceholderText = "Enter code"
codeBox.Text = ""
codeBox.TextScaled = true
codeBox.Parent = list
codeBox.FocusLost:Connect(function(enterPressed)
	if enterPressed and codeBox.Text ~= "" then
		status.Text = (remotes:WaitForChild("RedeemCode") :: RemoteFunction):InvokeServer(codeBox.Text)
		codeBox.Text = ""
	end
end)

-- Shop: every item shows its name, what it does and its price before Roblox's own purchase prompt.
for name, pass in Config.GamePasses do
	if pass.id ~= 0 then
		button(`{name}: {pass.description} ({pass.price} R$)`, function()
			MarketplaceService:PromptGamePassPurchase(player, pass.id)
		end)
	end
end
for name, product in Config.Products do
	if product.id ~= 0 then
		button(`{product.description} ({product.price} R$)`, function()
			MarketplaceService:PromptProductPurchase(player, product.id)
		end)
	end
end
