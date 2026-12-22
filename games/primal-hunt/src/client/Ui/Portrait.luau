--!strict
-- Live sculptures for the interface: hunters, masks and beasts, posed once and kept.
local Client = script.Parent.Parent
local Beast = require(Client.Actors.Beast)
local BeastMesh = require(Client.Actors.BeastMesh)
local Hunter = require(Client.Actors.Hunter)
local HunterMesh = require(Client.Actors.HunterMesh)
local Mesh = require(Client.Kit.Mesh)
local Stage = require(Client.Kit.Stage)

local Portrait = {}

local cache: { [string]: Model } = {}
local store = Instance.new("Folder")

local function flat(): number
	return 0
end

local function strip(m: Model)
	for _, d in m:GetDescendants() do
		if not d:IsA("BasePart") then
			d:Destroy()
		end
	end
end

function Portrait.hunter(role: string, paint: Color3?): Model
	local key = "h" .. role .. (if paint then paint:ToHex() else "")
	local hit = cache[key]
	if hit then
		return hit
	end
	local rig = Hunter.new(role, store, flat, paint) :: any
	for _ = 1, 24 do
		local parts, cfs = {}, {}
		rig:step(1 / 30, { pos = Vector3.zero, yaw = 0 }, parts, cfs)
		for i, p in parts :: { BasePart } do
			p.CFrame = cfs[i]
		end
	end
	strip(rig.model)
	cache[key] = rig.model
	return rig.model
end

function Portrait.beast(species: string, stage: number, tint: Color3?): Model
	local key = "b" .. species .. stage .. (if tint then tint:ToHex() else "")
	local hit = cache[key]
	if hit then
		return hit
	end
	local rig = Beast.new(species, stage, store, flat, tint) :: any
	for _ = 1, 24 do
		local parts, cfs = {}, {}
		rig:step(1 / 30, { pos = Vector3.zero, yaw = 0, speed = 0 }, parts, cfs)
		for i, p in parts :: { BasePart } do
			p.CFrame = cfs[i]
		end
	end
	strip(rig.model)
	cache[key] = rig.model
	return rig.model
end

-- Only the head: a trophy, or a hunter's totem.
function Portrait.mask(role: string): Model
	local key = "m" .. role
	local hit = cache[key]
	if hit then
		return hit
	end
	local set = HunterMesh.get(role)
	local model = Instance.new("Model")
	if set.head then
		Mesh.place(set.head, CFrame.identity, model)
	end
	if set.eyes then
		Mesh.place(set.eyes, CFrame.identity, model)
	end
	cache[key] = model
	return model
end

function Portrait.trophy(species: string, stage: number, tint: Color3?): Model
	local key = "t" .. species .. stage .. (if tint then tint:ToHex() else "")
	local hit = cache[key]
	if hit then
		return hit
	end
	local whole = Portrait.beast(species, stage, tint)
	local model = Instance.new("Model")
	BeastMesh.get(species, stage)
	for _, name in { "head", "jaw", "headGlow" } do
		local p = whole:FindFirstChild("Piece_" .. name)
		if p then
			p:Clone().Parent = model
		end
	end
	cache[key] = model
	return model
end

function Portrait.show(parent: Instance, model: Model, o: any): ViewportFrame
	return Stage.show(parent, model, o)
end

return Portrait
