--!strict
-- Everything you see in a night, behind one door. It listens to the server's messages (Contract.luau) and draws them;
-- it decides nothing and sends nothing.
--   World.load()                              carves everything (yields a few seconds); World.loaded
--   local w = World.build(plan, origin, opts) the house of a Contract.Night. Yields while building
--       opts = { me = userId, saved = { Who }, jar = 0, coat = "pine", gifts = {}, strength = 2, reduced = false }
--   w:hear(topic, data)                       give it every Tell message; it takes what it can draw:
--       go line leave broken close pick drop trap lever gate again back door knock pause (pause holds every clock)
--       crack heal hole (the floor where two dolls break; the hole stays, dolls and prints go round it)
--       saved (the person runs to the fire) trip (the next one, their yarn, a new mousetrap)
--   w:step(now, dt)                           once per frame after the camera moved. now = night time (stop it to pause)
--   w:ending(done, last)                      you are out, seen from the garden, in what you just got. Takes the camera and
--                                             gives it back. last = night 5: a wooden you stays in the doorway, the door shuts
--   w:dread(face)                             it has you: the house goes dark and one light comes from below
--   w:rattle()                                the shut front door shakes in its lock
--   w:lure(who, trip)                         on the porch: the house goes dark and a ball of yarn rolls in from the doorstep,
--                                             in the colour of the next one. It waits in the hall until "trip" comes
--   w:following(trip)                         who sits in there on that trip
--   w:destroy()
--   w.little the little house in the hall or nil, w.shift the rooms that change or nil, w.crate what stands in the first
--   doorway or nil (night 1), w.elsewhere the room of nights 2 and 3 or nil
-- What the rest of the game may read:
--   w.near      studs to the closest doll in the house (99 if none), w.nearest = { owner, k, pos } or nil
--   w.lines     [userId] = Behind.Line, w.lines[id].dolls
--   w.ghost     { x, z, yaw } where a held trap would go, or nil. w.holding = trap in hand, w.carrying = person on back
--   w.lever     Vector3 in the world, or nil
--   w.next      seconds until the front door opens again, w.open = the front door is open
--   w.front, w.gate, w.loot, w.prints, w.person, w.built: the parts, each with its own functions
--   w.on = function(what, pos, k)             for sounds: "knock" "door" "shut" "enter" "step" "burst" "snap" "lever"
--                                             "lock" "eyes" "gate" "gateshut" "button" "treasure" "person" "trap" "set" "drop"
--                                             "strain" "mend" (a crack in the floor) "roll" (the ball of yarn)
--                                             "dance" "clap" (a doll does) "lift" "lower" (the lid of the house) "grab" (the crate) "glass" "hint" (Elsewhere)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Here = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Lighting = game:GetService("Lighting")
local Config = require(Shared.Config)
local Hole = require(Shared.Sim.Hole)
local HouseSim = require(Shared.Sim.House)
local RoomsSim = require(Shared.Sim.Rooms)
local Lies = require(Shared.Sim.Lies)
local Trips = require(Shared.Sim.Trips)
local Ball = require(Here.House.Ball)
local Build = require(Here.House.Build)
local Crack = require(Here.House.Crack)
local Crate = require(Here.House.Crate)
local Front = require(Here.House.Front)
local Furniture = require(Here.House.Furniture)
local Make = require(Here.House.Make)
local Tag = require(Here.House.Tag)
local Mesh = require(Here.Kit.Mesh)
local Things = require(Here.House.Things)
local Trap = require(Here.House.Trap)
local Behind = require(Here.Behind)
local Dance = require(Here.Dance)
local Doll = require(Here.Doll)
local Elsewhere = require(Here.Elsewhere)
local LittleHouse = require(Here.LittleHouse)
local Night = require(Here.Night)
local Shift = require(Here.Shift)
local Person = require(Here.Person)
local Pictures = require(Here.Pictures)
local Prints = require(Here.Prints)
local Wear = require(Here.Wear)

local World = {}
World.__index = World
World.loaded = false
-- the front door: seconds before and after a doll's step, and the knock with the red lantern before it opens
World.EARLY, World.LATE, World.KNOCK = Config.DoorBefore, Config.DoorAfter, Config.DoorKnock
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local GOLD = Color3.fromRGB(255, 201, 74)
local LAMP = 0.22 -- your lantern in dark nights: it lights the way, it must not hide it

export type Opts = {
	me: number,
	saved: { Person.Who }?,
	jar: number?,
	coat: string?,
	gifts: { string }?,
	strength: number?,
	reduced: boolean?,
	block: boolean?, -- the crate of night 1 still stands
	parent: Instance?,
}
export type World = typeof(setmetatable(
	{} :: {
		plan: any,
		origin: Vector3,
		folder: Folder,
		opts: Opts,
		built: Build.Built,
		front: Front.Front,
		gate: Things.Gate?,
		loot: Things.Loot,
		prints: Prints.Prints,
		person: Person.Person,
		seat: CFrame,
		cone: Model,
		who: Person.Who,
		ride: Person.Ride?,
		lines: { [number]: Behind.Line },
		began: { [number]: number },
		traps: { [number]: Trap.Trap },
		held: Trap.Trap?,
		hand: BasePart?,
		ghosted: Trap.Trap?,
		lamp: Model?,
		carrier: number?,
		near: number,
		nearest: { owner: number, k: number, pos: Vector3 }?,
		ghost: { x: number, z: number, yaw: number }?,
		holding: boolean,
		carrying: boolean,
		lever: Vector3?,
		next: number,
		open: boolean,
		now: number,
		knocked: number,
		doorTill: number,
		frozen: number?,
		rush: { from: number, at: number, t: number, over: number }?, -- the clock runs to where it will stand
		little: LittleHouse.LittleHouse?,
		shift: Shift.Shift?,
		crate: Crate.Crate?,
		elsewhere: Elsewhere.Elsewhere?,
		warp: (CFrame, CFrame) -> (),
		destroyed: boolean,
		staged: boolean,
		gateWas: boolean,
		doorTag: Tag.Tag,
		gateTag: Tag.Tag?,
		pulls: { [number]: { number } },
		lampOff: boolean,
		yarn: Things.Yarn,
		ball: Ball.Ball?,
		lured: string?, -- whose yarn the ball is laying
		shows: number, -- how many studs of it, while you are being asked
		used: { number }, -- the rooms somebody sat in tonight, in order
		cracks: { [string]: Crack.Crack },
		holes: { Hole.Hole }, -- where two dolls broke tonight, and the hole that is there now
		scars: { Crack.Crack },
		dim: number, -- 0 the lamps as they are, 1 a dark house
		dimTo: number,
		ambient: Color3?,
		alive: number, -- a clock that only the pause sheet stops: fire, people at the fire, the ball
		tick: number,
		asleep: boolean,
		light: (() -> ())?,
		yarnAt: number,
		met: { [string]: boolean },
		first: Model?,
		dipAt: number?,
		lag: number,
		stopTill: number,
		kick: number,
		kickAt: number,
		handAt: Vector3, -- the trap in your hand, measured from the camera
		on: (string, Vector3?, number?) -> (),
	},
	World
))

