--!strict
-- Each player's bus: the body, the build slots on its outside, the pieces placed in them, and
-- the bus's own health.
--
-- Bus space: +X is the front, +Y up, +Z the right side. `base` is the ground point under the
-- middle of the bus. Slot ids: L/R (left/right side) + column + row, F/B (front/back) + column +
-- row, T + number for roof slots.
--
-- Tags: BusSlot (attributes SlotId, Kind, Owner) on the invisible slot markers the client shows
-- in build mode; BusPiece (attributes SlotId, Owner) on placed pieces.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

local B = Config.Bus
local ROOF_Y = B.BodyBottom + B.BodyHeight

export type Slot = {
	id: string,
	kind: "armor" | "roof",
	localCFrame: CFrame, -- piece center, in bus space
	size: Vector3, -- piece size
	outward: Vector3, -- unit vector pointing away from the bus (bus space)
}

export type PlacedPiece = {
	pieceId: string,
	instance: Instance,
	hp: number,
	maxHp: number,
	head: BasePart?, -- turrets: the part that turns toward targets
	barrel: BasePart?,
	cooldown: number,
}

export type BusState = {
	owner: Player,
	model: Model,
	piecesFolder: Folder,
	base: CFrame,
	pieces: { [string]: PlacedPiece },
	coreHp: number,
	coreMax: number,
}

local Bus = {}

-- Slots ------------------------------------------------------------------------------------------

Bus.Slots = {} :: { [string]: Slot }
Bus.SlotOrder = {} :: { string }

local function addSlot(slot: Slot)
	Bus.Slots[slot.id] = slot
	table.insert(Bus.SlotOrder, slot.id)
end

