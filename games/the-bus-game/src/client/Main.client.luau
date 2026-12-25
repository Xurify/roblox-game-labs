--!strict
--[[ Client entry point. The first picture and its buttons are already there (src/first). Here the real title takes them over,
then the bus and the hall are built behind it, then the road; when all of it stands, it takes the place of the picture. ]]
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 20)
local Config = require(Shared:WaitForChild("Config", 20) :: any) :: any
local BusPlan = require(Shared:WaitForChild("BusPlan", 20) :: any) :: any
-- the picture that hangs there since the first moment
local Evening = nil :: any
do
	local folder = ReplicatedFirst:FindFirstChild("First")
	local m = folder and folder:FindFirstChild("Evening")
	local ok, x = pcall(function()
		return m and (require :: any)(m)
	end)
	Evening = if ok then x else nil
end
-- one part alone, for its builder: scripts/demo.sh
local demo = workspace:GetAttribute("Demo")
if RunService:IsStudio() and type(demo) == "string" then
	if Evening then
		Evening.words(false)
		Evening.away(0)
	end
	local plain = script.Parent:WaitForChild("Plain", 20) :: Folder
	local part = if demo == "Plain" then plain else script.Parent:WaitForChild(demo, 20)
	local FakeKit = (require :: any)(plain:WaitForChild("FakeKit", 20))
	Players.LocalPlayer:SetAttribute("Ready", true);
	(require :: any)(script.Parent.Kit.Surface).start();
	(require :: any)((part :: Instance):WaitForChild("Demo", 20)).play(FakeKit.new())
	Players.LocalPlayer:SetAttribute("DemoDone", true)
	return
end
local Quality = require(script.Parent:WaitForChild("Quality", 20) :: any) :: any
Quality.start()
local Hands = require(script.Parent:WaitForChild("Hands", 20) :: any) :: any
local remotes = ReplicatedStorage:WaitForChild("Remotes", 30) :: Folder
local ask = remotes:WaitForChild("Ask", 20) :: RemoteEvent
local tell = remotes:WaitForChild("Tell", 20) :: RemoteEvent
local feel = remotes:WaitForChild("Feel", 20) :: UnreliableRemoteEvent
local drive = remotes:WaitForChild("Drive", 20) :: UnreliableRemoteEvent
local me = Players.LocalPlayer

pcall(function()
	for _, kind in { "Backpack", "PlayerList", "EmotesMenu", "Health" } do
		StarterGui:SetCoreGuiEnabled((Enum.CoreGuiType :: any)[kind], false)
	end
end)

-- the short dark moment between the title and the hall
local Glass = nil :: any
do
	local moments = script.Parent:FindFirstChild("Moments")
	local m = moments and moments:FindFirstChild("Glass")
	local ok, g = pcall(function()
		return m and (require :: any)(m)
	end)
	Glass = if ok then g else nil
end

local Ride: any = nil -- comes after the title
-- words from the server wait here until everything is built
local open = false
local assembling = false
local pending: { { any } } = {}
-- where the bus is comes many times a second; while things load nobody needs it, but Roblox prints an error when nobody listens
drive.OnClientEvent:Connect(function() end)
local waits: ((any, boolean?) -> ())? = nil -- hears what the yard says, see below
local unheard: any = nil -- the last call into the yard or out of it, from before that
local greeting: any = nil -- what the title has to know: how far this crew has come, and my coat
tell.OnClientEvent:Connect(function(topic: string, data: any)
	if topic == "me" then
		greeting = data
		return
	elseif topic == "depot" then
		local hear = waits
		if hear then
			hear(data)
		elseif data.on ~= nil or data.refused then
			unheard = data
		end
		return
	end
	-- before that nothing counts: `ready` is answered with everything
	if not open then
		return
	end
	-- Making a rider can yield for meshes. Keep later wishes and boardings in
	-- order until that rider exists, including updates during the first join.
	if assembling then
		table.insert(pending, { topic, data })
		return
	end
	if topic == "state" then
		assembling = true
	end
	Ride.hear(topic, data)
	if topic == "state" then
		Ride.heardState()
		local i = 1
		while i <= #pending do
			local e = pending[i]
			Ride.hear(e[1], e[2])
			i += 1
		end
		table.clear(pending)
		assembling = false
	end
end)

