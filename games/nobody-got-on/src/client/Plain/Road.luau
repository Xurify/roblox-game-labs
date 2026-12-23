--!strict
-- Stand-in for src/client/Road: a dark road, a moon and simple things that go by. The same words as the real one.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Make = require(script.Parent.Make)

local Road = {}
Road.__index = Road

local cf, v3 = CFrame.new, Vector3.new
local LOOP = 480
local KINDS: { [string]: { ground: string, thing: string, second: string, fog: string } } = {
	sea = { ground = "1F3A5F", thing = "E8E2D0", second = "D9604A", fog = "20365E" },
	paper = { ground = "3B3F6B", thing = "EFE6D2", second = "D98B5F", fog = "2A2F5C" },
	wires = { ground = "2C3F3B", thing = "6B4A35", second = "20202C", fog = "1F3148" },
	town = { ground = "2E3350", thing = "4A5480", second = "F2B65A", fog = "232B52" },
}

export type Road = typeof(setmetatable(
	{} :: {
		model: Model,
		ground: Part,
		things: { { part: Part, x: number, y: number, z: number, side: number, turn: CFrame } },
		dashes: { Part },
		travel: number,
		sway: number,
		shown: number,
		place: any,
		atmosphere: Atmosphere,
	},
	Road
))

function Road.new(parent: Instance): Road
	local model = Instance.new("Model")
	model.Name = "PlainRoad"
	local ground = Make.part(model, v3(900, 2, 1100), cf(0, BusPlan.GROUND - 1, 0), "2C3F3B")
	Make.part(model, v3(26, 0.1, 1100), cf(0, BusPlan.GROUND + 0.02, 0), "2A2A38")
	local dashes = {}
	for i = 1, 24 do
		dashes[i] = Make.part(model, v3(0.6, 0.1, 9), cf(), "C9B98F")
	end
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.36
	atmosphere.Haze = 1.6
	atmosphere.Parent = Lighting
	Lighting.Ambient = Color3.fromRGB(70, 84, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(80, 98, 165)
	Lighting.Brightness = 3
	Lighting.ClockTime = 0
	Lighting.ColorShift_Top = Color3.fromHex("8FB0FF")
	model.Parent = parent
	local self = setmetatable({
		model = model,
		ground = ground,
		things = {},
		dashes = dashes,
		travel = 0,
		sway = 0,
		shown = 0,
		place = nil :: any,
		atmosphere = atmosphere,
	}, Road)
	Road.setLeg(self, "town", 1, 10)
	return self
end

function Road.setLeg(self: Road, kind: string, seed: number, _length: number)
	local k = KINDS[kind] or KINDS.town
	local rng = Random.new(seed)
	self.ground.Color = Color3.fromHex(k.ground)
	self.atmosphere.Color = Color3.fromHex(k.fog)
	self.atmosphere.Decay = Color3.fromHex(k.fog)
	for _, t in self.things do
		t.part:Destroy()
	end
	self.things = {}
	for i = 1, 70 do
		local side = if i % 2 == 0 then 1 else -1
		local near = i % 5 ~= 0
		local h = if kind == "town" then rng:NextNumber(10, 40) else rng:NextNumber(5, 18)
		local w = if kind == "wires" then 1.2 else rng:NextNumber(4, 14)
		local x = side * (if near then rng:NextNumber(24, 70) else rng:NextNumber(80, 260))
		local p = if kind == "paper"
			then Make.part(self.model, v3(w, h, 0.4), cf(), k.thing)
			elseif kind == "sea" then Make.ball(self.model, v3(w, h * 0.6, w), cf(), k.thing)
			else Make.part(self.model, v3(w, h, w), cf(), k.thing)
		if i % 6 == 0 then
			p.Color = Color3.fromHex(k.second)
			if kind == "town" then
				p.Size = v3(2, 2, 0.5)
				p.Material = Enum.Material.Neon
			end
		end
		table.insert(self.things, {
			part = p,
			x = x,
			y = BusPlan.GROUND + p.Size.Y / 2,
			z = rng:NextNumber(0, LOOP),
			side = side,
			turn = CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0),
		})
	end
end
function Road.setTravel(self: Road, distance: number, _speed: number)
	self.travel = distance
end
function Road.setSway(self: Road, x: number)
	self.sway = x
end
function Road.arrive(self: Road, place: any)
	self.place = place
end
function Road.leave(self: Road)
	self.place = nil
end
function Road.step(self: Road, dt: number)
	self.shown += (self.sway - self.shown) * math.min(1, dt * 8)
	local x = -self.shown * 5
	for i, d in self.dashes do
		d.CFrame = cf(x + 6, BusPlan.GROUND + 0.08, (i * 20 + self.travel) % LOOP - LOOP / 2)
	end
	local a = self.place
	for _, t in self.things do
		local z = (t.z + self.travel) % LOOP - LOOP * 0.6
		t.part.CFrame = cf(t.x + x, t.y, z) * t.turn
		local gone = a ~= nil and t.x > a.x0 - 6 and t.x < a.x1 and z > a.z0 and z < a.z1
		t.part.LocalTransparencyModifier = if gone then 1 else 0
	end
end

return Road
