--!strict
-- Client entry point: listens to the server, builds what it says, plays what is heard, sends what you press.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local HouseSim = require(Shared.Sim.House)
local RoomsSim = require(Shared.Sim.Rooms)
local Signs = require(Shared.Sim.Signs)
local Here = script.Parent
local Watch = require(Here.Watch)
local Hud = require(Here.Hud)
local Hands = require(Here.Hands)
local Sound = require(Here.Sound)
local Build = require(Here.House.Build)
local Make = require(Here.House.Make)
local Furniture = require(Here.House.Furniture)
local Behind = require(Here.Behind)
local Doll = require(Here.Doll)
local Landing = require(Here.Landing)
local Title = require(Here.Title)
local Night = require(Here.Night)
local Pictures = require(Here.Pictures)
local Settings = require(Here.Settings)
local Tester = require(Here.Tester)

local me = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes", 30) :: Instance
local ask = remotes:WaitForChild("Ask", 10) :: RemoteEvent
local tell = remotes:WaitForChild("Tell", 10) :: RemoteEvent
local look = remotes:WaitForChild("Look", 10) :: UnreliableRemoteEvent

local world = Instance.new("Folder")
world.Name = "House"
world.Parent = workspace

local built: Build.Built? = nil
local landing: Landing.Landing? = nil
local others: { [number]: any } = {}
local strength = 2
local lastSign = 0
local now = function(): number
	return workspace:GetServerTimeNow()
end

local function clearBehind()
	for id, b in others do
		b:destroy()
		others[id] = nil
	end
	Watch.behind = others
end

-- Studs in the house, from the corner of the floor you are on.
local function here(): Vector3?
	local r = Hands.root()
	local b = built
	if r and b then
		return r.Position - b.origin
	end
	return nil
end

local function shut(id: number): boolean
	local b = built
	local d = b and b.doors[id]
	return not (d and d.open)
end

local function wallsTo(x: number, z: number): number
	local p = here()
	local b = built
	if not p or not b then
		return 0
	end
	return HouseSim.between(b.house, p.X, p.Z, x, z, shut)
end

-- "a door, two rooms behind you"
local function whereabouts(at: Vector3, walls: number): string
	local cam = workspace.CurrentCamera.CFrame
	local rel = cam:PointToObjectSpace(at)
	local side = if math.abs(rel.X) > math.abs(rel.Z) * 1.2
		then (if rel.X > 0 then "to your right" else "to your left")
		else (if rel.Z > 0 then "behind you" else "ahead")
	local n = math.max(1, math.floor(walls / 1.5 + 0.5))
	if walls == 0 then
		return side
	end
	return (
		if n == 1 then "one room " elseif n == 2 then "two rooms " elseif n == 3 then "three rooms " else "far off, "
	) .. side
end

local function surface(house: any, x: number, z: number): string
	local r = HouseSim.roomAt(house, x, z)
	if not r then
		return "boards"
	end
	local f = RoomsSim.kinds[r.kind].floor
	if f == "tiles" then
		return "tiles"
	end
	local dx, dz = math.abs(x - (r.x + r.w / 2) * 10), math.abs(z - (r.z + r.d / 2) * 10)
	if r.kind == "hall" then
		return if (if r.w >= r.d then dz else dx) < 2.5 then "carpet" else "boards"
	end
	return if f == "boards" and r.kind ~= "storeroom" and dx < r.w * 2.8 and dz < r.d * 2.8 then "carpet" else "boards"
end

-- ---------------------------------------------------------------- building
local function buildFloor(pack: any, slice: number)
	Make.slice = slice
	local t0 = os.clock()
	local b = Build.new(pack, world)
	b.strength = if strength == 1 then 1.2 else 1
	table.insert(Watch.loads, os.clock() - t0)
	Make.slice = 0.004
	return b
end

local function toKey(floor: number)
	Hud.goal(
		"Find the key",
		if floor == 1
			then "It is in the lit room across the courtyard."
			else "Floor " .. floor .. ". A clock ticks beside it."
	)
end

