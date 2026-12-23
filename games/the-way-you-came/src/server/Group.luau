--!strict
-- One house and the people in it. Today every player gets a group of their own; `players` and `behind` are lists
-- so that friends can share a house later without changing what is stored here.
-- The server owns: where everybody has been, doors, lamps, the key, and whether somebody has been reached.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local House = require(Shared.Sim.House)
local Walk = require(Shared.Sim.Walk)
local Trace = require(Shared.Sim.Trace)
local Check = require(Shared.Sim.Check)
local Verdict = require(Shared.Sim.Verdict)
local Finds = require(Shared.Sim.Finds)
local Profile = require(Shared.Sim.Profile)
local Rooms = require(Shared.Sim.Rooms)
local Save = require(script.Parent.Save)

local Group = {}
Group.__index = Group

export type Member = {
	player: Player,
	profile: Profile.Data,
	canSave: boolean,
	trace: Trace.Trace?, -- what this player has done on this floor
	spot: Check.Spot?,
	pitch: number,
	free: boolean, -- walking the floor right now
	refused: number,
	lastUse: number,
	still: number, -- since when they have not moved
	did: { t: number, say: string }?,
	sent: number, -- samples already handed to the clients
}
type Shut = { door: number, at: number }

export type Group = typeof(setmetatable(
	{} :: {
		slot: number,
		players: { Member },
		behind: { Trace.Trace },
		state: string, -- title, floor, landing
		floor: number,
		house: House.House,
		origin: Vector3,
		stair: Vector3, -- foot of the staircase everybody stands in
		nextHouse: House.House?,
		nextOrigin: Vector3,
		open: { [number]: boolean },
		openedAt: { [number]: number },
		lit: { [number]: boolean },
		finds: { number },
		found: { [number]: boolean },
		hasKey: boolean,
		lift: number?, -- floor 1: when the little lift arrives
		pulled: boolean,
		shuts: { Shut },
		ready: boolean,
		result: any,
		rng: Random,
		tell: (Player, string, any) -> (),
	},
	Group
))

local HEAD = 4.4
local now = function(): number
	return workspace:GetServerTimeNow()
end

function Group.new(slot: number, tell: (Player, string, any) -> ()): Group
	return setmetatable({
		slot = slot,
		players = {},
		behind = {},
		state = "title",
		floor = 1,
		house = nil :: any,
		origin = Vector3.zero,
		stair = Vector3.zero,
		nextHouse = nil :: House.House?,
		nextOrigin = Vector3.zero,
		open = {},
		openedAt = {},
		lit = {},
		finds = {},
		found = {},
		hasKey = false,
		lift = nil :: number?,
		pulled = false,
		shuts = {},
		ready = false,
		result = nil :: any,
		rng = Random.new(),
		tell = tell,
	}, Group) :: any
end

function Group.home(self: Group): Vector3
	return Vector3.new(self.slot * 8000, 0, 0)
end

function Group.all(self: Group, topic: string, data: any)
	for _, m in self.players do
		self.tell(m.player, topic, data)
	end
end

function Group.join(self: Group, player: Player, profile: Profile.Data, canSave: boolean): Member
	local m: Member = {
		player = player,
		profile = profile,
		canSave = canSave,
		trace = nil,
		spot = nil,
		pitch = 0,
		free = false,
		refused = 0,
		lastUse = 0,
		still = 0,
		did = nil,
		sent = 0,
	}
	table.insert(self.players, m)
	return m
end

function Group.member(self: Group, player: Player): Member?
	for _, m in self.players do
		if m.player == player then
			return m
		end
	end
	return nil
end

function Group.leave(self: Group, player: Player)
	for i, m in self.players do
		if m.player == player then
			if m.canSave then
				Save.store(player.UserId, m.profile)
			end
			table.remove(self.players, i)
			return
		end
	end
end

local function root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The house belongs to whoever climbed furthest in it. With one player that is simply theirs.
local function lead(self: Group): Member
	local best = self.players[1]
	for _, m in self.players do
		if m.profile.climbed > best.profile.climbed then
			best = m
		end
	end
	return best
end

