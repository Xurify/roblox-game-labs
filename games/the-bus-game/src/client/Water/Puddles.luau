--!strict
--!native
--[[ Puddles: the water is coming. On trip 1 the streets are dry; every trip it stands a little higher in the gutters, and on
trip 5 the wheels go through it nearly all the time. Only on roads that have no puddles of their own. ]]
local Road = script.Parent.Parent.Road
local Mesh = require(Road.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Look = require(Road.Look)

local Puddles = {}
Puddles.__index = Puddles
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local EVERY, AHEAD, BEHIND = 17, 260, 60
local COUNT = (AHEAD + BEHIND) // EVERY + 1
local HERE: { [string]: Color3 } = { HILL = Color3.fromRGB(132, 104, 120) }
local GREY = Color3.fromRGB(120, 140, 138)

function Puddles.new(parent: Instance): any
	local folder = Instance.new("Folder")
	folder.Name = "Puddles"
	folder.Parent = parent
	local self: any = setmetatable({ folder = folder, list = {}, on = false, splash = nil, last = 0 }, Puddles)
	local shapes: { MeshPart } = {}
	for k = 1, 3 do
		local b = Mesh.new()
		local rng = Random.new(k * 31)
		local mid = b:vert(Vector3.zero, Color3.new(1, 1, 1))
		local ring = {}
		local n = 72
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			local x, z = math.cos(a), math.sin(a)
			local r = 1 + math.noise(x * 1.4 + k * 5, z * 1.4, 2) * 0.75 + math.noise(x * 4 + k, z * 4, 7) * 0.2
			ring[i + 1] = b:vert(v3(x * r * 2.7, 0, z * r * rng:NextNumber(5, 5.06)), Color3.new(0.9, 0.9, 0.9))
		end
		for i = 1, n do
			Carve.tri(b, mid, ring[i], ring[i % n + 1], Vector3.yAxis)
		end
		local p = b:build({ smooth = 180, name = "Puddle", reflectance = 0.6 })
		if p then
			p.CastShadow = false
			shapes[k] = p
		end
	end
	if #shapes == 3 then
		for i = 1, COUNT do
			local p = shapes[i % 3 + 1]:Clone()
			p.CFrame = cf(0, -900, 0)
			p.Parent = folder
			self.list[i] = p
		end
	end
	local p = Carve.part(folder, v3(1.4, 0.2, 3), cf(0, -900, 0), Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CastShadow = false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(236, 240, 242))
	e.LightInfluence = 0.9
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.9) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Speed = NumberRange.new(9, 15)
	e.SpreadAngle = Vector2.new(20, 20)
	e.Acceleration = v3(0, -30, 10)
	e.Lifetime = NumberRange.new(0.4, 0.75)
	e.Rate = 0
	e.Parent = p
	self.splash = e
	return self
end

-- wet: 0 to 1. Returns true when a wheel went through one just now
function Puddles.step(self: any, road: any, wet: number): boolean
	local scene = road.scene
	local color = scene and HERE[scene.land.name]
	local on = wet > 0.01 and color ~= nil
	if on ~= self.on then
		self.on = on
		self.folder.Parent = if on then self.folder.Parent or road.folder else nil
	end
	if not on or not self.list[1] then
		return false
	end
	local d = road.from + road.distance
	local frame = cf(0, road.sink, 0) * road.frame
	local hit = false
	local first = math.ceil((d - BEHIND) / EVERY)
	local tone = (color :: Color3):Lerp(GREY, Look.gloom)
	for k = 0, COUNT - 1 do
		local i = first + k
		local p = self.list[i % COUNT + 1]
		local dice = math.noise(i * 7.31, scene.seed * 0.13, 1.5) + 0.5
		if dice < wet * 0.95 then
			local side = if (i * 7 + scene.seed) % 5 < 3 then 1 else -1
			local x = side * (11 - wet * 2.6 - (dice * 37 % 1) * 1.6)
			local s = i * EVERY + (dice * 91 % 1) * 6
			p.CFrame = frame * scene.path:pose(s) * cf(x, -1.71 + wet * 0.1, 0) * ang(0, (i % 2) * math.pi, 0)
			p.Color = tone
			-- a wheel stands 7.5 beside the middle, at z -13 and 15
			local at = p.Position
			if
				math.abs(at.Z + 13) < 3
				and math.abs(math.abs(at.X) - 7.5) < 3.4
				and i ~= self.last
				and road.speed > 12
			then
				self.last = i
				hit = true
				local e = self.splash
				local x0 = if at.X > 0 then 9.6 else -9.6
				e.Parent.CFrame = cf(x0, -1.4, -13) * ang(0, 0, if x0 > 0 then -0.7 else 0.7)
				e:Emit(26)
			end
		else
			p.CFrame = cf(0, -900, 0)
		end
	end
	return hit
end

return Puddles
