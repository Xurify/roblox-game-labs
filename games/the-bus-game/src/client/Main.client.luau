--!strict
--[[ Client entry point: builds the bus and the depot behind a wet windscreen, then connects everything.
The real Bus, Road, Folk and Sound are used as soon as their modules stand next to this script; until then the simple
ones from Plain. ]]
local ContentProvider = game:GetService("ContentProvider")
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
local Hands = require(script.Parent:WaitForChild("Hands", 20) :: any) :: any
local Hud = require(script.Parent:WaitForChild("Hud", 20) :: any) :: any
local Ride = require(script.Parent:WaitForChild("Ride", 20) :: any) :: any
local StopKit = require(script.Parent:WaitForChild("StopKit", 20) :: any) :: any
local moments = script.Parent:WaitForChild("Moments", 20)
local Glass = require(moments:WaitForChild("Glass", 20) :: any) :: any
Glass.show()
local Moments = require(moments :: any) :: any
local Scenes = require(moments:WaitForChild("Scenes", 20) :: any) :: any
local Gate = require(moments:WaitForChild("Gate", 20) :: any) :: any
local Gloves = require(moments:WaitForChild("Gloves", 20) :: any) :: any
local Portal = require(moments:WaitForChild("Portal", 20) :: any) :: any
local Tester = require(script.Parent:WaitForChild("Tester", 20) :: any) :: any
local remotes = ReplicatedStorage:WaitForChild("Remotes", 30) :: Folder
local ask = remotes:WaitForChild("Ask", 20) :: RemoteEvent
local tell = remotes:WaitForChild("Tell", 20) :: RemoteEvent
local feel = remotes:WaitForChild("Feel", 20) :: UnreliableRemoteEvent
local drive = remotes:WaitForChild("Drive", 20) :: UnreliableRemoteEvent

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

-- words from the server wait here until the bus is built
local waiting: { { any } } = {}
local open = false
tell.OnClientEvent:Connect(function(topic: string, data: any)
	if open then
		Ride.hear(topic, data)
	else
		table.insert(waiting, { topic, data })
	end
end)

local function pick(name: string): any
	local real = script.Parent:FindFirstChild(name)
	if real and real:IsA("ModuleScript") then
		local ok, m = pcall(require, real)
		-- a bus that was drawn for older numbers waits until it fits (BusPlan.PLAN)
		if ok and (name ~= "Bus" or m.PLAN == BusPlan.PLAN) then
			return m
		elseif not ok then
			warn(name .. " does not load: " .. tostring(m))
		end
	end
	local plain = script.Parent:WaitForChild("Plain", 10) :: Folder
	return (require :: any)(plain:WaitForChild(name, 10))
end

Hud.dark(0, 0)
local began = os.clock()
local marks: { string } = {}
local function mark(what: string)
	table.insert(marks, string.format("%s %.1f", what, os.clock() - began))
end
local world = Instance.new("Folder")
world.Name = "World"
world.Parent = workspace
local Folk = pick("Folk")
local Road = pick("Road")
-- how much of every frame may go into carving: nearly all behind the dark screen, little while somebody plays
local function hurry(on: boolean)
	if Road.slice then
		Road.slice = if on then 0.1 else 0.006
		local heaven = (script.Parent :: any).Road:FindFirstChild("Heaven")
		if heaven then
			(require :: any)(heaven).budget = if on then 0.05 else 0.003
		end
	end
end
hurry(true)
local road = Road.new(world)
Road.portal = Portal.open
local seen = false
StopKit.wait = true
local function load(what: string, f: any, a: any?, b: any?)
	if f then
		local ok, why = pcall(f, a, b)
		if not ok then
			warn("load: " .. tostring(why))
		end
		mark(what)
	end
end
-- the bus, the depot and its gates at the same time: they share one queue for carving
local building = 2
task.spawn(function()
	load("depot", function()
		-- it is built once, as long as it lies somewhere
		local build = road.depot
		if build ~= nil then
			(build :: any)().Parent = ReplicatedStorage
		end
	end)
	building -= 1
end)
task.spawn(function()
	load("gates", Gate.load)
	building -= 1
end)
local bus = pick("Bus").new(world)
mark("bus")
-- The real ones carve their shapes. Only what you see first is waited for: the gates of the depot are down, so the first
-- landscape and the passengers are made while you look at the title and walk to the wheel. A landscape or a rare passenger
-- that is missing later makes itself.
task.spawn(function()
	while building > 0 do
		task.wait()
	end
	seen = true
	load("gloves", Gloves.load)
	load("passengers", Folk.load)
	load("hands", Hands.prepare)
	StopKit.wait = false
	while road.kind == "" and os.clock() - began < 90 do
		task.wait(0.1)
	end
	Players.LocalPlayer:SetAttribute("Loaded", table.concat(marks, ", "))
end)
while not seen and os.clock() - began < 25 do
	task.wait()
