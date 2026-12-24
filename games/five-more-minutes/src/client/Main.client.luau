--!strict
-- The evening as you see it: clock, way down, dream, way up, clock. The server decides; this draws it without a cut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

-- your eyes are shut until everything is sewn
local Lids = require(script.Parent:WaitForChild("Moments", 20):WaitForChild("Lids", 20) :: ModuleScript) :: any
Lids.shut()

local Shared = ReplicatedStorage:WaitForChild("Shared", 20)
local Config = require(Shared.Config)
local Place = require(Shared.Place)
local Kinds = require(Shared.Sim.Things)
local Land = require(Shared.Sim.Land)
local Rng = require(Shared.Sim.Rng)

local Client = script.Parent
local Bodies = require(Client.Bodies)
local Eye = require(Client.Eye)
local Hands = require(Client.Hands)
local Hud = require(Client.Hud)
local AtHome = require(Client.Look.AtHome)
local Dreamland = require(Client.Look.Dreamland)
local Drift = require(Client.Look.Drift)
local Far = require(Client.Look.Far)
local Ground = require(Client.Look.Ground)
local Mood = require(Client.Look.Mood)
local Room = require(Client.Look.Room)
local Things = require(Client.Look.Things)
local Tuckers = require(Client.Look.Tuckers)
local Sound = require(Client.Sound)
local Tester = require(Client.Tester)
local Down = require(Client.Moments.Down)
local Evening = require(Client.Moments.Evening)
local Flaps = require(Client.Moments.Flaps)
local Gather = require(Client.Moments.Gather)
local Morning = require(Client.Moments.Morning)
local Turn = require(Client.Moments.Turn)
local Under = require(Client.Moments.Under)
local Patterns = require(Client.Ui.Patterns)
local Title = require(Client.Ui.Title)
local Watch = require(Client.Watch)

local remotes = ReplicatedStorage:WaitForChild("Remotes", 20) :: Instance
local ask = remotes:WaitForChild("Ask", 20) :: RemoteEvent
local say = remotes:WaitForChild("Tell", 20) :: RemoteEvent
local player = Players.LocalPlayer
local me = player.UserId

local function now(): number
	return workspace:GetServerTimeNow()
end
local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- ---------------------------------------------------------------- what is known
type Way = {
	phase: string,
	from: number,
	till: number,
	start: CFrame?,
	eye: CFrame,
	quick: { from: number, till: number, at: number }?, -- a key was pressed: from `at` seconds of the way on it goes faster
}
type Someone = {
	id: number,
	slot: number,
	name: string,
	ready: boolean,
	way: Way,
	caught: { tucker: number, till: number }?,
}
local folk: { [number]: Someone } = {}
local origin = Vector3.zero
local slot = 1
local alarm: number = Config.AlarmMin
local dream: { began: number, alarm: number, land: Land.Land }? = nil
local ringing = false
local hidden = false
local low, lowSpeed = 0, 0
local hugged = 0
local hugSide = 0
local hugBy = 1
local leaps, heldWas, wasAt = 0, false, Vector3.zero
local arriving = nil :: { kind: string, sent: boolean }?
local bedDown: { [number]: number } = {} -- a bed that goes under in the dream: since when
local turnedAt = 0
local hinted = 0 -- how often the quiet key was shown
local sewn = false -- the dream is ready to fall into

-- how many seconds of the way somebody has behind them
local function gone(w: Way): number
	local t, q = now(), w.quick
	if q then
		local x = math.clamp((t - q.from) / math.max(q.till - q.from, 0.05), 0, 1)
		local rest = w.till - w.from - q.at
		-- it leaves at the speed it has, gets faster and arrives softly
		local v = math.min((q.till - q.from) / math.max(rest, 0.05), 1)
		return q.at + rest * (v * x * (1 - x) ^ 2 + x * x * (3 - 2 * x))
	end
	return t - w.from
end

local function mine(): Someone?
	return folk[me]
end
local function eyeNow(): CFrame
	return workspace.CurrentCamera.CFrame
end

local function counts(): { [string]: number }
	return if Watch.profile then Watch.profile.things else {}
end

local everyones: { [string]: number } = {}
local function showHome()
	-- a sleepover: the room shows what all of you have; what you still carry is not there yet
	local a, r = arriving, Watch.result
	local list = everyones
	if a and not a.sent and r then
		list = table.clone(everyones)
		local n = (list[a.kind] or 0) - r.count
		list[a.kind] = if n > 0 then n else nil
	end
	AtHome.set(list)
	local p = Watch.profile
	if p then
		local best = p.best
		local next = if best > 0 and best < Config.AlarmMax then best + Config.AlarmStep else 0
		Hud.alarm(alarm, best, next)
		Hud.row(counts(), Config.layers(alarm), p.guest)
		Room.guest(p.guest, slot)
	end
	Room.hand(alarm)
end

local function sleepButton()
	local m = mine()
	if not m or m.way.phase ~= "home" then
		Hud.sleep("", false)
	else
		Hud.sleep(if m.ready then "Wait" else "Sleep", true)
	end
