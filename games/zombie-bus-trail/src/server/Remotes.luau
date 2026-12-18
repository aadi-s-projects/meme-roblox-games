--!strict
-- Creates every RemoteEvent/RemoteFunction in ReplicatedStorage.Remotes. Required by the server
-- before anything else; the client waits for the folder.
--
-- Server -> client events:
--   State(snapshot)            everything the HUD needs (see Journey.snapshot)
--   Notify(text, kind)         toast; kind = "good" | "bad" | "info"
--   Banner(title, subtitle)    big center message
--   Dialog(speaker, lines, action?)  NPC dialog; action = "Depart" | "Shop" | nil
--   OpenShop()
--   Tracer(from, to, color)    a shot line (drawn by clients)
-- Client -> server events:
--   Shoot(target: Vector3)
-- Client -> server functions (return ok: boolean, message: string?):
--   Buy(pieceId), Place(slotId, pieceId), Remove(slotId), Depart(), Choose(index),
--   LeaveStop(), Repair(), ClaimDaily(), RedeemCode(code), DialogDone(speaker)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function event(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = folder
	return remote
end

local function func(name: string): RemoteFunction
	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.Parent = folder
	return remote
end

local Remotes = {
	State = event("State"),
	Notify = event("Notify"),
	Banner = event("Banner"),
	Dialog = event("Dialog"),
	OpenShop = event("OpenShop"),
	Tracer = event("Tracer"),
	Shoot = event("Shoot"),
	Buy = func("Buy"),
	Place = func("Place"),
	Remove = func("Remove"),
	Depart = func("Depart"),
	Choose = func("Choose"),
	LeaveStop = func("LeaveStop"),
	Repair = func("Repair"),
	ClaimDaily = func("ClaimDaily"),
	RedeemCode = func("RedeemCode"),
	DialogDone = func("DialogDone"),
}

folder.Parent = ReplicatedStorage

return Remotes
