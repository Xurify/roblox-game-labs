--!strict
--!native
--[[ Figure: one animal in its raincoat, as friends see it: the pieces, the joints and every pose.
It stands on `foot` (a frame on the ground that looks to -Z). Nothing here knows of players or of the server.

  local f = Figure.new(parent, animal, stripe)     yields while its templates are made
  f:step(dt, foot)          once a frame; it reads its speed from how `foot` moves
  f.item, f.job, f.jobAt    what is in its paws, what it works on and where that is
  f.seat                    a frame to sit on, nil = it stands
  f.arms, f.round, f.brave  arms wide open; a ball; 0 to 100
  f:hold(model?, how)       a model with its foot at the pivot: "mug" "hug" "pole" "kid" "gun"
  f:pop() f:bump() f:startle() f:point(at) f:sticky(s) f:foam(s) f:hat(on)
  f:grip() -> CFrame        the middle between its two paws ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local client = script.Parent.Parent
local Arms = require(ReplicatedStorage.Shared.Sim.Arms)
local Mesh = require(client.Kit.Mesh)
local Art = require(client.Bus.Inside.Art)
local Goods = require(client.Folk.Goods)
local Animals = require(script.Parent.Animals)
local Badge = require(script.Parent.Badge)
local Coat = require(script.Parent.Coat)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Figure = {}
Figure.__index = Figure
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs = math.pi, math.sin, math.cos, math.abs
local clamp, exp = math.clamp, math.exp
local C = Art.colour
local UP, FORE = 0.98, 0.8 -- how long the two halves of a sleeve are
local THICK = 0.9 -- sleeves are made a little too big
local SEWN = 0.352 -- so far from the middle of a sleeve lies a badge
local BELT = 1.9
local FAR = cf(0, -400, 0)

type Piece = { part: BasePart, off: Vector3, base: Vector3, k: Vector3, shown: boolean, clear: number }
type Spring = { x: number, v: number }

local function spring(s: Spring, to: number, stiff: number, damp: number, dt: number): number
	-- two small steps: a slow frame must not make it explode
	local h = dt / 2
	for _ = 1, 2 do
		s.v += ((to - s.x) * stiff - s.v * damp) * h
		s.x += s.v * h
	end
	return s.x
end

-- a limb that hangs along -Y from `at` and points to `to`; its +Z leans towards `back`
local function aim(at: Vector3, to: Vector3, back: Vector3): CFrame
	local y = at - to
	y = if y.Magnitude < 1e-3 then Vector3.yAxis else y.Unit
	local z = back - y * back:Dot(y)
	z = if z.Magnitude < 1e-3 then Vector3.zAxis else z.Unit
	return CFrame.fromMatrix(at, y:Cross(z), y, z)
end
Figure.aim = aim
-- where the elbow is
local function elbow(from: Vector3, to: Vector3, a: number, b: number, pole: Vector3): (Vector3, Vector3)
	local d = to - from
	local long = d.Magnitude
	local dir = if long < 1e-3 then -Vector3.yAxis else d / long
	local reach = clamp(long, abs(a - b) + 0.02, a + b - 0.015)
	local along = (reach * reach + a * a - b * b) / (2 * reach)
	local out = math.sqrt(math.max(0, a * a - along * along))
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude < 1e-3 then Vector3.zAxis else side.Unit
	return from + dir * along + side * out, from + dir * reach
end
Figure.elbow = elbow

local clods: MeshPart? = nil
local function foamClod(): MeshPart?
	if not clods then
		local b = Mesh.new()
		for i = 0, 6 do
			local a = i * 2.4
			local r = if i == 0 then 0 else 0.3
			b:blob(
				Vector3.one * (0.62 - i * 0.045),
				2,
				cf(cos(a) * r, sin(i * 1.7) * 0.12, sin(a) * r),
				Color3.fromRGB(246, 250, 255)
			)
		end
		b:shade({ low = 0.86, high = 1.02, under = 0.2 })
		clods = b:build({ smooth = 80, name = "Foam" })
	end
	return clods
end
local goos: MeshPart? = nil
local function goo(): MeshPart?
	if not goos then
		local b = Mesh.new()
		local green = Color3.fromRGB(126, 214, 92)
		b:blob(v3(0.66, 0.5, 0.74), 2, cf(0, -0.3, 0), green, Mesh.rough(0.16, 3, 2))
		for i = -1, 1 do
			b:tube({ v3(0.04, -0.5, i * 0.2), v3(0.05, -0.92 - abs(i) * -0.2, i * 0.22) }, function(t)
				return 0.09 - t * 0.05
			end, 7, green)
			b:blob(Vector3.one * 0.15, 1, cf(0.05, -0.95 + abs(i) * 0.2, i * 0.22), green)
		end
		b:shade({ low = 0.85, high = 1.05 })
		goos = b:build({ smooth = 80, name = "Goo", reflectance = 0.12 })
	end
	return goos
end
-- the hat from the Lost and Found box: a knitted one with a bobble and ears, much too small
local hats: MeshPart? = nil
local function hatPart(): MeshPart?
	if not hats then
		local b = Mesh.new()
		local a, c = C.plum, C.cream
		b:lathe({
			Vector2.new(0.66, 0),
			Vector2.new(0.7, 0.06),
			Vector2.new(0.68, 0.24),
			Vector2.new(0.62, 0.27),
			Vector2.new(0.6, 0.45),
			Vector2.new(0.46, 0.72),
			Vector2.new(0.2, 0.88),
			Vector2.new(0, 0.92),
		}, 22, nil, { c, c, c, a, a, C.mustard, a, a })
		b:blob(Vector3.one * 0.42, 2, cf(0, 1.02, 0), c, Mesh.rough(0.12, 5, 3))
		for s = -1, 1, 2 do
			b:blob(v3(0.14, 0.5, 0.42), 2, cf(s * 0.68, -0.1, 0), a)
			b:tube({ v3(s * 0.7, -0.3, 0), v3(s * 0.74, -0.75, 0.04) }, 0.04, 5, c)
			b:blob(Vector3.one * 0.16, 1, cf(s * 0.74, -0.8, 0.04), C.mustard)
		end
		b:shade({ low = 0.84, high = 1.04, under = 0.2, grain = 0.1 })
		hats = b:build({ smooth = 60, name = "BoxHat" })
	end
	return hats
end

-- a paw goes up to something over its head
local REACHES: { [string]: boolean } =
	{ lamp = true, window = true, curtain = true, burner = true, sew = true, sack = true, strap = true }
Figure.goo, Figure.FORE, Figure.THICK = goo, FORE, THICK

function Figure.load()
	Coat.get()
	foamClod()
	goo()
	hatPart()
	for _, name in Animals.NAMES do
		Animals.get(name)
	end
end

function Figure.new(parent: Instance, animal: string, stripe: number): any
	local name = if Animals.SPEC[animal] then animal else "bear"
	local spec = Animals.SPEC[name]
	local set, coat = Animals.get(name), Coat.get()
	local band = Art.STRIPES[stripe] or Art.STRIPES[1]
	local m = Instance.new("Model")
	m.Name = "Crew"
	local self: any = setmetatable({
		model = m,
		spec = spec,
		animal = name,
		stripe = stripe,
		pieces = {} :: { Piece },
		time = math.random() * 10,
		brave = 100,
		top = 100,
		phase = 0,
		speed = 0,
		vel = Vector3.zero,
		walk = 0,
		sit = 0,
		curl = 0,
		size = 1, -- the pop when it comes out of the ball
		blinkAt = 2,
		blink = 0,
		look = 0,
		lookAt = 0,
		lookNext = 1,
		sag = { x = 0, v = 0 } :: Spring, -- up and down
		tip = { x = 0, v = 0 } :: Spring, -- the skirt, forward and back
		swing = { x = 0, v = 0 } :: Spring, -- the skirt, to the sides
		nod = { x = 0, v = 0 } :: Spring,
		turn = { x = 0, v = 0 } :: Spring,
		squash = { x = 0, v = 0 } :: Spring,
		scream = 0,
		pull = 0, -- how far the hood is up
		hands = {},
		clear = 0,
		roll = CFrame.identity,
		trunk = Arms.trunk(Coat.TRUNK, Coat.ROUND, spec.coat.X, spec.coat.Y, spec.coat.Z),
	}, Figure)
	local function piece(template: MeshPart?, k: number?, color: Color3?): Piece
		local part: BasePart
		if template then
			part = template:Clone()
			if color then
				part.Color = color
			end
		else
			part = Instance.new("Part")
			part.Transparency = 1
			part.Size = Vector3.one * 0.05
		end
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part.CFrame = FAR
		part.Parent = m
		local s = k or 1
		local p: Piece = {
			part = part,
			off = ((part:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * s,
			base = part.Size * s,
			k = Vector3.one,
			shown = true,
			clear = part.Transparency,
		}
		part.Size = p.base
		table.insert(self.pieces, p)
		return p
	end
	self.jacket = piece(coat.jacket)
	self.skirt = piece(coat.skirt)
	self.strip = piece(coat.strip, 1, band)
	local rubber = band:Lerp(Color3.fromRGB(44, 38, 58), 0.42)
	self.head = piece(set.head)
	self.eyes = { piece(set.eye), piece(set.eye) }
	self.brows = { piece(set.brow), piece(set.brow) }
	self.mouth = piece(set.mouth)
	self.cap = piece(coat.cap, spec.capSize)
	self.hood = piece(coat.hood, spec.hood)
	self.tail = piece(set.tail)
	self.side = {}
	for i, s in { -1, 1 } do
		self.side[i] = {
			s = s,
			upper = piece(coat.upper, THICK),
			fore = piece(coat.fore, THICK),
			cuff = piece(coat.cuff, THICK, band),
			paw = piece(if s > 0 then set.right else set.left, spec.paw * 0.96),
			shut = piece(if s > 0 then set.rightShut else set.leftShut, spec.paw * 0.96),
			boot = piece(coat.boot, 1, rubber),
			at = v3(s * 1.2, 1.2, 0),
			pole = v3(s, 0, 1),
			turn = CFrame.identity,
		}
	end
	self.extCharge = 1
	self.spraying = false
	self.act = nil :: { kind: string, at: Vector3?, t: number, dur: number }?
	self.buttons = {}
	for i = 1, #Coat.BUTTONS do
		self.buttons[i] = piece(coat.button)
	end
	self.ball = piece(coat.ball, 1.12)
	self.belt = piece(coat.belt, 1.12, band)
	for _, p in self.pieces do
		(p :: Piece).part.CastShadow = p == self.jacket or p == self.skirt or p == self.head or p == self.ball
	end
	self.badges = {} -- on the sleeves (Badge)
	self.extra = {} -- foam, goo, the hat: only while they are there
	m.WorldPivot = CFrame.identity
	m.PrimaryPart = self.jacket.part
	m.Parent = parent
	self:glow(100, 100)
	return self
end

-- ---------------------------------------------------------------- things that happen to it
-- so many badges are sewn on. May take a moment
function Figure.sew(self: any, count: number)
	if self.sewn == count then
		return
	end
	self.sewn = count
	task.spawn(function()
		local list = {}
		for i, slot in Badge.slots(count) do
			list[i] = { slot = slot, template = Badge.get(slot.n) }
		end
		if self.sewn ~= count or not self.model.Parent then
			return -- another one came in the meantime, or it has left
		end
		for _, x in self.badges do
			x.part:Destroy()
		end
		self.badges = {}
		for _, q in list do
			if q.template then
				local part = q.template:Clone()
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow =
					true, false, false, false, false
				part.CFrame = FAR
				part.Parent = self.model
				local off = (part:GetAttribute("Offset") :: Vector3?) or Vector3.zero
				table.insert(self.badges, { part = part, slot = q.slot, off = off })
			end
		end
	end)
end
function Figure.hold(self: any, model: Model?, how: string?, size: number?)
	if self.held and self.held ~= model then
		self.held:Destroy()
	end
	self.held, self.how = model, how
	if model then
		if size and size ~= 1 then
			pcall(model.ScaleTo, model, size)
		end
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			end
		end
		-- how wide (without the handle) and how high it is
		local _, box = model:GetBoundingBox()
		self.bulk = v3(math.min(box.X, box.Z) / 2, box.Y * 0.84, 0)
		self.sip = nil
		model.Parent = self.model
		if self.item == "extinguisher" then
			Goods.setCharge(model, self.extCharge or 1)
		end
		self.squash.v -= 1.2
	end
end
function Figure.spray(self: any, on: boolean)
	self.spraying = on
end
function Figure.charge(self: any, k: number)
	self.extCharge = clamp(k, 0, 1)
	if self.held and self.item == "extinguisher" then
		Goods.setCharge(self.held, self.extCharge)
	end
end
function Figure.action(self: any, kind: string, at: Vector3?)
	local dur = if kind == "up" or kind == "pour" or kind == "blind_shut" or kind == "blind_open" then 0.65 else 0.45
	self.act = { kind = kind, at = at, t = 0, dur = dur }
end
function Figure.nozzleCFrame(self: any): CFrame?
	local tip = self.held and self.held:FindFirstChild("NozzleTip")
	return if tip and tip:IsA("BasePart") then tip.CFrame else nil
end
function Figure.pop(self: any)
	self.popping = 0
	self.squash.v += 7
	self.scream = 0.7
end
function Figure.bump(self: any)
	-- it sits down on the floor, hard
	self.plump = 1.5
	self.squash.v -= 9
	self.scream = 0.5
end
function Figure.startle(self: any)
	self.scream = 0.8
	self.nod.v -= 5
	self.squash.v += 4
end
function Figure.point(self: any, at: Vector3)
	self.pointing = { at = at, left = 1.6 }
end
local function put(self: any, template: MeshPart?, name: string, k: number)
	if not template then
		return
	end
	local p = template:Clone()
	p.Size *= k
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = self.model
	table.insert(
		self.extra,
		{ part = p, off = (template:GetAttribute("Offset") :: Vector3) * k, name = name, base = p.Size }
	)
end
local function away(self: any, name: string)
	for i = #self.extra, 1, -1 do
		if self.extra[i].name == name then
			self.extra[i].part:Destroy()
			table.remove(self.extra, i)
		end
	end
end
function Figure.sticky(self: any, seconds: number)
	self.sorry = seconds
end
function Figure.spit(self: any, seconds: number)
	away(self, "spit")
	put(self, goo(), "spit", 0.9)
	put(self, goo(), "spit", 0.72)
	put(self, goo(), "spit", 0.58)
	self.spat = seconds
end
function Figure.foam(self: any, seconds: number)
	away(self, "foam")
	for _ = 1, 16 do
		put(self, foamClod(), "foam", 0.8 + math.random() * 0.5)
	end
	self.white = seconds
end
function Figure.hat(self: any, on: boolean)
	away(self, "hat")
	self.hatted = on -- not on top of the cap
	if on then
		put(self, hatPart(), "hat", 0.94)
	end
end
-- Calm flat matte buttons (no glowing neon bulbs)
local LIT, DIM, DEAD = Color3.fromRGB(146, 98, 56), Color3.fromRGB(102, 72, 48), Color3.fromRGB(64, 52, 48)
Figure.LIT, Figure.DIM, Figure.DEAD = LIT, DIM, DEAD
function Figure.shine(b: BasePart, i: number, k: number, top: number, flicker: number)
	local step = 100 / math.max(#Coat.BUTTONS, 1)
	local on = clamp((k - (i - 1) * step) / step, 0, 1)
	local dead = i * step > top + 0.01
	b.Color = if dead then DEAD else DIM:Lerp(LIT, on * flicker)
	Surface.put(b, "plain")
end
function Figure.glow(self: any, k: number, top: number)
	self.brave, self.top = k, top
	for i, p in self.buttons do
		Figure.shine(p.part, i, k, top, 1)
	end
end
function Figure.grip(self: any): CFrame
	return self.middle or self.jacket.part.CFrame
end
function Figure.rightHand(self: any): Vector3
	local rightSide = self.side and self.side[2]
	return if rightSide and rightSide.tip then rightSide.tip else self:grip().Position
end

function Figure.leftHand(self: any): Vector3
	local leftSide = self.side and self.side[1]
	return if leftSide and leftSide.tip then leftSide.tip else self:grip().Position
end

-- ---------------------------------------------------------------- the poses: where the two paws want to be, in body space
type Hand = { at: Vector3, pole: Vector3, turn: CFrame }
local function mirror(s: number, x: number, y: number, z: number): Vector3
	return v3(s * x, y, z)
end

function Figure.pose(self: any, body: CFrame, hands: { Hand }, dt: number): any
	local t = self.time
	local walk, ph = self.walk, self.phase
	local spec = self.spec
	local wide = spec.coat.X
	local o = {
		lean = 0,
		squat = 0,
		roll = 0,
		yaw = 0,
		look = 0,
		tilt = 0,
		mouth = 0,
		brow = 0,
		shut = false,
		gripL = false,
		gripR = false,
	}
	-- hanging down, swinging against the legs
	for i, h in hands do
		local s = if i == 1 then -1 else 1
		local g = cos(ph + (if s > 0 then 0 else pi)) * walk
		h.at = mirror(s, 1.62 * wide + 0.12, 1.38 + abs(g) * 0.3 + sin(t * 1.5) * 0.015, -0.16 + g * 0.72)
		h.pole = v3(s * 0.7, 0, 1)
		h.turn = CFrame.identity
	end
	local L, R = hands[1], hands[2]
	local how = if self.held then self.how elseif self.item == "alien" or self.item == "kid" then self.item else nil
	if how == "mug" then
		-- Both cute paws cup the warm cocoa mug cleanly in front of the chest
		R.at, R.pole = v3(0.42, 2.38, -1.52), v3(1, -0.5, 0.3)
		L.at, L.pole = v3(-0.42, 2.38, -1.52), v3(-1, -0.5, 0.3)
		o.gripL, o.gripR = true, true
		o.look = -0.08 - walk * 0.1
	elseif how == "hug" then
		for i, h in hands do
			h.at, h.pole = mirror(if i == 1 then -1 else 1, 0.66, 2.02, -1.66), v3(if i == 1 then -1 else 1, -0.4, 0.2)
		end
		o.gripL, o.gripR = true, true
		o.lean = -0.06
	elseif how == "kid" and self.held then
		-- a sleeping kid lies on both arms, in front of the coat: one paw under its back, one under its knees
		R.at, R.pole = v3(0.78, 1.74, -1.86), v3(1, -0.5, 0.2)
		L.at, L.pole = v3(-0.78, 1.82, -1.8), v3(-1, -0.5, 0.2)
		o.gripL, o.gripR = true, true
		o.lean, o.look, o.tilt = 0.07, -0.12, -0.06
	elseif how == "kid" or how == "alien" then
		-- Holding hands: the paw on that side reaches down and out to hold the kid or fake's paw while walking beside them
		local swingY = sin(ph) * 0.08 * walk
		local leads = if how == "kid" then self.leads else nil
		if leads ~= "left" then
			R.at, R.pole = v3(1.52 * wide, 1.94 + swingY, -0.44), v3(1, -0.35, 0.5)
			o.gripR = true
		end
		if leads == "left" or leads == "both" then
			L.at, L.pole = v3(-1.52 * wide, 1.94 - swingY, -0.44), v3(-1, -0.35, 0.5)
			o.gripL = true
		end
		if how == "alien" then
			-- the fake wriggles and tugs back
			o.lean, o.brow = -0.12, 0.45
			o.roll = sin(t * 9) * 0.04
			R.at += v3(sin(t * 10) * 0.14, cos(t * 9) * 0.06, -0.14 + sin(t * 8) * 0.12)
		end
	elseif how == "gun" then
		if self.spraying or self.job == "fire" then
			local shake = sin(t * 38) * 0.04
			R.at, R.pole = v3(0.28 + shake, 2.74, -1.56), v3(1, -0.1, 0.4)
			L.at, L.pole = v3(-0.46 - shake, 1.88 + shake, -2.02), v3(-1, -0.3, 0.2)
			o.gripL, o.gripR = true, true
			o.lean, o.squat, o.brow = 0.08, 0.14, -0.4
		else
			R.at, R.pole = v3(0.62, 2.62, -1.28), v3(1, -0.2, 0.4)
			L.at, L.pole = v3(-1.35 * wide, 1.56, -0.2), v3(-0.7, 0, 1)
			o.gripR = true
		end
	elseif how == "pole" then
		R.at, R.pole = v3(0.84, 2.66, -1.18), v3(1, 0, 0.6)
		L.at, L.pole = v3(-0.12, 1.94, -1.52), v3(-1, -0.6, 0.2)
		o.gripL, o.gripR = true, true
	end
	if self.sorry then
		-- both paws up: sorry, that was a real kid
		for i, h in hands do
			h.at = mirror(if i == 1 then -1 else 1, 1.25, 2.75 + sin(t * 2.2) * 0.02, -1.35)
			h.pole = v3(if i == 1 then -1 else 1, -0.4, 0.4)
		end
		o.look, o.brow, o.tilt = -0.2, 0.7, 0.12
	end
	if self.seat and not self.atWheel then
		-- in the box: both paws hold on to its edge, and it looks around as if it had always lived there
		for i, h in hands do
			local s = if i == 1 then -1 else 1
			h.at, h.pole = v3(s * 1.0, 2.16, -1.36), v3(s, -0.3, 0.4)
		end
		o.yaw, o.tilt = sin(t * 0.7) * 0.18, sin(t * 0.9 + 1) * 0.1
	elseif self.seat then
		-- the wheel of the bus: two paws on it
		local turn = (self.steer or 0) * 0.5
		for i, h in hands do
			local s = if i == 1 then -1 else 1
			h.at = v3(s * 0.8 * cos(turn), 2.62 - s * sin(turn) * 0.8, -1.62)
			h.pole = v3(s, -0.7, 0.1)
		end
	end
	if self.arms and not how then
		-- come here, little one
		for i, h in hands do
			local s = if i == 1 then -1 else 1
			h.at = mirror(s, 1.62, 2.86 + sin(t * 5 + i) * 0.08, -1.05)
			h.pole = v3(s, -0.6, 0.5)
		end
		o.lean, o.mouth = -0.18, 0.35
	end
	local job: string? = self.job
	if job then
		local kind = string.match(job, "^%a+") or ""
		local at = self.jobAt and body:PointToObjectSpace(self.jobAt) :: Vector3?
		if kind == "work" then
			-- the long saw, push and pull with the whole body
			local k = sin(t * 5.2)
			o.lean, o.squat = -0.24 + k * 0.13, 0.3
			for i, h in hands do
				local s = if i == 1 then -1 else 1
				h.at, h.pole = v3(s * 0.32, 1.95, -1.42 + k * 0.42), v3(s, 0.1, 0.5)
			end
			o.brow = -0.4
		elseif REACHES[kind] then
			local to = at or v3(0.6, 5.6, -0.9)
			-- up beside its head, not through it
			R.at, R.pole = v3(math.max(to.X, 0.95) + sin(t * 12) * 0.07, to.Y - 0.45, to.Z), v3(1, 0, 0.6)
			L.at, L.pole = v3(-1.2, 2.3, -0.7), v3(-1, 0, 1)
			o.look, o.lean, o.squat = 0.5, 0.05, -0.16 -- on its toes
		elseif kind == "mess" then
			local k = sin(t * 7.2)
			o.lean, o.squat, o.yaw = -0.3, 0.24, k * 0.14
			if how == "pole" then
				R.at, R.pole = v3(0.7 + k * 0.32, 2.48, -1.25), v3(1, 0, 0.6)
				L.at, L.pole = v3(-0.22 + k * 0.3, 1.66, -1.66), v3(-1, -0.4, 0.2)
				o.gripL, o.gripR = true, true
			else
				-- Bare-handed puddle wipe: crouch down and scrub with right paw
				R.at, R.pole = v3(0.3 + k * 0.42, 1.15, -1.45 + cos(t * 7.2) * 0.24), v3(1, -0.2, 0.5)
				L.at, L.pole = v3(-0.9, 1.65, -0.9), v3(-1, -0.3, 0.5)
				o.gripR = true
				o.squat = 0.65
			end
			o.look = -0.35
		elseif kind == "fire" then
			local k = sin(t * 38) * 0.04
			o.lean, o.squat = 0.08, 0.14
			R.at, R.pole = v3(0.38 + k, 2.52, -1.48), v3(1, -0.1, 0.4)
			L.at, L.pole = v3(-0.34 - k, 2.28 + k, -1.78), v3(-1, -0.3, 0.2)
			o.gripL, o.gripR = true, true
			o.brow, o.mouth = -0.5, 0.2
		elseif kind == "up" then
			-- both ends of the string, and pull
			local k = (sin(t * 4.6) + 1) / 2
			o.lean, o.squat = -0.34 + k * 0.42, 0.42
			for i, h in hands do
				local s = if i == 1 then -1 else 1
				h.at, h.pole = v3(s * (0.34 + k * 0.56), 1.72 + k * 0.62, -1.62 + k * 0.5), v3(s, 0, 0.6)
			end
			o.gripL, o.gripR = true, true
			o.brow, o.look = 0.3, -0.25
		elseif kind == "drink" then
			R.at, R.pole = v3(0.4, spec.neck.Y + spec.mouth.Y - 0.42, spec.mouth.Z - 0.5), v3(1, 0.2, 0.2)
			L.at, L.pole = v3(-0.4, spec.neck.Y + spec.mouth.Y - 0.5, spec.mouth.Z - 0.45), v3(-1, 0.1, 0.2)
			if self.sip then
				-- both paws round the mug, wherever the mouth has it
				local r = self.bulk.X
				R.at = body:PointToObjectSpace(self.sip * v3(r + 0.12, self.bulk.Y * 0.35, 0))
				L.at = body:PointToObjectSpace(self.sip * v3(-r - 0.12, self.bulk.Y * 0.35, 0))
			end
			o.look, o.shut = 0.24 + sin(t * 3) * 0.05, true
		elseif kind == "sing" then
			o.roll, o.mouth = sin(t * 2.6) * 0.12, 0.35 + 0.4 * abs(sin(t * 5.2))
			o.look, o.shut = 0.22, sin(t * 0.9) > 0.2
			for i, h in hands do
				local s = if i == 1 then -1 else 1
				h.at = mirror(s, 1.5, 2.9 + sin(t * 2.6 + s) * 0.45, -0.9)
				h.pole = v3(s, -0.6, 0.4)
			end
		elseif kind == "kid" then
			-- sits down beside it, an arm round it
			o.squat, o.lean, o.look, o.tilt = 0.9, -0.12, -0.12, 0.14
			local to = at or v3(0.4, 2, -1.7)
			R.at, R.pole = to + v3(0.3, 0.35 + sin(t * 5) * 0.1, 0.1), v3(1, 0.4, 0.4)
			L.at, L.pole = to + v3(-0.5, -0.2, 0.2), v3(-1, -0.2, 0.4)
		elseif kind == "panel" then
			-- bends over to the switches, one paw at them. The other one stays where it was: on the wheel, if it drives
			local to = at or v3(1, 2.6, -3)
			local from = v3(wide, 3.05, -0.2)
			local far = to - from
			R.at = from + far.Unit * (math.min(far.Magnitude, 2) + sin(t * 3.4) * 0.07) + v3(sin(t * 1.7) * 0.1, 0, 0)
			R.pole = v3(1, -0.3, 0.4)
			o.lean, o.look, o.yaw = -0.36, -0.2, clamp(-to.X * 0.12, -0.35, 0.35)
		elseif kind == "leak" then
			local k = abs(sin(t * 8))
			o.lean, o.squat = -0.3, 0.6
			local to = at or v3(0, 1.4, -1.8)
			R.at, R.pole = to + v3(0.1, 0, 0.7 - k * 0.3), v3(1, 0.2, 0.4)
			L.at, L.pole = to + v3(-0.2, 0.1, 0.75 - k * 0.3), v3(-1, 0.2, 0.4)
		else
			-- anything else: both paws are busy with it
			local to = at or v3(0, 2.3, -1.6)
			local k = t * 9
			o.lean = -0.16
			R.at, R.pole = to + v3(0.35, 0.1 + sin(k) * 0.16, 0.45), v3(1, -0.2, 0.4)
			L.at, L.pole = to + v3(-0.35, 0.1 - sin(k) * 0.16, 0.45), v3(-1, -0.2, 0.4)
		end
	end
	if self.act then
		local a = self.act
		a.t += dt
		local q = clamp(a.t / a.dur, 0, 1)
		local env = if q < 0.25 then q / 0.25 elseif q < 0.72 then 1 else (1 - q) / 0.28
		local holdQ = clamp((q - 0.25) / 0.47, 0, 1)
		if a.kind == "pour" then
			R.at = R.at:Lerp(v3(0.55, 3.25 - holdQ * 0.72, -1.75), env)
			R.pole = v3(1, 0.1, 0.5)
			o.gripR = q >= 0.2 and q <= 0.75
			o.lean -= 0.12 * env
		elseif a.kind == "blind_shut" or a.kind == "blind_open" then
			local sweep = if a.kind == "blind_shut" then 1.0 - holdQ * 1.1 else -0.1 + holdQ * 1.1
			R.at = R.at:Lerp(v3(sweep, 3.85, -1.55), env)
			R.pole = v3(1, 0.2, 0.5)
			o.gripR = q >= 0.2 and q <= 0.75
			o.look += 0.25 * env
		elseif a.kind == "grab" or a.kind == "reach" then
			local pull = if a.kind == "grab" then holdQ * 0.45 else 0
			R.at = R.at:Lerp(v3(0.6, 2.75, -1.95 + pull), env)
			R.pole = v3(1, -0.1, 0.5)
			o.gripR = a.kind == "grab" and q >= 0.25 and q <= 0.8
			o.lean -= 0.1 * env
		elseif a.kind == "up" then
			-- onto a shelf or down from it, with both paws
			for i, h in hands do
				local s = if i == 1 then -1 else 1
				h.at = h.at:Lerp(v3(s * 0.55, 4.55, -1.15), env)
				h.pole = v3(s, 0.1, 0.5)
			end
			o.look += 0.35 * env
		elseif a.kind == "give" then
			R.at = R.at:Lerp(v3(0.5, 2.65, -1.85), env)
			R.pole = v3(1, -0.2, 0.5)
		end
		if a.t >= a.dur then
			self.act = nil
		end
	end
	if self.pointing then
		local p = self.pointing
		p.left -= dt
		local to = body:PointToObjectSpace(p.at)
		-- with the arm on that side: the other one would have to go through its own chest
		if not p.side or abs(to.X) > 0.6 then
			p.side = if to.X < 0 then -1 else 1
		end
		local s: number = p.side
		local h = if s < 0 then L else R
		local from = v3(s * wide, 3.1, 0)
		h.at, h.pole = from + (to - from).Unit * 1.72, v3(s, -0.4, 0.4)
		if s < 0 then
			o.gripL = false
		end
		if p.left <= 0 then
			self.pointing = nil
		end
	end
	if self.air then
		for i, h in hands do
			local s = if i == 1 then -1 else 1
			h.at, h.pole = v3(s * (1.5 + sin(t * 21 + i) * 0.25), 3.9 + cos(t * 17 + i) * 0.5, -0.5), v3(s, 0, 0.4)
		end
		o.mouth, o.brow, o.look = 1, 0.9, 0.2
	end
	if self.plump then
		o.squat, o.mouth, o.brow = 1.35, 0.5, 0.6
		for i, h in hands do
			local s = if i == 1 then -1 else 1
			h.at, h.pole = v3(s * 1.5, 1.4 + self.squash.x, 0.3), v3(s, 0.2, 0.6)
		end
	end
	if self.brave < 40 and not job then
		-- arms close to itself, brows up
		o.brow = math.max(o.brow, 0.8)
		o.lean -= 0.05
		if not how and not self.arms and not self.seat then
			for i, h in hands do
				local s = if i == 1 then -1 else 1
				h.at = mirror(s, 0.34, 2.3 + sin(t * 45 + i) * 0.02, -1.38)
				h.pole = v3(s, -0.8, 0.1)
			end
		end
	end
	return o
end

-- ---------------------------------------------------------------- one frame
function Figure.step(self: any, dt: number, foot: CFrame)
	dt = math.min(dt, 0.1)
	if dt <= 0 then
		return
	end
	self.time += dt
	local t, spec = self.time, self.spec
	local ease = 1 - exp(-dt * 12)
	-- how it moves
	local last: CFrame? = self.foot
	local v = if last then (foot.Position - last.Position) / dt else Vector3.zero
	if v.Magnitude > 60 then
		v = Vector3.zero -- it was put somewhere else
	end
	local flat = v3(v.X, 0, v.Z)
	local before = self.vel
	self.vel = before:Lerp(flat, 1 - exp(-dt * 14))
	local speed = self.vel.Magnitude
	local push = foot:VectorToObjectSpace((self.vel - before) / dt)
	local spin = if last then select(2, last:ToObjectSpace(foot):ToOrientation()) :: number / dt else 0
	self.foot = foot
	local go = if self.seat or self.air then 0 else clamp(speed / 9, 0, 1)
	self.walk += (go - self.walk) * (1 - exp(-dt * 9))
	local walk = self.walk
	local step = (1.35 + speed * 0.165) * spec.step
	self.phase += dt * speed / step * pi
	local ph = self.phase
	local dir = if speed > 0.4 then foot:VectorToObjectSpace(self.vel.Unit) else -Vector3.zAxis

	-- ball or not. In between it pops
	local wantCurl = if self.round then 1 else 0
	if wantCurl ~= self.curl then
		self.curl = clamp(self.curl + (if self.round then dt / 0.22 else -dt / 0.16), 0, 1)
		if self.curl == 0 then
			self:pop()
		end
	end
	local squash = spring(self.squash, 0, 210, 11, dt)
	local round = self.curl >= 0.5
	self.scream = math.max(0, self.scream - dt)
	if self.sorry then
		self.sorry -= dt
		if self.sorry <= 0 then
			self.sorry = nil
		end
	end
	if self.spat then
		self.spat -= dt
		if self.spat <= 0 then
			self.spat = nil
			away(self, "spit")
		end
	end
	if self.white then
		self.white -= dt
		if self.white <= 0 then
			self.white = nil
			away(self, "foam")
		end
	end
	if self.plump then
		self.plump -= dt
		if self.plump <= 0 then
			self.plump = nil
		end
	end

	-- the body
	local sat = if self.seat then 1 else 0
	self.sit += (sat - self.sit) * (1 - exp(-dt * 10))
	local feet = foot
	if self.seat then
		local s: CFrame = self.seat
		feet = foot:Lerp(s * cf(0, -1.36, 0.1), self.sit)
	end
	local hands = self.hands
	if #hands == 0 then
		hands[1] = { at = Vector3.zero, pole = Vector3.zAxis, turn = CFrame.identity }
		hands[2] = { at = Vector3.zero, pole = Vector3.zAxis, turn = CFrame.identity }
	end
	local o = self:pose(self.body or feet, hands, dt)
	self.lean = (self.lean or 0) + (o.lean - (self.lean or 0)) * ease
	self.squat = (self.squat or 0) + (o.squat - (self.squat or 0)) * ease
	self.headUp = (self.headUp or 0) + (o.look - (self.headUp or 0)) * ease
	self.headTilt = (self.headTilt or 0) + (o.tilt - (self.headTilt or 0)) * ease
	local run = clamp(speed / 16, 0, 1)
	local beat = abs(sin(ph))
	local shake = if self.brave < 40 then sin(t * 47) * 0.022 * (1 - self.brave / 55) else 0
	local height = -self.squat * 0.62 + beat * 0.16 * walk - 0.07 * walk
	local sag = spring(self.sag, height, 260, 17, dt)
	local body = feet
		* cf(shake + sin(ph) * -0.09 * walk * spec.sway, sag, 0)
		* cf(0, 1, 0)
		* ang(self.lean - run * 0.13 * walk, cos(ph) * 0.1 * walk + o.yaw, sin(ph) * 0.075 * walk * spec.sway + o.roll)
		* cf(0, -1, 0)
	if self.air then
		body = foot * cf(0, 2.4, 0) * ang(t * 7.5, 0, sin(t * 6) * 0.5) * cf(0, -2.4, 0)
	end
	self.body = body
	-- it breathes, and it gives way when it lands
	local fat = 1 - squash * 0.35 + sin(t * 1.7) * 0.006
	local tall = 1 + squash * 0.5
	local K = v3(spec.coat.X * fat, spec.coat.Y * tall, spec.coat.Z * fat)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local function place(p: Piece, at: CFrame, k: Vector3?, show: boolean?)
		if show == false then
			if p.shown then
				p.shown = false
				p.part.CFrame = FAR
			end
			return
		end
		p.shown = true
		local s = k or Vector3.one
		if (s - p.k).Magnitude > 0.004 then
			p.k = s
			p.part.Size = p.base * s
		end
		table.insert(parts, p.part)
		table.insert(frames, at * cf(p.off * p.k))
	end
	local on = not round
	-- a small pop on the way out of the ball
	place(self.jacket, body, K, on)
	place(self.strip, body, K, on)
	-- the skirt comes later than the body and swings with the steps
	local tip =
		spring(self.tip, clamp(push.Z * 0.006, -0.3, 0.3) + clamp(dir.Z * speed * 0.012, -0.22, 0.22), 90, 7, dt)
	local swing = spring(self.swing, clamp(-push.X * 0.006, -0.3, 0.3) + sin(ph) * 0.09 * walk, 90, 7, dt)
	local belt = body * cf(0, BELT * K.Y, 0)
	place(
		self.skirt,
		belt * ang(-tip + self.sit * 0.5, clamp(-spin * 0.03, -0.2, 0.2), swing),
		v3(K.X, spec.coat.Y * (1 - self.squat * 0.28), K.Z),
		on
	)
	for i, p in self.buttons do
		local y = Coat.BUTTONS[i]
		local z = Coat.front(y) - 0.1
		local tilt = math.atan2(Coat.front(y + 0.1) - Coat.front(y - 0.1), 0.2)
		place(p, body * cf(0, y * K.Y, z * K.Z) * ang(-tilt, 0, 0), nil, on)
	end
	if self.tail then
		place(
			self.tail,
			body
				* cf(0, 1.86 * K.Y, 1.06 * K.Z)
				* ang(0.1 + tip * 0.6, sin(t * (3 + walk * 7)) * (0.12 + walk * 0.2), 0),
			nil,
			on
		)
	end
	-- boots: one stands while the other one is on its way
	for _, q in self.side do
		local s: number = q.s
		local p = ph + (if s > 0 then 0 else pi)
		local reach = math.min(step * 0.27, 0.85) * walk
		local lift = math.max(0, sin(p)) * (0.24 + 0.34 * run) * walk
		local z = cos(p) * reach
		local at = v3(s * 0.52 * K.X, 1.15 + lift, 0) - dir * z
		local toe = -cos(p) * 0.5 * walk * (if sin(p) > 0 then 1 else 0.25)
		local b = feet * cf(at) * ang(toe * -dir.Z, s * -0.13, 0)
		if self.sit > 0.05 then
			b = b:Lerp(feet * cf(s * 0.56, 1.52, -1.32) * ang(0.32, s * -0.1, 0), self.sit)
		end
		if self.plump then
			b = feet * cf(s * 0.62, 0.62, -1.3) * ang(1.25, s * -0.25, 0)
		elseif self.air then
			b = body * cf(s * 0.6, 1.0 + sin(t * 19 + s) * 0.2, 0) * ang(sin(t * 17 + s * 2) * 0.8, 0, s * 0.3)
		end
		place(q.boot, b, nil, on)
	end
	-- the head keeps still while the body rocks
	local neck = body * cf(spec.neck * v3(1, K.Y, 1))
	self.lookNext -= dt
	if self.lookNext <= 0 then
		self.lookNext = 1.4 + math.random() * 3
		self.lookAt = if walk > 0.3 then 0 else (math.random() - 0.5) * 1.1
	end
	local turn = spring(self.turn, clamp(self.lookAt + spin * 0.12, -0.8, 0.8), 60, 13, dt)
	local nod = spring(self.nod, self.headUp + beat * 0.05 * walk, 130, 12, dt)
	local head = neck
		* ang(-self.lean * 0.55, turn - cos(ph) * 0.08 * walk, -sin(ph) * 0.06 * walk * spec.sway - o.roll * 0.5)
		* ang(nod, 0, self.headTilt)
	local size = Vector3.one
	local ballAt = CFrame.identity
	if self.curl > 0 then
		local R: number = Coat.BALL * 1.12
		if speed > 0.8 then
			local axis = v3(0, 1, 0):Cross(self.vel.Unit)
			self.roll = CFrame.fromAxisAngle(axis, speed * dt / R) * self.roll
		else
			-- it rocks to rest with the hole in front and looks up a little
			local rest = foot.Rotation * ang(0.28, sin(t * 1.3) * 0.14, sin(t * 2.1) * 0.07)
			self.roll = (self.roll :: CFrame):Lerp(rest, 1 - exp(-dt * 5))
		end
		ballAt = cf(foot.Position + v3(0, R * (1 + squash * 0.3), 0)) * (self.roll :: CFrame).Rotation
		local fear = v3(sin(t * 41) * 0.014, 0, 0)
		ballAt = ballAt * cf(fear)
		if round then
			head = ballAt * cf(spec.faceAt * 1.12) * ang(0.05, sin(t * 0.8) * 0.1, 0)
			size = Vector3.one * spec.face * 1.05
		end
	else
		self.roll = foot.Rotation
	end
	place(self.ball, ballAt, Vector3.one * (0.55 + 0.45 * self.curl) * (1 + squash * 0.12), round)
	place(self.belt, ballAt, Vector3.one * (0.55 + 0.45 * self.curl) * (1 + squash * 0.12), round)
	place(self.head, head, size)
	-- the face
	self.blinkAt -= dt
	if self.blinkAt <= 0 then
		self.blinkAt = 1.6 + math.random() * 3.6
		self.blink = 0.15
	end
	self.blink = math.max(0, self.blink - dt)
	local scared = clamp(self.scream * 3, 0, 1)
	local shut = (o.shut or self.blink > 0) and scared < 0.2
	local open = if shut then 0.14 else 1 + scared * 0.16
	local s1 = size.X
	for i, s in { -1, 1 } do
		local e: Vector3 = spec.eye * v3(s, 1, 1)
		place(
			self.eyes[i],
			head * cf(e * s1) * ang(0, -s * spec.eyeTurn, 0),
			v3(s1 * (1 + scared * 0.1), s1 * open, s1)
		)
		local worry = math.max(o.brow, scared, if round then 0.8 else 0)
		place(
			self.brows[i],
			head
				* cf((spec.brow * v3(s, 1, 1) + v3(0, worry * 0.07 - (if shut then 0.06 else 0), 0)) * s1)
				* ang(0, -s * spec.eyeTurn, s * -(0.26 + worry * 0.34)),
			size
		)
	end
	local gape = math.max(o.mouth, scared, if round then 0.16 else 0)
	place(
		self.mouth,
		head * cf((spec.mouth + v3(0, -0.02 - gape * 0.1, 0.02)) * s1),
		v3(0.5 + gape * 0.4, 0.15 + gape * 0.75, 1) * s1,
		gape > 0.06
	)
	-- cap or hood
	local hooded = on and self.brave < 40
	self.pull += ((if hooded then 1 else 0) - self.pull) * (1 - exp(-dt * 9))
	local up = self.pull > 0.04
	place(
		self.hood,
		head * cf(spec.hoodAt) * ang(-(1 - self.pull) * 1.5, 0, 0),
		v3(1, 0.4 + 0.6 * self.pull, 1),
		on and up
	)
	place(
		self.cap,
		head * cf(spec.cap) * ang(-self.nod.v * 0.012, 0, 0.05 + self.swing.x * 0.35),
		nil,
		on and not up and not self.hatted
	)
	-- sleeves and paws
	local grip = Vector3.zero
	for i, q in self.side do
		local s: number = q.s
		local h: Hand = hands[i]
		q.at = (q.at :: Vector3):Lerp(h.at, 1 - exp(-dt * 16))
		q.pole = (q.pole :: Vector3):Lerp(h.pole, 1 - exp(-dt * 12))
		local a, b = UP * spec.arm, FORE * spec.arm
		local limb = self.limb
		if not limb then
			-- the cuff is the thickest part of the sleeve, the paw sits right behind it
			limb = { a = a, b = b, ra = 0.35, rb = 0.36, paw = 0.42, slide = 0.5 }
			self.limb = limb
		end
		local from, e, w = Arms.solve(self.trunk, limb, v3(s * 1.13 * K.X, 3.06 * K.Y, -0.04), q.at, q.pole)
		local U = body * aim(from, e, (e - (from + w) / 2) + v3(0, 0, 0.01))
		local F = body * aim(e, w, (e - (from + w) / 2) + v3(0, 0, 0.01))
		place(q.upper, U, nil, on)
		place(q.fore, F, nil, on)
		place(q.cuff, F, nil, on)
		local P = F * cf(0, -b, 0) * h.turn
		q.U, q.F = U, F
		local isShut = if s > 0 then o.gripR or self.atWheel == true else o.gripL or self.atWheel == true
		place(q.paw, P, nil, on and not isShut)
		place(q.shut, P, nil, on and isShut)
		q.tip = P * v3(0, -0.45, 0)
		grip += q.tip
		for _, x in self.badges do
			local slot = x.slot
			if slot.side == s then
				local sew = Badge.on(if slot.arm == "fore" then F else U, body.RightVector * s, -0.36, SEWN)
				table.insert(parts, x.part)
				table.insert(frames, if on then sew * cf(x.off) else FAR)
			end
		end
	end
	self.middle = cf(grip / 2) * body.Rotation
	for i, x in self.extra do
		local at = head
		if x.name == "spit" then
			local slot = i % 3
			local sx = if slot == 0 then 0.35 elseif slot == 1 then -0.42 else 0.08
			local sy = if slot == 0 then 2.85 elseif slot == 1 then 2.48 else 2.15
			at = body * cf(sx * K.X, sy * K.Y, Coat.front(sy) * K.Z - 0.16) * ang(0.25, sx * 0.4, 0)
		elseif x.name == "hat" then
			at = head * cf(spec.cap + v3(0, -0.04, 0))
		elseif i <= 3 then
			at = head * cf(spec.cap + v3((i - 2) * 0.5, 0.1 - abs(i - 2) * 0.3, 0.1))
		else
			local a = i * 1.9
			at = body * cf(cos(a) * 1.12 * K.X, 3.4 - (i % 6) * 0.34, sin(a) * 1.0 * K.Z) * ang(0, a, 0.3)
		end
		table.insert(parts, x.part)
		table.insert(frames, at * cf(x.off))
	end
	-- what it holds
	local held: Model? = self.held
	if held then
		local at = self.middle
		local how = self.how
		if how == "mug" then
			at = body * cf((self.side[2].at + self.side[1].at) / 2) * cf(0, -0.16, -0.32)
			if self.job == "drink" and on then
				-- its rim is at the mouth, and it tips as it gets empty
				local bulk: Vector3 = self.bulk
				at = head
					* cf(spec.mouth * v3(1, 1, if self.animal == "goose" then 1.5 else 1) + v3(0, -0.05, -0.02))
					* ang(0.5 + 0.22 * sin(t * 3), 0, 0)
					* cf(0, -bulk.Y, -bulk.X)
				self.sip = at
			else
				self.sip = nil
			end
		elseif how == "hug" then
			at = body * cf((self.side[2].at + self.side[1].at) / 2) * cf(0, -0.02, -0.28)
		elseif how == "kid" then
			-- on its back across both arms, its head a little higher, its face up to the one who carries it. It breathes
			local long = v3(0.93, 0.36, 0).Unit
			local back = v3(0, -0.72, 0.62)
			back = (back - long * back:Dot(long)).Unit
			local mid = v3(-0.3, 2.28 + sin(t * 1.5) * 0.03, -2.16)
			at = body * CFrame.fromMatrix(mid - long * 1.25, long:Cross(back), long, back)
		elseif how == "gun" then
			if self.spraying or self.job == "fire" then
				at = body * cf(0.08, 0.88, -1.78)
			else
				at = body * cf(0.54, 0.68, -1.42) * ang(0.08, 0.06, 0)
			end
			if self.item == "extinguisher" then
				Goods.setCharge(held, self.extCharge or 1)
			end
		elseif how == "pole" then
			-- through both paws
			local a: Vector3, b: Vector3 = self.side[2].tip, self.side[1].tip
			local y = (a - b).Unit
			local z = body:VectorToWorldSpace(Vector3.zAxis)
			local x = y:Cross(z).Unit
			at = CFrame.fromMatrix(b, x, y, x:Cross(y)) * cf(0, -1.62, 0)
		end
		held:PivotTo(at)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- see-through for the one who stands right in front of it
function Figure.fade(self: any, k: number)
	if abs(k - self.clear) < 0.02 and k ~= 0 then
		return
	end
	if k == 0 and self.clear == 0 then
		return
	end
	self.clear = k
	-- a ghost of coat and head stays; the small pieces go, or one would look into its clothes
	local small = if k > 0.25 then 1 else 0
	for _, d in self.model:GetDescendants() do
		if d:IsA("BasePart") then
			local main = d == self.jacket.part or d == self.skirt.part or d == self.head.part or d == self.ball.part
			d.LocalTransparencyModifier = if main then k else small
		end
	end
end

function Figure.destroy(self: any)
	self.model:Destroy()
end

return Figure
