--!strict
-- The room of nights 2 and 3 that is not part of the house. You go home with somebody on your back and stand in here.
-- Night 2: four front doors. Only before the right one your prints come IN. Night 3: five mirrors. The one in the right
-- one is a moment behind you; or it does what your friend does. That one is open.
--   local e = Elsewhere.new(parent, origin, plan, front, prints, me)     yields while it copies you
--   e:hear(d)                    the server's "loop", for anybody
--   e:clear()                    nobody is in here any more
--   e:step(now, dt, o)           o = { me = Vector3?, look = Vector3, friend = Vector3?, friendYaw, dancing, friendDancing, carried }
--   e.inside                     you are in here. e.glow = the clue glows by now
--   e.warp = function(from, to)  you walk through a passage: move the body and the eyes from one CFrame to the other
--   e.silver                     0 to 1: the open mirror fills your eyes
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
local Rooms = require(script.Parent.Rooms)

local Elsewhere = {}
Elsewhere.__index = Elsewhere
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local rgb, Mat = Color3.fromRGB, Enum.Material
local part = Make.part

Elsewhere.Hint, Elsewhere.HintFriend = 25, 45 -- seconds until the clue glows

type Row = { t: number, x: number, z: number, yaw: number, phase: number, go: number, dance: number }
type Pane = { at: Vector3, figure: Figure.Figure?, frame: { BasePart }, light: PointLight, hit: number }
type Leaf = { model: Model, hinge: CFrame, angle: number }
type Pass = { stop: BasePart, model: Model, at: CFrame, first: Leaf?, last: Leaf? }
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
		ways: { Pass }, -- behind the exits
		entry: Pass, -- the one you come in by
		from: Pass, -- the one in the house, there while you carry somebody
		fromLeaf: Leaf?,
		lanterns: { Light }, -- on the porch
		shown_: boolean,
		warped: number,
		dim: boolean, -- you carry a lantern tonight
		room: Rooms.Rooms?, -- nights 4 and later
		leaving: boolean, -- through the right door: the passage in the house leads on into the entrance hall
		stops: { BasePart }, -- in front of doors that are locked
		silver: number, -- 0 to 1: how much of what you see is the open mirror
		warp: (CFrame, CFrame) -> (), -- takes you and your eyes from one place to the same place elsewhere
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

-- A passage: a short hallway with a shut door at its end. Every one looks the same, before and behind the jump, so nobody
-- sees it. `at` stands where it begins and looks into it.
local function passage(
	self: Elsewhere,
	at: CFrame,
	front: any,
	m: Moods.Mood,
	o: { behind: boolean?, open: boolean? }
): Pass
	local into = Instance.new("Model")
	into.Name = "Passage"
	local wide, tall, deep = 4.7, 8, Lies.Deep
	local function put(
		size: Vector3,
		x: number,
		y: number,
		z: number,
		color: Color3,
		mat: Enum.Material,
		solid: boolean?
	)
		local p = part(into, size, at * cf(x, y, z), color, mat, solid)
		p.CastShadow = false
		return p
	end
	local low = m.dark:Lerp(m.wall, 0.3)
	put(v3(wide, 0.4, deep), 0, -0.15, -deep / 2, m.floor, Mat.Wood)
	put(v3(wide + 0.8, 0.4, deep), 0, tall + 0.2, -deep / 2, m.ceiling, Mat.Plaster)
	for s = -1, 1, 2 do
		put(v3(0.4, tall, deep), s * (wide / 2 + 0.2), tall / 2, -deep / 2, m.wall, Mat.Plaster, true)
		put(v3(0.1, 3.2, deep), s * (wide / 2 - 0.05), 1.6, -deep / 2, low, Mat.Wood)
		put(v3(0.24, 0.22, deep), s * (wide / 2 - 0.12), 3.2, -deep / 2, m.trim, Mat.Wood)
	end
	local function door(z: number): Leaf
		put(v3(wide, tall - 7.6, 0.4), 0, (tall + 7.6) / 2, z, m.trim, Mat.Wood)
		for s = -1, 1, 2 do
			put(v3(0.3, 7.6, 0.4), s * (wide / 2 - 0.08), 3.8, z, m.trim, Mat.Wood)
		end
		local leaf = front.leaf:Clone()
		leaf.Parent = into
		local hinge = at * cf(-front.hand * 2.15, 0, z)
		leaf:PivotTo(hinge)
		for _, p in leaf:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
			end
		end
		return { model = leaf, hinge = hinge, angle = 0 }
	end
	local first = if o.behind then door(-0.2) else nil
	local last = if o.open then nil else door(-deep + 0.2)
	local stop = put(v3(wide, tall, 0.4), 0, tall / 2, if o.open then 0.2 else -deep + 0.1, m.wall, Mat.Plaster, true)
	stop.Transparency = 1
	stop.CanQuery = false
	local bulb = put(Vector3.one * 0.6, 0, tall - 0.2, -deep / 2, rgb(255, 214, 150), Mat.Neon)
	local light = Instance.new("PointLight")
	light.Range = 13
	light.Brightness = if self.dim then 0.8 else 1.7 -- stronger than what comes in from around it, so that all of them look alike
	light.Color = rgb(255, 206, 150)
	light.Parent = bulb
	into.Parent = self.folder
	return { stop = stop, model = into, at = at, first = first, last = last }