local cone: MeshPart?, shade: MeshPart? = nil, nil
function World.load()
	if World.loaded then
		return
	end
	local jobs =
		{ Doll.load, Wear.load, Prints.load, Trap.load, Things.load, Person.load, Front.load, Crack.load, Ball.load }
	table.insert(jobs, function()
		local b = Mesh.new()
		b:lathe({ Vector2.new(1.1, 0), Vector2.new(4.2, -9.3) }, 28)
		cone = b:build({ smooth = 60, material = Enum.Material.Neon, name = "LightCone" })
	end)
	table.insert(jobs, function()
		local b = Mesh.new()
		b:lathe({ Vector2.new(1.25, -0.3), Vector2.new(1.2, -0.2), Vector2.new(0.5, 0.62), Vector2.new(0.16, 0.8) }, 24)
		b:lathe(
			{ Vector2.new(0.16, 0.74), Vector2.new(0.46, 0.56), Vector2.new(1.14, -0.24), Vector2.new(1.25, -0.3) },
			24
		)
		shade = b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = "Shade" })
	end)
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, e = pcall(job :: any)
			if not ok then
				warn("[World] " .. tostring(e))
			end
			left -= 1
		end)
	end
	Furniture.load()
	while left > 0 do
		task.wait()
	end
	World.loaded = true
end

local function here(self: World, id: number): Vector3?
	local p = Players:GetPlayerByUserId(id)
	local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r.Position - self.origin else nil
end

local function shirt(id: number): Color3
	local p = Players:GetPlayerByUserId(id)
	local b = p and p.Character and p.Character:FindFirstChildOfClass("BodyColors")
	return if b then b.TorsoColor3 else Color3.fromHSV((id * 0.37) % 1, 0.6, 0.9)
end

local function layTrap(self: World, t: any)
	local y = self.built:height(t.x, t.z)
	self.traps[t.id] = Trap.new(self.folder, cf(self.origin + v3(t.x, y, t.z)) * ang(0, t.id * 2.1 + 0.5, 0), "lying")
end
local function layTraps(self: World)
	for id, t in self.traps do
		t:destroy()
		self.traps[id] = nil
	end
	for _, t in self.plan.traps do
		layTrap(self, t)
	end
end

function World.build(plan: any, origin: Vector3, opts: Opts): World
	World.load()
	local folder = Instance.new("Folder")
	folder.Name = "Night"
	local into: Instance = opts.parent or workspace
	folder.Parent = into
	local built = Build.new({ house = plan, origin = origin }, folder)
	for id, l in built.lamps do
		local bright = l.light :: PointLight
		bright.Range += 6 -- long halls, few lamps
		built:setLamp(id, not plan.dark)
	end
	local function height(x: number, z: number): number
		return built:height(x, z)
	end
	Night.mood(built.mood, opts.strength or 2, plan.dark)
	local color = Color3.fromHex(plan.colour)
	local yarn = Things.yarn(folder, origin, plan.route, color, height, plan.dark)
	local prints = Prints.new(folder, origin)
	prints.height = height
	prints.dark = plan.dark
	-- the person waits at the end of the yarn, under the one gold light in the house, facing the way you come
	local who: Person.Who = { name = plan.name, colour = plan.colour, owner = opts.me }
	local p = plan.person
	local last = plan.route[#plan.route - 1] or plan.start
	local at = origin + v3(p.x, height(p.x, p.z), p.z)
	local seat = CFrame.lookAt(at, v3(origin.X + last.x, at.Y, origin.Z + last.z + 0.01))
	local spot = Instance.new("Model")
	spot.Name = "Spot"
	local bulb =
		Make.part(spot, v3(0.9, 0.9, 0.9), cf(at + v3(0, 9.55, 0)), Color3.fromRGB(255, 206, 120), Enum.Material.Neon)
	bulb.Shape = Enum.PartType.Ball
	Make.part(spot, v3(0.09, 1.2, 0.09), cf(at + v3(0, 10.5, 0)), Color3.fromRGB(56, 52, 74), Enum.Material.Metal)
	if shade then
		Mesh.place(shade, cf(at + v3(0, 9.4, 0)), spot).Color = Color3.fromRGB(52, 62, 140)
	end
	local s = Instance.new("SpotLight")
	s.Face = Enum.NormalId.Bottom
	s.Angle = 62
	s.Range = 20
	s.Brightness = 3.4
	s.Color = Color3.fromRGB(255, 214, 130)
	s.Shadows = true
	s.Parent = bulb
	if cone then
		local c = Mesh.place(cone, cf(at + v3(0, 9.4, 0)), spot)
		c.Color = Color3.fromRGB(255, 186, 96)
		c.Transparency = 0.93
		c.CastShadow = false
	end
	spot.Parent = folder
	local gate = Things.gate(folder, origin, plan, height)
	local turn = 1
	for _, r in plan.route do
		if math.abs(r.x - plan.start.x) > 3 then
			turn = math.sign(r.x - plan.start.x)
			break
		end
	end
	local lines: { [number]: Behind.Line } = {}
	local self: World = setmetatable({
		plan = plan,
		origin = origin,
		folder = folder,
		opts = opts,
		built = built,
		front = Front.new(folder, origin, plan.start.x, {
			saved = opts.saved,
			jar = opts.jar,
			coat = opts.coat,
			mood = built.mood,
			turn = turn,
			rooms = plan.rooms,
		}),
		gate = gate,
		loot = Things.loot(folder, origin, plan, height),
		prints = prints,
		person = Person.new(folder, seat, who),
		seat = seat,
		cone = spot,
		who = who,
		ride = nil :: Person.Ride?,
		lines = lines,
		began = {},
		traps = {},
		held = nil :: Trap.Trap?,
		hand = nil :: BasePart?,
		ghosted = nil :: Trap.Trap?,
		lamp = nil :: Model?,
		carrier = nil :: number?,
		near = 99,
		nearest = nil,
		ghost = nil,
		holding = false,
		carrying = false,
		lever = if gate and gate.leverAt then gate.leverAt.Position else nil,
		next = 99,
		open = true,
		now = 0,
		knocked = 0,
		doorTill = 0,
		frozen = nil :: number?,
		rush = nil :: any,
		staged = false,
		gateWas = false,
		doorTag = Tag.new(folder, 2.3),
		gateTag = if gate then Tag.new(folder, 1.7, true) else nil,
		pulls = {},
		lampOff = false,
		yarn = yarn,
		ball = nil :: Ball.Ball?,
		lured = nil :: string?,
		shows = 0.6,
		used = { plan.person.room },
		cracks = {},
		holes = {},
		scars = {},
		dim = 0,
		dimTo = 0,
		ambient = nil :: Color3?,
		alive = 0,
		tick = os.clock(),
		asleep = false,
		light = nil :: (() -> ())?,
		yarnAt = 0,
		met = {},
		first = nil :: Model?,
		dipAt = nil :: number?,
		lag = 0,
		stopTill = 0,
		kick = 0,
		kickAt = 0,
		handAt = v3(0.46, -0.37, -0.98),
		little = nil :: LittleHouse.LittleHouse?,
		shift = nil :: Shift.Shift?,
		crate = nil :: Crate.Crate?,
		elsewhere = nil :: Elsewhere.Elsewhere?,
		warp = function() end,
		destroyed = false,
		on = function() end,
	}, World) :: any
	layTraps(self)
	pcall(Pictures.enter, built)
	if plan.dark then
		-- your own lantern, low on the left, and the light it throws
		local lamp = Instance.new("Model")
		lamp.Name = "MyLantern"
		local core = Make.part(lamp, v3(0.06, 0.08, 0.06), cf(), Color3.fromRGB(255, 214, 140), Enum.Material.Neon)
		core.CastShadow = false
		lamp.PrimaryPart = core
		local body = Wear.piece("lantern", LAMP)
		if body then
			body.CastShadow = false
			body.Parent = lamp
		end
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 200, 122)
		l.Range = 34
		l.Brightness = 1.7
		l.Shadows = true
		l.Parent = core
		lamp.Parent = folder
		self.lamp = lamp
	end
	-- your own dolls are dressed before the first one is due
	self:lineOf(opts.me)
	local block = if opts.block then plan.block else nil
	if block then
		local crate = Crate.new(folder, origin, block)
		crate.on = function(what)
			self.on(what, crate.at)
		end
		self.crate = crate
	end
	if plan.loop then
		local e = Elsewhere.new(folder, origin, plan, self.front, self.prints, opts.me)
		e.on = function(what, there)
			self.on(what, there)
		end
		e.warp = function(a, b)
			self.warp(a, b)
		end
		self.elsewhere = e
	end
	local stand = Lies.little(plan)
	if stand then
		local little = LittleHouse.new(
			folder,
			origin,
			plan,
			stand,
			self.front.folder,
			built.rooms[plan.rooms[1].id],
			opts.me,
			block
		)
		little.dances = self:lineOf(opts.me).dances
		little.on = function(what)
			self.on(what, little.at)
		end
		self.little = little
	end
	local ids = Lies.rooms(plan)
	if #ids > 0 then
		-- while you are still on your way there
		task.spawn(function()
			local made = Shift.new(built, ids)
			if self.destroyed then
				made:destroy()
			else
				self.shift = made
			end
		end)
	end
	return self