local function enter(b: Build.Built, floor: number)
	built = b
	Watch.built = b
	Watch.floor = floor
	Furniture.slice = 0.004 -- somebody is walking now
	Watch.hasKey = false
	Watch.began = 0
	lastSign = now()
	Night.mood(b.mood, strength)
	Pictures.enter(b)
end

local function camera(at: Vector3, to: Vector3)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local hum = Hands.humanoid()
	if hum then
		cam.CameraSubject = hum
	end
	cam.CFrame = CFrame.lookAt(at, to)
end

local function begin()
	Sound.play("latch", 0.8)
	Hud.fade(1, 0.8, true)
	ask:FireServer("begin")
end

local function toTitle(climbed: number, lit: boolean?)
	Settings.inside(false)
	Hands.free(false)
	Hud.walking(false)
	Hud.quiet()
	Hud.fade(1, 0.5, true)
	clearBehind()
	if built then
		built:destroy()
		built = nil
	end
	if landing then
		landing:destroy()
		landing = nil
	end
	Watch.built, Watch.landing = nil, nil
	Watch.state = "title"
	Furniture.slice = 0.012
	Night.title()
	Title.open(climbed, begin, lit == true)
	Hud.fade(0, 1.6)
end

-- ---------------------------------------------------------------- the end of a floor
local skip = false
UserInputService.InputBegan:Connect(function(i, taken)
	if
		not taken
		and (
			i.UserInputType == Enum.UserInputType.Keyboard
			or i.UserInputType == Enum.UserInputType.Touch
			or i.UserInputType == Enum.UserInputType.Gamepad1
		)
	then
		skip = true
	end
end)

local function replay(l: Landing.Landing, result: any)
	local doll = l.doll
	if not doll or not result or #result.routes == 0 then
		return
	end
	Watch.state = "replay"
	Hands.free(false)
	Hud.walking(false)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local from, fov = cam.CFrame, cam.FieldOfView
	local centre = l.table.Position
	local eye = centre + Vector3.new(0, 10.5, -8.2)
	skip = false
	local t0 = os.clock()
	local function ease(x: number): number
		return x * x * (3 - 2 * x)
	end
	local aim = centre
	Night.table(true, 13)
	doll:replay(result, 7.6, function(k, you, it)
		local t = os.clock() - t0
		local inn = ease(math.clamp(t / 1.3, 0, 1))
		local close = ease(math.clamp((k - 0.62) / 0.38, 0, 1))
		-- end on the two of them, if they are close enough to share a picture
		local gap = if it then (it - you).Magnitude else 99
		local spot = if it and gap < 6 then you:Lerp(it, 0.5) else you
		local back = 1 + math.clamp((if gap < 6 then gap else 1.5) - 1.5, 0, 4) * 0.28
		aim = aim:Lerp(centre:Lerp(spot, 0.25 + close * 0.7), 0.2)
		local pos = eye:Lerp(spot + Vector3.new(0, 3.3, -2.9) * back, close)
		local goal = CFrame.lookAt(pos, aim)
		cam.CFrame = from:Lerp(goal, inn)
		cam.FieldOfView = fov + (48 - fov) * inn
		Night.table(true, (cam.CFrame.Position - spot).Magnitude)
		return skip and t > 2.5
	end)
	Sound.play("closest")
	Watch.state = "line"
	Hud.line(result.line, 6, 0.84)
	if result.caught then
		-- your peg falls over, quietly
		local peg = doll.pegs.you
		local at = peg.model:GetPivot()
		for i = 1, 12 do
			peg.model:PivotTo(at * CFrame.Angles(0, 0, -math.pi / 2 * (i / 12) ^ 2) * CFrame.new(0, 0, 0))
			task.wait()
		end
	end
	skip = false
	local wait = os.clock()
	while os.clock() - wait < 4.2 and not (skip and os.clock() - wait > 0.8) do
		task.wait()
	end
	Night.table(false)
	local back = cam.CFrame
	local f2 = cam.FieldOfView
	local root = Hands.root()
	if root then
		local eyes = root.Position + Vector3.new(0, 1.5, 0)
		-- look at the stairs that go up
		local goal = CFrame.lookAt(eyes, l.origin + Vector3.new(9, 6, 35))
		for i = 1, 30 do
			local k = ease(i / 30)
			cam.CFrame = back:Lerp(goal, k)
			cam.FieldOfView = f2 + (66 - f2) * k
			RunService.RenderStepped:Wait()
		end
		camera(goal.Position, goal.Position + goal.LookVector)
	end
	Hud.walking(true)
	Hands.free(true)