do
	local colWidth = B.Length / B.SideColumns
	local rowHeight = B.BodyHeight / B.Rows
	for row = 1, B.Rows do
		local y = B.BodyBottom + (row - 0.5) * rowHeight
		for col = 1, B.SideColumns do
			local x = -B.Length / 2 + (col - 0.5) * colWidth
			local size = Vector3.new(colWidth - 0.3, rowHeight - 0.3, 1)
			addSlot({
				id = `L{col}{row}`,
				kind = "armor",
				localCFrame = CFrame.new(x, y, -B.Width / 2 - 0.5),
				size = size,
				outward = Vector3.new(0, 0, -1),
			})
			addSlot({
				id = `R{col}{row}`,
				kind = "armor",
				localCFrame = CFrame.new(x, y, B.Width / 2 + 0.5),
				size = size,
				outward = Vector3.new(0, 0, 1),
			})
		end
		local endWidth = B.Width / B.EndColumns
		for col = 1, B.EndColumns do
			local z = -B.Width / 2 + (col - 0.5) * endWidth
			local size = Vector3.new(1, rowHeight - 0.3, endWidth - 0.3)
			addSlot({
				id = `F{col}{row}`,
				kind = "armor",
				localCFrame = CFrame.new(B.Length / 2 + 0.5, y, z),
				size = size,
				outward = Vector3.new(1, 0, 0),
			})
			addSlot({
				id = `B{col}{row}`,
				kind = "armor",
				localCFrame = CFrame.new(-B.Length / 2 - 0.5, y, z),
				size = size,
				outward = Vector3.new(-1, 0, 0),
			})
		end
	end
	local roofSpots = {
		Vector3.new(B.Length / 2 - 4, 0, -B.Width / 2 + 2.2),
		Vector3.new(B.Length / 2 - 4, 0, B.Width / 2 - 2.2),
		Vector3.new(-B.Length / 2 + 4, 0, -B.Width / 2 + 2.2),
		Vector3.new(-B.Length / 2 + 4, 0, B.Width / 2 - 2.2),
	}
	for i = 1, math.min(B.RoofSlots, #roofSpots) do
		local spot = roofSpots[i]
		addSlot({
			id = `T{i}`,
			kind = "roof",
			localCFrame = CFrame.new(spot.X, ROOF_Y + 1, spot.Z),
			size = Vector3.new(3.4, 2, 3.4),
			outward = Vector3.new(0, 1, 0),
		})
	end
end

-- Armor slots zombies can walk up to.
Bus.ArmorSlots = {} :: { string }
for _, id in Bus.SlotOrder do
	if Bus.Slots[id].kind == "armor" then
		table.insert(Bus.ArmorSlots, id)
	end
end

-- Body -------------------------------------------------------------------------------------------

local YELLOW = Color3.fromRGB(245, 190, 40)
local DARK = Color3.fromRGB(35, 35, 40)

local function buildBody(model: Model, base: CFrame)
	local function part(name: string, size: Vector3, offset: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?, rotation: CFrame?)
		return Build.raw({
			name = name,
			size = size,
			cframe = base * CFrame.new(offset) * (rotation or CFrame.identity),
			color = color,
			material = material,
			shape = shape,
			parent = model,
		})
	end
	local bodyY = B.BodyBottom + B.BodyHeight / 2
	part("Body", Vector3.new(B.Length, B.BodyHeight, B.Width), Vector3.new(0, bodyY, 0), YELLOW)
	part("RoofDeck", Vector3.new(B.Length - 0.4, 0.4, B.Width - 0.4), Vector3.new(0, ROOF_Y + 0.2, 0), Color3.fromRGB(200, 200, 205), Enum.Material.DiamondPlate)
	part("BlackStripe", Vector3.new(B.Length + 0.05, 0.6, B.Width + 0.05), Vector3.new(0, B.BodyBottom + 3.2, 0), DARK)
	part("Bumper", Vector3.new(0.8, 1, B.Width + 0.4), Vector3.new(B.Length / 2 + 1.4, B.BodyBottom + 0.3, 0), DARK)
	part("Hood", Vector3.new(3, 2, B.Width - 1), Vector3.new(B.Length / 2 + 1.2, B.BodyBottom + 1.4, 0), YELLOW)
	for i, x in { B.Length / 2 - 6, -B.Length / 2 + 6 } do
		for _, z in { -B.Width / 2 + 0.3, B.Width / 2 - 0.3 } do
			part(
				`Wheel{i}{z > 0 and "R" or "L"}`,
				Vector3.new(1.6, 4.2, 4.2),
				Vector3.new(x, 2.1, z),
				DARK,
				Enum.Material.SmoothPlastic,
				Enum.PartType.Cylinder
			)
		end
	end
	-- Roof railings so nobody falls off during a horde. Low enough to jump over on purpose.
	local railY = ROOF_Y + 1.6
	part("RailLeft", Vector3.new(B.Length, 0.3, 0.3), Vector3.new(0, railY, -B.Width / 2 + 0.15), DARK, Enum.Material.Metal)
	part("RailRight", Vector3.new(B.Length, 0.3, 0.3), Vector3.new(0, railY, B.Width / 2 - 0.15), DARK, Enum.Material.Metal)
	part("RailFront", Vector3.new(0.3, 0.3, B.Width), Vector3.new(B.Length / 2 - 0.15, railY, 0), DARK, Enum.Material.Metal)
	part("RailBack", Vector3.new(0.3, 0.3, B.Width), Vector3.new(-B.Length / 2 + 0.15, railY, 0), DARK, Enum.Material.Metal)
	for _, x in { -B.Length / 2 + 0.15, 0, B.Length / 2 - 0.15 } do
		for _, z in { -B.Width / 2 + 0.15, B.Width / 2 - 0.15 } do
			part("RailPost", Vector3.new(0.3, 1.6, 0.3), Vector3.new(x, ROOF_Y + 0.8, z), DARK, Enum.Material.Metal)
		end
	end
	-- Invisible walls keep players on the roof (rails alone are easy to slip off).
	for _, spec in {
		{ Vector3.new(B.Length, 4, 0.2), Vector3.new(0, ROOF_Y + 2, -B.Width / 2) },
		{ Vector3.new(B.Length, 4, 0.2), Vector3.new(0, ROOF_Y + 2, B.Width / 2) },
		{ Vector3.new(0.2, 4, B.Width), Vector3.new(B.Length / 2, ROOF_Y + 2, 0) },
		{ Vector3.new(0.2, 4, B.Width), Vector3.new(-B.Length / 2, ROOF_Y + 2, 0) },
	} do
		local wall = part("RoofGuard", spec[1], spec[2], DARK)
		wall.Transparency = 1
		wall.CanQuery = false
	end
end

-- Pieces -----------------------------------------------------------------------------------------

local function tint(color: Color3, damage: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), math.clamp(damage, 0, 1) * 0.55)
end