local function make(self: Group, floor: number): House.House
	local last = lead(self).profile.last
	for try = 1, 5 do
		local ok, h = pcall(House.generate, {
			seed = self.rng:NextInteger(1, 2 ^ 31),
			floor = floor,
			speed = Config.Walk,
			delay = Config.Delay,
			touch = Config.Touch,
			last = last,
		})
		if ok then
			return h :: any
		elseif try == 5 then
			error(h)
		end
	end
	error("no house")
end

-- What a client needs to build the floor.
local function package(self: Group, house: House.House, origin: Vector3, floor: number, how: string): any
	local have = {}
	for _, id in lead(self).profile.finds do
		have[id] = true
	end
	local send = table.clone(house) :: any
	send.solved = nil
	local finds = Finds.choose(#house.finds, have, function()
		return self.rng:NextNumber()
	end)
	return { house = send, origin = origin, floor = floor, how = how, finds = finds }
end

local function enter(self: Group, house: House.House, origin: Vector3, floor: number, finds: { number })
	self.house = house
	self.origin = origin
	self.floor = floor
	self.finds = finds
	self.found = {}
	self.open = {}
	self.openedAt = {}
	self.lit = {}
	self.hasKey = false
	self.lift = nil
	self.pulled = false
	self.shuts = {}
	self.behind = {}
	self.state = "floor"
	for _, m in self.players do
		m.trace = nil
		m.spot = nil
		m.sent = 0
		m.did = nil
		m.free = true
		m.refused = 0
	end
end

-- Puts a character somewhere and keeps it still until the client has built the ground under it.
local function stand(m: Member, at: Vector3, yaw: number, hold: boolean)
	local player = m.player
	if not player.Character or not root(player) then
		player:LoadCharacterAsync()
	end
	local c = player.Character
	local r = c and c:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local hum = c and c:WaitForChild("Humanoid", 10) :: Humanoid?
	if not c or not r or not hum then
		return
	end
	hum.WalkSpeed = Config.Walk
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.UseJumpPower = true
	hum.BreakJointsOnDeath = false
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	r.Anchored = true
	r.AssemblyLinearVelocity = Vector3.zero
	r.AssemblyAngularVelocity = Vector3.zero
	local lift = hum.HipHeight + r.Size.Y / 2
	if hum.RigType == Enum.HumanoidRigType.R6 then
		lift = 3
	end
	c:PivotTo(CFrame.new(at + Vector3.new(0, lift + 0.1, 0)) * CFrame.Angles(0, yaw, 0))
	if not hold then
		r.Anchored = false
		pcall(function()
			r:SetNetworkOwner(player)
		end)
	end
end

local function release(self: Group)
	for _, m in self.players do
		local r = root(m.player)
		if r and r.Anchored then
			r.Anchored = false
			pcall(function()
				r:SetNetworkOwner(m.player)
			end)
		end
	end
end

-- From the title into the house.
function Group.begin(self: Group, floor: number?)
	local n = floor or lead(self).profile.climbed + 1
	local house = make(self, n)
	local origin = self:home()
	self.ready = false
	local p = package(self, house, origin, n, "start")
	enter(self, house, origin, n, p.finds)
	for _, m in self.players do
		stand(m, origin + Vector3.new(house.start.x, 0, house.start.z), math.pi, true)
	end
	self:all("floor", p)
end

function Group.title(self: Group)
	self.state = "title"
	self.behind = {}
	for _, m in self.players do
		m.free = false
		m.trace = nil
		local r = root(m.player)
		if r then
			r.Anchored = true
		end
		if m.canSave then
			Save.store(m.player.UserId, m.profile)
		end
	end
	self:all("title", { climbed = lead(self).profile.climbed })
end

-- The client says the floor stands.
function Group.built(self: Group)
	self.ready = true
	if self.state == "floor" then
		release(self)
	end
end