end

local function onLanding(pack: any)
	Watch.state = "landing"
	local result = pack.result
	local old = built
	local l: Landing.Landing
	if pack.how == "caught" then
		clearBehind()
		if landing then
			landing:destroy()
		end
		local name = if old then old.house.mood else "moss"
		Make.slice = 0.02
		l = Landing.new(pack.stair, name, nil, if old then old.house.papers[1] else "damask", world)
		if old then
			l:model(old.house)
		end
		Make.slice = 0.004
	else
		l = landing :: any
		if not l then
			local h = (old :: Build.Built).house
			l = Landing.new(pack.stair, h.mood, nil, h.papers[1], world)
			l:model(h)
		end
	end
	landing = l
	Watch.landing = l
	if pack.how ~= "caught" and old then
		-- the old floor is about to disappear: stand still, and stand on this side of the door
		Hands.free(false)
		local c, r = me.Character, Hands.root()
		if c and r then
			local p = r.Position - (pack.stair :: Vector3)
			local x, z = math.clamp(p.X, 2, 28), math.clamp(p.Z, 2, 38)
			if x ~= p.X or z ~= p.Z then
				c:PivotTo(c:GetPivot() + Vector3.new(x - p.X, 0, z - p.Z))
			end
		end
		-- the door falls shut behind you
		for id, d in old.house.doors do
			if d.lock == "stairs" then
				old:setDoor(id, false)
			end
		end
		Sound.play("shut", 0.8)
		Sound.play("unlock", 0.4)
		task.wait(0.55)
		l:seal()
	end
	clearBehind()
	built = nil
	Watch.built = nil
	if old then
		old:destroy()
	end
	if pack.how == "caught" then
		ask:FireServer("built") -- the ground is there again
		task.wait(0.3)
		Night.mood(l.mood, strength)
		local root = Hands.root()
		if root then
			camera(root.Position + Vector3.new(0, 1.5, 0), l.table.Position)
		end
		Hud.fade(0, 1.4)
	end
	local ready = false
	local nextFloor: Build.Built? = nil
	task.spawn(function()
		nextFloor = buildFloor(pack, 0.006)
		ready = true
	end)
	if pack.how == "caught" then
		task.wait(0.4)
	end
	replay(l, result)
	Watch.state = "climb"
	-- also when there was nothing to replay
	Hud.walking(true)
	Hands.free(true)
	Hud.goal("Go up", "The next floor is at the top of the stairs.")
	while not ready do
		task.wait()
	end
	local b = nextFloor :: any
	if pack.how ~= "caught" then
		ask:FireServer("built")
	end
	enter(b, pack.floor)
	Night.mood(l.mood, strength)
	-- the door above opens when you are nearly there
	task.spawn(function()
		local open = false
		while Watch.state == "climb" and landing == l do
			local r = Hands.root()
			if r and not open and (r.Position - (l:top() + Vector3.new(0, 3, 0))).Magnitude < 13 then
				open = true
				b:setDoor(0, true)
				Sound.at("latch", l:top(), 0.8, 0)
			end
			task.wait(0.1)
		end
	end)
end