end

function World.lineOf(self: World, owner: number): Behind.Line
	local l = self.lines[owner]
	if not l then
		l = Behind.line(owner, self.folder, self.origin)
		local mine = owner == self.opts.me
		l.count = math.clamp((self.plan.most or 8) + 1, 2, 9)
		l:dress(if mine then self.opts.coat or "pine" else "pine", if mine then self.opts.gifts or {} else {})
		l:round(self.plan, self.holes)
		l.onEnter = function(k: number)
			self.on("enter", self.origin + v3(self.plan.start.x, 0, 0), k)
		end
		l.onStep = function(k: number, pos: Vector3)
			self.on("step", self.origin + pos, k)
		end
		self.lines[owner] = l
	end
	return l
end

local function drop(self: World)
	local r = self.ride
	if r then
		r:destroy()
		self.ride = nil
	end
	self.carrying = false
	self.carrier = nil
end

local function letGo(self: World)
	self.holding = false
	self.ghost = nil
	if self.held then
		self.held:destroy()
		self.held = nil
	end
	if self.hand then
		self.hand:Destroy()
		self.hand = nil
	end
	if self.ghosted then
		self.ghosted:destroy()
		self.ghosted = nil
	end
end

-- Nothing in front of the camera any more: for the view from above. The next try or night brings the lantern back.
function World.bare(self: World)
	if self.light then
		self.light()
	end
	drop(self)
	letGo(self)
	self.lampOff = true
end

local function takeUp(self: World)
	letGo(self)
	self.holding = true
	self.held = Trap.new(self.folder, cf(), "held");
	(self.held :: Trap.Trap):scale(0.155)
	local c = Players.LocalPlayer.Character
	local b = c and c:FindFirstChildOfClass("BodyColors")
	local wooden = table.find(self.opts.gifts or {}, "hands") ~= nil
	local h = Doll.hand(if wooden then nil else (if b then b.RightArmColor3 else Color3.fromRGB(226, 178, 140)))
	if h then
		h.Size *= 0.62
		h.CastShadow = false
		if not wooden then
			h.Material = Enum.Material.SmoothPlastic
		end
		h.Parent = self.folder
		self.hand = h
	end
	self.ghosted = Trap.new(self.folder, cf(0, -500, 0), "ghost")
end

-- Two dolls hit each other, or one steps into a trap. Every lamp dips, they glow through the walls, and close by the
-- picture stands still for a moment before the wood flies.
local function impact(self: World, spot: Vector3): number?
	local cam = workspace.CurrentCamera.CFrame
	local far = (spot - cam.Position).Magnitude
	local me = here(self, self.opts.me)
	local p = spot - self.origin
	self.dipAt = os.clock()
	if not me or far > 45 or HouseSim.between(self.plan, me.X, me.Z, p.X, p.Z, nil) > 0 then
		self.kick, self.kickAt = 0.12, os.clock() -- you feel it through the floor
		return nil
	end
	self.kick, self.kickAt = 0.35 + 0.65 * (1 - far / 45), os.clock() + 0.08
	self.stopTill = os.clock() + 0.08
	return 0.08
end

local function lamps(self: World, k: number)
	for _, l in self.built.lamps do
		if l.on then
			l.light.Brightness = l.base * self.built.strength * k * (1 - 0.86 * self.dim)
		end
	end
end

local function dip(self: World)
	local at = self.dipAt
	if not at then
		return
	end
	local t = (os.clock() - at) / 0.25
	-- out at once, a flicker, and back
	local k = if t >= 1 then 0 elseif t < 0.6 then 1 - 0.3 * math.max(0, math.sin(t * 16)) else (1 - t) / 0.4
	if t >= 1 then
		self.dipAt = nil
	end
	lamps(self, 1 - 0.92 * k)
	local lamp = self.lamp
	local glow = lamp and lamp.PrimaryPart and lamp.PrimaryPart:FindFirstChildOfClass("PointLight")
	if glow then
		glow.Brightness = 1.7 * (1 - 0.7 * k)
	end
	Lighting.ExposureCompensation = 0.3 - 0.75 * k
end