end

-- ---------------------------------------------------------------- the clock in your hand
local function setAlarm(s: number)
	if s ~= alarm and not dream then
		alarm = s
		Watch.alarm = s
		turnedAt = os.clock()
		Sound.play("notch")
		Hud.result(nil)
		showHome()
		ask:FireServer("turn", s)
	end
end
Hands.on.turn = function(steps: number)
	setAlarm(math.clamp(alarm + steps * Config.AlarmStep, Config.AlarmMin, Config.AlarmMax))
end
Hands.on.drag = function(x, y, began): boolean
	local face: CFrame = Room.clock.face
	local ray = workspace.CurrentCamera:ScreenPointToRay(x, y)
	local a = face:PointToObjectSpace(ray.Origin)
	local d = face:VectorToObjectSpace(ray.Direction)
	if math.abs(d.Z) < 1e-3 then
		return false
	end
	local p = a + d * (-a.Z / d.Z)
	local r = math.sqrt(p.X * p.X + p.Y * p.Y)
	if began and (r > Room.clock.radius * 1.5 or r < 0.1) then
		return false
	end
	local turn = math.atan2(p.X, p.Y) % (2 * math.pi)
	local s = turn / (2 * math.pi) * 210
	if s > 195 then -- between the end and the beginning: whichever the hand was at
		s = if alarm > 100 then Config.AlarmMax else Config.AlarmMin
	elseif not began and math.abs(s - alarm) > 100 then
		return true
	end
	setAlarm(Config.alarm(s) or alarm)
	return true
end
local awake = false -- the last part of the way up: the keys of the bedroom work already
local again = false -- E was pressed on the way up, or before the server knew you: asleep as soon as it can be
Hands.on.sleep = function()
	local m = mine()
	if not m or m.way.phase == "wake" or not sewn then
		again = true
	end
	if m and m.way.phase == "home" then
		Hud.press()
	end
	if m and m.way.phase == "home" and sewn then
		if turnedAt > 0 then
			ask:FireServer("turn", alarm)
		end
		ask:FireServer("sleep")
	end
end
Hands.on.use = function(click: boolean)
	local want = Watch.offer
	-- a click takes, but never lets go by mistake
	if Watch.phase == "dream" and want and not (click and want == "put") then
		ask:FireServer("use", want)
	end
end
Hud.buttons.sleep.Activated:Connect(function()
	Hands.on.sleep()
end)
Hands.bind("use", Hud.buttons.use)
Hands.bind("sneak", Hud.buttons.sneak)

-- ---------------------------------------------------------------- what the server says
local hear: { [string]: (any) -> () } = {}

local function setWay(id: number, phase: string, from: number, till: number)
	local p = folk[id]
	if p then
		local root = Bodies.root(id)
		p.way = { phase = phase, from = from, till = till, start = root and root.CFrame, eye = eyeNow() }
		p.caught = nil
	end
end

hear.hello = function(d)
	origin, slot, alarm = d.origin, d.slot, d.alarm
	Watch.origin, Watch.profile, Watch.alarm = origin, d.profile, alarm
	-- everything is sewn while your eyes are still shut
	Room.prepare()
	Room.build(origin)
	AtHome.prepare()
	Things.prepare()
	Bodies.prepare()
	Room.show(true)
	Room.garland.Parent = nil -- the name of the game is sewn on the blanket now
	Patterns.build(Room.folder)
	Evening.build(origin, Place.Beds[d.slot :: number], Place.RoomY)
	Flaps.build()
	Down.build()
	Title.on.play = function()
		Evening.begin()
		Watch.phase = "home"
		Hud.home(true)
		Hands.mode("home")
	end
	Watch.phase = "title"
	showHome()
	Sound.place("room")
	task.delay(0.15, Lids.open)
	task.delay(1.1, function()
		if Watch.phase == "title" then
			Title.show(true)
		end
	end)
	-- the dream is sewn while you look at the title and turn the clock
	local since = os.clock()
	task.spawn(function()
		Far.prepare()
		Mood.prepare(Far.lampWay())
		Dreamland.prepare()
		Tuckers.prepare()
		Drift.prepare()
		Turn.build()
		sewn = true
		Watch.log("sewn", string.format("%.1f", os.clock() - since))
		if again and Watch.phase == "home" then
			again = false
			Hands.on.sleep()
		end
	end)
	task.spawn(function() -- there is nothing to reset, and it would only cost you the night
		for _ = 1, 8 do
			if pcall(StarterGui.SetCore, StarterGui, "ResetButtonCallback", false) then
				break
			end
			task.wait(1)
		end
	end)
	if d.tester then
		Tester.open(function(what, value)
			ask:FireServer("test", what, value)
		end)
	end
end

