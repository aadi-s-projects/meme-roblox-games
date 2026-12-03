--!strict
-- Game pass checks and developer product receipts. Uses Roblox's standard purchase prompts only.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require(script.Parent.PlayerData)

local Monetization = {}

local changed = Instance.new("BindableEvent")
-- Fires (player, what: string) after a pass is bought or a product is granted.
Monetization.Changed = changed.Event

local ownedPasses: { [Player]: { [string]: boolean } } = {}

function Monetization.hasPass(player: Player, passName: string): boolean
	local owned = ownedPasses[player]
	return owned ~= nil and owned[passName] == true
end

function Monetization.passes(player: Player): { [string]: boolean }
	return table.clone(ownedPasses[player] or {})
end

local function applyPassPerks(player: Player)
	player:SetAttribute("VIP", Monetization.hasPass(player, "VIP"))
end

local function checkPasses(player: Player)
	local owned = {}
	for name, pass in Config.GamePasses do
		if pass.id ~= 0 then
			-- Retry so a hiccup doesn't hide a pass someone paid for.
			for attempt = 1, 3 do
				local ok, result = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
				end)
				if ok then
					owned[name] = result == true
					break
				end
				task.wait(attempt * 2)
			end
		end
	end
	if player.Parent == nil then
		return
	end
	ownedPasses[player] = owned
	applyPassPerks(player)
	changed:Fire(player, "passes")
end

local productsById: { [number]: string } = {}
for name, product in Config.Products do
	if product.id ~= 0 then
		productsById[product.id] = name
	end
end

-- Huss a pack gives this player right now (shown in the shop before buying).
function Monetization.packHuss(player: Player, productName: string): number
	local data = PlayerData.get(player)
	local product = (Config.Products :: any)[productName]
	if not data or not product or not product.dribbles then
		return 0
	end
	return math.floor(product.dribbles * PlayerData.dribbleValue(data))
end

local function processReceipt(receipt): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local productName = productsById[receipt.ProductId]
	if not player or not productName or not PlayerData.get(player) then
		-- Player left or data not loaded: Roblox will retry later.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = PlayerData.get(player) :: PlayerData.Data
	local purchaseId = tostring(receipt.PurchaseId)
	if data.purchases[purchaseId] then
		-- Already granted (e.g. a retry after a failed save): just make sure it's saved.
		return if PlayerData.saveNow(player)
			then Enum.ProductPurchaseDecision.PurchaseGranted
			else Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local product = (Config.Products :: any)[productName]
	if product.dribbles then
		PlayerData.addHuss(player, Monetization.packHuss(player, productName))
	end
	if product.rebirth then
		PlayerData.rebirth(player, true)
	end
	data.purchases[purchaseId] = true
	changed:Fire(player, productName)
	if not PlayerData.saveNow(player) then
		-- Keep the grant and its PurchaseId in memory; Roblox retries and the check above saves.
		return Enum.ProductPurchaseDecision.NotProcessedYet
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
			applyPassPerks(player)
			changed:Fire(player, "passes")
		end
	end)
	MarketplaceService.ProcessReceipt = processReceipt
end

return Monetization