local function things(self: Group, room: number?): { Verdict.Thing }
	local h = self.house
	local out: { Verdict.Thing } = {}
	local function add(x: number, y: number, z: number, say: string)
		table.insert(out, { x = x, y = y, z = z, say = say })
	end
	if not self.hasKey then
		add(h.key.x, 3.4, h.key.z, "the key")
	end
	for _, d in h.doors do
		if d.lock == "stairs" then
			add(d.x, 4, d.z, "the stairs")
		elseif d.style ~= "open" then
			add(d.x, 4, d.z, if d.style == "door" then "a door" else "a doorway")
		end
	end
	for _, l in h.lamps do
		add(l.x, l.y + 0.6, l.z, if self.lit[l.id] then "a lamp" else "a dark lamp")
	end
	for _, w in h.windows do
		add(w.x, 5.5, w.z, "the window")
	end
	for _, p in h.pictures do
		add(p.x, p.y, p.z, "a picture")
	end
	for i, f in h.finds do
		if not self.found[i] then
			local kind = Finds.list[self.finds[i] or 1]
			add(f.x, 2, f.z, "the " .. (if kind.id == "bulb" then "tiny lamp" else kind.id))
		end
	end
	for _, r in h.rooms do
		if r.id == room then
			for _, it in r.items do
				local size = Rooms.items[it.what]
				local name = if it.what == "clock"
					then "the clock"
					elseif it.what == "bed" then "the bed"
					elseif it.what == "piano" then "the piano"
					elseif it.what == "toyhouse" then "the little house"
					elseif it.what == "statue" then "the statue"
					elseif it.what == "coats" then "the coats"
					elseif it.what == "coveredtall" then "something under a sheet"
					else nil
				if name then
					add(it.x, size.h * 0.6, it.z, name)
				end
			end
		end
	end
	return out
end

local function closed(self: Group): (number) -> boolean
	return function(id: number): boolean
		return not self.open[id]
	end
end

local function judge(self: Group, m: Member, caught: boolean): any
	local tr = m.trace
	if not tr then
		return nil
	end
	local c = Trace.closest(tr, self.behind, 0.05)
	local facts: Verdict.Facts =
		{ metres = nil, caught = caught, walls = 0, looking = nil, speed = 0, doing = nil, stopped = 0 }
	if c then
		local h = self.house
		local a, b = c.me, c.it
		facts.metres = c.d / Config.StudsPerMetre
		facts.walls = House.between(h, a.x, a.z, b.x, b.z, closed(self))
		local function seen(x: number, z: number): boolean
			return House.between(h, a.x, a.z, x, z, closed(self)) == 0
		end
		local room = House.roomAt(h, a.x, a.z)
		local list = things(self, room and room.id)
		table.insert(list, 1, { x = b.x, y = HEAD, z = b.z, say = "it" })
		facts.looking = Verdict.looking(a.x, HEAD, a.z, a.yaw, a.pitch, list, seen)
		local p, q = Trace.at(tr, c.t - 0.4), Trace.at(tr, c.t)
		if p and q then
			facts.speed = math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2) / 0.4
		end
		local back = c.t
		while back > tr.began do
			local s = Trace.at(tr, back)
			if not s or (s.x - a.x) ^ 2 + (s.z - a.z) ^ 2 > 1 then
				break
			end
			back -= 0.5
		end
		facts.stopped = c.t - back
		for _, u in tr.uses do
			if math.abs(u.t - c.t) < 0.9 then
				facts.doing = if u.what == "lamp"
					then (if u.on then "switching on a lamp" else "switching off a lamp")
					elseif u.what == "door" then (if u.on then "opening a door" else "closing a door")
					elseif u.what == "key" then "taking the key"
					elseif u.what == "cord" then "waiting for the key"
					elseif u.what == "find" then "picking something up"
					else nil
			end
		end
	end
	local routes = {}
	for _, o in self.players do
		if o.trace then
			table.insert(
				routes,
				{ owner = o.player.UserId, path = Trace.thin(o.trace, 0.25), began = (o.trace :: Trace.Trace).began }
			)
		end
	end
	return {
		line = Verdict.line(facts),
		metres = facts.metres,
		caught = caught,
		stopAt = if c then c.t - tr.began else nil,
		by = if c then c.owner else nil,
		delay = Config.Delay,
		routes = routes,
	}
end