end

local function facing(self: Elsewhere, p: any): CFrame
	local at = self.origin + v3(p.x, 0, p.z)
	return CFrame.lookAt(at, at + v3(p.nx, 0, p.nz))
end

local function doors(self: Elsewhere, front: any, m: Moods.Mood)
	for i, e in self.loop.exits do
		local at = cf(self.origin + v3(e.x, 0, e.z))
		self.ways[i] = passage(self, at, front, m, {})
		local stop = part(self.folder, v3(4.6, 8, 0.4), at * cf(0, 4, 0.3), rgb(0, 0, 0), nil, true)
		stop.Transparency = 1
		stop.CanQuery = false
		stop.CastShadow = false
		self.stops[i] = stop
		local leaf = front.leaf:Clone()
		leaf.Parent = self.folder
		local hinge = at * cf(-front.hand * 2.15, 0, 0.3)
		leaf:PivotTo(hinge)
		table.insert(self.leaves, { model = leaf, hinge = hinge, angle = 0 })
	end
end

-- The door that was not there on the way in, in the doorway to the entrance hall.
local function facade(at: CFrame, into: Instance, front: any, m: Moods.Mood, half: number, high: number)
	local side = half - 2.2
	for s = -1, 1, 2 do
		part(into, v3(side, high, 0.6), at * cf(s * (2.2 + side / 2), high / 2, 0), m.wall, Mat.Plaster, true)
	end
	part(into, v3(half * 2, high - 7.6, 0.6), at * cf(0, (high + 7.6) / 2, 0), m.wall, Mat.Plaster, true)
	frame(into, at * cf(0, 0, 0.35), 4.4, 7.6, 0.5, m.trim, Mat.Wood)
	local leaf = front.leaf:Clone()
	leaf.Parent = into
	local hinge = at * cf(-front.hand * 2.15, 0, 0.1)
	leaf:PivotTo(hinge)
	return { model = leaf, hinge = hinge, angle = 0 }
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
		ways = {},
		shown_ = false,
		lanterns = {},
		warped = 0,
		dim = plan.dark == true,
		room = nil :: Rooms.Rooms?,
		leaving = false,
		stops = {},
		silver = 0,
		warp = function() end,
		rows = {},
		last = nil :: Vector3?,
		phase = 0,
		go = 0,
		gone = false,
		on = function() end,
	}, Elsewhere) :: any
	local m = Moods[plan.mood] or Moods.moss
	self.entry = passage(self, facing(self, plan.loop.entry), front, m, { behind = true, open = true })
	local e0 = plan.loop.entry
	do
		local leaf = front.leaf:Clone()
		leaf.Parent = folder
		local hinge = facing(self, e0) * cf(-front.hand * 2.15, 0, -Lies.Deep - 0.1)
		leaf:PivotTo(hinge)
		self.entry.last = { model = leaf, hinge = hinge, angle = 0 }
	end
	self.from = passage(self, facing(self, plan.loop.from), front, m, {})
	local gate = plan.loop.gate and plan.doors[plan.loop.gate]
	if gate then
		local half = if gate.style == "open" then 4.5 else 3
		local high = if gate.style == "open" then 9.8 elseif gate.style == "arch" then 8.6 else 9.3
		self.fromLeaf = facade(self.from.at, self.from.model, front, m, half, high)
	end
	self.from.model.Parent = nil
	if not gate then
		for _, l in front.folder:GetDescendants() do
			local holder = l.Parent
			if l:IsA("Light") and l.Enabled and holder then
				local at = if holder:IsA("Attachment")
					then holder.WorldPosition
					elseif holder:IsA("BasePart") then holder.Position
					else nil
				if at and at.Z < origin.Z then
					table.insert(self.lanterns, l)
				end
			end
		end
	end
	if plan.loop.kind == "mirrors" then
		task.spawn(mirrors, self, m, me)
	else
		doors(self, front, m)
	end
	if plan.loop.kind ~= "mirrors" and plan.loop.kind ~= "doors" then
		local room = Rooms.new({
			folder = folder,
			origin = origin,
			plan = plan,
			loop = plan.loop,
			mood = m,
			me = me,
			prints = prints,
			front = front,
		})
		room.on = function(what, at)
			self.on(what, at)
		end
		self.room = room
	end
	return self
