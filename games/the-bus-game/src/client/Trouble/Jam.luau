--!strict
--!native
--[[ Jam: the door hangs half open, because in the storm something was squeezed into it: a school bag that somebody has packed for a
month, or a swimming ring with a duck's head. One pushes outside, one pulls inside, it stretches, squeaks, moves a finger's
breadth. Then it gives way all at once, flies over somebody's head into the bus, and the door swings as if nothing had been.
  Jam.new(kit, box, seed) -> t: set(done, busy, pair), leave(), step(dt, frame), destroy() ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Paints = require(script.Parent.Parent.Bus.Paints)
local Fx = require(script.Parent.Fx)
local Props = require(script.Parent.Props)
local Tools = require(script.Parent.Tools)
local Hurt = require(script.Parent.Hurt)

local Jam = {}
Jam.__index = Jam
local v3, v2, cf, ang, c = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local C = Paints.colour
type B = Mesh.Builder

local SPOT = cf(9.15, 0.05, -14.62) -- the gap between the folded door and its post
local HINGE = v3(9.3, 8.4, -18.3)
local REST = cf(4.4, 0, -19.6) * ang(0, 1.9, 0) -- on the floor beside the dashboard
local STEPS = 8

local function carrots(b: B, at: CFrame, n: number)
	for i = 1, n do
		local o = at * cf((i - (n + 1) / 2) * 0.42, 0, (i % 2) * 0.16) * ang(0.1 * i, 0, 0.24 * ((n + 1) / 2 - i))
		b:lathe({ v2(0.05, -0.6), v2(0.17, 0.1), v2(0.18, 0.24), v2(0.1, 0.32), v2(0, 0.33) }, 9, o, c(238, 126, 46))
		for k = -1, 1 do
			b:tube({ o * v3(0, 0.28, 0), o * v3(k * 0.1, 0.5, 0.03), o * v3(k * 0.26, 0.72, 0.02) }, function(t)
				return 0.05 - t * 0.03
			end, 5, c(110, 158, 74))
		end
	end
end
-- the bag. stuck = squeezed narrow in the middle, thick on both sides. It looks along +X
local function bag(stuck: boolean): B
	local b = Mesh.new()
	local leather, flap = c(176, 96, 58), c(204, 126, 72)
	local rings, cols = {}, {}
	for i = 0, 12 do
		local q = i / 12 * 2 - 1
		local near = 1 - math.abs(q)
		local round = math.min(1, near * 3.2 + 0.32) ^ 0.5
		local wide = (if stuck then 2.24 + 1.1 * math.abs(q) ^ 1.6 else 2.7) * round
		local high = (if stuck then 2.5 + 0.2 * math.abs(q) else 2.1) * round
		local x = q * (if stuck then 1.5 else 0.78)
		rings[i + 1] = Mesh.ring(cf(x, high / 2 + 0.02, 0) * ang(0, -pi / 2, 0), wide, high, 22, 4)
		cols[i + 1] = leather
	end
	b:loft(rings, cols)
	local h = if stuck then 2.62 else 2.12
	local half = if stuck then 1.5 else 0.78
	for _, s in if stuck then { -1, 1 } else { 1 } do
		-- the flap hangs over the front, with a buckle and a star somebody has won
		local z = if stuck then 1.24 else 1.2
		local pts = {}
		for i = 0, 5 do
			local a = i / 5 * pi / 2
			pts[i + 1] = v3((half - 0.42 + sin(a) * 0.5) * s, h - 0.28 + cos(a) * 0.34, 0)
		end
		table.insert(pts, v3((half + 0.1) * s, h - 1.3, 0))
		for i = 1, #pts - 1 do
			local mid, long = (pts[i] + pts[i + 1]) / 2, (pts[i + 1] - pts[i]).Magnitude
			b:box(
				v3(long + 0.06, 0.12, z * 2 - i * 0.02),
				0.04,
				CFrame.lookAt(mid, pts[i + 1]) * ang(0, pi / 2, 0) * ang(pi / 2, 0, 0) * ang(-pi / 2, 0, 0),
				flap
			)
		end
		for _, side in { -0.62, 0.62 } do
			b:box(v3(0.1, 0.9, 0.24), 0.03, cf((half + 0.18) * s, h - 1.35, side), C.dark:Lerp(leather, 0.4))
			b:box(v3(0.1, 0.32, 0.36), 0.04, cf((half + 0.24) * s, h - 1.55, side), C.brass)
		end
		local star = {}
		for i = 0, 9 do
			local a = i / 10 * 2 * pi
			local r = if i % 2 == 0 then 0.3 else 0.13
			star[i + 1] = v2(sin(a) * r, cos(a) * r)
		end
		b:extrude(star, 0.08, 0.03, cf((half + 0.18) * s, h - 0.92, 0) * ang(0, -pi / 2 * s, 0), C.mustard)
	end
	carrots(b, cf(if stuck then -0.55 else -0.45, h - 0.06, 0.1) * ang(0, pi / 2, 0), 3)
	-- the handle
	local loop = {}
	for i = 0, 8 do
		local a = i / 8 * pi
		loop[i + 1] = v3(0.2, h + 0.02 + sin(a) * 0.4, cos(a) * 0.5)
	end
	b:tube(loop, 0.08, 6, C.dark:Lerp(leather, 0.4))
	b:shade({ low = 0.72, high = 1.08, under = 0.25, grain = 0.06 })
	return b
end
-- a swimming ring with a head. stuck = pressed to a tall egg
local function ring(stuck: boolean): B
	local b = Mesh.new()
	local ry, rz, fat = 1.1, 1.1, 0.46
	if stuck then
		ry, rz, fat = 1, 0.72, 0.42
	end
	local yellow = c(252, 200, 66)
	local mid = ry + fat
	local N, M = 30, 14
	local ids: { { number } } = {}
	for i = 0, N - 1 do
		local a = i / N * 2 * pi
		ids[i] = {}
		local at = v3(0, mid + sin(a) * ry, cos(a) * rz)
		local out = v3(0, sin(a) * rz, cos(a) * ry).Unit
		for k = 0, M - 1 do
			local t = k / M * 2 * pi
			-- pressed sides bulge out to both doorsides
			local wide = fat * (if stuck then 1 + 0.6 * math.abs(cos(a)) else 1)
			local p = at + out * cos(t) * fat + v3(sin(t) * wide, 0, 0)
			local band = i % 6 < 2
			ids[i][k] = b:vert(p, if band then C.coral else yellow)
		end
	end
	for i = 0, N - 1 do
		for k = 0, M - 1 do
			local j, l = (i + 1) % N, (k + 1) % M
			b:quad(ids[i][k], ids[j][k], ids[j][l], ids[i][l])
		end
	end
	-- neck and head look out of the door, a little offended
	local top = v3(0.05, mid * 2 - 0.25, 0)
	b:tube(Mesh.curve({ top, top + v3(0.12, 0.3, 0), top + v3(0.3, 0.55, 0) }, 4), function(t)
		return 0.36 - t * 0.06
	end, 12, yellow)
	local head = cf(top + v3(0.4, 0.8, 0))
	b:blob(v3(0.56, 0.53, 0.55), 2, head, yellow)
	-- a flat bill, a little open
	b:blob(v3(0.36, 0.09, 0.32), 2, head * cf(0.62, -0.08, 0) * ang(0, 0, 0.12), c(236, 120, 44))
	b:blob(v3(0.28, 0.06, 0.25), 1, head * cf(0.56, -0.22, 0) * ang(0, 0, -0.14), c(200, 86, 36))
	for _, s in { -1, 1 } do
		b:blob(v3(0.05, 0.13, 0.11), 1, head * cf(0.46, 0.15, 0.24 * s), c(38, 30, 40))
		b:blob(v3(0.03, 0.04, 0.035), 1, head * cf(0.505, 0.2, 0.22 * s), c(255, 250, 240))
		b:box(v3(0.06, 0.05, 0.22), 0.02, head * cf(0.44, 0.36, 0.24 * s) * ang(0.3 * s, 0, 0), c(176, 112, 40))
	end
	-- the plug to blow it up
	b:lathe(
		{ v2(0.1, 0), v2(0.1, 0.16), v2(0.13, 0.18), v2(0.13, 0.26), v2(0, 0.27) },
		9,
		cf(0.2, mid + 0.1, -rz - fat + 0.05) * ang(-pi / 2, 0, 0),
		C.cream
	)
	b:shade({ low = 0.82, high = 1.05, under = 0.15, grain = 0.02 })
	return b
end

local kit: { [string]: MeshPart } = {}
local loading, loaded = false, false
function Jam.load()
	if loading then
		while not loaded do
			task.wait()
		end
		return
	end
	loading = true
	Tools.load()
	for i, make in { bag, ring } do
		for _, stuck in { true, false } do
			local name = (if stuck then "stuck" else "free") .. i
			kit[name] = make(stuck):build({
				smooth = if i == 1 then 45 else 80,
				name = name,
				reflectance = if i == 2 then 0.08 else 0,
			}) :: any
		end
	end
	loaded = true
end

function Jam.new(o: any, box: Instance, seed: number): any
	local self: any = setmetatable({}, Jam)
	self.kit, self.box, self.bus = o, box, o.bus
	self.k, self.want, self.t, self.tug, self.step_ = 0, 0, 0, 0, 0
	self.kind = seed % 2 + 1
	self.props = Props.new(box)
	task.spawn(function()
		Jam.load()
		Fx.load()
		if not self.gone then
			local p = self.props
			self.stuck = p:add(kit["stuck" .. self.kind], SPOT, true)
			self.free = p:add(kit["free" .. self.kind], SPOT, true)
			self.free.hidden = true
			self.lamp = Tools.light(p, cf(12.2, -1.5, -12.4))
			self.built = true
		end
	end)
	return self
end
function Jam.snd(self: any, name: string, at: Vector3, k: number?)
	self.kit.sound(name, at, k)
end
function Jam.set(self: any, done: number, busy: boolean, pair: boolean)
	self.want, self.busy, self.pair = done, busy, pair
end
function Jam.step(self: any, dt: number, frame: CFrame)
	self.t += dt
	if not self.built then
		return
	end
	local p, t = self.props, self.t
	self.k += math.clamp(self.want - self.k, -1, dt * 0.24)
	local k: number = self.k
	self.lamp.step(dt, if self.left then 0 else 1)
	if not self.out then
		-- pull, pull, and every eighth of the work it gives way a little with a squeak
		self.tug += dt * (if self.busy then (if self.pair then 9 else 6.5) else 0)
		local pull = if self.busy then sin(self.tug) else sin(t * 1.4) * 0.08
		local step = math.floor(k * STEPS + 0.02)
		if step > self.step_ then
			self.step_ = step
			self.jerk = 0.35
			self:snd(if self.kind == 2 then "door_squeak" else "door_creak", SPOT.Position)
			Fx.fling(self.box, {
				n = 5,
				at = HINGE,
				speed = { 1, 4 },
				cone = 1,
				size = { 0.08, 0.18 },
				color = { c(186, 98, 54), c(226, 170, 78) },
				life = { 0.6, 1 },
				fall = 24,
				shape = "chip",
				spin = 10,
			})
		end
		self.jerk = math.max(0, (self.jerk or 0) - dt)
		local j = self.jerk / 0.35
		local along = 0.35 - 1.05 * (math.max(0, self.step_ - j * j) / STEPS)
		self.stuck.at = SPOT * cf(along + pull * 0.08, 0, 0) * ang(0, pull * 0.05, sin(self.tug * 2) * 0.03)
		local w = j * sin(j * 14) * 0.12
		self.stuck.size = v3(1 + pull * 0.16 + w, 1 - pull * 0.05 - w * 0.6, 1)
		-- the door feels it as well
		local bus = self.bus
		if bus and bus.shell and Hurt.now == "door" then
			local open = Hurt.JAM_OPEN + pull * 0.025 + (if bus.doorWant < 0.5 then -0.3 else 0)
			bus.doorWant = open
		end
		if k >= 0.985 then
			self.out = 0
			self:snd("door_pop", SPOT.Position)
			self.stuck.hidden, self.free.hidden = true, false
			Tools.dust(self.box, SPOT.Position + v3(0, 1.2, 0), 9, 1.4)
			Tools.glint(self.box, SPOT.Position + v3(0.4, 2, 0), 16, v3(0.6, 0.8, 0))
			p:fly(self.free, REST, 0.85, 5.6, 1, function()
				self:snd(if self.kind == 2 then "door_squeak" else "door_land", REST.Position)
				-- it hops once more
				if not self.gone then
					p:fly(self.free, REST * cf(-0.5, 0.05, 0.3) * ang(0, 0.4, 0.3), 0.34, 0.9, 0, nil, 0.16)
				end
			end, 0)
			Hurt.set(bus, "door", false, true)
			if bus and bus.setDoor then
				-- to and fro, only to show that it can
				task.delay(0.5, function()
					if bus.doorWant == 1 and not self.left then
						self:snd("door_swish", HINGE)
						bus:setDoor(0.3)
						task.wait(0.34)
						if bus.doorWant == 0.3 then
							bus:setDoor(true)
						end
					end
				end)
			end
		end
	else
		self.out += dt
	end
	p:step(dt, frame)
end
function Jam.leave(self: any)
	self.left = true
	if self.built then
		self.stuck.hidden = true
		-- whoever it belongs to has fetched it
		self.free.hidden = true
	end
end
function Jam.destroy(self: any)
	self.gone = true
	self:leave()
end

return Jam
