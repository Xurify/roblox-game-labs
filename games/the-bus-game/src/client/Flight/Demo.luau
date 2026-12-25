--!strict
--[[ The bus under its balloon, and the town in the sky.
  bash scripts/demo.sh Flight 120
workspace attribute FolkShow = "blimp", "sky", "whale", "stops" or "wreck": only that part ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Plan = require(ReplicatedStorage.Shared.Sim.Plan) :: any
local BusPlan = require(ReplicatedStorage.Shared.BusPlan) :: any
local Shots = require(ReplicatedStorage.Shared.Sim.Shots) :: any
local SkyWay = require(ReplicatedStorage.Shared.Sim.SkyWay)
local Demo = {}
local v3 = Vector3.new

function Demo.play(kit: any)
	local client = script.Parent.Parent
	local Road = (require :: any)(client.Road)
	local Flight = (require :: any)(script.Parent)
	local Pace = (require :: any)(client.Kit.Pace)
	local only = workspace:GetAttribute("FolkShow")
	local bus = kit.bus
	for _, p in kit.parent:GetChildren() do
		if p:IsA("BasePart") then
			p:Destroy()
		end
	end
	Pace.fast = true
	local road = Road.new(kit.parent)
	local flight = Flight.new(bus, road)
	local plan = Plan.make({ seed = 37, trip = 16, players = 2, parts = {}, road = "easy" })
	road:plan(plan)
	local d, speed, cost, frames = 0, 0, 0, 0
	RunService:BindToRenderStep("DemoRoad", Enum.RenderPriority.Camera.Value + 4, function(dt: number)
		d += speed * dt
		road:setTravel(d, speed)
		local since = os.clock()
		road:step(dt)
		flight:step(dt)
		bus:setSpeed(if speed > 0 then speed else 0)
		bus:setSteer(road.pull * 0.9)
		bus:lean(road.pull)
		cost += os.clock() - since
		frames += 1
	end)
	local function shot(name: string, from: Vector3, to: Vector3, wait: number?)
		kit.look(from, to)
		task.wait(wait or 0.35)
		kit.shot(name)
	end
	local function go(n: number, k: number)
		local l = plan.legs[n]
		speed = 0
		d = l.seconds * SkyWay.SPEED * k
		local since = os.clock()
		-- the plan is read anew: which leg comes next is decided by its order
		road:plan(plan)
		road:jump("SKY", l.seed, l.seconds * SkyWay.SPEED, d)
		print(string.format("DEMO leg %d at %.2f in %.1f s", n, k, os.clock() - since))
		task.wait(0.6)
	end
	bus:blimp(true)
	task.wait(1.5)
	bus:mode("dry", 1)
	go(1, 0.05)
	if only ~= "sky" and only ~= "whale" and only ~= "stops" and only ~= "wreck" then
		shot("w1-roll", v3(34, 9, -36), v3(0, 8, 0))
		shot("w2-roll-back", v3(-24, 14, 40), v3(0, 9, 8))
		go(1, 0.3)
		for i = 1, 4 do
			bus:mode("air", ({ 0.3, 0.55, 0.75, 1 })[i])
			shot("w3-fills" .. i, v3(38, 17, -44), v3(0, 14, 0), 0.4)
		end
		go(2, 0.42)
		speed = 40
		task.wait(1.2)
		shot("w4-fly-front", v3(46, 16, -58), v3(0, 16, 0))
		shot("w5-fly-side", v3(78, 16, 6), v3(0, 16, 0))
		shot("w6-fly-back", v3(-40, 24, 62), v3(0, 16, -2))
		shot("w7-fly-below", v3(22, -16, -34), v3(0, 6, 0))
		shot("w8-seat", v3(-3, 5.6, 4), v3(30, 9.4, 1))
		shot("w9-wheel", BusPlan.DRIVER.Position + v3(0, 3, 0), BusPlan.DRIVER.Position + v3(1.5, 2.4, -20))
		-- the jobs: the stove, a hole over the hatch, sand
		bus:aloft({ heat = 0.2, hole = false, heavy = 0 }, 8)
		shot("w10-stove", v3(-2.2, 6, 3), v3(0, 10, 11.6), 2)
		bus:aloft({ heat = 1, hole = false, heavy = 0 }, 8, "fed")
		shot("w11-fed", v3(-2.2, 6, 3), v3(0, 10, 11.6), 0.3)
		bus:aloft({ heat = 0.7, hole = true, heavy = 0 }, 8, "hole")
		shot("w12-hole", v3(0, 5.2, 9), v3(0, 11, 17.5), 1.5)
		shot("w13-hole-out", v3(40, 12, 40), v3(4, 22, 14))
		bus:aloft({ heat = 0.7, hole = false, heavy = 0 }, 7, "light", 8)
		shot("w14-sand", v3(40, 16, 30), v3(4, 10, 4), 0.5)
		bus:fly(0, 0)
		shot("w15-ducks", v3(46, 16, -58), v3(0, 12, 0), 1)
		speed = 0
	end
	if only ~= "blimp" and only ~= "whale" and only ~= "stops" and only ~= "wreck" then
		bus:mode("air", 1)
		local eye = BusPlan.DRIVER.Position + v3(0, 3, 0)
		go(1, 0.1)
		shot("s1-lous", eye, eye + v3(1.5, -0.6, -20))
		go(1, 0.34)
		shot("s2-end-of-street", eye, eye + v3(1.5, -0.6, -20))
		for i = 1, 4 do
			go(2, i * 0.22 - 0.08)
			shot("s3-way" .. i, eye, eye + v3(1.5, -0.6, -20))
			shot("s4-out" .. i, v3(46, 26, 66), v3(-4, 4, -30))
		end
		go(2, 0.93)
		shot("s5-coming", eye, eye + v3(3, -0.6, -20))
		shot("s6-stop-out", v3(-70, 34, 60), v3(20, -8, -120))
		go(2, 1)
		shot("s7-stop", v3(30, 5, 16), v3(-6, 4, -30))
		shot("s8-stop-side", v3(20, 5, -30), v3(80, 0, 20))
	end
	if only ~= "blimp" and only ~= "sky" and only ~= "stops" and only ~= "wreck" then
		go(2, 0.4)
		bus:mode("air", 1)
		speed = 46
		local t = 0
		while t < 9 and speed > 0 do
			t += 1.5
			shot("m" .. t * 2, v3(6, 6.4, 2), v3(60, 4, -10), 1.2)
			shot("n" .. t * 2, v3(-40, 30, 40), v3(80, -14, -20), 0.3)
		end
		speed = 0
	end
	if only == nil or only == "stops" then
		-- what the game shows when the balloon fills
		go(1, 0.2)
		for i, k in Shots.BLIMP.keys do
			bus:mode("air", (i - 1) / 3)
			bus:fly(1, 0)
			shot("p" .. i, v3(k[2], k[3], k[4]), v3(k[5], k[6], k[7]), 0.8)
		end
		-- the stops with their real houses, from the air and from beside
		local Places = (require :: any)(client.Places)
		for n, l in plan.legs do
			if n > 6 or l.stop.kind == "home" or l.stop.kind == "workshop" then
				continue
			end
			local place = Places.new(kit, l.stop, plan)
			go(n, 0.8)
			local at, box = l.seconds * SkyWay.SPEED, BusPlan.STOP
			road:clear(at, box.x0, box.x1, box.z0, box.z1)
			road:carry(place.model, at)
			local eye = BusPlan.DRIVER.Position + v3(0, 3, 0)
			task.wait(1)
			shot("q" .. n .. "-coming", eye, eye + v3(3, -1.6, -20))
			shot("q" .. n .. "-from-above", v3(-150, 60, 60), v3(60, -20, -160))
			go(n, 1)
			task.wait(0.6)
			shot("q" .. n .. "-behind", v3(330, 50, 150), v3(60, -10, 0))
			shot("q" .. n .. "-street", v3(15, 6, 34), v3(34, 4, -40))
			place.model:Destroy()
		end
	end
	if only == nil or only == "wreck" then
		-- trip 20: the little bus, broken, mended and on its way
		plan = Plan.make({ seed = 5, trip = 20, players = 2, parts = {}, road = "easy" })
		local n = 0
		for i, l in plan.legs do
			n = if l.stop.kind == "wreck" then i else n
		end
		go(n, 1)
		local w = { step = "broken", done = { 0, 0, 0 } }
		local own = setmetatable({
			state = function()
				return { wreck = w }
			end,
		}, { __index = kit })
		local place = (require :: any)(client.Places).new(own, plan.legs[n].stop, plan)
		place.here = true
		local step = RunService.Heartbeat:Connect(function(dt: number)
			place:step(dt)
		end)
		task.wait(1)
		shot("x1-broken", v3(15, 4.6, -10), v3(32, 3, -20))
		shot("x2-front", v3(16, 5, -44), v3(32, 3, -22))
		w.step, w.done = "boards", { 1, 1, 1 }
		task.wait(4)
		shot("x3-mended", v3(15, 4.6, -10), v3(32, 4, -20))
		shot("x4-mended-front", v3(16, 5, -44), v3(32, 4, -22))
		w.step = "flies"
		task.wait(3)
		shot("x5-flies", v3(16, 5, -2), v3(29, 14, -30))
		step:Disconnect()
	end
	print(string.format("DEMO %.2f ms a frame, %d things", cost / math.max(frames, 1) * 1000, #road.scene.items))
end

return Demo
