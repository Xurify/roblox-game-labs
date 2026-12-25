--!strict
--[[ Stories: what you see of the small stories (the rules: Shared/Sim/Stories) and of the end of trip 20 (Shared/Sim/Fakes).
Ride tells it everything; `state` is Ride's own and is already true to the news when `hear` is called.
  Stories.new(kit, o) -> tale      o = { here() -> place?, away(at) -> Vector3, odo() -> studs, start() -> studs where this leg began,
                                   rider(kid) -> figure?, visitor(name) -> figure?,
                                   trip() -> number, someone() -> figure?, seat() -> where you sit?, shop() -> the hall? }
  tale:sync(state)                 everything from the beginning, also for whoever has just joined
  tale:hear(d)  tale:wreck(d)      topics "story" and "wreck"
  tale:who(by) -> figure or place  who says a line
  tale:busy(line) -> boolean       a story is being told: what the kids say in passing waits
  tale:offers(add, item)           prompts, as Ride.offers makes them
  tale:shop(shop)                  the photographs at Lou's
  tale:marge(d)                    topic "marge"        tale:handed(id?, took?)   who stands there with something for me
  tale:takes(kid, f, way, done) -> boolean   a kid gets off, and a story needs it outside for a moment (Stories/Kyuti)
  tale:step(dt, speed) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Rules = require(ReplicatedStorage.Shared.Sim.Stories)
local Words = require(ReplicatedStorage.Shared.Words)
local Things = require(script.Things)
local Kyuti = require(script.Kyuti)
local Lends = require(script.Small)

local Stories = {}
Stories.__index = Stories
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local SPOTS: { [string]: any } = Rules.spots(BusPlan)
local OUTWARD = ang(0, pi / 2, 0) -- somebody outside who looks at the bus
local OUT: Vector3 = BusPlan.STEP_OUT.Position
local AWAY = BusPlan.FRONT_DOOR.Position + v3(0, 0, -8)
local INSIDE = v3(0, 0, BusPlan.IN.Z + 2)

type Person = {
	f: any,
	out: boolean, -- stands outside: stays behind when the bus drives off
	base: CFrame?, -- where it stood when the bus left
	at: number?,
	leaves: boolean?, -- gets off at the next stop
	gone: boolean?,
	thing: Model?,
}

local warned: { [string]: boolean } = {}
local function call(part: any, name: string, ...: any): any
	local f = part and part[name]
	if type(f) ~= "function" then
		return nil
	end
	local ok, back = pcall(f, part, ...)
	if not ok and not warned[name .. tostring(back)] then
		warned[name .. tostring(back)] = true
		warn("[Stories] " .. name .. ": " .. tostring(back))
	end
	return if ok then back else nil
end
local function stands(f: any): Vector3
	local at = f.cf
	return if typeof(at) == "CFrame" then at.Position else f.model:GetPivot().Position
end

-- ---------------------------------------------------------------- where the things stay
local D = BusPlan.DRIVER.Position
local JAR = BusPlan.CANDY_JAR.Position
local HOME: { [string]: CFrame } = {
	tape = cf(JAR + v3(-2.2, 0, 0.3)),
	buttons = cf(SPOTS.tray),
	knitting = cf(JAR + v3(4.35, 0.02, 0.05)) * ang(0, 0.12, 0),
	pencil = cf(JAR + v3(3.2, 0.02, 0.15)) * ang(0, 1.3, 0),
	battery = cf(SPOTS.tray + v3(0.75, 0, -0.3)),
	-- over the back of the driver's seat (Bus/Inside/Cab)
	scarf = cf(D + v3(0, 1.25, 1.28)) * ang(-0.12, 0, 0) * cf(0.35, 1.32, 0),
	-- between the door and the board under the windscreen, against the wall
	umbrella = cf(BusPlan.INNER_X - 0.95, 0, BusPlan.DOOR.Position.Z - 3.6) * ang(0, 0, -0.14),
	-- it stands on the board between the note and the frog: no lamps hang in this bus
	lantern = cf(JAR + v3(-3.55, 0, -0.4)),
	-- on the wall between the round window and the log book
	-- what the kids have drawn: high on the wall behind the driver, beside the round window
	family = cf(-BusPlan.INNER_X + 0.1, 10.3, -13.9) * ang(0, -pi / 2, 0.03),
	-- pinned over the door from inside: everybody who gets off goes under it
	ticket = cf(BusPlan.INNER_X - 0.12, 10.4, BusPlan.DOOR.Position.Z) * ang(0, pi / 2, 0.06),
	ship = cf(-BusPlan.INNER_X + 0.1, 10.2, -16.5) * ang(0, -pi / 2, -0.04),
	-- the box at the back: a small round window with a curtain, and a blanket. They are kids
	boxwindow = cf(BusPlan.LOST_BOX.Position + v3(-1.66, 1.3, 0.35)) * ang(0, pi / 2, 0),
	boxblanket = cf(BusPlan.LOST_BOX.Position + v3(-2.35, 0, 2.7)) * ang(0, 0.3, 0),
	cap = cf(-BusPlan.INNER_X, BusPlan.LOG_BOOK.Position.Y + 2.9, BusPlan.LOG_BOOK.Position.Z + 1.1)
		* ang(0, -pi / 2, 0),
}

Stories.HOME = HOME

function Stories.new(kit: any, o: any): any
	local self = setmetatable({
		kit = kit,
		o = o,
		state = nil :: any,
		people = {} :: { [string]: Person },
		run = 0, -- every new beginning makes what was still being carved for the old one void
		kept = {} :: { [string]: any },
		photos = {} :: { [string]: any },
		levers = {} :: { any },
		drop = 0, -- 0 to 1: how far the levers have come down
		told = -99, -- when the last line of a story was said
		scene = nil :: any,
		t = 0,
	}, Stories)
	Kyuti.new(self)
	return self
end

-- ---------------------------------------------------------------- people
local function remove(self: any, name: string)
	local p = self.people[name]
	self.people[name] = nil
	if p then
		p.f:destroy()
	end
end
-- who stands there as soon as it has been made. `ready` gets the figure
local function enter(
	self: any,
	name: string,
	kind: string,
	look: number,
	opt: any,
	at: CFrame,
	out: boolean,
	ready: ((any) -> ())?
)
	remove(self, name)
	local run = self.run
	task.spawn(function()
		local ok, f = pcall(self.kit.folk.new, self.kit.parent, kind, look, opt)
		if not ok or not f then
			warn("[Stories] " .. name .. ": " .. tostring(f))
			return
		end
		local state = self.state
		local wanted = state.story ~= nil
			or name == "trainee" and state.aboard ~= nil
			or name == "marge" and state.marge ~= nil
			or name == "caller" and state.caller ~= nil
			or string.sub(name, 1, 5) == "guest"
		if run ~= self.run or self.people[name] or not wanted then
			f:destroy() -- it took so long to make that the step is over
			return
		end
		call(f, "place", at)
		self.people[name] = { f = f, out = out }
		if ready then
			ready(f)
		end
	end)
end
local function walk(f: any, points: { Vector3 }, look: CFrame?, speed: number?, done: (() -> ())?)
	call(f, "walk", points, function()
		if look then
			call(f, "place", cf(points[#points]) * look)
		end
		if done then
			done()
		end
	end, speed or BusPlan.KID_RUN)
end
local function carries(self: any, p: Person?, what: string?)
	if not p then
		return
	end
	if not what then
		call(p.f, "card", nil)
		p.thing = nil
		return
	end
	task.spawn(function()
		local m = Things.get(what)
		if m and self.kit.parent and p.f.model and p.f.model.Parent then
			call(p.f, "card", m)
			p.thing = m
		elseif m then
			m:Destroy()
		end
	end)
end
-- out of the bus and away
local function leaves(self: any, name: string)
	local p = self.people[name]
	if not p or p.gone then
		return
	end
	p.leaves = nil
	if p.out then
		call(p.f, "wave", 2)
		-- Benno: past the line of the kids, up the path and into the school
		local side = -16 + BusPlan.LINE.lane
		local back = { v3(BusPlan.LINE.x - 1.5, -1.5, side), v3(BusPlan.LINE.last, -1.5, side) }
		walk(p.f, if name == "trainee" then back else { AWAY }, nil, 7, function()
			p.gone = true
		end)
	else
		local at = stands(p.f)
		p.out = true
		walk(p.f, { v3(0, 0, at.Z), INSIDE, BusPlan.IN, OUT, AWAY }, nil, BusPlan.KID_RUN, function()
			p.gone = true
		end)
	end
end
local TRAINEE = { aboard = CFrame.lookAt(SPOTS.aboard, SPOTS.aboard + v3(1, 0, -0.4)) }

-- Who rides along after trip 20. Those who got their cards back ride as themselves; the first of them is Benno. In a crew that let
-- them stay in the first version they keep the shape that crew knows
local LOST: { { any } } = { { "mouse", 129 }, { "frog", 171 }, { "owl", 122 }, { "cat", 94 }, { "hedgehog", 87 } }
local function face(self: any, i: number): (string, number, any)
	local state = self.state
	if state.benno and i == 1 then
		return "cow", 409, { home = "fam_17" }
	elseif state.fakes == "stay" then
		return "alien", i, nil
	end
	local q = LOST[(self.o.trip() + i) % #LOST + 1]
	return q[1], q[2], { home = "lantern" }
end
local function guests(self: any, n: number, now: boolean)
	for i = 1, 2 do
		local name = "guest" .. i
		local p = self.people[name]
		if i > n then
			if p then
				leaves(self, name)
			end
		elseif not p or p.gone or p.out then
			-- where the last row has no bench, in front of the box
			local at = v3(BusPlan.LOST_BOX.Position.X - 0.2, 0, BusPlan.ROW_Z[5] - 3.6 + i * 2)
			local kind, look, opt = face(self, i)
			enter(
				self,
				name,
				kind,
				look,
				opt,
				if now then cf(at) * OUTWARD else BusPlan.STEP_OUT * OUTWARD,
				false,
				function(f)
					carries(self, self.people[name], "card")
					if now then
						call(f, "wave", 2)
					else
						walk(f, { BusPlan.IN, INSIDE, v3(0, 0, at.Z), at }, OUTWARD, nil, function()
							call(f, "wave", 3)
						end)
					end
				end
			)
		end
	end
end

-- ---------------------------------------------------------------- the steps, one by one
local HARE, FOX = { home = "lantern" }, { home = "lantern" }
local AHEAD = CFrame.identity -- looks out of the windscreen
local function clear(self: any)
	local s = self.scene
	self.scene = nil
	if s then
		for _, x in s.things do
			x:Destroy()
		end
	end
end
local function scene(self: any): any
	clear(self)
	local s = { things = {} :: { Instance }, since = self.t }
	self.scene = s
	return s
end
local function mist(self: any, s: any)
	local p = Instance.new("Part")
	p.Name, p.Transparency, p.Anchored = "StoryFog", 1, true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Size, p.CFrame = v3(70, 12, 30), cf(0, 5, -56)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(208, 216, 226))
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.72),
		NumberSequenceKeypoint.new(0.7, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Size = NumberSequence.new(16, 24)
	e.Lifetime = NumberRange.new(3, 4)
	e.Speed = NumberRange.new(1, 3)
	e.Rotation = NumberRange.new(0, 360)
	e.LightInfluence = 0.8
	e.Rate = 16
	e.Parent = p
	p.Parent = self.kit.parent
	s.fog = e
	table.insert(s.things, p)
end
local function pair(self: any, n: number, now: boolean)
	local from = cf(BusPlan.IN)
	local ira, tessa: Vector3 = SPOTS.ira, SPOTS.tessa
	if n == 5 then
		ira = tessa + v3(1.5, 0, 0) -- close together
	end
	enter(self, "ira", "hare", 1 * 7 + 3, HARE, if now then cf(ira) else from, false, function(f)
		if not now then
			walk(f, { ira }, AHEAD, 7)
		end
		if n == 2 or n == 3 then
			carries(self, self.people.ira, "torch")
		elseif n == 5 then
			call(f, "receive", "blanket", true)
		else
			call(f, "want", "cold")
		end
	end)
	enter(self, "tessa", "fox", 2 * 7 + 3, FOX, if now then cf(tessa) else from * cf(-1.4, 0, 0), false, function(f)
		if not now then
			walk(f, { tessa }, AHEAD, 7)
		end
		if n == 5 then
			call(f, "receive", "blanket", true)
		end
	end)
end
local function shines(p: Person?)
	local m = p and p.thing
	local glass = m and m:FindFirstChildWhichIsA("BasePart")
	if glass and not glass:FindFirstChild("Shine") then
		local l = Instance.new("PointLight")
		l.Name, l.Color, l.Range, l.Brightness = "Shine", Color3.fromRGB(255, 226, 160), 14, 1.6
		l.Parent = glass
	end
end

local DID: { [string]: (any, any?) -> () } = {}
local BEGIN: { [string]: (any, number, boolean) -> () } = {}
function BEGIN.trainee(self, n, now)
	local at: Vector3 = SPOTS.door
	enter(
		self,
		"trainee",
		"trainee",
		n,
		nil,
		if now then cf(at) * OUTWARD else cf(at + v3(9, 0, 5)) * OUTWARD,
		true,
		function(f)
			if self.state.aboard then
				DID.ride(self) -- they said yes before he could be seen
				return
			elseif now then
				return
			end
			walk(f, { at }, OUTWARD, 9, function()
				call(f, "start", "salute", 1.6)
			end)
		end
	)
end
function BEGIN.ira(self, n, now)
	local s = scene(self)
	if n == 1 and self.state.phase == "stop" then
		return -- the two of the first trip are passengers: they stand there already
	elseif n == 4 then
		local door = BusPlan.FRONT_DOOR.Position + v3(-3, 0, 5)
		enter(self, "albert", "mole", 1, { grown = true }, cf(door) * OUTWARD, true, function(f)
			call(f, "wave", 2)
		end)
		pair(self, n, true)
		s.home = true
		return
	end
	pair(self, n, now)
	if n == 2 then
		task.spawn(function()
			local m = Things.get("battery")
			if m and self.scene == s and not s.lit then
				m:PivotTo(HOME.battery)
				m.Parent = self.kit.parent
				s.battery = m
				table.insert(s.things, m)
			elseif m then
				m:Destroy()
			end
		end)
	elseif n == 3 then
		mist(self, s)
		task.spawn(function()
			local m = Things.get("tower")
			if m and self.scene == s then
				m.Parent = self.kit.parent
				s.tower, s.way = m, -190
				table.insert(s.things, m)
			elseif m then
				m:Destroy()
			end
		end)
	end
end
-- the teacher is the one who stands at the gate all the time: she comes to the door and goes back
function BEGIN.park(self, n, now)
	local place = self.o.here()
	local f = place and place.family
	if not f or type(f.walk) ~= "function" then
		return
	end
	local s = scene(self)
	s.park, s.place = f, place
	s.base = if typeof(f.cf) == "CFrame" then f.cf else cf(stands(f)) * OUTWARD
	local at = OUT + v3(-0.4, 0, 4.6)
	if now then
		call(f, "place", cf(at) * OUTWARD)
	else
		walk(f, { at }, OUTWARD, 12, function()
			call(f, "nod")
		end)
	end
	s.steps = n
end

function DID.ride(self)
	local p = self.people.trainee
	if not p then
		return
	end
	p.out = false
	walk(
		p.f,
		{ OUT, BusPlan.IN, INSIDE, v3(0, 0, SPOTS.aboard.Z), SPOTS.aboard },
		TRAINEE.aboard.Rotation,
		12,
		function()
			call(p.f, "start", "salute", 1.6)
		end
	)
	self.kit.sound("kid_board", OUT)
end
-- he goes into the box by himself, a little offended
function DID.grab(self)
	local p = self.people.trainee
	if not p then
		return
	end
	p.out = false
	local box = BusPlan.LOST_BOX.Position
	local inside = self.kit.bus and self.kit.bus.inside
	self.kit.sound("alien_got", OUT)
	walk(p.f, { OUT, BusPlan.IN, INSIDE, v3(0, 0, box.Z), box + v3(-3, 0, 0) }, nil, 15, function()
		call(inside, "lid", 1, self.state and self.state.boxed or 0)
		call(p.f, "hop", box + v3(0, 0.4, 0), 0.5)
		self.kit.sound("box_giggle", box)
		task.delay(0.6, function()
			p.gone = true
			call(inside, "lid", 0, self.state and self.state.boxed or 0)
		end)
	end)
end
function DID.battery(self)
	local s = self.scene
	if s then
		s.lit = true
		if s.battery then
			s.battery.Parent = nil
		end
	end
	shines(self.people.ira)
	self.kit.sound("places_bolt", SPOTS.ira)
	call(self.people.ira and self.people.ira.f, "proud")
end
function DID.buttons(self)
	local s = self.scene
	call(s and s.park, "wave", 2)
	self.kit.sound("signs_paw", SPOTS.tray)
end
function DID.left(self)
	for _, name in { "ira", "tessa" } do
		call(self.people[name] and self.people[name].f, "cheer")
	end
	self.kit.sound("signs_rescue")
end

local U: any =
	{ call = call, enter = enter, walk = walk, remove = remove, leaves = leaves, scene = scene, BEGIN = BEGIN }
local Small = Lends(U)
local Caller = (require :: any)(script.Caller)(U)
for id, begin in Small.BEGIN do
	BEGIN[id] = begin
end
for how, did in Small.DID do
	DID[how] = did
end

local function ends(self: any)
	local s = self.scene
	if s and s.park then
		walk(s.park, { s.base.Position }, s.base.Rotation, 8)
	end
	if s and s.home then
		for i, name in { "tessa", "ira", "albert" } do
			task.delay(i * 0.9 - 0.9, leaves, self, name)
		end
	end
	if s and s.fog then
		s.fog.Enabled = false
		task.delay(5, function()
			if self.scene == s then
				clear(self)
			end
		end)
	else
		clear(self)
	end
	for _, name in { "ira", "tessa" } do
		local p = self.people[name]
		if p and not p.out then
			p.leaves = true
		end
	end
	local p = self.people.trainee
	if p and p.out and not p.gone then
		leaves(self, "trainee")
	end
	Small.ends(self)
end

-- ---------------------------------------------------------------- what stays in the bus
local function keeps(self: any)
	local want: { [string]: boolean } = {}
	local list = Rules.things(self.state.stories or {}, self.state.trainee)
	table.insert(list, "boxwindow")
	table.insert(list, "boxblanket")
	for _, name in list do
		want[name] = true
		if not self.kept[name] then
			self.kept[name] = true
			task.spawn(function()
				local m = Things.get(name)
				if self.kept[name] ~= true then
					if m then
						m:Destroy()
					end
					return -- it was put away meanwhile
				end
				if m then
					m:PivotTo(HOME[name])
					m.Parent = self.kit.parent
					self.kept[name] = m
				else
					self.kept[name] = nil
				end
			end)
		end
	end
	for name, m: any in self.kept do
		if not want[name] then
			self.kept[name] = nil
			if m ~= true then
				m:Destroy()
			end
		end
	end
end
-- on the cork board, beside the old postcards. They belong to the hall, so they roll away with it
local PINS = { { -1.15, 1.35, 0.05 }, { 1.2, 1.4, -0.06 }, { -1.2, -1.15, -0.04 }, { 1.15, -1.1, 0.07 } }
function Stories.shop(self: any, shop: any)
	if not shop or not shop.photos or not shop.model or not self.state or self.state.phase ~= "workshop" then
		return
	end
	local list = Rules.photos(self.state.stories or {}, self.state.trainee, self.state.fakes)
	for id, m: any in self.photos do
		if not table.find(list, id) and m ~= true then
			self.photos[id] = nil
			m:Destroy()
		end
	end
	for _, id in list do
		if self.photos[id] then
			continue
		end
		self.photos[id] = true
		task.spawn(function()
			local m = Things.photo(id, Words.get(id))
			-- only where it stands as it was built can something be pinned to it
			local still = self.state and self.state.phase == "workshop" and shop.model.WorldPivot == CFrame.identity
			if not m or not still or self.photos[id] ~= true then
				if self.photos[id] == true then
					self.photos[id] = nil
				end
				if m then
					m:Destroy()
				end
				return
			end
			-- the last one tells how trip 20 ended, the others hang in the order of the stories
			local n = if id == "cap_run_07"
				then 1
				elseif id == "cap_run_08" then 2
				elseif id == "cap_run_09" then 3
				else 4
			local q = PINS[n]
			m:PivotTo(shop.photos * cf(q[1], q[2], 0.09) * ang(0, 0, q[3]))
			for _, p: any in m:GetDescendants() do
				if p:IsA("BasePart") and shop.home then
					shop.home[p] = p.CFrame
				end
			end
			m.Parent = shop.model
			self.photos[id] = m
		end)
	end
end

-- ---------------------------------------------------------------- what Ride tells
function Stories.sync(self: any, state: any)
	self.run += 1
	self.state = state
	clear(self)
	for name in table.clone(self.people) :: { [string]: Person } do
		remove(self, name)
	end
	-- carve what comes on this trip while nobody waits for it
	local next_ = state.tale
	if next_ then
		task.spawn(function()
			local list: { any } = if next_.id == "trainee"
				then { { kind = "trainee", look = next_.n } }
				elseif next_.id == "ira" then {
					{ kind = "hare", look = 10, home = "lantern" },
					{ kind = "fox", look = 17, home = "lantern" },
				}
				else {}
			if #list > 0 then
				pcall(self.kit.folk.load, list)
			end
			for _, name in if next_.id == "ira" then { "torch", "battery", "tower" } else {} do
				local m = Things.get(name)
				if m then
					m:Destroy()
				end
			end
		end)
	end
	keeps(self)
	guests(self, state.guests or 0, true)
	local s = state.story
	Kyuti.sync(self)
	Small.sync(self)
	Caller.sync(self)
	if state.aboard then
		enter(self, "trainee", "trainee", state.aboard, nil, TRAINEE.aboard, false)
	elseif s and BEGIN[s.id] then
		BEGIN[s.id](self, s.n, true)
	elseif s then
		Kyuti.begin(self, s, true)
	end
end
function Stories.hear(self: any, d: any)
	if not self.state then
		return
	end
	if d.step == "on" and BEGIN[d.id] then
		BEGIN[d.id](self, d.n, false)
	elseif d.step == "on" then
		Kyuti.begin(self, d, false)
	elseif d.step == "did" and DID[d.how] then
		DID[d.how](self, d)
	elseif d.step == "done" then
		keeps(self)
		Small.hall(self)
		if d.id == "ira" and d.n == 4 or d.id == "park" and d.n < 5 then
			self.kit.sound("signs_tape", JAR)
		end
	elseif d.step == "off" then
		ends(self)
		Kyuti.ends(self)
	elseif d.step == "leaves" then
		leaves(self, "trainee")
	elseif d.step == "guests" then
		guests(self, d.n, false)
	end
	Kyuti.hear(self, d)
end
function Stories.takes(self: any, kid: string, f: any, way: { Vector3 }, done: () -> ()): boolean
	return self.state ~= nil and Kyuti.takes(self, kid, f, way, done)
end
function Stories.decided(self: any)
	if self.state then
		keeps(self)
	end
end
-- Marge rides along (Sim/Turns), and somebody holds something out to me (Sim/Hand)
function Stories.marge(self: any, d: any)
	if self.state then
		Small.marge(self, d)
	end
end
function Stories.handed(self: any, id: string?, took: string?)
	if self.state then
		Small.handed(self, id, took)
	end
end
-- somebody in the coat of the boss (Sim/Caller)
function Stories.caller(self: any, d: any)
	if self.state then
		Caller.hear(self, d)
	end
end
function Stories.wreck(self: any, d: any)
	Kyuti.wreck(self, d)
	if d.step == "choose" then
		self.kit.sound("lever_ready", SPOTS.levers[1])
	elseif d.step == "chosen" then
		local stamps = d.how == Rules.BACK
		self.kit.sound(if stamps then "signs_stamp" else "trouble_done", SPOTS.levers[1])
	end
end

function Stories.who(self: any, by: any): any
	if type(by) ~= "string" then
		return by
	end
	local small = Small.who(self, by)
	if small then
		if type(small) == "table" then
			call(small, "talk", 3)
		end
		return small
	end
	local name = if by == "guest" then "guest1" else by
	local p = self.people[name]
	local f = p and p.f or self.o.visitor(by)
	local known = if f then nil else Kyuti.who(self, by)
	if known then
		if type(known) == "table" then
			call(known, "talk", 3)
		end
		return known
	end
	if not f and by == "park" then
		f = self.scene and self.scene.park
	elseif not f and (by == "ira" or by == "tessa") then
		f = self.o.rider(if by == "ira" then "kid_01" else "kid_02")
	end
	if f then
		call(f, "talk", 3)
		return f
	end
	-- nobody is there yet: the words hang where they will stand
	if by == "ira" or by == "tessa" then
		return SPOTS[by] + v3(0, 3.6, 0)
	elseif by == "line" then
		return BusPlan.LINE_FROM + v3(0, 4, 0)
	elseif by == "trainee" or by == "park" or by == "caller" then
		return SPOTS.door + v3(0, 4, 0)
	elseif by == "albert" then
		return BusPlan.FRONT_DOOR.Position + v3(0, 5, 0)
	elseif by == "guest" then
		return BusPlan.LOST_BOX.Position + v3(0, 5, 0)
	end
	return by
end
-- one bubble at a time: what the kids say while they get on would cut the story off
local PASSING = { "^k_on", "^a_door", "^k_cos" }
function Stories.busy(self: any, line: string): boolean
	if string.match(line, "^st%d_") or string.match(line, "^ky_") then
		self.told = self.t
		return false
	end
	if self.t - self.told < 2.6 then
		for _, p in PASSING do
			if string.match(line, p) then
				return true
			end
		end
	end
	return false
end

function Stories.offers(self: any, add: (string, any, string, any?) -> (), item: string?)
	local state = self.state
	if not state then
		return
	end
	Kyuti.offers(self, add, item)
	Small.offers(self, add, item)
	Caller.offers(self, add)
	local w = state.wreck
	if state.phase == "stop" and w and w.step == "choose" then
		-- alone nobody has to wait for anybody
		local note = if #state.crew > 1 then Words.get("t20_lev_wait") else nil
		for n, icon in { "lever_home", "lever_stay" } do
			add("fakes:" .. n, SPOTS.levers[n], icon, { range = 10, near = 0.25, note = note })
		end
	end
	local ask = state.story and state.story.ask
	if ask == "visit" then
		local p = self.people.trainee
		add("story:ride", SPOTS.door + v3(0, 1.8, 0), "card_accept", {
			range = 12,
			rim = p and p.f.model,
			alt = {
				icon = "grab",
				act = function()
					self.kit.ask("use", "story:grab")
				end,
			},
		})
	elseif ask == "battery" and not item then
		local p = self.people.ira
		add(
			"story:battery",
			SPOTS.ira + v3(0, 1.8, 0),
			"story_give",
			{ range = 12, near = 0.12, rim = p and p.f.model }
		)
	elseif ask == "buttons" and not item then
		add("story:buttons", SPOTS.tray + v3(0, 0.2, 0), "story_give", { range = 10, near = 0.1 })
	end
end

-- ---------------------------------------------------------------- every frame
local function hang(self: any, dt: number)
	local w = self.state.wreck
	local on = self.state.phase == "stop" and w ~= nil and w.step == "choose"
	self.drop += ((if on then 1 else 0) - self.drop) * (1 - math.exp(-dt * 5))
	if on and #self.levers == 0 and not self.carves then
		self.carves = true
		task.spawn(function()
			local list = {}
			for n = 1, 2 do
				local m = Things.get("lever" .. n)
				if m then
					table.insert(list, { m = m, n = n, k = 0 })
				end
			end
			self.levers, self.carves = list, false
		end)
	end
	for _, l in self.levers do
		if self.drop < 0.02 and not on then
			l.m.Parent = nil
			continue
		end
		local pull = w and w.lever
		local k = if pull and pull.which == l.n then pull.k else 0
		if w and w.how and w.how == (if l.n == 1 then "home" else "stay") then
			k = 1
		end
		l.k += (k - l.k) * (1 - math.exp(-dt * 8))
		-- the rod is long enough to end in the ceiling, also when the lever is pulled down
		local up = (1 - self.drop) * (Things.UP + 1)
		l.m:PivotTo(cf(SPOTS.levers[l.n] + v3(0, up - l.k * 0.5, 0)))
		l.m.Parent = self.kit.parent
	end
end
local function sets(self: any, dt: number, speed: number)
	local s = self.scene
	if not s then
		return
	end
	local t = self.t - s.since
	if s.tower then
		-- on the left, where one has to steer; it comes by like everything that stands in the water
		s.way += speed * dt
		s.tower:PivotTo(cf(-19, BusPlan.WATER_Y.boat, s.way))
		local lit = (self.t % 1.4) < 0.8
		for _, p in s.tower:GetDescendants() do
			if p:IsA("PointLight") then
				p.Enabled = lit
			elseif p:IsA("BasePart") and p:GetAttribute("Glow") then
				p.Color = if lit then Color3.new(1, 1, 1) else Color3.fromRGB(110, 100, 96)
			end
		end
	end
	if s.tower and t > 2.9 and not s.handed then
		-- Ira hides, and Tessa takes the light
		s.handed = true
		local ira, tessa = self.people.ira, self.people.tessa
		carries(self, ira, nil)
		call(ira and ira.f, "want", "scared")
		if tessa then
			carries(self, tessa, "torch")
			call(tessa.f, "place", cf(SPOTS.tessa) * ang(0, 0.5, 0))
		end
	end
	if s.handed then
		shines(self.people.tessa)
	end
	if s.lit then
		shines(self.people.ira)
	end
	-- he bangs the dead one on his knee
	if s.battery and not s.lit then
		local beat = math.floor(self.t * 1.6)
		if beat ~= s.beat and beat % 4 < 2 then
			s.beat = beat
			self.kit.sound("folk_knock", SPOTS.ira, 0.5)
		end
	end
end
function Stories.step(self: any, dt: number, speed: number)
	local state = self.state
	if not state then
		return
	end
	self.t += dt
	local rolls = state.phase == "road" or state.phase == "caught" or state.phase == "trouble"
	if state.phase ~= self.phase then
		self.phase = state.phase
		if state.phase == "road" and self.scene and self.scene.place then
			-- the bus left before she was back at her gate
			call(self.scene.place, "hide")
			clear(self)
		end
		for name, p in self.people do
			if (state.phase == "stop" and p.leaves) or (state.phase == "workshop" and not p.out) then
				leaves(self, name)
			end
		end
	end
	for name, p: Person in self.people do
		if p.out and state.phase == "road" and not p.at and math.abs(stands(p.f).X) < BusPlan.INNER_X + 1.5 then
			remove(self, name) -- on its way out when the door shut
			continue
		elseif p.out and state.phase == "road" and not p.at then
			-- it stays where the bus has left it
			p.at = self.o.start()
			p.base = if typeof(p.f.cf) == "CFrame" then p.f.cf else cf(stands(p.f))
		end
		if p.at and p.base then
			call(p.f, "place", p.base + self.o.away(p.at))
		end
		call(p.f, "step", dt)
		if p.gone or p.at and self.o.odo() - p.at > 150 then
			remove(self, name)
		end
	end
	if not rolls or self.scene then
		sets(self, dt, speed)
	end
	-- the paper lantern is brighter when the storm is dark
	local lamp: any = self.kept.lantern
	if lamp and lamp ~= true then
		local light: any = lamp:FindFirstChildWhichIsA("PointLight", true)
		if light then
			local want = if state.phase == "caught" or state.waving then 1.8 else 0.7
			light.Brightness += (want - light.Brightness) * (1 - math.exp(-dt * 2))
		end
	end
	Kyuti.step(self, dt, speed)
	Small.step(self, dt)
	hang(self, dt)
end

return Stories
