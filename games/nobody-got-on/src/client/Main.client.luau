--!strict
--[[ Client entry point: builds the bus and the road behind a dark screen, then connects everything.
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
local Hands = require(script.Parent:WaitForChild("Hands", 20) :: any) :: any
local Hud = require(script.Parent:WaitForChild("Hud", 20) :: any) :: any
local Ride = require(script.Parent:WaitForChild("Ride", 20) :: any) :: any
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
		if ok then
			return m
		end
		warn(name .. " does not load: " .. tostring(m))
	end
	local plain = script.Parent:WaitForChild("Plain", 10) :: Folder
	return (require :: any)(plain:WaitForChild(name, 10))
end

local world = Instance.new("Folder")
world.Name = "World"
world.Parent = workspace
local Folk = pick("Folk")
local road = pick("Road").new(world)
local bus = pick("Bus").new(world)
-- the real ones carve their shapes here, behind the dark screen. One after the other: the engine allows eight open meshes
-- at a time, and each part has its own queue of six
local loaded = false
task.spawn(function()
	for _, f in { { road.load, road }, { Folk.load } } :: { { any } } do
		if f[1] then
			local ok, why = pcall(f[1], f[2])
			if not ok then
				warn("load: " .. tostring(why))
			end
		end
	end
	loaded = true
end)
local since = os.clock()
while not loaded and os.clock() - since < 25 do
	task.wait()
end
-- nothing that is only looked at may stand in the way
for _, d in world:GetDescendants() do
	if d:IsA("BasePart") then
		d.CanCollide = false
		d.CanTouch = false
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

Ride.start({
	parent = world,
	bus = bus,
	road = road,
	folk = Folk,
	ask = function(topic: string, a: any?, b: any?)
		ask:FireServer(topic, a, b)
	end,
	sound = sound,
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
ask:FireServer("ready")

drive.OnClientEvent:Connect(Ride.drive)
local sent = 0
RunService:BindToRenderStep("Ride", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	dt = math.min(dt, 0.1)
	Hands.step(dt)
	Ride.step(dt)
	road:step(dt)
	bus:step(dt)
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
UserInputService.MouseIconEnabled = false

local me = Players.LocalPlayer
me:SetAttribute("Ready", true)
print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
