--!strict
--[[ Shows the bus from outside, its bolted-on things, and the whole ride over the river, there and back.
  bash scripts/demo.sh Water 170
workspace attribute WaterDemo = "bus", "river", "deep" (trips 11 to 15), "fish" (the Lantern Fish from near)
or "houses" (every house under water): only that part ]]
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

	if only ~= "river" and only ~= "deep" and only ~= "fish" and only ~= "houses" then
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
	if only ~= "bus" and only ~= "deep" and only ~= "fish" and only ~= "houses" then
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
	if only == "deep" then
		local eye, ahead = v3(-5.2, 6.4, -17.4), v3(-4.6, 5.4, -40)
		local plan = { trip = 13, legs = { { land = "HILL", seconds = 60, turn = "dive", stop = { level = "dive" } } } }
		bus:submarine()
		water:plan(plan, 1)
		go("HILL", 500)
		bus:mode("boat", 1)
		road:setSink(BusPlan.SINK.boat, 0)
		water:set("boat", 0)
		task.wait(5)
		print("SINK", road.sink, road.sinkTo)
		speed = 40
		shot("d01-boat", v3(-40, 9, -30), v3(0, 3, 0))
		road:setSink(BusPlan.SINK.roofs, BusPlan.CHANGE)
		water:set("roofs", BusPlan.CHANGE)
		task.wait(BusPlan.CHANGE + 0.5)
		shot("d02-roofs", v3(-40, 16, 40), v3(0, 3, -30))
		shot("d03-roofs-wheel", eye, ahead)
		bus:arm(true)
		task.wait(2)
		shot("d04-seals", v3(-3, 5.6, 1), v3(-12, 5.4, -6))
		road:setSink(BusPlan.SINK.dive, BusPlan.CHANGE_DIVE)
		water:set("dive", BusPlan.CHANGE_DIVE)
		local since = os.clock()
		task.spawn(function()
			local k = 0
			while k < 1 do
				k = math.min(1, (os.clock() - since) / BusPlan.CHANGE_DIVE)
				bus:mode("dive", k)
				task.wait()
			end
		end)
		for i = 1, 5 do
			shot("d05-dive" .. i, eye, ahead, 0.7)
			shot("d06-dive-side" .. i, v3(0, 6, 8), v3(-14, 6, -4), 0.35)
		end
		task.wait(2)
		shot("d07-wheel", eye, ahead)
		shot("d08-window", v3(-3, 5.6, 1), v3(-20, 5.6, -8))
		shot("d09-up", v3(-3, 5.6, 1), v3(-16, 16, -8))
		shot("d10-inside", v3(0, 6, 19), v3(0, 5.5, -16))
		shot("d11-side", v3(-42, 8, -14), v3(0, 5, 0))
		shot("d12-front", v3(20, 6, -48), v3(0, 5, -14))
		shot("d13-back", v3(-18, 9, 50), v3(0, 5, 0))
		shot("d14-far", v3(50, 26, 60), v3(-10, 4, -30))
		local Dangers = (require :: any)(client.Dangers)
		local fish = Dangers.new(kit, { id = "lanternfish" })
		fish:sign()
		shot("e1-sign", eye, ahead, 5)
		shot("e2-sign-window", v3(2, 5.8, 3), v3(-20, 7, -12))
		fish:here()
		for n = 1, 10 do
			bus:lamp(n, 0)
		end
		shot("e3-here", v3(2, 5.8, 3), v3(-20, 7, -12), 3.5)
		shot("e4-here-out", v3(-14, 9, -34), v3(-34, 7, -5))
		fish:right()
		shot("e5-yawn", v3(2, 5.8, 3), v3(-20, 7, -12), 1.2)
		for n = 1, 10 do
			bus:lamp(n, 1)
		end
		task.wait(5)
		speed = 0
		water:stand(d)
		task.wait(1.5)
		shot("d15-air-in", v3(18, 5, -14), v3(30, 6, -40))
		shot("d16-air-out", v3(46, 12, 40), v3(8, 5, -8))
		water:stand(nil)
	end
	if only == "fish" then
		-- the same angles every time, measured from the fish itself, to compare one look with the next
		bus:submarine()
		water:plan(
			{ trip = 13, legs = { { land = "HILL", seconds = 60, turn = "dive", stop = { level = "dive" } } } },
			1
		)
		go("HILL", 900)
		road:setSink(BusPlan.SINK.dive, 0)
		water:set("dive", 0)
		bus:mode("dive", 1)
		speed = 20
		task.wait(5)
		local fish = (require :: any)(client.Dangers).new(kit, { id = "lanternfish" })
		fish:sign()
		task.wait(5)
		shot("f0-sign", v3(2, 5.8, 3), v3(-20, 7, -12))
		fish:here()
		for n = 1, 10 do
			bus:lamp(n, 0)
		end
		task.wait(6)
		-- lit: with a lamp beside the camera, to see the shape in the dark
		local torch = Instance.new("Part")
		torch.Anchored, torch.CanCollide, torch.Transparency = true, false, 1
		torch.Parent = kit.parent
		local beam = Instance.new("PointLight")
		beam.Range, beam.Brightness, beam.Enabled = 60, 1.6, false
		beam.Parent = torch
		local function near(name: string, from: Vector3, to: Vector3, lit: boolean?)
			local it = fish.what
			local at = CFrame.new(it.at) * CFrame.Angles(0, it.yaw, 0)
			torch.CFrame = at * CFrame.new(from * 0.8 + v3(0, 12, 0))
			beam.Enabled = lit == true
			shot(name, at * from, at * to, 0.1)
			beam.Enabled = false
		end
		shot("f1-inside", v3(2, 5.8, 3), v3(-20, 7, -8))
		shot("f1-inside-aisle", v3(4, 6.4, 12), v3(-14, 6, -8))
		near("f2-front", v3(0, 1, -35), v3(0, 1, 0))
		near("f3-face", v3(15, 5, -32), v3(1, 0, -12))
		near("f4-quarter", v3(34, 9, -28), v3(0, 1, 2))
		near("f4-quarter-lit", v3(34, 9, -28), v3(0, 1, 2), true)
		near("f5-side-lit", v3(46, 6, 6), v3(0, 2, 6), true)
		near("f6-back-lit", v3(30, 18, 46), v3(0, 0, 6), true)
		near("f9-eye", v3(12, 4, -26), v3(7, 1, -16))
		near("f9-fin", v3(30, 4, 14), v3(8, -3, 4), true)
		shot("f7-bus", v3(-20, 16, -48), v3(-14, 5, 0))
		-- the bus stands where no kelp grows before the camera
		speed, d = 0, 1542
		task.wait(0.3)
		fish:right()
		task.wait(0.8)
		near("f8-yawn", v3(4, 1, -34), v3(0, -1, 0))
		speed = 0
	end
	if only == "houses" then
		local Places = (require :: any)(client.Places)
		local plan = {
			trip = 13,
			legs = {
				{
					land = "HILL",
					seconds = long / BusPlan.DRIVE,
					water = "dive",
					stop = { kind = "home", level = "dive" },
				},
			},
		}
		bus:submarine()
		water:plan(plan, 1)
		go("HILL", long)
		road:deep()
		road:setSink(BusPlan.SINK.dive, 0)
		water:set("dive", 0)
		bus:mode("dive", 1)
		task.wait(4)
		for _, home in { "fam_01", "fam_02", "fam_06", "fam_07", "fam_09", "fam_13", "fam_14", "fam_15" } do
			local stop =
				{ kind = "home", place = "plc_06", seconds = 12, waiting = {}, off = {}, home = home, level = "dive" }
			local place = Places.new(kit, stop, nil)
			place.model.Parent = kit.parent
			local S = BusPlan.STOP
			road:arrive({ x0 = S.x0, x1 = S.x1, z0 = S.z0, z1 = S.z1, here = true })
			task.wait(1)
			shot(home .. "-door", v3(13, 4.4, -16), v3(36, 6, -16))
			shot(home .. "-out", v3(-16, 14, -52), v3(28, 7, -12))
			place.model:Destroy()
		end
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