function World.dread(self: World, face: Vector3)
	if self.light or self.opts.strength == 1 then
		return
	end
	local ambient, outdoor, moon = Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness
	local function dim(k: number)
		Lighting.Ambient = ambient:Lerp(Color3.new(), k)
		Lighting.OutdoorAmbient = outdoor:Lerp(Color3.new(), k)
		Lighting.Brightness = moon * (1 - k)
		for _, l in self.built.lamps do
			if l.on then
				l.light.Brightness = l.base * self.built.strength * (1 - k)
			end
		end
	end
	local out = (workspace.CurrentCamera.CFrame.Position - face) * v3(1, 0, 1)
	out = if out.Magnitude > 0.1 then out.Unit else v3(0, 0, 1)
	local from = Make.part(self.folder, v3(0.1, 0.1, 0.1), CFrame.lookAt(face + out * 1.5 - v3(0, 1.9, 0), face), GOLD)
	from.Transparency = 1
	local s = Instance.new("SpotLight")
	s.Face = Enum.NormalId.Front
	s.Angle, s.Range, s.Brightness = 70, 9, 2.6
	s.Color = Color3.fromRGB(255, 196, 140)
	s.Shadows = true
	s.Parent = from
	dim(0.82)
	local function undo()
		if self.light then
			self.light = nil
			from:Destroy()
			dim(0)
		end
	end
	self.light = undo
	task.delay(0.6, undo)
end

function World.rattle(self: World)
	self.front.shake = 0.28
	self.on("lock", self.front.lampAt)
end

-- ---------------------------------------------------------------- the floor before a crash
local function pairOf(owner: number, a: number, b: number): string
	return `{owner}:{math.min(a, b)}:{math.max(a, b)}`
end
-- A doll that is gone cannot break anybody else
local function mendAll(self: World, owner: number, a: number, b: number?)
	for id, c in self.cracks do
		local o, x, y = id:match("^(%-?%d+):(%d+):(%d+)$")
		if tonumber(o) == owner and c.state == "grow" then
			for _, k in { a, b or a } do
				if tonumber(x) == k or tonumber(y) == k then
					c:heal()
				end
			end
		end
	end
end
local function plan0(self: World): number
	return self.plan.start.x
end

-- A crack in the floor of that room, not open yet.
local function floorAt(
	self: World,
	x: number,
	z: number,
	yaw: number,
	long: number,
	from: number,
	at: number
): Crack.Crack
	local r = HouseSim.roomAt(self.plan, x, z)
	local mood = self.built.mood
	local kind = r and RoomsSim.kinds[r.kind]
	local colour, material = mood.floor, Enum.Material.Wood
	if kind and kind.floor == "tiles" then
		colour, material = mood.trim:Lerp(mood.wall, 0.35), Enum.Material.SmoothPlastic
	end
	local spot = self.origin + v3(x, self.built:height(x, z), z)
	local c = Crack.new(self.folder, spot, { colour = colour, material = material }, {
		now = from,
		at = at,
		yaw = yaw,
		long = long,
	})
	c.on = function(what: string, place: Vector3)
		self.on(what, place)
	end
	return c
end

function World.crack(self: World, d: any)
	local id = pairOf(d.owner, d.k, d.other)
	local old = self.cracks[id]
	local x, z = d.x, d.z
	if old and not old.dead and old.state == "grow" then
		if (old.spot - self.origin - v3(x, old.spot.Y - self.origin.Y, z)).Magnitude < 3 then
			old.at = d.at
			return
		end
		old:heal()
	end
	-- it runs along the room and keeps off the walls
	local yaw, long
	x, z, yaw, long = Hole.place(self.plan, x, z, d.dx or 0, d.dz or 0)
	local c = floorAt(self, x, z, yaw, long, math.min(self.now, d.at - 0.5), d.at)
	if old and not old.dead then
		self.cracks[id .. "+" .. math.floor(d.at)] = old -- it is still closing
	end
	self.cracks[id] = c
end