local function buildPiece(state: BusState, slot: Slot, piece: Config.Piece): (Instance, BasePart?, BasePart?)
	local cframe = state.base * slot.localCFrame
	local name = `{piece.id}_{slot.id}`
	local attributes = { SlotId = slot.id, Owner = state.owner.UserId, PieceId = piece.id }
	if piece.kind == "roof" then
		local head: BasePart? = nil
		local barrelPart: BasePart? = nil
		local model = Build.group(name, cframe, state.piecesFolder, function(m)
			Build.raw({
				name = "Base",
				size = Vector3.new(3.2, 0.8, 3.2),
				cframe = cframe * CFrame.new(0, -0.6, 0),
				color = DARK,
				material = Enum.Material.Metal,
				parent = m,
			})
			local turretHead = Build.raw({
				name = "Head",
				size = Vector3.new(1.6, 1.2, 1.6),
				cframe = cframe * CFrame.new(0, 0.4, 0),
				color = piece.color,
				material = piece.material,
				parent = m,
			})
			local barrel = Build.raw({
				name = "Barrel",
				size = Vector3.new(0.5, 0.5, if piece.id == "TurretMk2" then 3.2 else 2.4),
				cframe = turretHead.CFrame * CFrame.new(0, 0, -1.6),
				color = DARK,
				material = Enum.Material.Metal,
				parent = m,
			})
			head = turretHead
			barrelPart = barrel
		end, piece.id)
		for key, value in attributes do
			model:SetAttribute(key, value)
		end
		model:AddTag("BusPiece")
		return model, head, barrelPart
	end

	local model = Build.group(name, cframe, state.piecesFolder, function(m)
		Build.raw({
			name = "Plate",
			size = slot.size,
			cframe = cframe,
			color = piece.color,
			material = piece.material,
			parent = m,
		})
		local out = slot.outward
		if piece.thorns then
			-- Spikes poking outward.
			for i = -1, 1 do
				local along = if math.abs(out.Z) > 0 then Vector3.new(i * slot.size.X * 0.3, 0, 0) else Vector3.new(0, 0, i * slot.size.Z * 0.3)
				for _, dy in { -slot.size.Y * 0.25, slot.size.Y * 0.25 } do
					Build.raw({
						name = "Spike",
						size = Vector3.new(0.5, 0.5, 0.5),
						cframe = state.base * CFrame.new(slot.localCFrame.Position + along + Vector3.new(0, dy, 0) + out * 0.8) * CFrame.Angles(math.rad(45), math.rad(45), 0),
						color = Color3.fromRGB(200, 200, 210),
						material = Enum.Material.Metal,
						canCollide = false,
						parent = m,
					})
				end
			end
		elseif piece.id == "Wood" then
			-- Two cross planks.
			Build.raw({
				name = "Plank",
				size = if math.abs(out.Z) > 0 then Vector3.new(slot.size.X * 1.05, 0.6, 0.3) else Vector3.new(0.3, 0.6, slot.size.Z * 1.05),
				cframe = state.base * CFrame.new(slot.localCFrame.Position + out * 0.6) * CFrame.Angles(
					if math.abs(out.X) > 0 then math.rad(25) else 0,
					0,
					if math.abs(out.Z) > 0 then math.rad(25) else 0
				),
				color = Color3.fromRGB(120, 80, 45),
				material = Enum.Material.WoodPlanks,
				canCollide = false,
				parent = m,
			})
		elseif piece.id == "Reinforced" then
			Build.raw({
				name = "Stripe",
				size = if math.abs(out.Z) > 0 then Vector3.new(slot.size.X, 0.4, 0.2) else Vector3.new(0.2, 0.4, slot.size.Z),
				cframe = state.base * CFrame.new(slot.localCFrame.Position + out * 0.55),
				color = Color3.fromRGB(255, 200, 30),
				material = Enum.Material.Neon,
				canCollide = false,
				parent = m,
			})
		end
	end, piece.id)
	for key, value in attributes do
		model:SetAttribute(key, value)
	end
	model:AddTag("BusPiece")
	return model, nil, nil
