--!strict
-- Client entry point: listens to the server (shared/Contract.luau), lets World draw the night, puts the screens over it,
-- plays what is heard and sends what you press. Decides nothing, except whether a doll you see has reached you.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Fit = require(Shared.Sim.Fit)
local HouseSim = require(Shared.Sim.House)
local NightSim = require(Shared.Sim.Night)
local RoomsSim = require(Shared.Sim.Rooms)
local Profile = require(Shared.Sim.Profile)
local Rules = require(Shared.Sim.Run)
local Here = script.Parent
local Above = require(Here.Above)
local Bust = require(Here.Bust)
local Caught = require(Here.Caught)
local Choice = require(Here.Choice)
local Hands = require(Here.Hands)
local Hud = require(Here.Hud)
local Night = require(Here.Night)
local Pictures = require(Here.Pictures)
local Porch = require(Here.Porch)
local Result = require(Here.Result)
local Settings = require(Here.Settings)
local Sewing = require(Here.Kit.Sewing)
local Sound = require(Here.Sound)
local Tester = require(Here.Tester)
local Title = require(Here.Title)
local Watch = require(Here.Watch)
local Wear = require(Here.Wear)
local Words = require(Here.Words)
local World = require(Here.World)

local me = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes", 30) :: Instance
local ask = remotes:WaitForChild("Ask", 10) :: RemoteEvent
local tell = remotes:WaitForChild("Tell", 10) :: RemoteEvent

local world: World.World? = nil
local plan: any = nil
local who: any = nil -- the person this trip is about: name, colour
local people: { any } = {} -- everybody on this porch: id, name, gifts, paint, playing
local got: { [number]: boolean } = {} -- treasure in your pocket
local found: { [string]: boolean } = {} -- buttons and treasure anybody has taken
local back = false -- the server has put you on the porch again
local stillTill = 0 -- caught: the dolls stand still until then
local fresh: any = nil -- the server's "saved" of whoever just got out, until the question has said so
local v3 = Vector3.new

local function now(): number
	return workspace:GetServerTimeNow()
end
local function flat(v: Vector3): Vector3
	return v3(v.X, 0, v.Z)
end
-- Studs in the house, from its own corner.
local function here(): Vector3?
	local r, w = Hands.root(), world
	return if r and w then r.Position - w.origin else nil
end
local function coat(name: string?): string
	return if not name or name == "wood" then "pine" else name
end
local function playing(): number
	local n = 0
	for _, p in people do
		if p.playing then
			n += 1
		end
	end
	return n
end

-- ---------------------------------------------------------------- sound
local function walls(at: Vector3): number
	local p, w = here(), world
	if not p or not w then
		return 0
	end
	local q = at - w.origin
	return HouseSim.between(plan, p.X, p.Z, q.X, q.Z, nil)
end
local function side(at: Vector3): string
	local rel = workspace.CurrentCamera.CFrame:PointToObjectSpace(at)
	if math.abs(rel.X) > math.abs(rel.Z) then
		return if rel.X > 0 then "right" else "left"
	end
	return if rel.Z > 0 then "behind" else "ahead"
end
local CAPTION: { [string]: string } = {
	knock = "knock",
	doll = "steps",
	gateup = "gate",
	gateshut = "gate",
	snap = "trap",
	crash = "crash",
}
local function from(name: string, at: Vector3?, pitch: number?)
	local r = Hands.root()
	if not at or not r then
		Sound.play(name)
		return
	end
	local far = (at - r.Position).Magnitude
	if name == "doll" and far > 60 then
		return
	end
	local n = walls(at)
	if name == "snap" or name == "break" or name == "crash" then
		-- one doll fewer, wherever it was: that you have to hear, and from where
		Sound.at(name, at, 1, math.min(n, 2), pitch)
	else
		Sound.at(name, at, 1, n, pitch)
	end
	if CAPTION[name] and far < 40 then
		Hud.caption(`[{CAPTION[name]}] {side(at)}`, if name == "doll" then 3 else 1)
	end
end
-- what the world does, and what that sounds like
local HEARD: { [string]: string } = {
	knock = "knock",
	lock = "lock",
	eyes = "tick",
	door = "open",
	shut = "shut",
	step = "doll",
	snap = "snap",
	lever = "lever",
	wardrobe = "wardrobe",
	gate = "gateup",
	gateshut = "gateshut",
	button = "button",
	treasure = "treasure",
	person = "person",
	trap = "trapget",
	set = "trapset",
	strain = "strain",
	mend = "mend",
	roll = "yarn",
}

