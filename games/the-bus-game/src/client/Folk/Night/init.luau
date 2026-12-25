--!strict
--!native
--[[ Folk: the passengers. Client only; the server decides who sits where, this shows it.

  Folk.load(list?)                     carves the ordinary six and all things (yields about a few seconds, once). list = { { kind, version } }
  Folk.new(parent, kind, seed, version?) -> Folk     carves what is missing (yields the first time for a kind and version)
  Folk.KINDS[kind].versions[v] = { name, rarity, odds }    Folk.ORDER = the kinds in the order of the collection

  f:place(floor)            stand here now. floor = a CFrame on the ground, looking where it looks
  f:sit(seat, now?)         seat = BusPlan.seat(row, side). Walks up to it if it stands near, sits at once if now or far away
  f:board(row, side, done?) from outside through the door to the seat, looking around on the way
  f:walk(points, done?)     walks along places on the floor
  f:want(what?)             "cold", "thirst", "dark" or nil
  f:receive(item, honest)   "blanket", "tea", "lamp". honest = a real passenger. Returns seconds until the sign is complete
  f:clear()                 gives the thing back
  f:mood(k)                 0 sad to 1 happy
  f:lean(x)                 -1 to 1, the bend: positive = pushed to the right
  f:brake(k)                0 to 1, how hard the bus brakes
  f:wave(seconds?)
  f:leave(style, done?)     "home" (happy, waves), "sad" (put off by mistake, looks back), "wrong" (reveal, then out of the door)
  f:reveal(done?)           it stands up and unfolds
  f:haunt(floor)            the tall figure on the road, looking at the camera. Call again to move it
  f:take(driver)            the end: from its seat in row 1 it reaches over the driver
  f:twin(parent)            a second copy that moves along, for a mirror in a ViewportFrame
  f:step(dt)                once per frame
  f:destroy()
]]
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any
local Mesh = require(script.Parent.Kit.Mesh)
local Things = require(script.Parent.Things)
local Carve = require(script.Parent.Carve)
local Sounds = require(script.Parent.Sounds)
local Patch = require(script.Parent.Parent.Ui.Patch)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Folk = {}
Folk.__index = Folk

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, exp, clamp, min, max =
	math.sin, math.cos, math.pi, math.abs, math.exp, math.clamp, math.min, math.max

export type Dangle = {
	parent: string,
	at: CFrame,
	stiff: number,
	damp: number,
	gain: number,
	droop: number,
	side: number,
	wing: number?,
}
type Swing = { d: Dangle, x: number, z: number, vx: number, vz: number, last: Vector3?, speed: Vector3 }
type Piece = { part: BasePart, joint: string, off: CFrame, base: Vector3, clear: number }
type Spring = { x: number, v: number }
type Aim = { p: Vector3, v: Vector3 }
export type Step = { kind: string, points: { Vector3 }?, seat: CFrame?, t: number?, look: Vector3?, call: (() -> ())? }

Folk.ORDER = { "moth", "hare", "lantern", "paper", "snowman", "matchbox" }
Folk.KINDS = {} :: { [string]: any }
local FILES =
	{ moth = "Moth", hare = "Hare", lantern = "Lantern", paper = "Paper", snowman = "Snowman", matchbox = "Matchbox" }
local RARITY = { "common", "rare", "very rare" }
for _, kind in Folk.ORDER do
	local k = require((script.Kinds :: any)[FILES[kind]]) :: any
	Folk.KINDS[kind] = k
	k.name = k.versions[1].name
	for i, v in k.versions do
		v.rarity = RARITY[i]
	end
end

-- ---------------------------------------------------------------- carving
local carved: { [string]: { [string]: MeshPart } } = {}
local busy: { [string]: boolean } = {}
local function carve(kind: string, version: number): { [string]: MeshPart }
	local key = kind .. version
	while busy[key] do
		task.wait()
	end
	if not carved[key] then
		busy[key] = true
		local k = Folk.KINDS[kind]
		local made = Mesh.all(k.jobs(k.versions[version]))
		for _, part in made do
			Carve.dress(part)
		end
		carved[key] = made
		busy[key] = nil
	end
	return carved[key]
end

function Folk.load(list: { { any } }?)
	local want: { { any } } = list or {}
	if not list then
		for _, kind in Folk.ORDER do
			table.insert(want, { kind, 1 })
		end
	end
	local left = #want + 1
	local function also(fn: () -> ())
		task.spawn(function()
			local ok, e = pcall(fn)
			if not ok then
				warn("[Folk] " .. tostring(e))
			end
			left -= 1
		end)
	end
	also(Things.load)
	task.spawn(Sounds.preload, nil)
	for _, w in want do
		also(function()
			carve(w[1], w[2])
		end)
	end
	while left > 0 do
		task.wait()
	end
end

-- ---------------------------------------------------------------- small maths
local function push(s: Spring, to: number, stiff: number, damp: number, dt: number)
	local n = math.ceil(dt / 0.017)
	local h = dt / n
	for _ = 1, n do
		s.v += ((to - s.x) * stiff - s.v * damp) * h
		s.x += s.v * h
	end
end
local function chase(a: Aim, to: Vector3, stiff: number, damp: number, dt: number)
	local n = math.ceil(dt / 0.017)
	local h = dt / n
	for _ = 1, n do
		a.v += ((to - a.p) * stiff - a.v * damp) * h
		a.p += a.v * h
	end
end
local function ease(t: number): number
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Two bones from `from` to `to`, bent towards `pole` (a direction). Both hang along -Y and look along `front`.
local function bones(
	from: Vector3,
	to: Vector3,
	a: number,
	b: number,
	pole: Vector3,
	front: Vector3
): (CFrame, CFrame, Vector3)
	local d = to - from
	local l = d.Magnitude
	local dir = if l > 1e-4 then d / l else -Vector3.yAxis
	l = clamp(l, abs(a - b) + 0.02, (a + b) * 0.999)
	local along = (a * a - b * b + l * l) / (2 * l)
	local out = math.sqrt(max(0, a * a - along * along))
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude > 1e-3 then side.Unit else front
	local joint = from + dir * along + side * out
	local tip = from + dir * l
	local function bone(p: Vector3, q: Vector3): CFrame
		local up = (p - q).Unit
		local back = -(front - up * front:Dot(up))
		back = if back.Magnitude > 0.05 then back.Unit else -(side - up * side:Dot(up)).Unit
		return CFrame.fromMatrix(p, up:Cross(back), up, back)
	end
	return bone(from, joint), bone(joint, tip), tip
end

local FALL = v3(0, 0, 0)
local count = 0

