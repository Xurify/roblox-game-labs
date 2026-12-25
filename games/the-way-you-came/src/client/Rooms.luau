--!strict
-- What stands in the far rooms of nights 4 to 10. The rules are in Sim/Tricks; this only draws them.
--   local r = Rooms.new(ctx)       ctx = { folder, origin, plan, loop, mood, me, prints, front }
--   r:hear(d)                      "trick" from the server
--   r:step(now, dt, o)             o as in Elsewhere, plus inside, friends = ids in here, rank = which of them you are (0, 1 ..),
--                                  glow = the clue glows by now
--   r:allow(i, pos, look)          may this door open for you
--   r.put                          where the train takes you: a place in the world, or nil
--   r:leave() / r:destroy()
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Lies = require(Shared.Sim.Lies)
local Tricks = require(Shared.Sim.Tricks)
local Figure = require(script.Parent.Figure)
local Make = require(script.Parent.House.Make)
local Patterns = require(script.Parent.House.Patterns)
local Person = require(script.Parent.Person)

local Rooms = {}
Rooms.__index = Rooms
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local rgb, Mat = Color3.fromRGB, Enum.Material
local part = Make.part
local pi = math.pi
local CREAM, RED, GOLD, NAVY = rgb(244, 234, 208), rgb(214, 62, 62), rgb(236, 178, 74), rgb(38, 48, 106)

export type Rooms = typeof(setmetatable(
	{} :: {
		c: any,
		kind: string,
		state: any,
		who: any,
		folder: Folder,
		bits: { [string]: any },
		figure: Figure.Figure?,
		put: Vector3?,
		prompt: Vector3?, -- dance here
		dark: any?,
		gone: boolean,
		on: (string, Vector3?) -> (),
	},
	Rooms
))

local function round(p: BasePart): BasePart
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end
-- a flat disc on the floor
local function disc(into: Instance, at: CFrame, r: number, h: number, color: Color3, mat: Enum.Material): BasePart
	local p = part(into, v3(h, r * 2, r * 2), at * ang(0, 0, pi / 2), color, mat);
	(p :: any).Shape = Enum.PartType.Cylinder
	return p
end
local function light(into: Instance, range: number, bright: number, color: Color3): PointLight
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = range, bright, color
	l.Parent = into
	return l
end
-- a heart, a star's plain cousins: what hangs on the doors of night 6. at looks out of the door
local function sign(into: Instance, at: CFrame, what: string, color: Color3, mat: Enum.Material): { BasePart }
	if what == "heart" then
		return {
			part(into, v3(1, 1, 0.12), at * ang(0, 0, pi / 4), color, mat),
			disc(into, at * cf(-0.36, 0.36, 0) * ang(pi / 2, 0, 0), 0.5, 0.12, color, mat),
			disc(into, at * cf(0.36, 0.36, 0) * ang(pi / 2, 0, 0), 0.5, 0.12, color, mat),
		}
	elseif what == "ball" then
		return { disc(into, at * ang(pi / 2, 0, 0), 0.75, 0.12, color, mat) }
	elseif what == "square" then
		return { part(into, v3(1.3, 1.3, 0.12), at, color, mat) }
	elseif what == "diamond" then
		return { part(into, v3(1.1, 1.1, 0.12), at * ang(0, 0, pi / 4), color, mat) }
	end
	return {
		part(into, v3(1.5, 0.45, 0.12), at, color, mat),
		part(into, v3(0.45, 1.5, 0.12), at, color, mat),
	}
end

local build: { [string]: (Rooms) -> () } = {}
local tick: { [string]: (Rooms, number, number, any) -> () } = {}
local hear: { [string]: (Rooms, any) -> () } = {}