local function surface(x: number, z: number): string
	local r = if z > 0 then HouseSim.roomAt(plan, x, z) else nil
	local kind = r and RoomsSim.kinds[r.kind]
	if not r or not kind then
		return "boards"
	end
	if kind.floor == "tiles" then
		return "tiles"
	end
	local dx, dz = math.abs(x - (r.x + r.w / 2) * 10), math.abs(z - (r.z + r.d / 2) * 10)
	if kind.floor == "runner" then
		return if (if r.w >= r.d then dz else dx) < 2.5 then "rug" else "boards"
	end
	return if r.kind ~= "storeroom" and dx < r.w * 2.8 and dz < r.d * 2.8 then "rug" else "boards"
end

-- ---------------------------------------------------------------- clothes
local function dress()
	for _, p in people do
		local player = Players:GetPlayerByUserId(p.id)
		local c = player and player.Character
		if c and World.loaded then
			local key = table.concat(p.gifts or {}, ",")
			if c:GetAttribute("Wears") ~= key and c:FindFirstChild("Head") then
				c:SetAttribute("Wears", key)
				Wear.put(c, p.gifts or {}, true)
			end
			local b = c:FindFirstChildOfClass("BodyColors")
			if b then
				Sewing.setShirt(p.id, b.TorsoColor3)
			end
		end
		local w = world
		if w and p.id ~= me.UserId and w.lines[p.id] then
			w.lines[p.id]:dress(coat(p.paint), p.gifts or {})
		end
	end
end

-- ---------------------------------------------------------------- the title
local function leave()
	Settings.inside(false)
	Hands.free(false)
	Caught.stop()
	Choice.close(true)
	Porch.stop()
	Result.close()
	Hud.show(false)
	Hud.marker(nil)
	Hud.use(nil)
	Hud.edge(0, 0)
	if world then
		world:destroy()
		world = nil
	end
	Above.clear()
	Watch.world, Watch.plan, Watch.began = nil, nil, nil
end

local function toTitle(newest: number?)
	Watch.state = "title"
	Hud.fade(1, 0.35, true)
	leave()
	Night.title()
	Title.open(Title.from(Watch.profile, newest), {
		play = function(night)
			Sound.play("press")
			Hud.fade(1, 0.45)
			ask:FireServer("begin", night)
		end,
		paint = function(name)
			Sound.play("click")
			ask:FireServer("paint", name)
		end,
	})
	Hud.fade(0, 1)
	Watch.log("title")
end

-- ---------------------------------------------------------------- the porch
local function loot(at: Vector3?)
	local list = {}
	for _, t in plan.treasures do
		table.insert(list, { what = t.what, got = got[t.id] == true })
	end
	Hud.treasure(list, at)
end

