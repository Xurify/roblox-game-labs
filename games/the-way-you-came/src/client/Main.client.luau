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
	gate = "gateup",
	gateshut = "gateshut",
	button = "button",
	treasure = "treasure",
	person = "person",
	trap = "trapget",
	set = "trapset",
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
	Sound.play("out")
	Sound.music("out")
	for _, p in people do
		if p.id == me.UserId then
			p.gifts, p.paint = d.profile.gifts, d.profile.paint
		end
	end
	dress()
	if down then
		-- a friend got them out while you were still looking at how you were caught
		Caught.stop()
		task.wait(0.25)
		Hud.fade(0, 0.2)
	end
	w.front:fill(math.ceil(60 * Profile.glass(d.jar or 0)))
	-- the others have run to the fire already
	local over = d.how ~= "home"
	if not over then
		w:ending(function()
			over = true
		end, true)
	end
	if d.gift then
		task.delay(0.9, function()
			Sound.play("gift")
		end)
	end
	while not over do
		task.wait()
	end
	Hud.fade(1, 0.25, true)
	if Watch.state ~= "out" then
		return
	end
	Result.open(d, plan, {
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
		if name and Watch.state == "in" then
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
	Watch.trip = nil
	Choice.close()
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
-- ---------------------------------------------------------------- one more? (Choice is a placeholder, see NOTES.md)
local outText, outFace, outColour = "", "", "#FFFFFF" -- who just got out
handlers.saved = function(d: any)
	Watch.log("saved", d)
	Watch.profile = d.profile
	outText, outFace, outColour = Words.out(d.name), d.name, d.colour
	if d.night ~= Config.Last then
		Sound.play("out")
		if d.gift then
			Sound.play("gift")
		end
	end
	for _, p in people do
		if p.id == me.UserId then
			p.gifts, p.paint = d.profile.gifts, d.profile.paint
		end
	end
	dress()
end
-- The server puts you on the porch: wait for it, then look through the open door.
local function lookIn()
	local w = world :: World.World
	local t0 = os.clock()
	while os.clock() - t0 < 1 do
		local p = here()
		if p and p.Z < -7 and p.Z > -9 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	local r = Hands.root()
	local at = if r then r.Position else w.origin + v3(plan.start.x, 3, -8)
	Hands.face(at + v3(0, 1.5, 0), v3(at.X, at.Y + 1.2, at.Z + 10))
end
-- whoever resets their character out there gets a new body, and its camera looks anywhere
me.CharacterAdded:Connect(function(c)
	c:WaitForChild("HumanoidRootPart", 10)
	local p = here()
	if world and (Watch.state == "choose" or (Watch.state == "in" and p and p.Z < 0)) then
		task.wait(0.1)
		lookIn()
	end
end)
handlers.wait = function()
	Watch.log("wait")
	if Watch.state == "caught" then
		Caught.stop()
		Hud.fade(0, 0.2)
	end
	Watch.state = "choose"
	Settings.inside(false)
	Hands.free(false)
	Hud.show(false)
	Hud.marker(nil)
	Hud.use(nil)
	Hud.edge(0, 0)
	Sound.near(0)
	Sound.music("out")
	lookIn()
end
handlers.choose = function(d: any)
	Watch.log("choose", d)
	Choice.open(d, outText, outFace, Color3.fromHex(outColour), function(what: string)
		Sound.play("press")
		ask:FireServer("choose", what)
	end)
	outText = ""
end
handlers.trip = function(d: any)
	Watch.log("trip", d)
	Choice.close()
	Watch.trip = d
	who = d.person
	Watch.state = "in"
	Hud.show(true)
	Hud.goal(who.name, Words.find(who.name), Color3.fromHex(who.colour))
	Settings.inside(true)
	Hands.free(true)
end
handlers.vote = function(d: any)
	Watch.log("vote", d)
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
	local lever, on = w.lever, plan.lever
	-- plan.lever stands just in front of the wall, w.lever is in it
	if
		lever
		and on
		and flat(v3(on.x, 0, on.z) - p).Magnitude < Config.UseRange - 0.4
		and HouseSim.between(plan, p.X, p.Z, on.x, on.z, nil) == 0
	then
		at, what = lever, "lever"
	elseif w.holding and w.ghost then
		-- on the trap in your hand: the footprint it goes to is often below the picture
		at, what, held = w.handAt, "trap", true
	end
	Watch.target = what
	Hud.marker(at, what, held)
	Hud.use(what)
end

-- ---------------------------------------------------------------- every frame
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
	Hands.step(dt, walked)
	-- while you look at the doll that has you, it stands still
	if w and (Watch.state ~= "caught" or t > stillTill) then
		w:step(now(), dt)
	end
	if w and Watch.state == "out" and not Result.isOpen() then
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

local CUES: { [string]: string } = { press = "press", tape = "tape", count = "jarone", cross = "click", close = "shut" }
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
