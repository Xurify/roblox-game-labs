--!strict
--[[ Client entry point: builds the bus and the depot behind a drawn page, then connects everything. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 20)
local Config = require(Shared:WaitForChild("Config", 20) :: any) :: any
local BusPlan = require(Shared:WaitForChild("BusPlan", 20) :: any) :: any
-- one part alone, for its builder: scripts/demo.sh
local demo = workspace:GetAttribute("Demo")
if RunService:IsStudio() and type(demo) == "string" then
	local plain = script.Parent:WaitForChild("Plain", 20) :: Folder
	local part = if demo == "Plain" then plain else script.Parent:WaitForChild(demo, 20)
	local FakeKit = (require :: any)(plain:WaitForChild("FakeKit", 20))
	Players.LocalPlayer:SetAttribute("Ready", true);
	(require :: any)((part :: Instance):WaitForChild("Demo", 20)).play(FakeKit.new())
	Players.LocalPlayer:SetAttribute("DemoDone", true)
	return
end
local Quality = require(script.Parent:WaitForChild("Quality", 20) :: any) :: any
Quality.start()
local Hands = require(script.Parent:WaitForChild("Hands", 20) :: any) :: any
local Ride = require(script.Parent:WaitForChild("Ride", 20) :: any) :: any
local Tester = require(script.Parent:WaitForChild("Tester", 20) :: any) :: any
local remotes = ReplicatedStorage:WaitForChild("Remotes", 30) :: Folder
local ask = remotes:WaitForChild("Ask", 20) :: RemoteEvent
local tell = remotes:WaitForChild("Tell", 20) :: RemoteEvent
local feel = remotes:WaitForChild("Feel", 20) :: UnreliableRemoteEvent
local drive = remotes:WaitForChild("Drive", 20) :: UnreliableRemoteEvent
local me = Players.LocalPlayer

pcall(function()
	game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen()
	for _, kind in { "Backpack", "PlayerList", "EmotesMenu", "Health" } do
		StarterGui:SetCoreGuiEnabled((Enum.CoreGuiType :: any)[kind], false)
	end
end)

-- what everybody sees while the first things are built: a drawn evening with the bus on its way
local Glass = nil :: any
do
	local moments = script.Parent:FindFirstChild("Moments")
	local m = moments and moments:FindFirstChild("Glass")
	local ok, g = pcall(function()
		return m and (require :: any)(m)
	end)
	if ok and g then
		Glass = g
		pcall(Glass.show)
	end
end

-- words from the server wait here until everything is built
local open = false
local assembling = false
local pending: { { any } } = {}
-- where the bus is comes many times a second; while things load nobody needs it, but Roblox prints an error when nobody listens
drive.OnClientEvent:Connect(function() end)
tell.OnClientEvent:Connect(function(topic: string, data: any)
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
local function reach(k: number)
	if Glass then
		pcall(Glass.reach, k)
	end
end
-- behind that page nobody needs 60 pictures a second: more of every frame goes into building. Afterwards back to small bites
local MeshKit = (require :: any)(script.Parent.Kit.Mesh)
local Pace = require(script.Parent.Kit.Pace)
local function hurry(on: boolean)
	Pace.fast = on
	if not on then
		-- the painters of the interface took 50 ms of every frame until somebody pressed Play: the title stood still
		pcall(function()
			(require :: any)((script.Parent :: any).Ui.Goods).slice = 0
		end)
	end
	MeshKit.priority = if on then 1 else 2
end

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
hurry(true)
reach(0.12)
local road = Road.new(world)
-- nearly every trip begins on the hill. Most of that work is waiting for the engine, so it costs the bus next to nothing
if (road :: any).load then
	task.spawn(function()
		pcall((road :: any).load, road, { "HILL" })
	end)
end
mark("road")
local bus = Bus.new(world)
mark("bus")
reach(0.3)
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
reach(0.75)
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
reach(1)
-- the title, then you stand in the bus
UserInputService.MouseIconEnabled = true
local function play()
	if Ride.playing then
		return
	end
	Ride.playing = true
	local function enter(cut: boolean?)
		moment("enter", { cut = cut })
		Hands.away(false)
		Hands.free(true)
	end
	if Ride.viewing and Glass then
		Glass.dark(function()
			Ride.view(false)
			enter(true)
		end)
	else
		Ride.view(false)
		enter()
	end
end
Ride.play = play
local function title()
	moment("title")
	local ok = Ride.signs and Ride.signs.title and pcall(Ride.signs.title, Ride.signs, play)
	if not ok then
		play()
	end
end
do -- the road is already there: a place on it stands behind the title
	local from = os.clock()
	while not (road :: any).scene and os.clock() - from < 15 do
		task.wait()
	end
	local ok, why = pcall(Ride.view, true)
	if not ok then
		warn("view: " .. tostring(why))
	end
end
if Glass then
	pcall(Glass.wipe)
end
title()
Quality.watch()
mark("title")
-- The first landscape comes before all of that. When it had to share, people drove out of the gate into a black nothing
task.spawn(function()
	local from = os.clock()
	while not (road :: any).scene and os.clock() - from < 30 do
		task.wait()
	end
	hurry(false)
	MeshKit.priority = 3
	me:SetAttribute("Outside", os.clock() - from)
	print(string.format("outside is there %.1f s after the title", os.clock() - from))
	-- first what you see at once: the things in the workshop, and the road for when the gate opens. The rest waits for the road,
	-- but not for ever
	for _, f in first do
		task.spawn(f)
	end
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
	local spent = (require :: any)(script.Parent.Kit.Mesh).spent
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