end

function Elsewhere.hear(self: Elsewhere, d: any)
	self.where[d.who] = if d.on then d else nil
	if d.who == self.me then
		self.inside = d.on
		self.freed = not d.on
		self.leaving = not d.on and d.walk == true
		if not d.on and self.room then
			self.room:leave()
		end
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

function Elsewhere.trick(self: Elsewhere, d: any)
	if self.room then
		self.room:hear(d)
	end
end

function Elsewhere.clear(self: Elsewhere)
	self.leaving = false
	if self.room then
		self.room:leave()
	end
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
	local pos_: Vector3? = o.me
	-- the passage in the house stands there while you carry somebody. It comes and goes only while you are not near
	if self.leaving and pos_ then
		local far = self.from.at:PointToObjectSpace(self.origin + pos_)
		if far.Z < -Lies.Deep - 5 or math.abs(far.X) > 9 or far.Z > 6 then
			self.leaving = false
		end
	end
	local there: boolean = self.leaving or o.carried == true and not self.freed and not self.inside
	if there ~= self.shown_ then
		local f = self.loop.from
		local near = pos_
			and (pos_ - v3(f.x, pos_.Y, f.z)):Dot(v3(f.nx, 0, f.nz)) > -1.5
			and not self.inside
			and there
			and not self.leaving
		if not near or not self.fromLeaf then
			self.shown_ = there
			self.from.model.Parent = if there then self.folder else nil
			for _, l in self.lanterns do
				l.Enabled = not there -- they would shine in through the walls
			end
		end
	end
	if pos_ then
		local function swing(l: Leaf?, near: boolean, most: number)
			if l then
				l.angle += ((if near then most else 0) - l.angle) * math.min(1, dt * 9)
				l.model:PivotTo(l.hinge * ang(0, self.hand * l.angle, 0))
			end
		end
		local function warpIn(way: Pass, to: CFrame?)
			local p = way.at:PointToObjectSpace(self.origin + pos_)
			if math.abs(p.X) < 2.7 and p.Z < -4 and p.Z > -Lies.Deep then
				self.warped = now
				self.warp(way.at, to or self.entry.at)
				return true
			end
			return false
		end
		if self.shown_ then
			swing(self.from.last, self.leaving, 1.6)
			self.from.stop.CanCollide = not self.leaving
			swing(self.fromLeaf, not self.leaving and (self.origin + pos_ - self.from.at.Position).Magnitude < 9, 1.6)
		end
		if now - self.warped > 1 then
			if self.shown_ and not self.inside and not self.leaving then
				warpIn(self.from)
			elseif self.inside then
				local d = self.where[self.me]
				local room = self.room
				local all_ = room and room.state and room.state.right
				for i, way in self.ways do
					local right = d and i == (all_ or d.right)
					if d and not right and warpIn(way) then
						break
					elseif room and right and warpIn(way, self.from.at) then
						-- out: the passage in the house has to stand there this very moment
						self.leaving, self.shown_ = true, true
						self.from.model.Parent = self.folder
						break
					end
				end
			end
		end
		-- the door ahead opens once the server has said what waits behind it, and for every doll that comes this way
		local e = self.loop.entry
		local z = e.z - Lies.Deep
		local near = self.inside and math.abs(pos_.X - e.x) < 5 and math.abs(pos_.Z - z) < 7
		for _, at in o.dolls or {} do
			near = near or math.abs(at.X - self.origin.X - e.x) < 3 and math.abs(at.Z - self.origin.Z - z) < 6
		end
		swing(self.entry.last, near, 1.6)
	end
	self.silver = 0
	local room = self.room
	if room then
		local ids = {}
		for who in self.where do
			table.insert(ids, who)
		end
		table.sort(ids)
		o.friends, o.rank = ids, (table.find(ids, self.me) or 1) - 1
		o.inside, o.where, o.glow = self.inside, self.where, self.glow
		room:step(now, dt, o)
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
		local may = self.room == nil or self.room:allow(i, pos, o.look)
		if self.stops[i] then
			self.stops[i].CanCollide = not may
		end
		local want = if may then math.clamp((6.2 - far) / 3, 0, 1) * 1.5 else 0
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
		if i == right and math.abs(pos.X - e.x) < 3 then
			self.silver = math.clamp((4.2 - (pos.Z - e.z)) / 2, 0, 1)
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
	if self.room then
		self.room:destroy()
	end
	for _, p in self.trails do
		p:Destroy()
	end
	self.folder:Destroy()
end

return Elsewhere
