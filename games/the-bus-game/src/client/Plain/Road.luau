--!strict
--[[ Stand-in for src/client/Road: a road between two kerbs, simple houses and trees that go by, stones on the road. The same words
as the real one: docs/contract.md, "5 TROUBLE AND STORM". ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Make = require(script.Parent.Make)

local Road = {}
Road.__index = Road
local cf, v3 = CFrame.new, Vector3.new
local LOOP = 520

function Road.new(parent: Instance): any
	local self: any = setmetatable({}, Road)
	local model = Instance.new("Model")
	model.Name = "PlainRoad"
	self.model, self.things, self.dashes, self.carried = model, {}, {}, {}
	self.travel, self.sway, self.shown, self.sink, self.light = 0, 0, 0, 0, 0
	self.kind = "HILL"
	self.flat = {
		Make.part(
			model,
			v3(900, 2, 1100),
			cf(0, BusPlan.GROUND - 1.1, 0),
			"7FA05E",
			{ Material = Enum.Material.Grass }
		),
		Make.part(
			model,
			v3(26, 0.1, 1100),
			cf(0, BusPlan.GROUND - 0.03, 0),
			"5B5560",
			{ Material = Enum.Material.Asphalt }
		),
	}
	for i = 1, 26 do
		self.dashes[i] = Make.part(model, v3(0.6, 0.1, 9), cf(), "E8DDB8")
	end
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density, atmosphere.Haze = 0.3, 1.4
	atmosphere.Color, atmosphere.Decay = Color3.fromHex("F2CFA0"), Color3.fromHex("C98A6A")
	atmosphere.Parent = Lighting
	self.air = atmosphere
	Lighting.ClockTime, Lighting.GeographicLatitude = 16.7, 30
	Lighting.Brightness, Lighting.ExposureCompensation = 2.4, 0.15
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("6A6478"), Color3.fromHex("8C8296")
	Lighting.ColorShift_Top = Color3.fromHex("FFC98A")
	model.Parent = parent
	Road.setLeg(self, "HILL", 1, 400)
	return self
end
function Road.load() end

function Road.setLeg(self: any, kind: string, seed: number, length: number, leg: any?)
	for c in self.carried do
		if c.model.Name == "Stone" then
			self.carried[c] = nil
			c.model:Destroy()
		end
	end
	for _, b in if leg then leg.bumps else {} do
		local m = Instance.new("Model")
		m.Name = "Stone"
		Make.ball(
			m,
			v3(3, 1.1, 3),
			cf(b.x * BusPlan.LANE, BusPlan.GROUND + 0.1, BusPlan.DOOR.Position.Z),
			"8E8A92",
			{ Material = Enum.Material.Slate }
		)
		Road.carry(self, m, b.at * length)
	end
	self.kind = kind
	local rng = Random.new(seed)
	for _, t in self.things do
		t.part:Destroy()
	end
	self.things = {}
	local walls = { "D9C49A", "C98A6A", "9FB0A0", "B98AA0", "E2D3B0" }
	for i = 1, 60 do
		local side = if i % 2 == 0 then 1 else -1
		local tree = i % 3 == 0
		local size = if tree then v3(9, 10, 9) else v3(12, rng:NextNumber(12, 26), rng:NextNumber(10, 18))
		local x = side * (if i % 4 == 0 then rng:NextNumber(60, 160) else rng:NextNumber(24, 40))
		local p = if tree
			then Make.ball(self.model, size, cf(), "5F8A4C", { Material = Enum.Material.Grass })
			else Make.part(self.model, size, cf(), walls[rng:NextInteger(1, #walls)])
		table.insert(self.things, {
			part = p,
			at = v3(x, BusPlan.GROUND + (if tree then 9 else size.Y / 2), rng:NextNumber(0, LOOP)),
			turn = CFrame.Angles(0, rng:NextNumber(-0.15, 0.15), 0),
		})
	end
end
function Road.setTravel(self: any, distance: number, _speed: number)
	self.travel = distance
end
function Road.setSway(self: any, x: number)
	self.sway = x
end
function Road.setSink(self: any, y: number, _seconds: number)
	self.sinkTo = y
end
function Road.setLight(self: any, k: number)
	self.light = k
end
function Road.arrive(self: any, place: any?)
	self.place = place
end
function Road.leave(self: any)
	self.place = nil
end
function Road.bump(_: any, _: number) end
-- where a place of this leg is now
function Road.at(self: any, dist: number, x: number, y: number?): CFrame
	return cf(
		x - self.shown * BusPlan.LANE,
		(y or BusPlan.GROUND) + self.sink,
		BusPlan.DOOR.Position.Z - (dist - self.travel)
	)
end
-- a model that comes along: it is in front of the door at `dist`
function Road.carry(self: any, model: Model, dist: number): any
	local c = { model = model, dist = dist, parts = {}, off = {} }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(c.parts, d)
			table.insert(c.off, d.CFrame)
		end
	end
	self.carried[c] = true
	model.Parent = self.model
	return {
		remove = function()
			self.carried[c] = nil
			model:Destroy()
		end,
	}
end
function Road.step(self: any, dt: number)
	self.shown += (self.sway - self.shown) * math.min(1, dt * 8)
	self.sink += ((self.sinkTo or 0) - self.sink) * math.min(1, dt * 0.9)
	local x = -self.shown * BusPlan.LANE
	self.flat[1].CFrame = cf(0, BusPlan.GROUND - 1.1 + self.sink, 0)
	self.flat[2].CFrame = cf(x, BusPlan.GROUND - 0.03 + self.sink, 0)
	for i, d in self.dashes do
		d.CFrame = cf(x, BusPlan.GROUND + 0.02 + self.sink, (i * 20 + self.travel) % LOOP - LOOP * 0.7)
	end
	local a = self.place
	for _, t in self.things do
		local z = (t.at.Z + self.travel) % LOOP - LOOP * 0.7
		t.part.CFrame = cf(t.at.X + x, t.at.Y + self.sink, z) * t.turn
		-- where a place stands there is nothing else
		local gone = a ~= nil and t.at.X > 0 and math.abs(z - a.z()) < 70
		t.part.Transparency = if gone then 1 else 0
	end
	for c in self.carried do
		local at = cf(x, self.sink, -(c.dist - self.travel))
		local list = table.create(#c.off)
		for i, off in c.off do
			list[i] = at * off
		end
		workspace:BulkMoveTo(c.parts, list, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local k = self.light
	self.air.Color = Color3.fromHex("F2CFA0"):Lerp(Color3.fromHex("6F8578"), k)
	self.air.Density = 0.3 + 0.14 * k
	Lighting.Brightness = 2.4 - 1.5 * k
	Lighting.OutdoorAmbient = Color3.fromHex("8C8296"):Lerp(Color3.fromHex("5F6E68"), k)
end

return Road