hear.people = function(d)
	local seen: { [number]: boolean } = {}
	local beds: { [number]: boolean } = {}
	local text: { { name: string, state: string } } = {}
	everyones = {}
	for _, p in d.list do
		seen[p.id] = true
		beds[p.slot] = true
		local old = folk[p.id]
		if old then
			old.slot, old.ready, old.name = p.slot, p.ready, p.name
		else
			folk[p.id] = {
				id = p.id,
				slot = p.slot,
				name = p.name,
				ready = p.ready,
				way = { phase = p.phase, from = 0, till = 0, start = nil, eye = CFrame.identity },
				caught = nil,
			}
		end
		for id, n in p.things do
			everyones[id] = math.max(everyones[id] or 0, n)
		end
		if p.id ~= me then
			local state = if p.phase == "dream" or p.phase == "fall"
				then "asleep"
				elseif p.ready then "ready"
				else "awake"
			table.insert(text, { name = p.name, state = state })
		end
	end
	for id in folk do
		if not seen[id] then
			folk[id] = nil
		end
	end
	Room.beds(beds)
	Hud.people(text)
	if d.alarm ~= alarm and os.clock() - turnedAt > 0.6 then
		alarm = d.alarm
		Watch.alarm = alarm
		Sound.play("notch")
	end
	showHome()
	sleepButton()
	local m = mine()
	if again and m and m.way.phase == "home" then
		again = false
		Hands.on.sleep()
	end
end

hear.phase = function(d)
	setWay(d.id, d.phase, d.from, d.till)
	local m = folk[d.id]
	if d.phase == "dream" and m then
		bedDown[m.slot] = os.clock()
	end
	if d.id ~= me then
		return
	end
	Watch.phase = d.phase
	Watch.log(d.phase, d.result)
	if d.phase == "fall" then
		ringing, hidden, low, lowSpeed, hugged = false, false, 0, 0, 0
		if Evening.titled then -- a friend went to sleep while you were still on the title
			Title.show(false)
			Evening.titled = false
		end
		Hud.home(false)
		Hud.result(nil)
		Hands.mode("none")
		Sound.play("lie")
		Sound.hums({})
		Sound.play("fall")
		Sound.place("dream")
	elseif d.phase == "dream" then
		Eye.reset(0)
		Hands.mode("dream")
		Hud.dream(true)
		Sound.play("land")
	elseif d.phase == "wake" then
		local r = d.result
		Watch.result, Watch.profile = r, d.profile
		Watch.caught, Watch.offer, Watch.hold = false, nil, nil
		arriving = if r.kind then { kind = r.kind, sent = false } else nil
		Hands.mode("none")
		Hud.dream(false)
		Flaps.fold(0, 0)
		local figures: { Model } = {}
		for _, one in Tuckers.list do
			for _, piece in one.tail do -- the tail of her cap goes along
				table.insert(figures, piece)
			end
			for _, v in one :: any do
				if typeof(v) == "Instance" and (v :: Instance):IsA("Model") then
					table.insert(figures, v :: Model)
				end
			end
		end
		local holding: Model? = nil
		for _, x in Dreamland.things do
			if table.find(x.by, me) then
				holding = x.model
			end
		end
		local root = Bodies.root(me)
		Morning.begin({
			eye = m and m.way.eye or eyeNow(),
			body = if root then root.CFrame else CFrame.new(origin),
			kind = r.kind,
			origin = origin,
			slot = slot,
			t = Watch.t,
			away = figures,
			thing = holding,
		})
		Sound.ring(0)
		Sound.hums({})
		Sound.play(if r.kind then "rise" else "empty")
	elseif d.phase == "home" then
		Hands.mode("home")
		Hud.home(true)
		Morning.over()
		if not dream then
			Dreamland.hide()
			Far.hide()
			Tuckers.clear()
		end
		showHome()
		sleepButton()
		if again then
			again = false
			Hands.on.sleep()
		end
		awake = false
		local r = Watch.result
		if r then
			local second = ""
			if r.guest == "came" then
				second = "One of them came too"
			elseif r.guest == "left" then
				second = "It moved out"
			elseif r.record then
				second = "Best " .. Config.clock(r.best)
			elseif r.count > 1 then
				second = "Two of them"
			elseif not r.kind and r.left and r.left > 0 then
				second = Config.clock(r.left) .. " too early"
			end
			Hud.result(if r.kind then Kinds.by[r.kind].name else "Empty hands", second)
			Watch.result = nil
		end
	end
end

hear.skip = function(d)
	local p = folk[d.id]
	if p and not p.way.quick then
		p.way.quick = { from = now(), till = d.till, at = gone(p.way) }
	end
end
-- any key, but not the ones you were walking with
local WALK =
	{ W = true, A = true, S = true, D = true, Up = true, Down = true, Left = true, Right = true, F2 = true, P = true }
UserInputService.InputBegan:Connect(function(i)
	local m = mine()
	local w = m and m.way
	if not w or w.quick or Hud.pause.open or (w.phase ~= "fall" and w.phase ~= "wake") then
		return
	end
	local kind = i.UserInputType
	local key = kind == Enum.UserInputType.Keyboard and not WALK[i.KeyCode.Name]
		or kind == Enum.UserInputType.MouseButton1
		or kind == Enum.UserInputType.Touch
		or kind == Enum.UserInputType.Gamepad1 and i.KeyCode ~= Enum.KeyCode.ButtonL2
	if key and gone(w) > (if w.phase == "fall" then 0.7 else 1.2) then
		ask:FireServer("skip")
	end
end)