end
-- nothing that is only looked at may stand in the way
for _, d in world:GetDescendants() do
	if d:IsA("BasePart") then
		d.CanCollide = false
		d.CanTouch = false
	end
end

-- what you carry looks like what they hold
local things = script.Parent:FindFirstChild("Folk")
things = things and things:FindFirstChild("Things")
if things then
	local Things = (require :: any)(things)
	local SETS: { [string]: { string } } = { tea = { "glass", "cup", "tea" }, lamp = { "lamp", "bulb" } }
	Hands.real = function(what: string): Model?
		if not SETS[what] then
			return nil
		end
		local m = Instance.new("Model")
		for _, name in SETS[what] do
			local p, off = Things.get(name)
			if not p then
				m:Destroy()
				return nil
			end
			p.CFrame = off * CFrame.new(0, if name == "tea" then 0.11 else 0, 0)
			p.CastShadow = false
			p.Parent = m
			if name == "bulb" then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = Color3.fromHex("FFC46B"), 14, 1.6
				l.Parent = p
			end
		end
		m.WorldPivot = CFrame.identity
		m:SetAttribute("Upright", true)
		return m
	end
end

local Sound: any = nil
local soundModule = script.Parent:FindFirstChild("Sound")
if soundModule and soundModule:IsA("ModuleScript") then
	local ok, m = pcall(require, soundModule)
	Sound = if ok then m else nil
end
local function sound(name: string, at: Vector3?, volume: number?)
	if not Sound or (Sound.has and not Sound.has(name)) then
		return
	end
	if at then
		Sound.at(name, at, volume)
	else
		Sound.play(name, volume)
	end
end

Hud.sound(sound, Sound and Sound.has)
Ride.start({
	parent = world,
	bus = bus,
	road = road,
	folk = Folk,
	ask = function(topic: string, a: any?, b: any?)
		ask:FireServer(topic, a, b)
	end,
	sound = sound,
	hurry = function(_: any, on: boolean)
		if Road.slice then
			Road.slice = if on then 0.03 else 0.006
		end
	end,
	music = function(which: string?)
		local s = Sound
		if s then
			local play: any = s.music
			play(which)
		end
	end,
})
Tester.open(function(what: string, value: any?)
	ask:FireServer("test", what, value)
end)
pcall(function()
	ContentProvider:PreloadAsync({ Hud.gui })
end)
open = true
for _, w in waiting do
	-- the server says everything again when we are ready
	if w[1] == "people" then
		Ride.hear(w[1], w[2])
	end
end
Hands.away(true)
ask:FireServer("ready")

drive.OnClientEvent:Connect(Ride.drive)
local sent = 0
RunService:BindToRenderStep("Ride", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	dt = math.min(dt, 0.1)
	Hands.step(dt)
	Moments.step(dt)
	Ride.step(dt)
	road:step(dt)
	bus:step(dt)
	if Sound then
		(Sound :: any).step(dt, Ride.now(), road, bus)
	end
	Hud.step(dt)
	sent += dt
	if sent > 0.1 then
		sent = 0
		local cam = workspace.CurrentCamera
		local v = cam.ViewportSize
		local h = math.tan(math.rad(cam.FieldOfView) / 2)
		feel:FireServer(Hands.steer(), cam.CFrame, h * v.X / math.max(v.Y, 1), h)
	end
end)
-- the glass is wiped when the world of the server stands behind it
local since = os.clock()
while not Ride.begun and os.clock() - since < 15 do
	task.wait()
end
hurry(false)
Scenes.going = function()
	Hud.opening(nil)
	UserInputService.MouseIconEnabled = false
end
UserInputService.MouseIconEnabled = true
Scenes.title(function()
	Hud.opening(Scenes.enter)
end)

local me = Players.LocalPlayer
me:SetAttribute("Ready", true)
print(string.format("[%s] client ready (%s) after %.1f s", Config.Title, Config.Build, os.clock() - began))
