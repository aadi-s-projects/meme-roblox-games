--!strict
-- Game pass checks and developer product receipts. Uses Roblox's standard purchase prompts only.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local Monetization = {}

local ownedPasses: { [Player]: { [string]: boolean } } = {}

function Monetization.hasPass(player: Player, passName: string): boolean
	local owned = ownedPasses[player]
	return owned ~= nil and owned[passName] == true
end

local function checkPasses(player: Player)
	local owned = {}
	for name, pass in Config.GamePasses do
		if pass.id ~= 0 then
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			owned[name] = ok and result == true
		end
	end
	ownedPasses[player] = owned
end

local productsById: { [number]: string } = {}
for name, product in Config.Products do
	if product.id ~= 0 then
		productsById[product.id] = name
	end
end

local function processReceipt(receipt): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local productName = productsById[receipt.ProductId]
	if not player or not productName or not PlayerData.get(player) then
		-- Player left or data not loaded: Roblox will retry later.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local product = Config.Products[productName]
	if product.coins then
		PlayerData.addCoins(player, product.coins)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Monetization.start()
	Players.PlayerAdded:Connect(checkPasses)
	for _, player in Players:GetPlayers() do
		task.spawn(checkPasses, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		ownedPasses[player] = nil
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then
			for name, pass in Config.GamePasses do
				if pass.id == passId then
					local owned = ownedPasses[player] or {}
					owned[name] = true
					ownedPasses[player] = owned
				end
			end
		end
	end)
	MarketplaceService.ProcessReceipt = processReceipt
end

return Monetization