hear.dream = function(d)
	local old = dream
	if old and old.land.seed == d.seed then
		old.began = d.began -- the tester moved the time
		return
	end
	while not sewn do
		task.wait()
	end
	local land = Land.new(d.seed, Rng)
	dream = { began = d.began, alarm = d.alarm, land = land }
	ringing = false
	Tuckers.clear()
	Dreamland.show(land, origin)
	Far.show(origin, workspace)
end
hear.layer = function(d)
	Dreamland.layer(d)
	Watch.layer = d.layer
	if d.layer > 1 and Watch.phase == "dream" then
		local root = Bodies.root(me)
		Turn.open(origin, if root then root.Position else origin, eyeNow().LookVector, Watch.t)
		Sound.play("layer")
		hidden = false
	end
end
hear.thing = function(d)
	Dreamland.thing(d)
	local held = table.find(d.by, me) ~= nil
	local at = origin + Vector3.new(d.x, Ground.y(d.x, d.z, Watch.t) + 2, d.z)
	if held then
		if Watch.hold ~= d.id then
			Sound.play("take", at)
			Watch.log("take", d.id)
			if d.id == "sheep" or d.id == "train" then
				Sound.play(d.id, at)
			end
		end
		Watch.hold = d.id
	else
		Sound.play(if #d.by > 0 then "take" else "put", at)
	end
	local any = false
	for _, t in Dreamland.things do
		any = any or table.find(t.by, me) ~= nil
	end
	if not any and Watch.hold then
		Watch.hold = nil
		Watch.log("put")
	end
end
hear.early = function(d)
	Dreamland.thing(d)
	Sound.play("early")
	Watch.log("early", d.id)
end
hear.gone = function(d)
	Dreamland.gone(d.iid)
end
hear.tuckers = function(d)
	Tuckers.push(d)
end
hear.heard = function(d)
	if d.id == me then
		Sound.play("heard")
		Watch.log("heard", d.tucker)
		if hinted < 3 then
			hinted += 1
			Hud.hint(if Hands.pad() then "LT" else "Shift", "Quiet", 4)
		end
	end
end
hear.hide = function(d)
	if d.id == me then
		hidden = true
		-- you peep out at whoever is coming
		local root = Bodies.root(me)
		local close: Vector3?, far = nil, 95
		for _, o in Tuckers.list do
			if root then
				local to = Vector3.new(origin.X + o.x - root.Position.X, 0, origin.Z + o.z - root.Position.Z)
				if to.Magnitude < far then
					close, far = to, to.Magnitude
				end
			end
		end
		if close then
			Eye.glance(math.atan2(-close.X, -close.Z), 0.05)
		end
		Sound.play("hide")
		Watch.log("hide", d.fold)
	end
	Bodies.under[d.id] = d.fold
end
hear.flat = function(d)
	Dreamland.flat(d.fold)
	Sound.play("flat")
	for id, i in Bodies.under do
		if i == d.fold then
			Bodies.under[id] = nil
			if id == me then
				hidden = false
			end
		end
	end
end
hear.ring = function()
	ringing = true
	Watch.log("ring")
end
hear.caught = function(d)
	local p = folk[d.id]
	if p then
		p.caught = { tucker = d.tucker, till = d.till }
	end
	Bodies.under[d.id] = nil
	if d.id == me then
		Watch.caught, hidden = true, false
		Watch.log("caught")
		Sound.play("caught")
	end
end
hear.free = function(d)
	local p = folk[d.id]
	if p then
		p.caught = nil
	end
	if d.id == me then
		Watch.caught = false
		Bodies.loose(me)
	end
	Sound.play("free")
	Watch.log("free", d.id)
end
hear.back = function(d)
	local root = Bodies.root(me)
	if root and not root.Anchored then
		root.CFrame = CFrame.new(origin + Vector3.new(d.x, Ground.y(d.x, d.z, Watch.t) + 3, d.z)) * root.CFrame.Rotation
	end
	Watch.log("back")
end
hear.profile = function(d)
	Watch.profile = d
	showHome()
end

-- sewing the room takes a while; whatever is said meanwhile (a friend falls asleep) waits, or the title would come up in the dream
local greeted = false
local early: { { topic: string, data: any } } = {}
say.OnClientEvent:Connect(function(topic: string, data: any)
	local fn = hear[topic]
	if topic == "hello" then
		fn(data)
		greeted = true
		for _, e in early do
			hear[e.topic](e.data)
		end
		table.clear(early)
	elseif fn and (greeted or topic == "people") then -- the sewing itself needs to know who is there
		fn(data)
	elseif fn then
		table.insert(early, { topic = topic, data = data })
	end
end)

Morning.on.land = function()
	Gather.done()
	if not dream then -- somebody else may still walk in it
		Dreamland.hide()
		Tuckers.clear()
	end
end
Morning.on.bring = function(kind: string)
	local own = everyones[kind] or 0
	everyones[kind] = math.max(own, counts()[kind] or 1)
	local a = arriving
	if a then
		a.sent = true
	end
	AtHome.set(everyones)
end
Morning.on.live = function(kind: string)
	Sound.play("home")
	if kind == "sheep" or kind == "train" then
		Sound.play(kind)
	end
end

-- ---------------------------------------------------------------- every frame
local function floorOf(p: Someone): number -- height of what this person's bed stands on
	local w = p.way
	if w.phase ~= "fall" then
		return Place.RoomY
	end
	local e = Evening.floor(gone(w), math.max(w.till - w.from, 0.1))
	local bed = Place.Beds[p.slot]
	local g = Ground.y(bed.X, bed.Z, 0) - 0.4
	return Place.RoomY + (g - Place.RoomY) * e
end

local function bodyOf(p: Someone): CFrame?
	local w = p.way
	if w.phase == "home" then
		return if p.ready then Place.lying(p.slot, Place.RoomY) + origin else Place.seat(p.slot) + origin
	elseif w.phase == "fall" then
		local k = math.clamp(gone(w) / math.max(w.till - w.from, 0.1), 0, 1)
		local floor = floorOf(p)
		local lie = Place.lying(p.slot, floor)
		local cf = Place.seat(p.slot):Lerp(lie, smooth(k / 0.1))
		if k <= 0.1 then
			return cf + origin
		end
		local bed = Place.Beds[p.slot]
		return lie:Lerp(Place.landed(p.slot, Ground.y(bed.X, bed.Z, 0)), smooth((k - 0.88) / 0.12)) + origin
	elseif w.phase == "wake" and p.id == me then
		return Morning.body(Evening.since(gone(w), w.till - w.from, Morning.held)) or p.way.start
	elseif w.phase == "wake" and w.start then
		local k = math.clamp(gone(w) / math.max(w.till - w.from, 0.1), 0, 1)
		-- up, lying on your back; you arrive on your own blanket and sit up
		local lie = Place.lying(p.slot, Place.RoomY) + origin + Vector3.new(0, 0.35, 0)
		local s = w.start :: CFrame
		local up = math.clamp(k / 0.56, 0, 1)
		local y = s.Y + (lie.Y - s.Y) * (up * up * (3 - 2 * up))
		local side = smooth((k - 0.06) / 0.44)
		local x, z = s.X + (lie.X - s.X) * side, s.Z + (lie.Z - s.Z) * side
		local cf = CFrame.new(x, y, z) * s.Rotation:Lerp(lie.Rotation, smooth(k / 0.4))
		return cf:Lerp(Place.seat(p.slot) + origin, smooth((k - 0.74) / 0.2))
	elseif w.phase == "dream" and p.caught then
		return Tuckers.arms(p.caught.tucker)
	end
	return nil
end

local function offer()
	local root = Bodies.root(me)
	Watch.offer, Watch.offerThing = nil, nil
	if not root or Watch.caught then
		Hud.offer(nil)
		Hud.useText(nil)
		return
	end
	local at = root.Position
	local best = Config.Reach
	for _, p in folk do
		local r = p.caught and Bodies.root(p.id)
		if r and (r.Position - at).Magnitude < best + 3 then
			Watch.offer = "pull"
			Hud.offer(r, "Pull", 4)
			Hud.useText("Pull")
			return
		end
	end
	local found: Dreamland.Lying? = nil
	for _, t in Dreamland.things do
		local open = not t.gone
			and not t.tucker
			and (#t.by == 0 or #t.by == 1 and t.by[1] ~= me and Kinds.by[t.id].weight == "great")
		if open then
			local spot = (t.model.PrimaryPart :: BasePart).Position
			local d = Vector3.new(spot.X - at.X, 0, spot.Z - at.Z).Magnitude
			if d < best then
				best, found = d, t
			end
		end
	end
	if found then
		Watch.offer, Watch.offerThing = "take", found
		Hud.offer(found.model.PrimaryPart, Kinds.by[found.id].name, 4)
		Hud.useText("Take")
	else
		-- one of them has heard somebody: the nearest fold says what it is good for
		local fold: BasePart? = nil
		local how = "Hide"
		if not hidden then
			local close = 38
			for _, f in Dreamland.folds do
				local far = Vector3.new(origin.X + f.x - at.X, 0, origin.Z + f.z - at.Z).Magnitude
				if f.part and not f.flat and far < close then
					close, fold = far, f.part
				end
			end
			local danger = false
			for _, o in Tuckers.list do
				danger = danger
					or o.mode == 1 and Vector3.new(origin.X + o.x - at.X, 0, origin.Z + o.z - at.Z).Magnitude < 60
			end
			if not danger then
				fold = nil
			elseif close < Config.FoldReach then
				how = "Keep still"
			end
		end
		Hud.offer(fold, how, 5, true)
		if Watch.hold then
			Watch.offer = "put"
		end
		Hud.useText(if Watch.hold then "Drop" else "Take")
	end
end

local walked = 0
local pace = 0
local function dreamStep(dt: number, t: number, root: BasePart?)
	offer()
	local hum = Bodies.humanoid(me)
	local fastest = Config.Walk
	local shared = false
	for _, x in Dreamland.things do
		if table.find(x.by, me) then
			local w = Kinds.by[x.id].weight
			shared = #x.by > 1
			fastest = if w == "great" and shared then Config.Speed.pair else (Config.Speed :: any)[w]
		end
	end
	local quiet = Hands.sneaking()
	if hum then
		hum.WalkSpeed = if Watch.caught then 0 else fastest * (if quiet then Config.Sneak else 1)
		hum.JumpHeight = if Watch.caught then 0 else 5
	end
	if root and not Watch.caught then
		local over = Dreamland.folds[Bodies.under[me] or 0]
		local flat = if over then over.used / Config.FoldLasts else 0
		Ground.feet(root, t, low * (1.6 + 1.4 * math.min(flat, 1))) -- under a fold you lie in the cloth, not only on it
		local g = origin.Y + Ground.y(root.Position.X - origin.X, root.Position.Z - origin.Z, t)
		if root.Position.Y < g - 6 then
			root.CFrame = CFrame.new(root.Position.X, g + 3.2, root.Position.Z) * root.CFrame.Rotation
			root.AssemblyLinearVelocity = Vector3.zero
		end
		local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		pace = v.Magnitude
		walked += pace * dt
		if walked > 5.2 then
			walked = 0
			Sound.step(root.Position - Vector3.new(0, 3, 0), quiet)
		end
		if hidden and pace > 2.5 then
			hidden = false
			Bodies.under[me] = nil
		end
		-- creeps in all the way by itself
		local fold = if hidden then Dreamland.folds[Bodies.under[me] or 0] else nil
		if fold and hum and hum.MoveDirection.Magnitude < 0.1 then
			local to = Vector3.new(origin.X + fold.x - root.Position.X, 0, origin.Z + fold.z - root.Position.Z)
			if to.Magnitude > 0.4 then
				root.CFrame += to.Unit * math.min(to.Magnitude, dt * 6)
			end
		end
	end
	-- a soft spring: the camera hangs on this, and it should not start with a jerk
	for _ = 1, 4 do
		local h = math.min(dt, 0.1) / 4
		lowSpeed += (90 * ((if hidden then 1 else 0) - low) - 19 * lowSpeed) * h
		low = math.clamp(low + lowSpeed * h, 0, 1)
	end
	if not hidden and low < 0.003 then
		low, lowSpeed = 0, 0
	end
	Watch.hidden = hidden
	Bodies.crouch(me, math.max(low, if quiet and pace > 1 then 0.3 else 0))
end

local dreamT = 0
local drained = 0 -- how grey the alarm had made everything when you woke
local ticked = 0
RunService:BindToRenderStep("Evening", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local m = mine()
	if not m or not Room.origin or Watch.phase == "none" then
		return
	end
	local t = now()
	local d = dream
	dreamT = if d then t - d.began else dreamT + dt
	Watch.t = math.max(dreamT, 0)
	local w = m.way
	local k = math.clamp(gone(w) / math.max(w.till - w.from, 0.1), 0, 1)

	-- beds and bodies on their way
	for id, p in folk do
		if p.way.phase == "fall" then
			Room.bed(p.slot, floorOf(p))
			bedDown[p.slot] = nil
		elseif bedDown[p.slot] then
			local since = os.clock() - bedDown[p.slot]
			local bed = Place.Beds[p.slot]
			if since > 2.2 or p.way.phase ~= "dream" then
				bedDown[p.slot] = nil
				Room.bed(p.slot)
			else
				Room.bed(p.slot, Ground.y(bed.X, bed.Z, Watch.t) - 0.4 - smooth(since / 2.2) * 7)
			end
		end
		local cf = bodyOf(p)
		if cf then
			Bodies.set(id, cf, dt)
		end
		Bodies.pose(id, p.way.phase, p.ready)
		Bodies.cap(id, p.slot)
	end
	Hands.step(dt)
	local root = Bodies.root(me)
	local swell = 0
	-- while the land goes through your hands, Moments/Morning moves all of it
	if d and not Gather.on then
		swell = Turn.step(Watch.t)
		Dreamland.step(dreamT, dt, {
			body = function(id: number): CFrame?
				local r = Bodies.root(id)
				return r and r.CFrame
			end,
			tucker = Tuckers.hands,
			under = Bodies.under,
		})
		Tuckers.step(dreamT, dt, origin, workspace)
	elseif w.phase == "wake" and not Gather.on then
		Dreamland.step(dreamT, dt, {
			body = function(id: number): CFrame?
				local r = Bodies.root(id)
				return r and r.CFrame
			end,
			tucker = Tuckers.hands,
			up = smooth(k / 0.4),
		})
	end
	if w.phase == "dream" then
		dreamStep(dt, Watch.t, root)
	end
	Bodies.arms(Morning.arms or Dreamland.things)

	-- the camera
	local home, fov = Evening.home(dt, Room.origin)
	local cf = home
	local at = if root then root.Position else home.Position
	if w.phase == "fall" then
		local bed = Place.Beds[m.slot]
		local spot = Place.landed(m.slot, Ground.y(bed.X, bed.Z, 0)).Position + origin + Vector3.new(0, 2.4, 0)
		cf, fov = Evening.fall(
			w.eye,
			gone(w),
			math.max(w.till - w.from, 0.1),
			origin + Vector3.new(bed.X, floorOf(m) + 3, bed.Z),
			spot
		)
	elseif w.phase == "dream" then
		-- you get up from the bed: the camera waits where your head will be, and does not nod with you
		local stand = origin.Y + Ground.y(at.X - origin.X, at.Z - origin.Z, Watch.t) + 3 - 3 * low
		local head = Vector3.new(at.X, if m.caught then at.Y else math.max(at.Y, stand), at.Z)
		if (at - wasAt).Magnitude > 4 + 30 * dt then
			leaps += 1
			Eye.snap()
		end
		cf = Eye.dream(head + Vector3.new(0, 2.4, 0), dt, function(p: Vector3): number
			return origin.Y + Ground.y(p.X - origin.X, p.Z - origin.Z, Watch.t)
		end, low)
		local held = m.caught
		if held then
			hugBy = held.tucker
		end
		if (held ~= nil) ~= heldWas then
			leaps += 1
		end
		heldWas = held ~= nil
		hugged = if held then math.min(1, hugged + dt / 1.1) else math.max(0, hugged - dt / 0.9)
		local k0 = Tuckers.list[hugBy]
		if hugged > 0 and k0 then
			-- as if she already bent over you: the camera must not nod when she does
			local bent = CFrame.new(k0.at.Position) * CFrame.Angles(0, k0.yaw + math.pi, 0) * CFrame.Angles(-0.35, 0, 0)
			local into = hugged * hugged * hugged * (hugged * (hugged * 6 - 15) + 10)
			if hugSide == 0 then
				local room = { 1e9, 1e9 }
				for i, side in { 1, -1 } do
					local p = (bent * CFrame.new(9 * side, 0, -16)).Position
					for _, wall in Dreamland.walls:GetChildren() do
						local far = (wall :: BasePart).Position - p
						room[i] = math.min(room[i], far.Magnitude - (wall :: BasePart).Size.Y / 2)
					end
				end
				hugSide = if room[1] >= room[2] then 1 else -1
			end
			cf = Eye.hug(cf, bent, into, hugSide)
			-- over the hills, not through them
			local g = origin.Y + Ground.y(cf.X - origin.X, cf.Z - origin.Z, Watch.t) + 3
			if cf.Y < g then
				local up = cf.Position + Vector3.new(0, g - cf.Y, 0)
				cf = CFrame.new(up)
					* cf.Rotation:Lerp(CFrame.lookAt(up, (bent * CFrame.new(0, 7.5, -3)).Position).Rotation, into)
			end
		else
			hugSide = 0
		end
		fov = Eye.FOV
	elseif w.phase == "wake" then
		cf, fov = Morning.step(Evening.since(gone(w), w.till - w.from, Morning.held), dt, Room.origin)
	end
	if w.phase == "home" then
		Evening.rest(if m.ready then 1 else 0, dt)
	elseif w.phase == "dream" then
		Evening.height = nil
		fov += 9 * swell
		-- her blanket comes corner by corner; under a fold you look out through a slit
		local tucked = m.caught
		local rest = if tucked then tucked.till - t else 99
		for i = 1, 4 do
			local want = 0
			if tucked then
				want = if rest < 0.42
					then 1.35
					elseif rest < 2.4 - i * 0.42 then 1
					else 0.5 * math.clamp(1 - rest / 10, 0, 1)
			end
			if want == 1 and Flaps.want(i) < 1 then
				Sound.play("label")
			end
			Flaps.tuck(i, want)
		end
		local near = 99
		for _, o in Tuckers.list do
			near = math.min(near, (origin + Vector3.new(o.x, 0, o.z) - at * Vector3.new(1, 0, 1)).Magnitude)
		end
		Flaps.fold(if tucked then 0 else low, math.clamp((26 - near) / 14, 0, 1))
	end
	local holding: Model? = nil
	if low > 0.02 then
		for _, x in Dreamland.things do
			if table.find(x.by, me) then
				holding = x.model
			end
		end
	end
	local lid = Dreamland.folds[Bodies.under[me] or 0]
	Under.step(if w.phase == "dream" then low else 0, lid and lid.part, holding)
	wasAt = at
	cf = Evening.join(w.phase, leaps, cf, dt)
	Flaps.room(Evening.height or 0)
	Flaps.step(dt, cf, fov)
	local left = if d then d.alarm - dreamT else 0
	local ring = if ringing and w.phase == "dream" then math.clamp((Config.Ring - left) / Config.Ring, 0, 1) else 0
	if w.phase == "dream" then
		drained = ring
	end
	Eye.set(cf, fov, if Hud.pause.values.shake then ring * ring + 0.35 * swell else 0)
	local clear = if w.phase == "dream" then at else nil
	Tuckers.veil(cf.Position, clear, dt, if m.caught then m.caught.tucker else nil)
	Dreamland.veil(cf.Position, clear, dt)

	local height = Evening.height or smooth((cf.Y - origin.Y - 170) / (Place.RoomY - 180))
	local deep = math.max(dreamT, 0) / Config.Layer
	Mood.step(height, math.min(deep, 5.99), if w.phase == "wake" then drained * (1 - smooth(k / 0.6)) else ring, dt)
	-- some of the light of your lamp goes with you on the way
	Mood.glow(
		at,
		if w.phase == "fall"
			then smooth((k - 0.06) / 0.12) * (1 - smooth((k - 0.7) / 0.3))
			elseif w.phase == "wake" then smooth(k / 0.15) * (1 - smooth((k - 0.3) / 0.15))
			else 0
	)
	Drift.step(
		cf.Position,
		if w.phase == "fall"
			then smooth((k - 0.24) / 0.14) * (1 - smooth((k - 0.86) / 0.14))
			elseif w.phase == "wake" then smooth(k / 0.08) * (1 - smooth((k - 0.4) / 0.16))
			elseif ring > 0 then ring
			else 0,
		t
	)
	local upHere = cf.Y - origin.Y > 150
	if w.phase == "home" or w.phase == "dream" then -- on the way Moments/Evening decides
		Room.show(upHere)
	end
	-- seen from the bedroom there is no second one, forty times as big, outside the window
	Far.seen(not Room.folder.Parent)
	Room.cover(m.slot, w.phase == "dream" or not Room.folder.Parent) -- at home the real cloth lies on your bed
	Far.step(math.max(dreamT, 0), dt, {
		deep = math.min(deep, 6),
		left = if d then d.alarm - dreamT else 0,
		ring = if w.phase == "wake" then 1 - smooth(k / 0.3) else ring,
		at = at,
		lamp = if w.phase == "fall" then smooth((k - 0.1) / 0.3) else 1,
	})
	if upHere then
		AtHome.step(t, dt)
		Room.step(t)
		Hud.step(t, dt)
	end

	if w.phase == "home" then
		if t - ticked > 1 then
			ticked = t
			Sound.play("tick")
			local p = Watch.profile
			if p and p.guest then -- the one under your bed hums, quietly
				Sound.hums({ { at = origin + Place.Beds[slot] + Vector3.new(0, Place.RoomY + 0.5, 0), near = -0.4 } })
			end
		end
	elseif w.phase == "wake" then
		Sound.hums({})
		Sound.ring(0)
		if k > 0.6 and not awake then
			awake = true
			Hands.mode("home")
		end
	elseif w.phase == "dream" and d then
		Hud.left(left, d.alarm, if ringing then math.max(ring, 0.05) else 0)
		Sound.ring(if ringing then 0.35 + 0.65 * ring else 0)
		-- a voice for each of them, and a shadow at the edge for each that comes from where you do not look
		local hums, arcs = {}, {}
		local cam = workspace.CurrentCamera
		for _, o in Tuckers.list do
			local head = origin + Vector3.new(o.x, Ground.y(o.x, o.z, Watch.t) + 11, o.z)
			local far = (head - at).Magnitude
			table.insert(hums, { at = head, near = math.clamp(1 - far / 60, 0, 1) })
			if far < 60 then
				local rel = cam.CFrame:PointToObjectSpace(head)
				local _, seen = cam:WorldToViewportPoint(head)
				if not seen then
					local side = Vector2.new(rel.X, -rel.Y * 0.4 + math.max(0, rel.Z) * 0.8)
					local l = math.max(math.abs(side.X), math.abs(side.Y), 0.01)
					table.insert(arcs, { x = side.X / l, y = side.Y / l, k = math.clamp(1 - (far - 8) / 52, 0, 1) })
				end
			end
		end
		Sound.hums(hums)
		Hud.near(arcs)
	end
	if w.phase ~= "dream" then
		Hud.near({})
	end
	-- a used fold sinks
	for _, i in Bodies.under do
		local f = Dreamland.folds[i]
		if f then
			f.used += dt
		end
	end
end)

-- the dream is over for everybody a moment after the last one is awake
RunService.Heartbeat:Connect(function()
	if dream then
		local anybody = false
		for _, p in folk do
			anybody = anybody or p.way.phase == "dream" or p.way.phase == "fall"
		end
		if not anybody and now() > dream.began then
			dream = nil
		end
	end
end)

task.spawn(Sound.preload, 20)
print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