local began = os.clock()
local marks: { string } = {} -- how long each step took, for the ready line in Studio
local marked = began
local function mark(name: string)
	local t = os.clock()
	if t - marked > 0.15 then
		table.insert(marks, string.format("%s %.1f", name, t - marked))
	end
	marked = t
end
-- behind the title most of a frame goes into building, but never a whole one: its buttons have to answer. Afterwards small bites
local MeshKit = (require :: any)(script.Parent.Kit.Mesh)
local Pace = require(script.Parent.Kit.Pace)
local function hurry(on: boolean)
	Pace.start = on
	-- the painters of the interface took 50 ms of every frame until somebody pressed Play: the title stood still
	pcall(function()
		(require :: any)((script.Parent :: any).Ui.Goods).slice = if on then 0.008 else 0
	end)
	MeshKit.priority = if on then 1 else 2
end

-- ---------------------------------------------------------------- the title, before anything is built
local whole = false -- bus and hall stand, whoever presses Drive can be let in
local wanted, dressing = false, false
local start: () -> () = function() end
local titled = 0
local early: any = nil
-- Drive was pressed and the bus is not there yet. Who is new chooses a coat, the others read which trip it is, and the
-- picture comes slowly nearer to the door of the bus
local function bridge()
	if Evening then
		Evening.closer()
	end
	if not early or not greeting then
		return
	end
	if greeting.trips == 0 and not dressing then
		dressing = true
		early:coat({ animal = greeting.animal, stripe = greeting.stripe }, nil, function(animal: string, stripe: number)
			ask:FireServer("crew", animal, stripe)
			dressing = false
			if whole then
				start()
			end
		end)
	else
		early:newTrip(greeting.number or 1)
	end
end
local alone = false -- this server's bus belongs to somebody else: asked for one of our own
local function drivePressed()
	if wanted then
		return
	end
	wanted = true
	if greeting and greeting.guest then
		alone = true
		ask:FireServer("alone")
		bridge()
	elseif whole then
		start()
	else
		bridge()
	end
end
-- With others: the server leads us into the yard, see "the yard" below
local function othersPressed()
	if not wanted then
		wanted = true
		if Evening then
			Evening.closer()
		end
		if greeting then
			ask:FireServer("depot", "enter")
		end
	end
end
local function pressed(what: string)
	if what == "others" then
		othersPressed()
	else
		drivePressed()
	end
end
if Evening then
	Evening.onPress = pressed
end
hurry(true)
-- the title waits for nothing, the first shape that is baked waits for this
task.spawn(function()
	(require :: any)(script.Parent.Kit.Surface).start()
end)
do
	local ok, why = pcall(function()
		early = (require :: any)((script.Parent :: any).Ui.Signs).early({
			ask = function(topic: string, a: any?, b: any?)
				ask:FireServer(topic, a, b)
			end,
			state = function()
				local g = greeting or { reached = 1, best = 0, animal = "bear", stripe = 1 }
				return {
					reached = g.reached,
					best = g.best,
					crew = { { user = me.UserId, animal = g.animal, stripe = g.stripe } },
				}
			end,
		})
	end)
	if not ok then
		warn("title: " .. tostring(why))
	end
end
task.spawn(function()
	-- the name and Drive hang there meanwhile, so nobody notices that a slow save is still on its way
	local from = os.clock()
	while not greeting and os.clock() - from < 12 do
		task.wait()
	end
	if greeting and greeting.arrived and not wanted then
		-- a group from the yard on its own server: everything is chosen
		if Evening then
			Evening.words(false)
		end
		drivePressed()
		return
	end
	if wanted or (Evening and Evening.pressed) then
		if not wanted then
			pressed(Evening.pressed)
		elseif Evening and Evening.pressed == "others" then
			ask:FireServer("depot", "enter") -- pressed before the server knew us
		elseif greeting and greeting.guest and not alone then
			alone = true
			ask:FireServer("alone")
			bridge()
		elseif not whole then
			bridge() -- pressed before we knew who it is
		end
		return
	end
	local ok, why = pcall(function()
		early:title(drivePressed, Evening ~= nil, othersPressed)
	end)
	if Evening then
		Evening.words(false)
	end
	if not ok then
		warn("title: " .. tostring(why))
		drivePressed()
	end
	titled = os.clock()
end)
task.wait()

