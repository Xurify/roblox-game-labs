--!strict
--[[ Client entry point: listens to the server, moves the picture, sends what you want to do.
World, things, people and light are in Look/; the interface is in Ui/ and Hud; every way from one
state to the next is in Moments/; the rules are in Shared/Sim. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Shared = ReplicatedStorage:WaitForChild("Shared", 20)
local Config = require(Shared:WaitForChild("Config", 10))
local Fright = require(Shared.Sim.Fright)
local House = require(Shared.Sim.House)
local Folk = require(script.Parent.Look.Folk)
local Hud = require(script.Parent.Hud)
local Input = require(script.Parent.Input)
local Lantern = require(script.Parent.Look.Lantern)
local Moments = require(script.Parent.Moments)
local Season = require(script.Parent.Look.Season)
local Sfx = require(script.Parent.Kit.Sfx)
local Sound = require(script.Parent.Sound)
local Tester = require(script.Parent.Tester)
local Things = require(script.Parent.Look.Things)
local Ui = require(script.Parent.Ui)
local Walk = require(script.Parent.Walk)
local Watch = require(script.Parent.Watch)
local World = require(script.Parent.Look.World)

local remotes = ReplicatedStorage:WaitForChild("Remotes", 20) :: Instance
local ask = remotes:WaitForChild("Ask", 10) :: RemoteEvent
local tell = remotes:WaitForChild("Tell", 10) :: RemoteEvent
local pose = remotes:WaitForChild("Pose", 10) :: UnreliableRemoteEvent
local flow = remotes:WaitForChild("Flow", 10) :: UnreliableRemoteEvent

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable

-- ---------------------------------------------------------------- what this client knows
type Slide = {
	p0: Vector3,
	p1: Vector3,
	a0: number,
	a1: number,
	b0: number,
	b1: number,
	t0: number,
	t1: number,
	speed: number,
}
type Relative = { slide: Slide?, person: Folk.Person, on: boolean, name: string }
type Light = { slide: Slide, lantern: Lantern.Lantern, seen: number }

local world = World.new(1)
Watch.world = world
local state = "title"
local family = 1
local you = 0
local ends = 0
local rounds = 0
local lantern = true
local shaken = 0
local carry: string? = nil
local relatives: { [number]: Relative } = {}
local lights: { [number]: Light } = {}
local flying: { [string]: Slide } = {}
local held: { [string]: boolean } = {}
local quietAt: { [string]: number } = {} -- room -> when my family last moved something there, as far as I know
local clock = 0 -- seconds of this round on this client
local gate = false -- the front is just closing: messages wait until it is shut
local queue: { { any } } = {}
local people = Instance.new("Folder")
people.Name = "People"
people.Parent = workspace
local own = Lantern.new(1, people, true)
local focus: string? = nil -- what the hand can reach
own:on(false)

local function slide(s: Slide?, p: Vector3, a: number, b: number, speed: number): Slide
	local t = os.clock()
	if not s or (s.p1 - p).Magnitude > 14 then
		return { p0 = p, p1 = p, a0 = a, a1 = a, b0 = b, b1 = b, t0 = t, t1 = t + 0.09, speed = speed }
	end
	local w = math.clamp((t - s.t0) / math.max(s.t1 - s.t0, 0.001), 0, 1.2)
	local now = s.p0:Lerp(s.p1, w)
	local turn = (s.a1 - s.a0 + math.pi) % (2 * math.pi) - math.pi
	return {
		p0 = now,
		p1 = p,
		a0 = s.a0 + turn * math.min(w, 1),
		a1 = a,
		b0 = s.b0 + (s.b1 - s.b0) * math.min(w, 1),
		b1 = b,
		t0 = t,
		t1 = t + 0.095,
		speed = speed,
	}
end
local function read(s: Slide): (Vector3, number, number)
	local w = math.clamp((os.clock() - s.t0) / math.max(s.t1 - s.t0, 0.001), 0, 1.15)
	local turn = (s.a1 - s.a0 + math.pi) % (2 * math.pi) - math.pi
	return s.p0:Lerp(s.p1, w), s.a0 + turn * math.min(w, 1), s.b0 + (s.b1 - s.b0) * math.min(w, 1)
end

local function walls(at: Vector3): number
	-- roughly how many rooms away a sound is: every floor and every wall counts
	local d = at - Walk.eye
	return math.min(4, math.floor(math.abs(d.X) / 29 + 0.35) + math.floor(math.abs(d.Y) / 11 + 0.2))
end
local function hear(name: string, at: Vector3, vol: number?, pitch: number?)
	Sound.at(name, at, vol, walls(at), pitch)
end

local function shut(door: string): boolean
	local p = world.props[door]
	return not p or not p.on
end
Walk.shut = shut
Moments.start(world)
Walk.bump = function(door: string)
	if door ~= "front" then
		ask:FireServer("bump", door)
	end
end
Walk.foot = function(cell: string)
	local soft = cell ~= "kitchen" and cell ~= "attic" and not House.cells[cell].stairs
	local k = House.cells[cell]
	local rug = soft and math.abs(Walk.x - (k.x0 + k.x1) / 2) < 6.5 and math.abs(Walk.z - 12) < 4.5
	Sound.play(if rug then "rug" else "foot", 0.9)
end

local function clear()
	for _, r in relatives do
		r.person:destroy()
	end
	for _, l in lights do
		l.lantern:destroy()
	end
	relatives, lights, flying, held = {}, {}, {}, {}
	carry = nil
end

-- ---------------------------------------------------------------- the title, and Again
local function play()
	ask:FireServer("play")
end
local on: { [string]: (any) -> () } = {}
local function flush()
	gate = false
	while #queue > 0 and not gate do
		local q = table.remove(queue, 1) :: { any }
		local f = on[q[1]]
		if f then
			f(q[2])
		end
	end
end
-- the next round is asked for at once; what the server answers waits until the front is shut
local function again()
	gate = true
	play()
	Moments.leave(3 - family, function()
		state = "wait"
		flush()
	end)
end

local function showTitle(profile: any)
	state = "title"
	Watch.state = "title"
	rounds = profile.rounds
	Hud.show(false)
	Input.play(false)
	Moments.title(profile, play)
end
Input.start.Event:Connect(function()
	if Moments.way() then
		Moments.skip()
	else
		Moments.press()
	end
end)
game:GetService("UserInputService").InputBegan:Connect(function(input, taken)
	local t = input.UserInputType
	if
		not taken
		and (t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch or t == Enum.UserInputType.Keyboard)
	then
		Moments.skip()
	end
end)

-- ---------------------------------------------------------------- things that happen
local SOUND: { [string]: { string } } = { -- kind -> sound when it goes on, off
	lamp = { "light", "blow" },
	fire = { "light", "douse" },
	door = { "open", "slam" },
	cupboard = { "doors", "shut" },
	trunk = { "lid", "shut" },
	blanket = { "sheet", "sheet" },
	picture = { "turn", "turn" },
	books = { "books", "lift" },
	flour = { "flour", "flour" },
	bell = { "bell", "bell" },
	jack = { "jack", "shut" },
	rocker = { "rock", "rock" },
	piano = { "piano", "piano" },
	clock = { "clock", "clock" },
	music = { "musicbox", "musicbox" },
}

local function stir(cell: string, loud: boolean)
	quietAt[cell] = clock
	if loud then
		for _, w in House.cells[cell].ways do
			quietAt[w.to] = math.max(quietAt[w.to] or -99, clock - Config.Quiet * 0.6)
		end
	end
end

-- the room of a lantern or a carried thing, house studs
local function cellAt(p: Vector3): string?
	for _, c in House.list do
		if House.inside(c.id, p.X, p.Z, 0.6) and math.abs(p.Y - 3.3 - House.floor(c.id, p.X)) < 2.5 then
			return c.id
		end
	end
	return nil
end

-- something of the others that you hear but do not see: show the direction
local function sign(cell: string, at: Vector3, loud: boolean)
	local steps = House.steps[Walk.cell][cell] or 9
	if state ~= "play" or steps > (if loud then 3 else 1) then
		return
	end
	local d = at - Walk.eye
	local rel = (math.atan2(-d.X, -d.Z) - Walk.yaw + math.pi) % (2 * math.pi) - math.pi
	if steps > 0 or math.abs(rel) > 0.75 then
		Hud.sign(-rel, steps <= 1)
	end
end

on.hello = function(d: any)
	if state == "title" or state == "end" then
		if state == "end" then
			gate = true
			Moments.leave(1, function()
				showTitle(d.profile)
				flush()
			end)
		else
			showTitle(d.profile)
		end
	end
	rounds = d.profile.rounds
end

on.wait = function()
	Moments.waiting()
end

on.round = function(d: any)
	state = "play"
	Watch.state = "play"
	Watch.beats = {}
	family = d.family
	Watch.family = family
	you = d.you
	ends = d.ends
	rounds = d.rounds
	gate = true
	-- the front is shut: now the house can become what it is in this round
	local function apply()
		clear()
		clock = 0
		quietAt = {}
		lantern = true
		shaken = 0
		Season.set(family)
		Season.fright(0)
		Moments.Eyes.dark(false)
		world:reset(d.things, d.moved, family)
		Sound.music("house", 3)
		Sound.place("house", family)
		own:destroy()
		own = Lantern.new(family, people, true)
		for _, p in d.people do
			if p.id ~= you then
				relatives[p.id] =
					{ slide = nil, person = Folk.new(p.name, p.family, people), on = true, name = tostring(p.name) }
			end
		end
		Walk.put(d.start.cell, d.start.x, d.start.z, d.start.yaw)
		Hud.level(d.level)
		Hud.big(nil)
		Hud.score(d.a, d.b)
		Hud.nerve(Config.Nerve, true)
		Hud.lantern(true, true)
		flush()
	end
	Moments.enter(d, apply, function()
		if state == "play" then
			Input.play(true)
			Hud.goal("Scare the other family", "They only see what you move.", if rounds < 2 then 7 else 3)
		end
	end)
	Watch.beat("round", d.family)
end

on.clock = function(d: any)
	ends = d.ends
end

on.thing = function(d: any)
	local prop = world.props[d.thing]
	local t = House.thing[d.thing]
	if not prop then
		return
	end
	if d.pulse then
		prop.pulse()
	else
		prop.set(d.on)
	end
	world:wake(d.thing)
	local at = prop.middle() + Vector3.new(0, 3, 0)
	local names = SOUND[t.kind]
	if names and d.by ~= you then
		hear(if d.pulse or d.on then names[1] else names[2], at)
	end
	if d.family == family then
		stir(t.cell, Config.Moments[t.kind][6])
		if t.kind == "door" then
			for _, o in House.openings do
				if o.door == d.thing then
					stir(o.a, not d.on)
					stir(o.b, not d.on)
				end
			end
		end
	else
		prop.shed(d.family)
		sign(t.cell, at, Config.Moments[t.kind][6])
		Watch.beat("they", d.thing)
	end
end

on.lift = function(d: any)
	held[d.thing] = true
	if d.by == you then
		carry = d.thing
	end
	local at = world.props[d.thing].middle()
	hear("lift", at)
	if d.family ~= family then
		world.props[d.thing].shed(d.family)
		Watch.beat("they lift", d.thing)
	end
end
on.throw = function(d: any)
	held[d.thing] = nil
	if d.by == you then
		carry = nil
		stir(Walk.cell, true)
	end
	local at = world.props[d.thing].middle()
	hear("throw", at)
	if d.family ~= family then
		sign(cellAt(at - World.Origin) or Walk.cell, at, true)
	end
end
on.land = function(d: any)
	local t = House.thing[d.thing]
	hear(
		if t.model == "ball" then "bounce" elseif t.model == "doll" then "soft" else "crash",
		world.props[d.thing].middle()
	)
end
on.rest = function(d: any)
	flying[d.thing] = nil
	held[d.thing] = nil
	if carry == d.thing then
		carry = nil
	end
	local t = House.thing[d.thing]
	world.props[d.thing].place(CFrame.new(World.Origin + Vector3.new(d.x, d.y - t.y, d.z)) * CFrame.Angles(0, d.yaw, 0))
end

local WHY = {
	noisy = "Too soon. Let it be quiet first.",
	far = "Too far away",
	aside = "They hardly looked",
	tired = "Still shaken",
}
local shock = 0
-- several of them may see the same thing: show every strong number, or else only the best weak one
local tally: { [string]: { any } } = {}
local struck: { [string]: number } = {} -- thing -> when it last gave somebody a strong fright
local function count(d: any, at: Vector3)
	local open = tally[d.thing]
	if open then
		table.insert(open, d)
		return
	end
	local list: { any } = { d }
	tally[d.thing] = list
	task.delay(0.08, function()
		tally[d.thing] = nil
		table.sort(list, function(a: any, b: any): boolean
			return a.strength > b.strength
		end)
		local n = 0
		for _, q in list do
			if q.strong then
				Hud.number(tostring(q.strength), Ui.Gold, 92, n)
				n += 1
			end
		end
		if n > 0 then
			struck[d.thing] = os.clock()
			Sound.play("got")
			hear("gasp", at, 0.9, 1.1)
		elseif os.clock() - (struck[d.thing] or -9) > 2 then -- a weak one is counted later: not on top of a strong one
			local q = list[1]
			Hud.number(tostring(q.strength), Ui.Cream, 46, 0)
			Sound.play("weak")
			if WHY[q.why] then
				Hud.note(WHY[q.why])
			end
		end
	end)
end
local function roomLights(): { PointLight }
	local list: { PointLight } = {}
	for id, p in world.props do
		if p.light and House.thing[id].cell == Walk.cell then
			table.insert(list, p.light)
		end
	end
	return list
end
on.fright = function(d: any)
	local prop = world.props[d.thing]
	local at = prop.middle() + Vector3.new(0, 4.4, 0)
	if d.you then
		if d.strong then
			shock = 1
			Moments.fright(roomLights())
			Walk.kick(d.strength, prop.middle() + Vector3.new(0, 2, 0))
			Sound.play("boo", 0.55 + d.strength / 200)
			Sound.play("gasp", 0.8)
			Sound.heart(d.strength)
			Hud.nerve(d.nerve)
			shaken = os.clock() + Config.Shaken
			if d.fell then
				lantern = false
				own:fall((World.Origin.Y + House.floor(Walk.cell, Walk.x)), function() end)
				Sound.play("lantern", 0.8)
				local l = own
				task.delay(1.5, function()
					l:destroy()
				end)
				own = Lantern.new(family, people, true)
				own:on(false)
			end
		elseif d.strength >= 12 then
			shock = math.max(shock, d.strength / 130)
			Walk.kick(d.strength * 0.6)
			Sound.play("uneasy", d.strength / 60)
		end
		Watch.beat(if d.strong then "scared" else "uneasy", d.strength)
	else
		count(d, at)
		Watch.beat(if d.strong then "got" else "weak", d.strength)
	end
end
on.missed = function(d: any)
	Hud.note("Nobody saw it")
	Watch.beat("missed", d.thing)
end
on.score = function(d: any)
	Hud.score(d.a, d.b, d.family)
end
on.relative = function(d: any)
	local r = relatives[d.id]
	if r then
		if d.jump then
			r.person:jump()
			hear("gasp", r.person.pos + Vector3.new(0, 4, 0), 0.8)
		end
	end
end
on.fell = function(d: any)
	if d.light then
		local l = lights[d.light]
		if l then
			-- the one thing you really see of a frightened person
			lights[d.light] = nil
			local floor = l.lantern.cf.Y - 3.3
			hear("lantern", l.lantern.cf.Position)
			l.lantern:fall(floor, function()
				l.lantern:destroy()
			end)
		end
	end
end
local function front(open: boolean)
	hear("run", World.Origin + Vector3.new(43, 4, 0), if open then 1 else 0.6)
end
on.gone = function(d: any)
	front(not d.back)
	if not d.back then
		Watch.beat("one of them ran out")
		Hud.note("One of them ran outside")
	end
end
on.place = function(d: any)
	local from = { cell = Walk.cell, x = Walk.x, z = Walk.z }
	if d.out then
		state = "out"
		Watch.state = "out"
		Watch.beat("out")
		lantern = false
		own:on(false)
		Walk.put("porch", d.x, d.z, math.pi)
		Walk.pitch = 0.2
		Moments.Eyes.dark(false)
		Moments.out(d, from)
		Hud.lantern(false, false)
		Hud.score(Hud.a, Hud.b)
		local till = os.clock() + d.seconds
		task.spawn(function()
			task.wait(2)
			while state == "out" and os.clock() < till do
				local left = math.ceil(till - os.clock())
				Hud.big("Back in " .. left)
				-- your candles burn again one by one
				Hud.nerve(math.clamp(math.floor((d.seconds - left) / d.seconds * 3.6), 0, 2))
				task.wait(0.1)
			end
			Hud.big(nil)
		end)
	elseif state == "out" then
		state = "play"
		Watch.state = "play"
		Hud.big(nil)
		Walk.put(d.cell, d.x, d.z, d.yaw)
		Moments.back(d)
		Moments.Eyes.dark(not lantern)
		Hud.nerve(Config.Nerve)
		Watch.beat("back")
	else
		Moments.Cam.keep()
		Walk.correct(d.cell, d.x, d.z)
		Watch.beat("corrected")
	end
end
on.creak = function(d: any)
	local b = House.boards[d.board]
	local at = World.Origin + Vector3.new(b.x, House.floor(b.cell, b.x), b.z)
	hear("creak", at, if d.family == family then 0.6 else 1)
	if d.family ~= family then
		sign(b.cell, at, false)
		Watch.beat("creak", b.cell)
	end
end
on.ring = function(d: any)
	local prop = world.props.bell
	prop.pulse()
	world:wake("bell")
	hear("bell", prop.middle() + Vector3.new(0, 5, 0))
	if d.family ~= family then
		sign("hall", prop.middle(), true)
		Watch.beat("bell")
	end
end
on.print = function(d: any)
	world:print(d.x, d.z, d.yaw, d.left, d.family)
	if d.family ~= family then
		hear("print", World.Origin + Vector3.new(d.x, 0, d.z))
	end
end
on.breath = function(d: any)
	world:breath(d.window, d.family)
end

on.over = function(d: any)
	state = "end"
	Watch.state = "end"
	Input.play(false)
	clear()
	own:on(false)
	Season.fright(0)
	Moments.Eyes.fright(0)
	shock = 0
	focus = nil
	rounds = d.profile.rounds
	Watch.beat("over", d.winner == family)
	Moments.over(d, again)
end

tell.OnClientEvent:Connect(function(topic: string, data: any)
	if gate then
		table.insert(queue, { topic, data })
		return
	end
	local f = on[topic]
	if f then
		f(data)
	end
end)

flow.OnClientEvent:Connect(function(d: any)
	if gate or (state ~= "play" and state ~= "out") then
		return
	end
	local o = World.Origin
	for _, q in d.own do
		local r = relatives[q[1]]
		if r then
			r.slide = slide(r.slide, o + Vector3.new(q[2], q[3], q[4]), q[5], 0, q[6])
			local want = q[7] == 1
			if r.on ~= want then
				r.on = want
				r.person:light(want)
			end
		end
	end
	local t = os.clock()
	for _, q in d.lights do
		local l = lights[q[1]]
		local p = o + Vector3.new(q[2], q[3], q[4])
		if not l then
			l = { slide = slide(nil, p, q[5], q[6], 0), lantern = Lantern.new(3 - family, people), seen = t }
			lights[q[1]] = l
		else
			l.slide = slide(l.slide, p, q[5], q[6], 0)
		end
		l.seen = t
		Watch.lights[q[1]] = p - o
		Watch.lightYaw[q[1]] = q[5]
	end
	for id, l in lights do
		if l.seen ~= t then
			l.lantern:destroy()
			lights[id] = nil
			Watch.lights[id] = nil
		end
	end
	for _, q in d.things do
		if q[6] ~= 1 then
			flying[q[1]] = slide(flying[q[1]], o + Vector3.new(q[2], q[3], q[4]), q[5], 0, 0)
		end
	end
end)

-- ---------------------------------------------------------------- your hands
-- would it be a strong fright for one of the lights I see, once the ring is full? Then outline and key turn gold.
local function watched(id: string): boolean
	local t = House.thing[id]
	local prop = world.props[id]
	local at = prop.middle() - World.Origin + Vector3.new(0, t.y, 0)
	local m = Config.Moments[t.kind]
	local power = if prop.on then m[5] else m[2]
	for _, l in lights do
		local p = l.lantern.cf.Position - World.Origin
		local eye = p + Vector3.new(0, Config.Eye - 3.3, 0)
		local d = at - eye
		local far = d.Magnitude
		local cell = if far < 40 then cellAt(p) else nil
		if cell and far > 0.1 then
			local deg = math.deg(math.acos(math.clamp(d.Unit:Dot(l.lantern.cf.LookVector), -1, 1)))
			local s = Fright.strength({
				power = power,
				distance = far,
				degrees = deg,
				light = 1,
				lantern = true,
				quiet = 99,
				rest = 99,
				again = 99,
			})
			if s >= Config.Strong then
				if t.kind == "door" then
					for _, o in House.openings do
						if o.door == id and (o.a == cell or o.b == cell) then
							return true
						end
					end
				elseif House.sight(cell, p.X, p.Z, eye.Y, t.cell, at.X, at.Z, at.Y, shut) then
					return true
				end
			end
		end
	end
	return false
end
-- a door leaf right in front of your eyes turns to glass
local doors: { { BasePart } } = {}
local function peek()
	if #doors == 0 then
		for _, d in House.things do
			local prop = world.props[d.id]
			if d.kind == "door" and prop then
				local parts: { BasePart } = {}
				for _, q in prop.model:GetDescendants() do
					if q:IsA("BasePart") then
						table.insert(parts, q)
					end
				end
				table.insert(doors, parts)
			end
		end
	end
	for _, parts in doors do
		local q = parts[1]
		local p = q.CFrame:PointToObjectSpace(Walk.eye)
		local s = q.Size / 2
		local gap = Vector3.new(math.max(math.abs(p.X) - s.X, 0), 0, math.max(math.abs(p.Z) - s.Z, 0)).Magnitude
		local glass = if math.abs(p.Y) < 8 and gap < 1.7 then 0.8 else 0
		if q.LocalTransparencyModifier ~= glass then
			for _, o in parts do
				o.LocalTransparencyModifier = glass
			end
		end
	end
end

-- the thing in the middle of the view; and the last one stays in your hand while you turn round to watch the room
local function reach(id: string): (Vector3?, number)
	local prop = world.props[id]
	local t = House.thing[id]
	if not prop or not prop.model.Parent or held[id] or flying[id] or (t.kind == "flour" and prop.on) then
		return nil, 0
	end
	local up = if t.kind == "carry" or t.kind == "picture" or t.kind == "bell" then 0.6 else math.min(t.y, 4)
	local at = prop.middle() + Vector3.new(0, up, 0)
	local d = at - Walk.eye
	local flat = math.sqrt(d.X * d.X + d.Z * d.Z)
	if flat > Config.Reach - 0.2 or math.abs(d.Y) > 6.5 then
		return nil, 0
	end
	if t.kind ~= "door" and t.kind ~= "carry" then
		local p = at - World.Origin
		local eye = House.floor(Walk.cell, Walk.x) + Config.Eye
		if not House.sight(Walk.cell, Walk.x, Walk.z, eye, t.cell, p.X, p.Z, p.Y, shut) then
			return nil, 0
		end
	end
	return d, flat
end
local function find(): string?
	if state ~= "play" or Moments.busy() then
		return nil
	end
	if carry then
		return carry
	end
	local look = Walk.cf.LookVector
	local best, pick = 0.72, nil :: string?
	for id in world.props do
		local d, flat = reach(id)
		if d then
			local score = d.Unit:Dot(look) - flat * 0.012
			if House.thing[id].kind == "carry" then
				score += 0.02
			end
			if id == focus then
				score += 0.04
			end
			if score > best then
				best, pick = score, id
			end
		end
	end
	if not pick and focus and reach(focus) then
		return focus
	end
	return pick
end

local lastUse = 0
Input.use.Event:Connect(function()
	if state ~= "play" or Moments.busy() or not focus or os.clock() - lastUse < Config.UseEvery then
		return
	end
	lastUse = os.clock()
	local id = focus :: string
	local t = House.thing[id]
	ask:FireServer("use", id)
	Watch.beat("use", id)
	Hud.pressed()
	-- your own sound at once
	local names = SOUND[t.kind]
	if names then
		local prop = world.props[id]
		Sound.at(
			if Things.isPulse(t.kind) or not prop.on then names[1] else names[2],
			prop.middle() + Vector3.new(0, 3, 0)
		)
	end
end)
Input.light.Event:Connect(function()
	if state ~= "play" or os.clock() < shaken then
		return
	end
	lantern = not lantern
	own:on(lantern)
	Moments.Eyes.dark(not lantern)
	Sound.play(if lantern then "light" else "blow", 0.7)
	ask:FireServer("lantern", lantern)
end)

-- ---------------------------------------------------------------- every frame
local sent = 0
local sway = Vector2.zero
local index: { [string]: number } = {}
for i, c in House.list do
	index[c.id] = i
end
local wasLit = true

RunService:BindToRenderStep("House", Enum.RenderPriority.Camera.Value, function(dt)
	world:step(dt)
	if gate or (state ~= "play" and state ~= "out") then
		Moments.step(dt)
		return
	end
	clock += dt
	if not Moments.Cam.isHeld() then
		Walk.step(dt, state == "out", Moments.busy())
	end
	Moments.step(dt)
	Hud.time(ends - workspace:GetServerTimeNow())

	-- the others and my relatives
	for _, r in relatives do
		if r.slide then
			local p, a = read(r.slide)
			local s = r.slide.speed
			r.person:place(p, a, s, dt)
		end
	end
	for _, l in lights do
		local p, a, b = read(l.slide)
		l.lantern:place(CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.Angles(b, 0, 0))
	end
	for id, s in flying do
		local p, a = read(s)
		local t = House.thing[id]
		world.props[id].place(CFrame.new(p - Vector3.new(0, t.y, 0)) * CFrame.Angles(0, a, 0))
		if os.clock() - s.t0 > 0.6 then
			flying[id] = nil
		end
	end
	if carry then
		local t = House.thing[carry]
		local bob = math.sin(os.clock() * 7) * 0.04 * math.clamp(Walk.speed / 8, 0, 1)
		world.props[carry].place(
			Walk.cf * CFrame.new(0, -1.5 - t.y * 0.75 + bob, -3.4) * CFrame.Angles(0.1, math.pi, 0)
		)
	end

	-- my lantern hangs low on the right and follows a little late
	local yawD = Walk.speed * 0.004
	sway = sway:Lerp(
		Vector2.new(math.sin(os.clock() * 7) * yawD, math.abs(math.cos(os.clock() * 7)) * yawD),
		math.min(1, dt * 8)
	)
	if lantern then
		own:place(Walk.cf * CFrame.new(1.3 + sway.X, -1.02 - sway.Y, -2.1) * CFrame.Angles(-0.02, 0.06, 0))
	end
	if wasLit ~= lantern then
		wasLit = lantern
		Season.dark(not lantern)
		Moments.Eyes.dark(not lantern and state == "play")
	end
	Hud.lantern(lantern, os.clock() >= shaken)

	-- what the hand can reach
	local f = find()
	if f ~= focus then
		focus = f
		Watch.focus = f
	end
	peek()
	if f and not carry then
		local now = watched(f)
		Watch.now = now
		Hud.now(now)
	else
		Watch.now = false
		Hud.now(false)
	end
	if f then
		local t = House.thing[f]
		if carry then
			Hud.focus("Throw")
		else
			Hud.focus(Hud.verb(t.kind, world.props[f].on, Config.Moments))
		end
	else
		Hud.focus(nil)
	end
	local cell = if f and not carry then House.thing[f].cell else Walk.cell
	local q = math.clamp((clock - (quietAt[cell] or -99)) / Config.Quiet, 0, 1)
	if f and House.thing[f].kind == "door" then
		q = math.min(q, math.clamp((clock - (quietAt[Walk.cell] or -99)) / Config.Quiet, 0, 1))
	end
	Hud.quiet(q, if f and not carry then world.props[f].model else nil)

	-- fear fades
	shock = math.max(0, shock - dt * 0.42)
	Season.fright(math.max(0, shock - 0.25) * 0.9)
	Moments.Eyes.fright(shock)

	Watch.cell, Watch.x, Watch.z, Watch.yaw, Watch.pitch = Walk.cell, Walk.x, Walk.z, Walk.yaw, Walk.pitch
	Watch.carry, Watch.quiet, Watch.lantern = carry, q, lantern
	Watch.left = ends - workspace:GetServerTimeNow()

	sent += dt
	if sent > 0.05 and state == "play" then
		sent = 0
		if Moments.busy() then
			return -- on the way: the server knows where you will stand
		end
		pose:FireServer(index[Walk.cell], Walk.x, Walk.z, Walk.yaw, Walk.pitch)
	end
end)

if RunService:IsStudio() then
	Tester.start(ask)
end
Players.LocalPlayer:SetAttribute("Ready", true)
Hud.changed = function(name: string, v: number)
	if name == "music" then
		Sfx.setLevel("music", v)
	elseif name == "sound" then
		for _, g in { "step", "world", "big", "ui", "amb" } do
			Sfx.setLevel(g :: any, v)
		end
	elseif name == "look" then
		Input.speed = 0.3 + v * 1.4
	elseif name == "shake" then
		Walk.shake = v
	end
end
task.spawn(Sound.preload, 20)
print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