local function caught(by: number?)
	Watch.state = "caught"
	Hands.free(false)
	Hud.walking(false)
	Hud.quiet()
	local cam = workspace.CurrentCamera
	local b = by and others[by]
	Sound.hum(0, 10)
	if built then
		-- every lamp near you, one click
		local p = here()
		for id, l in built.lamps do
			if l.on and p and (l.at - built.origin - p).Magnitude < 60 then
				task.delay(if strength == 1 then 0 else 0.62, function()
					if built then
						built:setLamp(id, false)
					end
				end)
			end
		end
	end
	if strength == 1 or not b or not b.root then
		Sound.play("dark", 0.7)
		Hud.fade(1, 0.35)
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	local head = (b.model :: Model):FindFirstChild("Head") :: BasePart?
	local at = if head then head.Position else b.root.Position + Vector3.new(0, 1.5, 0)
	-- it stands where you stand: you see its face the way you would see your own in a mirror
	local front = (b.root :: BasePart).CFrame.LookVector
	local from = cam.CFrame
	local goal = CFrame.lookAt(at + front * 2.3 + Vector3.new(0, 0.1, 0), at)
	local t0 = os.clock()
	Sound.play("reached", if strength == 3 then 1 else 0.7)
	while os.clock() - t0 < 0.72 do
		local k = math.clamp((os.clock() - t0) / 0.2, 0, 1)
		cam.CFrame = from:Lerp(goal, 1 - (1 - k) ^ 3)
		RunService.RenderStepped:Wait()
	end
	Hud.cut(1)
	Sound.play("dark")
end

-- ---------------------------------------------------------------- using
type Target = { what: string, id: number, at: Vector3 }
local function targets(): { Target }
	local out: { Target } = {}
	local b = built
	if not b or Watch.state ~= "floor" then
		return out
	end
	for id, l in b.lamps do
		table.insert(out, { what = "lamp", id = id, at = l.at })
	end
	for id, d in b.doors do
		if id > 0 then
			table.insert(out, { what = "door", id = id, at = d.at + Vector3.new(0, 3.75, 0) })
		end
	end
	for i, f in b.finds do
		if f.Parent then
			table.insert(out, { what = "find", id = i, at = (f.PrimaryPart :: BasePart).Position })
		end
	end
	if b.lift and not b.lift.pulled then
		table.insert(out, { what = "cord", id = 0, at = b.lift.cord })
	elseif b.key and b.key.Parent and (not b.lift or b.lift.here) then
		table.insert(out, { what = "key", id = 0, at = (b.key.PrimaryPart :: BasePart).Position })
	end
	return out
end

local function aim(): Target?
	local r = Hands.root()
	local b = built
	if not r or not b or not Hands.isFree() then
		return nil
	end
	local cam = workspace.CurrentCamera.CFrame
	local best: Target?, score = nil, 0.62
	for _, t in targets() do
		local flat = (t.at - r.Position) * Vector3.new(1, 0, 1)
		if flat.Magnitude < Config.UseRange then
			local dir = t.at - cam.Position
			local dot = dir.Unit:Dot(cam.LookVector)
			if dir.Magnitude < 3 then
				dot += 0.25
			end
			if t.what ~= "lamp" then
				dot += 0.05
			end
			if dot > score then
				local p = t.at - b.origin
				if t.what == "door" or wallsTo(p.X, p.Z) == 0 then
					best, score = t, dot
				end
			end
		end
	end
	return best
end

local lastUse = 0
Hands.onUse = function()
	local t = Watch.target
	local b = built
	if not t or not b or os.clock() - lastUse < 0.15 then
		return
	end
	lastUse = os.clock()
	if t.what == "lamp" then
		-- answer at once; the server says the same a moment later
		b:setLamp(t.id, not b.lamps[t.id].on)
		Sound.play("switch")
	elseif t.what == "door" then
		local d = b.house.doors[t.id]
		if not (d.lock == "stairs" and not Watch.hasKey) and d.lock ~= "bolt" then
			local open = not b.doors[t.id].open
			if open and d.lock == "stairs" then
				Sound.play("unlock")
			end
			b:setDoor(t.id, open)
			Sound.play(if open then "latch" else "shut")
		end
	end
	ask:FireServer("use", t.what, t.id)
end

-- ---------------------------------------------------------------- what the server says
local function heard(kind: string, at: Vector3, range: number, sound: string, caption: string)
	local b = built
	local r = Hands.root()
	if not b or not r then
		return
	end
	local p = at - b.origin
	local walls = wallsTo(p.X, p.Z)
	local loud = Signs.loud((at - r.Position).Magnitude, range, walls)
	if loud > 0.03 then
		Sound.at(sound, at, loud * (if strength == 1 then 0.75 else 1.1), walls)
		lastSign = now()
		Watch.sign(kind)
		Hud.caption(caption .. ", " .. whereabouts(at, walls), 1)
	end