Ride = require(script.Parent:WaitForChild("Ride", 20) :: any) :: any
local Tester = require(script.Parent:WaitForChild("Tester", 20) :: any) :: any

--[[ Every part is the real one as soon as its folder is there, otherwise the stand-in from Plain. Two parts are older than the
plan: they are only taken when they say that they fit (PLAN = 2, or the function a new one has). ]]
local plain = script.Parent:WaitForChild("Plain", 10) :: Folder
local real: { string } = {}
local function pick(name: string, where: string?, fits: ((any) -> boolean)?): any
	mark("before " .. name)
	local m = script.Parent:FindFirstChild(where or name)
	if m and where and where ~= name and not m:IsA("ModuleScript") then
		m = m:FindFirstChild(name)
	end
	if m and m:IsA("ModuleScript") then
		local ok, x = pcall(require, m)
		if ok and (not fits or fits(x)) then
			table.insert(real, name)
			return x
		elseif not ok then
			warn(name .. " does not load: " .. tostring(x))
		end
	end
	return (require :: any)(plain:WaitForChild(name, 10))
end
local function planned(m: any): boolean
	return m.PLAN == BusPlan.PLAN
end
local world = Instance.new("Folder")
world.Name = "World"
world.Parent = workspace
local Folk = pick("Folk", nil, planned)
local Crew = pick("Crew")
do -- foam, box and hat seen from inside your own head, until the real paws have them
	local more = plain:FindFirstChild("Paws")
	if more then
		(require :: any)(more).fill(Crew.paws)
	end
end
local Places = pick("Places")
local Road = pick("Road", nil, function(m)
	return m.at ~= nil
end)
local Bus = pick("Bus", nil, planned)
local Trouble, Dangers, Storm, Water = pick("Trouble"), pick("Dangers"), pick("Storm"), pick("Water")
local Signs = pick("Signs", "Ui")
local Station = pick("Station")

local Sound = nil :: any
do
	local m = script.Parent:FindFirstChild("Sound")
	if m and m:IsA("ModuleScript") then
		local ok, s = pcall(require, m)
		Sound = if ok then s else nil
	end
end
local names: { [string]: boolean } = {}
local function sound(name: string, at: Vector3?, volume: number?, pitch: number?)
	names[name] = true
	local has: ((string) -> boolean)? = Sound and Sound.has
	if has and has(name) then
		if at then
			pcall(Sound.at, name, at, volume, pitch)
		else
			pcall(Sound.play, name, volume)
		end
	end
end
-- a real figure for a kind that is drawn, the stand-in for one that is not there yet
local PlainFolk = (require :: any)(plain:WaitForChild("Folk", 10))
local folk = setmetatable({
	new = function(parent: Instance, kind: string, look: number, o: any?): any
		if Folk ~= PlainFolk and not (Folk.KINDS and Folk.KINDS[kind]) then
			return PlainFolk.new(parent, kind, look, o)
		end
		return Folk.new(parent, kind, look, o)
	end,
}, { __index = Folk })
local function things(what: string): Model
	if Folk.thing then
		local ok, m = pcall(Folk.thing, what, false)
		if ok and m then
			return m
		end
	end
	return PlainFolk.thing(what)
end
local function moment(name: string, data: any?): number
	-- the changes of place come later: Moments/Scenes will have a function `moment`
	local m: ((string, any?) -> number)? = Ride.moment
	return if m then m(name, data) else 0
end

mark("modules")
local road = Road.new(world)
-- Whoever presses Drive stands in the hall beside the bus: these two come first and share the line of the engine. The road
-- waits until both are in it, it is only needed when the gate opens
task.spawn(function()
	pcall(function()
		(require :: any)((script.Parent :: any).Places.Workshop).load()
	end)
end)
local bus = Bus.new(world)
mark("bus")
-- what nobody sees before the first drive waits here until the title is up
local later: { () -> () }, first: { () -> () } = {}, {}
Ride.start({
	mark = mark,
	-- soon: it stands where people are when the title goes, so it does not wait for the road
	later = function(f: () -> (), soon: boolean?)
		table.insert(if soon then first else later, f)
	end,
	parent = world,
	bus = bus,
	road = road,
	folk = folk,
	crew = Crew,
	places = Places,
	trouble = Trouble,
	station = Station,
	dangers = Dangers,
	storm = Storm,
	water = Water,
	signs = Signs,
	things = things,
	sound = sound,
	moment = moment,
	ask = function(topic: string, a: any?, b: any?)
		ask:FireServer(topic, a, b)
	end,
	feel = function(steer: number, slow: boolean, arms: boolean)
		feel:FireServer(steer, slow, arms)
	end,
})
mark("ride")
-- what makes itself in the background may take its time
for _, part in { { Folk, "load" }, { Crew, "load" }, { Places, "load" }, { road, "load" } } do
	local f = part[1][part[2]]
	if f then
		table.insert(later, function()
			-- Folk without a list would carve the old kinds, which no trip uses any more
			local ok, why = pcall(f, if part[1] == road then road elseif part[1] == Folk then {} else nil)
			if not ok then
				warn("load: " .. tostring(why))
			end
		end)
	end