end

local function updatePieceLook(placed: PlacedPiece)
	local piece = Config.PieceById[placed.pieceId]
	if not piece or piece.kind ~= "armor" then
		return
	end
	local plate = placed.instance:FindFirstChild("Plate")
	if plate and plate:IsA("BasePart") then
		plate.Color = tint(piece.color, 1 - placed.hp / placed.maxHp)
	end
	placed.instance:SetAttribute("Hp", placed.hp)
	placed.instance:SetAttribute("MaxHp", placed.maxHp)
end

-- API --------------------------------------------------------------------------------------------

function Bus.create(owner: Player, base: CFrame, parent: Instance): BusState
	local model = Instance.new("Model")
	model.Name = `Bus_{owner.UserId}`
	model:SetAttribute("Owner", owner.UserId)
	buildBody(model, base)

	local slotsFolder = Instance.new("Folder")
	slotsFolder.Name = "Slots"
	slotsFolder.Parent = model
	for _, id in Bus.SlotOrder do
		local slot = Bus.Slots[id]
		Build.raw({
			name = id,
			size = slot.size + Vector3.new(0.1, 0.1, 0.1),
			cframe = base * slot.localCFrame,
			color = if slot.kind == "roof" then Color3.fromRGB(80, 200, 255) else Color3.fromRGB(120, 255, 120),
			material = Enum.Material.ForceField,
			transparency = 1,
			canCollide = false,
			tag = "BusSlot",
			attributes = { SlotId = id, Kind = slot.kind, Owner = owner.UserId },
			parent = slotsFolder,
		})
	end

	local piecesFolder = Instance.new("Folder")
	piecesFolder.Name = "Pieces"
	piecesFolder.Parent = model

	-- Climb back onto the roof from the ground (scavenging stops).
	local climb = Build.raw({
		name = "ClimbPoint",
		size = Vector3.new(1, 4, 4),
		cframe = base * CFrame.new(-B.Length / 2 - 2.5, 2, 0),
		transparency = 1,
		canCollide = false,
		canQuery = false,
		parent = model,
	})
	local prompt = Build.prompt(climb, "Climb aboard", "Bus", 0)
	prompt.Name = "ClimbPrompt"
	prompt.MaxActivationDistance = 14

	model.WorldPivot = base
	model.Parent = parent
	return {
		owner = owner,
		model = model,
		piecesFolder = piecesFolder,
		base = base,
		pieces = {},
		coreHp = B.CoreHp,
		coreMax = B.CoreHp,
	}
end

function Bus.place(state: BusState, slotId: string, pieceId: string): boolean
	local slot = Bus.Slots[slotId]
	local piece = Config.PieceById[pieceId]
	if not slot or not piece or slot.kind ~= piece.kind or state.pieces[slotId] then
		return false
	end
	local instance, head, barrel = buildPiece(state, slot, piece)
	local maxHp = piece.hp or 1
	state.pieces[slotId] = {
		pieceId = pieceId,
		instance = instance,
		hp = maxHp,
		maxHp = maxHp,
		head = head,
		barrel = barrel,
		cooldown = 0,
	}
	updatePieceLook(state.pieces[slotId])
	return true