-- ---------------------------------------------------------------- making one
function Folk.new(parent: Instance, kind: string, seed: number, version: number?)
	local k = Folk.KINDS[kind]
	local v = clamp(version or 1, 1, #k.versions)
	local made = carve(kind, v)
	count += 1
	local self = setmetatable({
		kind = kind,
		version = v,
		name = k.versions[v].name :: string,
		rig = k.rig,
		colours = k.versions[v],
		rng = Random.new(seed),
		model = Instance.new("Model"),
		pieces = {} :: { Piece },
		twins = {} :: { { model: Model, parts: { BasePart }, world: WorldRoot? } },
		twinAt = 0,
		J = {} :: { [string]: CFrame },
		swings = {} :: { [string]: Swing },
		t = seed * 1.37 % 50,
		debt = 0,
		n = count,
		root = CFrame.identity,
		seat = nil :: CFrame?,
		s = 0, -- 0 standing, 1 seated
		todo = {} :: { Step },
		at = 0, -- time or way within the present step
		index = 1,
		phase = 0,
		pace = 0,
		yaw = { x = 0, v = 0 } :: Spring,
		pitch = { x = 0, v = 0 } :: Spring,
		tilt = { x = 0, v = 0 } :: Spring,
		roll = { x = 0, v = 0 } :: Spring,
		bow = { x = 0, v = 0 } :: Spring,
		rise = { x = 0, v = 0 } :: Spring,
		handL = { p = v3(-0.7, 0.3, -0.2), v = FALL } :: Aim,
		handR = { p = v3(0.7, 0.3, -0.2), v = FALL } :: Aim,
		shut = 0,
		blink = 0,
		nextBlink = 1,
		look = "ahead",
		nextLook = 0,
		calm = 0,
		asleep = false,
		happy = 0.6,
		bend = 0,
		stop = 0,
		waving = 0,
		cough = -1,
		nextCough = 1,
		nextNoise = 3 + seed % 7,
		asks = nil :: string?,
		card = nil :: BasePart?,
		cardAt = 0,
		item = nil :: string?,
		honest = true,
		since = 0,
		level = 1,
		light = nil :: PointLight?,
		steam = nil :: ParticleEmitter?,
		breath = nil :: ParticleEmitter?,
		glass = nil :: BasePart?,
		drawn = nil :: BasePart?,
		glow = nil :: PointLight?,
		flameK = 1,
		true_ = nil :: any, -- the unfolded one
		gone = false,
		held = nil :: number?,
	}, Folk)
	self.model.Name = kind
	for name, part in made do
		local joint = string.split(name, "_")[1]
		local off = cf((part:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
		local both = if joint == "armA"
				or joint == "armB"
				or joint == "legA"
				or joint == "legB"
			then { "L", "R" }
			else { "" }
		if k.rig.leg.one and (joint == "legA" or joint == "legB") then
			both = { "L" }
		end
		for _, side in both do
			self:add(part:Clone(), joint .. side, off)
		end
	end
	for name, d in k.rig.dangle do
		self.swings[name] = { d = d, x = 0, z = 0, vx = 0, vz = 0, last = nil, speed = Vector3.zero }
	end
	if k.rig.swap then
		self:show("lids", false)
	end
	if kind == "lantern" then
		local l = Instance.new("PointLight")
		l.Color = self.colours.light
		l.Range = 7
		l.Brightness = 0.9
		l.Shadows = false
		for _, p in self.pieces do
			if p.joint == "flame" then
				l.Parent = p.part
			end
		end
		self.glow = l
	end
	self.model.Parent = parent
	self:step(1 / 60)
	return self
end
export type Folk = typeof(Folk.new(Instance.new("Folder"), "", 1, 1))

function Folk.add(self: any, part: BasePart, joint: string, off: CFrame?): Piece
	-- only the big shapes throw a shadow
	if joint ~= "torso" and joint ~= "head" and joint ~= "long" then
		part.CastShadow = part.CastShadow and (joint == "legAL" or joint == "wingL" or joint == "wingR")
	end
	local piece: Piece =
		{ part = part, joint = joint, off = off or CFrame.identity, base = part.Size, clear = part.Transparency }
	part.Parent = self.model
	table.insert(self.pieces, piece)
	self.parts, self.frames = nil, nil
	for _, t in self.twins do
		local copy = part:Clone()
		copy.Parent = t.model
		table.insert(t.parts, copy)
	end
	return piece
end

function Folk.drop(self: any, joint: string)
	for i = #self.pieces, 1, -1 do
		if self.pieces[i].joint == joint then
			self.pieces[i].part:Destroy()
			table.remove(self.pieces, i)
			for _, t in self.twins do
				t.parts[i]:Destroy()
				table.remove(t.parts, i)
			end
		end
	end
	self.parts, self.frames = nil, nil
end

-- fn runs for the parts of one joint, in the copies too
function Folk.each(self: any, joint: string, fn: (part: any, piece: Piece) -> ())
	for i, p in self.pieces do
		if p.joint == joint then
			fn(p.part, p)
			for _, t in self.twins do
				fn(t.parts[i], p)
			end
		end
	end
end

function Folk.show(self: any, joint: string, on: boolean)
	self:each(joint, function(part: any, piece: Piece)
		local want = if on then piece.clear else 1
		if part.Transparency ~= want then
			part.Transparency = want
		end
	end)
end

function Folk.size(self: any, joint: string, k: Vector3)
	self:each(joint, function(part: any, piece: Piece)
		part.Size = piece.base * k
	end)
end

function Folk.twin(self: any, parent: Instance): Model
	local copy = Instance.new("Model")
	copy.Name = self.kind
	local parts = {}
	for i, p in self.pieces do
		local c = p.part:Clone()
		for _, d in c:GetDescendants() do
			if d:IsA("Attachment") or d:IsA("Light") then
				d:Destroy()
			end
		end
		c.Parent = copy
		parts[i] = c
	end
	copy.Parent = parent
	table.insert(self.twins, { model = copy, parts = parts, world = copy:FindFirstAncestorWhichIsA("WorldRoot") })
	self.twinAt = 0
	return copy
end

local function sound(self: any, name: string, volume: number?)
	local j = self.J.head or self.root
	Sounds.at(name, self.kind, j.Position, volume)
end

-- ---------------------------------------------------------------- what it is told
function Folk.place(self: any, floor: CFrame)
	self.root, self.seat, self.s, self.todo = floor, nil, 0, {}
	self.at, self.index, self.case = 0, 1, nil
end

function Folk.queue(self: any, step: Step)
	table.insert(self.todo, step)
end

function Folk.walk(self: any, points: { Vector3 }, done: (() -> ())?)
	if self.s > 0 then
		self:queue({ kind = "stand" })
	end
	self:queue({ kind = "walk", points = points })
	if done then
		self:queue({ kind = "call", call = done })
	end
end

local function floorOf(seat: CFrame): CFrame
	return seat * cf(0, -BusPlan.SEAT_Y, 0)
end
local FRONT = 1.75 -- how far in front of the seat one stands before sitting down

function Folk.sit(self: any, seat: CFrame, now: boolean?)
	local front = (floorOf(seat) * cf(0, 0, -FRONT)).Position
	if now or (self.root.Position - front).Magnitude > 9 then
		self.seat, self.s, self.todo = seat, 1, {}
		self.root = floorOf(seat)
		self.at, self.index, self.case = 0, 1, nil
		return
	end
	self:queue({ kind = "walk", points = { front } })
	self:queue({ kind = "sit", seat = seat })
end

local function aisle(row: number): Vector3
	return v3(0, 0, BusPlan.ROW_Z[row] - FRONT)
end

function Folk.board(self: any, row: number, side: string, done: (() -> ())?)
	local door, out = BusPlan.DOOR.Position, BusPlan.STEP_OUT.Position
	local seat = BusPlan.seat(row, side)
	self:queue({ kind = "walk", points = { out, door, v3(0.4, 0, door.Z) } })
	self:queue({ kind = "look", t = 0.9 })
	self:queue({ kind = "walk", points = { aisle(row), (floorOf(seat) * cf(0, 0, -FRONT)).Position } })
	self:queue({ kind = "sit", seat = seat })
	if done then
		self:queue({ kind = "call", call = done })
	end
end

local WISH = { blanket = "cold", tea = "thirst", lamp = "dark" }
function Folk.want(self: any, what: string?)
	if self.asks == what then
		return
	end
	self.asks = what
	self.asleep, self.calm = false, 0
	if self.card then
		Patch.undo(self.card)
	end
	self:drop("card")
	self.card = nil
	if what then
		self.card = Things.get("want_" .. what)
		if self.card then
			self:add(self.card :: BasePart, "card")
			Patch.sew(self.card :: BasePart)
			self.cardAt, self.cardDone = 0, false
		end
		self.nextCough, self.nextNoise = 0.5, 0.4
		sound(self, "ask")
	end
end

function Folk.mood(self: any, k: number)
	self.happy = clamp(k, 0, 1)
end
function Folk.lean(self: any, x: number)
	self.bend = clamp(x, -1.5, 1.5)
end
function Folk.brake(self: any, k: number)
	if k > 0.3 then
		self.asleep, self.calm = false, 0
	end
	self.stop = clamp(k, 0, 1)
end
function Folk.wave(self: any, seconds: number?)
	self.waving = seconds or 1.8
end

function Folk.clear(self: any)
	for _, j in { "blanket", "tea", "cup", "lamp" } do
		self:drop(j)
	end
	self.item, self.steam = nil, nil
	if self.light then
		self.light:Destroy()
		self.light = nil
	end
end

function Folk.receive(self: any, item: string, honest: boolean): number
	self:clear()
	if self.asks == WISH[item] then
		self:want(nil)
	end
	self:unmist()
	self.item, self.honest, self.since, self.died = item, honest, 0, false
	self.asleep, self.calm, self.level = false, 0, 1
	self.rise.v += 2.2
	sound(self, "thanks")
	if item == "blanket" then
		local p, off = Things.get(if honest then "blanketReal" else "blanketWrong")
		if p then
			local q: Vector3 = self.rig.quilt or v3(2.6, 1.45, 1.12)
			p.Size *= q
			self:add(p, "blanket", cf(off.Position * q))
		end
		Sounds.at("blanket", self.kind, self.J.torso.Position)
		return if honest then 2.5 else 2
	elseif item == "tea" then
		for _, name in { "glass", "cup" } do
			local p, off = Things.get(name)
			if p then
				self:add(p, "cup", off)
			end
		end
		local p, off = Things.get("tea")
		if p then
			self:add(p, "tea", off * cf(0, 0.11, 0))
			self.steam = Things.puff(p, v3(0, 0.45, 0), Color3.new(1, 1, 1), 1.5, 1.6);
			(self.steam :: ParticleEmitter).Rate = 14
		end
		Sounds.at("glass", self.kind, self.J.torso.Position)
		return 7
	end
	for _, name in { "lamp", "bulb" } do
		local p, off = Things.get(name)
		if p then
			local piece = self:add(p, "lamp", off)
			if name == "bulb" then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = Color3.fromHex("FFC46B"), 11, 2.4
				l.Shadows = false
				l.Parent = piece.part
				self.light = l
				self.bulb = piece
			end
		end
	end
	Sounds.at("lamp", self.kind, self.J.torso.Position)
	return 3.5
end

function Folk.leave(self: any, style: string, done: (() -> ())?)
	local door, out = BusPlan.DOOR.Position, BusPlan.STEP_OUT.Position
	self:want(nil)
	self:clear()
	self.asleep, self.calm = false, 0
	local z = self.root.Position.Z
	local way = { v3(0, 0, z - (if self.seat then FRONT else 0)), v3(0.4, 0, door.Z), door, out }
	if style == "wrong" then
		self:reveal(function()
			self:queue({ kind = "walk", points = way })
			self:queue({ kind = "face" })
			if done then
				self:queue({ kind = "call", call = done })
			end
		end)
		return
	end
	if self.s > 0 then
		self:queue({ kind = "stand" })
	end
	self:mood(if style == "home" then 1 else 0)
	self.sad = style ~= "home"
	if style == "home" then
		self:queue({ kind = "walk", points = { way[1], way[2] } })
		self:queue({ kind = "wave", t = 1.5 })
		self:queue({ kind = "walk", points = { door, out, out + v3(7, 0, 1.5) } })
		self:queue({ kind = "face" })
		self:queue({ kind = "wave", t = 2 })
	else
		self:queue({ kind = "walk", points = { way[1], way[2], door, out, out + v3(3.5, 0, 0.5) } })
		self:queue({ kind = "face" })
		self:queue({ kind = "look", t = 2 })
	end
	if done then
		self:queue({ kind = "call", call = done })
	end
end

-- ---------------------------------------------------------------- the one who never got on
-- Inside the shape sits something long, folded up small. legs 7, arms 7, neck 3.4 studs.
local LEG, ARM, NECK, JOINTS = 3.5, 3.5, 0.86, 7
function Folk.reveal(self: any, done: (() -> ())?)
	if self.true_ then
		if done then
			done()
		end
		return
	end
	self:want(nil)
	self:clear()
	self.todo, self.at, self.index = {}, 0, 1
	self.asleep, self.waving, self.sad = false, 0, false
	local eye = self.rig.eyes
	self.true_ = {
		t = 0,
		open = 0,
		clicks = 0,
		tall = 4.4,
		feet = {},
		done = done,
		from = self.J.hips.Position.Y - self.root.Position.Y,
		eye = eye,
	}
	for _, j in { "longAL", "longAR", "longBL", "longBR", "thighL", "thighR", "shinL", "shinR" } do
		local p, off = Things.get("long")
		if p then
			self:add(p, j, off).part.CastShadow = true
		end
	end
	for _, j in { "longHL", "longHR" } do
		local p, off = Things.get("hand")
		if p then
			self:add(p, j, off)
		end
	end
	for _, j in { "longFL", "longFR" } do
		local p, off = Things.get("foot")
		if p then
			self:add(p, j, off)
		end
	end
	for i = 1, JOINTS do
		local p, off = Things.get("short")
		if p then
			self:add(p, "neck" .. i, off)
		end
	end
	for _, j in { "paleL", "paleR" } do
		local p = Things.get("pale")
		if p then
			p.Size = Vector3.one * 0.13
			self:add(p, j)
		end
	end
	self:show("eyes", false)
	self:show("lids", false)
	if self.glow then
		self.glow.Enabled = false
		self:show("flame", false)
	end
	Sounds.at("stand", self.kind, self.root.Position + v3(0, 3, 0))
end

function Folk.haunt(self: any, floor: CFrame)
	if not self.true_ then
		self.J.hips = self.J.hips or floor * cf(0, 2, 0)
		self:reveal()
		self.true_.open = 1
		self.true_.t = 20
	end
	self.true_.tall = 6.2
	self.true_.still = true
	self.root, self.seat, self.s = floor, nil, 0
	self.true_.feet = {}
	self.todo = {}
	self:show("bag", false)
end

function Folk.take(self: any, driver: CFrame)
	self:clear()
	self:want(nil)
	if not self.true_ then
		self:reveal()
	end
	self.true_.driver = driver
end

-- ---------------------------------------------------------------- every frame
local HALF = pi / 2
local function wrap(a: number): number
	return (a + pi) % (2 * pi) - pi
end

-- walking, sitting down, waiting: moves self.root, self.s, self.phase
function Folk.act(self: any, dt: number)
	local step: Step? = self.todo[1]
	self.pace *= exp(-dt * 9)
	if not step then
		return
	end
	local rig = self.rig
	local kind = step.kind
	self.at += dt
	local over = false
	if kind == "walk" then
		local points = step.points :: { Vector3 }
		local to = points[self.index]
		local here = self.root.Position
		local flat = v3(to.X - here.X, 0, to.Z - here.Z)
		local left = flat.Magnitude
		if left < 0.08 then
			self.index += 1
			if self.index > #points then
				over = true
			end
		else
			local speed = rig.speed
				* (if self.true_ then 0.72 elseif self.sad then 0.62 else 1)
				* (0.86 + 0.28 * ((self.n * 0.37) % 1))
			local dir = flat / left
			local yaw = math.atan2(-dir.X, -dir.Z)
			local _, now = self.root:ToOrientation()
			local turn = wrap(yaw - now)
			now += turn * min(1, dt * 7)
			speed *= clamp(1.15 - abs(turn) * 0.75, 0.12, 1)
			local move = min(left, speed * dt)
			local y = here.Y + (to.Y - here.Y) * move / left
			self.root = cf(here.X + dir.X * move, y, here.Z + dir.Z * move) * ang(0, now, 0)
			local before = self.phase // pi
			self.phase += move / rig.stride * pi
			if self.phase // pi ~= before and not self.true_ then
				sound(self, "step")
			end
			self.pace += (1 - self.pace) * min(1, dt * 14)
		end
	elseif kind == "sit" then
		local seat = step.seat :: CFrame
		local _, to = seat:ToOrientation()
		local _, now = self.root:ToOrientation()
		if self.at < 0.4 then
			self.root = cf(self.root.Position) * ang(0, now + wrap(to - now) * min(1, dt * 9), 0)
		else
			local k = ease((self.at - 0.4) / 0.75)
			self.seat = seat
			self.s = k
			self.root = floorOf(seat) * cf(0, 0, -FRONT * (1 - k))
			if self.at >= 1.15 then
				self.s, over = 1, true
				self.rise.v -= 3
				sound(self, "sit", 0.7)
			end
		end
	elseif kind == "stand" then
		local seat = self.seat
		if not seat then
			over = true
		else
			local k = ease(self.at / 0.7)
			self.s = 1 - k
			self.root = floorOf(seat) * cf(0, 0, -FRONT * k)
			if k >= 1 then
				self.s, self.seat, over = 0, nil, true
			end
		end
	elseif kind == "face" then -- turns round to the bus
		local d = -self.root.Position
		local yaw = math.atan2(-d.X, -(BusPlan.DOOR.Position.Z - self.root.Position.Z))
		local _, now = self.root:ToOrientation()
		self.root = cf(self.root.Position) * ang(0, now + wrap(yaw - now) * min(1, dt * 6), 0)
		over = self.at > 0.7
	elseif kind == "wave" then
		if self.at - dt <= 0 then
			self:wave(step.t)
			sound(self, "bye")
		end
		over = self.at > (step.t or 1)
	elseif kind == "look" then
		over = self.at > (step.t or 1)
	elseif kind == "call" then
		over = true
	end
	if over then
		self.at, self.index = 0, 1
		table.remove(self.todo, 1)
		if step.call then
			task.spawn(step.call)
		end
	end
end

function Folk.step(self: any, dt: number)
	if self.gone then
		return
	end
	-- nobody looks this way: 60 times a second is enough, far away 12 times
	self.debt += min(dt, 0.25)
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame else CFrame.identity
	local to = self.root.Position + v3(0, 3, 0) - eye.Position
	local far = to.Magnitude
	if not self.held then
		if far > 12 and eye.LookVector:Dot(to) < far * 0.4 and self.debt < 0.0165 then
			return
		elseif far > 260 and self.debt < 0.08 then
			return
		end
	end
	dt = min(self.debt, 0.1)
	self.debt = 0
	self.t += dt
	self:act(dt)
	self:haze(dt)
	if self.true_ then
		self:unfold(dt, eye)
	else
		self:pose(dt, eye, far)
	end
	self:apply()
end

function Folk.apply(self: any)
	local J = self.J
	local pieces: { Piece } = self.pieces
	local parts: { BasePart }? = self.parts
	if not parts then
		parts = {}
		for i, p in pieces do
			(parts :: { BasePart })[i] = p.part
		end
		self.parts = parts
		self.frames = table.create(#pieces, CFrame.identity)
	end
	local frames: { CFrame } = self.frames
	for i, p in pieces do
		frames[i] = (J[p.joint] or self.root) * p.off
	end
	workspace:BulkMoveTo(parts :: { BasePart }, frames, Enum.BulkMoveMode.FireCFrameChanged)
	-- a mirror picture is small: 60 times a second is enough
	if self.t < self.twinAt then
		return
	end
	self.twinAt = self.t + 0.0155
	for _, t in self.twins do
		if t.world then
			(t.world :: WorldRoot):BulkMoveTo(t.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		else
			for i, part in t.parts do
				part.CFrame = frames[i]
			end
		end
	end
end

-- things that hang from a joint and lag behind it
local function hang(self: any, dt: number, still: boolean)
	local J = self.J
	local low = 1 - self.happy
	for name, s in self.swings :: { [string]: Swing } do
		local d = s.d
		local at = J[d.parent] * d.at
		local p = at.Position
		local last = s.last
		local ax, az = 0, 0
		if last and dt > 0 then
			local speed = (p - last) / dt
			local acc = at:VectorToObjectSpace(speed - s.speed) / max(dt, 0.004)
			s.speed = speed
			local g = d.gain * 0.016
			local down = if d.wing or name == "tail" then -1 else 1
			ax = clamp(-acc.Z * down + acc.Y * 0.5, -40, 40) * g
			az = clamp(acc.X * down, -40, 40) * g
		end
		s.last = p
		local rx, rz = 0, 0
		if d.wing then
			-- cloak: opens a little with every breath, more when seated, beats when happy
			local beat = if self.flap > 0
				then sin(self.t * 26) * 0.35 * min(1, self.flap) + 0.4 * min(1, self.flap)
				else 0
			rz = -d.side * (0.06 * self.s + 0.025 * sin(self.t * 1.7) + beat * 0.5)
			rx = -0.1 * self.s - beat * 0.7
		elseif d.droop > 0 then
			local sag = d.droop
				* (low * 0.75 + (if self.asleep then 0.45 else 0) + (if self.asks then 0.25 else 0) - self.perk * 0.3)
			rx = sag * 0.55
			rz = -d.side * sag * 0.9
		end
		if still then
			ax, az = 0, 0
		end
		local n = math.ceil(dt / 0.017)
		local h = dt / max(n, 1)
		for _ = 1, n do
			s.vx += ((rx + ax - s.x) * d.stiff - s.vx * d.damp) * h
			s.vz += ((rz + az - s.z) * d.stiff - s.vz * d.damp) * h
			s.x = clamp(s.x + s.vx * h, -1.4, 1.4)
			s.z = clamp(s.z + s.vz * h, -1.4, 1.4)
		end
		J[name] = at * ang(s.x, 0, s.z)
	end
end

local function idle(self: any, far: number)
	-- picks something to look at
	if self.t > self.nextLook then
		local r = self.rng:NextNumber()
		self.nextLook = self.t + self.rng:NextNumber(2.2, 6)
		if self.s < 0.5 then
			self.look = if r < 0.35 then "left" elseif r < 0.7 then "right" else "ahead"
		elseif r < 0.16 then
			self.look = "ahead"
		elseif r < 0.28 then
			self.look = "aisle"
		elseif r < 0.38 then
			self.look = "bag"
		elseif r < 0.58 and far < 16 then
			self.look = "you"
			self.perk = 1
		else
			self.look = "window"
		end
	end
end

function Folk.pose(self: any, dt: number, eye: CFrame, far: number)
	local rig = self.rig
	local J = self.J
	local t = self.t
	local s = self.s
	local item: string? = if self.since >= 0 then self.item else nil
	local asks: string? = self.asks
	local honest = self.honest
	self.since += dt
	local since = self.since
	self.perk = max(0, (self.perk or 0) - dt * 0.7)
	self.flap = max(0, (self.flap or 0) - dt)
	local still = item == "blanket" and not honest -- nothing breathes under this one
	idle(self, far)

	-- sleep
	if
		s > 0.9
		and not asks
		and self.happy > 0.45
		and self.stop < 0.2
		and (item == nil or item == "blanket")
		and not still
	then
		self.calm += dt
		if self.calm > (if item == "blanket" then 4 else 16 + self.n % 5 * 4) then
			self.asleep = true
		end
		if self.calm > (if item == "blanket" then 90 else 34 + self.n % 7 * 3) then
			self.asleep, self.calm = false, 0
			self.perk = 1
		end
	else
		self.calm, self.asleep = 0, false
	end
	local asleep: boolean = self.asleep

	-- breath: slow, deeper in sleep and under a blanket
	local rate = if asleep then 1.7 elseif item == "blanket" then 1.9 else 2.3
	self.lung = (self.lung or t) + dt * rate
	local lung = sin(self.lung)
	local deep = if still then 0 elseif item == "blanket" then 1.9 elseif asleep then 1.6 else 1

	-- where the head turns
	local side = if self.seat then (if (self.seat :: CFrame).X > 0 then 1 else -1) else 1
	local hy, hp, hr = 0, 0, 0
	local look = if self.todo[1]
			and s < 0.5
			and self.todo[1].kind == "walk"
		then (if self.sad then "down" else self.look)
		else self.look
	if self.todo[1] and self.todo[1].kind == "look" then
		look = if self.sad then "you" else (if self.at < 0.45 then "left" else "right")
	end
	if asks == "dark" then
		look = if t % 5.2 < 4.4 then "window" else "ahead"
	elseif item == "tea" and since > 7 and since < 10 and honest then
		look = "window"
	end
	if look == "window" then
		hy, hp = -side * 1.12, -0.05
	elseif look == "aisle" then
		hy, hp = side * 0.75, -0.05
	elseif look == "left" then
		hy = 0.75
	elseif look == "right" then
		hy = -0.75
	elseif look == "down" then
		hp = -0.42
	elseif look == "bag" then
		hp = -0.5
	elseif look == "you" then
		local d = self.root:PointToObjectSpace(eye.Position) - v3(0, rig.neck.Y + 2.5, 0)
		hy = clamp(math.atan2(-d.X, -d.Z), -1.25, 1.25)
		hp = clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), -0.5, 0.5)
	end
	hp -= (1 - self.happy) * 0.16
	hr = sin(t * 0.6 + self.n) * 0.05

	-- body
	local bow, tilt, rise = 0, 0, 0
	tilt -= self.bend * (0.13 + 0.1 * s)
	hr += self.bend * 0.16
	bow -= self.stop * 0.3
	hp += self.stop * 0.14

	-- hands, in the space of the body
	local lap: Vector3 = rig.lap
	local sh: Vector3 = rig.shoulder
	local long = rig.armA + rig.armB
	local L, R = v3(-lap.X, lap.Y, lap.Z), v3(lap.X, lap.Y, lap.Z)
	local bag = "lap"
	local swing = sin(self.phase)
	if s < 0.6 then
		L = v3(-sh.X - 0.2, sh.Y - long * 0.94, sh.Z - 0.12 + swing * 0.42 * self.pace)
		R = v3(sh.X + 0.24, sh.Y - long * 0.97, sh.Z - 0.1 - swing * 0.16 * self.pace)
		bag = "hand"
		if rig.carry then -- arms too short to hang down
			L, R = v3(-lap.X, lap.Y, lap.Z), v3(lap.X, lap.Y, lap.Z)
			bag = "lap"
		end
	end
	if self.sad and s < 0.6 then -- the bag held tight, looking back
		L, R = v3(-lap.X * 0.9, sh.Y - 0.55, lap.Z * 0.85), v3(lap.X * 0.9, sh.Y - 0.55, lap.Z * 0.85)
		bag = "chest"
		bow -= 0.16
	end
	local shut = if asleep then 1 else (1 - self.happy) * 0.16

	if asks == "cold" then
		-- shivers: short fits, hands on the other arm, head pulled in
		local fit = 0.35 + 0.65 * ease(sin(t * 1.9 + self.n) * 0.5 + 0.6)
		local shake = sin(t * 47) * 0.045 + sin(t * 31.7) * 0.03
		tilt += shake * fit
		hr += -shake * 1.7 * fit
		hy += sin(t * 39) * 0.05 * fit
		rise -= 0.06
		bow -= 0.17
		hp -= 0.12
		local z = lap.Z * 0.82
		L = v3(sh.X * 0.72, sh.Y - 0.42 + shake, z)
		R = v3(-sh.X * 0.72, sh.Y - 0.56 - shake, z - 0.08)
		bag = if s > 0.6 then "feet" elseif rig.carry then "lap" else "hand"
		shut = 0.22
		if t > self.nextNoise then
			self.nextNoise = t + self.rng:NextNumber(2.4, 4)
			sound(self, "cold")
			self:exhale(3)
		end
	elseif asks == "thirst" then
		if t > self.nextCough then
			self.nextCough = t + self.rng:NextNumber(2.3, 3.3)
			self.cough = 0
		end
		hp -= 0.1
		R = v3(0.12, rig.neck.Y - 0.12, lap.Z * 0.72) -- at the throat
		if self.cough >= 0 then
			local c = self.cough
			self.cough += dt
			-- two dry coughs
			for i = 0, 1 do
				local u = (c - 0.25 - i * 0.42) / 0.3
				if u > 0 and u < 1 then
					local k = sin(u * pi)
					bow -= 0.34 * k
					hp -= 0.42 * k
					rise += 0.07 * k
					shut = max(shut, k)
				end
				if c - dt < 0.25 + i * 0.42 and c >= 0.25 + i * 0.42 then
					sound(self, "cough", 1 - i * 0.25)
					self:exhale(4, true)
				end
			end
			local m = rig.neck + rig.mouth
			R = v3(0.1, m.Y - 0.12, m.Z - 0.12)
			if c > 1.3 then
				self.cough = -1
			end
		end
	elseif asks == "dark" then
		-- stares at the glass, the bag pulled up to the chin, trembling, leaning away
		tilt += side * 0.11
		rise -= 0.05
		bow -= 0.1
		hr += sin(t * 23) * 0.012
		bag = "chest"
		local y = sh.Y - 0.42
		L, R = v3(-lap.X * 1.1, y, lap.Z * 0.9), v3(lap.X * 1.1, y, lap.Z * 0.9)
		shut = -0.05
		self.nextBlink = t + 1
		if t > self.nextNoise then
			self.nextNoise = t + self.rng:NextNumber(3, 5)
			sound(self, "afraid")
		end
	elseif t > self.nextNoise and not self.sad then
		self.nextNoise = t + self.rng:NextNumber(9, 22)
		if asleep then
			sound(self, "sleep", 0.5)
			self.nextNoise = t + 4
		elseif self.happy > 0.4 and not still then
			sound(self, "hum", 0.6)
		end
	end

	-- care
	local quilt, cup, lamp = 0, 0, 0
	if item == "blanket" then
		quilt = ease(since / 0.7)
		L, R = v3(-lap.X, lap.Y * 0.6, lap.Z * 0.75), v3(lap.X, lap.Y * 0.6, lap.Z * 0.75)
		bag = "feet"
		if honest then
			rise += lung * 0.07
			hp -= 0.12 + lung * 0.03
			shut = max(shut, ease((since - 1.4) / 2) * 0.6)
		else
			hp, hy, hr, tilt = 0.02, 0, 0, tilt * 0.15
			self.nextBlink = t + 1
			shut = 0
		end
	elseif item == "tea" then
		cup = ease(since / 0.4)
		local sip = 0
		for i = 0, 2 do
			local u = (since - 1.1 - i * 2) / 1.35
			if u > 0 and u < 1 then
				sip = ease(sin(u * pi) * 1.4)
				if honest then
					local want = 1 - (i + ease(u * 1.6 - 0.4)) / 3
					self.level = min(self.level, want)
				end
				if since - dt < 1.5 + i * 2 and since >= 1.5 + i * 2 then
					sound(self, "sip")
				end
			end
		end
		self.sip = sip
		local m = rig.neck + rig.mouth
		R = v3(lap.X * 0.75, sh.Y - 0.35, lap.Z * 1.02):Lerp(v3(0.16, m.Y - 0.55, m.Z - 0.22), sip)
		hp += 0.2 * sip
		shut = max(shut, sip * 0.85)
		bag = "feet"
		self:drink(since, honest, side)
		if honest and since > 7.2 and since < 9.4 and self.seat then
			-- draws on the misty glass with one finger
			local spot = J.torso:PointToObjectSpace(self:pane(side).Position + v3(0, 0.05, 0))
			local a = since * 5
			local far2 = (spot - v3(side * sh.X, sh.Y, sh.Z))
			spot = v3(side * sh.X, sh.Y, sh.Z)
				+ far2.Unit * min(far2.Magnitude - 0.1, long * 0.97)
				+ v3(0, sin(a) * 0.22, cos(a) * 0.26)
			if side > 0 then
				L, R = v3(-lap.X * 0.75, sh.Y - 0.35, lap.Z), spot
				cup = -1 -- in the other hand
			else
				L = spot
			end
			tilt -= side * 0.12
		end
		if honest and since > 7 and since - dt <= 7 then
			sound(self, "ahh")
			self:exhale(5)
			self.perk = 1
			self.flap = 0.9
		end
	elseif item == "lamp" then
		lamp = ease(since / 0.4)
		L, R = v3(-0.38, sh.Y - 0.62, lap.Z * 1.04), v3(0.38, sh.Y - 0.62, lap.Z * 1.04)
		bag = "feet"
		local k = ease((since - 0.8) / 1.6)
		if honest then
			-- bends right over the light, eyes nearly shut, rocking
			bow -= (0.5 + 0.03 * sin(t * 1.3)) * k
			hp -= 0.12 * k
			hr += (0.16 + 0.05 * sin(t * 1.1)) * k
			hy *= 1 - k
			shut = max(shut, 0.55 * k)
			if since > 1.6 and since - dt <= 1.6 then
				sound(self, "ahh")
				self.perk = 1
			end
		else
			hy, hr = hy * (1 - k), hr * (1 - k)
			hp = 0.05
		end
		self:shine(since, honest)
	end

	if self.stop > 0.25 and s > 0.5 and item == nil then -- holds on to the seat in front
		local k = min(1, self.stop * 1.5)
		L = L:Lerp(v3(-sh.X - 0.1, sh.Y - 0.35, lap.Z - 0.42), k)
		R = R:Lerp(v3(sh.X + 0.1, sh.Y - 0.35, lap.Z - 0.42), k)
	end
	if self.waving > 0 then
		self.waving -= dt
		R = v3(sh.X + 0.42 + sin(t * 11) * 0.24, sh.Y + long * 0.72, sh.Z - 0.35)
		hr += sin(t * 5.5) * 0.09
		self.perk = 1
		bag = "left"
		if self.kind == "moth" then
			self.flap = 0.4
		end
	end

	-- walking: every kind its own way
	local pace: number = self.pace
	local step = abs(sin(self.phase))
	rise += (step - 0.4) * rig.bounce * pace
	tilt += sin(self.phase) * rig.waddle * pace
	hr -= sin(self.phase) * rig.waddle * 0.5 * pace
	if self.sad then
		hp -= 0.18
	end
	if asleep then
		hy, hp = -side * 0.35, -0.42 - lung * 0.03
		hr = -side * 0.2
	end

	-- blinking
	if t > self.nextBlink then
		self.blink = 0.13
		self.nextBlink = t + (if self.rng:NextNumber() < 0.2 then 0.25 else self.rng:NextNumber(2.2, 5.5))
	end
	if self.blink > 0 then
		self.blink -= dt
		shut = 1
	end
	self.shut += (clamp(shut, 0, 1) - self.shut) * min(1, dt * (if self.blink > 0 then 34 else 14))

	-- springs
	local hold = if still then 40 else 1
	push(self.yaw, hy, 42, 11 * (if still then 1.6 else 1), dt)
	push(self.pitch, hp, 60, 11, dt)
	push(self.roll, hr, if asks == "cold" then 900 else 46, if asks == "cold" then 40 else 9, dt)
	push(self.tilt, tilt, if asks == "cold" then 900 else 34, if asks == "cold" then 40 else 6.5, dt)
	push(self.bow, bow, if asks == "thirst" then 300 else 60, if asks == "thirst" then 24 else 9, dt)
	push(self.rise, rise, 150, 13, dt)
	if hold > 1 then
		self.rise.x *= exp(-dt * 6)
	end

	-- hips
	local stand = self.root * cf(0, rig.hip, 0)
	local hips = stand
	if s > 0 then
		local seat = (self.seat :: CFrame) * cf(0, rig.sitUp, rig.sitBack)
		if s < 1 then
			hips = stand:Lerp(
				self.root.Rotation
					+ (self.root.Position + v3(0, BusPlan.SEAT_Y + rig.sitUp, 0) + self.root.LookVector * -rig.sitBack),
				s
			) * cf(0, sin(s * pi) * 0.35, 0)
		else
			hips = seat
		end
	end
	J.hips = hips
	local up = self.rise.x + lung * 0.028 * deep
	local torso = hips * cf(0, up, 0) * ang(self.bow.x - lung * 0.012 * deep, 0, self.tilt.x)
	J.torso = torso
	local neck = torso * cf((rig.neck :: Vector3) + v3(0, lung * 0.018 * deep, 0))
	local head = neck
		* CFrame.fromEulerAnglesYXZ(self.pitch.x - self.bow.x * 0.35, self.yaw.x, self.roll.x - self.tilt.x * 0.5)
	J.head = head
	J[""] = torso

	-- arms
	local quick = if asks == "cold" then 420 elseif self.waving > 0 then 220 else 95
	chase(self.handL, L, quick, 2 * math.sqrt(quick) * 0.8, dt)
	chase(self.handR, R, quick, 2 * math.sqrt(quick) * 0.8, dt)
	local front = torso.LookVector
	local right = torso.RightVector
	local down = -torso.UpVector
	for i = -1, 1, 2 do
		local hand = torso:PointToWorldSpace((if i < 0 then self.handL else self.handR).p)
		local a, b, tip = bones(
			torso:PointToWorldSpace(v3(i * sh.X, sh.Y, sh.Z)),
			hand,
			rig.armA,
			rig.armB,
			right * i * 0.75 + down * 0.7 - front * 0.45,
			front
		)
		local n = if i < 0 then "L" else "R"
		J["armA" .. n], J["armB" .. n], J["hand" .. n] = a, b, cf(tip) * b.Rotation
	end

	-- legs
	local leg = rig.leg
	local hf, hr2 = hips.LookVector, hips.RightVector
	local floor = self.root
	for i = -1, 1, 2 do
		if leg.one and i > 0 then
			break
		end
		local from = hips * v3(i * leg.x, 0, leg.z or 0)
		local p = self.phase + (if i > 0 then pi else 0)
		local walkTo = floor
			* v3(
				i * leg.x,
				(rig.hip - leg.a - leg.b) + max(0, cos(p)) * 0.3 * pace,
				(if leg.one then sin(self.phase) * 0.22 else sin(p) * rig.stride * 0.26) * pace
			)
		local sway = sin(t * 1.3 + i + self.n) * 0.07 - self.bend * 0.1
		local sitTo = from
			+ hf * (leg.a * 0.93 + 0.05 + self.stop * 0.25 + sin(t * 1.1 + i * 2) * 0.03)
			- v3(0, leg.b * 0.96 + leg.a * 0.1, 0)
			+ hr2 * sway
		if still then
			sitTo = from + hf * leg.a * 0.9 - v3(0, leg.b, 0)
			from -= v3(0, 0.34, 0) * quilt
			sitTo -= v3(0, 0.1, 0) * quilt
		end
		local a, b = bones(from, walkTo:Lerp(sitTo, s), leg.a, leg.b, hf + v3(0, 0.35, 0), hf)
		local n = if i < 0 then "L" else "R"
		J["legA" .. n], J["legB" .. n] = a, b
	end

	-- ears, scarf, wings, hat
	hang(self, dt, still)

	-- eyes and lids
	if rig.flame then
		local f = J.flame * ang(self.pitch.x * 0.2, self.yaw.x * 0.35, 0)
		J.flame = f
		J.eyes = f * cf(rig.eyes - v3(0, 0.3, 0))
		J.lids = J.eyes
		-- the flame is the face: small and low in sleep, jumping when cold
		local want = if asleep
			then 0.62
			elseif asks == "cold" then 0.72 + 0.22 * sin(t * 33)
			elseif asks == "dark" then 0.8
			else 0.92 + self.happy * 0.12
		want += sin(t * 9) * 0.025 + sin(t * 14.3) * 0.02
		self.flameK += (want - self.flameK) * min(1, dt * 16)
		local k: number = self.flameK
		self:each("flame", function(part: any, piece: Piece)
			part.Size = piece.base * v3(0.8 + k * 0.2, k, 0.8 + k * 0.2)
		end)
		J.flame = f * cf(0, 0.44 * (k - 1), 0)
		J.eyes *= cf(0, 0.3 * (k - 1), 0)
		J.lids = J.eyes
		if self.glow then
			self.glow.Brightness = 0.35 + 0.75 * k
		end
	else
		J.eyes = head * cf(rig.eyes)
		J.lids = J.eyes * ang(Carve.SHUT * self.shut, 0, 0)
	end
	if rig.swap then
		local closed = self.shut > 0.5
		if closed ~= self.closed then
			self.closed = closed
			self:show("lids", closed)
			self:show("eyes", not closed)
		end
	end

	-- the bag
	local case: CFrame
	if bag == "lap" then
		case = torso * ((rig.bagLap :: CFrame?) or cf(0, lap.Y + 0.02, lap.Z * 0.92) * ang(-0.12, 0, 0))
	elseif bag == "chest" then
		local mid = (self.handL.p + self.handR.p) / 2
		case = torso * cf(mid + v3(0, -0.05, 0.12)) * ang(0.1, 0, 0)
	elseif bag == "feet" then
		case = hips * cf(-side * 0.95, -BusPlan.SEAT_Y + 0.12, -1.55) * ang(0, 0.35, 0)
	else
		local h = if bag == "left" then J.handL else J.handR
		local _, yaw = torso:ToOrientation()
		case = cf(h.Position - v3(0, 0.62, 0)) * ang(sin(self.phase) * 0.16 * pace, yaw + HALF * 0.9, 0)
	end
	self.case = if self.case
		then self.case:Lerp(case, min(1, dt * (if bag == "hand" or bag == "left" then 26 else 13)))
		else case
	J.bag = self.case

	-- what it was given
	if quilt > 0 then
		local q: Vector3 = rig.quilt or v3(2.6, 1.45, 1.12)
		local fall = (1 - quilt) * 1.4
		if honest then
			-- the whole loaf rises and sinks
			local k = (lung * 0.5 + 0.5) * quilt
			self:size("blanket", v3(1 + 0.035 * k, 1 + 0.2 * k, 1 + 0.09 * k))
			J.blanket = hips * cf(0, fall + 0.16 * k, -0.06 * k) * ang(lung * 0.02, 0, self.tilt.x * 0.6)
		else
			J.blanket = hips * cf(0, fall * q.Y, 0)
		end
	end
	if cup ~= 0 then
		local h = if cup < 0 then J.handL else J.handR
		local yaw = select(2, torso:ToOrientation()) :: number
		J.cup = cf(h.Position + v3(0, -0.42, 0) + front * 0.2) * ang(0, yaw, 0) * ang((self.sip or 0) * 0.55, 0, 0)
		J.tea = J.cup
	end
	if lamp > 0 then
		J.lamp = torso * cf(0, sh.Y - 0.86, lap.Z * 1.1) * ang(-self.bow.x, 0, 0)
	end

	-- the picture above the head
	if self.card then
		self.cardAt += dt
		local k = min(1, self.cardAt / 0.35)
		local pop = 1 - (1 - k) ^ 3 + sin(k * pi) * 0.18
		local at = head.Position + v3(0, rig.top + 0.62 + sin(t * 2.2) * 0.05, 0)
		local d = eye.Position - at
		J.card = cf(at) * ang(0, math.atan2(-d.X, -d.Z), sin(t * 1.6) * 0.05)
		if k < 1 or not self.cardDone then
			self.cardDone = k >= 1
			self:size("card", v3(pop, pop, 1))
		end
	end
end

-- the glass beside the seat
function Folk.pane(self: any, side: number): CFrame
	if self.window then
		return self.window
	end
	local seat = self.seat :: CFrame
	return cf(side * (BusPlan.WIDTH / 2 - 0.22), seat.Y + 3.15, seat.Z - 0.55) * ang(0, HALF, 0)
end

function Folk.exhale(self: any, n: number, dust: boolean?)
	if not self.breath then
		for _, p in self.pieces do
			if p.joint == "head" then
				self.breath =
					Things.puff(p.part, (p.off:Inverse() * cf(self.rig.mouth)).Position, Color3.new(1, 1, 1), 0.75, 1.1)
				local a = (self.breath :: ParticleEmitter).Parent :: Attachment
				a.CFrame = cf(a.Position) * ang(-HALF * 0.75, 0, 0)
				break
			end
		end
	end
	local b = self.breath :: ParticleEmitter?
	if b then
		b.Color = ColorSequence.new(if dust then Color3.fromHex("D9B98C") else Color3.fromHex("EAF4FF"))
		b:Emit(n)
	end
end

function Folk.drink(self: any, since: number, honest: boolean, side: number)
	-- the level in the glass
	local k = max(0.02, self.level)
	if k ~= self.levelShown then
		self.levelShown = k
		self:each("tea", function(part: any, piece: Piece)
			part.Size = piece.base * v3(0.86 + 0.14 * k, k, 0.86 + 0.14 * k)
			piece.off = cf(0, 0.11 + piece.base.Y * k / 2, 0)
		end)
		if k <= 0.03 then
			self:show("tea", false)
		end
	end
	local steam = self.steam :: ParticleEmitter?
	if steam then
		steam.Rate = if honest then 14 * k else 14 * clamp(1 - (since - 1.2) / 1.2, 0, 1)
	end
	if not honest or not self.seat then
		return
	end
	-- the window
	if since > 1.8 and not self.mist then
		local plain, drawn = Things.get("mist"), Things.get("mist_" .. self.kind)
		if plain and drawn then
			for _, p in { plain, drawn } do
				p.CFrame = self:pane(side) * cf(0, 0, if p == drawn then 0.02 else 0)
				p.Parent = self.model
			end
			self.mist, self.mistAge = { plain, drawn }, 0
		end
	end
	if self.mist then
		self.mistFog, self.mistDrawn = ease((since - 1.8) / 4), ease((since - 7.4) / 1.8)
	end
end

-- the fog outlives the tea: it stays on the glass for a while and then dries, whoever sits there
function Folk.haze(self: any, dt: number)
	if not self.mist then
		return
	end
	if not self.seat then
		self.mistAge = max(self.mistAge, 40)
	end
	self.mistAge += dt
	local left = 1 - ease((self.mistAge - 40) / 10)
	for i, p in self.mist do
		local a = if i == 1 then self.mistFog * (1 - self.mistDrawn) else self.mistDrawn
		for _, d in p:GetChildren() do
			d.Transparency = 1 - a * left * 0.86
		end
	end
	if left <= 0 then
		self:unmist()
	end
end

function Folk.unmist(self: any)
	if self.mist then
		for _, p in self.mist do
			p:Destroy()
		end
		self.mist = nil
	end
end

local WARM, COLD = Color3.fromHex("FFC766"), Color3.fromHex("2B2740")
function Folk.shine(self: any, since: number, honest: boolean)
	local k = 1
	if honest then
		k = 1 + 0.25 * ease((since - 1) / 1.5) + sin(since * 7) * 0.02
	else
		-- it goes out, in three breaths
		local u = clamp((since - 0.9) / 2.8, 0, 1)
		k = max(0.0, 1 - ease(u) * 1.02 + sin(u * pi * 3) * 0.12 * (1 - u))
		if since > 1 and since - 0.1 <= 1 and not self.died then
			self.died = true
			Sounds.at("lampout", self.kind, self.J.torso.Position)
		end
	end
	if self.light then
		self.light.Brightness = 2.4 * k
		self.light.Range = 4 + 7 * min(1, k)
	end
	self:each("lamp", function(part: any)
		if part.Name == "LampLight" then
			part.Color = COLD:Lerp(WARM, clamp(k, 0, 1))
			local m = if k < 0.12 then Enum.Material.Glass else Enum.Material.Neon
			if part.Material ~= m then
				Surface.raw(part, m)
			end
		end
	end)
end

-- ---------------------------------------------------------------- unfolding
function Folk.unfold(self: any, dt: number, eye: CFrame)
	local w = self.true_
	local rig = self.rig
	local J = self.J
	w.t += dt
	-- like a folding rule: a jerk, a rest, a jerk
	local STEPS, FIRST, LONG = 7, 1.1, 0.42
	local n = clamp((w.t - FIRST) / LONG, 0, STEPS)
	local whole = math.floor(n)
	if whole > w.clicks then
		w.clicks = whole
		Sounds.at("unfold", self.kind, (J.torso or self.root).Position, 0.7 + 0.05 * whole)
	end
	local open = (whole + ease((n - whole) * 2.4)) / STEPS
	w.open = max(w.open, open)
	if w.open >= 1 and w.done then
		local call = w.done
		w.done = nil
		task.spawn(call)
	end
	local driver: CFrame? = w.driver
	local seated = driver ~= nil and self.seat ~= nil
	if self.seat and not seated then
		-- lifts off the seat without bending
		local k = ease(w.t / 1.1)
		self.s = 1 - k
		self.root = floorOf(self.seat) * cf(0, 0, -FRONT * k)
		if k >= 1 then
			self.seat, self.s = nil, 0
		end
	end
	local tall = if seated then w.from else w.from + (w.tall - w.from) * w.open
	w.high = if w.high then w.high + (tall - w.high) * min(1, dt * 9) else tall
	local walking: number = self.pace
	local away = self.root.Position.X > BusPlan.WIDTH / 2 - 0.5 or w.still
	w.tall = if away then 6.2 elseif abs(self.root.Position.X) > 2.5 then 3.1 else 4.4
	local stoop = if away then 0.08 elseif seated then 0.42 else 0.3
	local hips = self.root * cf(0, w.high + sin(self.phase * 0.5) * 0.12 * walking, 0)
	if seated then
		hips = (self.seat :: CFrame) * cf(0, rig.sitUp, rig.sitBack)
	end
	J.hips = hips
	local sway = sin(self.t * 0.7) * 0.02 + sin(self.phase * 0.5) * 0.07 * walking
	local torso = hips * ang(-stoop * w.open, 0, sway)
	J.torso = torso
	J[""] = torso

	-- the neck, and on it the same friendly head
	local base = torso * rig.neck
	local fwd = torso.LookVector
	local flat = v3(fwd.X, 0, fwd.Z).Unit
	local long = 3.5
	local rest = base + v3(0, 0.02, 0)
	local goal: Vector3
	if seated then
		local d = (driver :: CFrame) * v3(1.5, 3.4, 1.9)
		local way = d - base
		goal = base + way.Unit * min(way.Magnitude, NECK * JOINTS)
	elseif away then
		goal = base + v3(0, long * 0.9, 0) + flat * 0.9
	else
		goal = base + v3(0, long * 0.42, 0) + flat * long * 0.72
	end
	local tip = rest:Lerp(goal, w.open)
	local bulge = (if seated then v3(0, 1.6, 0) elseif away then flat * 0.7 else v3(0, 1.1, 0) - flat * 0.3)
		* sin(w.open * HALF)
	local last = base
	for i = 1, JOINTS do
		local u = i / JOINTS
		local a = base:Lerp(tip, u) + bulge * sin(u * pi)
		local d = a - last
		local up2 = if d.Magnitude > 0.01 then d.Unit else Vector3.yAxis
		local right = up2:Cross(-flat)
		right = if right.Magnitude > 0.05 then right.Unit else torso.RightVector
		local back = right:Cross(up2)
		-- pieces hang from their upper end
		J["neck" .. i] = CFrame.fromMatrix(last + up2 * min(NECK, d.Magnitude + 0.02), right, up2, back)
		last = a
	end
	-- always turned to you, a little too far to one side
	local look = eye.Position - tip
	local _, by = torso:ToOrientation()
	local yaw = clamp(wrap(math.atan2(-look.X, -look.Z) - by), -2.4, 2.4)
	local nod = clamp(math.atan2(look.Y, v3(look.X, 0, look.Z).Magnitude), -0.9, 0.6)
	if w.t < 0.9 then
		yaw, nod = 0, 0
	end
	push(self.yaw, yaw, 14, 7, dt)
	push(self.pitch, nod, 14, 7, dt)
	push(self.roll, 0.34 * w.open, 10, 6, dt)
	local head = cf(tip) * ang(0, by, 0) * CFrame.fromEulerAnglesYXZ(self.pitch.x, self.yaw.x, self.roll.x)
	J.head = head

	-- empty sleeves and trousers
	local sh = rig.shoulder
	local leg = rig.leg
	for i = -1, 1, 2 do
		local s = if i < 0 then "L" else "R"
		local drift = sin(self.t * 1.1 + i) * 0.05 + sin(self.phase * 0.5 + i) * 0.1 * walking
		local from = torso * v3(i * sh.X, sh.Y, sh.Z)
		local a, b =
			bones(from, from + v3(drift, -(rig.armA + rig.armB), 0) - flat * 0.1, rig.armA, rig.armB, flat, flat)
		J["armA" .. s], J["armB" .. s] = a, b
		if not leg.one or i < 0 then
			local hip = hips * v3(i * leg.x, 0, leg.z or 0)
			local toe = if seated then hip + flat * leg.a - v3(0, leg.b, 0) else hip + v3(drift, -(leg.a + leg.b), 0)
			local c, d = bones(hip, toe, leg.a, leg.b, flat, flat)
			J["legA" .. s], J["legB" .. s] = c, d
		end

		-- long legs: a foot stays where it is until it has to follow
		local want = self.root * v3(i * (0.5 + 0.45 * w.open), 0, if i < 0 then -0.35 else 0.3)
		local f = w.feet[s]
		if not f then
			f = { p = want, from = want, to = want, k = 1 }
			w.feet[s] = f
		end
		local other = w.feet[if s == "L" then "R" else "L"]
		if
			f.k >= 1
			and (f.p - want).Magnitude > (if walking > 0.3 then 1.15 else 0.5)
			and (not other or other.k >= 0.8)
		then
			f.from, f.to, f.k = f.p, want + self.root.LookVector * walking * 1.3, 0
			if whole >= STEPS then
				Sounds.at("longstep", self.kind, want)
			end
		end
		if f.k < 1 then
			f.k = min(1, f.k + dt / 0.36)
			f.p = f.from:Lerp(f.to, ease(f.k)) + v3(0, sin(f.k * pi) * 0.9, 0)
		end
		local hipAt = hips * v3(i * 0.26, 0.12, 0)
		local c, d = bones(
			hipAt,
			f.p + v3(0, 0.12, 0),
			LEG,
			LEG,
			torso.RightVector * i * 0.7 - flat * 0.75 + v3(0, 0.6, 0),
			flat
		)
		J["thigh" .. s], J["shin" .. s] = c, d
		J["longF" .. s] = cf(f.p + v3(0, 0.08, 0)) * ang(0, by, 0) * ang(-sin(min(1, f.k) * pi) * 0.5, 0, 0)

		-- long arms
		local top = torso * v3(i * sh.X * 0.9, sh.Y - 0.02, sh.Z * 0.5)
		local reach: Vector3
		if seated then
			reach = (driver :: CFrame) * v3(i * 1.35, 2.3 + sin(self.t * 1.4 + i) * 0.04, 1.35)
		else
			reach = top
				+ torso.RightVector * i * 0.55 * w.open
				+ flat * (0.5 + sin(self.phase * 0.5 + i * HALF) * 0.8 * walking)
				- v3(0, ARM * 1.78 * w.open + 0.3, 0)
			reach = v3(reach.X, max(reach.Y, self.root.Position.Y + 1.9), reach.Z)
		end
		local hand = top:Lerp(reach, w.open)
		local e, g, h = bones(
			top,
			hand,
			ARM,
			ARM,
			torso.RightVector * i - flat * 0.7 + v3(0, if seated then 0.9 else 0.35, 0),
			flat
		)
		J["longA" .. s], J["longB" .. s] = e, g
		-- fingers: hang, or lie over the edge of the driver's seat
		J["longH" .. s] = if seated
			then cf(h) * ang(0, by, 0) * ang(HALF * 0.35, 0, 0)
			else cf(h) * ang(0, by, 0) * ang(0.12 + sin(self.t * 0.9 + i) * 0.05, i * 0.4, i * 0.08)
	end
	self.happy = 0.5
	self.perk, self.flap = 0, 0
	hang(self, dt, false)
	local e = head * cf(rig.eyes)
	J.eyes, J.lids = e, e
	local z = if rig.flame then -0.1 else -0.24
	J.paleL, J.paleR = e * cf(-rig.eyeX, 0, z), e * cf(rig.eyeX, 0, z)
	-- the bag stays on the seat
	if self.seat and not self.case then
		self.case = self.seat * cf(0, 0.1, -0.5)
	end
	J.bag = self.case or hips
end

function Folk.destroy(self: any)
	if self.gone then
		return
	end
	self.gone = true
	self:unmist()
	self.model:Destroy()
	for _, t in self.twins do
		t.model:Destroy()
	end
end

Folk.studio = RunService:IsStudio()
return Folk