-- The floor is over, one way or the other. Everybody stands in a staircase; the next floor is built above it.
local function over(self: Group, m: Member, caught: boolean)
	local house = self.house
	local result = judge(self, m, caught)
	self.state = "landing"
	self.ready = false
	for _, o in self.players do
		o.free = false
		local p = o.profile
		if caught then
			Profile.caught(p, house.mood, house.plan)
		else
			Profile.done(p, if result then result.metres else nil, house.mood, house.plan)
			-- a tester may have jumped ahead: the house is as tall as the floor just left
			p.climbed = math.max(p.climbed, self.floor)
		end
		if o.canSave then
			Save.store(o.player.UserId, p)
		end
	end
	if result then
		result.climbed = lead(self).profile.climbed
		result.floor = self.floor
	end
	self.result = result
	local nextFloor = if caught then self.floor else self.floor + 1
	local nextHouse = make(self, nextFloor)
	if caught then
		self.stair = self:home() + Vector3.new(0, 400, -200)
	else
		self.stair = self.origin + Vector3.new(house.stair.x, 0, house.stair.z)
	end
	local top = self.stair + Vector3.new(House.Stair.topX, Config.Rise, House.Stair.d)
	self.nextHouse = nextHouse
	self.nextOrigin = top - Vector3.new(nextHouse.start.x, 0, 0)
	local p = package(self, nextHouse, self.nextOrigin, nextFloor, if caught then "caught" else "stairs")
	p.stair = self.stair
	p.result = result
	self.finds = p.finds
	self.behind = {}
	if caught then
		self:all("caught", { by = result and result.by })
		task.wait(3.4)
		for _, o in self.players do
			stand(o, self.stair + Vector3.new(15, 0, 4.5), math.pi, true)
		end
	end
	self:all("landing", p)
end

-- First step on a floor starts the minute.
local function wake(self: Group, m: Member, t: number)
	if m.trace then
		return
	end
	local tr = Trace.new(m.player.UserId, Config.Delay, t)
	m.trace = tr
	m.still = t
	table.insert(self.behind, tr)
	self:all("began", { owner = m.player.UserId, t = t })
end

local function setDoor(self: Group, id: number, open: boolean, by: string)
	if (self.open[id] or false) == open then
		return
	end
	self.open[id] = open
	self.openedAt[id] = now()
	self:all("door", { id = id, open = open, by = by })
end