end
Tester.open(function(what: string, value: any?)
	ask:FireServer("test", what, value)
end)

open = true
Hands.away(true)
ask:FireServer("ready")
drive.OnClientEvent:Connect(Ride.drive)
RunService:BindToRenderStep("Ride", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	dt = math.min(dt, 0.1)
	Hands.step(dt)
	Ride.step(dt)
	road:step(dt)
	bus:step(dt)
end)
mark("load, tester")
local since = os.clock()
while (not Ride.begun or assembling) and os.clock() - since < 20 do
	task.wait()
end
mark("first state")
UserInputService.MouseIconEnabled = true

-- what stands in the hall and is seen from the first place in it
local begun = false
local function firstThings()
	if not begun then
		begun = true
		for _, f in first do
			task.spawn(f)
		end
	end
end
local function play()
	if Ride.playing then
		return
	end
	Ride.playing = true
	hurry(false)
	Pace.hurry = true -- the road is still on its way and the gate can open soon
	firstThings()
	local function enter(cut: boolean?)
		moment("enter", { cut = cut })
		Hands.away(false)
		Hands.free(true)
	end
	local covered = Evening ~= nil and Evening.on()
	if (Ride.viewing or covered) and Glass then
		Glass.dark(function()
			if Evening then
				Evening.away(0)
			end
			Ride.view(false)
			enter(true)
		end)
	else
		if Evening then
			Evening.away(0.4)
		end
		Ride.view(false)
		enter()
	end
end
Ride.play = play
start = function()
	if not dressing then
		play()
	end
end
moment("title")
whole = true
local drivable = os.clock()
local before = { pieces = MeshKit.spent.pieces, triangles = MeshKit.spent.triangles, same = MeshKit.spent.same }

-- ---------------------------------------------------------------- the yard, where a bus is the group
local yard: any = nil
local entering = false
local states = 0 -- how often we heard how things stand
local function title()
	wanted, alone = false, false
	pcall(function()
		early:title(drivePressed, false, othersPressed)
	end)
end
local function arrive()
	if entering or (yard and yard.shown) then
		return
	end
	entering = true
	-- at once: what holds us inside the hall (Solid) must let go before the server sets us down in the yard
	me:SetAttribute("Yard", true)
	if early then
		early:hide("title")
	end
	if not yard then
		yard = (require :: any)((script.Parent :: any).Depot).new({
			kit = Ride.kit,
			bus = bus,
			crew = Crew,
			ask = function(topic: string, a: any?, b: any?)
				ask:FireServer(topic, a, b)
			end,
		})
	end
	yard:build()
	-- my own body has to stand there first
	local far = ((require :: any)(Shared:WaitForChild("DepotPlan", 20)) :: any).ORIGIN.Position
	local from = os.clock()
	while os.clock() - from < 10 do
		local r = Hands.root()
		if r and (r.Position - far).Magnitude < 400 then
			break
		end
		task.wait()
	end
	if not entering then
		return -- sent away again meanwhile
	end
	Glass.dark(function()
		if Evening then
			Evening.away(0)
		end
		Ride.playing = false
		Ride.view(true)
		Ride.yard, (Signs :: any).yard = true, true
		yard:show(true)
		moment("enter", { cut = true })
		Hands.away(false)
		Hands.free(true)
		entering = false
		ask:FireServer("depot", "look")
	end)
