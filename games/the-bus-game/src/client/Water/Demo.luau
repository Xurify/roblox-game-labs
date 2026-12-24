--!strict
--[[ Shows the bus from outside, its bolted-on things, and the whole ride over the river, there and back.
  bash scripts/demo.sh Water 170
workspace attribute WaterDemo = "bus" or "river": only that half ]]
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan) :: any
local RunService = game:GetService("RunService")
local Demo = {}

local v3 = Vector3.new

function Demo.play(kit: any)
	local bus = kit.bus
	local only = workspace:GetAttribute("WaterDemo")
	local client = script.Parent.Parent
	local Road = (require :: any)(client.Road)
	local Water = (require :: any)(script.Parent)
	-- the plain slab of light the kit hangs up is not part of the bus
	for _, p in kit.parent:GetChildren() do
		if p:IsA("BasePart") then
			p:Destroy()
		end
	end
	local road = Road.new(kit.parent)
	local water = Water.new(kit, bus, road)
	local d, speed, sway = 0, 0, 0
	local dist, long = 0, 2300
	local spent, frames = 0, 0
	RunService:BindToRenderStep("DemoRoad", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
		d = math.min(d + speed * dt, dist)
		road:setTravel(d, speed)
		road:setSway(sway)
		local since = os.clock()
		water:step(dt)
		spent += os.clock() - since
		frames += 1
		road:step(dt)
		bus:setSpeed(speed)
		bus:lean(road.pull)
	end)
	local function shot(name: string, from: Vector3, to: Vector3, wait: number?)
		kit.look(from, to)
		task.wait(wait or 0.35)
		kit.shot(name)
	end
	local function go(kind: string, at: number, seed: number?)
		dist = long
		d = at
		road:jump(kind, seed or 7, long, at)
		task.wait(0.5)
	end
	local function change(to: string)
		road:setSink((BusPlan.SINK :: any)[to], BusPlan.CHANGE)
		water:set(to, BusPlan.CHANGE)
		local since = os.clock()
		task.spawn(function()
			local k = 0
			while k < 1 do
				k = math.min(1, (os.clock() - since) / BusPlan.CHANGE)
				bus:mode(to, k)
				task.wait()
			end
		end)
	end

	if only ~= "river" then
		water:flood(0.75)
		go("HILL", 500)
		shot("a1-front", v3(17, 4, -41), v3(2.5, 5, -14))
		shot("a2-side", v3(-40, 7, 2), v3(0, 5.2, 0))
		shot("a3-face", v3(0, 3.6, -42), v3(0, 5.6, -20))
		shot("a4-back", v3(-17, 6, 43), v3(-1.5, 5.4, 12))
		bus:setDoor(true)
		bus:window(8, 1)
		bus:window(9, 1)
		shot("a5-door", v3(23, 3.4, -24), v3(6, 4, -10), 1.2)
		shot("a5-hatch", v3(-3, 5, 38), v3(-1.5, 3.6, 22))
		shot("a5-corner", v3(-15, 4, 34), v3(-7, 3.2, 23))
		for _, id in { "spare", "horns", "lamps", "winch", "cocoa2", "door" } do
			bus:part(id, 1)
		end
		shot("a6-bolt1", v3(19, 9, -40), v3(0, 6.5, -14), 0.5)
		shot("a6-bolt2", v3(19, 9, -40), v3(0, 6.5, -14), 0.05)
		task.wait(1)
		shot("a6-eyes", v3(3.4, 3.6, -34), v3(0.6, 3.4, -24))
		shot("a6-parts", v3(19, 9, -40), v3(0, 6.5, -14))
		shot("a7-roof", v3(24, 24, 34), v3(0, 9, 0))
		shot("a8-spare", v3(12, 5, 42), v3(1.5, 5, 22))
		shot("a9-wheel", v3(20, 1.4, -4), v3(9, 1, 8))
		bus:setDoor(false)
		bus:window(8, 0)
		bus:window(9, 0)
		shot("b1-hill-left", v3(-30, 5, -30), v3(0, 5, 0))
		shot("b2-low", v3(-12, -0.6, -36), v3(0, 5, -14))
	end
	if only ~= "bus" then
		local eye, ahead = v3(-5.2, 6.4, -17.4), v3(-4.6, 5.4, -40)
		go("RIVER", 210)
		speed = 0
		shot("r01-hill", v3(-20, 14, 46), v3(-14, 2, -60), 1.2)
		speed = 46
		task.wait(3)
		shot("r02-down", eye, ahead)
		go("RIVER", 560)
		shot("r03-left", v3(-3, 5.6, 1), v3(-20, 3.6, -8))
		shot("r03-bank", v3(-30, 9, 34), v3(-6, 0, -40))
		d = 700
		task.wait(0.4)
		shot("r04-ford", v3(26, 2.5, -40), v3(0, 2, -8))
		change("boat")
		for i, t in { 1.4, 1.2, 1.2, 1.2 } do
			shot("r05-change" .. i, v3(20, 5, -42), v3(1, 1, -6), t)
		end
		task.wait(1)
		speed = 46
		shot("r06-front", v3(17, 4, -46), v3(2, 3.5, -14))
		shot("r07-side", v3(46, 9, 6), v3(0, 3, 0))
		shot("r08-wheel", eye, ahead)
		shot("r09-window", v3(-3, 5.6, 1), v3(-20, 4.6, -8))
		shot("r10-right", v3(3, 5.6, 1), v3(20, 4.6, -10))
		shot("r11-back", v3(-24, 12, 58), v3(0, 2, -10))
		shot("r12-high", v3(60, 46, 70), v3(-10, 0, -50))
		shot("r13-inside", v3(0, 6, 19), v3(0, 5.5, -16))
		go("RIVER", 1420)
		road:setSink(-12, 0)
		task.wait(1.5)
		shot("r13-giant", v3(-16, 44, 52), v3(6, 0, -14), 1.5)
		shot("r13-giant2", v3(5, 6.4, 1), v3(24, -1, -24), 0.2)
		shot("r13-giant3", v3(-5.2, 6.4, -17.4), v3(0, 2, -60), 1.1)
		shot("r13-giant4", v3(-5.2, 6.4, -17.4), v3(-6, 2, -60), 0.8)
		go("RIVER", 1660)
		road:setSink(-12, 0)
		task.wait(1.2)
		shot("r14-stub", eye, v3(-14, 6, -50))
		shot("r15-far", v3(18, 14, 40), v3(-14, 3, -60))
		go("RIVER", 2040)
		road:setSink(-12, 0)
		task.wait(0.4)
		change("dry")
		for i, t in { 1.6, 1.6, 1.4 } do
			shot("r16-back" .. i, v3(27, 6, -36), v3(1, 1, -6), t)
		end
		task.wait(1.5)
		shot("r17-land", v3(-24, 8, 40), v3(0, 2, -30))
	end
	local function parts(root: Instance): number
		local n = 0
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				n += 1
			end
		end
		return n
	end
	print(
		string.format(
			"WATER %.3f ms a frame, %d parts; bus %d parts",
			spent / frames * 1000,
			parts(water.folder),
			parts(bus.model)
		)
	)
end

return Demo