end

function Bus.remove(state: BusState, slotId: string): string?
	local placed = state.pieces[slotId]
	if not placed then
		return nil
	end
	placed.instance:Destroy()
	state.pieces[slotId] = nil
	return placed.pieceId
end

function Bus.setLayout(state: BusState, layout: { [string]: string })
	for slotId in state.pieces do
		Bus.remove(state, slotId)
	end
	for slotId, pieceId in layout do
		Bus.place(state, slotId, pieceId)
	end
end

-- Full health for the bus and every piece (start of a trip, back in town).
function Bus.repairAll(state: BusState)
	state.coreHp = state.coreMax
	for _, placed in state.pieces do
		placed.hp = placed.maxHp
		updatePieceLook(placed)
	end
end

function Bus.repairCore(state: BusState, amount: number)
	state.coreHp = math.clamp(state.coreHp + amount, 0, state.coreMax)
end

-- A zombie hits a slot. Damages the piece there, or the bus itself if the slot is empty.
-- Returns thorn damage to deal back to the zombie and the id of a piece that just broke, if any.
function Bus.hit(state: BusState, slotId: string, damage: number): (number, string?)
	local placed = state.pieces[slotId]
	if placed and placed.hp > 0 then
		placed.hp -= damage
		local piece = Config.PieceById[placed.pieceId]
		local thorns = if piece then piece.thorns or 0 else 0
		if placed.hp <= 0 then
			local brokenId = placed.pieceId
			Bus.remove(state, slotId)
			return thorns, brokenId
		end
		updatePieceLook(placed)
		return thorns, nil
	end
	state.coreHp = math.max(0, state.coreHp - damage)
	return 0, nil
end

-- Moves the whole bus (town plot <-> trail zone).
function Bus.moveTo(state: BusState, base: CFrame)
	state.model:PivotTo(base)
	state.base = base
end

-- Where a zombie stands to attack a slot (world space, on the ground).
function Bus.attackPoint(state: BusState, slotId: string): Vector3
	local slot = Bus.Slots[slotId]
	local p = slot.localCFrame.Position + slot.outward * 2.5
	return (state.base * CFrame.new(p.X, 0, p.Z)).Position
end

-- Where a player stands on the roof.
function Bus.roofCFrame(state: BusState): CFrame
	return state.base * CFrame.new(0, ROOF_Y + 3.5, 0)
end

-- Where a player stands next to the bus (scavenging stops).
function Bus.groundCFrame(state: BusState): CFrame
	return state.base * CFrame.new(-B.Length / 2 - 5, 3, 0)
end

function Bus.turrets(state: BusState): { PlacedPiece }
	local list = {}
	for _, placed in state.pieces do
		if placed.head then
			table.insert(list, placed)
		end
	end
	return list
end

-- Turns a turret's head and barrel to face a world point.
function Bus.aimTurret(placed: PlacedPiece, target: Vector3)
	local head = placed.head
	if not head then
		return
	end
	local flat = Vector3.new(target.X, head.Position.Y, target.Z)
	if (flat - head.Position).Magnitude < 0.1 then
		return
	end
	head.CFrame = CFrame.lookAt(head.Position, flat)
	local barrel = placed.barrel
	if barrel then
		barrel.CFrame = head.CFrame * CFrame.new(0, 0, -(barrel.Size.Z / 2 + 0.6))
	end
end

-- Where turret shots come from.
function Bus.muzzle(placed: PlacedPiece): Vector3
	local barrel = placed.barrel
	if barrel then
		return (barrel.CFrame * CFrame.new(0, 0, -barrel.Size.Z / 2)).Position
	end
	return if placed.head then placed.head.Position else Vector3.zero
end

function Bus.destroy(state: BusState)
	state.model:Destroy()
end

return Bus