end

local handlers: { [string]: (any) -> () } = {}
handlers.hello = function(d)
	strength = d.strength
	Hud.captions = d.captions
	Settings.captions, Settings.strength = d.captions, d.strength
	Settings.refresh()
	Watch.title = d
	if Watch.state == "title" and not built then
		toTitle(d.climbed)
	end
end
handlers.title = function(d)
	toTitle(d.climbed, true)
end
handlers.floor = function(pack)
	Watch.state = "building"
	Hud.cut(1)
	clearBehind()
	if built then
		built:destroy()
	end
	if landing then
		landing:destroy()
		landing = nil
	end
	Title.close()
	Title.pack()
	local b = buildFloor(pack, 0.02)
	b:shut()
	enter(b, pack.floor)
	local s = pack.house.start
	local t0 = os.clock()
	while not Hands.root() and os.clock() - t0 < 5 do
		task.wait()
	end
	while not Doll.loaded and os.clock() - t0 < 6 do
		task.wait()
	end
	ask:FireServer("built")
	task.wait(0.15)
	local eyes = (pack.origin :: Vector3) + Vector3.new(s.x, 4.6, s.z)
	camera(eyes, eyes + Vector3.new(0, -0.1, 10))
	Watch.state = "floor"
	Hud.walking(true)
	Hands.free(true)
	Settings.inside(true)
	Hud.fade(0, 1.6)
	toKey(pack.floor)
end
handlers.began = function(d)
	if d.owner == me.UserId then
		Watch.began = d.t
	end
	if built and not others[d.owner] then
		others[d.owner] = Behind.new(d.owner, built.origin, world)
	end
	-- the one rule, said while there is still time to use it
	local b = built
	if b and Watch.floor == 1 then
		task.delay(7, function()
			if built == b and Watch.state == "floor" then
				Hud.line("Something walks exactly where you walk, one minute behind you.", 7)
			end
		end)
	end
end
handlers.behind = function(d)
	local b: any = others[d.owner]
	if b then
		b:feed(d.list)
	end
end
handlers.gesture = function(d)
	local b = others[d.owner :: number]
	if b then
		b:gesture()
	end
end
handlers.lamp = function(d)
	local b = built
	if not b then
		return
	end
	b:setLamp(d.id, d.on)
	if d.by == "it" then
		heard("lamp", b.lamps[d.id].at, Signs.Click, "switch", if d.on then "a lamp clicks on" else "a lamp clicks off")
	end
end
handlers.door = function(d)
	local b = built
	if not b then
		return
	end
	local leaf = b.doors[d.id]
	if leaf and leaf.open ~= d.open then
		b:setDoor(d.id, d.open)
		if d.by == "you" then
			Sound.play(if d.open then "latch" else "shut")
		end
	end
	if d.by == "it" and leaf then
		heard(
			"door",
			leaf.at + Vector3.new(0, 4, 0),
			Signs.Click,
			if d.open then "latch" else "shut",
			if d.open then "a door opens" else "a door closes"
		)
	end
end
handlers.locked = function(d)
	local b = built
	local leaf = b and b.doors[d.id]
	if not leaf then
		return
	end
	if d.by == "it" then
		heard("door", leaf.at + Vector3.new(0, 4, 0), Signs.Click, "rattle", "someone tries a door")
	else
		Sound.play("rattle")
		local door = b and b.house.doors[d.id]
		if door and door.lock == "stairs" then
			Hud.goal("Find the key", "This door leads up. It needs the key.")
		elseif door and door.lock == "bolt" then
			Hud.caption("bolted from the other side", 1)
		end
	end
