--!strict
-- Works out which court / party yard / VIP lounge a player is standing in, from the tagged floors
-- that MapBuilder places. Server-side, so multipliers can't be faked by the client.

local CollectionService = game:GetService("CollectionService")

local Zones = {}

type Box = { cframe: CFrame, size: Vector3, courtId: string? }

local courts: { Box } = {}
local parties: { Box } = {}
local vips: { Box } = {}

local function boxOf(instance: Instance): (CFrame, Vector3)
	if instance:IsA("BasePart") then
		return instance.CFrame, instance.Size
	elseif instance:IsA("Model") then
		return instance:GetBoundingBox()
	end
	return CFrame.identity, Vector3.zero
end

local function collect(tag: string, into: { Box })
	for _, instance in CollectionService:GetTagged(tag) do
		local cframe, size = boxOf(instance)
		local courtId = instance:GetAttribute("CourtId")
		table.insert(into, {
			cframe = cframe,
			size = size,
			courtId = if type(courtId) == "string" then courtId else nil,
		})
	end
end

-- Call once after MapBuilder.build().
function Zones.start()
	collect("Court", courts)
	collect("PartyFloor", parties)
	collect("VipFloor", vips)
end

-- Inside the floor's footprint and no more than 20 studs above it.
local function inside(box: Box, point: Vector3): boolean
	local p = box.cframe:PointToObjectSpace(point)
	local half = box.size / 2
	return math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z and p.Y >= -half.Y - 1 and p.Y <= half.Y + 20
end

local function find(list: { Box }, point: Vector3): Box?
	for _, box in list do
		if inside(box, point) then
			return box
		end
	end
	return nil
end

export type Location = { court: string?, party: string?, vip: boolean }

function Zones.locate(player: Player): Location
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return { vip = false }
	end
	local point = root.Position
	local court = find(courts, point)
	local party = find(parties, point)
	return {
		court = court and court.courtId,
		party = party and party.courtId,
		vip = find(vips, point) ~= nil,
	}
end

return Zones
