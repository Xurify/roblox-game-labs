--!strict
--!native
--[[ Water: the river, the lake and what they do to the bus. The bus never moves up or down; the water comes to it.
  local w = Water.new(kit, bus, road)
  w:set(water, seconds)   "dry" "boat" "roofs" "dive": the surface goes to BusPlan.WATER_Y
  w:flood(k)              0 to 1: how wet the streets are
  w:leak(n, on)           water comes in at BusPlan.LEAKS[n]
  w:waves(k)              0 calm to 1 the storm throws spray over the roof
  w:step(dt)              once a frame
A landscape that has its own water (Road/River) says with land.surface(road) where it stands and how much the bus swims. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any
local Road = script.Parent.Road
local Carve = require(Road.Kit.Carve)
local Look = require(Road.Look)
local Pictures = require(script.Pictures)
local Foam = require(script.Foam)
local Puddles = require(script.Puddles)
local Mesh = require(Road.Kit.Mesh)

local Water = {}
Water.__index = Water

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local clamp, sin = math.clamp, math.sin
local DOWN = -40 -- where it waits while everything is dry
local TILE = 128 -- the waves repeat after so many studs
local NEAR = 512
local DEEP, STORM = c(30, 62, 80), c(28, 46, 50)
local LACE = 74

export type Water = any

local function flat(parent: Instance, name: string, size: Vector3): Part
	local p = Carve.part(parent, size, cf(0, DOWN, 0), DEEP)
	p.Name = name
	p.CastShadow = false
	return p
end

local function height(x: number, z: number): number
	local u, v = x / TILE * math.pi * 2, z / TILE * math.pi * 2
	return sin(u + v * 2) * 0.24 + sin(u * 3 - v * 2 + 1) * 0.13 + sin(v * 5 + u * 2) * 0.08
end

function Water.new(kit: any, bus: any, road: any): any
	local folder = Instance.new("Folder")
	folder.Name = "Water"
	folder.Parent = kit.parent
	local self: any = setmetatable({
		kit = kit,
		bus = bus,
		road = road,
		folder = folder,
		y = DOWN,
		from = DOWN,
		to = DOWN,
		t = 1,
		long = 1,
		wild = 0,
		wet = 0,
		wildNow = 0,
		time = 0,
		drift = 0,
		on = true,
		leaks = {},
		land = nil,
		swims = 0,
		lapAt = 0,
		ford = false,
		pops = 0,
	}, Water)
	-- the river to the horizon, and round the bus a piece with real waves in it
	self.far = flat(folder, "Far", v3(2048, 1, 2048))
	self.far.Reflectance = 0.42
	self.lacePart = flat(folder, "Lace", v3(900, 0.05, 900))
	self.lacePart.Transparency = 1
	task.spawn(function()
		local b = Mesh.new()
		b:sheet(NEAR, NEAR, 64, 64, function(x: number, z: number): (number, Color3?)
			local edge = clamp((NEAR / 2 - math.max(math.abs(x), math.abs(z))) / 60, 0, 1)
			local h = height(x, z)
			return h * edge + 0.04, Color3.new(1, 1, 1)
		end)
		local near = b:build({ smooth = 180, uv = TILE / 4, name = "Near" })
		if near then
			near.CastShadow = false
			near.Color = DEEP
			near.CFrame = cf(0, DOWN, 0)
			near.Parent = folder
			self.near = near
			self.nearOffset = near:GetAttribute("Offset") :: Vector3
			local slopes, wet = Pictures.slopes(1.5), Pictures.plain(0.12)
			local ok = pcall(function()
				local s = Instance.new("SurfaceAppearance") :: any
				s.NormalMapContent = slopes
				s.RoughnessMapContent = wet
				s.Parent = near
				self.skin = s
			end)
			if not ok or not slopes then
				near.Reflectance = 0.42
			end
		end
		self.lace = Carve.tiles(self.lacePart, Enum.NormalId.Top, Pictures.lace(), LACE, c(236, 244, 246))
		self.lace2 = Carve.tiles(
			self.lacePart,
			Enum.NormalId.Top,
			(self.lace and (self.lace :: any).ColorMapContent),
			LACE * 1.7,
			c(214, 230, 238)
		)
		if self.lace then
			self.lace.Transparency, self.lace2.Transparency = 0.58, 0.8
		end
		self.puddles = Puddles.new(kit.parent)
		self.foam = Foam.new(folder, bus, (self.lace and (self.lace :: any).ColorMapContent))
	end)
	return self
end

function Water.set(self: any, water: string, seconds: number)
	self.from = if self.y <= DOWN + 1 then -12 else self.y
	self.to = if water == "dry" then -12 else (BusPlan.WATER_Y :: any)[water]
	self.t, self.long = 0, math.max(seconds, 0.01)
	if seconds < 0.05 then
		self.t = 1
	end
end
function Water.flood(self: any, k: number)
	self.wet = clamp(k, 0, 1)
end
function Water.waves(self: any, k: number)
	self.wild = clamp(k, 0, 1)
end
function Water.leak(self: any, n: number, on: boolean)
	local at = BusPlan.LEAKS[n]
	local old = self.leaks[n]
	if on and not old and at then
		local p = Carve.part(self.folder, Vector3.one * 0.3, CFrame.lookAt(at, v3(0, at.Y, at.Z)), Color3.new(1, 1, 1))
		p.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(c(206, 232, 240))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0.5) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		e.EmissionDirection = Enum.NormalId.Front
		e.Speed = NumberRange.new(5, 7)
		e.SpreadAngle = Vector2.new(9, 9)
		e.Acceleration = v3(0, -16, 0)
		e.Lifetime = NumberRange.new(0.4, 0.6)
		e.Rate = 40
		e.Parent = p
		self.leaks[n] = p
	elseif not on and old then
		old:Destroy()
		self.leaks[n] = nil
	end
end

function Water.step(self: any, dt: number)
	dt = math.min(dt, 0.1)
	self.time += dt
	local t = self.time
	if self.t < 1 then
		self.t = math.min(1, self.t + dt / self.long)
		local k = self.t * self.t * (3 - 2 * self.t)
		self.y = self.from + (self.to - self.from) * k
		if self.t >= 1 and self.to <= -12 then
			self.y = DOWN
		end
	end
	local road = self.road
	local scene = road.scene
	local land = scene and scene.land
	if land ~= self.land then
		local old: any = self.land
		self.land = land
		if old and old.leave then
			(old.leave :: any)(road)
		end
	end
	local y, swims = self.y, self.bus.afloat or 0
	if land and land.surface then
		y, swims = (land.surface :: any)(road)
	end
	self.swims = swims
	if self.puddles and self.puddles:step(road, if swims > 0 then 0 else self.wet) then
		self.kit.sound("water_puddle", v3(8, -1.5, -13))
	end
	local on = y > DOWN + 1
	if on ~= self.on then
		self.on = on
		self.folder.Parent = if on then self.kit.parent else nil
	end
	if not on then
		return
	end
	self.wildNow += (self.wild - self.wildNow) * (1 - math.exp(-dt * 1.5))
	-- the map under the bus: where the waves are
	local frame: CFrame = road.frame or CFrame.identity
	local look = frame.LookVector
	local yaw = ang(0, math.atan2(-look.X, -look.Z), 0)
	local here = frame:Inverse().Position
	self.drift += dt * 2.6
	local x, z = here.X + self.drift * 0.4, here.Z + self.drift
	local sx, sz = x % TILE, z % TILE
	local color = DEEP:Lerp(STORM, Look.gloom)
	self.far.CFrame = cf(0, y - 0.72, 0)
	self.far.Color = color
	local near = self.near
	if near then
		near.CFrame = cf(0, y, 0) * yaw * cf(-(sx - TILE / 2), 0, -(sz - TILE / 2)) * cf(self.nearOffset)
		near.Color = color
	end
	local lace, lace2 = self.lace, self.lace2
	if lace then
		self.lacePart.CFrame = cf(0, y + 0.22, 0) * yaw
		lace.OffsetStudsU, lace.OffsetStudsV = -here.X % LACE, -(here.Z + self.drift * 0.3) % LACE
		lace2.OffsetStudsU, lace2.OffsetStudsV = (-here.X + t * 0.8) % (LACE * 1.7), -here.Z % (LACE * 1.7)
	end
	if self.foam then
		self.foam:step(dt, y, swims, road.speed or 0, yaw, land and land.sun, self.wildNow, 1 - Look.gloom)
	end
	-- what one hears
	local kit = self.kit
	local ford = y > -2.2 and swims < 0.05 and (road.speed or 0) > 4
	if ford and not self.ford then
		kit.sound("water_ford", v3(0, -1, -14))
	end
	self.ford = ford
	if swims > 0.6 and t > self.lapAt then
		self.lapAt = t + 2.4 + (math.noise(t, 4.4) + 0.5) * 2.6
		kit.sound("water_lap", v3(if math.noise(t, 9.1) > 0 then 9 else -9, -2, math.noise(t, 1.7) * 30))
	end
	-- the beads of the life belt swell one after the other
	local pops = self.bus.pops or 0
	if pops ~= self.pops then
		self.pops = pops
		self.kit.sound("water_float", v3(0, -2, 0))
	end
end

return Water