-- ------------------------------------------------------------------ 4: the toy train
function build.train(self: Rooms)
	local c, loop, into = self.c, self.c.loop, self.folder
	local o: Vector3 = c.origin
	local mid = (loop.x0 + loop.x1) / 2
	local track = loop.exits[1].x
	local wallZ = loop.z0 + 23
	-- giant books, spine to spine: nobody climbs over them. A tunnel for the train
	local x, i = loop.x0, 0
	local colours = { RED, NAVY, rgb(70, 140, 110), GOLD, rgb(150, 90, 160), rgb(60, 120, 170) }
	while x < loop.x1 - 0.1 do
		i += 1
		local w = math.min(5 + (i * 7 % 4), loop.x1 - x)
		if x < track + 4 and x + w > track - 4 then
			if x < track - 4 then
				w = track - 4 - x
			else
				x = track + 4
				continue
			end
		end
		local h = 19 + (i * 5 % 7)
		local color = colours[i % #colours + 1]
		part(into, v3(w - 0.15, h, 12), cf(o + v3(x + w / 2, h / 2, wallZ)), color, Mat.Fabric, true)
		for _, y in { 0.14, 0.2, 0.84 } do
			part(into, v3(w - 0.1, 0.4, 0.1), cf(o + v3(x + w / 2, h * y, wallZ + 6.05)), GOLD, Mat.SmoothPlastic)
		end
		x += w
	end
	part(into, v3(8, 14, 12), cf(o + v3(track, 9 + 7, wallZ)), rgb(120, 78, 52), Mat.Wood, true) -- a block over the tunnel
	for s = -1, 1, 2 do
		part(into, v3(0.5, 9, 12), cf(o + v3(track + s * 3.8, 4.5, wallZ)), rgb(120, 78, 52), Mat.Wood, true)
	end
	-- only the train goes through
	local stop = part(into, v3(8, 10, 1), cf(o + v3(track, 5, wallZ + 5)), RED, nil, true)
	stop.Transparency = 1
	self.bits.stop = stop
	-- rails
	for z = loop.z0 + 4, loop.z0 + 42, 1.8 do
		part(into, v3(5, 0.16, 0.7), cf(o + v3(track, 0.08, z)), rgb(140, 92, 58), Mat.Wood)
	end
	for s = -1, 1, 2 do
		part(into, v3(0.3, 0.3, 39), cf(o + v3(track + s * 1.7, 0.28, loop.z0 + 23)), rgb(196, 200, 212), Mat.Metal)
	end
	-- an arrow of light on the station floor would explain too much: a small ramp and a flag do
	part(into, v3(0.3, 7, 0.3), cf(o + v3(track + 4, 3.5, loop.z0 + 42)), CREAM, Mat.Wood)
	part(into, v3(2.4, 1.5, 0.12), cf(o + v3(track + 5.2, 6.2, loop.z0 + 42)), RED, Mat.Fabric)
	-- the things of a child, as big as houses
	local function block(at: Vector3, size: number, color: Color3, turn: number)
		local p =
			part(into, Vector3.one * size, cf(o + at + v3(0, size / 2, 0)) * ang(0, turn, 0), color, Mat.Wood, true)
		part(into, v3(size * 0.7, size * 0.7, size + 0.12), p.CFrame, color:Lerp(Color3.new(1, 1, 1), 0.35), Mat.Wood)
	end
	block(v3(mid + 19, 0, loop.z1 - 9), 7, GOLD, 0.3)
	block(v3(loop.x0 + 7, 0, loop.z1 - 7), 8, rgb(70, 140, 110), -0.2)
	block(v3(loop.x0 + 7, 8, loop.z1 - 7), 6, RED, 0.4)
	round(part(into, Vector3.one * 11, cf(o + v3(loop.x1 - 9, 5.5, loop.z0 + 9)), RED, Mat.SmoothPlastic, true))
	-- a table far above
	for sx = -1, 1, 2 do
		part(into, v3(4, 30, 4), cf(o + v3(mid + sx * 14 + 6, 15, loop.z0 + 6)), rgb(112, 70, 44), Mat.Wood, true)
	end
	part(into, v3(44, 2, 26), cf(o + v3(mid + 6, 31, loop.z0 + 12)), rgb(112, 70, 44), Mat.Wood)
	-- the train, 14 long, on its own
	local t = Instance.new("Model")
	t.Name = "Train"
	local function on(size: Vector3, at: CFrame, color: Color3, mat: Enum.Material): BasePart
		return part(t, size, at, color, mat)
	end
	local base = on(v3(3.8, 0.7, 6.4), cf(0, 1.2, 0), RED, Mat.SmoothPlastic)
	t.PrimaryPart = base
	-- the open wagon you sit in
	for s = -1, 1, 2 do
		on(v3(0.3, 1.3, 6.4), cf(s * 1.8, 2.1, 0), RED, Mat.SmoothPlastic)
		on(v3(0.34, 0.25, 6.5), cf(s * 1.8, 2.8, 0), GOLD, Mat.SmoothPlastic)
	end
	on(v3(3.8, 1.3, 0.3), cf(0, 2.1, -3.1), RED, Mat.SmoothPlastic)
	-- the engine before it (-z), low enough to look over
	on(v3(3.8, 0.7, 7), cf(0, 1.2, -7.4), NAVY, Mat.SmoothPlastic)
	local boiler = on(v3(4.6, 1.9, 1.9), cf(0, 2.4, -8.4) * ang(0, pi / 2, 0), rgb(70, 140, 110), Mat.SmoothPlastic);
	(boiler :: any).Shape = Enum.PartType.Cylinder
	on(v3(3.4, 1.5, 1.8), cf(0, 2.2, -5.1), NAVY, Mat.SmoothPlastic)
	on(v3(3.8, 0.25, 2.2), cf(0, 3, -5.1), GOLD, Mat.SmoothPlastic)
	disc(t, cf(0, 3.7, -9.8), 0.4, 1.1, NAVY, Mat.SmoothPlastic)
	disc(t, cf(0, 4.3, -9.8), 0.6, 0.25, GOLD, Mat.SmoothPlastic)
	for _, z in { 2.1, -2.1, -5.4, -9.4 } do
		for s = -1, 1, 2 do
			disc(t, cf(s * 1.95, 0.95, z) * ang(0, 0, pi / 2), 0.8, 0.35, GOLD, Mat.SmoothPlastic)
		end
	end
	local lamp = round(on(Vector3.one * 0.9, cf(0, 2.4, -11), rgb(255, 230, 160), Mat.Neon))
	light(lamp, 16, 1.6, rgb(255, 220, 160))
	t.Parent = into
	self.bits.train = t
	self.bits.pedals = {}
end
function hear.train(self: Rooms, s: any)
	if #self.bits.pedals == 0 then
		for i, p in s.pedals do
			local at = cf(self.c.origin + v3(p.x, 0, p.z))
			disc(self.folder, at * cf(0, 0.12, 0), 3.2, 0.24, NAVY, Mat.SmoothPlastic)
			local top = disc(self.folder, at * cf(0, 0.45, 0), 2.5, 0.5, RED, Mat.SmoothPlastic)
			light(top, 12, 0.8, rgb(255, 120, 100))
			self.bits.pedals[i] = { top = top, rest = top.CFrame }
		end
	end
end
function tick.train(self: Rooms, now: number, _dt: number, o: any)
	local s = self.state
	local loop = self.c.loop
	local k = if s then (Tricks.train(s, now)) else 0
	local z0, z1 = loop.z0 + 37, loop.z0 + 15
	local z = z0 + (z1 - z0) * k
	local at = cf(self.c.origin + v3(loop.exits[1].x, 0, z))
	self.bits.train:PivotTo(at * cf(0, 1.2, 0))
	self.put = nil
	if not s then
		return
	end
	for i, p in self.bits.pedals do
		local down = now - (s.pressed[i] or -99) < 0.6 or s.leaves and math.abs(now - s.leaves + 0.5) < 0.7
		p.top.CFrame = p.rest * cf(if down then -0.3 else 0, 0, 0)
		p.top.Material = if down or o.glow then Mat.Neon else Mat.SmoothPlastic
	end
	local riding = s.riders and table.find(s.riders, self.c.me) ~= nil and s.leaves
	if riding and now - s.leaves < Tricks.Ride + 0.1 then
		self.put = at.Position
	end
	local moving = s.leaves and now > s.leaves and now - s.leaves < Tricks.Ride
	if moving and self.bits.sang ~= s.leaves then
		self.bits.sang = s.leaves
		self.on("train", at.Position)
	end
	(self.bits.stop :: BasePart).CanCollide = not (riding and now - s.leaves < Tricks.Ride + 0.3)
end

-- ------------------------------------------------------------------ 5: the wrong kid
local OTHER = { "Leah", "Noah", "Maya", "Liam" }
local function twin(who: any, n: number): any
	-- one thing is wrong: the wool, or the hair and the face
	if n % 2 == 0 then
		local colours = { "#E0684C", "#58B0A0", "#E2B04A" }
		return { name = who.name, colour = colours[n // 2 % 3 + 1] }
	end
	local mine = Person.look(who.name).hair
	for i = 0, 3 do
		local name = OTHER[(n + i) % 4 + 1]
		if name ~= who.name and Person.look(name).hair ~= mine then
			return { name = name, colour = who.colour }
		end
	end
	return who
end
function build.kids(self: Rooms)
	local c, loop, into = self.c, self.c.loop, self.folder
	local mid = (loop.x0 + loop.x1) / 2
	-- the photo: beside the door you came in by, and one on each side wall, so that you see it from everywhere
	self.bits.photos = {}
	for i, l in { { loop.x0 + 1.3, loop.z1 - 13, -pi / 2 }, { loop.x1 - 1.3, loop.z1 - 13, pi / 2 } } do
		local at = cf(c.origin + v3(l[1], 2.6, l[2])) * ang(0, l[3], 0) -- -z looks into the room
		part(into, v3(4.2, 5, 0.2), at * cf(0, 1.9, 0.75), rgb(96, 128, 150), Mat.Fabric)
		for s = -1, 1, 2 do
			part(into, v3(0.5, 5.6, 0.6), at * cf(s * 2.2, 1.9, 0.5), GOLD, Mat.SmoothPlastic)
			part(into, v3(4.9, 0.5, 0.6), at * cf(0, 1.9 + s * 2.55, 0.5), GOLD, Mat.SmoothPlastic)
		end
		part(into, v3(4, 0.3, 1.6), at * cf(0, -0.5, 0.2), GOLD, Mat.SmoothPlastic)
		local bulb = part(into, Vector3.one * 0.3, at * cf(0, 4.4, -1.4), CREAM, Mat.Neon)
		light(bulb, 9, 1.2, rgb(255, 226, 180))
		self.bits.photos[i] = at * cf(0, -0.3, 0.1)
	end
	self.bits.kids = {}
	self.bits.bar = part(into, v3(4.4, 0.5, 0.3), cf(c.origin + v3(mid, 4, loop.z0 + 0.9)), rgb(96, 60, 40), Mat.Wood)
end
function hear.kids(self: Rooms, s: any)
	if self.bits.odd == s.odd and self.bits.kid == s.kid then
		return
	end
	local fresh = self.bits.odd == nil
	self.bits.odd, self.bits.kid = s.odd, s.kid
	local who = self.who
	if fresh then
		for i, at in self.bits.photos :: { CFrame } do
			local bits: any = self.bits
			bits["photo" .. i] = Person.new(self.folder, at, who)
		end
	end
	for _, k in self.bits.kids do
		k.person:destroy()
		k.sheet:Destroy()
	end
	self.bits.kids = {}
	for i, p in s.stools do
		local at = cf(self.c.origin + v3(p.x, 0, p.z)) * ang(0, pi, 0)
		if fresh then
			disc(self.folder, at * cf(0, 0.1, 0), 2.4, 0.2, GOLD, Mat.Wood)
		end
		local look = if i == s.kid then who else twin(who, s.odd * 3 + i)
		local person = Person.new(self.folder, at, look)
		person:stand()
		-- a sheet over a kid only your friend can see
		local sheet = Instance.new("Model")
		round(part(sheet, v3(2.6, 2.6, 2.4), at * cf(0, 3, 0), CREAM, Mat.SmoothPlastic))
		part(sheet, v3(2.5, 3, 2.3), at * cf(0, 1.5, 0), CREAM, Mat.SmoothPlastic)
		for e = -1, 1, 2 do
			round(part(sheet, v3(0.34, 0.5, 0.1), at * cf(e * 0.42, 3.2, -1.15), rgb(30, 26, 40), Mat.SmoothPlastic))
		end
		self.bits.kids[i] = { person = person, sheet = sheet, at = at, up = 1 }
	end
	self.bits.since = nil
end
function tick.kids(self: Rooms, now: number, _dt: number, o: any)
	local s = self.state
	if not s then
		return
	end
	self.bits.since = self.bits.since or now
	local new = now - self.bits.since < 1.2 -- they have just changed places: everybody under a sheet
	for i, k in self.bits.kids do
		local mine = #o.friends < 2 or (i + o.rank) % 2 == 0 or s.open
		local covered = not mine or new
		k.sheet.Parent = if covered then self.folder else nil
		k.person:hide(covered)
		if not covered then
			k.person:step(now, if o.me then self.c.origin + o.me else nil)
		end
	end
	self.bits.bar.Transparency = if s.open then 1 else 0
	if o.glow and not self.bits.lit then
		self.bits.lit = true
		self.bits.lamp = light(self.bits.bar, 0, 0, GOLD)
	end
	if self.bits.lit and s.stools[s.kid] then
		local p = s.stools[s.kid]
		if not self.bits.halo then
			self.bits.halo = disc(self.folder, cf(), 2.9, 0.12, GOLD, Mat.Neon)
		end
		self.bits.halo.CFrame = cf(self.c.origin + v3(p.x, 0.07, p.z)) * ang(0, 0, pi / 2)
	end
end

-- ------------------------------------------------------------------ 6: lights out
local SHAPES = { "ball", "square", "diamond", "cross" }
function build.dark(self: Rooms)
	local c, loop = self.c, self.c.loop
	-- the only thing you see in the dark: what to look for
	sign(self.folder, cf(c.origin + v3(loop.x, 0.14, loop.z1 - 15)) * ang(-pi / 2, 0, 0), "heart", RED, Mat.Neon)
	self.bits.lamps = {}
	for i = 1, 8 do
		local b = round(part(self.folder, v3(0.7, 0.9, 0.7), cf(0, -300, 0), rgb(255, 214, 140), Mat.Neon))
		light(b, 17, 2.6, rgb(255, 206, 140))
		self.bits.lamps[i] = b
	end
	self.bits.hand = part(self.folder, Vector3.one * 0.2, cf(0, -300, 0), CREAM)
	self.bits.hand.Transparency = 1
	light(self.bits.hand, 5, 0.5, rgb(160, 180, 255))
	self.bits.signs = {}
end
function hear.dark(self: Rooms, s: any)
	if self.bits.right == s.right then
		return
	end
	self.bits.right = s.right
	for _, p in self.bits.signs do
		p:Destroy()
	end
	self.bits.signs = {}
	self.bits.heart = {}
	local n = 0
	for i, e in self.c.loop.exits do
		-- on the wall over the door: what hangs on the leaf would swing away
		local at = cf(self.c.origin + v3(e.x, 9.6, e.z + 0.75))
		local what = "heart"
		if i ~= s.right then
			n += 1
			what = SHAPES[(n + s.version) % 4 + 1]
		end
		for _, p in sign(self.folder, at, what, RED, Mat.SmoothPlastic) do
			table.insert(self.bits.signs, p)
			if what == "heart" then
				table.insert(self.bits.heart, p)
			end
		end
	end
end
function tick.dark(self: Rooms, _now: number, _dt: number, o: any)
	local n = 0
	local friends = #o.friends > 1
	for _, d in o.walkers or {} do
		-- with a friend you see only what the friend's dolls light up
		local lamp = self.state == nil or self.state.level < 2 or d.k % 2 == 1
		if n < 8 and lamp and (not friends or d.owner ~= self.c.me) then
			n += 1
			self.bits.lamps[n].CFrame = cf(d.at + v3(0, 5.6, 0))
		end
	end
	for i = n + 1, 8 do
		self.bits.lamps[i].CFrame = cf(0, -300, 0)
	end
	if o.me then
		self.bits.hand.CFrame = cf(self.c.origin + o.me + v3(0, 1, 0))
	end
	for _, p in self.bits.heart or {} do
		p.Material = if o.glow then Mat.Neon else Mat.SmoothPlastic
	end
end

-- ------------------------------------------------------------------ 7: the walls
-- Floor, east wall, ceiling, west wall lie side by side in truth. This folds them round you.
local W = 30
local function fold(d: number): CFrame
	-- face d of the tube, seen from the one you stand on. Frame of a face: x 0 to 30 along it, y out of it
	if d == 0 then
		return CFrame.identity
	elseif d == 1 then
		return cf(W, 0, 0) * ang(0, 0, pi / 2)
	elseif d == -1 then
		return ang(0, 0, -pi / 2) * cf(-W, 0, 0)
	elseif d == 2 or d == -2 then
		return cf(W, W, 0) * ang(0, 0, pi)
	elseif d == 3 then
		return fold(-1)
	end
	return fold(1)
end
function build.walls(self: Rooms)
	local c, loop, into = self.c, self.c.loop, self.folder
	local m = c.mood
	local o: Vector3 = c.origin
	-- what you really walk on: flat, and not to be seen
	local function hidden(size: Vector3, at: Vector3): BasePart
		local p = part(into, size, cf(o + at), CREAM, nil, true)
		p.Transparency = 1
		p.CanQuery = false
		return p
	end
	local deep, zm = loop.z1 - loop.z0, (loop.z0 + loop.z1) / 2
	hidden(v3(loop.x1 - loop.x0, 1, deep + 20), v3((loop.x0 + loop.x1) / 2, -0.5, zm))
	hidden(v3(1, 12, deep), v3(loop.x0 - 0.5, 6, zm))
	hidden(v3(1, 12, deep), v3(loop.x0 + W * 3, 6, zm))
	local function beside(z: number, x: number)
		local a, b = x - 2.3 - loop.x0, loop.x1 - x - 2.3
		hidden(v3(a, 12, 0.6), v3(loop.x0 + a / 2, 6, z))
		hidden(v3(b, 12, 0.6), v3(loop.x1 - b / 2, 6, z))
	end
	beside(loop.z0, loop.exits[1].x)
	beside(loop.z1, loop.x)
	self.bits.block = hidden(v3(1, 12, deep), v3(loop.x0 + W * 2, 6, zm))
	-- the tube, in the frame of face 0
	local tube = Instance.new("Model")
	tube.Name = "Tube"
	local pivot = part(tube, Vector3.one, cf(), CREAM)
	pivot.Transparency = 1
	tube.PrimaryPart = pivot
	local colours = { m.floor, m.wall, m.trim:Lerp(m.wall, 0.45), m.wall:Lerp(NAVY, 0.4) }
	local papers = { Patterns.boards(), Patterns.paper("birds"), Patterns.tiles(), Patterns.paper("birds") }
	local function face(i: number): CFrame
		return fold(i)
	end
	for i = 0, 3 do
		local f = face(i)
		local p =
			part(tube, v3(W, 1, deep), f * cf(W / 2, -0.5, 0), colours[i + 1], if i == 0 then Mat.Wood else Mat.Plaster)
		Make.texture(p, Enum.NormalId.Top, papers[i + 1], 8, colours[i + 1])
		-- a runner, a rug, chairs that stand where they should not
		part(tube, v3(12, 0.08, deep - 8), f * cf(W / 2, 0.04, 0), ({ m.dark, NAVY, RED, m.dark })[i + 1], Mat.Fabric)
		for s = -1, 1, 2 do
			part(tube, v3(0.5, 0.5, deep), f * cf(if s < 0 then 0.25 else W - 0.25, 0.25, 0), m.trim, Mat.Wood)
			-- a table and a chair in two corners
			local at = f * cf(if s < 0 then 25 else 24, 0, s * (deep / 2 - 5))
			part(tube, v3(4, 0.3, 3), at * cf(0, 2.6, 0), rgb(122, 76, 46), Mat.Wood)
			for a = -1, 1, 2 do
				for b = -1, 1, 2 do
					part(tube, v3(0.3, 2.5, 0.3), at * cf(a * 1.7, 1.25, b * 1.2), rgb(122, 76, 46), Mat.Wood)
				end
			end
			local bulb = round(part(tube, Vector3.one, at * cf(0, 4, 0), rgb(255, 226, 170), Mat.Neon))
			part(tube, v3(0.3, 1.3, 0.3), at * cf(0, 3.2, 0), GOLD, Mat.SmoothPlastic)
			if (i + s) % 2 == 1 then
				light(bulb, 26, 1.1, rgb(255, 216, 164))
			end
		end
	end
	-- both ends, each with one doorway: you come in on the floor, the way out stands on the ceiling
	local function wall(z: number, at: CFrame, side: number)
		-- at = the frame of the face the door stands on
		local function put(x: number, y: number, w: number, h: number)
			local p = part(tube, v3(w, h, 0.5), at * cf(x, y, z + side * 0.25), m.wall, Mat.Plaster)
			Make.texture(
				p,
				if side > 0 then Enum.NormalId.Front else Enum.NormalId.Back,
				Patterns.paper("birds"),
				8,
				m.wall
			)
		end
		put(6.4, W / 2, 12.8, W)
		put(W - 6.4, W / 2, 12.8, W)
		put(W / 2, 7.7 + (W - 7.7) / 2, 4.4, W - 7.7)
		for s = -1, 1, 2 do
			part(tube, v3(0.6, 7.9, 0.7), at * cf(W / 2 + s * 2.4, 3.95, z), m.trim, Mat.Wood)
		end
		part(tube, v3(6, 0.7, 0.8), at * cf(W / 2, 8, z), m.trim, Mat.Wood)
	end
	wall(deep / 2, face(0), 1)
	local up = face(2)
	wall(-deep / 2, up, -1)
	-- prints that go up the wall, and on to the ceiling
	local function climb(f: CFrame, x0: number, x1: number, z: number)
		for k = 0, 9 do
			local x = x0 + (x1 - x0) * k / 9
			local p = round(
				part(tube, v3(1.5, 0.1, 0.75), f * cf(x, 0.12, z + (if k % 2 == 0 then 0.6 else -0.6)), CREAM, Mat.Neon)
			)
			p.CastShadow = false
		end
	end
	climb(face(0), 17, W - 1, 0)
	climb(face(1), 1, 13, 0)
	climb(face(1), 17, W - 1, 0)
	climb(face(2), 1, 12, 0)
	-- the bars between the wall and the ceiling
	self.bits.bars = {}
	for z = -deep / 2 + 1, deep / 2 - 1, 2 do
		table.insert(
			self.bits.bars,
			part(tube, v3(0.45, 11, 0.45), face(1) * cf(W - 0.8, 5.5, z), rgb(190, 196, 214), Mat.Metal)
		)
	end
	-- the plate
	self.bits.plate = part(tube, v3(6, 0.35, 6), cf(5, 0.2, loop.z0 + 7 - zm), RED, Mat.SmoothPlastic)
	light(self.bits.plate, 12, 0.7, rgb(255, 120, 100))
	tube.Parent = into
	self.bits.tube = tube
	self.bits.face, self.bits.turned, self.bits.was = 0, 1, 0
	self.bits.zm = zm
	self.bits.copies = {}
end
local function tubeAt(self: Rooms, i: number): CFrame
	-- the whole tube as it lies when you stand on face i
	return cf(self.c.origin + v3(self.c.loop.x0 + i * W, 0, self.bits.zm)) * fold(i):Inverse()
end
function tick.walls(self: Rooms, now: number, dt: number, o: any)
	local s = self.state
	local b = self.bits
	if o.me then
		local x = o.me.X - self.c.loop.x0
		local i = math.clamp(math.floor(x / W), 0, 2)
		-- a little into the next one before it turns
		if o.inside and i ~= b.face and math.abs(x - (math.max(i, b.face)) * W) > 0.5 then
			b.was, b.face, b.turned = b.face, i, 0
			self.on("turn", self.c.origin + o.me)
		elseif not o.inside and x > -5 and x < W then
			b.face, b.turned = 0, 1
		end
	end
	b.turned = math.min(1, b.turned + dt / 0.7)
	local k = 1 - (1 - b.turned) ^ 3
	local at = tubeAt(self, b.face)
	if k < 1 then
		-- it rolls over the edge you stand at
		local e = math.max(b.face, b.was) * W + self.c.loop.x0
		local edge = cf(self.c.origin + v3(e, 0, b.zm))
		local way = if b.face > b.was then 1 else -1
		at = edge * ang(0, 0, way * pi / 2 * (1 - k)) * edge:Inverse() * at
	end
	if b.drawn ~= at then
		b.drawn = at
		b.tube:PivotTo(at)
	end
	local open = s ~= nil and s.open
	b.block.CanCollide = not open
	b.lift = (b.lift or 0) + ((if open then 1 else 0) - (b.lift or 0)) * math.min(1, dt * 7)
	for _, p in b.bars do
		p.Transparency = b.lift
	end
	b.plate.Color = if open then rgb(110, 200, 120) else RED
	b.plate.Material = if open or o.glow then Mat.Neon else Mat.SmoothPlastic
	-- dolls and friends on the other faces walk on your walls
	local n = 0
	for _, w in o.walkers or {} do
		local x = w.at.X - self.c.origin.X - self.c.loop.x0
		local i = math.floor(x / W)
		if n < 4 and i >= 0 and i <= 2 and i ~= b.face then
			n += 1
			local f = b.copies[n]
			if f == nil then
				b.copies[n] = false
				local slot = n
				task.spawn(function()
					local made = Figure.new(self.folder, w.owner, w.k > 0)
					if self.gone and made then
						made:destroy()
					elseif made then
						b.copies[slot] = made
					end
				end)
			elseif f then
				local place = b.drawn
					* fold(i)
					* cf(x - i * W, 0, w.at.Z - self.c.origin.Z - b.zm)
					* ang(0, w.yaw or 0, 0)
				local last = b["last" .. n]
				local moved = if last then math.min(1, (w.at - last).Magnitude) else 0
				b["last" .. n] = w.at
				b["phase" .. n] = (b["phase" .. n] or 0) + moved / 3.4 * pi
				f:walk(place, b["phase" .. n], if moved > 0.01 then 1 else 0, now, w.dance or 0)
			end
		end
	end
	for i = n + 1, 4 do
		if b.copies[i] then
			b.copies[i]:hide()
		end
	end
end

-- ------------------------------------------------------------------ 8: the lost kid
function build.follow(self: Rooms)
	local c, loop, into = self.c, self.c.loop, self.folder
	for r, row in Tricks.rows(loop) do
		local x = loop.x0
		local list = table.clone(row.gaps)
		table.insert(list, loop.x1 + Tricks.Gap)
		for _, g in list do
			local a, b = x, g - Tricks.Gap
			if b - a > 0.5 then
				-- sheets on a line, as wide as they fall
				local n = math.max(1, math.floor((b - a) / 5))
				for i = 1, n do
					local w = (b - a) / n
					local color = if (i + r) % 2 == 0
						then rgb(196, 186, 166)
						else c.mood.wall:Lerp(rgb(196, 186, 166), 0.5)
					part(
						into,
						v3(w - 0.12, 9.4, 0.25),
						cf(c.origin + v3(a + (i - 0.5) * w, 5, row.z + (i % 2) * 0.3)),
						color,
						Mat.SmoothPlastic,
						true
					)
				end
			end
			x = g + Tricks.Gap
		end
		part(
			into,
			v3(loop.x1 - loop.x0, 0.16, 0.16),
			cf(c.origin + v3((loop.x0 + loop.x1) / 2, 9.8, row.z)),
			GOLD,
			Mat.Fabric
		)
	end
	task.spawn(function()
		local f = Figure.new(into, c.me, true)
		if self.gone and f then
			f:destroy()
		else
			self.figure = f
		end
	end)
	local lamp = round(part(into, v3(0.7, 0.9, 0.7), cf(0, -300, 0), rgb(255, 214, 140), Mat.Neon))
	self.bits.beam = light(lamp, 14, 1.6, rgb(255, 206, 140))
	self.bits.lamp = lamp
end
function tick.follow(self: Rooms, now: number, dt: number, o: any)
	local f, s = self.figure, self.state
	if not f or not s then
		return
	end
	local x, z, yaw, go, looking = Tricks.guide(s, now)
	-- with a friend it is seen by one of you at a time: they change every time it looks round
	local turn = self.bits.turn or 0
	if looking == 0 and self.bits.looked == 2 then
		turn += 1
	end
	self.bits.looked, self.bits.turn = looking, turn
	local mine = #o.friends < 2 or (turn + o.rank) % 2 == 0 or o.glow
	local out = z < self.c.loop.z0 or now < s.began
	if not mine or out then
		f:hide()
		self.bits.lamp.CFrame = cf(0, -300, 0)
		return
	end
	local a = self.bits.yaw or yaw
	a += ((yaw - a + pi) % (pi * 2) - pi) * math.min(1, dt * (if looking > 0 then 6 else 9))
	self.bits.yaw = a
	self.bits.phase = (self.bits.phase or 0) + go * dt * Tricks.Pace / 3.4 * pi
	local at = cf(self.c.origin + v3(x, 0, z)) * ang(0, a, 0)
	f:walk(at, self.bits.phase, go)
	self.bits.lamp.CFrame = at * cf(0, 6.4, 0)
	self.bits.lamp.Color = if looking > 0 then rgb(255, 90, 70) else rgb(255, 214, 140)
	self.bits.beam.Color = self.bits.lamp.Color
	if looking == 1 and self.bits.heard ~= turn then
		self.bits.heard = turn
		self.on("eyes", at.Position + v3(0, 4, 0))
	end
end

-- ------------------------------------------------------------------ 9: backwards
function build.backwards(self: Rooms)
	self.bits.trails = {}
	self.bits.key = ""
end
function tick.backwards(self: Rooms, _now: number, _dt: number, o: any)
	-- prints come out of the right door towards you, but only while you do not look at the doors
	local away = o.look ~= nil and o.look.Z > 0.25
	local list = {}
	for who, d in o.where do
		if (#o.friends < 2) == (who == self.c.me) or o.glow and who == self.c.me then
			table.insert(list, d.right)
		end
	end
	local show = o.inside and (away or o.glow)
	local key = if show then table.concat(list, " ") .. tostring(o.glow) else ""
	if key == self.bits.key then
		return
	end
	self.bits.key = key
	for _, p in self.bits.trails do
		p:Destroy()
	end
	self.bits.trails = {}
	if show then
		for i, right in list do
			local e = self.c.loop.exits[right]
			local pts = {}
			for k = 0, 17 do
				pts[k + 1] = { e.x + math.sin(k / 3 + i) * 0.35, e.z + 1.3 + k * 1.35 }
			end
			for _, p in self.c.prints:trail(pts, Color3.fromHex(self.c.plan.colour), o.glow) do
				table.insert(self.bits.trails, p)
			end
		end
	end
end

-- ------------------------------------------------------------------ 10: the swap
function build.swap(self: Rooms)
	task.spawn(function()
		local f = Figure.new(self.folder, self.c.me, false)
		if self.gone and f then
			f:destroy()
		else
			self.figure = f
		end
	end)
	self.bits.marks = {}
end
function hear.swap(self: Rooms, s: any)
	if #self.bits.marks == 0 then
		for i, m in s.marks do
			local at = cf(self.c.origin + v3(m.x, 0, m.z))
			disc(self.folder, at * cf(0, 0.05, 0), 2.8, 0.1, NAVY, Mat.Fabric)
			self.bits.marks[i] = disc(self.folder, at * cf(0, 0.09, 0), 2.4, 0.1, CREAM, Mat.SmoothPlastic)
		end
		-- a row of beads over the doors: how far you are
		self.bits.beads = {}
		local n = #s.order
		for i = 1, n do
			local x = (self.c.loop.x0 + self.c.loop.x1) / 2 + (i - (n + 1) / 2) * 1.7
			self.bits.beads[i] = round(
				part(
					self.folder,
					Vector3.one * 1.1,
					cf(self.c.origin + v3(x, 7, self.c.loop.z0 + 1)),
					NAVY,
					Mat.SmoothPlastic
				)
			)
		end
	end
end
function tick.swap(self: Rooms, now: number, dt: number, o: any)
	local f, s = self.figure, self.state
	if not s then
		return
	end
	local have = s.steps[tostring(self.c.me)] or 0
	self.prompt = nil
	local mark = s.marks[s.order[have + 1] or 0]
	if
		mark
		and s.dances[have + 1]
		and o.me
		and o.inside
		and (o.me.X - mark.x) ^ 2 + (o.me.Z - mark.z) ^ 2 < 2.8 ^ 2
	then
		self.prompt = self.c.origin + v3(mark.x, 3.4, mark.z - 3)
	end
	for i, b in self.bits.beads do
		b.Color = if i <= have then GOLD else NAVY
		b.Material = if i <= have then Mat.Neon else Mat.SmoothPlastic
	end
	for i, m in self.bits.marks do
		local next_ = o.glow and not s.open and s.order[have + 1] == i
		m.Color = if next_ then GOLD else CREAM
		m.Material = if next_ then Mat.Neon else Mat.SmoothPlastic
	end
	if not f then
		return
	end
	local x, z, yaw, go, dancing, step = Tricks.puppet(s, now)
	if s.open then
		-- it goes out by the other door, and that is what a doll would copy
		local e = self.c.loop.exits[3 - s.right]
		local from = self.bits.stood or v3(x, 0, z)
		self.bits.stood = from
		local to = v3(e.x, 0, e.z + 3)
		local far = (to - from).Magnitude
		local k = math.min(1, (now - s.openAt) * 8 / math.max(far, 1))
		x, z = from.X + (to.X - from.X) * k, from.Z + (to.Z - from.Z) * k
		yaw, go, dancing = math.atan2(-(to.X - from.X), -(to.Z - from.Z)), (if k < 1 then 1 else 0), false
		if now - s.openAt > far / 8 + 1.2 then
			f:hide()
			return
		end
	else
		self.bits.stood = v3(x, 0, z)
		-- with a friend each of you sees every second step
		if #o.friends > 1 and (step + o.rank) % 2 == 1 and not o.glow then
			f:hide()
			return
		end
	end
	local a = self.bits.yaw or yaw
	a += ((yaw - a + pi) % (pi * 2) - pi) * math.min(1, dt * 10)
	self.bits.yaw = a
	self.bits.phase = (self.bits.phase or 0) + go * dt * 8 / 3.4 * pi
	f:walk(cf(self.c.origin + v3(x, 0, z)) * ang(0, a, 0), self.bits.phase, go, now, if dancing then 1 else 0)
end

-- ------------------------------------------------------------------
function Rooms.new(c: any): Rooms
	local folder = Instance.new("Folder")
	folder.Name = "Room"
	folder.Parent = c.folder
	local self: Rooms = setmetatable({
		c = c,
		kind = c.loop.kind,
		state = nil :: any,
		who = nil :: any,
		folder = folder,
		bits = {},
		figure = nil :: Figure.Figure?,
		put = nil :: Vector3?,
		prompt = nil :: Vector3?,
		dark = nil :: any,
		gone = false,
		on = function() end,
	}, Rooms) :: any
	if self.kind ~= "dark" and self.kind ~= "walls" then
		-- the lamps of a dark night are off: these rooms have a light of their own under the ceiling
		local l, high = c.loop, if self.kind == "train" then 17 else 9.5
		local n = if l.z1 - l.z0 > 45 then 3 else 2
		for i = 1, n do
			for s = -1, 1, 2 do
				local at = c.origin
					+ v3((l.x0 + l.x1) / 2 + s * (l.x1 - l.x0) / 4, high, l.z0 + (l.z1 - l.z0) * (i - 0.5) / n)
				local bulb = part(folder, Vector3.one * 0.4, cf(at), CREAM)
				bulb.Transparency = 1
				bulb.CanQuery = false
				light(
					bulb,
					if self.kind == "train" then 48 else 30,
					if c.plan.dark and self.kind ~= "swap" then 0.7 else 0.35,
					rgb(255, 222, 176)
				)
			end
		end
	end
	local b = build[self.kind]
	if b then
		b(self)
	end
	return self
end

function Rooms.hear(self: Rooms, d: any)
	if d.state and d.state.kind == self.kind then
		self.state = d.state
		self.who = d.who
		local h = hear[self.kind]
		if h then
			h(self, d.state)
		end
	elseif d.sound and (d.who == nil or d.who == self.c.me) then
		self.on(d.sound, nil)
	end
end

function Rooms.allow(self: Rooms, _i: number, pos: Vector3, look: Vector3): boolean
	if self.kind == "backwards" then
		return look.Z > 0.35 and pos.Z < self.c.loop.z0 + 12
	elseif self.kind == "kids" or self.kind == "swap" then
		return self.state ~= nil and self.state.open
	end
	return true
end

local LIGHTS = { "Ambient", "OutdoorAmbient", "Brightness", "ExposureCompensation" }
local function gloom(self: Rooms, on: boolean)
	if on == (self.dark ~= nil) then
		return
	end
	local l = Lighting :: any
	if on then
		local was = {}
		for _, k in LIGHTS do
			was[k] = l[k]
		end
		self.dark = was
		l.Ambient, l.OutdoorAmbient, l.Brightness = Color3.new(0.012, 0.014, 0.03), Color3.new(), 0
	else
		for k, v in self.dark do
			l[k] = v
		end
		self.dark = nil
	end
end

function Rooms.step(self: Rooms, now: number, dt: number, o: any)
	gloom(self, self.kind == "dark" and o.inside == true and o.me ~= nil and o.me.Z < self.c.loop.z1 - 1)
	local near = o.me ~= nil and o.me.X > self.c.loop.x0 - 60
	local f = tick[self.kind]
	if f and near then
		f(self, now, dt, o)
	end
end

function Rooms.leave(self: Rooms)
	self.put = nil
	self.prompt = nil
	self.state = nil
	self.bits.odd = nil
	gloom(self, false)
end

function Rooms.destroy(self: Rooms)
	self.gone = true
	gloom(self, false)
	for _, k in self.bits.kids or {} do
		k.person:destroy()
	end
	self.folder:Destroy()
end
Rooms.Deep = Lies.Deep

return Rooms