-- the second star: all buttons in night 1, all treasure after that
local function allFound()
	local what = if plan.night == 1 then "button" else "treasure"
	local list = if plan.night == 1 then plan.buttons else plan.treasures
	local n = 0
	for _, t in list do
		if found[what .. t.id] then
			n += 1
		end
	end
	Hud.all(if #list > 0 and n == #list then (if plan.night == 1 then "button" else "ring") else nil)
end

local busts: { [number]: { of: Model, view: ViewportFrame } } = {}
Hud.head = function(id: any?): ViewportFrame?
	local owner = if id then tonumber((tostring(id):gsub(":.*", ""))) else me.UserId
	local player = owner and Players:GetPlayerByUserId(owner)
	local body = player and player.Character
	if not owner or not player or not body or not player:HasAppearanceLoaded() then
		return nil
	end
	local b = busts[owner]
	if not b or b.of ~= body then
		local view = Bust.of(body)
		if not view then
			return nil
		end
		b = { of = body, view = view }
		busts[owner] = b
	end
	return b.view:Clone()
end

local function onPorch(fade: number)
	local w = world
	if not w then
		return
	end
	-- the server moves you: wait for it, then look through the open door
	local t0 = os.clock()
	while os.clock() - t0 < 1 do
		local p = here()
		if p and p.Z < -5 and p.Z > -12 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	local r = Hands.root()
	local at = if r then r.Position else w.origin + v3(plan.start.x, 3, -8)
	Hands.face(at + v3(0, 1.5, 0), v3(at.X, at.Y + 1.2, at.Z + 10))
	got, found = {}, {}
	back = false
	Watch.path = {}
	Watch.state = "in"
	Hud.reset()
	Hud.show(true)
	who = { name = plan.name, colour = plan.colour }
	Hud.goal(who.name, Words.find(who.name), Color3.fromHex(who.colour))
	if not Watch.began then
		Hud.goals(Words.goals(plan.night, plan.name, plan.goal or NightSim.goal(plan.night)))
	end
	Hud.buttons(0)
	loot()
	Settings.inside(true)
	Hands.free(true)
	Hud.fade(0, fade)
	Watch.log("porch")
end

-- ---------------------------------------------------------------- caught, and the way out
local function onCaught(d: any)
	local w = world
	if not w then
		return
	end
	Watch.state = "caught"
	stillTill = os.clock() + (if Settings.solo then 10 else 0.6)
	Watch.log("caught", d)
	Settings.inside(false)
	Hands.free(false)
	Hud.marker(nil)
	Hud.use(nil)
	Hud.edge(0, 0)
	Sound.play("caught", if Settings.values.scary == 1 then 0.6 else 1)
	Sound.near(0)
	Sound.music(nil, 0.3)
	local alone = playing() <= 1
	local line = w.lines[d.owner]
	local doll = line and line.dolls[d.k]
	local model = doll and doll.walker.model
	local head = model and model:FindFirstChild("Head")
	local body = doll and doll.walker.root
	if body then
		-- whichever way it was going: it has turned round to you
		task.spawn(function()
			local a = body.CFrame
			local to = workspace.CurrentCamera.CFrame.Position
			local b = CFrame.lookAt(a.Position, v3(to.X, a.Y, to.Z))
			for i = 1, 6 do
				RunService.RenderStepped:Wait()
				body.CFrame = a:Lerp(b, i / 6)
			end
		end)
	end
	local path = table.clone(Watch.path)
	local t = if Watch.began then w.now - Watch.began else 0
	if #path == 0 then
		path = { { 0, d.x, d.z }, { t, d.x, d.z } }
	end
	Caught.play({
		last = d.last == true,
		plan = plan,
		path = path,
		at = t,
		k = d.k,
		x = d.x,
		z = d.z,
		face = if head and head:IsA("BasePart") then head else nil,
		above = function()
			w:bare() -- nothing in your arms hangs over the little house
		end,
		eyes = function()
			if line then
				line:stare(d.k)
			end
			if head and head:IsA("BasePart") then
				w:dread(head.Position)
			end
		end,
		seconds = if alone then 2 else math.max(2.4, d.back - now() - 0.1),
		canSkip = alone,
	})
	-- dark now
	if alone then
		ask:FireServer("again")
	end
	local t0 = os.clock()
	while not back and Watch.state == "caught" and os.clock() - t0 < 3 do
		RunService.Heartbeat:Wait()
	end
	if Watch.state == "caught" and world == w then
		onPorch(0.12)
	end
end

-- from here on it is about the first one of the night again
local function firstTrip()
	Watch.trips = {
		{ name = plan.name, colour = plan.colour, x = plan.person.x, z = plan.person.z, most = plan.most },
	}
end

local function toNight(what: "next" | "restart")
	Sound.play("press")
	Hud.fade(1, 0.3)
	ask:FireServer(what)
end

local function onOut(d: any)
	local w = world
	if not w then
		return
	end
	local down = Watch.state == "caught"
	local full = math.ceil(60 * Profile.glass(if Watch.profile then Watch.profile.jar else 0))
	Choice.close()
	Watch.state = "out"
	Watch.profile = d.profile
	Watch.result = d
	Watch.log("out", d)
	Settings.inside(false)
	Hands.free(false)
	Hud.show(false)
	Hud.marker(nil)
	Hud.use(nil)
	Hud.edge(0, 0)
	Sound.near(0)
	for _, p in people do
		if p.id == me.UserId then
			p.gifts, p.paint = d.profile.gifts, d.profile.paint
		end
	end
	dress()
	if down then
		-- the picture is dark already, or a friend ended it while you were still looking at how you were caught
		Caught.stop()
		task.wait(0.25)
	end
	local over = false
	local function on()
		over = true
	end
	local now60 = math.ceil(60 * Profile.glass(d.jar or 0))
	if d.how == "home" then
		-- night 5: nobody says anything
		Sound.play("out")
		Sound.music("out")
		w.front:fill(now60)
		if d.gift then
			task.delay(0.9, function()
				Sound.play("gift")
			end)
		end
		w:ending(on, true)
	elseif d.how == "stop" then
		-- what you brought goes into the jar
		if Porch.isOn() and d.buttons > 0 then
			Porch.pour(d.buttons, full, now60, function()
				if d.gift then
					-- once, from the garden: this is what you look like now
					Sound.play("gift")
					Porch.stop()
					w:ending(on, false)
				else
					on()
				end
			end)
		else
			w.front:fill(now60)
			on()
		end
	else
		on()
	end
	while not over do
		task.wait()
	end
	Hud.fade(1, 0.25, true)
	if Watch.state ~= "out" then
		return
	end
	Porch.stop()
	Sound.music("out")
	-- whoever came in late does not know where the first ones sat
	local trips = {}
	for i = 1, math.max(#d.people, Watch.trip and Watch.trip.trip or 1) do
		local p = d.people[i]
		trips[i] = Watch.trips[i]
			or {
				name = if p then p.name else plan.name,
				colour = if p then p.colour else plan.colour,
				x = plan.person.x,
				z = plan.person.z,
				most = plan.most,
			}
	end
	Result.open(d, plan, trips, {
		next = function()
			toNight("next")
		end,
		again = function()
			toNight("restart")
		end,
	})
	Hud.fade(0, 0.35)
	Watch.log("result")
end

-- ---------------------------------------------------------------- what the server says
local handlers: { [string]: (any) -> () } = {}
handlers.hello = function(d: any)
	Watch.profile = d.profile
	people = d.players or people
	Settings.set(d.profile.settings)
	Hands.speed = Settings.values.look
	Hud.captions = Settings.values.captions
	Sound.volume(if Settings.values.sound then 1 else 0)
	if Watch.state == "title" then
		toTitle(nil)
	end
end
handlers.players = function(list: any)
	people = list
	Settings.solo = playing() <= 1
	dress()
end
handlers.night = function(d: any)
	Watch.state = "building"
	Watch.log("night", { night = d.plan.night, how = d.how })
	Hud.fade(1, 0.25, true)
	local t0 = os.clock()
	Title.close()
	leave()
	Title.pack()
	people = d.players or people
	Settings.solo = playing() <= 1
	plan = d.plan
	Watch.plan = plan
	Watch.trip = nil
	firstTrip()
	Watch.result = nil
	local p = Watch.profile
	local saved: { any } = {}
	for i = math.max(1, p.nights - 4), p.nights do
		local name = Words.person(i)
		if name ~= plan.name then
			table.insert(saved, { name = name, colour = NightSim.colour(i), owner = me.UserId })
		end
	end
	local w = World.build(plan, d.origin, {
		me = me.UserId,
		saved = saved,
		jar = math.ceil(60 * Profile.glass(p.jar)),
		coat = coat(p.paint),
		gifts = p.gifts,
		strength = Settings.values.scary,
		reduced = GuiService.ReducedMotionEnabled,
	})
	world = w
	Watch.world = w
	w.on = function(what: string, pos: Vector3?)
		local name = HEARD[what]
		if name and (Watch.state == "in" or (what == "roll" and Watch.state == "choose")) then
			from(name, pos)
		end
	end
	while not Hands.root() and os.clock() - t0 < 10 do
		task.wait()
	end
	ask:FireServer("built")
	dress()
	Watch.log("built", os.clock() - t0)
	onPorch(0.7)
	task.spawn(function()
		-- the little house for the view from above, while nothing else happens
		task.wait(1)
		if world == w then
			Above.prepare(plan)
		end
	end)
end
handlers.go = function(d: any)
	if d.owner == me.UserId then
		Watch.began = d.began
		Watch.path = {}
		Hud.goals(nil)
	else
		dress()
	end
	Watch.log("go", d.owner)
end
handlers.again = function()
	got = {}
	fresh = nil
	Watch.trip = nil
	firstTrip()
	Choice.close(true)
	Porch.stop()
	back = true
	Watch.began = nil
	if Watch.state == "in" then
		-- out without the person, or Start over
		Hud.cut(1)
		onPorch(0.35)
	end
end
handlers.porch = function(d: any)
	if d.who == me.UserId then
		back = true
		Watch.began = nil
		got = {}
	end
end
handlers.caught = function(d: any)
	if d.who == me.UserId then
		task.spawn(onCaught, d)
	end
end
handlers.broken = function(d: any)
	local w = world :: World.World
	local at = w.origin + v3(d.x, 2, d.z)
	from(if d.by == "crash" then "crash" else "break", at)
	local r = Hands.root()
	if r and Watch.state == "in" and ((at - r.Position).Magnitude > 45 or walls(at) > 0) then
		Hud.ripple(at + v3(0, 1, 0))
	end
	Hud.smash(d.owner .. ":" .. d.k, if d.other then d.owner .. ":" .. d.other else nil)
	if (d.who or d.owner) == me.UserId then
		-- the tape comes when the beads burst: first you see the wood fly
		task.delay(0.28, function()
			if world == w and Watch.state == "in" then
				if d.by == "crash" then
					Hud.crash(d.pay)
				else
					Hud.snap(d.pay)
				end
			end
		end)
	end
	Watch.log("broken", d)
end
handlers.close = function(d: any)
	local w = world :: World.World
	local doll = w.lines[d.owner] and w.lines[d.owner].dolls[d.k]
	Hud.close(d.pay, d.row)
	Sound.at("pass", if doll then w.origin + doll.pos + v3(0, 3, 0) else w.origin, 1, 0, 1 + 0.06 * d.row)
	Watch.log("close", d)
end
handlers.pick = function(d: any)
	Watch.log("pick", d.what)
	local w = world :: World.World
	if d.what == "person" then
		Hud.goal(who.name, Words.carry(who.name), Color3.fromHex(who.colour))
		-- the face of whoever comes next is painted now, so that it is there when you are asked
		local after = w:following((if Watch.trip then Watch.trip.trip else 1) + 1)
		if after then
			Sewing.setFace(Instance.new("ImageLabel"), after.name, Color3.fromHex(after.colour))
		end
	elseif d.what == "treasure" and d.by == me.UserId then
		got[d.id] = true
		for _, t in plan.treasures do
			if t.id == d.id then
				loot(w.origin + v3(t.x, 2, t.z))
			end
		end
	end
	if d.id and (d.what == "treasure" or d.what == "button") then
		found[d.what .. d.id] = true
		allFound()
	end
end
handlers.drop = function()
	Hud.goal(who.name, Words.find(who.name), Color3.fromHex(who.colour))
end
-- ---------------------------------------------------------------- one more?
handlers.saved = function(d: any)
	Watch.log("saved", d)
	Watch.profile = d.profile
	fresh = d
	if d.night ~= Config.Last then
		Sound.play("out")
		if d.gift then
			task.delay(0.8, function()
				Sound.play("gift")
			end)
		end
	end
	for _, p in people do
		if p.id == me.UserId then
			p.gifts, p.paint = d.profile.gifts, d.profile.paint
		end
	end
	dress()
end
-- The server puts you on the porch: wait until you are there.
local function arrived()
	local t0 = os.clock()
	while os.clock() - t0 < 1 do
		local p = here()
		if p and p.Z < -7 and p.Z > -9 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end
-- whoever resets their character out there gets a new body, and its camera looks anywhere
me.CharacterAdded:Connect(function(c)
	c:WaitForChild("HumanoidRootPart", 10)
	local p = here()
	local w = world
	if w and Watch.state == "choose" then
		task.wait(0.1)
		Porch.begin(w, false)
		if Choice.isOpen() then
			Porch.listen()
		end
	elseif w and Watch.state == "in" and p and p.Z < 0 then
		task.wait(0.1)
		local r = Hands.root()
		local at = if r then r.Position else w.origin + v3(plan.start.x, 3, -8)
		Hands.face(at + v3(0, 1.5, 0), v3(at.X, at.Y + 1.2, at.Z + 10))
	end
end)
handlers.wait = function()
	Watch.log("wait")
	local w = world :: World.World
	local mine = fresh and fresh.by == me.UserId
	local was = Watch.state
	Watch.state = "choose"
	Settings.inside(false)
	Hands.free(false)
	Hud.show(false)
	Hud.marker(nil)
	Hud.use(nil)
	Hud.edge(0, 0)
	Sound.near(0)
	Sound.music("porch")
	if was == "caught" then
		Caught.stop()
		task.wait(0.15)
	end
	if mine or not fresh then
		Porch.begin(w, mine == true)
	else
		-- a friend was faster: you stand beside them now
		Hud.cut(1)
		arrived()
		local r = Hands.root()
		local at = if r then r.Position else w.origin + v3(plan.start.x, 3, -8)
		Hands.face(at + v3(0, 1.5, 0), at + v3(-3, -1, -10))
		Porch.begin(w, true)
		Hud.fade(0, 0.3)
	end
end
handlers.choose = function(d: any)
	Watch.log("choose", d)
	local w = world :: World.World
	local ids = {}
	for _, p in people do
		if p.playing then
			table.insert(ids, p.id)
		end
	end
	if Choice.isOpen() then
		Choice.change(d.till, ids)
		return
	end
	Porch.door()
	Porch.listen()
	Choice.open({
		d = d,
		text = if fresh then Words.out(fresh.name) else "",
		face = if fresh then fresh.name else "",
		colour = Color3.fromHex(if fresh then fresh.colour else "#FFFFFF"),
		ids = ids,
		act = function(what: string)
			ask:FireServer("choose", what)
		end,
	})
	fresh = nil
	local trip = (if Watch.trip then Watch.trip.trip else 1) + 1
	if d.same then
		w.dimTo = 1
	else
		-- when you have turned round, the ball rolls in
		task.delay(0.4, function()
			if world == w and Choice.isOpen() then
				w:lure(d.next, trip)
			end
		end)
	end
end
handlers.trip = function(d: any)
	Watch.log("trip", d)
	Choice.close()
	Porch.stop()
	Watch.trip = d
	local w = d.person
	Watch.trips[d.trip] = { name = w.name, colour = w.colour, x = w.x, z = w.z, most = d.most }
	who = w
	Watch.state = "in"
	Hud.show(true)
	Hud.goal(who.name, Words.find(who.name), Color3.fromHex(who.colour))
	Settings.inside(true)
	Hands.free(true)
end
handlers.vote = function(d: any)
	Watch.log("vote", d)
	Choice.vote(d.who, d.more == true)
end
handlers.crack = function(d: any)
	Watch.log("crack", d)
end
handlers.heal = function(d: any)
	Watch.log("heal", d)
end
handlers.back = function(d: any)
	if d.id then
		found[tostring(d.what) .. d.id] = nil
		allFound()
	end
end
handlers.buttons = function(d: any)
	local r = Hands.root()
	Hud.buttons(d.have, if d.have > 0 and r then r.Position + r.CFrame.LookVector * 2 else nil)
end
handlers.trap = function(d: any)
	Watch.log(if d.snapped then "snapped" else "trap", d)
end
handlers.lever = function(d: any)
	Watch.log("lever", d.k)
end
handlers.lock = function(d: any)
	Watch.log("lock", d.k)
end
handlers.hide = function(d: any)
	Watch.log(if d.on then "hide" else "unhide", d.k)
end
handlers.gate = function(d: any)
	Watch.log("gate", d.till - now())
end
handlers.pause = function(d: any)
	if not d.porch then
		Sound.pause(d.on) -- on the porch the clock stands, but you still hear the house
	end
	if not d.on and Watch.began then
		Watch.began += d.shift or 0
	end
	Watch.log("pause", d.on)
end
handlers.out = function(d: any)
	task.spawn(onOut, d)
end

-- One after the other: a night has to stand before its first step is drawn.
local queue: { { any } } = {}
local busy = false
tell.OnClientEvent:Connect(function(topic: string, data: any)
	table.insert(queue, { topic, data })
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		local m = table.remove(queue, 1) :: { any }
		local ok, e = pcall(function()
			if world and m[1] ~= "night" then
				world:hear(m[1], m[2])
			end
			local h = handlers[m[1]]
			if h and (world or m[1] == "hello" or m[1] == "players" or m[1] == "night") then
				h(m[2])
			end
		end)
		if not ok then
			warn(`[{Config.Title}] {m[1]}: {e}`)
		end
	end
	busy = false
end)

-- ---------------------------------------------------------------- the one button
Hands.onUse = function()
	if Watch.target and Watch.state == "in" then
		ask:FireServer("use", Watch.target)
		Watch.log("use", Watch.target)
	end
end
Hud.onUse = function()
	Hands.onUse()
end

local function aim(w: World.World, p: Vector3)
	local at: Vector3?, what: string?, held = nil, nil, false
	local function reach(hook: any): boolean
		-- plan.lever stands just in front of the wall, w.lever is in it
		return hook ~= nil
			and flat(v3(hook.x, 0, hook.z) - p).Magnitude < Config.UseRange - 0.4
			and HouseSim.between(plan, p.X, p.Z, hook.x, hook.z, nil) == 0
	end
	if w.hidden then
		at, what, held = v3(0, -0.52, -1), "hide", true
	elseif w.lever and reach(plan.lever) then
		at, what = w.lever, "lever"
	elseif w.lock and reach(plan.lock) then
		at, what = w.lock, "lock"
	else
		local best = Config.HideRange
		for i, c in plan.wardrobes do
			local x, z = Fit.front(c)
			local far = flat(v3(x, 0, z) - p).Magnitude
			local shown = w.wardrobes[i]
			local ahead = workspace.CurrentCamera.CFrame:PointToObjectSpace(shown.knob).Z < 0
			if far < best and ahead and not w:taken(c) and HouseSim.between(plan, p.X, p.Z, x, z, nil) == 0 then
				best = far
				at, what = shown.knob, "hide"
			end
		end
		if not what and w.holding and w.ghost then
			-- on the trap in your hand: the footprint it goes to is often below the picture
			at, what, held = w.handAt, "trap", true
		end
	end
	Watch.target = what
	local icon = if what == "lock" then "lever" elseif what == "hide" then "hand" else what
	Hud.marker(at, icon, held)
	Hud.use(icon)
end

-- What to do right here, in one line. The gate, the front door and the wardrobe say themselves what they wait for.
local function nextStep(w: World.World, p: Vector3): (string?, boolean?)
	local S = Words.step
	local function secs(text: string, n: number): string
		return text:format(math.max(1, math.ceil(n)))
	end
	local hidden = w.hidden
	if hidden then
		local wait = w:again(w.hides, function(e)
			return e.id == hidden
		end)
		if not wait then
			return nil, false
		end
		-- early enough to be gone before your double stands at the door
		return if wait < 5 then S.hideNow else secs(S.hide, wait), wait < 5
	end
	if p.Z <= 0 then
		return nil, false
	end
	local g, l = plan.gate, plan.lever
	if g and l and w.gate then
		local past = (p.X - g.x) * g.nx + (p.Z - g.z) * g.nz
		local far = flat(v3(g.x, 0, g.z) - p).Magnitude
		local open = far < 34
			and HouseSim.between(plan, p.X, p.Z, g.x - g.nx * math.sign(-past), g.z - g.nz * math.sign(-past), nil)
				== 0
		local left = w.gate.till - w.now
		if open and far < 34 and left > 0.3 and (past < 0) ~= w.carrying then
			return secs(S.through, left), true
		end
		if past > 0 and w.carrying and far < 34 then
			local wait = w:again(w.opens)
			return if wait then secs(S.gate, wait) else nil, false
		end
		-- behind it only counts near it: other rooms lie on that side, too
		if (past < 0 or far > 34 or not open) and not w.carrying and not w.carrier then
			local twin = plan.lock ~= nil
			local turned = false
			for _, list in w.pulls do
				turned = turned or #list > 0
			end
			local atFirst = flat(v3(l.x, 0, l.z) - p).Magnitude < 15
				and HouseSim.between(plan, p.X, p.Z, l.x, l.z, nil) == 0
			if atFirst then
				return if not turned then (if twin then S.locks else S.lever) elseif twin then S.locksGo else nil, false
			end
			if far < 22 and open then
				if not turned then
					return if twin then S.locksBack else S.leverBack, false
				end
				local wait = w:again(w.pulls)
				if twin and w.gate.lit[1] - os.clock() > 0.3 then
					return S.locksNow, true
				elseif wait then
					return secs(if twin then S.locksWait else S.leverWait, wait), false
				end
			end
		end
	end
	-- the way out
	if
		w.carrying
		and p.Z < 19
		and math.abs(p.X - plan.start.x) < 16
		and HouseSim.roomAt(plan, p.X, p.Z) == plan.rooms[1]
	then
		if w.open then
			local near = w.nearest
			-- not while your double is on the step
			if near and near.pos.Z < 5 and w.near < 14 then
				return nil, false
			end
			return S.doorNow, true
		elseif w.next < 60 then
			return secs(S.door, w.next), false
		end
	end
	return nil, false
end

-- ---------------------------------------------------------------- every frame
local breathAt, stepAt = 0, 0
local lastPos: Vector3? = nil
local stride, pictureAt, touchedAt, dressAt = 0, 0, 0, 0
local gateWarned, rattled = 0, 0
RunService:BindToRenderStep("Game", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local w = world
	local r = Hands.root()
	local t = os.clock()
	-- one place decides who has the hands and the mouse
	if Watch.state == "in" then
		local want = not Settings.isOpen()
		if want ~= Hands.isFree() then
			Hands.free(want)
		end
		if Watch.testing then
			UserInputService.MouseIconEnabled = true
		elseif
			want
			and UserInputService.MouseEnabled
			and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter
		then
			-- the camera does this too, but not after every screen that had the mouse
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
	end
	local walked = 0
	if r and Hands.isFree() then
		local p = flat(r.Position)
		if lastPos then
			walked = (p - lastPos).Magnitude
			if walked > 6 then
				walked = 0
			end
		end
		lastPos = p
	else
		lastPos = nil
	end
	Hands.peek(if w and w.hidden and Watch.state == "in" then w.wardrobes[w.hidden].eye else nil)
	Hands.step(dt, walked)
	Porch.look(dt)
	-- while you look at the doll that has you, it stands still
	if w and (Watch.state ~= "caught" or t > stillTill) then
		w:step(now(), dt)
	end
	if w and Watch.state == "out" and not Porch.isOn() then
		Hands.body(true) -- seen from the garden
	end
	local p = here()
	if w and p and Watch.state == "in" then
		stride += walked
		if stride > 3.4 then
			stride -= 3.4
			local floor = surface(p.X, p.Z)
			Sound.play(floor)
			if floor == "boards" and math.random() < 0.08 then
				Sound.play("creak", 0.6)
			end
		end
		local began = Watch.began
		if began and p.Z > -1 then
			local s = w.now - began
			local last = Watch.path[#Watch.path]
			if not last or s - last[1] >= 0.1 then
				table.insert(Watch.path, { s, p.X, p.Z })
			end
		end
		aim(w, p)
		if t > stepAt then
			stepAt = t + 0.1
			Hud.step(nextStep(w, p))
		end
		if w.hidden and t > breathAt then
			-- the nearer they are, the faster
			breathAt = t + 1.9 + 1.5 * math.clamp((w.near - 5) / 20, 0, 1)
			Sound.play("breath")
		end
		-- the dolls in the house, and the one that is due
		local ids: { any } = {}
		for owner, l in w.lines do
			for k, d in l.dolls do
				if d.inside then
					table.insert(ids, { id = owner .. ":" .. k, n = k })
					if
						p.Z > 0
						and t - touchedAt > 0.4
						and Rules.reached(p.X - d.pos.X, p.Z - d.pos.Z, d.yaw)
						and HouseSim.between(plan, p.X, p.Z, d.pos.X, d.pos.Z, nil) == 0
					then
						touchedAt = t
						ask:FireServer("touch", owner, k)
					end
				end
			end
		end
		table.sort(ids, function(a: any, b: any)
			return if a.n == b.n then a.id < b.id else a.n < b.n
		end)
		local list = {}
		for i, x in ids do
			list[i] = x.id
		end
		Hud.beads(list, if began then ((w.now - began) % Config.Delay) / Config.Delay else 0)
		-- a doll close by that you cannot see
		local near = w.nearest
		if near and w.near < 16 then
			local cam = workspace.CurrentCamera.CFrame
			local rel = cam:VectorToObjectSpace(w.origin + near.pos - cam.Position)
			local a = math.atan2(rel.X, -rel.Z)
			local open = HouseSim.between(plan, p.X, p.Z, near.pos.X, near.pos.Z, nil) == 0
			Hud.edge(a, if math.abs(a) > 0.75 and open then 1 - w.near / 16 else 0)
		else
			Hud.edge(0, 0)
		end
		-- against the shut front door: it gives a little in its lock
		local body = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		if
			not w.open
			and p.Z > 0
			and p.Z < 2.8
			and math.abs(p.X - plan.start.x) < 2.6
			and t - rattled > 1.2
			and body
			and body.MoveDirection.Z < -0.4
		then
			rattled = t
			w:rattle()
		end
		local g = w.gate
		-- once each time it sinks, not again and again while it waits for somebody who stands in it
		if g and g.till - w.now < 1.2 and g.till > w.now and w.now - gateWarned > 3 then
			gateWarned = w.now
			from("gatedown", g.at)
		end
		if t > pictureAt then
			pictureAt = t + 0.2
			pcall(Pictures.step, w.built, p)
		end
	end
	if t > dressAt then
		dressAt = t + 1
		dress() -- somebody's body may be new
		if Watch.state == "in" then
			Hands.body(false)
		end
	end
	-- what you hear without looking
	local state = Watch.state
	local inside = state == "in" and p ~= nil and p.Z > 0
	if inside then
		Sound.place("house")
	elseif w then
		Sound.place("porch", w.front.fireAt)
	else
		Sound.place("porch")
	end
	if state == "in" and w then
		Sound.music(if w.carrying then "carry" elseif Watch.began then "alone" else "porch")
		Sound.near(1 - math.clamp((w.near - 4) / 22, 0, 1))
	elseif state == "title" or state == "building" then
		Sound.music("porch")
		Sound.near(0)
	end
	Night.step(dt, if w and state == "in" then w.near else 99)
end)

-- ---------------------------------------------------------------- settings, and the start
Settings.changed = function(v)
	Hands.speed = v.look
	Hud.captions = v.captions
	Sound.volume(if v.sound then 1 else 0)
	if world then
		Night.mood(world.built.mood, v.scary, plan.dark)
	end
	ask:FireServer("settings", v)
end
Settings.onPause = function(on)
	ask:FireServer("pause", on)
end
-- Roblox's own menu, or another window: alone, the night waits
GuiService.MenuOpened:Connect(function()
	if Watch.state == "in" and not Settings.isOpen() then
		Hud.onPause()
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	if Watch.state == "in" and Settings.solo and not Settings.isOpen() then
		Hud.onPause()
	end
end)
task.spawn(function()
	-- "Start over" does the same without a dead body. Roblox needs a moment before it listens
	for _ = 1, 20 do
		if pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)
Settings.onRestart = function()
	ask:FireServer("restart")
end
Settings.onLeave = function()
	Watch.state = "title"
	ask:FireServer("title")
end
Tester.open(function(what, value)
	if what == "forget" or what == "rejoin" then
		Watch.state = "title"
	end
	ask:FireServer("test", what, value)
end)

local CUES: { [string]: string } = {
	one = "person",
	press = "press",
	tape = "tape",
	count = "jarone",
	cross = "click",
	close = "shut",
}
local stars = 0
Sewing.sound = function(cue: string)
	if cue == "star" then
		stars = stars % 3 + 1
		Sound.play("star" .. stars)
	elseif CUES[cue] then
		if cue == "tape" then
			stars = 0
		end
		Sound.play(CUES[cue])
	end
end

Hud.cut(1)
Sewing.load()
task.spawn(Night.load)
task.spawn(Pictures.load)
task.spawn(World.load)
print(`[{Config.Title}] client ready {Config.Build}`)
