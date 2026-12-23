--!strict
--[[ Demo: only the bus and the road, without the rest of the game. For tests, pictures and for looking around by hand.
  local demo = Demo.start({ kind = "SEA", length = 3000, speed = 55 })
  demo.go("TOWN", 0.4)      another landscape at once, 0.4 of the way through the leg
  demo.speed = 0            stops; demo.distance can be set
  demo.folk                 ten round dummies, so that the mirror has something to show
DemoSwitch starts it when workspace has the attribute BusDemo (Studio only); then keys 1 to 4 change the landscape. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any

local Demo = {}

local function dummy(at: CFrame, color: Color3, parent: Instance): Model
	local Carve = require(script.Parent.Parent.Road.Kit.Carve)
	local m = Instance.new("Model")
	m.Name = "Dummy"
	local body = Carve.part(m, Vector3.new(2.1, 2.7, 2), at * CFrame.new(0, 1.3, 0), color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = body
	for _, x in { -0.35, 0.35 } do
		local e = Carve.part(m, Vector3.one * 0.34, at * CFrame.new(x, 1.85, -0.82), Color3.new(1, 1, 1))
		e.Shape = Enum.PartType.Ball
		local p = Carve.part(m, Vector3.one * 0.18, at * CFrame.new(x, 1.85, -0.99), Color3.fromRGB(24, 22, 40))
		p.Shape = Enum.PartType.Ball
	end
	m.Parent = parent
	return m
end

function Demo.start(options: any?): any
	local o = options or {}
	for _, name in { "Baseplate", "SpawnLocation" } do
		local d = workspace:FindFirstChild(name)
		if d then
			d:Destroy()
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "Ride"
	folder.Parent = workspace
	local Bus = require(script.Parent) :: any
	local Road = require(script.Parent.Parent.Road) :: any
	local Heaven = require(script.Parent.Parent.Road.Heaven) :: any
	Road.slice, Heaven.budget = 0.03, 0.02
	local t = os.clock()
	local bus = Bus.new(folder)
	print(string.format("[Demo] bus built in %.1f s", os.clock() - t))
	t = os.clock()
	local road = Road.new(folder)
	local kind = o.kind or "SEA"
	local length = o.length or 3000
	road:load({ kind })
	print(string.format("[Demo] %s carved in %.1f s", kind, os.clock() - t))
	road:setLeg(kind, o.seed or 7, length)
	Road.slice, Heaven.budget = 0.004, 0.003

	local colors = {
		Color3.fromRGB(236, 120, 90),
		Color3.fromRGB(130, 190, 226),
		Color3.fromRGB(242, 204, 96),
		Color3.fromRGB(150, 212, 156),
		Color3.fromRGB(226, 222, 240),
	}
	local folk: { Model } = {}
	local n = 0
	for row = 1, 5 do
		for _, side in { "L", "R" } do
			n += 1
			if n ~= 4 and n ~= 7 then
				table.insert(folk, dummy(BusPlan.seat(row, side), colors[n % 5 + 1], folder))
			end
		end
	end
	bus:setMirror(folk)

	local demo: any = {
		bus = bus,
		road = road,
		folder = folder,
		folk = folk,
		speed = o.speed or 55,
		distance = 0,
		sway = nil,
		Road = Road,
	}
	function demo.go(to: string, at: number?, seed: number?)
		road:load({ to })
		if road.scene then
			-- straight there, without the mist
			road.waiting = nil
			road:setLeg(to, seed or 7, length)
			road.veil = 1
			demo.distance = math.max((at or 0) * length, 100)
			road:setTravel(demo.distance, 0)
			road.distance = demo.distance
			road:step(0.01)
			for i = 1, 400 do
				if not road.moved then
					break
				end
				road:step(0.01)
				if i % 40 == 0 then
					task.wait()
				end
			end
		end
	end
	RunService:BindToRenderStep("BusDemo", Enum.RenderPriority.Camera.Value + 5, function(dt)
		if demo.held then
			return
		end
		demo.distance = math.min(demo.distance + demo.speed * dt, length)
		local speed = if demo.distance >= length then 0 else demo.speed
		road:setTravel(demo.distance, speed)
		local s = os.clock()
		local sway = demo.sway or math.sin(s * 0.5) * 0.25
		road:setSway(sway)
		road:step(dt)
		bus:setSpeed(speed)
		bus:setSteer(road.pull * 0.9)
		bus:lean(road.pull)
		bus:step(dt)
	end)
	return demo
end

-- By hand: stand in the bus, 1 to 4 change the landscape, 5 opens the door, 6 rings.
function Demo.play()
	local demo = Demo.start()
	local player = Players.LocalPlayer
	local character = player.Character or player.CharacterAdded:Wait()
	character:PivotTo(CFrame.new(0, 4, 0))
	local keys: { [Enum.KeyCode]: () -> () } = {
		[Enum.KeyCode.One] = function()
			demo.go("SEA", 0.3)
		end,
		[Enum.KeyCode.Two] = function()
			demo.go("PAPER", 0.3)
		end,
		[Enum.KeyCode.Three] = function()
			demo.go("WIRES", 0.3)
		end,
		[Enum.KeyCode.Four] = function()
			demo.go("TOWN", 0.3)
		end,
		[Enum.KeyCode.Five] = function()
			demo.open = not demo.open
			demo.bus:setDoor(demo.open)
		end,
		[Enum.KeyCode.Six] = function()
			demo.bus:ringCord()
		end,
	}
	game:GetService("UserInputService").InputBegan:Connect(function(input, typed)
		local run = keys[input.KeyCode]
		if run and not typed then
			run()
		end
	end)
end

return Demo