end
-- the bus of this server is ours now: into the hall as from the title
local function board(from: number)
	alone, entering = false, false
	local since_ = os.clock()
	local function ready_()
		while (states == from or assembling) and os.clock() - since_ < 8 do
			task.wait()
		end
	end
	if yard and yard.shown then
		Glass.dark(function()
			yard:show(false)
			me:SetAttribute("Yard", nil)
			Ride.yard, (Signs :: any).yard = false, false
			ready_()
			Ride.view(false)
			Ride.playing = true
			firstThings()
			moment("enter", { cut = true })
			Hands.away(false)
			Hands.free(true)
		end)
	else
		me:SetAttribute("Yard", nil)
		ready_()
		start()
	end
end
Ride.heardState = function()
	states += 1
end
waits = function(data: any, late: boolean?)
	if data.on then
		task.spawn(arrive)
	elseif data.on == false then
		-- told late, how things stand is known already
		task.spawn(board, if late then -1 else states)
	else
		if yard then
			yard:hear(data)
		end
		if data.refused and not (yard and yard.shown) and not entering then
			title() -- alone, and there was no way to a server of our own: try again
		end
	end
end
RunService:BindToRenderStep("Yard", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	if yard then
		yard:step(math.min(dt, 0.1))
	end
end)
local told = unheard
unheard = nil
if told then
	(waits :: any)(told, true)
elseif wanted and not alone and not (Evening and Evening.pressed == "others") then
	start()
end
Quality.watch()
mark("title")
task.spawn(function()
	-- until what lies outside is built the bus waits behind the gate (Sim/Trip, `unbuilt`). Water, sky and town are built one
	-- after the other: each trip asks again
	local said = false
	while true do
		local r = road :: any
		local next = r.waiting
		local there = r.scene ~= nil and (not next or r.lands[next.kind] ~= nil) and (bus :: any):whole()
		if there ~= said then
			said = there
			ask:FireServer("town", there)
		end
		task.wait(0.2)
	end
end)
task.spawn(function()
	-- the road was asked for with the first state
	local from = os.clock()
	while not (road :: any).scene and os.clock() - from < 30 do
		task.wait()
	end
	-- it takes the place of the picture, softly and only when all of it stands there
	if not wanted and not Ride.playing then
		local ok, why = pcall(Ride.view, true)
		if not ok then
			warn("view: " .. tostring(why))
		end
		local since_ = os.clock()
		-- a road puts some of its things down in every frame
		while os.clock() - since_ < 0.8 or (Pace.waiting() > 0 and os.clock() - since_ < 6) do
			task.wait()
		end
	end
	if Evening and not wanted then
		Evening.away(1.2)
	end
	hurry(false)
	Pace.hurry = false
	MeshKit.priority = 3
	me:SetAttribute("Outside", os.clock() - from)
	print(string.format("outside is there %.1f s after Drive worked", os.clock() - from))
	-- first what you see at once: the things in the workshop, and the road for when the gate opens. The rest waits for the road,
	-- but not for ever
	firstThings()
	local full = (road :: any).loadMore == nil
	if not full then
		task.spawn(function()
			pcall((road :: any).loadMore, road, { "HILL" })
			full = true
			me:SetAttribute("OutsideFull", true)
		end)
	end
	from = os.clock()
	while not full and os.clock() - from < 20 do
		task.wait()
	end
	MeshKit.forget()
	if (bus :: any).stream then
		task.spawn(function()
			pcall((bus :: any).stream, bus)
		end)
	end
	for _, f in later do
		task.spawn(f)
	end
end)
if RunService:IsStudio() then
	local spent = MeshKit.spent
	local zero = if Evening then Evening.began else began
	print(
		string.format(
			"start-up: title %.1f s, Drive gets you in after %.1f s, before that %d pieces, %d triangles, %d copied",
			(if titled > 0 then titled else drivable) - zero,
			drivable - zero,
			before.pieces,
			before.triangles,
			before.same
		)
	)
	print(
		"start-up: "
			.. table.concat(marks, ", ")
			.. string.format(
				" | shapes: %d pieces, %d triangles, %.1f s of work, %.1f s of waiting for the engine (added up)",
				spent.pieces,
				spent.triangles,
				spent.work,
				spent.baking
			)
	)
end
me:SetAttribute("Ready", true)
me:SetAttribute("Parts", table.concat(real, " "))
print(
	string.format(
		"[%s] client ready (%s) after %.1f s, real parts: %s",
		Config.Title,
		Config.Build,
		os.clock() - began,
		table.concat(real, " ")
	)
)
