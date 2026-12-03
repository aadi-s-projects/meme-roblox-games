--!strict
-- Roblox asset IDs for images, sounds and animations, filled in by the Studio art pass.
-- 0 means "not uploaded yet": code falls back to a plain look (colored shapes / emoji-free text).
-- 3D models are not listed here: they live in ServerStorage.Models in the place (see MapBuilder).

local Assets = {}

Assets.Images = {
	GameIcon = 0, -- art/icon.png
	HussIcon = 0, -- art/ui/huss.png (currency)
	ShopButton = 0, -- art/ui/shop.png
	BallIcon = 0, -- art/ui/ball.png (white-ish, tinted per ball in code)
	ShoeIcon = 0, -- art/ui/shoe.png
	CourtIcon = 0, -- art/ui/court.png
	TrailIcon = 0, -- art/ui/trail.png
	DailyIcon = 0, -- art/ui/gift.png
	CodesIcon = 0, -- art/ui/ticket.png
	RebirthIcon = 0, -- art/ui/rebirth.png
	InviteIcon = 0, -- art/ui/invite.png
	RobuxShopIcon = 0, -- art/ui/vip.png
}

Assets.Sounds = {
	Dribble = 0, -- short ball bounce
	Huss = 0, -- original breathy "huss" puff (record our own, never the meme audio)
	Swish = 0,
	Purchase = 0,
	PartyMusic = 0, -- original or licensed-from-Roblox-library track only
}

Assets.Animations = {
	Dribble = 0, -- R15 dribbling arm animation
}

function Assets.image(name: string): string
	local id = (Assets.Images :: { [string]: number })[name]
	return if id and id ~= 0 then `rbxassetid://{id}` else ""
end

function Assets.sound(name: string): string
	local id = (Assets.Sounds :: { [string]: number })[name]
	return if id and id ~= 0 then `rbxassetid://{id}` else ""
end

return Assets