end
handlers.lift = function(d)
	Hud.goal("Wait for the key", "The little lift is bringing it up. Look out of the window.")
	if built and built.lift then
		built.lift.start(d.at, now())
		Sound.play("switch", 0.6)
		local spot = built.lift.cord
		built.lift.onTick = function()
			Sound.at("ratchet", spot, 0.5, 0)
		end
	end
end
handlers.key = function()
	local b = built
	Watch.hasKey = true
	if b and b.key then
		b.key:Destroy()
		b.key = nil
	end
	Sound.play("key")
	Hud.goal("Go up the stairs", "They are behind the door with the light above it.")
	-- nobody looks at the stairs now: put them up behind their door
	if b and not landing then
		local s = b.house.stair
		local entry
		for _, d in b.house.doors do
			if d.lock == "stairs" then
				entry = { x = d.x - s.x, z = d.z - s.z, nx = d.nx, nz = d.nz }
			end
		end
		task.spawn(function()
			local l = Landing.new(b.origin + Vector3.new(s.x, 0, s.z), b.house.mood, entry, b.house.papers[1], world)
			if built ~= b then
				l:destroy()
				return
			end
			landing = l
			Watch.landing = l
			l:model(b.house)
		end)
	end
end
handlers.find = function(d)
	local b = built
	if b and b.finds[d.id] then
		b.finds[d.id]:Destroy()
	end
	Sound.play("paper")
	Hud.line(d.say, 5)
end
handlers.caught = function(d)
	caught(d.by)
end
handlers.landing = function(d)
	onLanding(d)
end
handlers.entered = function(d)
	Watch.state = "floor"
	toKey(d.floor)
	local b, l = built, landing
	landing = nil
	Watch.landing = nil
	if b then
		Night.mood(b.mood, strength)
		task.spawn(function()
			-- the stairs stay until you are really in: whoever turns round in the doorway still has a floor
			while built == b and Watch.state == "floor" do
				local r = Hands.root()
				if r and r.Position.Z - b.origin.Z > 1.3 then
					break
				end
				task.wait()
			end
			b:shut()
			task.wait(0.6)
			b:setDoor(0, false)
			Sound.play("shut", 0.7)
			task.wait(1.4)
			if l then
				l:destroy()
			end
		end)
	end
end
tell.OnClientEvent:Connect(function(topic: string, data: any)
	local h = handlers[topic]
	if h then
		h(data)
	end
end)