-- Two dolls broke here: from now on the others go round it, and the hole stays for the rest of the night.
local function dig(self: World, h: Hole.Hole, burst: boolean)
	table.insert(self.holes, h)
	local c = floorAt(self, h.x, h.z, h.yaw, h.long, self.now - 6, self.now)
	c:burst(true, not burst)
	self.scars[#self.holes] = c
	for owner, l in self.lines do
		l:round(self.plan, self.holes)
		self.prints:again(owner)
	end
	self.yarn:round(self.plan, self.holes)
end

-- ---------------------------------------------------------------- the next one
local SHOW = 15 -- studs of yarn the ball rolls while you are still being asked
-- Who sits in the house on that trip, by the same choice the server makes. nil: there is nobody (night 5)
function World.following(self: World, trip: number): any?
	local ok, who = pcall(Trips.next, self.plan, trip, self.used)
	return if ok then who else nil
end

function World.lure(self: World, next_: { name: string, colour: string }, trip: number): boolean
	self.dimTo = 1
	if self.lured == next_.name then
		return true
	end
	local who = self:following(trip)
	if not who or who.name ~= next_.name then
		return false -- "trip" lays the right yarn
	end
	self:lay(who)
	self.on("roll", self.origin + v3(self.plan.start.x, 1, 0))
	return true
end

function World.lay(self: World, who: any)
	self.yarn.folder:Destroy()
	if self.ball then
		self.ball:destroy()
	end
	self.yarn = Things.yarn(self.folder, self.origin, who.route, Color3.fromHex(who.colour), function(x, z)
		return self.built:height(x, z)
	end, self.plan.dark)
	self.yarn:round(self.plan, self.holes)
	self.lured = who.name
	-- it waits where you can still see it through the open door, also when the way turns off right behind it
	local bits = self.yarn.bits
	local door = self.origin + v3(self.plan.start.x, 0, 0)
	local each = self.yarn.long / math.max(1, #bits - 1)
	self.shows = 0.6
	for i, b in bits do
		local p = b.part.Position - door
		if (i - 1) * each > SHOW or math.abs(p.X) > 1.9 * (p.Z + 7) / 7 - 1 then
			break
		end
		self.shows = math.max(0.6, (i - 1) * each)
	end
	self.ball = Ball.new(self.folder, self.yarn, Color3.fromHex(who.colour))
end

function World.hear(self: World, topic: string, d: any)
	local me = self.opts.me
	if topic == "go" then
		if self.began[d.owner] ~= d.began and not self.frozen and self.now - d.began < 2 then
			self.pulls[d.owner] = nil -- a new walk; after a pause it is the same one, moved in time
			if d.owner == me then
				self.lampOff = false
			end
		end
		self.began[d.owner] = d.began
		self.prints:chalk(d.owner)
		self:lineOf(d.owner):go(d.began)
		if d.walk then
			-- the night began a few seconds ago (night 1): your dolls come straight from the doorstep to here
			self.prints:feed(d.owner, d.walk, if d.owner ~= me then shirt(d.owner) else nil)
		end
	elseif topic == "line" then
		self:lineOf(d.owner):feed(d.list)
	elseif topic == "lift" then
		if self.little then
			self.little:lift()
		end
		if self.crate then
			self.crate:lift(if self.little then self.little.giant else nil)
		end
		self.on("press", nil)
	elseif topic == "trick" then
		if self.elsewhere then
			self.elsewhere:trick(d)
		end
	elseif topic == "loop" then
		if self.elsewhere then
			self.elsewhere:hear(d)
		end
	elseif topic == "leave" then
		self:lineOf(d.owner):leave(d.k)
	elseif topic == "broken" then
		local l = self:lineOf(d.owner)
		local spot = self.origin + v3(d.x, 1, d.z)
		if d.by == "trap" then
			local best: number?, far = nil, 6
			for id: number, t: Trap.Trap in self.traps do
				local dist = (t.at.Position - spot).Magnitude
				if t.what == "set" and dist < far then
					best, far = id, dist
				end
			end
			if best then
				self.traps[best]:snap()
				self.traps[best] = nil
				self.on("snap", spot)
			end
		end
		local hold = impact(self, spot)
		l:burst(d.k, hold, d.other ~= nil)
		if d.other then
			l:burst(d.other, hold, true)
		end
		self.on("burst", spot, d.k)
		if d.other then
			local id = pairOf(d.owner, d.k, d.other)
			local c = self.cracks[id]
			if c and d.hole then
				-- the same crack bursts, and it is the one that stays
				self.cracks[id] = nil
				c:destroy()
			elseif c then
				c:burst(false)
			end
			if d.hole then
				dig(self, d.hole, true)
			end
		end
		mendAll(self, d.owner, d.k, d.other)
	elseif topic == "crack" then
		self:crack(d)
	elseif topic == "hole" then
		dig(self, d, false) -- it was there before you came
	elseif topic == "heal" then
		local c = self.cracks[pairOf(d.owner, d.k, d.other)]
		if c then
			c:heal()
		end
	elseif topic == "close" then
		self:lineOf(d.owner):snap(d.k)
	elseif topic == "pick" then
		if d.what == "person" then
			self.carrier = d.by
			self.front:gold(true)
			self.cone.Parent = nil
			if d.by == me then
				self.carrying = true
				self.person:hide(true)
				if self.ride then
					self.ride:destroy()
				end
				local r = Person.ride(self.who)
				r:reduced(self.opts.reduced == true)
				self.ride = r
			else
				self.person:stand()
			end
			self.on("person", self.person.at.Position)
		elseif d.what == "trap" then
			local t = self.traps[d.id]
			if t then
				self.on("trap", t.at.Position)
				t:destroy()
				self.traps[d.id] = nil
			end
			if d.by == me then
				takeUp(self)
			end
		else
			self.loot:take(d.what, d.id, function()
				if d.by == me then
					return workspace.CurrentCamera.CFrame * v3(0.9, 0.7, -1.6)
				end
				local p = here(self, d.by)
				return if p then self.origin + p else self.origin
			end)
			self.on(d.what, nil, d.id)
		end
	elseif topic == "drop" then
		drop(self)
		self.person:hide(false)
		self.person:place(cf(self.origin + v3(d.x, self.built:height(d.x, d.z), d.z)))
		self.person:sit()
		self.on("drop", self.person.at.Position)
	elseif topic == "trap" then
		local old = self.traps[d.id]
		if d.snapped then
			if old then
				old:snap()
				self.traps[d.id] = nil
				self.on("snap", old.at.Position)
			end
			return
		end
		if old then
			old:destroy()
		end
		local at = cf(self.origin + v3(d.x, self.built:height(d.x, d.z) + 0.03, d.z)) * ang(0, d.yaw or 0, 0)
		self.traps[d.id] = Trap.new(self.folder, at, "set")
		if d.by == me then
			letGo(self)
		end
		self.on("set", at.Position)
	elseif topic == "lever" then
		if self.gate then
			self.gate:pull()
		end
		if d.k and d.k > 0 then
			self:lineOf(d.by):lever(d.k)
		elseif self.began[d.by] then
			local list = self.pulls[d.by] or {}
			self.pulls[d.by] = list
			table.insert(list, self.now - self.began[d.by])
		end
		self.on("lever", self.lever, d.k)
	elseif topic == "dance" then
		local l = self:lineOf(d.owner)
		table.insert(l.dances, d.t)
		self.on("dance", l.origin, d.owner)
	elseif topic == "gate" then
		if self.gate then
			self.gate:open(d.till, self.now)
		end
	elseif topic == "again" then
		self:reset()
	elseif topic == "back" then
		-- something a caught player lost lies in its place again
		if d.what == "trap" then
			local old = self.traps[d.id]
			if old then
				old:destroy() -- the floor broke under it: it lies beside the hole now
			end
			layTrap(self, d)
			if self.holding and d.by == me then
				letGo(self)
			end
		else
			self.loot:back(d.what, d.id)
		end
	elseif topic == "door" then
		self.doorTill = d.till
	elseif topic == "knock" then
		-- a doll that waited outside comes in again
		self.knocked = d.at
		self.front:knock()
		self.on("knock", self.front.lampAt)
	elseif topic == "saved" then
		if self.elsewhere then
			self.elsewhere:clear()
		end
		local mine = self.ride
		if mine then
			mine:letGo()
			self.ride = nil
		end
		drop(self)
		self.person:hide(true)
		self.front:gold(false)
		if d.night ~= Config.Last then
			-- they jump off and stand in front of you before they run (night 5 has its own ending)
			self.front:arrive(self.who, nil, self.origin + v3(plan0(self), 5, -8))
		end
	elseif topic == "trip" then
		self:trip(d)
	elseif topic == "pause" then
		self.asleep = d.on and not d.porch
		if d.on then
			self.frozen = d.at or self.now
			self.rush = if d.over
					and d.over > 0
					and d.at > self.now
				then { from = self.now, at = d.at, t = os.clock(), over = d.over }
				else nil
		else
			self.frozen = nil
			self.rush = nil
			local shift = d.shift or 0
			for id, began in self.began do
				self.began[id] = began + shift
			end
			for _, l in self.lines do
				if l.began then
					l.began += shift
				end
			end
			if self.gate then
				self.gate.from += shift
				self.gate.till += shift
			end
			self.doorTill += shift
			self.knocked += shift
			for _, c in self.cracks do
				c.at += shift
				c.from += shift
			end
		end
	end
end

-- The same house, but somebody else sits in it: their yarn, their chair, and the mousetraps that are new.
function World.trip(self: World, d: any)
	local who = d.person
	local plan = self.plan
	local function height(x: number, z: number): number
		return self.built:height(x, z)
	end
	drop(self)
	self.dimTo = 0
	if who.room then
		-- nil: back to the first one, after everybody was caught
		if self.used[#self.used] ~= who.room then
			table.insert(self.used, who.room)
		end
		if self.lured ~= who.name then
			self:lay(who)
		end
		self.lured = nil
	else
		self.used = { plan.person.room }
		self.lured = nil
		if self.ball then
			self.ball:destroy()
			self.ball = nil
		end
		self.yarn.folder:Destroy()
		self.yarn = Things.yarn(self.folder, self.origin, who.route, Color3.fromHex(who.colour), height, plan.dark)
		self.yarn:round(plan, self.holes)
	end
	self.who = { name = who.name, colour = who.colour, owner = self.opts.me }
	local last = who.route[#who.route - 1] or plan.start
	local at = self.origin + v3(who.x, height(who.x, who.z), who.z)
	local move = at - self.seat.Position
	self.seat = CFrame.lookAt(at, v3(self.origin.X + last.x, at.Y, self.origin.Z + last.z + 0.01))
	self.person:destroy()
	self.person = Person.new(self.folder, self.seat, self.who)
	for _, p in self.cone:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame += move
		end
	end
	self.cone.Parent = self.folder
	self.front:gold(false)
	for _, t in d.traps do
		if not self.traps[t.id] then
			layTrap(self, t)
		end
	end
	for _, l in self.lines do
		l.count = math.clamp((d.most or 8) + 1, 2, 9)
	end
end

-- Same house from the start: lines gone, your last walk in chalk, everything back in its place.
function World.reset(self: World)
	drop(self)
	letGo(self)
	self.prints:chalk()
	for _, l in self.lines do
		l:clear()
	end
	if self.elsewhere then
		self.elsewhere:clear()
	end
	self.began = {}
	self.pulls = {}
	self.met = {}
	self.lampOff = false
	self.dimTo = 0
	for _, c in self.cracks do
		c:destroy()
	end
	self.cracks = {}
	for _, c in self.scars do
		c:destroy()
	end
	-- the lines keep the list itself
	table.clear(self.holes)
	self.scars = {}
	self.yarn:shy({}, false)
	self.yarn:round(self.plan, self.holes)
	self.loot:reset()
	layTraps(self)
	if self.gate then
		self.gate:reset()
	end
	local plan = self.plan
	if self.who.name ~= plan.name then
		-- it got as far as the second person: back to the first
		self:trip({
			person = {
				name = plan.name,
				colour = plan.colour,
				x = plan.person.x,
				z = plan.person.z,
				route = plan.route,
			},
			traps = {},
			most = plan.most,
		})
	end
	self.person:hide(false)
	self.person:place(self.seat)
	self.person:sit()
	self.cone.Parent = self.folder
	self.front:gold(false)
	self.front:warn(0)
	self.front:door(true)
end

function World.step(self: World, now: number, dt: number)
	if self.frozen then
		now, dt = self.frozen, 0
		local r = self.rush
		if r then
			local k = (os.clock() - r.t) / r.over
			if k < 1 then
				now = r.from + (r.at - r.from) * k
				dt = math.max(0, now - self.now)
			else
				self.rush = nil
			end
		end
	end
	-- a crash close by holds the picture for a moment, then it catches up
	local clock = os.clock()
	if clock < self.stopTill then
		self.lag = math.min(0.1, self.lag + dt)
	else
		self.lag = math.max(0, self.lag - dt * 0.35)
	end
	now -= self.lag
	self.now = now
	dip(self)
	-- what goes on while the night stands still: only the pause sheet stops it
	local real = math.min(0.1, clock - self.tick)
	self.tick = clock
	if not self.asleep then
		self.alive += real
	end
	if self.dim ~= self.dimTo then
		local day = self.ambient or Lighting.Ambient -- the light that has no lamp
		self.ambient = day
		self.dim += (self.dimTo - self.dim) * math.min(1, real * (if self.dimTo > self.dim then 3.2 else 5))
		if math.abs(self.dimTo - self.dim) <= 0.004 then
			self.dim = self.dimTo
		end
		Lighting.Ambient = day:Lerp(Color3.fromRGB(8, 9, 24), 0.8 * self.dim)
		self.front.low = self.dim
		self.built:dim(self.dim)
		if self.dim == 0 then
			self.ambient = nil
		end
		if not self.dipAt then
			lamps(self, 1)
			-- your own lantern in a dark night, too: it made the whole porch white
			local own = self.lamp
				and self.lamp.PrimaryPart
				and self.lamp.PrimaryPart:FindFirstChildOfClass("PointLight")
			if own then
				own.Brightness = 1.7 * (1 - 0.7 * self.dim)
			end
		end
	end
	local ball = self.ball
	if ball then
		ball:step(real, if self.lured then self.shows else 1e4, if self.lured then 11 else 38)
		if ball.done then
			self.ball = nil
		end
	end
	for id, c in self.cracks do
		c:step(now)
		if c.dead then
			self.cracks[id] = nil
		end
	end
	for i, c in self.scars do
		-- a doll goes past: it glows in there for as long as that takes
		local h, near = self.holes[i], 9
		for _, l in self.lines do
			for _, d in l.dolls do
				if d.here then
					near = math.min(near, math.sqrt((d.pos.X - h.x) ^ 2 + (d.pos.Z - h.z) ^ 2))
				end
			end
		end
		c:wake(math.clamp((9 - near) / 4, 0, 1))
		c:step(now)
	end
	local me = here(self, self.opts.me)
	local cam = workspace.CurrentCamera
	local since = clock - self.kickAt
	if self.kick > 0 and since >= 0 and since < 0.5 and not self.opts.reduced then
		local a = self.kick * math.exp(-since * 9)
		cam.CFrame *= cf(math.sin(since * 58) * 0.16 * a, math.cos(since * 47) * 0.2 * a, 0.25 * a) * ang(
			0,
			0,
			math.sin(since * 40) * 0.05 * a
		)
	end
	-- the walks: everybody in the house leaves prints, their dolls light them up
	local times: { [number]: { number } } = {}
	for owner, began in self.began do
		local p = here(self, owner)
		if p and p.Z > -0.5 then
			self.prints:walk(owner, now - began, p.X, p.Z, 0, if owner ~= self.opts.me then shirt(owner) else nil)
		end
	end
	self.near, self.nearest = 99, nil
	local flat = if me then v3(me.X, 0, me.Z) else nil
	for owner, l in self.lines do
		l:step(now, dt, flat)
		if #self.holes > 0 then
			self.prints:round(owner, l.walk, l.path, l.bent)
		end
		local list = {}
		for k, d in l.dolls do
			if d.here then
				local rel = now - (l.began or now) - Behind.Gap * k
				table.insert(list, rel)
				-- it does your dance, on the spot where you did it
				local dancing = Dance.at(l.dances, rel) > 0
				if dancing ~= (d.dancing == true) then
					d.dancing = dancing
					if dancing then
						self.on("clap", self.origin + d.pos + v3(0, 2, 0), k)
					end
				end
				if flat then
					local far = (d.pos - flat).Magnitude
					-- as you brush past, it notices you
					local id = owner .. ":" .. k
					if far > 11 then
						self.met[id] = nil
					elseif far < 6.5 and not self.met[id] and flat.Z > 0 then
						-- only when you can see it: turn round, and it looks at you
						local at = self.origin + d.pos + v3(0, 4.4, 0)
						local _, seen = cam:WorldToViewportPoint(at)
						if seen and HouseSim.between(self.plan, flat.X, flat.Z, d.pos.X, d.pos.Z, nil) == 0 then
							self.met[id] = true
							l:snap(k)
							self.on("eyes", at, k)
						end
					end
					if far < self.near then
						self.near = far
						self.nearest = { owner = owner, k = k, pos = d.pos }
					end
				end
			end
		end
		-- the one behind the door already warns
		local began = l.began
		if began then
			local k = math.floor((now - began) / Behind.Gap) + 1
			if not l.gone[k] then
				table.insert(list, now - began - Behind.Gap * k)
			end
		end
		times[owner] = list
	end
	self.prints:step(times)
	-- with somebody on your back the yarn lets go of you where a doll is about to walk
	if clock > self.yarnAt then
		self.yarnAt = clock + 0.1
		self.yarn:shy(self.prints.lit, self.carrying)
	end
	self:spotlight(now)
	-- the front door keeps the rhythm of the lines
	local open, soon, warn_ = next(self.began) == nil or now < self.doorTill, 99, 0
	for _, began in self.began do
		local t = now - began
		local k = math.max(1, math.ceil((t - World.LATE) / Behind.Gap))
		local wait = k * Behind.Gap - t -- until that doll is on the step
		if wait <= World.EARLY then
			open = true
		end
		soon = math.min(soon, math.max(0, wait - World.EARLY))
		if wait > 0 and wait < World.KNOCK + 0.4 then
			warn_ = math.max(warn_, 1 - math.max(0, wait - World.KNOCK) / 0.4)
			if wait <= World.KNOCK and now - self.knocked > 6 then
				self.knocked = now
				self.front:knock()
				self.on("knock", self.front.lampAt)
			end
		end
	end
	if open ~= self.open and not self.staged then
		self.open = open
		self.front:door(open)
		self.on(if open then "door" else "shut", self.front.lampAt)
	end
	self.next = soon
	-- on the porch, while you are asked, nobody comes out at you
	self.front:warn(if self.staged or (self.frozen and not self.asleep) then 0 else warn_)
	local meWorld = if me then self.origin + me else nil
	self.front:step(self.alive, real, meWorld)
	-- the seconds on the shut door, seen from inside
	local inside = me ~= nil and me.Z > 0
	self.doorTag:show(
		cf(self.origin + v3(self.plan.start.x, 5.9, 0.62)) * ang(0, math.pi, 0),
		if inside and not self.staged and self.front.angle < 0.05 and soon < 60 then soon else nil
	)
	local little = self.little
	if little then
		little:step(now, real, self.lines[self.opts.me], self.began[self.opts.me], me, cam.CFrame)
	end
	if self.shift then
		self.shift:step(cam, me)
	end
	if self.crate then
		self.crate:step(real)
	end
	local else_ = self.elsewhere
	if else_ then
		local walking, walkers = {}, {}
		for owner, l in self.lines do
			for k, d in l.dolls do
				table.insert(walkers, { owner = owner, k = k, at = self.origin + d.pos, yaw = (d :: any).yaw })
				table.insert(walking, self.origin + d.pos)
			end
		end
		local friend, friendYaw, friendGo, friendDancing = nil :: Vector3?, 0, 0, 0
		for who in else_.where do
			if who ~= self.opts.me then
				local p = Players:GetPlayerByUserId(who)
				local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r and r:IsA("BasePart") then
					friend = r.Position - self.origin
					friendYaw = math.atan2(-r.CFrame.LookVector.X, -r.CFrame.LookVector.Z)
					friendGo = math.clamp(r.AssemblyLinearVelocity.Magnitude / 8, 0, 1)
					local l = self.lines[who]
					friendDancing = if l and self.began[who] then Dance.at(l.dances, now - self.began[who]) else 0
				end
			end
		end
		local mine = self.lines[self.opts.me]
		local began = self.began[self.opts.me]
		else_:step(now, real, {
			me = me,
			look = cam.CFrame.LookVector,
			friend = friend,
			friendYaw = friendYaw,
			friendGo = friendGo,
			friendDancing = friendDancing,
			dancing = if mine and began then Dance.at(mine.dances, now - began) else 0,
			carried = self.carrying,
			dolls = walking,
			walkers = walkers,
		})
	end
	self.loot:step(now)
	for _, t in self.traps do
		t:step(now)
	end
	local g = self.gate
	if g then
		g:step(now, meWorld)
		local up = g.up > 0.1
		if up ~= self.gateWas then
			self.gateWas = up
			self.on(if up then "gate" else "gateshut", g.at)
		end
		-- and on the gate: until the next doll pulls the lever
		local tag = self.gateTag
		if tag then
			local wait = 99
			for owner, list in self.pulls do
				local began, l = self.began[owner], self.lines[owner]
				if began and l then
					for _, t in list do
						local k = math.max(1, math.ceil((now - began - t) / Behind.Gap))
						for more = k, k + 8 do
							if not l.gone[more] then
								wait = math.min(wait, began + t + more * Behind.Gap - now)
								break
							end
						end
					end
				end
			end
			tag:show(g.frame * cf(0, 6.1, -0.7), if g.up < 0.03 and wait < 60 then wait else nil)
		end
	end
	-- the person: waving, on your back, or on a friend's
	if self.ride then
		self.ride:near(self.near)
	elseif self.carrier then
		local p = Players:GetPlayerByUserId(self.carrier)
		local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r and r:IsA("BasePart") then
			self.person:place(r.CFrame * cf(0, -1.7, 1.05))
		end
	else
		self.person:step(now, meWorld)
	end
	-- what you hold
	local low = math.tan(math.rad(cam.FieldOfView / 2)) / math.tan(math.rad(33))
	local wide = low * math.min(1.5, cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)) / 1.5
	local held = self.held
	if held then
		local sway = math.sin(now * 1.6) * 0.006
		self.handAt = v3(0.4 * wide, -0.26 * low, -0.98)
		held:place(cam.CFrame * cf(0.46 * wide, -0.37 * low + sway, -0.98) * ang(0.72, -0.3, 0.08))
		if self.hand then
			local o = self.hand:GetAttribute("Offset") :: Vector3
			-- comes in from the corner and holds the board by its edge
			self.hand.CFrame = cam.CFrame
				* cf(0.8 * wide, -0.62 * low + sway, -0.88)
				* ang(2.5, 0.35, -0.45)
				* cf(o * 0.62)
		end
		self.ghost = nil
		-- the same footprint the server will pick (Sim/Run.use)
		local look = cam.CFrame.LookVector * v3(1, 0, 1)
		local spot = if me and look.Magnitude > 0.05 then me + look.Unit * Config.Ahead else me
		local near = if spot then self.prints:nearest(spot.X, spot.Z, Config.UseRange, self.opts.me) else nil
		local pale = self.ghosted
		if near and pale then
			self.ghost = { x = near.x, z = near.z, yaw = near.yaw }
			pale:place(
				cf(self.origin + v3(near.x, self.built:height(near.x, near.z) + 0.04, near.z)) * ang(0, near.yaw, 0)
			)
		elseif pale then
			pale:place(cf(0, -500, 0))
		end
	end
	local lamp = self.lamp
	if lamp then
		local swing = math.sin(now * 2.3) * 0.05
		local at = if self.lampOff
			then cf(0, -500, 0)
			else cam.CFrame * cf(-0.93 * wide, -0.5 * low, -1.2) * ang(0, 0, swing)
		for _, q in lamp:GetChildren() do
			if q:IsA("BasePart") then
				local o = q:GetAttribute("Offset") :: Vector3?
				q.CFrame = at * (if o then cf(o * LAMP) else cf(0, -0.045, 0))
			end
		end
	end
end

-- The very first doll of night 1 walks in under a warm light of its own for 10 s: you see your own clothes on it.
function World.spotlight(self: World, now: number)
	if self.plan.night ~= 1 then
		return
	end
	local l = self.lines[self.opts.me]
	local d = l and l.dolls[1]
	local age = if l and l.began then now - l.began - Behind.Gap else -1
	local m = self.first
	if not d or not d.here or age < 0 or age > 10 then
		if m then
			m:Destroy()
			self.first = nil
		end
		return
	end
	if not m then
		local n = Instance.new("Model")
		n.Name = "FirstLight"
		for i, a in { { 78, 20, 4 }, { 60, 16, 1.5 } } do
			local p = Make.part(n, v3(0.1, 0.1, 0.1), cf(), Color3.new(1, 1, 1))
			p.Name = if i == 1 then "Top" else "Front"
			p.Transparency = 1
			local s = Instance.new("SpotLight")
			s.Face = Enum.NormalId.Front
			s.Angle, s.Range = a[1], a[2]
			s.Color = Color3.fromRGB(255, 214, 150)
			s.Shadows = i == 1
			s:SetAttribute("Full", a[3])
			s.Parent = p
		end
		n.Parent = self.folder
		self.first = n
		m = n
	end
	local at = self.origin + d.pos
	local ahead = CFrame.Angles(0, d.yaw, 0).LookVector
	local full = math.min(1, age / 0.3, (10 - age) / 1.5)
	for _, name in { "Top", "Front" } do
		local from = at + (if name == "Top" then ahead * 3.5 + v3(0, 9.4, 0) else ahead * 6 + v3(0, 3.4, 0))
		local p = (m :: Model):FindFirstChild(name) :: BasePart?
		local s = p and p:FindFirstChildOfClass("SpotLight")
		if p and s then
			p.CFrame = CFrame.lookAt(from, at + v3(0, 2.6, 0))
			s.Brightness = (s:GetAttribute("Full") :: number) * full
		end
	end
end

-- Nothing is said: you see who came out, and on the last night who stayed.
function World.ending(self: World, done: (() -> ())?, final: boolean?)
	local long = if final then 6 else 2.4
	local cam = workspace.CurrentCamera
	local was = cam.CameraType
	drop(self)
	letGo(self)
	if self.lamp then
		self.lamp:Destroy()
		self.lamp = nil
	end
	self.person:hide(true)
	local step = self.origin + v3(self.plan.start.x, 0, 0)
	local from, to = step + v3(7, 1.6, -27), step + v3(4.5, 2.4, -23)
	local eyes0, eyes1 = step + v3(-3.2, 3.2, -3), step + v3(-0.6, 3.2, -3)
	if not final then
		-- nearer: you walk out and turn round in what you just got, and they run past you to the fire
		from, to = step + v3(6.4, 2, -21.5), step + v3(5, 2.3, -19)
		eyes0, eyes1 = step + v3(0.6, 2.7, -7), step + v3(-0.4, 2.5, -8)
	end
	local function turnRound()
		local c = Players.LocalPlayer.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if final or not h or not r or not r:IsA("BasePart") then
			return
		end
		-- you turn round, so that you see what you just got
		h.AutoRotate = false
		local back_ = (cam.CFrame.Position - r.Position) * v3(1, 0, 1)
		r.CFrame = r.CFrame:Lerp(CFrame.lookAlong(r.Position, back_.Unit), 0.2)
	end
	self.staged = true
	self.front:door(true)
	if final then
		self.front:arrive(self.who, nil)
	end
	task.spawn(function()
		if not final then
			return
		end
		local twin = Behind.copy(self.opts.me, true)
		if twin and self.folder.Parent then
			Doll.paint(twin, self.opts.coat or "pine")
			Wear.put(twin, self.opts.gifts or {}, false)
			local root = twin:FindFirstChild("HumanoidRootPart")
			local hum = twin:FindFirstChildOfClass("Humanoid")
			if root and root:IsA("BasePart") and hum then
				root.CFrame = cf(step + v3(0, hum.HipHeight + root.Size.Y / 2, 1.4))
			end
			twin.Parent = self.folder
		end
	end)
	task.spawn(function()
		local t0 = os.clock()
		local said = false
		while self.folder.Parent do
			local t = os.clock() - t0
			if t > long and not said then
				said = true
				if done then
					task.spawn(done :: () -> ())
				end
			end
			if t > long + 0.2 then
				break -- the picture is still there while the screen goes dark
			end
			if final and t > 4.3 then
				self.front:door(false)
			end
			local k = math.min(1, t / long)
			k = k * k * (3 - 2 * k)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = 58
			turnRound()
			cam.CFrame = CFrame.lookAt(from:Lerp(to, k), eyes0:Lerp(eyes1, k))
			game:GetService("RunService").RenderStepped:Wait()
		end
		cam.CameraType = was
		local c = Players.LocalPlayer.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			h.AutoRotate = true
		end
		if done and not said then
			done()
		end
	end)
end

function World.destroy(self: World)
	self.destroyed = true
	if self.elsewhere then
		self.elsewhere:destroy()
	end
	if self.little then
		self.little:destroy()
	end
	if self.shift then
		self.shift:destroy()
	end
	if self.light then
		self.light()
	end
	drop(self)
	letGo(self)
	for _, l in self.lines do
		l:destroy()
	end
	self.prints:destroy()
	self.folder:Destroy()
end

return World
