--!strict
--!native
--[[ Folk: everything that has a face. Client only; the server decides who is where, this shows it. docs/contract.md, part 2.

  Folk.PLAN = 2
  Folk.load(list?)         makes figures beforehand, may take seconds. list = { { kind, look, home?, grown? } }, or Riders.
                           Without a list: the passengers of the old night game
  Folk.new(parent, kind, look, { grown?, home?, costume?, bowl? }?) -> f        waits when that figure has not been made yet
       kinds: hare fox hedgehog duckling cat mouse owl frog cow (grown = true: their parents), alien, tortoise, mole, teacher, hound (= marge), hitchhiker, tapper,
       and every thing an alien can be ("extinguisher")
       heron = Arthur Cole, the boss: start("write", 2.4) makes a tick; f.honest = false: an alien in his coat, its head hops along
       trainee, look 1 boots for ears, 2 on duty, 3 lunch boxes, 4 spare raincoat, 5 the boss's assistant: start("salute", 1.6)
       costume = "ghost" on a kid (the other costumes are drawn as the ghost for now)
  Folk.thing(what) -> Model            things you hold or that stand around, foot at the pivot. A false one is the same model
  Folk.peek(box, n, size?) -> peek   the ones in the Lost and Found box; box = the middle of its opening, looks to the aisle.
                           size = Vector3(wide, high, front to back) of the opening inside, normally 2.6, 1.7, 2.
                           peek:set(n), peek:lid(0..1), peek:step(dt), peek:destroy()
  Folk.hear = function(name, at, volume)   who plays the sounds. Names: docs/decisions-folk.md
  Folk.glance(at, seconds?)            everybody near looks there

  f:place(floor)           stands here now, looks where `floor` looks
  f:walk(points, done?, speed?)        f:sit(seat, now?)       f:up(done?)      climbs down in front of its seat
  f:jump(from, to, seconds, done?)     into somebody's arms, or up into the door
  f:want(what?)            only the body: "cold" "sick" "thirsty" "dry" "scared" "asleep" "fight" "aloft"
  f:fight(other?)  f:asleep(on)  f:sulk(on?)  f:mood(0 to 1)  f:wave(seconds?)  f:giggle()  f:proud()  f:offended()
  f:receive(item, honest)  "blanket", "cocoa", "water". honest = false: it hovers, it floats.   f:clear(what?)
  f:fill(level)            only fish: how full the bowl is, 3 full, 2 half, 1 nearly empty
  f:bowl(on, by?, now?)    only a kid that lives under water and is no fish (new with bowl = true): its bowl of air. by = who helps
  f:card(model?, side?, to?)   holds it in front of its chest. side = -1 left or 1 right: up beside its face, turned to the place
                           that `to` gives, best from its seat
  f:walkie(how?, nika?)    a toy walkie-talkie: "carry", "hands", "ear"; nil: away.  f:crackle()  f:hums(voice)   (Folk/Walkie)
  f:lean(x)  f:brake(k)    the bus
  f:become(kind, look, home?, done?)   a puff, and it is somebody or something else
  f:plop(done?)            out of the disguise: from now on it is the alien
  f:hop(to, seconds)  f:pant(on?)  f:carried(by?)  f:squeak()          by = a function that gives a CFrame
  f:help(way, done?, ball?)   gets a big animal up: down, over, pulls the hood open (3 s), cheers, back to its seat. ball = its
                           middle, best as a CFrame that looks where its face looks. f.pulling, 0 to 1: how hard it pulls now
  f:hug(kid, done?)        a parent spreads its arms, the kid runs, jumps up and is swung round once
  f:sing(seconds?)  f:cheer()      the whole bus sings along; arms up
  f:tap(on)                only the tapper
  f:talk(seconds?)         while its line is read: mouth, nods, for grown-ups and kids
  f:knock(at?)  f:cord(at?, done?)  f:pleased()    Marge: taps on the glass at a place, pulls a cord (done at the click), lifts one ear.
                           Put her 1.2 to 1.5 in front of the glass; the cord may hang up to 1.3 above her head
  f:carried(by, lying?, ear?)   asleep or frozen (or lying = true): across both arms. by = the middle between the two hands, looking
                           the way the carrier looks (NOT turned to him like a kid that is held up); in your own arms:
                           flat camera * CFrame.new(0.1, -1.75, -2.5), somebody else's: root * CFrame.new(0, 0.2, -1.55); ear = () -> Vector3, the ear it holds on to. nil: back on its feet
  f:hold(kid, done?)       a mother takes the sleeping kid into her arms, rocks it, keeps it. f:hold(nil) gives it back
  f:frozen(k)              1 stiff with cold, frost on the cap, blue nose; falling while it thaws; 0: shivers and is free
  f:sniffle(on)  f:sneeze()      red nose, a sneeze every ten seconds; one sneeze now
  f:sneak(on)  f:eager(on)      a fake bent low on its way; a real kid upright with one paw out for a button
  f:packed(on)             it wants to go home: its bag is full to bursting
  f:bag(what?)             the kid in the costume: what is in its pumpkin bag. nil = nothing
  f:twin(parent)           a copy that moves along, for a mirror
  f:head() -> CFrame       where its face is
  f:step(dt)  f:destroy()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any
local Arms = require(ReplicatedStorage.Shared.Sim.Arms)
local MeshKit = require(script.Kit.Mesh)
local Shape = require(script.Shape)
local Dress = require(script.Dress)
local Goods = require(script.Goods)
local Puff = require(script.Puff)
local Sounds = require(script.Sounds)
local Frost = require(script.Frost)
local Costume = require(script.Costume)
local Bowl = require(script.Bowl)
local Town = require(ReplicatedStorage.Shared.Town)
local Walkie = require(script.Walkie)

local Folk = {}
Folk.__index = Folk
Folk.PLAN = 2
Folk.LONG = {} :: { [string]: number }
Folk.hear = nil :: ((name: string, at: Vector3?, volume: number?) -> ())?

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, abs, exp, clamp, min, max = math.sin, math.pi, math.abs, math.exp, math.clamp, math.min, math.max

type Piece = {
	part: BasePart,
	joint: string,
	off: CFrame,
	base: Vector3,
	copies: { [number]: BasePart },
	on: boolean,
	lid: boolean?,
	full: Vector3?,
	dye: Color3?,
}
type Twin = { model: Model, parts: { BasePart }, from: { number }, at: { CFrame }, world: WorldRoot? }
-- in a mirror nobody can see these
local TINY = { brow = true, browL = true, browR = true, tail = true, curl = true, snot = true, beard = true }
type Spring = { x: number, v: number }
type Aim = { p: Vector3, v: Vector3 }
type Swing = { d: any, x: number, z: number, vx: number, vz: number, last: Vector3?, speed: Vector3 }
export type Options = { grown: boolean?, home: string?, bowl: boolean?, costume: string? }

-- ---------------------------------------------------------------- who there is
Folk.KINDS = {} :: { [string]: any }
local GROWN: { [string]: any } = {}
for _, file in (script:FindFirstChild("Kids") :: Instance):GetChildren() do
	local k = (require :: any)(file)
	Folk.KINDS[k.kind] = k
end
for _, file in (script:FindFirstChild("Grown") or Instance.new("Folder")):GetChildren() do
	for _, k in (require :: any)(file) do
		if k.parent then
			GROWN[k.kind] = k
		else
			Folk.KINDS[k.kind] = k
		end
	end
end
Folk.KINDS.marge = Folk.KINDS.hound -- the contract calls her by her kind, everybody else by her name

local store: { [string]: BasePart | boolean } = {}
local asked: { [string]: boolean } = {}
local function make(job: Shape.Job)
	if asked[job.key] then
		return
	end
	asked[job.key] = true
	task.spawn(function()
		-- the kids of the next stop are needed before the goods in the shop and the hills far away
		MeshKit.ahead()
		local ok, part = pcall(job.make)
		if not ok then
			warn("[Folk] " .. job.key .. ": " .. tostring(part))
		end
		store[job.key] = if ok and part then part :: BasePart else false
	end)
end

local function kindOf(kind: string, o: Options?): any
	local k = (if o and o.grown then GROWN[kind] else nil) or Folk.KINDS[kind]
	if o and o.costume and k.coat then
		return Costume.wrap(k)
	end
	return if o and o.bowl and not o.grown and Bowl.fits(k) then Bowl.wrap(k) else k
end

local function jobsOf(kind: string, look: number, o: Options?): { [string]: Shape.Job }
	local k = kindOf(kind, o)
	local n = (look - 1) % k.looks + 1
	local list: { [string]: Shape.Job } = table.clone((k.jobs(n, o))) -- some kinds hand out the same table every time
	if k.rig.cap then
		local home = (o and o.home) or ""
		list.cap = {
			key = "cap" .. home .. (if k.rig.capBall then "ball" else ""),
			make = function()
				return Dress.cap(if home == "" then nil else home, k.rig.capBall)
			end,
		}
	end
	if k.mouths then
		for name, fn in k.mouths do
			list["mouth_" .. name] = { key = (k.mouthKey or k.kind) .. "mouth" .. name, make = fn }
		end
	end
	return list
end

local function ready(kind: string, look: number, o: Options?): { [string]: BasePart }
	local list = jobsOf(kind, look, o)
	for _, job in list do
		make(job)
	end
	local out = {}
	for name, job in list do
		while store[job.key] == nil do
			task.wait()
		end
		local part = store[job.key]
		if part then
			out[name] = part :: BasePart
		end
	end
	return out
end

local night: any = nil
local function old(): any
	night = night or (require :: any)(script:FindFirstChild("Night"))
	return night
end

function Folk.load(list: { any }?)
	if not list then
		old().load()
		return
	end
	task.spawn(Sounds.preload, nil)
	for _, w in list do
		local kind, look = w.kind or w[1], w.look or w[2] or 1
		if Folk.KINDS[kind] or GROWN[kind] then
			ready(
				kind,
				look,
				{
					home = w.home,
					grown = w.grown,
					costume = w.costume,
					bowl = Town.airy(w),
				} :: any
			)
		end
	end
	Goods.load()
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
-- 0 at the ends, 1 in the middle, quick in and quick out
local function hill(t: number, edge: number): number
	return ease(min(t / edge, (1 - t) / edge))
end
local function wrap(a: number): number
	return (a + pi) % (2 * pi) - pi
end
local function yawOf(c: CFrame): number
	local l = c.LookVector
	return math.atan2(-l.X, -l.Z)
end

-- a limb from `from` towards `to`: hangs along -Y, looks along `front`
local function limb(from: Vector3, to: Vector3, front: Vector3): CFrame
	local up = from - to
	up = if up.Magnitude > 1e-3 then up.Unit else Vector3.yAxis
	local back = -(front - up * front:Dot(up))
	back = if back.Magnitude > 0.05 then back.Unit else -(Vector3.yAxis - up * up.Y).Unit
	return CFrame.fromMatrix(from, up:Cross(back), up, back)
end
-- two bones of the length a and b, bent towards `pole`
local function bones(from: Vector3, to: Vector3, a: number, b: number, pole: Vector3, front: Vector3): (CFrame, CFrame)
	local d = to - from
	local l = d.Magnitude
	local dir = if l > 1e-4 then d / l else -Vector3.yAxis
	l = clamp(l, abs(a - b) + 0.02, (a + b) * 0.999)
	local along = (a * a - b * b + l * l) / (2 * l)
	local out = math.sqrt(max(0, a * a - along * along))
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude > 1e-3 then side.Unit else front
	local joint = from + dir * along + side * out
	return limb(from, joint, front), limb(joint, from + dir * l, front)
end

-- ---------------------------------------------------------------- making one
local living: { any } = {}
Folk.living = living
local count = 0
local ZERO = Vector3.zero
local function spring(x: number?): Spring
	return { x = x or 0, v = 0 }
end

function Folk.new(parent: Instance, kind: string, look: number, options: any?): any
	if typeof(options) == "number" or not (Folk.KINDS[kind] or GROWN[kind]) then
		if old().KINDS[kind] then
			return old().new(parent, kind, look, options)
		end
		kind = "hare"
	end
	local o: Options = options or {}
	count += 1
	local self = setmetatable({
		kind = kind,
		look = look,
		home = o.home,
		grown = o.grown,
		rig = nil :: any,
		voice = "",
		rng = Random.new(look * 77 + count),
		model = Instance.new("Model"),
		pieces = {} :: { Piece },
		twins = {} :: { Twin },
		twinAt = 0,
		J = {} :: { [string]: CFrame },
		swings = {} :: { [string]: Swing },
		t = look * 1.37 % 50 + count * 0.61,
		debt = 0,
		n = count,
		root = CFrame.identity,
		seat = nil :: CFrame?,
		s = 0,
		belts = false, -- its seat has a belt (Bus/Belts)
		belt = 0, -- how far that is closed
		beltTo = 0,
		groggy = false,
		todo = {} :: { any },
		at = 0,
		index = 1,
		phase = 0,
		pace = 0,
		fast = 0,
		air = 0,
		yaw = spring(),
		pitch = spring(),
		roll = spring(),
		bow = spring(),
		tilt = spring(),
		twist = spring(),
		rise = spring(),
		sq = spring(1),
		brow = spring(),
		frown = spring(),
		handL = { p = v3(-0.55, 0, -0.1), v = ZERO } :: Aim,
		handR = { p = v3(0.55, 0, -0.1), v = ZERO } :: Aim,
		kickL = spring(),
		kickR = spring(),
		shut = 0,
		blink = 0,
		nextBlink = 1,
		eyeX = 0,
		eyeY = 0,
		dart = ZERO,
		nextDart = 0,
		gaze = nil :: any,
		nextGaze = 0,
		bit = nil :: string?,
		bitT = 0,
		bitLong = 1,
		nextBit = 3 + look % 5,
		happy = 0.7,
		wish = nil :: string?,
		cross = nil :: any,
		sulking = false,
		waving = 0,
		surprise = 0,
		item = nil :: string?,
		honest = true,
		since = 0,
		beard = 0, -- cocoa on the lip
		cardModel = nil :: Model?,
		cardParts = nil :: any,
		cardK = 0,
		cardSide = nil :: number?,
		cardTo = nil :: (() -> Vector3?)?,
		bend = 0,
		stop = 0,
		mouth = "",
		open = 0,
		lit = {} :: { [string]: Piece },
		open3 = {} :: { any },
		closed = 0,
		panting = false,
		shock = 0,
		holder = nil :: (() -> CFrame)?,
		leader = nil :: (() -> { foot: Vector3, right: Vector3, look: Vector3, hand: Vector3 })?,
		tugging = false,
		nextNoise = 2 + look % 6,
		scale = Vector3.one,
		was = nil :: any, -- while it changes
		tug = nil :: number?, -- seconds it has been pulling at a hood
		ball = nil :: Vector3?,
		bag = nil :: string?, -- what is in the bag of the kid in the costume
		costume = o.costume,
		gone = false,
	}, Folk)
	self.model.Name = kind
	self.nextBlink = self.t + self.rng:NextNumber(0.5, 4)
	self:dress(kind, look, o)
	self.model.Parent = parent
	table.insert(living, self :: any)
	self:step(1 / 60)
	return self
end

function Folk.dress(self: any, kind: string, look: number, o: Options?)
	local k = kindOf(kind, o)
	local made = ready(kind, look, o)
	for _, p in self.pieces do
		p.part:Destroy()
		for _, c in p.copies do
			c:Destroy()
		end
	end
	for _, p in self.lit do
		p.part:Destroy()
	end
	self.pieces, self.lit, self.swings, self.J = {}, {}, {}, {}
	self.closed = 0
	self.open3 = {} -- eyes, irises and lids: gone while it laughs
	self.parts = nil
	self.kind, self.look, self.home = kind, look, o and o.home
	self.info, self.rig, self.voice = k, k.rig, k.voice
	self.mouth, self.item, self.beard, self.beardPart = "", nil, 0, nil
	self.radio = nil
	-- where the arms must not go: the mother in her skirt is another shape than the father
	local rows: any = if k.rig.trunks then k.rig.trunks[(look - 1) % #k.rig.trunks + 1] else k.rig.trunk
	self.trunk = if rows then Arms.trunk(rows) else nil
	for name, part in made do
		local list = string.split(name, "_")
		local joint = list[1]
		local off = cf((part:GetAttribute("Offset") :: Vector3?) or ZERO)
		if joint == "mouth" then
			self.lit[list[2]] = self:add(part:Clone(), "mouth", off, true)
		elseif joint == "arm" or joint == "fore" or joint == "leg" or joint == "shin" or joint == "brow" then
			for _, side in { "L", "R" } do
				self:add(part:Clone(), joint .. side, off)
			end
		elseif joint == "cap" then
			local c = part:Clone()
			local m = self.rig.capSize or 1
			c.Size *= m
			self:add(c, "cap", cf(off.Position * m))
		elseif joint == "joy" then
			self.lit.joy = self:add(part:Clone(), "eyes", off, true)
		elseif joint == "nap" then
			self.lit.nap = self:add(part:Clone(), "eyes", off, true)
		elseif joint == "lid" then
			for _, side in if self.rig.eyes.one then { "M" } else { "L", "R" } do
				local lid = self:add(part:Clone(), "lid" .. side, off, true)
				lid.lid = true
				table.insert(self.open3, lid)
			end
		elseif joint == "eyes" or joint == "iris" then
			local eye = self:add(part:Clone(), joint, off)
			table.insert(self.open3, eye)
		else
			self:add(part:Clone(), joint, off)
		end
	end
	for name, d in self.rig.dangle or {} do
		self.swings[name] = { d = d, x = 0, z = 0, vx = 0, vz = 0, last = nil, speed = ZERO }
	end
	for _, p in self.pieces do
		if p.joint == "head" or (p.joint == "body" and not self.model.PrimaryPart) then
			self.model.PrimaryPart = p.part
		end
	end
	self.airy = nil
	local setup: any = k.setup
	if setup ~= nil then
		(setup :: any)(self)
	end
	self:face(self.rig.rest or "smile")
end

local SHADOW =
	{ body = true, head = true, legL = true, wingL = true, wingR = true, blanket = true, shell = true, sheet = true }
function Folk.add(self: any, part: BasePart, joint: string, off: CFrame?, hidden: boolean?): Piece
	-- a brooch or an eyelash throws no shadow anybody can see, but costs as many triangles as a coat
	part.CastShadow = SHADOW[joint] == true and part.Size.Magnitude > 0.8
	local piece: Piece = {
		part = part,
		joint = joint,
		off = off or CFrame.identity,
		base = part.Size,
		copies = {},
		on = not hidden,
	}
	table.insert(self.pieces, piece)
	for i, t in self.twins do
		if not TINY[joint] then
			local c = part:Clone()
			piece.copies[i] = c
			c.Parent = if hidden then nil else t.model
		end
	end
	part.Parent = if hidden then nil else self.model
	self.parts = nil
	return piece
end

function Folk.show(self: any, piece: Piece?, on: boolean)
	if not piece or piece.on == on then
		return
	end
	piece.on = on
	piece.part.Parent = if on then self.model else nil
	for i, c in piece.copies do
		c.Parent = if on then self.twins[i].model else nil
	end
	self.parts = nil
end

function Folk.drop(self: any, joint: string)
	for i = #self.pieces, 1, -1 do
		local p = self.pieces[i]
		if p.joint == joint then
			p.part:Destroy()
			for _, c in p.copies do
				c:Destroy()
			end
			table.remove(self.pieces, i)
		end
	end
	self.parts = nil
end

function Folk.face(self: any, name: string)
	if self.mouth == name then
		return
	end
	local new = self.lit[name]
	if not new then
		return
	end
	self:show(self.lit[self.mouth], false)
	self:show(new, true)
	self.mouth = name
end

function Folk.twin(self: any, parent: Instance): Model
	local copy = Instance.new("Model")
	copy.Name = self.kind
	copy.Parent = parent
	table.insert(self.twins, {
		model = copy,
		parts = {},
		from = {},
		at = {},
		world = copy:FindFirstAncestorWhichIsA("WorldRoot"),
	})
	local n = #self.twins
	for _, p in self.pieces do
		if TINY[p.joint] then
			continue
		end
		local c = p.part:Clone()
		for _, d in c:GetDescendants() do
			if not d:IsA("SpecialMesh") then
				d:Destroy()
			end
		end
		c.CastShadow = false
		c.Parent = if p.on then copy else nil
		p.copies[n] = c
	end
	self.parts = nil
	self.twinAt = 0
	return copy
end

function Folk.head(self: any): CFrame
	return self.J.head or self.root
end

-- ---------------------------------------------------------------- voice
function Folk.say(self: any, what: string, volume: number?)
	local at = self:head().Position
	local hear = Folk.hear
	if hear then
		hear("folk_" .. self.voice .. "_" .. what, at, volume)
	else
		Sounds.kid(what, self.voice, at, volume)
	end
end
local function noise(what: string, at: Vector3, volume: number?)
	local hear = Folk.hear
	if hear then
		hear("folk_" .. what, at, volume)
	else
		Sounds.kid(what, "", at, volume)
	end
end

-- ---------------------------------------------------------------- what it is told
function Folk.place(self: any, floor: CFrame)
	self.root, self.seat, self.s, self.todo = floor, nil, 0, {}
	self.at, self.index, self.air, self.holder, self.leader, self.tugging = 0, 1, 0, nil, nil, false
	self.fresh = true
end
-- the ground under it moves on: everything it remembers comes along
function Folk.shift(self: any, by: Vector3)
	self.root += by
	for _, w in self.swings do
		if w.last then
			w.last += by -- ears and feelers have not moved, only the ground has
		end
	end
	if self.lieFrom then
		self.lieFrom += by
	end
	if self.lootAt then
		self.lootAt.p += by
	end
	if self.seat then
		self.seat += by
	end
	for _, step in self.todo do
		if step.points then
			local points = {}
			for i, p in step.points do
				points[i] = p + by
			end
			step.points = points
		end
		for _, key in { "from", "to", "seat" } do
			if step[key] then
				step[key] += by
			end
		end
	end
end
function Folk.queue(self: any, step: any)
	table.insert(self.todo, step)
end
function Folk.walk(self: any, points: { Vector3 }, done: (() -> ())?, speed: number?)
	if self.seat then
		self:queue({ kind = "down" })
	end
	self:queue({ kind = "walk", points = points, speed = speed or BusPlan.KID_WALK })
	if done then
		self:queue({ kind = "call", call = done })
	end
end

local function floorOf(self: any, seat: CFrame): CFrame
	return seat * cf(0, -BusPlan.SEAT_Y, -(self.rig.sitFwd or 0.8))
end
function Folk.sit(self: any, seat: CFrame, now: boolean?)
	local to = floorOf(self, seat)
	if now or (self.root.Position - to.Position).Magnitude > 9 then
		self.seat, self.s, self.todo, self.root = seat, 1, {}, to
		self.at, self.index, self.air, self.holder = 0, 1, 0, nil
		self.fresh = true
		if self.belts then
			self.belt, self.beltTo = 1, 1
		end
		return
	end
	local front = (to * cf(0, 0, -(self.rig.front or 1.5))).Position
	if (self.root.Position - front).Magnitude > 1 then
		self:queue({ kind = "walk", points = { front }, speed = BusPlan.KID_WALK })
	end
	self:queue({ kind = "climb", seat = seat })
end
function Folk.up(self: any, done: (() -> ())?)
	self:asleep(false)
	if self.seat then
		self:queue({ kind = "down" })
	end
	if done then
		self:queue({ kind = "call", call = done })
	end
end
-- The belt of its seat. It pulls it round with both paws, or opens it
function Folk.buckle(self: any, on: boolean)
	local to = if on and self.belts then 1 else 0
	if self.beltTo == to then
		return
	end
	self.beltTo = to
	self.nextBit = math.max(self.nextBit, self.t + 2)
	self:start(if on then "buckle" else "unbuckle")
end
-- just woken: half a face is still asleep, and it is not pleased. nil or false: fine again
function Folk.drowsy(self: any, on: boolean?)
	self.groggy = on == true
	if on then
		self.sulking = false
	end
end
function Folk.jump(self: any, from: Vector3, to: Vector3, seconds: number, done: (() -> ())?)
	self.todo = {}
	self.seat, self.s, self.at, self.index = nil, 0, 0, 1
	local d = to - from
	self.root = CFrame.lookAt(from, from + v3(d.X, 0, d.Z + 0.001))
	self:queue({ kind = "leap", from = from, to = to, t = seconds })
	if done then
		self:queue({ kind = "call", call = done })
	end
	self:say("jump")
end
-- Gets somebody up who has lost all courage: climbs down, trots over, pulls the hood open with both paws, trots back.
-- way: the corners; the last one is where the yellow ball lies. ball: where it is right now, when it rolls.
-- done comes when the hood is open. Afterwards it goes back to its seat by itself
-- ball: where the curled-up one is. A CFrame that looks where the hole of the hood looks is best: then it stands in front of
-- the face. It may also be a function, because a ball can roll
function Folk.help(self: any, way: { Vector3 }, done: (() -> ())?, ball: any)
	local seat: CFrame? = self.seat
	self:want(nil)
	self.sulking, self.bit = false, nil
	self.cross = nil
	if self.item == "cocoa" then
		self:clear("cocoa")
	end
	if seat then
		self:queue({ kind = "down" })
	end
	local there = table.clone(way)
	local last = there[#there]
	-- it stops in front of the ball, not in it
	local prev = if #there > 1
		then there[#there - 1]
		elseif seat then floorOf(self, seat).Position
		else self.root.Position
	local d = v3(prev.X - last.X, 0, prev.Z - last.Z)
	local side = if d.Magnitude > 0.1 then d.Unit else Vector3.zAxis
	local where: any = if type(ball) == "function" then (ball :: () -> any)() else ball
	if typeof(where) == "CFrame" then
		local look = (where :: CFrame).LookVector
		local face = v3(look.X, 0, look.Z)
		if face.Magnitude > 0.1 then
			face = face.Unit
			-- coming from behind it goes round, not through
			if side:Dot(face) < 0.35 then
				local across = v3(-face.Z, 0, face.X)
				across *= if across:Dot(d) >= 0 then 1 else -1
				there[#there] = last + across * 2.6 + face * 0.4
				table.insert(there, last)
			end
			side = face
		end
	end
	there[#there] = last + side * 2.42
	self:queue({ kind = "walk", points = there, speed = BusPlan.KID_RUN * 0.8 })
	self:queue({ kind = "tug", ball = ball or (last + v3(0, 1.4, 0)) })
	if done then
		self:queue({ kind = "call", call = done })
	end
	self:queue({ kind = "cheer" })
	if seat then
		local back = {}
		for i = #there - 1, 1, -1 do
			table.insert(back, there[i])
		end
		table.insert(back, (floorOf(self, seat) * cf(0, 0, -(self.rig.front or 1.5))).Position)
		self:queue({ kind = "walk", points = back, speed = BusPlan.KID_WALK * 1.3 })
		self:queue({ kind = "climb", seat = seat })
	end
end
-- Without `lying` it is held up and kicks. Asleep, frozen or lying = true: across both arms, by = the middle of the arms,
-- looking the way the carrier looks. ear = where the ear is that it holds on to (nothing: a fold of the coat)
function Folk.carried(self: any, by: (() -> CFrame)?, lying: boolean?, ear: (() -> Vector3)?)
	local was = self.holder and self.lying
	if by and (lying or (lying == nil and (self.wish == "asleep" or (self.ice or 0) > 0.3))) then
		-- from one pair of arms into the next, or up from the bench: it glides, it never jumps
		self.lieFrom, self.lieK = self.root * (if was then CFrame.identity else cf(0, 0, 0)), 0
		self.lying, self.lyingEar = true, ear
	else
		self.lying, self.lyingEar, self.lieFrom, self.armY = false, nil, nil, nil
	end
	self.holder = by
	for _, p in self.pieces do
		if p.joint == "bag" then
			self:show(p, not self.lying) -- nobody sleeps on a school bag
		end
	end
	if by then
		self.todo, self.seat, self.s, self.leader, self.tugging = {}, nil, 0, nil, false
	elseif was then
		-- put down: upright on the floor below, and the others see to it that it stands well
		local p, look = self.root.Position, self.root.UpVector
		self:place(cf(p) * ang(0, math.atan2(look.X, look.Z), 0))
	end
end
-- Holds your paw and walks beside you on the ground. Sleeping kids wake up and walk; fakes wriggle and tug back.
function Folk.lead(
	self: any,
	by: ((
	) -> {
		foot: Vector3,
		right: Vector3,
		look: Vector3,
		hand: Vector3,
		at: Vector3?, -- walk there instead of on the right
		mirror: boolean?, -- its right paw is held, not the left
		other: Vector3?, -- ... and somebody else has the other one
		swing: number?, -- 0 to 1: it flies up between the two (Sim/Beside)
	})?,
	tug: boolean?
)
	if self.flung then
		self.flung, self.air = false, 0
	end
	self.holder, self.lying, self.lyingEar, self.lieFrom = nil, false, nil, nil
	self.leader = by
	self.tugging = by ~= nil and tug == true
	self.via = nil
	if by then
		local seat: CFrame? = self.seat
		if seat and -seat.LookVector.Z > 0.9 then
			-- out of its row first, past the knees of its neighbour and not through them
			local p = (seat * cf(0, -BusPlan.SEAT_Y, BusPlan.WAY_IN)).Position
			self.via = { p, v3(BusPlan.stand(p).X, p.Y, p.Z) }
		end
		self.todo, self.seat, self.s, self.air = {}, nil, 0, 0
		if self.wish == "asleep" then
			self:asleep(false)
		end
	end
end

-- A grown-up takes a sleeping kid out of somebody's arms into its own and keeps it. nil: gives it back (nobody holds it then)
function Folk.hold(self: any, kid: any, done: (() -> ())?)
	local h = self.holding
	if not kid then
		self.holding = nil
		if h and not h.kid.gone then
			h.kid:carried(nil)
		end
		return
	end
	self.bit, self.waving, self.hugging = nil, 0, nil
	self.holding = { kid = kid, t = 0 }
	self:say("ahh")
	kid:carried(
		function()
			return (self.J.body or self.root) * cf(-0.06, 0.8, -1.2)
		end,
		true,
		function()
			-- an ear, if there is one at hand; the edge of the scarf otherwise
			local J = self.J
			return if J.head then (J.head :: CFrame) * v3(-0.62, 0.36, -0.42) else self.root.Position
		end
	)
	task.delay(1.4, function()
		if not self.gone and done then
			done()
		end
	end)
end

-- Frozen stiff (k = 1), thawing beside the heater (k falls), free again (0 or nothing): then it shivers once from head to foot
function Folk.frozen(self: any, k: number?)
	local to = clamp(k or 0, 0, 1)
	if to > 0 and (self.iceTo or 0) == 0 then
		self:want(nil)
		self.bit, self.waving = nil, 0
	end
	self.iceTo = to
end
-- It has caught a cold: a red nose, and every now and then a sneeze. The caller makes the neighbours catch it
function Folk.sniffle(self: any, on: boolean?)
	self.cold = if on == false then nil else self.t + 2 + self.rng:NextNumber(0, 3)
	self:chill()
end

-- one sneeze, now
function Folk.sneeze(self: any)
	self:start("sneeze")
end
-- It has had enough and packs: the bag is full to bursting. Off again when somebody has talked it round
function Folk.packed(self: any, on: boolean?)
	local full = on ~= false
	if (self.full or false) == full then
		return
	end
	self.full = full
	for _, p in self.pieces do
		if p.joint == "bag" then
			local k = if full then 1.24 else 1 / 1.24
			p.part.Size *= k
			for _, c in p.copies do
				c.Size *= k
			end
		end
	end
end

-- frost on the cap, a blue nose, everything a little blue: as much of it as there is ice
local COLD = Color3.fromHex("A9D3FF")
function Folk.chill(self: any)
	local k: number = self.ice or 0
	local red = self.cold ~= nil and k < 0.05
	if not self.frost and k > 0.02 or red ~= (self.redNose or false) then
		for _, joint in { "frost", "snout" } do
			self:drop(joint)
		end
		self.frost, self.redNose = {}, red
		if self.rig.tip then
			local nose = Frost.nose(self.rig, red)
			self.frost.nose = self:add(nose, "snout", cf((nose:GetAttribute("Offset") :: Vector3?) or ZERO))
		end
		if self.rig.cap and not red then
			local crust = Frost.cap(self.rig.capSize or 1)
			self.frost.cap = self:add(crust, "frost", cf((crust:GetAttribute("Offset") :: Vector3?) or ZERO))
		end
		k = self.ice or 0 -- time has passed while the first one was made
	end
	local f = self.frost
	if f then
		for _, p in f do
			p.full = p.full or p.base
			local m = if red then 1 else clamp(k * 1.7, 0.02, 1)
			p.base = p.full * m
			self:show(p, red or k > 0.02)
		end
	end
	self.sized = true
	for _, p in self.pieces do
		if p.joint ~= "snout" and p.joint ~= "frost" and p.joint ~= "iris" then
			p.dye = p.dye or p.part.Color
			local c = (p.dye :: Color3):Lerp(COLD, 0.72 * k)
			p.part.Color = c
			for _, q in p.copies do
				q.Color = c
			end
		end
	end
end

-- Home at last. The grown-up spreads its arms, the kid runs, jumps, is swung round once and put down; then both wave
function Folk.hug(self: any, kid: any, done: (() -> ())?)
	kid:want(nil)
	kid.sulking, kid.bit, kid.waving = false, nil, 0
	self.bit, self.waving = nil, 0
	self.hugging = { kid = kid, t = 0, yaw = yawOf(self.root), done = done }
	self.gaze, self.nextGaze = { who = kid }, self.t + 9
	local front = (self.root * cf(0, 0, -2.6)).Position
	if kid.seat then
		kid:queue({ kind = "down" })
	end
	kid:queue({ kind = "walk", points = { front }, speed = BusPlan.KID_RUN })
	kid:queue({ kind = "leap", from = front, to = (self.root * cf(0, 1.75, -1.0)).Position, t = 0.34 })
	kid:queue({
		kind = "call",
		call = function()
			local h = self.hugging
			if self.gone or kid.gone or not h or h.kid ~= kid then
				return
			end
			h.held = 0
			kid.hugged = true
			kid:say("giggle")
			self:say("ahh")
			kid:carried(function()
				return (self.J.body or self.root) * cf(0, 0.98, -0.98) * ang(0, pi, 0)
			end)
		end,
	})
end
function Folk.sing(self: any, seconds: number?)
	self:start("sing", seconds or 4)
end
function Folk.cheer(self: any)
	self:start("cheer")
	self:say("giggle")
end

function Folk.want(self: any, what: string?)
	if self.wish == what then
		return
	end
	self.wish = what
	self.loft = nil
	self.bit = nil
	self.sulking = false
	if what ~= "fight" then
		self.cross = nil
	end
	self.nextNoise = self.t + 0.3
	if what then
		self:say(what)
	end
end
function Folk.fight(self: any, other: any?)
	if other then
		self:want("fight")
		self.cross = other
		if other.cross ~= self then
			other:want("fight")
			other.cross = self
		end
	elseif self.wish == "fight" then
		local o = self.cross
		self:want(nil)
		if o and o.cross == self then
			o:want(nil)
		end
	end
end
function Folk.asleep(self: any, on: boolean)
	if on then
		self:want("asleep")
	elseif self.wish == "asleep" then
		self:want(nil)
		self:start("wake")
	end
end
function Folk.sulk(self: any, on: boolean?)
	self:want(nil)
	self.sulking = on ~= false
	if self.sulking then
		self:say("sulk")
	end
end
function Folk.mood(self: any, k: number)
	self.happy = clamp(k, 0, 1)
end
function Folk.lean(self: any, x: number)
	self.bend = clamp(x, -1.5, 1.5)
end
function Folk.brake(self: any, k: number)
	self.stop = clamp(k, 0, 1)
end
-- A grown-up at its door: one arm up, a few slow swings
function Folk.greet(self: any, seconds: number?, left: boolean?)
	self.waving, self.waveLeft, self.waveSoft = seconds or 2.6, left == true, true
	self:say("hello", 0.6)
end
-- a small nod with a smile
function Folk.nod(self: any)
	self:start("nod")
end
-- a paw on the cap of the kid in front of it, for so many seconds
function Folk.pat(self: any, kid: any, seconds: number?)
	self.patting = { kid = kid, t = 0, long = seconds or 3 }
end
-- left: with the other hand, for whoever has somebody standing at the right
function Folk.wave(self: any, seconds: number?, left: boolean?)
	self.waving, self.waveLeft, self.waveSoft = seconds or 1.8, left == true, false
	self:say("hello")
end
-- What the kid in the costume has in its bag (TripTypes.Loot). nil: only sweets
function Folk.bag(self: any, what: string?)
	if self.loot == what then
		return
	end
	self.loot = what
	if self.info.setup and self.costume then
		task.spawn(Costume.fill, self, what)
		if what then
			self:start("giggle")
		end
	end
end
function Folk.giggle(self: any)
	self:start("giggle")
end
-- a fake on its way to the switches: low and quick, paws at its chest
function Folk.sneak(self: any, on: boolean?)
	self.sneaks = on ~= false
end
-- a kid that wants to press a button: upright, with one paw out for it
function Folk.eager(self: any, on: boolean?)
	self.eagers = on ~= false
end
function Folk.proud(self: any)
	self:start("proud")
end
-- grabbed although it is a real kid
function Folk.offended(self: any)
	self:start("offended")
	self:say("grab")
end
-- refused at the bus door: stamps, crosses arms, huffs
function Folk.huff(self: any)
	self:start("huff")
	self:say("sulk")
end
-- refused fake spits goo
function Folk.spit(self: any)
	self:start("spit")
	self:say("squeak")
end
function Folk.squeak(self: any)
	self:start("squeak")
	self:say("squeak")
end

function Folk.start(self: any, bit: string, long: number?)
	local own = self.info.long
	self.bit, self.bitT, self.bitLong = bit, 0, long or (own and own[bit]) or Folk.LONG[bit] or 2
	if bit == "giggle" or bit == "yawn" or bit == "sneeze" then
		self:say(bit)
	end
end

-- moves its mouth and nods along for as long as somebody reads or hears its line
function Folk.talk(self: any, seconds: number?)
	self.talking = seconds or 3
end
-- Marge. Three knocks on the glass at a place in the world, then a wave: off you go
function Folk.knock(self: any, at: Vector3?)
	self.knockAt = at
	self:start(if self.info.bits then "knock" else "wake")
end
-- reaches up to a cord, pulls it; done at the click
function Folk.cord(self: any, at: Vector3?, done: (() -> ())?)
	self.cordAt, self.cordDone = at, done
	if self.info.bits then
		self:start("cord")
	elseif done then
		task.spawn(done)
	end
end
function Folk.pleased(self: any)
	self:start(if self.info.bits then "ear" else "proud")
end

function Folk.clear(self: any, what: string?)
	if not what or what == "blanket" then
		self:drop("blanket")
	end
	if not what or what == "cocoa" then
		self:drop("mug")
		self:drop("cocoa")
	end
	if what == "water" then
		self:drop("cocoa")
	end
	if not what or what == "candy" then
		self:drop("candy")
	end
	if not what or self.item == what then
		self.item = nil
	end
end
function Folk.receive(self: any, item: string, honest: boolean): number
	if item == "candy" or item == "medicine" then
		-- a spoonful goes the same way as a candy
		self:clear("cocoa")
		self:clear("candy")
		self.sulking = false
		self.item, self.honest, self.since = "candy", honest, 0
		self.sq.v += if honest then 3 else 4.5
		if honest then
			self:say("thanks")
		end
		local part, off = Goods.part(item)
		if part then
			self:add(part, "candy", off)
		end
		return if honest then 2.2 else 2.8
	end
	if item == "water" and honest then
		-- it is in the bowl (fill), nothing to hold: a splash, a wriggle and a thank-you nod
		if self.wish == "dry" then
			self:want(nil)
		end
		self.sulking = false
		self.sq.v += 3
		self:say("thanks")
		self:start("nod")
		Puff.drops(self:head() * v3(0, 1.5, -0.2), Color3.fromHex("8FD6E8"), 9, 3, 0.12)
		return 2
	end
	self:clear()
	if item == "tea" then
		item = "cocoa"
	end
	if self.wish == "cold" or self.wish == "thirsty" then
		self:want(nil)
	end
	self.sulking = false
	self.item, self.honest, self.since = item, honest, 0
	self.sq.v += 3
	self:say("thanks")
	if item == "water" then
		local part, off = Goods.part("waterfloat")
		if part then
			self:add(part, "cocoa", off)
		end
		return 5
	end
	if item == "blanket" then
		local part, off = Goods.wrapped()
		if part then
			local k = self.rig.wrap or v3(1, 1, 1)
			part.Size *= k
			self:add(part, "blanket", cf(off.Position * k))
		end
		noise("blanket", self:head().Position)
		return 2
	end
	for _, name in { "mug", "cocoa" } do
		local part, off = Goods.part(if name == "cocoa" and not honest then "float" else name)
		if part then
			self:add(part, name, off)
		end
	end
	noise("mug", self:head().Position)
	return 5
end

-- how full the bowl of a fish is. Everybody else has none
function Folk.fill(self: any, level: number)
	local fill: any = self.info.fill
	if fill ~= nil then
		(fill :: any)(self, level)
	end
end

function Folk.bowl(self: any, on: boolean, by: any?, now: boolean?)
	Bowl.set(self, on, by, now)
end

function Folk.card(self: any, model: Model?, side: number?, to: (() -> Vector3?)?)
	if self.cardModel and self.cardModel ~= model then
		self.cardModel:Destroy()
	end
	self.cardModel, self.cardParts = model, nil
	self.cardSide, self.cardTo = side, to
	if model then
		local list: { BasePart }, offs: { CFrame } = {}, {}
		local pivot = model:GetPivot()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide = true, false
				table.insert(list, d :: BasePart)
				offs[#list] = pivot:ToObjectSpace((d :: BasePart).CFrame)
			end
		end
		model.Parent = self.model
		self.cardParts = { list = list, offs = offs, at = table.create(#list, CFrame.identity) }
		self.cardK = 0
	end
end

-- lean, only for "hands": -1 close to its own scarf, 1 held out to somebody on that side (-1 left, 1 right)
function Folk.walkie(self: any, how: string?, nika: boolean?, lean: number?, side: number?)
	local r = self.radio
	if not how or r and r.nika ~= (nika == true) then
		self:drop("walkie")
		self.radio = nil
	end
	if not how then
		return
	elseif self.radio then
		self.radio.how, self.radio.lean, self.radio.side = how, lean, side
		return
	end
	self.radio = { how = how, nika = nika == true, noise = 0, lean = lean, side = side }
	local part, off = Goods.part(if nika then "walkie_nika" else "walkie")
	if part and self.radio and not self.gone then
		self:drop("walkie") -- asked twice while it was being carved
		self:add(part, "walkie", off)
	end
end
-- the Buckley sisters hold paws (Kids/Cow), if they sit side by side
function Folk.paws(self: any, seconds: number)
	self.pawsTill = self.t + seconds
end
function Folk.crackle(self: any)
	if self.radio then
		self.radio.noise = 0.8
		Walkie.crackle((self.J.walkie or self.root).Position)
	end
end
-- the same without anybody who holds it: on a window sill, or behind a paw
function Folk.humAt(at: Vector3, voice: string)
	Walkie.song(function(): Vector3?
		return at
	end, voice)
end
-- somebody at the other end hums: voice = what animal that is
function Folk.hums(self: any, voice: string)
	if self.radio then
		self.radio.noise = Walkie.BAR + 0.9
		Walkie.song(function(): Vector3?
			return if self.radio and not self.gone then (self.J.walkie or self.root).Position else nil
		end, voice)
	end
end

-- everybody near turns to look at something
function Folk.glance(at: Vector3, seconds: number?, shock: boolean?)
	for _, f in living do
		local d = (f.root.Position - at).Magnitude
		if d < 26 and d > 0.8 and f.wish ~= "asleep" then
			f.gaze = { at = at }
			f.nextGaze = f.t + (seconds or 1.6) + f.rng:NextNumber() * 0.5
			if shock then
				f.surprise = 1 + f.rng:NextNumber() * 0.4
			end
		end
	end
end

-- ---------------------------------------------------------------- changing: a puff, a plop, hops
local WISP, WISP2 = Color3.fromHex("FFF6E4"), Color3.fromHex("D9C6EE")
function Folk.become(self: any, kind: string, look: number, home: string?, done: (() -> ())?)
	local o: any = { home = home }
	task.spawn(function()
		if Folk.KINDS[kind] then
			ready(kind, look, o)
		end
		if self.gone then
			return
		end
		self:want(nil)
		self.panting = false
		self.was = { t = 0, kind = kind, look = look, o = o, done = done, mode = "become" }
		self:say("strain")
	end)
end
function Folk.plop(self: any, done: (() -> ())?)
	task.spawn(function()
		ready("alien", 1, { home = self.home } :: any)
		if self.gone then
			return
		end
		self:clear()
		self:want(nil)
		self:card(nil)
		self.sulking = false
		-- it keeps the cap of the kid it pretended to be
		self.was = { t = 0, kind = "alien", look = 1, o = { home = self.home }, done = done, mode = "plop" }
		self:say("strain")
	end)
end
function Folk.hop(self: any, to: Vector3, seconds: number)
	self.todo, self.at, self.index = {}, 0, 1
	self.panting, self.holder = false, nil
	local from = self.root.Position
	if self.seat then
		from = (self.J.body or self.root).Position - v3(0, self.rig.hip, 0)
		self.seat, self.s = nil, 0
	end
	local d = to - from
	if v3(d.X, 0, d.Z).Magnitude > 0.05 then
		self.root = CFrame.lookAt(from, from + v3(d.X, 0, d.Z))
	end
	self:queue({ kind = "hop", from = from, to = to, t = seconds })
	self:say("hop")
end
function Folk.pant(self: any, on: boolean?)
	self.panting = on ~= false
end

-- which way the change goes on; returns the size it has right now
function Folk.changing(self: any, dt: number): Vector3
	local w = self.was
	local before = w.t
	w.t += dt
	local t = w.t
	local plop = w.mode == "plop"
	-- swells and trembles, then bang
	local bang = if plop then 0.42 else 0.3
	if t < bang then
		local k = t / bang
		if plop then
			local tremble = sin(t * 70) * 0.05 * k
			local puffed = 1 + 0.42 * k ^ 2
			return v3(puffed + tremble, puffed * (1 - 0.1 * k) - tremble, puffed + tremble)
		end
		-- turns into a thin wobbling pillar
		return v3(1 - 0.5 * k ^ 2, 1 + 0.45 * k ^ 2, 1 - 0.5 * k ^ 2)
	end
	if before < bang then
		local mid = self.root.Position + v3(0, (if self.seat then BusPlan.SEAT_Y else 0) + 1.2, 0)
		local colours = self:colours()
		self:dress(w.kind, w.look, w.o)
		if plop then
			Puff.cloud(mid, 2.8, WISP, WISP2, 18)
			Puff.bits(mid, colours, 22, 9)
			Puff.drops(mid, Color3.fromHex("B7E36B"), 8, 7, 0.17)
			noise("plop", mid)
			Folk.glance(mid, 2, true)
		else
			Puff.cloud(mid, 2.1, WISP, WISP2, 13)
			noise("puff", mid)
		end
		if self.info.thing then
			-- a thing does not sit
			self.seat, self.s, self.todo = nil, 0, {}
		end
		self.surprise = 0
		self.shock = if plop then 1.6 else 0
		self.sq.x, self.sq.v = if plop then 0.45 else 0.3, if plop then 9 else 7
		if w.done then
			task.spawn(w.done)
		end
	end
	if t > bang + 0.9 then
		self.was = nil
	end
	return Vector3.one
end

function Folk.colours(self: any): { Color3 }
	local out = self.info.paper
	return out
		or {
			Color3.fromHex("D9604B"),
			Color3.fromHex("F6E7C6"),
			Color3.fromHex("2F3B63"),
			Color3.fromHex("E9B95A"),
			Color3.fromHex("5E8C67"),
		}
end

-- ---------------------------------------------------------------- where it goes
function Folk.act(self: any, dt: number)
	local step = self.todo[1]
	self.pace *= exp(-dt * 10)
	if not step then
		self.air = 0
		return
	end
	if step.kind == "down" and self.beltTo == 1 and self.at == 0 then
		-- first the belt, then the feet
		step = { kind = "unbuckle" }
		table.insert(self.todo, 1, step)
	end
	local rig = self.rig
	local kind = step.kind
	local first = self.at == 0
	self.at += dt
	local over = false
	if kind == "walk" then
		local points = step.points :: { Vector3 }
		local to = points[self.index]
		if not to then
			over = true
		else
			local here = self.root.Position
			local flat = v3(to.X - here.X, 0, to.Z - here.Z)
			local left = flat.Magnitude
			local speed: number = step.speed
			-- it does not stop at every corner
			if left < (if self.index < #points then 0.35 else 0.06) then
				self.index += 1
				over = self.index > #points
			else
				local dir = flat / left
				local now = yawOf(self.root)
				local turn = wrap(math.atan2(-dir.X, -dir.Z) - now)
				now += turn * min(1, dt * 11)
				local move = min(left, speed * dt * clamp(1.2 - abs(turn) * 0.45, 0.4, 1))
				local y = here.Y + (to.Y - here.Y) * move / left
				self.root = cf(here.X + dir.X * move, y, here.Z + dir.Z * move) * ang(0, now, 0)
				self.fast = speed
				local stride = (rig.stride or 1) * (0.7 + speed * 0.06)
				local before = self.phase // pi
				self.phase += move / stride * pi
				if self.phase // pi ~= before then
					self:say("step", 0.6)
					if rig.gait == "hop" then
						self.sq.v -= 2.2
					end
				end
				self.pace += (1 - self.pace) * min(1, dt * 14)
			end
		end
	elseif kind == "climb" or kind == "down" then
		local seat: CFrame = step.seat or self.seat
		if not seat then
			over = true
		else
			local up = kind == "climb"
			local low = floorOf(self, seat)
			if first then
				step.from = if up then self.root else low * cf(0, 0, -(rig.front or 1.5))
				if up then
					self.sq.v -= 4
				else
					self.s = 1
				end
				self.sat = seat
			end
			local crouch = 0.16
			local k = clamp((self.at - crouch) / 0.42, 0, 1)
			local e = ease(k)
			if k > 0 then
				self.seat = seat
			end
			self.s = if up then e else 1 - e
			local a, b = step.from :: CFrame, low
			local from, to = if up then a.Position else b.Position, if up then b.Position else a.Position
			local p = from:Lerp(to, e)
			-- in the air it turns to where the seat looks
			local y0, y1 = yawOf(a), yawOf(low)
			local turn = if up then y0 + wrap(y1 - y0) * ease(k * 1.2) else y1
			self.root = cf(p) * ang(0, turn, 0)
			self.air = sin(k * pi) * (if up then 0.95 else 0.5)
			if k > 0 and self.at - dt <= crouch then
				self:say("hop", 0.6)
			end
			if k >= 1 then
				over = true
				self.air = 0
				self.sq.v -= 5.5
				if up then
					self.s, self.root = 1, low
					self:buckle(true)
					noise("sit", self.root.Position)
				else
					self.s, self.seat = 0, nil
				end
			end
		end
	elseif kind == "leap" or kind == "hop" then
		local k = clamp(self.at / step.t, 0, 1)
		if first then
			self.sq.v += 6
		end
		local p = (step.from :: Vector3):Lerp(step.to, k)
		local high = if kind == "hop"
			then 2.2 + (step.to - step.from).Magnitude * 0.12
			else 1 + (step.to - step.from).Magnitude * 0.1
		self.root = cf(p) * self.root.Rotation
		self.air = 4 * k * (1 - k) * high
		self.flight = k
		if k >= 1 then
			over = true
			self.air, self.flight = 0, nil
			self.root = cf(step.to) * self.root.Rotation
			self.sq.v -= if kind == "hop" then 9 else 5
			if kind == "hop" then
				noise("splat", step.to)
				Puff.drops(step.to + v3(0, 0.2, 0), Color3.fromHex("CDB4EE"), 6, 4, 0.13)
			end
		end
	elseif kind == "tug" then
		local ball: any = step.ball
		local where: any = if type(ball) == "function" then (ball :: () -> any)() else ball
		local at: Vector3 = if typeof(where) == "CFrame" then where.Position else where
		self.ball = at
		local dir = at - self.root.Position
		local now = yawOf(self.root)
		now += wrap(math.atan2(-dir.X, -dir.Z) - now) * min(1, dt * 12)
		self.root = cf(self.root.Position) * ang(0, now, 0)
		self.tug = min(self.at, 3)
		if self.at >= 3 then
			-- it gives, all at once
			over, self.tug, self.pulling = true, nil, 0
			self.sq.v += 6
			self:say("ahh")
			Puff.bits(at + v3(0, 0.8, 0), self:colours(), 8, 5)
		end
	elseif kind == "cheer" then
		-- flies back a step and lands on its bottom, looks, laughs, jumps up with both arms in the air
		local u = self.at
		local before = u - dt
		if u < 0.3 then
			self.root *= cf(0, 0, dt * 3.6)
			self.air = sin(u / 0.3 * pi) * 0.5
		else
			self.air = if u > 1.35 then abs(sin((u - 1.35) * pi * 2.2)) * 0.5 else 0
		end
		self.fell = min(1, u / 0.12) * (1 - ease((u - 1.12) / 0.2))
		self.fellAt = u
		if before < 0.3 and u >= 0.3 then
			self.sq.v -= 10
			noise("sit", self.root.Position)
			Puff.cloud(self.root.Position + v3(0, 0.15, 0), 0.8, Color3.fromHex("F4E8D2"), Color3.fromHex("D9C3A0"), 7)
		end
		if before < 0.72 and u >= 0.72 then
			self:say("giggle")
		end
		if before < 1.2 and u >= 1.2 then
			self:start("cheer", 1.5)
		end
		over = u > 2.71
		if over then
			self.air, self.fell = 0, nil
		end
	elseif kind == "turn" then
		local now = yawOf(self.root)
		self.root = cf(self.root.Position) * ang(0, now + wrap(step.yaw - now) * min(1, dt * 9), 0)
		over = self.at > 0.35
	elseif kind == "unbuckle" then
		if first then
			self:buckle(false)
		end
		over = self.at > 0.6
	elseif kind == "wait" then
		over = self.at > step.t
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

function Folk.turn(self: any, to: Vector3)
	local d = to - self.root.Position
	self:queue({ kind = "turn", yaw = math.atan2(-d.X, -d.Z) })
end

-- ---------------------------------------------------------------- every frame
function Folk.step(self: any, dt: number)
	if self.gone then
		return
	end
	self.debt += min(dt, 0.25)
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame else CFrame.identity
	local to = self.root.Position + v3(0, 2, 0) - eye.Position
	local far = to.Magnitude
	-- nobody looks this way: 60 times a second is enough, far away 15 times
	if not self.fresh then
		if far > 8 and eye.LookVector:Dot(to) < far * 0.4 and self.debt < 0.0165 then
			return
		elseif far > 120 and self.debt < 0.066 then
			return
		end
	end
	dt = min(self.debt, 0.1)
	self.debt = 0
	self.t += dt
	local ice, iceTo = self.ice or 0, self.iceTo or 0
	if ice ~= iceTo then
		self.ice = if iceTo > ice then min(iceTo, ice + dt * 1.6) else max(iceTo, ice - dt * 0.9)
		if self.ice == 0 then
			self:start("thaw", 1.9)
		end
		self:chill()
	end
	if self.cold and self.t > self.cold and not self.bit and (self.ice or 0) == 0 then
		self.cold = self.t + self.rng:NextNumber(8, 13)
		self:start("sneeze", 2.1)
	end
	self:act(dt)
	if self.belt ~= self.beltTo or self.s < 0.95 and self.belt > 0 then
		if self.s < 0.95 or not self.seat then
			self.beltTo = 0 -- picked up out of its seat
		end
		self.belt = if self.beltTo > self.belt then min(1, self.belt + dt / 0.85) else max(0, self.belt - dt / 0.5)
	end
	local size = Vector3.one
	if self.was then
		size = self:changing(dt)
	end
	push(self.sq, 1, 260, 15, dt)
	local y = clamp(self.sq.x, 0.35, 1.7)
	local x = 1 + (1 - y) * 0.55
	self.scale = size * v3(x, y * (self.crouch or 1), x)
	local own: any = self.info.pose
	if own ~= nil then
		(own :: any)(self, dt, eye, far)
	else
		self:pose(dt, eye, far)
	end
	self:apply()
	self.fresh = false
end

function Folk.apply(self: any)
	local J = self.J
	if not self.parts then
		self.parts, self.live = {}, {}
		for _, t in self.twins do
			t.parts, t.from, t.at = {}, {}, {}
		end
		for _, p in self.pieces do
			if p.on then
				table.insert(self.parts, p.part)
				table.insert(self.live, p)
				for i, c in p.copies do
					local t = self.twins[i]
					table.insert(t.parts, c)
					table.insert(t.from, #self.parts)
				end
			end
		end
		self.frames = table.create(#self.parts, CFrame.identity)
		self.sized = true
	end
	local frames: { CFrame } = self.frames
	local s: Vector3 = self.scale
	local root: CFrame = self.root
	local odd = abs(s.Y - 1) > 0.006 or abs(s.X - 1) > 0.006
	if odd or self.sized then
		-- squashed or stretched from the ground, or from the cushion
		local foot: CFrame = self.pivot or root
		for i, p in self.live :: { Piece } do
			local at: CFrame = (J[p.joint] or root) * p.off
			if odd then
				local rel = foot:ToObjectSpace(at)
				at = foot * (cf(rel.Position * s) * rel.Rotation)
			end
			frames[i] = at
			local size = p.base * (if odd then s else Vector3.one)
			p.part.Size = size
			for _, c in p.copies do
				c.Size = size
			end
		end
		self.sized = odd
	else
		for i, p in self.live :: { Piece } do
			frames[i] = (J[p.joint] or root) * p.off
		end
	end
	workspace:BulkMoveTo(self.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	local card = self.cardParts
	if card and J.card then
		for i, off in card.offs do
			card.at[i] = J.card * off
		end
		workspace:BulkMoveTo(card.list, card.at, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if self.t < self.twinAt then
		return
	end
	self.twinAt = self.t + 0.0155
	for _, t in self.twins do
		for i, from in t.from do
			t.at[i] = frames[from]
		end
		if t.world then
			(t.world :: WorldRoot):BulkMoveTo(t.parts, t.at, Enum.BulkMoveMode.FireCFrameChanged)
		else
			for i, part in t.parts do
				part.CFrame = t.at[i]
			end
		end
	end
end

function Folk.destroy(self: any)
	if self.gone then
		return
	end
	self.gone = true
	local i = table.find(living, self)
	if i then
		table.remove(living, i)
	end
	self:card(nil)
	self.model:Destroy()
	for _, t in self.twins do
		t.model:Destroy()
	end
	for _, p in self.pieces do
		p.part:Destroy()
		for _, c in p.copies do
			c:Destroy()
		end
	end
end

Folk.tools = {
	push = push,
	chase = chase,
	ease = ease,
	hill = hill,
	wrap = wrap,
	yawOf = yawOf,
	limb = limb,
	bones = bones,
	noise = noise,
}
Folk.thing = Goods.thing
-- Folk.peek(box, n, size?) or Folk.peek(parent, box, n, size?)
Folk.peek = function(a: any, b: any, c: any, d: any): any
	local Peek = (require :: any)(script:FindFirstChild("Peek"))
	if typeof(a) == "CFrame" then
		return Peek.new(Folk, workspace, a, b or 0, c)
	end
	return Peek.new(Folk, a, b, c or 0, d)
end
-- the Tapper: false = he gives up
function Folk.tap(self: any, on: boolean?)
	self.knocking, self.round = on ~= false, if on == false then 6 else 0
end
(require :: any)(script:FindFirstChild("Pose"))(Folk)

return Folk