-- An intent from a client. Returns nothing: what happened is told to everybody.
function Group.use(self: Group, m: Member, what: string, id: number)
	local t = now()
	local spot = m.spot
	if self.state ~= "floor" or not m.free or not spot or t - m.lastUse < 0.12 then
		return
	end
	m.lastUse = t
	local h = self.house
	local function near(x: number, z: number): boolean
		return (x - spot.x) ^ 2 + (z - spot.z) ^ 2 <= (Config.UseRange + 2.5) ^ 2
	end
	local function note(on: boolean)
		wake(self, m, t)
		Trace.use(m.trace :: Trace.Trace, t, what, id, on)
	end
	if what == "lamp" then
		local l = h.lamps[id]
		if l and near(l.x, l.z) then
			local on = not self.lit[id]
			self.lit[id] = on
			note(on)
			self:all("lamp", { id = id, on = on, by = "you" })
		end
	elseif what == "door" then
		local d = h.doors[id]
		if not d or d.style ~= "door" or not near(d.x, d.z) then
			return
		end
		if d.lock == "stairs" and not self.hasKey then
			self:all("locked", { id = id })
			note(false)
			return
		end
		if d.lock == "bolt" and not self.open[id] then
			-- the bolt is on the side the door was named from second
			local side = (spot.x - d.x) * d.nx + (spot.z - d.z) * d.nz
			if side < 0 and not self.openedAt[id] then
				self:all("locked", { id = id })
				note(false)
				return
			end
		end
		local on = not self.open[id]
		note(on)
		setDoor(self, id, on, "you")
	elseif what == "cord" then
		if self.floor == 1 and h.plan == "first" and not self.pulled and near(h.key.x, h.key.z) then
			self.pulled = true
			note(true)
			local began = (m.trace :: Trace.Trace).began
			self.lift = math.max(t + Config.LiftMin, began + Config.Delay + Config.LiftAfter)
			self:all("lift", { at = self.lift })
		end
	elseif what == "key" then
		if self.hasKey or not near(h.key.x, h.key.z) then
			return
		end
		if h.plan == "first" and (not self.lift or t < self.lift) then
			return
		end
		self.hasKey = true
		note(true)
		self:all("key", {})
	elseif what == "find" then
		local f = h.finds[id]
		if f and not self.found[id] and near(f.x, f.z) then
			self.found[id] = true
			note(true)
			local kind = Finds.list[self.finds[id]]
			local new = Profile.found(m.profile, kind.id)
			self:all("find", { id = id, say = kind.say, new = new, count = #m.profile.finds, of = #Finds.list })
		end
	end
end

function Group.doorOpen(self: Group, d: any, t: number): boolean
	if d.style ~= "door" then
		return true
	end
	-- a door that has just been shut may still have let somebody through
	return self.open[d.id] == true or t - (self.openedAt[d.id] or -10) < 1
end

local function inDoor(self: Group, d: any, reach: number): boolean
	for _, m in self.players do
		local s = m.spot
		if s and (s.x - d.x) ^ 2 + (s.z - d.z) ^ 2 < reach * reach then
			return true
		end
	end
	return false
end

-- Nobody falls for ever. Whatever went wrong, you are back on the floor within a few steps of where you were.
local function rescue(self: Group)
	local onFloor = self.state == "floor"
	if not self.ready or not (onFloor or self.state == "landing") then
		return
	end
	local base = if onFloor then self.origin else self.stair
	for _, m in self.players do
		local r = root(m.player)
		if r and not r.Anchored and r.Position.Y < base.Y - 3 then
			local at = Vector3.new(15, 0, 4.5)
			if onFloor then
				local s: any = m.spot or self.house.start
				at = Vector3.new(s.x, 0, math.max(s.z, 1.5))
			end
			print(string.format("[%s] caught a fall in state %s, at %s", Config.Title, self.state, tostring(at)))
			stand(m, base + at, math.pi, false)
		end
	end
end

-- What the ones behind do with doors and switches. They never do anything of their own.
local function echo(self: Group, tr: Trace.Trace, t: number)
	local h = self.house
	for _, u in Trace.due(tr, t) do
		if u.what == "lamp" then
			local on = not self.lit[u.id]
			self.lit[u.id] = on
			self:all("lamp", { id = u.id, on = on, by = "it", owner = tr.owner })
		elseif u.what == "door" then
			local d = h.doors[u.id]
			if d.lock == "stairs" then
				self:all("locked", { id = u.id, by = "it" })
			elseif u.on and self.open[u.id] then
				-- you left it open: it closes it, once it is through
				local at = Trace.passes(tr, u.t, 3, d.x, d.z, d.nx, d.nz, 2.6)
				table.insert(self.shuts, { door = u.id, at = if at then at + tr.delay + 0.55 else t })
			else
				setDoor(self, u.id, not self.open[u.id], "it")
			end
		end
		self:all("gesture", { owner = tr.owner, what = u.what, id = u.id })
	end
	-- a shut door in its way opens for it and closes behind it
	for _, d in h.doors do
		if d.style == "door" and not self.open[d.id] and d.lock ~= "stairs" then
			local at = Trace.passes(tr, t - tr.delay, 0.45, d.x, d.z, d.nx, d.nz, 2.6)
			if at then
				setDoor(self, d.id, true, "it")
				table.insert(self.shuts, { door = d.id, at = at + tr.delay + 0.55 })
			end
		end
	end
	for i = #self.shuts, 1, -1 do
		local s = self.shuts[i]
		-- never on somebody who stands in the doorway
		if t >= s.at and not inDoor(self, h.doors[s.door], 2.4) then
			table.remove(self.shuts, i)
			setDoor(self, s.door, false, "it")
		end
	end
end

-- Hands the clients the next seconds of every replay, a little ahead of time so that it can move smoothly.
local AHEAD = 1.2
local function stream(self: Group, m: Member, t: number)
	local tr = m.trace
	if not tr then
		return
	end
	local out = {}
	while tr.samples[m.sent + 1] and tr.samples[m.sent + 1].t + tr.delay <= t + AHEAD do
		m.sent += 1
		local s = tr.samples[m.sent]
		table.insert(out, { s.t, s.x, s.y, s.z, s.yaw, s.pitch })
	end
	if #out > 0 then
		self:all("behind", { owner = tr.owner, list = out })
	end
end

function Group.step(self: Group, tick: boolean)
	local t = now()
	rescue(self)
	if self.state == "floor" then
		for _, m in self.players do
			local r = root(m.player)
			if not r or r.Anchored or not m.free then
				continue
			end
			local p = r.Position - self.origin
			local last = m.spot
			if not last then
				if (p - Vector3.new(self.house.start.x, p.Y, self.house.start.z)).Magnitude > 6 then
					continue
				end
				last = { x = p.X, z = p.Z, t = t, room = self.house.start.room }
				m.spot = last
				m.still = t
			end
			local spot = last :: Check.Spot
			if t - spot.t < 1 / Config.SampleRate - 0.004 then
				continue
			end
			local room = Check.step(self.house, spot, p.X, p.Z, t, Config.Run, function(d)
				return self:doorOpen(d, t)
			end)
			if not room then
				m.refused += 1
				if m.refused > 12 then
					-- half a second of steps that cannot be real: back to the last one that was
					m.refused = 0
					spot.t = t
					r.CFrame = CFrame.new(self.origin + Vector3.new(spot.x, p.Y, spot.z)) * r.CFrame.Rotation
				end
				continue
			end
			m.refused = 0
			if not m.trace and (p.X - self.house.start.x) ^ 2 + (p.Z - self.house.start.z) ^ 2 > 2.25 then
				wake(self, m, t)
			end
			if (p.X - spot.x) ^ 2 + (p.Z - spot.z) ^ 2 > 0.01 then
				m.still = t
			end
			m.spot = { x = p.X, z = p.Z, t = t, room = room }
			-- a door that was shut while you stood in it lets you out on either side
			for _, id in self.house.rooms[room].doors do
				local d, at = self.house.doors[id], self.openedAt[id]
				if at and not self.open[id] and t - at < 1 and (p.X - d.x) ^ 2 + (p.Z - d.z) ^ 2 < 9 then
					self.openedAt[id] = t
				end
			end
			local _, yaw = r.CFrame:ToOrientation()
			if m.trace then
				Trace.add(m.trace, { t = t, x = p.X, y = 0, z = p.Z, yaw = yaw, pitch = m.pitch })
			end
			if self.house.rooms[room].kind == "stairwell" then
				local door = self.house.stair
				-- inside the staircase and clear of the door
				if p.X > door.x + 2 and p.X < door.x + House.Stair.w - 2 and p.Z > door.z + 2 then
					over(self, m, false)
					return
				end
			end
		end
		for _, tr in self.behind do
			echo(self, tr, t)
			local it = Trace.behind(tr, t)
			if it then
				for _, m in self.players do
					local s = m.spot
					if m.free and s and (s.x - it.x) ^ 2 + (s.z - it.z) ^ 2 < Config.Touch ^ 2 then
						over(self, m, true)
						return
					end
				end
			end
		end
		if tick then
			for _, m in self.players do
				stream(self, m, t)
			end
		end
	elseif self.state == "landing" and self.ready and self.nextHouse then
		local next = self.nextHouse :: House.House
		for _, m in self.players do
			local r = root(m.player)
			if r then
				local p = r.Position - self.nextOrigin
				if p.Y > 1 and p.Z > 1.6 and p.Z < 12 and math.abs(p.X - next.start.x) < 12 then
					local floor = if self.result and self.result.caught then self.floor else self.floor + 1
					enter(self, next, self.nextOrigin, floor, self.finds)
					self.nextHouse = nil
					-- you came in by the stairs: that is where it will come from
					m.spot = { x = p.X, z = p.Z, t = t, room = next.start.room }
					wake(self, m, t)
					self:all("entered", { floor = floor })
					return
				end
			end
		end
	end
end

-- On the landing the client has built what is above; let go of the player.
function Group.land(self: Group)
	self.ready = true
	release(self)
end

Group.stand = stand
Group.over = over
Group.walk = Walk
return Group
