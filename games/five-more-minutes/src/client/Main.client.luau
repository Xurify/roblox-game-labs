--!strict
-- The evening as you see it: clock, way down, dream, way up, clock. The server decides; this draws it without a cut.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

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
local Watch = require(Client.Watch)

local remotes = ReplicatedStorage:WaitForChild("Remotes", 20) :: Instance
local ask = remotes:WaitForChild("Ask", 20) :: RemoteEvent
local say = remotes:WaitForChild("Tell", 20) :: RemoteEvent
local player = Players.LocalPlayer
local me = player.UserId
local rgb = Color3.fromRGB

local function now(): number
	return workspace:GetServerTimeNow()
end
local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- ---------------------------------------------------------------- what is known
type Way = { phase: string, from: number, till: number, start: CFrame?, eye: CFrame }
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
local low = 0
local hugged = 0
local hugSide = 0
local arriving = nil :: { kind: string, sent: boolean }?
local bedDown: { [number]: number } = {} -- a bed that goes under in the dream: since when
local turnedAt = 0
local hinted = 0 -- how often the quiet key was shown
local opened = 0 -- when you first saw the room
local sewn = false -- the dream is ready to fall into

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
		Room.marks(best, next)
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
	Hud.light(1, rgb(10, 8, 26))
	Hud.prepare()
	Room.prepare()
	Room.build(origin)
	AtHome.prepare()
	Things.prepare()
	Bodies.prepare()
	Room.show(true)
	Room.lamp(0)
	Hands.mode("home")
	Watch.phase = "home"
	opened = os.clock()
	Sound.place("room")
	showHome()
	task.delay(1.1, function()
		if Watch.phase == "home" then
			Hud.home(true)
		end
	end)
	task.spawn(function()
		Far.prepare()
		Mood.prepare(Far.lampWay())
		Dreamland.prepare()
		Tuckers.prepare()
		Drift.prepare()
		sewn = true
		Watch.log("sewn", string.format("%.1f", os.clock() - opened))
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
	local text: { string } = {}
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
			table.insert(text, p.name .. "  " .. state)
		end
	end
	for id in folk do
		if not seen[id] then
			folk[id] = nil
		end
	end
	Room.beds(beds)
	Hud.people(table.concat(text, "\n"))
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
		ringing, hidden, low, hugged = false, false, 0, 0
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
		Sound.ring(0)
		Sound.hums({})
		Sound.play(if r.kind then "rise" else "empty")
	elseif d.phase == "home" then
		Hands.mode("home")
		Hud.home(true)
		if not dream then
			Dreamland.hide()
			Far.hide()
			Tuckers.clear()
		end
		Room.floor(0, Place.Beds[slot])
		Room.see(slot, 1)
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
			if r.kind then
				Hud.tile(r.kind)
			end
			Watch.result = nil
		end
	end
end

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

local made = false -- the room is there; until then we keep what the server says
local waiting: { { topic: string, data: any } } = {}
local function listen(topic: string, data: any)
	local fn = hear[topic]
	if fn then
		fn(data)
	end
end
say.OnClientEvent:Connect(function(topic: string, data: any)
	if made then
		listen(topic, data)
	elseif topic == "hello" then
		listen(topic, data)
		made = true
		for _, w in waiting do
			listen(w.topic, w.data)
		end
		waiting = {}
	else
		table.insert(waiting, { topic = topic, data = data })
	end
end)

-- ---------------------------------------------------------------- every frame
local function floorOf(p: Someone): number -- height of what this person's bed stands on
	local w = p.way
	if w.phase ~= "fall" then
		return Place.RoomY
	end
	local k = math.clamp((now() - w.from) / math.max(w.till - w.from, 0.1), 0, 1)
	-- slowly through the floor, a long way down, softly onto the blankets
	local e = math.clamp((k - 0.2) / 0.76, 0, 1)
	e = e * e * e * (e * (e * 6 - 15) + 10)
	local bed = Place.Beds[p.slot]
	local g = Ground.y(bed.X, bed.Z, 0) - 0.4
	return Place.RoomY + (g - Place.RoomY) * e
end

local function bodyOf(p: Someone): CFrame?
	local w = p.way
	local t = now()
	if w.phase == "home" then
		return if p.ready then Place.lying(p.slot, Place.RoomY) + origin else Place.seat(p.slot) + origin
	elseif w.phase == "fall" then
		local k = math.clamp((t - w.from) / math.max(w.till - w.from, 0.1), 0, 1)
		local floor = floorOf(p)
		local lie = Place.lying(p.slot, floor)
		local cf = Place.seat(p.slot):Lerp(lie, smooth(k / 0.1))
		if k <= 0.1 then
			return cf + origin
		end
		local bed = Place.Beds[p.slot]
		return lie:Lerp(Place.landed(p.slot, Ground.y(bed.X, bed.Z, 0)), smooth((k - 0.88) / 0.12)) + origin
	elseif w.phase == "wake" and w.start then
		-- up, lying on your back; you arrive on your own blanket and sit up
		local k = math.clamp((t - w.from) / math.max(w.till - w.from, 0.1), 0, 1)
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
	low += ((if hidden then 1 else 0) - low) * math.min(1, dt * 5)
	Watch.hidden = hidden
	Bodies.crouch(me, math.max(low, if quiet and pace > 1 then 0.3 else 0))
end

local dreamT = 0
local ticked = 0
local lampOn, lampHeard = false, false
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
	local k = math.clamp((t - w.from) / math.max(w.till - w.from, 0.1), 0, 1)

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
	if d then
		Dreamland.step(dreamT, dt, {
			body = function(id: number): CFrame?
				local r = Bodies.root(id)
				return r and r.CFrame
			end,
			tucker = Tuckers.hands,
			under = Bodies.under,
		})
		Tuckers.step(dreamT, dt, origin, workspace)
	elseif w.phase == "wake" then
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
	Bodies.arms(Dreamland.things)

	-- the camera
	local home = Eye.home(Room.origin)
	local cf, fov = home, Eye.HOME
	local at = if root then root.Position else home.Position
	if w.phase == "fall" then
		local bed = Place.Beds[m.slot]
		local down = floorOf(m) - Place.RoomY
		local over = Eye.over(origin, Room.origin + bed + Room.QUILT) + Vector3.new(0, down, 0)
		cf = Eye.fall(w.eye, over, origin + Vector3.new(bed.X, floorOf(m) + 2, bed.Z), k)
		fov = Eye.HOME + (Eye.FOV - Eye.HOME) * smooth(k / 0.5)
	elseif w.phase == "dream" then
		cf = Eye.dream(at + Vector3.new(0, 2.4, 0), dt, function(p: Vector3): number
			return origin.Y + Ground.y(p.X - origin.X, p.Z - origin.Z, Watch.t)
		end, low)
		local held = m.caught
		hugged = if held then math.min(1, hugged + dt / 0.9) else math.max(0, hugged - dt / 0.6)
		local k0 = Tuckers.list[if held then held.tucker else 1]
		if hugged > 0 and k0 then
			if hugSide == 0 then
				local room = { 1e9, 1e9 }
				for i, side in { 1, -1 } do
					local p = (k0.at * CFrame.new(9 * side, 0, -16)).Position
					for _, wall in Dreamland.walls:GetChildren() do
						local far = (wall :: BasePart).Position - p
						room[i] = math.min(room[i], far.Magnitude - (wall :: BasePart).Size.Y / 2)
					end
				end
				hugSide = if room[1] >= room[2] then 1 else -1
			end
			cf = Eye.hug(cf, k0.at, smooth(hugged), hugSide)
		else
			hugSide = 0
		end
		fov = Eye.FOV
	elseif w.phase == "wake" then
		local lift = if w.start then at - w.start.Position else Vector3.zero
		local over = Eye.over(origin, Room.origin + Place.Beds[m.slot] + Room.QUILT)
		cf = Eye.rise(w.eye, lift, over, home, k)
		fov = Eye.FOV + (Eye.HOME - Eye.FOV) * smooth(k)
	end
	local left = if d then d.alarm - dreamT else 0
	local ring = if ringing and w.phase == "dream" then math.clamp((Config.Ring - left) / Config.Ring, 0, 1) else 0
	Eye.set(cf, fov, ring * ring)
	local clear = if w.phase == "dream" then at else nil
	Tuckers.veil(cf.Position, clear, dt, if m.caught then m.caught.tucker else nil)
	Dreamland.veil(cf.Position, clear, dt)

	-- the first look: your eyes open, moonlight, then the lamp
	local shine, veil = ring * ring * 0.14, rgb(255, 240, 212)
	local lamp = 1
	if w.phase == "home" and os.clock() - opened < 4 then
		local s = os.clock() - opened
		shine, veil = 1 - smooth(s / 0.8), rgb(10, 8, 26)
		lamp = if s < 0.95 then 0 elseif s < 1.02 or s > 1.1 then 1 else 0.3
		cf = cf * CFrame.new(1.6 * (1 - smooth(s / 3.2)), 0.7 * (1 - smooth(s / 3.2)), -4.5 * (1 - smooth(s / 3.2)))
		Eye.set(cf, fov, 0)
	end
	Hud.light(shine, veil)
	if lamp == 1 and not lampOn and opened > 0 and w.phase == "home" then
		lampOn = true
		if not lampHeard then -- on the way up it was heard already
			Sound.play("lamp")
		end
		lampHeard = false
	end

	-- the boards of the floor go and come back; the bed is the first thing to come out of the land
	local gone, bedK = 0, 1
	if w.phase == "fall" then
		gone = math.clamp((k - 0.08) / 0.34, 0, 1)
		lamp = 1 - 0.9 * smooth((k - 0.02) / 0.2)
	elseif w.phase == "wake" then
		gone = 1 - math.clamp((k - 0.52) / 0.3, 0, 1)
		bedK = smooth((k - 0.42) / 0.14)
		lamp = 0.1 + 0.9 * smooth((k - 0.6) / 0.08)
		if k > 0.6 and lampOn then
			lampOn, lampHeard = false, true -- once
			Sound.play("lamp")
		end
	elseif w.phase == "dream" then
		lampOn = true
	end
	Room.lamp(lamp)

	local height = smooth((cf.Y - origin.Y - 170) / (Place.RoomY - 180))
	if w.phase == "fall" then
		height *= 1 - 0.6 * smooth(gone * 2)
	elseif w.phase == "wake" then
		height *= 1 - 0.6 * smooth(gone * 1.6)
	end
	local deep = math.max(dreamT, 0) / Config.Layer
	Mood.step(height, math.min(deep, 5.99), if w.phase == "wake" then 1 - smooth(k / 0.5) else ring, dt)
	-- some of the light of your lamp goes with you on the way
	Mood.glow(
		at,
		if w.phase == "fall"
			then smooth((k - 0.2) / 0.2) * (1 - smooth((k - 0.7) / 0.3))
			elseif w.phase == "wake" then smooth(k / 0.2) * (1 - smooth((k - 0.55) / 0.15))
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
	Room.show(upHere)
	if upHere then
		Room.floor(gone, Place.Beds[m.slot])
		Room.see(m.slot, if w.phase == "wake" then bedK else 1)
	end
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
		if k > 0.6 and not awake then
			awake = true
			Hands.mode("home")
		end
		if k > 0.6 and Watch.result then
			Sound.place("room")
			local a = arriving
			if a and not a.sent then
				a.sent = true
				local own = everyones[a.kind] or 0
				everyones[a.kind] = math.max(own, counts()[a.kind] or 1)
				AtHome.set(everyones)
				local from = Dreamland.off(me) or CFrame.new(at + Vector3.new(2.5, 1, 0))
				AtHome.bring(a.kind, from, (w.till - w.from) * 0.42)
				Tuckers.clear()
				Sound.play("home")
			end
		end
	elseif w.phase == "dream" and d then
		Hud.left(left, ringing)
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
