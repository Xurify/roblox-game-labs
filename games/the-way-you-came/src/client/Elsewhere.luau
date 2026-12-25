--!strict
-- The room of nights 2 and 3 that is not part of the house. You go home with somebody on your back and stand in here.
-- Night 2: four front doors. Only before the right one your prints come IN. Night 3: five mirrors. The one in the right
-- one is a moment behind you; or it does what your friend does. That one is open.
--   local e = Elsewhere.new(parent, origin, plan, front, prints, me)     yields while it copies you
--   e:hear(d)                    the server's "loop", for anybody
--   e:clear()                    nobody is in here any more
--   e:step(now, dt, o)           o = { me = Vector3?, look = Vector3, friend = Vector3?, friendYaw, dancing, friendDancing, carried }
--   e.inside                     you are in here. e.glow = the clue glows by now
--   e.on = function(what, at)    "glass" (that mirror is only a mirror), "hint"
--   e:destroy()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Lies = require(Shared.Sim.Lies)
local Figure = require(script.Parent.Figure)
local Make = require(script.Parent.House.Make)
local Moods = require(script.Parent.House.Moods)
local Patterns = require(script.Parent.House.Patterns)
local Prints = require(script.Parent.Prints)

local Elsewhere = {}
Elsewhere.__index = Elsewhere
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local rgb, Mat = Color3.fromRGB, Enum.Material
local part = Make.part

Elsewhere.Hint, Elsewhere.HintFriend = 25, 45 -- seconds until the clue glows

type Row = { t: number, x: number, z: number, yaw: number, phase: number, go: number, dance: number }
type Pane = { at: Vector3, figure: Figure.Figure?, frame: { BasePart }, light: PointLight, hit: number }
type Leaf = { model: Model, hinge: CFrame, angle: number }
export type Elsewhere = typeof(setmetatable(
	{} :: {
		folder: Folder,
		origin: Vector3,
		loop: any,
		prints: Prints.Prints,
		me: number,
		inside: boolean,
		freed: boolean,
		since: number,
		glow: boolean,
		where: { [number]: any }, -- everybody who is in here: what the server said about them
		trails: { BasePart },
		shown: string,
		panes: { Pane },
		leaves: { Leaf },
		hand: number,
		dark: { BasePart }, -- the hallway behind the real front door
		hidden: boolean,
		rows: { Row },
		last: Vector3?,
		phase: number,
		go: number,
		gone: boolean,
		on: (string, Vector3?) -> (),
	},
	Elsewhere
))

local function frame(
	into: Instance,
	at: CFrame,
	w: number,
	h: number,
	thick: number,
	color: Color3,
	mat: Enum.Material
): { BasePart }
	return {
		part(into, v3(thick, h + thick, 0.5), at * cf(-(w + thick) / 2, h / 2, 0), color, mat),
		part(into, v3(thick, h + thick, 0.5), at * cf((w + thick) / 2, h / 2, 0), color, mat),
		part(into, v3(w + thick * 2, thick, 0.56), at * cf(0, h + thick / 2, 0), color, mat),
	}
end

-- What you see through a door: a hallway that gets darker and has no end. It runs from `at` to -z.
local function hallway(into: Instance, at: Vector3, wide: number, m: Moods.Mood): { BasePart }
	local deep, tall, slices, night = 16, 8.3, 8, rgb(3, 3, 8)
	local list = {}
	local function put(size: Vector3, x: number, y: number, z: number, color: Color3, mat: Enum.Material)
		local p = part(into, size, cf(at + v3(x, y, z)), color, mat)
		p.CastShadow = false
		table.insert(list, p)
	end
	local each = deep / slices
	for i = 1, slices do
		local z = -(i - 0.5) * each
		local k = math.min(1, (i - 1) / (slices - 2))
		local wall, wood = m.wall:Lerp(night, k), m.floor:Lerp(night, k)
		local low, trim = m.dark:Lerp(m.wall, 0.3):Lerp(night, k), m.trim:Lerp(night, k)
		put(v3(wide, 0.4, each), 0, -0.14, z, wood, Mat.Wood)
		put(v3(wide, 0.4, each), 0, tall + 0.2, z, wall, Mat.Plaster)
		for s = -1, 1, 2 do
			put(v3(0.4, tall, each), s * (wide / 2 + 0.2), tall / 2, z, wall, Mat.Plaster)
			put(v3(0.12, 3.2, each), s * (wide / 2 - 0.06), 1.6, z, low, Mat.Wood)
			put(v3(0.26, 0.22, each), s * (wide / 2 - 0.13), 3.2, z, trim, Mat.Wood)
		end
	end
	put(v3(wide, tall, 0.2), 0, tall / 2, -deep, night, Mat.Neon)
	return list