-- ---------------------------------------------------------------- every frame
local lastPos: Vector3? = nil
local stride = 0
local shown = false
local tickAt = 0
local seenFor = 0
local clockAt = 0
local stirAt = 0
RunService.RenderStepped:Connect(function(dt)
	local r = Hands.root()
	local b = built
	if b then
		b:step(dt, if r then r.Position else nil)
		if b.lift then
			b.lift.step(now(), dt)
		end
	end
	local walked = 0
	if r and Hands.isFree() then
		local p = r.Position * Vector3.new(1, 0, 1)
		if lastPos then
			walked = (p - lastPos).Magnitude
			if walked > 6 then
				walked = 0
			end
		end
		lastPos = p
		stride += walked
		if stride > 3.4 then
			stride -= 3.4
			local rel = here()
			local kind = if b and rel and Watch.state == "floor" then surface(b.house, rel.X, rel.Z) else "boards"
			local loud = if Hands.running then 0.85 else 0.5
			Sound.play(kind, loud)
			if kind == "boards" and math.random() < 0.12 then
				Sound.play("creak", loud)
			end
		end
		Hands.step(dt, walked)
	else
		lastPos = nil
	end
	local aimed = aim()
	Watch.target = aimed
	Hud.target(if aimed then aimed.at else nil)
	local t = now()
	-- a clock stands beside the key: you can hear your way to it
	if b and r and b.key and not b.lift and Watch.state == "floor" and t > clockAt then
		clockAt = math.floor(t) + 1
		local k = b.house.key
		local at = b.origin + Vector3.new(k.x, 3.5, k.z)
		local walls = wallsTo(k.x, k.z)
		local loud = Signs.loud((at - r.Position).Magnitude, 64, walls)
		if loud > 0.04 then
			Sound.at(if clockAt % 2 == 0 then "tick" else "tock", at, loud * 0.8, walls)
			if walls > 0 then
				Hud.caption("a clock ticking, " .. whereabouts(at, walls), 14)
			end
		end
	end
	-- the house itself: wind at a window, now and then, soft and far apart
	if b and r and Watch.state == "floor" and t > stirAt then
		stirAt = t + math.random(13, 27)
		local w = b.house.windows[math.random(1, math.max(1, #b.house.windows))]
		if w then
			local at = b.origin + Vector3.new(w.x, 6, w.z)
			local loud = Signs.loud((at - r.Position).Magnitude, 130, wallsTo(w.x, w.z))
			Sound.at(if math.random() < 0.6 then "wind" else "window", at, 0.12 + loud * 0.5, 0)
		end
	end
	-- the one behind
	local nearest = math.huge
	if b and r and Watch.state == "floor" then
		for _, it in others do
			local was = it.here
			local foot = it:step(t, dt)
			if it.here and not was then
				b:setDoor(0, true)
				task.delay(1.4, function()
					b:setDoor(0, false)
				end)
				local at = b.origin + Vector3.new(b.house.start.x, 4, 0)
				Sound.at("arrive", at, 0.7, 1)
				Hud.caption("a door, where you came in", 1)
				lastSign = t
				Watch.sign("door")
			end
			if it.here then
				local world3 = b.origin + it.pos
				local d = (it.pos - (r.Position - b.origin) * Vector3.new(1, 0, 1)).Magnitude
				nearest = math.min(nearest, d)
				if foot then
					local walls = wallsTo(it.pos.X, it.pos.Z)
					local loud = Signs.loud(d, Signs.range(t - lastSign, Config.CarryAfter), walls)
					if loud > 0.05 then
						local run = it.speed > 11.5
						Sound.at(
							surface(b.house, it.pos.X, it.pos.Z),
							world3 + Vector3.new(0, 0.5, 0),
							loud * (if run then 1.2 else 0.95) * (if strength == 1 then 0.6 else 1),
							walls
						)
						lastSign = t
						Watch.sign("steps")
						Hud.caption(
							(if run then "running footsteps, " else "footsteps, ")
								.. whereabouts(world3 + Vector3.new(0, 3, 0), walls),
							7
						)
					end
				end
				-- did you see it?
				if t > tickAt then
					local cam = workspace.CurrentCamera
					local _, on = cam:WorldToViewportPoint(world3 + Vector3.new(0, 3, 0))
					if on and d < 140 and wallsTo(it.pos.X, it.pos.Z) == 0 then
						seenFor += 0.2
						if seenFor > 0.35 then
							lastSign = t
							Watch.sign("seen")
							if not shown and Watch.floor == 1 then
								shown = true
								Hud.line("Don't go back the way you came.", 6)
							end
						end
					else
						seenFor = 0
					end
				end
			end
		end
	end
	if t > tickAt then
		tickAt = t + 0.2
		if r and b then
			look:FireServer(math.asin(math.clamp(workspace.CurrentCamera.CFrame.LookVector.Y, -1, 1)))
			Pictures.step(b, r.Position - b.origin)
		end
	end
	local inside = Watch.state ~= "title" and Watch.state ~= "building"
	Sound.hum(if inside then math.clamp((nearest - 10) / 45, 0, 1) else 0.35, dt)
	Night.step(dt, nearest)
end)

Hud.touch(function()
	Hands.onUse()
end, function(on)
	Hands.running = on
end)
Settings.changed = function()
	Hud.captions = Settings.captions
	strength = Settings.strength
	local b = built
	if b then
		b.strength = if strength == 1 then 1.2 else 1
		Night.mood(b.mood, strength)
	end
	ask:FireServer("settings", { captions = Settings.captions, strength = strength })
end
Settings.leave = function()
	ask:FireServer("title")
end
Tester.open(function(what, value)
	ask:FireServer("test", what, value)
end)
Hud.cut(1)
Furniture.load()
task.spawn(Pictures.load)
task.spawn(Doll.load)
task.spawn(Night.load)

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
local _ = Lighting
