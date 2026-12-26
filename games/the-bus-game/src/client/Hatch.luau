--!strict
--!native
--[[ Hatch: what one sees at the round door at the back (the rules: Shared/Sim/Hatch). Somebody who comes after the bus and the rope to
it, wind, rain and paper when it stays open, and under water the lock: a short tunnel with a second door, for whoever swims home.
  Hatch.new(kit, bus) -> hatch
  hatch:open(on), hatch:turn(k)        the door itself; k = 0 to 1 how far the wheel is turned
  hatch:comes(f, floats)               this figure runs behind the bus, or sits in its tub
  hatch:rope()  hatch:pull(k)          it holds the rope; so far it is pulled in
  hatch:board() -> f?                  it is at the step. Whoever asks takes the figure over
  hatch:gone()                         too slow: it stays behind
  hatch:lock(on)                       the tunnel is there, on trips that dive. The first time it is carved, that yields
  hatch:leave(f, way, done)            out through the lock; way = from its seat to the last row
  hatch:step(dt, speed, water)         water = the module of the lake, for bubbles ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(script.Parent.Kit.Mesh)
local Carve = require(script.Parent.Road.Kit.Carve)
local Art = require(script.Parent.Bus.Inside.Art)

local Hatch = {}
Hatch.__index = Hatch
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local C = Art.colour

local BACK: Vector3 = BusPlan.BACK_LOCK.Position
local G: number = BusPlan.GROUND
local WATER = BusPlan.WATER_Y.boat
local FAR, NEAR, STEP = 15, 11, 3.4 -- studs behind the back wall: running, with the rope in its paws, and at the step
local COIL = BusPlan.ROPE -- where the rope hangs
local HOLD = v3(0.7, 2.9, 22.4) -- and from where it runs out through the hatch
local ROPE = 14 -- pieces
local PAPER, DROPS = 7, 12
-- the tunnel of the lock, between its two doors
local Z0, Z1 = 21.7, 23.6
local WIDE, ROUND = 1.86, 0.52 -- half as wide, and half the straight part of its sides: the hatch is a bit higher than wide
Hatch.OUT = { v3(0, -0.6, 28), v3(13.6, -0.6, 27), v3(15, -1.2, 2) } -- round the corner of the bus and along its side
Hatch.SWIM = 15

export type Hatch = any

local function outline(r: number, z: number, i: number): Vector3
	local t = i / 32 * 2 * pi
	local up = if math.abs(sin(t)) < 1e-3 then 0 else math.sign(sin(t)) * ROUND
	return v3(cos(t) * r, 2.45 + sin(t) * r + up, z)
end
-- a band between two of these lines, seen from the side `out` points to
local function band(b: Mesh.Builder, r0: number, z0: number, r1: number, z1: number, col: Color3, way: number)
	local a, c = {}, {}
	for i = 1, 32 do
		a[i] = b:vert(outline(r0, z0, i), col)
		c[i] = b:vert(outline(r1, z1, i), col)
	end
	for i = 1, 32 do
		local k = i % 32 + 1
		local out = if z0 == z1 then v3(0, 0, way) else (outline(1, 0, i) - v3(0, 2.45, 0)) * way
		Carve.face(b, a[i], a[k], c[k], c[i], out)
	end
end
local function frame(b: Mesh.Builder, r0: number, r1: number, z0: number, z1: number, col: Color3)
	band(b, r1, z0, r1, z1, col, 1)
	band(b, r0, z0, r0, z1, col, -1)
	band(b, r0, z0, r1, z0, col, -1)
	band(b, r0, z1, r1, z1, col, 1)
end
function Hatch.tunnel(): Mesh.Builder
	local b = Mesh.new()
	frame(b, WIDE, WIDE + 0.2, Z0, Z1, C.teal)
	-- a wooden rim at the inner end, rubber where the door closes, and a foot so that it stands on the floor
	frame(b, WIDE - 0.04, WIDE + 0.32, Z0 - 0.12, Z0 + 0.16, C.honey)
	b:box(v3(3, 0.3, Z1 - Z0 - 0.1), 0.06, cf(0, 0.12, (Z0 + Z1) / 2), C.oak)
	b:shade({ low = 0.8, high = 1.06, under = 0.2, grain = 0.05 })
	return b
end
-- hinge at the origin: it covers +X, its inside looks to -Z
function Hatch.door(): Mesh.Builder
	local b = Mesh.new()
	frame(b, WIDE - 0.42, WIDE - 0.03, -0.1, 0.1, C.coat)
	for i, p in b.p do
		b.p[i] = p + v3(WIDE, 0, 0)
	end
	for _, y in { 1.6, 3.3 } do
		b:box(v3(0.5, 0.26, 0.12), 0.04, cf(0.12, y, -0.12), C.honey)
	end
	b:tube({
		v3(WIDE * 2 - 0.3, 2.1, -0.1),
		v3(WIDE * 2 - 0.3, 2.2, -0.3),
		v3(WIDE * 2 - 0.3, 2.8, -0.3),
		v3(WIDE * 2 - 0.3, 2.9, -0.1),
	}, 0.06, 6, C.coral)
	b:shade({ low = 0.86, high = 1.05, under = 0.15, grain = 0.04 })
	return b
end
local function pane(): Mesh.Builder
	local b = Mesh.new()
	local mid = b:vert(v3(WIDE, 2.45, 0), Color3.new(1, 1, 1))
	local ring = {}
	for i = 1, 32 do
		ring[i] = b:vert(outline(WIDE - 0.4, 0, i) + v3(WIDE, 0, 0), Color3.new(1, 1, 1))
	end
	for i = 1, 32 do
		b:tri(mid, ring[i], ring[i % 32 + 1])
	end
	return b
end
-- the wash tub it paddles in where the streets are flooded: staves, two hoops, two ears
function Hatch.tub(): Mesh.Builder
	local b = Mesh.new()
	for i = 0, 17 do
		local a = i / 18 * 2 * pi
		b:box(
			v3(0.56, 1.35, 0.14),
			0.04,
			ang(0, -a, 0) * cf(0, 0.55, -1.5) * ang(0.12, 0, 0),
			if i % 2 == 0 then C.honey else C.honey:Lerp(C.oak, 0.35)
		)
	end
	b:lathe({ Vector2.new(1.46, 0), Vector2.new(1.4, 0.12), Vector2.new(0, 0.12) }, 24, cf(0, 0, 0), C.oak)
	for _, q in { { 0.25, 1.6 }, { 0.92, 1.68 } } do
		local hoop = {}
		for i = 0, 24 do
			hoop[i + 1] = v3(cos(i / 12 * pi) * q[2], q[1], sin(i / 12 * pi) * q[2])
		end
		b:tube(hoop, 0.06, 6, C.teal)
	end
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve({ v3(s * 1.62, 0.95, -0.35), v3(s * 1.86, 1.3, 0), v3(s * 1.62, 0.95, 0.35) }, 4),
			0.07,
			6,
			C.oak
		)
	end
	b:shade({ low = 0.8, high = 1.06, under = 0.2, grain = 0.08 })
	return b
end

function Hatch.new(kit: any, bus: any): Hatch
	local folder = Instance.new("Folder")
	folder.Name = "Hatch"
	folder.Parent = kit.parent
	return setmetatable({
		kit = kit,
		bus = bus,
		folder = folder,
		t = 0,
		on = false, -- somebody has opened it
		windy = 0,
		run = nil :: any, -- who comes: { f, gap, want, k, floats, tub }
		rods = {} :: { Part },
		bits = {} :: { any },
		wait = {} :: { any }, -- in front of the lock
		within = {} :: { any },
		phase = "idle",
		at = 0,
		inner = 0,
		innerWant = 0,
		made = nil :: any,
		making = false,
	}, Hatch)
end

function Hatch.open(self: Hatch, on: boolean)
	if self.on ~= on then
		self.on = on
		self.kit.sound(if on then "door_creak" else "door_land", BACK)
	end
	self.bus:hatch(if on then 1 else 0)
	self.bus:hatchTurn(0)
end
function Hatch.turn(self: Hatch, k: number)
	self.bus:hatchTurn(k)
end

-- ---------------------------------------------------------------- somebody has missed the bus
local function hideRope(self: Hatch)
	for _, p in self.rods do
		p.Transparency = 1
	end
	self.ropeAt = nil
end
function Hatch.comes(self: Hatch, f: any, floats: boolean)
	if self.run then
		self.run.f:destroy()
		if self.run.tub then
			self.run.tub:Destroy()
		end
	end
	local run: any = { f = f, gap = 46, want = FAR, floats = floats, knock = 0 }
	self.run = run
	if floats then
		task.spawn(function()
			local tub = Hatch.tub():build({ smooth = 40, name = "Tub" })
			if tub and self.run == run then
				tub.Parent = self.folder
				run.tub = tub
			end
		end)
	end
end
function Hatch.rope(self: Hatch)
	if #self.rods == 0 then
		for i = 1, ROPE do
			local p = Carve.part(self.folder, v3(1, 0.17, 0.17), cf(COIL), C.cream)
			p.Shape = Enum.PartType.Cylinder
			p.CastShadow = false
			p.Name = "Rope"
			self.rods[i] = p
		end
	end
	for _, p in self.rods do
		p.Transparency = 0
	end
	self.ropeAt = 0
	if self.run then
		self.run.want = NEAR
		self.run.k = 0
	end
	self.kit.sound("rope", BACK)
end
function Hatch.pull(self: Hatch, k: number)
	if self.run and self.run.k then
		self.run.want = NEAR + (STEP - NEAR) * clamp(k, 0, 1)
	end
end
function Hatch.board(self: Hatch): any
	local run = self.run
	self.run = nil
	hideRope(self)
	if not run then
		return nil
	end
	if run.tub then
		-- it floats away behind
		self.empty = { tub = run.tub, z = run.z or BACK.Z + STEP, x = 0 }
	end
	return run.f
end
function Hatch.gone(self: Hatch)
	hideRope(self)
	if self.run then
		self.run.want, self.run.away = 90, true
		self.run.f:wave(3)
	end
end
function Hatch.clear(self: Hatch)
	hideRope(self)
	local run = self.run
	self.run = nil
	if run then
		run.f:destroy()
		if run.tub then
			run.tub:Destroy()
		end
	end
	self.on = false
	self.bus:hatch(0)
	self.bus:hatchTurn(0)
end

local function stepRun(self: Hatch, dt: number, speed: number)
	local run = self.run
	if run then
		local fast = if run.away then speed * 0.45 + 6 elseif run.k then 5 else 17
		run.gap += clamp(run.want - run.gap, -fast * dt, fast * dt)
		-- somebody who runs is never quite as fast as the bus
		local z = BACK.Z + run.gap + (if run.away then 0 else sin(self.t * 1.7) * (if run.k then 0.25 else 0.9))
		run.z = z
		local x = sin(self.t * 0.9) * (if run.k then 0.15 else 0.5)
		local f = run.f
		if run.floats then
			local y = WATER - 0.35 + sin(self.t * 2.3) * 0.1
			local at = cf(x, y, z) * ang(sin(self.t * 1.9) * 0.05, sin(self.t * 0.8) * 0.12, sin(self.t * 2.1) * 0.06)
			if run.tub then
				run.tub.CFrame = at * cf(run.tub:GetAttribute("Offset") :: Vector3)
			end
			f.todo = {}
			f.root = at * cf(0, 0.14, 0)
		else
			-- the street runs away under its feet: every frame it walks towards the bus and is put back
			f.todo = {
				{
					kind = "walk",
					points = { v3(x, G, z - 60) },
					speed = if speed < 4 then 5 else BusPlan.KID_RUN * 1.25,
				},
			}
			f.index = 1
			f.root = cf(x, G, z)
		end
		if self.t > run.knock and not run.away then
			run.knock = self.t + 3.4
			f:wave(1.6)
			if not self.on then
				self.kit.sound("knock", BACK)
			end
		end
		f:step(dt)
		if run.away and run.gap > 80 then
			self.run = nil
			f:destroy()
			if run.tub then
				run.tub:Destroy()
			end
		end
	end
	local empty = self.empty
	if empty then
		empty.z += (speed * 0.6 + 3) * dt
		empty.tub.CFrame = cf(empty.x, WATER - 0.25, empty.z)
			* ang(0, self.t * 0.5, 0.05)
			* cf(empty.tub:GetAttribute("Offset") :: Vector3)
		if empty.z > 130 then
			empty.tub:Destroy()
			self.empty = nil
		end
	end
	if self.ropeAt and self.run then
		self.ropeAt += dt
		local k = clamp(self.ropeAt / 0.45, 0, 1)
		local f = self.run.f
		local a = HOLD
		local b = COIL:Lerp((f.root * cf(0, 1.55, -0.75)).Position, k)
		local tight = if self.run.want < NEAR then 0.25 else 1
		local sag = (1.1 * k + (1 - k) * -2.2) * tight
		local last = a
		for i, p in self.rods do
			local t = i / ROPE
			local q = a:Lerp(b, t) - v3(0, sin(t * pi) * sag, 0)
			local d = q - last
			p.Size = v3(math.max(d.Magnitude + 0.05, 0.1), 0.17, 0.17)
			p.CFrame = CFrame.lookAt((q + last) / 2, q + v3(0, 0, 1e-4)) * ang(0, pi / 2, 0)
			last = q
		end
	end
end

-- ---------------------------------------------------------------- it stands open: rain and somebody's papers
local function weather(self: Hatch, dt: number, speed: number)
	local want = if self.on and speed > 8 then 1 else 0
	self.windy += clamp(want - self.windy, -dt * 1.5, dt * 1.2)
	if self.windy <= 0 then
		if self.blown then
			self.blown = false
			for _, b in self.bits do
				b.part.Transparency = 1
			end
		end
		return
	end
	if #self.bits == 0 then
		for i = 1, PAPER + DROPS do
			local paper = i <= PAPER
			local p = Carve.part(
				self.folder,
				if paper then v3(0.36, 0.02, 0.48) else v3(0.05, 0.05, 0.8),
				cf(BACK),
				if paper then C.cream else Color3.fromRGB(190, 212, 236)
			)
			p.CastShadow = false
			p.Name = if paper then "Page" else "Rain"
			self.bits[i] = { part = p, paper = paper, k = i * 0.37 % 1, x = 0, y = 0, turn = i }
		end
	end
	self.blown = true
	for i, b in self.bits do
		b.k += dt / (if b.paper then 2.6 + i * 0.13 else 0.42)
		if b.k >= 1 then
			b.k %= 1
			b.x, b.y = (math.random() - 0.5) * 2.8, 1.2 + math.random() * 3
		end
		local k = b.k
		if b.paper then
			-- up from the shelf at the back, down the aisle, and under a bench
			local z = 22.4 - k * 15
			local y = b.y * (1 - k) + sin(k * pi) * 3.4 + sin(self.t * 5 + b.turn) * 0.25
			local x = b.x + sin(self.t * 1.6 + b.turn * 2) * 0.9
			b.part.CFrame = cf(x, math.max(y, 0.12), z)
				* ang(sin(self.t * 4 + b.turn) * 0.9, self.t * 1.3 + b.turn, sin(self.t * 3.1 + b.turn) * 0.8)
			b.part.Transparency = 1 - self.windy * math.min(1, k * 8, (1 - k) * 8)
		else
			b.part.CFrame = cf(b.x, b.y - k * 1.9, 24.4 - k * 3.6) * ang(0.48, 0, 0)
			b.part.Transparency = 1 - 0.55 * self.windy
		end
	end
end

-- ---------------------------------------------------------------- under water: a lock with two doors
function Hatch.lock(self: Hatch, on: boolean)
	if on and not self.made and not self.making then
		self.making = true
		local group = Instance.new("Model")
		group.Name = "Lock"
		local tunnel = Art.loose(Hatch.tunnel(), group, "Tunnel", { smooth = 50 })
		local door = Art.loose(Hatch.door(), group, "InnerDoor", { smooth = 45 })
		local glass = Art.loose(pane(), group, "InnerGlass", { smooth = 80 })
		if tunnel then
			tunnel.part.CFrame = tunnel.off
		end
		if glass then
			glass.part.Color, glass.part.Transparency = Color3.fromRGB(196, 232, 236), 0.8
			glass.part.CastShadow = false
			(glass.part :: any).DoubleSided = true
		end
		-- nobody walks through it. Only here: it is only drawn here
		local solid = Carve.part(group, v3(4.2, 5, Z1 - Z0 + 0.1), cf(0, 2.5, (Z0 + Z1) / 2), C.teal)
		solid.Transparency, solid.CanCollide, solid.CastShadow = 1, true, false
		self.made = { group = group, door = door, glass = glass }
		self.making = false
		self.innerLook = nil
	end
	if self.made then
		self.made.group.Parent = if on then self.folder else nil
	end
end
local function innerLook(self: Hatch)
	local made = self.made
	if not made or self.innerLook == self.inner then
		return
	end
	self.innerLook = self.inner
	local at = cf(-WIDE, 0, Z0) * ang(0, self.inner * 1.75, 0)
	for _, x in { made.door, made.glass } do
		if x then
			x.part.CFrame = at * x.off
		end
	end
end
function Hatch.leave(self: Hatch, f: any, way: { Vector3 }, done: () -> ())
	local one: any = { f = f, done = done }
	local side = if #self.wait % 2 == 0 then -0.75 else 0.75
	table.insert(way, v3(side, 0, Z0 - 2 - #self.wait * 0.8))
	f:walk(way, function()
		if not one.out then
			one.here = true
		end
	end, BusPlan.KID_RUN)
	table.insert(self.wait, one)
end
local function swim(one: any)
	if one.out then
		return
	end
	one.out = true
	local f = one.f
	if f.gone then
		one.done()
		return
	end
	f.todo = {}
	f.at, f.index, f.seat, f.s = 0, 1, nil, 0
	f:want("aloft")
	f:walk(table.clone(Hatch.OUT), function()
		f:want(nil)
		one.done()
	end, Hatch.SWIM)
end
local function stepLock(self: Hatch, dt: number, speed: number, water: any)
	self.inner += clamp(self.innerWant - self.inner, -dt * 3.2, dt * 3.2)
	innerLook(self)
	if self.phase == "idle" and #self.wait == 0 then
		return
	end
	local deep = water and water.deep
	self.at += dt
	if speed > 3 and (#self.wait > 0 or #self.within > 0) then
		-- the bus goes: whoever is still on its way is out at once
		for _, list in { self.within, self.wait } do
			for _, one in list do
				if not one.out then
					one.out = true
					one.done()
				end
			end
		end
		self.wait, self.within = {}, {}
		self.phase, self.innerWant = "idle", 0
		self.bus:hatch(0)
		return
	end
	local function go(name: string)
		self.phase, self.at = name, 0
	end
	if self.phase == "idle" then
		for _, one in self.wait do
			if one.here then
				self.innerWant = 1
				self.kit.sound("door_creak", BACK)
				go("in")
				break
			end
		end
	elseif self.phase == "in" and self.at > 0.3 and #self.within == 0 then
		for i = #self.wait, 1, -1 do
			if self.wait[i].here and #self.within < 2 then
				table.insert(self.within, table.remove(self.wait, i))
			end
		end
		for i, one in self.within do
			one.f:walk(
				{ v3(if #self.within == 1 then 0 elseif i == 1 then -0.72 else 0.72, 0.28, 22.7) },
				nil,
				BusPlan.KID_RUN
			)
		end
	elseif self.phase == "in" and self.at > 1 then
		self.innerWant = 0
		self.kit.sound("door_land", BACK)
		go("fills")
	elseif self.phase == "fills" and self.at > 0.35 then
		self.kit.sound("trouble_bubble", BACK)
		if deep then
			deep:burst(v3(0, 1, 22.7), 9, 1.8)
		end
		go("full")
	elseif self.phase == "full" and self.at > 0.55 then
		self.bus:hatch(1)
		if deep then
			deep:burst(v3(0, 2, 25), 12, 2.6)
		end
		go("out")
	elseif self.phase == "out" and self.at > 0.3 and #self.within > 0 then
		for _, one in self.within do
			swim(one)
		end
		self.within = {}
	elseif self.phase == "out" and self.at > 1.1 then
		self.bus:hatch(0)
		go("shut")
	elseif self.phase == "shut" and self.at > 0.35 then
		go("idle")
	end
end

function Hatch.step(self: Hatch, dt: number, speed: number, water: any)
	dt = math.min(dt, 0.1)
	self.t += dt
	stepRun(self, dt, speed)
	weather(self, dt, speed)
	if self.made then
		stepLock(self, dt, speed, water)
	end
end

return Hatch
