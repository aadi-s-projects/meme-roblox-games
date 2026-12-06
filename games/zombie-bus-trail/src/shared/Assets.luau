--!strict
-- Roblox asset IDs for images, sounds and animations, filled in by the Studio art pass.
-- 0 means "not uploaded yet": code must fall back to a plain look when an ID is 0.
-- 3D models are not listed here: they live in ServerStorage.Models in the place (see MapBuilder).

local Assets = {}

Assets.Images = {
	GameIcon = 0, -- art/icon.png
	ShopButton = 0, -- art/ui/shop.png
	CoinIcon = 0, -- art/ui/coin.png
}

Assets.Sounds = {
	Collect = 0,
	Purchase = 0,
	Music = 0,
}

Assets.Animations = {}

function Assets.image(name: string): string
	local id = Assets.Images[name]
	return if id and id ~= 0 then `rbxassetid://{id}` else ""
end

return Assets
