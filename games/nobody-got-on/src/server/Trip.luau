--!strict
--[[ Trip: the one bus of this server and everybody in it. Runs Sim/Ride with real players and tells the clients.
What is said, with every field: docs/messages.md. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage.Shared
local BusPlan = require(Shared.BusPlan)
local Profile = require(Shared.Sim.Profile)
local Ride = require(Shared.Sim.Ride)
local Rng = require(Shared.Sim.Rng)
local StopTypes = require(Shared.StopTypes)
local Body = require(script.Parent.Body)
local Save = require(script.Parent.Save)

local Trip = {}

export type Member = {
	player: Player,
	data: Profile.Data,
	saves: boolean, -- false: the save could not be read, so it is never written over
	ready: boolean,
	item: Ride.Item?,
	steer: number,
	look: { cf: CFrame, w: number, h: number, t: number }?,
	roof: boolean,
	acts: number,
}
type Stop = {
	rule: StopTypes.Rule,
	order: StopTypes.Order,
	guests: { StopTypes.Guest },
	plan: any,
	part: StopTypes.ServerPart?,
	open: number?, -- when the door opened
	left: { [number]: boolean }, -- guests on board
	count: number,
	done: boolean,
	horn: number?, -- it leaves at this time
	warned: boolean,
}

local SOON = 8 -- seconds before a stop its plan goes out
local PULL = 6 -- so long the horn calls before the bus takes everybody in
local FEET = 3 -- the root of a character is about so far above its feet

local members: { Member } = {}
local byPlayer: { [Player]: Member } = {}
local body: Body.Body
local night: Ride.Night
local names: { Profile.Known } = {} -- the stops of this night
local driver: Member? = nil
local stop: Stop? = nil
local waiting: Profile.Guest? = nil -- the one who was put off by mistake, until the end of the night
local ended = 0
local guestRng = Rng.new(1)
local moodAt, tickAt = 0, 0
local tellAll: (string, any) -> ()
local tellOne: (Player, string, any) -> ()
local tick: (any) -> ()

-- ---------------------------------------------------------------- the stops that are built
local ready: { Profile.Known } = {}
local rules: { [string]: StopTypes.Rule } = {}
local parts: { [string]: any } = {}
local function find()
	local rulesIn, partsIn = Shared.Sim.Stops, ServerScriptService.Server.Stops
	for _, m in rulesIn:GetChildren() do
		local part = partsIn:FindFirstChild(m.Name)
		if m:IsA("ModuleScript") and part and part:IsA("ModuleScript") then
			local ok, rule = pcall(require, m)
			local ok2, made = pcall(require, part)
			if ok and ok2 and type(rule) == "table" and type(rule.number) == "number" and type(made) == "table" then
				rules[rule.id] = rule
				parts[rule.id] = made
				table.insert(ready, { id = rule.id, number = rule.number, leg = rule.leg })
			elseif not (ok and ok2) then
				warn(string.format("stop %s does not load: %s", m.Name, tostring(if ok then made else rule)))
			end
		end
	end
	table.sort(ready, function(a: Profile.Known, b: Profile.Known)
		return a.number < b.number
	end)
end

-- ---------------------------------------------------------------- people
local function root(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function feet(p: Player): Vector3?
	local r = root(p)
	return r and r.Position - Vector3.new(0, FEET, 0)
end

local function put(p: Player, at: CFrame)
	local c = p.Character
	if c then
		c:PivotTo(at * CFrame.new(0, FEET, 0))
		local r = root(p)
		if r then
			r.AssemblyLinearVelocity = Vector3.zero
		end
	end
end

local function inBus(p: Player): boolean
	local at = feet(p)
	return at ~= nil
		and math.abs(at.X) < BusPlan.WIDTH / 2 + 0.6
		and math.abs(at.Z) < BusPlan.LENGTH / 2 + 1
		and at.Y > -1.4
		and at.Y < BusPlan.ROOF_Y - 2
end

local function near(p: Player, spot: Vector3, range: number): boolean
	local at = feet(p)
	return at ~= nil and ((at - spot) * Vector3.new(1, 0.5, 1)).Magnitude < range + 3
end

local function aisle(i: number): CFrame
	return CFrame.new(0, 0, -13 + i * 2.5)
end

local function stand(m: Member)
	local c = m.player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h then
		h.Sit = false
	end
end

local function setDriver(m: Member?)
	if driver == m then
		return
	end
	local old = driver
	driver = m
	if old then
		old.steer = 0
		stand(old)
		-- beside the wheel, looking along the bus
		task.delay(0.1, function()
			if driver ~= old and old.player.Character then
				put(old.player, CFrame.new(-0.6, 0, -15.5) * CFrame.Angles(0, math.pi, 0))
			end
		end)
	end
	if m then
		m.acts = 0
		local c = m.player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			body.seat:Sit(h)
		end
	end
	tellAll("wheel", { who = m and m.player.UserId })
end

local function carry(m: Member, item: Ride.Item?, spilt: boolean?)
	m.item = item
	tellAll("carry", { who = m.player.UserId, item = item, spilt = spilt })
end

-- ---------------------------------------------------------------- what everybody sees
-- Does somebody's picture show this seat? The client says where its camera is, but it has to be in its own head.
local function shows(look: { cf: CFrame, w: number, h: number }, at: Vector3): boolean
	local p = look.cf:PointToObjectSpace(at)
	return p.Z < -0.4 and math.abs(p.X) < -p.Z * look.w * 1.12 + 1.6 and math.abs(p.Y) < -p.Z * look.h * 1.12 + 1.8
end

local function seen(row: number, side: string): boolean
	local at = BusPlan.seat(row, side :: BusPlan.Side).Position + Vector3.new(0, 1.6, 0)
	local now = os.clock()
	for _, m in members do
		local look = m.look
		if look and now - look.t < 0.7 and not m.roof and inBus(m.player) then
			if shows(look, at) then
				return true
			end
			local mirror = BusPlan.MIRROR.Position
			if look.cf.Position.Z < -4 and shows(look, mirror) then
				return true
			end
		end
	end
	return false
end

-- ---------------------------------------------------------------- telling
local function riderCard(r: Ride.Rider): any
	return {
		id = r.id,
		kind = r.kind,
		seed = r.seed,
		version = r.version,
		row = r.row,
		side = r.side,
		want = r.want,
		mood = r.mood,
	}
end

local function legCard(): any
	return {
		kind = night.legKind,
		seed = night.legSeed,
		length = night.length,
		dist = night.dist,
		ending = night.ending,
	}
end

local function stopCard(s: Stop): any
	return { id = s.rule.id, order = s.order, guests = s.guests, left = s.left }
end

local function forkCard(): any
	return {
		home = Ride.worth(night),
		next = Ride.PAY[math.min(night.stops + 1, #Ride.PAY)],
		can = Ride.most(night) > 0 and night.setup.stops[night.stops + 1] ~= nil,
	}
end

local function host(): Member?
	return members[1]
end

local function everything(): any
	local riders = {}
	for _, r in night.riders do
		table.insert(riders, riderCard(r))
	end
	local people = {}
	for _, m in members do
		table.insert(people, { id = m.player.UserId, item = m.item })
	end
	local h = host()
	local s = stop
	local regular, parts_, paint, open = {}, {}, "", 1
	if h then
		regular, parts_, paint, open = Profile.regulars(h.data), h.data.parts, h.data.paint, Profile.open(h.data)
	end
	return {
		phase = night.phase,
		night = night.setup.night,
		stops = night.stops,
		leg = legCard(),
		x = night.x,
		driver = driver and driver.player.UserId,
		riders = riders,
		people = people,
		stop = s and stopCard(s),
		since = if s and s.open then workspace:GetServerTimeNow() - s.open else nil,
		bus = { regulars = regular, parts = parts_, paint = paint, open = open, stop = s and s.rule.number },
	}
end

local function profile(m: Member)
	tellOne(m.player, "profile", { data = m.data, sale = Profile.sale(m.data) })
end

local function keep(m: Member)
	if m.saves then
		Save.store(m.player.UserId, m.data)
	end
end

local function door(open: boolean)
	body.door.CanCollide = not open
	tellAll("door", { open = open })
end

-- ---------------------------------------------------------------- a night begins
local function begin()
	local h = host()
	local data = if h then h.data else Profile.new()
	local seed = if data.night == 1
		then 1
		else data.night * 7919 + (if h then h.player.UserId % 1000 else 0) + (Profile.count(data, "moth") * 13)
	names = Profile.line(data, ready, seed, 8)
	local list = {}
	for _, s in names do
		table.insert(list, { id = s.id, leg = s.leg })
	end
	night = Ride.new({
		seed = seed,
		night = data.night,
		players = #members,
		heater = data.parts.stove,
		radio = data.parts.radio,
		stops = list,
	})
	-- what lies behind the gate of the depot is the way to the first stop
	if list[1] then
		night.legKind = list[1].leg
	end
	guestRng = Rng.new(seed + 5)
	waiting = nil
	stop = nil
	ended = 0
	setDriver(nil)
	for i, m in members do
		m.item = nil
		m.roof = false
		if not inBus(m.player) then
			put(m.player, aisle(i))
		end
	end
	door(false)
	tellAll("night", everything())
	for _, m in members do
		profile(m)
	end
end

local function finish(won: boolean, lost: Ride.Rider?)
	ended = os.clock()
	local riders = {}
	for _, r in night.riders do
		if won and not r.wrong then
			table.insert(riders, { id = r.id, kind = r.kind, version = r.version, pay = Ride.pay(night, r) })
		end
	end
	for _, m in members do
		local out = Profile.finish(m.data, won, riders, if m == host() then waiting else nil)
		keep(m)
		tellOne(m.player, "end", {
			won = out.won,
			people = out.people,
			coins = out.coins,
			best = out.best,
			isBest = out.isBest,
			mark = out.mark,
			regular = out.regular,
			opened = out.opened,
			riders = riders,
			-- the truth: where the ones who never got on sat, and which one it was
			trail = night.trail,
			lost = lost and riderCard(lost),
			right = night.putOff.right,
			wrong = night.putOff.wrong,
		})
		profile(m)
	end
end

-- ---------------------------------------------------------------- stops
local function order(id: string, hard: number?, most: number?): Stop
	local rule = rules[id]
	local h = host()
	local index = night.stops + 1
	local n = math.clamp(most or Ride.most(night), 1, 3)
	local ord: StopTypes.Order = {
		seed = night.setup.seed * 31 + index,
		players = math.clamp(#members, 1, 4),
		hard = hard or (if h then Profile.hard(h.data, id, index) else 0),
		most = n,
	}
	local guests: { Profile.Guest } = {}
	if night.setup.night == 1 and index == 1 then
		guests[1] = { kind = "hare", seed = 7, version = 1 }
		if n > 1 then
			guests[2] = { kind = "moth", seed = 11, version = 1 }
		end
	elseif index == 1 and h and h.data.waiting then
		guests[1] = h.data.waiting :: Profile.Guest
		h.data.waiting = nil
	end
	while #guests < n do
		table.insert(guests, Profile.guest(guestRng, guests))
	end
	return {
		rule = rule,
		order = ord,
		guests = guests,
		plan = rule.plan(ord),
		part = nil,
		open = nil,
		left = {},
		count = 0,
		done = false,
		horn = nil,
		warned = false,
	}
end

local function guard(what: string, f: () -> ())
	local ok, err = pcall(f)
	if not ok then
		warn(string.format("stop, %s: %s", what, tostring(err)))
	end
end

local function hostOf(s: Stop): StopTypes.Host
	local function opened(): number
		return if s.open then workspace:GetServerTimeNow() - s.open else 0
	end
	return {
		order = s.order,
		guests = s.guests,
		bring = function(i, from)
			if s.left[i] or not s.guests[i] or stop ~= s then
				return false
			end
			s.left[i] = true
			local r = Ride.board(night, s.guests[i])
			if not r then
				return false
			end
			s.count += 1
			local c = riderCard(r)
			c.guest = i
			c.from = from
			tellAll("board", c)
			return true
		end,
		brought = function()
			return s.count
		end,
		done = function()
			if not s.done then
				s.done = true
				tellAll("done", {})
			end
		end,
		now = opened,
		left = function()
			return s.rule.seconds - opened()
		end,
		tell = function(what, data, to)
			if to then
				tellOne(to, "stop", { what = what, data = data })
			else
				tellAll("stop", { what = what, data = data })
			end
		end,
		people = function()
			local list = {}
			for _, m in members do
				table.insert(list, m.player)
			end
			return list
		end,
		at = feet,
		near = near,
		inBus = inBus,
		move = put,
	}
end

-- the landscape behind this stop, so that it can be carved in time
local function after(): string?
	local next = night.setup.stops[night.stops + 1]
	return if next then next.leg else nil
end

local function openStop(s: Stop)
	s.open = workspace:GetServerTimeNow()
	body.ground.CanCollide = not s.rule.ownGround
	setDriver(nil)
	guard("new", function()
		s.part = parts[s.rule.id].new(hostOf(s), s.plan)
	end)
	door(true)
	tellAll("arrived", { id = s.rule.id, at = s.open, seconds = s.rule.seconds, after = after() })
end

local function closeStop(s: Stop)
	guard("over", function()
		local p = s.part
		if p and p.over then
			p.over()
		end
	end)
	-- nobody leaves a stop alone
	if s.count == 0 and #s.guests > 0 then
		hostOf(s).bring(1, BusPlan.STEP_OUT.Position)
	end
	local h = host()
	if h then
		h.data.stops[s.rule.id] = (h.data.stops[s.rule.id] or 0) + 1
	end
	stop = nil
	for i, m in members do
		if not m.roof and not inBus(m.player) then
			put(m.player, aisle(i))
		end
	end
	body.ground.CanCollide = true
	door(false)
	Ride.go(night)
	tellAll("left", { leg = legCard() })
end

-- the wheel at a stop: the horn. It drives when everybody is in, or after a few seconds
local function leaveStop(s: Stop)
	if not s.horn then
		s.horn = os.clock() + PULL
		tellAll("horn", { seconds = PULL })
	end
end

local function stepStop(s: Stop, dt: number)
	local opened = s.open
	if not opened then
		return
	end
	local p = s.part
	if p and p.step then
		guard("step", function()
			(p.step :: any)(dt)
		end)
		if stop ~= s then
			return
		end
	end
	local left = s.rule.seconds - (workspace:GetServerTimeNow() - opened)
	if left < 10 and not s.warned then
		s.warned = true
		tellAll("horn", { seconds = 10 })
	end
	local out = 0
	for _, m in members do
		out += if m.roof or inBus(m.player) then 0 else 1
	end
	if left <= 0 or (s.horn and (out == 0 or os.clock() > s.horn)) then
		closeStop(s)
	end
end

-- ---------------------------------------------------------------- what players do
local acts: { [string]: (Member, any, any) -> () } = {}

function acts.ready(m)
	m.ready = true
	-- Roblox moves a new character to a spawn place of its own after CharacterAdded
	put(m.player, aisle(table.find(members, m) or 1))
	local r = root(m.player)
	if r then
		r.Anchored = false
	end
	tellOne(m.player, "night", everything())
	profile(m)
	if night.phase == "fork" then
		tellOne(m.player, "fork", forkCard())
	elseif night.phase == "cord" then
		tellOne(m.player, "door", { open = true })
		tellOne(m.player, "cord", { on = true })
	end
	local s = stop
	if s and s.open then
		tellOne(m.player, "door", { open = true })
		tellOne(m.player, "arrived", { id = s.rule.id, at = s.open, seconds = s.rule.seconds, after = after() })
		local p = s.part
		if p and p.state then
			guard("state", function()
				tellOne(m.player, "stop", { what = "state", data = (p.state :: any)() })
			end)
		end
	end
end

function acts.wheel(m, on)
	if on == false then
		if driver == m then
			setDriver(nil)
		end
		return
	end
	if driver or not near(m.player, BusPlan.DRIVER.Position - Vector3.new(0, 2, 0), 9) or ended > 0 then
		return
	end
	if m.item then
		carry(m, nil)
	end
	local s = stop
	if night.phase == "depot" then
		setDriver(m)
		Ride.go(night)
		tellAll("left", { leg = legCard() })
	elseif s and s.open then
		if s.count > 0 or s.done then
			setDriver(m)
			leaveStop(s)
		else
			tellAll("honk", {})
		end
	else
		setDriver(m)
	end
end

function acts.take(m, item)
	local at = if item == "tea" then BusPlan.TEA elseif item == "blanket" then BusPlan.BLANKETS else BusPlan.LAMP
	if
		(item == "tea" or item == "blanket" or item == "lamp") and near(m.player, at.Position - Vector3.new(0, 3, 0), 8)
	then
		if driver ~= m then
			carry(m, if m.item == item then nil else item)
		end
	end
end

function acts.give(m, id)
	local r = if type(id) == "number" then Ride.rider(night, id) else nil
	local item = m.item
	if not r or not item or not near(m.player, BusPlan.seat(r.row, r.side).Position * Vector3.new(1, 0, 1), 7) then
		return
	end
	local news = Ride.give(night, r.id, item)
	if news then
		news.by = m.player.UserId
		news.mood = r.mood
		carry(m, nil)
		tellAll("care", news)
	else
		tellOne(m.player, "no", {})
	end
end

function acts.cord(m)
	if not inBus(m.player) or driver == m and night.phase ~= "road" then
		return
	end
	if Ride.cord(night) then
		local on = night.phase == "cord"
		door(on)
		tellAll("cord", { on = on, who = m.player.UserId })
	else
		tellOne(m.player, "no", {})
	end
end

local function putOff(id: number)
	local news = Ride.off(night, id)
	if news then
		local r: Ride.Rider = news.rider
		if not news.right then
			waiting = { kind = r.kind, seed = r.seed, version = r.version }
		end
		tellAll("off", { id = id, right = news.right, seconds = Ride.WALK_OFF })
	end
end

function acts.off(m, id)
	local r = if type(id) == "number" then Ride.rider(night, id) else nil
	if r and near(m.player, BusPlan.seat(r.row, r.side).Position * Vector3.new(1, 0, 1), 8) then
		putOff(r.id)
	end
end

function acts.roof(m)
	if not m.roof and near(m.player, BusPlan.LADDER.Position, 7) and driver ~= m then
		m.roof = true
		put(m.player, CFrame.new(0, BusPlan.ROOF_Y, 8))
	elseif m.roof then
		m.roof = false
		put(m.player, CFrame.new(0, 0, 19))
	end
end

function acts.stop(m, what, data)
	local s = stop
	local p = s and s.open and s.part
	if p and p.ask and type(what) == "string" then
		guard("ask " .. what, function()
			(p.ask :: any)(m.player, what, data)
		end)
	end
end

function acts.buy(m, id)
	if m == host() and night.phase == "depot" and Profile.buy(m.data, id) then
		keep(m)
		profile(m)
		tellAll("bus", everything().bus)
		tellAll("bought", { id = id })
	else
		tellOne(m.player, "no", {})
	end
end

function acts.again()
	if ended > 0 and os.clock() - ended > 1.5 then
		begin()
	end
end

-- ---------------------------------------------------------------- the tester
local function toLeg(kind: string?)
	setDriver(nil)
	stop = nil
	door(false)
	night.phase = "stop"
	night.stops = math.max(1, night.stops)
	Ride.go(night)
	if kind then
		night.legKind = kind
	end
	for i, m in members do
		if not inBus(m.player) then
			put(m.player, aisle(i))
		end
	end
	tellAll("left", { leg = legCard(), soon = true })
end

local function fill(n: number)
	while Ride.real(night) < n do
		local r = Ride.board(night, Profile.guest(guestRng))
		if not r then
			return
		end
		tellAll("board", riderCard(r))
	end
end

local function wrongOne(): Ride.Rider?
	for _, r in night.riders do
		if r.wrong then
			return r
		end
	end
	return nil
end

function Trip.test(m: Member, what: any, value: any)
	if what == "stop" then
		local id = if type(value) == "table" then value.id else value
		if type(id) ~= "string" or not rules[id] then
			warn("no such stop: " .. tostring(id))
			return
		end
		local old = stop
		if old then
			stop = nil
			tellAll("left", { leg = legCard(), soon = true })
		end
		ended = 0
		setDriver(nil)
		night.phase = "road"
		night.ending = "stop"
		night.setup.stops[night.stops + 1] = { id = id, leg = rules[id].leg }
		night.legKind = rules[id].leg
		tellAll("left", { leg = legCard(), soon = true })
		local v = if type(value) == "table" then value else {}
		if Ride.most(night) < 1 then
			table.clear(night.riders)
		end
		local s = order(id, v.hard, v.most)
		stop = s
		tellAll("soon", stopCard(s))
		night.length = 3
		night.dist = 1
	elseif what == "leave" then
		if stop then
			closeStop(stop)
		end
	elseif what == "leg" then
		ended = 0
		toLeg(if type(value) == "string" then value else nil)
		fill(4)
	elseif what == "fork" then
		night.dist = math.max(night.dist, night.length - 1)
	elseif what == "wrong" then
		if night.phase ~= "road" then
			toLeg(nil)
			fill(3)
		end
		night.due = 1
		night.late = -99
		night.dist = math.max(night.dist, 2)
	elseif what == "row" then
		local r = wrongOne()
		if r then
			r.timer, r.quiet, r.asked = 1e3, 9, 1
			night.blink = 0
			night.stops = math.max(night.stops, 3)
			night.setup.night = math.max(night.setup.night, 2)
		end
	elseif what == "blink" then
		night.stops = math.max(night.stops, 3)
		night.setup.night = math.max(night.setup.night, 2)
		night.blink = 0
	elseif what == "offright" or what == "offwrong" then
		if night.phase == "road" then
			night.dist = math.max(night.dist, 4)
			if Ride.cord(night) then
				door(true)
				tellAll("cord", { on = true, who = m.player.UserId })
			end
		end
		task.delay(1.6, function()
			for _, r in night.riders do
				if r.wrong == (what == "offright") then
					putOff(r.id)
					return
				end
			end
		end)
	elseif what == "home" then
		if night.phase ~= "road" then
			toLeg(nil)
			fill(5)
		end
		night.ending = "depot"
		night.dist = night.length - 1.5
	elseif what == "lose" then
		if night.phase ~= "road" then
			toLeg(nil)
			fill(3)
		end
		local r = wrongOne()
		if not r then
			night.due = 1
			night.late = -99
			night.dist = math.max(night.dist, 2)
			task.delay(0.6, Trip.test, m, "lose")
			return
		end
		r.row, r.steps, r.asked, r.timer = 1, 4, 1, 1e3
		night.blink = 0
		night.stops = math.max(night.stops, 3)
		night.setup.night = math.max(night.setup.night, 2)
		tellAll("seat", { id = r.id, row = 1, side = r.side })
	elseif what == "coins" then
		m.data.coins += if type(value) == "number" then value else 500
		profile(m)
	elseif what == "kinds" then
		for _, k in Profile.KINDS do
			m.data.kinds[k] = { 3, 1, 0 }
		end
		m.data.home += 20
		tellAll("bus", everything().bus)
		profile(m)
	elseif what == "parts" then
		for _, p in Profile.PARTS do
			m.data.parts[p.id] = true
		end
		m.data.paint = "plum"
		tellAll("bus", everything().bus)
		profile(m)
	elseif what == "night" then
		m.data.night = if type(value) == "number" then math.max(1, value) else m.data.night
		begin()
	elseif what == "rejoin" then
		keep(m)
		m.data = Save.load(m.player.UserId)
		begin()
	elseif what == "forget" then
		Save.forget(m.player.UserId)
		m.data = Profile.new()
		begin()
	end
end

-- ---------------------------------------------------------------- every frame
local function carryNews(news: { Ride.News })
	for _, n in news do
		local what: string = n.what
		if what == "sit" then
			local r = Ride.rider(night, n.id)
			if r then
				local c = riderCard(r)
				c.dark = n.dark
				tellAll("sit", c)
			end
		elseif what == "stop" then
			local s = stop
			if s then
				openStop(s)
			end
		elseif what == "home" then
			setDriver(nil)
			door(true)
			tellAll("home", {})
			finish(true)
		elseif what == "lost" then
			tellAll("lost", { id = n.id }) -- first, so that whoever drives still knows it
			setDriver(nil)
			finish(false, night.lostTo)
		elseif what == "fork" then
			tellAll("fork", forkCard())
		elseif what == "way" then
			tellAll("way", { way = n.way, leg = legCard() })
		elseif what == "on" then
			door(false)
			tellAll("cord", { on = false })
		else
			if what == "bump" then
				for _, m in members do
					if m.item == "tea" then
						carry(m, nil, true)
					end
				end
			end
			tellAll(what, n)
		end
	end
end

function Trip.step(dt: number)
	if #members == 0 then
		return
	end
	dt = math.min(dt, 0.2)
	local d = driver
	if d and body.seat.Occupant == nil and d.acts > 30 then
		setDriver(nil) -- jumped out of the seat
		d = nil
	elseif d then
		d.acts += 1
	end
	local s = stop
	if night.phase == "road" and night.ending == "stop" and not s and night.length - night.dist < SOON then
		s = order(night.setup.stops[night.stops + 1].id)
		stop = s
		tellAll("soon", stopCard(s :: Stop))
	end
	if s and s.open then
		stepStop(s, dt)
	end
	carryNews(Ride.step(night, dt, { steer = d and d.steer, seen = seen }))
	local now = os.clock()
	if now - tickAt > 1 / 15 then
		tickAt = now
		if night.phase == "road" or night.phase == "cord" or night.phase == "fork" then
			tick({ night.dist, night.speed, night.x, night.hold, if night.phase == "fork" then night.picking else 0 })
		end
	end
	if now - moodAt > 1 then
		moodAt = now
		local moods = {}
		for _, r in night.riders do
			moods[tostring(r.id)] = r.mood
		end
		if next(moods) then
			tellAll("moods", moods)
		end
		for i, m in members do
			local at = feet(m.player)
			if at and at.Y < -80 then
				put(m.player, if s and s.open then BusPlan.STEP_OUT else aisle(i))
			end
		end
	end
end

local early: { [Player]: boolean } = {} -- ready before their save was read
function Trip.act(player: Player, topic: any, a: any, b: any)
	local m = byPlayer[player]
	if not m and topic == "ready" then
		early[player] = true
	end
	local act = if type(topic) == "string" then acts[topic] else nil
	if m and act and (m.ready or topic == "ready") then
		act(m, a, b)
	end
end

function Trip.testing(player: Player, a: any, b: any)
	local m = byPlayer[player]
	if m then
		Trip.test(m, a, b)
	end
end

local function number(v: any): boolean
	return type(v) == "number" and v == v and math.abs(v) < 1e5
end

-- many times a second: how the wheel is turned and where the camera is
function Trip.feel(player: Player, steer: any, cf: any, w: any, h: any)
	local m = byPlayer[player]
	if not m then
		return
	end
	if number(steer) then
		m.steer = math.clamp(steer, -1, 1)
	end
	local r = root(player)
	if typeof(cf) == "CFrame" and number(cf.X) and number(cf.LookVector.X) and number(w) and number(h) and r then
		local head = r.Position + Vector3.new(0, 1.8, 0)
		-- a camera far from its own head is not believed: then we take the head
		local eye = if (cf.Position - head).Magnitude < 7 then cf else CFrame.new(head) * cf.Rotation
		m.look = { cf = eye:Orthonormalize(), w = math.clamp(w, 0.2, 2.2), h = math.clamp(h, 0.2, 1.2), t = os.clock() }
	end
end

-- ---------------------------------------------------------------- coming and going
function Trip.join(player: Player)
	local data, ok = Save.load(player.UserId)
	if not player:IsDescendantOf(Players) or byPlayer[player] then
		return
	end
	local m: Member = {
		player = player,
		data = data,
		saves = ok,
		ready = false,
		item = nil,
		steer = 0,
		look = nil,
		roof = false,
		acts = 0,
	}
	table.insert(members, m)
	byPlayer[player] = m
	player.CharacterAdded:Connect(function(c)
		local r = c:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if r then
			r.Anchored = not m.ready -- until the bus is built on their screen
			task.wait()
			put(player, aisle(table.find(members, m) or 1))
		end
		local h = c:WaitForChild("Humanoid", 10) :: Humanoid?
		if h then
			h.Died:Connect(function()
				task.wait(1)
				if player:IsDescendantOf(Players) then
					player:LoadCharacterAsync()
				end
			end)
		end
	end)
	player:LoadCharacterAsync()
	if #members == 1 then
		begin()
	else
		night.players = math.clamp(#members, 1, 4)
		tellAll("people", { n = #members })
	end
	if early[player] then
		early[player] = nil
		acts.ready(m)
	end
end

function Trip.leave(player: Player)
	early[player] = nil
	local m = byPlayer[player]
	if not m then
		return
	end
	byPlayer[player] = nil
	table.remove(members, table.find(members, m) :: number)
	keep(m)
	if driver == m then
		driver = nil
		tellAll("wheel", {})
	end
	local s = stop
	if s and s.part and s.part.gone then
		guard("gone", function()
			((s.part :: StopTypes.ServerPart).gone :: any)(player)
		end)
	end
	if #members > 0 then
		night.players = #members
		tellAll("people", { n = #members })
	end
end

function Trip.start(all: (string, any) -> (), one: (Player, string, any) -> (), fast: (any) -> ())
	tellAll, tellOne, tick = all, one, fast
	body = Body.new()
	find()
	night = Ride.new({ seed = 1, night = 1, players = 1, stops = {} })
end

return Trip