end

local function doors(self: Elsewhere, front: any, m: Moods.Mood)
	for _, e in self.loop.exits do
		local at = cf(self.origin + v3(e.x, 0, e.z + 0.3)) -- in the doorway that Build leaves open
		hallway(self.folder, self.origin + v3(e.x, 0, e.z), 5.4, m)
		local stop = part(self.folder, v3(5, 9, 0.4), cf(self.origin + v3(e.x, 4.5, e.z - 1)), rgb(0, 0, 0), nil, true)
		stop.Transparency = 1 -- the server fetches you on the doorstep
		stop.CanQuery = false
		stop.CastShadow = false
		local leaf = front.leaf:Clone()
		leaf.Parent = self.folder
		local hinge = at * cf(-front.hand * 2.15, 0, 0)
		leaf:PivotTo(hinge)
		table.insert(self.leaves, { model = leaf, hinge = hinge, angle = 0 })
	end
	-- and once you carry somebody there is no garden behind the real one, but more house
	self.dark = hallway(self.folder, self.origin + v3(front.x, 0, 0), 4.6, m)
	for _, p in self.dark do
		p.Transparency = 1
	end
end

local function mirrors(self: Elsewhere, m: Moods.Mood, owner: number)
	local gold = rgb(214, 166, 84)
	local paper = Patterns.paper("birds")
	local first, last = self.loop.exits[1], self.loop.exits[#self.loop.exits]
	local o = self.origin
	local deep, tall = 10.4, 11
	-- the wall they hang in: posts between them, and one board over all
	local x0, x1 = first.x - 7, last.x + 7
	local function board(size: Vector3, at: Vector3, solid: boolean?)
		local p = part(self.folder, size, cf(o + at), m.wall, Mat.Plaster, solid)
		Make.texture(p, Enum.NormalId.Back, paper, 8, m.wall)
		return p
	end
	board(v3(x1 - x0, tall - 8.4, 0.5), v3((x0 + x1) / 2, (tall + 8.4) / 2, first.z))
	for i = 0, #self.loop.exits do
		local x = first.x - 4.5 + i * 9
		board(v3(2.6, 8.4, 0.5), v3(x, 4.2, first.z), true)
		local side = part(
			self.folder,
			v3(0.4, tall, deep),
			cf(o + v3(x, tall / 2, first.z - deep / 2)),
			m.wall,
			Mat.Plaster,
			true
		)
		side.CastShadow = false
	end
	for i, e in self.loop.exits do
		local at = o + v3(e.x, 0, e.z)
		local parts = frame(self.folder, cf(at + v3(0, 0, 0.35)), 6.1, 8, 0.42, gold, Mat.SmoothPlastic)
		local glass = part(self.folder, v3(6.4, 8.4, 0.12), cf(at + v3(0, 4.2, 0)), rgb(150, 196, 236), Mat.Neon)
		glass.Transparency = 0.93 -- a pale sheen. Real glass throws the lamps back into your eyes
		glass.CastShadow = false
		-- nobody walks through, not even through the open one: the server fetches you when you touch it
		local stop = part(self.folder, v3(6.6, 10, 0.4), cf(at + v3(0, 5, -0.2)), rgb(0, 0, 0), nil, true)
		stop.Transparency = 1
		stop.CanQuery = false
		stop.CastShadow = false
		local bulb = part(self.folder, Vector3.one * 0.5, cf(at + v3(0, 9.7, -1.6)), rgb(255, 226, 176))
		bulb.Transparency = 1 -- behind the board: only its light comes down
		bulb.CanQuery = false
		local light = Instance.new("PointLight")
		light.Range = 13
		light.Brightness = 1.6
		light.Color = rgb(206, 216, 255)
		light.Parent = bulb
		self.panes[i] = { at = at, figure = nil, frame = parts, light = light, hit = 0 }
	end
	for _, pane in self.panes do
		if self.gone then
			return
		end
		pane.figure = Figure.new(self.folder, owner, false, 1)
		task.wait()
	end
end

function Elsewhere.new(
	parent: Instance,
	origin: Vector3,
	plan: any,
	front: any,
	prints: Prints.Prints,
	me: number
): Elsewhere
	local folder = Instance.new("Folder")
	folder.Name = "Elsewhere"
	folder.Parent = parent
	local self: Elsewhere = setmetatable({
		folder = folder,
		origin = origin,
		loop = plan.loop,
		prints = prints,
		me = me,
		inside = false,
		freed = false,
		since = 0,
		glow = false,
		where = {},
		trails = {},
		shown = "",
		panes = {},
		leaves = {},
		hand = front.hand,
		dark = {},
		hidden = true,
		rows = {},
		last = nil :: Vector3?,
		phase = 0,
		go = 0,
		gone = false,
		on = function() end,
	}, Elsewhere) :: any
	local m = Moods[plan.mood] or Moods.moss
	if plan.loop.kind == "doors" then
		doors(self, front, m)
	else
		task.spawn(mirrors, self, m, me)
	end
	return self
end

function Elsewhere.hear(self: Elsewhere, d: any)
	self.where[d.who] = if d.on then d else nil
	if d.who == self.me then
		self.inside = d.on
		self.freed = not d.on
		self.since = 0
		self.glow = false
		self.rows = {}
		self.last = nil
		for _, p in self.panes do
			p.hit = 0
		end
	end
	self.shown = "" -- the trails have to be laid again
end

function Elsewhere.clear(self: Elsewhere)
	self.where = {}
	self.inside, self.freed, self.glow = false, false, false
	self.shown = ""
end

-- Prints that come in from a door and go off into the room.
local function trail(self: Elsewhere, exit: number, i: number, color: Color3?, glow: boolean)
	local e = self.loop.exits[exit]
	local pts = {}
	for k = 0, 15 do
		-- not quite straight, and everybody's own a little beside the others'
		pts[k + 1] = { e.x + math.sin(k / 15 * 2.6 + i) * 0.9 * (k / 15), e.z + 1.3 + k * 1.15 }
	end
	for _, p in self.prints:trail(pts, color, glow) do
		table.insert(self.trails, p)
	end
end

local function clue(self: Elsewhere)
	-- alone you see your own. While a friend is in here you see theirs, and they see yours
	local friends = false
	for who in self.where do
		friends = friends or who ~= self.me
	end
	local key = `{self.inside} {friends} {self.glow}`
	for who, d in self.where do
		key ..= ` {who}:{d.right}:{d.old}`
	end
	if key == self.shown then
		return
	end
	self.shown = key
	for _, p in self.trails do
		p:Destroy()
	end
	self.trails = {}
	if not self.inside or self.loop.kind ~= "doors" then
		return
	end
	local i = 0
	for who, d in self.where do
		i += 1
		local mine = who == self.me
		if not mine or not friends or self.glow then
			trail(self, d.right, i, nil, self.glow and mine)
			if d.old then
				trail(self, d.old, i + 2, rgb(120, 116, 128), false)
			end
		end
	end
end

local function wrap(a: number): number
	return (a + math.pi) % (math.pi * 2) - math.pi
end

function Elsewhere.step(self: Elsewhere, now: number, dt: number, o: any)
	clue(self)
	local hidden = not o.carried or self.freed
	if hidden ~= self.hidden then
		self.hidden = hidden
		for _, p in self.dark do
			p.Transparency = if hidden then 1 else 0
		end
	end
	if not self.inside or not o.me then
		for _, p in self.panes do
			if p.figure then
				p.figure:hide()
			end
		end
		return
	end
	self.since += dt
	local friend = false
	for who in self.where do
		friend = friend or who ~= self.me
	end
	if not self.glow and self.since > (if friend then Elsewhere.HintFriend else Elsewhere.Hint) then
		self.glow = true
		self.on("hint", nil)
	end
	local pos: Vector3 = o.me
	for i, l in self.leaves do
		local e = self.loop.exits[i]
		local far = math.sqrt((pos.X - e.x) ^ 2 + (pos.Z - e.z) ^ 2)
		local want = math.clamp((6.2 - far) / 3, 0, 1) * 1.5
		l.angle += (want - l.angle) * math.min(1, dt * 14)
		l.model:PivotTo(l.hinge * ang(0, self.hand * l.angle, 0))
	end
	if #self.panes == 0 then
		return
	end
	-- what you do, written down
	local was = self.last or pos
	local moved = ((pos - was) * v3(1, 0, 1)).Magnitude
	self.last = pos
	if moved < 6 then
		self.phase += moved / 3.4 * math.pi
		self.go += (math.clamp(moved / math.max(dt, 1e-3) / 8, 0, 1) - self.go) * math.min(1, dt * 10)
	end
	local row: Row = {
		t = now,
		x = pos.X,
		z = pos.Z,
		yaw = math.atan2(-o.look.X, -o.look.Z),
		phase = self.phase,
		go = self.go,
		dance = o.dancing,
	}
	table.insert(self.rows, row)
	while #self.rows > 2 and self.rows[2].t < now - Lies.Late do
		table.remove(self.rows, 1)
	end
	local late = self.rows[1]
	local right = self.where[self.me] and self.where[self.me].right
	for i, p in self.panes do
		local f = p.figure
		local r = row
		if i == right then
			r = late
			if friend and o.friend then
				r = {
					t = now,
					x = o.friend.X,
					z = o.friend.Z,
					yaw = o.friendYaw,
					phase = o.friend.X + o.friend.Z,
					go = o.friendGo,
					dance = o.friendDancing,
				}
			end
		end
		local e = self.loop.exits[i]
		if f then
			-- as far behind the glass as you are before it, but never out of its little room
			local x = math.clamp((r.x - e.x) * 0.3, -1.9, 1.9)
			local z = math.clamp((r.z - e.z) * 0.34, 1.7, 7.4)
			local yaw = wrap(math.pi - r.yaw)
			f:walk(cf(p.at + v3(x, 0, -z)) * ang(0, yaw, 0), r.phase, r.go, r.t, r.dance)
		end
		local glow = self.glow and i == right
		for _, b in p.frame do
			b.Material = if glow then Mat.Neon else Mat.SmoothPlastic
		end
		if i ~= right and p.hit == 0 and Lies.at(self.loop, pos.X, pos.Z) == i then
			p.hit = now
			p.light.Brightness = 0.25 -- you have tried that one
			-- three cracks from where your nose hit it
			for k = 1, 5 do
				local a = k * 2.4 + i
				local long = 1.2 + (k * 7 % 5) * 0.35
				local at = cf(p.at + v3(pos.X - e.x, 5, 0.1)) * ang(0, 0, a) * cf(long / 2, 0, 0)
				local line = part(self.folder, v3(long, 0.035, 0.03), at, rgb(214, 232, 246))
				line.CastShadow = false
			end
			self.on("glass", p.at + v3(0, 5, 0))
		end
	end
end

function Elsewhere.destroy(self: Elsewhere)
	self.gone = true
	for _, p in self.trails do
		p:Destroy()
	end
	self.folder:Destroy()
end

return Elsewhere
